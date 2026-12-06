# Validation — Phase 3

## Automatisé
- [ ] `npm test`, `npm run lint`, `npm run typecheck` passent.
- [ ] Migration 3 sur une base phase 2 : table créée, données intactes.
- [ ] Supprimer un mot supprime ses `voice_notes` (cascade) et appelle la suppression des fichiers.
- [ ] Supprimer une note retire la ligne et le fichier ; liste triée plus récente d'abord.

## Manuel (appareil)
- [ ] Première prise : la permission micro est demandée ; refus → message clair, app utilisable.
- [ ] Enregistrer, arrêter, la note apparaît avec date et durée ; la lecture fonctionne.
- [ ] Plusieurs notes sur un même mot ; survivent à un redémarrage.
- [ ] Bouton TTS lit le mot ; lancer une lecture arrête l'enregistrement/lecture en cours.
- [ ] Supprimer une note, puis supprimer un mot : plus aucun fichier dans `voice-notes/`.
