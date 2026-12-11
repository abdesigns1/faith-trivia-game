# 01 — Product requirements (PRD)

**Status:** proposed MVP specification · **Audience:** product, design, engineering, QA

## Product goal

Make church-friendly games easy to start and enjoyable for adults and young adults, whether playing alone or with people in the same room or elsewhere. The MVP should demonstrate a complete path from discovery through a synchronized game to results on phones.

## Users and jobs

| User | Job | Success condition |
|---|---|---|
| Guest player | Start quickly without registration | Choose a nickname and enter solo play or a room in under a minute |
| Registered player | Keep identity and results | Sign up, sign in/out, see completed matches and personal best |
| Room host | Bring 2–10 people into one game | Configure, share a code, see readiness, start, and see final results |
| Church organizer | Run a reliable short activity | All players see the same round and an agreed result |

## Scope and priorities

**P0, demonstration release:** responsive library with Biblical Games and General Fun Games; email/password registration and sign in/out; Quick Play with nickname; Bible Trivia and General Knowledge Trivia using one multiple-choice engine; solo play; private 1-vs-1 and 3–10 player rooms; room code/link, lobby, ready state, host start; synchronized questions, timed answers, server scoring, final results; basic history for permanent accounts; Presentation Mode Coming soon card.

**P1, after P0 is stable:** Who Am I?, Complete the Scripture, Word Scramble; profile statistics and broader question filters; guest identity linking; richer animations and sound. These are intended library entries, but their cards must say “Coming soon” until playable.

**8 December scope update:** The owner requested selectable Easy, Medium, and Hard levels, a visible challenge path, and an additional Bible game during local testing. The current localhost build includes a playable clue-reveal version of Who Am I?, three level settings, and a three-milestone journey. These additions do not replace the P0 multiplayer reliability gate or the planned persistent Supabase implementation.

**Additional library update:** Complete the Scripture, Spin the Wheel, Guess the Bible Story, and Church Feud now have playable ten-question starter banks for solo and private rooms. In Spin the Wheel, the solo player or room host spins before each question; the wheel lands on a Bible book and draws a remaining question from that book. The answer timer begins after the wheel stops. Church Feud uses curated house-board answers; an actual congregation survey workflow remains future work.

**Later:** team battle, projector presentation, public matchmaking, tournaments, custom church question banks, achievements, chat, native apps. A “Coming soon” card must not lead to a broken setup flow.

## Functional requirements

| ID | Requirement | Acceptance criterion |
|---|---|---|
| F01 | Browse two top-level sections and game cards | Every card names mode and availability; playable cards open details |
| F02 | Create account, sign in, sign out | Email/password flow works; protected history is available only to its owner |
| F03 | Quick Play | Guest enters a 2–24 character nickname; anonymous session persists across normal navigation |
| F04 | Solo game | Player chooses a playable game, starts a fixed-length match, answers each question once, and receives results |
| F05 | Create/join room | Host obtains a code and invitation link; invitee joins with code; full/expired rooms refuse entry clearly |
| F06 | Lobby | Members see roster, readiness, configuration and host; only host can start when minimum players are ready |
| F07 | Shared gameplay | All room members get the same question order and server deadline; each submitted answer is accepted at most once |
| F08 | Results | Final score and rank come from stored submissions; ties have a deterministic shared-rank rule |
| F09 | History | Permanent users can see past games; guest results remain visible for the current session but are not promised after logout/device loss |
| F10 | Recovery | Refresh/reconnect restores the current room state and prevents a second answer |
| F11 | Difficulty | Player chooses Easy, Medium, or Hard before starting; Bible Trivia uses distinct question sets and Who Am I? varies clue reveal timing |
| F12 | Challenge path | Player sees three ordered goals and progress updates after completed games on the same browser |
| F13 | Sound preferences | Correct and wrong answers have distinct gentle sounds; player can turn them off or back on in Game settings and the choice persists on the device |
| F14 | Milestone celebration | A newly completed challenge stage triggers an in-app notification and celebratory popup after results |

## Game rules for P0

- One question appears per round with four answer options. The room sees the same options in the same order; question order is fixed when the match starts.
- Default: 10 questions, 10 seconds each for solo or 20 seconds each for a group room, 100 points for a correct answer, 0 otherwise. Players can edit the timer before play. Speed bonus is **not** in P0, avoiding timing unfairness on variable connections.
- The server accepts a submission only before the stored round deadline and only once per player. An unanswered round scores 0.
- After the deadline, show the correct answer and a short explanation, then advance. Result ranking is score descending, then count of correct answers descending; exact ties share rank.
- Solo and multiplayer use identical answer evaluation. No money, prizes, or purchases are implied.

## Experience requirements

- Faith Trivia's visual baseline is the **blue arcade style** in [the design direction](09-design-direction.md): bright blue surfaces, navy bordered panels, gold beveled primary buttons, chunky outlined display headings, and original framed game icons. The linked screen board shows the intended library, Quick Play, lobby, gameplay, and results treatment.
- Mobile first; usable on a small phone and a desktop. Touch targets at least 44×44 CSS pixels.
- Text, timer, answer feedback, and connection state are visible without relying only on colour or sound.
- Support keyboard navigation, screen reader labels, reduced motion, and muted sound by default or a clear sound toggle.
- A visual acceptance pass checks consistent button states, icon labeling, readable question typography, and contrast on bright blue and gold surfaces at phone and desktop sizes.
- A church Wi-Fi test with 10 devices is part of the release gate. The app requires an internet connection for multiplayer.

## Success measures

For the demonstration: at least 10 invited devices can join one room, play a full 10-question match, reconnect after one refresh, and see identical final rankings. Track join success, round completion, answer rejection reasons, reconnects, and game completion without storing unnecessary personal data.

## Open decisions

Confirm the presentation date, the initial Bible translation/content rights, whether hosts may choose question count/time limit in P0, and whether history should exclude guest matches after an anonymous account is converted. Defaults above permit implementation to proceed.
