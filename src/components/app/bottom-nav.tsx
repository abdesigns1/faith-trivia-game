export type View = "home" | "games" | "setup" | "invite" | "account" | "play";

export function BottomNav({ view, onNavigate }: { view: View; onNavigate: (view: View) => void }) {
  return (
    <nav className="bottom-nav" aria-label="Main navigation">
      <button className={view === "home" ? "active" : ""} onClick={() => onNavigate("home")}>
        <span>⌂</span>Home
      </button>
      <button
        className={view === "games" || view === "setup" || view === "play" ? "active" : ""}
        onClick={() => onNavigate("games")}
      >
        <span>✦</span>Games
      </button>
      <button className={view === "account" ? "active" : ""} onClick={() => onNavigate("account")}>
        <span>◉</span>Profile
      </button>
    </nav>
  );
}
