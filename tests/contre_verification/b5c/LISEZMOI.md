# Contre-vérification du maintien de la garantie décès (B5c)

Scripts **hors CI** de la spécification `docs/specifications/b5c-maintien-garantie-deces-v1.md` (§ 11.4, § 11.5 et § 15 ; R 4.3.3), versés tels qu'écrits à l'étape 0b, chemins seuls adaptés. Prototypes, à mettre en forme au rang 3a (#414).

- `v1_markov.R`, `v1_run.R` : voie 1, chaîne de Markov en R de base, sans `provie` ; elle donne les valeurs attendues.
- `v2_noyau.R`, `v2_run.R`, `env.R` : voie 2, prototype de l'adaptateur sur les fonctions du package.
- `lectures_poste.csv` : lignes proposées pour `lectures.csv` (§ 10.3), attendues au rang 3c.

À lancer depuis ce répertoire : `Rscript v1_run.R` (plusieurs minutes), `Rscript v2_run.R`.
