# Local gameplay and remaining release work

## Playable on localhost

- Quick Play starts a 10-question Bible Trivia Easy run with an anonymous Supabase identity and durable server-side scoring. The guest name stays in browser storage.
- The library offers Bible Trivia and Who Am I? in solo or group play. General Knowledge remains visibly Coming soon.
- Bible Trivia has separate easy, medium, and hard banks. Who Am I? reveals original clues over time: easy starts with two, medium with one and later hints, hard with one and a late second hint.
- A host can create a room code and link; 2–10 players can join, ready up, and play synchronized rounds. New rooms use atomic Supabase functions and database state, so all deployed app instances see the same room. The server accepts one answer per player before the deadline and shows the same question and final ranking to everyone.
- The room lobby shows a copyable invite URL and code. New invites use `/join/ROOMCODE`, which opens a dedicated name-and-join screen immediately. On localhost the invite uses this computer's local network address; after deployment it uses the site's public domain.
- In the lobby, the host can set Easy, Medium, or Hard difficulty and enter 1–50 Bible Trivia questions or 1–10 Who Am I? questions, plus 5–120 seconds per question. The 50 Bible Trivia questions are unique across the existing banks; longer runs prioritize the chosen level and then include questions from the other levels. Saving a change refreshes the room's question deck and clears every player's Ready status. Guests see the saved settings, and the server uses them for every round.
- Solo Bible Trivia players can choose the same settings before starting. They can leave an unfinished game from the play screen; the session is cancelled and does not record a result.
- A three-stage journey tracks completed games, best single-run score, and play across both Bible modes in the current browser.
- Selecting a game opens its setup screen with Easy/Medium/Hard and separate Solo and Team actions. The journey path appears there after game selection.
- Correct and incorrect answers have distinct gentle sound cues. Players can turn sounds on or off from Game settings; the choice is stored in this browser.
- Completing a new journey milestone opens a congratulatory popup and in-app notification.

## Boundaries

The local medium/hard and Who Am I? solo game service and legacy room fallback are development prototypes. Their game state lives in process memory and is disabled outside development. New group rooms use Supabase and work across deployed server instances. Journey progress still lives in browser storage; group results are not yet written to account history. Bible Trivia Easy solo uses authoritative Supabase RPCs for registered and guest players.

## Gate 2 path

Group room commands and membership checks now use Supabase RPCs. The app polls snapshots once a second; private Realtime notifications can reduce polling later. Complete ten-device and long-run tests before a public launch. Manual linking is required before guest results can be upgraded into a permanent account. The remaining solo modes (Bible Trivia medium/hard and Who Am I?) still need a persistent backend before they can be played on Vercel.
