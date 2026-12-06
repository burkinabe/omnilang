import { migrate } from '../src/db/migrations';
import { WordRepository } from '../src/db/wordRepository';
import { computeStats, dayKey } from '../src/lib/stats';
import { createTestDb, entry } from './helpers';

const now = new Date(2026, 11, 6, 15, 0, 0); // local Dec 6
const at = (daysAgo: number, hour = 9) => new Date(2026, 11, 6 - daysAgo, hour).getTime();

test('streak counts consecutive days including today', () => {
  const r = [0, 1, 2].map((d) => ({ reviewedAt: at(d), grade: 'good' as const }));
  expect(computeStats([], r, now).streak).toBe(3);
});

test('streak still valid when last review was yesterday, broken by a gap', () => {
  const y = [1, 2].map((d) => ({ reviewedAt: at(d), grade: 'good' as const }));
  expect(computeStats([], y, now).streak).toBe(2);
  const gap = [{ reviewedAt: at(2), grade: 'good' as const }];
  expect(computeStats([], gap, now).streak).toBe(0);
  expect(computeStats([], [], now).streak).toBe(0);
});

test('last 7 days buckets in local days, today last', () => {
  const r = [
    { reviewedAt: at(0, 0), grade: 'good' as const },
    { reviewedAt: at(0, 23), grade: 'again' as const },
    { reviewedAt: at(6), grade: 'easy' as const },
    { reviewedAt: at(7), grade: 'easy' as const }, // outside window
  ];
  const s = computeStats([], r, now);
  expect(s.last7Days).toHaveLength(7);
  expect(s.last7Days[6]).toEqual({ day: dayKey(now), count: 2 });
  expect(s.last7Days[0].count).toBe(1);
});

test('success rate and mastered words', () => {
  const r = [
    { reviewedAt: at(0), grade: 'good' as const },
    { reviewedAt: at(0), grade: 'again' as const },
    { reviewedAt: at(0), grade: 'easy' as const },
    { reviewedAt: at(0), grade: 'hard' as const },
  ];
  const s = computeStats([0, 5, 21, 40], r, now);
  expect(s.successRate).toBe(0.75);
  expect(s.mastered).toBe(2);
  expect(s.totalWords).toBe(4);
  expect(computeStats([], [], now).successRate).toBeNull();
});

test('repository logs reviews and getStats reflects them; deleting a word removes its log', async () => {
  const db = createTestDb();
  await migrate(db);
  const repo = new WordRepository(db, () => now.getTime());
  const w = await repo.create({ ...entry(), normalizedTerm: 'x', language: 'ar', translationLanguage: 'fr' });
  await repo.recordReview(w.id, 'good');
  await repo.recordReview(w.id, 'again');
  const s = await repo.getStats(now);
  expect(s.totalReviews).toBe(2);
  expect(s.streak).toBe(1);
  expect(s.successRate).toBe(0.5);
  await repo.delete(w.id);
  expect((await repo.getStats(now)).totalReviews).toBe(0);
});
