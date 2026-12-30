# Base des tests de la branche B6 (double effet ; spécification de B6,
# docs/specifications/b6-double-effet-v1.md, § 8.1, #429). Sourcé par les tests (le package est chargé ;
# `racine` est défini). Aucune donnée réelle : base construite à la main, sans loi vraie ni graine.
# Réemploie b2_tab() et D() (tests/b2_bases.R) : colonnes du dictionnaire dans leur ordre, NA hors des
# valeurs données.

source(file.path(racine, "tests", "b2_bases.R"))

# Base construite `construite-double-effet-01` (spécification de B6, § 8.1 ; M1407), arrêté 2025-12-31 :
# extraction au 2026-01-31, début de l'historique au 2015-01-01, institution_prevoyance ; transcrite de
# tests/contre_verification/b6/base.R, corps inchangé. Contrats CE1 (collectif, en cours), CE2
# (collectif, résilié le 2025-06-30) et CE3 (individuel de AN14), garanties deces GDk et double_effet
# GEk. Le cas Nk porte le sinistre SNk, le dossier double effet DEk (sauf N18 et N19), le dossier deces
# DDk (sauf N15), l'assuré ANk, le conjoint MNkC et les enfants MNk1 à MNk3 :
#   N1 : chemin complet ; N2 : versement par enfant, contrat résilié ; N3 : charge échue ; N4 : dernière
#   information à l'arrêté ; N5 : enfant handicapé, sans fin ; N6 : second décès, capital à reconstituer ;
#   N7 : capital fixé, règlement partiel ; N8 : capital fixé, second décès non daté ; N9 : clos par
#   extinction ; N10 : réglé ; N11 : décès simultané reconnu ; N12 : simultané non reconnu ; N13 : second
#   décès connu par le sinistre SN20 du conjoint assuré AN20 ; N14 : naissances manquantes (D03a),
#   individuel ; N15 : sans dossier deces ; N16 : second décès après la fin de charge ; N17 : enfant à
#   naître ; N18 : dossier non ouvert (D14) ; N19 : instruction pendante.
# Que le § 8.1 ne fixe pas (choix de construction) : assurés, déclarations, saisies, affiliations.
b6_base_construite_double_effet_01 <- function() {
  n_ <- function(k) paste0("N", k)
  # cas : sinistre, contrat, survenance, instruction, salaire, dossier deces (O/N), dossier double effet
  s <- data.frame(
    k = c(1:19),
    ct = c(1, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 3, 2, 1, 2, 1, 1),
    surv = c("2023-03-10", "2024-06-15", "2021-05-04", "2024-02-20", "2022-11-08", "2022-10-01", "2023-01-16", "2024-04-02",
             "2021-03-01", "2022-05-12", "2024-09-14", "2024-09-14", "2023-08-22", "2024-05-05", "2023-02-01", "2021-06-10",
             "2024-02-10", "2025-03-03", "2025-10-20"),
    instr = c("2023-05-02", "2024-08-01", "2021-07-01", "2024-04-10", "2023-01-05", "2022-12-01", "2023-03-01", "2024-06-03",
              "2021-04-15", "2022-07-01", "2024-11-04", "2024-11-04", "2023-10-02", "2024-07-01", "2023-04-03", "2021-08-02",
              "2024-04-02", "2025-05-05", NA),
    sal = c(40000, 30000, 36000, 28000, 32000, 50000, 45000, 30000, 26000, 35000, 38000, 38000, 42000, NA, 30000, 24000, 34000, 30000, 30000),
    dd = c(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE, TRUE, TRUE, TRUE, TRUE),
    de = c(rep(TRUE, 17), FALSE, FALSE), stringsAsFactors = FALSE)
  nai_as <- D(c("1980-07-14", "1976-04-02", "1972-10-30", "1985-06-18", "1970-01-25", "1974-08-08", "1978-12-12", "1981-02-03",
                "1968-09-09", "1973-05-27", "1979-03-19", "1982-11-30", "1977-07-07", "1980-02-29", "1975-01-01", "1971-04-04",
                "1979-09-21", "1983-01-15", "1984-04-24"))
  sx <- rep(c("M", "F"), length.out = 19)
  # famille : conjoint (C) et enfants (1, 2, 3)
  f <- function(k, suf, lien, nai, sit = NA, dec = NA, ass = NA) data.frame(k = k, suf = suf, lien = lien, nai = nai, sit = sit, dec = dec, ass = ass,
                                                                          stringsAsFactors = FALSE)
  fam <- rbind(
    f(1, "C", "conjoint", "1982-05-20"), f(1, "1", "enfant", "2012-09-01"), f(1, "2", "enfant", "2016-04-12"),
    f(2, "C", "conjoint", "1979-01-08"), f(2, "1", "enfant", "2007-08-30"), f(2, "2", "enfant", "2010-03-03"), f(2, "3", "enfant", "2015-11-20"),
    f(3, "C", "partenaire_pacs", "1974-03-15"), f(3, "1", "enfant", "2007-02-10"),
    f(4, "C", "conjoint", "1987-12-01"), f(4, "1", "enfant", "2014-06-06", "scolarise"),
    f(5, "C", "conjoint", "1975-10-10"), f(5, "1", "enfant", "2009-01-20", "handicape"),
    f(6, "C", "conjoint", "1976-02-14"), f(6, "1", "enfant", "2011-07-07"), f(6, "2", "enfant", "2013-09-09"),
    f(7, "C", "conjoint", "1980-06-01"), f(7, "1", "enfant", "2010-10-10"),
    f(8, "C", "conjoint", "1983-03-30"), f(8, "1", "enfant", "2012-02-29"),
    f(9, "C", "conjoint", "1970-08-18"), f(9, "1", "enfant", "2005-04-01"),
    f(10, "C", "conjoint", "1975-11-11"), f(10, "1", "enfant", "2008-12-24"),
    f(11, "C", "conjoint", "1981-01-05", dec = "2024-09-14"), f(11, "1", "enfant", "2015-05-15"),
    f(12, "C", "conjoint", "1984-08-20", dec = "2024-09-14"), f(12, "1", "enfant", "2016-01-10"),
    f(13, "C", "conjoint", "1979-02-02", ass = "AN20"), f(13, "1", "enfant", "2011-11-11"),
    f(14, "C", "conjoint", NA), f(14, "1", "enfant", "2004-10-01"), f(14, "2", "enfant", NA),
    f(15, "C", "conjoint", "1977-07-17"), f(15, "1", "enfant", "2006-05-05"), f(15, "2", "enfant", "2012-12-12"),
    f(16, "C", "conjoint", "1973-09-01"), f(16, "1", "enfant", "2006-01-31"),
    f(17, "C", "conjoint", "1981-10-04"), f(17, "1", "enfant", NA, "a_naitre"),
    f(18, "C", "conjoint", "1984-06-30"), f(18, "1", "enfant", "2018-08-08"))
  iF <- match(fam$k, s$k)
  gs <- data.frame(id = c("GD1", "GE1", "GD2", "GE2", "GD3", "GE3"), ct = c("CE1", "CE1", "CE2", "CE2", "CE3", "CE3"),
                   code = rep(c("deces", "double_effet"), 3), stringsAsFactors = FALSE)
  de <- gs$code == "double_effet"
  p <- function(g, nom, v) b2_tab("parametres", id_garantie_souscrite = g, parametre = nom, valeur = v)
  par <- rbind(p("GD1", c("taux_capital", "majoration_conjoint", "majoration_enfant", "age_fin_garantie"), c(2, 0.5, 0.25, 67)),
               p("GE1", c("taux_capital", "age_limite", "age_limite_etudes", "taux_revalorisation"), c(1, 18, 26, 0.01)),
               p("GD2", c("taux_capital", "majoration_conjoint", "majoration_enfant", "age_fin_garantie"), c(2, 0.5, 0.25, 67)),
               p("GE2", c("taux_capital", "age_limite", "duree_garantie_mois", "age_limite_conjoint", "taux_revalorisation"), c(0.5, 18, 120, 54, 0)),
               p("GD3", c("capital_forfaitaire", "age_fin_garantie"), c(80000, 70)),
               p("GE3", c("taux_capital", "age_limite", "taux_revalorisation"), c(1, 25, 0.02)))
  as_ <- c(paste0("AN", s$k), "AN20")
  decl <- D(s$surv) + 20
  ev <- function(id, k, type, effet, montant = NA, motif = NA, src = NA, just = NA, saisie = D(effet) + 10) {
    b2_tab("evenements", id_evenement = id, id_sinistre = paste0("SN", k), id_dossier = paste0("DE", k), type_evenement = type, date_effet = D(effet),
           date_saisie = D(saisie), montant = montant, motif = motif, justificatif = just, source_information = src)
  }
  eve <- rbind(
    ev("EV1", 1, "mise_a_jour", "2025-02-15", src = "courrier", just = "certificat_scolarite"),
    ev("EV3", 3, "mise_a_jour", "2024-01-10", src = "courrier"),
    ev("EV4", 4, "mise_a_jour", "2025-12-31", src = "gestion", saisie = "2025-12-31"),
    ev("EV5", 5, "mise_a_jour", "2025-06-30", src = "courrier", just = "autre"),
    ev("EV6", 6, "second_deces", "2025-03-20", src = "courrier", just = "acte_deces"),
    ev("EV7A", 7, "second_deces", "2025-02-01", src = "courrier", just = "acte_deces"),
    ev("EV7B", 7, "fixation_capital", "2025-04-01", montant = 125000),
    ev("EV8", 8, "fixation_capital", "2025-09-01", montant = 82500),
    ev("EV9", 9, "cloture_dossier", "2023-04-01", motif = "extinction"),
    ev("EV10A", 10, "second_deces", "2024-02-05", src = "courrier", just = "acte_deces"),
    ev("EV10B", 10, "fixation_capital", "2024-03-15", montant = 98000),
    ev("EV10C", 10, "cloture_dossier", "2024-05-20", motif = "regle"),
    ev("EV11", 11, "second_deces", "2024-09-14", src = "courrier", just = "acte_deces", saisie = "2024-11-04"),
    ev("EV16", 16, "second_deces", "2025-07-01", src = "courrier", just = "acte_deces"))
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-01-31"), debut_historique = D("2015-01-01"),
                        type_organisme = "institution_prevoyance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = c("CE1", "CE2", "CE3"), nature_contrat = c("collectif_obligatoire", "collectif_obligatoire", "individuel"),
                      id_adherent = c("AD1", "AD1", NA), id_assure = c(NA, NA, "AN14"), date_effet = D(c("2015-01-01", "2015-01-01", "2020-01-01")),
                      date_terme = D(c(NA, NA, "2040-01-01")), date_fin = D(c(NA, "2025-06-30", NA)), motif_fin = c(NA, "resiliation_adherent", NA),
                      date_saisie_fin = D(c(NA, "2025-05-15", NA)), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                      tacite_reconduction = c(TRUE, TRUE, FALSE), gestionnaire = "interne", date_debut_gestion = D(c("2015-01-01", "2015-01-01", "2020-01-01"))),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = gs$id, id_contrat = gs$ct, code_garantie = gs$code, college = "ensemble",
      date_effet = D(ifelse(gs$ct == "CE3", "2020-01-01", "2015-01-01")),
      type_assiette = ifelse(de, "capital_deces", ifelse(gs$ct == "CE3", "forfait", "salaire_reference")), option_iad = ifelse(de, NA, FALSE),
      periodicite_cotisation = "annuelle", taux_technique_tarif = c(NA, 0.01, NA, NA, 0.02, 0.005),
      conjoint_vise = ifelse(de, ifelse(gs$ct == "CE1", "marie_pacs", "marie"), NA), non_remariage = ifelse(de, gs$ct == "CE1", NA),
      versement_double_effet = ifelse(de, ifelse(gs$ct == "CE2", "par_enfant", "global"), NA),
      prolongation_handicap = ifelse(de, gs$ct == "CE1", NA), maintien_double_effet = ifelse(de, TRUE, NA),
      clause_type_beneficiaire = ifelse(de, NA, "conjoint_enfants_heritiers"), maintien_deces = ifelse(de | gs$ct == "CE3", NA, FALSE)),
    parametres = par,
    assures = b2_tab("assures", id_assure = as_, sexe = c(sx, "F"), date_naissance = c(nai_as, D("1979-02-02"))),
    affiliations = {
      k <- which(s$ct != 3)
      b2_tab("affiliations", id_affiliation = c(paste0("AF", s$k[k]), "AF20"), id_assure = c(as_[k], "AN20"), id_contrat = c(paste0("CE", s$ct[k]), "CE1"),
             college = "ensemble", type_affiliation = "cotisant", date_debut = D("2015-01-01"),
             date_saisie = D("2015-01-05"), salaire_reference = c(s$sal[k], 27000))
    },
    famille = b2_tab("famille", id_membre = paste0("MN", fam$k, fam$suf), id_assure = paste0("AN", fam$k), lien = fam$lien,
                     sexe = ifelse(fam$suf == "C", ifelse(sx[iF] == "M", "F", "M"), "F"), date_naissance = D(fam$nai), id_sinistre = paste0("SN", fam$k),
                     id_assure_membre = fam$ass, situation = fam$sit, date_deces = D(fam$dec), date_saisie = D(s$instr[iF])),
    sinistres = b2_tab("sinistres", id_sinistre = c(paste0("SN", s$k), "SN20"), id_assure = as_, nature_sinistre = "deces",
                       date_survenance = c(D(s$surv), D("2025-08-11")), date_declaration = c(decl, D("2025-09-01")),
                       date_instruction = c(D(s$instr), D("2025-10-01")), canal_declaration = "beneficiaire", cause = "maladie", gestionnaire = "interne",
                       date_saisie = c(decl, D("2025-09-01")) + 1),
    dossiers = rbind(
      b2_tab("dossiers", id_dossier = c(paste0("DD", s$k[s$dd]), "DD20"), id_sinistre = c(paste0("SN", s$k[s$dd]), "SN20"),
             id_garantie_souscrite = c(paste0("GD", s$ct[s$dd]), "GD1"), date_ouverture = c(decl[s$dd], D("2025-09-01")) + 2),
      b2_tab("dossiers", id_dossier = paste0("DE", s$k[s$de]), id_sinistre = paste0("SN", s$k[s$de]), id_garantie_souscrite = paste0("GE", s$ct[s$de]),
             date_ouverture = D(s$instr[s$de]))),
    beneficiaires = b2_tab("beneficiaires"), rentes = b2_tab("rentes"), evenements = eve,
    prestations = b2_tab("prestations", id_prestation = c("PR7", "PR10"), id_dossier = c("DE7", "DE10"), type_prestation = "capital",
                         nature_mouvement = "paiement", date_reglement = D(c("2025-10-01", "2024-05-20")), montant = c(50000, 98560),
                         date_saisie = D(c("2025-10-01", "2024-05-20"))),
    cotisations = b2_tab("cotisations"))
}

# Table `mortalite_conjoint_fictive_b6` (spécification de B6, § 8.2), fictive, sans source : probabilités
# de décès par tranche d'âge de 18 à 110 ans, l_18 = 100 000. `q`, `nom` : variantes des tests.
Q_CONJOINT_B6 <- c(rep(0.001, 22L), rep(0.0025, 10L), rep(0.006, 10L), rep(0.012, 10L), rep(0.03, 10L), rep(0.08, 10L), rep(0.2, 10L),
                   rep(0.4, 10L), 1)
b6_table_conjoint <- function(q = Q_CONJOINT_B6, nom = "mortalite_conjoint_fictive_b6") {
  asNamespace("provie")$construire_table(data.frame(age = 18:111, lx = cumprod(c(100000, 1 - q))), "lx_age", nom, "fictive",
                                         "table fictive, sans source (tests B6)")
}
# Tables de E1 et E2, indexées par usage : mortalité du conjoint et série TME tme_fictive_v1_03.
b6_tables <- function(conjoint = b6_table_conjoint()) list(mortalite_conjoint_capital = conjoint, serie_tme = b2_tables_v1_03()$serie_tme)

# Dossiers d'échéancier restitué de E1 et E2 (spécification de B6, § 8.2 : N2, N3, N15).
ECHEANCIERS_DOUBLE_EFFET <- c("DE2", "DE3", "DE15")

# Plans de E1 (`double_effet_construit`) et de E2 (`double_effet_construit_alternative`) (spécification de
# B6, § 8.2) à l'arrêté `arrete` ; `tables` : b6_tables(). Capitaux dus (#431) : capital_dossier sous E1,
# capital_dossier_reglement à 30 jours et taux_futur 0,025 sous E2. Dossiers à ouvrir (#445 ; spécification de B6b,
# § 9.1) : D14 `regle` et probabilité d'ouverture par tranche d'âge et sexe sous E1, D14 `signalement` et probabilité
# globale sous E2 ; décès tardifs (#446) : période, fenêtre et taux du § 9.1 ; valeurs fictives, sans calibration.
b6_plan_double_effet <- function(nom, arrete, tables) {
  stopifnot(nom %in% c("double_effet_construit", "double_effet_construit_alternative"))
  alternative <- nom == "double_effet_construit_alternative"
  entree <- function(t) list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = t$statut, hors_axes = "refus")
  h <- function(m, r, v) list(motif = m, referentiel = r, poste = "tous", valeur = v)
  list(
    version_plan = 1L, arrete = arrete,
    perimetre = list(garanties = "double_effet", referentiels = "comptes_sociaux", segmentations = list()),
    tables = list(mortalite_conjoint_capital = c(entree(tables$mortalite_conjoint_capital), list(surmortalite = list(conjoint_survivant = 1.5))),
                  serie_tme = c(entree(tables$serie_tme), list(decalage_publication_mois = 1L))),
    taux = list(double_effet = list(engagements_en_cours = list(comptes_sociaux = if (alternative) 0 else "taux_tarif"),
                                    tardifs = list(comptes_sociaux = if (alternative) 0 else "taux_tarif"))),
    frais = list(double_effet = list(engagements_en_cours = list(comptes_sociaux = list(taux_chargement_gestion = 0.02)),
                                     seconds_deces_non_connus = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
                                     capitaux_dus = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
                                     dossiers_a_ouvrir = list(comptes_sociaux = list(taux_chargement_gestion = 0.02)),
                                     dossiers_a_ouvrir_seconds_deces = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
                                     tardifs = list(comptes_sociaux = list(taux_chargement_gestion = 0.02, taux_chargement_psap = 0.01)))),
    revalorisation = list(capital_deces = c(
      list(taux_par_annee = c(`2021` = 0.01, `2022` = 0.01, `2023` = 0.0167, `2024` = 0.03, `2025` = 0.03), prorata = "simple"),
      if (alternative) list(taux_futur = 0.025))),
    conventions = list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme", fractionnement = "echeances_exactes",
                       decompte_jours = "exact_exact", limite_age = list(regle = "atteinte", age = "revolu")),
    postes = list(double_effet = list(
      engagements_en_cours = list(methode = "temporaire_deces_conjoint", parametres = list(
        paiement_capital = if (alternative) "fin_pas" else "milieu_pas", poursuite_etudes = "certaine", remariage = "ignore",
        revalorisation_contractuelle = "palier_1er_janvier", structure_familiale = list(taux_conjoint = 0.6, nombre_enfants = 1.2),
        age_limite_enfant_majoration = 26L, liens_conjoint_majoration = c("concubin", "conjoint", "partenaire_pacs"),
        ecart_age_conjoint = -4L, loi_age_enfant = list(age = 0:17, probabilite = rep(1 / 18, 18L)))),
      seconds_deces_non_connus = list(methode = "deces_conjoint_non_connus", parametres = list()),
      capitaux_dus = if (alternative) list(methode = "capital_dossier_reglement", parametres = list(delai_reglement_jours = 30L))
                     else list(methode = "capital_dossier", parametres = list()),
      dossiers_a_ouvrir = list(
        famille_connue = list(methode = "temporaire_deces_conjoint_a_ouvrir", parametres = list()),
        famille_inconnue = list(methode = "ouverture_ponderee_conjoint", parametres = list(
          famille_ouverture = list(nombre_enfants = 1.5, situation_enfant = "scolarise", sexe_conjoint = "oppose_assure")))),
      dossiers_a_ouvrir_seconds_deces = list(methode = "seconds_deces_a_ouvrir", parametres = list()),
      tardifs = list(
        nombre = list(methode = "deces_tardifs_taux_ouverture", parametres = list(
          periode = if (alternative) "an" else "trimestre", maille = "ensemble",
          queue = list(facteur = 1, ecart_type_estimation = 0, sigma = 0), tete_sans_unite = "retirer")),
        cout_moyen = list(methode = "vap_moyenne_ouverture", parametres = list(
          survenances_cout = if (alternative) 3L else 8L, date_deces = "milieu_periode", taux_evolution_capitaux = 0))))),
    donnees = list(
      hypotheses = unlist(lapply(asNamespace("provie")$REFERENTIELS, function(r) {
        list(h("D03a", r, "regle"), h("D03h", r, "0"), h("D07c", r, "regle"), h("D14", r, if (alternative) "signalement" else "regle"))
      }), recursive = FALSE),
      seuils = list(d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
                    d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110), d07b_mois = 6L)),
    restitution = list(echeanciers = ECHEANCIERS_DOUBLE_EFFET, triangles = "aucun"),
    liens = list(double_effet = list(deces = list(double_effet = list(probabilite_ouverture = list(comptes_sociaux = if (alternative) {
      list(age_min = 0L, F = 0.6, M = 0.6)
    } else {
      list(age_min = c(0L, 40L, 50L, 60L), F = c(0.30, 0.55, 0.35, 0.05), M = c(0.30, 0.60, 0.45, 0.10))
    }))))), graine = 1L)
}
