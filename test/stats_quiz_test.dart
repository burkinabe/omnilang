import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/core/quiz.dart';
import 'package:omnilang/core/sm2.dart';
import 'package:omnilang/core/stats.dart';
import 'package:omnilang/core/word_of_the_day.dart';
import 'package:omnilang/models/word.dart';

Word w(int id, String translation, {int createdAt = 0}) => Word(
      id: id,
      term: 't$id',
      normalizedTerm: 't$id',
      language: 'ar',
      translationLanguage: 'fr',
      translation: translation,
      transliteration: null,
      context: 'c',
      examples: const [],
      createdAt: createdAt,
    );

int at(DateTime d) => d.millisecondsSinceEpoch;

void main() {
  group('stats', () {
    final now = DateTime(2026, 12, 7, 12);
    test('empty', () {
      final s = computeStats([], [], now);
      expect(s.streak, 0);
      expect(s.successRate, isNull);
      expect(s.last7Days.length, 7);
      expect(s.last7Days.last.day, '2026-12-07');
    });
    test('streak counts consecutive days, valid if last review was yesterday', () {
      final r = [
        ReviewEntry(at(DateTime(2026, 12, 6, 9)), Grade.good),
        ReviewEntry(at(DateTime(2026, 12, 5, 9)), Grade.good),
        ReviewEntry(at(DateTime(2026, 12, 3, 9)), Grade.good),
      ];
      expect(computeStats([], r, now).streak, 2);
      r.add(ReviewEntry(at(DateTime(2026, 12, 7, 8)), Grade.again));
      expect(computeStats([], r, now).streak, 3);
    });
    test('streak broken after a missed day', () {
      final r = [ReviewEntry(at(DateTime(2026, 12, 5, 9)), Grade.good)];
      expect(computeStats([], r, now).streak, 0);
    });
    test('success rate, mastered and per-day counts', () {
      final r = [
        ReviewEntry(at(DateTime(2026, 12, 7, 9)), Grade.again),
        ReviewEntry(at(DateTime(2026, 12, 7, 10)), Grade.good),
        ReviewEntry(at(DateTime(2026, 12, 7, 11)), Grade.easy),
        ReviewEntry(at(DateTime(2026, 12, 7, 11)), Grade.hard),
      ];
      final s = computeStats([0, 21, 40], r, now);
      expect(s.successRate, 0.75);
      expect(s.mastered, 2);
      expect(s.totalWords, 3);
      expect(s.last7Days.last.count, 4);
    });
  });

  group('word of the day', () {
    final day = DateTime(2026, 12, 7, 15);
    test('null when empty', () => expect(wordOfTheDay([], day), isNull));
    test('stable within a day and independent of order', () {
      final words = [for (var i = 1; i <= 8; i++) w(i, 'x$i')];
      final a = wordOfTheDay(words, day);
      expect(wordOfTheDay(words.reversed.toList(), DateTime(2026, 12, 7, 1))!.id, a!.id);
    });
    test('ignores words added today unless all are from today', () {
      final startOfDay = at(DateTime(2026, 12, 7));
      final words = [w(1, 'a'), w(2, 'b', createdAt: startOfDay + 1000)];
      expect(wordOfTheDay(words, day)!.id, 1);
      expect(wordOfTheDay([words[1]], day)!.id, 2);
    });
    test('varies across days', () {
      final words = [for (var i = 1; i <= 30; i++) w(i, 'x$i')];
      final ids = {for (var d = 1; d <= 20; d++) wordOfTheDay(words, DateTime(2026, 12, d))!.id};
      expect(ids.length, greaterThan(3));
    });
  });

  group('quiz', () {
    test('needs 4 distinct translations', () {
      expect(() => generateQuiz([w(1, 'a'), w(2, 'b'), w(3, 'b'), w(4, 'A')]), throwsA(isA<QuizException>()));
    });
    test('questions have the right answer among 4 distinct choices', () {
      final words = [for (var i = 1; i <= 15; i++) w(i, 'tr$i')];
      final qs = generateQuiz(words, random: Random(1));
      expect(qs.length, quizSize);
      for (final q in qs) {
        expect(q.choices.length, 4);
        expect(q.choices.toSet().length, 4);
        expect(q.choices[q.answerIndex], q.word.translation);
      }
      expect({for (final q in qs) q.word.id}.length, quizSize);
    });
    test('small dictionary gives fewer questions', () {
      final qs = generateQuiz([for (var i = 1; i <= 5; i++) w(i, 'tr$i')]);
      expect(qs.length, 5);
    });
  });
}
