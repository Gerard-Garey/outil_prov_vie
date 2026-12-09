# Handoff — claude/tardifs-rentes (9 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `8572f3a` (dernier commit avant ce handoff ; commit de référence du rang 5, unique parent `51a5f7b`).
>
> **Batteries sur `8572f3a`** (poste de la session, Rscript)
> - `Rscript tests/test_reproductibilite.R` : 188 OK, 0 ECHEC, 1 ATTENDU (#262), 0 SUCCES INATTENDU ; les quinze couples sont sans écart à leur référence régénérée.
> - `Rscript tests/concordance_doc_moteur.R --strict` : 45 OK, 0 ECHEC.
> - Les 13 scripts `tests/controles/*.R` : tous au statut 0. `bash tests/controles/commit_reference.sh 51a5f7b..HEAD` : `8572f3a` conforme.
> - Batterie unitaire complète : non lancée localement (plus de 30 minutes) ; c'est le job « Tests (R 4.3.3) ». Sur l'arbre du rang 5, avant commit, les fichiers isolés passaient (mesures d'`audit` : `triangle.R` 227 OK, `base_construite_rentes.R` 167 OK, `garanties.R` 85 OK, `plan.R` 447 OK, `calculer_provisions.R` 343 OK + 1 ATTENDU, `engagement.R` 258 OK + 1 ATTENDU). « Invariance du bilan » `--complet` : 6 OK (mesure de `coder`, avant deux retouches non fonctionnelles).
> - Compilation pdfLaTeX de `doc_outil_prov_vie.tex` après `51a5f7b` : 0 Overfull.
>
> **CI de `8572f3a`** (run 48252714099) : quatre jobs verts. Lignes « Bilan » du job « Tests (R 4.3.3) » (148126789533) : unitaires 4 426 OK, 0 ECHEC, 5 ATTENDU, 0 SUCCES INATTENDU ; reproductibilité 188 OK, 0 ECHEC, 1 ATTENDU ; concordance `--strict` 45 OK.

## 1. Suite prévue

Les rangs 0 à 5 sont faits ; reste la **fin de branche** (`docs/feuille-de-route.md`, § 1.31, plan P4), dans cet ordre :

1. **Revue finale complète** (règle 10) : `audit` avec `effort: "high"` sur `git diff main...HEAD`, et `/code-review` ; toute correction est revue sur son diff.
2. **Passage unique de `docwriter`** (règle 9), un commit `docs:` par issue à surface documentaire (#276, #266, #326, #327, #328), plus le commit des catalogues `plan_incomplet` et `declaration_manquante` (Q-198 (b), M1153), hors `Closes`. Surfaces d'impact : messages de `1644391`, `ab3dce0`, `beae02d`, `e359dfb`, `68319a7`. Y verser aussi les **errata de la spécification** `docs/specifications/b4c-tardifs-rentes-v1.md` et les **limites du § 8**, listés dans le corps de la PR #324 (lignes des rangs 3, 4 et 5). Puis validation du diff documentaire par `actuary-approfondi`, et par `regulatory` pour les textes cités de P7.
3. **Version `0.28.0`** : commit `repo:` de la session (`DESCRIPTION`, aujourd'hui `0.27.0`).
4. **Annotations de fin de branche par `architect`** (plan P4.4) : ADR 0013 (points 17 et 27), ADR 0014 (point 31, ligne B4c), ADR 0010 (point 6), `CONTEXT.md` ; et la fiche du § 1.31, où les rangs 2 à 5 ne sont pas encore cochés (SHA : `ab3dce0` ; `beae02d`, `a820f3b`, `39796f3` ; `e359dfb` ; `68319a7`, `51a5f7b`, `8572f3a`).
5. Handoff de fin de branche en dernier commit, `bash .claude/outils/controle_handoff.sh origin/claude/tardifs-rentes` au statut 0, CI verte, sortie du brouillon.

Première action : lancer la revue finale (point 1).

## 2. En cours, et pourquoi

Rien d'engagé ni de non commité. Points relevés au rang 5 qui ne sont écrits nulle part ailleurs :

- **Lecture d'`actuary` non expliquée au détail** : sur R1, le coût de `rente_education` est inférieur de 6,4 % au prévisionnel du § 5.7 (termes futurs −5,4 %). Observé, pas expliqué ; hypothèse d'`actuary` : paliers de taux par âge et montant reconstitué face au montant servi revalorisé. Dans les ≈ 10 % annoncés et visé ; à garder en tête si `docwriter` cite les écarts.
- **Non vérifiés par `actuary`** : l'effet de `ecart_age_conjoint` (3) sur `rente_education` (exigé sous D03a comme pour P5 et P6 ; s'il est sans effet, la question vaut déjà pour P5) ; le 0 cas de la règle #299 étendue sur l'unité `rente_education` de R1 (mesuré par `coder`, `actuary` ne l'a confirmé qu'en partie).
- **Granularité du plan** relevée par l'audit, pas un défaut du rang : une hypothèse se rattache à un poste par son seul nom, donc une hypothèse déclarée pour `tardifs` vaut pour le décès et pour les deux rentes (D03d désormais admise pour `tardifs`). À écrire comme limite (§ 8) au passage de `docwriter`.

## 3. En attente du mainteneur

- Rien de bloquant pour la fin de branche.
- **Toujours en attente, repris du handoff précédent** (`git show 140b2f0:docs/handoff.md`, § 3) et non traités par cette branche : issue d'`architect` sur la naissance imputée du conjoint écrite deux fois ; issues A, B, C et poursuite d'études future d'un jeune enfant connu ; suppression des branches distantes `ccr-372b49e9-wypyvr` et `ccr-a51a966b-9gcpbb`, refusée par les permissions de la session (*supposé* encore présentes, non revérifié). L'issue des catalogues `plan_incomplet` et `declaration_manquante` est absorbée par le passage de `docwriter` (Q-198 (b), M1153).
- **Branche assignée de cette session** (`ccr-497445d2-9s3w6e`) : jamais poussée ; rien à supprimer côté distant (*mesuré* : `git branch -a` ne la montre pas).

## 4. Renvois

- **PR** #324 (brouillon) : journal des rangs, tableau « Résultats modifiés », errata ; visa du rang 5 : commentaire https://github.com/Gerard-Garey/outil_prov_vie/pull/324#issuecomment-7543793969.
- **Commits de la branche** : rang 1 `1644391` (#276) ; rang 2 `ab3dce0` (#266) ; rang 3 `beae02d`, `a820f3b`, `39796f3` (#326) ; rang 4 `e359dfb` (#327) ; rang 5 `68319a7` (`moteur:`), `51a5f7b` (`docs:` de concordance, intercalé, M716), `8572f3a` (références, run 48240438196, empreinte `eca916fd7998a4745a601d6d3ae0d404`).
- **Visas du rang 5** (09/12/2026) : mainteneur sur les quatre totaux de R1 et R2 et prise d'acte du 0 de R3 ; `actuary-approfondi` sur la structure des dix couples du décès et les changements hors totaux.
- **Issues créées le 09/12/2026, sur accord du mainteneur** : #333 (taux d'ouverture observé), #334 (lectures de `cout_moyen` réduites), #335 (rattachement d'une rente au segment de son dossier décès), #336 (naissance substituée S4 dans `hypotheses_defaut` ; changerait R5).
- **Fiche et plan** : `docs/feuille-de-route.md`, § 1.31 (plan P1 à P6) ; décisions M1151 à M1168.
- **Spécification** : `docs/specifications/b4c-tardifs-rentes-v1.md` (`1.0.0`, `1bbe033`).
- **CI** : run 48252714099 sur `8572f3a`, vert ; le push de ce handoff relance les quatre jobs sur un arbre de code identique.

## 5. Skills, agents et workflows suggérés

- `audit` (`effort: "high"`) et la skill `code-review` pour la revue finale ; `coder-approfondi` pour toute correction qui en sort (circuit 1).
- `docwriter` une seule fois, puis `actuary-approfondi` (validation du diff documentaire) et `regulatory` (textes de P7).
- `architect` pour les annotations de fin de branche et la fiche.
- Leçon de cette branche : après tout commit `docs:` qui touche un tableau, compiler et chercher « Overfull » dans le journal (le job « Documents LaTeX » échoue sur le moindre Overfull : `a820f3b` → `39796f3`).
