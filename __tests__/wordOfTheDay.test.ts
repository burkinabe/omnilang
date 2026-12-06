import { wordOfTheDay } from '../src/lib/wordOfTheDay';
import type { Word } from '../src/types/word';

const day = (d: number, h = 12) => new Date(2026, 11, d, h);
const mk = (id: number, createdAt: number) => ({ id, createdAt }) as Word;
const old = Array.from({ length: 30 }, (_, i) => mk(i + 1, new Date(2026, 10, 1).getTime()));

test('null for an empty dictionary', () => {
  expect(wordOfTheDay([], day(6))).toBeNull();
});

test('stable within a day, even if a word is added today', () => {
  const a = wordOfTheDay(old, day(6, 8));
  const b = wordOfTheDay([...old, mk(99, day(6, 10).getTime())], day(6, 20));
  expect(a?.id).toBe(b?.id);
});

test('varies across days', () => {
  const ids = new Set(Array.from({ length: 10 }, (_, i) => wordOfTheDay(old, day(i + 1))?.id));
  expect(ids.size).toBeGreaterThan(3);
});

test('falls back to today\'s words when nothing is older', () => {
  const only = [mk(1, day(6, 9).getTime())];
  expect(wordOfTheDay(only, day(6, 18))?.id).toBe(1);
});
