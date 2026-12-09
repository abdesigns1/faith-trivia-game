export type Option = { id: string; label: string };

export type SoloSnapshot = {
  status: "spin_ready" | "spinning" | "question_open" | "reveal" | "completed";
  session_id: string;
  round_index?: number;
  question_count: number;
  difficulty?: "easy" | "medium" | "hard";
  time_limit_seconds?: number;
  prompt?: string;
  options?: Option[];
  source_reference?: string;
  deadline_at?: string;
  wheel_started_at?: string;
  selected_option_id?: string | null;
  correct_option_id?: string;
  explanation?: string;
  points?: number;
  score: number;
  correct_count?: number;
};
