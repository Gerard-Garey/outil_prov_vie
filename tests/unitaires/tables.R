# Tests unitaires du module `tables` (R/tables.R) et de lire_table() (module `lecture`) ;
# spécification de B2, § 3 et § 7.2, critères (2.1) à (2.5), cas X1 à X8 du § 7.4 (#65).
# Exécuté par tests/test_unitaires.R : le package est installé et chargé, le harnais est
# sourcé, `racine` est défini.
# Les CSV de test sont écrits octet par octet (writeBin), en ASCII.
#
# Table et série fictives déclarées (spécification de B2, § 3.6 ; décision du mainteneur du
# 10 novembre 2026 : aucune table réglementaire embarquée) :
#   - mortalite_fictive_b2 : table fictive, sans source ; format lx_age, statut fictive ;
#     âges 40 à 43, l_x = 100 000 ; 99 000 ; 97 020 ; 94 109,4 (q_40 = 0,01 ; q_41 = 0,02 ;
#     q_42 = 0,03) ;
#   - tme_fictive_b2 : série fictive, sans source ; format serie_tme_mensuelle, statut
#     fictive ; 3,00 % de 2023-01 à 2024-09 ; 3,20 % en 2024-10 ; 3,00 % de 2024-11 à
#     2025-09 ; 2,40 % en 2025-10 ; 3,00 % de 2025-11 à 2025-12 (36 mois).

ns <- asNamespace("provie")
refus_de <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) e)
motif_de <- function(expr) {
  tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif,
           error = function(e) paste("autre :", conditionMessage(e)))
}
erreur_de <- function(expr) tryCatch({ expr; "aucune" }, refus_provie = function(e) "refus",
                                     error = function(e) "erreur")
fichier_csv <- function(lignes, fin = "\n") {
  chemin <- tempfile("table-", fileext = ".csv")
  writeBin(charToRaw(paste0(paste(lignes, collapse = fin), fin)), chemin)
  chemin
}

PROVENANCE_MORTALITE <- "table fictive, sans source (tests, spécification de B2, § 3.6)"
PROVENANCE_TME <- "série fictive, sans source (tests, spécification de B2, § 3.6)"
lignes_mortalite <- c("age,lx", "40,100000", "41,99000", "42,97020", "43,94109.4")
df_mortalite <- data.frame(age = 40:43, lx = c(100000, 99000, 97020, 94109.4))
mois_tme <- sprintf("%04d-%02d", rep(2023:2025, each = 12L), rep(1:12, 3L))
taux_tme <- rep(3, 36L)
taux_tme[mois_tme == "2024-10"] <- 3.2
taux_tme[mois_tme == "2025-10"] <- 2.4
df_tme <- data.frame(mois = mois_tme, taux_pourcent = taux_tme, stringsAsFactors = FALSE)

mortalite <- lire_table(fichier_csv(lignes_mortalite), "lx_age", "mortalite_fictive_b2", "fictive",
                        PROVENANCE_MORTALITE)
tme <- lire_table(fichier_csv(c("mois,taux_pourcent", paste(mois_tme, sprintf("%.2f", taux_tme), sep = ","))),
                  "serie_tme_mensuelle", "tme_fictive_b2", "fictive", PROVENANCE_TME)

# --- (2.1) Formats et lecture -----------------------------------------------------------

section("tables : formats et lecture de la table fictive (critère 2.1)")

ft <- formats_tables()
verifier("formats_tables() rend les deux formats du § 3.2, lx_generation (spécification de B4, § A.2, #279), puis anc_600_3 et anc_600_4 (spécification de B5, § 2.2, #343) et anc_600_2 (spécification de B5b, § 2.2, #349 ; colonnes et types vérifiés à leur section), colonnes fixées",
         identical(names(ft), c("format", "nature", "colonnes", "types", "description", "conversion")) &&
           identical(ft$format, c("lx_age", "serie_tme_mensuelle", "lx_generation", "anc_600_3", "anc_600_4", "anc_600_2")) &&
           identical(ft$nature, c("mortalite", "taux", "mortalite", "maintien", "passage", "maintien")) &&
           identical(ft$colonnes[1:3], c("age;lx", "mois;taux_pourcent", "generation;age;lx")) &&
           identical(ft$types[1:3], c("integer;numeric", "character;numeric", "integer;integer;numeric")) &&
           identical(ft$conversion, c("convertir_lx_qx", "convertir_pourcent", "convertir_lx_qx_generation",
                                      "convertir_maintien", "convertir_passage", "convertir_maintien")) &&
           identical(ft$description[3L],
                     paste0("Table de mortalit\u00e9 par g\u00e9n\u00e9ration en effectifs de survivants : g\u00e9n\u00e9rations",
                            " enti\u00e8res cons\u00e9cutives croissantes ; par g\u00e9n\u00e9ration, \u00e2ges entiers",
                            " cons\u00e9cutifs croissants \u00e0 partir d'un premier \u00e2ge propre \u00e0 la g\u00e9n\u00e9ration,",
                            " au moins deux ; lx fini, positif ou nul, non croissant, le premier strictement positif")))
verifier("chaque conversion de formats_tables() est une fonction nommée du module",
         all(vapply(ft$conversion, function(f) is.function(ns[[f]]), NA)))
verifier("lire_table() rend une table_provie de la forme de l'ADR 0010, point 15",
         inherits(mortalite, "table_provie") &&
           identical(names(mortalite), c("identifiant", "nature", "axes", "pas", "valeurs", "statut", "origine")) &&
           identical(mortalite$identifiant, "mortalite_fictive_b2") && identical(mortalite$nature, "mortalite") &&
           identical(mortalite$axes, list(age = 40:42)) && identical(mortalite$pas, "an") &&
           identical(mortalite$statut, "fictive") &&
           identical(names(mortalite$origine), c("format_natif", "provenance", "conversion", "empreinte")) &&
           identical(mortalite$origine$format_natif, "lx_age") &&
           identical(mortalite$origine$conversion, "convertir_lx_qx") &&
           identical(mortalite$origine$provenance, PROVENANCE_MORTALITE) &&
           grepl("^[0-9a-f]{32}$", mortalite$origine$empreinte))
q <- ns$probabilite(mortalite, age = 40:42)
cat("    mesure : probabilite(age = 40:42) =", sprintf("%.17g", q), "\n")
verifier("probabilite(t, age = 40:42) vaut 0,01 ; 0,02 ; 0,03 à 1e-15 près, aucun point hors axes ; à un axe, seul l'attribut hors_axes (aucun hors_domaine, spécification de B4, § A.6)",
         all(abs(as.vector(q) - c(0.01, 0.02, 0.03)) <= 1e-15) && identical(attr(q, "hors_axes"), integer(0)) &&
           identical(names(attributes(q)), "hors_axes"))
r <- ns$probabilite(mortalite, age = c(41L, 43L), hors_axes = "refus")
verifier("âge 43 hors axes, refus : NA, indice du point signalé",
         is.na(r[2L]) && abs(r[1L] - 0.02) <= 1e-15 && identical(attr(r, "hors_axes"), 2L))
r <- ns$probabilite(mortalite, age = c(43L, 39L), hors_axes = "derniere_valeur")
verifier("âge 43 hors axes, derniere_valeur : 0,03 (et âge 39 : 0,01), points signalés",
         abs(r[1L] - 0.03) <= 1e-15 && abs(r[2L] - 0.01) <= 1e-15 && identical(attr(r, "hors_axes"), 1:2))
# ligne S3 (spécification de B2, erratum v1.0.16, § 5.8 ; #91) : seule construction par
# indicateur_hors_axes() ; points 43, 39, 44, 43 : trois distincts hors des axes, quatre lus
pts <- list(age = c(43L, 41L, 39L, 44L, 43L))
h <- ns$indicateur_hors_axes(mortalite, pts, ns$probabilite(mortalite, age = pts$age, hors_axes = "derniere_valeur"),
                             "mortalite_tarif", "id_contrat", "CT9", "provision_mathematique_temporaire_deces", "deces")
verifier_egal("indicateur_hors_axes() (#91) : une ligne hors_axes_derniere_valeur, valeur_regle NA, valeur_retenue = points lus hors des axes (4), depassement TRUE, valeurs distinctes croissantes",
              list(names(h), h$regle, h$valeur_regle, h$valeur_retenue, h$depassement, h$detail),
              list(ns$COLONNES_INDICATEURS, "hors_axes_derniere_valeur", NA_real_, 4, TRUE,
                   "usage=mortalite_tarif;identifiant=mortalite_fictive_b2;id_contrat=CT9;axe=age;valeurs=39,43,44"))
h0 <- ns$indicateur_hors_axes(mortalite, list(age = 40:42), ns$probabilite(mortalite, age = 40:42, hors_axes = "derniere_valeur"),
                              "mortalite_tarif", "id_contrat", "CT9", "provision_mathematique_temporaire_deces", "deces")
verifier("indicateur_hors_axes() : aucun point hors des axes : zéro ligne, colonnes des indicateurs ; valeurs sans attribut hors_axes, ou points d'un autre axe : erreur",
         nrow(h0) == 0L && identical(names(h0), ns$COLONNES_INDICATEURS) &&
           identical(erreur_de(ns$indicateur_hors_axes(mortalite, list(age = 40L), 0.01, "mortalite_tarif", "id_contrat", "CT9", "p", "deces")),
                     "erreur") &&
           identical(erreur_de(ns$indicateur_hors_axes(mortalite, list(x = 43L),
                                                       ns$probabilite(mortalite, age = 43L, hors_axes = "derniere_valeur"),
                                                       "mortalite_tarif", "id_contrat", "CT9", "p", "deces")), "erreur"))
# forme à plusieurs axes et axe date (spécification de B2, erratum v1.0.33, § 5.8, S3 ;
# spécification de B4, § A.1 et § A.7 ; #107). Table à deux axes construite à la main
# (mesures M2 et M3 de la spécification de B4) : age 70 à 72, annee_naissance 1950 à 1951.
deux_axes <- structure(list(identifiant = "deux_axes_fictive_b4", nature = "mortalite",
                            axes = list(age = 70:72, annee_naissance = 1950:1951), pas = "an",
                            valeurs = array(c(0.01, 0.02, 0.03, 0.04, 0.05, 0.06), dim = c(3L, 2L)),
                            statut = "fictive",
                            origine = list(format_natif = "a_la_main", provenance = "table fictive, sans source (tests B4)",
                                           conversion = "aucune", empreinte = "0")),
                       class = "table_provie")
# points : (69, 1950) hors age ; (73, 1952) hors des deux axes ; (71, 1950) dedans ;
# (73, 1950) hors age ; (71, 1949) hors annee_naissance ; (69, 1951) hors age
pts2 <- list(age = c(69L, 73L, 71L, 73L, 71L, 69L), annee_naissance = c(1950L, 1952L, 1950L, 1950L, 1949L, 1951L))
q2 <- ns$probabilite(deux_axes, age = pts2$age, annee_naissance = pts2$annee_naissance, hors_axes = "derniere_valeur")
h2 <- ns$indicateur_hors_axes(deux_axes, pts2, q2, "mortalite_rente", "id_dossier", "D7", "p", "deces")
verifier_egal("indicateur_hors_axes() à deux axes (#107) : une ligne par axe sorti, dans l'ordre de names(table$axes), clé id_dossier ; valeur_retenue = points hors de cet axe, répétitions comprises (le point hors des deux axes compte dans les deux lignes)",
              list(names(h2), h2$regle, h2$valeur_regle, h2$valeur_retenue, h2$depassement, h2$detail),
              list(ns$COLONNES_INDICATEURS, rep("hors_axes_derniere_valeur", 2L), c(NA_real_, NA_real_), c(4, 2),
                   c(TRUE, TRUE),
                   c("usage=mortalite_rente;identifiant=deux_axes_fictive_b4;id_dossier=D7;axe=age;valeurs=69,73",
                     "usage=mortalite_rente;identifiant=deux_axes_fictive_b4;id_dossier=D7;axe=annee_naissance;valeurs=1949,1952")))
q2b <- ns$probabilite(deux_axes, age = c(71L, 70L, 72L), annee_naissance = c(1952L, 1950L, 1952L),
                      hors_axes = "derniere_valeur")
h2b <- ns$indicateur_hors_axes(deux_axes, list(age = c(71L, 70L, 72L), annee_naissance = c(1952L, 1950L, 1952L)), q2b,
                               "mortalite_rente", "id_dossier", "D8", "p", "deces")
# un point absent de l'attribut hors_axes (point hors domaine, § A.6 de la spécification de
# B4) ne compte dans aucune ligne : attribut réduit ici à la main au seul indice 2
q2c <- q2
attr(q2c, "hors_axes") <- 2L
h2c <- ns$indicateur_hors_axes(deux_axes, pts2, q2c, "mortalite_rente", "id_dossier", "D7", "p", "deces")
verifier_egal("indicateur_hors_axes() à deux axes : second axe seul sorti, une ligne (axe=annee_naissance, 2 points) ; seuls les points de l'attribut hors_axes comptent",
              list(h2b$valeur_retenue, h2b$detail, h2c$valeur_retenue, h2c$detail),
              list(2, "usage=mortalite_rente;identifiant=deux_axes_fictive_b4;id_dossier=D8;axe=annee_naissance;valeurs=1952",
                   c(1, 1),
                   c("usage=mortalite_rente;identifiant=deux_axes_fictive_b4;id_dossier=D7;axe=age;valeurs=73",
                     "usage=mortalite_rente;identifiant=deux_axes_fictive_b4;id_dossier=D7;axe=annee_naissance;valeurs=1952")))
# axe date (M4 de la spécification de B4) : série 2024-01 à 2024-12 ; rangs 24287 (2023-12),
# 24290 (2024-03, dedans), 24300 (2025-01), 24287 : valeurs AAAA-MM, pas des rangs
serie_2024 <- ns$construire_table(data.frame(mois = sprintf("2024-%02d", 1:12), taux_pourcent = rep(3, 12L),
                                             stringsAsFactors = FALSE),
                                  "serie_tme_mensuelle", "serie_fictive_2024", "fictive", PROVENANCE_TME)
pts_date <- list(date = c(24287L, 24290L, 24300L, 24287L))
h_date <- ns$indicateur_hors_axes(serie_2024, pts_date,
                                  ns$probabilite(serie_2024, date = pts_date$date, hors_axes = "derniere_valeur"),
                                  "serie_tme", "id_contrat", "C1", "p", "deces")
verifier_egal("indicateur_hors_axes() sur un axe date (#107) : valeurs=2023-12,2025-01 (AAAA-MM), valeur_retenue 3",
              list(h_date$valeur_retenue, h_date$detail),
              list(3, "usage=serie_tme;identifiant=serie_fictive_2024;id_contrat=C1;axe=date;valeurs=2023-12,2025-01"))
q2d <- q2
attr(q2d, "hors_axes") <- c(2L, 7L)
q2e <- q2
attr(q2e, "hors_axes") <- c(0L, 2L)
verifier("indicateur_hors_axes() : points de longueurs différentes, ou indice de l'attribut hors_axes hors des points (au-delà du dernier, ou nul) : erreur",
         identical(erreur_de(ns$indicateur_hors_axes(deux_axes, list(age = pts2$age, annee_naissance = pts2$annee_naissance[-1L]),
                                                     q2, "mortalite_rente", "id_dossier", "D7", "p", "deces")), "erreur") &&
           identical(erreur_de(ns$indicateur_hors_axes(deux_axes, pts2, q2d, "mortalite_rente", "id_dossier", "D7", "p",
                                                       "deces")), "erreur") &&
           identical(erreur_de(ns$indicateur_hors_axes(deux_axes, pts2, q2e, "mortalite_rente", "id_dossier", "D7", "p",
                                                       "deces")), "erreur"))
verifier("indicateur_hors_axes() : `cle` hors de id_contrat et id_dossier, ou manquante : erreur",
         identical(erreur_de(ns$indicateur_hors_axes(mortalite, pts, ns$probabilite(mortalite, age = pts$age,
                                                                                    hors_axes = "derniere_valeur"),
                                                     "mortalite_tarif", "id_rente", "CT9", "p", "deces")), "erreur") &&
           identical(erreur_de(ns$indicateur_hors_axes(mortalite, pts, ns$probabilite(mortalite, age = pts$age,
                                                                                      hors_axes = "derniere_valeur"),
                                                       "mortalite_tarif", NA_character_, "CT9", "p", "deces")), "erreur"))
verifier("point hors axes sans hors_axes déclaré : erreur (aucun défaut)",
         identical(erreur_de(ns$probabilite(mortalite, age = 43L)), "erreur"))
verifier("hors_axes hors de la liste : erreur",
         identical(erreur_de(ns$probabilite(mortalite, age = 40L, hors_axes = "zero")), "erreur"))
verifier("axe mal nommé : erreur", identical(erreur_de(ns$probabilite(mortalite, x = 40L)), "erreur"))
t0 <- ns$construire_table(data.frame(age = 40:43, lx = c(100, 50, 0, 0)), "lx_age", "t0", "fictive", "x")
verifier("un l_x nul rend hors axes cet âge et les suivants (q_41 = 1)",
         identical(t0$axes, list(age = 40:41)) && identical(as.vector(t0$valeurs), c(0.5, 1)))
verifier("série TME : axe date = 12 x année + mois - 1, valeur / 100, pas mensuel",
         identical(tme$nature, "taux") && identical(tme$pas, "mois") &&
           identical(tme$axes$date, 12L * rep(2023:2025, each = 12L) + rep(0:11, 3L)) &&
           abs(ns$probabilite(tme, date = 12L * 2024L + 9L) - 0.032) <= 1e-15)
sortie <- utils::capture.output(v <- withVisible(print(mortalite)))
verifier("format() et print() de table_provie : décomptes (trois lignes), print rend l'objet invisible",
         length(format(mortalite)) == 3L && grepl("age 3 point", format(mortalite)[2L], fixed = TRUE) &&
           identical(sortie, format(mortalite)) && !v$visible && identical(v$value, mortalite))

# --- (2.2) Empreinte du contenu ---------------------------------------------------------

section("tables : empreinte du contenu (critère 2.2)")

memoire <- ns$construire_table(df_mortalite, "lx_age", "mortalite_fictive_b2", "fictive", PROVENANCE_MORTALITE)
# Empreinte attendue, calculée par une seconde voie (constats T14 et T15 de l'audit) :
# outils::empreinte() des octets canoniques du nom puis des valeurs de chaque colonne, mesurée
# le 11 novembre 2026 (R 4.3.3) ; écrite en dur.
EMPREINTE_MORTALITE_FICTIVE <- "f369ecb1265f41af1a1f0a073c49f85a"
seconde_voie <- ns$empreinte(c(ns$ecrire_valeurs("age", "octets"), ns$ecrire_valeurs(40:43, "octets"),
                               ns$ecrire_valeurs("lx", "octets"),
                               ns$ecrire_valeurs(c(100000, 99000, 97020, 94109.4), "octets")))
verifier("empreinte de mortalite_fictive_b2 : valeur en dur, égale à la seconde voie",
         identical(mortalite$origine$empreinte, EMPREINTE_MORTALITE_FICTIVE) &&
           identical(seconde_voie, EMPREINTE_MORTALITE_FICTIVE))
verifier("même table lue d'un fichier et construite en mémoire : même origine$empreinte (et même objet)",
         identical(memoire$origine$empreinte, mortalite$origine$empreinte) && identical(memoire, mortalite))
autre_octet <- lire_table(fichier_csv(sub("94109.4", "94109.5", lignes_mortalite, fixed = TRUE)), "lx_age",
                          "mortalite_fictive_b2", "fictive", PROVENANCE_MORTALITE)
verifier("un octet changé dans une valeur change l'empreinte",
         !identical(autre_octet$origine$empreinte, mortalite$origine$empreinte))
mise_en_forme <- lire_table(fichier_csv(c("\"age\",\"lx\"", "\"40\",100000.0", "041,99000", "42,\"97020\"",
                                          "43,94109.40"), fin = "\r\n"),
                            "lx_age", "mortalite_fictive_b2", "fictive", PROVENANCE_MORTALITE)
verifier("une autre mise en forme du même contenu (guillemets, zéros, fins de ligne CRLF) : même empreinte",
         identical(mise_en_forme$origine$empreinte, mortalite$origine$empreinte))
verifier("l'empreinte ne dépend ni de l'identifiant, ni du statut, ni de la provenance",
         identical(ns$construire_table(df_mortalite, "lx_age", "autre", "experience", "autre")$origine$empreinte,
                   mortalite$origine$empreinte))
verifier("une espace ajoutée dans une valeur numérique est refusée (type_incompatible), sans conversion",
         identical(motif_de(lire_table(fichier_csv(sub("41,99000", "41, 99000", lignes_mortalite, fixed = TRUE)),
                                       "lx_age", "m", "fictive", "x")), "type_incompatible"))

# --- (2.3) Refus ------------------------------------------------------------------------

section("tables : refus (critère 2.3)")

verifier_refus("format hors liste (lire_table) : format_table_inconnu",
               lire_table(fichier_csv(lignes_mortalite), "lx_qx", "m", "fictive", "x"), "format_table_inconnu")
verifier_refus("format hors liste (construire_table) : format_table_inconnu",
               ns$construire_table(df_mortalite, "lx_qx", "m", "fictive", "x"), "format_table_inconnu")
r <- refus_de(lire_table(fichier_csv(c("age,lx", "40,100000", "42,99000")), "lx_age", "m", "fictive", "x"))
verifier("âges non consécutifs : format_table_inconnu, contrainte et ligne nommées",
         identical(r$motif, "format_table_inconnu") && grepl("entiers", conditionMessage(r), fixed = TRUE) &&
           grepl("ligne 2", conditionMessage(r), fixed = TRUE))
r <- refus_de(lire_table(fichier_csv(c("age,lx", "40,100000", "41,99000", "42,99500")), "lx_age", "m", "fictive", "x"))
verifier("l_x croissant : format_table_inconnu, ligne 3",
         identical(r$motif, "format_table_inconnu") && grepl("croissant", conditionMessage(r), fixed = TRUE) &&
           grepl("ligne 3", conditionMessage(r), fixed = TRUE))
r <- refus_de(lire_table(fichier_csv(c("mois,taux_pourcent", "2024-01,3", "2024-02,3", "2024-02,3.1")),
                         "serie_tme_mensuelle", "s", "fictive", "x"))
verifier("mois en double : format_table_inconnu, ligne 3",
         identical(r$motif, "format_table_inconnu") && grepl("mois en double", conditionMessage(r), fixed = TRUE) &&
           grepl("ligne 3", conditionMessage(r), fixed = TRUE))
r <- refus_de(lire_table(fichier_csv(c("age,lx", "40,100000", "41,abc")), "lx_age", "m", "fictive", "x"))
verifier("colonne lx en texte (fichier) : type_incompatible, colonne et ligne nommées",
         identical(r$motif, "type_incompatible") && identical(r$colonne, "lx") && identical(r$identifiants, "2"))
verifier_refus("colonne lx en texte (mémoire) : type_incompatible",
               ns$construire_table(data.frame(age = 40:41, lx = c("100000", "99000"), stringsAsFactors = FALSE),
                                   "lx_age", "m", "fictive", "x"), "type_incompatible")
verifier_refus("colonne age en double (mémoire) : type_incompatible, sans conversion",
               ns$construire_table(data.frame(age = c(40, 41), lx = c(100000, 99000)), "lx_age", "m", "fictive", "x"),
               "type_incompatible")
verifier_refus("colonnes hors du format : format_table_inconnu",
               lire_table(fichier_csv(c("age,lx,sexe", "40,100000,F", "41,99000,F")), "lx_age", "m", "fictive", "x"),
               "format_table_inconnu")
verifier_refus("colonnes du format dans un autre ordre : format_table_inconnu",
               lire_table(fichier_csv(c("lx,age", "100000,40", "99000,41")), "lx_age", "m", "fictive", "x"),
               "format_table_inconnu")
verifier_refus("l_x manquant : format_table_inconnu",
               lire_table(fichier_csv(c("age,lx", "40,100000", "41,")), "lx_age", "m", "fictive", "x"),
               "format_table_inconnu")
verifier_refus("premier l_x nul : format_table_inconnu",
               ns$construire_table(data.frame(age = 40:41, lx = c(0, 0)), "lx_age", "m", "fictive", "x"),
               "format_table_inconnu")
verifier_refus("mois mal formé : format_table_inconnu",
               ns$construire_table(data.frame(mois = c("2024-13"), taux_pourcent = 3, stringsAsFactors = FALSE),
                                   "serie_tme_mensuelle", "s", "fictive", "x"), "format_table_inconnu")
verifier_refus("mois non consécutifs : format_table_inconnu",
               ns$construire_table(data.frame(mois = c("2024-01", "2024-03"), taux_pourcent = c(3, 3),
                                              stringsAsFactors = FALSE), "serie_tme_mensuelle", "s", "fictive", "x"),
               "format_table_inconnu")
verifier_refus("statut hors liste : liste_invalide",
               ns$construire_table(df_mortalite, "lx_age", "m", "reglementaire", "x"), "liste_invalide")
verifier_refus("provenance absente (chaîne vide) : liste_invalide",
               ns$construire_table(df_mortalite, "lx_age", "m", "fictive", ""), "liste_invalide")
verifier_refus("fichier introuvable : fichier_invalide",
               lire_table(file.path(tempdir(), "absent.csv"), "lx_age", "m", "fictive", "x"), "fichier_invalide")
verifier_refus("fichier mal formé (fin de ligne finale absente) : fichier_invalide",
               lire_table({ f <- tempfile(fileext = ".csv"); writeBin(charToRaw("age,lx\n40,1"), f); f },
                          "lx_age", "m", "fictive", "x"), "fichier_invalide")

# Résolution par usage (spécification de B2, § 3.4).
empreinte_m <- mortalite$origine$empreinte
empreinte_s <- tme$origine$empreinte
plan_tables <- list(
  mortalite_tarif = list(identifiant = "mortalite_fictive_b2", empreinte = empreinte_m, statut = "fictive",
                         hors_axes = "refus"),
  serie_tme = list(identifiant = "tme_fictive_b2", empreinte = empreinte_s, statut = "fictive", hors_axes = "refus",
                   decalage_publication_mois = 1L))
recues <- list(tme_fictive_b2 = tme, mortalite_fictive_b2 = mortalite)
usages <- data.frame(usage = c("serie_tme", "mortalite_tarif"), garantie = c("deces", "deces"),
                     nature = c("taux", "mortalite"), axes = c("date", "age"), pas = c(NA, "an"), stringsAsFactors = FALSE)
res <- ns$resoudre_tables(plan_tables, recues, usages)
verifier("resoudre_tables() : tables par usage trié, objets reçus rendus tels quels",
         identical(names(res$tables), c("mortalite_tarif", "serie_tme")) &&
           identical(res$tables$mortalite_tarif, mortalite) && identical(res$tables$serie_tme, tme))
verifier("resoudre_tables() : lignes de parametres_retenus$tables aux colonnes de plan (COLONNES_TABLES_RETENUES)",
         identical(names(res$parametres), ns$COLONNES_TABLES_RETENUES) &&
           identical(res$parametres$usage, c("mortalite_tarif", "serie_tme")) &&
           identical(res$parametres$identifiant, c("mortalite_fictive_b2", "tme_fictive_b2")) &&
           identical(res$parametres$format_natif, c("lx_age", "serie_tme_mensuelle")) &&
           identical(res$parametres$conversion, c("convertir_lx_qx", "convertir_pourcent")) &&
           identical(res$parametres$provenance, c(PROVENANCE_MORTALITE, PROVENANCE_TME)) &&
           identical(res$parametres$empreinte, c(empreinte_m, empreinte_s)) &&
           identical(attr(res$parametres, "row.names"), 1:2))
verifier("resoudre_tables() : une entrée du plan non exigée n'est pas résolue",
         identical(names(ns$resoudre_tables(plan_tables, recues, usages[1L, ])$tables), "serie_tme"))
r <- refus_de(ns$resoudre_tables(plan_tables["serie_tme"], recues, usages))
verifier("usage exigé sans entrée du plan : table_absente, usage nommé",
         identical(r$motif, "table_absente") && identical(r$usage, "mortalite_tarif"))
r <- refus_de(ns$resoudre_tables(plan_tables, recues["tme_fictive_b2"], usages))
verifier("entrée du plan sans table reçue sous l'identifiant : table_absente",
         identical(r$motif, "table_absente") && identical(r$usage, "mortalite_tarif") &&
           identical(r$attendu, "mortalite_fictive_b2"))
p <- plan_tables
p$serie_tme$empreinte <- strrep("0", 32L)
p$mortalite_tarif$empreinte <- strrep("1", 32L)
r <- refus_de(ns$resoudre_tables(p, recues, usages))
verifier("empreinte_discordante, à la première discordance dans l'ordre des usages triés",
         identical(r$motif, "empreinte_discordante") && identical(r$usage, "mortalite_tarif") &&
           identical(r$attendu, strrep("1", 32L)) && identical(r$recu, empreinte_m))
p <- plan_tables
p$serie_tme$statut <- "experience"
verifier_refus("statut déclaré différent du statut de la table : plan_invalide",
               ns$resoudre_tables(p, recues, usages), "plan_invalide")
p <- plan_tables
p$serie_tme <- list(identifiant = "mortalite_fictive_b2", empreinte = empreinte_m, statut = "fictive",
                    hors_axes = "refus", decalage_publication_mois = 1L)
r <- refus_de(ns$resoudre_tables(p, recues, usages))
verifier("nature de la table différente de celle de l'usage : plan_invalide",
         identical(r$motif, "plan_invalide") && identical(r$usage, "serie_tme"))
verifier_refus("objet reçu qui n'est pas une table_provie : liste_invalide",
               ns$resoudre_tables(plan_tables, list(tme_fictive_b2 = tme, mortalite_fictive_b2 = df_mortalite), usages),
               "liste_invalide")

# --- (2.4) Indicateurs ------------------------------------------------------------------

section("tables : indicateurs R132_3_1 et A132_1 (critère 2.4, cas X1 à X8)")

x1 <- ns$minimum_r132_3_1(tme, 2026, 1L)
x2 <- ns$minimum_r132_3_1(tme, 2026, 2L)
x3 <- ns$minimum_r132_3_1(tme, 2025, 1L)
x4 <- ns$minimum_r132_3_1(tme, 2024, 1L)
cat("    mesure : X1 =", sprintf("%.17g", x1), "; X2 =", sprintf("%.17g", x2), "; X3 =", sprintf("%.17g", x3),
    "; X4 =", x4, "\n")
verifier_egal("X1 : R132_3_1, année 2026, décalage 1 : 0,024", x1, 0.024)
verifier("X2 : R132_3_1, année 2026, décalage 2 : 0,03 à 1e-15", abs(x2 - 0.03) <= 1e-15)
verifier_egal("X3 : R132_3_1, année 2025, décalage 1 : 0,030166666666666665", x3, 0.030166666666666665)
l4 <- ns$indicateur_r132_3_1(tme, 2024, 1L, 0.03, "sinistres_declares_non_regles", "deces", "societe_assurance", as.Date("2025-12-31"))
verifier("X4 : R132_3_1, année 2024 : fenêtre incomplète, NA, serie_incomplete",
         is.na(x4) && is.na(l4$valeur_regle) && is.na(l4$depassement) &&
           identical(l4$detail, "annee=2024;minimum;serie_incomplete"))
# minimum connu à partir du 1er novembre de l'année précédente (spécification de B6r, § 4 ; #440), quel que soit le
# décalage ; la série porte les mois de la fenêtre dans tous les cas
connu_440 <- function(arrete, annee = 2026, decalage = 1L, serie = tme, organisme = "societe_assurance") {
  as.list(ns$indicateur_r132_3_1(serie, annee, decalage, rep(0.024, length(annee)), "p", "deces", organisme, as.Date(arrete))[c("valeur_regle", "depassement", "detail")])
}
inconnu_440 <- list(valeur_regle = NA_real_, depassement = NA, detail = "annee=2026;minimum;minimum_inconnu_a_l_arrete")
verifier_egal("#440 : minimum 2026 : inconnu au 2025-10-31 (décalages 1 et 2), 0,024 au 2025-11-01",
              list(connu_440("2025-10-31"), connu_440("2025-10-31", decalage = 2L), connu_440("2025-11-01")),
              list(inconnu_440, inconnu_440, list(valeur_regle = 0.024, depassement = FALSE, detail = "annee=2026;minimum")))
verifier_egal("#440 : la mention remplace serie_incomplete (2027, mois absents) et termine le détail d'une institution de prévoyance ; chaque année a sa date",
              connu_440("2025-10-31", 2025:2027, organisme = "institution_prevoyance")[c("depassement", "detail")],
              list(depassement = c(TRUE, NA, NA), detail = paste0("annee=", 2025:2027, ";minimum;ip_renvoi_L932-23_incertain", c("", rep(";minimum_inconnu_a_l_arrete", 2L)))))
verifier("minimum_r132_3_1() vectorisée sur annee",
         identical(ns$minimum_r132_3_1(tme, c(2026, 2025, 2024), 1L), c(x1, x3, x4)))

# Recoupement par une seconde voie (spécification de B2, § 3.5) : fenêtre glissante.
valeurs <- taux_tme / 100
glissante <- as.vector(stats::filter(valeurs, rep(1 / 12, 12L), sides = 1L))
recoupe <- function(annee, decalage) {
  i <- match(12L * (annee - 1L) + 10L - decalage, tme$axes$date)
  min(glissante[i], valeurs[i])
}
ecarts <- c(abs(recoupe(2026, 1L) - x1), abs(recoupe(2026, 2L) - x2), abs(recoupe(2025, 1L) - x3),
            abs(recoupe(2025, 2L) - ns$minimum_r132_3_1(tme, 2025, 2L)))
cat("    mesure : écarts au recoupement par stats::filter() :", sprintf("%.3g", ecarts), "\n")
verifier("recoupement de minimum_r132_3_1() par stats::filter() à 1e-15 près", all(ecarts <= 1e-15))

negative <- ns$construire_table(data.frame(mois = sprintf("%04d-%02d", rep(2024:2025, each = 12L), rep(1:12, 2L)),
                                           taux_pourcent = rep(-0.10, 24L), stringsAsFactors = FALSE),
                                "serie_tme_mensuelle", "tme_negative", "fictive", "série fictive, sans source")
ln <- ns$indicateur_r132_3_1(negative, 2026, 1L, 0.01, "sinistres_declares_non_regles", "deces", "societe_assurance", as.Date("2025-12-31"))
cat("    mesure : minimum sur série constante à -0,10 % =", sprintf("%.17g", ln$valeur_regle), "\n")
verifier("I4 : série constante à -0,10 % : -0,001 sans plancher, indicateur_negatif",
         abs(ln$valeur_regle - (-0.001)) <= 1e-15 && identical(ln$depassement, FALSE) &&
           identical(ln$detail, "annee=2026;minimum;indicateur_negatif"))
verifier_egal("#440 : la mention remplace indicateur_negatif", connu_440("2025-10-31", serie = negative), inconnu_440)

lr <- ns$indicateur_r132_3_1(tme, c(2025, 2026), 1L, c(`2025` = 0.03, `2026` = 0.024), "capitaux_non_reclames",
                             "deces", "institution_prevoyance", as.Date("2025-12-31"))
verifier("R132_3_1 : forme des lignes, depassement si le taux retenu est inférieur au minimum, mention I5",
         identical(names(lr), ns$COLONNES_INDICATEURS) && identical(lr$regle, c("R132_3_1", "R132_3_1")) &&
           identical(lr$poste, c("capitaux_non_reclames", "capitaux_non_reclames")) &&
           identical(lr$valeur_retenue, c(0.03, 0.024)) && identical(lr$depassement, c(TRUE, FALSE)) &&
           identical(lr$detail, c("annee=2025;minimum;ip_renvoi_L932-23_incertain",
                                  "annee=2026;minimum;ip_renvoi_L932-23_incertain")))

a132 <- function(date, nature, terme, tarif, effet = "2024-01-01", arrete = FALSE, serie = tme, decalage = 1L) {
  ns$indicateur_a132_1(serie, as.Date(date), nature, as.Date(rep(effet, length(nature))), as.Date(terme), decalage,
                       tarif, paste0("C", seq_along(nature)), "provision_mathematique_temporaire_deces", "deces",
                       "societe_assurance", arrete)
}
bornes_de <- function(l) sub("^.*;borne_basse=([^;]*);borne_haute=([^;]*);.*$", "\\1 \\2", l$detail)
mesurer <- function(nom, l) {
  cat("    mesure :", nom, "références", sprintf("%.17g", l$valeur_regle), "; bornes", bornes_de(l),
      "; dépassements", l$depassement, "\n")
}
# Séries de test propres des cas X9 à X12 (spécification de B2, § 7.4, version 1.0.2) : 3,00 %
# de 2023-01 à 2023-06, puis les valeurs du cas de 2023-07 à 2023-12 ; séries fictives, sans source.
serie_x <- function(second_semestre, id) {
  ns$construire_table(data.frame(mois = sprintf("2023-%02d", 1:12), taux_pourcent = c(rep(3, 6L), second_semestre),
                                 stringsAsFactors = FALSE), "serie_tme_mensuelle", id, "fictive",
                      "série fictive, sans source")
}

x5 <- a132("2024-01-01", c("unique", "periodique"), c("2027-01-01", "2027-01-01"), c(0.02, 0.02))
mesurer("X5", x5)
verifier("X5 : prime unique au plus 8 ans : référence 0,0225, bornes 0,02 et 0,0225, depassement FALSE (0,02 <= 0,02)",
         abs(x5$valeur_regle[1L] - 0.0225) <= 1e-15 && identical(x5$depassement[1L], FALSE) &&
           identical(bornes_de(x5)[1L], "0.02 0.0225"))
verifier("X5 : primes périodiques : référence 0,018, bornes 0,015 et 0,0175, depassement TRUE",
         abs(x5$valeur_regle[2L] - 0.018) <= 1e-15 && identical(x5$depassement[2L], TRUE) &&
           identical(bornes_de(x5)[2L], "0.015 0.0175"))
x6 <- a132("2025-01-01", c("unique", "unique", "periodique"), c("2027-01-01", "2032-01-02", "2027-01-01"),
           c(0.02, 0.02, 0.02))
mesurer("X6", x6)
verifier("X6 : 0,02275 (0,02 ; 0,0225), FALSE ; terme au 2032-01-02 (> 8 ans) 0,0182 (0,015 ; 0,0175), TRUE ; périodiques 0,0182, TRUE",
         all(abs(x6$valeur_regle - c(0.02275, 0.0182, 0.0182)) <= 1e-15) &&
           identical(x6$depassement, c(FALSE, TRUE, TRUE)) &&
           identical(bornes_de(x6), c("0.02 0.0225", "0.015 0.0175", "0.015 0.0175")))
x7 <- a132("2024-01-01", c("periodique", "unique"), c("2027-01-01", "2032-01-01"), c(0.01, 0.01))
mesurer("X7", x7)
verifier("X7 : périodiques, tarif 0,01 : 0,018, FALSE ; terme au 2032-01-01 (huit ans inclus) : 0,0225 (75 %), FALSE",
         abs(x7$valeur_regle[1L] - 0.018) <= 1e-15 && identical(x7$depassement, c(FALSE, FALSE)) &&
           abs(x7$valeur_regle[2L] - 0.0225) <= 1e-15)
x8 <- a132("2024-01-01", c("unique", "periodique"), c(NA, NA), c(0.02, 0.02))
mesurer("X8", x8)
verifier("X8a : date_terme absente, prime unique : valeur_regle NA, depassement NA, terme_absent",
         is.na(x8$valeur_regle[1L]) && is.na(x8$depassement[1L]) && grepl(";terme_absent", x8$detail[1L], fixed = TRUE))
verifier("X8b : date_terme absente, primes périodiques : 0,018 à 1e-15, depassement TRUE, terme_absent",
         abs(x8$valeur_regle[2L] - 0.018) <= 1e-15 && identical(x8$depassement[2L], TRUE) &&
           grepl(";terme_absent", x8$detail[2L], fixed = TRUE))
x9 <- a132("2024-01-01", rep("periodique", 4L), rep("2027-01-01", 4L), c(0.0205, 0.0200, 0.0175, 0.0170),
           serie = serie_x(c(rep(3.33, 5L), 3.35), "tme_x9"))
mesurer("X9", x9)
verifier("X9 : référence 0,02, bornes 0,0175 et 0,02 ; tarifs 2,05 % ; 2,00 % ; 1,75 % ; 1,70 % : TRUE, NA, FALSE, FALSE",
         all(abs(x9$valeur_regle - 0.02) <= 1e-15) && identical(x9$depassement, c(TRUE, NA, FALSE, FALSE)) &&
           all(bornes_de(x9) == "0.0175 0.02"))
x10 <- a132("2024-01-01", rep("periodique", 3L), rep("2027-01-01", 3L), c(0.0176, 0.0175, 0.0150),
            serie = serie_x(c(rep(3.08, 5L), 3.10), "tme_x10"))
mesurer("X10", x10)
verifier("X10 : référence 0,0185, bornes 0,0175 et 0,0175 (1,50 % exclu, borne ouverte) ; TRUE, FALSE, FALSE",
         all(abs(x10$valeur_regle - 0.0185) <= 1e-15) && identical(x10$depassement, c(TRUE, FALSE, FALSE)) &&
           all(bornes_de(x10) == "0.0175 0.0175"))
x11 <- a132("2024-01-01", rep("periodique", 2L), rep("2027-01-01", 2L), c(0.0010, 0),
            serie = serie_x(c(rep(0.08, 5L), 0.10), "tme_x11"))
mesurer("X11", x11)
verifier("X11 : référence 0,0005, bornes 0 et 0 (T = 0) ; TRUE, FALSE",
         all(abs(x11$valeur_regle - 0.0005) <= 1e-15) && identical(x11$depassement, c(TRUE, FALSE)) &&
           all(bornes_de(x11) == "0 0"))
s12 <- serie_x(rep(-0.5, 6L), "tme_x12")
x12a <- a132("2024-01-01", rep("periodique", 2L), rep("2027-01-01", 2L), c(0, 0.0005), serie = s12)
x12b <- a132("2024-01-01", "unique", "2027-01-01", 0, serie = s12)
mesurer("X12a", x12a)
mesurer("X12b", x12b)
verifier("X12a : référence -0,003, bornes 0 et 0 (sans descendre en dessous de 0) ; FALSE, TRUE",
         all(abs(x12a$valeur_regle + 0.003) <= 1e-15) && identical(x12a$depassement, c(FALSE, TRUE)) &&
           all(bornes_de(x12a) == "0 0"))
verifier("X12b : prime unique au plus 8 ans : référence -0,00375, bornes 0 et 0, FALSE",
         abs(x12b$valeur_regle + 0.00375) <= 1e-15 && identical(x12b$depassement, FALSE) && bornes_de(x12b) == "0 0")
x13a <- a132("2024-01-01", "periodique", "2027-01-01", 0.015)
x13b <- a132("2025-01-01", "periodique", "2027-01-01", 0.0175)
mesurer("X13a", x13a)
mesurer("X13b", x13b)
verifier("X13a : tarif égal à la borne basse (0,015) : FALSE", identical(x13a$depassement, FALSE))
# X13 (b) (erratum v1.0.3) : tarif égal à la borne haute 0,0175 (bornes 0,015 et 0,0175, X6) :
# NA (dépassement si T = 1,50 %, aucun si T = 1,75 %).
verifier("X13b : tarif égal à la borne haute (0,0175) : NA",
         identical(bornes_de(x13b), "0.015 0.0175") && is.na(x13b$depassement))
# Bornes de la tolérance elle-même (constats T3 et T4 de l'audit) : un tarif qui dépasse la
# borne haute d'exactement 1e-12 n'est pas un dépassement certain ; un tarif qui dépasse la
# borne basse d'exactement 1e-12 reste un dépassement exclu.
p13 <- ns$plafond_a132_1(tme, as.Date("2025-01-01"), "periodique", TRUE, 1L)
x13t <- a132("2025-01-01", rep("periodique", 2L), rep("2027-01-01", 2L),
             c(p13$borne_haute + 1e-12, p13$borne_basse + 1e-12))
verifier("X13 : tarif = borne haute + 1e-12 : NA (pas TRUE) ; tarif = borne basse + 1e-12 : FALSE",
         identical(x13t$depassement, c(NA, FALSE)))
# Borne haute ouverte sur un point de l'échelle (mutant G5 de la revue) : prime unique de huit
# ans au plus, TME semestriel 2,8666... % (2,86 ; 2,86 ; 2,86 ; 2,87 ; 2,87 ; 2,88), référence
# 0,0215 : référence + 0,10 point = 0,0225, point de l'échelle exclu de l'intervalle ouvert ;
# bornes 0,02 et 0,02.
x14 <- a132("2024-01-01", "unique", "2027-01-01", 0.02, serie = serie_x(c(2.86, 2.86, 2.86, 2.87, 2.87, 2.88), "tme_x14"))
mesurer("X14", x14)
verifier("référence 0,0215 (réf. + 0,10 point sur 0,0225) : bornes 0,02 et 0,02, 0,0225 exclu",
         abs(x14$valeur_regle - 0.0215) <= 1e-15 && identical(bornes_de(x14), "0.02 0.02") &&
           identical(x14$depassement, FALSE))
x13c <- ns$indicateur_r132_3_1(tme, 2025, 1L, 0.030166666666666665, "sinistres_declares_non_regles", "deces",
                               "societe_assurance", as.Date("2025-12-31"))
verifier("X13c : R132_3_1, taux retenu égal au minimum (0,030166666666666665) : FALSE",
         identical(x13c$depassement, FALSE))
verifier("R132_3_1 : taux retenu égal au minimum moins 5e-13 (dans la tolérance) : FALSE",
         identical(ns$indicateur_r132_3_1(tme, 2025, 1L, 0.030166666666666665 - 5e-13, "p", "deces",
                                          "societe_assurance", as.Date("2025-12-31"))$depassement, FALSE))
verifier("R132_3_1 : taux retenu inférieur au minimum de plus de 1e-12 : TRUE",
         identical(ns$indicateur_r132_3_1(tme, 2025, 1L, 0.030166666666666665 - 2e-12, "p", "deces",
                                          "societe_assurance", as.Date("2025-12-31"))$depassement, TRUE))
verifier("A132_1 : une seule ligne par contrat et par appel (sans tranche), forme des lignes, detail complet",
         nrow(x6) == 3L && identical(names(x6), ns$COLONNES_INDICATEURS) && identical(x6$regle, rep("A132_1", 3L)) &&
           identical(x6$valeur_retenue, c(0.02, 0.02, 0.02)) &&
           identical(x5$detail[1L], paste0("id_contrat=C1;date=2024-01-01;nature_primes=unique;borne_basse=0.02;",
                                           "borne_haute=0.0225;type_organisme=societe_assurance;",
                                           "delai_3_mois_non_pris_en_compte")))
verifier("A132_1 : delai_3_mois_non_pris_en_compte dans chaque detail",
         all(grepl(";delai_3_mois_non_pris_en_compte", c(x5$detail, x6$detail, x7$detail, x8$detail, x9$detail),
                   fixed = TRUE)))
xa <- a132("2025-12-31", "unique", "2027-01-01", 0.02, arrete = TRUE)
verifier("A132_1 à l'arrêté : approximation_arrete dans detail",
         grepl(";delai_3_mois_non_pris_en_compte;approximation_arrete$", xa$detail))
xs <- a132("2023-03-01", "unique", "2027-01-01", 0.02)
verifier("A132_1 sur une fenêtre incomplète : NA, serie_incomplete, aucun refus",
         is.na(xs$valeur_regle) && is.na(xs$depassement) && grepl(";serie_incomplete$", xs$detail))
verifier("plafond_a132_1() : TME semestriel et branches (X5, X6)",
         isTRUE(all.equal(ns$plafond_a132_1(tme, as.Date(c("2024-01-01", "2025-01-01")), "unique", TRUE, 1L)$taux_reference,
                          c(0.0225, 0.02275), tolerance = 1e-14)))
# Mois disponibles et décalage de publication (constats T10 et T11 de l'audit) : au
# 2025-04-01, fenêtre octobre 2024 - mars 2025 (décalage 1) ou septembre 2024 - février 2025
# (décalage 2), toutes deux avec 3,20 % ; au 2025-05-01, novembre 2024 - avril 2025 (3,00 %)
# ou octobre 2024 - mars 2025 (avec 3,20 %).
tme_sem <- function(date, decalage) ns$plafond_a132_1(tme, as.Date(date), "periodique", TRUE, decalage)$tme_semestriel
t_fen <- c(tme_sem("2025-04-01", 1L), tme_sem("2025-04-01", 2L), tme_sem("2025-05-01", 1L), tme_sem("2025-05-01", 2L))
cat("    mesure : TME semestriel aux 2025-04-01 et 2025-05-01, décalages 1 et 2 :", sprintf("%.17g", t_fen), "\n")
verifier("plafond_a132_1() : fenêtre de six mois et décalage (0,030333... ; 0,030333... ; 0,03 ; 0,030333...)",
         all(abs(t_fen - c(0.030333333333333334, 0.030333333333333334, 0.03, 0.030333333333333334)) <= 1e-15))
s_haute <- ns$construire_table(data.frame(mois = sprintf("2023-%02d", 1:12), taux_pourcent = rep(6, 12L),
                                          stringsAsFactors = FALSE), "serie_tme_mensuelle", "tme_haute", "fictive",
                               "série fictive, sans source")
p_haute <- ns$plafond_a132_1(s_haute, as.Date(c("2024-01-01", "2024-01-01")), c("periodique", "unique"), c(TRUE, FALSE), 1L)
# Lecture (a) de #88 (décision du mainteneur du 12 novembre 2026) : échelle d'A132-1-1 sur le
# taux de référence mensuel (60 % du TME non plafonné), puis plafond de 3,5 % sur les deux
# bornes ; taux_reference = min(3,5 % ; 60 %) (option (a2)). Valeurs attendues calculées à la
# main, sans plafond_a132_1() (énumération des points k x 0,0025 de l'ouvert ]réf - 0,0035 ;
# réf + 0,0010[ à 1e-12, puis min(0,035 ; .)) : TME 6 % -> réf. 0,036, point 0,035 seul
# (0,0325 = réf. - 0,0035 exclu), bornes 0,035 et 0,035 (lecture (b) : 0,0325 et 0,035).
verifier("plafond de 3,5 % : TME semestriel 6 %, primes périodiques et prime unique longue : 0,035, bornes 0,035 et 0,035",
         identical(p_haute$taux_reference, c(0.035, 0.035)) && all(abs(p_haute$borne_haute - 0.035) <= 1e-15) &&
           all(abs(p_haute$borne_basse - 0.035) <= 1e-15) && identical(p_haute$reference_plafonnee_3_5, c(TRUE, TRUE)))
# Seuil de divergence des lectures (a) et (b) : TME 5,99 % -> réf. 0,03594, points 0,0325 et
# 0,035, bornes 0,0325 et 0,035 (identiques sous (b)) ; plafond de 3,5 % appliqué au taux de
# référence restitué (0,03594 > 0,035), sans effet sur les bornes.
p_seuil <- ns$plafond_a132_1(serie_x(rep(5.99, 6L), "tme_599"), as.Date("2024-01-01"), "periodique", NA, 1L)
cat("    mesure : TME 5,99 % :", sprintf("%.17g", unlist(p_seuil[1:4])), p_seuil$reference_plafonnee_3_5, "\n")
verifier("plafond de 3,5 % : TME 5,99 % (juste sous 6 %) : 0,035, bornes 0,0325 et 0,035, reference_plafonnee_3_5",
         abs(p_seuil$tme_semestriel - 0.0599) <= 1e-15 && identical(p_seuil$taux_reference, 0.035) &&
           abs(p_seuil$borne_basse - 0.0325) <= 1e-15 && abs(p_seuil$borne_haute - 0.035) <= 1e-15 &&
           identical(p_seuil$reference_plafonnee_3_5, TRUE))
# Réserve M1 de l'audit de #88 : la mention exige un dépassement de 3,5 % de plus de 1e-12,
# pmin() plafonne sans tolérance. Série constante 5,8333333333417 % : 60 % du TME dépasse
# 3,5 % d'environ 5e-14, taux_reference ramené à 3,5 %, mention FALSE (écart assumé, égalité
# à 1e-12) ; série constante 5,8333333342 % : dépassement d'environ 5,2e-12, mention TRUE.
s_m1 <- function(x, id) {
  ns$construire_table(data.frame(mois = sprintf("2023-%02d", 1:12), taux_pourcent = rep(x, 12L),
                                 stringsAsFactors = FALSE), "serie_tme_mensuelle", id, "fictive",
                      "série fictive, sans source")
}
p_m1 <- ns$plafond_a132_1(s_m1(5.8333333333417, "tme_m1_sous"), as.Date("2024-01-01"), "periodique", NA, 1L)
p_m1b <- ns$plafond_a132_1(s_m1(5.8333333342, "tme_m1_sur"), as.Date("2024-01-01"), "periodique", NA, 1L)
cat("    mesure : M1 : écarts à 3,5 %", sprintf("%.3g", 0.6 * c(p_m1$tme_semestriel, p_m1b$tme_semestriel) - 0.035),
    "; mentions", p_m1$reference_plafonnee_3_5, p_m1b$reference_plafonnee_3_5, "\n")
verifier("reference_plafonnee_3_5 : FALSE si 60 % du TME dépasse 3,5 % de moins de 1e-12 (référence 0,035, bornes 0,0325 et 0,035)",
         0.6 * p_m1$tme_semestriel > 0.035 && 0.6 * p_m1$tme_semestriel - 0.035 <= 1e-12 &&
           identical(p_m1$taux_reference, 0.035) && identical(p_m1$reference_plafonnee_3_5, FALSE) &&
           abs(p_m1$borne_basse - 0.0325) <= 1e-15 && abs(p_m1$borne_haute - 0.035) <= 1e-15)
verifier("reference_plafonnee_3_5 : TRUE si 60 % du TME dépasse 3,5 % de plus de 1e-12",
         0.6 * p_m1b$tme_semestriel - 0.035 > 1e-12 && identical(p_m1b$taux_reference, 0.035) &&
           identical(p_m1b$reference_plafonnee_3_5, TRUE))
# TME 7 % -> réf. 0,042, points 0,04 et 0,0425, bornes plafonnées 0,035 et 0,035 (lecture (b) :
# 0,0325 et 0,035) ; tarifs 3,40 % ; 3,50 % ; 3,51 % : FALSE (NA sous (b)), FALSE, TRUE. La
# branche 75 % n'est pas plafonnée : prime unique de huit ans au plus, réf. 0,0525, points
# 0,05 et 0,0525 (0,055 = réf. + 0,0025, hors de l'ouvert), bornes 0,05 et 0,0525.
x7p <- a132("2024-01-01", rep("periodique", 3L), rep("2034-01-01", 3L), c(0.034, 0.035, 0.0351),
            serie = serie_x(rep(7, 6L), "tme_7"))
x7u <- a132("2024-01-01", "unique", "2027-01-01", 0.05, serie = serie_x(rep(7, 6L), "tme_7"))
mesurer("X7p (TME 7 %)", x7p)
mesurer("X7u (TME 7 %, 75 %)", x7u)
verifier("plafond de 3,5 % : TME 7 %, primes périodiques : 0,035, bornes 0,035 et 0,035 ; FALSE, FALSE, TRUE",
         all(abs(x7p$valeur_regle - 0.035) <= 1e-15) && all(bornes_de(x7p) == "0.035 0.035") &&
           identical(x7p$depassement, c(FALSE, FALSE, TRUE)))
verifier("TME 7 %, prime unique de huit ans au plus (75 %) : 0,0525, bornes 0,05 et 0,0525, non plafonnée",
         abs(x7u$valeur_regle - 0.0525) <= 1e-15 && identical(bornes_de(x7u), "0.05 0.0525") &&
           identical(x7u$depassement, FALSE))
# Mention reference_plafonnee_3_5 dans detail : présente au-dessus de 3,5 % (TME 7 %, primes
# périodiques), absente sous 3,5 % (TME 5,5 % : réf. 0,033, bornes 0,03 et 0,0325) et dans
# la branche 75 % (TME 7 %).
x55 <- a132("2024-01-01", "periodique", "2034-01-01", 0.03, serie = serie_x(rep(5.5, 6L), "tme_55"))
mesurer("X55 (TME 5,5 %)", x55)
verifier("detail : reference_plafonnee_3_5 à TME 7 % en primes périodiques, après delai_3_mois_non_pris_en_compte",
         all(grepl(";delai_3_mois_non_pris_en_compte;reference_plafonnee_3_5$", x7p$detail)))
verifier("detail : pas de reference_plafonnee_3_5 à TME 5,5 % (réf. 0,033, bornes 0,03 et 0,0325) ni en branche 75 %",
         abs(x55$valeur_regle - 0.033) <= 1e-15 && identical(bornes_de(x55), "0.03 0.0325") &&
           !grepl("reference_plafonnee_3_5", x55$detail, fixed = TRUE) &&
           !grepl("reference_plafonnee_3_5", x7u$detail, fixed = TRUE))

# --- Indicateur du plafond d'ANC 143-12 (spécification de B5, § 3, #344) ----------------------

section("tables : plafond et indicateur ANC_143_12 (spécification de B5, § 3, #344)")
# Séries fictives (aucune valeur réelle) : tme_fictive_v1_03 (tests/b2_bases.R),
# tme_fictive_b2 (`tme` ci-dessus), tme_fictive_b4 (tests/b4_bases.R), séries constantes à 7 %
# et à -0,4 % de 2023-01 à 2025-12. Valeurs attendues du tableau « Valeurs de test mesurées
# (M4) » du § 3, remesurées le 10 décembre 2026 (R 4.3.3) et écrites en dur ; décalage 1.
source(file.path(racine, "tests", "b2_bases.R"), local = TRUE)
source(file.path(racine, "tests", "b4_bases.R"), local = TRUE)
tme_v1_03 <- b2_tables_v1_03()$serie_tme
tme_b4 <- b4_tables_rentes()$serie_tme
serie_36 <- function(x, id) {
  ns$construire_table(data.frame(mois = sprintf("%04d-%02d", rep(2023:2025, each = 12L), rep(1:12, 3L)),
                                 taux_pourcent = rep(x, 36L), stringsAsFactors = FALSE),
                      "serie_tme_mensuelle", id, "fictive", "série fictive, sans source")
}
tme_7 <- serie_36(7, "tme_7_b5")
tme_moins_04 <- serie_36(-0.4, "tme_moins_04_b5")
anc <- function(serie, date) ns$plafond_anc_143_12(serie, as.Date(date), 1L, "decalage_publication")
m4 <- rbind(anc(tme_v1_03, "2025-12-31"), anc(tme_v1_03, "2024-12-31"), anc(tme_v1_03, "2023-06-30"),
            anc(tme, "2025-12-31"), anc(tme, "2024-06-30"), anc(tme_b4, "2025-12-31"), anc(tme_7, "2025-12-31"),
            anc(tme_moins_04, "2025-12-31"))
cat("    mesure : M =", sprintf("%.17g", m4$moyenne_24_mois), "\n")
cat("    mesure : plafonds =", sprintf("%.17g", m4$plafond), "; branches =", m4$branche, "; plafond_4_5 =", m4$plafond_4_5, "\n")
verifier_egal("plafond_anc_143_12() : M des huit cas du tableau M4 (v1_03 aux 2025-12-31, 2024-12-31, 2023-06-30 ; b2 aux 2025-12-31, 2024-06-30 ; b4 ; 7 % ; -0,4 %)",
              m4$moyenne_24_mois, c(0.03, 0.03, 0.0191666666666667, 0.0298333333333333, NA, 0.02, 0.07, -0.004), tolerance = 1e-15)
verifier_egal("plafond_anc_143_12() : plafonds des huit cas du tableau M4 (0,0225 ; 0,0225 ; 0,014375 ; 0,022375 ; NA ; 0,015 ; 0,045 ; 0)",
              m4$plafond[-8L], c(0.0225, 0.0225, 0.014375, 0.022375, NA, 0.015, 0.045), tolerance = 1e-15)
# zéro exact par construction (moyenne négative : plafond affecté à 0)
verifier_egal("plafond_anc_143_12() : plafond 0 exact sous une moyenne négative (huitième cas de M4)", m4$plafond[8L], 0)
verifier("plafond_anc_143_12() : branches et mention plafond_4_5 (NA sur la fenêtre incomplète ; TRUE à 7 % seulement)",
         identical(m4$branche, c(rep("positive", 4L), NA, "positive", "positive", "negative")) &&
           identical(m4$plafond_4_5, c(FALSE, FALSE, FALSE, FALSE, NA, FALSE, TRUE, FALSE)))
verifier("plafond de 4,5 % atteint : série à 7 %, 75 % x M = 0,0525 ramené à 0,045 exactement",
         identical(m4$plafond[7L], 0.045) && m4$plafond_4_5[7L])
verifier("branche négative : série à -0,4 %, M = -0,004, plafond 0 (et non 75 % x M = -0,003)",
         m4$moyenne_24_mois[8L] < 0 && identical(m4$plafond[8L], 0) && identical(m4$branche[8L], "negative"))
# borne M = 0 : série constante à 0 %, moyenne des 24 mois exactement nulle ; M >= 0 relève de la
# branche positive, plafond min(4,5 % ; 75 % x 0) = 0 (mesuré le 10 décembre 2026, R 4.3.3).
verifier("branche positive à M = 0 exactement : série à 0 %, plafond 0, plafond_4_5 FALSE",
         identical(anc(serie_36(0, "tme_zero_b5"), "2025-12-31"),
                   data.frame(moyenne_24_mois = 0, plafond = 0, branche = "positive", plafond_4_5 = FALSE,
                              stringsAsFactors = FALSE)))
# fenêtre de 24 mois et décalage : au 2025-01-31, décalage 1, la fenêtre de tme_fictive_b2 va de
# 2023-01 à 2024-12 (mois 2024-10 à 3,2 %) : M = (23 x 3 + 3,2) / 2 400 ; décalage 2 : de 2022-12
# (absent) à 2024-11 : NA ; M = 0 donne la branche positive et un plafond nul.
verifier("plafond_anc_143_12() : fenêtre de 24 mois, premier mois disponible, décalage 2 sur une fenêtre incomplète, M = 0 en branche positive",
         abs(anc(tme, "2025-01-31")$moyenne_24_mois - (23 * 3 + 3.2) / 2400) <= 1e-15 &&
           is.na(ns$plafond_anc_143_12(tme, as.Date("2025-01-31"), 2L, "decalage_publication")$plafond) &&
           identical(anc(serie_36(0, "tme_nul_b5"), "2025-12-31")[c("plafond", "branche")],
                     data.frame(plafond = 0, branche = "positive", stringsAsFactors = FALSE)))
m4_13 <- m4[c(1L, 3L), ]
rownames(m4_13) <- NULL
verifier("plafond_anc_143_12() vectorisée sur date",
         identical(ns$plafond_anc_143_12(tme_v1_03, as.Date(c("2025-12-31", "2023-06-30")), 1L, "decalage_publication"), m4_13))
verifier("plafond_anc_143_12() : série, date ou décalage mal formés : erreur de programmation",
         identical(erreur_de(ns$plafond_anc_143_12(mortalite, as.Date("2025-12-31"), 1L, "decalage_publication")), "erreur") &&
           identical(erreur_de(ns$plafond_anc_143_12(tme, "2025-12-31", 1L, "decalage_publication")), "erreur") &&
           identical(erreur_de(ns$plafond_anc_143_12(tme, as.Date("2025-12-31"), 3L, "decalage_publication")), "erreur"))

ij <- "indemnites_journalieres_en_cours"
l_sa <- ns$indicateur_anc_143_12(tme_v1_03, as.Date("2025-12-31"), 1L, "decalage_publication", 0.02, ij, "incapacite", "societe_assurance")
l_egal <- ns$indicateur_anc_143_12(tme_v1_03, as.Date("2025-12-31"), 1L, "decalage_publication", 0.0225, ij, "incapacite", "societe_assurance")
l_7 <- ns$indicateur_anc_143_12(tme_7, as.Date("2025-12-31"), 1L, "decalage_publication", 0.05, ij, "incapacite", "mutuelle")
l_neg <- ns$indicateur_anc_143_12(tme_moins_04, as.Date("2025-12-31"), 1L, "decalage_publication", 0.001, ij, "incapacite", "institution_prevoyance")
l_na <- ns$indicateur_anc_143_12(tme, as.Date("2024-06-30"), 1L, "decalage_publication", 0.02, ij, "incapacite", "societe_assurance")
mesurer_anc <- function(nom, l) cat("    mesure :", nom, ":", sprintf("%.17g", l$valeur_regle), l$valeur_retenue, l$depassement, l$detail, "\n")
mesurer_anc("SA, v1_03, 2 %", l_sa)
mesurer_anc("mutuelle, 7 %", l_7)
mesurer_anc("IP, -0,4 %", l_neg)
mesurer_anc("b2 au 2024-06-30", l_na)
verifier("ANC_143_12 : une ligne, colonnes COLONNES_INDICATEURS, regle, poste, garantie, plafond et taux retenu ; taux sous le plafond : FALSE",
         nrow(l_sa) == 1L && identical(names(l_sa), ns$COLONNES_INDICATEURS) && identical(l_sa$regle, "ANC_143_12") &&
           identical(l_sa$poste, ij) && identical(l_sa$garantie, "incapacite") &&
           abs(l_sa$valeur_regle - 0.0225) <= 1e-15 && identical(l_sa$valeur_retenue, 0.02) && identical(l_sa$depassement, FALSE))
verifier_egal("ANC_143_12 : detail d'une société d'assurance (branche positive, sans mention d'interprétation)",
              l_sa$detail, "date=2025-12-31;moyenne_24_mois=0.03;branche=positive;plafond_4_5=FALSE;type_organisme=societe_assurance")
verifier("ANC_143_12 : un taux égal au plafond (à 1e-12 près) n'est pas un dépassement",
         identical(l_egal$depassement, FALSE))
verifier_egal("ANC_143_12 : plafond de 4,5 % atteint, dépassement signalé, mutuelle par interprétation ; taux retenu non modifié",
              list(l_7$valeur_regle, l_7$valeur_retenue, l_7$depassement, l_7$detail),
              list(0.045, 0.05, TRUE,
                   "date=2025-12-31;moyenne_24_mois=0.07;branche=positive;plafond_4_5=TRUE;type_organisme=mutuelle;mutuelle_ip_par_interpretation"))
verifier_egal("ANC_143_12 : branche négative (plafond 0), taux positif signalé, institution de prévoyance par interprétation",
              list(l_neg$valeur_regle, l_neg$valeur_retenue, l_neg$depassement, l_neg$detail),
              list(0, 0.001, TRUE,
                   "date=2025-12-31;moyenne_24_mois=-0.004;branche=negative;plafond_4_5=FALSE;type_organisme=institution_prevoyance;mutuelle_ip_par_interpretation"))
verifier_egal("ANC_143_12 : un mois manque : valeur_regle et depassement NA, serie_incomplete, aucun refus",
              list(l_na$valeur_regle, l_na$valeur_retenue, l_na$depassement, l_na$detail),
              list(NA_real_, 0.02, NA,
                   "date=2024-06-30;moyenne_24_mois=NA;branche=NA;plafond_4_5=NA;type_organisme=societe_assurance;serie_incomplete"))
verifier("ANC_143_12 : date multiple, taux absent ou libellé manquant : erreur de programmation",
         identical(erreur_de(ns$indicateur_anc_143_12(tme, as.Date(c("2025-12-31", "2024-12-31")), 1L, "decalage_publication", 0.02, ij, "incapacite", "mutuelle")), "erreur") &&
           identical(erreur_de(ns$indicateur_anc_143_12(tme, as.Date("2025-12-31"), 1L, "decalage_publication", NA_real_, ij, "incapacite", "mutuelle")), "erreur") &&
           identical(erreur_de(ns$indicateur_anc_143_12(tme, as.Date("2025-12-31"), 1L, "decalage_publication", 0.02, ij, "incapacite", NA_character_)), "erreur"))

# --- Fin de la fenêtre des 24 mois de 143-12 (spécification de B5, § 3.1, critères 1 à 4 ; #348) ---

section("tables : fin de la fenêtre des 24 mois de 143-12, mois_clos_arrete et decalage_publication (spécification de B5, § 3.1, #348)")
# Séries fictives à valeurs distinctes par mois (aucune valeur réelle) : `serie_rang_36`, mois i
# (1 à 36, de 2023-01 à 2025-12) à i / 10 % ; `serie_rang_24`, mois i (1 à 24, de 2024-01 à
# 2025-12) à i / 10 %. Moyennes attendues écrites en dur, calculées à la main : fenêtre de
# 2024-01 à 2025-12 sur serie_rang_36, mois 13 à 36, M = 24,5 / 1 000 = 0,0245 ; fenêtre de
# 2023-12 à 2025-11, mois 12 à 35, M = 0,0235 ; serie_rang_24 au 31/12/2025 sous
# mois_clos_arrete, mois 1 à 24, M = 0,0125.
serie_rangs <- function(premier, n, id) {
  rang <- seq.int(0L, n - 1L) + premier
  ns$construire_table(data.frame(mois = sprintf("%04d-%02d", rang %/% 12L, rang %% 12L + 1L),
                                 taux_pourcent = seq_len(n) / 10, stringsAsFactors = FALSE),
                      "serie_tme_mensuelle", id, "fictive", "série fictive, sans source")
}
serie_rang_36 <- serie_rangs(12L * 2023L, 36L, "tme_rangs_36_b5a")
serie_rang_24 <- serie_rangs(12L * 2024L, 24L, "tme_rangs_24_b5a")
anc_f <- function(serie, date, fin, decalage = 1L) ns$plafond_anc_143_12(serie, as.Date(date), decalage, fin)
f_clos <- anc_f(serie_rang_36, "2025-12-31", "mois_clos_arrete")
f_pub <- anc_f(serie_rang_36, "2025-12-31", "decalage_publication")
f_mi <- anc_f(serie_rang_36, "2025-12-15", "mois_clos_arrete")
cat("    mesure : M (clos au 31/12/2025 ; publication, décalage 1, au 31/12/2025 ; clos au 15/12/2025) =",
    sprintf("%.17g", c(f_clos$moyenne_24_mois, f_pub$moyenne_24_mois, f_mi$moyenne_24_mois)), "\n")
verifier_egal("critère 1 : mois_clos_arrete au 31/12/2025, fenêtre de 2024-01 à 2025-12 (mois 13 à 36) : M = 0,0245, plafond 0,018375",
              list(f_clos$moyenne_24_mois, f_clos$plafond), list(0.0245, 0.018375), tolerance = 1e-15)
verifier("critère 1 : la fenêtre sous mois_clos_arrete au 31/12/2025 commence en 2024-01 (série de 2024-01 à 2025-12 seule : complète, M = 0,0125) ; sous decalage_publication, décalage 1, elle demande 2023-12 (NA)",
         abs(anc_f(serie_rang_24, "2025-12-31", "mois_clos_arrete")$moyenne_24_mois - 0.0125) <= 1e-15 &&
           is.na(anc_f(serie_rang_24, "2025-12-31", "decalage_publication")$moyenne_24_mois))
verifier_egal("critère 2 : decalage_publication, décalage 1, au 31/12/2025 : fenêtre de 2023-12 à 2025-11 (mois 12 à 35), M = 0,0235 ; décalage 2 : mois 11 à 34, M = 0,0225",
              list(f_pub$moyenne_24_mois, anc_f(serie_rang_36, "2025-12-31", "decalage_publication", 2L)$moyenne_24_mois),
              list(0.0235, 0.0225), tolerance = 1e-15)
verifier("critère 3 : arrêté en cours de mois (15/12/2025) sous mois_clos_arrete : dernier mois novembre 2025, M = 0,0235 (mois 12 à 35) ; série de 2024-01 à 2025-12 seule : NA (2023-12 demandé)",
         abs(f_mi$moyenne_24_mois - 0.0235) <= 1e-15 &&
           is.na(anc_f(serie_rang_24, "2025-12-15", "mois_clos_arrete")$moyenne_24_mois))
verifier("mois_clos_arrete : 30/11/2025 (dernier jour du mois) et 01/12/2025 (premier jour) finissent en novembre 2025 ; 01/01/2026 en décembre 2025",
         identical(anc_f(serie_rang_36, "2025-11-30", "mois_clos_arrete"), f_mi) &&
           identical(anc_f(serie_rang_36, "2025-12-01", "mois_clos_arrete"), f_mi) &&
           identical(anc_f(serie_rang_36, "2026-01-01", "mois_clos_arrete"), f_clos))
verifier("mois_clos_arrete : `decalage` contrôlé (1 ou 2) mais non lu : décalages 1 et 2, même résultat ; 0 et 3 refusés",
         identical(anc_f(serie_rang_36, "2025-12-31", "mois_clos_arrete", 2L), f_clos) &&
           identical(erreur_de(anc_f(serie_rang_36, "2025-12-31", "mois_clos_arrete", 0L)), "erreur") &&
           identical(erreur_de(anc_f(serie_rang_36, "2025-12-31", "mois_clos_arrete", 3L)), "erreur"))
verifier("mois_clos_arrete vectorisée sur date (31/12/2025 et 15/12/2025)",
         identical(anc_f(serie_rang_36, c("2025-12-31", "2025-12-15"), "mois_clos_arrete"),
                   `rownames<-`(rbind(f_clos, f_mi), NULL)))
verifier("`fin_fenetre` sans valeur par défaut, contrôlé dans la liste fermée : absent, hors liste, NA, multiple ou non chaîne : erreur de programmation",
         identical(names(formals(ns$plafond_anc_143_12)), c("serie", "date", "decalage", "fin_fenetre")) &&
           identical(formals(ns$plafond_anc_143_12)$fin_fenetre, quote(expr = )) &&
           identical(formals(ns$indicateur_anc_143_12)$fin_fenetre, quote(expr = )) &&
           identical(names(formals(ns$indicateur_anc_143_12)),
                     c("serie", "date", "decalage", "fin_fenetre", "taux_retenu", "poste", "garantie", "type_organisme")) &&
           identical(ns$FINS_FENETRE_143_12, c("mois_clos_arrete", "decalage_publication")) &&
           identical(erreur_de(ns$plafond_anc_143_12(serie_rang_36, as.Date("2025-12-31"), 1L)), "erreur") &&
           all(vapply(list("mois_clos", NA_character_, c("mois_clos_arrete", "decalage_publication"), 0L),
                      function(f) identical(erreur_de(anc_f(serie_rang_36, "2025-12-31", f)), "erreur"), NA)) &&
           identical(erreur_de(ns$indicateur_anc_143_12(serie_rang_36, as.Date("2025-12-31"), 1L, "mois_clos", 0.02, ij, "incapacite",
                                                        "mutuelle")), "erreur"))
# Tableau avant / après de l'indicateur (spécification de B5, § 3.1, M8 ; remesuré le
# 11 décembre 2026, R 4.3.3) : avant = decalage_publication, décalage 1 (règle de B5) ; après =
# mois_clos_arrete. Valeurs écrites en dur.
ab <- function(serie, date) c(anc_f(serie, date, "decalage_publication")$plafond, anc_f(serie, date, "mois_clos_arrete")$plafond)
ab_v1 <- vapply(c("2025-12-31", "2024-12-31", "2023-06-30", "2024-06-30", "2025-12-15"), ab, numeric(2L), serie = tme_v1_03)
ab_b2 <- vapply(c("2025-12-31", "2024-12-31"), ab, numeric(2L), serie = tme)
ab_b4 <- vapply(c("2025-12-31", "2024-12-31", "2023-06-30", "2024-06-30"), ab, numeric(2L), serie = tme_b4)
cat("    mesure : avant / après, v1_03 :", sprintf("%.17g", ab_v1), "; b2 :", sprintf("%.17g", ab_b2), "; b4 :", sprintf("%.17g", ab_b4), "\n")
verifier_egal("tableau avant / après (§ 3.1, M8), tme_fictive_v1_03 aux 2025-12-31, 2024-12-31, 2023-06-30, 2024-06-30, 2025-12-15 : 0,0225 / 0,0225 ; 0,0225 / 0,0225 ; 0,014375 / 0,015 ; 0,021875 / 0,0225 ; 0,0225 / 0,0225",
              unname(ab_v1), matrix(c(0.0225, 0.0225, 0.0225, 0.0225, 0.014375, 0.015, 0.021875, 0.0225, 0.0225, 0.0225), 2L),
              tolerance = 1e-15)
verifier_egal("tableau avant / après (§ 3.1, M8), tme_fictive_b2 aux 2025-12-31 et 2024-12-31 : 0,022375 / 0,022375 ; NA / 0,0225625 (fenêtre devenue complète)",
              unname(ab_b2), matrix(c(0.022375, 0.022375, NA, 0.0225625), 2L), tolerance = 1e-15)
verifier_egal("tableau avant / après (§ 3.1, M8), tme_fictive_b4 aux 2025-12-31, 2024-12-31, 2023-06-30, 2024-06-30 : 0,015 partout",
              unname(ab_b4), matrix(0.015, 2L, 4L), tolerance = 1e-15)
l_clos <- ns$indicateur_anc_143_12(tme, as.Date("2024-12-31"), 1L, "mois_clos_arrete", 0.02, ij, "incapacite", "societe_assurance")
l_pub <- ns$indicateur_anc_143_12(tme, as.Date("2024-12-31"), 1L, "decalage_publication", 0.02, ij, "incapacite", "societe_assurance")
mesurer_anc("b2 au 2024-12-31, mois_clos_arrete", l_clos)
verifier_egal("ANC_143_12 sous mois_clos_arrete (tme_fictive_b2 au 2024-12-31) : plafond 0,0225625, taux retenu 0,02 non modifié, pas de dépassement ; detail de la lettre du § 3, inchangée (aucune mention de la fin de fenêtre)",
              list(l_clos$valeur_regle, l_clos$valeur_retenue, l_clos$depassement, l_clos$detail),
              list(0.0225625, 0.02, FALSE,
                   "date=2024-12-31;moyenne_24_mois=0.0300833333333333;branche=positive;plafond_4_5=FALSE;type_organisme=societe_assurance"),
              tolerance = 1e-15)
verifier_egal("ANC_143_12 sous decalage_publication (même cas) : serie_incomplete, valeur_regle et depassement NA",
              list(l_pub$valeur_regle, l_pub$depassement, l_pub$detail),
              list(NA_real_, NA,
                   "date=2024-12-31;moyenne_24_mois=NA;branche=NA;plafond_4_5=NA;type_organisme=societe_assurance;serie_incomplete"))
# Critère 4 (§ 3.1, M8) : decalage_publication_mois garde son domaine 1 ou 2 pour A132-1 et R132-3-1.
verifier("critère 4 : plafond_a132_1() et minimum_r132_3_1() refusent un décalage 0 (erreur de programmation)",
         identical(erreur_de(ns$plafond_a132_1(tme_v1_03, as.Date("2025-12-31"), "periodique", TRUE, 0L)), "erreur") &&
           identical(erreur_de(ns$minimum_r132_3_1(tme_v1_03, 2025, 0)), "erreur") &&
           identical(erreur_de(ns$minimum_r132_3_1(tme_v1_03, 2025, 0L)), "erreur"))

verifier("règle de 0r citée dans le commentaire de plafond_anc_143_12() (R/tables.R)",
         any(grepl("75% du taux moyen au cours des vingt-quatre derniers mois des emprunts de",
                   readLines(file.path(racine, "R", "tables.R"), warn = FALSE), fixed = TRUE, useBytes = TRUE)))

# --- Format lx_generation (spécification de B4, § A.2 à A.10, #279) ---------------------------

section("tables : format lx_generation, domaine, hors domaine (spécification de B4, § A.2 à A.10, #279)")

# Table generation_fictive_b4 (spécification de B4, § A.9) : table fictive, sans source (tests
# B4) ; statut fictive. Lignes 1 à 5 : génération 1950 ; 6 à 11 : 1951 ; 12 à 18 : 1952.
PROVENANCE_GENERATION <- "table fictive, sans source (tests B4)"
df_generation <- data.frame(generation = rep(1950:1952, c(5L, 6L, 7L)), age = c(72:76, 71:76, 70:76),
                            lx = c(100000, 97000, 93120, 88464, 82272, 100000, 97500, 94575, 91077, 86978, 82281,
                                   100000, 98000, 95550, 92683, 0, 0, 0))
generation <- ns$construire_table(df_generation, "lx_generation", "generation_fictive_b4", "fictive",
                                  PROVENANCE_GENERATION)
# Valeurs mesurées (M6 de la spécification de B4, § A.9, %.15g) : écrites en dur.
EMPREINTE_GENERATION_FICTIVE <- "2c6e715fe06881fcef7668563250af76"
Q_GENERATION <- matrix(c(NA, NA, 0.03, 0.04, 0.05, 0.0699945740640261,
                         NA, 0.025, 0.03, 0.0369865186360032, 0.0450058741504441, 0.0540021614661179,
                         0.02, 0.025, 0.0300052328623758, 1, NA, NA), nrow = 6L)
verifier_egal("table_provie de generation_fictive_b4 : forme de l'ADR 0010, point 15 ; axes age 70:75 puis generation 1950:1952, pas an, empreinte en dur",
              list(names(generation), generation$nature, generation$axes, generation$pas, generation$statut,
                   generation$origine, dim(generation$valeurs)),
              list(c("identifiant", "nature", "axes", "pas", "valeurs", "statut", "origine"), "mortalite",
                   list(age = 70:75, generation = 1950:1952), "an", "fictive",
                   list(format_natif = "lx_generation", provenance = PROVENANCE_GENERATION,
                        conversion = "convertir_lx_qx_generation", empreinte = EMPREINTE_GENERATION_FICTIVE),
                   c(6L, 3L)))
verifier("matrice q de generation_fictive_b4 (§ A.9) : NA aux mêmes cellules (hors domaine), valeurs à 1e-15 près",
         identical(is.na(generation$valeurs), is.na(Q_GENERATION)) &&
           all(abs(generation$valeurs - Q_GENERATION) <= 1e-15, na.rm = TRUE))
verifier("contrôle croisé (§ A.9) : survie de la génération 1951 depuis 71, produit des (1 - q), égale à l/l(71) à 1e-15 près",
         all(abs(cumprod(1 - generation$valeurs[2:6, 2L]) - c(97500, 94575, 91077, 86978, 82281) / 1e5) <= 1e-15))
verifier("une seule implémentation (G1) : chaque colonne de la matrice q = convertir_lx_qx() de la génération, à l'identique",
         all(vapply(1950:1952, function(g) {
           k <- df_generation$generation == g
           c1 <- ns$convertir_lx_qx(df_generation$age[k], df_generation$lx[k])
           v <- generation$valeurs[, g - 1949L]
           identical(v[!is.na(v)], as.vector(c1$valeurs)) && identical(generation$axes$age[!is.na(v)], c1$axes$age)
         }, NA)))
seconde_voie_g <- ns$empreinte(c(ns$ecrire_valeurs("generation", "octets"), ns$ecrire_valeurs(df_generation$generation, "octets"),
                                 ns$ecrire_valeurs("age", "octets"), ns$ecrire_valeurs(df_generation$age, "octets"),
                                 ns$ecrire_valeurs("lx", "octets"), ns$ecrire_valeurs(df_generation$lx, "octets")))
verifier("empreinte de generation_fictive_b4 : règle inchangée (nom puis valeurs de chaque colonne, ordre du format), égale à la seconde voie",
         identical(seconde_voie_g, EMPREINTE_GENERATION_FICTIVE))
# lecture générique (critère 6 du § A.10) : lire_table() lit lx_generation par formats_tables()
lue_g <- lire_table(fichier_csv(c("generation,age,lx",
                                  paste(df_generation$generation, df_generation$age, sprintf("%.0f", df_generation$lx),
                                        sep = ","))),
                    "lx_generation", "generation_fictive_b4", "fictive", PROVENANCE_GENERATION)
verifier("lire_table() lit lx_generation (lecture générique de formats_tables()) : même objet que construit en mémoire",
         identical(lue_g, generation))
verifier_refus("lx_generation, colonne generation en double (mémoire) : type_incompatible, sans conversion",
               ns$construire_table(transform(df_generation, generation = as.double(generation)), "lx_generation", "g",
                                   "fictive", "x"), "type_incompatible")
verifier_refus("lx_generation, colonnes dans un autre ordre (fichier) : format_table_inconnu",
               lire_table(fichier_csv(c("age,generation,lx", "72,1950,100000", "73,1950,97000")), "lx_generation", "g",
                          "fictive", "x"), "format_table_inconnu")

# probabilite() à deux axes (§ A.6 et § A.9) : points (77, 1950) hors age ; (72, 1949) hors
# generation ; (77, 1950) répété ; (76, 1953) ramené sur (75, 1952), cellule NA : hors domaine ;
# (74, 1952) dans les axes, cellule NA : hors domaine
age_g <- c(77L, 72L, 77L, 76L, 74L)
gen_g <- c(1950L, 1949L, 1950L, 1953L, 1952L)
p_dv <- ns$probabilite(generation, age = age_g, generation = gen_g, hors_axes = "derniere_valeur")
p_rf <- ns$probabilite(generation, age = age_g, generation = gen_g, hors_axes = "refus")
verifier_egal("probabilite() à deux axes, derniere_valeur : cellule ramenée hors des axes, NA hors domaine ; attributs hors_axes 1 2 3 et hors_domaine 4 5",
              list(sprintf("%.15g", p_dv), attributes(p_dv)),
              list(c("0.0699945740640261", "0.03", "0.0699945740640261", "NA", "NA"),
                   list(hors_axes = 1:3, hors_domaine = 4:5)))
verifier_egal("probabilite() à deux axes, refus : cinq NA ; attributs hors_axes 1 2 3 et hors_domaine 4 5",
              list(as.vector(p_rf), attributes(p_rf)), list(rep(NA_real_, 5L), list(hors_axes = 1:3, hors_domaine = 4:5)))
verifier("probabilite() à deux axes, points hors des axes sans hors_axes déclaré : erreur (inchangée)",
         identical(erreur_de(ns$probabilite(generation, age = age_g, generation = gen_g)), "erreur"))
p_hd <- ns$probabilite(generation, age = 74L, generation = 1952L)
verifier_egal("point seul (74, 1952) hors domaine sans déclaration : NA, hors_axes integer(0), hors_domaine 1L, aucune erreur",
              list(as.vector(p_hd), attributes(p_hd)), list(NA_real_, list(hors_axes = integer(0), hors_domaine = 1L)))
# à un axe, aucun classement hors domaine (§ A.5 et § A.6 : rendu inchangé) : sur une table à
# un axe faite à la main avec une cellule NA, le point ramené sur elle reste hors des axes
un_axe_na <- structure(list(axes = list(age = 1:3), valeurs = array(c(0.1, 0.2, NA), 3L)), class = "table_provie")
p_1na <- ns$probabilite(un_axe_na, age = c(4L, 1L), hors_axes = "derniere_valeur")
verifier_egal("table à un axe : aucun classement hors domaine ; point ramené sur une cellule NA compté hors des axes, seul attribut hors_axes",
              list(as.vector(p_1na), attributes(p_1na)), list(c(NA, 0.1), list(hors_axes = 1L)))
p_in <- ns$probabilite(generation, age = c(71L, 73L), generation = c(1951L, 1952L))
verifier("points dans le domaine, sans déclaration : valeurs lues (0,025 et 1 à 1e-15 près), attributs hors_axes et hors_domaine vides",
         all(abs(as.vector(p_in) - c(0.025, 1)) <= 1e-15) &&
           identical(attributes(p_in), list(hors_axes = integer(0), hors_domaine = integer(0))))
# un point sous le premier âge de sa génération n'est jamais lu à la cellule voisine (aucune
# extrapolation dans le passé, § A.6) : (70, 1950) dans les axes, cellule NA
verifier_egal("point (70, 1950), sous le premier âge défini de sa génération : hors domaine, NA, même sous derniere_valeur",
              list(as.vector(ns$probabilite(generation, age = 70L, generation = 1950L, hors_axes = "derniere_valeur")),
                   attr(ns$probabilite(generation, age = 70L, generation = 1950L, hors_axes = "derniere_valeur"),
                        "hors_domaine")),
              list(NA_real_, 1L))
pts_g <- list(age = age_g, generation = gen_g)
h_g <- ns$indicateur_hors_axes(generation, pts_g, p_dv, "mortalite_conjoint_cs", "id_dossier", "DC1", "rentes_en_service",
                               "rente_conjoint")
verifier_egal("lignes d'indicateur sous derniere_valeur (§ A.9) : axe age (2 points, valeurs=77), axe generation (1 point, valeurs=1949) ; les points hors domaine ne comptent pas",
              list(h_g$regle, h_g$poste, h_g$garantie, h_g$valeur_regle, h_g$valeur_retenue, h_g$depassement, h_g$detail),
              list(rep("hors_axes_derniere_valeur", 2L), rep("rentes_en_service", 2L), rep("rente_conjoint", 2L),
                   c(NA_real_, NA_real_), c(2, 1), c(TRUE, TRUE),
                   c("usage=mortalite_conjoint_cs;identifiant=generation_fictive_b4;id_dossier=DC1;axe=age;valeurs=77",
                     "usage=mortalite_conjoint_cs;identifiant=generation_fictive_b4;id_dossier=DC1;axe=generation;valeurs=1949")))

# Refus du § A.4, un par contrainte, dans l'ordre ; message « table <id> (format
# lx_generation) : <contrainte>, ligne <k> » ; chaque variante viole aussi, quand c'est
# possible, une contrainte suivante, pour éprouver l'ordre des contrôles.
refus_generation <- function(nom, df, contrainte, ligne) {
  r <- refus_de(ns$construire_table(df, "lx_generation", "g4", "fictive", "x"))
  attendu <- paste0("table g4 (format lx_generation) : ", contrainte, if (!is.na(ligne)) paste0(", ligne ", ligne) else "")
  verifier_egal(paste0("lx_generation, refus ", nom), list(r$motif, conditionMessage(r)),
                list("format_table_inconnu", attendu))
}
variante <- function(colonne, lignes, valeurs) { d <- df_generation; d[[colonne]][lignes] <- valeurs; d }
refus_generation("1 : une seule ligne", df_generation[1L, ], "au moins deux lignes attendues", NA)
refus_generation("2 : génération manquante (ligne 3)", variante("generation", 3L, NA_integer_),
                 "g\u00e9n\u00e9ration manquante", 3L)
refus_generation("3 : âge manquant (ligne 4)", variante("age", 4L, NA_integer_), "\u00e2ge manquant", 4L)
refus_generation("4 : génération 1951 absente (ligne 6)", df_generation[-(6:11), ],
                 "g\u00e9n\u00e9rations enti\u00e8res cons\u00e9cutives croissantes attendues", 6L)
refus_generation("4 : générations décroissantes (ligne 6)", variante("generation", 6:11, 1949L),
                 "g\u00e9n\u00e9rations enti\u00e8res cons\u00e9cutives croissantes attendues", 6L)
# générations extrêmes (réserve m1 de l'audit du rang 2, #279) : l'écart calculé en entiers
# débordait (avertissement d'integer overflow, erreur ordinaire sous warn = 2) au lieu du refus
# nommé ; une erreur ordinaire est rendue ici en texte, pour que le test échoue sans
# interrompre le fichier
extremes <- function(g) data.frame(generation = g, age = c(0L, 1L), lx = c(100, 90))
for (g in list(c(-2147483647L, 2147483647L), c(2147483647L, -2147483647L))) {
  r <- tryCatch({ ns$construire_table(extremes(g), "lx_generation", "g4", "fictive", "x"); "aucun refus" },
                refus_provie = function(e) list(e$motif, conditionMessage(e)),
                error = function(e) paste("erreur ordinaire :", conditionMessage(e)))
  verifier_egal(paste0("lx_generation, refus 4 : générations ", g[1L], " puis ", g[2L], ", sans débordement entier (ligne 2)"),
                r, list("format_table_inconnu", paste0("table g4 (format lx_generation) : g\u00e9n\u00e9rations enti\u00e8res ",
                                                        "cons\u00e9cutives croissantes attendues, ligne 2")))
}
refus_generation("5 : génération 1951 réduite à un âge (ligne 6)", df_generation[-(7:11), ],
                 "au moins deux \u00e2ges par g\u00e9n\u00e9ration", 6L)
refus_generation("6 : âge négatif (ligne 12, avant le saut d'âges de la ligne 13)", variante("age", 12L, -1L),
                 "\u00e2ge n\u00e9gatif", 12L)
refus_generation("7 : âge 74 de 1950 retiré (ligne 3)", df_generation[-3L, ],
                 "\u00e2ges entiers cons\u00e9cutifs croissants attendus (par g\u00e9n\u00e9ration)", 3L)
refus_generation("7 : âge en double dans 1952 (ligne 14)", variante("age", 14L, 71L),
                 "\u00e2ges entiers cons\u00e9cutifs croissants attendus (par g\u00e9n\u00e9ration)", 14L)
refus_generation("8 : lx non fini (ligne 9)", variante("lx", 9L, Inf), "lx manquant ou non fini", 9L)
refus_generation("8 : lx manquant (ligne 2)", variante("lx", 2L, NA_real_), "lx manquant ou non fini", 2L)
refus_generation("9 : lx négatif (ligne 18)", variante("lx", 18L, -1), "lx n\u00e9gatif", 18L)
refus_generation("10 : premier lx de 1951 nul (ligne 6, avant la hausse de la ligne 7)", variante("lx", 6L, 0),
                 "premier lx de la g\u00e9n\u00e9ration nul ; strictement positif attendu", 6L)
refus_generation("11 : lx de 1951 à 72 porté à 100001 (ligne 7)", variante("lx", 7L, 100001),
                 "lx croissant ; non croissant attendu (par g\u00e9n\u00e9ration)", 7L)
verifier("lx_generation : passage de génération sans contrainte d'âge ni de lx entre générations (1950 finit à 76 et 82272, 1951 repart à 71 et 100000)",
         is.null(refus_de(ns$construire_table(df_generation, "lx_generation", "g4", "fictive", "x"))))

# --- (2.5) Aucune table embarquée -----------------------------------------------------------

section("tables : aucune table embarquée (critère 2.5)")

verifier("aucun fichier sous inst/extdata/tables/ ni inst/extdata/taux/ (dépôt et package installé)",
         length(list.files(file.path(racine, "inst", "extdata", c("tables", "taux")), recursive = TRUE, all.files = TRUE)) == 0L &&
           !dir.exists(file.path(racine, "inst", "extdata", "tables")) &&
           !dir.exists(file.path(racine, "inst", "extdata", "taux")) &&
           identical(system.file("extdata", "tables", package = "provie"), "") &&
           identical(system.file("extdata", "taux", package = "provie"), ""))
espace <- readLines(file.path(racine, "NAMESPACE"))
verifier("charger_table() absent du NAMESPACE et du package",
         !any(grepl("charger_table", espace[!grepl("^#", espace)], fixed = TRUE)) &&
           !("charger_table" %in% getNamespaceExports("provie")) && !exists("charger_table", envir = ns, inherits = FALSE))
verifier("exports du § 3.7 : lire_table() et formats_tables() ; le reste du module n'est pas exporté",
         all(c("lire_table", "formats_tables") %in% getNamespaceExports("provie")) &&
           !any(c("construire_table", "probabilite", "resoudre_tables", "minimum_r132_3_1", "plafond_a132_1",
                  "indicateur_r132_3_1", "indicateur_a132_1", "convertir_lx_qx", "convertir_pourcent",
                  "convertir_lx_qx_generation", "convertir_maintien", "convertir_passage",
                  "controle_passage_maintien", "plafond_anc_143_12", "indicateur_anc_143_12") %in%
                  getNamespaceExports("provie")))
verifier("statuts et hors_axes du plan : listes tenues par tables (STATUTS_TABLE, HORS_AXES)",
         identical(ns$STATUTS_TABLE, c("homologuee", "certifiee", "experience", "loi_anc", "fictive")) &&
           identical(ns$HORS_AXES, c("refus", "derniere_valeur")))

# --- Admission par les axes (#294) ----------------------------------------------------------

section("tables : admission d'une table par les formes d'axes de l'usage (#294 ; ADR 0014, point 15, annotation du rang 0 de B4r ; spécification de B4, § B.25)")
# Tables mortalite_fictive_b2 (axe age) et generation_fictive_b4 (axes age, generation) des
# sections précédentes ; formes admises de usages_tables.csv (M1109).
empreinte_g <- generation$origine$empreinte
entree_m <- list(identifiant = "mortalite_fictive_b2", empreinte = empreinte_m, statut = "fictive", hors_axes = "refus")
entree_g <- list(identifiant = "generation_fictive_b4", empreinte = empreinte_g, statut = "fictive", hors_axes = "refus")
recues_ax <- list(mortalite_fictive_b2 = mortalite, generation_fictive_b4 = generation, tme_fictive_b2 = tme)
usage_ax <- function(usage, garantie, axes) {
  data.frame(usage = usage, garantie = garantie, nature = "mortalite", axes = axes, pas = "an", stringsAsFactors = FALSE)
}
r <- refus_de(ns$resoudre_tables(list(mortalite_tarif = entree_g), recues_ax, usage_ax("mortalite_tarif", "deces", "age")))
verifier("table lx_generation déclarée pour mortalite_tarif (forme age) : plan_invalide qui nomme l'usage, la table, ses axes et les formes admises",
         !is.null(r) && identical(r$motif, "plan_invalide") && identical(r$usage, "mortalite_tarif") &&
           identical(r$recu, "generation_fictive_b4") && identical(r$attendu, "tables$mortalite_tarif$identifiant") &&
           identical(conditionMessage(r),
                     paste0("plan : tables$mortalite_tarif : la table generation_fictive_b4 a pour axes age, generation ;",
                            " formes admises pour l'usage : age")))
verifier_egal("forme admise acceptée pour chaque usage du catalogue : mortalite_tarif (age), mortalite_conjoint_cs et mortalite_handicape (age, puis age et generation) ; table rendue telle quelle",
              list(ns$resoudre_tables(list(mortalite_tarif = entree_m), recues_ax, usage_ax("mortalite_tarif", "deces", "age"))$tables,
                   ns$resoudre_tables(list(mortalite_conjoint_cs = entree_m), recues_ax,
                                      usage_ax("mortalite_conjoint_cs", "rente_conjoint", "age|age;generation"))$tables,
                   ns$resoudre_tables(list(mortalite_conjoint_cs = entree_g), recues_ax,
                                      usage_ax("mortalite_conjoint_cs", "rente_conjoint", "age|age;generation"))$tables,
                   ns$resoudre_tables(list(mortalite_handicape = entree_m), recues_ax,
                                      usage_ax("mortalite_handicape", "rente_education", "age|age;generation"))$tables,
                   ns$resoudre_tables(list(mortalite_handicape = entree_g), recues_ax,
                                      usage_ax("mortalite_handicape", "rente_education", "age|age;generation"))$tables),
              list(list(mortalite_tarif = mortalite), list(mortalite_conjoint_cs = mortalite), list(mortalite_conjoint_cs = generation),
                   list(mortalite_handicape = mortalite), list(mortalite_handicape = generation)))
# remariage (nature incidence, forme age) : aucun format natif de nature incidence (formats_tables()) ;
# table d'axe age construite en mémoire depuis mortalite_fictive_b2, nature incidence
incidence <- mortalite
incidence$identifiant <- "incidence_fictive_294"
incidence$nature <- "incidence"
entree_i <- list(identifiant = "incidence_fictive_294", empreinte = empreinte_m, statut = "fictive", hors_axes = "refus")
incidence_g <- generation
incidence_g$identifiant <- "incidence_generation_294"
incidence_g$nature <- "incidence"
u_rem <- data.frame(usage = "remariage", garantie = "rente_conjoint", nature = "incidence", axes = "age", pas = "an",
                    stringsAsFactors = FALSE)
r <- refus_de(ns$resoudre_tables(list(remariage = list(identifiant = "incidence_generation_294", empreinte = empreinte_g,
                                                       statut = "fictive", hors_axes = "refus")),
                                 list(incidence_generation_294 = incidence_g), u_rem))
verifier("remariage (forme age) : table d'axe age admise ; table par génération refusée (plan_invalide, usage nommé)",
         identical(ns$resoudre_tables(list(remariage = entree_i), list(incidence_fictive_294 = incidence), u_rem)$tables,
                   list(remariage = incidence)) &&
           !is.null(r) && identical(r$motif, "plan_invalide") && identical(r$usage, "remariage") &&
           grepl("formes admises pour l'usage : age$", conditionMessage(r)))
r <- refus_de(ns$resoudre_tables(list(serie_tme = list(identifiant = "tme_fictive_b2", empreinte = empreinte_s, statut = "fictive",
                                                       hors_axes = "refus", decalage_publication_mois = 1L)),
                                 recues_ax, data.frame(usage = "serie_tme", garantie = "deces", nature = "taux", axes = "age",
                                                       pas = NA_character_, stringsAsFactors = FALSE)))
verifier("forme absente de la colonne : série d'axe date sous une forme age : plan_invalide, axes et forme nommés",
         !is.null(r) && identical(r$motif, "plan_invalide") && identical(r$usage, "serie_tme") &&
           grepl("a pour axes date ; formes admises pour l'usage : age$", conditionMessage(r)))
# loi déclarée par sexe : résolue sous « <usage>/F » et « <usage>/M », chaque table contrôlée
u_sexe <- usage_ax(c("mortalite_conjoint_cs/F", "mortalite_conjoint_cs/M"), "rente_conjoint", "age|age;generation")
u_sexe_age <- usage_ax(c("mortalite_conjoint_cs/F", "mortalite_conjoint_cs/M"), "rente_conjoint", "age")
r <- refus_de(ns$resoudre_tables(list("mortalite_conjoint_cs/F" = entree_m, "mortalite_conjoint_cs/M" = entree_g), recues_ax, u_sexe_age))
verifier("loi déclarée par sexe : deux tables admises acceptées ; sous la forme age seule, la table M par génération est refusée et nommée (la table F, admise, ne masque pas l'autre)",
         identical(ns$resoudre_tables(list("mortalite_conjoint_cs/F" = entree_m, "mortalite_conjoint_cs/M" = entree_g), recues_ax,
                                      u_sexe)$tables,
                   list("mortalite_conjoint_cs/F" = mortalite, "mortalite_conjoint_cs/M" = generation)) &&
           !is.null(r) && identical(r$motif, "plan_invalide") && identical(r$usage, "mortalite_conjoint_cs/M") &&
           identical(r$recu, "generation_fictive_b4"))
r <- refus_de(ns$resoudre_tables(list(mortalite_tarif = entree_g), recues_ax,
                                 rbind(usage_ax("mortalite_tarif", "deces", "age|age;generation"),
                                       usage_ax("mortalite_tarif", "autre", "age"))))
verifier("usage lu par deux garanties aux formes différentes : la table doit être admise par chacune (refus sous la forme age)",
         !is.null(r) && identical(r$motif, "plan_invalide") && grepl("formes admises pour l'usage : age$", conditionMessage(r)))
# cas symétrique : la forme restrictive porte sur la garantie triée en second (deces avant
# rente_conjoint, tri radix), pour que chaque garantie soit contrôlée et non la seule première
r <- refus_de(ns$resoudre_tables(list(mortalite_tarif = entree_g), recues_ax,
                                 rbind(usage_ax("mortalite_tarif", "rente_conjoint", "age"),
                                       usage_ax("mortalite_tarif", "deces", "age|age;generation"))))
verifier("usage lu par deux garanties, forme restrictive sur la garantie triée en second : refus sous la forme age",
         !is.null(r) && identical(r$motif, "plan_invalide") && grepl("formes admises pour l'usage : age$", conditionMessage(r)))
verifier_egal("usages_exiges sans colonne axes : erreur de programmation (data.frame (usage, garantie, nature, axes) exigé)",
              erreur_de(ns$resoudre_tables(plan_tables, recues, usages[, c("usage", "garantie", "nature")])), "erreur")

# --- Formats natifs des lois de l'ANC (spécification de B5, § 2, #343) ------------------------

section("tables : formats anc_600_3 et anc_600_4, conversions, ligne ouverte (spécification de B5, § 2.2 et § 2.3, #343, critères 1 et 2)")
# Lois fictives maintien_fictif_b5 et passage_fictif_b5 (spécification de B5, § 7.1) :
# tests/b5_lois.R, littéraux, statut fictive ; AUCUNE VALEUR DES LOIS DE L'ANC (M1181).
source(file.path(racine, "tests", "b5_lois.R"))
df_maintien <- b5_maintien_fictif()
df_passage <- b5_passage_fictif()
maintien_b5 <- ns$construire_table(df_maintien, "anc_600_3", "maintien_fictif_b5", "fictive", PROVENANCE_LOIS_B5)
passage_b5 <- ns$construire_table(df_passage, "anc_600_4", "passage_fictif_b5", "fictive", PROVENANCE_LOIS_B5)
# Empreintes mesurées le 10 décembre 2026 (R 4.3.3) : écrites en dur.
EMPREINTE_MAINTIEN_B5 <- "a0d1e479699e62c9fd1a83274d946745"
EMPREINTE_PASSAGE_B5 <- "84526e2708056799f762a81eabfa3443"
verifier_egal("formats_tables() : anc_600_3 (age;m0;...;m36, integer puis 37 numeric) et anc_600_4 (age;m0;...;m35, integer puis 36 numeric), natures maintien et passage",
              as.list(ft[ft$format %in% c("anc_600_3", "anc_600_4"), c("format", "nature", "colonnes", "types", "conversion")]),
              list(format = c("anc_600_3", "anc_600_4"), nature = c("maintien", "passage"),
                   colonnes = c(paste(c("age", paste0("m", 0:36)), collapse = ";"), paste(c("age", paste0("m", 0:35)), collapse = ";")),
                   types = c(paste(c("integer", rep("numeric", 37L)), collapse = ";"), paste(c("integer", rep("numeric", 36L)), collapse = ";")),
                   conversion = c("convertir_maintien", "convertir_passage")))
verifier("descriptions de anc_600_3 et anc_600_4 : disposition publiée, première ligne ouverte portée par le format (« ou moins » non porté par le fichier)",
         all(grepl("premi\u00e8re ligne ouverte vers le bas", ft$description[4:5], fixed = TRUE)) &&
           grepl("\u00ab 23 ans ou moins \u00bb", ft$description[4L], fixed = TRUE) &&
           grepl("\u00ab 20 ans ou moins \u00bb", ft$description[5L], fixed = TRUE) &&
           grepl("effectif originel de 10 000", ft$description[5L], fixed = TRUE))
verifier_egal("table_provie de maintien_fictif_b5 : nature maintien, axes age 0:66 (première ligne ouverte) puis anciennete 0:35, pas mois, statut fictive, empreinte en dur",
              list(names(maintien_b5), maintien_b5$nature, maintien_b5$axes, maintien_b5$pas, maintien_b5$statut, maintien_b5$origine,
                   dim(maintien_b5$valeurs)),
              list(c("identifiant", "nature", "axes", "pas", "valeurs", "statut", "origine"), "maintien",
                   list(age = 0:66, anciennete = 0:35), "mois", "fictive",
                   list(format_natif = "anc_600_3", provenance = PROVENANCE_LOIS_B5, conversion = "convertir_maintien",
                        empreinte = EMPREINTE_MAINTIEN_B5), c(67L, 36L)))
verifier_egal("table_provie de passage_fictif_b5 : nature passage, axes age 0:61 puis anciennete 0:35, pas mois, statut fictive, empreinte en dur",
              list(passage_b5$nature, passage_b5$axes, passage_b5$pas, passage_b5$statut, passage_b5$origine, dim(passage_b5$valeurs)),
              list("passage", list(age = 0:61, anciennete = 0:35), "mois", "fictive",
                   list(format_natif = "anc_600_4", provenance = PROVENANCE_LOIS_B5, conversion = "convertir_passage",
                        empreinte = EMPREINTE_PASSAGE_B5), c(62L, 36L)))
seconde_voie_b5 <- ns$empreinte(do.call(c, lapply(names(df_maintien), function(k) {
  c(ns$ecrire_valeurs(k, "octets"), ns$ecrire_valeurs(df_maintien[[k]], "octets"))
})))
verifier("empreinte de maintien_fictif_b5 : règle inchangée (nom puis valeurs de chaque colonne, ordre du format), égale à la seconde voie",
         identical(seconde_voie_b5, EMPREINTE_MAINTIEN_B5))
p_b5 <- ns$probabilite(maintien_b5, age = c(23L, 40L), anciennete = c(0L, 0L))
cat("    mesure : p(23, 0), p(40, 0) =", sprintf("%.17g", p_b5), "\n")
verifier("critère 2 : p(23, 0) = 0,8 et p(40, 0) = 0,783 à 1e-15 près (probabilite() à deux axes age, anciennete, sans changement de code)",
         all(abs(as.vector(p_b5) - c(0.8, 0.783)) <= 1e-15) &&
           identical(attributes(p_b5), list(hors_axes = integer(0), hors_domaine = integer(0))))
l_b5 <- unname(as.matrix(df_maintien[-1L]))
verifier("conversion de 600-3 : p(x, m) = l(x, m + 1) / l(x, m) pour les âges 23 à 66 et m 0 à 35, à 1e-15 près",
         all(abs(maintien_b5$valeurs[24:67, ] - l_b5[, -1L] / l_b5[, -37L]) <= 1e-15))
verifier("une seule implémentation (G1) : chaque ligne de la loi de maintien = 1 - convertir_lx_qx() de la ligne publiée, à l'identique",
         all(vapply(seq_len(nrow(l_b5)), function(i) {
           identical(maintien_b5$valeurs[23L + i, ], 1 - as.vector(ns$convertir_lx_qx(0:36, l_b5[i, ])$valeurs))
         }, NA)))
verifier("première ligne ouverte (§ 2.2) : p(18, m) = p(23, m) et p(0, m) = p(23, m) pour tout m, à l'identique ; aucun point hors des axes",
         identical(as.vector(ns$probabilite(maintien_b5, age = rep(18L, 36L), anciennete = 0:35)), maintien_b5$valeurs[24L, ]) &&
           identical(maintien_b5$valeurs[1L, ], maintien_b5$valeurs[24L, ]) &&
           identical(attr(ns$probabilite(maintien_b5, age = 0:22, anciennete = rep(0L, 23L)), "hors_axes"), integer(0)))
f_b5 <- unname(as.matrix(df_passage[-1L]))
verifier("conversion de 600-4 : valeur f(x, m) / 10 000 (flux rapporté à l'effectif originel), âges 20 à 61, à l'identique ; p(18, m) = p(20, m)",
         identical(passage_b5$valeurs[21:62, ], f_b5 / 10000) &&
           identical(as.vector(ns$probabilite(passage_b5, age = rep(18L, 36L), anciennete = 0:35)), f_b5[1L, ] / 10000))
# lecture générique : lire_table() lit les deux formats par formats_tables()
ecrire_tableau <- function(df) {
  fichier_csv(c(paste(names(df), collapse = ","),
                apply(df, 1L, function(r) paste(c(sprintf("%d", as.integer(r[1L])), sprintf("%.15g", r[-1L])), collapse = ","))))
}
verifier("lire_table() lit anc_600_3 et anc_600_4 (lecture générique de formats_tables()) : même objet que construit en mémoire",
         identical(lire_table(ecrire_tableau(df_maintien), "anc_600_3", "maintien_fictif_b5", "fictive", PROVENANCE_LOIS_B5),
                   maintien_b5) &&
           identical(lire_table(ecrire_tableau(df_passage), "anc_600_4", "passage_fictif_b5", "fictive", PROVENANCE_LOIS_B5),
                     passage_b5))
lignes_vide <- c(paste(names(df_maintien), collapse = ","),
                 apply(df_maintien[1:3, ], 1L, function(r) paste(c(sprintf("%d", as.integer(r[1L])), sprintf("%.15g", r[-1L])),
                                                               collapse = ",")))
lignes_vide[4L] <- sub("^((?:[^,]*,){6})[^,]*", "\\1", lignes_vide[4L], perl = TRUE)
r <- refus_de(lire_table(fichier_csv(lignes_vide), "anc_600_3", "a3", "fictive", "x"))
verifier_egal("lire_table() : cellule vide du tableau (ligne 3, colonne m5) : refus format_table_inconnu, aucune valeur supposée (tableau rectangulaire)",
              list(r$motif, conditionMessage(r), r$colonne),
              list("format_table_inconnu", "table a3 (format anc_600_3) : effectif manquant ou non fini (colonne m5), ligne 3", "m5"))
verifier_refus("anc_600_3, âge en double (mémoire) : type_incompatible, sans conversion",
               ns$construire_table(transform(df_maintien, age = as.double(age)), "anc_600_3", "a3", "fictive", "x"),
               "type_incompatible")
verifier_refus("anc_600_4, colonne m36 en trop : format_table_inconnu",
               ns$construire_table(cbind(df_passage, m36 = 0), "anc_600_4", "a4", "fictive", "x"), "format_table_inconnu")
verifier("anc_600_4 : somme d'une ligne égale à 10 000 admise",
         is.null(refus_de(ns$construire_table({ d <- df_passage; d[2L, -1L] <- 0; d$m0[2L] <- 10000; d }, "anc_600_4", "a4",
                                              "fictive", "x"))))

# Hors domaine (§ 2.3 et § 2.4) : un l(x, m) nul rend NA cette ancienneté et les suivantes de la
# ligne ; variante de maintien_fictif_b5, effectifs nuls à l'âge 40 à partir du mois 20
df_maintien_nul <- df_maintien
df_maintien_nul[df_maintien_nul$age == 40L, paste0("m", 20:36)] <- 0
maintien_nul <- ns$construire_table(df_maintien_nul, "anc_600_3", "maintien_nul_b5", "fictive", PROVENANCE_LOIS_B5)
p_nul <- ns$probabilite(maintien_nul, age = rep(40L, 3L), anciennete = c(19L, 20L, 35L), hors_axes = "derniere_valeur")
verifier_egal("l(40, 20) nul : p(40, 19) = 0, p(40, 20) et p(40, 35) hors domaine (NA même sous derniere_valeur), attribut hors_domaine 2 3",
              list(as.vector(p_nul), attributes(p_nul)), list(c(0, NA, NA), list(hors_axes = integer(0), hors_domaine = 2:3)))

section("tables : anc_600_3 et anc_600_4, points hors des axes (spécification de B5, § 2.3, #343, critère 3 ; #107)")
pts_b5 <- list(age = c(67L, 40L, 67L, 30L), anciennete = c(0L, 36L, 36L, 5L))
q_dv <- ns$probabilite(maintien_b5, age = pts_b5$age, anciennete = pts_b5$anciennete, hors_axes = "derniere_valeur")
q_rf <- ns$probabilite(maintien_b5, age = pts_b5$age, anciennete = pts_b5$anciennete, hors_axes = "refus")
verifier_egal("âge 67 et ancienneté 36 hors des axes, derniere_valeur : cellules ramenées (66, 0), (40, 35), (66, 35), jamais extrapolées ; attribut hors_axes 1 2 3",
              list(as.vector(q_dv), attributes(q_dv)),
              list(maintien_b5$valeurs[cbind(c(67L, 41L, 67L, 31L), c(1L, 36L, 36L, 6L))],
                   list(hors_axes = 1:3, hors_domaine = integer(0))))
verifier_egal("âge 67 et ancienneté 36 hors des axes, refus : NA aux trois points, valeur lue au quatrième",
              list(is.na(as.vector(q_rf)), attributes(q_rf)),
              list(c(TRUE, TRUE, TRUE, FALSE), list(hors_axes = 1:3, hors_domaine = integer(0))))
h_b5 <- ns$indicateur_hors_axes(maintien_b5, pts_b5, q_dv, "maintien_incapacite", "id_dossier", "DI1",
                                "indemnites_journalieres_en_cours", "incapacite")
verifier_egal("lignes hors_axes_derniere_valeur sous derniere_valeur (#107) : axe age (2 points, valeurs=67), axe anciennete (2 points, valeurs=36)",
              list(h_b5$regle, h_b5$valeur_regle, h_b5$valeur_retenue, h_b5$depassement, h_b5$detail),
              list(rep("hors_axes_derniere_valeur", 2L), c(NA_real_, NA_real_), c(2, 2), c(TRUE, TRUE),
                   c("usage=maintien_incapacite;identifiant=maintien_fictif_b5;id_dossier=DI1;axe=age;valeurs=67",
                     "usage=maintien_incapacite;identifiant=maintien_fictif_b5;id_dossier=DI1;axe=anciennete;valeurs=36")))

section("tables : refus des formats anc_600_3 et anc_600_4, un par contrainte (spécification de B5, § 2.2, #343, critère 1)")
# Message « table <id> (format <format>) : <contrainte>[ (colonne age ou mj)], ligne <k> » ; chaque
# variante viole aussi, quand c'est possible, une contrainte suivante, pour éprouver l'ordre.
refus_anc <- function(nom, df, format, contrainte, ligne, colonne = NA_character_) {
  id <- if (format == "anc_600_3") "a3" else "a4"
  r <- refus_de(ns$construire_table(df, format, id, "fictive", "x"))
  attendu <- paste0("table ", id, " (format ", format, ") : ", contrainte,
                    if (!is.na(colonne)) paste0(" (colonne ", colonne, ")") else "",
                    if (!is.na(ligne)) paste0(", ligne ", ligne) else "")
  verifier_egal(paste0(format, ", refus ", nom), list(r$motif, conditionMessage(r), r$colonne),
                list("format_table_inconnu", attendu, colonne))
}
cellule <- function(df, ligne, colonne, valeur) { df[[colonne]][ligne] <- valeur; df }
refus_anc("1 : une seule ligne", df_maintien[1L, ], "anc_600_3", "au moins deux lignes attendues", NA)
refus_anc("2 : âge manquant (ligne 3)", cellule(df_maintien, 3L, "age", NA_integer_), "anc_600_3", "\u00e2ge manquant", 3L, "age")
refus_anc("3 : âge négatif (ligne 1, avant le saut d'âges de la ligne 2)", cellule(df_maintien, 1L, "age", -1L), "anc_600_3",
          "\u00e2ge n\u00e9gatif", 1L, "age")
refus_anc("4 : âge 27 retiré (ligne 5)", df_maintien[-5L, ], "anc_600_3",
          "\u00e2ges entiers cons\u00e9cutifs croissants attendus", 5L, "age")
refus_anc("4 : âges décroissants (ligne 2)", cellule(df_maintien, 2L, "age", 22L), "anc_600_3",
          "\u00e2ges entiers cons\u00e9cutifs croissants attendus", 2L, "age")
# 4 bis (version 1.0.1) : première ligne à la borne du format ; sur des âges extrêmes, refus
# classé avant toute conversion (aucune allocation de l'axe 0 au dernier âge, aucune erreur brute)
refus_anc("4 bis : première ligne d'âge 24 (âges 24 à 67, consécutifs)", transform(df_maintien, age = age + 1L), "anc_600_3",
          "premi\u00e8re ligne d'\u00e2ge 23 attendue, borne du format ouverte vers le bas", 1L, "age")
refus_anc("4 bis : première ligne d'âge 22 (âges 22 à 65)", transform(df_maintien, age = age - 1L), "anc_600_3",
          "premi\u00e8re ligne d'\u00e2ge 23 attendue, borne du format ouverte vers le bas", 1L, "age")
refus_anc("4 bis : âges extrêmes (.Machine$integer.max - 1, .Machine$integer.max)",
          transform(df_maintien[1:2, ], age = c(.Machine$integer.max - 1L, .Machine$integer.max)), "anc_600_3",
          "premi\u00e8re ligne d'\u00e2ge 23 attendue, borne du format ouverte vers le bas", 1L, "age")
refus_anc("4 : âges (23, .Machine$integer.max), non consécutifs (ligne 2)",
          transform(df_maintien[1:2, ], age = c(23L, .Machine$integer.max)), "anc_600_3",
          "\u00e2ges entiers cons\u00e9cutifs croissants attendus", 2L, "age")
refus_anc("5 : effectif manquant (ligne 3, colonne m5)", cellule(df_maintien, 3L, "m5", NA_real_), "anc_600_3",
          "effectif manquant ou non fini", 3L, "m5")
refus_anc("5 : effectif infini (ligne 2, colonne m0), avant la hausse qu'il crée", cellule(df_maintien, 2L, "m0", Inf), "anc_600_3",
          "effectif manquant ou non fini", 2L, "m0")
refus_anc("6 : effectif négatif (ligne 4, colonne m36)", cellule(df_maintien, 4L, "m36", -1), "anc_600_3",
          "effectif n\u00e9gatif", 4L, "m36")
refus_anc("7 : m0 nul (ligne 2, avant la hausse de m1)", cellule(df_maintien, 2L, "m0", 0), "anc_600_3",
          "effectif m0 nul ; strictement positif attendu", 2L)
# contrainte 8 (effectifs non croissants) : plus un refus (#355 ; spécification de B5e, § 2.3,
# QB5e-1 (a), M1292) ; la hausse est admise et sa transition lue hors domaine (section suivante)
t_8 <- refus_de(ns$construire_table(cellule(df_maintien, 6L, "m10", df_maintien$m9[6L] + 0.1), "anc_600_3", "a3", "fictive", "x"))
verifier("8 : effectif croissant (ligne 6, colonne m10) : admis, plus de refus format_table_inconnu (#355, QB5e-1 (a))",
         is.null(t_8))
verifier("anc_600_3 : effectif m0 différent de 10 000 admis (non exigé, § 2.2) ; effectifs nuls en fin de ligne admis",
         is.null(refus_de(ns$construire_table(cellule(df_maintien, 2L, "m0", 12000), "anc_600_3", "a3", "fictive", "x"))) &&
           is.null(refus_de(ns$construire_table(df_maintien_nul, "anc_600_3", "a3", "fictive", "x"))))
refus_anc("1 : une seule ligne", df_passage[1L, ], "anc_600_4", "au moins deux lignes attendues", NA)
refus_anc("2 : âge manquant (ligne 42)", cellule(df_passage, 42L, "age", NA_integer_), "anc_600_4", "\u00e2ge manquant", 42L, "age")
refus_anc("3 : âge négatif (ligne 2)", cellule(df_passage, 2L, "age", -3L), "anc_600_4", "\u00e2ge n\u00e9gatif", 2L, "age")
refus_anc("4 : âge en double (ligne 3)", cellule(df_passage, 3L, "age", 21L), "anc_600_4",
          "\u00e2ges entiers cons\u00e9cutifs croissants attendus", 3L, "age")
refus_anc("4 bis : première ligne d'âge 23 (âges de 600-3, 23 à 64)", transform(df_passage, age = age + 3L), "anc_600_4",
          "premi\u00e8re ligne d'\u00e2ge 20 attendue, borne du format ouverte vers le bas", 1L, "age")
refus_anc("4 bis : âges extrêmes (.Machine$integer.max - 1, .Machine$integer.max)",
          transform(df_passage[1:2, ], age = c(.Machine$integer.max - 1L, .Machine$integer.max)), "anc_600_4",
          "premi\u00e8re ligne d'\u00e2ge 20 attendue, borne du format ouverte vers le bas", 1L, "age")
refus_anc("4 : âges (20, .Machine$integer.max), non consécutifs (ligne 2)",
          transform(df_passage[1:2, ], age = c(20L, .Machine$integer.max)), "anc_600_4",
          "\u00e2ges entiers cons\u00e9cutifs croissants attendus", 2L, "age")
refus_anc("5 : flux infini (ligne 2, colonne m0)", cellule(df_passage, 2L, "m0", Inf), "anc_600_4", "flux manquant ou non fini", 2L,
          "m0")
refus_anc("6 : flux négatif (ligne 7, colonne m35)", cellule(df_passage, 7L, "m35", -0.1), "anc_600_4", "flux n\u00e9gatif", 7L, "m35")
refus_anc("7 : somme d'une ligne supérieure à 10 000 (ligne 3)", cellule(df_passage, 3L, "m0", 9500), "anc_600_4",
          "somme des flux sup\u00e9rieure \u00e0 l'effectif originel de 10000", 3L)

section("tables : transitions croissantes du format anc_600_3, lues hors domaine (#355 ; spécification de B5e, § 2.3 et § 2.5, QB5e-1 (a), M1292)")
# Loi fictive (AUCUNE VALEUR DE L'ANC, M1181) : maintien_fictif_b5 dont les effectifs d'un âge sont
# doublés à partir de l'ancienneté m + 1 ; la hausse l(x, m + 1) > l(x, m) porte sur la seule
# transition (x, m) (p(x, m) < 1 sous la loi d'origine, > 1/2 aux positions choisies, mesuré) ; le
# doublement est exact en virgule flottante, les autres rapports l(x, j + 1) / l(x, j) sont
# inchangés au bit près. Positions : les onze du texte en vigueur (spécification de B5e, § 2.1 ;
# positions seules, aucune valeur) : mois 32 -> 33 aux âges 62 à 66, 19 -> 20 aux âges 63 à 66,
# 26 -> 27 aux âges 65 et 66.
hausser_b5e <- function(df, age, m) {
  j <- paste0("m", seq.int(m + 1L, 36L))
  df[df$age == age, j] <- 2 * df[df$age == age, j]
  df
}
positions_b5e <- data.frame(age = c(62:66, 63:66, 65:66), anciennete = c(rep(32L, 5L), rep(19L, 4L), rep(26L, 2L)))
df_hausse <- df_maintien
for (k in seq_len(nrow(positions_b5e))) df_hausse <- hausser_b5e(df_hausse, positions_b5e$age[k], positions_b5e$anciennete[k])
verifier("loi fictive à hausses : effectif croissant aux onze positions et à aucune autre (contrainte 8 violée), p(x, m) > 1/2 sous la loi d'origine",
         { l <- unname(as.matrix(df_hausse[-1L]))
           h <- which(l[, -1L] > l[, -37L], arr.ind = TRUE)
           identical(sort(paste0(df_hausse$age[h[, 1L]], ":", h[, 2L] - 1L)),
                     sort(paste0(positions_b5e$age, ":", positions_b5e$anciennete))) &&
             all(maintien_b5$valeurs[cbind(positions_b5e$age + 1L, positions_b5e$anciennete + 1L)] > 0.5) })
maintien_hausse <- ns$construire_table(df_hausse, "anc_600_3", "maintien_hausse_b5e", "fictive", PROVENANCE_LOIS_B5)
na_hausse <- which(is.na(maintien_hausse$valeurs), arr.ind = TRUE)
verifier_egal("critère 1 : loi admise ; les onze p(x, m) concernées NA (hors domaine), aucune autre ; toutes les autres égales à celles de maintien_fictif_b5 (identical)",
              list(sort(paste0(na_hausse[, 1L] - 1L, ":", na_hausse[, 2L] - 1L)),
                   identical(maintien_hausse$valeurs[!is.na(maintien_hausse$valeurs)], maintien_b5$valeurs[!is.na(maintien_hausse$valeurs)]),
                   anyNA(maintien_b5$valeurs)),
              list(sort(paste0(positions_b5e$age, ":", positions_b5e$anciennete)), TRUE, FALSE))
verifier_egal("critère 1 : origine$transitions_croissantes porte les onze positions (data.frame age, anciennete, entiers, triées par âge puis ancienneté), après les quatre champs ; absent d'une loi sans hausse",
              list(names(maintien_hausse$origine), maintien_hausse$origine$transitions_croissantes, names(maintien_b5$origine)),
              list(c("format_natif", "provenance", "conversion", "empreinte", "transitions_croissantes"),
                   data.frame(age = c(62L, 63L, 63L, 64L, 64L, 65L, 65L, 65L, 66L, 66L, 66L),
                              anciennete = c(32L, 19L, 32L, 19L, 32L, 19L, 26L, 32L, 19L, 26L, 32L)),
                   c("format_natif", "provenance", "conversion", "empreinte")))
p_hausse <- ns$probabilite(maintien_hausse, age = c(62L, 62L, 62L, 61L), anciennete = c(31L, 32L, 33L, 32L))
verifier_egal("probabilite() (inchangée) : transition croissante (62, 32) hors domaine, NA même sous derniere_valeur, attribut hors_domaine ; transitions voisines lues à l'identique",
              list(as.vector(p_hausse), attributes(p_hausse),
                   attr(ns$probabilite(maintien_hausse, age = 62L, anciennete = 32L, hors_axes = "derniere_valeur"), "hors_domaine")),
              list(c(maintien_b5$valeurs[63L, 32L], NA, maintien_b5$valeurs[63L, 34L], maintien_b5$valeurs[62L, 33L]),
                   list(hors_axes = integer(0), hors_domaine = 2L), 1L))
verifier("critère 1 : empreinte de la loi à hausses = règle inchangée (fichier admis tel qu'il est publié)",
         identical(maintien_hausse$origine$empreinte, ns$empreinte(do.call(c, lapply(names(df_hausse), function(k) {
           c(ns$ecrire_valeurs(k, "octets"), ns$ecrire_valeurs(df_hausse[[k]], "octets"))
         })))))
# critère 2 : égalité d'un mois au suivant admise, p = 1, aucune position
df_egal <- cellule(df_maintien, 6L, "m10", df_maintien$m9[6L])
maintien_egal <- ns$construire_table(df_egal, "anc_600_3", "a3", "fictive", "x")
verifier("critère 2 : effectifs égaux d'un mois au suivant (28, 9 -> 10) : admis, p(28, 9) = 1, aucune transition croissante (champ absent)",
         identical(maintien_egal$valeurs[29L, 10L], 1) && is.null(maintien_egal$origine$transitions_croissantes))
# hausse sur la première ligne (âge 23, borne ouverte) : position à l'âge du fichier ; la ligne
# ouverte (âges 0 à 22) reprend la cellule NA, valeur publiée de la ligne
maintien_h23 <- ns$construire_table(hausser_b5e(df_maintien, 23L, 5L), "anc_600_3", "a3", "fictive", "x")
verifier_egal("hausse en première ligne (23, 5) : une position 23:5 ; p(x, 5) NA pour les âges 0 à 23 (ligne ouverte), lus ailleurs",
              list(maintien_h23$origine$transitions_croissantes, which(is.na(maintien_h23$valeurs[, 6L])) - 1L,
                   sum(is.na(maintien_h23$valeurs))),
              list(data.frame(age = 23L, anciennete = 5L), 0:23, 24L))
# hausse après un effectif nul (0 -> positif ; avis d'actuary, reprise du rang 1 de B5e) : la
# position est définie sur les effectifs bruts (l(40, 25) = 100 > l(40, 24) = 0 : position 40:24) ;
# l'ensemble des NA ne change pas (règle de l'effectif nul : NA dès l'ancienneté 20). Hausses en
# (40, 5) et (30, 10) en plus, écrites dans le désordre : tri par âge puis ancienneté, unicité.
df_nul_hausse <- df_maintien_nul
df_nul_hausse[df_nul_hausse$age == 40L, "m25"] <- 100
maintien_nul_hausse <- ns$construire_table(df_nul_hausse, "anc_600_3", "a3", "fictive", "x")
verifier_egal("hausse après un effectif nul (l(40, 20) = 0, l(40, 25) = 100) : valeurs identiques à celles de la loi à effectif nul (p(40, 19) = 0, NA dès 20) ; une position 40:24 sur les effectifs bruts",
              list(identical(maintien_nul_hausse$valeurs, maintien_nul$valeurs), maintien_nul_hausse$origine$transitions_croissantes),
              list(TRUE, data.frame(age = 40L, anciennete = 24L)))
maintien_nul_hausse3 <- ns$construire_table(hausser_b5e(hausser_b5e(df_nul_hausse, 40L, 5L), 30L, 10L), "anc_600_3", "a3", "fictive", "x")
na_attendu <- maintien_nul$valeurs
na_attendu[cbind(c(41L, 31L), c(6L, 11L))] <- NA_real_
verifier_egal("trois hausses (40:24 après un effectif nul, 40:5, 30:10) : positions uniques triées par âge puis ancienneté (30:10, 40:5, 40:24) ; NA : ceux de la loi à effectif nul plus p(40, 5) et p(30, 10), autres valeurs identiques",
              list(maintien_nul_hausse3$origine$transitions_croissantes,
                   anyDuplicated(maintien_nul_hausse3$origine$transitions_croissantes) == 0L,
                   identical(is.na(maintien_nul_hausse3$valeurs), is.na(na_attendu)),
                   identical(maintien_nul_hausse3$valeurs[!is.na(na_attendu)], na_attendu[!is.na(na_attendu)])),
              list(data.frame(age = c(30L, 40L, 40L), anciennete = c(10L, 5L, 24L)), TRUE, TRUE, TRUE))
verifier("description de anc_600_3 (formats_tables()) : hausse admise, lue hors domaine ; « non croissants le long d'une ligne » retiré",
         grepl("un effectif qui cro\u00eet d'un mois au suivant est admis, la transition \u00e9tant lue hors domaine",
               ft$description[4L], fixed = TRUE) &&
           !grepl("non croissants le long d'une ligne", ft$description[4L], fixed = TRUE))

section("tables : contrôle de cohérence de la loi de passage face à la loi de maintien (spécification de B5, § 2.5, M1194, #343, critère 4)")
passage_fautif <- ns$construire_table(b5_passage_fictif(fautive = TRUE), "anc_600_4", "passage_fictif_b5_fautive", "fictive",
                                      PROVENANCE_LOIS_B5)
c0 <- ns$controle_passage_maintien(maintien_b5, passage_b5, "maintien_incapacite", "passage_invalidite", "incapacite",
                                   "provision_invalidite_attente")
verifier("passage_fictif_b5 : zéro ligne, colonnes des indicateurs",
         nrow(c0) == 0L && identical(names(c0), ns$COLONNES_INDICATEURS))
c1 <- ns$controle_passage_maintien(maintien_b5, passage_fautif, "maintien_incapacite", "passage_invalidite", "incapacite",
                                   "provision_invalidite_attente")
cat("    mesure : valeur_regle, valeur_retenue =", sprintf("%.17g", c(c1$valeur_regle, c1$valeur_retenue)), "\n")
verifier_egal("variante fautive (cellule (40, 10) à 189,2) : une ligne coherence_passage_maintien, signalement (depassement TRUE), detail en dur",
              list(c1$regle, c1$poste, c1$garantie, c1$depassement, c1$detail),
              list("coherence_passage_maintien", "provision_invalidite_attente", "incapacite", TRUE,
                   paste0("usage_maintien=maintien_incapacite;identifiant=maintien_fictif_b5;usage_passage=passage_invalidite;",
                          "identifiant=passage_fictif_b5_fautive;age=40;mois=10")))
# valeur_regle : même expression que le test, L(40, 10) (1 - p(40, 10)) (version 1.0.1) ;
# mesurée le 10 décembre 2026 (R 4.3.3) : 0.018420000000000034 (L(40, 10) - L(40, 11) rendait
# 0.018419999999999992)
verifier("variante fautive : valeur_regle = L(40, 10) (1 - p(40, 10)) = 0,018420000000000034 et valeur_retenue = 189,2 / 10 000 = 0,01892, à 1e-15 près (valeurs en dur) ; une seule ligne, aucune coherence_passage_maintien_non_comparee",
         nrow(c1) == 1L && abs(c1$valeur_regle - 0.018420000000000034) <= 1e-15 && abs(c1$valeur_retenue - 0.01892) <= 1e-15)
# points non comparés (version 1.0.2, Q-219) : loi de maintien fictive arrêtée à 50, avant 61 ;
# âges 51 à 61 de la loi de passage au-delà de son dernier âge, 11 x 36 = 396 points
maintien_50 <- ns$construire_table(df_maintien[df_maintien$age <= 50L, ], "anc_600_3", "maintien_fictif_b5_50", "fictive",
                                   PROVENANCE_LOIS_B5)
c50 <- ns$controle_passage_maintien(maintien_50, passage_b5, "maintien_incapacite", "passage_invalidite", "incapacite",
                                    "provision_invalidite_attente")
verifier_egal("loi de maintien arrêtée à 50 face à passage_fictif_b5 : une seule ligne coherence_passage_maintien_non_comparee, 396 points, âges 51-61 (valeurs en dur)",
              lapply(as.list(c50), unname),
              list(regle = "coherence_passage_maintien_non_comparee", poste = "provision_invalidite_attente", garantie = "incapacite",
                   valeur_regle = NA_real_, valeur_retenue = 396, depassement = NA,
                   detail = paste0("usage_maintien=maintien_incapacite;identifiant=maintien_fictif_b5_50;usage_passage=passage_invalidite;",
                                   "identifiant=passage_fictif_b5;ages=51-61")))
c50f <- ns$controle_passage_maintien(maintien_50, passage_fautif, "m", "p", "g", "q")
verifier_egal("loi de maintien arrêtée à 50 face à la variante fautive : la ligne de violation (40, 10), puis la ligne des points non comparés",
              list(c50f$regle, c50f$valeur_retenue, sub("^.*;(age|ages)=", "\\1=", c50f$detail)),
              list(c("coherence_passage_maintien", "coherence_passage_maintien_non_comparee"), c(0.01892, 396),
                   c("age=40;mois=10", "ages=51-61")))
# première ligne ouverte de 600-4 : une violation à l'âge 20 ne compte qu'une fois (âges 0 à 19
# non comparés, contrôle à partir de la borne 20) ; âge 20 lu sur la ligne 23 de 600-3
df_f20 <- df_passage
df_f20$m10[1L] <- df_maintien$m10[1L] - df_maintien$m11[1L] + 5
c20 <- ns$controle_passage_maintien(maintien_b5, ns$construire_table(df_f20, "anc_600_4", "p20", "fictive", "x"), "m", "p", "g", "q")
verifier_egal("violation en première ligne ouverte de 600-4 : une seule ligne (âge 20), les âges 0 à 19 ne sont pas comparés",
              sub("^.*;age=", "age=", c20$detail), "age=20;mois=10")
# loi épuisée (spécification de B5e, § 3.2, M1292, #347) : l(40, m) nul dès le mois 20 rend
# p(40, 19) = 0 puis p(40, m) NA (hors domaine) ; les points (40, 20) à (40, 35) sont comparés à
# une sortie nulle. Jusqu'à B5e, ils n'étaient pas comparés (zéro ligne, mesuré à 1571a1c) ; flux
# porté à 5 000 au mois 25 de l'âge 40
df_f25 <- df_passage
df_f25$m25[df_f25$age == 40L] <- 5000
c_nul <- ns$controle_passage_maintien(maintien_nul, ns$construire_table(df_f25, "anc_600_4", "p25", "fictive", "x"),
                                      "m", "p", "g", "q")
verifier_egal("loi épuisée dès le mois 20 à 40 ans (maintien_nul), flux 5 000 en (40, 25) : seize violations (40, 20) à (40, 35), valeur_regle 0, valeur_retenue f / 10 000 (0,5 au mois 25), aucune ligne de points non comparés ; sur la loi complète, une ligne (40, 25)",
              list(c_nul$regle, sub("^.*;age=", "age=", c_nul$detail), c_nul$valeur_regle, c_nul$valeur_retenue,
                   nrow(ns$controle_passage_maintien(maintien_b5, ns$construire_table(df_f25, "anc_600_4", "p25", "fictive", "x"),
                                                     "m", "p", "g", "q"))),
              list(rep("coherence_passage_maintien", 16L), paste0("age=40;mois=", 20:35), rep(0, 16L),
                   unlist(df_f25[df_f25$age == 40L, paste0("m", 20:35)], use.names = FALSE) / 10000, 1L))
# loi épuisée de la mesure M5 (spécification de B5e, § 3.1) : l(40, m) nul dès le mois 30, p(40, 29)
# = 0 ; flux de passage_fictif_b5 aux mois 30 à 35 : 5,5 5,2 4,9 4,6 4,3 4,1 pour 10 000
df_epuise <- df_maintien
df_epuise[df_epuise$age == 40L, paste0("m", 30:36)] <- 0
maintien_epuise <- ns$construire_table(df_epuise, "anc_600_3", "maintien_epuise_b5e", "fictive", PROVENANCE_LOIS_B5)
c_ep <- ns$controle_passage_maintien(maintien_epuise, passage_b5, "m", "p", "g", "q")
verifier_egal("loi épuisée de M5 (l(40, m) nul dès le mois 30) face à passage_fictif_b5 : six violations, mois 30 à 35, valeur_regle 0, valeur_retenue 5,5 à 4,1 / 10 000 (valeurs en dur)",
              list(c_ep$regle, sub("^.*;age=", "age=", c_ep$detail), c_ep$valeur_regle, c_ep$valeur_retenue, c_ep$depassement),
              list(rep("coherence_passage_maintien", 6L), paste0("age=40;mois=", 30:35), rep(0, 6L),
                   c(5.5, 5.2, 4.9, 4.6, 4.3, 4.1) / 10000, rep(TRUE, 6L)))
# effectif nul puis hausse (transition croissante 40:24, après le p nul de 40:19) : la loi reste
# épuisée (L = 0 avant le NA, M1301), aucune ligne apres_hors_domaine
verifier_egal("hausse après un effectif nul (maintien_nul_hausse) : mêmes lignes que la loi épuisée maintien_nul, aucune ligne de points non comparés",
              ns$controle_passage_maintien(maintien_nul_hausse, passage_b5, "m", "p", "g", "q")[, -7L],
              ns$controle_passage_maintien(maintien_nul, passage_b5, "m", "p", "g", "q")[, -7L])
# points non comparés par cause (spécification de B5e, § 3.2 et § 3.3, critère 1 ; tables
# construites à la main, formats futurs ou lois d'expérience : non atteignables par anc_600_3)
maintien_anc19 <- maintien_b5
maintien_anc19$axes$anciennete <- 0:19
maintien_anc19$valeurs <- maintien_b5$valeurs[, 1:20]
c_anc <- ns$controle_passage_maintien(maintien_anc19, passage_b5, "m", "p", "g", "q")
verifier_egal("axe des anciennetés de la loi de maintien tronqué à 0:19 : une ligne coherence_passage_maintien_non_comparee, 42 x 16 = 672 points, anciennetes=20-35 (valeurs en dur)",
              lapply(as.list(c_anc), unname),
              list(regle = "coherence_passage_maintien_non_comparee", poste = "q", garantie = "g", valeur_regle = NA_real_,
                   valeur_retenue = 672, depassement = NA,
                   detail = "usage_maintien=m;identifiant=maintien_fictif_b5;usage_passage=p;identifiant=passage_fictif_b5;anciennetes=20-35"))
maintien_30 <- maintien_b5
maintien_30$axes$age <- 30:max(maintien_b5$axes$age)
maintien_30$valeurs <- maintien_b5$valeurs[maintien_b5$axes$age >= 30L, , drop = FALSE]
df_f25b <- df_passage
df_f25b$m10[df_f25b$age == 25L] <- 5000
c_30 <- ns$controle_passage_maintien(maintien_30, ns$construire_table(df_f25b, "anc_600_4", "p25b", "fictive", "x"),
                                     "m", "p", "g", "q")
verifier_egal("loi de maintien commençant à 30, flux 5 000 en (25, 10) : aucune violation, une ligne coherence_passage_maintien_non_comparee, 10 x 36 = 360 points, ages_avant=20-29 (valeurs en dur)",
              list(c_30$regle, c_30$valeur_retenue, sub("^.*identifiant=p25b;", "", c_30$detail), c_30$depassement),
              list("coherence_passage_maintien_non_comparee", 360, "ages_avant=20-29", NA))
# deux causes à la fois, dans l'ordre (1), (2), (3) ; un point hors de deux axes compte dans les
# deux lignes : âges 30 à 50, anciennetés 0:19 ; (1) âges 51-61 x 36 = 396, (2) âges 20-29 x 36 =
# 360, (3) mois 20-35 x 42 âges = 672
maintien_3050 <- maintien_30
maintien_3050$axes <- list(age = 30:50, anciennete = 0:19)
maintien_3050$valeurs <- maintien_30$valeurs[1:21, 1:20]
c_3050 <- ns$controle_passage_maintien(maintien_3050, passage_b5, "m", "p", "g", "q")
verifier_egal("loi de maintien âges 30 à 50, anciennetés 0:19 : trois lignes dans l'ordre ages, ages_avant, anciennetes ; 396, 360, 672 points (valeurs en dur)",
              list(c_3050$valeur_retenue, sub("^.*identifiant=passage_fictif_b5;", "", c_3050$detail)),
              list(c(396, 360, 672), c("ages=51-61", "ages_avant=20-29", "anciennetes=20-35")))
# 4e cause (M1301) : points après une transition lue hors domaine (transitions croissantes de
# anc_600_3, #355) ; la cellule de la transition elle-même reste non comparée et non signalée
# (flux 5 000 en (40, 5), p(40, 5) NA) ; (40, 6) à (40, 35) : 30 points ; avec la hausse (30, 10)
# en plus, (30, 11) à (30, 35) : 25 points de plus, âges 30-40
df_h40 <- hausser_b5e(df_maintien, 40L, 5L)
maintien_h40 <- ns$construire_table(df_h40, "anc_600_3", "maintien_h40", "fictive", "x")
df_f5 <- df_passage
df_f5$m5[df_f5$age == 40L] <- 5000
c_h40 <- ns$controle_passage_maintien(maintien_h40, ns$construire_table(df_f5, "anc_600_4", "p5", "fictive", "x"),
                                      "m", "p", "g", "q")
c_h4030 <- ns$controle_passage_maintien(ns$construire_table(hausser_b5e(df_h40, 30L, 10L), "anc_600_3", "maintien_h4030",
                                                            "fictive", "x"), passage_b5, "m", "p", "g", "q")
verifier_egal("transition croissante (40, 5), flux 5 000 en (40, 5) : aucune violation, une ligne coherence_passage_maintien_non_comparee, 30 points, apres_hors_domaine=40-40 ; hausses (40, 5) et (30, 10) : 55 points, apres_hors_domaine=30-40 (valeurs en dur)",
              list(lapply(as.list(c_h40), unname), c_h4030$valeur_retenue, sub("^.*identifiant=passage_fictif_b5;", "", c_h4030$detail)),
              list(list(regle = "coherence_passage_maintien_non_comparee", poste = "q", garantie = "g", valeur_regle = NA_real_,
                        valeur_retenue = 30, depassement = NA,
                        detail = "usage_maintien=m;identifiant=maintien_h40;usage_passage=p;identifiant=p5;apres_hors_domaine=40-40"),
                   55, "apres_hors_domaine=30-40"))
# transition croissante au dernier âge (50, 5) d'une loi de maintien arrêtée à 50 : les points
# (51 à 61, 5) se ramènent sur la cellule NA (50, 5) ; probabilite() les classe hors domaine (B4
# § A.6), le contrôle les compte hors des axes (test géométrique, spécification de B5e, § 3.2) :
# ligne ages de 11 x 36 = 396 points (385 au rang 2 sous l'attribut hors_axes) ; un NA d'un point
# hors des axes n'ouvre pas la 4e cause : apres_hors_domaine 50-50, 30 points
df_50h <- hausser_b5e(df_maintien[df_maintien$age <= 50L, ], 50L, 5L)
c_50h <- ns$controle_passage_maintien(ns$construire_table(df_50h, "anc_600_3", "maintien_50h", "fictive", "x"), passage_b5,
                                      "m", "p", "g", "q")
verifier_egal("loi arrêtée à 50, transition croissante (50, 5) : ligne ages=51-61 de 396 points (test géométrique), puis apres_hors_domaine=50-50 de 30 points (valeurs en dur)",
              list(c_50h$valeur_retenue, sub("^.*identifiant=passage_fictif_b5;", "", c_50h$detail)),
              list(c(396, 30), c("ages=51-61", "apres_hors_domaine=50-50")))
# loi arrêtée à 50, épuisée à 50 dès le mois 30 (p(50, 29) = 0, NA ensuite) : les points (51 à
# 61, m >= 30) se ramènent sur des cellules NA, hors des axes (test géométrique) ; ils ne sont ni
# comparés ni une 4e cause ; six violations (50, 30) à (50, 35), sortie nulle
df_50e <- df_maintien[df_maintien$age <= 50L, ]
df_50e[df_50e$age == 50L, paste0("m", 30:36)] <- 0
c_50e <- ns$controle_passage_maintien(ns$construire_table(df_50e, "anc_600_3", "maintien_50e", "fictive", "x"), passage_b5,
                                      "m", "p", "g", "q")
verifier_egal("loi arrêtée à 50, épuisée à 50 dès le mois 30 : six violations (50, 30) à (50, 35), valeur_regle 0, puis ages=51-61 de 396 points, sans 4e cause (valeurs en dur)",
              list(c_50e$regle, sub("^.*identifiant=passage_fictif_b5;", "", c_50e$detail), c_50e$valeur_regle, c_50e$valeur_retenue[7L]),
              list(c(rep("coherence_passage_maintien", 6L), "coherence_passage_maintien_non_comparee"),
                   c(paste0("age=50;mois=", 30:35), "ages=51-61"), c(rep(0, 6L), NA), 396))
# scénario H de l'audit : loi commençant à 30, épuisée à 30 dès le mois 30 : six violations (30,
# 30) à (30, 35), puis ages_avant=20-29 de 10 x 36 = 360 points, sans 4e cause
df_30e <- df_maintien
df_30e[df_30e$age == 30L, paste0("m", 30:36)] <- 0
maintien_30e <- ns$construire_table(df_30e, "anc_600_3", "maintien_30e", "fictive", "x")
maintien_30e$axes$age <- 30:max(maintien_b5$axes$age)
maintien_30e$valeurs <- maintien_30e$valeurs[maintien_b5$axes$age >= 30L, , drop = FALSE]
c_30e <- ns$controle_passage_maintien(maintien_30e, passage_b5, "m", "p", "g", "q")
verifier_egal("loi commençant à 30, épuisée à 30 dès le mois 30 : six violations (30, 30) à (30, 35), valeur_regle 0, puis ages_avant=20-29 de 360 points, sans 4e cause (valeurs en dur)",
              list(c_30e$regle, sub("^.*identifiant=passage_fictif_b5;", "", c_30e$detail), c_30e$valeur_regle, c_30e$valeur_retenue[7L]),
              list(c(rep("coherence_passage_maintien", 6L), "coherence_passage_maintien_non_comparee"),
                   c(paste0("age=30;mois=", 30:35), "ages_avant=20-29"), c(rep(0, 6L), NA), 360))
# M1303 (Q-249 (a)) : transition croissante (40, 5) puis effectif nul dès le mois 20 (p(40, 19)
# = 0) : la loi épuisée l'emporte dès le p nul ; (40, 20) à (40, 35) comparés à une sortie nulle
# (16 violations, flux 5 000 en (40, 25)) ; 4e cause : (40, 6) à (40, 19), 14 points
df_h40n <- hausser_b5e(df_maintien, 40L, 5L)
df_h40n[df_h40n$age == 40L, paste0("m", 20:36)] <- 0
c_h40n <- ns$controle_passage_maintien(ns$construire_table(df_h40n, "anc_600_3", "maintien_h40n", "fictive", "x"),
                                       ns$construire_table(df_f25, "anc_600_4", "p25", "fictive", "x"), "m", "p", "g", "q")
verifier_egal("M1303 : hausse (40, 5) puis effectif nul dès le mois 20, flux 5 000 en (40, 25) : seize violations (40, 20) à (40, 35), valeur_regle 0, puis apres_hors_domaine=40-40 de 14 points (valeurs en dur)",
              list(c_h40n$regle, sub("^.*identifiant=p25;", "", c_h40n$detail), c_h40n$valeur_regle, c_h40n$valeur_retenue[17L]),
              list(c(rep("coherence_passage_maintien", 16L), "coherence_passage_maintien_non_comparee"),
                   c(paste0("age=40;mois=", 20:35), "apres_hors_domaine=40-40"), c(rep(0, 16L), NA), 14))
# M1304 (Q-250 (b), scénario G de l'audit) : axe des anciennetés 1:35 (loi construite à la main
# depuis maintien_fictif_b5, format futur ou loi d'expérience) ; m = 0 hors de l'axe pour les 42
# âges, puis L indéterminé aux mois 1 à 35 : 42 x 35 = 1 470 points, 5e cause ; flux 5 000 en
# (40, 10), non comparé
maintien_anc1 <- maintien_b5
maintien_anc1$axes$anciennete <- 1:35
maintien_anc1$valeurs <- maintien_b5$valeurs[, 2:36]
df_f10 <- df_passage
df_f10$m10[df_f10$age == 40L] <- 5000
c_anc1 <- ns$controle_passage_maintien(maintien_anc1, ns$construire_table(df_f10, "anc_600_4", "p10", "fictive", "x"),
                                       "m", "p", "g", "q")
verifier_egal("M1304 : axe des anciennetés 1:35, flux 5 000 en (40, 10) : aucune violation, anciennetes=0-0 de 42 points puis apres_hors_axes=20-61 de 1 470 points, valeur_regle et depassement NA (valeurs en dur)",
              list(c_anc1$regle, sub("^.*identifiant=p10;", "", c_anc1$detail), c_anc1$valeur_regle, c_anc1$valeur_retenue,
                   c_anc1$depassement),
              list(rep("coherence_passage_maintien_non_comparee", 2L), c("anciennetes=0-0", "apres_hors_axes=20-61"),
                   rep(NA_real_, 2L), c(42, 1470), rep(NA, 2L)))
# lettre de M1304 (avis d'actuary sur la reprise du rang 2) : (i) un point compte dans la 4e et
# dans la 5e cause (lignes non additives) : axe 1:35 et hausse (40, 5), les 30 points (40, 6) à
# (40, 35) sont aussi parmi les 1 470 ; (ii) un p nul après des mois hors de l'axe met les points
# suivants en loi épuisée, hors 5e cause : l(40, m) nul dès le mois 20, axe 1:35, (40, 20) à
# (40, 35) comparés à une sortie nulle, 5e cause 1 470 - 16 = 1 454 ; variante avec la hausse
# (40, 5) en plus : 4e cause (40, 6) à (40, 19), 14 points
anc_1_35 <- function(t) {
  t$axes$anciennete <- 1:35
  t$valeurs <- t$valeurs[, 2:36]
  t
}
c_i <- ns$controle_passage_maintien(anc_1_35(ns$construire_table(hausser_b5e(df_maintien, 40L, 5L), "anc_600_3", "maintien_i",
                                                                 "fictive", "x")), passage_b5, "m", "p", "g", "q")
verifier_egal("M1304 (i) : axe des anciennetés 1:35 et hausse (40, 5) : aucune violation, anciennetes=0-0 42, apres_hors_domaine=40-40 30, apres_hors_axes=20-61 1 470 (un point dans les deux dernières lignes ; valeurs en dur)",
              list(c_i$regle, sub("^.*identifiant=passage_fictif_b5;", "", c_i$detail), c_i$valeur_retenue),
              list(rep("coherence_passage_maintien_non_comparee", 3L),
                   c("anciennetes=0-0", "apres_hors_domaine=40-40", "apres_hors_axes=20-61"), c(42, 30, 1470)))
flux_ii <- c(10.1, 9.5, 8.9, 8.4, 7.9, 5000, 7.0, 6.6, 6.2, 5.9, 5.5, 5.2, 4.9, 4.6, 4.3, 4.1) / 10000
passage_f25 <- ns$construire_table(df_f25, "anc_600_4", "p25", "fictive", "x")
c_ii <- ns$controle_passage_maintien(anc_1_35(maintien_nul), passage_f25, "m", "p", "g", "q")
c_iih <- ns$controle_passage_maintien(anc_1_35(ns$construire_table(hausser_b5e(df_maintien_nul, 40L, 5L), "anc_600_3",
                                                                   "maintien_iih", "fictive", "x")), passage_f25, "m", "p", "g", "q")
verifier_egal("M1304 (ii) : axe des anciennetés 1:35, l(40, m) nul dès le mois 20, flux 5 000 en (40, 25) : seize violations (40, 20) à (40, 35), valeur_regle 0, valeur_retenue f / 10 000, puis anciennetes=0-0 42 et apres_hors_axes=20-61 1 454, sans 4e cause ; avec la hausse (40, 5) : mêmes violations, puis 42, apres_hors_domaine=40-40 14, 1 454 (valeurs en dur)",
              list(sub("^.*identifiant=p25;", "", c_ii$detail), c_ii$valeur_regle, c_ii$valeur_retenue,
                   sub("^.*identifiant=p25;", "", c_iih$detail), c_iih$valeur_regle, c_iih$valeur_retenue),
              list(c(paste0("age=40;mois=", 20:35), "anciennetes=0-0", "apres_hors_axes=20-61"), c(rep(0, 16L), NA, NA),
                   c(flux_ii, 42, 1454),
                   c(paste0("age=40;mois=", 20:35), "anciennetes=0-0", "apres_hors_domaine=40-40", "apres_hors_axes=20-61"),
                   c(rep(0, 16L), NA, NA, NA), c(flux_ii, 42, 14, 1454)))
verifier("tables mal formées (nature, axes, ordre des arguments) ou libellé manquant : erreur de programmation",
         identical(erreur_de(ns$controle_passage_maintien(passage_b5, maintien_b5, "m", "p", "g", "q")), "erreur") &&
           identical(erreur_de(ns$controle_passage_maintien(maintien_b5, generation, "m", "p", "g", "q")), "erreur") &&
           identical(erreur_de(ns$controle_passage_maintien(maintien_b5, passage_b5, NA_character_, "p", "g", "q")), "erreur"))
# lieu d'appel (QB5-6 (a)) : la fonction et ses tests en B5, l'appel dans l'orchestration, après
# resoudre_tables() (spécification de B5e, § 4.4 ; #390) : lignes de code (hors commentaires) qui
# l'appellent, hors de R/tables.R
appels_controle <- unlist(lapply(setdiff(list.files(file.path(racine, "R"), full.names = TRUE), file.path(racine, "R", "tables.R")),
                                 function(f) {
                                   x <- readLines(f, warn = FALSE)
                                   x <- x[grepl("controle_passage_maintien(", x, fixed = TRUE) & !grepl("^\\s*#", x)]
                                   if (length(x)) paste(basename(f), trimws(x)) else character(0)
                                 }))
verifier_egal("controle_passage_maintien() appelée en un seul lieu hors de son module : l'orchestration (R/calculer_provisions.R, .indicateurs_passage_maintien() ; QB5-6 (a), spécification de B5e, § 4.4, #390)",
              appels_controle,
              "calculer_provisions.R lignes <- controle_passage_maintien(tables[[u]], tables[[up]], u, up, g, postes_plan$poste[i])")

section("tables : admission et statut des lois de test de B5 (spécification de B5, § 2.1 et § 2.3, #343, critère 5)")
u_maintien <- data.frame(usage = "maintien_incapacite", garantie = "incapacite", nature = "maintien", axes = "age;anciennete",
                         pas = "mois", stringsAsFactors = FALSE)
entree_b5 <- list(identifiant = "maintien_fictif_b5", empreinte = EMPREINTE_MAINTIEN_B5, statut = "fictive", hors_axes = "refus")
r <- refus_de(ns$resoudre_tables(list(maintien_incapacite = entree_b5), list(maintien_fictif_b5 = maintien_b5),
                                 transform(u_maintien, axes = "age")))
verifier("resoudre_tables(), seul contrôle d'admission : loi anc_600_3 admise sous la forme age;anciennete, refusée sous la forme age (plan_invalide)",
         identical(ns$resoudre_tables(list(maintien_incapacite = entree_b5), list(maintien_fictif_b5 = maintien_b5), u_maintien)$tables,
                   list(maintien_incapacite = maintien_b5)) &&
           !is.null(r) && identical(r$motif, "plan_invalide") &&
           grepl("a pour axes age, anciennete ; formes admises pour l'usage : age$", conditionMessage(r)))
verifier("lois de test de B5 au statut fictive, provenance « loi fictive, sans source (tests B5) » ; le fichier des lois se déclare fictif, sans valeur de l'ANC",
         all(vapply(list(maintien_b5, passage_b5, passage_fautif, maintien_nul), function(t) identical(t$statut, "fictive"), NA)) &&
           identical(PROVENANCE_LOIS_B5, "loi fictive, sans source (tests B5)") &&
           any(grepl("AUCUNE VALEUR DES LOIS DE L'ANC", readLines(file.path(racine, "tests", "b5_lois.R"), warn = FALSE), fixed = TRUE)))

# --- Format natif de l'article 600-2 (spécification de B5b, § 2, #349, point 1) ----------------

section("tables : format anc_600_2, loi fictive maintien_invalidite_fictif_b5b, conversion et borne (spécification de B5b, § 2.2 à 2.7 bis, #349)")
# Loi fictive maintien_invalidite_fictif_b5b (spécification de B5b, § 2.7 bis) : tests/b5b_lois.R,
# littéraux, statut fictive ; AUCUNE VALEUR DES LOIS DE L'ANC (M1181).
source(file.path(racine, "tests", "b5b_lois.R"))
df_inv <- b5b_maintien_invalidite_fictif()
inv <- ns$construire_table(df_inv, "anc_600_2", "maintien_invalidite_fictif_b5b", "fictive", PROVENANCE_LOIS_B5B)
# Empreinte mesurée le 14 décembre 2026 (R 4.3.3) : écrite en dur.
EMPREINTE_INVALIDITE_B5B <- "2f3d9dc60a86a6c9c01c2c172ff4c2d0"
canonique_inv <- tempfile("anc-600-2-", fileext = ".csv")
writeBin(b5b_canonique(df_inv), canonique_inv)
md5_inv <- unname(as.character(tools::md5sum(canonique_inv)))
cat("    mesure : lignes, somme des effectifs, plus petit effectif, md5 du fichier canonique =", nrow(df_inv),
    sprintf("%.0f", sum(df_inv$effectif)), min(df_inv$effectif), md5_inv, "\n")
verifier_egal("loi fictive du § 2.7 bis : 734 lignes, somme des effectifs 2 586 271, plus petit effectif 382, md5 du fichier canonique 803eb3c7f408bcb0a7c4b80e7d72cebc (littéraux contrôlés)",
              list(nrow(df_inv), sum(df_inv$effectif), min(df_inv$effectif), md5_inv),
              list(734L, 2586271, 382, "803eb3c7f408bcb0a7c4b80e7d72cebc"))
verifier_egal("loi fictive du § 2.7 bis : cellules en dur l(<=30, 5), l(<=30, 6), l(<=30, 19), l(<=30, 20), l(25, 21), l(45, 0 à 2), l(60, 1), l(60, 2), l(61, 0)",
              df_inv$effectif[c(which(is.na(df_inv$age_min) & df_inv$anciennete %in% c(5L, 6L, 19L, 20L)),
                                which(df_inv$age_min %in% 25L & df_inv$anciennete == 21L),
                                which(df_inv$age_min %in% 45L & df_inv$anciennete <= 2L),
                                which(df_inv$age_min %in% 60L & df_inv$anciennete >= 1L),
                                which(df_inv$age_min %in% 61L))],
              c(6591, 6064, 2051, 1887, 1745, 10000, 8900, 7921, 8600, 7396, 10000))
verifier_egal("formats_tables() : anc_600_2 (age_min;age_max;anciennete;effectif, integer x 3 puis numeric), nature maintien, conversion convertir_maintien (seule implémentation, G1)",
              as.list(ft[ft$format == "anc_600_2", c("format", "nature", "colonnes", "types", "conversion")]),
              list(format = "anc_600_2", nature = "maintien", colonnes = "age_min;age_max;anciennete;effectif",
                   types = "integer;integer;integer;numeric", conversion = "convertir_maintien"))
verifier("description de anc_600_2 : texte en vigueur (article 61 du règlement ANC 2016-12), fichier long, classe ouverte portée par le fichier, borne lue dans le fichier",
         grepl("article 61 du r\u00e8glement ANC 2016-12", ft$description[6L], fixed = TRUE) &&
           grepl("une ligne par cellule publi\u00e9e", ft$description[6L], fixed = TRUE) &&
           grepl("port\u00e9e par le fichier", ft$description[6L], fixed = TRUE) &&
           grepl("lue dans le fichier", ft$description[6L], fixed = TRUE))
verifier_egal("table_provie de maintien_invalidite_fictif_b5b : nature maintien, axes age 0:62 (dernier âge + 1) puis anciennete 0:42 (K = max d(x) = 42), pas an, statut fictive, origine avec borne 62 (entier lu dans le fichier), empreinte en dur inchangée",
              list(names(inv), inv$nature, inv$axes, inv$pas, inv$statut, inv$origine, dim(inv$valeurs)),
              list(c("identifiant", "nature", "axes", "pas", "valeurs", "statut", "origine"), "maintien",
                   list(age = 0:62, anciennete = 0:42), "an", "fictive",
                   list(format_natif = "anc_600_2", provenance = PROVENANCE_LOIS_B5B, conversion = "convertir_maintien",
                        empreinte = EMPREINTE_INVALIDITE_B5B, borne = 62L), c(63L, 43L)))
verifier("amendement des axes (décision du mainteneur du 14/12/2026) : ligne de l'âge 62 et colonne de l'ancienneté 42 entièrement NA",
         all(is.na(inv$valeurs[63L, ])) && all(is.na(inv$valeurs[, 43L])))
seconde_voie_inv <- ns$empreinte(do.call(c, lapply(names(df_inv), function(k) {
  c(ns$ecrire_valeurs(k, "octets"), ns$ecrire_valeurs(df_inv[[k]], "octets"))
})))
verifier("empreinte de maintien_invalidite_fictif_b5b : règle inchangée (nom puis valeurs de chaque colonne, ordre du format), égale à la seconde voie",
         identical(seconde_voie_inv, EMPREINTE_INVALIDITE_B5B))
verifier("origine$borne propre à anc_600_2 : les autres formats gardent leurs quatre champs (maintien_fictif_b5, passage_fictif_b5, mortalite_fictive_b2)",
         all(vapply(list(maintien_b5, passage_b5, mortalite), function(t) {
           identical(names(t$origine), c("format_natif", "provenance", "conversion", "empreinte"))
         }, NA)))
inv_60 <- ns$construire_table(b5b_maintien_invalidite_fictif(60L), "anc_600_2", "maintien_invalidite_fictif_b5b_60", "fictive",
                              PROVENANCE_LOIS_B5B)
# axes mesurés le 14 décembre 2026 (reprise du rang 1) : age 0:61, anciennete 0:40
verifier_egal("borne lue, non fixée (§ 2.5) : variante de borne 60 (lignes fermées x <= 60 et x + k <= 60) : origine$borne 60, axes age 0:61 et anciennete 0:40",
              list(inv_60$origine$borne, inv_60$axes), list(60L, list(age = 0:61, anciennete = 0:40)))
p_inv <- ns$probabilite(inv, age = c(25L, 30L, 31L, 25L, 60L), anciennete = c(5L, 5L, 5L, 20L, 1L))
cat("    mesure : p(25, 5), p(30, 5), p(31, 5), p(25, 20), p(60, 1) =", sprintf("%.15g", p_inv), "\n")
verifier("conversion (§ 2.4, § 2.7 bis, valeurs en dur à 1e-15 près) : p(25, 5) = p(30, 5) = 6 064 / 6 591 = 0,92004248217266 (classe) ; p(31, 5) = 0,918085595950299 (ligne fermée) ; p(25, 20) = 1 745 / 1 887 = 0,924748277689454 (jonction) ; p(60, 1) = 0,86",
         all(abs(as.vector(p_inv) - c(0.92004248217266, 0.92004248217266, 0.918085595950299, 0.924748277689454, 0.86)) <= 1e-15) &&
           identical(p_inv[[1L]], p_inv[[2L]]) &&
           identical(attributes(p_inv), list(hors_axes = integer(0), hors_domaine = integer(0))))
verifier("classe ouverte (§ 2.4) : les âges 0 à 30 lisent les valeurs de la classe aux anciennetés 0 à 19, à l'identique",
         all(vapply(0:30, function(x) identical(inv$valeurs[x + 1L, 1:20], inv$valeurs[31L, 1:20]), NA)))
# trajectoires reconstituées par la règle de la contrainte 7 : classe seule (âges 0 à 19), classe
# puis ligne fermée (20 à 30), ligne fermée seule (31 à 61)
traj_inv <- function(x) {
  cl <- df_inv[is.na(df_inv$age_min) & x <= 30L, ]
  li <- df_inv[df_inv$age_min %in% x, ]
  r <- rbind(cl, li)
  r$effectif[order(r$anciennete)]
}
# matrice des âges 0 à 61 et anciennetés 0 à 41, telle qu'avant l'amendement des axes (version
# rendue au premier passage du rang 1) : 1 - convertir_lx_qx() de chaque trajectoire, NA au-delà
valeurs_avant_inv <- t(vapply(0:61, function(x) {
  l <- traj_inv(x)
  q <- 1 - as.vector(ns$convertir_lx_qx(seq_along(l) - 1L, l)$valeurs)
  c(q, rep(NA_real_, 42L - length(q)))
}, numeric(42L)))
verifier("une seule implémentation (G1) : inv$valeurs[1:62, 1:42] identical() à la matrice des trajectoires reconstituées (1 - convertir_lx_qx(), NA au-delà), inchangée par l'amendement des axes",
         identical(inv$valeurs[1:62, 1:42], valeurs_avant_inv))
# amendement des axes (décision du mainteneur du 14/12/2026) : la ligne NA de l'âge 62 et la
# colonne NA de l'ancienneté 42 font de tout point au-delà des cellules publiées un point hors
# domaine (probabilite() ramène le point sur une cellule NA), jamais hors des axes, quelle que soit
# la déclaration hors_axes, et sans erreur sans déclaration
pts_inv <- list(age = c(18L, 61L, 60L, 40L, 62L, 63L, 40L, 20L, 20L, 0L),
                anciennete = c(20L, 0L, 2L, 22L, 0L, 0L, 42L, 42L, 43L, 45L))
h_rf <- ns$probabilite(inv, age = pts_inv$age, anciennete = pts_inv$anciennete, hors_axes = "refus")
h_dv <- ns$probabilite(inv, age = pts_inv$age, anciennete = pts_inv$anciennete, hors_axes = "derniere_valeur")
h_sd <- ns$probabilite(inv, age = pts_inv$age, anciennete = pts_inv$anciennete)
verifier_egal("probabilite() (§ 2.6, QR-1 (a), QR-2 (a) ; axes amendés) : (18, 20), (61, 0), (60, 2), (40, 22), (62, 0), (63, 0), (40, 42), (20, 42), (20, 43), (0, 45) hors domaine, NA sous refus, sous derniere_valeur et sans déclaration ; aucun point hors des axes",
              list(as.vector(h_rf), attributes(h_rf), as.vector(h_dv), attributes(h_dv), as.vector(h_sd), attributes(h_sd)),
              list(rep(NA_real_, 10L), list(hors_axes = integer(0), hors_domaine = 1:10),
                   rep(NA_real_, 10L), list(hors_axes = integer(0), hors_domaine = 1:10),
                   rep(NA_real_, 10L), list(hors_axes = integer(0), hors_domaine = 1:10)))
p_20_41 <- ns$probabilite(inv, age = 20L, anciennete = 41L)
verifier("p(20, 41) = l(20, 42) / l(20, 41) = 382 / 411 à 1e-15 près (dernière cellule publiée de la plus petite ligne fermée), point dans les axes",
         abs(as.vector(p_20_41) - 382 / 411) <= 1e-15 &&
           identical(attributes(p_20_41), list(hors_axes = integer(0), hors_domaine = integer(0))))
# lecture générique : lire_table() lit anc_600_2 par formats_tables(), age_min vide pour la classe
lignes_inv <- c("age_min,age_max,anciennete,effectif",
                sprintf("%s,%d,%d,%.0f", ifelse(is.na(df_inv$age_min), "", df_inv$age_min), df_inv$age_max, df_inv$anciennete,
                        df_inv$effectif))
verifier("lire_table() lit anc_600_2 (lecture générique de formats_tables() ; age_min vide pour la classe ouverte) : même objet que construit en mémoire",
         identical(lire_table(fichier_csv(lignes_inv), "anc_600_2", "maintien_invalidite_fictif_b5b", "fictive",
                              PROVENANCE_LOIS_B5B), inv))
verifier_refus("anc_600_2, age_min en double (mémoire) : type_incompatible, sans conversion",
               ns$construire_table(transform(df_inv, age_min = as.double(age_min)), "anc_600_2", "a2", "fictive", "x"),
               "type_incompatible")
verifier_refus("anc_600_2, colonnes dans un autre ordre : format_table_inconnu",
               ns$construire_table(df_inv[c(2L, 1L, 3L, 4L)], "anc_600_2", "a2", "fictive", "x"), "format_table_inconnu")
inv_dec <- df_inv
inv_dec$effectif[inv_dec$age_min %in% 45L] <- inv_dec$effectif[inv_dec$age_min %in% 45L] * 1.5 + 0.25
verifier("effectifs entiers et effectif 10 000 à l'année 0 non exigés (QB5b-2 (a)) : ligne 45 à 15 000,25 ... admise",
         is.null(refus_de(ns$construire_table(inv_dec, "anc_600_2", "a2", "fictive", "x"))))
# sans classe ouverte (« au plus une classe », contrainte 3) : lignes fermées 31 à 61 seules ; l'axe
# age commence à 0 (§ 2.4), les âges 0 à 30 sans cellule publiée sont hors domaine (jamais la ligne 31)
inv_sans <- ns$construire_table(df_inv[df_inv$age_max >= 31L, ], "anc_600_2", "a2", "fictive", "x")
p_sans <- ns$probabilite(inv_sans, age = c(30L, 31L, 62L, 31L), anciennete = c(0L, 31L, 0L, 0L))
verifier_egal("sans classe ouverte (lignes 31 à 61) : borne 62, axes age 0:62 et anciennete 0:31 ; (30, 0), (31, 31), (62, 0) hors domaine, p(31, 0) = 0,918",
              list(inv_sans$origine$borne, inv_sans$axes, as.vector(p_sans), attributes(p_sans)),
              list(62L, list(age = 0:62, anciennete = 0:31), c(NA, NA, NA, 9180 / 10000),
                   list(hors_axes = integer(0), hors_domaine = 1:3)))

section("tables : refus du format anc_600_2, un par contrainte (spécification de B5b, § 2.3, contraintes 1 à 10, #349)")
# Message « table a2 (format anc_600_2) : <contrainte> (colonne <c>), ligne <k> » ; rangs des lignes
# de maintien_invalidite_fictif_b5b mesurés le 14 décembre 2026 : ligne 20, rangs 1 à 22 ; ligne 25,
# k = 21 au rang 101 ; classe « 30 ans ou moins », rangs 176 à 196 ; ligne 30, rangs 197 à 208 ;
# ligne 31, k = 0 au rang 209 ; ligne 40, k = 5, 6, 21, 22 aux rangs 466, 467, 482, 483 ; ligne 45,
# rangs 566 (k = 0) à 583 ; ligne 61 au rang 734.
# Champs vérifiés : motif, message, colonne et identifiants (rang de la ligne fautive ; vide pour
# un refus sans ligne : contrainte 1, sans colonne, comme les autres formats).
refus_inv <- function(nom, df, contrainte, ligne, colonne = NA_character_) {
  r <- refus_de(ns$construire_table(df, "anc_600_2", "a2", "fictive", "x"))
  attendu <- paste0("table a2 (format anc_600_2) : ", contrainte,
                    if (!is.na(colonne)) paste0(" (colonne ", colonne, ")") else "",
                    if (!is.na(ligne)) paste0(", ligne ", ligne) else "")
  # le refus garde son message en UTF-8 : sous une locale C, les littéraux accentués du fichier,
  # lus sans marque, sont marqués UTF-8 pour la comparaison exacte
  Encoding(attendu) <- "UTF-8"
  verifier_egal(paste0("anc_600_2, refus ", nom), list(r$motif, conditionMessage(r), r$colonne, r$identifiants),
                list("format_table_inconnu", attendu, colonne, if (is.na(ligne)) character(0) else as.character(ligne)))
}
cellule_inv <- function(ligne, colonne, valeur) { d <- df_inv; d[[colonne]][ligne] <- valeur; d }
refus_inv("1 : une seule ligne", df_inv[1L, ], "au moins deux lignes attendues", NA)
refus_inv("2 : age_max manquant (ligne 3)", cellule_inv(3L, "age_max", NA_integer_), "age_max manquant", 3L, "age_max")
refus_inv("2 : age_max négatif (ligne 1, avant l'écart à age_min qu'il crée)", cellule_inv(1L, "age_max", -1L),
          "age_max négatif", 1L, "age_max")
refus_inv("2 : ancienneté manquante (ligne 4)", cellule_inv(4L, "anciennete", NA_integer_), "ancienneté manquante", 4L,
          "anciennete")
refus_inv("2 : ancienneté négative (ligne 200)", cellule_inv(200L, "anciennete", -1L), "ancienneté négative", 200L,
          "anciennete")
refus_inv("2 : effectif non fini (ligne 7)", cellule_inv(7L, "effectif", Inf), "effectif manquant ou non fini", 7L, "effectif")
refus_inv("2 : effectif négatif (ligne 8)", cellule_inv(8L, "effectif", -1), "effectif négatif", 8L, "effectif")
refus_inv("3 : age_min différent de age_max (ligne 5)", cellule_inv(5L, "age_min", 21L),
          "age_min différent de age_max (NA pour la classe ouverte)", 5L, "age_min")
refus_inv("3 : seconde classe ouverte (ligne 209, age_max 31)", cellule_inv(209L, "age_min", NA_integer_),
          "plus d'une classe ouverte (age_min NA)", 209L, "age_min")
refus_inv("4 : clé en double (ligne 11, ancienneté 30 de la ligne 20 répétée)", cellule_inv(11L, "anciennete", 30L),
          "clé (age_min, age_max, anciennete) en double", 11L, "anciennete")
ordre_inv <- paste0("ordre attendu : age_max croissant, classe ouverte avant la ligne fermée de même age_max,",
                    " ancienneté croissante")
refus_inv("5 : anciennetés décroissantes (lignes 2 et 3 permutées)", df_inv[c(1L, 3L, 2L, 4:734), ], ordre_inv, 3L, "anciennete")
refus_inv("5 : classe après la ligne fermée 30 (ligne 188)", df_inv[c(1:175, 197:208, 176:196, 209:734), ], ordre_inv, 188L,
          "age_min")
refus_inv("5 : ligne 21 avant la ligne 20 (ligne 22)", df_inv[c(23:43, 1:22, 44:734), ], ordre_inv, 22L, "age_max")
refus_inv("6 : aucune ligne fermée (classe seule)", df_inv[176:196, ],
          "au moins une ligne fermée (age_min renseigné) attendue", 1L, "age_min")
classe_18 <- df_inv[176:196, ]
classe_18$age_max <- 18L
refus_inv("6 : classe « 18 ans ou moins » disjointe de la ligne 20 (ligne 22)", rbind(classe_18, df_inv[-(176:196), ]),
          "classe ouverte (18 ans ou moins) disjointe de la plus petite ligne fermée (20) ; âges consécutifs attendus",
          22L, "age_max")
refus_inv("6 : ligne fermée 45 retirée (ligne 566, première de la ligne 46)", df_inv[-(566:583), ],
          "âges des lignes fermées entiers consécutifs attendus", 566L, "age_max")
refus_inv("7 : cellule (25, 20) publiée par la classe et par la ligne 25 (ligne 101)",
          rbind(df_inv[1:100, ], data.frame(age_min = 25L, age_max = 25L, anciennete = 20L, effectif = 1887), df_inv[101:734, ]),
          "cellule publiée par la classe ouverte et par la ligne fermée de même âge", 101L, "anciennete")
refus_inv("7 : ancienneté 5 de la ligne 40 retirée (ligne 466)", df_inv[-466L, ],
          "anciennetés contiguës de 0 à d(x) attendues", 466L, "anciennete")
refus_inv("7 : ancienneté 21 de la ligne 25 retirée, trou à la jonction (ligne 101)", df_inv[-101L, ],
          "anciennetés contiguës de 0 à d(x) attendues", 101L, "anciennete")
r <- refus_de(ns$construire_table(data.frame(age_min = c(NA, 5L), age_max = 4:5, anciennete = c(0L, 0L), effectif = c(10, 10)),
                                 "anc_600_2", "a2", "fictive", "x"))
verifier_egal("anc_600_2, refus 7 : aucun âge à deux anciennetés (classe « 4 ans ou moins » et ligne 5, une cellule chacune) : aucune probabilité définie ; colonne anciennete, sans ligne (identifiants vide)",
              list(r$motif, conditionMessage(r), r$colonne, r$identifiants),
              list("format_table_inconnu",
                   "table a2 (format anc_600_2) : au moins un \u00e2ge \u00e0 l'entr\u00e9e \u00e0 deux anciennet\u00e9s attendu (colonne anciennete)",
                   "anciennete", character(0)))
# 7, volet 2 : la classe, prise seule, sans trou, contrôlée sans condition (reprise du rang 1, R4) :
# classe « 0 an ou moins » aux anciennetés 0 à 2 puis 5 et 6, trou comblé par la ligne fermée 0
# (anciennetés 3 et 4) ; refus à la première ligne de la classe après le trou (ancienneté 5, rang 4)
refus_inv("7 : classe trouée (0 à 2, puis 5 et 6) comblée par la ligne fermée 0 (ligne 4)",
          data.frame(age_min = c(NA, NA, NA, NA, NA, 0L, 0L, rep(1L, 6L)), age_max = c(rep(0L, 7L), rep(1L, 6L)),
                     anciennete = c(0:2, 5:6, 3:4, 0:5), effectif = c(100, 90, 80, 50, 40, 70, 60, 100, 90, 80, 70, 60, 50)),
          "anciennetés contiguës de 0 à d(x) attendues", 4L, "anciennete")
refus_inv("8 : l(45, 0) nul (ligne 566, avant la hausse qu'il crée)", cellule_inv(566L, "effectif", 0),
          "effectif nul à l'ancienneté 0 ; strictement positif attendu", 566L, "effectif")
refus_inv("9 : l(45, 2) = 8 901 > l(45, 1) = 8 900 (ligne 568)", cellule_inv(568L, "effectif", 8901),
          "effectifs croissants ; non croissants attendus le long de chaque âge à l'entrée (jonction comprise)",
          568L, "effectif")
refus_inv("9 : jonction, l(25, 21) = 1 888 > l(<=30, 20) = 1 887 (ligne 101)", cellule_inv(101L, "effectif", 1888),
          "effectifs croissants ; non croissants attendus le long de chaque âge à l'entrée (jonction comprise)",
          101L, "effectif")
refus_inv("10 : ligne 40 finie à 61, avant la borne 62 (ligne 482)", df_inv[-483L, ],
          "ligne finie avant la borne 62 (âge à l'entrée + ancienneté) ; seule la dernière ligne peut finir avant",
          482L, "anciennete")
inv_sans_61 <- ns$construire_table(df_inv[-734L, ], "anc_600_2", "a2", "fictive", "x")
p_sans_61 <- ns$probabilite(inv_sans_61, age = 61L, anciennete = 0L)
verifier("10 : la dernière ligne (61) finit avant la borne, admise (texte en vigueur lu tel quel, § 2.1) ; sans elle, la ligne 60 devient la dernière : borne 62, axes age 0:61 et anciennete 0:42, (61, 0) hors domaine",
         is.null(refus_de(ns$construire_table(df_inv, "anc_600_2", "a2", "fictive", "x"))) &&
           identical(inv_sans_61$origine$borne, 62L) && identical(inv_sans_61$axes, list(age = 0:61, anciennete = 0:42)) &&
           identical(attributes(p_sans_61), list(hors_axes = integer(0), hors_domaine = 1L)) && is.na(p_sans_61[[1L]]))
# 10 : borne sur tous les âges de l'axe, âges de la seule classe compris (reprise du rang 1, R3)
classe_inv <- function(age_max, anciennetes, effectifs) {
  data.frame(age_min = NA_integer_, age_max = age_max, anciennete = anciennetes, effectif = effectifs)
}
ligne_inv <- function(x, anciennetes, effectifs) data.frame(age_min = x, age_max = x, anciennete = anciennetes, effectif = effectifs)
refus_inv("10 : classe « 19 ans ou moins » aux années 0 à 50 (B = 19 + 50 = 69), lignes 20 et 21 finies à 22 (ligne 54, dernière cellule de la ligne 20)",
          rbind(classe_inv(19L, 0:50, seq(1000, 500, by = -10)), ligne_inv(20L, 0:2, c(100, 90, 80)), ligne_inv(21L, 0:1, c(100, 90))),
          "ligne finie avant la borne 69 (âge à l'entrée + ancienneté) ; seule la dernière ligne peut finir avant", 54L, "anciennete")
t_19 <- ns$construire_table(rbind(classe_inv(19L, 0:2, c(100, 90, 80)), ligne_inv(20L, 0:2, c(100, 90, 80)), ligne_inv(21L, 0:1, c(100, 90))),
                            "anc_600_2", "a2", "fictive", "x")
verifier_egal("10 : classe « 19 ans ou moins » aux années 0 à 2 (19 + 2 = 21 < 22), lignes 20 et 21 finies à 22 : admise, borne 22 (les âges de la seule classe sous f0 peuvent finir avant B)",
              t_19$origine$borne, 22L)
# 10 : âges au-delà de f1 + 1 couverts par la seule classe (interprétation retenue, R5) : seul
# age_max de la classe = f1 + 1 est admis (dernier âge de l'axe) ; la classe d'age_max au-delà de
# f1 + 1 est refusée comme telle (M-C de la revue finale : classe et age_max nommés, première ligne
# de la classe, colonne age_max), sauf ligne fautive antérieure de la contrainte 10
refus_inv("10 : classe « 22 ans ou moins » au-delà de la dernière ligne fermée 20 + 1 (ligne 3, première ligne de la classe)",
          rbind(ligne_inv(20L, 2:3, c(4, 2)), classe_inv(22L, 0:1, c(10, 8))),
          "classe ouverte (22 ans ou moins) au-delà de la plus grande ligne fermée (20) + 1 ; age_max de la classe au plus 21 attendu",
          3L, "age_max")
refus_inv("10 : classe « 22 ans ou moins » au-delà de la ligne fermée 20 + 1, ligne 19 finie à 21 avant la borne 23 (ligne 1, antérieure à la classe)",
          rbind(ligne_inv(19L, 2L, 6), ligne_inv(20L, 2:3, c(4, 2)), classe_inv(22L, 0:1, c(10, 8))),
          "ligne finie avant la borne 23 (âge à l'entrée + ancienneté) ; seule la dernière ligne peut finir avant", 1L, "anciennete")
t_21 <- ns$construire_table(rbind(ligne_inv(20L, 2:3, c(4, 2)), classe_inv(21L, 0:1, c(10, 8))), "anc_600_2", "a2", "fictive", "x")
verifier_egal("10 : classe « 21 ans ou moins », age_max = f1 + 1 (dernier âge de l'axe, fini à 22 <= 23) : admise, borne 23, axes age 0:22 et anciennete 0:3",
              list(t_21$origine$borne, t_21$axes), list(23L, list(age = 0:22, anciennete = 0:3)))

section("tables : statut et provenance de la loi de test de B5b (spécification de B5b, § 2.7, #349)")
verifier("loi de test de B5b au statut fictive, provenance « loi fictive, sans source (tests B5b) » ; le fichier des lois se déclare fictif, sans valeur de l'ANC",
         all(vapply(list(inv, inv_60), function(t) identical(t$statut, "fictive"), NA)) &&
           identical(PROVENANCE_LOIS_B5B, "loi fictive, sans source (tests B5b)") &&
           any(grepl("AUCUNE VALEUR DES LOIS DE L'ANC", readLines(file.path(racine, "tests", "b5b_lois.R"), warn = FALSE), fixed = TRUE)))

section("tables : admission par le pas de l'usage (spécification de B5b, § 5.6, erratum 0.1.2 ; M1266 ; #377, rang 4a)")
# Pas de l'usage : colonne `pas` de transitions.csv (maintien_incapacite au pas mois,
# maintien_invalidite au pas an), passée par l'orchestration dans usages_exiges ; NA : aucun contrôle.
u_inv <- data.frame(usage = "maintien_invalidite", garantie = "invalidite", nature = "maintien", axes = "age;anciennete", pas = "an",
                    stringsAsFactors = FALSE)
entree_inv <- list(identifiant = "maintien_invalidite_fictif_b5b", empreinte = inv$origine$empreinte, statut = "fictive",
                   hors_axes = "refus")
r_600_3 <- refus_de(ns$resoudre_tables(list(maintien_invalidite = entree_b5), list(maintien_fictif_b5 = maintien_b5), u_inv))
r_600_2 <- refus_de(ns$resoudre_tables(list(maintien_incapacite = entree_inv), list(maintien_invalidite_fictif_b5b = inv), u_maintien))
verifier_egal("M1266 : anc_600_3 (pas mois) sous maintien_invalidite (pas an) et anc_600_2 (pas an) sous maintien_incapacite (pas mois) : plan_invalide, usage, table, pas de la table et de l'usage nommés ; témoins : chaque loi admise sous l'usage de son pas, et sous un pas NA (aucun contrôle)",
              list(r_600_3$motif, r_600_3$usage, r_600_3$recu, r_600_3$attendu, conditionMessage(r_600_3),
                   r_600_2$motif, r_600_2$usage, conditionMessage(r_600_2),
                   ns$resoudre_tables(list(maintien_invalidite = entree_inv), list(maintien_invalidite_fictif_b5b = inv), u_inv)$tables,
                   ns$resoudre_tables(list(maintien_incapacite = entree_b5), list(maintien_fictif_b5 = maintien_b5), u_maintien)$tables,
                   ns$resoudre_tables(list(maintien_invalidite = entree_b5), list(maintien_fictif_b5 = maintien_b5),
                                      transform(u_inv, pas = NA_character_))$tables),
              list("plan_invalide", "maintien_invalidite", "maintien_fictif_b5", "tables$maintien_invalidite$identifiant",
                   "plan : tables$maintien_invalidite : la table maintien_fictif_b5 est au pas mois ; pas de l'usage : an",
                   "plan_invalide", "maintien_incapacite",
                   "plan : tables$maintien_incapacite : la table maintien_invalidite_fictif_b5b est au pas an ; pas de l'usage : mois",
                   list(maintien_invalidite = inv), list(maintien_incapacite = maintien_b5), list(maintien_invalidite = maintien_b5)))
verifier("usages_exiges sans colonne pas : erreur de programmation de resoudre_tables()",
         inherits(tryCatch(ns$resoudre_tables(list(), list(), u_inv[c("usage", "garantie", "nature", "axes")]), error = function(e) e),
                  "error"))

section("tables : pas annuel de mortalite_arret_travail, usage sans transition (#413 ; spécification de B5c, § 10.2 ; ADR 0014, point 13, annotation du 22 décembre 2026)")
# Postes du plan et plan canonique réduits, en mémoire, à ce que lisent .usages_poste() et .usages_exiges().
k413 <- catalogue_garanties()
pp413 <- data.frame(garantie = "deces", poste = "maintien_garantie_deces", stringsAsFactors = FALSE)
cp413 <- function(m) list(postes = list(deces = list(maintien_garantie_deces = list(methode = m, parametres = list()))))
lignes413 <- data.frame(usage = c("maintien_incapacite", "maintien_invalidite", "mortalite_arret_travail", "passage_invalidite", "serie_tme"),
                        garantie = c("incapacite", "invalidite", "deces", "incapacite", "deces"),
                        nature = c("maintien", "maintien", "mortalite", "passage", "taux"),
                        axes = c("age;anciennete", "age;anciennete", "age|age;generation", "age;anciennete", "date"),
                        pas = c("mois", "an", "an", "mois", NA), stringsAsFactors = FALSE)
verifier_egal(".usages_exiges() (spécification de B5c, § 10.4 ; #414) : maintien_deces_decompose lit mortalite_arret_travail, au pas annuel déclaré, les trois lois de l'arrêt sous la garantie liée qui les porte, à leur pas, et la série TME",
              ns$.usages_exiges(pp413, cp413("maintien_deces_decompose"), k413), lignes413)
exiges_t413 <- ns$.usages_exiges(pp413, cp413("temporaire_deces_arret"), k413)
verifier_egal(".usages_exiges() : temporaire_deces_arret, mortalite_arret_travail et la série TME seules", exiges_t413,
              `rownames<-`(lignes413[c(3L, 5L), ], NULL))
verifier_egal(".usages_exiges() : une autre méthode ne lit pas l'usage", ns$.usages_exiges(pp413, cp413("capital_dossier"), k413)$usage,
              "serie_tme")
u413 <- exiges_t413[1L, ]
verifier_egal("resoudre_tables() : tables annuelles, par âge puis par âge et génération : admises, rendues telles quelles",
              lapply(list(entree_m, entree_g), function(e) ns$resoudre_tables(list(mortalite_arret_travail = e), recues_ax, u413)$tables),
              list(list(mortalite_arret_travail = mortalite), list(mortalite_arret_travail = generation)))
mensuelle413 <- mortalite
mensuelle413$pas <- "mois"
r <- refus_de(ns$resoudre_tables(list(mortalite_arret_travail = entree_m), list(mortalite_fictive_b2 = mensuelle413), u413))
verifier_egal("resoudre_tables() : table au pas mensuel : plan_invalide qui nomme l'usage, la table et le pas attendu",
              list(r$motif, r$usage, r$attendu, r$recu, conditionMessage(r)),
              list("plan_invalide", "mortalite_arret_travail", "tables$mortalite_arret_travail$identifiant", "mortalite_fictive_b2",
                   "plan : tables$mortalite_arret_travail : la table mortalite_fictive_b2 est au pas mois ; pas de l'usage : an"))
# garantie qui porte la ligne d'usage d'une loi liée (§ 10.1)
g413 <- function(usage, k = k413, m = "maintien_deces_decompose") {
  tryCatch(ns$.garantie_usage(cp413(m), "deces", "maintien_garantie_deces", usage, k), error = function(e) conditionMessage(e))
}
k413_sans <- k413
k413_sans$usages_tables <- k413$usages_tables[k413$usages_tables$usage != "maintien_invalidite", ]
verifier_egal(".garantie_usage() : usage de deces, série TME, lois des garanties liées par maintien_garantie_deces ; loi liée sans ligne : erreur interne ; autre méthode : garantie du poste",
              list(vapply(c("mortalite_arret_travail", "serie_tme", "maintien_incapacite", "passage_invalidite", "maintien_invalidite"),
                          g413, "", USE.NAMES = FALSE),
                   g413("maintien_invalidite", k413_sans), g413("maintien_invalidite", m = "capital_dossier")),
              list(c("deces", "deces", "incapacite", "incapacite", "invalidite"),
                   "erreur interne de provie : .garantie_usage() : usage maintien_invalidite porté par 0 garantie(s) liée(s) à deces (une attendue)",
                   "deces"))
