# Handoff — claude/double-effet-reliquats (31 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `7503bb6`, version `0.37.0`, les cinq issues de B6r faites. CI de `7503bb6` **verte, 12 contrôles, 17 min** (run 53043299642) : unitaires 5 929 OK et 5 ATTENDU (somme des quatre parts), reproductibilité 281 OK et 1 ATTENDU, concordance 45 OK, invariance 2 326 appels, 0 ECHEC. CI de ce handoff non lue à la rédaction.

## 1. Suite prévue

1. **Fusion de la PR #457** par le mainteneur (commit de fusion), une fois la PR sortie du brouillon et la CI verte. Vérifier ensuite que #436, #447, #434, #440 et #438 sont fermées.
2. **Branche suivante : lot B4bs** (M1493), nom proposé `claude/rentes-a-constituer-reliquats` : #450, #453, #454, #456, #451. `docs/feuille-de-route.md`, § 2. Son premier commit est le point d'étape de la quatre-vingt-sixième série (`architect-approfondi`) : clore et archiver le § 1.40, ranger #458, #459 et #460.
3. Puis B6c.

## 2. En cours, et pourquoi

Rien d'engagé. À savoir pour la suite :

- **#460 est non prudente et sans signal** (capital décès, membre de la famille sans `id_sinistre`) : à examiner tôt au point d'étape. #458 et #459 ne touchent que les codes et le statut.
- **Un push annule la CI en cours** : « Tests » et « Invariance du bilan » ressortent alors en échec, leurs parts en `cancelled`. Lire les parts avant de chercher une cause. Ne pousser que ce qui est prêt.
- **Concordance `--strict`** : elle ne voit pas un argument manquant dans une signature citée. Contrôler les signatures à la main au passage de `docwriter`.
- **Décompte unitaire** : le conteneur donne plus d'OK que la CI (témoins de la voie git, joués dans « Contrôles du dépôt »).
- **« Ligne hors de la vue admise »** : la condition est écrite une dizaine de fois dans `R/engagement.R` ; une fonction commune est une piste pour #458 (remarque d'`audit`, sans issue).
- **Scripts de mesure** des relecteurs : hors dépôt, perdus avec le conteneur ; les valeurs utiles sont en dur dans les tests, la spécification et les issues.

## 3. En attente du mainteneur

- **Fusion de la PR #457.**
- Aucune question ni visa en attente ; aucune issue proposée non créée.

## 4. Renvois

- **PR #457** : tableaux avant / après, visas, Fable 0/3. Visas : issuecomment-8254630808 (rang 2), issuecomment-8261141752 (rang 4, `actuary`), issuecomment-8266107863 (M1503).
- **Commits** : #436 `573d5ab`, `c2f68d1` ; #447 `0bf81b2` ; #434 `13e5ece` ; #440 `c08a57c` ; #438 `6c7450a`. Références : `af51b26`, `f9a0161`. Documentation : `c982e69` à `09ecda5`, `9031f13`.
- **Spécification** : `docs/specifications/b6r-reliquats-v1.md` `0.1.6`.
- **ADR annotés** : 0007, 0010, 0011.
- **Décisions** : M1490 à M1504 ; prochains numéros **M1505** et **Q-335**.
- **Issues créées** : #458 (solde Q-334), #459, #460.
- **Handoff précédent** : `bf3fad4`.

## 5. Skills, agents et workflows suggérés

- `architect-approfondi` : point d'étape, puis plan 0a de B4bs.
- `actuary-approfondi` : spécification de B4bs, dont la règle de #450.
- `coder-approfondi` d'office (circuit 1), puis `audit`.

**Conteneur** : `export LC_ALL=C.UTF-8` avant R. `base_construite_double_effet.R` seul dure de 7 à plus de 10 min selon la charge, la reproductibilité une dizaine : à lancer en arrière-plan.
