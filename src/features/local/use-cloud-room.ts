"use client";

import { useCallback, useEffect, useState } from "react";
import { supabase } from "@/lib/supabase/browser";
import type { Json } from "@/lib/supabase/database.types";
import type { LocalSnapshot } from "./use-local-game";

const CLOUD_KEY = "faith-trivia-cloud-room";

export function useCloudRoom(onOpen: () => void, onError: (error: unknown) => void) {
  const [snapshot, setSnapshot] = useState<LocalSnapshot | null>(null);
  const [busy, setBusy] = useState(false);
  const [seconds, setSeconds] = useState(20);

  const command = useCallback(
    async (action: string, body: Record<string, unknown> = {}) => {
      const { data, error } = await supabase.rpc("live_room_command", {
        p_action: action,
        p_payload: body as Json,
      });
      if (error) throw error;
      if (action === "leave_room") {
        if (localStorage.getItem(CLOUD_KEY) === body.id) localStorage.removeItem(CLOUD_KEY);
        setSnapshot((current) => (current?.session_id === body.id ? null : current));
        return data as LocalSnapshot;
      }
      const next = data as unknown as LocalSnapshot;
      setSnapshot(next);
      localStorage.setItem(CLOUD_KEY, next.session_id);
      onOpen();
      return next;
    },
    [onOpen],
  );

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

  const restore = useCallback(async () => {
    const id = localStorage.getItem(CLOUD_KEY);
    if (!id) return;
    try {
      await command("snapshot", { id });
    } catch {
      localStorage.removeItem(CLOUD_KEY);
      setSnapshot(null);
    }
  }, [command]);

  useEffect(() => {
    if (!snapshot?.session_id || snapshot.status === "completed") return;
    const timer = window.setInterval(() => {
      void command("snapshot", { id: snapshot.session_id }).catch(onError);
    }, 1000);
    return () => window.clearInterval(timer);
  }, [snapshot?.session_id, snapshot?.status, command, onError]);

  useEffect(() => {
    if (snapshot?.status !== "question_open" || !snapshot.deadline_at) return;
    const deadline = new Date(snapshot.deadline_at).getTime();
    const tick = () => setSeconds(Math.max(0, Math.ceil((deadline - Date.now()) / 1000)));
    tick();
    const timer = window.setInterval(tick, 250);
    return () => window.clearInterval(timer);
  }, [snapshot?.status, snapshot?.deadline_at]);

  const clear = useCallback(() => {
    localStorage.removeItem(CLOUD_KEY);
    setSnapshot(null);
  }, []);

  return { snapshot, seconds, busy, command, run, restore, clear };
}
