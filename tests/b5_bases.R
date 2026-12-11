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
# rang 3. Sans couple de référence, elle est complétée en place au rang 4b (#345 : K3 à K5, K8,
# K10, K11, K17, prestations) ; une base de couple ne change jamais en place.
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
  list(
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
}
