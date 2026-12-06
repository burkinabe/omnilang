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
};

export type Settings = {
  targetLanguage: string;
  translationLanguage: string;
};
