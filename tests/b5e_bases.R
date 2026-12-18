# Base des tests de la branche B5e (provision d'invalidité en attente ; spécification de B5e,
# docs/specifications/b5e-invalidite-attente-v1.md, § 5.16 et § 5.16 bis ; #391). Sourcé par
# tests/references.R et par les tests unitaires (le package est chargé ; `racine` est défini).
# Aucune donnée réelle : base construite à la main, sans loi vraie ni graine. Réemploie b2_tab()
# (tests/b2_bases.R) : colonnes du dictionnaire dans leur ordre, NA hors des valeurs données.

source(file.path(racine, "tests", "b5_bases.R"))

# Base construite `construite-attente-01` (spécification de B5e, § 5.16 bis, version 0.1.2 ; M1285,
# M1299), arrêté 2025-12-31 : extraction au 2026-01-31, début de l'historique au 2016-01-01 ;
# adhérent unique AD1 ; contrats collectif_obligatoire CT1 et CT2 (effet 2015-01-01, en cours),
# collège `ensemble` : GS1 incapacite de CT1 (franchise_jours 30, taux_indemnite 0,7,
# duree_max_jours 1 095, delai_rechute_jours 60, age_fin_service 62 ; continue, forfaitaire,
# mensuelle, échu), GS2 invalidite de CT1 (taux_rente cat1 0,3, cat2 0,5, sans ligne cat3,
# age_fin_service 62 ; forfaitaire, mensuelle, échu), GS3 incapacite de CT2 (paramètres de GS1).
# Un assuré par cas (identifiants suffixés du numéro du cas : assurés ASAk, affiliations AFAk,
# sinistres SIAk, dossiers DIAk), affilié au 2015-01-01 sans fin, salaire_reference 36 500 ; un
# sinistre arret_travail (cause maladie) par cas, entree_incapacite à la survenance, un dossier
# incapacite ; ouverture_service au lendemain de la franchise à 70,00 €/j (36 500 x 0,7 / 365) :
#   A1 : CT1, né le 1980-03-12, survenance 2025-05-16, service 2025-06-15 ;
#   A2 : CT1, né le 1985-09-20, survenance 2025-12-15, sans service (S2 en franchise) ;
#   A3 : CT1, né le 1972-08-05, survenance 2023-01-20, service 2023-02-19 ;
#   A4 : CT1, né le 1967-03-10, survenance 2025-04-01, service 2025-05-01 ;
#   A5 : CT1, né le 1966-02-10, survenance 2025-09-01, service 2025-10-01 ;
#   A6 : CT2, né le 1983-04-18, survenance 2025-09-10, service 2025-10-10 ;
#   A7 : CT1, né le 1978-10-25, survenance 2025-03-01, service 2025-03-31, sortie reprise_travail
#        (certificat_medical) et fin du service le 2025-06-30, rechute le 2025-07-20 et nouvelle
#        ouverture du service ce jour ;
#   A8 : CT1, né le 2005-06-15 (20 ans à l'arrêt, M1299), survenance 2025-10-20, service 2025-11-19 ;
#   prestations : un paiement d'indemnités journalières par dossier en service, de la plus tardive
#   du 2025-11-01 et de l'ouverture du service au 2025-11-30, réglé et saisi cinq jours après.
# Choix de construction (dans la lettre du § 5.16 bis, qui ne les fixe pas ; sans effet sur les
# valeurs du poste invalidite_en_attente, qui ne lit que la population, la date d'entrée, la
# naissance, l'assiette et la garantie liée) : sinistre déclaré quatre jours après la survenance,
# instruit et saisi le lendemain de la déclaration ; dossier ouvert deux jours après la
# déclaration ; chaque événement saisi six jours après sa date d'effet, au plus tôt le jour de
# saisie du sinistre et de l'ouverture du dossier (aucune ligne fille saisie avant sa parente :
# aucun D02b) ; sexe M. A8, 9 ans au début de son affiliation, est sous le seuil D02c des plans de
# référence (assures_affiliation 16) : la déclaration du couple conserve D02c
# (b5e_declarations_construite()).
b5e_base_construite_attente_01 <- function() {
  cas <- c("1", "2", "3", "4", "5", "6", "7", "8")
  as_ <- paste0("ASA", cas)
  sin <- paste0("SIA", cas)
  dos <- paste0("DIA", cas)
  surv <- D(c("2025-05-16", "2025-12-15", "2023-01-20", "2025-04-01", "2025-09-01", "2025-09-10", "2025-03-01", "2025-10-20"))
  naissance <- D(c("1980-03-12", "1985-09-20", "1972-08-05", "1967-03-10", "1966-02-10", "1983-04-18", "1978-10-25", "2005-06-15"))
  contrat <- ifelse(cas == "6", "CT2", "CT1")
  decl <- surv + 4
  service <- surv + 30
  # événements EVA1 à EVA20 (EVA4 absent : A2 sans service) : (sinistre, dossier, type, effet, montant, motif,
  # justificatif), saisis six jours après leur effet
  ev <- function(id, sinistre, dossier, type, effet, montant = NA_real_, motif = NA_character_, justificatif = NA_character_) {
    b2_tab("evenements", id_evenement = paste0("EVA", id), id_sinistre = sinistre, id_dossier = dossier, type_evenement = type,
           date_effet = D(effet), date_saisie = D(effet) + 6, montant = montant, motif = motif, justificatif = justificatif)
  }
  en_service <- cas != "2"
  eve <- do.call(rbind, c(
    lapply(seq_along(cas), function(i) ev(2L * i - 1L, sin[i], NA, "entree_incapacite", format(surv[i]))),
    lapply(which(en_service), function(i) ev(2L * i, sin[i], dos[i], "ouverture_service", format(service[i]), 70)),
    list(ev(17, "SIA7", NA, "sortie", "2025-06-30", motif = "reprise_travail", justificatif = "certificat_medical"),
         ev(18, "SIA7", "DIA7", "fin_service", "2025-06-30", motif = "reprise_travail"),
         ev(19, "SIA7", NA, "rechute", "2025-07-20"),
         ev(20, "SIA7", "DIA7", "ouverture_service", "2025-07-20", 70))))
  eve <- eve[order(as.integer(sub("^EVA", "", eve$id_evenement))), , drop = FALSE]
  rownames(eve) <- NULL
  debut_pr <- pmax(service[en_service], D("2025-11-01"))
  fin_pr <- D("2025-11-30")
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2016-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = c("CT1", "CT2"), nature_contrat = "collectif_obligatoire", id_adherent = "AD1",
                      date_effet = D("2015-01-01"), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                      tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D("2015-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = c("GS1", "GS2", "GS3"),
                                  id_contrat = c("CT1", "CT1", "CT2"), code_garantie = c("incapacite", "invalidite", "incapacite"),
                                  college = "ensemble", date_effet = D("2015-01-01"), type_assiette = "salaire_reference",
                                  type_franchise = c("continue", NA, "continue"), regle_complement = "forfaitaire",
                                  periodicite_prestation = "mensuelle", terme_prestation = "echu", periodicite_cotisation = "annuelle"),
    parametres = b2_tab("parametres",
                        id_garantie_souscrite = c(rep("GS1", 5L), rep("GS2", 3L), rep("GS3", 5L)),
                        parametre = c("franchise_jours", "taux_indemnite", "duree_max_jours", "delai_rechute_jours", "age_fin_service",
                                      "taux_rente", "taux_rente", "age_fin_service",
                                      "franchise_jours", "taux_indemnite", "duree_max_jours", "delai_rechute_jours", "age_fin_service"),
                        categorie_invalidite = c(rep(NA, 5L), "cat1", "cat2", rep(NA, 6L)),
                        valeur = c(30, 0.7, 1095, 60, 62, 0.3, 0.5, 62, 30, 0.7, 1095, 60, 62)),
    assures = b2_tab("assures", id_assure = as_, sexe = "M", date_naissance = naissance),
    affiliations = b2_tab("affiliations", id_affiliation = paste0("AFA", cas), id_assure = as_, id_contrat = contrat,
                          college = "ensemble", type_affiliation = "cotisant", date_debut = D("2015-01-01"),
                          date_saisie = D("2015-01-05"), salaire_reference = 36500),
    famille = b2_tab("famille"),
    sinistres = b2_tab("sinistres", id_sinistre = sin, id_assure = as_, nature_sinistre = "arret_travail", date_survenance = surv,
                       date_declaration = decl, date_instruction = decl + 1, canal_declaration = "assure", cause = "maladie",
                       gestionnaire = "interne", date_saisie = decl + 1),
    dossiers = b2_tab("dossiers", id_dossier = dos, id_sinistre = sin, id_garantie_souscrite = ifelse(cas == "6", "GS3", "GS1"),
                      date_ouverture = decl + 2),
    beneficiaires = b2_tab("beneficiaires"),
    rentes = b2_tab("rentes"),
    evenements = eve,
    prestations = b2_tab("prestations", id_prestation = paste0("PRA", cas[en_service]), id_dossier = dos[en_service],
                         type_prestation = "indemnite_journaliere", nature_mouvement = "paiement", date_reglement = fin_pr + 5,
                         debut_periode = debut_pr, fin_periode = fin_pr, montant = 70 * as.numeric(fin_pr - debut_pr + 1),
                         date_saisie = fin_pr + 5),
    cotisations = b2_tab("cotisations"))
}

# Déclarations du couple I6 (construite-attente-01), mesurées comme requises par le bilan : D02c
# conservée pour toutes les familles (A8 : 9 ans au début de son affiliation, sous le seuil
# assures_affiliation 16 ; la ligne d'affiliation porte l'assiette du poste), seuils D02c des plans
# de référence et d07b_mois = 6.
b5e_declarations_construite <- function() {
  ex <- function(m, f, a) list(motif = m, famille = f, action = a)
  list(exclusions = lapply(b2_ns$FAMILLES_CALCUL, function(f) ex("D02c", f, "conserver")),
       hypotheses = list(),
       seuils = list(d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
                     d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110),
                     d07b_mois = 6L))
}
