# Plan — Phase 4 : Shadowing

## 1. Données
1. Migration 4 : `ALTER TABLE voice_notes ADD COLUMN example_index INTEGER` + index (word_id, example_index).
2. Repository : filtrer `listVoiceNotes` sur NULL ; ajouter `addVoiceNote({exampleIndex?})`, `listShadowTakes`, `listShadowSentences(language, query)` (phrases + nombre de prises).
3. Service : `saveRecording` accepte `exampleIndex`.
4. Tests (séparation notes de mot / prises, cascade, comptage, migration sur base phase 3).

## 2. Logique partagée
1. Extraire un hook `useRecordingTakes` (permission, enregistrer/arrêter, lecture unique) de `VoiceNotes` pour le réutiliser.
2. Vérifier que `VoiceNotes` (phase 3) fonctionne toujours.

## 3. Interface
1. Onglet Shadowing : liste filtrable des phrases avec badge du nombre de prises.
2. Écran `shadow/[wordId]/[index]` : phrase, vitesse, écouter, enregistrer, « Comparer » (TTS puis prise), liste des prises (lecture/suppression).
3. États vides (aucun mot / aucune phrase).

## 4. Finition
1. README, accessibilité.
2. Checklist validation.md.
