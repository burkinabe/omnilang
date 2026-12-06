import * as Speech from 'expo-speech';
import { StyleSheet, Text, View, Pressable } from 'react-native';
import { useTakes } from '../hooks/useTakes';
import { getLanguage } from '../lib/languages';
import type { Word } from '../types/word';
import { RecordButton, TakeList, takeStyles } from './TakeList';

export function VoiceNotes({ word }: { word: Word }) {
  const t = useTakes(word.id);

  function speak() {
    if (t.recording) return;
    t.stopPlayback();
    Speech.speak(word.term, { language: getLanguage(word.language).ttsLocale });
  }

  return (
    <View style={styles.box}>
      <Text style={styles.title}>Mes prises</Text>
      <View style={takeStyles.actions}>
        <RecordButton recording={t.recording} onStart={t.start} onStop={t.stop} />
        <Pressable onPress={speak} accessibilityRole="button" style={styles.tts}>
          <Text style={styles.ttsText}>🔊 Écouter le mot</Text>
        </Pressable>
      </View>
      {t.error && (
        <Text style={takeStyles.err} accessibilityRole="alert">
          {t.error}
        </Text>
      )}
      {t.notes.length === 0 && !t.recording && <Text style={takeStyles.hint}>Aucune prise pour ce mot.</Text>}
      <TakeList notes={t.notes} playingId={t.playingId} onPlay={t.play} onDelete={t.confirmDelete} />
    </View>
  );
}

const styles = StyleSheet.create({
  box: { backgroundColor: '#fff', borderRadius: 12, padding: 16, gap: 8 },
  title: { fontWeight: '700', fontSize: 16 },
  tts: { flex: 1, paddingVertical: 12, borderRadius: 8, alignItems: 'center', backgroundColor: '#475569' },
  ttsText: { color: '#fff', fontWeight: '600' },
});
