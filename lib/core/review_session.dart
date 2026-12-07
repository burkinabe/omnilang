import '../models/word.dart';
import 'sm2.dart';

const sessionSize = 20;

/// Review queue: a failed card goes back to the end until it is passed.
class ReviewSession {
  ReviewSession(List<Word> words) : _queue = List.of(words);
  final List<Word> _queue;
  int reviewed = 0;

  Word? get current => _queue.isEmpty ? null : _queue.first;
  int get remaining => _queue.length;

  void answer(Grade grade) {
    if (_queue.isEmpty) return;
    final card = _queue.removeAt(0);
    if (grade == Grade.again) {
      _queue.add(card);
    } else {
      reviewed++;
    }
  }
}
