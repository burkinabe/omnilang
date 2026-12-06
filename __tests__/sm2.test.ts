import { DAY_MS, MIN_EASE, schedule } from '../src/lib/sm2';

const now = 1_000_000;
const s0 = { ease: 2.5, interval: 0 };

test('first pass: good → 1 day, then 6, then ×ease', () => {
  const a = schedule(s0, 'good', now);
  expect(a.interval).toBe(1);
  expect(a.dueAt).toBe(now + DAY_MS);
  const b = schedule(a, 'good', now);
  expect(b.interval).toBe(6);
  const c = schedule(b, 'good', now);
  expect(c.interval).toBe(15);
});

test('easy goes further than good, hard less far', () => {
  const base = { ease: 2.5, interval: 6 };
  const hard = schedule(base, 'hard', now).interval;
  const good = schedule(base, 'good', now).interval;
  const easy = schedule(base, 'easy', now).interval;
  expect(hard).toBeLessThan(good);
  expect(good).toBeLessThan(easy);
  expect(hard).toBeGreaterThan(6);
});

test('again resets to 1 day and lowers ease, floored at 1.3', () => {
  const r = schedule({ ease: 2.5, interval: 30 }, 'again', now);
  expect(r.interval).toBe(1);
  expect(r.ease).toBeCloseTo(2.3);
  expect(schedule({ ease: MIN_EASE, interval: 5 }, 'again', now).ease).toBe(MIN_EASE);
});

test('ease changes: easy up, good unchanged, hard down, never below floor', () => {
  const base = { ease: 2.5, interval: 6 };
  expect(schedule(base, 'easy', now).ease).toBeCloseTo(2.6);
  expect(schedule(base, 'good', now).ease).toBeCloseTo(2.5);
  expect(schedule(base, 'hard', now).ease).toBeCloseTo(2.36);
  expect(schedule({ ease: 1.3, interval: 6 }, 'hard', now).ease).toBe(MIN_EASE);
});
