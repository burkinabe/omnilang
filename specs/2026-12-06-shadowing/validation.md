# Validation — Phase 4

## Automatisé
- [ ] `npm test`, `npm run lint`, `npm run typecheck` passent.
- [ ] Migration 4 sur une base phase 3 : notes existantes conservées avec `example_index = NULL`.
- [ ] `listVoiceNotes` n'inclut pas les prises de shadowing ; `listShadowTakes` ne mélange pas les phrases d'un même mot.
- [ ] Supprimer un mot supprime aussi ses prises de shadowing et leurs fichiers.
- [ ] `listShadowSentences` renvoie toutes les phrases d'exemple de la langue demandée avec le bon nombre de prises, filtre texte OK.

## Manuel (appareil)
- [ ] L'onglet liste les phrases des mots existants ; le filtre fonctionne.
- [ ] Écouter l'original aux 3 vitesses.
- [ ] Enregistrer une répétition ; elle apparaît dans la liste et se réécoute après redémarrage.
- [ ] « Comparer » lit l'original puis la prise.
- [ ] Le badge de la liste reflète le nombre de prises ; supprimer une prise le met à jour.
- [ ] Les notes vocales de la fiche d'un mot (phase 3) fonctionnent toujours et n'affichent pas les prises de shadowing.
