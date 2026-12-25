# Handoff — claude/double-effet (25 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `bee6b61`, version `0.35.0`, code, tests et données identiques à `6426c59` (`git diff` vide sur `R`, `tests`, `inst` et `DESCRIPTION`). Batteries sur `6426c59` : reproductibilité **276 OK**, 0 ECHEC, 1 ATTENDU ; concordance **45 OK**, relancée sur `bee6b61` ; batterie unitaire complète **laissée à la CI** (fichiers touchés en dernier : `engagement` 300 OK, `base_construite_double_effet` 172 OK, 0 ECHEC). Dernière CI verte complète : `c54e601` (unitaires **5 506 OK**, 0 ECHEC), avant les corrections de la revue de code. **CI de la tête : poussée avec ce handoff, à lire dans la PR #427.**

## 1. Suite prévue

Branche **B6** (double effet) terminée, PR **#427**. Reste au mainteneur : la **fusion** (commit de fusion).

Ensuite, à la session suivante :
1. Vérifier que #325, #423, #429, #430, #431 et #435 sont fermées par la fusion.
2. Demander au mainteneur quelle branche ouvrir (feuille de route, § 2 ; suites de B6 découpées en **B6b** et **B6c**). Le **point d'étape** d'`architect` en est le premier commit ; il range #432 à #434 et #436 à #443.

## 2. En cours, et pourquoi

Rien d'engagé hors des commits.

- Une clause de `.lectures_second_deces()` (`id_dossier` refusé, `R/engagement.R`) n'est couverte par aucun test : `audit` n'a trouvé aucune entrée qui l'atteigne ; elle est laissée comme garde.
- Le libellé `ip_renvoi_L932-23_incertain` est devenu une interprétation depuis les lectures 0r ; commun à d'autres postes, non renommé.
- L'annotation de l'ADR 0011 dit E1 et E2 `a_produire` à `c54e601` : exact à cette date ; ils sont `produit` depuis `094bb0d`.

**Conteneur** : `export LC_ALL=C.UTF-8` avant toute batterie, y compris dans les consignes aux agents. Un push annule le run de CI en cours (environ 1 h 45). Batterie unitaire en local : un processus `Rscript` par fichier de `tests/unitaires/` (sourcer `harnais.R`, `library(provie)`, `source()` du fichier), trois à la fois ; `donnees.R` prend à lui seul environ 40 min.

## 3. En attente du mainteneur

- **Fusion de #427.**
- **Rangement** de #432 à #434 et de #436 à #443, au prochain point d'étape.
- Aucun visa en attente : tous ceux de la branche sont donnés (M1418, M1420, M1427, M1429, M1430, M1432 à M1434, M1436).

## 4. Renvois

- **Fiche et décisions** : `docs/feuille-de-route.md`, § 1.38 ; M1396 à M1437 (§ 4.13) ; prochain numéro **M1438**, prochaine question **Q-299**.
- **Spécification** : `docs/specifications/b6-double-effet-v1.md`, `0.1.10` ; limites au § 10. **Contre-vérification** : `tests/contre_verification/b6/LISEZMOI.md`.
- **Références** : `b91b1ed`, run 51806756275 sur `c54e601` ; visa en commentaire de #427 (8072074778).
- **Commits de la session** : #430 `13273ca`, `9f8a88d` ; #431 `54fc3d2`, `bb4a9dc` ; #435 `8f6cdbc`, `fd89948` ; documentation `133ab58` à `3cdd19a` ; ADR `c6dd66c` ; version `6426c59`.
- **Issues créées** : #435 (fermée par la PR) ; #436 à #443, hors de B6.
- **Escalades, reprises et arrêts** : corps de #427 ; Fable 0/3.
- **Handoff précédent** : `35a7a2d`.

## 5. Skills, agents et workflows suggérés

`architect` (point d'étape, premier commit de la branche suivante), puis, selon la branche choisie, `actuary-approfondi` et `regulatory-approfondi` pour le recensement et les lectures.
