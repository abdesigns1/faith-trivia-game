-- Phase 1: authoritative solo Bible Trivia. No protected table is granted to clients.
create schema if not exists app_private;
grant usage on schema app_private to authenticated;

-- The initial reviewed bank has original paraphrases and references.
do $$
begin
  if (select count(*) from public.question_revisions q
      join public.games g on g.id = q.game_id
      where g.slug = 'bible-trivia' and q.status = 'reviewed') < 10 then
    raise exception 'Bible Trivia needs at least ten reviewed questions';
  end if;
end;
$$;

update public.question_revisions set status = 'published'
where game_id = (select id from public.games where slug = 'bible-trivia')
  and status = 'reviewed';

update public.games set status = 'published'
where slug = 'bible-trivia';

create function app_private.start_solo_game(p_game_slug text)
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
  if (select count(*) from public.question_revisions
      where game_id = v_game and status = 'published') < 10 then
    raise exception 'QUESTION_BANK_TOO_SMALL' using errcode = '22023';
  end if;
  if (select count(*) from public.game_sessions
      where solo_user_id = v_user and created_at > now() - interval '1 minute') >= 3 then
    raise exception 'TRY_AGAIN_LATER' using errcode = '22023';
  end if;

  insert into public.game_sessions
    (game_id, solo_user_id, status, state_version, question_count, round_seconds)
  values (v_game, v_user, 'question_open', 1, 10, 20)
  returning id into v_session;

  for v_question_id in
    select id from public.question_revisions
    where game_id = v_game and status = 'published'
    order by random() limit 10
  loop
    v_index := v_index + 1;
    insert into public.game_rounds
      (session_id, round_index, question_revision_id, option_order_json, opened_at, deadline_at)
    values
      (v_session, v_index, v_question_id, '["A","B","C","D"]'::jsonb,
       case when v_index = 1 then v_started_at else null end,
       case when v_index = 1 then v_started_at + interval '20 seconds' else null end);
  end loop;
  return v_session;
end;
$$;

create function app_private.solo_snapshot(p_session_id uuid)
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
    'prompt', v_question.prompt, 'options', v_question.options_json,
    'source_reference', v_question.source_reference,
    'deadline_at', v_round.deadline_at, 'score', v_score,
    'state_version', v_session.state_version
  );
end;
$$;

create function app_private.submit_solo_answer(p_session_id uuid, p_option_id text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_session public.game_sessions%rowtype;
  v_round public.game_rounds%rowtype;
  v_correct text;
begin
  if v_user is null then
    raise exception 'SIGN_IN_REQUIRED' using errcode = '28000';
  end if;
  select * into v_session from public.game_sessions
  where id = p_session_id and solo_user_id = v_user for update;
  if not found then
    raise exception 'SESSION_NOT_FOUND' using errcode = '22023';
  end if;
  select * into v_round from public.game_rounds
  where session_id = p_session_id and opened_at is not null
  order by round_index desc limit 1 for update;
  if exists (select 1 from public.player_answers
      where round_id = v_round.id and user_id = v_user) then
    return app_private.solo_snapshot(p_session_id);
  end if;
  if v_session.status <> 'question_open' or now() >= v_round.deadline_at then
    raise exception 'ROUND_CLOSED' using errcode = '22023';
  end if;
  if p_option_id is null or p_option_id not in ('A', 'B', 'C', 'D') then
    raise exception 'INVALID_OPTION' using errcode = '22023';
  end if;
  select correct_option_id into v_correct from public.answer_keys
  where question_revision_id = v_round.question_revision_id;
  insert into public.player_answers
    (round_id, user_id, option_id, is_correct, points)
  values
    (v_round.id, v_user, p_option_id, p_option_id = v_correct,
     case when p_option_id = v_correct then 100 else 0 end);
  update public.game_rounds set closed_at = now() where id = v_round.id;
  update public.game_sessions set status = 'reveal', state_version = state_version + 1
  where id = p_session_id;
  return app_private.solo_snapshot(p_session_id);
end;
$$;

create function app_private.advance_solo_round(p_session_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_session public.game_sessions%rowtype;
  v_round public.game_rounds%rowtype;
  v_now timestamptz := now();
begin
  if v_user is null then
    raise exception 'SIGN_IN_REQUIRED' using errcode = '28000';
  end if;
  select * into v_session from public.game_sessions
  where id = p_session_id and solo_user_id = v_user for update;
  if not found then
    raise exception 'SESSION_NOT_FOUND' using errcode = '22023';
  end if;
  if v_session.status = 'completed' then
    return app_private.solo_snapshot(p_session_id);
  end if;
  select * into v_round from public.game_rounds
  where session_id = p_session_id and opened_at is not null
  order by round_index desc limit 1 for update;

  if v_session.status = 'question_open' then
    if v_now < v_round.deadline_at then
      raise exception 'ROUND_STILL_OPEN' using errcode = '22023';
    end if;
    update public.game_rounds set closed_at = v_round.deadline_at
    where id = v_round.id and closed_at is null;
    update public.game_sessions set status = 'reveal', state_version = state_version + 1
    where id = p_session_id;
    return app_private.solo_snapshot(p_session_id);
  end if;
  if v_session.status <> 'reveal' then
    raise exception 'SESSION_UNAVAILABLE' using errcode = '22023';
  end if;

  if v_round.round_index < v_session.question_count then
    update public.game_rounds
    set opened_at = v_now, deadline_at = v_now + make_interval(secs => v_session.round_seconds)
    where session_id = p_session_id and round_index = v_round.round_index + 1;
    update public.game_sessions
    set status = 'question_open', state_version = state_version + 1
    where id = p_session_id;
  else
    insert into public.game_results (session_id, user_id, score, correct_count, rank)
    select p_session_id, v_user, coalesce(sum(a.points), 0),
      count(*) filter (where a.is_correct), 1
    from public.player_answers a
    join public.game_rounds r on r.id = a.round_id
    where r.session_id = p_session_id and a.user_id = v_user
    on conflict (session_id, user_id) do nothing;
    update public.game_sessions
    set status = 'completed', state_version = state_version + 1, completed_at = v_now
    where id = p_session_id;
  end if;
  return app_private.solo_snapshot(p_session_id);
end;
$$;

-- PostgREST exposes only the public wrappers. The definer functions stay outside
-- the exposed API schema and verify auth.uid() and solo ownership themselves.
create function public.start_solo_game(p_game_slug text default 'bible-trivia')
returns uuid language sql security invoker set search_path = '' as $$
  select app_private.start_solo_game(p_game_slug);
$$;
create function public.get_solo_snapshot(p_session_id uuid)
returns jsonb language sql security invoker set search_path = '' as $$
  select app_private.solo_snapshot(p_session_id);
$$;
create function public.submit_solo_answer(p_session_id uuid, p_option_id text)
returns jsonb language sql security invoker set search_path = '' as $$
  select app_private.submit_solo_answer(p_session_id, p_option_id);
$$;
create function public.advance_solo_round(p_session_id uuid)
returns jsonb language sql security invoker set search_path = '' as $$
  select app_private.advance_solo_round(p_session_id);
$$;

revoke all on all functions in schema app_private from public, anon;
grant execute on all functions in schema app_private to authenticated;
revoke all on function public.start_solo_game(text) from public, anon;
revoke all on function public.get_solo_snapshot(uuid) from public, anon;
revoke all on function public.submit_solo_answer(uuid, text) from public, anon;
revoke all on function public.advance_solo_round(uuid) from public, anon;
grant execute on function public.start_solo_game(text), public.get_solo_snapshot(uuid),
  public.submit_solo_answer(uuid, text), public.advance_solo_round(uuid)
  to authenticated;
