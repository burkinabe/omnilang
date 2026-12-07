import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../models/word.dart';
import '../../state/app_state.dart';
import '../../state/takes_controller.dart';
import 'takes.dart';
import 'word_card.dart';

/// "Mes prises": record, play and delete voice notes for a word, and hear the word via TTS.
class VoiceNotesSection extends StatefulWidget {
  const VoiceNotesSection({super.key, required this.word});
  final Word word;
  @override
  State<VoiceNotesSection> createState() => _VoiceNotesSectionState();
}

class _VoiceNotesSectionState extends State<VoiceNotesSection> {
  TakesController? _c;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c ??= TakesController(context.read<AppState>(), widget.word.id);
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c!;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Mes prises', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: RecordButton(controller: c)),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: c.recording
                      ? null
                      : () {
                          c.stopPlayback();
                          speak(widget.word.term, languageByCode(widget.word.language).ttsLocale);
                        },
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Écouter le mot'),
                ),
              ),
            ]),
            if (c.error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(c.error!, style: const TextStyle(color: Color(0xFF9B1C1C)))),
            if (c.notes.isEmpty && !c.recording) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Aucune prise pour ce mot.')),
            TakeList(controller: c),
          ]),
        ),
      ),
    );
  }
}
