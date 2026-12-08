# 05 — Database schema and ERD

**Design rule:** Auth owns identities; app tables own profiles and game data. All client-facing tables have RLS enabled. IDs are UUID except human room codes.

## ERD

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : owns
  GAME_SECTIONS ||--o{ GAMES : groups
  GAMES ||--o{ QUESTION_REVISIONS : contains
  GAMES ||--o{ GAME_ROOMS : selected_for
  GAMES ||--o{ GAME_SESSIONS : played_as
  GAME_ROOMS ||--o{ ROOM_PLAYERS : includes
  GAME_ROOMS o|--|| GAME_SESSIONS : starts
  GAME_SESSIONS ||--o{ GAME_ROUNDS : has
  QUESTION_REVISIONS ||--o{ GAME_ROUNDS : used_by
  GAME_ROUNDS ||--o{ PLAYER_ANSWERS : receives
  GAME_SESSIONS ||--o{ GAME_RESULTS : produces
  PROFILES ||--o{ ROOM_PLAYERS : joins
  PROFILES ||--o{ PLAYER_ANSWERS : submits
  PROFILES ||--o{ GAME_RESULTS : earns
```

## Tables

| Table | Main columns and constraints | Access |
|---|---|---|
| `profiles` | `id` PK/FK `auth.users`, `nickname`, `created_at`, `updated_at`; nickname 2–24 chars | Owner reads/updates safe fields; room members can see projected nickname |
| `game_sections` | `id`, `slug` unique (`biblical`, `general`), `name`, `sort_order` | Public read |
| `games` | `id`, `section_id`, `slug` unique, `title`, `kind`, `status` (`coming_soon`, `published`), `supports_solo`, `supports_room` | Public read of catalog fields |
| `question_revisions` | `id` PK, `question_id`, `game_id`, `revision`, `status`, `prompt`, `options_json`, `source_reference`, `translation_code`, `content_license_note`, `difficulty`; unique `(question_id,revision)` | Protected; only server selects published revisions |
| `answer_keys` | `question_revision_id` PK/FK, `correct_option_id`, `explanation` | Server only; reveal projection after deadline |
| `game_rooms` | `id`, `game_id`, `host_user_id`, `code_hash` unique, `status`, `max_players` check 2–10, `expires_at`, `created_at` | Members through safe RPC/snapshot; never expose hash |
| `room_players` | `(room_id,user_id)` PK, `nickname_snapshot`, `joined_at`, `is_ready`, `left_at` | Room members read roster projection; mutation via RPC |
| `game_sessions` | `id`, `game_id`, `room_id` nullable unique, `solo_user_id` nullable, `status`, `state_version`, `question_count`, `round_seconds`, `created_at`, `completed_at`; exactly one of room/solo owner | Members/solo owner read safe projection |
| `game_rounds` | `id`, `session_id`, `round_index`, `question_revision_id`, `option_order_json`, `opened_at`, `deadline_at`, `closed_at`; unique `(session_id,round_index)` | Safe projection via snapshot only |
| `player_answers` | `id`, `round_id`, `user_id`, `option_id`, `submitted_at`, `is_correct`, `points`; unique `(round_id,user_id)` | Own answer projection; server writes |
| `game_results` | `(session_id,user_id)` PK, `score`, `correct_count`, `rank`, `created_at` | Session participants; history for permanent owner |

Use `code_hash` for a normalized high-entropy invitation code; the raw code is shown only on creation and stored client-side by the host. An alternate implementation can store a code with a short expiry if lookup needs it, but it must be rate limited. The public join function hashes the submitted code, finds an open unexpired room, and returns only membership-safe details after a successful join.

## Indexes and invariants

- Index `question_revisions(game_id,status,difficulty)`, `game_rooms(code_hash,status,expires_at)`, `room_players(user_id,room_id)`, `game_rounds(session_id,round_index)`, `game_results(user_id,created_at desc)`.
- Foreign keys prevent orphaned rows. `room_id` and `solo_user_id` XOR check on sessions. `state_version >= 0`, scores non-negative, rank positive.
- `start_room`, `join_room`, `submit_answer`, `advance_round`, and `finalize_session` run as atomic database functions. Each locks the relevant room/session row before checking and changing state.
- A published question revision is immutable. Editing creates a new revision; this protects results and explanations for completed games.

## Access policy matrix

| Data | Guest/permanent player | Room member | Host | Admin service |
|---|---|---|---|---|
| Catalogue | Read published fields | Read | Read | Write |
| Profile | Own safe fields | Other members' nickname projection | Same | Manage under policy |
| Room/session snapshot | Own solo only | Read own room | Read own room | Manage |
| Answer key before reveal | None | None | None | Read |
| Submit answer | Own, via function | Own, via function | Own, via function | Controlled write |
| Scores/results | Own solo | Current/completed room | Same | Manage |
| Permanent history | Own, if non-anonymous | Own | Own | Manage |

Use a dedicated `get_session_snapshot` function or server route to return only allowed fields by state. Do not grant direct SELECT on protected question/answer tables. A `security definer` function can bypass RLS depending on its owner, so every such function must verify `auth.uid()` and membership internally, set a fixed `search_path`, and have narrow `EXECUTE` grants. See [Supabase RLS guidance](https://supabase.com/docs/guides/database/postgres/row-level-security).

## Migration order

Sections/games → profile trigger and policy → question revisions/answer keys → rooms/players → sessions/rounds/answers/results → functions → RLS and Realtime policies → seed data. Test unauthorized cross-room reads, guest restrictions, duplicate submissions, and late submissions before deploying.
