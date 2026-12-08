import "server-only";

import { randomBytes, randomUUID } from "node:crypto";
import questions from "./questions.json";
import whoQuestions from "./who-am-i.json";
import advancedQuestions from "./advanced-questions.json";

type Difficulty = "easy" | "medium" | "hard";
type Mode = "bible-trivia" | "who-am-i";
type Question =
  | (typeof questions)[number]
  | (typeof whoQuestions)[number]
  | (typeof advancedQuestions.medium)[number];
type Player = {
  id: string;
  name: string;
  ready: boolean;
  score: number;
  correct: number;
  answer?: string;
};
type Match = {
  id: string;
  mode: Mode;
  difficulty: Difficulty;
  timeLimitSeconds: number;
  order: Question[];
  index: number;
  deadline: number;
  phase: "lobby" | "question_open" | "reveal" | "completed";
  revealAt: number;
  players: Player[];
  host: string;
  code?: string;
  createdAt: number;
};

const globalState = globalThis as typeof globalThis & {
  faithTriviaLocalMatches?: Map<string, Match>;
  faithTriviaRoomCodes?: Map<string, string>;
};
const matches = (globalState.faithTriviaLocalMatches ??= new Map<string, Match>());
const codes = (globalState.faithTriviaRoomCodes ??= new Map<string, string>());

function selectedQuestions(mode: Mode, difficulty: Difficulty, count = 10): Question[] {
  if (mode === "who-am-i") return [...whoQuestions].sort(() => Math.random() - 0.5).slice(0, count);
  const preferred = difficulty === "easy" ? questions : advancedQuestions[difficulty];
  const remaining =
    difficulty === "easy"
      ? [...advancedQuestions.medium, ...advancedQuestions.hard]
      : difficulty === "medium"
        ? [...advancedQuestions.hard, ...questions]
        : [...advancedQuestions.medium, ...questions];
  return [
    ...[...preferred].sort(() => Math.random() - 0.5),
    ...remaining.sort(() => Math.random() - 0.5),
  ].slice(0, count);
}

function update(match: Match) {
  if (match.phase === "question_open" && Date.now() >= match.deadline) {
    match.phase = "reveal";
    match.revealAt = Date.now();
  }
  if (match.phase === "reveal" && Date.now() >= match.revealAt + 4000) {
    match.index += 1;
    if (match.index >= match.order.length) match.phase = "completed";
    else {
      match.phase = "question_open";
      match.deadline = Date.now() + match.timeLimitSeconds * 1000;
      for (const player of match.players) player.answer = undefined;
    }
  }
}

function snapshot(match: Match, identity: string) {
  update(match);
  const me = match.players.find((player) => player.id === identity);
  if (!me) throw new Error("You are not in this game.");
  const question = match.order[match.index];
  const exposed = match.phase === "reveal" || match.phase === "completed";
  const elapsed = match.timeLimitSeconds * 1000 - Math.max(0, match.deadline - Date.now());
  const clueCount =
    match.difficulty === "easy"
      ? elapsed >= match.timeLimitSeconds * 500
        ? 3
        : 2
      : match.difficulty === "medium"
        ? elapsed >= match.timeLimitSeconds * 650
          ? 3
          : elapsed >= match.timeLimitSeconds * 300
            ? 2
            : 1
        : elapsed >= match.timeLimitSeconds * 600
          ? 2
          : 1;
  const prompt =
    question && "clues" in question
      ? question.clues.slice(0, exposed ? 3 : clueCount).join("  •  ")
      : question?.prompt;
  return {
    session_id: match.id,
    status: match.phase,
    mode: match.mode,
    difficulty: match.difficulty,
    time_limit_seconds: match.timeLimitSeconds,
    room_code: match.code,
    host: match.host === identity,
    players: match.players.map(({ id, name, ready, score, correct, answer }) => ({
      name,
      ready,
      score: match.phase === "question_open" && answer === question?.answer ? score - 100 : score,
      correct:
        match.phase === "question_open" && answer === question?.answer ? correct - 1 : correct,
      me: id === identity,
      host: id === match.host,
    })),
    question_count: match.order.length,
    round_index: match.phase === "completed" ? match.order.length : match.index + 1,
    prompt,
    options: question?.options,
    source_reference: exposed ? question?.reference : undefined,
    deadline_at:
      match.phase === "question_open" ? new Date(match.deadline).toISOString() : undefined,
    selected_option_id: me.answer ?? null,
    correct_option_id: exposed ? question?.answer : undefined,
    explanation: exposed ? question?.explanation : undefined,
    points: exposed && me.answer === question?.answer ? 100 : 0,
    score:
      match.phase === "question_open" && me.answer === question?.answer ? me.score - 100 : me.score,
    correct_count:
      match.phase === "question_open" && me.answer === question?.answer
        ? me.correct - 1
        : me.correct,
  };
}

function getMatch(id: string, identity: string) {
  const match = matches.get(id);
  if (!match || Date.now() - match.createdAt > 2 * 60 * 60_000)
    throw new Error("Game expired. Start a new one.");
  if (!match.players.some((player) => player.id === identity))
    throw new Error("You are not in this game.");
  return match;
}

function validMode(value: unknown): Mode {
  if (value === "bible-trivia" || value === "who-am-i") return value;
  throw new Error("Choose a playable game.");
}
function validDifficulty(value: unknown): Difficulty {
  if (value === "easy" || value === "medium" || value === "hard") return value;
  throw new Error("Choose a difficulty.");
}
function validName(value: unknown) {
  const name = typeof value === "string" ? value.trim() : "";
  if (name.length < 2 || name.length > 24) throw new Error("Enter a name from 2 to 24 characters.");
  return name;
}

function validQuestionCount(value: unknown, mode: Mode) {
  const max = mode === "bible-trivia" ? 50 : 10;
  if (typeof value !== "number" || !Number.isInteger(value) || value < 1 || value > max)
    throw new Error(`Enter 1 to ${max} questions.`);
  return value;
}

function validTimeLimit(value: unknown) {
  if (typeof value !== "number" || !Number.isInteger(value) || value < 5 || value > 120)
    throw new Error("Enter 5 to 120 seconds per question.");
  return value;
}

export function runLocalCommand(identity: string, input: Record<string, unknown>) {
  const action = input.action;
  if (action === "solo" || action === "create_room") {
    const name = validName(input.name);
    const mode = validMode(input.mode);
    const difficulty = validDifficulty(input.difficulty);
    const room = action === "create_room";
    const questionCount = room ? 10 : validQuestionCount(input.question_count ?? 10, mode);
    const timeLimit = room ? 20 : validTimeLimit(input.time_limit_seconds ?? 20);
    const code = room ? randomBytes(6).toString("hex").toUpperCase() : undefined;
    const match: Match = {
      id: randomUUID(),
      mode,
      difficulty,
      timeLimitSeconds: timeLimit,
      order: selectedQuestions(mode, difficulty, questionCount),
      index: 0,
      deadline: Date.now() + timeLimit * 1000,
      phase: room ? "lobby" : "question_open",
      revealAt: 0,
      players: [{ id: identity, name, ready: !room, score: 0, correct: 0 }],
      host: identity,
      code,
      createdAt: Date.now(),
    };
    matches.set(match.id, match);
    if (code) codes.set(code, match.id);
    return snapshot(match, identity);
  }
  if (action === "join_room") {
    const code = typeof input.code === "string" ? input.code.trim().toUpperCase() : "";
    const matchId = codes.get(code);
    const match = matchId && matches.get(matchId);
    if (!match || match.phase !== "lobby" || Date.now() - match.createdAt > 2 * 60 * 60_000)
      throw new Error("That room code is invalid or expired.");
    const name = validName(input.name);
    const existing = match.players.find((player) => player.id === identity);
    if (!existing && match.players.length >= 10) throw new Error("This room is full.");
    if (!existing) match.players.push({ id: identity, name, ready: false, score: 0, correct: 0 });
    return snapshot(match, identity);
  }
  const id = typeof input.id === "string" ? input.id : "";
  const match = getMatch(id, identity);
  const me = match.players.find((player) => player.id === identity)!;
  update(match);
  if (action === "ready") {
    if (match.phase !== "lobby") throw new Error("This match has already started.");
    me.ready = !me.ready;
  } else if (action === "configure_room") {
    if (match.host !== identity) throw new Error("Only the host can change game settings.");
    if (match.phase !== "lobby") throw new Error("This match has already started.");
    const difficulty = validDifficulty(input.difficulty);
    const questionCount = validQuestionCount(input.question_count, match.mode);
    const timeLimit = validTimeLimit(input.time_limit_seconds);
    match.difficulty = difficulty;
    match.timeLimitSeconds = timeLimit;
    match.order = selectedQuestions(match.mode, difficulty, questionCount);
    for (const player of match.players) player.ready = false;
  } else if (action === "leave_room") {
    if (match.phase !== "lobby") throw new Error("A running room stays available until results.");
    match.players = match.players.filter((player) => player.id !== identity);
    if (match.host === identity && match.players.length) match.host = match.players[0].id;
    if (!match.players.length) {
      matches.delete(match.id);
      if (match.code) codes.delete(match.code);
    }
    return { left: true };
  } else if (action === "start_room") {
    if (match.host !== identity) throw new Error("Only the host can start.");
    if (match.phase !== "lobby") throw new Error("This match has already started.");
    if (match.players.length < 2 || !match.players.every((player) => player.ready))
      throw new Error("At least two players must join and everyone must be ready.");
    match.phase = "question_open";
    match.deadline = Date.now() + match.timeLimitSeconds * 1000;
  } else if (action === "answer") {
    const option = input.option;
    if (match.phase !== "question_open" || Date.now() >= match.deadline)
      throw new Error("This question has closed.");
    if (me.answer) return snapshot(match, identity);
    if (typeof option !== "string" || !["A", "B", "C", "D"].includes(option))
      throw new Error("Choose an answer.");
    me.answer = option;
    if (option === match.order[match.index].answer) {
      me.score += 100;
      me.correct += 1;
    }
    if (!match.code) {
      match.phase = "reveal";
      match.revealAt = Date.now();
    }
  } else if (action === "advance") {
    if (match.code) throw new Error("Room rounds advance together automatically.");
    if (match.phase === "question_open" && Date.now() >= match.deadline) update(match);
    if (match.phase !== "reveal") throw new Error("Wait for the answer reveal.");
    match.revealAt = 0;
    update(match);
  } else if (action !== "snapshot") throw new Error("Unknown game action.");
  return snapshot(match, identity);
}
