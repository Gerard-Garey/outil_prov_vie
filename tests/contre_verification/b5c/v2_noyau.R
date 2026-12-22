# VOIE 2 : prototype de l'adaptateur, sur les fonctions existantes de provie (aucune modification du package)
source("env.R"); options(digits = 15, width = 170)
for (f in c("b2_bases.R", "b5_bases.R", "b5b_bases.R")) source(file.path(racine, "tests", f))
if (!exists("b5_maintien_fictif")) source(file.path(racine, "tests", "b5_lois.R"))
if (!exists("b5b_maintien_invalidite_fictif")) source(file.path(racine, "tests", "b5b_lois.R"))
e <- b2_ns
conv <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme", fractionnement = "echeances_exactes", decompte_jours = "exact_exact")
TM <- e$construire_table(b5_maintien_fictif(), "anc_600_3", "maintien_fictif_b5", "fictive", PROVENANCE_LOIS_B5)
TP <- e$construire_table(b5_passage_fictif_b5e(), "anc_600_4", "passage_fictif_b5e", "fictive", PROVENANCE_LOIS_B5)
TV <- e$construire_table(b5b_maintien_invalidite_fictif(), "anc_600_2", "maintien_invalidite_fictif_b5b", "fictive", PROVENANCE_LOIS_B5B)
TD <- b2_tables_v1_03()$mortalite_tarif
d <- function(x) structure(as.numeric(x), class = "Date")
pr <- function(...) e$probabilite(..., hors_axes = "refus")
bornes_pas <- function(E, o, fin) { n <- ceiling((fin - E) / 28) + 2L; g <- as.numeric(e$ajouter_mois(rep(E, n), seq_len(n))) - 1; c(o, g[g > o & g < fin], fin) }
date_capital <- function(u, v, regle) if (regle == "fin_pas") v else { m <- u + floor((v - u) / 2); ifelse(m > u, m, v) }
# mortalite toutes causes de chaque pas : 1 - S(v) / S(u), survie_effet() sur la grille des veilles des dates d'atteinte des ages
deces_pas <- function(nai, b, kappa) {
  a0 <- e$calculer_age(d(nai), d(b[1L]), conv$age); a1 <- e$calculer_age(d(nai), d(b[length(b)]), conv$age) + 1L; ages <- a0:a1
  g <- as.numeric(e$date_atteinte_age(d(rep(nai, length(ages) + 1L)), c(ages, a1 + 1L), conv$age)) - 1
  q <- pmin(1, kappa * as.vector(pr(TD, age = ages))); n <- length(b)
  s <- e$survie_effet(g, b, q, conv); 1 - s[-1L] / s[-n]
}
chaine_v <- function(nai, E, o, fin, p) {
  y <- e$calculer_age(d(nai), d(E), conv$age); b <- bornes_pas(E, o, fin); n <- length(b)
  K <- ceiling((fin - E) / 365) + 1L; g <- as.numeric(e$ajouter_mois(rep(E, K + 1L), 12L * (0:K))) - 1
  kf <- findInterval(fin, g, left.open = TRUE); pp <- pr(TV, age = rep(y, kf), anciennete = seq_len(kf) - 1L); hd <- attr(pp, "hors_domaine")
  q <- deces_pas(nai, b, p$kv)
  if (length(hd)) { stopifnot(identical(as.integer(hd), 1L)); s <- cumprod(c(1, 1 - q)); return(list(b = b, occ = s[-n], dec = s[-n] * q, plaf = 0L, hd = TRUE)) }
  s <- e$survie_conditionnelle(g[seq_len(kf + 1L)], o, b, 1 - as.vector(pp), conv); ex <- s[-n] - s[-1L]; br <- s[-n] * q
  list(b = b, occ = s[-n], dec = pmin(br, ex), plaf = sum(br > ex), hd = FALSE)
}
lignes_unite <- function(x, P, methode, a, afa) {
  nai <- as.numeric(as.Date(x$n)); E <- as.numeric(as.Date(x$E)); fin <- e$.date_fin_service(nai, min(x$afg, afa), conv) - 1
  if (fin <= a) return(NULL)
  un <- function(z, w = 1) data.frame(date = date_capital(z$b[-length(z$b)], z$b[-1L], P$paiement), proba = w * z$dec)
  if (methode == "temporaire_deces_arret") { b <- bornes_pas(E, a, fin); q <- deces_pas(nai, b, if (x$etat == "v") P$kv else max(P$ki, P$kv)); s <- cumprod(c(1, 1 - q)); return(un(list(b = b, dec = s[-length(s)] * q))) }
  if (x$etat == "v") return(un(chaine_v(nai, E, a, fin, P)))
  g <- as.numeric(e$ajouter_mois(rep(E, 37L), 0:36)) - 1; ks <- e$.pas_fraction(g, a, rep(0, 36), "proto", conv); k <- ks$k - 1L; s <- ks$s
  ag <- e$calculer_age(d(nai), d(E), conv$age); pm <- as.vector(pr(TM, age = rep(ag, 36L), anciennete = 0:35)); phi <- as.vector(pr(TP, age = rep(ag, 36L), anciennete = 0:35))
  q <- 1 - pm; L <- c(1, cumprod(pm)); la <- e$survie_effet(g, a, q, conv); rho <- e$.part_apres_arrete(la, L[k + 1L], pm[k + 1L], s)
  mois <- k:35; dp <- e$.dates_passage(g, a, k, mois, "milieu_mois"); w <- e$.poids_passage(phi[mois + 1L], mois, k, rho, la, TRUE, P$pi, L[37L]); dp <- c(dp, g[37L])
  fi <- min(fin, g[37L]); b <- c(a, g[g > a & g < fi], fi); n <- length(b); sv <- e$survie_effet(g, b, q, conv) / la; ex <- sv[-n] - sv[-1L]
  m <- mois[seq_len(n - 1L)]; part <- ifelse(L[m + 1L] > L[m + 2L], phi[m + 1L] / (L[m + 1L] - L[m + 2L]), 0)
  dec <- pmin(sv[-n] * deces_pas(nai, b, P$ki), ex * (1 - part)); r <- list(data.frame(date = date_capital(b[-n], b[-1L], P$paiement), proba = dec))
  for (j in which(dp + 1 < fin + 1)) r[[length(r) + 1L]] <- un(chaine_v(nai, dp[j], dp[j], fin, P), w[j])
  do.call(rbind, r)
}
valeur <- function(x, P, methode, a, afa, taux, g, rc, rr) {
  r <- lignes_unite(x, P, methode, a, afa); if (is.null(r)) return(c(0, 0))
  fc <- if (is.na(x$finc)) NULL else as.Date(x$finc)
  tp <- if (is.null(fc)) stats::setNames(numeric(0), character(0)) else stats::setNames(numeric(0), character(0)); tf <- if (is.null(fc)) rc else rr
  F <- e$facteur_revalorisation(d(a), d(r$date), tp, "palier_1er_janvier", conv, d(a), tf, "revalorisation$maintien_garantie_deces")
  mk <- function(type, k) data.frame(cle = x$id, date = d(r$date), etat = "deces", type_flux = type, flux = x$cap * F * k, probabilite = r$proba, stringsAsFactors = FALSE)
  z <- e$valeur_actuelle_probable(rbind(mk("capital_unique", 1), mk("frais", g)), list(type = "taux", taux = taux, origine = d(a)), conv)
  c(z$valeurs$valeur_actuelle, 2 * nrow(r))
}
cas <- local({ t <- parse("v1_markov.R"); i <- which(vapply(t, function(z) is.call(z) && identical(z[[1]], as.name("<-")) && identical(z[[2]], as.name("cas")), NA)); en <- new.env(); eval(t[[i]], en); en$cas })
cas$cap <- ifelse(is.na(cas$sal), 80000, cas$sal * (2 + 0.5 * 0.6 + 0.25 * 1.2))
P0 <- list(ki = 2, kv = 4, pi = 0.5, paiement = "milieu_pas")
calc2 <- function(P = P0, methode = "maintien_deces_decompose", taux = NULL, g = 0.005, rc = 0.01, rr = 0, afa = 62) {
  z <- t(vapply(seq_len(nrow(cas)), function(i) valeur(cas[i, ], P, methode, as.numeric(as.Date("2025-12-31")), afa, if (is.null(taux)) cas$taux[i] else taux, g, rc, rr), c(0, 0)))
  data.frame(id = cas$id, valeur = z[, 1], lignes = z[, 2]) }
