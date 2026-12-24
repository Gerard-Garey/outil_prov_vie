# Handoff — claude/double-effet (24 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `69b44d0`. **CI de cette tête non lue** (un passage dure de 1 h 15 à 2 h 20) ; dernière CI verte complète : `0c390a3` (rang 1), unitaires **5 248 OK**, 0 ECHEC, 5 ATTENDU ; reproductibilité **258 OK**, 1 ATTENDU ; concordance **45 OK**. Le rang 2 (`40fadbe`) n'est vérifié qu'en local : fichiers de tests touchés à 0 ECHEC, concordance 45 OK, 24 couples `identical()` hors empreinte du code ; `donnees.R` en entier et la reproductibilité sur l'état final restent à la CI.

**Conteneur** : `export LC_ALL=C.UTF-8` avant toute batterie, y compris dans les consignes aux agents. La batterie unitaire complète dépasse 2 h : fichiers ciblés par lots, le reste à la CI. Un push annule le run en cours.

## 1. Suite prévue

Branche **B6** (double effet), PR brouillon **#427**. Rangs 1 (#325) et 2 (#423) faits.

1. Lire la CI de la tête ; tout ECHEC se corrige avant le rang 3.
2. **Rang 3, #429** : état du dossier double effet, suivi du conjoint, dernière information (`docs/specifications/b6-double-effet-v1.md`, § 3), par `coder-approfondi` (circuit 1), puis `audit` léger et `actuary`.
3. Puis rangs 4a, 4b (#430) et 5 (#431), régénération des références sur la CI, et fin de branche (plan : fiche § 1.38, P1).

Les spécifications sont visées : aucun visa n'est attendu avant le code. Le prochain visa porte sur les **totaux mesurés de E1 et E2**, au rang 5 (prévus : 665 278,30 et 697 201,81 €).

## 2. En cours, et pourquoi

Rien d'engagé. Quatre points d'`architect-approfondi` à donner à `coder-approfondi` :

- **Rang 3** : un second décès appris par un autre dossier (cas N13) laisse le dossier `ouvert` dans l'automate, mais le range dans `capitaux_dus`. Écrire ce partage une seule fois, lu par les trois postes.
- **Rang 4b** : le pas des lois (`R/calculer_provisions.R`, vers l. 489) et le nœud `surmortalite` (`R/plan.R`, vers l. 944) sont écrits pour un seul usage nommé. En faire une liste par usage, non une seconde condition.
- **Rang 4b** : `garantie_plusieurs_beneficiaires()` s'arrête sur une garantie sans flux `rente_periodique` ; ne pas l'appeler pour `double_effet`.
- **Rang 4b** : `tests/unitaires/plan.R` (vers l. 268) emploie `double_effet` comme garantie hors du catalogue ; lui donner un code étranger au dictionnaire.

**Une fonction nouvelle de `R/` fait échouer la concordance** tant qu'elle n'est pas au tableau de `docs/latex/doc_outil_prov_vie.tex` : commit `docs:` minimal aussitôt (fait aux rangs 1 et 2). Le compiler : un nom d'argument long déborde de sa colonne et la CI refuse tout `Overfull`.

**Pour `docwriter`, en fin de branche** : surfaces d'impact dans les messages de `ce5a185` et `40fadbe` ; en plus, « seule imputation d'une naissance sous D03a » à préciser (« à partir d'un âge »), au tableau d'`engagement`.

**Preuve des 24 couples** : comparaison avant / après de `calculer_couple(entrees_couple(i))` sur `COUPLES_REFERENCE` (`tests/references.R`), avec deux installations du package. Les scripts étaient hors du dépôt et disparaissent avec le conteneur ; ceux de la contre-vérification sont dans `tests/contre_verification/b6/`, en l'état, chemins à adapter au rang 4a.

**`docu_actu`** (dépôt **privé**) n'est plus nécessaire au code : le recensement et la spécification en ont tiré ce qu'il fallait. Rien de son contenu n'entre dans ce dépôt public.

## 3. En attente du mainteneur

1. **Rangement de #432, #433 et #434**, proposé à la feuille de route (§ 3), à trancher au prochain point d'étape.
2. **Issue proposée, non créée** : « maintien de la garantie décès : hypothèse D03g d'un événement d'IAD caché non signalée ». Fixation sans date de saisie, délai de 400 jours : `hypotheses_defaut` est vide au lieu de `D03g` ; montant et statut justes. Cause : `.lectures_maintien()` écarte un type d'événement masqué. Antérieur à #423, confirmé par l'audit, mineur.

Questions ouvertes, sans blocage, pour `actuary` :
- identifiant publié par la temporaire décès arrêtée sur une version de garantie invisible, contrat ou dossier (spécification, § 2.1) ;
- lecture large des hypothèses : capital fixé sous D03g puis clôture `regle` sans hypothèse, statut `jugement_expert` à montant inchangé (audit de #423, Q1).

Mineur, hors périmètre : l'en-tête de `dossiers_garantie_invisible()` (`R/donnees.R`) la dit appelée par la seule famille `engagement` ; `triangle` et `risque_en_cours` la lisent aussi.

## 4. Renvois

- **Fiche et plan** : `docs/feuille-de-route.md`, § 1.38 ; décisions **M1405 à M1420** (§ 4.13) ; prochain numéro **M1421**, prochaine question **Q-296**.
- **Spécification** : `docs/specifications/b6-double-effet-v1.md`, `0.1.2` ; recensement `recensement-methodes-v1-double-effet.md` ; lectures `docs/recherche/2026-12-24-lectures-regulatory-b6-0r.md`.
- **ADR annotés** (rang 0) : 0005, 0007, 0010, 0014 ; 0011 en fin de branche.
- **Commits** : #325 `ce5a185`, `0c390a3` ; #423 `40fadbe`, `f7ba55d` ; fusion de `main` `1904f27`.
- **Fusionnée** : #428 (#417). **Issues créées** : #429 à #434. **Escalades** : corps de #427 ; Fable 0/3.
- **Handoff précédent** : `8602c8f`.

## 5. Skills, agents et workflows suggérés

`coder-approfondi` (rangs 3 à 5), `audit` léger après chacun, `actuary-approfondi` pour la validation de fond, `regulatory` en aval des rangs 4b et 5. En fin de branche : `docwriter`, puis revue finale complète et `/code-review`.
