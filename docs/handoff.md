# Handoff — claude/invalidite-passage (13 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `b7bbd25` (dernier commit avant ce handoff). Batteries non lancées localement : la batterie unitaire dure plus d'une heure. CI : le dernier run R complet de la branche est celui de `6a6ea9d` (run 49125680839), entièrement vert : unitaires 4 663 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 210 OK, 1 ATTENDU ; concordance 45 OK ; Invariance du bilan, Contrôles du dépôt et Documents LaTeX verts (journal du job lu le 13/12). Depuis `6a6ea9d`, le seul changement sous `R/`, `tests/`, `inst/` et `DESCRIPTION` est le commentaire de `survie_effet()` venu de `main` (#375, `git diff --stat 6a6ea9d b7bbd25` : `R/engagement.R`, 3+/2−). Les runs de `15e5a62`, `f68f44a` et `4b47368` ont été annulés par les pushes suivants (`cancel-in-progress` de `ci.yml`). **La CI qui fait foi pour les décomptes de départ (0c) est celle du commit de ce handoff.** Décomptes attendus : ceux de `6a6ea9d` (supposé, non remesuré).

## 1. Suite prévue

1. **Relever 0c** sur la CI du commit de ce handoff, puis cocher la case de la fiche (`docs/feuille-de-route.md`, § 1.34). Tant que ce run tourne, ne rien pousser, sinon il est annulé.
2. **Rang 1 (#349, point 1)** : format `anc_600_2` par `coder-approfondi`, circuit 1 (d'office), suivi d'un `audit` léger. Il suit la spécification `docs/specifications/b5b-invalidite-v1.md` (0.1.1, visée), § 2, et la loi fictive du § 2.7 bis : littéraux contrôlés par la somme des effectifs 2 586 271 et le md5 `803eb3c7f408bcb0a7c4b80e7d72cebc`.
3. **Rangs suivants**, dans l'ordre fixé par M1246 : 2 (#356), 3 (#368), 4a à 4c (#377).

## 2. En cours, et pourquoi

Aucun code n'est écrit : la branche ne porte encore que des documents (point d'étape, consignations, `CONTEXT.md`, ADR 0009, spécification).

Points qui ne sont écrits nulle part ailleurs :

- **Points « à établir » de la spécification 0.1.1**, à trancher aux rangs indiqués :
  - lecture de `contrats.date_fin` sous `fin_contrat`, au rang 3 : dernier jour couvert (recommandé) ou fin exclusive ; cas N7b, 14 895,64 contre 14 871,27 ;
  - exigence pour `coder` : l'adaptateur ne transmet pas de tranche vide au noyau (cas N7 sous `fin_contrat`) ;
  - total exact du couple I4, au rang 4b ;
  - invariance des dix-huit couples aux rangs 1 à 4a : supposée, à constater par les batteries.
- **Total attendu du couple I5** : 608 904,401613764 (rentes en service 604 187,701613764, plus arrérages échus 4 716,70). C'est une provision totale nouvelle de `invalidite` : visa du mainteneur au rang 4b, avec tableau avant / après.
- **Écart de lettre de #377** : l'issue écrit « dans les deux référentiels », alors que la branche des rentes ne calcule qu'en comptes sociaux (`R/engagement.R:2468`, `.REFERENTIEL_RENTE`). La lettre de l'issue n'est pas corrigée : la session le fait sur accord du mainteneur.
- **Table de 600-2** : le texte en vigueur est l'art. 61 du règlement ANC 2016-12, validé dans `Gerard-Garey/docu_actu` (`sources/registre.csv`, ligne ANC-600-2-TABLE-2016-12, vérifiée le 02/12/2026) et repris sur ordre du mainteneur (M1255). Les commentaires 7675328069, 7676933499 et 7677789807 de `regulatory` sur #378 concluent à tort que le rectificatif du 3/1/2016 est en vigueur. Le commentaire 7679508739 corrige cette conclusion ; les constats sur pièces restent justes.
- **Environnement cloud** : l'hôte `cclrf.banque-france.fr` a été ajouté à l'environnement « Assurances » à la demande du mainteneur (M1252). Il n'a pas servi : le PDF du CCLRF répond 404.
- **Pièces fournies par le mainteneur**, hors dépôt et perdues avec le conteneur : JO n° 302 du 30/12/2010 (SHA-256 `4d51189a…6bad`), JO n° 302 du 30/12/2015 (`a43a9654…b6b8`), JO n° 2 du 3/1/2016, texte 39 (`352d0142…1576`). Leurs empreintes sont citées sur #378.

## 3. En attente du mainteneur

- **Issue proposée par `actuary-approfondi`, non créée** :
  - titre : « D09 : montant nul d'ouverture_service sous règle forfaitaire, non signalé » ;
  - libellé : `needs-triage` ;
  - corps : mesure M10 de la spécification 0.1.1, § 6. Sur I3, une ouverture à montant nul est valorisée 0 sans refus ni signalement : −636,30 pour K7, −1 151,40 pour K9 ;
  - destination proposée : lot B5ar (M1241).
- **Correction de la lettre de #377** (voir rubrique 2).
- **Visa du total de I5** au rang 4b.
- **Fermeture de #378** après la fusion, par un commentaire qui cite les commits de correction (M1257). Ces corrections viennent en 0b (spécifications) et au passage de `docwriter`.

## 4. Renvois

- **PR #373** (brouillon) : `Closes` #376, #349, #356, #368, #377, et journal du 13/12/2026.
- **Fiche** : `docs/feuille-de-route.md`, § 1.34 ; décisions **M1237 à M1260**, prochain numéro **M1261**. Compteur Fable : 0/3.
- **Correctifs rapides fusionnés** : #374 (délai de la CI porté à 180 minutes, `Refs #372`) et #375 (fermeture de #369).
- **Issues créées le 13/12/2026** : #376, #377, #378.
- **Spécification** : `docs/specifications/b5b-invalidite-v1.md`, versions `f68f44a` (0.1.0) et `b7bbd25` (0.1.1). Les mesures M2 à M10 y sont citées (§ 11). Leurs scripts étaient dans le répertoire temporaire de la session et ont disparu avec le conteneur.
- **ADR 0009** : annotations du 13/12/2026 (`09cbec2`, `aa3569e`).
- **Handoff précédent** : `416237f` (fin de B5a).

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` (circuit 1, d'office) pour les rangs 1 à 4, puis `audit` léger après chaque rang.
- `regulatory` en aval aux rangs 1 et 4b, pour le contrôle de conformité.
- `docwriter` une seule fois, en fin de branche (règle 9). Son passage couvre :
  - le point (4) de #376 (`doc_outil_prov_vie.tex:9151-9165`, M1243) ;
  - les écarts listés dans #378 et au § 2 de la spécification ;
  - la limite emprunteur (M1259).
- Aucun workflow.
