import type { Example, LookupEntry, Settings, ShadowSentence, VoiceNote, Word } from '../types/word';
import { schedule, type Grade } from '../lib/sm2';
import type { ReminderSettings } from '../services/reminders';
import type { Db } from './types';

type Row = {
  id: number;
  term: string;
  normalized_term: string;
  language: string;
  translation_language: string;
  translation: string;
  transliteration: string | null;
  context: string;
  examples: string;
  created_at: number;
  ease: number;
  interval: number;
  due_at: number | null;
  last_reviewed_at: number | null;
};

type VoiceRow = { id: number; word_id: number; file: string; duration_ms: number; created_at: number; example_index: number | null };

const toVoiceNote = (r: VoiceRow): VoiceNote => ({
  id: r.id,
  wordId: r.word_id,
  file: r.file,
  durationMs: r.duration_ms,
  createdAt: r.created_at,
  exampleIndex: r.example_index,
});

function toWord(r: Row): Word {
  return {
    id: r.id,
    term: r.term,
    normalizedTerm: r.normalized_term,
    language: r.language,
    translationLanguage: r.translation_language,
    translation: r.translation,
    transliteration: r.transliteration,
    context: r.context,
    examples: JSON.parse(r.examples) as Example[],
    createdAt: r.created_at,
    ease: r.ease,
    interval: r.interval,
    dueAt: r.due_at ?? r.created_at,
    lastReviewedAt: r.last_reviewed_at,
  };
}

export type NewWord = LookupEntry & {
  normalizedTerm: string;
  language: string;
  translationLanguage: string;
};

export class WordRepository {
  constructor(private readonly db: Db, private readonly now: () => number = Date.now) {}

  async create(w: NewWord): Promise<Word> {
    const now = this.now();
    const res = await this.db.runAsync(
      `INSERT INTO words (term, normalized_term, language, translation_language, translation,
         transliteration, context, examples, created_at, due_at) VALUES (?,?,?,?,?,?,?,?,?,?)`,
      [w.term, w.normalizedTerm, w.language, w.translationLanguage, w.translation,
       w.transliteration, w.context, JSON.stringify(w.examples), now, now],
    );
    const created = await this.getById(res.lastInsertRowId);
    if (!created) throw new Error('Insert failed');
    return created;
  }

  async getById(id: number): Promise<Word | null> {
    const r = await this.db.getFirstAsync<Row>('SELECT * FROM words WHERE id = ?', [id]);
    return r ? toWord(r) : null;
  }

  async findByNormalizedTerm(language: string, normalizedTerm: string): Promise<Word | null> {
    const r = await this.db.getFirstAsync<Row>(
      'SELECT * FROM words WHERE language = ? AND normalized_term = ?',
      [language, normalizedTerm],
    );
    return r ? toWord(r) : null;
  }

  /** Newest first; optional text filter on term, normalized term or translation. */
  async list(query = ''): Promise<Word[]> {
    const q = query.trim();
    if (!q) {
      return (await this.db.getAllAsync<Row>('SELECT * FROM words ORDER BY created_at DESC, id DESC')).map(toWord);
    }
    const like = `%${q.toLowerCase().replace(/[\\%_]/g, '\\$&')}%`;
    const rows = await this.db.getAllAsync<Row>(
      `SELECT * FROM words
       WHERE lower(term) LIKE ? ESCAPE '\\' OR normalized_term LIKE ? ESCAPE '\\'
          OR lower(translation) LIKE ? ESCAPE '\\'
       ORDER BY created_at DESC, id DESC`,
      [like, like, like],
    );
    return rows.map(toWord);
  }

  /** Deletes the word and its voice note rows (files are removed by the voiceNotes service). */
  async delete(id: number): Promise<void> {
    await this.db.runAsync('DELETE FROM voice_notes WHERE word_id = ?', [id]);
    await this.db.runAsync('DELETE FROM words WHERE id = ?', [id]);
  }

  async getSettings(): Promise<Settings> {
    const rows = await this.db.getAllAsync<{ key: string; value: string }>('SELECT key, value FROM settings');
    const m = Object.fromEntries(rows.map((r) => [r.key, r.value]));
    return { targetLanguage: m.targetLanguage ?? 'ar', translationLanguage: m.translationLanguage ?? 'fr' };
  }

  async saveSettings(s: Settings): Promise<void> {
    for (const [k, v] of Object.entries(s)) {
      await this.db.runAsync('INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)', [k, v]);
    }
  }

  /** Number of words due at or before `ts`. */
  async countDueBy(ts: number): Promise<number> {
    const r = await this.db.getFirstAsync<{ n: number }>('SELECT COUNT(*) AS n FROM words WHERE due_at <= ?', [ts]);
    return r?.n ?? 0;
  }

  countDueNow(): Promise<number> {
    return this.countDueBy(this.now());
  }

  /** Most overdue first. */
  async listDue(now: number, limit: number): Promise<Word[]> {
    const rows = await this.db.getAllAsync<Row>(
      'SELECT * FROM words WHERE due_at <= ? ORDER BY due_at ASC, id ASC LIMIT ?',
      [now, limit],
    );
    return rows.map(toWord);
  }

  async recordReview(id: number, grade: Grade, now: number = this.now()): Promise<Word> {
    const w = await this.getById(id);
    if (!w) throw new Error('Mot introuvable');
    const next = schedule({ ease: w.ease, interval: w.interval }, grade, now);
    await this.db.runAsync(
      'UPDATE words SET ease = ?, interval = ?, due_at = ?, last_reviewed_at = ? WHERE id = ?',
      [next.ease, next.interval, next.dueAt, now, id],
    );
    return (await this.getById(id))!;
  }

  async getReminderSettings(): Promise<ReminderSettings> {
    const rows = await this.db.getAllAsync<{ key: string; value: string }>('SELECT key, value FROM settings');
    const m = Object.fromEntries(rows.map((r) => [r.key, r.value]));
    return {
      enabled: m.reminderEnabled === '1',
      hour: Number(m.reminderHour ?? 19),
      minute: Number(m.reminderMinute ?? 0),
    };
  }

  async saveReminderSettings(s: ReminderSettings): Promise<void> {
    const entries: [string, string][] = [
      ['reminderEnabled', s.enabled ? '1' : '0'],
      ['reminderHour', String(s.hour)],
      ['reminderMinute', String(s.minute)],
    ];
    for (const [k, v] of entries) {
      await this.db.runAsync('INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)', [k, v]);
    }
  }

  async addVoiceNote(n: {
    wordId: number;
    file: string;
    durationMs: number;
    exampleIndex?: number;
  }): Promise<VoiceNote> {
    const res = await this.db.runAsync(
      'INSERT INTO voice_notes (word_id, file, duration_ms, created_at, example_index) VALUES (?,?,?,?,?)',
      [n.wordId, n.file, n.durationMs, this.now(), n.exampleIndex ?? null],
    );
    const row = await this.db.getFirstAsync<VoiceRow>('SELECT * FROM voice_notes WHERE id = ?', [res.lastInsertRowId]);
    return toVoiceNote(row!);
  }

  /** Word voice notes only (not shadowing takes), newest first. */
  async listVoiceNotes(wordId: number): Promise<VoiceNote[]> {
    const rows = await this.db.getAllAsync<VoiceRow>(
      'SELECT * FROM voice_notes WHERE word_id = ? AND example_index IS NULL ORDER BY created_at DESC, id DESC',
      [wordId],
    );
    return rows.map(toVoiceNote);
  }

  /** Every voice file of a word (notes and shadowing takes); used when deleting the word. */
  async listAllVoiceFiles(wordId: number): Promise<string[]> {
    const rows = await this.db.getAllAsync<{ file: string }>('SELECT file FROM voice_notes WHERE word_id = ?', [wordId]);
    return rows.map((r) => r.file);
  }

  /** Shadowing takes for one example sentence, newest first. */
  async listShadowTakes(wordId: number, exampleIndex: number): Promise<VoiceNote[]> {
    const rows = await this.db.getAllAsync<VoiceRow>(
      'SELECT * FROM voice_notes WHERE word_id = ? AND example_index = ? ORDER BY created_at DESC, id DESC',
      [wordId, exampleIndex],
    );
    return rows.map(toVoiceNote);
  }

  /** All example sentences of the words in `language`, newest word first, with their take counts. */
  async listShadowSentences(language: string, query = ''): Promise<ShadowSentence[]> {
    const words = (
      await this.db.getAllAsync<Row>(
        'SELECT * FROM words WHERE language = ? ORDER BY created_at DESC, id DESC',
        [language],
      )
    ).map(toWord);
    const counts = await this.db.getAllAsync<{ word_id: number; example_index: number; n: number }>(
      `SELECT v.word_id, v.example_index, COUNT(*) AS n FROM voice_notes v
       JOIN words w ON w.id = v.word_id WHERE w.language = ? AND v.example_index IS NOT NULL
       GROUP BY v.word_id, v.example_index`,
      [language],
    );
    const byKey = new Map(counts.map((c) => [`${c.word_id}:${c.example_index}`, c.n]));
    const q = query.trim().toLowerCase();
    const out: ShadowSentence[] = [];
    for (const w of words) {
      w.examples.forEach((e, i) => {
        if (q && !`${e.text} ${e.translation} ${w.term}`.toLowerCase().includes(q)) return;
        out.push({
          wordId: w.id,
          exampleIndex: i,
          term: w.term,
          language: w.language,
          text: e.text,
          translation: e.translation,
          takes: byKey.get(`${w.id}:${i}`) ?? 0,
        });
      });
    }
    return out;
  }

  async getVoiceNote(id: number): Promise<VoiceNote | null> {
    const r = await this.db.getFirstAsync<VoiceRow>('SELECT * FROM voice_notes WHERE id = ?', [id]);
    return r ? toVoiceNote(r) : null;
  }

  async deleteVoiceNote(id: number): Promise<void> {
    await this.db.runAsync('DELETE FROM voice_notes WHERE id = ?', [id]);
  }
}
