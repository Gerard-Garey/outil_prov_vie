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
verifier_egal("listes de l'automate : TYPES_AUTOMATE (deces) inchangée ; garanties de l'automate deces, incapacite, invalidite, double_effet (B6, #429) ; colonnes de l'automate du sinistre : les sept qu'il lit, sans id_dossier ni montant (spécification de B5, § 4.2, erratum 1.1.0 ; critère 5 du rang 2, #350)",
              list(ns$TYPES_AUTOMATE, ns$.GARANTIES_ETATS, ns$.COLONNES_AUTOMATE_EVENEMENTS_ARRET),
              list(c("fixation_capital", "cloture_dossier", "reouverture_dossier"), c("deces", "incapacite", "invalidite", "double_effet"),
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
verifier_egal("construite-arret-01 : types conformes ; détections D08 (SI17B, rechute de K17 enregistrée comme nouveau sinistre, rang 4b), D12 (EV22, deux constats : X engagement et S), D02a (EV19, R12) ; aucune table refusée",
              list({ controler_types(b5); TRUE }, paste(cb5$controles$code, cb5$controles$identifiants), nrow(cb5$refus_tables)),
              list(TRUE, c("D08 SI17B", "D12 EV22", "D12 EV22", "D02a EV19"), 0L))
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
                "DI15 incapacite 2025-02-01 NA NA", "DI18 deces 2025-06-01 NA NA", "DI19 retraite 2025-11-30 NA NA",
                # cas du rang 4b (#345) : K3, K4, K5 sans service ; K8 suspendu (montant de l'ouverture) ;
                # K10, K11 ; K17 clos par la reprise, K17B incapacite à sa survenance
                "DI3 incapacite 2025-12-10 NA NA", "DI4 incapacite 2025-11-01 NA NA", "DI5 incapacite 2025-12-01 NA NA",
                "DI8 incapacite 2025-08-01 NA 45", "DI10 incapacite 2025-09-01 NA 55", "DI11 incapacite 2025-10-01 NA 40",
                "DI17 clos 2025-04-30 NA NA", "DI17B incapacite 2025-05-20 NA 50"))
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
              list(c("DI1", "DI2", "DI6", "DI7", "DI9", "DI12", "DI15", "DI18", "DI19", "DI3", "DI4", "DI5", "DI8", "DI10", "DI11",
                     "DI17", "DI17B"), c("DV9", "DV13", "DV14"), TRUE))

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

section("indemnités journalières en cours : poste de la garantie incapacite (spécification de B5, § 5.2 à § 5.10 ; #345, rang 4b)")
# Plan du couple I3 (b5_plan_incapacite(), § 5.6) sur construite-arret-01, D08 sous H (rattachement
# de K17) ; variantes du plan par chemin ; valeurs du prototype du § 8.3 (M6, M11) écrites en dur,
# retrouvées par le noyau (chemin indépendant) à la tolérance relative 1e-10.
# Depuis le rang 4b de B5e (#391), le catalogue porte le poste invalidite_en_attente et le plan des
# couples I1 à I3 l'étend (spécification de B5e, § 5.12). Les tests du poste des indemnités qui
# suivent, jusqu'au rang 3 de B5e, restent sur le plan d'avant l'extension (plan_sans_attente()),
# sous une copie du catalogue sans la ligne du poste nouveau dans postes.csv ni ses lectures,
# substituée à catalogue_garanties() le temps d'un appel (sans_attente()) : le poste des indemnités
# est identique avec et sans le poste nouveau (§ 5.4, P3 bis, point 5 : test du rang 4a, plus bas),
# et le poste nouveau multiplie la durée d'un calcul de I3 (§ 5.14).
source(file.path(racine, "tests", "references.R"))
dir_sans <- file.path(tempdir(), "catalogue_sans_attente_391")
dir.create(dir_sans, showWarnings = FALSE)
invisible(file.copy(list.files(system.file("extdata", "garanties", package = "provie"), full.names = TRUE), dir_sans, overwrite = TRUE))
for (f in c("postes.csv", "lectures.csv")) {
  x <- readLines(file.path(dir_sans, f), encoding = "UTF-8")
  writeLines(x[!startsWith(x, "incapacite,invalidite_en_attente,")], file.path(dir_sans, f), useBytes = TRUE)
}
cat_sans <- ns$.lire_catalogue(dir_sans, dictionnaire())
sans_attente <- function(expr) {
  sauvee <- ns$catalogue_garanties
  remplacer <- function(f) { unlockBinding("catalogue_garanties", ns); assign("catalogue_garanties", f, envir = ns)
                             lockBinding("catalogue_garanties", ns) }
  remplacer(function() cat_sans)
  on.exit(remplacer(sauvee))
  expr
}
# plan d'un couple de l'incapacité sans le poste invalidite_en_attente (entrées que le poste exige :
# poste, taux, frais, tables de passage et de maintien de la garantie liée, revalorisation des
# rentes de la garantie liée) ; tables des couples sans les tables de ces usages
plan_sans_attente <- function(p) {
  p$postes$incapacite$invalidite_en_attente <- NULL
  p$taux$incapacite$invalidite_en_attente <- NULL
  p$frais$incapacite$invalidite_en_attente <- NULL
  p$tables$passage_invalidite <- NULL
  p$tables$maintien_invalidite <- NULL
  p$revalorisation$rentes$invalidite <- NULL
  p
}
tables_sans_attente <- function(tb) tb[setdiff(names(tb), c("passage_invalidite", "maintien_invalidite"))]
b5_plan_ij <- function(d08 = "regle", echeanciers = "aucun", tb = tb_ij) {
  plan_sans_attente(b5_plan_incapacite("incapacite_construite", A5, tb, b5_declarations_construite(d08), echeanciers))
}
canon_ij <- function(p) sans_attente(canoniser_plan(p))
tb_ij <- tables_sans_attente(b5_tables_incapacite("construite-arret-01"))
p_ij <- b5_plan_ij("regle", "tous")
calc_ij <- function(b = b5, p = p_ij) sans_attente(calculer_provisions(b, p, par_identifiant(tb_ij)))
avec_ij <- function(p, chemin, valeur) { p[[chemin]] <- valeur; p }
variante_ij <- function(taux, gestion, psap, rv) {
  p <- p_ij
  p$taux$incapacite$indemnites_journalieres_en_cours$comptes_sociaux <- taux
  p$frais$incapacite$indemnites_journalieres_en_cours$comptes_sociaux <- list(taux_chargement_gestion = gestion,
                                                                                taux_chargement_psap = psap)
  p$revalorisation$rentes$incapacite$contrat_en_cours$taux_futur <- rv
  p$revalorisation$rentes$incapacite$contrat_resilie$taux_futur <- rv
  p
}
# valeur d'une unité : termes futurs et échus de l'échéancier (rente_periodique et frais)
valeur_ij <- function(r, d) {
  e <- r$echeanciers
  c(sum(e$valeur_actuelle[e$cle == d & e$date > A5]), sum(e$valeur_actuelle[e$cle == d & e$date <= A5]))
}
arret_ij <- function(r) {
  c(r$provisions$statut_calcul[1L], r$provisions$motif_arret[1L],
    ns$lire_liste(charToRaw(enc2utf8(r$fiche$parametres_retenus$postes$parametres[1L])))$identifiant_arret)
}
r_ij <- calc_ij()
r0_ij <- calc_ij(p = variante_ij(0, 0, 0, 0))
rrv0_ij <- calc_ij(p = variante_ij(0.025, 0.01, 0.01, 0))
verifier_egal("critère 1 (§ 8.3) : K1 et K3 à taux nul sans frais (termes futurs ; échus de K1 : 31 jours x 50) ; plan de I3 sous revalorisation 0 (colonne « Plan I3 » du § 8.3, QB5a-10 (a)) ; plan de I3 (valeurs revalorisées du prototype, M11)",
              list(valeur_ij(r0_ij, "DI1"), valeur_ij(r0_ij, "DI3")[1L], valeur_ij(rrv0_ij, "DI1"), valeur_ij(rrv0_ij, "DI3")[1L],
                   valeur_ij(r_ij, "DI1"), valeur_ij(r_ij, "DI3")[1L]),
              list(c(21033.9550469249, 1550), 21266.5601869279, c(20763.0009527323, 1565.5), 20939.9189590471,
                   c(21067.1066029627, 1565.5), 21054.4952359825), tolerance = 1e-10)
# zéros exacts par construction (somme vide : DI3 n'a aucun terme échu), à part et à tolérance nulle
verifier_egal("critère 1 (§ 8.3) : échus de DI3 nuls exacts sous les trois plans",
              c(valeur_ij(r0_ij, "DI3")[2L], valeur_ij(rrv0_ij, "DI3")[2L], valeur_ij(r_ij, "DI3")[2L]), c(0, 0, 0))
# valeurs des autres cas (mesurées au rang 4b, à valider par actuary) et contrôles par construction
d_ij <- r_ij$dossiers
lignes_ij <- function(d, k = NULL) {
  e <- r_ij$echeanciers
  x <- e[e$cle == d & e$type_flux == "rente_periodique", c("date", "flux")]
  if (!is.null(k)) x <- x[if (identical(k, "dernier")) nrow(x) else k, , drop = FALSE]
  rownames(x) <- NULL
  x
}
verifier_egal("I3 : unités, montant (futurs et échus, frais compris), statut et codes : S1 (DI1, DI2, DI10, DI17B), S1s (DI8), S2 (DI3, DI4, DI5, DI12, DI15 après la rechute), S3 néant, S4 (DI7, DI9) ; DI11 (67 ans, fin par l'âge antérieure au début) valorisée 0 ; DI17B sous D08 H (jugement_expert, code D08)",
              list(d_ij$id_dossier, d_ij$statut_resultat, d_ij$hypotheses_defaut),
              list(c("DI1", "DI10", "DI11", "DI12", "DI15", "DI17B", "DI2", "DI3", "DI4", "DI5", "DI6", "DI7", "DI8", "DI9"),
                   c("exact", "exact", "exact", "exact", "jugement_expert", "jugement_expert", "exact", "exact", "exact", "jugement_expert",
                     "jugement_expert", "exact", "exact", "exact"),
                   c(rep("", 5L), "D08", rep("", 8L))))
verifier_egal("I3 : montants des unités hors DI11 (mesurés au rang 4b, tolérance 1e-10 relative)",
              d_ij$montant[d_ij$id_dossier != "DI11"],
              c(22632.6066029627, 9136.9845391575, 35755.4721217665, 39748.4399632513, 20094.7841747359, 23174.3370923314,
                21054.4952359825, 27068.3035552688, 5998.9781367445, 17656.0085411811, 636.3, 21094.5329087366, 1151.4),
              tolerance = 1e-10)
verifier_egal("I3 : montant de DI11 nul exact (aucun terme dû)", d_ij$montant[d_ij$id_dossier == "DI11"], 0)
verifier_egal("I3 : S4 de K7 (sortie le 2025-12-15, payé jusqu'au 2025-11-30 : 14 jours échus à 45) et de K9 (passage le 2025-12-20 : 19 jours à 60) ; S2 de K4 (fin de franchise le 2025-12-01 : 31 jours échus à 70) et de K5 (deduction, part 0,5 : (0,7 - 0,5) x 36 500 / 365 = 20 par jour, un jour échu) ; S1s de K8 (suspendu le 2025-11-15, payé jusqu'au 2025-11-14 : 16 et 31 jours échus à 45) ; K2 : tranche de mars 2026 à 52 (date d'effet postérieure à l'arrêté, non revalorisée en 2026) ; K10 : fin par l'âge le 2026-06-10, dernier terme de 9 jours (revalorisé de 1 %)",
              list(lignes_ij("DI7"), lignes_ij("DI9"), lignes_ij("DI4", 1L), lignes_ij("DI5", 1L), lignes_ij("DI8", 1:2),
                   lignes_ij("DI2")$flux[lignes_ij("DI2")$date == D("2026-03-31")], lignes_ij("DI10", "dernier")),
              list(data.frame(date = A5, flux = 630), data.frame(date = A5, flux = 1140), data.frame(date = A5, flux = 2170),
                   data.frame(date = A5, flux = 20), data.frame(date = D(c("2025-11-30", "2025-12-31")), flux = c(720, 1395)),
                   31 * 52, data.frame(date = D("2026-06-30"), flux = 9 * 55 * 1.01)), tolerance = 1e-12)
verifier_egal("I3 : cellule du poste et total (statut jugement_expert : unités sous rechute, D08 H, S2 sous déduction et franchise discontinue) ; total à taux nul sans frais",
              list(r_ij$provisions$montant, r_ij$provisions$statut_resultat, r0_ij$provisions$montant[1L]),
              list(rep(245202.642872118799, 2L), rep("jugement_expert", 2L), 244881.3964878271), tolerance = 1e-10)
verifier_egal("K17 sous D08 S (signalement) : sinistres distincts, DI17B exact sans code (ancienneté depuis sa survenance) ; total",
              { r <- calc_ij(p = b5_plan_ij("signalement"))
                list(r$dossiers$statut_resultat[r$dossiers$id_dossier == "DI17B"], r$dossiers$hypotheses_defaut[r$dossiers$id_dossier == "DI17B"],
                     r$dossiers$montant[r$dossiers$id_dossier == "DI17B"], r$provisions$montant[1L]) },
              list("exact", "", 21195.18143177, 246303.0401291529), tolerance = 1e-10)
# indicateurs (§ 5.7 ; § 5.10, points 3 et 4 ; QB5-5 (a), QB5-9 (a))
ind_ij <- r_ij$indicateurs
verifier_egal("indicateurs de I3, dans l'ordre : ANC_143_12 (plafond 0,015 sous tme_fictive_b4 et mois_clos_arrete, taux 0,025, dépassement signalé ; institution de prévoyance par interprétation) ; situation_indemnites par unité hors S1 (information, montant journalier retenu) ; rechute_hors_delai de K15 (60, 80, signal) ; incapacite_sans_dossier de K16 (signal)",
              list(ind_ij$regle, ind_ij$valeur_regle, ind_ij$valeur_retenue, ind_ij$depassement, ind_ij$detail[c(1L, 2L, 10L, 11L)]),
              list(c("ANC_143_12", rep("situation_indemnites", 8L), "rechute_hors_delai", "incapacite_sans_dossier"),
                   c(0.015, rep(NA, 8L), 60, NA), c(0.025, 70, 70, 70, 70, 20, 45, 45, 60, 80, NA),
                   c(TRUE, rep(NA, 8L), TRUE, TRUE),
                   c("date=2025-12-31;moyenne_24_mois=0.02;branche=positive;plafond_4_5=FALSE;type_organisme=institution_prevoyance;mutuelle_ip_par_interpretation",
                     "id_dossier=DI12;situation=service_non_ouvert;origine_montant=reconstitue;regle_complement=forfaitaire",
                     "id_dossier=DI15;id_sinistre=SI15;id_evenement=EV25", "id_sinistre=SI16")), tolerance = 1e-12)
verifier_egal("situations de I3 (détail des lignes situation_indemnites) : DI12, DI15, DI3, DI4 (S2), DI5 (S2, déduction), DI7 (S4), DI8 (S1s), DI9 (S4)",
              sub(";origine.*$", "", ind_ij$detail[ind_ij$regle == "situation_indemnites"]),
              paste0("id_dossier=", c("DI12", "DI15", "DI3", "DI4", "DI5", "DI7", "DI8", "DI9"), ";situation=",
                     c(rep("service_non_ouvert", 5L), "sorti_echus", "service_suspendu", "sorti_echus")))
# point 2 (plafonds retenus) : une ligne par ligne ANC_143_12 ; sans ligne, data.frame vide construit
# comme en B2 (piège du handoff a761d33 : octets sérialisés)
vide_b2 <- function(colonnes) stats::setNames(as.data.frame(lapply(colonnes, function(x) character(0)), stringsAsFactors = FALSE), colonnes)
plafonds_b2 <- vide_b2(c("regle", "garantie", "poste", "valeur"))
plafonds_b2$valeur <- numeric(0)
# empreinte de serialize(version = 2) des plafonds retenus de la fiche de C1, mesurée à dc1f813
# (avant le rang 4b, code de B2) : 95a9dc47279e3192adfd5fa8281ab9e8. Version 2 : l'en-tête de la
# version 3 porte l'encodage natif de la session, qui différait entre le poste et la CI (échec de
# la CI de 89f4381 sous l'empreinte de version 3, adfa8fdf… mesurée sur le poste) ; celui de la
# version 2 ne porte que les versions de R (R 4.3.3 fixé)
verifier("point 2 : plafonds retenus sans ligne (aucun poste de 143-12) : serialize() identique au data.frame construit comme en B2 (même `vide`) ; fiche de C1 : empreinte de serialize(version = 2) égale à celle d'avant le rang 4b",
         identical(serialize(ns$.plafonds_retenus(list(list(indicateurs = ns$.indicateurs_vides())), vide_b2), NULL),
                   serialize(plafonds_b2, NULL)) &&
           identical(ns$empreinte(serialize(calculer_couple(entrees_couple(match("C1", COUPLES_REFERENCE$couple)))$fiche$parametres_retenus$plafonds,
                                            NULL, version = 2)), "95a9dc47279e3192adfd5fa8281ab9e8"))
verifier_egal("point 2 : plafonds retenus de I3 : une ligne (ANC_143_12, incapacite, indemnites_journalieres_en_cours, 0,015)",
              r_ij$fiche$parametres_retenus$plafonds,
              data.frame(regle = "ANC_143_12", garantie = "incapacite", poste = "indemnites_journalieres_en_cours", valeur = 0.015,
                         stringsAsFactors = FALSE))
# critères (i) à (vii) (§ 5.10, point 1) et critères reportés des rangs précédents
pH_ij <- p_ij
pH_ij$donnees$exclusions <- Filter(function(x) x$motif != "D02a", pH_ij$donnees$exclusions)
pH_ij$donnees$hypotheses <- c(pH_ij$donnees$hypotheses,
                              lapply(c("comptes_sociaux", "solvabilite_2"), function(r) list(motif = "D02a", referentiel = r, poste = "tous",
                                                                                              valeur = "regle")))
verifier_egal("critère (i) : K12 sous H (D02a, R12, cause date_inconnue) : poste arrêté parametre_non_determine, DI12 en cause",
              arret_ij(calc_ij(p = pH_ij)), c("arrete", "parametre_non_determine", "DI12"))
verifier_egal("critère (ii) : délai de rechute absent (ligne retirée) : arrêt parametre_non_determine, plus petit dossier à rechute (DI15, radix) ; délai multiple : poste arrêté par le bilan (chevauchement des paramètres, avant l'unité)",
              list(arret_ij(calc_ij({ b <- b5; b$parametres <- b$parametres[-4L, ]; b })),
                   arret_ij(calc_ij({ b <- b5; x <- b$parametres[4L, ]; x$valeur <- 90; b$parametres <- rbind(b$parametres, x); b }))[1:2]),
              list(c("arrete", "parametre_non_determine", "DI15"), c("arrete", "chevauchement")))
# critère reporté du rang 3 (point 1) : délai refusé (D09, -60) lu par les unités à rechute : la
# lecture par unité arrête le poste (D09), plus petit dossier en cause (DI15) ; DI1, sans rechute,
# ne lit pas le délai (paramètres du flux admis hors delai_rechute_jours)
verifier_egal("critère (ii) étendu (rang 3, point 1) : délai refusé (D09) : poste arrêté D09, DI15 en cause (DI1 ne lit pas le délai)",
              arret_ij(calc_ij({ b <- b5; b$parametres$valeur[4L] <- -60; b })), c("arrete", "D09", "DI15"))
# critère reporté du rang 3 (point 5) : lectures par unité bâties après l'exclusion D05 (EV32 :
# sortie sans motif après la rechute de K15 ; D05 déclarée en signalement)
d05_ij <- function(p) {
  p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
    list(motif = "D05", referentiel = r, poste = "tous", valeur = "signalement")))
  p
}
ev32_ij <- function(delai) {
  b <- b5
  b$parametres$valeur[4L] <- delai
  x <- b$evenements[b$evenements$id_evenement == "EV24", ]
  x$id_evenement <- "EV32"; x$date_effet <- D("2025-09-01"); x$date_saisie <- D("2025-09-02"); x$motif <- NA; x$justificatif <- NA
  b$evenements <- rbind(b$evenements, x)
  b
}
verifier_egal("critère reporté (rang 3, point 5) : EV32 (sortie sans motif après la rechute de K15), délai à -60 : DI15 hors population (D05), le poste n'est pas arrêté au titre de DI15 (arrêt D09 au titre de DI6) ; délai connu : poste calculé, DI15 absent des unités",
              { r <- calc_ij(ev32_ij(60), d05_ij(p_ij))
                list(arret_ij(calc_ij(ev32_ij(-60), d05_ij(p_ij))), r$provisions$statut_calcul[1L], "DI15" %in% r$dossiers$id_dossier) },
              list(c("arrete", "D09", "DI6"), "calcule", FALSE))
# Q1 (a) du mainteneur (#345) : un délai de rechute non déterminé (absent ou refusé) n'arrête le
# poste que pour une unité de la population (S1 à S4), comme le montant en vigueur. DI6 rendu clos
# sans échus non payés (sortie et fin_service de SI6 au 2025-12-01 ; rechute EV25 de K15 retirée)
q1_ij <- { b <- b5
  b$evenements <- b$evenements[b$evenements$id_evenement != "EV25", ]
  b$evenements <- rbind(b$evenements, transform(b$evenements[b$evenements$id_evenement %in% c("EV8", "EV9"), ], id_evenement = c("EV80", "EV81"),
                                                date_effet = D("2025-12-01"), date_saisie = D("2025-12-02")))
  b }
verifier_egal("Q1 (a) : DI6 clos sans échus non payés, délai de GS1 absent ou refusé (-60, D09) : poste calculé (188 898,59 : DI17B sans D08, 21 195,18), DI6 hors des unités, ni arrêt parametre_non_determine ni arrêt D09 par la ligne lue ; témoin, unité de la population (DI15, rechute EV25) : arrêts parametre_non_determine et D09 inchangés",
              { r1 <- calc_ij({ b <- q1_ij; b$parametres <- b$parametres[-4L, ]; b })
                r2 <- calc_ij({ b <- q1_ij; b$parametres$valeur[4L] <- -60; b })
                list(r1$provisions$statut_calcul[1L], r1$provisions$montant[1L], "DI6" %in% r1$dossiers$id_dossier,
                     r2$provisions$statut_calcul[1L], r2$provisions$montant[1L], "DI6" %in% r2$dossiers$id_dossier,
                     arret_ij(calc_ij({ b <- b5; b$parametres <- b$parametres[-4L, ]; b })),
                     arret_ij(calc_ij({ b <- b5; b$parametres$valeur[4L] <- -60; b }))) },
              list("calcule", 188898.59162472, FALSE, "calcule", 188898.59162472, FALSE,
                   c("arrete", "parametre_non_determine", "DI15"), c("arrete", "D09", "DI15")), tolerance = 1e-10)
verifier_egal("critère (iii) : attributs de etats_a_date() lus avant tout sous-ensemble (ordre des lectures dans le corps de .population_arret(), population commune extraite de .engagement_indemnites() au rang 4a de B5e, #391) ; la ligne rechute_hors_delai de K15 (DI15) est restituée",
              { corps <- deparse(ns$.population_arret)
                l_attr <- max(grep("attr(etats, \"rechutes_delai_non_determine\")", corps, fixed = TRUE),
                              grep("attr(etats, \"etats_non_determines\")", corps, fixed = TRUE),
                              grep("attr(etats, \"rechutes_hors_delai\")", corps, fixed = TRUE))
                l_sel <- min(grep("etats <- etats[", corps, fixed = TRUE))
                list(l_attr < l_sel, ind_ij$detail[ind_ij$regle == "rechute_hors_delai"]) },
              list(TRUE, "id_dossier=DI15;id_sinistre=SI15;id_evenement=EV25"))
verifier_egal("critère (iv) : lit_par des dossiers de l'arrêt de travail = population du poste (S1 à S4) ou état non déterminé : DI7 (S4, état clos) lit ses paramètres ; DI19 (retraite, hors population) non ; sans l'argument `arret`, lit_par reste posé sur etat_dossier (aucun dossier de l'arrêt de travail ne lit)",
              { e <- etats5(v5)
                e <- e[e$id_dossier %in% c("DI7", "DI19"), ]
                l <- ns$.lectures_dossiers(v5, e, FALSE, function(t) NULL,
                                           arret = list(population = e$id_dossier == "DI7", parametres = c("taux_indemnite")))
                l0 <- ns$.lectures_dossiers(v5, e, FALSE, function(t) NULL)
                list(e$id_dossier[l[[13L]]$unite], length(l[[11L]]$unite), length(l0[[11L]]$unite), length(l0)) },
              list("DI7", 0L, 0L, 12L))
verifier_egal("critère (v) : survenance de SI1 absente (manquant_obligatoire) ou refusée (D02c) : poste arrêté par la ligne lue, DI1 en cause, jamais calculé sur une ancienneté inconnue",
              list(arret_ij(calc_ij({ b <- b5; b$sinistres$date_survenance[b$sinistres$id_sinistre == "SI1"] <- NA; b })),
                   arret_ij(calc_ij({ b <- b5; b$sinistres$date_survenance[b$sinistres$id_sinistre == "SI1"] <- D("1800-01-01"); b }))),
              list(c("arrete", "manquant_obligatoire", "DI1"), c("arrete", "D02c", "DI1")))
verifier_egal("point 5 : cause sans_entree (EV1 de K1 retiré) : arrêt parametre_non_determine, DI1 en cause",
              arret_ij(calc_ij({ b <- b5; b$evenements <- b$evenements[b$evenements$id_evenement != "EV1", ]; b })),
              c("arrete", "parametre_non_determine", "DI1"))
# critère reporté du rang 2 (Q2, avis d'actuary) : un événement apparié de visibilité non déterminée
# (date de saisie, ou d'effet, de l'ouverture EV2 de DI1 refusée, D02c, à l'arrêté) arrête le poste
# par la règle (iii) du bilan, sans identifiant ; jamais une provision sur un montant NA
verifier_egal("critère reporté (rang 2, Q2) : événement apparié de visibilité non déterminée (EV2) : poste arrêté par le bilan (règle (iii), D02c), aucune provision ; montant refusé (D09) : arrêt par la ligne lue, DI1 en cause",
              list(arret_ij(calc_ij(evt5(b5, "EV2", "date_saisie", D("1800-01-01")))),
                   arret_ij(calc_ij(evt5(b5, "EV2", "date_effet", D("1800-01-01")))),
                   arret_ij(calc_ij(evt5(b5, "EV2", "montant", -5)))),
              list(c("arrete", "D02c"), c("arrete", "D02c"), c("arrete", "D09", "DI1")))
b70_ij <- { b <- b5; b$parametres$valeur[5L] <- 70; b }
verifier_egal("K11 (67 ans à l'entrée) sous age_fin_service 70 : hors des axes de maintien_fictif_b5 (âges 0 à 66) : arrêt hors_axes sous refus, DI11 en cause ; sous derniere_valeur : valorisée, jugement_expert, ligne hors_axes_derniere_valeur sur l'axe age",
              { pD <- p_ij; pD$tables$maintien_incapacite$hors_axes <- "derniere_valeur"
                r <- calc_ij(b70_ij, pD)
                list(arret_ij(calc_ij(b70_ij)), r$dossiers$statut_resultat[r$dossiers$id_dossier == "DI11"],
                     r$indicateurs$detail[r$indicateurs$regle == "hors_axes_derniere_valeur"]) },
              list(c("arrete", "hors_axes", "DI11"), "jugement_expert",
                   "usage=maintien_incapacite;identifiant=maintien_fictif_b5;id_dossier=DI11;axe=age;valeurs=67"))
# critère 3 du § 5.9 : une seule valeur actuelle probable, une seule règle de fin de période payée
# (.paiements_periodes(), lue par rentes_a_date() et indemnites_a_date()), montant en vigueur lu dans
# etats_a_date() seul
corps_ij <- deparse(ns$.engagement_indemnites)
verifier("critère 3 (§ 5.9) : .engagement_indemnites() appelle vap_rente() et ni valeur_actuelle_probable() ni la recherche des paiements ; .paiements_periodes() lue par rentes_a_date() et indemnites_a_date()",
         any(grepl("vap_rente(", corps_ij, fixed = TRUE)) && !any(grepl("valeur_actuelle_probable(", corps_ij, fixed = TRUE)) &&
           !any(grepl("fin_periode", corps_ij, fixed = TRUE)) &&
           all(vapply(c("rentes_a_date", "indemnites_a_date"), function(f) any(grepl(".paiements_periodes(", deparse(ns[[f]]), fixed = TRUE)), NA)))
# critère 2 du § 5.9 : recoupement de I1 et I2 (v1-modeste-08, loi du plan égale à la loi vraie du
# jeu au format anc_600_3) avec le prototype du § 8.2 (M5, remesuré M11) : population (8 et 5
# sinistres en incapacité, dont 3 et 1 en S2), échus non payés, plan du couple (sans le poste
# invalidite_en_attente), plafond de 143-12
for (k in c("I1", "I2")) {
  ek <- entrees_couple(match(k, COUPLES_REFERENCE$couple))
  ek$plan <- plan_sans_attente(ek$plan)
  ek$tables <- par_identifiant(tables_sans_attente(b5_tables_incapacite("v1-modeste-08")))
  ek$plan$restitution$echeanciers <- "tous"
  r <- sans_attente(calculer_couple(ek))
  e <- r$echeanciers
  attendu <- if (k == "I1") list(8L, 3L, 9293.13, 153388.387933797, 0.0225) else list(5L, 1L, 6914.24, 78428.574464847, 0.0225)
  verifier_egal(paste0("critère 2 (§ 8.2) : ", k, " : unités, dont S2 ; échus non payés (nominal) ; provision totale du plan du couple sans le poste invalidite_en_attente ; plafond ANC_143_12 (dépassement faux)"),
                list(nrow(r$dossiers), sum(r$indicateurs$regle == "situation_indemnites"),
                     sum(e$flux[e$date <= as.Date(COUPLES_REFERENCE$arrete[match(k, COUPLES_REFERENCE$couple)]) & e$type_flux == "rente_periodique"]),
                     r$provisions$montant[r$provisions$poste == "total"], r$indicateurs$valeur_regle[1L]),
                attendu, tolerance = 1e-10)
}

section("indemnités journalières en cours : reprise du rang 4b (constats A et B, cascade de D08, variantes des chemins ; #345)")
# variantes de la base et du plan de I3 ; valeurs mesurées sur l'état repris (montants à 1e-10
# relatif), échus nominaux exacts par construction
res_ij <- function(r, d = NULL) {
  if (is.null(d) || r$provisions$statut_calcul[1L] != "calcule") return(arret_ij(r))
  k <- r$dossiers$id_dossier == d
  x <- r$echeanciers[r$echeanciers$cle == d & r$echeanciers$type_flux == "rente_periodique", ]
  list(r$dossiers$statut_resultat[k], r$dossiers$hypotheses_defaut[k], format(r$dossiers$date_entree_etat[k]),
       sum(x$flux[x$date <= A5]), sum(x$date > A5))
}
ev_ij <- function(id, s, d, t, e, sa, m = NA_real_, mo = NA_character_, j = NA_character_) {
  b2_tab("evenements", id_evenement = id, id_sinistre = s, id_dossier = d, type_evenement = t, date_effet = D(e), date_saisie = D(sa),
         montant = m, motif = mo, justificatif = j)
}
hyp_ij <- function(p, m, v) {
  p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
    list(motif = m, referentiel = r, poste = "tous", valeur = v)))
  p
}
excl_ij <- function(p, m, a, familles = ns$FAMILLES_CALCUL) {
  p$donnees$exclusions <- c(p$donnees$exclusions, lapply(familles, function(f) list(motif = m, famille = f, action = a)))
  p
}
# constat A : la candidature S4 ne dépend pas du montant ; un montant absent ou refusé de
# l'ouverture de DI7 (EV13) arrête le poste au titre de DI7, jamais une exclusion silencieuse
verifier_egal("constat A : S4 de K7 sans montant (EV13 absent : manquant_obligatoire ; refusé : D09) : poste arrêté, DI7 en cause",
              list(arret_ij(calc_ij(evt5(b5, "EV13", "montant", NA))), arret_ij(calc_ij(evt5(b5, "EV13", "montant", -5)))),
              list(c("arrete", "manquant_obligatoire", "DI7"), c("arrete", "D09", "DI7")))
# contrepartie du constat A (audit de la reprise) : un dossier sorti sans échus non payés (DI17, payé
# jusqu'à la veille de sa sortie) au montant absent ou refusé (EV51) reste hors de la population, sans
# arrêt ; total du poste inchangé (comparé à tolérance nulle : même calcul, mêmes unités)
verifier_egal("constat A, contrepartie : DI17 sans échus non payés, montant de EV51 absent ou refusé : poste calculé, DI17 hors des dossiers restitués, total inchangé",
              lapply(c(NA, -5), function(m) { r <- calc_ij(evt5(b5, "EV51", "montant", m))
                list(r$provisions$statut_calcul[1L], "DI17" %in% r$dossiers$id_dossier, r$provisions$montant[r$provisions$poste == "total"]) }),
              rep(list(list("calcule", FALSE, r_ij$provisions$montant[r_ij$provisions$poste == "total"])), 2L))
# constat B : sous D08 H, S2 commence à la survenance du sinistre rattaché, sans nouvelle franchise
b17_ij <- b5
b17_ij$evenements <- b17_ij$evenements[!(b17_ij$evenements$id_dossier %in% "DI17B"), ]
b17_ij$prestations <- b17_ij$prestations[!(b17_ij$prestations$id_dossier %in% "DI17B"), ]
verifier_egal("constat B : DI17B sans service ni paiement (S2) : sous D08 H, échus de 226 jours à 70 (début au 2025-05-20, sans nouvelle franchise), ancienneté depuis le 2025-01-05 restituée ; sous D08 S, 196 jours (fin de franchise au 2025-06-19)",
              list(res_ij(calc_ij(b17_ij), "DI17B"),
                   res_ij(calc_ij(b17_ij, b5_plan_ij("signalement", "tous")), "DI17B")),
              list(list("jugement_expert", "D08", "2025-01-05", 226 * 70, 25L), list("exact", "", "2025-05-20", 196 * 70, 29L)))
# Q10 : cascade de D08 (SI17 -> SI17B -> SI17C) ; date d'entrée restituée = date employée
bc_ij <- b5
bc_ij$evenements <- rbind(bc_ij$evenements,
                          ev_ij("EV60", "SI17B", NA, "sortie", "2025-07-31", "2025-08-02", mo = "reprise_travail", j = "certificat_medical"),
                          ev_ij("EV61", "SI17B", "DI17B", "fin_service", "2025-07-31", "2025-08-02", mo = "reprise_travail"),
                          ev_ij("EV62", "SI17C", NA, "entree_incapacite", "2025-08-10", "2025-08-15"),
                          ev_ij("EV63", "SI17C", "DI17C", "ouverture_service", "2025-09-09", "2025-09-10", m = 50))
k17b <- bc_ij$prestations$id_dossier == "DI17B"
bc_ij$prestations$debut_periode[k17b] <- D("2025-07-01"); bc_ij$prestations$fin_periode[k17b] <- D("2025-07-30")
bc_ij$prestations$date_reglement[k17b] <- D("2025-08-04"); bc_ij$prestations$date_saisie[k17b] <- D("2025-08-04")
bc_ij$sinistres <- rbind(bc_ij$sinistres, transform(bc_ij$sinistres[bc_ij$sinistres$id_sinistre == "SI17B", ], id_sinistre = "SI17C",
                                                    date_survenance = D("2025-08-10"), date_declaration = D("2025-08-14"),
                                                    date_instruction = D("2025-08-15"), date_saisie = D("2025-08-15")))
bc_ij$dossiers <- rbind(bc_ij$dossiers, transform(bc_ij$dossiers[bc_ij$dossiers$id_dossier == "DI17B", ], id_dossier = "DI17C",
                                                  id_sinistre = "SI17C", date_ouverture = D("2025-08-16")))
bc_ij$prestations <- rbind(bc_ij$prestations, transform(bc_ij$prestations[bc_ij$prestations$id_dossier == "DI1", ], id_prestation = "PR99",
                                                        id_dossier = "DI17C"))
verifier_egal("Q10 : cascade de D08 (SI17C rattaché à SI17B, lui-même rattaché à SI17) : survenance initiale 2025-01-05 pour SI17C et SI17B, NA pour SI1 ; DI17C sous H : date d'entrée restituée 2025-01-05, code D08",
              list(format(as.Date(ns$survenance_rattachement_d08_vue(ns$vue_a_date(bc_ij, A5, canon_ij(p_ij)$donnees, conv5), "engagement",
                                                                     c("SI17C", "SI17B", "SI1")), origin = "1970-01-01")),
                   res_ij(calc_ij(bc_ij), "DI17C")[1:3]),
              list(c("2025-01-05", "2025-01-05", NA), list("jugement_expert", "D08", "2025-01-05")))
# S3 : fin_service de DI1 le 2025-12-15 sous l'état incapacite : échus du 2025-12-01 au 2025-12-14
verifier_egal("S3 : fin_service de DI1 au 2025-12-15 sous l'état incapacite : 14 jours échus à 50, aucun terme futur, exact",
              res_ij(calc_ij({ b <- b5; b$evenements <- rbind(b$evenements, ev_ij("EV70", "SI1", "DI1", "fin_service", "2025-12-15",
                                                                               "2025-12-16", mo = "autre")); b }), "DI1"),
              list("exact", "", "2025-07-01", 700, 0L))
# D03c : salaire de AS3 manquant (S2 de K3)
b03c <- b5
b03c$affiliations$salaire_reference[b03c$affiliations$id_assure == "AS3"] <- NA
verifier_egal("D03c : salaire de AS3 manquant : X (conserver) : arrêt parametre_non_determine, DI3 en cause ; H (ensemble=30000) : DI3 valorisée, jugement_expert, code D03c",
              list(arret_ij(calc_ij(b03c, excl_ij(p_ij, "D03c", "conserver"))), res_ij(calc_ij(b03c, hyp_ij(p_ij, "D03c", "ensemble=30000")), "DI3")),
              list(c("arrete", "parametre_non_determine", "DI3"), list("jugement_expert", "D03c", "2025-12-10", 0, 36L)))
# D03f : période du paiement de DI1 manquante
b03f <- b5
b03f$prestations$fin_periode[b03f$prestations$id_dossier == "DI1"] <- NA
verifier_egal("D03f : période du paiement de DI1 manquante : H (regle, fin au règlement du 2025-12-05) : 26 jours échus, jugement_expert, code D03f ; X exclure (paiement retiré) : échus depuis l'ouverture (154 jours) ; X conserver : arrêt parametre_non_determine, DI1",
              list(res_ij(calc_ij(b03f, hyp_ij(p_ij, "D03f", "regle")), "DI1"), res_ij(calc_ij(b03f, excl_ij(p_ij, "D03f", "exclure")), "DI1"),
                   arret_ij(calc_ij(b03f, excl_ij(p_ij, "D03f", "conserver")))),
              list(list("jugement_expert", "D03f", "2025-07-01", 26 * 50, 30L), list("exact", "", "2025-07-01", 154 * 50, 30L),
                   c("arrete", "parametre_non_determine", "DI1")))
# D07a : sinistre deces de AS1 survenu le 2025-12-20
b07a <- b5
b07a$sinistres <- rbind(b07a$sinistres, transform(b07a$sinistres[b07a$sinistres$id_sinistre == "SI18D", ], id_sinistre = "SI1D", id_assure = "AS1",
                                                  date_survenance = D("2025-12-20"), date_declaration = D("2025-12-22"),
                                                  date_instruction = D("2025-12-23"), date_saisie = D("2025-12-23")))
verifier_egal("D07a : décès de AS1 connu le 2025-12-20 : H : fin à la date du décès (19 jours échus), aucun terme futur, jugement_expert, code D07a ; S : sans effet",
              list(res_ij(calc_ij(b07a, hyp_ij(p_ij, "D07a", "regle")), "DI1"), res_ij(calc_ij(b07a, hyp_ij(p_ij, "D07a", "signalement")), "DI1")),
              list(list("jugement_expert", "D07a", "2025-07-01", 19 * 50, 0L), list("exact", "", "2025-07-01", 1550, 30L)))
# valeurs refusées de portée ligne lues hors des lignes lues par unité (revue finale, constat M1 ;
# #345) : jamais lues brutes (avant : survenance 1800-01-01 employée, DI17B et DI1 à 0, poste calculé)
d08_ij <- function(b, ids) {
  format(as.Date(ns$survenance_rattachement_d08_vue(ns$vue_a_date(b, A5, canon_ij(p_ij)$donnees, conv5), "engagement", ids),
                 origin = "1970-01-01"))
}
s17r_ij <- function(b) { b$sinistres$date_survenance[b$sinistres$id_sinistre == "SI17"] <- D("1800-01-01"); b }
verifier_egal("M1 : D08 sous H, survenance du sinistre initial SI17 refusée (D02c, 1800-01-01) : survenance initiale de SI17B non déterminée ; poste arrêté parametre_non_determine, DI17B ; cascade SI17C -> SI17B -> SI17 : aucun maillon sauté (SI17C et SI17B non déterminés)",
              list(d08_ij(s17r_ij(b5), "SI17B"), arret_ij(calc_ij(s17r_ij(b5))), d08_ij(s17r_ij(bc_ij), c("SI17C", "SI17B"))),
              list(NA_character_, c("arrete", "parametre_non_determine", "DI17B"), c(NA_character_, NA_character_)))
# autre S1 (SI17Z de AS17, survenance 2025-03-01) dont la sortie reprise_travail EV5Z (2025-05-10)
# est postérieure à EV52 de SI17 et dans le délai de SI17B
bz_ij <- b5
bz_ij$sinistres <- rbind(bz_ij$sinistres, transform(bz_ij$sinistres[bz_ij$sinistres$id_sinistre == "SI17", ], id_sinistre = "SI17Z",
                                                    date_survenance = D("2025-03-01"), date_declaration = D("2025-03-02"),
                                                    date_instruction = D("2025-03-03"), date_saisie = D("2025-03-03")))
bz_ij$dossiers <- rbind(bz_ij$dossiers, transform(bz_ij$dossiers[bz_ij$dossiers$id_dossier == "DI17", ], id_dossier = "DI17Z",
                                                  id_sinistre = "SI17Z", date_ouverture = D("2025-03-04")))
bz_ij$evenements <- rbind(bz_ij$evenements, ev_ij("EV5Y", "SI17Z", NA, "entree_incapacite", "2025-03-01", "2025-03-03"),
                          ev_ij("EV5Z", "SI17Z", NA, "sortie", "2025-05-10", "2025-05-11", mo = "reprise_travail", j = "certificat_medical"))
verifier_egal("M1 : sortie reprise_travail d'un autre S1 (EV5Z de SI17Z, postérieure à EV52) : lue, survenance initiale de SI17B au 2025-03-01 ; de motif refusé (hors_domaine, portée ligne) : non déterminée (avant : motif lu brut, sortie ignorée, 2025-01-05)",
              list(d08_ij(bz_ij, "SI17B"), d08_ij(evt5(bz_ij, "EV5Z", "motif", "xxx"), "SI17B")),
              list("2025-03-01", NA_character_))
# témoins (Q3 d'actuary) : type refusé de EV5Z ; délai refusé du S1 SI17Z (DI17Z porté par GS4, délai
# -60, D09 ; D11a déclarée conserver). Le type refusé rend aussi l'état de SI17Z non déterminé : le
# poste est arrêté par la ligne lue de DI17Z (hors_domaine), avant le rattachement de DI17B
bd_ij <- bz_ij
bd_ij$dossiers$id_garantie_souscrite[bd_ij$dossiers$id_dossier == "DI17Z"] <- "GS4"
bd_ij$parametres$valeur[bd_ij$parametres$id_garantie_souscrite == "GS4" & bd_ij$parametres$parametre == "delai_rechute_jours"] <- -60
verifier_egal("M1 (témoins) : sortie EV5Z d'un autre S1 qui peut primer, de type refusé (hors_domaine) : survenance initiale de SI17B non déterminée, poste arrêté hors_domaine (DI17Z) ; de délai du S1 refusé (GS4, -60) : non déterminée, poste arrêté parametre_non_determine, DI17B (avant : délai lu brut, sortie ignorée, 2025-01-05, poste calculé)",
              list(d08_ij(evt5(bz_ij, "EV5Z", "type_evenement", "xxx"), "SI17B"), arret_ij(calc_ij(evt5(bz_ij, "EV5Z", "type_evenement", "xxx"))),
                   d08_ij(bd_ij, "SI17B"), arret_ij(calc_ij(bd_ij, excl_ij(p_ij, "D11a", "conserver")))),
              list(NA_character_, c("arrete", "hors_domaine", "DI17Z"), NA_character_, c("arrete", "parametre_non_determine", "DI17B")))
# ex-aequo (audit, m-1) : EV5Z à la date d'effet de EV52 (2025-04-30), de motif refusé : placée après
# EV52 dans la table, elle ne prime pas (ordre stable de la recherche) ; placée avant, elle prime
bt_ij <- evt5(evt5(bz_ij, "EV5Z", "date_effet", D("2025-04-30")), "EV5Z", "motif", "xxx")
bt2_ij <- bt_ij
bt2_ij$evenements <- rbind(bt2_ij$evenements[bt2_ij$evenements$id_sinistre %in% "SI17Z", ],
                           bt2_ij$evenements[!(bt2_ij$evenements$id_sinistre %in% "SI17Z"), ])
verifier_egal("M1 (m-1) : sortie non déterminée d'un autre S1 ex-aequo avec la dernière sortie lue : après elle dans la table, survenance initiale de SI17B lue (2025-01-05) ; avant elle, non déterminée",
              list(d08_ij(bt_ij, "SI17B"), d08_ij(bt2_ij, "SI17B")), list("2025-01-05", NA_character_))
# survenance du sinistre du dossier postérieure à l'arrêté (SI1 au 2026-01-15, D02a sous conserver)
# : unité non déterminée, jamais d'ancienneté bornée à l'arrêté (#345) ; S4 : sortie de SI1 au
# 2025-12-10 (DI1 sorti avec échus non payés)
post_ij <- function(b) { b$sinistres$date_survenance[b$sinistres$id_sinistre == "SI1"] <- D("2026-01-15"); b }
s4_ij <- function(b) {
  b$evenements <- rbind(b$evenements, ev_ij("EV90", "SI1", NA, "sortie", "2025-12-10", "2025-12-11", mo = "reprise_travail", j = "certificat_medical"),
                        ev_ij("EV91", "SI1", "DI1", "fin_service", "2025-12-10", "2025-12-11", mo = "reprise_travail"))
  b
}
verifier_egal("survenance de SI1 postérieure à l'arrêté (D02a sous conserver) : arrêt parametre_non_determine, DI1, sous hors_axes refus comme sous derniere_valeur (avant : hors_axes ; valorisée sous derniere_valeur) ; en S4 : arrêt (avant : calculé, entrée bornée à l'arrêté) ; témoin S4 calculé",
              { pD <- p_ij; pD$tables$maintien_incapacite$hors_axes <- "derniere_valeur"
                list(arret_ij(calc_ij(post_ij(b5))), arret_ij(calc_ij(post_ij(b5), pD)), arret_ij(calc_ij(post_ij(s4_ij(b5)))),
                     calc_ij(s4_ij(b5))$provisions$statut_calcul[1L]) },
              list(c("arrete", "parametre_non_determine", "DI1"), c("arrete", "parametre_non_determine", "DI1"),
                   c("arrete", "parametre_non_determine", "DI1"), "calcule"))
b07r <- b07a
b07r$sinistres <- rbind(b07r$sinistres, transform(b07r$sinistres[b07r$sinistres$id_sinistre == "SI1D", ], id_sinistre = "SI1E",
                                                  date_survenance = D("1800-01-01")))
verifier_egal("M1 : D07a sous H, second décès de AS1 de survenance refusée (D02c, 1800-01-01) : date du décès connu de DI1 non déterminée (indemnites_a_date()) ; poste arrêté parametre_non_determine, DI1 (avant : 1800-01-01 lue, DI1 à 0)",
              { ij <- ns$indemnites_a_date(ns$vue_a_date(b07r, A5, canon_ij(p_ij)$donnees, conv5), "engagement")$dossiers
                list(format(ij$date_deces_connu[ij$id_dossier == "DI1"]), arret_ij(calc_ij(b07r, hyp_ij(p_ij, "D07a", "regle")))) },
              list(NA_character_, c("arrete", "parametre_non_determine", "DI1")))
# D03a : naissance de AS3 manquante
b03a <- b5
b03a$assures$date_naissance[b03a$assures$id_assure == "AS3"] <- NA
verifier_egal("D03a : naissance de AS3 manquante : X (exclure, familles admises) : DI3 hors de la population, poste calculé sans elle",
              { r <- calc_ij(b03a, excl_ij(p_ij, "D03a", "exclure", setdiff(ns$FAMILLES_CALCUL, "triangle")))
                list(r$provisions$statut_calcul[1L], "DI3" %in% r$dossiers$id_dossier) },
              list("calcule", FALSE))
# D03a sous H `regle` (#356 ; spécification de B5b, § 3.1 à § 3.5, QB5b-6 (a), QB5b-7 (a)) : base
# d'essai dérivée de construite-arret-01 (variante de K1 : naissance de AS1 manquante ; la base
# référencée ne change pas), paramètre age_entree_d03a du poste
age_ij <- function(p, a) { p$postes$incapacite$indemnites_journalieres_en_cours$parametres$age_entree_d03a <- a; p }
refus_ij <- function(expr) {
  e <- tryCatch({ expr; NULL }, refus_provie = function(e) e)
  if (is.null(e)) "aucun refus" else list(e$motif, e$module, e$table, e$colonne, e$identifiants, e$attendu, grepl(e$attendu, e$message, fixed = TRUE))
}
chemin_d03a <- "postes$incapacite$indemnites_journalieres_en_cours$parametres$age_entree_d03a"
b03a_k1 <- b5
b03a_k1$assures$date_naissance[b03a_k1$assures$id_assure == "AS1"] <- NA
verifier_egal("#356, QB5b-7 (a) : H sans age_entree_d03a, une unité concernée : refus de lecture R1, poste non arrêté par ailleurs, qui nomme le chemin (attendu et message) et l'assuré (AS1, dossier DI1) ; de même pour AS3 (DI3, S2)",
              list(refus_ij(calc_ij(b03a_k1, hyp_ij(p_ij, "D03a", "regle"))), refus_ij(calc_ij(b03a, hyp_ij(p_ij, "D03a", "regle")))),
              list(list("plan_incomplet", "engagement", "assures", "date_naissance", "AS1", chemin_d03a, TRUE),
                   list("plan_incomplet", "engagement", "assures", "date_naissance", "AS3", chemin_d03a, TRUE)))
# rang du refus de D03a (refus de lecture R1, spécification de B5b, § 3.2, erratum 0.1.3 ; B2, § 6.2) :
# après les arrêts du poste, après les refus de lecture de D03c (R2 puis R1)
sans_ev1_ij <- function(b) { b$evenements <- b$evenements[b$evenements$id_evenement != "EV1", ]; b }
verifier_egal("#356, rang R1 : DI1 non déterminée (EV1 retiré), naissance de AS1 manquante, H sans age_entree_d03a : arrêt parametre_non_determine, DI1, sans refus ; naissance de AS3 manquante (DI3 en attente) et DI1 non déterminée (cause indépendante de la naissance) : arrêt parametre_non_determine, DI1, sans refus",
              list(refus_ij(r <- calc_ij(sans_ev1_ij(b03a_k1), hyp_ij(p_ij, "D03a", "regle"))), arret_ij(r),
                   refus_ij(r2 <- calc_ij(sans_ev1_ij(b03a), hyp_ij(p_ij, "D03a", "regle"))), arret_ij(r2)),
              list("aucun refus", c("arrete", "parametre_non_determine", "DI1"), "aucun refus", c("arrete", "parametre_non_determine", "DI1")))
verifier_egal("#356, rang R1 : salaire de AS3 manquant sous D03c déclarée pour un autre poste seulement (R2 de D03c) et naissance de AS1 manquante sous H sans age_entree_d03a : refus declaration_manquante de D03c en premier (affiliation AF3)",
              { b <- b03a_k1
                b$affiliations$salaire_reference[b$affiliations$id_assure == "AS3"] <- NA
                p <- hyp_ij(p_ij, "D03a", "regle")
                p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
                  list(motif = "D03c", referentiel = r, poste = "sinistres_declares_non_regles", valeur = "ensemble=30000")))
                refus_ij(calc_ij(b, p))[1:5] },
              list("declaration_manquante", "engagement", "affiliations", "salaire_reference", "AF3"))
# M-D de la revue finale : R1 de D03c (salaire de AS3 manquant, D03c cadres=40000 pour tous :
# collège ensemble absent) avant R1 de D03a (naissance de AS1 manquante sous H sans
# age_entree_d03a) : refus plan_incomplet de D03c en premier (affiliation AF3)
verifier_egal("#356, rang R1 : R1 de D03c (collège ensemble absent de cadres=40000, AF3) et R1 de D03a (AS1, sans age_entree_d03a) : plan_incomplet de D03c en premier (affiliations, salaire_reference, AF3)",
              { b <- b03a_k1
                b$affiliations$salaire_reference[b$affiliations$id_assure == "AS3"] <- NA
                refus_ij(calc_ij(b, hyp_ij(hyp_ij(p_ij, "D03a", "regle"), "D03c", "cadres=40000")))[1:5] },
              list("plan_incomplet", "engagement", "affiliations", "salaire_reference", "AF3"))
# M-D de la revue finale, S3 sous D03a : fin_service de DI1 le 2025-12-15 sous l'état incapacite
# (S3 : 14 jours échus à 50, aucun terme futur), naissance de AS1 manquante. #381 (spécification de
# B5f, § 2.3 ; avant : H avec age_entree_d03a 40, jugement_expert, code D03a ; sans
# age_entree_d03a, refus plan_incomplet, AS1) : en S3, naissance non lue (aucune survie, aucune
# fin par l'âge), ni imputée ni exigée : exact, sans code, montant échu inchangé, sous H avec et
# sans age_entree_d03a
b03a_s3 <- b03a_k1
b03a_s3$evenements <- rbind(b03a_s3$evenements, ev_ij("EV70", "SI1", "DI1", "fin_service", "2025-12-15", "2025-12-16", mo = "autre"))
verifier_egal("#356, #381, S3 : DI1 (fin_service au 2025-12-15), naissance de AS1 manquante : H âge 40 et H sans age_entree_d03a (aucun refus) : exact, sans code, 14 jours échus à 50, aucun terme futur",
              list(res_ij(calc_ij(b03a_s3, age_ij(hyp_ij(p_ij, "D03a", "regle"), 40L)), "DI1"),
                   refus_ij(r <- calc_ij(b03a_s3, hyp_ij(p_ij, "D03a", "regle"))), res_ij(r, "DI1")),
              list(list("exact", "", "2025-07-01", 700, 0L), "aucun refus", list("exact", "", "2025-07-01", 700, 0L)))
# âge 40 : naissance imputée 1985-07-01, même âge révolu à l'entrée (2025-07-01) que la naissance
# lue (1985-06-15), fin par l'âge (2047) au-delà de la durée maximale : valeur de K1 du couple I3
# (critère 1 ci-dessus) ; âge 60 : fin par l'âge 62 le 2027-07-01, avant la durée maximale
r40_ij <- calc_ij(b03a_k1, age_ij(hyp_ij(p_ij, "D03a", "regle"), 40L))
r60_ij <- calc_ij(b03a_k1, age_ij(hyp_ij(p_ij, "D03a", "regle"), 60L))
k1_ij <- function(r) {
  k <- r$dossiers$id_dossier == "DI1"
  x <- r$echeanciers[r$echeanciers$cle == "DI1" & r$echeanciers$type_flux == "rente_periodique", ]
  list(r$provisions$statut_calcul[1L], r$dossiers$statut_resultat[k], r$dossiers$hypotheses_defaut[k], sum(x$date > A5),
       format(max(x$date)))
}
verifier_egal("#356 : H avec age_entree_d03a, DI1 (K1, naissance de AS1 manquante) : âge 40 : 30 termes futurs, dernier au 2028-06-30 (fin par la durée maximale) ; âge 60 : 18 termes futurs, dernier au 2027-06-30 (fin par age_fin_service 62) ; jugement_expert, code D03a",
              list(k1_ij(r40_ij), k1_ij(r60_ij)),
              list(list("calcule", "jugement_expert", "D03a", 30L, "2028-06-30"), list("calcule", "jugement_expert", "D03a", 18L, "2027-06-30")))
verifier_egal("#356 : H avec age_entree_d03a, montant de DI1 : âge 40 : 22 632,6066029627 (valeur de K1 dans I3) ; âge 60 : 17 056,3672500614",
              c(r40_ij$dossiers$montant[r40_ij$dossiers$id_dossier == "DI1"], r60_ij$dossiers$montant[r60_ij$dossiers$id_dossier == "DI1"]),
              c(22632.6066029627, 17056.3672500614), tolerance = 1e-10)
verifier_egal("#356 : H, âge 60 : échéanciers et montants égaux à ceux de la base où AS1 est né le 1965-07-01 (naissance imputée lue par l'axe `age` et par la fin d'age_fin_service) ; âge 40 : autres unités et total de I3 inchangés",
              { b <- b5
                b$assures$date_naissance[b$assures$id_assure == "AS1"] <- D("1965-07-01")
                re <- calc_ij(b)
                list(identical(r60_ij$echeanciers, re$echeanciers), identical(r60_ij$dossiers$montant, re$dossiers$montant),
                     identical(r40_ij$dossiers$montant, r_ij$dossiers$montant), identical(r40_ij$provisions$montant, r_ij$provisions$montant)) },
              list(TRUE, TRUE, TRUE, TRUE))
verifier_egal("#356, QB5b-7 (a) : H avec age_entree_d03a admis, aucune unité concernée (base construite-arret-01) : plan valide, provisions et dossiers de I3 inchangés, paramètre restitué dans la fiche",
              { r <- calc_ij(b5, age_ij(hyp_ij(p_ij, "D03a", "regle"), 40L))
                list(identical(r$provisions, r_ij$provisions), identical(r$dossiers, r_ij$dossiers),
                     ns$lire_liste(charToRaw(enc2utf8(r$fiche$parametres_retenus$postes$parametres[1L])))$declaration$parametres$age_entree_d03a) },
              list(TRUE, TRUE, 40L))
verifier_egal("#356 : X avec age_entree_d03a admis : DI1 hors de la population, paramètre non lu",
              { r <- calc_ij(b03a_k1, age_ij(excl_ij(p_ij, "D03a", "exclure", setdiff(ns$FAMILLES_CALCUL, "triangle")), 40L))
                list(r$provisions$statut_calcul[1L], "DI1" %in% r$dossiers$id_dossier) },
              list("calcule", FALSE))
# DI17B (D08 H, entrée retenue la survenance initiale 2025-01-05 ; spécification de B5b, § 3.1 bis,
# erratum 0.1.3) et DI7 (S4 : naissance imputée, aucune survie lue, valeur inchangée ; limite
# déclarée) ; valeurs validées par actuary
b03a_17 <- b5
b03a_17$assures$date_naissance[b03a_17$assures$id_assure == "AS17"] <- NA
r40_17 <- calc_ij(b03a_17, age_ij(hyp_ij(p_ij, "D03a", "regle"), 40L))
r60_17 <- calc_ij(b03a_17, age_ij(hyp_ij(p_ij, "D03a", "regle"), 60L))
u_ij <- function(r, d) { k <- r$dossiers$id_dossier == d; list(r$dossiers$statut_resultat[k], r$dossiers$hypotheses_defaut[k], format(r$dossiers$date_entree_etat[k])) }
m_ij <- function(r, d) r$dossiers$montant[r$dossiers$id_dossier == d]
verifier_egal("#356 : DI17B (D08 H), naissance de AS17 manquante, H : âges 40 et 60 : jugement_expert, codes D03a;D08, entrée 2025-01-05 ; témoin (naissance lue 1975-02-02) : code D08",
              list(u_ij(r40_17, "DI17B"), u_ij(r60_17, "DI17B"), u_ij(r_ij, "DI17B")),
              list(list("jugement_expert", "D03a;D08", "2025-01-05"), list("jugement_expert", "D03a;D08", "2025-01-05"),
                   list("jugement_expert", "D08", "2025-01-05")))
verifier_egal("#356 : DI17B, montants : âge 40 : 20 920,2424464682 ; âge 60 : 14 003,9906504445 ; témoin : 20 094,7841747359",
              c(m_ij(r40_17, "DI17B"), m_ij(r60_17, "DI17B"), m_ij(r_ij, "DI17B")),
              c(20920.2424464682, 14003.9906504445, 20094.7841747359), tolerance = 1e-10)
verifier_egal("#356 : DI17B : échéanciers et montants identical() à ceux de la base où AS17 naît le 1985-01-05 (âge 40) et le 1965-01-05 (âge 60), date d'entrée retenue sous D08 H",
              { e <- lapply(c("1985-01-05", "1965-01-05"), function(n) {
                  b <- b5
                  b$assures$date_naissance[b$assures$id_assure == "AS17"] <- D(n)
                  calc_ij(b) })
                list(identical(r40_17$echeanciers, e[[1L]]$echeanciers), identical(r40_17$dossiers$montant, e[[1L]]$dossiers$montant),
                     identical(r60_17$echeanciers, e[[2L]]$echeanciers), identical(r60_17$dossiers$montant, e[[2L]]$dossiers$montant)) },
              list(TRUE, TRUE, TRUE, TRUE))
b03a_7 <- b5
b03a_7$assures$date_naissance[b03a_7$assures$id_assure == "AS7"] <- NA
r16_7 <- calc_ij(b03a_7, age_ij(hyp_ij(p_ij, "D03a", "regle"), 16L))
r70_7 <- calc_ij(b03a_7, age_ij(hyp_ij(p_ij, "D03a", "regle"), 70L))
# #381 (spécification de B5f, § 2 ; avant : H, jugement_expert, code D03a ; sans age_entree_d03a,
# refus plan_incomplet, AS7) : en S4, naissance non lue, ni imputée ni exigée
verifier_egal("#356, #381 : DI7 (S4), naissance de AS7 manquante, H : âges 16 et 70 : exact, sans code, montant 636,3 (aucune survie lue) ; sans age_entree_d03a : aucun refus, exact, sans code",
              list(u_ij(r16_7, "DI7")[1:2], u_ij(r70_7, "DI7")[1:2], refus_ij(r <- calc_ij(b03a_7, hyp_ij(p_ij, "D03a", "regle"))),
                   u_ij(r, "DI7")[1:2]),
              list(list("exact", ""), list("exact", ""), "aucun refus", list("exact", "")))
verifier_egal("#356, #381 : DI7 (S4), montant aux âges 16 et 70, et sous H sans age_entree_d03a : 636,3",
              c(m_ij(r16_7, "DI7"), m_ij(r70_7, "DI7"), m_ij(calc_ij(b03a_7, hyp_ij(p_ij, "D03a", "regle")), "DI7")),
              c(636.3, 636.3, 636.3), tolerance = 1e-10)
# #381, critère 1 du § 2.4 (spécification de B5f) : DI7 (S4) à naissance de AS7 manquante, H sans
# age_entree_d03a : provisions, dossiers et échéanciers identical() à ceux de I3 (naissance lue ;
# la valeur ne lit pas la naissance) ; DI1 (S1) à naissance de AS1 manquante sous H sans
# age_entree_d03a : refus R1 inchangé (AS1, test « QB5b-7 (a) » ci-dessus)
verifier_egal("#381 : DI7 (S4) à naissance manquante, H sans age_entree_d03a : provisions, dossiers et échéanciers identical() à ceux de I3",
              { r <- calc_ij(b03a_7, hyp_ij(p_ij, "D03a", "regle"))
                list(identical(r$provisions, r_ij$provisions), identical(r$dossiers, r_ij$dossiers),
                     identical(r$echeanciers, r_ij$echeanciers)) },
              list(TRUE, TRUE, TRUE))
# #381, avis d'actuary (Q3) : « hors D03a » s'entend au sens de l'adaptateur (aucune hypothèse
# `regle` lue pour l'unité) ; sous X (D03a `exclure`), DI7 (S4) à naissance de AS7 manquante reste
# hors de la population : le motif hors_population, interne à l'adaptateur, est le seul arrêt
# d'unité qui n'arrête pas le poste ; il se lit au poste calculé, à DI7 absente des dossiers et
# aux autres dossiers de I3 inchangés
verifier_egal("#381 : X (D03a exclure), DI7 (S4) à naissance manquante : poste calculé, DI7 hors des dossiers (hors_population), autres dossiers de I3 identical()",
              { r <- calc_ij(b03a_7, excl_ij(p_ij, "D03a", "exclure", setdiff(ns$FAMILLES_CALCUL, "triangle")))
                list(r$provisions$statut_calcul[1L], "DI7" %in% r$dossiers$id_dossier,
                     identical(r$dossiers, { d <- r_ij$dossiers[r_ij$dossiers$id_dossier != "DI7", ]; rownames(d) <- NULL; d })) },
              list("calcule", FALSE, TRUE))
verifier_refus("#356 : age_entree_d03a = 15 (hors de [16 ; 70]) : plan_invalide", canon_ij(age_ij(p_ij, 15L)), "plan_invalide")
verifier_refus("#356 : age_entree_d03a = 71 : plan_invalide", canon_ij(age_ij(p_ij, 71L)), "plan_invalide")
verifier_refus("#356 : age_entree_d03a = 40,5 (non entier) : plan_invalide", canon_ij(age_ij(p_ij, 40.5)), "plan_invalide")
verifier_refus("#356 : age_entree_d03a = \"40\" (chaîne) : plan_invalide", canon_ij(age_ij(p_ij, "40")), "plan_invalide")
verifier_egal("#356 : age_entree_d03a = 16 et 70 (bornes) : admis, canonisé en entier",
              list(canon_ij(age_ij(p_ij, 16))$postes$incapacite$indemnites_journalieres_en_cours$parametres$age_entree_d03a,
                   canon_ij(age_ij(p_ij, 70L))$postes$incapacite$indemnites_journalieres_en_cours$parametres$age_entree_d03a),
              list(16L, 70L))
# naissance_imputee_d03a() (seule imputation sous D03a, #100 et #356) : âge à la date d'entrée égal
# au paramètre sous revolu et millesime, chaque jour de 2023 à 2025 (29 février 2024 compris), âges
# 16 à 70 ; 29 février d'une année d'arrivée commune : 28 février (ajouter_mois() seul donnerait le
# 1er mars, âge révolu diminué de 1)
d_356 <- seq(D("2023-01-01"), D("2025-12-31"), by = "day")
g_356 <- expand.grid(i = seq_along(d_356), a = 16:70)
n_356 <- structure(ns$naissance_imputee_d03a(d_356[g_356$i], g_356$a), class = "Date")
verifier_egal("#356 : naissance_imputee_d03a() : calculer_age() à la date d'entrée = age_entree_d03a sous revolu et millesime (1 096 jours x 55 âges) ; 2024-02-29 : 41 ans -> 1983-02-28 (ajouter_mois() seul : 1983-03-01, 40 ans révolus), 40 ans -> 1984-02-29",
              list(all(ns$calculer_age(n_356, d_356[g_356$i], "revolu") == g_356$a),
                   all(ns$calculer_age(n_356, d_356[g_356$i], "millesime") == g_356$a),
                   format(structure(ns$naissance_imputee_d03a(D("2024-02-29"), c(41L, 40L)), class = "Date")),
                   format(structure(ns$ajouter_mois(D("2024-02-29"), -12L * 41L), class = "Date")),
                   ns$calculer_age(structure(ns$ajouter_mois(D("2024-02-29"), -12L * 41L), class = "Date"), D("2024-02-29"), "revolu")),
              list(TRUE, TRUE, c("1983-02-28", "1984-02-29"), "1983-03-01", 40L))
md_356 <- {
  x <- ns$decomposer_date(as.numeric(d_356[g_356$i]))
  x$mois * 100L + x$jour
}
verifier_egal("#356 : naissance_imputee_d03a() : plus_proche : âge lu = age_entree_d03a ; naissance_31_decembre : âge lu = age_entree_d03a si (mois, jour) de la date d'entrée <= 1er juillet ou = 31 décembre, age_entree_d03a - 1 sinon (même grille)",
              list(all(ns$calculer_age(n_356, d_356[g_356$i], "plus_proche") == g_356$a),
                   all(ns$calculer_age(n_356, d_356[g_356$i], "naissance_31_decembre") ==
                         g_356$a - as.integer(md_356 > 701L & md_356 != 1231L))),
              list(TRUE, TRUE))
# Prestations après la fin d'un contrat individuel (#368 ; spécification de B5b, § 4.1 à § 4.3,
# QB5b-8 (a) ; M1261 : date_fin est le dernier jour couvert) : bases d'essai dérivées de
# construite-arret-01 (base référencée non modifiée) : DI1 (K1, S1, fin par la durée maximale le
# 2028-06-30 exclu) porté par GS91 (copie de GS1) sur le contrat CT91 de nature `nature`, date_fin
# `df` saisie le 2025-10-01 ; contrat individuel : assuré AS1, sans adhérent ni affiliation ;
# collectif : affiliation AF91 (copie de AF1). Témoin indépendant de fin_contrat : contrat
# collectif de même date_fin (taux de revalorisation lu identique) et fin_service de DI1 au
# lendemain de date_fin (programmé, motif age_limite, saisi le 2025-12-20, après l'arrêté ; motif
# reprise_travail saisi le lendemain sinon), fin exclusive de la tranche lue par un autre chemin du
# poste.
cit_ij <- function(p, v) { p$conventions$contrat_individuel_termine <- v; p }
k1_368 <- function(nature = "individuel", df = "2026-06-30", saisie_fin = "2025-10-01", b = b5) {
  ct <- b$contrats[b$contrats$id_contrat == "CT1", ]
  ct$id_contrat <- "CT91"
  ct$nature_contrat <- nature
  ct$date_fin <- D(df)
  ct$motif_fin <- "resiliation_adherent"
  ct$date_saisie_fin <- D(saisie_fin)
  if (nature == "individuel") {
    ct$id_adherent <- NA
    ct$id_assure <- "AS1"
  }
  b$contrats <- rbind(b$contrats, ct)
  b$garanties_souscrites <- rbind(b$garanties_souscrites,
                                  transform(b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GS1", ],
                                            id_garantie_souscrite = "GS91", id_contrat = "CT91"))
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == "GS1", ],
                                                id_garantie_souscrite = "GS91"))
  b$dossiers$id_garantie_souscrite[b$dossiers$id_dossier == "DI1"] <- "GS91"
  if (nature != "individuel") {
    b$affiliations <- rbind(b$affiliations, transform(b$affiliations[b$affiliations$id_affiliation == "AF1", ],
                                                      id_affiliation = "AF91", id_contrat = "CT91"))
  }
  b
}
temoin_368 <- function(df) {
  b <- k1_368("collectif_obligatoire", df)
  fin <- D(df) + 1
  b$evenements <- rbind(b$evenements, ev_ij("EV91", "SI1", "DI1", "fin_service", format(fin), format(if (fin > A5) A5 - 11 else fin + 1),
                                            mo = if (fin > A5) "age_limite" else "reprise_travail"))
  calc_ij(b)
}
chemin_368 <- "conventions$contrat_individuel_termine"
ind_368 <- function(r) r$indicateurs[r$indicateurs$regle == "contrat_individuel_termine", , drop = FALSE]
sans_cit_368 <- function(i) { i <- i[i$regle != "contrat_individuel_termine", , drop = FALSE]; rownames(i) <- NULL; i }
verifier_egal("#368 : .contrat_individuel_termine() : concernée si contrat individuel, date_fin renseignée et date_fin + 1 < fin ; fin_contrat : fin au lendemain de date_fin ; maintien : fin inchangée ; entrée absente : hypothèse NA ; non concernée : date_fin + 1 = fin, contrat collectif, date_fin NA, sans tranche (fin NA)",
              { f <- function(conv, nature, df, fin) unlist(ns$.contrat_individuel_termine(conv, nature, df, fin))
                list(f(list(contrat_individuel_termine = "fin_contrat"), "individuel", 100, 150),
                     f(list(contrat_individuel_termine = "maintien"), "individuel", 100, 150),
                     f(list(), "individuel", 100, 150),
                     f(list(contrat_individuel_termine = "fin_contrat"), "individuel", 100, 101),
                     f(list(contrat_individuel_termine = "fin_contrat"), "collectif_obligatoire", 100, 150),
                     f(list(contrat_individuel_termine = "fin_contrat"), "individuel", NA_real_, 150),
                     f(list(contrat_individuel_termine = "fin_contrat"), "individuel", 100, NA_real_)) },
              list(c(concernee = "TRUE", hypothese = "fin_contrat", fin = "101"), c(concernee = "TRUE", hypothese = "maintien", fin = "150"),
                   c(concernee = "TRUE", hypothese = NA, fin = "150"), c(concernee = "FALSE", hypothese = NA, fin = "101"),
                   c(concernee = "FALSE", hypothese = NA, fin = "150"), c(concernee = "FALSE", hypothese = NA, fin = "150"),
                   c(concernee = "FALSE", hypothese = NA, fin = NA)))
verifier_egal("#368, obligation : entrée absente et exigée (DI1 sur contrat individuel CT91 terminé le 2026-06-30) : refus de lecture R1 plan_incomplet, poste non arrêté par ailleurs, qui nomme le chemin (attendu et message) et le contrat CT91",
              refus_ij(calc_ij(k1_368())),
              list("plan_incomplet", "engagement", "contrats", "date_fin", "CT91", chemin_368, TRUE))
verifier_egal("#368, obligation : entrée absente et non exigée : construite-arret-01 (aucun contrat individuel) ; contrat individuel terminé le 2028-06-29 (lendemain = fin de la dernière tranche) ; date_fin saisie après l'arrêté (invisible) ; contrat collectif terminé le 2026-06-30 : calculé, DI1 exact, aucune ligne contrat_individuel_termine",
              lapply(list(b5, k1_368(df = "2028-06-29"), k1_368(saisie_fin = "2026-01-05"), k1_368("collectif_obligatoire")), function(b) {
                r <- calc_ij(b)
                list(r$provisions$statut_calcul[1L], r$dossiers$statut_resultat[r$dossiers$id_dossier == "DI1"], nrow(ind_368(r)))
              }),
              rep(list(list("calcule", "exact", 0L)), 4L))
verifier_egal("#368, obligation : entrée présente et non exigée (construite-arret-01, maintien et fin_contrat) : plan valide, provisions, dossiers, échéanciers et indicateurs de I3 inchangés, entrée restituée dans la fiche (plan canonique)",
              lapply(c("maintien", "fin_contrat"), function(h) {
                r <- calc_ij(b5, cit_ij(p_ij, h))
                list(identical(r$provisions, r_ij$provisions), identical(r$dossiers, r_ij$dossiers), identical(r$echeanciers, r_ij$echeanciers),
                     identical(r$indicateurs, r_ij$indicateurs), r$fiche$plan$conventions$contrat_individuel_termine)
              }),
              list(list(TRUE, TRUE, TRUE, TRUE, "maintien"), list(TRUE, TRUE, TRUE, TRUE, "fin_contrat")))
verifier_refus("#368 : conventions$contrat_individuel_termine hors de la liste fermée : plan_invalide",
               canon_ij(cit_ij(p_ij, "resiliation")), "plan_invalide")
rm_368 <- calc_ij(k1_368(), cit_ij(p_ij, "maintien"))
rc_368 <- calc_ij(k1_368("collectif_obligatoire"))
verifier_egal("#368, maintien : valeur identique à la lecture actuelle (même base, contrat collectif : échéanciers, montants et total identical() ; DI1 22 632,6066029627, valeur de K1 dans I3) ; DI1 abaissée à jugement_expert sans code ; autres unités et autres indicateurs inchangés ; une ligne contrat_individuel_termine",
              list(identical(rm_368$echeanciers, rc_368$echeanciers), identical(rm_368$dossiers$montant, rc_368$dossiers$montant),
                   identical(rm_368$provisions$montant, rc_368$provisions$montant),
                   identical(rm_368$dossiers$montant[rm_368$dossiers$id_dossier == "DI1"], r_ij$dossiers$montant[r_ij$dossiers$id_dossier == "DI1"]),
                   rm_368$dossiers$statut_resultat[rm_368$dossiers$id_dossier == "DI1"], rm_368$dossiers$hypotheses_defaut[rm_368$dossiers$id_dossier == "DI1"],
                   identical(rm_368$dossiers$statut_resultat[rm_368$dossiers$id_dossier != "DI1"],
                             rc_368$dossiers$statut_resultat[rc_368$dossiers$id_dossier != "DI1"]),
                   identical(sans_cit_368(rm_368$indicateurs), rc_368$indicateurs), rm_368$provisions$statut_resultat[1L]),
              list(TRUE, TRUE, TRUE, TRUE, "jugement_expert", "", TRUE, TRUE, "jugement_expert"))
verifier_egal("#368, ligne d'indicateur (maintien) : regle contrat_individuel_termine, poste et garantie du poste, valeur_regle, valeur_retenue et depassement NA, detail id_dossier;id_contrat;date_fin;hypothese",
              { i <- ind_368(rm_368); rownames(i) <- NULL; i },
              data.frame(regle = "contrat_individuel_termine", poste = "indemnites_journalieres_en_cours", garantie = "incapacite",
                         valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = NA,
                         detail = "id_dossier=DI1;id_contrat=CT91;date_fin=2026-06-30;hypothese=maintien", stringsAsFactors = FALSE))
# fin_contrat : date_fin 2026-06-30 (fin 2026-07-01 : échus de décembre et six termes futurs) ;
# 2025-12-14 (fin dans la période échue : 14 jours échus à 50, aucun terme futur) ; 2025-11-15
# (antérieure au premier jour non payé, 2025-12-01 : tranche vide, aucune tranche transmise au
# noyau, unité valorisée 0, ligne d'indicateur maintenue)
rf_368 <- lapply(c("2026-06-30", "2025-12-14", "2025-11-15"), function(df) calc_ij(k1_368(df = df), cit_ij(p_ij, "fin_contrat")))
rt_368 <- lapply(c("2026-06-30", "2025-12-14", "2025-11-15"), temoin_368)
u368 <- lapply(seq_along(rf_368), function(j) {
  r <- rf_368[[j]]
  k <- r$dossiers$id_dossier == "DI1"
  x <- r$echeanciers[r$echeanciers$cle == "DI1" & r$echeanciers$type_flux == "rente_periodique", ]
  list(r$provisions$statut_calcul[1L], r$dossiers$statut_resultat[k], r$dossiers$hypotheses_defaut[k], sum(x$date > A5),
       sum(x$flux[x$date <= A5]), if (nrow(x)) format(max(x$date)) else "aucun", sum(r$echeanciers$cle == "DI1"), ind_368(r)$detail)
})
verifier_egal("#368, fin_contrat : DI1 aux date_fin 2026-06-30, 2025-12-14 et 2025-11-15 : jugement_expert sans code ; termes futurs 6, 0, 0 ; échus nominaux 1 550, 700, 0 ; dernier terme 2026-06-30, 2025-12-31, aucun (aucune ligne d'échéancier) ; une ligne d'indicateur hypothese=fin_contrat",
              list(u368[[1L]], u368[[2L]], u368[[3L]][-5L]),
              list(list("calcule", "jugement_expert", "", 6L, 1550, "2026-06-30", 14L,
                        "id_dossier=DI1;id_contrat=CT91;date_fin=2026-06-30;hypothese=fin_contrat"),
                   list("calcule", "jugement_expert", "", 0L, 700, "2025-12-31", 2L,
                        "id_dossier=DI1;id_contrat=CT91;date_fin=2025-12-14;hypothese=fin_contrat"),
                   list("calcule", "jugement_expert", "", 0L, "aucun", 0L,
                        "id_dossier=DI1;id_contrat=CT91;date_fin=2025-11-15;hypothese=fin_contrat")), tolerance = 1e-12)
# zéro exact par construction (somme vide : aucune ligne d'échéancier), à part et à tolérance nulle
verifier_egal("#368, fin_contrat, date_fin 2025-11-15 : échus nominaux de DI1 nuls exacts", u368[[3L]][[5L]], 0)
m368 <- vapply(rf_368, function(r) r$dossiers$montant[r$dossiers$id_dossier == "DI1"], 0)
verifier_egal("#368, fin_contrat : montant de DI1 : 9 250,5916291366 ; 707 ; 0",
              m368[-3L], c(9250.5916291366, 707), tolerance = 1e-10)
# zéro exact par construction (somme vide : aucune ligne d'échéancier)
verifier_egal("#368, fin_contrat, date_fin 2025-11-15 : montant de DI1 nul exact", m368[3L], 0)
verifier_egal("#368, fin_contrat : échéanciers, montants des dossiers et total identical() à ceux du témoin (contrat collectif, fin_service de DI1 au lendemain de date_fin), aux trois date_fin",
              lapply(seq_along(rf_368), function(j) list(identical(rf_368[[j]]$echeanciers, rt_368[[j]]$echeanciers),
                                                         identical(rf_368[[j]]$dossiers$montant, rt_368[[j]]$dossiers$montant),
                                                         identical(rf_368[[j]]$provisions$montant, rt_368[[j]]$provisions$montant))),
              rep(list(list(TRUE, TRUE, TRUE)), 3L))
# rang du refus (refus de lecture R1, après les arrêts du poste et après les R1 de D03c et de D03a ;
# spécification de B2, § 6.2)
verifier_egal("#368, rang R1 : montant de l'ouverture de DI7 refusé (D09) et DI1 concernée sans l'entrée : arrêt D09, DI7, sans refus ; naissance de AS3 manquante sous D03a regle sans age_entree_d03a et DI1 concernée sans l'entrée : refus R1 de D03a en premier (AS3)",
              list(refus_ij(r <- calc_ij(evt5(k1_368(), "EV13", "montant", -5))), arret_ij(r),
                   refus_ij({ b <- k1_368()
                              b$assures$date_naissance[b$assures$id_assure == "AS3"] <- NA
                              calc_ij(b, hyp_ij(p_ij, "D03a", "regle")) })[c(1L, 5L, 6L)]),
              list("aucun refus", c("arrete", "D09", "DI7"), list("plan_incomplet", "AS3", chemin_d03a)))
# M-E de la revue finale : R1 de D03c (salaire de AS3 manquant, D03c cadres=40000 pour tous) et
# R1 de #368 (DI1 concernée sans l'entrée) : refus plan_incomplet de D03c en premier (AF3)
verifier_egal("#368, rang R1 : R1 de D03c (collège ensemble absent de cadres=40000, AF3) et DI1 concernée sans l'entrée : plan_incomplet de D03c en premier (affiliations, salaire_reference, AF3)",
              { b <- k1_368()
                b$affiliations$salaire_reference[b$affiliations$id_assure == "AS3"] <- NA
                refus_ij(calc_ij(b, hyp_ij(p_ij, "D03c", "cadres=40000")))[1:5] },
              list("plan_incomplet", "engagement", "affiliations", "salaire_reference", "AF3"))
verifier("#368 : une seule lecture de conventions$contrat_individuel_termine dans le package (.contrat_individuel_termine(), hors commentaires et chaînes)",
         { l <- unlist(lapply(list.files(file.path(racine, "R"), pattern = "[.]R$", full.names = TRUE), function(f) {
             x <- sub("#.*$", "", gsub("\"[^\"]*\"", "\"\"", readLines(f, encoding = "UTF-8")))
             paste(basename(f), grep("[$]contrat_individuel_termine", x, value = TRUE))
           }))
           l <- l[grepl("[$]contrat_individuel_termine", l)]
           length(l) == 1L && grepl("^engagement[.]R +h <- conv[$]contrat_individuel_termine$", l) })
# montant_securite_sociale (K5 sous franchise continue, statut exact hors déduction par la part)
bss <- b5
bss$garanties_souscrites$type_franchise[bss$garanties_souscrites$id_garantie_souscrite == "GS4"] <- "continue"
bss$evenements <- rbind(bss$evenements, ev_ij("EV64", "SI5", "DI5", "mise_a_jour", "2025-12-08", "2025-12-09"))
bss <- evt5(bss, "EV64", "montant_securite_sociale", 10)
bss2 <- bss
bss2$evenements <- rbind(bss2$evenements, transform(bss2$evenements[bss2$evenements$id_evenement == "EV64", ], id_evenement = "EV65",
                                                    date_effet = D("2025-12-10"), date_saisie = D("2025-12-11"), montant_securite_sociale = 12))
verifier_egal("montant_securite_sociale : une valeur lue (10) : DI5 à 0,7 x 36 500 / 365 - 10 = 60 par jour, exact ; deux valeurs distinctes : arrêt parametre_non_determine, DI5",
              list(res_ij(calc_ij(bss), "DI5"), calc_ij(bss)$indicateurs$valeur_retenue[grepl("id_dossier=DI5;", calc_ij(bss)$indicateurs$detail)],
                   arret_ij(calc_ij(bss2))),
              list(list("exact", "", "2025-12-01", 60, 35L), 60, c("arrete", "parametre_non_determine", "DI5")), tolerance = 1e-12)
# origine_duree_max = fin_franchise ; jours_par_an = 360
pff <- p_ij
pff$postes$incapacite$indemnites_journalieres_en_cours$parametres$origine_duree_max <- "fin_franchise"
p360 <- p_ij
p360$postes$incapacite$indemnites_journalieres_en_cours$parametres$jours_par_an <- 360L
verifier_egal("origine_duree_max = fin_franchise : jours au-delà de 36 mois lus hors des axes : arrêt hors_axes sous refus (DI1 en cause, § 5.3) ; sous derniere_valeur : valorisé (DI3, 37 termes futurs), jugement_expert ; jours_par_an = 360 : montant reconstitué de K3 0,7 x 36 500 / 360",
              list(arret_ij(calc_ij(p = pff)),
                   { p <- pff; p$tables$maintien_incapacite$hors_axes <- "derniere_valeur"; res_ij(calc_ij(p = p), "DI3")[c(1L, 5L)] },
                   { r <- calc_ij(p = p360); r$indicateurs$valeur_retenue[grepl("id_dossier=DI3;", r$indicateurs$detail)] }),
              list(c("arrete", "hors_axes", "DI1"), list("jugement_expert", 37L), 0.7 * 36500 / 360), tolerance = 1e-12)
# critère (ii) : délai multiple porté par deux garanties incapacite du même sinistre (DI15 sur GS1,
# délai 60 ; DI15B sur GS4, délai 90 ; D11a déclarée conserver), sans chevauchement de paramètres
bm_ij <- b5
bm_ij$parametres$valeur[bm_ij$parametres$id_garantie_souscrite == "GS4" & bm_ij$parametres$parametre == "delai_rechute_jours"] <- 90
bm_ij$dossiers <- rbind(bm_ij$dossiers, transform(bm_ij$dossiers[bm_ij$dossiers$id_dossier == "DI15", ], id_dossier = "DI15B",
                                                  id_garantie_souscrite = "GS4"))
verifier_egal("critère (ii) : délai multiple (deux garanties incapacite du sinistre SI15, 60 et 90 jours, sans chevauchement) : arrêt d'unité parametre_non_determine, DI15",
              arret_ij(calc_ij(bm_ij, excl_ij(p_ij, "D11a", "conserver"))), c("arrete", "parametre_non_determine", "DI15"))

section("indemnités journalières en cours sous une loi de maintien à transitions croissantes (#355 ; spécification de B5e, § 2.3, § 2.5 et § 4.4, QB5e-1 (a), M1292)")
# Lois fictives (AUCUNE VALEUR DE L'ANC, M1181) : maintien_fictif_b5 dont les effectifs d'un âge
# sont doublés à partir de l'ancienneté m + 1 (hausse sur la seule transition (x, m), autres
# rapports inchangés au bit près ; tests/unitaires/tables.R). DI1 et DI2 : 40 ans à l'entrée
# (2025-07-01), ancienneté d'environ 6 mois à l'arrêté.
hausser_ij <- function(df, age, m) {
  j <- paste0("m", seq.int(m + 1L, 36L))
  df[df$age == age, j] <- 2 * df[df$age == age, j]
  df
}
calc_hausse_ij <- function(df) {
  tb <- tb_ij
  tb$maintien_incapacite <- ns$construire_table(df, "anc_600_3", "maintien_hausse_b5e", "fictive", PROVENANCE_LOIS_B5)
  sans_attente(calculer_provisions(b5, b5_plan_ij("regle", "tous", tb), par_identifiant(tb)))
}
sans_premiere_ij <- function(x) { x <- x[-1L, , drop = FALSE]; rownames(x) <- NULL; x }
r_h10 <- calc_hausse_ij(hausser_ij(b5_maintien_fictif(), 40L, 10L))
verifier_egal("critère 1 : une unité qui traverse une hausse (40 ans, mois 10 -> 11) : arrêt hors_domaine (chemin existant de probabilite()), identifiant d'arrêt le dossier (DI1, plus petit de DI1 et DI2) ; noyau inchangé",
              arret_ij(r_h10), c("arrete", "hors_domaine", "DI1"))
verifier_egal("ligne hausse_loi_maintien à la résolution, poste lecteur de l'usage (indemnites_journalieres_en_cours), avant les indicateurs du poste, émise aussi quand le poste est arrêté : information (valeur_regle NA, valeur_retenue = 1 position, depassement NA)",
              lapply(as.list(r_h10$indicateurs[1L, ]), unname),
              list(regle = "hausse_loi_maintien", poste = "indemnites_journalieres_en_cours", garantie = "incapacite",
                   valeur_regle = NA_real_, valeur_retenue = 1, depassement = NA,
                   detail = "usage=maintien_incapacite;identifiant=maintien_hausse_b5e;positions=40:10"))
r_h2 <- calc_hausse_ij(hausser_ij(b5_maintien_fictif(), 40L, 2L))
verifier("critère 1 : unités dont l'origine de survie (l'arrêté) suit la hausse (40 ans, mois 2 -> 3) : provisions, dossiers et échéanciers identiques à ceux de la loi sans hausse (identical) ; indicateurs : la ligne hausse_loi_maintien (positions=40:2), puis ceux de la loi sans hausse",
         identical(r_h2$provisions, r_ij$provisions) && identical(r_h2$dossiers, r_ij$dossiers) &&
           identical(r_h2$echeanciers, r_ij$echeanciers) && identical(sans_premiere_ij(r_h2$indicateurs), r_ij$indicateurs) &&
           identical(r_h2$indicateurs$detail[1L], "usage=maintien_incapacite;identifiant=maintien_hausse_b5e;positions=40:2"))
df_h11 <- b5_maintien_fictif()
for (a in 62:66) df_h11 <- hausser_ij(df_h11, a, 32L)
for (a in 63:66) df_h11 <- hausser_ij(df_h11, a, 19L)
for (a in 65:66) df_h11 <- hausser_ij(df_h11, a, 26L)
r_h11 <- calc_hausse_ij(df_h11)
verifier_egal("onze positions du texte en vigueur (âges 62 à 66) : aucune unité de I3 ne les traverse, résultat identique à la loi sans hausse ; une seule ligne hausse_loi_maintien, 11 positions triées par âge puis mois",
              list(identical(r_h11$provisions, r_ij$provisions), identical(r_h11$dossiers, r_ij$dossiers),
                   identical(r_h11$echeanciers, r_ij$echeanciers), identical(sans_premiere_ij(r_h11$indicateurs), r_ij$indicateurs),
                   sum(r_h11$indicateurs$regle == "hausse_loi_maintien"), r_h11$indicateurs$valeur_retenue[1L],
                   r_h11$indicateurs$detail[1L]),
              list(TRUE, TRUE, TRUE, TRUE, 1L, 11,
                   paste0("usage=maintien_incapacite;identifiant=maintien_hausse_b5e;positions=",
                          "62:32,63:19,63:32,64:19,64:32,65:19,65:26,65:32,66:19,66:26,66:32")))
verifier("loi sans hausse (plan de I3) : aucune ligne hausse_loi_maintien, origine sans transitions_croissantes",
         !any(r_ij$indicateurs$regle == "hausse_loi_maintien") && is.null(tb_ij$maintien_incapacite$origine$transitions_croissantes))

section("contrôle passage <= maintien appelé à l'orchestration (#390 ; spécification de B5e, § 4.3 à § 4.6 ; QB5e-3 (a), M1293)")
# Plan de test (§ 4.6, critère 2) : la méthode passage_pondere n'existe qu'à partir de #391 (rang 4) ;
# METHODES_PART est remplacée, le temps d'un appel, par la méthode du poste des indemnités
# journalières, qui devient ainsi lecteur de la part (usage passage_invalidite exigé). Lois fictives
# (AUCUNE VALEUR DE L'ANC, M1181) : passage_fictif_b5 et sa variante fautive (cellule (40, 10)).
avec_part <- function(expr) {
  sauvee <- ns$METHODES_PART
  utils::assignInNamespace("METHODES_PART", "vap_indemnites_journalieres", "provie")
  on.exit(utils::assignInNamespace("METHODES_PART", sauvee, "provie"))
  expr
}
# appels de controle_passage_maintien() pendant `expr` (trace()) : « garantie/usage/usage de part/poste »
appels_controle <- function(expr) {
  assign(".appels_390", character(0), envir = .GlobalEnv)
  suppressMessages(trace("controle_passage_maintien", where = ns, print = FALSE, tracer = quote(
    assign(".appels_390", c(get(".appels_390", envir = .GlobalEnv), paste(garantie, usage_maintien, usage_passage, poste, sep = "/")),
           envir = .GlobalEnv))))
  on.exit({ suppressMessages(untrace("controle_passage_maintien", where = ns)); rm(".appels_390", envir = .GlobalEnv) })
  valeur <- tryCatch(expr, refus_provie = function(e) e)
  list(appels = get(".appels_390", envir = .GlobalEnv), valeur = valeur)
}
t_pas <- ns$construire_table(b5_passage_fictif(), "anc_600_4", "passage_fictif_b5", "fictive", PROVENANCE_LOIS_B5)
t_pas_f <- ns$construire_table(b5_passage_fictif(TRUE), "anc_600_4", "passage_fautif_b5", "fictive", PROVENANCE_LOIS_B5)
plan_part <- function(t, p = p_ij, convention = "cohorte_originelle_maintien") {
  p$tables$passage_invalidite <- c(list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = "fictive",
                                        hors_axes = "refus"), if (!is.null(convention)) list(convention_cohorte = convention))
  p
}
calc_part <- function(t, p = plan_part(t), tb = tb_ij) {
  tb$passage_invalidite <- t
  appels_controle(avec_part(sans_attente(calculer_provisions(b5, p, par_identifiant(tb)))))
}
a_sans <- appels_controle(calc_ij())
verifier_egal("§ 4.6, critère 2 : plan sans usage de part (plan de I3) : aucun appel ; plan de I3 déclarant la table de passage sans méthode de METHODES_PART : entrée admise sans convention_cohorte (non exigée), aucun appel, provisions, dossiers et indicateurs identiques",
              list(a_sans$appels, { a <- appels_controle(sans_attente(calculer_provisions(b5, plan_part(t_pas, convention = NULL), par_identifiant(c(tb_ij, list(t_pas))))))
                                    list(a$appels, identical(a$valeur$provisions, r_ij$provisions), identical(a$valeur$dossiers, r_ij$dossiers),
                                         identical(a$valeur$indicateurs, r_ij$indicateurs)) }),
              list(character(0), list(character(0), TRUE, TRUE, TRUE)))
a_ok <- calc_part(t_pas)
verifier_egal("§ 4.6, critère 2 : plan de test lecteur de la part, loi de passage cohérente : un appel (incapacite, maintien_incapacite, passage_invalidite, poste lecteur), aucune ligne ; provisions, dossiers, échéanciers et indicateurs identiques au plan de I3 (signalement seul) ; fiche : convention_cohorte au plan, table de passage aux paramètres retenus",
              list(a_ok$appels, identical(a_ok$valeur$provisions, r_ij$provisions), identical(a_ok$valeur$dossiers, r_ij$dossiers),
                   identical(a_ok$valeur$echeanciers, r_ij$echeanciers), identical(a_ok$valeur$indicateurs, r_ij$indicateurs),
                   a_ok$valeur$fiche$plan$tables$passage_invalidite$convention_cohorte,
                   a_ok$valeur$fiche$parametres_retenus$tables[, c("usage", "identifiant", "format_natif")]),
              list("incapacite/maintien_incapacite/passage_invalidite/indemnites_journalieres_en_cours", TRUE, TRUE, TRUE, TRUE,
                   "cohorte_originelle_maintien",
                   data.frame(usage = c("maintien_incapacite", "passage_invalidite", "serie_tme"),
                              identifiant = c("maintien_fictif_b5", "passage_fictif_b5", "tme_fictive_b4"),
                              format_natif = c("anc_600_3", "anc_600_4", "serie_tme_mensuelle"), stringsAsFactors = FALSE)))
a_f <- calc_part(t_pas_f)
verifier_egal("§ 4.4 : loi de passage fautive (40, 10) : un appel, une ligne coherence_passage_maintien sous le poste lecteur, avant ses indicateurs ; provisions et dossiers identiques (ni refus ni arrêt, statut inchangé)",
              list(length(a_f$appels), lapply(as.list(a_f$valeur$indicateurs[1L, ]), unname),
                   identical(sans_premiere_ij(a_f$valeur$indicateurs), r_ij$indicateurs),
                   identical(a_f$valeur$provisions, r_ij$provisions), identical(a_f$valeur$dossiers, r_ij$dossiers)),
              list(1L, list(regle = "coherence_passage_maintien", poste = "indemnites_journalieres_en_cours", garantie = "incapacite",
                            valeur_regle = 0.01842, valeur_retenue = 0.01892, depassement = TRUE,
                            detail = paste0("usage_maintien=maintien_incapacite;identifiant=maintien_fictif_b5;usage_passage=passage_invalidite;",
                                            "identifiant=passage_fautif_b5;age=40;mois=10")),
                   TRUE, TRUE, TRUE),
              tolerance = 1e-12)
# hausse_loi_maintien et contrôle sous le même poste : hausse (40, 2) lue hors domaine, la cellule
# fautive (40, 10) devient non comparée (cause apres_hors_domaine, spécification de B5e, § 3.2)
tb_h2 <- tb_ij
tb_h2$maintien_incapacite <- ns$construire_table(hausser_ij(b5_maintien_fictif(), 40L, 2L), "anc_600_3", "maintien_hausse_b5e",
                                                 "fictive", PROVENANCE_LOIS_B5)
p_h2 <- plan_part(t_pas_f, b5_plan_ij("regle", "tous", tb_h2))
a_h2 <- calc_part(t_pas_f, p_h2, tb_h2)
verifier_egal("§ 4.4 : ligne hausse_loi_maintien puis lignes du contrôle, sous le même poste, avant ses indicateurs : hausse (40, 2), puis un point non comparé de cause apres_hors_domaine (âge 40, mois 3 à 35 : 33 points) ; un appel",
              list(length(a_h2$appels), a_h2$valeur$indicateurs$regle[1:3], a_h2$valeur$indicateurs$valeur_retenue[2L],
                   a_h2$valeur$indicateurs$detail[2L]),
              list(1L, c("hausse_loi_maintien", "coherence_passage_maintien_non_comparee", "ANC_143_12"), 33,
                   paste0("usage_maintien=maintien_incapacite;identifiant=maintien_hausse_b5e;usage_passage=passage_invalidite;",
                          "identifiant=passage_fautif_b5;apres_hors_domaine=40-40")))
t_an <- t_pas
t_an$pas <- "an"
verifier_egal("§ 4.5 et § 4.6, critère 3 : plan lecteur de la part : convention_cohorte absente : plan_incomplet ; hors liste : plan_invalide ; table de passage absente : plan_incomplet ; table de passage au pas an : plan_invalide (pas de la transition qui porte la part, mois) ; convention_cohorte sous un usage qui n'est pas de part : plan_invalide (entrée inconnue) ; aucun appel",
              lapply(list(calc_part(t_pas, plan_part(t_pas, convention = NULL)),
                          calc_part(t_pas, plan_part(t_pas, convention = "effectif_commun")),
                          calc_part(t_pas, p_ij),
                          calc_part(t_an, plan_part(t_pas)),
                          calc_part(t_pas, { p <- plan_part(t_pas); p$tables$maintien_incapacite$convention_cohorte <- "cohorte_originelle_maintien"; p })),
                     function(a) list(a$appels, a$valeur$motif, conditionMessage(a$valeur))),
              list(list(character(0), "plan_incomplet",
                        "plan : entr\u00e9e exig\u00e9e absente : tables$passage_invalidite$convention_cohorte (aucune valeur par d\u00e9faut)"),
                   list(character(0), "plan_invalide",
                        paste0("plan : tables$passage_invalidite$convention_cohorte : valeur \u00ab effectif_commun \u00bb hors de la liste ",
                               "ferm\u00e9e (cohorte_originelle_maintien)")),
                   list(character(0), "plan_incomplet",
                        "plan : entr\u00e9e exig\u00e9e absente : tables$passage_invalidite (aucune valeur par d\u00e9faut)"),
                   list(character(0), "plan_invalide",
                        "plan : tables$passage_invalidite : la table passage_fictif_b5 est au pas an ; pas de l'usage : mois"),
                   list(character(0), "plan_invalide",
                        "plan : tables$maintien_incapacite$convention_cohorte : entr\u00e9e inconnue du sch\u00e9ma")))
# appel direct : deux référentiels, deux garanties ; une fois par couple (garantie, usage de part),
# sous le premier poste lecteur (comptes_sociaux) ; garantie sans lecteur de la part : aucun appel
cp_390 <- list(perimetre = list(garanties = c("invalidite", "incapacite"), referentiels = c("comptes_sociaux", "solvabilite_2")),
               postes = list(invalidite = list(rentes_en_service = list(methode = "vap_rente"),
                                               arrerages_echus = list(methode = "termes_echus_non_payes"),
                                               rentes_a_constituer = list(methode = "vap_rente_reconstituee")),
                             incapacite = list(indemnites_journalieres_en_cours = list(methode = "vap_indemnites_journalieres"))))
pp_390 <- ns$.postes_plan(cp_390, cat_sans)
tables_390 <- list(maintien_incapacite = tb_ij$maintien_incapacite, maintien_invalidite = tb_ij$maintien_incapacite,
                   passage_invalidite = t_pas_f)
d_390 <- appels_controle(avec_part(ns$.indicateurs_passage_maintien(tables_390, pp_390, cp_390, cat_sans)))
verifier_egal("§ 4.4 : deux référentiels, deux garanties : un appel (incapacite), lignes sous la ligne comptes_sociaux du poste lecteur (rang 7 de postes_plan, après les trois postes de invalidite sous deux référentiels, rentes_a_constituer compris depuis le rang 3b de B5f) seule ; sans METHODES_PART lue : aucun appel, liste de NULL ; usage de part non résolu : aucun appel",
              list(d_390$appels, which(!vapply(d_390$valeur, is.null, NA)), d_390$valeur[[7L]]$poste,
                   { a <- appels_controle(ns$.indicateurs_passage_maintien(tables_390, pp_390, cp_390, cat_sans))
                     list(a$appels, length(a$valeur), all(vapply(a$valeur, is.null, NA))) },
                   appels_controle(avec_part(ns$.indicateurs_passage_maintien(tables_390[1:2], pp_390, cp_390, cat_sans)))$appels),
              list("incapacite/maintien_incapacite/passage_invalidite/indemnites_journalieres_en_cours", 7L,
                   "indemnites_journalieres_en_cours", list(character(0), 8L, TRUE), character(0)))
verifier_egal("METHODES_PART rétablie après le plan de test", ns$METHODES_PART, c("passage_pondere", "maintien_deces_decompose"))

section("provision d'invalidité en attente : méthode passage_pondere, rang 4a (#391 ; spécification de B5e, § 5.3 à § 5.13, § 5.19, critère 2)")
# Rang 4a : tests écrits avant la ligne du poste dans postes.csv, sur une copie du catalogue qui la
# portait ; depuis le rang 4b (§ 5.3), le catalogue du package porte la ligne
# (incapacite,invalidite_en_attente,engagement,dossiers,,,psap_arret_travail,TRUE,passage_pondere,)
# et ses lectures (celles du poste des indemnités, plus garanties_souscrites.date_fin et
# parametres.categorie_invalidite de la garantie liée) : avec_attente() ne fait plus que rendre un
# refus comme valeur. Lois fictives (AUCUNE VALEUR DE L'ANC, M1181) : maintien_fictif_b5,
# passage_fictif_b5 (contrôle passage <= maintien : 0 ligne), maintien_invalidite_fictif_b5b. Bases :
# construite-arret-01 réduite à SI5 (CT2, sans invalidite), SI10 (61 ans à l'arrêt), SI11 (67 ans),
# SI17 et SI17B (D08 sous regle), et ses variantes ; la base construite-attente-01 et le couple I6 :
# tests/unitaires/base_construite_attente.R.
cat_att <- catalogue_garanties()
avec_attente <- function(expr) tryCatch(expr, refus_provie = function(e) e)
t_pas_att <- ns$construire_table(b5_passage_fictif(), "anc_600_4", "passage_fictif_b5", "fictive", PROVENANCE_LOIS_B5)
t_inv_att <- b5b_tables_invalidite("construite-invalidite-01")$maintien_invalidite
entree_att <- function(t) list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = "fictive", hors_axes = "refus")
# plan de I3 étendu du poste (valeurs du § 5.12, colonne I3) ; `ehd`, `pss` : entree_hors_domaine,
# part_securite_sociale_invalidite (NULL : absente)
plan_att <- function(p = p_ij, ehd = "survie_certaine", pss = NULL, taux = 0.025) {
  p$tables$passage_invalidite <- c(entree_att(t_pas_att), list(convention_cohorte = "cohorte_originelle_maintien"))
  p$tables$maintien_invalidite <- entree_att(t_inv_att)
  p$taux$incapacite$invalidite_en_attente <- list(comptes_sociaux = taux)
  p$frais$incapacite$invalidite_en_attente <- list(comptes_sociaux = list(taux_chargement_gestion = 0.01))
  p$revalorisation$rentes$invalidite <- list(regle = "palier_1er_janvier", contrat_en_cours = list(taux_futur = 0.01),
                                             contrat_resilie = list(taux_futur = 0.01))
  pa <- list(origine_survie = "arrete", date_passage_mois = "milieu_mois", part_passage_terme = 0.5,
             repartition_categories = list(cat1 = 0.3, cat2 = 0.65, cat3 = 0.05))
  if (!is.null(ehd)) pa$entree_hors_domaine <- ehd
  if (!is.null(pss)) pa$part_securite_sociale_invalidite <- pss
  p$postes$incapacite$invalidite_en_attente <- list(methode = "passage_pondere", parametres = pa)
  p
}
tb_att <- par_identifiant(c(tb_ij, list(t_pas_att, t_inv_att)))
calc_att <- function(b, p = plan_att(), tb = tb_att) avec_attente(calculer_provisions(b, p, tb))
# base réduite aux sinistres `sin` (dossiers, événements, prestations de ces sinistres)
reduire_att <- function(b, sin) {
  b$sinistres <- b$sinistres[b$sinistres$id_sinistre %in% sin, , drop = FALSE]
  b$dossiers <- b$dossiers[b$dossiers$id_sinistre %in% sin, , drop = FALSE]
  b$evenements <- b$evenements[b$evenements$id_sinistre %in% sin, , drop = FALSE]
  b$prestations <- b$prestations[b$prestations$id_dossier %in% b$dossiers$id_dossier, , drop = FALSE]
  b
}
b_att <- reduire_att(b5, c("SI5", "SI10", "SI11", "SI17", "SI17B"))
gs2_att <- function(b, parametre = NULL, valeur = NULL, regle = NULL) {
  if (!is.null(parametre)) b$parametres$valeur[b$parametres$id_garantie_souscrite == "GS2" & b$parametres$parametre == parametre] <- valeur
  if (!is.null(regle)) b$garanties_souscrites$regle_complement[b$garanties_souscrites$id_garantie_souscrite == "GS2"] <- regle
  b
}
poste_att <- function(r, x = "provisions") r[[x]][r[[x]]$poste == "invalidite_en_attente", , drop = FALSE]
sans_att <- function(r, x) { y <- r[[x]][r[[x]]$poste != "invalidite_en_attente", , drop = FALSE]; rownames(y) <- NULL; y }

# --- fonctions de l'adaptateur, appel direct (valeurs écrites à la main) ---
g_att <- as.numeric(ns$ajouter_mois(rep(as.numeric(D("2025-05-16")), 37L), 0:36)) - 1
verifier_egal("§ 5.6, QB5e-7 (a) : dates de passage (entrée 2025-05-16, arrêté 2025-12-31, k = 7, t_7 = 2025-12-15, t_8 = 2026-01-15) : mois en cours sur [A, t_8], mois suivants sur [t_m, t_{m+1}] ; debut_mois, milieu_mois (début + plancher de la moitié), fin_mois",
              lapply(c("debut_mois", "milieu_mois", "fin_mois"), function(r) format(D(structure(ns$.dates_passage(g_att, as.numeric(A5), 7L, 7:9, r), class = "Date")))),
              list(c("2025-12-31", "2026-01-15", "2026-02-15"), c("2026-01-07", "2026-01-30", "2026-03-01"),
                   c("2026-01-15", "2026-02-15", "2026-03-15")))
gr_att <- as.numeric(D(c("2025-12-15", "2026-01-15")))
rho_att <- function(rep_a, p) {
  cv <- list(repartition_annee = rep_a, decompte_jours = "exact_exact")
  la <- ns$survie_effet(gr_att, as.numeric(A5), 1 - p, cv)
  ns$.part_apres_arrete(la, 1, p, ns$.pas_fraction(gr_att, as.numeric(A5), 1 - p, "test", cv)$s)
}
verifier_egal("§ 5.7 : rho_k (s = 16/31, p = 0,9) : uniforme, 1 - s = 15/31 ; force_constante, (p^s - p) / (1 - p) ; limite p = 1 : 1 - s sous les deux conventions ; s = 0 : 1 sans lire p",
              list(rho_att("uniforme", 0.9), rho_att("force_constante", 0.9), rho_att("uniforme", 1), rho_att("force_constante", 1),
                   ns$.part_apres_arrete(0.5, 0.5, NA_real_, 0)),
              list(15 / 31, (0.9^(16 / 31) - 0.9) / 0.1, 15 / 31, 15 / 31, 1), tolerance = 1e-14)
verifier_egal("§ 5.7 : poids : mois en cours phi rho / L(A), mois suivants phi / L(A), terme pi_T L(T) / L(A) ; sans terme dû, pas de poids du terme",
              list(ns$.poids_passage(c(0.01, 0.02, 0.03), 7:9, 7L, 0.5, 0.5, TRUE, 0.5, 0.1),
                   ns$.poids_passage(c(0.01, 0.02), 7:8, 7L, 0.5, 0.5, FALSE, 0.5, NA_real_)),
              list(c(0.01, 0.04, 0.06, 0.1), c(0.01, 0.04)), tolerance = 1e-15)
q_att <- 1 - as.vector(ns$probabilite(tb_ij$maintien_incapacite, age = rep(40, 36), anciennete = 0:35, hors_axes = "refus"))
cv_att <- list(repartition_annee = "uniforme", decompte_jours = "exact_exact")
ks_att <- ns$.pas_fraction(g_att, as.numeric(A5), q_att, "test", cv_att)
la_att <- ns$survie_effet(g_att, as.numeric(A5), q_att, cv_att)
w_att <- ns$.poids_passage(as.vector(ns$probabilite(t_pas_att, age = rep(40, 29), anciennete = 7:35, hors_axes = "refus")), 7:35, 7L,
                           ns$.part_apres_arrete(la_att, prod(1 - q_att[1:7]), 1 - q_att[8], ks_att$s), la_att, TRUE, 1, prod(1 - q_att))
verifier_egal("§ 5.7 : somme des poids <= 1 sous une loi cohérente (maintien_fictif_b5, passage_fictif_b5 : contrôle passage <= maintien sans ligne), 40 ans, entrée 2025-05-16, pi_T = 1 (borne haute) : k = 7, 30 poids, somme 0,261582810703275",
              list(nrow(ns$controle_passage_maintien(tb_ij$maintien_incapacite, t_pas_att, "maintien_incapacite", "passage_invalidite",
                                                     "incapacite", "p")), ks_att$k - 1L, length(w_att), sum(w_att) <= 1, sum(w_att)),
              list(0L, 7L, 30L, TRUE, 0.261582810703275), tolerance = 1e-13)
verifier_egal("§ 5.6, § 5.13 : montant reconstitué au montant moyen, salaire_reference x somme des parts x taux_rente : 36 500 x (0,4 x 0,3 + 0,6 x 0,5) = 15 330",
              ns$.montant_rente_reconstitue(36500, c(0.3, 0.5), c(0.4, 0.6)), 15330, tolerance = 1e-9)
verifier_egal("garantie_liee_passage() (lien passage de liens.csv, § 5.3, § 5.5) : incapacite -> invalidite ; garantie sans lien : erreur interne",
              list(ns$garantie_liee_passage(catalogue_garanties(), "incapacite"),
                   tryCatch(ns$garantie_liee_passage(catalogue_garanties(), "deces"), error = function(e) conditionMessage(e))),
              list("invalidite", "erreur interne de provie : garantie_liee_passage() : un lien passage attendu au catalogue (deces)"))
v_att <- ns$vue_a_date(b5, A5, canon_ij(p_ij)$donnees, conv5)
i_att <- match(c("DI1", "DI5"), b5$dossiers$id_dossier)
s_att <- as.numeric(b5$sinistres$date_survenance[match(c("SI1", "SI5"), b5$sinistres$id_sinistre)])
gv_att <- ns$garantie_en_vigueur_dossiers(v_att, "invalidite", i_att, s_att, versions = TRUE)
verifier_egal("garantie_en_vigueur_dossiers(versions = TRUE) (§ 5.5, règle de D10d) : DI1 (CT1) : vrai, version GS2 ; DI5 (CT2, sans invalidite) : faux, aucune version ; sans l'argument : verdict seul, sans attribut, identique",
              list(as.vector(gv_att), attr(gv_att, "versions"),
                   identical(ns$garantie_en_vigueur_dossiers(v_att, "invalidite", i_att, s_att), c(TRUE, FALSE))),
              list(c(TRUE, FALSE), list("GS2", character(0)), TRUE))

# --- plan : schéma et exigences tirés de la méthode (§ 5.12, sans valeur par défaut) ---
refus_att <- function(f) { r <- avec_attente(canoniser_plan(f(plan_att()))); if (inherits(r, "refus_provie")) list(r$motif, conditionMessage(r)) else "admis" }
verifier_egal("§ 5.12 : entrées exigées sans défaut (date_passage_mois, part_passage_terme, repartition_categories et chacune de ses catégories, tables$maintien_invalidite de la garantie liée, revalorisation$rentes$invalidite hors périmètre, taux et frais du poste) : plan_incomplet",
              lapply(list(function(p) { p$postes$incapacite$invalidite_en_attente$parametres$date_passage_mois <- NULL; p },
                          function(p) { p$postes$incapacite$invalidite_en_attente$parametres$part_passage_terme <- NULL; p },
                          function(p) { p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories <- NULL; p },
                          function(p) { p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories$cat3 <- NULL
                                        p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories$cat2 <- 0.7; p },
                          function(p) { p$tables$maintien_invalidite <- NULL; p },
                          function(p) { p$revalorisation$rentes$invalidite <- NULL; p },
                          function(p) { p$taux$incapacite$invalidite_en_attente <- NULL; p },
                          function(p) { p$frais$incapacite$invalidite_en_attente <- NULL; p }),
                     function(f) refus_att(f)[[1L]]),
              as.list(rep("plan_incomplet", 8L)))
verifier_egal("§ 5.12 : valeurs hors des listes ou des domaines : plan_invalide (somme des parts différente de 1, catégorie inconnue, part hors de [0 ; 1], date_passage_mois et entree_hors_domaine hors liste, taux_tarif, chargement PSAP du poste) ; entree_hors_domaine et part_securite_sociale_invalidite admises absentes",
              c(lapply(list(function(p) { p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories$cat3 <- 0.1; p },
                            function(p) { p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories$cat4 <- 0; p },
                            function(p) { p$postes$incapacite$invalidite_en_attente$parametres$part_passage_terme <- 1.5; p },
                            function(p) { p$postes$incapacite$invalidite_en_attente$parametres$date_passage_mois <- "quinzaine"; p },
                            function(p) { p$postes$incapacite$invalidite_en_attente$parametres$entree_hors_domaine <- "valeur_nulle"; p },
                            function(p) { p$taux$incapacite$invalidite_en_attente$comptes_sociaux <- "taux_tarif"; p },
                            function(p) { p$frais$incapacite$invalidite_en_attente$comptes_sociaux$taux_chargement_psap <- 0.01; p }),
                       function(f) refus_att(f)[[1L]]),
                list(refus_att(function(p) plan_att(p_ij, ehd = NULL)))),
              c(as.list(rep("plan_invalide", 7L)), list("admis")))
verifier_egal("§ 5.12 : message de la somme des parts ; canonisation : clés de repartition_categories triées",
              list(refus_att(function(p) { p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories$cat3 <- 0.1; p })[[2L]],
                   names(avec_attente(canoniser_plan({ p <- plan_att()
                     p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories <- list(cat3 = 0.05, cat1 = 0.3, cat2 = 0.65)
                     p }))$postes$incapacite$invalidite_en_attente$parametres$repartition_categories)),
              list("plan : postes$incapacite$invalidite_en_attente$parametres$repartition_categories : somme des parts 1.05 ; 1 attendu \u00e0 1e-12 pr\u00e8s",
                   c("cat1", "cat2", "cat3")))

# --- poste sur la base réduite ---
r_att <- calc_att(b_att)
r_ij_att <- calc_ij(b_att)
d_att <- poste_att(r_att, "dossiers")
i_att <- poste_att(r_att, "indicateurs")
verifier_egal("§ 5.4 à § 5.11 : base réduite (SI5, SI10, SI11, SI17, SI17B) : unités DI10, DI11, DI17B (DI5 hors population) ; statut jugement_expert ; DI11 (67 ans) : 0, aucune rente fictive construite ni ligne d'échéancier (aucun terme dû, lois non lues) ; DI17B : D08 (survenance du sinistre initial) ; montants mesurés",
              list(poste_att(r_att)$montant, poste_att(r_att)$nombre_dossiers, poste_att(r_att)$statut_resultat, d_att$id_dossier,
                   d_att$montant[-2L], d_att$statut_resultat, d_att$hypotheses_defaut, sum(poste_att(r_att, "echeanciers")$cle == "DI11")),
              list(14878.708071071396, 3L, "jugement_expert", c("DI10", "DI11", "DI17B"), c(118.52162392452215, 14760.186447146874), rep("jugement_expert", 3L),
                   c("", "", "D08"), 0L), tolerance = 1e-10)
# zéro exact par construction (somme vide : aucun terme dû, aucune ligne d'échéancier)
verifier_egal("§ 5.4 à § 5.11 : base réduite : montant de DI11 nul exact", d_att$montant[2L], 0)
verifier_egal("§ 5.4 : poste des indemnités inchangé par le poste nouveau (provisions, dossiers, échéanciers et indicateurs du poste identiques au plan sans le poste) ; total = indemnités + attente",
              list(identical(sans_att(r_att, "dossiers"), r_ij_att$dossiers), identical(sans_att(r_att, "echeanciers"), r_ij_att$echeanciers),
                   identical(r_att$provisions[r_att$provisions$poste == "indemnites_journalieres_en_cours", ],
                             r_ij_att$provisions[r_ij_att$provisions$poste == "indemnites_journalieres_en_cours", ])),
              list(TRUE, TRUE, TRUE))
# zero_compense : total (environ 50 109) moins la somme flottante des deux postes (environ 35 231 et 14 879)
verifier_egal("§ 5.4 : total = indemnités + attente (zéro de compensation)",
              r_att$provisions$montant[r_att$provisions$poste == "total"] -
                sum(r_att$provisions$montant[r_att$provisions$poste != "total"]), 0, tolerance = 1e-9)
verifier_egal("§ 5.11 : indicateurs du poste, dans l'ordre : ANC_143_12, borne_loi_maintien (GS2, 62), garantie_liee_absente (DI5), entree_hors_domaine_maintien (DI10, 61 ans : mois 4 à 8 sous survie_certaine ; mois 9 et suivants et terme : passage après 62 ans, sans terme dû, non construits)",
              list(i_att$regle, i_att$detail[-1L]),
              list(c("ANC_143_12", "borne_loi_maintien", "garantie_liee_absente", rep("entree_hors_domaine_maintien", 5L)),
                   c("usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=GS2",
                     "id_dossier=DI5;lien=passage",
                     paste0("id_dossier=DI10;mois=", 4:8, ";age_entree=61;hypothese=survie_certaine"))))
r_arr <- calc_att(b_att, plan_att(ehd = "arret"))
r_abs <- calc_att(b_att, plan_att(ehd = NULL))
verifier_egal("§ 5.9, point 5, QB5e-6 (b) : entree_hors_domaine = arret : poste arrêté hors_domaine (DI10), lignes ANC_143_12 et borne_loi_maintien rendues ; absente : refus plan_incomplet qui nomme le chemin et le dossier",
              list(poste_att(r_arr)$statut_calcul, poste_att(r_arr)$motif_arret, poste_att(r_arr, "indicateurs")$regle,
                   r_abs$motif, conditionMessage(r_abs)),
              list("arrete", "hors_domaine", c("ANC_143_12", "borne_loi_maintien"), "plan_incomplet",
                   paste0("plan : entr\u00e9e exig\u00e9e absente : postes$incapacite$invalidite_en_attente$parametres$entree_hors_domaine ",
                          "(rente fictive d'entr\u00e9e hors du domaine de la loi de la garantie li\u00e9e, dossier DI10)")))
b_ct3 <- gs2_att(b_att, "age_fin_service", 65)
r_ct3 <- lapply(c("survie_certaine", "arret"), function(x) calc_att(b_ct3, plan_att(ehd = x)))
verifier_egal("M1299 (Q0.1.1-2 (a)) : garantie liée d'age_fin_service 65 > borne 62 : ligne borne_loi_maintien (valeur_regle 62, valeur_retenue 65, depassement TRUE) et arrêt hors_domaine sous survie_certaine comme sous arret (cellules lues au-delà de l'entrée)",
              lapply(r_ct3, function(r) { x <- poste_att(r, "indicateurs"); x <- x[x$regle == "borne_loi_maintien", ]
                list(poste_att(r)$statut_calcul, poste_att(r)$motif_arret, x$valeur_regle, x$valeur_retenue, x$depassement) }),
              rep(list(list("arrete", "hors_domaine", 62, 65, TRUE)), 2L))
b_ss <- gs2_att(b_att, regle = "deduction_securite_sociale")
r_ss0 <- calc_att(b_ss)
r_ss <- calc_att(b_ss, plan_att(pss = 0.3))
verifier_egal("§ 5.6 : version liée sous deduction_securite_sociale : part_securite_sociale_invalidite absente : refus plan_incomplet ; 0,3 : montant diminué de 0,3 x 36 500 = 10 950 sur 16 060 (36 500 x (0,3 x 0,3 + 0,65 x 0,5 + 0,05 x 0,5)), poste au rapport 5 110 / 16 060 (linéarité), jugement_expert",
              list(r_ss0$motif, conditionMessage(r_ss0), poste_att(r_ss)$montant / poste_att(r_att)$montant, poste_att(r_ss)$statut_resultat),
              list("plan_incomplet",
                   paste0("plan : entr\u00e9e exig\u00e9e absente : postes$incapacite$invalidite_en_attente$parametres$part_securite_sociale_invalidite ",
                          "(garantie li\u00e9e sous deduction_securite_sociale, dossier DI10)"),
                   5110 / 16060, "jugement_expert"), tolerance = 1e-12)
r_cat3 <- calc_att(b_att, { p <- plan_att(); p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories <- list(cat1 = 0.3, cat2 = 0.65, cat3 = 0.05); p })
b_nocat3 <- b_att
b_nocat3$parametres <- b_nocat3$parametres[!(b_nocat3$parametres$id_garantie_souscrite == "GS2" & b_nocat3$parametres$categorie_invalidite %in% "cat3"), ]
r_nocat3 <- lapply(list(list(cat1 = 0.3, cat2 = 0.65, cat3 = 0.05), list(cat1 = 0.35, cat2 = 0.65, cat3 = 0)), function(rc) {
  p <- plan_att(); p$postes$incapacite$invalidite_en_attente$parametres$repartition_categories <- rc; calc_att(b_nocat3, p) })
verifier_egal("§ 5.6 : taux_rente d'une catégorie de part positive absent : parametre_non_determine (DI10) ; de part nulle : non lu, poste calculé",
              list(poste_att(r_nocat3[[1L]])$statut_calcul, poste_att(r_nocat3[[1L]])$motif_arret, poste_att(r_nocat3[[2L]])$statut_calcul),
              list("arrete", "parametre_non_determine", "calcule"))
# --- décisions du mainteneur et avis d'actuary du 17/12/2026 sur les questions Q2 à Q8 du rang 4a
# (un test par point ; Q7, mois=36 du terme, et Q8, rang des refus R1, conformes, non retestés ici) ---
# Q-255 (a) : SI11 (assuré né le 1975-02-02 : rentes dues) réentré à la date `d` (survenance,
# déclaration, entrée) ; terme T = 36 mois
b_q2 <- function(d) {
  b <- reduire_att(b_att, "SI11")
  b$assures$date_naissance[b$assures$id_assure == "AS11"] <- D("1975-02-02")
  b$sinistres$date_survenance <- D(d)
  b$sinistres$date_declaration <- D(d) + 4
  b$sinistres$date_instruction <- D(d) + 5
  b$sinistres$date_saisie <- D(d) + 5
  b$dossiers$date_ouverture <- D(d) + 6
  k <- b$evenements$type_evenement == "entree_incapacite"
  b$evenements$date_effet[k] <- D(d)
  b$evenements$date_saisie[k] <- D(d) + 6
  b
}
r_q2 <- lapply(c("2022-12-31", "2023-01-01", "2023-01-02"), function(d) calc_att(b_q2(d)))
verifier_egal("Q-255 (a) (Q2) : A > t_T (entrée 2022-12-31, t_36 = 2025-12-30) : arrêt hors_axes, DI11 ; A = t_T (entrée 2023-01-01) : rente du terme seule, poste calculé ; entrée 2023-01-02 (k = 35, s proche de 1) : calculé ; montants mesurés",
              list(poste_att(r_q2[[1L]])$statut_calcul, poste_att(r_q2[[1L]])$motif_arret,
                   ns$lire_liste(charToRaw(r_q2[[1L]]$fiche$parametres_retenus$postes$parametres[
                     r_q2[[1L]]$fiche$parametres_retenus$postes$poste == "invalidite_en_attente"]))$identifiant_arret,
                   poste_att(r_q2[[2L]])$statut_calcul, poste_att(r_q2[[2L]])$montant, poste_att(r_q2[[3L]])$montant),
              list("arrete", "hors_axes", "DI11", "calcule", 45444.284883925757, 44911.20586840398), tolerance = 1e-10)
r_q3 <- lapply(c(0.4, 1), function(x) calc_att(b_ss, plan_att(pss = x)))
verifier_egal("Q3 (avis d'actuary) : déduction par catégorie, au plus tôt 0 par catégorie : part 0,4 : 36 500 x (0,3 x 0 + 0,65 x 0,1 + 0,05 x 0,1) = 2 555 sur 16 060 (et non 16 060 - 14 600) ; part 1 : poste nul",
              poste_att(r_q3[[1L]])$montant / poste_att(r_att)$montant, 2555 / 16060, tolerance = 1e-12)
# zéro exact par construction (flux écrêtés à 0 par pmax() : la déduction atteint ou dépasse le taux de chaque catégorie)
verifier_egal("Q3 (avis d'actuary) : part 1 : poste nul exact", poste_att(r_q3[[2L]])$montant, 0)
verifier_egal("Q3 : .montant_rente_reconstitue() avec déduction : 36 500 x (0,4 x max(0, 0,3 - 0,4) + 0,6 x (0,5 - 0,4)) = 2 190",
              ns$.montant_rente_reconstitue(36500, c(0.3, 0.5), c(0.4, 0.6), 0.4), 2190, tolerance = 1e-9)
r_q4 <- calc_att(gs2_att(b_att, "age_fin_service", 62.5))
verifier_egal("Q-256 (a) (Q4) : age_fin_service de la version liée GS2 à 62,5, refusé en portée ligne (lignes des versions candidates lues par l'arrêt par unité) : poste arrêté au motif du refus (hors_domaine) ; aucune ligne borne_loi_maintien pour GS2 (valeur refusée)",
              list(poste_att(r_q4)$statut_calcul, poste_att(r_q4)$motif_arret, poste_att(r_q4, "indicateurs")$regle),
              list("arrete", "hors_domaine", "ANC_143_12"))
b_q5 <- b_att
b_q5$sinistres <- rbind(b_q5$sinistres, transform(b5$sinistres[b5$sinistres$id_sinistre == "SI18D", ], id_sinistre = "SI10D", id_assure = "AS10",
                                                  date_survenance = D("2025-12-20"), date_declaration = D("2025-12-22"),
                                                  date_instruction = D("2025-12-23"), date_saisie = D("2025-12-23")))
r_q5 <- calc_att(b_q5, plan_att(hyp_ij(p_ij, "D07a", "regle")))
d_q5 <- poste_att(r_q5, "dossiers")
verifier_egal("Q-257 (a) : D07a sous regle : décès de AS10 connu le 2025-12-20 (au plus l'arrêté) : DI10 à 0, aucune ligne d'échéancier, code D07a, jugement_expert ; DI17B inchangée",
              list(d_q5$hypotheses_defaut[d_q5$id_dossier == "DI10"],
                   d_q5$statut_resultat[d_q5$id_dossier == "DI10"], sum(poste_att(r_q5, "echeanciers")$cle == "DI10"),
                   d_q5$montant[d_q5$id_dossier == "DI17B"]),
              list("D07a", "jugement_expert", 0L, 14760.186447146874), tolerance = 1e-10)
# zéro exact par construction (somme vide : aucune ligne d'échéancier)
verifier_egal("Q-257 (a) : D07a sous regle : montant de DI10 nul exact", d_q5$montant[d_q5$id_dossier == "DI10"], 0)
verifier_egal("Q5 (conforme) : D08 sous regle lu par le poste, S3 comprise (DI17B : ancienneté depuis la survenance du sinistre initial SI17, code D08), date d'entrée restituée celle rattachée",
              list(d_att$hypotheses_defaut[d_att$id_dossier == "DI17B"], format(d_att$date_entree_etat[d_att$id_dossier == "DI17B"])),
              list("D08", "2025-01-05"))
b_q6 <- b_att
b_q6$prestations$montant <- as.character(b_q6$prestations$montant)
r_q6 <- calc_att(b_q6)
verifier_egal("Q6 (lettre de B5b, § 2.5) : poste arrêté par le bilan (prestations.montant de type incompatible) : version liée établie avant l'arrêt, ligne borne_loi_maintien de GS2 rendue",
              list(poste_att(r_q6)$statut_calcul, poste_att(r_q6, "indicateurs")$regle, poste_att(r_q6, "indicateurs")$detail[2L]),
              list("arrete", c("ANC_143_12", "borne_loi_maintien"),
                   "usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=GS2"))

# --- reprise après l'audit léger du rang 4a (constats C1, C2 ; lecture d'actuary Q-A ; Q6) ---
# C2 : unité sans naissance sous D03a regle (age_entree_d03a absent du poste des indemnités) et date
# de décès non déterminée sous D07a regle (second décès de AS10 de survenance refusée, D02c) : l'arrêt
# de D07a précède l'attente de D03a, comme au poste des indemnités (§ 5.11 : arrêts avant les refus
# de lecture différés)
b_c2 <- b_q5
b_c2$sinistres <- rbind(b_c2$sinistres, transform(b_c2$sinistres[b_c2$sinistres$id_sinistre == "SI10D", ], id_sinistre = "SI10E",
                                                  date_survenance = D("1800-01-01")))
b_c2$assures$date_naissance[b_c2$assures$id_assure == "AS10"] <- NA
r_c2 <- calc_att(b_c2, plan_att(hyp_ij(hyp_ij(p_ij, "D07a", "regle"), "D03a", "regle")))
verifier_egal("C2 : D03a regle sans age_entree_d03a et décès non déterminé sous D07a regle (DI10) : poste arrêté parametre_non_determine, DI10 (comme le poste des indemnités), et non refus de lecture R1 d'age_entree_d03a",
              list(class(r_c2)[1L], poste_att(r_c2)$statut_calcul, poste_att(r_c2)$motif_arret,
                   ns$lire_liste(charToRaw(r_c2$fiche$parametres_retenus$postes$parametres[
                     r_c2$fiche$parametres_retenus$postes$poste == "invalidite_en_attente"]))$identifiant_arret),
              list("resultat_provie", "arrete", "parametre_non_determine", "DI10"))
# Q-A (§ 5.9, point 1, lecture d'actuary) : une unité sans terme dû possible (fin au plus A + 1) vaut 0
# sans lecture ni arrêt, avant le bord A > t_T ; SI11 né le 1958-03-01 (62 ans le 2020-03-01) : entrée
# le 2022-12-31 (A > t_T) et le 2023-02-15 ; né le 1964-01-02 (62 ans le 2026-01-02 = A + 2), entrée
# le 2022-12-31 : fin au-delà de A + 1, bord A > t_T, arrêt hors_axes
b_qa <- function(d, naissance) { b <- b_q2(d); b$assures$date_naissance[b$assures$id_assure == "AS11"] <- D(naissance); b }
# N1 : borne exacte fin = A + 1 (SI11 né le 1964-01-01, 62 ans le 2026-01-01 = A + 1, entrée le 2022-12-31 :
# A > t_T) : calculé, 0 ; fixe le test `fin <= A + 1` contre `fin <= A`
r_qa <- lapply(list(c("2022-12-31", "1958-03-01"), c("2023-02-15", "1958-03-01"), c("2022-12-31", "1964-01-02"), c("2022-12-31", "1964-01-01")),
               function(x) poste_att(calc_att(b_qa(x[1L], x[2L]))))
verifier_egal("Q-A (§ 5.9, point 1) : fin au plus A + 1 : poste calculé, 0, entrées 2022-12-31 (A > t_T) et 2023-02-15 ; fin = A + 2 avec A > t_T : arrêt hors_axes ; fin = A + 1 exactement avec A > t_T : calculé, 0",
              lapply(r_qa, function(x) list(x$statut_calcul, x$montant, x$motif_arret)),
              list(list("calcule", 0, NA_character_), list("calcule", 0, NA_character_), list("arrete", NA_real_, "hors_axes"),
                   list("calcule", 0, NA_character_)))
# Q-B (§ 4.2 de B5b, erratum 0.1.4) : l'entrée contrat_individuel_termine n'est lue que d'une unité
# dont la fin (par l'âge de la version liée) dépasse A + 1 ; sous fin_contrat, la fin ramenée peut
# tomber à A + 1 ou avant : unité concernée, valorisée 0 (jugement_expert). Contrat individuel CT92
# (comme k1_368(), AS11, date_fin 2025-03-31), GS1X et GS2X copies de GS1 et GS2 ; DI11 y est
# rattaché. Aucune affiliation (une affiliation sous contrat individuel est refusée hors_domaine) :
# l'assiette n'est alors pas déterminée et le poste s'arrête avant la lecture de l'entrée
# (parametre_non_determine, R/engagement.R, branche non atteignable de bout en bout aujourd'hui,
# limite remontée au mainteneur, issue #391). Le test remplace .assiette_affiliation() le temps d'un
# appel : 36 500 pour CT92, l'original sinon.
b_qb <- function(naissance) {
  b <- b_qa("2024-01-15", naissance)
  ct <- b$contrats[b$contrats$id_contrat == "CT1", ]
  ct$id_contrat <- "CT92"
  ct$nature_contrat <- "individuel"
  ct$date_fin <- D("2025-03-31")
  ct$motif_fin <- "resiliation_adherent"
  ct$date_saisie_fin <- D("2025-04-01")
  ct$id_adherent <- NA
  ct$id_assure <- "AS11"
  b$contrats <- rbind(b$contrats, ct)
  gs <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite %in% c("GS1", "GS2"), ]
  pa <- b$parametres[b$parametres$id_garantie_souscrite %in% c("GS1", "GS2"), ]
  gs$id_garantie_souscrite <- paste0(gs$id_garantie_souscrite, "X")
  gs$id_contrat <- "CT92"
  gs$college <- "ensemble"
  pa$id_garantie_souscrite <- paste0(pa$id_garantie_souscrite, "X")
  b$garanties_souscrites <- rbind(b$garanties_souscrites, gs)
  b$parametres <- rbind(b$parametres, pa)
  b$dossiers$id_garantie_souscrite[b$dossiers$id_dossier == "DI11"] <- "GS1X"
  b
}
avec_assiette_ct92 <- function(expr) {
  sauvee <- ns$.assiette_affiliation
  remplacer <- function(f) { unlockBinding(".assiette_affiliation", ns); assign(".assiette_affiliation", f, envir = ns)
                             lockBinding(".assiette_affiliation", ns) }
  remplacer(function(vue, assure, contrat, college, survenance, poste) {
    r <- sauvee(vue, assure, contrat, college, survenance, poste)
    k <- contrat %in% "CT92"
    r$assiette[k] <- 36500
    r$arret[k] <- NA_character_
    r
  })
  on.exit(remplacer(sauvee))
  expr
}
r_qb <- function(naissance, h = NULL) avec_assiette_ct92(calc_att(b_qb(naissance), if (is.null(h)) plan_att() else cit_ij(plan_att(), h)))
cit_att <- function(r) poste_att(r, "indicateurs")[poste_att(r, "indicateurs")$regle == "contrat_individuel_termine", , drop = FALSE]
r_qb1 <- r_qb("1963-06-01")
r_qb2 <- r_qb("1963-06-01", "fin_contrat")
# fin = A + 1 : sous hypothèse absente, c'est le poste des indemnités (fin > début de sa tranche) qui refuse
# en premier, avant ce poste ; les hypothèses lues (maintien, fin_contrat) départagent donc le poste
r_qb3 <- lapply(c("maintien", "fin_contrat"), function(h) r_qb("1964-01-01", h))
r_qb4 <- r_qb("1964-01-02")
r_qb5 <- r_qb("1964-01-02", "fin_contrat")
verifier_egal("Q-B (cas 1 et 2) : né le 1963-06-01 (fin 2025-06-01 <= A + 1) sous contrat individuel terminé : unité non concernée, poste calculé à 0, sans refus R1 ni ligne contrat_individuel_termine du poste, hypothèse absente ou fin_contrat (résultat du poste identique)",
              list(lapply(list(r_qb1, r_qb2), function(r) list(class(r)[1L], poste_att(r)$statut_calcul, poste_att(r)$montant, nrow(cit_att(r)))),
                   identical(poste_att(r_qb2), poste_att(r_qb1))),
              list(rep(list(list("resultat_provie", "calcule", 0, 0L)), 2L), TRUE))
verifier_egal("Q-B (cas 3) : né le 1964-01-01 (fin = A + 1) : unité non concernée, poste calculé à 0, sans ligne contrat_individuel_termine du poste, sous maintien comme sous fin_contrat",
              lapply(r_qb3, function(r) list(class(r)[1L], poste_att(r)$statut_calcul, poste_att(r)$montant, nrow(cit_att(r)))),
              rep(list(list("resultat_provie", "calcule", 0, 0L)), 2L))
# cas 4 : appel direct du poste d'attente (calculer_engagement()), sans passer par celui des indemnités
# qui refuserait avant lui : le refus R1 vient bien de la lecture de l'entrée par ce poste
direct_qb <- function(naissance, h = NULL) {
  avec_attente(avec_assiette_ct92({
    cp <- canoniser_plan(if (is.null(h)) plan_att() else cit_ij(plan_att(), h))
    pp <- ns$.postes_plan(cp, cat_att)
    rt <- ns$resoudre_tables(ns$.tables_plan_eclatees(cp$tables), tb_att, ns$.usages_exiges(pp, cp, cat_att))
    v <- ns$vue_a_date(b_qb(naissance), cp$arrete, cp$donnees, cp$conventions, ns$.lecteurs_famille(pp, cat_att))
    ns$calculer_engagement(v, cp, rt$tables, cat_att, "incapacite", "invalidite_en_attente")
  }))
}
r_qb4d <- direct_qb("1964-01-02")
verifier_egal("Q-B (cas 4) : né le 1964-01-02 (fin = A + 2), hypothèse absente : le poste d'attente, appelé seul (calculer_engagement()), refuse R1 plan_incomplet en nommant conventions$contrat_individuel_termine et CT92 ; refus de bout en bout identique",
              list(class(r_qb4d)[1L], r_qb4d$motif, grepl("conventions$contrat_individuel_termine", conditionMessage(r_qb4d), fixed = TRUE),
                   grepl("CT92", conditionMessage(r_qb4d), fixed = TRUE), identical(conditionMessage(r_qb4), conditionMessage(r_qb4d))),
              list("refus_provie", "plan_incomplet", TRUE, TRUE, TRUE))
verifier_egal("Q-B (cas 5) : né le 1964-01-02 sous fin_contrat : fin ramenée au 2025-04-01 (au plus A + 1), unité concernée valorisée 0, jugement_expert, une ligne contrat_individuel_termine du poste (hypothese=fin_contrat)",
              list(class(r_qb5)[1L], poste_att(r_qb5)$statut_calcul, poste_att(r_qb5)$montant, poste_att(r_qb5, "dossiers")$statut_resultat,
                   cit_att(r_qb5)$detail),
              list("resultat_provie", "calcule", 0, "jugement_expert",
                   "id_dossier=DI11;id_contrat=CT92;date_fin=2025-03-31;hypothese=fin_contrat"))
b_q6c <- b_att
b_q6c$garanties_souscrites$college <- seq_len(nrow(b_q6c$garanties_souscrites))
r_q6c <- calc_att(b_q6c)
verifier_egal("Q6 : colonne college de garanties_souscrites refusée (numérique) : version liée lue avant l'arrêt sans erreur non classée ; poste arrêté type_incompatible ; aucune ligne borne_loi_maintien",
              list(class(r_q6c)[1L], poste_att(r_q6c)$statut_calcul, poste_att(r_q6c)$motif_arret, poste_att(r_q6c, "indicateurs")$regle),
              list("resultat_provie", "arrete", "type_incompatible", "ANC_143_12"))

# --- extraction de la population commune (.population_arret()) sans changement du poste des
# indemnités : I1 à I3, plan du couple sans le poste nouveau (catalogue sans le poste, sans_attente())
# et plan du couple (étendu du poste, § 5.12) ; C1 : exclusion de S4 (DI7, DI9 de I3) ---
r_pop <- lapply(c("I1", "I2", "I3"), function(cpl) {
  e <- entrees_couple(which(COUPLES_REFERENCE$couple == cpl))
  tb0 <- par_identifiant(tables_sans_attente(b5_tables_incapacite(COUPLES_REFERENCE$donnees[COUPLES_REFERENCE$couple == cpl])))
  list(e = e, r0 = sans_attente(calculer_provisions(e$base, plan_sans_attente(e$plan), tb0)), r1 = calculer_couple(e))
})
verifier_egal("§ 5.4, P3 bis, point 5 : I1, I2, I3 : poste des indemnités journalières (provisions, dossiers, échéanciers, indicateurs) identique avec et sans le poste nouveau (plan du couple) ; unités du poste nouveau incluses dans celles de .population_arret()",
              lapply(r_pop, function(x) {
                ij <- function(r, y) { z <- r[[y]][r[[y]]$poste == "indemnites_journalieres_en_cours", , drop = FALSE]; rownames(z) <- NULL; z }
                v <- ns$vue_a_date(x$e$base, x$e$plan$arrete, canoniser_plan(x$e$plan)$donnees, canoniser_plan(x$e$plan)$conventions)
                list(all(vapply(c("provisions", "dossiers", "echeanciers", "indicateurs"), function(y) identical(ij(x$r0, y), ij(x$r1, y)), NA)),
                     all(poste_att(x$r1, "dossiers")$id_dossier %in% ns$.population_arret(v, "incapacite")$etats$id_dossier),
                     poste_att(x$r1)$statut_calcul)
              }),
              rep(list(list(TRUE, TRUE, "calcule")), 3L))
d_c1 <- poste_att(r_pop[[3L]]$r1, "dossiers")
verifier_egal("C1 (§ 5.4 : S4 exclu) : I3 (base complète) : DI7 et DI9 (S4 au poste des indemnités) hors des unités du poste nouveau ; onze unités (DI5 hors population : garantie liée absente) ; poste mesuré",
              list(c("DI7", "DI9") %in% r_pop[[3L]]$r0$dossiers$id_dossier[r_pop[[3L]]$r0$dossiers$poste == "indemnites_journalieres_en_cours"], c("DI7", "DI9") %in% d_c1$id_dossier, d_c1$id_dossier,
                   poste_att(r_pop[[3L]]$r1)$montant),
              list(c(TRUE, TRUE), c(FALSE, FALSE), c("DI1", "DI10", "DI11", "DI12", "DI15", "DI17B", "DI2", "DI3", "DI4", "DI6", "DI8"),
                   163657.66430470318), tolerance = 1e-10)
# même identité sous défaut (audit du rang 4b, constat M1) : variantes du poste des indemnités
# laissées sous sans_attente() plus haut, ici contre le catalogue du package et le plan étendu
# (plan_att()) ; fonctions communes (postes_a_arreter(), arret_refus_ligne(), bilan). Bases réduites
# (reduire_att()) : b07r à SI1 et aux décès SI1D, SI1E (D07a sous regle : arrêt
# parametre_non_determine, DI1) ; b_att (SI17 et SI17B) sous D08 S (DI17B sans rattachement)
ij_att <- function(r) {
  f <- function(z) { z <- z[z$poste == "indemnites_journalieres_en_cours", , drop = FALSE]; rownames(z) <- NULL; z }
  c(lapply(r[c("provisions", "dossiers", "echeanciers", "indicateurs")], f),
    list(postes = f(r$fiche$parametres_retenus$postes), bilan = r$donnees[setdiff(names(r$donnees), "vue")]))
}
p_d07a_att <- hyp_ij(p_ij, "D07a", "regle")
p_d08s_att <- b5_plan_ij("signalement")
b07r_att <- reduire_att(b07r, c("SI1", "SI1D", "SI1E"))
r_def_att <- list(d07a = list(calc_ij(b07r_att, p_d07a_att), calc_att(b07r_att, plan_att(p_d07a_att))),
                  d08s = list(calc_ij(b_att, p_d08s_att), calc_att(b_att, plan_att(p_d08s_att))))
verifier_egal("§ 5.4, P3 bis, point 5 (sous défaut) : poste des indemnités (provision, statut, motif et identifiant d'arrêt, dossiers, échéanciers, indicateurs, paramètres retenus) et bilan identiques sous sans_attente() + plan sans le poste et sous le catalogue du package + plan étendu : b07r sous D07a regle (arrêt parametre_non_determine, DI1 ; poste nouveau arrêté aussi) ; b_att sous D08 S (DI17B exact sans code, deux postes calculés)",
              lapply(r_def_att, function(x) { d <- x[[2L]]$dossiers[x[[2L]]$dossiers$id_dossier == "DI17B", ]
                list(identical(ij_att(x[[1L]]), ij_att(x[[2L]])), arret_ij(x[[2L]]), poste_att(x[[2L]])$statut_calcul,
                     paste(d$poste, d$statut_resultat, d$hypotheses_defaut)) }),
              list(d07a = list(TRUE, c("arrete", "parametre_non_determine", "DI1"), "arrete", character(0)),
                   d08s = list(TRUE, c("calcule", NA), "calcule",
                               c("indemnites_journalieres_en_cours exact ", "invalidite_en_attente jugement_expert "))))
# constat M1 de la revue finale de B5e (#391) : unité dont l'assuré est hors de la population sous
# D03a (naissance manquante, ligne de l'assuré exclue, § 5.4 : mêmes exclusions que le poste des
# indemnités), retirée avant la garantie liée : ni garantie_liee_absente, ni version liée lue (ni
# borne_loi_maintien, ni ligne candidate). Couple I3 (plan du couple, r_pop ci-dessus) ; plan
# étendu de l'exclusion D03a (familles admises), sans effet sur I3 sans naissance manquante
e_m1 <- r_pop[[3L]]$e
r_m1 <- r_pop[[3L]]$r1
p_m1 <- e_m1$plan
p_m1$donnees$exclusions <- c(p_m1$donnees$exclusions,
                             lapply(setdiff(ns$FAMILLES_CALCUL, "triangle"), function(f) list(motif = "D03a", famille = f, action = "exclure")))
sans_nai_m1 <- function(b, d) {
  b$assures$date_naissance[b$assures$id_assure == b$sinistres$id_assure[b$sinistres$id_sinistre == b$dossiers$id_sinistre[b$dossiers$id_dossier == d]]] <- NA
  b
}
ind_sans_m1 <- function(r, d) {
  i <- poste_att(r, "indicateurs")
  i <- i[!grepl(paste0("id_dossier=", d, "(;|$)"), i$detail), , drop = FALSE]
  rownames(i) <- NULL
  i
}
r_m1_5 <- calculer_provisions(sans_nai_m1(e_m1$base, "DI5"), p_m1, e_m1$tables)
verifier_egal("constat M1 (§ 5.4) : I3, naissance de AS5 manquante, D03a exclure : DI5 (sans garantie liée) hors des deux postes, aucune ligne garantie_liee_absente ; poste invalidite_en_attente identique à I3 (montant, statut) ; indicateurs du poste = ceux de I3 sans la ligne de DI5",
              list("DI5" %in% r_m1_5$dossiers$id_dossier, sum(poste_att(r_m1_5, "indicateurs")$regle == "garantie_liee_absente"),
                   poste_att(r_m1_5)[, c("montant", "statut_calcul", "statut_resultat")], ind_sans_m1(r_m1_5, "DI5")),
              list(FALSE, 0L, poste_att(r_m1)[, c("montant", "statut_calcul", "statut_resultat")], ind_sans_m1(r_m1, "DI5")))
r_m1_12 <- calculer_provisions(sans_nai_m1(e_m1$base, "DI12"), p_m1, e_m1$tables)
verifier_egal("constat M1 (§ 5.4) : I3, naissance de AS12 manquante, D03a exclure : DI12 (garantie liée GS2) hors des deux postes ; poste invalidite_en_attente calculé, montant = I3 - DI12 ; indicateurs du poste = ceux de I3 sans la ligne de DI12",
              list("DI12" %in% r_m1_12$dossiers$id_dossier, poste_att(r_m1_12)$statut_calcul, poste_att(r_m1_12)$montant,
                   ind_sans_m1(r_m1_12, "DI12")),
              list(FALSE, "calcule", poste_att(r_m1)$montant - sum(poste_att(r_m1, "dossiers")$montant[poste_att(r_m1, "dossiers")$id_dossier == "DI12"]),
                   ind_sans_m1(r_m1, "DI12")), tolerance = 1e-12)
# version liée propre à l'unité exclue : GS6 (copie de GS2, garantie invalidite) ajoutée au contrat
# CT2 de DI5, sans périodicité (champ obligatoire : ligne refusée manquant_obligatoire, lue par la
# seule DI5 comme version candidate) ; témoin sans D03a : poste arrêté manquant_obligatoire, DI5
gs6_m1 <- function(b) {
  g <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GS2", , drop = FALSE]
  g$id_garantie_souscrite <- "GS6"
  g$id_contrat <- "CT2"
  g$periodicite_prestation <- NA_character_
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  q <- b$parametres[b$parametres$id_garantie_souscrite == "GS2", , drop = FALSE]
  q$id_garantie_souscrite <- "GS6"
  b$parametres <- rbind(b$parametres, q)
  b
}
r_m1_6 <- list(calculer_provisions(gs6_m1(e_m1$base), e_m1$plan, e_m1$tables),
               calculer_provisions(sans_nai_m1(gs6_m1(e_m1$base), "DI5"), p_m1, e_m1$tables))
verifier_egal("constat M1 : version liée GS6 refusée (périodicité manquante) lue par DI5 seule : témoin (naissance lue) : poste invalidite_en_attente arrêté manquant_obligatoire, DI5 ; naissance de AS5 manquante sous D03a exclure : poste calculé, identique à I3 (montant), DI5 absente, aucune ligne de GS6 ni de DI5",
              list(c(poste_att(r_m1_6[[1L]])$statut_calcul, poste_att(r_m1_6[[1L]])$motif_arret),
                   ns$lire_liste(charToRaw(enc2utf8(r_m1_6[[1L]]$fiche$parametres_retenus$postes$parametres[
                     r_m1_6[[1L]]$fiche$parametres_retenus$postes$poste == "invalidite_en_attente"])))$identifiant_arret,
                   poste_att(r_m1_6[[2L]])$statut_calcul, identical(poste_att(r_m1_6[[2L]])$montant, poste_att(r_m1)$montant),
                   "DI5" %in% r_m1_6[[2L]]$dossiers$id_dossier, sum(grepl("GS6|DI5", poste_att(r_m1_6[[2L]], "indicateurs")$detail))),
              list(c("arrete", "manquant_obligatoire"), "DI5",
                   "calcule", TRUE, FALSE, 0L))
