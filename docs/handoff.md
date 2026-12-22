# Handoff — claude/maintien-garantie-deces (22 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `1590d6a` (dernier commit de `R/` : `4464d78`). Sur cette tête : `base_construite_arret.R` 168 OK, 0 ECHEC ; `base_construite_maintien.R` 90 OK, 0 ECHEC ; concordance `--strict` **45 OK** ; document LaTeX compilé en trois passes, aucun `Overfull`. Sur le code du rang 3a, avant la fusion de `main` : reproductibilité **242 OK**, 0 ECHEC, 1 ATTENDU (#262) ; 22 couples `identical()` hors empreinte du code. **Batterie unitaire complète non lancée sur cette tête** (près de deux heures) : la CI du commit de ce handoff la donnera, à constater. Dernier job « Tests » terminé, vert : `1ce401f` (rang 2), unitaires **5 036 OK**, 0 ECHEC, 5 ATTENDU ; reproductibilité 242 OK ; concordance 45 OK.

**Conteneur** : locale `C` par défaut, qui fait échouer des tests (#407). Avant toute batterie ou tout workflow : `echo 'LC_ALL=${LC_ALL-C.UTF-8}' > ~/.Renviron` (hors dépôt). Lancer la batterie unitaire complète seule : une tâche de fond est coupée à 2 h. Un push annule le run de CI en cours.

## 1. Suite prévue

Branche B5c, PR brouillon **#412**, périmètre fermé #166, #413, #106, #414. Rangs 1, 2 et 3a faits, audités et validés ; spécification en `0.1.4`.

1. Constater la CI du commit de ce handoff.
2. **Rang 3b, #106**, par `coder-approfondi` : spécification, § 9.4 et § 16. Puis `audit` léger.
3. Obtenir la décision de la rubrique 3, point 1, puis **rang 3c, #414** : poste, plans des dix couples, base `construite-maintien-01`, couples G1 et G2. Arrêt au **visa du mainteneur** sur les totaux mesurés, avant tout commit du rang.
4. Rang 3d (références, sur la CI seule), puis fin de branche (`docs/agents/handoff.md`, « Sortir du brouillon »).

## 2. En cours, et pourquoi

**Correctif de #407**, branche temporaire locale `claude/correctif-407-locale`, partie de `e789de9`, **ni commitée ni poussée**. Workflow `circuit-technique` (`wf_cad48462-134`) en cours à la rédaction : le codeur a rendu, la vérification tourne, l'audit suit. Si une PR de #407 existe, elle prime sur ce paragraphe. Si le conteneur a disparu, tout est à refaire ; ce qu'il faut pour cela :
- 31 tests échouent sous `C` seulement, dans quatre fichiers de `tests/unitaires/` : `tables.R` (25), `base_construite_invalidite.R` (3), `engagement.R` (2), `calculer_provisions.R` (1).
- Un `refus_provie` garde son message en UTF-8 sous `C` : comparer exactement, attendu en échappements `\u` (ou marqué par `Encoding()`). Un `stop()` le rend en `<U+00E9>` : motif ancré `^…$` avec `.{1,8}`. Rien à corriger dans `R/`.
- Mesures du codeur : mêmes décomptes sous les deux locales pour les quatre fichiers ; batterie complète 4 983 OK, 0 ECHEC, 5 ATTENDU (6 449 s).
- `engagement.R` et `calculer_provisions.R` changent aussi dans B5c : le diff de #407 s'y applique sans conflit (`git apply --check` sur `1590d6a`). Une fois #407 fusionnée dans `main`, fusionner `main` dans B5c.

**À tenir par `coder-approfondi` au rang 3c**, outre la spécification :
- ordre de tri de la population (§ 9.1) : écarter les sinistres exclus **avant** de lire `cause` ; puis états terminés et cas du § 4.3 ; puis non déterminé si la cause est dans `.CAUSES_ND_ARRET_IJ`, ou si la survenance est inconnue ou postérieure à A, ou si la date d'entrée est `NA` ; puis clause à trois valeurs ; ensuite seulement `garantie_en_vigueur_cles()`, qui rend `FALSE` sur une survenance `NA`. Piège : SK2 garde une date d'entrée alors que sa survenance est inconnue.
- tests : survenance absente, refusée, inconnue par D02a sous H, postérieure à A (`conserver`, `exclure`) sur SK1, SK2, SK4 (arrêt, sauf `exclure`) et SK7 (jamais d'arrêt) ; naissance et date d'entrée *retenues* filtrées avant l'appel, y compris au terme atteint ; le cas de #166 sur CT3, assuré ailleurs, décès après la sortie de l'affiliation.
- décompte des pas plafonnés : ni la tolérance de 1e-12 ni le `pmax(0, …)` ne sont protégés par un test (audit) ; à couvrir avec l'indicateur `part_deces_plafonnee`.
- `.usages_exiges()` : un test qui traverse la branche « garantie liée » avec les trois lois de l'arrêt ; ces lois et `serie_tme` restent à exiger au plan pour la décomposée (§ 10.4).
- l'exigence de 143-12 et la colonne `provision` se lisent chacune par une seule fonction (ADR 0007 et 0010).

Volume mesuré au rang 3a : 26 570 pas pour les dix unités de G1, 1,3 s de CPU ; aucune optimisation nécessaire.

## 3. En attente du mainteneur

1. **Contrôle passage ≤ maintien pour le nouveau poste** (posé en session, sans réponse ni numéro ; prochain numéro de question **Q-276**) — à décider avant le rang 3c. Une loi de passage qui dépasse les sorties est admise à l'import, et rien ne le nommerait dans un plan du décès seul. **(a) recommandée par `actuary`** : émettre les lignes existantes `coherence_passage_maintien` et `…_non_comparee`, une fois par couple de lois, aucun montant changé ; (b) s'en tenir à `part_deces_plafonnee` ; (c) arrêter le poste. Si (a) est retenue : ajouter les lignes au § 9.3 et, au § 5.2, après « le passage reste lu tel que publié », « , sauf après l'épuisement de la loi de maintien (§ 5.4, f)), signalé par le contrôle passage ≤ maintien ». Sinon, `actuary` recommande d'arrêter le poste (`hors_domaine`) quand la loi de passage publie des flux après l'épuisement.
2. **Issue proposée, non créée** (`bug`, `needs-triage`) : « passage_pondere : loi de maintien épuisée avant le terme, arrêt au lieu d'un calcul ». Constat *lu, non mesuré* (`.engagement_passage()`). Corps :
   > *Rédigé par l'agent actuary (IA).*
   >
   > `.engagement_passage()` lit la loi de maintien au-delà d'un effectif nul publié et arrête l'unité (`hors_domaine`). Le noyau et le maintien de la garantie décès (spécification de B5c, § 5.4, f)) s'arrêtent à l'épuisement et calculent. Critères : même règle ; recoupement par un effectif de 1e-9 ; couples `identical()`.
3. **Visa à venir, rang 3c** : totaux `deces` mesurés de G1 et G2 (attendus 216 500,19 et 389 847,78 ; M1387).

**Portés à sa connaissance en session, sans décision demandée** : la part des assurés en arrêt dans P3 vaut 725,66 € et non 714,75 € (M1380 non affectée) ; la temporaire n'est un majorant démontré que pour une unité en invalidité, constaté sur la base pour l'incapacité (motif de M1379 à nuancer, décision non remise en cause).

## 4. Renvois

- **Fiche et plan 0a** : `docs/feuille-de-route.md`, § 1.37 ; décisions **M1372 à M1388** (§ 4.12) ; prochain numéro **M1389**.
- **Spécification** : `docs/specifications/b5c-maintien-garantie-deces-v1.md`, historique `0.1.1` à `0.1.4`.
- **Commits** : rang 2, `184ba0b`, `1ce401f`, `935c724` ; rang 3a, `4464d78`, `6e2bd77` ; fusion de `main` (#398, PR #416), `574af39`.
- **Contre-vérification hors CI** : `tests/contre_verification/b5c/` (`LISEZMOI.md` ; `v1_epuisement.R` nouveau).
- **#401** : `actuary` propose d'y ajouter le nouveau poste (chaîne de poids nul construite et lue) ; non fait.
- **Handoff précédent** : `43afa80`.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` puis `audit` léger aux rangs 3b et 3c ; `regulatory` au rang 3c (spécification, § 7.2 à § 7.4) ; `actuary-approfondi` en validation.
- Agents et workflow dans deux arbres distincts : le workflow travaille dans le répertoire courant de la session, B5c dans un `git worktree` à part.
