"use client";

import { useCallback, useEffect, useState } from "react";
import type { User } from "@supabase/supabase-js";
import { supabase } from "@/lib/supabase/browser";

const UPGRADE_KEY = "faith-trivia-upgrade-pending";

export function usePlayer() {
  const [user, setUser] = useState<User | null>(null);
  const [nickname, setNickname] = useState("");
  const [loading, setLoading] = useState(true);
  const [upgradePending, setUpgradePending] = useState(false);

  useEffect(() => {
    let active = true;
    supabase.auth.getUser().then(({ data }) => {
      if (active) {
        setUpgradePending(localStorage.getItem(UPGRADE_KEY) === "yes");
        setUser(data.user);
        setLoading(false);
      }
    });
    const { data } = supabase.auth.onAuthStateChange((_event, session) => {
      if (active) {
        setUser(session?.user ?? null);
        setLoading(false);
      }
    });
    return () => {
      active = false;
      data.subscription.unsubscribe();
    };
  }, []);

  const userId = user?.id;
  useEffect(() => {
    if (!userId) return;
    let active = true;
    supabase
      .from("profiles")
      .select("nickname")
      .eq("id", userId)
      .single()
      .then(({ data }) => {
        if (active) setNickname(data?.nickname ?? "Player");
      });
    return () => {
      active = false;
    };
  }, [userId]);

  const quickPlay = useCallback(async (name: string) => {
    const nickname = name.trim().length >= 2 ? name.trim() : "Guest";
    const { data, error } = await supabase.auth.signInAnonymously({
      options: { data: { nickname } },
    });
    if (error) throw error;
    setUser(data.user);
    setNickname(nickname);
    return data.user;
  }, []);

  const signUp = useCallback(async (email: string, password: string, name: string) => {
    const nickname = name.trim().length >= 2 ? name.trim() : "Player";
    const { data, error } = await supabase.auth.signUp({
      email,
      password,
      options: { emailRedirectTo: `${window.location.origin}/auth/callback`, data: { nickname } },
    });
    if (error) throw error;
    if (data.session) {
      setUser(data.user);
      setNickname(nickname);
    }
    return !!data.session;
  }, []);

  const signIn = useCallback(async (email: string, password: string) => {
    const { data, error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) throw error;
    setUser(data.user);
    return data.user;
  }, []);

  const requestUpgrade = useCallback(
    async (email: string) => {
      if (!user?.is_anonymous) throw new Error("Only a guest can save this way.");
      const { error } = await supabase.auth.updateUser(
        { email },
        { emailRedirectTo: window.location.origin },
      );
      if (error) throw error;
      localStorage.setItem(UPGRADE_KEY, "yes");
      setUpgradePending(true);
    },
    [user],
  );

  const finishUpgrade = useCallback(async (password: string) => {
    const { data: current, error: currentError } = await supabase.auth.getUser();
    if (currentError) throw currentError;
    if (!current.user?.email_confirmed_at) throw new Error("Please confirm your email first.");
    const { data, error } = await supabase.auth.updateUser({ password });
    if (error) throw error;
    localStorage.removeItem(UPGRADE_KEY);
    setUpgradePending(false);
    setUser(data.user);
  }, []);

  const signOut = useCallback(async () => {
    const { error } = await supabase.auth.signOut();
    if (error) throw error;
    localStorage.removeItem(UPGRADE_KEY);
    setUpgradePending(false);
    setUser(null);
    setNickname("");
  }, []);

  return {
    user,
    nickname,
    loading,
    upgradePending,
    quickPlay,
    signUp,
    signIn,
    requestUpgrade,
    finishUpgrade,
    signOut,
  };
}
