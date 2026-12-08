# 09 — Design direction and screen concepts

The two newer references set the primary direction: **bright arcade blue**, deep navy panels, thick dark outlines, glossy beveled controls, gold primary buttons, lime success accents, bold white lettering, and collectible-style illustrated icons. The earlier purple references can inform a small secondary accent, but the main product should read blue and energetic. The desktop library reference still informs content hierarchy, adapted to this brighter arcade treatment. Faith Trivia needs original lettering and artwork; the attached images are visual references, not assets to copy.

## Visual system

| Token | Proposed value | Use |
|---|---|---|
| `--navy` | `#0B1745` | App canvas and panel shadows |
| `--panel` | `#123776` | Dark blue game panels |
| `--blue` | `#0879DB` | Main surface and navigation |
| `--blue-light` | `#2BB8F4` | Top edges, highlights, selected tabs |
| `--cyan` | `#4CE6ED` | Progress and information accents |
| `--gold` | `#FFC928` | Primary buttons and score emphasis |
| `--gold-shadow` | `#C26A09` | Gold button bevel |
| `--lime` | `#62D91B` | Ready/correct states and secondary action |
| `--white` | `#FFFFFF` | High-priority text |
| `--error` | `#E8495F` | Incorrect/failed state with icon and text |

### Shape and type

Use a heavy, rounded display face with a subtle dark outline or shadow for short headings and scores. Use a highly readable sans serif for questions, options, and explanations. Keep question text at least 20px on phones where practical. Panels have 3–4px navy borders, offset lower shadows, softly rounded corners, a brighter top edge, and restrained inner highlights. Large buttons use a distinct bevel: gold for the main action, blue for navigation, green for a confirmed/ready action, charcoal for secondary or disabled states. Preserve visible pressed, focus, loading, and disabled states; the button should still read as a button without animation.

### Icons and illustration

Create original miniature game objects with clear silhouettes, chunky outlines, saturated gradients, and a small specular highlight: a glowing book with a question mark for Bible Trivia, a globe or compass for General Knowledge, a character silhouette for Who Am I?, and letter tiles for Word Scramble. Place each inside a blue hexagonal or rounded-square frame. Use score stars, a timer, and a copy icon sparingly. Avoid currency, gems, energy, loot boxes, staking, and prizes: they appear in the references but are unrelated to Faith Trivia's rules. Use an original abstract starburst or geometric pattern behind cards, never the exact illustrations or names in the references.

### Accessibility

The vivid style must remain usable by adults of different ages. Keep generous spacing, at least 44×44 CSS pixel touch targets, visible labels beside icons, and high contrast on small text. Correctness and readiness need text plus an icon in addition to colour. Avoid putting long question copy in outlined display type. Check contrast on the actual rendered screens, especially yellow text on bright blue and white text on gold.

## Responsive behavior

- **Phone:** single-column layouts, bottom primary action, 2×2 answers only when labels fit; otherwise four full-width choices. Room code remains copyable.
- **Tablet/desktop:** horizontal navigation, two or three illustrated game cards per row, results beside match summary. Avoid a dense sidebar on phones.
- Animation: short button press and card feedback; celebration can be longer but must respect reduced motion. Provide a visible muted state.

## Screen concepts

### A. Library / dashboard

```text
┌────────────────────────────────────┐
│ Faith Trivia              [Profile]│
│ Play together. Grow together.      │
│ [Quick Play]  [Join with code]      │
│                                    │
│ BIBLICAL GAMES             [See all]│
│ ┌─────────────┐ ┌─────────────┐    │
│ │ Bible Trivia│ │ Who Am I?   │    │
│ │ Solo · Group│ │ Coming soon │    │
│ └─────────────┘ └─────────────┘    │
│ GENERAL FUN                [See all]│
│ ┌──────────────────────────────┐   │
│ │ General Knowledge Trivia     │   │
│ └──────────────────────────────┘   │
│ Presentation Mode · Coming soon    │
└────────────────────────────────────┘
```

Bright blue shell, deep navy cards, beveled tabs, and original framed game icons carry the new references. The two main categories are prominent.

### B. Quick Play / join

```text
┌────────────────────────────────────┐
│ ←                    Faith Trivia   │
│                                    │
│      Jump in with a nickname       │
│      [ Your nickname          ]     │
│      [ Continue as guest      ]     │
│                                    │
│      Have an account? Sign in      │
│      Joining a room? [Code]        │
└────────────────────────────────────┘
```

Use a large inset input and a gold beveled action. Label the guest experience clearly. Never suggest guest progress is durable.

### C. Multiplayer lobby

```text
┌────────────────────────────────────┐
│ ←   Bible Trivia · Private room    │
│       Code  K 7 M 4 P 9 T 2 [Copy] │
│       10 questions · 20 sec each   │
│                                    │
│ Players 4/10                       │
│ ● Victor       HOST · Ready        │
│ ● Ada          Ready               │
│ ○ Joy          Not ready           │
│ ● Tobi         Ready               │
│                                    │
│ [ I’m ready ]                      │
│ Host: [Start game] (disabled)      │
└────────────────────────────────────┘
```

The host sees why Start is disabled. Readiness and connectivity use words/icons as well as colour.

### D. Question and answer reveal

```text
┌────────────────────────────────────┐
│ Round 4/10       00:12   300 pts   │
│ ┌────────────────────────────────┐ │
│ │ Which river was Naaman told   │ │
│ │ to wash in?                   │ │
│ │ 2 Kings 5:10                  │ │
│ └────────────────────────────────┘ │
│ [ Jordan ]                         │
│ [ Nile ]                           │
│ [ Euphrates ]                      │
│ [ Tigris ]                         │
│                                    │
│ Answer submitted · waiting…        │
└────────────────────────────────────┘
```

Use a dark blue bordered question panel, a cyan timer/progress bar, and large blue answer buttons with strong selected states. The reveal states “Correct” or “Incorrect,” shows the answer and explanation, and never depends on confetti alone.

### E. Results

```text
┌────────────────────────────────────┐
│           Match complete!          │
│         You scored 700 / 1000      │
│      1  Ada          900           │
│      2  You          700           │
│      3  Joy          600           │
│                                    │
│ [ Play again ]  [Browse games]     │
└────────────────────────────────────┘
```

Use gold and cyan accents, a framed rank badge, and optional motion. In solo mode replace ranking with correct count and a personal-best comparison for permanent accounts.

## Asset guidance

Commission or generate original arcade-style game icons and card art. Make silhouettes legible at small mobile sizes and deliver transparent-background variants. Initial implementation can use CSS shapes and simple original SVGs, so art creation does not block the MVP. Do not copy characters, objects, or decorative compositions from the references.
