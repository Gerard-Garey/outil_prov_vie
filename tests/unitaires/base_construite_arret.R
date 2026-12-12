# Tests de l'automate des états de l'arrêt de travail (spécification de B5,
# docs/specifications/b5-arret-de-travail-v1.md, § 4 ; critères du § 4.5 ; #170) sur la base
# construite `construite-arret-01` (§ 7.2, tests/b5_bases.R). Exécuté par tests/test_unitaires.R :
# le package est installé et chargé, le harnais est sourcé, `racine` est défini. Valeurs en dur
# mesurées sur la base (états, dates, catégories, montants, lignes rechute_hors_delai).

source(file.path(racine, "tests", "b5_bases.R"))
ns <- asNamespace("provie")
b5 <- b5_base_construite_arret_01()
A5 <- D("2025-12-31")
conv5 <- list(age = "revolu")
fam5 <- ns$FAMILLES_CALCUL
# D12 exclu pour engagement (K14) ; D02a sous H (hypothèse `regle`) ou conservé (contre-témoin)
decl5 <- function(d02a) {
  if (d02a == "H") {
    list(exclusions = data.frame(motif = "D12", famille = "engagement", action = "exclure", stringsAsFactors = FALSE),
         hypotheses = data.frame(motif = "D02a", referentiel = ns$REFERENTIELS, poste = "tous", valeur = "regle",
                                 stringsAsFactors = FALSE))
  } else {
    list(exclusions = data.frame(motif = c(rep("D02a", length(fam5)), "D12"), famille = c(fam5, "engagement"),
                                 action = c(rep("conserver", length(fam5)), "exclure"), stringsAsFactors = FALSE))
  }
}
vue5 <- function(b, d02a = "conserver") ns$vue_a_date(b, A5, decl5(d02a), conv5)
etats5 <- function(v, famille = "engagement") ns$etats_a_date(v, ns$GARANTIES_ETATS_ARRET, famille)
ligne5 <- function(e) paste(e$id_dossier, e$etat, format(e$date_entree_etat), e$categorie_invalidite, e$montant_en_vigueur)
avec5 <- function(f) { b <- b5; f(b) }
evt5 <- function(b, id, colonne, valeur) { b$evenements[[colonne]][b$evenements$id_evenement == id] <- valeur; b }

section("automate de l'arrêt de travail : listes (spécification de B5, § 4.1 ; #170)")
te5 <- dictionnaire()$types_evenements
verifier_egal("TYPES_AUTOMATE_ARRET = types de niveau sinistre de l'arrêt de travail qui ont un état de départ (types_evenements.csv), types 1 à 6, dans l'ordre du dictionnaire",
              list(ns$TYPES_AUTOMATE_ARRET, te5$ordre[match(ns$TYPES_AUTOMATE_ARRET, te5$type_evenement)]),
              list(te5$type_evenement[te5$niveau == "sinistre" & te5$garanties == "arret_travail" & nzchar(te5$etat_depuis)], 1:6))
verifier_egal("listes de l'automate : TYPES_AUTOMATE (deces) inchangée ; garanties de l'automate deces, incapacite, invalidite ; colonnes de l'automate du sinistre : les sept qu'il lit, sans id_dossier ni montant (spécification de B5, § 4.2, erratum 1.1.0 ; critère 5 du rang 2, #350)",
              list(ns$TYPES_AUTOMATE, ns$.GARANTIES_ETATS, ns$.COLONNES_AUTOMATE_EVENEMENTS_ARRET),
              list(c("fixation_capital", "cloture_dossier", "reouverture_dossier"), c("deces", "incapacite", "invalidite"),
                   c("id_evenement", "id_sinistre", "type_evenement", "date_effet", "date_saisie", "motif", "categorie_invalidite")))
verifier_egal(".dans_delai_rechute() (prédicat de D08, délai strict) : 0 et 59 dans un délai de 60 ; 60, -1 et NA hors",
              ns$.dans_delai_rechute(c(0, 59, 60, -1, NA, 10), c(60, 60, 60, 60, 60, NA)), c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE))
# critère 6 du § 4.5 : table de correspondance classe du dictionnaire -> état du catalogue ;
# ses clés sont exactement les classes d'état de l'automate des types de l'arrêt de travail
# (etat_depuis, préfixe « classe: » de etat_vers, hors « anterieur »), plus l'état « inconnu » de
# .pas_d12() (sortie de motif absent ou hors de la liste)
classes5 <- function(x) unique(sub(":.*$", "", unlist(lapply(x, ns$eclater_champ))))
te_at5 <- te5[te5$garanties == "arret_travail" & te5$niveau == "sinistre", ]
verifier_egal(".ETATS_CATALOGUE_ARRET (seule table classe -> état) : clés = classes de types_evenements.csv (etat_depuis, etat_vers) et inconnu ; eteint -> deces, clos -> clos, retraite -> retraite ; depart et inconnu non déterminés (NA) ; .ETATS_SORTIE_ARRET supprimée",
              list(sort(names(ns$.ETATS_CATALOGUE_ARRET)), unname(ns$.ETATS_CATALOGUE_ARRET), exists(".ETATS_SORTIE_ARRET", envir = ns)),
              list(sort(c(setdiff(classes5(c(te_at5$etat_depuis, te_at5$etat_vers)), "anterieur"), "inconnu")),
                   c(NA, "incapacite", "invalidite", "clos", "deces", "retraite", NA), FALSE))
verifier_egal(".ETATS_CATALOGUE_ARRET lue sur les états de .pas_d12() : sortie de motif deces, retraite, fin_droits, sans motif ; rechute depuis clos:reprise_travail ; rechute depuis clos:fin_droits (suite impossible, NULL)",
              list(ns$.ETATS_CATALOGUE_ARRET[sub(":.*$", "", vapply(c("deces", "retraite", "fin_droits", NA), function(m)
                     ns$.pas_d12(te5, "invalidite", NA, "sortie", m)[1L], ""))],
                   ns$.pas_d12(te5, "clos:reprise_travail", "incapacite", "rechute", NA),
                   ns$.pas_d12(te5, "clos:fin_droits", "incapacite", "rechute", NA)),
              list(c(eteint = "deces", retraite = "retraite", clos = "clos", inconnu = NA), c("incapacite", "incapacite"), NULL))

section("automate de l'arrêt de travail : base construite construite-arret-01 (spécification de B5, § 7.2 ; critère 1 du § 4.5)")
cb5 <- controler_base(b5, A5, decl5("conserver"), conv5)
verifier_egal("construite-arret-01 : types conformes ; détections D12 (EV22, deux constats : X engagement et S), D02a (EV19, R12) ; aucune table refusée",
              list({ controler_types(b5); TRUE }, paste(cb5$controles$code, cb5$controles$identifiants), nrow(cb5$refus_tables)),
              list(TRUE, c("D12 EV22", "D12 EV22", "D02a EV19"), 0L))
v5 <- vue5(b5)
e5 <- etats5(v5)
# critère 7 du § 4.5 : une seule recherche du délai de rechute, lue par D08 (.verdict_d08_brut())
# et par l'automate
verifier_egal(".delai_rechute() (seule recherche, D08 et automate) : SI6 et SI15 (dossiers incapacite de GS1) 60 ; SI13 (invalidite seule), clé inconnue, clé manquante : NA ; paramètre doublé à une autre valeur sur GS1 : NA ; attribut inconnu faux (aucune valeur refusée, #351)",
              list(ns$.delai_rechute(v5$ctx, c("SI6", "SI15", "SI13", "SIX", NA)),
                   { b <- b5
                     x <- b$parametres[b$parametres$parametre == "delai_rechute_jours", ]
                     x$valeur <- 90
                     b$parametres <- rbind(b$parametres, x)
                     ns$.delai_rechute(vue5(b)$ctx, c("SI6", "SI15")) }),
              list(structure(c(60, 60, NA, NA, NA), inconnu = rep(FALSE, 5L)), structure(c(NA_real_, NA_real_), inconnu = c(FALSE, FALSE))))
verifier_egal("etats_a_date(incapacite, invalidite) : une ligne par dossier de l'arrêt de travail ; K1 et K2 (modification programmée après l'arrêté) incapacite au montant 50 ; K6 (rechute dans le délai) incapacite depuis la survenance d'origine, montant de la nouvelle ouverture (42) ; K7 clos (fin_droits) ; K9 invalidite au passage, cat2, deux dossiers ; K12 (conservé) incapacite à la survenance ; K13 invalidite à l'entrée, catégorie changée ; K14 (suite impossible) NA ; K15 (rechute hors délai) incapacite ; K18 deces ; K19 retraite ; K16 (sans dossier) sans ligne",
              ligne5(e5),
              c("DI1 incapacite 2025-07-01 NA 50", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42",
                "DI7 clos 2025-12-15 NA NA", "DI9 invalidite 2025-12-20 cat2 NA", "DV9 invalidite 2025-12-20 cat2 NA",
                "DI12 incapacite 2025-10-01 NA NA", "DV13 invalidite 2025-04-01 cat2 NA", "DV14 NA NA NA NA",
                "DI15 incapacite 2025-02-01 NA NA", "DI18 deces 2025-06-01 NA NA", "DI19 retraite 2025-11-30 NA NA"))
verifier_egal("etats_a_date(arrêt de travail) : état du dossier, sa date et son motif de clôture sans objet (NA) ; instruit lu",
              list(unique(e5$etat_dossier), unique(format(e5$date_etat_dossier)), unique(e5$motif_cloture), unique(e5$instruit)),
              list(NA_character_, NA_character_, NA_character_, TRUE))
verifier_egal("K15 : rechute à 80 jours de la sortie, délai 60 : une ligne rechute_hors_delai (attribut) ; K6 (20 jours) : aucune",
              attr(e5, "rechutes_hors_delai"),
              data.frame(id_dossier = "DI15", id_sinistre = "SI15", id_evenement = "EV25", ecart_jours = 80, delai_rechute_jours = 60,
                         stringsAsFactors = FALSE))
verifier_egal("K6 : rechute à 60 jours de la sortie (délai strict) : ligne rechute_hors_delai, état antérieur rendu ; à 59 jours : aucune ligne",
              lapply(c("2025-08-29", "2025-08-28"), function(d) {
                b <- evt5(evt5(b5, "EV10", "date_effet", D(d)), "EV10", "date_saisie", D(d) + 1)
                e <- etats5(vue5(b))
                h <- attr(e, "rechutes_hors_delai")
                list(ligne5(e[e$id_dossier == "DI6", ]), paste(h$id_dossier, h$ecart_jours))
              }),
              list(list("DI6 incapacite 2025-03-01 NA 42", c("DI6 60", "DI15 80")), list("DI6 incapacite 2025-03-01 NA 42", "DI15 80")))
verifier_egal("K14 : suite impossible, D12 exclure pour engagement : DV14 seul exclu pour engagement (l'appelant filtre) ; aucun pour triangle",
              list(b5$dossiers$id_dossier[v5$exclu$engagement$dossiers], any(v5$exclu$triangle$dossiers)), list("DV14", FALSE))
verifier_egal("K9 : passage_invalidite exclu pour engagement : sans effet pour engagement (incapacite depuis la survenance), lu pour triangle",
              { v <- vue5(b5)
                v$exclu$engagement$evenements[b5$evenements$id_evenement == "EV17"] <- TRUE
                lapply(c("engagement", "triangle"), function(f) { e <- etats5(v, f); ligne5(e[e$id_sinistre == "SI9", ]) }) },
              list(c("DI9 incapacite 2025-06-01 NA NA", "DV9 incapacite 2025-06-01 NA NA"),
                   c("DI9 invalidite 2025-12-20 cat2 NA", "DV9 invalidite 2025-12-20 cat2 NA")))
verifier_egal("D05 : sortie de K7 sans motif, ou de motif hors de la liste (autre, refusé) : état d'arrivée inconnu (NA), date de la sortie ; sortie de K15 sans motif suivie d'une rechute : NA, date NA, sans ligne rechute_hors_delai",
              list(ligne5({ e <- etats5(vue5(evt5(b5, "EV14", "motif", NA))); e[e$id_dossier == "DI7", ] }),
                   ligne5({ e <- etats5(vue5(evt5(b5, "EV14", "motif", "autre"))); e[e$id_dossier == "DI7", ] }),
                   { e <- etats5(vue5(evt5(b5, "EV24", "motif", NA))); list(ligne5(e[e$id_dossier == "DI15", ]),
                                                                           nrow(attr(e, "rechutes_hors_delai"))) }),
              list("DI7 NA 2025-12-15 NA NA", "DI7 NA 2025-12-15 NA NA", list("DI15 NA NA NA NA", 0L)))
# critère 8 du § 4.5 : attribut etats_non_determines, une ligne par état NA, cause unique
nd_attr5 <- function(e) { x <- attr(e, "etats_non_determines"); paste(x$id_dossier, x$id_sinistre, x$cause) }
verifier_egal("etats_non_determines (attribut, critère 8) : DV14 sans_entree (K14) ; sous H, DI12 date_inconnue ; sortie de K7 sans motif ou de motif autre : DI7 sortie_sans_motif ; EV1 retiré : DI1 sans_entree ; sortie de K15 sans motif suivie de la rechute, pour triangle : DI15 rechute_apres_sortie_sans_motif (pour engagement, D12 exclut les événements de SI15 : sans_entree, dossier exclu)",
              list(nd_attr5(e5), nd_attr5(etats5(vue5(b5, "H"))), nd_attr5(etats5(vue5(evt5(b5, "EV14", "motif", NA)))),
                   nd_attr5(etats5(vue5(evt5(b5, "EV14", "motif", "autre")))),
                   nd_attr5({ b <- b5; b$evenements <- b$evenements[b$evenements$id_evenement != "EV1", ]; etats5(vue5(b)) }),
                   { v <- vue5(evt5(b5, "EV24", "motif", NA))
                     list(nd_attr5(etats5(v, "triangle")), nd_attr5(etats5(v)),
                          b5$dossiers$id_dossier[v$exclu$engagement$dossiers]) }),
              list("DV14 SI14 sans_entree", c("DI12 SI12 date_inconnue", "DV14 SI14 sans_entree"),
                   c("DI7 SI7 sortie_sans_motif", "DV14 SI14 sans_entree"), c("DI7 SI7 sortie_sans_motif", "DV14 SI14 sans_entree"),
                   c("DI1 SI1 sans_entree", "DV14 SI14 sans_entree"),
                   list(c("DV14 SI14 sans_entree", "DI15 SI15 rechute_apres_sortie_sans_motif"),
                        c("DV14 SI14 sans_entree", "DI15 SI15 sans_entree"), c("DV14", "DI15"))))
verifier_egal("etats_non_determines : posé avec rechutes_hors_delai si une garantie de l'arrêt de travail est demandée, data.frame à 0 ligne typé sans état NA (incapacite seule) ; absent pour deces seule ; lignes = dossiers d'état NA",
              { e <- ns$etats_a_date(v5, "incapacite", "engagement")
                list(attr(e, "etats_non_determines"), is.null(attr(ns$etats_a_date(v5, "deces", "engagement"), "etats_non_determines")),
                     identical(attr(e5, "etats_non_determines")$id_dossier, e5$id_dossier[is.na(e5$etat)])) },
              list(data.frame(id_dossier = character(0), id_sinistre = character(0), cause = character(0), stringsAsFactors = FALSE),
                   TRUE, TRUE))
# constat C1 de l'audit (spécification de B5, § 4.5, annotation 1.0.6) : aucune ligne
# rechute_hors_delai sous un état final NA
verifier_egal("K15 (rechute hors délai) suivi d'une sortie sans motif (EV32, 2025-09-01) : état NA à la date de la sortie, aucune ligne rechute_hors_delai, cause sortie_sans_motif",
              { b <- b5
                x <- b$evenements[b$evenements$id_evenement == "EV24", ]
                x$id_evenement <- "EV32"
                x$date_effet <- D("2025-09-01")
                x$date_saisie <- D("2025-09-02")
                x$motif <- NA
                x$justificatif <- NA
                b$evenements <- rbind(b$evenements, x)
                e <- etats5(vue5(b))
                list(ligne5(e[e$id_dossier == "DI15", ]), nrow(attr(e, "rechutes_hors_delai")), nd_attr5(e)) },
              list("DI15 NA 2025-09-01 NA NA", 0L, c("DV14 SI14 sans_entree", "DI15 SI15 sortie_sans_motif")))
verifier_egal("sans événement d'entrée (EV1 de K1 retiré) : état non déterminé (NA), montant en vigueur lu (50)",
              ligne5({ b <- b5; b$evenements <- b$evenements[b$evenements$id_evenement != "EV1", ]
                       e <- etats5(vue5(b)); e[e$id_dossier == "DI1", ] }),
              "DI1 NA NA NA 50")
verifier_egal("garanties demandées : incapacite seule (sans attribut si la garantie deces seule est demandée) ; invalidite seule",
              list(etats5(v5)$id_dossier[etats5(v5)$id_dossier %in% ns$etats_a_date(v5, "incapacite", "engagement")$id_dossier],
                   ns$etats_a_date(v5, "invalidite", "engagement")$id_dossier,
                   is.null(attr(ns$etats_a_date(v5, "deces", "engagement"), "rechutes_hors_delai"))),
              list(c("DI1", "DI2", "DI6", "DI7", "DI9", "DI12", "DI15", "DI18", "DI19"), c("DV9", "DV13", "DV14"), TRUE))

section("automate de l'arrêt de travail : date tenue pour inconnue (spécification de B5, § 4.3 ; critère 2 du § 4.5)")
# le sous-ensemble de lignes garde les attributs : etats_non_determines (DI12 sous H) est retiré
# pour comparer les autres dossiers
sans_nd5 <- function(e) { attr(e, "etats_non_determines") <- NULL; e }
vH5 <- vue5(b5, "H")
eH5 <- etats5(vH5)
verifier_egal("K12 (R12) : entrée datée autrement que la survenance ; sous H, date tenue pour inconnue (EV19) et état non déterminé (NA, date et catégorie NA) ; sous conserver, état calculé (incapacite à la survenance) ; autres dossiers identiques",
              list(b5$evenements$id_evenement[ns$dates_inconnues_vue(vH5, "evenements", "date_effet")],
                   ligne5(eH5[eH5$id_dossier == "DI12", ]), ligne5(e5[e5$id_dossier == "DI12", ]),
                   identical(sans_nd5(eH5[eH5$id_dossier != "DI12", ]), sans_nd5(e5[e5$id_dossier != "DI12", ]))),
              list("EV19", "DI12 NA NA NA NA", "DI12 incapacite 2025-10-01 NA NA", TRUE))
# prédicat « état non déterminé » d'engagement (.lectures_dossiers()) : les paramètres de la
# garantie sont lus pour une unité non déterminée (élément parametres, garde lit_par)
nd5 <- function(v, e) {
  l <- ns$.lectures_dossiers(v, e, FALSE, function(t) NULL)
  e$id_dossier[l[[11L]]$unite]
}
verifier_egal(".lectures_dossiers() (même automate, sans seconde implémentation) : unités non déterminées sous H : DI12 (date inconnue) et DV14 (état NA) ; sous conserver : DV14 ; catégorie de EV21 refusée (cat9, portée ligne) : DV13 en plus",
              list(nd5(vH5, eH5), nd5(v5, e5), { v <- vue5(evt5(b5, "EV21", "categorie_invalidite", "cat9")); nd5(v, etats5(v)) }),
              list(c("DI12", "DV14"), "DV14", c("DV13", "DV14")))

section("règle ij_en_vigueur : valeur refusée et survenance inconnue (spécification de B5, § 4.2, erratum 1.1.0 ; critères du rang 2 de B5a, § 4.5, annotation 1.1.0 ; #350)")
# Vue totale (arrêté = date d'extraction, 2026-01-31) pour les dates : à un arrêté antérieur, une
# date d'effet ou de saisie refusée (D02c) rend la visibilité de l'événement non déterminée, il
# sort de la vue et n'est pas apparié (mesuré : EV2 non retenu au 2025-12-31). Le montant refusé
# est un D09 (montant négatif), le type un hors_domaine ; les clés (id_evenement, id_dossier,
# id_sinistre) n'ont pas de refus de portée ligne (.portee_effective() : clé primaire ou
# référence, portée table).
Ax5 <- b5$extraction$date_extraction
vue_x5 <- function(b) ns$vue_a_date(b, Ax5, decl5("conserver"), conv5)
ij5 <- function(v, dossiers = c("DI1", "DI2", "DI6")) {
  e <- etats5(v)
  list(ligne5(e[e$id_dossier %in% dossiers, ]), nd5(v, e))
}
verifier_egal(".COLONNES_REGLE_IJ (liste fermée, seule constante) : par type apparié, identifiant, type, dates d'effet et de saisie, clé de rattachement (id_dossier ; id_sinistre pour sortie), montant sur ouverture_service et modification_montant seulement ; clés de portée table",
              list(ns$.COLONNES_REGLE_IJ,
                   vapply(c("id_evenement", "id_dossier", "id_sinistre"), function(c1)
                     ns$.portee_effective(dictionnaire(), "hors_domaine", "evenements", c1), "", USE.NAMES = FALSE)),
              list(list(ouverture_service = c("id_evenement", "type_evenement", "date_effet", "date_saisie", "id_dossier", "montant"),
                        modification_montant = c("id_evenement", "type_evenement", "date_effet", "date_saisie", "id_dossier", "montant"),
                        fin_service = c("id_evenement", "type_evenement", "date_effet", "date_saisie", "id_dossier"),
                        sortie = c("id_evenement", "type_evenement", "date_effet", "date_saisie", "id_sinistre")),
                   rep("table", 3L)))
verifier_egal("critère 1 : valeur refusée sur un événement apparié (montant d'abord) : montant de EV2 (ouverture de DI1) refusé, D09, au 2025-12-31 et à la vue totale : montant en vigueur NA (jamais -5), DI1 non déterminé ; vue totale : date d'effet ou de saisie de EV2 refusée (D02c) : idem ; date de saisie de EV9 (fin_service de DI6) ou date d'effet de EV8 (sortie de SI6) refusée : DI6 NA, non déterminé (approximation par excès) ; type de EV2 refusé (hors_domaine) : EV2 apparié par sa clé (lecture de Kleene, décision Q3 du mainteneur), DI1 NA, non déterminé",
              list(ij5(vue5(evt5(b5, "EV2", "montant", -5))), ij5(vue_x5(evt5(b5, "EV2", "montant", -5))),
                   ij5(vue_x5(evt5(b5, "EV2", "date_effet", D("1800-01-01")))),
                   ij5(vue_x5(evt5(b5, "EV2", "date_saisie", D("1800-01-01")))),
                   ij5(vue_x5(evt5(b5, "EV9", "date_saisie", D("1800-01-01")))),
                   ij5(vue_x5(evt5(b5, "EV8", "date_effet", D("1800-01-01")))),
                   ij5(vue5(evt5(b5, "EV2", "type_evenement", "zzz")))),
              list(list(c("DI1 incapacite 2025-07-01 NA NA", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42"),
                        c("DI1", "DV14")),
                   list(c("DI1 incapacite 2025-07-01 NA NA", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42"),
                        c("DI1", "DV14")),
                   list(c("DI1 incapacite 2025-07-01 NA NA", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42"),
                        c("DI1", "DV14")),
                   list(c("DI1 incapacite 2025-07-01 NA NA", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42"),
                        c("DI1", "DV14")),
                   list(c("DI1 incapacite 2025-07-01 NA 50", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA NA"),
                        c("DI6", "DV14")),
                   list(c("DI1 incapacite 2025-07-01 NA 50", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA NA"),
                        c("DI6", "DV14")),
                   list(c("DI1 incapacite 2025-07-01 NA NA", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42"),
                        c("DI1", "DV14"))))
verifier_egal("critère 2 : montant refusé (D09) sur un fin_service (EV9) ou une sortie (EV8) de DI6 : sans effet (42, déterminé), au 2025-12-31 et à la vue totale",
              list(ij5(vue5(evt5(b5, "EV9", "montant", -5))), ij5(vue5(evt5(b5, "EV8", "montant", -5))),
                   ij5(vue_x5(evt5(b5, "EV9", "montant", -5))), ij5(vue_x5(evt5(b5, "EV8", "montant", -5)))),
              rep(list(list(c("DI1 incapacite 2025-07-01 NA 50", "DI2 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42"),
                            "DV14")), 4L))
verifier_egal("composantes de l'enjeu : .composantes_dossiers() porte DI1 en indetermine$ij_en_vigueur (valeur NA) sous le montant refusé de EV2 ; DI6 non, sous celui de EV9 (fin_service) ; aucun sur la base (QB5a-5 (a))",
              lapply(list(evt5(b5, "EV2", "montant", -5), evt5(b5, "EV9", "montant", -5), b5), function(b) {
                cd <- ns$.composantes_dossiers(vue5(b)$ctx)
                i <- match(c("DI1", "DI6"), b5$dossiers$id_dossier)
                list(b5$dossiers$id_dossier[cd$indetermine$ij_en_vigueur], cd$valeurs$ij_en_vigueur[i])
              }),
              list(list("DI1", c(NA, 42)), list(character(0), c(50, 42)), list(character(0), c(50, 42))))
# événement ajouté EVX : copie de EV2 (ouverture de DI1), trente jours plus tard, montant 999,
# rattaché à DI1 et au sinistre `sin`, de type `type`
evx5 <- function(sin, type) {
  b <- b5
  e <- b$evenements[b$evenements$id_evenement == "EV2", ]
  e$id_evenement <- "EVX"; e$id_sinistre <- sin; e$type_evenement <- type
  e$date_effet <- e$date_effet + 30; e$date_saisie <- e$date_saisie + 30; e$montant <- 999
  b$evenements <- rbind(b$evenements, e)
  b
}
q3_5 <- function(v) {
  cd <- ns$.composantes_dossiers(v$ctx)
  c(ij5(v, c("DI1", "DI6")), list(b5$dossiers$id_dossier[cd$indetermine$ij_en_vigueur]))
}
verifier_egal("décision Q3 du mainteneur : type refusé (hors_domaine, zzz) sur un événement rattaché à DI1 et SI1 (EVX, après EV2, montant 999) ou sur la sortie EV8 de SI6 : DI1 (resp. DI6) NA, non déterminé dans .lectures_dossiers(), indetermine$ij_en_vigueur dans .composantes_dossiers(), au 2025-12-31 et à la vue totale",
              list(q3_5(vue5(evx5("SI1", "zzz"))), q3_5(vue_x5(evx5("SI1", "zzz"))),
                   q3_5(vue5(evt5(b5, "EV8", "type_evenement", "zzz"))), q3_5(vue_x5(evt5(b5, "EV8", "type_evenement", "zzz")))),
              c(rep(list(list(c("DI1 incapacite 2025-07-01 NA NA", "DI6 incapacite 2025-03-01 NA 42"), c("DI1", "DV14"), "DI1")), 2L),
                rep(list(list(c("DI1 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA NA"), c("DI6", "DV14"), "DI6")), 2L)))
verifier_egal("clé incohérente (id_dossier DI1 de EVX rattaché à SI2) : refus de portée table (hors_domaine sur evenements.id_dossier), tous les dossiers de l'arrêt de travail non déterminés (le critère colonne par colonne ne s'applique pas aux clés)",
              { v <- vue5(evx5("SI2", "ouverture_service")); e <- etats5(v); rt <- v$bilan$refus_tables
                list(rt[rt$table == "evenements", c("colonne", "motif", "portee", "identifiants")], identical(nd5(v, e), e$id_dossier)) },
              list(data.frame(colonne = "id_dossier", motif = "hors_domaine", portee = "table", identifiants = "EVX"), TRUE))
verifier("ij_non_determine_vue() : `famille` hors de FAMILLES_CALCUL refusée par une erreur interne",
         inherits(tryCatch(ns$ij_non_determine_vue(v5, "xx", "DI1", "SI1"), error = function(e) e), "error") &&
           grepl("FAMILLES_CALCUL", tryCatch(ns$ij_non_determine_vue(v5, "xx", "DI1", "SI1"), error = conditionMessage)))
verifier_egal("critère 4 : survenance de SI1 refusée (D02c, 1800-01-01 ; valeurs_vue() la laisse lisible : avant #350, date d'entrée 1800-01-01) ou absente : DI1 incapacite (état déterminé), date_entree_etat NA, montant lu (50), non déterminé dans .lectures_dossiers()",
              lapply(list(as.Date("1800-01-01"), as.Date(NA)), function(d) {
                b <- b5
                b$sinistres$date_survenance[b$sinistres$id_sinistre == "SI1"] <- d
                v <- vue5(b)
                list(ns$valeurs_vue(v, "sinistres", "date_survenance")[b$sinistres$id_sinistre == "SI1"], ij5(v, "DI1"))
              }),
              list(list(as.Date("1800-01-01"), list("DI1 incapacite NA NA 50", c("DI1", "DV14"))),
                   list(as.Date(NA), list("DI1 incapacite NA NA 50", c("DI1", "DV14")))))
verifier_egal("critère 5 : montant refusé (D09) sur un événement de l'automate (EV1, entree_incapacite de DI1) : l'état n'est plus non déterminé (DI1 déterminé, montant 50)",
              ij5(vue5(evt5(b5, "EV1", "montant", -5)), "DI1"),
              list("DI1 incapacite 2025-07-01 NA 50", "DV14"))

section("délai de rechute non déterminé (spécification de B5, § 4.5, annotation 1.1.0 ; critères 1 à 4 du rang 3 de B5a ; #351)")
# Variantes du délai de GS1 (ligne 4 de parametres, delai_rechute_jours 60) : connu (base : K6 dans
# le délai, 20 jours ; K15 hors délai, 80 jours), absent (ligne retirée), multiple (ligne doublée à
# 90), refusé (valeur -60 : D09, portée ligne, mesuré ; la valeur reste lisible). Avec rechute qui
# rend l'état antérieur : DI6 (K6), DI15 (K15) ; sans rechute : DI1 (K1), même garantie GS1.
var5 <- list(connu = function(b) b,
             absent = function(b) { b$parametres <- b$parametres[-4L, ]; b },
             multiple = function(b) { x <- b$parametres[4L, ]; x$valeur <- 90; b$parametres <- rbind(b$parametres, x); b },
             refuse = function(b) { b$parametres$valeur[4L] <- -60; b })
# par variante : lignes rechutes_hors_delai et rechutes_delai_non_determine, états de DI1, DI6 et
# DI15, unités qui lisent le délai (12e élément de .lectures_dossiers()), unités non déterminées,
# unités qui lisent une ligne de parametres refusée (refus_ligne_unites())
dl5 <- function(b) {
  v <- vue5(b)
  e <- etats5(v)
  h <- attr(e, "rechutes_hors_delai")
  x <- attr(e, "rechutes_delai_non_determine")
  l <- ns$.lectures_dossiers(v, e, FALSE, function(t) NULL)
  ref <- ns$lignes_refus_ligne_vue(v, "parametres", "valeur") | ns$lignes_refus_ligne_vue(v, "parametres", "parametre")
  list(hors_delai = paste(h$id_dossier, h$id_evenement, h$ecart_jours, h$delai_rechute_jours),
       delai_nd = paste(x$id_dossier, x$id_sinistre, x$id_evenement, x$ecart_jours, x$cause),
       etats = ligne5(e[e$id_dossier %in% c("DI1", "DI6", "DI15"), ]),
       lit_delai = e$id_dossier[l[[12L]]$unite], non_determines = e$id_dossier[l[[11L]]$unite],
       lit_refus = e$id_dossier[ns$refus_ligne_unites(v, "engagement", nrow(e), l, "parametres", ref)])
}
etats_dl5 <- c("DI1 incapacite 2025-07-01 NA 50", "DI6 incapacite 2025-03-01 NA 42", "DI15 incapacite 2025-02-01 NA NA")
nd_dl5 <- function(cause) c(paste("DI6 SI6 EV10 20", cause), paste("DI15 SI15 EV25 80", cause))
verifier_egal("critère 1 (table de vérité) : délai connu, DI6 dans le délai (aucune ligne), DI15 hors délai (ligne rechute_hors_delai) ; absent ou multiple : aucune ligne rechute_hors_delai, lignes delai_absent_ou_multiple ; refusé : aucune ligne rechute_hors_delai, lignes delai_refuse ; DI1 (sans rechute) sans ligne ; états inchangés ; délai lu par DI6 et DI15 seuls",
              lapply(var5, function(f) dl5(f(b5))),
              list(connu = list(hors_delai = "DI15 EV25 80 60", delai_nd = character(0), etats = etats_dl5,
                                lit_delai = c("DI6", "DI15"), non_determines = "DV14", lit_refus = character(0)),
                   absent = list(hors_delai = character(0), delai_nd = nd_dl5("delai_absent_ou_multiple"), etats = etats_dl5,
                                 lit_delai = c("DI6", "DI15"), non_determines = "DV14", lit_refus = character(0)),
                   multiple = list(hors_delai = character(0), delai_nd = nd_dl5("delai_absent_ou_multiple"), etats = etats_dl5,
                                   lit_delai = c("DI6", "DI15"), non_determines = "DV14", lit_refus = character(0)),
                   refuse = list(hors_delai = character(0), delai_nd = nd_dl5("delai_refuse"), etats = etats_dl5,
                                 lit_delai = c("DI6", "DI15"), non_determines = "DV14", lit_refus = c("DI6", "DI15"))))
verifier_egal("critère 2 : délai refusé (D09, portée ligne) : refus de la ligne de parametres ; attribut inconnu de .delai_rechute() vrai pour SI1, SI6 et SI15 (GS1), faux pour SI13 (invalidite) ; attribut rechutes_delai_non_determine typé, sans ligne, sur la base",
              { v <- vue5(var5$refuse(b5)); rt <- v$bilan$refus_tables
                list(rt[c("table", "colonne", "motif", "portee")], attr(ns$.delai_rechute(v$ctx, c("SI1", "SI6", "SI15", "SI13")), "inconnu"),
                     attr(e5, "rechutes_delai_non_determine")) },
              list(data.frame(table = "parametres", colonne = "valeur", motif = "D09", portee = "ligne"), c(TRUE, TRUE, TRUE, FALSE),
                   data.frame(id_dossier = character(0), id_sinistre = character(0), id_evenement = character(0),
                              ecart_jours = numeric(0), cause = character(0), stringsAsFactors = FALSE)))
verifier_egal("critère 2 : délai refusé et état final NA (sortie sans motif EV32 après la rechute de K15) : aucune ligne rechutes_delai_non_determine pour DI15 (QB5a-7 (a)) ; DI6 garde la sienne",
              { b <- var5$refuse(b5)
                x <- b$evenements[b$evenements$id_evenement == "EV24", ]
                x$id_evenement <- "EV32"; x$date_effet <- D("2025-09-01"); x$date_saisie <- D("2025-09-02")
                x$motif <- NA; x$justificatif <- NA
                b$evenements <- rbind(b$evenements, x)
                e <- etats5(vue5(b))
                list(ligne5(e[e$id_dossier == "DI15", ]), attr(e, "rechutes_delai_non_determine")$id_dossier) },
              list("DI15 NA 2025-09-01 NA NA", "DI6"))
verifier_egal("critère 3 : unité sans rechute (DI1, GS1) sous délai refusé : ni lecture du délai, ni ligne refusée lue, ni état non déterminé ; état et montant inchangés",
              { r <- dl5(var5$refuse(b5)); list("DI1" %in% c(r$lit_delai, r$lit_refus, r$non_determines), r$etats[1L]) },
              list(FALSE, "DI1 incapacite 2025-07-01 NA 50"))
# lignes non candidates : valeur refusée (D09) sur une autre ligne de GS1 (duree_max_jours,
# ligne 3), ou sur une ligne de GS2 (invalidite, age_fin_service, ligne 9 ; un delai_rechute_jours
# ajouté à GS2 est hors du domaine du nom pour l'invalidite, refus de portée table, mesuré)
verifier_egal("critère 4 : .delai_rechute() identical() avec et sans valeur refusée sur une ligne non candidate (autre paramètre de GS1 ; paramètre d'une garantie invalidite), attribut inconnu faux ; délai refusé (ligne candidate) : valeur lue inchangée (-60), inconnu vrai",
              { s <- c("SI1", "SI6", "SI15", "SI13", "SIX")
                d0 <- ns$.delai_rechute(v5$ctx, s)
                b1 <- b5; b1$parametres$valeur[3L] <- -5
                b2 <- b5; b2$parametres$valeur[9L] <- -62
                n_ref <- function(b) nrow(vue5(b)$bilan$refus_tables)
                list(identical(ns$.delai_rechute(vue5(b1)$ctx, s), d0), identical(ns$.delai_rechute(vue5(b2)$ctx, s), d0),
                     c(n_ref(b1), n_ref(b2)), ns$.delai_rechute(vue5(var5$refuse(b5))$ctx, s)) },
              list(TRUE, TRUE, c(1L, 1L), structure(c(-60, -60, -60, NA, NA), inconnu = c(TRUE, TRUE, TRUE, FALSE, FALSE))))
verifier("rechute_etat_anterieur_vue() : DI6 et DI15 (rechute qui rend l'état antérieur) vrais, SI1 faux, clé inconnue ou manquante fausse ; `famille` hors de FAMILLES_CALCUL refusée par une erreur interne",
         identical(ns$rechute_etat_anterieur_vue(v5, "engagement", c("SI6", "SI15", "SI1", "SIX", NA)), c(TRUE, TRUE, FALSE, FALSE, FALSE)) &&
           grepl("FAMILLES_CALCUL", tryCatch(ns$rechute_etat_anterieur_vue(v5, "xx", "SI6"), error = conditionMessage)))

section("automate de l'arrêt de travail : statut de service sous H (spécification de B5, § 4.4 ; critère 3 du § 4.5)")
# Le statut de service à trois valeurs (.service_k3()) est calculé par les règles V, avant
# l'application de D02a sous H à la vue (vue_a_date() : .regle_v() puis .appliquer_d02a()) ; et D02a
# ne rejette sur evenements que la date d'un événement d'entrée (R12) ou d'une mise_a_jour (R13),
# types qui ne portent pas le statut de service. Les deux tests ci-dessous en sont la mesure.
# .TYPES_D02A_EVENEMENTS : seule liste des types visés, lue par le verdict D02a sur evenements
# (.regle_v_ordre_dates()) et par ce test
verifier_egal(".TYPES_D02A_EVENEMENTS (types visés par le verdict D02a sur evenements, R12 et R13) : types du dictionnaire, aucun type porteur du statut de service (.TYPES_PORTEURS, cloture_dossier, sortie)",
              list(ns$.TYPES_D02A_EVENEMENTS, all(unlist(ns$.TYPES_D02A_EVENEMENTS) %in% te5$type_evenement),
                   intersect(unlist(ns$.TYPES_D02A_EVENEMENTS), c(ns$.TYPES_PORTEURS, "cloture_dossier", "sortie"))),
              list(list(entree = c("entree_incapacite", "entree_invalidite"), mise_a_jour = "mise_a_jour"), TRUE, character(0)))
verifier("K12 sous H et sous conserver : statut de service à trois valeurs des dossiers et des rentes identique (calculé par les règles V, avant D02a sous H)",
         !is.null(vH5$ctx$service3_dossiers) && identical(vH5$ctx$service3_dossiers, v5$ctx$service3_dossiers) &&
           identical(vH5$ctx$service3_rentes, v5$ctx$service3_rentes))

section("automate de l'arrêt de travail : dossier deces inchangé (critère 4 du § 4.5, K18)")
sans_arret5 <- function(b) {
  s <- b$sinistres$id_sinistre[b$sinistres$nature_sinistre == "arret_travail"]
  d <- b$dossiers$id_dossier[b$dossiers$id_sinistre %in% s]
  b$sinistres <- b$sinistres[!(b$sinistres$id_sinistre %in% s), ]
  b$dossiers <- b$dossiers[!(b$dossiers$id_dossier %in% d), ]
  b$evenements <- b$evenements[!(b$evenements$id_sinistre %in% s), ]
  b
}
verifier_egal("K18 : etats_a_date(deces) de DD18 (capital fixé à 60 000) identique sur la base avec et sans les sinistres d'arrêt de travail ; état deces",
              { e <- ns$etats_a_date(v5, "deces", "engagement")
                e0 <- ns$etats_a_date(vue5(sans_arret5(b5)), "deces", "engagement")
                list(identical(e, e0), paste(e$id_dossier, e$etat, e$etat_dossier, e$montant_en_vigueur)) },
              list(TRUE, "DD18 deces capital_du 60000"))
