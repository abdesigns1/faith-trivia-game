# Faith Trivia — project documentation

Faith Trivia is a mobile-first, church-friendly game platform for adults and young adults. It supports solo play, private 1-vs-1 and group rooms, account creation, and no-sign-up Quick Play. The product has two library sections: Biblical Games and General Fun Games.

This package contains the planning documents and the Phase 1 solo Bible Trivia implementation. Multiplayer remains planned. Decisions marked **proposed** need validation during the build. The target demonstration is assumed to be **Monday 14 or Tuesday 15 December 2026**, based on the referenced conversation. If the intended presentation was 7–8 December, use the one-game fallback in the implementation plan.

## Documents

1. [Product requirements](docs/01-prd.md)
2. [Technical requirements](docs/02-trd.md)
3. [Game engine architecture](docs/03-game-engine.md)
4. [App flow](docs/04-app-flow.md)
5. [Database schema and ERD](docs/05-database-schema.md)
6. [Multiplayer architecture](docs/06-multiplayer.md)
7. [Next.js folder structure](docs/07-project-structure.md)
8. [MVP implementation plan](docs/08-mvp-plan.md)
9. [Design direction and screen concepts](docs/09-design-direction.md)

Open [the screen concept board](design/screen-concepts.html) in a browser for a visual preview of the library, Quick Play, lobby, question and results screens.

The [Next.js app](README.md) is in this folder. It includes the blue arcade experience, account screens, Quick Play entry, and live solo Bible Trivia gameplay.

## Decisions to confirm during implementation

- The first public build should ship **Bible Trivia** and **General Knowledge Trivia** as playable games; the other three proposed games become stretch goals. This protects the multiplayer demonstration.
- Private rooms support **2–10 players**; solo sessions use the same round and scoring model without a room.
- Guest users use Supabase anonymous Auth. Their progress is temporary in the product experience, even though session rows must exist for game integrity. Linking that identity to a permanent account is a later feature.
- Quiz questions are curated and reviewed. Bible verse prompts include a named translation and reference; licensing must be checked before publishing verse text.
- Presentation Mode appears as a **Coming soon** card. It does not imply a working host or projector view.

## Reference basis

The product requirements come from the linked “Brainstorm Church Game” conversation. Its first three UI references shaped the initial concepts. Two newer references establish the current visual direction: bright arcade blue, navy panels, gold beveled buttons, bold outlined type, and illustrated game icons. The design document records how these inform Faith Trivia without copying their brands, characters, or reward claims.
