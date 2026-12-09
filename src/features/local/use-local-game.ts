"use client";

import { useCallback, useEffect, useState } from "react";
import type { SoloSnapshot } from "@/features/solo/types";
import type { PlayableMode } from "@/features/games/game-catalog";

export type RoomPlayer = {
  name: string;
  ready: boolean;
  score: number;
  correct: number;
  me: boolean;
  host: boolean;
};
export type LocalSnapshot = Omit<SoloSnapshot, "status"> & {
  status: SoloSnapshot["status"] | "lobby";
  mode: PlayableMode;
  difficulty: "easy" | "medium" | "hard";
  solo?: boolean;
  category?: string;
  time_limit_seconds?: number;
  room_code?: string;
  host: boolean;
  players: RoomPlayer[];
};

const LOCAL_KEY = "faith-trivia-local-session";

export function useLocalGame(onOpen: () => void, onError: (error: unknown) => void) {
  const [snapshot, setSnapshot] = useState<LocalSnapshot | null>(null);
  const [busy, setBusy] = useState(false);
  const [seconds, setSeconds] = useState(20);

  const command = useCallback(
    async (action: string, body: Record<string, unknown> = {}) => {
      const response = await fetch("/api/local-game", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ action, ...body }),
      });
      const data = await response.json();
      if (!response.ok) throw new Error(data.error ?? "Game unavailable.");
      if (action === "leave_room") {
        localStorage.removeItem(LOCAL_KEY);
        setSnapshot(null);
        return data as LocalSnapshot;
      }
      const next = data as LocalSnapshot;
      setSnapshot(next);
      localStorage.setItem(LOCAL_KEY, next.session_id);
      onOpen();
      return next;
    },
    [onOpen],
  );

  const restore = useCallback(async () => {
    const id = localStorage.getItem(LOCAL_KEY);
    if (!id) return;
    try {
      await command("snapshot", { id });
    } catch {
      localStorage.removeItem(LOCAL_KEY);
      setSnapshot(null);
    }
  }, [command]);

  const run = useCallback(
    async (action: string, body: Record<string, unknown> = {}) => {
      setBusy(true);
      try {
        await command(action, body);
      } catch (error) {
        onError(error);
      } finally {
        setBusy(false);
      }
    },
    [command, onError],
  );

  const sessionId = snapshot?.session_id;
  const status = snapshot?.status;
  const roomCode = snapshot?.room_code;
  useEffect(() => {
    if (!sessionId || status === "completed") return;
    const timer = window.setInterval(
      () => {
        void command("snapshot", { id: sessionId }).catch(onError);
      },
      roomCode ? 1000 : 2000,
    );
    return () => window.clearInterval(timer);
  }, [sessionId, status, roomCode, command, onError]);

  useEffect(() => {
    if (snapshot?.status !== "question_open" || !snapshot.deadline_at) return;
    const deadline = new Date(snapshot.deadline_at).getTime();
    const tick = () => setSeconds(Math.max(0, Math.ceil((deadline - Date.now()) / 1000)));
    tick();
    const timer = window.setInterval(tick, 250);
    return () => window.clearInterval(timer);
  }, [snapshot?.status, snapshot?.deadline_at]);

  const clear = useCallback(() => {
    localStorage.removeItem(LOCAL_KEY);
    setSnapshot(null);
  }, []);
  return { snapshot, seconds, busy, command, restore, run, clear };
}
