# Validation — Phase 5

## Automatisé
- [ ] `npm test`, `npm run lint`, `npm run typecheck` passent.
- [ ] Migration 5 sur une base phase 4 : données intactes, `review_log` créée.
- [ ] `recordReview` ajoute une ligne à `review_log` ; supprimer un mot supprime son historique.
- [ ] Stats : série (aujourd'hui, hier seulement, trou → 0), 7 jours, taux de réussite, maîtrisés (≥ 21 j).
- [ ] Mot du jour stable sur une journée, change le lendemain, `null` si aucun mot.
- [ ] Quiz : 10 questions max, 4 choix distincts contenant la bonne réponse, refus si < 4 mots.
- [ ] Export puis import dans une base vide restitue mots, état SM-2 et historique ; import dans une base non vide ne crée pas de doublons et n'écrase pas l'existant.
- [ ] Fichier invalide / version inconnue : erreur claire, base inchangée.

## Manuel (appareil)
- [ ] L'onglet Progrès reflète les révisions faites ; la série augmente le lendemain d'une révision.
- [ ] Le quiz se déroule jusqu'au score ; il ne change pas les échéances de révision.
- [ ] Le bandeau du mot du jour apparaît, ouvre la fiche, reste le même après redémarrage.
- [ ] Export : la feuille de partage s'ouvre ; le fichier peut être enregistré/envoyé.
- [ ] Import du fichier sur un autre appareil ou après réinstallation : mots retrouvés (sans audio).
- [ ] Les 6 onglets restent lisibles sur petit écran.
