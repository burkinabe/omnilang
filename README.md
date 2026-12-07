# Omnilang

Application mobile (Flutter) pour apprendre une langue parlée : chaque mot cherché devient une fiche (traduction, contexte, exemples) conservée localement, à réviser et à pratiquer à l'oral. Voir `specs/`.

## Lancer

```powershell
flutter pub get
flutter run -d <id-appareil>
```

## Clé API

Dans l'app : Réglages → « Fournisseur IA », choisis **Gemini** ou **Claude**, puis colle ta clé. Chaque fournisseur garde sa propre clé, stockée dans le stockage sécurisé du téléphone ; l'app appelle l'API directement, aucun serveur n'est nécessaire.

- **Gemini** (palier gratuit, sans carte bancaire) : crée une clé sur https://aistudio.google.com (« Get API key »). Modèle utilisé : `gemini-3.5-flash-lite`. Sur le palier gratuit, Google peut utiliser les requêtes pour améliorer ses produits.
- **Claude** (payant, crédit API requis, distinct d'un abonnement Claude) : clé de la Console Anthropic, idéalement dédiée avec une limite de dépense. Modèle : `claude-haiku-5-5`. Si l'API indique que la clé n'est pas liée à un espace de travail, renseigne son ID (`wrkspc_…`) dans le champ prévu.

Seule la recherche d'un nouveau mot utilise l'IA ; le reste de l'app fonctionne hors-ligne.

## Qualité
- `flutter analyze`
- `flutter test`

L'ancienne version React Native est conservée dans la branche `legacy-react-native`.
