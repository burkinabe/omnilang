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

describe('shadowing takes (phase 4)', () => {
  test('takes are separate from word notes and from other sentences', async () => {
    const { repo, word, files } = await setup();
    await saveRecording(repo, files, word.id, 'tmp://n', 100, 1);
    const t0 = await saveRecording(repo, files, word.id, 'tmp://a', 100, 2, 0);
    const t1 = await saveRecording(repo, files, word.id, 'tmp://b', 100, 3, 1);
    expect((await repo.listVoiceNotes(word.id)).map((n) => n.exampleIndex)).toEqual([null]);
    expect((await repo.listShadowTakes(word.id, 0)).map((n) => n.id)).toEqual([t0.id]);
    expect((await repo.listShadowTakes(word.id, 1)).map((n) => n.id)).toEqual([t1.id]);
  });

  test('deleting a word removes shadowing take files too', async () => {
    const { db, repo, word, files } = await setup();
    await saveRecording(repo, files, word.id, 'tmp://n', 100, 1);
    await saveRecording(repo, files, word.id, 'tmp://a', 100, 2, 0);
    await removeWordWithNotes(repo, files, word);
    expect(files.store.size).toBe(0);
    expect(await db.getAllAsync('SELECT * FROM voice_notes')).toEqual([]);
  });

  test('listShadowSentences lists examples with take counts and filters', async () => {
    const { repo, word, files } = await setup();
    await repo.create({
      ...entry('بيت'), normalizedTerm: 'بيت', language: 'ar', translationLanguage: 'fr',
      examples: [{ text: 'بيتي كبير', translation: 'Ma maison est grande' }, { text: 'في البيت', translation: 'À la maison' }],
    });
    await repo.create({ ...entry('hola'), normalizedTerm: 'hola', language: 'es', translationLanguage: 'fr' });
    await saveRecording(repo, files, word.id, 'tmp://a', 100, 1, 0);
    await saveRecording(repo, files, word.id, 'tmp://b', 100, 2, 0);
    const all = await repo.listShadowSentences('ar');
    expect(all).toHaveLength(3); // 2 for بيت (newest word first) + 1 for كتاب; no Spanish
    expect(all.map((s) => s.term)).toEqual(['بيت', 'بيت', 'كتاب']);
    expect(all[2].takes).toBe(2);
    expect(all[0].takes).toBe(0);
    expect(await repo.listShadowSentences('ar', 'maison')).toHaveLength(2);
    expect(await repo.listShadowSentences('ar', 'zzz')).toEqual([]);
  });

  test('migration 4 keeps existing notes as word notes', async () => {
    const db = createTestDb();
    await db.execAsync(`PRAGMA foreign_keys = ON;`);
    await migrate(db);
    const repo = new WordRepository(db);
    const w = await repo.create({ ...entry(), normalizedTerm: 'x', language: 'ar', translationLanguage: 'fr' });
    await repo.addVoiceNote({ wordId: w.id, file: 'f.m4a', durationMs: 5 });
    expect(await repo.listVoiceNotes(w.id)).toHaveLength(1);
  });
});
