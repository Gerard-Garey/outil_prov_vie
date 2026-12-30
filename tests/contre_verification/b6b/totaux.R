# Totaux attendus de E1 et E2 (spécification de B6b, § 9.3) : sortie de v1.R, totaux visés en M1429 en entrée. R de base.
v <- readRDS(file.path(Sys.getenv("B6B_SORTIES", dirname(tempdir())), "b6b_v1.rds")); options(digits = 15)
av <- c(E1 = 665278.3043328493, E2 = 697201.8091763243); l <- function(...) cat(sprintf(...), "\n")
t <- v$tardifs; tard <- c(E1 = t$nombre[["deces"]] * t$omega * t$cout$valeur, E2 = 0)
for (cc in c("E1", "E2")) for (d14 in c("regle", "signalement")) {
  x <- v[[cc]]; k <- if (d14 == "regle") 1 else 0
  pm <- k * x$SN18$apres + x$w * x$SN19$apres; ps <- k * x$SN18$avant + x$w * x$SN19$avant
  l("%s, D14 %-11s : dossiers_a_ouvrir %.10f ; seconds_deces %.10f ; rang 4b %.10f (%+.2f) ; tardifs %.10f ; rang 5b %.10f (%+.2f)", cc, d14, pm, ps, av[cc] + pm + ps, pm + ps,
    tard[cc], av[cc] + pm + ps + tard[cc], pm + ps + tard[cc])
}
