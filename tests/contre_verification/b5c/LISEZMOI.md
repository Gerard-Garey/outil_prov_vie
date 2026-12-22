# Contre-vérification du maintien de la garantie décès (B5c)

Scripts **hors CI** de la spécification `docs/specifications/b5c-maintien-garantie-deces-v1.md` (§ 11.4, § 11.5 et § 15 ; R 4.3.3), versés tels qu'écrits à l'étape 0b, chemins seuls adaptés ; `v1_run.R` complété au rang 3a (#414) de la variante sous l'option PSAP. Les valeurs de la voie 1, relancée le 22/12/2026 sous R 4.3.3, sont en dur dans `tests/unitaires/base_construite_maintien.R`.

- `v1_markov.R`, `v1_run.R` : voie 1, chaîne de Markov en R de base, sans `provie` ; elle donne les valeurs attendues.
- `v1_epuisement.R` : voie 1 sur des lois épuisées avant la fin (§ 5.4, f)).
- `v2_noyau.R`, `v2_run.R`, `env.R` : voie 2, prototype de l'adaptateur sur les fonctions du package.
- `lectures_poste.csv` : lignes proposées pour `lectures.csv` (§ 10.3), attendues au rang 3c.

À lancer depuis ce répertoire : `Rscript v1_run.R` (plusieurs minutes), `Rscript v2_run.R`.
