# Compléments 0.1.1 de la spécification de B6b, voie 1 : R de base, sans `provie`. Depuis la racine du dépôt.
Sys.setenv(V1B_RUN = "0"); source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "v1.R")); options(digits = 15)
l <- function(...) cat(sprintf(...), "\n"); u2 <- function(z, p = E1) { u <- unite(z, p); c(apres = u$apres, avant = u$avant, somme = u$apres + u$avant, K0 = u$K0) }
co <- cout(FENETRE, E1); n <- nombre_tardifs(dc)[["deces"]]; o <- omega(dc, PI1)
# P1 : tardifs sous une IAD (SN1) : reconnaissance non lue ; `n_ouvre_pas` retire SN1 du triangle et de la moyenne
d1 <- dc[dc$k != 1, ]; l("P1 ouvre, toute probabilité %.10f ; n_ouvre_pas : N %.10f omega %.10f poste %.10f", n * o * co$valeur, nombre_tardifs(d1)[["deces"]], omega(d1, PI1), nombre_tardifs(d1)[["deces"]] * omega(d1, PI1) * co$valeur)
# P2 : SN1 en IAD en cours, dossier DE1 ouvert ; décès de AN1 le 2025-09-10 (SN21), non instruit
z1 <- cas$N1; a <- u2(z1); S2 <- "2025-09-10"
z2 <- list(g = "CE1", S = S2, D = S2, c = "1976-07-14", sal = 40000, mj = c(1, 1.5), e = fictif(S2, 26)); b <- u2(z2)
w <- pi_de(PI1, "M", age_revolu(D_("1980-07-14"), D_(S2)))
l("P2 dossier DE1 poids 1 : %.10f + %.10f = %.10f ; décès seul : w %.2f x (%.10f + %.10f) = %.10f + %.10f = %.10f", a[1], a[2], a[3], w, b[1], b[2], w * b[1], w * b[2], w * b[3])
l("P2 E2 : dossier %.10f ; décès seul %.10f", u2(z1, E2)[3], .6 * u2(z2, E2)[3])
# même décès, instruit le 2025-10-15, famille de SN1 recopiée au sinistre : unité de famille connue, poids 1
z3 <- z1; z3$S <- S2; z3$D <- "2025-10-15"; x <- u2(z3); l("P2 décès instruit, famille connue : %.10f + %.10f = %.10f", x[1], x[2], x[3])
# P3 : SN19, instruction pendante, famille complète (conjoint né le 1980-04-24, enfant né le 2015-01-01)
f <- n19(D = "2025-10-20", e = list(un(der("2015-01-01", 18)))); f$mj <- c(1, 1); r <- u2(f); f$mj <- c(.6, 1.2); m <- u2(f)
l("P3 unité, K0 %.0f : %.10f + %.10f = %.10f ; dossier ouvert avant #447, K0 %.0f : %.10f + %.10f = %.10f ; %.4f", r[4], r[1], r[2], r[3], m[4], m[1], m[2], m[3], m[3] / r[3] - 1)
# P4 : second décès connu sous D13, p = 0,5
k <- du_sans_dossier("CE1", "2025-10-20", "2025-12-01", 30000, 1, 1.5, 1)["montant"]; l("P4 capital entier %.10f ; x p %.10f", k, k / 2)
# P7 : colonnes du champ survenances
l("P7 nombre_valeur %.10f ; max %.10f ; variance_processus %.4f ; variance_estimation %.4f ; cv %.10f", n * o, max(co$detail$x), co$s2 + co$vbar, co$s2 / 5, co$cv)
