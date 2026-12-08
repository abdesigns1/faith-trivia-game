-- Faith Trivia Phase 0 foundation. Apply once to the Faith Trivia Supabase project.
-- Public catalog data is readable; match state and answer keys stay closed until
-- the Phase 1/2 RPCs and membership policies are implemented.

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text not null default 'Guest' check (
    nickname = btrim(nickname) and char_length(nickname) between 2 and 24
  ),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.game_sections (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug in ('biblical', 'general')),
  name text not null,
  sort_order integer not null unique
);

create table public.games (
  id uuid primary key default gen_random_uuid(),
  section_id uuid not null references public.game_sections(id),
  slug text not null unique,
  title text not null,
  description text not null,
  kind text not null check (kind in ('multiple_choice', 'clue_guess', 'fill_blank', 'word_scramble')),
  status text not null default 'coming_soon' check (status in ('coming_soon', 'published', 'retired')),
  supports_solo boolean not null default false,
  supports_room boolean not null default false,
  sort_order integer not null default 0
);

create table public.question_revisions (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null default gen_random_uuid(),
  game_id uuid not null references public.games(id),
  revision integer not null check (revision > 0),
  status text not null check (status in ('draft', 'reviewed', 'published', 'retired')),
  prompt text not null check (char_length(prompt) between 10 and 500),
  options_json jsonb not null check (
    case when jsonb_typeof(options_json) = 'array'
      then jsonb_array_length(options_json) = 4
      else false end
  ),
  source_reference text not null,
  translation_code text,
  content_license_note text not null,
  difficulty text not null default 'easy' check (difficulty in ('easy', 'medium', 'hard')),
  created_at timestamptz not null default now(),
  unique (question_id, revision)
);

create table public.answer_keys (
  question_revision_id uuid primary key references public.question_revisions(id) on delete cascade,
  correct_option_id text not null check (correct_option_id in ('A', 'B', 'C', 'D')),
  explanation text not null
);

create table public.game_rooms (
  id uuid primary key default gen_random_uuid(),
  game_id uuid not null references public.games(id),
  host_user_id uuid not null references public.profiles(id),
  code_hash text not null unique,
  status text not null default 'open' check (status in ('open', 'in_progress', 'completed', 'expired', 'cancelled')),
  max_players integer not null default 10 check (max_players between 2 and 10),
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);

create table public.room_players (
  room_id uuid not null references public.game_rooms(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  nickname_snapshot text not null,
  joined_at timestamptz not null default now(),
  is_ready boolean not null default false,
  left_at timestamptz,
  primary key (room_id, user_id)
);

create table public.game_sessions (
  id uuid primary key default gen_random_uuid(),
  game_id uuid not null references public.games(id),
  room_id uuid unique references public.game_rooms(id),
  solo_user_id uuid references public.profiles(id),
  status text not null check (status in ('lobby', 'ready', 'question_open', 'reveal', 'completed', 'cancelled')),
  state_version integer not null default 0 check (state_version >= 0),
  question_count integer not null check (question_count between 1 and 30),
  round_seconds integer not null check (round_seconds between 5 and 120),
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  check ((room_id is null) <> (solo_user_id is null))
);

create table public.game_rounds (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.game_sessions(id) on delete cascade,
  round_index integer not null check (round_index >= 1),
  question_revision_id uuid not null references public.question_revisions(id),
  option_order_json jsonb not null,
  opened_at timestamptz,
  deadline_at timestamptz,
  closed_at timestamptz,
  unique (session_id, round_index),
  check (deadline_at is null or opened_at is not null),
  check (deadline_at is null or deadline_at > opened_at)
);

create table public.player_answers (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.game_rounds(id) on delete cascade,
  user_id uuid not null references public.profiles(id),
  option_id text not null check (option_id in ('A', 'B', 'C', 'D')),
  submitted_at timestamptz not null default now(),
  is_correct boolean not null,
  points integer not null check (points >= 0),
  unique (round_id, user_id)
);

create table public.game_results (
  session_id uuid not null references public.game_sessions(id) on delete cascade,
  user_id uuid not null references public.profiles(id),
  score integer not null check (score >= 0),
  correct_count integer not null check (correct_count >= 0),
  rank integer not null check (rank > 0),
  created_at timestamptz not null default now(),
  primary key (session_id, user_id)
);

create index question_revisions_selection_idx on public.question_revisions(game_id, status, difficulty);
create index game_rooms_lookup_idx on public.game_rooms(code_hash, status, expires_at);
create index room_players_user_idx on public.room_players(user_id, room_id);
create index game_rounds_order_idx on public.game_rounds(session_id, round_index);
create index game_results_history_idx on public.game_results(user_id, created_at desc);

create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare desired_nickname text;
begin
  desired_nickname := nullif(btrim(new.raw_user_meta_data ->> 'nickname'), '');
  if desired_nickname is null or char_length(desired_nickname) not between 2 and 24 then
    desired_nickname := 'Guest';
  end if;
  insert into public.profiles (id, nickname) values (new.id, desired_nickname)
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- If identities already exist, give each one a profile without overwriting it.
insert into public.profiles (id, nickname)
select id, 'Guest' from auth.users on conflict (id) do nothing;

create function public.touch_profile_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_updated_at
before update on public.profiles
for each row execute function public.touch_profile_updated_at();

create function public.protect_published_question() returns trigger
language plpgsql set search_path = '' as $$
begin
  if old.status = 'published' then
    raise exception 'Published question revisions are immutable';
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

create trigger protect_published_question
before update or delete on public.question_revisions
for each row execute function public.protect_published_question();

alter table public.profiles enable row level security;
alter table public.game_sections enable row level security;
alter table public.games enable row level security;
alter table public.question_revisions enable row level security;
alter table public.answer_keys enable row level security;
alter table public.game_rooms enable row level security;
alter table public.room_players enable row level security;
alter table public.game_sessions enable row level security;
alter table public.game_rounds enable row level security;
alter table public.player_answers enable row level security;
alter table public.game_results enable row level security;

-- Only catalog fields and a caller's own profile are exposed in Phase 0.
create policy game_sections_public_read on public.game_sections
for select to anon, authenticated using (true);
create policy games_public_read on public.games
for select to anon, authenticated using (true);
create policy profiles_owner_read on public.profiles
for select to authenticated using ((select auth.uid()) = id);
create policy profiles_owner_update on public.profiles
for update to authenticated using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

grant select on public.game_sections, public.games to anon, authenticated;
grant select on public.profiles to authenticated;
grant update (nickname) on public.profiles to authenticated;
revoke all on public.question_revisions, public.answer_keys, public.game_rooms,
  public.room_players, public.game_sessions, public.game_rounds,
  public.player_answers, public.game_results from public, anon, authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.touch_profile_updated_at() from public, anon, authenticated;
revoke all on function public.protect_published_question() from public, anon, authenticated;

insert into public.game_sections (slug, name, sort_order) values
  ('biblical', 'Biblical Games', 1),
  ('general', 'General Fun Games', 2);

insert into public.games (section_id, slug, title, description, kind, status, supports_solo, supports_room, sort_order)
select s.id, g.slug, g.title, g.description, g.kind, 'coming_soon', g.supports_solo, g.supports_room, g.sort_order
from (values
  ('biblical', 'bible-trivia', 'Bible Trivia', 'Questions and stories from Scripture.', 'multiple_choice', true, true, 1),
  ('biblical', 'who-am-i', 'Who Am I?', 'Guess Bible characters from clues.', 'clue_guess', true, true, 2),
  ('biblical', 'complete-the-scripture', 'Complete the Scripture', 'Fill in missing words from a verse.', 'fill_blank', true, true, 3),
  ('general', 'general-knowledge', 'General Knowledge Trivia', 'Friendly questions from many subjects.', 'multiple_choice', true, true, 1),
  ('general', 'word-scramble', 'Word Scramble', 'Put mixed-up letters in order.', 'word_scramble', true, true, 2)
) as g(section_slug, slug, title, description, kind, supports_solo, supports_room, sort_order)
join public.game_sections s on s.slug = g.section_slug;
