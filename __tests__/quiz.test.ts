import { generateQuiz, QuizError } from '../src/lib/quiz';
import type { Word } from '../src/types/word';

const w = (id: number, translation: string) => ({ id, term: `t${id}`, translation }) as Word;
const words = Array.from({ length: 15 }, (_, i) => w(i + 1, `tr${i + 1}`));

function seeded(seed = 7) {
  let s = seed;
  return () => ((s = (s * 16807) % 2147483647) / 2147483647);
}

test('10 questions, 4 distinct choices containing the answer', () => {
  const q = generateQuiz(words, seeded());
  expect(q).toHaveLength(10);
  for (const x of q) {
    expect(x.choices).toHaveLength(4);
    expect(new Set(x.choices).size).toBe(4);
    expect(x.choices[x.answerIndex]).toBe(x.word.translation);
  }
  expect(new Set(q.map((x) => x.word.id)).size).toBe(10);
});

test('fewer words than the quiz size → one question per word', () => {
  expect(generateQuiz(words.slice(0, 5), seeded())).toHaveLength(5);
});

test('refuses with fewer than 4 words or duplicated translations', () => {
  expect(() => generateQuiz(words.slice(0, 3))).toThrow(QuizError);
  const dup = [w(1, 'a'), w(2, 'A'), w(3, 'b'), w(4, 'c')];
  expect(() => generateQuiz(dup)).toThrow(QuizError);
});
