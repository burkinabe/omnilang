import { migrate } from '../src/db/migrations';
import { WordRepository } from '../src/db/wordRepository';
import { createTestDb, entry } from './helpers';

async function setup() {
  const db = createTestDb();
  await migrate(db);
  let t = 1000;
  return new WordRepository(db, () => t++);
}
const nw = (term: string, norm: string, translation = 'livre') => ({
  ...entry(term), translation, normalizedTerm: norm, language: 'ar', translationLanguage: 'fr',
});

test('migrate is idempotent', async () => {
  const db = createTestDb();
  await migrate(db);
  await migrate(db);
});

test('create + getById round-trips examples and fields', async () => {
  const repo = await setup();
  const w = await repo.create(nw('كتاب', 'كتاب'));
  expect(await repo.getById(w.id)).toEqual(w);
  expect(w.examples[0].translation).toBe('Ceci est un livre');
  expect(w.transliteration).toBe('kitāb');
});

test('findByNormalizedTerm and unique constraint', async () => {
  const repo = await setup();
  await repo.create(nw('كتاب', 'كتاب'));
  expect(await repo.findByNormalizedTerm('ar', 'كتاب')).not.toBeNull();
  expect(await repo.findByNormalizedTerm('en', 'كتاب')).toBeNull();
  await expect(repo.create(nw('كتاب', 'كتاب'))).rejects.toThrow();
});

test('list is newest first and search filters', async () => {
  const repo = await setup();
  await repo.create(nw('كتاب', 'كتاب', 'livre'));
  await repo.create(nw('بيت', 'بيت', 'maison'));
  expect((await repo.list()).map((w) => w.term)).toEqual(['بيت', 'كتاب']);
  expect((await repo.list('mais')).map((w) => w.term)).toEqual(['بيت']);
  expect(await repo.list('100%')).toEqual([]);
});

test('delete removes the word', async () => {
  const repo = await setup();
  const w = await repo.create(nw('كتاب', 'كتاب'));
  await repo.delete(w.id);
  expect(await repo.getById(w.id)).toBeNull();
});

test('settings default and persist', async () => {
  const repo = await setup();
  expect(await repo.getSettings()).toEqual({ targetLanguage: 'ar', translationLanguage: 'fr' });
  await repo.saveSettings({ targetLanguage: 'es', translationLanguage: 'en' });
  expect(await repo.getSettings()).toEqual({ targetLanguage: 'es', translationLanguage: 'en' });
});

describe('review (phase 2)', () => {
  test('new words are due immediately, ordered by due date, limited', async () => {
    const repo = await setup();
    await repo.create(nw('كتاب', 'كتاب'));
    await repo.create(nw('بيت', 'بيت', 'maison'));
    await repo.create(nw('قلم', 'قلم', 'stylo'));
    expect(await repo.countDueBy(5000)).toBe(3);
    const due = await repo.listDue(5000, 2);
    expect(due.map((w) => w.term)).toEqual(['كتاب', 'بيت']);
  });

  test('recordReview updates srs fields and pushes the due date', async () => {
    const repo = await setup();
    const w = await repo.create(nw('كتاب', 'كتاب'));
    const r = await repo.recordReview(w.id, 'good', 2000);
    expect(r.interval).toBe(1);
    expect(r.lastReviewedAt).toBe(2000);
    expect(r.dueAt).toBe(2000 + 86_400_000);
    expect(await repo.countDueBy(5000)).toBe(0);
    expect(await repo.countDueBy(2000 + 86_400_000)).toBe(1);
  });

  test('migration 2 makes pre-existing words due', async () => {
    const db = createTestDb();
    await db.execAsync(`CREATE TABLE words (id INTEGER PRIMARY KEY AUTOINCREMENT, term TEXT, normalized_term TEXT,
      language TEXT, translation_language TEXT, translation TEXT, transliteration TEXT, context TEXT, examples TEXT,
      created_at INTEGER, last_reviewed_at INTEGER, ease REAL DEFAULT 2.5, interval INTEGER DEFAULT 0, due_at INTEGER);
      CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL); PRAGMA user_version = 1;
      INSERT INTO words (term, normalized_term, language, translation_language, translation, context, examples, created_at)
      VALUES ('a','a','ar','fr','b','c','[]',777);`);
    await migrate(db);
    expect((await db.getFirstAsync<{ due_at: number }>('SELECT due_at FROM words'))?.due_at).toBe(777);
  });

  test('reminder settings default and persist', async () => {
    const repo = await setup();
    expect(await repo.getReminderSettings()).toEqual({ enabled: false, hour: 19, minute: 0 });
    await repo.saveReminderSettings({ enabled: true, hour: 8, minute: 30 });
    expect(await repo.getReminderSettings()).toEqual({ enabled: true, hour: 8, minute: 30 });
  });
});
