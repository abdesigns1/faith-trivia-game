"use client";

import { useCallback, useEffect, useState } from "react";
import { supabase } from "@/lib/supabase/browser";
import type { SoloSnapshot } from "./types";
import type { GameRules } from "@/features/games/game-rules";

const SESSION_KEY = "faith-trivia-solo-session";

export function useSoloGame(onOpen: () => void, onError: (error: unknown) => void) {
  const [snapshot, setSnapshot] = useState<SoloSnapshot | null>(null);
  const [busy, setBusy] = useState(false);
  const [seconds, setSeconds] = useState(20);

  const load = useCallback(
    async (id: string) => {
      const { data, error } = await supabase.rpc("get_solo_snapshot", { p_session_id: id });
      if (error) throw error;
      const next = data as unknown as SoloSnapshot;
      setSnapshot(next);
      onOpen();
      return next;
    },
    [onOpen],
  );

  const restore = useCallback(async () => {
    const id = localStorage.getItem(SESSION_KEY);
    if (!id) return;
    try {
      await load(id);
    } catch {
      localStorage.removeItem(SESSION_KEY);
      setSnapshot(null);
    }
  }, [load]);

  const start = useCallback(
    async (rules: GameRules) => {
      setBusy(true);
      try {
        const { data, error } = await supabase.rpc("start_solo_game_configured", {
          p_game_slug: "bible-trivia",
          p_difficulty: rules.difficulty,
          p_question_count: rules.question_count,
          p_round_seconds: rules.time_limit_seconds,
        });
        if (error) throw error;
        localStorage.setItem(SESSION_KEY, data);
        await load(data);
      } catch (error) {
        onError(error);
      } finally {
        setBusy(false);
      }
    },
    [load, onError],
  );

  const cancel = useCallback(async () => {
    if (!snapshot || busy) return false;
    const sessionId = snapshot.session_id;
    setBusy(true);
    try {
      const { error } = await supabase.rpc("cancel_solo_game", {
        p_session_id: sessionId,
      });
      if (error) throw error;
      if (localStorage.getItem(SESSION_KEY) === sessionId) localStorage.removeItem(SESSION_KEY);
      setSnapshot((current) => (current?.session_id === sessionId ? null : current));
      return true;
    } catch (error) {
      onError(error);
      return false;
    } finally {
      setBusy(false);
    }
  }, [snapshot, busy, onError]);

  const submit = useCallback(
    async (optionId: string) => {
      if (!snapshot || busy || snapshot.status !== "question_open") return;
      setBusy(true);
      try {
        const { data, error } = await supabase.rpc("submit_solo_answer", {
          p_session_id: snapshot.session_id,
          p_option_id: optionId,
        });
        if (error) throw error;
        setSnapshot(data as unknown as SoloSnapshot);
      } catch (error) {
        onError(error);
        await load(snapshot.session_id).catch(() => {});
      } finally {
        setBusy(false);
      }
    },
    [snapshot, busy, load, onError],
  );

  const advance = useCallback(async () => {
    if (!snapshot || busy) return;
    setBusy(true);
    try {
      const { data, error } = await supabase.rpc("advance_solo_round", {
        p_session_id: snapshot.session_id,
      });
      if (error) throw error;
      setSnapshot(data as unknown as SoloSnapshot);
    } catch (error) {
      onError(error);
    } finally {
      setBusy(false);
    }
  }, [snapshot, busy, onError]);

  const clear = useCallback(() => {
    localStorage.removeItem(SESSION_KEY);
    setSnapshot(null);
  }, []);

  useEffect(() => {
    if (snapshot?.status !== "question_open" || !snapshot.deadline_at) return;
    const deadline = new Date(snapshot.deadline_at).getTime();
    const tick = () => setSeconds(Math.max(0, Math.ceil((deadline - Date.now()) / 1000)));
    tick();
    const timer = window.setInterval(tick, 250);
    return () => window.clearInterval(timer);
  }, [snapshot]);

  useEffect(() => {
    if (seconds !== 0 || snapshot?.status !== "question_open") return;
    const timer = window.setTimeout(() => load(snapshot.session_id).catch(onError), 300);
    return () => window.clearTimeout(timer);
  }, [seconds, snapshot, load, onError]);

  return { snapshot, busy, seconds, restore, start, submit, advance, cancel, clear };
}
