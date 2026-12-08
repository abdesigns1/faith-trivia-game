import { GameCard } from "./game-card";

export function HomeView({
  onGames,
  onPlay,
  onWhoAmI,
  busy,
  resume,
}: {
  onGames: () => void;
  onPlay: () => void;
  onWhoAmI: () => void;
  busy: boolean;
  resume: boolean;
}) {
  return (
    <>
      <section className="hero" aria-labelledby="hero-title">
        <div className="hero-copy">
          <span className="eyebrow">PLAY TOGETHER · GROW TOGETHER</span>
          <h1 id="hero-title">
            A little fun.
            <br />
            <span>A lot of faith.</span>
          </h1>
          <p>Find your spark in a lively Bible Trivia challenge. Ten questions. One fun run.</p>
          <button className="arcade-button" onClick={onGames}>
            Explore the games <span aria-hidden="true">→</span>
          </button>
        </div>
        <div className="hero-art" aria-hidden="true">
          <div className="art-orbit" />
          <div className="art-token token-star">✦</div>
          <div className="art-token token-question">?</div>
          <div className="art-token token-book">▣</div>
        </div>
      </section>
      <section className="games-section">
        <span className="eyebrow">READY TO PLAY</span>
        <h2>Pick your challenge</h2>
        <div className="game-grid">
          <GameCard
            title="Bible Trivia"
            category="Biblical Games"
            icon="✦"
            description="Ten quick questions from across Scripture."
            playable
            actionLabel="Play game →"
            onPlay={onPlay}
            busy={busy}
            resume={resume}
          />
          <GameCard
            title="Who Am I?"
            category="Biblical Games"
            icon="?"
            description="Guess the Bible character as clues appear."
            playable
            actionLabel="Play game →"
            onPlay={onWhoAmI}
            busy={busy}
          />
        </div>
      </section>
    </>
  );
}
