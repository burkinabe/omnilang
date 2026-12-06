# Requirements — Phase 5 : Statistiques, quiz, mot du jour, import/export

## Scope
1. **Statistiques et séries** (nouvel onglet **Progrès**) : nombre de mots, mots « maîtrisés » (intervalle ≥ 21 jours), révisions des 7 derniers jours (graphique en barres simple), taux de réussite (notes ≠ « À revoir »), **série** de jours consécutifs avec au moins une révision (la série reste valable si la dernière révision date d'hier).
2. **Quiz** (bouton depuis l'onglet Progrès) : 10 questions à choix multiple, 4 propositions (mot → traduction), mots tirés au hasard, score final et liste des erreurs. Nécessite au moins 4 mots, sinon message explicatif.
3. **Mot du jour** : un mot de ton dictionnaire mis en avant dans un bandeau en haut de l'onglet Recherche, stable pour la journée, touchable pour ouvrir la fiche. Masqué si le dictionnaire est vide.
4. **Export / import** (dans Réglages) : export JSON partagé via la feuille de partage ; import d'un fichier JSON choisi sur le téléphone.

## Hors scope
Synchronisation cloud (reportée), audio dans l'export, export CSV, notification du mot du jour, quiz avec saisie libre, quiz qui modifie le planning de révision.

## Décisions
- Nouvelle table `review_log` (id, word_id, grade, reviewed_at ; FK cascade) alimentée par `recordReview` (migration 5). Les révisions antérieures n'ont pas d'historique : les statistiques démarrent à la mise à jour.
- Le quiz est un entraînement : il **ne modifie pas** le planning SM-2 et ne compte pas dans la série.
- Jours calculés en **heure locale** (début de journée locale).
- Mot du jour : choix déterministe à partir de la date locale (même mot toute la journée), parmi les mots de la langue apprise.
- Format d'export : `{ app: "omnilang", version: 1, exportedAt, settings, reminder, words: [...avec état SM-2 et `reviews` de chaque mot] }`, sans audio.
- Import = **fusion** : un mot déjà présent (même langue + terme normalisé) est conservé tel quel (le local gagne) ; les nouveaux sont ajoutés avec leur état de révision ; l'historique de révision des mots importés est ajouté. Fichier invalide ou version inconnue → refus avec message, aucune écriture (transaction).
- Les réglages (langues, rappel) ne sont **pas** écrasés par un import.
- Dépendances : expo-sharing, expo-document-picker (+ expo-file-system déjà présent).

## Contexte
mission.md (ne plus oublier, motivation) ; roadmap phase 5. L'export remplace le besoin de sauvegarde en attendant une éventuelle synchronisation.
