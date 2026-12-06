import { Stack, useLocalSearchParams, useRouter } from 'expo-router';
import { useEffect, useState } from 'react';
import { Alert, Pressable, ScrollView, Text } from 'react-native';
import { VoiceNotes } from '../../src/components/VoiceNotes';
import { WordCard } from '../../src/components/WordCard';
import { removeWordWithNotes } from '../../src/services/voiceNotes';
import { useApp } from '../../src/context/AppContext';
import type { Word } from '../../src/types/word';

export default function WordDetail() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const { repo, files } = useApp();
  const router = useRouter();
  const [word, setWord] = useState<Word | null | undefined>(undefined);

  useEffect(() => {
    repo.getById(Number(id)).then(setWord);
  }, [repo, id]);

  if (word === undefined) return null;
  if (word === null) return <Text style={{ padding: 16 }}>Mot introuvable.</Text>;

  function confirmDelete() {
    Alert.alert('Supprimer ce mot ?', word!.term, [
      { text: 'Annuler', style: 'cancel' },
      {
        text: 'Supprimer',
        style: 'destructive',
        onPress: async () => { await removeWordWithNotes(repo, files, word!); router.back(); },
      },
    ]);
  }

  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 12 }}>
      <Stack.Screen options={{ title: word.term }} />
      <WordCard word={word} />
      <VoiceNotes word={word} />
      <Pressable onPress={confirmDelete} accessibilityRole="button" style={{ padding: 12, alignItems: 'center' }}>
        <Text style={{ color: '#b91c1c', fontWeight: '600' }}>Supprimer</Text>
      </Pressable>
    </ScrollView>
  );
}
