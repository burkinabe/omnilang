import 'package:flutter_test/flutter_test.dart';
import 'package:omnilang/core/sm2.dart';

void main() {
  const now = 1000000;
  const s0 = SrsState(2.5, 0);

  test('first pass: good → 1 day, then 6, then ×ease', () {
    final a = schedule(s0, Grade.good, now);
    expect(a.interval, 1);
    expect(a.dueAt, now + dayMs);
    final b = schedule(a, Grade.good, now);
    expect(b.interval, 6);
    expect(schedule(b, Grade.good, now).interval, 15);
  });

  test('easy goes further than good, hard less far', () {
    const base = SrsState(2.5, 6);
    final hard = schedule(base, Grade.hard, now).interval;
    final good = schedule(base, Grade.good, now).interval;
    final easy = schedule(base, Grade.easy, now).interval;
    expect(hard, lessThan(good));
    expect(good, lessThan(easy));
    expect(hard, greaterThan(6));
  });

  test('again resets to 1 day and lowers ease, floored at 1.3', () {
    final r = schedule(const SrsState(2.5, 30), Grade.again, now);
    expect(r.interval, 1);
    expect(r.ease, closeTo(2.3, 1e-9));
    expect(schedule(const SrsState(minEase, 5), Grade.again, now).ease, minEase);
  });

  test('ease changes: easy up, good unchanged, hard down, never below floor', () {
    const base = SrsState(2.5, 6);
    expect(schedule(base, Grade.easy, now).ease, closeTo(2.6, 1e-9));
    expect(schedule(base, Grade.good, now).ease, closeTo(2.5, 1e-9));
    expect(schedule(base, Grade.hard, now).ease, closeTo(2.36, 1e-9));
    expect(schedule(const SrsState(1.3, 6), Grade.hard, now).ease, minEase);
  });
}
