import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/word_repository.dart';
import 'backup.dart';

/// Writes the backup to the cache and opens the system share sheet.
Future<void> exportAndShare(WordRepository repo) async {
  final dir = await getTemporaryDirectory();
  final stamp = DateTime.now().toIso8601String().substring(0, 10);
  final file = File('${dir.path}/omnilang-backup-$stamp.json');
  await file.writeAsString(await buildBackup(repo));
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path, mimeType: 'application/json')], title: 'Sauvegarde Omnilang'),
  );
}

/// Lets the user pick a backup file and merges it. Returns null if the picker was cancelled.
Future<ImportResult?> pickAndImport(WordRepository repo) async {
  final picked = await FilePicker.pickFile();
  if (picked == null) return null;
  final text = utf8.decode(await picked.readAsBytes());
  return importBackup(repo, text);
}
