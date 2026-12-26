# Voie 2 des valeurs du § 5.6 (0.1.3) : beta et delta par le moteur, depuis la racine du dépôt, `provie` installé (alpha et
# gamma : v2_precisions.R).
source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "env.R"))
s <- function(e, id) { d <- par_dossier(e, id); sprintf("%.10f", sum(d$montant)) }
e <- E("E1"); e$base$evenements <- e$base$evenements[e$base$evenements$id_evenement != "EV1", ]; cat("beta  (DE1 sans mise à jour)", s(e, "DE1"), "\n")
e <- E("E1"); b <- e$base; x <- b$sinistres[b$sinistres$id_sinistre == "SN1", ]; x$id_sinistre <- "SN21"; x$date_survenance <- D("2025-09-10"); x$date_declaration <- D("2025-09-30"); x$date_saisie <- D("2025-10-01"); x$date_instruction <- D("2025-10-15")
b$sinistres$nature_sinistre[b$sinistres$id_sinistre == "SN1"] <- "iad"; b$sinistres <- rbind(b$sinistres, x)
x <- b$dossiers[b$dossiers$id_dossier == "DE1", ]; x$id_dossier <- "DF21"; x$id_sinistre <- "SN21"; x$date_ouverture <- D("2025-10-15"); b$dossiers <- rbind(b$dossiers, x)
x <- b$famille[b$famille$id_sinistre %in% "SN1", ]; x$id_membre <- sub("MN1", "MF1", x$id_membre); x$id_sinistre <- "SN21"; x$date_saisie <- D("2025-10-15"); b$famille <- rbind(b$famille, x); e$base <- b
cat("delta (DF21)", s(e, "DF21"), " ; DE1 et DF21 comptés tous deux aujourd'hui :", s(e, c("DE1", "DF21")), "\n")
