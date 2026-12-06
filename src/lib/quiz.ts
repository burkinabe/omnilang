import type { Word } from '../types/word';

export const QUIZ_SIZE = 10;
export const QUIZ_CHOICES = 4;

export type QuizQuestion = { word: Word; choices: string[]; answerIndex: number };

export class QuizError extends Error {}

function shuffle<T>(arr: T[], rng: () => number): T[] {
  const a = arr.slice();
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(rng() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

/** Multiple choice term → translation; choices are distinct (case-insensitive). */
export function generateQuiz(words: Word[], rng: () => number = Math.random, size = QUIZ_SIZE): QuizQuestion[] {
  const seen = new Set<string>();
  const unique = words.filter((w) => {
    const k = w.translation.trim().toLowerCase();
    if (seen.has(k)) return false;
    seen.add(k);
    return true;
  });
  if (unique.length < QUIZ_CHOICES) {
    throw new QuizError(`Il faut au moins ${QUIZ_CHOICES} mots avec des traductions différentes pour lancer un quiz.`);
  }
  return shuffle(unique, rng)
    .slice(0, size)
    .map((word) => {
      const distractors = shuffle(
        unique.filter((w) => w.id !== word.id),
        rng,
      )
        .slice(0, QUIZ_CHOICES - 1)
        .map((w) => w.translation);
      const choices = shuffle([word.translation, ...distractors], rng);
      return { word, choices, answerIndex: choices.indexOf(word.translation) };
    });
}
