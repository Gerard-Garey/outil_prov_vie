# Base, tables et plan des tests de la branche B5f (rentes d'invalidité à constituer ;
# spécification de B5f, docs/specifications/b5f-invalidite-a-constituer-v1.md, § 4.13, § 5.2, § 5.3
# et § 5.5 ; #392). Sourcé par tests/references.R et par les tests unitaires (le package est
# chargé ; `racine` est défini). Aucune donnée réelle : base construite à la main, sans loi vraie ni
# graine. Réemploie b2_tab() (tests/b2_bases.R) et les lois, les tables et le plan du couple I5
# (tests/b5b_bases.R).

source(file.path(racine, "tests", "b5b_bases.R"))

# Base construite `construite-invalidite-02` (spécification de B5f, § 5.2 et § 5.3 ; M1332),
# arrêté 2025-12-31 : extraction au 2026-01-31, début de l'historique au 2000-01-01,
# institution_prevoyance ; adhérent unique AD1 ; contrats collectif_obligatoire CT1 et CT2 (effet
# 2000-01-01, en cours), collège `ensemble` : GS1 invalidite de CT1 (taux_rente cat1 0,3, cat2 0,5,
# cat3 0,6, age_fin_service 62 ; forfaitaire, mensuelle, échu), GS2 invalidite de CT2 (paramètres de
# GS1, sous deduction_securite_sociale). Un cas par assuré (identifiants suffixés du numéro du cas :
# assurés ASFk, affiliations AFFk, sinistres SFk, dossiers DFk, rentes RFk), sexe M, affilié un an
# avant la survenance sans fin, salaire_reference 36 500 ; un sinistre arret_travail (cause maladie)
# par cas, entree_incapacite à la survenance puis passage_invalidite (catégorie du cas) un an après ;
# un dossier invalidite ouvert le lendemain du passage ; événements saisis le lendemain de
# l'ouverture :
#   F1 : CT1, cat2, né le 1980-02-02, passage 2025-10-01, dossier sans rente (copie de N11) ;
#   F2 : CT1, cat1, né le 1975-05-10, passage 2023-06-15, rente RF2 saisie à l'ouverture du dossier
#        (2023-06-16), sans ouverture_service (S1) ;
#   F3 : CT1, cat1, né le 1970-09-12, passage 2024-03-01, changement_categorie cat3 le 2025-06-01
#        (saisi deux jours après), dossier sans rente ;
#   F4 : CT1, catégorie manquante au passage (D03e sous H : cat2), né le 1985-01-20, passage
#        2025-11-15, dossier sans rente ;
#   F5 : CT2 (déduction de la sécurité sociale), cat2, né le 1978-07-01, passage 2025-07-01, dossier
#        sans rente ;
#   F6 : CT1, cat2, né le 1964-08-20, passage 2024-09-01 (60 ans), dossier sans rente ;
#   F7 : CT1, cat2, né le 1999-04-10, passage 2025-03-01 (25 ans), dossier sans rente ;
#   F8 : CT1, cat2, naissance manquante (D03a sous H, age_entree_d03a 45), passage 2025-12-01,
#        dossier sans rente ;
#   F9 : copie de N1 (CT1, cat2, né le 1975-05-10, passage 2020-06-15, rente RF9 ouverte au passage
#        à 18 250 €/an, payée jusqu'au 2025-11-30) ;
#   F10 : CT1, cat2, né le 1972-02-14, passage 2025-03-01, sortie reprise_travail le 2025-09-30
#         (saisie le lendemain, justificatif certificat_medical : aucune détection D06), dossier sans
#         rente ni événement propre.
# Les valeurs que le § 5.3 ne fixe pas sont des choix de construction, ceux de construite-
# invalidite-01 (tests/b5b_bases.R : dates de déclaration, d'instruction et de saisie du sinistre,
# date de saisie de l'affiliation, montant du paiement de F9) ; saisie du changement_categorie de
# F3 et de la sortie de F10 : choix de construction.
b5f_base_construite_invalidite_02 <- function() {
  b <- b5f_base_invalidite_vide()
  cas <- data.frame(
    k = c("1", "2", "3", "4", "5", "6", "7", "8", "9", "10"),
    naissance = D(c("1980-02-02", "1975-05-10", "1970-09-12", "1985-01-20", "1978-07-01", "1964-08-20", "1999-04-10", NA,
                    "1975-05-10", "1972-02-14")),
    passage = D(c("2025-10-01", "2023-06-15", "2024-03-01", "2025-11-15", "2025-07-01", "2024-09-01", "2025-03-01", "2025-12-01",
                  "2020-06-15", "2025-03-01")),
    categorie = c("cat2", "cat1", "cat1", NA, "cat2", "cat2", "cat2", "cat2", "cat2", "cat2"),
    gs = c("GS1", "GS1", "GS1", "GS1", "GS2", "GS1", "GS1", "GS1", "GS1", "GS1"),
    rente = c("aucune", "non_ouverte", "aucune", "aucune", "aucune", "aucune", "aucune", "aucune", "service", "aucune"),
    stringsAsFactors = FALSE)
  for (i in seq_len(nrow(cas))) {
    b <- b5f_ajouter_cas(b, cas$k[i], cas$naissance[i], cas$passage[i], cas$categorie[i], cas$gs[i], cas$rente[i],
                         montant = if (cas$rente[i] == "service") 18250 else NA_real_,
                         paye = if (cas$rente[i] == "service") D("2025-11-30") else D(NA))
  }
  sortie <- b5b_ev("EVF10S", "SF10", NA, NA, "sortie", "2025-09-30", "2025-10-01", motif = "reprise_travail")
  sortie$justificatif <- "certificat_medical"
  b$evenements <- rbind(b$evenements,
    b5b_ev("EVF3C", "SF3", NA, NA, "changement_categorie", "2025-06-01", "2025-06-03", categorie = "cat3"), sortie)
  b
}

# Socle de construite-invalidite-02 : extraction, adhérent, contrats collectifs CT1 et CT2,
# garanties souscrites GS1 (forfaitaire) et GS2 (deduction_securite_sociale) et leurs paramètres ;
# tables des cas vides.
b5f_base_invalidite_vide <- function() {
  gs <- c("GS1", "GS2")
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2000-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = c("CT1", "CT2"), nature_contrat = "collectif_obligatoire", id_adherent = "AD1",
                      date_effet = D("2000-01-01"), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                      tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D("2000-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = gs, id_contrat = c("CT1", "CT2"),
                                  code_garantie = "invalidite", college = "ensemble", date_effet = D("2000-01-01"),
                                  type_assiette = "salaire_reference",
                                  regle_complement = c("forfaitaire", "deduction_securite_sociale"),
                                  periodicite_prestation = "mensuelle", terme_prestation = "echu", periodicite_cotisation = "annuelle"),
    parametres = b2_tab("parametres", id_garantie_souscrite = rep(gs, each = 4L),
                        parametre = rep(c("taux_rente", "taux_rente", "taux_rente", "age_fin_service"), 2L),
                        categorie_invalidite = rep(c("cat1", "cat2", "cat3", NA), 2L), valeur = rep(c(0.3, 0.5, 0.6, 62), 2L)),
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

# Ajoute le cas `k` à la base `b` (règle de b5b_ajouter_cas(), identifiants de B5f) : assuré ASFk
# (sexe M, naissance `naissance`), affiliation AFFk au contrat de `gs` un an avant la survenance,
# sinistre SFk (survenance un an avant `passage`), entree_incapacite à la survenance et
# passage_invalidite (catégorie `categorie`, NA : manquante) à `passage`, dossier DFk de `gs` ouvert
# le lendemain du passage ; `rente` : `aucune` (S2a), `non_ouverte` (rente RFk saisie à l'ouverture
# du dossier, sans événement : S1) ou `service` (rente RFk ouverte au passage au montant annuel
# `montant`, paiement d'arrérage du premier jour du mois de `paye` à `paye`, réglé ce jour-là).
b5f_ajouter_cas <- function(b, k, naissance, passage, categorie, gs, rente, montant = NA_real_, paye = D(NA)) {
  ct <- b$garanties_souscrites$id_contrat[b$garanties_souscrites$id_garantie_souscrite == gs]
  surv <- as.Date(b2_ns$ajouter_mois(as.numeric(passage), -12L))
  debut_af <- as.Date(b2_ns$ajouter_mois(as.numeric(surv), -12L))
  as_ <- paste0("ASF", k)
  sin <- paste0("SF", k)
  dos <- paste0("DF", k)
  ren <- paste0("RF", k)
  ajouter <- function(t, x) b[[t]] <<- rbind(b[[t]], x)
  ajouter("assures", b2_tab("assures", id_assure = as_, sexe = "M", date_naissance = naissance))
  ajouter("affiliations", b2_tab("affiliations", id_affiliation = paste0("AFF", k), id_assure = as_, id_contrat = ct,
                                 college = "ensemble", type_affiliation = "cotisant", date_debut = debut_af,
                                 date_saisie = debut_af + 4, salaire_reference = 36500))
  ajouter("sinistres", b2_tab("sinistres", id_sinistre = sin, id_assure = as_, nature_sinistre = "arret_travail",
                              date_survenance = surv, date_declaration = surv + 4, date_instruction = surv + 5,
                              canal_declaration = "assure", cause = "maladie", gestionnaire = "interne", date_saisie = surv + 5))
  d0 <- passage + 1
  ajouter("dossiers", b2_tab("dossiers", id_dossier = dos, id_sinistre = sin, id_garantie_souscrite = gs, date_ouverture = d0))
  ajouter("evenements", rbind(b5b_ev(paste0("EVF", k, "A"), sin, NA, NA, "entree_incapacite", format(surv), format(surv + 5)),
                              b5b_ev(paste0("EVF", k, "B"), sin, NA, NA, "passage_invalidite", format(passage), format(d0 + 1),
                                     categorie = categorie)))
  if (rente != "aucune") ajouter("rentes", b2_tab("rentes", id_rente = ren, id_dossier = dos, date_saisie = d0))
  if (rente == "service") {
    ajouter("evenements", b5b_ev(paste0("EVF", k, "O"), sin, dos, ren, "ouverture_service", format(passage), format(d0 + 1),
                                 montant = montant))
    debut <- as.Date(format(paye, "%Y-%m-01"))
    ajouter("prestations", b2_tab("prestations", id_prestation = paste0("PF", k), id_dossier = dos, id_rente = ren,
                                  type_prestation = "arrerage", nature_mouvement = "paiement", date_reglement = paye,
                                  debut_periode = debut, fin_periode = paye,
                                  montant = round(montant * as.numeric(paye - debut + 1) / 365, 2), date_saisie = paye))
  }
  b
}

# Tables du couple I7 : celles de I5 (loi de maintien fictive de B5b, série TME fictive de B4 ;
# spécification de B5f, § 4.13).
b5f_tables_invalidite_02 <- function() b5b_tables_invalidite("construite-invalidite-01")

# Déclarations du couple I7 : celles de I5 (D03a sous H `regle`, F8 ; seuils), plus D03e sous H
# (`cat2`, F4) pour les deux référentiels (spécification de B5f, § 5.5).
b5f_declarations_construite <- function() {
  d <- b5b_declarations_construite()
  h <- function(r) list(motif = "D03e", referentiel = r, poste = "tous", valeur = "cat2")
  d$hypotheses <- c(d$hypotheses, list(h("comptes_sociaux"), h("solvabilite_2")))
  d
}

# Plan `invalidite_constituer_construite` du couple I7 (spécification de B5f, § 4.13 et § 5.5) : plan
# `invalidite_construite` de I5 (b5b_plan_invalidite(), poste rentes_a_constituer compris), aux
# déclarations de b5f_declarations_construite(), plus part_securite_sociale_invalidite 0,3 au poste
# rentes_a_constituer (F5) ; échéanciers `echeanciers`.
b5f_plan_invalidite_constituer <- function(arrete, tables, echeanciers = "aucun") {
  p <- b5b_plan_invalidite("invalidite_construite", arrete, tables, b5f_declarations_construite(), echeanciers)
  p$postes$invalidite$rentes_a_constituer$parametres$part_securite_sociale_invalidite <- 0.3
  p
}
