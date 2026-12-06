import { useFocusEffect, useRouter } from 'expo-router';
import { useCallback, useState } from 'react';
import { FlatList, Pressable, StyleSheet, Text, TextInput, View } from 'react-native';
import { useApp } from '../../src/context/AppContext';
import { getLanguage } from '../../src/lib/languages';
import type { ShadowSentence } from '../../src/types/word';

export default function ShadowingScreen() {
  const { repo, settings } = useApp();
  const router = useRouter();
  const [query, setQuery] = useState('');
  const [items, setItems] = useState<ShadowSentence[]>([]);
  const rtl = getLanguage(settings.targetLanguage).rtl;

  useFocusEffect(
    useCallback(() => {
      repo.listShadowSentences(settings.targetLanguage, query).then(setItems);
    }, [repo, settings.targetLanguage, query]),
  );

  return (
    <View style={{ flex: 1 }}>
      <TextInput value={query} onChangeText={setQuery} placeholder="Filtrer les phrases…" style={styles.input} />
      <FlatList
        data={items}
        keyExtractor={(s) => `${s.wordId}:${s.exampleIndex}`}
        ListEmptyComponent={
          <Text style={styles.empty}>
            {query ? 'Aucune phrase trouvée.' : 'Cherche d’abord des mots : leurs phrases d’exemple apparaîtront ici.'}
          </Text>
        }
        renderItem={({ item }) => (
          <Pressable
            style={styles.row}
            accessibilityRole="button"
            onPress={() => router.push(`/shadow/${item.wordId}/${item.exampleIndex}`)}
          >
            <View style={{ flex: 1 }}>
              <Text style={[styles.text, rtl && { writingDirection: 'rtl', textAlign: 'right' }]}>{item.text}</Text>
              <Text style={styles.tr}>{item.translation}</Text>
            </View>
            {item.takes > 0 && <Text style={styles.badge}>🎙 {item.takes}</Text>}
          </Pressable>
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  input: { margin: 12, padding: 10, borderWidth: 1, borderColor: '#ccc', borderRadius: 8, backgroundColor: '#fff' },
  row: { flexDirection: 'row', alignItems: 'center', paddingVertical: 12, paddingHorizontal: 16, borderBottomWidth: StyleSheet.hairlineWidth, borderColor: '#ccc' },
  text: { fontSize: 18 },
  tr: { color: '#555' },
  badge: { marginLeft: 8, color: '#2563eb', fontWeight: '600' },
  empty: { textAlign: 'center', marginTop: 40, color: '#666', paddingHorizontal: 24 },
});
