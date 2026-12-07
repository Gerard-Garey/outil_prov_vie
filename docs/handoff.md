# Handoff — claude/rentes-a-constituer (7 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `a59463a`.
>
> **Batteries**
> - `Rscript tests/test_reproductibilite.R` sur l'arbre de `1219556`, dont le code et les tests sont identiques à `a59463a` : 184 OK, 0 ECHEC, 1 ATTENDU (#262), 0 SUCCES INATTENDU.
> - `Rscript tests/concordance_doc_moteur.R --strict` sur `4b65171` : 45 OK, 0 ECHEC.
> - Batterie unitaire complète : non relancée localement, parce qu'elle dure plus de 30 minutes. Elle est verte sur la CI à `5dda294` (job « Tests (R 4.3.3) ») ; depuis, seuls `tests/references.R` (R5 passé à `produit`), `tests/reference/` et des documents ont changé.
> - Compilation pdfLaTeX en trois passes sur `4b65171` : 0 erreur, 0 *Overfull*, 0 référence indéfinie.
>
> **CI**
> - `5dda294` : les quatre jobs sont verts.
> - `bf8295b` à `4b65171` : runs annulés par les commits suivants. Seuls « Contrôles du dépôt » et « Documents LaTeX » ont abouti, et sont verts.
> - `a59463a` : en cours à la rédaction.

## 1. Suite prévue

Les cinq issues du périmètre (#315, #100, #116, #316, #299) sont codées, documentées et validées. Pour #316 et #299, le visa du mainteneur porte sur les provisions totales. Les quinze couples de référence sont à l'état `produit`.

Il reste la fin de branche, dans l'ordre de `docs/agents/handoff.md`, « Sortir du brouillon » :

1. **Vérifier la CI** de la tête (tous les jobs, pas seulement « Documents LaTeX »).
2. **Revue finale complète** (règle 10) : `audit` avec `effort: "high"` sur `git diff main...HEAD`, plus `/code-review`. Lui joindre les points du § 2.
3. **Relever la version** dans `DESCRIPTION` (encore `0.26.0`, comme `main`). La case « Fin de branche » du § 1.30 la mentionne.
4. **Handoff de fin de branche**, en dernier commit.
5. `bash .claude/outils/controle_handoff.sh origin/claude/rentes-a-constituer` doit sortir au statut 0.
6. **CI verte**, cases de la PR #314 cochées, puis sortie du brouillon.

## 2. En cours, et pourquoi

Points à joindre à la revue finale : relevés en cours de route, ils n'ont pas été traités pour ne pas consommer une seconde reprise.

- **Borne naissance = A non testée.** Constat mineur de l'audit de la reprise de #299.
  - Le mutant `nai >= a` (`R/engagement.R:2649`) survit.
  - Test à ajouter : ME12 né le 2025-12-31 donne DE12 = 110 157,5855685511, statut `exact`, `hypotheses_defaut` vide. C'est la même valeur que la naissance substituée.
- **Garde d'erreur interne** dans `.rentes_calcul()` pour une ligne `a_naitre` qui porte une naissance.
  - Ce cas est inatteignable par `calculer_provisions()` : le bilan le refuse en amont (`hors_domaine`, `famille.date_naissance`), comme `audit` et `actuary` l'ont mesuré.
  - Il faut ajouter la garde et un test du refus en amont. C'est l'option (a) d'`actuary`, Q2 de la reprise.
- **D03d sans hypothèse `regle` déclarée** : le poids d'`ouverture_ponderee` prend celui de la « situation récente », avec un conjoint de poids 0 si la situation manque. `actuary` n'a pas vérifié que le bilan arrête avant (`defauts.csv` n'admet que `H` pour D03d). À confirmer par `audit`.
- **Écart E3 de `regulatory`** : `R/plan.R:382` refuse `solvabilite_2` « avant B6 », alors que la spécification de B4b parle de la meilleure estimation en B7. Ce n'est pas mesuré, et c'est une ligne antérieure à la branche (supposé, non vérifié par `git blame`). À trancher : correction dans la branche ou issue.
- **Atteinte de D10f** par une rente non ouverte : établie par lecture du code seulement (`R/donnees.R:7420-7426`, `:9312-9314`). La documentation l'écrit « (lecture du code) ». Une mesure est possible à la revue.

## 3. En attente du mainteneur

- **Issue proposée par `actuary`, C4** (corps dans son rapport, à reprendre) : « Rentes à constituer : arrérage payé sur une rente non ouverte, ni détecté ni déduit » (`needs-triage`).
  - Mesure : un paiement de RE13 sur décembre 2025 ne change pas DE13 (105 934,1680990263). Le terme est donc compté deux fois.
  - Aucune référence n'est touchée, aucun jeu ne portant ce cas.
- **Issue proposée par `actuary`** (rang 5) : poursuite d'études future d'un jeune enfant connu (situation `autre` ou `a_naitre`).
- **Issues A, B et C du handoff précédent** (`f1936db`, § 3), toujours non créées :
  - A : restituer les colonnes facultatives absentes dans le bilan ;
  - B : paramètre `sexe_enfant` de `structure_familiale` ;
  - C : remesurer l'en-tête de `tests/controles/invariance_bilan.R`.
- **Branche distante `ccr-372b49e9-wypyvr`** : à supprimer par le mainteneur.
- **Option de `regulatory`** : son issue rédactionnelle (E1 à E3) n'a plus d'objet pour E1 et E2, qui sont corrigés dans `0f7bb40` et `217904f`. Il ne reste que E3 (§ 2).

## 4. Renvois

- PR brouillon #314 : journal des commits, résultats modifiés et escalades à jour au 7 décembre 2026.
- Visa du couple R5 (M1145) : https://github.com/Gerard-Garey/outil_prov_vie/pull/314#issuecomment-7498053408
- Spécification : `docs/specifications/b4b-rentes-a-constituer-v1.md`, version 1.0.8 (errata `b828657`, `5dda294`, `0f7bb40`).
- Commits de #299 :
  - code `e14ef0a` ;
  - référence `bf8295b` (run 47933704948, enfant direct de `5dda294`) ;
  - R5 produit `1219556`.
- Passage de `docwriter` :
  - `dae9214` (#315), `c73d8db` (#100), `6e03dc1` (#116), `217904f` (#316), `2de0dc3` (#299) ;
  - `4b65171` (R5 produit dans la documentation).
- Feuille de route : `docs/feuille-de-route.md`, § 1.30 (cases des rangs 4 et 5 cochées, `a59463a`) et § 4.10 (M1142 à M1145 en `ebb46bb` ; prochain numéro M1146).
- `CONTEXT.md` : entrée « Structure familiale par défaut » corrigée (`ebb46bb`).

## 5. Skills, agents et workflows suggérés

- **`audit`** avec `effort: "high"` pour la revue finale complète, en lui donnant les points du § 2. Puis le skill `code-review` sur `main...HEAD`.
- **`coder-approfondi`** pour les corrections de la revue finale, en circuit 1. Chaque correction est revue sur son diff.
- **`architect`** (fiche de base) pour cocher la case « Fin de branche » et consigner le relèvement de version.
- Contrôles :
  - `bash .claude/outils/controle_handoff.sh origin/claude/rentes-a-constituer` ;
  - `bash tests/controles/commit_reference.sh main..HEAD`.
- Leçon de cette session : les agents de fiche de base (`actuary`, `regulatory`) atteignent leur limite de 40 tours sur une validation de fin de branche entière. Il vaut mieux leur donner un périmètre étroit et un budget de tours explicite.
