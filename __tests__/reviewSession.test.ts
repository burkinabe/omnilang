import { answer, createSession, currentCard } from '../src/lib/reviewSession';
import type { Word } from '../src/types/word';

const w = (id: number) => ({ id }) as Word;

test('passing pops the card and counts it', () => {
  let s = createSession([w(1), w(2)]);
  s = answer(s, 'good');
  expect(currentCard(s)?.id).toBe(2);
  expect(s.reviewed).toBe(1);
});

test('again requeues the card at the end without counting', () => {
  let s = createSession([w(1), w(2)]);
  s = answer(s, 'again');
  expect(s.queue.map((x) => x.id)).toEqual([2, 1]);
  expect(s.reviewed).toBe(0);
  s = answer(answer(s, 'easy'), 'hard');
  expect(currentCard(s)).toBeNull();
  expect(s.reviewed).toBe(2);
});
