import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../models/word.dart';
import '../../services/voice_notes.dart';
import '../../state/app_state.dart';
import 'word_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.active});
  final bool active;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  List<Word> _words = const [];
  bool _wasActive = false;

  Future<void> _load(AppState app) async {
    final words = await app.repo.list(_query);
    if (mounted) setState(() => _words = words);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load(context.read<AppState>());
  }

  @override
  void didUpdateWidget(HistoryScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !_wasActive) _load(context.read<AppState>());
    _wasActive = widget.active;
  }

  Future<void> _confirmDelete(AppState app, Word w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer ce mot ?'),
        content: Text(w.term),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) {
      await removeWordWithNotes(app.repo, app.files, w);
      await _load(app);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Filtrer…', prefixIcon: Icon(Icons.search)),
          onChanged: (v) {
            _query = v;
            _load(app);
          },
        ),
      ),
      Expanded(
        child: _words.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_query.isNotEmpty ? 'Aucun résultat.' : 'Ton dictionnaire est vide. Cherche un premier mot !'),
                ),
              )
            : ListView.separated(
                itemCount: _words.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final w = _words[i];
                  final rtl = languageByCode(w.language).rtl;
                  return ListTile(
                    title: Text(w.term, textDirection: rtl ? TextDirection.rtl : null, style: const TextStyle(fontSize: 20)),
                    subtitle: Text(w.translation),
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => WordDetailScreen(wordId: w.id)));
                      if (mounted) _load(app);
                    },
                    onLongPress: () => _confirmDelete(app, w),
                  );
                },
              ),
      ),
    ]);
  }
}
