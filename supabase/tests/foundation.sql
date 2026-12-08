-- Read-only foundation checks. Every result should be true or the expected count.
select
  (select count(*) = 11 from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r' and c.relname in
   ('profiles','game_sections','games','question_revisions','answer_keys','game_rooms',
    'room_players','game_sessions','game_rounds','player_answers','game_results')
   and c.relrowsecurity) as all_app_tables_have_rls,
  (select count(*) = 2 from public.game_sections) as section_count_ok,
  (select count(*) = 5 from public.games) as game_count_ok,
  (select count(*) = 30 from public.question_revisions q
   join public.games g on g.id = q.game_id
   where g.slug = 'bible-trivia' and q.status = 'reviewed') as bible_questions_ok,
  (select count(*) = 30 from public.answer_keys) as answer_keys_ok,
  has_table_privilege('anon', 'public.games', 'SELECT') as catalog_publicly_readable,
  not has_table_privilege('anon', 'public.answer_keys', 'SELECT') as anon_cannot_read_answers,
  not has_table_privilege('authenticated', 'public.answer_keys', 'SELECT') as player_cannot_read_answers,
  not has_table_privilege('authenticated', 'public.question_revisions', 'SELECT') as player_cannot_read_protected_questions,
  not has_function_privilege('anon', 'public.rls_auto_enable()', 'EXECUTE') as anon_cannot_execute_rls_helper;
