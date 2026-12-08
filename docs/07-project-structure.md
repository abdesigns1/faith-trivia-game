# 07 — Next.js folder structure

The first solo release uses one app route and feature folders. The larger route-group tree below remains a proposal for later multiplayer work. Shared game logic stays outside `app`.

```text
faith-trivia/
├── src/
│   ├── app/
│   │   ├── (public)/
│   │   │   ├── page.tsx                 # landing
│   │   │   ├── games/page.tsx           # library
│   │   │   ├── games/[slug]/page.tsx    # details
│   │   │   └── presentation/page.tsx    # coming soon
│   │   ├── (auth)/sign-in/page.tsx
│   │   ├── (auth)/sign-up/page.tsx
│   │   ├── (play)/quick-play/page.tsx
│   │   ├── (play)/join/page.tsx
│   │   ├── (play)/rooms/[roomId]/page.tsx
│   │   ├── (play)/sessions/[sessionId]/page.tsx
│   │   ├── (play)/sessions/[sessionId]/results/page.tsx
│   │   ├── (account)/history/page.tsx
│   │   ├── api/rooms/route.ts
│   │   └── layout.tsx
│   ├── components/
│   │   ├── ui/                       # accessible primitives
│   │   ├── catalog/                  # game cards, section filters
│   │   ├── lobby/                    # roster, code, ready state
│   │   ├── gameplay/                 # question, timer, answer choices
│   │   └── results/                  # score and rankings
│   ├── features/
│   │   ├── auth/                     # auth actions and guards
│   │   ├── catalog/                  # catalog queries
│   │   ├── rooms/                    # room commands, subscriptions
│   │   ├── sessions/                 # snapshot and answer commands
│   │   └── history/                  # permanent account history
│   ├── game-engine/
│   │   ├── types.ts
│   │   ├── state-machine.ts
│   │   ├── scoring.ts
│   │   ├── multiple-choice.ts
│   │   └── __tests__/
│   ├── lib/
│   │   ├── supabase/client.ts
│   │   ├── supabase/server.ts
│   │   ├── game-repository.ts       # backend abstraction
│   │   └── validation.ts
│   └── styles/
│       └── tokens.css
├── supabase/
│   ├── migrations/
│   ├── seed.sql
│   └── tests/                      # SQL/RLS checks
├── public/                         # original licensed assets only
├── tests/e2e/
├── .env.example
└── package.json
```

## Implemented Phase 1 layout

```text
src/
├── app/page.tsx                # screen composition and navigation
├── app/auth/callback/route.ts  # email confirmation
├── components/app/             # header, bottom navigation, toast
├── features/auth/             # player hook, account screen, history
├── features/games/            # landing, library, reusable game card
├── features/solo/             # solo hook, snapshot types, game screen
├── lib/supabase/              # typed browser and server clients
└── styles/                    # base, landing, game, mobile CSS
```

`npm run format` applies Prettier; `npm run format:check` runs in CI before lint and build. Account conversion updates the existing guest identity, so game rows keep their owner ID.

## Boundaries

- `app` composes screens and request boundaries. It must not own scoring rules or SQL.
- `features` exports typed use cases (`createRoom`, `joinRoom`, `submitAnswer`, `getSnapshot`) and hides Supabase response shapes from components.
- `game-engine` contains pure types/rules. Database functions remain authoritative for scoring and state transitions.
- `components` are presentational. Room and session hooks subscribe to Realtime, then reconcile against snapshots.
- `lib/supabase/server.ts` uses request-scoped cookies. Never import a privileged service client into browser modules.
- Migrations are the source of truth for schema, RLS, functions, and grants. Generated DB types can live in `src/lib/supabase/database.types.ts`.

The [Next.js App Router documentation](https://nextjs.org/docs/app) defines route and layout conventions. Exact package versions should be selected when implementation begins and recorded in the lockfile.
