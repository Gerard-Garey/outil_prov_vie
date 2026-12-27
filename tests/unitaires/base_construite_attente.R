# Tests de la provision d'invalidité en attente au rang 4b de B5e (spécification de B5e,
# docs/specifications/b5e-invalidite-attente-v1.md, § 5.12, § 5.16, § 5.16 bis, § 5.19, point 3 ;
# #391 ; M1297, M1299, M1300, M1308, M1313) sur la base construite `construite-attente-01`
# (tests/b5e_bases.R, couple I6) et ses bases d'essai dérivées. Exécuté par tests/test_unitaires.R :
# le package est installé et chargé, le harnais est sourcé, `racine` est défini. Valeurs en dur du
# § 5.16 bis (mesure M10 d'actuary, chemin indépendant du package, version 0.1.2 ; recoupée par le
# noyau, M11), tolérance mixte 1e-10 (§ 5.16 bis, « Statut des valeurs »). AUCUNE VALEUR DES LOIS
# DE L'ANC (M1181) : lois fictives de tests/b5_lois.R et tests/b5b_lois.R.

source(file.path(racine, "tests", "references.R"))
ns <- asNamespace("provie")
A_att <- D("2025-12-31")
TOL_att <- 1e-10
b_a6 <- b5e_base_construite_attente_01()
tb_a6 <- b5_tables_incapacite("construite-attente-01")
plan_a6 <- function(echeanciers = ECHEANCIERS_I6) {
  b5_plan_incapacite("incapacite_attente_construite", A_att, tb_a6, b5e_declarations_construite(), echeanciers)
}
# paramètre `nom` du poste invalidite_en_attente porté à `valeur`
par_a6 <- function(p, nom, valeur) { p$postes$incapacite$invalidite_en_attente$parametres[[nom]] <- valeur; p }
calc_a6 <- function(b = b_a6, p = plan_a6()) tryCatch(calculer_provisions(b, p, par_identifiant(tb_a6)), refus_provie = function(e) e)
att_a6 <- function(r, x = "provisions") { y <- r[[x]][r[[x]]$poste == "invalidite_en_attente", , drop = FALSE]; rownames(y) <- NULL; y }
mt_a6 <- function(r, d) { x <- att_a6(r, "dossiers"); x$montant[x$id_dossier == d] }
# base réduite aux cas `cas` (sinistres SIAk, leurs dossiers, événements et prestations)
reduire_a6 <- function(cas, b = b_a6) {
  sin <- paste0("SIA", cas)
  b$sinistres <- b$sinistres[b$sinistres$id_sinistre %in% sin, , drop = FALSE]
  b$dossiers <- b$dossiers[b$dossiers$id_sinistre %in% sin, , drop = FALSE]
  b$evenements <- b$evenements[b$evenements$id_sinistre %in% sin, , drop = FALSE]
  b$prestations <- b$prestations[b$prestations$id_dossier %in% b$dossiers$id_dossier, , drop = FALSE]
  b
}
# paramètre `parametre` (ou règle de complément) de la version liée GS2 de CT1
gs2_a6 <- function(b, parametre = NULL, valeur = NULL, regle = NULL) {
  if (!is.null(parametre)) b$parametres$valeur[b$parametres$id_garantie_souscrite == "GS2" & b$parametres$parametre == parametre] <- valeur
  if (!is.null(regle)) b$garanties_souscrites$regle_complement[b$garanties_souscrites$id_garantie_souscrite == "GS2"] <- regle
  b
}
naissance_a6 <- function(b, assure, naissance) { b$assures$date_naissance[b$assures$id_assure == assure] <- D(naissance); b }

section("provision d'invalidité en attente : lois fictives des couples I1, I2 et I6 (#391, rang 4b ; spécification de B5e, § 5.15)")
tb_v8 <- b5_tables_incapacite("v1-modeste-08")
p_b5e <- b5_passage_fictif_b5e()
p_b5 <- b5_passage_fictif()
verifier_egal("§ 5.15 : passage_vraie_v1_08 (anc_600_4, âges 20 à 61, mois 0 à 35) : lignes identiques, f(m) = l(m) x passage_m de maintien_vraie_v1_08 (0 aux mois 0 à 5, 0,004 ensuite) à 1e-12 près (littéraux à 15 chiffres), somme des flux d'une ligne 105,4607 ; contrôle passage <= maintien face à maintien_vraie_v1_08 : aucune ligne",
              { f <- as.matrix(b5_passage_vraie_v1_08()[, -1L]); l <- unlist(b5_maintien_vraie_v1_08()[1L, -1L])
                list(b5_passage_vraie_v1_08()$age, nrow(unique(f)), max(abs(f[1L, ] - l[1:36] * c(rep(0, 6L), rep(0.004, 30L)))) < 1e-12,
                     round(sum(f[1L, ]), 4), nrow(ns$controle_passage_maintien(tb_v8$maintien_incapacite, tb_v8$passage_invalidite,
                                                                              "maintien_incapacite", "passage_invalidite", "incapacite", "p"))) },
              list(20:61, 1L, TRUE, 105.4607, 0L))
verifier_egal("§ 5.15 : passage_fictif_b5e : passage_fictif_b5 aux mois 0 à 5 nuls, autres cellules identiques ; somme des flux de la ligne 40 : 335 (M11) ; contrôle passage <= maintien face à maintien_fictif_b5 : aucune ligne",
              list(all(as.matrix(p_b5e[, paste0("m", 0:5)]) == 0), identical(p_b5e[, c("age", paste0("m", 6:35))], p_b5[, c("age", paste0("m", 6:35))]),
                   sum(unlist(p_b5e[p_b5e$age == 40L, -1L])),
                   nrow(ns$controle_passage_maintien(b5_tables_incapacite("construite-attente-01")$maintien_incapacite,
                                                     b5_tables_incapacite("construite-attente-01")$passage_invalidite,
                                                     "maintien_incapacite", "passage_invalidite", "incapacite", "p"))),
              list(TRUE, TRUE, 335, 0L), tolerance = 1e-12)

section("provision d'invalidité en attente : base construite construite-attente-01, couple I6 (#391, rang 4b ; spécification de B5e, § 5.16 bis)")
cb_a6 <- controler_base(b_a6, A_att, b5e_declarations_construite(), list(age = "revolu"))
r_sans_d02c <- calc_a6(p = { p <- plan_a6(); p$donnees$exclusions <- list(); p })
verifier_egal("construite-attente-01 : types conformes ; seule détection D02c (ASA8 : 9 ans au début de son affiliation, sous le seuil assures_affiliation 16) ; aucun D02b (saisies six jours après l'effet) ; sans la déclaration D02c du couple : refus declaration_manquante",
              list({ controler_types(b_a6); TRUE }, unique(paste(cb_a6$controles$code, cb_a6$controles$identifiants)), nrow(cb_a6$refus_tables),
                   r_sans_d02c$motif),
              list(TRUE, "D02c ASA8", 0L, "declaration_manquante"))
r_a6 <- calc_a6()
verifier_egal("§ 5.16 bis, couple I6 : poste invalidite_en_attente 107 714,5783418225 (M10 ; unités A1 à A5, A7, A8), calculé, jugement_expert, sept unités ; total incapacite = indemnités + attente, huit dossiers",
              list(att_a6(r_a6)$montant, att_a6(r_a6)$statut_calcul, att_a6(r_a6)$statut_resultat, att_a6(r_a6)$nombre_dossiers,
                   r_a6$provisions$nombre_dossiers[r_a6$provisions$poste == "total"]),
              list(107714.5783418225, "calcule", "jugement_expert", 7L, 8L), tolerance = TOL_att)
# zero_compense : total (environ 312 141) moins la somme flottante des deux postes (environ 204 427 et 107 715)
verifier_egal("§ 5.16 bis, couple I6 : total incapacite = indemnités + attente (zéro de compensation)",
              r_a6$provisions$montant[r_a6$provisions$poste == "total"] -
                sum(r_a6$provisions$montant[r_a6$provisions$poste != "total"]), 0, tolerance = TOL_att)
verifier_egal("§ 5.16 bis, valeurs des unités (M10) : A1 16 804,7283939612 ; A2 8 827,9964937407 ; A3 37 247,8077033758 ; A4 3 652,9381134240 ; A5 1 192,7337682796 ; A7 16 990,5224702737 ; A8 (20 ans) 22 997,8513987675 ; A6 (CT2) hors population",
              vapply(paste0("DIA", c(1:5, 7:8)), function(d) mt_a6(r_a6, d), 0),
              c(DIA1 = 16804.7283939612, DIA2 = 8827.9964937407, DIA3 = 37247.8077033758, DIA4 = 3652.9381134240,
                DIA5 = 1192.7337682796, DIA7 = 16990.5224702737, DIA8 = 22997.8513987675), tolerance = TOL_att)
verifier_egal("§ 5.11 : unités du poste : état incapacite, date d'entrée de l'automate (A7 : survenance d'origine, rechute dans le délai, anciennete_rechute du poste des indemnités), statut jugement_expert, sans code de défaut",
              list(att_a6(r_a6, "dossiers")$etat, format(att_a6(r_a6, "dossiers")$date_entree_etat), att_a6(r_a6, "dossiers")$statut_resultat,
                   att_a6(r_a6, "dossiers")$hypotheses_defaut),
              list(rep("incapacite", 7L), c("2025-05-16", "2025-12-15", "2023-01-20", "2025-04-01", "2025-09-01", "2025-03-01", "2025-10-20"),
                   rep("jugement_expert", 7L), rep("", 7L)))
verifier_egal("§ 5.16 bis, indicateurs du poste, dans l'ordre : ANC_143_12 (taux 0,015, sans dépassement), borne_loi_maintien (GS2, 62), garantie_liee_absente (A6), quatorze entree_hors_domaine_maintien (A4 : mois 35 et terme ; A5 : mois 17 à 28, entrée à 61 ans) ; aucune ligne coherence_passage_maintien",
              list(att_a6(r_a6, "indicateurs")$regle, att_a6(r_a6, "indicateurs")$depassement[1:2], att_a6(r_a6, "indicateurs")$detail[-1L],
                   sum(r_a6$indicateurs$regle == "coherence_passage_maintien")),
              list(c("ANC_143_12", "borne_loi_maintien", "garantie_liee_absente", rep("entree_hors_domaine_maintien", 14L)), c(FALSE, FALSE),
                   c("usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=GS2", "id_dossier=DIA6;lien=passage",
                     paste0("id_dossier=DIA4;mois=", 35:36, ";age_entree=61;hypothese=survie_certaine"),
                     paste0("id_dossier=DIA5;mois=", 17:28, ";age_entree=61;hypothese=survie_certaine")),
                   0L))
verifier_egal("M1308, M1313 : échéanciers de I6 restitués pour la liste courte DIA1, DIA3 à DIA7 ; lignes du poste par unité (§ 5.16 bis, volume M11) : DIA1 10 864, DIA3 416, DIA4 1 428, DIA5 700, DIA6 aucune (hors population), DIA7 8 910",
              list(sort(unique(r_a6$echeanciers$cle)),
                   vapply(c("DIA1", "DIA3", "DIA4", "DIA5", "DIA6", "DIA7"), function(d) sum(att_a6(r_a6, "echeanciers")$cle == d), 0L)),
              list(c("DIA1", "DIA3", "DIA4", "DIA5", "DIA6", "DIA7"),
                   c(DIA1 = 10864L, DIA3 = 416L, DIA4 = 1428L, DIA5 = 700L, DIA6 = 0L, DIA7 = 8910L)))

section("provision d'invalidité en attente : bases d'essai et variantes de construite-attente-01 (spécification de B5e, § 5.16 bis)")
r_a4 <- lapply(c("survie_certaine", "arret"), function(x) calc_a6(reduire_a6("4"), par_a6(plan_a6(), "entree_hors_domaine", x)))
verifier_egal("§ 5.16 bis, A4 seul : survie_certaine, 3 652,9381134240 ; entree_hors_domaine = arret : poste arrêté hors_domaine (p(61, 0) de maintien_invalidite_fictif_b5b hors domaine)",
              list(att_a6(r_a4[[1L]])$montant, att_a6(r_a4[[2L]])$statut_calcul, att_a6(r_a4[[2L]])$motif_arret),
              list(3652.9381134240, "arrete", "hors_domaine"), tolerance = TOL_att)
r_a9 <- calc_a6(reduire_a6("1"), par_a6(plan_a6(), "repartition_categories", list(cat1 = 0.4, cat2 = 0.5, cat3 = 0.1)))
verifier_egal("§ 5.16 bis, A9 : répartition du couple (0,4 ; 0,6 ; 0) : taux_rente cat3 (absent de GS2) non lu, poste calculé ; base d'essai (0,4 ; 0,5 ; 0,1) : arrêt parametre_non_determine",
              list(att_a6(r_a6)$statut_calcul, att_a6(r_a9)$statut_calcul, att_a6(r_a9)$motif_arret),
              list("calcule", "arrete", "parametre_non_determine"))
# E1 : CT3 (collectif, effet 2015-01-01) portant incapacite et invalidite de CT1 à age_fin_service 65
# (GS4, GS5) ; assuré ASE1 né le 1962-05-20 (63 ans à l'arrêt), survenance 2025-08-01, service
# 2025-08-31 ; `ct` : contrat du dossier (CT3, ou CT1 : garantie liée de CT1 à age_fin_service 62)
e1_a6 <- function(ct = "CT3") {
  b <- reduire_a6(character(0))
  gs <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite %in% c("GS1", "GS2"), ]
  pa <- b$parametres[b$parametres$id_garantie_souscrite %in% c("GS1", "GS2"), ]
  b$contrats <- rbind(b$contrats, transform(b$contrats[b$contrats$id_contrat == "CT1", ], id_contrat = "CT3"))
  gs$id_garantie_souscrite <- c("GS4", "GS5")
  gs$id_contrat <- "CT3"
  pa$id_garantie_souscrite <- ifelse(pa$id_garantie_souscrite == "GS1", "GS4", "GS5")
  pa$valeur[pa$parametre == "age_fin_service"] <- 65
  b$garanties_souscrites <- rbind(b$garanties_souscrites, gs)
  b$parametres <- rbind(b$parametres, pa)
  b$assures <- rbind(b$assures, transform(b$assures[1L, ], id_assure = "ASE1", date_naissance = D("1962-05-20")))
  b$affiliations <- rbind(b$affiliations, transform(b$affiliations[1L, ], id_affiliation = "AFE1", id_assure = "ASE1", id_contrat = ct))
  b$sinistres <- rbind(b$sinistres, transform(b_a6$sinistres[1L, ], id_sinistre = "SIE1", id_assure = "ASE1", date_survenance = D("2025-08-01"),
                                              date_declaration = D("2025-08-05"), date_instruction = D("2025-08-06"),
                                              date_saisie = D("2025-08-06")))
  b$dossiers <- rbind(b$dossiers, transform(b_a6$dossiers[1L, ], id_dossier = "DIE1", id_sinistre = "SIE1",
                                            id_garantie_souscrite = if (ct == "CT3") "GS4" else "GS1", date_ouverture = D("2025-08-07")))
  ev <- b_a6$evenements[b_a6$evenements$id_evenement %in% c("EVA1", "EVA2"), ]
  ev$id_evenement <- c("EVE1", "EVE2")
  ev$id_sinistre <- "SIE1"
  ev$id_dossier <- c(NA, "DIE1")
  ev$date_effet <- D(c("2025-08-01", "2025-08-31"))
  ev$date_saisie <- ev$date_effet + 6
  b$evenements <- rbind(b$evenements, ev)
  b$prestations <- transform(b_a6$prestations[1L, ], id_prestation = "PRE1", id_dossier = "DIE1")
  b
}
r_e1 <- calc_a6(e1_a6())
r_e1_62 <- calc_a6(e1_a6("CT1"))
verifier_egal("§ 5.16 bis, E1 : CT3 (garantie liée à age_fin_service 65), 63 ans à l'arrêt : âge hors des axes de passage_fictif_b5e (0 à 61) avec un terme dû, arrêt hors_axes sous refus (M1300) ; sous age_fin_service 62 (garantie liée de CT1) : aucune rente fictive n'a de terme dû, unité valorisée 0 sans lecture, poste calculé",
              list(att_a6(r_e1)$statut_calcul, att_a6(r_e1)$motif_arret, att_a6(r_e1_62)$statut_calcul, att_a6(r_e1_62)$montant,
                   nrow(att_a6(r_e1_62, "echeanciers"))),
              list("arrete", "hors_axes", "calcule", 0, 0L))
b_e2 <- gs2_a6(b_a6, regle = "deduction_securite_sociale")
r_e2_sans <- calc_a6(b_e2)
r_e2 <- calc_a6(b_e2, par_a6(plan_a6(), "part_securite_sociale_invalidite", 0.3))
verifier_egal("§ 5.16 bis, E2 : garantie liée sous deduction_securite_sociale : part_securite_sociale_invalidite absente, refus plan_incomplet ; 0,3 (montant annuel 15 330 - 0,3 x 36 500 = 4 380) : poste 30 775,5938119493, jugement_expert",
              list(r_e2_sans$motif, att_a6(r_e2)$montant, att_a6(r_e2)$statut_resultat),
              list("plan_incomplet", 30775.5938119493, "jugement_expert"), tolerance = TOL_att)
verifier_egal("§ 5.16 bis, E2 par unité (M10) : A1 4 801,3509697032 ; A2 2 522,2847124973 ; A3 10 642,2307723931 ; A4 1 043,6966038354 ; A5 340,7810766513 ; A7 4 854,4349915068 ; A8 6 570,8146853621 ; rapport au couple 4 380 / 15 330 (linéarité en montant)",
              list(vapply(paste0("DIA", c(1:5, 7:8)), function(d) mt_a6(r_e2, d), 0), att_a6(r_e2)$montant / att_a6(r_a6)$montant),
              list(c(DIA1 = 4801.3509697032, DIA2 = 2522.2847124973, DIA3 = 10642.2307723931, DIA4 = 1043.6966038354,
                     DIA5 = 340.7810766513, DIA7 = 4854.4349915068, DIA8 = 6570.8146853621), 4380 / 15330), tolerance = TOL_att)
b_65 <- naissance_a6(gs2_a6(reduire_a6("1"), "age_fin_service", 65), "ASA1", "1970-03-12")
r_65 <- lapply(c("survie_certaine", "arret"), function(x) calc_a6(b_65, par_a6(plan_a6(), "entree_hors_domaine", x)))
verifier_egal("§ 5.16 bis (M1299) : garantie liée d'age_fin_service 65 > borne 62, unité de 55 ans à l'arrêt : ligne borne_loi_maintien (62, 65, depassement) et arrêt hors_domaine, sous survie_certaine comme sous arret",
              lapply(r_65, function(r) { x <- att_a6(r, "indicateurs"); x <- x[x$regle == "borne_loi_maintien", ]
                list(att_a6(r)$statut_calcul, att_a6(r)$motif_arret, x$valeur_regle, x$valeur_retenue, x$depassement) }),
              rep(list(list("arrete", "hors_domaine", 62, 65, TRUE)), 2L))
r_pi0 <- calc_a6(p = par_a6(plan_a6("aucun"), "part_passage_terme", 0))
r_a1 <- lapply(list(par_a6(plan_a6(), "part_passage_terme", 1), par_a6(plan_a6(), "date_passage_mois", "debut_mois")),
               function(p) calc_a6(reduire_a6("1"), p))
r_a8 <- calc_a6(naissance_a6(reduire_a6("8"), "ASA8", "2004-06-15"))
verifier_egal("§ 5.16 bis, sensibilités : pi_T = 0, poste 35 432,5377620055 ; A1 sous pi_T = 1, 24 854,0735717938 ; A1 sous debut_mois, 16 817,3620969213 (M10) ; A8 à 21 ans (né le 2004-06-15, ligne fermée 21 de 600-4), 22 893,3665400432",
              list(att_a6(r_pi0)$montant, mt_a6(r_a1[[1L]], "DIA1"), mt_a6(r_a1[[2L]], "DIA1"), mt_a6(r_a8, "DIA8")),
              list(35432.5377620055, 24854.0735717938, 16817.3620969213, 22893.3665400432), tolerance = TOL_att)
