export type Grade = 'again' | 'hard' | 'good' | 'easy';

export type SrsState = { ease: number; interval: number }; // interval in days (0 = never passed)

export const DAY_MS = 24 * 60 * 60 * 1000;
export const MIN_EASE = 1.3;

const QUALITY: Record<Grade, number> = { again: 1, hard: 3, good: 4, easy: 5 };

/** SM-2 variant with four grades. Pure: returns the new state and the due timestamp. */
export function schedule(state: SrsState, grade: Grade, now: number): SrsState & { dueAt: number } {
  const q = QUALITY[grade];
  let { ease, interval } = state;

  if (grade === 'again') {
    ease = Math.max(MIN_EASE, ease - 0.2);
    interval = 1;
  } else {
    ease = Math.max(MIN_EASE, ease + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02)));
    if (interval === 0) {
      interval = grade === 'easy' ? 3 : 1;
    } else if (interval === 1) {
      interval = grade === 'hard' ? 3 : grade === 'easy' ? 8 : 6;
    } else {
      const factor = grade === 'hard' ? 1.2 : grade === 'easy' ? ease * 1.3 : ease;
      interval = Math.max(interval + 1, Math.round(interval * factor));
    }
  }
  return { ease, interval, dueAt: now + interval * DAY_MS };
}
