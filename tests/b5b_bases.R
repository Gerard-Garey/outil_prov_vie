# Bases, tables et plans des tests de la branche B5b (rentes d'invalidité en service ; spécification
# de B5b, docs/specifications/b5b-invalidite-v1.md, § 5.7 à § 5.10 bis ; #377). Sourcé par
# tests/references.R et par les tests unitaires (le package est chargé ; `racine` est défini).
# Aucune donnée réelle : base construite à la main, sans loi vraie ni graine. Réemploie b2_tab()
# (tests/b2_bases.R) : colonnes du dictionnaire dans leur ordre, NA hors des valeurs données.

source(file.path(racine, "tests", "b5_bases.R"))
source(file.path(racine, "tests", "b5b_lois.R"))

# Base construite `construite-invalidite-01` (spécification de B5b, § 5.10 et § 5.10 bis ; M1247),
# arrêté 2025-12-31 : extraction au 2026-01-31, début de l'historique au 2000-01-01 ; contrats
# collectifs CT1 et CT3 (effet 2000-01-01, en cours) : GS1 invalidite de CT1 (taux_rente 0,3 / 0,5 /
# 0,5 par catégorie, age_fin_service 62 ; mensuelle, échu), GS2 invalidite de CT3 (mêmes
# paramètres ; trimestrielle, échu : N9 ; un contrat propre, deux versions d'une même garantie
# d'un contrat et d'un collège ne pouvant se chevaucher) ; contrat individuel CT2 de l'assuré AN7
# (effet 2015-01-01, date_fin 2024-12-31, résiliation de l'adhérent saisie le 2024-11-15) : GS4
# invalidite (paramètres de GS1).
# Cas du § 5.10 bis (identifiants suffixés du numéro du cas : sinistres SNk, assurés ANk, dossiers
# DNk, rentes RNk) : un sinistre arret_travail par cas, entree_incapacite à la survenance (un an
# avant l'entrée en invalidité) puis passage_invalidite (cat2) à la date d'entrée ; N4 :
# entree_invalidite (cat1) à la survenance, changement_categorie (cat2) et modification_montant le
# 2023-04-01 ; un dossier invalidite ouvert le lendemain de l'entrée ; une rente (N11 : aucune),
# ouverture_service à la date d'entrée (montant annuel) ; un paiement d'arrérage par rente, du
# premier jour du mois de « payé jusqu'au » à cette date, réglé ce jour-là (N9 : aucun) :
#   N1 : né le 1975-05-10, entrée 2020-06-15 (45 ans), 18 250 €/an, payé jusqu'au 2025-11-30 ;
#   N2 : né le 1981-03-20, entrée 2006-09-01 (25 ans), 14 600 €/an, payé jusqu'au 2025-12-31 ;
#   N4 : né le 1970-01-15, entrée 2019-02-01 (49 ans, cat1), 12 000 €/an puis 21 900 €/an au
#        2023-04-01 (cat2), payé jusqu'au 2025-12-31 ;
#   N6 : naissance manquante (D03a sous H, âge déclaré 45 : naissance imputée 1976-10-01), entrée
#        2021-10-01, 16 425 €/an, payé jusqu'au 2025-12-31 ;
#   N7 : né le 1968-07-05, entrée 2022-03-01 (53 ans), 10 950 €/an, payé jusqu'au 2025-12-31,
#        contrat individuel CT2 terminé le 2024-12-31 ;
#   N8 : né le 1972-11-20, entrée 2023-05-01 (50 ans), 14 600 €/an, modification_montant à 18 250
#        €/an d'effet 2026-07-01 saisie le 2025-12-15, payé jusqu'au 2025-12-31 ;
#   N9 : né le 1966-08-15, entrée 2025-11-10 (59 ans), 21 900 €/an, trimestrielle (GS2), rien payé ;
#   N11 : né le 1980-02-02, passage_invalidite le 2025-10-01, dossier sans rente.
# Les valeurs que le § 5.10 bis ne fixe pas sont des choix de construction (sexes, survenances,
# dates de déclaration, d'instruction, de saisie et d'ouverture, salaires, affiliations).
# Cas des bases d'essai dérivées (b5b_cas_essai()) : N3, N5, N10, N7 sous fin_contrat, N7b.
b5b_base_construite_invalidite_01 <- function() {
  cas <- c("1", "2", "4", "6", "7", "8", "9", "11")
  naissance <- D(c("1975-05-10", "1981-03-20", "1970-01-15", NA, "1968-07-05", "1972-11-20", "1966-08-15", "1980-02-02"))
  entree <- D(c("2020-06-15", "2006-09-01", "2019-02-01", "2021-10-01", "2022-03-01", "2023-05-01", "2025-11-10", "2025-10-01"))
  montant <- c(18250, 14600, 12000, 16425, 10950, 14600, 21900, NA)
  paye <- D(c("2025-11-30", "2025-12-31", "2025-12-31", "2025-12-31", "2025-12-31", "2025-12-31", NA, NA))
  gs <- c("GS1", "GS1", "GS1", "GS1", "GS4", "GS1", "GS2", "GS1")
  b <- b5b_base_invalidite_vide()
  for (k in seq_along(cas)) {
    b <- b5b_ajouter_cas(b, cas[k], naissance[k], entree[k], montant[k], paye[k], gs[k], n4 = cas[k] == "4")
  }
  # N4 : changement_categorie (cat2) et modification_montant (21 900) le 2023-04-01 ; N8 :
  # modification_montant programmée (18 250 au 2026-07-01, saisie le 2025-12-15)
  b$evenements <- rbind(b$evenements,
    b5b_ev("EVN4C", "SN4", NA, NA, "changement_categorie", "2023-04-01", "2023-04-03", categorie = "cat2"),
    b5b_ev("EVN4M", "SN4", "DN4", "RN4", "modification_montant", "2023-04-01", "2023-04-03", montant = 21900),
    b5b_ev("EVN8M", "SN8", "DN8", "RN8", "modification_montant", "2026-07-01", "2025-12-15", montant = 18250))
  b
}

# Événement de construite-invalidite-01 (colonnes du dictionnaire, NA ailleurs).
b5b_ev <- function(id, sinistre, dossier, rente, type, effet, saisie = effet, montant = NA_real_, categorie = NA_character_,
                   motif = NA_character_) {
  b2_tab("evenements", id_evenement = id, id_sinistre = sinistre, id_dossier = dossier, id_rente = rente, type_evenement = type,
         date_effet = D(effet), date_saisie = D(saisie), categorie_invalidite = categorie, montant = montant, motif = motif)
}

# Socle de construite-invalidite-01 : extraction, adhérent, contrats CT1 et CT3 (collectifs) et CT2
# (individuel de AN7, terminé le 2024-12-31), garanties souscrites GS1, GS2, GS4 et leurs
# paramètres ; tables des cas vides.
b5b_base_invalidite_vide <- function() {
  gs <- c("GS1", "GS2", "GS4")
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2000-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = c("CT1", "CT2", "CT3"),
                      nature_contrat = c("collectif_obligatoire", "individuel", "collectif_obligatoire"),
                      id_adherent = c("AD1", NA, "AD1"), id_assure = c(NA, "AN7", NA),
                      date_effet = D(c("2000-01-01", "2015-01-01", "2000-01-01")), date_fin = D(c(NA, "2024-12-31", NA)),
                      motif_fin = c(NA, "resiliation_adherent", NA), date_saisie_fin = D(c(NA, "2024-11-15", NA)),
                      mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L, tacite_reconduction = TRUE, gestionnaire = "interne",
                      date_debut_gestion = D(c("2000-01-01", "2015-01-01", "2000-01-01"))),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = gs, id_contrat = c("CT1", "CT3", "CT2"),
                                  code_garantie = "invalidite", college = "ensemble", date_effet = D(c("2000-01-01", "2000-01-01", "2015-01-01")),
                                  type_assiette = "salaire_reference", regle_complement = "forfaitaire",
                                  periodicite_prestation = c("mensuelle", "trimestrielle", "mensuelle"), terme_prestation = "echu",
                                  periodicite_cotisation = "annuelle"),
    parametres = b2_tab("parametres", id_garantie_souscrite = rep(gs, each = 4L),
                        parametre = rep(c("taux_rente", "taux_rente", "taux_rente", "age_fin_service"), 3L),
                        categorie_invalidite = rep(c("cat1", "cat2", "cat3", NA), 3L), valeur = rep(c(0.3, 0.5, 0.5, 62), 3L)),
    assures = b2_tab("assures"),
    affiliations = b2_tab("affiliations"),
    famille = b2_tab("famille"),
    sinistres = b2_tab("sinistres"),
    dossiers = b2_tab("dossiers"),
    beneficiaires = b2_tab("beneficiaires"),
    rentes = b2_tab("rentes"),
    evenements = b2_tab("evenements"),
    prestations = b2_tab("prestations"),
    cotisations = b2_tab("cotisations"))
}

# Ajoute le cas `k` à la base `b` : assuré ANk (sexe M, naissance `naissance`), affiliation AFk au
# contrat de `gs` (contrat collectif seul, un an avant la survenance), sinistre SNk (survenance un an avant `entree`, sauf
# `n4` : survenance = entrée, entree_invalidite cat1), événements d'entrée, dossier DNk de `gs`
# ouvert le lendemain de l'entrée (`n4` : six jours après, le sinistre étant saisi cinq jours
# après sa survenance), rente RNk (si `montant` est renseigné) ouverte à l'entrée et saisie à
# l'ouverture du dossier, événements saisis le lendemain de l'ouverture, et paiement d'arrérage
# jusqu'au `paye` (si renseigné).
b5b_ajouter_cas <- function(b, k, naissance, entree, montant, paye, gs, n4 = FALSE) {
  ct <- b$garanties_souscrites$id_contrat[b$garanties_souscrites$id_garantie_souscrite == gs]
  surv <- if (n4) entree else as.Date(b2_ns$ajouter_mois(as.numeric(entree), -12L))
  debut_af <- as.Date(b2_ns$ajouter_mois(as.numeric(surv), -12L))
  as_ <- paste0("AN", k)
  sin <- paste0("SN", k)
  dos <- paste0("DN", k)
  ren <- paste0("RN", k)
  ajouter <- function(t, x) b[[t]] <<- rbind(b[[t]], x)
  ajouter("assures", b2_tab("assures", id_assure = as_, sexe = "M", date_naissance = naissance))
  if (b$contrats$nature_contrat[b$contrats$id_contrat == ct] != "individuel") {
    ajouter("affiliations", b2_tab("affiliations", id_affiliation = paste0("AF", k), id_assure = as_, id_contrat = ct,
                                   college = "ensemble", type_affiliation = "cotisant", date_debut = debut_af,
                                   date_saisie = debut_af + 4, salaire_reference = 36500))
  }
  ajouter("sinistres", b2_tab("sinistres", id_sinistre = sin, id_assure = as_, nature_sinistre = "arret_travail",
                              date_survenance = surv, date_declaration = surv + 4, date_instruction = surv + 5,
                              canal_declaration = "assure", cause = "maladie", gestionnaire = "interne", date_saisie = surv + 5))
  d0 <- entree + if (n4) 6 else 1
  ajouter("dossiers", b2_tab("dossiers", id_dossier = dos, id_sinistre = sin, id_garantie_souscrite = gs, date_ouverture = d0))
  e <- format(entree)
  if (n4) {
    ajouter("evenements", b5b_ev(paste0("EV", k, "A"), sin, NA, NA, "entree_invalidite", e, format(d0 + 1), categorie = "cat1"))
  } else {
    ajouter("evenements", rbind(b5b_ev(paste0("EV", k, "A"), sin, NA, NA, "entree_incapacite", format(surv), format(surv + 5)),
                                b5b_ev(paste0("EV", k, "B"), sin, NA, NA, "passage_invalidite", e, format(d0 + 1),
                                       categorie = "cat2")))
  }
  if (!is.na(montant)) {
    ajouter("rentes", b2_tab("rentes", id_rente = ren, id_dossier = dos, date_saisie = d0))
    ajouter("evenements", b5b_ev(paste0("EV", k, "O"), sin, dos, ren, "ouverture_service", e, format(d0 + 1), montant = montant))
  }
  if (!is.na(paye)) {
    debut <- as.Date(format(paye, "%Y-%m-01"))
    ajouter("prestations", b2_tab("prestations", id_prestation = paste0("PN", k), id_dossier = dos, id_rente = ren,
                                  type_prestation = "arrerage", nature_mouvement = "paiement", date_reglement = paye,
                                  debut_periode = debut, fin_periode = paye,
                                  montant = round(montant * as.numeric(paye - debut + 1) / 365, 2), date_saisie = paye))
  }
  b
}

# Bases d'essai dérivées de construite-invalidite-01 (spécification de B5b, § 5.10 bis ; cas qui
# arrêtent le poste, ou variantes) : `cas` parmi
#   N3 : né le 1988-04-10, entrée 2006-07-01 (18 ans), 14 600 €/an, payé jusqu'au 2025-12-31 ;
#   N5 : né le 1964-03-10, entrée 2025-06-01 (61 ans), 21 900 €/an, payé jusqu'au 2025-12-31 ;
#   N10 : né le 1970-04-01, entrée 2020-09-01 (50 ans), 18 250 €/an, payé jusqu'au 2025-12-31,
#         garantie souscrite GS3 propre (age_fin_service 65) du contrat collectif CT4 (copie de CT1) ;
#   N7b : contrat CT2 terminé le 2027-06-30 (résiliation notifiée, saisie le 2025-06-30) ;
#   N4e : variante discriminante de N4 (passage_invalidite le 2023-04-01, cat2, au lieu de
#         entree_invalidite le 2019-02-01 et changement_categorie : entrée lue au 2023-04-01).
b5b_cas_essai <- function(cas, b = b5b_base_construite_invalidite_01()) {
  switch(cas,
    N3 = b5b_ajouter_cas(b, "3", D("1988-04-10"), D("2006-07-01"), 14600, D("2025-12-31"), "GS1"),
    N5 = b5b_ajouter_cas(b, "5", D("1964-03-10"), D("2025-06-01"), 21900, D("2025-12-31"), "GS1"),
    N10 = {
      b$contrats <- rbind(b$contrats, transform(b$contrats[b$contrats$id_contrat == "CT1", ], id_contrat = "CT4"))
      b$garanties_souscrites <- rbind(b$garanties_souscrites,
                                      transform(b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GS1", ],
                                                id_garantie_souscrite = "GS3", id_contrat = "CT4"))
      p <- b$parametres[b$parametres$id_garantie_souscrite == "GS1", ]
      p$id_garantie_souscrite <- "GS3"
      p$valeur[p$parametre == "age_fin_service"] <- 65
      b$parametres <- rbind(b$parametres, p)
      b5b_ajouter_cas(b, "10", D("1970-04-01"), D("2020-09-01"), 18250, D("2025-12-31"), "GS3")
    },
    N7b = {
      b$contrats$date_fin[b$contrats$id_contrat == "CT2"] <- D("2027-06-30")
      b$contrats$date_saisie_fin[b$contrats$id_contrat == "CT2"] <- D("2025-06-30")
      b
    },
    N4e = {
      ev <- b$evenements
      ev <- ev[!(ev$id_evenement %in% c("EV4A", "EVN4C")), ]
      ev <- rbind(ev, b5b_ev("EV4A", "SN4", NA, NA, "entree_incapacite", "2019-02-01", "2019-02-07"),
                  b5b_ev("EV4B", "SN4", NA, NA, "passage_invalidite", "2023-04-01", "2023-04-03", categorie = "cat2"))
      b$evenements <- ev
      b
    },
    stop("b5b_cas_essai() : cas inconnu"))
}

# Tables des couples I4 et I5, indexées par usage : loi de maintien en invalidité
# (maintien_invalidite_vraie_v1_08 pour v1-modeste-08, maintien_invalidite_fictif_b5b pour
# construite-invalidite-01 ; format anc_600_2, statut fictive) et série TME (tme_fictive_v1_03,
# tme_fictive_b4).
b5b_tables_invalidite <- function(donnees) {
  if (donnees == "v1-modeste-08") {
    return(list(maintien_invalidite = b2_ns$construire_table(b5b_maintien_invalidite_vraie_v1_08(), "anc_600_2",
                                                              "maintien_invalidite_vraie_v1_08", "fictive",
                                                              PROVENANCE_MAINTIEN_INVALIDITE_VRAIE_V1_08),
                serie_tme = b2_tables_v1_03()$serie_tme))
  }
  stopifnot(donnees == "construite-invalidite-01")
  list(maintien_invalidite = b2_ns$construire_table(b5b_maintien_invalidite_fictif(), "anc_600_2", "maintien_invalidite_fictif_b5b",
                                                    "fictive", PROVENANCE_LOIS_B5B),
       serie_tme = b4_tables_rentes()$serie_tme)
}

# Plan `invalidite` (I4 : v1-modeste-08, déclarations du jeu) ou `invalidite_construite` (I5 :
# construite-invalidite-01) du § 5.7 : périmètre invalidite seul, comptes sociaux ; poste
# rentes_en_service (vap_rente : origine_survie arrete, rente_suspendue reprise_certaine ;
# age_entree_d03a 45 pour I5, absent pour I4) et arrerages_echus ; taux 0,015 (I4) ou 0,025 (I5,
# au-dessus du plafond de 143-12) ; frais de gestion 0,01 et PSAP 0,01 ; revalorisation
# palier_1er_janvier 0 (I4) ou 0,01 (I5) ; fin_fenetre_143_12 decalage_publication (I4) ou
# mois_clos_arrete (I5) ; conventions$contrat_individuel_termine absente (I4) ou `maintien` (I5) ;
# conventions des références (limite_age comprise, comme I1 et I2). `cit` : valeur de
# contrat_individuel_termine du plan I5 (variante fin_contrat des bases d'essai). Poste
# rentes_a_constituer (spécification de B5f, § 4.13 et § 5.5 ; #392, rang 3b) :
# vap_rente_reconstituee (origine_survie arrete, debut_service entree_etat), taux du poste
# rentes_en_service, frais de gestion 0,01 et PSAP 0,01.
b5b_plan_invalidite <- function(nom, arrete, tables, donnees, echeanciers = "aucun", cit = "maintien") {
  stopifnot(nom %in% c("invalidite", "invalidite_construite"))
  construite <- nom == "invalidite_construite"
  entree <- function(t) list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = "fictive", hors_axes = "refus")
  rv <- if (construite) 0.01 else 0
  conventions <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme",
                      fractionnement = "echeances_exactes", decompte_jours = "exact_exact",
                      limite_age = list(regle = "atteinte", age = "revolu"))
  if (construite) conventions$contrat_individuel_termine <- cit
  parametres <- list(origine_survie = "arrete", rente_suspendue = "reprise_certaine")
  if (construite) parametres$age_entree_d03a <- 45L
  list(version_plan = 1L, arrete = arrete,
       perimetre = list(garanties = "invalidite", referentiels = "comptes_sociaux", segmentations = list()),
       tables = list(maintien_invalidite = entree(tables$maintien_invalidite),
                     serie_tme = c(entree(tables$serie_tme),
                                   list(decalage_publication_mois = 1L,
                                        fin_fenetre_143_12 = if (construite) "mois_clos_arrete" else "decalage_publication"))),
       taux = list(invalidite = list(rentes_en_service = list(comptes_sociaux = if (construite) 0.025 else 0.015),
                                     rentes_a_constituer = list(comptes_sociaux = if (construite) 0.025 else 0.015))),
       frais = list(invalidite = list(rentes_en_service = list(comptes_sociaux = list(taux_chargement_gestion = 0.01)),
                                      arrerages_echus = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
                                      rentes_a_constituer = list(comptes_sociaux = list(taux_chargement_gestion = 0.01,
                                                                                         taux_chargement_psap = 0.01)))),
       revalorisation = list(rentes = list(invalidite = list(regle = "palier_1er_janvier", contrat_en_cours = list(taux_futur = rv),
                                                             contrat_resilie = list(taux_futur = rv)))),
       conventions = conventions,
       postes = list(invalidite = list(rentes_en_service = list(methode = "vap_rente", parametres = parametres),
                                       arrerages_echus = list(methode = "termes_echus_non_payes", parametres = list()),
                                       rentes_a_constituer = list(methode = "vap_rente_reconstituee",
                                                                  parametres = list(origine_survie = "arrete",
                                                                                    debut_service = "entree_etat")))),
       donnees = donnees, restitution = list(echeanciers = echeanciers, triangles = "aucun"), liens = list(), graine = 1L)
}

# Déclarations du couple I5 (construite-invalidite-01) : D03a sous H (`regle`, N6) pour les deux
# référentiels, seuils D02c des plans de référence et d07b_mois = 6.
b5b_declarations_construite <- function() {
  h <- function(m, r, v) list(motif = m, referentiel = r, poste = "tous", valeur = v)
  list(exclusions = list(),
       hypotheses = list(h("D03a", "comptes_sociaux", "regle"), h("D03a", "solvabilite_2", "regle")),
       seuils = list(d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
                     d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110),
                     d07b_mois = 6L))
}
