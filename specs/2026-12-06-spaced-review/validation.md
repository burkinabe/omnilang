# Validation — Phase 2

## Automatisé
- [ ] `npm test`, `npm run lint`, `npm run typecheck` passent.
- [ ] SM-2 : tests sur intervalles, plancher d'ease, échec → 1 jour.
- [ ] Repository : `listDue` trié par échéance et limité à 20 ; `recordReview` met à jour ease/interval/due_at/last_reviewed_at.
- [ ] Migration 2 appliquée sur une base phase 1 : les mots existants deviennent dus.

## Manuel
- [ ] Un mot tout juste cherché apparaît dans le compteur Révision.
- [ ] Session : retourner une carte, noter ; « Facile » repousse l'échéance plus loin que « Bien ».
- [ ] « À revoir » ramène la carte dans la même session.
- [ ] Plus de 20 mots dus : la session s'arrête à 20, le compteur reflète le reste.
- [ ] Rappel quotidien reçu à l'heure choisie ; absent quand rien n'est dû ; désactivable.
- [ ] Refus de la permission notification : l'app reste utilisable, message clair dans Réglages.
- [ ] Les données survivent au redémarrage de l'app.
