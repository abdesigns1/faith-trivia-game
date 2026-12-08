import type { Difficulty } from "./game-library";

export type GameRules = {
  difficulty: Difficulty;
  question_count: number;
  time_limit_seconds: number;
};

export const DEFAULT_GAME_RULES: GameRules = {
  difficulty: "easy",
  question_count: 10,
  time_limit_seconds: 20,
};

export function maxQuestionsForMode(mode: "bible-trivia" | "who-am-i") {
  return mode === "bible-trivia" ? 50 : 10;
}

export function parseGameRules(
  difficulty: Difficulty,
  questionCount: string,
  timeLimit: string,
  maxQuestions: number,
): GameRules | null {
  const count = Number(questionCount);
  const seconds = Number(timeLimit);
  if (
    !Number.isInteger(count) ||
    count < 1 ||
    count > maxQuestions ||
    !Number.isInteger(seconds) ||
    seconds < 5 ||
    seconds > 120
  )
    return null;
  return { difficulty, question_count: count, time_limit_seconds: seconds };
}
