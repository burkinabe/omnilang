import DateTimePicker from '@react-native-community/datetimepicker';
import { useState } from 'react';
import { Pressable, ScrollView, StyleSheet, Switch, Text, View } from 'react-native';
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
  const { settings, updateSettings, reminder, updateReminder } = useApp();
  const [denied, setDenied] = useState(false);
  const [showPicker, setShowPicker] = useState(false);
  const time = new Date();
  time.setHours(reminder.hour, reminder.minute, 0, 0);
  const label = `${String(reminder.hour).padStart(2, '0')}:${String(reminder.minute).padStart(2, '0')}`;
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
      <View style={{ gap: 8 }}>
        <Text style={styles.title}>Rappel de révision</Text>
        <View style={styles.line}>
          <Text>Rappel quotidien</Text>
          <Switch
            value={reminder.enabled}
            onValueChange={async (enabled) => setDenied(await updateReminder({ ...reminder, enabled }))}
            accessibilityLabel="Activer le rappel quotidien"
          />
        </View>
        {denied && (
          <Text style={{ color: '#9b1c1c' }}>
            Notifications refusées : autorise-les dans les réglages du téléphone pour recevoir les rappels.
          </Text>
        )}
        <View style={styles.line}>
          <Text>Heure</Text>
          <Pressable onPress={() => setShowPicker(true)} style={styles.chip} accessibilityRole="button">
            <Text>{label}</Text>
          </Pressable>
        </View>
        {showPicker && (
          <DateTimePicker
            value={time}
            mode="time"
            is24Hour
            onChange={(_e, d) => {
              setShowPicker(false);
              if (d) updateReminder({ ...reminder, hour: d.getHours(), minute: d.getMinutes() });
            }}
          />
        )}
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  line: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  title: { fontWeight: '700', fontSize: 16 },
  chips: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  chip: { paddingVertical: 8, paddingHorizontal: 14, borderRadius: 20, borderWidth: 1, borderColor: '#ccc', backgroundColor: '#fff' },
  chipOn: { backgroundColor: '#2563eb', borderColor: '#2563eb' },
});
