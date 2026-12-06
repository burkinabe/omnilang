# Tech stack

- **Mobile** : React Native + Expo (SDK courant), TypeScript strict, Expo Router.
- **Stockage local** : expo-sqlite (dictionnaire, révisions), fichiers audio via expo-file-system.
- **Audio** : expo-audio (enregistrement/lecture), expo-speech pour la prononciation (TTS).
- **Notifications** : expo-notifications (rappels locaux de révision).
- **IA de recherche de mots** : API Claude, appelée via un petit backend proxy (la clé API ne doit jamais être embarquée dans l'app). Sortie JSON structurée.
- **Algorithme de révision** : répétition espacée type SM-2 (module pur, testable).
- **Tests** : Jest + React Native Testing Library ; ESLint + Prettier.
- **Git** : branches par phase, specs dans `specs/`.
