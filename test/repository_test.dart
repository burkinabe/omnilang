import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/data/word_repository.dart';
import 'package:omnilang/models/word.dart';

import 'helpers.dart';

Future<Word> add(WordRepository repo, String term, [String translation = 'livre']) => repo.create(
      LookupEntry(
        term: term,
        translation: translation,
        transliteration: 'kitāb',
        context: 'ctx',
        examples: const [Example('هذا كتاب', 'Ceci est un livre')],
      ),
      normalizedTerm: term,
      language: 'ar',
      translationLanguage: 'fr',
    );

void main() {
  test('create + getById round-trips examples and fields', () async {
    final repo = await openTestRepo();
    final w = await add(repo, 'كتاب');
    final got = (await repo.getById(w.id))!;
    expect(got.term, 'كتاب');
    expect(got.examples.first.translation, 'Ceci est un livre');
    expect(got.transliteration, 'kitāb');
  });

  test('findByNormalizedTerm and unique constraint', () async {
    final repo = await openTestRepo();
    await add(repo, 'كتاب');
    expect(await repo.findByNormalizedTerm('ar', 'كتاب'), isNotNull);
    expect(await repo.findByNormalizedTerm('en', 'كتاب'), isNull);
    expect(() => add(repo, 'كتاب'), throwsA(anything));
  });

  test('list is newest first and search filters (wildcards are literal)', () async {
    var t = 1;
    final repo = await openTestRepo(now: () => t++);
    await add(repo, 'كتاب', 'livre');
    await add(repo, 'بيت', 'maison');
    expect((await repo.list()).map((w) => w.term), ['بيت', 'كتاب']);
    expect((await repo.list('mais')).map((w) => w.term), ['بيت']);
    expect(await repo.list('100%'), isEmpty);
  });

  test('delete removes the word', () async {
    final repo = await openTestRepo();
    final w = await add(repo, 'كتاب');
    await repo.delete(w.id);
    expect(await repo.getById(w.id), isNull);
  });

  test('settings default and persist', () async {
    final repo = await openTestRepo();
    expect((await repo.getSettings()).targetLanguage, 'ar');
    await repo.saveSettings(const Settings(targetLanguage: 'es', translationLanguage: 'en'));
    final s = await repo.getSettings();
    expect([s.targetLanguage, s.translationLanguage], ['es', 'en']);
  });
}
