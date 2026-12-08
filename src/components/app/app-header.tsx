export function AppHeader({
  name,
  onHome,
  onAccount,
  onSettings,
}: {
  name?: string;
  onHome: () => void;
  onAccount: () => void;
  onSettings: () => void;
}) {
  return (
    <header className="site-header">
      <button className="brand" onClick={onHome} aria-label="Faith Trivia home">
        <span className="brand-mark">✦</span>
        <span>
          FAITH <em>TRIVIA</em>
        </span>
      </button>
      <div className="header-actions">
        <button
          className="settings-button"
          onClick={onSettings}
          aria-label="Game settings"
          title="Game settings"
        >
          ⚙
        </button>
        <button className="profile-pill" onClick={onAccount}>
          {name ? `✦ ${name}` : "Sign in"}
        </button>
      </div>
    </header>
  );
}
