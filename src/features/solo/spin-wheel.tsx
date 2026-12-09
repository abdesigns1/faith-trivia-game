"use client";

import { useEffect, useRef, type CSSProperties } from "react";

const books = ["Genesis", "Exodus", "Judges", "John", "Luke", "Acts", "1 Kings", "Jonah"];

export function SpinWheel({
  status,
  book,
  startedAt,
  host,
  busy,
  round,
  onSpin,
}: {
  status: "spin_ready" | "spinning";
  book?: string;
  startedAt?: string;
  host: boolean;
  busy: boolean;
  round: number;
  onSpin?: () => void;
}) {
  const discRef = useRef<HTMLDivElement>(null);
  const index = Math.max(0, books.indexOf(book ?? ""));
  useEffect(() => {
    const disc = discRef.current;
    if (!disc || status !== "spinning" || !startedAt) return;
    const finalAngle = 360 * 6 - index * 45;
    const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const animation = disc.animate(
      [{ transform: "rotate(0deg)" }, { transform: `rotate(${finalAngle}deg)` }],
      {
        duration: reducedMotion ? 1 : 3400,
        easing: "cubic-bezier(.12,.72,.08,1)",
        fill: "forwards",
      },
    );
    animation.currentTime = reducedMotion
      ? 1
      : Math.min(3400, Math.max(0, Date.now() - new Date(startedAt).getTime()));
    return () => animation.cancel();
  }, [status, startedAt, index]);
  return (
    <div className="wheel-game" aria-live="polite">
      <span className="eyebrow">SPIN THE WHEEL · ROUND {round}</span>
      <h1>{status === "spinning" ? "Where will it land?" : "Your next Bible adventure"}</h1>
      <p>
        {status === "spinning"
          ? "The wheel is choosing a Bible book for everyone."
          : host
            ? "Spin to discover the book for your next question."
            : "The host will spin to choose your next Bible book."}
      </p>
      <div className="wheel-frame">
        <span className="wheel-pointer" aria-hidden="true" />
        <div
          ref={discRef}
          key={`${round}-${startedAt ?? "ready"}`}
          className={`bible-wheel ${status === "spinning" ? "is-spinning" : ""}`}
          aria-label="Bible book wheel"
        >
          {books.map((name, i) => (
            <span
              key={name}
              className="wheel-book"
              style={{ "--book-angle": `${i * 45}deg` } as CSSProperties}
            >
              {name}
            </span>
          ))}
          <span className="wheel-hub" aria-hidden="true">
            ✦
          </span>
        </div>
      </div>
      {status === "spinning" ? (
        <strong className="wheel-message">Spinning…</strong>
      ) : host ? (
        <button className="arcade-button wheel-spin-button" disabled={busy} onClick={onSpin}>
          Spin the wheel →
        </button>
      ) : (
        <strong className="wheel-message">Waiting for the host’s spin</strong>
      )}
    </div>
  );
}
