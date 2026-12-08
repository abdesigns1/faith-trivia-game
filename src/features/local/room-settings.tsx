"use client";

import { useState } from "react";
import type { LocalSnapshot } from "./use-local-game";

type Settings = {
  difficulty: LocalSnapshot["difficulty"];
  question_count: 5 | 10;
  time_limit_seconds: 15 | 20 | 30;
};

export function RoomSettings({
  snapshot,
  busy,
  onSave,
}: {
  snapshot: LocalSnapshot;
  busy: boolean;
  onSave: (settings: Settings) => void;
}) {
  const [difficulty, setDifficulty] = useState(snapshot.difficulty);
  const [questionCount, setQuestionCount] = useState<5 | 10>(
    snapshot.question_count === 5 ? 5 : 10,
  );
  const [timeLimit, setTimeLimit] = useState<15 | 20 | 30>(
    snapshot.time_limit_seconds === 15 || snapshot.time_limit_seconds === 30
      ? snapshot.time_limit_seconds
      : 20,
  );
  const changed =
    difficulty !== snapshot.difficulty ||
    questionCount !== snapshot.question_count ||
    timeLimit !== (snapshot.time_limit_seconds ?? 20);

  return (
    <div className="room-settings-card">
      <div className="room-settings-heading">
        <h2>Game settings</h2>
        <span>Host controls</span>
      </div>
      <div className="room-settings-grid">
        <div>
          <label htmlFor="room-difficulty">Difficulty</label>
          <select
            id="room-difficulty"
            value={difficulty}
            onChange={(event) => setDifficulty(event.target.value as Settings["difficulty"])}
          >
            <option value="easy">Easy</option>
            <option value="medium">Medium</option>
            <option value="hard">Hard</option>
          </select>
        </div>
        <div>
          <label htmlFor="room-question-count">Questions</label>
          <select
            id="room-question-count"
            value={questionCount}
            onChange={(event) => setQuestionCount(Number(event.target.value) as 5 | 10)}
          >
            <option value={5}>5 questions</option>
            <option value={10}>10 questions</option>
          </select>
        </div>
        <div>
          <label htmlFor="room-time-limit">Time per question</label>
          <select
            id="room-time-limit"
            value={timeLimit}
            onChange={(event) => setTimeLimit(Number(event.target.value) as 15 | 20 | 30)}
          >
            <option value={15}>15 seconds</option>
            <option value={20}>20 seconds</option>
            <option value={30}>30 seconds</option>
          </select>
        </div>
      </div>
      <button
        className="arcade-button"
        disabled={busy || !changed}
        onClick={() =>
          onSave({
            difficulty,
            question_count: questionCount,
            time_limit_seconds: timeLimit,
          })
        }
      >
        Save game settings
      </button>
      <p className="room-field-hint">Changing settings asks everyone to tap Ready again.</p>
    </div>
  );
}
