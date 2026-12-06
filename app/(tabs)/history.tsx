import { useFocusEffect, useRouter } from 'expo-router';
import { useCallback, useState } from 'react';
import { Alert, FlatList, Pressable, StyleSheet, Text, TextInput, View } from 'react-native';
import { useApp } from '../../src/context/AppContext';
import { removeWordWithNotes } from '../../src/services/voiceNotes';
import { getLanguage } from '../../src/lib/languages';
import type { Word } from '../../src/types/word';

export default function HistoryScreen() {
  const { repo, files } = useApp();
  const router = useRouter();
  const [query, setQuery] = useState('');
  const [words, setWords] = useState<Word[]>([]);

  const load = useCallback(() => {
    repo.list(query).then(setWords);
  }, [repo, query]);
  useFocusEffect(load);

  function confirmDelete(w: Word) {
    Alert.alert('Supprimer ce mot ?', w.term, [
      { text: 'Annuler', style: 'cancel' },
      { text: 'Supprimer', style: 'destructive', onPress: async () => { await removeWordWithNotes(repo, files, w); load(); } },
    ]);
  }

  return (
    <View style={{ flex: 1 }}>
      <TextInput value={query} onChangeText={setQuery} placeholder="Filtrer…" style={styles.input} />
      <FlatList
        data={words}
        keyExtractor={(w) => String(w.id)}
        ListEmptyComponent={
          <Text style={styles.empty}>
            {query ? 'Aucun résultat.' : 'Ton dictionnaire est vide. Cherche un premier mot !'}
          </Text>
        }
        renderItem={({ item }) => (
          <Pressable
            style={styles.row}
            onPress={() => router.push(`/word/${item.id}`)}
            onLongPress={() => confirmDelete(item)}
          >
            <Text style={[styles.term, getLanguage(item.language).rtl && { writingDirection: 'rtl' }]}>{item.term}</Text>
            <Text style={styles.tr}>{item.translation}</Text>
          </Pressable>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  input: { margin: 12, padding: 10, borderWidth: 1, borderColor: '#ccc', borderRadius: 8, backgroundColor: '#fff' },
  row: { paddingVertical: 12, paddingHorizontal: 16, borderBottomWidth: StyleSheet.hairlineWidth, borderColor: '#ccc' },
  term: { fontSize: 20 },
  tr: { color: '#555' },
  empty: { textAlign: 'center', marginTop: 40, color: '#666' },
});
