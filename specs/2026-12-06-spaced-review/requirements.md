# Requirements — Phase 2 : Révision espacée + rappels

## Scope
- Nouvel onglet **Révision** avec compteur de mots dus ; session de **20 cartes max** (constante réglable).
- Carte à retourner : on voit le mot (+ audio), on se rappelle, on retourne la fiche, on note **À revoir / Difficile / Bien / Facile**.
- Ordonnancement **SM-2** : module pur `src/lib/sm2.ts` (ease, interval en jours, due_at).
- Un mot nouvellement ajouté est dû immédiatement (`due_at = created_at`).
- **Rappel quotidien** : une notification locale à l'heure choisie (Réglages), planifiée uniquement s'il reste des mots dus ou à venir ; permission demandée à l'activation.
- Réglages : activer/désactiver le rappel, heure.

## Hors scope
Notes vocales, shadowing, statistiques/séries, sync, rappel par mot.

## Décisions
- Utilise les champs réservés en phase 1 : `last_reviewed_at`, `ease`, `interval`, `due_at` (migration 2 : backfill `due_at = created_at` pour les mots existants, + index sur `due_at`).
- « À revoir » (qualité < 3) remet `interval = 1 jour`, et la carte reste dans la session courante jusqu'à réussite.
- Notification : expo-notifications ; une notification ponctuelle pour chacun des 3 prochains jours à l'heure choisie, planifiée seulement si des mots seront dus à ce moment (un déclencheur quotidien répétitif ne peut pas savoir s'il y a des mots dus). Si l'app n'est pas ouverte pendant plus de 3 jours, les rappels s'arrêtent ; replanifiée à chaque fin de session, changement de réglage et ouverture de l'app.
- Heure du jour : réglage stocké dans la table `settings`.

## Contexte
specs/mission.md (réviser pour ne pas oublier), tech-stack.md (SM-2 module pur testable).
