export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[];

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.1";
  };
  public: {
    Tables: {
      answer_keys: {
        Row: {
          correct_option_id: string;
          explanation: string;
          question_revision_id: string;
        };
        ComputedFields: never;
        Insert: {
          correct_option_id: string;
          explanation: string;
          question_revision_id: string;
        };
        Update: {
          correct_option_id?: string;
          explanation?: string;
          question_revision_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "answer_keys_question_revision_id_fkey";
            columns: ["question_revision_id"];
            isOneToOne: true;
            referencedRelation: "question_revisions";
            referencedColumns: ["id"];
          },
        ];
      };
      game_results: {
        Row: {
          correct_count: number;
          created_at: string;
          rank: number;
          score: number;
          session_id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          correct_count: number;
          created_at?: string;
          rank: number;
          score: number;
          session_id: string;
          user_id: string;
        };
        Update: {
          correct_count?: number;
          created_at?: string;
          rank?: number;
          score?: number;
          session_id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_results_session_id_fkey";
            columns: ["session_id"];
            isOneToOne: false;
            referencedRelation: "game_sessions";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_results_user_id_fkey";
            columns: ["user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_rooms: {
        Row: {
          code_hash: string;
          created_at: string;
          expires_at: string;
          game_id: string;
          host_user_id: string;
          id: string;
          max_players: number;
          status: string;
        };
        ComputedFields: never;
        Insert: {
          code_hash: string;
          created_at?: string;
          expires_at: string;
          game_id: string;
          host_user_id: string;
          id?: string;
          max_players?: number;
          status?: string;
        };
        Update: {
          code_hash?: string;
          created_at?: string;
          expires_at?: string;
          game_id?: string;
          host_user_id?: string;
          id?: string;
          max_players?: number;
          status?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_rooms_game_id_fkey";
            columns: ["game_id"];
            isOneToOne: false;
            referencedRelation: "games";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_rooms_host_user_id_fkey";
            columns: ["host_user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["id"];
          },
        ];
      };
      game_rounds: {
        Row: {
          closed_at: string | null;
          deadline_at: string | null;
          id: string;
          opened_at: string | null;
          option_order_json: NonNullable<Json>;
          question_revision_id: string;
          round_index: number;
          session_id: string;
        };
        ComputedFields: never;
        Insert: {
          closed_at?: string | null;
          deadline_at?: string | null;
          id?: string;
          opened_at?: string | null;
          option_order_json: NonNullable<Json>;
          question_revision_id: string;
          round_index: number;
          session_id: string;
        };
        Update: {
          closed_at?: string | null;
          deadline_at?: string | null;
          id?: string;
          opened_at?: string | null;
          option_order_json?: NonNullable<Json>;
          question_revision_id?: string;
          round_index?: number;
          session_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_rounds_question_revision_id_fkey";
            columns: ["question_revision_id"];
            isOneToOne: false;
            referencedRelation: "question_revisions";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_rounds_session_id_fkey";
            columns: ["session_id"];
            isOneToOne: false;
            referencedRelation: "game_sessions";
            referencedColumns: ["id"];
          },
        ];
      };
      game_sections: {
        Row: {
          id: string;
          name: string;
          slug: string;
          sort_order: number;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          name: string;
          slug: string;
          sort_order: number;
        };
        Update: {
          id?: string;
          name?: string;
          slug?: string;
          sort_order?: number;
        };
        Relationships: [];
      };
      game_sessions: {
        Row: {
          completed_at: string | null;
          created_at: string;
          game_id: string;
          id: string;
          question_count: number;
          room_id: string | null;
          round_seconds: number;
          solo_user_id: string | null;
          state_version: number;
          status: string;
        };
        ComputedFields: never;
        Insert: {
          completed_at?: string | null;
          created_at?: string;
          game_id: string;
          id?: string;
          question_count: number;
          room_id?: string | null;
          round_seconds: number;
          solo_user_id?: string | null;
          state_version?: number;
          status: string;
        };
        Update: {
          completed_at?: string | null;
          created_at?: string;
          game_id?: string;
          id?: string;
          question_count?: number;
          room_id?: string | null;
          round_seconds?: number;
          solo_user_id?: string | null;
          state_version?: number;
          status?: string;
        };
        Relationships: [
          {
            foreignKeyName: "game_sessions_game_id_fkey";
            columns: ["game_id"];
            isOneToOne: false;
            referencedRelation: "games";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_sessions_room_id_fkey";
            columns: ["room_id"];
            isOneToOne: true;
            referencedRelation: "game_rooms";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "game_sessions_solo_user_id_fkey";
            columns: ["solo_user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["id"];
          },
        ];
      };
      games: {
        Row: {
          description: string;
          id: string;
          kind: string;
          section_id: string;
          slug: string;
          sort_order: number;
          status: string;
          supports_room: boolean;
          supports_solo: boolean;
          title: string;
        };
        ComputedFields: never;
        Insert: {
          description: string;
          id?: string;
          kind: string;
          section_id: string;
          slug: string;
          sort_order?: number;
          status?: string;
          supports_room?: boolean;
          supports_solo?: boolean;
          title: string;
        };
        Update: {
          description?: string;
          id?: string;
          kind?: string;
          section_id?: string;
          slug?: string;
          sort_order?: number;
          status?: string;
          supports_room?: boolean;
          supports_solo?: boolean;
          title?: string;
        };
        Relationships: [
          {
            foreignKeyName: "games_section_id_fkey";
            columns: ["section_id"];
            isOneToOne: false;
            referencedRelation: "game_sections";
            referencedColumns: ["id"];
          },
        ];
      };
      player_answers: {
        Row: {
          id: string;
          is_correct: boolean;
          option_id: string;
          points: number;
          round_id: string;
          submitted_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          is_correct: boolean;
          option_id: string;
          points: number;
          round_id: string;
          submitted_at?: string;
          user_id: string;
        };
        Update: {
          id?: string;
          is_correct?: boolean;
          option_id?: string;
          points?: number;
          round_id?: string;
          submitted_at?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "player_answers_round_id_fkey";
            columns: ["round_id"];
            isOneToOne: false;
            referencedRelation: "game_rounds";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "player_answers_user_id_fkey";
            columns: ["user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["id"];
          },
        ];
      };
      profiles: {
        Row: {
          created_at: string;
          id: string;
          nickname: string;
          updated_at: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id: string;
          nickname?: string;
          updated_at?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          nickname?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      question_revisions: {
        Row: {
          content_license_note: string;
          created_at: string;
          difficulty: string;
          game_id: string;
          id: string;
          options_json: NonNullable<Json>;
          prompt: string;
          question_id: string;
          revision: number;
          source_reference: string;
          status: string;
          translation_code: string | null;
        };
        ComputedFields: never;
        Insert: {
          content_license_note: string;
          created_at?: string;
          difficulty?: string;
          game_id: string;
          id?: string;
          options_json: NonNullable<Json>;
          prompt: string;
          question_id?: string;
          revision: number;
          source_reference: string;
          status: string;
          translation_code?: string | null;
        };
        Update: {
          content_license_note?: string;
          created_at?: string;
          difficulty?: string;
          game_id?: string;
          id?: string;
          options_json?: NonNullable<Json>;
          prompt?: string;
          question_id?: string;
          revision?: number;
          source_reference?: string;
          status?: string;
          translation_code?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "question_revisions_game_id_fkey";
            columns: ["game_id"];
            isOneToOne: false;
            referencedRelation: "games";
            referencedColumns: ["id"];
          },
        ];
      };
      room_players: {
        Row: {
          is_ready: boolean;
          joined_at: string;
          left_at: string | null;
          nickname_snapshot: string;
          room_id: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          is_ready?: boolean;
          joined_at?: string;
          left_at?: string | null;
          nickname_snapshot: string;
          room_id: string;
          user_id: string;
        };
        Update: {
          is_ready?: boolean;
          joined_at?: string;
          left_at?: string | null;
          nickname_snapshot?: string;
          room_id?: string;
          user_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "room_players_room_id_fkey";
            columns: ["room_id"];
            isOneToOne: false;
            referencedRelation: "game_rooms";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "room_players_user_id_fkey";
            columns: ["user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["id"];
          },
        ];
      };
    };
    Views: {
      [_ in never]: never;
    };
    Functions: {
      start_solo_game: { Args: { p_game_slug?: string }; Returns: string };
      start_solo_game_configured: {
        Args: {
          p_game_slug: string;
          p_difficulty: string;
          p_question_count: number;
          p_round_seconds: number;
        };
        Returns: string;
      };
      cancel_solo_game: { Args: { p_session_id: string }; Returns: boolean };
      get_solo_snapshot: { Args: { p_session_id: string }; Returns: Json };
      submit_solo_answer: { Args: { p_session_id: string; p_option_id: string }; Returns: Json };
      advance_solo_round: { Args: { p_session_id: string }; Returns: Json };
      live_room_command: { Args: { p_action: string; p_payload?: Json }; Returns: Json };
    };
    Enums: {
      [_ in never]: never;
    };
    CompositeTypes: {
      [_ in never]: never;
    };
  };
};

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">;

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">];

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R;
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R;
      }
      ? R
      : never
    : never;

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema["Tables"] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I;
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I;
      }
      ? I
      : never
    : never;

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    keyof DefaultSchema["Tables"] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U;
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U;
      }
      ? U
      : never
    : never;

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    keyof DefaultSchema["Enums"] | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never;

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    keyof DefaultSchema["CompositeTypes"] | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals;
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never;

export const Constants = {
  public: {
    Enums: {},
  },
} as const;
