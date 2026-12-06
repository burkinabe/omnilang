import { Pressable, StyleSheet, Text, View } from 'react-native';
import { fmtDate, fmtDuration } from '../hooks/useTakes';
import type { VoiceNote } from '../types/word';

export function RecordButton({ recording, onStart, onStop }: { recording: boolean; onStart: () => void; onStop: () => void }) {
  return (
    <Pressable
      onPress={recording ? onStop : onStart}
      accessibilityRole="button"
      style={[styles.btn, { backgroundColor: recording ? '#b91c1c' : '#2563eb' }]}
    >
      <Text style={styles.btnText}>{recording ? '■ Arrêter' : '● Enregistrer'}</Text>
    </Pressable>
  );
}

export function TakeList({
  notes,
  playingId,
  onPlay,
  onDelete,
}: {
  notes: VoiceNote[];
  playingId: number | null;
  onPlay: (n: VoiceNote) => void;
  onDelete: (n: VoiceNote) => void;
}) {
  return (
    <>
      {notes.map((n) => (
        <View key={n.id} style={styles.note}>
          <Pressable
            onPress={() => onPlay(n)}
            accessibilityRole="button"
            accessibilityLabel={playingId === n.id ? 'Arrêter la lecture' : 'Écouter la prise'}
            style={{ flex: 1 }}
          >
            <Text>
              {playingId === n.id ? '⏸' : '▶'} {fmtDate(n.createdAt)} · {fmtDuration(n.durationMs)}
            </Text>
          </Pressable>
          <Pressable onPress={() => onDelete(n)} accessibilityRole="button" accessibilityLabel="Supprimer la prise">
            <Text style={{ color: '#b91c1c' }}>Supprimer</Text>
          </Pressable>
        </View>
      ))}
    </>
  );
}

export const takeStyles = StyleSheet.create({
  actions: { flexDirection: 'row', gap: 8 },
  hint: { color: '#666' },
  err: { color: '#9b1c1c' },
});

const styles = StyleSheet.create({
  btn: { flex: 1, paddingVertical: 12, borderRadius: 8, alignItems: 'center' },
  btnText: { color: '#fff', fontWeight: '600' },
  note: { flexDirection: 'row', alignItems: 'center', paddingVertical: 8, borderTopWidth: StyleSheet.hairlineWidth, borderColor: '#ccc' },
});
