import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../models/word.dart';
import '../../state/app_state.dart';
import '../../state/takes_controller.dart';
import '../widgets/takes.dart';
import '../widgets/word_card.dart';

/// Flutter TTS rates matching the 0.6× / 0.8× / 1× speeds (0.5 = normal).
const _speeds = [(0.6, 0.3), (0.8, 0.4), (1.0, 0.5)];

class ShadowExerciseScreen extends StatefulWidget {
  const ShadowExerciseScreen({super.key, required this.wordId, required this.exampleIndex});
  final int wordId;
  final int exampleIndex;
  @override
  State<ShadowExerciseScreen> createState() => _ShadowExerciseScreenState();
}

class _ShadowExerciseScreenState extends State<ShadowExerciseScreen> {
  Word? _word;
  TakesController? _c;
  int _speed = 1;
  bool _showTranslation = true;
  bool _speaking = false;
  int _token = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c != null) return;
    final app = context.read<AppState>();
    _c = TakesController(app, widget.wordId, exampleIndex: widget.exampleIndex);
    app.repo.getById(widget.wordId).then((w) {
      if (mounted) setState(() => _word = w);
    });
  }

  @override
  void dispose() {
    tts.stop();
    _c?.dispose();
    super.dispose();
  }

  /// Speaks the original; resolves true if it ran to the end (not interrupted).
  Future<bool> _listen(Example ex, Language lang) async {
    final c = _c!;
    if (c.recording) return false;
    await c.stopPlayback();
    final token = ++_token;
    setState(() => _speaking = true);
    await speak(ex.text, lang.ttsLocale, rate: _speeds[_speed].$2);
    final completed = token == _token;
    if (mounted) setState(() => _speaking = false);
    return completed;
  }

  /// Original (TTS) then the latest take.
  Future<void> _compare(Example ex, Language lang) async {
    final latest = _c!.notes.isEmpty ? null : _c!.notes.first;
    if (latest == null) return;
    if (await _listen(ex, lang) && mounted) await _c!.play(latest);
  }

  @override
  Widget build(BuildContext context) {
    final w = _word;
    final c = _c;
    if (w == null || c == null || widget.exampleIndex >= w.examples.length) {
      return Scaffold(appBar: AppBar(title: const Text('Shadowing')), body: const SizedBox.shrink());
    }
    final ex = w.examples[widget.exampleIndex];
    final lang = languageByCode(w.language);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Shadowing')),
      body: ListenableBuilder(
        listenable: c,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: double.infinity,
                  child: Text(ex.text,
                      textDirection: lang.rtl ? TextDirection.rtl : null,
                      style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                if (_showTranslation) Padding(padding: const EdgeInsets.only(top: 8), child: Text(ex.translation, style: t.bodyLarge)),
                TextButton(
                  onPressed: () => setState(() => _showTranslation = !_showTranslation),
                  child: Text(_showTranslation ? 'Masquer la traduction' : 'Afficher la traduction'),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          _step('1. Écouter', [
            Wrap(spacing: 8, children: [
              for (var i = 0; i < _speeds.length; i++)
                ChoiceChip(
                  label: Text('${_speeds[i].$1}×'),
                  selected: _speed == i,
                  onSelected: (_) => setState(() => _speed = i),
                ),
            ]),
            FilledButton.tonalIcon(
              onPressed: c.recording ? null : () => _listen(ex, lang),
              icon: const Icon(Icons.volume_up),
              label: Text(_speaking ? 'Lecture…' : 'Écouter la phrase'),
            ),
          ]),
          _step('2. Répéter', [
            RecordButton(controller: c),
            if (c.error != null) Text(c.error!, style: const TextStyle(color: Color(0xFF9B1C1C))),
          ]),
          _step('3. Comparer', [
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF15803D)),
              onPressed: c.notes.isEmpty || c.recording ? null : () => _compare(ex, lang),
              icon: const Icon(Icons.compare_arrows),
              label: const Text('Original puis ma dernière prise'),
            ),
            if (c.notes.isEmpty) const Text('Enregistre une prise pour comparer.'),
            TakeList(controller: c),
          ]),
        ]),
      ),
    );
  }

  Widget _step(String title, List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final w in children) Padding(padding: const EdgeInsets.only(bottom: 8), child: w),
          ]),
        ),
      );
}
