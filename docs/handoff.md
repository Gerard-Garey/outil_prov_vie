# Handoff — claude/double-effet-ouverture (26 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `2adec93`, version `0.35.0` ; depuis `73e5384`, la branche ne porte que de la documentation et des scripts hors CI (`tests/contre_verification/b6b/`), aucun code. CI de `2adec93` verte : unitaires **5 513 OK**, 5 ATTENDU ; reproductibilité **276 OK**, 1 ATTENDU ; concordance **45 OK** ; 0 ECHEC. `main` est à `148614a` (fusion de #448, #433 fermée), **pas encore fusionnée dans la branche**. CI de la tête : relancée par le push de ce handoff, à lire dans la PR #444.

## 1. Suite prévue

Branche **B6b**, PR brouillon **#444** : dossiers à ouvrir et premiers décès tardifs du double effet (#424, #439, #443, #445, #446). Plan décidé, spécification visée (`0.1.4`) ; **le code n'est pas commencé**. Dans l'ordre :

1. **#432** : correctif rapide, non commencé. Branche temporaire partie de `main` (`148614a` ou suivante) ; `coder` puis `audit` (rubrique 5) ; PR vers `main`, CI, fusion par le mainteneur. Arrêt et question si une comparaison resserrée échoue (M1442). Point de départ : `tests/controles/recensement_tolerances.R` (75 appels comptés au point d'étape, contre 69 dans l'issue : à remesurer).
2. **Fusion de `main` dans B6b**, avant son premier commit de tests.
3. **Rang 1** (#424), puis **rang 2** (#439, visa).
4. **Avant le rang 3** : poser **Q-320** au mainteneur (rubrique 3).

## 2. En cours, et pourquoi

- **Point (14), Q-320** : l'avis d'`actuary` est rendu et versé (`a95a439`), la décision ne l'est pas. Il contient les textes de remplacement du § 5.6 pour chaque option. Sous (a), `table_cas.R` et son empreinte au § 11 de la spécification sont à corriger.
- **À consigner dans la feuille de route** (`architect`, à partir de **M1463**), non fait : deux décisions du mainteneur du 26/12/2026, en session, sans numéro Q. (i) #433 : arrêt explicite de la batterie hors UTF-8, au lieu de corriger les cinq vérifications restantes. (ii) #432 et la fin de #433 menées **sans** le workflow `circuit-technique`. La « Prochaine étape » du § 1.39 dit encore le workflow de #433 en cours : périmé, #433 est fusionnée (PR #448, `148614a`).
- **Pourquoi sans le workflow** : son étape de vérification lance la batterie unitaire complète, coupée ici à deux heures ; il finit en `arrete` quel que soit le correctif. La CI en juge.
- **`v2.R`, `v2_precisions.R` et `v2_table_cas.R`** se rejouent sur le code d'avant les rangs 4b et 5b (`LISEZMOI.md`).

**Conteneur** : la locale par défaut est POSIX ; `export LC_ALL=C.UTF-8` avant toute batterie, y compris dans les consignes aux agents (depuis #448, la batterie unitaire s'arrête sinon). Un push annule le run de CI en cours (environ 1 h 35 à 2 h) : grouper les commits. Pour travailler sur B6b et sur un correctif rapide à la fois, un `git worktree` par branche a bien fonctionné.

## 3. En attente du mainteneur

- **Q-320** : le capital double effet a déjà été payé sur un contrat à la suite d'une invalidité absolue et définitive, mais un autre dossier double effet y est encore ouvert. Le provisionne-t-on ? (a) non, 0 avec un signalement (recommandé par `actuary`) ; (b) oui, 5 047,39 € dans l'exemple, avec un signalement. E1 et E2 inchangés.
- **Locale des batteries** (réserve mineure d'`audit` sur #433) : `CLAUDE.md`, `README.md` et `BATTERIES` de `circuit-technique.js` donnent la commande sans `LC_ALL=C.UTF-8`. Deux voies : préfixer la commande, à l'identique dans `CLAUDE.md` et le workflow ; ou fixer la locale dans l'environnement des sessions. Aucune issue créée.
- **Poste du mainteneur** : si R n'y est pas en UTF-8 (`Rscript -e "l10n_info()"`), la batterie unitaire s'y arrêtera ; comportement sous Windows non vérifié.
- **Visas à venir** : rang 2 (#439), rang 4b et rang 5b (totaux mesurés de E1 et E2 ; attendus : 679 193,41 et 706 562,64).

## 4. Renvois

- **Fiche, plan et journal** : `docs/feuille-de-route.md`, § 1.39 ; décisions **M1438 à M1462** (§ 4.13) ; Q-299 à Q-319 soldées (§ 4.4) ; prochain numéro **M1463**, prochaine question **Q-320**.
- **Spécification** : `docs/specifications/b6b-double-effet-ouverture-v1.md`, `0.1.4` ; table des cas au § 5.6, critères par rang au § 10.
- **Lectures et avis** : `docs/recherche/2026-12-26-lectures-regulatory-b6b-0r.md` ; `docs/recherche/2026-12-26-avis-actuary-b6b-point-14.md`.
- **Contre-vérification** : `tests/contre_verification/b6b/LISEZMOI.md`.
- **ADR annotés** (rang 0) : 0005, 0007, 0010, 0013, 0014 (`e28a7ff`, `3e19add`).
- **Issues** : créées #445, #446 (dans B6b), #447 (lot B6r) ; #442 fermée, doublon de #264. Lot **B6r**, à ouvrir juste après B6b : #436, #434, #440, #438, #447 ; #436 est un défaut non prudent présent dans `main`.
- **Escalades et relances** : corps de #444 et de #448 ; Fable 0/3.
- **Correctif rapide #433** : PR #448, `38f3bfa`, fusion `148614a` ; CI verte, mêmes décomptes.
- **Handoff précédent** : `2adec93`.

## 5. Skills, agents et workflows suggérés

- **#432** : `coder` puis `audit` léger, par appels directs ; en local, fichiers touchés, reproductibilité et concordance ; batterie complète à la CI. Pas de workflow `circuit-technique` (décision du mainteneur).
- **Consignation** : `architect`, routine.
- **Rangs 1 à 5** : `coder-approfondi` d'office (circuit 1), puis `audit` et `actuary` ; `regulatory` en aval aux rangs 3, 4 et 5 (plan, P1).
