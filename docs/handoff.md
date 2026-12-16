# Handoff — claude/invalidite-attente (16 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `4ff7b17` (dernier commit avant ce handoff ; rang 1, #355). Batteries sur le diff de ce commit, sous `LC_ALL=C.UTF-8` (*mesurées par `coder-approfondi` et `audit`*) : unitaires 4830 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 226 OK, 1 ATTENDU, vingt couples identiques ; concordance `--strict` 45 OK, relancée par la session après la correction N1 (*vérifié*). CI : non relevée sur `4ff7b17` ; **la CI qui fait foi est celle du commit de ce handoff.**

## 1. Suite prévue

Branche de travail `claude/invalidite-attente` (B5e), PR brouillon **#389**, fiche `docs/feuille-de-route.md` § 1.35. Le visa 0d est donné (M1291 à M1298), puis complété par M1299 à M1301. La spécification visée est en 0.1.3 (`docs/specifications/b5e-invalidite-attente-v1.md`). Le **rang 1 (#355) est fait** (`4ff7b17`).

1. **Vérifier la CI** du commit de ce handoff ; un écart aux décomptes ci-dessus est un point de décision.
2. **Rang 2 (#347)** : circuit 1, `coder-approfondi` d'office, sur la lettre du § 3 de la spécification (QB5e-2 (a), M1292), **complétée par M1301** : 4e cause `coherence_passage_maintien_non_comparee` pour les points qui suivent une transition lue hors domaine ; la loi épuisée est comparée à une sortie nulle. Ensuite `audit` léger, puis `actuary` en aval.
3. **Rang 3 (#390)**, selon le § 4 de la spécification et QB5e-3 (a).
4. **Rang 4 (#391)** : **aucun code avant la lecture de P6 p. 672 par `regulatory`** (M1291). Pièce à fournir par le mainteneur.

## 2. En cours, et pourquoi

- **La fiche § 1.35 ne note pas encore le rang 1 comme fait** : le commit `4ff7b17` est postérieur à la dernière consignation (`c9b6435`). À faire par `architect` à la prochaine consignation.
- **Observations de `regulatory` sur le rang 1**, non bloquantes :
  - **O1** : `formats_tables()` (`R/tables.R` vers l. 113) cite 600-3 sans sa rédaction en vigueur (rectificatif du 3/1/2016, complété par l'art. 62 du règlement 2016-12). À reprendre au passage de `docwriter` (#371) ; la documentation y décrira la lecture hors domaine comme un **choix déclaré (M1292)**, non comme une application du texte.
  - **O2** : antérieure au diff, hors #355. Le rattachement usage ↔ format n'est contraint que par la nature : une table `anc_600_3` peut se déclarer sous `maintien_invalidite`, alors que 143-12 rattache 600-3 à l'incapacité. **Issue à proposer** après une recherche des issues existantes (non faite).
- **Question d'`audit` sur la reprise**, tranchée par la lettre et non portée au mainteneur : les hausses situées au-delà d'un effectif nul (0, 0, 50, 100) comptent aussi comme positions. C'est la définition du § 2.2 et de l'avis d'`actuary` (« chaque (x, m) avec l(x, m + 1) > l(x, m) ») ; aucun NA ni aucune valeur n'en dépend.
- **Scripts de mesure et sauvegardes de diff** : dans le répertoire temporaire de la session, perdus avec le conteneur. Les commandes et sorties sont citées dans la spécification (§ 10) et dans le message de `4ff7b17`.
- **#378** : à fermer à la fusion par un commentaire qui cite `5e4d126` (M1276). Le rapport `docs/recherche/2026-12-10-lectures-regulatory-b5-0r.md` (l. 17 à 21, 41 à 43) porte encore une lecture dépassée de 600-2.

## 3. En attente du mainteneur

- **Pièce P6** (JO n° 0302 du 30/12/2015, texte 139, au moins la p. 672) : sa lecture par `regulatory` conditionne le rang 4 et peut rouvrir M1210 et QB5e-11.
- **Visa du tableau avant / après au rang 4b** : provisions totales `incapacite` de I1 à I3 changées, total nouveau de I6 (poste prévu par la spécification : 107 714,5783418225).
- Issue O2, **à proposer**.

## 4. Renvois

- **PR #389** : journal, escalades et reprises.
- **Commits de cette session** :
  - spécification : 0.1.0 `9e1fabd`, 0.1.1 `3e1f9b3`, 0.1.2 `0bc8c0c`, 0.1.3 `1522ddc` ;
  - consignations : `1977722` (M1287 à M1290), `bbe42c9` (M1291 à M1298), `7b1be0a` (M1299, M1300, ouverture du § 4.12), `c9b6435` (M1301) ;
  - case 0c : `e52cc4a` ;
  - rang 1 : `4ff7b17`.
- **Décisions** : M1276 à M1299 au § 4.11 ; M1300 et M1301 au § 4.12. Prochain numéro **M1302** ; prochaine question **Q-249**.
- **Issues créées** : #393 (survie certaine pour les rentes en service, B5br proposé) et #394 (mesure du mois 35 de 600-4).
- **Handoff précédent** : `0285ca0`.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` (d'office, circuit 1) : rangs 2 et 3 ; `audit` léger par commit ; `actuary` en aval.
- `architect` (fiche de base) : consignation du rang 1 fait et suite de la fiche.
- `regulatory` : P6 p. 672, dès réception ; recherche d'issues existantes pour O2.
- Aucun workflow.
