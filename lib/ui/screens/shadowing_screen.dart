import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../models/word.dart';
import '../../state/app_state.dart';
import 'shadow_exercise_screen.dart';

class ShadowingScreen extends StatefulWidget {
  const ShadowingScreen({super.key, required this.active});
  final bool active;
  @override
  State<ShadowingScreen> createState() => _ShadowingScreenState();
}

class _ShadowingScreenState extends State<ShadowingScreen> {
  String _query = '';
  List<ShadowSentence> _items = const [];
  bool _wasActive = false;

  Future<void> _load() async {
    final app = context.read<AppState>();
    final items = await app.repo.listShadowSentences(app.settings.targetLanguage, _query);
    if (mounted) setState(() => _items = items);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(ShadowingScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !_wasActive) _load();
    _wasActive = widget.active;
  }

  @override
  Widget build(BuildContext context) {
    final rtl = languageByCode(context.watch<AppState>().settings.targetLanguage).rtl;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Filtrer les phrases…', prefixIcon: Icon(Icons.search)),
          onChanged: (v) {
            _query = v;
            _load();
          },
        ),
      ),
      Expanded(
        child: _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _query.isNotEmpty ? 'Aucune phrase trouvée.' : 'Cherche d’abord des mots : leurs phrases d’exemple apparaîtront ici.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.separated(
                itemCount: _items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final s = _items[i];
                  return ListTile(
                    title: Text(s.text, textDirection: rtl ? TextDirection.rtl : null, style: const TextStyle(fontSize: 18)),
                    subtitle: Text(s.translation),
                    trailing: s.takes > 0 ? Chip(avatar: const Icon(Icons.mic, size: 16), label: Text('${s.takes}')) : null,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ShadowExerciseScreen(wordId: s.wordId, exampleIndex: s.exampleIndex)),
                      );
                      if (mounted) _load();
                    },
                  );
                },
              ),
      ),
    ]);
  }
}
