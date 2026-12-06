import type { Example, LookupEntry, Settings, Word } from '../types/word';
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
};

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
    const res = await this.db.runAsync(
      `INSERT INTO words (term, normalized_term, language, translation_language, translation,
         transliteration, context, examples, created_at) VALUES (?,?,?,?,?,?,?,?,?)`,
      [w.term, w.normalizedTerm, w.language, w.translationLanguage, w.translation,
       w.transliteration, w.context, JSON.stringify(w.examples), this.now()],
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

  async delete(id: number): Promise<void> {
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
}
