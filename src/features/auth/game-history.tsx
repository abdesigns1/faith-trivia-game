"use client";

import { useEffect, useState } from "react";
import { supabase } from "@/lib/supabase/browser";

type Result = { session_id: string; score: number; correct_count: number; created_at: string };

export function GameHistory({ userId }: { userId: string }) {
  const [results, setResults] = useState<Result[]>([]);

  useEffect(() => {
    let active = true;
    supabase
      .from("game_results")
      .select("session_id, score, correct_count, created_at")
      .eq("user_id", userId)
      .order("created_at", { ascending: false })
      .limit(10)
      .then(({ data }) => {
        if (active) setResults(data ?? []);
      });
    return () => {
      active = false;
    };
  }, [userId]);

  return (
    <div className="history">
      <h3>Recent games</h3>
      {results.length ? (
        <ul>
          {results.map((result) => (
            <li key={result.session_id}>
              <span>
                Bible Trivia <small>{new Date(result.created_at).toLocaleDateString()}</small>
              </span>
              <strong>
                {result.score} pts · {result.correct_count}/10
              </strong>
            </li>
          ))}
        </ul>
      ) : (
        <p>Finish a game to see your results here.</p>
      )}
    </div>
  );
}
