import { migrate } from '../src/db/migrations';
import { WordRepository } from '../src/db/wordRepository';
import { searchWord } from '../src/services/dictionary';
import { createTestDb, entry } from './helpers';

const settings = { targetLanguage: 'ar', translationLanguage: 'fr' };
async function setup() {
  const db = createTestDb();
  await migrate(db);
  return new WordRepository(db);
}

test('looks up, saves, then serves the same word from cache without network', async () => {
  const repo = await setup();
  const lookup = jest.fn().mockResolvedValue(entry());
  const first = await searchWord('كتاب', settings, repo, lookup);
  expect(first.fromCache).toBe(false);
  const second = await searchWord('كِتَاب', settings, repo, lookup);
  expect(second.fromCache).toBe(true);
  expect(second.word.id).toBe(first.word.id);
  expect(lookup).toHaveBeenCalledTimes(1);
});

test('nothing is saved when lookup fails', async () => {
  const repo = await setup();
  const lookup = jest.fn().mockRejectedValue(new Error('offline'));
  await expect(searchWord('كتاب', settings, repo, lookup)).rejects.toThrow('offline');
  expect(await repo.list()).toEqual([]);
});

test('canonical form returned by the LLM does not create a duplicate', async () => {
  const repo = await setup();
  await searchWord('كتاب', settings, repo, async () => entry('كتاب'));
  const r = await searchWord('كتب', settings, repo, async () => entry('كتاب'));
  expect(r.fromCache).toBe(true);
  expect(await repo.list()).toHaveLength(1);
});

test('rejects empty input', async () => {
  const repo = await setup();
  await expect(searchWord('  ', settings, repo, jest.fn())).rejects.toThrow();
});
