import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/word.dart';
import '../../state/takes_controller.dart';

String formatDuration(int ms) => '${(ms / 1000).round().clamp(1, 1 << 30)} s';
String formatDate(int ts) => DateFormat('dd/MM/yy HH:mm').format(DateTime.fromMillisecondsSinceEpoch(ts));

class RecordButton extends StatelessWidget {
  const RecordButton({super.key, required this.controller});
  final TakesController controller;

  @override
  Widget build(BuildContext context) {
    final rec = controller.recording;
    return FilledButton.icon(
      style: FilledButton.styleFrom(backgroundColor: rec ? const Color(0xFFB91C1C) : null),
      onPressed: rec ? controller.stop : controller.start,
      icon: Icon(rec ? Icons.stop : Icons.mic),
      label: Text(rec ? 'Arrêter' : 'Enregistrer'),
    );
  }
}

class TakeList extends StatelessWidget {
  const TakeList({super.key, required this.controller});
  final TakesController controller;

  Future<void> _confirmDelete(BuildContext context, VoiceNote n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer cette prise ?'),
        content: Text(formatDate(n.createdAt)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true) await controller.delete(n);
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (final n in controller.notes)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: IconButton(
            tooltip: controller.playingId == n.id ? 'Arrêter la lecture' : 'Écouter la prise',
            icon: Icon(controller.playingId == n.id ? Icons.pause_circle : Icons.play_circle),
            onPressed: () => controller.play(n),
          ),
          title: Text('${formatDate(n.createdAt)} · ${formatDuration(n.durationMs)}'),
          trailing: IconButton(
            tooltip: 'Supprimer la prise',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, n),
          ),
        ),
    ]);
  }
}
