# 03 — Game engine architecture

**Goal:** one deterministic core for solo and room-based quiz games, with adapters for later mechanics.

## Layers

```mermaid
flowchart TB
  UI[Game screens and controls] --> Controller[Session controller]
  Controller --> Engine[Pure rules: state, validation, scoring]
  Controller --> Repo[Game repository]
  Repo --> DB[(Postgres functions and tables)]
  Repo --> Events[Realtime state events]
```

The engine has no browser, database, or clock dependency. The server passes in an explicit `now` for testable deadline checks. PostgreSQL functions are the authoritative implementation of mutation rules; matching TypeScript pure functions can drive previews and unit tests but never award points on the client.

## Canonical state machine

```mermaid
stateDiagram-v2
  [*] --> lobby: multiplayer room created
  [*] --> ready: solo created
  lobby --> ready: host starts
  ready --> question_open: start next round
  question_open --> reveal: deadline reached
  reveal --> question_open: more rounds
  reveal --> completed: final round
  lobby --> cancelled: room expires
  question_open --> cancelled: administrative cancellation
```

Transitions occur through functions that lock the session row and increment `state_version`. The client treats repeated or older events as no-ops and fetches a snapshot when a version is missed.

## Contract

```ts
type GameKind = 'multiple_choice' | 'clue_guess' | 'fill_blank' | 'word_scramble';
type SessionStatus = 'lobby' | 'ready' | 'question_open' | 'reveal' | 'completed' | 'cancelled';

interface PublicRound {
  roundId: string;
  index: number;
  prompt: string;
  options: { id: string; label: string }[];
  openedAt: string;
  deadlineAt: string;
  stateVersion: number;
}

interface GameRules {
  kind: GameKind;
  validateConfig(config: unknown): GameConfig;
  buildPublicRound(questionRevision: QuestionRevision, order: string[]): PublicRound;
  validateSubmission(input: unknown): Submission;
  score(answer: ProtectedAnswer, submission: Submission): number;
}
```

`QuestionRevision` and `ProtectedAnswer` are server-only types. The public projection has no correctness flag. P0 implements `multiple_choice` once and uses separate question sets for Bible and General Knowledge. The other three kinds are future adapters; their cards do not become playable until validation, scoring, content, and UI are complete.

## Round algorithm

1. At start, select reviewed/published question revisions, store their ordered IDs and a deterministic option order, and create a session. The same room order is reused by every member.
2. `open_round` stores `opened_at` and `deadline_at` in one transaction, advances status/version, and publishes only the public projection.
3. `submit_answer` checks caller membership, current state, matching round, valid option, `now() < deadline_at`, and absence of an existing answer. It stores the first accepted submission and calculates points server-side.
4. `close_round` is idempotent. After the deadline it writes missed-answer outcomes, publishes reveal data, and advances when the reveal period ends. A scheduled worker or host-triggered call may prompt it, but the function itself checks the server clock.
5. `complete_session` sums stored scores, calculates deterministic ranks, writes results once, and marks the session completed.

## Scoring and fairness

P0 scoring is 100 for correct and 0 for wrong/missed. Scores never depend on device clocks. The database enforces `unique(round_id, player_id)` and transaction locks prevent double submissions or two simultaneous round openings. A late submit receives a stable `ROUND_CLOSED` response and the current snapshot. Tie ranks are shared; display ordering within a tie can use nickname alphabetically without changing rank.

## Future extension points

`clue_guess` needs staged clue reveal and normalized accepted answers; `fill_blank` needs translation-specific accepted strings; `word_scramble` needs a deterministic letter set and normalization. These are separate mechanics, not cosmetic changes to multiple choice. Keep their parsers, validators, and fixtures isolated while reusing sessions, rooms, deadlines, results, and event handling.
