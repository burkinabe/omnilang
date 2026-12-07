import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../models/word.dart';
import '../services/voice_notes.dart';
import '../ui/widgets/word_card.dart' show tts;
import 'app_state.dart';

/// Recording + playback of a word's voice notes (exampleIndex null) or of the shadowing
/// takes of one example sentence. Only one sound at a time.
class TakesController extends ChangeNotifier {
  TakesController(this.app, this.wordId, {this.exampleIndex}) {
    reload();
  }

  final AppState app;
  final int wordId;
  final int? exampleIndex;
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _sub;
  final _stopwatch = Stopwatch();

  List<VoiceNote> notes = const [];
  bool recording = false;
  int? playingId;
  String? error;
  bool _disposed = false;

  Future<List<VoiceNote>> _fetch() =>
      exampleIndex == null ? app.repo.listVoiceNotes(wordId) : app.repo.listShadowTakes(wordId, exampleIndex!);

  Future<void> reload() async {
    notes = await _fetch();
    if (!_disposed) notifyListeners();
  }

  Future<void> start() async {
    error = null;
    await stopPlayback();
    await tts.stop();
    try {
      if (!await _recorder.hasPermission()) {
        error = 'Accès au micro refusé : autorise-le dans les réglages du téléphone pour enregistrer.';
        notifyListeners();
        return;
      }
      final tmp = await getTemporaryDirectory();
      final path = '${tmp.path}/rec-${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      _stopwatch
        ..reset()
        ..start();
      recording = true;
    } catch (_) {
      error = "Impossible de démarrer l'enregistrement.";
    }
    notifyListeners();
  }

  Future<void> stop() async {
    try {
      final path = await _recorder.stop();
      _stopwatch.stop();
      recording = false;
      if (path != null) {
        await saveRecording(app.repo, app.files, wordId, path, _stopwatch.elapsedMilliseconds,
            exampleIndex: exampleIndex);
        notes = await _fetch();
      }
    } catch (_) {
      recording = false;
      error = "L'enregistrement n'a pas pu être sauvegardé.";
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> play(VoiceNote note) async {
    if (recording) return;
    await tts.stop();
    if (playingId == note.id) return stopPlayback();
    await _player.setFilePath(app.files.pathFor(note.file));
    playingId = note.id;
    notifyListeners();
    _sub?.cancel();
    _sub = _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) {
        playingId = null;
        if (!_disposed) notifyListeners();
      }
    });
    unawaited(_player.play());
  }

  Future<void> stopPlayback() async {
    await _player.stop();
    playingId = null;
    if (!_disposed) notifyListeners();
  }

  Future<void> delete(VoiceNote note) async {
    if (playingId == note.id) await stopPlayback();
    await removeNote(app.repo, app.files, note);
    await reload();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }
}
