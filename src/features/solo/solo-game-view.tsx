"use client";

import { useState } from "react";
import type { SoloSnapshot } from "./types";
import { ResultCelebration } from "./result-celebration";
import { gameCatalog, type PlayableMode } from "@/features/games/game-catalog";
import { SpinWheel } from "./spin-wheel";

type Props = {
  snapshot: SoloSnapshot;
  seconds: number;
  busy: boolean;
  guest: boolean;
  onSubmit: (optionId: string) => void;
  onAdvance: () => void;
  onReplay: () => void;
  onGames: () => void;
  onSaveProgress: () => void;
  onLeave?: () => void;
  onSpin?: () => void;
  host?: boolean;
  room?: boolean;
  autoAdvance?: boolean;
  mode?: PlayableMode;
  category?: string;
};

export function SoloGameView({
  snapshot,
  seconds,
  busy,
  guest,
  onSubmit,
  onAdvance,
  onReplay,
  onGames,
  onSaveProgress,
  onLeave,
  onSpin,
  host = true,
  room = false,
  autoAdvance = false,
  mode = "bible-trivia",
  category,
}: Props) {
  const [confirmLeave, setConfirmLeave] = useState(false);
  return (
    <section className="inner-page play-page" aria-live="polite">
      {snapshot.status === "completed" ? (
        <div className="result-card">
          <ResultCelebration />
          <div className="trophy">★</div>
          <span className="eyebrow">ROUND COMPLETE</span>
          <h1>Nice playing!</h1>
          <p className="result-score">
            {snapshot.score} <small>points</small>
          </p>
          <p>
            {snapshot.correct_count} of {snapshot.question_count} correct
          </p>
          {guest && (
            <div className="save-callout">
              <strong>Keep your progress</strong>
              <p>Create an account for future games. This guest score stays on this device.</p>
              <button className="arcade-button full" onClick={onSaveProgress}>
                Save my progress →
              </button>
            </div>
          )}
          <button className="arcade-button" onClick={onReplay} disabled={busy}>
            {room ? "Back to games →" : "Play again →"}
          </button>
          <button className="text-button" onClick={onGames}>
            Back to games
          </button>
        </div>
      ) : (
        <>
          <div className="play-top">
            <span className="eyebrow">
              {room ? "GROUP GAME" : "SOLO GAME"} · {gameCatalog[mode].title}
            </span>
            <div className="play-top-actions">
              <span className="score-chip">★ {snapshot.score}</span>
              {!room && onLeave && (
                <button
                  className="text-button leave-game-button"
                  onClick={() => setConfirmLeave(true)}
                >
                  Leave game
                </button>
              )}
            </div>
          </div>
          {confirmLeave && (
            <div className="leave-game-confirm" role="dialog" aria-label="Leave solo game">
              <strong>Leave this game?</strong>
              <p>This unfinished round won’t count toward your journey.</p>
              <div>
                <button className="arcade-button" disabled={busy} onClick={onLeave}>
                  Yes, leave game
                </button>
                <button className="text-button" onClick={() => setConfirmLeave(false)}>
                  Keep playing
                </button>
              </div>
            </div>
          )}
          {mode === "spin-the-wheel" &&
          (snapshot.status === "spin_ready" || snapshot.status === "spinning") ? (
            <SpinWheel
              status={snapshot.status}
              book={category}
              startedAt={snapshot.wheel_started_at}
              host={host}
              busy={busy}
              round={snapshot.round_index ?? 1}
              onSpin={onSpin}
            />
          ) : (
            <>
              <div className="round-meta">
                <span>
                  Question {snapshot.round_index} / {snapshot.question_count}
                </span>
                <span className={`timer ${seconds <= 5 ? "timer-low" : ""}`}>
                  {snapshot.status === "reveal" ? "Answer" : `${seconds}s`}
                </span>
              </div>
              <div className="progress-track">
                <div
                  style={{
                    width: `${((snapshot.round_index ?? 0) / snapshot.question_count) * 100}%`,
                  }}
                />
              </div>
              <div className="question-panel">
                {mode === "spin-the-wheel" && (
                  <div className="wheel-result">✦ {category} challenge</div>
                )}
                <span className="question-tag">
                  {mode === "complete-the-scripture"
                    ? "▣ FILL THE MISSING WORD"
                    : mode === "guess-the-bible-story"
                      ? "✧ STORY CLUES"
                      : mode === "church-feud"
                        ? "★ FAITH TRIVIA HOUSE BOARD"
                        : mode === "spin-the-wheel"
                          ? "◉ WHEEL CHALLENGE"
                          : "✦ SCRIPTURE CHALLENGE"}
                </span>
                <h2>{snapshot.prompt}</h2>
                <div className="options">
                  {snapshot.options?.map((option) => (
                    <button
                      key={option.id}
                      className={`option ${snapshot.status === "reveal" && option.id === snapshot.correct_option_id ? "correct" : ""} ${snapshot.status === "reveal" && option.id === snapshot.selected_option_id && option.id !== snapshot.correct_option_id ? "incorrect" : ""} ${snapshot.status === "question_open" && option.id === snapshot.selected_option_id ? "selected" : ""}`}
                      onClick={() => onSubmit(option.id)}
                      disabled={
                        busy ||
                        snapshot.status !== "question_open" ||
                        seconds === 0 ||
                        !!snapshot.selected_option_id
                      }
                    >
                      <span className="option-letter">{option.id}</span>
                      <span>{option.label}</span>
                    </button>
                  ))}
                </div>
              </div>
              {snapshot.status === "reveal" && (
                <div className="reveal-panel">
                  <strong>
                    {snapshot.selected_option_id
                      ? snapshot.points
                        ? "Correct! +100 points"
                        : "Good try!"
                      : "Time is up!"}
                  </strong>
                  <p>{snapshot.explanation}</p>
                  <span>{snapshot.source_reference}</span>
                  {room || autoAdvance ? (
                    <p>Next question starts for everyone automatically…</p>
                  ) : (
                    <button className="arcade-button full" onClick={onAdvance} disabled={busy}>
                      {snapshot.round_index === snapshot.question_count
                        ? "See results →"
                        : "Next question →"}
                    </button>
                  )}
                </div>
              )}
            </>
          )}
        </>
      )}
    </section>
  );
}
