import { Stack, useLocalSearchParams } from 'expo-router';
import * as Speech from 'expo-speech';
import { useEffect, useRef, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { RecordButton, TakeList, takeStyles } from '../../../src/components/TakeList';
import { useApp } from '../../../src/context/AppContext';
import { useTakes } from '../../../src/hooks/useTakes';
import { getLanguage } from '../../../src/lib/languages';
import type { Word } from '../../../src/types/word';

const SPEEDS = [0.6, 0.8, 1];

export default function ShadowExercise() {
  const { wordId, index } = useLocalSearchParams<{ wordId: string; index: string }>();
  const { repo } = useApp();
  const [word, setWord] = useState<Word | null | undefined>(undefined);
  const [rate, setRate] = useState(0.8);
  const [showTr, setShowTr] = useState(true);
  const [speaking, setSpeaking] = useState(false);
  const idx = Number(index);
  const t = useTakes(Number(wordId), idx);
  const playToken = useRef(0);

  useEffect(() => {
    repo.getById(Number(wordId)).then(setWord);
    return () => {
      Speech.stop();
    };
  }, [repo, wordId]);

  if (word === undefined) return null;
  const example = word?.examples[idx];
  if (!word || !example) return <Text style={{ padding: 16 }}>Phrase introuvable.</Text>;
  const lang = getLanguage(word.language);

  function listen(then?: () => void) {
    if (t.recording) return;
    t.stopPlayback();
    Speech.stop();
    const token = ++playToken.current;
    setSpeaking(true);
    Speech.speak(example!.text, {
      language: lang.ttsLocale,
      rate,
      onDone: () => {
        if (token !== playToken.current) return;
        setSpeaking(false);
        then?.();
      },
      onStopped: () => setSpeaking(false),
      onError: () => setSpeaking(false),
    });
  }

  /** Original (TTS) then the latest take. */
  function compare() {
    const latest = t.notes[0];
    if (!latest) return;
    listen(() => t.play(latest));
  }

  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 12 }}>
      <Stack.Screen options={{ title: 'Shadowing' }} />
      <View style={styles.card}>
        <Text style={[styles.sentence, lang.rtl && { writingDirection: 'rtl', textAlign: 'right' }]}>{example.text}</Text>
        {showTr && <Text style={styles.tr}>{example.translation}</Text>}
        <Pressable onPress={() => setShowTr(!showTr)} accessibilityRole="button">
          <Text style={{ color: '#2563eb' }}>{showTr ? 'Masquer la traduction' : 'Afficher la traduction'}</Text>
        </Pressable>
      </View>

      <View style={styles.card}>
        <Text style={styles.title}>1. Écouter</Text>
        <View style={takeStyles.actions}>
          {SPEEDS.map((s) => (
            <Pressable
              key={s}
              onPress={() => setRate(s)}
              accessibilityRole="radio"
              accessibilityState={{ selected: rate === s }}
              style={[styles.chip, rate === s && styles.chipOn]}
            >
              <Text style={rate === s && { color: '#fff' }}>{s}×</Text>
            </Pressable>
          ))}
        </View>
        <Pressable onPress={() => listen()} accessibilityRole="button" style={[styles.btn, { backgroundColor: '#475569' }]}>
          <Text style={styles.btnText}>{speaking ? '🔊 …' : '🔊 Écouter la phrase'}</Text>
        </Pressable>
      </View>

      <View style={styles.card}>
        <Text style={styles.title}>2. Répéter</Text>
        <View style={takeStyles.actions}>
          <RecordButton recording={t.recording} onStart={t.start} onStop={t.stop} />
        </View>
        {t.error && (
          <Text style={takeStyles.err} accessibilityRole="alert">
            {t.error}
          </Text>
        )}
      </View>

      <View style={styles.card}>
        <Text style={styles.title}>3. Comparer</Text>
        <Pressable
          onPress={compare}
          disabled={t.notes.length === 0 || t.recording}
          accessibilityRole="button"
          style={[styles.btn, { backgroundColor: '#15803d' }, (t.notes.length === 0 || t.recording) && { opacity: 0.4 }]}
        >
          <Text style={styles.btnText}>Original puis ma dernière prise</Text>
        </Pressable>
        {t.notes.length === 0 && <Text style={takeStyles.hint}>Enregistre une prise pour comparer.</Text>}
        <TakeList notes={t.notes} playingId={t.playingId} onPlay={t.play} onDelete={t.confirmDelete} />
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  card: { backgroundColor: '#fff', borderRadius: 12, padding: 16, gap: 8 },
  sentence: { fontSize: 26, fontWeight: '600' },
  tr: { fontSize: 16, color: '#555' },
  title: { fontWeight: '700', fontSize: 16 },
  chip: { paddingVertical: 8, paddingHorizontal: 16, borderRadius: 20, borderWidth: 1, borderColor: '#ccc' },
  chipOn: { backgroundColor: '#2563eb', borderColor: '#2563eb' },
  btn: { paddingVertical: 12, borderRadius: 8, alignItems: 'center' },
  btnText: { color: '#fff', fontWeight: '600' },
});
