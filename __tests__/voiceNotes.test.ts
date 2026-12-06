import { migrate } from '../src/db/migrations';
import { WordRepository } from '../src/db/wordRepository';
import { removeNote, removeWordWithNotes, saveRecording } from '../src/services/voiceNotes';
import { createTestDb, entry, fakeFiles } from './helpers';

async function setup() {
  const db = createTestDb();
  await migrate(db);
  let t = 1;
  const repo = new WordRepository(db, () => t++);
  const word = await repo.create({
    ...entry(), normalizedTerm: 'كتاب', language: 'ar', translationLanguage: 'fr',
  });
  return { db, repo, word, files: fakeFiles() };
}

test('saveRecording stores the file and a row; list is newest first', async () => {
  const { repo, word, files } = await setup();
  const a = await saveRecording(repo, files, word.id, 'tmp://a', 1200, 100);
  const b = await saveRecording(repo, files, word.id, 'tmp://b', 800, 200);
  expect(files.store).toEqual(new Set([a.file, b.file]));
  expect((await repo.listVoiceNotes(word.id)).map((n) => n.id)).toEqual([b.id, a.id]);
  expect(a.durationMs).toBe(1200);
});

test('saveRecording removes the file if the row cannot be saved', async () => {
  const { repo, files } = await setup();
  await expect(saveRecording(repo, files, 9999, 'tmp://a', 1, 1)).rejects.toThrow(); // FK violation
  expect(files.store.size).toBe(0);
});

test('removeNote deletes row and file', async () => {
  const { repo, word, files } = await setup();
  const n = await saveRecording(repo, files, word.id, 'tmp://a', 500, 1);
  await removeNote(repo, files, n);
  expect(await repo.getVoiceNote(n.id)).toBeNull();
  expect(files.store.size).toBe(0);
});

test('removeWordWithNotes deletes the word, its rows and all files', async () => {
  const { db, repo, word, files } = await setup();
  await saveRecording(repo, files, word.id, 'tmp://a', 500, 1);
  await saveRecording(repo, files, word.id, 'tmp://b', 500, 2);
  await removeWordWithNotes(repo, files, word);
  expect(await repo.getById(word.id)).toBeNull();
  expect(files.store.size).toBe(0);
  expect(await db.getAllAsync('SELECT * FROM voice_notes')).toEqual([]);
});

test('cascade removes notes even if deleted straight from the table', async () => {
  const { db, repo, word, files } = await setup();
  await saveRecording(repo, files, word.id, 'tmp://a', 500, 1);
  await db.runAsync('DELETE FROM words WHERE id = ?', [word.id]);
  expect(await db.getAllAsync('SELECT * FROM voice_notes')).toEqual([]);
});

test('migration 3 keeps existing data', async () => {
  const db = createTestDb();
  await migrate(db);
  const repo = new WordRepository(db);
  await repo.create({ ...entry(), normalizedTerm: 'x', language: 'ar', translationLanguage: 'fr' });
  await migrate(db);
  expect(await repo.list()).toHaveLength(1);
});
