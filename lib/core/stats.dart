import 'sm2.dart';

const masteredIntervalDays = 21;

class ReviewEntry {
  const ReviewEntry(this.reviewedAt, this.grade);
  final int reviewedAt;
  final Grade grade;
}

class DayCount {
  const DayCount(this.day, this.count);
  final String day; // yyyy-MM-dd (local)
  final int count;
}

class Stats {
  const Stats({
    required this.totalWords,
    required this.mastered,
    required this.last7Days,
    required this.successRate,
    required this.streak,
    required this.totalReviews,
  });
  final int totalWords;
  final int mastered;

  /// Oldest first, last item is today.
  final List<DayCount> last7Days;

  /// Share of reviews graded other than "again" (0..1), null when no review yet.
  final double? successRate;

  /// Consecutive days with a review; still valid if the last review was yesterday.
  final int streak;
  final int totalReviews;
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Local calendar day key, e.g. 2026-12-06.
String dayKey(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

DateTime _shift(DateTime d, int delta) => DateTime(d.year, d.month, d.day + delta);

Stats computeStats(List<int> intervals, List<ReviewEntry> reviews, DateTime now) {
  final perDay = <String, int>{};
  for (final r in reviews) {
    final k = dayKey(DateTime.fromMillisecondsSinceEpoch(r.reviewedAt));
    perDay[k] = (perDay[k] ?? 0) + 1;
  }
  final last7 = [
    for (var i = 0; i < 7; i++) DayCount(dayKey(_shift(now, i - 6)), perDay[dayKey(_shift(now, i - 6))] ?? 0),
  ];

  var cursor = perDay.containsKey(dayKey(now)) ? now : _shift(now, -1);
  var streak = 0;
  while (perDay.containsKey(dayKey(cursor))) {
    streak++;
    cursor = _shift(cursor, -1);
  }

  final passed = reviews.where((r) => r.grade != Grade.again).length;
  return Stats(
    totalWords: intervals.length,
    mastered: intervals.where((i) => i >= masteredIntervalDays).length,
    last7Days: last7,
    successRate: reviews.isEmpty ? null : passed / reviews.length,
    streak: streak,
    totalReviews: reviews.length,
  );
}
