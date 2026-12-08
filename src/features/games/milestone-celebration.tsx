"use client";

import { useEffect } from "react";
import { ResultCelebration } from "@/features/solo/result-celebration";

export function MilestoneCelebration({ names, onClose }: { names: string[]; onClose: () => void }) {
  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") onClose();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onClose]);
  return (
    <div
      className="modal-backdrop"
      onMouseDown={(event) => {
        if (event.target === event.currentTarget) onClose();
      }}
    >
      <section
        className="result-card milestone-modal"
        role="dialog"
        aria-modal="true"
        aria-labelledby="milestone-title"
      >
        <ResultCelebration />
        <div className="trophy">★</div>
        <span className="eyebrow">MILESTONE UNLOCKED</span>
        <h2 id="milestone-title">Congratulations!</h2>
        <p>
          You&apos;ve reached {names.length === 1 ? "a new milestone" : "new milestones"} on your
          faith path.
        </p>
        <ul>
          {names.map((name) => (
            <li key={name}>{name}</li>
          ))}
        </ul>
        <button className="arcade-button" onClick={onClose} autoFocus>
          Keep playing →
        </button>
      </section>
    </div>
  );
}
