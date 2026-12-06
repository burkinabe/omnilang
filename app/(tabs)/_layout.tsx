import { Tabs } from 'expo-router';

export default function TabsLayout() {
  return (
    <Tabs>
      <Tabs.Screen name="index" options={{ title: 'Recherche' }} />
      <Tabs.Screen name="review" options={{ title: 'Révision' }} />
      <Tabs.Screen name="shadowing" options={{ title: 'Shadowing' }} />
      <Tabs.Screen name="history" options={{ title: 'Historique' }} />
      <Tabs.Screen name="progress" options={{ title: 'Progrès' }} />
      <Tabs.Screen name="settings" options={{ title: 'Réglages' }} />
    </Tabs>
  );
}
