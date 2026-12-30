# Voie 2 des cas du rang 3 (spécification de B6b 0.1.14, § 5.6 et § 10.1) : montants que le moteur donne aux dossiers DE1 (IAD,
# SN1) et DF21 (décès SN21) avant la règle de l'IAD ; ce sont les montants gardés, ou écartés. Depuis la racine du dépôt,
# `provie` installé (version antérieure au rang 3). Deux minutes.
source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "env.R"))
base21 <- function(e) {
  b <- e$base; x <- b$sinistres[b$sinistres$id_sinistre == "SN1", ]
  x$id_sinistre <- "SN21"; x$date_survenance <- D("2025-09-10"); x$date_declaration <- D("2025-09-30"); x$date_saisie <- D("2025-10-01"); x$date_instruction <- D("2025-10-15")
  b$sinistres$nature_sinistre[b$sinistres$id_sinistre == "SN1"] <- "iad"; b$sinistres <- rbind(b$sinistres, x)
  x <- b$dossiers[b$dossiers$id_dossier == "DE1", ]; x$id_dossier <- "DF21"; x$id_sinistre <- "SN21"; x$date_ouverture <- D("2025-10-15"); b$dossiers <- rbind(b$dossiers, x)
  x <- b$famille[b$famille$id_sinistre %in% "SN1", ]; x$id_membre <- sub("MN1", "MF1", x$id_membre); x$id_sinistre <- "SN21"; x$date_saisie <- D("2025-10-15"); b$famille <- rbind(b$famille, x)
  e$base <- b; e
}
ev <- function(e, id, dossier, type, effet, motif = NA, montant = NA) { b <- e$base; x <- b$evenements[b$evenements$id_evenement == "EV10C", ]
  x$id_evenement <- id; x$id_dossier <- dossier; x$id_sinistre <- b$dossiers$id_sinistre[b$dossiers$id_dossier == dossier]; x$type_evenement <- type; x$date_effet <- D(effet); x$date_saisie <- D(effet) + 10
  x$motif <- motif; x$montant <- montant; if (type == "second_deces") { x$source_information <- "courrier"; x$justificatif <- "acte_deces" }
  b$evenements <- rbind(b$evenements, x); e$base <- b; e }
verser <- function(e, dossier, date) { e <- ev(e, paste0("EV", dossier), dossier, "cloture_dossier", date, "regle"); b <- e$base; x <- b$prestations[b$prestations$id_prestation == "PR10", ]
  x$id_prestation <- paste0("PR", dossier); x$id_dossier <- dossier; x$date_reglement <- D(date); x$date_saisie <- D(date); x$montant <- 80000; b$prestations <- rbind(b$prestations, x); e$base <- b; e }
sortie <- function(nom, e) { r <- calculer_provisions(e$base, e$plan, e$tables); p <- r$provisions[r$provisions$segmentation == "ensemble", ]
  d <- r$dossiers[r$dossiers$id_dossier %in% c("DE1", "DF21"), ]
  cat("\n==", nom, "\n"); if (any(!is.na(p$motif_arret))) print(p[, c("poste", "motif_arret")])
  for (i in seq_len(nrow(d))) cat(sprintf("%-5s %-26s %.10f  %s\n", d$id_dossier[i], d$poste[i], d$montant[i], d$statut_resultat[i]))
  cat(sprintf("somme %.10f ; total %.10f\n", sum(d$montant), p$montant[p$poste == "total"])) }
for (cc in c("E1", "E2")) {
  sortie(paste(cc, "deux ouverts"), base21(E(cc)))
  sortie(paste(cc, "direct : versé sur IAD, ouvert sur décès"), verser(base21(E(cc)), "DE1", "2025-06-01"))
  sortie(paste(cc, "inverse : ouvert sur IAD, versé sur décès"), verser(base21(E(cc)), "DF21", "2025-12-01"))
}
# capital dû
for (cc in c("E1", "E2")) {
  e <- ev(base21(E(cc)), "EVX", "DE1", "second_deces", "2025-11-01"); sortie(paste(cc, "capital dû sur l'IAD (second décès 2025-11-01), ouvert sur décès"), e)
  sortie(paste(cc, "deux capitaux dus"), ev(e, "EVY", "DF21", "second_deces", "2025-11-01"))
  e <- ev(base21(E(cc)), "EVX", "DF21", "second_deces", "2025-11-01"); sortie(paste(cc, "ouvert sur l'IAD, capital dû sur le décès"), e)
}
# second décès connu par la seule famille du décès : DE1 reste un engagement en cours
e <- base21(E("E1")); e$base$famille$date_deces[e$base$famille$id_membre == "MF1C"] <- D("2025-11-01"); sortie("E1 second décès lu dans la famille du décès", e)
e <- ev(base21(E("E1")), "EVX", "DF21", "second_deces", "2025-11-01")
sortie("E1 versé sur l'IAD, capital dû sur le décès", verser(e, "DE1", "2025-12-01"))
e <- ev(base21(E("E1")), "EVX", "DE1", "second_deces", "2025-11-01"); sortie("E1 capital dû sur l'IAD, versé sur le décès", verser(e, "DF21", "2025-12-01"))
# conjoint mort avant l'assuré, connu du seul dossier de l'IAD
e <- ev(base21(E("E1")), "EVX", "DE1", "second_deces", "2025-06-01"); e$base$famille$date_deces[e$base$famille$id_membre == "MF1C"] <- D("2025-06-01"); sortie("E1 second décès 2025-06-01 sur l'IAD, famille du décès à jour", e)
# affiliation à CE1 finie avant le décès : le décès n'est pas couvert (D11a, déclaré `conserver`) ; DE1 inchangé avant la règle
e <- base21(E("E1")); b <- e$base; b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DF21", ]; k <- b$affiliations$id_affiliation == "AF1"
b$affiliations$date_fin[k] <- D("2025-08-31"); b$affiliations$motif_fin[k] <- "resiliation_contrat"; b$affiliations$date_saisie_fin[k] <- D("2025-08-31"); e$base <- b
e$plan$donnees$exclusions <- lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D11a", famille = f, action = "conserver")); sortie("E1 affiliation AF1 finie le 2025-08-31, décès non couvert, sans dossier sur le décès", e)
# M1469 et M1470 : montants de DE1 et de DF21 quand la famille d'un seul sinistre donne le second décès, ou quand DF21 est sans droit
membre <- function(e, id, colonne, v) { e$base$famille[[colonne]][e$base$famille$id_membre == id] <- v; e }
for (cc in c("E1", "E2")) {
  for (t2 in c("2025-11-01", "2025-06-01")) sortie(paste(cc, "second décès", t2, "lu dans la famille de l'IAD"), membre(base21(E(cc)), "MN1C", "date_deces", D(t2)))
  sortie(paste(cc, "second décès 2025-06-01 lu dans la famille du décès"), membre(base21(E(cc)), "MF1C", "date_deces", D("2025-06-01")))
  sortie(paste(cc, "conjoint du décès non visé : DF21 sans droit"), membre(base21(E(cc)), "MF1C", "lien", "concubin"))
  sortie(paste(cc, "conjoint de l'IAD non visé : DE1 sans droit"), membre(base21(E(cc)), "MN1C", "lien", "concubin"))
}
# remariage entre l'IAD et le décès : conjoint de SN21 né le 1990-03-03, personne différente de celui de SN1
for (cc in c("E1", "E2")) sortie(paste(cc, "conjoint du décès né le 1990-03-03"), membre(base21(E(cc)), "MF1C", "date_naissance", D("1990-03-03")))
