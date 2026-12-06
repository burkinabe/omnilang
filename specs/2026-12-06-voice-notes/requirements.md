# Requirements — Phase 3 : Notes vocales

## Scope
- Depuis la fiche d'un mot : section **Mes prises** listant les notes vocales (plus récente d'abord, avec date et durée).
- **Enregistrer** (démarrer/arrêter), **écouter**, **supprimer** une note ; plusieurs notes par mot.
- **Comparer au TTS** : bouton pour réécouter le mot via TTS avant/après sa propre prise.
- Permission micro demandée au premier enregistrement ; refus géré avec un message clair.

## Hors scope
Shadowing (phase 4), renommage, limite de durée, export, transcription/évaluation de prononciation.

## Décisions
- Audio via **expo-audio** (enregistrement + lecture), format m4a haute qualité.
- Fichiers dans le stockage privé de l'app (`documentDirectory/voice-notes/`), référencés en SQLite (table `voice_notes` : id, word_id, uri relatif, duration_ms, created_at, FK `ON DELETE CASCADE`).
- Supprimer un mot supprime ses notes **et** leurs fichiers.
- Un seul son à la fois : lancer une lecture/enregistrement arrête l'autre.
- Logique fichiers/BD derrière une interface `AudioFiles` (mockable en test).

## Contexte
mission.md : « notes vocales et shadowing » pour pratiquer à l'oral ; tech-stack.md : audio via expo.
