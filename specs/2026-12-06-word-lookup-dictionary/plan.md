# Plan — Phase 1 : Dictionnaire perso + fiches mot

## 1. Initialisation du projet
1. Créer l'app Expo TypeScript avec Expo Router.
2. Configurer ESLint, Prettier, Jest.
3. Structure : `app/`, `src/db`, `src/services`, `src/components`, `src/types`.

## 2. Couche données
1. Définir le schéma SQLite `words` (id, term, normalized_term, language, translation_language, translation, transliteration, context, examples JSON, created_at + champs de révision réservés).
2. Migrations au démarrage.
3. Repository : create, getById, findByNormalizedTerm, list/search, delete.
4. Tests unitaires du repository.

## 3. Service de recherche LLM
1. Backend proxy minimal (endpoint `POST /lookup`) appelant l'API Claude avec sortie JSON.
2. Types + validation du schéma de réponse côté app.
3. Client `lookupWord()` avec gestion d'erreurs/timeout/réessai.
4. Tests avec réponses simulées.

## 4. Écrans
1. Écran Recherche : champ, état chargement/erreur, fiche résultat.
2. Sauvegarde automatique + détection de doublon.
3. Écran Historique : liste, filtre texte, suppression.
4. Écran Détail de fiche + bouton prononciation (TTS).
5. Écran Réglages : langue cible / langue de traduction.

## 5. Finition
1. États vides, accessibilité de base, RTL pour l'arabe.
2. README : lancement de l'app et du proxy.
3. Passage de la checklist validation.md.
