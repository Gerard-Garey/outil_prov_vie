# Contre-vérification des dossiers à ouvrir et des tardifs du double effet (B6b)

Scripts **hors CI** de la spécification `docs/specifications/b6b-double-effet-ouverture-v1.md` (§ 9 à § 11), écrits par `actuary-approfondi` à l'étape 0b (26 décembre 2026), pour `tests/contre_verification/b6b/`. Versions : R 4.3.3 ; `provie` 0.35.0 (`c4714b4`). Packages de priorité `base` seulement, aucune dépendance à Java. Les valeurs de la voie 1 sont à écrire en dur dans les tests.

- `v1.R` : voie 1, R de base sans `provie` ; elle réemploie les dates, survies et revalorisations de la voie 1 de B6 (`tests/contre_verification/b6/v1.R`) et donne les valeurs attendues ;
- `v2.R` : voie 2, le moteur lui-même, sur des bases modifiées où l'unité sans dossier reçoit un dossier équivalent ; comparée à la sortie de `v1.R` ;
- `h.R` : cas O1 à O6, recalculables à la main (§ 10.3) ;
- `totaux.R` : totaux attendus de E1 et E2 (§ 9.3), sous les deux déclarations de D14 ;
- `v1_precisions.R`, `v2_precisions.R` : compléments de la version `0.1.1` (§ 1.2, § 2, § 3.1, § 5.2, § 7.6), par les deux mêmes voies ;
- `table_cas.R`, `v2_table_cas.R` : table des cas de la version `0.1.3` (§ 5.6) : règle écrite deux fois et comparée, totaux ; montants β et δ, puis β et γ sous E1 et E2, par le moteur ; `table_cas.R` corrigé en `0.1.6` (capital déjà versé : 0), complété en `0.1.7` (dossier en capital dû) et en `0.1.9` (second décès connu sans dossier, M1468), sous M1469 en `0.1.10` (`B6B_Q324=0` : sans M1469), et en `0.1.12` (événement sans droit, M1470 à M1472) ;
- `enumeration.R` : tous les états d'un contrat après une IAD (28 000), sans donnée ni montant : règle du porteur écrite deux fois, décisions M1448 à M1472, contrôles de sens (§ 5.6) ;
- `v2_rang3.R` : cas d'essai du rang 3 (§ 10.1), capitaux dus compris (§ 5.6), par le moteur ; voie 1 en fin de `table_cas.R` ;
- `v1_tardifs.R` : compléments de la version `0.1.22` (§ 10.2, rang 5b) : nombre, ω, coût moyen et poste des tardifs de E1 sur des cas modifiés, voie 1 seule ; source `v1.R` ;
- `env.R` : environnement de la voie 2.

À lancer depuis la racine du dépôt, `provie` installé (`R CMD INSTALL`) et `LC_ALL=C.UTF-8` :

```
V1B_RUN=1 Rscript tests/contre_verification/b6b/v1.R
Rscript tests/contre_verification/b6b/v2.R
Rscript tests/contre_verification/b6b/h.R
Rscript tests/contre_verification/b6b/totaux.R
Rscript tests/contre_verification/b6b/v1_precisions.R
Rscript tests/contre_verification/b6b/v2_precisions.R
Rscript tests/contre_verification/b6b/table_cas.R
Rscript tests/contre_verification/b6b/v2_table_cas.R
Rscript tests/contre_verification/b6b/v2_rang3.R
Rscript tests/contre_verification/b6b/enumeration.R
Rscript tests/contre_verification/b6b/v1_tardifs.R
```

`v1.R` écrit `b6b_v1.rds`, lu par `v2.R` et `totaux.R`, dans le dossier de la variable `B6B_SORTIES` (à défaut, le dossier temporaire du système), jamais dans le dépôt. `B6B_SCRIPTS` donne le dossier des scripts s'il diffère. Durée constatée de `v2.R` : deux à trois minutes, machine chargée.

Les valeurs ont été produites sur `c4714b4`, avant tout poste de B6b. Après les rangs 3, 4b et 5b, la voie 2 se rejoue sur cette version : les postes ajoutés lisent les mêmes bases modifiées et pourraient arrêter le calcul.
