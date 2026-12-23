# Base, lois et plans des tests de la branche B5c (maintien de la garantie décès pendant l'arrêt de
# travail ; spécification de B5c, docs/specifications/b5c-maintien-garantie-deces-v1.md, § 11.1 et
# § 11.2, #166 ; plans de G1 et G2, § 11.3, #414). Sourcé par les tests et par tests/references.R (le
# package est chargé ; `racine` est défini). Aucune donnée réelle : base construite à la main, sans loi vraie ni graine. Réemploie b2_tab() (tests/b2_bases.R) :
# colonnes du dictionnaire dans leur ordre, NA hors des valeurs données.

source(file.path(racine, "tests", "b2_bases.R"))

# Base construite `construite-maintien-01` (spécification de B5c, § 11.1 et § 11.2 ; M1378), arrêté
# 2025-12-31 : extraction au 2026-01-31, début de l'historique au 2015-01-01, institution_prevoyance ;
# adhérent unique AD1 ; contrats collectif_obligatoire CT1 à CT5 (effet 2015-01-01), collège
# `ensemble`. Garanties deces : GD1, GD2 et GD5 (clause maintien_deces TRUE, taux technique du tarif
# 0,01, taux_capital 2, majorations conjoint 0,5 et enfant 0,25, age_fin_garantie 67 ; 60 pour GD5),
# GD3 (clause TRUE, tarif manquant : D03h, forfait 80 000, fin 65), GD4 (clause FALSE) ; incapacite et
# invalidite de CT1, CT2, CT4 et CT5 (GIk, GVk ; fin de service 62), rente_conjoint de CT2 (GC2) ;
# CT2 résilié le 2025-06-30 ; une cotisation de 12 000 sur GD1 du 2025-07-01 au 2026-06-30.
# Un assuré AKk (sexe M) par cas :
#   K1 : CT1, incapacité, chemin complet ;
#   K2 : CT1, invalidité en cours ;
#   K3 : CT2, incapacité, contrat résilié ;
#   K4 : CT3, incapacité sans dossier (arrêt assuré ailleurs, enregistré avec son événement d'entrée) ;
#   K5 : CT1, deux arrêts (SK5A en invalidité, SK5B en incapacité), un capital ;
#   K6 : CT1, incapacité pendant la portabilité (affiliations AF6A puis AF6B) ;
#   K7 : CT4, incapacité, clause FALSE ;
#   K8 : CT1, invalidité, terme atteint ;
#   K9 : CT5, invalidité, age_fin_garantie avant le terme ;
#   K10 : CT1, arrêt terminé par le décès du 2025-11-20 (SK10, puis SK10D et son dossier deces) ;
#   K11 : CT1, incapacité, passages à 61 ans.
# Que le § 11 ne fixe pas (choix de construction de l'annexe de la spécification) : catégories
# d'invalidité, dates de déclaration, d'instruction, de saisie et d'ouverture, paramètres des garanties
# d'arrêt et de conjoint, salaire de K4 (25 000, sans effet sur un forfait) ; ni rente ni prestation.
b5c_base_construite_maintien_01 <- function() {
  ev <- function(id, sin, type, effet, saisie = D(effet) + 6, motif = NA, just = NA, cat = NA) {
    b2_tab("evenements", id_evenement = id, id_sinistre = sin, type_evenement = type, date_effet = D(effet), date_saisie = D(saisie),
           motif = motif, justificatif = just, categorie_invalidite = cat)
  }
  ct <- c("CT1", "CT2", "CT3", "CT4", "CT5")
  gs <- data.frame(id = c("GD1", "GI1", "GV1", "GD2", "GI2", "GV2", "GC2", "GD3", "GD4", "GI4", "GV4", "GD5", "GI5", "GV5"),
                   ct = c("CT1", "CT1", "CT1", "CT2", "CT2", "CT2", "CT2", "CT3", "CT4", "CT4", "CT4", "CT5", "CT5", "CT5"),
                   stringsAsFactors = FALSE)
  gs$code <- c(D = "deces", I = "incapacite", V = "invalidite", C = "rente_conjoint")[substr(gs$id, 2, 2)]
  d <- gs$code == "deces"; i <- gs$code == "incapacite"; v <- gs$code == "invalidite"; k <- gs$code == "rente_conjoint"
  par <- do.call(rbind, lapply(seq_len(nrow(gs)), function(j) {
    x <- switch(gs$code[j],
      deces = if (gs$id[j] == "GD3") list(c("capital_forfaitaire", "age_fin_garantie"), NA, c(80000, 65)) else
        list(c("taux_capital", "majoration_conjoint", "majoration_enfant", "age_fin_garantie"), NA,
             c(2, 0.5, 0.25, if (gs$id[j] == "GD5") 60 else 67)),
      incapacite = list(c("franchise_jours", "taux_indemnite", "duree_max_jours", "delai_rechute_jours", "age_fin_service"), NA,
                        c(30, 0.7, 1095, 60, 62)),
      invalidite = list(c("taux_rente", "taux_rente", "taux_rente", "age_fin_service"), c("cat1", "cat2", "cat3", NA), c(0.3, 0.5, 0.5, 62)),
      rente_conjoint = list("taux_rente", NA, 0.1))
    b2_tab("parametres", id_garantie_souscrite = gs$id[j], parametre = x[[1L]], categorie_invalidite = rep_len(as.character(x[[2L]]), length(x[[1L]])), valeur = x[[3L]])
  }))
  as_ <- paste0("AK", 1:11)
  nai <- D(c("1980-03-12", "1972-08-05", "1967-03-10", "1975-10-20", "1978-10-25", "1990-06-15", "1983-04-18", "1963-06-30",
             "1968-04-12", "1970-01-15", "1966-02-10"))
  # sinistres : identifiant, assuré, nature, survenance, passage en invalidité et catégorie, contrat des dossiers
  s <- data.frame(id = c("SK1", "SK2", "SK3", "SK4", "SK5A", "SK5B", "SK6", "SK7", "SK8", "SK9", "SK10", "SK10D", "SK11"),
                  a = c(1, 2, 3, 4, 5, 5, 6, 7, 8, 9, 10, 10, 11),
                  nature = "arret_travail",
                  surv = c("2025-05-16", "2022-03-10", "2025-01-20", "2025-04-01", "2020-02-01", "2025-09-10", "2025-10-20", "2025-08-01",
                           "2021-01-10", "2022-01-10", "2025-03-01", "2025-11-20", "2025-09-01"),
                  passage = c(NA, "2023-09-01", NA, NA, "2022-02-01", NA, NA, NA, "2022-06-01", "2024-01-01", NA, NA, NA),
                  cat = c(NA, "cat2", NA, NA, "cat1", NA, NA, NA, "cat2", "cat2", NA, NA, NA),
                  ct = c("1", "1", "2", NA, "1", "1", "1", "4", "1", "5", "1", "1", "1"), stringsAsFactors = FALSE)
  s$nature[s$id == "SK10D"] <- "deces"
  decl <- D(s$surv) + ifelse(s$nature == "deces", 15, 4)
  arr <- s$nature == "arret_travail"
  eve <- do.call(rbind, c(
    lapply(which(arr), function(j) ev(paste0("EV", s$id[j], "A"), s$id[j], "entree_incapacite", s$surv[j])),
    lapply(which(!is.na(s$passage)), function(j) ev(paste0("EV", s$id[j], "B"), s$id[j], "passage_invalidite", s$passage[j], cat = s$cat[j])),
    list(ev("EVSK10S", "SK10", "sortie", "2025-11-20", "2025-12-08", motif = "deces", just = "acte_deces"))))
  # dossiers : incapacite (et invalidite après passage) quand l'arrêt est assuré au contrat ; deces pour SK10D
  dj <- which(arr & !is.na(s$ct)); vj <- which(!is.na(s$passage))
  dos <- rbind(
    b2_tab("dossiers", id_dossier = paste0("DI", s$id[dj]), id_sinistre = s$id[dj], id_garantie_souscrite = paste0("GI", s$ct[dj]), date_ouverture = decl[dj] + 2),
    b2_tab("dossiers", id_dossier = paste0("DV", s$id[vj]), id_sinistre = s$id[vj], id_garantie_souscrite = paste0("GV", s$ct[vj]), date_ouverture = D(s$passage[vj]) + 7),
    b2_tab("dossiers", id_dossier = "DDSK10D", id_sinistre = "SK10D", id_garantie_souscrite = "GD1", date_ouverture = D("2025-12-07")))
  af <- data.frame(id = paste0("AF", c(1:5, "6A", "6B", 7:11)), a = c(1:6, 6:11), ct = c("CT1", "CT1", "CT2", "CT3", "CT1", "CT1", "CT1", "CT4", "CT1", "CT5", "CT1", "CT1"),
                   debut = c(rep("2015-01-01", 6), "2025-06-01", rep("2015-01-01", 5)),
                   fin = c(NA, NA, "2025-06-30", NA, NA, "2025-05-31", "2026-05-31", NA, NA, NA, NA, NA),
                   motif = c(NA, NA, "resiliation_contrat", NA, NA, "rupture_contrat_travail", "fin_portabilite", rep(NA, 5)),
                   type = c(rep("cotisant", 6), "portabilite", rep("cotisant", 5)),
                   sal = c(36500, 42000, 30000, 25000, 38000, 24000, 24000, 33000, 40000, 45000, 36000, 50000), stringsAsFactors = FALSE)
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2015-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = ct, nature_contrat = "collectif_obligatoire", id_adherent = "AD1", date_effet = D("2015-01-01"),
                      date_fin = D(c(NA, "2025-06-30", NA, NA, NA)), motif_fin = c(NA, "resiliation_adherent", NA, NA, NA),
                      date_saisie_fin = D(c(NA, "2025-05-15", NA, NA, NA)), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                      tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D("2015-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = gs$id, id_contrat = gs$ct, code_garantie = gs$code,
      college = "ensemble", date_effet = D("2015-01-01"), type_assiette = ifelse(gs$id == "GD3", "forfait", "salaire_reference"),
      type_franchise = ifelse(i, "continue", NA), regle_complement = ifelse(i | v, "forfaitaire", NA),
      type_rente_conjoint = ifelse(k, "viagere", NA), option_iad = ifelse(d, FALSE, NA),
      periodicite_prestation = ifelse(d, NA, "mensuelle"), terme_prestation = ifelse(d, NA, "echu"), periodicite_cotisation = "annuelle",
      taux_technique_tarif = ifelse(gs$id %in% c("GD1", "GD2", "GD5", "GC2"), 0.01, NA), conjoint_vise = ifelse(k, "marie", NA),
      non_remariage = ifelse(k, FALSE, NA), clause_type_beneficiaire = ifelse(d, "conjoint_enfants_heritiers", NA),
      maintien_deces = ifelse(d, gs$id != "GD4", NA)),
    parametres = par,
    assures = b2_tab("assures", id_assure = as_, sexe = "M", date_naissance = nai),
    affiliations = b2_tab("affiliations", id_affiliation = af$id, id_assure = as_[af$a], id_contrat = af$ct, college = "ensemble",
                          type_affiliation = af$type, date_debut = D(af$debut), date_fin = D(af$fin), motif_fin = af$motif,
                          date_saisie = D(af$debut) + 4, date_saisie_fin = as.Date(ifelse(af$id == "AF6B", D("2025-06-05"), D(af$fin) - 10)), salaire_reference = af$sal),
    famille = b2_tab("famille"),
    sinistres = b2_tab("sinistres", id_sinistre = s$id, id_assure = as_[s$a], nature_sinistre = s$nature, date_survenance = D(s$surv),
                       date_declaration = decl, date_instruction = as.Date(ifelse(arr, decl + 1, NA)), canal_declaration = ifelse(arr, "assure", "beneficiaire"),
                       cause = "maladie", gestionnaire = "interne", date_saisie = decl + 1),
    dossiers = dos, beneficiaires = b2_tab("beneficiaires"), rentes = b2_tab("rentes"), evenements = eve,
    prestations = b2_tab("prestations"),
    cotisations = b2_tab("cotisations", id_cotisation = "CO1", id_garantie_souscrite = "GD1", nature_mouvement = "emission",
                         debut_periode = D("2025-07-01"), fin_periode = D("2026-06-30"), date_mouvement = D("2025-07-01"), montant = 12000))
}

# Lois lues par les deux méthodes du maintien (spécification de B5c, § 10.5 et § 11.3) sur cette base,
# au format reçu par .deces_arret_unite() : mortalite_fictive_v1_03 pour les assurés en arrêt,
# maintien_fictif_b5, passage_fictif_b5e, maintien_invalidite_fictif_b5b, `hors_axes` refus.
b5c_lois_maintien <- function() {
  t <- b2_tables_maintien(b2_mortalite_v1_03())
  loi <- function(usage) list(usage = usage, table = t[[usage]], hors_axes = "refus")
  list(mortalite = loi("mortalite_arret_travail"), incapacite = loi("maintien_incapacite"), passage = loi("passage_invalidite"),
       invalidite = loi("maintien_invalidite"))
}

# Paramètres de G1 (spécification de B5c, § 11.3) lus par le calcul d'une unité : taux du tarif,
# chargement 0,005, revalorisation 0,01 (contrat en cours) et 0 (résilié), surmortalité 2 et 4,
# milieu_pas, milieu_mois, terme 0,5, mortalite_seule, age_fin_arret 62, structure 0,6 et 1,2.
b5c_parametres_g1 <- function() {
  list(methode = "maintien_deces_decompose", taux = "taux_tarif", chargement = 0.005, reval = c(en_cours = 0.01, resilie = 0),
       surmortalite = list(incapacite = 2, invalidite = 4), age_fin_arret = 62L,
       structure_familiale = list(taux_conjoint = 0.6, nombre_enfants = 1.2),
       parametres = list(paiement_capital = "milieu_pas", date_passage_mois = "milieu_mois", part_passage_terme = 0.5,
                         entree_hors_domaine = "mortalite_seule"))
}

# Unités d'échéanciers restitués de G1 et G2 (spécification de B5c, § 11.3 : K2, K3, K9).
ECHEANCIERS_MAINTIEN <- c("SK2|GD1", "SK3|GD2", "SK9|GD5")

# Plans de G1 (`maintien_construite`) et de G2 (`maintien_construite_alternative`) (spécification de B5c,
# § 11.3) à l'arrêté `arrete` ; `tables` : b2_tables_v1_03(). Autres postes : ceux de b2_plan(), avec
# taux_chargement_psap 0,01 (P1), taux_chargement_cotisation 0,05 (P3), structure familiale 0,6 et 1,2,
# revalorisation légale 0,02 en 2025 ; D03h à 0 pour les deux référentiels ; d07b_mois 6.
b5c_plan_maintien <- function(nom, arrete, tables) {
  stopifnot(nom %in% c("maintien_construite", "maintien_construite_alternative"))
  alternative <- nom == "maintien_construite_alternative"
  p <- b2_plan(tables, arrete)
  for (u in c("mortalite_tarif", "serie_tme")) p$tables[[u]]$identifiant <- tables[[u]]$identifiant
  structure <- list(taux_conjoint = 0.6, nombre_enfants = 1.2)
  for (x in c("sinistres_declares_non_regles", "capitaux_non_reclames")) p$postes$deces[[x]]$parametres$structure_familiale <- structure
  p$postes$deces$tardifs$cout_moyen$parametres$structure_familiale <- structure
  p$frais$deces$sinistres_declares_non_regles$comptes_sociaux$taux_chargement_psap <- 0.01
  p$frais$deces$provision_mathematique_temporaire_deces$comptes_sociaux$taux_chargement_cotisation <- 0.05
  p$revalorisation$capital_deces$taux_par_annee <- c(`2025` = 0.02)
  if (alternative) p$tables[c("maintien_incapacite", "passage_invalidite", "maintien_invalidite")] <- NULL
  p <- b2_avec_maintien(p, if (alternative) "temporaire_deces_arret" else "maintien_deces_decompose", tables)
  p$revalorisation$maintien_garantie_deces$contrat_en_cours$taux_futur <- 0.01
  p$postes$deces$maintien_garantie_deces$parametres$age_fin_arret <- 62L
  if (alternative) {
    p$postes$deces$maintien_garantie_deces$parametres$rattachement <- "psap_arret_travail"
    p$tables$serie_tme$fin_fenetre_143_12 <- "mois_clos_arrete"
    p$taux$deces$maintien_garantie_deces$comptes_sociaux <- 0.015
    p$frais$deces$maintien_garantie_deces$comptes_sociaux <- list(taux_chargement_psap = 0.01)
  } else {
    p$postes$deces$maintien_garantie_deces$parametres$entree_hors_domaine <- "mortalite_seule"
  }
  h <- function(r) list(motif = "D03h", referentiel = r, poste = "tous", valeur = "0")
  p$donnees <- list(hypotheses = lapply(b2_ns$REFERENTIELS, h), seuils = list(
    d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
    d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110), d07b_mois = 6L))
  p$restitution$echeanciers <- ECHEANCIERS_MAINTIEN
  p
}
