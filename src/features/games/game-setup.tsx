"use client";

import { useState } from "react";
import type { Difficulty, PlayableMode } from "./game-library";
import { GameRulesFields } from "./game-rules-fields";
import { maxQuestionsForMode, parseGameRules, type GameRules } from "./game-rules";
import { JourneyView, type Journey } from "./journey";

type Props = {
  mode: PlayableMode;
  journey: Journey;
  playerName: string;
  inviteCode?: string;
  busy: boolean;
  onBack: () => void;
  onSolo: (mode: PlayableMode, rules: GameRules) => void;
  onCreateRoom: (mode: PlayableMode, difficulty: Difficulty, name: string) => void;
  onJoinRoom: (code: string, name: string) => void;
};

export function GameSetup({
  mode,
  journey,
  playerName,
  inviteCode = "",
  busy,
  onBack,
  onSolo,
  onCreateRoom,
  onJoinRoom,
}: Props) {
  const [difficulty, setDifficulty] = useState<Difficulty>("easy");
  const [questionCount, setQuestionCount] = useState("10");
  const [timeLimit, setTimeLimit] = useState("20");
  const [name, setName] = useState(playerName);
  const [code, setCode] = useState(inviteCode);
  const [roomError, setRoomError] = useState("");
  const title = mode === "who-am-i" ? "Who Am I?" : "Bible Trivia";
  const maxQuestions = maxQuestionsForMode(mode);
  const soloRules = parseGameRules(difficulty, questionCount, timeLimit, maxQuestions);
  const submitRoom = (action: "create" | "join") => {
    if (name.trim().length < 2) {
      setRoomError("Enter a player name with at least two characters.");
      document.getElementById("room-name")?.focus();
      return;
    }
    if (action === "join" && !code.trim()) {
      setRoomError("Enter the room code from your friend.");
      document.getElementById("room-code")?.focus();
      return;
    }
    setRoomError("");
    if (action === "create") onCreateRoom(mode, difficulty, name.trim());
    else onJoinRoom(code.trim(), name.trim());
  };
  return (
    <section className="inner-page game-detail-page">
      <button className="text-button back-to-library" onClick={onBack}>
        ← All games
      </button>
      <span className="eyebrow">GAME SETUP</span>
      <h1>{title}</h1>
      <p className="lead">
        {mode === "who-am-i"
          ? "Discover people from the Bible as new clues appear."
          : "Answer Scripture questions and build your score."}
      </p>
      <div className="panel setup-panel">
        <h2>How would you like to play?</h2>
        <div className="play-mode-grid">
          <div className="play-mode-card">
            <div className="mode-icon" aria-hidden="true">
              ★
            </div>
            <h3>Solo</h3>
            <p>Take on the challenge at your own pace.</p>
            <GameRulesFields
              idPrefix="solo"
              difficulty={difficulty}
              questionCount={questionCount}
              timeLimit={timeLimit}
              maxQuestions={maxQuestions}
              onDifficulty={setDifficulty}
              onQuestionCount={setQuestionCount}
              onTimeLimit={setTimeLimit}
            />
            {mode === "bible-trivia" && (
              <p className="room-field-hint">
                Longer games start with your chosen level, then include questions from other levels.
              </p>
            )}
            {!soloRules && (
              <p className="room-form-error">Enter 1–{maxQuestions} questions and 5–120 seconds.</p>
            )}
            <button
              className="arcade-button full"
              disabled={busy || !soloRules}
              onClick={() => soloRules && onSolo(mode, soloRules)}
            >
              Play solo →
            </button>
          </div>
          <div className="play-mode-card">
            <div className="mode-icon" aria-hidden="true">
              ♟
            </div>
            <h3>Play together</h3>
            <p>Everyone answers the same questions in a private room.</p>
            <label htmlFor="group-difficulty">Difficulty</label>
            <select
              id="group-difficulty"
              value={difficulty}
              onChange={(event) => setDifficulty(event.target.value as Difficulty)}
            >
              <option value="easy">Easy</option>
              <option value="medium">Medium</option>
              <option value="hard">Hard</option>
            </select>
            <label htmlFor="room-name">Your player name</label>
            <input
              id="room-name"
              value={name}
              maxLength={24}
              onChange={(event) => {
                setName(event.target.value);
                setRoomError("");
              }}
              placeholder="Your nickname"
            />
            <p className="room-field-hint">Enter a name first, then create a room or join one.</p>
            <button
              className="arcade-button full"
              disabled={busy}
              onClick={() => submitRoom("create")}
            >
              Create a room →
            </button>
            <div className="room-choice-divider">OR JOIN A FRIEND</div>
            <label htmlFor="room-code">Room code</label>
            <input
              id="room-code"
              value={code}
              maxLength={12}
              onChange={(event) => {
                setCode(event.target.value.toUpperCase().replace(/[^A-Z0-9]/g, ""));
                setRoomError("");
              }}
              placeholder="Enter room code"
              autoCapitalize="characters"
            />
            {roomError && (
              <p className="room-form-error" role="alert">
                {roomError}
              </p>
            )}
            <button
              className="arcade-button full"
              disabled={busy}
              onClick={() => submitRoom("join")}
            >
              Join room →
            </button>
          </div>
        </div>
      </div>
      <JourneyView journey={journey} />
    </section>
  );
}
