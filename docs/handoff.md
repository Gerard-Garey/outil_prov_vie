# Handoff — claude/invalidite-passage (14 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `94687c5` (dernier commit avant ce handoff). Batteries complètes non relancées par la session sur cette tête (plus d'une heure) ; rapportées par `coder-approfondi` sur l'arbre du rang 3 : unitaires 4758 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 210 OK, 1 ATTENDU ; treize contrôles au statut 0 ; dix-huit couples `identical()` hors `fiche$empreintes$code`. Concordance `--strict` remesurée par la session avant le commit du rang 3 : 45 OK, 0 ECHEC. CI : dernier run complet terminé, celui de `047aa31` (run 49331422693, rang 2), quatre jobs verts : unitaires 4733 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 210 OK, 1 ATTENDU ; concordance 45 OK (journal lu le 14/12). Le run de `94687c5` (49385234027) sera annulé par le push de ce handoff : **la CI qui fait foi pour les rangs 1 à 3 est celle du commit de ce handoff.**
>
> *Écart de décompte, mesuré* : la CI compte 13 tests unitaires de moins que les journaux locaux de `coder-approfondi` (4713 contre 4726 au rang 1, `85a3735` ; 4733 contre 4746 au rang 2). *Supposé* : les treize scripts de `tests/controles/` sont comptés dans la batterie locale, et non dans le job « Tests » de la CI. Décompte attendu sur la CI du handoff : 4745 OK, 0 ECHEC, 5 ATTENDU (4758 − 13, *supposé*).

## 1. Suite prévue

1. **Relever la CI du commit de ce handoff** (décomptes ci-dessus). Un écart est un point d'arrêt.
2. **Faire consigner le rang 3 dans la fiche** (`architect`, routine) : la case « Prochaine étape » du § 1.34 de `docs/feuille-de-route.md` s'arrête à l'audit de la reprise du rang 2. Rangs 2 et 3 commités, spécification 0.1.4, aucune décision M nouvelle depuis M1268 (prochain numéro **M1269**).
3. **Rang 4a (#377)** par `coder-approfondi` (circuit 1, d'office) : catalogue (garantie `invalidite`, usage `maintien_invalidite`, poste `rentes_en_service`), adaptateur des rentes en service paramétré sans seconde implémentation, ancre au pas `an`, et **contrôle du pas dans `resoudre_tables()`** (M1266 : une table dont le pas diffère de celui de l'usage est refusée `plan_invalide`). Spécification § 5.1 à 5.4, errata 0.1.2 du § 5.6. Critère d'arrêt P3 bis point 2 : les trois dossiers `invalidite` de `v1-modeste-08` ne doivent changer aucun des dix-huit couples.
4. **Rang 4b**, puis **visa du mainteneur** sur le tableau avant / après de la provision totale nouvelle de `invalidite` (couple I5, attendu 608 904,401613764, spécification § 5.10 bis), puis **4c** (références produites par la CI).

## 2. En cours, et pourquoi

Rien d'engagé hors commits. Points écrits nulle part ailleurs, ou dispersés :

- **À brancher au rang 4b** (comptes rendus de `coder-approfondi` et avis d'`actuary`) :
  - D03a : déclarer `age_entree_d03a` au schéma du poste ; reprendre `d03a_u` et `attente_d03a` dans l'adaptateur des rentes ; appeler `.age_entree_d03a()`, `naissance_imputee_d03a()` puis `.refuser_lecture_d03a()` après les autres refus de lecture du poste. Le schéma `vap_rente` est commun aux rentes de conjoint et d'éducation : avis d'`actuary`, admettre le paramètre seulement quand l'état payeur du flux `rente_periodique` a `individu = assure` (`etats.csv`, `flux.csv`), le refuser ailleurs (`plan_invalide`), et conditionner de même l'exigence d'`ecart_age_conjoint` dans `.v_rentes_hypotheses()` (`R/plan.R`, vers l. 1004 ; *lu, non mesuré*), sans quoi un plan qui déclare D03a `regle` pour `tous` et la garantie `invalidite` deviendrait `plan_incomplet`.
  - #368 : un seul appel de `.contrat_individuel_termine()` dans le bloc commun de l'adaptateur des rentes, fin appliquée avant le noyau (les deux postes lisent le même échéancier) ; aucune tranche vide au noyau (cas N7 sous `fin_contrat` : unité à 0, ligne d'indicateur maintenue) ; une ligne d'indicateur par unité et par poste ; refus R1 au même rang que dans le poste des indemnités journalières. Valeurs à remesurer : N7b 14 895,6411248472 (M1261), N7 sous `maintien` 36 450,3516677502. Le critère N7 du § 4.3 est reporté au rang 4b (erratum 0.1.4).
- **Constats mineurs gardés pour la revue finale** (règle 10) :
  - rang 1, N1 (`audit`) : le refus d'une classe ouverte au-delà de la dernière ligne fermée + 1 dit « ligne finie avant la borne » et ne nomme pas l'âge fautif (`R/tables.R`, `.controler_anc_600_2()`, contrainte 10) ;
  - rang 2 : ordre R1 de D03c avant R1 de D03a et cas S3 sous D03a non testés (mesurés justes par `audit`) ;
  - rang 3 : couple R1 de D03c et R1 de #368 non testé ;
  - commentaire de `naissance_imputee_d03a()` (`R/engagement.R`, vers l. 1548) : citer aussi `plus_proche`.
- **Questions de fond ouvertes, non bloquantes** (pour `actuary` à la revue finale) : D03a déclarée `regle` pour un autre poste seulement arrête l'unité (`parametre_non_determine`), alors que D03c lève un R2 `declaration_manquante` dans le même cas (comportement antérieur à la branche) ; portée de #368 sur une `date_fin` future visible (résiliation programmée), conforme à la lettre du § 4.2.
- **Pour `docwriter`** (passage unique de fin de branche) : surfaces d'impact listées dans les messages de `85a3735`, `759a35b`, `3fa48f1` ; M1268 (600-2 nommée « loi de maintien en invalidité » comme qualification) ; E1 de `regulatory` (citer « art. 600-2 dans sa rédaction issue de l'art. 61 du règlement 2016-12 ») aussi au § 2.1 de la spécification ; fiche « Âge par défaut d'un enfant » (une seule implémentation, désormais aussi pour l'assuré) ; largeurs du tableau des constantes de `donnees` portées à 6,9/8,2 cm (`94687c5`) : à noter ou non dans `docs/latex/CONVENTIONS.md`.

## 3. En attente du mainteneur

- **Visa du total de I5** au rang 4b (tableau avant / après).
- **Fermeture de #378** après la fusion, par un commentaire qui cite les commits de correction (M1257).
- Rien d'autre : les issues proposées pendant la session ont été créées sur accord (#379, #380, #381).

## 4. Renvois

- **PR #373** (brouillon) ; journal mis à jour jusqu'au rang 1 (le journal des rangs 2 et 3 est à compléter, avec la note de M1266 déjà faite).
- **Commits de la session** : `0bce599` (0c, M1261 à M1263) ; `e7200a3` (spécification 0.1.2, amendement des axes, M1264) ; `21cacc6` (M1264 à M1266) ; `85a3735` (rang 1, #349) ; `ea7d00e` (spécification 0.1.3) ; `3ae9153` (M1267, M1268) ; `759a35b` (rang 2, #356) ; `047aa31` (concordance, #356) ; `6ddf155` (spécification 0.1.4) ; `3fa48f1` (rang 3, #368) ; `94687c5` (concordance, #368).
- **Décisions** : M1261 à M1268 (`docs/feuille-de-route.md`, § 4.11) ; prochain numéro **M1269**.
- **Issues créées le 14/12/2026** : #379 (D09, montant nul d'`ouverture_service`), #380 (axe démesuré), #381 (S3 et S4, naissance non lue) ; commentaire 7689308998 sur #377 (comptes sociaux seuls).
- **Spécification** : `docs/specifications/b5b-invalidite-v1.md`, version **0.1.4**.
- **Handoff précédent** : `8e054e5`.

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) pour la consignation du rang 3 ; `coder-approfondi` (circuit 1, d'office) pour les rangs 4a et 4b, `audit` léger après chacun, `actuary` en aval, `regulatory` en aval au rang 4b (rattachement, 143-12).
- Fin de branche : `audit` avec `effort: "high"` sur `git diff main...HEAD`, puis `/code-review` ; `docwriter` une seule fois ; validation du diff documentaire par `actuary-approfondi` et `regulatory`.
- Aucun workflow.
