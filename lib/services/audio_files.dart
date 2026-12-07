import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'voice_notes.dart';

/// Stores recordings in the app's private documents directory.
class DeviceAudioFiles implements AudioFiles {
  DeviceAudioFiles(this._dir);
  final Directory _dir;

  static Future<DeviceAudioFiles> create() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'voice-notes'));
    await dir.create(recursive: true);
    return DeviceAudioFiles(dir);
  }

  @override
  String pathFor(String fileName) => p.join(_dir.path, fileName);

  @override
  Future<void> importRecording(String tempPath, String fileName) async {
    final src = File(tempPath);
    final dest = pathFor(fileName);
    try {
      await src.rename(dest);
    } on FileSystemException {
      // Rename fails across volumes: copy then delete.
      await src.copy(dest);
      await src.delete();
    }
  }

  @override
  Future<void> remove(String fileName) async {
    final f = File(pathFor(fileName));
    if (await f.exists()) await f.delete();
  }
}
