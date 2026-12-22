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
# fin de service, D07c), RE4 (enfant handicapée, viagère). Référencée, elle ne change pas en place : une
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

# Tables et série fictives des couples R1 à R3 (spécification de B4, § B.14 et § A.19 ; statut
# `fictive`, provenance « table fictive, sans source (tests B4) ») : rentes_fictive_b4_f et
# rentes_fictive_b4_m (`lx_generation`, générations 1920 à 2025, âges 0 à 111), l_0 = 100000 et
# l_{x+1} = l_x (1 - q_x), q_x = 0,8 min(1, q_ref,s(x) 0,99^(g - 1950)) pour x <= 109, q_110 = 1,
# q_ref,s(x) = 1 - exp(-(2e-4 + b_s 1,1^x)), b_F = 1e-5, b_M = 2e-5 (§ A.12), écrites par formule
# (empreintes du § B.14 : d7406477d43cd6ad391f8a4b7a649e2b et e405a305fda04edf72e3c8467d2d87d5, sur
# la plateforme de mesure) ; tme_fictive_b4 (`serie_tme_mensuelle`), 2,00 % de 2009-01 à 2025-12,
# 204 mois (§ B.8, mesure I : empreinte 09918db9ef59ad2dbf86df4d32e73298).
B4_PROVENANCE <- "table fictive, sans source (tests B4)"
b4_tables_rentes <- function() {
  table_sexe <- function(b, identifiant) {
    generations <- 1920:2025
    lx <- unlist(lapply(generations, function(g) {
      q <- c(0.8 * pmin(1, (1 - exp(-(2e-4 + b * 1.1^(0:109)))) * 0.99^(g - 1950)), 1)
      cumprod(c(100000, 1 - q))
    }), use.names = FALSE)
    b2_ns$construire_table(data.frame(generation = rep(generations, each = 112L), age = rep(0:111, length(generations)), lx = lx),
                           "lx_generation", identifiant, "fictive", B4_PROVENANCE)
  }
  mois <- sprintf("%04d-%02d", rep(2009:2025, each = 12L), rep(1:12, 17L))
  tme <- b2_ns$construire_table(data.frame(mois = mois, taux_pourcent = rep(2, 204L), stringsAsFactors = FALSE),
                                "serie_tme_mensuelle", "tme_fictive_b4", "fictive", "s\u00e9rie fictive, sans source (tests B4)")
  list(mortalite_conjoint_cs_f = table_sexe(1e-5, "rentes_fictive_b4_f"), mortalite_conjoint_cs_m = table_sexe(2e-5, "rentes_fictive_b4_m"),
       serie_tme = tme)
}

# Plan `recommandees` des couples de rentes (spécification de B4, § B.14 pour R3 ; mêmes valeurs
# pour R1 et R2, § A.19) : périmètre `garanties` (par défaut `rente_conjoint`, rang 4b, et
# `rente_education`, rang 5a, #282), comptes sociaux ; mortalite_conjoint_cs et mortalite_handicape
# par sexe (rentes_fictive_b4_f, rentes_fictive_b4_m, `refus`), remariage déclaré absent (`aucun`,
# M1024), serie_tme = tme_fictive_b4 (`refus`, décalage 1) ; taux `taux_tarif` ; frais de gestion
# 0,03, chargement des termes échus 0,01 ; revalorisation `palier_1er_janvier`, 0,01 en cours, 0
# résilié ; conventions `revolu`, `fin_journee`, `uniforme`, `echeances_exactes`, `exact_exact`,
# limite d'âge (atteinte, revolu) ; poste rentes_en_service : origine `arrete`, `reprise_certaine`,
# ecart_age_conjoint 3 (exigé sous D03a `regle` pour tout poste vap_rente, § B.22, M1078 ; sans
# effet pour un enfant), plus poursuite_etudes `certaine` et loi_age_enfant LOI_AGE_ENFANT_REFERENCE
# (tests/b2_bases.R ; exigée sous D03a `regle`, #100, spécification de B4b, § 2.1) pour
# `rente_education` ; poste
# arrerages_echus : termes_echus_non_payes ; poste rentes_a_constituer (#316 ; spécification de
# B4b, § 4.3) : champ famille_connue vap_rente_reconstituee et champ famille_inconnue
# ouverture_ponderee, origine `arrete`, début mois_suivant_survenance, ecart_age_conjoint 3 au champ
# famille_connue, plus poursuite_etudes `certaine` (deux champs) et loi_age_enfant
# LOI_AGE_ENFANT_REFERENCE (famille_connue) pour `rente_education` ; structure familiale par défaut
# B4B_STRUCTURE_FAMILIALE ; taux `taux_tarif`, frais alignés sur ceux des rentes en service (0,03
# de gestion, 0,01 des termes échus ; D1) ; section liens : taux d'ouverture B4B_TAUX_OUVERTURE ;
# poste tardifs (#328 ; spécification de B4c, § 5.2, valeurs des plans de référence, QB4c-8) :
# composante nombre deces_tardifs_taux_ouverture (an, ensemble, queue (1, 0, 0), retirer),
# composante cout_moyen vap_moyenne_ouverture (K = 3, milieu_periode, e = 0, origine `arrete`,
# début mois_suivant_survenance, ecart_age_conjoint 3, plus poursuite_etudes `certaine` et
# loi_age_enfant LOI_AGE_ENFANT_REFERENCE pour `rente_education`), taux `taux_tarif`, frais égaux à
# ceux des rentes à constituer (0,03 et 0,01). `donnees` : sous-schéma donnees du plan ;
# `echeanciers` : restitution des échéanciers ; `triangles` : restitution des triangles (`aucun`,
# ou `postes` pour R1 et R2, spécification de B4c, § 5.6). Une garantie hors de `garanties` n'a
# aucune section.
# Structure familiale par défaut et taux d'ouverture des plans de référence (spécification de
# B4b, § 4.3 et § 4.5 ; jugements d'expert sans calibration) : écart d'âge 3 (celui du poste
# rentes_en_service), conjoint de sexe opposé à celui de l'assuré, loi LOI_AGE_ENFANT_REFERENCE,
# enfant scolarisé (QB4b-8 (a)) ; taux d'ouverture 0,6 (rente_conjoint, probabilité) et 1,2
# (rente_education, nombre moyen de rentes), ceux de la structure familiale de P1 des plans de
# référence du capital décès (b2_plan_reference()).
B4B_STRUCTURE_FAMILIALE <- list(ecart_age_conjoint = 3L, sexe_conjoint = "oppose_assure", loi_age_enfant = LOI_AGE_ENFANT_REFERENCE,
                                situation_enfant = "scolarise")
B4B_TAUX_OUVERTURE <- c(rente_conjoint = 0.6, rente_education = 1.2)
b4_plan_rentes <- function(arrete, tables, donnees, echeanciers, garanties = c("rente_conjoint", "rente_education"),
                           triangles = "aucun") {
  entree <- function(t) list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = "fictive", hors_axes = "refus")
  par_sexe <- list(F = entree(tables$mortalite_conjoint_cs_f), M = entree(tables$mortalite_conjoint_cs_m))
  par_garantie <- function(x) x[intersect(names(x), garanties)]
  parametres <- list(origine_survie = "arrete", rente_suspendue = "reprise_certaine", ecart_age_conjoint = 3L)
  constituer <- list(origine_survie = "arrete", debut_service = "mois_suivant_survenance")
  postes <- function(etudes) {
    etu <- if (etudes) list(poursuite_etudes = "certaine")
    list(rentes_en_service = list(methode = "vap_rente", parametres = c(parametres, if (etudes) list(poursuite_etudes = "certaine",
                                                                                         loi_age_enfant = LOI_AGE_ENFANT_REFERENCE))),
         arrerages_echus = list(methode = "termes_echus_non_payes", parametres = list()),
         rentes_a_constituer = list(
           famille_connue = list(methode = "vap_rente_reconstituee",
                                 parametres = c(constituer, list(ecart_age_conjoint = 3L), etu,
                                                if (etudes) list(loi_age_enfant = LOI_AGE_ENFANT_REFERENCE))),
           famille_inconnue = list(methode = "ouverture_ponderee",
                                   parametres = c(constituer, etu, list(structure_familiale = B4B_STRUCTURE_FAMILIALE)))),
         tardifs = list(
           nombre = list(methode = "deces_tardifs_taux_ouverture",
                         parametres = list(periode = "an", maille = "ensemble",
                                           queue = list(facteur = 1, ecart_type_estimation = 0, sigma = 0),
                                           tete_sans_unite = "retirer")),
           cout_moyen = list(methode = "vap_moyenne_ouverture",
                             parametres = c(list(survenances_cout = 3L, date_deces = "milieu_periode", taux_evolution_rentes = 0),
                                            constituer, list(ecart_age_conjoint = 3L), etu,
                                            if (etudes) list(loi_age_enfant = LOI_AGE_ENFANT_REFERENCE)))))
  }
  frais <- list(rentes_en_service = list(comptes_sociaux = list(taux_chargement_gestion = 0.03)),
                arrerages_echus = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
                rentes_a_constituer = list(comptes_sociaux = list(taux_chargement_gestion = 0.03, taux_chargement_psap = 0.01)),
                tardifs = list(comptes_sociaux = list(taux_chargement_gestion = 0.03, taux_chargement_psap = 0.01)))
  revalorisation <- list(regle = "palier_1er_janvier", contrat_en_cours = list(taux_futur = 0.01), contrat_resilie = list(taux_futur = 0))
  taux <- list(rentes_en_service = list(comptes_sociaux = "taux_tarif"), rentes_a_constituer = list(comptes_sociaux = "taux_tarif"),
               tardifs = list(comptes_sociaux = "taux_tarif"))
  liens <- lapply(garanties, function(g) list(deces = list(ouverture_rente = list(taux_ouverture = list(
    comptes_sociaux = unname(B4B_TAUX_OUVERTURE[g]))))))
  names(liens) <- garanties
  list(version_plan = 1L, arrete = arrete,
       perimetre = list(garanties = garanties, referentiels = "comptes_sociaux", segmentations = list()),
       tables = c(if ("rente_conjoint" %in% garanties) list(mortalite_conjoint_cs = par_sexe, remariage = "aucun"),
                  if ("rente_education" %in% garanties) list(mortalite_handicape = par_sexe),
                  list(serie_tme = c(entree(tables$serie_tme), list(decalage_publication_mois = 1L)))),
       taux = par_garantie(list(rente_conjoint = taux, rente_education = taux)),
       frais = par_garantie(list(rente_conjoint = frais, rente_education = frais)),
       revalorisation = list(rentes = par_garantie(list(rente_conjoint = revalorisation, rente_education = revalorisation))),
       conventions = list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme",
                          fractionnement = "echeances_exactes", decompte_jours = "exact_exact",
                          limite_age = list(regle = "atteinte", age = "revolu")),
       postes = par_garantie(list(rente_conjoint = postes(FALSE), rente_education = postes(TRUE))),
       donnees = donnees, restitution = list(echeanciers = echeanciers, triangles = triangles), liens = liens, graine = 1L)
}

# Écart d'âge du conjoint `ecart` (entier) déclaré dans tous les postes du plan `p` qui le portent
# (rentes_en_service, champ famille_connue et structure familiale par défaut de
# rentes_a_constituer, composante cout_moyen de tardifs : valeurs égales d'un poste à l'autre,
# QB4b-5 ; #316, #328).
b4_ecart_age_conjoint <- function(p, ecart) {
  for (g in names(p$postes)) {
    if (!is.null(p$postes[[g]]$rentes_en_service$parametres$ecart_age_conjoint)) {
      p$postes[[g]]$rentes_en_service$parametres$ecart_age_conjoint <- ecart
    }
    if (!is.null(p$postes[[g]]$rentes_a_constituer)) {
      p$postes[[g]]$rentes_a_constituer$famille_connue$parametres$ecart_age_conjoint <- ecart
      p$postes[[g]]$rentes_a_constituer$famille_inconnue$parametres$structure_familiale$ecart_age_conjoint <- ecart
    }
    if (!is.null(p$postes[[g]]$tardifs$cout_moyen$parametres$ecart_age_conjoint)) {
      p$postes[[g]]$tardifs$cout_moyen$parametres$ecart_age_conjoint <- ecart
    }
  }
  p
}

# Déclarations du couple R3 (spécification de B4, § B.14) : hypothèses du poste rentes_en_service
# en comptes sociaux (D03a `regle`, D03b assure=M;autre=F;conjoint=F;enfant=F, D03h 0, D06, D07a et
# D07c `regle`), seuils de b4_declarations_mesure() (d07b_mois 6, D02c du § A.18). Le bilan exige
# aussi une déclaration pour solvabilite_2 (placement par référentiel, .placer() de `donnees`) :
# lignes de poste `tous`, sans effet en comptes sociaux, celles de v1-modeste-08 (§ B.22, M1075 :
# D03a `regle`, D03b assure=M;autre=F;conjoint=oppose_assure;enfant=F, D03h 0,0125, D06, D07a et
# D07c en signalement).
b4_declarations_rentes <- function() {
  h <- function(m, r, p, v) list(motif = m, referentiel = r, poste = p, valeur = v)
  cs <- "comptes_sociaux"
  s2 <- "solvabilite_2"
  d03b <- "assure=M;autre=F;conjoint=F;enfant=F"
  c(b4_declarations_mesure(),
    list(hypotheses = list(h("D03a", cs, "rentes_en_service", "regle"), h("D03b", cs, "rentes_en_service", d03b),
                           h("D03h", cs, "rentes_en_service", "0"), h("D06", cs, "rentes_en_service", "regle"),
                           h("D07a", cs, "rentes_en_service", "regle"), h("D07c", cs, "rentes_en_service", "regle"),
                           h("D03a", s2, "tous", "regle"), h("D03b", s2, "tous", "assure=M;autre=F;conjoint=oppose_assure;enfant=F"),
                           h("D03h", s2, "tous", "0.0125"),
                           h("D06", s2, "tous", "signalement"), h("D07a", s2, "tous", "signalement"),
                           h("D07c", s2, "tous", "signalement"))))
}

# Base construite `construite-rentes-02` (couple R4 ; spécification de B4b, § 6 ; Q-192 (a), M1131 ;
# #316) : cadre du § 6.2 (institution_prevoyance, arrêté au 2025-12-31, début de l'historique au
# 2016-01-01 ; extraction au 2026-01-31, et non au 2025-12-31 : K10, décès saisi en 2026, demande
# une extraction postérieure à l'arrêté ; contrat collectif obligatoire CT1, effet 2010-01-01 : GS1 deces,
# taux_capital 1,5, sans taux du tarif (décès collectif sans maintien) ; GS2 rente_conjoint viagère 0,20, marie_pacs, non_remariage FALSE, trimestrielle
# échue ; GS3 rente_education, paliers 0-11 : 0,10, 12-17 : 0,15, 18 et plus : 0,20, age_limite 18,
# age_limite_etudes 26, prolongation_handicap TRUE, trimestrielle échue ; taux du tarif 0,0125).
# Les dates, salaires, sexes et naissances sont des choix de construction dans les bornes du § 6.2
# (le § 6.2 délègue). Un sinistre par cas, assuré ASk, sinistre SIk, affiliation AFk au collège
# `ensemble` (début 2010-01-01, fin au décès) :
#   K1 (S1, ouverture d'effet postérieur à l'arrêté) : décès le 2025-12-05, instruit ; conjoint
#      ME1 ; DC1 et RC1 ; ouverture_service d'effet 2026-01-01, 10 000 = 0,20 x 50 000, saisi le
#      2026-01-03, hors de la vue à l'arrêté (un ouverture_service n'est pas programmable : saisi
#      avant son effet, il serait D02b, et sous H visible à son effet seulement ; d'effet postérieur
#      à l'extraction, D02c) : montant reconstitué, égal à celui de l'événement ;
#   K2 (S1, sans événement) : décès le 2025-12-08 ; enfant ME2 né le 2012-05-10, scolarisé ; DE2 et
#      RE2 ; montant reconstitué (palier 12-17 au 2026-01-01) ;
#   K3 (S2a avec famille) : décès le 2025-10-12, instruit ; partenaire de pacs ME3 ; DC3 sans rente
#      ni bénéficiaire (membres éligibles de la famille) ; termes échus de novembre et décembre ;
#   K4 (S2a sans famille) : DC4 sans rente, sans famille ni bénéficiaire, situation de famille de
#      AS4 manquante (D03d) ;
#   K5 (S3a, situation récente) : AS5 `marie` déclaré le 2024-06-01, deux enfants à charge, décès
#      le 2025-11-15, non instruit, aucun dossier ;
#   K6 (S3a, situation périmée) : AS6 `marie` déclaré le 2015-01-01 (D03d), décès le 2025-10-01,
#      non instruit ;
#   K7 (S3b) : décès le 2025-08-10 sans instruction, dossier deces DD7 et capital PR7 réglé le
#      2025-09-30 (D13) ; AS7 `pacse` déclaré le 2024-01-01, nombre d'enfants manquant ;
#   K9 (S2b) : décès le 2025-07-01, instruit, conjoint ME9, aucun dossier (signalement seul) ;
#   K10 (frontière P7) : décès le 2025-12-20, déclaré et saisi en janvier 2026 : hors de la vue ;
#   K11 (#100 dans P5) : décès le 2019-03-10 ; DE11, rentes en service RE11A (enfant ME11A sans
#      naissance, D03a) et RE11B (enfant ME11B né le 2008-02-15, plus âgé : borne).
# Dossiers deces DD1 à DD4 et DD11 (sans prestation) des sinistres à dossier de rente : sans eux, la
# garantie décès souscrite rend D10c (dossier décès absent) ; SI5 à SI7 et SI9 n'en ont pas (repli
# de recherche de la version, situations S3 et S2b), sauf DD7 (D13).
# K8 (#299, enfant à naître) n'est pas dans la base : il arrêterait la rente d'éducation au rang 4
# (traitement du rang 5). Référencée, elle ne change pas en place : une base modifiée prend le numéro
# suivant.
b4_base_construite_rentes_02 <- function() {
  k <- c(1:7, 9:11)
  as_ <- paste0("AS", k)
  si_ <- paste0("SI", k)
  surv <- D(c("2025-12-05", "2025-12-08", "2025-10-12", "2025-09-20", "2025-11-15", "2025-10-01", "2025-08-10", "2025-07-01",
              "2025-12-20", "2019-03-10"))
  decl <- D(c("2025-12-08", "2025-12-10", "2025-10-20", "2025-09-25", "2025-11-25", "2025-10-10", "2025-08-20", "2025-07-08",
              "2026-01-05", "2019-03-20"))
  instr <- D(c("2025-12-15", "2025-12-18", "2025-11-03", "2025-10-01", NA, NA, NA, "2025-07-15", NA, "2019-03-28"))
  salaire <- c(50000, 40000, 45000, 36000, 42000, 38000, 41000, 39000, 35000, 44000)
  dos <- data.frame(id_dossier = c("DC1", "DE2", "DC3", "DC4", "DD7", "DE11", "DD1", "DD2", "DD3", "DD4", "DD11"),
                    id_sinistre = c("SI1", "SI2", "SI3", "SI4", "SI7", "SI11", "SI1", "SI2", "SI3", "SI4", "SI11"),
                    id_garantie_souscrite = c("GS2", "GS3", "GS2", "GS2", "GS1", "GS3", rep("GS1", 5L)),
                    date_ouverture = D(c("2025-12-16", "2025-12-19", "2025-11-05", "2025-10-06", "2025-08-25", "2019-04-02",
                                         "2025-12-16", "2025-12-19", "2025-11-05", "2025-10-06", "2019-04-02")),
                    stringsAsFactors = FALSE)
  ren <- data.frame(id_rente = c("RC1", "RE2", "RE11A", "RE11B"), id_dossier = c("DC1", "DE2", "DE11", "DE11"),
                    id_membre = c("ME1", "ME2", "ME11A", "ME11B"),
                    date_saisie = D(c("2025-12-20", "2025-12-28", "2019-04-05", "2019-04-05")), stringsAsFactors = FALSE)
  ev <- function(id, rente, type, effet, saisie, montant = NA_real_) {
    d <- ren$id_dossier[ren$id_rente == rente]
    data.frame(id_evenement = paste0("EV", id), id_sinistre = dos$id_sinistre[dos$id_dossier == d], id_dossier = d,
               id_rente = rente, type_evenement = type, date_effet = D(effet), date_saisie = D(saisie), montant = montant,
               stringsAsFactors = FALSE)
  }
  eve <- rbind(ev(1, "RC1", "ouverture_service", "2026-01-01", "2026-01-03", 10000),
               ev(2, "RE11A", "ouverture_service", "2019-04-01", "2019-04-08", 4400),
               ev(3, "RE11B", "ouverture_service", "2019-04-01", "2019-04-08", 4400),
               ev(4, "RE11A", "modification_montant", "2025-01-01", "2025-01-01", 4620),
               ev(5, "RE11B", "modification_montant", "2025-01-01", "2025-01-01", 6930))
  pr <- function(rente, debut, fin, reglement, montant) {
    data.frame(id_rente = rente, debut_periode = D(debut), fin_periode = D(fin), date_reglement = D(reglement), montant = montant,
               stringsAsFactors = FALSE)
  }
  p <- rbind(pr("RE11A", "2025-04-01", "2025-06-30", "2025-07-10", 1155), pr("RE11A", "2025-07-01", "2025-09-30", "2025-10-10", 1155),
             pr("RE11B", "2025-04-01", "2025-06-30", "2025-07-10", 1732.5), pr("RE11B", "2025-07-01", "2025-09-30", "2025-10-10", 1732.5))
  fam <- data.frame(id_membre = c("ME1", "ME2", "ME3", "ME9", "ME11A", "ME11B"), id_assure = c("AS1", "AS2", "AS3", "AS9", "AS11", "AS11"),
                    lien = c("conjoint", "enfant", "partenaire_pacs", "conjoint", "enfant", "enfant"),
                    sexe = c("F", "M", "F", "F", "F", "M"),
                    date_naissance = D(c("1962-06-15", "2012-05-10", "1970-01-20", "1965-05-05", NA, "2008-02-15")),
                    id_sinistre = c("SI1", "SI2", "SI3", "SI9", "SI11", "SI11"),
                    situation = c(NA, "scolarise", NA, NA, "scolarise", "scolarise"),
                    date_saisie = D(c("2025-12-14", "2025-12-17", "2025-11-02", "2025-07-14", "2019-03-27", "2019-03-27")),
                    stringsAsFactors = FALSE)
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2016-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = "CT1", nature_contrat = "collectif_obligatoire", id_adherent = "AD1",
                      date_effet = D("2010-01-01"), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L, tacite_reconduction = TRUE,
                      gestionnaire = "interne", date_debut_gestion = D("2010-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = c("GS1", "GS2", "GS3"), id_contrat = "CT1",
                                  code_garantie = c("deces", "rente_conjoint", "rente_education"), college = "ensemble",
                                  date_effet = D("2010-01-01"), type_assiette = "salaire_reference",
                                  type_rente_conjoint = c(NA, "viagere", NA),
                                  periodicite_prestation = c(NA, "trimestrielle", "trimestrielle"), terme_prestation = c(NA, "echu", "echu"),
                                  periodicite_cotisation = "annuelle", taux_technique_tarif = c(NA, 0.0125, 0.0125),
                                  conjoint_vise = c(NA, "marie_pacs", NA), non_remariage = c(NA, FALSE, NA),
                                  prolongation_handicap = c(NA, NA, TRUE), option_iad = c(FALSE, NA, NA),
                                  clause_type_beneficiaire = c("conjoint_enfants_heritiers", NA, NA), maintien_deces = c(FALSE, NA, NA)),
    parametres = b2_tab("parametres", id_garantie_souscrite = c("GS1", "GS2", rep("GS3", 5L)),
                        parametre = c("taux_capital", "taux_rente", "taux_rente", "taux_rente", "taux_rente", "age_limite",
                                      "age_limite_etudes"),
                        age_min = c(NA, NA, 0L, 12L, 18L, NA, NA), age_max = c(NA, NA, 11L, 17L, 120L, NA, NA),
                        valeur = c(1.5, 0.20, 0.10, 0.15, 0.20, 18, 26)),
    assures = b2_tab("assures", id_assure = as_, sexe = c("M", "F", "M", "M", "F", "M", "F", "M", "M", "M"),
                     date_naissance = D(c("1960-04-01", "1975-03-03", "1968-09-09", "1965-02-02", "1972-07-07", "1958-08-08",
                                          "1970-03-15", "1963-11-11", "1966-06-06", "1972-12-12")),
                     situation_familiale = c("marie", "veuf", "pacse", NA, "marie", "marie", "pacse", "marie", "marie", "divorce"),
                     nombre_enfants_charge = c(0L, 1L, 0L, NA, 2L, 1L, NA, 0L, 0L, 2L),
                     date_situation_familiale = D(c("2020-01-01", "2020-01-01", "2020-01-01", NA, "2024-06-01", "2015-01-01",
                                                    "2024-01-01", "2020-01-01", "2020-01-01", "2018-01-01"))),
    affiliations = b2_tab("affiliations", id_affiliation = paste0("AF", k), id_assure = as_, id_contrat = "CT1", college = "ensemble",
                          type_affiliation = "cotisant", date_debut = D("2010-01-01"), date_fin = surv, motif_fin = "deces",
                          date_saisie = D("2010-01-05"), date_saisie_fin = decl, salaire_reference = salaire),
    famille = b2_tab("famille", id_membre = fam$id_membre, id_assure = fam$id_assure, lien = fam$lien, sexe = fam$sexe,
                     date_naissance = fam$date_naissance, id_sinistre = fam$id_sinistre, situation = fam$situation,
                     date_saisie = fam$date_saisie),
    sinistres = b2_tab("sinistres", id_sinistre = si_, id_assure = as_, nature_sinistre = "deces", date_survenance = surv,
                       date_declaration = decl, date_instruction = instr, canal_declaration = "beneficiaire", gestionnaire = "interne",
                       date_saisie = decl + 1),
    dossiers = b2_tab("dossiers", id_dossier = dos$id_dossier, id_sinistre = dos$id_sinistre,
                      id_garantie_souscrite = dos$id_garantie_souscrite, date_ouverture = dos$date_ouverture),
    beneficiaires = b2_tab("beneficiaires", id_beneficiaire = paste0("BE", 1:4), id_dossier = c("DC1", "DE2", "DE11", "DE11"),
                           id_membre = c("ME1", "ME2", "ME11A", "ME11B"),
                           qualite = c("conjoint_survivant", "enfant_a_charge", "enfant_a_charge", "enfant_a_charge"),
                           part = c(1, 1, 0.5, 0.5), date_saisie = D(c("2025-12-17", "2025-12-20", "2019-04-03", "2019-04-03"))),
    rentes = b2_tab("rentes", id_rente = ren$id_rente, id_dossier = ren$id_dossier, id_membre = ren$id_membre,
                    date_saisie = ren$date_saisie),
    evenements = b2_tab("evenements", id_evenement = eve$id_evenement, id_sinistre = eve$id_sinistre, id_dossier = eve$id_dossier,
                        id_rente = eve$id_rente, type_evenement = eve$type_evenement, date_effet = eve$date_effet,
                        date_saisie = eve$date_saisie, montant = eve$montant),
    prestations = b2_tab("prestations", id_prestation = paste0("PR", seq_len(nrow(p) + 1L)),
                         id_dossier = c(ren$id_dossier[match(p$id_rente, ren$id_rente)], "DD7"), id_rente = c(p$id_rente, NA),
                         type_prestation = c(rep("arrerage", nrow(p)), "capital"), nature_mouvement = "paiement",
                         date_reglement = c(p$date_reglement, D("2025-09-30")), debut_periode = c(p$debut_periode, NA),
                         fin_periode = c(p$fin_periode, NA), montant = c(p$montant, 61500),
                         date_saisie = c(p$date_reglement, D("2025-09-30"))),
    cotisations = b2_tab("cotisations"))
}

# Déclarations du couple R4 (spécification de B4b, § 6.1) : seuils de b4_declarations_mesure(),
# d03d_mois 24 (QB4b-9) ; hypothèses pour `tous`, dans les deux référentiels (placement par
# référentiel exigé par le bilan ; sans effet de solvabilite_2 en comptes sociaux) : D03a `regle`
# (ME11A), D03d `regle` (AS4, AS6), D13 1 (SI7 ; QB4b-6 (a) : p = 1 en comptes sociaux).
b4_declarations_rentes_02 <- function() {
  h <- function(m, r, v) list(motif = m, referentiel = r, poste = "tous", valeur = v)
  d <- b4_declarations_mesure()
  d$seuils$d03d_mois <- 24L
  hy <- list()
  for (r in c("comptes_sociaux", "solvabilite_2")) {
    hy <- c(hy, list(h("D03a", r, "regle"), h("D03d", r, "regle"), h("D13", r, "1")))
  }
  c(d, list(hypotheses = hy))
}

# Base construite `construite-rentes-03` (couple R5 ; spécification de B4b, § 5 et § 6.2, lignes
# K8, K12 et K13 ; M1139, M1142 à M1144 : construite-rentes-02, figée, plus K8, K12 et K13 ;
# #299) : les tables de construite-rentes-02, inchangées, auxquelles s'ajoutent quatre sinistres
# instruits de CT1, choix de construction dans
# les bornes du § 6.2 (assurés célibataires sans conjoint dans la famille : aucun dossier de rente
# de conjoint attendu, aucun signalement S2b) :
#   K8 (#299, enfant à naître, rente non ouverte, S1) : AS8 décédé le 2025-11-20, instruit le
#      2025-12-01 ; DE8 et RE8 (rente d'éducation non ouverte, saisie le 2025-12-10, sans
#      événement), bénéficiaire ME8, ligne de famille `a_naitre` saisie le 2025-12-01, valable à
#      l'arrêté ; correction saisie le 2026-01-20 (née le 2026-01-14, situation autre), hors de la
#      vue à l'arrêté ;
#   K12 (#299, naissance enregistrée postérieure à l'arrêté, S2a avec famille) : AS12 décédé le
#      2025-10-25, instruit le 2025-11-12 ; DE12, dossier de rente d'éducation sans rente ni
#      bénéficiaire ; ME12, enfant de la famille du sinistre, naissance enregistrée au 2026-01-15
#      (ligne saisie le 2025-11-12, avant l'arrêté). Il couvre la seconde branche de la population
#      du § 5 et la situation S2a, que K8 (S1) ne couvre pas ;
#   K13 (#299, enfant posthume né entre la survenance et l'arrêté, erratum 1.0.7 du § 5, G1 et G2 ;
#      M1144) : deux sinistres instruits. Rentes à constituer (G1) : AS13 décédé le 2025-10-08,
#      instruit le 2025-10-27 ; DE13 et RE13 (rente d'éducation non ouverte, saisie le 2025-11-24,
#      sans événement), bénéficiaire ME13 né le 2025-11-15 (ligne saisie le 2025-11-20) : premier
#      mois dû décembre 2025, terme échu du 2025-12-31. Rentes en service (G2) : AS14 décédé le
#      2025-09-10, instruit le 2025-09-29 ; DE14 et RE14, ouverture_service d'effet 2025-10-01
#      (début du service, antérieur à la naissance ; saisi le 2025-12-01, montant 4 600 =
#      46 000 x 0,10), aucun paiement ; bénéficiaire ME14 né le 2025-11-20 (ligne saisie le
#      2025-11-25) : premier mois dû décembre 2025, arrérage échu du 2025-12-31.
# Dossiers deces DD8, DD12, DD13 et DD14 (sans prestation), comme DD1 à DD4 et DD11 (erratum 1.0.6
# du § 6.2 : sans eux, D10c). Référencée, elle ne change pas en place : une base modifiée prend le numéro
# suivant.
b4_base_construite_rentes_03 <- function() {
  b <- b4_base_construite_rentes_02()
  ajouter <- function(table, ...) b[[table]] <<- rbind(b[[table]], b2_tab(table, ...))
  surv <- D(c("2025-11-20", "2025-10-25", "2025-10-08", "2025-09-10"))
  decl <- D(c("2025-11-24", "2025-10-30", "2025-10-15", "2025-09-18"))
  ajouter("assures", id_assure = c("AS8", "AS12", "AS13", "AS14"), sexe = "M",
          date_naissance = D(c("1985-04-12", "1980-09-30", "1988-02-20", "1983-06-05")),
          situation_familiale = "celibataire", nombre_enfants_charge = 0L, date_situation_familiale = D("2020-01-01"))
  ajouter("affiliations", id_affiliation = c("AF8", "AF12", "AF13", "AF14"), id_assure = c("AS8", "AS12", "AS13", "AS14"),
          id_contrat = "CT1", college = "ensemble", type_affiliation = "cotisant", date_debut = D("2010-01-01"), date_fin = surv,
          motif_fin = "deces", date_saisie = D("2010-01-05"), date_saisie_fin = decl, salaire_reference = c(48000, 52000, 50000, 46000))
  ajouter("sinistres", id_sinistre = c("SI8", "SI12", "SI13", "SI14"), id_assure = c("AS8", "AS12", "AS13", "AS14"),
          nature_sinistre = "deces", date_survenance = surv, date_declaration = decl,
          date_instruction = D(c("2025-12-01", "2025-11-12", "2025-10-27", "2025-09-29")), canal_declaration = "beneficiaire",
          gestionnaire = "interne", date_saisie = decl + 1)
  ajouter("dossiers", id_dossier = c("DE8", "DD8", "DE12", "DD12", "DE13", "DD13", "DE14", "DD14"),
          id_sinistre = c("SI8", "SI8", "SI12", "SI12", "SI13", "SI13", "SI14", "SI14"),
          id_garantie_souscrite = rep(c("GS3", "GS1"), 4L),
          date_ouverture = D(c("2025-12-03", "2025-12-03", "2025-11-14", "2025-11-14", "2025-10-29", "2025-10-29", "2025-09-30",
                               "2025-09-30")))
  ajouter("famille", id_membre = c("ME8", "ME8", "ME12", "ME13", "ME14"), id_assure = c("AS8", "AS8", "AS12", "AS13", "AS14"),
          lien = "enfant", sexe = c("F", "F", "M", "F", "M"),
          date_naissance = D(c(NA, "2026-01-14", "2026-01-15", "2025-11-15", "2025-11-20")),
          id_sinistre = c("SI8", "SI8", "SI12", "SI13", "SI14"), situation = c("a_naitre", "autre", "autre", "autre", "autre"),
          date_saisie = D(c("2025-12-01", "2026-01-20", "2025-11-12", "2025-11-20", "2025-11-25")))
  ajouter("beneficiaires", id_beneficiaire = c("BE5", "BE6", "BE7"), id_dossier = c("DE8", "DE13", "DE14"),
          id_membre = c("ME8", "ME13", "ME14"), qualite = "enfant_a_charge", part = 1, date_saisie = D(c("2025-12-05", "2025-11-21", "2025-11-26")))
  ajouter("rentes", id_rente = c("RE8", "RE13", "RE14"), id_dossier = c("DE8", "DE13", "DE14"), id_membre = c("ME8", "ME13", "ME14"),
          date_saisie = D(c("2025-12-10", "2025-11-24", "2025-11-28")))
  ajouter("evenements", id_evenement = "EV6", id_sinistre = "SI14", id_dossier = "DE14", id_rente = "RE14",
          type_evenement = "ouverture_service", date_effet = D("2025-10-01"), date_saisie = D("2025-12-01"), montant = 4600)
  b
}

# Base construite `construite-rentes-04` (base de test de la branche B4c, sans couple de référence :
# hors de COUPLES_REFERENCE et de BASES_CONSTRUITES ; spécification de B4c, § 6 ; QB4c-7 (a),
# M1165 ; #326) : choix de construction, sans loi vraie ni graine. Extraction au 2026-01-31 (vue à
# l'arrêté 2025-12-31 non totale : versions de visibilité non déterminée possibles), début de
# l'historique au 2016-01-01 ; contrats collectifs :
#   CT1 : GS1 deces, GS2 rente_conjoint viagère (marie_pacs), GS3 rente_education (paliers) ; douze
#      décès SI1 à SI9 et SI16 à SI18 à dossier deces DD1 à DD9 et DD16 à DD18, survenus de 2016 à
#      2025, déclarés dans l'année (développement 0) ou l'année suivante (développement 1) :
#      triangle restreint annuel de lignes non nulles 2016, 2017, 2018 (1), 2019 (1, 2), 2021 (1, 2),
#      2023 (2, 3), 2025 (2) : f0 = 10/7, N̂ 2025 = 6/7 ; deux paires informatives au moins par
#      colonne avant la dernière (écart-type de Mack déterminé) ;
#      dossiers de rente DC1 (GS2, SI1) et DE3 (GS3, SI3), sans rente : sinistres à dossier deces ;
#   CT2 : GS4 deces seul ; trois décès SI10 à SI12 (2024 : développements 0 et 1 ; 2025 :
#      développement 0), dossiers DD10 à DD12 : unités du triangle entier que la restriction retire ;
#   CT3 : GS5 rente_conjoint et GS6 rente_education, sans garantie décès ; dossiers de rente DC13
#      (SI13, 2022), DE14 (SI14, 2024) et DC15 (SI15, 2015, avant la fenêtre), sans rente ni dossier
#      deces (indicateur rentes_sans_garantie_deces).
# Rentes de la fenêtre des trois dernières survenances (2023 à 2025 ; composante cout_moyen
# vap_moyenne_ouverture, spécification de B4c, § 4 ; ajoutées au rang 4, #327, la base étant sans
# couple ni référence : feuille de route, § 1.31, P6.2) ; montants d'ouverture 0,20 x 40 000 et
# paliers 0,10 / 0,15 de 40 000 :
#   rente_conjoint : DC5 (SI5, 2023-02-02) et RC5 en service (ouverture le 2023-03-01, 8 000 ;
#      conjoint ME5, homme né le 1966-03-10) ; DC8 (SI8, 2025-03-03) et RC8 non ouverte, sans
#      événement (conjoint ME8, homme né le 1970-05-20) ; DC6 (SI6, 2023-06-06), sans rente ni
#      famille (dossier sans rente de la fenêtre) ;
#   rente_education : DE7 (SI7, 2023-12-15), RE7A (ME7A, fille née le 2010-02-14, scolarisée,
#      6 000) et RE7B (ME7B, garçon né le 2015-09-01, situation autre, 4 000) en service (ouverture
#      le 2024-01-01) ; DE9 (SI9, 2025-08-08) et RE9 non ouverte (ME9, garçon né le 2008-03-03,
#      scolarisé).
# Rentes en service payées par trimestre échu jusqu'au 2025-09-30 (deux derniers termes) ; aucune
# cotisation. Sans couple, elle est complétée en place au rang 4 (#327) ; une base de couple ne
# change jamais en place.
b4_base_construite_rentes_04 <- function() {
  k <- 1:18
  as_ <- paste0("AS", k)
  si_ <- paste0("SI", k)
  ct <- c(rep("CT1", 9L), rep("CT2", 3L), rep("CT3", 3L), rep("CT1", 3L))
  surv <- D(c("2019-03-10", "2019-11-20", "2021-05-05", "2021-12-10", "2023-02-02", "2023-06-06", "2023-12-15", "2025-03-03",
              "2025-08-08", "2024-04-04", "2024-12-01", "2025-06-06", "2022-05-05", "2024-07-07", "2015-02-02", "2016-04-04",
              "2017-05-05", "2018-06-06"))
  decl <- D(c("2019-04-01", "2020-01-15", "2021-06-01", "2022-01-20", "2023-03-01", "2023-07-01", "2024-01-10", "2025-04-01",
              "2025-09-01", "2024-05-01", "2025-01-10", "2025-07-01", "2022-06-01", "2024-08-01", "2015-03-01", "2016-05-02",
              "2017-06-01", "2018-07-02"))
  dd <- c(1:12, 16:18)
  dos <- data.frame(id_dossier = c(paste0("DD", dd), "DC1", "DE3", "DC13", "DE14", "DC15", "DC5", "DC6", "DC8", "DE7", "DE9"),
                    id_sinistre = c(si_[dd], "SI1", "SI3", "SI13", "SI14", "SI15", "SI5", "SI6", "SI8", "SI7", "SI9"),
                    id_garantie_souscrite = c(rep("GS1", 9L), rep("GS4", 3L), rep("GS1", 3L), "GS2", "GS3", "GS5", "GS6", "GS5",
                                              "GS2", "GS2", "GS2", "GS3", "GS3"),
                    stringsAsFactors = FALSE)
  dos$date_ouverture <- decl[match(dos$id_sinistre, si_)] + 5
  # rentes de la fenêtre : (rente, dossier, membre, saisie) ; famille : (membre, assuré, sinistre,
  # lien, sexe, naissance, situation)
  ren <- data.frame(id_rente = c("RC5", "RC8", "RE7A", "RE7B", "RE9"), id_dossier = c("DC5", "DC8", "DE7", "DE7", "DE9"),
                    id_membre = c("ME5", "ME8", "ME7A", "ME7B", "ME9"),
                    date_saisie = D(c("2023-03-10", "2025-04-20", "2024-01-20", "2024-01-20", "2025-09-20")), stringsAsFactors = FALSE)
  fam <- data.frame(id_membre = ren$id_membre, id_assure = c("AS5", "AS8", "AS7", "AS7", "AS9"),
                    id_sinistre = c("SI5", "SI8", "SI7", "SI7", "SI9"), lien = c("conjoint", "conjoint", "enfant", "enfant", "enfant"),
                    sexe = c("M", "M", "F", "M", "M"), date_naissance = D(c("1966-03-10", "1970-05-20", "2010-02-14", "2015-09-01",
                                                                           "2008-03-03")),
                    situation = c(NA, NA, "scolarise", "autre", "scolarise"), stringsAsFactors = FALSE)
  fam$date_saisie <- dos$date_ouverture[match(ren$id_dossier, dos$id_dossier)]
  eve <- data.frame(id_evenement = paste0("EV", 1:3), id_rente = c("RC5", "RE7A", "RE7B"),
                    date_effet = D(c("2023-03-01", "2024-01-01", "2024-01-01")), date_saisie = D(c("2023-03-10", "2024-01-20", "2024-01-20")),
                    montant = c(8000, 6000, 4000), stringsAsFactors = FALSE)
  eve$id_dossier <- ren$id_dossier[match(eve$id_rente, ren$id_rente)]
  eve$id_sinistre <- dos$id_sinistre[match(eve$id_dossier, dos$id_dossier)]
  pr <- data.frame(id_rente = rep(eve$id_rente, each = 2L), debut_periode = D(rep(c("2025-04-01", "2025-07-01"), 3L)),
                   fin_periode = D(rep(c("2025-06-30", "2025-09-30"), 3L)), date_reglement = D(rep(c("2025-07-10", "2025-10-10"), 3L)),
                   montant = rep(eve$montant / 4, each = 2L), stringsAsFactors = FALSE)
  gs_ct <- c("CT1", "CT1", "CT1", "CT2", "CT3", "CT3")
  code <- c("deces", "rente_conjoint", "rente_education", "deces", "rente_conjoint", "rente_education")
  rc <- code == "rente_conjoint"
  re <- code == "rente_education"
  dc <- code == "deces"
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2016-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = c("AD1", "AD2", "AD3")),
    contrats = b2_tab("contrats", id_contrat = c("CT1", "CT2", "CT3"), nature_contrat = "collectif_obligatoire",
                      id_adherent = c("AD1", "AD2", "AD3"), date_effet = D("2010-01-01"), mois_echeance = 1L, jour_echeance = 1L,
                      preavis_mois = 2L, tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D("2010-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = paste0("GS", 1:6), id_contrat = gs_ct,
                                  code_garantie = code, college = "ensemble", date_effet = D("2010-01-01"),
                                  type_assiette = "salaire_reference", type_rente_conjoint = ifelse(rc, "viagere", NA),
                                  periodicite_prestation = ifelse(dc, NA, "trimestrielle"), terme_prestation = ifelse(dc, NA, "echu"),
                                  periodicite_cotisation = "annuelle", taux_technique_tarif = ifelse(dc, NA, 0.0125),
                                  conjoint_vise = ifelse(rc, "marie_pacs", NA), non_remariage = ifelse(rc, FALSE, NA),
                                  prolongation_handicap = ifelse(re, TRUE, NA), option_iad = ifelse(dc, FALSE, NA),
                                  clause_type_beneficiaire = ifelse(dc, "conjoint_enfants_heritiers", NA),
                                  maintien_deces = ifelse(dc, FALSE, NA)),
    parametres = b2_tab("parametres", id_garantie_souscrite = c("GS1", "GS4", "GS2", "GS5", rep("GS3", 5L), rep("GS6", 5L)),
                        parametre = c("taux_capital", "taux_capital", "taux_rente", "taux_rente",
                                      rep(c("taux_rente", "taux_rente", "taux_rente", "age_limite", "age_limite_etudes"), 2L)),
                        age_min = c(NA, NA, NA, NA, rep(c(0L, 12L, 18L, NA, NA), 2L)),
                        age_max = c(NA, NA, NA, NA, rep(c(11L, 17L, 120L, NA, NA), 2L)),
                        valeur = c(1.5, 1.5, 0.20, 0.20, rep(c(0.10, 0.15, 0.20, 18, 26), 2L))),
    assures = b2_tab("assures", id_assure = as_, sexe = rep(c("M", "F", "M"), 6L),
                     date_naissance = D("1965-01-01") + 100 * (k - 1L), situation_familiale = "marie",
                     nombre_enfants_charge = 1L, date_situation_familiale = D("2014-01-01")),
    affiliations = b2_tab("affiliations", id_affiliation = paste0("AF", k), id_assure = as_, id_contrat = ct, college = "ensemble",
                          type_affiliation = "cotisant", date_debut = D("2010-01-01"), date_fin = surv, motif_fin = "deces",
                          date_saisie = D("2010-01-05"), date_saisie_fin = decl, salaire_reference = 40000),
    famille = b2_tab("famille", id_membre = fam$id_membre, id_assure = fam$id_assure, lien = fam$lien, sexe = fam$sexe,
                     date_naissance = fam$date_naissance, id_sinistre = fam$id_sinistre, situation = fam$situation,
                     date_saisie = fam$date_saisie),
    sinistres = b2_tab("sinistres", id_sinistre = si_, id_assure = as_, nature_sinistre = "deces", date_survenance = surv,
                       date_declaration = decl, date_instruction = decl + 10, canal_declaration = "beneficiaire",
                       gestionnaire = "interne", date_saisie = decl + 1),
    dossiers = b2_tab("dossiers", id_dossier = dos$id_dossier, id_sinistre = dos$id_sinistre,
                      id_garantie_souscrite = dos$id_garantie_souscrite, date_ouverture = dos$date_ouverture),
    beneficiaires = b2_tab("beneficiaires", id_beneficiaire = paste0("BE", seq_len(nrow(ren))), id_dossier = ren$id_dossier,
                           id_membre = ren$id_membre, qualite = ifelse(startsWith(ren$id_rente, "RC"), "conjoint_survivant",
                                                                       "enfant_a_charge"),
                           part = c(1, 1, 0.5, 0.5, 1), date_saisie = fam$date_saisie),
    rentes = b2_tab("rentes", id_rente = ren$id_rente, id_dossier = ren$id_dossier, id_membre = ren$id_membre,
                    date_saisie = ren$date_saisie),
    evenements = b2_tab("evenements", id_evenement = eve$id_evenement, id_sinistre = eve$id_sinistre, id_dossier = eve$id_dossier,
                        id_rente = eve$id_rente, type_evenement = "ouverture_service", date_effet = eve$date_effet,
                        date_saisie = eve$date_saisie, montant = eve$montant),
    prestations = b2_tab("prestations", id_prestation = paste0("PR", seq_len(nrow(pr))),
                         id_dossier = ren$id_dossier[match(pr$id_rente, ren$id_rente)], id_rente = pr$id_rente,
                         type_prestation = "arrerage", nature_mouvement = "paiement", date_reglement = pr$date_reglement,
                         debut_periode = pr$debut_periode, fin_periode = pr$fin_periode, montant = pr$montant,
                         date_saisie = pr$date_reglement),
    cotisations = b2_tab("cotisations"))
}
