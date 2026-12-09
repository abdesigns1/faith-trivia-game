export type PlayableMode =
  | "bible-trivia"
  | "who-am-i"
  | "complete-the-scripture"
  | "spin-the-wheel"
  | "guess-the-bible-story"
  | "church-feud";

export type Difficulty = "easy" | "medium" | "hard";

export const gameCatalog: Record<
  PlayableMode,
  { title: string; description: string; category: string; icon: string; maxQuestions: number }
> = {
  "bible-trivia": {
    title: "Bible Trivia",
    description: "Choose up to 50 Scripture questions in a timed run.",
    category: "Biblical Games",
    icon: "✦",
    maxQuestions: 50,
  },
  "who-am-i": {
    title: "Who Am I?",
    description: "Identify people from the Bible as new clues appear.",
    category: "Biblical Games",
    icon: "?",
    maxQuestions: 10,
  },
  "complete-the-scripture": {
    title: "Complete the Scripture",
    description: "Fill the missing word in a familiar Bible verse.",
    category: "Biblical Games",
    icon: "▣",
    maxQuestions: 10,
  },
  "spin-the-wheel": {
    title: "Spin the Wheel",
    description: "Spin for a Bible book, then answer its surprise question.",
    category: "Biblical Games",
    icon: "◉",
    maxQuestions: 10,
  },
  "guess-the-bible-story": {
    title: "Guess the Bible Story",
    description: "Follow the clues and name the Bible story.",
    category: "Biblical Games",
    icon: "✧",
    maxQuestions: 10,
  },
  "church-feud": {
    title: "Church Feud",
    description: "Guess the top answer on our playful house board.",
    category: "Group Games",
    icon: "★",
    maxQuestions: 10,
  },
};
