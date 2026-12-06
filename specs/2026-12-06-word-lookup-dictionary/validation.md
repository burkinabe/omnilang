# Validation — Phase 1

Mergeable quand tout est coché.

## Automatisé
- [ ] `npm test` passe (repository SQLite, validation de schéma, client lookup avec mocks).
- [ ] `npm run lint` et `tsc --noEmit` sans erreur.

## Manuel (appareil ou émulateur)
- [ ] Chercher un mot arabe : fiche avec traduction FR, contexte, ≥ 2 exemples, translittération.
- [ ] Le mot apparaît dans l'historique, y compris après redémarrage de l'app.
- [ ] Rechercher le même mot : fiche existante rouverte, pas de nouvel appel réseau.
- [ ] Changer la langue de traduction : la nouvelle recherche respecte le réglage.
- [ ] Hors-ligne : l'historique reste consultable ; la recherche affiche une erreur claire sans rien sauvegarder.
- [ ] Le texte arabe s'affiche correctement (RTL) et le bouton prononciation lit le mot.
- [ ] Suppression d'une fiche fonctionnelle.

## Sécurité / qualité
- [ ] Aucune clé API dans le code de l'app ni dans le dépôt.
- [ ] README permet de lancer l'app et le proxy depuis zéro.
