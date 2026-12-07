import 'dart:math';

import '../models/word.dart';

const quizSize = 10;
const quizChoices = 4;

class QuizQuestion {
  const QuizQuestion(this.word, this.choices, this.answerIndex);
  final Word word;
  final List<String> choices;
  final int answerIndex;
}

class QuizException implements Exception {
  QuizException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Multiple choice term → translation; choices are distinct (case-insensitive).
List<QuizQuestion> generateQuiz(List<Word> words, {Random? random, int size = quizSize}) {
  final rng = random ?? Random();
  final seen = <String>{};
  final unique = [for (final w in words) if (seen.add(w.translation.trim().toLowerCase())) w];
  if (unique.length < quizChoices) {
    throw QuizException('Il faut au moins $quizChoices mots avec des traductions différentes pour lancer un quiz.');
  }
  final picked = (List.of(unique)..shuffle(rng)).take(size);
  return [
    for (final word in picked) _question(word, unique, rng),
  ];
}

QuizQuestion _question(Word word, List<Word> pool, Random rng) {
  final distractors = (pool.where((w) => w.id != word.id).toList()..shuffle(rng))
      .take(quizChoices - 1)
      .map((w) => w.translation);
  final choices = [word.translation, ...distractors]..shuffle(rng);
  return QuizQuestion(word, choices, choices.indexOf(word.translation));
}
