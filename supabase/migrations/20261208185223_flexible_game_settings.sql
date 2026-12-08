-- Flexible group settings and persistent solo game configuration.
alter table app_private.live_rooms
  drop constraint live_rooms_question_count_check,
  add constraint live_rooms_question_count_check check (question_count between 1 and 10),
  drop constraint live_rooms_time_limit_seconds_check,
  add constraint live_rooms_time_limit_seconds_check check (time_limit_seconds between 5 and 120);

alter table public.game_sessions
  add column difficulty text not null default 'easy'
    check (difficulty in ('easy','medium','hard'));

-- The existing reviewed multiplayer bank supplies the medium and hard solo pool.
with source as (
  select q.difficulty, q.content
  from app_private.live_room_questions q
  where q.mode='bible-trivia' and q.difficulty in ('medium','hard')
), inserted as (
  insert into public.question_revisions
    (game_id, revision, status, prompt, options_json, source_reference,
     content_license_note, difficulty)
  select g.id, 1, 'published', s.content->>'prompt', s.content->'options',
    s.content->>'reference', 'Original paraphrase; no verse text reproduced.', s.difficulty
  from source s cross join public.games g
  where g.slug='bible-trivia'
    and not exists (
      select 1 from public.question_revisions q
      where q.game_id=g.id and q.difficulty=s.difficulty
        and q.prompt=s.content->>'prompt' and q.status='published'
    )
  returning id,prompt,difficulty
)
insert into public.answer_keys (question_revision_id,correct_option_id,explanation)
select i.id,s.content->>'answer',s.content->>'explanation'
from inserted i join source s
  on s.content->>'prompt'=i.prompt and s.difficulty=i.difficulty;

create or replace function app_private.live_room_command(p_action text, p_payload jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_room app_private.live_rooms%rowtype;
  v_player app_private.live_room_players%rowtype;
  v_name text;
  v_mode text;
  v_difficulty text;
  v_question_count integer;
  v_time_limit integer;
  v_deck jsonb;
  v_question jsonb;
  v_players jsonb;
  v_prompt text;
  v_clue_count integer;
  v_exposed boolean;
  v_answer text;
  v_elapsed integer;
  v_now timestamptz := clock_timestamp();
begin
  if v_user is null then raise exception 'Sign in to play a group game.' using errcode='28000'; end if;
  if p_action in ('create_room', 'join_room') then
    v_name := btrim(coalesce(p_payload->>'name', ''));
    if char_length(v_name) not between 2 and 24 then
      raise exception 'Enter a player name from 2 to 24 characters.' using errcode='22023';
    end if;
  end if;
  if p_action = 'create_room' then
    v_mode := p_payload->>'mode';
    v_difficulty := p_payload->>'difficulty';
    if v_mode not in ('bible-trivia','who-am-i') or v_difficulty not in ('easy','medium','hard') then
      raise exception 'Choose a game and difficulty.' using errcode='22023';
    end if;
    if (select count(*) from app_private.live_rooms where host_id=v_user and created_at>v_now-interval '1 minute') >= 3 then
      raise exception 'Please wait before creating another room.' using errcode='22023';
    end if;
    select jsonb_agg(content) into v_deck from (
      select content from app_private.live_room_questions
      where mode=v_mode and difficulty=v_difficulty order by random() limit 10
    ) picked;
    if jsonb_array_length(coalesce(v_deck,'[]'::jsonb)) < 10 then
      raise exception 'This game needs more questions.' using errcode='22023';
    end if;
    insert into app_private.live_rooms(code,host_id,mode,difficulty,deck)
    values (upper(substr(md5(gen_random_uuid()::text),1,12)),v_user,v_mode,v_difficulty,v_deck)
    returning * into v_room;
    insert into app_private.live_room_players(room_id,user_id,name)
    values (v_room.id,v_user,v_name);
  elsif p_action = 'join_room' then
    select * into v_room from app_private.live_rooms
    where code=upper(btrim(coalesce(p_payload->>'code',''))) for update;
    if not found or v_room.status <> 'lobby' or v_room.expires_at <= v_now then
      raise exception 'That room code is invalid or expired.' using errcode='22023';
    end if;
    if not exists (select 1 from app_private.live_room_players where room_id=v_room.id and user_id=v_user) then
      if (select count(*) from app_private.live_room_players where room_id=v_room.id) >= 10 then
        raise exception 'This room is full.' using errcode='22023';
      end if;
      insert into app_private.live_room_players(room_id,user_id,name)
      values (v_room.id,v_user,v_name);
    end if;
  else
    begin
      select * into v_room from app_private.live_rooms where id=(p_payload->>'id')::uuid for update;
    exception when invalid_text_representation then
      raise exception 'Room not found.' using errcode='22023';
    end;
    if not found or v_room.expires_at <= v_now then
      raise exception 'Room expired. Start a new one.' using errcode='22023';
    end if;
    if not exists (select 1 from app_private.live_room_players where room_id=v_room.id and user_id=v_user) then
      raise exception 'You are not in this room.' using errcode='28000';
    end if;
    if v_room.status='question_open' and v_now >= v_room.deadline_at then
      update app_private.live_rooms set status='reveal', reveal_at=v_now where id=v_room.id;
      v_room.status := 'reveal'; v_room.reveal_at := v_now;
    end if;
    if v_room.status='reveal' and v_now >= v_room.reveal_at+interval '4 seconds' then
      if v_room.round_index >= v_room.question_count then
        update app_private.live_rooms set status='completed',round_index=v_room.question_count+1 where id=v_room.id;
      else
        update app_private.live_rooms set status='question_open',round_index=round_index+1,
          deadline_at=v_now+make_interval(secs => v_room.time_limit_seconds),reveal_at=null where id=v_room.id;
        update app_private.live_room_players set answer=null where room_id=v_room.id;
      end if;
    end if;
    if p_action='ready' then
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      update app_private.live_room_players set ready=not ready where room_id=v_room.id and user_id=v_user;
    elsif p_action='configure_room' then
      if v_room.host_id <> v_user then raise exception 'Only the host can change game settings.' using errcode='28000'; end if;
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      v_difficulty := p_payload->>'difficulty';
      if coalesce(v_difficulty,'') not in ('easy','medium','hard') then
        raise exception 'Choose a difficulty.' using errcode='22023';
      end if;
      if coalesce(p_payload->>'question_count','') !~ '^[0-9]{1,2}$' then
        raise exception 'Enter 1 to 10 questions.' using errcode='22023';
      end if;
      if coalesce(p_payload->>'time_limit_seconds','') !~ '^[0-9]{1,3}$' then
        raise exception 'Enter 5 to 120 seconds per question.' using errcode='22023';
      end if;
      v_question_count := (p_payload->>'question_count')::integer;
      v_time_limit := (p_payload->>'time_limit_seconds')::integer;
      if v_question_count not between 1 and 10 then
        raise exception 'Enter 1 to 10 questions.' using errcode='22023';
      end if;
      if v_time_limit not between 5 and 120 then
        raise exception 'Enter 5 to 120 seconds per question.' using errcode='22023';
      end if;
      select jsonb_agg(content) into v_deck from (
        select content from app_private.live_room_questions
        where mode=v_room.mode and difficulty=v_difficulty
        order by random() limit v_question_count
      ) picked;
      if jsonb_array_length(coalesce(v_deck,'[]'::jsonb)) < v_question_count then
        raise exception 'This game needs more questions.' using errcode='22023';
      end if;
      update app_private.live_rooms
      set difficulty=v_difficulty, question_count=v_question_count,
        time_limit_seconds=v_time_limit, deck=v_deck, round_index=1,
        deadline_at=null, reveal_at=null
      where id=v_room.id;
      update app_private.live_room_players
      set ready=false, answer=null where room_id=v_room.id;
    elsif p_action='start_room' then
      if v_room.host_id <> v_user then raise exception 'Only the host can start.' using errcode='28000'; end if;
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      if (select count(*) from app_private.live_room_players where room_id=v_room.id) < 2 or
         exists (select 1 from app_private.live_room_players where room_id=v_room.id and not ready) then
        raise exception 'At least two players must join and everyone must be ready.' using errcode='22023';
      end if;
      update app_private.live_rooms set status='question_open',deadline_at=v_now+make_interval(secs => v_room.time_limit_seconds) where id=v_room.id;
    elsif p_action='answer' then
      if v_room.status <> 'question_open' or v_now >= v_room.deadline_at then
        raise exception 'This question has closed.' using errcode='22023';
      end if;
      v_answer := p_payload->>'option';
      if v_answer not in ('A','B','C','D') then raise exception 'Choose an answer.' using errcode='22023'; end if;
      v_question := v_room.deck->(v_room.round_index-1);
      update app_private.live_room_players
      set answer=v_answer,
          score=score+case when v_answer=v_question->>'answer' then 100 else 0 end,
          correct=correct+case when v_answer=v_question->>'answer' then 1 else 0 end
      where room_id=v_room.id and user_id=v_user and answer is null;
    elsif p_action='leave_room' then
      if v_room.status <> 'lobby' then raise exception 'A running room stays available until results.' using errcode='22023'; end if;
      delete from app_private.live_room_players where room_id=v_room.id and user_id=v_user;
      if not exists(select 1 from app_private.live_room_players where room_id=v_room.id) then
        delete from app_private.live_rooms where id=v_room.id;
      elsif v_room.host_id=v_user then
        update app_private.live_rooms set host_id=(
          select user_id from app_private.live_room_players where room_id=v_room.id order by joined_at limit 1
        ) where id=v_room.id;
      end if;
      return '{"left":true}'::jsonb;
    elsif p_action <> 'snapshot' then
      raise exception 'Unknown room action.' using errcode='22023';
    end if;
  end if;
  select * into v_room from app_private.live_rooms where id=v_room.id;
  select * into v_player from app_private.live_room_players where room_id=v_room.id and user_id=v_user;
  v_exposed := v_room.status in ('reveal','completed');
  v_question := v_room.deck->(least(v_room.round_index,v_room.question_count)-1);
  v_elapsed := greatest(0,v_room.time_limit_seconds-ceil(extract(epoch from (v_room.deadline_at-v_now)))::integer);
  if v_mode is null then v_mode:=v_room.mode; end if;
  if v_room.mode='who-am-i' then
    v_clue_count := case
      when v_exposed then 3
      when v_room.difficulty='easy' then case when v_elapsed>=v_room.time_limit_seconds*0.5 then 3 else 2 end
      when v_room.difficulty='medium' then case when v_elapsed>=v_room.time_limit_seconds*0.65 then 3 when v_elapsed>=v_room.time_limit_seconds*0.3 then 2 else 1 end
      else case when v_elapsed>=v_room.time_limit_seconds*0.6 then 2 else 1 end end;
    select string_agg(value,'  •  ' order by ord) into v_prompt
    from jsonb_array_elements_text(v_question->'clues') with ordinality t(value,ord)
    where ord<=v_clue_count;
  else
    v_prompt:=v_question->>'prompt';
  end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'name',p.name,'ready',p.ready,'score',p.score-case when v_room.status='question_open' and p.answer=v_question->>'answer' then 100 else 0 end,
    'correct',p.correct-case when v_room.status='question_open' and p.answer=v_question->>'answer' then 1 else 0 end,
    'me',p.user_id=v_user,'host',p.user_id=v_room.host_id
  ) order by p.joined_at),'[]'::jsonb) into v_players
  from app_private.live_room_players p where p.room_id=v_room.id;
  return jsonb_build_object(
    'session_id',v_room.id,'status',v_room.status,'mode',v_room.mode,'difficulty',v_room.difficulty,
    'room_code',v_room.code,'host',v_room.host_id=v_user,'players',v_players,
    'question_count',v_room.question_count,'time_limit_seconds',v_room.time_limit_seconds,
    'round_index',least(v_room.round_index,v_room.question_count),'prompt',v_prompt,
    'options',v_question->'options',
    'source_reference',case when v_exposed then v_question->>'reference' else null end,
    'deadline_at',case when v_room.status='question_open' then v_room.deadline_at else null end,
    'selected_option_id',v_player.answer,
    'correct_option_id',case when v_exposed then v_question->>'answer' else null end,
    'explanation',case when v_exposed then v_question->>'explanation' else null end,
    'points',case when v_exposed and v_player.answer=v_question->>'answer' then 100 else 0 end,
    'score',v_player.score-case when v_room.status='question_open' and v_player.answer=v_question->>'answer' then 100 else 0 end,
    'correct_count',v_player.correct-case when v_room.status='question_open' and v_player.answer=v_question->>'answer' then 1 else 0 end
  );
end;
$$;

create function app_private.start_solo_game_configured(p_game_slug text, p_difficulty text, p_question_count integer, p_round_seconds integer)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_game uuid;
  v_session uuid;
  v_question_id uuid;
  v_index integer := 0;
  v_started_at timestamptz := now();
begin
  if v_user is null then
    raise exception 'SIGN_IN_REQUIRED' using errcode = '28000';
  end if;
  if not exists (select 1 from public.profiles where id = v_user) then
    raise exception 'PROFILE_NOT_FOUND' using errcode = '22023';
  end if;
  select id into v_game from public.games
  where slug = p_game_slug and status = 'published'
    and kind = 'multiple_choice' and supports_solo;
  if v_game is null then
    raise exception 'GAME_UNAVAILABLE' using errcode = '22023';
  end if;
  if p_difficulty not in ('easy','medium','hard') or p_difficulty is null then
    raise exception 'Choose a difficulty.' using errcode = '22023';
  end if;
  if p_question_count is null or p_question_count not between 1 and 10 then
    raise exception 'Enter 1 to 10 questions.' using errcode = '22023';
  end if;
  if p_round_seconds is null or p_round_seconds not between 5 and 120 then
    raise exception 'Enter 5 to 120 seconds per question.' using errcode = '22023';
  end if;
  if (select count(*) from public.question_revisions
      where game_id = v_game and status = 'published' and difficulty = p_difficulty) < p_question_count then
    raise exception 'QUESTION_BANK_TOO_SMALL' using errcode = '22023';
  end if;
  if (select count(*) from public.game_sessions
      where solo_user_id = v_user and created_at > now() - interval '1 minute') >= 3 then
    raise exception 'TRY_AGAIN_LATER' using errcode = '22023';
  end if;

  insert into public.game_sessions
    (game_id, solo_user_id, status, state_version, question_count, round_seconds, difficulty)
  values (v_game, v_user, 'question_open', 1, p_question_count, p_round_seconds, p_difficulty)
  returning id into v_session;

  for v_question_id in
    select id from public.question_revisions
    where game_id = v_game and status = 'published' and difficulty = p_difficulty
    order by random() limit p_question_count
  loop
    v_index := v_index + 1;
    insert into public.game_rounds
      (session_id, round_index, question_revision_id, option_order_json, opened_at, deadline_at)
    values
      (v_session, v_index, v_question_id, '["A","B","C","D"]'::jsonb,
       case when v_index = 1 then v_started_at else null end,
       case when v_index = 1 then v_started_at + make_interval(secs => p_round_seconds) else null end);
  end loop;
  return v_session;
end;
$$;


create or replace function app_private.solo_snapshot(p_session_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_session public.game_sessions%rowtype;
  v_round public.game_rounds%rowtype;
  v_question public.question_revisions%rowtype;
  v_answer public.player_answers%rowtype;
  v_key public.answer_keys%rowtype;
  v_score integer := 0;
  v_correct_count integer := 0;
begin
  if v_user is null then
    raise exception 'SIGN_IN_REQUIRED' using errcode = '28000';
  end if;
  select * into v_session from public.game_sessions
  where id = p_session_id and solo_user_id = v_user for update;
  if not found then
    raise exception 'SESSION_NOT_FOUND' using errcode = '22023';
  end if;

  if v_session.status = 'question_open' then
    select * into v_round from public.game_rounds
    where session_id = p_session_id and opened_at is not null
    order by round_index desc limit 1 for update;
    if now() >= v_round.deadline_at then
      update public.game_rounds set closed_at = v_round.deadline_at
      where id = v_round.id and closed_at is null;
      update public.game_sessions
      set status = 'reveal', state_version = state_version + 1
      where id = p_session_id returning * into v_session;
    end if;
  end if;

  select coalesce(sum(a.points), 0), count(*) filter (where a.is_correct)
  into v_score, v_correct_count
  from public.player_answers a
  join public.game_rounds r on r.id = a.round_id
  where r.session_id = p_session_id and a.user_id = v_user;

  if v_session.status = 'completed' then
    return jsonb_build_object(
      'status', 'completed', 'session_id', p_session_id,
      'question_count', v_session.question_count,
      'difficulty', v_session.difficulty, 'time_limit_seconds', v_session.round_seconds,
      'score', v_score, 'correct_count', v_correct_count,
      'state_version', v_session.state_version
    );
  end if;
  if v_session.status not in ('question_open', 'reveal') then
    raise exception 'SESSION_UNAVAILABLE' using errcode = '22023';
  end if;

  select * into v_round from public.game_rounds
  where session_id = p_session_id and opened_at is not null
  order by round_index desc limit 1;
  select * into v_question from public.question_revisions where id = v_round.question_revision_id;
  select * into v_answer from public.player_answers
  where round_id = v_round.id and user_id = v_user;

  if v_session.status = 'reveal' then
    select * into v_key from public.answer_keys
    where question_revision_id = v_round.question_revision_id;
    return jsonb_build_object(
      'status', 'reveal', 'session_id', p_session_id,
      'round_index', v_round.round_index, 'question_count', v_session.question_count,
      'difficulty', v_session.difficulty, 'time_limit_seconds', v_session.round_seconds,
      'prompt', v_question.prompt, 'options', v_question.options_json,
      'source_reference', v_question.source_reference,
      'selected_option_id', v_answer.option_id,
      'correct_option_id', v_key.correct_option_id,
      'explanation', v_key.explanation,
      'points', coalesce(v_answer.points, 0), 'score', v_score,
      'state_version', v_session.state_version
    );
  end if;
  return jsonb_build_object(
    'status', 'question_open', 'session_id', p_session_id,
    'round_index', v_round.round_index, 'question_count', v_session.question_count,
      'difficulty', v_session.difficulty, 'time_limit_seconds', v_session.round_seconds,
    'prompt', v_question.prompt, 'options', v_question.options_json,
    'source_reference', v_question.source_reference,
    'deadline_at', v_round.deadline_at, 'score', v_score,
    'state_version', v_session.state_version
  );
end;
$$;



revoke all on function app_private.start_solo_game_configured(text,text,integer,integer)
  from public, anon;
grant execute on function app_private.start_solo_game_configured(text,text,integer,integer)
  to authenticated;

create function public.start_solo_game_configured(
  p_game_slug text, p_difficulty text, p_question_count integer, p_round_seconds integer
) returns uuid language sql security invoker set search_path = '' as $$
  select app_private.start_solo_game_configured(
    p_game_slug,p_difficulty,p_question_count,p_round_seconds
  );
$$;
revoke all on function public.start_solo_game_configured(text,text,integer,integer)
  from public, anon;
grant execute on function public.start_solo_game_configured(text,text,integer,integer)
  to authenticated;

create function app_private.cancel_solo_game(p_session_id uuid)
returns boolean language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_status text;
begin
  if v_user is null then
    raise exception 'SIGN_IN_REQUIRED' using errcode='28000';
  end if;
  select status into v_status from public.game_sessions
  where id=p_session_id and solo_user_id=v_user for update;
  if not found then
    raise exception 'SESSION_NOT_FOUND' using errcode='22023';
  end if;
  if v_status='completed' then
    raise exception 'Game already completed.' using errcode='22023';
  end if;
  if v_status<>'cancelled' then
    update public.game_sessions
    set status='cancelled',state_version=state_version+1,completed_at=now()
    where id=p_session_id;
  end if;
  return true;
end;
$$;
revoke all on function app_private.cancel_solo_game(uuid) from public,anon;
grant execute on function app_private.cancel_solo_game(uuid) to authenticated;

create function public.cancel_solo_game(p_session_id uuid)
returns boolean language sql security invoker set search_path = '' as $$
  select app_private.cancel_solo_game(p_session_id);
$$;
revoke all on function public.cancel_solo_game(uuid) from public,anon;
grant execute on function public.cancel_solo_game(uuid) to authenticated;

-- Preserve the protected room API privileges after replacing its implementation.
revoke all on function app_private.live_room_command(text,jsonb) from public,anon;
grant execute on function app_private.live_room_command(text,jsonb) to authenticated;
