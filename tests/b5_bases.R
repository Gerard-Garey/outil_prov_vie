# Bases des tests de la branche B5 (arrêt de travail ; spécification de B5,
# docs/specifications/b5-arret-de-travail-v1.md, § 7.2 ; #170). Sourcé par
# tests/unitaires/base_construite_arret.R (le package est chargé ; `racine` est défini). Aucune
# donnée réelle : base construite à la main, sans loi vraie ni graine. Réemploie b2_tab()
# (tests/b2_bases.R) : colonnes du dictionnaire dans leur ordre, NA hors des valeurs données.

source(file.path(racine, "tests", "b2_bases.R"))

# Base construite `construite-arret-01` (spécification de B5, § 7.2), arrêté 2025-12-31 :
# extraction au 2026-01-31, début de l'historique au 2016-01-01 ; contrat collectif CT1 (effet
# 2015-01-01, en cours) : GS1 incapacite (franchise 30 jours, taux_indemnite 0,7, duree_max_jours
# 1 095, delai_rechute_jours 60, age_fin_service 62 ; continue, forfaitaire, mensuelle, échu), GS2
# invalidite (taux_rente 0,3 / 0,5 / 0,5 par catégorie, age_fin_service 62 ; mensuelle, échu) et
# GS3 deces (taux_capital 2, age_fin_garantie 67). Au rang 3 (#170), elle porte les cas de
# l'automate des états (identifiants suffixés du numéro du cas du § 7.2 ; sinistres SIk, assurés
# ASk, dossiers DIk incapacite, DVk invalidite, DDk deces) :
#   K1 : né le 1985-06-15, survenance 2025-07-01, ouverture du service le 2025-07-31 à 50,00 €/j ;
#   K2 : comme K1, modification_montant programmée au 2026-03-01 (52,00) ;
#   K6 : entrée 2025-03-01, service 40,00 €/j le 2025-03-31, sortie reprise_travail et fin du
#        service le 2025-06-30, rechute le 2025-07-20 (20 jours), nouvelle ouverture à 42,00 €/j ;
#   K7 : entrée 2025-09-01, service 45,00 €/j le 2025-10-01, sortie fin_droits le 2025-12-15 ;
#   K9 : entrée 2025-06-01, service 60,00 €/j le 2025-07-01, passage_invalidite (cat2) et fin du
#        service le 2025-12-20 ; dossiers DI9 et DV9 ;
#   K12 : survenance 2025-10-01, entree_incapacite datée du 2025-10-05 (R12, D02a) ;
#   K13 : entree_invalidite (cat1) le 2025-04-01, changement_categorie (cat2) le 2025-09-01 ;
#   K14 : passage_invalidite (cat1) le 2025-08-01 sans entrée (D12) ;
#   K15 : entrée 2025-02-01, sortie reprise_travail le 2025-05-01, rechute le 2025-07-20 (80
#         jours, hors du délai de 60) ;
#   K16 : sinistre arret_travail sans dossier ;
#   K18 : arrêt SI18 (entrée 2025-01-10, sortie deces le 2025-06-01) et sinistre deces SI18D du
#         même assuré (dossier DD18, capital fixé à 60 000) ;
#   K19 (hors du tableau du § 7.2) : entrée 2025-01-15, sortie retraite le 2025-11-30.
# Les valeurs que le § 7.2 ne fixe pas sont des choix de construction (dates de naissance hors K1,
# salaires, dates de déclaration, d'instruction, de saisie et d'ouverture). Sans prestation au
# rang 3. Sans couple de référence, elle est complétée en place au rang 4b (#345 ; lignes ajoutées
# après celles du rang 3, dont l'ordre et la numérotation ne changent pas) :
#   K3 : né le 1990-03-10, survenance 2025-12-10 (35 ans), déclaré le 2025-12-15, sans service
#        (S2 en franchise, 70,00 €/j reconstitués) ;
#   K4 : survenance 2025-11-01, sans service (S2, instruction pendante : fin de franchise au
#        2025-12-01, avant l'arrêté) ;
#   K5 : contrat CT2 (effet 2015-01-01, en cours) : GS4 incapacite sous deduction_securite_sociale et
#        franchise discontinue (mêmes paramètres que GS1) ; survenance 2025-12-01, sans service (S2) ;
#   K8 : service 45,00 €/j le 2025-08-31, suspension le 2025-11-15 (S1s) ;
#   K10 : né le 1964-06-10 (62 ans atteints le 2026-06-10), service 55,00 €/j le 2025-10-01 ;
#   K11 : né le 1958-03-01 (67 ans à la survenance du 2025-10-01), service 40,00 €/j le 2025-10-31 ;
#   K17 : D08 : SI17 (entrée 2025-01-05, service 50,00 €/j le 2025-02-04, sortie reprise_travail et
#         fin du service le 2025-04-30) et SI17B du même assuré, survenance 2025-05-20 (20 jours
#         après la reprise), service 50,00 €/j le 2025-06-19 ;
#   prestations : un paiement d'indemnités journalières par dossier en service, de période
#   couverte jusqu'au 2025-11-30 (DI1, DI2, DI6, DI7, DI9, DI10, DI11, DI17B), jusqu'au 2025-11-14
#   (DI8, veille de la suspension) ou jusqu'au 2025-04-29 (DI17, veille de la reprise).
b5_base_construite_arret_01 <- function() {
  cas <- c("1", "2", "6", "7", "9", "12", "13", "14", "15", "16", "18", "19")
  as_ <- paste0("AS", cas)
  surv <- D(c("2025-07-01", "2025-07-01", "2025-03-01", "2025-09-01", "2025-06-01", "2025-10-01", "2025-04-01", "2025-08-01",
              "2025-02-01", "2025-11-02", "2025-01-10", "2025-01-15"))
  sin <- paste0("SI", cas)
  decl <- surv + 4
  # dossiers : (dossier, sinistre, garantie souscrite) ; ouverture le lendemain de la déclaration
  dos <- data.frame(id_dossier = c("DI1", "DI2", "DI6", "DI7", "DI9", "DV9", "DI12", "DV13", "DV14", "DI15", "DI18", "DD18",
                                   "DI19"),
                    id_sinistre = c("SI1", "SI2", "SI6", "SI7", "SI9", "SI9", "SI12", "SI13", "SI14", "SI15", "SI18", "SI18D",
                                    "SI19"),
                    id_garantie_souscrite = c("GS1", "GS1", "GS1", "GS1", "GS1", "GS2", "GS1", "GS2", "GS2", "GS1", "GS1", "GS3",
                                              "GS1"),
                    stringsAsFactors = FALSE)
  decl_d <- c(decl, D("2025-06-10"))[match(dos$id_sinistre, c(sin, "SI18D"))]
  dos$date_ouverture <- decl_d + 2
  dos$date_ouverture[dos$id_dossier == "DV9"] <- D("2025-12-22")
  # événements, numérotés EV1 à EV31 : (sinistre, dossier, type, effet, saisie, montant, motif,
  # catégorie, justificatif)
  ev <- function(id, sinistre, dossier, type, effet, saisie = effet, montant = NA_real_, motif = NA_character_,
                 categorie = NA_character_, justificatif = NA_character_) {
    data.frame(id_evenement = paste0("EV", id), id_sinistre = sinistre, id_dossier = dossier, type_evenement = type,
               date_effet = D(effet), date_saisie = D(saisie), categorie_invalidite = categorie, montant = montant,
               motif = motif, justificatif = justificatif, stringsAsFactors = FALSE)
  }
  eve <- rbind(
    ev(1, "SI1", NA, "entree_incapacite", "2025-07-01", "2025-07-06"),
    ev(2, "SI1", "DI1", "ouverture_service", "2025-07-31", "2025-08-01", 50),
    ev(3, "SI2", NA, "entree_incapacite", "2025-07-01", "2025-07-06"),
    ev(4, "SI2", "DI2", "ouverture_service", "2025-07-31", "2025-08-01", 50),
    ev(5, "SI2", "DI2", "modification_montant", "2026-03-01", "2025-12-01", 52),
    ev(6, "SI6", NA, "entree_incapacite", "2025-03-01", "2025-03-06"),
    ev(7, "SI6", "DI6", "ouverture_service", "2025-03-31", "2025-04-01", 40),
    ev(8, "SI6", NA, "sortie", "2025-06-30", "2025-07-02", motif = "reprise_travail", justificatif = "certificat_medical"),
    ev(9, "SI6", "DI6", "fin_service", "2025-06-30", "2025-07-02", motif = "reprise_travail"),
    ev(10, "SI6", NA, "rechute", "2025-07-20", "2025-07-22"),
    ev(11, "SI6", "DI6", "ouverture_service", "2025-07-20", "2025-07-22", 42),
    ev(12, "SI7", NA, "entree_incapacite", "2025-09-01", "2025-09-06"),
    ev(13, "SI7", "DI7", "ouverture_service", "2025-10-01", "2025-10-02", 45),
    ev(14, "SI7", NA, "sortie", "2025-12-15", "2025-12-16", motif = "fin_droits"),
    ev(15, "SI9", NA, "entree_incapacite", "2025-06-01", "2025-06-06"),
    ev(16, "SI9", "DI9", "ouverture_service", "2025-07-01", "2025-07-02", 60),
    ev(17, "SI9", NA, "passage_invalidite", "2025-12-20", "2025-12-22", categorie = "cat2"),
    ev(18, "SI9", "DI9", "fin_service", "2025-12-20", "2025-12-22", motif = "passage_invalidite"),
    ev(19, "SI12", NA, "entree_incapacite", "2025-10-05", "2025-10-06"),
    ev(20, "SI13", NA, "entree_invalidite", "2025-04-01", "2025-04-06", categorie = "cat1"),
    ev(21, "SI13", NA, "changement_categorie", "2025-09-01", "2025-09-02", categorie = "cat2"),
    ev(22, "SI14", NA, "passage_invalidite", "2025-08-01", "2025-08-06", categorie = "cat1"),
    ev(23, "SI15", NA, "entree_incapacite", "2025-02-01", "2025-02-06"),
    ev(24, "SI15", NA, "sortie", "2025-05-01", "2025-05-02", motif = "reprise_travail", justificatif = "certificat_medical"),
    ev(25, "SI15", NA, "rechute", "2025-07-20", "2025-07-21"),
    ev(26, "SI18", NA, "entree_incapacite", "2025-01-10", "2025-01-15"),
    ev(27, "SI18", NA, "sortie", "2025-06-01", "2025-06-10", motif = "deces", justificatif = "acte_deces"),
    ev(28, "SI18D", "DD18", "fixation_capital", "2025-06-20", "2025-06-21", 60000),
    ev(29, "SI19", NA, "entree_incapacite", "2025-01-15", "2025-01-20"),
    ev(30, "SI19", NA, "sortie", "2025-11-30", "2025-12-01", motif = "retraite"),
    ev(31, "SI16", NA, "entree_incapacite", "2025-11-02", "2025-11-07"))
  eve <- b2_tab("evenements", id_evenement = eve$id_evenement, id_sinistre = eve$id_sinistre, id_dossier = eve$id_dossier,
                type_evenement = eve$type_evenement, date_effet = eve$date_effet, date_saisie = eve$date_saisie,
                categorie_invalidite = eve$categorie_invalidite, montant = eve$montant, motif = eve$motif,
                justificatif = eve$justificatif)
  naissance <- D(c("1985-06-15", "1985-06-15", "1980-02-10", "1975-05-20", "1970-09-01", "1990-03-10", "1968-11-30",
                   "1982-01-25", "1988-07-14", "1979-04-04", "1972-12-12", "1963-02-01"))
  b <- list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2016-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = "CT1", nature_contrat = "collectif_obligatoire", id_adherent = "AD1",
                      date_effet = D("2015-01-01"), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                      tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D("2015-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = c("GS1", "GS2", "GS3"), id_contrat = "CT1",
                                  code_garantie = c("incapacite", "invalidite", "deces"), college = "ensemble",
                                  date_effet = D("2015-01-01"), type_assiette = "salaire_reference",
                                  type_franchise = c("continue", NA, NA), regle_complement = c("forfaitaire", "forfaitaire", NA),
                                  option_iad = c(NA, NA, FALSE), periodicite_prestation = c("mensuelle", "mensuelle", NA),
                                  terme_prestation = c("echu", "echu", NA), periodicite_cotisation = "annuelle",
                                  clause_type_beneficiaire = c(NA, NA, "conjoint_enfants_heritiers"),
                                  maintien_deces = c(NA, NA, FALSE)),
    parametres = b2_tab("parametres",
                        id_garantie_souscrite = c(rep("GS1", 5L), rep("GS2", 4L), rep("GS3", 4L)),
                        parametre = c("franchise_jours", "taux_indemnite", "duree_max_jours", "delai_rechute_jours", "age_fin_service",
                                      "taux_rente", "taux_rente", "taux_rente", "age_fin_service",
                                      "taux_capital", "age_fin_garantie", "majoration_conjoint", "majoration_enfant"),
                        categorie_invalidite = c(rep(NA, 5L), "cat1", "cat2", "cat3", rep(NA, 5L)),
                        valeur = c(30, 0.7, 1095, 60, 62, 0.3, 0.5, 0.5, 62, 2, 67, 0.5, 0.25)),
    assures = b2_tab("assures", id_assure = as_, sexe = "M", date_naissance = naissance),
    affiliations = b2_tab("affiliations", id_affiliation = paste0("AF", cas), id_assure = as_, id_contrat = "CT1",
                          college = "ensemble", type_affiliation = "cotisant", date_debut = D("2015-01-01"),
                          date_fin = as.Date(ifelse(cas == "18", "2025-06-01", NA)),
                          motif_fin = ifelse(cas == "18", "deces", NA), date_saisie = D("2015-01-05"),
                          date_saisie_fin = as.Date(ifelse(cas == "18", "2025-06-10", NA)), salaire_reference = 36500),
    famille = b2_tab("famille"),
    sinistres = b2_tab("sinistres", id_sinistre = c(sin, "SI18D"), id_assure = c(as_, "AS18"),
                       nature_sinistre = c(rep("arret_travail", length(sin)), "deces"), date_survenance = c(surv, D("2025-06-01")),
                       date_declaration = c(decl, D("2025-06-10")), date_instruction = c(decl, D("2025-06-10")) + 1,
                       canal_declaration = c(rep("assure", length(sin)), "adherent"), cause = c(rep("maladie", length(sin)), NA),
                       gestionnaire = "interne", date_saisie = c(decl, D("2025-06-10")) + 1),
    dossiers = b2_tab("dossiers", id_dossier = dos$id_dossier, id_sinistre = dos$id_sinistre,
                      id_garantie_souscrite = dos$id_garantie_souscrite, date_ouverture = dos$date_ouverture),
    beneficiaires = b2_tab("beneficiaires"),
    rentes = b2_tab("rentes"),
    evenements = eve,
    prestations = b2_tab("prestations"),
    cotisations = b2_tab("cotisations"))
  .b5_cas_rang_4b(b)
}

# Cas du rang 4b de construite-arret-01 (K3, K4, K5, K8, K10, K11, K17 et prestations ; voir
# l'en-tête de b5_base_construite_arret_01()), ajoutés après les lignes du rang 3.
.b5_cas_rang_4b <- function(b) {
  cas <- c("3", "4", "5", "8", "10", "11", "17", "17B")
  as_ <- c(paste0("AS", cas[1:7]), "AS17")
  sin <- paste0("SI", cas)
  surv <- D(c("2025-12-10", "2025-11-01", "2025-12-01", "2025-08-01", "2025-09-01", "2025-10-01", "2025-01-05", "2025-05-20"))
  decl <- surv + c(5, 4, 4, 4, 4, 4, 4, 4)
  gs <- c("GS1", "GS1", "GS4", "GS1", "GS1", "GS1", "GS1", "GS1")
  dos <- paste0("DI", cas)
  ajouter <- function(t, x) { b[[t]] <<- rbind(b[[t]], x) }
  ajouter("contrats", b2_tab("contrats", id_contrat = "CT2", nature_contrat = "collectif_obligatoire", id_adherent = "AD1",
                             date_effet = D("2015-01-01"), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                             tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D("2015-01-01")))
  ajouter("garanties_souscrites", b2_tab("garanties_souscrites", id_garantie_souscrite = "GS4", id_contrat = "CT2",
                                         code_garantie = "incapacite", college = "ensemble", date_effet = D("2015-01-01"),
                                         type_assiette = "salaire_reference", type_franchise = "discontinue",
                                         regle_complement = "deduction_securite_sociale", periodicite_prestation = "mensuelle",
                                         terme_prestation = "echu", periodicite_cotisation = "annuelle"))
  ajouter("parametres", b2_tab("parametres", id_garantie_souscrite = "GS4",
                               parametre = c("franchise_jours", "taux_indemnite", "duree_max_jours", "delai_rechute_jours",
                                             "age_fin_service"),
                               valeur = c(30, 0.7, 1095, 60, 62)))
  naissance <- D(c("1990-03-10", "1980-01-20", "1978-08-08", "1983-05-05", "1964-06-10", "1958-03-01", "1975-02-02"))
  ajouter("assures", b2_tab("assures", id_assure = as_[1:7], sexe = "M", date_naissance = naissance))
  ajouter("affiliations", b2_tab("affiliations", id_affiliation = paste0("AF", cas[1:7]), id_assure = as_[1:7],
                                 id_contrat = c("CT1", "CT1", "CT2", "CT1", "CT1", "CT1", "CT1"), college = "ensemble",
                                 type_affiliation = "cotisant", date_debut = D("2015-01-01"), date_saisie = D("2015-01-05"),
                                 salaire_reference = 36500))
  ajouter("sinistres", b2_tab("sinistres", id_sinistre = sin, id_assure = as_, nature_sinistre = "arret_travail",
                              date_survenance = surv, date_declaration = decl, date_instruction = decl + 1,
                              canal_declaration = "assure", cause = "maladie", gestionnaire = "interne", date_saisie = decl + 1))
  ajouter("dossiers", b2_tab("dossiers", id_dossier = dos, id_sinistre = sin, id_garantie_souscrite = gs, date_ouverture = decl + 2))
  ev <- function(id, sinistre, dossier, type, effet, saisie = effet, montant = NA_real_, motif = NA_character_,
                 justificatif = NA_character_) {
    b2_tab("evenements", id_evenement = paste0("EV", id), id_sinistre = sinistre, id_dossier = dossier, type_evenement = type,
           date_effet = D(effet), date_saisie = D(saisie), montant = montant, motif = motif, justificatif = justificatif)
  }
  ajouter("evenements", rbind(
    ev(40, "SI3", NA, "entree_incapacite", "2025-12-10", "2025-12-16"),
    ev(41, "SI4", NA, "entree_incapacite", "2025-11-01", "2025-11-06"),
    ev(42, "SI5", NA, "entree_incapacite", "2025-12-01", "2025-12-06"),
    ev(43, "SI8", NA, "entree_incapacite", "2025-08-01", "2025-08-06"),
    ev(44, "SI8", "DI8", "ouverture_service", "2025-08-31", "2025-09-01", 45),
    ev(45, "SI8", "DI8", "suspension", "2025-11-15", "2025-11-16", motif = "justificatif_manquant"),
    ev(46, "SI10", NA, "entree_incapacite", "2025-09-01", "2025-09-06"),
    ev(47, "SI10", "DI10", "ouverture_service", "2025-10-01", "2025-10-02", 55),
    ev(48, "SI11", NA, "entree_incapacite", "2025-10-01", "2025-10-06"),
    ev(49, "SI11", "DI11", "ouverture_service", "2025-10-31", "2025-11-01", 40),
    ev(50, "SI17", NA, "entree_incapacite", "2025-01-05", "2025-01-10"),
    ev(51, "SI17", "DI17", "ouverture_service", "2025-02-04", "2025-02-05", 50),
    ev(52, "SI17", NA, "sortie", "2025-04-30", "2025-05-02", motif = "reprise_travail", justificatif = "certificat_medical"),
    ev(53, "SI17", "DI17", "fin_service", "2025-04-30", "2025-05-02", motif = "reprise_travail"),
    ev(54, "SI17B", NA, "entree_incapacite", "2025-05-20", "2025-05-25"),
    ev(55, "SI17B", "DI17B", "ouverture_service", "2025-06-19", "2025-06-20", 50)))
  # prestations : un paiement par dossier en service (période du premier jour du dernier mois payé
  # à la fin de la période payée), réglé cinq jours après la fin de période
  pr <- data.frame(d = c("DI1", "DI2", "DI6", "DI7", "DI9", "DI8", "DI10", "DI11", "DI17", "DI17B"),
                   debut = D(c(rep("2025-11-01", 5L), "2025-11-01", "2025-11-01", "2025-11-01", "2025-04-01", "2025-11-01")),
                   fin = D(c(rep("2025-11-30", 5L), "2025-11-14", "2025-11-30", "2025-11-30", "2025-04-29", "2025-11-30")),
                   taux = c(50, 50, 42, 45, 60, 45, 55, 40, 50, 50), stringsAsFactors = FALSE)
  b$prestations <- b2_tab("prestations", id_prestation = paste0("PR", seq_len(nrow(pr))), id_dossier = pr$d,
                          type_prestation = "indemnite_journaliere", nature_mouvement = "paiement", date_reglement = pr$fin + 5,
                          debut_periode = pr$debut, fin_periode = pr$fin,
                          montant = pr$taux * as.numeric(pr$fin - pr$debut + 1), date_saisie = pr$fin + 5)
  b
}

# --- Plans et tables des couples de l'incapacité (spécification de B5, § 5.6 et § 7.3 ; #345) ---

source(file.path(racine, "tests", "b5_lois.R"))
source(file.path(racine, "tests", "b5b_lois.R"))
source(file.path(racine, "tests", "b4_bases.R"))

# Tables des couples I1 à I3 et I6, indexées par usage : loi de maintien (maintien_vraie_v1_08 pour
# v1-modeste-08, maintien_fictif_b5 pour construite-arret-01 et construite-attente-01 ; format
# anc_600_3, statut fictive), loi de passage (passage_vraie_v1_08, passage_fictif_b5,
# passage_fictif_b5e ; format anc_600_4) et loi de maintien de la garantie liée
# (maintien_invalidite_vraie_v1_08, maintien_invalidite_fictif_b5b ; format anc_600_2), lues par le
# poste invalidite_en_attente (spécification de B5e, § 5.12, § 5.15 ; #391), et série TME
# (tme_fictive_v1_03, tme_fictive_b4).
b5_tables_incapacite <- function(donnees) {
  ns <- b2_ns
  if (donnees == "v1-modeste-08") {
    return(list(maintien_incapacite = ns$construire_table(b5_maintien_vraie_v1_08(), "anc_600_3", "maintien_vraie_v1_08",
                                                          "fictive", PROVENANCE_MAINTIEN_VRAIE_V1_08),
                passage_invalidite = ns$construire_table(b5_passage_vraie_v1_08(), "anc_600_4", "passage_vraie_v1_08", "fictive",
                                                         PROVENANCE_PASSAGE_VRAIE_V1_08),
                maintien_invalidite = ns$construire_table(b5b_maintien_invalidite_vraie_v1_08(), "anc_600_2",
                                                          "maintien_invalidite_vraie_v1_08", "fictive",
                                                          PROVENANCE_MAINTIEN_INVALIDITE_VRAIE_V1_08),
                serie_tme = b2_tables_v1_03()$serie_tme))
  }
  stopifnot(donnees %in% c("construite-arret-01", "construite-attente-01"))
  passage <- if (donnees == "construite-arret-01") {
    ns$construire_table(b5_passage_fictif(), "anc_600_4", "passage_fictif_b5", "fictive", PROVENANCE_LOIS_B5)
  } else {
    ns$construire_table(b5_passage_fictif_b5e(), "anc_600_4", "passage_fictif_b5e", "fictive", PROVENANCE_LOIS_B5)
  }
  list(maintien_incapacite = ns$construire_table(b5_maintien_fictif(), "anc_600_3", "maintien_fictif_b5", "fictive",
                                                 PROVENANCE_LOIS_B5),
       passage_invalidite = passage,
       maintien_invalidite = ns$construire_table(b5b_maintien_invalidite_fictif(), "anc_600_2", "maintien_invalidite_fictif_b5b",
                                                 "fictive", PROVENANCE_LOIS_B5B),
       serie_tme = b4_tables_rentes()$serie_tme)
}

# Plan `incapacite` (I1, I2 : v1-modeste-08, déclarations du jeu), `incapacite_construite` (I3 :
# construite-arret-01) ou `incapacite_attente_construite` (I6 : construite-attente-01) du § 5.6 de
# la spécification de B5 : périmètre incapacite seul, comptes sociaux ; taux 0,015 (I1, I2, I6) ou
# 0,025 (I3, au-dessus du plafond de 143-12) ; frais 0,01 et 0,01 ; revalorisation 0 (I1, I2) ou
# 0,01 (I3, I6) ; part_securite_sociale 0 (I1, I2) ou 0,5 (I3, I6) ; fin_fenetre_143_12
# decalage_publication (I1, I2) ou mois_clos_arrete (I3, I6, QB5a-4 (a)) ; conventions des
# références (limite_age comprise : requise par le bilan de v1-modeste-08, D07c, comme pour R1 et
# R2). Poste invalidite_en_attente (spécification de B5e, § 5.12, valeurs visées par QB5e-12 (a),
# M1297 ; #391) : passage_pondere, origine_survie arrete, date_passage_mois milieu_mois,
# part_passage_terme 0,7 (I1, I2 : loi vraie) ou 0,5 (I3, I6), repartition_categories
# (0,3 ; 0,65 ; 0,05) (I1 à I3) ou (0,4 ; 0,6 ; 0) (I6), entree_hors_domaine survie_certaine ; taux
# 0,015 (I1, I2, I6) ou 0,025 (I3) ; frais de gestion 0,01 ; lois passage_invalidite (`refus`,
# convention cohorte_originelle_maintien) et maintien_invalidite (`refus`) ; revalorisation des
# rentes de la garantie liée palier_1er_janvier 0 (I1, I2) ou 0,01 (I3, I6). Poste des indemnités
# de I6 : celui de I3, taux 0,015 (choix de construction : le § 5.12 ne le fixe pas).
b5_plan_incapacite <- function(nom, arrete, tables, donnees, echeanciers = "aucun") {
  stopifnot(nom %in% c("incapacite", "incapacite_construite", "incapacite_attente_construite"))
  construite <- nom != "incapacite"
  attente <- nom == "incapacite_attente_construite"
  entree <- function(t) list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = "fictive", hors_axes = "refus")
  rv <- if (construite) 0.01 else 0
  taux <- if (nom == "incapacite_construite") 0.025 else 0.015
  revalorisation <- function(r) list(regle = "palier_1er_janvier", contrat_en_cours = list(taux_futur = r),
                                     contrat_resilie = list(taux_futur = r))
  repartition <- if (attente) list(cat1 = 0.4, cat2 = 0.6, cat3 = 0) else list(cat1 = 0.3, cat2 = 0.65, cat3 = 0.05)
  list(version_plan = 1L, arrete = arrete,
       perimetre = list(garanties = "incapacite", referentiels = "comptes_sociaux", segmentations = list()),
       tables = list(maintien_incapacite = entree(tables$maintien_incapacite),
                     passage_invalidite = c(entree(tables$passage_invalidite), list(convention_cohorte = "cohorte_originelle_maintien")),
                     maintien_invalidite = entree(tables$maintien_invalidite),
                     serie_tme = c(entree(tables$serie_tme),
                                   list(decalage_publication_mois = 1L,
                                        fin_fenetre_143_12 = if (construite) "mois_clos_arrete" else "decalage_publication"))),
       taux = list(incapacite = list(indemnites_journalieres_en_cours = list(comptes_sociaux = taux),
                                     invalidite_en_attente = list(comptes_sociaux = taux))),
       frais = list(incapacite = list(indemnites_journalieres_en_cours = list(
         comptes_sociaux = list(taux_chargement_gestion = 0.01, taux_chargement_psap = 0.01)),
         invalidite_en_attente = list(comptes_sociaux = list(taux_chargement_gestion = 0.01)))),
       revalorisation = list(rentes = list(incapacite = revalorisation(rv), invalidite = revalorisation(rv))),
       conventions = list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme",
                          fractionnement = "echeances_exactes", decompte_jours = "exact_exact",
                          limite_age = list(regle = "atteinte", age = "revolu")),
       postes = list(incapacite = list(
         indemnites_journalieres_en_cours = list(
           methode = "vap_indemnites_journalieres",
           parametres = list(origine_duree_max = "survenance", jours_par_an = 365L, part_securite_sociale = if (construite) 0.5 else 0,
                             service_suspendu = "reprise_certaine", origine_survie = "arrete",
                             anciennete_rechute = "survenance_origine", franchise_discontinue = "comme_continue")),
         invalidite_en_attente = list(
           methode = "passage_pondere",
           parametres = list(origine_survie = "arrete", date_passage_mois = "milieu_mois",
                             part_passage_terme = if (construite) 0.5 else 0.7, repartition_categories = repartition,
                             entree_hors_domaine = "survie_certaine")))),
       donnees = donnees, restitution = list(echeanciers = echeanciers, triangles = "aucun"), liens = list(), graine = 1L)
}

# Déclarations des couples I1 et I2 (v1-modeste-08) : celles du jeu, complétées de ce que le bilan
# exige à ces arrêtés (mesuré : D07b sur onze rentes d'éducation, en signalement pour les deux
# référentiels, comme R1 et R2 ; à 2024-12-31, D12 sur SI0181, traitement X : action `exclure` pour
# engagement, la seule qui garde le poste calculé, DO0086 portant sinon la cause sans_entree, arrêt
# parametre_non_determine ; spécification de B5, § 4.5, annotation 1.0.8, point (viii) ; V2 et R2
# déclarent `conserver`).
b5_declarations_incapacite <- function(jeu, arrete) {
  d <- jeu$declarations$declarations
  h <- function(r) list(motif = "D07b", referentiel = r, poste = "tous", valeur = "signalement")
  d$hypotheses <- c(unname(d$hypotheses), list(h("comptes_sociaux"), h("solvabilite_2")))
  if (arrete == as.Date("2024-12-31")) {
    d$exclusions <- c(d$exclusions, list(list(motif = "D12", famille = "engagement", action = "exclure")))
  }
  d
}

# Déclarations du couple I3 (construite-arret-01), mesurées comme requises par le bilan : D02a
# conservée pour toutes les familles (contre-témoin de K12 : entrée lue à sa date, § 4.3), D12
# exclue pour engagement (K14), D06 en signalement (justificatifs), D08 sous `d08` (K17 :
# `signalement`, sinistres distincts, ou `regle`, rattachement ; spécification de B5, § 6), seuils
# D02c des plans de référence et d07b_mois = 6.
b5_declarations_construite <- function(d08 = "signalement") {
  h <- function(m, r, v) list(motif = m, referentiel = r, poste = "tous", valeur = v)
  ex <- function(m, f, a) list(motif = m, famille = f, action = a)
  list(exclusions = c(lapply(b2_ns$FAMILLES_CALCUL, function(f) ex("D02a", f, "conserver")), list(ex("D12", "engagement", "exclure"))),
       hypotheses = list(h("D06", "comptes_sociaux", "signalement"), h("D06", "solvabilite_2", "signalement"),
                         h("D08", "comptes_sociaux", d08), h("D08", "solvabilite_2", "signalement")),
       seuils = list(d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
                     d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110),
                     d07b_mois = 6L))
}
