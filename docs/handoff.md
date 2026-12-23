# Handoff — claude/maintien-garantie-deces (23 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `71affc2` (dernier commit de `R/` : `b5bcedc`). Batteries sur l'arbre de `1525808` (fusion de `main` ; `71affc2` n'ajoute que la feuille de route) : reproductibilité **230 OK, 20 ECHEC attendus**, 3 ATTENDU (#262, G1, G2) ; concordance `--strict` **45 OK** ; `calculer_provisions.R` 348 OK, 0 ECHEC, 1 ATTENDU ; `engagement.R`, `tables.R`, `base_construite_invalidite.R` et `base_construite_maintien.R`, 0 ECHEC. **Batterie unitaire complète non lancée** (près de deux heures) : la CI la donnera. CI : dernière tête entièrement verte `d5d65bf` (rang 3b) ; **la CI du commit de ce handoff sera rouge** sur « Tests (R 4.3.3) », à cause des références périmées décrites en rubrique 1.

**Conteneur** : locale `C` par défaut ; avant toute batterie, `echo 'LC_ALL=${LC_ALL-C.UTF-8}' > ~/.Renviron` (hors dépôt). La batterie unitaire complète dure près de deux heures. Un push annule le run de CI en cours : attendre son résultat avant de pousser.

## 1. Suite prévue

Branche B5c, PR brouillon **#412**, périmètre fermé #166, #413, #106, #414. Rangs 1, 2, 3a, 3b et 3c faits, audités et validés ; spécification en `0.1.7`.

1. **Lire la CI du commit de ce handoff.** Attendus : 20 `[ECHEC]` de `tests/test_reproductibilite.R`, points (ii) « rejeu de fiche.txt » et (iii) « comparaison à la référence » de J1 à J4, C1 à C4, V1 et V2, **et eux seuls**. Tout autre échec est une régression. Si la batterie de reproductibilité n'a pas tourné parce qu'une étape antérieure a échoué, traiter celle-ci d'abord.
2. **Rang 3d, références** (session principale seule ; ADR 0011, points 16 à 22) : lancer `regenerer-references.yml` sur la branche, lire le résumé, vérifier que les totaux sont ceux de M1392, puis commiter le candidat par un commit de référence, enfant direct du commit calculé et qui ne touche que `tests/reference/`. Modèle : `3d5399f`. Les marques `a_produire` de G1 et G2 (`tests/references.R`) deviennent alors des succès inattendus : les lever par le commit `tests:` qui suit (ADR 0011, point 25).
3. **Fin de branche** : `docwriter` (un passage, un commit `docs:` par issue), validation de son diff par `actuary` et `regulatory`, annotations d'ADR par `architect`, version `0.33.0` → `0.34.0`, revue finale complète (qui relit aussi `f8925bd`, hors périmètre), puis `docs/agents/handoff.md`, « Sortir du brouillon ».

## 2. En cours, et pourquoi

Rien d'engagé hors des commits. À transmettre aux étapes de fin de branche :

- **`docwriter`** : partir des surfaces d'impact des commits `d5d65bf` et `b5bcedc`. `e43ff23` n'est que le texte minimal qui lève la concordance. En plus :
  - deux listes d'appelants périmées dans `docs/latex/doc_outil_prov_vie.tex`, vers la ligne 6112 : `garanties_liees_maintien()` est aussi appelée par `engagement` et `garanties` ; `parts_garantie()` est lue par `engagement`, et `plan` passe par `parts_lues()` ;
  - points de `regulatory` : `taux_chargement_gestion` est le chargement **du tarif**, ramené par l'utilisateur à une part du capital ; l'option PSAP ne reprend de la section 4 que le taux et le chargement, non les lois de 600-2 à 600-4 ; l'arrêté des mutuelles n'est plus « introuvable » (vers la ligne 5784) ; la mention `mutuelle_par_interpretation` couvre deux interprétations à nommer.
- **`actuary`** : la règle des tables de mortalité de 142-3 n'est pas instruite pour les assurés en arrêt. `regulatory` propose une limite déclarée de la v1 ; avis d'`actuary` à demander avant de l'écrire.
- **`architect`** : annoter les ADR 0009 et 0010, le poste étant un nouvel émetteur de `coherence_passage_maintien` et `…_non_comparee` (M1389).

**Lecture retenue sans question numérotée** : quand `deces` et `incapacite` sont au même plan, l'incohérence passage ≤ maintien est signalée une fois sous chaque garantie (spécification, § 9.3). Annoncée au mainteneur en session, sans objection ni confirmation de sa part. L'autre lecture, un signalement pour tout le plan, tairait l'un des deux postes.

**Mutant non éprouvé** : la règle de la garantie invisible a un test (GI4), mais l'audit n'a pas pu l'altérer pour vérifier que le test la protège.

## 3. En attente du mainteneur

1. **Commentaire proposé sur #297**, non déposé (constat de `regulatory`, *lu dans le code, non mesuré*) : pour une mutuelle, les lignes `A132_1` de P3 individuel et des rentes en service ne portent aucune réserve, alors que le lien entre A223-8 et l'arrêté de 1988 y est la même interprétation que dans le nouveau poste.
2. **#401** : `actuary` propose d'y ajouter le nouveau poste (chaîne de poids nul construite et lue) ; non fait.
3. **#419 à #422** : créées, à ranger au prochain point d'étape. #420 est de sens non prudent (décès déclaré sans dossier, provisionné nulle part).

Aucun visa en attente : M1392 couvre les totaux de G1 et G2, condition constatée. Une régénération qui donnerait d'autres totaux est à soumettre de nouveau.

## 4. Renvois

- **Fiche** : `docs/feuille-de-route.md`, § 1.37 ; décisions **M1389 à M1395** (§ 4.12) ; prochain numéro **M1396**, prochaine question **Q-277** ; versions, § 6 (confirmées, M1395).
- **Spécification** : `docs/specifications/b5c-maintien-garantie-deces-v1.md`, historique `0.1.5` à `0.1.7`.
- **Commits** : revue de version `f8925bd` (ADR 0016) ; rang 3b `ba970ac`, `d5d65bf` ; rang 3c `aaf5473`, `e735234`, `b5bcedc`, `e43ff23` ; fusion de `main` (#407, PR #418) `1525808`.
- **Tableau avant / après, escalades et reprises** : corps de la PR #412.
- **Handoff précédent** : `34e6a9e`.

## 5. Skills, agents et workflows suggérés

- Rang 3d : session principale seule, aucun agent.
- Fin de branche : `docwriter`, puis `actuary-approfondi` et `regulatory-approfondi` (diff documentaire), `architect-approfondi` (annotations d'ADR), `audit` avec `effort: "high"` (revue finale complète) et `/code-review`. `app-review` sans objet : `app/` n'est pas touché.
