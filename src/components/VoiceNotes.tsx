import {
  RecordingPresets,
  requestRecordingPermissionsAsync,
  setAudioModeAsync,
  useAudioPlayer,
  useAudioRecorder,
} from 'expo-audio';
import * as Speech from 'expo-speech';
import { useCallback, useEffect, useState } from 'react';
import { Alert, Pressable, StyleSheet, Text, View } from 'react-native';
import { useApp } from '../context/AppContext';
import { getLanguage } from '../lib/languages';
import { removeNote, saveRecording } from '../services/voiceNotes';
import type { VoiceNote, Word } from '../types/word';

const fmtDuration = (ms: number) => `${Math.max(1, Math.round(ms / 1000))} s`;
const fmtDate = (ts: number) => new Date(ts).toLocaleString('fr-FR', { dateStyle: 'short', timeStyle: 'short' });

export function VoiceNotes({ word }: { word: Word }) {
  const { repo, files } = useApp();
  const recorder = useAudioRecorder(RecordingPresets.HIGH_QUALITY);
  const player = useAudioPlayer();
  const [notes, setNotes] = useState<VoiceNote[]>([]);
  const [recording, setRecording] = useState(false);
  const [playingId, setPlayingId] = useState<number | null>(null);
  const [error, setError] = useState<string | null>(null);

  const reload = useCallback(() => repo.listVoiceNotes(word.id).then(setNotes), [repo, word.id]);
  useEffect(() => {
    reload();
  }, [reload]);

  function stopPlayback() {
    player.pause();
    setPlayingId(null);
  }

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
        await saveRecording(repo, files, word.id, recorder.uri, durationMs);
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

  function speak() {
    if (recording) return;
    stopPlayback();
    Speech.speak(word.term, { language: getLanguage(word.language).ttsLocale });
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

  return (
    <View style={styles.box}>
      <Text style={styles.title}>Mes prises</Text>
      <View style={styles.actions}>
        <Pressable
          onPress={recording ? stop : start}
          accessibilityRole="button"
          style={[styles.btn, { backgroundColor: recording ? '#b91c1c' : '#2563eb' }]}
        >
          <Text style={styles.btnText}>{recording ? '■ Arrêter' : '● Enregistrer'}</Text>
        </Pressable>
        <Pressable onPress={speak} accessibilityRole="button" style={[styles.btn, { backgroundColor: '#475569' }]}>
          <Text style={styles.btnText}>🔊 Écouter le mot</Text>
        </Pressable>
      </View>
      {error && (
        <Text style={{ color: '#9b1c1c' }} accessibilityRole="alert">
          {error}
        </Text>
      )}
      {notes.length === 0 && !recording && <Text style={styles.hint}>Aucune prise pour ce mot.</Text>}
      {notes.map((n) => (
        <View key={n.id} style={styles.note}>
          <Pressable
            onPress={() => play(n)}
            accessibilityRole="button"
            accessibilityLabel={playingId === n.id ? 'Arrêter la lecture' : 'Écouter la prise'}
            style={{ flex: 1 }}
          >
            <Text>
              {playingId === n.id ? '⏸' : '▶'} {fmtDate(n.createdAt)} · {fmtDuration(n.durationMs)}
            </Text>
          </Pressable>
          <Pressable onPress={() => confirmDelete(n)} accessibilityRole="button" accessibilityLabel="Supprimer la prise">
            <Text style={{ color: '#b91c1c' }}>Supprimer</Text>
          </Pressable>
        </View>
      ))}
    </View>
  );
}

const styles = StyleSheet.create({
  box: { backgroundColor: '#fff', borderRadius: 12, padding: 16, gap: 8 },
  title: { fontWeight: '700', fontSize: 16 },
  actions: { flexDirection: 'row', gap: 8 },
  btn: { flex: 1, paddingVertical: 12, borderRadius: 8, alignItems: 'center' },
  btnText: { color: '#fff', fontWeight: '600' },
  hint: { color: '#666' },
  note: { flexDirection: 'row', alignItems: 'center', paddingVertical: 8, borderTopWidth: StyleSheet.hairlineWidth, borderColor: '#ccc' },
});
