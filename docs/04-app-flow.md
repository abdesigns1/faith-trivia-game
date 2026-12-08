# 04 — App flow

## Navigation map

```mermaid
flowchart TD
  Landing[Landing] --> Library[Game library]
  Landing --> Login[Sign in / create account]
  Landing --> Guest[Quick Play: nickname]
  Login --> Library
  Guest --> Library
  Library --> Biblical[Biblical Games]
  Library --> General[General Fun Games]
  Biblical --> Details[Game details]
  General --> Details
  Details --> Solo[Play solo]
  Details --> Create[Play as a team: create room]
  Details --> Join[Play as a team: join by code]
  Solo --> Play[Gameplay]
  Create --> Lobby[Room lobby]
  Join --> Lobby
  Lobby --> Play
  Play --> Results[Results]
  Results --> Milestone[Milestone popup when a new goal is met]
  Results --> Library
  Results --> History[History: registered accounts]
  Library --> Soon[Presentation Mode: Coming soon]
```

## Key journeys

**Guest solo:** Landing → Quick Play → nickname → library → Bible Trivia → solo setup → questions → results → play again. Show a discreet sign-up invitation after results; do not require account creation mid-game.

**Game selection on localhost:** Landing or library → tap **Play game** on a card → selected game's setup screen with Easy/Medium/Hard, Solo and Team choices, and the journey path. Quick Play from the player pass starts a default Bible Trivia run; selecting a game first preserves that selection through the guest name step. The header settings control saves the answer-sound preference on this browser. Newly earned journey goals show a notification and congratulatory popup after results.

**Guest multiplayer:** Open `/join/ROOMCODE` invitation link → enter player name → anonymous Supabase sign-in → room join → lobby → ready → host starts → question/reveal loop → results. A code can also be entered from game setup. If the invitation is expired, full, or invalid, show a recoverable error and a link to the library.

**Registered multiplayer host:** Sign in → game details → create room → choose available configuration → share code/link → see ready players → start → play → results → history. Only the current host sees Start. If the host leaves before start, transfer host to the earliest joined active member; if none remain, expire the room.

**Reconnect:** Any match screen → connection warning → reconnect channel → fetch `get_session_snapshot` → render current status and prior submitted answer → resume. Never derive resumed state from cached client events alone.

## Screen states that need designs

| Screen | Required states |
|---|---|
| Auth/Quick Play | idle, validating, loading, email error, nickname error |
| Library | loading, two sections, empty section, playable/coming soon cards |
| Join room | code entry, joining, invalid, full, expired |
| Lobby | host/member, ready/not ready, 2-player minimum, full, disconnected |
| Gameplay | waiting, question open, answer selected/submitting/submitted, timeout, reveal, reconnecting |
| Results | loading, solo summary, room ranking, tie, replay action |

## Routing behavior

Public landing and catalogue routes can be viewed without an identity. Starting a game or joining a room creates/uses an Auth identity. Permanent-only history/profile routes redirect guests to an explanation and sign-up route. Direct URLs to rooms and sessions always verify membership on the server before returning data.
