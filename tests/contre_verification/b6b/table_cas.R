# Table des cas d'une IAD et d'un décès postérieur (spécification de B6b 0.1.12, § 5.6). R de base, sans `provie`, depuis la
# racine du dépôt. Deux écritures de la règle : l'algorithme du porteur, et les deux tables par contrat transcrites à la main ;
# elles doivent être égales sur toutes les cases.
Sys.setenv(V1B_RUN = "0"); source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "v1.R")); options(digits = 15)
som <- function(z) { u <- unite(z, E1); u$apres + u$avant }
z <- cas$N1; alpha <- som(z)                                       # dossier DE1 de SN1, dernière information 2025-02-15
z$D <- "2023-05-02"; beta <- som(z)                                # unité SN1|GE1, sans dossier : instruction du 2023-05-02
z$S <- "2025-09-10"; z$D <- "2025-10-15"; delta <- som(z)          # dossier double effet propre au décès SN21, instruit
gamma <- .6 * som(list(g = "CE1", S = "2025-09-10", D = "2025-09-10", c = "1976-07-14", sal = 40000, mj = c(1, 1.5), e = fictif("2025-09-10", 26)))  # unité SN21|GE1
z1 <- cas$N1; z21 <- z1; z21$S <- "2025-09-10"; z21$D <- "2025-10-15"
du1 <- function(S, t2, p = E1, delai = NA) due("CE1", S, t2, z1$sal, z1$mj, 1, g2 = p$g2, delai = delai)[["montant"]]
du_i <- du1(z1$S, "2025-11-01"); du_d <- du1(z21$S, "2025-11-01")  # dossier en capital dû, second décès le 2025-11-01 : IAD, décès
cat(sprintf("alpha %.10f  beta %.10f  gamma %.10f  delta %.10f\n", alpha, beta, gamma, delta))

# Écriture 1 : porteur du droit pour (assuré, contrat). ev : premier événement (deces, reconnue, en_cours, non_reconnue ;
# sans_dossier : IAD sans dossier `iad` sur le contrat) ; de, dx : dossier double effet du premier événement, du décès
# postérieur (aucun, connu : aucun, second décès connu par sa famille, unité valorisée ; ouvert, nul : ouvert, sans droit, du : en capital dû, clos, verse : clos `regle` ou `depot_cdc`) ; x : décès postérieur couvert ; p : reconnaissance.
# Capital déjà versé sur l'un des deux événements : aucun porteur, quel que soit l'effet (M1462, M1465, M1467).
# Deux dossiers non clos, un seul en capital dû : il porte le droit sous `ouvre` (M1466) ; de même le décès `connu` contre un dossier de l'IAD ouvert (M1468).
# `q324` : second décès connu, fait du contrat (M1469 ; toujours postérieur au décès de l'assuré ici) ; FALSE : règle de 0.1.8.
# Variable B6B_Q324 = 0 : tout le script sans M1469. Un dossier `nul` n'écarte ni un dossier (M1470) ni l'unité de l'événement retenu (M1471) ; IAD en
# cours sans dossier et décès sans droit : l'unité de l'IAD x p (M1472).
Q324 <- Sys.getenv("B6B_Q324") != "0"
porteur <- function(ev, effet, de, x, dx = "aucun", p = .4, q324 = Q324) {
  rien <- list(qui = "aucun", r = 0)
  un <- function(d, event, r) if (d %in% c("du", "connu")) list(qui = paste0("du_", event), r = r) else if (d == "ouvert") list(qui = paste0("dossier_", event), r = r) else if (d == "aucun") list(qui = paste0("unite_", event), r = r) else rien
  if ("verse" %in% c(de, dx)) return(rien)
  if (ev == "deces") return(un(de, "premier", 1))
  if (q324 && x && dx %in% c("aucun", "ouvert") && de %in% c("du", "connu") && (effet == "n_ouvre_pas" || (ev == "non_reconnue" && de == "connu"))) dx <- "du"
  if (effet == "n_ouvre_pas") return(if (x) un(dx, "deces", 1) else rien)
  if (ev == "non_reconnue" && de == "connu") de <- "refuse"  # IAD non reconnue, sans dossier double effet : aucune unité
  if (!x) return(if (ev == "non_reconnue") (if (de %in% c("ouvert", "du")) un(de, "premier", 1) else rien) else un(de, "premier", if (ev == "reconnue") 1 else p))
  porte <- if (ev == "reconnue") "premier" else "deces"; d <- c(premier = de, deces = dx); autre <- setdiff(names(d), porte)
  non_clos <- d %in% c("ouvert", "du"); if (all(non_clos) && sum(d == "du") == 1L) return(un("du", names(d)[d == "du"], 1))
  if (de == "ouvert" && dx == "connu") return(un(dx, "deces", 1))
  if (q324 && sum(d %in% c("du", "connu")) == 1L) return(un("du", names(d)[d %in% c("du", "connu")], 1))
  if (de == "aucun" && dx %in% c("nul", "clos") && ev %in% c("en_cours", "sans_dossier")) return(un("aucun", "premier", p))
  if (non_clos[names(d) == porte] || !non_clos[names(d) == autre]) un(d[[porte]], porte, 1) else un(d[[autre]], autre, 1)
}
V <- c(aucun = 0, dossier_premier = alpha, unite_premier = beta, unite_deces = gamma, dossier_deces = delta, du_premier = du_i, du_deces = du_d)
val <- function(...) { q <- porteur(...); q$r * V[[q$qui]] }

# Écriture 2 : table par contrat de la spécification (§ 5.6, premier tableau), dans l'ordre des lignes et des colonnes
P <- .4
main <- rbind(
  deces        = c(beta, alpha, 0, 0, NA, NA, NA, NA),
  reconnue     = c(beta, alpha, 0, 0, beta, alpha, 0, 0),
  en_cours     = c(P * beta, P * alpha, 0, 0, gamma, alpha, gamma, 0),
  sans_dossier = c(P * beta, P * alpha, 0, 0, gamma, alpha, gamma, 0),
  non_reconnue = c(0, alpha, 0, 0, gamma, alpha, gamma, 0),
  n_ouvre_pas  = c(0, 0, 0, 0, gamma, gamma, gamma, 0))
D4 <- c("aucun", "ouvert", "clos", "verse"); n <- 0L
for (ev in c("deces", "reconnue", "en_cours", "sans_dossier", "non_reconnue")) for (x in if (ev == "deces") FALSE else c(FALSE, TRUE)) for (i in 1:4) for (ef in c("ouvre", "n_ouvre_pas")) {
  attendu <- main[if (ef == "n_ouvre_pas" && ev != "deces") "n_ouvre_pas" else ev, i + 4L * x]; stopifnot(isTRUE(all.equal(unname(val(ev, ef, D4[i], x)), unname(attendu), tolerance = 1e-14))); n <- n + 1L
}
# Premier événement en capital dû : même tableau, colonne « ouvert », le capital dû à la place de alpha ; sans décès, avec décès
main_du <- rbind(deces = c(du_i, NA), reconnue = c(du_i, du_i), en_cours = c(P * du_i, du_i), sans_dossier = c(P * du_i, du_i), non_reconnue = c(du_i, du_i), n_ouvre_pas = c(0, if (Q324) du_d else gamma))
for (ev in c("deces", "reconnue", "en_cours", "sans_dossier", "non_reconnue")) for (x in if (ev == "deces") FALSE else c(FALSE, TRUE)) for (ef in c("ouvre", "n_ouvre_pas")) {
  attendu <- main_du[[if (ef == "n_ouvre_pas" && ev != "deces") "n_ouvre_pas" else ev, 1L + x]]; stopifnot(isTRUE(all.equal(unname(val(ev, ef, "du", x)), attendu, tolerance = 1e-14))); n <- n + 1L
}
cat("cases par contrat, deux écritures égales :", n, "\n")
# Second tableau : le décès a son propre dossier double effet, ouvert, en capital dû, ou clos avec capital versé (cas inverse)
deux <- rbind(aucun = rep(delta, 3), clos = rep(delta, 3), verse = c(0, 0, 0), ouvert = c(alpha, delta, delta), du = c(du_i, du_i, if (Q324) du_d else delta)); n2 <- 0L
deux_du <- rbind(aucun = rep(du_d, 3), clos = rep(du_d, 3), verse = c(0, 0, 0), ouvert = rep(du_d, 3), du = c(du_i, du_d, du_d))  # décès en capital dû
for (ev in c("reconnue", "en_cours", "sans_dossier", "non_reconnue")) for (de in c(D4, "du")) for (dx in c("ouvert", "du", "verse")) for (ef in c("ouvre", "n_ouvre_pas")) {
  attendu <- if (dx == "verse") 0 else (if (dx == "du") deux_du else deux)[[de, if (ef == "n_ouvre_pas") 3 else if (ev == "reconnue") 1 else 2]]
  for (p in c(.4, 1)) stopifnot(isTRUE(all.equal(unname(val(ev, ef, de, TRUE, dx, p)), attendu, tolerance = 1e-14))); n2 <- n2 + 1L
}
cat("cases à deux dossiers, deux écritures égales :", n2, "\n")
# Troisième tableau : second décès connu sur un événement sans dossier (« connu ») ; IAD, décès (« - » : pas de décès), puis valeur sous
# `ouvre` (IAD reconnue ; en cours ou sans dossier `iad` ; non reconnue) et `n_ouvre_pas` : règle de 0.1.8, M1468 compris ; M1469
di <- unname(du_i); dd <- unname(du_d); pdi <- P * di; g_ <- unname(gamma); b_ <- unname(beta); e_ <- unname(delta)
connu <- list(list("connu", "-", c(di, pdi, 0, 0), c(di, pdi, 0, 0)), list("connu", "aucun", c(di, g_, g_, g_), c(di, di, dd, dd)), list("connu", "ouvert", c(e_, e_, e_, e_), c(di, di, dd, dd)),
  list("connu", "du", c(dd, dd, dd, dd), c(dd, dd, dd, dd)), list("connu", "clos", c(di, 0, 0, 0), c(di, di, 0, 0)), list("connu", "verse", rep(0, 4), rep(0, 4)), list("connu", "connu", c(di, dd, dd, dd), c(di, dd, dd, dd)),
  list("aucun", "connu", c(b_, dd, dd, dd), rep(dd, 4)), list("ouvert", "connu", rep(dd, 4), rep(dd, 4)), list("du", "connu", c(di, di, di, dd), c(di, di, di, dd)), list("clos", "connu", c(0, dd, dd, dd), rep(dd, 4)),
  list("verse", "connu", rep(0, 4), rep(0, 4)), list("du", "aucun", c(di, di, di, g_), c(di, di, di, dd)), list("du", "ouvert", c(di, di, di, e_), c(di, di, di, dd))); n3 <- 0L
for (l in connu) for (q in c(FALSE, TRUE)) for (j in 1:5) {
  ev <- c("reconnue", "en_cours", "sans_dossier", "non_reconnue", "en_cours")[j]; x <- l[[2]] != "-"
  v <- val(ev, if (j == 5) "n_ouvre_pas" else "ouvre", l[[1]], x, if (x) l[[2]] else "aucun", .4, q)
  if (!isTRUE(all.equal(unname(v), l[[if (q) 4 else 3]][c(1, 2, 2, 3, 4)[j]], tolerance = 1e-14))) stop("table « connu » : ", paste(l[[1]], l[[2]], ev, j, q), call. = FALSE); n3 <- n3 + 1L
}
cat("cases à second décès connu sans dossier, deux écritures égales :", n3, "\n")
# Quatrième tableau : dossier sans droit (« nul ») ou clos sans paiement ; mêmes colonnes ; p = 0,4 puis 1
a_ <- unname(alpha); n4 <- 0L
nuls <- function(p) list(list("ouvert", "nul", c(a_, a_, a_, 0)), list("nul", "ouvert", c(e_, e_, e_, e_)), list("nul", "aucun", c(0, g_, g_, g_)), list("aucun", "nul", c(b_, p * b_, 0, 0)),
  list("aucun", "clos", c(b_, p * b_, 0, 0)), list("clos", "aucun", c(0, g_, g_, g_)), list("nul", "nul", rep(0, 4)), list("nul", "clos", rep(0, 4)), list("clos", "nul", rep(0, 4)), list("nul", "-", rep(0, 4)))
for (p in c(.4, 1)) for (l in nuls(p)) for (j in 1:5) {
  ev <- c("reconnue", "en_cours", "sans_dossier", "non_reconnue", "en_cours")[j]; x <- l[[2]] != "-"; if (ev == "non_reconnue" && l[[1]] == "aucun") { stopifnot(l[[3]][3] == 0); n4 <- n4 + 1L; next }
  v <- val(ev, if (j == 5) "n_ouvre_pas" else "ouvre", l[[1]], x, if (x) l[[2]] else "aucun", p)
  if (!isTRUE(all.equal(unname(v), l[[3]][c(1, 2, 2, 3, 4)[j]], tolerance = 1e-14))) stop("table « nul » : ", paste(l[[1]], l[[2]], ev, j, p), call. = FALSE); n4 <- n4 + 1L
}
cat("cases à événement sans droit, deux écritures égales :", n4, "\n")

# Totaux par sinistre couvert par deux contrats de mêmes clauses : c1 porte l'état du dossier double effet, c2 n'en a aucun.
# Dossiers `deces` : 0 ; 1 (sur c1) ; 2. Un contrat sans dossier `iad` est `sans_dossier` : la reconnaissance se lit par contrat.
total <- function(ev, ef, de, x, nd, p) { e <- function(k) if (ev == "deces" || nd >= k) ev else "sans_dossier"; val(e(1), ef, de, x, p = p) + val(e(2), ef, "aucun", x, p = p) }
f <- function(v) formatC(v, format = "f", digits = 2, big.mark = " ", decimal.mark = ","); cases <- 0L
for (p in c(.4, 1)) { cat("\np =", p, "\n| Premier événement | Dossier double effet sur c1 | Décès postérieur | `ouvre` : 0 | 1 | 2 | `n_ouvre_pas` : 0 | 1 | 2 |\n")
  for (ev in c("deces", "reconnue", "en_cours", "non_reconnue")) for (x in if (ev == "deces") FALSE else c(FALSE, TRUE)) for (de in D4[1:3]) {
    c6 <- unlist(lapply(c("ouvre", "n_ouvre_pas"), function(ef) vapply(0:2, function(nd) if (nd == 0 && ev %in% c("reconnue", "non_reconnue")) NA else total(ev, ef, de, x, nd, p), 0)))
    cases <- cases + sum(!is.na(c6)); cat("|", paste(c(ev, de, if (ev == "deces") "—" else if (x) "oui" else "non", ifelse(is.na(c6), "—", f(c6))), collapse = " | "), "|\n") } }
cat("cases :", cases, "\n")
cat("\ndeux dossiers double effet non clos, `ouvre`, par contrat :", paste(c("reconnue", "en_cours", "non_reconnue"), vapply(c("reconnue", "en_cours", "non_reconnue"), function(e) sprintf("%.4f", val(e, "ouvre", "ouvert", TRUE, "ouvert")), "")), "; n_ouvre_pas", sprintf("%.4f", val("en_cours", "n_ouvre_pas", "ouvert", TRUE, "ouvert")), "\n")
cat("IAD reconnue sans dossier double effet, décès avec dossier ouvert :", sprintf("%.4f", val("reconnue", "ouvre", "aucun", TRUE, "ouvert")), "\n")
ef2 <- c("ouvre", "n_ouvre_pas"); ev3 <- c("reconnue", "en_cours", "non_reconnue")
cas0 <- function(nom, de, dx) cat(nom, ":", paste(ev3, vapply(ev3, function(e) paste(vapply(ef2, function(f) sprintf("%.4f", val(e, f, de, TRUE, dx)), ""), collapse = " / "), ""), collapse = " ; "), "(ouvre / n_ouvre_pas)\n")
cas0("cas direct, versé sur l'IAD, ouvert sur le décès", "verse", "ouvert"); cas0("cas inverse, ouvert sur l'IAD, versé sur le décès", "ouvert", "verse")

# Rang 3 (§ 10.1) : montants écartés ou gardés, part postérieure à l'arrêté (engagements_en_cours) et antérieure (seconds_deces_non_connus)
cat("\n")
for (pl in c("E1", "E2")) for (q in c("DE1", "DF21")) { u <- unite(if (q == "DE1") z1 else z21, get(pl)); cat(sprintf("%s %-4s après %.10f  avant %.10f  somme %.10f\n", pl, q, u$apres, u$avant, u$apres + u$avant)) }
# Remariage entre l'IAD et le décès : conjoint du décès né le 1990-03-03 (dossier DF21, § 10.1)
zr <- z21; zr$c <- "1990-03-03"; for (pl in c("E1", "E2")) { u <- unite(zr, get(pl)); cat(sprintf("%s DF21, second conjoint : après %.10f  avant %.10f  somme %.10f\n", pl, u$apres, u$avant, u$apres + u$avant)) }
# Unités, r = 1 (rang 4b) : SN1|GE1 (beta) ; SN21|GE1 (gamma), instruction pendante, probabilité d'ouverture 0,6 sous les deux plans
z1b <- cas$N1; z1b$D <- "2023-05-02"; z21p <- list(g = "CE1", S = "2025-09-10", D = "2025-09-10", c = "1976-07-14", sal = 40000, mj = c(1, 1.5), e = fictif("2025-09-10", 26))
for (pl in c("E1", "E2")) for (q in c("SN1|GE1", "SN21|GE1")) { w <- if (q == "SN1|GE1") 1 else .6; u <- unite(if (w == 1) z1b else z21p, get(pl)); cat(sprintf("%s %-8s après %.10f  avant %.10f  somme %.10f\n", pl, q, w * u$apres, w * u$avant, w * (u$apres + u$avant)))
  if (w == 1) cat(sprintf("%s %-8s x 0,4 : après %.10f  avant %.10f  somme %.10f\n", pl, q, .4 * u$apres, .4 * u$avant, .4 * (u$apres + u$avant))) }
# Capital dû (second décès le 2025-11-01 ; 2025-06-01, avant le décès de l'assuré) ; E2 : règlement à 30 jours
for (pl in c("E1", "E2")) { q <- function(S, t2) du1(S, t2, get(pl), if (pl == "E2") 30 else NA)
  cat(sprintf("%s capital dû : DE1 %.10f ; DF21 %.10f ; DE1, second décès le 2025-06-01 %.10f\n", pl, q(z1$S, "2025-11-01"), q(z21$S, "2025-11-01"), q(z1$S, "2025-06-01"))) }
