# Voie 2 de la spécification de B6b (§ 11) : le moteur lui-même (`provie` installé), sur des bases modifiées où l'unité sans
# dossier reçoit un dossier double effet équivalent. Aucune formule n'est réécrite ; seuls le poids w, la moyenne de la
# fenêtre et le produit des tardifs sont appliqués ici. Comparaison à la sortie de v1.R.
source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "env.R"))
v1 <- readRDS(file.path(Sys.getenv("B6B_SORTIES", dirname(tempdir())), "b6b_v1.rds"))
AP <- "engagements_en_cours"; AV <- "seconds_deces_non_connus"; DU <- "capitaux_dus"
ajouter_dossier <- function(b, id, sinistre, version, ouverture) {
  d <- b$dossiers[b$dossiers$id_dossier == "DE1", ]; d$id_dossier <- id; d$id_sinistre <- sinistre; d$id_garantie_souscrite <- version
  d$date_ouverture <- D(ouverture); b$dossiers <- rbind(b$dossiers, d); b
}
ajouter_membre <- function(b, suf, k, lien, naissance, situation = NA, deces = NA, saisie = "2025-12-20") {
  f <- b$famille[b$famille$id_membre == "MN1C", ]; f$id_membre <- paste0("MN", k, suf); f$id_assure <- paste0("AN", k); f$id_sinistre <- paste0("SN", k)
  f$lien <- lien; f$date_naissance <- D(naissance); f$situation <- situation; f$date_deces <- D(deces); f$date_saisie <- D(saisie)
  b$famille <- rbind(b$famille, f); b
}
structure_ouverte <- function(plan, enfants) { # majorations d'un dossier ouvert : conjoint certain, `enfants`
  plan$postes$double_effet$engagements_en_cours$parametres$structure_familiale <- list(taux_conjoint = 1, nombre_enfants = enfants); plan
}
ecart <- function(a, b) max(abs(a - b) / pmax(1, abs(b)))
dire <- function(nom, v2, v1) cat(sprintf("%-44s voie 2 %.10f  voie 1 %.10f  écart relatif %.1e\n", nom, v2, v1, ecart(v2, v1)))

for (cc in c("E1", "E2")) {
  # SN18 : famille connue ; dossier ouvert à l'instruction
  e <- E(cc); e$base <- ajouter_dossier(e$base, "DE18", "SN18", "GE1", "2025-05-05"); d <- par_dossier(e, "DE18")
  dire(paste(cc, "SN18, après l'arrêté"), montant(d, "DE18", AP), v1[[cc]]$SN18$apres); dire(paste(cc, "SN18, avant l'arrêté"), montant(d, "DE18", AV), v1[[cc]]$SN18$avant)
  # SN19 : famille inconnue ; dossier ouvert sans instruction, conjoint né à l'écart d'âge du plan, un enfant sans date de
  # naissance (mélange D03a sur loi_age_enfant, sans borne) scolarisé. Un sinistre non instruit prend les majorations de
  # structure_familiale : elle est posée ici à celle d'un dossier ouvert, (1 ; m), et non (0,6 ; 1,2) (§ 3.3)
  e <- E(cc); e$base <- ajouter_dossier(e$base, "DE19", "SN19", "GE1", "2025-12-20")
  e$base <- ajouter_membre(ajouter_membre(e$base, "C", 19, "conjoint", "1980-04-24"), "1", 19, "enfant", NA, "scolarise")
  e$plan <- structure_ouverte(e$plan, 1.5); d <- par_dossier(e, "DE19")
  dire(paste(cc, "SN19, après l'arrêté, avant poids"), montant(d, "DE19", AP), v1[[cc]]$SN19$apres); dire(paste(cc, "SN19, avant l'arrêté, avant poids"), montant(d, "DE19", AV), v1[[cc]]$SN19$avant)
}

# Tardifs de E1 : dossiers de la fenêtre transposés dans la base (survenance t_u = 2025-11-15, naissances décalées), sans
# instruction ni événement. Le contrat CE2, résilié le 2025-06-30, est remis en cours : la version lue est celle du dossier.
tu <- D("2025-11-15"); ks <- c(2, 4, 8, 14, 17); ids <- paste0("DE", ks); sn <- paste0("SN", ks); b0 <- E("E1")$base
enfants <- c("2" = 3, "4" = 1, "8" = 1, "14" = 1, "17" = 1)
transposer <- function(k, naissance_142 = NULL, base = FALSE) {
  e <- E("E1"); b <- e$base; s <- paste0("SN", k); dec <- as.numeric(tu - b$sinistres$date_survenance[b$sinistres$id_sinistre == s])
  b$contrats$date_fin <- D(NA); b$contrats$motif_fin <- NA_character_; b$contrats$date_saisie_fin <- D(NA)
  i <- b$sinistres$id_sinistre == s; b$sinistres$date_survenance[i] <- tu; b$sinistres$date_declaration[i] <- tu + 20; b$sinistres$date_saisie[i] <- tu + 21; b$sinistres$date_instruction[i] <- D(NA)
  b$dossiers$date_ouverture[b$dossiers$id_sinistre == s] <- tu + 22
  b$evenements <- b$evenements[!(b$evenements$id_dossier %in% paste0("DE", k)), ]
  # naissances imputées à S, puis décalées comme les autres
  if (k == 14) { b$famille$date_naissance[b$famille$id_membre == "MN14C"] <- D("1976-02-29"); b$famille$date_naissance[b$famille$id_membre == "MN142"] <- naissance_142 }
  f <- b$famille$id_sinistre == s; b$famille$date_naissance[f] <- b$famille$date_naissance[f] + dec; b$famille$date_saisie[f] <- D("2025-12-20")
  e$base <- b; e$plan <- structure_ouverte(e$plan, enfants[[as.character(k)]]); if (base) return(e)
  d <- par_dossier(e, paste0("DE", k))
  c(montant(d, paste0("DE", k), AP), montant(d, paste0("DE", k), AV))
}
# N14 : moyenne sur les 18 âges de l'enfant sans date de naissance (versement global : linéaire en P(v))
x <- vapply(ks, function(k) if (k != 14) transposer(k) else
  rowMeans(vapply(0:17, function(a) transposer(14, structure(ns$ajouter_mois(as.numeric(D("2024-05-05")), -12L * a), class = "Date")), c(0, 0))), c(0, 0))
co <- v1$tardifs$cout$detail
# Variance de la valeur d'un dossier (§ 7.5), sur N2, dont l'échéancier est restitué : un seul paiement, à une date du pas
ech <- function(e) { r <- calculer_provisions(e$base, e$plan, e$tables)$echeanciers; r <- r[r$cle == "DE2" & r$poste %in% c(AP, AV), ]
  y <- tapply(r$flux * r$actualisation, paste(r$poste, r$date), sum); q <- tapply(r$probabilite, paste(r$poste, r$date), function(z) z[1]); sum(q * y^2) - sum(q * y)^2 }
dire("E1, N2 transposé, variance", ech(transposer(2, base = TRUE)), co$var[co$k == 2])
for (i in seq_along(ks)) { dire(paste0("E1, N", ks[i], " transposé, après l'arrêté"), x[1, i], co$apres[i]); dire(paste0("E1, N", ks[i], " transposé, avant l'arrêté"), x[2, i], co$avant[i]) }
dire("E1, N14 âge par âge (mêmes coupes)", sum(x[, 4]), sum(v1$tardifs$n14_par_age))
dire("E1, coût moyen", mean(colSums(x)), v1$tardifs$cout$valeur)
# Nombre : Chain Ladder du package sur le triangle restreint ; population pour la probabilité moyenne
e <- E("E1"); v <- ns$vue_a_date(e$base, e$plan$arrete, e$plan$donnees, e$plan$conventions, character(0))
t <- ns$reconstituer_triangles(v, "deces", "nombres", "trimestre", "ensemble", "double_effet")$triangles[[1]]
u <- ns$.unites_nombre(ns$chain_ladder(ns$diagnostiquer_triangle(t), list(facteur = 1, ecart_type_estimation = 0, sigma = 0), "retirer"), "chain_ladder")
dire("E1, décès tardifs", sum(u$valeur), v1$tardifs$nombre[["deces"]])
P <- list(age_min = c(0, 40, 50, 60), F = c(0.30, 0.55, 0.35, 0.05), M = c(0.30, 0.60, 0.45, 0.10))
js <- match(t$unites$id_sinistre, e$base$sinistres$id_sinistre); ja <- match(e$base$sinistres$id_assure[js], e$base$assures$id_assure)
ag <- ns$calculer_age(e$base$assures$date_naissance[ja], e$base$sinistres$date_survenance[js], "revolu"); sx <- e$base$assures$sexe[ja]
w <- mean(ifelse(sx == "F", P$F[findInterval(ag, P$age_min)], P$M[findInterval(ag, P$age_min)]))
dire("E1, probabilité moyenne d'ouverture", w, v1$tardifs$omega)
dire("E1, poste tardifs", sum(u$valeur) * w * mean(colSums(x)), v1$tardifs$nombre[["deces"]] * v1$tardifs$omega * v1$tardifs$cout$valeur)

# Second décès connu, sans dossier : dossier ouvert équivalent, second décès lu dans la famille
for (cc in c("E1", "E2")) {
  e <- E(cc); b <- ajouter_dossier(e$base, "DE18", "SN18", "GE1", "2025-05-05"); b$famille$date_deces[b$famille$id_membre == "MN18C"] <- D("2025-06-10"); e$base <- b
  cat(sprintf("%s SN18, second décès connu : %.10f\n", cc, montant(par_dossier(e, "DE18"), "DE18", DU)))
  e <- E(cc); b <- ajouter_dossier(e$base, "DE19", "SN19", "GE1", "2025-12-20"); e$plan <- structure_ouverte(e$plan, 1.5)
  e$base <- ajouter_membre(ajouter_membre(b, "C", 19, "conjoint", "1982-05-20", deces = "2025-12-01"), "1", 19, "enfant", "2015-01-01")
  cat(sprintf("%s SN19, second décès connu, 1,5 enfant : %.10f\n", cc, montant(par_dossier(e, "DE19"), "DE19", DU)))
}

# Deux contrats : SN19 couvert aussi par CE4, copie de CE2 en cours (versement par enfant, 120 mois, conjoint 54 ans)
copier_contrat <- function(b, de, vers, assure, numero) {
  x <- b$contrats[b$contrats$id_contrat == de, ]; x$id_contrat <- vers; x$date_fin <- D(NA); x$motif_fin <- NA_character_; x$date_saisie_fin <- D(NA); b$contrats <- rbind(b$contrats, x)
  k <- substr(de, 3, 3)
  for (g in paste0(c("GD", "GE"), k)) { n <- sub(k, substr(vers, 3, 3), g); x <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == g, ]; x$id_garantie_souscrite <- n; x$id_contrat <- vers
    b$garanties_souscrites <- rbind(b$garanties_souscrites, x); p <- b$parametres[b$parametres$id_garantie_souscrite == g, ]; p$id_garantie_souscrite <- n; b$parametres <- rbind(b$parametres, p) }
  x <- b$affiliations[b$affiliations$id_assure == assure, ][1, ]; x$id_affiliation <- paste0("AF", numero); x$id_contrat <- vers; b$affiliations <- rbind(b$affiliations, x); b
}
e <- E("E1"); b <- copier_contrat(e$base, "CE2", "CE4", "AN19", "X19"); b <- ajouter_dossier(ajouter_dossier(b, "DE19", "SN19", "GE1", "2025-12-20"), "DF19", "SN19", "GE4", "2025-12-20")
x <- b$dossiers[b$dossiers$id_dossier == "DD19", ]; x$id_dossier <- "DG19"; x$id_garantie_souscrite <- "GD4"; b$dossiers <- rbind(b$dossiers, x)
e$base <- ajouter_membre(ajouter_membre(b, "C", 19, "conjoint", "1980-04-24"), "1", 19, "enfant", NA, "scolarise"); e$plan <- structure_ouverte(e$plan, 1.5)
d <- par_dossier(e, c("DE19", "DF19"))
dire("E1 SN19 sur CE1, après, avant poids", montant(d, "DE19", AP), v1$E1$SN19$apres)
dire("E1 SN19 sur CE4, après, avant poids (x 1,5)", 1.5 * montant(d, "DF19", AP), v1$E1$SN19_CE4$apres); dire("E1 SN19 sur CE4, avant, avant poids (x 1,5)", 1.5 * montant(d, "DF19", AV), v1$E1$SN19_CE4$avant)
