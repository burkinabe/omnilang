import { migrate } from '../src/db/migrations';
import { WordRepository } from '../src/db/wordRepository';
import { BackupError, buildBackup, importBackup, parseBackup } from '../src/services/backup';
import { createTestDb, entry } from './helpers';

async function setup() {
  const db = createTestDb();
  await migrate(db);
  return { db, repo: new WordRepository(db, () => 5000) };
}
const nw = (term: string) => ({ ...entry(term), normalizedTerm: term, language: 'ar', translationLanguage: 'fr' });

test('round trip into an empty database keeps words, SRS state and review history', async () => {
  const a = await setup();
  const w = await a.repo.create(nw('كتاب'));
  await a.repo.recordReview(w.id, 'good', 9000);
  await a.repo.recordReview(w.id, 'easy', 9500);
  const text = JSON.stringify(await buildBackup(a.repo, 1));

  const b = await setup();
  expect(await importBackup(b.repo, text)).toEqual({ added: 1, skipped: 0 });
  const [imported] = await b.repo.list();
  const [orig] = await a.repo.list();
  expect(imported).toMatchObject({ term: orig.term, interval: orig.interval, ease: orig.ease, dueAt: orig.dueAt, examples: orig.examples });
  expect((await b.repo.getStats(new Date(9500))).totalReviews).toBe(2);
});

test('import merges without duplicates and never overwrites local words', async () => {
  const a = await setup();
  const w = await a.repo.create(nw('كتاب'));
  await a.repo.recordReview(w.id, 'easy', 9000);
  await a.repo.create(nw('بيت'));
  const text = JSON.stringify(await buildBackup(a.repo));

  const b = await setup();
  const local = await b.repo.create({ ...nw('كتاب'), translation: 'LOCAL' });
  expect(await importBackup(b.repo, text)).toEqual({ added: 1, skipped: 1 });
  expect((await b.repo.getById(local.id))?.translation).toBe('LOCAL');
  expect(await b.repo.list()).toHaveLength(2);
});

test('settings are not overwritten by an import', async () => {
  const a = await setup();
  await a.repo.saveSettings({ targetLanguage: 'es', translationLanguage: 'en' });
  const text = JSON.stringify(await buildBackup(a.repo));
  const b = await setup();
  await importBackup(b.repo, text);
  expect(await b.repo.getSettings()).toEqual({ targetLanguage: 'ar', translationLanguage: 'fr' });
});

test.each([
  ['not json', 'nope'],
  ['wrong app', JSON.stringify({ app: 'other', version: 1, words: [] })],
  ['unknown version', JSON.stringify({ app: 'omnilang', version: 99, words: [] })],
  ['invalid word', JSON.stringify({ app: 'omnilang', version: 1, words: [{ term: 'x' }] })],
])('rejects %s and leaves the database untouched', async (_n, text) => {
  const { repo } = await setup();
  await expect(importBackup(repo, text)).rejects.toThrow(BackupError);
  expect(await repo.list()).toEqual([]);
});

test('a failure mid-import rolls everything back', async () => {
  const { repo } = await setup();
  const good = { ...parseBackup(JSON.stringify({ app: 'omnilang', version: 1, words: [{
    ...entry('a'), language: 'ar', translationLanguage: 'fr', createdAt: 1, ease: 2.5, interval: 0, dueAt: 1, examples: entry().examples,
  }] })).words[0], normalizedTerm: 'a' };
  const broken = { ...good, term: 'b', normalizedTerm: 'b', examples: { toJSON() { throw new Error('boom'); } } as never };
  await expect(repo.importWords([good, broken])).rejects.toThrow('boom');
  expect(await repo.list()).toEqual([]);
});
