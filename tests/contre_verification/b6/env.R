# Environnement commun : package installé depuis 2768828 (bibliothèque hors dépôt), aides des tests.
R0 <- "/tmp/claude-0/s/084129976018/scratchpad/b6-0b"
.libPaths(c(file.path(R0, "lib"), file.path(R0, "lclib"), .libPaths()))
suppressPackageStartupMessages(library(provie))
racine <- file.path(R0, "src")
source(file.path(racine, "tests", "b2_bases.R"))
ns <- asNamespace("provie")
