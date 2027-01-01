# Handoff — claude/rentes-a-constituer-reliquats (1er janvier 2027, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `c441900`, version `0.37.0`, rangs 0, 1, 1r et 2 de B4bs faits. CI de `c441900` **verte, 12 contrôles** (run 53191942485) : unitaires 5 961 OK et 5 ATTENDU (somme des quatre parts), reproductibilité 281 OK et 1 ATTENDU, concordance 45 OK, invariance 2 326 appels, 0 ECHEC. CI de ce handoff non lue à la rédaction.

## 1. Suite prévue

Branche de travail : B4bs, PR brouillon **#461**. Plan approuvé : `docs/feuille-de-route.md`, § 1.41 (P1, P4, P9).

1. **Rang 2 bis (#453)**, première action : la même règle pour sept autres colonnes, rentes et double effet, commit séparé (M1519). Spécification de B4bs `0.1.4`, § 2, limite 4. `coder-approfondi`, `audit`, `actuary-approfondi`, puis deux visas du mainteneur (rentes ; double effet).
2. **Rang 3 (#454)** : une affiliation exclue ne couvre plus ; ligne `unite_couverture_exclue`. Doit lever les **trois arrêts temporaires** (P9, tableau).
3. **Rang 4 (#456)**, **rang 5 (#460)**, puis fin de branche (`docwriter`, version `0.38.0` proposée, revue finale complète).

## 2. En cours, et pourquoi

Aucun code en attente. Ce qui n'est écrit nulle part ailleurs :

- **Feuille de route en retard d'un commit** : § 1.41 dit encore le rang 2 « non commité » et les visas M1517 et M1518 « sous condition ». Condition remplie : deux tests ajoutés, `R/` identique au code relu, batteries vertes, `c441900`. À faire reporter par `architect` avec le premier commit `docs:`.
- **Prototype du rang 2 bis** (perdu avec le conteneur ; environ 25 lignes de `R/donnees.R`, 26 couples identiques, *rapporté* par `actuary-approfondi`). Trois points d'insertion, tous sous `refusees` :
  - `.couvertures_refusees()` : y ajouter les contrats individuels dont la nature est refusée, ou une date (`date_effet`, `date_fin`, `date_terme`) ; chaque borne connue doit permettre la couverture ;
  - une fonction nouvelle, appelée deux fois dans `.versions_couvertes()` (voie du dossier `deces` et voie de la couverture) : versions dont `date_effet`, `date_fin` ou `college` est refusé ;
  - `.situations_rente()` : une `date_instruction` refusée se lit comme absente.
- **Non mesuré au rang 2 bis** : `garanties_souscrites.date_effet` au double effet. Cas connus : nature refusée **et** date d'instruction refusée ; SI3, arrêt de trop sur l'éducation.
- **Essai du rang 3** : dans `situations_rentes_a_constituer()`, passer `vue$exclu[[famille]]$affiliations` pour les trois garanties, sans la condition `garantie %in% .GARANTIE_CONJOINT`. Il rétablit les trois totaux (*rapporté* par `audit` et `actuary-approfondi`) ; la ligne `unite_couverture_exclue` n'y est pas.
- **Un changement hors des tableaux visés, annoncé ensuite au mainteneur** : I7, code de garantie et survenance refusés ensemble, seul le motif de l'arrêt change. Aucun montant. Noté dans la PR et dans `c441900`.
- **Spécifications à annoter** (spécification de B4bs, § 6) : B4b, § 1.2, § 4.2 et § 4.8 ; B6b, § 1.1. B6b, § 1.2, est fait.
- **Un push annule la CI en cours** : attendre sa fin avant de pousser.
- **Décompte unitaire** : le conteneur donne 13 OK de plus que la CI (5 974 contre 5 961).

## 3. En attente du mainteneur

- Aucune question ni visa en attente ; aucune issue proposée non créée.
- À venir : deux visas au rang 2 bis, un à chacun des rangs 3, 4 et 5.
- Au prochain point d'étape : rang du lot B6s (#451, #458, #459 et, *proposé*, #462), #462 faussant un montant.

## 4. Renvois

- **PR #461** : tableaux avant / après des rangs 1 et 2, escalades (Fable 0/3) ; visas du rang 1 et 1r : issuecomment-8284939012.
- **Commits** : rang 0 `cedd8a1` ; #450 `69cb1a3` ; références `32bb71e` (run 53157154333) ; #453 `c441900`. Spécifications : `1d1bbdc`, `5b7c5c1`. Feuille de route : `91d799c`.
- **Spécifications** : `docs/specifications/b4bs-reliquats-rentes-v1.md` `0.1.4` ; `b6b-double-effet-ouverture-v1.md` `0.1.29`.
- **ADR annotés** : 0010 (points 6 et 14), 0014 (point 27). Dus en fin de branche : plan, P5.
- **Décisions** : M1505 à M1519 ; prochains numéros **M1520** et **Q-336**.
- **Issue créée** : #462. **Handoff précédent** : `d8f4cd3`.

## 5. Skills, agents et workflows suggérés

- `architect` : report du rang 2 dans la feuille de route.
- `coder-approfondi` d'office (circuit 1), un rang à la fois ; lui demander un mutant par condition nouvelle : `audit` a trouvé des conditions sans test aux deux rangs.
- `audit` et `actuary-approfondi` en parallèle, puis une seule reprise.

**Conteneur** : `export LC_ALL=C.UTF-8` avant R ; batteries longues en arrière-plan.
