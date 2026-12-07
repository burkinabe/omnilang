import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/core/normalize.dart';
import 'package:omnilang/core/sm2.dart';
import 'package:omnilang/models/word.dart';
import 'package:omnilang/services/backup.dart';

import 'helpers.dart';

Future<void> add(dynamic repo, String term, {String lang = 'ar'}) =>
    repo.create(entry(term), normalizedTerm: normalizeTerm(term), language: lang, translationLanguage: 'fr');

void main() {
  test('round trip keeps words, SRS state and review history', () async {
    final a = await openTestRepo(now: () => 1000);
    await add(a, 'كتاب');
    final w = (await a.list()).first;
    await a.recordReview(w.id, Grade.good, 2000);
    final text = await buildBackup(a);

    final b = await openOtherTestRepo();
    final r = await importBackup(b, text);
    expect(r.added, 1);
    final imported = (await b.list()).first;
    expect(imported.term, 'كتاب');
    expect(imported.interval, (await a.getById(w.id))!.interval);
    expect((await b.getStats()).totalReviews, 1);
  });

  test('merge skips existing words and keeps local data', () async {
    final a = await openTestRepo();
    await add(a, 'كتاب');
    await add(a, 'بيت');
    final text = await buildBackup(a);

    final b = await openOtherTestRepo();
    await add(b, 'كتاب');
    final r = await importBackup(b, text);
    expect((r.added, r.skipped), (1, 1));
    expect((await b.list()).length, 2);
    // Importing again adds nothing.
    expect((await importBackup(b, text)).added, 0);
  });

  test('same term in another language is a different word', () async {
    final a = await openTestRepo();
    await add(a, 'kitab', lang: 'sw');
    final text = await buildBackup(a);
    final b = await openOtherTestRepo();
    await add(b, 'kitab', lang: 'ar');
    expect((await importBackup(b, text)).added, 1);
  });

  test('settings and reminders are not overwritten by import', () async {
    final a = await openTestRepo();
    await add(a, 'كتاب');
    final text = await buildBackup(a);
    final b = await openOtherTestRepo();
    await b.saveSettings(const Settings(targetLanguage: 'es', translationLanguage: 'en'));
    await importBackup(b, text);
    expect((await b.getSettings()).targetLanguage, 'es');
  });

  test('invalid files are rejected without touching the database', () async {
    final b = await openOtherTestRepo();
    for (final bad in ['pas du json', '{}', jsonEncode({'app': 'omnilang', 'version': 99, 'words': []})]) {
      expect(() => importBackup(b, bad), throwsA(isA<BackupException>()));
    }
    expect(await b.list(), isEmpty);
  });

  test('one bad word aborts the whole import', () async {
    final a = await openTestRepo();
    await add(a, 'كتاب');
    final data = jsonDecode(await buildBackup(a)) as Map<String, dynamic>;
    final good = (data['words'] as List).first as Map<String, dynamic>;
    data['words'] = [good, {...good, 'term': 'autre', 'translation': ''}];
    final b = await openOtherTestRepo();
    expect(() => importBackup(b, jsonEncode(data)), throwsA(isA<BackupException>()));
    expect(await b.list(), isEmpty);
  });

  test('repository stats count reviews logged by recordReview', () async {
    final a = await openTestRepo(now: () => DateTime(2026, 12, 7, 10).millisecondsSinceEpoch);
    await add(a, 'كتاب');
    final w = (await a.list()).first;
    await a.recordReview(w.id, Grade.good);
    final s = await a.getStats();
    expect((s.totalWords, s.totalReviews, s.streak), (1, 1, 1));
  });
}
