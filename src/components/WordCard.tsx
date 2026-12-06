import * as Speech from 'expo-speech';
import { Pressable, StyleSheet, Text, View } from 'react-native';
import { getLanguage } from '../lib/languages';
import type { Word } from '../types/word';

export function WordCard({ word }: { word: Word }) {
  const lang = getLanguage(word.language);
  const rtl = lang.rtl ? ({ writingDirection: 'rtl', textAlign: 'right' } as const) : null;
  return (
    <View style={styles.card}>
      <View style={styles.row}>
        <Text style={[styles.term, rtl, { flex: 1 }]} accessibilityLanguage={lang.code}>{word.term}</Text>
        <Pressable
          accessibilityRole="button"
          accessibilityLabel="Écouter la prononciation"
          onPress={() => Speech.speak(word.term, { language: lang.ttsLocale })}
          style={styles.speak}
        >
          <Text style={styles.speakText}>🔊</Text>
        </Pressable>
      </View>
      {word.transliteration ? <Text style={styles.translit}>{word.transliteration}</Text> : null}
      <Text style={styles.translation}>{word.translation}</Text>
      <Text style={styles.label}>Contexte</Text>
      <Text style={styles.body}>{word.context}</Text>
      <Text style={styles.label}>Exemples</Text>
      {word.examples.map((e, i) => (
        <View key={i} style={styles.example}>
          <Text style={[styles.exText, rtl]}>{e.text}</Text>
          <Text style={styles.exTr}>{e.translation}</Text>
        </View>
      ))}
    </View>
  );
}

const styles = StyleSheet.create({
  card: { backgroundColor: '#fff', borderRadius: 12, padding: 16, gap: 4 },
  row: { flexDirection: 'row', alignItems: 'center' },
  term: { fontSize: 32, fontWeight: '600' },
  speak: { padding: 8 },
  speakText: { fontSize: 24 },
  translit: { color: '#666', fontStyle: 'italic' },
  translation: { fontSize: 20, marginTop: 4 },
  label: { marginTop: 12, fontWeight: '700', color: '#444' },
  body: { fontSize: 16 },
  example: { marginTop: 6, gap: 2 },
  exText: { fontSize: 18 },
  exTr: { color: '#555' },
});
