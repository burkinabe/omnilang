import '../models/word.dart';

/// Deterministic pick for the local day. Words added today are not candidates (so adding
/// a word mid-day doesn't change the pick), unless every word is from today.
Word? wordOfTheDay(List<Word> words, DateTime now) {
  if (words.isEmpty) return null;
  final startOfDay = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
  final older = words.where((w) => w.createdAt < startOfDay).toList();
  final pool = (older.isNotEmpty ? older : List.of(words))..sort((a, b) => a.id.compareTo(b.id));
  final key = now.year * 10000 + now.month * 100 + now.day;
  // Small integer hash so consecutive days don't walk the list in order.
  var h = (key ^ (key >> 15)) & 0xFFFFFFFF;
  h = (h * 2246822519) & 0xFFFFFFFF;
  h ^= h >> 13;
  return pool[h % pool.length];
}
