# Tech stack

L'app a d'abord été écrite en React Native / Expo (conservée dans la branche `legacy-react-native`), puis portée en **Flutter** car la chaîne Expo/Android posait trop de problèmes sur Windows. Les specs fonctionnelles (mission, roadmap, phases) restent valables.

- **Mobile** : Flutter (Dart), Android en priorité, `package:material_ui` (Material 3), `provider` pour l'état, navigation par `NavigationBar` + `Navigator`.
- **Stockage local** : `sqflite` (SQLite), migrations versionnées ; fichiers audio dans le dossier privé de l'app (`path_provider`).
- **Audio** : `record` (enregistrement m4a), `just_audio` (lecture), `flutter_tts` (prononciation / TTS, vitesse réglable).
- **Notifications** : `flutter_local_notifications` + `timezone` (rappels locaux de révision).
- **IA de recherche de mots** : API Gemini (palier gratuit) ou Claude, au choix dans les Réglages, appelée directement par l'app (`http`) avec la clé de l'utilisateur, saisie dans les Réglages et stockée avec `flutter_secure_storage` (app à usage personnel ; si l'app est un jour distribuée, il faudra un backend proxy). Sortie JSON validée.
- **Algorithme de révision** : répétition espacée type SM-2 (code Dart pur, testable).
- **Sauvegarde** : export/import JSON via `share_plus` et `file_picker`.
- **Tests** : `flutter_test`, `sqflite_common_ffi` (SQLite en mémoire), `http/testing` (MockClient) ; `flutter analyze`.
- **Git** : branches par phase, specs dans `specs/`.
