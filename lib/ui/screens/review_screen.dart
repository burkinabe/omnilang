import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../core/review_session.dart';
import '../../core/sm2.dart';
import '../../state/app_state.dart';
import '../widgets/word_card.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.active});
  final bool active;
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  int _dueCount = 0;
  ReviewSession? _session;
  bool _flipped = false;
  int? _finished;
  bool _wasActive = false;

  Future<void> _refreshCount() async {
    final n = await context.read<AppState>().repo.countDueNow();
    if (mounted) setState(() => _dueCount = n);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshCount();
  }

  @override
  void didUpdateWidget(ReviewScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !_wasActive) _refreshCount();
    _wasActive = widget.active;
  }

  Future<void> _start() async {
    final repo = context.read<AppState>().repo;
    final words = await repo.listDue(DateTime.now().millisecondsSinceEpoch, sessionSize);
    if (!mounted) return;
    setState(() {
      _session = ReviewSession(words);
      _flipped = false;
      _finished = null;
    });
  }

  Future<void> _grade(Grade g) async {
    final session = _session;
    final card = session?.current;
    if (session == null || card == null) return;
    final app = context.read<AppState>();
    await app.repo.recordReview(card.id, g);
    session.answer(g);
    if (!mounted) return;
    if (session.current != null) {
      setState(() => _flipped = false);
      return;
    }
    final reviewed = session.reviewed;
    final due = await app.repo.countDueNow();
    app.refreshReminders();
    if (!mounted) return;
    setState(() {
      _session = null;
      _flipped = false;
      _finished = reviewed;
      _dueCount = due;
    });
  }

  static const _grades = [
    (Grade.again, 'À revoir', Color(0xFFB91C1C)),
    (Grade.hard, 'Difficile', Color(0xFFC2410C)),
    (Grade.good, 'Bien', Color(0xFF15803D)),
    (Grade.easy, 'Facile', Color(0xFF2563EB)),
  ];

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final card = session?.current;
    if (session != null && card != null) {
      final lang = languageByCode(card.language);
      return ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Text('${session.remaining} carte(s) restante(s)')),
        const SizedBox(height: 12),
        if (_flipped)
          WordCard(word: card)
        else
          Card(
            child: InkWell(
              onTap: () => setState(() => _flipped = true),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(children: [
                  Text(card.term,
                      textDirection: lang.rtl ? TextDirection.rtl : null,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600)),
                  IconButton(
                    tooltip: 'Écouter',
                    icon: const Icon(Icons.volume_up, size: 30),
                    onPressed: () => speak(card.term, lang.ttsLocale),
                  ),
                  const Text('Touche pour retourner'),
                ]),
              ),
            ),
          ),
        if (_flipped) ...[
          const SizedBox(height: 12),
          Row(children: [
            for (final (grade, label, color) in _grades)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(vertical: 14)),
                    onPressed: () => _grade(grade),
                    child: Text(label, style: const TextStyle(fontSize: 13)),
                  ),
                ),
              ),
          ]),
        ],
      ]);
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_finished != null)
            Text('Session terminée : $_finished mot(s) révisé(s) ✓',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (_dueCount == 0)
            const Text('Rien à réviser pour le moment.')
          else ...[
            Text('$_dueCount mot(s) à réviser', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _start,
              child: Text('Commencer (${_dueCount < sessionSize ? _dueCount : sessionSize})'),
            ),
          ],
        ]),
      ),
    );
  }
}
