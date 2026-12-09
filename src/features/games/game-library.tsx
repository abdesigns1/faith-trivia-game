import { GameCard } from "./game-card";
import { gameCatalog, type PlayableMode } from "./game-catalog";

export type { Difficulty, PlayableMode } from "./game-catalog";

export function GameLibrary({ onSelect }: { onSelect: (mode: PlayableMode) => void }) {
  return (
    <section className="inner-page">
      <span className="eyebrow">THE GAME LIBRARY</span>
      <h1>Choose a game</h1>
      <p className="lead">Pick a Bible game to see its challenge path and choose how to play.</p>
      <div className="game-grid">
        {(Object.entries(gameCatalog) as [PlayableMode, (typeof gameCatalog)[PlayableMode]][]).map(
          ([mode, game]) => (
            <GameCard
              key={mode}
              {...game}
              playable
              actionLabel="Play game →"
              onPlay={() => onSelect(mode)}
            />
          ),
        )}
        <GameCard
          title="General Knowledge"
          category="General Fun Games"
          icon="◈"
          description="A mix of friendly topics for everyone."
        />
      </div>
    </section>
  );
}
