# Plan — Phase 3 : Notes vocales

## 1. Données
1. Migration 3 : table `voice_notes` (FK cascade ; `PRAGMA foreign_keys = ON` à l'ouverture).
2. Repository : `addVoiceNote`, `listVoiceNotes(wordId)`, `deleteVoiceNote`.
3. Tests (cascade à la suppression d'un mot, tri, suppression).

## 2. Service de notes vocales
1. Interface `AudioFiles` (déplacer/supprimer fichiers) + implémentation expo-file-system.
2. `voiceNotes.ts` : `saveRecording`, `removeNote`, `removeWordWithNotes` (efface les fichiers puis la ligne).
3. Tests avec faux `AudioFiles` (fichiers supprimés avec le mot).

## 3. Interface
1. Hook `useRecorder` (permission, start/stop, durée) basé sur expo-audio.
2. Composant `VoiceNotes` dans la fiche : bouton enregistrer, liste, lecture, suppression, bouton TTS.
3. Une seule lecture/enregistrement à la fois ; états d'erreur (permission refusée).
4. Brancher la suppression de mot (fiche + historique) sur `removeWordWithNotes`.

## 4. Finition
1. Plugin expo-audio (texte permission micro), README.
2. Checklist validation.md.
