import { Stack, useRouter } from 'expo-router';
import { useEffect, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { useApp } from '../src/context/AppContext';
import { getLanguage } from '../src/lib/languages';
import { generateQuiz, QuizError, type QuizQuestion } from '../src/lib/quiz';

export default function QuizScreen() {
  const { repo, settings } = useApp();
  const router = useRouter();
  const [questions, setQuestions] = useState<QuizQuestion[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [i, setI] = useState(0);
  const [picked, setPicked] = useState<number | null>(null);
  const [wrong, setWrong] = useState<QuizQuestion[]>([]);
  const rtl = getLanguage(settings.targetLanguage).rtl;

  const [round, setRound] = useState(0);

  useEffect(() => {
    repo.listByLanguage(settings.targetLanguage).then((words) => {
      try {
        setQuestions(generateQuiz(words));
        setError(null);
      } catch (e) {
        setError(e instanceof QuizError ? e.message : 'Erreur inattendue');
      }
    });
  }, [repo, settings.targetLanguage, round]);

  function load() {
    setI(0);
    setPicked(null);
    setWrong([]);
    setRound((r) => r + 1);
  }

  if (error) {
    return (
      <View style={{ padding: 16, gap: 12 }}>
        <Stack.Screen options={{ title: 'Quiz' }} />
        <Text accessibilityRole="alert">{error}</Text>
        <Pressable onPress={() => router.back()} accessibilityRole="button">
          <Text style={{ color: '#2563eb' }}>Retour</Text>
        </Pressable>
      </View>
    );
  }
  if (!questions) return null;

  if (i >= questions.length) {
    const score = questions.length - wrong.length;
    return (
      <ScrollView contentContainerStyle={{ padding: 16, gap: 12 }}>
        <Stack.Screen options={{ title: 'Résultat' }} />
        <Text style={styles.big}>
          Score : {score} / {questions.length}
        </Text>
        {wrong.length > 0 && <Text style={styles.title}>À retravailler</Text>}
        {wrong.map((q) => (
          <View key={q.word.id} style={styles.card}>
            <Text style={[styles.term, rtl && { writingDirection: 'rtl', textAlign: 'right' }]}>{q.word.term}</Text>
            <Text>{q.word.translation}</Text>
          </View>
        ))}
        <Pressable onPress={load} accessibilityRole="button" style={styles.primary}>
          <Text style={styles.primaryText}>Rejouer</Text>
        </Pressable>
        <Pressable onPress={() => router.back()} accessibilityRole="button" style={{ alignItems: 'center', padding: 8 }}>
          <Text style={{ color: '#2563eb' }}>Terminer</Text>
        </Pressable>
      </ScrollView>
    );
  }

  const q = questions[i];
  function choose(idx: number) {
    if (picked !== null) return;
    setPicked(idx);
    if (idx !== q.answerIndex) setWrong((w) => [...w, q]);
  }
  function next() {
    setPicked(null);
    setI(i + 1);
  }

  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 12 }}>
      <Stack.Screen options={{ title: `Question ${i + 1} / ${questions.length}` }} />
      <View style={styles.card}>
        <Text style={[styles.term, rtl && { writingDirection: 'rtl', textAlign: 'center' }, { textAlign: 'center' }]}>
          {q.word.term}
        </Text>
        {q.word.transliteration ? <Text style={{ textAlign: 'center', color: '#666' }}>{q.word.transliteration}</Text> : null}
      </View>
      {q.choices.map((c, idx) => {
        const isAnswer = idx === q.answerIndex;
        const bg = picked === null ? '#fff' : isAnswer ? '#bbf7d0' : picked === idx ? '#fecaca' : '#fff';
        return (
          <Pressable
            key={idx}
            onPress={() => choose(idx)}
            accessibilityRole="button"
            accessibilityState={{ disabled: picked !== null }}
            style={[styles.choice, { backgroundColor: bg }]}
          >
            <Text style={{ fontSize: 16 }}>{c}</Text>
          </Pressable>
        );
      })}
      {picked !== null && (
        <Pressable onPress={next} accessibilityRole="button" style={styles.primary}>
          <Text style={styles.primaryText}>{i + 1 === questions.length ? 'Voir le score' : 'Suivant'}</Text>
        </Pressable>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  card: { backgroundColor: '#fff', borderRadius: 12, padding: 16, gap: 4 },
  term: { fontSize: 36, fontWeight: '600' },
  big: { fontSize: 28, fontWeight: '700', textAlign: 'center' },
  title: { fontWeight: '700', fontSize: 16 },
  choice: { borderWidth: 1, borderColor: '#ccc', borderRadius: 8, padding: 14 },
  primary: { backgroundColor: '#2563eb', padding: 14, borderRadius: 8, alignItems: 'center' },
  primaryText: { color: '#fff', fontWeight: '600' },
});
