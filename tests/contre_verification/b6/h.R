Sys.setenv(V1_RUN = "0"); source("tests/contre_verification/b6/v1.R"); options(digits = 15)
H <- function(n, D, f, kappa, i, regle, K = 1e5, r = 0, S = D, passe = FALSE, mens = TRUE) { n <- as.Date(n); D <- as.Date(D); f <- as.Date(f); b <- bornes(D, f, as.Date(character(0)))
  L <- vapply(seq_along(b), function(j) survie0(n, b[j], kappa), 0) / survie0(n, D, kappa); s <- 0
  for (j in seq_len(length(b) - 1)) { d <- date_deces(b[j], b[j + 1], regle); s <- s + (L[j] - L[j + 1]) * K * reval_c(as.Date(S), d, r) * if (passe) reval_l(d, A) else (1 + i)^(-duree(D, d)) }; s }
cat(sprintf("H1 %.10f\nH2 %.10f\nH3 i=0 %.10f\nH3 i=1%% fin_pas %.10f\nH3 i=1%% milieu_pas %.10f\n", H("1976-01-01", "2025-12-31", "2026-12-31", 1, 0, "fin_pas"),
  H("1976-01-01", "2025-12-31", "2027-12-31", 1, 0, "fin_pas"), H("1982-01-01", "2025-12-31", "2037-12-31", 1.5, 0, "fin_pas"),
  H("1982-01-01", "2025-12-31", "2037-12-31", 1.5, 0.01, "fin_pas"), H("1982-01-01", "2025-12-31", "2037-12-31", 1.5, 0.01, "milieu_pas")))
# H4 : partage DE1 + DE2 = valeur d'un bloc depuis D (taux 0, revalorisation 0)
a <- H("1982-01-01", "2022-12-31", "2025-12-31", 1.5, 0, "fin_pas"); s <- survie0(as.Date("1982-01-01"), A, 1.5) / survie0(as.Date("1982-01-01"), as.Date("2022-12-31"), 1.5)
b <- s * H("1982-01-01", "2025-12-31", "2034-12-31", 1.5, 0, "fin_pas"); cat(sprintf("H4 DE2 %.10f DE1 %.10f somme %.10f bloc %.10f\n", a, b, a + b, H("1982-01-01", "2022-12-31", "2034-12-31", 1.5, 0, "fin_pas")))
cat(sprintf("H4 DE2 avec revalorisation légale, fin_pas %.10f\n", H("1982-01-01", "2022-12-31", "2025-12-31", 1.5, 0, "fin_pas", passe = TRUE)))
