# Contre-vérification par lifecontingencies 1.6.0 (archive CRAN, sans Java ; exige R >= 4.1.0) : temporaire décès d'une tête.
.libPaths(c("/tmp/claude-0/s/084129976018/scratchpad/b6-0b/lclib", .libPaths()))
suppressPackageStartupMessages(library(lifecontingencies)); options(digits = 15)
qx <- ifelse(18:110 >= 110, 1, ifelse(18:110 >= 100, 0.40, ifelse(18:110 >= 90, 0.20, ifelse(18:110 >= 80, 0.08, ifelse(18:110 >= 70, 0.03,
  ifelse(18:110 >= 60, 0.012, ifelse(18:110 >= 50, 0.006, ifelse(18:110 >= 40, 0.0025, 0.001))))))))
at <- function(kappa, i) new("actuarialtable", x = 18:110, lx = cumprod(c(100000, 1 - pmin(1, kappa * qx)))[1:93], interest = i, name = "b6")
cat(R.version.string, "; lifecontingencies", as.character(packageVersion("lifecontingencies")), "; java :", any(grepl("rJava|xlsx", loadedNamespaces())), "\n")
# H3 : conjoint de 44 ans (né le 1982-01-01), arrêté au 2025-12-31, terme 12 ans (f = 2037-12-31), capital 100 000, kappa 1,5
v <- c(i0_annuel = Axn(at(1.5, 0), x = 44, n = 12), i1_annuel = Axn(at(1.5, 0.01), x = 44, n = 12), i1_mensuel = Axn(at(1.5, 0.01), x = 44, n = 12, k = 12)) * 1e5
print(sprintf("%s %.10f", names(v), v))
# main : i0 = 1e5 x (1 - (1 - 0,00375)^6 (1 - 0,009)^6)
print(sprintf("%.10f", 1e5 * (1 - (1 - 0.00375)^6 * (1 - 0.009)^6)))
