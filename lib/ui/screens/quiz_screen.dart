import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../core/quiz.dart';
import '../../state/app_state.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<QuizQuestion>? _questions;
  String? _error;
  int _i = 0;
  int? _picked;
  final _wrong = <QuizQuestion>[];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    final words = await app.repo.listByLanguage(app.settings.targetLanguage);
    if (!mounted) return;
    setState(() {
      _i = 0;
      _picked = null;
      _wrong.clear();
      try {
        _questions = generateQuiz(words);
        _error = null;
      } on QuizException catch (e) {
        _error = e.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final rtl = languageByCode(context.read<AppState>().settings.targetLanguage).rtl;
    final qs = _questions;
    if (_error != null) {
      return Scaffold(appBar: AppBar(title: const Text('Quiz')), body: Padding(padding: const EdgeInsets.all(16), child: Text(_error!)));
    }
    if (qs == null) return Scaffold(appBar: AppBar(title: const Text('Quiz')), body: const SizedBox.shrink());

    if (_i >= qs.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Résultat')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Center(child: Text('Score : ${qs.length - _wrong.length} / ${qs.length}', style: Theme.of(context).textTheme.headlineMedium)),
          if (_wrong.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('À retravailler', style: Theme.of(context).textTheme.titleMedium),
            for (final q in _wrong)
              ListTile(
                title: Text(q.word.term, textDirection: rtl ? TextDirection.rtl : null, style: const TextStyle(fontSize: 22)),
                subtitle: Text(q.word.translation),
              ),
          ],
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Rejouer')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Terminer')),
        ]),
      );
    }

    final q = qs[_i];
    return Scaffold(
      appBar: AppBar(title: Text('Question ${_i + 1} / ${qs.length}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              Text(q.word.term,
                  textDirection: rtl ? TextDirection.rtl : null,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600)),
              if (q.word.transliteration != null) Text(q.word.transliteration!),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        for (var idx = 0; idx < q.choices.length; idx++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.all(14),
                backgroundColor: _picked == null
                    ? null
                    : idx == q.answerIndex
                        ? const Color(0xFFBBF7D0)
                        : _picked == idx
                            ? const Color(0xFFFECACA)
                            : null,
              ),
              onPressed: _picked != null
                  ? null
                  : () => setState(() {
                        _picked = idx;
                        if (idx != q.answerIndex) _wrong.add(q);
                      }),
              child: Text(q.choices[idx], style: const TextStyle(fontSize: 16)),
            ),
          ),
        if (_picked != null)
          FilledButton(
            onPressed: () => setState(() {
              _picked = null;
              _i++;
            }),
            child: Text(_i + 1 == qs.length ? 'Voir le score' : 'Suivant'),
          ),
      ]),
    );
  }
}
