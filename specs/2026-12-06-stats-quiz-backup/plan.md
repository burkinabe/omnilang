# Plan — Phase 5 : Statistiques, quiz, mot du jour, import/export

## 1. Données et statistiques
1. Migration 5 : table `review_log` + index (reviewed_at).
2. `recordReview` écrit dans `review_log` (même transaction logique).
3. Module pur `src/lib/stats.ts` : séries, révisions par jour (7 jours), taux de réussite, maîtrisés.
4. Repository : `getStats(now)`, tests (fuseau local, série valable hier, série rompue).

## 2. Mot du jour
1. Fonction pure `wordOfTheDay(words, date)` déterministe ; tests.
2. Bandeau sur l'onglet Recherche.

## 3. Quiz
1. Module pur `src/lib/quiz.ts` : génération de 10 questions, 4 choix sans doublons ; RNG injectable ; tests.
2. Écran Quiz : question, retour immédiat juste/faux, score final, erreurs.
3. Cas < 4 mots.

## 4. Export / import
1. `src/services/backup.ts` : `buildExport`, `validateBackup`, `importBackup` (fusion transactionnelle) ; tests (aller-retour, doublons, fichier invalide, version inconnue, réglages intacts).
2. Intégration expo-file-system + expo-sharing + expo-document-picker dans Réglages ; messages de succès/erreur (nombre de mots ajoutés/ignorés).

## 5. Interface Progrès
1. Onglet Progrès : cartes de chiffres, barres des 7 jours, série, bouton Quiz.

## 6. Finition
1. README, checklist validation.md.
