# Voie 1 de la spécification de B6b (§ 11) : R de base seul, SANS charger `provie`. Dates, durées, survies,
# revalorisations et contrats de la voie 1 de B6 (tests/contre_verification/b6/v1.R) ; tout le reste est réécrit ici.
# Données de `construite-double-effet-01` recopiées à la main.
if ("provie" %in% loadedNamespaces()) stop("voie 1 : provie ne doit pas être chargé")
source("tests/contre_verification/b6/v1.R")
E1 <- list(kappa = 1.5, regle = "milieu_pas", g1 = 0.02, g2 = 0.01, taux = NULL)
E2 <- list(kappa = 1.5, regle = "fin_pas", g1 = 0.02, g2 = 0.01, taux = 0)
age_revolu <- function(n, t) { a <- an(t) - an(n); if (plus_ans(n, a) > t) a - 1 else a }

# Valeur d'une unité vue de D : list(apres, avant, m2_apres, m2_avant, f, K0). `z` : g, S, D, c, sal, mj (majorations :
# conjoint, enfants), e (enfants : derniers jours à charge `d`, poids `p`), m : nombre d'enfants par ligne sous par_enfant.
# m2 : second moment de la valeur actualisée, frais compris (§ 7.5) ; un seul paiement au plus.
unite <- function(z, p) {
  g <- G[[z$g]]; S <- D_(z$S); D <- D_(z$D); n <- D_(z$c); i <- if (is.null(p$taux)) g$tarif else p$taux
  m <- if (is.null(z[["m"]])) 1 else z[["m"]]   # [[ ]] : `$` s'apparierait à mj
  K0 <- g$cap(z$sal, z$mj[1], z$mj[2]) * g$taux
  f <- fin_dossier(z, g, p$kappa); LD <- survie0(n, D, p$kappa)
  som <- function(o, fin, passe) {
    if (fin <= o) return(c(0, 0))
    b <- bornes(o, fin, derniers(z)); L <- vapply(seq_along(b), function(j) survie0(n, b[j], p$kappa), 0) / LD; s <- c(0, 0)
    for (j in seq_len(length(b) - 1)) {
      d <- date_deces(b[j], b[j + 1], p$regle); x <- vapply(z$e, charge, 0, v = b[j + 1])
      nb <- if (g$mode == "global") max(x) else m * sum(x)
      nb2 <- if (g$mode == "global") max(x) else (m * sum(x))^2 + m^2 * sum(x * (1 - x))
      y <- K0 * reval_c(S, d, g$r) * (if (passe) reval_l(d, A) * (1 + p$g2) else (1 + i)^(-duree(A, d)) * (1 + p$g1))
      s <- s + (L[j] - L[j + 1]) * c(y * nb, y^2 * nb2)
    }
    s
  }
  av <- som(D, min(A, f), TRUE); ap <- if (f > A) som(A, f, FALSE) else c(0, 0)
  list(apres = ap[1], avant = av[1], m2 = av[2] + ap[2], f = f, K0 = K0)
}
# Enfant fictif : âge révolu 0 à 17 ans à S, uniforme ; `lim` : fin de charge
fictif <- function(S, lim) list(list(d = do.call(c, lapply(0:17, function(a) plus_ans(plus_ans(D_(S), -a), lim) - 1)), p = rep(1 / 18, 18)))

# --- Dossiers à ouvrir ---------------------------------------------------------------------
# N18 : famille connue, D = date d'instruction, poids 1
N18 <- list(g = "CE1", S = "2025-03-03", D = "2025-05-05", c = "1984-06-30", sal = 30000, mj = c(1, 1), e = list(un(der("2018-08-08", 18))))
# N19 : famille inconnue, D = S ; conjoint né 4 ans avant l'assuré (1984-04-24) ; enfant scolarisé (26 ans) ; m enfants
n19 <- function(m = 1.5, lim = 26, D = "2025-10-20", e = NULL) list(g = "CE1", S = "2025-10-20", D = D, c = "1980-04-24", sal = 30000, mj = c(1, m),
                                                  e = if (is.null(e)) fictif("2025-10-20", lim) else e, m = m)
# Probabilité d'ouverture : tranches d'âge et sexe de l'assuré décédé
PI1 <- list(age_min = c(0, 40, 50, 60), F = c(0.30, 0.55, 0.35, 0.05), M = c(0.30, 0.60, 0.45, 0.10))
PI2 <- list(age_min = 0, F = 0.6, M = 0.6)
pi_de <- function(P, sexe, age) P[[sexe]][findInterval(age, P$age_min)]

# --- Second décès connu, sans dossier : capital entier -------------------------------------
du_sans_dossier <- function(gn, S, t2, sal, conj, enf, nb, g2 = 0.01, delai = NA) due(gn, S, t2, sal, c(conj, enf), nb, g2 = g2, delai = delai)

# --- Tardifs -------------------------------------------------------------------------------
# Décès à dossier `deces` des versions à double effet : k, survenance, naissance et sexe de l'assuré (N15 : sans dossier deces)
dc <- data.frame(k = c(1:14, 16:20),
  S = c("2023-03-10", "2024-06-15", "2021-05-04", "2024-02-20", "2022-11-08", "2022-10-01", "2023-01-16", "2024-04-02", "2021-03-01", "2022-05-12",
        "2024-09-14", "2024-09-14", "2023-08-22", "2024-05-05", "2021-06-10", "2024-02-10", "2025-03-03", "2025-10-20", "2025-08-11"),
  n = c("1980-07-14", "1976-04-02", "1972-10-30", "1985-06-18", "1970-01-25", "1974-08-08", "1978-12-12", "1981-02-03", "1968-09-09", "1973-05-27",
        "1979-03-19", "1982-11-30", "1977-07-07", "1980-02-29", "1971-04-04", "1979-09-21", "1983-01-15", "1984-04-24", "1979-02-02"),
  x = c(rep(c("M", "F"), 7), "F", "M", "F", "M", "F"), stringsAsFactors = FALSE)
dc$dev <- as.character(D_(dc$S) + 22); dc$dev[dc$k == 20] <- "2025-09-03"   # ouverture du dossier deces, la plus tardive des trois dates
trim <- function(d) 4 * an(D_(d)) + (mo(D_(d)) - 1) %/% 3
dc$i <- vapply(dc$S, trim, 0); dc$j <- vapply(dc$dev, trim, 0) - dc$i
dc$age <- mapply(function(n, s) age_revolu(D_(n), D_(s)), dc$n, dc$S)
nombre_tardifs <- function(d) { # un seul facteur utile : développement 0 vers 1 (aucun développement au-delà)
  stopifnot(all(d$j %in% 0:1)); dernier <- trim(A)
  c0 <- sum(d$j == 0 & d$i < dernier); c1 <- sum(d$i < dernier)
  c(n0 = c0, n1 = c1 - c0, facteur = c1 / c0, deces = sum(d$i == dernier & d$j == 0) * (c1 / c0 - 1))
}
omega <- function(d, P) mean(mapply(function(s, a) pi_de(P, s, a), d$x, d$age))
# Dossiers de la fenêtre, transposés à t_u : toutes les naissances décalées de t_u - S jours, sauf l'enfant à naître (A + 1)
tu <- D_("2025-10-01") - 1 + floor((as.numeric(D_("2025-12-31") - D_("2025-10-01")) + 1) / 2)
transpose <- function(k) {
  z <- switch(as.character(k),
    "2" = list(g = "CE2", S = "2024-06-15", c = "1979-01-08", sal = 30000, mj = c(1, 3), nai = c("2007-08-30", "2010-03-03", "2015-11-20"), lim = 18),
    "4" = list(g = "CE1", S = "2024-02-20", c = "1987-12-01", sal = 28000, mj = c(1, 1), nai = "2014-06-06", lim = 26),
    "8" = list(g = "CE1", S = "2024-04-02", c = "1983-03-30", sal = 30000, mj = c(1, 1), nai = "2012-02-29", lim = 18),
    "14" = list(g = "CE3", S = "2024-05-05", c = "1976-02-29", sal = NA, mj = c(0, 0), nai = "2004-10-01", lim = 25),
    "17" = list(g = "CE2", S = "2024-02-10", c = "1981-10-04", sal = 34000, mj = c(1, 1), nai = character(0), lim = 18))
  dec <- as.numeric(tu - D_(z$S)); fin <- function(n) plus_ans(n, z$lim) - 1
  e <- lapply(z$nai, function(n) un(fin(D_(n) + dec)))
  if (k == 14) e <- c(e, list(list(d = do.call(c, lapply(0:17, function(a) fin(plus_ans(D_(z$S), -a) + dec))), p = rep(1 / 18, 18))))
  if (k == 17) e <- list(un(fin(A + 1)))
  list(g = z$g, S = as.character(tu), D = as.character(tu), c = as.character(D_(z$c) + dec), sal = z$sal, mj = z$mj, e = e)
}
cout <- function(ks, p) {
  u <- lapply(ks, function(k) unite(transpose(k), p)); ap <- vapply(u, `[[`, 0, "apres"); av <- vapply(u, `[[`, 0, "avant"); x <- ap + av
  v <- vapply(u, `[[`, 0, "m2") - x^2; s2 <- if (length(x) > 1) var(x) else NA
  list(detail = data.frame(k = ks, K0 = vapply(u, `[[`, 0, "K0"), f = do.call(c, lapply(u, `[[`, "f")), apres = ap, avant = av, x = x, var = v),
       valeur = mean(x), futurs = mean(ap), echus = mean(av), s2 = s2, vbar = mean(v), cv = sqrt(s2) / mean(x))
}
# N14 âge par âge (coupes d'un seul âge par calcul, comme la voie 2) : seule la date de paiement dans le pas diffère
n14_par_age <- function(p) { z <- transpose(14); e <- z$e
  rowMeans(vapply(1:18, function(a) { z$e <- list(e[[1]], list(d = e[[2]]$d[a], p = 1)); u <- unite(z, p); c(u$apres, u$avant) }, c(0, 0))) }
FENETRE <- c(2, 4, 8, 14, 17)   # huit trimestres, 2024-T1 à 2025-T4 ; N11 et N12, décès simultanés, écartés

if (identical(Sys.getenv("V1B_RUN"), "1")) {
  options(digits = 15); pr <- function(...) cat(sprintf(...), "\n"); cat(R.version.string, "\n")
  sortie <- list()
  for (nom in c("E1", "E2")) {
    p <- get(nom); P <- if (nom == "E1") PI1 else PI2; a <- unite(N18, p); b <- unite(n19(), p); w <- pi_de(P, "M", age_revolu(D_("1984-04-24"), D_("2025-10-20")))
    pr("%s SN18 K0 %.2f f %s apres %.10f avant %.10f", nom, a$K0, a$f, a$apres, a$avant)
    pr("%s SN19 K0 %.2f f %s apres %.10f avant %.10f ; w = %.2f ; w x apres %.10f w x avant %.10f", nom, b$K0, b$f, b$apres, b$avant, w, w * b$apres, w * b$avant)
    z <- n19(e = fictif("2025-10-20", 18)); z$g <- "CE2"; h <- unite(z, p)   # CE4, copie de CE2 : par enfant, m = 1,5 ; aucune limite d'études
    pr("%s SN19 sur CE4 K0 %.2f f %s apres %.10f avant %.10f ; w x somme %.10f", nom, h$K0, h$f, h$apres, h$avant, w * (h$apres + h$avant))
    sortie[[nom]] <- list(SN18 = a, SN19 = b, SN19_CE4 = h, w = w)
  }
  nb <- nombre_tardifs(dc); print(nb); print(dc[, c("k", "S", "x", "age", "i", "j")]); o1 <- omega(dc, PI1); pr("omega E1 %.12f ; global %.4f", o1, omega(dc, PI2))
  co <- cout(FENETRE, E1); print(co$detail); pr("cout %.10f futurs %.10f echus %.10f s2 %.6f vbar %.6f cv %.10f", co$valeur, co$futurs, co$echus, co$s2, co$vbar, co$cv)
  pr("tardifs E1 = %.12f x %.12f x %.10f = %.10f", nb["deces"], o1, co$valeur, nb["deces"] * o1 * co$valeur)
  sortie$tardifs <- list(nombre = nb, omega = o1, cout = co, n14_par_age = n14_par_age(E1))
  cat("second deces connu, sans dossier (conjoint de SN19 mort le 2025-12-01)\n")
  # famille limitée au conjoint : m enfants supposés ; conjoint enregistré né le 1982-05-20
  pr("SN19 E1 %.10f ; E2 %.10f", du_sans_dossier("CE1", "2025-10-20", "2025-12-01", 30000, 1, 1.5, 1)["montant"], du_sans_dossier("CE1", "2025-10-20", "2025-12-01", 30000, 1, 1.5, 1, delai = 30)["montant"])
  pr("SN18 (mort le 2025-06-10) E1 %.10f ; E2 %.10f", du_sans_dossier("CE1", "2025-03-03", "2025-06-10", 30000, 1, 1, 1)["montant"], du_sans_dossier("CE1", "2025-03-03", "2025-06-10", 30000, 1, 1, 1, delai = 30)["montant"])
  saveRDS(sortie, file.path(Sys.getenv("B6B_SORTIES", dirname(tempdir())), "b6b_v1.rds"))
}
