# Cas recalculables à la main de la spécification de B6b (§ 10.3) ; R de base, sans `provie`.
Sys.setenv(V1B_RUN = "0"); source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "v1.R")); options(digits = 15)
pr <- function(nom, x, main) cat(sprintf("%-4s calcul %.10f  à la main %.10f  écart %.1e\n", nom, x, main, abs(x - main)))
# contrat d'essai : capital 100 000, 24 mois, versement global, 18 ans, sans revalorisation, taux 0, frais nuls ; S = D = A
G$H <- list(cap = function(sal, conj, enf) 1e5, taux = 1, lim = 18, etu = NA, duree = 24, lim_c = NA, r = 0, mode = "global", tarif = 0)
p <- list(kappa = 1.5, regle = "fin_pas", g1 = 0, g2 = 0, taux = 0)
z <- function(ages, poids) list(g = "H", S = "2025-12-31", D = "2025-12-31", c = "1980-01-01", sal = NA, mj = c(1, 1),
  e = list(list(d = do.call(c, lapply(ages, function(a) plus_ans(plus_ans(A, -a), 18) - 1)), p = poids)))
q <- 1.5 * 0.0025
pr("O1", 0.6 * unite(z(0, 1), p)$apres, 0.6 * 1e5 * (1 - (1 - q)^2))
# deux âges, 0 et 17 ans, un sur deux : l'enfant de 17 ans atteint 18 ans le 2026-12-31, dernier jour à charge le 30
pr("O2", 0.6 * unite(z(c(0, 17), c(.5, .5)), p)$apres, 0.6 * 1e5 * (0.5 * q * 364 / 365 + 0.5 * (1 - (1 - q)^2)))
# probabilité moyenne : 7 hommes et 8 femmes de 40 à 49 ans, 2 hommes et 1 femme de 50 à 59 ans, 1 femme de moins de 40 ans
pr("O3", omega(dc, PI1), (7 * .60 + 8 * .55 + 2 * .45 + .35 + .30) / 19)
pr("O4", nombre_tardifs(dc)[["deces"]], 5 / 13)
# SN1 en invalidité absolue et définitive sans effet : 4 dossiers sur 13 se déclarent au trimestre suivant
pr("O5", nombre_tardifs(dc[dc$k != 1, ])[["deces"]], 4 / 13)
# second décès connu, sans dossier : 86 250 x (1 + 3 % x 30 / 365) x 1,01, du 2025-12-01 au 2025-12-31
pr("O6", du_sans_dossier("CE1", "2025-10-20", "2025-12-01", 30000, 1, 1.5, 1)[["montant"]], 86250 * (1 + .03 * 30 / 365) * 1.01)
