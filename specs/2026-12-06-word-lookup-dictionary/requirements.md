# Requirements — Phase 1 : Dictionnaire perso + fiches mot

## Scope
- Rechercher un mot ou une expression dans une langue cible (ex. arabe) et obtenir une fiche : traduction dans la langue de l'utilisateur, contexte d'emploi, 2–3 exemples (phrase + traduction), translittération si l'écriture n'est pas latine.
- Sauvegarder automatiquement chaque fiche en local (SQLite).
- Liste de l'historique avec recherche textuelle ; détail d'une fiche ; suppression.
- Réglages : langue cible, langue de traduction (défaut : français).
- Lecture de la prononciation via TTS.

## Hors scope (phases suivantes)
Révision espacée et notifications, notes vocales, shadowing, comptes/sync.

## Décisions
- React Native + Expo, TypeScript (voir tech-stack.md).
- Appel LLM via un backend proxy minimal ; l'app ne contient jamais la clé API.
- Réponse LLM en JSON validé (schéma) ; en cas d'échec, erreur claire + réessai, rien n'est sauvegardé.
- Un mot déjà présent (même langue + forme normalisée) rouvre la fiche existante sans nouvel appel.
- Schéma de données pensé pour la phase 2 : champs `created_at`, `last_reviewed_at`, `ease`, `interval`, `due_at` présents mais inutilisés.

## Contexte
Voir specs/mission.md. L'historique des mots est la base de toutes les phases suivantes.
