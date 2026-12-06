import type { WordRepository } from '../db/wordRepository';
import { normalizeTerm } from '../lib/normalize';
import type { Grade } from '../lib/sm2';
import type { ReminderSettings } from './reminders';
import type { Example, Settings } from '../types/word';

export const BACKUP_VERSION = 1;

export type BackupWord = {
  term: string;
  language: string;
  translationLanguage: string;
  translation: string;
  transliteration: string | null;
  context: string;
  examples: Example[];
  createdAt: number;
  ease: number;
  interval: number;
  dueAt: number;
  lastReviewedAt: number | null;
  reviews: { grade: Grade; reviewedAt: number }[];
};

export type Backup = {
  app: 'omnilang';
  version: number;
  exportedAt: number;
  /** Informational only: never applied on import. */
  settings: Settings;
  reminder: ReminderSettings;
  words: BackupWord[];
};

export class BackupError extends Error {}

export async function buildBackup(repo: WordRepository, now: number = Date.now()): Promise<Backup> {
  return {
    app: 'omnilang',
    version: BACKUP_VERSION,
    exportedAt: now,
    settings: await repo.getSettings(),
    reminder: await repo.getReminderSettings(),
    words: await repo.exportWords(),
  };
}

const GRADES: Grade[] = ['again', 'hard', 'good', 'easy'];
const isStr = (v: unknown): v is string => typeof v === 'string' && v.trim().length > 0;
const isNum = (v: unknown): v is number => typeof v === 'number' && Number.isFinite(v);

/** Parses and validates untrusted backup text. Throws BackupError with a user-readable message. */
export function parseBackup(text: string): Backup {
  let data: unknown;
  try {
    data = JSON.parse(text);
  } catch {
    throw new BackupError("Ce fichier n'est pas un JSON valide.");
  }
  const d = data as Record<string, unknown> | null;
  if (!d || typeof d !== 'object' || d.app !== 'omnilang' || !Array.isArray(d.words)) {
    throw new BackupError("Ce fichier n'est pas une sauvegarde Omnilang.");
  }
  if (d.version !== BACKUP_VERSION) {
    throw new BackupError(`Version de sauvegarde non prise en charge (${String(d.version)}).`);
  }
  const words = d.words.map((raw, i): BackupWord => {
    const w = raw as Record<string, unknown> | null;
    const bad = () => new BackupError(`Mot n°${i + 1} invalide dans la sauvegarde.`);
    if (!w || !isStr(w.term) || !isStr(w.language) || !isStr(w.translationLanguage) || !isStr(w.translation) || !isStr(w.context)) throw bad();
    if (!Array.isArray(w.examples) || !isNum(w.createdAt) || !isNum(w.ease) || !isNum(w.interval) || !isNum(w.dueAt)) throw bad();
    const examples = w.examples.map((e) => {
      const ex = e as Record<string, unknown> | null;
      if (!ex || !isStr(ex.text) || !isStr(ex.translation)) throw bad();
      return { text: ex.text, translation: ex.translation };
    });
    const reviews = (Array.isArray(w.reviews) ? w.reviews : []).map((r) => {
      const rv = r as Record<string, unknown> | null;
      if (!rv || !GRADES.includes(rv.grade as Grade) || !isNum(rv.reviewedAt)) throw bad();
      return { grade: rv.grade as Grade, reviewedAt: rv.reviewedAt };
    });
    return {
      term: w.term,
      language: w.language,
      translationLanguage: w.translationLanguage,
      translation: w.translation,
      transliteration: isStr(w.transliteration) ? w.transliteration : null,
      context: w.context,
      examples,
      createdAt: w.createdAt,
      ease: Math.max(1.3, w.ease),
      interval: Math.max(0, Math.round(w.interval)),
      dueAt: w.dueAt,
      lastReviewedAt: isNum(w.lastReviewedAt) ? w.lastReviewedAt : null,
      reviews,
    };
  });
  return {
    app: 'omnilang',
    version: BACKUP_VERSION,
    exportedAt: isNum(d.exportedAt) ? d.exportedAt : 0,
    settings: d.settings as Settings,
    reminder: d.reminder as ReminderSettings,
    words,
  };
}

export type ImportResult = { added: number; skipped: number };

/** Merges a backup: existing words (same language + normalized term) are kept untouched. All-or-nothing. */
export async function importBackup(repo: WordRepository, text: string): Promise<ImportResult> {
  const backup = parseBackup(text);
  return repo.importWords(backup.words.map((w) => ({ ...w, normalizedTerm: normalizeTerm(w.term) })));
}
