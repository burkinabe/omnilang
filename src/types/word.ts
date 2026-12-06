export type Example = { text: string; translation: string };

/** Content returned by the LLM lookup (validated). */
export type LookupEntry = {
  term: string;
  translation: string;
  transliteration: string | null;
  context: string;
  examples: Example[];
};

export type Word = LookupEntry & {
  id: number;
  normalizedTerm: string;
  language: string;
  translationLanguage: string;
  createdAt: number;
  // Spaced repetition state (phase 2)
  ease: number;
  interval: number;
  dueAt: number;
  lastReviewedAt: number | null;
};

export type Settings = {
  targetLanguage: string;
  translationLanguage: string;
};

export type VoiceNote = {
  id: number;
  wordId: number;
  /** File name inside the voice-notes directory. */
  file: string;
  durationMs: number;
  createdAt: number;
  /** null for a word voice note; index into word.examples for a shadowing take. */
  exampleIndex: number | null;
};

export type ShadowSentence = {
  wordId: number;
  exampleIndex: number;
  term: string;
  language: string;
  text: string;
  translation: string;
  takes: number;
};
