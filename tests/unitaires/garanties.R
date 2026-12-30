# Tests unitaires du module `garanties` (R/garanties.R ; spécification de B2, § 4.1 et § 7.1,
# critère (1.1)). Exécuté par tests/test_unitaires.R : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini.
# Les copies altérées du catalogue sont écrites octet par octet (writeBin) : une écriture par
# writeLines() sous une locale C traduirait les caractères non ASCII.

ns <- asNamespace("provie")
lire_catalogue <- ns$.lire_catalogue
source_catalogue <- system.file("extdata", "garanties", package = "provie")
fichiers_catalogue <- c("garanties.csv", "etats.csv", "transitions.csv", "flux.csv", "usages_tables.csv",
                        "postes.csv", "liens.csv", "lectures.csv")
motif_de <- function(expr) {
  tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif,
           error = function(e) paste("autre :", conditionMessage(e)))
}
refus_de <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) e)
octets <- function(chemin) readBin(chemin, "raw", n = file.info(chemin)$size)

# Copie du catalogue du package dans un dossier temporaire, puis remplacement littéral de
# `de` par `vers` dans `fichier` (une occurrence au moins).
copie_alteree <- function(fichier, de, vers) {
  dossier <- tempfile("catalogue-")
  dir.create(dossier)
  file.copy(file.path(source_catalogue, fichiers_catalogue), dossier)
  chemin <- file.path(dossier, fichier)
  texte <- rawToChar(octets(chemin))
  Encoding(texte) <- "UTF-8"
  stopifnot(grepl(de, texte, fixed = TRUE))
  writeBin(charToRaw(enc2utf8(sub(de, vers, texte, fixed = TRUE))), chemin)
  dossier
}
d <- dictionnaire()

section("garanties : catalogue de B2 (critère 1.1)")

verifier("catalogue_garanties() est exportée", "catalogue_garanties" %in% getNamespaceExports("provie"))
k <- catalogue_garanties()
verifier_egal("huit data.frame, dans l'ordre de COLONNES_CATALOGUE",
              names(k), c("garanties", "etats", "transitions", "flux", "usages_tables", "postes", "liens", "lectures"))
verifier_egal("fichiers du catalogue sous inst/extdata/garanties/ : exactement ceux de COLONNES_CATALOGUE",
              sort(list.files(source_catalogue), method = "radix"),
              sort(names(ns$COLONNES_CATALOGUE), method = "radix"))
verifier("colonnes de chaque fichier : celles de COLONNES_CATALOGUE",
         all(vapply(seq_along(k), function(i) identical(names(k[[i]]), ns$COLONNES_CATALOGUE[[i]]), NA)))
verifier("METHODES_ANC_143_12 incluse dans METHODES_CATALOGUE (spécification de B5, § 3.1, critère 5 ; ADR 0007 ; #345)",
         length(ns$METHODES_ANC_143_12) > 0L && all(ns$METHODES_ANC_143_12 %in% ns$METHODES_CATALOGUE))
verifier_egal("B2 et B4 (rangs 4b et 5a, #281, #282) : garanties deces, rente_conjoint et rente_education ; B5a (#345, rang 4b) : incapacite, famille arret_travail ; B5b (#377, rang 4a) : invalidite, famille arret_travail ; B6 (#430) : double_effet, famille deces", list(k$garanties$code_garantie, k$garanties$famille_garanties),
              list(c("deces", "rente_conjoint", "rente_education", "incapacite", "invalidite", "double_effet"),
                   c("deces", "deces", "deces", "arret_travail", "arret_travail", "deces")))
verifier_egal("B2 et B3b : quatre postes de deces, dans l'ordre du catalogue (tardifs, #259), puis B5c : maintien_garantie_deces (#414 ; spécification de B5c, § 10.3) ; B4 : rentes_en_service et arrerages_echus de rente_conjoint puis de rente_education (ADR 0014, point 22) ; B4b : rentes_a_constituer après eux (#316) ; B4c : tardifs après eux (#328) ; B5a : indemnites_journalieres_en_cours de incapacite (#345), méthode vap_indemnites_journalieres, provision psap_arret_travail ; B5b (#377, rang 4a) : rentes_en_service (vap_rente) et arrerages_echus (termes_echus_non_payes) de invalidite, provision psap_arret_travail (QB5b-9, M83) ; B5e (#391, rang 4b) : invalidite_en_attente de incapacite après les indemnités (passage_pondere), provision psap_arret_travail (spécification de B5e, § 5.3) ; B5f (#392, rang 3b) : rentes_a_constituer de invalidite après ses deux postes (vap_rente_reconstituee, méthode sans champ), provision psap_arret_travail (spécification de B5f, § 4.1) ; B6 (#430, #431 ; spécification de B6, § 6.1) : engagements_en_cours, seconds_deces_non_connus et capitaux_dus (méthodes de P1) de double_effet ; dossiers à ouvrir (#445 ; spécification de B6b, § 8.3) : deux postes",
              list(k$postes$poste, unlist(k$postes[5L, c("famille", "unite", "provision_comptes_sociaux", "meilleure_estimation", "methodes")], use.names = FALSE),
                   unlist(k$postes[14L, c("famille", "unite", "provision_comptes_sociaux", "methodes")], use.names = FALSE),
                   lapply(15:24, function(i) unlist(k$postes[i, c("code_garantie", "famille", "unite", "provision_comptes_sociaux",
                                                                  "meilleure_estimation", "methodes")], use.names = FALSE))),
              list(c("sinistres_declares_non_regles", "capitaux_non_reclames", "provision_mathematique_temporaire_deces", "tardifs",
                     "maintien_garantie_deces", "rentes_en_service", "arrerages_echus", "rentes_a_constituer", "tardifs", "rentes_en_service", "arrerages_echus",
                     "rentes_a_constituer", "tardifs", "indemnites_journalieres_en_cours", "invalidite_en_attente", "rentes_en_service",
                     "arrerages_echus", "rentes_a_constituer", "engagements_en_cours", "seconds_deces_non_connus", "capitaux_dus",
                     "dossiers_a_ouvrir", "dossiers_a_ouvrir_seconds_deces", "tardifs"),
                   c("engagement", "dossiers", "provision_mathematique_vie", "TRUE", "maintien_deces_decompose;temporaire_deces_arret"),
                   c("engagement", "dossiers", "psap_arret_travail", "vap_indemnites_journalieres"),
                   list(c("incapacite", "engagement", "dossiers", "psap_arret_travail", "TRUE", "passage_pondere"),
                        c("invalidite", "engagement", "dossiers", "psap_arret_travail", "TRUE", "vap_rente"),
                        c("invalidite", "engagement", "dossiers", "psap_arret_travail", "TRUE", "termes_echus_non_payes"),
                        c("invalidite", "engagement", "dossiers", "psap_arret_travail", "TRUE", "vap_rente_reconstituee"),
                        c("double_effet", "engagement", "dossiers", "provision_mathematique_vie", "TRUE", "temporaire_deces_conjoint"),
                        c("double_effet", "engagement", "dossiers", "psap_vie", "TRUE", "deces_conjoint_non_connus"),
                        c("double_effet", "engagement", "dossiers", "psap_vie", "TRUE", "capital_dossier;capital_dossier_reglement"),
                        # dossiers à ouvrir (#445 ; spécification de B6b, § 8.3)
                        c("double_effet", "engagement", "dossiers", "provision_mathematique_vie", "TRUE",
                          "famille_connue:temporaire_deces_conjoint_a_ouvrir;famille_inconnue:ouverture_ponderee_conjoint"),
                        c("double_effet", "engagement", "dossiers", "psap_vie", "TRUE", "seconds_deces_a_ouvrir"),
                        # décès tardifs (#446 ; spécification de B6b, § 8.3)
                        c("double_effet", "combinaison", "survenances", "psap_vie", "TRUE", "nombre:deces_tardifs_taux_ouverture;cout_moyen:vap_moyenne_ouverture"))))
verifier_egal("états lus : actif, deces, iad (B2) ; conjoint_survivant, conjoint_decede, conjoint_remarie, enfant_a_charge, enfant_etudes, enfant_handicape, enfant_fin_charge, enfant_decede (B4, § B.1) ; incapacite, invalidite, clos, retraite (B5a, § 5.5)", k$etats$etat,
              c("actif", "deces", "iad", "conjoint_survivant", "conjoint_decede", "conjoint_remarie", "enfant_a_charge", "enfant_etudes",
                "enfant_handicape", "enfant_fin_charge", "enfant_decede", "incapacite", "invalidite", "clos", "retraite"))
verifier_egal("absorbant, absence_admise et meilleure_estimation lus en logical (B5e, #390 : passage_invalidite, absence non admise ; B5c, #413 : mortalite_arret_travail, idem ; B6, #430 : mortalite_conjoint_capital, idem)",
              list(k$etats$absorbant, k$usages_tables$absence_admise, k$postes$meilleure_estimation),
              list(c(FALSE, TRUE, TRUE, FALSE, TRUE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, FALSE, FALSE, TRUE, TRUE),
                   c(FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE),
                   c(TRUE, TRUE, FALSE, rep(TRUE, 21L))))
verifier_egal("liens.csv : en-tête seul en B2 ; B4b (#316 ; spécification de B4b, § 4.1) : ouverture_rente de rente_conjoint et de rente_education vers deces ; B5e (#391, rang 4a ; spécification de B5e, § 5.3) : passage de incapacite vers invalidite ; B5c (#413 ; spécification de B5c, § 10.1) : maintien_garantie_deces de deces vers incapacite et invalidite ; B6 (#430) : double_effet de double_effet vers deces",
              k$liens, data.frame(garantie = c("rente_conjoint", "rente_education", "incapacite", "deces", "deces", "double_effet"),
                                  garantie_liee = c("deces", "deces", "invalidite", "incapacite", "invalidite", "deces"),
                                  lien = c("ouverture_rente", "ouverture_rente", "passage", "maintien_garantie_deces",
                                           "maintien_garantie_deces", "double_effet"), stringsAsFactors = FALSE))
verifier_egal("lectures.csv : 57, 58, 43, 59 et 48 lignes pour P1, P2, P3 (32, plus 4 de dossiers et 7 d'evenements, issue du sinistre iad, #423), tardifs et maintien_garantie_deces (spécification de B5c, § 10.3, #414 ; erratum v1.0.10 : college des garanties souscrites et des affiliations lu par P1 et P2 ; tardifs : 14 de nombre et 45 de cout_moyen, spécification de B3b, § D.2) ; 68 pour chacun des deux postes de rente de chaque garantie (spécification de B4, § B.1, identiques pour les deux postes et les deux garanties, plus contrats.nature_contrat, lecture déclarative de la segmentation nature_contrat, D4 (v), famille.id_sinistre et famille.id_assure_membre, lues par rentes_a_date() pour D07 (a) : § B.22, M1077, et extraction.debut_historique, premier mois non payé d'une rente sans paiement visible : Q1 (a), #282) ; 51 pour chacun des deux postes de invalidite (#377, rang 4a ; spécification de B5b, § 5.1 : assures.date_naissance à la place de famille, evenements.categorie_invalidite et parametres.categorie_invalidite, ni taux du tarif ni colonnes des indicateurs de la vie) ; 59 pour invalidite_en_attente (#391, rang 4b ; spécification de B5e, § 5.3 : les 57 du poste des indemnités, plus garanties_souscrites.date_fin et parametres.categorie_invalidite de la garantie liée) ; 61 pour rentes_a_constituer de invalidite (#392, rang 3b ; spécification de B5f, § 4.13 : les 51 de rentes_en_service, plus garanties_souscrites.college et regle_complement et huit colonnes de affiliations, assiette de .assiette_affiliation()) ; 76 pour chacun des trois postes de double_effet, les mêmes (#430, #431 ; spécification de B6, § 6.1 ; contrats.id_assure et contrats.date_effet, #443) ; 77 pour chacun des deux postes des dossiers à ouvrir, les mêmes et sinistres.date_declaration (#445 ; spécification de B6b, § 8.3) ; 97 pour les tardifs de double_effet (#446 ; spécification de B6b, § 8.3 : 21 de nombre, les 17 des rentes, sinistres.id_assure et trois colonnes de assures ; 76 de cout_moyen, celles des engagements en cours)",
              as.integer(table(factor(paste(k$lectures$code_garantie, k$lectures$poste),
                                      levels = paste(k$postes$code_garantie, k$postes$poste)))),
              c(57L, 58L, 43L, 59L, 48L, 68L, 68L, 89L, 103L, 68L, 68L, 89L, 103L, 57L, 59L, 51L, 51L, 61L, 76L, 76L, 76L, 77L, 77L, 97L))
verifier_egal("(3.17) lectures.csv : (garanties_souscrites, college) et (affiliations, college) lus par P1 et par P2, pas par P3 (et par la composante cout_moyen des tardifs) ; par maintien_garantie_deces (#414) ; par rentes_a_constituer des deux garanties de rente (assiette, version, #316) ; par les deux postes de incapacite (#345, #391) ; par rentes_a_constituer de invalidite (assiette, #392) ; par les cinq postes de double_effet (#430, #431, #445) et par les deux composantes de ses tardifs (#446)",
              lapply(seq_len(nrow(k$postes)), function(i) {
                sort(k$lectures$table[k$lectures$code_garantie == k$postes$code_garantie[i] & k$lectures$poste == k$postes$poste[i] &
                                        k$lectures$colonne == "college"])
              }),
              list(c("affiliations", "garanties_souscrites"), c("affiliations", "garanties_souscrites"), character(0),
                   c("affiliations", "garanties_souscrites"), c("affiliations", "garanties_souscrites"), character(0), character(0),
                   c("affiliations", "garanties_souscrites"), c("affiliations", "garanties_souscrites", "garanties_souscrites"),
                   character(0), character(0), c("affiliations", "garanties_souscrites"),
                   c("affiliations", "garanties_souscrites", "garanties_souscrites"), c("affiliations", "garanties_souscrites"),
                   c("affiliations", "garanties_souscrites"), character(0), character(0), c("affiliations", "garanties_souscrites"),
                   c("affiliations", "garanties_souscrites"), c("affiliations", "garanties_souscrites"), c("affiliations", "garanties_souscrites"),
                   c("affiliations", "garanties_souscrites"), c("affiliations", "garanties_souscrites"),
                   c("affiliations", "garanties_souscrites", "garanties_souscrites")))
verifier("lectures.csv : P2 lit les colonnes de P1 et sinistres.canal_declaration",
         identical(setdiff(paste(k$lectures$table, k$lectures$colonne)[k$lectures$poste == "capitaux_non_reclames"],
                           paste(k$lectures$table, k$lectures$colonne)[k$lectures$poste == "sinistres_declares_non_regles"]),
                   "sinistres canal_declaration") &&
           all(paste(k$lectures$table, k$lectures$colonne)[k$lectures$poste == "sinistres_declares_non_regles"] %in%
                 paste(k$lectures$table, k$lectures$colonne)[k$lectures$poste == "capitaux_non_reclames"]))
verifier("lectures.csv : chaque colonne citée existe au dictionnaire",
         all(paste(k$lectures$table, k$lectures$colonne) %in% paste(d$colonnes$table, d$colonnes$colonne)))
verifier_egal("méthodes de P3 : champs individuel et collectif, première méthode du champ recommandée",
              ns$methodes_poste(k$postes$methodes[3L], "p3", "methodes", ""),
              data.frame(champ = c("individuel", "individuel", "collectif"),
                         methode = c("prospective_prime_pure", "prospective_prime_declaree", "prorata_cotisation"),
                         stringsAsFactors = FALSE))
verifier_egal("témoin de P3 : individuel:retrospective",
              ns$methodes_poste(k$postes$temoins[3L], "p3", "temoins", ""),
              data.frame(champ = "individuel", methode = "retrospective", stringsAsFactors = FALSE))
verifier_egal("deux lectures : catalogue identique", catalogue_garanties(), k)

section("garanties : refus catalogue_invalide (critère 1.1)")

verifier_egal("code de garantie inconnu du dictionnaire",
              motif_de(lire_catalogue(copie_alteree("garanties.csv", "deces,deces,v1", "vie,deces,v1"), d)),
              "catalogue_invalide")
verifier_egal("type de flux hors liste",
              motif_de(lire_catalogue(copie_alteree("flux.csv", "deces,frais,frais,actif,",
                                                    "deces,frais,capital_differe,actif,"), d)),
              "catalogue_invalide")
verifier_egal("méthode d'un champ inconnu (champ hors liste)",
              motif_de(lire_catalogue(copie_alteree("postes.csv", "collectif:prorata_cotisation",
                                                    "groupe:prorata_cotisation"), d)),
              "catalogue_invalide")
verifier_egal("méthode inconnue (non implémentée : jamais au catalogue)",
              motif_de(lire_catalogue(copie_alteree("postes.csv", "capital_dossier;capital_dossier_reglement",
                                                    "capital_dossier;chain_ladder_paiements"), d)),
              "catalogue_invalide")
# C85-1 (#85 ; spécification de B2, § 4.1, erratum v1.0.26 ; M843) : colonne `unite` de postes.csv,
# liste fermée du module ; avant #85, la colonne n'existait pas : une copie du catalogue qui
# l'ajoutait (valeur « lignes », vide ou valide) était refusée pour colonne en trop
# (« colonnes de postes.csv différentes de celles attendues »)
verifier("#85 : types d'unité du catalogue embarqué = liste fermée .UNITES_POSTE (complétude de la liste du contrôle (i) d'exclusivité de .agreger(), lue dans le catalogue)",
         setequal(unique(k$postes$unite), ns$.UNITES_POSTE))
verifier_egal("C85-1 : unite lue après famille : dossiers pour P1 et P2, contrats pour P3",
              list(names(k$postes)[3:4], k$postes$unite),
              list(c("famille", "unite"), c("dossiers", "dossiers", "contrats", "survenances", rep("dossiers", 4L), "survenances",
                                            rep("dossiers", 3L), "survenances", rep("dossiers", 10L), "survenances")))
r_lignes <- refus_de(lire_catalogue(copie_alteree("postes.csv", "deces,sinistres_declares_non_regles,engagement,dossiers,",
                                                  "deces,sinistres_declares_non_regles,engagement,lignes,"), d))
r_vide <- refus_de(lire_catalogue(copie_alteree("postes.csv", "deces,sinistres_declares_non_regles,engagement,dossiers,",
                                                "deces,sinistres_declares_non_regles,engagement,,"), d))
verifier("C85-1 : unite hors liste (lignes) sur P1, puis cellule vide : catalogue_invalide, sur la colonne unite, dans les deux cas",
         !is.null(r_lignes) && !is.null(r_vide) && r_lignes$motif == "catalogue_invalide" && r_vide$motif == "catalogue_invalide" &&
           identical(r_lignes$colonne, "unite") && identical(r_vide$colonne, "unite") &&
           grepl("unit\u00e9 manquante ou hors liste", conditionMessage(r_vide), fixed = TRUE))
verifier_egal("C85-1 : colonne unite retirée de postes.csv : catalogue_invalide (colonnes différentes)",
              motif_de(lire_catalogue(copie_alteree("postes.csv", "code_garantie,poste,famille,unite,",
                                                    "code_garantie,poste,famille,"), d)),
              "catalogue_invalide")
r <- refus_de(lire_catalogue(copie_alteree("lectures.csv", "sinistres,canal_declaration", "sinistres,canal_inconnu"), d))
verifier("lectures.csv qui cite une colonne absente du dictionnaire : refus nommant la colonne",
         !is.null(r) && r$motif == "catalogue_invalide" && identical(r$identifiants, "sinistres.canal_inconnu"))
verifier_egal("en-tête altéré",
              motif_de(lire_catalogue(copie_alteree("etats.csv", "etat,individu", "etat,personne"), d)),
              "catalogue_invalide")
verifier_egal("état payeur absent de etats.csv",
              motif_de(lire_catalogue(copie_alteree("flux.csv", "capital_unique,iad,", "capital_unique,invalide,"), d)),
              "catalogue_invalide")
verifier_egal("paramètre de flux inconnu du dictionnaire pour la garantie",
              motif_de(lire_catalogue(copie_alteree("flux.csv", "majoration_enfant;age_fin_garantie",
                                                    "majoration_enfant;taux_rente"), d)),
              "catalogue_invalide")
verifier_egal("usage réservé serie_tme au catalogue",
              motif_de(lire_catalogue(copie_alteree("usages_tables.csv", "deces,mortalite_tarif,", "deces,serie_tme,"), d)),
              "catalogue_invalide")
verifier_egal("méthode à la fois option et témoin",
              motif_de(lire_catalogue(copie_alteree("postes.csv", ",individuel:retrospective",
                                                    ",individuel:prospective_prime_pure"), d)),
              "catalogue_invalide")
verifier_egal("absorbant ni TRUE ni FALSE",
              motif_de(lire_catalogue(copie_alteree("etats.csv", "actif,assure,FALSE", "actif,assure,faux"), d)),
              "catalogue_invalide")
verifier_egal("lien hors liste",
              motif_de(lire_catalogue(copie_alteree("liens.csv", "garantie,garantie_liee,lien\n",
                                                    "garantie,garantie_liee,lien\ndeces,deces,cousinage\n"), d)),
              "catalogue_invalide")
absent <- tempfile("catalogue-")
dir.create(absent)
file.copy(file.path(source_catalogue, setdiff(fichiers_catalogue, "lectures.csv")), absent)
verifier_egal("fichier absent (lectures.csv)", motif_de(lire_catalogue(absent, d)), "catalogue_invalide")
verifier_egal("dossier introuvable", motif_de(lire_catalogue(file.path(tempdir(), "absent-catalogue"), d)),
              "catalogue_invalide")

section("garanties : postes_a_arreter() (M239 ; spécification de B2, § 6.2, critère 3.8, #66)")

# Bilans construits (seules les colonnes lues par postes_a_arreter() comptent) et bilan de
# v1-modeste-07 aux deux arrêtés.
cat_g <- catalogue_garanties()
postes_b2 <- list(deces = list(capitaux_non_reclames = list(), provision_mathematique_temporaire_deces = list(),
                               sinistres_declares_non_regles = list()))
bilan_de <- function(rt, nd = NULL) {
  n <- length(rt[[1L]])
  rt <- data.frame(table = rt[[1L]], colonne = rt[[2L]], motif = rt[[3L]], portee = rt[[4L]], origine = rep(NA_character_, n),
                   nombre = rep(1L, n), nombre_visibles = rep(1L, n), identifiants = rep("X", n), nombre_dossiers = rep(1L, n),
                   postes_arretes = rep(NA_character_, n), stringsAsFactors = FALSE)
  if (is.null(nd)) nd <- list(character(0), character(0), character(0), character(0))
  nd <- data.frame(table = nd[[1L]], colonne = nd[[2L]], motif = nd[[3L]], origine = nd[[4L]],
                   nombre = rep(1L, length(nd[[1L]])), identifiants = rep("X", length(nd[[1L]])), stringsAsFactors = FALSE)
  list(refus_tables = rt, vue = list(visibilite_non_determinee = nd))
}
arrets <- function(b) ns$postes_a_arreter(cat_g, b, postes_b2, ns$parties_ligne())
verifier_egal("règle (i) : refus de portée table sur cotisations (refus induit compris) : P3 seul arrêté ; sur prestations : P1 et P2",
              list(arrets(bilan_de(list("cotisations", NA_character_, "refus_induit", "table")))$postes$motif_arret,
                   arrets(bilan_de(list("prestations", "id_dossier", "type_incompatible", "table")))$postes$motif_arret),
              list(c(NA, "refus_induit", NA), c("type_incompatible", NA, "type_incompatible")))
verifier_egal("règle (ii) : refus de portée colonne sur (sinistres, date_instruction) : P1 et P2 ; sur (sinistres, cause), colonne que nul ne lit : aucun poste, postes_arretes NA ; motif de la première ligne du bilan",
              list(arrets(bilan_de(list("sinistres", "date_instruction", "type_incompatible", "colonne")))$postes$motif_arret,
                   arrets(bilan_de(list("sinistres", "cause", "hors_domaine", "colonne")))$refus_tables$postes_arretes,
                   arrets(bilan_de(list(c("contrats", "garanties_souscrites"), c("date_terme", "taux_technique_tarif"),
                                        c("manquant_obligatoire", "hors_domaine"), c("colonne", "colonne"))))$postes$motif_arret),
              list(c("type_incompatible", NA, "type_incompatible"), NA_character_, c(NA, "manquant_obligatoire", NA)))
nd_iii <- bilan_de(list("sinistres", "date_declaration", "D02c", "colonne"),
                   list(c("sinistres", "sinistres", "dossiers"), c(NA, "date_instruction", NA),
                        c("D02c", "D02c", "parente_non_determinee"), c("sinistres.date_declaration", "sinistres.date_instruction", NA)))
a_iii <- arrets(nd_iii)
verifier_egal("règle (iii) : ligne entière de sinistres non déterminée (D02c) : postes qui lisent sinistres ou une descendante (P1, P2, P3) ; partie de ligne : lecteurs de la colonne ; parente_non_determinee n'arrête rien ; postes_arretes sur la ligne de même table, colonne de l'origine et motif",
              list(a_iii$postes$motif_arret, a_iii$refus_tables$postes_arretes,
                   arrets(bilan_de(list(character(0), character(0), character(0), character(0)),
                                   list("dossiers", NA_character_, "parente_non_determinee", NA_character_)))$postes$motif_arret,
                   arrets(bilan_de(list(character(0), character(0), character(0), character(0)),
                                   list("evenements", NA_character_, "D02b", NA_character_)))$postes$motif_arret),
              list(rep("D02c", 3L),
                   "deces/capitaux_non_reclames;deces/provision_mathematique_temporaire_deces;deces/sinistres_declares_non_regles",
                   rep(NA_character_, 3L), rep(NA_character_, 3L)))
verifier_egal("règle (iii) : partie de ligne seule (sinistres.date_instruction, refus de valeur) : P1 et P2, non P3",
              arrets(bilan_de(list("sinistres", "date_instruction", "D02c", "colonne"),
                              list("sinistres", "date_instruction", "D02c", "sinistres.date_instruction")))$postes$motif_arret,
              c("D02c", NA, "D02c"))
j2 <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", "v1-modeste-07"))
# #72 (spécification `donnees` v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6, § 11.5) : le
# refus D09 sur prestations.montant est de portée ligne ; postes_a_arreter() n'arrête aucun poste
# sur une telle ligne et en rend les candidats (P1 et P2 lisent la colonne, condition (1)),
# arrêtés par leur famille si une de leurs unités lit la ligne (avant #72 : P1 et P2 arrêtés D09,
# postes_arretes de la ligne)
verifier_egal("(3.8) v1-modeste-07 aux deux arrêtés : refus D09 sur prestations.montant (portée ligne, #72) : aucun poste arrêté par postes_a_arreter(), postes_arretes NA ; candidats P1 et P2",
              lapply(as.Date(c("2024-12-31", "2025-12-31")), function(a) {
                x <- arrets(controler_base(j2$base, a, j2$declarations$declarations, j2$declarations$conventions))
                list(x$postes$motif_arret, x$refus_tables$portee, x$refus_tables$postes_arretes, lapply(x$candidats, sort, method = "radix"))
              }),
              rep(list(list(rep(NA_character_, 3L), "ligne", NA_character_,
                            list(c("deces/capitaux_non_reclames", "deces/sinistres_declares_non_regles")))), 2L))
verifier_egal("postes_a_arreter() : bilan sans refus : aucun poste arrêté ; colonnes du bilan inchangées hors postes_arretes",
              { b <- bilan_de(list(character(0), character(0), character(0), character(0)))
                x <- arrets(b); list(x$postes$motif_arret, names(x$refus_tables), nrow(x$refus_tables)) },
              list(rep(NA_character_, 3L), names(bilan_de(list("a", "b", "c", "colonne"))$refus_tables), 0L))
verifier_egal("règle (iii), ligne entière non déterminée sur une table que nul ne lit (adherents) : postes qui lisent une descendante (contrats : P1, P2, P3) ; sous-cas D10a et D10h (traités R) sur dossiers : P1, P2 et P3 (lecteur de dossiers depuis #423)",
              list(arrets(bilan_de(list(character(0), character(0), character(0), character(0)),
                                   list("adherents", NA_character_, "manquant_obligatoire", NA_character_)))$postes$motif_arret,
                   arrets(bilan_de(list(character(0), character(0), character(0), character(0)),
                                   list("dossiers", NA_character_, "D10a", NA_character_)))$postes$motif_arret,
                   arrets(bilan_de(list(character(0), character(0), character(0), character(0)),
                                   list("dossiers", NA_character_, "D10h", NA_character_)))$postes$motif_arret),
              list(rep("manquant_obligatoire", 3L), rep("D10a", 3L), rep("D10h", 3L)))
verifier_egal("partie de ligne (erratum v1.0.5) : une colonne de la partie vaut pour toute la partie ; (ii) refus de portée colonne sur affiliations.date_saisie_fin (que nul ne lit) : lecteurs de date_fin (P1, P2) ; (iii) partie non déterminée (affiliations.motif_fin) : idem ; contrats.date_saisie_fin : P3 ; colonne hors partie (affiliations.salaire_reference) : ses seuls lecteurs",
              list(arrets(bilan_de(list("affiliations", "date_saisie_fin", "D02c", "colonne")))$postes$motif_arret,
                   arrets(bilan_de(list(character(0), character(0), character(0), character(0)),
                                   list("affiliations", "motif_fin", "D02c", "affiliations.motif_fin")))$postes$motif_arret,
                   arrets(bilan_de(list("contrats", "date_saisie_fin", "D02c", "colonne")))$postes$motif_arret,
                   arrets(bilan_de(list("affiliations", "salaire_reference", "D09", "colonne")))$postes$motif_arret),
              list(c("D02c", NA, "D02c"), c("D02c", NA, "D02c"), c(NA, "D02c", NA), c("D09", NA, "D09")))

section("garanties : poste combiné des tardifs, composantes et lectures (ADR 0013, points 16, 17, 21 et 25 ; spécification de B3b, § D.2 ; #259)")

# Valeurs en dur : ligne de postes.csv de la révision 5, § 8.5 (spécification de B3b, § D.2,
# point 1) ; 14 lignes de nombre (LECTURES_TRIANGLE), 45 de cout_moyen (§ C.13), réunion de 46
# colonnes dont extraction.debut_historique seule propre à nombre (mesuré, d2.R).
tard <- k$postes[k$postes$code_garantie == "deces" & k$postes$poste == "tardifs", ]
verifier_egal("tardifs : famille combinaison, unité survenances, composantes nombre:triangle;cout_moyen:engagement, règle produit, psap_vie, méthodes du recensement",
              unname(as.list(tard[c("famille", "unite", "composantes", "regle_combinaison", "provision_comptes_sociaux",
                                    "meilleure_estimation", "methodes", "temoins")])),
              list("combinaison", "survenances", "nombre:triangle;cout_moyen:engagement", "produit", "psap_vie", TRUE,
                   "nombre:chain_ladder_nombres;cout_moyen:cout_moyen_capital;cout_moyen:cout_moyen_capital_reglement", ""))
verifier_egal("methodes_poste() d'un poste combiné : préfixe = composante, première méthode de chaque composante recommandée",
              list(ns$methodes_poste(tard$methodes, "tardifs", "methodes", tard$composantes),
                   vapply(c("chain_ladder_nombres", "cout_moyen_capital", "cout_moyen_capital_reglement"), function(m) {
                     ns$statut_methode_catalogue(k, "deces", "tardifs", if (m == "chain_ladder_nombres") "nombre" else "cout_moyen", m)
                   }, "", USE.NAMES = FALSE)),
              list(data.frame(champ = c("nombre", "cout_moyen", "cout_moyen"),
                              methode = c("chain_ladder_nombres", "cout_moyen_capital", "cout_moyen_capital_reglement"),
                              stringsAsFactors = FALSE),
                   c("recommandee", "recommandee", "alternative")))
verifier_egal("lectures.csv : colonne composante après poste ; vide pour les postes non combinés (206 lignes de deces, dont 48 de maintien_garantie_deces, #414, et 43 de la temporaire décès, #423, 136 de chaque garantie de rente, plus 89 de rentes_a_constituer de chacune, #316 ; 57 de indemnites_journalieres_en_cours, contrats.nature_contrat compris, D4 (v), #345 ; 59 de invalidite_en_attente, #391 ; 102 de invalidite, #377, plus 61 de rentes_a_constituer, #392 ; 382 de double_effet, #430, #431, #443, #445)",
              list(names(k$lectures), sum(k$lectures$composante == "" & k$lectures$poste != "tardifs"),
                   any(k$lectures$composante != "" & k$lectures$poste != "tardifs")),
              list(c("code_garantie", "poste", "composante", "table", "colonne"), 1317L, FALSE))
lec_t <- k$lectures[k$lectures$code_garantie == "deces" & k$lectures$poste == "tardifs", ]
verifier("lectures de la composante nombre = LECTURES_TRIANGLE (égalité ensembliste, ADR 0013, point 21)",
         setequal(paste(lec_t$table, lec_t$colonne)[lec_t$composante == "nombre"],
                  paste(ns$LECTURES_TRIANGLE$table, ns$LECTURES_TRIANGLE$colonne)) &&
           sum(lec_t$composante == "nombre") == nrow(ns$LECTURES_TRIANGLE))
lec_p1 <- k$lectures[k$lectures$poste == "sinistres_declares_non_regles" & !(k$lectures$table %in% c("beneficiaires", "prestations")) &
                       !(k$lectures$table == "contrats" & k$lectures$colonne == "nature_contrat"), ]
verifier_egal("lectures de la composante cout_moyen : 45 lignes, celles de P1 moins beneficiaires, prestations et contrats.nature_contrat (§ C.13)",
              list(sum(lec_t$composante == "cout_moyen"), paste(lec_t$table, lec_t$colonne)[lec_t$composante == "cout_moyen"]),
              list(45L, paste(lec_p1$table, lec_p1$colonne)))
lues_t <- unlist(lapply(unique(lec_t$table), function(t) paste(t, ns$colonnes_lues(k, "deces", "tardifs", t, list()))))
verifier_egal("colonnes_lues() de tardifs : réunion des deux composantes, 46 colonnes ; extraction.debut_historique seule lue par nombre sans l'être par cout_moyen",
              list(length(lues_t), setdiff(paste(lec_t$table, lec_t$colonne)[lec_t$composante == "nombre"],
                                           paste(lec_t$table, lec_t$colonne)[lec_t$composante == "cout_moyen"])),
              list(46L, "extraction debut_historique"))
verifier_egal("METHODES_TRIANGLE (rang 4b ; #328) : ses codes = méthodes du catalogue des composantes de la famille triangle (ADR 0013, point 25)",
              sort(ns$METHODES_TRIANGLE$code, method = "radix"),
              sort(unique(unlist(lapply(seq_len(nrow(k$postes)), function(i) {
                comp <- ns$composantes_catalogue(k$postes$composantes[i], k$postes$poste[i])
                m <- ns$methodes_poste(k$postes$methodes[i], k$postes$poste[i], "methodes", k$postes$composantes[i])
                m$methode[m$champ %in% comp$nom[comp$famille == "triangle"]]
              }))), method = "radix"))
verifier_egal("seconde dérivation (ADR 0013, point 21) : colonnes_lues_famille() ; tardifs lit evenements par engagement seule, extraction.debut_historique par triangle seule ; P1 : engagement = colonnes_lues(), triangle vide",
              list(ns$colonnes_lues_famille(k, "deces", "tardifs", "engagement", "evenements", list()),
                   ns$colonnes_lues_famille(k, "deces", "tardifs", "triangle", "evenements", list()),
                   ns$colonnes_lues_famille(k, "deces", "tardifs", "triangle", "extraction", list()),
                   ns$colonnes_lues_famille(k, "deces", "tardifs", "engagement", "extraction", list()),
                   identical(ns$colonnes_lues_famille(k, "deces", "sinistres_declares_non_regles", "engagement", "sinistres", list()),
                             ns$colonnes_lues(k, "deces", "sinistres_declares_non_regles", "sinistres", list())),
                   ns$colonnes_lues_famille(k, "deces", "sinistres_declares_non_regles", "triangle", "sinistres", list())),
              list(c("id_evenement", "id_sinistre", "id_dossier", "type_evenement", "date_effet", "date_saisie", "montant", "motif"),
                   character(0), "debut_historique", "type_organisme", TRUE, character(0)))
# arrêt sous un motif traité X (D03i) par famille lectrice (§ D.7, (i)) : evenements.montant n'est
# lu que par cout_moyen (engagement) ; sinistres.date_survenance par les deux composantes
postes_t <- list(deces = list(tardifs = list()))
bilan_x <- function(table, colonne, familles_exclues) {
  b <- bilan_de(list(character(0), character(0), character(0), character(0)))
  b$controles <- data.frame(code = "D03i", table = table, colonne = colonne, stringsAsFactors = FALSE)
  b$exclusions <- data.frame(motif = rep("D03i", length(familles_exclues)), famille = familles_exclues,
                             action = rep("exclure", length(familles_exclues)), stringsAsFactors = FALSE)
  b
}
arret_x <- function(...) ns$postes_a_arreter(cat_g, bilan_x(...), postes_t, ns$parties_ligne())$postes$motif_arret
verifier_egal("D03i, poste combiné : evenements.montant (cout_moyen seule) : arrêté sans exclusion ou sous exclusion pour triangle, non arrêté sous exclusion pour engagement ; sinistres.date_survenance (deux composantes) : arrêté sous exclusion pour une seule famille, non arrêté sous exclusion pour les deux",
              list(arret_x("evenements", "montant", character(0)), arret_x("evenements", "montant", "triangle"),
                   arret_x("evenements", "montant", "engagement"), arret_x("sinistres", "date_survenance", "engagement"),
                   arret_x("sinistres", "date_survenance", "triangle"),
                   arret_x("sinistres", "date_survenance", c("engagement", "triangle"))),
              list("D03i", "D03i", NA_character_, "D03i", "D03i", NA_character_))

# refus catalogue_invalide du poste combiné (ADR 0013, point 17 ; § D.2, point 4)
refus_cat <- function(fichier, de, vers) {
  r <- refus_de(lire_catalogue(copie_alteree(fichier, de, vers), d))
  if (is.null(r)) "aucun refus" else paste(r$motif, conditionMessage(r))
}
lc <- "deces,tardifs,combinaison,survenances,nombre:triangle;cout_moyen:engagement,produit,"
verifier("catalogue_invalide : préfixe hors de l'espace de la famille du poste (champ individuel sur un poste combiné : poste combiné à champs)",
         grepl("^catalogue_invalide .*pr[^ ]*fixe hors des composantes du poste [(]individuel[)]",
               refus_cat("postes.csv", "nombre:chain_ladder_nombres;", "individuel:chain_ladder_nombres;")))
verifier("catalogue_invalide : entrée sans préfixe sur un poste combiné",
         grepl("^catalogue_invalide .*pr[^ ]*fixe hors des composantes", refus_cat("postes.csv", "nombre:chain_ladder_nombres;", "chain_ladder_nombres;")))
verifier("catalogue_invalide : composante nommée comme un champ (individuel:triangle)",
         grepl("^catalogue_invalide .*composantes du poste tardifs", refus_cat("postes.csv", lc, sub("nombre:triangle", "individuel:triangle", lc, fixed = TRUE))))
verifier("catalogue_invalide : famille de composante hors liste (cout_moyen:projection)",
         grepl("^catalogue_invalide .*composantes du poste tardifs", refus_cat("postes.csv", lc, sub("cout_moyen:engagement", "cout_moyen:projection", lc, fixed = TRUE))))
verifier("catalogue_invalide : règle de combinaison hors liste (somme)",
         grepl("^catalogue_invalide .*regle_combinaison hors liste", refus_cat("postes.csv", lc, sub(",produit,", ",somme,", lc, fixed = TRUE))))
verifier("catalogue_invalide : poste non combiné qui porte des composantes",
         grepl("^catalogue_invalide .*n'est pas de la famille combinaison laisse composantes et regle_combinaison vides",
               refus_cat("postes.csv", "deces,sinistres_declares_non_regles,engagement,dossiers,,,", "deces,sinistres_declares_non_regles,engagement,dossiers,nombre:triangle,,")))
verifier("catalogue_invalide : composante sans méthode",
         grepl("^catalogue_invalide .*composante sans m[^ ]* [(]cout_moyen[)]",
               refus_cat("postes.csv", ";cout_moyen:cout_moyen_capital;cout_moyen:cout_moyen_capital_reglement,", ",")))
verifier("catalogue_invalide : ligne de lectures.csv de composante inconnue du poste (catastrophe), puis composante sur un poste non combiné",
         grepl("^catalogue_invalide .*composante inconnue du poste", refus_cat("lectures.csv", "deces,tardifs,nombre,extraction,", "deces,tardifs,catastrophe,extraction,")) &&
           grepl("^catalogue_invalide .*composante inconnue du poste", refus_cat("lectures.csv", "deces,sinistres_declares_non_regles,,extraction,", "deces,sinistres_declares_non_regles,nombre,extraction,")))

# ordre et nombre des composantes de la règle produit, refusés à la lecture (#276 ; spécification de
# B4c, § 1) : catalogues du test de #265 (composantes inversées, une seule composante, trois
# composantes) et familles autres ; méthodes ajustées pour que seule la règle produit soit enfreinte
# (sinon le refus du préfixe hors des composantes, plus tôt, masquerait la règle)
lt <- "deces,tardifs,combinaison,survenances,nombre:triangle;cout_moyen:engagement,produit,psap_vie,TRUE,nombre:chain_ladder_nombres;cout_moyen:cout_moyen_capital;cout_moyen:cout_moyen_capital_reglement,"
m_nombre <- "nombre:chain_ladder_nombres"
m_cout <- "cout_moyen:cout_moyen_capital;cout_moyen:cout_moyen_capital_reglement"
ligne_tardifs <- function(composantes, methodes) {
  paste0("deces,tardifs,combinaison,survenances,", composantes, ",produit,psap_vie,TRUE,", methodes, ",")
}
cas_produit <- list(
  inversees = ligne_tardifs("cout_moyen:engagement;nombre:triangle", paste(m_cout, m_nombre, sep = ";")),
  une_triangle = ligne_tardifs("nombre:triangle", m_nombre),
  une_engagement = ligne_tardifs("cout_moyen:engagement", m_cout),
  deux_triangle = ligne_tardifs("nombre:triangle;cout_moyen:triangle", paste(m_nombre, m_cout, sep = ";")),
  deux_engagement = ligne_tardifs("nombre:engagement;cout_moyen:engagement", paste(m_nombre, m_cout, sep = ";")),
  trois = ligne_tardifs("nombre:triangle;cout_moyen:engagement;frais:engagement",
                        paste(m_nombre, m_cout, "frais:cout_moyen_capital", sep = ";")))
refus_produit <- lapply(cas_produit, function(v) refus_de(lire_catalogue(copie_alteree("postes.csv", lt, v), d)))
verifier_egal("règle produit (#276) : composantes inversées, une seule (triangle, engagement), deux triangle, deux engagement, trois : refus catalogue_invalide, colonne composantes, attendu triangle;engagement, familles lues",
              lapply(refus_produit, function(r) if (is.null(r)) "aucun refus" else list(r$motif, r$colonne, r$attendu, r$recu)),
              list(inversees = list("catalogue_invalide", "composantes", "triangle;engagement", "engagement;triangle"),
                   une_triangle = list("catalogue_invalide", "composantes", "triangle;engagement", "triangle"),
                   une_engagement = list("catalogue_invalide", "composantes", "triangle;engagement", "engagement"),
                   deux_triangle = list("catalogue_invalide", "composantes", "triangle;engagement", "triangle;triangle"),
                   deux_engagement = list("catalogue_invalide", "composantes", "triangle;engagement", "engagement;engagement"),
                   trois = list("catalogue_invalide", "composantes", "triangle;engagement", "triangle;engagement;engagement")))
# « r.{1,8}gle » tolère le rendu du è selon la locale (comme les tests voisins)
verifier("règle produit (#276) : message qui nomme le poste, la garantie, la forme attendue et la colonne lue (composantes inversées), message exact",
         grepl(paste0("^catalogue des garanties : postes[.]csv, composantes du poste tardifs de la garantie deces : r.{1,8}gle produit : ",
                      "exactement 2 composantes, de familles triangle puis engagement dans cet ordre [(]<nom>:triangle;<nom>:engagement[)] ; ",
                      "lu : cout_moyen:engagement;nombre:triangle$"), conditionMessage(refus_produit$inversees)))
verifier("règle produit (#276) : noms libres, forme conforme (n:triangle;c:engagement, méthodes renommées) : pas de refus de la règle produit (refus suivant : lectures.csv, composantes nombre et cout_moyen devenues inconnues du poste)",
         grepl("^catalogue_invalide .*lectures[.]csv : composante inconnue du poste",
               refus_cat("postes.csv", lt, ligne_tardifs("n:triangle;c:engagement",
                         "n:chain_ladder_nombres;c:cout_moyen_capital;c:cout_moyen_capital_reglement"))))

# unicité du poste combiné par garantie (#266 ; spécification de B4c, § 2 ; M1155, M1168 ; ADR 0013,
# point 27) : un second poste combiné de deces (tardifs_bis, même forme que tardifs) est refusé à
# la lecture, colonne composantes, message qui nomme la garantie et les deux postes ; un poste
# combiné par garantie est admis par cette règle (catalogue embarqué depuis #328 : tardifs de
# deces, de rente_conjoint et de rente_education)
ligne_bis <- function(garantie) {
  paste0(garantie, ",tardifs_bis,combinaison,survenances,nombre:triangle;cout_moyen:engagement,produit,psap_vie,TRUE,",
         m_nombre, ";", m_cout, ",")
}
r_bis <- refus_de(lire_catalogue(copie_alteree("postes.csv", lt, paste0(lt, "\n", ligne_bis("deces"))), d))
verifier_egal("unicité (#266) : deux postes combinés de deces (tardifs, tardifs_bis) : refus catalogue_invalide, colonne composantes, attendu 1, reçu deces:2",
              if (is.null(r_bis)) "aucun refus" else list(r_bis$motif, r_bis$colonne, r_bis$attendu, r_bis$recu),
              list("catalogue_invalide", "composantes", "1", "deces:2"))
verifier("unicité (#266) : message qui nomme la garantie, ses postes, la règle et la clé (message exact)",
         !is.null(r_bis) &&
           grepl(paste0("^catalogue des garanties : postes[.]csv, composantes de postes combin.{1,8}s d'une m.{1,8}me garantie : ",
                        "garantie deces [(]tardifs, tardifs_bis[)] ; au plus un poste combin.{1,8} par garantie : la cl.{1,8} des triangles ",
                        "restitu.{1,8}s est <garantie>/<segmentation>/<segment>/<grandeur> et la v1 n'a qu'une grandeur ",
                        "[(]ADR 0013, point 27 ; M1155 ; M1168[)]$"), conditionMessage(r_bis)))
# deux garanties en doublon (deces : tardifs, tardifs_bis ; rente_conjoint : tardifs_rc, inséré après
# le tardifs de deces, puis tardifs, poste embarqué depuis #328) : un seul refus qui les nomme
# toutes, chacune avec ses postes dans l'ordre de postes.csv
ligne_rc <- function(poste) sub("^rente_conjoint,tardifs_bis,", paste0("rente_conjoint,", poste, ","), ligne_bis("rente_conjoint"))
r_deux <- refus_de(lire_catalogue(copie_alteree("postes.csv", lt, paste(lt, ligne_bis("deces"), ligne_rc("tardifs_rc"),
                                                                        sep = "\n")), d))
verifier_egal("unicité (#266) : deux garanties en doublon (deces, rente_conjoint) : un seul refus catalogue_invalide, colonne composantes, attendu 1, reçu deces:2;rente_conjoint:2",
              if (is.null(r_deux)) "aucun refus" else list(r_deux$motif, r_deux$colonne, r_deux$attendu, r_deux$recu),
              list("catalogue_invalide", "composantes", "1", "deces:2;rente_conjoint:2"))
verifier("unicité (#266) : deux garanties en doublon : le message nomme les deux garanties et leurs postes (message exact)",
         !is.null(r_deux) &&
           grepl(paste0("^catalogue des garanties : postes[.]csv, composantes de postes combin.{1,8}s d'une m.{1,8}me garantie : ",
                        "garantie deces [(]tardifs, tardifs_bis[)] ; garantie rente_conjoint [(]tardifs_rc, tardifs[)] ; ",
                        "au plus un poste combin.{1,8} par garantie : la cl.{1,8} des triangles restitu.{1,8}s est ",
                        "<garantie>/<segmentation>/<segment>/<grandeur> et la v1 n'a qu'une grandeur [(]ADR 0013, point 27 ; M1155 ; M1168[)]$"),
                 conditionMessage(r_deux)))
verifier_egal("unicité (#266) : catalogue embarqué (#328) lu sans refus, un poste combiné (tardifs) par garantie",
              as.list(table(k$postes$code_garantie[k$postes$famille == "combinaison"])),
              list(deces = 1L, double_effet = 1L, rente_conjoint = 1L, rente_education = 1L))
verifier("verrou de la règle d'unicité (#266) : une seule grandeur de triangle, celle de .GRANDEURS_TRIANGLE ; si ce test échoue, la règle d'unicité par garantie de .valider_postes_combines() ne vaut plus celle de M1155 (par garantie et grandeur) : décision d'architecture requise, ADR 0013, point 17",
         length(unique(ns$METHODES_TRIANGLE$grandeur)) == 1L &&
           identical(unique(ns$METHODES_TRIANGLE$grandeur), ns$.GRANDEURS_TRIANGLE))

section("garanties : poste tardifs des rentes (#328, rang 5 de B4c ; spécification de B4c, § 5.1)")

# Valeurs en dur : lignes de postes.csv du § 5.1 ; lectures par composante (§ 5.1 et ADR 0013,
# point 21) : nombre = LECTURES_TRIANGLE (14) plus les trois colonnes de la restriction
# (.LECTURES_RESTRICTION_TRIANGLE de `triangle`) ; cout_moyen = lectures de rentes_a_constituer de
# la même garantie (89) moins les trois colonnes d'assures lues par le seul champ famille_inconnue
# (situation_familiale, nombre_enfants_charge, date_situation_familiale : population de D03d,
# .lecteurs_famille() de `calculer_provisions`), soit 86 lignes.
for (g in c("rente_conjoint", "rente_education")) {
  tg <- k$postes[k$postes$code_garantie == g & k$postes$poste == "tardifs", ]
  lg <- k$lectures[k$lectures$code_garantie == g & k$lectures$poste == "tardifs", ]
  lcons <- k$lectures[k$lectures$code_garantie == g & k$lectures$poste == "rentes_a_constituer", ]
  famille_inconnue <- paste("assures", c("situation_familiale", "nombre_enfants_charge", "date_situation_familiale"))
  verifier_egal(paste0(g, " : poste tardifs, famille combinaison, unité survenances, composantes nombre:triangle;cout_moyen:engagement, règle produit, psap_vie, méthodes recommandées (§ 5.1), aucun témoin"),
                list(unname(as.list(tg[c("famille", "unite", "composantes", "regle_combinaison", "provision_comptes_sociaux",
                                         "meilleure_estimation", "methodes", "temoins")])),
                     ns$methodes_poste(tg$methodes, "tardifs", "methodes", tg$composantes),
                     c(ns$statut_methode_catalogue(k, g, "tardifs", "nombre", "deces_tardifs_taux_ouverture"),
                       ns$statut_methode_catalogue(k, g, "tardifs", "cout_moyen", "vap_moyenne_ouverture"))),
                list(list("combinaison", "survenances", "nombre:triangle;cout_moyen:engagement", "produit", "psap_vie", TRUE,
                          "nombre:deces_tardifs_taux_ouverture;cout_moyen:vap_moyenne_ouverture", ""),
                     data.frame(champ = c("nombre", "cout_moyen"), methode = c("deces_tardifs_taux_ouverture", "vap_moyenne_ouverture"),
                                stringsAsFactors = FALSE),
                     c("recommandee", "recommandee")))
  verifier(paste0(g, " : lectures de la composante nombre = LECTURES_TRIANGLE réunie aux colonnes de la restriction (égalité ensembliste, 17 lignes sans doublon)"),
           setequal(paste(lg$table, lg$colonne)[lg$composante == "nombre"],
                    c(paste(ns$LECTURES_TRIANGLE$table, ns$LECTURES_TRIANGLE$colonne),
                      paste(ns$.LECTURES_RESTRICTION_TRIANGLE$table, ns$.LECTURES_RESTRICTION_TRIANGLE$colonne))) &&
             sum(lg$composante == "nombre") == 17L && !anyDuplicated(paste(lg$table, lg$colonne)[lg$composante == "nombre"]))
  verifier_egal(paste0(g, " : lectures de la composante cout_moyen = celles de rentes_a_constituer (P6) moins les trois colonnes d'assures du champ famille_inconnue (86 lignes, ordre de P6)"),
                list(sum(lg$composante == "cout_moyen"), paste(lg$table, lg$colonne)[lg$composante == "cout_moyen"]),
                list(86L, setdiff(paste(lcons$table, lcons$colonne), famille_inconnue)))
  verifier_egal(paste0(g, " : seconde dérivation (ADR 0013, point 21) : evenements lus par cout_moyen (engagement) seule ; garanties_souscrites.date_effet par les deux composantes ; assures.situation_familiale par aucune"),
                list(length(ns$colonnes_lues_famille(k, g, "tardifs", "triangle", "evenements", list())) == 0L,
                     length(ns$colonnes_lues_famille(k, g, "tardifs", "engagement", "evenements", list())) > 0L,
                     "date_effet" %in% ns$colonnes_lues_famille(k, g, "tardifs", "triangle", "garanties_souscrites", list()),
                     "date_effet" %in% ns$colonnes_lues_famille(k, g, "tardifs", "engagement", "garanties_souscrites", list()),
                     "situation_familiale" %in% ns$colonnes_lues(k, g, "tardifs", "assures", list())),
                list(TRUE, TRUE, TRUE, TRUE, FALSE))
}

# poste tardifs du double effet (#446 ; spécification de B6b, § 8.3) : la composante nombre lit en plus l'âge et le sexe de
# l'assuré décédé (.LECTURES_ASSURE_TRIANGLE de `triangle`)
lde <- k$lectures[k$lectures$code_garantie == "double_effet" & k$lectures$poste == "tardifs" & k$lectures$composante == "nombre", ]
verifier("double_effet : lectures de la composante nombre du poste tardifs = LECTURES_TRIANGLE réunie aux colonnes de la restriction et de l'assuré (égalité ensembliste, 21 lignes sans doublon)",
         setequal(paste(lde$table, lde$colonne),
                  unlist(lapply(list(ns$LECTURES_TRIANGLE, ns$.LECTURES_RESTRICTION_TRIANGLE, ns$.LECTURES_ASSURE_TRIANGLE),
                                function(x) paste(x$table, x$colonne)))) &&
           nrow(lde) == 21L && !anyDuplicated(paste(lde$table, lde$colonne)))

section("garanties : catalogue de la rente de conjoint en service (#281, rang 4b ; ADR 0014, points 12 à 14, 19, 22 ; spécification de B4, § B.1)")
verifier_egal("§ B.1 : lignes de rente_conjoint (flux, transitions, usages, postes)",
              list(k$flux[k$flux$code_garantie == "rente_conjoint", c("flux", "type_flux", "etat_payeur", "parametres")],
                   k$transitions[k$transitions$depuis == "conjoint_survivant", c("vers", "usage", "pas", "axes")],
                   k$usages_tables[k$usages_tables$code_garantie == "rente_conjoint", c("usage", "nature", "absence_admise")],
                   k$postes[k$postes$code_garantie == "rente_conjoint" & k$postes$poste != "tardifs",
                            c("famille", "unite", "provision_comptes_sociaux", "methodes", "temoins")]),
              list(data.frame(flux = c("arrerage", "frais"), type_flux = c("rente_periodique", "frais"),
                              etat_payeur = "conjoint_survivant", parametres = c("taux_rente;age_terme", ""), stringsAsFactors = FALSE,
                              row.names = 5:6),
                   data.frame(vers = c("conjoint_decede", "conjoint_remarie"), usage = c("mortalite_conjoint_cs", "remariage"), pas = "an",
                              axes = c("generation", "age_anciennete"), stringsAsFactors = FALSE, row.names = 2:3),
                   data.frame(usage = c("mortalite_conjoint_cs", "remariage"), nature = c("mortalite", "incidence"),
                              absence_admise = c(FALSE, TRUE), stringsAsFactors = FALSE, row.names = 2:3),
                   data.frame(famille = "engagement", unite = "dossiers",
                              provision_comptes_sociaux = c("provision_mathematique_vie", "psap_vie", "psap_vie"),
                              methodes = c("vap_rente", "termes_echus_non_payes",
                                           "famille_connue:vap_rente_reconstituee;famille_inconnue:ouverture_ponderee"),
                              temoins = "", stringsAsFactors = FALSE, row.names = 6:8)))
verifier_egal("lois_garantie() (ADR 0014, point 13) : rente_conjoint, état conjoint_survivant, mortalite_conjoint_cs puis remariage, absence admise pour remariage seul, une cause par loi ; etats_payeurs()",
              list(ns$lois_garantie(k, "rente_conjoint"), ns$etats_payeurs(k, "rente_conjoint", "rente_periodique"),
                   ns$lois_garantie(k, "deces")$usage),
              list(data.frame(etat = "conjoint_survivant", usage = c("mortalite_conjoint_cs", "remariage"), pas = "an",
                              nature = c("mortalite", "incidence"), absence_admise = c(FALSE, TRUE), causes_multiples = FALSE,
                              stringsAsFactors = FALSE),
                   "conjoint_survivant", "mortalite_tarif"))
k_deux <- lire_catalogue(copie_alteree("flux.csv", "rente_conjoint,frais,frais,conjoint_survivant,",
                                       "rente_conjoint,frais,frais,conjoint_survivant;conjoint_remarie,"), d)
verifier_egal("ADR 0014, point 12 : état payeur à plusieurs états joints par « ; », chacun validé : admis ; un état inconnu, un élément vide ou un état en double : catalogue_invalide ; absence_admise non logique : catalogue_invalide",
              list(ns$etats_payeurs(k_deux, "rente_conjoint"),
                   motif_de(lire_catalogue(copie_alteree("flux.csv", "rente_conjoint,frais,frais,conjoint_survivant,",
                                                         "rente_conjoint,frais,frais,conjoint_survivant;conjoint_inconnu,"), d)),
                   motif_de(lire_catalogue(copie_alteree("flux.csv", "rente_conjoint,frais,frais,conjoint_survivant,",
                                                         "rente_conjoint,frais,frais,conjoint_survivant;,"), d)),
                   motif_de(lire_catalogue(copie_alteree("flux.csv", "rente_conjoint,frais,frais,conjoint_survivant,",
                                                         "rente_conjoint,frais,frais,conjoint_survivant;conjoint_survivant,"), d)),
                   motif_de(lire_catalogue(copie_alteree("usages_tables.csv", "incidence,age,TRUE", "incidence,age,oui"), d))),
              list(c("conjoint_survivant", "conjoint_remarie"), "catalogue_invalide", "catalogue_invalide", "catalogue_invalide",
                   "catalogue_invalide"))
k_mult <- lire_catalogue(copie_alteree("transitions.csv", "conjoint_survivant,conjoint_remarie,remariage,",
                                       "conjoint_survivant,conjoint_remarie,mortalite_conjoint_cs,"), d)
verifier_egal("ADR 0014, point 19, précision 2 : un usage porté par deux transitions depuis le même état est une loi à plusieurs causes (structure du catalogue)",
              ns$lois_garantie(k_mult, "rente_conjoint")$causes_multiples, c(TRUE, TRUE))
verifier_egal("B5b (#377, rang 4a ; spécification de B5b, § 5.1) : invalidite (famille arret_travail de FAMILLES_ANC_143_12) : flux arrerage (rente_periodique, état payeur invalidite, individu assure, taux_rente et age_fin_service) et frais ; transitions invalidite -> clos et invalidite -> deces sous un usage maintien_invalidite au pas an, axes age_anciennete ; lois_garantie() : une loi à plusieurs causes, nature maintien, absence non admise ; retraite hors des transitions",
              list(k$flux[k$flux$code_garantie == "invalidite", c("flux", "type_flux", "etat_payeur", "parametres")],
                   k$transitions[k$transitions$depuis == "invalidite", c("vers", "usage", "pas", "axes")],
                   ns$lois_garantie(k, "invalidite"), k$etats$individu[k$etats$etat == "invalidite"],
                   k$garanties$famille_garanties[k$garanties$code_garantie == "invalidite"] %in% ns$FAMILLES_ANC_143_12),
              list(data.frame(flux = c("arrerage", "frais"), type_flux = c("rente_periodique", "frais"), etat_payeur = "invalidite",
                              parametres = c("taux_rente;age_fin_service", ""), row.names = c(11L, 12L), stringsAsFactors = FALSE),
                   data.frame(vers = c("clos", "deces"), usage = "maintien_invalidite", pas = "an", axes = "age_anciennete",
                              row.names = c(8L, 9L), stringsAsFactors = FALSE),
                   data.frame(etat = c("invalidite", "invalidite"), usage = "maintien_invalidite", pas = "an", nature = "maintien",
                              absence_admise = FALSE, causes_multiples = TRUE, stringsAsFactors = FALSE),
                   "assure", TRUE))

section("garanties : formes d'axes admises de usages_tables.csv (#294 ; ADR 0014, point 15, annotation du rang 0 de B4r ; spécification de B4, § B.25)")
verifier_egal("§ B.25 : colonne axes du catalogue, une ligne par usage (M1103, M1109 ; passage_invalidite, B5e, #390 ; mortalite_arret_travail, B5c, #413 ; mortalite_conjoint_capital, B6, #430)",
              k$usages_tables[, c("code_garantie", "usage", "axes")],
              data.frame(code_garantie = c("deces", "rente_conjoint", "rente_conjoint", "rente_education", "incapacite", "invalidite",
                                           "incapacite", "deces", "double_effet"),
                         usage = c("mortalite_tarif", "mortalite_conjoint_cs", "remariage", "mortalite_handicape", "maintien_incapacite",
                                   "maintien_invalidite", "passage_invalidite", "mortalite_arret_travail", "mortalite_conjoint_capital"),
                         axes = c("age", "age|age;generation", "age", "age|age;generation", "age;anciennete", "age;anciennete",
                                  "age;anciennete", "age|age;generation", "age|age;generation"),
                         stringsAsFactors = FALSE))
# grammaire : une ligne altérée par erreur, refus catalogue_invalide qui nomme l'usage et la règle
ligne_tarif <- "deces,mortalite_tarif,mortalite,age,FALSE"
axes_tarif <- function(axes) refus_cat("usages_tables.csv", ligne_tarif, paste0("deces,mortalite_tarif,mortalite,", axes, ",FALSE"))
cas_grammaire <- list(
  c("", "aucune forme"), c("|", "forme ou axe vide"), c("age|", "forme ou axe vide"), c("|age", "forme ou axe vide"),
  c("age||age;generation", "forme ou axe vide"), c("age;", "forme ou axe vide"), c(";age", "forme ou axe vide"),
  c("age;;generation", "forme ou axe vide"), c("age;|generation", "forme ou axe vide"),
  c("sexe", "axe hors liste"), c("age|age;sexe", "axe hors liste"),
  c("age;age", "axe en double"), c("generation;age", "hors de l'ordre de la liste"),
  c("age|generation;age", "hors de l'ordre de la liste"), c("age|age", "forme en double"),
  c("age;generation|age|age;generation", "forme en double"))
sorties_grammaire <- vapply(cas_grammaire, function(cas) axes_tarif(cas[1L]), "")
verifier("grammaire de la colonne axes : forme vide, séparateur en tête, en fin ou doublé, axe hors .AXES_TABLE, axe en double, ordre de .AXES_TABLE non suivi, forme en double : catalogue_invalide nommant l'usage et la règle",
         all(vapply(seq_along(cas_grammaire), function(i) {
           startsWith(sorties_grammaire[i], "catalogue_invalide ") &&
             grepl("axes de l'usage mortalite_tarif", sorties_grammaire[i], fixed = TRUE) &&
             grepl(cas_grammaire[[i]][2L], sorties_grammaire[i], fixed = TRUE)
         }, NA)))
verifier_egal("grammaire de la colonne axes : formes conformes admises (une forme, plusieurs, sous-ensemble ordonné de .AXES_TABLE)",
              vapply(c("age;generation", "generation|age", "age;anciennete|age;anciennete;generation", "date|maturite"),
                     axes_tarif, "", USE.NAMES = FALSE),
              rep("aucun refus", 4L))
verifier_egal(".raison_formes_axes() : conforme, puis axe hors liste",
              c(ns$.raison_formes_axes("age|age;generation"), ns$.raison_formes_axes("age|anciennete;sexe")),
              c("", "axe hors liste (age, anciennete, generation, date, maturite)"))

section("garanties : colonne usage_part de transitions.csv, usage de passage, parts_garantie() (#390 ; spécification de B5e, § 4.1 à § 4.3 et § 4.6, critère 1 ; QB5e-3 (a), M1293)")
ligne_part <- "incapacite,invalidite,maintien_incapacite,mois,age_anciennete,,passage_invalidite"
verifier_egal("§ 4.1 : usage_part en dernière colonne de transitions.csv, renseignée sur la seule transition incapacite -> invalidite (passage_invalidite) ; usages_tables.csv : passage_invalidite de incapacite, nature passage, axes age;anciennete, absence non admise",
              list(ns$COLONNES_CATALOGUE$transitions.csv[7L], k$transitions[nzchar(k$transitions$usage_part), c("depuis", "vers", "usage", "usage_part")],
                   sum(nzchar(k$transitions$usage_part)),
                   k$usages_tables[k$usages_tables$usage == "passage_invalidite", ]),
              list("usage_part", data.frame(depuis = "incapacite", vers = "invalidite", usage = "maintien_incapacite",
                                            usage_part = "passage_invalidite", row.names = 7L, stringsAsFactors = FALSE),
                   1L,
                   data.frame(code_garantie = "incapacite", usage = "passage_invalidite", nature = "passage", axes = "age;anciennete",
                              absence_admise = FALSE, row.names = 7L, stringsAsFactors = FALSE)))
verifier_egal("listes : METHODES_PART = passage_pondere (§ 4.3) et maintien_deces_decompose (spécification de B5c, § 9.3, M1389), .NATURES_PART = passage (§ 4.2, contrôle 2)",
              list(ns$METHODES_PART, ns$.NATURES_PART), list(c("passage_pondere", "maintien_deces_decompose"), "passage"))
verifier_egal("§ 4.3 : parts_garantie() : incapacite, une ligne (état incapacite, vers invalidite, usage maintien_incapacite, usage de part passage_invalidite, pas mois) ; aucune ligne pour invalidite et deces ; lois_garantie() inchangée (aucun usage de part)",
              list(ns$parts_garantie(k, "incapacite"), nrow(ns$parts_garantie(k, "invalidite")), nrow(ns$parts_garantie(k, "deces")),
                   unique(ns$lois_garantie(k, "incapacite")$usage)),
              list(data.frame(etat = "incapacite", vers = "invalidite", usage = "maintien_incapacite", usage_part = "passage_invalidite",
                              pas = "mois", stringsAsFactors = FALSE), 0L, 0L, "maintien_incapacite"))
verifier_egal("parts_garantie() sans ligne : colonnes etat, vers, usage, usage_part, pas, de texte",
              ns$parts_garantie(k, "deces"),
              data.frame(etat = character(0), vers = character(0), usage = character(0), usage_part = character(0),
                         pas = character(0), stringsAsFactors = FALSE))
# refus classé de chaque contrôle du § 4.2 (copie altérée, .lire_catalogue())
cas_part <- list(
  c("transitions.csv", ligne_part, sub("passage_invalidite$", "passage_inconnu", ligne_part),
    "usage_part absent de usages_tables.csv"),
  c("usages_tables.csv", "incapacite,passage_invalidite,passage,", "incapacite,passage_invalidite,incidence,",
    "nature de l'usage_part hors liste (passage)"),
  c("transitions.csv", "enfant_handicape,enfant_decede,mortalite_handicape,an,age,,",
    "enfant_handicape,enfant_decede,mortalite_handicape,an,age,,passage_invalidite",
    "au moins deux transitions depuis le m\u00eame \u00e9tat (loi non d\u00e9compos\u00e9e)"),
  c("transitions.csv", "enfant_handicape,enfant_decede,mortalite_handicape,an,age,,",
    "enfant_handicape,enfant_decede,passage_invalidite,an,age,,", "usage_part aussi usage d'une transition"),
  c("transitions.csv", "incapacite,deces,maintien_incapacite,mois,age_anciennete,,",
    "incapacite,deces,maintien_incapacite,mois,age_anciennete,,passage_invalidite",
    "usage_part port\u00e9 par plusieurs transitions (passage_invalidite)"))
r_part <- lapply(cas_part, function(cas) refus_de(lire_catalogue(copie_alteree(cas[1L], cas[2L], cas[3L]), d)))
verifier("§ 4.6, critère 1 : chaque contrôle du § 4.2 refuse catalogue_invalide, colonne usage_part, message propre : (1) usage_part inconnu de usages_tables.csv ; (2) nature hors de .NATURES_PART ; (3) transition dont l'usage n'est pas porté par au moins deux transitions depuis le même état ; (4) usage_part aussi usage d'une transition ; (5) usage_part porté par plusieurs transitions (passage_invalidite aussi sur incapacite -> deces ; Q-251 (a), décision du mainteneur du 17 décembre 2026)",
         all(vapply(seq_along(cas_part), function(i) {
           r <- r_part[[i]]
           !is.null(r) && identical(r$motif, "catalogue_invalide") && identical(r$colonne, "usage_part") &&
             grepl(cas_part[[i]][4L], conditionMessage(r), fixed = TRUE)
         }, NA)))
verifier_egal("colonne usage_part absente de transitions.csv : catalogue_invalide (colonnes différentes de celles attendues)",
              motif_de(lire_catalogue(copie_alteree("transitions.csv", "decomposition,usage_part", "decomposition"), d)),
              "catalogue_invalide")
k_part_inv <- lire_catalogue(copie_alteree("usages_tables.csv", "incapacite,passage_invalidite,passage,",
                                           "invalidite,passage_invalidite,passage,"), d)
verifier_egal("usage de part sans ligne de usages_tables.csv pour la garantie (déclaré pour invalidite seule) : catalogue admis, parts_garantie() de incapacite en erreur interne (même garde que lois_garantie())",
              tryCatch({ ns$parts_garantie(k_part_inv, "incapacite"); "aucune" }, error = function(e) conditionMessage(e)),
              "erreur interne de provie : parts_garantie() : usage_part passage_invalidite sans ligne de usages_tables.csv pour incapacite")

section("garanties : maintien de la garantie décès, usage mortalite_arret_travail et lien maintien_garantie_deces (#413 ; spécification de B5c, § 10.1 et § 10.2 ; M1384)")
verifier_egal("listes et constantes : METHODES_MAINTIEN_DECES, les deux méthodes ; usage mortalite_arret_travail, pas an ; les deux méthodes au catalogue des méthodes (#414)",
              list(ns$METHODES_MAINTIEN_DECES, ns$USAGE_MORTALITE_ARRET, ns$PAS_USAGES_SANS_TRANSITION[["mortalite_arret_travail"]],
                   intersect(ns$METHODES_MAINTIEN_DECES, ns$METHODES_CATALOGUE)),
              list(c("maintien_deces_decompose", "temporaire_deces_arret"), "mortalite_arret_travail", "an",
                   c("maintien_deces_decompose", "temporaire_deces_arret")))
verifier_egal("usages_tables.csv : mortalite_arret_travail de deces, nature mortalite, axes age ou age;generation, absence non admise ; aucune transition ne le porte, en usage ni en usage_part",
              list(k$usages_tables[k$usages_tables$usage == "mortalite_arret_travail", ],
                   sum(c(k$transitions$usage, k$transitions$usage_part) == "mortalite_arret_travail")),
              list(data.frame(code_garantie = "deces", usage = "mortalite_arret_travail", nature = "mortalite",
                              axes = "age|age;generation", absence_admise = FALSE, row.names = 8L, stringsAsFactors = FALSE), 0L))
verifier_egal("flux.csv et transitions.csv inchangés : ni incapacite ni invalidite n'est état payeur de deces ; lois_garantie() de deces sans loi de l'arrêt de travail",
              list(intersect(ns$etats_payeurs(k, "deces"), c("incapacite", "invalidite")), unique(ns$lois_garantie(k, "deces")$usage)),
              list(character(0), "mortalite_tarif"))
verifier_egal("garanties_liees_maintien() : deces -> incapacite, invalidite (ordre du catalogue) ; garantie sans lien : erreur interne",
              list(ns$garanties_liees_maintien(k, "deces"),
                   tryCatch(ns$garanties_liees_maintien(k, "incapacite"), error = function(e) conditionMessage(e))),
              list(c("incapacite", "invalidite"),
                   "erreur interne de provie : garanties_liees_maintien() : un lien maintien_garantie_deces attendu au catalogue (incapacite)"))
verifier_egal("parts_lues() (spécification de B5c, § 9.3 ; M1389 ; #414) : passage_pondere, parts de la garantie ; maintien_deces_decompose, celles des garanties liées (deces n'en porte aucune) ; temporaire_deces_arret et toute méthode hors de METHODES_PART, aucune ligne",
              list(ns$parts_lues(k, "incapacite", "passage_pondere"), ns$parts_lues(k, "deces", "maintien_deces_decompose"),
                   nrow(ns$parts_lues(k, "deces", "temporaire_deces_arret")), nrow(ns$parts_lues(k, "incapacite", "vap_rente"))),
              list(ns$parts_garantie(k, "incapacite"), ns$parts_garantie(k, "incapacite"), 0L, 0L))
verifier_egal("usages_maintien_deces() (§ 10.4) : lois des garanties liées et mortalité pour la décomposée ; mortalité seule pour la temporaire",
              list(ns$usages_maintien_deces(k, "deces", "maintien_deces_decompose"), ns$usages_maintien_deces(k, "deces", "temporaire_deces_arret")),
              list(c("maintien_incapacite", "maintien_invalidite", "mortalite_arret_travail", "passage_invalidite"), "mortalite_arret_travail"))
decl414 <- function(r, m = "temporaire_deces_arret") list(methode = m, parametres = list(rattachement = r))
verifier_egal("provision_poste() et maintien_sous_anc_143_12() (§ 7.1, § 7.2) : rattachement du plan pour les deux méthodes du maintien, colonne du catalogue ailleurs ; 143-12 sous psap_arret_travail seul",
              list(vapply(ns$METHODES_MAINTIEN_DECES, function(m) vapply(ns$RATTACHEMENTS_MAINTIEN, function(r) {
                     paste(ns$provision_poste(k, "deces", "maintien_garantie_deces", decl414(r, m)), ns$maintien_sous_anc_143_12(decl414(r, m)))
                   }, "", USE.NAMES = FALSE), c("", ""), USE.NAMES = FALSE),
                   ns$provision_poste(k, "deces", "tardifs", NULL), ns$maintien_sous_anc_143_12(decl414("psap_arret_travail", "vap_rente")),
                   ns$RATTACHEMENTS_MAINTIEN[1L] == k$postes$provision_comptes_sociaux[k$postes$poste == "maintien_garantie_deces"]),
              list(matrix(c("provision_mathematique_vie FALSE", "psap_arret_travail TRUE"), 2L, 2L), "psap_vie", FALSE, TRUE))
verifier_egal("critère 5 : lien inconnu, puis garantie liée absente de garanties.csv : catalogue_invalide (refus existants)",
              lapply(list(c("deces,incapacite,maintien_garantie_deces", "deces,incapacite,maintien_inconnu"),
                          c("deces,incapacite,maintien_garantie_deces", "deces,inconnue,maintien_garantie_deces")),
                     function(cas) {
                       r <- refus_de(lire_catalogue(copie_alteree("liens.csv", cas[1L], cas[2L]), d))
                       c(r$motif, sub("^catalogue des garanties : (liens.csv : [a-z ]*).*$", "\\1", conditionMessage(r)))
                     }),
              list(c("catalogue_invalide", "liens.csv : lien hors liste "),
                   c("catalogue_invalide", "liens.csv : garantie absente de garanties")))

section("garanties : capital dû au second décès (#430 ; spécification de B6, § 6.1 ; ADR 0014, point 13, annotation du 24 décembre 2026)")
verifier_egal("METHODES_DECES_CONJOINT, au catalogue des méthodes, une par poste, puis le poste des capitaux dus (méthodes de P1, #431), ceux des dossiers à ouvrir (METHODES_OUVERTURE_CONJOINT, #445) et celui des tardifs (méthodes de ceux des rentes, #446) ; usage de la mortalité du conjoint",
              list(ns$METHODES_DECES_CONJOINT, k$postes$methodes[k$postes$code_garantie == "double_effet"], all(ns$METHODES_DECES_CONJOINT %in% ns$METHODES_CATALOGUE),
                   ns$USAGE_MORTALITE_CONJOINT),
              list(c("temporaire_deces_conjoint", "deces_conjoint_non_connus"),
                   c("temporaire_deces_conjoint", "deces_conjoint_non_connus", "capital_dossier;capital_dossier_reglement",
                     paste(paste0(names(ns$METHODES_OUVERTURE_CONJOINT)[1:2], ":", ns$METHODES_OUVERTURE_CONJOINT[1:2]), collapse = ";"),
                     ns$METHODES_OUVERTURE_CONJOINT[["seconds_deces"]], k$postes$methodes[k$postes$code_garantie == "rente_conjoint" & k$postes$poste == "tardifs"]), TRUE,
                   "mortalite_conjoint_capital"))
usages_tr <- c(k$transitions$usage, k$transitions$usage_part[nzchar(k$transitions$usage_part)])
verifier_egal("PAS_USAGES_SANS_TRANSITION : exactement les usages du catalogue qu'aucune transition ne porte, pas an",
              ns$PAS_USAGES_SANS_TRANSITION[order(names(ns$PAS_USAGES_SANS_TRANSITION), method = "radix")],
              { u <- sort(setdiff(unique(k$usages_tables$usage), usages_tr), method = "radix"); stats::setNames(rep("an", length(u)), u) })
verifier_egal("garantie_capital_conjoint() : deces pour double_effet ; garantie sans le lien : erreur interne",
              list(ns$garantie_capital_conjoint(k, "double_effet"),
                   tryCatch(ns$garantie_capital_conjoint(k, "rente_conjoint"), error = function(e) startsWith(conditionMessage(e), "erreur interne de provie"))),
              list("deces", TRUE))
verifier_egal("double_effet : état payeur conjoint_decede, absorbant, aucune loi dérivée des transitions",
              list(ns$etats_payeurs(k, "double_effet"), k$etats$absorbant[k$etats$etat == "conjoint_decede"], nrow(ns$lois_garantie(k, "double_effet"))),
              list("conjoint_decede", TRUE, 0L))
