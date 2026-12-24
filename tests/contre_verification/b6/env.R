# Environnement commun, lancé depuis la racine du dépôt : package provie installé (bibliothèque de R_LIBS), aides des tests.
suppressPackageStartupMessages(library(provie))
racine <- "."
source(file.path(racine, "tests", "b2_bases.R"))
ns <- asNamespace("provie")
