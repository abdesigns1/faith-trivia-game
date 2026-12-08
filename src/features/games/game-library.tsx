import { GameCard } from "./game-card";

export type PlayableMode = "bible-trivia" | "who-am-i";
export type Difficulty = "easy" | "medium" | "hard";

export function GameLibrary({ onSelect }: { onSelect: (mode: PlayableMode) => void }) {
  return (
    <section className="inner-page">
      <span className="eyebrow">THE GAME LIBRARY</span>
      <h1>Choose a game</h1>
      <p className="lead">Pick a Bible game to see its challenge path and choose how to play.</p>
      <div className="game-grid">
        <GameCard
          title="Bible Trivia"
          category="Biblical Games"
          icon="✦"
          description="Choose up to 50 Scripture questions in a timed run."
          playable
          actionLabel="Play game →"
          onPlay={() => onSelect("bible-trivia")}
        />
        <GameCard
          title="Who Am I?"
          category="Biblical Games"
          icon="?"
          description="Identify people as clues appear."
          playable
          actionLabel="Play game →"
          onPlay={() => onSelect("who-am-i")}
        />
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
