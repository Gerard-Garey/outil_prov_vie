# Tests de la branche B6 (spécification docs/specifications/b6-double-effet-v1.md) sur la base construite
# `construite-double-effet-01` (§ 8.1, tests/b6_bases.R) : état du dossier double effet, suivi du conjoint
# et partage des dossiers entre les postes (§ 3 ; #429). Exécuté par tests/test_unitaires.R : le package
# est installé et chargé, le harnais est sourcé, `racine` est défini. Valeurs en dur : § 3.8.

source(file.path(racine, "tests", "b6_bases.R"))
ns <- asNamespace("provie")
b6 <- b6_base_construite_double_effet_01()
A6 <- D("2025-12-31")
conv6 <- list(age = "revolu", limite_age = list(regle = "atteinte", age = "revolu"))
hyp6 <- function(motif, valeur) data.frame(motif = motif, referentiel = ns$REFERENTIELS, poste = "tous", valeur = valeur, stringsAsFactors = FALSE)
decl6 <- list(hypotheses = rbind(hyp6("D03a", "regle"), hyp6("D03h", "0"), hyp6("D07c", "regle"), hyp6("D14", "signalement")))
vue6 <- function(b = b6, decl = decl6, a = A6) ns$vue_a_date(b, a, decl, conv6)
etats6 <- function(v, famille = "engagement") ns$etats_a_date(v, "double_effet", famille)
suivi6 <- function(v, famille = "engagement") ns$suivi_conjoint_a_date(v, famille)
partage6 <- function(v, famille = "engagement") ns$partage_dossiers_conjoint(v, famille)
# modifications de la base
avec6 <- function(f, b = b6) f(b)
poser6 <- function(b, table, cle, id, colonne, valeur) { b[[table]][[colonne]][b[[table]][[cle]] == id] <- valeur; b }
sans_ev6 <- function(b, k) { b$evenements <- b$evenements[!(b$evenements$id_dossier %in% paste0("DE", k)), ]; b }
# événements ajoutés au dossier DEk ; `sinistre_seul` : sans dossier
ev6 <- function(b, k, type, effet, saisie = D(effet) + 5, montant = NA, motif = NA, sinistre_seul = FALSE) {
  n <- length(type)
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = sprintf("EX%d_%02d", nrow(b$evenements), seq_len(n)),
    id_sinistre = paste0("SN", k), id_dossier = if (sinistre_seul) NA_character_ else paste0("DE", k), type_evenement = type,
    date_effet = D(effet), date_saisie = D(saisie), montant = montant, motif = motif,
    source_information = ifelse(type %in% c("second_deces", "mise_a_jour"), "courrier", NA)))
  b
}
# état, suivi et partage d'un dossier DEk, en une ligne de texte chacun
et6 <- function(v, k, famille = "engagement") {
  x <- etats6(v, famille); x <- x[x$id_dossier == paste0("DE", k), ]
  paste(x$etat_dossier, format(x$date_etat_dossier), x$etat, format(x$date_entree_etat), x$montant_en_vigueur, x$motif_cloture)
}
t26 <- function(v, k, famille = "engagement") {
  x <- suivi6(v, famille); x <- x[x$id_dossier == paste0("DE", k), ]
  paste(x$id_membre, x$cause_conjoint, format(x$date_second_deces), x$source_second_deces, x$simultane)
}
d6 <- function(v, k, famille = "engagement") {
  x <- suivi6(v, famille); x <- x[x$id_dossier == paste0("DE", k), ]
  paste(format(x$date_derniere_information), x$source_derniere_information)
}
gr6 <- function(v, k, famille = "engagement") {
  x <- partage6(v, famille); x <- x[x$id_dossier == paste0("DE", k), ]
  paste(x$groupe, x$motif)
}

section("double effet : construite-double-effet-01, état et suivi (spécification de B6, § 3.8, premier tableau ; #429)")
c6 <- controler_base(b6, A6, decl6, conv6)
verifier_egal("construite-double-effet-01 : défauts D03a (2), D03h, D07c (DE3), D10c (DE15), D14 (SN18), aucune table refusée (§ 8.1)",
              { x <- unique(c6$controles[order(c6$controles$code, method = "radix"), c("code", "identifiants")])
                list(x$code, x$identifiants, nrow(c6$refus_tables)) },
              list(c("D03a", "D03h", "D07c", "D10c", "D14"), c("MN142|2024-07-01;MN14C|2024-07-01", "GE2", "DE3", "DE15", "SN18"), 0L))
v6 <- vue6()
e6 <- etats6(v6)
s6 <- suivi6(v6)
dos6 <- paste0("DE", 1:17)
du6 <- c(6, 7, 8, 11, 16)
verifier_egal("TYPES_AUTOMATE_CONJOINT : TYPES_AUTOMATE et second_deces, dans l'ordre du dictionnaire",
              list(ns$TYPES_AUTOMATE_CONJOINT, setdiff(ns$TYPES_AUTOMATE_CONJOINT, ns$TYPES_AUTOMATE)),
              list(with(dictionnaire()$types_evenements, type_evenement[type_evenement %in% c(ns$TYPES_AUTOMATE, "second_deces")]), "second_deces"))
verifier_egal("etats_a_date() : état des 17 dossiers (§ 3.8)", list(e6$id_dossier, e6$etat_dossier),
              list(dos6, replace(replace(rep("ouvert", 17L), du6, "capital_du"), 9:10, "clos")))
verifier_egal("etats_a_date() : état du conjoint et date d'entrée (survenance ; second décès du dossier ; NA pour DE8, capital fixé sans second_deces ; DE13, appris ailleurs, survivant pour l'automate)",
              list(e6$etat, e6$date_entree_etat),
              list(replace(rep("conjoint_survivant", 17L), c(du6, 10L), "conjoint_decede"),
                   D(c("2023-03-10", "2024-06-15", "2021-05-04", "2024-02-20", "2022-11-08", "2025-03-20", "2025-02-01", NA, "2021-03-01",
                       "2024-02-05", "2024-09-14", "2024-09-14", "2023-08-22", "2024-05-05", "2023-02-01", "2025-07-01", "2024-02-10"))))
verifier_egal("etats_a_date() : montants fixés (DE7, DE8, DE10), motifs de clôture (DE9, DE10)",
              list(e6$montant_en_vigueur, e6$motif_cloture),
              list(replace(rep(NA_real_, 17L), c(7L, 8L, 10L), c(125000, 82500, 98000)),
                   replace(rep(NA_character_, 17L), 9:10, c("extinction", "regle"))))
verifier_egal("suivi_conjoint_a_date() : colonnes, dossiers dans l'ordre d'etats_a_date(), conjoint retenu partout",
              list(names(s6), s6$id_dossier, s6$id_membre, s6$cause_conjoint),
              list(c("id_sinistre", "id_dossier", "id_membre", "cause_conjoint", "date_second_deces", "source_second_deces", "simultane", "survenance_ecartee",
                     "date_derniere_information", "source_derniere_information"), dos6, paste0("MN", 1:17, "C"), rep(NA_character_, 17L)))
verifier_egal("second décès (§ 3.8) : date et source ; DE8 supposée, DE13 par le sinistre SN20 ; simultané : DE12 seul, sans date",
              list(s6$date_second_deces, s6$source_second_deces, s6$id_dossier[s6$simultane]),
              list(D(c(NA, NA, NA, NA, NA, "2025-03-20", "2025-02-01", "2024-06-03", NA, "2024-02-05", "2024-09-14", NA, "2025-08-11", NA, NA,
                       "2025-07-01", NA)),
                   c(rep(NA, 5L), "second_deces", "second_deces", "supposee", NA, "second_deces", "second_deces", NA, "sinistre", NA, NA,
                     "second_deces", NA), "DE12"))
k6 <- c(1:5, 12:15, 17)
verifier_egal("dernière information (§ 3.8) des dossiers ouverts, et sa source",
              list(s6$date_derniere_information[k6], s6$source_derniere_information[k6]),
              list(D(c("2025-02-15", "2024-08-01", "2024-01-10", "2025-12-31", "2025-06-30", "2024-11-04", "2023-10-02", "2024-07-01",
                       "2023-04-03", "2024-04-02")),
                   c("mise_a_jour", "date_instruction", rep("mise_a_jour", 3L), rep("date_instruction", 5L))))

section("double effet : automate, cas par appel direct (spécification de B6, § 3.1 et § 3.8, second tableau ; #429)")
v_a <- vue6(ev6(sans_ev6(b6, 1), 1, c("fixation_capital", "cloture_dossier", "reouverture_dossier"), c("2025-04-01", "2025-05-01", "2025-06-01"),
                montant = c(1000, NA, NA), motif = c(NA, "regle", NA)))
verifier_egal("fixation, clôture `regle`, réouverture : capital dû au 2025-06-01", et6(v_a, 1), "capital_du 2025-06-01 conjoint_decede NA 1000 NA")
v_b <- vue6(ev6(sans_ev6(b6, 1), 1, c("cloture_dossier", "reouverture_dossier"), c("2025-03-01", "2025-06-01"), motif = c("extinction", NA)))
verifier_egal("clôture `extinction`, réouverture : ouvert au 2025-06-01", et6(v_b, 1), "ouvert 2025-06-01 conjoint_survivant 2023-03-10 NA NA")
b_c <- ev6(sans_ev6(b6, 1), 1, c("second_deces", "cloture_dossier"), c("2024-10-01", "2025-03-01"), c("2025-07-01", "2025-03-05"),
           motif = c(NA, "extinction"))
verifier_egal("second_deces saisi après une clôture `extinction` d'effet postérieur : clos, T2 = 2024-10-01, hors population",
              { v <- vue6(b_c); c(et6(v, 1), t26(v, 1), gr6(v, 1)) },
              c("clos 2025-03-01 conjoint_decede 2024-10-01 NA extinction", "MN1C NA 2024-10-01 second_deces FALSE", "hors_population clos"))
verifier_egal("même dossier réouvert : capital dû (second décès retenu, sans montant)",
              et6(vue6(ev6(b_c, 1, "reouverture_dossier", "2025-08-01")), 1), "capital_du 2025-08-01 conjoint_decede 2024-10-01 NA NA")
v_d <- vue6(ev6(sans_ev6(b6, 1), 1, c("cloture_dossier", "second_deces"), c("2024-05-01", "2024-10-01"), motif = c("extinction", NA)))
verifier_egal("second_deces d'effet postérieur à la clôture : date gardée, reste clos", c(et6(v_d, 1), t26(v_d, 1)),
              c("clos 2024-05-01 conjoint_decede 2024-10-01 NA extinction", "MN1C NA 2024-10-01 second_deces FALSE"))
verifier_egal("capital dû : un second_deces postérieur est sans effet sur l'état ; la date la plus ancienne est gardée",
              { v <- vue6(ev6(b6, 6, "second_deces", "2025-05-05")); c(et6(v, 6), t26(v, 6)) },
              c("capital_du 2025-03-20 conjoint_decede 2025-03-20 NA NA", "MN6C NA 2025-03-20 second_deces FALSE"))
v_e <- vue6(ev6(b6, 1, "second_deces", "2026-01-10", "2026-01-12"))
verifier_egal("second_deces d'effet 2026-01-10, postérieur à l'arrêté : ignoré, dossier ouvert et en cours",
              c(et6(v_e, 1), t26(v_e, 1), gr6(v_e, 1)),
              c("ouvert 2023-05-02 conjoint_survivant 2023-03-10 NA NA", "MN1C NA NA NA FALSE", "en_cours NA"))
# exclusion pour une seule famille : posée sur la vue (vue$exclu), que lisent les trois fonctions
exclure6 <- function(v, table, ids, famille = "engagement") {
  cle <- c(evenements = "id_evenement", famille = "id_membre", sinistres = "id_sinistre", dossiers = "id_dossier",
           contrats = "id_contrat", affiliations = "id_affiliation")[[table]]
  v$exclu[[famille]][[table]][ns$valeurs_vue(v, table, cle) %in% ids] <- TRUE
  v
}
v_f <- exclure6(v6, "evenements", "EV6")
verifier_egal("second_deces exclu pour `engagement` : ignoré, dossier ouvert ; lu pour une autre famille",
              c(et6(v_f, 6), t26(v_f, 6), gr6(v_f, 6), et6(v_f, 6, "triangle")),
              c("ouvert 2022-12-01 conjoint_survivant 2022-10-01 NA NA", "MN6C NA NA NA FALSE", "en_cours NA",
                "capital_du 2025-03-20 conjoint_decede 2025-03-20 NA NA"))
verifier_egal("mise_a_jour d'effet 2026-01-15 : dernière information inchangée",
              d6(vue6(ev6(b6, 1, "mise_a_jour", "2026-01-15", "2026-01-16")), 1), "2025-02-15 mise_a_jour")

section("double effet : deces et arrêt de travail inchangés (spécification de B6, § 3.1 ; #429)")
# second_deces placé sur un dossier deces, par la vue (l'automate ne lit que le type et la clé)
# (le contexte d'une vue est un environnement : une vue neuve est modifiée, jamais v6)
v_g <- vue6()
v_g$ctx$base$evenements$id_dossier[v_g$ctx$base$evenements$id_evenement == "EV6"] <- "DD6"
verifier_egal("un second_deces sur un dossier deces est sans effet ; témoin : l'événement est bien rattaché à DD6",
              list(ns$etats_a_date(v_g, "deces", "engagement"), et6(v_g, 6)),
              list(ns$etats_a_date(v6, "deces", "engagement"), "ouvert 2022-12-01 conjoint_survivant 2022-10-01 NA NA"))
verifier_egal("deux garanties lues ensemble : les lignes de chacune, comme lues seules",
              { x <- ns$etats_a_date(v6, c("deces", "double_effet"), "engagement"); k <- startsWith(x$id_dossier, "DE")
                list(as.list(x[k, ]), as.list(x[!k, ])) },
              list(as.list(e6), as.list(ns$etats_a_date(v6, "deces", "engagement"))))

section("double effet : conjoint retenu (spécification de B6, § 3.3 ; #429)")
lien6 <- function(lien) poser6(b6, "famille", "id_membre", "MN1C", "lien", lien)
ajout6 <- function(lien, deces = NA, b = b6) avec6(b = b, f = function(b) {
  x <- b$famille[b$famille$id_membre == "MN1C", ]; x$id_membre <- "MN1D"; x$lien <- lien; x$date_deces <- D(deces)
  b$famille <- rbind(b$famille, x); b
})
verifier_egal("causes : lien d'enfant seulement, absent ; concubin hors de marie_pacs, non_vise ; deux conjoints, plusieurs ; décès avant la survenance, decede_avant",
              vapply(list(avec6(function(b) { b$famille <- b$famille[b$famille$id_membre != "MN1C", ]; b }), lien6("concubin"),
                          ajout6("partenaire_pacs"), poser6(b6, "famille", "id_membre", "MN1C", "date_deces", D("2023-03-09"))),
                     function(b) { v <- vue6(b); paste(t26(v, 1), gr6(v, 1)) }, ""),
              paste("NA", c("absent", "non_vise", "plusieurs", "decede_avant"), "NA NA FALSE en_cours NA"))
verifier_egal("un second conjoint non visé, ou mort avant la survenance, n'empêche pas de retenir le premier",
              vapply(list(ajout6("concubin"), ajout6("conjoint", "2020-01-01")), function(b) t26(vue6(b), 1), ""), rep("MN1C NA NA NA FALSE", 2L))
verifier_egal("ligne de famille exclue pour `engagement` : absent", t26(exclure6(v6, "famille", "MN1C"), 1), "NA absent NA NA FALSE")
v_h <- vue6()
v_h$ctx$base$garanties_souscrites$conjoint_vise[v_h$ctx$base$garanties_souscrites$id_garantie_souscrite == "GE1"] <- NA
verifier_egal("conjoint_vise inconnu : non_determine ; un capital fixé et un second_deces se lisent sans le conjoint",
              c(t26(v_h, 1), t26(v_h, 7), gr6(v_h, 7), gr6(v_h, 6)),
              c("NA non_determine NA NA FALSE", "NA non_determine 2025-02-01 second_deces FALSE", "capitaux_dus NA", "capitaux_dus NA"))

section("double effet : second décès connu, quatre sources (spécification de B6, § 3.4 ; #429)")
# rente de conjoint RT1 du sinistre SN1, au profit de `membre`, close par le décès du bénéficiaire
rente6 <- function(b, membre, effet) {
  g <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GE1", ]
  g[c("id_garantie_souscrite", "code_garantie", "type_assiette")] <- c("GR1", "rente_conjoint", "salaire_reference")
  g[c("versement_double_effet", "maintien_double_effet", "prolongation_handicap")] <- NA
  g$type_rente_conjoint <- "viagere"; g$taux_technique_tarif <- 0
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  b$parametres <- rbind(b$parametres, b2_tab("parametres", id_garantie_souscrite = "GR1", parametre = "taux_rente", valeur = 0.1))
  b$dossiers <- rbind(b$dossiers, b2_tab("dossiers", id_dossier = "DR1", id_sinistre = "SN1", id_garantie_souscrite = "GR1", date_ouverture = D("2023-05-02")))
  b$rentes <- b2_tab("rentes", id_rente = "RT1", id_dossier = "DR1", id_membre = membre, date_saisie = D("2023-05-02"))
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = c("ER1", "ER2"), id_sinistre = "SN1", id_dossier = "DR1", id_rente = "RT1",
    type_evenement = c("ouverture_service", "fin_service"), date_effet = D(c("2023-04-01", effet)), date_saisie = D(c("2023-05-02", effet)) + 3,
    montant = c(100, NA), motif = c(NA, "deces_beneficiaire"), justificatif = c(NA, "acte_deces")))
  b
}
# second dossier double effet DE1B du sinistre SN1, sur la garantie GE2 (marie ; GE1, celle de DE1 : marie_pacs) ;
# `effet` : date de son second_deces, NULL sans événement
frere6 <- function(b, effet = NULL) {
  b$dossiers <- rbind(b$dossiers, b2_tab("dossiers", id_dossier = "DE1B", id_sinistre = "SN1", id_garantie_souscrite = "GE2", date_ouverture = D("2023-05-02")))
  if (is.null(effet)) return(b)
  b <- ev6(b, "1B", "second_deces", effet, "2025-06-10")
  b$evenements$id_sinistre[b$evenements$id_sinistre %in% "SN1B"] <- "SN1"
  b
}
# événement du dossier DE1B
ajouter_1b6 <- function(b, type, effet, montant = NA) {
  b <- ev6(b, "1B", type, effet, montant = montant)
  b$evenements$id_sinistre[b$evenements$id_sinistre %in% "SN1B"] <- "SN1"
  b
}
fam6 <- function(b, date) poser6(b, "famille", "id_membre", "MN1C", "date_deces", D(date))
fam8_6 <- function(date) poser6(b6, "famille", "id_membre", "MN8C", "date_deces", D(date))
sin6 <- function(b, date, assure = "AN20") {
  b <- poser6(b, "famille", "id_membre", "MN1C", "id_assure_membre", assure)
  poser6(b, "sinistres", "id_sinistre", "SN20", "date_survenance", D(date))
}
v_1 <- vue6(fam6(b6, "2025-03-03"))
v_2 <- vue6(rente6(b6, "MN1C", "2025-04-04"))
v_3 <- vue6(sin6(b6, "2025-05-05"))
v_4 <- vue6(frere6(b6, "2025-06-06"))
verifier_egal("chacune des quatre sources, seule : date et source ; dossier ouvert pour l'automate, capitaux dus pour le partage",
              c(t26(v_1, 1), t26(v_2, 1), t26(v_3, 1), t26(v_4, 1), vapply(list(v_1, v_2, v_3, v_4), function(v) paste(gr6(v, 1), substr(et6(v, 1), 1, 6)), "")),
              c(paste("MN1C NA", c("2025-03-03 famille", "2025-04-04 fin_service", "2025-05-05 sinistre", "2025-06-06 autre_dossier"), "FALSE"),
                rep("capitaux_dus NA ouvert", 4L)))
toutes6 <- function(f, r, s, a) frere6(sin6(rente6(fam6(b6, f), "MN1C", r), s), a)
verifier_egal("la plus ancienne des quatre l'emporte ; à date égale, l'ordre du § 3.4 ; le second_deces du dossier est prioritaire, même plus récent",
              c(t26(vue6(toutes6("2025-06-01", "2025-05-01", "2025-04-01", "2025-03-01")), 1),
                t26(vue6(toutes6("2025-06-01", "2025-05-01", "2025-05-01", "2025-05-01")), 1),
                t26(vue6(ev6(fam6(b6, "2025-03-03"), 1, "second_deces", "2025-07-07")), 1)),
              paste("MN1C NA", c("2025-03-01 autre_dossier", "2025-05-01 fin_service", "2025-07-07 second_deces"), "FALSE"))
verifier_egal("une autre personne : rente d'un ex-conjoint (MN2C), sinistre d'un autre assuré ; conjoint enregistré comme l'assuré du sinistre du dossier (AN1) : conjoint retenu, aucun second décès, en cours",
              vapply(list(rente6(b6, "MN2C", "2025-04-04"), sin6(b6, "2025-05-05", NA), poser6(b6, "famille", "id_membre", "MN1C", "id_assure_membre", "AN1")),
                     function(b) { v <- vue6(b); paste(t26(v, 1), gr6(v, 1)) }, ""),
              rep("MN1C NA NA NA FALSE en_cours NA", 3L))
# rapprochement d'un autre dossier sur la personne : il ne retient aucun conjoint
v_c1 <- vue6(frere6(lien6("partenaire_pacs"), "2025-06-06"))
verifier_egal("autre dossier sans conjoint retenu (DE1B, garantie marie, face à un partenaire de PACS), seul candidat du sinistre : même personne, date lue",
              c(t26(v_c1, "1B"), t26(v_c1, 1), gr6(v_c1, 1)),
              c("NA non_vise 2025-06-06 second_deces FALSE", "MN1C NA 2025-06-06 autre_dossier FALSE", "capitaux_dus NA"))
# DE1 (marie_pacs) hésite entre MN1C et MN1D et porte un second_deces ; DE1B (marie) retient MN1C
deux6 <- function(b = b6) ev6(ajout6("partenaire_pacs", b = frere6(b)), 1, "second_deces", "2025-06-06", "2025-06-10")
v_d1 <- vue6(deux6())
verifier_egal("autre dossier sans conjoint retenu, deux candidats : personne inconnue, non déterminé ; en dernier recours : une autre source, un décès simultané ou un capital fixé l'emportent",
              c(t26(v_d1, 1), t26(v_d1, "1B"), gr6(v_d1, "1B"),
                vapply(list(fam6(deux6(), "2025-03-03"), fam6(deux6(), "2023-03-10"),
                            ajouter_1b6(deux6(), "fixation_capital", "2025-07-01", 90000)),
                       function(b) { v <- vue6(b); paste(t26(v, "1B"), gr6(v, "1B")) }, "")),
              c("NA plusieurs 2025-06-06 second_deces FALSE", "MN1C NA NA autre_dossier FALSE", "non_determine date_second_deces_inconnue",
                "MN1C NA 2025-03-03 famille FALSE capitaux_dus NA", "MN1C NA NA NA TRUE en_cours NA",
                "MN1C NA 2023-05-02 supposee FALSE capitaux_dus NA"))
verifier_egal("listes de liens de .LIENS_CONJOINT_VISE emboîtées : deux dossiers d'un sinistre ne retiennent jamais deux conjoints différents",
              vapply(1:2, function(i) all(ns$.LIENS_CONJOINT_VISE[[i]] %in% ns$.LIENS_CONJOINT_VISE[[i + 1L]]), NA), c(TRUE, TRUE))
sans_date6 <- function(b) {
  b$evenements$date_effet[b$evenements$id_dossier %in% "DE1B"] <- NA
  vue6(b, a = D("2026-01-31"))
}
verifier_egal("second_deces de l'autre dossier sans date d'effet, rapproché par le conjoint retenu ou par le seul candidat : non déterminé",
              vapply(list(frere6(b6, "2025-06-06"), frere6(lien6("partenaire_pacs"), "2025-06-06")),
                     function(b) { v <- sans_date6(b); paste(t26(v, 1), gr6(v, 1)) }, ""),
              rep("MN1C NA NA autre_dossier FALSE non_determine date_second_deces_inconnue", 2L))
verifier_egal("faits postérieurs à l'arrêté, ou exclus pour `engagement` (fin_service, sinistre, second_deces de l'autre dossier) : ignorés",
              c(t26(vue6(rente6(b6, "MN1C", "2026-01-05")), 1), t26(exclure6(v_2, "evenements", "ER2"), 1), t26(exclure6(v_3, "sinistres", "SN20"), 1),
                t26(exclure6(v_4, "evenements", v_4$ctx$base$evenements$id_evenement[v_4$ctx$base$evenements$id_dossier %in% "DE1B"]), 1)),
              rep("MN1C NA NA NA FALSE", 4L))

section("double effet : cas particuliers et dernière information (spécification de B6, § 3.5 et § 3.6 ; #429)")
verifier_egal("conjoint mort le jour de la survenance, appris par la famille, par son sinistre ou par un autre dossier : simultané, en cours ; second_deces du dossier : droit reconnu",
              vapply(list(fam6(b6, "2023-03-10"), sin6(b6, "2023-03-10"), frere6(fam6(b6, "2023-03-10"), "2023-03-10"), frere6(b6, "2023-03-10"),
                          ev6(fam6(b6, "2023-03-10"), 1, "second_deces", "2023-03-10", "2025-06-10")),
                     function(b) { v <- vue6(b); paste(t26(v, 1), gr6(v, 1)) }, ""),
              c(rep("MN1C NA NA NA TRUE en_cours NA", 4L), "MN1C NA 2023-03-10 second_deces FALSE capitaux_dus NA"))
# dates discordantes (§ 3.4, M1421, M1425) : N13 (survenance 2023-08-22, sinistre SN20 du conjoint au 2025-08-11)
disc6 <- function(sinistre, famille, b = b6) {
  b <- poser6(b, "famille", "id_membre", "MN13C", "date_deces", D(famille))
  poser6(b, "sinistres", "id_sinistre", "SN20", "date_survenance", D(sinistre))
}
# N3 (survenance 2021-05-04, garantie finie le 2025-02-09) : famille au jour S, sinistre SN20 au 2025-02-10
b_n3 <- poser6(poser6(poser6(b6, "famille", "id_membre", "MN3C", "date_deces", D("2021-05-04")), "famille", "id_membre", "MN3C", "id_assure_membre", "AN20"),
               "sinistres", "id_sinistre", "SN20", "date_survenance", D("2025-02-10"))
b_n3 <- poser6(b_n3, "famille", "id_membre", "MN13C", "id_assure_membre", NA_character_)
suite6 <- function(b, k) { v <- vue6(b); x <- suivi6(v); paste(t26(v, k), x$survenance_ecartee[x$id_dossier == paste0("DE", k)], gr6(v, k)) }
verifier_egal("dates discordantes, une au jour de la survenance, l'autre postérieure : capital dû, à la plus ancienne date postérieure, source qui la porte ; toutes au jour de la survenance : simultané",
              c(suite6(disc6("2025-08-11", "2023-08-22"), 13), suite6(disc6("2023-08-22", "2025-06-15"), 13), suite6(disc6("2023-08-22", "2023-08-22"), 13),
                suite6(b_n3, 3), suite6(b6, 12), suite6(b6, 13)),
              c("MN13C NA 2025-08-11 sinistre FALSE TRUE capitaux_dus NA", "MN13C NA 2025-06-15 famille FALSE TRUE capitaux_dus NA",
                "MN13C NA NA NA TRUE FALSE en_cours NA", "MN3C NA 2025-02-10 sinistre FALSE TRUE capitaux_dus NA",
                "MN12C NA NA NA TRUE FALSE en_cours NA", "MN13C NA 2025-08-11 sinistre FALSE FALSE capitaux_dus NA"))
verifier_egal("quatre sources, dont deux au jour de la survenance : la plus ancienne des restantes ; à égalité, l'ordre des sources",
              c(suite6(toutes6("2023-03-10", "2025-05-01", "2023-03-10", "2025-04-01"), 1), suite6(toutes6("2025-05-01", "2025-05-01", "2023-03-10", "2025-05-01"), 1)),
              c("MN1C NA 2025-04-01 autre_dossier FALSE TRUE capitaux_dus NA", "MN1C NA 2025-05-01 famille FALSE TRUE capitaux_dus NA"))
verifier_egal("inchangés : capital fixé, la plus ancienne date, survenance comprise ; date antérieure à la survenance, non déterminé ; second_deces du dossier prioritaire, même au jour de la survenance",
              c(suite6(ev6(disc6("2025-08-11", "2023-08-22"), 13, "fixation_capital", "2025-09-01", montant = 90000), 13), suite6(disc6("2023-08-21", "2025-06-15"), 13),
                suite6(ev6(disc6("2025-08-11", "2023-08-22"), 13, "second_deces", "2023-08-22", "2025-09-01"), 13)),
              c("MN13C NA 2023-08-22 famille FALSE FALSE capitaux_dus NA", "MN13C NA 2023-08-21 sinistre FALSE FALSE non_determine second_deces_anterieur",
                "MN13C NA 2023-08-22 second_deces FALSE FALSE capitaux_dus NA"))
verifier_egal("une source au jour de la survenance, une autre de date inconnue : non déterminé",
              { v <- vue6(poser6(rente6(fam6(b6, "2023-03-10"), "MN1C", "2025-04-04"), "evenements", "id_evenement", "ER2", "date_effet", D(NA)), a = D("2026-01-31")); paste(t26(v, 1), gr6(v, 1)) },
              "MN1C NA NA fin_service FALSE non_determine date_second_deces_inconnue")
verifier_egal("conjoint mort le jour de la survenance, capital fixé au dossier : T2 = survenance, capitaux dus",
              { v <- vue6(fam8_6("2024-04-02")); c(t26(v, 8), gr6(v, 8)) }, c("MN8C NA 2024-04-02 famille FALSE", "capitaux_dus NA"))
verifier_egal("capital fixé : date de la famille avant la date supposée ; supposée : plus récente information au plus égale à la première fixation",
              c(t26(vue6(fam8_6("2025-07-07")), 8),
                t26(vue6(ev6(b6, 8, rep("mise_a_jour", 2L), c("2025-08-31", "2025-09-02"))), 8),
                t26(vue6(ev6(b6, 8, "fixation_capital", "2024-05-01", "2025-09-15", montant = 80000)), 8)),
              paste("MN8C NA", c("2025-07-07 famille", "2025-08-31 supposee", "2024-04-02 supposee"), "FALSE"))
verifier_egal("dernière information : mise à jour du sinistre sans dossier comptée ; demande_mise_a_jour, et mise à jour du dossier deces, sans effet",
              c(d6(vue6(ev6(b6, 2, "mise_a_jour", "2025-01-01", sinistre_seul = TRUE)), 2), d6(vue6(ev6(b6, 2, "demande_mise_a_jour", "2025-01-01")), 2),
                d6(vue6(avec6(function(b) { b <- ev6(b, 2, "mise_a_jour", "2025-01-01"); b$evenements$id_dossier[nrow(b$evenements)] <- "DD2"; b })), 2),
                d6(exclure6(v6, "evenements", "EV1"), 1)),
              c("2025-01-01 mise_a_jour", rep("2024-08-01 date_instruction", 2L), "2023-05-02 date_instruction"))
# mise à jour datée avant la survenance (D02a) : sous H, sa date est substituée dans la vue (R13)
decl_d02a <- decl6
decl_d02a$hypotheses <- rbind(decl6$hypotheses, hyp6("D02a", "regle"))
b_d02a <- poser6(ev6(b6, 1, "mise_a_jour", "2025-01-05"), "evenements", "id_evenement", "EV1", "date_effet", D("2020-01-01"))
v_d02a <- exclure6(vue6(b_d02a, decl_d02a), "evenements", "EX14_01")
verifier_egal("mise à jour de date rejetée par D02a sous H : ignorée ; témoin : la vue y substitue celle d'une mise à jour antérieure, exclue ici pour `engagement`",
              list(d6(v_d02a, 1), ns$valeurs_vue(v_d02a, "evenements", "date_effet")[b_d02a$evenements$id_evenement == "EV1"]),
              list("2023-05-02 date_instruction", D("2025-01-05")))

section("double effet : partage des dossiers entre les postes (ADR 0010, point 14 ; spécification de B6, § 0.1, § 7.2 ; #429)")
p6 <- partage6(v6)
verifier_egal("construite-double-effet-01 : 9 dossiers en cours, 6 capitaux dus (DE13 compris, ouvert pour l'automate), 2 clos hors population (§ 8.3)",
              list(names(p6), split(p6$id_dossier, p6$groupe), p6$motif),
              list(c("id_sinistre", "id_dossier", "groupe", "motif"),
                   list(capitaux_dus = paste0("DE", c(6, 7, 8, 11, 13, 16)), en_cours = paste0("DE", c(1:5, 12, 14, 15, 17)), hors_population = c("DE9", "DE10")),
                   replace(rep(NA_character_, 17L), 9:10, "clos")))
verifier_egal("dossier exclu, ou contrat exclu, pour `engagement` : hors population ; inchangé pour une autre famille",
              { v <- exclure6(v6, "dossiers", c("DE1", "DE6")); w <- v6; w$exclu$engagement$contrats[ns$valeurs_vue(w, "contrats", "id_contrat") == "CE3"] <- TRUE
                c(gr6(v, 1), gr6(v, 6), gr6(v, 1, "triangle"), gr6(w, 14)) },
              c("hors_population exclu", "hors_population exclu", "en_cours NA", "hors_population exclu"))
v_sd <- vue6(poser6(b6, "evenements", "id_evenement", "EV6", "date_effet", D("2022-09-01")))
verifier_egal("second_deces antérieur à la survenance : capitaux dus, second_deces_anterieur ; antérieur et connu ailleurs : non déterminé",
              c(gr6(v_sd, 6), gr6(vue6(sin6(b6, "2022-01-01")), 1)), c("capitaux_dus second_deces_anterieur", "non_determine second_deces_anterieur"))
verifier_egal("arrêté à l'extraction (tout est visible) : second_deces, fixation ou clôture sans date d'effet : non déterminé ; mise à jour sans date : sans effet sur le partage, ignorée",
              { sd <- function(id) vue6(poser6(b6, "evenements", "id_evenement", id, "date_effet", D(NA)), a = D("2026-01-31"))
                c(gr6(sd("EV6"), 6), gr6(sd("EV8"), 8), gr6(sd("EV9"), 9), gr6(sd("EV1"), 1), d6(sd("EV1"), 1)) },
              c(rep("non_determine evenement_non_determine", 3L), "en_cours NA", "2023-05-02 date_instruction"))
verifier_egal("fin_service deces_beneficiaire sans date d'effet : décès connu de date inconnue, non déterminé",
              { v <- vue6(poser6(rente6(b6, "MN1C", "2025-04-04"), "evenements", "id_evenement", "ER2", "date_effet", D(NA)), a = D("2026-01-31")); c(t26(v, 1), gr6(v, 1)) },
              c("MN1C NA NA fin_service FALSE", "non_determine date_second_deces_inconnue"))
verifier("un groupe de GROUPES_CONJOINT et un seul par dossier, sur chacune des vues ci-dessus ; causes et sources dans leurs listes",
         all(vapply(list(v6, v_a, v_c <- vue6(b_c), v_f, v_h, v_1, v_2, v_3, v_4, v_sd), function(v) {
           p <- partage6(v); s <- suivi6(v)
           !anyDuplicated(p$id_dossier) && identical(p$id_dossier, etats6(v)$id_dossier) && all(p$groupe %in% ns$GROUPES_CONJOINT) &&
             all(s$cause_conjoint %in% c(NA, ns$CAUSES_CONJOINT)) && all(s$source_second_deces %in% c(NA, ns$SOURCES_SECOND_DECES))
         }, NA)))
v_vide <- vue6(avec6(function(b) {
  de <- startsWith(b$dossiers$id_dossier, "DE")
  b$dossiers <- b$dossiers[!de, ]; b$evenements <- b$evenements[0L, ]; b$prestations <- b$prestations[0L, ]; b
}))
verifier_egal("sans dossier double effet : 0 ligne, mêmes colonnes et mêmes types",
              list(vapply(suivi6(v_vide), class, ""), vapply(partage6(v_vide), class, ""), nrow(suivi6(v_vide)), nrow(partage6(v_vide))),
              list(vapply(s6, class, ""), vapply(p6, class, ""), 0L, 0L))
message6 <- function(expr) tryCatch(expr, error = conditionMessage)
verifier_egal("arguments : `vue` qui n'est pas une vue_provie ; famille hors de FAMILLES_CALCUL",
              list(message6(ns$suivi_conjoint_a_date(b6, "engagement")), message6(ns$partage_dossiers_conjoint(b6, "engagement")),
                   grepl("FAMILLES_CALCUL", message6(suivi6(v6, "zzz"))), grepl("FAMILLES_CALCUL", message6(partage6(v6, "zzz")))),
              list("suivi_conjoint_a_date() : `vue` doit être un objet vue_provie",
                   "partage_dossiers_conjoint() : `vue` doit être un objet vue_provie", TRUE, TRUE))

section("capital au second décès : cas recalculables à la main H1 à H4 (spécification de B6, § 8.4 ; #430)")
# table du § 8.2 (fictive, sans source) : 18 à 110 ans, l_18 = 100 000
q6 <- Q_CONJOINT_B6
table6 <- b6_table_conjoint
tab6 <- table6()
verifier_egal("empreinte de la table fictive du § 8.2", tab6$origine$empreinte, "70257dbd29b3da44e30c456fbe85a49d")
convd <- c(conv6, list(instant_date = "fin_journee", repartition_annee = "uniforme", fractionnement = "echeances_exactes", decompte_jours = "exact_exact"))
legale6 <- list(taux_par_annee = c(`2021` = 0.01, `2022` = 0.01, `2023` = 0.0167, `2024` = 0.03, `2025` = 0.03), prorata = "simple")
nulle6 <- list(taux_par_annee = legale6$taux_par_annee * 0, prorata = "simple")
un6 <- function(naissance, depart, fins, survenance = depart, duree = NA_real_, age_limite = NA_real_, poids = 1) {
  list(survenance = D(survenance), depart = D(depart), naissance = D(naissance), duree = duree, age_limite = age_limite,
       enfants = data.frame(enfant = seq_along(fins), fin = as.numeric(D(fins)), poids = poids))
}
# capital 100 000, taux nul, frais et revalorisation contractuelle nuls, fin_pas : c(part antérieure, part postérieure)
main6 <- function(u, kappa, legale = nulle6, taux = 0, conv = convd) {
  x <- ns$.second_deces_unite(u, tab6, "refus", kappa, "fin_pas", conv, A6)
  valeur <- function(pas, l, act) ns$.valoriser_second_deces("H", pas, 1e5, ns$.nombre_enfants_charge(u$enfants, pas$fin, "global"),
                                                           u$survenance, 0, l, act, 0, conv, A6)$valeur
  c(valeur(x$avant, legale, list(type = "aucune")), valeur(x$apres, NULL, list(type = "taux", taux = taux, origine = A6)))
}
TOL <- 1e-10
h1 <- main6(un6("1976-01-01", "2025-12-31", "2026-12-31"), 1)
h2 <- main6(un6("1976-01-01", "2025-12-31", "2027-12-31"), 1)
h3 <- main6(un6("1982-01-01", "2025-12-31", "2037-12-31"), 1.5)
h4 <- main6(un6("1982-01-01", "2022-12-31", "2034-12-31"), 1.5)
verifier_egal("H1 à H3, dernière information à l'arrêté : 100 000 x 0,006 ; 100 000 x (1 - 0,994²) ; 100 000 x (1 - 0,99625⁶ x 0,991⁶)",
              c(h1[2L], h2[2L], h3[2L]), c(600, 1196.4, 7391.2689680931), tolerance = TOL)
verifier_egal("H1 à H3 : part antérieure nulle, aucun pas", c(h1[1L], h2[1L], h3[1L]), c(0, 0, 0))
verifier_egal("H4 : part antérieure, 100 000 x (1 - 0,99625³) ; part postérieure ; somme égale à la valeur d'un bloc, 100 000 x (1 - L(f))",
              c(h4, sum(h4)), c(1120.7865234375, 4790.8373511745, 5911.6238746120), tolerance = TOL)
verifier_egal("H4 : la somme des deux parts est 100 000 x (1 - 0,99625⁹ x 0,991³)", sum(h4), 1e5 * (1 - 0.99625^9 * 0.991^3), tolerance = TOL)
verifier_egal("H4 avec la revalorisation légale du § 8.2 : part antérieure ; part postérieure inchangée",
              main6(un6("1982-01-01", "2022-12-31", "2034-12-31"), 1.5, legale6), c(1168.2851646882, 4790.8373511745), tolerance = TOL)
# lifecontingencies 1.6.0, R 4.3.3 (tests/contre_verification/b6/lc.R) : Axn(x = 44, n = 12), taux 0
verifier_egal("H3 : égal à lifecontingencies, Axn(x = 44, n = 12), taux 0", h3[2L], 7391.2689680931, tolerance = TOL)
verifier_egal("H3 à 1 % : durées en jours réels (voie 1, h.R) ; Axn(k = 12) de lifecontingencies, 6 883,1564650092, à 1,6e-7 près en relatif",
              main6(un6("1982-01-01", "2025-12-31", "2037-12-31"), 1.5, taux = 0.01)[2L], 6883.1553617506, tolerance = TOL)

section("capital au second décès : fin de garantie, pas et nombre d'enfants (spécification de B6, § 5.1 à § 5.3 ; #430)")
fin6 <- function(u, kappa = 1.5, table = tab6, conv = convd) {
  x <- ns$.second_deces_unite(u, table, "refus", kappa, "fin_pas", conv, A6)
  paste(x$arret, if (is.null(x$fin)) NA else format(x$fin), x$terme_non_borne)
}
b_u <- function(...) un6("1980-06-15", "2025-06-30", ...)
verifier_egal("fin : le plus petit de la fin de charge, de la durée (jour anniversaire compris) et de la veille de l'âge limite du conjoint ; sans autre terme, fin de l'âge où la table vaut 1",
              c(fin6(b_u("2034-04-11")), fin6(b_u("2034-04-11", survenance = "2024-02-10", duree = 120)), fin6(b_u("2034-04-11", age_limite = 50)),
                fin6(modifyList(b_u("2034-04-11"), list(enfants = data.frame(enfant = 1L, fin = Inf, poids = 1))))),
              c("NA 2034-04-11 FALSE", "NA 2034-02-10 FALSE", "NA 2030-06-14 FALSE", "NA 2091-06-14 TRUE"))
verifier_egal("coefficient qui porte q à 1 avant la fin de la table : la garantie finit à cet âge (100 ans, 3 x 0,4) ; coefficient 0,5 ou 0 : le dernier âge ferme la table ; table qui n'atteint pas 1 : horizon non borné, sauf autre terme",
              { u <- modifyList(b_u("2034-04-11"), list(enfants = data.frame(enfant = 1L, fin = Inf, poids = 1))); 
                ouverte <- table6(c(q6[-length(q6)], 0.5), "mortalite_conjoint_ouverte_b6")
                c(fin6(u, 3), fin6(u, 0.5), fin6(u, 0), fin6(u, table = ouverte), fin6(b_u("2034-04-11"), table = ouverte)) },
              c("NA 2081-06-14 TRUE", "NA 2091-06-14 TRUE", "NA 2091-06-14 TRUE", "horizon_non_borne NA TRUE", "NA 2034-04-11 FALSE"))
verifier_egal("règle `depassement` de conventions$limite_age : un an de plus pour l'âge limite du conjoint",
              fin6(b_u("2034-04-11", age_limite = 50), conv = modifyList(convd, list(limite_age = list(regle = "depassement")))), "NA 2031-06-14 FALSE")
verifier_egal("fin au plus à la dernière information : aucun pas, aucune loi lue",
              { x <- ns$.second_deces_unite(b_u("2025-06-30"), tab6, "refus", 1.5, "fin_pas", convd, A6); list(nrow(x$avant), nrow(x$apres), x$lecture) },
              list(0L, 0L, NULL))
verifier_egal("conjoint plus jeune que la table : hors_axes sous `refus`", fin6(un6("2015-01-01", "2025-06-30", "2034-04-11")), "hors_axes NA FALSE")
pas6 <- ns$.second_deces_unite(b_u(c("2026-01-15", "2026-03-10")), tab6, "refus", 1.5, "milieu_pas", convd, A6)
verifier_egal("pas : mois depuis l'origine de chaque partie, coupes aux derniers jours à charge ; origine un 31 : quantième absent au 1er du mois suivant ; date au milieu du pas",
              list(D(pas6$avant$fin), D(pas6$apres$fin), D(pas6$apres$date)),
              list(D(c("2025-07-30", "2025-08-30", "2025-09-30", "2025-10-30", "2025-11-30", "2025-12-30", "2025-12-31")),
                   D(c("2026-01-15", "2026-01-31", "2026-03-01", "2026-03-10")), D(c("2026-01-07", "2026-01-23", "2026-02-14", "2026-03-05"))))
enf6 <- data.frame(enfant = c(1L, 2L, 2L, 3L), fin = c(10, 5, 20, 15), poids = c(1, 0.25, 0.75, 1))
verifier_egal("nombre d'enfants : dernier jour compris ; somme par enfant, plus grande probabilité sous `global` ; aucune date : aucun nombre",
              list(ns$.nombre_enfants_charge(enf6, c(5, 6, 10, 11, 15, 16, 21), "par_enfant"),
                   ns$.nombre_enfants_charge(enf6, c(5, 6, 10, 11, 15, 16, 21), "global"), ns$.nombre_enfants_charge(enf6, numeric(0), "global")),
              list(c(3, 2.75, 2.75, 1.75, 1.75, 0.75, 0), c(1, 1, 1, 1, 1, 0.75, 0), numeric(0)))
dl6 <- function(...) data.frame(lien = "enfant", situation = NA_character_, date_naissance = D(NA), date_deces = D(NA), deces_inconnu = FALSE,
                                exclue = FALSE, d03a = FALSE, stringsAsFactors = FALSE)[1L, ]
charge6 <- function(..., conv = convd) {
  e <- dl6()
  for (x in names(list(...))) e[[x]] <- list(...)[[x]]
  r <- ns$.enfants_charge(e, D("2024-02-10"), function(s) list(arret = FALSE, etat = ns$etat_fin_charge(s, TRUE), limite = if (s %in% "scolarise") 26 else 18),
                          list(age = c(3L, 10L, 17L), probabilite = c(0.5, 0.25, 0.25)), conv, A6)
  paste(r$arret, paste(if (is.null(r$enfants)) NA else ifelse(is.finite(r$enfants$fin), format(D(r$enfants$fin)), "Inf"), collapse = ","), r$d03a, r$substituee)
}
verifier_egal("enfant : veille de l'âge limite ; études ; handicap sans fin ; décès, au plus sa veille, même sous handicap ; à naître, ou né après l'arrêté : lendemain de l'arrêté",
              c(charge6(date_naissance = D("2010-03-03")), charge6(date_naissance = D("2010-03-03"), situation = "scolarise"), charge6(situation = "handicape"),
                charge6(date_naissance = D("2010-03-03"), date_deces = D("2025-05-05")), charge6(situation = "handicape", date_deces = D("2025-05-05")),
                charge6(situation = "a_naitre"), charge6(date_naissance = D("2026-01-20")), charge6(situation = "a_naitre", date_naissance = D("2024-06-01"))),
              c("NA 2028-03-02 FALSE FALSE", "NA 2036-03-02 FALSE FALSE", "NA Inf FALSE FALSE", "NA 2025-05-04 FALSE FALSE", "NA 2025-05-04 FALSE FALSE",
                "NA 2043-12-31 FALSE TRUE", "NA 2043-12-31 FALSE TRUE", "NA 2042-05-31 FALSE FALSE"))
verifier_egal("enfant sans naissance : loi des âges imputés sous D03a, non déterminé sans hypothèse ; décédé avant la survenance : naissance non lue ; ligne exclue, décès de date inconnue, aucun enfant : non déterminé",
              c(charge6(d03a = TRUE), charge6(), charge6(date_deces = D("2023-01-01")), charge6(date_naissance = D("2010-03-03"), exclue = TRUE),
                charge6(date_naissance = D("2010-03-03"), deces_inconnu = TRUE), charge6(lien = "conjoint")),
              c("NA 2039-02-09,2032-02-09,2025-02-09 TRUE FALSE", "famille_non_determinee NA FALSE FALSE", "NA 2022-12-31 FALSE FALSE",
                rep("famille_non_determinee NA FALSE FALSE", 3L)))

section("capital au second décès : valeurs des dossiers de construite-double-effet-01 (spécification de B6, § 8.3 ; #430)")
param6 <- list(paiement_capital = "milieu_pas", structure_familiale = list(taux_conjoint = 0.6, nombre_enfants = 1.2), age_limite_enfant_majoration = 26,
               liens_conjoint_majoration = c("conjoint", "partenaire_pacs", "concubin"), ecart_age_conjoint = -4L,
               loi_age_enfant = list(age = 0:17, probabilite = rep(1 / 18, 18L)))
calcul6 <- function(v = vue6(decl = decl6), paiement = "milieu_pas", taux = "taux_tarif", kappa = 1.5, table = tab6, conv = convd, ids = NULL, p = param6, legale = legale6) {
  g <- partage6(v)
  k <- g$groupe == "en_cours" & (is.null(ids) | g$id_dossier %in% ids)
  p$paiement_capital <- paiement
  loi <- function(t) list(usage = "mortalite_conjoint_capital", table = t, hors_axes = "refus", surmortalite = list(conjoint_survivant = kappa))
  ns$.second_deces_calcul(v, ns$.unites_dossiers_conjoint(v, etats6(v)[k, ]), suivi6(v)[k, ], "deces", if (inherits(table, "table_provie")) loi(table) else lapply(table, loi), p, taux, list(apres = 0.02, avant = 0.01), legale, conv, "engagements_en_cours")
}
e1 <- calcul6(v6)
e2 <- calcul6(v6, "fin_pas", 0)
d1 <- e1$dossiers
verifier_egal("dossiers en cours, aucun arrêt ; DE12 (simultané) à 0 sans calcul ; part antérieure : 7 unités, DE4 (information à l'arrêté) et DE12 absents",
              list(d1$id_dossier, d1$arret, d1$cause_nulle, d1$id_dossier[d1$unite_avant]),
              list(paste0("DE", c(1:5, 12, 14, 15, 17)), rep(NA_character_, 9L), c(rep(NA, 5L), "simultane", rep(NA, 3L)), paste0("DE", c(1, 2, 3, 5, 14, 15, 17))))
verifier_egal("capital d'un versement et dernier jour de garantie",
              list(d1$capital, format(d1$fin)),
              list(c(120000, 48750, 99000, 77000, 88000, NA, 80000, 45000, 46750),
                   c("2034-04-11", "2033-01-07", "2025-02-09", "2040-06-05", "2086-10-09", NA, "2049-05-04", "2030-12-11", "2034-02-10")))
verifier_egal("E1, part postérieure à l'arrêté : voie 1 (tests/contre_verification/b6/v1.R, R 4.3.3), DE1, DE2, DE4, DE5, DE14, DE15, DE17",
              d1$valeur_apres[c(1, 2, 4, 5, 7, 8, 9)],
              c(5037.9969196015, 2696.2480069833, 4880.2462340938, 92656.1067124880, 16517.1350138314, 1631.1017389354, 1990.2220316538), tolerance = TOL)
verifier_egal("E1, part antérieure : DE1, DE2, DE3, DE5, DE14, DE15, DE17", d1$valeur_avant[c(1, 2, 3, 5, 7, 8, 9)],
              c(410.7902336976, 737.3400422189, 949.1645303591, 284.2567630750, 470.4264179152, 682.0301193177, 316.9336602058), tolerance = TOL)
verifier_egal("E2, part postérieure à l'arrêté (fin_pas, taux 0)", e2$dossiers$valeur_apres[c(1, 2, 4, 5, 7, 8, 9)],
              c(5290.6058081945, 2696.2480069833, 5332.3567730953, 121867.3908417966, 17426.5490167412, 1631.1017389354, 1990.2220316538), tolerance = TOL)
verifier_egal("E2, part antérieure", e2$dossiers$valeur_avant[c(1, 2, 3, 5, 7, 8, 9)],
              c(410.2887820437, 736.4238092192, 948.7832676265, 283.9006289052, 470.3636357550, 681.3254984366, 316.5359505709), tolerance = TOL)
verifier_egal("zéros exacts : DE3 (charge échue) et DE12 après l'arrêté, DE4 et DE12 avant",
              c(d1$valeur_apres[c(3, 6)], d1$valeur_avant[c(4, 6)], e2$dossiers$valeur_apres[c(3, 6)], e2$dossiers$valeur_avant[c(4, 6)]), rep(0, 8L))
verifier_egal("totaux des deux parts, E1 puis E2", c(sum(d1$valeur_apres), sum(d1$valeur_avant), sum(e2$dossiers$valeur_apres), sum(e2$dossiers$valeur_avant)),
              c(125409.0566575872, 3850.9417667893, 156234.4742174001, 3847.6215725571), tolerance = TOL)
verifier_egal("codes (naissances de DE14 ; taux du tarif de CE2 sous E1 seulement), naissance substituée (DE17), sans autre terme que la table (DE5)",
              list(d1$codes, d1$codes_apres, e2$dossiers$codes_apres, d1$id_dossier[d1$substituee], d1$id_dossier[d1$terme_non_borne]),
              list(replace(rep("", 9L), 7L, "D03a"), replace(rep("", 9L), c(2, 7, 8, 9), c("D03h", "D03a", "D03h", "D03h")), replace(rep("", 9L), 7L, "D03a"),
                   "DE17", "DE5"))
verifier_egal("statut de la part postérieure : jugement d'expert sous un coefficient autre que 1 ; sous 1, exact sauf décès simultané (DE12), hypothèse par défaut (DE14) et naissance substituée (DE17)",
              list(d1$statut_apres, calcul6(v6, taux = 0, kappa = 1)$dossiers$statut_apres),
              list(rep("jugement_expert", 9L), replace(rep("exact", 9L), c(6, 7, 9), "jugement_expert")))
verifier_egal("DE5, sans autre terme que la table : part postérieure au centime sous les coefficients 0,5, 0,9 et 1 (actuary, plan E1)",
              vapply(c(0.5, 0.9, 1), function(k) round(calcul6(v6, kappa = k, ids = "DE5")$dossiers$valeur_apres, 2), 0), c(92846.84, 92770.55, 92751.47))
sens6 <- function(...) { d <- calcul6(v6, ...)$dossiers; round(c(sum(d$valeur_apres), sum(d$valeur_avant)), 2) }
verifier_egal("sensibilités du § 8.3 au centime : coefficient 1, coefficient 2, fin_pas, taux 0",
              c(sens6(kappa = 1), sens6(kappa = 2), sens6(paiement = "fin_pas"), sens6(taux = 0)),
              c(115138.33, 2567.94, 135182.53, 5133.31, 125362.28, 3847.62, 156234.47, 3850.94))
ech6 <- e1$echeanciers
verifier("échéanciers : capital_unique et frais seuls, état conjoint_decede ; part antérieure au plus à l'arrêté, sans actualisation ; part postérieure après l'arrêté",
         { av <- do.call(rbind, ech6$avant); ap <- do.call(rbind, ech6$apres)
           all(c(av$etat, ap$etat) == "conjoint_decede") && setequal(c(av$type_flux, ap$type_flux), c("capital_unique", "frais")) &&
             all(av$date <= A6) && all(av$actualisation == 1) && all(ap$date > A6) && identical(unique(ap$cle), d1$id_dossier[d1$valeur_apres > 0]) })
# sans revalorisation légale et à taux nul, la date du décès dans le pas ne compte pas : les coupes d'un enfant ne changent pas les autres
par_enfant6 <- function(membres) {
  b <- b6
  b$famille <- b$famille[!(b$famille$id_membre %in% paste0("M", setdiff(c("N21", "N22", "N23"), membres))), ]
  x <- calcul6(vue6(b), ids = "DE2", legale = nulle6)$dossiers
  c(x$valeur_apres, x$valeur_avant) / x$capital
}
verifier_egal("versement par enfant (DE2, sans revalorisation) : chaque part est la somme de celles des trois enfants pris seuls",
              par_enfant6(c("N21", "N22", "N23")), par_enfant6("N21") + par_enfant6("N22") + par_enfant6("N23"), tolerance = 1e-12)

section("capital au second décès : arrêts, hypothèses et refus rendus (spécification de B6, § 4, § 6.3 et § 7.1 ; #430)")
dossier6 <- function(b, id, ..., decl = decl6) { d <- calcul6(vue6(b, decl), ..., ids = id)$dossiers; d }
arret6 <- function(b, id = "DE1", ...) { d <- dossier6(b, id, ...); paste(d$arret, d$cause_nulle, d$valeur_apres, d$valeur_avant) }
param_g6 <- function(b, g, nom, valeur) { k <- b$parametres$id_garantie_souscrite == g & b$parametres$parametre == nom; b$parametres$valeur[k] <- valeur; b }
sans_param6 <- function(b, g, nom) { b$parametres <- b$parametres[!(b$parametres$id_garantie_souscrite == g & b$parametres$parametre == nom), ]; b }
b_v <- b6
b_v$garanties_souscrites$date_effet[b_v$garanties_souscrites$id_garantie_souscrite == "GD1"] <- D("2024-01-01")
verifier_egal("version de la garantie décès non en vigueur au premier décès (DE1), en vigueur (DE4)",
              c(arret6(b_v), is.na(dossier6(b_v, "DE4")$arret)), c("parametre_non_determine NA NA NA", "TRUE"))
verifier_egal("aucun enfant rattaché ; deux conjoints ; aucun conjoint : famille non déterminée ; conjoint d'un lien non visé : 0",
              c(arret6({ b <- b6; b$famille <- b$famille[!(b$famille$id_membre %in% c("MN11", "MN12")), ]; b }), arret6(ajout6("conjoint")),
                arret6({ b <- b6; b$famille <- b$famille[b$famille$id_membre != "MN1C", ]; b }), arret6(lien6("concubin"))),
              c(rep("famille_non_determinee NA NA NA", 3L), "NA non_vise 0 0"))
verifier_egal("lien non visé : 0, exact sous un coefficient 1 (seul le décès simultané est un jugement)",
              dossier6(lien6("concubin"), "DE1", kappa = 1, taux = 0)$statut_apres, "exact")
b_ref <- list(param_g6(b6, "GE1", "age_limite", -1), param_g6(b6, "GE1", "age_limite_etudes", -1))
verifier_egal("age_limite ou age_limite_etudes refusé (négatif) : paramètre non déterminé, sans erreur ; age_limite_etudes n'est lu que pour un enfant en études (DE4, non DE1)",
              list(vapply(b_ref, function(b) ns$parametre_vue(vue6(b), "age_limite", "GE1")$refuse || ns$parametre_vue(vue6(b), "age_limite_etudes", "GE1")$refuse, NA),
                   arret6(b_ref[[1L]]), arret6(b_ref[[2L]], "DE4"), dossier6(b_ref[[2L]], "DE1")$arret),
              list(c(TRUE, TRUE), "parametre_non_determine NA NA NA", "parametre_non_determine NA NA NA", NA_character_))
verifier_egal("priorité des motifs : paramètre avant famille",
              { b <- b_v; b$famille <- b$famille[!(b$famille$id_membre %in% c("MN11", "MN12")), ]; arret6(b) }, "parametre_non_determine NA NA NA")
verifier_egal("DE14 sans hypothèse D03a : famille non déterminée",
              { d <- decl6; d$hypotheses <- d$hypotheses[d$hypotheses$motif != "D03a", ]; arret6(b6, "DE14", decl = d) }, "famille_non_determinee NA NA NA")
verifier_egal("taux du tarif manquant sans hypothèse D03h : aucune valeur sous taux_tarif, aucun arrêt, signalé ; taux déclaré : valeur inchangée",
              { d <- decl6; d$hypotheses <- d$hypotheses[d$hypotheses$motif != "D03h", ]; x <- dossier6(b6, "DE2", decl = d)
                list(x$arret, x$valeur_apres, x$d03h_manquant, dossier6(b6, "DE2", decl = d, taux = 0)$valeur_apres) },
              list(NA_character_, NA_real_, TRUE, e2$dossiers$valeur_apres[2L]))
par_sexe6 <- list(F = tab6, M = table6(pmin(1, 2 * q6), "mortalite_conjoint_double_b6"))
sexe6 <- b6$famille$sexe[match(paste0("MN", c(1, 2), "C"), b6$famille$id_membre)]
verifier_egal("table par sexe du conjoint : DE1 et DE2, conjoints de sexes différents ; coefficient 1,5 sous F, 3 sous M (table double)",
              { x <- calcul6(v6, table = par_sexe6, ids = c("DE1", "DE2"))$dossiers$valeur_apres
                attendu <- c(F = 1.5, M = 3)[sexe6]
                c(length(unique(sexe6)) == 2L, isTRUE(all.equal(x, c(calcul6(v6, kappa = attendu[[1L]], ids = "DE1")$dossiers$valeur_apres,
                                                                    calcul6(v6, kappa = attendu[[2L]], ids = "DE2")$dossiers$valeur_apres), tolerance = 1e-12))) },
              c(TRUE, TRUE))
b_s <- poser6(b6, "famille", "id_membre", "MN1C", "sexe", NA_character_)
verifier_egal("sexe du conjoint manquant : non lu sous une table unique ; sous une table par sexe, refus différé, ou D03b",
              { x <- function(...) { d <- dossier6(b_s, "DE1", ...); paste(d$arret, d$refus_d03b, d$codes) }
                d <- decl6; d$hypotheses <- rbind(d$hypotheses, hyp6("D03b", "conjoint=oppose_assure"))
                c(x(), x(table = par_sexe6), x(table = par_sexe6, decl = d)) },
              c("NA NA ", "NA declaration_manquante ", "NA NA D03b"))
b_sal <- poser6(b6, "affiliations", "id_affiliation", "AF1", "salaire_reference", NA_real_)
verifier_egal("salaire manquant : assiette non déterminée ; sous D03c, salaire du collège et code",
              { d <- decl6; d$hypotheses <- rbind(d$hypotheses, hyp6("D03c", "ensemble=50000")); x <- dossier6(b_sal, "DE1", decl = d)
                list(arret6(b_sal), x$arret, x$capital, x$codes) },
              list("assiette_non_determinee NA NA NA", NA_character_, 150000, "D03c"))
verifier_egal("dossier non instruit, famille connue (conjoint et enfant) : capital du dossier instruit, jugement d'expert (#447)",
              { x <- calcul6(vue6(poser6(b6, "sinistres", "id_sinistre", "SN1", "date_instruction", D(NA))), kappa = 1, ids = "DE1", taux = 0)$dossiers
                list(x$capital, x$structure, x$statut_apres) },
              list(120000, TRUE, "jugement_expert"), tolerance = TOL)
verifier_egal("aucun dossier : zéro ligne, mêmes colonnes et mêmes types",
              { x <- calcul6(v_vide); list(vapply(x$dossiers, class, ""), nrow(x$dossiers)) }, list(vapply(d1, class, ""), 0L))
corps6 <- lapply(c(".capital_second_deces", ".enfants_charge", ".nombre_enfants_charge", ".mortalite_second_deces", ".pas_second_deces",
                   ".second_deces_unite", ".valoriser_second_deces", ".second_deces_calcul", ".version_capital", ".engagement_conjoint",
                   ".lectures_second_deces", ".indicateurs_second_deces", ".enfants_non_rattaches", ".indicateurs_dossiers_potentiels",
                   ".unites_conjoint", ".population_capital_conjoint", ".fin_second_deces", ".fins_second_deces", ".capitaux_second_deces",
                   ".indicateurs_capitaux_conjoint", ".famille_second_deces", ".naissance_second_deces", ".revalorisation_contrat",
                   ".unites_dossiers_conjoint", "probabilite_ouverture_conjoint"), function(f) body(get(f, envir = ns)))
chaines6 <- function(x) if (is.character(x)) x else if (is.call(x) || is.pairlist(x)) unlist(lapply(as.list(x), chaines6))
verifier("aucun nom de garantie dans la méthode ; vap_rente() et garantie_plusieurs_beneficiaires() non appelés ; valeur_actuelle_probable() une seule fois",
         { noms <- unlist(lapply(corps6, all.names)); textes <- unlist(lapply(corps6, chaines6))
           # « deces » : nature du sinistre du conjoint (.lectures_second_deces()), non la garantie
           textes <- textes[-match("deces", textes)]
           "conjoint_decede" %in% textes && !any(c("vap_rente", "garantie_plusieurs_beneficiaires") %in% noms) &&
             sum(noms == "valeur_actuelle_probable") == 1L && !any(ns$catalogue_garanties()$garanties$code_garantie %in% textes) && !("double_effet" %in% textes) })

section("capital au second décès : unités sans dossier (spécification de B6b, § 3, § 4, § 9.2 et § 10.3 ; #445)")
# Une seule base : DE18, dossier ouvert sur SN18 à l'instruction ; CE4, copie de CE2 en cours, second contrat ; famille
# complète de SN19, non instruit ; CE9, contrat d'essai du § 10.3 (100 000, 24 mois, 18 ans), et SN21, décès à l'arrêté
# de AN21, de sexe inconnu, sans famille ; naissance de AN12 inconnue.
b_445 <- local({
  b <- b6
  copier <- function(b, de, vers) {
    x <- b$contrats[b$contrats$id_contrat == paste0("CE", de), ]
    x$id_contrat <- paste0("CE", vers); x$date_fin <- x$date_saisie_fin <- D(NA); x$motif_fin <- NA_character_
    b$contrats <- rbind(b$contrats, x)
    for (g in c("GD", "GE")) for (t in c("garanties_souscrites", "parametres")) {
      y <- b[[t]][b[[t]]$id_garantie_souscrite == paste0(g, de), ]
      y$id_garantie_souscrite <- paste0(g, vers)
      if (t == "garanties_souscrites") y$id_contrat <- x$id_contrat
      b[[t]] <- rbind(b[[t]], y)
    }
    b
  }
  b <- copier(copier(b, 2, 4), 1, 9)
  b$parametres <- rbind(b$parametres[!(b$parametres$id_garantie_souscrite %in% c("GD9", "GE9")), ],
                        b2_tab("parametres", id_garantie_souscrite = c("GD9", rep("GE9", 4L)),
                               parametre = c("capital_forfaitaire", "taux_capital", "age_limite", "duree_garantie_mois", "taux_revalorisation"),
                               valeur = c(100000, 1, 18, 24, 0)))
  b$assures$date_naissance[b$assures$id_assure == "AN12"] <- D(NA)
  b$assures <- rbind(b$assures, b2_tab("assures", id_assure = "AN21", sexe = NA_character_, date_naissance = D("1984-01-01")))
  x <- b$affiliations[b$affiliations$id_assure == "AN19", ]
  b$affiliations <- rbind(b$affiliations, transform(x, id_affiliation = "AFX19", id_contrat = "CE4"),
                          transform(x, id_affiliation = "AF21", id_assure = "AN21", id_contrat = "CE9"))
  x <- b$sinistres[b$sinistres$id_sinistre == "SN19", ]
  x$id_sinistre <- "SN21"; x$id_assure <- "AN21"; x$date_survenance <- x$date_declaration <- x$date_saisie <- A6
  b$sinistres <- rbind(b$sinistres, x)
  x <- b$dossiers[b$dossiers$id_dossier == "DE1", ]
  b$dossiers <- rbind(b$dossiers, transform(x, id_dossier = "DE18", id_sinistre = "SN18", date_ouverture = D("2025-05-05")))
  x <- b$famille[b$famille$id_membre %in% c("MN18C", "MN181"), ]
  x$id_membre <- sub("MN18", "MN19", x$id_membre); x$id_assure <- "AN19"; x$id_sinistre <- "SN19"
  x$date_naissance <- D(c("1980-04-24", "2015-01-01"))[match(x$lien, c("conjoint", "enfant"))]; x$date_saisie <- D("2025-12-20")
  b$famille <- rbind(b$famille, x)
  b
})
v_445 <- vue6(b_445)
# unités `sinistre` sous la version `version` : clé composite, survenance du sinistre
u_445 <- function(sinistre, version = "GE1", inconnue = TRUE, instruit = !inconnue, cle = ns$identifiant_composite(list(sinistre, version))) {
  data.frame(id_dossier = cle, id_sinistre = sinistre, instruit = instruit, version = version,
             survenance = b_445$sinistres$date_survenance[match(sinistre, b_445$sinistres$id_sinistre)], famille_inconnue = inconnue, stringsAsFactors = FALSE)
}
ouverture_445 <- function(m = 1.5, situation = "scolarise", sexe = "oppose_assure") list(nombre_enfants = m, situation_enfant = situation, sexe_conjoint = sexe)
suivi_445 <- function(u) { s <- ns$suivi_conjoint_a_date(v_445, "engagement", u); utils::tail(s, nrow(u)) }
val_445 <- function(u, ouverture = ouverture_445(), paiement = "milieu_pas", taux = "taux_tarif", kappa = 1.5, table = tab6, p = param6, frais = c(0.02, 0.01), suivi = suivi_445(u)) {
  p$paiement_capital <- paiement
  loi <- function(t) list(usage = "mortalite_conjoint_capital", table = t, hors_axes = "refus", surmortalite = list(conjoint_survivant = kappa))
  ns$.second_deces_calcul(v_445, u, suivi, "deces", if (inherits(table, "table_provie")) loi(table) else lapply(table, loi), p, taux,
                          list(apres = frais[1L], avant = frais[2L]), legale6, convd, "engagements_en_cours", ouverture)
}
deux_445 <- function(...) { d <- val_445(...)$dossiers; c(d$valeur_apres, d$valeur_avant) }
pi1_445 <- list(age_min = c(0L, 40L, 50L, 60L), F = c(0.30, 0.55, 0.35, 0.05), M = c(0.30, 0.60, 0.45, 0.10))
pi2_445 <- list(age_min = 0L, F = 0.6, M = 0.6)
pi_445 <- function(sinistre, probabilite = pi1_445) {
  ns$probabilite_ouverture_conjoint(v_445, sinistre, b_445$sinistres$date_survenance[match(sinistre, b_445$sinistres$id_sinistre)], probabilite, "revolu")
}
u3_445 <- rbind(u_445("SN18", inconnue = FALSE), u_445("SN19"), u_445("SN19", "GE4"))
x1_445 <- val_445(u3_445)$dossiers
x2_445 <- val_445(u3_445, paiement = "fin_pas", taux = 0)$dossiers
verifier_egal("unités SN18|GE1 (famille connue), SN19|GE1 et SN19|GE4 (famille inconnue, second contrat) : clé, aucun arrêt, capital, fin de garantie (§ 9.2)",
              list(x1_445$id_dossier, x1_445$arret, x1_445$capital, format(x1_445$fin), x1_445$codes, x1_445$structure),
              list(c("SN18|GE1", "SN19|GE1", "SN19|GE4"), rep(NA_character_, 3L), c(82500, 86250, 43125), c("2036-08-07", "2051-10-19", "2034-04-23"), rep("", 3L),
                   c(FALSE, TRUE, TRUE)))
verifier_egal("E1, parts postérieure et antérieure, avant poids : voie 1 (tests/contre_verification/b6b/v1.R, R 4.3.3 ; § 9.2)",
              list(x1_445$valeur_apres, x1_445$valeur_avant),
              list(c(4191.2022760377, 13756.1042363990, 2485.8487489797), c(207.6187775764, 64.7513439343, 48.5635079507)), tolerance = TOL)
verifier_egal("E2, parts postérieure et antérieure, avant poids (même voie)", list(x2_445$valeur_apres, x2_445$valeur_avant),
              list(c(4459.3261328257, 15536.7106886786, 2485.8487489797), c(207.3602422581, 64.6767623380, 48.5075717535)), tolerance = TOL)
verifier_egal("E1, mêmes unités en ordre inverse, famille connue en dernier, SN19 tenu pour instruit : mêmes capitaux et mêmes parts (§ 9.2)",
              { d <- val_445(transform(u3_445[3:1, ], instruit = TRUE))$dossiers; list(d$id_dossier, d$capital, d$valeur_apres, d$valeur_avant) },
              list(c("SN19|GE4", "SN19|GE1", "SN18|GE1"), c(43125, 86250, 82500), c(2485.8487489797, 13756.1042363990, 4191.2022760377),
                   c(48.5635079507, 64.7513439343, 207.6187775764)), tolerance = TOL)
verifier_egal("poids 0,60 de SN19 (homme de 41 ans ; taux global sous E2) x parts (§ 9.2) ; second contrat, somme",
              c(pi_445("SN19") * c(x1_445$valeur_apres[2L], x1_445$valeur_avant[2L]), pi_445("SN19", pi2_445) * c(x2_445$valeur_apres[2L], x2_445$valeur_avant[2L]),
                pi_445("SN19") * (x1_445$valeur_apres[3L] + x1_445$valeur_avant[3L])),
              c(8253.6625418394, 38.8508063606, 9322.0264132071, 38.8060574028, 1520.6473541582), tolerance = TOL)
verifier_egal("SN18 : l'unité vaut le dossier DE18 ouvert à l'instruction, toutes colonnes, E1 et E2 ; somme des deux parts, 4 398,82 et 4 666,69",
              { s <- suivi6(v_445); k <- s$id_dossier == "DE18"
                d <- ns$.unites_dossiers_conjoint(v_445, etats6(v_445)[k, ])
                y <- list(val_445(d, NULL, suivi = s[k, ])$dossiers, val_445(d, NULL, "fin_pas", 0, suivi = s[k, ])$dossiers)
                sans_cle <- function(x) { x$id_dossier <- NULL; rownames(x) <- NULL; x }
                list(identical(lapply(y, sans_cle), lapply(list(x1_445[1L, ], x2_445[1L, ]), sans_cle)), vapply(y, function(x) round(x$valeur_apres + x$valeur_avant, 2), 0)) },
              list(TRUE, c(4398.82, 4666.69)))
verifier_egal("échéancier d'une unité : clé composite, somme des valeurs actuelles égale à la part",
              { e <- val_445(u3_445[2L, ])$echeanciers; list(unique(c(e$apres[[1L]]$cle, e$avant[[1L]]$cle)), c(sum(e$apres[[1L]]$valeur_actuelle), sum(e$avant[[1L]]$valeur_actuelle))) },
              list("SN19|GE1", c(13756.1042363990, 64.7513439343)), tolerance = TOL)
verifier_egal("famille complète avant l'instruction (SN19) : majorations de la famille réelle (§ 3.1)",
              { d <- val_445(u_445("SN19", inconnue = FALSE))$dossiers; c(d$capital, d$valeur_apres, d$valeur_avant) }, c(82500, 3353.9233711253, 61.9360681110), tolerance = TOL)
verifier_egal("sensibilités de SN19 au centime, E1 (§ 9.3) : enfant non scolarisé ; 1 et 2 enfants",
              round(0.6 * vapply(list(ouverture_445(situation = "autre"), ouverture_445(1), ouverture_445(2)), function(o) sum(deux_445(u_445("SN19"), o)), 0), 2),
              c(3446.31, 7931.97, 8653.06))
o_445 <- function(ages, poids) {
  0.6 * deux_445(u_445("SN21", "GE9"), ouverture_445(situation = "autre"), "fin_pas", 0, frais = c(0, 0), p = modifyList(param6, list(loi_age_enfant = list(age = ages, probabilite = poids))))
}
verifier_egal("O1, enfant de 0 an ; O2, enfant de 0 ou 17 ans : recalculés à la main (§ 10.3) ; part antérieure nulle, décès à l'arrêté",
              c(o_445(0L, 1), o_445(c(0L, 17L), c(0.5, 0.5))),
              c(0.6 * 1e5 * (1 - 0.99625^2), 0, 0.6 * 1e5 * (0.5 * 0.00375 * 364 / 365 + 0.5 * (1 - 0.99625^2)), 0), tolerance = TOL)
verifier_egal("famille inconnue : ni la dernière information, ni la cause, ni le décès simultané du suivi ne sont lus (une famille partielle n'est pas probante)",
              { s <- suivi_445(u_445("SN19"))
                c(deux_445(u_445("SN19"), suivi = transform(s, date_derniere_information = D("2025-12-01"), cause_conjoint = "non_vise", simultane = TRUE)),
                  deux_445(u_445("SN19"), suivi = transform(s, cause_conjoint = "non_determine"))) },
              rep(c(13756.1042363990, 64.7513439343), 2L), tolerance = TOL)
verifier_egal("statut sous un coefficient 1 et un taux 0 : exact pour une famille connue, jugement d'expert pour une famille inconnue, capital forfaitaire compris (SN21)",
              { d <- val_445(rbind(u3_445, u_445("SN21", "GE9")), kappa = 1, taux = 0)$dossiers; list(d$statut_apres, d$structure[4L]) },
              list(c("exact", rep("jugement_expert", 3L)), FALSE))
verifier_egal("table par sexe : conjoint fictif de sexe opposé (F, coefficient 1,5), identique ou déclaré M (table double, coefficient 3)",
              vapply(c("oppose_assure", "F", "identique_assure", "M"), function(s) deux_445(u_445("SN19"), ouverture_445(sexe = s), table = par_sexe6)[1L], 0, USE.NAMES = FALSE),
              rep(c(13756.1042363990, deux_445(u_445("SN19"), kappa = 3)[1L]), each = 2L), tolerance = TOL)
verifier_egal("famille inconnue, arrêts : naissance de l'assuré inconnue ; conjoint fictif né après la survenance ; sexe de l'assuré lu et inconnu. Famille tenue pour connue, sans ligne : non déterminée",
              c(val_445(u_445("SN12"))$dossiers$arret, val_445(u_445("SN19"), p = modifyList(param6, list(ecart_age_conjoint = 60L)))$dossiers$arret,
                val_445(u_445("SN21", "GE9"), table = par_sexe6)$dossiers$arret, val_445(u_445("SN21", "GE9", inconnue = FALSE))$dossiers$arret),
              rep("famille_non_determinee", 4L))
verifier_egal("suivi : les unités suivent les dossiers, dont aucune ligne ne change",
              { u <- rbind(u3_445, u_445(c("SN6", "SN1"), "GE4")); s <- ns$suivi_conjoint_a_date(v_445, "engagement", u); n <- nrow(s) - nrow(u)
                list(identical(s[seq_len(n), ], suivi6(v_445)), s$id_dossier[-seq_len(n)]) }, list(TRUE, c(u3_445$id_dossier, "SN6|GE4", "SN1|GE4")))
verifier_egal("suivi d'une unité : instruction (SN18) ; second décès lu du dossier d'un autre contrat (SN6) ; mise à jour propre à un autre dossier non lue (SN1) ; clé égale à l'identifiant d'un dossier (DE6), sans effet",
              { s <- suivi_445(rbind(u_445("SN18"), u_445(c("SN6", "SN1"), "GE4"), u_445("SN18", cle = "DE6")))
                paste(s$id_dossier, s$id_membre, format(s$date_derniere_information), s$source_derniere_information, format(s$date_second_deces), s$source_second_deces) },
              c("SN18|GE1 MN18C 2025-05-05 date_instruction NA NA", "SN6|GE4 MN6C 2022-12-01 date_instruction 2025-03-20 autre_dossier",
                "SN1|GE4 MN1C 2023-05-02 date_instruction NA NA", "DE6 MN18C 2025-05-05 date_instruction NA NA"))
verifier_egal("probabilité d'ouverture : âge et sexe de l'assuré décédé, borne de tranche comprise ; sexe ou naissance inconnus : NA, sauf taux global",
              list(pi_445(c("SN1", "SN2", "SN5", "SN4", "SN12", "SN21")), pi_445(c("SN2", "SN12", "SN21"), pi2_445),
                   ns$probabilite_ouverture_conjoint(v_445, rep("SN19", 2L), D(c("2024-04-23", "2024-04-24")), pi1_445, "revolu"),
                   ns$probabilite_ouverture_conjoint(v_445, character(0), D(character(0)), pi1_445, "revolu")),
              list(c(0.60, 0.55, 0.45, 0.30, NA, NA), rep(0.6, 3L), c(0.30, 0.60), numeric(0)))

section("double effet : postes de la garantie par calculer_provisions() (spécification de B6, § 6, § 7 et § 8 ; #430)")
P1_6 <- "engagements_en_cours"
P2_6 <- "seconds_deces_non_connus"
P3_6 <- "capitaux_dus"
# dossiers à ouvrir (#445) : second décès après l'arrêté, puis jusqu'à lui
P4_6 <- "dossiers_a_ouvrir"
P5_6 <- "dossiers_a_ouvrir_seconds_deces"
tb6 <- b6_tables()
par_id6 <- function(t) stats::setNames(unname(t), vapply(t, function(x) x$identifiant, ""))
plan6 <- function(nom = "double_effet_construit") b6_plan_double_effet(nom, A6, tb6)
# plan modifié par `f`, base `b`
calc6 <- function(b = b6, f = identity, nom = "double_effet_construit", tables = tb6) calculer_provisions(b, f(plan6(nom)), par_id6(tables))
cel6 <- function(r, poste, col = "montant") r$provisions[[col]][r$provisions$garantie == "double_effet" & r$provisions$poste == poste]
dos_p6 <- function(r, poste) r$dossiers[r$dossiers$garantie == "double_effet" & r$dossiers$poste == poste, ]
ind6 <- function(r, regle, poste = P1_6) { x <- r$indicateurs[r$indicateurs$regle == regle & r$indicateurs$poste == poste, ]; rownames(x) <- NULL; x }
hyp_p6 <- function(motif, valeur) function(p) {
  p$donnees$hypotheses <- c(Filter(function(h) h$motif != motif, p$donnees$hypotheses),
                            if (!is.null(valeur)) lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = "tous", valeur = valeur)))
  p
}
refus6 <- function(expr) tryCatch({ expr; "aucun" }, refus_provie = function(e) c(e$motif, e$attendu, e$identifiants)[!is.na(c(e$motif, e$attendu, e$identifiants))],
                                  error = function(e) conditionMessage(e))
r1 <- calc6()
r2 <- calc6(nom = "double_effet_construit_alternative")
verifier_egal("E1 et E2 : montants des trois postes des dossiers (§ 8.3), des deux postes des dossiers à ouvrir, des tardifs et total de la garantie (spécification de B6b, § 9.3 ; #445, #446)",
              { f <- function(r) vapply(c(P1_6, P2_6, P3_6, P4_6, P5_6, "tardifs", "total"), function(p) cel6(r, p), 0, USE.NAMES = FALSE); c(f(r1), f(r2)) },
              c(125409.0566575872, 3850.9417667893, 536018.3059084730, 12444.8648178771, 246.4695839369, 1223.7759941887, 679193.4147288522,
                156234.4742174001, 3847.6215725571, 537119.7133863671, 9322.0264132071, 38.8060574028, 0, 706562.6416469342), tolerance = TOL)
verifier_egal("E1 : provisions, 9 et 7 unités, 17 unités distinctes au total avec les 6 capitaux dus et les 2 unités sans dossier, statuts ; DE9 et DE10 absents, dossiers des capitaux dus absents",
              list(cel6(r1, P1_6, "provision"), cel6(r1, P2_6, "provision"), c(cel6(r1, P1_6, "nombre_dossiers"), cel6(r1, P2_6, "nombre_dossiers"), cel6(r1, "total", "nombre_dossiers")),
                   unique(r1$provisions$statut_resultat), dos_p6(r1, P1_6)$id_dossier, dos_p6(r1, P2_6)$id_dossier),
              list("provision_mathematique_vie", "psap_vie", c(9L, 7L, 17L), "jugement_expert", paste0("DE", c(1, 12, 14, 15, 17, 2, 3, 4, 5)),
                   paste0("DE", c(1, 14, 15, 17, 2, 3, 5))))
verifier_egal("E1, par dossier : les deux postes rendent les deux parts de .second_deces_calcul()",
              list(dos_p6(r1, P1_6)$montant, dos_p6(r1, P2_6)$montant),
              list(d1$valeur_apres[match(dos_p6(r1, P1_6)$id_dossier, d1$id_dossier)], d1$valeur_avant[match(dos_p6(r1, P2_6)$id_dossier, d1$id_dossier)]))
verifier_egal("hypothèses par défaut : D03h au premier poste seul, D03a, D07c (DE3, sous `regle`)",
              lapply(c(P1_6, P2_6), function(p) { x <- dos_p6(r1, p); stats::setNames(x$hypotheses_defaut, x$id_dossier)[nzchar(x$hypotheses_defaut)] }),
              list(c(DE14 = "D03a", DE15 = "D03h", DE17 = "D03h", DE2 = "D03h", DE3 = "D07c"), c(DE14 = "D03a", DE3 = "D07c")))
verifier_egal("dossier échu DE3 : 0 au premier poste, conservé au second ; même montant sous D07c `signalement`, sans code",
              { r <- calc6(f = hyp_p6("D07c", "signalement")); x <- dos_p6(r, P2_6)
                list(dos_p6(r1, P1_6)$montant[7L], x$montant, x$hypotheses_defaut[x$id_dossier == "DE3"], cel6(r, P1_6)) },
              list(0, dos_p6(r1, P2_6)$montant, "", cel6(r1, P1_6)))
verifier_egal("échéanciers restitués : DE2, DE3 et DE15 ; DE3 au second poste seul", 
              { x <- unique(r1$echeanciers[c("cle", "poste")]); x <- x[order(x$cle, x$poste, method = "radix"), ]; paste(x$cle, x$poste) },
              c(paste("DE15", c(P1_6, P2_6)), paste("DE2", c(P1_6, P2_6)), paste("DE3", P2_6)))
verifier_egal("fiche : tables lues par les deux postes",
              { x <- r1$fiche$parametres_retenus$tables; paste(x$usage, x$garantie) }, c("mortalite_conjoint_capital double_effet", "serie_tme double_effet"))

section("double effet : indicateurs des deux postes (spécification de B6, § 7.3 ; #430)")
verifier_egal("E1 : lignes de chaque poste, dans l'ordre du § 7.3",
              lapply(c(P1_6, P2_6), function(p) r1$indicateurs$regle[r1$indicateurs$poste == p]),
              list(c(rep("tarif_vie", 3L), rep("A132_1", 6L), "mortalite_corrigee", rep("contrat_resilie", 3L), "terme_non_borne", "remariage_ignore",
                     "deces_simultane_non_reconnu", "double_effet_limites"), c(rep("R132_3_1", 3L), rep("contrat_resilie", 3L))))
verifier_egal("contrat_resilie : N2, N15, N17 ; sommes du § 8.3 au centime dans les deux postes",
              list(ind6(r1, "contrat_resilie")$detail, round(c(sum(ind6(r1, "contrat_resilie")$valeur_retenue), sum(ind6(r1, "contrat_resilie", P2_6)$valeur_retenue)), 2)),
              list(paste0("id_dossier=DE", c(15, 17, 2), ";id_contrat=CE2;date_fin=2025-06-30"), c(6317.57, 1736.30)))
verifier_egal("coefficient, terme non borné, remariage, décès simultané, limites",
              lapply(c("mortalite_corrigee", "terme_non_borne", "remariage_ignore", "deces_simultane_non_reconnu", "double_effet_limites"),
                     function(x) { l <- ind6(r1, x); list(round(l$valeur_retenue, 2), l$depassement, l$detail) }),
              list(list(1.5, NA, "usage=mortalite_conjoint_capital;identifiant=mortalite_conjoint_fictive_b6"), list(92656.11, NA, "id_dossier=DE5"),
                   list(4, NA, "remariage=ignore"), list(0, NA, "id_dossier=DE12"),
                   list(NA_real_, NA, "maintien;victimes_non_declarees;deces_enfant_ignore;clause_simultane_absente;clause_resiliation_absente;iad_conjoint;deces_simultanes")))
verifier("R132_3_1 : 2023 à 2025, mention du départ au second décès pour une institution de prévoyance ; absente pour une société d'assurance ; A132_1 : mention pour une mutuelle",
         { org <- function(o) calc6(poser6(b6, "extraction", "devise", "EUR", "type_organisme", o)); s <- org("societe_assurance"); m <- org("mutuelle")
           mention <- ";depart_second_deces_par_interpretation"
           x <- ind6(r1, "R132_3_1", P2_6)$detail
           all(endsWith(x, mention)) && identical(substr(x, 1L, 10L), paste0("annee=", 2023:2025)) && !any(grepl(mention, ind6(s, "R132_3_1", P2_6)$detail, fixed = TRUE)) &&
             all(endsWith(ind6(m, "R132_3_1", P2_6)$detail, mention)) && all(grepl("mutuelle_par_interpretation", ind6(m, "A132_1")$detail, fixed = TRUE)) })
b_nd <- poser6(b6, "famille", "id_membre", "MN181", "date_naissance", D(NA))
E2_6 <- "double_effet_construit_alternative"
verifier_egal("dossiers_potentiels : réduits à ce que le poste ne valorise pas (#445) : E2, D14 `signalement`, SN18 seul ; enfant de SN18 sans naissance, verdict de D14 inconnu : cause dossier_non_ouvert_indetermine ; E1, D14 `regle` : aucune ligne",
              lapply(list(r2, calc6(b_nd, nom = E2_6), r1), function(r) { x <- ind6(r, "dossiers_potentiels", P4_6); list(x$valeur_retenue, x$depassement, x$detail) }),
              list(list(1, TRUE, "cause=dossier_non_ouvert;non_valorises"), list(1, TRUE, "cause=dossier_non_ouvert_indetermine;non_valorises"), list(numeric(0), logical(0), character(0))))
# décès non instruit sans dossier deces : aucune version à lire sur un dossier (listes de versions vides)
r_19 <- calc6(avec6(function(b) { b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DD19", ]; b }))
verifier_egal("SN19 sans dossier deces, seul sinistre d'instruction inconnue : montants inchangés dans les cinq postes ; ligne ouverture_sans_dossier_deces, 1 unité (§ 8.6)",
              c(vapply(c(P1_6, P2_6, P4_6, P5_6), function(p) cel6(r_19, p), 0, USE.NAMES = FALSE), ind6(r_19, "ouverture_sans_dossier_deces", P4_6)$valeur_retenue, nrow(ind6(r1, "ouverture_sans_dossier_deces", P4_6))),
              c(125409.0566575872, 3850.9417667893, 12444.8648178771, 246.4695839369, 1, 0), tolerance = TOL)
# SN18 (dossier non ouvert) sur un contrat propre CE1bis, exclu pour engagement par D02a : la version de la
# garantie n'est pas une unité ; un dossier double effet reste un dossier du sinistre
b_xv <- avec6(function(b) {
  for (t in c("contrats", "garanties_souscrites", "parametres")) {
    x <- b[[t]]
    y <- x[if (t == "parametres") x$id_garantie_souscrite %in% c("GD1", "GE1") else x$id_contrat == "CE1", ]
    for (c1 in intersect(c("id_contrat", "id_garantie_souscrite"), names(y))) y[[c1]] <- paste0(y[[c1]], "bis")
    b[[t]] <- rbind(x, y)
  }
  b$affiliations$id_contrat[b$affiliations$id_assure == "AN18"] <- "CE1bis"
  b$dossiers$id_garantie_souscrite[b$dossiers$id_dossier == "DD18"] <- "GD1bis"
  b
})
unites6 <- function(v, p = canoniser_plan(plan6(E2_6))) ns$.unites_sans_dossier(v, p, catalogue_garanties(), "double_effet")$unites
potentiels6 <- function(v) ns$.indicateurs_dossiers_potentiels(unites6(v), "double_effet", P4_6)$detail
verdict18 <- function(v, ...) { x <- ns$verdict_dossier_rente_non_ouvert(v, "double_effet", ...); x$verdict[x$id_sinistre == "SN18"] }
exclure_ct6 <- function(v, famille = "engagement") { v$exclu[[famille]]$contrats[ns$valeurs_vue(v, "contrats", "id_contrat") == "CE1bis"] <- TRUE; v }
v_xv <- vue6(b_xv)
verifier_egal("dossiers_potentiels, D14 `signalement` : version à couverture exclue pour engagement, aucune unité SN18 ; exclue pour une autre famille : comptée ; verdict sans famille et vue d'origine inchangés",
              list(potentiels6(v_xv), potentiels6(exclure_ct6(v_xv)), potentiels6(exclure_ct6(v_xv, "triangle")), verdict18(exclure_ct6(v_xv)),
                   verdict18(exclure_ct6(v_xv), "engagement"), verdict18(v_xv, "engagement"), all(v_xv$ctx$retenu$garanties_souscrites)),
              { non_ouvert <- "cause=dossier_non_ouvert;non_valorises"; list(non_ouvert, character(0), non_ouvert, TRUE, FALSE, TRUE, TRUE) })
verifier_egal("dossiers_potentiels : enfant de SN18 sans naissance (verdict inconnu), version exclue pour engagement : aucune ligne dossier_non_ouvert_indetermine",
              { v <- vue6(poser6(b_xv, "famille", "id_membre", "MN181", "date_naissance", D(NA))); list(potentiels6(v), potentiels6(exclure_ct6(v))) },
              list("cause=dossier_non_ouvert_indetermine;non_valorises", character(0)))
v_d02a <- vue6(poser6(poser6(b_xv, "contrats", "id_contrat", "CE1bis", "date_fin", D("2010-01-01")), "contrats", "id_contrat", "CE1bis",
                      "date_saisie_fin", D("2025-01-01")),
               c(decl6, list(exclusions = data.frame(motif = "D02a", famille = ns$FAMILLES_CALCUL, action = "exclure", stringsAsFactors = FALSE))))
verifier_egal("même version, contrat exclu par la déclaration D02a `exclure` : SN18 non compté",
              list(ns$garanties_couverture_exclue(v_d02a, "engagement"), verdict18(v_d02a), potentiels6(v_d02a)),
              list(c("GD1bis", "GE1bis"), TRUE, character(0)))
# SN19 (non instruit) couvert par CE1 et sa copie CE8, ou par deux copies de CE1 (#439 ; spécification de B6b, § 8.2) :
# versions de couverture exclue écartées avant le décompte ; `dossier` : DD19 gardé (version lue sur le dossier deces)
b_439 <- function(contrats, fin = character(0), dossier = FALSE) avec6(function(b) {
  for (ct in setdiff(contrats, "CE1")) {
    for (t in c("contrats", "garanties_souscrites", "parametres")) {
      x <- b[[t]]
      y <- x[if (t == "parametres") x$id_garantie_souscrite %in% c("GD1", "GE1") else x$id_contrat == "CE1", ]
      if (t != "parametres") y$id_contrat <- ct
      if (t != "contrats") y$id_garantie_souscrite <- paste(y$id_garantie_souscrite, ct, sep = "_")
      if (t == "contrats" && ct %in% fin) y[, c("date_fin", "motif_fin", "date_saisie_fin")] <- list(D("2010-01-01"), "resiliation_adherent", D("2025-01-01"))
      b[[t]] <- rbind(x, y)
    }
  }
  k <- which(b$affiliations$id_assure == "AN19")
  x <- b$affiliations[rep(k, length(contrats)), ]
  x$id_contrat <- contrats
  x$id_affiliation <- paste(x$id_affiliation, contrats, sep = "_")
  b$affiliations <- rbind(b$affiliations[-k, ], x)
  if (!dossier) b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DD19", ]
  b
})
d02a_439 <- function(p) { p$donnees$exclusions <- c(p$donnees$exclusions, lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D02a", famille = f, action = "exclure"))); p }
r_439 <- list(deux = calc6(b_439(c("CE1", "CE8"))), une = calc6(b_439(c("CE1", "CE8"), "CE8"), d02a_439), zero = calc6(b_439(c("CE8", "CE9"), c("CE8", "CE9")), d02a_439))
verifier_egal("#439 et #445, E1, SN19 couvert par deux contrats sans dossier deces : une unité par version restante, deux, une ou aucune ; montants des postes des dossiers inchangés",
              lapply(r_439, function(r) list(dos_p6(r, P4_6)$id_dossier, cel6(r, P4_6), ind6(r, "ouverture_sans_dossier_deces", P4_6)$valeur_retenue, cel6(r, P1_6), cel6(r, P2_6))),
              { e1 <- list(125409.0566575872, 3850.9417667893); sn18 <- 4191.2022760377; sn19 <- 8253.6625418394
                list(deux = c(list(c("SN18|GE1", "SN19|GE1", "SN19|GE1_CE8"), sn18 + 2 * sn19, 2), e1), une = c(list(c("SN18|GE1", "SN19|GE1"), sn18 + sn19, 1), e1),
                     zero = c(list("SN18|GE1", sn18, numeric(0)), e1)) }, tolerance = TOL)
versions_439 <- function(b, exclus, table = "contrats", cle = "id_contrat") {
  v <- vue6(b)
  v$exclu$engagement[[table]][ns$valeurs_vue(v, table, cle) %in% exclus] <- TRUE
  x <- ns$situations_rentes_a_constituer(v, "double_effet", "engagement")
  x <- x[x$id_sinistre == "SN19", ]
  paste(x$cle, x$versions, x$id_garantie_souscrite)
}
verifier_egal("#439 et #445 : une ligne par version de SN19 (M1449, M1459) : 2, 1 (GE1), aucune ; DD19 sur CE1 exclu : celle de CE8, non exclu",
              list(lapply(list(character(0), "CE8", c("CE1", "CE8")), function(x) versions_439(b_439(c("CE1", "CE8")), x)),
                   versions_439(b_439(c("CE1", "CE8"), dossier = TRUE), "CE1")),
              list(list(c("SN19|GE1 1 GE1", "SN19|GE1_CE8 1 GE1_CE8"), "SN19|GE1 1 GE1", character(0)), "SN19|GE1_CE8 1 GE1_CE8"))
# affiliation exclue seule (§ 1.2, `0.1.17`) : elle ne couvre pas ; la voie du dossier deces vaut toujours
verifier_egal("#445, affiliation exclue, contrat non exclu : à CE8, GE1 seule ; aux deux, aucune ; à CE1, DD19 sur CE1 : GE1 et GE1_CE8 ; une seconde affiliation à CE8, non exclue, couvre ; rentes à constituer : l'exclusion ne change rien",
              { af <- function(...) versions_439(..., table = "affiliations", cle = "id_affiliation"); b2 <- b_439(c("CE1", "CE8"))
                b3 <- b2; x <- b3$affiliations[b3$affiliations$id_affiliation == "AF19_CE8", ]; x$id_affiliation <- "AF19_bis"; b3$affiliations <- rbind(b3$affiliations, x)
                v <- vue6(b2); w <- v; w$exclu$engagement$affiliations[] <- TRUE
                list(af(b2, "AF19_CE8"), af(b2, c("AF19_CE1", "AF19_CE8")), af(b_439(c("CE1", "CE8"), dossier = TRUE), "AF19_CE1"), af(b3, "AF19_CE8"),
                     identical(ns$situations_rentes_a_constituer(v, "rente_conjoint", "engagement"), ns$situations_rentes_a_constituer(w, "rente_conjoint", "engagement"))) },
              list("SN19|GE1 1 GE1", character(0), c("SN19|GE1 1 GE1", "SN19|GE1_CE8 1 GE1_CE8"), c("SN19|GE1 1 GE1", "SN19|GE1_CE8 1 GE1_CE8"), TRUE))
# recherche de couverture (#443, #450 ; spécification de B6b, § 1.2, M1459) : versions de SN19 ; `dossier` : DD19 sur CE1
couverture_443 <- function(exclues = character(0), dossier = TRUE, contrats = c("CE1", "CE8"), date_saisie = D("2015-01-05")) {
  b <- b_439(contrats, dossier = dossier)
  b$affiliations$date_saisie[b$affiliations$id_affiliation == "AF19_CE8"] <- date_saisie
  v <- vue6(b)
  x <- ns$.versions_couvertes(v$ctx, "double_effet", which(ns$valeurs_vue(v, "sinistres", "id_sinistre") %in% "SN19"), exclues)
  ns$valeurs_vue(v, "garanties_souscrites", "id_garantie_souscrite")[x[[1L]]]
}
verifier_egal("#443, SN19 couvert par CE1 et CE8 : deux versions, sans dossier deces ou avec DD19 sur CE1 ; une version trouvée deux fois compte une fois",
              list(couverture_443(dossier = FALSE), couverture_443(), couverture_443(contrats = "CE1")),
              list(c("GE1", "GE1_CE8"), c("GE1", "GE1_CE8"), "GE1"))
verifier_egal("#443, DD19 sur CE1 exclu, CE8 non exclu : version de CE8 ; les deux exclus : aucune ; affiliation à CE8 saisie après l'arrêté : couverture non retenue",
              list(couverture_443("GE1"), couverture_443(c("GE1", "GE1_CE8")), couverture_443(date_saisie = D("2026-01-15"))),
              list("GE1_CE8", character(0), "GE1"))
verifier_egal("#443 : une seule implémentation de la recherche, lue par .situations_rente(), qui n'appelle plus ni .gev_brut() ni .couverture3() ; aucune ligne : liste vide",
              list(Filter(function(n) is.function(ns[[n]]) && ".versions_couvertes" %in% all.names(body(ns[[n]])), ls(ns, all.names = TRUE)),
                   intersect(c(".gev_brut", ".couverture3"), all.names(body(ns$.situations_rente))),
                   ns$.versions_couvertes(v6$ctx, "double_effet", integer(0))),
              list(c(".situations_rente", "evenements_iad_conjoint"), character(0), list()))
verifier_egal("situations sans dossier du double effet : situation de famille et nombre d'enfants déclarés de l'assuré non lus",
              { b <- b6; b$assures$situation_familiale <- "marie"; b$assures$nombre_enfants_charge <- 2L
                x <- ns$situations_rentes_a_constituer(vue6(b), "double_effet"); list(x$cle, x$situation, x$conjoint_couvert, x$enfants) },
              list(paste0("SN", 18:20, "|GE1"), c("instruit", "instruction_pendante", "instruit"), rep(NA, 3L), rep(NA_real_, 3L)))
b_mel <- lien6("concubin")
b_mel$famille$date_deces[b_mel$famille$id_membre %in% c("MN41")] <- D("2024-01-01")
nr6 <- function(id, assure, naissance, sinistre = NA_character_) {
  l <- b6$famille[b6$famille$id_membre == "MN11", ]; l$id_membre <- id; l$id_assure <- assure; l$date_naissance <- D(naissance); l$id_sinistre <- sinistre; l
}
b_mel$famille <- rbind(b_mel$famille, nr6("MNX1", "AN2", "2014-01-01"), nr6("MNX2", "AN2", "2001-01-01"))
r_mel <- calc6(b_mel)
verifier_egal("conjoint d'un lien non visé (DE1), aucun enfant vivant au premier décès (DE4) : 0 sans arrêt, une ligne chacun ; enfant de AN2 non rattaché et sous sa limite : signalé, majeur : non",
              list(dos_p6(r_mel, P1_6)$montant[c(1L, 8L)], ind6(r_mel, "sans_conjoint_survivant")$detail, ind6(r_mel, "sans_enfant_a_charge")$detail,
                   ind6(r_mel, "enfant_non_rattache")[c("depassement", "detail")]),
              list(c(0, 0), "id_dossier=DE1;cause=non_vise", "id_dossier=DE4",
                   data.frame(depassement = TRUE, detail = "id_dossier=DE2;id_membre=MNX1", stringsAsFactors = FALSE)))
r_vide <- calc6(avec6(function(b) { de <- startsWith(b$dossiers$id_dossier, "DE"); b$dossiers <- b$dossiers[!de, ]; b$evenements <- b$evenements[0L, ]; b$prestations <- b$prestations[0L, ]; b }))
verifier_egal("aucun dossier double effet : postes des dossiers à 0, exacts, sans unité ; limites émises",
              list(cel6(r_vide, P1_6), cel6(r_vide, P2_6), cel6(r_vide, P1_6, "nombre_dossiers"), cel6(r_vide, P1_6, "statut_resultat"),
                   setdiff(r_vide$indicateurs$regle[r_vide$indicateurs$poste %in% c(P1_6, P2_6, P3_6)], "mortalite_corrigee")),
              list(0, 0, 0L, "exact", "double_effet_limites"))
kappa6 <- function(k) function(p) { p$tables$mortalite_conjoint_capital$surmortalite$conjoint_survivant <- k; p }
r_k1 <- calc6(f = function(p) { p <- kappa6(1)(p); p$taux$double_effet$engagements_en_cours$comptes_sociaux <- 0; p })
verifier_egal("coefficient 1 : aucune ligne mortalite_corrigee ; statut exact, sauf décès simultané, hypothèse par défaut ou naissance substituée ; second poste toujours jugement_expert",
              { x <- dos_p6(r_k1, P1_6); list(nrow(ind6(r_k1, "mortalite_corrigee")), x$id_dossier[x$statut_resultat == "exact"], unique(dos_p6(r_k1, P2_6)$statut_resultat)) },
              list(0L, paste0("DE", c(1, 15, 2, 4, 5)), "jugement_expert"))
# table finissant à 46 ans sous derniere_valeur : le conjoint de DE3 a 49 et 50 ans dans sa seule part antérieure
t46 <- ns$construire_table(data.frame(age = 18:46, lx = cumprod(c(100000, 1 - Q_CONJOINT_B6[1:28]))), "lx_age", "mortalite_conjoint_courte_b6",
                           "fictive", "table fictive, sans source (tests B6)")
b_de3 <- avec6(function(b) {
  b$dossiers <- b$dossiers[!startsWith(b$dossiers$id_dossier, "DE") | b$dossiers$id_dossier == "DE3", ]
  b$evenements <- b$evenements[b$evenements$id_dossier %in% "DE3", ]; b$prestations <- b$prestations[0L, ]; b
})
r_46 <- calc6(b_de3, function(p) {
  e <- p$tables$mortalite_conjoint_capital
  e$identifiant <- t46$identifiant; e$empreinte <- t46$origine$empreinte; e$hors_axes <- "derniere_valeur"
  p$tables$mortalite_conjoint_capital <- e
  p$taux$double_effet$engagements_en_cours$comptes_sociaux <- 0
  hyp_p6("D07c", "signalement")(kappa6(1)(p))
}, tables = list(t46, tb6$serie_tme))
verifier_egal("dossier échu DE3 seul, table lue hors de ses axes par la seule part antérieure : premier poste à 0, exact, sans ligne hors_axes ; second poste, jugement_expert, une ligne",
              list(cel6(r_46, P1_6) == 0, cel6(r_46, P1_6, "statut_resultat"), dos_p6(r_46, P1_6)$statut_resultat, nrow(ind6(r_46, "hors_axes_derniere_valeur")),
                   cel6(r_46, P2_6), cel6(r_46, P2_6, "statut_resultat"), ind6(r_46, "hors_axes_derniere_valeur", P2_6)$detail),
              list(TRUE, "exact", "exact", 0L, 291.4634724953553, "jugement_expert",
                   "usage=mortalite_conjoint_capital;identifiant=mortalite_conjoint_courte_b6;id_dossier=DE3;axe=age;valeurs=49,50"), tolerance = TOL)
b_g <- poser6(poser6(b6, "evenements", "id_evenement", "EV9", "date_saisie", D(NA)), "sinistres", "id_sinistre", "SN4", "date_saisie", D(NA))
r_g <- calc6(b_g, function(p) {
  p <- hyp_p6("D03g", "regle")(kappa6(1)(p))
  p$donnees$seuils$d03g_delai_jours <- list(evenements = 0, sinistres = 0)
  p
})
verifier_egal("hypothèse de la vue (S2, D03g) : sur le sinistre de DE4, statut abaissé et code ; sur la clôture de DE9, dossier clos restitué à 0 au premier poste seul",
              { x <- dos_p6(r_g, P1_6); y <- x[x$id_dossier %in% c("DE4", "DE9"), ]; list(y$montant == 0, y$statut_resultat, y$hypotheses_defaut, "DE9" %in% dos_p6(r_g, P2_6)$id_dossier) },
              list(c(FALSE, TRUE), rep("jugement_expert", 2L), rep("D03g", 2L), FALSE))

section("double effet : arrêts et refus des deux postes (spécification de B6, § 6.3 et § 7.1 ; #430)")
# motif et plus petit dossier publiés par la famille, pour les deux postes
arrets6 <- function(b, f = identity) {
  p <- canoniser_plan(f(plan6())); k <- catalogue_garanties()
  v <- ns$vue_a_date(b, A6, p$donnees, p$conventions)
  t <- list(mortalite_conjoint_capital = tb6$mortalite_conjoint_capital, serie_tme = tb6$serie_tme)
  vapply(c(P1_6, P2_6), function(x) { c1 <- ns$calculer_engagement(v, p, t, k, "double_effet", x)$cellules; paste(c1$motif_arret, attr(c1, "identifiant_arret")) }, "", USE.NAMES = FALSE)
}
verifier_egal("age_limite refusé (GE1, négatif) : ligne refusée, avant tout calcul, plus petit dossier qui la lit",
              { a <- arrets6(param_g6(b6, "GE1", "age_limite", -1)); r <- calc6(param_g6(b6, "GE1", "age_limite", -1))
                list(a, cel6(r, P1_6, "motif_arret"), r$donnees$refus_tables$postes_arretes) },
              list(rep("D09 DE1", 2L), "D09", paste0("double_effet/", c(P3_6, P4_6, P5_6, P1_6, P2_6, "tardifs"), collapse = ";")))
verifier_egal("arrêts par unité : plus petit dossier, son premier motif ; second_deces de date inconnue ; garantie du capital non en vigueur ; famille",
              list(arrets6(b_v), arrets6({ b <- b_v; b$famille <- b$famille[b$famille$id_membre != "MN14C", ]; b }),
                   arrets6({ b <- b6; b$famille <- b$famille[!(b$famille$id_membre %in% c("MN14C", "MN2C")), ]; b }),
                   arrets6(sin6(b6, "2022-01-01"))),
              list(rep("parametre_non_determine DE1", 2L), rep("parametre_non_determine DE1", 2L), rep("famille_non_determinee DE14", 2L),
                   rep("parametre_non_determine DE1", 2L)))
# dossier clos DE9 : seules les lignes qui décident de la clôture l'arrêtent (P1 fait de même)
b_c9 <- list(lien = poser6(b6, "famille", "id_membre", "MN91", "lien", "zzz"), situation = poser6(b6, "famille", "id_membre", "MN91", "situation", "zzz"),
             naissance = poser6(b6, "famille", "id_membre", "MN91", "date_naissance", D("2090-01-01")),
             conjoint = poser6(b6, "famille", "id_membre", "MN9C", "date_deces", D("2090-01-01")))
verifier_egal("ligne de famille refusée d'un dossier clos (DE9 : lien, situation, naissance, décès du conjoint) : sans effet ; du dossier en cours DE1 : arrêt",
              list(lapply(b_c9, arrets6), arrets6(poser6(b6, "famille", "id_membre", "MN11", "lien", "zzz"))),
              list(lapply(b_c9, function(b) rep("NA ", 2L)), rep("hors_domaine DE1", 2L)))
verifier_egal("montants de E1 inchangés sous le lien ou la naissance refusés de DE9",
              unlist(lapply(b_c9[c("lien", "naissance")], function(b) { r <- calc6(b); c(cel6(r, P1_6), cel6(r, P2_6)) }), use.names = FALSE),
              rep(c(125409.0566575872, 3850.9417667893), 2L), tolerance = TOL)
verifier_egal("témoin : la clôture de DE9 au motif refusé, ou à la date refusée (visibilité non déterminée, arrêt du bilan), arrête les deux postes",
              list(arrets6(poser6(b6, "evenements", "id_evenement", "EV9", "motif", "zzz")), arrets6(poser6(b6, "evenements", "id_evenement", "EV9", "date_effet", D("1850-01-01")))),
              list(rep("hors_domaine DE9", 2L), rep("D02c NA", 2L)))
b_inv <- b6
b_inv$garanties_souscrites$date_effet[b_inv$garanties_souscrites$id_garantie_souscrite == "GE3"] <- D("2026-01-10")
verifier_egal("dossier d'une version invisible à l'arrêté : parametre_non_determine", arrets6(b_inv), rep("parametre_non_determine DE14", 2L))
verifier_egal("table famille refusée (colonne lien de type incompatible) : postes arrêtés par le bilan, sans dossier, sans erreur",
              { b <- b6; b$famille$lien <- seq_along(b$famille$lien); arrets6(b) }, rep("type_incompatible NA", 2L))
verifier_egal("taux du tarif manquant sans D03h : declaration_manquante au premier poste, qui nomme GE2 ; le second poste ne le lit pas",
              { p <- canoniser_plan(hyp_p6("D03h", NULL)(plan6())); v <- ns$vue_a_date(b6, A6, p$donnees, p$conventions); k <- catalogue_garanties()
                f <- function(x) ns$calculer_engagement(v, p, tb6, k, "double_effet", x)$cellules$montant
                list(refus6(f(P1_6)), f(P2_6)) },
              list(c("declaration_manquante", "GE2"), cel6(r1, P2_6)))
par_sexe_p6 <- function(m = tab6) list(tables = list(mortalite_conjoint_capital = tab6, serie_tme = tb6$serie_tme, m = m), f = function(p) {
  e <- p$tables$mortalite_conjoint_capital
  h <- e; h$identifiant <- m$identifiant; h$empreinte <- m$origine$empreinte
  p$tables$mortalite_conjoint_capital <- list(F = e, M = h); p })
avec_sexe6 <- function(b = b6, g = identity, m = tab6) { x <- par_sexe_p6(m); t <- x$tables; if (identical(m, tab6)) t$m <- NULL; calc6(b, function(p) g(x$f(p)), tables = t) }
verifier_egal("table par sexe : deux fois la même table, montants égaux ; table des hommes doublée, sous un coefficient moitié : montants égaux tant que q reste sous 1/2 (DE1, DE2, DE4)",
              { m2 <- table6(pmin(1, 2 * q6), "mortalite_conjoint_double_b6"); r <- avec_sexe6()
                s <- avec_sexe6(m = m2, g = function(p) { p$tables$mortalite_conjoint_capital$M$surmortalite$conjoint_survivant <- 0.75; p })
                k <- c(1L, 6L, 8L); list(dos_p6(r, P1_6)$montant, isTRUE(all.equal(dos_p6(s, P1_6)$montant[k], dos_p6(r1, P1_6)$montant[k], tolerance = 1e-12)),
                                         nrow(ind6(s, "mortalite_corrigee"))) },
              list(dos_p6(r1, P1_6)$montant, TRUE, 2L))
verifier_egal("sexe du conjoint manquant : lu sous une table par sexe seulement ; clé absente de D03b : plan_incomplet",
              list(identical(cel6(calc6(b_s, hyp_p6("D03b", "conjoint=F")), P1_6), cel6(r1, P1_6)), refus6(avec_sexe6(b_s, hyp_p6("D03b", "enfant=F")))),
              list(TRUE, c("plan_incomplet", "MN1C")))
verifier_egal("salaire manquant : hypothèse D03c du collège ; collège absent de la valeur : plan_incomplet ; débordement : refus R3",
              list(dos_p6(calc6(b_sal, hyp_p6("D03c", "ensemble=40000")), P1_6)$montant[1L], refus6(calc6(b_sal, hyp_p6("D03c", "cadres=40000")))[1L],
                   refus6(calc6(b_sal, hyp_p6("D03c", paste0("ensemble=1", strrep("0", 308L)))))),
              list(dos_p6(r1, P1_6)$montant[1L], "plan_incomplet", refus6(ns$.refuser_debordement_d03c("DE1", TRUE, Inf, poste = P1_6))))
verifier_egal("année de revalorisation légale absente entre la première date de décès possible et l'arrêté : plan_incomplet, qui la nomme",
              refus6(calc6(f = function(p) { p$revalorisation$capital_deces$taux_par_annee <- c(`2024` = 0.03, `2025` = 0.03); p })),
              c("plan_incomplet", "revalorisation$capital_deces$taux_par_annee$2023"))
mois6 <- tab6
mois6$pas <- "mois"
verifier_egal("table du conjoint au pas `mois` : plan_invalide (PAS_USAGES_SANS_TRANSITION) ; identifiant sans table reçue : table_absente",
              list(refus6(calc6(tables = list(mois6, tb6$serie_tme))), refus6(calc6(tables = tb6["serie_tme"]))[1L]),
              list(c("plan_invalide", "tables$mortalite_conjoint_capital$identifiant"), "table_absente"))
avec_table6 <- function(t, hors_axes, b = b6) calc6(b, function(p) {
  e <- p$tables$mortalite_conjoint_capital
  p$tables$mortalite_conjoint_capital <- c(list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = t$statut, hors_axes = hors_axes), e["surmortalite"])
  p
}, tables = list(t, tb6$serie_tme))
r_c <- avec_table6(table6(c(q6[-length(q6)], 0.5), "mortalite_conjoint_ouverte_b6"), "refus")
verifier_egal("table qui n'atteint pas 1, sans autre terme (DE5) : horizon_non_borne aux deux postes", c(cel6(r_c, P1_6, "motif_arret"), cel6(r_c, P2_6, "motif_arret")),
              rep("horizon_non_borne", 2L))
courte6 <- ns$construire_table(data.frame(age = 18:61, lx = cumprod(c(100000, 1 - q6[1:43]))), "lx_age", "mortalite_conjoint_courte_b6", "fictive", "table fictive, sans source (tests B6)")
b_t <- poser6(b6, "famille", "id_membre", "MN51", "situation", NA_character_)
r_ha <- avec_table6(courte6, "derniere_valeur", b_t)
verifier_egal("table courte : hors_axes sous `refus` ; sous `derniere_valeur`, une ligne pour DE14 au premier poste, en dernier, aucune au second, dont les âges lus sont dans la table",
              list(cel6(avec_table6(courte6, "refus", b_t), P1_6, "motif_arret"),
                   lapply(c(P1_6, P2_6), function(p) sub(";axe=.*$", "", ind6(r_ha, "hors_axes_derniere_valeur", p)$detail)),
                   utils::tail(r_ha$indicateurs$regle[r_ha$indicateurs$poste == P1_6], 1L)),
              list("hors_axes", list("usage=mortalite_conjoint_capital;identifiant=mortalite_conjoint_courte_b6;id_dossier=DE14", character(0)), "hors_axes_derniere_valeur"))
# conjoint de DE1 : 42 ans à la dernière information, 43 à l'arrêté, 51 au terme
seul6 <- function(fin) {
  t <- ns$construire_table(data.frame(age = 18:(fin + 1L), lx = cumprod(c(100000, 1 - q6[seq_len(fin - 17L)]))), "lx_age", paste0("mortalite_conjoint_", fin), "fictive",
                           "table fictive, sans source (tests B6)")
  r <- avec_table6(t, "derniere_valeur", avec6(function(b) { b$dossiers <- b$dossiers[!startsWith(b$dossiers$id_dossier, "DE") | b$dossiers$id_dossier == "DE1", ]
    b$evenements <- b$evenements[b$evenements$id_dossier %in% "DE1", ]; b$prestations <- b$prestations[0L, ]; b }))
  c(lapply(c(P1_6, P2_6), function(p) sub("^.*;axe=", "", ind6(r, "hors_axes_derniere_valeur", p)$detail)), list(dos_p6(r, P1_6)$statut_resultat))
}
verifier_egal("DE1 seul : table finissant à 46 ans, âges 47 à 51 lus par le premier poste, aucune ligne au second ; finissant à 42 ans, 43 ans lu par les deux",
              list(seul6(46L), seul6(42L)),
              list(list("age;valeurs=47,48,49,50,51", character(0), "jugement_expert"),
                   list("age;valeurs=43,44,45,46,47,48,49,50,51", "age;valeurs=43", "jugement_expert")))
homologuee6 <- ns$construire_table(data.frame(age = 18:111, lx = cumprod(c(100000, 1 - q6))), "lx_age", "mortalite_conjoint_homologuee_b6", "homologuee", "statut de test, table fictive (tests B6)")
verifier_egal("mortalite_corrigee : dépassement pour une table de statut homologuee, NA pour tout autre", 
              c(ind6(avec_table6(homologuee6, "refus"), "mortalite_corrigee")$depassement, ind6(r1, "mortalite_corrigee")$depassement), c(TRUE, NA))

section("double effet : capitaux dus au second décès (spécification de B6, § 3.5, § 7 et § 8 ; #431)")
# poste seul, par la famille : cellule (motif, identifiant en cause), dossiers, indicateurs
du6p <- function(b = b6, f = identity, nom = "double_effet_construit", poste = P3_6) {
  p <- canoniser_plan(f(plan6(nom)))
  ns$calculer_engagement(ns$vue_a_date(b, A6, p$donnees, p$conventions), p, tb6, catalogue_garanties(), "double_effet", poste)
}
arret_du6 <- function(...) { x <- du6p(...)$cellules; paste(x$motif_arret, attr(x, "identifiant_arret")) }
montant_du6 <- function(x, k) { d <- x$dossiers; d$montant[match(paste0("DE", k), d$id_dossier)] }
lignes_du6 <- function(x, regle) x$indicateurs$detail[x$indicateurs$regle == regle]
d_1 <- dos_p6(r1, P3_6)
d_2 <- dos_p6(r2, P3_6)
k_du <- match(paste0("DE", c(6, 7, 8, 11, 13, 16)), d_1$id_dossier)
verifier_egal("E1, par dossier (§ 8.3, voie 1) : DE6, DE7, DE8, DE11, DE13, DE16 (après la fin de charge, à 0)", d_1$montant[k_du][-6L],
              c(159759.7997489589, 78827.7328767123, 87309.0960860656, 89733.0377213115, 120388.6394754247), tolerance = TOL)
verifier_egal("E2, par dossier : règlement à 30 jours, taux_futur 0,025", d_2$montant[k_du][-6L],
              c(160088.0733100869, 78989.7076702946, 87488.4983382972, 89917.4206755333, 120636.0133921550), tolerance = TOL)
# zéros exacts par construction (somme vide : aucune ligne d'échéancier après la fin de charge)
verifier_egal("E1 et E2 : DE16 (après la fin de charge) nul exact", c(d_1$montant[k_du][6L], d_2$montant[k_du][6L]), c(0, 0))
verifier_egal("poste : PSAP vie, 6 unités ; état conjoint_decede, daté du second décès ; statut exact pour le seul capital fixé de date connue sous capital_dossier (DE7)",
              list(cel6(r1, P3_6, "provision"), cel6(r1, P3_6, "nombre_dossiers"), unique(d_1$etat), format(d_1$date_entree_etat[k_du]), d_1$statut_resultat[k_du], unique(d_2$statut_resultat)),
              list("psap_vie", 6L, "conjoint_decede", c("2025-03-20", "2025-02-01", "2024-06-03", "2024-09-14", "2025-08-11", "2025-07-01"),
                   replace(rep("jugement_expert", 6L), 2L, "exact"), "jugement_expert"))
verifier_egal("aucun dossier commun aux capitaux dus et aux deux autres postes (E1, E2)",
              lapply(list(r1, r2), function(r) intersect(dos_p6(r, P3_6)$id_dossier, c(dos_p6(r, P1_6)$id_dossier, dos_p6(r, P2_6)$id_dossier))), list(character(0), character(0)))
verifier_egal("indicateurs de E1, dans l'ordre du § 7.3 ; années de la revalorisation légale depuis le second décès",
              { x <- r1$indicateurs[r1$indicateurs$poste == P3_6, ]; list(x$regle, x$detail[-(1:2)], round(x$valeur_retenue[-(1:2)], 2), substr(x$detail[1:2], 1L, 10L),
                                                                         all(endsWith(x$detail[1:2], ";depart_second_deces_par_interpretation"))) },
              list(c(rep("R132_3_1", 2L), "second_deces_connu_ailleurs", "date_second_deces_supposee", "second_deces_hors_garantie"),
                   c("id_dossier=DE13;source=sinistre;date_second_deces=2025-08-11", "id_dossier=DE8;date_second_deces=2024-06-03",
                     "id_dossier=DE16;date_second_deces=2025-07-01;fin_garantie=2024-01-30"), c(120388.64, 87309.10, 0), paste0("annee=", 2024:2025), TRUE))
verifier_egal("E2, règlement à 30 jours : lignes R132_3_1 de 2024 à 2026 ; 2026 au taux_futur 0,025 sous le minimum de 0,03 : dépassement (spécification de B6r, § 4 ; #440)",
              { x <- ind6(r2, "R132_3_1", P3_6); list(substr(x$detail, 1L, 10L), x$valeur_regle[3L], x$valeur_retenue[3L], x$depassement[3L], x$detail[3L]) },
              list(paste0("annee=", 2024:2026), 0.03, 0.025, TRUE, "annee=2026;minimum;ip_renvoi_L932-23_incertain;depart_second_deces_par_interpretation"), tolerance = TOL)
# valeurs recalculées à la main : capital x (1 + 0,03 x jours / 365) x 1,01
x_a <- du6p(disc6("2025-08-11", "2023-08-22"))
x_b <- du6p(disc6("2023-08-22", "2025-06-15"))
x_c <- du6p(b_n3)
verifier_egal("dates discordantes : DE13 depuis le 2025-08-11, sans la majoration du conjoint mort le jour de la survenance selon la famille (M1426) ; depuis le 2025-06-15, avec elle ; DE3, un jour après la fin de la garantie : 0",
              list(montant_du6(x_a, 13), montant_du6(x_b, 13)), list(98499.7959344384, 120946.1452261233), tolerance = TOL)
# zéro exact par construction (flux = capital x nombre d'enfants à charge, nul)
verifier_egal("dates discordantes : DE3, un jour après la fin de la garantie : 0 exact", montant_du6(x_c, 3), 0)
verifier_egal("dates discordantes : détail complété de `survenance_ecartee` ; DE3 aussi hors garantie",
              list(lignes_du6(x_a, "second_deces_connu_ailleurs"), lignes_du6(x_c, "second_deces_connu_ailleurs")[1L], lignes_du6(x_c, "second_deces_hors_garantie")),
              list("id_dossier=DE13;source=sinistre;date_second_deces=2025-08-11;survenance_ecartee", "id_dossier=DE3;source=sinistre;date_second_deces=2025-02-10;survenance_ecartee",
                   c("id_dossier=DE16;date_second_deces=2025-07-01;fin_garantie=2024-01-30", "id_dossier=DE3;date_second_deces=2025-02-10;fin_garantie=2025-02-09")))
verifier_egal("toutes les dates au jour de la survenance : DE13 absent des capitaux dus, à 0 au premier poste ; date antérieure : les trois postes arrêtés",
              list(montant_du6(du6p(disc6("2023-08-22", "2023-08-22")), 13), montant_du6(du6p(disc6("2023-08-22", "2023-08-22"), poste = P1_6), 13),
                   vapply(c(P1_6, P2_6, P3_6), function(p) arret_du6(disc6("2023-08-21", "2025-06-15"), poste = p), "", USE.NAMES = FALSE)),
              list(NA_real_, 0, rep("parametre_non_determine DE13", 3L)))
sd6 <- function(k, effet, b = b6) ev6(b, k, "second_deces", effet, "2025-12-01")
x_d <- du6p(sd6(2, "2025-10-01"))
verifier_egal("versement par enfant (DE2) : deux enfants à charge au second décès, trois avant la sortie du premier ; contrat résilié signalé, montant compris",
              list(montant_du6(x_d, 2), montant_du6(du6p(sd6(2, "2025-06-15")), 2), lignes_du6(x_d, "contrat_resilie"), x_d$indicateurs$valeur_retenue[x_d$indicateurs$regle == "contrat_resilie"]),
              list(99211.5390410959, 150128.5099315069, "id_dossier=DE2;id_contrat=CE2;date_fin=2025-06-30;date_second_deces=2025-10-01", 99211.5390410959), tolerance = TOL)
# enfant né après le premier décès et enregistré comme né : compté comme à naître à cette date (M1422, #435)
ne6 <- function(membre, date) poser6(b6, "famille", "id_membre", membre, "date_naissance", D(date))
b_n2p <- ne6("MN23", "2024-09-01")
verifier_egal("enfant né après le premier décès (#435) : DE6 (MN62 né le 2023-01-15), capital et montant dû ; DE2 (MN23 né le 2024-09-01), montant dû pour un second décès le 2025-10-01",
              { b <- ne6("MN62", "2023-01-15"); v <- vue6(b); x <- etats6(v); k <- x$id_dossier == "DE6"
                c(ns$.capitaux_second_deces(v, x[k, ], suivi6(v)[k, ], "deces", param6, convd, P3_6)$capital, montant_du6(du6p(b), 6),
                  montant_du6(du6p(sd6(2, "2025-10-01", b_n2p)), 2)) },
              c(154545.15, 159759.7997489589, 99211.5390410959), tolerance = TOL)
verifier_egal("enfant né après le premier décès (#435), sans second décès : DE2, engagement en cours et second décès non connu ; DE4 (MN41 né le 2024-05-20, sans situation), dernier jour de garantie lu sur la naissance réelle",
              { x <- calcul6(vue6(b_n2p), ids = "DE2")$dossiers; y <- calcul6(vue6(poser6(ne6("MN41", "2024-05-20"), "famille", "id_membre", "MN41", "situation", NA)), ids = "DE4")$dossiers
                list(c(x$valeur_apres, x$valeur_avant, y$valeur_apres), format(y$fin)) },
              list(c(2696.2480069833, 737.3400422189, 6189.3928791993), "2042-05-19"), tolerance = TOL)
m879 <- { b_du <- param_g6(b6, "GE2", "duree_garantie_mois", 12); b_ag <- poser6(b6, "famille", "id_membre", "MN2C", "date_naissance", D("1971-06-16"))
  vapply(list(sd6(2, "2025-06-15", b_du), sd6(2, "2025-06-16", b_du), sd6(2, "2025-06-15", b_ag), sd6(2, "2025-06-16", b_ag)), function(b) montant_du6(du6p(b), 2), 0) }
verifier_egal("fin de la garantie par la durée, dernier jour compris (12 mois depuis le 2024-06-15), et par l'âge limite du conjoint (54 ans le 2025-06-16) : dû le 2025-06-15, 0 le lendemain",
              m879[c(1L, 3L)], c(150128.5099315069, 150128.5099315069), tolerance = TOL)
# zéros exacts par construction (flux = capital x nombre d'enfants à charge, nul)
verifier_egal("fin de la garantie par la durée et par l'âge limite : 0 exact le lendemain", m879[c(2L, 4L)], c(0, 0))
verifier_egal("montant fixé : un total, ni multiplié par les enfants (DE2, trois enfants), ni mis à 0 après la fin de charge (DE16) ; aucune lecture de la fin de garantie",
              { b <- ev6(ev6(sd6(2, "2025-06-15"), 2, "fixation_capital", "2025-07-01", montant = 40000), 16, "fixation_capital", "2025-08-01", montant = 24000); x <- du6p(b)
                list(montant_du6(x, c(2, 16)), lignes_du6(x, "second_deces_hors_garantie")) },
              list(c(40000 * (1 + 0.03 * 199 / 365), 24000 * (1 + 0.03 * 183 / 365)) * 1.01, character(0)), tolerance = TOL)
verifier_egal("règlement au-delà du capital (DE7, 200 000) : unité gardée, à 0",
              { b <- b6; b$prestations$montant[b$prestations$id_dossier == "DE7"] <- 200000; x <- du6p(b); c(montant_du6(x, 7), x$cellules$nombre_dossiers) }, c(0, 6))
clore6 <- function(k, motif, b = b6, effet = "2025-11-01") ev6(b, k, "cloture_dossier", effet, motif = motif)
x_e <- du6p(clore6(6, "depot_cdc"))
verifier_egal("dépôt à la Caisse des dépôts (DE6 clos) : hors du poste, 5 unités, total diminué de son montant, aucune ligne ; clos `extinction` : une ligne, dépassement",
              { y <- du6p(clore6(6, "extinction")); i <- y$indicateurs[y$indicateurs$regle == "second_deces_dossier_clos", ]
                list(x_e$cellules$nombre_dossiers, x_e$cellules$montant, lignes_du6(x_e, "second_deces_dossier_clos"), y$cellules$montant, i$detail, i$depassement) },
              list(5L, 536018.3059084730 - 159759.7997489589, character(0), 536018.3059084730 - 159759.7997489589,
                   "id_dossier=DE6;source=second_deces;date_second_deces=2025-03-20;motif_cloture=extinction", TRUE), tolerance = TOL)
verifier_egal("clos `extinction`, second décès après la fin de la garantie (DE16) : aucune ligne ; famille illisible (situation, naissance) : ligne gardée, sans erreur",
              list(lignes_du6(du6p(clore6(16, "extinction")), "second_deces_dossier_clos"),
                   length(lignes_du6(du6p(poser6(clore6(6, "extinction"), "famille", "id_membre", "MN61", "situation", "zzz")), "second_deces_dossier_clos")),
                   length(lignes_du6(du6p(poser6(clore6(6, "extinction"), "famille", "id_membre", "MN61", "date_naissance", D(NA))), "second_deces_dossier_clos"))),
              list(character(0), 1L, 1L))
verifier_egal("clôture lue sous une hypothèse de la vue (D03g) : DE10, second décès connu, à 0 aux capitaux dus seuls",
              { f <- function(p) { p <- hyp_p6("D03g", "regle")(p); p$donnees$seuils$d03g_delai_jours <- list(evenements = 0); p }
                b <- b6; b$evenements$date_saisie[b$evenements$id_dossier %in% "DE10" & b$evenements$type_evenement == "cloture_dossier"] <- D(NA)
                x <- lapply(c(P3_6, P1_6), function(p) { d <- du6p(b, f, poste = p)$dossiers; d[d$id_dossier == "DE10", c("montant", "statut_resultat", "hypotheses_defaut")] })
                list(unlist(x[[1L]], use.names = FALSE), nrow(x[[2L]])) },
              list(c("0", "jugement_expert", "D03g"), 0L))
# événement d'un sinistre SNk rattaché au dossier `dossier` (NA : sans dossier)
ev_dos6 <- function(k, dossier, type = "cloture_dossier", motif = "regle") {
  b <- ev6(b6, k, type, "2025-01-10", motif = motif)
  b$evenements$id_dossier[nrow(b$evenements)] <- dossier
  b
}
trois6 <- function(b, f = identity) vapply(c(P1_6, P2_6, P3_6), function(p) arret_du6(b, f, poste = p), "", USE.NAMES = FALSE)
verifier_egal("clôture au motif refusé d'un dossier deces du sinistre (DD1, DD6), ou d'un dossier absent de la base : non lue par le double effet, aucun arrêt (#430)",
              c(trois6(ev_dos6(1, "DD1", motif = "zzz")), trois6(ev_dos6(6, "DD6", motif = "zzz")), trois6(ev_dos6(1, "DXX", motif = "zzz"))), rep("NA ", 9L))
verifier_egal("événement refusé lu par l'automate : du dossier lui-même, sans dossier (type refusé), d'un autre dossier double effet du sinistre : arrêt",
              list(trois6(ev_dos6(1, "DE1", motif = "zzz")), trois6(ev_dos6(1, NA, "zzz", NA)),
                   trois6({ b <- frere6(b6); b$evenements <- ev_dos6(1, "DE1B", motif = "zzz")$evenements; b })[1:2]),
              list(rep("hors_domaine DE1", 3L), c(rep("hors_domaine DE1", 2L), "NA "), rep("hors_domaine DE1", 2L)))
verifier_egal("clôture à la saisie manquante sous D03g `regle` : d'un dossier deces du sinistre (DD1, DD6), aucun code au dossier double effet ; du dossier lui-même (DE1), code",
              { f <- function(p) { p <- hyp_p6("D03g", "regle")(p); p$donnees$seuils$d03g_delai_jours <- list(evenements = 0); p }
                g <- function(k, dossier, type, motif, poste) {
                  b <- ev_dos6(k, dossier, type, motif); b$evenements$date_saisie[nrow(b$evenements)] <- D(NA)
                  d <- du6p(b, f, poste = poste)$dossiers; d$hypotheses_defaut[d$id_dossier == paste0("DE", k)] }
                c(g(1, "DD1", "cloture_dossier", "regle", P1_6), g(6, "DD6", "cloture_dossier", "regle", P3_6), g(1, "DE1", "mise_a_jour", NA, P1_6)) },
              c("", "", "D03g"))
# limites d'âge au-delà d'AGE_MAXIMUM, admises par le dictionnaire (« années », sans borne)
age6 <- function(g, nom, valeur, b = b6) {
  b <- sans_param6(b, g, nom)
  b$parametres <- rbind(b$parametres, b2_tab("parametres", id_garantie_souscrite = g, parametre = nom, valeur = valeur))
  b
}
depasse6 <- function(p) { p$conventions$limite_age$regle <- "depassement"; p }
verifier_egal("limite d'âge supérieure à AGE_MAXIMUM : parametre_non_determine, sans erreur ; conjoint (GE2, GE1), enfant (GE1), études (DE4 seul scolarisé), limite effective de 201 sous `depassement` ; 200 sous `atteinte` : calculé",
              list(trois6(age6("GE2", "age_limite_conjoint", 999)), trois6(age6("GE1", "age_limite_conjoint", 999)), trois6(age6("GE1", "age_limite", 999)),
                   trois6(age6("GE1", "age_limite_etudes", 999)), trois6(age6("GE1", "age_limite", 200), depasse6), trois6(age6("GE1", "age_limite", 200))),
              list(c(rep("parametre_non_determine DE15", 2L), "NA "), c(rep("parametre_non_determine DE1", 2L), "parametre_non_determine DE11"),
                   c(rep("parametre_non_determine DE1", 2L), "parametre_non_determine DE11"), c(rep("parametre_non_determine DE4", 2L), "NA "),
                   c(rep("parametre_non_determine DE1", 2L), "parametre_non_determine DE11"), rep("NA ", 3L)))
verifier_egal("enfant non rattaché scolarisé (MN42), limite d'études de 999 ans : ligne enfant_non_rattache, sans erreur",
              { b <- age6("GE1", "age_limite_etudes", 999); x <- b$famille[b$famille$id_membre == "MN41", ]; x$id_membre <- "MN42"; x$id_sinistre <- NA
                b$famille$situation[b$famille$id_membre == "MN41"] <- NA; b$famille <- rbind(b$famille, x)
                lignes_du6(du6p(b, poste = P1_6), "enfant_non_rattache") }, "id_dossier=DE4;id_membre=MN42")
verifier_egal("table du conjoint non fermée, prolongée par sa dernière valeur jusqu'au-delà d'AGE_MAXIMUM (enfants à charge jusqu'à 200 ans) : horizon_non_borne, sans erreur",
              { t <- table6(replace(q6, length(q6), 0.4), "mortalite_conjoint_ouverte_b6")
                p <- plan6(); e <- p$tables$mortalite_conjoint_capital
                p$tables$mortalite_conjoint_capital <- replace(e, c("identifiant", "empreinte", "hors_axes"), list(t$identifiant, t$origine$empreinte, "derniere_valeur"))
                p <- canoniser_plan(p); v <- ns$vue_a_date(age6("GE1", "age_limite", 200), A6, p$donnees, p$conventions)
                x <- ns$calculer_engagement(v, p, replace(tb6, "mortalite_conjoint_capital", list(t)), catalogue_garanties(), "double_effet", P1_6)$cellules
                paste(x$motif_arret, attr(x, "identifiant_arret")) }, "horizon_non_borne DE1")
# DE1 : 40 000 x (2 + 0,5 + 2 x 0,25) = 120 000, deux 1ers janvier à 1 %, 271 jours à 3 %
D10F_DE1 <- 120000 * 1.01^2 * (1 + 0.03 * 271 / 365) * 1.01
verifier_egal("second décès lu sur la rente du conjoint (DE1) : code D10f sous `regle`, sans lui sous `signalement`, même montant",
              { x <- lapply(c("regle", "signalement"), function(v) { d <- du6p(rente6(b6, "MN1C", "2025-04-04"), hyp_p6("D10f", v))$dossiers; d[d$id_dossier == "DE1", ] })
                list(x[[1L]]$hypotheses_defaut, x[[2L]]$hypotheses_defaut, x[[1L]]$montant, x[[2L]]$montant, x[[1L]]$statut_resultat) },
              list("D10f", "", D10F_DE1, D10F_DE1, "jugement_expert"), tolerance = TOL)
verifier_egal("date du second décès inconnue ou antérieure, survenance inconnue : poste arrêté, plus petit dossier, les deux autres calculés",
              { b <- poser6(b6, "evenements", "id_evenement", "EV6", "date_effet", D("2022-09-01")); c(arret_du6(b), arret_du6(b, poste = P1_6), arret_du6(b, poste = P2_6)) },
              c("parametre_non_determine DE6", "NA ", "NA "))
verifier_egal("plus petit dossier en cause, tous motifs réunis : DE11 (famille) avant DE6 (date antérieure) ; dossier d'un autre poste (DE1) : sans effet",
              { b <- poser6(b6, "evenements", "id_evenement", "EV6", "date_effet", D("2022-09-01"))
                c(arret_du6({ b$famille <- b$famille[b$famille$id_membre != "MN111", ]; b }), arret_du6({ b <- b6; b$famille <- b$famille[!(b$famille$id_membre %in% c("MN11", "MN12")), ]; b })) },
              c("famille_non_determinee DE11", "NA "))
verifier_egal("lien refusé d'un membre : arrêt pour un capital à reconstituer (DE6) ; sans effet pour un capital fixé de second décès propre (DE7)",
              vapply(c("MN61", "MN71"), function(m) arret_du6(poser6(b6, "famille", "id_membre", m, "lien", "zzz")), "", USE.NAMES = FALSE), c("hors_domaine DE6", "NA "))
# DE7 (capital fixé, second_deces propre), seul dossier d'un contrat CE1bis, copie de CE1 et de ses garanties
b_f7 <- avec6(function(b) {
  for (t in c("contrats", "garanties_souscrites", "parametres")) {
    x <- b[[t]]
    y <- x[if (t == "parametres") x$id_garantie_souscrite %in% c("GD1", "GE1") else x$id_contrat == "CE1", ]
    for (c1 in intersect(c("id_contrat", "id_garantie_souscrite"), names(y))) y[[c1]] <- paste0(y[[c1]], "bis")
    b[[t]] <- rbind(x, y)
  }
  b$affiliations$id_contrat[b$affiliations$id_assure == "AN7"] <- "CE1bis"
  b$dossiers$id_garantie_souscrite[b$dossiers$id_dossier == "DE7"] <- "GE1bis"
  b$dossiers$id_garantie_souscrite[b$dossiers$id_dossier == "DD7"] <- "GD1bis"
  b
})
verifier_egal("capital fixé (DE7) : paramètre refusé de sa version, version deces refusée (type d'assiette) de son contrat, sans effet ; les mêmes refus sur les versions des capitaux à reconstituer : arrêt",
              c(arret_du6(param_g6(b_f7, "GE1bis", "age_limite", -1)), arret_du6(poser6(b_f7, "garanties_souscrites", "id_garantie_souscrite", "GD1bis", "type_assiette", "zzz")),
                arret_du6(param_g6(b_f7, "GE1", "age_limite", -1)), arret_du6(poser6(b_f7, "garanties_souscrites", "id_garantie_souscrite", "GD1", "type_assiette", "zzz"))),
              c("NA ", "NA ", "D09 DE11", "hors_domaine DE11"))
# conjoint de DE6, puis de DE8, assuré AN20, dont le sinistre SN20 est de nature refusée ; celui de DE13 ne l'est plus
sn20_6 <- function(membre) {
  b <- poser6(poser6(b6, "famille", "id_membre", "MN13C", "id_assure_membre", NA_character_), "famille", "id_membre", membre, "id_assure_membre", "AN20")
  poser6(b, "sinistres", "id_sinistre", "SN20", "nature_sinistre", "zzz")
}
verifier_egal("sinistre refusé du conjoint assuré : sans effet sous un second_deces propre (DE6) ; arrêt sans lui (DE8)",
              c(arret_du6(sn20_6("MN6C")), arret_du6(sn20_6("MN8C"))), c("NA ", "hors_domaine DE8"))
fam_de8 <- function(membre, colonne, valeur) arret_du6(poser6(b6, "famille", "id_membre", membre, colonne, valeur))
verifier_egal("capital fixé sans second_deces propre (DE8) : naissance ou situation refusée de l'enfant, sans effet ; ligne du conjoint refusée, ou lien refusé : arrêt",
              c(fam_de8("MN81", "date_naissance", D("1700-01-01")), fam_de8("MN81", "situation", "zzz"), fam_de8("MN8C", "date_naissance", D("1700-01-01")), fam_de8("MN81", "lien", "zzz")),
              c("NA ", "NA ", "D02c DE8", "hors_domaine DE8"))
verifier_egal("capital fixé sans second_deces propre (DE8) : date de décès refusée du conjoint, marié, partenaire de PACS ou concubin : arrêt",
              vapply(c("conjoint", "partenaire_pacs", "concubin"), function(l)
                arret_du6(poser6(poser6(b6, "famille", "id_membre", "MN8C", "lien", l), "famille", "id_membre", "MN8C", "date_deces", D("1700-01-01"))), "", USE.NAMES = FALSE),
              rep("D02c DE8", 3L))
# DE14 (capital forfaitaire, 80 000) : la famille n'est lue que pour la fin de la garantie ; 1er janvier 2025 à 2 %, 213 jours à 3 %
verifier_egal("naissance d'un enfant imputée pour la seule fin de la garantie (DE14, capital forfaitaire) : code D03a",
              { d <- du6p(sd6(14, "2025-06-01"))$dossiers; d <- d[d$id_dossier == "DE14", ]; list(d$hypotheses_defaut, d$montant) },
              list("D03a", 80000 * 1.02 * (1 + 0.03 * 213 / 365) * 1.01), tolerance = TOL)
verifier_egal("capital de la garantie décès non déterminé ; conjoint lu sous un âge limite seulement : DE2 sans conjoint, famille non déterminée, DE6 non",
              c(arret_du6(b_v), arret_du6({ b <- sd6(2, "2025-10-01"); b$famille <- b$famille[b$famille$id_membre != "MN2C", ]; b }),
                arret_du6({ b <- b6; b$famille <- b$famille[b$famille$id_membre != "MN6C", ]; b })),
              c("parametre_non_determine DE13", "famille_non_determinee DE2", "NA "))
verifier_egal("tables refusées, version invisible, code de garantie refusé : poste arrêté, sans erreur",
              c(arret_du6({ b <- b6; b$famille$lien <- seq_along(b$famille$lien); b }), arret_du6(b_inv),
                arret_du6(poser6(b6, "garanties_souscrites", "id_garantie_souscrite", "GE2", "code_garantie", "zzz"))),
              c("type_incompatible NA", "parametre_non_determine DE14", "hors_domaine DE15"))
verifier_egal("salaire manquant de N6 : assiette non déterminée ; hypothèse D03c du poste des engagements en cours : montant et code ; débordement : refus R3",
              { b <- poser6(b6, "affiliations", "id_affiliation", "AF6", "salaire_reference", NA_real_); d <- du6p(b, hyp_p6("D03c", "ensemble=50000"))$dossiers; d <- d[d$id_dossier == "DE6", ]
                list(arret_du6(b), d$montant, d$hypotheses_defaut, refus6(du6p(b, hyp_p6("D03c", paste0("ensemble=1", strrep("0", 308L)))))) },
              list("assiette_non_determinee DE6", 159759.7997489589, "D03c", refus6(ns$.refuser_debordement_d03c("DE6", TRUE, Inf, poste = P1_6))), tolerance = TOL)
b_inf <- poser6(b6, "evenements", "id_evenement", "EV8", "montant", 1.79e308)
verifier_egal("montant fixé qui déborde : montant_non_fini, sans identifiant, sous un chargement PSAP positif ou nul",
              c(arret_du6(b_inf), arret_du6(b_inf, function(p) { p$frais$double_effet$capitaux_dus$comptes_sociaux$taux_chargement_psap <- 0; p })),
              rep("montant_non_fini NA", 2L))
verifier_egal("aucun dossier double effet : poste à 0, exact, sans unité ni ligne",
              list(cel6(r_vide, P3_6), cel6(r_vide, P3_6, "nombre_dossiers"), cel6(r_vide, P3_6, "statut_resultat"), sum(r_vide$indicateurs$poste == P3_6)), list(0, 0L, "exact", 0L))
verifier("une seule implémentation : capital_deces_dossier() lue par .engagement_capital() et par les dossiers à ouvrir (#445) seuls, .engagement_capital() par calculer_engagement() seule",
         { appelants <- function(f) Filter(function(n) is.function(ns[[n]]) && f %in% all.names(body(ns[[n]])), ls(ns, all.names = TRUE))
           identical(sort(appelants("capital_deces_dossier"), method = "radix"), c(".engagement_a_ouvrir", ".engagement_capital")) && identical(appelants(".engagement_capital"), "calculer_engagement") })

section("double effet : périmètre commun avec la garantie décès (spécification de B6, § 6.2, § 11.1 ; #430)")
deces6 <- function(p) {
  q <- b5c6_plan
  p$perimetre$garanties <- c("deces", "double_effet")
  for (x in c("taux", "frais", "postes")) p[[x]]$deces <- q[[x]]$deces
  p$tables <- c(p$tables, q$tables[setdiff(names(q$tables), names(p$tables))])
  p$revalorisation$maintien_garantie_deces <- q$revalorisation$maintien_garantie_deces
  p$liens <- c(q$liens, p$liens)
  # mêmes paramètres de reconstitution que P1 (Q9), loi de l'âge commune (QB4b-5)
  for (y in c("sinistres_declares_non_regles", "capitaux_non_reclames")) p$postes$deces[[y]]$parametres[names(commun6)] <- commun6
  p$postes$deces$tardifs$cout_moyen$parametres[names(commun6)] <- commun6
  p$postes$deces$maintien_garantie_deces$parametres$structure_familiale <- commun6$structure_familiale
  p
}
commun6 <- plan6()$postes$double_effet$engagements_en_cours$parametres[c("structure_familiale", "age_limite_enfant_majoration", "liens_conjoint_majoration", "loi_age_enfant")]
source(file.path(racine, "tests", "b5c_bases.R"))
tb_v1 <- b2_tables_v1_03()
b5c6_plan <- b5c_plan_maintien("maintien_construite", A6, tb_v1)
tables_d6 <- c(tb6, tb_v1[!duplicated(vapply(tb_v1, function(t) t$identifiant, "")) & vapply(tb_v1, function(t) t$identifiant, "") != tb6$serie_tme$identifiant])
r_d <- calc6(f = deces6, tables = tables_d6)
r_s <- calc6(f = function(p) { p <- deces6(p); p$perimetre$garanties <- "deces"; p }, tables = tables_d6)
prov6 <- function(r, g) { x <- r$provisions[r$provisions$garantie == g, ]; rownames(x) <- NULL; x }
verifier("deces et double_effet : provisions de deces identical() à celles de deces seule, celles de double_effet à celles de E1 ; montant de deces non nul",
         identical(prov6(r_d, "deces"), prov6(r_s, "deces")) && identical(prov6(r_d, "double_effet"), prov6(r1, "double_effet")) &&
           sum(prov6(r_d, "deces")$montant, na.rm = TRUE) > 0)
verifier_egal("lien double_effet absent : lien_non_declare", refus6(calc6(f = function(p) { p <- deces6(p); p$liens$double_effet <- NULL; p }, tables = tables_d6))[1L],
              "lien_non_declare")

section("double effet : dossier d'identifiant égal à une clé composite (#424 ; spécification de B6b, § 8.1)")
an_424 <- function(p) { p$perimetre$segmentations <- list(an = list(regle = "annee_survenance")); p }
renommer_424 <- function(b, id) {
  for (t in names(b)) if ("id_dossier" %in% names(b[[t]])) b[[t]]$id_dossier[b[[t]]$id_dossier %in% "DE1"] <- id
  b
}
r_424 <- lapply(list(b6, renommer_424(b6, "SN19|GE1")), calc6, f = an_424)
verifier_egal("#424 : E1, DE1 renommé SN19|GE1, clé de l'unité sans dossier de SN19 : provisions de la base non renommée, segments compris ; 17 unités au total",
              list(identical(r_424[[2L]]$provisions, r_424[[1L]]$provisions),
                   r_424[[2L]]$provisions$nombre_dossiers[r_424[[2L]]$provisions$poste == "total" & r_424[[2L]]$provisions$segment == "ensemble"]),
              list(TRUE, 17L))
# unité sans dossier de SN19 (survenance 2025, contrat CE1), de clé composite (sinistre, version de
# garantie) ou (sinistre, garantie), jointe aux sorties de E1 dans deux postes supplémentaires, et DE1
# (survenance 2023) renommé de cette clé : segments par segments_vue(), cellules par .agreger()
assembler_424 <- function(cle, id) {
  b <- renommer_424(b6, id)
  r <- calc6(b)
  uc <- data.frame(cle = cle, id_sinistre = "SN19", id_garantie_souscrite = "GE1", stringsAsFactors = FALSE)
  so <- lapply(c(P1_6, P2_6, P3_6), function(p) {
    x <- r$provisions[r$provisions$poste == p, ]
    rownames(x) <- NULL
    list(cellules = x, dossiers = dos_p6(r, p))
  })
  for (k in 1:2) {
    x <- so[[1L]]
    x$cellules$poste <- paste0("ouvrir_", k)
    x$cellules$montant <- 1000 * k
    x$cellules$nombre_dossiers <- 1L
    x$dossiers <- x$dossiers[1L, ]
    x$dossiers[c("id_dossier", "id_sinistre")] <- c(cle, "SN19")
    x$dossiers$montant <- 1000 * k
    so[[3L + k]] <- c(x, list(unites_sans_dossier = uc))
  }
  pp <- data.frame(garantie = "double_effet", referentiel = "comptes_sociaux", poste = vapply(so, function(x) x$cellules$poste, ""),
                   famille = "engagement", unite = "dossiers", provision = "psap_vie", stringsAsFactors = FALSE)
  seg <- ns$segments_vue(vue6(b), list(an = list(regle = "annee_survenance")), pp[c("garantie", "famille", "unite")], rbind(uc, uc))
  list(seg = seg, prov = ns$.agreger(pp, so, seg, "an", list(postes = list()), catalogue_garanties()))
}
for (cle in c("SN19|GE1", "SN19|double_effet")) {
  a_424 <- assembler_424(cle, "DE1")
  x_424 <- assembler_424(cle, cle)
  t_424 <- x_424$prov[x_424$prov$poste == "total", ]
  verifier_egal(paste0("#424 : E1 et une unité sans dossier ", cle, " dans deux postes, DE1 renommé ", cle, " : provisions de la base non renommée, 16 unités au total (15 avant), segment 2025 : 3 000 et 1 unité ; l'unité donnée deux fois est rangée une fois"),
                list(identical(x_424$prov, a_424$prov), t_424$nombre_dossiers[t_424$segment == "ensemble"], t_424$montant[t_424$segment == "2025"],
                     t_424$nombre_dossiers[t_424$segment == "2025"], x_424$seg$segment[x_424$seg$id_dossier %in% cle]),
                list(TRUE, 16L, 3000, 1L, c("2023", "2025")))
}

section("double effet : invalidité absolue et définitive (IAD) et règle du porteur (#443 ; spécification de B6b, § 5.2, § 5.6, § 8.5 et § 10.1)")
# base du § 10.1 : SN1 en iad ; décès SN21 de AN1 le 2025-09-10, famille de SN1 recopiée, dossier double effet DF21
iad_443 <- function(b = b6, k = 1) poser6(b, "sinistres", "id_sinistre", paste0("SN", k), "nature_sinistre", "iad")
copier_443 <- function(b, table, cle, id, ...) { x <- b[[table]][b[[table]][[cle]] %in% id, ]; v <- list(...); x[names(v)] <- v; b[[table]] <- rbind(b[[table]], x); b }
b_443 <- copier_443(iad_443(), "sinistres", "id_sinistre", "SN1", id_sinistre = "SN21", nature_sinistre = "deces", date_survenance = D("2025-09-10"),
                    date_declaration = D("2025-09-30"), date_saisie = D("2025-10-01"), date_instruction = D("2025-10-15"))
b_443 <- copier_443(b_443, "dossiers", "id_dossier", "DE1", id_dossier = "DF21", id_sinistre = "SN21", date_ouverture = D("2025-10-15"))
b_443 <- copier_443(b_443, "famille", "id_membre", c("MN1C", "MN11", "MN12"), id_membre = c("MF1C", "MF11", "MF12"), id_sinistre = "SN21", date_saisie = D("2025-10-15"))
ev_443 <- function(b, dossier, type, effet, motif = NA, montant = NA) {
  rbind_ev <- b2_tab("evenements", id_evenement = paste0("EZ", nrow(b$evenements)), id_sinistre = b$dossiers$id_sinistre[b$dossiers$id_dossier == dossier],
                     id_dossier = dossier, type_evenement = type, date_effet = D(effet), date_saisie = pmin(D(effet) + 10, A6), montant = montant, motif = motif,
                     source_information = if (type == "second_deces") "courrier" else NA, justificatif = if (type == "second_deces") "acte_deces" else NA)
  b$evenements <- rbind(b$evenements, rbind_ev)
  b
}
clos_443 <- function(b, dossier, motif = "sans_suite", effet = "2025-12-01") ev_443(b, dossier, "cloture_dossier", effet, motif)
verse_443 <- function(b, dossier, effet) {
  copier_443(clos_443(b, dossier, "regle", effet), "prestations", "id_prestation", "PR10", id_prestation = paste0("PR", dossier), id_dossier = dossier,
             date_reglement = D(effet), date_saisie = D(effet), montant = 80000)
}
sd_443 <- function(b, dossier, effet = "2025-11-01") ev_443(b, dossier, "second_deces", effet)
membre_443 <- function(b, id, colonne, valeur) poser6(b, "famille", "id_membre", id, colonne, valeur)
sans_dossier_443 <- function(b, id = "DF21") { b$dossiers <- b$dossiers[b$dossiers$id_dossier != id, ]; b }
# reconnaissance de l'IAD : DD1 tel quel, clos `regle` et payé, clos `refus`
rec_443 <- list(en_cours = identity, reconnue = function(b) verse_443(b, "DD1", "2023-07-01"), non_reconnue = function(b) clos_443(b, "DD1", "refus", "2023-07-01"))
plan_443 <- function(effet = "ouvre", p = 1, nom = "double_effet_construit", f = identity) {
  q <- plan6(nom)
  if (!is.null(effet)) q$liens$double_effet$deces$double_effet$iad <- c(list(effet = effet), if (!is.na(p)) list(probabilite_reconnaissance = list(comptes_sociaux = p)))
  canoniser_plan(f(q))
}
cat_443 <- catalogue_garanties()
# les trois postes des dossiers (`postes`) de la base `b` sous chaque plan de `plans`, une seule vue
P123 <- c(P1_6, P2_6, P3_6)
P45 <- c(P4_6, P5_6)
postes_443 <- function(b, plans, vue = identity, postes = P123) {
  v <- vue(ns$vue_a_date(b, A6, plans[[1L]]$donnees, plans[[1L]]$conventions))
  lapply(plans, function(p) stats::setNames(lapply(postes, function(poste) ns$calculer_engagement(v, p, tb6, cat_443, "double_effet", poste)), postes))
}
total_443 <- function(x) ns$somme_montants(vapply(x, function(y) y$cellules$montant, 0))$montant
# montants d'un dossier dans les trois postes (NA : absent)
part_443 <- function(x, id) vapply(x[P123], function(y) y$dossiers$montant[match(id, y$dossiers$id_dossier)], 0, USE.NAMES = FALSE)
codes_443 <- c("double_effet_deja_verse", "iad_sans_effet", "iad_suivie_deces", "iad_non_reconnue", "iad_assimilee", "second_deces_autre_personne")
lignes_443 <- function(x, codes = codes_443) {
  i <- do.call(rbind, lapply(x, `[[`, "indicateurs"))
  i <- i[i$regle %in% codes, ]
  list(paste(i$poste, i$regle, i$valeur_regle, i$depassement, i$detail, sep = "|"), i$valeur_retenue)
}
l_443 <- function(poste, regle, detail, r = NA, depassement = NA) paste(poste, regle, r, depassement, detail, sep = "|")
arrets_443 <- function(x) vapply(x, function(y) paste(y$cellules$motif_arret, attr(y$cellules, "identifiant_arret")), "", USE.NAMES = FALSE)
E1_443 <- "double_effet_construit"
E2_443 <- "double_effet_construit_alternative"
noms_443 <- c(E1_443, E2_443)
# totaux de E1 (p = 0,4) et de E2 (p = 1) de la base `b`, sous l'effet `effet`
totaux_443 <- function(b, effet = "ouvre") {
  x <- unname(vapply(postes_443(b, list(plan_443(effet, 0.4), plan_443(effet, 1, E2_443))), total_443, 0))
  list(E1 = signif(x[1L], 13), E2 = signif(x[2L], 13))
}
T_443 <- function(e1, e2) list(E1 = signif(e1, 13), E2 = signif(e2, 13))

# Bases des cas du § 10.1, chacune écrite comme une base d'un seul cas (b6 modifiée).
# direct : DE1 versé, DF21 ouvert ; inverse : DE1 ouvert, DF21 versé ; SN21 couvert sans dossier double effet
b_dir <- verse_443(b_443, "DE1", "2025-06-01")
b_inv <- verse_443(b_443, "DF21", "2025-12-01")
b_seul <- sans_dossier_443(b_443)
# capital dû sur DE1, sur DF21, sur les deux
b_ki <- sd_443(b_443, "DE1")
b_kd <- sd_443(b_443, "DF21")
b_kk <- sd_443(b_ki, "DF21")
# conjoint mort entre l'IAD et le décès (famille de SN21) ; après le décès (famille de SN1, DE1 clos), et remariage ;
# conjoint de SN21 non visé
b_f1 <- membre_443(b_443, "MF1C", "date_deces", D("2025-06-01"))
b_mn <- membre_443(b_443, "MN1C", "date_deces", D("2025-11-01"))
b_f2 <- clos_443(b_mn, "DE1")
b_r <- membre_443(b_f2, "MF1C", "date_naissance", D("1990-03-03"))
b_nv <- membre_443(b_443, "MF1C", "lien", "concubin")
an_vivant_443 <- function(b, ids = c("ANV", "ANV")) {
  b <- copier_443(b, "assures", "id_assure", "AN20", id_assure = "ANV", date_naissance = D("1982-05-20"))
  b <- copier_443(b, "assures", "id_assure", "AN20", id_assure = "ANW", date_naissance = D("1982-05-20"))
  membre_443(membre_443(b, "MN1C", "id_assure_membre", ids[1L]), "MF1C", "id_assure_membre", ids[2L])
}
# enfants `membres` nés à la date `naissance`
nes_443 <- function(b, membres, naissance) { for (m in membres) b <- membre_443(b, m, "date_naissance", D(naissance)); b }
# plusieurs sinistres iad, sans SN21
b_ii <- copier_443(b_seul, "sinistres", "id_sinistre", "SN1", id_sinistre = "SN22", date_survenance = D("2024-05-01"), date_declaration = D("2024-05-20"), date_saisie = D("2024-05-21"), date_instruction = D("2024-06-01"))
b_ii <- copier_443(b_ii, "famille", "id_membre", c("MN1C", "MN11", "MN12"), id_membre = c("MG1C", "MG11", "MG12"), id_sinistre = "SN22", date_saisie = D("2024-06-01"))
b_ii <- copier_443(b_ii, "dossiers", "id_dossier", "DE1", id_dossier = "DG22", id_sinistre = "SN22", date_ouverture = D("2024-06-01"))
b_ii$sinistres <- b_ii$sinistres[b_ii$sinistres$id_sinistre != "SN21", ]
b_ii$famille <- b_ii$famille[!(b_ii$famille$id_sinistre %in% "SN21"), ]
b_i2r <- verse_443(copier_443(b_ii, "dossiers", "id_dossier", "DD1", id_dossier = "DD22", id_sinistre = "SN22", date_ouverture = D("2024-05-22")), "DD22", "2024-07-01")

# Base réunie (#443, allègement) : les cas du § 10.1 en une seule base, b6 et, par cas, une copie des lignes d'un de
# ses assurés (AN1 sauf iad6), identifiants préfixés « Knn_ » (préfixe commun : l'ordre des identifiants d'un cas est
# conservé). Montants comparés par dossier, DE1 puis DF21, dans les trois postes (engagements_en_cours,
# seconds_deces_non_connus, capitaux_dus ; NA : absent du poste) ; totaux complets sur la base d'un seul cas plus bas.
copie_443 <- function(b, assure, prefixe) {
  # lignes de l'assuré `assure` dans la base `b`, et assurés ajoutés au cas
  du_cas <- function(b) {
    s <- b$sinistres$id_sinistre[b$sinistres$id_assure == assure]
    a <- c(assure, b$famille$id_assure_membre[b$famille$id_sinistre %in% s], setdiff(b$assures$id_assure, b6$assures$id_assure))
    d <- b$dossiers$id_dossier[b$dossiers$id_sinistre %in% s]
    list(assures = b$assures$id_assure %in% a[!is.na(a)], affiliations = b$affiliations$id_assure %in% a[!is.na(a)],
         famille = b$famille$id_sinistre %in% s, sinistres = b$sinistres$id_sinistre %in% s, dossiers = b$dossiers$id_dossier %in% d,
         evenements = b$evenements$id_sinistre %in% s, prestations = b$prestations$id_dossier %in% d)
  }
  k <- du_cas(b)
  k6 <- du_cas(b6)
  reste <- function(x, garde) { x <- x[!garde, ]; rownames(x) <- NULL; x }
  # rien n'est perdu à la copie : un cas ne diffère de b6 que par les lignes retenues
  stopifnot(identical(b[setdiff(names(b6), names(k))], b6[setdiff(names(b6), names(k))]),
            vapply(names(k), function(t) identical(reste(b[[t]], k[[t]]), reste(b6[[t]], k6[[t]])), NA))
  cles <- c("id_assure", "id_affiliation", "id_membre", "id_assure_membre", "id_sinistre", "id_dossier", "id_evenement", "id_prestation")
  lapply(stats::setNames(nm = names(k)), function(t) {
    x <- b[[t]][k[[t]], ]
    for (n in intersect(cles, names(x))) x[[n]][!is.na(x[[n]])] <- paste0(prefixe, x[[n]][!is.na(x[[n]])])
    x
  })
}
# un cas par reconnaissance de l'IAD, nommés <nom>.<reconnaissance>
recs_443 <- function(nom, b) stats::setNames(lapply(rec_443, function(f) f(b)), paste0(nom, ".", names(rec_443)))
# cas des unités sans dossier (#445 ; spécification de B6b, § 5.6, § 10.2) : `sde1`, SN1 sans dossier double effet ;
# `pendant`, SN21 non instruit, sans famille
pendant_445 <- function(b) { b <- poser6(b, "sinistres", "id_sinistre", "SN21", "date_instruction", D(NA)); b$famille <- b$famille[!(b$famille$id_sinistre %in% "SN21"), ]; b }
sans_sn21_445 <- function(b) { b <- sans_dossier_443(b); b$sinistres <- b$sinistres[b$sinistres$id_sinistre != "SN21", ]; b$famille <- b$famille[!(b$famille$id_sinistre %in% "SN21"), ]; b }
b_sde1 <- sans_dossier_443(b_443, "DE1")
b_sde1$evenements <- b_sde1$evenements[!(b_sde1$evenements$id_dossier %in% "DE1"), ]
# unité non instruite sans conjoint retenu (`0.1.19`, § 5.6, « Qui lit ») : `lit`, SN21 sans famille, DE1 clos ; `lit_concubin`,
# seule ligne non visée ; `lit_avant`, conjoint mort avant l'assuré ; `lit_plusieurs`, deux conjoints (`0.1.21`, M1482) ; `lit_inconnue`, second_deces de personne inconnue sur DE1 ; `lit_iad`, SN1 sans famille, DF21 clos ;
# `majeurs`, SN21 non instruit, conjoint vivant et enfants nés en 1995 : fin de la garantie réelle avant le fait, non lu
b_lit <- pendant_445(sans_dossier_443(clos_443(b_mn, "DE1")))
conjoint_lit <- function(id, deces, b = b_lit) copier_443(b, "famille", "id_membre", "MN1C", id_membre = id, id_sinistre = "SN21", date_deces = D(deces), date_saisie = D("2025-10-15"))
b_lit_inconnue <- pendant_445(sd_443(b_seul, "DE1"))
b_lit_inconnue$famille <- b_lit_inconnue$famille[b_lit_inconnue$famille$id_membre != "MN1C", ]
b_lit_iad <- poser6(membre_443(clos_443(b_sde1, "DF21"), "MF1C", "date_deces", D("2025-11-01")), "sinistres", "id_sinistre", "SN1", "date_instruction", D(NA))
b_lit_iad$famille <- b_lit_iad$famille[!(b_lit_iad$famille$id_sinistre %in% "SN1"), ]
b_majeurs <- nes_443(poser6(sans_dossier_443(clos_443(b_mn, "DE1")), "sinistres", "id_sinistre", "SN21", "date_instruction", D(NA)), c("MF11", "MF12"), "1995-01-01")
cas_445 <- c(
  recs_443("lit", b_lit), list(lit_concubin = copier_443(b_lit, "famille", "id_membre", "MN1C", id_membre = "MF1C", id_sinistre = "SN21", lien = "concubin", date_deces = D(NA), date_saisie = D("2025-10-15")),
                               lit_avant = conjoint_lit("MF1C", "2025-06-01"), lit_plusieurs = conjoint_lit("MF1D", NA, conjoint_lit("MF1C", NA)),
                               lit_inconnue = b_lit_inconnue, lit_iad = b_lit_iad, majeurs = b_majeurs),
  recs_443("iad_unite", sans_sn21_445(b_sde1)), recs_443("iad_clos", sans_sn21_445(clos_443(b_443, "DE1"))),
  recs_443("aucun_pendant", pendant_445(sans_dossier_443(b_sde1))), recs_443("ouvert_pendant", pendant_445(b_seul)),
  recs_443("clos_pendant", pendant_445(clos_443(b_seul, "DE1"))), list(verse_pendant = pendant_445(verse_443(b_seul, "DE1", "2025-06-01"))),
  list(ki_unite = sd_443(b_seul, "DE1"), miroir = membre_443(b_sde1, "MN1C", "date_deces", D("2025-11-01"))),
  recs_443("de1_nul", pendant_445(membre_443(b_seul, "MN1C", "lien", "concubin"))), recs_443("df21_nul", membre_443(b_sde1, "MF1C", "lien", "concubin")),
  list(df21_refus = clos_443(b_sde1, "DF21", "refus"), sn21_nul = membre_443(sans_dossier_443(b_sde1), "MF1C", "lien", "concubin")))
cas_443 <- c(
  recs_443("iad1", iad_443()), list(iad6 = iad_443(k = 6)),
  recs_443("dir", b_dir), recs_443("inv", b_inv), list(dir_exclu = b_dir),
  recs_443("deux", b_443), recs_443("seul", b_seul), list(clos = clos_443(b_443, "DE1", effet = "2025-06-01")),
  recs_443("ki", b_ki), recs_443("kd", b_kd), list(kd_famille = membre_443(b_443, "MF1C", "date_deces", D("2025-11-01"))),
  recs_443("kk", b_kk), recs_443("vkd", verse_443(b_kd, "DE1", "2025-12-01")), recs_443("vki", verse_443(b_ki, "DF21", "2025-12-01")),
  recs_443("f1", b_f1), list(f1_sd = sd_443(b_f1, "DE1", "2025-06-01")), recs_443("f2", b_f2),
  # conjoint né le 1990-03-03, mort entre l'IAD et le décès (famille de SN21) : autre personne, decede_avant ; fait du
  # premier conjoint lu par DF21 malgré l'identifiant de l'assuré lui-même saisi pour lui (#436)
  list(mort_avant = membre_443(membre_443(b_443, "MF1C", "date_naissance", D("1990-03-03")), "MF1C", "date_deces", D("2025-06-01")),
       assure_lu = an_vivant_443(b_f2, c("AN1", "ANV"))),
  cas_445,
  recs_443("nv", b_nv), recs_443("nv_de1", membre_443(b_443, "MN1C", "lien", "concubin")),
  list(seul_famille = membre_443(b_seul, "MF1C", "date_deces", D("2025-11-01")),
       rem = b_r,
       rem_ki = membre_443(b_ki, "MF1C", "date_naissance", D("1990-03-03")),
       rem_clos = clos_443(membre_443(membre_443(b_443, "MF1C", "date_naissance", D("1990-03-03")), "MF1C", "date_deces", D("2025-11-01")), "DF21"),
       nais_mf = membre_443(b_f2, "MF1C", "date_naissance", D(NA)),
       nais_mn = membre_443(b_f2, "MN1C", "date_naissance", D(NA)),
       vivant = an_vivant_443(b_r),
       id_differents = an_vivant_443(b_f2, c("ANV", "ANW")),
       id_assure = membre_443(membre_443(b_f2, "MN1C", "id_assure_membre", "AN1"), "MF1C", "id_assure_membre", "AN1"),
       fin_garantie = nes_443(b_f2, c("MF11", "MF12"), "2007-10-20"),
       hors_garantie = nes_443(b_kd, c("MF11", "MF12"), "2007-10-01"),
       sans_droit = membre_443(b_nv, "MN1C", "lien", "concubin"),
       ii = b_ii, ii_reconnue = b_i2r, ii_capital = sd_443(b_ii, "DG22")))
prefixe_443 <- stats::setNames(sprintf("K%02d_", seq_along(cas_443)), names(cas_443))
b_reunie <- local({
  x <- unname(Map(function(b, nom) copie_443(b, if (nom == "iad6") "AN6" else "AN1", prefixe_443[[nom]]), cas_443, names(cas_443)))
  b <- b6
  for (t in names(x[[1L]])) b[[t]] <- do.call(rbind, c(list(b6[[t]]), lapply(x, `[[`, t)))
  b
})
# sous n_ouvre_pas, la probabilité ne varie qu'une fois : E1 la déclare (0,4), E2 aussi (1) ; son absence, sous E1, est
# calculée dans la première vérification (une erreur n'y arrête pas les suivantes)
plans_r443 <- list(E1.p04 = plan_443(p = 0.4), E1.p1 = plan_443(), E2.p04 = plan_443(p = 0.4, nom = E2_443), E2.p1 = plan_443(nom = E2_443),
                   E1.n = plan_443("n_ouvre_pas", 0.4), E2.n = plan_443("n_ouvre_pas", nom = E2_443))
# dir_exclu : DE1 exclu pour engagement
exclu_443 <- function(v) exclure6(v, "dossiers", paste0(prefixe_443[["dir_exclu"]], "DE1"))
r_443 <- postes_443(b_reunie, plans_r443, exclu_443, c(P123, P45))
ouvre_443 <- c("E1.p04", "E1.p1", "E2.p04", "E2.p1")
non_443 <- c("E1.n", "E2.n")
tous_443 <- c(ouvre_443, non_443)
# zéros exacts : leur position est comparée à l'identique
z_443 <- function(x) list(x, x %in% 0)
# montants attendus d'un dossier, sous E1 et E2
a_443 <- function(e1, e2 = e1) list(E1 = e1, E2 = e2)
# montants obtenus et attendus de DE1 puis DF21, pour les cas `cas` sous les plans `plans`
attendre_443 <- function(cas, plans, de1, df21) {
  obtenu <- lapply(stats::setNames(nm = cas), function(k) lapply(stats::setNames(nm = plans), function(j)
    z_443(unlist(lapply(paste0(prefixe_443[[k]], c("DE1", "DF21")), part_443, x = r_443[[j]])))))
  attendu <- lapply(stats::setNames(nm = cas), function(k) lapply(stats::setNames(nm = plans), function(j)
    z_443(c(de1[[substr(j, 1L, 2L)]], df21[[substr(j, 1L, 2L)]]))))
  list(obtenu, attendu)
}
verifier_montants_443 <- function(nom, ...) {
  x <- list(...)
  verifier_egal(nom, lapply(x, `[[`, 1L), lapply(x, `[[`, 2L), tolerance = TOL)
}
recs_noms_443 <- function(nom, recs = names(rec_443)) paste0(nom, ".", recs)
# poste d'un cas : ses dossiers et ses indicateurs, préfixe retiré
cas_de_443 <- function(x, k) {
  pre <- prefixe_443[[k]]
  lapply(x, function(y) {
    i <- y$indicateurs[grepl(pre, y$indicateurs$detail, fixed = TRUE), ]
    i$detail <- gsub(pre, "", i$detail, fixed = TRUE)
    d <- y$dossiers[startsWith(y$dossiers$id_dossier, pre), ]
    d$id_dossier <- sub(pre, "", d$id_dossier, fixed = TRUE)
    list(dossiers = d, indicateurs = i)
  })
}
lignes_cas_443 <- function(k, plan = "E1.p1", codes = codes_443) lignes_443(cas_de_443(r_443[[plan]], k), codes)

# montants des dossiers à r = 1 (spécification de B6b, § 10.1) : ordinaire, DE1 et DF21 ; DF21 avec le second conjoint ;
# en capital dû ; second décès du 2025-06-01 sur DE1
de1_o <- a_443(c(5037.9969196014, 410.7902336976, NA), c(5290.6058081944, 410.2887820437, NA))
df21_o <- a_443(c(4951.0522991920, 96.3332810703, NA), c(5199.3017202662, 96.2231933112, NA))
df21_r <- a_443(c(2639.4046863176, 38.5102501044, NA), c(2775.1252782122, 38.4662413559, NA))
de1_k <- a_443(c(NA, NA, 124245.8323726027), c(NA, NA, 124501.1320281629))
df21_k <- a_443(c(NA, NA, 121797.6986301370), c(NA, NA, 122047.9678738975))
de1_f <- a_443(c(NA, NA, 125800.5989227397), c(NA, NA, 126059.0933040878))
nul_443 <- a_443(c(0, 0, NA))
nul_k <- a_443(c(NA, NA, 0))
absent_443 <- a_443(c(NA_real_, NA_real_, NA_real_))
de1_p04 <- a_443(c(2015.1987678406, 164.3160934790, NA))

verifier_egal("base réunie : aucun poste arrêté, six plans ; sous n_ouvre_pas, probabilité déclarée ou absente : mêmes résultats",
              list(unique(unlist(lapply(r_443, arrets_443))), identical(r_443$E1.n[P123], postes_443(b_reunie, list(plan_443("n_ouvre_pas", NA)), exclu_443)[[1L]])),
              list("NA ", TRUE))
# les dossiers de b6, sans IAD, sont lus à côté des cas : ce que les totaux complets vérifiaient pour chaque cas
de_b6_443 <- function(lire) lapply(stats::setNames(nm = names(plans_r443)), function(j) lapply(c(P1_6, P2_6, P3_6), function(p)
  lire(r_443[[j]][[p]]$dossiers, dos_p6(if (startsWith(j, "E1")) r1 else r2, p))))
# nombre de lignes de l'IAD qui ne sont pas d'un cas (préfixe « Knn_ »)
hors_cas_443 <- function(r) sum(vapply(r, function(x) sum(vapply(x, function(y) sum(y$indicateurs$regle %in% codes_443 & !grepl("K[0-9]{2}_", y$indicateurs$detail)), 0)), 0))
verifier_egal("base réunie : les dossiers de b6 gardent leurs montants de E1 et de E2, sans ligne de l'IAD, six plans",
              list(de_b6_443(function(x, y) z_443(x$montant[match(y$id_dossier, x$id_dossier)])), hors_cas_443(r_443)),
              list(de_b6_443(function(x, y) z_443(y$montant)), 0), tolerance = TOL)
verifier_montants_443("§ 5.3, SN1 en iad, DE1 : r = 1, p = 0,4 et n_ouvre_pas ; IAD reconnue : r = 1 sous p = 0,4 ; IAD non reconnue : montant entier",
                      attendre_443("iad1.en_cours", "E1.p1", de1_o, absent_443), attendre_443("iad1.en_cours", "E1.p04", de1_p04, absent_443),
                      attendre_443("iad1.en_cours", "E1.n", nul_443, absent_443),
                      attendre_443(recs_noms_443("iad1", c("reconnue", "non_reconnue")), "E1.p04", de1_o, absent_443))
verifier_egal("§ 5.3, SN6 en iad, second décès connu (DE6) : r = 1, p = 0,4 et n_ouvre_pas",
              lapply(c("E1.p1", "E1.p04", "E1.n"), function(j) z_443(part_443(r_443[[j]], paste0(prefixe_443[["iad6"]], "DE6")))),
              lapply(list(c(NA, NA, 159759.7997489589), c(NA, NA, 63903.9198995836), c(NA, NA, 0)), z_443), tolerance = TOL)
x_p4 <- postes_443(iad_443(), list(plan_443(p = 0.4)))[[1L]]
x_b6 <- postes_443(b6, list(plan_443()))[[1L]]
verifier_egal("p = 0,4 : lignes iad_assimilee de DE1, r et part restituée ; statut jugement_expert ; probabilité et valeur actuelle pondérées, flux inchangé, somme égale au montant",
              { e4 <- x_p4[[1L]]$echeanciers; e0 <- x_b6[[1L]]$echeanciers
                k <- e4$cle == "DE1"
                list(lignes_443(x_p4), x_p4[[1L]]$dossiers$statut_resultat[x_p4[[1L]]$dossiers$id_dossier == "DE1"], identical(e4$flux, e0$flux),
                     e4$probabilite[k], sum(e4$valeur_actuelle[k]), identical(e4[!k, ], e0[!k, ])) },
              { e0 <- x_b6[[1L]]$echeanciers
                list(list(l_443(c(P1_6, P2_6), "iad_assimilee", "id_dossier=DE1", 0.4), c(2015.1987678406, 164.3160934790)), "jugement_expert", TRUE,
                     0.4 * e0$probabilite[e0$cle == "DE1"], 2015.1987678406, TRUE) }, tolerance = TOL)


verifier_montants_443("§ 10.1, direct (DE1 versé, DF21 ouvert) et inverse (DE1 ouvert, DF21 versé) : DE1 et DF21, deux effets, trois reconnaissances, p = 0,4 et 1",
                      attendre_443(recs_noms_443("dir"), tous_443, absent_443, nul_443), attendre_443(recs_noms_443("inv"), tous_443, nul_443, absent_443))
verifier_montants_443("§ 10.1, deux dossiers ouverts : reconnue, DE1 ; en cours et non reconnue, DF21 ; n_ouvre_pas, DF21",
                      attendre_443("deux.reconnue", ouvre_443, de1_o, nul_443), attendre_443(recs_noms_443("deux", c("en_cours", "non_reconnue")), ouvre_443, nul_443, df21_o),
                      attendre_443(recs_noms_443("deux"), non_443, nul_443, df21_o))
verifier_montants_443("§ 10.1, DE1 seul, SN21 couvert sans dossier double effet (M1458, M1461) : DE1 gardé, r = 1 sous p = 0,4 ; n_ouvre_pas : 0",
                      attendre_443(recs_noms_443("seul"), ouvre_443, de1_o, absent_443), attendre_443("seul.en_cours", non_443, nul_443, absent_443))
verifier_egal("§ 10.1, DE1 seul, lignes sous p = 0,4 ; SN21 compté dans dossiers_potentiels, cause droit_porte_ailleurs (base du seul cas : décompte de toute la base)",
              { x <- postes_443(b_seul, list(plan_443(p = 0.4)), postes = c(P123, P4_6))[[1L]]; c(lignes_443(x), lignes_443(x, "dossiers_potentiels"), list(x[[P4_6]]$dossiers$id_dossier)) },
              list(l_443(c(P1_6, P2_6), "iad_assimilee", "id_dossier=DE1", 1), c(5037.9969196014, 410.7902336976),
                   l_443(P4_6, "dossiers_potentiels", "cause=droit_porte_ailleurs;non_valorises", NA, TRUE), 1, c("SN18|GE1", "SN19|GE1")),
              tolerance = TOL)
# couverture lue sur l'affiliation (§ 1.2) : AF1 finie le 2025-08-31, D11a déclaré ; contrat CE1 fini, affiliation ouverte
fin_af_443 <- function(b) { k <- b$affiliations$id_affiliation == "AF1"; b$affiliations$date_fin[k] <- b$affiliations$date_saisie_fin[k] <- D("2025-08-31"); b$affiliations$motif_fin[k] <- "resiliation_contrat"; b }
fin_ct_443 <- function(b) { k <- b$contrats$id_contrat == "CE1"; b$contrats$date_fin[k] <- D("2025-08-31"); b$contrats$motif_fin[k] <- "resiliation_adherent"; b$contrats$date_saisie_fin[k] <- D("2025-08-15"); b }
d11_443 <- function(action) function(p) { p$donnees$exclusions <- lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D11a", famille = f, action = action)); p }
verifier_egal("§ 10.1, affiliation AF1 finie avant le décès, D11a `conserver` ou `exclure`, contrat fini ou non : décès non couvert, r = p = 0,4 ; contrat fini seul : décès couvert, r = 1",
              list(lapply(c("conserver", "exclure"), function(a) { x <- postes_443(fin_af_443(b_seul), list(plan_443(p = 0.4, f = d11_443(a))))[[1L]]; c(list(part_443(x, "DE1")), total_443(x), lignes_443(x)) }),
                   part_443(postes_443(fin_ct_443(fin_af_443(b_seul)), list(plan_443(p = 0.4, f = d11_443("conserver"))))[[1L]], "DE1"),
                   { x <- postes_443(fin_ct_443(b_seul), list(plan_443(p = 0.4)))[[1L]]; list(part_443(x, "DE1"), total_443(x)) }),
              { nc <- c(2015.1987678406, 164.3160934790, NA)
                list(rep(list(list(nc, 662009.0320408699, l_443(c(P1_6, P2_6), "iad_assimilee", "id_dossier=DE1", 0.4), nc[1:2])), 2L), nc,
                     list(c(5037.9969196014, 410.7902336976, NA), 665278.3043328493)) }, tolerance = TOL)

verifier_egal("§ 10.1, lignes : direct (DF21), inverse sous n_ouvre_pas (DE1, aucune iad_sans_effet), deux ouverts reconnue (DE1 gardé), en cours, n_ouvre_pas ; montants écartés à r = 1",
              list(lignes_cas_443("dir.en_cours"), lignes_cas_443("inv.en_cours", "E1.n"), lignes_cas_443("deux.reconnue", "E1.p04"),
                   lignes_cas_443("deux.en_cours", "E1.p04"), lignes_cas_443("deux.en_cours", "E1.n"), lignes_cas_443("seul.non_reconnue", "E1.p04")),
              { de1 <- c(5037.9969196014, 410.7902336976); df <- c(4951.0522991920, 96.3332810703); pp <- c(P1_6, P2_6)
                list(list(l_443(pp, "double_effet_deja_verse", "id_dossier=DF21;dossier_verse=DE1;motif_cloture=regle", NA, TRUE), df),
                     list(l_443(pp, "double_effet_deja_verse", "id_dossier=DE1;dossier_verse=DF21;motif_cloture=regle", NA, TRUE), de1),
                     list(l_443(rep(pp, each = 2L), rep(c("iad_suivie_deces", "iad_assimilee"), 2L), rep(c("id_dossier=DF21;dossier_retenu=DE1", "id_dossier=DE1"), 2L), rep(c(NA, 1), 2L)),
                          c(df[1L], de1[1L], df[2L], de1[2L])),
                     list(l_443(pp, "iad_suivie_deces", "id_dossier=DE1;dossier_retenu=DF21"), de1), list(l_443(pp, "iad_sans_effet", "id_dossier=DE1"), de1),
                     list(l_443(pp, "iad_non_reconnue", "id_dossier=DE1", NA, TRUE), de1)) }, tolerance = TOL)
verifier_montants_443("§ 10.1, contre-épreuve : DE1 clos `sans_suite`, DF21 garde sa valeur ; dossier versé exclu pour engagement : pas une preuve de paiement",
                      attendre_443("clos", tous_443, absent_443, df21_o), attendre_443("dir_exclu", "E1.p1", absent_443, df21_o))
verifier_egal("§ 10.1, contre-épreuve : DE1 clos `sans_suite`, aucune ligne", lignes_cas_443("clos"), list(character(0), numeric(0)))

# § 10.1, dossiers en capital dû (M1466, M1467)
verifier_montants_443("§ 10.1, capital dû sur l'IAD : ouvre, DE1 ; n_ouvre_pas, DF21, capital entier (M1469)",
                      attendre_443(recs_noms_443("ki"), ouvre_443, de1_k, nul_443), attendre_443(recs_noms_443("ki"), non_443, nul_k, df21_k))
verifier_montants_443("§ 10.1, capital dû sur le décès, deux effets : DF21 ; par la seule famille de SN21 : mêmes montants",
                      attendre_443(recs_noms_443("kd"), tous_443, nul_443, df21_k), attendre_443("kd_famille", tous_443, nul_443, df21_k))
verifier_montants_443("§ 10.1, deux capitaux dus : reconnue, DE1 ; en cours et non reconnue, DF21 ; n_ouvre_pas, DF21",
                      attendre_443("kk.reconnue", ouvre_443, de1_k, nul_k), attendre_443(recs_noms_443("kk", c("en_cours", "non_reconnue")), ouvre_443, nul_k, df21_k),
                      attendre_443(recs_noms_443("kk"), non_443, nul_k, df21_k))
verifier_montants_443("§ 10.1, un capital versé, l'autre dossier en capital dû : 0, deux effets, trois reconnaissances",
                      attendre_443(recs_noms_443("vkd"), tous_443, absent_443, nul_k), attendre_443(recs_noms_443("vki"), tous_443, nul_k, absent_443))
verifier_egal("lignes des capitaux dus : DF21 écarté, deux lignes, DE1 gardé, une ; n_ouvre_pas, DE1 une ligne et DF21 en capital dû, source autre_evenement ; deux capitaux dus ; versé et capital dû",
              { f <- function(...) lignes_cas_443(..., codes = c(codes_443, "second_deces_connu_ailleurs"))
                list(f("ki.en_cours"), f("ki.en_cours", "E1.n"), f("kk.en_cours"), f("vkd.en_cours")) },
              { de <- 124245.8323726027; df <- 121797.6986301370; pp <- c(P1_6, P2_6); dfo <- c(4951.0522991920, 96.3332810703)
                list(list(l_443(c(pp, P3_6), c(rep("iad_suivie_deces", 2L), "iad_assimilee"), c(rep("id_dossier=DF21;dossier_retenu=DE1", 2L), "id_dossier=DE1"), c(NA, NA, 1)), c(dfo, de)),
                     list(l_443(P3_6, c("second_deces_connu_ailleurs", "iad_sans_effet"), c("id_dossier=DF21;source=autre_evenement;date_second_deces=2025-11-01;id_sinistre=SN1", "id_dossier=DE1")), c(df, de)),
                     list(l_443(P3_6, "iad_suivie_deces", "id_dossier=DE1;dossier_retenu=DF21"), de),
                     list(l_443(P3_6, "double_effet_deja_verse", "id_dossier=DF21;dossier_verse=DE1;motif_cloture=regle", NA, TRUE), df)) }, tolerance = TOL)

# § 10.1, second décès lu d'un événement à l'autre et dossier sans droit (M1469, M1470)
verifier_montants_443("§ 10.1, conjoint mort entre l'IAD et le décès, famille de SN21 : ouvre, DE1, capital entier ; n_ouvre_pas, aucun porteur ; second_deces de cette date sur DE1 : mêmes montants",
                      attendre_443(recs_noms_443("f1"), ouvre_443, de1_f, a_443(c(0, NA, NA))), attendre_443(recs_noms_443("f1"), non_443, nul_443, a_443(c(0, NA, NA))),
                      attendre_443("f1_sd", ouvre_443, de1_f, a_443(c(0, NA, NA))))
verifier_egal("DE1 gardé, second décès lu de SN21 : dans capitaux_dus seul, 125 800,60, jugement_expert, date du second décès ; DF21 à 0, lignes iad_suivie_deces et sans_conjoint_survivant",
              { x <- cas_de_443(r_443$E1.p04, "f1.en_cours"); d <- x[[P3_6]]$dossiers; d <- d[d$id_dossier == "DE1", ]
                list(part_443(x, "DE1"), part_443(x, "DF21"), d$etat, d$date_entree_etat, d$statut_resultat, lignes_443(x), grep("DE1;", lignes_du6(x[[P3_6]], "second_deces_connu_ailleurs"), value = TRUE),
                     lignes_du6(x[[P1_6]], "sans_conjoint_survivant")) },
              list(c(NA, NA, 125800.5989227397), c(0, NA, NA), "conjoint_decede", D("2025-06-01"), "jugement_expert",
                   list(l_443(c(P1_6, P3_6), c("iad_suivie_deces", "iad_assimilee"), c("id_dossier=DF21;dossier_retenu=DE1", "id_dossier=DE1"), c(NA, 1)), c(0, 125800.5989227397)),
                   "id_dossier=DE1;source=autre_evenement;date_second_deces=2025-06-01;id_sinistre=SN21", "id_dossier=DF21;cause=decede_avant"), tolerance = TOL)
verifier_montants_443("§ 10.1, second décès lu de la famille de SN1, DE1 clos `sans_suite` : DF21, capital entier, deux effets",
                      attendre_443(recs_noms_443("f2"), tous_443, absent_443, df21_k))
verifier_egal("§ 10.1, second décès lu de la famille de SN1 : second_deces_dossier_clos de DE1 toujours émise",
              lignes_du6(cas_de_443(r_443$E1.p1, "f2.en_cours")[[P3_6]], "second_deces_dossier_clos"),
              "id_dossier=DE1;source=famille;date_second_deces=2025-11-01;motif_cloture=sans_suite")
verifier_montants_443("§ 10.1, conjoint de SN21 non visé : ouvre, DE1 (M1470) ; n_ouvre_pas, aucun ; conjoint de SN1 non visé : DF21, deux effets",
                      attendre_443(recs_noms_443("nv"), ouvre_443, de1_o, a_443(c(0, NA, NA))), attendre_443(recs_noms_443("nv"), non_443, nul_443, a_443(c(0, NA, NA))),
                      attendre_443(recs_noms_443("nv_de1"), tous_443, a_443(c(0, NA, NA)), df21_o))
verifier_egal("§ 10.1, conjoint de SN21 non visé : lignes", lignes_cas_443("nv.en_cours"),
              list(l_443(c(P1_6, P1_6, P2_6), c("iad_suivie_deces", "iad_assimilee", "iad_assimilee"), c("id_dossier=DF21;dossier_retenu=DE1", rep("id_dossier=DE1", 2L)), c(NA, 1, 1)),
                        c(0, 5037.9969196014, 410.7902336976)), tolerance = TOL)
# unités sans dossier (#445 ; § 5.6, « Table des cas », et § 10.2, rang 4b, point 6) : montants d'une unité dans les deux
# postes des dossiers à ouvrir (NA : absente), sous E1 et E2 ; E2 compte SN1 et SN21 instruits (D14 `signalement`)
unite_445 <- function(cas, plans, unite, attendu) {
  obtenu <- lapply(stats::setNames(nm = cas), function(k) lapply(stats::setNames(nm = plans), function(j) z_443(unname(vapply(r_443[[j]][P45], function(y)
    y$dossiers$montant[match(paste0(prefixe_443[[k]], unite), y$dossiers$id_dossier)], 0)))))
  list(obtenu, lapply(stats::setNames(nm = cas), function(k) lapply(stats::setNames(nm = plans), function(j) z_443(attendu[[substr(j, 1L, 2L)]]))))
}
rien_445 <- a_443(c(NA_real_, NA_real_))
beta_445 <- a_443(c(5004.2092546752, 1269.1660027365), NULL)
beta_p04 <- a_443(c(2001.6837018701, 507.6664010946), NULL)
gamma_445 <- a_443(c(14585.0626793219, 80.6107256683), c(16428.3917522341, 80.5149206751))
kd_445 <- a_443(c(NA, 121797.6986301370), NULL)
E1_ouvre <- c("E1.p04", "E1.p1")
verifier_montants_443("§ 5.6, IAD sans décès ni dossier double effet : unité SN1|GE1, reconnue, r = 1 ; en cours, r = p ; non reconnue ou n_ouvre_pas, aucune ; dossier clos sans paiement : aucune",
                      unite_445("iad_unite.reconnue", E1_ouvre, "SN1|GE1", beta_445), unite_445("iad_unite.en_cours", "E1.p1", "SN1|GE1", beta_445),
                      unite_445("iad_unite.en_cours", "E1.p04", "SN1|GE1", beta_p04), unite_445("iad_unite.non_reconnue", E1_ouvre, "SN1|GE1", rien_445),
                      unite_445(recs_noms_443("iad_unite"), "E1.n", "SN1|GE1", rien_445), unite_445(recs_noms_443("iad_clos"), tous_443, "SN1|GE1", rien_445))
verifier_montants_443("§ 5.6, IAD puis décès non instruit, une seule unité : aucun dossier, celle de l'IAD si elle est reconnue, du décès sinon et sous n_ouvre_pas ; DE1 ouvert, aucune, sauf n_ouvre_pas ; DE1 clos sans paiement, aucune si l'IAD est reconnue ; capital versé, aucune",
                      unite_445("aucun_pendant.reconnue", E1_ouvre, "SN1|GE1", beta_445), unite_445("aucun_pendant.reconnue", ouvre_443, "SN21|GE1", rien_445),
                      unite_445(recs_noms_443("aucun_pendant", c("en_cours", "non_reconnue")), tous_443, "SN21|GE1", gamma_445),
                      unite_445(recs_noms_443("aucun_pendant", c("en_cours", "non_reconnue")), tous_443, "SN1|GE1", rien_445),
                      unite_445(recs_noms_443("aucun_pendant"), non_443, "SN21|GE1", gamma_445),
                      attendre_443(recs_noms_443("ouvert_pendant"), ouvre_443, de1_o, absent_443), unite_445(recs_noms_443("ouvert_pendant"), ouvre_443, "SN21|GE1", rien_445),
                      attendre_443(recs_noms_443("ouvert_pendant"), non_443, nul_443, absent_443), unite_445(recs_noms_443("ouvert_pendant"), non_443, "SN21|GE1", gamma_445),
                      unite_445("clos_pendant.reconnue", ouvre_443, "SN21|GE1", rien_445), unite_445(recs_noms_443("clos_pendant", c("en_cours", "non_reconnue")), tous_443, "SN21|GE1", gamma_445),
                      unite_445("verse_pendant", tous_443, "SN21|GE1", rien_445))
verifier_montants_443("§ 10.2, second décès connu (M1468, M1469) : par la famille de SN21, unité SN21|GE1 dans le second poste seul, DE1 à 0 ; E2, D14 `signalement` : DE1, capital entier ; n_ouvre_pas, second_deces sur DE1 : unité SN21|GE1 ; par la famille de SN1, sans dossier : unité SN1|GE1, DF21 à 0",
                      attendre_443("seul_famille", c(E1_ouvre, "E1.n"), nul_443, absent_443), unite_445("seul_famille", c(E1_ouvre, "E1.n"), "SN21|GE1", kd_445),
                      attendre_443("seul_famille", c("E2.p04", "E2.p1"), de1_k, absent_443), unite_445("seul_famille", c("E2.p04", "E2.p1"), "SN21|GE1", rien_445),
                      attendre_443("ki_unite", "E1.n", nul_k, absent_443), unite_445("ki_unite", "E1.n", "SN21|GE1", kd_445),
                      attendre_443("ki_unite", ouvre_443, de1_k, absent_443), unite_445("ki_unite", ouvre_443, "SN21|GE1", rien_445),
                      attendre_443("miroir", E1_ouvre, absent_443, nul_443), unite_445("miroir", E1_ouvre, "SN1|GE1", a_443(c(NA, 124245.8323726027), NULL)),
                      attendre_443("miroir", "E1.n", absent_443, df21_k))
verifier_montants_443("§ 10.2, M1471 : DE1 sans droit, SN21 non instruit : unité SN21|GE1, sauf IAD reconnue (M1472) ; DF21 sans droit, IAD reconnue : unité SN1|GE1",
                      unite_445(recs_noms_443("de1_nul", c("en_cours", "non_reconnue")), tous_443, "SN21|GE1", gamma_445), unite_445("de1_nul.reconnue", ouvre_443, "SN21|GE1", rien_445),
                      attendre_443(recs_noms_443("de1_nul"), tous_443, a_443(c(0, NA, NA)), absent_443),
                      unite_445("df21_nul.reconnue", E1_ouvre, "SN1|GE1", beta_445), attendre_443(recs_noms_443("df21_nul"), tous_443, absent_443, a_443(c(0, NA, NA))))
verifier_montants_443("§ 10.2, M1472, IAD en cours, décès sans droit (dossier sans droit, dossier clos `refus`, sinistre instruit sans droit) : unité SN1|GE1 au poids p ; IAD non reconnue : aucune",
                      unite_445(c("df21_nul.en_cours", "df21_refus", "sn21_nul"), "E1.p1", "SN1|GE1", beta_445), unite_445(c("df21_nul.en_cours", "df21_refus", "sn21_nul"), "E1.p04", "SN1|GE1", beta_p04),
                      unite_445("df21_nul.non_reconnue", E1_ouvre, "SN1|GE1", rien_445))
plein_445 <- a_443(c(NA, 116722.7945205479), c(NA, 116962.6358791518))
verifier_montants_443("§ 10.2 (`0.1.19`, M1469), unité non instruite sans conjoint retenu : capital entier au second poste seul, trois reconnaissances (IAD reconnue comprise), deux effets ; lien non visé, conjoint mort avant l'assuré, deux conjoints (M1482) ; personne inconnue, n_ouvre_pas ; unité de l'IAD, r = 1 sous p = 0,4 ; enfants majeurs, garantie finie avant le fait : non lu, valeur ordinaire",
                      unite_445(c(recs_noms_443("lit"), "lit_concubin", "lit_avant", "lit_plusieurs"), tous_443, "SN21|GE1", plein_445), unite_445("lit_inconnue", non_443, "SN21|GE1", plein_445), attendre_443("lit_inconnue", non_443, nul_k, absent_443),
                      unite_445("lit_iad", ouvre_443, "SN1|GE1", a_443(c(NA, 119068.9226904110), c(NA, 119313.5848603228))), unite_445("majeurs", tous_443, "SN21|GE1", gamma_445))
verifier_egal("mêmes cas, lignes : identite=non_verifiee, dépassement ; iad_sans_effet de DE1, montant écarté de ses seules données",
              { f <- function(k, plan) lignes_cas_443(k, plan, c(codes_443, "second_deces_connu_ailleurs")); list(f("lit.en_cours", "E1.p04"), f("lit_inconnue", "E1.n"), f("lit_iad", "E1.p04")) },
              { l <- function(id, sinistre) l_443(P5_6, "second_deces_connu_ailleurs", paste0("id_dossier=", id, ";source=autre_evenement;date_second_deces=2025-11-01;id_sinistre=", sinistre, ";identite=non_verifiee"), NA, TRUE)
                list(list(l("SN21|GE1", "SN1"), 116722.7945205479), list(c(l_443(P3_6, "iad_sans_effet", "id_dossier=DE1"), l("SN21|GE1", "SN1")), c(103538.1936438356, 116722.7945205479)),
                     list(c(l("SN1|GE1", "SN21"), l_443(P5_6, "iad_assimilee", "id_dossier=SN1|GE1", 1)), rep(119068.9226904110, 2L))) }, tolerance = TOL)
verifier_egal("lignes (§ 8.5) : DE1 écarté au profit d'une unité, deux lignes, dossier_retenu sa clé ; n_ouvre_pas, iad_sans_effet ; DF21 sans droit et unité de l'IAD, valeur_regle p ; second décès de l'unité, lu de sa famille, puis d'un autre sinistre",
              { f <- function(...) lignes_cas_443(..., codes = c(codes_443, "second_deces_connu_ailleurs"))
                list(f("seul_famille", "E1.p04"), f("ki_unite", "E1.n"), f("df21_nul.en_cours", "E1.p04")) },
              { pp <- c(P1_6, P2_6); de1 <- c(5037.9969196014, 410.7902336976)
                list(list(c(l_443(pp, "iad_suivie_deces", "id_dossier=DE1;dossier_retenu=SN21|GE1"), l_443(P5_6, "second_deces_connu_ailleurs", "id_dossier=SN21|GE1;source=famille;date_second_deces=2025-11-01")), c(de1, 121797.6986301370)),
                     list(c(l_443(P3_6, "iad_sans_effet", "id_dossier=DE1"), l_443(P5_6, "second_deces_connu_ailleurs", "id_dossier=SN21|GE1;source=autre_evenement;date_second_deces=2025-11-01;id_sinistre=SN1")), c(124245.8323726027, 121797.6986301370)),
                     list(c(l_443(P1_6, "iad_suivie_deces", "id_dossier=DF21;dossier_retenu=SN1|GE1"), l_443(P45, "iad_assimilee", "id_dossier=SN1|GE1", 0.4)), c(0, 2001.6837018701, 507.6664010946))) }, tolerance = TOL)
verifier_egal("base réunie, invariants (§ 8.6) : aucune clé commune aux postes des dossiers et à ceux des dossiers à ouvrir ; mêmes unites_sans_dossier dans les deux ; somme des valeurs actuelles égale au montant de chaque poste",
              lapply(r_443, function(x) {
                ids <- function(p) unlist(lapply(x[p], function(y) y$dossiers$id_dossier))
                as.double(c(length(intersect(ids(P123), ids(P45))), !identical(x[[P4_6]]$unites_sans_dossier, x[[P5_6]]$unites_sans_dossier), length(setdiff(ids(P45), x[[P4_6]]$unites_sans_dossier$cle)),
                  max(vapply(x, function(y) abs(sum(y$echeanciers$valeur_actuelle) / y$cellules$montant - 1), 0)) > 1e-12)) }),
              lapply(r_443, function(x) rep(0, 4L)))
verifier_montants_443("conjoint d'une autre naissance mort entre l'IAD et le décès : non lu par DE1, valeur ordinaire, DF21 sans droit ; #436, identifiant de l'assuré lui-même saisi pour le premier conjoint : écarté, fait lu par DF21",
                      attendre_443("mort_avant", ouvre_443, de1_o, a_443(c(0, NA, NA))), attendre_443("assure_lu", tous_443, absent_443, df21_k))

# § 10.1, même personne : conjoint de SN21 (MF1C) d'une autre naissance, inconnue, ou de même id_assure_membre
autre_443 <- function(k, plan) { x <- cas_de_443(r_443[[plan]], k); c(list(z_443(part_443(x, "DF21"))), lignes_443(x, "second_deces_autre_personne")) }
verifier_montants_443("§ 10.1, remariage, premier conjoint mort après le décès : non lu par DF21, deux effets ; E2 : parts de DF21",
                      attendre_443("rem", tous_443, absent_443, df21_r))
verifier_egal("§ 10.1, remariage : ligne second_deces_autre_personne, deux effets",
              list(autre_443("rem", "E1.p1")[-1L], autre_443("rem", "E1.n")[-1L]),
              { x <- list(l_443(P1_6, "second_deces_autre_personne", "id_dossier=DF21;id_sinistre=SN1;date_second_deces=2025-11-01", NA, TRUE), 2639.4046863176)
                list(x, x) }, tolerance = TOL)
ailleurs_443 <- function(k) {
  i <- cas_de_443(r_443$E1.p1, k)[[P3_6]]$indicateurs
  i <- i[i$regle == "second_deces_connu_ailleurs" & grepl("DF21", i$detail), ]
  list(sub(".*id_sinistre=", "", i$detail), i$depassement)
}
verifier_montants_443("§ 10.1, naissance manquante sur MF1C, ou sur MN1C : fait lu, capital entier ; même id_assure_membre malgré deux naissances : lu",
                      attendre_443(c("nais_mf", "nais_mn", "vivant"), "E1.p1", absent_443, df21_k))
verifier_egal("§ 10.1, naissance manquante : identite=non_verifiee, dépassement ; même id_assure_membre : vérifié",
              lapply(c("nais_mf", "nais_mn", "vivant"), ailleurs_443),
              list(list("SN1;identite=non_verifiee", TRUE), list("SN1;identite=non_verifiee", TRUE), list("SN1", NA)))
verifier_montants_443("id_assure_membre différents, mêmes naissance et sexe : autre personne, DF21 à sa valeur ordinaire ; celui de l'assuré lui-même (#436) n'est pas lu : naissance et sexe concluent",
                      attendre_443("id_differents", "E1.p1", absent_443, df21_o), attendre_443("id_assure", "E1.p1", absent_443, df21_k))
verifier_egal("id_assure_membre de l'assuré lui-même : ligne de second décès vérifiée", ailleurs_443("id_assure"), list("SN1", NA))
verifier_montants_443("§ 10.1, remariage : second_deces sur DE1 ouvert, n_ouvre_pas, non lu par DF21 ; ouvre : fait propre à DE1, capital entier ; second conjoint mort, DF21 clos : non lu par DE1",
                      attendre_443("rem_ki", c("E1.n", "E2.n"), nul_k, df21_r), attendre_443("rem_ki", "E1.p1", de1_k, a_443(c(0, 0, NA))),
                      attendre_443("rem_clos", "E1.p1", de1_o, absent_443))
verifier_egal("§ 10.1, remariage : lignes second_deces_autre_personne de DF21 et de DE1",
              list(autre_443("rem_ki", "E1.n")[-1L], autre_443("rem_clos", "E1.p1")[-1L]),
              list(list(l_443(P1_6, "second_deces_autre_personne", "id_dossier=DF21;id_sinistre=SN1;date_second_deces=2025-11-01", NA, TRUE), 2639.4046863176),
                   list(l_443(P1_6, "second_deces_autre_personne", "id_dossier=DE1;id_sinistre=SN21;date_second_deces=2025-11-01", NA, TRUE), 5037.9969196014)), tolerance = TOL)
verifier_egal("fin de la garantie avant la date lue, par le calcul : enfants de SN21 sortis de charge le 2025-10-20, second décès du 2025-11-01 dans la famille de SN1 : DF21 en cours, sans ligne",
              { x <- cas_de_443(r_443$E1.p1, "fin_garantie"); list(is.na(part_443(x, "DF21")), sum(grepl("autre_evenement", x[[P3_6]]$indicateurs$detail)), lignes_443(x)[[1L]]) },
              list(c(FALSE, FALSE, TRUE), 0L, character(0)))

# § 10.1, totaux complets de E1 et de E2 (aussi par calculer_provisions(), en fin de fichier) : agrégation des trois
# postes avec les dossiers des autres assurés, sur la base d'un seul cas
sans_sn1_443 <- c(659829.5171795502, 691500.9145860862)
de1_443 <- c(665278.3043328493, 697201.8091763243)
df21_443 <- c(664876.9027598125, 696796.4394996635)
k1_443 <- c(784075.3495521530, 816002.0466142492)
k2_443 <- c(781627.2158096872, 813548.8824599838)
verifier_egal("§ 10.1, totaux, direct : DE1 versé, DF21 à 0 (celui de la base sans SN1)",
              totaux_443(b_dir), T_443(sans_sn1_443[1L], sans_sn1_443[2L]), tolerance = TOL)
verifier_egal("§ 10.1, totaux, conjoint mort entre l'IAD et le décès : DE1, capital entier (E1, E2) ; remariage : DF21, valeur ordinaire (E1)",
              list(totaux_443(b_f1), totaux_443(b_r)$E1), list(T_443(785630.1161022900, 817560.0078901740), signif(662507.4321159723, 13)), tolerance = TOL)
verifier_egal("§ 10.1, totaux, capital dû sur l'IAD : ouvre, DE1 ; n_ouvre_pas, DF21, capital entier",
              list(totaux_443(b_ki), totaux_443(b_ki, "n_ouvre_pas")),
              list(T_443(k1_443[1L], k1_443[2L]), T_443(k2_443[1L], k2_443[2L])), tolerance = TOL)

section("double effet : règle du porteur, cas par appel direct (#443 ; spécification de B6b, § 5.6)")
ev_direct <- function(ids, rec, surv = seq_along(ids), sans_droit = FALSE) data.frame(id_sinistre = ids, reconnaissance = rec, survenance = surv, sans_droit = sans_droit, stringsAsFactors = FALSE)
el_direct <- function(ids, candidat = TRUE, renseigne = FALSE, unite = FALSE) data.frame(id_sinistre = ids, unite = unite, candidat = candidat, renseigne = renseigne, stringsAsFactors = FALSE)
verifier_egal(".evenement_porteur() : ordre reconnue, décès, en cours, non reconnue, puis survenance, puis identifiant ; un candidat renseigné passe devant ; un non-candidat renseigné ne compte pas ; aucun candidat : NA",
              { f <- ns$.evenement_porteur; s <- c("S4", "S3", "S2", "S1"); r <- c("non_reconnue", "en_cours", "deces", "reconnue")
                c(f(ev_direct(s, r), el_direct(s)), f(ev_direct(s[-4L], r[-4L]), el_direct(s[-4L])), f(ev_direct(s[1:2], r[1:2]), el_direct(s[1:2])),
                  f(ev_direct(c("SB", "SA", "SC"), "en_cours", c(2, 2, 1)), el_direct(c("SA", "SB", "SC"))), f(ev_direct(c("SB", "SA"), "en_cours", c(2, 2)), el_direct(c("SA", "SB"))),
                  f(ev_direct(s, r), el_direct(s, renseigne = s == "S4")), f(ev_direct(s, r), el_direct(s, candidat = s != "S1", renseigne = s == "S1")),
                  f(ev_direct(s, r), el_direct(s, candidat = FALSE, renseigne = TRUE))) },
              c("S1", "S2", "S3", "SC", "SA", "S4", "S2", NA))
verifier_egal(".evenement_porteur(), unités sans dossier (étape 4, (iii) et (iv)) : après tout dossier, renseignées ou non ; celle de l'événement retenu seule ; second décès, IAD en cours au poids p si le décès est sans droit, jamais l'IAD non reconnue, ni un décès après une IAD reconnue",
              { f <- ns$.evenement_porteur; id <- c("I", "M")
                en <- ev_direct(id, c("en_cours", "deces")); nul <- ev_direct(id, c("en_cours", "deces"), sans_droit = c(FALSE, TRUE)); re <- ev_direct(id, c("reconnue", "deces"), sans_droit = c(FALSE, TRUE))
                c(f(en, el_direct(id, unite = c(FALSE, TRUE))), f(en, el_direct(id, renseigne = TRUE, unite = c(FALSE, TRUE))), f(en, el_direct(id, renseigne = c(FALSE, TRUE), unite = c(FALSE, TRUE))),
                  f(en, el_direct(id, unite = TRUE)), f(en, el_direct("I", unite = TRUE)), f(nul, el_direct("I", unite = TRUE)), f(re, el_direct("M", unite = TRUE)), f(re, el_direct(id, unite = TRUE)),
                  f(ev_direct(id, c("non_reconnue", "deces"), sans_droit = TRUE), el_direct("I", unite = TRUE)), f(ev_direct(c("M", "N"), "deces", sans_droit = c(TRUE, FALSE)), el_direct("N", unite = TRUE))) },
              c("I", "I", "M", "M", NA, "I", NA, "I", NA, "N"))
personne_443 <- function(assure, naissance, sexe) list(assure = assure, naissance = as.numeric(naissance), sexe = sexe)
verifier_egal(".meme_personne() : identifiant égal, différent ; naissance différente ; sexe différent, naissance inconnue ; tout égal ; naissance, sexe, ou les deux inconnus ; identifiant d'un seul côté : naissance et sexe",
              ns$.meme_personne(personne_443(c("A", "A", NA, NA, NA, NA, NA, NA, "A"), c(1, 1, 1, NA, 1, NA, 1, NA, 1), c("F", "F", "F", "F", "F", "F", NA, NA, "F")),
                                personne_443(c("A", "B", NA, NA, NA, NA, NA, NA, NA), c(2, 1, 2, 1, 1, 1, 1, 1, 1), c("M", "F", "F", "M", "F", "F", "F", "F", "F"))),
              c(TRUE, FALSE, FALSE, FALSE, TRUE, NA, NA, NA, TRUE))
lire_443 <- function(b, id_sinistre, id_membre, fin = Inf, vue = identity) {
  v <- vue(vue6(b))
  x <- ns$second_deces_autre_sinistre(v, "engagement", data.frame(id_sinistre = id_sinistre, id_membre = id_membre, sans_conjoint = FALSE, fin = as.numeric(fin), stringsAsFactors = FALSE), suivi6(v), partage6(v))
  paste(format(structure(x$date, class = "Date")), x$id_sinistre, x$verifiee, x$inconnue, format(structure(x$date_autre, class = "Date")), x$id_sinistre_autre)
}
rien_443 <- "NA NA NA FALSE NA NA"
b_mn <- membre_443(b_443, "MN1C", "date_deces", D("2025-11-01"))
verifier_egal("second décès lu d'un autre sinistre : au plus la fin de la garantie (2025-11-01 lue, 2025-10-31 non lue) ; postérieur à la survenance du lecteur (veille, jour même : non lus) ; sans conjoint retenu : rien",
              c(lire_443(b_mn, "SN21", "MF1C", D("2025-11-01")), lire_443(b_mn, "SN21", "MF1C", D("2025-10-31")),
                vapply(c("2025-09-09", "2025-09-10", "2025-09-11"), function(d) lire_443(membre_443(b_443, "MN1C", "date_deces", D(d)), "SN21", "MF1C"), "", USE.NAMES = FALSE), lire_443(b_mn, "SN21", NA)),
              c("2025-11-01 SN1 TRUE FALSE NA NA", rien_443, rien_443, rien_443, "2025-09-11 SN1 TRUE FALSE NA NA", rien_443))
verifier_egal("faits d'un dossier : second_deces propre d'un dossier ouvert ou clos, date supposée d'un capital fixé ; dossier ou ligne de famille exclus : non lus ; sinistre exclu : non lu",
              c(lire_443(b_ki, "SN21", "MF1C"), lire_443(clos_443(b_ki, "DE1"), "SN21", "MF1C"), lire_443(ev_443(sans_ev6(b_443, 1), "DE1", "fixation_capital", "2025-11-20", montant = 1000), "SN21", "MF1C"),
                lire_443(b_ki, "SN21", "MF1C", vue = function(v) exclure6(v, "dossiers", "DE1")), lire_443(b_mn, "SN21", "MF1C", vue = function(v) exclure6(v, "famille", "MN1C")),
                lire_443(b_mn, "SN21", "MF1C", vue = function(v) exclure6(v, "sinistres", "SN1"))),
              c("2025-11-01 SN1 TRUE FALSE NA NA", "2025-11-01 SN1 TRUE FALSE NA NA", rien_443, rien_443, rien_443, rien_443))
# troisième sinistre SN22, IAD de AN1 : conjoint MG1C
b_3 <- copier_443(b_mn, "sinistres", "id_sinistre", "SN1", id_sinistre = "SN22", date_survenance = D("2024-05-01"), date_declaration = D("2024-05-20"), date_saisie = D("2024-05-21"), date_instruction = D("2024-06-01"))
b_3 <- copier_443(b_3, "famille", "id_membre", c("MN1C", "MN11", "MN12"), id_membre = c("MG1C", "MG11", "MG12"), id_sinistre = "SN22", date_saisie = D("2024-06-01"))
mg_443 <- function(...) { b <- b_3; v <- list(...); for (n in names(v)) b <- membre_443(b, "MG1C", n, v[[n]]); lire_443(b, "SN21", "MF1C") }
verifier_egal("trois sinistres : plus ancienne date ; à date égale, plus petit sinistre ; un fait vérifié passe devant un fait non vérifié plus ancien ; autre personne signalée à côté du fait lu",
              c(mg_443(date_deces = D("2025-10-20")), mg_443(), mg_443(date_deces = D("2025-10-20"), date_naissance = D(NA)), mg_443(date_deces = D("2025-10-20"), date_naissance = D("1990-03-03"))),
              c("2025-10-20 SN22 TRUE FALSE NA NA", "2025-11-01 SN1 TRUE FALSE NA NA", "2025-11-01 SN1 TRUE FALSE NA NA", "2025-11-01 SN1 TRUE FALSE 2025-10-20 SN22"))
inconnu_443 <- function(b, champ = "date_naissance", valeur = NULL) { v <- vue6(if (is.null(valeur)) b else membre_443(b, "MF1C", champ, valeur)); v$ctx$d02a$famille$date_deces <- list(masque = ns$valeurs_vue(v, "famille", "id_membre") %in% "MN1C", valeur = NULL); v }
verifier_egal("décès de date inconnue : même personne, identité non vérifiée : arrêt ; autre personne : rien",
              vapply(list(NULL, D(NA), D("1990-03-03")), function(n) {
                v <- inconnu_443(b_mn, valeur = n)
                ns$second_deces_autre_sinistre(v, "engagement", data.frame(id_sinistre = "SN21", id_membre = "MF1C", sans_conjoint = FALSE, fin = Inf), suivi6(v), partage6(v))$inconnue }, NA), c(TRUE, TRUE, FALSE))

# plusieurs sinistres iad, plusieurs décès, dossiers en double (base réunie, sauf .regle_porteur() et la couverture)
verifier_egal("deux IAD en cours, sans décès : la plus ancienne (DE1), poids p = 0,4 ; la seconde reconnue : DG22, poids 1 ; la seconde seule en capital dû : DG22, poids p",
              lapply(c("ii", "ii_reconnue", "ii_capital"), function(k) { x <- lignes_cas_443(k, "E1.p04", "iad_assimilee")[[1L]]; unique(sub("^[^|]*\\|", "", x)) }),
              list("iad_assimilee|0.4|NA|id_dossier=DE1", "iad_assimilee|1|NA|id_dossier=DG22", "iad_assimilee|0.4|NA|id_dossier=DG22"))
b_double <- copier_443(b_443, "dossiers", "id_dossier", "DE1", id_dossier = "DE1B")
verifier_egal("deux dossiers du porteur sur le contrat (DE1, DE1B), IAD reconnue : tous deux gardés, dossier_retenu le plus petit ; IAD en cours : tous deux à 0",
              lapply(list(rec_443$reconnue(b_double), b_double), function(b) { v <- ns$vue_a_date(b, A6, plan_443()$donnees, plan_443()$conventions)
                x <- ns$.regle_porteur(v, plan_443(), cat_443, "double_effet", ns$.unites_conjoint(v, plan_443(), cat_443, "double_effet", FALSE, FALSE, function(t) ns$colonnes_lues(cat_443, "double_effet", P1_6, t, ns$parties_ligne())),
                                       plan_443()$postes$double_effet[[P1_6]]$parametres, P1_6)
                k <- which(!is.na(x$iad$regle)); k <- k[order(x$unites$id_dossier[k])]; paste0(x$unites$id_dossier[k], " ", x$iad$regle[k], " ", x$iad$poids[k], x$iad$detail[k]) }),
              list(c("DE1 iad_assimilee 1", "DE1B iad_assimilee 1", "DF21 iad_suivie_deces 0;dossier_retenu=DE1"),
                   c("DE1 iad_suivie_deces 0;dossier_retenu=DF21", "DE1B iad_suivie_deces 0;dossier_retenu=DF21")))
verifier_montants_443("capital dû hors garantie (enfants de SN21 sortis de charge le 2025-10-01, second décès du 2025-11-01) : sans droit, ne l'emporte pas sur DE1 ouvert ; DE1 lit le fait (M1469)",
                      attendre_443("hors_garantie", "E1.p1", de1_k, nul_k))
verifier_egal("dossiers sans droit, aucun porteur : IAD, ligne iad_assimilee à 0 ; sous n_ouvre_pas, iad_sans_effet à 0",
              lapply(c("E1.p1", "E1.n"), function(j) lignes_cas_443("sans_droit", j)),
              list(list(l_443(P1_6, "iad_assimilee", "id_dossier=DE1", 1), 0), list(l_443(P1_6, "iad_sans_effet", "id_dossier=DE1"), 0)))
verifier_egal("evenements_iad_conjoint() : aucune ligne sans IAD ; SN1 et SN21 sur CE1 ; SN19 sans dossier double effet : couvert ; dossier exclu et version exclue : non couvert ; décès hors de l'affiliation : non couvert",
              { f <- function(b, vue = identity) { x <- ns$evenements_iad_conjoint(vue(vue6(b)), "engagement"); paste(x$id_sinistre, x$nature, x$contrat) }
                list(f(b6), sort(f(b_443)), f(iad_443(k = 19)), f(iad_443(k = 19), function(v) { v$exclu$engagement$contrats[ns$valeurs_vue(v, "contrats", "id_contrat") %in% "CE1"] <- TRUE; v }), f(fin_af_443(b_seul))) },
              list(character(0), c("SN1 iad CE1", "SN21 deces CE1"), "SN19 iad CE1", character(0), "SN1 iad CE1"))
verifier_egal("SN19, dossier deces sur CE1 exclu, CE8 non exclu, en iad : couvert par CE8 seul (recherche élargie, M1459)",
              { v <- vue6(iad_443(b_439(c("CE1", "CE8"), dossier = TRUE), 19)); v$exclu$engagement$contrats[ns$valeurs_vue(v, "contrats", "id_contrat") %in% "CE1"] <- TRUE
                x <- ns$evenements_iad_conjoint(v, "engagement"); paste(x$id_sinistre, x$contrat) }, "SN19 CE8")

section("double effet : IAD, arrêts, entrée du plan et refus (#443 ; spécification de B6b, § 5.2)")
verifier_egal("entrée `iad` absente, IAD couverte avec dossier (SN1), ou sans (SN19) : plan_incomplet, au plus petit sinistre ; sans IAD : non exigée, et déclarée, sans effet (résultat identical())",
              list(refus6(calc6(iad_443())), refus6(calc6(iad_443(k = 19))), { x <- postes_443(b6, list(plan_443(NULL), plan_443(p = 0.4), plan_443("n_ouvre_pas"))); identical(x[[1L]], x[[2L]]) && identical(x[[1L]], x[[3L]]) }),
              { r <- c("plan_incomplet", "liens$double_effet$deces$double_effet$iad"); list(c(r, "SN1"), c(r, "SN19"), TRUE) })
verifier_egal("entrée absente, poste arrêté : l'arrêt passe avant le refus",
              arrets_443(postes_443({ b <- iad_443(); b$famille <- b$famille[b$famille$id_membre != "MN1C", ]; b }, list(plan_443(NULL)))[[1L]])[1:2], rep("famille_non_determinee DE1", 2L))
verifier_egal("entrée absente, unité sans dossier d'une IAD (SN19), naissance de l'assuré manquante : l'unité reste lue, son arrêt passe avant le refus",
              arrets_443(postes_443(poser6(iad_443(k = 19), "assures", "id_assure", "AN19", "date_naissance", D(NA)), list(plan_443(NULL)), postes = P45)[[1L]]),
              rep("famille_non_determinee SN19|GE1", 2L))
verifier_egal("arrêt d'un dossier du contrat : les trois postes, sous son identifiant : DF21 sans conjoint ; date du second décès inconnue ; dossier iad d'état non déterminé, dossier du sinistre de l'IAD (DE1)",
              list(arrets_443(postes_443({ b <- b_ki; b$famille <- b$famille[b$famille$id_membre != "MF1C", ]; b }, list(plan_443()))[[1L]]),
                   arrets_443(postes_443(clos_443(b_mn, "DE1"), list(plan_443()), function(v) { v$ctx$d02a$famille$date_deces <- list(masque = ns$valeurs_vue(v, "famille", "id_membre") %in% "MN1C", valeur = NULL); v })[[1L]]),
                   arrets_443(postes_443(ev_443(b_443, "DD1", "fixation_capital", "2023-07-01", montant = 1000), list(plan_443()), function(v) {
                     v$ctx$d02a$evenements$date_effet <- list(masque = ns$valeurs_vue(v, "evenements", "id_dossier") %in% "DD1", valeur = NULL); v })[[1L]])),
              list(rep("famille_non_determinee DF21", 3L), rep("parametre_non_determine DF21", 3L), rep("parametre_non_determine DE1", 3L)))
verifier_egal("ligne refusée lue par la règle du porteur : clôture de motif refusé de DD1, affiliation de AN1, lien de MF1C : les trois postes arrêtés ; sans IAD (SN1 deces), la clôture de DD1 n'arrête rien",
              { refus_dd1 <- function(b) clos_443(b, "DD1", "zzz", "2023-07-01")
                list(arrets_443(postes_443(refus_dd1(b_443), list(plan_443()))[[1L]]), arrets_443(postes_443(poser6(b_443, "affiliations", "id_affiliation", "AF1", "date_debut", D("1700-01-01")), list(plan_443()))[[1L]]),
                     arrets_443(postes_443(membre_443(b_443, "MF1C", "lien", "zzz"), list(plan_443()))[[1L]]), arrets_443(postes_443(refus_dd1(b6), list(plan_443()))[[1L]])) },
              list(rep("hors_domaine DE1", 3L), rep("D02c DE1", 3L), rep("hors_domaine DE1", 3L), rep("NA ", 3L)))
verifier_egal("calculer_provisions(), E1 et E2, deux dossiers ouverts, IAD en cours : totaux du § 10.1, dossiers à ouvrir et tardifs de E1 et E2 (#446 : ceux de la base sans IAD, SN21 étant sans dossier deces et SN1 hors de la fenêtre) ; aucune colonne ni champ nouveau",
              { x <- lapply(noms_443, function(n) calc6(b_443, function(p) { p$liens$double_effet$deces$double_effet$iad <- list(effet = "ouvre", probabilite_reconnaissance = list(comptes_sociaux = 0.4)); p }, n))
                list(vapply(x, cel6, 0, "total"), identical(lapply(x[[1L]], names), lapply(r1, names)), identical(names(x[[1L]]), names(r1))) }, list(df21_443 + c(12691.3344018140 + 1223.7759941887, 9360.8324706100), TRUE, TRUE), tolerance = TOL)
verifier("(statique) aucun code de la garantie dans les fonctions de la règle du porteur (« deces » et « iad » : natures de sinistre)",
         !("double_effet" %in% unlist(lapply(c(".regle_porteur", ".evenement_porteur", ".reconnaissances_iad", ".lignes_iad", ".lectures_porteur",
                                               ".population_capital_porteur", ".etats_capital_conjoint", ".lecture_sans_iad_couverte", ".unites_sans_dossier", ".engagement_a_ouvrir",
                                              ".lectures_ouverture"), function(f) chaines6(body(ns[[f]]))))))
verifier_egal("(statique) une seule règle du porteur, lue par les cinq postes ; une seule lecture du fait et des événements",
              { appelants <- function(f) sort(Filter(function(n) is.function(ns[[n]]) && f %in% all.names(body(ns[[n]])), ls(ns, all.names = TRUE)), method = "radix")
                lapply(c(".regle_porteur", ".evenement_porteur", "second_deces_autre_sinistre", "evenements_iad_conjoint", ".deces_membres", "effet_iad_conjoint"), appelants) },
              list(c(".engagement_a_ouvrir", ".engagement_conjoint", ".population_capital_porteur"), ".regle_porteur", ".regle_porteur", c(".regle_porteur", "refuser_iad_absente"),
                   c(".faits_deces_conjoint", "suivi_conjoint_a_date"), c(".regle_porteur", ".v_reconnaissance_iad", "composante_triangle")))

section("double effet : dossiers à ouvrir, population, valeurs et arrêts (#445 ; spécification de B6b, § 1 à § 4, § 8.5 et § 10.2)")
# les deux postes des dossiers à ouvrir de la base `b` sous le plan de E1 (ou de E2) modifié par `f` : montants des unités
# `cles` dans le premier, puis dans le second (NA : absente)
P_445 <- function(f = identity, nom = E1_443) canoniser_plan(f(plan6(nom)))
ouvrir_445 <- function(b, f = identity, nom = E1_443, vue = identity) postes_443(b, list(P_445(f, nom)), vue, P45)[[1L]]
montants_445 <- function(x, cles) unlist(lapply(x, function(y) y$dossiers$montant[match(cles, y$dossiers$id_dossier)]), use.names = FALSE)
unites_445 <- function(x) sort(unique(unlist(lapply(x, function(y) y$dossiers$id_dossier))), method = "radix")
potentiels_445 <- function(x) { i <- x[[P4_6]]$indicateurs; i <- i[i$regle %in% c("dossiers_potentiels", "ouverture_sans_dossier_deces"), ]; paste(i$valeur_retenue, sub(";.*$", "", i$detail)) }
exclure_445 <- function(table, ids) function(v) exclure6(v, table, ids)
sn18_445 <- c(4191.2022760377, 207.6187775764)
sn19_445 <- c(8253.6625418394, 38.8508063606)
verifier_egal("E1, unités SN18|GE1 et SN19|GE1 : montants pondérés (§ 9.2), situation, date d'entrée, méthode du champ, statut, hypothèses ; E2, SN19|GE1 seule",
              { x <- dos_p6(r1, P4_6); y <- dos_p6(r1, P5_6); z <- rbind(dos_p6(r2, P4_6), dos_p6(r2, P5_6))
                list(c(x$id_dossier, y$id_dossier), c(x$montant, y$montant), x$etat, format(x$date_entree_etat), x$methode, unique(c(x$statut_resultat, y$statut_resultat)), x$hypotheses_defaut, z$id_dossier, z$montant,
                     cel6(r1, P4_6, "methode"), cel6(r2, P4_6, "methode"), c(cel6(r1, P4_6, "provision"), cel6(r1, P5_6, "provision"))) },
              list(rep(c("SN18|GE1", "SN19|GE1"), 2L), c(sn18_445[1L], sn19_445[1L], sn18_445[2L], sn19_445[2L]), c("dossier_non_ouvert", "instruction_pendante"), c("2025-05-05", "2025-11-09"),
                   c("temporaire_deces_conjoint_a_ouvrir", "ouverture_ponderee_conjoint"), "jugement_expert", c("D14", ""), rep("SN19|GE1", 2L), c(9322.0264132071, 38.8060574028),
                   "famille_connue:temporaire_deces_conjoint_a_ouvrir;famille_inconnue:ouverture_ponderee_conjoint", "famille_inconnue:ouverture_ponderee_conjoint", c("provision_mathematique_vie", "psap_vie")), tolerance = TOL)
verifier_egal("indicateurs de E1 : lignes des deux postes (§ 8.5)", lapply(P45, function(p) r1$indicateurs$regle[r1$indicateurs$poste == p]),
              list(c("tarif_vie", "A132_1", "A132_1", "mortalite_corrigee", "remariage_ignore"), "R132_3_1"))
# second décès connu, sans dossier (§ 3.4 ; M1453)
capital_19 <- copier_443(b6, "prestations", "id_prestation", "PR10", id_prestation = "PR19", id_dossier = "DD19", date_reglement = D("2025-12-01"), date_saisie = D("2025-12-01"), montant = 60000)
conjoint_19 <- function(b) copier_443(b, "famille", "id_membre", "MN18C", id_membre = "MN19C", id_assure = "AN19", id_sinistre = "SN19", date_naissance = D("1980-04-24"), date_deces = D("2025-12-01"), date_saisie = D("2025-12-20"))
b_mort18 <- poser6(b6, "famille", "id_membre", "MN18C", "date_deces", D("2025-06-10"))
sd_445 <- function(b, nom, f = identity, cle) montants_445(ouvrir_445(b, f, nom), cle)
verifier_egal("second décès connu, sans dossier : capital entier au second poste seul, E1 et E2 ; SN19, conjoint seul connu, un droit entier et 1,5 enfant supposés ; SN18, D14 `regle` ; D13 à p = 0,5 : p non appliqué",
              c(sd_445(conjoint_19(b6), E1_443, cle = "SN19|GE1"), sd_445(conjoint_19(b6), E2_443, cle = "SN19|GE1"), sd_445(b_mort18, E1_443, cle = "SN18|GE1"), sd_445(b_mort18, E2_443, hyp_p6("D14", "regle"), "SN18|GE1"),
                sd_445(conjoint_19(capital_19), E1_443, hyp_p6("D13", "0.5"), "SN19|GE1")),
              c(NA, 87327.2979452055, NA, 87506.7375985175, NA, 84722.1205479452, NA, 84896.2070970163, NA, 87327.2979452055), tolerance = TOL)
verifier_egal("second décès connu, sans dossier : lignes R132_3_1 du second poste, E1 (à l'arrêté) 2025, E2 (règlement à 30 jours) 2025 et 2026 au taux_futur, dépassement (#440)",
              lapply(c(E1_443, E2_443), function(nom) { x <- ouvrir_445(conjoint_19(b6), nom = nom)[[P5_6]]$indicateurs; x <- x[x$regle == "R132_3_1", ]
                list(substr(x$detail, 1L, 10L), x$valeur_retenue, x$depassement) }),
              list(list("annee=2025", 0.03, FALSE), list(c("annee=2025", "annee=2026"), c(0.03, 0.025), c(FALSE, TRUE))), tolerance = TOL)
verifier_egal("second décès connu, D14 ou D13 `signalement` : compté sous sa cause propre, sans montant",
              list(potentiels_445(ouvrir_445(b_mort18, nom = E2_443)), potentiels_445(ouvrir_445(conjoint_19(capital_19), hyp_p6("D13", "signalement")))),
              list("1 cause=second_deces_connu", "1 cause=second_deces_connu"))
# SN19 couvert aussi par CE4, copie de CE2 en cours ; dossiers deces sur aucun, un ou deux contrats
ce4_445 <- function(dossiers) {
  b <- b6
  for (t in c("contrats", "garanties_souscrites", "parametres")) b[[t]] <- rbind(b[[t]], b_445[[t]][b_445[[t]][[if (t == "contrats") "id_contrat" else "id_garantie_souscrite"]] %in% c("CE4", "GD4", "GE4"), ])
  b$affiliations <- rbind(b$affiliations, b_445$affiliations[b_445$affiliations$id_affiliation == "AFX19", ])
  if (dossiers == 0L) b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DD19", ]
  if (dossiers == 2L) copier_443(b, "dossiers", "id_dossier", "DD18", id_dossier = "DG19", id_sinistre = "SN19", id_garantie_souscrite = "GD4", date_ouverture = D("2025-11-15")) else b
}
verifier_egal("second décès connu, sans ligne d'enfant, versement par enfant (SN19 sur CE4) : 1,5 versement supposé",
              montants_445(ouvrir_445(conjoint_19(ce4_445(2L))), "SN19|GE4"), c(NA, 65495.4734589041), tolerance = TOL)
# D13 : famille inconnue pondérée par p ; famille complète avant l'instruction : poids 1 (§ 1.3, § 3.1) ; décès simultané
f_19 <- b6
f_19$famille <- rbind(f_19$famille, b_445$famille[b_445$famille$id_sinistre %in% "SN19", ])
verifier_egal("D13 (capital réglé, instruction absente) : p = 1, 0,5 ; `signalement` : comptée ; code D13",
              { x <- lapply(c("1", "0.5", "signalement"), function(v) ouvrir_445(capital_19, hyp_p6("D13", v)))
                list(montants_445(x[[1L]], "SN19|GE1"), montants_445(x[[2L]], "SN19|GE1"), montants_445(x[[3L]], "SN19|GE1"), potentiels_445(x[[3L]]), x[[2L]][[P4_6]]$dossiers[2L, c("etat", "hypotheses_defaut")]) },
              list(sn19_445, sn19_445 / 2, c(NA_real_, NA_real_), "1 cause=instruction_absente", data.frame(etat = "instruction_absente", hypotheses_defaut = "D13", row.names = 2L, stringsAsFactors = FALSE)), tolerance = TOL)
verifier_egal("famille complète avant l'instruction : poids 1, 3 415,86, champ famille_connue ; conjoint mort le jour du premier décès, famille complète : la condition de D14 le compte vivant, unité à 0 ; conjoint seul mort ce jour : famille inconnue, poids d'ouverture",
              { x <- ouvrir_445(f_19); m <- poser6(f_19, "famille", "id_membre", "MN19C", "date_deces", D("2025-10-20"))
                y <- ouvrir_445(m); m$famille <- m$famille[m$famille$id_membre != "MN191", ]
                list(sum(montants_445(x, "SN19|GE1")), x[[P4_6]]$dossiers$methode[2L], montants_445(y, "SN19|GE1"), sum(y[[P4_6]]$indicateurs$regle == "deces_simultane_non_reconnu"), montants_445(ouvrir_445(m), "SN19|GE1")) },
              list(3415.8594392364, "temporaire_deces_conjoint_a_ouvrir", c(0, NA), 1L, sn19_445), tolerance = TOL)
verifier_egal("verdict de D14 inconnu (MN181 sans naissance) : sous D03a, valeur sous loi_age_enfant ; sans D03a, arrêt des deux postes",
              { x <- ouvrir_445(b_nd); y <- ouvrir_445(b_nd, hyp_p6("D03a", NULL)); list(round(montants_445(x, "SN18|GE1"), 2), x[[P4_6]]$dossiers$hypotheses_defaut[1L], arrets_443(y)) },
              list(c(3657.75, 207.62), "D03a;D14", rep("famille_non_determinee SN18|GE1", 2L)))
# deux contrats (§ 1.2, M1459)
verifier_egal("deux contrats : deux unités, 9 813,16, quel que soit le nombre de dossiers deces ; ouverture_sans_dossier_deces : 2, 1, puis aucune ligne",
              lapply(0:2, function(k) { x <- ouvrir_445(ce4_445(k)); m <- montants_445(x, c("SN19|GE1", "SN19|GE4")); list(m, sum(m), potentiels_445(x)) }),
              lapply(list("2 contrat_sans_dossier_deces", "1 contrat_sans_dossier_deces", character(0)), function(p) list(c(8253.6625418394, 1491.5092493878, 38.8508063606, 29.1381047704), 9813.1607023582, p)), tolerance = TOL)
# base `b` et CE8, copie de CE1 : affiliation de `assure` à CE8 à partir de `debut`
ce8_445 <- function(b, assure = "AN1", debut = "2015-01-01") {
  for (t in c("contrats", "garanties_souscrites", "parametres")) {
    x <- b[[t]][if (t == "parametres") b[[t]]$id_garantie_souscrite %in% c("GD1", "GE1") else b[[t]]$id_contrat == "CE1", ]
    if (t != "parametres") x$id_contrat <- "CE8"
    if (t != "contrats") x$id_garantie_souscrite <- paste(x$id_garantie_souscrite, "CE8", sep = "_")
    b[[t]] <- rbind(b[[t]], x)
  }
  af <- sub("AN", "AF", assure)
  copier_443(b, "affiliations", "id_affiliation", af, id_affiliation = paste0(af, "_CE8"), id_contrat = "CE8", date_debut = D(debut), date_saisie = D(debut) + 4)
}
verifier_egal("un dossier sur un contrat, l'autre sans (SN1 couvert par CE1 et CE8) : unité SN1|GE1_CE8 seule ; DD19 sur CE1 exclu : SN19|GE1_CE8, montants de SN19|GE1 ; deux versions du même contrat en vigueur : postes arrêtés par le bilan",
              { v2 <- b6; x <- v2$garanties_souscrites[v2$garanties_souscrites$id_garantie_souscrite == "GE1", ]; x$id_garantie_souscrite <- "GE1B"; v2$garanties_souscrites <- rbind(v2$garanties_souscrites, x)
                y <- ouvrir_445(b_439(c("CE1", "CE8"), dossier = TRUE), vue = exclure_445("contrats", "CE1"))
                list(unites_445(ouvrir_445(ce8_445(b6))), unites_445(y), montants_445(y, "SN19|GE1_CE8"), arrets_443(ouvrir_445(v2))) },
              list(c("SN18|GE1", "SN19|GE1", "SN1|GE1_CE8"), "SN19|GE1_CE8", sn19_445, rep("chevauchement NA", 2L)), tolerance = TOL)
# affiliation exclue seule (§ 1.2, `0.1.17`)
forfait_445 <- b6
forfait_445$parametres <- rbind(forfait_445$parametres[forfait_445$parametres$id_garantie_souscrite != "GD1", ], b2_tab("parametres", id_garantie_souscrite = "GD1", parametre = c("capital_forfaitaire", "age_fin_garantie"), valeur = c(10000, 67)))
forfait_445$dossiers <- forfait_445$dossiers[forfait_445$dossiers$id_dossier != "DD19", ]
verifier_egal("affiliation exclue seule : à CE8, SN19|GE1 seule ; DD19 sur CE1, affiliation à CE1 exclue : arrêt affiliation_non_determinee ; capital forfaitaire, sans dossier deces : aucune unité ; IAD SN1 et décès SN21 : aucun événement par l'affiliation exclue",
              { f <- function(b, id) ouvrir_445(b, vue = exclure_445("affiliations", id))
                e <- function(id) { x <- ns$evenements_iad_conjoint(exclure6(vue6(b_seul), "affiliations", id), "engagement"); paste(x$id_sinistre, x$contrat) }
                list(unites_445(f(b_439(c("CE1", "CE8")), "AF19_CE8")), arrets_443(f(b_439(c("CE1", "CE8"), dossier = TRUE), "AF19_CE1")), unites_445(ouvrir_445(forfait_445)), unites_445(f(forfait_445, "AF19")), e("AF1"), sort(e("AF2"))) },
              list(c("SN18|GE1", "SN19|GE1"), rep("affiliation_non_determinee SN19|GE1", 2L), c("SN18|GE1", "SN19|GE1"), "SN18|GE1", "SN1 CE1", c("SN1 CE1", "SN21 CE1")))
# arrêts et refus
v_inconnue_445 <- function(id) function(v) { v$ctx$d02a$sinistres$date_survenance <- list(masque = ns$valeurs_vue(v, "sinistres", "id_sinistre") %in% id, valeur = NULL); v }
verifier_egal("arrêts : sexe de l'assuré inconnu sous une probabilité par sexe (E1), non lu sous un taux global (E2) ; naissance inconnue ; ligne refusée lue par l'unité (affiliation, prestation du dossier deces) ; décès de survenance inconnue d'un assuré à IAD : sous la clé de son unité",
              { sx <- poser6(b6, "assures", "id_assure", "AN19", "sexe", NA_character_)
                list(arrets_443(ouvrir_445(sx)), arrets_443(ouvrir_445(sx, nom = E2_443)), arrets_443(ouvrir_445(poser6(b6, "assures", "id_assure", "AN19", "date_naissance", D(NA)), nom = E2_443)),
                     arrets_443(ouvrir_445(poser6(b6, "affiliations", "id_affiliation", "AF19", "date_debut", D("1700-01-01")))), arrets_443(ouvrir_445(poser6(capital_19, "prestations", "id_prestation", "PR19", "type_prestation", "zzz"))),
                     arrets_443(postes_443(sans_dossier_443(b_sde1), list(plan_443()), v_inconnue_445("SN21"), P45)[[1L]])) },
              list(rep("famille_non_determinee SN19|GE1", 2L), rep("NA ", 2L), rep("famille_non_determinee SN19|GE1", 2L), rep("D02c SN19|GE1", 2L), rep("hors_domaine SN19|GE1", 2L), rep("parametre_non_determine SN21|GE1", 2L)))
# valeur refusée ou inconnue qui décide d'une unité (§ 1.2, `0.1.19`) : survenance inconnue (déclaration antérieure, D02a
# `regle`) ou refusée, nature, code de garantie refusés
d02a_445 <- function(p) { p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(ns$REFERENTIELS, function(r) list(motif = "D02a", referentiel = r, poste = "tous", valeur = "regle"))); p }
avant_445 <- function(b, id) poser6(b, "sinistres", "id_sinistre", id, "date_declaration", b$sinistres$date_survenance[b$sinistres$id_sinistre == id] - 5)
verifier_egal("survenance inconnue : SN19 sans dossier, arrêt des deux postes sous sa clé, E1 et E2 ; D13 `signalement` : comptée ; date refusée : motif du refus ; SN1, dossier DE1 sur CE1, aussi affilié à CE8 : unité SN1|GE1_CE8 par contrat, arrêt (E1), comptée (E2, instruit) ; sans CE8 (SN2) : postes calculés",
              { ce8 <- avant_445(ce8_445(b6), "SN1"); x <- ouvrir_445(avant_445(capital_19, "SN19"), function(p) d02a_445(hyp_p6("D13", "signalement")(p))); y <- ouvrir_445(ce8, d02a_445, E2_443); z <- ouvrir_445(avant_445(b6, "SN2"), d02a_445)
                list(arrets_443(ouvrir_445(avant_445(b6, "SN19"), d02a_445)), arrets_443(ouvrir_445(avant_445(b6, "SN19"), d02a_445, E2_443)), potentiels_445(x), unites_445(x),
                     arrets_443(ouvrir_445(poser6(b6, "sinistres", "id_sinistre", "SN19", "date_survenance", D("1700-01-01")))),
                     arrets_443(postes_443(ce8, list(P_445(d02a_445)), postes = c(P123, P45))[[1L]]), potentiels_445(y), unites_445(y), unites_445(z)) },
              list(rep("parametre_non_determine SN19|GE1", 2L), rep("parametre_non_determine SN19|GE1", 2L), "1 cause=instruction_absente", "SN18|GE1", rep("D02c SN19|GE1", 2L),
                   c(rep("parametre_non_determine DE1", 3L), rep("parametre_non_determine SN1|GE1_CE8", 2L)), c("1 cause=dossier_non_ouvert", "1 cause=dossier_non_ouvert_indetermine"), "SN19|GE1", c("SN18|GE1", "SN19|GE1")))
nature_445 <- function(b, id, valeur = "zzz") poser6(b, "sinistres", "id_sinistre", id, "nature_sinistre", valeur)
b_an4 <- nature_445(copier_443(b6, "sinistres", "id_sinistre", "SN4", id_sinistre = "SN44", date_survenance = D("2025-03-01"), date_declaration = D("2025-03-10"), date_saisie = D("2025-03-11"), date_instruction = D(NA)), "SN44")
verifier_egal("nature refusée ou manquante de SN19, code de GE1_CE8 refusé : arrêt des deux postes sous la clé de l'unité et le motif du refus ; SN18 instruit : arrêt (E1), comptée sans arrêt (E2) ; sinistre de nature refusée d'un assuré à dossier ouvert (SN44, DE4) : les cinq postes, E1 et E2",
              { x <- ouvrir_445(nature_445(b6, "SN18"), nom = E2_443); y <- poser6(b_439(c("CE1", "CE8")), "garanties_souscrites", "id_garantie_souscrite", "GE1_CE8", "code_garantie", "zzz")
                c(lapply(c(E1_443, E2_443), function(n) arrets_443(ouvrir_445(nature_445(b6, "SN19"), nom = n))), list(arrets_443(ouvrir_445(nature_445(b6, "SN19", NA_character_)))),
                  lapply(c(E1_443, E2_443), function(n) arrets_443(ouvrir_445(y, nom = n))), list(arrets_443(ouvrir_445(nature_445(b6, "SN18"))), arrets_443(x), potentiels_445(x), unites_445(x)),
                  lapply(c(E1_443, E2_443), function(n) arrets_443(postes_443(b_an4, list(P_445(nom = n)), postes = c(P123, P45))[[1L]]))) },
              c(rep(list(rep("hors_domaine SN19|GE1", 2L)), 2L), list(rep("manquant_obligatoire SN19|GE1", 2L)), rep(list(rep("hors_domaine SN19|GE1_CE8", 2L)), 2L),
                list(rep("hors_domaine SN18|GE1", 2L), rep("NA ", 2L), "1 cause=dossier_non_ouvert", "SN19|GE1"), rep(list(rep("hors_domaine DE4", 5L)), 2L)))
# affiliation de date refusée ou manquante (#453 ; spécification de B4bs, § 2 ; M1512) : elle couvre si sa borne connue le permet
sans_debut_453 <- function(b, id) poser6(b, "affiliations", "id_affiliation", id, "date_debut", D(NA))
# base sans les dossiers `ids`, ni leurs événements, prestations et rentes
sans_dossiers_453 <- function(b, ids) { for (t in names(b)) if ("id_dossier" %in% names(b[[t]])) b[[t]] <- b[[t]][!(b[[t]]$id_dossier %in% ids), ]; b }
b_19 <- sans_dossier_443(b6, "DD19")
verifier_egal("#453 : SN19 sans dossier deces, début de AF19 manquant : total de E1 arrêté (avant : 677 969,64 à date connue, 669 677,13 sinon, sans arrêt) ; postes des dossiers et tardifs inchangés",
              { x <- calc6(b_19); y <- calc6(sans_debut_453(b_19, "AF19")); autres <- c(P123, "tardifs")
                list(cel6(x, "total"), cel6(y, "total"), cel6(y, "total", "motif_arret"), vapply(P45, function(k) cel6(y, k, "motif_arret"), "", USE.NAMES = FALSE),
                     identical(lapply(autres, function(k) cel6(x, k)), lapply(autres, function(k) cel6(y, k)))) },
              list(677969.6387346634, NA_real_, paste0("poste_arrete:", P4_6, ";", P5_6), rep("manquant_obligatoire", 2L), TRUE), tolerance = TOL)
verifier_egal("#453 : SN19, E1 et E2, sous sa clé ; affiliation exclue : ne couvre pas ; SN19 sur CE1 et CE8, une seule date manquante : arrêt ; SN18, instruit : arrêt (E1, D14 `regle`), comptée (E2, `signalement`)",
              { z <- ouvrir_445(sans_debut_453(sans_dossier_443(b6, "DD18"), "AF18"), nom = E2_443); deux <- b_439(c("CE1", "CE8"))
                list(arrets_443(ouvrir_445(sans_debut_453(b_19, "AF19"))), arrets_443(ouvrir_445(sans_debut_453(b_19, "AF19"), nom = E2_443)),
                     unites_445(ouvrir_445(sans_debut_453(b_19, "AF19"), vue = exclure_445("affiliations", "AF19"))),
                     arrets_443(ouvrir_445(sans_debut_453(deux, "AF19_CE1"))), arrets_443(ouvrir_445(sans_debut_453(deux, "AF19_CE8"))),
                     arrets_443(ouvrir_445(sans_debut_453(sans_dossier_443(b6, "DD18"), "AF18"))), arrets_443(z), potentiels_445(z), unites_445(z)) },
              list(rep("manquant_obligatoire SN19|GE1", 2L), rep("manquant_obligatoire SN19|GE1", 2L), "SN18|GE1",
                   rep("manquant_obligatoire SN19|GE1", 2L), rep("manquant_obligatoire SN19|GE1", 2L), rep("manquant_obligatoire SN18|GE1", 2L), rep("NA ", 2L), "1 cause=dossier_non_ouvert", "SN19|GE1"))
# IAD dont la seule affiliation a une date manquante : elle arrête les postes, sans rendre l'entrée `iad` exigée
iad_453 <- function(effet, p = 0.4) function(q) { if (!is.null(effet)) q$liens$double_effet$deces$double_effet$iad <- list(effet = effet, probabilite_reconnaissance = list(comptes_sociaux = p)); q }
totaux_453 <- function(b, effets) lapply(effets, function(x) { r <- calc6(b, iad_453(x)); list(cel6(r, "total"), cel6(r, "total", "motif_arret")) })
ouvrir_453 <- list(NA_real_, paste0("poste_arrete:", P4_6, ";", P5_6))
verifier_egal("#453 : SN19 en IAD, sans dossier : 672 994,13 à dates connues (p = 0,4) ; début de AF19 manquant : arrêt des deux postes, `ouvre`, `n_ouvre_pas` ou entrée absente (avant : 669 677,13 sans arrêt)",
              list(totaux_453(iad_443(b_19, 19), "ouvre")[[1L]][[1L]], totaux_453(sans_debut_453(iad_443(b_19, 19), "AF19"), list("ouvre", "n_ouvre_pas", NULL))),
              list(672994.1307257434, rep(list(ouvrir_453), 3L)), tolerance = TOL)
b_453a <- sans_debut_453(sans_dossiers_453(b_443, c("DD1", "DE1")), "AF1")
b_453b <- sans_dossiers_453(iad_443(), c("DD1", "DE1"))
b_453b$famille <- b_453b$famille[!(b_453b$famille$id_sinistre %in% "SN1"), ]
verifier_egal("#453 : entrée `iad` absente, début de AF1 manquant : IAD SN1 sans dossier, suivie du décès SN21 (dossier DF21) : arrêt des cinq postes, jamais le refus plan_incomplet ; SN1 instruite, sans famille ni dossier : aucun droit, total de 673 493,17 ; à dates connues, l'entrée est exigée",
              list(totaux_453(b_453a, list(NULL))[[1L]], totaux_453(sans_debut_453(b_453b, "AF1"), list(NULL))[[1L]], refus6(calc6(b_453b)),
                   { f <- function(b) { x <- ns$evenements_iad_conjoint(vue6(b), "engagement"); paste(x$id_sinistre, x$contrat) }; lapply(list(b_453a, sans_debut_453(b_453b, "AF1"), b_453b), f) }),
              list(list(NA_real_, paste0("poste_arrete:", paste(sort(c(P123, P45), method = "radix"), collapse = ";"))), list(673493.1740954116, NA_character_),
                   c("plan_incomplet", "liens$double_effet$deces$double_effet$iad", "SN1"), list(character(0), character(0), "SN1 CE1")), tolerance = TOL)
verifier_egal("#453 : IAD SN19 sur CE1 et CE8, début manquant sur CE8 seul : arrêt sous `ouvre` et `n_ouvre_pas` ; entrée absente : exigée, CE1 couvrant l'IAD avec certitude",
              { b <- sans_debut_453(iad_443(b_439(c("CE1", "CE8")), 19), "AF19_CE8"); list(totaux_453(b, c("ouvre", "n_ouvre_pas")), refus6(calc6(b))) },
              list(rep(list(ouvrir_453), 2L), c("plan_incomplet", "liens$double_effet$deces$double_effet$iad", "SN19")))
# autres colonnes refusées (#453, rang 2 bis ; spécification de B4bs, § 2, limite 4 ; M1519) : SN19 couvert par le seul CE8, sans dossier deces
b_ce8 <- b_439("CE8")
poser_453 <- function(b, table, cle, id, ...) { v <- list(...); for (n in names(v)) b <- poser6(b, table, cle, id, n, v[[n]]); b }
ge_453 <- function(b, ..., id = "GE1_CE8") poser_453(b, "garanties_souscrites", "id_garantie_souscrite", id, ...)
ce_453 <- function(b, ...) poser_453(b, "contrats", "id_contrat", "CE8", ...)
sn_453 <- function(b, ..., id = "SN19") poser_453(b, "sinistres", "id_sinistre", id, ...)
# arrêté égal à l'extraction : les refus de contrats.date_fin, garanties_souscrites.date_effet et sinistres.date_instruction n'y arrêtent plus toute la table
a_extraction <- function(b) { b$extraction$date_extraction <- A6; b }
ind_453 <- ce_453(b_ce8, nature_contrat = "individuel", id_assure = "AN19", id_adherent = NA_character_, date_terme = D("2040-01-01"))
ind_453$affiliations <- ind_453$affiliations[ind_453$affiliations$id_assure != "AN19", ]
refusee_453 <- D("1700-01-01")
lointaine_453 <- D("2100-01-01")
fin_ce8 <- function(b, d) ce_453(b, date_fin = d, motif_fin = "resiliation_adherent", date_saisie_fin = D("2019-12-20"))
total_453 <- function(b, f = identity, nom = E1_443) { r <- calc6(b, f, nom); list(cel6(r, "total"), cel6(r, "total", "motif_arret"), unique(vapply(P45, function(k) cel6(r, k, "motif_arret"), ""))) }
arret_453 <- function(motif) c(ouvrir_453, list(motif))
montant_453 <- function(x) list(x, NA_character_, NA_character_)
# E1 sans SN19
sans_sn19 <- 669677.12538646336
verifier_egal("#453, témoins sans refus, E1 : SN19 sur CE8 collectif, aux deux dates d'extraction : 677 969,64 ; sur CE8 individuel : affiliation_non_determinee",
              list(total_453(b_ce8), total_453(a_extraction(b_ce8)), total_453(ind_453)), list(montant_453(677969.63873466337), montant_453(677969.63873466337), arret_453("affiliation_non_determinee")), tolerance = TOL)
verifier_egal("#453, garanties_souscrites, E1 : version de CE8 de date de fin refusée, de collège manquant ou, à l'extraction, de date d'effet refusée : arrêt des deux postes (avant : SN19 perdu sans arrêt, 669 677,13) ; E2, collège manquant : arrêt (avant : 697 201,81)",
              list(total_453(ge_453(b_ce8, date_fin = refusee_453)), total_453(ge_453(b_ce8, college = NA_character_)), total_453(ge_453(a_extraction(b_ce8), date_effet = lointaine_453)),
                   total_453(ge_453(b_ce8, college = NA_character_), nom = E2_443)),
              lapply(c("D02c", "manquant_obligatoire", "D02c", "manquant_obligatoire"), arret_453))
verifier_egal("#453, contrat individuel de AN19, E1 : nature refusée ou manquante, terme refusé, et, à l'extraction, fin ou date d'effet refusée : arrêt (avant : 669 677,13)",
              list(total_453(ce_453(ind_453, nature_contrat = "zzz")), total_453(ce_453(ind_453, nature_contrat = NA_character_)), total_453(ce_453(ind_453, date_terme = refusee_453)),
                   total_453(fin_ce8(a_extraction(ind_453), refusee_453)), total_453(ce_453(a_extraction(ind_453), date_effet = lointaine_453))),
              lapply(c("hors_domaine", "manquant_obligatoire", "D02c", "D02c", "D02c"), arret_453))
verifier_egal("#453, sinistres.date_instruction refusée, à l'extraction, E1 : SN19, seule ou avec sa nature : arrêt (avant : 669 677,13) ; SN19 de survenance refusée, version de collège manquant ou contrat individuel de nature refusée : arrêt",
              list(total_453(sn_453(a_extraction(b_19), date_instruction = refusee_453)), total_453(sn_453(a_extraction(b_19), date_instruction = refusee_453, nature_sinistre = "zzz")),
                   total_453(ge_453(sn_453(b_ce8, date_survenance = refusee_453), college = NA_character_)), total_453(ce_453(sn_453(ind_453, date_survenance = refusee_453), nature_contrat = "zzz"))),
              lapply(c("D02c", "hors_domaine", "manquant_obligatoire", "hors_domaine"), arret_453))
# SN19, capital versé (dossier DD19)
b_verse <- a_extraction(b6)
b_verse$prestations <- rbind(b_verse$prestations, { x <- b_verse$prestations[b_verse$prestations$type_prestation == "capital", ][1L, ]
  x[c("id_prestation", "id_dossier")] <- list("PX19", "DD19"); x$date_reglement <- x$date_saisie <- D("2025-12-15"); x })
verifier_egal("#453 : SN19, capital versé, date_instruction refusée, antérieure ou postérieure à l'arrêté : arrêt, D13 = 1 ou non déclaré (avant : 670 900,90) ; D13 `signalement` : comptée, 670 900,90",
              list(total_453(sn_453(b_verse, date_instruction = refusee_453), hyp_p6("D13", "1")), total_453(sn_453(b_verse, date_instruction = lointaine_453), hyp_p6("D13", NULL)),
                   total_453(sn_453(b_verse, date_instruction = lointaine_453), hyp_p6("D13", "signalement"))),
              list(arret_453("D02c"), arret_453("D02c"), montant_453(670900.90138065221)), tolerance = TOL)
verifier_egal("#453, borne connue qui exclut la survenance, E1 : version de fin refusée et d'effet du 30/12/2025 ; à l'extraction, d'effet refusé et de fin de 2020 ; contrat individuel de nature refusée et de terme de 2020 ; de terme refusé et de fin de 2020 ; à l'extraction, de fin refusée et de terme de 2020 : aucune unité",
              list(total_453(ge_453(b_ce8, date_fin = refusee_453, date_effet = D("2025-12-30"))), total_453(ge_453(a_extraction(b_ce8), date_effet = lointaine_453, date_fin = D("2020-01-01"))),
                   total_453(ce_453(ind_453, nature_contrat = "zzz", date_terme = D("2020-01-01")), d11_443("conserver")), total_453(fin_ce8(ce_453(ind_453, date_terme = refusee_453), D("2020-01-01")), d11_443("conserver")),
                   total_453(ce_453(fin_ce8(a_extraction(ind_453), refusee_453), date_terme = D("2020-01-01")), d11_443("conserver"))),
              rep(list(montant_453(sans_sn19)), 5L), tolerance = TOL)
# SN18, instruit, sur CE8 ; SN19 sur CE1
b_18 <- sans_dossier_443(poser6(poser6(b_ce8, "affiliations", "id_assure", "AN18", "id_contrat", "CE8"), "affiliations", "id_assure", "AN19", "id_contrat", "CE1"), "DD18")
verifier_egal("#453 : SN18, décès instruit, version de CE8 de date de fin refusée : arrêt sous E1, D14 `regle` (avant : SN18 perdu, 673 570,82) ; comptée sous E2, D14 `signalement` : 706 562,64, sans arrêt ; date_instruction refusée, à l'extraction, E2 : tenu pour non instruit, arrêt (avant : 706 562,64)",
              list(total_453(ge_453(b_18, date_fin = refusee_453)), total_453(ge_453(b_18, date_fin = refusee_453), nom = E2_443),
                   total_453(sn_453(a_extraction(sans_dossier_443(b6, "DD18")), date_instruction = refusee_453, id = "SN18"), nom = E2_443)),
              list(arret_453("D02c"), montant_453(706562.64164693421), arret_453("D02c")), tolerance = TOL)
verifier_egal("#453 : SN19 en IAD, version de CE8 de date de fin refusée, ou contrat individuel de nature refusée : arrêt sans que l'entrée `iad` soit exigée (avant : 669 677,13)",
              lapply(list(ge_453(iad_443(b_ce8, 19), date_fin = refusee_453), ce_453(iad_443(ind_453, 19), nature_contrat = "zzz")), total_453, f = iad_453(NULL)), lapply(c("D02c", "hors_domaine"), arret_453))
# CE8 : copie de la version GE1_CE8, d'identifiant GE1_CE8A, aux valeurs `...`
copie_453 <- function(b, ...) {
  b <- copier_443(b, "garanties_souscrites", "id_garantie_souscrite", "GE1_CE8", id_garantie_souscrite = "GE1_CE8A", ...)
  if (any(b$parametres$id_garantie_souscrite %in% "GE1_CE8")) b <- copier_443(b, "parametres", "id_garantie_souscrite", "GE1_CE8", id_garantie_souscrite = "GE1_CE8A")
  b
}
successives_453 <- function(fin) ge_453(copie_453(b_ce8, date_fin = fin), date_effet = D("2021-01-01"))
verifier_egal("#453 (C1), E1 et E2 : SN19 sur CE8, versions successives, l'ancienne de date de fin refusée (01/01/1700 ; 31/12/9999), ou second collège manquant : la version lisible suffit, totaux inchangés",
              lapply(noms_443, function(n) lapply(list(successives_453(D("2020-12-31")), successives_453(refusee_453), successives_453(D("9999-12-31")), copie_453(b_ce8, college = NA_character_)), total_453, nom = n)),
              lapply(c(677969.63873466337, 706562.64164693421), function(x) rep(list(montant_453(x)), 4L)), tolerance = TOL)
# SN19 couvert par son seul dossier deces DD19, sur GD1_CE8 : affiliation finie en 2024 ; capital forfaitaire
dossier_453 <- poser_453(poser6(b_439("CE8", dossier = TRUE), "dossiers", "id_dossier", "DD19", "id_garantie_souscrite", "GD1_CE8"), "affiliations", "id_assure", "AN19",
                         date_fin = D("2024-01-01"), date_saisie_fin = D("2023-12-20"), motif_fin = "depart_entreprise")
dossier_453$parametres <- rbind(dossier_453$parametres[dossier_453$parametres$id_garantie_souscrite != "GD1_CE8", ],
                                b2_tab("parametres", id_garantie_souscrite = "GD1_CE8", parametre = c("capital_forfaitaire", "age_fin_garantie"), valeur = c(10000, 67)))
verifier_egal("#453 (C2), E1 et E2 : garantie deces de DD19 de collège manquant, capital forfaitaire : dossiers_a_ouvrir arrêté (avant : SN19 perdu, 4 191,20 et 0,00) ; témoin au collège connu : 5 148,15 et 1 080,81",
              lapply(noms_443, function(n) lapply(list(ge_453(dossier_453, college = NA_character_, id = "GD1_CE8"), dossier_453), function(b) {
                r <- calc6(b, d11_443("conserver"), n); list(cel6(r, P4_6), cel6(r, P4_6, "motif_arret")) })),
              lapply(c(5148.1486577002561, 1080.8146566037246), function(x) list(list(NA_real_, "manquant_obligatoire"), list(x, NA_character_))), tolerance = TOL)
verifier_egal("#453, .versions_sans_date() : version de CE8 de collège manquant : retenue pour SN19 par l'affiliation seule, puis par le dossier deces seul, aucune sans l'un ni l'autre ; écartée pour SN18, de CE1",
              { f <- function(b, id) { v <- vue6(ge_453(b, college = NA_character_))
                  ns$valeurs_vue(v, "garanties_souscrites", "id_garantie_souscrite")[ns$.versions_sans_date(v$ctx, "double_effet", which(ns$valeurs_vue(v, "sinistres", "id_sinistre") %in% id))[[1L]]] }
                sans_af <- function(b) { b$affiliations <- b$affiliations[b$affiliations$id_assure != "AN19", ]; b }
                deces <- poser6(b_439("CE8", dossier = TRUE), "dossiers", "id_dossier", "DD19", "id_garantie_souscrite", "GD1_CE8")
                list(f(b_ce8, "SN19"), f(sans_af(deces), "SN19"), f(sans_af(b_ce8), "SN19"), f(b_ce8, "SN18")) },
              list("GE1_CE8", "GE1_CE8", character(0), "GE1"))
verifier_egal("#453 (C2), .versions_sans_date() : DD19 sur GD1_CE8 de collège manquant, versions de CE8 aux collèges ensemble et cadre : toutes sans affiliation ; avec elle, celle de son collège, et aucune si elle est exclue ; toutes si celle-ci est de code refusé ; collège connu : sa version seule, aucune si la seule version est d'un autre collège",
              { d <- poser6(b_439("CE8", dossier = TRUE), "dossiers", "id_dossier", "DD19", "id_garantie_souscrite", "GD1_CE8")
                b <- copie_453(d, college = "cadre")
                f <- function(b, exclues = character(0)) { v <- vue6(b)
                  ns$valeurs_vue(v, "garanties_souscrites", "id_garantie_souscrite")[ns$.versions_sans_date(v$ctx, "double_effet", which(ns$valeurs_vue(v, "sinistres", "id_sinistre") %in% "SN19"), exclues)[[1L]]] }
                n <- ge_453(b, college = NA_character_, id = "GD1_CE8")
                sans_af <- function(b) { b$affiliations <- b$affiliations[b$affiliations$id_assure != "AN19", ]; b }
                list(f(sans_af(n)), f(n), f(n, "GE1_CE8"), f(ge_453(n, code_garantie = "zzz")), f(sans_af(b)), f(sans_af(ge_453(d, college = "cadre")))) },
              list(c("GE1_CE8", "GE1_CE8A"), "GE1_CE8", character(0), c("GE1_CE8", "GE1_CE8A"), "GE1_CE8", character(0)))
verifier_egal(".versions_sans_date() : dossier deces, affiliation et contrat individuel de l'assuré, aucune date lue ; version et affiliation exclues écartées ; dossier deces : l'affiliation exclue n'y change rien",
              { f <- function(b, id, exclues = character(0), af = "aucune") { v <- vue6(b); id_gs <- ns$valeurs_vue(v, "garanties_souscrites", "id_garantie_souscrite")
                  id_gs[ns$.versions_sans_date(v$ctx, "double_effet", which(ns$valeurs_vue(v, "sinistres", "id_sinistre") %in% id), exclues, ns$valeurs_vue(v, "affiliations", "id_affiliation") %in% af)[[1L]]] }
                b <- b_439(c("CE1", "CE8")); d <- b_439(c("CE1", "CE8"), dossier = TRUE)
                list(f(b, "SN19"), f(b, "SN19", "GE1"), f(b, "SN19", af = "AF19_CE8"), f(d, "SN19", af = c("AF19_CE1", "AF19_CE8")), f(b6, "SN14"), f(b6, "SN20")) },
              list(c("GE1", "GE1_CE8"), "GE1_CE8", "GE1", "GE1", "GE3", "GE1"))
verifier_egal(".groupes_ouverture() : garde défensive de deux versions en vigueur (le bilan arrête avant elle, chevauchement) ; survenance inconnue ; second décès de date inconnue, ou antérieure au premier ; traitement non déclaré, `signalement` ; sans droit",
              { o <- data.frame(versions = c(1L, 2L, 1L, 1L, 1L, 1L, 1L, 2L, 1L), survenance = D(c("2025-01-01", "2025-01-01", NA, rep("2025-01-01", 6L))), connu = c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, FALSE, FALSE),
                                motif = c("", "", "", "", "", "", "D14", "D14", "D14"), traitement = c(rep(NA, 7L), "signalement", "regle"), situation = c(rep("instruction_pendante", 8L), "sans_droit"), stringsAsFactors = FALSE)
                ns$.groupes_ouverture(o, as.numeric(D(c(NA, NA, NA, "2025-02-01", NA, "2024-12-31", NA, NA, NA)))) },
              c("en_cours", "non_determine", "non_determine", "capitaux_dus", "non_determine", "non_determine", "non_declaree", "comptee", "sans_droit"))
b_d13 <- poser6(sans_sn21_445(b_sde1), "sinistres", "id_sinistre", "SN1", "date_instruction", D(NA))
b_d13 <- copier_443(b_d13, "prestations", "id_prestation", "PR10", id_prestation = "PRX", id_dossier = "DD1", date_reglement = D("2023-07-01"), date_saisie = D("2023-07-01"))
b_d14 <- sans_sn21_445(b_sde1)
b_d14$famille <- b_d14$famille[b_d14$famille$id_membre != "MN18C", ]
verifier_egal("D14 ou D13 non déclaré, unité d'une IAD que le bilan ne signale pas (SN1) : refus declaration_manquante, nommant le sinistre ; D13 à 0,5, probabilité 0,4 : poids 0,4, famille complète",
              list(refus6(postes_443(b_d14, list(plan_443(f = hyp_p6("D14", NULL))), postes = P45)), refus6(postes_443(b_d13, list(plan_443()), postes = P45)),
                   { x <- postes_443(b_d13, list(plan_443(p = 0.4, f = hyp_p6("D13", "0.5"))), postes = P45)[[1L]]; list(x[[P4_6]]$dossiers$methode[x[[P4_6]]$dossiers$id_dossier == "SN1|GE1"], lignes_443(x)[[1L]]) }),
              list(c("declaration_manquante", "SN1"), c("declaration_manquante", "SN1"), list("temporaire_deces_conjoint_a_ouvrir", l_443(P45, "iad_assimilee", "id_dossier=SN1|GE1", 0.4))))
verifier_egal("D14 déclaré pour dossiers_a_ouvrir seul : lu comme pour tous", montants_445(ouvrir_445(b6, function(p) { p <- hyp_p6("D14", NULL)(p); p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(ns$REFERENTIELS, function(r) list(motif = "D14", referentiel = r, poste = "dossiers_a_ouvrir", valeur = "regle"))); p }), "SN18|GE1"),
              sn18_445, tolerance = TOL)

section("double effet : contrat sans IAD couverte d'un assuré qui a une IAD (#445 ; spécification de B6b, § 5.6, « Champ », `0.1.18`, M1469)")
# SN1 en iad, couvert par CE1, DE1 clos `sans_suite` ; AF1 finie le 2024-12-31 ; CE8 depuis le 2024-01-01 ; décès SN21 sur CE8,
# dossier DF21 ; conjoint mort le 2025-11-01, famille de SN1 (`fait` faux : non enregistré)
finie_445 <- function(b) { k <- b$affiliations$id_affiliation == "AF1"; b$affiliations$date_fin[k] <- D("2024-12-31"); b$affiliations$date_saisie_fin[k] <- D("2025-01-05"); b$affiliations$motif_fin[k] <- "depart_entreprise"; b }
base_ch <- function(fait = TRUE) poser6(ce8_445(clos_443(if (fait) b_mn else b_443, "DE1"), debut = "2024-01-01"), "dossiers", "id_dossier", "DF21", "id_garantie_souscrite", "GE1_CE8")
b_ch <- finie_445(base_ch())
cinq_445 <- function(b, plans = list(plan_443())) lapply(postes_443(b, plans, postes = c(P123, P45)), function(x) c(part_443(x, "DF21"), total_443(x)))
sn22_445 <- function(b) copier_443(copier_443(copier_443(b, "sinistres", "id_sinistre", "SN21", id_sinistre = "SN22", date_survenance = D("2025-09-12")), "dossiers", "id_dossier", "DF21", id_dossier = "DF22", id_sinistre = "SN22"),
                                   "famille", "id_membre", c("MF1C", "MF11", "MF12"), id_membre = c("MG1C", "MG11", "MG12"), id_sinistre = "SN22")
verifier_egal("evenements_iad_conjoint() : SN1 sur CE1 seul ; aucun événement sur CE8, qui ne couvre pas l'IAD",
              { x <- ns$evenements_iad_conjoint(vue6(b_ch), "engagement"); paste(x$id_sinistre, x$nature, x$contrat) }, "SN1 iad CE1")
verifier_egal("cas 1, E1 (ouvre, n_ouvre_pas) et E2 : DF21 lit le fait de SN1, capital entier dans capitaux_dus seul ; totaux ; ligne second_deces_connu_ailleurs, aucune ligne de l'IAD",
              { x <- postes_443(b_ch, list(plan_443()), postes = P123)[[1L]]
                list(cinq_445(b_ch, list(plan_443(), plan_443("n_ouvre_pas"))), cinq_445(b_ch, list(plan_443(nom = E2_443))), lignes_443(x)[[1L]], grep("DF21", x[[P3_6]]$indicateurs$detail, value = TRUE)) },
              list(rep(list(c(NA, NA, 121797.6986301370, 794318.5502115013)), 2L), list(c(NA, NA, 122047.9678738975, 822909.7149305937)), character(0),
                   "id_dossier=DF21;source=autre_evenement;date_second_deces=2025-11-01;id_sinistre=SN1"), tolerance = TOL)
verifier_egal("cas 1, AF1 laissée ouverte : CE1 couvre aussi SN21, unité SN21|GE1 en plus (916 116,25)", cinq_445(base_ch())[[1L]][4L], 916116.2488416383, tolerance = TOL)
b_un <- sans_dossier_443(sans_dossier_443(clos_443(b_mn, "DE1"), "DE1"), "DD1")
b_un$evenements <- b_un$evenements[!(b_un$evenements$id_dossier %in% c("DE1", "DD1")), ]
b_un <- poser6(poser6(b_un, "affiliations", "id_affiliation", "AF1", "date_debut", D("2024-01-01")), "affiliations", "id_affiliation", "AF1", "date_saisie", D("2024-01-05"))
verifier_egal("cas 2, un seul contrat, IAD antérieure à l'affiliation : mêmes valeurs, sans entrée `iad` au plan", cinq_445(b_un, list(plan_443(NULL))), list(c(NA, NA, 121797.6986301370, 794318.5502115013)), tolerance = TOL)
verifier_egal("cas 3, conjoint de SN21 né le 1990-03-03 : fait non lu, ligne second_deces_autre_personne ; unité sans dossier : même ligne au premier poste",
              { b <- membre_443(b_ch, "MF1C", "date_naissance", D("1990-03-03")); x <- postes_443(b, list(plan_443()), postes = P123)[[1L]]; y <- postes_443(sans_dossier_443(b), list(plan_443()), postes = P45)[[1L]]
                c(list(part_443(x, "DF21")), lignes_443(x), lignes_443(y)[[1L]]) },
              list(c(2639.4046863176, 38.5102501044, NA), l_443(P1_6, "second_deces_autre_personne", "id_dossier=DF21;id_sinistre=SN1;date_second_deces=2025-11-01", NA, TRUE), 2639.4046863176,
                   l_443(P4_6, "second_deces_autre_personne", "id_dossier=SN21|GE1_CE8;id_sinistre=SN1;date_second_deces=2025-11-01", NA, TRUE)), tolerance = TOL)
verifier_egal("cas 4, deux sinistres deces, aucune IAD : DF21 ne lit rien, total de E1", cinq_445(poser6(b_mn, "sinistres", "id_sinistre", "SN1", "nature_sinistre", "deces"))[[1L]],
              c(4951.0522991920, 96.3332810703, NA, 801814.0695342293), tolerance = TOL)
verifier_egal("cas 5, sans DF21 : unité SN21|GE1_CE8 au second poste seul (E1, D14 `regle`) ; comptée sous `signalement` (E2)",
              { b <- sans_dossier_443(b_ch); x <- postes_443(b, list(plan_443()), postes = P45)[[1L]]; y <- postes_443(b, list(plan_443(nom = E2_443)), postes = P45)[[1L]]
                list(montants_445(x, "SN21|GE1_CE8"), "SN21|GE1_CE8" %in% unites_445(y), potentiels_445(y)) }, list(c(NA, 121797.6986301370), FALSE, "2 cause=dossier_non_ouvert"), tolerance = TOL)
verifier_egal("cas 8, second décès SN22 sur CE8 : le premier par survenance lit, l'autre garde sa valeur ; fait dans la famille de SN22 seule : DF22 le porte, DF21 ne lit rien ; capital versé sur SN22 : DF21 ne lit rien",
              { f <- function(b) { x <- postes_443(b, list(plan_443()), postes = P123)[[1L]]; rbind(part_443(x, "DF21"), part_443(x, "DF22")) }
                list(f(sn22_445(b_ch)), f(membre_443(sn22_445(finie_445(base_ch(FALSE))), "MG1C", "date_deces", D("2025-11-01"))), f(verse_443(sn22_445(b_ch), "DF22", "2025-12-01"))) },
              { o <- c(4951.0522991920, 96.3332810703, NA); k <- c(NA, NA, 121797.6986301370); list(rbind(k, o, deparse.level = 0), rbind(o, k, deparse.level = 0), rbind(o, NA_real_, deparse.level = 0)) }, tolerance = TOL)
verifier_egal("restriction (i) : fait dans la famille de SN22 seule, DF22 clos `sans_suite` : DF21 ne lit pas un sinistre deces ; restriction (ii) : dossier avant unité, DF22 lit, SN21|GE1_CE8 garde sa valeur",
              { x <- postes_443(clos_443(membre_443(sn22_445(finie_445(base_ch(FALSE))), "MG1C", "date_deces", D("2025-11-01")), "DF22"), list(plan_443()), postes = P123)[[1L]]
                y <- postes_443(sans_dossier_443(sn22_445(b_ch)), list(plan_443()), postes = c(P123, P45))[[1L]]
                list(part_443(x, "DF21"), part_443(y, "DF22"), montants_445(y[P45], "SN21|GE1_CE8")) },
              list(c(4951.0522991920, 96.3332810703, NA), c(NA, NA, 121797.6986301370), c(4951.0522991920, 96.3332810703)), tolerance = TOL)
verifier_egal("SN21 non instruit, sans famille (`0.1.19`) : capital entier ; deux décès sans dossier, le premier par survenance lit, SN22, instruit, garde sa valeur (E1) ou est compté (E2) ; totaux",
              { un <- pendant_445(sans_dossier_443(b_ch)); deux <- pendant_445(sans_dossier_443(sans_dossier_443(sn22_445(b_ch)), "DF22")); cles <- c("SN21|GE1_CE8", "SN22|GE1_CE8")
                lapply(list(plan_443(), plan_443(nom = E2_443)), function(p) { x <- postes_443(deux, list(p), postes = c(P123, P45))[[1L]]; list(montants_445(postes_443(un, list(p), postes = P45)[[1L]], cles[1L]), montants_445(x[P45], cles), total_443(x)) }) },
              list(list(c(NA, 116722.7945205479), c(NA, 4951.0522991920, 116722.7945205479, 96.3332810703), 794291.0316821746), list(c(NA, 116962.6358791518), c(NA, NA, 116962.6358791518, NA), 817824.3829358480)), tolerance = TOL)
verifier_egal("même règle, contrat à IAD couverte : totaux des cas 1 et 6 du § 10.2, E1 et E2 ; limite d'âge de 50 ans du conjoint né en 1970 non opposée ; deux conjoints enregistrés : fait lu, à défaut arrêt",
              { t5 <- function(b) vapply(noms_443, function(n) total_443(postes_443(b, list(plan_443(p = 0.4, nom = n)), postes = c(P123, P45))[[1L]]), 0, USE.NAMES = FALSE)
                age <- membre_443(b_lit, "MN1C", "date_naissance", D("1970-01-01")); age$parametres <- rbind(age$parametres, b2_tab("parametres", id_garantie_souscrite = "GE1", parametre = "age_limite_conjoint", valeur = 50))
                deux <- copier_443(b_lit, "famille", "id_membre", c("MN1C", "MN11"), id_membre = c("MF1C", "MF11"), id_sinistre = "SN21", date_deces = D(NA), date_saisie = D("2025-10-15"))
                deux <- copier_443(deux, "famille", "id_membre", "MF1C", id_membre = "MF2C", date_naissance = D("1984-01-01")); u <- function(b) postes_443(b, list(plan_443()), postes = P45)[[1L]]
                list(t5(b_lit), t5(b_lit_iad), montants_445(u(age), "SN21|GE1"), montants_445(u(deux), "SN21|GE1"), arrets_443(u(membre_443(deux, "MN1C", "date_deces", D(NA))))) },
              list(c(789243.6461019123, 817824.3829358480), c(791589.7742717753, 820175.3319170190), c(NA, 116722.7945205479), c(NA, 116722.7945205479), rep("famille_non_determinee SN21|GE1", 2L)), tolerance = TOL)
verifier_egal("nature de SN1 refusée (§ 5.2, `0.1.19`) : SN21|GE1_CE8 arrête les deux postes à ouvrir (E1), comptée (E2) ; un seul contrat qui ne couvre pas SN1 : les cinq postes sous DF21, E1 et E2",
              { f <- function(b, n, effet = "ouvre", d = identity) arrets_443(postes_443(nature_445(b, "SN1"), list(plan_443(effet, nom = n, f = d)), postes = c(P123, P45))[[1L]])
                c(lapply(noms_443, function(n) f(sans_dossier_443(b_ch), n)), lapply(noms_443, function(n) f(b_un, n, NULL, d11_443("conserver")))) },
              c(lapply(c("hors_domaine SN21|GE1_CE8", "NA "), function(x) c(rep("NA ", 2L), "hors_domaine DE1", rep(x, 2L))), rep(list(rep("hors_domaine DF21", 5L)), 2L)))
verifier_egal("fait de date inconnue : arrêt des trois postes sous DF21 ; ligne de famille de SN1 refusée, lue par DF21 : arrêt",
              list(arrets_443(postes_443(b_ch, list(plan_443()), function(v) { v$ctx$d02a$famille$date_deces <- list(masque = ns$valeurs_vue(v, "famille", "id_membre") %in% "MN1C", valeur = NULL); v })[[1L]]),
                   arrets_443(postes_443(membre_443(b_ch, "MN1C", "lien", "zzz"), list(plan_443()))[[1L]])),
              list(rep("parametre_non_determine DF21", 3L), rep("hors_domaine DF21", 3L)))

# date lue sur la rente du conjoint de SN1 (fin de service, D10f), DE1 clos : l'hypothèse suit la date (revue finale, #443)
d10f_443 <- function(b, poste, id, valeur = "regle") {
  d <- postes_443(clos_443(rente6(b, "MN1C", "2025-11-01"), "DE1"), list(plan_443(f = hyp_p6("D10f", valeur))), postes = poste)[[1L]][[1L]]$dossiers
  as.list(d[d$id_dossier == id, c("montant", "statut_resultat", "hypotheses_defaut")])
}
verifier_egal("second décès lu sur la rente du conjoint d'un autre sinistre : D10f porté par DF21, par l'unité SN21, et par elle sur un contrat sans IAD couverte ; sous `signalement`, sans le code ; même montant",
              list(d10f_443(b_443, P3_6, "DF21"), d10f_443(b_seul, P5_6, "SN21|GE1"),
                   d10f_443(finie_445(ce8_445(b_seul, debut = "2024-01-01")), P5_6, "SN21|GE1_CE8"), d10f_443(b_443, P3_6, "DF21", "signalement")),
              lapply(c("D10f", "D10f;D14", "D10f;D14", ""), function(h) list(montant = 121797.6986301370, statut_resultat = "jugement_expert", hypotheses_defaut = h)), tolerance = TOL)
verifier_egal("conjoint dont la rente donne la date : MN1C ; NA si la famille, ou le dossier DE1 lui-même, la donne aussi",
              vapply(list(b_443, b_mn, b_ki), function(b) { v <- vue6(rente6(b, "MN1C", "2025-11-01"))
                x <- ns$second_deces_autre_sinistre(v, "engagement", data.frame(id_sinistre = "SN21", id_membre = "MF1C", sans_conjoint = FALSE, fin = Inf), suivi6(v), partage6(v))
                paste(x$date, x$membre_service) }, ""), paste(as.numeric(D("2025-11-01")), c("MN1C", NA, NA)))

# date supposée du 2025-11-05 : capital de DE1 fixé le 2025-11-20, mise_a_jour EMAJ, à `date` ; DE1 clos (`motif`), arrêté de l'extraction
suppose_443 <- function(b, date = "2025-11-05", motif = "sans_suite", dossier = "DE1", de_plus = NULL) {
  b <- ev_443(sans_ev6(b, 1), "DE1", "fixation_capital", "2025-11-20", montant = 1000)
  for (d in c(de_plus, "2025-11-05")) b <- ev_443(b, "DE1", "mise_a_jour", d)
  n <- nrow(b$evenements)
  b$evenements[n, c("id_evenement", "id_dossier")] <- c("EMAJ", dossier)
  b$evenements$date_effet[n] <- D(date)
  b <- clos_443(b, "DE1", motif)
  b$evenements$date_saisie <- pmin(b$evenements$date_saisie, A6)
  b$extraction$date_extraction <- A6
  b
}
porte_443 <- function(b, poste, id, evenement = NULL, f = identity) {
  x <- postes_443(b, list(plan_443(f = f)), function(v) {
    if (is.null(evenement)) return(v)
    l <- which(ns$valeurs_vue(v, "evenements", "id_evenement") %in% evenement)
    v$hypotheses <- c(v$hypotheses, list(list(motif = "D02b", referentiel = "comptes_sociaux", poste = "tous", table = "evenements", colonnes = "date_effet", lignes = l, valeur = "regle")))
    v }, poste)[[1L]][[1L]]
  k <- match(id, x$dossiers$id_dossier)
  if (is.na(x$cellules$motif_arret)) paste(round(x$dossiers$montant[k], 2), x$dossiers$hypotheses_defaut[k]) else arrets_443(list(x))
}
verifier_egal("second décès supposé d'un autre sinistre, mise_a_jour qui le date : refusée, du dossier ou du sinistre, l'unité SN21 ou DF21 arrête le poste ; D02b porté par DF21 et par l'unité, non celui d'une mise_a_jour antérieure ; non lue si DE1 est versé, ou si DF21 a son propre second décès ; antérieure à SN1, ignorée sous D02a, code porté ; refusée, conjoint d'une autre personne, ou contrat sans IAD couverte : arrêt (`0.1.24`)",
              { avant <- suppose_443(b_seul, de_plus = "2025-10-20"); e <- avant$evenements
                c(porte_443(suppose_443(b_seul, "1700-01-01"), P5_6, "SN21|GE1"), porte_443(suppose_443(b_443, "1700-01-01", dossier = NA), P1_6, "DF21"),
                  porte_443(suppose_443(b_443), P3_6, "DF21", "EMAJ"), porte_443(avant, P5_6, "SN21|GE1", "EMAJ"),
                  porte_443(avant, P5_6, "SN21|GE1", e$id_evenement[e$type_evenement == "mise_a_jour" & e$date_effet %in% D("2025-10-20")]),
                  porte_443(suppose_443(b_443, "1700-01-01", "regle"), P1_6, "DF21"), porte_443(sd_443(suppose_443(b_443, "1700-01-01"), "DF21"), P1_6, "DF21"),
                  porte_443(suppose_443(b_seul, "2022-01-01"), P5_6, "SN21|GE1", f = d02a_445), porte_443(membre_443(suppose_443(b_443, "1700-01-01"), "MF1C", "date_naissance", D("1990-03-03")), P1_6, "DF21"),
                  porte_443(finie_445(ce8_445(suppose_443(b_seul, "1700-01-01"), debut = "2024-01-01")), P5_6, "SN21|GE1_CE8")) },
              c("D02c SN21|GE1", "D02c DF21", "121757.85 D02b", "121757.85 D02b;D14", "121757.85 D14", "0 ", "NA NA", "96.33 D02a;D14", "D02c DF21", "D02c SN21|GE1_CE8"))
verifier_egal("même lecture, mise_a_jour du sinistre : type refusé, DF21 et unité d'un contrat sans IAD couverte ; ignorée sous D02a à côté d'une autre valide, code porté ; date refusée, DE1 versé sur un autre contrat que le lecteur ; unité non instruite, conjoint de lien non visé",
              { type_refuse <- function(b) poser6(suppose_443(b, dossier = NA), "evenements", "id_evenement", "EMAJ", "type_evenement", "zzz"); ce8 <- function(b) finie_445(ce8_445(b, debut = "2024-01-01"))
                non_vise <- membre_443(poser6(suppose_443(b_seul, "1700-01-01", dossier = NA), "sinistres", "id_sinistre", "SN21", "date_instruction", D(NA)), "MF1C", "lien", "concubin")
                c(porte_443(type_refuse(b_443), P1_6, "DF21"), porte_443(ce8(type_refuse(b_seul)), P5_6, "SN21|GE1_CE8"),
                  porte_443(suppose_443(b_443, "2022-01-01", dossier = NA, de_plus = "2025-10-20"), P3_6, "DF21", f = d02a_445),
                  porte_443(ce8(suppose_443(b_seul, "1700-01-01", "regle", NA)), P5_6, "SN21|GE1_CE8"), porte_443(non_vise, P5_6, "SN21|GE1")) },
              c("hors_domaine DF21", "hors_domaine SN21|GE1_CE8", "121917.24 D02a", "D02c SN21|GE1_CE8", "D02c SN21|GE1"))
verifier_egal("type refusé, événement rattaché à DE1, clos `regle` sur le contrat du lecteur DF21 : arrêt sous la clé DE1 (`0.1.26`)",
              porte_443(poser6(suppose_443(b_443, motif = "regle"), "evenements", "id_evenement", "EMAJ", "type_evenement", "zzz"), P1_6, "DF21"), "hors_domaine DE1")
verifier_egal("mise_a_jour du sinistre de date refusée, DE1 exclu : non lue par DF21, sans arrêt ; valeur de DF21 et du poste",
              { x <- postes_443(suppose_443(b_443, "1700-01-01", dossier = NA), list(plan_443()), exclure_445("dossiers", "DE1"), P1_6)[[1L]]
                c(arrets_443(x), round(x[[1L]]$dossiers$montant[match("DF21", x[[1L]]$dossiers$id_dossier)], 2), round(x[[1L]]$cellules$montant, 2)) },
              c("NA ", "4951.05", "125322.11"))

section("dossiers de la fenêtre du coût moyen, communs aux rentes et au double effet (#446 ; spécification de B6b, § 7.2 et § 7.4)")
# Base de E1, triangle trimestriel des décès restreint au double effet, K = 8 : sept dossiers (les cinq de la moyenne du
# § 7.4, et DE11, DE12, décès simultanés que la valeur d'un élément écartera) ; SN18, SN19 et SN20 sans dossier.
v_446 <- vue6(decl = b6_plan_double_effet("double_effet_construit", A6, b6_tables())$donnees)
# `doubles` : sinistres ajoutés une seconde fois à la population, par un second dossier `deces`
fenetre_446 <- function(v, k, doubles = character(0)) {
  t <- ns$reconstituer_triangles(v, "deces", "nombres", "trimestre", "ensemble", "double_effet")$triangles[[1L]]
  n <- length(t$survenance)
  debut <- rev(seq(D("2025-10-01"), by = "-3 months", length.out = n))
  u <- data.frame(segment = "ensemble", survenance = t$survenance, debut = debut, fin = c(debut[-1L], D("2026-01-01")) - 1,
                  a_valoriser = seq_len(n) == n, stringsAsFactors = FALSE)
  pop <- data.frame(segment = "ensemble", t$unites[c("survenance", "id_dossier", "id_sinistre")], stringsAsFactors = FALSE)
  pop <- rbind(pop, transform(pop[pop$id_sinistre %in% doubles, ], id_dossier = paste0(id_dossier, "B", recycle0 = TRUE)))
  ns$.dossiers_fenetre(v, "double_effet", pop, ns$.controler_entrees_cout(u, pop, stop), ns$.fenetres_cout(u, k))
}
verifier_egal("K = 8 : DE2, DE4, DE8, DE11, DE12, DE14, DE17, aucun exclu, trois sinistres sans dossier ; K = 5 : aucun dossier",
              { x <- fenetre_446(v_446, 8L); list(x$dossiers$id_dossier, any(x$dossiers$exclu), x$sans_dossier, nrow(fenetre_446(v_446, 5L)$dossiers)) },
              list(paste0("DE", c(11, 12, 14, 17, 2, 4, 8)), FALSE, rep("ensemble", 3L), 0L))
verifier_egal("DE4 exclu pour engagement : gardé, marqué exclu ; son sinistre n'est pas compté sans dossier",
              { v <- v_446; v$exclu$engagement$dossiers[ns$valeurs_vue(v, "dossiers", "id_dossier") == "DE4"] <- TRUE; x <- fenetre_446(v, 8L)
                list(x$dossiers$id_dossier[x$dossiers$exclu], nrow(x$dossiers), length(x$sans_dossier)) }, list("DE4", 7L, 3L))
verifier_egal("couverture de GE2 exclue pour engagement : DE2 et DE17 exclus ; DE4 hors de la vue : absent, son sinistre sans dossier",
              { v <- v_446; v$exclu$engagement$garanties_souscrites[ns$valeurs_vue(v, "garanties_souscrites", "id_garantie_souscrite") == "GE2"] <- TRUE
                w <- v_446; w$retenu$dossiers[ns$valeurs_vue(w, "dossiers", "id_dossier") == "DE4"] <- FALSE
                x <- fenetre_446(v, 8L)$dossiers; y <- fenetre_446(w, 8L)
                list(x$id_dossier[x$exclu], y$dossiers$id_dossier, length(y$sans_dossier), "DE4" %in% y$possibles) },
              list(c("DE17", "DE2"), paste0("DE", c(11, 12, 14, 17, 2, 8)), 4L, FALSE))
verifier_egal("deux dossiers deces d'un sinistre (SN4, SN18) : dossiers et sinistres sans dossier comptés une fois ; dossiers possibles de toute garantie",
              { x <- fenetre_446(v_446, 8L, c("SN4", "SN18")); list(x$dossiers$id_dossier, length(x$sans_dossier), sort(x$possibles, method = "radix")) },
              list(paste0("DE", c(11, 12, 14, 17, 2, 4, 8)), 3L, sort(c(paste0("DD", c(2, 4, 8, 11, 12, 14, 17:20)), paste0("DE", c(2, 4, 8, 11, 12, 14, 17))), method = "radix")))
verifier_egal(".arret_fenetre(), causes simultanées retirées une à une : fenêtre incomplète, segment sans élément, garantie invisible (GD3 : DD14), ligne refusée, aucun arrêt",
              { v <- v_446; v$ctx$retenu$garanties_souscrites[ns$valeurs_vue(v, "garanties_souscrites", "id_garantie_souscrite") == "GD3"] <- FALSE
                f <- function(incomplete, effectifs, possibles, lignes) {
                  a <- ns$.arret_fenetre(v, list(segments = c("a", "b"), incomplete = c(FALSE, incomplete)), effectifs, possibles,
                                         list(lignes = lignes, motif = "hors_domaine", identifiant = "DE1"))
                  if (is.null(a)) "aucun" else paste(a$motif, a$identifiant)
                }
                c(f(TRUE, c(0L, 3L), c("DE14", "DD14"), 1L), f(FALSE, c(0L, 3L), c("DE14", "DD14"), 1L), f(FALSE, c(2L, 3L), c("DE14", "DD14"), 1L),
                  f(FALSE, c(2L, 3L), "DE14", 1L), f(FALSE, c(2L, 3L), "DE14", integer(0))) },
              c("fenetre_cout_incomplete b", "cout_moyen_non_determine a", "parametre_non_determine DD14", "hors_domaine DE1", "aucun"))

section("double effet : décès tardifs (#446 ; spécification de B6b, § 4.3, § 7, § 8.5 et § 10.2, « 5b »)")
P6_6 <- "tardifs"
# poste des tardifs de la base `b` sous le plan de E1 (ou `nom`) modifié par `f`, comme l'orchestration, sans les autres
# postes ; `vue` modifie la vue ; `tables`, par usage. Rend cellules, survenances, indicateurs, et les sorties s1 et s2 des deux composantes
tardifs_446 <- function(b = b6, f = identity, nom = E1_443, vue = identity, tables = tb6) {
  p <- canoniser_plan(f(plan6(nom)))
  v <- vue(ns$vue_a_date(b, p$arrete, p$donnees, p$conventions))
  pp <- ns$.postes_plan(p, cat_443)
  pp <- pp[pp$poste == P6_6, , drop = FALSE]
  arrets <- ns$postes_a_arreter(cat_443, v$bilan, p$postes, ns$parties_ligne())
  s1 <- ns$composante_triangle(v, p, tables, cat_443, "double_effet", P6_6, "nombre")
  u <- ns$.unites_demandees(s1, arrets, pp)
  s2 <- if (!is.null(u)) ns$composante_engagement(v, p, tables, cat_443, "double_effet", P6_6, "cout_moyen", u, s1$population)
  c(ns$.combiner_produit(p, cat_443, arrets, pp, ns$.composantes_combinees(cat_443, pp), s1, s2), list(s1 = s1, s2 = s2))
}
# n, N̂, ω, coût et montant des unités de nombre non nul, ou NA, 0, ω, NA et 0 sans une telle unité ; puis le montant du poste
val_446 <- function(x) {
  s <- x$survenances
  s <- s[if (any(s$nombre_deces != 0)) s$nombre_deces != 0 else nrow(s), ]
  c(rbind(s$cout_moyen_dossiers_fenetre, s$nombre_deces, s$nombre_taux_ouverture, s$cout_moyen_valeur, s$montant), x$cellules$montant)
}
arr_446 <- function(...) { x <- tardifs_446(...)$cellules; paste(x$motif_arret, attr(x, "identifiant_arret")) }
ind_446 <- function(x, regle) { i <- x$indicateurs[x$indicateurs$regle == regle, ]; paste(i$valeur_retenue, i$depassement, i$detail) }
prob_446 <- "probabilite_ouverture_moyenne"
sans_446 <- "double_effet_sans_dossier_deces"
exclu_446 <- "dossier_fenetre_exclu"
exclure_446 <- function(ids) function(v) exclure6(v, "dossiers", ids)
# dossier de plus, copie de `id`, rattaché à la copie CE8 de CE1
sur_ce8 <- function(b, id, nouveau) copier_443(b, "dossiers", "id_dossier", id, id_dossier = nouveau, id_garantie_souscrite = if (startsWith(id, "DD")) "GD1_CE8" else "GE1_CE8")
# paramètre de la composante de coût ; survenances comparées à `attendu` (n, N̂, ω, coût, poste)
cout_446 <- function(nom, valeur) function(p) { p$postes$double_effet$tardifs$cout_moyen$parametres[[nom]] <- valeur; p }
K_446 <- function(k) cout_446("survenances_cout", k)
x1_446 <- tardifs_446()
verifier_egal("E1 et E2, calculer_provisions() : poste des tardifs et total de la garantie (§ 9.3), statut, provision, méthode, aucun dossier ; le poste seul rend la même cellule et les mêmes survenances",
              { p <- c("tardifs", "total"); sans_attribut <- function(x) { rownames(x) <- NULL; x[c("montant", "statut_resultat", "provision", "methode", "nombre_dossiers")] }
                list(c(vapply(p, cel6, 0, r = r1), vapply(p, cel6, 0, r = r2)), cel6(r1, P6_6, "statut_resultat"), cel6(r2, P6_6, "statut_resultat"), cel6(r1, P6_6, "provision"), cel6(r1, P6_6, "methode"), cel6(r1, P6_6, "nombre_dossiers"),
                     identical(r1$survenances, x1_446$survenances), cel6(r1, P6_6), nrow(dos_p6(r1, P6_6))) },
              list(c(tardifs = 1223.7759941887, total = 679193.4147288522, tardifs = 0, total = 706562.6416469342), "jugement_expert", "exact", "psap_vie",
                   "nombre:deces_tardifs_taux_ouverture;cout_moyen:vap_moyenne_ouverture", 0L, TRUE, 1223.7759941887, 0L), tolerance = TOL)
verifier_egal("E1, 2025-T4 : colonnes du champ survenances (§ 7.6), écart-type NA (hypothese_mack_contredite) ; colonnes propres au capital décès et aux rentes : NA ; seule survenance de nombre non nul",
              { s <- r1$survenances; u <- s[s$nombre_deces != 0, ]
                na <- c("capital_moyen", "facteur_revalorisation", "facteur_issue", "facteur_frais", "capitaux_reconstitues_fenetre", "part_sans_suite_observee", "cv_capitaux_fenetre", "capital_max_fenetre",
                        "rentes_fenetre", "dossiers_sans_rente_fenetre", "motif_variance")
                list(u$survenance, unlist(u[c("nombre_deces", "nombre_taux_ouverture", "nombre_valeur", "cout_moyen_valeur", "cout_moyen_valeur_futurs", "cout_moyen_valeur_echus", "cout_moyen_cv_valeurs_fenetre", "cout_moyen_valeur_max_fenetre")], use.names = FALSE),
                     round(c(u$cout_moyen_variance_processus, u$cout_moyen_variance_estimation), 2), format(u$cout_moyen_date_deces_conventionnelle),
                     c(u$cout_moyen_dossiers_fenetre, u$cout_moyen_exclus_engagement_fenetre, u$cout_moyen_sinistres_sans_dossier_fenetre, u$cout_moyen_dossiers_iad_fenetre),
                     c(u$cout_moyen_statut_resultat, u$cout_moyen_hypotheses_defaut, u$motif_ecart_type), u$ecart_type, all(is.na(unlist(u[paste0("cout_moyen_", na)]))),
                     s$montant[s$nombre_deces == 0] == 0) },
              list("2025-T4", c(0.3846153846, 0.5342105263, 0.2054655870, 5956.1117352634, 5919.1279638458, 36.9837714176, 1.0632238416, 17069.4139202020),
                   c(499673661.65, 8020567.20), "2025-11-15", c(5L, 0L, 3L, 0L), c("jugement_expert", "D03a;D03h", "hypothese_mack_contredite"), NA_real_, TRUE, rep(TRUE, 43L)), tolerance = TOL)
verifier_egal("E2 : N̂ nul, ω 0,6, unités `exact`, écart-type et parts à 0, coût non demandé (colonnes cout_moyen_* à NA)",
              { s <- r2$survenances; list(nrow(s), unique(s[c("montant", "statut_resultat", "nombre_deces", "nombre_taux_ouverture", "ecart_type", "ecart_type_processus", "ecart_type_estimation", "motif_ecart_type")]), all(is.na(s[startsWith(names(s), "cout_moyen_")]))) },
              list(11L, data.frame(montant = 0, statut_resultat = "exact", nombre_deces = 0, nombre_taux_ouverture = 0.6, ecart_type = 0, ecart_type_processus = 0, ecart_type_estimation = 0, motif_ecart_type = NA_character_, stringsAsFactors = FALSE), TRUE))
verifier_egal("indicateurs du poste, dans l'ordre du § 8.5 : E1, probabilité moyenne, dossier double effet sans dossier deces (DE15), R132_3_1 de 2025, décès simultanés DE11 et DE12 ; E2, les deux premières ; tables lues : mortalité du conjoint et série TME (§ 8.3)",
              { f <- function(r) { i <- r$indicateurs[r$indicateurs$poste == P6_6, ]; list(i$regle, i$valeur_regle, i$valeur_retenue, i$depassement, i$detail) }
                y <- r1$fiche$parametres_retenus$postes; list(f(r1), f(r2), y$usages_tables[y$poste == P6_6]) },
              { d <- "segment=ensemble;deces=19;ecartes=0"
                list(list(c(prob_446, sans_446, "R132_3_1", exclu_446, exclu_446), c(NA, 0, 0.03, NA, NA), c(0.5342105263157895, 1, 0.03, NA, NA), c(FALSE, TRUE, FALSE, TRUE, TRUE),
                          c(d, "id_dossier=DE15", "annee=2025;minimum;ip_renvoi_L932-23_incertain;depart_second_deces_par_interpretation", "id_dossier=DE11;cause=deces_simultane;segment=ensemble", "id_dossier=DE12;cause=deces_simultane;segment=ensemble")),
                     list(c(prob_446, sans_446), c(NA, 0), c(0.6, 1), c(FALSE, TRUE), c(d, "id_dossier=DE15")), "mortalite_conjoint_fictive_b6;tme_fictive_v1_03") }, tolerance = TOL)
# valeur de chaque dossier de la fenêtre (§ 7.4), calculé avec les autres (services de la composante)
p_446 <- canoniser_plan(plan6())
v_e1_446 <- ns$vue_a_date(b6, A6, p_446$donnees, p_446$conventions)
transpose_446 <- function(ids, e = 0, date = D("2025-11-15"), v = v_e1_446) {
  et <- ns$etats_a_date(v, "double_effet", "engagement")
  su <- ns$suivi_conjoint_a_date(v, "engagement")
  et <- et[match(ids, et$id_dossier), ]
  su <- su[match(ids, su$id_dossier), ]
  par <- p_446$postes$double_effet$engagements_en_cours$parametres
  ns$.second_deces_calcul(v, ns$.unites_dossiers_conjoint(v, et), su, "deces", ns$.loi_conjoint(p_446, tb6), par, "taux_tarif", list(apres = 0.02, avant = 0.01), ns$.revalorisation_plan(p_446),
                          p_446$conventions, "engagements_en_cours", transposition = list(date = date, taux_evolution_capitaux = e))$dossiers
}
fenetre_e1_446 <- paste0("DE", c(2, 4, 8, 14, 17))
d_446 <- transpose_446(fenetre_e1_446)
verifier_egal("dossiers de la fenêtre transposés au 2025-11-15 (§ 7.4) : capital, fin de charge, parts postérieure et antérieure ; s² et moyenne des variances (§ 7.5)",
              { x <- d_446$valeur_apres + d_446$valeur_avant
                list(d_446$capital, format(d_446$fin), d_446$valeur_apres, d_446$valeur_avant, round(c(var(x), mean(d_446$moment2 - x^2)), 3)) },
              list(c(48750, 77000, 82500, 80000, 46750), c("2034-06-08", "2042-02-28", "2031-10-12", "2050-11-14", "2035-11-15"),
                   c(3423.4306542440, 5021.9101889083, 1816.4114514600, 17031.1290774220, 2302.7584471948), c(70.0564618255, 14.7344836505, 39.4560938132, 38.2848427800, 22.3869750188),
                   c(40102835.983, 459570825.671)), tolerance = TOL)
verifier_egal("évolution des capitaux : valeur du dossier x (1 + e)^durée(S, t_u), second moment x son carré ; date de décès antérieure à la survenance (décalage négatif) : même calcul, dossier valorisé",
              { x <- transpose_446("DE4", 0.02); t <- ns$duree_annees(D("2024-02-20"), D("2025-11-15"), p_446$conventions); y <- transpose_446("DE4", date = D("2023-05-15"))
                list(x$valeur_apres / d_446$valeur_apres[2L], x$moment2 / d_446$moment2[2L], c(is.na(y$arret), y$valeur_apres > 0, y$valeur_avant > 0), format(y$fin)) },
              { list(1.02^(315 / 366 + 319 / 365), 1.02^(2 * (315 / 366 + 319 / 365)), c(TRUE, TRUE, TRUE), "2039-08-28") }, tolerance = TOL)
verifier_egal("nombre de versements : espérance du carré (§ 7.5), `global` : celle du nombre ; `par_enfant` : (ΣP)² + ΣP(1 − P), deux enfants de probabilités 1 et 0,5 ; second moment, un pas : p·y²·E[n²], frais compris",
              { e <- data.frame(enfant = c(1, 2, 2), fin = c(100, 100, 50), poids = c(1, 0.5, 0.5)); f <- ns$.nombre_enfants_charge
                pas <- data.frame(debut = as.numeric(A6), fin = as.numeric(A6) + 365, date = as.numeric(A6) + 365, probabilite = 0.25)
                v <- ns$.valoriser_second_deces("u", pas, 1000, 1.5, A6, 0, NULL, list(type = "taux", taux = 0.25, origine = A6), 0.1, p_446$conventions, A6, 2.5)
                list(f(e, 80, "par_enfant"), f(e, 80, "par_enfant", TRUE), f(e, 80, "global", TRUE), v$valeur, v$moment2) },
              list(1.5, 2.5, 1, 0.25 * 1000 * 1.1 * 0.8 * 1.5, 0.25 * 880^2 * 2.5), tolerance = TOL)

# --- montants (§ 10.2, « 5b », point 2) ---
b_ce8_446 <- ce8_445(b6, "AN4")
b_de4b_446 <- sur_ce8(b_ce8_446, "DE4", "DE4B")
verifier_egal("montants de E1 modifié : DE12, puis DE11, second décès le lendemain ; DE4 exclu ; DE2 seul ; DE4B sur CE8 sans, puis avec dossier deces ; DD1B sur CE8 ; DE8 non instruit (second décès supposé : aucun arrêt ; famille connue, valeur de E1, #447)",
              { du11 <- poser6(membre_443(b6, "MN11C", "date_deces", D("2024-09-15")), "evenements", "id_evenement", "EV11", "date_effet", D("2024-09-15"))
                m_446 <- list(tardifs_446(membre_443(b6, "MN12C", "date_deces", D("2024-09-15"))), tardifs_446(du11), tardifs_446(vue = exclure_446("DE4")), tardifs_446(vue = exclure_446(paste0("DE", c(4, 8, 14, 17)))),
                          tardifs_446(b_de4b_446), tardifs_446(sur_ce8(b_de4b_446, "DD4", "DD4B")), tardifs_446(sur_ce8(ce8_445(b6), "DD1", "DD1B")),
                          tardifs_446(poser6(b6, "sinistres", "id_sinistre", "SN8", "date_instruction", D(NA))))
                lapply(m_446, val_446) },
              { v <- function(n, N, w, c, p) c(n, N, w, c, p, p); N <- 5 / 13; w <- 10.15 / 19
                list(v(6, N, w, 5577.5519357111, 1145.9949827423), v(6, N, w, 5748.4428974413, 1181.1071945148), v(4, N, w, 6185.9785009396, 1271.0057041404), v(1, N, w, 3493.4871160695, 717.7913811357),
                     v(6, N, w, 5802.8672248127, 1192.2895208876), v(6, 5 / 14, 0.5225, 5802.8672248127, 1082.8564732017), v(5, 6 / 13, 0.5375, 5956.1117352634, 1477.5738727865), v(5, N, w, 5956.1117352634, 1223.7759941887)) }, tolerance = TOL)
verifier_egal("les mêmes : dossiers écartés de la moyenne et leur cause ; un seul dossier, variance du coût non définie ; double_effet_sans_dossier_deces jugé par contrat : DE4B sans, puis avec DD4B",
              list(lapply(m_446[1:3], ind_446, exclu_446), m_446[[3L]]$s2$unites$exclus_engagement_fenetre, m_446[[4L]]$s2$unites[c("motif_variance", "variance_processus", "variance_estimation", "cv_valeurs_fenetre")],
                   vapply(m_446[5:7], ind_446, "", sans_446)),
              { s <- function(k) paste0("NA TRUE id_dossier=DE", k, ";cause=deces_simultane;segment=ensemble")
                list(list(s(11), s(12), c(s(11), s(12), "NA TRUE id_dossier=DE4;segment=ensemble")), 1L,
                     data.frame(motif_variance = "variance_capitaux_non_definie", variance_processus = NA_real_, variance_estimation = NA_real_, cv_valeurs_fenetre = NA_real_, stringsAsFactors = FALSE),
                     c("2 TRUE id_dossier=DE15,DE4B", rep("1 TRUE id_dossier=DE15", 2L))) })
sexe5_446 <- poser6(b6, "assures", "id_assure", "AN5", "sexe", NA_character_)
verifier_egal("AN5 de sexe manquant, D03b déclarée : E1, écarté de ω seul, signalé ; E2, π globale : rien d'écarté, 0 `exact` ; naissance manquante : de même qu'un sexe manquant",
              { f <- hyp_p6("D03b", "assure=M"); y <- tardifs_446(sexe5_446, f); z <- tardifs_446(sexe5_446, f, E2_443)
                list(val_446(y), ind_446(y, prob_446), val_446(z), z$cellules$statut_resultat, ind_446(z, prob_446), val_446(tardifs_446(poser6(b6, "assures", "id_assure", "AN5", "date_naissance", D(NA))))) },
              { v <- c(5, 5 / 13, 0.5388888889, 5956.1117352634, 1234.4932442747, 1234.4932442747)
                list(v, paste(9.7 / 18, "TRUE segment=ensemble;deces=19;ecartes=1"), c(NA, 0, 0.6, NA, 0, 0), "exact", "0.6 FALSE segment=ensemble;deces=19;ecartes=0", v) }, tolerance = 1e-9)
# invalidité absolue et définitive (§ 5.2)
effet_446 <- function(effet) function(p) { p$liens$double_effet$deces$double_effet$iad <- c(list(effet = effet), if (effet == "ouvre") list(probabilite_reconnaissance = list(comptes_sociaux = 0.4))); p }
verifier_egal("SN1 en `iad` : `ouvre`, poids entier quelle que soit la probabilité de reconnaissance ; `n_ouvre_pas`, retirée du triangle et de ω ; SN4 : retirée aussi de la fenêtre ; comptée parmi les dossiers nés d'une `iad` sous `ouvre`",
              { f <- function(k, e) tardifs_446(iad_443(k = k), effet_446(e)); y <- f(4, "n_ouvre_pas")
                list(val_446(f(1, "ouvre")), val_446(f(1, "n_ouvre_pas")), f(4, "ouvre")$s2$unites$dossiers_iad_fenetre, y$s2$unites$dossiers_fenetre, y$s2$unites$valeur) },
              list(c(5, 5 / 13, 10.15 / 19, 5956.1117352634, 1223.7759941887, 1223.7759941887), c(5, 4 / 13, 0.5305555556, 5956.1117352634, 972.3225140473, 972.3225140473), 1L, 4L, 6185.9785009396), tolerance = TOL)
verifier_egal("`iad` sans dossier deces : comptée par double_effet_sans_dossier_deces sous `ouvre`, non sous `n_ouvre_pas` ; entrée absente : plan_incomplet, après les arrêts du poste (sexe refusé ; bilan)",
              { b <- iad_443(k = 4); b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DD4", ]
                c(ind_446(tardifs_446(b, effet_446("ouvre")), sans_446), ind_446(tardifs_446(b, effet_446("n_ouvre_pas")), sans_446), refus6(tardifs_446(iad_443())),
                  arr_446(poser6(iad_443(), "assures", "id_assure", "AN9", "sexe", "X")), arr_446(poser6(iad_443(), "dossiers", "id_dossier", "DE2", "id_sinistre", "SNX"))) },
              c("2 TRUE id_dossier=DE15,DE4", "1 TRUE id_dossier=DE15", "plan_incomplet", "liens$double_effet$deces$double_effet$iad", "SN1", "hors_domaine DD9", "D04b NA"))
# deux segments, puis trois : la fenêtre se lit par sinistre
maille_446 <- function(p) { p$perimetre$segmentations <- list(nature = list(regle = "nature_contrat")); p$postes$double_effet$tardifs$nombre$parametres$maille <- "nature"; p }
b_seg_446 <- copier_443(ce8_445(b_ce8_446, "AN1"), "affiliations", "id_affiliation", "AF19", id_affiliation = "AF19_CE8", id_contrat = "CE8")
for (t in c("contrats", "garanties_souscrites", "parametres")) b_seg_446[[t]] <- b_seg_446[[t]][!duplicated(b_seg_446[[t]]), ]
b_seg_446$contrats$nature_contrat[b_seg_446$contrats$id_contrat == "CE8"] <- "collectif_facultatif"
for (k in c("DD1", "DD4", "DD19", "DE4")) b_seg_446 <- sur_ce8(b_seg_446, k, paste0(k, "B"))
verifier_egal("maille nature_contrat : montants par segment ; DE4 et DE4B une fois dans chaque segment valorisé ; segment `individuel` : N̂ nul, coût non demandé ; lignes par segment",
              lapply(list(b6, b_seg_446), function(b) { y <- tardifs_446(b, maille_446); list(val_446(y), ind_446(y, prob_446), ind_446(y, exclu_446)) }),
              { s <- paste0("NA TRUE id_dossier=DE", 11:12, ";cause=deces_simultane;segment=collectif_obligatoire"); w <- paste(9.6 / 18, "FALSE segment=collectif_obligatoire;deces=18;ecartes=0")
                i <- "0.55 FALSE segment=individuel;deces=1;ecartes=0"
                list(list(c(4, 5 / 12, 9.6 / 18, 3177.7861890288, 706.1747086731, 706.1747086731), c(w, i), s),
                     list(c(2, 1, 0.5, 5036.6446725588, 2518.3223362794, 5, 5 / 12, 9.6 / 18, 3549.5578857348, 788.7906412744, 3307.1129775538), c("0.5 FALSE segment=collectif_facultatif;deces=3;ecartes=0", w, i), s)) }, tolerance = TOL)

# --- arrêts (§ 10.2, « 5b », point 3) ---
second_446 <- function(date, b = b6) poser6(b, "evenements", "id_evenement", "EV11", "date_effet", D(date))
# DE4, conjoint AN20, dont le sinistre SN20, déclaré avant sa survenance, a une date tenue pour inconnue (D02a `regle`)
date_inconnue_446 <- function(b) {
  b <- poser6(membre_443(b, "MN4C", "id_assure_membre", "AN20"), "sinistres", "id_sinistre", "SN20", "date_declaration", D("2025-08-01"))
  b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DD20", ]
  b
}
# arrêté égal à l'extraction : un événement sans date y est visible ; à un arrêté antérieur, le bilan arrête le poste, sans clé
a_extraction_446 <- function(b) { b$extraction$date_extraction <- A6; b }
personne_446 <- sur_ce8(copier_443(b_ce8_446, "famille", "id_membre", "MN4C", id_membre = "MN4K", lien = "concubin"), "DE4", "DE4B")
personne_446$garanties_souscrites$conjoint_vise[personne_446$garanties_souscrites$id_garantie_souscrite == "GE1_CE8"] <- "marie_pacs_concubin"
mort_1800_446 <- function(b, membre) membre_443(b, membre, "date_deces", D("1800-01-01"))
verifier_egal("arrêts du coût, E1 : fenêtre trop longue ; K = 6, simultanés seuls ; K = 6, l'un à ligne refusée ; DE11 sans date de second décès, à l'arrêté de l'extraction, K = 8 et 6, et à un arrêté antérieur ; DE4 clos, conjoint de décès refusé",
              c(arr_446(f = K_446(45L)), arr_446(f = K_446(6L)), arr_446(mort_1800_446(b6, "MN12C"), K_446(6L)), arr_446(a_extraction_446(second_446(NA))), arr_446(a_extraction_446(second_446(NA)), K_446(6L)), arr_446(second_446(NA)),
                arr_446(mort_1800_446(clos_443(b6, "DE4"), "MN4C"))),
              c("fenetre_cout_incomplete ensemble", "cout_moyen_non_determine ensemble", "D02c DE12", rep("manquant_obligatoire DE11", 2L), "manquant_obligatoire NA", "D02c DE4"))
verifier_egal("second décès indéterminé (M1483) : date inconnue, DE4 ouvert, puis clos ; personne inconnue ; date antérieure au premier décès ; une ligne refusée (DE11) passe avant (DE4)",
              c(arr_446(date_inconnue_446(b6), d02a_445), arr_446(date_inconnue_446(clos_443(b6, "DE4")), d02a_445), arr_446(sd_443(personne_446, "DE4B")), arr_446(second_446("2024-09-01")),
                arr_446(a_extraction_446(date_inconnue_446(second_446(NA))), d02a_445)),
              c(rep("parametre_non_determine DE4", 3L), "parametre_non_determine DE11", "manquant_obligatoire DE11"))
verifier_egal("calcul d'un dossier : aucun conjoint enregistré ; enfant mort à une date inconnue ; ligne d'affiliation refusée",
              c(arr_446({ b <- b6; b$famille <- b$famille[b$famille$id_membre != "MN4C", ]; b }),
                arr_446(vue = function(v) { v$ctx$d02a$famille$date_deces <- list(masque = ns$valeurs_vue(v, "famille", "id_membre") %in% "MN41", valeur = NULL); v }),
                arr_446(poser6(b6, "affiliations", "id_affiliation", "AF4", "date_debut", D("1700-01-01")))), c(rep("famille_non_determinee DE4", 2L), "D02c DE4"))
verifier_egal("arrêts du nombre : sexe ou naissance refusés d'un assuré décédé, dossier double effet clos, taux global et N̂ nul compris, ligne exposée ; aucun π connu dans le segment, N̂ nul ; π globale : 0, `exact`",
              { refus <- poser6(b6, "assures", "id_assure", "AN9", "sexe", "X"); nus <- b6; nus$assures$date_naissance[] <- NA
                pi_e1 <- function(p) { p$liens <- plan6()$liens; p }; t <- tardifs_446(nus, nom = E2_443)$cellules
                list(arr_446(refus), arr_446(refus, nom = E2_443), attr(tardifs_446(refus, nom = E2_443)$cellules, "refus_ligne"), arr_446(poser6(b6, "assures", "id_assure", "AN9", "date_naissance", D("1800-01-01"))),
                     arr_446(nus, pi_e1, E2_443), c(t$montant, t$statut_resultat)) },
              list("hors_domaine DD9", "hors_domaine DD9", 1L, "D02c DD9", "parametre_non_determine ensemble", c("0", "exact")))
verifier_egal("assuré décédé hors de la fenêtre du triangle (historique débutant en 2022) : sexe refusé sans effet, ligne non exposée ; bilan : id_sinistre de DE2 manquant, orphelin",
              { b <- poser6(b6, "assures", "id_assure", "AN9", "sexe", "X"); b$extraction$debut_historique <- D("2022-01-01"); y <- tardifs_446(b)$cellules
                c(paste(y$motif_arret, length(attr(y, "refus_ligne"))), arr_446(poser6(b6, "dossiers", "id_dossier", "DE2", "id_sinistre", NA_character_)), arr_446(poser6(b6, "dossiers", "id_dossier", "DE2", "id_sinistre", "SNX"))) },
              c("NA 0", "manquant_obligatoire NA", "D04b NA"))

# --- autres (§ 10.2, « 5b », point 4) ---
verifier_egal("enfant de DE4 mort après S : montant inchangé ; mort le jour de S, conjoint non visé, ou mort avant S : DE4 à 0, gardé dans la moyenne (0 et n = 5)",
              { y <- lapply(list(membre_443(b6, "MN41", "date_deces", D("2025-06-01")), membre_443(b6, "MN41", "date_deces", D("2024-02-20")), membre_443(b6, "MN4C", "lien", "concubin"), membre_443(b6, "MN4C", "date_deces", D("2024-01-01"))), function(b) tardifs_446(b)$s2$unites)
                list(vapply(y, `[[`, 0, "valeur"), vapply(y, `[[`, 0L, "dossiers_fenetre")) },
              list(c(5956.1117352634, rep(5956.1117352634 - 5036.6446725589 / 5, 3L)), rep(5L, 4L)), tolerance = TOL)
verifier_egal("faits postérieurs à S non lus : DE4 clos `sans_suite` ; DE4 au second décès du 2025-06-01, capital fixé, réglé et clos : montants inchangés",
              { b <- ev_443(sd_443(b6, "DE4", "2025-06-01"), "DE4", "fixation_capital", "2025-07-01", montant = 77000)
                lapply(list(clos_443(b6, "DE4"), verse_443(b, "DE4", "2025-08-01")), function(b) val_446(tardifs_446(b))) },
              rep(list(c(5, 5 / 13, 10.15 / 19, 5956.1117352634, 1223.7759941887, 1223.7759941887)), 2L), tolerance = TOL)
verifier_egal("segment sans aucun décès (M1484), E1 et E2 : aucun arrêt, 0 `exact`, ω NA, parts de variance et écart-type à 0, motifs NA, coût non demandé ; 17 dossiers double effet sans dossier deces",
              { b <- b6; b$dossiers <- b$dossiers[!startsWith(b$dossiers$id_dossier, "DD"), ]
                lapply(noms_443, function(n) { y <- tardifs_446(b, nom = n); s <- y$survenances
                  list(y$cellules$motif_arret, y$cellules$montant, y$cellules$statut_resultat, unique(s[c("montant", "nombre_deces", "nombre_taux_ouverture", "nombre_variance_processus", "nombre_variance_estimation", "ecart_type", "ecart_type_processus", "ecart_type_estimation")]),
                       unique(c(s$nombre_motif_variance, s$motif_ecart_type, s$cout_moyen_valeur)), ind_446(y, prob_446), sub(" id.*$", "", ind_446(y, sans_446))) }) },
              rep(list(list(NA_character_, 0, "exact", data.frame(montant = 0, nombre_deces = 0, nombre_taux_ouverture = NA_real_, nombre_variance_processus = 0, nombre_variance_estimation = 0, ecart_type = 0, ecart_type_processus = 0, ecart_type_estimation = 0),
                            NA_character_, "NA FALSE segment=ensemble;deces=0;ecartes=0", "17 TRUE")), 2L))
verifier_egal("statut du coût : approximation_numerique sans hypothèse par défaut ni coefficient de mortalité (DE14 et DE17 exclus, taux déclaré) ; jugement_expert si le capital évolue",
              { f <- function(e) function(p) { p <- cout_446("taux_evolution_capitaux", e)(kappa6(1)(p)); p$taux$double_effet$tardifs$comptes_sociaux <- 0.01; p }
                vapply(c(0, 0.01), function(e) { u <- tardifs_446(f = f(e), vue = exclure_446(c("DE14", "DE17")))$s2$unites; paste(u$statut_resultat, u$hypotheses_defaut, u$dossiers_fenetre) }, "") },
              c("approximation_numerique  3", "jugement_expert  3"))
verifier_egal("dossier de la fenêtre dont le code de garantie est refusé (appel direct ; le nombre s'arrête d'abord) : arrêt sur la ligne refusée, exposée",
              { v <- ns$vue_a_date(poser6(b6, "garanties_souscrites", "id_garantie_souscrite", "GE2", "code_garantie", "zzz"), A6, p_446$donnees, p_446$conventions); u <- x1_446$s1$unites
                y <- ns$composante_engagement(v, p_446, tb6, cat_443, "double_effet", P6_6, "cout_moyen", data.frame(u[c("segment", "survenance", "debut", "fin")], a_valoriser = u$valeur != 0), x1_446$s1$population)
                list(y$arret, y$refus_ligne, nrow(y$unites)) }, list(list(motif = "hors_domaine", identifiant = "DE17"), 1L, 0L))
verifier_egal("plan : chaque entrée du poste exigée (plan_incomplet) ; hors domaine, entrée inconnue, π de longueurs différentes : plan_invalide ; hypothèse déclarée pour les seuls tardifs, que rien ne lit : plan_invalide",
              { essai <- function(f) refus6(canoniser_plan(f(plan6())))[1:2]
                retirer <- function(...) { ch <- c(...); function(p) { p[[ch]] <- NULL; p } }
                lapply(list(retirer("postes", "double_effet", "tardifs"), retirer("postes", "double_effet", "tardifs", "cout_moyen", "parametres", "survenances_cout"),
                            retirer("postes", "double_effet", "tardifs", "cout_moyen", "parametres", "date_deces"), retirer("postes", "double_effet", "tardifs", "cout_moyen", "parametres", "taux_evolution_capitaux"),
                            retirer("postes", "double_effet", "tardifs", "nombre", "parametres", "tete_sans_unite"), retirer("frais", "double_effet", "tardifs", "comptes_sociaux", "taux_chargement_psap"),
                            retirer("frais", "double_effet", "tardifs", "comptes_sociaux", "taux_chargement_gestion"), retirer("taux", "double_effet", "tardifs"),
                            cout_446("taux_evolution_capitaux", -1), cout_446("origine_survie", "arrete"), function(p) { p$liens$double_effet$deces$double_effet$probabilite_ouverture$comptes_sociaux$F <- 0.3; p },
                            function(p) { p$donnees$hypotheses <- c(p$donnees$hypotheses, list(list(motif = "D03a", referentiel = "comptes_sociaux", poste = "tardifs", valeur = "regle"))); p }), essai) },
              { i <- function(x) c("plan_incomplet", x); v <- function(x) c("plan_invalide", x); t <- "postes$double_effet$tardifs"; c1 <- paste0(t, "$cout_moyen$parametres$")
                list(i(t), i(paste0(c1, "survenances_cout")), i(paste0(c1, "date_deces")), i(paste0(c1, "taux_evolution_capitaux")), i(paste0(t, "$nombre$parametres$tete_sans_unite")), i("frais$double_effet$tardifs$comptes_sociaux$taux_chargement_psap"),
                     i("frais$double_effet$tardifs$comptes_sociaux$taux_chargement_gestion"), i("taux$double_effet$tardifs"), v(paste0(c1, "taux_evolution_capitaux")), v(paste0(c1, "origine_survie")),
                     v("liens$double_effet$deces$double_effet$probabilite_ouverture$comptes_sociaux$F"), v("donnees$hypotheses")) })
# --- compléments (spécification `0.1.23` et reprise de l'audit) ---
mourir_446 <- function(b) { d <- setdiff(b$dossiers$id_dossier[startsWith(b$dossiers$id_dossier, "DE")], c("DE9", "DE10")); for (x in d) b <- clos_443(b, x); b }
nul_446 <- function(p) { p$revalorisation$capital_deces$taux_par_annee[] <- 0; p }
non_vise_446 <- function(b, k, date) membre_443(sd_446(b, k, date), paste0("MN", k, "C"), "lien", "concubin")
sd_446 <- function(b, k, date) { b <- sd_443(b, paste0("DE", k), date); n <- nrow(b$evenements); b$evenements$date_saisie[n] <- D(date) + 80; b }
verifier_egal("R132_3_1, tous dossiers clos, taux légal nul (§ 10.2, `0.1.23`) : 1 223,76, une ligne en dépassement ; DE4 sans droit, second décès le jour de S : écarté comme simultané, n = 4",
              { y <- tardifs_446(mourir_446(b6), nul_446); i <- y$indicateurs[y$indicateurs$regle == "R132_3_1", ]
                z <- tardifs_446(non_vise_446(b6, 4, "2024-02-20"))
                list(y$cellules$montant, i$valeur_retenue, i$depassement, sub(";.*$", "", i$detail), z$s2$unites$dossiers_fenetre, z$cellules$montant, ind_446(z, exclu_446)[3L]) },
              list(1223.7616562640, 0, TRUE, "annee=2025", 4L, 1271.0057041404, "NA TRUE id_dossier=DE4;cause=deces_simultane;segment=ensemble"), tolerance = TOL)
verifier_egal("dossier sans droit, second décès antérieur à S (DE11, conjoint `concubin`, ou mort avant S dans la famille) : aucun arrêt, 0 dans la moyenne, n = 6",
              lapply(list(membre_443(second_446("2024-09-01"), "MN11C", "lien", "concubin"), membre_443(second_446("2024-09-01"), "MN11C", "date_deces", D("2024-09-01"))),
                     function(b) { y <- tardifs_446(b)$s2$unites; c(y$dossiers_fenetre, y$valeur) }), rep(list(c(6, 5956.1117352634 * 5 / 6)), 2L), tolerance = TOL)
# IAD de survenance inconnue, effet non déclaré : aucun refus ; elle n'est pas dans le triangle, faute de dossier deces
iad_nd_446 <- avant_445(sans_dossier_443(b_443, "DD1"), "SN1")
verifier_egal("IAD de survenance inconnue (SN1, D02a `regle`), sans dossier deces, entrée `iad` absente, garanties deces et double_effet : aucun refus ; capital décès (valeur du moteur avant #446) et dossiers à ouvrir rendus, postes des dossiers arrêtés ; tardifs : ceux de 18 décès, SN1 absent",
              { r <- calc6(iad_nd_446, function(p) d02a_445(deces6(p)), tables = tables_d6); x <- r$provisions
                list(round(x$montant[x$garantie == "deces" & x$poste == "total"], 2), cel6(r, P4_6), cel6(r, P5_6), cel6(r, P1_6, "motif_arret"), cel6(r, P6_6)) },
              list(1743579.08, 12444.8648178771, 246.4695839369, "parametre_non_determine", 972.3225140473), tolerance = TOL)
verifier_egal("IAD de survenance inconnue, entrée absente, E1, SN1 en `iad` (§ 5.2, `0.1.23`) : DD1 dans le triangle, arrêt sous sa clé ; DD1 retiré, calculé sans elle ; IAD de survenance connue, fenêtre trop longue : l'entrée absente se refuse avant l'arrêt du coût, seul sous `ouvre`",
              { b <- avant_445(iad_443(), "SN1")
                list(arr_446(b, d02a_445), val_446(tardifs_446(sans_dossier_443(b, "DD1"), d02a_445)), refus6(tardifs_446(iad_443(), K_446(45L)))[1L], arr_446(iad_443(), function(p) effet_446("ouvre")(K_446(45L)(p)))) },
              list("survenance_non_determinee DD1", c(5, 4 / 13, 0.5305555556, 5956.1117352634, 972.3225140473, 972.3225140473), "plan_incomplet", "fenetre_cout_incomplete ensemble"), tolerance = TOL)
# lignes lues par un dossier de la fenêtre (§ 7.2) : affiliations de DE4, sans droit, et de DE12, simultané ; enfant de DE4 au
# capital fixé ; décès du conjoint de DE4, assuré ANV, de survenance refusée, avec puis sans second décès propre à DE4
refusee_446 <- function(b, k) poser6(b, "affiliations", "id_affiliation", paste0("AF", k), "date_debut", D("1700-01-01"))
conjoint_assure_446 <- function(b) {
  b <- copier_443(copier_443(b, "assures", "id_assure", "AN4", id_assure = "ANV"), "affiliations", "id_affiliation", "AF4", id_affiliation = "AFV", id_assure = "ANV")
  b <- copier_443(b, "sinistres", "id_sinistre", "SN4", id_sinistre = "SNV", id_assure = "ANV", date_survenance = D("1700-01-01"), date_declaration = D("2025-06-10"),
                  date_saisie = D("2025-06-11"), date_instruction = D(NA))
  membre_443(b, "MN4C", "id_assure_membre", "ANV")
}
verifier_egal("lignes refusées : non lues par un dossier sans droit, un décès simultané, ni, hors du dossier, sous un second décès propre ; lues pour l'enfant d'un dossier au capital fixé, et sans second décès propre",
              { x <- tardifs_446(refusee_446(refusee_446(membre_443(b6, "MN4C", "lien", "concubin"), 4), 12))
                list(x$cellules$motif_arret, x$s2$unites$valeur, x$s2$unites$dossiers_fenetre,
                     c(arr_446(membre_443(ev_443(b6, "DE4", "fixation_capital", "2025-07-01", montant = 77000), "MN41", "date_naissance", D("1700-01-01"))),
                       arr_446(conjoint_assure_446(sd_443(b6, "DE4", "2025-06-01"))), arr_446(conjoint_assure_446(b6)))) },
              list(NA_character_, 5956.1117352634 - 5036.6446725589 / 5, 5L, c("D02c DE4", "NA NA", "D02c DE4")), tolerance = TOL)
verifier_egal("enfant mort avant S, date de décès conventionnelle antérieure à S (DE2, 2023-05-15) : jamais à charge, qu'il soit mort cinq jours ou des années avant S",
              { y <- lapply(c("2024-06-10", "2016-01-01"), function(d) transpose_446("DE2", date = D("2023-05-15"), v = ns$vue_a_date(membre_443(b6, "MN21", "date_deces", D(d)), A6, p_446$donnees, p_446$conventions)))
                list(y[[1L]]$valeur_apres > 0, identical(y[[1L]][c("valeur_apres", "valeur_avant", "moment2")], y[[2L]][c("valeur_apres", "valeur_avant", "moment2")])) }, list(TRUE, TRUE))
verifier_egal("bilan qui n'arrête que le coût (famille.date_naissance en texte), IAD couverte, entrée `iad` absente : l'arrêt passe avant le refus du nombre",
              arr_446({ b <- iad_443(); b$famille$date_naissance <- as.character(b$famille$date_naissance); b }), "type_incompatible NA")
# rente de conjoint de SN4, close par le décès du bénéficiaire le jour de S : une date lue pour écarter, qui ne vaut rien
rente4_446 <- (function(b) {
  k <- b$evenements$id_dossier %in% "DR1"
  b$evenements$id_sinistre[k] <- b$dossiers$id_sinistre[b$dossiers$id_dossier == "DR1"] <- "SN4"
  b$dossiers$date_ouverture[b$dossiers$id_dossier == "DR1"] <- D("2024-04-10")
  b$evenements$date_saisie[k] <- b$rentes$date_saisie <- D("2024-05-02")
  poser6(b, "evenements", "id_evenement", "ER1", "date_effet", D("2024-02-20"))
})(rente6(b6, "MN4C", "2024-02-20"))
verifier_egal("conjoint de DE4 mort le jour de S d'après sa rente (fin de service), D10f `regle` et `signalement` : DE4 écarté, n = 4, D10f absent des hypothèses du coût",
              lapply(c("regle", "signalement"), function(h) { y <- tardifs_446(rente4_446, hyp_p6("D10f", h)); list(y$cellules$montant, y$s2$unites$dossiers_fenetre, grepl("D10f", y$s2$unites$hypotheses_defaut), grep("DE4", ind_446(y, exclu_446), value = TRUE)) }),
              rep(list(list(1271.0057041404, 4L, FALSE, "NA TRUE id_dossier=DE4;cause=deces_simultane;segment=ensemble")), 2L), tolerance = TOL)
# refus de lecture différés, levés par la composante : DE4 est en cours, mais les autres postes ne sont pas appelés ici
seul_deces_446 <- function(motif, valeur) function(p) {
  p$donnees$hypotheses <- c(Filter(function(h) h$motif != motif, p$donnees$hypotheses), lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = "sinistres_declares_non_regles", valeur = valeur)))
  p
}
sexe4_446 <- membre_443(b6, "MN4C", "sexe", NA_character_)
sal4_446 <- poser6(b6, "affiliations", "id_affiliation", "AF4", "salaire_reference", NA_real_)
par_sexe_446 <- function(g) tardifs_446(sexe4_446, function(p) g(par_sexe_p6()$f(p)), tables = c(tb6, list(`mortalite_conjoint_capital/F` = tab6, `mortalite_conjoint_capital/M` = tab6)))
verifier_egal("refus différés du coût : sexe du conjoint lu, D03b d'un autre poste seulement, puis clé absente ; salaire, D03c d'un autre poste, collège absent, débordement ; taux du tarif, D03h d'un autre poste ; capital débordant sans hypothèse : montant_non_fini",
              list(refus6(par_sexe_446(seul_deces_446("D03b", "conjoint=F"))), refus6(par_sexe_446(hyp_p6("D03b", "enfant=F"))),
                   refus6(tardifs_446(sal4_446, seul_deces_446("D03c", "ensemble=28000"))), refus6(tardifs_446(sal4_446, hyp_p6("D03c", "cadres=28000")))[1L], refus6(tardifs_446(sal4_446, hyp_p6("D03c", paste0("ensemble=1", strrep("0", 308L))))),
                   refus6(tardifs_446(f = seul_deces_446("D03h", "0"))), arr_446(param_g6(b6, "GD3", "capital_forfaitaire", 1.79e308))),
              list(c("declaration_manquante", "MN4C"), c("plan_incomplet", "MN4C"), c("declaration_manquante", "AF4"), "plan_incomplet", c("plan_invalide", "capital, solde et montant finis sous le salaire déclaré", "DE4"), c("declaration_manquante", "GE2"), "montant_non_fini NA"))
# statut du coût, DE4 seul dans la moyenne, coefficient 1, taux déclaré
statut_446 <- function(b, tables = tb6, f = identity) {
  g <- function(p) { p <- kappa6(1)(p); p$taux$double_effet$tardifs$comptes_sociaux <- 0.01; e <- p$tables$mortalite_conjoint_capital; t <- tables$mortalite_conjoint_capital
    p$tables$mortalite_conjoint_capital <- c(list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = t$statut, hors_axes = "derniere_valeur"), e["surmortalite"]); f(p) }
  u <- tardifs_446(b, g, vue = exclure_446(paste0("DE", c(2, 8, 14, 17))), tables = tables)$s2$unites
  paste(u$statut_resultat, u$hypotheses_defaut)
}
courte_446 <- ns$construire_table(data.frame(age = 18:31, lx = cumprod(c(100000, 1 - q6[1:13]))), "lx_age", "mortalite_conjoint_courte_446", "fictive", "table fictive, sans source (tests B6b)")
fin_2010_446 <- b6
fin_2010_446$contrats[1L, c("date_fin", "date_saisie_fin")] <- list(D("2010-01-01"), D("2025-01-01"))
fin_2010_446$contrats$motif_fin[1L] <- "resiliation_adherent"
posthume_446 <- function(date) membre_443(b6, "MN41", "date_naissance", D(date))
verifier_egal("naissance décalée au-delà de l'arrêté (enfant né le 2024-05-01, après S) : ramenée au lendemain, comme une naissance du 2024-04-07 ; fin de charge le 2051-12-31",
              { y <- lapply(c("2024-05-01", "2024-04-07"), function(d) transpose_446("DE4", v = ns$vue_a_date(posthume_446(d), A6, p_446$donnees, p_446$conventions)))
                list(format(y[[1L]]$fin), identical(y[[1L]]$valeur_apres, y[[2L]]$valeur_apres), y[[1L]]$substituee) }, list("2051-12-31", TRUE, TRUE))
verifier_egal("statut et hypothèses du coût : témoin ; naissance ramenée au lendemain de l'arrêté ; point hors des axes lu par la seule part antérieure (charge finie avant l'arrêté) ; date de contrat tenue pour inconnue par la vue (D02a)",
              c(statut_446(b6), statut_446(posthume_446("2024-05-01")), statut_446(posthume_446("1998-03-22"), list(mortalite_conjoint_capital = courte_446, serie_tme = tb6$serie_tme)),
                statut_446(fin_2010_446, f = d02a_445)),
              c("approximation_numerique ", "jugement_expert ", "jugement_expert ", "jugement_expert D02a"))
verifier_egal("plusieurs assurés de sexe refusé (AN9, AN10) : plus petit dossier (octets) ; assuré d'une IAD de sexe refusé : lu sous `ouvre`, ni arrêt ni exposition sous `n_ouvre_pas`",
              { x9 <- function(b, id) poser6(b, "assures", "id_assure", id, "sexe", "X"); b <- x9(iad_443(), "AN1"); y <- tardifs_446(b, effet_446("n_ouvre_pas"))$cellules
                c(arr_446(x9(x9(b6, "AN9"), "AN10")), arr_446(b, effet_446("ouvre")), paste(y$motif_arret, length(attr(y, "refus_ligne")))) },
              c("hors_domaine DD10", "hors_domaine DD1", "NA 0"))
verifier("(statique) aucun code de garantie dans la composante de coût ni dans la probabilité moyenne d'ouverture ; une seule écriture du calcul d'un dossier",
         !any(c("double_effet", "deces") %in% unlist(lapply(c(".cout_moyen_second_deces", ".simultaneite_fenetre", ".ouverture_moyenne_triangle", ".refus_assures_triangle", "composante_triangle"), function(f) chaines6(body(ns[[f]]))))) &&
           identical(sort(Filter(function(n) is.function(ns[[n]]) && ".second_deces_calcul" %in% all.names(body(ns[[n]])), ls(ns, all.names = TRUE)), method = "radix"), c(".cout_moyen_second_deces", ".engagement_a_ouvrir", ".engagement_conjoint")))

section("double effet : conjoint désigné comme l'assuré décédé lui-même (#436 ; spécification de B6r, § 1)")
lignes_membre_436 <- function(i) { i <- i[i$regle == "membre_assure_lui_meme", ]; paste(i$poste, i$valeur_regle, i$valeur_retenue, i$depassement, i$detail) }
verifier_egal("E1, MN1C lié à AN1 : total et montants inchangés, une ligne par poste de DE1 ; E1 sans lien fautif : aucune ligne",
              { r <- calc6(membre_443(b6, "MN1C", "id_assure_membre", "AN1"))
                i <- r$indicateurs[r$indicateurs$regle != "membre_assure_lui_meme", ]
                rownames(i) <- NULL
                list(cel6(r, "total"), identical(list(r$provisions, r$dossiers, r$echeanciers, i), list(r1$provisions, r1$dossiers, r1$echeanciers, r1$indicateurs)),
                     lignes_membre_436(r$indicateurs), lignes_membre_436(r1$indicateurs)) },
              list(679193.4147288522, TRUE, paste(c(P1_6, P2_6), "NA NA TRUE id_dossier=DE1;id_membre=MN1C"), character(0)), tolerance = TOL)
verifier_egal("capitaux dus (DE6, DE16 à montant nul), dossier DE14 en cours et clos DE9 (hors du poste) : une ligne par unité de chaque poste, par dossier (octets) ; dernières lignes du poste",
              { b <- b6
                for (k in c(6, 16, 14, 1, 9)) b <- membre_443(b, paste0("MN", k, "C"), "id_assure_membre", paste0("AN", k))
                x <- postes_443(b, list(P_445()))[[1L]]
                list(lapply(unname(x), function(y) lignes_du6(y, "membre_assure_lui_meme")),
                     all(vapply(x, function(y) !is.unsorted(y$indicateurs$regle == "membre_assure_lui_meme"), NA))) },
              { l <- function(k) paste0("id_dossier=DE", k, ";id_membre=MN", k, "C"); list(list(l(c(1, 14)), l(c(1, 14)), l(c(16, 6))), TRUE) })
verifier_egal("dossiers à ouvrir : SN18 (conjoint survivant) aux deux postes, SN19 (second décès connu) au second ; montants inchangés",
              { b <- conjoint_19(b6)
                y <- membre_443(membre_443(b, "MN18C", "id_assure_membre", "AN18"), "MN19C", "id_assure_membre", "AN19")
                x <- ouvrir_445(y); x0 <- ouvrir_445(b)
                list(lapply(unname(x), function(z) lignes_du6(z, "membre_assure_lui_meme")),
                     identical(lapply(x, `[[`, "dossiers"), lapply(x0, `[[`, "dossiers"))) },
              list(list("id_dossier=SN18|GE1;id_membre=MN18C", paste0("id_dossier=SN", 18:19, "|GE1;id_membre=MN", 18:19, "C")), TRUE))
# lignes lues par unité : autre sinistre SN1Z, de l'assuré `assure`, et conjoint lié à `lien` ; MN1C et, s'il existe, MF1C
autre_sinistre_436 <- function(b, assure, nature, survenance, saisie) {
  copier_443(b, "sinistres", "id_sinistre", "SN1", id_sinistre = "SN1Z", id_assure = assure, nature_sinistre = nature, date_survenance = D(survenance),
             date_declaration = D("2025-12-01"), date_saisie = D(saisie), date_instruction = D(NA))
}
lien_436 <- function(b, lien) membre_443(membre_443(b, "MN1C", "id_assure_membre", lien), "MF1C", "id_assure_membre", lien)
# arrêt du bilan sur la survenance refusée ; sinistre sans date de saisie, caché par D03g (400 jours), coefficient de mortalité 1
refuse_436 <- function(b, assure) autre_sinistre_436(b, assure, "deces", "1800-01-01", "2025-12-02")
cache_436 <- function(b, assure) autre_sinistre_436(b, assure, "arret_travail", "2025-11-20", NA)
plan_cache_436 <- plan_443(NULL, f = function(p) { p <- kappa6(1)(hyp_p6("D03g", "regle")(p)); p$donnees$seuils$d03g_delai_jours <- list(sinistres = 400); p })
b_sans_20 <- sans_dossier_443(b6, "DD20")
b_sans_20$sinistres <- b_sans_20$sinistres[b_sans_20$sinistres$id_sinistre != "SN20", ]
lu_436 <- function(b, plan) lapply(unname(postes_443(b, list(plan), postes = c(P1_6, P2_6))[[1L]]), function(y) {
  d <- y$dossiers[y$dossiers$id_dossier == "DE1", ]
  if (nrow(d)) list(round(d$montant, 4), d$statut_resultat, d$hypotheses_defaut) else arrets_443(list(y))
})
verifier_egal(".lectures_second_deces(), MN1C lié à AN1, autre sinistre arret_travail de AN1 caché sous D03g : non lu, DE1 `exact` sans code ; témoin, sinistre de AN20 (sans son décès SN20 ni DD20) et MN1C lié à AN20 : lu, D03g",
              list(lu_436(lien_436(cache_436(b6, "AN1"), "AN1"), plan_cache_436), lu_436(lien_436(cache_436(b_sans_20, "AN20"), "AN20"), plan_cache_436)),
              list(list(list(3382.0699, "exact", ""), list(273.8466, "jugement_expert", "")),
                   list(list(3382.0699, "jugement_expert", "D03g"), list(273.8466, "jugement_expert", "D03g"))))
verifier_egal(".lectures_second_deces(), MN1C lié à AN1, autre sinistre deces de AN1 de survenance refusée : non lu, postes calculés ; témoin, sinistre de AN20 et MN1C lié à AN20 : D02c",
              list(lu_436(lien_436(refuse_436(b6, "AN1"), "AN1"), plan_443(NULL)), lu_436(lien_436(refuse_436(b6, "AN20"), "AN20"), plan_443(NULL))),
              list(list(list(5037.9969, "jugement_expert", ""), list(410.7902, "jugement_expert", "")), as.list(rep("D02c DE1", 2L))))
# règle du porteur : les autres sinistres deces de AN1 y sont lus à un autre titre (assuré de l'unité) ; seules les clés du
# conjoint changent : assurés dont .lectures_porteur() lit les sinistres, d'abord celui de l'unité, puis ses conjoints
cles_436 <- function(b, plan) {
  v <- ns$vue_a_date(b, A6, plan$donnees, plan$conventions)
  u <- data.frame(id_dossier = c("DE2", "DE1"), id_sinistre = c("SN2", "SN1"), assure = c("AN2", "AN1"), contrat = NA_character_, iad = c(FALSE, TRUE), lecteur = TRUE)
  base <- list(suivi = suivi6(v), partage = partage6(v), etats = etats6(v))
  l <- ns$.lectures_porteur(v, u, "double_effet", "deces", function(t) NULL, base)
  l <- Filter(function(x) x$table == "sinistres", l)
  lapply(l, function(x) unique(paste(x$unite, x$cles, recycle0 = TRUE)))
}
verifier_egal(".lectures_porteur(), les deux autres sinistres de AN1 : conjoints de SN1 et de SN21 liés à AN1, aucun sinistre lu au titre du conjoint ; témoin, liés à AN20 : ceux de AN20",
              list(cles_436(lien_436(cache_436(b_443, "AN1"), "AN1"), plan_cache_436), cles_436(lien_436(refuse_436(b_443, "AN1"), "AN1"), plan_443()),
                   cles_436(lien_436(b_443, "AN20"), plan_443())),
              list(list("2 AN1", character(0)), list("2 AN1", character(0)), list("2 AN1", "2 AN20")))
verifier_egal("règle du porteur, mêmes cas : résultat de la base sans le lien (sinistre deces de AN1 toujours lu, D02c ; caché, D03g) ; témoin, conjoints liés à AN20, son sinistre deces de survenance refusée : D02c",
              { p_c <- plan_443(f = function(p) { p$donnees <- plan_cache_436$donnees; p })
                b_r <- refuse_436(b_443, "AN1"); b_c <- cache_436(b_443, "AN1")
                list(identical(lu_436(lien_436(b_c, "AN1"), p_c), lu_436(b_c, p_c)), vapply(lu_436(b_c, p_c), `[[`, "", 3L), unlist(lu_436(b_r, plan_443())), unlist(lu_436(lien_436(b_r, "AN1"), plan_443())),
                     unlist(lu_436(lien_436(refuse_436(b_443, "AN20"), "AN20"), plan_443()))) },
              list(TRUE, rep("D03g", 2L), rep("D02c DE1", 2L), rep("D02c DE1", 2L), rep("D02c DE1", 2L)))

# total de la garantie : l'arrêt ne tenait qu'au lien fautif quand aucune unité sans dossier ne lit l'autre sinistre
total_436 <- function(lien) {
  b <- refuse_436(b6, "AN8")
  b$affiliations <- b$affiliations[!(b$affiliations$id_affiliation %in% "AF8"), ]
  if (lien) b <- membre_443(b, "MN8C", "id_assure_membre", "AN8")
  p <- calc6(b, d11_443("conserver"), E2_443)$provisions
  round(p$montant[p$garantie == "double_effet" & p$poste == "total" & p$segmentation == "ensemble"], 4)
}
verifier_egal("total, plan de E2, AN8 sans affiliation, autre sinistre deces de survenance refusée : avec MN8C lié à AN8, 706 562,6416, valeur de la base sans le lien",
              c(total_436(TRUE), total_436(FALSE)), rep(706562.6416, 2L))

section("double effet : famille connue avant l'instruction (#447 ; spécification de B6r, § 2)")
# SN19, instruction pendante : conjoint né le 1980-04-24, enfant né le 2015-01-01, dossier double effet ouvert ou non
famille_447 <- function(conjoint = TRUE, enfant = TRUE) {
  b <- b6
  if (conjoint) b <- copier_443(b, "famille", "id_membre", "MN18C", id_membre = "MN19C", id_assure = "AN19", id_sinistre = "SN19", date_naissance = D("1980-04-24"), date_saisie = D("2025-12-20"))
  if (enfant) b <- copier_443(b, "famille", "id_membre", "MN181", id_membre = "MN191", id_assure = "AN19", id_sinistre = "SN19", date_naissance = D("2015-01-01"), date_saisie = D("2025-12-20"))
  b
}
dossier_447 <- function(b) copier_443(b, "dossiers", "id_dossier", "DE1", id_dossier = "DE19", id_sinistre = "SN19", date_ouverture = D("2025-12-22"))
unite_447 <- function(b, cle) { x <- calc6(b)$dossiers; x <- x[x$id_dossier == cle & x$garantie == "double_effet", ]; list(x$montant, x$statut_resultat) }
verifier_egal("SN19 non instruit, conjoint et enfant : le dossier ouvert a le capital et les deux parts de l'unité sans dossier (spécification de B6b, § 3.1), jugement d'expert",
              list(unite_447(dossier_447(famille_447()), "DE19"), unite_447(famille_447(), "SN19|GE1")),
              rep(list(list(c(3353.9233711253, 61.9360681110), rep("jugement_expert", 2L))), 2L), tolerance = TOL)
verifier_egal("SN19, capital repris : enfant seul en base, un enfant et 0,6 conjoint du plan (76 500) ; famille supposée d'un dossier à ouvrir, conjoint et 1,5 enfant, sans lire la famille en base (86 250)",
              { capital <- function(supposee) { v <- vue6(dossier_447(famille_447(conjoint = supposee)))
                  u <- data.frame(id_sinistre = "SN19", instruit = FALSE, version = "GE1", survenance = b6$sinistres$date_survenance[b6$sinistres$id_sinistre == "SN19"], stringsAsFactors = FALSE)
                  ns$.capital_unites_conjoint(v, u, supposee, "deces", param6, ouverture_445(), convd, "engagements_en_cours")$capital }
                c(capital(FALSE), capital(TRUE)) }, c(76500, 86250), tolerance = TOL)

section("double effet : ligne cachée par une hypothèse de la vue (#438 ; spécification de B6r, § 5)")
# ligne `i` de `table` sans date de saisie (la dernière), D03g `regle` : cachée au délai `cache`, visible au délai nul ;
# `cle` : montants, puis codes de l'unité dans les postes `postes` ; `iad` : effet `ouvre`, probabilité de 0,4
ligne_438 <- function(b, delai, cle = "DE1", table = "evenements", postes = P1_6, iad = FALSE, i = nrow(b[[table]])) {
  b[[table]]$date_saisie[i] <- D(NA)
  p <- plan_443(if (iad) "ouvre", 0.4, f = function(p) {
    p <- hyp_p6("D03g", "regle")(p)
    p$donnees$seuils$d03g_delai_jours <- stats::setNames(list(delai), table)
    p
  })
  d <- lapply(postes_443(b, list(p), postes = postes)[[1L]], `[[`, "dossiers")
  d <- do.call(rbind, unname(d))
  d <- d[d$id_dossier == cle, ]
  list(d$montant, d$hypotheses_defaut)
}
codes_438 <- function(..., cache = 60) vapply(c(cache, 0), function(d) paste(unique(ligne_438(..., delai = d)[[2L]]), collapse = "|"), "")
P12_438 <- c(P1_6, P2_6)
de1_438 <- c(5037.9969, 410.7902)
arrondi_438 <- function(x) list(round(x[[1L]], 4), x[[2L]])
verifier_egal("clôture de DE1 : cachée, 5 037,9969 et 410,7902, D03g ; visible, 0 au premier poste seul, D03g",
              { b <- ev_443(b6, "DE1", "cloture_dossier", "2025-12-01", "extinction"); lapply(c(60, 0), function(d) arrondi_438(ligne_438(b, d, postes = P12_438))) },
              list(list(de1_438, rep("D03g", 2L)), list(0, "D03g")))
verifier_egal("clôture de DD1, dossier deces du même sinistre, cachée ou visible : mêmes montants, aucun code",
              { b <- ev_443(b6, "DD1", "cloture_dossier", "2025-12-01", "refus"); lapply(c(60, 0), function(d) arrondi_438(ligne_438(b, d, postes = P12_438))) },
              rep(list(list(de1_438, rep("", 2L))), 2L))
sn20_438 <- which(b6$sinistres$id_sinistre == "SN20")
verifier_egal(".lectures_second_deces() : fin_service de la rente du conjoint ; sinistre du conjoint assuré (DE13) ; lien d'un membre, capital fixé (DE8) : cachés, D03g",
              list(ligne_438(rente6(b6, "MN1C", "2025-12-01"), 60)[[2L]], ligne_438(b6, 400, "DE13", "sinistres", i = sn20_438)[[2L]],
                   codes_438(copier_443(b6, "famille", "id_membre", "MN81", id_membre = "MN82"), cle = "DE8", table = "famille", postes = P3_6, cache = 4000)),
              list("D03g", "D03g", c("D03g", "")))
verifier_egal(".evenements_suivi_lus() : mise_a_jour du sinistre SN1 sans dossier, cachée ou visible : D03g ; demande_mise_a_jour de DE1, visible : aucun code",
              list(codes_438(ev6(b6, 1, "mise_a_jour", "2025-12-01", sinistre_seul = TRUE)), codes_438(ev6(b6, 1, "demande_mise_a_jour", "2025-12-01"))),
              list(c("D03g", "D03g"), c("D03g", "")))
verifier_egal(".lectures_ouverture() : unité SN18|GE1, mise_a_jour du sinistre sans dossier, D03g cachée ou visible ; événement caché du dossier DD18 : D14 seul",
              { x <- ev6(b6, 18, "demande_mise_a_jour", "2025-12-01")
                x$evenements$id_dossier[nrow(x$evenements)] <- "DD18"
                lapply(list(ev6(b6, 18, "mise_a_jour", "2025-12-01", sinistre_seul = TRUE), x),
                       codes_438, cle = "SN18|GE1", postes = P45) },
              list(c("D03g;D14", "D03g;D14"), c("D14", "D14")))
# règle du porteur : DE1 (IAD SN1) lit les lignes de SN21 ; DR1, rente de MF1C au sinistre SN21
rente_438 <- rente6(b_443, "MF1C", "2025-12-01")
rente_438$dossiers[rente_438$dossiers$id_dossier == "DR1", c("id_sinistre", "date_ouverture")] <- list("SN21", D("2025-10-15"))
rente_438$rentes$date_saisie <- D("2025-10-16")
rente_438$evenements$id_sinistre[rente_438$evenements$id_dossier %in% "DR1"] <- "SN21"
rente_438$evenements[rente_438$evenements$id_evenement == "ER1", c("date_effet", "date_saisie")] <- list(D("2025-10-01"), D("2025-10-20"))
fixe_438 <- ev_443(b_443, "DF21", "fixation_capital", "2025-11-01", montant = 90000)
verifier_egal(".lectures_porteur(), événements : clôture et demande_mise_a_jour de DF21 ; fin_service de la rente du conjoint ; mise_a_jour de SN21 sans dossier et de DF21, à la date supposée d'un capital fixé",
              lapply(list(ev_443(b_443, "DF21", "cloture_dossier", "2025-12-01", "extinction"), ev_443(b_443, "DF21", "demande_mise_a_jour", "2025-12-01"), rente_438,
                          ev6(fixe_438, 21, "mise_a_jour", "2025-12-01", sinistre_seul = TRUE), ev_443(fixe_438, "DF21", "mise_a_jour", "2025-12-01")), codes_438, iad = TRUE),
              list(c("D03g", "D03g"), c("D03g", ""), c("D03g", "D03g"), c("D03g", ""), c("D03g", "")))
verifier_egal(".lectures_porteur(), cachés : autre sinistre iad de l'assuré ; sinistre deces du conjoint de SN21 ; membre de la famille de SN21, enfant (limite), sans effet s'il est visible",
              list(ligne_438(copier_443(b_443, "sinistres", "id_sinistre", "SN1", id_sinistre = "SN22", date_survenance = D("2025-11-10"), date_declaration = D("2025-11-12"),
                                        date_instruction = D(NA)), 400, table = "sinistres", iad = TRUE)[[2L]],
                   ligne_438(membre_443(b_443, "MF1C", "id_assure_membre", "AN20"), 400, table = "sinistres", iad = TRUE, i = sn20_438)[[2L]],
                   codes_438(copier_443(b_443, "famille", "id_membre", "MF11", id_membre = "MF13"), table = "famille", iad = TRUE, cache = 4000)),
              list("D03g", "D03g", c("D03g", "")))
# lecture propre à .lectures_ouverture() : DE1 suit SN21, sans dossier ; `cachee_sans` de .lectures_porteur() : événement
# caché du dossier DR1 (rente), au sinistre SN21 du capital fixé DF21, qu'aucune lecture par dossier ne rattache à DE1
dr1_438 <- ev_443(rente6(fixe_438, "MN11", "2025-12-01"), "DF21", "demande_mise_a_jour", "2025-12-01")
dr1_438$dossiers[dr1_438$dossiers$id_dossier == "DR1", c("id_sinistre", "date_ouverture")] <- list("SN21", D("2025-10-15"))
dr1_438$rentes[c("date_saisie", "id_membre")] <- list(D("2025-10-16"), "MF11")
dr1_438$evenements$id_sinistre[dr1_438$evenements$id_dossier %in% "DR1"] <- "SN21"
dr1_438$evenements[dr1_438$evenements$id_evenement == "ER1", c("date_effet", "date_saisie")] <- list(D("2025-10-01"), D("2025-10-20"))
dr1_438$evenements$id_dossier[nrow(dr1_438$evenements)] <- "DR1"
verifier_egal("règle du porteur, DE1 : mise_a_jour cachée de SN21, sans dossier du double effet : D03g ; événement caché du dossier de rente DR1, au sinistre SN21 : aucun code",
              list(ligne_438(ev6(sans_dossier_443(b_443), 21, "mise_a_jour", "2025-12-01", sinistre_seul = TRUE), 60, iad = TRUE)[[2L]],
                   ligne_438(dr1_438, 60, iad = TRUE)[[2L]]),
              list("D03g", ""))
