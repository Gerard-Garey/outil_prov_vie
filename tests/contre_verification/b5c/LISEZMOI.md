# Contre-vérification du maintien de la garantie décès (B5c)

Scripts **hors CI** de la spécification `docs/specifications/b5c-maintien-garantie-deces-v1.md` (§ 11.4, § 11.5 et § 15 ; R 4.3.3), versés tels qu'écrits à l'étape 0b, chemins seuls adaptés ; `v1_run.R` complété au rang 3a (#414) de la variante sous l'option PSAP. Les valeurs de la voie 1, relancée le 22/12/2026 sous R 4.3.3, sont en dur dans `tests/unitaires/base_construite_maintien.R`.

- `v1_markov.R`, `v1_run.R` : voie 1, chaîne de Markov en R de base, sans `provie` ; elle donne les valeurs attendues. Plancher `max(0, …)` du § 5.2 ajouté au rang 3c (#414) : sans effet sur SK1 (7 396,3506336570) ; passage (45 ans, mois 10) porté à 189,9 pour 10 000, SK1 à 8 872,3570070591 (23/12/2026, R 4.3.3).
- `v1_epuisement.R` : voie 1 sur des lois épuisées avant la fin (§ 5.4, f)).
- `v2_noyau.R`, `v2_run.R`, `env.R` : voie 2, prototype de l'adaptateur sur les fonctions du package.
- `lectures_poste.csv` : lignes du poste reprises dans `inst/extdata/garanties/lectures.csv` au rang 3c (§ 10.3).

À lancer depuis ce répertoire : `Rscript v1_run.R` (plusieurs minutes), `Rscript v2_run.R`.
