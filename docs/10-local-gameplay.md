# Local gameplay and remaining release work

## Playable on localhost

- Quick Play starts a 10-question Bible Trivia Easy run with an anonymous Supabase identity and durable server-side scoring. The guest name stays in browser storage.
- The library offers Bible Trivia, Who Am I?, Complete the Scripture, Spin the Wheel, Guess the Bible Story, and Church Feud in solo or group play. General Knowledge remains visibly Coming soon.
- Spin the Wheel pauses before each question. The solo player or room host spins a shared eight-book wheel; its Bible book selects one unused question, and the answer timer starts after the wheel stops.
- Bible Trivia has separate easy, medium, and hard banks. Who Am I? reveals original clues over time: easy starts with two, medium with one and later hints, hard with one and a late second hint.
- A host can create a room code and link; 2–10 players can join, ready up, and play synchronized rounds. New rooms use atomic Supabase functions and database state, so all deployed app instances see the same room. The server accepts one answer per player before the deadline and shows the same question and final ranking to everyone.
- The room lobby shows a copyable invite URL and code. New invites use `/join/ROOMCODE`, which opens a dedicated name-and-join screen immediately. On localhost the invite uses this computer's local network address; after deployment it uses the site's public domain.
- In the lobby, the host can set Easy, Medium, or Hard difficulty and enter 1–50 Bible Trivia questions or 1–10 questions for each other game, plus 5–120 seconds per question. The 50 Bible Trivia questions are unique across the existing banks; longer runs prioritize the chosen level and then include questions from the other levels. Saving a change refreshes the room's question deck and clears every player's Ready status. Guests see the saved settings, and the server uses them for every round.
- Solo players can choose the same settings before starting. They can leave an unfinished game from the play screen. Bible Trivia solo uses the original Supabase session engine and account history; the other modes use the persistent room engine with one player and record journey progress in this browser.
- A three-stage journey tracks completed games, best single-run score, and play across multiple Bible modes in the current browser.
- Selecting a game opens its setup screen with Easy/Medium/Hard and separate Solo and Team actions. The journey path appears there after game selection.
- Correct and incorrect answers have distinct gentle sound cues. Players can turn sounds on or off from Game settings; the choice is stored in this browser.
- Completing a new journey milestone opens a congratulatory popup and in-app notification.

## Boundaries

The legacy local game service is a development prototype. New group rooms and non-trivia solo sessions use Supabase and work across deployed server instances. Journey progress still lives in browser storage; group and new-game solo results are not yet written to account history. Church Feud's top answers are curated house-board choices, not actual congregation survey results.

## Gate 2 path

Group room and new-game solo commands use Supabase RPCs. The app polls snapshots once a second; private Realtime notifications can reduce polling later. Complete ten-device and long-run tests before a public launch. Manual linking is required before guest results can be upgraded into a permanent account. Add authored question banks and per-game scoring rules before treating these starter games as a full content release.
