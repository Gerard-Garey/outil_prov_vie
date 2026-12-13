# Module `tables` (ADR 0009 ; ADR 0010, points 1, 13 et 15 ; spécification de B2,
# docs/specifications/b2-capital-deces-v1.md, § 3) : formats des tables en entrée,
# représentation commune `table_provie` et son accès unique probabilite(), conversions
# nommées depuis les formats natifs, résolution des tables par usage avec contrôle
# d'empreinte, indicateurs réglementaires R132_3_1 et A132_1 sur la série TME ; formats natifs
# des lois de l'ANC (articles 600-3 et 600-4, en import seulement ; spécification de B5,
# docs/specifications/b5-arret-de-travail-v1.md, § 2 ; #343) et contrôle de cohérence de la loi
# de passage face à la loi de maintien (M1194).
# Aucune table n'est embarquée en B2 (décision du mainteneur du 10 novembre 2026, § 3.1) :
# charger_table() n'existe pas encore, les tables arrivent par lecture::lire_table() ou
# construites en mémoire par construire_table().
# N'appelle que le module `outils` (graphe du point 1). Ne parle pas (point 12), hors des
# méthodes print.* et format.*. Code ASCII hors commentaires (M112).
# Convention de ce fichier : une fonction dont le nom commence par un point est un
# auxiliaire du module ; la concordance documentation <-> code ne recense que les autres.

# --- Constantes ------------------------------------------------------------------

# Statuts d'une table (ADR 0010, point 15, et annotation de la spécification de B2, § 3.3 :
# `fictive` pour une table de test, qui ne se présente jamais comme une table d'expérience)
# et comportements hors des axes (déclaration du plan, sans défaut) ; lus aussi par `plan`.
STATUTS_TABLE <- c("homologuee", "certifiee", "experience", "loi_anc", "fictive")
HORS_AXES <- c("refus", "derniere_valeur")
# Colonnes d'une ligne d'indicateur (ADR 0010, point 6, champ `indicateurs`), dans cet ordre.
COLONNES_INDICATEURS <- c("regle", "poste", "garantie", "valeur_regle", "valeur_retenue", "depassement",
                          "detail")
# Colonnes des lignes de fiche$parametres_retenus$tables (spécification de B2, § 3.4) : les
# mêmes que plan::COLONNES_TABLES_RETENUES, que `tables` ne peut pas lire (le test du
# module vérifie l'égalité).
.COLONNES_TABLES_RESOLUES <- c("usage", "garantie", "identifiant", "statut", "format_natif", "provenance",
                               "conversion", "empreinte")
# Paramètres des règles (spécification de B2, § 3.5 ; textes vérifiés en 0a) :
#   R132-3-1 : douze derniers mois disponibles au 1er novembre de l'année précédente ;
#   A132-1 : TME semestriel (six derniers mois disponibles) ; 75 % (prime unique, durée au
#   plus huit ans), sinon min(3,5 % ; 60 %) ; échelle d'A132-1-1 (erratum v1.0.2, contrôle
#   de conformité de regulatory du 11 novembre 2026) : plafond au pas de 0,25 point, sans
#   descendre en dessous de 0, inchangé tant que T - 0,10 point < référence < T + 0,35 point ;
#   à la sortie de cet intervalle, le nouveau plafond est le point de l'échelle
#   immédiatement inférieur au taux de référence mensuel ;
#   comparaisons de A132_1 et R132_3_1 à 1e-12 près (approximation numérique : très au-dessus
#   de l'erreur d'arrondi binaire, moins de 1e-15 sur des taux de l'ordre de 0,05, très
#   au-dessous de la résolution des taux, de l'ordre de 1e-5 ; aucun arrondi n'est prescrit par
#   A132-1, A132-1-1 ni R132-3-1, lecture de regulatory).
.MOIS_R132_3_1 <- 12L
.MOIS_A132_1 <- 6L
.PART_A132_1_UNIQUE_COURTE <- 0.75
.PART_A132_1_AUTRE <- 0.60
.PLAFOND_A132_1_AUTRE <- 0.035
.DUREE_A132_1_ANNEES <- 8L
.ECART_HAUT_A132_1_1 <- 0.0010
.ECART_BAS_A132_1_1 <- 0.0035
.PAS_ECHELLE_A132_1_1 <- 0.0025
.TOLERANCE_INDICATEURS <- 1e-12
# Paramètres d'ANC, art. 143-12 (éléments du calcul, 2.) (spécification de B5, § 3 ; texte lu en 0r, ADR 0009, annotation
# du 10 décembre 2026) : 75 % du taux moyen des vingt-quatre derniers mois, plafond de 4,5 %.
.MOIS_ANC_143_12 <- 24L
.PART_ANC_143_12 <- 0.75
.PLAFOND_ANC_143_12 <- 0.045
# Fin de la fenêtre des vingt-quatre mois d'ANC, art. 143-12 (éléments du calcul, 2.)
# (spécification de B5, § 3.1 ; #348, M1216 ; le texte ne la fixe pas) : liste fermée de
# l'entrée tables$serie_tme$fin_fenetre_143_12 du plan, sans valeur par défaut, lue par
# `plan` et par plafond_anc_143_12() ;
# "mois_clos_arrete" : dernier mois civil entièrement écoulé à la fin de la journée de la date ;
# "decalage_publication" : mois de la date moins tables$serie_tme$decalage_publication_mois.
FINS_FENETRE_143_12 <- c("mois_clos_arrete", "decalage_publication")
# Comparaison de tarif_vie (taux retenu > taux du tarif), à 1e-12 près, même seuil que les
# indicateurs (approximation numérique) ; lue par `risque_en_cours` (P3) et `engagement` (rentes).
TOLERANCE_TARIF_VIE <- 1e-12
.NATURES_PRIMES <- c("unique", "periodique")
# Formats natifs des lois de l'ANC (spécification de B5, § 2.2 ; ADR 0009, annotation du
# 10 décembre 2026) : dernier mois d'ancienneté publié (600-3 : mois 0 à 36 ; 600-4 : 0 à 35) ;
# effectif originel de 600-4, constante du format lue dans son texte (« rapporté à un effectif
# originel de 10 000 », lecture 0r, (i), établi) ; borne de la première ligne, ouverte vers le
# bas (« 23 ans ou moins », « 20 ans ou moins »), propriété du format lue par
# origine$format_natif (§ 2.2 et § 2.5). Aucune valeur des lois (M1181).
.MOIS_ANC_600_3 <- 36L
.MOIS_ANC_600_4 <- 35L
.EFFECTIF_ORIGINEL_ANC_600_4 <- 10000
.BORNE_OUVERTE_ANC <- c(anc_600_3 = 23L, anc_600_4 = 20L)

# --- Formats admis ------------------------------------------------------------------

# Formats de tables admis (spécification de B2, § 3.2 ; lx_generation : spécification de B4,
# § A.2, #279 ; anc_600_3 et anc_600_4 : spécification de B5, § 2.2, #343, en import seulement,
# disposition publiée, une ligne par âge et une colonne par mois d'ancienneté ; le format de
# 600-2 est reporté à B5b, QB5-7) : un data.frame (format, nature, colonnes et types joints par
# « ; », description, conversion : fonction nommée de `tables` qui convertit le format natif en
# table_provie).
formats_tables <- function() {
  mois_3 <- paste0("m", seq.int(0L, .MOIS_ANC_600_3))
  mois_4 <- paste0("m", seq.int(0L, .MOIS_ANC_600_4))
  data.frame(
    format = c("lx_age", "serie_tme_mensuelle", "lx_generation", "anc_600_3", "anc_600_4"),
    nature = c("mortalite", "taux", "mortalite", "maintien", "passage"),
    colonnes = c("age;lx", "mois;taux_pourcent", "generation;age;lx", paste(c("age", mois_3), collapse = ";"),
                 paste(c("age", mois_4), collapse = ";")),
    types = c("integer;numeric", "character;numeric", "integer;integer;numeric",
              paste(c("integer", rep("numeric", length(mois_3))), collapse = ";"),
              paste(c("integer", rep("numeric", length(mois_4))), collapse = ";")),
    description = c(
      paste0("Table de mortalit\u00e9 en effectifs de survivants : \u00e2ges entiers cons\u00e9cutifs croissants ;",
             " lx fini, positif ou nul, non croissant, le premier strictement positif"),
      paste0("S\u00e9rie mensuelle de taux en pourcentage (mois AAAA-MM cons\u00e9cutifs croissants, sans",
             " doublon ; valeurs finies, n\u00e9gatives admises)"),
      paste0("Table de mortalit\u00e9 par g\u00e9n\u00e9ration en effectifs de survivants : g\u00e9n\u00e9rations",
             " enti\u00e8res cons\u00e9cutives croissantes ; par g\u00e9n\u00e9ration, \u00e2ges entiers cons\u00e9cutifs",
             " croissants \u00e0 partir d'un premier \u00e2ge propre \u00e0 la g\u00e9n\u00e9ration, au moins deux ; lx",
             " fini, positif ou nul, non croissant, le premier strictement positif"),
      paste0("Loi de maintien en incapacit\u00e9 au format de l'article 600-3 du r\u00e8glement ANC 2015-11",
             " (disposition publi\u00e9e, en import) : une ligne par \u00e2ge \u00e0 l'arr\u00eat de travail, une",
             " colonne par mois d'anciennet\u00e9 (m0 \u00e0 m36), effectifs en maintien ; \u00e2ges entiers",
             " cons\u00e9cutifs croissants, au moins deux ; effectifs finis (tableau rectangulaire, aucun vide),",
             " positifs ou nuls, non croissants le long d'une ligne, m0 strictement positif ; premi\u00e8re ligne",
             " ouverte vers le bas (\u00ab 23 ans ou moins \u00bb dans la disposition publi\u00e9e) : elle vaut pour",
             " les \u00e2ges inf\u00e9rieurs, le libell\u00e9 \u00ab ou moins \u00bb \u00e9tant port\u00e9 par le format,",
             " non par le fichier"),
      paste0("Loi de passage de l'incapacit\u00e9 \u00e0 l'invalidit\u00e9 au format de l'article 600-4 du",
             " r\u00e8glement ANC 2015-11 (disposition publi\u00e9e, en import) : une ligne par \u00e2ge \u00e0",
             " l'arr\u00eat de travail, une colonne par mois d'anciennet\u00e9 (m0 \u00e0 m35), nombre de passages",
             " au cours du mois rapport\u00e9 \u00e0 un effectif originel de 10 000 ; \u00e2ges entiers",
             " cons\u00e9cutifs croissants, au moins deux ; flux finis (tableau rectangulaire, aucun vide), positifs",
             " ou nuls, somme d'une ligne au plus 10 000 ; premi\u00e8re ligne ouverte vers le bas (\u00ab 20 ans",
             " ou moins \u00bb dans la disposition publi\u00e9e) : elle vaut pour les \u00e2ges inf\u00e9rieurs, le",
             " libell\u00e9 \u00ab ou moins \u00bb \u00e9tant port\u00e9 par le format, non par le fichier")),
    conversion = c("convertir_lx_qx", "convertir_pourcent", "convertir_lx_qx_generation", "convertir_maintien",
                   "convertir_passage"),
    stringsAsFactors = FALSE)
}

.refus_format <- function(message, ...) refuser(message, "format_table_inconnu", module = "tables", ...)

# Ligne du format `format` dans formats_tables() ; refus format_table_inconnu hors liste.
.ligne_format <- function(format) {
  formats <- formats_tables()
  if (!(is.character(format) && length(format) == 1L && !is.na(format) && format %in% formats$format)) {
    .refus_format(paste0("format de table hors de la liste (", paste(formats$format, collapse = ", "), ")"),
                  recu = if (is.character(format) && length(format) == 1L) format else NA_character_)
  }
  ligne <- formats[formats$format == format, , drop = FALSE]
  list(format = format, nature = ligne$nature, colonnes = strsplit(ligne$colonnes, ";", fixed = TRUE)[[1L]],
       types = strsplit(ligne$types, ";", fixed = TRUE)[[1L]], conversion = ligne$conversion)
}

# --- Construction d'une table_provie -------------------------------------------------

# Construit une table_provie (ADR 0010, point 15) depuis le contenu lu d'une table au format
# natif `format` : `donnees`, data.frame aux colonnes du format, dans son ordre et dans ses
# types (aucune conversion de type) ; `identifiant`, chaîne ; `statut`, un élément de
# STATUTS_TABLE ; `provenance`, chaîne déclarée (source de la table, ou « table fictive, sans
# source »). Refus : liste_invalide (argument mal formé), format_table_inconnu (format hors
# liste, colonnes autres que celles du format, contrainte du format violée : le message
# nomme la contrainte et la première ligne), type_incompatible (colonne d'un autre type).
# origine$empreinte : MD5 de l'écriture canonique du contenu (ecrire_valeurs(forme =
# "octets") du nom puis des valeurs de chaque colonne du format, dans son ordre), indépendant
# de la mise en forme d'un fichier : une table lue d'un fichier et la même construite en
# mémoire ont la même empreinte (annotation de la spécification de B2, § 3.3).
construire_table <- function(donnees, format, identifiant, statut, provenance) {
  f <- .ligne_format(format)
  .controler_chaine_table(identifiant, "identifiant")
  .controler_chaine_table(provenance, "provenance")
  if (!(is.character(statut) && length(statut) == 1L && !is.na(statut) && statut %in% STATUTS_TABLE)) {
    refuser(paste0("table ", identifiant, " : `statut` hors de la liste (", paste(STATUTS_TABLE, collapse = ", "), ")"),
            "liste_invalide", module = "tables", usage = identifiant)
  }
  if (!is.data.frame(donnees)) {
    refuser(paste0("table ", identifiant, " : `donnees` doit \u00eatre un data.frame"), "liste_invalide",
            module = "tables", usage = identifiant)
  }
  if (!identical(names(donnees), f$colonnes)) {
    .refus_format(paste0("table ", identifiant, " (format ", f$format, ") : colonnes attendues, dans cet ordre : ",
                         paste(f$colonnes, collapse = ", "), " ; re\u00e7ues : ", paste(names(donnees), collapse = ", ")),
                  usage = identifiant)
  }
  for (k in seq_along(f$colonnes)) {
    x <- donnees[[k]]
    conforme <- is.null(attributes(x)) && switch(f$types[k],
      integer = is.integer(x), numeric = is.double(x), character = is.character(x))
    if (!conforme) {
      refuser(paste0("table ", identifiant, " (format ", f$format, ") : colonne ", f$colonnes[k], " de type ",
                     class(x)[1L], " ; type attendu : ", f$types[k], " (aucune conversion)"),
              "type_incompatible", module = "tables", colonne = f$colonnes[k], usage = identifiant,
              attendu = f$types[k], recu = class(x)[1L])
    }
  }
  converti <- switch(f$format,
    lx_age = {
      .controler_lx_age(donnees$age, donnees$lx, identifiant)
      convertir_lx_qx(donnees$age, donnees$lx)
    },
    serie_tme_mensuelle = {
      .controler_serie_mensuelle(donnees$mois, donnees$taux_pourcent, identifiant)
      convertir_pourcent(donnees$mois, donnees$taux_pourcent)
    },
    lx_generation = {
      .controler_lx_generation(donnees$generation, donnees$age, donnees$lx, identifiant)
      convertir_lx_qx_generation(donnees$generation, donnees$age, donnees$lx)
    },
    anc_600_3 = {
      effectifs <- unname(as.matrix(donnees[-1L]))
      .controler_anc(donnees$age, effectifs, identifiant, f$format)
      convertir_maintien(donnees$age, effectifs, "mois")
    },
    anc_600_4 = {
      flux <- unname(as.matrix(donnees[-1L]))
      .controler_anc(donnees$age, flux, identifiant, f$format)
      convertir_passage(donnees$age, flux)
    })
  octets <- unlist(lapply(f$colonnes, function(k) {
    list(ecrire_valeurs(k, "octets"), ecrire_valeurs(donnees[[k]], "octets"))
  }), recursive = FALSE)
  structure(list(
    identifiant = identifiant,
    nature = f$nature,
    axes = converti$axes,
    pas = converti$pas,
    valeurs = converti$valeurs,
    statut = statut,
    origine = list(format_natif = f$format, provenance = provenance, conversion = f$conversion,
                   empreinte = empreinte(do.call(c, octets)))),
    class = "table_provie")
}

.controler_chaine_table <- function(x, nom) {
  if (!(is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x) && is.null(attributes(x)))) {
    refuser(paste0("table : `", nom, "` doit \u00eatre une cha\u00eene non vide"), "liste_invalide", module = "tables")
  }
  invisible(NULL)
}

# Contraintes du format lx_age (spécification de B2, § 3.2) ; refus à la première ligne
# (rang de la ligne de données) qui en viole une.
.controler_lx_age <- function(age, lx, identifiant) {
  refus <- function(contrainte, ligne) {
    .refus_format(paste0("table ", identifiant, " (format lx_age) : ", contrainte, ", ligne ", ligne),
                  usage = identifiant, identifiants = as.character(ligne))
  }
  n <- length(age)
  if (n < 2L) .refus_format(paste0("table ", identifiant, " (format lx_age) : au moins deux \u00e2ges attendus"),
                            usage = identifiant)
  if (anyNA(age)) refus("\u00e2ge manquant", which(is.na(age))[1L])
  if (age[1L] < 0L) refus("\u00e2ge n\u00e9gatif", 1L)
  saut <- which(diff(age) != 1L)
  if (length(saut) > 0L) refus("\u00e2ges entiers cons\u00e9cutifs croissants attendus", saut[1L] + 1L)
  if (any(!is.finite(lx))) refus("lx manquant ou non fini", which(!is.finite(lx))[1L])
  if (any(lx < 0)) refus("lx n\u00e9gatif", which(lx < 0)[1L])
  if (!(lx[1L] > 0)) refus("premier lx nul ; strictement positif attendu", 1L)
  hausse <- which(diff(lx) > 0)
  if (length(hausse) > 0L) refus("lx croissant ; non croissant attendu", hausse[1L] + 1L)
  invisible(NULL)
}

# Contraintes du format lx_generation (spécification de B4, § A.3 et § A.4, #279), dans
# l'ordre du § A.4 ; refus à la première ligne (rang de la ligne de données) en défaut. Les
# contrôles 5, 7, 10 et 11 portent sur chaque génération (lignes de même génération,
# consécutives une fois le contrôle 4 passé) : chaque génération a son premier âge.
.controler_lx_generation <- function(generation, age, lx, identifiant) {
  refus <- function(contrainte, ligne) {
    .refus_format(paste0("table ", identifiant, " (format lx_generation) : ", contrainte, ", ligne ", ligne),
                  usage = identifiant, identifiants = as.character(ligne))
  }
  n <- length(age)
  if (n < 2L) .refus_format(paste0("table ", identifiant, " (format lx_generation) : au moins deux lignes attendues"),
                            usage = identifiant)
  if (anyNA(generation)) refus("g\u00e9n\u00e9ration manquante", which(is.na(generation))[1L])
  if (anyNA(age)) refus("\u00e2ge manquant", which(is.na(age))[1L])
  # écarts en double : en entiers, diff() déborderait sur des générations extrêmes
  # (±2147483647) et l'avertissement, sous warn = 2, masquerait le refus nommé (#279)
  ecart <- diff(as.double(generation))
  saut <- which(!(ecart %in% c(0, 1)))
  if (length(saut) > 0L) refus("g\u00e9n\u00e9rations enti\u00e8res cons\u00e9cutives croissantes attendues", saut[1L] + 1L)
  # premières lignes de chaque génération et effectif de chacune
  debut <- c(TRUE, ecart != 0)
  premieres <- which(debut)
  effectifs <- diff(c(premieres, n + 1L))
  if (any(effectifs < 2L)) refus("au moins deux \u00e2ges par g\u00e9n\u00e9ration", premieres[effectifs < 2L][1L])
  if (any(age < 0L)) refus("\u00e2ge n\u00e9gatif", which(age < 0L)[1L])
  suite <- which(!debut[-1L]) + 1L
  saut <- suite[as.double(age[suite]) - as.double(age[suite - 1L]) != 1]
  if (length(saut) > 0L) refus("\u00e2ges entiers cons\u00e9cutifs croissants attendus (par g\u00e9n\u00e9ration)", saut[1L])
  if (any(!is.finite(lx))) refus("lx manquant ou non fini", which(!is.finite(lx))[1L])
  if (any(lx < 0)) refus("lx n\u00e9gatif", which(lx < 0)[1L])
  nuls <- premieres[!(lx[premieres] > 0)]
  if (length(nuls) > 0L) refus("premier lx de la g\u00e9n\u00e9ration nul ; strictement positif attendu", nuls[1L])
  hausse <- suite[lx[suite] > lx[suite - 1L]]
  if (length(hausse) > 0L) refus("lx croissant ; non croissant attendu (par g\u00e9n\u00e9ration)", hausse[1L])
  invisible(NULL)
}

# Contraintes des formats anc_600_3 et anc_600_4 (spécification de B5, § 2.2), dans l'ordre du
# § 2.2 ; refus à la première ligne (rang de la ligne de données) qui en viole une, la colonne
# fautive nommée : `age` pour une contrainte d'âge, la première cellule fautive de la ligne pour
# une contrainte de cellule. `valeurs` : matrice (lignes du fichier x colonnes m0, m1...).
# Contraintes 1 à 4 communes (au moins deux lignes ; âge renseigné ; âge >= 0 ; âges entiers
# consécutifs croissants), 4 bis (version 1.0.1 de la spécification : première ligne d'âge
# égal à la borne du format, .BORNE_OUVERTE_ANC, exigence et non description ;
# jointe à la contrainte 4, elle borne l'axe `age` par la taille du fichier, sans borne haute
# d'âge) ; puis, anc_600_3 : effectifs
# finis (aucun vide), >= 0, m0 > 0, non croissants le long d'une ligne ; anc_600_4 : flux finis,
# >= 0, somme d'une ligne <= effectif originel (10 000 : une cohorte ne produit pas plus de
# passages que son effectif), comparée sans tolérance. L'effectif m0 = 10 000 de 600-3 n'est pas
# exigé (l'article ne l'énonce pas ; la conversion ne lit que des rapports).
.controler_anc <- function(age, valeurs, identifiant, format) {
  refus <- function(contrainte, ligne, colonne = NA_integer_) {
    # colonne : rang dans `valeurs` (nom mj), ou nom de colonne du fichier
    nom <- if (is.na(colonne)) NA_character_ else if (is.character(colonne)) colonne else paste0("m", colonne - 1L)
    .refus_format(paste0("table ", identifiant, " (format ", format, ") : ", contrainte,
                         if (is.na(colonne)) "" else paste0(" (colonne ", nom, ")"), ", ligne ", ligne),
                  usage = identifiant, colonne = nom, identifiants = as.character(ligne))
  }
  # première cellule fautive, ligne d'abord : list(ligne, colonne) ou NULL
  premiere <- function(fautes) {
    i <- which(rowSums(fautes) > 0)
    if (length(i) == 0L) return(NULL)
    list(i[1L], which(fautes[i[1L], ])[1L])
  }
  if (length(age) < 2L) .refus_format(paste0("table ", identifiant, " (format ", format, ") : au moins deux lignes attendues"),
                                      usage = identifiant)
  if (anyNA(age)) refus("\u00e2ge manquant", which(is.na(age))[1L], "age")
  if (any(age < 0L)) refus("\u00e2ge n\u00e9gatif", which(age < 0L)[1L], "age")
  # écarts en double : en entiers, diff() déborderait sur des âges extrêmes (#279)
  saut <- which(diff(as.double(age)) != 1)
  if (length(saut) > 0L) refus("\u00e2ges entiers cons\u00e9cutifs croissants attendus", saut[1L] + 1L, "age")
  # comparaison en double, comme les écarts ci-dessus ; refus avant toute conversion, qui
  # allouerait l'axe 0 au dernier âge (.ligne_ouverte())
  borne <- .BORNE_OUVERTE_ANC[[format]]
  if (as.double(age[1L]) != as.double(borne)) {
    refus(paste0("premi\u00e8re ligne d'\u00e2ge ", borne, " attendue, borne du format ouverte vers le bas"), 1L, "age")
  }
  nom <- if (identical(format, "anc_600_3")) "effectif" else "flux"
  k <- premiere(!is.finite(valeurs))
  if (!is.null(k)) refus(paste0(nom, " manquant ou non fini"), k[[1L]], k[[2L]])
  k <- premiere(valeurs < 0)
  if (!is.null(k)) refus(paste0(nom, " n\u00e9gatif"), k[[1L]], k[[2L]])
  if (identical(format, "anc_600_3")) {
    nul <- which(!(valeurs[, 1L] > 0))
    if (length(nul) > 0L) refus("effectif m0 nul ; strictement positif attendu", nul[1L])
    k <- premiere(valeurs[, -1L, drop = FALSE] > valeurs[, -ncol(valeurs), drop = FALSE])
    if (!is.null(k)) refus("effectifs croissants ; non croissants attendus le long d'une ligne", k[[1L]], k[[2L]] + 1L)
  } else {
    exces <- which(rowSums(valeurs) > .EFFECTIF_ORIGINEL_ANC_600_4)
    if (length(exces) > 0L) refus("somme des flux sup\u00e9rieure \u00e0 l'effectif originel de 10000", exces[1L])
  }
  invisible(NULL)
}

# Contraintes du format serie_tme_mensuelle (spécification de B2, § 3.2).
.controler_serie_mensuelle <- function(mois, taux, identifiant) {
  refus <- function(contrainte, ligne) {
    .refus_format(paste0("table ", identifiant, " (format serie_tme_mensuelle) : ", contrainte, ", ligne ", ligne),
                  usage = identifiant, identifiants = as.character(ligne))
  }
  if (length(mois) < 1L) {
    .refus_format(paste0("table ", identifiant, " (format serie_tme_mensuelle) : au moins un mois attendu"),
                  usage = identifiant)
  }
  forme <- !is.na(mois) & grepl("^[0-9]{4}-(0[1-9]|1[0-2])$", mois)
  if (!all(forme)) refus("mois AAAA-MM attendu", which(!forme)[1L])
  rang <- .rang_mois(mois)
  double <- which(duplicated(rang))
  if (length(double) > 0L) refus("mois en double", double[1L])
  saut <- which(diff(rang) != 1L)
  if (length(saut) > 0L) refus("mois cons\u00e9cutifs croissants attendus", saut[1L] + 1L)
  if (any(!is.finite(taux))) refus("taux manquant ou non fini", which(!is.finite(taux))[1L])
  invisible(NULL)
}

# Rang d'un mois AAAA-MM sur l'axe `date` d'une série mensuelle : 12 x année + mois - 1
# (annotation de la spécification de B2, § 9, point 7).
.rang_mois <- function(mois) {
  12L * as.integer(substr(mois, 1L, 4L)) + as.integer(substr(mois, 6L, 7L)) - 1L
}

# Rang de l'axe `date` du mois d'une Date.
.rang_date <- function(date) {
  lt <- as.POSIXlt(date)
  12L * (lt$year + 1900L) + lt$mon
}

# --- Conversions nommées ------------------------------------------------------------

# Conversion du format lx_age (spécification de B2, § 3.2 ; résultat exact) :
# q_x = 1 - l_{x+1} / l_x pour chaque âge x sauf le dernier ; axe `age` = ces âges ; un l_x
# nul rend hors des axes cet âge et les suivants (q_x n'y est pas défini). `age` et `lx`
# contrôlés au préalable (.controler_lx_age()). Rend list(axes, pas, valeurs).
convertir_lx_qx <- function(age, lx) {
  definis <- sum(lx[-length(lx)] > 0)
  rangs <- seq_len(definis)
  list(axes = list(age = age[rangs]), pas = "an",
       valeurs = array(1 - lx[rangs + 1L] / lx[rangs], dim = definis))
}

# Conversion du format lx_generation (spécification de B4, § A.5, #279 ; résultat exact) :
# convertir_lx_qx() appelée génération par génération, seule implémentation de
# q_x = 1 - l_{x+1} / l_x (G1) ; un l_x nul rend hors domaine cet âge et les suivants de sa
# génération. Axes : age, du plus petit au plus grand âge défini d'une génération, puis
# generation, de la première à la dernière ; valeurs : matrice (âge x génération), une
# cellule NA est hors domaine. `generation`, `age` et `lx` contrôlés au préalable
# (.controler_lx_generation()). Rend list(axes, pas, valeurs).
convertir_lx_qx_generation <- function(generation, age, lx) {
  generations <- unique(generation)
  par_generation <- lapply(generations, function(g) convertir_lx_qx(age[generation == g], lx[generation == g]))
  ages_definis <- lapply(par_generation, function(x) x$axes$age)
  axe_age <- seq.int(min(vapply(ages_definis, min, 0L)), max(vapply(ages_definis, max, 0L)))
  valeurs <- array(NA_real_, dim = c(length(axe_age), length(generations)))
  for (j in seq_along(generations)) {
    valeurs[ages_definis[[j]] - axe_age[1L] + 1L, j] <- as.vector(par_generation[[j]]$valeurs)
  }
  list(axes = list(age = axe_age, generation = seq.int(generations[1L], generations[length(generations)])),
       pas = "an", valeurs = valeurs)
}

# Première ligne ouverte des formats de l'ANC (spécification de B5, § 2.2 ; ADR 0009,
# annotation du 10 décembre 2026, précision 3) : règle de la conversion, l'axe `age` commence à
# 0 et les âges 0 à (premier âge du fichier - 1) portent les valeurs de la première ligne
# (valeur publiée pour les âges que la ligne couvre, non valeur construite) ; le premier âge du
# fichier est la borne du format (contrainte 4 bis de .controler_anc()). `valeurs` : matrice
# (âges du fichier x anciennetés). Rend list(age, valeurs).
.ligne_ouverte <- function(age, valeurs) {
  axe <- seq.int(0L, age[length(age)])
  list(age = axe, valeurs = valeurs[pmax(axe - age[1L], 0L) + 1L, , drop = FALSE])
}

# Conversion d'une loi de maintien (format anc_600_3 ; 600-2 en B5b ; spécification de B5,
# § 2.3 ; résultat exact) : p(x, m) = l(x, m + 1) / l(x, m), probabilité de rester d'une
# ancienneté à la suivante, calculée par convertir_lx_qx() appelée ligne par ligne (seule
# implémentation de q = 1 - l1 / l0, G1), puis p = 1 - q ; un l(x, m) nul rend hors domaine
# (NA) cette ancienneté et les suivantes de la ligne. `age` : âges du fichier ; `effectifs` :
# matrice (âges x anciennetés 0 à n), contrôlée au préalable (.controler_anc()) ; `pas` : pas de
# l'ancienneté ("mois" pour 600-3). Axes : age (0 au dernier âge, première ligne ouverte,
# .ligne_ouverte()), puis anciennete (0 à n - 1) ; valeurs : matrice (âge x ancienneté).
# Rend list(axes, pas, valeurs).
convertir_maintien <- function(age, effectifs, pas) {
  n <- ncol(effectifs) - 1L
  p <- matrix(NA_real_, nrow = length(age), ncol = n)
  for (i in seq_along(age)) {
    q <- convertir_lx_qx(seq.int(0L, n), effectifs[i, ])
    p[i, q$axes$age + 1L] <- 1 - as.vector(q$valeurs)
  }
  o <- .ligne_ouverte(age, p)
  list(axes = list(age = o$age, anciennete = seq.int(0L, n - 1L)), pas = pas, valeurs = o$valeurs)
}

# Conversion d'une loi de passage (format anc_600_4 ; spécification de B5, § 2.3 ; résultat
# exact) : f(x, m) / 10 000, flux du mois m rapporté à l'effectif originel, non probabilité
# conditionnelle par pas (le rapport à la présence en incapacité est fait par le lecteur, B5b ;
# ADR 0009, annotation du 10 décembre 2026, précision 2). `age` : âges du fichier ; `flux` :
# matrice (âges x mois 0 à n), contrôlée au préalable (.controler_anc()). Axes : age (0 au
# dernier âge, première ligne ouverte), puis anciennete (0 à n) ; pas mensuel. Rend
# list(axes, pas, valeurs).
convertir_passage <- function(age, flux) {
  o <- .ligne_ouverte(age, flux / .EFFECTIF_ORIGINEL_ANC_600_4)
  list(axes = list(age = o$age, anciennete = seq.int(0L, ncol(flux) - 1L)), pas = "mois", valeurs = o$valeurs)
}

# Conversion du format serie_tme_mensuelle (spécification de B2, § 3.2) : valeur / 100 ;
# axe `date` = 12 x année + mois - 1. Rend list(axes, pas, valeurs).
convertir_pourcent <- function(mois, taux_pourcent) {
  list(axes = list(date = .rang_mois(mois)), pas = "mois",
       valeurs = array(taux_pourcent / 100, dim = length(taux_pourcent)))
}

# --- Accès ----------------------------------------------------------------------------

# Seul accès aux valeurs d'une table_provie (ADR 0010, point 15), vectorisé : `...` porte un
# vecteur entier par axe de la table, nommé comme ses axes et dans leur ordre (mortalité :
# age, puis generation pour une table par génération ; série de taux : date, rang
# 12 x année + mois - 1), de même longueur. Classement de chaque point (spécification de B4,
# § A.6, #279) : le point est ramené dans les bornes de chaque axe ; à plusieurs axes, s'il
# tombe sur une cellule NA, il est hors domaine ; sinon, s'il sortait d'un axe au moins, il
# est hors des axes. `hors_axes`, déclaration du plan (un élément de HORS_AXES), sans
# défaut : exigé dès qu'un point est hors des axes (une erreur sinon) ; `refus` rend NA en ce
# point, `derniere_valeur` la valeur de la cellule ramenée. Un point hors domaine rend NA
# quelle que soit la déclaration, sans erreur même sans déclaration : il n'est jamais
# extrapolé. Rend un vecteur double portant l'attribut `hors_axes` : indices des points hors
# des axes (integer(0) si aucun), que l'appelant lit pour arrêter le poste (motif d'arrêt
# hors_axes, spécification de B2, § 6.2) ; pour une table à plusieurs axes seulement, aussi
# l'attribut `hors_domaine` : indices des points hors domaine (integer(0) si aucun), que
# l'appelant lit pour arrêter l'unité (motif d'arrêt hors_domaine) ; à un axe, le rendu est
# inchangé.
probabilite <- function(table, ..., hors_axes) {
  if (!inherits(table, "table_provie")) stop("probabilite() : `table` doit \u00eatre une table_provie", call. = FALSE)
  points <- list(...)
  if (!identical(names(points), names(table$axes))) {
    stop(paste0("probabilite() : axes attendus, dans cet ordre : ", paste(names(table$axes), collapse = ", ")),
         call. = FALSE)
  }
  n <- unique(lengths(points))
  if (length(n) != 1L) stop("probabilite() : axes de longueurs diff\u00e9rentes", call. = FALSE)
  rangs <- matrix(0L, nrow = n, ncol = length(points))
  dehors <- rep(FALSE, n)
  for (k in seq_along(points)) {
    x <- points[[k]]
    axe <- table$axes[[k]]
    if (!is.numeric(x) || !is.null(dim(x)) || any(!is.finite(x)) || any(x != trunc(x))) {
      stop(paste0("probabilite() : axe ", names(points)[k], " : entiers finis attendus"), call. = FALSE)
    }
    r <- x - axe[1L] + 1
    dehors <- dehors | r < 1 | r > length(axe)
    rangs[, k] <- as.integer(pmin(pmax(r, 1), length(axe)))
  }
  # à plusieurs axes, une cellule ramenée NA classe le point hors domaine, jamais hors des axes
  valeurs <- as.vector(table$valeurs[rangs])
  plusieurs <- length(points) > 1L
  hors_domaine <- if (plusieurs) is.na(valeurs) else rep(FALSE, n)
  dehors <- dehors & !hors_domaine
  if (any(dehors) || !missing(hors_axes)) {
    if (missing(hors_axes)) {
      stop("probabilite() : point hors des axes et `hors_axes` non d\u00e9clar\u00e9 (aucun d\u00e9faut)", call. = FALSE)
    }
    if (!(is.character(hors_axes) && length(hors_axes) == 1L && !is.na(hors_axes) && hors_axes %in% HORS_AXES)) {
      stop(paste0("probabilite() : `hors_axes` hors de la liste (", paste(HORS_AXES, collapse = ", "), ")"),
           call. = FALSE)
    }
  }
  if (any(dehors) && identical(hors_axes, "refus")) valeurs[dehors] <- NA_real_
  attr(valeurs, "hors_axes") <- which(dehors)
  if (plusieurs) attr(valeurs, "hors_domaine") <- which(hors_domaine)
  valeurs
}

# --- Tables par usage ---------------------------------------------------------------

# Résout les tables des usages exigés (spécification de B2, § 3.4). `plan_tables` : section
# `tables` du plan validé (usage -> identifiant, empreinte, statut, hors_axes...) ;
# `tables_recues` : argument `tables` de calculer_provisions(), liste nommée par identifiant ;
# `usages_exiges` : data.frame (usage, garantie, nature, axes) des usages lus par le périmètre,
# construit par l'appelant depuis le catalogue (usage commun serie_tme compris, nature taux,
# axes date ; `axes` : formes admises de l'usage, colonne `axes` de usages_tables.csv), `tables`
# ne lisant pas le catalogue (graphe du point 1). Pour chaque usage, dans l'ordre trié (radix),
# refus : table_absente (usage sans entrée du plan, ou identifiant sans table reçue) ;
# liste_invalide (objet reçu qui n'est pas une table_provie) ; empreinte_discordante (empreinte
# du plan différente de origine$empreinte) ; plan_invalide (statut déclaré différent de celui de
# la table, nature de la table différente de celle de l'usage, ou axes de la table dont
# l'ensemble n'égale aucune forme admise de l'usage : contrôle unique d'admission, ADR 0014,
# point 15, annotation du rang 0 de B4r ; spécification de B4, § B.25 ; une table par sexe est
# résolue sous « <usage>/F » et « <usage>/M », chacune contrôlée). Rend list(tables : liste
# nommée usage -> table_provie, triée ; parametres : data.frame des lignes de
# fiche$parametres_retenus$tables, une par ligne d'usages_exiges, triées par usage puis
# garantie).
resoudre_tables <- function(plan_tables, tables_recues, usages_exiges) {
  if (!is.data.frame(usages_exiges) || !identical(names(usages_exiges), c("usage", "garantie", "nature", "axes")) ||
      !all(vapply(usages_exiges, is.character, NA)) || anyNA(usages_exiges)) {
    stop(paste0("resoudre_tables() : `usages_exiges` doit \u00eatre un data.frame (usage, garantie, nature, axes) de texte ",
                "renseign\u00e9"), call. = FALSE)
  }
  if (!is.list(plan_tables) || (length(plan_tables) > 0L && is.null(names(plan_tables)))) {
    stop("resoudre_tables() : `plan_tables` doit \u00eatre une liste nomm\u00e9e", call. = FALSE)
  }
  if (!is.list(tables_recues) || is.data.frame(tables_recues) ||
      (length(tables_recues) > 0L && (is.null(names(tables_recues)) || anyNA(names(tables_recues))))) {
    refuser("tables : `tables` doit \u00eatre une liste nomm\u00e9e par identifiant", "liste_invalide", module = "tables")
  }
  usages_exiges <- usages_exiges[order(usages_exiges$usage, usages_exiges$garantie, method = "radix"), , drop = FALSE]
  usages <- unique(usages_exiges$usage)
  resolues <- list()
  for (u in usages) {
    entree <- if (u %in% names(plan_tables)) plan_tables[[u]] else NULL
    if (is.null(entree)) {
      refuser(paste0("tables : usage ", u, " exig\u00e9 sans entr\u00e9e dans plan$tables"), "table_absente",
              module = "tables", usage = u)
    }
    id <- entree$identifiant
    if (!(id %in% names(tables_recues))) {
      refuser(paste0("tables : usage ", u, " : aucune table re\u00e7ue sous l'identifiant ", id), "table_absente",
              module = "tables", usage = u, attendu = id)
    }
    t <- tables_recues[[id]]
    if (!inherits(t, "table_provie")) {
      refuser(paste0("tables : usage ", u, " : la table ", id, " re\u00e7ue n'est pas une table_provie"), "liste_invalide",
              module = "tables", usage = u)
    }
    recue <- t$origine$empreinte
    if (!identical(entree$empreinte, recue)) {
      refuser(paste0("tables : usage ", u, " : empreinte de la table ", id, " diff\u00e9rente de celle du plan"),
              "empreinte_discordante", module = "tables", usage = u, attendu = entree$empreinte,
              recu = if (is.character(recue) && length(recue) == 1L) recue else NA_character_)
    }
    if (!identical(entree$statut, t$statut)) {
      refuser(paste0("plan : tables$", u, "$statut (", entree$statut, ") diff\u00e9rent du statut de la table ", id,
                     " (", t$statut, ")"), "plan_invalide", module = "tables", usage = u,
              attendu = paste0("tables$", u, "$statut"), recu = entree$statut)
    }
    natures <- unique(usages_exiges$nature[usages_exiges$usage == u])
    if (!identical(natures, t$nature)) {
      refuser(paste0("plan : tables$", u, " : la table ", id, " est de nature ", t$nature, " ; nature de l'usage : ",
                     paste(natures, collapse = ", ")), "plan_invalide", module = "tables", usage = u,
              attendu = paste0("tables$", u, "$identifiant"), recu = id)
    }
    # admission par les axes : l'ensemble des axes de la table égale l'une des formes admises de
    # l'usage (formes séparées par « | », axes par « ; ») ; le calcul lit ensuite les axes de la
    # table, non ceux du catalogue
    axes_t <- names(t$axes)
    for (formes_u in unique(usages_exiges$axes[usages_exiges$usage == u])) {
      formes <- strsplit(strsplit(formes_u, "|", fixed = TRUE)[[1L]], ";", fixed = TRUE)
      if (!any(vapply(formes, setequal, NA, axes_t))) {
        refuser(paste0("plan : tables$", u, " : la table ", id, " a pour axes ", paste(axes_t, collapse = ", "),
                       " ; formes admises pour l'usage : ", paste(vapply(formes, paste, "", collapse = ", "), collapse = " | ")),
                "plan_invalide", module = "tables", usage = u, attendu = paste0("tables$", u, "$identifiant"), recu = id)
      }
    }
    resolues[[u]] <- t
  }
  t_ligne <- resolues[usages_exiges$usage]
  parametres <- data.frame(
    usage = usages_exiges$usage,
    garantie = usages_exiges$garantie,
    identifiant = vapply(t_ligne, function(t) t$identifiant, "", USE.NAMES = FALSE),
    statut = vapply(t_ligne, function(t) t$statut, "", USE.NAMES = FALSE),
    format_natif = vapply(t_ligne, function(t) t$origine$format_natif, "", USE.NAMES = FALSE),
    provenance = vapply(t_ligne, function(t) t$origine$provenance, "", USE.NAMES = FALSE),
    conversion = vapply(t_ligne, function(t) t$origine$conversion, "", USE.NAMES = FALSE),
    empreinte = vapply(t_ligne, function(t) t$origine$empreinte, "", USE.NAMES = FALSE),
    stringsAsFactors = FALSE)
  rownames(parametres) <- NULL
  list(tables = resolues, parametres = parametres)
}

# --- Indicateurs réglementaires -----------------------------------------------------

# Axe de la série TME (format serie_tme_mensuelle, seul format de nature taux) : lu par les
# indicateurs (.controler_serie()) et par l'orchestration (.usages_exiges(), forme admise de
# l'usage serie_tme) ; constante unique des deux lectures (#294).
AXES_SERIE_TME <- "date"

# Contrôles communs des fonctions d'indicateur (erreurs de programmation : les entrées
# viennent du plan validé et de la base contrôlée).
.controler_serie <- function(serie, fonction) {
  if (!inherits(serie, "table_provie") || !identical(serie$nature, "taux") || !identical(names(serie$axes), AXES_SERIE_TME) ||
      !identical(serie$pas, "mois")) {
    stop(paste0(fonction, "() : `serie` doit \u00eatre une table_provie de nature taux, axe date, pas mensuel"),
         call. = FALSE)
  }
  invisible(NULL)
}

.controler_decalage <- function(decalage, fonction) {
  if (!(is.numeric(decalage) && length(decalage) == 1L && decalage %in% c(1, 2))) {
    stop(paste0(fonction, "() : `decalage` (tables$serie_tme$decalage_publication_mois) doit valoir 1 ou 2"),
         call. = FALSE)
  }
  invisible(NULL)
}

# Moyenne des `nombre` derniers mois disponibles dont le dernier est de rang `dernier`, et
# valeur du dernier mois ; NA si un mois manque (aucune valeur supposée).
.fenetre_serie <- function(serie, dernier, nombre) {
  rangs <- as.vector(outer(seq.int(1L - nombre, 0L), dernier, "+"))
  v <- matrix(probabilite(serie, date = rangs, hors_axes = "refus"), nrow = nombre)
  list(moyenne = colSums(v) / nombre, dernier = v[nombre, ])
}

# Minimum de R132-3-1 pour les années civiles `annee` (spécification de B2, § 3.5 ;
# R132-3-1, « le moins élevé », vérifié en 0a) : min(moyenne arithmétique des douze derniers
# mois disponibles au 1er novembre de l'année précédente ; dernier mois disponible à cette
# date), le dernier mois disponible à une date D étant le mois de D moins `decalage`
# (tables$serie_tme$decalage_publication_mois, hypothèse déclarée). Aucun plancher (I4 :
# un minimum négatif est rendu tel quel). NA si un mois de la fenêtre manque. Vectorisée
# sur `annee` ; rend un double.
minimum_r132_3_1 <- function(serie, annee, decalage) {
  .controler_serie(serie, "minimum_r132_3_1")
  .controler_decalage(decalage, "minimum_r132_3_1")
  if (!is.numeric(annee) || length(annee) < 1L || any(!is.finite(annee)) || any(annee != trunc(annee))) {
    stop("minimum_r132_3_1() : `annee` doit porter des ann\u00e9es enti\u00e8res", call. = FALSE)
  }
  # 1er novembre N - 1 : rang 12 (N - 1) + 10 ; dernier mois disponible : ce rang moins le décalage
  dernier <- as.integer(12L * (annee - 1L) + 10L - decalage)
  f <- .fenetre_serie(serie, dernier, .MOIS_R132_3_1)
  pmin(f$moyenne, f$dernier)
}

# Taux de référence d'A132-1 aux dates `date` (spécification de B2, § 3.5, version 1.0.2 ;
# A132-1 vérifié en 0a ; I2 lecture (i), I3 lecture (b)) : TME semestriel = moyenne des six
# derniers mois disponibles à la date (mois de la date moins `decalage`) ; 75 % de ce taux si
# `nature_primes` vaut "unique" et `duree_au_plus_8_ans` vaut TRUE, sinon min(3,5 % ; 60 %).
# Approximation (A4) : la série unique déclarée est assimilée au taux d'A132-1, alinéa 4 (le
# plus élevé du taux d'émission et du taux de rendement sur le marché secondaire), et à celui
# d'A132-1-1 (moyenne arithmétique sur les six derniers mois des taux observés sur les marchés
# primaire et secondaire) ; les deux lectures décrites par regulatory le
# 11 novembre 2026, (alpha) moyenne sur six mois du maximum mensuel, (beta) moyenne des
# marchés primaire et secondaire, ne sont pas tranchées.
# Échelle d'A132-1-1 (établie par regulatory) : le plafond en vigueur T reste inchangé tant
# que T - 0,10 point < référence < T + 0,35 point ; à la sortie de cet intervalle, le nouveau
# T est le point de l'échelle immédiatement inférieur au taux de référence mensuel. Tout
# point de l'ouvert ci-dessous peut donc être en vigueur : sans historique du plafond, T est
# l'un des multiples k x 0,25 point (k entier >= 0) de l'intervalle ouvert
# ]référence - 0,35 point ; référence + 0,10 point[, appartenance testée à 1e-12 près, et
# T = 0 si aucun n'y figure ; borne_basse et borne_haute = plus petit et plus grand de ces
# points (0 et 0 si aucun). Plafond de 3,5 % (#88, lecture (a), décision du mainteneur du
# 12 novembre 2026) : hors de la branche 75 %, l'échelle s'applique au taux de référence
# mensuel d'A132-1-1, 60 % du TME semestriel non plafonné, puis le plafond de 3,5 % d'A132-1
# s'applique aux deux bornes ; taux_reference reste min(3,5 % ; 60 %) (option (a2)), et
# reference_plafonnee_3_5 vaut TRUE quand 60 % du TME dépasse 3,5 % de plus de 1e-12 (FALSE
# dans la branche 75 %) : la mention décrit la convention (a2), taux_reference à 3,5 % au
# lieu de 60 % du TME, et ne dit pas que le plafond réglementaire change. Écart assumé avec
# pmin(), sans tolérance : si 60 % du TME est dans ]3,5 % ; 3,5 % + 1e-12], taux_reference
# est ramené à 3,5 % et la mention vaut FALSE ; taux_reference et 60 % du TME diffèrent alors
# d'au plus 1e-12, égaux à la tolérance des comparaisons de la règle, et les bornes ne
# changent pas. Délai de trois mois d'A132-1-1 : délai de grâce (lecture de regulatory), non
# pris en compte ; un dépassement signalé peut être un faux positif pour un
# contrat souscrit dans les trois mois qui suivent une baisse du plafond.
# `nature_primes` ("unique", "periodique" ou NA) et `duree_au_plus_8_ans` (logique, NA si le
# terme manque) : longueur de `date`, ou 1. Rend un data.frame (tme_semestriel,
# taux_reference : 75 % du TME dans la branche 75 %, sinon taux de référence mensuel
# plafonné à 3,5 % ; borne_basse, borne_haute, reference_plafonnee_3_5), une ligne par date ;
# taux_reference, bornes et reference_plafonnee_3_5 NA si un mois manque, si nature_primes
# manque, ou en prime unique si la durée manque (en primes périodiques, la branche
# min(3,5 % ; 60 %) ne dépend pas de la durée : erratum v1.0.2, écart E3 de regulatory).
plafond_a132_1 <- function(serie, date, nature_primes, duree_au_plus_8_ans, decalage) {
  .controler_serie(serie, "plafond_a132_1")
  .controler_decalage(decalage, "plafond_a132_1")
  if (!identical(class(date), "Date") || length(date) < 1L || anyNA(date)) {
    stop("plafond_a132_1() : `date` doit \u00eatre un vecteur de Date renseign\u00e9", call. = FALSE)
  }
  n <- length(date)
  if (!is.character(nature_primes) || !(length(nature_primes) %in% c(1L, n)) ||
      !all(is.na(nature_primes) | nature_primes %in% .NATURES_PRIMES)) {
    stop("plafond_a132_1() : `nature_primes` doit valoir \"unique\", \"periodique\" ou NA", call. = FALSE)
  }
  if (!is.logical(duree_au_plus_8_ans) || !(length(duree_au_plus_8_ans) %in% c(1L, n))) {
    stop("plafond_a132_1() : `duree_au_plus_8_ans` doit \u00eatre un vecteur logique", call. = FALSE)
  }
  nature_primes <- rep_len(nature_primes, n)
  duree_au_plus_8_ans <- rep_len(duree_au_plus_8_ans, n)
  tme <- .fenetre_serie(serie, .rang_date(date) - as.integer(decalage), .MOIS_A132_1)$moyenne
  connue <- !is.na(nature_primes) & (nature_primes == "periodique" | !is.na(duree_au_plus_8_ans))
  courte <- connue & nature_primes == "unique" & duree_au_plus_8_ans %in% TRUE
  autre <- connue & !courte
  mensuel <- rep(NA_real_, n)
  mensuel[courte] <- .PART_A132_1_UNIQUE_COURTE * tme[courte]
  mensuel[autre] <- .PART_A132_1_AUTRE * tme[autre]
  bornes <- .bornes_echelle_a132_1_1(mensuel)
  reference <- mensuel
  reference[autre] <- pmin(.PLAFOND_A132_1_AUTRE, mensuel[autre])
  bornes$basse[autre] <- pmin(.PLAFOND_A132_1_AUTRE, bornes$basse[autre])
  bornes$haute[autre] <- pmin(.PLAFOND_A132_1_AUTRE, bornes$haute[autre])
  plafonne <- rep(NA, n)
  plafonne[courte & !is.na(tme)] <- FALSE
  plafonne[autre] <- mensuel[autre] > .PLAFOND_A132_1_AUTRE + .TOLERANCE_INDICATEURS
  data.frame(tme_semestriel = tme, taux_reference = reference, borne_basse = bornes$basse, borne_haute = bornes$haute,
             reference_plafonnee_3_5 = plafonne)
}

# Plafond d'ANC, art. 143-12 (éléments du calcul, 2.) aux dates `date` (spécification de B5, § 3 ; #344 ; texte lu en 0r,
# ADR 0009, annotation du 10 décembre 2026 : « un taux d'actualisation qui ne peut excéder un
# plafond égal à 75% du taux moyen au cours des vingt-quatre derniers mois des emprunts de
# l'Etat français, sans que ce plafond ne puisse être supérieur à 4,5%. Dans le cas où le taux
# moyen [...] est négatif, l'entreprise d'assurance retient [...] un taux d'actualisation
# inférieur ou égal à zéro. ») : M = moyenne arithmétique des vingt-quatre derniers mois
# de la fenêtre, dont la fin est donnée par `fin_fenetre`, par .fenetre_serie(), seule fenêtre. Fin de la fenêtre : hypothèse
# déclarée, le texte ne la fixant pas (spécification de B5, § 3.1 ; #348, M1216), `fin_fenetre`
# (tables$serie_tme$fin_fenetre_143_12, liste fermée FINS_FENETRE_143_12, sans défaut) :
# "mois_clos_arrete", dernier mois = dernier mois civil entièrement écoulé à la fin de la
# journée de la date, de rang .rang_date(date + 1) - 1 (mois de la date si elle est le dernier
# jour de son mois, mois précédent sinon), `decalage` contrôlé (1 ou 2) mais non lu ;
# "decalage_publication", dernier mois = mois de la date moins `decalage`
# (tables$serie_tme$decalage_publication_mois, règle de B5). M >= 0 : plafond
# min(4,5 % ; 75 % x M), branche "positive" ; M < 0 : plafond 0, branche "negative" (lecture
# littérale de « inférieur ou égal à zéro » : borne 0 confirmée par regulatory, spécification
# de B5, § 3, annotation 1.0.4, M1203) ; plafond,
# branche et plafond_4_5 NA si un mois manque (aucune valeur supposée). Approximation (A4) : la
# série unique déclarée est assimilée au « taux moyen [...] des emprunts de l'Etat français »
# (question ouverte à l'ADR 0009). plafond_4_5 vaut TRUE quand
# 75 % x M dépasse 4,5 % de plus de 1e-12 (FALSE dans la branche négative), même convention que
# reference_plafonnee_3_5 de plafond_a132_1() : pmin() plafonne sans tolérance, la mention
# demande un dépassement de plus de 1e-12. Rend un data.frame (moyenne_24_mois, plafond,
# branche, plafond_4_5), une ligne par date.
plafond_anc_143_12 <- function(serie, date, decalage, fin_fenetre) {
  .controler_serie(serie, "plafond_anc_143_12")
  .controler_decalage(decalage, "plafond_anc_143_12")
  if (!(is.character(fin_fenetre) && length(fin_fenetre) == 1L && !is.na(fin_fenetre) &&
        fin_fenetre %in% FINS_FENETRE_143_12)) {
    stop(paste0("plafond_anc_143_12() : `fin_fenetre` (tables$serie_tme$fin_fenetre_143_12) doit valoir ",
                paste0("\"", FINS_FENETRE_143_12, "\"", collapse = " ou ")), call. = FALSE)
  }
  if (!identical(class(date), "Date") || length(date) < 1L || anyNA(date)) {
    stop("plafond_anc_143_12() : `date` doit \u00eatre un vecteur de Date renseign\u00e9", call. = FALSE)
  }
  dernier <- if (fin_fenetre == "mois_clos_arrete") .rang_date(date + 1L) - 1L else .rang_date(date) - as.integer(decalage)
  moyenne <- .fenetre_serie(serie, dernier, .MOIS_ANC_143_12)$moyenne
  negative <- !is.na(moyenne) & moyenne < 0
  part <- .PART_ANC_143_12 * moyenne
  plafond <- pmin(.PLAFOND_ANC_143_12, part)
  plafond[negative] <- 0
  branche <- ifelse(is.na(moyenne), NA_character_, ifelse(negative, "negative", "positive"))
  plafond_4_5 <- !negative & part > .PLAFOND_ANC_143_12 + .TOLERANCE_INDICATEURS
  data.frame(moyenne_24_mois = moyenne, plafond = plafond, branche = branche, plafond_4_5 = plafond_4_5,
             stringsAsFactors = FALSE)
}

# Points extrêmes de l'échelle d'A132-1-1 dans ]référence - 0,35 point ; référence + 0,10
# point[ : k_min = plus petit k >= 0 tel que k x pas > bas + tolérance, k_max = plus grand k
# tel que k x pas < haut - tolérance ; 0 et 0 si k_max < k_min ; NA si la référence manque.
.bornes_echelle_a132_1_1 <- function(reference) {
  bas <- reference - .ECART_BAS_A132_1_1
  haut <- reference + .ECART_HAUT_A132_1_1
  k_min <- pmax(0, floor((bas + .TOLERANCE_INDICATEURS) / .PAS_ECHELLE_A132_1_1) + 1)
  k_max <- ceiling((haut - .TOLERANCE_INDICATEURS) / .PAS_ECHELLE_A132_1_1) - 1
  vide <- !is.na(reference) & k_max < k_min
  basse <- k_min * .PAS_ECHELLE_A132_1_1
  haute <- k_max * .PAS_ECHELLE_A132_1_1
  basse[vide] <- 0
  haute[vide] <- 0
  list(basse = basse, haute = haute)
}

# Lignes d'indicateurs (ADR 0010, point 6, champ `indicateurs`), colonnes COLONNES_INDICATEURS.
.lignes_indicateurs <- function(regle, poste, garantie, valeur_regle, valeur_retenue, depassement, detail) {
  n <- length(detail)
  res <- data.frame(regle = rep_len(regle, n), poste = rep_len(poste, n), garantie = rep_len(garantie, n),
             valeur_regle = as.double(valeur_regle), valeur_retenue = as.double(valeur_retenue),
             depassement = as.logical(depassement), detail = detail, stringsAsFactors = FALSE)
  res[COLONNES_INDICATEURS]
}

.controler_libelles <- function(fonction, ...) {
  for (x in list(...)) {
    if (!(is.character(x) && length(x) == 1L && !is.na(x))) {
      stop(paste0(fonction, "() : `poste`, `garantie` et `type_organisme` doivent \u00eatre des cha\u00eenes uniques"),
           call. = FALSE)
    }
  }
  invisible(NULL)
}

# Réel écrit dans `detail` : 15 chiffres significatifs, NA écrit NA.
.reel_detail <- function(x) ifelse(is.na(x), "NA", sprintf("%.15g", x))

# Lignes d'indicateur R132_3_1 (spécification de B2, § 3.5), une par année : `annee`, années
# civiles des taux de revalorisation employés ; `taux_retenu`, taux retenus de ces années
# (plan$revalorisation$capital_deces$taux_par_annee), même longueur ; `type_organisme`,
# extraction.type_organisme. valeur_regle = minimum_r132_3_1() ; valeur_retenue = taux
# retenu ; depassement = TRUE si le taux retenu est inférieur au minimum de plus de 1e-12
# (règle de sens inverse ; FALSE à l'égalité, R132-3-1 admettant un taux égal au minimum ;
# erratum v1.0.2), NA si le minimum est incalculable. detail : « annee=AAAA;minimum », puis
# « ;indicateur_negatif » (minimum négatif, I4), « ;ip_renvoi_L932-23_incertain »
# (institution de prévoyance, I5), « ;serie_incomplete » (minimum NA ; aucun poste arrêté).
indicateur_r132_3_1 <- function(serie, annee, decalage, taux_retenu, poste, garantie, type_organisme) {
  .controler_libelles("indicateur_r132_3_1", poste, garantie, type_organisme)
  minimum <- minimum_r132_3_1(serie, annee, decalage)
  if (!is.double(taux_retenu) || length(taux_retenu) != length(annee) || anyNA(taux_retenu)) {
    stop("indicateur_r132_3_1() : `taux_retenu` doit \u00eatre un double renseign\u00e9 de la longueur de `annee`",
         call. = FALSE)
  }
  detail <- paste0("annee=", sprintf("%d", as.integer(annee)), ";minimum",
                   ifelse(!is.na(minimum) & minimum < 0, ";indicateur_negatif", ""),
                   if (type_organisme == "institution_prevoyance") ";ip_renvoi_L932-23_incertain" else "",
                   ifelse(is.na(minimum), ";serie_incomplete", ""))
  .lignes_indicateurs("R132_3_1", poste, garantie, minimum, unname(taux_retenu), taux_retenu < minimum - .TOLERANCE_INDICATEURS, detail)
}

# Lignes d'indicateur A132_1 (spécification de B2, § 3.5, version 1.0.2 ; I2 lecture (i) :
# une ligne par contrat et par appel, c'est-à-dire par date d'évaluation -- souscription, ou
# arrêté --, sans tranche) : `id_contrat`, `nature_primes`
# ("unique" ou "periodique"), `date_effet`, `date_terme` (NA admis : terme absent),
# `taux_tarif` (taux du tarif du contrat, hypothèse D03h déjà appliquée par l'appelant s'il
# manquait) ; `date` : date de l'indicateur (souscription, ou arrêté avec
# `approximation_arrete` = TRUE), longueur 1 ou celle des contrats. La durée est au plus de
# huit ans si le terme est au plus le huitième anniversaire de la date d'effet (huit ans
# inclus ; un 29 février donne le 1er mars). valeur_regle = taux de référence de
# plafond_a132_1() ; valeur_retenue = taux du tarif ; depassement à trois valeurs (échelle
# d'A132-1-1, comparaisons à 1e-12 près) : TRUE si taux du tarif > borne haute (dépassement
# certain), FALSE s'il est <= borne basse (dépassement exclu ; un taux égal au plafond n'est
# pas un dépassement), NA entre les deux ou si la référence manque. Délai de trois mois
# (délai de grâce) non pris en compte : TRUE peut être un faux positif. detail :
# « id_contrat=...;date=AAAA-MM-JJ;nature_primes=...;borne_basse=...;borne_haute=...;
# type_organisme=...;delai_3_mois_non_pris_en_compte », puis « ;approximation_arrete »,
# « ;reference_plafonnee_3_5 » (60 % du TME au-dessus de 3,5 %, #88), « ;terme_absent » (en
# prime unique, référence NA, sans hypothèse par défaut ; en primes périodiques, ligne
# calculée), « ;serie_incomplete ».
indicateur_a132_1 <- function(serie, date, nature_primes, date_effet, date_terme, decalage, taux_tarif, id_contrat,
                              poste, garantie, type_organisme, approximation_arrete) {
  .controler_libelles("indicateur_a132_1", poste, garantie, type_organisme)
  n <- length(id_contrat)
  if (!is.character(id_contrat) || n < 1L || anyNA(id_contrat)) {
    stop("indicateur_a132_1() : `id_contrat` doit \u00eatre un vecteur character renseign\u00e9", call. = FALSE)
  }
  if (!identical(class(date_effet), "Date") || length(date_effet) != n || anyNA(date_effet) ||
      !identical(class(date_terme), "Date") || length(date_terme) != n) {
    stop("indicateur_a132_1() : `date_effet` (renseign\u00e9e) et `date_terme` doivent \u00eatre des Date d'un \u00e9l\u00e9ment par contrat",
         call. = FALSE)
  }
  if (!is.double(taux_tarif) || length(taux_tarif) != n || anyNA(taux_tarif)) {
    stop("indicateur_a132_1() : `taux_tarif` doit \u00eatre un double renseign\u00e9 par contrat (hypoth\u00e8se D03h appliqu\u00e9e)",
         call. = FALSE)
  }
  if (!(is.logical(approximation_arrete) && length(approximation_arrete) == 1L && !is.na(approximation_arrete))) {
    stop("indicateur_a132_1() : `approximation_arrete` doit \u00eatre TRUE ou FALSE", call. = FALSE)
  }
  if (!(length(date) %in% c(1L, n))) stop("indicateur_a132_1() : `date` de longueur 1 ou du nombre de contrats", call. = FALSE)
  if (!(length(nature_primes) %in% c(1L, n))) {
    stop("indicateur_a132_1() : `nature_primes` de longueur 1 ou du nombre de contrats", call. = FALSE)
  }
  date <- date[rep_len(seq_along(date), n)]
  nature_primes <- rep_len(nature_primes, n)
  courte <- date_terme <= date_atteinte_age(date_effet, .DUREE_A132_1_ANNEES, "revolu")
  p <- plafond_a132_1(serie, date, rep_len(nature_primes, n), courte, decalage)
  depassement <- ifelse(taux_tarif > p$borne_haute + .TOLERANCE_INDICATEURS, TRUE,
                        ifelse(taux_tarif <= p$borne_basse + .TOLERANCE_INDICATEURS, FALSE, NA))
  detail <- paste0("id_contrat=", id_contrat, ";date=", ecrire_valeurs(date, "texte"),
                   ";nature_primes=", ifelse(is.na(nature_primes), "NA", nature_primes),
                   ";borne_basse=", .reel_detail(p$borne_basse), ";borne_haute=", .reel_detail(p$borne_haute),
                   ";type_organisme=", type_organisme, ";delai_3_mois_non_pris_en_compte",
                   if (approximation_arrete) ";approximation_arrete" else "",
                   ifelse(p$reference_plafonnee_3_5 %in% TRUE, ";reference_plafonnee_3_5", ""),
                   ifelse(is.na(date_terme), ";terme_absent", ""),
                   ifelse(is.na(p$tme_semestriel), ";serie_incomplete", ""))
  .lignes_indicateurs("A132_1", poste, garantie, p$taux_reference, taux_tarif, depassement, detail)
}

# Ligne d'indicateur ANC_143_12 (spécification de B5, § 3 ; #344), une par poste sous
# ANC, art. 143-12 (éléments du calcul, 2.) : `date`, date d'arrêté (Date unique renseignée) ; `decalage` et
# `fin_fenetre` (tables$serie_tme$fin_fenetre_143_12, sans défaut), passés à plafond_anc_143_12() ;
# `taux_retenu`, taux retenu du poste (double unique renseigné) ; `type_organisme`,
# extraction.type_organisme.
# valeur_regle = plafond de plafond_anc_143_12() à la date ; valeur_retenue = taux retenu ;
# depassement = TRUE si le taux retenu dépasse le plafond de plus de 1e-12, FALSE sinon (un
# taux égal au plafond n'est pas un dépassement), NA si un mois manque. Aucun taux retenu n'est
# modifié : un dépassement est signalé, jamais refusé (M62, E2.9). detail :
# « date=AAAA-MM-JJ;moyenne_24_mois=...;branche=positive|negative;plafond_4_5=TRUE|FALSE;
# type_organisme=... », puis « ;mutuelle_ip_par_interpretation » (mutuelle ou institution de
# prévoyance : entreprise d'assurance au sens de l'art. 111-1 (établi) ; renvoi de la
# sous-section au 2° de L310-1 lu comme désignant la nature du risque, par analogie avec 330-4
# (interprétation, M1205)), « ;serie_incomplete » (un mois manque : moyenne_24_mois, branche et
# plafond_4_5 écrits NA).
indicateur_anc_143_12 <- function(serie, date, decalage, fin_fenetre, taux_retenu, poste, garantie, type_organisme) {
  .controler_libelles("indicateur_anc_143_12", poste, garantie, type_organisme)
  if (!identical(class(date), "Date") || length(date) != 1L || is.na(date)) {
    stop("indicateur_anc_143_12() : `date` doit \u00eatre une Date unique renseign\u00e9e (date d'arr\u00eat\u00e9)", call. = FALSE)
  }
  if (!(is.double(taux_retenu) && length(taux_retenu) == 1L && !is.na(taux_retenu))) {
    stop("indicateur_anc_143_12() : `taux_retenu` doit \u00eatre un double unique renseign\u00e9", call. = FALSE)
  }
  p <- plafond_anc_143_12(serie, date, decalage, fin_fenetre)
  detail <- paste0("date=", ecrire_valeurs(date, "texte"), ";moyenne_24_mois=", .reel_detail(p$moyenne_24_mois),
                   ";branche=", ifelse(is.na(p$branche), "NA", p$branche),
                   ";plafond_4_5=", ifelse(is.na(p$plafond_4_5), "NA", ifelse(p$plafond_4_5, "TRUE", "FALSE")),
                   ";type_organisme=", type_organisme,
                   if (type_organisme %in% c("mutuelle", "institution_prevoyance")) ";mutuelle_ip_par_interpretation" else "",
                   ifelse(is.na(p$plafond), ";serie_incomplete", ""))
  .lignes_indicateurs("ANC_143_12", poste, garantie, p$plafond, unname(taux_retenu),
                      taux_retenu > p$plafond + .TOLERANCE_INDICATEURS, detail)
}

# Lignes d'indicateur hors_axes_derniere_valeur (spécification de B2, erratum v1.0.33, § 5.8,
# source S3 ; #91, #107) : seule construction de ces lignes, appelée par toute famille qui lit
# une table sous hors_axes = "derniere_valeur" (en B2 : provisions_individuelles(), usage
# mortalite_tarif, clé id_contrat) ; une famille ne les construit jamais elle-même. `table` :
# la table lue (table_provie, à un axe ou plus) ; `points` : liste nommée des points passés à
# probabilite() pour l'unité, un vecteur par axe dans l'ordre de names(table$axes) ;
# `valeurs` : rendu de probabilite() sur ces points (attribut hors_axes : indices des points
# hors des axes, seuls comptés) ; `usage`, `id_unite` (identifiant de l'unité), `poste`,
# `garantie` : chaînes uniques ; `cle` : "id_contrat" (unité contrat) ou "id_dossier" (unité
# dossier). Rend une ligne par axe sorti, dans l'ordre de names(table$axes) (zéro ligne si
# aucun point n'est hors des axes) : valeur_regle NA, valeur_retenue = nombre de points de
# l'unité lus hors de cet axe, répétitions comprises (double ; un point hors de deux axes
# compte dans les deux lignes), depassement TRUE (signal), detail « usage=...;identifiant=
# <identifiant de la table>;<cle>=<id_unite>;axe=<axe>;valeurs=<valeurs de cet axe hors de
# ses bornes, distinctes, croissantes, jointes par ,> » ; les valeurs d'un axe date (rang
# 12 x année + mois - 1) s'écrivent AAAA-MM, les autres comme .reel_detail().
indicateur_hors_axes <- function(table, points, valeurs, usage, cle, id_unite, poste, garantie) {
  if (!inherits(table, "table_provie")) stop("indicateur_hors_axes() : `table` doit \u00eatre une table_provie", call. = FALSE)
  for (x in list(usage, id_unite, poste, garantie)) {
    if (!(is.character(x) && length(x) == 1L && !is.na(x))) {
      stop("indicateur_hors_axes() : `usage`, `id_unite`, `poste` et `garantie` doivent \u00eatre des cha\u00eenes uniques",
           call. = FALSE)
    }
  }
  if (!(is.character(cle) && length(cle) == 1L && !is.na(cle) && cle %in% c("id_contrat", "id_dossier"))) {
    stop("indicateur_hors_axes() : `cle` doit valoir \"id_contrat\" ou \"id_dossier\"", call. = FALSE)
  }
  if (!(is.list(points) && identical(names(points), names(table$axes)))) {
    stop(paste0("indicateur_hors_axes() : `points` : liste nomm\u00e9e des axes de la table (",
                paste(names(table$axes), collapse = ", "), ")"), call. = FALSE)
  }
  if (length(unique(lengths(points))) != 1L) {
    stop("indicateur_hors_axes() : `points` : axes de longueurs diff\u00e9rentes", call. = FALSE)
  }
  dehors <- attr(valeurs, "hors_axes")
  if (!is.integer(dehors) || length(valeurs) != length(points[[1L]]) ||
      !isTRUE(all(dehors >= 1L & dehors <= length(valeurs)))) {
    stop("indicateur_hors_axes() : `valeurs` doit \u00eatre le rendu de probabilite() sur `points` (attribut hors_axes)",
         call. = FALSE)
  }
  nombre <- numeric(0)
  detail <- character(0)
  for (k in seq_along(table$axes)) {
    axe <- table$axes[[k]]
    x <- points[[k]][dehors]
    x <- x[x < axe[1L] | x > axe[length(axe)]]
    if (length(x) == 0L) next
    v <- sort(unique(x))
    texte <- if (identical(names(table$axes)[k], "date")) sprintf("%04d-%02d", v %/% 12L, v %% 12L + 1L) else .reel_detail(v)
    nombre <- c(nombre, length(x))
    detail <- c(detail, paste0("usage=", usage, ";identifiant=", table$identifiant, ";", cle, "=", id_unite,
                               ";axe=", names(table$axes)[k], ";valeurs=", paste(texte, collapse = ",")))
  }
  if (length(detail) == 0L) return(.lignes_indicateurs(character(0), character(0), character(0), numeric(0), numeric(0),
                                                       logical(0), character(0)))
  .lignes_indicateurs("hors_axes_derniere_valeur", poste, garantie, NA_real_, nombre, TRUE, detail)
}

# Lignes d'indicateur coherence_passage_maintien (spécification de B5, § 2.5 ; M1194 ; ADR 0009,
# annotation du 10 décembre 2026) : contrôle de cohérence de la loi de passage face à la loi de
# maintien en incapacité. `maintien` : table_provie de nature maintien (axes age, anciennete ;
# pas mensuel) ; `passage` : table_provie de nature passage (mêmes axes ; format natif à borne
# ouverte connue, .BORNE_OUVERTE_ANC) ; `usage_maintien`, `usage_passage`, `garantie`, `poste` :
# chaînes uniques. Pour chaque âge x de la borne ouverte du format de `passage` (20 pour
# anc_600_4) à son dernier âge, et chaque mois m de son axe anciennete (0 à 35), avec
# L(x, m) = produit des p(x, k), k < m (effectif relatif de la loi de maintien à l'âge x,
# première ligne ouverte comprise) : violation si f(x, m) / 10 000 > L(x, m) (1 - p(x, m)) +
# 1e-12 (tolérance absolue sur des probabilités, approximation numérique). Condition nécessaire
# du lien des cohortes, non suffisante. Une cellule hors domaine (NA) de l'une ou l'autre table
# n'est pas comparée, ni un point hors des axes de la loi de maintien (lu sous refus, NA) : les
# âges de la loi de maintien au-delà du dernier âge de la loi de passage ne sont pas lus. Lecture
# par probabilite(), seul accès. Rend une ligne par (x, m) fautif, triées par âge puis mois,
# colonnes COLONNES_INDICATEURS : regle coherence_passage_maintien, valeur_regle =
# L(x, m) (1 - p(x, m)) (sortie du mois rapportée à l'effectif originel, même expression que le
# test, version 1.0.1 de la spécification), valeur_retenue = f(x, m) / 10 000, depassement TRUE,
# detail « usage_maintien=...;identifiant=...;usage_passage=...;identifiant=...;age=x;mois=m » ;
# puis, si des âges de la loi de passage dépassent le dernier âge de la loi de maintien (version
# 1.0.2, Q-219), une seule ligne regle coherence_passage_maintien_non_comparee, valeur_regle NA,
# valeur_retenue = nombre de points (x, m) non comparés, depassement NA, detail
# « usage_maintien=...;identifiant=...;usage_passage=...;identifiant=...;ages=a1-a2 » ; les
# cellules hors domaine à l'intérieur des axes restent non comparées et non signalées (§ 2.4).
# Zéro ligne si aucune. Signalement, jamais un refus. Appelée par l'orchestration à partir de
# B5b (QB5-6 (a)) ; aucun appel en B5.
controle_passage_maintien <- function(maintien, passage, usage_maintien, usage_passage, garantie, poste) {
  axes <- c("age", "anciennete")
  if (!inherits(maintien, "table_provie") || !identical(maintien$nature, "maintien") ||
      !identical(names(maintien$axes), axes) || !identical(maintien$pas, "mois")) {
    stop("controle_passage_maintien() : `maintien` doit \u00eatre une table_provie de nature maintien, axes age et anciennete, pas mensuel",
         call. = FALSE)
  }
  if (!inherits(passage, "table_provie") || !identical(passage$nature, "passage") ||
      !identical(names(passage$axes), axes) || !identical(passage$pas, "mois") ||
      !(is.character(passage$origine$format_natif) && length(passage$origine$format_natif) == 1L &&
        passage$origine$format_natif %in% names(.BORNE_OUVERTE_ANC))) {
    stop(paste0("controle_passage_maintien() : `passage` doit \u00eatre une table_provie de nature passage, axes age et",
                " anciennete, pas mensuel, d'un format natif \u00e0 borne ouverte (",
                paste(names(.BORNE_OUVERTE_ANC), collapse = ", "), ")"), call. = FALSE)
  }
  for (x in list(usage_maintien, usage_passage, garantie, poste)) {
    if (!(is.character(x) && length(x) == 1L && !is.na(x))) {
      stop("controle_passage_maintien() : `usage_maintien`, `usage_passage`, `garantie` et `poste` doivent \u00eatre des cha\u00eenes uniques",
           call. = FALSE)
    }
  }
  ages <- seq.int(.BORNE_OUVERTE_ANC[[passage$origine$format_natif]], max(passage$axes$age))
  mois <- passage$axes$anciennete
  na <- length(ages)
  nm <- length(mois)
  # points (x, m), âge le plus rapide : matrices (âge x mois)
  x <- rep(ages, times = nm)
  m <- rep(mois, each = na)
  f <- matrix(probabilite(passage, age = x, anciennete = m, hors_axes = "refus"), nrow = na)
  # p(x, k) pour k = 0 à dernier mois ; L(x, m) = produit des p(x, k), k < m ; L(x, 0) = 1
  p <- matrix(probabilite(maintien, age = x, anciennete = m, hors_axes = "refus"), nrow = na)
  l_suiv <- t(apply(p, 1L, cumprod))
  if (nm == 1L) l_suiv <- t(l_suiv)
  l_m <- cbind(1, l_suiv[, -nm, drop = FALSE])
  # sortie du mois rapportée à l'effectif originel : une seule expression, test et valeur_regle
  sortie <- l_m * (1 - p)
  faute <- !is.na(f) & !is.na(p) & f > sortie + .TOLERANCE_INDICATEURS
  k <- which(faute)
  k <- k[order(x[k], m[k], method = "radix")]
  tete <- paste0("usage_maintien=", usage_maintien, ";identifiant=", maintien$identifiant, ";usage_passage=",
                 usage_passage, ";identifiant=", passage$identifiant)
  # paste0() rend une chaîne même sur des vecteurs vides : aucune ligne sans violation
  detail <- if (length(k) == 0L) character(0) else paste0(tete, ";age=", x[k], ";mois=", m[k])
  lignes <- .lignes_indicateurs(rep_len("coherence_passage_maintien", length(k)), poste, garantie, sortie[k], f[k],
                                rep_len(TRUE, length(k)), detail)
  # âges de la loi de passage au-delà du dernier âge de la loi de maintien : points non comparés
  dehors <- ages[ages > max(maintien$axes$age)]
  if (length(dehors) == 0L) return(lignes)
  rbind(lignes, .lignes_indicateurs("coherence_passage_maintien_non_comparee", poste, garantie, NA_real_,
                                    length(dehors) * nm, NA,
                                    paste0(tete, ";ages=", dehors[1L], "-", dehors[length(dehors)])))
}

# --- Méthodes de la classe table_provie (décomptes seuls) ------------------------------

format.table_provie <- function(x, ...) {
  t <- unclass(x)
  c(paste0("table ", t$identifiant, " (", t$nature, ", statut ", t$statut, ", pas ", t$pas, ")"),
    paste0("  axes : ", paste(paste0(names(t$axes), " ", vapply(t$axes, length, 0L), " point(s)"), collapse = ", ")),
    paste0("  origine : format ", t$origine$format_natif, ", conversion ", t$origine$conversion,
           ", empreinte ", t$origine$empreinte))
}

print.table_provie <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}
