import { Pressable, ScrollView, StyleSheet, Text, View } from 'react-native';
import { useApp } from '../../src/context/AppContext';
import { LANGUAGES } from '../../src/lib/languages';

function Picker({ title, value, onChange }: { title: string; value: string; onChange: (c: string) => void }) {
  return (
    <View style={{ gap: 8 }}>
      <Text style={styles.title}>{title}</Text>
      <View style={styles.chips}>
        {LANGUAGES.map((l) => (
          <Pressable
            key={l.code}
            onPress={() => onChange(l.code)}
            accessibilityRole="radio"
            accessibilityState={{ selected: value === l.code }}
            style={[styles.chip, value === l.code && styles.chipOn]}
          >
            <Text style={value === l.code && { color: '#fff' }}>{l.name}</Text>
          </Pressable>
        ))}
      </View>
    </View>
  );
}

export default function SettingsScreen() {
  const { settings, updateSettings } = useApp();
  return (
    <ScrollView contentContainerStyle={{ padding: 16, gap: 24 }}>
      <Picker
        title="Langue que j'apprends"
        value={settings.targetLanguage}
        onChange={(targetLanguage) => updateSettings({ ...settings, targetLanguage })}
      />
      <Picker
        title="Langue de traduction"
        value={settings.translationLanguage}
        onChange={(translationLanguage) => updateSettings({ ...settings, translationLanguage })}
      />
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  title: { fontWeight: '700', fontSize: 16 },
  chips: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  chip: { paddingVertical: 8, paddingHorizontal: 14, borderRadius: 20, borderWidth: 1, borderColor: '#ccc', backgroundColor: '#fff' },
  chipOn: { backgroundColor: '#2563eb', borderColor: '#2563eb' },
});
