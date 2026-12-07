import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/services/reminders.dart';

class FakeNotifier implements Notifier {
  FakeNotifier({this.granted = true});
  final bool granted;
  int cancelled = 0;
  final scheduled = <(DateTime, String)>[];
  @override
  Future<bool> ensurePermission() async => granted;
  @override
  Future<void> cancelAll() async => cancelled++;
  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async => scheduled.add((at, body));
}

void main() {
  final now = DateTime(2026, 12, 6, 10);

  test('nextOccurrences starts today if time is ahead, otherwise tomorrow', () {
    expect(nextOccurrences(now, 19, 0, 2).map((d) => d.day), [6, 7]);
    expect(nextOccurrences(now, 8, 0, 2).map((d) => d.day), [7, 8]);
  });

  test('disabled: cancels and schedules nothing', () async {
    final n = FakeNotifier();
    final r = await syncReminders(const ReminderSettings(), n, (_) async => 5, now);
    expect(n.cancelled, 1);
    expect(n.scheduled, isEmpty);
    expect(r.scheduled, 0);
  });

  test('schedules only for days with due words', () async {
    final n = FakeNotifier();
    final counts = [0, 1, 4];
    var i = 0;
    final r = await syncReminders(const ReminderSettings(enabled: true), n, (_) async => counts[i++], now);
    expect(r.scheduled, 2);
    expect(n.scheduled.map((s) => s.$2), ['1 mot à réviser', '4 mots à réviser']);
  });

  test('permission denied is reported and nothing scheduled', () async {
    final n = FakeNotifier(granted: false);
    final r = await syncReminders(const ReminderSettings(enabled: true), n, (_) async => 3, now);
    expect(r.permissionDenied, isTrue);
    expect(r.scheduled, 0);
    expect(n.scheduled, isEmpty);
  });
}
