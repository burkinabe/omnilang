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
