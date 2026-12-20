# Handoff — claude/invalidite-a-constituer (20 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `d7bcd5b` (dernier commit avant ce handoff ; rang 2a fait). Batteries, conteneur, `LC_ALL=C.UTF-8`, sur l'arbre de `d7bcd5b` avant commit : unitaires **4933 OK, 0 ECHEC, 5 ATTENDU**, reproductibilité **234 OK, 0 ECHEC, 1 ATTENDU** (#262), concordance `--strict` **45 OK** (rapportées par `coder-approfondi`, recoupées par `audit` sur le premier passage du rang 2a) ; `tests/unitaires/base_construite_rentes.R` seul **178 OK** sous `LC_ALL=C` et sous `C.UTF-8` (mesuré par la session). CI : `c150fb3` (rang 1) **verte** ; `d7bcd5b` en file à l'écriture (`gh api …/actions/runs`) : la CI qui fait foi est celle du commit de ce handoff.

## 1. Suite prévue

Branche de travail `claude/invalidite-a-constituer` (B5f), PR brouillon **#402**, fiche `docs/feuille-de-route.md` § 1.36 ; lettre : `docs/specifications/b5f-invalidite-a-constituer-v1.md` **0.1.3** (visée).

1. Vérifier la CI du commit de ce handoff.
2. Faire consigner par `architect` la décision **QB5f-13 (a)** (erratum 0.1.3, `dd6d282`) : prochain numéro **M1350**, prochaine question **Q-269** ; y joindre les deux lignes de journal de la PR (rangs 1 et 2a).
3. **Rang 2b** (#332, M1331) : `coder-approfondi` (circuit 1, d'office), spécification § 3.4 à § 3.7 : lecteur P7 (part de processus du coût moyen des tardifs des rentes, colonnes existantes de `survenances`), variance par `.variance_rente()` (s2 + v̄, mélange D03a compris, τ = 1e-12, QB5f-2 (a)). Variances de R1 et R2 changées (écart-type de `rente_conjoint` ≈ +3 %), aucun montant ni verdict : tableau avant / après validé par `actuary`, sans visa du mainteneur. Recouper M4 (RR0012, contexte P7 : m = 93 420,657185, var = 108 865 890,331390, mesuré par `actuary` le 19/12). Confirmer τ (§ 3.2, dernier alinéa) et **signaler** que l'écart à 1 admis par `.TOLERANCE_LOI_ENFANT` (1e-12) consomme presque toute la tolérance τ (mesure d'`actuary` : 9,90e-13 pour τ = 1e-12) ; changer l'une des deux est une décision du mainteneur.
4. Puis `audit` léger, commit, et **rang 2c** : régénération des références de R1 et R2 sur la CI seule (workflow de régénération, après validation ; la branche est l'unique porteuse des références).
5. Suite du plan : rangs 3a à 3c (#392, visa du mainteneur au rang 3b : I5 608 904,40 → 737 520,66 prévu, I7 nouveau), rang 4 (#385, #395 en commentaires), `docwriter`, revue finale.

## 2. En cours, et pourquoi

- **Aucun travail non commité.** Les rapports des agents (avis, audits, sondes et mutants sous le répertoire temporaire de session) sont perdus avec le conteneur ; leurs conclusions sont dans les messages de commit `c150fb3` et `d7bcd5b` et dans le corps de la PR.
- **Rang 2a, deux retours à la réalisation** : reprise unique (compléments d'`actuary`), puis constat majeur de l'audit de la reprise (deux tests comparant un message accentué par `startsWith`, en échec sous locale C) corrigé par `coder-approfondi` selon la convention de `tests/unitaires/calculer_provisions.R:583` et mesuré par la session. Noté dans la PR.
- **Constat hors périmètre, non traité** : `tests/unitaires/engagement.R` lancé seul sous `LC_ALL=C LANG=C` a **2 ECHEC déjà présents à `c150fb3`** (tests « plan : taux_tarif refusé (plan_invalide) ; table par sexe… » et « plan : taux_tarif refusé sous la règle de 143-12… ») ; 0 sous `C.UTF-8`. Mesuré par `coder-approfondi` (HEAD par `git archive`). Probablement la même cause (message accentué) ; *supposé*. Issue proposée ci-dessous.
- **Points de fond tranchés par la session dans la lettre** (avis d'`actuary`) : rang 1, borne « assuré introuvable » gardée, substitut du critère 1 accepté, test sous X ajouté ; contrôle « entrée antérieure à la naissance » non faisable sans naissance (conséquence de QB5f-13 (a)) ; rang 2a, garde des poids gardée stricte (poids nul refusé, voulu : limite B4b l. 259), aucun contrôle moteur de la somme des π(a) (le plan la garantit), M4 relève du rang 2b.
- **Fichiers `/r.log` et `/c.log`** écrits par erreur à la racine du conteneur par un audit ; leur suppression a été refusée par le contrôle de sécurité. Hors dépôt, sans effet ; disparaissent avec le conteneur.

## 3. En attente du mainteneur

- **Issue proposée, non créée** : « tests : deux tests de `tests/unitaires/engagement.R` (taux_tarif refusé) échouent sous locale C » ; libellés `bug`, `needs-triage` ; corps : constat ci-dessus, mesure de `coder-approfondi` (293 OK / 2 ECHEC sous `LC_ALL=C`, 295 OK / 0 sous `C.UTF-8`, mêmes deux échecs à `c150fb3`), correction attendue selon la convention `.{1,8}` ; candidat au correctif rapide.
- **Correctif rapide de #398** (M1326) : en attente de votre commande du workflow `circuit-technique`.
- **Pièces 0r** (non bloquantes) : p. 46 du JO du 30/12/2015 (143-11), arrêté du 29/12/2020 (2020-11), décret n° 2015-513 art. 9, règlement 2023-04 (`docs/recherche/2026-12-19-lectures-regulatory-b5f-0r.md`).
- **Commentaires proposés par `regulatory-approfondi`** sur #298 et #13 (renvois R212-11 et R931-11-1 ; textes restant à établir), non déposés : texte dans le rapport 0r (« Retour » de l'agent, résumé dans le rapport versé) ; à déposer sur accord.

## 4. Renvois

- **PR #402** : journal (escalades, relances, reprises), liste des commits.
- **Commits de la branche** : point d'étape `0c24dcc` ; consignations `1df4276`, `837be83`, `9a7197a`, `6f40032` ; plan 0a `2f6bbc2` ; 0r `14b2543` ; spécification `524e97b` (0.1.0), `5bb1c5d` (0.1.1), `106f150` (0.1.2), `dd6d282` (0.1.3) ; ADR 0014 annoté en `9a7197a` ; rang 1 `c150fb3` ; rang 2a `d7bcd5b`.
- **Décisions** : M1322 à M1349 au § 4.12 de `docs/feuille-de-route.md` ; QB5f-13 (a) à consigner.
- **Issues créées sur accord** : #403 (I-d, lot Bec), #404 (candidate de B7), #405 (lot B5er) ; commentaires : #378 fermée (issuecomment-7864212548), #393 (issuecomment-7864596210).
- **Handoff précédent** : `f1ab924` (fin de B5e).

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) : consignation de QB5f-13 (a).
- `coder-approfondi` (circuit 1, d'office) pour le rang 2b, puis `audit` léger ; `actuary` pour la validation du tableau avant / après des variances.
- Rang 2c : workflow de régénération des références sur la CI, lancé par la session après validation.
- Lancer `tests/test_unitaires.R` en tâche de fond (plus de 30 min dans le conteneur) et mesurer aussi les fichiers touchés sous `LC_ALL=C`.
