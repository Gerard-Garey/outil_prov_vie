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
              list(c("id_sinistre", "id_dossier", "id_membre", "cause_conjoint", "date_second_deces", "source_second_deces", "simultane",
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
  cle <- c(evenements = "id_evenement", famille = "id_membre", sinistres = "id_sinistre", dossiers = "id_dossier")[[table]]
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
