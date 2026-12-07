import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/core/sm2.dart';
import 'package:omnilang/data/migrations.dart';
import 'package:omnilang/services/reminders.dart';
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

  group('review (phase 2)', () {
    test('new words are due immediately, ordered by due date, limited', () async {
      var t = 1;
      final repo = await openTestRepo(now: () => t++);
      await add(repo, 'كتاب');
      await add(repo, 'بيت', 'maison');
      await add(repo, 'قلم', 'stylo');
      expect(await repo.countDueBy(5000), 3);
      expect((await repo.listDue(5000, 2)).map((w) => w.term), ['كتاب', 'بيت']);
    });

    test('recordReview updates srs fields and pushes the due date', () async {
      final repo = await openTestRepo(now: () => 1);
      final w = await add(repo, 'كتاب');
      final r = await repo.recordReview(w.id, Grade.good, 2000);
      expect(r.interval, 1);
      expect(r.lastReviewedAt, 2000);
      expect(r.dueAt, 2000 + dayMs);
      expect(await repo.countDueBy(5000), 0);
      expect(await repo.countDueBy(2000 + dayMs), 1);
    });

    test('migration 2 makes pre-existing words due', () async {
      final db = await openTestDb();
      await db.execute('DROP TABLE words');
      await db.execute('DROP TABLE settings');
      for (final sql in migrations[0]) {
        await db.execute(sql);
      }
      await db.insert('words', {
        'term': 'a', 'normalized_term': 'a', 'language': 'ar', 'translation_language': 'fr',
        'translation': 'b', 'context': 'c', 'examples': '[]', 'created_at': 777,
      });
      await applyMigrations(db, 1, 2);
      final rows = await db.query('words');
      expect(rows.first['due_at'], 777);
    });

    test('reminder settings default and persist', () async {
      final repo = await openTestRepo();
      final d = await repo.getReminderSettings();
      expect([d.enabled, d.hour, d.minute], [false, 19, 0]);
      await repo.saveReminderSettings(const ReminderSettings(enabled: true, hour: 8, minute: 30));
      final s = await repo.getReminderSettings();
      expect([s.enabled, s.hour, s.minute], [true, 8, 30]);
    });
  });
}
