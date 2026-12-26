# Table des cas d'une IAD et d'un décès postérieur (spécification de B6b 0.1.3, § 5.6). R de base, sans `provie`, depuis la
# racine du dépôt. Deux écritures de la règle : l'algorithme du porteur, et la table par contrat transcrite à la main ;
# elles doivent être égales sur toutes les cases.
Sys.setenv(V1B_RUN = "0"); source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "v1.R")); options(digits = 15)
som <- function(z) { u <- unite(z, E1); u$apres + u$avant }
z <- cas$N1; alpha <- som(z)                                       # dossier DE1 de SN1, dernière information 2025-02-15
z$D <- "2023-05-02"; beta <- som(z)                                # unité SN1|GE1, sans dossier : instruction du 2023-05-02
z$S <- "2025-09-10"; z$D <- "2025-10-15"; delta <- som(z)          # dossier double effet propre au décès SN21, instruit
gamma <- .6 * som(list(g = "CE1", S = "2025-09-10", D = "2025-09-10", c = "1976-07-14", sal = 40000, mj = c(1, 1.5), e = fictif("2025-09-10", 26)))  # unité SN21|GE1
cat(sprintf("alpha %.10f  beta %.10f  gamma %.10f  delta %.10f\n", alpha, beta, gamma, delta))

# Écriture 1 : porteur du droit pour (assuré, contrat). ev : premier événement (deces, reconnue, en_cours, non_reconnue ;
# sans_dossier : IAD sans dossier `iad` sur le contrat) ; de, dx : dossier double effet du premier événement, du décès
# postérieur (aucun, ouvert, clos, verse : clos `regle` ou `depot_cdc`) ; x : décès postérieur couvert ; p : reconnaissance.
porteur <- function(ev, effet, de, x, dx = "aucun", p = .4) {
  rien <- list(qui = "aucun", r = 0)
  un <- function(d, event, r, verse) if (d == "ouvert") list(qui = paste0("dossier_", event), r = r) else if (d == "aucun" && !verse) list(qui = paste0("unite_", event), r = r) else rien
  if (ev == "deces") return(un(de, "premier", 1, FALSE))
  verse <- "verse" %in% c(de, dx)
  if (effet == "n_ouvre_pas") return(if (x) un(dx, "deces", 1, verse) else rien)
  if (!x) return(if (ev == "non_reconnue") (if (de == "ouvert") list(qui = "dossier_premier", r = 1) else rien) else un(de, "premier", if (ev == "reconnue") 1 else p, verse))
  porte <- if (ev == "reconnue") "premier" else "deces"; d <- c(premier = de, deces = dx); autre <- setdiff(names(d), porte)
  if (d[[porte]] == "ouvert") list(qui = paste0("dossier_", porte), r = 1) else if (d[[autre]] == "ouvert") list(qui = paste0("dossier_", autre), r = 1) else un(d[[porte]], porte, 1, verse)
}
V <- c(aucun = 0, dossier_premier = alpha, unite_premier = beta, unite_deces = gamma, dossier_deces = delta)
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
cat("cases par contrat, deux écritures égales :", n, "\n")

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
