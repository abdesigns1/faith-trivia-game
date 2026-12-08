import type { Difficulty } from "./game-library";

type Props = {
  idPrefix: string;
  difficulty: Difficulty;
  questionCount: string;
  timeLimit: string;
  maxQuestions: number;
  onDifficulty: (value: Difficulty) => void;
  onQuestionCount: (value: string) => void;
  onTimeLimit: (value: string) => void;
};

export function GameRulesFields({
  idPrefix,
  difficulty,
  questionCount,
  timeLimit,
  maxQuestions,
  onDifficulty,
  onQuestionCount,
  onTimeLimit,
}: Props) {
  return (
    <div className="room-settings-grid">
      <div>
        <label htmlFor={`${idPrefix}-difficulty`}>Difficulty</label>
        <select
          id={`${idPrefix}-difficulty`}
          value={difficulty}
          onChange={(event) => onDifficulty(event.target.value as Difficulty)}
        >
          <option value="easy">Easy</option>
          <option value="medium">Medium</option>
          <option value="hard">Hard</option>
        </select>
      </div>
      <div>
        <label htmlFor={`${idPrefix}-question-count`}>Questions (1–{maxQuestions})</label>
        <input
          id={`${idPrefix}-question-count`}
          type="number"
          inputMode="numeric"
          min={1}
          max={maxQuestions}
          step={1}
          value={questionCount}
          onChange={(event) => onQuestionCount(event.target.value)}
        />
      </div>
      <div>
        <label htmlFor={`${idPrefix}-time-limit`}>Seconds per question (5–120)</label>
        <input
          id={`${idPrefix}-time-limit`}
          type="number"
          inputMode="numeric"
          min={5}
          max={120}
          step={1}
          value={timeLimit}
          onChange={(event) => onTimeLimit(event.target.value)}
        />
      </div>
    </div>
  );
}
