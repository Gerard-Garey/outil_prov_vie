# Tests unitaires du module `plan` (R/plan.R ; spécification de B2, § 2 et § 7.1, critères
# (1.2) à (1.9)). Exécuté par tests/test_unitaires.R : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini.

ns <- asNamespace("provie")
refus_de <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) e)
# Refus de motif `motif` dont le message nomme `chemin`.
verifier_chemin <- function(nom, expr, motif, chemin) {
  r <- refus_de(expr)
  verifier(nom, !is.null(r) && identical(r$motif, motif) && grepl(chemin, conditionMessage(r), fixed = TRUE) &&
             identical(r$attendu, chemin))
}

# Plan minimal de B2 (spécification de B2, § 7.5) ; empreintes de forme valide (aucune table
# n'est lue par le module plan). Les valeurs familiales sont des valeurs de test. Poste des
# tardifs déclaré par b2_avec_tardifs() (tests/b2_bases.R, spécification de B3b, § D.13), poste du
# maintien de la garantie décès par b2_avec_maintien() (spécification de B5c, § 10.4 ; #414).
source(file.path(racine, "tests", "b2_bases.R"))
TABLES_MIN <- b2_tables()
plan_min <- function(methode = "maintien_deces_decompose") b2_avec_maintien(b2_avec_tardifs(list(
  version_plan = 1L, arrete = as.Date("2025-12-31"),
  perimetre = list(garanties = "deces", referentiels = "comptes_sociaux", segmentations = list()),
  tables = list(
    mortalite_tarif = list(identifiant = "mortalite_fictive_b2", empreinte = strrep("a", 32), statut = "fictive",
                           hors_axes = "refus"),
    serie_tme = list(identifiant = "tme_fictive_b2", empreinte = strrep("b", 32), statut = "fictive", hors_axes = "refus",
                     decalage_publication_mois = 1L)),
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
      individuel = list(methode = "prospective_prime_pure",
                        parametres = list(pas = "an", paiement_capital = "fin_pas", plancher = "par_contrat")),
      collectif = list(methode = "prorata_cotisation", parametres = list())))),
  donnees = list(), restitution = list(echeanciers = "aucun", triangles = "aucun"), liens = list(), graine = 1L)), methode, TABLES_MIN)

# Altère le plan minimal : `f` reçoit le plan et le rend modifié.
alt <- function(f) f(plan_min())
P1 <- c("postes", "deces", "sinistres_declares_non_regles")
P2 <- c("postes", "deces", "capitaux_non_reclames")
P3 <- c("postes", "deces", "provision_mathematique_temporaire_deces")
sans <- function(p, chemin) { p[[chemin]] <- NULL; p }
avec <- function(p, chemin, valeur) { p[[chemin]] <- valeur; p }

section("plan : plan minimal de B2 (critère 1.2)")

v <- valider_plan(plan_min())
verifier("valider_plan() rend le plan, classe plan_calcul", inherits(v, "plan_calcul") &&
           identical(unclass(v), plan_min()))
verifier("valider_plan() d'un plan déjà de classe plan_calcul : inchangé", identical(valider_plan(v), v))
cp <- canoniser_plan(plan_min())
verifier_egal("plan canonique : sections dans l'ordre du point 17", names(cp), ns$SECTIONS_PLAN)
verifier_egal("plan canonique : vecteurs-ensembles triés",
              cp$postes$deces$sinistres_declares_non_regles$parametres$liens_conjoint_majoration,
              c("concubin", "conjoint", "partenaire_pacs"))
verifier_egal("plan canonique : taux_par_annee en liste nommée triée par année",
              cp$revalorisation$capital_deces$taux_par_annee, list(`2024` = 0.03, `2025` = 0.024))
verifier_egal("plan canonique : postes (clés libres) triés", names(cp$postes$deces),
              sort(names(plan_min()$postes$deces), method = "radix"))
verifier_egal("plan canonique : champs de P3 dans l'ordre du catalogue", names(cp$postes$deces$provision_mathematique_temporaire_deces),
              c("individuel", "collectif"))
verifier("plan canonique : canoniser_plan() idempotent", identical(canoniser_plan(cp), cp))
verifier("taux technique taux_tarif admis",
         inherits(valider_plan(avec(plan_min(), c("taux", "deces", "provision_mathematique_temporaire_deces",
                                                  "comptes_sociaux"), "taux_tarif")), "plan_calcul"))
verifier("prospective_prime_declaree admise", inherits(valider_plan(avec(plan_min(), c(P3, "individuel", "methode"),
                                                                         "prospective_prime_declaree")), "plan_calcul"))
verifier("segmentations des quatre règles admises en B2 (contrat, nature_contrat, ligne_activite avec correspondance couvrant le périmètre, annee_survenance) : admises (critère 1.4, erratum v1.0.12)",
         inherits(valider_plan(avec(plan_min(), c("perimetre", "segmentations"),
                                    list(lob = list(regle = "ligne_activite", correspondance = list(deces = "32"),
                                                    segment_non_determine = "nd"),
                                         par_contrat = list(regle = "contrat", segment_non_determine = "nd"),
                                         nc = list(regle = "nature_contrat", segment_non_determine = "nd"),
                                         an = list(regle = "annee_survenance")))), "plan_calcul"))
# C89-1 (#89, erratum v1.0.26, M849 ; avant : plan_invalide, « règle de segmentation reportée
# après B2 ») : les quatre règles admises avec leur entrée segment_non_determine, canonisée
seg_nd <- list(ad = list(regle = "adherent", segment_non_determine = "sans_adherent"),
               co = list(segment_non_determine = "sans_college", regle = "college"),
               ge = list(regle = "gestionnaire", segment_non_determine = "nd"),
               se = list(regle = "secteur_activite", segment_non_determine = "nd"))
p_nd <- avec(plan_min(), c("perimetre", "segmentations"), seg_nd)
v_nd <- tryCatch(valider_plan(p_nd), refus_provie = function(e) e)
verifier("C89-1 : segmentations adherent, college, gestionnaire et secteur_activite avec segment_non_determine : admises, entrées canonisées (regle, segment_non_determine) ; aller-retour ecrire_plan() / lire_plan()",
         inherits(v_nd, "plan_calcul") &&
           identical(unname(lapply(canoniser_plan(v_nd)$perimetre$segmentations, names)), rep(list(c("regle", "segment_non_determine")), 4L)) &&
           identical(v_nd$perimetre$segmentations$co$segment_non_determine, "sans_college") &&
           identical(lire_plan(ecrire_plan(p_nd)), canoniser_plan(v_nd)))

verifier("restitution des échéanciers par identifiants admise",
         inherits(valider_plan(avec(plan_min(), c("restitution", "echeanciers"), c("DO2", "DO1"))), "plan_calcul"))
# Entrées connues du schéma mais non lues par le périmètre : admises et canonisées (§ 2.3).
p <- plan_min()
p$conventions$limite_age <- list(age = "revolu", regle = "depassement")
p[[c(P1, "parametres", "delai_reglement_jours")]] <- 30
p$revalorisation$capital_deces$taux_futur <- 0.02
p$revalorisation$capital_deces$duree_sans_depot_annees <- 10
p[[c(P2, "parametres", "mois_sans_evenement")]] <- 12L
cpn <- canoniser_plan(p)
verifier("entrées connues non lues (limite_age, delai_reglement_jours, taux_futur, duree_sans_depot_annees, mois_sans_evenement) : admises",
         inherits(valider_plan(p), "plan_calcul"))
verifier("entrées connues non lues : canonisées (ordre du schéma, double entier en integer)",
         identical(names(cpn$conventions$limite_age), c("regle", "age")) &&
           identical(cpn[[c(P1, "parametres", "delai_reglement_jours")]], 30L) &&
           identical(names(cpn$revalorisation$capital_deces), c("taux_par_annee", "prorata", "taux_futur", "duree_sans_depot_annees")) &&
           identical(names(cpn[[c(P2, "parametres")]])[1:2], c("critere", "mois_sans_evenement")))

section("plan : plan_incomplet, le message nomme le chemin (critère 1.3)")

incomplet <- function(nom, p, chemin) verifier_chemin(nom, valider_plan(p), "plan_incomplet", chemin)
for (s in ns$SECTIONS_PLAN) incomplet(paste("section absente :", s), sans(plan_min(), s), s)
for (e in c("age", "instant_date", "repartition_annee", "fractionnement", "decompte_jours")) {
  incomplet(paste0("conventions$", e), sans(plan_min(), c("conventions", e)), paste0("conventions$", e))
}
incomplet("perimetre$segmentations", sans(plan_min(), c("perimetre", "segmentations")), "perimetre$segmentations")
incomplet("revalorisation$capital_deces (P1 et P2 au périmètre)", sans(plan_min(), c("revalorisation", "capital_deces")),
          "revalorisation$capital_deces")
incomplet("revalorisation$capital_deces$prorata", sans(plan_min(), c("revalorisation", "capital_deces", "prorata")),
          "revalorisation$capital_deces$prorata")
incomplet("revalorisation$capital_deces$taux_par_annee",
          sans(plan_min(), c("revalorisation", "capital_deces", "taux_par_annee")), "revalorisation$capital_deces$taux_par_annee")
incomplet("tables$serie_tme (deces en comptes sociaux)", sans(plan_min(), c("tables", "serie_tme")), "tables$serie_tme")
incomplet("tables$serie_tme$decalage_publication_mois",
          sans(plan_min(), c("tables", "serie_tme", "decalage_publication_mois")), "tables$serie_tme$decalage_publication_mois")
incomplet("tables$mortalite_tarif avec prospective_prime_pure", sans(plan_min(), c("tables", "mortalite_tarif")),
          "tables$mortalite_tarif")
incomplet("tables$mortalite_tarif avec prospective_prime_declaree",
          sans(avec(plan_min(), c(P3, "individuel", "methode"), "prospective_prime_declaree"), c("tables", "mortalite_tarif")),
          "tables$mortalite_tarif")
incomplet("tables$mortalite_tarif$empreinte (obligatoire en B2)", sans(plan_min(), c("tables", "mortalite_tarif", "empreinte")),
          "tables$mortalite_tarif$empreinte")
incomplet("taux de P3 avec une méthode prospective", avec(plan_min(), "taux", list()), "taux$deces")
incomplet("taux de P3, référentiel comptes_sociaux",
          avec(plan_min(), c("taux", "deces", "provision_mathematique_temporaire_deces"), list()),
          "taux$deces$provision_mathematique_temporaire_deces$comptes_sociaux")
for (m in c("capital_dossier_reglement", "capital_revalorise_reglement")) {
  poste <- if (m == "capital_dossier_reglement") P1 else P2
  p <- avec(plan_min(), c(poste, "methode"), m)
  if (m == "capital_dossier_reglement") p[[c(P1, "parametres", "delai_reglement_jours")]] <- 30L
  if (m == "capital_revalorise_reglement") p$revalorisation$capital_deces$duree_sans_depot_annees <- 10L
  incomplet(paste("revalorisation$capital_deces$taux_futur avec", m), p, "revalorisation$capital_deces$taux_futur")
}
p <- avec(plan_min(), c(P2, "methode"), "capital_revalorise_reglement")
p$revalorisation$capital_deces$taux_futur <- 0.02
incomplet("duree_sans_depot_annees avec capital_revalorise_reglement", p, "revalorisation$capital_deces$duree_sans_depot_annees")
p <- avec(plan_min(), c(P1, "methode"), "capital_dossier_reglement")
p$revalorisation$capital_deces$taux_futur <- 0.02
incomplet("delai_reglement_jours avec capital_dossier_reglement", p,
          "postes$deces$sinistres_declares_non_regles$parametres$delai_reglement_jours")
incomplet("poste du catalogue non déclaré", sans(plan_min(), P2), "postes$deces$capitaux_non_reclames")
incomplet("postes$deces (garantie du périmètre)", avec(plan_min(), "postes", list()), "postes$deces")
incomplet("critère de P2", sans(plan_min(), c(P2, "parametres", "critere")),
          "postes$deces$capitaux_non_reclames$parametres$critere")
incomplet("mois_sans_evenement avec le critère sans_evenement",
          avec(plan_min(), c(P2, "parametres", "critere"), c("sans_evenement", "beneficiaire_non_identifie")),
          "postes$deces$capitaux_non_reclames$parametres$mois_sans_evenement")
for (e in c("taux_sans_suite", "probabilite_reconnaissance_iad", "structure_familiale", "age_limite_enfant_majoration",
            "liens_conjoint_majoration")) {
  for (poste in list(P1, P2)) {
    incomplet(paste0(poste[3L], " : ", e), sans(plan_min(), c(poste, "parametres", e)),
              paste(c(poste, "parametres", e), collapse = "$"))
  }
}
incomplet("structure_familiale$nombre_enfants", sans(plan_min(), c(P1, "parametres", "structure_familiale", "nombre_enfants")),
          "postes$deces$sinistres_declares_non_regles$parametres$structure_familiale$nombre_enfants")
for (e in c("pas", "paiement_capital", "plancher")) {
  incomplet(paste("P3 individuel :", e), sans(plan_min(), c(P3, "individuel", "parametres", e)),
            paste(c(P3, "individuel", "parametres", e), collapse = "$"))
}
incomplet("méthode de P3 collectif", sans(plan_min(), c(P3, "collectif", "methode")),
          "postes$deces$provision_mathematique_temporaire_deces$collectif$methode")
incomplet("champ collectif de P3", sans(plan_min(), c(P3, "collectif")), "postes$deces$provision_mathematique_temporaire_deces$collectif")
for (poste in c("sinistres_declares_non_regles", "capitaux_non_reclames")) {
  incomplet(paste("frais : taux_chargement_psap de", poste),
            sans(plan_min(), c("frais", "deces", poste, "comptes_sociaux", "taux_chargement_psap")),
            paste0("frais$deces$", poste, "$comptes_sociaux$taux_chargement_psap"))
}
FP3 <- c("frais", "deces", "provision_mathematique_temporaire_deces", "comptes_sociaux")
incomplet("taux_chargement_gestion avec prospective_prime_declaree",
          sans(avec(plan_min(), c(P3, "individuel", "methode"), "prospective_prime_declaree"), c(FP3, "taux_chargement_gestion")),
          paste(c(FP3, "taux_chargement_gestion"), collapse = "$"))
for (e in c("taux_chargement_gestion", "taux_chargement_acquisition", "taux_chargement_cotisation")) {
  incomplet(paste("frais de P3 :", e), sans(plan_min(), c(FP3, e)), paste(c(FP3, e), collapse = "$"))
}
verifier("prospective_prime_declaree : taux_chargement_acquisition non exigé",
         inherits(valider_plan(sans(avec(plan_min(), c(P3, "individuel", "methode"), "prospective_prime_declaree"),
                                    c(FP3, "taux_chargement_acquisition"))), "plan_calcul"))
incomplet("correspondance d'une segmentation ligne_activite",
          avec(plan_min(), c("perimetre", "segmentations"), list(lob = list(regle = "ligne_activite"))),
          "perimetre$segmentations$lob$correspondance")
incomplet("restitution$triangles", sans(plan_min(), c("restitution", "triangles")), "restitution$triangles")
# C89-1 : segment_non_determine manquant (un témoin par règle) : plan_incomplet qui nomme le chemin
for (regle in c("adherent", "secteur_activite", "college", "gestionnaire")) {
  incomplet(paste0("C89-1 : segment_non_determine d'une segmentation de règle ", regle),
            avec(plan_min(), c("perimetre", "segmentations"), list(s1 = list(regle = regle))),
            "perimetre$segmentations$s1$segment_non_determine")
}

section("plan : plan_invalide (critère 1.4)")

invalide <- function(nom, p, chemin = NULL) {
  if (is.null(chemin)) verifier_refus(nom, valider_plan(p), "plan_invalide")
  else verifier_chemin(nom, valider_plan(p), "plan_invalide", chemin)
}
# C89-1 (#89, erratum v1.0.26 ; avant : un témoin par règle du refus « règle de segmentation
# reportée après B2 », erratum v1.0.12) : segment_non_determine vide, blanc (classe fermée des
# blancs), non chaîne, ou déclaré pour une règle sans segment désigné : plan_invalide qui nomme
# le chemin
for (regle in c("adherent", "secteur_activite", "college", "gestionnaire")) {
  for (lib in list("", " \t", NA_character_, 1L, c("a", "b"))) {
    invalide(paste0("C89-1 : segment_non_determine ", deparse(lib), " d'une segmentation de règle ", regle),
             avec(plan_min(), c("perimetre", "segmentations"), list(s1 = list(regle = regle, segment_non_determine = lib))),
             "perimetre$segmentations$s1$segment_non_determine")
  }
}
# C256 (#256 ; spécification de B2, § 2.2 et critère (1.4), erratum v1.0.32, M952, M953) : un
# libellé de correspondance d'une segmentation ligne_activite passe par le validateur de
# segment_non_determine. Vide ou blanc : plan_invalide qui nomme le chemin, message « chaîne non
# blanche attendue » pour les blancs ; aucun retrait des blancs (" prev" admis). Avant (mesuré sur
# bf4d7d3) : "  ", "\t" et "\n" admis par .v_chaine()
p_la <- function(lib) avec(plan_min(), c("perimetre", "segmentations"),
                           list(la = list(regle = "ligne_activite", correspondance = list(deces = lib), segment_non_determine = "nd")))
CHEMIN_LA <- "perimetre$segmentations$la$correspondance$deces"
for (lib in c("  ", "\t", "\n")) {
  r <- refus_de(valider_plan(p_la(lib)))
  verifier_egal(paste0("C256 : correspondance ", deparse(lib), " d'une segmentation ligne_activite : plan_invalide, chemin de la garantie, chaîne non blanche attendue"),
                if (is.null(r)) NULL else list(r$motif, r$attendu, grepl("cha\u00eene non blanche attendue", conditionMessage(r), fixed = TRUE)),
                list("plan_invalide", CHEMIN_LA, TRUE))
}
invalide("C256 : correspondance \"\" d'une segmentation ligne_activite (refus inchangé)", p_la(""), CHEMIN_LA)
verifier("C256 : correspondance \"prev\" et \" prev\" admises, libellé gardé sans retrait des blancs",
         identical(lapply(c("prev", " prev"), function(lib) valider_plan(p_la(lib))$perimetre$segmentations$la$correspondance$deces),
                   list("prev", " prev")))
invalide("C89-1 : segment_non_determine déclaré pour la règle annee_survenance (entrée inconnue)",
         avec(plan_min(), c("perimetre", "segmentations"), list(s1 = list(regle = "annee_survenance", segment_non_determine = "nd"))),
         "perimetre$segmentations$s1$segment_non_determine")
invalide("règle de segmentation hors du schéma", avec(plan_min(), c("perimetre", "segmentations"), list(s1 = list(regle = "inconnue"))),
         "perimetre$segmentations$s1$regle")
r <- refus_de(valider_plan(avec(plan_min(), c("perimetre", "referentiels"), c("comptes_sociaux", "solvabilite_2"))))
verifier("solvabilite_2 au périmètre : plan_invalide, aucune méthode de meilleure estimation avant B6",
         !is.null(r) && r$motif == "plan_invalide" && grepl("avant B6", conditionMessage(r), fixed = TRUE))
r <- refus_de(valider_plan(avec(plan_min(), c(P3, "individuel", "methode"), "retrospective")))
verifier("méthode témoin (retrospective) déclarée : plan_invalide, méthode témoin, non option",
         !is.null(r) && r$motif == "plan_invalide" &&
           grepl("m\u00e9thode t\u00e9moin, non option", conditionMessage(r), fixed = TRUE))
invalide("méthode témoin sur un autre poste", avec(plan_min(), c(P1, "methode"), "retrospective"),
         "postes$deces$sinistres_declares_non_regles$methode")
invalide("méthode hors des options du catalogue", avec(plan_min(), c(P1, "methode"), "capital_revalorise"),
         "postes$deces$sinistres_declares_non_regles$methode")
invalide("doublon dans perimetre$garanties", avec(plan_min(), c("perimetre", "garanties"), c("deces", "deces")),
         "perimetre$garanties")
# tous les codes du dictionnaire sont au catalogue depuis le rang 4b de B6 (#430) : code étranger
invalide("garantie hors du catalogue", avec(plan_min(), c("perimetre", "garanties"), "garantie_etrangere"), "perimetre$garanties")
invalide("entrée inconnue au premier niveau", avec(plan_min(), "options", list()), "options")
# série TME : hors_axes `refus` seul (§ 2.2, § 3.5, erratum v1.0.15) ; témoin : derniere_valeur
# reste admise pour une autre table (mortalite_tarif).
invalide("tables$serie_tme$hors_axes = derniere_valeur (aucune valeur supposée hors de la série)",
         avec(plan_min(), c("tables", "serie_tme", "hors_axes"), "derniere_valeur"), "tables$serie_tme$hors_axes")
verifier("tables$mortalite_tarif$hors_axes = derniere_valeur : admise (témoin) ; tables$serie_tme$hors_axes = refus : admise",
         inherits(valider_plan(avec(plan_min(), c("tables", "mortalite_tarif", "hors_axes"), "derniere_valeur")), "plan_calcul") &&
           inherits(valider_plan(plan_min()), "plan_calcul"))
invalide("entrée inconnue dans les paramètres d'un poste", avec(plan_min(), c(P1, "parametres", "taux_sans_suite_bis"), 0),
         "postes$deces$sinistres_declares_non_regles$parametres$taux_sans_suite_bis")
invalide("entrée inconnue : taux d'un poste hors du schéma de B2",
         avec(plan_min(), c("taux", "deces", "sinistres_declares_non_regles"), list(comptes_sociaux = 0.01)),
         "taux$deces$sinistres_declares_non_regles")
invalide("entrée inconnue : decalage_publication_mois sur mortalite_tarif",
         avec(plan_min(), c("tables", "mortalite_tarif", "decalage_publication_mois"), 1L),
         "tables$mortalite_tarif$decalage_publication_mois")
invalide("usage de table inconnu", avec(plan_min(), c("tables", "incidence_iad"), plan_min()$tables$mortalite_tarif),
         "tables$incidence_iad")
invalide("instant_date = debut_journee", avec(plan_min(), c("conventions", "instant_date"), "debut_journee"),
         "conventions$instant_date")
invalide("triangles = tous", avec(plan_min(), c("restitution", "triangles"), "tous"), "restitution$triangles")
invalide("graine double non entier", avec(plan_min(), "graine", 7.5), "graine")
invalide("graine NA", avec(plan_min(), "graine", NA_integer_), "graine")
invalide("taux hors bornes (0,25)", avec(plan_min(), c("taux", "deces", "provision_mathematique_temporaire_deces", "comptes_sociaux"), 0.25),
         "taux$deces$provision_mathematique_temporaire_deces$comptes_sociaux")
invalide("taux hors bornes (-0,06)", avec(plan_min(), c("taux", "deces", "provision_mathematique_temporaire_deces", "comptes_sociaux"), -0.06),
         "taux$deces$provision_mathematique_temporaire_deces$comptes_sociaux")
invalide("taux : chaîne autre que taux_tarif",
         avec(plan_min(), c("taux", "deces", "provision_mathematique_temporaire_deces", "comptes_sociaux"), "taux_moyen"),
         "taux$deces$provision_mathematique_temporaire_deces$comptes_sociaux")
invalide("taux de revalorisation hors bornes", avec(plan_min(), c("revalorisation", "capital_deces", "taux_par_annee"),
                                                    c(`2024` = 0.3)), "revalorisation$capital_deces$taux_par_annee$2024")
invalide("taux_par_annee : année mal formée", avec(plan_min(), c("revalorisation", "capital_deces", "taux_par_annee"),
                                                    c(`24` = 0.03)), "revalorisation$capital_deces$taux_par_annee")
invalide("taux_par_annee non nommé", avec(plan_min(), c("revalorisation", "capital_deces", "taux_par_annee"), 0.03),
         "revalorisation$capital_deces$taux_par_annee")
invalide("integer là où un double est attendu (aucune conversion)", avec(plan_min(), c(P1, "parametres", "taux_sans_suite"), 0L),
         "postes$deces$sinistres_declares_non_regles$parametres$taux_sans_suite")
invalide("probabilité hors de [0 ; 1]", avec(plan_min(), c(P1, "parametres", "probabilite_reconnaissance_iad"), 1.5),
         "postes$deces$sinistres_declares_non_regles$parametres$probabilite_reconnaissance_iad")
invalide("taux_chargement_cotisation = 1 (domaine [0 ; 1[)", avec(plan_min(), c(FP3, "taux_chargement_cotisation"), 1),
         "frais$deces$provision_mathematique_temporaire_deces$comptes_sociaux$taux_chargement_cotisation")
invalide("age_limite_enfant_majoration hors de 0 à 30", avec(plan_min(), c(P1, "parametres", "age_limite_enfant_majoration"), 31L),
         "postes$deces$sinistres_declares_non_regles$parametres$age_limite_enfant_majoration")
invalide("doublon dans liens_conjoint_majoration (jamais retiré en silence)",
         avec(plan_min(), c(P1, "parametres", "liens_conjoint_majoration"), c("conjoint", "conjoint")),
         "postes$deces$sinistres_declares_non_regles$parametres$liens_conjoint_majoration")
invalide("critère hors liste", avec(plan_min(), c(P2, "parametres", "critere"), "anciennete"),
         "postes$deces$capitaux_non_reclames$parametres$critere")
invalide("paramètre de prorata_cotisation", avec(plan_min(), c(P3, "collectif", "parametres"), list(pas = "an")),
         "postes$deces$provision_mathematique_temporaire_deces$collectif$parametres$pas")
invalide("empreinte en majuscules", avec(plan_min(), c("tables", "serie_tme", "empreinte"), strrep("A", 32)),
         "tables$serie_tme$empreinte")
invalide("statut de table hors liste", avec(plan_min(), c("tables", "serie_tme", "statut"), "officielle"), "tables$serie_tme$statut")
invalide("decalage_publication_mois hors de 1 à 2", avec(plan_min(), c("tables", "serie_tme", "decalage_publication_mois"), 3L),
         "tables$serie_tme$decalage_publication_mois")
invalide("version_plan 2", avec(plan_min(), "version_plan", 2L), "version_plan")
invalide("arrete en chaîne", avec(plan_min(), "arrete", "2025-12-31"), "arrete")
invalide("segmentation nommée ensemble", avec(plan_min(), c("perimetre", "segmentations"), list(ensemble = list(regle = "contrat"))),
         "perimetre$segmentations$ensemble")
invalide("correspondance sur une règle autre que ligne_activite",
         avec(plan_min(), c("perimetre", "segmentations"), list(s = list(regle = "contrat", correspondance = list(deces = "32")))),
         "perimetre$segmentations$s$correspondance")
invalide("échéanciers : tous mêlé à un identifiant", avec(plan_min(), c("restitution", "echeanciers"), c("tous", "DO1")),
         "restitution$echeanciers")
invalide("liens non vide en B2", avec(plan_min(), "liens", list(l1 = list(garantie = "deces"))), "liens$l1")
invalide("valeur NULL", { p <- plan_min(); p["graine"] <- list(NULL); p }, "graine")
invalide("seuil inconnu du sous-schéma donnees", avec(plan_min(), "donnees", list(seuils = list(d99 = list(a = 1)))),
         "donnees$seuils$d99")
invalide("seuil au-delà des entiers de R (3e9) : refusé, jamais NA",
         avec(plan_min(), "donnees", list(seuils = list(d03g_delai_jours = list(contrats = 3e9)))),
         "donnees$seuils$d03g_delai_jours$contrats")
verifier_refus("sous-schéma donnees : rubrique inconnue (refus de lire_declarations())",
               valider_plan(avec(plan_min(), "donnees", list(regles = list()))), "plan_invalide")
verifier_refus("plan qui n'est pas une liste", valider_plan("plan"), "plan_invalide")
verifier_refus("plan d'une autre classe", valider_plan(structure(plan_min(), class = "autre")), "plan_invalide")
# Lien du catalogue entre deux garanties du périmètre, non déclaré (catalogue altéré).
k <- catalogue_garanties()
k$liens <- rbind(k$liens[k$liens$garantie == "deces", ],
                 data.frame(garantie = "deces", garantie_liee = "deces", lien = "double_effet", stringsAsFactors = FALSE))
verifier_refus("lien du catalogue entre deux garanties du périmètre non déclaré : lien_non_declare",
               ns$.canoniser(plan_min(), k, dictionnaire()), "lien_non_declare")

section("plan : canonisation (critère 1.5)")

o <- ecrire_plan(plan_min())
p <- plan_min()
p <- p[rev(names(p))]                                    # sections permutées
p$graine <- 1                                            # double entier
p$postes$deces <- p$postes$deces[rev(names(p$postes$deces))]
p$tables <- p$tables[rev(names(p$tables))]
p$tables$serie_tme <- p$tables$serie_tme[rev(names(p$tables$serie_tme))]
p$conventions <- p$conventions[rev(names(p$conventions))]
p$revalorisation$capital_deces$taux_par_annee <- list(`2025` = 0.024, `2024` = 0.03)
p$postes$deces$sinistres_declares_non_regles$parametres$liens_conjoint_majoration <- c("partenaire_pacs", "concubin", "conjoint")
p$postes$deces$sinistres_declares_non_regles$parametres$age_limite_enfant_majoration <- 26
verifier_egal("deux plans de même sens (sections, clés libres et ensembles permutés, 1 contre 1L) : mêmes octets",
              ecrire_plan(p), o)
q <- plan_min(); q$graine <- 7
r <- plan_min(); r$graine <- 7L
verifier_egal("graine = 7 contre 7L : mêmes octets", ecrire_plan(q), ecrire_plan(r))
verifier("graine canonisée en integer", identical(canoniser_plan(q)$graine, 7L))
ex <- data.frame(motif = c("D04b", "D01b"), famille = c("triangle", "engagement"), action = c("exclure", "conserver"),
                 stringsAsFactors = FALSE)
p1 <- avec(plan_min(), "donnees", list(exclusions = ex, seuils = list(d03g_delai_jours = list(sinistres = 5, contrats = 30),
                                                                     d02c_age_min = list(famille = 0, assures_sinistre = 16))))
p2 <- avec(plan_min(), "donnees", list(
  seuils = list(d02c_age_min = list(assures_sinistre = 16L, famille = 0L), d03g_delai_jours = list(contrats = 30L, sinistres = 5L)),
  exclusions = list(list(motif = "D01b", famille = "engagement", action = "conserver"),
                    list(action = "exclure", motif = "D04b", famille = "triangle"))))
verifier_egal("sous-schéma donnees : data.frame et liste de listes, ordres permutés : mêmes octets",
              ecrire_plan(p1), ecrire_plan(p2))
verifier_egal("sous-schéma donnees canonique : lignes triées, noms 1, 2 ; seuils triés, entiers",
              canoniser_plan(p1)$donnees,
              list(exclusions = list(`1` = list(motif = "D01b", famille = "engagement", action = "conserver"),
                                     `2` = list(motif = "D04b", famille = "triangle", action = "exclure")),
                   seuils = list(d02c_age_min = list(assures_sinistre = 16L, famille = 0L),
                                 d03g_delai_jours = list(contrats = 30L, sinistres = 5L))))
# D03d (#116) : seuil d03d_mois admis au sous-schéma donnees (SEUIL_MOIS_D03D), nombre canonisé en
# integer, 0 admis ; négatif refusé par lire_declarations(), chemin du seuil
verifier_egal("#116 : donnees$seuils$d03d_mois admis, canonisé en integer (24 et 0)",
              list(canoniser_plan(avec(plan_min(), "donnees", list(seuils = list(d03d_mois = 24))))$donnees,
                   canoniser_plan(avec(plan_min(), "donnees", list(seuils = list(d03d_mois = 0))))$donnees$seuils$d03d_mois),
              list(list(seuils = list(d03d_mois = 24L)), 0L))
verifier_refus("#116 : donnees$seuils$d03d_mois négatif refusé (plan_invalide)",
               valider_plan(avec(plan_min(), "donnees", list(seuils = list(d03d_mois = -1)))), "plan_invalide")
verifier_egal("restitution$echeanciers : ensemble trié (radix), mêmes octets quel que soit l'ordre",
              ecrire_plan(avec(plan_min(), c("restitution", "echeanciers"), c("DO2", "DO10", "DO1"))),
              ecrire_plan(avec(plan_min(), c("restitution", "echeanciers"), c("DO1", "DO10", "DO2"))))
verifier_egal("restitution$echeanciers canonique", canoniser_plan(avec(plan_min(), c("restitution", "echeanciers"),
                                                                       c("DO2", "DO10", "DO1")))$restitution$echeanciers,
              c("DO1", "DO10", "DO2"))
pf <- plan_min(); pf$frais$deces <- pf$frais$deces[c(5L, 4L, 3L, 1L, 2L)]
verifier_egal("frais : postes permutés, mêmes octets", ecrire_plan(pf), o)
verifier_egal("frais : postes triés comme dans postes", names(canoniser_plan(pf)$frais$deces), names(cp$postes$deces))
oq <- ecrire_plan(avec(pf, c("restitution", "echeanciers"), c("DO2", "DO1")))
verifier("aller-retour avec échéanciers et frais permutés", identical(ecrire_plan(lire_plan(oq)), oq) &&
           identical(lire_plan(oq), canoniser_plan(avec(pf, c("restitution", "echeanciers"), c("DO2", "DO1")))))
verifier("deux plans de sens différent : octets différents",
         !identical(ecrire_plan(avec(plan_min(), "graine", 2L)), o))

section("plan : aller-retour du plan (critère 1.6)")

verifier("identical(lire_plan(ecrire_plan(p)), canoniser_plan(valider_plan(p)))",
         identical(lire_plan(ecrire_plan(plan_min())), canoniser_plan(valider_plan(plan_min()))))
verifier("identical(ecrire_plan(lire_plan(o)), o)", identical(ecrire_plan(lire_plan(o)), o))
verifier("lire_plan() rend la classe plan_calcul", inherits(lire_plan(o), "plan_calcul"))
o2 <- ecrire_plan(p1)
verifier("aller-retour avec un sous-schéma donnees non vide", identical(lire_plan(o2), canoniser_plan(p1)) &&
           identical(ecrire_plan(lire_plan(o2)), o2))
verifier("plan relu : accepté par valider_plan()", inherits(valider_plan(lire_plan(o)), "plan_calcul"))
verifier("lire_plan() ne valide pas : un plan incomplet écrit à la main se relit",
         inherits(lire_plan(ns$ecrire_liste(list(version_plan = 1L))), "plan_calcul"))
verifier_refus("lire_plan() : texte non canonique refusé", lire_plan(charToRaw("provie-liste 1\ngraine\tdouble\t1.50\n")),
               "liste_invalide")

section("plan : fiche de calcul, aller-retour (critère 1.6) et VERSION_FICHE (critère 1.7)")

j <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", "v1-modeste-04"))
base <- j$base
bilan <- controler_base(base, as.Date("2025-12-31"), j$declarations$declarations, j$declarations$conventions)
vide_chr <- function(colonnes) as.data.frame(stats::setNames(rep(list(character(0)), length(colonnes)), colonnes),
                                             stringsAsFactors = FALSE)
# Paramètres retenus vides de forme fixe ; les colonnes des cinq derniers sont des formes de
# test (fixées en (4)) : bilan de controler_base() et champ indicateurs (ADR 0010, point 6).
pr <- list(
  postes = vide_chr(ns$COLONNES_POSTES_RETENUS), tables = vide_chr(ns$COLONNES_TABLES_RETENUES),
  hypotheses_defaut = bilan$hypotheses_defaut, exclusions = bilan$exclusions,
  plafonds = data.frame(regle = character(0), poste = character(0), garantie = character(0), valeur_regle = numeric(0),
                        valeur_retenue = numeric(0), depassement = logical(0), detail = character(0), stringsAsFactors = FALSE),
  colonnes_ecrasees = vide_chr(c("table", "colonne")),
  tables_absentes = data.frame(table = bilan$tables_absentes, stringsAsFactors = FALSE))
table_recue <- function(e) list(identifiant = "x", origine = list(empreinte = e))
tables <- list(tme_fictive_b2 = table_recue(strrep("b", 32)), mortalite_fictive_b2 = table_recue(strrep("a", 32)))
# tables du poste maintien_garantie_deces de plan_min() (#414)
tables[vapply(TABLES_MIN[-(1:2)], function(t) t$identifiant, "")] <- TABLES_MIN[-(1:2)]
provenance <- list(base = list(contrats.csv = strrep("c", 32)))
fiche <- ns$construire_fiche(plan_min(), base, pr, tables, provenance)
verifier("fiche : classe fiche_calcul, champs dans l'ordre de l'ADR 0007, point 3",
         inherits(fiche, "fiche_calcul") && identical(names(fiche), ns$CHAMPS_FICHE))
verifier_egal("fiche : VERSION_FICHE = 1", fiche$versions$fiche, 1L)
verifier("fiche : plan canonique de classe plan_calcul", identical(fiche$plan, canoniser_plan(plan_min())))
verifier_egal("fiche : une empreinte par table de la base, dans l'ordre du dictionnaire",
              names(fiche$empreintes$donnees), dictionnaire()$tables$table[dictionnaire()$tables$table %in% names(base)])
verifier("fiche : empreintes MD5", all(grepl("^[0-9a-f]{32}$", unlist(fiche$empreintes$donnees))))
verifier_egal("fiche : empreintes des tables reçues, triées par identifiant", fiche$empreintes$tables,
              { x <- c(list(mortalite_fictive_b2 = strrep("a", 32), tme_fictive_b2 = strrep("b", 32)),
                       lapply(tables[-(1:2)], function(t) t$origine$empreinte))
                x[sort(names(x), method = "radix")] })
verifier("fiche : provenance reprise ; résultat et code non remplis (issue 4) ; représentation canonique (provie-resultat-2, relevée au rang 4b de B3b, M949)",
         identical(fiche$empreintes$fichiers, provenance) && is.na(fiche$empreintes$resultat) && is.na(fiche$empreintes$code) &&
           identical(fiche$empreintes$representation, "provie-resultat-2"))
verifier("fiche : versions de R, de provie, du dictionnaire",
         identical(fiche$versions$r, paste(R.version$major, R.version$minor, sep = ".")) &&
           identical(fiche$versions$provie, as.character(utils::packageVersion("provie"))) &&
           identical(fiche$versions$dictionnaire, "1.6"))
verifier_egal("fiche : graine et générateur", fiche$graine,
              list(valeur = 1L, generateur = c("Mersenne-Twister", "Inversion", "Rejection")))
verifier_egal("générateur consigné = celui que fixe avec_graine()", ns$avec_graine(1L, RNGkind()), ns$.GENERATEUR_GRAINE)
verifier("fiche : plateforme = decrire_plateforme()", identical(fiche$plateforme, ns$decrire_plateforme()))
of <- ecrire_fiche(fiche)
verifier("identical(lire_fiche(ecrire_fiche(f)), f)", identical(lire_fiche(of), fiche))
verifier("identical(ecrire_fiche(lire_fiche(o)), o)", identical(ecrire_fiche(lire_fiche(of)), of))
fiche_np <- ns$construire_fiche(plan_min(), base, pr)
verifier("fiche sans tables ni provenance : aller-retour", identical(lire_fiche(ecrire_fiche(fiche_np)), fiche_np) &&
           is.null(fiche_np$empreintes$fichiers) && identical(fiche_np$empreintes$tables, list()))
pr_plein <- pr
pr_plein$postes <- data.frame(garantie = "deces", referentiel = "comptes_sociaux", poste = "capitaux_non_reclames",
                              famille = "engagement", methode = "capital_revalorise", statut_methode = "recommandee",
                              parametres = "x", usages_tables = "", stringsAsFactors = FALSE)
pr_plein$plafonds <- data.frame(regle = "R132_3_1", poste = "capitaux_non_reclames", garantie = "deces", valeur_regle = 0.024,
                                valeur_retenue = NA_real_, depassement = NA, detail = "annee=2025;minimum",
                                stringsAsFactors = FALSE)
fiche_pleine <- ns$construire_fiche(plan_min(), base, pr_plein, tables)
verifier("fiche à paramètres retenus non vides : aller-retour octet pour octet",
         identical(lire_fiche(ecrire_fiche(fiche_pleine)), fiche_pleine) &&
           identical(ecrire_fiche(lire_fiche(ecrire_fiche(fiche_pleine))), ecrire_fiche(fiche_pleine)))
verifier("deux constructions de la fiche : mêmes octets", identical(ecrire_fiche(ns$construire_fiche(plan_min(), base, pr, tables,
                                                                                                    provenance)), of))
verifier_refus("paramètres retenus incomplets : refus", ns$construire_fiche(plan_min(), base, pr[-1L]), "liste_invalide")
pr_mal <- pr; pr_mal$postes$poste <- NULL
verifier_refus("colonnes de parametres_retenus$postes autres que celles du point 10 : refus",
               ns$construire_fiche(plan_min(), base, pr_mal), "liste_invalide")
verifier_refus("construire_fiche() d'un plan invalide : refus du plan", ns$construire_fiche(avec(plan_min(), "graine", 1.5), base, pr),
               "plan_invalide")
verifier_refus("ecrire_fiche() d'un objet qui n'est pas une fiche", ecrire_fiche(unclass(fiche)), "liste_invalide")
verifier_refus("lire_fiche() d'un plan", lire_fiche(o), "liste_invalide")
melange <- base[rev(names(base))]
melange$contrats <- melange$contrats[rev(seq_len(nrow(melange$contrats))), , drop = FALSE]
verifier("empreintes des données : indépendantes de l'ordre des tables et des lignes (tri par clé primaire)",
         identical(ns$.empreintes_base(melange, dictionnaire()), fiche$empreintes$donnees))

section("plan : contrôles du rejeu (critère 1.7)")

verifier_egal("rejeu sur les mêmes données et tables : aucun signalement",
              nrow(ns$controler_rejeu(fiche, base, tables)$signalements), 0L)
f2 <- fiche; f2$versions$fiche <- 2L
verifier_refus("version de fiche différente : version_discordante", ns$controler_rejeu(f2, base, tables), "version_discordante")
b2 <- base
# assures précède contrats dans l'ordre alphabétique, contrats (T3) précède assures (T6) dans
# celui du dictionnaire : le test départage les deux ordres.
b2$assures$date_naissance[1L] <- b2$assures$date_naissance[1L] + 1
b2$contrats$date_effet[1L] <- b2$contrats$date_effet[1L] + 1
r <- refus_de(ns$controler_rejeu(fiche, b2, tables))
verifier("tables contrats et assures modifiées : empreinte_discordante sur contrats, première dans l'ordre du dictionnaire (non alphabétique)",
         !is.null(r) && r$motif == "empreinte_discordante" && identical(r$table, "contrats"))
r <- refus_de(ns$controler_rejeu(f2, b2, tables))
verifier("ordre des refus : la version de la fiche avant les empreintes", !is.null(r) && r$motif == "version_discordante")
b3 <- base; b3$cotisations <- NULL
r <- refus_de(ns$controler_rejeu(fiche, b3, tables))
verifier("table de la base absente des données : empreinte_discordante", !is.null(r) && r$motif == "empreinte_discordante" &&
           identical(r$table, "cotisations"))
f3 <- fiche; f3$versions$r <- "4.3.2"; f3$versions$provie <- "0.3.0"
s <- ns$controler_rejeu(f3, base, tables)$signalements
verifier_egal("versions de R et de provie différentes : signalées, sans refus", s,
              data.frame(grandeur = c("r", "provie"), fiche = c("4.3.2", "0.3.0"),
                         courant = c(fiche$versions$r, fiche$versions$provie), stringsAsFactors = FALSE))
verifier_refus("table de la fiche non reçue : table_absente", ns$controler_rejeu(fiche, base, tables["tme_fictive_b2"]),
               "table_absente")
t2 <- tables; t2$tme_fictive_b2 <- table_recue(strrep("d", 32))
r <- refus_de(ns$controler_rejeu(fiche, base, t2))
verifier("empreinte d'une table reçue différente : empreinte_discordante", !is.null(r) && r$motif == "empreinte_discordante" &&
           identical(r$usage, "tme_fictive_b2"))
r <- refus_de(ns$controler_rejeu(fiche, b2, t2))
verifier("ordre des refus : les données avant les tables", !is.null(r) && identical(r$table, "contrats"))
verifier("fiche relue : mêmes contrôles", nrow(ns$controler_rejeu(lire_fiche(of), base, tables)$signalements) == 0L)

section("plan : sous-schéma donnees inchangé (critère 1.8)")

for (nom in c("v1-modeste-04", "v1-modeste-07")) {
  jj <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", nom))
  p <- plan_min()
  p$donnees <- jj$declarations$declarations
  p$conventions <- c(jj$declarations$conventions, list(instant_date = "fin_journee", repartition_annee = "uniforme",
                                                       fractionnement = "echeances_exactes", decompte_jours = "exact_exact"))
  # D03a `regle` (v1-modeste-07) : loi_age_enfant exigée de P1, P2 et cout_moyen (#100, QB4b-5 (a))
  if (b2_d03a_regle(p$donnees$hypotheses)) {
    for (x in list(c("sinistres_declares_non_regles", "parametres"), c("capitaux_non_reclames", "parametres"),
                   c("tardifs", "cout_moyen", "parametres"))) {
      p[[c("postes", "deces", x, "loi_age_enfant")]] <- LOI_AGE_ENFANT_REFERENCE
    }
  }
  verifier(paste0(nom, " : declarations.txt dans plan$donnees et plan$conventions : valider_plan() l'accepte"),
           inherits(valider_plan(p), "plan_calcul"))
  cpj <- canoniser_plan(p)
  for (a in c("2024-12-31", "2025-12-31")) {
    a <- as.Date(a)
    verifier(paste0(nom, " au ", format(a), " : controler_base() rend le même bilan avec le plan canonique (identical)"),
             identical(controler_base(jj$base, a, cpj$donnees, cpj$conventions),
                       controler_base(jj$base, a, jj$declarations$declarations, jj$declarations$conventions)))
  }
}

section("plan : forme de la valeur des hypothèses H (critère (4.11), #99 ; spécification de B2, erratum v1.0.21, § 2.3)")

# Toute ligne de `hypotheses`, placée ou non, pour tout référentiel et tout poste, a la forme de
# son motif (dictionnaire 1.6, § 9) ; contrôle unique, lire_declarations() (`donnees`), donc
# valider_plan(), controler_base() et vue_a_date() refusent plan_invalide. Base v1-modeste-04
# (aucun constat : aucune ligne n'est placée sous l'hypothèse) et v1-modeste-07 (D03b et D03c
# placées) ; une ligne déclarée pour un seul référentiel (comptes_sociaux, puis solvabilite_2) ;
# poste `tous` (D02a et D02b : seul poste admis), sinon P1. Avant #99 : acceptées (m34), sauf le
# signalement d'un motif non alternatif (règle existante). Ici, une hypothèse est placée sur une
# ligne, non lue par un poste ; le cas d'une valeur lue par un poste est testé ailleurs : (4.9)
# dans tests/unitaires/engagement.R (D03c), (4.6) (k) et (l) dans
# tests/unitaires/calculer_provisions_periodes.R (D03f), D03h dans tests/unitaires/risque_en_cours.R.
j7 <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", "v1-modeste-07"))
hyp1 <- function(motif, valeur, referentiel) {
  list(list(motif = motif, referentiel = referentiel, poste = if (motif %in% c("D02a", "D02b")) "tous" else
    "sinistres_declares_non_regles", valeur = valeur))
}
refus_hypothese <- function(motif, valeur, referentiel) {
  h <- hyp1(motif, valeur, referentiel)
  p <- plan_min()
  p$donnees <- list(hypotheses = h)
  m <- function(expr) tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif)
  c(valider_plan = m(valider_plan(p)),
    controler_base = m(controler_base(base, as.Date("2025-12-31"), list(hypotheses = h))),
    controler_base_07 = m(controler_base(j7$base, as.Date("2025-12-31"), list(hypotheses = h))),
    vue_a_date = m(ns$vue_a_date(j7$base, as.Date("2025-12-31"), list(hypotheses = h), NULL)))
}
d03c_309 <- paste0("ensemble=", strrep("9", 309L))
formes_refusees <- list(
  c("regle mal écrite (D02a)", "D02a", "Regle"), c("regle mal écrite, blanc final (D06)", "D06", "regle "),
  c("D03f autre que regle", "D03f", "n_importe"), c("signalement sur un motif non alternatif (D03c)", "D03c", "signalement"),
  c("liste par clé, clé inconnue (D03b)", "D03b", "pere=M"), c("liste par clé, clé en double (D03b)", "D03b", "assure=M;assure=F"),
  c("liste par clé, élément vide (D03b)", "D03b", "assure=M;;enfant=F"), c("liste par clé, « ; » final (D03b)", "D03b", "assure=M;"),
  c("liste par clé, blanc (D03b)", "D03b", "assure=M; enfant=F"), c("D03b, valeur hors domaine", "D03b", "enfant=oppose_assure"),
  c("D05 sans decompte", "D05", "motif=refus"), c("D05, clé en trop", "D05", "motif=refus;decompte=compte;autre=x"),
  c("décimal mal écrit (D03h, virgule)", "D03h", "0,01"), c("décimal mal écrit (D03h, zero)", "D03h", "zero"),
  c("D03h à -0,0501", "D03h", "-0.0501"), c("D03h à 0,1001", "D03h", "0.1001"), c("D13 à 1,01", "D13", "1.01"),
  c("D03e hors catégorie", "D03e", "cat4"), c("D03c, montant négatif", "D03c", "ensemble=-1"),
  c("D03c, montant à exposant", "D03c", "ensemble=3e4"), c("D03c, 309 « 9 » (non fini en double)", "D03c", d03c_309),
  c("D03c, collège avec U+0020", "D03c", "cad res=40000"), c("D03c, collège avec « = »", "D03c", "a=b=40000"),
  c("D03c, collège vide", "D03c", "=40000"), c("D03c, collège répété", "D03c", "ensemble=1;ensemble=2"),
  # valeurs de m34 (acceptées avant #99) ; D03c n_importe déclarée pour solvabilite_2 seulement :
  # tour du référentiel solvabilite_2 de la boucle ci-dessous
  c("D02b autre que regle (m34)", "D02b", "visibilite_max_saisie_effet_parente"),
  c("D03b, texte libre (m34)", "D03b", "sexe_par_defaut_du_poste"), c("D03h à 0,5 (m34)", "D03h", "0.5"),
  c("D03h à -0,2 (m34)", "D03h", "-0.2"), c("D03c, texte libre (m34)", "D03c", "n_importe"))
for (f in formes_refusees) {
  for (r in ns$REFERENTIELS) {
    verifier_egal(paste0("(4.11) ", f[[1L]], ", valeur « ", substr(f[[3L]], 1L, 40L), " », déclarée pour ", r,
                         " : plan_invalide par valider_plan(), controler_base() (ligne non placée, puis jeu v1-modeste-07) et vue_a_date()"),
                  refus_hypothese(f[[2L]], f[[3L]], r),
                  c(valider_plan = "plan_invalide", controler_base = "plan_invalide", controler_base_07 = "plan_invalide",
                    vue_a_date = "plan_invalide"))
  }
}
r <- refus_de(valider_plan(avec(plan_min(), "donnees", list(hypotheses = hyp1("D03c", "ensemble=3e4", "solvabilite_2")))))
verifier("(4.11) le message nomme le motif, le référentiel, le poste, la valeur et la forme attendue",
         !is.null(r) && all(vapply(c("D03c", "solvabilite_2", "sinistres_declares_non_regles", "ensemble=3e4",
                                     "<college>=<montant>"), grepl, NA, conditionMessage(r), fixed = TRUE)))
formes_admises <- list(
  c("D03h à -0,05 (borne)", "D03h", "-0.05"), c("D03h à 0,10 (borne)", "D03h", "0.10"), c("D03h 1e-2", "D03h", "1e-2"),
  c("D13 à 1", "D13", "1"), c("D03c ensemble=0", "D03c", "ensemble=0"), c("D03c, deux collèges", "D03c", "cadres=50000;ensemble=40000.5"),
  c("D03c, 308 « 9 » (fini)", "D03c", paste0("ensemble=", strrep("9", 308L))), c("D03b à une clé", "D03b", "assure=M"),
  c("D03b de v1-modeste-07", "D03b", "assure=M;autre=F;conjoint=oppose_assure;enfant=F"),
  c("D05, clés dans un autre ordre", "D05", "decompte=compte;motif=refus"), c("D03e", "D03e", "cat2"), c("D03f", "D03f", "regle"),
  c("signalement d'un motif alternatif (D13)", "D13", "signalement"))
for (f in formes_admises) {
  for (r in ns$REFERENTIELS) {
    verifier_egal(paste0("(4.11) contre-témoin, ", f[[1L]], ", déclaré pour ", r, " : admis par les trois fonctions"),
                  refus_hypothese(f[[2L]], f[[3L]], r),
                  c(valider_plan = "aucun", controler_base = "aucun", controler_base_07 = "aucun", vue_a_date = "aucun"))
  }
}
verifier("(4.11) .FORMES_HYPOTHESE : exactement les motifs de defauts.csv qui admettent H, sous-cas lettrés sans leurs parents",
         { dd <- dictionnaire()$defauts
           h <- dd$code[vapply(dd$traitements, function(x) "H" %in% strsplit(x, ";", fixed = TRUE)[[1L]], NA)]
           setequal(names(ns$.FORMES_HYPOTHESE), setdiff(h, dd$parent[nzchar(dd$parent)])) &&
             all(ns$.FORMES_HYPOTHESE %in% names(ns$.TEXTES_FORME_HYPOTHESE)) })
# la valeur est canonisée telle que déclarée (erratum v1.0.21, § 2.8) : ni réordonnée ni réécrite
verifier_egal("(4.11) canonisation : valeur d'une liste par clé et écriture d'un décimal gardées telles que déclarées",
              { p <- plan_min()
                p$donnees <- list(hypotheses = c(hyp1("D03b", "enfant=F;assure=M", "comptes_sociaux"),
                                                 hyp1("D03h", "1e-2", "comptes_sociaux")))
                unname(vapply(canoniser_plan(p)$donnees$hypotheses, `[[`, "", "valeur")) },
              c("enfant=F;assure=M", "1e-2"))

section("plan : poste d'une hypothèse (C192-1 à C192-5, #192 ; spécification de B2, erratum v1.0.24, § 2.3)")

# Le poste d'une ligne de `hypotheses` est `tous`, ou un poste du catalogue qui lit au moins une
# table du motif (defauts.csv, colonne `tables`, croisée avec lectures.csv) ; sinon plan_invalide
# par valider_plan(), donc calculer_provisions(), jamais par controler_base() ni vue_a_date().
# Avant (mesuré sur a3219d4) : valider_plan() accepte C192-1 et C192-2, et calculer_provisions()
# refuse C192-1 au calcul (declaration_manquante, affiliations, salaire_reference, AF1). Les
# contre-témoins (C192-3, C192-5) passent avant comme après.
source(file.path(racine, "tests", "references.R"), local = TRUE)
hyp192 <- function(motif, valeur, poste) {
  lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = poste, valeur = valeur))
}
tb192 <- b2_tables()
plan192 <- function(h) {
  p <- b2_plan(tb192, D("2025-12-31"))
  p$donnees <- list(hypotheses = h, seuils = list(
    d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
    d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110)))
  p
}
# base de 4.9 (engagement) : capital non fixé, salaire de référence de AF1 manquant (D03c lue par P1)
b192 <- b2_base_capital(capital = NA)
b192$affiliations$salaire_reference <- NA_real_
msg192 <- function(motif, poste, tables, admis) {
  paste0("plan : donnees$hypotheses : ", motif, " (comptes_sociaux, ", poste,
         ") : poste inconnu du catalogue ou qui ne lit aucune table du motif (", tables, ") ; postes admis : ", admis)
}
# postes qui lisent affiliations : P1, P2, depuis #259 tardifs (composante cout_moyen) et, depuis #414,
# maintien_garantie_deces ; evenements : les mêmes et, depuis #423, P3 (issue du sinistre iad)
admis_p1p2 <- "tous, sinistres_declares_non_regles, capitaux_non_reclames, tardifs, maintien_garantie_deces"
admis_ev <- paste0("tous, sinistres_declares_non_regles, capitaux_non_reclames, provision_mathematique_temporaire_deces, ",
                   "tardifs, maintien_garantie_deces")
# postes des rentes (rentes_en_service, arrerages_echus ; #281, rang 4b) : ils lisent evenements,
# sinistres et assures, non affiliations ; admis à la suite, dans l'ordre du catalogue ;
# rentes_a_constituer (#316) lit aussi affiliations (assiette du montant reconstitué) : admis pour
# D03c après les postes du capital décès
# indemnites_journalieres_en_cours (#345, rang 4b de B5a) lit affiliations (montant reconstitué
# S2), evenements, sinistres et assures : admis à la suite ; invalidite_en_attente (#391, rang 4b de
# B5e) lit les colonnes du poste des indemnités (et celles de la garantie liée) : admis à la suite ;
# puis les postes de double_effet (#430, #431, rangs 4b et 5 de B6), qui lisent les quatre tables
RENTES_192 <- ", rentes_en_service, arrerages_echus, rentes_a_constituer, indemnites_journalieres_en_cours, invalidite_en_attente, engagements_en_cours, seconds_deces_non_connus, capitaux_dus, dossiers_a_ouvrir, dossiers_a_ouvrir_seconds_deces"
admis_aff <- paste0(admis_p1p2, ", rentes_a_constituer, indemnites_journalieres_en_cours, invalidite_en_attente, engagements_en_cours, seconds_deces_non_connus, capitaux_dus, dossiers_a_ouvrir, dossiers_a_ouvrir_seconds_deces")
typo192 <- hyp192("D03c", "ensemble=30000", "sinistres_declares_non_regle")
d03c_p3 <- hyp192("D03c", "ensemble=30000", "provision_mathematique_temporaire_deces")
# échoue sur a3219d4 : valider_plan() accepte, calculer_provisions() refuse declaration_manquante
r <- refus_de(valider_plan(plan192(typo192)))
verifier_egal("C192-1 D03c déclarée pour un poste mal orthographié (sinistres_declares_non_regle) : plan_invalide par valider_plan(), message nommant motif, référentiel, poste et postes admis",
              if (is.null(r)) NULL else list(r$motif, r$attendu, conditionMessage(r)),
              list("plan_invalide", "donnees$hypotheses",
                   msg192("D03c", "sinistres_declares_non_regle", "affiliations", admis_aff)))
r <- refus_de(calculer_provisions(b192, plan192(typo192), par_identifiant(tb192)))
verifier_egal("C192-1 calculer_provisions() refuse le même plan plan_invalide avant tout calcul (avant : declaration_manquante, affiliations, salaire_reference, AF1)",
              if (is.null(r)) NULL else list(r$motif, conditionMessage(r)),
              list("plan_invalide", msg192("D03c", "sinistres_declares_non_regle", "affiliations", admis_aff)))
# échoue sur a3219d4 : valider_plan() accepte
r <- refus_de(valider_plan(plan192(d03c_p3)))
verifier_egal("C192-2 D03c déclarée pour P3 (qui ne lit pas affiliations) : plan_invalide par valider_plan()",
              if (is.null(r)) NULL else list(r$motif, conditionMessage(r)),
              list("plan_invalide", msg192("D03c", "provision_mathematique_temporaire_deces", "affiliations", admis_aff)))
# D05 pour P3 : admise depuis #423 (P3 lit evenements, issue du sinistre iad) ; refusée avant. Le refus
# d'un poste qui ne lit pas evenements reste tenu par le poste fictif `pt`, plus bas
verifier("C192-3 D05 déclarée pour P3 (qui lit evenements, #423) : admise par valider_plan()",
         is.null(refus_de(valider_plan(plan192(hyp192("D05", "motif=sans_suite;decompte=compte",
                                                      "provision_mathematique_temporaire_deces"))))))
# échoue sur a3219d4 : signalement d'un motif alternatif pour un poste inconnu accepté ; la règle
# vaut pour toute ligne de `hypotheses`, signalement compris
r <- refus_de(valider_plan(plan192(list(list(motif = "D13", referentiel = "comptes_sociaux", poste = "xx",
                                              valeur = "signalement")))))
verifier_egal("C192-3 signalement de D13 déclaré pour un poste inconnu (xx) : plan_invalide, les trois postes de B2 et tardifs admis (ordre du catalogue)",
              if (is.null(r)) NULL else list(r$motif, conditionMessage(r)),
              list("plan_invalide", msg192("D13", "xx", "sinistres", paste0("tous, sinistres_declares_non_regles, capitaux_non_reclames, ",
                                                                          "provision_mathematique_temporaire_deces, tardifs, maintien_garantie_deces", RENTES_192))))
# contre-témoins (acceptés avant comme après) : tous ; D03c pour P2 (engagement.R, D03c lue par
# P2) ; D03h et D03f pour P1 (tables lues, colonnes non lues : R2, spécification de B2, § 6.2) ;
# D03f, D03a et D03d pour P3
for (cas in list(c("D03c", "ensemble=30000", "tous"), c("D03c", "ensemble=30000", "capitaux_non_reclames"),
                 c("D03h", "0", "sinistres_declares_non_regles"), c("D03f", "regle", "sinistres_declares_non_regles"),
                 c("D03f", "regle", "provision_mathematique_temporaire_deces"),
                 c("D03a", "regle", "provision_mathematique_temporaire_deces"),
                 c("D03d", "regle", "provision_mathematique_temporaire_deces"))) {
  verifier(paste0("C192-3 contre-témoin : ", cas[[1L]], " déclarée pour ", cas[[3L]], " : admise par valider_plan()"),
           is.null(refus_de(valider_plan(plan192(hyp192(cas[[1L]], cas[[2L]], cas[[3L]]))))))
}
verifier_egal("C192-3 contre-témoin : D03c pour tous, calculer_provisions() rend la PSAP de b192 (85 747,2, calcule)",
              { pr <- calculer_provisions(b192, plan192(hyp192("D03c", "ensemble=30000", "tous")), par_identifiant(tb192))$provisions
                pr <- pr[pr$segmentation == "ensemble" & pr$poste == "sinistres_declares_non_regles", ]
                list(pr$montant, pr$statut_calcul) },
              list(85747.199999999983, "calcule"))
# échoue sur a3219d4 : valider_plan() accepte ; controler_base() et vue_a_date() acceptent avant
# comme après (sans plan, le poste n'est lu par aucun calcul)
ctrl192 <- function(h) {
  m <- function(expr) tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif)
  d <- list(hypotheses = h)
  c(valider_plan = m(valider_plan(plan192(h))),
    controler_base = m(controler_base(b192, D("2025-12-31"), d, list(age = "revolu"))),
    vue_a_date = m(ns$vue_a_date(b192, D("2025-12-31"), d, list(age = "revolu"))))
}
for (cas in list(list("C192-1", typo192), list("C192-2", d03c_p3))) {
  verifier_egal(paste0("C192-4 ", cas[[1L]], " : plan_invalide par valider_plan() seul ; controler_base() et vue_a_date() l'acceptent"),
                ctrl192(cas[[2L]]),
                c(valider_plan = "plan_invalide", controler_base = "aucun", vue_a_date = "aucun"))
}
# contre-témoin (passe avant comme après) : le contrôle suit lire_declarations(), qui garde son
# premier refus (forme de la valeur, #99) pour une ligne mal formée déclarée pour un poste refusé
r <- refus_de(valider_plan(plan192(hyp192("D03c", "ensemble=3e4", "sinistres_declares_non_regle"))))
verifier("C192-5 forme et poste fautifs : le refus est celui de lire_declarations() (forme de la valeur), pas celui du poste",
         !is.null(r) && identical(r$motif, "plan_invalide") && identical(r$attendu, "donnees") &&
           all(vapply(c("D03c (comptes_sociaux, sinistres_declares_non_regle)", "ensemble=3e4", "forme attendue"),
                      grepl, NA, conditionMessage(r), fixed = TRUE)) &&
           !grepl("postes admis", conditionMessage(r), fixed = TRUE))
verifier_chemin("C192-5 seuil inconnu et poste fautif : le refus est celui du seuil inconnu (donnees$seuils$zz)",
                valider_plan({ p <- plan192(typo192); p$donnees$seuils$zz <- 1; p }), "plan_invalide", "donnees$seuils$zz")
# contre-témoin (passe avant comme après ; constat M1 de l'audit léger) : un seuil au-delà des
# entiers de R (.seuils_canoniques()) garde son refus devant un poste fautif
verifier_chemin("C192-5 seuil au-delà des entiers de R et poste fautif : le refus est celui du seuil (donnees$seuils$d02c_age_max$famille)",
                valider_plan({ p <- plan192(typo192); p$donnees$seuils$d02c_age_max$famille <- 1e10; p }),
                "plan_invalide", "donnees$seuils$d02c_age_max$famille")
# échoue sur a3219d4 (avis d'actuary) : D03d (table assures) déclarée pour P1, qui ne lit pas assures ;
# depuis #328, tardifs (composante cout_moyen des tardifs des rentes) lit assures : admis, à la place
# du premier poste de ce nom dans le catalogue (celui de deces)
r <- refus_de(valider_plan(plan192(hyp192("D03d", "regle", "sinistres_declares_non_regles"))))
verifier_egal("C192-3 D03d déclarée pour P1 (qui ne lit pas assures) : plan_invalide, P1 et P2 seuls non admis parmi les postes de deces",
              if (is.null(r)) NULL else list(r$motif, conditionMessage(r)),
              list("plan_invalide", msg192("D03d", "sinistres_declares_non_regles", "assures",
                                           paste0("tous, provision_mathematique_temporaire_deces, tardifs, maintien_garantie_deces", RENTES_192))))
# échoue sur a3219d4 (.v_postes_hypotheses() absente ; constat M2 de l'audit léger) : catalogue
# fictif à deux garanties, poste `pt` d'une garantie fictive `arret` (hors du périmètre de tout
# plan de B2) qui lit affiliations : admis pour D03c (affiliations), refusé pour D05 (evenements)
cat192 <- catalogue_garanties()
cat192$postes <- rbind(cat192$postes, transform(cat192$postes[1L, ], code_garantie = "arret", poste = "pt"))
cat192$lectures <- rbind(cat192$lectures, data.frame(code_garantie = "arret", poste = "pt", composante = "", table = "affiliations",
                                                     colonne = "salaire_reference", stringsAsFactors = FALSE))
hy192 <- function(motif, valeur) data.frame(motif = motif, referentiel = "comptes_sociaux", poste = "pt", valeur = valeur,
                                            stringsAsFactors = FALSE)
verifier_egal("C192-3 catalogue à deux garanties : D03c déclarée pour le poste pt d'une autre garantie, qui lit affiliations : admise",
              tryCatch({ ns$.v_postes_hypotheses(hy192("D03c", "ensemble=1"), dictionnaire(), cat192, "donnees$hypotheses"); "admise" },
                       refus_provie = function(e) e$motif, error = function(e) conditionMessage(e)),
              "admise")
r <- tryCatch({ ns$.v_postes_hypotheses(hy192("D05", "motif=refus;decompte=compte"), dictionnaire(), cat192, "donnees$hypotheses"); NULL },
              refus_provie = function(e) list(e$motif, conditionMessage(e)), error = function(e) conditionMessage(e))
verifier_egal("C192-3 catalogue à deux garanties : D05 déclarée pour le poste pt, qui ne lit pas evenements : plan_invalide",
              r,
              list("plan_invalide", msg192("D05", "pt", "evenements", paste0(admis_ev, RENTES_192))))

section("plan : libellé de correspondance blanc refusé par calculer_provisions() (C256, #256)")

# critère 3 de #256 (spécification de B2, § 2.2, erratum v1.0.32, M952) : C1 plus une
# segmentation ligne_activite de libellé blanc : plan_invalide avant tout calcul. Avant (mesuré
# sur bf4d7d3) : plan admis, segment "  " calculé
e256 <- entrees_couple(match("C1", COUPLES_REFERENCE$couple))
e256$plan$perimetre$segmentations$la <- list(regle = "ligne_activite", correspondance = list(deces = "  "))
r <- refus_de(calculer_provisions(e256$base, e256$plan, e256$tables))
verifier_egal("C256 : calculer_provisions() sur C1 avec la = ligne_activite, correspondance deces = \"  \" : plan_invalide, chemin de la garantie",
              if (is.null(r)) NULL else list(r$motif, r$attendu), list("plan_invalide", CHEMIN_LA))

section("plan : entrée tables$serie_tme$fin_fenetre_143_12 (spécification de B5, § 3.1, critères 4 à 6 ; #348, QB5a-1 à QB5a-3 (a))")

FIN_143_12 <- c("tables", "serie_tme", "fin_fenetre_143_12")
CHEMIN_FIN_143_12 <- "tables$serie_tme$fin_fenetre_143_12"
# Critère 4 : decalage_publication_mois garde son domaine 1 ou 2 (A132-1, R132-3-1) ; message de M12.
r <- refus_de(valider_plan(avec(plan_min(), c("tables", "serie_tme", "decalage_publication_mois"), 0L)))
verifier_egal("critère 4 : decalage_publication_mois = 0 refusé (plan_invalide), message de M12",
              if (is.null(r)) NULL else list(r$motif, conditionMessage(r)),
              list("plan_invalide", "plan : tables$serie_tme$decalage_publication_mois : entier hors du domaine [1 ; 2]"))
verifier("liste unique METHODES_ANC_143_12 de garanties, lue par .v_tables() (rang 1 de B5a : vap_indemnites_journalieres ; rang 4a de B5e, #391 : passage_pondere)",
         identical(ns$METHODES_ANC_143_12, c("vap_indemnites_journalieres", "passage_pondere")))
# Critère 5 : obligation, par appel direct au validateur de section ; `methodes` est lu tel quel.
# Depuis le rang 4b (#345), la méthode est au catalogue et sa loi de maintien est exigée
# (spécification de B5, § 5.6) : elle est jointe à l'entrée par le gabarit et retirée du rendu, les
# critères portant sur la seule série TME.
k348 <- catalogue_garanties()
ij348 <- c(`incapacite/indemnites_journalieres_en_cours` = "vap_indemnites_journalieres")
tme348 <- list(identifiant = "tme_fictive_v1_03", empreinte = strrep("b", 32), statut = "fictive", hors_axes = "refus",
               decalage_publication_mois = 1L)
m348 <- list(identifiant = "maintien_vraie_v1_08", empreinte = strrep("c", 32), statut = "fictive", hors_axes = "refus")
v_tables348 <- function(x, garanties = "incapacite", referentiels = "comptes_sociaux", methodes = ij348) {
  if (length(methodes)) x$maintien_incapacite <- m348
  r <- ns$.v_tables(k348, garanties, referentiels, methodes)(x, "tables")
  r$maintien_incapacite <- NULL
  r
}
verifier_chemin("critère 5 : vap_indemnites_journalieres sous comptes_sociaux, entrée absente : plan_incomplet sur tables$serie_tme$fin_fenetre_143_12",
                v_tables348(list(serie_tme = tme348)), "plan_incomplet", CHEMIN_FIN_143_12)
verifier_chemin("critère 5 : vap_indemnites_journalieres sous comptes_sociaux, tables$serie_tme absente : plan_incomplet (série exigée sous la méthode)",
                v_tables348(list()), "plan_incomplet", "tables$serie_tme")
for (fin in c("mois_clos_arrete", "decalage_publication")) {
  verifier_egal(paste0("critère 5 : vap_indemnites_journalieres, entrée présente (", fin, ") : canonisée, après decalage_publication_mois"),
                v_tables348(list(serie_tme = c(list(fin_fenetre_143_12 = fin), tme348[rev(names(tme348))]))),
                list(serie_tme = c(tme348, list(fin_fenetre_143_12 = fin))))
}
verifier_egal("critère 5 : sans la méthode (incapacite hors deces, aucune méthode de METHODES_ANC_143_12) : entrée absente admise, série non exigée",
              list(v_tables348(list(serie_tme = tme348), methodes = character(0)), v_tables348(list(), methodes = character(0))),
              list(list(serie_tme = tme348), list()))
verifier_egal("critère 5 : sans la méthode : entrée présente admise et canonisée (QB5a-2 (a)) ; idem sous la méthode en solvabilite_2 seul",
              list(v_tables348(list(serie_tme = c(tme348, list(fin_fenetre_143_12 = "mois_clos_arrete"))), methodes = character(0)),
                   v_tables348(list(serie_tme = tme348), referentiels = "solvabilite_2")),
              list(list(serie_tme = c(tme348, list(fin_fenetre_143_12 = "mois_clos_arrete"))), list(serie_tme = tme348)))
for (mauvaise in list("mois_clos", "", NA_character_, 0L, c("mois_clos_arrete", "decalage_publication"))) {
  verifier_chemin(paste0("critère 5 : valeur hors liste (", deparse(mauvaise), ") : plan_invalide, sous la méthode"),
                  v_tables348(list(serie_tme = c(tme348, list(fin_fenetre_143_12 = mauvaise)))), "plan_invalide", CHEMIN_FIN_143_12)
}
invalide("critère 5 : valeur hors liste hors de la méthode (plan de B2) : plan_invalide",
         avec(plan_min(), FIN_143_12, "dernier_mois_publie"), CHEMIN_FIN_143_12)
invalide("entrée inconnue : fin_fenetre_143_12 sur mortalite_tarif",
         avec(plan_min(), c("tables", "mortalite_tarif", "fin_fenetre_143_12"), "mois_clos_arrete"),
         "tables$mortalite_tarif$fin_fenetre_143_12")
# Plan de B2 (deces, sans méthode de 143-12) : entrée admise et canonisée, non lue.
p348 <- avec(plan_min(), FIN_143_12, "mois_clos_arrete")
verifier("plan de B2 avec l'entrée : admis ; entrée canonisée après decalage_publication_mois ; plan sans l'entrée : aucune entrée ajoutée à la canonisation ; écritures des deux plans distinctes",
         identical(names(canoniser_plan(p348)$tables$serie_tme),
                   c("identifiant", "empreinte", "statut", "hors_axes", "decalage_publication_mois", "fin_fenetre_143_12")) &&
           identical(canoniser_plan(p348)$tables$serie_tme$fin_fenetre_143_12, "mois_clos_arrete") &&
           is.null(canoniser_plan(plan_min())$tables$serie_tme$fin_fenetre_143_12) &&
           !identical(ecrire_plan(p348), ecrire_plan(plan_min())))
# Critère 6 : consignation dans la fiche de calcul (fiche$plan) ; aller-retour et rejeu.
verifier("critère 6 : plan avec l'entrée : identical(lire_plan(ecrire_plan(p)), canoniser_plan(p))",
         identical(lire_plan(ecrire_plan(p348)), canoniser_plan(p348)))
e348 <- entrees_couple(match("C1", COUPLES_REFERENCE$couple))
p348c <- e348$plan
p348c$tables$serie_tme$fin_fenetre_143_12 <- "decalage_publication"
r348 <- calculer_provisions(e348$base, p348c, e348$tables)
r348_sans <- calculer_provisions(e348$base, e348$plan, e348$tables)
f348 <- lire_fiche(ecrire_fiche(r348$fiche))
verifier("critère 6 : C1 avec l'entrée : fiche$plan la porte ; relue identique par lire_fiche(ecrire_fiche()) ; rejeu de la fiche relue : même objet",
         identical(r348$fiche$plan$tables$serie_tme$fin_fenetre_143_12, "decalage_publication") && identical(f348, r348$fiche) &&
           identical(f348$plan$tables$serie_tme$fin_fenetre_143_12, "decalage_publication") &&
           identical(rejouer_fiche(e348$base, f348, e348$tables)$resultat, r348))
verifier("C1 avec l'entrée (non lue hors de METHODES_ANC_143_12) : provisions, indicateurs et paramètres retenus identiques à ceux de C1 sans l'entrée",
         identical(r348$provisions, r348_sans$provisions) && identical(r348$indicateurs, r348_sans$indicateurs) &&
           identical(r348$fiche$parametres_retenus, r348_sans$fiche$parametres_retenus))

section("plan : méthode vap_indemnites_journalieres (spécification de B5, § 5.4 et § 5.6 ; #345, rang 4b)")

# plan du couple I3 (b5_plan_incapacite(), tests/b5_bases.R) : valide ; chaque entrée exigée sous la
# méthode, absente, est un refus plan_incomplet ; valeurs hors des listes fermées, taux_tarif et
# entrée solvabilite_2 du poste : plan_invalide
tb_ij <- b5_tables_incapacite("construite-arret-01")
p_ij <- b5_plan_incapacite("incapacite_construite", as.Date("2025-12-31"), tb_ij, b5_declarations_construite("regle"), "tous")
IJ <- c("postes", "incapacite", "indemnites_journalieres_en_cours")
verifier_egal("plan de I3 : valide ; paramètres canonisés dans l'ordre du schéma ; jours_par_an canonisé en integer",
              { cp_ij <- canoniser_plan(p_ij)$postes$incapacite$indemnites_journalieres_en_cours$parametres
                list(names(cp_ij), cp_ij$jours_par_an) },
              list(c("origine_duree_max", "jours_par_an", "part_securite_sociale", "service_suspendu", "origine_survie",
                     "anciennete_rechute", "franchise_discontinue"), 365L))
for (k in names(p_ij$postes$incapacite$indemnites_journalieres_en_cours$parametres)) {
  incomplet(paste0("vap_indemnites_journalieres : paramètre absent : ", k), sans(p_ij, c(IJ, "parametres", k)),
            paste0(paste(IJ, collapse = "$"), "$parametres$", k))
}
incomplet("vap_indemnites_journalieres : tables$maintien_incapacite absente", sans(p_ij, c("tables", "maintien_incapacite")),
          "tables$maintien_incapacite")
incomplet("vap_indemnites_journalieres : tables$serie_tme$fin_fenetre_143_12 absente", sans(p_ij, c("tables", "serie_tme", "fin_fenetre_143_12")),
          "tables$serie_tme$fin_fenetre_143_12")
incomplet("vap_indemnites_journalieres : taux du poste absent", sans(p_ij, c("taux", "incapacite")), "taux$incapacite")
incomplet("vap_indemnites_journalieres : chargement des échus absent",
          sans(p_ij, c("frais", "incapacite", "indemnites_journalieres_en_cours", "comptes_sociaux", "taux_chargement_psap")),
          "frais$incapacite$indemnites_journalieres_en_cours$comptes_sociaux$taux_chargement_psap")
incomplet("vap_indemnites_journalieres : revalorisation$rentes$incapacite absente", sans(p_ij, c("revalorisation", "rentes", "incapacite")),
          "revalorisation$rentes$incapacite")
for (x in list(list("jours_par_an", 364L), list("jours_par_an", 365.5), list("origine_duree_max", "declaration"),
               list("part_securite_sociale", 1.5), list("service_suspendu", "reprise_probable"),
               list("anciennete_rechute", "rechute"), list("franchise_discontinue", "cumul"), list("origine_survie", "survenance"))) {
  invalide(paste0("vap_indemnites_journalieres : ", x[[1L]], " = ", deparse(x[[2L]]), " : plan_invalide"),
           avec(p_ij, c(IJ, "parametres", x[[1L]]), x[[2L]]), paste0(paste(IJ, collapse = "$"), "$parametres$", x[[1L]]))
}
r <- refus_de(valider_plan(avec(p_ij, c("taux", "incapacite", "indemnites_journalieres_en_cours", "comptes_sociaux"), "taux_tarif")))
verifier_egal("vap_indemnites_journalieres : taux_tarif refusé (plan_invalide ; l'art. 143-12 ne connaît pas de taux du tarif)",
              if (is.null(r)) NULL else list(r$motif, conditionMessage(r)),
              list("plan_invalide", paste0("plan : taux$incapacite$indemnites_journalieres_en_cours$comptes_sociaux : taux_tarif refus\u00e9 ",
                                           "pour la m\u00e9thode vap_indemnites_journalieres (l'art. 143-12 ne conna\u00eet pas de taux du tarif)")))
invalide("vap_indemnites_journalieres : entrée solvabilite_2 du taux du poste : plan_invalide (entrée inconnue du schéma)",
         avec(p_ij, c("taux", "incapacite", "indemnites_journalieres_en_cours", "solvabilite_2"), 0.01),
         "taux$incapacite$indemnites_journalieres_en_cours$solvabilite_2")

verifier("garde interne : une garantie à la fois de vap_indemnites_journalieres et de vap_rente au catalogue est une erreur interne (.controler_ij_rentes(), lue par .v_taux(), .v_frais() et .v_revalorisation()) ; catalogue livré : aucune",
         grepl("erreur interne de provie", tryCatch(ns$.controler_ij_rentes("g", c("g", "h")), error = conditionMessage)) &&
           is.null(ns$.controler_ij_rentes(ns$.garanties_ij_catalogue(catalogue_garanties()), ns$.garanties_rente_catalogue(catalogue_garanties()))))

section("plan : exports (critère 1.9)")

exports <- getNamespaceExports("provie")
verifier("exports du § 2.9 : valider_plan, canoniser_plan, ecrire_plan, lire_plan, ecrire_fiche, lire_fiche, catalogue_garanties",
         all(c("valider_plan", "canoniser_plan", "ecrire_plan", "lire_plan", "ecrire_fiche", "lire_fiche",
               "catalogue_garanties") %in% exports))
verifier("construire_fiche() et controler_rejeu() ne sont pas exportés ; rejouer_fiche() l'est, avec calculer_provisions() (issue 4, #67)",
         !any(c("construire_fiche", "controler_rejeu") %in% exports) && "rejouer_fiche" %in% exports)
verifier("méthodes print et format de plan_calcul et fiche_calcul enregistrées",
         all(vapply(list(c("format", "plan_calcul"), c("print", "plan_calcul"), c("format", "fiche_calcul"),
                         c("print", "fiche_calcul")),
                    function(m) !is.null(utils::getS3method(m[1L], m[2L], optional = TRUE)), NA)))
sortie <- utils::capture.output(res <- print(cp))
verifier("print(plan) : décomptes, rend le plan invisible", identical(res, cp) && identical(sortie, utils::capture.output(cat(format(cp), sep = "\n"))) &&
           identical(format(cp)[1L], "plan de calcul (version 1, arr\u00eat\u00e9 2025-12-31)"))
sortie <- utils::capture.output(res <- print(fiche))
verifier("print(fiche) : décomptes, rend la fiche invisible", identical(res, fiche) && identical(sortie, utils::capture.output(cat(format(fiche), sep = "\n"))) &&
           startsWith(format(fiche)[1L], "fiche de calcul (version 1) : R "))
verifier("format(plan relu non validé) : sans erreur", is.character(format(lire_plan(ns$ecrire_liste(list(graine = 1L))))))

section("plan : poste des tardifs, schéma et refus (spécification de B3b, § C.2 et § D.3 ; M904, Q9, Q23, Q24 ; #259)")

# Chaque refus est un témoin du rang 4b : à d19492a, postes$deces$tardifs est une entrée inconnue
# du schéma (plan_invalide), et le plan de B2 sans le poste est valide.
TARD <- c("postes", "deces", "tardifs")
NB <- c(TARD, "nombre", "parametres")
CM <- c(TARD, "cout_moyen", "parametres")
chemin_de <- function(x) paste(x, collapse = "$")
verifier("plan minimal avec le poste des tardifs : valide ; composantes canonisées dans l'ordre du catalogue (nombre, cout_moyen)",
         inherits(valider_plan(plan_min()), "plan_calcul") && identical(names(canoniser_plan(plan_min())$postes$deces$tardifs),
                                                                        c("nombre", "cout_moyen")))
verifier_egal("listes fermées de plan égales à celles de triangle (périodes, têtes sans unité)",
              list(ns$.PERIODES_TRIANGLE_PLAN, ns$.TETES_SANS_UNITE_PLAN), list(ns$.PERIODES_TRIANGLE, ns$.TETES_SANS_UNITE))
# plan_incomplet (§ D.3, « Refus »)
incomplet("tardifs : poste absent", sans(plan_min(), TARD), chemin_de(TARD))
for (k in c("nombre", "cout_moyen")) incomplet(paste("tardifs : composante absente :", k), sans(plan_min(), c(TARD, k)), chemin_de(c(TARD, k)))
for (k in c("periode", "maille", "queue", "tete_sans_unite")) {
  incomplet(paste("tardifs, nombre : paramètre absent :", k), sans(plan_min(), c(NB, k)), chemin_de(c(NB, k)))
}
for (k in c("facteur", "ecart_type_estimation", "sigma")) {
  incomplet(paste("tardifs, nombre : élément de la queue absent :", k), sans(plan_min(), c(NB, "queue", k)), chemin_de(c(NB, "queue", k)))
}
for (k in c("taux_sans_suite", "structure_familiale", "age_limite_enfant_majoration", "liens_conjoint_majoration",
            "survenances_cout", "date_deces", "taux_evolution_capitaux")) {
  incomplet(paste("tardifs, cout_moyen : paramètre absent :", k), sans(plan_min(), c(CM, k)), chemin_de(c(CM, k)))
}
p_regl <- avec(plan_min(), c(TARD, "cout_moyen", "methode"), "cout_moyen_capital_reglement")
incomplet("tardifs, cout_moyen_capital_reglement : delai_reglement_jours absent", p_regl, chemin_de(c(CM, "delai_reglement_jours")))
incomplet("tardifs, cout_moyen_capital_reglement : revalorisation$capital_deces$taux_futur absent",
          avec(p_regl, c(CM, "delai_reglement_jours"), 30L), "revalorisation$capital_deces$taux_futur")
verifier("tardifs, cout_moyen_capital_reglement avec delai_reglement_jours et taux_futur : valide ; delai_reglement_jours admis sous cout_moyen_capital",
         inherits(valider_plan(avec(avec(p_regl, c(CM, "delai_reglement_jours"), 30L), c("revalorisation", "capital_deces", "taux_futur"), 0.03)),
                  "plan_calcul") && inherits(valider_plan(avec(plan_min(), c(CM, "delai_reglement_jours"), 30L)), "plan_calcul"))
incomplet("tardifs : frais du poste absents", sans(plan_min(), c("frais", "deces", "tardifs")), "frais$deces$tardifs")
incomplet("tardifs : taux_chargement_psap absent", sans(plan_min(), c("frais", "deces", "tardifs", "comptes_sociaux", "taux_chargement_psap")),
          "frais$deces$tardifs$comptes_sociaux$taux_chargement_psap")
# plan_invalide : hors domaine (Q23 pour la queue)
invalide("tardifs, nombre : période hors liste (semaine)", avec(plan_min(), c(NB, "periode"), "semaine"), chemin_de(c(NB, "periode")))
invalide("tardifs, nombre : tete_sans_unite hors liste (garder)", avec(plan_min(), c(NB, "tete_sans_unite"), "garder"),
         chemin_de(c(NB, "tete_sans_unite")))
invalide("tardifs, nombre : facteur de queue < 1 (0,99 ; Q23)", avec(plan_min(), c(NB, "queue", "facteur"), 0.99), chemin_de(c(NB, "queue", "facteur")))
invalide("tardifs, nombre : facteur de queue entier (1L, non double)", avec(plan_min(), c(NB, "queue", "facteur"), 1L),
         chemin_de(c(NB, "queue", "facteur")))
invalide("tardifs, nombre : écart-type d'estimation de la queue négatif", avec(plan_min(), c(NB, "queue", "ecart_type_estimation"), -0.1),
         chemin_de(c(NB, "queue", "ecart_type_estimation")))
r <- refus_de(valider_plan(avec(plan_min(), c(NB, "queue", "sigma"), -1)))
verifier("tardifs, nombre : sigma négatif : plan_invalide, message qui décrit σ_ult et son unité (#253, point 1 ; Q23)",
         !is.null(r) && r$motif == "plan_invalide" && identical(r$attendu, chemin_de(c(NB, "queue", "sigma"))) &&
           grepl("Mack 1999, p. 364", conditionMessage(r), fixed = TRUE) &&
           grepl("dimension d'un nombre de dossiers", conditionMessage(r), fixed = TRUE) &&
           grepl("ecart_type_estimation, s_ult, sans dimension", conditionMessage(r), fixed = TRUE))
invalide("tardifs, nombre : sigma infini", avec(plan_min(), c(NB, "queue", "sigma"), Inf), chemin_de(c(NB, "queue", "sigma")))
invalide("tardifs, nombre : méthode hors des options de la composante (cout_moyen_capital)",
         avec(plan_min(), c(TARD, "nombre", "methode"), "cout_moyen_capital"), chemin_de(c(TARD, "nombre", "methode")))
invalide("tardifs, cout_moyen : survenances_cout 0", avec(plan_min(), c(CM, "survenances_cout"), 0L), chemin_de(c(CM, "survenances_cout")))
invalide("tardifs, cout_moyen : date_deces hors liste (debut_periode)", avec(plan_min(), c(CM, "date_deces"), "debut_periode"),
         chemin_de(c(CM, "date_deces")))
invalide("tardifs, cout_moyen : taux_evolution_capitaux -1 (domaine ]-1 ; Inf[)", avec(plan_min(), c(CM, "taux_evolution_capitaux"), -1),
         chemin_de(c(CM, "taux_evolution_capitaux")))
invalide("tardifs, cout_moyen : taux_sans_suite 1,5", avec(plan_min(), c(CM, "taux_sans_suite"), 1.5), chemin_de(c(CM, "taux_sans_suite")))
invalide("tardifs, cout_moyen : probabilite_reconnaissance_iad déclarée (entrée inconnue, Q4)",
         avec(plan_min(), c(CM, "probabilite_reconnaissance_iad"), 1), chemin_de(c(CM, "probabilite_reconnaissance_iad")))
r <- refus_de(valider_plan(avec(plan_min(), c(CM, "probabilite_reconnaissance_iad"), 1)))
verifier("tardifs, cout_moyen : probabilite_reconnaissance_iad : message « entrée inconnue du schéma »",
         !is.null(r) && grepl("inconnue du sch", conditionMessage(r), fixed = TRUE))
# Q9 : paramètres de reconstitution égaux à ceux de P1
for (x in list(list("structure_familiale", list(taux_conjoint = 0.5, nombre_enfants = 2)),
               list("age_limite_enfant_majoration", 25L), list("liens_conjoint_majoration", "conjoint"))) {
  invalide(paste0("tardifs, cout_moyen : ", x[[1L]], " différent de celui de P1 (Q9)"), avec(plan_min(), c(CM, x[[1L]]), x[[2L]]),
           chemin_de(c(CM, x[[1L]])))
}
# #100 (spécification de B4b, § 2.1, QB4b-5 (a)) : loi_age_enfant admise dans P1, P2 et cout_moyen ;
# exigée de chacun sous une hypothèse D03a `regle` de comptes_sociaux du poste ou de `tous`
# (plan_incomplet) ; égale d'un poste à l'autre (plan_invalide, chemin du second poste dans l'ordre
# du plan canonique) ; constante de plan égale à celle d'`engagement`
P1P <- c("postes", "deces", "sinistres_declares_non_regles", "parametres")
P2P <- c("postes", "deces", "capitaux_non_reclames", "parametres")
d03a_100 <- function(p, poste = "tous") {
  avec(p, c("donnees", "hypotheses"), list(list(motif = "D03a", referentiel = "comptes_sociaux", poste = poste, valeur = "regle")))
}
loi3 <- function(p, l = LOI_AGE_ENFANT_REFERENCE, ou = list(P1P, P2P, CM)) {
  for (x in ou) p <- avec(p, c(x, "loi_age_enfant"), l)
  p
}
verifier_egal("#100 (B4c, #326) : une seule constante du paramètre de fin de charge, PARAMETRE_FIN_CHARGE de garanties ; les copies de plan et d'engagement ont disparu",
              list(ns$PARAMETRE_FIN_CHARGE, exists(".PARAMETRE_FIN_CHARGE_PLAN", envir = ns, inherits = FALSE),
                   exists(".PARAMETRE_FIN_CHARGE", envir = ns, inherits = FALSE)),
              list("age_limite", FALSE, FALSE))
verifier_egal("#100 : D03a regle de tous sans loi_age_enfant : plan_incomplet sur P2 (premier poste du plan canonique, capitaux_non_reclames) ; loi sur P1 seul : sur P2 ; sur P1 et P2 : sur cout_moyen ; sur les trois : valide ; D03a du seul poste capitaux_non_reclames, loi sur P2 seul : valide ; sans D03a : valide sans loi",
              lapply(list(d03a_100(plan_min()), loi3(d03a_100(plan_min()), ou = list(P1P)), loi3(d03a_100(plan_min()), ou = list(P1P, P2P)),
                          loi3(d03a_100(plan_min())), loi3(d03a_100(plan_min(), "capitaux_non_reclames"), ou = list(P2P)), plan_min()),
                     function(p) { r <- refus_de(valider_plan(p)); if (is.null(r)) "valide" else c(r$motif, r$attendu) }),
              list(c("plan_incomplet", chemin_de(c(P2P, "loi_age_enfant"))), c("plan_incomplet", chemin_de(c(P2P, "loi_age_enfant"))),
                   c("plan_incomplet", chemin_de(c(CM, "loi_age_enfant"))), "valide", "valide", "valide"))
invalide("#100 : loi_age_enfant de cout_moyen différente de celle de P1 (QB4b-5)",
         loi3(loi3(d03a_100(plan_min())), list(age = 5L, probabilite = 1), list(CM)), chemin_de(c(CM, "loi_age_enfant")))
invalide("#100 : loi_age_enfant de P1 différente de celle de P2, sans D03a (QB4b-5 ; P2 premier dans l'ordre canonique)",
         loi3(loi3(plan_min(), ou = list(P1P)), list(age = 5L, probabilite = 1), list(P2P)), chemin_de(c(P1P, "loi_age_enfant")))
verifier("#100 : loi_age_enfant somme à 1 à 1e-12 près : 1 - 5e-13 admis ; 1 - 2e-12 refusé (plan_invalide)",
         inherits(valider_plan(loi3(plan_min(), list(age = 0:1, probabilite = c(0.5, 0.5 - 5e-13)))), "plan_calcul") &&
           identical(refus_de(valider_plan(loi3(plan_min(), list(age = 0:1, probabilite = c(0.5, 0.5 - 2e-12)))))$motif, "plan_invalide"))
verifier("tardifs, cout_moyen : liens_conjoint_majoration de P1 dans un autre ordre : admis (égalité des valeurs canoniques)",
         inherits(valider_plan(avec(plan_min(), c(CM, "liens_conjoint_majoration"), c("partenaire_pacs", "concubin", "conjoint"))),
                  "plan_calcul"))
# maille (M889 ; ADR 0013, point 13)
seg_t <- function(p, segs, maille = "ensemble") avec(avec(p, c("perimetre", "segmentations"), segs), c(NB, "maille"), maille)
invalide("tardifs, nombre : maille absente de perimetre$segmentations", seg_t(plan_min(), list(), "nc"), chemin_de(c(NB, "maille")))
invalide("tardifs, nombre : maille de règle annee_survenance (M889)",
         seg_t(plan_min(), list(an = list(regle = "annee_survenance")), "an"), chemin_de(c(NB, "maille")))
verifier("tardifs, nombre : maille nature_contrat (sans segment_non_determine, M904) et maille adherent (avec son libellé) : admises",
         inherits(valider_plan(seg_t(plan_min(), list(nc = list(regle = "nature_contrat")), "nc")), "plan_calcul") &&
           inherits(valider_plan(seg_t(plan_min(), list(ad = list(regle = "adherent", segment_non_determine = "nd")), "ad")), "plan_calcul"))
# M904 : segment_non_determine d'une règle sans libellé désigné, exigé ssi la segmentation n'est
# pas la maille d'un poste d'unité survenances (à d19492a : entrée inconnue du schéma)
for (regle in c("contrat", "nature_contrat")) {
  incomplet(paste0("M904 : segmentation ", regle, " qui n'est pas la maille : segment_non_determine exigé"),
            seg_t(plan_min(), list(s1 = list(regle = regle))), "perimetre$segmentations$s1$segment_non_determine")
  invalide(paste0("M904 : segmentation ", regle, " maille des tardifs : segment_non_determine refusé (entrée inconnue)"),
           seg_t(plan_min(), list(s1 = list(regle = regle, segment_non_determine = "nd")), "s1"),
           "perimetre$segmentations$s1$segment_non_determine")
}
incomplet("M904 : segmentation ligne_activite qui n'est pas la maille : segment_non_determine exigé",
          seg_t(plan_min(), list(s1 = list(regle = "ligne_activite", correspondance = list(deces = "32")))),
          "perimetre$segmentations$s1$segment_non_determine")
verifier("M904 : segmentation contrat qui n'est pas la maille, avec segment_non_determine : admise et canonisée (regle, segment_non_determine)",
         identical(names(canoniser_plan(seg_t(plan_min(), list(s1 = list(segment_non_determine = "nd", regle = "contrat"))))$perimetre$segmentations$s1),
                   c("regle", "segment_non_determine")))
# Q24 (M884) : D05 sous H de clé decompte=non_compte, poste tardifs ou tous : plan_invalide ;
# decompte=compte, ou poste P1 : admis
d05 <- function(valeur, poste) plan192(hyp192("D05", valeur, poste))
for (po in c("tardifs", "tous")) {
  invalide(paste0("Q24 : D05 decompte=non_compte déclarée pour le poste ", po), d05("motif=sans_suite;decompte=non_compte", po),
           "donnees$hypotheses")
}
verifier("Q24 : D05 decompte=compte pour tardifs, et decompte=non_compte pour P1 : admises",
         inherits(valider_plan(d05("motif=sans_suite;decompte=compte", "tardifs")), "plan_calcul") &&
           inherits(valider_plan(d05("motif=refus;decompte=non_compte", "sinistres_declares_non_regles")), "plan_calcul"))
# #273 (rang 6 de B3r) : les postes d'unité survenances sont ceux du périmètre, pas de names(postes) ;
# à 1e88571, `tardifs` (deces) était lu dès qu'un poste deces était déclaré, hors périmètre compris.
# Catalogue à deux garanties (cat192 : deces, plus arret/pt, hors de tout plan de B2) : D05
# decompte=non_compte pour `tous`, appel direct de .v_decompte_tardifs()
h273 <- list(list(motif = "D05", referentiel = "comptes_sociaux", poste = "tous", valeur = "motif=sans_suite;decompte=non_compte"))
r273 <- function(garanties) tryCatch({ ns$.v_decompte_tardifs(list(hypotheses = h273), garanties, cat192); "admise" },
                                     refus_provie = function(e) list(e$motif, e$attendu), error = function(e) conditionMessage(e))
verifier_egal("#273 catalogue à deux garanties : D05 decompte=non_compte pour tous, tardifs hors du périmètre (arret) : admise",
              r273("arret"), "admise")
verifier_egal("#273 catalogue à deux garanties : D05 decompte=non_compte pour tous, tardifs au périmètre (deces, ou deces et arret) : plan_invalide",
              list(r273("deces"), r273(c("deces", "arret"))),
              list(list("plan_invalide", "donnees$hypotheses"), list("plan_invalide", "donnees$hypotheses")))
# restitution$triangles, liste fermée {aucun, postes} (spécification de B3b, § D.16, Q22, M976 ;
# #260) : à c4724f5, « postes » refusé (aucun seul au rang 4b) ; hors liste (tous, plus haut),
# vecteur de deux valeurs, non chaîne, NA : plan_invalide qui nomme le chemin
verifier_egal("restitution$triangles : aucun et postes admis, canonisés tels quels (Q22)",
              list(canoniser_plan(plan_min())$restitution$triangles,
                   canoniser_plan(avec(plan_min(), c("restitution", "triangles"), "postes"))$restitution$triangles),
              list("aucun", "postes"))
invalide("restitution$triangles : deux valeurs (aucun, postes)", avec(plan_min(), c("restitution", "triangles"), c("aucun", "postes")),
         "restitution$triangles")
invalide("restitution$triangles : non chaîne (1L)", avec(plan_min(), c("restitution", "triangles"), 1L), "restitution$triangles")
invalide("restitution$triangles : NA", avec(plan_min(), c("restitution", "triangles"), NA_character_), "restitution$triangles")

section("plan : postes de rente, exigences tirées de la méthode vap_rente (#281, rang 4b ; spécification de B4, § B.2, § B.16, critère 4)")
source(file.path(racine, "tests", "b4_bases.R"))
# plan du couple R3 (tests/b4_bases.R), empreintes de forme valide : aucune table n'est lue ici
tb_r <- lapply(list(mortalite_conjoint_cs_f = "rentes_fictive_b4_f", mortalite_conjoint_cs_m = "rentes_fictive_b4_m",
                    serie_tme = "tme_fictive_b4"), function(id) list(identifiant = id, origine = list(empreinte = strrep("c", 32))))
plan_r <- function() b4_plan_rentes(as.Date("2025-12-31"), tb_r, b4_declarations_rentes(), "tous")
sans <- function(chemin) {
  p <- plan_r()
  p[[chemin]] <- NULL
  p
}
retirer <- function(p, cles) {
  if (length(cles) == 1L) { p[[cles]] <- NULL; return(p) }
  p[[cles[1L]]] <- retirer(p[[cles[1L]]], cles[-1L])
  p
}
verifier("plan du couple R3 (rente_conjoint, rentes_en_service et arrerages_echus) : valide", inherits(valider_plan(plan_r()), "plan_calcul"))
# D05 decompte=non_compte pour `tous` sur un périmètre de rentes seules (#328 ; M884, voulu : poste
# tardifs des deux rentes) : plan_invalide sur donnees$hypotheses, poste tardifs nommé une fois
# (avant : « tardifs, tardifs », un par garantie) ; le même plan sans la déclaration est admis
plan_r_d05 <- function() {
  p <- plan_r()
  p$donnees$hypotheses <- c(p$donnees$hypotheses, list(list(motif = "D05", referentiel = "comptes_sociaux", poste = "tous",
                                                            valeur = "motif=sans_suite;decompte=non_compte")))
  p
}
r_d05_r <- refus_de(valider_plan(plan_r_d05()))
verifier_egal("#328 : plan de rentes seules (rente_conjoint, rente_education, poste tardifs) avec D05 decompte=non_compte pour tous : plan_invalide (donnees$hypotheses), message « pour le poste tardifs et pour tous », sans « tardifs, tardifs » ; sans la déclaration : admis",
              list(names(plan_r()$postes), all(vapply(plan_r()$postes, function(x) "tardifs" %in% names(x), NA)),
                   r_d05_r$motif, r_d05_r$attendu, grepl("pour le poste tardifs et pour tous", conditionMessage(r_d05_r), fixed = TRUE),
                   grepl("tardifs, tardifs", conditionMessage(r_d05_r), fixed = TRUE), inherits(valider_plan(plan_r()), "plan_calcul")),
              list(c("rente_conjoint", "rente_education"), TRUE, "plan_invalide", "donnees$hypotheses", TRUE, FALSE, TRUE))
manquants <- list(
  c("tables", "mortalite_conjoint_cs"), c("tables", "remariage"), c("tables", "serie_tme"),
  c("taux", "rente_conjoint", "rentes_en_service", "comptes_sociaux"),
  c("frais", "rente_conjoint", "rentes_en_service", "comptes_sociaux", "taux_chargement_gestion"),
  c("frais", "rente_conjoint", "arrerages_echus", "comptes_sociaux", "taux_chargement_psap"),
  c("revalorisation", "rentes", "rente_conjoint", "regle"),
  c("revalorisation", "rentes", "rente_conjoint", "contrat_en_cours", "taux_futur"),
  c("revalorisation", "rentes", "rente_conjoint", "contrat_resilie", "taux_futur"),
  c("conventions", "limite_age"),
  c("postes", "rente_conjoint", "rentes_en_service"),
  c("postes", "rente_conjoint", "rentes_en_service", "parametres", "origine_survie"),
  c("postes", "rente_conjoint", "rentes_en_service", "parametres", "rente_suspendue"),
  c("postes", "rente_conjoint", "rentes_en_service", "parametres", "ecart_age_conjoint"),
  c("postes", "rente_conjoint", "arrerages_echus"))
for (m in manquants) {
  verifier_chemin(paste0("§ B.2 : ", paste(m, collapse = "$"), " absent : plan_incomplet qui nomme le chemin"),
                  valider_plan(retirer(plan_r(), m)), "plan_incomplet", paste(m, collapse = "$"))
}
p_abs <- plan_r()
p_abs$tables$mortalite_conjoint_cs <- "aucun"
p_hyp <- plan_r()
p_hyp$donnees$hypotheses[[1L]]$poste <- "arrerages_echus"
p_sexe <- plan_r()
p_sexe$tables$mortalite_conjoint_cs <- list(F = p_sexe$tables$mortalite_conjoint_cs$F)
p_d03a <- plan_r()
p_d03a$donnees$hypotheses <- p_d03a$donnees$hypotheses[-1L]
p_d03a$postes$rente_conjoint$rentes_en_service$parametres$ecart_age_conjoint <- NULL
p_d03a$donnees$hypotheses[[length(p_d03a$donnees$hypotheses) + 1L]] <- list(motif = "D03a", referentiel = "comptes_sociaux",
                                                                            poste = "sinistres_declares_non_regles", valeur = "regle")
verifier_egal("§ B.2 : absence déclarée sur mortalite_conjoint_cs (non admise) et hypothèse déclarée pour arrerages_echus (QB12) : plan_invalide ; table par sexe incomplète : plan_invalide ; ecart_age_conjoint non exigé sans D03a regle de rentes_en_service ou tous",
              list(refus_de(valider_plan(p_abs))$motif, refus_de(valider_plan(p_hyp))$motif, refus_de(valider_plan(p_sexe))$motif,
                   inherits(valider_plan(p_d03a), "plan_calcul")),
              list("plan_invalide", "plan_invalide", "plan_invalide", TRUE))
p_s2 <- plan_r()
p_s2$perimetre$referentiels <- c("comptes_sociaux", "solvabilite_2")
p_val <- plan_r()
p_val$postes$rente_conjoint$rentes_en_service$parametres$origine_survie <- "derniere_information"
verifier_egal("§ B.2 : solvabilite_2 refusé (G3) ; origine_survie hors de la liste fermée (arrete seule en B4, QB2) : plan_invalide",
              list(refus_de(valider_plan(p_s2))$motif, refus_de(valider_plan(p_val))$motif), list("plan_invalide", "plan_invalide"))
verifier_egal("§ B.2 : plan canonique : table par sexe en list(F, M), absence déclarée « aucun », sections taux, frais et revalorisation$rentes de la garantie",
              {
                cp <- canoniser_plan(plan_r())
                list(names(cp$tables$mortalite_conjoint_cs), cp$tables$remariage, names(cp$revalorisation), cp$taux$rente_conjoint$rentes_en_service$comptes_sociaux)
              },
              list(c("F", "M"), "aucun", "rentes", "taux_tarif"))
verifier("§ B.2 : les plans du capital décès sont inchangés par les entrées des rentes (plan minimal de B2 canonique identique à lui-même relu)",
         identical(canoniser_plan(plan_min()), lire_plan(ecrire_plan(plan_min()))))
# revue finale de la PR #278 (/code-review) : conventions$limite_age n'est exigée que pour une garantie
# de rente du périmètre (intersection, comme tables, taux, frais et revalorisation) ; un plan au
# périmètre deces qui porte une déclaration postes$rente_conjoint, sans limite_age, est valide
p_hors <- plan_min()
p_hors$postes$rente_conjoint <- plan_r()$postes$rente_conjoint
verifier_egal("§ B.2 : postes$rente_conjoint déclaré hors du périmètre (deces), sans conventions$limite_age : plan valide (limite_age exigée pour une garantie de rente du périmètre seule)",
              list(is.null(p_hors$conventions$limite_age), refus_de(valider_plan(p_hors))), list(TRUE, NULL))

section("plan : poste tardifs des rentes (#328, rang 5 de B4c ; spécification de B4c, § 4.5 et § 5.2)")
# plan_r() porte le poste tardifs des deux garanties de rente (b4_plan_rentes(), valeurs des plans de
# référence) ; chaque entrée du § 5.2 est exigée, sans valeur par défaut
verifier_egal("§ 5.2 : plan canonique : composantes nombre (deces_tardifs_taux_ouverture) et cout_moyen (vap_moyenne_ouverture) de tardifs des deux garanties ; taux et frais du poste",
              {
                cp <- canoniser_plan(plan_r())
                list(vapply(c("rente_conjoint", "rente_education"), function(g) {
                  paste(cp$postes[[g]]$tardifs$nombre$methode, cp$postes[[g]]$tardifs$cout_moyen$methode)
                }, "", USE.NAMES = FALSE), cp$taux$rente_education$tardifs$comptes_sociaux,
                cp$frais$rente_conjoint$tardifs$comptes_sociaux)
              },
              list(rep("deces_tardifs_taux_ouverture vap_moyenne_ouverture", 2L), "taux_tarif",
                   list(taux_chargement_gestion = 0.03, taux_chargement_psap = 0.01)))
manquants_328 <- list(
  c("postes", "rente_conjoint", "tardifs"), c("postes", "rente_conjoint", "tardifs", "nombre"),
  c("postes", "rente_conjoint", "tardifs", "cout_moyen"),
  c("postes", "rente_conjoint", "tardifs", "nombre", "parametres", "periode"),
  c("postes", "rente_conjoint", "tardifs", "nombre", "parametres", "queue"),
  c("postes", "rente_conjoint", "tardifs", "nombre", "parametres", "tete_sans_unite"),
  c("postes", "rente_education", "tardifs", "cout_moyen", "parametres", "survenances_cout"),
  c("postes", "rente_education", "tardifs", "cout_moyen", "parametres", "date_deces"),
  c("postes", "rente_education", "tardifs", "cout_moyen", "parametres", "taux_evolution_rentes"),
  c("postes", "rente_education", "tardifs", "cout_moyen", "parametres", "origine_survie"),
  c("postes", "rente_education", "tardifs", "cout_moyen", "parametres", "debut_service"),
  c("postes", "rente_education", "tardifs", "cout_moyen", "parametres", "poursuite_etudes"),
  c("taux", "rente_conjoint", "tardifs", "comptes_sociaux"),
  c("frais", "rente_conjoint", "tardifs", "comptes_sociaux", "taux_chargement_gestion"),
  c("frais", "rente_education", "tardifs", "comptes_sociaux", "taux_chargement_psap"))
for (m in manquants_328) {
  verifier_chemin(paste0("§ 5.2 : ", paste(m, collapse = "$"), " absent : plan_incomplet qui nomme le chemin"),
                  valider_plan(retirer(plan_r(), m)), "plan_incomplet", paste(m, collapse = "$"))
}
modifier_328 <- function(f) { p <- plan_r(); f(p) }
invalides_328 <- list(
  list("taux_evolution_rentes -1", "postes$rente_conjoint$tardifs$cout_moyen$parametres$taux_evolution_rentes",
       function(p) { p$postes$rente_conjoint$tardifs$cout_moyen$parametres$taux_evolution_rentes <- -1; p }),
  list("taux_evolution_rentes entier", "postes$rente_conjoint$tardifs$cout_moyen$parametres$taux_evolution_rentes",
       function(p) { p$postes$rente_conjoint$tardifs$cout_moyen$parametres$taux_evolution_rentes <- 0L; p }),
  list("survenances_cout 0", "postes$rente_conjoint$tardifs$cout_moyen$parametres$survenances_cout",
       function(p) { p$postes$rente_conjoint$tardifs$cout_moyen$parametres$survenances_cout <- 0L; p }),
  list("date_deces hors liste", "postes$rente_conjoint$tardifs$cout_moyen$parametres$date_deces",
       function(p) { p$postes$rente_conjoint$tardifs$cout_moyen$parametres$date_deces <- "debut_periode"; p }),
  list("debut_service hors liste", "postes$rente_conjoint$tardifs$cout_moyen$parametres$debut_service",
       function(p) { p$postes$rente_conjoint$tardifs$cout_moyen$parametres$debut_service <- "survenance"; p }),
  list("paramètre inconnu (taux_evolution_capitaux)", "postes$rente_conjoint$tardifs$cout_moyen$parametres$taux_evolution_capitaux",
       function(p) { p$postes$rente_conjoint$tardifs$cout_moyen$parametres$taux_evolution_capitaux <- 0; p }),
  list("méthode du décès pour le nombre", "postes$rente_conjoint$tardifs$nombre$methode",
       function(p) { p$postes$rente_conjoint$tardifs$nombre$methode <- "chain_ladder_nombres"; p }),
  list("facteur de queue < 1", "postes$rente_conjoint$tardifs$nombre$parametres$queue$facteur",
       function(p) { p$postes$rente_conjoint$tardifs$nombre$parametres$queue$facteur <- 0.5; p }),
  list("maille inconnue", "postes$rente_conjoint$tardifs$nombre$parametres$maille",
       function(p) { p$postes$rente_conjoint$tardifs$nombre$parametres$maille <- "college"; p }),
  list("frais de gestion négatif", "frais$rente_conjoint$tardifs$comptes_sociaux$taux_chargement_gestion",
       function(p) { p$frais$rente_conjoint$tardifs$comptes_sociaux$taux_chargement_gestion <- -0.01; p }),
  list("ecart_age_conjoint différent des autres noeuds (QB4b-5)", "postes$rente_conjoint$tardifs$cout_moyen$parametres$ecart_age_conjoint",
       function(p) { p$postes$rente_conjoint$tardifs$cout_moyen$parametres$ecart_age_conjoint <- 4L; p }),
  list("loi_age_enfant différente des autres noeuds (QB4b-5)", "postes$rente_education$tardifs$cout_moyen$parametres$loi_age_enfant",
       function(p) { p$postes$rente_education$tardifs$cout_moyen$parametres$loi_age_enfant <- list(age = 0:9, probabilite = rep(0.1, 10L)); p }))
for (cas in invalides_328) {
  verifier_chemin(paste0("§ 4.5, § 5.2 : ", cas[[1L]], " : plan_invalide qui nomme le chemin"), valider_plan(modifier_328(cas[[3L]])),
                  "plan_invalide", cas[[2L]])
}
# exigences sous une hypothèse D03a `regle` de comptes_sociaux déclarée pour tardifs (comme le champ
# famille_connue des rentes à constituer) : ecart_age_conjoint, et loi_age_enfant pour la garantie à
# plusieurs bénéficiaires ; sans elle, ni l'un ni l'autre n'est exigé
d03a_328 <- function(p) {
  p$donnees$hypotheses[[length(p$donnees$hypotheses) + 1L]] <- list(motif = "D03a", referentiel = "comptes_sociaux", poste = "tardifs",
                                                                    valeur = "regle")
  p
}
verifier_chemin("§ 4.5 : D03a `regle` déclarée pour tardifs, ecart_age_conjoint absent de la composante cout_moyen : plan_incomplet",
                valider_plan(modifier_328(function(p) {
                  p <- d03a_328(p); p$postes$rente_conjoint$tardifs$cout_moyen$parametres$ecart_age_conjoint <- NULL; p })),
                "plan_incomplet", "postes$rente_conjoint$tardifs$cout_moyen$parametres$ecart_age_conjoint")
verifier_chemin("§ 4.5 : D03a `regle` déclarée pour tardifs, loi_age_enfant absente de la composante cout_moyen de rente_education : plan_incomplet",
                valider_plan(modifier_328(function(p) {
                  p <- d03a_328(p); p$postes$rente_education$tardifs$cout_moyen$parametres$loi_age_enfant <- NULL; p })),
                "plan_incomplet", "postes$rente_education$tardifs$cout_moyen$parametres$loi_age_enfant")
verifier("§ 4.5 : sans D03a `regle` de tardifs ni de tous en comptes_sociaux, ecart_age_conjoint et loi_age_enfant de la composante cout_moyen non exigés",
         inherits(valider_plan(modifier_328(function(p) {
           p$postes$rente_conjoint$tardifs$cout_moyen$parametres$ecart_age_conjoint <- NULL
           p$postes$rente_education$tardifs$cout_moyen$parametres$ecart_age_conjoint <- NULL
           p$postes$rente_education$tardifs$cout_moyen$parametres$loi_age_enfant <- NULL
           p })), "plan_calcul"))

section("plan : part déclarée du décès, tables$mortalite_arret_travail$surmortalite, et lien maintien_garantie_deces (#413 ; spécification de B5c, § 10.1 et § 10.2, critères 1 à 5 ; M1384)")
k413 <- catalogue_garanties()
MAT413 <- c("tables", "mortalite_arret_travail")
CHEMIN_MAT413 <- "tables$mortalite_arret_travail"
simple413 <- list(identifiant = "mortalite_fictive_v1_03", empreinte = strrep("d", 32), statut = "fictive", hors_axes = "refus")
entree413 <- c(simple413, list(surmortalite = list(incapacite = 1.5, invalidite = 0)))
avec413 <- function(e) avec(plan_min(), MAT413, e)
sans_coef413 <- function(etat) { x <- entree413; x$surmortalite[[etat]] <- NULL; x }
# états de .ETATS_SURMORTALITE : états payeurs des garanties liées par le lien, une loi non décomposée
# chacun (l'état désigne la loi ; ADR 0014, point 19, annotation du 22 décembre 2026)
lois413 <- unique(do.call(rbind, lapply(ns$garanties_liees_maintien(k413, "deces"), function(g) {
  l <- ns$lois_garantie(k413, g); l[c("etat", "usage", "causes_multiples")] })))
verifier_egal("états du noeud surmortalite : états payeurs des garanties liées, chacun d'une seule loi, non décomposée",
              list(ns$.ETATS_SURMORTALITE$mortalite_arret_travail, lois413$etat, lois413$usage, lois413$causes_multiples),
              list(c("incapacite", "invalidite"), c("incapacite", "invalidite"), c("maintien_incapacite", "maintien_invalidite"),
                   c(TRUE, TRUE)))
# Critère 1 : plan sans l'entrée admis, aucune entrée ajoutée.
# Depuis la naissance du poste (#414), tout plan de deces déclare une méthode du maintien : l'absence
# d'exigence se lit par appel direct au validateur de section, sous une autre méthode.
sans_methode413 <- function(x) {
  ns$.v_tables(k413, "deces", "comptes_sociaux", c(`deces/sinistres_declares_non_regles` = "capital_dossier"))(x, "tables")
}
tables_b2413 <- plan_min()$tables[c("mortalite_tarif", "serie_tme")]
verifier_egal("critère 1 : aucune méthode du maintien déclarée, entrée absente : admis, tables canoniques sans mortalite_arret_travail",
              names(sans_methode413(tables_b2413)), c("mortalite_tarif", "serie_tme"))
# Critère 2 : entrée admise et canonisée, refus.
melange413 <- entree413[rev(names(entree413))]
melange413$surmortalite <- melange413$surmortalite[c("invalidite", "incapacite")]
verifier_egal("critère 2 : entrée complète, clés en désordre, coefficient 0 : admise et canonisée (identifiant, empreinte, statut, hors_axes, surmortalite ; incapacite, invalidite)",
              canoniser_plan(avec413(melange413))$tables$mortalite_arret_travail, entree413)
verifier("critère 2 : aller-retour lire_plan(ecrire_plan()) du plan avec l'entrée",
         identical(lire_plan(ecrire_plan(avec413(entree413))), canoniser_plan(avec413(entree413))))
verifier_egal("critère 2 : entrée sans surmortalite, non lue : admise, aucun coefficient ajouté",
              sans_methode413(c(tables_b2413, list(mortalite_arret_travail = simple413)))$mortalite_arret_travail, simple413)
for (e in c("incapacite", "invalidite")) {
  verifier_chemin(paste0("critère 2 : coefficient ", e, " absent : plan_incomplet"),
                  valider_plan(avec413(sans_coef413(e))), "plan_incomplet",
                  paste0(CHEMIN_MAT413, "$surmortalite$", e))
  for (mauvais in list(-0.1, Inf, NaN, NA_real_, 1L, c(1, 2), "1")) {
    invalide(paste0("critère 2 : coefficient ", e, " = ", deparse(mauvais), " : plan_invalide"),
             avec413(avec(entree413, c("surmortalite", e), mauvais)), paste0(CHEMIN_MAT413, "$surmortalite$", e))
  }
}
invalide("critère 2 : état inconnu dans surmortalite : plan_invalide",
         avec413(avec(entree413, c("surmortalite", "clos"), 1)), paste0(CHEMIN_MAT413, "$surmortalite$clos"))
invalide("critère 2 : surmortalite scalaire : plan_invalide", avec413(avec(entree413, "surmortalite", 1.5)),
         paste0(CHEMIN_MAT413, "$surmortalite"))
for (u in c("mortalite_tarif", "serie_tme")) {
  invalide(paste0("critère 2 : surmortalite sur ", u, " : plan_invalide"),
           avec(plan_min(), c("tables", u, "surmortalite"), entree413$surmortalite), paste0("tables$", u, "$surmortalite"))
}
invalide("§ 10.2 : table par sexe list(F, M) : plan_invalide", avec413(list(F = entree413, M = entree413)), paste0(CHEMIN_MAT413, "$F"))
invalide("absence déclarée (aucun) : plan_invalide (entrée simple)", avec413("aucun"), CHEMIN_MAT413)
# Critère 3 : exigence, par appel direct au validateur de section ; `tables413` : les autres tables que lisent les deux méthodes.
tables413 <- plan_min()$tables
tables413$mortalite_arret_travail <- NULL
v_tables413 <- function(x, m, garanties = "deces") {
  ns$.v_tables(k413, garanties, "comptes_sociaux", c(`deces/maintien_garantie_deces` = m))(x, "tables")
}
for (m in ns$METHODES_MAINTIEN_DECES) {
  verifier_chemin(paste0("critère 3 : ", m, ", entrée absente : plan_incomplet"), v_tables413(tables413, m), "plan_incomplet",
                  CHEMIN_MAT413)
  verifier_chemin(paste0("critère 3 : ", m, ", surmortalite absent : plan_incomplet"),
                  v_tables413(c(tables413, list(mortalite_arret_travail = simple413)), m), "plan_incomplet",
                  paste0(CHEMIN_MAT413, "$surmortalite"))
  verifier_chemin(paste0("critère 3 : ", m, ", un coefficient absent : plan_incomplet"),
                  v_tables413(c(tables413, list(mortalite_arret_travail = sans_coef413("invalidite"))), m),
                  "plan_incomplet", paste0(CHEMIN_MAT413, "$surmortalite$invalidite"))
  verifier_egal(paste0("critère 3 : ", m, ", entrée complète : admise et canonisée"),
                v_tables413(c(tables413, list(mortalite_arret_travail = melange413)), m)$mortalite_arret_travail, entree413)
}
verifier_egal("critère 3 : exigence tirée des garanties du périmètre : méthode déclarée par deces hors du périmètre, entrée non exigée",
              v_tables413(list(), "temporaire_deces_arret", "incapacite"), list())
# Lien (§ 10.1) : exigé, list(), dès que deces et une garantie liée sont au périmètre.
v_liens413 <- function(x, garanties) ns$.v_liens(k413, garanties)(x, "liens")
lien413 <- function(...) list(deces = lapply(list(...), function(x) list(maintien_garantie_deces = x)))
for (g in c("incapacite", "invalidite")) {
  r <- refus_de(v_liens413(list(), c("deces", g)))
  verifier_egal(paste0("lien : deces et ", g, " au périmètre, lien absent : lien_non_declare"),
                list(r$motif, conditionMessage(r)),
                list("lien_non_declare", paste0("plan : liens : lien du catalogue non déclaré (deces -> ", g, ", maintien_garantie_deces)")))
  declare <- stats::setNames(list(list()), g)
  verifier_egal(paste0("lien : deces et ", g, " au périmètre, lien déclaré list() : admis"),
                v_liens413(do.call(lien413, declare), c("deces", g)), do.call(lien413, declare))
}
verifier_egal("lien : deces seul, puis incapacite seule au périmètre : non exigé ; déclaré : admis",
              list(v_liens413(list(), "deces"), v_liens413(list(), "incapacite"), v_liens413(lien413(incapacite = list()), "deces")),
              list(list(), list(), lien413(incapacite = list())))
verifier_chemin("lien : forme non vide : plan_invalide", v_liens413(lien413(incapacite = list(taux = 1)), c("deces", "incapacite")),
                "plan_invalide", "liens$deces$incapacite$maintien_garantie_deces$taux")

section("plan : poste maintien_garantie_deces (#414 ; spécification de B5c, § 6.1, § 6.3, § 7 et § 10.4 ; § 16, rang 3c, critère 3)")
PM414 <- c("postes", "deces", "maintien_garantie_deces", "parametres")
CHEMIN_PM414 <- "postes$deces$maintien_garantie_deces$parametres$"
TAUX414 <- c("taux", "deces", "maintien_garantie_deces", "comptes_sociaux")
FRAIS414 <- c("frais", "deces", "maintien_garantie_deces", "comptes_sociaux")
FIN414 <- c("tables", "serie_tme", "fin_fenetre_143_12")
# plan sous l'option psap_arret_travail (M82) : taux réel, chargement psap, fin de fenêtre de 143-12
psap414 <- function(m = "maintien_deces_decompose") {
  p <- avec(plan_min(m), c(PM414, "rattachement"), "psap_arret_travail")
  p <- avec(avec(p, TAUX414, 0.015), FRAIS414, list(taux_chargement_psap = 0.01))
  avec(p, FIN414, "mois_clos_arrete")
}
sans414 <- function(p, chemin) { p[[chemin[-length(chemin)]]][[chemin[length(chemin)]]] <- NULL; p }
for (m in ns$METHODES_MAINTIEN_DECES) {
  verifier(paste0(m, " : plan admis sous les deux rattachements"),
           inherits(valider_plan(plan_min(m)), "plan_calcul") && inherits(valider_plan(psap414(m)), "plan_calcul"))
  exiges <- c("rattachement", "structure_familiale", "paiement_capital", "engagement_assures", "reprise_nouvel_organisme",
              if (m == "maintien_deces_decompose") c("date_passage_mois", "part_passage_terme"))
  verifier_egal(paste0(m, " : paramètres exigés, sans valeur par défaut (plan_incomplet)"),
                lapply(exiges, function(n) { r <- refus_de(valider_plan(sans414(plan_min(m), c(PM414, n)))); c(r$motif, r$attendu) }),
                lapply(exiges, function(n) c("plan_incomplet", paste0(CHEMIN_PM414, n))))
}
verifier("exigés à la lecture seulement : age_fin_arret (50 à 70), age_entree_d03a (16 à 70), entree_hors_domaine admis",
         inherits(valider_plan(avec(avec(avec(plan_min(), c(PM414, "age_fin_arret"), 50L), c(PM414, "age_entree_d03a"), 70L),
                                    c(PM414, "entree_hors_domaine"), "arret")), "plan_calcul"))
for (cas in list(list("rattachement", "psap_vie"), list("paiement_capital", "debut_pas"), list("engagement_assures", "prorata"),
                 list("reprise_nouvel_organisme", "declaree"), list("date_passage_mois", "mi_mois"), list("part_passage_terme", 1.1),
                 list("entree_hors_domaine", "survie_certaine"), list("age_fin_arret", 49L), list("age_fin_arret", 71L), list("age_fin_arret", 62.5),
                 list("age_entree_d03a", 15L))) {
  invalide(paste0(cas[[1L]], " = ", format(cas[[2L]]), " : hors du domaine"), avec(plan_min(), c(PM414, cas[[1L]]), cas[[2L]]),
           paste0(CHEMIN_PM414, cas[[1L]]))
}
for (cas in list(list("date_passage_mois", "milieu_mois"), list("part_passage_terme", 0.5), list("entree_hors_domaine", "arret"))) {
  invalide(paste0("temporaire_deces_arret : ", cas[[1L]], ", entrée inconnue"), avec(plan_min("temporaire_deces_arret"), c(PM414, cas[[1L]]), cas[[2L]]),
           paste0(CHEMIN_PM414, cas[[1L]]))
}
invalide("structure familiale différente de celle de P1 (règle Q9)", avec(plan_min(), c(PM414, "structure_familiale", "nombre_enfants"), 1),
         paste0(CHEMIN_PM414, "structure_familiale"))
# critère 3 : taux, chargement et fin de fenêtre selon le rattachement
verifier_egal("critère 3 : taux_tarif refusé sous psap_arret_travail (plan_invalide), le message nommant le rattachement, non la méthode, sous les deux méthodes",
              lapply(ns$METHODES_MAINTIEN_DECES, function(m) { r <- refus_de(valider_plan(avec(psap414(m), TAUX414, "taux_tarif"))); c(r$motif, conditionMessage(r)) }),
              rep(list(c("plan_invalide", paste0("plan : taux$deces$maintien_garantie_deces$comptes_sociaux : taux_tarif refusé pour le rattachement ",
                                                 "psap_arret_travail (l'art. 143-12 ne connaît pas de taux du tarif)"))), 2L))
invalide("critère 3 : taux_chargement_gestion sous psap_arret_travail",
         avec(psap414(), FRAIS414, list(taux_chargement_psap = 0.01, taux_chargement_gestion = 0)),
         "frais$deces$maintien_garantie_deces$comptes_sociaux$taux_chargement_gestion")
invalide("critère 3 : taux_chargement_psap sous provision_mathematique_vie", avec(plan_min(), FRAIS414, list(taux_chargement_psap = 0.01)),
         "frais$deces$maintien_garantie_deces$comptes_sociaux$taux_chargement_psap")
verifier_chemin("critère 3 : chargement de l'option absent", valider_plan(avec(psap414(), FRAIS414, stats::setNames(list(), character(0)))),
                "plan_incomplet", "frais$deces$maintien_garantie_deces$comptes_sociaux$taux_chargement_psap")
verifier_chemin("critère 3 : fin_fenetre_143_12 exigée sous psap_arret_travail (ADR 0007 : condition tirée d'une valeur)",
                valider_plan(sans414(psap414("temporaire_deces_arret"), FIN414)), "plan_incomplet", "tables$serie_tme$fin_fenetre_143_12")
verifier("critère 3 : fin_fenetre_143_12 non exigée sous provision_mathematique_vie",
         is.null(plan_min()$tables$serie_tme$fin_fenetre_143_12) && inherits(valider_plan(plan_min()), "plan_calcul"))
for (ch in list(TAUX414[1:3], FRAIS414[1:3], c("revalorisation", "maintien_garantie_deces"))) {
  verifier_chemin(paste0(ch[1L], " du poste exigé avec le poste"), valider_plan(sans414(plan_min(), ch)), "plan_incomplet", paste(ch, collapse = "$"))
}
verifier_egal("tables exigées par la méthode (§ 10.4) : les trois lois de l'arrêt et convention_cohorte pour la décomposée ; temporaire : non exigées",
              list(lapply(c("maintien_incapacite", "passage_invalidite", "maintien_invalidite"), function(u) {
                     refus_de(valider_plan(sans414(plan_min(), c("tables", u))))$attendu }),
                   refus_de(valider_plan(sans414(plan_min(), c("tables", "passage_invalidite", "convention_cohorte"))))$attendu,
                   names(canoniser_plan(plan_min("temporaire_deces_arret"))$tables)),
              list(list("tables$maintien_incapacite", "tables$passage_invalidite", "tables$maintien_invalidite"),
                   "tables$passage_invalidite$convention_cohorte", c("mortalite_arret_travail", "mortalite_tarif", "serie_tme")))
verifier("aller-retour lire_plan(ecrire_plan()) sous les deux rattachements",
         all(vapply(list(plan_min(), psap414(), psap414("temporaire_deces_arret")), function(p) identical(lire_plan(ecrire_plan(p)), canoniser_plan(p)), NA)))
# passage_pondere au même plan (§ 10.4) : date_passage_mois et part_passage_terme égaux ; validateur
# des égalités entre postes appelé sur les postes canoniques seuls
egaux414 <- function(date, part) {
  noeud <- function(d, p) list(methode = "x", parametres = list(date_passage_mois = d, part_passage_terme = p))
  res <- list(perimetre = list(garanties = c("deces", "incapacite")), donnees = list(),
              postes = list(deces = list(maintien_garantie_deces = noeud("milieu_mois", 0.5)),
                            incapacite = list(invalidite_en_attente = noeud(date, part))))
  r <- refus_de(ns$.v_loi_age_enfant_postes(res, k413))
  if (is.null(r)) "admis" else c(r$motif, r$attendu)
}
verifier_egal("passage_pondere au même plan : valeurs égales admises ; différentes : plan_invalide",
              list(egaux414("milieu_mois", 0.5), egaux414("fin_mois", 0.5), egaux414("milieu_mois", 0.7)),
              list("admis", c("plan_invalide", "postes$incapacite$invalidite_en_attente$parametres$date_passage_mois"),
                   c("plan_invalide", "postes$incapacite$invalidite_en_attente$parametres$part_passage_terme")))
# probabilite_reconnaissance_iad égale entre P1 et P2 (#434, M1419 ; spécification de B6r, § 3)
IAD434 <- function(poste) c(poste, "parametres", "probabilite_reconnaissance_iad")
iad434 <- function(p1, p2, p = plan_min()) avec(avec(p, IAD434(P1), p1), IAD434(P2), p2)
refus434 <- function(p) {
  r <- refus_de(valider_plan(p))
  if (is.null(r)) "valide" else c(r$motif, r$attendu, conditionMessage(r))
}
attendu434 <- c("plan_invalide", chemin_de(IAD434(P1)),
                paste0("plan : postes$deces$sinistres_declares_non_regles$parametres$probabilite_reconnaissance_iad : valeur différente de celle de ",
                       "postes$deces$capitaux_non_reclames$parametres$probabilite_reconnaissance_iad (Q-294)"))
verifier_egal("#434 probabilité de reconnaissance d'une IAD, P1 et P2 : (0,4 ; 0,9) et (0,9 ; 0,4) refusés, message complet ; (0,4 ; 0,4) valide",
              list(refus434(iad434(0.4, 0.9)), refus434(iad434(0.9, 0.4)), refus434(iad434(0.4, 0.4))),
              list(attendu434, attendu434, "valide"))
verifier_egal("#434 ordre des refus : un écart de loi_age_enfant passe avant ; restitution, liens et graine passent après",
              list(refus434(iad434(0.4, 0.9, loi3(loi3(plan_min(), ou = list(P1P)), list(age = 5L, probabilite = 1), list(P2P))))[1:2],
                   refus434(avec(iad434(0.4, 0.9), c("restitution", "echeanciers"), 1)), refus434(avec(iad434(0.4, 0.9), "liens", 1)),
                   refus434(avec(iad434(0.4, 0.9), "graine", "x"))),
              list(c("plan_invalide", chemin_de(c(P1P, "loi_age_enfant"))), attendu434, attendu434, attendu434))

section("plan : capital dû au second décès (#430 ; spécification de B6, § 6.2 et § 6.3 ; ADR 0007, point 1, annotation du 24 décembre 2026)")
source(file.path(racine, "tests", "b6_bases.R"))
p430 <- function(nom = "double_effet_construit") b6_plan_double_effet(nom, as.Date("2025-12-31"), b6_tables())
DE430 <- c("postes", "double_effet", "engagements_en_cours")
PAR430 <- "postes$double_effet$engagements_en_cours$parametres$"
CJ430 <- c("tables", "mortalite_conjoint_capital")
incomplet430 <- function(nom, p, chemin) verifier_chemin(nom, valider_plan(p), "plan_incomplet", chemin)
verifier_egal("états du nœud surmortalite, une liste par usage : ceux du conjoint survivant ; usages du catalogue",
              list(ns$.ETATS_SURMORTALITE$mortalite_conjoint_capital, setdiff(names(ns$.ETATS_SURMORTALITE), catalogue_garanties()$usages_tables$usage)),
              list("conjoint_survivant", character(0)))
verifier("plans de E1 et de E2 valides ; aller-retour lire_plan(ecrire_plan())",
         all(vapply(c("double_effet_construit", "double_effet_construit_alternative"), function(n) {
           identical(lire_plan(ecrire_plan(p430(n))), canoniser_plan(p430(n))) }, NA)))
sans430 <- function(p, chemin) { p[[chemin[-length(chemin)]]][[chemin[length(chemin)]]] <- NULL; p }
for (n in c("paiement_capital", "poursuite_etudes", "remariage", "revalorisation_contractuelle", "structure_familiale", "age_limite_enfant_majoration",
            "liens_conjoint_majoration", "ecart_age_conjoint", "loi_age_enfant")) {
  incomplet430(paste0("paramètre absent, D03a sous H : ", n), sans430(p430(), c(DE430, "parametres", n)), paste0(PAR430, n))
}
sans_d03a430 <- function(p) { p$donnees$hypotheses <- Filter(function(h) h$motif != "D03a", p$donnees$hypotheses); p }
for (n in c("ecart_age_conjoint", "loi_age_enfant")) {
  incomplet430(paste0("sans hypothèse D03a, exigé aussi (dossier supposé ouvert, #445) : ", n), sans_d03a430(sans430(p430(), c(DE430, "parametres", n))), paste0(PAR430, n))
}
d03a_poste430 <- function(poste) { p <- sans_d03a430(p430()); p$donnees$hypotheses <- c(p$donnees$hypotheses, list(list(motif = "D03a", referentiel = "comptes_sociaux", poste = poste, valeur = "regle"))); p }
incomplet430("D03a déclarée pour engagements_en_cours, sans loi_age_enfant", sans430(d03a_poste430("engagements_en_cours"), c(DE430, "parametres", "loi_age_enfant")),
             paste0(PAR430, "loi_age_enfant"))
invalide("hypothèse déclarée pour seconds_deces_non_connus, qui lit celles du poste des engagements en cours", d03a_poste430("seconds_deces_non_connus"),
         "donnees$hypotheses")
for (x in list(list("paiement_capital", "debut_pas"), list("poursuite_etudes", "ignoree"), list("remariage", "loi"), list("revalorisation_contractuelle", "simple"),
               list("ecart_age_conjoint", 31L), list("ecart_age_conjoint", -31L), list("age_limite_enfant_majoration", 31L),
               list("liens_conjoint_majoration", "enfant"))) {
  invalide(paste0("valeur hors du domaine : ", x[[1L]], " = ", x[[2L]]), avec(p430(), c(DE430, "parametres", x[[1L]]), x[[2L]]), paste0(PAR430, x[[1L]]))
}
invalide("clé inconnue du poste", avec(p430(), c(DE430, "parametres", "origine_survie"), "arrete"), paste0(PAR430, "origine_survie"))
invalide("paramètre déclaré au second poste", avec(p430(), c("postes", "double_effet", "seconds_deces_non_connus", "parametres"), list(paiement_capital = "fin_pas")),
         "postes$double_effet$seconds_deces_non_connus$parametres$paiement_capital")
incomplet430("poste absent", sans430(p430(), c("postes", "double_effet", "seconds_deces_non_connus")), "postes$double_effet$seconds_deces_non_connus")
incomplet430("table du conjoint absente", sans430(p430(), CJ430), "tables$mortalite_conjoint_capital")
incomplet430("série TME absente", sans430(p430(), c("tables", "serie_tme")), "tables$serie_tme")
incomplet430("coefficient absent", sans430(p430(), c(CJ430, "surmortalite")), "tables$mortalite_conjoint_capital$surmortalite")
incomplet430("coefficient de l'état absent", avec(p430(), c(CJ430, "surmortalite"), list()), "tables$mortalite_conjoint_capital$surmortalite$conjoint_survivant")
invalide("coefficient négatif", avec(p430(), c(CJ430, "surmortalite"), list(conjoint_survivant = -0.1)), "tables$mortalite_conjoint_capital$surmortalite$conjoint_survivant")
invalide("état d'un autre usage", avec(p430(), c(CJ430, "surmortalite"), list(conjoint_survivant = 1, invalidite = 1)), "tables$mortalite_conjoint_capital$surmortalite$invalidite")
invalide("absence déclarée non admise", avec(p430(), CJ430, "aucun"), "tables$mortalite_conjoint_capital")
sexe430 <- avec(p430(), CJ430, list(M = p430()$tables$mortalite_conjoint_capital, F = p430()$tables$mortalite_conjoint_capital))
verifier_egal("table par sexe admise et canonisée (F, M), un coefficient dans chaque entrée ; coefficient absent d'une entrée : plan_incomplet",
              { sans <- sexe430; sans$tables$mortalite_conjoint_capital$M$surmortalite <- NULL
                list(names(canoniser_plan(sexe430)$tables$mortalite_conjoint_capital), refus_de(valider_plan(sans))$attendu) },
              list(c("F", "M"), "tables$mortalite_conjoint_capital$M$surmortalite"))
incomplet430("taux des engagements en cours absent", avec(p430(), "taux", list()), "taux$double_effet")
invalide("taux déclaré pour le second poste", avec(p430(), c("taux", "double_effet", "seconds_deces_non_connus"), list(comptes_sociaux = 0)),
         "taux$double_effet$seconds_deces_non_connus")
F430 <- function(p, poste, x) avec(p, c("frais", "double_effet", poste, "comptes_sociaux"), x)
incomplet430("frais de gestion absents", F430(p430(), "engagements_en_cours", list()), "frais$double_effet$engagements_en_cours$comptes_sociaux$taux_chargement_gestion")
incomplet430("chargement PSAP absent", F430(p430(), "seconds_deces_non_connus", list()), "frais$double_effet$seconds_deces_non_connus$comptes_sociaux$taux_chargement_psap")
invalide("chargement de l'autre rattachement, engagements en cours", F430(p430(), "engagements_en_cours", list(taux_chargement_gestion = 0, taux_chargement_psap = 0)),
         "frais$double_effet$engagements_en_cours$comptes_sociaux$taux_chargement_psap")
invalide("chargement de l'autre rattachement, seconds décès non connus", F430(p430(), "seconds_deces_non_connus", list(taux_chargement_gestion = 0, taux_chargement_psap = 0)),
         "frais$double_effet$seconds_deces_non_connus$comptes_sociaux$taux_chargement_gestion")
# capitaux dus (#431) : méthodes du capital décès, délai et taux_futur sous « règlement »
CD431 <- c("postes", "double_effet", "capitaux_dus")
E2_431 <- p430("double_effet_construit_alternative")
incomplet430("poste capitaux_dus absent", sans430(p430(), CD431), "postes$double_effet$capitaux_dus")
invalide("capitaux dus : méthode d'un autre poste", avec(p430(), c(CD431, "methode"), "capital_revalorise"), "postes$double_effet$capitaux_dus$methode")
invalide("capitaux dus : paramètre du poste des engagements en cours", avec(p430(), c(CD431, "parametres"), list(taux_sans_suite = 0)),
         "postes$double_effet$capitaux_dus$parametres$taux_sans_suite")
incomplet430("capital_dossier_reglement sans délai", avec(E2_431, c(CD431, "parametres"), list()), "postes$double_effet$capitaux_dus$parametres$delai_reglement_jours")
incomplet430("capital_dossier_reglement sans taux_futur", sans430(E2_431, c("revalorisation", "capital_deces", "taux_futur")), "revalorisation$capital_deces$taux_futur")
verifier("capital_dossier : ni délai ni taux_futur exigés, admis s'ils sont déclarés (règle de P1)",
         inherits(valider_plan(avec(avec(p430(), c(CD431, "parametres"), list(delai_reglement_jours = 30L)), c("revalorisation", "capital_deces", "taux_futur"), 0.02)), "plan_calcul"))
incomplet430("chargement PSAP des capitaux dus absent", F430(p430(), "capitaux_dus", list()), "frais$double_effet$capitaux_dus$comptes_sociaux$taux_chargement_psap")
invalide("chargement de l'autre rattachement, capitaux dus", F430(p430(), "capitaux_dus", list(taux_chargement_gestion = 0, taux_chargement_psap = 0)),
         "frais$double_effet$capitaux_dus$comptes_sociaux$taux_chargement_gestion")
invalide("taux déclaré pour les capitaux dus", avec(p430(), c("taux", "double_effet", "capitaux_dus"), list(comptes_sociaux = 0)), "taux$double_effet$capitaux_dus")
invalide("hypothèse déclarée pour capitaux_dus, qui lit celles du poste des engagements en cours", d03a_poste430("capitaux_dus"), "donnees$hypotheses")
incomplet430("revalorisation légale absente", avec(p430(), "revalorisation", list()), "revalorisation$capital_deces")
incomplet430("conventions$limite_age absente", sans430(p430(), c("conventions", "limite_age")), "conventions$limite_age")
# avec deces : lien, paramètres de reconstitution de P1 ; avec les rentes : écart d'âge et loi de l'âge
deux430 <- local({
  p <- plan_min(); q <- p430()
  p$perimetre$garanties <- c("deces", "double_effet")
  p$tables$mortalite_conjoint_capital <- q$tables$mortalite_conjoint_capital
  for (x in c("taux", "frais", "postes")) p[[x]]$double_effet <- q[[x]]$double_effet
  p$conventions$limite_age <- q$conventions$limite_age
  for (n in ns$.PARAMETRES_RECONSTITUTION) p$postes$double_effet$engagements_en_cours$parametres[[n]] <- p$postes$deces$sinistres_declares_non_regles$parametres[[n]]
  p$liens$double_effet <- q$liens$double_effet
  p
})
verifier("deces et double_effet au périmètre, lien déclaré : admis", inherits(valider_plan(deux430), "plan_calcul"))
verifier_egal("lien absent : lien_non_declare, avec deces au périmètre ou sans (#445)",
              list(refus_de(valider_plan(avec(deux430, "liens", list())))$motif, refus_de(valider_plan(avec(p430(), "liens", list())))$motif), rep(list("lien_non_declare"), 2L))
# dossiers à ouvrir (#445 ; spécification de B6b, § 4.2 et § 8.4) : probabilité d'ouverture, famille d'un dossier supposé
# ouvert, frais, hypothèses
PI445 <- c("liens", "double_effet", "deces", "double_effet", "probabilite_ouverture")
OU445 <- c("postes", "double_effet", "dossiers_a_ouvrir")
chemin445 <- function(...) paste(c(...), collapse = "$")
incomplet430("probabilité d'ouverture absente", sans430(p430(), PI445), chemin445(PI445))
incomplet430("probabilité d'ouverture sans les hommes", sans430(p430(), c(PI445, "comptes_sociaux", "M")), chemin445(PI445, "comptes_sociaux", "M"))
for (x in list(list("premier âge non nul", "age_min", c(1L, 40L, 50L, 60L)), list("âges non croissants", "age_min", c(0L, 40L, 40L, 60L)),
               list("âge non entier", "age_min", c(0, 40.5, 50, 60)), list("probabilité supérieure à 1", "F", c(0.3, 1.1, 0.3, 0.1)),
               list("probabilité négative", "M", c(-0.1, 0.1, 0.3, 0.1)), list("probabilité entière", "F", 1L), list("probabilité inconnue", "M", c(0.3, NA, 0.3, 0.1)),
               list("longueur différente de celle des âges", "M", c(0.3, 0.3)))) {
  invalide(paste0("probabilité d'ouverture : ", x[[1L]]), avec(p430(), c(PI445, "comptes_sociaux", x[[2L]]), x[[3L]]), chemin445(PI445, "comptes_sociaux", x[[2L]]))
}
verifier_egal("probabilité d'ouverture canonisée : âges entiers, une valeur par tranche ; aller-retour lire_plan(ecrire_plan())",
              { p <- avec(p430(), c(PI445, "comptes_sociaux", "age_min"), c(0, 40, 50, 60)); q <- canoniser_plan(p)
                list(q$liens$double_effet$deces$double_effet$probabilite_ouverture$comptes_sociaux, identical(lire_plan(ecrire_plan(p)), q)) },
              list(list(age_min = c(0L, 40L, 50L, 60L), F = c(0.30, 0.55, 0.35, 0.05), M = c(0.30, 0.60, 0.45, 0.10)), TRUE))
for (n in c("dossiers_a_ouvrir", "dossiers_a_ouvrir_seconds_deces")) incomplet430(paste0("poste absent : ", n), sans430(p430(), c("postes", "double_effet", n)), chemin445("postes", "double_effet", n))
for (n in c("famille_connue", "famille_inconnue")) incomplet430(paste0("champ absent : ", n), sans430(p430(), c(OU445, n)), chemin445(OU445, n))
FO445 <- c(OU445, "famille_inconnue", "parametres", "famille_ouverture")
for (n in c("nombre_enfants", "situation_enfant", "sexe_conjoint")) incomplet430(paste0("famille d'ouverture : ", n), sans430(p430(), c(FO445, n)), chemin445(FO445, n))
for (x in list(list("nombre_enfants", 0.9), list("situation_enfant", "handicape"), list("sexe_conjoint", "autre"))) {
  invalide(paste0("famille d'ouverture : ", x[[1L]], " = ", x[[2L]]), avec(p430(), c(FO445, x[[1L]]), x[[2L]]), chemin445(FO445, x[[1L]]))
}
invalide("méthode d'un autre champ", avec(p430(), c(OU445, "famille_connue", "methode"), "ouverture_ponderee_conjoint"), chemin445(OU445, "famille_connue", "methode"))
for (n in c("famille_connue", "seconds")) {
  k445 <- if (n == "seconds") c("postes", "double_effet", "dossiers_a_ouvrir_seconds_deces", "parametres") else c(OU445, n, "parametres")
  invalide(paste0("aucun paramètre : ", n), avec(p430(), k445, list(paiement_capital = "fin_pas")), chemin445(k445, "paiement_capital"))
}
incomplet430("frais de gestion des dossiers à ouvrir absents", F430(p430(), "dossiers_a_ouvrir", list()), "frais$double_effet$dossiers_a_ouvrir$comptes_sociaux$taux_chargement_gestion")
incomplet430("chargement PSAP de leurs seconds décès absent", F430(p430(), "dossiers_a_ouvrir_seconds_deces", list()),
             "frais$double_effet$dossiers_a_ouvrir_seconds_deces$comptes_sociaux$taux_chargement_psap")
invalide("chargement PSAP déclaré au premier poste", F430(p430(), "dossiers_a_ouvrir", list(taux_chargement_gestion = 0, taux_chargement_psap = 0)),
         "frais$double_effet$dossiers_a_ouvrir$comptes_sociaux$taux_chargement_psap")
invalide("taux déclaré pour les dossiers à ouvrir, qui prennent celui des engagements en cours", avec(p430(), c("taux", "double_effet", "dossiers_a_ouvrir"), list(comptes_sociaux = 0)),
         "taux$double_effet$dossiers_a_ouvrir")
hyp445 <- function(motif, poste, valeur) { p <- p430(); p$donnees$hypotheses <- c(p$donnees$hypotheses, list(list(motif = motif, referentiel = "comptes_sociaux", poste = poste, valeur = valeur))); p }
verifier("D13 et D14 déclarés pour dossiers_a_ouvrir : admis",
         all(vapply(list(hyp445("D13", "dossiers_a_ouvrir", "0.5"), hyp445("D14", "dossiers_a_ouvrir", "regle")), function(p) inherits(valider_plan(p), "plan_calcul"), NA)))
invalide("D14 déclaré pour dossiers_a_ouvrir_seconds_deces", hyp445("D14", "dossiers_a_ouvrir_seconds_deces", "regle"), "donnees$hypotheses")
invalide("autre motif que D13 et D14 déclaré pour dossiers_a_ouvrir", d03a_poste430("dossiers_a_ouvrir"), "donnees$hypotheses")
# entrée `iad` du lien double_effet (#443 ; spécification de B6b, § 5.2)
IAD443 <- "liens$double_effet$deces$double_effet$iad"
iad443 <- function(x, p = deux430) { p$liens$double_effet$deces$double_effet$iad <- x; p }
p1_443 <- deux430$postes$deces$sinistres_declares_non_regles$parametres$probabilite_reconnaissance_iad
ouvre443 <- function(p) list(effet = "ouvre", probabilite_reconnaissance = list(comptes_sociaux = p))
verifier("entrée iad : ouvre, probabilité de P1 ; n_ouvre_pas, sans probabilité ou d'une autre valeur que P1 (sans effet) ; sans deces au périmètre, toute probabilité ; aller-retour lire_plan(ecrire_plan())",
         all(vapply(list(iad443(ouvre443(p1_443)), iad443(list(effet = "n_ouvre_pas")), iad443(list(effet = "n_ouvre_pas", probabilite_reconnaissance = list(comptes_sociaux = abs(p1_443 - 0.5)))),
                         iad443(ouvre443(0.123), p430())), function(p) identical(lire_plan(ecrire_plan(p)), canoniser_plan(p)), NA)))
incomplet430("entrée iad sans effet", iad443(list(probabilite_reconnaissance = list(comptes_sociaux = 1))), paste0(IAD443, "$effet"))
incomplet430("ouvre sans probabilité", iad443(list(effet = "ouvre")), paste0(IAD443, "$probabilite_reconnaissance"))
invalide("effet hors de la liste", iad443(list(effet = "eteint")), paste0(IAD443, "$effet"))
invalide("probabilité hors de [0 ; 1], sous n_ouvre_pas aussi", iad443(list(effet = "n_ouvre_pas", probabilite_reconnaissance = list(comptes_sociaux = 1.2))), paste0(IAD443, "$probabilite_reconnaissance$comptes_sociaux"))
invalide("probabilité différente de celle de P1, deces au périmètre", iad443(ouvre443(abs(p1_443 - 0.5))), paste0(IAD443, "$probabilite_reconnaissance$comptes_sociaux"))
verifier_egal("#434 double effet au périmètre, P1 et P2 à (0,4 ; 0,9) : refus sur les postes, sous n_ouvre_pas comme sous ouvre à 0,4 ; (0,4 ; 0,4) sous ouvre à 0,4 valide",
              list(refus434(iad443(list(effet = "n_ouvre_pas"), iad434(0.4, 0.9, deux430))), refus434(iad443(ouvre443(0.4), iad434(0.4, 0.9, deux430))),
                   refus434(iad443(ouvre443(0.4), iad434(0.4, 0.4, deux430)))),
              list(attendu434, attendu434, "valide"))
invalide("autre entrée du lien : inconnue", avec(deux430, c("liens", "double_effet", "deces", "double_effet", "autre"), list()), "liens$double_effet$deces$double_effet$autre")
for (x in list(list("structure_familiale", list(taux_conjoint = 0.1, nombre_enfants = 0.1)), list("age_limite_enfant_majoration", 3L), list("liens_conjoint_majoration", "conjoint"))) {
  invalide(paste0("paramètre de reconstitution différent de celui de P1 (Q9) : ", x[[1L]]), avec(deux430, c(DE430, "parametres", x[[1L]]), x[[2L]]), paste0(PAR430, x[[1L]]))
}
# contrôle croisé par appel direct : noeuds canoniques
croise430 <- function(ecart_de, ecart_r, ecart_t = ecart_r, loi_r = loi) {
  loi <- list(age = 3L, probabilite = 1)
  res <- list(perimetre = list(garanties = c("double_effet", "rente_conjoint", "rente_education")), donnees = list(hypotheses = list()),
              postes = list(double_effet = list(engagements_en_cours = list(methode = "temporaire_deces_conjoint", parametres = list(ecart_age_conjoint = ecart_de, loi_age_enfant = loi))),
                            rente_conjoint = list(rentes_en_service = list(methode = "vap_rente", parametres = list(ecart_age_conjoint = ecart_r, loi_age_enfant = loi_r))),
                            rente_education = list(rentes_en_service = list(methode = "vap_rente", parametres = list(ecart_age_conjoint = ecart_t)))))
  r <- refus_de(ns$.v_loi_age_enfant_postes(res, catalogue_garanties()))
  if (is.null(r)) "admis" else c(r$motif, r$attendu)
}
verifier_egal("écart d'âge du double effet différent de celui des rentes : admis (M1413) ; deux rentes différentes : refusé ; loi_age_enfant différente : refusée",
              list(croise430(-4L, -2L), croise430(-4L, -2L, -3L), croise430(-4L, -4L, loi_r = list(age = 4L, probabilite = 1))),
              list("admis", c("plan_invalide", "postes$rente_education$rentes_en_service$parametres$ecart_age_conjoint"),
                   c("plan_invalide", "postes$rente_conjoint$rentes_en_service$parametres$loi_age_enfant")))
