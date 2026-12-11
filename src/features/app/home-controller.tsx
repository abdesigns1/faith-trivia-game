"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { AccountView } from "@/features/auth/account-view";
import { usePlayer } from "@/features/auth/use-player";
import { GameLibrary, type Difficulty, type PlayableMode } from "@/features/games/game-library";
import { GameSetup } from "@/features/games/game-setup";
import { MilestoneCelebration } from "@/features/games/milestone-celebration";
import {
  emptyJourney,
  newlyUnlockedMilestones,
  recordJourney,
  type Journey,
} from "@/features/games/journey";
import { HomeView } from "@/features/games/home-view";
import { SoloGameView } from "@/features/solo/solo-game-view";
import { useSoloGame } from "@/features/solo/use-solo-game";
import type { SoloSnapshot } from "@/features/solo/types";
import { RoomView } from "@/features/local/room-view";
import { InviteJoin } from "@/features/local/invite-join";
import { useLocalGame } from "@/features/local/use-local-game";
import { useCloudRoom } from "@/features/local/use-cloud-room";
import { AppHeader } from "@/components/app/app-header";
import { BottomNav, type View } from "@/components/app/bottom-nav";
import { Toast } from "@/components/app/toast";
import { errorMessage } from "@/lib/error-message";
import { GameSettings } from "@/features/settings/game-settings";
import { useGameSound } from "@/features/settings/use-game-sound";
import { DEFAULT_GAME_RULES, type GameRules } from "@/features/games/game-rules";

export function HomeController({ initialInviteCode = "" }: { initialInviteCode?: string }) {
  const [view, setView] = useState<View>(initialInviteCode ? "invite" : "home");
  const [message, setMessage] = useState("");
  const [inviteError, setInviteError] = useState("");
  const [authBusy, setAuthBusy] = useState(false);
  const [playAfterAuth, setPlayAfterAuth] = useState(false);
  const [playSource, setPlaySource] = useState<"local" | "remote" | "cloud">("remote");
  const [localName, setLocalName] = useState("");
  const [journey, setJourney] = useState<Journey>(emptyJourney);
  const [selectedMode, setSelectedMode] = useState<PlayableMode>("bible-trivia");
  const [pendingSolo, setPendingSolo] = useState<{
    mode: PlayableMode;
    rules: GameRules;
  } | null>(null);
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [milestoneUnlocks, setMilestoneUnlocks] = useState<string[]>([]);
  const sound = useGameSound();
  const playedSoundFor = useRef("");
  const restored = useRef(false);
  const player = usePlayer();
  const onGameOpen = useCallback(() => setView("play"), []);
  const onError = useCallback((error: unknown) => setMessage(errorMessage(error)), []);
  const game = useSoloGame(onGameOpen, onError);
  const local = useLocalGame(onGameOpen, onError);
  const cloud = useCloudRoom(onGameOpen, onError);
  const restoreLocal = local.restore;
  const restoreCloud = cloud.restore;
  const restoreGame = game.restore;
  const userId = player.user?.id;
  const playerLoading = player.loading;

  useEffect(() => {
    if (new URLSearchParams(window.location.search).has("room")) {
      queueMicrotask(() => setView("invite"));
    }
  }, []);

  useEffect(() => {
    window.scrollTo({ top: 0, behavior: "instant" });
  }, [view]);

  useEffect(() => {
    if (!message.startsWith("Milestone unlocked:")) return;
    const timer = window.setTimeout(
      () => setMessage((current) => (current === message ? "" : current)),
      6000,
    );
    return () => window.clearTimeout(timer);
  }, [message]);

  useEffect(() => {
    if (playerLoading || restored.current) return;
    restored.current = true;
    queueMicrotask(() => {
      const savedName = localStorage.getItem("faith-trivia-local-name");
      if (savedName) setLocalName(savedName);
      const hasInvite =
        !!initialInviteCode || new URLSearchParams(window.location.search).has("room");
      if (hasInvite) setView("invite");
      try {
        setJourney(
          JSON.parse(localStorage.getItem("faith-trivia-journey") || "null") || emptyJourney,
        );
      } catch {
        setJourney(emptyJourney);
      }
      if (!hasInvite && localStorage.getItem("faith-trivia-cloud-room") && userId) {
        setPlaySource("cloud");
        void restoreCloud();
      } else if (!hasInvite && localStorage.getItem("faith-trivia-local-session")) {
        setPlaySource("local");
        void restoreLocal();
      } else if (!hasInvite && userId) void restoreGame();
    });
  }, [playerLoading, userId, restoreGame, restoreLocal, restoreCloud, initialInviteCode]);

  const completedId =
    playSource === "cloud" && cloud.snapshot?.status === "completed"
      ? cloud.snapshot.session_id
      : playSource === "local" && local.snapshot?.status === "completed"
        ? local.snapshot.session_id
        : playSource === "remote" && game.snapshot?.status === "completed"
          ? game.snapshot.session_id
          : undefined;
  useEffect(() => {
    if (!completedId) return;
    const current =
      JSON.parse(localStorage.getItem("faith-trivia-journey") || "null") || emptyJourney;
    const score =
      playSource === "cloud"
        ? (cloud.snapshot?.score ?? 0)
        : playSource === "local"
          ? (local.snapshot?.score ?? 0)
          : (game.snapshot?.score ?? 0);
    const mode =
      playSource === "cloud"
        ? (cloud.snapshot?.mode ?? "bible-trivia")
        : playSource === "local"
          ? (local.snapshot?.mode ?? "bible-trivia")
          : "bible-trivia";
    const next = recordJourney(current, completedId, score, mode);
    const unlocked = newlyUnlockedMilestones(current, next);
    localStorage.setItem("faith-trivia-journey", JSON.stringify(next));
    queueMicrotask(() => {
      setJourney(next);
      if (unlocked.length) {
        setMilestoneUnlocks(unlocked);
        setMessage(`Milestone unlocked: ${unlocked.join(", ")}!`);
      }
    });
  }, [
    completedId,
    playSource,
    local.snapshot?.score,
    local.snapshot?.mode,
    cloud.snapshot?.score,
    cloud.snapshot?.mode,
    game.snapshot?.score,
  ]);

  const reveal =
    playSource === "cloud"
      ? cloud.snapshot
      : playSource === "local"
        ? local.snapshot
        : game.snapshot;
  const revealKey = reveal?.status === "reveal" ? `${reveal.session_id}:${reveal.round_index}` : "";
  const selectedAnswer = reveal?.selected_option_id;
  const correctAnswer = reveal?.correct_option_id;
  const playSound = sound.play;
  useEffect(() => {
    if (!revealKey || !selectedAnswer || !correctAnswer || playedSoundFor.current === revealKey)
      return;
    playedSoundFor.current = revealKey;
    playSound(selectedAnswer === correctAnswer ? "correct" : "wrong");
  }, [revealKey, selectedAnswer, correctAnswer, playSound]);

  const openGame = (mode: PlayableMode) => {
    setSelectedMode(mode);
    setView("setup");
  };
  const play = () => openGame("bible-trivia");

  const startLocalSolo = (mode: PlayableMode, rules: GameRules, name: string) => {
    setPlaySource("local");
    game.clear();
    void local.run("solo", { mode, name, ...rules });
  };

  const startCloudSolo = async (mode: PlayableMode, rules: GameRules, name: string) => {
    game.clear();
    local.clear();
    cloud.clear();
    setPlaySource("cloud");
    await cloud.command("create_solo", { mode, name, ...rules });
  };

  const chooseSolo = (mode: PlayableMode, rules: GameRules) => {
    if (mode === "bible-trivia" && (player.user || localName)) {
      void withAuthBusy(async () => {
        if (!player.user) await player.quickPlay(localName);
        local.clear();
        setPlaySource("remote");
        await game.start(rules);
      });
    } else if (player.user || localName) {
      void withAuthBusy(async () => {
        const name = player.nickname || localName || "Player";
        if (!player.user) await player.quickPlay(name);
        await startCloudSolo(mode, rules, name);
      });
    } else {
      setPlayAfterAuth(true);
      setPendingSolo({ mode, rules });
      setView("account");
    }
  };

  const withAuthBusy = async (
    action: () => Promise<void>,
    onFailure?: (error: unknown) => void,
  ) => {
    setAuthBusy(true);
    setMessage("");
    try {
      await action();
    } catch (error) {
      onError(error);
      onFailure?.(error);
    } finally {
      setAuthBusy(false);
    }
  };

  const createRoom = (mode: PlayableMode, difficulty: Difficulty, name: string) =>
    void withAuthBusy(async () => {
      if (!player.user) await player.quickPlay(name);
      setLocalName(name);
      localStorage.setItem("faith-trivia-local-name", name);
      game.clear();
      local.clear();
      setPlaySource("cloud");
      await cloud.command("create_room", { mode, difficulty, name });
    });

  const joinRoom = (code: string, name: string) =>
    void withAuthBusy(
      async () => {
        setInviteError("");
        if (!player.user) await player.quickPlay(name);
        setLocalName(name);
        localStorage.setItem("faith-trivia-local-name", name);
        game.clear();
        try {
          setPlaySource("cloud");
          await cloud.command("join_room", { code, name });
          local.clear();
        } catch (error) {
          if (process.env.NODE_ENV !== "development") throw error;
          cloud.clear();
          setPlaySource("local");
          try {
            await local.command("join_room", { code, name });
          } catch {
            throw error;
          }
        }
      },
      (error) => setInviteError(errorMessage(error)),
    );

  const quickPlay = (name: string) =>
    void withAuthBusy(async () => {
      const nickname = name.trim();
      if (nickname.length < 2 || nickname.length > 24)
        throw new Error("Enter a name from 2 to 24 characters.");
      setLocalName(nickname);
      localStorage.setItem("faith-trivia-local-name", nickname);
      setPlayAfterAuth(false);
      if ((pendingSolo?.mode ?? "bible-trivia") === "bible-trivia") {
        await player.quickPlay(nickname);
        local.clear();
        setPlaySource("remote");
        await game.start(pendingSolo?.rules ?? DEFAULT_GAME_RULES);
      } else {
        await player.quickPlay(nickname);
        await startCloudSolo(pendingSolo!.mode, pendingSolo!.rules, nickname);
      }
      setPendingSolo(null);
    });

  const credentials = (mode: "signin" | "signup", email: string, password: string, name: string) =>
    void withAuthBusy(async () => {
      if (mode === "signup") {
        const signedIn = await player.signUp(email, password, name);
        if (!signedIn) {
          setMessage("Check your email to confirm your account, then sign in.");
          return;
        }
      } else {
        await player.signIn(email, password);
      }
      if (playAfterAuth && pendingSolo) {
        if (pendingSolo.mode === "bible-trivia") {
          setPlaySource("remote");
          await game.start(pendingSolo.rules);
        } else
          await startCloudSolo(
            pendingSolo.mode,
            pendingSolo.rules,
            player.nickname || name || localName || "Player",
          );
      } else setView("home");
      setPlayAfterAuth(false);
      setPendingSolo(null);
    });

  const upgradeEmail = (email: string) =>
    void withAuthBusy(async () => {
      await player.requestUpgrade(email);
      setMessage("Confirmation sent. Open the email link, then return here to set a password.");
    });

  const upgradePassword = (password: string) =>
    void withAuthBusy(async () => {
      await player.finishUpgrade(password);
      setMessage("Your player is saved. You can now sign in and keep your scores.");
    });

  const signOut = () =>
    void withAuthBusy(async () => {
      await player.signOut();
      game.clear();
      local.clear();
      cloud.clear();
      setView("home");
    });

  const busy = authBusy || game.busy || local.busy || cloud.busy;
  const resume = !!game.snapshot && game.snapshot.status !== "completed";

  return (
    <main className="app-shell">
      <AppHeader
        name={player.user ? player.nickname : localName || undefined}
        onHome={() => setView("home")}
        onAccount={() => setView("account")}
        onSettings={() => setSettingsOpen(true)}
      />
      {view === "home" && (
        <HomeView
          onGames={() => setView("games")}
          onPlay={play}
          onWhoAmI={() => openGame("who-am-i")}
          busy={busy}
          resume={resume}
        />
      )}
      {view === "games" && <GameLibrary onSelect={openGame} />}
      {view === "setup" && (
        <GameSetup
          mode={selectedMode}
          onBack={() => setView("games")}
          onSolo={chooseSolo}
          busy={busy}
          playerName={player.nickname || localName}
          inviteCode={
            typeof window === "undefined"
              ? ""
              : (new URLSearchParams(window.location.search).get("room")?.toUpperCase() ?? "")
          }
          journey={journey}
          onCreateRoom={createRoom}
          onJoinRoom={joinRoom}
        />
      )}
      {view === "invite" && (
        <InviteJoin
          code={
            initialInviteCode ||
            (typeof window === "undefined"
              ? ""
              : (new URLSearchParams(window.location.search).get("room")?.toUpperCase() ?? ""))
          }
          busy={busy}
          defaultName={player.nickname || localName}
          joinError={inviteError}
          onJoin={joinRoom}
          onEdit={() => setInviteError("")}
          onGames={() => setView("games")}
        />
      )}
      {view === "account" && (
        <AccountView
          user={player.user}
          nickname={player.nickname}
          upgradePending={player.upgradePending}
          busy={busy}
          onQuickPlay={quickPlay}
          onCredentials={credentials}
          onUpgradeEmail={upgradeEmail}
          onUpgradePassword={upgradePassword}
          onSignOut={signOut}
          onGames={() => setView("games")}
        />
      )}
      {view === "play" &&
        playSource === "cloud" &&
        cloud.snapshot &&
        (cloud.snapshot.solo ? (
          <SoloGameView
            snapshot={cloud.snapshot as SoloSnapshot}
            seconds={cloud.seconds}
            busy={busy}
            guest={false}
            mode={cloud.snapshot.mode}
            category={cloud.snapshot.category}
            onSpin={() => void cloud.run("spin", { id: cloud.snapshot!.session_id })}
            autoAdvance
            onSubmit={(option) => (
              sound.arm(),
              void cloud.run("answer", { id: cloud.snapshot!.session_id, option })
            )}
            onAdvance={() => {}}
            onReplay={() => {
              const previous = cloud.snapshot!;
              void withAuthBusy(async () =>
                startCloudSolo(
                  previous.mode,
                  {
                    difficulty: previous.difficulty,
                    question_count: previous.question_count,
                    time_limit_seconds:
                      previous.time_limit_seconds ?? DEFAULT_GAME_RULES.time_limit_seconds,
                  },
                  player.nickname || localName || "Player",
                ),
              );
            }}
            onLeave={() => {
              const id = cloud.snapshot!.session_id;
              void cloud.command("leave_room", { id }).catch(onError);
              cloud.clear();
              setView("games");
            }}
            onGames={() => {
              cloud.clear();
              setView("games");
            }}
            onSaveProgress={() => setView("account")}
          />
        ) : (
          <RoomView
            snapshot={cloud.snapshot}
            seconds={cloud.seconds}
            busy={busy}
            onAction={(action, body) => (
              action === "answer" ? sound.arm() : undefined,
              cloud.run(action, { id: cloud.snapshot!.session_id, ...body })
            )}
            onGames={() => {
              cloud.clear();
              setView("games");
            }}
          />
        ))}
      {view === "play" &&
        playSource === "local" &&
        local.snapshot &&
        (local.snapshot.room_code ? (
          <RoomView
            snapshot={local.snapshot}
            seconds={local.seconds}
            busy={busy}
            onAction={(action, body) => (
              action === "answer" ? sound.arm() : undefined,
              local.run(action, { id: local.snapshot!.session_id, ...body })
            )}
            onGames={() => {
              local.clear();
              setView("games");
            }}
          />
        ) : (
          local.snapshot.status !== "lobby" && (
            <SoloGameView
              snapshot={local.snapshot as SoloSnapshot}
              seconds={local.seconds}
              busy={busy}
              guest={!player.user}
              onSubmit={(option) => (
                sound.arm(),
                void local.run("answer", { id: local.snapshot!.session_id, option })
              )}
              onAdvance={() => void local.run("advance", { id: local.snapshot!.session_id })}
              onReplay={() =>
                startLocalSolo(
                  local.snapshot!.mode,
                  {
                    difficulty: local.snapshot!.difficulty,
                    question_count: local.snapshot!.question_count,
                    time_limit_seconds:
                      local.snapshot!.time_limit_seconds ?? DEFAULT_GAME_RULES.time_limit_seconds,
                  },
                  player.nickname || localName,
                )
              }
              onLeave={() => {
                local.clear();
                setView("games");
              }}
              onGames={() => {
                local.clear();
                setView("games");
              }}
              onSaveProgress={() => setView("account")}
            />
          )
        ))}
      {view === "play" && playSource === "remote" && game.snapshot && (
        <SoloGameView
          snapshot={game.snapshot}
          seconds={game.seconds}
          busy={busy}
          guest={!!player.user?.is_anonymous}
          onSubmit={(option) => (sound.arm(), void game.submit(option))}
          onAdvance={() => void game.advance()}
          onReplay={() =>
            void game.start({
              difficulty: game.snapshot?.difficulty ?? "easy",
              question_count: game.snapshot?.question_count ?? 10,
              time_limit_seconds:
                game.snapshot?.time_limit_seconds ?? DEFAULT_GAME_RULES.time_limit_seconds,
            })
          }
          onLeave={() => {
            void game.cancel();
            game.clear();
            setView("games");
          }}
          onGames={() => setView("games")}
          onSaveProgress={() => setView("account")}
        />
      )}
      <Toast message={message} onDismiss={() => setMessage("")} />
      {settingsOpen && (
        <GameSettings
          soundEnabled={sound.enabled}
          onSoundChange={sound.setSoundEnabled}
          onClose={() => setSettingsOpen(false)}
        />
      )}
      {milestoneUnlocks.length > 0 && (
        <MilestoneCelebration names={milestoneUnlocks} onClose={() => setMilestoneUnlocks([])} />
      )}
      <BottomNav view={view} onNavigate={setView} />
    </main>
  );
}
