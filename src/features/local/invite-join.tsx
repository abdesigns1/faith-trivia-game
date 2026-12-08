"use client";

import { useEffect, useRef, useState } from "react";

export function InviteJoin({
  code,
  busy,
  defaultName,
  joinError,
  onJoin,
  onEdit,
  onGames,
}: {
  code: string;
  busy: boolean;
  defaultName: string;
  joinError: string;
  onJoin: (code: string, name: string) => void;
  onEdit: () => void;
  onGames: () => void;
}) {
  const [name, setName] = useState("");
  const [error, setError] = useState("");
  const nameInput = useRef<HTMLInputElement>(null);
  useEffect(() => {
    const savedName = sessionStorage.getItem(`faith-trivia-invite-name:${code}`);
    if (savedName || defaultName) {
      queueMicrotask(() => setName((current) => current || savedName || defaultName));
    }
  }, [code, defaultName]);
  const join = () => {
    const nickname = name.trim();
    if (nickname.length < 2 || nickname.length > 24) {
      setError("Enter a player name from 2 to 24 characters.");
      nameInput.current?.focus();
      return;
    }
    setError("");
    onJoin(code, nickname);
  };
  return (
    <section className="inner-page narrow invite-page">
      <span className="eyebrow">YOU’VE BEEN INVITED</span>
      <h1>Join the game</h1>
      <p className="lead">Pick a player name, then join your friends in their room.</p>
      <form
        className="panel invite-join-panel"
        noValidate
        onSubmit={(event) => {
          event.preventDefault();
          join();
        }}
      >
        <span className="eyebrow">ROOM CODE</span>
        <strong className="room-code">{code}</strong>
        <label htmlFor="invite-player-name">Your player name</label>
        <input
          ref={nameInput}
          id="invite-player-name"
          autoComplete="nickname"
          maxLength={24}
          placeholder="Enter your nickname"
          aria-invalid={!!error}
          aria-describedby="invite-name-hint invite-join-error"
          value={name}
          onChange={(event) => {
            setName(event.target.value);
            sessionStorage.setItem(`faith-trivia-invite-name:${code}`, event.target.value);
            setError("");
            onEdit();
          }}
        />
        <p id="invite-name-hint" className="room-field-hint invite-name-hint">
          Enter 2–24 characters to join as a guest.
        </p>
        {(error || joinError) && (
          <p id="invite-join-error" className="room-form-error" role="alert">
            {error || joinError}
          </p>
        )}
        <button className="arcade-button full" type="submit" disabled={busy}>
          {busy ? "Joining…" : "Join room →"}
        </button>
        <p className="room-field-hint">No account needed to join this game.</p>
      </form>
      <button className="text-button" onClick={onGames}>
        Browse games instead
      </button>
    </section>
  );
}
