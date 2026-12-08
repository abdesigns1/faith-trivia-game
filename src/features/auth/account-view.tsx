"use client";

import { useState, type FormEvent } from "react";
import type { User } from "@supabase/supabase-js";
import { GameHistory } from "./game-history";

type Props = {
  user: User | null;
  nickname: string;
  upgradePending: boolean;
  busy: boolean;
  onQuickPlay: (name: string) => void;
  onCredentials: (mode: "signin" | "signup", email: string, password: string, name: string) => void;
  onUpgradeEmail: (email: string) => void;
  onUpgradePassword: (password: string) => void;
  onSignOut: () => void;
  onGames: () => void;
};

export function AccountView({
  user,
  nickname,
  upgradePending,
  busy,
  onQuickPlay,
  onCredentials,
  onUpgradeEmail,
  onUpgradePassword,
  onSignOut,
  onGames,
}: Props) {
  const [mode, setMode] = useState<"signin" | "signup">("signin");
  const [guestName, setGuestName] = useState("");
  const [accountName, setAccountName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [upgradeEmail, setUpgradeEmail] = useState("");
  const [newPassword, setNewPassword] = useState("");

  const submitCredentials = (event: FormEvent) => {
    event.preventDefault();
    onCredentials(mode, email, password, accountName);
  };

  return (
    <section className="inner-page narrow">
      <span className="eyebrow">YOUR PLAYER PASS</span>
      <h1>{user ? "Your account" : "Jump into the fun"}</h1>
      {user ? (
        <div className="panel">
          <div className="avatar">✦</div>
          <h2>{nickname || "Player"}</h2>
          <p>{user.is_anonymous ? "Quick Play guest" : user.email}</p>
          {upgradePending ? (
            <form
              className="upgrade-form"
              onSubmit={(event) => {
                event.preventDefault();
                onUpgradePassword(newPassword);
              }}
            >
              <h3>Finish saving your progress</h3>
              <p>
                Check your email and open the confirmation link. Then return here and set a
                password. Your games stay with this player.
              </p>
              <label htmlFor="upgrade-password">New password</label>
              <input
                id="upgrade-password"
                type="password"
                autoComplete="new-password"
                minLength={6}
                value={newPassword}
                onChange={(event) => setNewPassword(event.target.value)}
                required
              />
              <button className="arcade-button full" disabled={busy}>
                Finish account setup →
              </button>
            </form>
          ) : user.is_anonymous ? (
            <form
              className="upgrade-form"
              onSubmit={(event) => {
                event.preventDefault();
                onUpgradeEmail(upgradeEmail);
              }}
            >
              <h3>Save your progress</h3>
              <p>
                Add an email to this guest player. After you confirm it, set a password to keep your
                scores and sign in on another device.
              </p>
              <label htmlFor="upgrade-email">Email</label>
              <input
                id="upgrade-email"
                type="email"
                autoComplete="email"
                value={upgradeEmail}
                onChange={(event) => setUpgradeEmail(event.target.value)}
                required
              />
              <button className="arcade-button full" disabled={busy}>
                Send confirmation email →
              </button>
            </form>
          ) : (
            <GameHistory userId={user.id} />
          )}
          <button className="arcade-button" onClick={onGames}>
            Choose a game →
          </button>
          <button className="text-button" onClick={onSignOut} disabled={busy}>
            Log out
          </button>
          {user.is_anonymous && (
            <p className="fine-print">
              A guest can keep playing on this device. If you log out or clear browser data before
              saving, you may lose access to the guest scores.
            </p>
          )}
        </div>
      ) : (
        <div className="account-grid">
          <div className="panel">
            <h2>Quick Play</h2>
            <p>No account form. Pick a name and start playing.</p>
            <label htmlFor="guest-name">Player name</label>
            <input
              id="guest-name"
              value={guestName}
              maxLength={24}
              onChange={(event) => setGuestName(event.target.value)}
              placeholder="Your nickname"
            />
            <button
              className="arcade-button full"
              onClick={() => onQuickPlay(guestName)}
              disabled={busy}
            >
              {busy ? "Starting…" : "Play as guest →"}
            </button>
          </div>
          <form className="panel" onSubmit={submitCredentials}>
            <h2>{mode === "signin" ? "Welcome back" : "Create account"}</h2>
            {mode === "signup" && (
              <>
                <label htmlFor="account-name">Player name</label>
                <input
                  id="account-name"
                  value={accountName}
                  maxLength={24}
                  onChange={(event) => setAccountName(event.target.value)}
                  placeholder="Your nickname"
                />
              </>
            )}
            <label htmlFor="email">Email</label>
            <input
              id="email"
              type="email"
              autoComplete="email"
              value={email}
              onChange={(event) => setEmail(event.target.value)}
              required
            />
            <label htmlFor="password">Password</label>
            <input
              id="password"
              type="password"
              autoComplete={mode === "signup" ? "new-password" : "current-password"}
              minLength={6}
              value={password}
              onChange={(event) => setPassword(event.target.value)}
              required
            />
            <button className="arcade-button full" disabled={busy}>
              {mode === "signin" ? "Sign in →" : "Create account →"}
            </button>
            <button
              className="text-button"
              type="button"
              onClick={() => setMode(mode === "signin" ? "signup" : "signin")}
            >
              {mode === "signin"
                ? "New here? Create an account"
                : "Already have an account? Sign in"}
            </button>
          </form>
        </div>
      )}
    </section>
  );
}
