# 02 — Technical requirements (TRD)

**Status:** proposed architecture · **Runtime:** browser client + managed backend

## Stack

| Layer | MVP choice | Reason |
|---|---|---|
| Web app | Next.js App Router, React, TypeScript | Route-based UI, server rendering where useful, deployable web app |
| UI | Tailwind CSS, accessible headless primitives, original SVG game icons | Reusable blue arcade panels, beveled controls, and accessible interaction states |
| Client state | React state/context initially; Zustand only if shared UI state becomes unwieldy | Avoid duplicating authoritative server state |
| Backend | Supabase Auth, PostgreSQL, Realtime, SQL RPC | Shared identity, durable transactions, synchronized events |
| Server boundary | Next.js server routes/actions for authenticated orchestration; SQL functions for atomic game mutations | Keep privileged logic off the browser |
| Hosting | Vercel for web; managed Supabase project | Fast deployment and preview environments |
| Motion/sound | CSS first; Motion and Howler only when needed | Preserve performance and accessibility |

The architecture depends on Supabase Auth anonymous identities, Postgres RLS, and private Realtime channel authorization. Official references: [anonymous sign-ins](https://supabase.com/docs/guides/auth/auth-anonymous), [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security), [Realtime authorization](https://supabase.com/docs/guides/realtime/authorization), and [Next.js App Router](https://nextjs.org/docs/app).

## System boundaries

```mermaid
flowchart LR
  Phone[Phone or desktop browser] --> Web[Next.js app]
  Web --> Auth[Supabase Auth]
  Web --> API[Server routes / RPC]
  API --> DB[(PostgreSQL)]
  DB --> RT[Supabase Realtime]
  RT --> Phone
```

The browser may read only published catalogue data and its authorized match projection. It may call permitted mutations but cannot write scores, room status, deadlines, or correct answers directly. The service secret is server-only; public client config is limited to the project URL and publishable key.

## Data and content

- Questions have a lifecycle: draft → reviewed → published → retired. Only published questions can enter a match.
- Answer keys and explanations stay in protected tables/functions until a round closes. A client-readable question payload must omit correct option IDs.
- Content includes `source_reference` and, for scripture, `translation_code` and `content_license_note`. Use a public-domain or licensed translation before release.
- Question snapshots or immutable published revisions keep old match results interpretable after edits.
- All timestamps are UTC in storage; UI formats local time. Room deadlines are generated on the server.

## Visual implementation requirements

- Implement the palette and component rules in [the design direction](09-design-direction.md) as shared CSS tokens and components. The [screen concept board](../design/screen-concepts.html) is a visual target, not production code.
- Build reusable `ArcadeButton`, `GamePanel`, `GameIconFrame`, `StatusBadge`, `AnswerChoice`, and `ProgressMeter` components. Their focus, pressed, loading, disabled, correct, and incorrect states must be designed and keyboard accessible.
- Use original SVG or licensed artwork. The references convey a style; their branded characters, loot and currency motifs, and reward claims are outside this game's content.
- Keep the heavy outlined display style to short headings and scores. Render questions and explanations in a readable sans serif. Check contrast and reduced-motion behavior on rendered phone and desktop screens.

## Authentication and authorization

- Permanent accounts use Supabase Auth email/password. Quick Play uses `signInAnonymously()` and a nickname profile. Anonymous users have the `authenticated` database role, so policies must explicitly check the `is_anonymous` JWT claim where permanent-only access is required.
- An anonymous identity can be lost on sign-out, browser data clearing, or another device. The UI must not promise durable guest progress.
- Room membership is verified for all room reads and private Realtime subscriptions. A room code is an invitation locator, not sufficient authorization to read all room data.
- Validate nickname, room code, game ID, answer option, and rate limits at the server boundary. Never trust a browser-sent score, deadline, player ID, or host flag.
- Privileged SQL functions use a fixed `search_path`, caller identity checks, explicit grants, and tests for cross-room access. RLS remains enabled on client-facing tables.

## Reliability and performance targets

| Area | Target for MVP |
|---|---|
| Room size | 2–10 players; reject further joins atomically |
| Join/start | Clear result within 3 seconds on normal mobile internet |
| Gameplay sync | State event visible to connected players within 2 seconds in the demonstration environment |
| Deadline fairness | Server timestamp decides acceptance; client countdown is display only |
| Refresh | Re-fetch authoritative snapshot and resume without duplicate score |
| Data recovery | Completed matches durable in PostgreSQL; events may be replayed by fetching snapshot |

These are acceptance targets, not provider guarantees. Load test and actual church-network test determine whether the deployment meets them.

## Environments and delivery

- Separate local/staging/production Supabase projects if available; migrations and seed scripts are versioned. No production service keys in the client or repository.
- CI: typecheck, lint, unit tests for pure scoring/round logic, integration tests for RPC and RLS, then a browser smoke flow.
- Deploy staging first. Check Auth redirect URLs, allowed origins, database migrations, published question count, and private Realtime access before production.
- Keep a server-side repository interface (`GameRepository` / `RoomGateway`) so a future Node service can replace orchestration while retaining PostgreSQL and Auth. Migrate only after measured limits justify it.

## Operational risks

Anonymous sign-ins currently have an IP-based default rate limit, which matters when church members share Wi-Fi; test the actual configuration and use abuse controls. Supabase documents a default of 30 requests/hour per IP and recommends CAPTCHA/Turnstile for abuse prevention: [anonymous sign-ins](https://supabase.com/docs/guides/auth/auth-anonymous). Do not assume a plan's quoted connection/message limits are a performance promise; check the selected project's live settings before the event.
