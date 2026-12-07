import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/stats.dart';
import '../../state/app_state.dart';
import 'quiz_screen.dart';

const _weekdays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, required this.active});
  final bool active;
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  Stats? _stats;
  bool _wasActive = false;

  Future<void> _load() async {
    final s = await context.read<AppState>().repo.getStats();
    if (mounted) setState(() => _stats = s);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(ProgressScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !_wasActive) _load();
    _wasActive = widget.active;
  }

  Widget _tile(String label, String value) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(children: [
              Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
              Text(label),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = _stats;
    if (s == null) return const SizedBox.shrink();
    final maxCount = s.last7Days.fold<int>(1, (m, d) => d.count > m ? d.count : m);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [_tile('Série (jours)', '🔥 ${s.streak}'), _tile('Mots', '${s.totalWords}')]),
      Row(children: [
        _tile('Maîtrisés', '${s.mastered}'),
        _tile('Réussite', s.successRate == null ? '—' : '${(s.successRate! * 100).round()} %'),
      ]),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Révisions, 7 derniers jours', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 130,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final d in s.last7Days)
                  Expanded(
                    child: Semantics(
                      label: '${d.day} : ${d.count} révision(s)',
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text('${d.count}', style: Theme.of(context).textTheme.bodySmall),
                        Container(
                          width: 18,
                          height: 8 + (d.count / maxCount) * 80,
                          decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(4)),
                        ),
                        Text(_weekdays[DateTime.parse(d.day).weekday - 1], style: Theme.of(context).textTheme.bodySmall),
                      ]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 8),
            Text('${s.totalReviews} révision(s) au total. Mot maîtrisé : prochain rappel dans $masteredIntervalDays jours ou plus.',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
      ),
      const SizedBox(height: 8),
      FilledButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuizScreen())),
        child: const Text('Lancer un quiz'),
      ),
    ]);
  }
}
