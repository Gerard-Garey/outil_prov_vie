# Compléments 0.1.1 de la spécification de B6b, voie 2 : le moteur, sur des bases modifiées (aides de v2.R, reprises par leur
# texte). Depuis la racine du dépôt, `provie` installé.
rep_ <- Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"); source(file.path(rep_, "env.R"))
t_ <- parse(file.path(rep_, "v2.R")); aides <- c("AP", "AV", "DU", "ajouter_dossier", "ajouter_membre", "structure_ouverte", "copier_contrat")
for (x in t_) if (is.call(x) && identical(x[[1]], as.name("<-")) && is.name(x[[2]]) && as.character(x[[2]]) %in% aides) eval(x)
l <- function(...) cat(sprintf(...), "\n")
# P2 : SN1 en IAD, dossier DE1 ouvert ; décès SN21 de AN1 le 2025-09-10, non instruit
deces_21 <- function(b) {
  s <- b$sinistres[b$sinistres$id_sinistre == "SN1", ]; s$id_sinistre <- "SN21"; s$date_survenance <- D("2025-09-10"); s$date_declaration <- D("2025-09-30"); s$date_saisie <- D("2025-10-01"); s$date_instruction <- D(NA)
  b$sinistres$nature_sinistre[b$sinistres$id_sinistre == "SN1"] <- "iad"; b$sinistres <- rbind(b$sinistres, s); b
}
e <- E("E1"); e$base <- deces_21(e$base); d <- par_dossier(e, "DE1"); l("P2 dossier DE1 : %.10f + %.10f", montant(d, "DE1", AP), montant(d, "DE1", AV))
v <- ns$vue_a_date(e$base, e$plan$arrete, e$plan$donnees, e$plan$conventions, character(0)); s <- ns$situations_rentes_a_constituer(v, "double_effet"); print(s[, c("id_sinistre", "situation", "id_garantie_souscrite", "versions")])
b <- ajouter_dossier(e$base, "DF21", "SN21", "GE1", "2025-10-02")
f <- b$famille[b$famille$id_membre %in% c("MN1C", "MN11"), ]; f$id_membre <- c("MN21C", "MN211"); f$id_sinistre <- "SN21"; f$date_naissance <- D(c("1976-07-14", NA))
f$situation <- c(NA, "scolarise"); f$date_saisie <- D("2025-12-20"); b$famille <- rbind(b$famille, f); e$base <- b; e$plan <- structure_ouverte(e$plan, 1.5)
d <- par_dossier(e, "DF21"); l("P2 décès seul, avant poids : %.10f + %.10f ; x 0,60 : %.10f", montant(d, "DF21", AP), montant(d, "DF21", AV), .6 * (montant(d, "DF21", AP) + montant(d, "DF21", AV)))
# P3 : SN19 muni d'un dossier, famille complète, instruction pendante : plan de E1, puis majorations réelles (1 ; 1)
for (reel in c(FALSE, TRUE)) { e <- E("E1"); b <- ajouter_dossier(e$base, "DE19", "SN19", "GE1", "2025-12-20"); e$base <- ajouter_membre(ajouter_membre(b, "C", 19, "conjoint", "1980-04-24"), "1", 19, "enfant", "2015-01-01")
  if (reel) e$plan <- structure_ouverte(e$plan, 1); d <- par_dossier(e, "DE19"); l("P3 majorations %s : %.10f + %.10f", if (reel) "réelles" else "moyennes", montant(d, "DE19", AP), montant(d, "DE19", AV)) }
# P6 : SN19 couvert par CE1 et CE4 ; dossiers `deces` : aucun, sur CE1 seul, sur les deux
for (n in 0:2) { e <- E("E1"); b <- copier_contrat(e$base, "CE2", "CE4", "AN19", "X19"); if (n == 0) b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DD19", ]
  if (n == 2) { x <- b$dossiers[b$dossiers$id_dossier == "DD19", ]; x$id_dossier <- "DG19"; x$id_garantie_souscrite <- "GD4"; b$dossiers <- rbind(b$dossiers, x) }
  v <- ns$vue_a_date(b, e$plan$arrete, e$plan$donnees, e$plan$conventions, character(0)); s <- ns$situations_rentes_a_constituer(v, "double_effet"); l("P6 dossiers deces %d : versions trouvées %d", n, s$versions[s$id_sinistre == "SN19"]) }
# aucune affiliation multiple dans la base de E1 et E2 : la recherche élargie n'y ajoute aucune unité
a <- E("E1")$base$affiliations; l("P6 assurés à plusieurs affiliations, base de E1 : %d", sum(table(a$id_assure) > 1))
