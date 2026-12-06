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
