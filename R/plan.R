# Module `plan` (ADR 0007 ; ADR 0010, points 1, 6, 10, 13, 17 et 18 ; spécification de B2,
# docs/specifications/b2-capital-deces-v1.md, § 2) : validation du plan de calcul sans
# valeur par défaut, canonisation, sérialisation du plan et de la fiche de calcul en texte
# aplati (outils::ecrire_liste()), construction de la fiche et contrôles d'entrée du rejeu.
# Appelle `garanties` (catalogue, listes METHODES_ANC_143_12, FAMILLES_ANC_143_12, METHODES_PART,
# METHODES_MAINTIEN_DECES et METHODES_DECES_CONJOINT),
# `donnees` (sous-schéma `donnees` du plan, listes fermées des référentiels et des conventions de limite d'âge),
# `tables` (listes fermées des statuts de table, du comportement hors des axes et de la fin
# de la fenêtre d'ANC, art. 143-12 (éléments du calcul, 2.)), `dictionnaire` et `outils`
# (graphe du point 1). Ne parle pas (point 12), hors des méthodes
# print.* et format.*. Code ASCII hors commentaires (M112).
# Convention de ce fichier : une fonction dont le nom commence par un point est un
# auxiliaire du module ; la concordance documentation <-> code ne recense que les autres.
#
# Un seul schéma sert à la validation et à la canonisation : chaque élément du schéma est
# un validateur function(x, chemin) qui refuse (plan_incomplet, plan_invalide) ou rend la
# valeur canonique. Règle d'exigence (spécification de B2, § 2.3) : une entrée est exigée si
# un lecteur du périmètre la lit ; exigée et absente : plan_incomplet, le message nomme le
# chemin ; présente et mal formée, ou inconnue du schéma : plan_invalide ; connue du schéma
# mais non lue par le périmètre : admise et canonisée.

# --- Constantes ------------------------------------------------------------------

VERSION_PLAN <- 1L
# Sections du plan, dans l'ordre canonique (ADR 0010, point 17).
SECTIONS_PLAN <- c("version_plan", "arrete", "perimetre", "tables", "taux", "frais", "revalorisation",
                   "conventions", "postes", "donnees", "restitution", "liens", "graine")
# Listes fermées du plan de B2 (spécification de B2, § 2.2 à § 2.7) ; celles des entrées de
# `tables` (STATUTS_TABLE, HORS_AXES) sont tenues par le module `tables`, qui les lit aussi.
# Les règles de segmentation (REGLES_SEGMENTATION) et celles qui portent l'entrée
# `segment_non_determine` (LECTURES_SEGMENTATION) sont tenues par `donnees`, qui calcule la clé
# de segment de chacune (spécification de B2, § 2.2, erratum v1.0.26, #89).
INSTANTS_DATE <- "fin_journee"
REPARTITIONS_ANNEE <- c("uniforme", "force_constante")
FRACTIONNEMENTS <- "echeances_exactes"
DECOMPTES_JOURS <- c("exact_exact", "exact_365")
PRORATAS_REVALORISATION <- c("simple", "compose")
# Champs de la fiche de calcul (ADR 0007, point 3 ; ADR 0010, point 6) et data.frame de ses
# paramètres retenus (ADR 0010, point 10), dans cet ordre.
CHAMPS_FICHE <- c("plan", "parametres_retenus", "empreintes", "versions", "plateforme", "graine")
PARAMETRES_RETENUS <- c("postes", "tables", "hypotheses_defaut", "exclusions", "plafonds",
                        "colonnes_ecrasees", "tables_absentes")
# Colonnes fixées des paramètres retenus `postes` (ADR 0010, point 10) et `tables`
# (spécification de B2, § 3.4) ; celles des cinq autres sont fixées en (4).
COLONNES_POSTES_RETENUS <- c("garantie", "referentiel", "poste", "famille", "methode", "statut_methode",
                             "parametres", "usages_tables")
COLONNES_TABLES_RETENUES <- c("usage", "garantie", "identifiant", "statut", "format_natif", "provenance",
                              "conversion", "empreinte")
# Générateur pseudo-aléatoire fixé par outils::avec_graine() (ADR 0010, point 21), consigné
# dans la fiche ; RNGkind() ne s'appelle pas hors d'`outils` (contrôle de frontière) : la
# concordance avec avec_graine() est vérifiée par le test du module.
.GENERATEUR_GRAINE <- c("Mersenne-Twister", "Inversion", "Rejection")
# Bornes du domaine des taux (taux technique retenu, revalorisation) ; valeur réservée du
# taux technique : taux du tarif de chaque contrat (spécification de B2, § 2.2).
.BORNES_TAUX <- c(-0.05, 0.20)
.TAUX_TARIF <- "taux_tarif"
# Garanties dont la présence au périmètre en comptes sociaux exige tables$serie_tme
# (indicateurs R132_3_1 et A132_1, M124, M128 ; spécification de B2, § 2.3) ; s'y ajoute toute
# garantie dont un poste déclare la méthode vap_rente (indicateurs A132_1 des rentes en service ;
# spécification de B4, § B.2, exigence tirée de la méthode, sans nom de garantie : ADR 0014,
# point 28).
.GARANTIES_SERIE_TME <- "deces"
# Méthodes des postes de rente (ADR 0014, points 22 et 28 ; spécification de B4, § B.2) et
# valeurs des listes fermées de leurs paramètres et de la revalorisation des rentes en B4 ; valeur
# de l'absence déclarée d'une loi (ADR 0014, point 14 ; M1021).
.METHODE_RENTE <- "vap_rente"
.METHODE_ECHUS <- "termes_echus_non_payes"
# Méthodes du poste des rentes à constituer (spécification de B4b, § 4.1 et § 4.3 ; ADR 0014,
# point 31) : champ famille_connue (rente reconstituée) et champ famille_inconnue (ouverture
# pondérée) ; début du service (liste fermée en B4b ; entree_etat, date d'entrée dans l'état payeur
# rendue par l'automate, ajoutée par la spécification de B5f, § 4.6 et § 4.13, QB5f-3 (a) : valeur
# nommée par l'individu de l'état payeur, beneficiaire ou assure, seule admise pour lui,
# .v_debut_service()) ; sexe du conjoint fictif et situation de l'enfant fictif de la structure
# familiale par défaut (Q-190 (a), QB4b-8 (a)).
.METHODE_RECONSTITUEE <- "vap_rente_reconstituee"
.METHODE_PONDEREE <- "ouverture_ponderee"
.DEBUTS_SERVICE <- c(beneficiaire = "mois_suivant_survenance", assure = "entree_etat")
.SEXES_CONJOINT_FICTIF <- c("oppose_assure", "identique_assure", "F", "M")
.SITUATIONS_ENFANT_FICTIF <- c("autre", "scolarise")
.ORIGINES_SURVIE <- "arrete"
.RENTES_SUSPENDUES <- "reprise_certaine"
# Méthode du poste des indemnités journalières en cours (spécification de B5, § 5.6 ; #345),
# adaptateur du noyau vap_rente(), et listes fermées de ses paramètres, tous exigés, sans valeur
# par défaut : origine de la durée maximale, jours par an de la reconstitution S2 (QB5-2 (a)),
# service suspendu, ancienneté après une rechute (QB5-12 (a)), franchise discontinue ; origine de
# survie : .ORIGINES_SURVIE. Exigences de taux, de frais, de revalorisation et de tables tirées de
# la méthode, sans nom de garantie (ADR 0014, point 28).
.METHODE_IJ <- "vap_indemnites_journalieres"
.ORIGINES_DUREE_MAX <- c("survenance", "fin_franchise")
.JOURS_PAR_AN_IJ <- c(360L, 365L)
.SERVICES_SUSPENDUS <- "reprise_certaine"
.ANCIENNETES_RECHUTE <- "survenance_origine"
.FRANCHISES_DISCONTINUES <- "comme_continue"
# Méthode du poste de la provision d'invalidité en attente (spécification de B5e, § 5.2 et § 5.12 ;
# QB5e-4 (a), M1294 ; #391), adaptateur du noyau vap_rente(), et listes fermées de ses paramètres :
# date de passage dans le mois (QB5e-7 (a), M1295), traitement d'une rente fictive d'entrée hors du
# domaine de la loi de la garantie liée (QB5e-6 (b), M1296, portée M1299) ; tolérance de la somme
# des parts de repartition_categories (QB5e-8 (a), M1295) ; colonne du dictionnaire qui porte les
# catégories (parametres.categorie_invalidite : modalités lues dans le dictionnaire). Exigences de
# taux, de frais, de revalorisation et de tables tirées de la méthode et du lien `passage` du
# catalogue, sans nom de garantie (ADR 0014, point 28 ; spécification de B5e, § 5.10).
.METHODE_PASSAGE <- "passage_pondere"
.DATES_PASSAGE_MOIS <- c("debut_mois", "milieu_mois", "fin_mois")
.ENTREES_HORS_DOMAINE <- c("arret", "survie_certaine")
.TOLERANCE_REPARTITION <- 1e-12
.COLONNE_CATEGORIES <- c(table = "parametres", colonne = "categorie_invalidite")
# Domaine de l'âge déclaré à l'entrée dans l'état d'un assuré sans date de naissance sous D03a
# `regle` (paramètre age_entree_d03a d'un poste ; spécification de B5b, § 3.1, QB5b-6 (a) ; #356) :
# entier de 16 à 70, sans valeur par défaut.
.AGES_ENTREE_D03A <- c(16L, 70L)
# Poursuite d'études (spécification de B4, § B.2) : `certaine` seule en B4 (`loi` en B7), exigée
# pour tout poste vap_rente d'une garantie dont le flux rente_periodique lit le paramètre
# PARAMETRE_ETUDES de `donnees` (flux.csv ; exigence tirée du catalogue, sans nom de garantie).
.POURSUITES_ETUDES <- "certaine"
# Loi de l'âge d'un enfant sans date de naissance sous D03a `regle` (#100 ; spécification de B4b,
# § 2.1, QB4b-4 (a), QB4b-5 (a)) : âges entiers distincts dans [.AGES_LOI_ENFANT[1] ;
# .AGES_LOI_ENFANT[2]], probabilités de somme 1 à .TOLERANCE_LOI_ENFANT près. Un poste vap_rente
# lit l'âge d'un enfant si sa garantie a plusieurs bénéficiaires (garantie_plusieurs_beneficiaires()
# de `garanties`, fin de charge, flux.csv).
.AGES_LOI_ENFANT <- c(0L, 30L)
# .TOLERANCE_LOI_ENFANT au plus égale à .TOLERANCE_VARIANCE_RENTE (R/engagement.R, #332) : la variance
# relative d'une loi admise à 1 ± .TOLERANCE_LOI_ENFANT près y est mise à 0 (invariant testé).
.TOLERANCE_LOI_ENFANT <- 1e-12
.REGLES_REVALORISATION_RENTES <- "palier_1er_janvier"
.ABSENCE_LOI <- "aucun"
# Convention du lien des cohortes d'un usage de part (entrée tables$<usage de part>$convention_cohorte ;
# spécification de B5e, § 4.5 ; QB5e-3 (a), M1293 ; ADR 0014, point 19, annotation du 10 décembre
# 2026) : liste fermée, une valeur en v1 (le flux de passage est rapporté à la cohorte originelle de
# la loi de maintien de la transition qui le porte), sans valeur par défaut, exigée avec la table de
# l'usage de part.
.CONVENTIONS_COHORTE <- "cohorte_originelle_maintien"
# États dont le plan déclare le coefficient de surmortalité, par usage qui porte le nœud surmortalite
# (seule liste ; ordre canonique) : mortalite_arret_travail, états d'arrêt (spécification de B5c, § 10.2 ;
# QB5c-6 (a), M1384 ; ADR 0014, point 19, annotation du 22 décembre 2026 : chaque état n'a qu'une loi non
# décomposée, l'état la désigne, concordance avec le catalogue testée) ; mortalite_conjoint_capital,
# conjoint survivant (spécification de B6, § 5.5 ; ADR 0007, point 1, annotation du 24 décembre 2026 ; #430).
.ETATS_SURMORTALITE <- list(mortalite_arret_travail = c("incapacite", "invalidite"), mortalite_conjoint_capital = "conjoint_survivant")
# Poste du maintien de la garantie décès (méthodes de METHODES_MAINTIEN_DECES de `garanties` ;
# spécification de B5c, § 7.1, § 7.3 et § 10.4 ; M1381, M1385 ; #414) : listes fermées de ses
# paramètres, sans valeur par défaut ; engagement_assures et reprise_nouvel_organisme à une seule
# valeur en v1 (hypothèses rendues visibles dans la fiche) ; rattachement : RATTACHEMENTS_MAINTIEN de
# `garanties` ; date_passage_mois : .DATES_PASSAGE_MOIS ; age_entree_d03a : .AGES_ENTREE_D03A ;
# domaine d'age_fin_arret (terme d'un arrêt assuré ailleurs).
.PAIEMENTS_CAPITAL <- c("fin_pas", "milieu_pas")
.ENGAGEMENTS_ASSURES <- "nul"
.REPRISES_NOUVEL_ORGANISME <- "aucune"
.ENTREES_HORS_DOMAINE_MAINTIEN <- c("arret", "mortalite_seule")
.AGES_FIN_ARRET <- c(50L, 70L)
# Poste des engagements en cours du capital dû au second décès (premier de METHODES_DECES_CONJOINT de
# `garanties` ; spécification de B6, § 6.2 ; #430) : entrées à valeur unique, qui rendent l'hypothèse
# visible dans la fiche ; paiement_capital : .PAIEMENTS_CAPITAL ; poursuite_etudes : .POURSUITES_ETUDES.
.REMARIAGES_CONJOINT <- "ignore"
.REVALORISATIONS_CONTRACTUELLES <- "palier_1er_janvier"
.METHODES_PROSPECTIVES <- c("prospective_prime_pure", "prospective_prime_declaree")
.METHODES_REGLEMENT <- c("capital_dossier_reglement", "capital_revalorise_reglement", "cout_moyen_capital_reglement")
# Méthode du capital d'un dossier qui désigne le poste des capitaux dus au second décès d'une garantie
# (.postes_capital_conjoint() ; spécification de B6, § 6.1 ; #431).
.METHODE_CAPITAL <- "capital_dossier"
# Paramètres de la composante nombre du poste des tardifs (spécification de B3b, § D.3) : périodes
# civiles et traitement des survenances de tête sans unité (listes fermées de `triangle`, que
# `plan` ne peut pas lire, graphe de l'ADR 0010, point 1 : égalité gardée par
# tests/unitaires/plan.R) ; règle exclue de la maille (M889) ; date de décès conventionnelle de
# la composante cout_moyen (§ C.2, liste fermée en B3b).
.PERIODES_TRIANGLE_PLAN <- c("an", "trimestre", "mois")
.TETES_SANS_UNITE_PLAN <- c("retirer", "arreter")
.REGLE_ANNEE_SURVENANCE <- "annee_survenance"
.DATES_DECES_COUT_MOYEN <- "milieu_periode"
# Méthodes de la composante nombre d'un poste des tardifs (même schéma de paramètres, spécification
# de B3b, § D.3, et de B4c, § 3.3) et méthode de la composante cout_moyen du poste des tardifs des
# rentes (spécification de B4c, § 4.5 et § 5.2 ; #328) et du capital dû au second décès (spécification de
# B6b, § 8.4 ; #446) : schémas tirés de la méthode, sans nom de
# garantie (ADR 0014, point 28).
.METHODES_NOMBRE_TARDIFS <- c("chain_ladder_nombres", "deces_tardifs_taux_ouverture")
.METHODE_TARDIFS_OUVERTURE <- "vap_moyenne_ouverture"
# Paramètres de reconstitution du capital de la composante cout_moyen, égaux à ceux de P1 (§ C.2,
# Q9 (a)).
.PARAMETRES_RECONSTITUTION <- c("structure_familiale", "age_limite_enfant_majoration", "liens_conjoint_majoration")
# Description de `sigma` de la queue (#253, point 1 ; spécification de B3b, § D.3, Q23), reprise
# par le message de refus.
.DESCRIPTION_SIGMA_QUEUE <- paste0(
  "sigma : \u03c3_ult, param\u00e8tre de processus de la queue au sens de Var(C_ult | C_{n-1}) = \u03c3\u00b2_ult \u00b7 ",
  "C_{n-1} (Mack 1999, p. 364) ; \u03c3\u00b2_ult a la dimension d'un nombre de dossiers compt\u00e9s, comme les \u03c3\u00b2_d ; ",
  "ce n'est pas l'\u00e9cart-type d'estimation du facteur (ecart_type_estimation, s_ult, sans dimension)")
.CRITERES_NON_RECLAMES <- c("beneficiaire_non_identifie", "sans_evenement")

# --- Refus ---------------------------------------------------------------------------

.refus_incomplet <- function(chemin) {
  refuser(paste0("plan : entr\u00e9e exig\u00e9e absente : ", chemin, " (aucune valeur par d\u00e9faut)"),
          "plan_incomplet", module = "plan", attendu = chemin)
}

.refus_invalide <- function(chemin, raison) {
  refuser(paste0("plan : ", chemin, " : ", raison), "plan_invalide", module = "plan", attendu = chemin)
}

.sous_chemin <- function(chemin, nom) paste0(chemin, "$", nom)

# --- Validateurs (feuilles) ------------------------------------------------------------

# Valeur atomique sans attribut, de longueur 1 et renseignée.
.scalaire <- function(x) is.atomic(x) && is.null(attributes(x)) && length(x) == 1L && !is.na(x)

.v_chaine <- function(liste = NULL, raison = NULL) {
  function(x, chemin) {
    if (!(is.character(x) && .scalaire(x) && nzchar(x))) .refus_invalide(chemin, "cha\u00eene unique renseign\u00e9e attendue")
    if (!is.null(liste) && !(x %in% liste)) {
      .refus_invalide(chemin, if (!is.null(raison)) raison else
        paste0("valeur \u00ab ", x, " \u00bb hors de la liste ferm\u00e9e (", paste(liste, collapse = ", "), ")"))
    }
    x
  }
}

# Entier : un integer, ou un double entier (canonisé en integer) ; toute autre conversion
# est refusée.
.v_entier <- function(min = -.Machine$integer.max, max = .Machine$integer.max) {
  function(x, chemin) {
    if (!((is.integer(x) || is.double(x)) && .scalaire(x) && is.finite(x) && x == trunc(x) &&
          abs(x) <= .Machine$integer.max)) {
      .refus_invalide(chemin, "entier unique renseign\u00e9 attendu")
    }
    if (x < min || x > max) .refus_invalide(chemin, paste0("entier hors du domaine [", min, " ; ", max, "]"))
    as.integer(x)
  }
}

# Réel : un double fini (un integer n'est pas converti : refus).
.v_reel <- function(min = -Inf, max = Inf, max_exclu = FALSE) {
  function(x, chemin) {
    if (!(is.double(x) && .scalaire(x) && is.finite(x))) .refus_invalide(chemin, "r\u00e9el (double) unique et fini attendu")
    if (x < min || x > max || (max_exclu && x >= max)) {
      .refus_invalide(chemin, paste0("r\u00e9el hors du domaine [", min, " ; ", max, if (max_exclu) "[" else "]"))
    }
    x
  }
}

# Vecteur-ensemble : sous-ensemble non vide de `liste`, sans doublon (un doublon est
# refusé, jamais retiré) ; canonisé trié (sort radix).
.v_ensemble <- function(liste) {
  function(x, chemin) {
    if (!(is.character(x) && is.null(attributes(x)) && length(x) >= 1L && !anyNA(x))) {
      .refus_invalide(chemin, "vecteur de cha\u00eenes non vide attendu")
    }
    if (anyDuplicated(x)) .refus_invalide(chemin, paste0("doublon (", x[duplicated(x)][1L], ")"))
    if (!all(x %in% liste)) {
      .refus_invalide(chemin, paste0("valeur(s) hors de la liste ferm\u00e9e (", paste(liste, collapse = ", "), ") : ",
                                     paste(setdiff(x, liste), collapse = ", ")))
    }
    sort(x, method = "radix")
  }
}

# Loi de l'âge d'un enfant (#100 ; spécification de B4b, § 2.1) : list(age, probabilite) ; `age`
# entiers (integer, ou double entier) distincts dans .AGES_LOI_ENFANT, `probabilite` doubles finis
# >= 0, de même longueur, de somme 1 à .TOLERANCE_LOI_ENFANT près ; loi dégénérée admise.
# Canonisée triée par âge (sort radix), âges en integer.
.v_loi_age_enfant <- function() {
  vecteur <- function(x) is.atomic(x) && is.null(attributes(x)) && length(x) >= 1L && !anyNA(x)
  function(x, chemin) {
    x <- .v_noeud(list(age = function(v, ch) {
      if (!(vecteur(v) && (is.integer(v) || is.double(v)) && all(is.finite(v)) && all(v == trunc(v)))) {
        .refus_invalide(ch, "vecteur d'entiers renseign\u00e9s non vide attendu")
      }
      if (any(v < .AGES_LOI_ENFANT[1L] | v > .AGES_LOI_ENFANT[2L])) {
        .refus_invalide(ch, paste0("\u00e2ge hors du domaine [", .AGES_LOI_ENFANT[1L], " ; ", .AGES_LOI_ENFANT[2L], "]"))
      }
      if (anyDuplicated(v)) .refus_invalide(ch, paste0("doublon (", v[duplicated(v)][1L], ")"))
      as.integer(v)
    }, probabilite = function(v, ch) {
      if (!(vecteur(v) && is.double(v) && all(is.finite(v)) && all(v >= 0))) {
        .refus_invalide(ch, "vecteur de r\u00e9els (double) finis et >= 0 non vide attendu")
      }
      v
    }))(x, chemin)
    if (length(x$age) != length(x$probabilite)) {
      .refus_invalide(.sous_chemin(chemin, "probabilite"), "longueur diff\u00e9rente de celle de age")
    }
    if (abs(sum(x$probabilite) - 1) > .TOLERANCE_LOI_ENFANT) {
      .refus_invalide(.sous_chemin(chemin, "probabilite"), paste0("somme diff\u00e9rente de 1 (", format(sum(x$probabilite), digits = 17),
                                                               ", tol\u00e9rance ", .TOLERANCE_LOI_ENFANT, ")"))
    }
    o <- order(x$age, method = "radix")
    list(age = x$age[o], probabilite = x$probabilite[o])
  }
}

.v_date <- function() {
  function(x, chemin) {
    if (!(identical(class(x), "Date") && identical(names(attributes(x)), "class") && is.double(x) &&
          length(x) == 1L && is.finite(unclass(x)) && unclass(x) == trunc(unclass(x)))) {
      .refus_invalide(chemin, "Date unique, finie, stock\u00e9e en double, attendue")
    }
    x
  }
}

.v_empreinte <- function() {
  function(x, chemin) {
    if (!(is.character(x) && .scalaire(x) && grepl("^[0-9a-f]{32}$", x))) {
      .refus_invalide(chemin, "empreinte MD5 attendue (32 caract\u00e8res hexad\u00e9cimaux minuscules)")
    }
    x
  }
}

# Taux technique retenu : double dans les bornes, ou la chaîne `taux_tarif`.
.v_taux_technique <- function() {
  reel <- .v_reel(.BORNES_TAUX[1L], .BORNES_TAUX[2L])
  function(x, chemin) {
    if (is.character(x) && .scalaire(x) && identical(x, .TAUX_TARIF)) return(x)
    if (is.character(x)) .refus_invalide(chemin, paste0("seule cha\u00eene admise : ", .TAUX_TARIF))
    reel(x, chemin)
  }
}

# Taux de revalorisation par année civile : double nommé (noms : années sur quatre
# chiffres) ou liste nommée de doubles ; canonisé en liste nommée triée par année
# (ecrire_liste() n'écrit pas un vecteur portant des noms).
.v_taux_par_annee <- function() {
  reel <- .v_reel(.BORNES_TAUX[1L], .BORNES_TAUX[2L])
  function(x, chemin) {
    if (is.double(x) && identical(names(attributes(x)), "names")) {
      x <- as.list(x)
    } else if (!(is.list(x) && !is.data.frame(x) && identical(names(attributes(x)), "names"))) {
      .refus_invalide(chemin, "double nomm\u00e9 (ou liste nomm\u00e9e de doubles), noms = ann\u00e9es civiles, attendu")
    }
    noms <- names(x)
    if (length(x) == 0L || anyNA(noms) || !all(grepl("^[0-9]{4}$", noms)) || anyDuplicated(noms)) {
      .refus_invalide(chemin, "au moins une ann\u00e9e ; noms = ann\u00e9es civiles distinctes sur quatre chiffres")
    }
    for (n in noms) reel(x[[n]], .sous_chemin(chemin, n))
    x[sort(noms, method = "radix")]
  }
}

# --- Validateurs (noeuds) --------------------------------------------------------------

.liste_nommee <- function(x) {
  is.list(x) && !is.data.frame(x) &&
    (is.null(attributes(x)) || identical(names(attributes(x)), "names")) &&
    (length(x) == 0L || (!is.null(names(x)) && !anyNA(names(x)) && all(nzchar(names(x))) && !anyDuplicated(names(x))))
}

# Noeud à clés fixes : `enfants` = liste nommée de validateurs, dans l'ordre canonique ;
# `exigees` = noms exigés. Rend la liste canonique (clés présentes, dans l'ordre du schéma ;
# list() si vide).
.v_noeud <- function(enfants, exigees = names(enfants)) {
  function(x, chemin) {
    if (!.liste_nommee(x)) .refus_invalide(chemin, "liste nomm\u00e9e attendue (noms renseign\u00e9s et distincts)")
    .parcourir(x, chemin, enfants, exigees, ordre = names(enfants))
  }
}

# Noeud à clés libres : `connues` (NULL : toute clé que `cle_valide` admet), `exigees`,
# `enfant(cle)` rend le validateur de la clé. Clés canonisées triées (sort radix).
.v_libre <- function(connues, exigees, enfant, cle_valide = NULL, raison_cle = NULL) {
  function(x, chemin) {
    if (!.liste_nommee(x)) .refus_invalide(chemin, "liste nomm\u00e9e attendue (noms renseign\u00e9s et distincts)")
    noms <- names(x)
    if (!is.null(cle_valide)) {
      mauvaises <- noms[!cle_valide(noms)]
      if (length(mauvaises) > 0L) .refus_invalide(.sous_chemin(chemin, mauvaises[1L]), raison_cle)
    }
    cles <- if (is.null(connues)) noms else connues
    enfants <- stats::setNames(lapply(cles, enfant), cles)
    .parcourir(x, chemin, enfants, exigees, ordre = sort(as.character(union(cles, exigees)), method = "radix"))
  }
}

.parcourir <- function(x, chemin, enfants, exigees, ordre) {
  noms <- if (length(x) == 0L) character(0) else names(x)
  inconnues <- setdiff(noms, names(enfants))
  if (length(inconnues) > 0L) .refus_invalide(.sous_chemin(chemin, inconnues[1L]), "entr\u00e9e inconnue du sch\u00e9ma")
  manquantes <- setdiff(intersect(ordre, exigees), noms)
  if (length(manquantes) > 0L) .refus_incomplet(.sous_chemin(chemin, manquantes[1L]))
  presents <- ordre[ordre %in% noms]
  res <- lapply(presents, function(n) {
    if (is.null(x[[n]])) .refus_invalide(.sous_chemin(chemin, n), "valeur NULL")
    enfants[[n]](x[[n]], .sous_chemin(chemin, n))
  })
  if (length(res) == 0L) return(list())
  names(res) <- presents
  res
}

# Noeud qui doit être vide (list()).
.v_vide <- function(raison) {
  function(x, chemin) {
    if (!.liste_nommee(x)) .refus_invalide(chemin, "liste attendue")
    if (length(x) > 0L) .refus_invalide(.sous_chemin(chemin, names(x)[1L]), raison)
    list()
  }
}

# Répartition par catégorie d'invalidité de la rente fictive (paramètre repartition_categories du
# poste passage_pondere ; spécification de B5e, § 5.6 et § 5.12 ; QB5e-8 (a), M1295) : liste nommée
# par les catégories `categories` du dictionnaire, chacune exigée (plan_incomplet), aucune autre
# (plan_invalide), réels dans [0 ; 1] de somme 1 à .TOLERANCE_REPARTITION près (plan_invalide) ;
# canonisée, clés triées (radix).
.v_repartition_categories <- function(categories) {
  function(x, chemin) {
    if (!.liste_nommee(x)) .refus_invalide(chemin, paste0("liste nomm\u00e9e attendue (une part par cat\u00e9gorie : ",
                                                       paste(categories, collapse = ", "), ")"))
    inconnues <- setdiff(names(x), categories)
    if (length(inconnues)) .refus_invalide(.sous_chemin(chemin, inconnues[1L]), "cat\u00e9gorie inconnue du dictionnaire")
    cles <- sort(categories, method = "radix")
    manquantes <- setdiff(cles, names(x))
    if (length(manquantes)) .refus_incomplet(.sous_chemin(chemin, manquantes[1L]))
    res <- stats::setNames(lapply(cles, function(k) .v_reel(0, 1)(x[[k]], .sous_chemin(chemin, k))), cles)
    if (abs(sum(unlist(res)) - 1) > .TOLERANCE_REPARTITION) {
      .refus_invalide(chemin, paste0("somme des parts ", format(sum(unlist(res)), digits = 15), " ; 1 attendu \u00e0 ",
                                     format(.TOLERANCE_REPARTITION), " pr\u00e8s"))
    }
    res
  }
}

# --- Validation et canonisation du plan --------------------------------------------------

# Rend le plan sous forme canonique (liste nommée, sans classe) après validation, ou
# refuse. `catalogue` : catalogue_garanties() ; `dico` : dictionnaire().
.canoniser <- function(plan, catalogue, dico) {
  attributs <- names(attributes(plan))
  if (!(is.list(plan) && !is.data.frame(plan) && all(attributs %in% c("names", "class")) &&
        (is.null(attr(plan, "class")) || identical(attr(plan, "class"), "plan_calcul")))) {
    .refus_invalide("plan", "liste nomm\u00e9e attendue (classe plan_calcul admise)")
  }
  x <- unclass(plan)
  if (!.liste_nommee(x)) .refus_invalide("plan", "liste nomm\u00e9e attendue (noms renseign\u00e9s et distincts)")
  inconnues <- setdiff(names(x), SECTIONS_PLAN)
  if (length(inconnues) > 0L) .refus_invalide(inconnues[1L], "section inconnue du plan (ADR 0010, point 17)")
  manquantes <- setdiff(SECTIONS_PLAN, names(x))
  if (length(manquantes) > 0L) .refus_incomplet(manquantes[1L])
  for (s in SECTIONS_PLAN) if (is.null(x[[s]])) .refus_invalide(s, "valeur NULL")

  res <- list()
  version <- .v_entier()(x[["version_plan"]], "version_plan")
  if (version != VERSION_PLAN) .refus_invalide("version_plan", paste0("version ", version, " ; version attendue : ", VERSION_PLAN))
  res$version_plan <- version
  res$arrete <- .v_date()(x[["arrete"]], "arrete")
  res$perimetre <- .v_perimetre(catalogue)(x[["perimetre"]], "perimetre")
  garanties <- res$perimetre$garanties
  referentiels <- res$perimetre$referentiels
  postes <- .v_postes(catalogue, garanties, res$perimetre$segmentations, .categories_dictionnaire(dico))(x[["postes"]], "postes")
  .v_postes_combines(postes, catalogue, garanties, res$perimetre$segmentations)
  methodes <- .methodes_declarees(postes)
  anc_maintien <- .maintien_anc_plan(postes, garanties)
  res$tables <- .v_tables(catalogue, garanties, referentiels, methodes, anc_maintien)(x[["tables"]], "tables")
  res$taux <- .v_taux(catalogue, garanties, methodes, anc_maintien)(x[["taux"]], "taux")
  res$frais <- .v_frais(catalogue, garanties, methodes, anc_maintien)(x[["frais"]], "frais")
  res$revalorisation <- .v_revalorisation(garanties, methodes, catalogue)(x[["revalorisation"]], "revalorisation")
  res$conventions <- .v_conventions(length(intersect(c(.garanties_rente_plan(methodes), .garanties_conjoint_plan(methodes)), garanties)) > 0L)(x[["conventions"]], "conventions")
  res$postes <- postes
  res$donnees <- .v_donnees(dico, catalogue)(x[["donnees"]], "donnees")
  .v_rentes_hypotheses(res, catalogue, methodes)
  .v_conjoint_hypotheses(res, catalogue)
  .v_loi_age_enfant_postes(res, catalogue)
  .v_decompte_tardifs(res$donnees, garanties, catalogue)
  res$restitution <- .v_noeud(list(
    echeanciers = .v_echeanciers(),
    triangles = .v_chaine(c("aucun", "postes"))))(x[["restitution"]], "restitution")
  res$liens <- .v_liens(catalogue, garanties)(x[["liens"]], "liens")
  .v_reconnaissance_iad(res, catalogue)
  res$graine <- .v_entier()(x[["graine"]], "graine")
  res
}

.v_perimetre <- function(catalogue) {
  function(x, chemin) {
    ref <- .v_ensemble(REFERENTIELS)
    noeud <- .v_noeud(list(
      garanties = .v_ensemble(catalogue$garanties$code_garantie),
      referentiels = function(v, ch) {
        v <- ref(v, ch)
        if ("solvabilite_2" %in% v) .refus_invalide(ch, "aucune m\u00e9thode de meilleure estimation avant B6")
        v
      },
      segmentations = function(v, ch) v))
    res <- noeud(x, chemin)
    res$segmentations <- .v_segmentations(res$garanties, catalogue)(x[["segmentations"]], .sous_chemin(chemin, "segmentations"))
    res
  }
}

.v_segmentations <- function(garanties, catalogue) {
  segmentation <- function(cle) {
    function(x, chemin) {
      if (!.liste_nommee(x)) .refus_invalide(chemin, "liste nomm\u00e9e attendue")
      if (is.null(x[["regle"]])) .refus_incomplet(.sous_chemin(chemin, "regle"))
      regle <- .v_chaine(REGLES_SEGMENTATION)(x[["regle"]], .sous_chemin(chemin, "regle"))
      enfants <- list(regle = .v_chaine(REGLES_SEGMENTATION))
      if (regle == "ligne_activite") {
        enfants$correspondance <- .v_libre(catalogue$garanties$code_garantie, garanties, function(g) .v_libelle_non_determine)
      }
      libelle <- regle %in% LECTURES_SEGMENTATION$regle[LECTURES_SEGMENTATION$segment_non_determine]
      if (libelle || regle != .REGLE_ANNEE_SURVENANCE) enfants$segment_non_determine <- .v_libelle_non_determine
      # règle sans libellé désigné (hors annee_survenance) : libellé admis ici, exigé ou refusé
      # selon les mailles des postes d'unité survenances (.v_postes_combines(), M904)
      .v_noeud(enfants, if (libelle) names(enfants) else setdiff(names(enfants), "segment_non_determine"))(x, chemin)
    }
  }
  .v_libre(NULL, character(0), segmentation,
           cle_valide = function(n) grepl("^[a-z0-9_]+$", n) & n != "ensemble",
           raison_cle = "nom de segmentation : [a-z0-9_]+, diff\u00e9rent de ensemble")
}

# Libellé du segment des unités de clé indéterminée (`segment_non_determine`, entrée obligatoire
# d'une segmentation de règle `adherent`, `secteur_activite`, `college` ou `gestionnaire` ;
# spécification de B2, § 2.2 et § 6.4, point 10, erratum v1.0.26, #89) : chaîne unique, ni vide
# ni faite seulement de blancs (cle_renseignee() de `donnees`, classe fermée des blancs).
# Valide aussi chaque valeur de `correspondance` d'une segmentation `ligne_activite` (spécification
# de B2, § 2.2, erratum v1.0.32 ; #256, M952, M953) : une seule implémentation, sans retrait des
# blancs (" prev" reste admis).
.v_libelle_non_determine <- function(x, chemin) {
  x <- .v_chaine()(x, chemin)
  if (!cle_renseignee(x)) .refus_invalide(chemin, "cha\u00eene non blanche attendue")
  x
}

# Section `postes` : garantie -> poste -> list(methode, parametres) ; pour un poste à champs
# (préfixe `champ:` du catalogue), poste -> champ -> list(methode, parametres). Chaque poste
# du catalogue d'une garantie du périmètre est exigé (spécification de B2, § 2.3).
.v_postes <- function(catalogue, garanties, segmentations, categories) {
  # tirés du catalogue une fois par validation, relus par chaque poste
  cp <- catalogue$postes
  du_catalogue <- list(
    temoins = unlist(lapply(seq_len(nrow(cp)), function(i) {
      methodes_poste(cp$temoins[i], cp$poste[i], "temoins", cp$composantes[i])$methode
    })),
    rente_assure = .garanties_rente_assure(catalogue),
    conjoint = .garanties_conjoint_catalogue(catalogue))
  .v_libre(catalogue$garanties$code_garantie, garanties, function(g) {
    lignes <- catalogue$postes[catalogue$postes$code_garantie == g, , drop = FALSE]
    exigees <- if (g %in% garanties) lignes$poste else character(0)
    .v_libre(lignes$poste, exigees, function(p) .v_poste(catalogue, lignes[lignes$poste == p, , drop = FALSE], segmentations,
                                                         categories, du_catalogue))
  })
}

# Catégories d'invalidité du dictionnaire `dico` (modalités de la colonne .COLONNE_CATEGORIES), dans
# leur ordre : clés du paramètre repartition_categories du poste passage_pondere.
.categories_dictionnaire <- function(dico) {
  k <- dico$colonnes$table == .COLONNE_CATEGORIES[["table"]] & dico$colonnes$colonne == .COLONNE_CATEGORIES[["colonne"]]
  eclater_champ(dico$colonnes$modalites[k])
}

# Poste : list(methode, parametres), ou un noeud par champ (poste à champs) ou par composante
# (poste combiné, ADR 0013, point 18 : préfixe de `methodes` du catalogue ; chaque composante
# est exigée, sans valeur par défaut).
.v_poste <- function(catalogue, ligne, segmentations, categories, du_catalogue) {
  methodes <- methodes_poste(ligne$methodes, ligne$poste, "methodes", ligne$composantes)
  temoins <- methodes_poste(ligne$temoins, ligne$poste, "temoins", ligne$composantes)
  champ <- function(nom_champ) {
    options <- methodes$methode[methodes$champ == nom_champ]
    function(x, chemin) {
      if (!.liste_nommee(x)) .refus_invalide(chemin, "liste nomm\u00e9e attendue (methode, parametres)")
      if (is.null(x[["methode"]])) .refus_incomplet(.sous_chemin(chemin, "methode"))
      m <- .v_chaine()(x[["methode"]], .sous_chemin(chemin, "methode"))
      if (m %in% c(temoins$methode, du_catalogue$temoins)) .refus_invalide(.sous_chemin(chemin, "methode"), "m\u00e9thode t\u00e9moin, non option")
      if (!(m %in% options)) {
        .refus_invalide(.sous_chemin(chemin, "methode"), paste0("m\u00e9thode hors des options du catalogue (",
                                                             paste(options, collapse = ", "), ")"))
      }
      .v_noeud(list(methode = .v_chaine(options),
                    parametres = .v_parametres(ligne$code_garantie, ligne$poste, nom_champ, m, segmentations,
                                               ligne$code_garantie %in% du_catalogue$rente_assure, categories,
                                               ligne$poste %in% .postes_capital_conjoint(catalogue, ligne$code_garantie),
                                               ligne$code_garantie %in% du_catalogue$conjoint)))(x, chemin)
    }
  }
  champs <- unique(methodes$champ)
  if (identical(champs, "")) return(champ(""))
  .v_noeud(stats::setNames(lapply(champs, champ), champs))
}

# Début du service d'une rente à constituer (liste fermée .DEBUTS_SERVICE ; spécification de B5f,
# § 4.6 et § 4.13) : la valeur de l'individu de l'état payeur seule, entree_etat pour une garantie
# dont l'état payeur a l'individu `assure` (`assure` TRUE), mois_suivant_survenance ailleurs ;
# l'autre valeur de la liste est refusée (plan_invalide), sans valeur par défaut.
.v_debut_service <- function(assure) {
  admise <- .DEBUTS_SERVICE[[if (assure) "assure" else "beneficiaire"]]
  function(x, chemin) {
    x <- .v_chaine(.DEBUTS_SERVICE)(x, chemin)
    if (!identical(x, admise)) {
      .refus_invalide(chemin, paste0("valeur \u00ab ", x, " \u00bb non admise pour une garantie dont l'\u00e9tat payeur a l'individu ",
                                     if (assure) "assure" else "beneficiaire", " (seule valeur admise : ", admise, ")"))
    }
    x
  }
}

# Paramètres d'un poste (spécification de B2, § 2.7) ; le schéma est celui de B2. Composantes du
# poste des tardifs (spécification de B3b, § C.2 et § D.3, sans valeur par défaut) : `nombre`
# (periode, maille : "ensemble" ou le nom d'une segmentation de `segmentations` de règle autre
# qu'annee_survenance, M889 ; queue : facteur réel fini >= 1, écarts-types réels finis >= 0, Q23 ;
# tete_sans_unite) ; `cout_moyen` (§ C.2 ; probabilite_reconnaissance_iad hors schéma, Q4 (a) ;
# delai_reglement_jours exigé sous cout_moyen_capital_reglement, admis sinon). `assure` : la
# garantie est une garantie de rente dont un état payeur du flux rente_periodique a l'individu
# `assure` (.garanties_rente_assure() ; rentes d'invalidité en service, spécification de B5b, § 5.2).
# `capital_conjoint` : poste des capitaux dus au second décès (.postes_capital_conjoint()). `conjoint` : garantie dont le
# capital est dû au second décès (.garanties_conjoint_catalogue()).
.v_parametres <- function(garantie, poste, champ, methode, segmentations, assure = FALSE, categories = character(0),
                          capital_conjoint = FALSE, conjoint = FALSE) {
  familiaux <- list(
    taux_sans_suite = .v_reel(0, 1),
    probabilite_reconnaissance_iad = .v_reel(0, 1),
    structure_familiale = .v_noeud(list(taux_conjoint = .v_reel(0, 1), nombre_enfants = .v_reel(0))),
    age_limite_enfant_majoration = .v_entier(0L, 30L),
    liens_conjoint_majoration = .v_ensemble(LIENS_CONJOINTS),
    loi_age_enfant = .v_loi_age_enfant())
  cle <- paste(garantie, poste, champ, sep = "/")
  # taux d'évolution d'un montant (capitaux, § C.2 ; rentes, spécification de B4c, § 4.5) : réel
  # (double) fini, > -1
  evolution <- function(x, chemin) {
    if (!(is.double(x) && .scalaire(x) && is.finite(x))) .refus_invalide(chemin, "r\u00e9el (double) unique et fini attendu")
    if (x <= -1) .refus_invalide(chemin, "r\u00e9el hors du domaine ]-1 ; Inf[")
    x
  }
  # postes de rente (spécification de B4, § B.2) : schéma tiré de la méthode, sans nom de
  # garantie (ADR 0014, point 28) ; ecart_age_conjoint et loi_age_enfant admis ici, exigés par
  # .v_rentes_hypotheses() et .v_loi_age_enfant_postes() sous une hypothèse D03a `regle` ;
  # poursuite_etudes admis ici, exigé par .v_rentes_hypotheses() selon le catalogue ;
  # age_entree_d03a (naissance manquante de l'assuré bénéficiaire, spécification de B5b, § 3.1 et
  # § 3.2, QB5b-6 (a), QB5b-7 (a) ; § 5.2, point 7, erratum 0.1.5 ; #356, #377) admis seulement
  # pour une garantie dont l'état payeur a l'individu `assure` (entrée inconnue du schéma ailleurs,
  # plan_invalide), exigé à la lecture par `engagement` seulement si une unité en a besoin
  if (identical(methode, .METHODE_RENTE)) {
    return(.v_noeud(c(list(origine_survie = .v_chaine(.ORIGINES_SURVIE), rente_suspendue = .v_chaine(.RENTES_SUSPENDUES),
                           ecart_age_conjoint = .v_entier(-30L, 30L), poursuite_etudes = .v_chaine(.POURSUITES_ETUDES),
                           loi_age_enfant = .v_loi_age_enfant()),
                      if (assure) list(age_entree_d03a = .v_entier(.AGES_ENTREE_D03A[1L], .AGES_ENTREE_D03A[2L]))),
                    c("origine_survie", "rente_suspendue")))
  }
  if (identical(methode, .METHODE_ECHUS)) return(.v_vide("termes_echus_non_payes ne prend aucun param\u00e8tre"))
  # poste des indemnités journalières en cours (spécification de B5, § 5.6) : schéma tiré de la
  # méthode, sans nom de garantie ; toutes les entrées exigées, sauf age_entree_d03a (spécification
  # de B5b, § 3.1 et § 3.2, QB5b-6 (a), QB5b-7 (a) ; #356), admis ici et exigé à la lecture par
  # `engagement` seulement si une unité porte une naissance manquante sous D03a `regle`
  if (identical(methode, .METHODE_IJ)) {
    jours <- function(x, chemin) {
      v <- .v_entier(min(.JOURS_PAR_AN_IJ), max(.JOURS_PAR_AN_IJ))(x, chemin)
      if (!(v %in% .JOURS_PAR_AN_IJ)) {
        .refus_invalide(chemin, paste0("valeur hors de la liste ferm\u00e9e (", paste(.JOURS_PAR_AN_IJ, collapse = ", "), ")"))
      }
      v
    }
    return(.v_noeud(list(origine_duree_max = .v_chaine(.ORIGINES_DUREE_MAX), jours_par_an = jours,
                         part_securite_sociale = .v_reel(0, 1), service_suspendu = .v_chaine(.SERVICES_SUSPENDUS),
                         origine_survie = .v_chaine(.ORIGINES_SURVIE), anciennete_rechute = .v_chaine(.ANCIENNETES_RECHUTE),
                         franchise_discontinue = .v_chaine(.FRANCHISES_DISCONTINUES),
                         age_entree_d03a = .v_entier(.AGES_ENTREE_D03A[1L], .AGES_ENTREE_D03A[2L])),
                    c("origine_duree_max", "jours_par_an", "part_securite_sociale", "service_suspendu", "origine_survie",
                      "anciennete_rechute", "franchise_discontinue")))
  }
  # poste de la provision d'invalidité en attente (spécification de B5e, § 5.12 ; #391) : schéma tiré
  # de la méthode, sans nom de garantie, sans valeur par défaut ; origine_survie, date_passage_mois,
  # part_passage_terme et repartition_categories exigés ; entree_hors_domaine (QB5e-6 (b)) et
  # part_securite_sociale_invalidite (§ 5.6) admis ici, exigés à la lecture par `engagement`
  # seulement si une rente fictive, ou une unité sous deduction_securite_sociale, en a besoin (refus
  # de lecture R1, plan_incomplet, précédent d'age_entree_d03a)
  if (identical(methode, .METHODE_PASSAGE)) {
    return(.v_noeud(list(origine_survie = .v_chaine(.ORIGINES_SURVIE), date_passage_mois = .v_chaine(.DATES_PASSAGE_MOIS),
                         part_passage_terme = .v_reel(0, 1), repartition_categories = .v_repartition_categories(categories),
                         entree_hors_domaine = .v_chaine(.ENTREES_HORS_DOMAINE),
                         part_securite_sociale_invalidite = .v_reel(0, 1)),
                    c("origine_survie", "date_passage_mois", "part_passage_terme", "repartition_categories")))
  }
  # poste des rentes à constituer (spécification de B4b, § 4.3) : schéma tiré de la méthode, sans
  # nom de garantie ; ecart_age_conjoint et loi_age_enfant du champ famille_connue admis ici,
  # exigés sous une hypothèse D03a `regle` (.v_rentes_hypotheses(), .v_loi_age_enfant_postes()) ;
  # poursuite_etudes admis ici, exigé selon le catalogue (.v_rentes_hypotheses()) ; structure
  # familiale par défaut du champ famille_inconnue toujours exigée. Garantie dont l'état payeur a
  # l'individu `assure` (rentes d'invalidité à constituer, méthode sans champ ; spécification de
  # B5f, § 4.5, § 4.6 et § 4.13) : origine_survie et debut_service (entree_etat seul) exigés ;
  # part_securite_sociale_invalidite admis ici, exigé à la lecture par `engagement` seulement si une
  # unité relève de la déduction (refus de lecture R1, plan_incomplet), égal à celui du poste
  # passage_pondere s'il y est déclaré (.v_loi_age_enfant_postes()) ; ecart_age_conjoint,
  # poursuite_etudes et loi_age_enfant sans objet (aucun membre lu) : entrées inconnues du schéma,
  # plan_invalide ; age_entree_d03a lu sur le poste vap_rente de la garantie (QB5f-9), non ici
  if (identical(methode, .METHODE_RECONSTITUEE) && assure) {
    return(.v_noeud(list(origine_survie = .v_chaine(.ORIGINES_SURVIE), debut_service = .v_debut_service(assure),
                         part_securite_sociale_invalidite = .v_reel(0, 1)),
                    c("origine_survie", "debut_service")))
  }
  if (identical(methode, .METHODE_RECONSTITUEE)) {
    return(.v_noeud(list(origine_survie = .v_chaine(.ORIGINES_SURVIE), debut_service = .v_debut_service(assure),
                         ecart_age_conjoint = .v_entier(-30L, 30L), poursuite_etudes = .v_chaine(.POURSUITES_ETUDES),
                         loi_age_enfant = .v_loi_age_enfant()),
                    c("origine_survie", "debut_service")))
  }
  # composante cout_moyen du poste des tardifs des rentes (spécification de B4c, § 4.5 et § 5.2) :
  # paramètres sans valeur par défaut ; ecart_age_conjoint, poursuite_etudes et loi_age_enfant admis
  # ici, exigés comme au champ famille_connue des rentes à constituer (.v_rentes_hypotheses(),
  # .v_loi_age_enfant_postes())
  # composante cout_moyen des tardifs du capital dû au second décès (spécification de B6b, § 8.4 ; #446) : fenêtre, date
  # de décès et évolution des capitaux, toutes exigées ; les autres paramètres sont ceux du poste des engagements en cours
  if (identical(methode, .METHODE_TARDIFS_OUVERTURE) && conjoint) {
    return(.v_noeud(list(survenances_cout = .v_entier(1L), date_deces = .v_chaine(.DATES_DECES_COUT_MOYEN),
                         taux_evolution_capitaux = evolution)))
  }
  if (identical(methode, .METHODE_TARDIFS_OUVERTURE)) {
    return(.v_noeud(list(survenances_cout = .v_entier(1L), date_deces = .v_chaine(.DATES_DECES_COUT_MOYEN),
                         taux_evolution_rentes = evolution, origine_survie = .v_chaine(.ORIGINES_SURVIE),
                         debut_service = .v_debut_service(assure), ecart_age_conjoint = .v_entier(-30L, 30L),
                         poursuite_etudes = .v_chaine(.POURSUITES_ETUDES), loi_age_enfant = .v_loi_age_enfant()),
                    c("survenances_cout", "date_deces", "taux_evolution_rentes", "origine_survie", "debut_service")))
  }
  if (identical(methode, .METHODE_PONDEREE)) {
    structure <- .v_noeud(list(ecart_age_conjoint = .v_entier(-30L, 30L), sexe_conjoint = .v_chaine(.SEXES_CONJOINT_FICTIF),
                               loi_age_enfant = .v_loi_age_enfant(), situation_enfant = .v_chaine(.SITUATIONS_ENFANT_FICTIF)))
    return(.v_noeud(list(origine_survie = .v_chaine(.ORIGINES_SURVIE), debut_service = .v_debut_service(assure),
                         poursuite_etudes = .v_chaine(.POURSUITES_ETUDES), structure_familiale = structure),
                    c("origine_survie", "debut_service", "structure_familiale")))
  }
  # poste du maintien de la garantie décès (spécification de B5c, § 10.4 ; #414) : schéma tiré de la
  # méthode, sans nom de garantie ; paramètres du passage pour une méthode de METHODES_PART
  # (maintien_deces_decompose) seulement, entrées inconnues du schéma sinon (plan_invalide) ;
  # entree_hors_domaine, age_fin_arret et age_entree_d03a admis ici, exigés à la lecture par
  # `engagement` seulement si une unité en a besoin (refus de lecture R1, plan_incomplet)
  if (methode %in% METHODES_MAINTIEN_DECES) {
    communs <- list(rattachement = .v_chaine(RATTACHEMENTS_MAINTIEN), structure_familiale = familiaux$structure_familiale,
                    paiement_capital = .v_chaine(.PAIEMENTS_CAPITAL), engagement_assures = .v_chaine(.ENGAGEMENTS_ASSURES),
                    reprise_nouvel_organisme = .v_chaine(.REPRISES_NOUVEL_ORGANISME))
    passage <- if (methode %in% METHODES_PART) {
      list(date_passage_mois = .v_chaine(.DATES_PASSAGE_MOIS), part_passage_terme = .v_reel(0, 1))
    }
    return(.v_noeud(c(communs, passage,
                      if (methode %in% METHODES_PART) list(entree_hors_domaine = .v_chaine(.ENTREES_HORS_DOMAINE_MAINTIEN)),
                      list(age_fin_arret = .v_entier(.AGES_FIN_ARRET[1L], .AGES_FIN_ARRET[2L]),
                           age_entree_d03a = .v_entier(.AGES_ENTREE_D03A[1L], .AGES_ENTREE_D03A[2L]))),
                    c(names(communs), names(passage))))
  }
  # capital dû au second décès (spécification de B6, § 6.2 ; ADR 0007, point 1, annotation du 24 décembre
  # 2026 ; #430) : schéma tiré de la méthode, sans nom de garantie ; le poste des engagements en cours
  # porte les paramètres des autres postes de la garantie, dont le nœud est vide, sauf celui des dossiers à ouvrir ;
  # ecart_age_conjoint et loi_age_enfant sont toujours exigés (conjoint et enfant d'un dossier que l'on suppose
  # ouvert ; spécification de B6b, § 3.3 ; #445)
  if (identical(methode, METHODES_DECES_CONJOINT[1L])) {
    enfants <- c(list(paiement_capital = .v_chaine(.PAIEMENTS_CAPITAL), poursuite_etudes = .v_chaine(.POURSUITES_ETUDES),
                      remariage = .v_chaine(.REMARIAGES_CONJOINT),
                      revalorisation_contractuelle = .v_chaine(.REVALORISATIONS_CONTRACTUELLES)),
                 familiaux[.PARAMETRES_RECONSTITUTION], list(ecart_age_conjoint = .v_entier(-30L, 30L)), familiaux["loi_age_enfant"])
    return(.v_noeud(enfants))
  }
  # dossiers à ouvrir, famille inconnue (spécification de B6b, § 3.3 et § 8.4 ; #445) : famille d'un dossier que l'on
  # suppose ouvert, nombre moyen d'enfants à charge d'un tel dossier compris
  if (identical(methode, METHODES_OUVERTURE_CONJOINT[["famille_inconnue"]])) {
    return(.v_noeud(list(famille_ouverture = .v_noeud(list(nombre_enfants = .v_reel(1), situation_enfant = .v_chaine(.SITUATIONS_ENFANT_FICTIF),
                                                           sexe_conjoint = .v_chaine(.SEXES_CONJOINT_FICTIF))))))
  }
  if (methode %in% c(METHODES_DECES_CONJOINT, METHODES_OUVERTURE_CONJOINT)) {
    return(.v_vide(paste0(methode, " ne prend aucun param\u00e8tre (d\u00e9clar\u00e9s au poste de la m\u00e9thode ", METHODES_DECES_CONJOINT[1L], ")")))
  }
  # capitaux dus au second décès (spécification de B6, § 6.2 ; #431) : méthodes du capital décès, délai de
  # règlement seul, les autres paramètres étant ceux du poste des engagements en cours
  if (capital_conjoint) {
    return(.v_noeud(list(delai_reglement_jours = .v_entier(0L)), if (methode %in% .METHODES_REGLEMENT) "delai_reglement_jours" else character(0)))
  }
  if (cle == "deces/sinistres_declares_non_regles/") {
    enfants <- c(familiaux, list(delai_reglement_jours = .v_entier(0L)))
    exigees <- c(setdiff(names(familiaux), "loi_age_enfant"), if (methode == "capital_dossier_reglement") "delai_reglement_jours")
    return(.v_noeud(enfants, exigees))
  }
  if (cle == "deces/capitaux_non_reclames/") {
    enfants <- c(list(critere = .v_ensemble(.CRITERES_NON_RECLAMES), mois_sans_evenement = .v_entier(1L)), familiaux)
    return(function(x, chemin) {
      critere <- if (.liste_nommee(x) && !is.null(x[["critere"]])) {
        .v_ensemble(.CRITERES_NON_RECLAMES)(x[["critere"]], .sous_chemin(chemin, "critere"))
      } else character(0)
      exigees <- c("critere", setdiff(names(familiaux), "loi_age_enfant"), if ("sans_evenement" %in% critere) "mois_sans_evenement")
      .v_noeud(enfants, exigees)(x, chemin)
    })
  }
  if (cle == "deces/provision_mathematique_temporaire_deces/individuel") {
    return(.v_noeud(list(pas = .v_chaine(c("an", "mois")), paiement_capital = .v_chaine(.PAIEMENTS_CAPITAL),
                         plancher = .v_chaine("par_contrat"))))
  }
  if (cle == "deces/provision_mathematique_temporaire_deces/collectif") {
    return(.v_vide("prorata_cotisation ne prend aucun param\u00e8tre"))
  }
  # composante nombre d'un poste des tardifs : chain_ladder_nombres (décès) ou
  # deces_tardifs_taux_ouverture (rentes, spécification de B4c, § 3.3 ; capital dû au second décès : mêmes paramètres)
  if (methode %in% .METHODES_NOMBRE_TARDIFS) {
    maille <- function(x, chemin) {
      x <- .v_chaine()(x, chemin)
      admises <- names(segmentations)[vapply(segmentations, function(sg) !identical(sg$regle, .REGLE_ANNEE_SURVENANCE), NA)]
      if (!identical(x, "ensemble") && !(x %in% admises)) {
        .refus_invalide(chemin, paste0("maille \u00ab ", x, " \u00bb : ensemble, ou le nom d'une segmentation de ",
                                       "perimetre$segmentations de r\u00e8gle autre que ", .REGLE_ANNEE_SURVENANCE,
                                       " (segmentations admises : ", if (length(admises)) paste(admises, collapse = ", ") else
                                         "aucune", ")"))
      }
      x
    }
    sigma <- function(x, chemin) {
      if (!(is.double(x) && .scalaire(x) && is.finite(x) && x >= 0)) {
        .refus_invalide(chemin, paste0("r\u00e9el (double) unique, fini et >= 0 attendu (", .DESCRIPTION_SIGMA_QUEUE, ")"))
      }
      x
    }
    return(.v_noeud(list(periode = .v_chaine(.PERIODES_TRIANGLE_PLAN), maille = maille,
                         queue = .v_noeud(list(facteur = .v_reel(1), ecart_type_estimation = .v_reel(0), sigma = sigma)),
                         tete_sans_unite = .v_chaine(.TETES_SANS_UNITE_PLAN))))
  }
  if (cle == "deces/tardifs/cout_moyen") {
    enfants <- c(familiaux[names(familiaux) != "probabilite_reconnaissance_iad"],
                 list(survenances_cout = .v_entier(1L), date_deces = .v_chaine(.DATES_DECES_COUT_MOYEN),
                      taux_evolution_capitaux = evolution, delai_reglement_jours = .v_entier(0L)))
    exigees <- c(setdiff(names(enfants), c("delai_reglement_jours", "loi_age_enfant")),
                 if (methode == "cout_moyen_capital_reglement") "delai_reglement_jours")
    return(.v_noeud(enfants, exigees))
  }
  refuser(paste0("plan : poste ", cle, " sans sch\u00e9ma de param\u00e8tres dans le module plan"), "catalogue_invalide",
          module = "plan")
}

# Mailles des postes d'unité `survenances` du périmètre (ADR 0013, point 13) : paramètre
# `maille` de leurs composantes de la famille triangle (postes canoniques) ; composantes lues
# par composantes_catalogue() de `garanties`.
.mailles_survenances <- function(postes, catalogue, garanties) {
  cp <- catalogue$postes
  res <- character(0)
  for (i in which(cp$code_garantie %in% garanties & cp$unite == "survenances")) {
    comp <- composantes_catalogue(cp$composantes[i], cp$poste[i])
    for (k in comp$nom[comp$famille == "triangle"]) {
      res <- c(res, postes[[cp$code_garantie[i]]][[cp$poste[i]]][[k]]$parametres$maille)
    }
  }
  unique(res)
}

# Contrôles croisés des postes combinés et des segmentations (postes et segmentations
# canoniques) :
#   - paramètres de reconstitution de la composante cout_moyen du décès égaux à ceux de P1
#     (.PARAMETRES_RECONSTITUTION ; spécification de B3b, § C.2, Q9 (a)) : sinon plan_invalide ;
#     poste des tardifs des rentes (spécification de B4c, § 5.2) : ses paramètres
#     ecart_age_conjoint et loi_age_enfant sont égaux à ceux des autres noeuds du plan (QB4b-5),
#     contrôle de .v_loi_age_enfant_postes(), qui parcourt les composantes des postes combinés ;
#     aucun chemin de rente lu ici ;
#   - mêmes paramètres des engagements en cours du capital dû au second décès, garantie et P1 au
#     périmètre (règle Q9 ; spécification de B6, § 6.3 ; #430) ;
#   - libellé segment_non_determine d'une segmentation de règle sans libellé désigné (contrat,
#     nature_contrat, ligne_activite) : exigé si et seulement si la segmentation n'est la maille
#     d'aucun poste d'unité survenances du périmètre (M904 ; ADR 0013, point 13 ; § D.3) ; exigé et
#     absent, plan_incomplet ; présent et non exigé, plan_invalide (entrée inconnue du schéma).
.v_postes_combines <- function(postes, catalogue, garanties, segmentations) {
  p1 <- postes$deces$sinistres_declares_non_regles$parametres
  # structure familiale du maintien de la garantie décès égale à celle de P1 (spécification de B5c,
  # § 6.1 ; règle Q9)
  for (p in names(postes$deces)) {
    x <- postes$deces[[p]]
    if (!isTRUE(x[["methode"]] %in% METHODES_MAINTIEN_DECES) || is.null(p1)) next
    if (!identical(x$parametres$structure_familiale, p1$structure_familiale)) {
      .refus_invalide(paste0("postes$deces$", p, "$parametres$structure_familiale"),
                      "param\u00e8tre de reconstitution diff\u00e9rent de celui de postes$deces$sinistres_declares_non_regles (Q9)")
    }
  }
  cm <- postes$deces$tardifs$cout_moyen$parametres
  if (!is.null(p1) && !is.null(cm)) {
    for (n in .PARAMETRES_RECONSTITUTION) {
      if (!identical(cm[[n]], p1[[n]])) {
        .refus_invalide(paste0("postes$deces$tardifs$cout_moyen$parametres$", n),
                        "param\u00e8tre de reconstitution diff\u00e9rent de celui de postes$deces$sinistres_declares_non_regles (Q9)")
      }
    }
  }
  if (!is.null(p1) && "deces" %in% garanties) for (g in intersect(names(postes), garanties)) for (p in names(postes[[g]])) {
    x <- postes[[g]][[p]]
    if (!identical(x[["methode"]], METHODES_DECES_CONJOINT[1L])) next
    for (n in .PARAMETRES_RECONSTITUTION) {
      if (!identical(x$parametres[[n]], p1[[n]])) {
        .refus_invalide(paste0("postes$", g, "$", p, "$parametres$", n),
                        "param\u00e8tre de reconstitution diff\u00e9rent de celui de postes$deces$sinistres_declares_non_regles (Q9)")
      }
    }
  }
  mailles <- .mailles_survenances(postes, catalogue, garanties)
  libelles <- LECTURES_SEGMENTATION$regle[LECTURES_SEGMENTATION$segment_non_determine]
  for (nom in names(segmentations)) {
    regle <- segmentations[[nom]]$regle
    if (regle %in% libelles || regle == .REGLE_ANNEE_SURVENANCE) next
    chemin <- paste0("perimetre$segmentations$", nom, "$segment_non_determine")
    exige <- !(nom %in% mailles)
    present <- !is.null(segmentations[[nom]]$segment_non_determine)
    if (exige && !present) .refus_incomplet(chemin)
    if (!exige && present) .refus_invalide(chemin, "entr\u00e9e inconnue du sch\u00e9ma (segmentation maille d'un poste d'unit\u00e9 survenances)")
  }
  invisible(NULL)
}

# Hypothèse D05 sous H de clé decompte=non_compte déclarée pour un poste d'unité survenances du
# périmètre ou pour `tous` (M884 ; spécification de B3b, § D.3, Q24) : refus plan_invalide (la
# règle S1 compte tout dossier, sans suite compris ; la part sans suite est au coût d'un tardif),
# y compris pour `tous` sur un périmètre de rentes seules (tardifs des rentes, B4c, #328) ; postes
# du message sans doublon.
.v_decompte_tardifs <- function(donnees, garanties, catalogue) {
  cp <- catalogue$postes
  # postes dédoublonnés (#328) : plusieurs garanties du périmètre portent le même poste (tardifs)
  survenances <- unique(cp$poste[cp$unite == "survenances" & cp$code_garantie %in% garanties])
  if (length(survenances) == 0L) return(invisible(NULL))
  for (h in donnees$hypotheses) {
    if (!identical(h$motif, "D05") || !(h$poste %in% c("tous", survenances))) next
    el <- strsplit(h$valeur, ";", fixed = TRUE)[[1L]]
    if ("decompte=non_compte" %in% el) {
      .refus_invalide("donnees$hypotheses", paste0("D05 (", h$referentiel, ", ", h$poste, ") : decompte=non_compte refus\u00e9 ",
                                                   "pour le poste ", paste(survenances, collapse = ", "),
                                                   " et pour tous (r\u00e8gle S1 : tout dossier est compt\u00e9, M884)"))
    }
  }
  invisible(NULL)
}

# Méthodes déclarées, par clé « garantie/poste » ou « garantie/poste/champ » (postes
# canoniques).
.methodes_declarees <- function(postes) {
  res <- character(0)
  for (g in names(postes)) for (p in names(postes[[g]])) {
    x <- postes[[g]][[p]]
    if (!is.null(x$methode)) {
      res[paste(g, p, sep = "/")] <- x$methode
    } else {
      for (ch in names(x)) res[paste(g, p, ch, sep = "/")] <- x[[ch]]$methode
    }
  }
  res
}

.methode <- function(methodes, cle) if (cle %in% names(methodes)) methodes[[cle]] else NA_character_

# Section `tables` : usage -> entrée (spécification de B2, § 2.2 et § 3.5).
# Entrée tables$serie_tme$fin_fenetre_143_12 (spécification de B5, § 3.1 ; #348, M1216 ;
# QB5a-1 à QB5a-3 (a)) : liste fermée FINS_FENETRE_143_12 de `tables`, sans valeur par défaut ;
# exigée, avec tables$serie_tme, sous comptes_sociaux quand le plan déclare une méthode de la
# liste unique METHODES_ANC_143_12 de `garanties` (exigence tirée de la méthode, sans nom de
# garantie ni lecture des données), ou un poste vap_rente d'une garantie d'une famille de
# FAMILLES_ANC_143_12 (spécification de B5b, § 5.2, point 5 ; #377) ; hors de ce cas, admise et
# canonisée (règle d'exigence de l'en-tête). Usage de part (colonne `usage_part` de
# transitions.csv, parts_garantie() de `garanties` ; spécification de B5e, § 4.3 et § 4.5) : exigé,
# avec son entrée convention_cohorte (.CONVENTIONS_COHORTE, sans défaut), pour une garantie dont un
# poste déclare une méthode de METHODES_PART ; hors de ce cas, admis et canonisé ; convention_cohorte
# n'est connue que de l'entrée d'un usage de part. Mortalité des assurés en arrêt de travail
# (USAGE_MORTALITE_ARRET ; spécification de B5c, § 10.2 ; QB5c-6 (a), M1384 ; #413) : entrée simple
# (ni table par sexe ni absence déclarée) complétée du nœud surmortalite, un coefficient réel >= 0
# par état de .ETATS_SURMORTALITE pour l'usage, sans valeur par défaut ; l'entrée et le nœud sont exigés
# quand une garantie du périmètre déclare une méthode de METHODES_MAINTIEN_DECES ; hors de ce cas, admis
# et canonisés (un nœud présent porte toujours tous ses coefficients) ; surmortalite n'est connu que des
# usages de .ETATS_SURMORTALITE. Mortalité du conjoint survivant (USAGE_MORTALITE_CONJOINT ; spécification
# de B6, § 5.5 ; #430) : même nœud, entrée simple ou table par sexe (le nœud dans chaque entrée), exigés
# avec une méthode de METHODES_DECES_CONJOINT, qui exige aussi tables$serie_tme. Autres tables du poste du maintien de la garantie décès : usages_maintien_deces() de
# `garanties` (lois des garanties liées pour la méthode décomposée ; spécification de B5c, § 10.4) ;
# fin_fenetre_143_12 exigée aussi par son rattachement (`anc_maintien` : .maintien_anc_plan()).
# `methodes` est lu tel quel (valeurs : méthodes déclarées).
.v_tables <- function(catalogue, garanties, referentiels, methodes, anc_maintien = FALSE) {
  exigees <- character(0)
  rentes <- intersect(.garanties_rente_plan(methodes), garanties)
  conjoint <- intersect(.garanties_conjoint_plan(methodes), garanties)
  # ligne ANC_143_12 : méthode de METHODES_ANC_143_12, ou poste vap_rente d'une garantie d'une
  # famille de FAMILLES_ANC_143_12 (rentes d'invalidité en service ; spécification de B5b, § 5.2,
  # point 5 ; #377)
  anc_143_12 <- "comptes_sociaux" %in% referentiels &&
    (any(methodes %in% METHODES_ANC_143_12) || length(intersect(rentes, .garanties_anc_143_12(catalogue))) > 0L || anc_maintien)
  if ("comptes_sociaux" %in% referentiels && (any(garanties %in% .GARANTIES_SERIE_TME) || length(rentes) > 0L || length(conjoint) > 0L) ||
      anc_143_12) {
    exigees <- USAGE_SERIE_TME
  }
  if (.methode(methodes, "deces/provision_mathematique_temporaire_deces/individuel") %in% .METHODES_PROSPECTIVES) {
    exigees <- c(exigees, "mortalite_tarif")
  }
  # usages des lois de sortie des garanties de rente du périmètre (dérivation unique,
  # lois_garantie() de `garanties` ; ADR 0014, points 13 et 28 ; spécification de B4, § B.2),
  # `mortalite_handicape` comprise (QB7) : toujours exigés
  for (g in rentes) exigees <- c(exigees, lois_garantie(catalogue, g)$usage)
  # usages des lois de sortie des garanties dont un poste déclare vap_indemnites_journalieres
  # (même dérivation ; spécification de B5, § 5.6) : toujours exigés, une entrée sans table par
  # sexe ni absence déclarée (usages_tables.csv : absence non admise)
  for (g in intersect(.garanties_ij_plan(methodes), garanties)) exigees <- c(exigees, lois_garantie(catalogue, g)$usage)
  # usages de part des garanties dont un poste déclare une méthode de METHODES_PART (parts_lues() ;
  # spécification de B5e, § 4.3 ; garanties liées pour le maintien de la garantie décès)
  parts_exigees <- character(0)
  for (g in intersect(.garanties_part_plan(methodes), garanties)) {
    for (m in .methodes_garantie(methodes, g)) parts_exigees <- c(parts_exigees, parts_lues(catalogue, g, m)$usage_part)
  }
  exigees <- c(exigees, parts_exigees)
  # usages des lois de sortie de la garantie liée (lien `passage`, garantie_liee_passage()) des
  # garanties dont un poste déclare passage_pondere (spécification de B5e, § 5.6 et § 5.12 : loi de
  # la rente fictive), toujours exigés, même si la garantie liée n'est pas au périmètre
  for (g in .garanties_liees_passage_plan(catalogue, garanties, methodes)) exigees <- c(exigees, lois_garantie(catalogue, g)$usage)
  # maintien de la garantie décès (spécification de B5c, § 10.2 et § 10.4) : mortalité des assurés en
  # arrêt de travail et, pour la méthode décomposée, lois des garanties liées, même hors du périmètre
  g_maintien <- intersect(.garanties_maintien_deces_plan(methodes), garanties)
  maintien_deces <- length(g_maintien) > 0L
  for (g in g_maintien) {
    for (m in intersect(.methodes_garantie(methodes, g), METHODES_MAINTIEN_DECES)) {
      exigees <- c(exigees, usages_maintien_deces(catalogue, g, m))
    }
  }
  if (length(conjoint)) exigees <- c(exigees, USAGE_MORTALITE_CONJOINT)
  surmortalite_exigee <- c(if (maintien_deces) USAGE_MORTALITE_ARRET, if (length(conjoint)) USAGE_MORTALITE_CONJOINT)
  usages_part <- unique(catalogue$transitions$usage_part[nzchar(catalogue$transitions$usage_part)])
  usages_rente <- .usages_rente_catalogue(catalogue)
  entree <- function(usage) {
    enfants <- list(identifiant = .v_chaine(), empreinte = .v_empreinte(), statut = .v_chaine(STATUTS_TABLE),
                    hors_axes = .v_chaine(HORS_AXES))
    if (usage == USAGE_SERIE_TME) {
      enfants$decalage_publication_mois <- .v_entier(1L, 2L)
      enfants$fin_fenetre_143_12 <- .v_chaine(FINS_FENETRE_143_12)
      # série TME : `refus` seul, la fenêtre de R132-3-1 et d'A132-1 ne suppose aucune valeur
      # (spécification de B2, § 2.2 et § 3.5, erratum v1.0.15)
      enfants$hors_axes <- .v_chaine("refus", paste0("seule la valeur refus est admise pour l'usage ", USAGE_SERIE_TME,
                                                     " (aucune valeur suppos\u00e9e hors de la s\u00e9rie)"))
    }
    if (usage %in% usages_part) enfants$convention_cohorte <- .v_chaine(.CONVENTIONS_COHORTE)
    etats_s <- .ETATS_SURMORTALITE[[usage]]
    if (!is.null(etats_s)) enfants$surmortalite <- .v_noeud(stats::setNames(lapply(etats_s, function(e) .v_reel(0)), etats_s))
    facultatives <- c(if (!anc_143_12) "fin_fenetre_143_12", if (!(usage %in% parts_exigees)) "convention_cohorte",
                      if (!(usage %in% surmortalite_exigee)) "surmortalite")
    noeud <- .v_noeud(enfants, setdiff(names(enfants), facultatives))
    if (!(usage %in% c(usages_rente, USAGE_MORTALITE_CONJOINT))) return(noeud)
    # usage d'une loi de rente (spécification de B4, § B.2 ; QB6), ou mortalité du conjoint survivant
    # (spécification de B6, § 5.5) : une entrée, une table par sexe
    # list(F = <entrée>, M = <entrée>), ou l'absence déclarée « aucun » si usages_tables.csv
    # l'admet pour l'usage (ADR 0014, point 14 ; M1021) ; absence non admise : plan_invalide
    function(x, chemin) {
      if (is.character(x)) {
        if (!(.scalaire(x) && identical(x, .ABSENCE_LOI))) {
          .refus_invalide(chemin, paste0("seule cha\u00eene admise : ", .ABSENCE_LOI, " (absence d\u00e9clar\u00e9e d'une loi)"))
        }
        if (!.absence_admise(catalogue, usage, garanties)) {
          .refus_invalide(chemin, paste0("absence d\u00e9clar\u00e9e (", .ABSENCE_LOI, ") non admise pour l'usage ", usage,
                                         " (usages_tables.csv, absence_admise)"))
        }
        return(x)
      }
      if (.liste_nommee(x) && length(x) == 2L && setequal(names(x), c("F", "M"))) {
        return(list(F = noeud(x[["F"]], .sous_chemin(chemin, "F")), M = noeud(x[["M"]], .sous_chemin(chemin, "M"))))
      }
      noeud(x, chemin)
    }
  }
  .v_libre(sort(unique(c(catalogue$usages_tables$usage, USAGE_SERIE_TME)), method = "radix"), unique(exigees), entree)
}

# Garanties dont un poste déclare la méthode vap_rente (`methodes` : .methodes_declarees()) :
# périmètre des exigences tirées de la méthode (ADR 0014, point 28).
.garanties_rente_plan <- function(methodes) {
  cles <- names(methodes)[methodes == .METHODE_RENTE]
  sort(unique(sub("/.*$", "", cles)), method = "radix")
}

# Garanties dont un poste déclare la méthode vap_indemnites_journalieres (`methodes` :
# .methodes_declarees()) et garanties du catalogue dont un poste l'admet (spécification de B5,
# § 5.6 ; exigences tirées de la méthode, ADR 0014, point 28).
.garanties_ij_plan <- function(methodes) {
  cles <- names(methodes)[methodes == .METHODE_IJ]
  sort(unique(sub("/.*$", "", cles)), method = "radix")
}
# Garanties dont un poste déclare une méthode de METHODES_PART de `garanties` (`methodes` :
# .methodes_declarees() ; spécification de B5e, § 4.3).
.garanties_part_plan <- function(methodes) {
  cles <- names(methodes)[methodes %in% METHODES_PART]
  sort(unique(sub("/.*$", "", cles)), method = "radix")
}
# Garanties dont un poste déclare une méthode de METHODES_MAINTIEN_DECES de `garanties` (`methodes` :
# .methodes_declarees() ; spécification de B5c, § 10.2).
.garanties_maintien_deces_plan <- function(methodes) {
  cles <- names(methodes)[methodes %in% METHODES_MAINTIEN_DECES]
  sort(unique(sub("/.*$", "", cles)), method = "radix")
}
# Garanties dont un poste déclare une méthode de METHODES_DECES_CONJOINT de `garanties` (`methodes` :
# .methodes_declarees()), et garanties du catalogue dont un poste l'admet (spécification de B6, § 6.2 ;
# exigences tirées de la méthode, ADR 0014, point 28 ; #430).
.garanties_conjoint_plan <- function(methodes) {
  sort(unique(sub("/.*$", "", names(methodes)[methodes %in% METHODES_DECES_CONJOINT])), method = "radix")
}
.garanties_conjoint_catalogue <- function(catalogue) {
  g <- catalogue$garanties$code_garantie
  g[vapply(g, function(x) length(.postes_methode(catalogue, x, METHODES_DECES_CONJOINT[1L])) > 0L, NA)]
}
# Postes des capitaux dus au second décès de la garantie `g` (spécification de B6, § 6.1 ; #431) : postes
# d'une garantie dont un poste admet une méthode de METHODES_DECES_CONJOINT, qui admettent une méthode du
# capital décès (.METHODE_CAPITAL) ; aucun pour toute autre garantie.
.postes_capital_conjoint <- function(catalogue, g) {
  if (length(.postes_methode(catalogue, g, METHODES_DECES_CONJOINT[1L])) == 0L) return(character(0))
  .postes_methode(catalogue, g, .METHODE_CAPITAL)
}
# Méthodes déclarées par les postes de la garantie `g` (`methodes` : .methodes_declarees()).
.methodes_garantie <- function(methodes, g) unique(unname(methodes[sub("/.*$", "", names(methodes)) == g]))
# Un poste du maintien de la garantie décès d'une garantie du périmètre relève de la règle de 143-12 par
# son rattachement (`postes` : postes canoniques ; maintien_sous_anc_143_12() de `garanties`, seule
# condition ; spécification de B5c, § 7.2).
.maintien_anc_plan <- function(postes, garanties) {
  any(vapply(unlist(unname(postes[intersect(names(postes), garanties)]), recursive = FALSE), maintien_sous_anc_143_12, NA))
}
# Garanties liées (lien `passage`, garantie_liee_passage() de `garanties`) des garanties du
# périmètre `garanties` dont un poste déclare la méthode passage_pondere (`methodes` :
# .methodes_declarees() ; spécification de B5e, § 5.10 et § 5.12), triées (radix), uniques.
.garanties_liees_passage_plan <- function(catalogue, garanties, methodes) {
  cles <- names(methodes)[methodes == .METHODE_PASSAGE]
  g <- intersect(sort(unique(sub("/.*$", "", cles)), method = "radix"), garanties)
  sort(unique(vapply(g, function(x) garantie_liee_passage(catalogue, x), "", USE.NAMES = FALSE)), method = "radix")
}
.garanties_ij_catalogue <- function(catalogue) {
  cp <- catalogue$postes
  admet <- vapply(seq_len(nrow(cp)), function(i) .METHODE_IJ %in% methodes_poste(cp$methodes[i], cp$poste[i], "methodes",
                                                                                cp$composantes[i])$methode, NA)
  sort(unique(cp$code_garantie[admet]), method = "radix")
}
# Garde : une garantie dont un poste admet vap_indemnites_journalieres n'admet pas vap_rente (les
# validateurs de taux, de frais et de revalorisation prennent l'une ou l'autre branche) ; sinon,
# erreur interne (incohérence du catalogue).
.controler_ij_rentes <- function(ij_cat, rentes_cat) {
  commune <- intersect(ij_cat, rentes_cat)
  if (length(commune)) {
    stop("erreur interne de provie : garantie(s) ", paste(commune, collapse = ", "),
         " \u00e0 la fois de vap_indemnites_journalieres et de vap_rente au catalogue", call. = FALSE)
  }
  invisible(NULL)
}

# Garanties du catalogue dont un poste admet la méthode vap_rente, et postes de la garantie `g`
# qui admettent la méthode `methode` (postes.csv, colonne `methodes`).
.garanties_rente_catalogue <- function(catalogue) {
  cp <- catalogue$postes
  admet <- vapply(seq_len(nrow(cp)), function(i) .METHODE_RENTE %in% methodes_poste(cp$methodes[i], cp$poste[i], "methodes",
                                                                                  cp$composantes[i])$methode, NA)
  sort(unique(cp$code_garantie[admet]), method = "radix")
}
.postes_methode <- function(catalogue, g, methode) {
  cp <- catalogue$postes
  lignes <- which(cp$code_garantie == g)
  cp$poste[lignes[vapply(lignes, function(i) methode %in% methodes_poste(cp$methodes[i], cp$poste[i], "methodes",
                                                                         cp$composantes[i])$methode, NA)]]
}

# Le flux rente_periodique de la garantie `g` lit le paramètre `parametre` (flux.csv) : exigences
# tirées du catalogue, sans nom de garantie (ADR 0014, point 28).
.flux_rente_lit <- function(catalogue, g, parametre) {
  fl <- catalogue$flux[catalogue$flux$code_garantie == g & catalogue$flux$type_flux == "rente_periodique", , drop = FALSE]
  any(unlist(lapply(fl$parametres, eclater_champ), use.names = FALSE) == parametre)
}

# Usages des lois de sortie des garanties de rente du catalogue (lois_garantie()) dont l'état payeur
# de l'arrérage est celui d'un bénéficiaire (etats.csv, individu `beneficiaire`) : seuls usages qui
# admettent une table par sexe ou l'absence déclarée. Une garantie de rente dont l'assuré est le
# bénéficiaire (rentes d'invalidité en service ; spécification de B5b, § 5.2, point 7 : pas de sexe)
# déclare ses lois par une entrée simple, comme le poste des indemnités journalières.
.usages_rente_catalogue <- function(catalogue) {
  g <- setdiff(.garanties_rente_catalogue(catalogue), .garanties_rente_assure(catalogue))
  unique(unlist(lapply(g, function(x) lois_garantie(catalogue, x)$usage)))
}

# Garanties de rente du catalogue dont un état payeur du flux rente_periodique a l'individu
# `assure` (flux.csv, etats.csv ; rentes d'invalidité en service, spécification de B5b, § 5.2,
# point 1) : exigences tirées du catalogue, sans nom de garantie (ADR 0014, point 28).
.garanties_rente_assure <- function(catalogue) {
  g <- .garanties_rente_catalogue(catalogue)
  g[vapply(g, function(x) {
    any(catalogue$etats$individu[match(etats_payeurs(catalogue, x, "rente_periodique"), catalogue$etats$etat)] %in% "assure")
  }, NA, USE.NAMES = FALSE)]
}

# Garanties du catalogue d'une famille de FAMILLES_ANC_143_12 de `garanties` (garanties.csv,
# colonne famille_garanties ; spécification de B5b, § 5.2, point 5, QB5b-10 ; #377).
.garanties_anc_143_12 <- function(catalogue) {
  catalogue$garanties$code_garantie[catalogue$garanties$famille_garanties %in% FAMILLES_ANC_143_12]
}

# Absence déclarée admise pour l'usage `usage` : colonne absence_admise de usages_tables.csv,
# vraie sur toutes les lignes de l'usage des garanties `garanties` du périmètre (toutes les lignes
# de l'usage si aucune n'est au périmètre).
.absence_admise <- function(catalogue, usage, garanties) {
  u <- catalogue$usages_tables[catalogue$usages_tables$usage == usage, , drop = FALSE]
  if (any(u$code_garantie %in% garanties)) u <- u[u$code_garantie %in% garanties, , drop = FALSE]
  nrow(u) > 0L && all(u$absence_admise)
}

# Section `taux` (B2 : taux technique retenu de P3, comptes sociaux).
# Taux des postes de rente (spécification de B4, § B.2) : taux$<g>$<poste vap_rente>$comptes_sociaux,
# double dans les bornes ou taux_tarif, exigé pour toute garantie du périmètre dont un poste
# déclare vap_rente ; taux du poste vap_indemnites_journalieres (spécification de B5, § 5.4) :
# double dans les bornes, taux_tarif refusé, exigé de même. Taux du poste du maintien de la garantie
# décès (spécification de B5c, § 7.2 ; #414), exigé avec le poste : réel dans les bornes ou taux_tarif ;
# réel seul, taux_tarif refusé, sous le rattachement qui relève de 143-12 (`anc_maintien`). Taux du poste
# des engagements en cours du capital dû au second décès (spécification de B6, § 5.6 ; #430), exigé avec le
# poste : réel dans les bornes ou taux_tarif, comme celui de ses tardifs (spécification de B6b, § 6 et § 8.4 ; #446) ;
# les autres postes de la garantie n'en ont pas, celui des dossiers à ouvrir compris, qui prend celui des engagements en
# cours (§ 6).
.v_taux <- function(catalogue, garanties, methodes, anc_maintien = FALSE) {
  exige <- "deces" %in% garanties &&
    .methode(methodes, "deces/provision_mathematique_temporaire_deces/individuel") %in% .METHODES_PROSPECTIVES
  rentes_cat <- .garanties_rente_catalogue(catalogue)
  rentes <- intersect(.garanties_rente_plan(methodes), garanties)
  ij_cat <- .garanties_ij_catalogue(catalogue)
  .controler_ij_rentes(ij_cat, rentes_cat)
  ij <- intersect(.garanties_ij_plan(methodes), garanties)
  # taux d'un poste sous la règle de 143-12 : double dans les bornes ; taux_tarif refusé (l'art.
  # 143-12 ne connaît pas de taux du tarif) ; le message nomme la cause, `sous` : méthode du poste, ou
  # rattachement déclaré pour le maintien de la garantie décès
  reel <- .v_reel(.BORNES_TAUX[1L], .BORNES_TAUX[2L])
  taux_anc <- function(methode, sous = paste0("la m\u00e9thode ", methode)) {
    function(x, chemin) {
      if (identical(x, .TAUX_TARIF)) {
        .refus_invalide(chemin, paste0(.TAUX_TARIF, " refus\u00e9 pour ", sous,
                                       " (l'art. 143-12 ne conna\u00eet pas de taux du tarif)"))
      }
      reel(x, chemin)
    }
  }
  conjoint_cat <- .garanties_conjoint_catalogue(catalogue)
  conjoint <- intersect(.garanties_conjoint_plan(methodes), garanties)
  .v_libre(intersect(c("deces", rentes_cat, ij_cat, conjoint_cat), catalogue$garanties$code_garantie),
           c(if (exige) "deces", rentes, ij, intersect(.garanties_maintien_deces_plan(methodes), garanties), conjoint), function(g) {
    if (g %in% conjoint_cat) {
      p <- c(.postes_methode(catalogue, g, METHODES_DECES_CONJOINT[1L]), .postes_methode(catalogue, g, .METHODE_TARDIFS_OUVERTURE))
      return(.v_noeud(stats::setNames(lapply(p, function(x) .v_noeud(list(comptes_sociaux = .v_taux_technique()))), p),
                      if (g %in% conjoint) p else character(0)))
    }
    if (g %in% ij_cat) {
      # taux du poste des indemnités journalières en cours (spécification de B5, § 5.4) : double
      # dans les bornes ; taux_tarif refusé (l'art. 143-12 ne connaît pas de taux du tarif)
      # taux du poste de la provision d'invalidité en attente (spécification de B5e, § 5.10) : même
      # forme, le message du refus nommant la méthode du poste
      postes_m <- lapply(c(.METHODE_IJ, .METHODE_PASSAGE), function(m) .postes_methode(catalogue, g, m))
      postes <- unlist(postes_m)
      methode_p <- rep(c(.METHODE_IJ, .METHODE_PASSAGE), lengths(postes_m))
      return(.v_noeud(stats::setNames(lapply(seq_along(postes), function(k) {
        .v_noeud(list(comptes_sociaux = taux_anc(methode_p[k])))
      }), postes), if (g %in% ij) postes else character(0)))
    }
    if (g %in% rentes_cat) {
      # taux du poste des rentes à constituer (spécification de B4b, § 4.3) et du poste des tardifs des
      # rentes (spécification de B4c, § 4.5) : même forme, exigés avec celui du poste vap_rente ;
      # garantie d'une famille de FAMILLES_ANC_143_12 (spécification de B5b, § 5.2, point 5 ; #377) :
      # double dans les bornes, taux_tarif refusé, comme le poste des indemnités journalières (le
      # message du refus nomme la méthode du poste)
      methodes_r <- c(.METHODE_RENTE, .METHODE_RECONSTITUEE, .METHODE_TARDIFS_OUVERTURE)
      postes_m <- lapply(methodes_r, function(m) .postes_methode(catalogue, g, m))
      postes <- unlist(postes_m)
      methode_p <- rep(methodes_r, lengths(postes_m))
      anc <- g %in% .garanties_anc_143_12(catalogue)
      return(.v_noeud(stats::setNames(lapply(seq_along(postes), function(k) {
        .v_noeud(list(comptes_sociaux = if (anc) taux_anc(methode_p[k]) else .v_taux_technique()))
      }), postes), if (g %in% rentes) postes else character(0)))
    }
    p_m <- .postes_methode(catalogue, g, METHODES_MAINTIEN_DECES[1L])
    m_m <- intersect(.methodes_garantie(methodes, g), METHODES_MAINTIEN_DECES)
    maintien <- lapply(stats::setNames(p_m, p_m), function(p) {
      .v_noeud(list(comptes_sociaux = if (anc_maintien) taux_anc(sous = paste("le rattachement", RATTACHEMENT_ANC_143_12)) else .v_taux_technique()))
    })
    .v_noeud(c(list(provision_mathematique_temporaire_deces = .v_noeud(list(comptes_sociaux = .v_taux_technique()))), maintien),
             c(if (exige) "provision_mathematique_temporaire_deces", if (g %in% garanties && length(m_m)) p_m))
  })
}

# Section `frais` (spécification de B2, § 2.4 ; poste des tardifs, spécification de B3b, § D.3) ;
# postes triés comme dans `postes` (§ 2.8). Poste du maintien de la garantie décès (spécification de
# B5c, § 7.4 ; #414) : une seule entrée, exigée avec le poste, selon son rattachement :
# taux_chargement_psap sous la règle de 143-12 (`anc_maintien`), taux_chargement_gestion sinon ; l'autre
# est une entrée inconnue du schéma (plan_invalide), les deux ne se cumulent jamais. Postes du capital dû
# au second décès (spécification de B6, § 5.6 ; #430), exigés avec la garantie : taux_chargement_gestion des
# engagements en cours et des dossiers à ouvrir, taux_chargement_psap des seconds décès non connus, des capitaux dus et
# des seconds décès des dossiers à ouvrir (spécification de B6b, § 6 ; #445) ; les deux pour les tardifs (#446) ; même règle.
.v_frais <- function(catalogue, garanties, methodes, anc_maintien = FALSE) {
  au_perimetre <- "deces" %in% garanties
  ind <- .methode(methodes, "deces/provision_mathematique_temporaire_deces/individuel")
  col <- .methode(methodes, "deces/provision_mathematique_temporaire_deces/collectif")
  psap <- function() .v_noeud(list(comptes_sociaux = .v_noeud(list(taux_chargement_psap = .v_reel(0)))))
  p3_exigees <- c(if (ind %in% .METHODES_PROSPECTIVES) "taux_chargement_gestion",
                  if (identical(ind, "prospective_prime_pure")) "taux_chargement_acquisition",
                  if (identical(ind, "prospective_prime_declaree") || identical(col, "prorata_cotisation")) "taux_chargement_cotisation")
  p3 <- .v_noeud(list(comptes_sociaux = .v_noeud(list(
    taux_chargement_gestion = .v_reel(0), taux_chargement_acquisition = .v_reel(0, 1),
    taux_chargement_cotisation = .v_reel(0, 1, max_exclu = TRUE)), p3_exigees)))
  enfants <- list(sinistres_declares_non_regles = psap(), capitaux_non_reclames = psap(),
                  provision_mathematique_temporaire_deces = p3, tardifs = psap())
  exigees <- if (au_perimetre) c(names(enfants), .postes_methode(catalogue, "deces", METHODES_MAINTIEN_DECES[1L])) else character(0)
  # postes de rente (spécification de B4, § B.2) : frais de gestion des termes futurs
  # (vap_rente) et chargement de gestion des termes échus non payés (termes_echus_non_payes),
  # doubles >= 0, exigés pour toute garantie du périmètre dont un poste déclare vap_rente
  rentes_cat <- .garanties_rente_catalogue(catalogue)
  rentes <- intersect(.garanties_rente_plan(methodes), garanties)
  gestion <- function() .v_noeud(list(comptes_sociaux = .v_noeud(list(taux_chargement_gestion = .v_reel(0)))))
  for (p in .postes_methode(catalogue, "deces", METHODES_MAINTIEN_DECES[1L])) enfants[[p]] <- if (anc_maintien) psap() else gestion()
  gestion_psap <- function() {
    .v_noeud(list(comptes_sociaux = .v_noeud(list(taux_chargement_gestion = .v_reel(0), taux_chargement_psap = .v_reel(0)))))
  }
  ij_cat <- .garanties_ij_catalogue(catalogue)
  .controler_ij_rentes(ij_cat, rentes_cat)
  ij <- intersect(.garanties_ij_plan(methodes), garanties)
  conjoint_cat <- .garanties_conjoint_catalogue(catalogue)
  conjoint <- intersect(.garanties_conjoint_plan(methodes), garanties)
  .v_libre(intersect(c("deces", rentes_cat, ij_cat, conjoint_cat), catalogue$garanties$code_garantie),
           c(if (au_perimetre) "deces", rentes, ij, conjoint), function(g) {
    if (g %in% conjoint_cat) {
      en_cours <- .postes_methode(catalogue, g, METHODES_DECES_CONJOINT[1L])
      a_ouvrir <- .postes_methode(catalogue, g, METHODES_OUVERTURE_CONJOINT[["famille_connue"]])
      p_tardifs <- .postes_methode(catalogue, g, .METHODE_TARDIFS_OUVERTURE)
      postes <- c(en_cours, .postes_methode(catalogue, g, METHODES_DECES_CONJOINT[2L]), .postes_capital_conjoint(catalogue, g), a_ouvrir,
                  .postes_methode(catalogue, g, METHODES_OUVERTURE_CONJOINT[["seconds_deces"]]), p_tardifs)
      return(.v_libre(postes, if (g %in% conjoint) postes else character(0),
                      function(poste) if (poste %in% p_tardifs) gestion_psap() else if (poste %in% c(en_cours, a_ouvrir)) gestion() else psap()))
    }
    if (g %in% ij_cat) {
      # poste des indemnités journalières en cours (spécification de B5, § 5.4) : frais de gestion
      # des termes futurs et chargement des termes échus non payés, l'un et l'autre exigés
      # poste de la provision d'invalidité en attente (spécification de B5e, § 5.10) : frais de
      # gestion des termes futurs seuls (aucun terme échu), exigés
      p_passage <- .postes_methode(catalogue, g, .METHODE_PASSAGE)
      postes <- c(.postes_methode(catalogue, g, .METHODE_IJ), p_passage)
      return(.v_libre(postes, if (g %in% ij) postes else character(0), function(poste) {
        if (poste %in% p_passage) gestion() else gestion_psap()
      }))
    }
    if (g %in% rentes_cat) {
      p_rente <- .postes_methode(catalogue, g, .METHODE_RENTE)
      p_echus <- .postes_methode(catalogue, g, .METHODE_ECHUS)
      # poste des rentes à constituer (spécification de B4b, § 4.3) et poste des tardifs des rentes
      # (spécification de B4c, § 4.5) : frais de gestion des termes futurs et chargement des termes
      # échus, l'un et l'autre exigés
      p_constituer <- c(.postes_methode(catalogue, g, .METHODE_RECONSTITUEE), .postes_methode(catalogue, g, .METHODE_TARDIFS_OUVERTURE))
      postes <- c(p_rente, p_echus, p_constituer)
      return(.v_libre(postes, if (g %in% rentes) postes else character(0), function(poste) {
        if (poste %in% p_rente) gestion() else if (poste %in% p_constituer) gestion_psap() else psap()
      }))
    }
    .v_libre(names(enfants), exigees, function(poste) enfants[[poste]])
  })
}

# Section `revalorisation` (spécification de B2, § 2.5 ; taux_futur exigé aussi sous
# cout_moyen_capital_reglement, spécification de B3b, § C.2).
# Revalorisation des rentes (spécification de B4, § B.2 ; QB4, M1047 ; D6, M126) :
# revalorisation$rentes$<g> : regle (palier_1er_janvier), contrat_en_cours$taux_futur et
# contrat_resilie$taux_futur (doubles dans les bornes), exigés pour toute garantie du périmètre
# dont un poste déclare vap_rente ou vap_indemnites_journalieres (spécification de B5, § 5.4).
# Revalorisation du capital avant le décès (spécification de B5c, § 6.3 ; #414) : noeud
# revalorisation$maintien_garantie_deces, de la même forme, exigé quand une garantie du périmètre
# déclare une méthode de METHODES_MAINTIEN_DECES. capital_deces est exigé aussi avec une garantie dont un
# poste déclare une méthode de METHODES_DECES_CONJOINT (revalorisation légale depuis le second décès ;
# spécification de B6, § 4 et § 6.2 ; #430), taux_futur compris si son poste des capitaux dus déclare une
# méthode de .METHODES_REGLEMENT (#431).
.v_revalorisation <- function(garanties, methodes, catalogue) {
  p1 <- .methode(methodes, "deces/sinistres_declares_non_regles")
  p2 <- .methode(methodes, "deces/capitaux_non_reclames")
  cm <- .methode(methodes, "deces/tardifs/cout_moyen")
  conjoint <- intersect(.garanties_conjoint_plan(methodes), garanties)
  exige <- "deces" %in% garanties || length(conjoint) > 0L
  m_conjoint <- unlist(lapply(conjoint, function(g) .methodes_garantie(methodes, g)))
  exigees <- c("taux_par_annee", "prorata",
               if (any(c(p1, p2, cm, m_conjoint) %in% .METHODES_REGLEMENT)) "taux_futur",
               if (identical(p2, "capital_revalorise_reglement")) "duree_sans_depot_annees")
  capital <- .v_noeud(list(taux_par_annee = .v_taux_par_annee(), prorata = .v_chaine(PRORATAS_REVALORISATION),
                           taux_futur = .v_reel(.BORNES_TAUX[1L], .BORNES_TAUX[2L]),
                           duree_sans_depot_annees = .v_entier(1L)), exigees)
  reel <- .v_reel(.BORNES_TAUX[1L], .BORNES_TAUX[2L])
  # noeud `rentes` : flux périodiques du noyau vap_rente(), indemnités journalières comprises
  # (spécification de B5, § 5.4 ; QB5-15 (a))
  # garantie liée (lien `passage`) d'une garantie dont un poste déclare passage_pondere : rente
  # fictive revalorisée selon le noeud de la garantie liée, exigé même hors du périmètre
  # (spécification de B5e, § 5.10 ; QB5e-10 (a), M1294)
  rentes <- unique(c(intersect(.garanties_rente_plan(methodes), garanties), intersect(.garanties_ij_plan(methodes), garanties),
                     .garanties_liees_passage_plan(catalogue, garanties, methodes)))
  rente <- .v_noeud(list(regle = .v_chaine(.REGLES_REVALORISATION_RENTES),
                         contrat_en_cours = .v_noeud(list(taux_futur = reel)),
                         contrat_resilie = .v_noeud(list(taux_futur = reel))))
  .controler_ij_rentes(.garanties_ij_catalogue(catalogue), .garanties_rente_catalogue(catalogue))
  connues <- sort(c(.garanties_rente_catalogue(catalogue), .garanties_ij_catalogue(catalogue)), method = "radix")
  .v_noeud(list(capital_deces = capital, rentes = .v_libre(connues, rentes, function(g) rente), maintien_garantie_deces = rente),
           c(if (exige) "capital_deces", if (length(rentes) > 0L) "rentes",
             if (length(intersect(.garanties_maintien_deces_plan(methodes), garanties))) "maintien_garantie_deces"))
}

# Section `conventions` (spécification de B2, § 2.6) : `limite_age` n'est exigée par aucune
# garantie de B2 (aucun lecteur au catalogue) ; elle est admise et canonisée ; exigée dès qu'une
# garantie dont un poste déclare vap_rente, ou une méthode de METHODES_DECES_CONJOINT, est au périmètre
# (`rente` ; fins déterministes, spécification de B4, § B.2, QB13 ; spécification de B6, § 6.2). `contrat_individuel_termine` (#368 ; spécification de B5b,
# § 4.1 et § 4.2, QB5b-8 (a)) : admise et canonisée, jamais exigée ici ; son obligation dépend
# des données (unité concernée), refus de lecture du poste qui la lit
# (.refuser_lecture_contrat_individuel()).
.v_conventions <- function(rente) {
  .v_noeud(list(
    age = .v_chaine(CONVENTIONS_AGE), instant_date = .v_chaine(INSTANTS_DATE),
    repartition_annee = .v_chaine(REPARTITIONS_ANNEE), fractionnement = .v_chaine(FRACTIONNEMENTS),
    decompte_jours = .v_chaine(DECOMPTES_JOURS),
    limite_age = .v_noeud(list(regle = .v_chaine(REGLES_LIMITE_AGE), age = .v_chaine(CONVENTIONS_LIMITE_AGE))),
    contrat_individuel_termine = .v_chaine(HYPOTHESES_CONTRAT_INDIVIDUEL_TERMINE)),
    c("age", "instant_date", "repartition_annee", "fractionnement", "decompte_jours", if (rente) "limite_age"))
}

# Contrôles croisés des postes de rente et des hypothèses (plan canonique `res` ; spécification
# de B4, § B.2) : une ligne de donnees$hypotheses déclarée pour un poste de la méthode
# termes_echus_non_payes est refusée (plan_invalide ; les deux postes lisent un seul échéancier,
# sous les hypothèses de rentes_en_service ou de `tous`, QB12) ; sous une hypothèse D03a `regle`
# de comptes_sociaux déclarée pour un poste vap_rente ou pour `tous`, le paramètre
# ecart_age_conjoint de chaque poste vap_rente du périmètre est exigé (plan_incomplet), sauf pour
# une garantie dont l'état payeur a l'individu `assure` (.garanties_rente_assure() : aucun conjoint
# lu ; l'âge déclaré age_entree_d03a y est exigé à la lecture seulement, par `engagement`,
# spécification de B5b, § 3.2, QB5b-7 (a), et § 5.2, point 7, erratum 0.1.5 ; #377) ; le
# paramètre poursuite_etudes d'un poste vap_rente est exigé (plan_incomplet) si le flux
# rente_periodique de sa garantie lit PARAMETRE_ETUDES (spécification de B4, § B.2).
.v_rentes_hypotheses <- function(res, catalogue, methodes) {
  hy <- res$donnees$hypotheses
  echus <- unique(unlist(lapply(catalogue$garanties$code_garantie, function(g) .postes_methode(catalogue, g, .METHODE_ECHUS))))
  for (h in hy) {
    if (h$poste %in% echus) {
      .refus_invalide("donnees$hypotheses", paste0(h$motif, " (", h$referentiel, ", ", h$poste, ") : hypoth\u00e8se d\u00e9clar\u00e9e ",
                                                   "pour un poste de la m\u00e9thode ", .METHODE_ECHUS, " ; les postes de rente ",
                                                   "lisent les hypoth\u00e8ses de leur poste ", .METHODE_RENTE, " ou de tous (QB12)"))
    }
  }
  rentes <- intersect(.garanties_rente_plan(methodes), res$perimetre$garanties)
  assure <- .garanties_rente_assure(catalogue)
  for (g in rentes) {
    for (p in .postes_methode(catalogue, g, .METHODE_RENTE)) {
      d03a <- any(vapply(hy, function(h) identical(h$motif, "D03a") && identical(h$referentiel, "comptes_sociaux") &&
                           identical(h$valeur, "regle") && h$poste %in% c("tous", p), NA))
      if (d03a && !(g %in% assure) && is.null(res$postes[[g]][[p]]$parametres$ecart_age_conjoint)) {
        .refus_incomplet(paste0("postes$", g, "$", p, "$parametres$ecart_age_conjoint"))
      }
      fl <- catalogue$flux[catalogue$flux$code_garantie == g & catalogue$flux$type_flux == "rente_periodique", , drop = FALSE]
      etudes <- any(unlist(lapply(fl$parametres, eclater_champ), use.names = FALSE) == PARAMETRE_ETUDES)
      if (etudes && is.null(res$postes[[g]][[p]]$parametres$poursuite_etudes)) {
        .refus_incomplet(paste0("postes$", g, "$", p, "$parametres$poursuite_etudes"))
      }
    }
    # poste des rentes à constituer (spécification de B4b, § 4.3) : ecart_age_conjoint du champ
    # famille_connue sous une hypothèse D03a `regle` de comptes_sociaux du poste ou de `tous` ;
    # poursuite_etudes de chaque champ si le flux rente_periodique lit PARAMETRE_ETUDES
    for (p in .postes_methode(catalogue, g, .METHODE_RECONSTITUEE)) {
      d03a <- any(vapply(hy, function(h) identical(h$motif, "D03a") && identical(h$referentiel, "comptes_sociaux") &&
                           identical(h$valeur, "regle") && h$poste %in% c("tous", p), NA))
      # bénéficiaire assuré (méthode sans champ, spécification de B5f, § 4.13) : aucun conjoint lu
      if (d03a && !(g %in% assure) && is.null(res$postes[[g]][[p]]$famille_connue$parametres$ecart_age_conjoint)) {
        .refus_incomplet(paste0("postes$", g, "$", p, "$famille_connue$parametres$ecart_age_conjoint"))
      }
      if (.flux_rente_lit(catalogue, g, PARAMETRE_ETUDES)) {
        for (ch in names(res$postes[[g]][[p]])) {
          if (is.null(res$postes[[g]][[p]][[ch]]$parametres$poursuite_etudes)) {
            .refus_incomplet(paste0("postes$", g, "$", p, "$", ch, "$parametres$poursuite_etudes"))
          }
        }
      }
    }
    # poste des tardifs des rentes (spécification de B4c, § 4.5) : mêmes exigences pour sa composante
    # de coût (chemin du champ famille_connue)
    for (p in .postes_methode(catalogue, g, .METHODE_TARDIFS_OUVERTURE)) {
      d03a <- any(vapply(hy, function(h) identical(h$motif, "D03a") && identical(h$referentiel, "comptes_sociaux") &&
                           identical(h$valeur, "regle") && h$poste %in% c("tous", p), NA))
      for (k in names(res$postes[[g]][[p]])) {
        x <- res$postes[[g]][[p]][[k]]
        if (!identical(x$methode, .METHODE_TARDIFS_OUVERTURE)) next
        if (d03a && is.null(x$parametres$ecart_age_conjoint)) {
          .refus_incomplet(paste0("postes$", g, "$", p, "$", k, "$parametres$ecart_age_conjoint"))
        }
        if (.flux_rente_lit(catalogue, g, PARAMETRE_ETUDES) && is.null(x$parametres$poursuite_etudes)) {
          .refus_incomplet(paste0("postes$", g, "$", p, "$", k, "$parametres$poursuite_etudes"))
        }
      }
    }
  }
  invisible(NULL)
}

# Hypothèses des postes d'une garantie dont un poste admet une méthode de METHODES_DECES_CONJOINT (spécification de B6,
# § 6.3 ; spécification de B6b, § 8.4 ; #430, #431, #445) : une hypothèse déclarée pour un poste de la garantie autre
# que celui des engagements en cours est refusée (plan_invalide ; précédent QB12), les postes lisant ses hypothèses ou
# celles de `tous` ; exception : le poste des dossiers à ouvrir porte les traitements de .MOTIFS_DOSSIER_A_OUVRIR
# (instruction absente, dossier non ouvert), et eux seuls. Le poste des tardifs (#446) lit aussi celles des engagements en
# cours ; son code est celui des tardifs d'autres garanties : une hypothèse pour ce poste n'est refusée que si aucune autre
# garantie du périmètre ne la lit.
.MOTIFS_DOSSIER_A_OUVRIR <- c("D13", "D14")
.v_conjoint_hypotheses <- function(res, catalogue) {
  postes <- function(methodes) {
    unlist(lapply(catalogue$garanties$code_garantie, function(g) lapply(methodes, function(m) .postes_methode(catalogue, g, m))))
  }
  a_ouvrir <- postes(METHODES_OUVERTURE_CONJOINT[["famille_connue"]])
  autres <- c(postes(c(METHODES_DECES_CONJOINT[-1L], METHODES_OUVERTURE_CONJOINT[["seconds_deces"]])),
              unlist(lapply(catalogue$garanties$code_garantie, function(g) .postes_capital_conjoint(catalogue, g))))
  conjoint <- intersect(.garanties_conjoint_catalogue(catalogue), res$perimetre$garanties)
  tardifs <- unlist(lapply(conjoint, function(g) .postes_methode(catalogue, g, .METHODE_TARDIFS_OUVERTURE)))
  autres <- c(autres, setdiff(tardifs, catalogue$postes$poste[catalogue$postes$code_garantie %in% setdiff(res$perimetre$garanties, conjoint)]))
  for (h in res$donnees$hypotheses) {
    if (h$poste %in% autres || (h$poste %in% a_ouvrir && !(h$motif %in% .MOTIFS_DOSSIER_A_OUVRIR))) {
      .refus_invalide("donnees$hypotheses", paste0(h$motif, " (", h$referentiel, ", ", h$poste, ") : hypoth\u00e8se d\u00e9clar\u00e9e ",
                                                   "pour un poste qui lit celles du poste de la m\u00e9thode ",
                                                   METHODES_DECES_CONJOINT[1L], " ou de tous"))
    }
  }
  invisible(NULL)
}

# Postes des garanties du périmètre du plan canonique `res` qui lisent l'âge d'un enfant (#100 ;
# spécification de B4b, § 2.1, QB4b-5 (a)) : poste ou composante dont les paramètres portent age_limite_enfant_majoration
# (reconstitution du capital : P1, P2, composante cout_moyen), et poste vap_rente, champ
# famille_connue des rentes à constituer ou composante cout_moyen des tardifs des rentes
# (vap_moyenne_ouverture, spécification de B4c, § 4.5) d'une garantie à plusieurs bénéficiaires
# (garantie_plusieurs_beneficiaires() ; flux.csv ; sans nom de garantie).
# Sous une hypothèse D03a `regle` de comptes_sociaux déclarée pour le poste ou pour `tous`,
# loi_age_enfant est exigée dans les paramètres de chacun (plan_incomplet). Les valeurs déclarées
# de loi_age_enfant, puis celles d'ecart_age_conjoint, sont égales d'un poste à l'autre (premier
# poste dans l'ordre du plan canonique ; sinon plan_invalide, précédent de
# .PARAMETRES_RECONSTITUTION). Même contrôle d'égalité pour part_securite_sociale_invalidite
# (postes invalidite_en_attente et rentes_a_constituer ; spécification de B5f, QB5f-8 (a), M1341) :
# son exigence reste à la lecture (`engagement`) ; et pour date_passage_mois et part_passage_terme
# (postes invalidite_en_attente et maintien_garantie_deces ; spécification de B5c, § 10.4) ; en dernier, pour
# probabilite_reconnaissance_iad (postes sinistres_declares_non_regles et capitaux_non_reclames ; spécification
# de B6r, § 3 ; Q-294, M1419, #434). Exception :
# l'ecart_age_conjoint d'un poste d'une méthode de METHODES_DECES_CONJOINT est propre à sa garantie (M1413 ;
# ADR 0007, point 1, annotation du 24 décembre 2026) : hors de l'égalité, qui reste exigée entre les autres.
.v_loi_age_enfant_postes <- function(res, catalogue) {
  hy <- res$donnees$hypotheses
  d03a <- function(p) {
    any(vapply(hy, function(h) identical(h$motif, "D03a") && identical(h$referentiel, "comptes_sociaux") &&
                 identical(h$valeur, "regle") && h$poste %in% c("tous", p), NA))
  }
  conjoint <- .garanties_conjoint_catalogue(catalogue)
  lit_enfant <- function(g, x) {
    if (!is.null(x$parametres$age_limite_enfant_majoration)) return(TRUE)
    if (!(identical(x$methode, .METHODE_RENTE) || identical(x$methode, .METHODE_RECONSTITUEE) ||
          identical(x$methode, .METHODE_TARDIFS_OUVERTURE))) return(FALSE)
    # tardifs du capital dû au second décès : paramètres du poste des engagements en cours, aucun flux de rente
    if (g %in% conjoint) return(FALSE)
    garantie_plusieurs_beneficiaires(catalogue, g)
  }
  # noeuds déclarés des garanties du périmètre (poste, ou composante d'un poste combiné), dans
  # l'ordre du plan canonique
  noeuds <- list()
  for (g in intersect(names(res$postes), res$perimetre$garanties)) for (p in names(res$postes[[g]])) {
    x <- res$postes[[g]][[p]]
    if (!is.null(x$methode)) {
      noeuds[[length(noeuds) + 1L]] <- list(chemin = paste0("postes$", g, "$", p), poste = p, garantie = g, x = x)
    } else for (k in names(x)) {
      noeuds[[length(noeuds) + 1L]] <- list(chemin = paste0("postes$", g, "$", p, "$", k), poste = p, garantie = g, x = x[[k]])
    }
  }
  for (nd in noeuds) {
    if (lit_enfant(nd$garantie, nd$x) && d03a(nd$poste) && is.null(nd$x$parametres$loi_age_enfant)) {
      .refus_incomplet(paste0(nd$chemin, "$parametres$loi_age_enfant"))
    }
  }
  # valeurs déclarées : paramètre du noeud, ou de la structure familiale par défaut du champ
  # famille_inconnue des rentes à constituer (une hypothèse du plan, Q-190 (a) ; spécification de
  # B4b, § 4.3 et § 4.5) ; décision citée par le refus, par paramètre
  egaux <- c(loi_age_enfant = "QB4b-5", ecart_age_conjoint = "QB4b-5", part_securite_sociale_invalidite = "QB5f-8",
             date_passage_mois = "sp\u00e9cification de B5c, \u00a7 10.4",
             part_passage_terme = "sp\u00e9cification de B5c, \u00a7 10.4",
             probabilite_reconnaissance_iad = "Q-294")
  for (n in names(egaux)) {
    premier <- NULL
    valeur <- function(nd) {
      if (!is.null(nd$x$parametres[[n]])) return(list(v = nd$x$parametres[[n]], chemin = paste0(nd$chemin, "$parametres$", n)))
      v <- nd$x$parametres$structure_familiale[[n]]
      if (is.null(v)) NULL else list(v = v, chemin = paste0(nd$chemin, "$parametres$structure_familiale$", n))
    }
    for (nd in noeuds) {
      if (n == "ecart_age_conjoint" && isTRUE(nd$x$methode %in% METHODES_DECES_CONJOINT)) next
      v <- valeur(nd)
      if (is.null(v)) next
      if (is.null(premier)) { premier <- v; next }
      if (!identical(v$v, premier$v)) {
        .refus_invalide(v$chemin, paste0("valeur diff\u00e9rente de celle de ", premier$chemin, " (", egaux[[n]], ")"))
      }
    }
  }
  invisible(NULL)
}

# Sous-schéma `donnees` (ADR 0010, point 17), validé par la fonction de `donnees` qui le lit
# (lire_declarations()), sans en changer la forme ; un seuil inconnu est une entrée inconnue
# du schéma (spécification de B2, § 2.3). Canonisation : rubriques dans l'ordre de
# RUBRIQUES_DECLARATIONS ; `exclusions` et `hypotheses` en liste de listes nommées (noms
# "1", "2"...), lignes triées par leurs colonnes ; seuils triés par nom, valeurs entières.
# Poste d'une hypothèse (spécification de B2, erratum v1.0.24, § 2.3, #192) : contrôlé ici,
# après lire_declarations() et tous les refus des seuils (seuil inconnu, seuil au-delà des
# entiers de R), qui gardent leur premier refus (.v_postes_hypotheses()), jamais par
# controler_base() ni vue_a_date().
.v_donnees <- function(dico, catalogue) {
  function(x, chemin) {
    if (!.liste_nommee(x)) .refus_invalide(chemin, "liste nomm\u00e9e attendue (sous-sch\u00e9ma donnees)")
    lu <- tryCatch(lire_declarations(x, dico), refus_provie = function(e) {
      refuser(paste0("plan : ", chemin, " : ", sub("^controler_base\\(\\) : ", "", conditionMessage(e))),
              e$motif, module = "plan", attendu = chemin)
    })
    seuils_connus <- c(SEUIL_DELAI_D03G, SEUILS_AGE_D02C, SEUIL_MOIS_D07B, SEUIL_MOIS_D03D)
    if (!is.null(x[["seuils"]])) {
      inconnus <- setdiff(names(x[["seuils"]]), seuils_connus)
      if (length(inconnus) > 0L) .refus_invalide(.sous_chemin(.sous_chemin(chemin, "seuils"), inconnus[1L]), "entr\u00e9e inconnue du sch\u00e9ma")
    }
    res <- list()
    for (r in RUBRIQUES_DECLARATIONS[RUBRIQUES_DECLARATIONS %in% names(x)]) {
      res[[r]] <- switch(r,
        exclusions = .lignes_canoniques(lu$exclusions),
        hypotheses = .lignes_canoniques(lu$hypotheses),
        seuils = .seuils_canoniques(x[["seuils"]], .sous_chemin(chemin, "seuils")),
        evaluations_gestion = list(diagnostics = x[["evaluations_gestion"]][["diagnostics"]]))
    }
    .v_postes_hypotheses(lu$hypotheses, dico, catalogue, .sous_chemin(chemin, "hypotheses"))
    if (length(res) == 0L) list() else res
  }
}

# Poste d'une ligne de `hypotheses` (spécification de B2, erratum v1.0.24, § 2.3, #192 ;
# V9 (c1)) : `tous`, ou un poste du catalogue (postes.csv, toute garantie) qui lit au moins
# une table du motif (defauts.csv, colonne `tables`) : colonnes_lues() non vide pour l'un de
# ses couples (garantie, poste) et l'une de ces tables (seule dérivation de « ce qu'un poste lit
# dans une table », #112) ; un poste hors du périmètre du plan est admis. Sinon plan_invalide,
# qui nomme le motif, le référentiel, le poste et les postes admis. `hy` : data.frame rendu par
# lire_declarations() (motifs déjà contrôlés, sous-cas lettrés compris).
.v_postes_hypotheses <- function(hy, dico, catalogue, chemin) {
  cp <- catalogue$postes
  postes <- unique(cp$poste)
  parties <- parties_ligne()
  for (i in seq_len(nrow(hy))) {
    if (identical(hy$poste[i], "tous")) next
    tables <- eclater_champ(dico$defauts$tables[match(hy$motif[i], dico$defauts$code)])
    lit <- vapply(seq_len(nrow(cp)), function(j) {
      any(vapply(tables, function(t) length(colonnes_lues(catalogue, cp$code_garantie[j], cp$poste[j], t, parties)) > 0L, NA))
    }, NA)
    admis <- postes[postes %in% cp$poste[lit]]
    if (!(hy$poste[i] %in% admis)) {
      .refus_invalide(chemin, paste0(hy$motif[i], " (", hy$referentiel[i], ", ", hy$poste[i],
                                     ") : poste inconnu du catalogue ou qui ne lit aucune table du motif (",
                                     paste(tables, collapse = ", "), ") ; postes admis : ",
                                     paste(c("tous", admis), collapse = ", ")))
    }
  }
  invisible(NULL)
}

.lignes_canoniques <- function(df) {
  if (nrow(df) == 0L) return(list())
  df <- df[do.call(order, c(unname(as.list(df)), list(method = "radix"))), , drop = FALSE]
  lignes <- lapply(seq_len(nrow(df)), function(i) {
    stats::setNames(lapply(names(df), function(n) df[[n]][i]), names(df))
  })
  names(lignes) <- as.character(seq_along(lignes))
  lignes
}

# Seuils canoniques : noms triés à deux niveaux, valeurs en integer ; un seuil à un niveau
# (d07b_mois, d03d_mois : nombre) reste un nombre ; un seuil au-delà des entiers de R
# (.Machine$integer.max) est refusé (as.integer() rendrait NA en silence).
.seuils_canoniques <- function(seuils, chemin) {
  if (length(seuils) == 0L) return(list())
  noms <- sort(names(seuils), method = "radix")
  stats::setNames(lapply(noms, function(n) {
    s <- seuils[[n]]
    if (!is.list(s)) {
      if (abs(s) > .Machine$integer.max) .refus_invalide(.sous_chemin(chemin, n), "seuil au-del\u00e0 des entiers de R (.Machine$integer.max)")
      return(as.integer(s))
    }
    if (length(s) == 0L) return(list())
    cles <- sort(names(s), method = "radix")
    stats::setNames(lapply(cles, function(k) {
      if (abs(s[[k]]) > .Machine$integer.max) {
        .refus_invalide(.sous_chemin(.sous_chemin(chemin, n), k), "seuil au-del\u00e0 des entiers de R (.Machine$integer.max)")
      }
      as.integer(s[[k]])
    }), cles)
  }), noms)
}

.v_echeanciers <- function() {
  function(x, chemin) {
    if (!(is.character(x) && is.null(attributes(x)) && length(x) >= 1L && !anyNA(x) && all(nzchar(x)))) {
      .refus_invalide(chemin, "tous, aucun, ou vecteur non vide d'identifiants attendu")
    }
    if (length(x) > 1L && any(x %in% c("tous", "aucun"))) {
      .refus_invalide(chemin, "tous et aucun ne se m\u00ealent pas \u00e0 des identifiants")
    }
    if (anyDuplicated(x)) .refus_invalide(chemin, paste0("identifiant en double (", x[duplicated(x)][1L], ")"))
    sort(x, method = "radix")
  }
}

# Section `liens` (ADR 0010, point 17, annotation du 6 décembre 2026 ; Q-191 (a), M1127 ;
# spécification de B4b, § 4.3) : liens$<garantie>$<garantie_liee>$<lien>, une entrée par ligne de
# liens.csv. Deux formes fixées. Le lien ouverture_rente : taux_ouverture$comptes_sociaux, nombre
# moyen de rentes de la garantie ouvertes par décès couvert : réel dans [0 ; 1] (probabilité) pour
# une garantie qui n'a pas plusieurs bénéficiaires (garantie_plusieurs_beneficiaires() ; un seul
# bénéficiaire), réel >= 0 sinon (plusieurs enfants ; exigence tirée du catalogue, sans nom de
# garantie). Exigée dès que la garantie de la ligne est au périmètre, même sans la garantie liée ;
# de même le lien double_effet, qui porte probabilite_ouverture$comptes_sociaux (.v_probabilite_ouverture() ;
# spécification de B6b, § 4.2 ; #445) et l'entrée facultative `iad` (.v_iad_conjoint()) ; une autre ligne de liens.csv
# (passage, maintien_garantie_deces) l'est quand les deux garanties sont au périmètre, sans forme fixée (list()).
# Entrée exigée absente : refus lien_non_declare (premier lien
# manquant dans l'ordre du catalogue) ; entrée inconnue ou mal formée : plan_invalide. Entrées
# canonisées triées (clés libres). Lien des taux d'ouverture : LIEN_OUVERTURE_RENTE (`garanties`,
# seule constante du lien ; spécification de B4c, § 3.4 ; Q-201 (a), M1156).
.v_liens <- function(catalogue, garanties) {
  l <- catalogue$liens
  requis <- l$garantie %in% garanties & (l$lien %in% c(LIEN_OUVERTURE_RENTE, LIEN_DOUBLE_EFFET) | l$garantie_liee %in% garanties)
  taux <- function(g) {
    reel <- if (garantie_plusieurs_beneficiaires(catalogue, g)) .v_reel(0) else .v_reel(0, 1)
    .v_noeud(list(taux_ouverture = .v_noeud(list(comptes_sociaux = reel))))
  }
  lien <- function(i) {
    if (l$lien[i] == LIEN_OUVERTURE_RENTE) return(taux(l$garantie[i]))
    if (l$lien[i] == LIEN_DOUBLE_EFFET) {
      return(.v_noeud(list(probabilite_ouverture = .v_noeud(list(comptes_sociaux = .v_probabilite_ouverture)), iad = .v_iad_conjoint),
                      "probabilite_ouverture"))
    }
    .v_vide(paste0("forme du lien ", l$lien[i], " non fix\u00e9e"))
  }
  function(x, chemin) {
    manquant <- which(requis & !vapply(seq_len(nrow(l)), function(i) {
      .liste_nommee(x) && .liste_nommee(x[[l$garantie[i]]]) && .liste_nommee(x[[l$garantie[i]]][[l$garantie_liee[i]]]) &&
        !is.null(x[[l$garantie[i]]][[l$garantie_liee[i]]][[l$lien[i]]])
    }, NA))
    if (length(manquant) > 0L) {
      refuser(paste0("plan : liens : lien du catalogue non d\u00e9clar\u00e9 (", l$garantie[manquant[1L]], " -> ",
                     l$garantie_liee[manquant[1L]], ", ", l$lien[manquant[1L]], ")"),
              "lien_non_declare", module = "plan", nombre = length(manquant))
    }
    .v_libre(sort(unique(l$garantie), method = "radix"), character(0), function(g) {
      lg <- which(l$garantie == g)
      .v_libre(sort(unique(l$garantie_liee[lg]), method = "radix"), character(0), function(gl) {
        k <- lg[l$garantie_liee[lg] == gl]
        .v_noeud(stats::setNames(lapply(k, lien), l$lien[k]), character(0))
      })
    })(x, chemin)
  }
}

# Probabilité d'ouverture d'un dossier double effet par un décès couvert (spécification de B6b, § 4.2 ; M1450 ; #445),
# selon l'âge et le sexe de l'assuré décédé : list(age_min : premier âge de chaque tranche, entiers croissants, le
# premier 0 ; F, M : réels de [0 ; 1], un par tranche). Taux global : age_min 0, F et M égaux.
.v_probabilite_ouverture <- function(x, chemin) {
  vecteur <- function(v) is.atomic(v) && is.null(attributes(v)) && length(v) >= 1L && !anyNA(v)
  probabilites <- function(v, ch) {
    if (!(vecteur(v) && is.double(v) && all(is.finite(v)) && all(v >= 0 & v <= 1))) {
      .refus_invalide(ch, "vecteur de r\u00e9els (double) de [0 ; 1] non vide attendu")
    }
    v
  }
  x <- .v_noeud(list(age_min = function(v, ch) {
    if (!(vecteur(v) && (is.integer(v) || is.double(v)) && all(is.finite(v)) && all(v == trunc(v)) && v[1L] == 0 && all(diff(v) > 0) &&
          all(v <= .Machine$integer.max))) {
      .refus_invalide(ch, "entiers croissants, le premier 0, attendus")
    }
    as.integer(v)
  }, F = probabilites, M = probabilites))(x, chemin)
  for (s in c("F", "M")) {
    if (length(x[[s]]) != length(x$age_min)) .refus_invalide(.sous_chemin(chemin, s), "longueur diff\u00e9rente de celle de age_min")
  }
  x
}

# Entrée `iad` du lien double_effet (spécification de B6b, § 5.2 ; M1448 ; #443) : effet d'une invalidité absolue et
# définitive, un code de EFFETS_IAD, et probabilité de reconnaissance, par référentiel, réel de [0 ; 1], exigée sous
# `ouvre`, contrôlée et sans effet sous `n_ouvre_pas`. Facultative ici : `engagement` l'exige à la lecture, si
# la vue porte une IAD couverte (ADR 0007, point 1, annotation du 26 décembre 2026).
.v_iad_conjoint <- function(x, chemin) {
  ouvre <- .liste_nommee(x) && identical(x[["effet"]], EFFETS_IAD[1L])
  .v_noeud(list(effet = .v_chaine(EFFETS_IAD), probabilite_reconnaissance = .v_noeud(list(comptes_sociaux = .v_reel(0, 1)))),
           c("effet", if (ouvre) "probabilite_reconnaissance"))(x, chemin)
}

# Probabilité de reconnaissance d'une IAD, grandeur unique d'un plan (spécification de B6b, § 5.2 ; #443) : sous
# `ouvre`, celle du lien double_effet égale le paramètre probabilite_reconnaissance_iad de tout poste de la
# garantie liée au périmètre qui le porte ; sinon plan_invalide. `valeurs` réunit chaque déclaration sous son
# chemin : un lecteur de plus y ajoute la sienne, sans autre contrôle. L'égalité entre les postes de la garantie
# liée est contrôlée avant, par .v_loi_age_enfant_postes() (#434).
.v_reconnaissance_iad <- function(res, catalogue) {
  l <- catalogue$liens[catalogue$liens$lien == LIEN_DOUBLE_EFFET & catalogue$liens$garantie %in% res$perimetre$garanties, , drop = FALSE]
  for (i in seq_len(nrow(l))) {
    x <- effet_iad_conjoint(catalogue, res, l$garantie[i], "comptes_sociaux")
    if (is.null(x) || x$effet != EFFETS_IAD[1L]) next
    liee <- if (l$garantie_liee[i] %in% res$perimetre$garanties) l$garantie_liee[i]
    valeurs <- unlist(lapply(liee, function(g) {
      v <- lapply(res$postes[[g]], function(p) p$parametres$probabilite_reconnaissance_iad)
      names(v) <- paste0("postes$", g, "$", names(v), "$parametres$probabilite_reconnaissance_iad")
      unlist(v)
    }))
    autre <- names(valeurs)[valeurs != x$probabilite]
    if (length(autre)) {
      .refus_invalide(paste0(chemin_iad_conjoint(catalogue, l$garantie[i]), "$probabilite_reconnaissance$comptes_sociaux"),
                      paste0("valeur diff\u00e9rente de celle de ", autre[1L]))
    }
  }
  invisible(NULL)
}

# --- Fonctions du plan -------------------------------------------------------------------

# Valide le plan (règle d'exigence, sans valeur par défaut) et le rend, inchangé, avec la
# classe plan_calcul ; refus plan_incomplet (le message nomme le chemin manquant) ou
# plan_invalide.
valider_plan <- function(plan) {
  .canoniser(plan, catalogue_garanties(), dictionnaire())
  if (is.null(attr(plan, "class"))) class(plan) <- "plan_calcul"
  plan
}

# Rend le plan sous forme canonique (après validation) : sections dans l'ordre du point 17,
# clés fixes dans l'ordre du schéma, clés libres et vecteurs-ensembles triés (sort radix),
# types canoniques ; classe plan_calcul. Deux plans de même sens donnent le même objet.
canoniser_plan <- function(plan) {
  structure(.canoniser(plan, catalogue_garanties(), dictionnaire()), class = "plan_calcul")
}

# Octets du plan canonique (ecrire_liste()) ; le fichier est écrit par l'appelant.
ecrire_plan <- function(plan) {
  ecrire_liste(unclass(canoniser_plan(plan)))
}

# Relit des octets écrits par ecrire_plan(), sans évaluation et sans valider (la validation
# est celle de calculer_provisions()) ; rend un objet de classe plan_calcul.
lire_plan <- function(octets) {
  structure(lire_liste(octets), class = "plan_calcul")
}

# Décomptes du plan (aucune somme).
format.plan_calcul <- function(x, ...) {
  p <- unclass(x)
  texte <- function(v) if (is.null(v) || length(v) == 0L) "aucun" else paste(as.character(v), collapse = ", ")
  methodes <- tryCatch(.methodes_declarees(p$postes), error = function(e) character(0))
  c(paste0("plan de calcul (version ", texte(p$version_plan), ", arr\u00eat\u00e9 ",
           if (inherits(p$arrete, "Date")) format(p$arrete) else "non renseign\u00e9", ")"),
    paste0("  garanties : ", texte(p$perimetre$garanties), " ; r\u00e9f\u00e9rentiels : ", texte(p$perimetre$referentiels),
           " ; segmentations : ", length(p$perimetre$segmentations)),
    paste0("  tables par usage : ", length(p$tables), " (", texte(names(p$tables)), ")"),
    paste0("  m\u00e9thodes d\u00e9clar\u00e9es : ", length(methodes), if (length(methodes) > 0L)
      paste0(" (", paste(paste0(names(methodes), " = ", methodes), collapse = " ; "), ")") else ""),
    paste0("  graine : ", texte(p$graine)))
}

print.plan_calcul <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}

# --- Fiche de calcul ---------------------------------------------------------------------

# Empreinte de chaque table de la base (ADR 0010, point 22 ; spécification de B2, § 2.8) :
# MD5 de l'écriture en octets (ecrire_valeurs(forme = "octets")) du nombre de lignes, puis,
# pour chaque colonne (colonnes du dictionnaire dans son ordre, puis les autres triées), de
# son nom et de ses valeurs, les lignes triées par clé primaire (sort radix, stable).
# Liste nommée, tables dans l'ordre du dictionnaire puis les autres triées.
.empreintes_base <- function(donnees, dico) {
  if (!.liste_nommee(donnees) || !all(vapply(donnees, is.data.frame, NA))) {
    refuser("fiche de calcul : `donnees` doit \u00eatre une liste nomm\u00e9e de data.frame", "liste_invalide", module = "plan")
  }
  noms <- as.character(names(donnees))
  ordre <- c(dico$tables$table[dico$tables$table %in% noms],
             sort(setdiff(noms, dico$tables$table), method = "radix"))
  res <- lapply(ordre, function(t) {
    df <- donnees[[t]]
    col_dico <- dico$colonnes$colonne[dico$colonnes$table == t]
    colonnes <- c(col_dico[col_dico %in% names(df)], sort(setdiff(names(df), col_dico), method = "radix"))
    cle <- eclater_champ(dico$tables$cle_primaire[match(t, dico$tables$table)])
    cle <- cle[cle %in% names(df)]
    if (length(cle) > 0L && nrow(df) > 1L) {
      df <- df[do.call(order, c(unname(lapply(cle, function(k) unclass(df[[k]]))), list(method = "radix"))), , drop = FALSE]
    }
    octets <- c(list(ecrire_valeurs(as.integer(nrow(df)), "octets")),
                unlist(lapply(colonnes, function(k) {
                  list(ecrire_valeurs(k, "octets"), ecrire_valeurs(unname(df[[k]]), "octets"))
                }), recursive = FALSE))
    empreinte(do.call(c, octets))
  })
  if (length(res) == 0L) return(list())
  stats::setNames(res, ordre)
}

# data.frame <-> liste de colonnes (forme sérialisable par ecrire_liste()). La relecture
# construit des noms de lignes automatiques : un data.frame passé par .df_canonique() est
# identique à sa relecture.
.df_vers_liste <- function(df) {
  if (ncol(df) == 0L) return(list())
  stats::setNames(lapply(names(df), function(n) df[[n]]), names(df))
}

.liste_vers_df <- function(l) {
  n <- if (length(l) == 0L) 0L else length(l[[1L]])
  structure(l, class = "data.frame", row.names = .set_row_names(n))
}

.df_canonique <- function(df, nom, colonnes = NULL) {
  refus <- function(raison) {
    refuser(paste0("fiche de calcul : parametres_retenus$", nom, " : ", raison), "liste_invalide", module = "plan")
  }
  if (!is.data.frame(df) || ncol(df) == 0L) refus("data.frame d'au moins une colonne attendu")
  if (anyNA(names(df)) || any(!nzchar(names(df))) || anyDuplicated(names(df))) refus("noms de colonnes renseign\u00e9s et distincts attendus")
  if (!is.null(colonnes) && !identical(names(df), colonnes)) refus(paste0("colonnes attendues : ", paste(colonnes, collapse = ", ")))
  simple <- vapply(df, function(v) {
    (is.logical(v) || is.integer(v) || is.double(v) || is.character(v)) &&
      (is.null(attributes(v)) || (identical(attributes(v), list(class = "Date")) && is.double(v)))
  }, NA)
  if (!all(simple)) refus("colonnes atomiques simples attendues (logical, integer, double, character, Date)")
  .liste_vers_df(.df_vers_liste(df))
}

# Construit la fiche de calcul (ADR 0007, point 3 ; ADR 0010, points 6 et 10 ; spécification
# de B2, § 2.8). `plan` : plan valide (canonisé ici) ; `donnees` : base reçue ;
# `parametres_retenus` : liste nommée des sept data.frame de PARAMETRES_RETENUS ; `tables` :
# tables reçues, nommées par identifiant (empreinte lue dans x$origine$empreinte) ;
# `provenance` : argument de calculer_provisions(), repris tel quel (NULL ou liste nommée
# sérialisable). Les empreintes du résultat et du code sont remplies en (4) : NA ici.
construire_fiche <- function(plan, donnees, parametres_retenus, tables = list(), provenance = NULL) {
  dico <- dictionnaire()
  plan <- canoniser_plan(plan)
  if (!.liste_nommee(parametres_retenus) || !identical(names(parametres_retenus), PARAMETRES_RETENUS)) {
    refuser(paste0("fiche de calcul : parametres_retenus doit porter, dans cet ordre : ",
                   paste(PARAMETRES_RETENUS, collapse = ", ")), "liste_invalide", module = "plan")
  }
  pr <- stats::setNames(lapply(PARAMETRES_RETENUS, function(n) {
    .df_canonique(parametres_retenus[[n]], n,
                  switch(n, postes = COLONNES_POSTES_RETENUS, tables = COLONNES_TABLES_RETENUES, NULL))
  }), PARAMETRES_RETENUS)
  if (!.liste_nommee(tables)) {
    refuser("fiche de calcul : `tables` doit \u00eatre une liste nomm\u00e9e par identifiant", "liste_invalide", module = "plan")
  }
  ids <- sort(as.character(names(tables)), method = "radix")
  empreintes_tables <- lapply(ids, function(id) {
    e <- .empreinte_table(tables[[id]])
    if (!(is.character(e) && .scalaire(e) && grepl("^[0-9a-f]{32}$", e))) {
      refuser(paste0("fiche de calcul : table ", id, " sans empreinte (origine$empreinte)"), "liste_invalide",
              module = "plan", usage = id)
    }
    e
  })
  if (!is.null(provenance)) ecrire_liste(provenance)   # refus liste_invalide si non sérialisable
  fiche <- list(
    plan = plan,
    parametres_retenus = pr,
    empreintes = list(
      donnees = .empreintes_base(donnees, dico),
      fichiers = provenance,
      tables = if (length(ids) == 0L) list() else stats::setNames(empreintes_tables, ids),
      resultat = NA_character_,
      code = NA_character_,
      representation = REPRESENTATION_CANONIQUE),
    versions = .versions_courantes(dico),
    plateforme = decrire_plateforme(),
    graine = list(valeur = plan$graine, generateur = .GENERATEUR_GRAINE))
  structure(fiche, class = "fiche_calcul")
}

# Empreinte de l'original d'une table reçue (table_provie : x$origine$empreinte, ADR 0010,
# point 15) ; NA si l'objet n'en porte pas.
.empreinte_table <- function(x) {
  e <- if (is.list(x) && is.list(x[["origine"]])) x[["origine"]][["empreinte"]] else NULL
  if (is.character(e) && length(e) == 1L) e else NA_character_
}

.versions_courantes <- function(dico) {
  list(r = paste(R.version$major, R.version$minor, sep = "."),
       provie = as.character(utils::packageVersion("provie")),
       fiche = VERSION_FICHE,
       dictionnaire = dico$version)
}

# Octets de la fiche (ecrire_liste()) ; le fichier est écrit par l'appelant.
ecrire_fiche <- function(fiche) {
  if (!inherits(fiche, "fiche_calcul") || !identical(names(fiche), CHAMPS_FICHE)) {
    refuser(paste0("ecrire_fiche() : objet fiche_calcul attendu (champs ", paste(CHAMPS_FICHE, collapse = ", "), ")"),
            "liste_invalide", module = "plan")
  }
  x <- unclass(fiche)
  x$plan <- unclass(x$plan)
  x$parametres_retenus <- lapply(x$parametres_retenus, .df_vers_liste)
  ecrire_liste(x)
}

# Relit des octets écrits par ecrire_fiche(), sans évaluation ; rend un objet fiche_calcul
# (plan de classe plan_calcul, paramètres retenus en data.frame). La version de la fiche est
# contrôlée par le rejeu (version_discordante), pas ici.
lire_fiche <- function(octets) {
  x <- lire_liste(octets)
  if (!identical(names(x), CHAMPS_FICHE) || !.liste_nommee(x$plan) || !.liste_nommee(x$parametres_retenus) ||
      !identical(names(x$parametres_retenus), PARAMETRES_RETENUS) ||
      !all(vapply(x$parametres_retenus, function(l) is.list(l) && length(l) > 0L &&
                    length(unique(lengths(l))) == 1L, NA))) {
    refuser(paste0("lire_fiche() : la liste lue n'a pas la forme d'une fiche de calcul (",
                   paste(CHAMPS_FICHE, collapse = ", "), ")"), "liste_invalide", module = "plan")
  }
  x$plan <- structure(x$plan, class = "plan_calcul")
  x$parametres_retenus <- lapply(x$parametres_retenus, .liste_vers_df)
  structure(x, class = "fiche_calcul")
}

# Décomptes de la fiche (aucune somme).
format.fiche_calcul <- function(x, ...) {
  f <- unclass(x)
  v <- f$versions
  c(paste0("fiche de calcul (version ", v$fiche, ") : R ", v$r, ", provie ", v$provie, ", dictionnaire ", v$dictionnaire),
    paste0("  plan : arr\u00eat\u00e9 ", if (inherits(f$plan$arrete, "Date")) format(f$plan$arrete) else "non renseign\u00e9",
           ", graine ", paste(f$graine$valeur, collapse = ", ")),
    paste0("  param\u00e8tres retenus : ", paste(paste0(names(f$parametres_retenus), " ",
                                                    vapply(f$parametres_retenus, nrow, 0L)), collapse = ", ")),
    paste0("  empreintes : ", length(f$empreintes$donnees), " table(s) de la base, ", length(f$empreintes$tables),
           " table(s) re\u00e7ue(s)"),
    paste0("  plateforme : ", f$plateforme$plateforme))
}

print.fiche_calcul <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}

# Contrôles d'entrée du rejeu (ADR 0007, point 6 ; spécification de B2, § 2.1), dans cet
# ordre : version de la fiche (refus version_discordante) ; versions de R et de provie
# (signalées, sans refus) ; empreintes des données reçues (refus empreinte_discordante, à la
# première table discordante dans l'ordre du dictionnaire, table manquante ou en trop
# comprise) ; empreintes des tables (refus table_absente, empreinte_discordante). Rend
# list(signalements = data.frame(grandeur, fiche, courant)). Sans point : lue par
# `calculer_provisions` (rejouer_fiche()) ; non exportée.
controler_rejeu <- function(fiche, donnees, tables = list()) {
  if (!inherits(fiche, "fiche_calcul") || !identical(names(fiche), CHAMPS_FICHE)) {
    refuser("rejeu : objet fiche_calcul attendu", "liste_invalide", module = "plan")
  }
  dico <- dictionnaire()
  v <- fiche$versions
  if (!identical(v$fiche, VERSION_FICHE)) {
    refuser(paste0("rejeu : version de fiche ", paste(v$fiche, collapse = ", "), " ; version attendue : ", VERSION_FICHE),
            "version_discordante", module = "plan", attendu = as.character(VERSION_FICHE),
            recu = paste(v$fiche, collapse = ", "))
  }
  courantes <- .versions_courantes(dico)
  grandeurs <- c("r", "provie")
  differentes <- grandeurs[!vapply(grandeurs, function(g) identical(v[[g]], courantes[[g]]), NA)]
  signalements <- data.frame(grandeur = differentes,
                             fiche = vapply(differentes, function(g) paste(v[[g]], collapse = ", "), "", USE.NAMES = FALSE),
                             courant = vapply(differentes, function(g) courantes[[g]], "", USE.NAMES = FALSE),
                             stringsAsFactors = FALSE)
  attendues <- fiche$empreintes$donnees
  recues <- .empreintes_base(donnees, dico)
  noms <- as.character(union(names(attendues), names(recues)))
  noms <- c(dico$tables$table[dico$tables$table %in% noms], sort(setdiff(noms, dico$tables$table), method = "radix"))
  for (t in noms) {
    a <- if (t %in% names(attendues)) attendues[[t]] else NA_character_
    r <- if (t %in% names(recues)) recues[[t]] else NA_character_
    if (!identical(a, r)) {
      refuser(paste0("rejeu : empreinte de la table ", t, " de la base diff\u00e9rente de celle de la fiche",
                     if (is.na(a)) " (table absente de la fiche)" else if (is.na(r)) " (table absente des donn\u00e9es)" else ""),
              "empreinte_discordante", module = "plan", table = t, attendu = a, recu = r)
    }
  }
  for (id in names(fiche$empreintes$tables)) {
    if (is.null(tables[[id]])) {
      refuser(paste0("rejeu : table ", id, " de la fiche non re\u00e7ue"), "table_absente", module = "plan", usage = id)
    }
    e <- .empreinte_table(tables[[id]])
    if (!identical(e, fiche$empreintes$tables[[id]])) {
      refuser(paste0("rejeu : empreinte de la table ", id, " diff\u00e9rente de celle de la fiche"), "empreinte_discordante",
              module = "plan", usage = id, attendu = fiche$empreintes$tables[[id]],
              recu = if (is.character(e) && length(e) == 1L) e else NA_character_)
    }
  }
  list(signalements = signalements)
}
