import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../core/word_of_the_day.dart';
import '../../models/word.dart';
import '../../services/dictionary.dart';
import '../../services/lookup.dart';
import '../../state/app_state.dart';
import '../widgets/word_card.dart';
import 'word_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;
  DictionaryResult? _result;
  Word? _daily;
  String? _dailyLanguage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(AppState app) async {
    if (_controller.text.trim().isEmpty || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await searchWord(_controller.text, app.settings, app.repo, (req) async {
        final key = await app.keyStore.read(app.provider);
        if (key == null || key.isEmpty) {
          throw StateError('Ajoute ta clé API dans les Réglages pour chercher de nouveaux mots.');
        }
        return lookupWord(req, apiKey: key, provider: app.provider, workspaceId: await app.keyStore.readWorkspace());
      });
      if (!mounted) return;
      setState(() => _result = result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _result = null;
        _error = e is StateError ? e.message : e.toString();
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadDaily(AppState app) async {
    final lang = app.settings.targetLanguage;
    final words = await app.repo.listByLanguage(lang);
    if (!mounted) return;
    setState(() {
      _dailyLanguage = lang;
      _daily = wordOfTheDay(words, DateTime.now());
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    if (_dailyLanguage != app.settings.targetLanguage) {
      _dailyLanguage = app.settings.targetLanguage; // avoid reloading on every rebuild
      _loadDaily(app);
    }
    final lang = languageByCode(app.settings.targetLanguage);
    final daily = _daily;
    final result = _result;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (daily != null)
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: ListTile(
              title: const Text('Mot du jour'),
              subtitle: Text('${daily.term} — ${daily.translation}', textDirection: lang.rtl ? TextDirection.rtl : null),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WordDetailScreen(wordId: daily.id))),
            ),
          ),
        Text('${lang.name} → ${languageByCode(app.settings.translationLanguage).name}',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          textDirection: lang.rtl ? TextDirection.rtl : null,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submit(app),
          style: const TextStyle(fontSize: 20),
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Un mot ou une expression…'),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _loading ? null : () => _submit(app),
          child: const Text('Rechercher'),
        ),
        if (_loading) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        if (_error != null)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFDE8E8), borderRadius: BorderRadius.circular(8)),
            child: Text('$_error\nRien n’a été sauvegardé.', style: const TextStyle(color: Color(0xFF9B1C1C))),
          ),
        if (result != null) ...[
          const SizedBox(height: 16),
          Text(result.fromCache ? 'Déjà dans ton dictionnaire' : 'Ajouté à ton dictionnaire ✓',
              style: Theme.of(context).textTheme.bodySmall),
          WordCard(word: result.word),
        ],
      ],
    );
  }
}
