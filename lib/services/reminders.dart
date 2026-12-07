class ReminderSettings {
  const ReminderSettings({this.enabled = false, this.hour = 19, this.minute = 0});
  final bool enabled;
  final int hour;
  final int minute;

  ReminderSettings copyWith({bool? enabled, int? hour, int? minute}) =>
      ReminderSettings(enabled: enabled ?? this.enabled, hour: hour ?? this.hour, minute: minute ?? this.minute);
}

abstract class Notifier {
  Future<bool> ensurePermission();
  Future<void> cancelAll();
  Future<void> schedule(int id, DateTime at, String title, String body);
}

const reminderDays = 3;

/// Next [count] occurrences of hour:minute strictly after [now].
List<DateTime> nextOccurrences(DateTime now, int hour, int minute, int count) {
  var first = DateTime(now.year, now.month, now.day, hour, minute);
  if (!first.isAfter(now)) first = DateTime(now.year, now.month, now.day + 1, hour, minute);
  return [for (var i = 0; i < count; i++) DateTime(first.year, first.month, first.day + i, hour, minute)];
}

class SyncResult {
  const SyncResult(this.scheduled, {this.permissionDenied = false});
  final int scheduled;
  final bool permissionDenied;
}

/// Replaces scheduled reminders: one notification for each of the next days at the chosen
/// time, only when at least one word will be due by then. Call on app open, after a session
/// and when the settings change.
Future<SyncResult> syncReminders(
  ReminderSettings settings,
  Notifier notifier,
  Future<int> Function(int ts) countDueBy, [
  DateTime? now,
]) async {
  await notifier.cancelAll();
  if (!settings.enabled) return const SyncResult(0);
  if (!await notifier.ensurePermission()) return const SyncResult(0, permissionDenied: true);

  var scheduled = 0;
  var id = 0;
  for (final at in nextOccurrences(now ?? DateTime.now(), settings.hour, settings.minute, reminderDays)) {
    final n = await countDueBy(at.millisecondsSinceEpoch);
    if (n > 0) {
      await notifier.schedule(id++, at, 'Omnilang', n == 1 ? '1 mot à réviser' : '$n mots à réviser');
      scheduled++;
    }
  }
  return SyncResult(scheduled);
}
