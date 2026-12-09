"use client";

import { useEffect, useRef, useState } from "react";
import type { LocalSnapshot } from "./use-local-game";
import { SoloGameView } from "@/features/solo/solo-game-view";
import type { SoloSnapshot } from "@/features/solo/types";
import { ResultCelebration } from "@/features/solo/result-celebration";
import { RoomSettings } from "./room-settings";
import { gameCatalog } from "@/features/games/game-catalog";

export function RoomView({
  snapshot,
  seconds,
  busy,
  onAction,
  onGames,
}: {
  snapshot: LocalSnapshot;
  seconds: number;
  busy: boolean;
  onAction: (action: string, body?: Record<string, unknown>) => Promise<void>;
  onGames: () => void;
}) {
  const [shareOrigin, setShareOrigin] = useState("");
  const [copyStatus, setCopyStatus] = useState("");
  const linkRef = useRef<HTMLInputElement>(null);
  useEffect(() => {
    const origin = window.location.origin;
    if (!["localhost", "127.0.0.1"].includes(window.location.hostname)) {
      queueMicrotask(() => setShareOrigin(origin));
      return;
    }
    void fetch("/api/local-game")
      .then((response) => response.json())
      .then(({ address }: { address?: string }) => {
        setShareOrigin(
          address ? `${window.location.protocol}//${address}:${window.location.port}` : origin,
        );
      })
      .catch(() => setShareOrigin(origin));
  }, []);
  const shareUrl =
    shareOrigin && snapshot.room_code
      ? `${shareOrigin}/join/${encodeURIComponent(snapshot.room_code)}`
      : "";
  const copyLink = async () => {
    if (!shareUrl) return;
    try {
      if (!navigator.clipboard?.writeText) throw new Error("Clipboard unavailable");
      await navigator.clipboard.writeText(shareUrl);
      setCopyStatus("Invite link copied. Send it to your players.");
    } catch {
      linkRef.current?.select();
      const copied = document.execCommand("copy");
      setCopyStatus(
        copied
          ? "Invite link copied. Send it to your players."
          : "Select the link above and copy it manually.",
      );
    }
  };
  const readyCount = snapshot.players.filter((player) => player.ready).length;
  const canStart = snapshot.players.length >= 2 && readyCount === snapshot.players.length;
  if (snapshot.status === "lobby")
    return (
      <section className="inner-page narrow room-lobby">
        <span className="eyebrow">PRIVATE GROUP ROOM</span>
        <h1>{snapshot.host ? "Invite your players" : "You’re in the room"}</h1>
        <p className="lead">
          {snapshot.host
            ? "Share the link or code. When another player joins and everyone is ready, start the game."
            : "Let the host know you joined. Tap I’m ready when you’re set to play."}
        </p>
        <div className="panel room-lobby-panel">
          <div className="room-lobby-topline">
            <span className="room-game-badge">
              {gameCatalog[snapshot.mode].title} · {snapshot.difficulty}
            </span>
            <span className="room-count-badge">{snapshot.players.length}/10 players</span>
          </div>
          {snapshot.host ? (
            <RoomSettings
              key={`${snapshot.session_id}:${snapshot.difficulty}:${snapshot.question_count}:${snapshot.time_limit_seconds ?? 20}`}
              snapshot={snapshot}
              busy={busy}
              onSave={(settings) => onAction("configure_room", settings)}
            />
          ) : (
            <p className="room-settings-summary">
              {snapshot.difficulty} · {snapshot.question_count} questions ·{" "}
              {snapshot.time_limit_seconds ?? 20} seconds each
            </p>
          )}
          <div className="room-invite-card">
            <span className="eyebrow">ROOM CODE</span>
            <strong className="room-code">{snapshot.room_code}</strong>
            <label htmlFor="room-invite-link">Invite link</label>
            <input
              ref={linkRef}
              id="room-invite-link"
              readOnly
              value={shareUrl}
              onClick={(event) => event.currentTarget.select()}
            />
            <button className="arcade-button" onClick={() => void copyLink()} disabled={!shareUrl}>
              Copy invite link
            </button>
            {copyStatus && (
              <p className="room-copy-status" role="status">
                {copyStatus}
              </p>
            )}
            {shareOrigin && ["localhost", "127.0.0.1"].includes(new URL(shareOrigin).hostname) && (
              <p className="room-field-hint">
                For another device, open Faith Trivia using this computer’s local network address.
              </p>
            )}
          </div>
          <div className="room-roster-heading">
            <h2>Players in the room</h2>
            <span>{readyCount} ready</span>
          </div>
          <ul className="room-roster">
            {snapshot.players.map((player, index) => (
              <li key={`${player.name}-${index}`}>
                <span>
                  {player.name} {player.host ? "★ host" : ""} {player.me ? "(you)" : ""}
                </span>
                <strong>{player.ready ? "✓ Ready" : "Waiting"}</strong>
              </li>
            ))}
          </ul>
          <div className="room-lobby-actions">
            <button className="arcade-button" disabled={busy} onClick={() => onAction("ready")}>
              {snapshot.players.find((player) => player.me)?.ready ? "Cancel ready" : "I’m ready"}
            </button>
            {snapshot.host && (
              <button
                className="arcade-button"
                disabled={busy || !canStart}
                onClick={() => onAction("start_room")}
              >
                Start group game →
              </button>
            )}
          </div>
          <p className="room-next-step">
            {snapshot.host
              ? snapshot.players.length < 2
                ? "Waiting for at least one player to join."
                : canStart
                  ? "Everyone is ready. You can start the game!"
                  : "Wait for every player to tap I’m ready."
              : "The host will start when everyone is ready."}
          </p>
          <button className="text-button" onClick={() => void onAction("leave_room").then(onGames)}>
            Leave room
          </button>
        </div>
      </section>
    );
  if (snapshot.status === "completed") {
    const sorted = [...snapshot.players].sort(
      (a, b) => b.score - a.score || b.correct - a.correct || a.name.localeCompare(b.name),
    );
    return (
      <section className="inner-page narrow">
        <div className="result-card room-results">
          <ResultCelebration />
          <div className="trophy">★</div>
          <span className="eyebrow">GROUP GAME COMPLETE</span>
          <h1>Great game, everyone!</h1>
          <p>
            Your score: <strong>{snapshot.score} points</strong>
          </p>
          <ol className="room-roster">
            {sorted.map((player, index) => {
              const rank =
                sorted.findIndex(
                  (entry) => entry.score === player.score && entry.correct === player.correct,
                ) + 1;
              return (
                <li key={`${player.name}-${index}`}>
                  <span>
                    #{rank} {player.name} {player.me ? "(you)" : ""}
                  </span>
                  <strong>{player.score} pts</strong>
                </li>
              );
            })}
          </ol>
          <button className="arcade-button" onClick={onGames}>
            Back to games →
          </button>
        </div>
      </section>
    );
  }
  return (
    <>
      <section className="room-scoreboard" aria-label="Shared scoreboard">
        <strong>ROOM {snapshot.room_code}</strong>
        {[...snapshot.players]
          .sort((a, b) => b.score - a.score)
          .map((player, index) => (
            <span key={`${player.name}-${index}`}>
              {player.name}: {player.score}
            </span>
          ))}
      </section>
      <SoloGameView
        snapshot={snapshot as SoloSnapshot}
        seconds={seconds}
        busy={busy}
        guest={false}
        onSubmit={(option) => onAction("answer", { option })}
        onAdvance={() => {}}
        onReplay={onGames}
        onGames={onGames}
        onSaveProgress={onGames}
        mode={snapshot.mode}
        category={snapshot.category}
        host={snapshot.host}
        onSpin={() => void onAction("spin")}
        room
      />
    </>
  );
}
