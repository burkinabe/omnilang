import * as Speech from 'expo-speech';
import { useFocusEffect } from 'expo-router';
import { useCallback, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { WordCard } from '../../src/components/WordCard';
import { useApp } from '../../src/context/AppContext';
import { getLanguage } from '../../src/lib/languages';
import { answer, createSession, currentCard, SESSION_SIZE, type ReviewSession } from '../../src/lib/reviewSession';
import type { Grade } from '../../src/lib/sm2';

const GRADES: { grade: Grade; label: string; color: string }[] = [
  { grade: 'again', label: 'À revoir', color: '#b91c1c' },
  { grade: 'hard', label: 'Difficile', color: '#c2410c' },
  { grade: 'good', label: 'Bien', color: '#15803d' },
  { grade: 'easy', label: 'Facile', color: '#2563eb' },
];

export default function ReviewScreen() {
  const { repo, refreshReminders } = useApp();
  const [dueCount, setDueCount] = useState(0);
  const [session, setSession] = useState<ReviewSession | null>(null);
  const [flipped, setFlipped] = useState(false);
  const [finished, setFinished] = useState<number | null>(null);

  useFocusEffect(
    useCallback(() => {
      repo.countDueNow().then(setDueCount);
    }, [repo]),
  );

  async function start() {
    const words = await repo.listDue(Date.now(), SESSION_SIZE);
    setSession(createSession(words));
    setFlipped(false);
    setFinished(null);
  }

  async function grade(g: Grade) {
    if (!session) return;
    const card = currentCard(session);
    if (!card) return;
    await repo.recordReview(card.id, g);
    const next = answer(session, g);
    setFlipped(false);
    if (currentCard(next)) {
      setSession(next);
    } else {
      setSession(null);
      setFinished(next.reviewed);
      setDueCount(await repo.countDueNow());
      refreshReminders();
    }
  }

  const card = session ? currentCard(session) : null;

  if (session && card) {
    const lang = getLanguage(card.language);
    return (
      <ScrollView contentContainerStyle={styles.container}>
        <Text style={styles.hint}>{session.queue.length} carte(s) restante(s)</Text>
        {flipped ? (
          <WordCard word={card} />
        ) : (
          <Pressable
            style={styles.front}
            onPress={() => setFlipped(true)}
            accessibilityRole="button"
            accessibilityLabel={`Retourner la carte ${card.term}`}
          >
            <Text style={[styles.term, lang.rtl && { writingDirection: 'rtl' }]}>{card.term}</Text>
            <Pressable onPress={() => Speech.speak(card.term, { language: lang.ttsLocale })} accessibilityLabel="Écouter">
              <Text style={{ fontSize: 28 }}>🔊</Text>
            </Pressable>
            <Text style={styles.hint}>Touche pour retourner</Text>
          </Pressable>
        )}
        {flipped && (
          <View style={styles.grades}>
            {GRADES.map((g) => (
              <Pressable
                key={g.grade}
                onPress={() => grade(g.grade)}
                accessibilityRole="button"
                style={[styles.gradeBtn, { backgroundColor: g.color }]}
              >
                <Text style={styles.gradeText}>{g.label}</Text>
              </Pressable>
            ))}
          </View>
        )}
      </ScrollView>
    );
  }

  return (
    <View style={[styles.container, { alignItems: 'center', marginTop: 40 }]}>
      {finished !== null && <Text style={styles.big}>Session terminée : {finished} mot(s) révisé(s) ✓</Text>}
      {dueCount === 0 ? (
        <Text style={styles.hint}>Rien à réviser pour le moment.</Text>
      ) : (
        <>
          <Text style={styles.big}>{dueCount} mot(s) à réviser</Text>
          <Pressable onPress={start} style={styles.start} accessibilityRole="button">
            <Text style={styles.gradeText}>Commencer ({Math.min(dueCount, SESSION_SIZE)})</Text>
          </Pressable>
        </>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  container: { padding: 16, gap: 12 },
  hint: { color: '#666', textAlign: 'center' },
  big: { fontSize: 22, fontWeight: '600', textAlign: 'center' },
  start: { backgroundColor: '#2563eb', paddingVertical: 14, paddingHorizontal: 28, borderRadius: 8 },
  front: { backgroundColor: '#fff', borderRadius: 12, padding: 32, alignItems: 'center', gap: 16 },
  term: { fontSize: 40, fontWeight: '600' },
  grades: { flexDirection: 'row', gap: 8 },
  gradeBtn: { flex: 1, paddingVertical: 14, borderRadius: 8, alignItems: 'center' },
  gradeText: { color: '#fff', fontWeight: '600' },
});
