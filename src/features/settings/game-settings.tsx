"use client";

import { useEffect } from "react";

export function GameSettings({
  soundEnabled,
  onSoundChange,
  onClose,
}: {
  soundEnabled: boolean;
  onSoundChange: (enabled: boolean) => void;
  onClose: () => void;
}) {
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
        className="panel settings-modal"
        role="dialog"
        aria-modal="true"
        aria-labelledby="settings-title"
      >
        <button className="modal-close" onClick={onClose} aria-label="Close settings">
          ×
        </button>
        <span className="eyebrow">YOUR PREFERENCES</span>
        <h2 id="settings-title">Game settings</h2>
        <label className="sound-setting" htmlFor="sound-toggle">
          <span>
            <strong>Answer sounds</strong>
            <small>Hear a gentle cue for right and wrong answers.</small>
          </span>
          <input
            id="sound-toggle"
            type="checkbox"
            checked={soundEnabled}
            onChange={(event) => onSoundChange(event.target.checked)}
          />
        </label>
        <p className="fine-print">Your sound choice is saved on this device.</p>
        <button className="arcade-button full" onClick={onClose} autoFocus>
          Done
        </button>
      </section>
    </div>
  );
}
