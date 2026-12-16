# Handoff — claude/invalidite-attente (16 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `e52cc4a` (dernier commit avant ce handoff). Batteries : non lancées en local (aucun code changé depuis `7aec6e5`, commits `docs:` seuls) ; CI du run 49803218567 sur `9e1fabd` (même code) **verte** : unitaires 4797 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 226 OK, 0 ECHEC, 1 ATTENDU ; concordance `--strict` 45 OK (lignes « Bilan » du job « Tests (R 4.3.3) »). **La CI qui fait foi est celle du commit de ce handoff.**

## 1. Suite prévue

Branche de travail `claude/invalidite-attente` (B5e), PR brouillon **#389**, fiche `docs/feuille-de-route.md` § 1.35. Le mainteneur a fixé la portée de « termine la branche » : **avancer jusqu'au visa 0d** (M1290). Ce point est atteint : la branche s'arrête au visa.

1. **P6 p. 672** (JO n° 0302 du 30/12/2015, texte 139, NOR EINT1531578A ; lettre d'origine de 143-12) : le mainteneur fournit la pièce, puis `regulatory` la lit **avant 0d** (M1288). Si la lettre diffère de la consolidation, la confirmation de M1210 par la spécification (QB5e-11) est rouverte avant tout code du rang 4.
2. **Visa 0d** du mainteneur sur **QB5e-0 à QB5e-12** (spécification `docs/specifications/b5e-invalidite-attente-v1.md` 0.1.0, § 8 ; résumé d'une ligne par question dans le bloc « Spécification (0b) de B5e » du § 1.35). Consignation ensuite par `architect`, à partir de **M1291**.
3. Après le visa : spécification **0.1.1** par `actuary` (valeurs en dur de `construite-attente-01`, chemin indépendant recoupé par le noyau), puis rang 1 (#355, circuit 2) par `coder-approfondi`.

## 2. En cours, et pourquoi

- **Points de 0b à trancher en priorité au visa** (détail dans la spécification) :
  - **P0.5 du plan corrigé** : les hausses d'effectif du texte en vigueur (âges 62 à 66) ne touchent que la branche `maintien` du noyau. Elles ne touchent ni le contrôle passage ≤ maintien (âges 20 à 61) ni les poids de #391 (x ≤ 61). Le texte du plan décidé n'est pas annoté sur place : la correction est dans le bloc 0b de la fiche.
  - **Tension QB5b-4 (a) (M1258) / QB5e-6** : appliquée telle quelle aux rentes fictives, QB5b-4 (a) arrêterait le poste nouveau, donc le total `incapacite`, de I1 et I3 (entrées à 61 ans, hors domaine de 600-2). La spécification recommande (b), une survie certaine déclarée.
  - **Masse au terme (QB5e-5)** : elle fait l'ordre de grandeur du poste. Sur I1, le poste vaut environ 38 757 avec une part de passage au terme de 0, et environ 236 225 avec une part de 1 (prototype hors package, § 10 de la spécification).
- **Scripts de mesure de 0b** (`m1_pop.R` à `m6_recoup.R`) et pièces P1 à P3 : hors dépôt, dans le répertoire temporaire, **perdus avec le conteneur**. Les commandes et sorties sont citées au § 10 de la spécification.
- **#378** : à fermer à la fusion par un commentaire qui cite `5e4d126` (M1276). Le rapport `docs/recherche/2026-12-10-lectures-regulatory-b5-0r.md` (l. 17 à 21, 41 à 43) porte encore une lecture dépassée de 600-2, non corrigée (signalée par `regulatory`, hors liste de #378).
- **Contrôle d'archivage du § 3** de la feuille de route : non refait au point d'étape (*non vérifié*).

## 3. En attente du mainteneur

- Pièce **P6** (au moins la p. 672), puis lecture par `regulatory`.
- **Visa 0d** sur QB5e-0 à QB5e-12, dont la contrainte 8 (#355, QB5e-1, circuit 2), la masse au terme (QB5e-5), QB5e-6 face à QB5b-4 (a), et la confirmation de M1210 (QB5e-11).
- **Deux issues proposées, non créées** (texte au § 11 de la spécification) :
  - « entrée en invalidité hors domaine de la loi de maintien (61 ans) : hypothèse déclarée de survie certaine pour les rentes en service » (conditionnelle à QB5e-6 (b), lot B5br proposé) ;
  - « mesure hors dépôt de la structure du mois 35 de 600-4 face aux sorties de 600-3 ».

## 4. Renvois

- **PR #389** : journal et escalades. 0b a été arrêtée puis relancée (M1289, M1290) ; les limites de tours d'`architect` et de `regulatory-approfondi` sont notées plus tôt.
- **Commits de cette session** :
  - spécification 0b : `9e1fabd` ;
  - consignation M1287 à M1290 et cases 0b et 0r : `1977722` ;
  - case 0c : `e52cc4a`.
- **Commits antérieurs** :
  - point d'étape : `9008dab` ;
  - #378 : `5e4d126` ;
  - plan 0a : `18c324b`, `8ef03c8`, `2406e51` ;
  - 0r : `346ce1a`, `a0ff578`.
- **Décisions** : M1276 à M1290 (§ 4.11) ; prochain numéro **M1291** ; dernière question Q-248, prochaine **Q-249**.
- **Documents** :
  - spécification : `docs/specifications/b5e-invalidite-attente-v1.md` ;
  - lecture 0r : `docs/recherche/2026-12-16-lectures-regulatory-b5e-0r.md`.
- **Handoff précédent** : `5e210f9`.

## 5. Skills, agents et workflows suggérés

- `regulatory` : lecture de P6 p. 672, dès que la pièce est fournie.
- `architect` (fiche de base) : consignation du visa 0d, à partir de M1291.
- `actuary` : spécification 0.1.1, après le visa.
- `coder-approfondi` (d'office, circuits 1 et 2) : rangs 1 à 4b ; `audit` léger par commit.
- Aucun workflow.
