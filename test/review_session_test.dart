import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/core/review_session.dart';
import 'package:omnilang/core/sm2.dart';
import 'package:omnilang/models/word.dart';

Word w(int id) => Word(
      id: id,
      term: 't$id',
      normalizedTerm: 't$id',
      language: 'ar',
      translationLanguage: 'fr',
      translation: 'x',
      transliteration: null,
      context: 'c',
      examples: const [],
      createdAt: 0,
    );

void main() {
  test('passing pops the card and counts it', () {
    final s = ReviewSession([w(1), w(2)])..answer(Grade.good);
    expect(s.current?.id, 2);
    expect(s.reviewed, 1);
  });

  test('again requeues the card at the end without counting', () {
    final s = ReviewSession([w(1), w(2)])..answer(Grade.again);
    expect(s.current?.id, 2);
    expect(s.remaining, 2);
    expect(s.reviewed, 0);
    s
      ..answer(Grade.easy)
      ..answer(Grade.hard);
    expect(s.current, isNull);
    expect(s.reviewed, 2);
  });
}
