import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/languages.dart';
import '../../services/backup.dart';
import '../../services/lookup.dart';
import '../../services/backup_io.dart';
import '../../state/app_state.dart';

String _two(int n) => n.toString().padLeft(2, '0');

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _key = TextEditingController();
  final _workspace = TextEditingController();
  bool _wsLoaded = false;
  bool _denied = false;
  String? _backupMsg;
  bool _backupOk = true;

  void _setBackup(bool ok, String? msg) => setState(() {
        _backupOk = ok;
        _backupMsg = msg;
      });

  @override
  void dispose() {
    _key.dispose();
    _workspace.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_wsLoaded) return;
    _wsLoaded = true;
    context.read<AppState>().keyStore.readWorkspace().then((v) {
      if (mounted && v != null) _workspace.text = v;
    });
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
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: _body(app),
    );
  }

  Widget _body(AppState app) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      _picker("Langue que j'apprends", app.settings.targetLanguage,
          (c) => app.updateSettings(app.settings.copyWith(targetLanguage: c))),
      const SizedBox(height: 24),
      _picker('Langue de traduction', app.settings.translationLanguage,
          (c) => app.updateSettings(app.settings.copyWith(translationLanguage: c))),
      const SizedBox(height: 24),
      Text('Fournisseur IA', style: Theme.of(context).textTheme.titleMedium),
      SegmentedButton<AiProvider>(
        segments: [for (final p in AiProvider.values) ButtonSegment(value: p, label: Text(p.label))],
        selected: {app.provider},
        onSelectionChanged: (s) => app.setProvider(s.first),
      ),
      const SizedBox(height: 16),
      Text('Clé API ${app.provider.label}', style: Theme.of(context).textTheme.titleMedium),
      const Text('Sert à chercher de nouveaux mots. Elle reste sur ce téléphone, dans le stockage sécurisé.'),
      const SizedBox(height: 8),
      Text(app.hasKey ? '✓ Clé enregistrée' : 'Aucune clé enregistrée'),
      const SizedBox(height: 8),
      TextField(
        controller: _key,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(border: const OutlineInputBorder(), hintText: app.provider == AiProvider.gemini ? 'AIza…' : 'sk-ant-…'),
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
      if (app.provider == AiProvider.claude) ...[
      const SizedBox(height: 16),
      Text("ID d'espace de travail (optionnel)", style: Theme.of(context).textTheme.titleSmall),
      const Text("À renseigner si l'API répond que la clé n'est pas liée à un espace de travail."),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: TextField(
            controller: _workspace,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'wrkspc_…'),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () async {
            await app.keyStore.saveWorkspace(_workspace.text);
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enregistré')));
          },
          child: const Text('OK'),
        ),
      ]),
      ],
      const SizedBox(height: 24),
      Text('Rappel de révision', style: Theme.of(context).textTheme.titleMedium),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Rappel quotidien'),
        value: app.reminder.enabled,
        onChanged: (v) async {
          final denied = await app.updateReminder(app.reminder.copyWith(enabled: v));
          if (mounted) setState(() => _denied = denied);
        },
      ),
      if (_denied)
        const Text(
          'Notifications refusées : autorise-les dans les réglages du téléphone pour recevoir les rappels.',
          style: TextStyle(color: Color(0xFF9B1C1C)),
        ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Heure'),
        trailing: OutlinedButton(
          onPressed: () async {
            final t = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(hour: app.reminder.hour, minute: app.reminder.minute),
            );
            if (t != null) await app.updateReminder(app.reminder.copyWith(hour: t.hour, minute: t.minute));
          },
          child: Text('${_two(app.reminder.hour)}:${_two(app.reminder.minute)}'),
        ),
      ),
      const SizedBox(height: 24),
      Text('Sauvegarde', style: Theme.of(context).textTheme.titleMedium),
      const Text('Mots et progression (sans les enregistrements audio).'),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: FilledButton(
            onPressed: () async {
              try {
                await exportAndShare(app.repo);
                if (mounted) _setBackup(true, null);
              } catch (_) {
                if (mounted) _setBackup(false, "L'export a échoué.");
              }
            },
            child: const Text('Exporter'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            onPressed: () async {
              try {
                final r = await pickAndImport(app.repo);
                if (r != null && mounted) {
                  _setBackup(true, '${r.added} mot(s) ajouté(s), ${r.skipped} déjà présent(s).');
                }
              } on BackupException catch (e) {
                if (mounted) _setBackup(false, e.message);
              } catch (_) {
                if (mounted) _setBackup(false, "L'import a échoué.");
              }
            },
            child: const Text('Importer'),
          ),
        ),
      ]),
      if (_backupMsg != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(_backupMsg!, style: TextStyle(color: _backupOk ? const Color(0xFF15803D) : const Color(0xFF9B1C1C))),
        ),
    ]);
  }
}
