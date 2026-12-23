# Bases, tables et plan des tests de la branche B2 (familles « engagement » et « risque en
# cours », #66 ; spécification de B2, docs/specifications/b2-capital-deces-v1.md, § 3.6, § 7.4
# et § 7.5 ; table, série et plan des jeux, § 3.6 et § 7.9.6, #69). Sourcé par
# tests/unitaires/engagement.R, tests/unitaires/risque_en_cours.R et tests/unitaires/simulation.R
# (le package est chargé ; `racine` est défini). Aucune donnée réelle : bases construites à
# la main, table et série fictives déclarées.
#
# Lois fictives de l'arrêt de travail lues par le poste maintien_garantie_deces des plans du décès
# (spécification de B5c, § 10.5 ; #414) : tests/b5_lois.R et tests/b5b_lois.R, sourcés ici.
#
# Table et série fictives (spécification de B2, § 3.6 ; mêmes valeurs que tests/unitaires/tables.R) :
#   - mortalite_fictive_b2 : table fictive, sans source ; âges 40 à 43, l_x = 100 000 ; 99 000 ;
#     97 020 ; 94 109,4 ;
#   - tme_fictive_b2 : série fictive, sans source ; 3,00 % de 2023-01 à 2024-09 ; 3,20 % en
#     2024-10 ; 3,00 % de 2024-11 à 2025-09 ; 2,40 % en 2025-10 ; 3,00 % de 2025-11 à 2025-12.

b2_ns <- asNamespace("provie")
b2_dico <- dictionnaire()
D <- function(x) as.Date(x)
b2_na <- function(type, n) switch(type, character = rep(NA_character_, n), integer = rep(NA_integer_, n),
  numeric = rep(NA_real_, n), logical = rep(NA, n), Date = as.Date(rep(NA_character_, n)))
# Table `table` de n lignes : colonnes du dictionnaire dans leur ordre, valeurs données, NA sinon.
b2_tab <- function(table, ...) {
  v <- list(...)
  col <- b2_dico$colonnes[b2_dico$colonnes$table == table, , drop = FALSE]
  stopifnot(all(names(v) %in% col$colonne))
  n <- if (length(v)) max(lengths(v)) else 0L
  df <- as.data.frame(lapply(seq_len(nrow(col)), function(i) {
    x <- v[[col$colonne[i]]]
    if (is.null(x)) b2_na(col$type[i], n) else rep_len(x, n)
  }), stringsAsFactors = FALSE)
  names(df) <- col$colonne
  df
}

source(file.path(racine, "tests", "b5_lois.R"))
source(file.path(racine, "tests", "b5b_lois.R"))
# Tables du poste maintien_garantie_deces (spécification de B5c, § 10.5 et § 11.3), indexées par usage :
# mortalité mortalite_fictive_v1_03 (`mortalite`, l_x des jeux de la v1), maintien_fictif_b5,
# passage_fictif_b5e, maintien_invalidite_fictif_b5b ; ajoutées aux tables des plans du décès.
b2_tables_maintien <- function(mortalite) {
  f <- b2_ns$construire_table
  list(mortalite_arret_travail = mortalite,
       maintien_incapacite = f(b5_maintien_fictif(), "anc_600_3", "maintien_fictif_b5", "fictive", PROVENANCE_LOIS_B5),
       passage_invalidite = f(b5_passage_fictif_b5e(), "anc_600_4", "passage_fictif_b5e", "fictive", PROVENANCE_LOIS_B5),
       maintien_invalidite = f(b5b_maintien_invalidite_fictif(), "anc_600_2", "maintien_invalidite_fictif_b5b", "fictive",
                               PROVENANCE_LOIS_B5B))
}
b2_tables <- function() {
  mort <- b2_ns$construire_table(data.frame(age = 40:43, lx = c(100000, 99000, 97020, 94109.4)), "lx_age",
                                 "mortalite_fictive_b2", "fictive", "table fictive, sans source (tests B2)")
  mois <- sprintf("%04d-%02d", rep(2023:2025, each = 12L), rep(1:12, 3L))
  taux <- rep(3, 36L)
  taux[mois == "2024-10"] <- 3.2
  taux[mois == "2025-10"] <- 2.4
  tme <- b2_ns$construire_table(data.frame(mois = mois, taux_pourcent = taux, stringsAsFactors = FALSE),
                                "serie_tme_mensuelle", "tme_fictive_b2", "fictive", "s\u00e9rie fictive, sans source (tests B2)")
  c(list(mortalite_tarif = mort, serie_tme = tme), b2_tables_maintien(b2_mortalite_v1_03()))
}

# Table et série fictives des plans des jeux (spécification de B2, § 3.6 et § 7.9.6) :
#   - mortalite_fictive_v1_03 : table fictive, sans source ; âges 18 à 80, l_x arrondis au
#     dixième et écrits en littéraux ci-dessous (la table fait foi, non la formule q_x = 0,0005 +
#     0,00001 (x - 18)^2 dont ils sont tirés) ; empreinte du contenu 4eb68f9af5835cad25255f14232f5df0 ;
#   - tme_fictive_v1_03 : série fictive, sans source ; 2,00 % de 2014-01 à 2019-12 ; 1,00 % de
#     2020-01 à 2022-06 ; 3,00 % de 2022-07 à 2025-12 (144 mois) ; empreinte
#     a5b4c1cf5cf86afc6ac166504fe808d7.
b2_mortalite_v1_03 <- function() {
  lx <- c(100000.0, 99950.0, 99899.0, 99845.1, 99786.2, 99720.3, 99645.5, 99559.8, 99461.3, 99347.9, 99217.7,
          99068.9, 98899.5, 98707.6, 98491.5, 98249.2, 97979.0, 97679.2, 97348.0, 96984.0, 96585.4, 96150.7,
          95678.6, 95167.7, 94616.7, 94024.4, 93389.7, 92711.7, 91989.5, 91222.3, 90409.5, 89550.6, 88645.2,
          87693.2, 86694.4, 85648.8, 84556.8, 83418.7, 82235.0, 81006.4, 79733.8, 78418.2, 77060.7, 75662.9,
          74226.0, 72751.9, 71242.3, 69699.2, 68124.7, 66521.0, 64890.6, 63235.9, 61559.5, 59864.2, 58152.6,
          56427.8, 54692.7, 52950.2, 51203.3, 49455.3, 47709.0, 45967.6, 44234.2)
  b2_ns$construire_table(data.frame(age = 18:80, lx = lx), "lx_age", "mortalite_fictive_v1_03", "fictive",
                         "table fictive, sans source (jeux de la v1, plans de r\u00e9f\u00e9rence)")
}
b2_tables_v1_03 <- function() {
  mort <- b2_mortalite_v1_03()
  mois <- sprintf("%04d-%02d", rep(2014:2025, each = 12L), rep(1:12, 12L))
  taux <- ifelse(mois <= "2019-12", 2, ifelse(mois <= "2022-06", 1, 3))
  tme <- b2_ns$construire_table(data.frame(mois = mois, taux_pourcent = taux, stringsAsFactors = FALSE),
                                "serie_tme_mensuelle", "tme_fictive_v1_03", "fictive",
                                "s\u00e9rie fictive, sans source (jeux de la v1, plans de r\u00e9f\u00e9rence)")
  c(list(mortalite_tarif = mort, serie_tme = tme), b2_tables_maintien(mort))
}

# Déclaration du poste maintien_garantie_deces ajoutée à un plan du décès (spécification de B5c, § 10.4,
# § 10.5 et § 11.3 ; QB5c-9 (a), M1387 ; #414) : seul auxiliaire des plans de test, des jeux et de
# référence. `methode` : maintien_deces_decompose ou temporaire_deces_arret ; `tables` : indexées par
# usage (b2_tables(), b2_tables_v1_03()), dont seules celles que lit la méthode sont déclarées ;
# structure familiale de P1 ; revalorisation 0 et 0 ; autres valeurs de G1. Rattachement
# provision_mathematique_vie ; ni age_fin_arret, ni age_entree_d03a.
b2_avec_maintien <- function(plan, methode, tables) {
  decompose <- methode == "maintien_deces_decompose"
  entree <- function(usage) list(identifiant = tables[[usage]]$identifiant, empreinte = tables[[usage]]$origine$empreinte,
                                 statut = "fictive", hors_axes = "refus")
  plan$tables$mortalite_arret_travail <- c(entree("mortalite_arret_travail"),
                                           list(surmortalite = list(incapacite = 2, invalidite = 4)))
  if (decompose) {
    plan$tables$maintien_incapacite <- entree("maintien_incapacite")
    plan$tables$passage_invalidite <- c(entree("passage_invalidite"), list(convention_cohorte = "cohorte_originelle_maintien"))
    plan$tables$maintien_invalidite <- entree("maintien_invalidite")
  }
  plan$postes$deces$maintien_garantie_deces <- list(methode = methode, parametres = c(
    list(rattachement = "provision_mathematique_vie",
         structure_familiale = plan$postes$deces$sinistres_declares_non_regles$parametres$structure_familiale,
         paiement_capital = "milieu_pas", engagement_assures = "nul", reprise_nouvel_organisme = "aucune"),
    if (decompose) list(date_passage_mois = "milieu_mois", part_passage_terme = 0.5)))
  plan$taux$deces$maintien_garantie_deces <- list(comptes_sociaux = "taux_tarif")
  plan$frais$deces$maintien_garantie_deces <- list(comptes_sociaux = list(taux_chargement_gestion = 0.005))
  plan$revalorisation$maintien_garantie_deces <- list(regle = "palier_1er_janvier", contrat_en_cours = list(taux_futur = 0),
                                                      contrat_resilie = list(taux_futur = 0))
  plan
}

# Déclaration du poste des tardifs du capital décès et de ses frais, ajoutée à un plan de test
# (spécification de B3b, § D.13 ; #259) : seul auxiliaire, lu par les plans de B2, les plans des
# jeux et les plans de référence. Composante nombre : chain_ladder_nombres, période `an`,
# maille `ensemble`, queue (1, 0, 0), têtes sans unité retirées ; composante cout_moyen :
# `methode_cout` (cout_moyen_capital, ou cout_moyen_capital_reglement avec delai_reglement_jours
# 30), taux_sans_suite 0, survenances_cout 3, milieu_periode, taux_evolution_capitaux 0,
# paramètres de reconstitution égaux à ceux de P1 du plan (Q9) ; frais du poste 0,01.
b2_avec_tardifs <- function(plan, methode_cout = "cout_moyen_capital") {
  p1 <- plan$postes$deces$sinistres_declares_non_regles$parametres
  par <- list(taux_sans_suite = 0, structure_familiale = p1$structure_familiale,
              age_limite_enfant_majoration = p1$age_limite_enfant_majoration,
              liens_conjoint_majoration = p1$liens_conjoint_majoration, survenances_cout = 3L,
              date_deces = "milieu_periode", taux_evolution_capitaux = 0)
  # loi de l'âge d'un enfant (D03a `regle`, #100) : celle de P1, égale d'un poste à l'autre (QB4b-5)
  if (!is.null(p1$loi_age_enfant)) par$loi_age_enfant <- p1$loi_age_enfant
  if (identical(methode_cout, "cout_moyen_capital_reglement")) par$delai_reglement_jours <- 30L
  plan$postes$deces$tardifs <- list(
    nombre = list(methode = "chain_ladder_nombres",
                  parametres = list(periode = "an", maille = "ensemble",
                                    queue = list(facteur = 1, ecart_type_estimation = 0, sigma = 0),
                                    tete_sans_unite = "retirer")),
    cout_moyen = list(methode = methode_cout, parametres = par))
  plan$frais$deces$tardifs <- list(comptes_sociaux = list(taux_chargement_psap = 0.01))
  plan
}

# Loi de l'âge d'un enfant sans date de naissance sous D03a `regle` des plans de référence (#100 ;
# spécification de B4b, § 2.1, QB4b-4 (a)) : uniforme sur 0:17 (jugement d'expert : âges à charge
# sous l'age_limite de 18 ans des jeux), censurée au plus jeune enfant connu par le moteur.
LOI_AGE_ENFANT_REFERENCE <- list(age = 0:17, probabilite = rep(1 / 18, 18L))
# Vrai si les hypothèses `hypotheses` (rubrique donnees$hypotheses d'un plan) déclarent D03a
# `regle` en comptes_sociaux (poste quelconque) : loi_age_enfant exigée (QB4b-5 (a)).
b2_d03a_regle <- function(hypotheses) {
  any(vapply(hypotheses, function(h) identical(h$motif, "D03a") && identical(h$referentiel, "comptes_sociaux") &&
               identical(h$valeur, "regle"), NA))
}

# Plan `recommandees` des jeux v1-modeste-01 à 03 (spécification de B2, § 7.9.6, couples J1 à
# J4, V1, V2) : seuls changent l'arrêté et `donnees` / `conventions`, repris de
# declarations.txt du jeu `jeu` (objet jeu_simule) ; `tables` : b2_tables_v1_03() ; triangles
# restitués (`postes`, spécification de B3b, § D.16, #260) ; poste du maintien de la garantie décès par
# b2_avec_maintien(), méthode maintien_deces_decompose (spécification de B5c, § 10.5 ; #414).
plan_reference_jeu <- function(jeu, arrete, tables) {
  reconst <- list(taux_sans_suite = 0, probabilite_reconnaissance_iad = 1,
                  structure_familiale = list(taux_conjoint = 0.55, nombre_enfants = 0),
                  age_limite_enfant_majoration = 26L, liens_conjoint_majoration = c("concubin", "conjoint", "partenaire_pacs"))
  if (b2_d03a_regle(jeu$declarations$declarations$hypotheses)) reconst$loi_age_enfant <- LOI_AGE_ENFANT_REFERENCE
  b2_avec_maintien(b2_avec_tardifs(list(version_plan = 1L, arrete = arrete,
    perimetre = list(garanties = "deces", referentiels = "comptes_sociaux", segmentations = list()),
    tables = list(
      mortalite_tarif = list(identifiant = "mortalite_fictive_v1_03", empreinte = tables$mortalite_tarif$origine$empreinte,
                             statut = "fictive", hors_axes = "refus"),
      serie_tme = list(identifiant = "tme_fictive_v1_03", empreinte = tables$serie_tme$origine$empreinte, statut = "fictive",
                       hors_axes = "refus", decalage_publication_mois = 1L)),
    taux = list(deces = list(provision_mathematique_temporaire_deces = list(comptes_sociaux = "taux_tarif"))),
    frais = list(deces = list(
      sinistres_declares_non_regles = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
      capitaux_non_reclames = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
      provision_mathematique_temporaire_deces = list(comptes_sociaux = list(
        taux_chargement_gestion = 0.001, taux_chargement_acquisition = 0.01, taux_chargement_cotisation = 0.05)))),
    revalorisation = list(capital_deces = list(taux_par_annee = c(`2016` = 0.02, `2017` = 0.02, `2018` = 0.02,
      `2019` = 0.02, `2020` = 0.02, `2021` = 0.01, `2022` = 0.01, `2023` = 0.0167, `2024` = 0.03, `2025` = 0.03),
      prorata = "simple")),
    conventions = c(list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme",
                         fractionnement = "echeances_exactes", decompte_jours = "exact_exact"),
                    jeu$declarations$conventions[setdiff(names(jeu$declarations$conventions), "age")]),
    postes = list(deces = list(
      sinistres_declares_non_regles = list(methode = "capital_dossier", parametres = reconst),
      capitaux_non_reclames = list(methode = "capital_revalorise", parametres = c(list(critere = "beneficiaire_non_identifie"), reconst)),
      provision_mathematique_temporaire_deces = list(
        individuel = list(methode = "prospective_prime_pure", parametres = list(pas = "an", paiement_capital = "fin_pas", plancher = "par_contrat")),
        collectif = list(methode = "prorata_cotisation", parametres = list())))),
    donnees = jeu$declarations$declarations,
    restitution = list(echeanciers = "aucun", triangles = "postes"), liens = list(), graine = 1L)),
    "maintien_deces_decompose", tables)
}

# Plan minimal de B2 (spécification de B2, § 7.5), empreintes des tables fictives ; poste des
# tardifs déclaré par b2_avec_tardifs() (#259) ; poste du maintien par b2_avec_maintien() (#414).
b2_plan <- function(tables = b2_tables(), arrete = D("2025-12-31")) {
  b2_avec_maintien(b2_avec_tardifs(list(
    version_plan = 1L, arrete = arrete,
    perimetre = list(garanties = "deces", referentiels = "comptes_sociaux", segmentations = list()),
    tables = list(
      mortalite_tarif = list(identifiant = "mortalite_fictive_b2", empreinte = tables$mortalite_tarif$origine$empreinte,
                             statut = "fictive", hors_axes = "refus"),
      serie_tme = list(identifiant = "tme_fictive_b2", empreinte = tables$serie_tme$origine$empreinte, statut = "fictive",
                       hors_axes = "refus", decalage_publication_mois = 1L)),
    taux = list(deces = list(provision_mathematique_temporaire_deces = list(comptes_sociaux = 0.02))),
    frais = list(deces = list(
      sinistres_declares_non_regles = list(comptes_sociaux = list(taux_chargement_psap = 0)),
      capitaux_non_reclames = list(comptes_sociaux = list(taux_chargement_psap = 0)),
      provision_mathematique_temporaire_deces = list(comptes_sociaux = list(
        taux_chargement_gestion = 0, taux_chargement_acquisition = 0, taux_chargement_cotisation = 0)))),
    revalorisation = list(capital_deces = list(taux_par_annee = c(`2024` = 0.03, `2025` = 0.024), prorata = "simple")),
    conventions = list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme",
                       fractionnement = "echeances_exactes", decompte_jours = "exact_exact"),
    postes = list(deces = list(
      sinistres_declares_non_regles = list(methode = "capital_dossier", parametres = list(
        taux_sans_suite = 0, probabilite_reconnaissance_iad = 1,
        structure_familiale = list(taux_conjoint = 1, nombre_enfants = 2),
        age_limite_enfant_majoration = 26L, liens_conjoint_majoration = c("conjoint", "partenaire_pacs", "concubin"))),
      capitaux_non_reclames = list(methode = "capital_revalorise", parametres = list(
        critere = "beneficiaire_non_identifie", taux_sans_suite = 0, probabilite_reconnaissance_iad = 1,
        structure_familiale = list(taux_conjoint = 1, nombre_enfants = 2),
        age_limite_enfant_majoration = 26L, liens_conjoint_majoration = c("conjoint", "partenaire_pacs", "concubin"))),
      provision_mathematique_temporaire_deces = list(
        individuel = list(methode = "prospective_prime_pure", parametres = list(pas = "an", paiement_capital = "fin_pas",
                                                                                plancher = "par_contrat")),
        collectif = list(methode = "prorata_cotisation", parametres = list())))),
    donnees = list(), restitution = list(echeanciers = "aucun", triangles = "aucun"), liens = list(), graine = 1L)),
    "maintien_deces_decompose", tables)
}

# Base du capital décès (cas R1 à R7 du § 7.4) : contrat collectif CT1, garantie deces GS1
# (taux_capital 2, majorations 0,5 et 0,25), assuré AS1 affilié (salaire 30 000), décès SI1
# le 2024-07-01, connu le 2024-09-01, dossier DO1 ; `capital` : montant du fixation_capital
# (NA : dossier ouvert, sans fixation) ; `instruction` : date d'instruction (NA : non
# instruit) ; `paiements` : data.frame (date, montant) de prestations capital ; `qualite` :
# qualité du bénéficiaire BE1 ; extraction au 2026-03-31.
b2_base_capital <- function(capital = 100000, instruction = D("2024-09-10"), paiements = NULL,
                            qualite = "conjoint_survivant", extraction = D("2026-03-31")) {
  ev <- if (is.na(capital)) b2_tab("evenements") else
    b2_tab("evenements", id_evenement = "EV1", id_sinistre = "SI1", id_dossier = "DO1", type_evenement = "fixation_capital",
           date_effet = D("2024-09-15"), date_saisie = D("2024-09-16"), montant = capital)
  pr <- if (is.null(paiements)) b2_tab("prestations") else
    b2_tab("prestations", id_prestation = paste0("PR", seq_len(nrow(paiements))), id_dossier = "DO1",
           type_prestation = "capital", nature_mouvement = "paiement", date_reglement = paiements$date,
           montant = paiements$montant, date_saisie = paiements$date)
  list(
    extraction = b2_tab("extraction", date_extraction = extraction, debut_historique = D("2017-01-01"),
                        type_organisme = "societe_assurance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD1"),
    contrats = b2_tab("contrats", id_contrat = "CT1", nature_contrat = "collectif_obligatoire", id_adherent = "AD1",
                      date_effet = D("2020-01-01"), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                      tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D("2020-01-01")),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = "GS1", id_contrat = "CT1",
                                  code_garantie = "deces", college = "ensemble", date_effet = D("2020-01-01"),
                                  type_assiette = "salaire_reference", option_iad = FALSE, periodicite_cotisation = "annuelle",
                                  clause_type_beneficiaire = "conjoint_enfants_heritiers", maintien_deces = FALSE),
    parametres = b2_tab("parametres", id_garantie_souscrite = "GS1",
                        parametre = c("taux_capital", "age_fin_garantie", "majoration_conjoint", "majoration_enfant"),
                        valeur = c(2, 67, 0.5, 0.25)),
    assures = b2_tab("assures", id_assure = "AS1", sexe = "M", date_naissance = D("1980-01-01")),
    affiliations = b2_tab("affiliations", id_affiliation = "AF1", id_assure = "AS1", id_contrat = "CT1", college = "ensemble",
                          type_affiliation = "cotisant", date_debut = D("2020-01-01"), date_saisie = D("2020-01-05"),
                          salaire_reference = 30000),
    famille = b2_tab("famille", id_membre = c("ME1", "ME2", "ME3"), id_assure = "AS1", lien = c("conjoint", "enfant", "enfant"),
                     sexe = c("F", "M", "F"), date_naissance = D(c("1982-05-01", "2014-01-01", "1997-01-01")),
                     id_sinistre = "SI1", date_saisie = D("2024-09-10")),
    sinistres = b2_tab("sinistres", id_sinistre = "SI1", id_assure = "AS1", nature_sinistre = "deces",
                       date_survenance = D("2024-07-01"), date_declaration = D("2024-09-01"), date_instruction = instruction,
                       canal_declaration = "beneficiaire", gestionnaire = "interne", date_saisie = D("2024-09-02")),
    dossiers = b2_tab("dossiers", id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "GS1",
                      date_ouverture = D("2024-09-03")),
    beneficiaires = b2_tab("beneficiaires", id_beneficiaire = "BE1", id_dossier = "DO1",
                           id_membre = if (qualite == "conjoint_survivant") "ME1" else NA_character_, qualite = qualite, part = 1,
                           date_saisie = D("2024-09-10")),
    rentes = b2_tab("rentes"),
    evenements = ev,
    prestations = pr,
    cotisations = b2_tab("cotisations"))
}

# Base de P3 (cas T1 à T7 du § 7.4) : contrat individuel CT2 (effet 2024-01-01, terme
# 2027-01-01), garantie deces GS2 (capital_forfaitaire 100 000, age_fin_garantie 70,
# taux_technique_tarif 0,02 ; `periodicite` "unique" ou "annuelle" ; `prime` : prime_periodique),
# assuré AS2 né le 1984-01-01 ; contrat collectif CT3, garantie deces GS3, cotisation CO1
# (`cotisation` : data.frame (debut, fin, montant, et mouvement : date du mouvement, le début
# de période à défaut), NULL : aucune) ; extraction au 2026-03-31.
b2_base_p3 <- function(periodicite = "unique", prime = NA_real_, tarif = 0.02, cotisation = NULL,
                       extraction = D("2026-03-31")) {
  par <- data.frame(parametre = c("capital_forfaitaire", "age_fin_garantie"), valeur = c(100000, 70))
  if (!is.na(prime)) par <- rbind(par, data.frame(parametre = "prime_periodique", valeur = prime))
  co <- if (is.null(cotisation)) b2_tab("cotisations") else
    b2_tab("cotisations", id_cotisation = paste0("CO", seq_len(nrow(cotisation))), id_garantie_souscrite = "GS3",
           nature_mouvement = "emission", debut_periode = cotisation$debut, fin_periode = cotisation$fin,
           date_mouvement = if (is.null(cotisation$mouvement)) cotisation$debut else cotisation$mouvement,
           montant = cotisation$montant)
  list(
    extraction = b2_tab("extraction", date_extraction = extraction, debut_historique = D("2017-01-01"),
                        type_organisme = "societe_assurance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "AD3"),
    contrats = b2_tab("contrats", id_contrat = c("CT2", "CT3"), nature_contrat = c("individuel", "collectif_obligatoire"),
                      id_adherent = c(NA, "AD3"), id_assure = c("AS2", NA), date_effet = D(c("2024-01-01", "2020-01-01")),
                      date_terme = D(c("2027-01-01", NA)), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                      tacite_reconduction = c(FALSE, TRUE), gestionnaire = "interne",
                      date_debut_gestion = D(c("2024-01-01", "2020-01-01"))),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = c("GS2", "GS3"), id_contrat = c("CT2", "CT3"),
                                  code_garantie = "deces", college = "ensemble", date_effet = D(c("2024-01-01", "2020-01-01")),
                                  type_assiette = c("forfait", "salaire_reference"), option_iad = FALSE,
                                  periodicite_cotisation = c(periodicite, "annuelle"), taux_technique_tarif = as.numeric(c(tarif, NA)),
                                  clause_type_beneficiaire = "conjoint_enfants_heritiers", maintien_deces = c(NA, FALSE)),
    parametres = b2_tab("parametres", id_garantie_souscrite = c(rep("GS2", nrow(par)), "GS3", "GS3"),
                        parametre = c(par$parametre, "taux_capital", "age_fin_garantie"), valeur = c(par$valeur, 2, 67)),
    assures = b2_tab("assures", id_assure = "AS2", sexe = "M", date_naissance = D("1984-01-01")),
    affiliations = b2_tab("affiliations"),
    famille = b2_tab("famille"),
    sinistres = b2_tab("sinistres"),
    dossiers = b2_tab("dossiers"),
    beneficiaires = b2_tab("beneficiaires"),
    rentes = b2_tab("rentes"),
    evenements = b2_tab("evenements"),
    prestations = b2_tab("prestations"),
    cotisations = co)
}

# Vue à l'arrêté d'une base de test (vue_a_date(), conventions du plan).
b2_vue <- function(base, arrete, declarations = NULL, conventions = list(age = "revolu")) {
  b2_ns$vue_a_date(base, arrete, declarations, conventions)
}

# Base construite `construite-deces-02` (spécification de B2, § 7.8.1, erratum v1.0.8 ; ADR
# 0011, points 11 à 13) : base fictive écrite à la main, sans loi vraie ni graine, qui réunit
# sous des identifiants distincts (suffixe = nom du cas) les dossiers de R1, R3, R4, R5 (a) et
# R5 (b) (contrat collectif CTC1, garantie GSC1), les contrats individuels de T1 (CTI1, prime
# unique) et de T3 / T5 (CTI3, primes annuelles, prime_periodique 2 300), les cotisations de T7
# (COC1) et T7 bis (COC2) ; valeurs de b2_base_capital() et de b2_base_p3(). Quinze tables du
# dictionnaire 1.6. Référencée, elle ne change pas en place : une base modifiée prend le numéro suivant.
# Remplace `construite-deces-01` (dictionnaire 1.5, lisible à a5e8970 ; #60, commit 60a, M678) :
# mêmes valeurs, sauf extraction.version_dictionnaire (1.6) et la colonne
# garanties_souscrites.maintien_deces (FALSE pour GSC1, garantie deces du contrat collectif ;
# manquante pour GSI1 et GSI3, contrats individuels ; dictionnaire 1.6, P6 ; spécification
# `donnees` v1.9, § 9.7, précision 2).
b2_base_construite_deces_02 <- function() {
  cas <- c("R1", "R3", "R4", "R5A", "R5B")
  fixes <- c("R1", "R3", "R4")
  n <- length(cas)
  list(
    extraction = b2_tab("extraction", date_extraction = D("2026-03-31"), debut_historique = D("2017-01-01"),
                        type_organisme = "societe_assurance", version_dictionnaire = "1.6", devise = "EUR"),
    adherents = b2_tab("adherents", id_adherent = "ADC1"),
    contrats = b2_tab("contrats", id_contrat = c("CTC1", "CTI1", "CTI3"),
                      nature_contrat = c("collectif_obligatoire", "individuel", "individuel"),
                      id_adherent = c("ADC1", NA, NA), id_assure = c(NA, "ASI1", "ASI3"),
                      date_effet = D(c("2020-01-01", "2024-01-01", "2024-01-01")),
                      date_terme = D(c(NA, "2027-01-01", "2027-01-01")), mois_echeance = 1L, jour_echeance = 1L,
                      preavis_mois = 2L, tacite_reconduction = c(TRUE, FALSE, FALSE), gestionnaire = "interne",
                      date_debut_gestion = D(c("2020-01-01", "2024-01-01", "2024-01-01"))),
    garanties_souscrites = b2_tab("garanties_souscrites", id_garantie_souscrite = c("GSC1", "GSI1", "GSI3"),
                                  id_contrat = c("CTC1", "CTI1", "CTI3"), code_garantie = "deces", college = "ensemble",
                                  date_effet = D(c("2020-01-01", "2024-01-01", "2024-01-01")),
                                  type_assiette = c("salaire_reference", "forfait", "forfait"), option_iad = FALSE,
                                  periodicite_cotisation = c("annuelle", "unique", "annuelle"),
                                  taux_technique_tarif = c(NA, 0.02, 0.02),
                                  clause_type_beneficiaire = "conjoint_enfants_heritiers", maintien_deces = c(FALSE, NA, NA)),
    parametres = b2_tab("parametres",
                        id_garantie_souscrite = c(rep("GSC1", 4L), rep("GSI1", 2L), rep("GSI3", 3L)),
                        parametre = c("taux_capital", "age_fin_garantie", "majoration_conjoint", "majoration_enfant",
                                      "capital_forfaitaire", "age_fin_garantie",
                                      "capital_forfaitaire", "age_fin_garantie", "prime_periodique"),
                        valeur = c(2, 67, 0.5, 0.25, 100000, 70, 100000, 70, 2300)),
    assures = b2_tab("assures", id_assure = c(paste0("AS", cas), "ASI1", "ASI3"), sexe = "M",
                     date_naissance = D(c(rep("1980-01-01", n), "1984-01-01", "1984-01-01"))),
    affiliations = b2_tab("affiliations", id_affiliation = paste0("AF", cas), id_assure = paste0("AS", cas),
                          id_contrat = "CTC1", college = "ensemble", type_affiliation = "cotisant",
                          date_debut = D("2020-01-01"), date_saisie = D("2020-01-05"), salaire_reference = 30000),
    famille = b2_tab("famille", id_membre = paste0("ME", rep(cas, each = 3L), 1:3), id_assure = paste0("AS", rep(cas, each = 3L)),
                     lien = rep(c("conjoint", "enfant", "enfant"), n), sexe = rep(c("F", "M", "F"), n),
                     date_naissance = D(rep(c("1982-05-01", "2014-01-01", "1997-01-01"), n)),
                     id_sinistre = paste0("SI", rep(cas, each = 3L)), date_saisie = D("2024-09-10")),
    sinistres = b2_tab("sinistres", id_sinistre = paste0("SI", cas), id_assure = paste0("AS", cas), nature_sinistre = "deces",
                       date_survenance = D("2024-07-01"), date_declaration = D("2024-09-01"),
                       date_instruction = D(ifelse(cas == "R5B", NA, "2024-09-10")), canal_declaration = "beneficiaire",
                       gestionnaire = "interne", date_saisie = D("2024-09-02")),
    dossiers = b2_tab("dossiers", id_dossier = paste0("DO", cas), id_sinistre = paste0("SI", cas),
                      id_garantie_souscrite = "GSC1", date_ouverture = D("2024-09-03")),
    beneficiaires = b2_tab("beneficiaires", id_beneficiaire = paste0("BE", cas), id_dossier = paste0("DO", cas),
                           id_membre = ifelse(cas == "R4", NA, paste0("ME", cas, "1")),
                           qualite = ifelse(cas == "R4", "non_identifie", "conjoint_survivant"), part = 1,
                           date_saisie = D("2024-09-10")),
    rentes = b2_tab("rentes"),
    evenements = b2_tab("evenements", id_evenement = paste0("EV", fixes), id_sinistre = paste0("SI", fixes),
                        id_dossier = paste0("DO", fixes), type_evenement = "fixation_capital",
                        date_effet = D("2024-09-15"), date_saisie = D("2024-09-16"), montant = 100000),
    prestations = b2_tab("prestations", id_prestation = "PRR3", id_dossier = "DOR3", type_prestation = "capital",
                         nature_mouvement = "paiement", date_reglement = D("2025-03-01"), montant = 40000,
                         date_saisie = D("2025-03-01")),
    cotisations = b2_tab("cotisations", id_cotisation = c("COC1", "COC2"), id_garantie_souscrite = "GSC1",
                         nature_mouvement = "emission", debut_periode = D(c("2025-07-01", "2024-07-01")),
                         fin_periode = D(c("2026-06-30", "2025-06-30")),
                         date_mouvement = D(c("2025-07-01", "2024-07-01")), montant = 1200))
}
