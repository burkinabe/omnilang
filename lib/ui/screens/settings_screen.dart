import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../state/app_state.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _key = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Widget _picker(String title, String value, ValueChanged<String> onChange) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final l in languages)
          ChoiceChip(label: Text(l.name), selected: value == l.code, onSelected: (_) => onChange(l.code)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      _picker("Langue que j'apprends", app.settings.targetLanguage,
          (c) => app.updateSettings(app.settings.copyWith(targetLanguage: c))),
      const SizedBox(height: 24),
      _picker('Langue de traduction', app.settings.translationLanguage,
          (c) => app.updateSettings(app.settings.copyWith(translationLanguage: c))),
      const SizedBox(height: 24),
      Text('Clé API Claude', style: Theme.of(context).textTheme.titleMedium),
      const Text('Sert à chercher de nouveaux mots. Elle reste sur ce téléphone, dans le stockage sécurisé.'),
      const SizedBox(height: 8),
      Text(app.hasKey ? '✓ Clé enregistrée' : 'Aucune clé enregistrée'),
      const SizedBox(height: 8),
      TextField(
        controller: _key,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'sk-ant-…'),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: FilledButton(
            onPressed: _key.text.trim().isEmpty
                ? null
                : () async {
                    await app.saveKey(_key.text);
                    _key.clear();
                    setState(() {});
                  },
            child: const Text('Enregistrer'),
          ),
        ),
        if (app.hasKey) ...[
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.tonal(onPressed: app.clearKey, child: const Text('Supprimer')),
          ),
        ],
      ]),
    ]);
  }
}
