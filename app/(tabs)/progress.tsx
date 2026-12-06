import { useFocusEffect, useRouter } from 'expo-router';
import { useCallback, useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { useApp } from '../../src/context/AppContext';
import type { Stats } from '../../src/lib/stats';

const DAYS = ['D', 'L', 'M', 'M', 'J', 'V', 'S'];

function Tile({ label, value }: { label: string; value: string }) {
  return (
    <View style={styles.tile}>
      <Text style={styles.value}>{value}</Text>
      <Text style={styles.label}>{label}</Text>
    </View>
  );
}

export default function ProgressScreen() {
  const { repo } = useApp();
  const router = useRouter();
  const [stats, setStats] = useState<Stats | null>(null);

  useFocusEffect(
    useCallback(() => {
      repo.getStats().then(setStats);
    }, [repo]),
  );

  if (!stats) return null;
  const max = Math.max(1, ...stats.last7Days.map((d) => d.count));
  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 16 }}>
      <View style={styles.grid}>
        <Tile label="Série (jours)" value={`🔥 ${stats.streak}`} />
        <Tile label="Mots" value={String(stats.totalWords)} />
        <Tile label="Maîtrisés" value={String(stats.mastered)} />
        <Tile label="Réussite" value={stats.successRate === null ? '—' : `${Math.round(stats.successRate * 100)} %`} />
      </View>

      <View style={styles.card}>
        <Text style={styles.title}>Révisions, 7 derniers jours</Text>
        <View style={styles.bars} accessibilityRole="image" accessibilityLabel="Révisions des 7 derniers jours">
          {stats.last7Days.map((d) => (
            <View key={d.day} style={styles.barCol}>
              <Text style={styles.barCount}>{d.count}</Text>
              <View style={[styles.bar, { height: 8 + (d.count / max) * 80 }]} />
              <Text style={styles.barDay}>{DAYS[new Date(`${d.day}T12:00:00`).getDay()]}</Text>
            </View>
          ))}
        </View>
        <Text style={styles.hint}>{stats.totalReviews} révision(s) au total. Mot maîtrisé : prochain rappel dans 21 jours ou plus.</Text>
      </View>

      <Pressable onPress={() => router.push('/quiz')} accessibilityRole="button" style={styles.quiz}>
        <Text style={styles.quizText}>Lancer un quiz</Text>
      </Pressable>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  grid: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  tile: { flexBasis: '48%', flexGrow: 1, backgroundColor: '#fff', borderRadius: 12, padding: 16, alignItems: 'center' },
  value: { fontSize: 28, fontWeight: '700' },
  label: { color: '#666' },
  card: { backgroundColor: '#fff', borderRadius: 12, padding: 16, gap: 8 },
  title: { fontWeight: '700', fontSize: 16 },
  bars: { flexDirection: 'row', alignItems: 'flex-end', justifyContent: 'space-between', height: 130 },
  barCol: { flex: 1, alignItems: 'center', justifyContent: 'flex-end', gap: 2 },
  bar: { width: 18, backgroundColor: '#2563eb', borderRadius: 4 },
  barCount: { fontSize: 12, color: '#444' },
  barDay: { fontSize: 12, color: '#666' },
  hint: { color: '#666', fontSize: 12 },
  quiz: { backgroundColor: '#2563eb', padding: 14, borderRadius: 8, alignItems: 'center' },
  quizText: { color: '#fff', fontWeight: '600', fontSize: 16 },
});
