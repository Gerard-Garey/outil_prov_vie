# Bases des tests de la branche B4 (rentes de conjoint et d'éducation en service ; spécification
# de B4, docs/specifications/b4-rentes-en-service-v1.md, § A.18 ; #280). Sourcé par
# tests/unitaires/base_construite_rentes.R (le package est chargé ; `racine` est défini). Aucune
# donnée réelle : base construite à la main, sans loi vraie ni graine. Réemploie b2_tab()
# (tests/b2_bases.R) : colonnes du dictionnaire dans leur ordre, NA hors des valeurs données.

source(file.path(racine, "tests", "b2_bases.R"))

# Base construite `construite-rentes-01` (couple R3 ; spécification de B4, § A.18) : les
# identifiants et les dates du § A.18 font foi ; les valeurs que le § A.18 ne fixe pas sont des
# choix de construction, sans effet sur les détections mesurées (effet du contrat CT2 ; dates de
# naissance, sexes et salaires des assurés hors AS1 et AS4, salaires déduits des montants 2025 ;
# dates de déclaration, de saisie, d'instruction et d'ouverture ; dates de règlement ; montant de
# RC6 ; numérotation des membres et des événements, réglée sur les identifiants du § A.18 : ME6,
# ME9, EV20). Extraction au 2025-12-31, début de l'historique au 2016-01-01 ; contrat collectif
# CT1 (effet 2010-01-01, en cours) : GS2 rente_conjoint viagère et GS3 rente_education ; contrat
# CT2 (effet 2010-01-01, résilié au 2021-12-31, saisi le 2022-01-10) : GS4 rente_conjoint
# temporaire, taux_technique_tarif manquant (D03h) ; ni garantie décès, ni cotisation. Services
# ouverts au premier jour du mois qui suit le décès ; revalorisation au 2025-01-01 sauf sur CT2 ;
# prestations : les deux derniers termes de chaque rente seulement (base non exhaustive, limite
# déclarée : D07b sur dix rentes à 2024-12-31, artefact). Rentes : RC1 (terme T4 échu non payé),
# RC2 (temporaire, contrat résilié, D03h), RC3 (stock, suspendue le 2025-10-15), RC4 (sexe du
# conjoint manquant, D03b), RC5 (date de naissance du conjoint manquante, D03a), RC6 (conjointe
# décédée le 2024-03-31, fin de service sans justificatif, D06), RC7 (conjointe elle-même assurée,
# décédée le 2025-06-01 sous le sinistre SI7, service continué, D07a), RE1 et RE2 (dossier DE1 à
# deux rentes, RE2 en poursuite d'études), RE3 (situation autre au-delà de l'âge limite, sans
# fin de service, D07c), RE4 (enfant handicapée, viagère). Elle ne change jamais en place : une
# base modifiée prend le numéro suivant.
b4_base_construite_rentes_01 <- function() {
  as_ <- paste0("AS", 1:8)
  # dossiers : (dossier, sinistre, garantie souscrite, ouverture)
  dos <- data.frame(id_dossier = c("DC1", "DE1", "DC2", "DC3", "DC4", "DE4", "DC5", "DC6", "DC8"),
                    id_sinistre = c("SI1", "SI1", "SI2", "SI3", "SI4", "SI4", "SI5", "SI6", "SI8"),
                    id_garantie_souscrite = c("GS2", "GS3", "GS4", "GS2", "GS2", "GS3", "GS2", "GS2", "GS2"),
                    date_ouverture = D(c("2020-06-05", "2020-06-05", "2019-04-03", "2014-12-15", "2021-03-08",
                                         "2021-03-08", "2017-08-28", "2016-07-04", "2022-03-04")),
                    stringsAsFactors = FALSE)
  # rentes : (rente, dossier, membre)
  ren <- data.frame(id_rente = c("RC1", "RC2", "RC3", "RC4", "RC5", "RC6", "RC7", "RE1", "RE2", "RE3", "RE4"),
                    id_dossier = c("DC1", "DC2", "DC3", "DC4", "DC5", "DC6", "DC8", "DE1", "DE1", "DE4", "DE4"),
                    id_membre = c("ME1", "ME4", "ME5", "ME6", "ME9", "ME10", "ME11", "ME2", "ME3", "ME7", "ME8"),
                    stringsAsFactors = FALSE)
  ren$date_saisie <- dos$date_ouverture[match(ren$id_dossier, dos$id_dossier)]
  # événements, numérotés EV1 à EV23 (EV20 : fin de service de RC6, § A.18)
  ev <- function(id, rente, type, effet, saisie, montant = NA_real_, motif = NA_character_,
                 justificatif = NA_character_, source = NA_character_) {
    d <- if (is.na(rente)) "DE1" else ren$id_dossier[ren$id_rente == rente]
    data.frame(id_evenement = paste0("EV", id), id_sinistre = dos$id_sinistre[dos$id_dossier == d], id_dossier = d,
               id_rente = rente, type_evenement = type, date_effet = D(effet), date_saisie = D(saisie), montant = montant,
               motif = motif, justificatif = justificatif, source_information = source, stringsAsFactors = FALSE)
  }
  eve <- rbind(
    ev(1, "RC1", "ouverture_service", "2020-06-01", "2020-06-08", 8000),
    ev(2, "RC1", "modification_montant", "2025-01-01", "2025-01-01", 8400),
    ev(3, "RC2", "ouverture_service", "2019-04-01", "2019-04-05", 6000),
    ev(4, "RC3", "ouverture_service", "2014-12-01", "2014-12-18", 8000),
    ev(5, "RC3", "modification_montant", "2025-01-01", "2025-01-01", 9000),
    ev(6, "RC3", "suspension", "2025-10-15", "2025-10-15", motif = "justificatif_manquant"),
    ev(7, "RC4", "ouverture_service", "2021-02-01", "2021-03-10", 10000),
    ev(8, "RC4", "modification_montant", "2025-01-01", "2025-01-01", 10500),
    ev(9, "RC5", "ouverture_service", "2017-08-01", "2017-08-30", 7000),
    ev(10, "RC5", "modification_montant", "2025-01-01", "2025-01-01", 7350),
    ev(11, "RC7", "ouverture_service", "2022-03-01", "2022-03-07", 8400),
    ev(12, "RC7", "modification_montant", "2025-01-01", "2025-01-01", 8820),
    ev(13, "RE1", "ouverture_service", "2020-06-01", "2020-06-08", 4000),
    ev(14, "RE1", "modification_montant", "2025-01-01", "2025-01-01", 6300),
    ev(15, "RE2", "ouverture_service", "2020-06-01", "2020-06-08", 6000),
    ev(16, "RE2", "modification_montant", "2025-01-01", "2025-01-01", 8400),
    ev(17, NA, "mise_a_jour", "2025-09-15", "2025-09-20", justificatif = "certificat_scolarite", source = "courrier"),
    ev(18, "RE3", "ouverture_service", "2021-02-01", "2021-03-10", 7500),
    ev(19, "RC6", "ouverture_service", "2016-07-01", "2016-07-06", 6000),
    ev(20, "RC6", "fin_service", "2024-03-31", "2024-05-02", motif = "deces_beneficiaire"),
    ev(21, "RE3", "modification_montant", "2025-01-01", "2025-01-01", 10500),
    ev(22, "RE4", "ouverture_service", "2021-02-01", "2021-03-10", 10000),
    ev(23, "RE4", "modification_montant", "2025-01-01", "2025-01-01", 10500))
  # prestations : les deux derniers termes de chaque rente (rente, début, fin, règlement, montant)
  pr <- function(rente, debut, fin, reglement, montant) {
    data.frame(id_rente = rente, debut_periode = D(debut), fin_periode = D(fin), date_reglement = D(reglement),
               montant = montant, stringsAsFactors = FALSE)
  }
  t2 <- function(rente, montant) rbind(pr(rente, "2025-04-01", "2025-06-30", "2025-07-10", montant / 4),
                                      pr(rente, "2025-07-01", "2025-09-30", "2025-10-10", montant / 4))
  p <- rbind(t2("RC1", 8400),
             pr("RC2", "2025-11-01", "2025-11-30", "2025-11-05", 500), pr("RC2", "2025-12-01", "2025-12-31", "2025-12-05", 500),
             t2("RC3", 9000), t2("RC4", 10500), t2("RC5", 7350),
             pr("RC6", "2023-10-01", "2023-12-31", "2024-01-10", 1500), pr("RC6", "2024-01-01", "2024-03-31", "2024-04-10", 1500),
             t2("RC7", 8820), t2("RE1", 6300), t2("RE2", 8400),
             pr("RE3", "2025-07-01", "2025-09-30", "2025-10-10", 2625), pr("RE3", "2025-10-01", "2025-11-30", "2025-12-10", 1750),
             t2("RE4", 10500))
  list(
    extraction = b2_tab("extraction", date_extraction = D("2025-12-31"), debut_historique = D("2016-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = c("AD1", "AD2")),
    contrats = b2_tab("contrats", id_contrat = c("CT1", "CT2"), nature_contrat = "collectif_obligatoire",
                      id_adherent = c("AD1", "AD2"), date_effet = D("2010-01-01"), date_fin = D(c(NA, "2021-12-31")),
                      motif_fin = c(NA, "resiliation_adherent"), date_saisie_fin = D(c(NA, "2022-01-10")),
                      mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L, tacite_reconduction = TRUE,
                      gestionnaire = "interne", date_debut_gestion = D("2010-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = c("GS2", "GS3", "GS4"),
                                  id_contrat = c("CT1", "CT1", "CT2"),
                                  code_garantie = c("rente_conjoint", "rente_education", "rente_conjoint"),
                                  college = "ensemble", date_effet = D("2010-01-01"), type_assiette = "salaire_reference",
                                  type_rente_conjoint = c("viagere", NA, "temporaire"),
                                  periodicite_prestation = c("trimestrielle", "trimestrielle", "mensuelle"),
                                  terme_prestation = c("echu", "echu", "a_echoir"), periodicite_cotisation = "annuelle",
                                  taux_technique_tarif = c(0.0125, 0.0125, NA), conjoint_vise = c("marie_pacs", NA, "marie"),
                                  non_remariage = c(TRUE, NA, FALSE), prolongation_handicap = c(NA, TRUE, NA)),
    parametres = b2_tab("parametres", id_garantie_souscrite = c("GS2", rep("GS3", 5L), "GS4", "GS4"),
                        parametre = c("taux_rente", "taux_rente", "taux_rente", "taux_rente", "age_limite",
                                      "age_limite_etudes", "taux_rente", "age_terme"),
                        age_min = c(NA, 0L, 12L, 18L, NA, NA, NA, NA), age_max = c(NA, 11L, 17L, 120L, NA, NA, NA, NA),
                        valeur = c(0.20, 0.10, 0.15, 0.20, 18, 26, 0.15, 65)),
    assures = b2_tab("assures", id_assure = as_, sexe = c("M", "F", "M", "M", "F", "M", "F", "M"),
                     date_naissance = D(c("1958-02-01", "1962-05-05", "1955-03-03", "1970-01-10", "1965-04-04",
                                          "1948-01-01", "1966-06-06", "1964-02-02"))),
    affiliations = b2_tab("affiliations", id_affiliation = paste0("AF", 1:8), id_assure = as_,
                          id_contrat = c("CT1", "CT2", rep("CT1", 6L)), college = "ensemble", type_affiliation = "cotisant",
                          date_debut = D("2010-01-01"),
                          date_fin = D(c("2020-05-10", "2019-03-03", "2014-11-20", "2021-01-15", "2017-07-07", "2016-06-06",
                                         "2025-06-01", "2022-02-02")),
                          motif_fin = "deces", date_saisie = D("2010-01-05"),
                          date_saisie_fin = D(c("2020-06-01", "2019-03-25", "2014-12-10", "2021-02-05", "2017-07-28",
                                                "2016-06-27", "2025-06-20", "2022-02-23")),
                          salaire_reference = c(40000, 40000, 40000, 50000, 35000, 30000, 42000, 42000)),
    famille = b2_tab("famille", id_membre = c(paste0("ME", 1:11), "ME10"),
                     id_assure = c("AS1", "AS1", "AS1", "AS2", "AS3", "AS4", "AS4", "AS4", "AS5", "AS6", "AS8", "AS6"),
                     lien = c("conjoint", "enfant", "enfant", "conjoint", "conjoint", "conjoint", "enfant", "enfant",
                              "conjoint", "conjoint", "conjoint", "conjoint"),
                     sexe = c("F", "F", "M", "M", "F", NA, "M", "F", "M", "F", "F", "F"),
                     date_naissance = D(c("1960-03-15", "2012-04-20", "2006-09-01", "1964-07-01", "1957-08-08", "1972-12-01",
                                          "2006-11-30", "2000-02-10", NA, "1950-09-09", "1966-06-06", "1950-09-09")),
                     id_sinistre = c("SI1", "SI1", "SI1", "SI2", "SI3", "SI4", "SI4", "SI4", "SI5", "SI6", "SI8", "SI6"),
                     id_assure_membre = c(rep(NA, 10L), "AS7", NA),
                     situation = c(NA, "scolarise", "scolarise", NA, NA, NA, "autre", "handicape", NA, NA, NA, NA),
                     date_deces = D(c(rep(NA, 11L), "2024-03-31")),
                     date_saisie = D(c("2020-06-02", "2020-06-02", "2020-06-02", "2019-03-27", "2014-12-12", "2021-03-06",
                                       "2021-03-06", "2021-03-06", "2017-08-26", "2016-06-30", "2022-02-25", "2024-05-02"))),
    sinistres = b2_tab("sinistres", id_sinistre = paste0("SI", 1:8), id_assure = as_, nature_sinistre = "deces",
                       date_survenance = D(c("2020-05-10", "2019-03-03", "2014-11-20", "2021-01-15", "2017-07-07",
                                             "2016-06-06", "2025-06-01", "2022-02-02")),
                       date_declaration = D(c("2020-05-28", "2019-03-20", "2014-12-05", "2021-02-01", "2017-07-25",
                                              "2016-06-24", "2025-06-18", "2022-02-20")),
                       date_instruction = D(c("2020-06-01", "2019-03-26", "2014-12-11", "2021-03-05", "2017-08-25",
                                              "2016-06-29", "2025-06-25", "2022-02-24")),
                       canal_declaration = "beneficiaire", gestionnaire = "interne",
                       date_saisie = D(c("2020-05-29", "2019-03-21", "2014-12-06", "2021-02-02", "2017-07-26",
                                         "2016-06-25", "2025-06-19", "2022-02-21"))),
    dossiers = b2_tab("dossiers", id_dossier = dos$id_dossier, id_sinistre = dos$id_sinistre,
                      id_garantie_souscrite = dos$id_garantie_souscrite, date_ouverture = dos$date_ouverture),
    beneficiaires = b2_tab("beneficiaires", id_beneficiaire = paste0("BE", 1:11),
                           id_dossier = ren$id_dossier, id_membre = ren$id_membre,
                           qualite = ifelse(startsWith(ren$id_rente, "RC"), "conjoint_survivant", "enfant_a_charge"),
                           part = ifelse(startsWith(ren$id_rente, "RC"), 1, 0.5), date_saisie = ren$date_saisie),
    rentes = b2_tab("rentes", id_rente = ren$id_rente, id_dossier = ren$id_dossier, id_membre = ren$id_membre,
                    date_saisie = ren$date_saisie),
    evenements = b2_tab("evenements", id_evenement = eve$id_evenement, id_sinistre = eve$id_sinistre,
                        id_dossier = eve$id_dossier, id_rente = eve$id_rente, type_evenement = eve$type_evenement,
                        date_effet = eve$date_effet, date_saisie = eve$date_saisie, montant = eve$montant, motif = eve$motif,
                        justificatif = eve$justificatif, source_information = eve$source_information),
    prestations = b2_tab("prestations", id_prestation = paste0("PR", seq_len(nrow(p))),
                         id_dossier = ren$id_dossier[match(p$id_rente, ren$id_rente)], id_rente = p$id_rente,
                         type_prestation = "arrerage", nature_mouvement = "paiement", date_reglement = p$date_reglement,
                         debut_periode = p$debut_periode, fin_periode = p$fin_periode, montant = p$montant,
                         date_saisie = p$date_reglement),
    cotisations = b2_tab("cotisations"))
}

# Déclarations des mesures du § A.18 : seuils seuls (d07b_mois 6 ; bornes de D02c : famille de 0 à
# 110 ans, assurés au sinistre de 16 à 80 ans, à l'affiliation de 16 à 70 ans), sans traitement des
# défauts (déclarations requises) ; conventions : âge revolu, limite d'âge `regle` (atteinte ou
# depassement : mêmes détections).
b4_declarations_mesure <- function() {
  list(seuils = list(d07b_mois = 6L,
                     d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
                     d02c_age_max = list(assures_sinistre = 80, assures_affiliation = 70, famille = 110)))
}
b4_conventions_mesure <- function(regle = "atteinte") list(age = "revolu", limite_age = list(regle = regle, age = "revolu"))
