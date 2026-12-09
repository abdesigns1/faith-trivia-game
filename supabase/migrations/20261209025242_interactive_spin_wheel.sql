-- The host spins a shared wheel; solo players spin their own.
-- The selected book determines which remaining question is drawn.
alter table app_private.live_rooms drop constraint live_rooms_status_check;
alter table app_private.live_rooms add constraint live_rooms_status_check
  check (status in ('lobby','spin_ready','spinning','question_open','reveal','completed'));
alter table app_private.live_rooms add column wheel_started_at timestamptz;

update app_private.live_room_questions
set content=jsonb_set(content,'{category}',to_jsonb(
  case
    when content->>'reference' like '1 Kings %' then '1 Kings'
    else split_part(content->>'reference',' ',1)
  end
))
where mode='spin-the-wheel';

-- Solo answers reveal without waiting for the question timer.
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
  v_max_questions integer;
  v_solo boolean := false;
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
  v_spin_book text;
  v_pick_index integer;
  v_current_question jsonb;
begin
  if v_user is null then raise exception 'Sign in to play a group game.' using errcode='28000'; end if;
  if p_action in ('create_room', 'create_solo', 'join_room') then
    v_name := btrim(coalesce(p_payload->>'name', ''));
    if char_length(v_name) not between 2 and 24 then
      raise exception 'Enter a player name from 2 to 24 characters.' using errcode='22023';
    end if;
  end if;
  if p_action in ('create_room','create_solo') then
    v_mode := p_payload->>'mode';
    v_difficulty := p_payload->>'difficulty';
    if v_mode not in ('bible-trivia','who-am-i','complete-the-scripture','spin-the-wheel','guess-the-bible-story','church-feud') or v_difficulty not in ('easy','medium','hard') then
      raise exception 'Choose a game and difficulty.' using errcode='22023';
    end if;
    if (select count(*) from app_private.live_rooms where host_id=v_user and created_at>v_now-interval '1 minute') >= 3 then
      raise exception 'Please wait before creating another room.' using errcode='22023';
    end if;
    v_solo := p_action='create_solo';
    v_max_questions := case when v_mode='bible-trivia' then 50 else 10 end;
    v_question_count := 10;
    v_time_limit := 20;
    if v_solo then
      if coalesce(p_payload->>'question_count','') !~ '^[0-9]{1,2}$'
          or coalesce(p_payload->>'time_limit_seconds','') !~ '^[0-9]{1,3}$' then
        raise exception 'Enter whole-number game settings.' using errcode='22023';
      end if;
      v_question_count := (p_payload->>'question_count')::integer;
      v_time_limit := (p_payload->>'time_limit_seconds')::integer;
      if v_question_count < 1 or v_question_count > v_max_questions
          or v_time_limit not between 5 and 120 then
        raise exception 'Choose 1 to % questions and 5 to 120 seconds.', v_max_questions using errcode='22023';
      end if;
    end if;
    select jsonb_agg(content) into v_deck from (
      select content from app_private.live_room_questions
      where mode=v_mode and (v_mode='bible-trivia' or difficulty=v_difficulty)
      order by case when difficulty=v_difficulty then 0 else 1 end, random()
      limit v_question_count
    ) picked;
    if jsonb_array_length(coalesce(v_deck,'[]'::jsonb)) < v_question_count then
      raise exception 'This game needs more questions.' using errcode='22023';
    end if;
    insert into app_private.live_rooms
      (code,host_id,mode,difficulty,deck,question_count,time_limit_seconds,solo,status,deadline_at)
    values
      (upper(substr(md5(gen_random_uuid()::text),1,12)),v_user,v_mode,v_difficulty,v_deck,
       v_question_count,v_time_limit,v_solo,
       case when v_solo then (case when v_mode='spin-the-wheel' then 'spin_ready' else 'question_open' end) else 'lobby' end,
       case when v_solo and v_mode<>'spin-the-wheel' then v_now+make_interval(secs=>v_time_limit) else null end)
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
        update app_private.live_rooms set status=case when v_room.mode='spin-the-wheel' then 'spin_ready' else 'question_open' end,round_index=round_index+1,
          deadline_at=case when v_room.mode='spin-the-wheel' then null else v_now+make_interval(secs => v_room.time_limit_seconds) end,reveal_at=null,wheel_started_at=null where id=v_room.id;
        update app_private.live_room_players set answer=null where room_id=v_room.id;
      end if;
    end if;
    if v_room.status='spinning' and v_now >= v_room.wheel_started_at+interval '3.4 seconds' then
      update app_private.live_rooms set status='question_open',deadline_at=v_now+make_interval(secs=>v_room.time_limit_seconds)
      where id=v_room.id;
      v_room.status:='question_open';
    end if;
    if p_action='spin' then
      if v_room.mode <> 'spin-the-wheel' or v_room.status <> 'spin_ready' then
        raise exception 'The wheel is not ready.' using errcode='22023';
      end if;
      if not v_room.solo and v_room.host_id <> v_user then
        raise exception 'Only the host can spin for the room.' using errcode='28000';
      end if;
      select item->>'category' into v_spin_book
      from jsonb_array_elements(v_room.deck) with ordinality as remaining(item,ord)
      where ord >= v_room.round_index order by random() limit 1;
      select ord::integer into v_pick_index
      from jsonb_array_elements(v_room.deck) with ordinality as remaining(item,ord)
      where ord >= v_room.round_index and item->>'category'=v_spin_book
      order by random() limit 1;
      if v_pick_index is null then raise exception 'No wheel questions remain.' using errcode='22023'; end if;
      v_current_question := v_room.deck->(v_room.round_index-1);
      v_deck := jsonb_set(v_room.deck,array[(v_room.round_index-1)::text],v_room.deck->(v_pick_index-1));
      v_deck := jsonb_set(v_deck,array[(v_pick_index-1)::text],v_current_question);
      update app_private.live_rooms set deck=v_deck,status='spinning',wheel_started_at=v_now,
        deadline_at=null where id=v_room.id;
    elsif p_action='ready' then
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
      v_max_questions := case when v_room.mode='bible-trivia' then 50 else 10 end;
      if v_question_count < 1 or v_question_count > v_max_questions then
        raise exception 'Enter 1 to % questions.', v_max_questions using errcode='22023';
      end if;
      if v_time_limit not between 5 and 120 then
        raise exception 'Enter 5 to 120 seconds per question.' using errcode='22023';
      end if;
      select jsonb_agg(content) into v_deck from (
        select content from app_private.live_room_questions
        where mode=v_room.mode
          and (v_room.mode='bible-trivia' or difficulty=v_difficulty)
        order by case when difficulty=v_difficulty then 0 else 1 end, random()
        limit v_question_count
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
      update app_private.live_rooms set status=case when v_room.mode='spin-the-wheel' then 'spin_ready' else 'question_open' end,deadline_at=case when v_room.mode='spin-the-wheel' then null else v_now+make_interval(secs => v_room.time_limit_seconds) end where id=v_room.id;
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
      if v_room.solo then
        update app_private.live_rooms
        set status='reveal',reveal_at=v_now
        where id=v_room.id;
      end if;
    elsif p_action='leave_room' then
      if v_room.solo then
        delete from app_private.live_rooms where id=v_room.id;
        return '{"left":true}'::jsonb;
      end if;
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
  v_elapsed := case when v_room.deadline_at is null then 0 else greatest(0,v_room.time_limit_seconds-ceil(extract(epoch from (v_room.deadline_at-v_now)))::integer) end;
  if v_mode is null then v_mode:=v_room.mode; end if;
  if v_room.mode in ('who-am-i','guess-the-bible-story') then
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
    'room_code',case when v_room.solo then null else v_room.code end,
    'solo',v_room.solo,'category',case when v_room.status='spin_ready' then null else v_question->>'category' end,
    'wheel_started_at',v_room.wheel_started_at,
    'host',v_room.host_id=v_user,'players',v_players,
    'question_count',v_room.question_count,'time_limit_seconds',v_room.time_limit_seconds,
    'round_index',least(v_room.round_index,v_room.question_count),
    'prompt',case when v_room.status in ('spin_ready','spinning') then null else v_prompt end,
    'options',case when v_room.status in ('spin_ready','spinning') then null else v_question->'options' end,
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
revoke all on function app_private.live_room_command(text,jsonb) from public,anon;
grant execute on function app_private.live_room_command(text,jsonb) to authenticated;
