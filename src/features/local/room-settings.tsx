"use client";

import { useState } from "react";
import { GameRulesFields } from "@/features/games/game-rules-fields";
import { parseGameRules, type GameRules } from "@/features/games/game-rules";
import type { LocalSnapshot } from "./use-local-game";

export function RoomSettings({
  snapshot,
  busy,
  onSave,
}: {
  snapshot: LocalSnapshot;
  busy: boolean;
  onSave: (settings: GameRules) => void;
}) {
  const [difficulty, setDifficulty] = useState(snapshot.difficulty);
  const [questionCount, setQuestionCount] = useState(String(snapshot.question_count));
  const [timeLimit, setTimeLimit] = useState(String(snapshot.time_limit_seconds ?? 20));
  const rules = parseGameRules(difficulty, questionCount, timeLimit);
  const changed =
    rules &&
    (rules.difficulty !== snapshot.difficulty ||
      rules.question_count !== snapshot.question_count ||
      rules.time_limit_seconds !== (snapshot.time_limit_seconds ?? 20));

  return (
    <div className="room-settings-card">
      <div className="room-settings-heading">
        <h2>Game settings</h2>
        <span>Host controls</span>
      </div>
      <GameRulesFields
        idPrefix="room"
        difficulty={difficulty}
        questionCount={questionCount}
        timeLimit={timeLimit}
        onDifficulty={setDifficulty}
        onQuestionCount={setQuestionCount}
        onTimeLimit={setTimeLimit}
      />
      {!rules && <p className="room-form-error">Enter 1–10 questions and 5–120 seconds.</p>}
      <button
        className="arcade-button"
        disabled={busy || !changed}
        onClick={() => rules && onSave(rules)}
      >
        Save game settings
      </button>
      <p className="room-field-hint">Changing settings asks everyone to tap Ready again.</p>
    </div>
  );
}
