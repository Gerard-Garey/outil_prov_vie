source("v2_noyau.R"); t0 <- proc.time()[[3]]
g1 <- calc2(); cat("temps G1 (10 unites) :", proc.time()[[3]] - t0, "s\n"); print(g1)
g2 <- calc2(methode = "temporaire_deces_arret", taux = 0.015, g = 0.01); print(g2)
saveRDS(list(g1 = g1, g2 = g2), file.path(tempdir(), "v2.rds"))
