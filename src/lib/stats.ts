import type { Grade } from './sm2';

export const MASTERED_INTERVAL_DAYS = 21;

export type ReviewEntry = { reviewedAt: number; grade: Grade };

export type Stats = {
  totalWords: number;
  mastered: number;
  /** Oldest first, last item is today. */
  last7Days: { day: string; count: number }[];
  /** Share of reviews graded other than "again" (0..1), null when no review yet. */
  successRate: number | null;
  /** Consecutive days with a review; still valid if the last review was yesterday. */
  streak: number;
  totalReviews: number;
};

/** Local calendar day key, e.g. 2026-12-06. */
export function dayKey(ts: number | Date): string {
  const d = new Date(ts);
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${m}-${day}`;
}

function shiftDays(d: Date, delta: number): Date {
  const x = new Date(d.getFullYear(), d.getMonth(), d.getDate() + delta);
  return x;
}

export function computeStats(intervals: number[], reviews: ReviewEntry[], now: Date): Stats {
  const perDay = new Map<string, number>();
  for (const r of reviews) perDay.set(dayKey(r.reviewedAt), (perDay.get(dayKey(r.reviewedAt)) ?? 0) + 1);

  const last7Days = Array.from({ length: 7 }, (_, i) => {
    const day = dayKey(shiftDays(now, i - 6));
    return { day, count: perDay.get(day) ?? 0 };
  });

  let cursor = perDay.has(dayKey(now)) ? now : shiftDays(now, -1);
  let streak = 0;
  while (perDay.has(dayKey(cursor))) {
    streak++;
    cursor = shiftDays(cursor, -1);
  }

  const passed = reviews.filter((r) => r.grade !== 'again').length;
  return {
    totalWords: intervals.length,
    mastered: intervals.filter((i) => i >= MASTERED_INTERVAL_DAYS).length,
    last7Days,
    successRate: reviews.length ? passed / reviews.length : null,
    streak,
    totalReviews: reviews.length,
  };
}
