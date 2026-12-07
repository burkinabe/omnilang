enum Grade { again, hard, good, easy }

const dayMs = 24 * 60 * 60 * 1000;
const minEase = 1.3;

class SrsState {
  const SrsState(this.ease, this.interval); // interval in days (0 = never passed)
  final double ease;
  final int interval;
}

class Schedule extends SrsState {
  const Schedule(super.ease, super.interval, this.dueAt);
  final int dueAt;
}

int _quality(Grade g) => switch (g) { Grade.again => 1, Grade.hard => 3, Grade.good => 4, Grade.easy => 5 };

/// SM-2 variant with four grades. Pure: returns the new state and the due timestamp (ms).
Schedule schedule(SrsState s, Grade grade, int now) {
  final q = _quality(grade);
  var ease = s.ease;
  var interval = s.interval;

  if (grade == Grade.again) {
    ease = (ease - 0.2).clamp(minEase, double.infinity);
    interval = 1;
  } else {
    ease = (ease + (0.1 - (5 - q) * (0.08 + (5 - q) * 0.02))).clamp(minEase, double.infinity);
    if (interval == 0) {
      interval = grade == Grade.easy ? 3 : 1;
    } else if (interval == 1) {
      interval = grade == Grade.hard ? 3 : (grade == Grade.easy ? 8 : 6);
    } else {
      final factor = grade == Grade.hard ? 1.2 : (grade == Grade.easy ? ease * 1.3 : ease);
      final next = (interval * factor).round();
      interval = next > interval + 1 ? next : interval + 1;
    }
  }
  return Schedule(ease, interval, now + interval * dayMs);
}
