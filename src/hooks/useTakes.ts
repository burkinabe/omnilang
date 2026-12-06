import {
  RecordingPresets,
  requestRecordingPermissionsAsync,
  setAudioModeAsync,
  useAudioPlayer,
  useAudioRecorder,
} from 'expo-audio';
import * as Speech from 'expo-speech';
import { useCallback, useEffect, useState } from 'react';
import { Alert } from 'react-native';
import { useApp } from '../context/AppContext';
import { removeNote, saveRecording } from '../services/voiceNotes';
import type { VoiceNote } from '../types/word';

export const fmtDuration = (ms: number) => `${Math.max(1, Math.round(ms / 1000))} s`;
export const fmtDate = (ts: number) => new Date(ts).toLocaleString('fr-FR', { dateStyle: 'short', timeStyle: 'short' });

/**
 * Recording + playback of a list of takes for a word (exampleIndex undefined = word voice notes,
 * a number = shadowing takes of that example). Only one sound at a time.
 */
export function useTakes(wordId: number, exampleIndex?: number) {
  const { repo, files } = useApp();
  const recorder = useAudioRecorder(RecordingPresets.HIGH_QUALITY);
  const player = useAudioPlayer();
  const [notes, setNotes] = useState<VoiceNote[]>([]);
  const [recording, setRecording] = useState(false);
  const [playingId, setPlayingId] = useState<number | null>(null);
  const [error, setError] = useState<string | null>(null);

  const fetchNotes = useCallback(
    () => (exampleIndex === undefined ? repo.listVoiceNotes(wordId) : repo.listShadowTakes(wordId, exampleIndex)),
    [repo, wordId, exampleIndex],
  );
  const reload = useCallback(() => fetchNotes().then(setNotes), [fetchNotes]);
  useEffect(() => {
    fetchNotes().then(setNotes);
  }, [fetchNotes]);

  const stopPlayback = useCallback(() => {
    player.pause();
    setPlayingId(null);
  }, [player]);

  async function start() {
    setError(null);
    stopPlayback();
    Speech.stop();
    try {
      const perm = await requestRecordingPermissionsAsync();
      if (!perm.granted) {
        setError('Accès au micro refusé : autorise-le dans les réglages du téléphone pour enregistrer.');
        return;
      }
      await setAudioModeAsync({ allowsRecording: true, playsInSilentMode: true });
      await recorder.prepareToRecordAsync();
      recorder.record();
      setRecording(true);
    } catch {
      setError("Impossible de démarrer l'enregistrement.");
    }
  }

  async function stop() {
    try {
      const durationMs = recorder.getStatus().durationMillis;
      await recorder.stop();
      setRecording(false);
      await setAudioModeAsync({ allowsRecording: false, playsInSilentMode: true });
      if (recorder.uri) {
        await saveRecording(repo, files, wordId, recorder.uri, durationMs, Date.now(), exampleIndex);
        await reload();
      }
    } catch {
      setRecording(false);
      setError("L'enregistrement n'a pas pu être sauvegardé.");
    }
  }

  function play(note: VoiceNote) {
    if (recording) return;
    Speech.stop();
    if (playingId === note.id) return stopPlayback();
    player.replace({ uri: files.uriFor(note.file) });
    player.play();
    setPlayingId(note.id);
  }

  function confirmDelete(note: VoiceNote) {
    Alert.alert('Supprimer cette prise ?', fmtDate(note.createdAt), [
      { text: 'Annuler', style: 'cancel' },
      {
        text: 'Supprimer',
        style: 'destructive',
        onPress: async () => {
          if (playingId === note.id) stopPlayback();
          await removeNote(repo, files, note);
          await reload();
        },
      },
    ]);
  }

  return { notes, recording, playingId, error, start, stop, play, stopPlayback, confirmDelete };
}
