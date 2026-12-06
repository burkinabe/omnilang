export type ReminderSettings = { enabled: boolean; hour: number; minute: number };

export interface Notifier {
  ensurePermission(): Promise<boolean>;
  cancelAll(): Promise<void>;
  schedule(at: Date, title: string, body: string): Promise<void>;
}

export const REMINDER_DAYS = 3;

/** Next `count` occurrences of hour:minute strictly after `now`. */
export function nextOccurrences(now: Date, hour: number, minute: number, count: number): Date[] {
  const first = new Date(now);
  first.setHours(hour, minute, 0, 0);
  if (first.getTime() <= now.getTime()) first.setDate(first.getDate() + 1);
  return Array.from({ length: count }, (_, i) => {
    const d = new Date(first);
    d.setDate(d.getDate() + i);
    return d;
  });
}

/**
 * Replaces scheduled reminders: one notification for each of the next days at the chosen
 * time, only when at least one word will be due by then. Call on app open, after a session
 * and when the settings change.
 */
export async function syncReminders(
  settings: ReminderSettings,
  notifier: Notifier,
  countDueBy: (ts: number) => Promise<number>,
  now: Date = new Date(),
): Promise<{ scheduled: number; permissionDenied: boolean }> {
  await notifier.cancelAll();
  if (!settings.enabled) return { scheduled: 0, permissionDenied: false };
  if (!(await notifier.ensurePermission())) return { scheduled: 0, permissionDenied: true };

  let scheduled = 0;
  for (const at of nextOccurrences(now, settings.hour, settings.minute, REMINDER_DAYS)) {
    const n = await countDueBy(at.getTime());
    if (n > 0) {
      await notifier.schedule(at, 'Omnilang', n === 1 ? '1 mot à réviser' : `${n} mots à réviser`);
      scheduled++;
    }
  }
  return { scheduled, permissionDenied: false };
}
