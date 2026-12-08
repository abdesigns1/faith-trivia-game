"use client";

import { useCallback, useEffect, useRef, useState } from "react";

const SOUND_KEY = "faith-trivia-sound-enabled";

export function useGameSound() {
  const [enabled, setEnabled] = useState(true);
  const context = useRef<AudioContext | null>(null);

  useEffect(() => {
    queueMicrotask(() => setEnabled(localStorage.getItem(SOUND_KEY) !== "no"));
    return () => {
      void context.current?.close();
      context.current = null;
    };
  }, []);

  const arm = useCallback(() => {
    if (!enabled || typeof AudioContext === "undefined") return;
    context.current ??= new AudioContext();
    if (context.current.state === "suspended") void context.current.resume();
  }, [enabled]);

  const setSoundEnabled = useCallback((value: boolean) => {
    setEnabled(value);
    localStorage.setItem(SOUND_KEY, value ? "yes" : "no");
    if (value && typeof AudioContext !== "undefined") {
      context.current ??= new AudioContext();
      if (context.current.state === "suspended") void context.current.resume();
    }
  }, []);

  const play = useCallback(
    (kind: "correct" | "wrong") => {
      if (!enabled) return;
      arm();
      const audio = context.current;
      if (!audio) return;
      const notes = kind === "correct" ? [523.25, 659.25, 783.99] : [330, 261.63];
      notes.forEach((frequency, index) => {
        const start = audio.currentTime + index * 0.11;
        const oscillator = audio.createOscillator();
        const gain = audio.createGain();
        oscillator.type = kind === "correct" ? "sine" : "triangle";
        oscillator.frequency.setValueAtTime(frequency, start);
        gain.gain.setValueAtTime(0.0001, start);
        gain.gain.exponentialRampToValueAtTime(0.07, start + 0.025);
        gain.gain.exponentialRampToValueAtTime(0.0001, start + 0.23);
        oscillator.connect(gain).connect(audio.destination);
        oscillator.start(start);
        oscillator.stop(start + 0.24);
      });
    },
    [enabled, arm],
  );

  return { enabled, setSoundEnabled, arm, play };
}
