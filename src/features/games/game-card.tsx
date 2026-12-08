type Props = {
  title: string;
  category: string;
  icon: string;
  description: string;
  playable?: boolean;
  busy?: boolean;
  resume?: boolean;
  onPlay?: () => void;
  actionLabel?: string;
};

export function GameCard({
  title,
  category,
  icon,
  description,
  playable,
  busy,
  resume,
  onPlay,
  actionLabel,
}: Props) {
  return (
    <article className="game-card">
      <div className="game-icon" aria-hidden="true">
        {icon}
      </div>
      <span className="game-category">{category}</span>
      <h3>{title}</h3>
      <p>{description}</p>
      {playable ? (
        <button className="arcade-button" onClick={onPlay} disabled={busy}>
          {busy ? "Starting…" : (actionLabel ?? (resume ? "Continue game →" : "Play game →"))}
        </button>
      ) : (
        <span className="badge">Coming soon</span>
      )}
    </article>
  );
}
