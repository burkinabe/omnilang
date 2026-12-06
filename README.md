# Omnilang

Application mobile (Expo / React Native) pour apprendre une langue parlée : chaque mot cherché devient une fiche (traduction, contexte, exemples) conservée localement. Voir `specs/`.

## Lancer

```powershell
npm install
$env:ANTHROPIC_API_KEY = "sk-ant-..."   # clé côté proxy uniquement
npm run proxy                            # http://localhost:8787
$env:EXPO_PUBLIC_API_URL = "http://<IP-de-ton-PC>:8787"   # émulateur Android : http://10.0.2.2:8787 (défaut)
npm start
```

Le proxy (`server/index.mjs`) garde la clé API hors de l'application.

## Scripts
- `npm test` — tests Jest (Node ≥ 22 requis : `node:sqlite` sert de base de test)
- `npm run lint` / `npm run typecheck`

## Notes vocales
Sur la fiche d'un mot, « Mes prises » permet d'enregistrer, réécouter et supprimer des notes (m4a, stockées dans le dossier privé de l'app). Le micro est demandé au premier enregistrement.

## Shadowing
L'onglet « Shadowing » liste les phrases d'exemple de ton dictionnaire. Pour chacune : écouter l'original (voix de synthèse, vitesse 0,6× à 1×), enregistrer ta répétition, puis « Comparer » (original puis ta dernière prise). Les prises sont conservées par phrase.

## Progrès, quiz, sauvegarde
- Onglet « Progrès » : mots, maîtrisés (rappel ≥ 21 jours), réussite, série de jours, révisions des 7 derniers jours, et bouton « Lancer un quiz » (10 questions, 4 choix ; au moins 4 mots).
- Le mot du jour s'affiche en haut de l'onglet Recherche.
- Réglages → Sauvegarde : exporter en JSON (feuille de partage) ou importer un fichier. L'import fusionne sans écraser les mots existants ; l'audio n'est pas inclus.
