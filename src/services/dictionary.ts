import type { WordRepository } from '../db/wordRepository';
import { normalizeTerm } from '../lib/normalize';
import type { LookupEntry, Settings, Word } from '../types/word';
import type { LookupRequest } from './lookup';

export type DictionaryResult = { word: Word; fromCache: boolean };

/**
 * Returns the stored card for a term if present (no network), otherwise
 * looks it up and saves it. Nothing is saved if the lookup fails.
 */
export async function searchWord(
  rawTerm: string,
  settings: Settings,
  repo: WordRepository,
  lookup: (req: LookupRequest) => Promise<LookupEntry>,
): Promise<DictionaryResult> {
  const term = rawTerm.trim();
  const normalizedTerm = normalizeTerm(term);
  if (!normalizedTerm) throw new Error('Saisis un mot à rechercher');

  const existing = await repo.findByNormalizedTerm(settings.targetLanguage, normalizedTerm);
  if (existing) return { word: existing, fromCache: true };

  const entry = await lookup({
    term,
    language: settings.targetLanguage,
    translationLanguage: settings.translationLanguage,
  });
  // The LLM may return a canonical form of the term; key on both to avoid duplicates.
  const canonical = normalizeTerm(entry.term);
  const dup = canonical !== normalizedTerm
    ? await repo.findByNormalizedTerm(settings.targetLanguage, canonical)
    : null;
  if (dup) return { word: dup, fromCache: true };

  const word = await repo.create({
    ...entry,
    normalizedTerm: canonical || normalizedTerm,
    language: settings.targetLanguage,
    translationLanguage: settings.translationLanguage,
  });
  return { word, fromCache: false };
}
