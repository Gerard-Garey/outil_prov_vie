# Handoff — claude/invalidite-a-constituer (22 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `eb54b54` (dernier commit avant ce handoff ; tests seuls ; dernier commit de code du moteur `f9c037f`). Batteries (conteneur, `LC_ALL=C.UTF-8`, arbre de `eb54b54`, rapportées par `coder`) : reproductibilité **242 OK, 0 ECHEC, 1 ATTENDU** (#262) ; concordance `--strict` **45 OK** ; `base_construite_invalidite.R` seul **76 OK** (recoupé par `audit`) ; **batterie unitaire complète interrompue** après 39 min, à 583 OK et 0 ECHEC, sans bilan. CI : `f44b597` (même moteur, sans le test ajouté) **entièrement verte** (4 jobs) ; celle de `eb54b54` n'était pas terminée à l'écriture ; la CI qui fait foi est celle du commit de ce handoff.

**Attention, conteneur** : la locale par défaut est `C` ; lancer les batteries sous `LC_ALL=C.UTF-8` (#407). Les batteries complètes durent plus que la limite d'environ 2 h d'une tâche de fond : se fier à la CI pour la batterie unitaire d'un seul tenant.

## 1. Suite prévue

Branche `claude/invalidite-a-constituer` (B5f), PR brouillon **#402**, fiche `docs/feuille-de-route.md` § 1.36 (prochaine étape à jour en `6871c90`) ; spécification `docs/specifications/b5f-invalidite-a-constituer-v1.md` **0.1.5**. Tous les rangs de code sont faits (0 à 4), la revue finale complète aussi, et la réserve m-a est levée (`eb54b54`). Le mainteneur a demandé l'arrêt après m-a : **`docwriter` n'a pas été lancé**.

1. Vérifier la CI du commit de ce handoff.
2. **Passage unique de `docwriter`** (règle 9) : un commit `docs:` par issue (#381, #332, #392, #385, #395, #370). Point de départ : les surfaces d'impact documentaire des messages de commit de la branche (`git log origin/main..HEAD`), et la liste de l'audit de la revue finale (rubrique 2).
3. Puis : erratum **0.1.6** de la spécification par `actuary-approfondi` (liste dans la fiche § 1.36, case « erratum `0.1.6` ») ; validation du diff documentaire par `actuary-approfondi` et `regulatory` (143-12) ; annotations de fin de branche par `architect` (ADR 0014, 0010, 0011, 0009, 0007 ; `CONTEXT.md:120`) ; relèvement de version **0.33.0** (`repo:`) ; corps de #402 (un `Closes` par ligne, journal) ; handoff de fin de branche, `bash .claude/outils/controle_handoff.sh origin/claude/invalidite-a-constituer` au statut 0, CI verte, sortie du brouillon.

## 2. En cours, et pourquoi

- **Aucun travail non commité.**
- **Liste pour `docwriter`** issue de la revue finale (audit sur `2bbbb9a`, scripts perdus avec le conteneur ; non recopiée ailleurs) :
  1. `doc_outil_prov_vie.tex:9816-9819` : limite « aléa viager … issue 332 » levée (`variance_processus = s2 + v̄` ; part d'estimation `s2/n_u` ; v̄ non restitué à part, #404) ;
  2. `:9066-9071` : `invalidite_sans_rente_en_service` émis par `rentes_a_constituer` (grain dossier, six causes, `depassement` TRUE), plus par `rentes_en_service` ;
  3. `:10286-10288` : « renvoyé à une branche suivante (ligne B5f) » pour l'incertitude d'`invalidite_en_attente` à réécrire (#404) ;
  4. `:5787`, `:5789` : « l'État français », attribution au JO (#395) ; citations de 143-12 selon le JO (ordre « en incapacité de travail et en invalidité », chapeau « ces autres prestations ») aussi dans `CONTEXT.md:120`, ADR 0009 (l. 132, 200), `b5e-invalidite-attente-v1.md:167`, `feuille-de-route.md:1361` (#395) ;
  5. `:9185-9192`, `:5885-5898` : les deux exclusions du dernier alinéa de 143-12 et leur source (#385) ; paraphrase « emprunteur » dans `b5b-invalidite-v1.md` (l. 286, 465, 524) et `b5f-…-v1.md:521` ;
  6. poste `invalidite/rentes_a_constituer` (catalogue, plan : `debut_service = entree_etat`, `.DEBUTS_SERVICE` nommé, `.v_debut_service()`, `part_securite_sociale_invalidite`, `ecart_age_conjoint` non exigé ; population, arrêts dont la lecture par dossier possible de `f9c037f` ; ordre des indicateurs ; poste exigé) ;
  7. fonctions absentes : `.moment2_rente`, `.colonne_moment2`, `.variance_rente`, `.TOLERANCE_VARIANCE_RENTE`, `.sans_rente_en_service`, `.v_debut_service` ;
  8. arguments et colonnes nouveaux : `vap_rente(second_moment)`, `.rentes_calcul(second_moment)`, `.horloge_rente(controles_seuls)`, `.statut_service(sortie)`, `rentes_a_date()$dossiers$classe_dossier`, `indemnites_a_date()$dossiers$deces_non_determine` ; naissance admise NA sans survie lue (#381) ;
  9. clé `id_dossier` des lignes `hors_axes_derniere_valeur` de toutes les rentes (M1368) ; non-restitution pour `rente_conjoint` / `rente_education` (#410) ; gardes d'erreur interne de `.rentes_calcul()` (paliers d'âge du bénéficiaire assuré, second moment).
- **Signalement inchangé** : `.TOLERANCE_LOI_ENFANT` et `.TOLERANCE_VARIANCE_RENTE` valent toutes deux 1e-12 (handoff `e5d1a96`) ; aucune décision demandée.
- **Pistes écartées** (avis d'`actuary-approfondi`, consignés dans M1369 et dans le message de `f9c037f`) : CR1 et CR3 de `/code-review` sont des faux positifs (conformes aux § 4.2 et § 4.12) ; la garde CR2 n'est pas limitée à `p6` (le montant d'une rente en service sous `deduction_securite_sociale` est net : le défaut vaudrait aussi en service — *hypothèse* à confirmer par `actuary`, non bloquante).

## 3. En attente du mainteneur

- **Reprise de la fin de branche**, à partir du passage de `docwriter` (rubrique 1, étape 2).
- **Correctif rapide de #398** (M1326) et **#407** candidate : toujours en attente de la commande du workflow `circuit-technique`.
- Complément posté sur #407 (M1363) : inchangé.

## 4. Renvois

- **PR #402** : corps périmé (*mesuré*) : liste des commits arrêtée à `d7bcd5b`, « Résultats modifiés : Aucun » à remplacer par le tableau visé (M1364), aucune ligne `Closes #395` (à ajouter ou non selon M1323 à M1327 et la fiche) (le journal à jour est dans la fiche § 1.36, `6871c90`) ; sortie du périmètre de l'invalidité décidée par le mainteneur (M1368 : `rente_conjoint`, `rente_education`) à y noter.
- **Commit de cette session** : `eb54b54` (m-a : EVF2B, DF2, dans E18 ; décision du mainteneur du 22/12/2026, option « ajouter le test » ; `coder`, puis `audit` léger conforme sans constat). À porter à la fiche § 1.36 (m-a y est encore ouverte) par `architect`, avec les annotations de fin de branche.
- **Commits de la session précédente** : `74597c1` rang 3b (visa M1364) ; `3d5399f` rang 3c (run 50796512444) ; `b6ba6ff` (M1364 à M1367) ; `6e445a8` C1 (M1366, M1368) ; `d02ed70` #385 ; `2bbbb9a` #395 ; `f9c037f` M1 de la revue finale (M1369) ; `6871c90` (M1368, M1369).
- **Décisions** : M1364 à M1369 au § 4 de `docs/feuille-de-route.md` ; prochain numéro **M1370**, prochaine question **Q-269**.
- **Issues créées sur accord** : #409 (deux dossiers d'un même sinistre valorisés deux fois), #410 (lignes hors axes non restituées pour `rente_conjoint` / `rente_education`) ; commentaires sur #397 (issuecomment-7911347458) et #410 (issuecomment-7922271411).
- **Handoff précédent** : `f44b597`.

## 5. Skills, agents et workflows suggérés

- `docwriter` (passage unique, un commit `docs:` par issue), puis `actuary-approfondi` (validation du fond et erratum 0.1.6) et `regulatory` (143-12, #385, #395).
- `architect` (fiche de base) pour les annotations de fin de branche et les consignations.
- Batteries longues : en tâche de fond ; se fier à la CI pour la batterie unitaire complète ; surveiller un run par une boucle `gh api` en arrière-plan.
