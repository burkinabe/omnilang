import Constants from 'expo-constants';
import { useFocusEffect, useRouter } from 'expo-router';
import { useCallback, useState } from 'react';
import { ActivityIndicator, Pressable, ScrollView, StyleSheet, Text, TextInput, View } from 'react-native';
import { WordCard } from '../../src/components/WordCard';
import { useApp } from '../../src/context/AppContext';
import { getLanguage } from '../../src/lib/languages';
import { wordOfTheDay } from '../../src/lib/wordOfTheDay';
import { searchWord } from '../../src/services/dictionary';
import { lookupWord } from '../../src/services/lookup';
import type { Word } from '../../src/types/word';

const API_URL =
  process.env.EXPO_PUBLIC_API_URL ??
  (Constants.expoConfig?.extra?.apiUrl as string | undefined) ??
  'http://10.0.2.2:8787';

export default function SearchScreen() {
  const { repo, settings } = useApp();
  const [term, setTerm] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<{ word: Word; fromCache: boolean } | null>(null);
  const lang = getLanguage(settings.targetLanguage);
  const router = useRouter();
  const [daily, setDaily] = useState<Word | null>(null);
  useFocusEffect(
    useCallback(() => {
      repo.listByLanguage(settings.targetLanguage).then((ws) => setDaily(wordOfTheDay(ws, new Date())));
    }, [repo, settings.targetLanguage]),
  );

  async function submit() {
    if (!term.trim() || loading) return;
    setLoading(true);
    setError(null);
    try {
      setResult(await searchWord(term, settings, repo, (req) => lookupWord(req, { baseUrl: API_URL })));
    } catch (e) {
      setResult(null);
      setError(e instanceof Error ? e.message : 'Erreur inconnue');
    } finally {
      setLoading(false);
    }
  }

  return (
    <ScrollView contentContainerStyle={styles.container} keyboardShouldPersistTaps="handled">
      {daily && (
        <Pressable
          onPress={() => router.push(`/word/${daily.id}`)}
          accessibilityRole="button"
          accessibilityLabel={`Mot du jour : ${daily.term}, ${daily.translation}`}
          style={styles.daily}
        >
          <Text style={styles.dailyLabel}>Mot du jour</Text>
          <Text style={[styles.dailyTerm, lang.rtl && { writingDirection: 'rtl' }]}>{daily.term}</Text>
          <Text style={{ color: '#444' }}>{daily.translation}</Text>
        </Pressable>
      )}
      <Text style={styles.hint}>
        {lang.name} → {getLanguage(settings.translationLanguage).name}
      </Text>
      <TextInput
        value={term}
        onChangeText={setTerm}
        onSubmitEditing={submit}
        placeholder="Un mot ou une expression…"
        style={[styles.input, lang.rtl && { textAlign: 'right', writingDirection: 'rtl' }]}
        returnKeyType="search"
        autoCapitalize="none"
        autoCorrect={false}
      />
      <Pressable
        onPress={submit}
        disabled={loading || !term.trim()}
        style={[styles.button, (loading || !term.trim()) && { opacity: 0.5 }]}
        accessibilityRole="button"
      >
        <Text style={styles.buttonText}>Rechercher</Text>
      </Pressable>
      {loading && <ActivityIndicator style={{ marginTop: 16 }} />}
      {error && (
        <View style={styles.error} accessibilityRole="alert">
          <Text style={{ color: '#9b1c1c' }}>{error}</Text>
          <Text style={{ color: '#9b1c1c' }}>Rien n’a été sauvegardé. Réessaie.</Text>
        </View>
      )}
      {result && (
        <View style={{ marginTop: 16, gap: 8 }}>
          <Text style={styles.hint}>
            {result.fromCache ? 'Déjà dans ton dictionnaire' : 'Ajouté à ton dictionnaire ✓'}
          </Text>
          <WordCard word={result.word} />
        </View>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  container: { padding: 16, gap: 8 },
  hint: { color: '#666' },
  daily: { backgroundColor: '#eef2ff', borderRadius: 12, padding: 12, gap: 2 },
  dailyLabel: { color: '#4338ca', fontWeight: '700', fontSize: 12 },
  dailyTerm: { fontSize: 22, fontWeight: '600' },
  input: { borderWidth: 1, borderColor: '#ccc', borderRadius: 8, padding: 12, fontSize: 20, backgroundColor: '#fff' },
  button: { backgroundColor: '#2563eb', padding: 14, borderRadius: 8, alignItems: 'center' },
  buttonText: { color: '#fff', fontWeight: '600', fontSize: 16 },
  error: { backgroundColor: '#fde8e8', padding: 12, borderRadius: 8, marginTop: 8 },
});
