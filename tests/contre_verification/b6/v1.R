# Voie 1 de la spécification de B6 (§ 9.4) : R de base seul, SANS charger `provie` ni lire ses fonctions.
# Dates, âges, durées, survies, revalorisations et actualisation réécrits ; données recopiées à la main.
stopifnot(!("provie" %in% loadedNamespaces()))
A <- as.Date("2025-12-31")
bissextile <- function(a) (a %% 4 == 0 & a %% 100 != 0) | a %% 400 == 0
an <- function(d) as.integer(format(d, "%Y")); mo <- function(d) as.integer(format(d, "%m")); jo <- function(d) as.integer(format(d, "%d"))
jm <- function(a, m) ifelse(m == 2, 28 + bissextile(a), c(31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[m])
plus_mois <- function(d, k) { # quantième absent : 1er du mois suivant
  t <- 12 * an(d) + mo(d) - 1 + k; a <- t %/% 12; m <- t %% 12 + 1
  if (jo(d) <= jm(a, m)) as.Date(sprintf("%04d-%02d-%02d", a, m, jo(d))) else as.Date(sprintf("%04d-%02d-%02d", a + (m == 12), m %% 12 + 1, 1))
}
plus_ans <- function(d, k) plus_mois(d, 12 * k)
duree <- function(a, b) { # années civiles, jours de ]a ; b]
  s <- 0
  for (y in an(a):an(b)) {
    lo <- max(as.numeric(a), as.numeric(as.Date(sprintf("%d-12-31", y - 1)))); hi <- min(as.numeric(b), as.numeric(as.Date(sprintf("%d-12-31", y))))
    if (hi > lo) s <- s + (hi - lo) / (365 + bissextile(y))
  }
  s
}
# table fictive : q par âge atteint, constante par tranche, 1 à 110 ans
q_table <- function(x) ifelse(x >= 110, 1, ifelse(x >= 100, 0.40, ifelse(x >= 90, 0.20, ifelse(x >= 80, 0.08, ifelse(x >= 70, 0.03, ifelse(x >= 60, 0.012,
  ifelse(x >= 50, 0.006, ifelse(x >= 40, 0.0025, 0.001))))))))
q_coef <- function(x, kappa) pmin(1, kappa * q_table(x))
# survie de D à t (fin de journée) d'un conjoint né en n : âge k atteint en n + k ans, pas de l'âge k : ](n + k ans) - 1 ; (n + k + 1 ans) - 1]
survie0 <- function(n, t, kappa) { # depuis la veille du 18e anniversaire
  L <- 1; k <- 18
  repeat {
    g0 <- plus_ans(n, k) - 1; g1 <- plus_ans(n, k + 1) - 1; q <- q_coef(k, kappa)
    if (t >= g1) { L <- L * (1 - q); if (L == 0) return(0); k <- k + 1 } else return(L * (1 - q * duree(g0, t) / duree(g0, g1)))
  }
}
fin_table <- function(n, kappa) { k <- 18; while (q_coef(k, kappa) < 1) k <- k + 1; plus_ans(n, k + 1) - 1 }
reval_c <- function(S, t, r) (1 + r)^(an(t) - an(S))          # 1ers janvier de ]S ; t]
legal <- c("2021" = 0.01, "2022" = 0.01, "2023" = 0.0167, "2024" = 0.03, "2025" = 0.03, "2026" = 0.025)
reval_l <- function(a, b) { f <- 1                             # prorata simple par année civile
  if (b <= a) return(1)
  for (y in an(a):an(b)) { lo <- max(a, as.Date(sprintf("%d-12-31", y - 1))); hi <- min(b, as.Date(sprintf("%d-12-31", y)))
    j <- as.numeric(hi - lo); if (j > 0) f <- f * (1 + legal[[as.character(y)]] * j / (365 + bissextile(y))) }
  f }
# contrats
G <- list(
  CE1 = list(cap = function(sal, conj, enf) sal * (2 + 0.5 * conj + 0.25 * enf), taux = 1, lim = 18, etu = 26, duree = NA, lim_c = NA, r = 0.01, mode = "global", tarif = 0.01),
  CE2 = list(cap = function(sal, conj, enf) sal * (2 + 0.5 * conj + 0.25 * enf), taux = 0.5, lim = 18, etu = NA, duree = 120, lim_c = 54, r = 0, mode = "par_enfant", tarif = 0),
  CE3 = list(cap = function(sal, conj, enf) 80000, taux = 1, lim = 25, etu = NA, duree = NA, lim_c = NA, r = 0.02, mode = "global", tarif = 0.005))
D_ <- as.Date
INF <- D_("9999-12-31")
# enfants : liste de (dernier jour à charge, poids)
der <- function(n, lim) plus_ans(D_(n), lim) - 1
un <- function(d) list(d = d, p = 1)
cas <- list(
  N1 = list(g = "CE1", S = "2023-03-10", D = "2025-02-15", c = "1982-05-20", sal = 40000, mj = c(1, 2), e = list(un(der("2012-09-01", 18)), un(der("2016-04-12", 18)))),
  N2 = list(g = "CE2", S = "2024-06-15", D = "2024-08-01", c = "1979-01-08", sal = 30000, mj = c(1, 3), e = list(un(der("2007-08-30", 18)), un(der("2010-03-03", 18)), un(der("2015-11-20", 18)))),
  N3 = list(g = "CE1", S = "2021-05-04", D = "2024-01-10", c = "1974-03-15", sal = 36000, mj = c(1, 1), e = list(un(der("2007-02-10", 18)))),
  N4 = list(g = "CE1", S = "2024-02-20", D = "2025-12-31", c = "1987-12-01", sal = 28000, mj = c(1, 1), e = list(un(der("2014-06-06", 26)))),
  N5 = list(g = "CE1", S = "2022-11-08", D = "2025-06-30", c = "1975-10-10", sal = 32000, mj = c(1, 1), e = list(un(INF))),
  N14 = list(g = "CE3", S = "2024-05-05", D = "2024-07-01", c = as.character(plus_ans(D_("1980-02-29"), -4)), sal = NA, mj = c(0, 0),
             e = list(un(der("2004-10-01", 25)), list(d = do.call(c, lapply(0:17, function(a) plus_ans(plus_ans(D_("2024-05-05"), -a), 25) - 1)), p = rep(1 / 18, 18)))),
  N15 = list(g = "CE2", S = "2023-02-01", D = "2023-04-03", c = "1977-07-17", sal = 30000, mj = c(1, 2), e = list(un(der("2006-05-05", 18)), un(der("2012-12-12", 18)))),
  N17 = list(g = "CE2", S = "2024-02-10", D = "2024-04-02", c = "1981-10-04", sal = 34000, mj = c(1, 1), e = list(un(plus_ans(A + 1, 18) - 1))))
# P(enfant e à charge jusqu'à v compris)
charge <- function(e, v) sum(e$p[e$d >= v])
nombre <- function(z, g, v) { x <- vapply(z$e, charge, 0, v = v); if (g$mode == "global") max(x) else sum(x) }
derniers <- function(z) sort(unique(do.call(c, lapply(z$e, `[[`, "d"))))
fin_dossier <- function(z, g, kappa) {
  f <- min(max(derniers(z)), fin_table(D_(z$c), kappa))
  if (!is.na(g$duree)) f <- min(f, plus_mois(D_(z$S), g$duree))
  if (!is.na(g$lim_c)) f <- min(f, plus_ans(D_(z$c), g$lim_c) - 1)
  f
}
bornes <- function(o, fin, coupes) {
  b <- o; k <- 1
  repeat { t <- plus_mois(o, k); if (t >= fin) break; b <- c(b, t); k <- k + 1 }
  sort(unique(c(b, coupes[coupes > o & coupes < fin], fin)))
}
date_deces <- function(u, v, regle) if (regle == "fin_pas") v else { m <- u + floor(as.numeric(v - u) / 2); if (m > u) m else v }
base_val <- list(kappa = 1.5, regle = "milieu_pas", g1 = 0.02, g2 = 0.01, taux = NULL, reval_leg = TRUE)
valeur <- function(z, p = base_val) {
  g <- G[[z$g]]; S <- D_(z$S); D <- D_(z$D); n <- D_(z$c); i <- if (is.null(p$taux)) g$tarif else p$taux
  K0 <- g$cap(z$sal, z$mj[1], z$mj[2]) * g$taux
  f <- fin_dossier(z, g, p$kappa); LD <- survie0(n, D, p$kappa)
  som <- function(o, fin, passe) {
    if (fin <= o) return(0)
    b <- bornes(o, fin, derniers(z)); L <- vapply(seq_along(b), function(j) survie0(n, b[j], p$kappa), 0) / LD; s <- 0
    for (j in seq_len(length(b) - 1)) {
      d <- date_deces(b[j], b[j + 1], p$regle); K <- K0 * reval_c(S, d, g$r) * nombre(z, g, b[j + 1])
      s <- s + (L[j] - L[j + 1]) * K * if (passe) reval_l(d, A) else (1 + i)^(-duree(A, d))
    }
    s
  }
  DE2 <- som(D, min(A, f), TRUE) * (1 + p$g2); DE1 <- if (f > A) som(A, f, FALSE) * (1 + p$g1) else 0
  c(K0 = K0, f = as.numeric(f), DE1 = DE1, DE2 = DE2, vivant_A = if (f > A) survie0(n, A, p$kappa) / LD else NA)
}
tab <- function(p = base_val) { t(vapply(cas, valeur, c(K0 = 0, f = 0, DE1 = 0, DE2 = 0, vivant_A = 0), p = p)) }
# DE3 : capital, date du second décès, nombre d'enfants, prestations
due <- function(gn, S, t2, sal, mj, nb, fixe = NA, paie = NULL, g2 = 0.01, delai = NA) {
  g <- G[[gn]]; S <- D_(S); t2 <- D_(t2)
  K <- if (is.na(fixe)) g$cap(sal, mj[1], mj[2]) * g$taux * reval_c(S, t2, g$r) * nb else fixe
  sol <- K * reval_l(t2, A); if (!is.null(paie)) sol <- sol - paie$m * reval_l(D_(paie$d), A)
  if (!is.na(delai)) sol <- sol * reval_l(A, A + delai)
  c(capital = K, solde = sol, montant = sol * (1 + g2))
}
du <- function(delai = NA) rbind(
  N6 = due("CE1", "2022-10-01", "2025-03-20", 50000, c(1, 2), 1, delai = delai),
  N7 = due("CE1", "2023-01-16", "2025-02-01", 45000, c(1, 1), 1, fixe = 125000, paie = list(m = 50000, d = "2025-10-01"), delai = delai),
  N8 = due("CE1", "2024-04-02", "2024-06-03", 30000, c(1, 1), 1, fixe = 82500, delai = delai),
  N11 = due("CE1", "2024-09-14", "2024-09-14", 38000, c(0, 1), 1, delai = delai),
  N13 = due("CE1", "2023-08-22", "2025-08-11", 42000, c(1, 1), 1, delai = delai))
if (sys.nframe() == 0L || identical(Sys.getenv("V1_RUN"), "1")) {
  options(digits = 15)
  cat(R.version.string, "\n")
  x <- tab(); print(data.frame(K0 = x[, 1], f = as.Date(x[, 2], origin = "1970-01-01"), DE1 = sprintf("%.10f", x[, 3]), DE2 = sprintf("%.10f", x[, 4]), vivant = sprintf("%.12f", x[, 5])))
  cat(sprintf("DE1 %.10f  DE2 %.10f\n", sum(x[, "DE1"]), sum(x[, "DE2"])))
  y <- du(); print(apply(y, 2, function(v) sprintf("%.10f", v))); cat(rownames(y), "\n"); cat(sprintf("DE3 %.10f  total %.10f\n", sum(y[, 3]), sum(y[, 3]) + sum(x[, 3]) + sum(x[, 4])))
}
if (identical(Sys.getenv("V1_RUN"), "1")) {
  # variantes (appels directs) : plan E2 (fin de pas, taux 0, règlement 30 jours), sensibilités
  E2 <- list(kappa = 1.5, regle = "fin_pas", g1 = 0.02, g2 = 0.01, taux = 0)
  z <- tab(E2); cat("E2\n"); print(data.frame(DE1 = sprintf("%.10f", z[, 3]), DE2 = sprintf("%.10f", z[, 4]), row.names = rownames(z)))
  w <- du(30); cat("E2 DE3", sprintf("%s %.10f;", rownames(w), w[, 3]), "\n")
  cat(sprintf("E2 : DE1 %.10f DE2 %.10f DE3 %.10f total %.10f\n", sum(z[, 3]), sum(z[, 4]), sum(w[, 3]), sum(z[, 3]) + sum(z[, 4]) + sum(w[, 3])))
  v <- function(...) { p <- utils::modifyList(base_val, list(...)); t <- tab(p); sprintf("%.6f ; %.6f", sum(t[, 3]), sum(t[, 4])) }
  cat("kappa 1 :", v(kappa = 1), "\nkappa 2 :", v(kappa = 2), "\nfin_pas :", v(regle = "fin_pas"), "\ntaux 0 :", v(taux = 0), "\n")
  saveRDS(list(tab = tab(), e2 = z, du = du(), du2 = w), file.path(Sys.getenv("B6_SORTIES", dirname(tempdir())), "b6_v1.rds"))
}
