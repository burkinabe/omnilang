import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/models/word.dart';
import 'package:omnilang/services/dictionary.dart';

import 'helpers.dart';

const settings = Settings();

void main() {
  test('looks up, saves, then serves the same word from cache without network', () async {
    final repo = await openTestRepo();
    var calls = 0;
    Future<LookupEntry> lookup(r) async {
      calls++;
      return entry();
    }

    final first = await searchWord('كتاب', settings, repo, lookup);
    expect(first.fromCache, isFalse);
    final second = await searchWord('كِتَاب', settings, repo, lookup);
    expect(second.fromCache, isTrue);
    expect(second.word.id, first.word.id);
    expect(calls, 1);
  });

  test('nothing is saved when lookup fails', () async {
    final repo = await openTestRepo();
    await expectLater(searchWord('كتاب', settings, repo, (_) async => throw Exception('offline')), throwsException);
    expect(await repo.list(), isEmpty);
  });

  test('canonical form returned by the LLM does not create a duplicate', () async {
    final repo = await openTestRepo();
    await searchWord('كتاب', settings, repo, (_) async => entry('كتاب'));
    final r = await searchWord('كتب', settings, repo, (_) async => entry('كتاب'));
    expect(r.fromCache, isTrue);
    expect(await repo.list(), hasLength(1));
  });

  test('rejects empty input', () async {
    final repo = await openTestRepo();
    await expectLater(searchWord('  ', settings, repo, (_) async => entry()), throwsA(isA<EmptyTermException>()));
  });
}
