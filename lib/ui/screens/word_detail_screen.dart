import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/word.dart';
import '../../state/app_state.dart';
import '../../services/voice_notes.dart';
import '../widgets/voice_notes_section.dart';
import '../widgets/word_card.dart';

class WordDetailScreen extends StatefulWidget {
  const WordDetailScreen({super.key, required this.wordId});
  final int wordId;
  @override
  State<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends State<WordDetailScreen> {
  Word? _word;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    context.read<AppState>().repo.getById(widget.wordId).then((w) {
      if (mounted) setState(() => _word = w);
    });
  }

  Future<void> _delete() async {
    final app = context.read<AppState>();
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer ce mot ?'),
        content: Text(_word!.term),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) {
      await removeWordWithNotes(app.repo, app.files, _word!);
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = _word;
    return Scaffold(
      appBar: AppBar(title: Text(w?.term ?? 'Fiche')),
      body: w == null
          ? const Center(child: Text('Mot introuvable.'))
          : ListView(padding: const EdgeInsets.all(16), children: [
              WordCard(word: w),
              const SizedBox(height: 8),
              VoiceNotesSection(word: w),
              TextButton(
                onPressed: _delete,
                child: const Text('Supprimer', style: TextStyle(color: Color(0xFFB91C1C))),
              ),
            ]),
    );
  }
}
