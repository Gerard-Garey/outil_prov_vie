# Contre-vérification hors CI de Chain Ladder, de l'écart-type de Mack et des tests de Mack
# (1994) par `ChainLadder` (spécification de B3, docs/specifications/b3-famille-triangle-v1.md,
# § B.9, version 1.1.4 ; #247, critère 1 ; M898). Lancé à la main, sur ordre du mainteneur,
# jamais par la CI ni par les batteries ; `ChainLadder` n'est pas une dépendance du package.
# Installation constatée sous R 4.3.3 (§ B.9) : `ChainLadder` 0.2.21, avec `Deriv` 4.1.6 pris
# dans l'archive CRAN (la version courante exige R >= 4.5), `gfortran`, une BLAS et les paquets
# recommandés ; 91 dépendances récursives, dont aucune n'est `rJava`. Le script prend la
# bibliothèque de l'environnement (R_LIBS, .libPaths()).
# Usage, depuis la racine du dépôt : Rscript tests/contre_verification/b3_chainladder.R
# Triangles publiés, saisis sur la source et comparés par identical() aux jeux de `ChainLadder` :
#   - RAA, Mack (1994), « Measuring the Variability of Chain Ladder Reserve Estimates », CAS
#     Forum, p. 126 (triangle principal ; résultats publiés p. 130, tests p. 160-161 et 167) ;
#   - Taylor-Ashe, Mack (1993), ASTIN Bulletin 23(2), table 1, p. 221 (résultats tables 2 et 3) ;
#   - Mortgage (Sanders 1990), Mack (1993), table 4, p. 223 (tables 5 et 6), puis avec la queue
#     de Mack (1999), ASTIN Bulletin 29(2), tables 1 et 2 : f_ult = 1,05, s_ult = 0,02, σ_ult = 71.
# MackChainLadder(est.sigma = "Mack") (le défaut de `ChainLadder` est "log-linear", écarté),
# alpha = 1, poids 1 ; dfCorTest() et cyEffTest() comparés sur T, Var, Z, E et Var, non sur
# Range (cyEffTest prend 1,96 là où Mack prend 2).
# Coquilles des sources (§ B.0, mesurées) : Mack (1993), p. 221, σ̂²_9/1000 imprimé « 0.477 »
# (la formule de la p. 217 donne 0,4466 ; la table 3 n'est cohérente qu'avec 0,447) ; Mack
# (1999), table 2, Ĉ_2,9 et Ĉ_4,9 imprimés 4219 et 7698 (calcul : 4209,117 et 7688,163, que
# confirme la ligne Ĉ_i,ult de la même table) ; Mack (1999), p. 366, ΣĈ_i,ult imprimé « 48906 »
# (écart d'arrondi de la source, erratum 1.1.4, M921).
# Le script imprime la version de R, celle du package, la date, chaque valeur à 15 chiffres et
# l'accord de son arrondi avec la valeur publiée. Les valeurs imprimées sont écrites en dur dans
# tests/unitaires/triangle.R, avec ces versions et cette date, et comparées à 1e-10 mixte ; ce
# script reste hors CI pour les régénérer (sur ordre du mainteneur, tableau avant / après).
if (!requireNamespace("ChainLadder", quietly = TRUE)) {
  stop("ChainLadder n'est pas install\u00e9 : contre-v\u00e9rification non ex\u00e9cut\u00e9e", call. = FALSE)
}
suppressPackageStartupMessages(library(ChainLadder))
triangle <- function(lignes) {
  n <- length(lignes)
  m <- matrix(NA_real_, n, n)
  for (i in seq_len(n)) m[i, seq_along(lignes[[i]])] <- lignes[[i]]
  m
}
RAA_P126 <- triangle(list(
  c(5012, 8269, 10907, 11805, 13539, 16181, 18009, 18608, 18662, 18834),
  c(106, 4285, 5396, 10666, 13782, 15599, 15496, 16169, 16704),
  c(3410, 8992, 13873, 16141, 18735, 22214, 22863, 23466),
  c(5655, 11555, 15766, 21266, 23425, 26083, 27067),
  c(1092, 9565, 15836, 22169, 25955, 26180),
  c(1513, 6445, 11702, 12935, 15852),
  c(557, 4020, 10946, 12314),
  c(1351, 6947, 13112),
  c(3133, 5395),
  2063))
TAYLOR_ASHE_T1 <- triangle(list(
  c(357848, 1124788, 1735330, 2218270, 2745596, 3319994, 3466336, 3606286, 3833515, 3901463),
  c(352118, 1236139, 2170033, 3353322, 3799067, 4120063, 4647867, 4914039, 5339085),
  c(290507, 1292306, 2218525, 3235179, 3985995, 4132918, 4628910, 4909315),
  c(310608, 1418858, 2195047, 3757447, 4029929, 4381982, 4588268),
  c(443160, 1136350, 2128333, 2897821, 3402672, 3873311),
  c(396132, 1333217, 2180715, 2985752, 3691712),
  c(440832, 1288463, 2419861, 3483130),
  c(359480, 1421128, 2864498),
  c(376686, 1363294),
  344014))
MORTGAGE_T4 <- triangle(list(
  c(58046, 127970, 476599, 1027692, 1360489, 1647310, 1819179, 1906852, 1950105),
  c(24492, 141767, 984288, 2142656, 2961978, 3683940, 4048898, 4115760),
  c(32848, 274682, 1522637, 3203427, 4445927, 5158781, 5342585),
  c(21439, 529828, 2900301, 4999019, 6460112, 6853904),
  c(40397, 763394, 2920745, 4989572, 5648563),
  c(90748, 951994, 4210640, 5866482),
  c(62096, 868480, 1954797),
  c(24983, 284441),
  13121))

cat("R :", R.version.string, "\n")
cat("ChainLadder :", as.character(utils::packageVersion("ChainLadder")), "\n")
cat("date :", format(Sys.Date()), "\n")
saisie <- function(a, b) {
  b <- unclass(b)
  dimnames(b) <- NULL
  attr(b, "class") <- NULL
  identical(a, matrix(as.numeric(b), nrow(b)))
}
cat("saisie identical() aux jeux de ChainLadder : RAA", saisie(RAA_P126, ChainLadder::RAA),
    "; Taylor-Ashe (GenIns)", saisie(TAYLOR_ASHE_T1, ChainLadder::GenIns),
    "; Mortgage", saisie(MORTGAGE_T4, ChainLadder::Mortgage), "\n")
imprimer <- function(nom, x) cat(sprintf("%-28s %s\n", nom, paste(formatC(unname(x), digits = 15, format = "g"), collapse = " ")))
publie <- function(nom, x, attendu) {
  cat(sprintf("%-28s publie %s, arrondi du calcul %s : %s\n", nom, paste(attendu, collapse = " "),
              paste(x, collapse = " "), if (isTRUE(all(x == attendu))) "accord" else "ECART"))
}
mack <- function(nom, m, queue = FALSE) {
  n <- nrow(m)
  M <- MackChainLadder(as.triangle(m), est.sigma = "Mack", alpha = 1,
                       tail = if (queue) 1.05 else FALSE, tail.se = if (queue) 0.02 else NULL,
                       tail.sigma = if (queue) 71 else NULL)
  s <- summary(M)
  der <- ncol(M$Mack.S.E)
  cat("\n==", nom, if (queue) "(queue 1,05 ; 0,02 ; 71)" else "(sans queue)", "==\n")
  imprimer("f", M$f[seq_len(n - 1L)])
  imprimer("sigma2", M$sigma[seq_len(n - 1L)]^2)
  imprimer("ultimes", M$FullTriangle[, ncol(M$FullTriangle)])
  imprimer("IBNR", s$ByOrigin$IBNR)
  imprimer("Mack.S.E", M$Mack.S.E[, der])
  imprimer("Mack.ProcessRisk", M$Mack.ProcessRisk[, der])
  imprimer("Mack.ParameterRisk", M$Mack.ParameterRisk[, der])
  imprimer("Total.Mack.S.E", M$Total.Mack.S.E)
  imprimer("Total.ProcessRisk", M$Total.ProcessRisk[length(M$Total.ProcessRisk)])
  imprimer("Total.ParameterRisk", M$Total.ParameterRisk[length(M$Total.ParameterRisk)])
  imprimer("total IBNR", sum(sort(s$ByOrigin$IBNR)))
  invisible(list(M = M, s = s, der = der))
}
tests <- function(nom, m) {
  d <- dfCorTest(as.triangle(m))
  cy <- cyEffTest(as.triangle(m))
  cat("\n==", nom, ": tests de Mack (1994) ==\n")
  imprimer("dfCorTest T", d$T_stat)
  imprimer("dfCorTest Var", d$Var)
  imprimer("cyEffTest Z", cy$Z)
  imprimer("cyEffTest E", cy$E)
  imprimer("cyEffTest Var", cy$Var)
  print(cy$test_table)
  invisible(list(d = d, cy = cy))
}

r <- mack("RAA", RAA_P126)
t_raa <- tests("RAA", RAA_P126)
cat("\nRAA, valeurs publiees (Mack 1994, p. 130, 161, 167) :\n")
publie("sigma2_0, sigma2_1", round(r$M$sigma[1:2]^2), c(27883, 1109))
publie("sigma2_8 (extrapole)", round(r$M$sigma[9]^2, 2), 1.34)
publie("IBNR_2, total", round(c(r$s$ByOrigin$IBNR[2], sum(r$s$ByOrigin$IBNR))), c(154, 52135))
publie("s.e. 2, 10, total", round(c(r$M$Mack.S.E[c(2, 10), r$der], r$M$Total.Mack.S.E)), c(206, 24566, 26909))
publie("T, borne a 50 %", round(c(t_raa$d$T_stat, stats::qnorm(0.75) * sqrt(t_raa$d$Var)), 3), c(0.070, 0.127))
publie("Z, intervalle (z = 2)", round(c(t_raa$cy$Z, t_raa$cy$E + c(-2, 2) * sqrt(t_raa$cy$Var)), 3), c(14, 8.886, 16.864))

r <- mack("Taylor-Ashe", TAYLOR_ASHE_T1)
t_ta <- tests("Taylor-Ashe", TAYLOR_ASHE_T1)
cat("\nTaylor-Ashe, valeurs publiees (Mack 1993, tables 2 et 3, en milliers) :\n")
publie("total, s.e. total en %", c(round(sum(r$s$ByOrigin$IBNR) / 1000), round(100 * r$M$Total.Mack.S.E / sum(r$s$ByOrigin$IBNR))),
       c(18681, 13))
publie("IBNR_2, s.e. 2 en %", c(round(r$s$ByOrigin$IBNR[2] / 1000), round(100 * r$M$Mack.S.E[2, r$der] / r$s$ByOrigin$IBNR[2])),
       c(95, 80))

r <- mack("Mortgage", MORTGAGE_T4)
cat("\nMortgage, valeurs publiees (Mack 1993, tables 5 et 6, en milliers) :\n")
publie("total, s.e. total en %", c(round(sum(r$s$ByOrigin$IBNR) / 1000), round(100 * r$M$Total.Mack.S.E / sum(r$s$ByOrigin$IBNR))),
       c(14547, 26))
r <- mack("Mortgage", MORTGAGE_T4, queue = TRUE)
ult <- r$M$FullTriangle[, ncol(r$M$FullTriangle)]
cat("\nMortgage avec queue, valeurs publiees (Mack 1999, table 2, en milliers) :\n")
publie("ultimes 1, 9", round(ult[c(1, 9)] / 1000), c(2048, 1743))
# somme imprimée 48906 (Mack 1999, p. 366) : écart d'arrondi de la source, documenté (spécification,
# § B.0, erratum 1.1.4, M921) : le calcul donne 48 905,31 (arrondi 48905), la somme des arrondis de
# la ligne Ĉ_i,ult 48907 ; 48906 est compatible avec 1,05 x la somme des Ĉ_i9 arrondis au millier,
# une fois corrigées les deux coquilles de la table 2 (1,05 x 46 577 = 48 905,85), ce que la
# source ne dit pas
cat(sprintf("%-28s imprime 48906, arrondi du calcul %s, somme des arrondis %s : ecart d'arrondi de la source, documente (B.0)\n",
            "somme des ultimes", round(sum(ult) / 1000), sum(round(ult / 1000))))
publie("s.e. 1, 9, total", round(c(r$M$Mack.S.E[c(1, 9), r$der], r$M$Total.Mack.S.E) / 1000), c(107, 2293, 4054))
imprimer("ultime 1 - 1950105 x 1,05", ult[1] - 1950105 * 1.05)
