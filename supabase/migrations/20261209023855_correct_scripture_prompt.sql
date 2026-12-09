-- Keep the Psalm 23 fill-in sentence grammatically and biblically accurate.
update app_private.live_room_questions
set content = jsonb_set(
  content,
  '{prompt}',
  to_jsonb('The LORD is my shepherd; I shall not ___.'::text)
)
where mode = 'complete-the-scripture'
  and content->>'prompt' = 'The LORD is my shepherd; I shall ___.';
