import type { Word } from '../types/word';

/**
 * Deterministic pick for the local day. Words added today are not candidates (so adding
 * a word mid-day doesn't change the pick), unless every word is from today.
 */
export function wordOfTheDay(words: Word[], now: Date): Word | null {
  if (words.length === 0) return null;
  const startOfDay = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  const older = words.filter((w) => w.createdAt < startOfDay);
  const pool = (older.length ? older : words).slice().sort((a, b) => a.id - b.id);
  const key = now.getFullYear() * 10000 + (now.getMonth() + 1) * 100 + now.getDate();
  // Small integer hash so consecutive days don't walk the list in order.
  const h = Math.imul(key ^ (key >>> 15), 2246822519) >>> 0;
  return pool[h % pool.length];
}
