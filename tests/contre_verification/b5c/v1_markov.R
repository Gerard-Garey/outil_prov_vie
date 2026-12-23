# VOIE 1 : chaine de Markov a etats elargis, R base SEUL (aucun appel a provie). Donnees : effectifs bruts des lois fictives
# (data.frame de tests/b5_lois.R, tests/b5b_lois.R, lus comme donnees) et l_x de la table fictive v1_03 (litteraux recopies de tests/b2_bases.R).
options(digits = 15, width = 170)
R <- "../../"
source(paste0(R, "b5_lois.R")); source(paste0(R, "b5b_lois.R"))
stopifnot(!("provie" %in% loadedNamespaces()))
LI <- b5_maintien_fictif(); LP <- b5_passage_fictif_b5e(); LV <- b5b_maintien_invalidite_fictif()
src <- readLines(paste0(R, "b2_bases.R")); a0 <- grep("lx <- c\\(100000.0, 99950.0", src); a1 <- a0 + which(grepl("44234.2\\)", src[a0:(a0+12)]))[1] - 1
lx <- eval(parse(text = paste(src[a0:a1], collapse = "\n"))); names(lx) <- 18:80
qx <- function(a) 1 - lx[[as.character(a + 1)]] / lx[[as.character(a)]]
li <- function(x) { r <- LI[LI$age == max(min(LI$age), min(max(LI$age), x)), ]; as.numeric(r[paste0("m", 0:36)]) }
fp <- function(x) { r <- LP[LP$age == max(min(LP$age), min(max(LP$age), x)), ]; as.numeric(r[paste0("m", 0:35)]) / 10000 }
lv <- function(y, k) {  # effectif ; NA hors des cellules publiees
  r <- LV$effectif[!is.na(LV$age_min) & LV$age_min == y & LV$anciennete == k]
  if (!length(r) && y <= 30) r <- LV$effectif[is.na(LV$age_min) & LV$anciennete == k]
  if (length(r) == 1) r else NA_real_
}
jour <- function(x) as.numeric(as.Date(x))
pm <- function(d, j) {  # d + j mois, quantieme absent -> 1er du mois suivant
  z <- as.POSIXlt(as.Date(d, origin = "1970-01-01")); m <- (z$year + 1900) * 12 + z$mon + j
  y <- m %/% 12; mo <- m %% 12 + 1; e <- as.numeric(as.Date(sprintf("%04d-%02d-01", y, mo)))
  fin <- as.numeric(as.Date(sprintf("%04d-%02d-01", (m + 1) %/% 12, (m + 1) %% 12 + 1)))
  pmin(e + z$mday - 1, fin)
}
dur <- function(a, b) {  # exact/exact, (a, b] en fin de journee, une paire
  if (b == a) return(0)
  ya <- as.POSIXlt(as.Date(a, origin = "1970-01-01"))$year + 1900; yb <- as.POSIXlt(as.Date(b, origin = "1970-01-01"))$year + 1900
  s <- 0; for (y in ya:yb) { d1 <- jour(sprintf("%d-12-31", y - 1)); d2 <- jour(sprintf("%d-12-31", y)); s <- s + max(0, min(b, d2) - max(a, d1)) / (d2 - d1) }; s }
age <- function(n, d) { p <- as.POSIXlt(as.Date(n, origin = "1970-01-01")); q <- as.POSIXlt(as.Date(d, origin = "1970-01-01"))
  q$year - p$year - as.integer(q$mon * 100 + q$mday < p$mon * 100 + p$mday) }
# survie de l'effectif (effectifs l_0, l_1.. aux instants g_0, g_1..), lineaire dans le pas (repartition uniforme)
S <- function(g, l, t) { k <- max(which(g <= t)); if (k == length(g)) return(l[k]); s <- dur(g[k], t) / dur(g[k], g[k + 1]); l[k] + s * (l[k + 1] - l[k]) }
# probabilite de deces sur (u, v] : mortalite toutes causes x coefficient, uniforme dans l'annee d'age
qd <- function(n, u, v, kap) {
  a <- age(n, u); while (pm(n, 12 * (a + 1)) - 1 <= u) a <- a + 1  # veille d'anniversaire = debut du pas suivant
  vu <- 1; vv <- 1; b <- a
  f <- function(t, a) dur(pm(n, 12 * a) - 1, t) / dur(pm(n, 12 * a) - 1, pm(n, 12 * (a + 1)) - 1)
  su <- 1 - f(u, a) * min(1, kap * qx(a)); sv <- 1
  while (pm(n, 12 * (b + 1)) - 1 < v) { sv <- sv * (1 - min(1, kap * qx(b))); b <- b + 1 }
  sv <- sv * (1 - f(v, b) * min(1, kap * qx(b))); 1 - sv / su }
flux <- function(u, v, regle) if (regle == "fin_pas") v else { m <- u + floor((v - u) / 2); if (m > u) m else v }
bornes <- function(E, o, fin) { g <- pm(E, 0) - 1; r <- o; j <- 0; repeat { j <- j + 1; t <- pm(E, j) - 1; if (t >= fin) break; if (t > o) r <- c(r, t) }; c(r, fin) }
# chaine d'invalidite entree en E (age y), origine o, jusqu'a fin : lignes (date, proba de deces), etats (V, D, C)
# deces d'un pas : plafonnes par les sorties hors passages, au moins 0 (specification, § 5.2)
chaine_v <- function(n, E, o, fin, p) {
  if (fin <= o) return(NULL)
  y <- age(n, E); b <- bornes(E, o, fin); K <- ceiling((fin - E) / 365) + 2; g <- sapply(12 * (0:K), function(m) pm(E, m)) - 1
  l <- sapply(0:K, function(k) lv(y, k)); hd <- is.na(l[2]); if (hd) stopifnot(p$ehd == "mortalite_seule")
  st <- c(V = 1, D = 0, C = 0); res <- NULL; n_plaf <- 0
  for (j in seq_len(length(b) - 1)) {
    u <- b[j]; v <- b[j + 1]; q <- qd(n, u, v, p$kv)
    if (hd) { pd <- q; stay <- 1 - q } else { stay <- S(g, l, v) / S(g, l, u); pd <- max(0, min(q, 1 - stay)); n_plaf <- n_plaf + (q > 1 - stay) }
    M <- rbind(V = c(stay, pd, 1 - stay - pd), D = c(0, 1, 0), C = c(0, 0, 1)); s2 <- as.vector(st %*% M)
    stopifnot(abs(sum(s2) - 1) < 1e-12)
    res <- rbind(res, data.frame(date = flux(u, v, p$paiement), proba = s2[2] - st[2])); st <- s2
  }
  attr(res, "plaf") <- n_plaf; attr(res, "hd") <- hd; attr(res, "etat") <- st; res
}
chaine_i <- function(n, E, A, fin, p) {
  x <- age(n, E); g <- sapply(0:36, function(m) pm(E, m)) - 1; l <- li(x); f <- fp(x); stopifnot(A < g[37])
  b <- c(A, g[g > A & g < fin], if (fin <= g[37]) fin); if (fin > g[37]) b <- c(A, g[g > A]) ; b <- unique(b)
  occ <- 1; res <- NULL; lig <- list(); C <- 0; D <- 0; Vt <- 0; plaf <- 0; nhd <- 0
  for (j in seq_len(length(b) - 1)) {
    u <- b[j]; v <- b[j + 1]; m <- max(which(g <= u)) - 1
    stay <- S(g, l / l[1], v) / S(g, l / l[1], u); ex <- 1 - stay
    partv <- f[m + 1] / ((l[m + 1] - l[m + 2]) / l[1]); q <- qd(n, u, v, p$ki)
    pv <- partv * ex; pd <- max(0, min(q, ex - pv)); plaf <- plaf + (q > ex - pv)
    M <- c(stay, pv, pd, ex - pv - pd)      # I -> I, V, D, C
    d <- flux(u, v, p$paiement); lig[[length(lig) + 1]] <- data.frame(date = d, proba = occ * M[3])
    # passage du mois entier (au-dela de fin compris, poids du mois) : date du milieu du mois a compter de max(A, t_m)
    vm <- g[m + 2]; pvm <- partv * (1 - S(g, l / l[1], vm) / S(g, l / l[1], u)); dm <- u + floor((vm - u) / 2)
    if (dm + 1 < fin + 1) { z <- chaine_v(n, dm, dm, fin, p); if (!is.null(z)) { nhd <- nhd + attr(z, "hd"); plaf <- plaf + attr(z, "plaf"); lig[[length(lig) + 1]] <- data.frame(date = z$date, proba = z$proba * occ * pvm) } }
    C <- C + occ * M[4]; D <- D + occ * M[3]; Vt <- Vt + occ * M[2]; occ <- occ * M[1]
  }
  if (fin > g[37]) { z <- chaine_v(n, g[37], g[37], fin, p); nhd <- nhd + attr(z, "hd"); plaf <- plaf + attr(z, "plaf"); lig[[length(lig) + 1]] <- data.frame(date = z$date, proba = z$proba * occ * p$pi) }
  stopifnot(abs(occ + C + D + Vt - 1) < 1e-12)
  r <- do.call(rbind, lig); attr(r, "plaf") <- plaf; attr(r, "hd") <- nhd; r
}
temporaire <- function(n, E, A, fin, kap, p) {
  if (fin <= A) return(NULL)
  b <- bornes(E, A, fin); s <- 1; res <- NULL
  for (j in seq_len(length(b) - 1)) { q <- qd(n, b[j], b[j + 1], kap); res <- rbind(res, data.frame(date = flux(b[j], b[j + 1], p$paiement), proba = s * q)); s <- s * (1 - q) }
  res
}
vap <- function(r, A, capital, taux, r_cours, r_res, fin_contrat, g) {
  if (is.null(r) || !nrow(r)) return(0)
  v <- 0; for (i in seq_len(nrow(r))) { t <- r$date[i]; ys <- (as.POSIXlt(as.Date(A))$year + 1901):(as.POSIXlt(as.Date(t, origin = "1970-01-01"))$year + 1900)
    f <- 1; if (as.POSIXlt(as.Date(t, origin = "1970-01-01"))$year > as.POSIXlt(as.Date(A))$year) for (y in ys) f <- f * (1 + if (is.na(fin_contrat) || jour(paste0(y, "-01-01")) <= jour(fin_contrat)) r_cours else r_res)
    v <- v + capital * f * r$proba[i] * (1 + taux)^(-dur(jour(A), t)) }
  v * (1 + g)
}
cas <- data.frame(id = c("K1", "K2", "K3", "K4", "K5A", "K5B", "K6", "K8", "K9", "K11"),
  n = c("1980-03-12", "1972-08-05", "1967-03-10", "1975-10-20", "1978-10-25", "1978-10-25", "1990-06-15", "1963-06-30", "1968-04-12", "1966-02-10"),
  etat = c("i", "v", "i", "i", "v", "i", "i", "v", "v", "i"),
  E = c("2025-05-16", "2023-09-01", "2025-01-20", "2025-04-01", "2022-02-01", "2025-09-10", "2025-10-20", "2022-06-01", "2024-01-01", "2025-09-01"),
  sal = c(36500, 42000, 30000, NA, 38000, 38000, 24000, 40000, 45000, 50000), afg = c(67, 67, 67, 65, 67, 67, 67, 67, 60, 67),
  taux = c(.01, .01, .01, 0, .01, .01, .01, .01, .01, .01), finc = c(NA, NA, "2025-06-30", rep(NA, 7)), stringsAsFactors = FALSE)
cas$cap <- ifelse(is.na(cas$sal), 80000, cas$sal * (2 + 0.5 * 0.6 + 0.25 * 1.2))
P0 <- list(ki = 2, kv = 4, pi = 0.5, paiement = "milieu_pas", ehd = "mortalite_seule")
calc <- function(P = P0, methode = "dec", taux = NULL, g = 0.005, rc = 0.01, rr = 0, afa = 62, A = "2025-12-31", borne_etat = TRUE, detail = FALSE) {
  out <- lapply(seq_len(nrow(cas)), function(i) {
    x <- cas[i, ]; n <- jour(x$n); fin <- pm(n, 12 * (if (borne_etat) min(x$afg, afa) else x$afg)) - 1; E <- jour(x$E); a <- jour(A)
    r <- if (fin <= a) NULL else if (methode == "tmp") temporaire(n, E, a, fin, if (x$etat == "v") P$kv else max(P$ki, P$kv), P) else if (x$etat == "v") chaine_v(n, E, a, fin, P) else chaine_i(n, E, a, fin, P)
    list(v = vap(r, A, x$cap, if (is.null(taux)) x$taux else taux, rc, rr, x$finc, g), p = sum(r$proba), n = NROW(r), plaf = attr(r, "plaf"), hd = attr(r, "hd"), r = r) })
  names(out) <- cas$id
  if (detail) return(out)
  data.frame(id = cas$id, capital = cas$cap, valeur = sapply(out, `[[`, "v"), proba = sapply(out, `[[`, "p"), lignes = sapply(out, `[[`, "n"),
             plafond = sapply(out, function(z) if (is.null(z$plaf)) NA else z$plaf), entree_hd = sapply(out, function(z) if (is.null(z$hd)) NA else as.integer(z$hd)))
}
