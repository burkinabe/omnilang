# Plan — Phase 2 : Révision espacée + rappels

## 1. Algorithme SM-2
1. `src/lib/sm2.ts` : fonction pure `schedule(state, grade, now)` → nouvel `{ease, interval, dueAt}`.
2. Tests unitaires (progression 1 → 6 → ×ease, plancher d'ease 1.3, échec remet à 1 jour).

## 2. Données
1. Migration 2 : backfill `due_at`, index `idx_words_due`.
2. Repository : `countDue(now)`, `listDue(now, limit)`, `recordReview(id, grade, now)`.
3. Réglages : `reminderEnabled`, `reminderHour`, `reminderMinute`.
4. Tests du repository (ordre des dus, mise à jour après notation).

## 3. Écran Révision
1. Onglet « Révision » avec compteur et bouton Commencer.
2. Session : file de 20 max, carte recto/verso, 4 boutons de note, cartes « À revoir » réinjectées.
3. Écran de fin (nombre révisé, prochaine échéance) ; état vide « rien à réviser ».

## 4. Rappels
1. Service `reminders.ts` : demande de permission, planification quotidienne, annulation.
2. Réglages : interrupteur + sélecteur d'heure ; replanification aux événements prévus.
3. Tests du service avec expo-notifications mocké.

## 5. Finition
1. README, accessibilité des boutons de note.
2. Passage de la checklist validation.md.
