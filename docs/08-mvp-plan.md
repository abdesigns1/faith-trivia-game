# 08 — MVP implementation plan

**Planning assumption:** work begins Monday 7 December 2026; demonstration is Monday 14 or Tuesday 15 December. The earlier conversation explicitly left the date ambiguous. This plan prioritizes a reliable end-to-end game over the number of visible cards.

**Phase 0 progress (8 December):** Next.js and Supabase are connected; the schema, RLS rules, five catalog entries, and 30 referenced Bible Trivia questions are deployed. Database foundation checks pass and CI is configured in the repository. Deployment is intentionally deferred at the owner's request. Registered Bible Trivia solo play, account screens, and mobile styling work locally. Supabase Anonymous Sign-Ins and Manual Linking remain off. A development-only local game service now lets guests play immediately on localhost and supports a two-to-ten-player room prototype. It is not the durable Supabase multiplayer implementation required for the release gate.

## Release gates

| Gate | Deliverable | Exit check |
|---|---|---|
| 0 — Setup | Next.js app, Supabase project, CI, staging deploy, content shortlist | Staging opens on phone; migrations run cleanly |
| 1 — Solo loop | Auth + Quick Play, catalogue, Bible Trivia, shared engine, results | Guest and registered user can finish 10 questions; local guest scores are temporary |
| 2 — Multiplayer loop | Room code, lobby, ready/start, private Realtime, authoritative scoring | 2 then 10 devices complete the same match; localhost room prototype is in progress, private Realtime and durable state remain open |
| 3 — Polish/release | General Knowledge Trivia question bank, history, blue arcade component styling, responsive states, accessibility, recovery | Full demo script passes at venue or similar network |

## Work sequence

| Day | Focus | Concrete output |
|---|---|---|
| Mon 7 Dec | Repo/app setup, schema, Auth, content decisions | Working deploy and migrations; 30 reviewed Bible questions |
| Tue 8 Dec | Library, Quick Play, solo session/answer RPC | Bible Trivia playable alone end to end |
| Wed 9 Dec | Room create/join, membership policies, lobby | Two devices can join and ready up |
| Thu 10 Dec | Start, round transitions, Realtime reconciliation | Two-device full match with identical results |
| Fri 11 Dec | Ten-device test, reconnect, host recovery, fixes | Stable private group play |
| Sat 12 Dec | General Knowledge bank, history, UX/accessibility | Two playable games, account history |
| Sun 13 Dec | Content and regression review; freeze | Demo-ready release candidate and rollback deploy |
| Mon 14 / Tue 15 | Presentation | Run scripted solo and multiplayer demonstration |

This is an aggressive schedule, not a staffing estimate. Content review and real-device testing are on the critical path. If multiplayer is not stable by Thursday evening, keep General Knowledge as a second content set only after Friday's reliability fixes. Do not advertise P1 games as playable.

## First build checklist

- [ ] Initialize app and environment variables; deploy staging.
- [ ] Create schema migrations, seed sections/games, and RLS tests.
- [x] Implement email Auth and nickname validation. Quick Play runs through the localhost-only local game service while the Supabase guest provider is off.
- [ ] Review and seed at least 30 Bible Trivia and 30 General Knowledge questions, with sources and rights notes.
- [x] Implement solo sessions and server-scored answers.
- [ ] Implement atomic room creation/join/readiness/start.
- [ ] Implement private Realtime channel and snapshot recovery.
- [ ] Implement round closure, result calculation, and permanent-user history.
- [ ] Test keyboard, small phone, reduced motion, bad connection, and muted state.
- [ ] Review the five screen concepts against the implemented UI: palette, panel borders, button states, original icons, and text contrast.
- [ ] Run full 10-device venue rehearsal and record issues.

## Localhost implementation note

The local game service at `/api/local-game` runs only in `next dev`. It keeps game and room state in the Node process, uses an opaque browser cookie for each player, and advances group rounds from the server clock. It can be used for local UI and two-device rehearsal. Restarting the development server loses active matches; a deployed server will return 503 for this route. The next Gate 2 task is to port the verified commands to atomic Supabase functions, make room snapshots membership-safe, and add private Realtime notifications with snapshot reconciliation. Supabase Anonymous Sign-Ins must be enabled before guests can join that production path; Manual Linking is needed to upgrade guest accounts while retaining their identity.

## Demo script

1. Show the Biblical and General Fun Games sections and the Presentation Mode Coming soon card.
2. Start Bible Trivia through Quick Play without registering; complete a solo match.
3. Sign in as a registered host, create a room, share code/link, and have 2–10 guests join on phones.
4. Ready all players, start, answer several rounds, refresh one player mid-round, then finish and compare rankings.
5. Show the registered player's history and the General Knowledge Trivia entry.

## Fallback if the presentation is 7–8 December

Scope to one polished **Bible Trivia solo** flow and a clickable lobby/screen concept labeled as a prototype. Do not claim live multiplayer. If the intended presentation is 14–15 December, follow the gates above and treat multiplayer as the feature that must pass before expanding game count.

## Go/no-go checks

Ship only if wrong/late/duplicate answers cannot change score, answer keys stay protected until reveal, room membership blocks outsiders, full results match stored submissions, 10-device rehearsal completes, and the fallback demo works if Realtime temporarily fails. Keep the previous staging deploy available for rollback.
