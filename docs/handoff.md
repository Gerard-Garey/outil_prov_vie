# Handoff — claude/tardifs-rentes (9 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `a7c4b52` (dernier commit avant ce handoff ; annotations d'`architect`).
>
> **CI de `a7c4b52`** (run 48375923011) : quatre jobs verts (« Contrôles du dépôt », « Tests (R 4.3.3) », « Documents LaTeX », « Invariance du bilan (R 4.3.3) »). Lignes « Bilan » du job « Tests (R 4.3.3) » (148560531317) : unitaires 4 438 OK, 0 ECHEC, 5 ATTENDU, 0 SUCCES INATTENDU ; reproductibilité 188 OK, 0 ECHEC, 1 ATTENDU (#262), 0 SUCCES INATTENDU ; concordance `--strict` 45 OK, 0 ECHEC.
>
> Batteries sur le poste de la session : non relancées sur `a7c4b52` (les commits postérieurs à `92d5c13` ne touchent ni `R/` ni `tests/`) ; la CI ci-dessus en tient lieu.

## 1. Suite prévue

La branche est terminée (`docs/feuille-de-route.md`, § 1.31, plan P1 à P4 faits ; P4.5 = ce commit). Le mainteneur relit la PR #324 et la fusionne (commit de fusion). Ensuite :

1. Vérifier que #266, #276, #326, #327 et #328 sont fermées.
2. Point d'étape d'`architect`, premier commit de la branche de travail suivante (M1124) : cocher P4.5, reporter la fiche du § 1.31 dans l'archive, et trancher les questions de la rubrique 3.

## 2. En cours, et pourquoi

Rien d'engagé ni de non commité. Aucun résultat des quinze couples ne change depuis le rang 5 (`8572f3a`) : les corrections de la revue finale (`e9c5a87`, `92d5c13`) n'ont pas de tableau avant / après et pas de visa du mainteneur. Les avis d'agents qui en tiennent lieu sont écrits au § 1.31 (« Avis d'agents en fin de branche »).

## 3. En attente du mainteneur

- **Issues proposées, non créées** (texte au § 1.31, I-2 à I-6) : I-2 `.situations_rente()` et D02a (S3) ; I-3 règle unique du dossier cité à l'arrêt d'assiette ; I-4 D02a sous H et version de visibilité non déterminée (M218 (a) ou (b)) ; I-5 part d'estimation du coût par dossier ; I-6 ANC 333-4 pour P4 et P7 (E2.28), ou commentaire sur #14.
- **Notation de τ** : « taux d'ouverture » dans le code et la documentation, à côté de `taux_sans_suite` ; `actuary` a proposé de la noter ω_g. Rien n'a été changé.
- **Remarque facultative d'`actuary` sur C1** : les taux et chargements déclarés au plan sont égaux dans les plans de référence (QB4c-8, M1166). Elle ne demande aucune action.
- **Numéro M du visa du rang 5** : le visa est consigné par un commentaire de la PR, pas par un numéro M. Le prochain numéro libre est **M1169**.
- **Repris des handoffs précédents, toujours ouverts** (`git show 140b2f0:docs/handoff.md`, § 3) :
  - issue sur la naissance imputée du conjoint écrite deux fois ;
  - issues A, B, C, et poursuite d'études future d'un jeune enfant connu ;
  - suppression des branches distantes `ccr-372b49e9-wypyvr` et `ccr-a51a966b-9gcpbb` (*supposé* encore présentes, non revérifié).

## 4. Renvois

- **PR** #324 : journal des rangs, escalades et relances (dont la revue finale du 09/12/2026), contrôles.
- **Commits de fin de branche** :
  - revue finale : `e9c5a87`, `92d5c13` ;
  - spécification : `df2d076` (erratum 1.0.1), `c3975f6` ;
  - `docwriter` : `3c453d6` (#276), `efb9938` (#266), `5b5f33c` (#326), `045897a` (#327), `fed41d4` (#328), `9cd9cc7` (catalogues, M1153), puis `629ab68` (corrections de la validation documentaire) ;
  - version 0.28.0 : `d945fe2` ;
  - annotations d'`architect` : `a7c4b52`.
- **Rangs** : voir `git show 8572f3a:docs/handoff.md`, § 4.
- **Fiche** : `docs/feuille-de-route.md`, § 1.31 ; ADR 0013, 0014, 0010 et 0011 annotés ; spécification `docs/specifications/b4c-tardifs-rentes-v1.md` (erratum 1.0.1).

## 5. Skills, agents et workflows suggérés

- `architect` pour le point d'étape, après la fusion.
- `actuary` et `regulatory` pour instruire I-2 à I-6, une fois les issues créées.
