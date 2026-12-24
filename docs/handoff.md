# Handoff — claude/double-effet (24 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `91bb3ba` ; aucun code modifié depuis `main` (`3813671`). CI de `91bb3ba` verte, quatre jobs : unitaires **5 244 OK**, 0 ECHEC, 5 ATTENDU ; reproductibilité **258 OK**, 0 ECHEC, 1 ATTENDU ; concordance `--strict` **45 OK**. Ce sont les décomptes attendus à l'étape 0c de la fiche.

**Conteneur** : locale `C` par défaut. Avant toute batterie, `export LC_ALL=C.UTF-8`, y compris dans la consigne donnée à un workflow : dans celui de #417, l'agent des batteries ne l'a pas appliqué. La batterie unitaire complète dépasse la limite de 2 h des tâches de fond : la lancer par lots, ou s'en remettre à la CI. Un push annule le run de CI en cours.

## 1. Suite prévue

Branche **B6** (double effet), PR brouillon **#427**. Le plan 0a est **proposé, non décidé**. Première action : obtenir les réponses à Q-282, Q-283 et Q-284 (rubrique 3), puis, si l'option (a) est retenue partout :

1. créer les issues D-1, D-2 et D-3 (textes : fiche § 1.38, plan, P5) et écrire les lignes `Closes` de #427 ;
2. faire consigner les réponses par `architect`, à partir de **M1405**, et cocher 0c ;
3. lancer 0r : lectures R-1 à R-4 (`regulatory-approfondi` ; plan, P4), dont R-1 pour #425.

Aucun code avant les visas 0d-1 (recensement) et 0d-2 (spécification).

## 2. En cours, et pourquoi

**Correctif rapide #417**, PR brouillon **#428** (`claude/correctif-417-zeros`, `fbda004`), partie de `main`. Le workflow a fini en `arrete`, l'audit et les batteries se contredisant. Cause : trois messages accentués de `base_construite_maintien.R`, fichier non modifié, comparés sans locale UTF-8 ; ils passent en `C.UTF-8`. Il manque une passe unitaire d'un seul bloc : la CI de #428 la donnera (en cours à la rédaction). Si elle est verte, sortir #428 du brouillon ; après sa fusion, fusionner `main` dans B6.

**`docu_actu`** (dépôt **privé**, source du recensement) : rattaché à cette session et cloné hors du dépôt. Une session nouvelle doit le rattacher de nouveau (`add_repo`, lecture). Ce dépôt-ci est public : règles d'emploi au plan, P3.

## 3. En attente du mainteneur

1. **Q-282** : découpe du double effet en B6, B6b et B6c ; limites du contrat et portabilité en B7, catastrophe en B3c. Recommandé : (a).
2. **Q-283** : périmètre de B6 (#325, #423, D-1, D-2, D-3) et création des trois issues. Recommandé : (a).
3. **Q-284** : base construite à la main plutôt qu'extension du simulateur. Recommandé : (a).
4. **Fusion de #428**, une fois sa CI verte.
5. **Deux issues proposées, non créées** (constats mineurs de l'audit de #417) :
   - « tests : zéros attendus encore comparés sous une tolérance non nulle » : six appels de `base_construite_arret.R` (lignes 1072, 1086, 1438, 1443, 1512 et 1527 à `fbda004`), 69 sur l'ensemble des tests selon `tests/controles/recensement_tolerances.R` ; trier les zéros exacts et les zéros numériques ;
   - « tests : trois vérifications de `base_construite_maintien.R` (l. 53, 327, 549) échouent sous locale `C` » : même défaut que #407, fermée ; soit les aligner, soit exiger une locale UTF-8 dans la batterie.
6. **Branche distante `claude/peaceful-bell-jekplw`** (branche assignée au démarrage, sans commit propre) : sa suppression a échoué depuis la session ; à supprimer à la main.

## 4. Renvois

- **Fiche et plan** : `docs/feuille-de-route.md`, § 1.38 ; questions, § 4.4 ; décisions **M1396 à M1404**, § 4.12 et § 4.13 ; prochain numéro **M1405**, prochaine question **Q-285**.
- **Commits** : point d'étape `013ca92` ; seuils de la revue de version `39d1a9e` ; plan 0a `91bb3ba`.
- **Issues** : créées, #423 à #426 ; fermée, #421 (doublon de #403) ; commentaires sur #297, #401 et #403.
- **Escalades et arrêts** : corps de la PR #427 ; Fable 0/3.
- **Handoff précédent** : `324ff1a`.

## 5. Skills, agents et workflows suggérés

`architect` (consignation des réponses), `regulatory-approfondi` (0r), puis `actuary-approfondi` (0b : recensement, puis spécification). `coder-approfondi` seulement après les visas.
