# Environnement de la voie 2, lancé depuis la racine du dépôt : package provie installé (R_LIBS), bases et plans des tests.
suppressPackageStartupMessages(library(provie))
racine <- "."
source("tests/references.R")
ns <- asNamespace("provie")
E <- function(couple) entrees_couple(which(COUPLES_REFERENCE$couple == couple))
D <- as.Date
# Montants par dossier rendus par le moteur : data.frame (id_dossier, poste, montant, statut)
par_dossier <- function(e, ids = NULL) {
  r <- calculer_provisions(e$base, e$plan, e$tables)
  p <- r$provisions[r$provisions$segmentation == "ensemble", ]
  if (any(!is.na(p$motif_arret))) stop("poste arrêté : ", paste(p$poste, p$motif_arret, collapse = " ; "))
  d <- r$dossiers[, c("id_dossier", "poste", "montant", "statut_resultat")]
  if (!is.null(ids)) d <- d[d$id_dossier %in% ids, ]
  rownames(d) <- NULL
  d
}
montant <- function(d, id, poste) { x <- d$montant[d$id_dossier == id & d$poste == poste]; if (length(x) == 1L) x else NA_real_ }
