# Omnilang

Application mobile (Flutter) pour apprendre une langue parlée : chaque mot cherché devient une fiche (traduction, contexte, exemples) conservée localement, à réviser et à pratiquer à l'oral. Voir `specs/`.

## Lancer

```powershell
flutter pub get
flutter run -d <id-appareil>
```

Dans l'app : Réglages → « Clé API Claude », colle ta clé (idéalement une clé dédiée avec une limite de dépense). Elle est stockée dans le stockage sécurisé du téléphone et l'app appelle l'API directement : aucun serveur n'est nécessaire.

## Qualité
- `flutter analyze`
- `flutter test`

L'ancienne version React Native est conservée dans la branche `legacy-react-native`.
