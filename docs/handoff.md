# Handoff — claude/invalidite-a-constituer (21 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `26a3b85` (dernier commit avant ce handoff ; rang 3a fait en `203812d`). Batteries sur le code `R/` de `203812d` (avant les seuls ajouts de tests), `LC_ALL=C.UTF-8`, conteneur : unitaires **4958 OK, 0 ECHEC, 5 ATTENDU** ; reproductibilité **234 OK, 0 ECHEC, 1 ATTENDU** (#262) ; concordance `--strict` **45 OK** (rapportées par `coder-approfondi`, recoupées par `audit` sur la reprise). Fichier touché `tests/unitaires/base_construite_invalidite.R` seul, arbre final, **mesuré par la session** : 56 OK sous `C.UTF-8` ; 54 OK, 2 ECHEC sous `C` (antérieurs, #407). CI : `3a912e2` et `063e34f` **vertes** ; `203812d` en cours à l'écriture ; aucun run sur `26a3b85` à l'écriture (`gh api …/commits/26a3b85/check-runs` vide) : la CI qui fait foi est celle du commit de ce handoff.

**Attention, conteneur** : la locale par défaut est `C` depuis un redémarrage ; lancer les batteries sous `LC_ALL=C.UTF-8` (sinon une trentaine d'ECHEC d'encodage, #407).

## 1. Suite prévue

Branche de travail `claude/invalidite-a-constituer` (B5f), PR brouillon **#402**, fiche `docs/feuille-de-route.md` § 1.36 ; lettre : `docs/specifications/b5f-invalidite-a-constituer-v1.md` **0.1.5**.

1. Vérifier la CI du commit de ce handoff (et de `203812d`).
2. Poser au mainteneur la question en attente (rubrique 3 : issue d'`audit` sur deux dossiers d'un même sinistre).
3. **Rang 3b** (#392, poste) : `coder-approfondi` (circuit 1, d'office). Lettre § 4.12 à § 4.17, § 5.2 à § 5.6, plan 0a ligne `| 3b |` (fiche § 1.36) **annoté** : l'indicateur `invalidite_sans_rente_en_service` n'est plus retiré mais émis par le poste `rentes_a_constituer`, au grain du dossier (M1353, revient sur M1340). Reste à faire, relevé par `coder-approfondi` au rang 3a : ligne `invalidite,rentes_a_constituer` de `postes.csv` et `lectures.csv` (dont `parametres.valeur`, sinon D09 arrête DN11) ; `.engagement_rentes_a_constituer()` : méthode sans champ (`dc[[""]]`) et lecture de `$indicateurs` de `.rentes_constituer_calcul()` (rendu au rang 3a, non lu) ; retrait de l'émission de l'indicateur par `.rentes_calcul()` ; `entree_etat` dans `.DEBUTS_SERVICE` (`R/plan.R`) ; base `construite-invalidite-02`, couple I7 déclaré `a_produire`, plans de I4 et I5 étendus ; `tests/references.R`, script de bases. Tableau avant / après remesuré dans le package ; `regulatory` en aval (rattachement, 143-12) ; `actuary` valide ; **visa du mainteneur** (I5 : 608 904,40 → 737 520,66 *prévu* ; I4 cellule nouvelle ; I7 nouveau ; lignes d'indicateur de I4, I5, I7 selon § 5.6 de la 0.1.4).
4. Puis rang 3c (références sur la CI seule, workflow `regenerer-references.yml` par `gh api -X POST …/actions/workflows/regenerer-references.yml/dispatches -f ref=<branche>`, candidat comparé au tableau visé, arbre placé octet pour octet, commit `tests:` enfant direct du commit calculé : modèle `3a912e2`), rang 4 (#385, #395, commentaires de code, circuit 3), `docwriter`, revue finale, handoff de fin de branche.

## 2. En cours, et pourquoi

- **Aucun travail non commité.**
- **Rang 3a** : quatre questions de fond (Q1 à Q4) et trois constats majeurs d'`audit` (C1 à C3) ont fait naître QB5f-14 à QB5f-22, toutes tranchées par le mainteneur le 20/12/2026 (spécification 0.1.4 `f7d96c7`, 0.1.5 `063e34f` ; M1351 à M1361). Le désaccord `actuary` / `audit` sur « dossier non clos » est soldé par QB5f-18 (a). Le détail du circuit est dans le message de `203812d`.
- **Signalement au mainteneur, sans changement** (rang 2b, `ed69b5b`) : `.TOLERANCE_LOI_ENFANT` et τ = `.TOLERANCE_VARIANCE_RENTE` valent toutes deux 1e-12 ; l'invariant testé est `<=` (marge mesurée ~1,5e-16) ; la marge de 1e-14 recommandée par `actuary` demanderait de changer une constante, décision du mainteneur non demandée à ce jour.
- **Points pour `docwriter`** (fin de branche) : surfaces d'impact documentaire dans les messages de `ed69b5b` et `203812d`, dont `doc_outil_prov_vie.tex:9816-9819` (limite « aléa viager … issue 332 » devenue fausse pour P7) et la limite de P7 sous `origine_survie = "arrete"` (échus tenus pour certains).
- Scripts de mesure des agents sous le répertoire temporaire de session : perdus avec le conteneur ; conclusions dans les messages de commit.

## 3. En attente du mainteneur

- **Issue proposée par `audit`, non créée** : deux dossiers de la garantie `invalidite` sur un même sinistre sont valorisés deux fois en S2a (mesuré : 257 232,52 = 2 × F1, sans signal) ; défaut de données hors du diff ; les rentes en service se comportent de même. Libellés proposés `bug`, `needs-triage`.
- **Complément posté sans accord préalable** sur #407 (issuecomment-7896371962 : deux tests de `base_construite_invalidite.R` en échec sous locale C) ; signalé, consigné M1363 ; à retirer si le mainteneur le souhaite.
- **Correctif rapide de #398** (M1326) : toujours en attente de la commande du workflow `circuit-technique`. **#407** est candidate au même traitement.
- Pièces 0r et commentaires de `regulatory-approfondi` sur #298 et #13 : inchangés depuis le handoff précédent (`54b0964`).

## 4. Renvois

- **PR #402** : journal à compléter des étapes de cette session (rangs 2b à 3a ; le journal à jour est dans la fiche § 1.36, `26a3b85`).
- **Commits de la session** : `68ed606` (M1350) ; `ed69b5b` rang 2b ; `3a912e2` rang 2c (run 50630239495) ; `f7d96c7` spécification 0.1.4 ; `2a2629d` (M1351 à M1360) ; `063e34f` spécification 0.1.5 ; `203812d` rang 3a ; `26a3b85` (M1361 à M1363).
- **Décisions** : M1350 à M1363 au § 4.12 de `docs/feuille-de-route.md` ; prochain numéro **M1364**, prochaine question **Q-269**.
- **Issues créées sur accord** : #406 (D07a des rentes en service, mois au lieu du jour), #407 (tests sous locale C), #408 (lecture du délai de rechute par les postes de rentes) ; commentaire sur #405 (issuecomment-7893059376).
- **Handoff précédent** : `54b0964`.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` (circuit 1, d'office) pour le rang 3b, puis `audit` léger, `regulatory` (rattachement, 143-12) et `actuary` (tableau) en aval ; visa du mainteneur avant tout commit qui change une provision totale.
- `actuary-approfondi` pour toute question de fond qui naîtrait du rang 3b (pattern de cette session : questions → avis → décision → erratum de la spécification rédigé par `actuary-approfondi`, versé par la session → consignation par `architect` → reprise unique de `coder`).
- `architect` (fiche de base) pour les consignations.
- Batteries longues (> 30 min) en tâche de fond ; surveiller la fin d'un run CI par une boucle `gh api` en arrière-plan (un redémarrage du conteneur l'interrompt : la relancer).
