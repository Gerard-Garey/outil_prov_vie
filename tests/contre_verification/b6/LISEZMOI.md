# Contre-vérification du double effet (B6)

Scripts **hors CI** de la spécification `docs/specifications/b6-double-effet-v1.md` (§ 8, § 9 et § 12), écrits par `actuary-approfondi` à l'étape 0b (24 décembre 2026) ; chemins seuls adaptés au rang 4a (#430), calculs inchangés. Versions : R 4.3.3 ; `lifecontingencies` 1.6.0 (archive CRAN, sans Java). Les valeurs de la voie 1 sont en dur dans `tests/unitaires/base_construite_double_effet.R`.

- `v1.R` : voie 1, R de base sans `provie` ; elle donne les valeurs attendues ;
- `v2.R` : voie 2, prototype sur les fonctions du package, comparée à la sortie de `v1.R` ; `base.R` : base construite à la main ; `env.R` : environnement ;
- `h.R` : cas H1 à H4 (§ 8.4) ;
- `lc.R` : cas H3 par `lifecontingencies`, qui n'est pas une dépendance du dépôt : sans lui, le script s'arrête au chargement.

À lancer depuis la racine du dépôt, `provie` installé (`R CMD INSTALL`) et `LC_ALL=C.UTF-8` :

```
V1_RUN=1 Rscript tests/contre_verification/b6/v1.R
V2_RUN=1 Rscript tests/contre_verification/b6/v2.R
Rscript tests/contre_verification/b6/h.R
Rscript tests/contre_verification/b6/lc.R
```

`v1.R` écrit `b6_v1.rds`, lu par `v2.R`, dans le dossier de la variable `B6_SORTIES` (à défaut, le dossier temporaire du système), jamais dans le dépôt.

`lc.R` diffère aussi de l'empreinte du § 12 sur une ligne d'information : il affiche les packages chargés au lieu de chercher un package Java par son nom, que `tests/controles/absence_java.R` interdit d'écrire.
