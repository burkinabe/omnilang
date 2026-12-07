import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/data/word_repository.dart';
import 'package:omnilang/models/word.dart';
import 'package:omnilang/services/voice_notes.dart';

import 'helpers.dart';

Future<(WordRepository, Word, FakeFiles)> setup() async {
  var t = 1;
  final repo = await openTestRepo(now: () => t++);
  final word = await repo.create(entry(), normalizedTerm: 'كتاب', language: 'ar', translationLanguage: 'fr');
  return (repo, word, FakeFiles());
}

void main() {
  test('saveRecording stores the file and a row; list is newest first', () async {
    final (repo, word, files) = await setup();
    final a = await saveRecording(repo, files, word.id, 'tmp://a', 1200, now: 100);
    final b = await saveRecording(repo, files, word.id, 'tmp://b', 800, now: 200);
    expect(files.store, {a.file, b.file});
    expect((await repo.listVoiceNotes(word.id)).map((n) => n.id), [b.id, a.id]);
    expect(a.durationMs, 1200);
  });

  test('saveRecording removes the file if the row cannot be saved', () async {
    final (repo, _, files) = await setup();
    await expectLater(saveRecording(repo, files, 9999, 'tmp://a', 1, now: 1), throwsA(anything)); // FK violation
    expect(files.store, isEmpty);
  });

  test('removeNote deletes row and file', () async {
    final (repo, word, files) = await setup();
    final n = await saveRecording(repo, files, word.id, 'tmp://a', 500, now: 1);
    await removeNote(repo, files, n);
    expect(await repo.getVoiceNote(n.id), isNull);
    expect(files.store, isEmpty);
  });

  test('removeWordWithNotes deletes the word, its rows and all files', () async {
    final (repo, word, files) = await setup();
    await saveRecording(repo, files, word.id, 'tmp://a', 500, now: 1);
    await saveRecording(repo, files, word.id, 'tmp://b', 500, now: 2);
    await removeWordWithNotes(repo, files, word);
    expect(await repo.getById(word.id), isNull);
    expect(files.store, isEmpty);
    expect(await repo.db.query('voice_notes'), isEmpty);
  });

  test('cascade removes notes even if the word is deleted straight from the table', () async {
    final (repo, word, files) = await setup();
    await saveRecording(repo, files, word.id, 'tmp://a', 500, now: 1);
    await repo.db.delete('words', where: 'id = ?', whereArgs: [word.id]);
    expect(await repo.db.query('voice_notes'), isEmpty);
  });

  group('shadowing takes (phase 4)', () {
    test('takes are separate from word notes and from other sentences', () async {
      final (repo, word, files) = await setup();
      await saveRecording(repo, files, word.id, 'tmp://n', 100, now: 1);
      final t0 = await saveRecording(repo, files, word.id, 'tmp://a', 100, now: 2, exampleIndex: 0);
      final t1 = await saveRecording(repo, files, word.id, 'tmp://b', 100, now: 3, exampleIndex: 1);
      expect((await repo.listVoiceNotes(word.id)).map((n) => n.exampleIndex), [null]);
      expect((await repo.listShadowTakes(word.id, 0)).map((n) => n.id), [t0.id]);
      expect((await repo.listShadowTakes(word.id, 1)).map((n) => n.id), [t1.id]);
    });

    test('deleting a word removes shadowing take files too', () async {
      final (repo, word, files) = await setup();
      await saveRecording(repo, files, word.id, 'tmp://n', 100, now: 1);
      await saveRecording(repo, files, word.id, 'tmp://a', 100, now: 2, exampleIndex: 0);
      await removeWordWithNotes(repo, files, word);
      expect(files.store, isEmpty);
      expect(await repo.db.query('voice_notes'), isEmpty);
    });

    test('listShadowSentences lists examples with take counts and filters', () async {
      final (repo, word, files) = await setup();
      await repo.create(
        const LookupEntry(
          term: 'بيت',
          translation: 'maison',
          transliteration: null,
          context: 'c',
          examples: [Example('بيتي كبير', 'Ma maison est grande'), Example('في البيت', 'À la maison')],
        ),
        normalizedTerm: 'بيت',
        language: 'ar',
        translationLanguage: 'fr',
      );
      await repo.create(entry('hola'), normalizedTerm: 'hola', language: 'es', translationLanguage: 'fr');
      await saveRecording(repo, files, word.id, 'tmp://a', 100, now: 1, exampleIndex: 0);
      await saveRecording(repo, files, word.id, 'tmp://b', 100, now: 2, exampleIndex: 0);
      final all = await repo.listShadowSentences('ar');
      expect(all.map((s) => s.term), ['بيت', 'بيت', 'كتاب']); // newest word first; no Spanish
      expect(all[2].takes, 2);
      expect(all[0].takes, 0);
      expect(await repo.listShadowSentences('ar', 'maison'), hasLength(2));
      expect(await repo.listShadowSentences('ar', 'zzz'), isEmpty);
    });
  });
}
