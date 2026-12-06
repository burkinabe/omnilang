# Requirements — Phase 4 : Shadowing

## Scope
- Nouvel onglet **Shadowing** : liste des phrases d'exemple des mots du dictionnaire (langue apprise courante), avec filtre texte.
- Écran d'exercice pour une phrase : phrase (+ traduction, masquable), **écouter** l'original en TTS avec vitesse réglable (0,6× / 0,8× / 1×), **enregistrer** sa répétition, puis **comparer** : réécouter l'original puis sa prise, côte à côte, et recommencer.
- Les prises sont **conservées par phrase** (plusieurs, plus récente d'abord, date + durée), réécoutables et supprimables.
- Indicateur du nombre de prises par phrase dans la liste.

## Hors scope
Import de fichiers audio, shadowing simultané, boucle automatique, évaluation automatique de la prononciation, export.

## Décisions
- L'« original » est le TTS (`expo-speech`, option `rate`), qui ne produit pas de fichier : la comparaison = lecture TTS puis lecture de la prise, enchaînées.
- Réutilise la table `voice_notes` : migration 4 ajoute `example_index INTEGER NULL` (NULL = note de mot phase 3, entier = prise de shadowing de l'exemple n). Cascade, fichiers et service de la phase 3 réutilisés.
- `listVoiceNotes` ne renvoie que les notes de mot (`example_index IS NULL`) ; nouvelles `listShadowTakes(wordId, exampleIndex)` et `countShadowTakes`.
- Un seul son à la fois (comme phase 3).
- Phrase identifiée par (word_id, index dans `examples`) ; les exemples ne changent pas après création.

## Contexte
mission.md : « shadowing » pour pratiquer à l'oral ; phase 3 fournit enregistrement/lecture.
