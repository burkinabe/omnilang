import '../data/word_repository.dart';
import '../models/word.dart';

/// File operations on the app's private voice-notes directory (mockable in tests).
abstract class AudioFiles {
  /// Moves a freshly recorded file into the voice-notes directory under [fileName].
  Future<void> importRecording(String tempPath, String fileName);
  String pathFor(String fileName);

  /// Removes the file; a missing file is not an error.
  Future<void> remove(String fileName);
}

Future<VoiceNote> saveRecording(
  WordRepository repo,
  AudioFiles files,
  int wordId,
  String tempPath,
  int durationMs, {
  int? now,
  int? exampleIndex,
}) async {
  final stamp = now ?? DateTime.now().millisecondsSinceEpoch;
  final file = exampleIndex == null ? 'note-$wordId-$stamp.m4a' : 'shadow-$wordId-$exampleIndex-$stamp.m4a';
  await files.importRecording(tempPath, file);
  try {
    return await repo.addVoiceNote(wordId: wordId, file: file, durationMs: durationMs, exampleIndex: exampleIndex);
  } catch (_) {
    await files.remove(file); // don't leave an orphan file if the row couldn't be saved
    rethrow;
  }
}

Future<void> removeNote(WordRepository repo, AudioFiles files, VoiceNote note) async {
  await files.remove(note.file);
  await repo.deleteVoiceNote(note.id);
}

/// Deletes the word with its voice notes and shadowing takes (rows and files).
Future<void> removeWordWithNotes(WordRepository repo, AudioFiles files, Word word) async {
  for (final file in await repo.listAllVoiceFiles(word.id)) {
    await files.remove(file);
  }
  await repo.delete(word.id);
}
