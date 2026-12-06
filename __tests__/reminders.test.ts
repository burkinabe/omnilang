import { nextOccurrences, syncReminders, type Notifier } from '../src/services/reminders';

function fakeNotifier(granted = true) {
  const scheduled: { at: Date; body: string }[] = [];
  const n: Notifier & { cancelled: number } = {
    cancelled: 0,
    ensurePermission: async () => granted,
    cancelAll: async () => { n.cancelled++; },
    schedule: async (at, _t, body) => { scheduled.push({ at, body }); },
  };
  return { n, scheduled };
}
const now = new Date(2026, 11, 6, 10, 0, 0);

test('nextOccurrences starts today if time is ahead, otherwise tomorrow', () => {
  expect(nextOccurrences(now, 19, 0, 2).map((d) => d.getDate())).toEqual([6, 7]);
  expect(nextOccurrences(now, 8, 0, 2).map((d) => d.getDate())).toEqual([7, 8]);
});

test('disabled: cancels and schedules nothing', async () => {
  const { n, scheduled } = fakeNotifier();
  const r = await syncReminders({ enabled: false, hour: 19, minute: 0 }, n, async () => 5, now);
  expect(n.cancelled).toBe(1);
  expect(scheduled).toEqual([]);
  expect(r.scheduled).toBe(0);
});

test('schedules only for days with due words', async () => {
  const { n, scheduled } = fakeNotifier();
  const counts = [0, 1, 4];
  let i = 0;
  const r = await syncReminders({ enabled: true, hour: 19, minute: 0 }, n, async () => counts[i++], now);
  expect(r.scheduled).toBe(2);
  expect(scheduled.map((s) => s.body)).toEqual(['1 mot à réviser', '4 mots à réviser']);
});

test('permission denied is reported and nothing scheduled', async () => {
  const { n, scheduled } = fakeNotifier(false);
  const r = await syncReminders({ enabled: true, hour: 19, minute: 0 }, n, async () => 3, now);
  expect(r).toEqual({ scheduled: 0, permissionDenied: true });
  expect(scheduled).toEqual([]);
});
