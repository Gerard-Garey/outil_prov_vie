# Tests des rentes d'invalidité en service au rang 4b de B5b (spécification de B5b,
# docs/specifications/b5b-invalidite-v1.md, § 3, § 4, § 5.2 à § 5.11 ; #377, #356, #368 ; décisions
# M1269 et M1270 du mainteneur) sur la base construite `construite-invalidite-01` (§ 5.10 bis,
# tests/b5b_bases.R) et ses bases d'essai dérivées, et sur v1-modeste-08 (couple I4). Exécuté par
# tests/test_unitaires.R : le package est installé et chargé, le harnais est sourcé, `racine` est
# défini. Valeurs en dur du § 5.10 bis (mesure M8 d'actuary, chemin indépendant du package ;
# recoupée par M9), tolérance mixte 1e-10 (§ 5.10 bis, « Statut des valeurs »). AUCUNE VALEUR DES
# LOIS DE L'ANC (M1181) : lois fictives de tests/b5b_lois.R.

source(file.path(racine, "tests", "references.R"))
ns <- asNamespace("provie")
A_inv <- D("2025-12-31")
TOL_inv <- 1e-10
tb_n <- b5b_tables_invalidite("construite-invalidite-01")
plan_n <- function(cit = "maintien") b5b_plan_invalidite("invalidite_construite", A_inv, tb_n, b5b_declarations_construite(), "tous", cit)
calc_n <- function(b = b5b_base_construite_invalidite_01(), p = plan_n()) calculer_provisions(b, p, par_identifiant(tb_n))
refus_n <- function(expr) {
  e <- tryCatch({ expr; NULL }, refus_provie = function(e) e)
  if (is.null(e)) "aucun refus" else list(e$motif, e$table, e$colonne, e$identifiants, e$attendu)
}
dos_n <- function(r, poste, d) r$dossiers[r$dossiers$poste == poste & r$dossiers$id_dossier == d, , drop = FALSE]
mt_n <- function(r, poste, d) dos_n(r, poste, d)$montant
cel_n <- function(r, poste) r$provisions[r$provisions$poste == poste, , drop = FALSE]
arret_n <- function(r) {
  c(cel_n(r, "rentes_en_service")$statut_calcul, cel_n(r, "rentes_en_service")$motif_arret,
    ns$lire_liste(charToRaw(enc2utf8(r$fiche$parametres_retenus$postes$parametres[r$fiche$parametres_retenus$postes$poste ==
                                                                                       "rentes_en_service"])))$identifiant_arret)
}
sans_noms <- function(x) { rownames(x) <- NULL; x }
ind_n <- function(r, regle) sans_noms(r$indicateurs[r$indicateurs$regle %in% regle, , drop = FALSE])
r_n <- calc_n()

section("rentes d'invalidité en service : base construite construite-invalidite-01, cas N1 à N11 (#377, rang 4b ; spécification de B5b, § 5.10 bis)")
verifier_egal("§ 5.10 bis, couple I5 : rentes_en_service 604 187,701613764, arrerages_echus 4 716,70 ; postes calculés, statut jugement_expert (N6, N7) ; poste rentes_a_constituer (#392, rang 3b ; spécification de B5f, § 5.6) : DN11 (N11), 128 616,2590902101 (M8), exact ; provision totale de invalidite 737 520,6607039734 (comptes sociaux ; avant le rang 3b : 608 904,401613764)",
              list(r_n$provisions$poste, r_n$provisions$montant, r_n$provisions$statut_calcul, r_n$provisions$statut_resultat),
              list(c("arrerages_echus", "rentes_a_constituer", "rentes_en_service", "total"),
                   c(4716.70, 128616.2590902101, 604187.701613764, 737520.6607039734),
                   rep("calcule", 4L), c("jugement_expert", "exact", "jugement_expert", "jugement_expert")), tolerance = TOL_inv)
verifier_egal("§ 5.10 bis, rentes_en_service au plan I5 : N1 109 222,091026930 ; N2 126 916,178772098 ; N4 90 536,2024431891 ; N6 103 125,312251320 ; N7 (maintien) 36 450,3516677502 ; N8 90 626,4603880213 ; N9 47 311,1050644555 ; N11 sans unité",
              vapply(c("DN1", "DN2", "DN4", "DN6", "DN7", "DN8", "DN9"), function(d) mt_n(r_n, "rentes_en_service", d), 0),
              c(DN1 = 109222.091026930, DN2 = 126916.178772098, DN4 = 90536.2024431891, DN6 = 103125.312251320,
                DN7 = 36450.3516677502, DN8 = 90626.4603880213, DN9 = 47311.1050644555), tolerance = TOL_inv)
verifier_egal("§ 5.10 bis, arrerages_echus au plan I5 : N1 1 565,50 (échu de décembre, 31 x 50 x 1,01) ; N9 3 151,20 (premier terme trimestriel de 52 jours) ; N6 restituée à 0 (code D03a, § B.7) ; aucune autre unité",
              list(r_n$dossiers$id_dossier[r_n$dossiers$poste == "arrerages_echus"],
                   r_n$dossiers$montant[r_n$dossiers$poste == "arrerages_echus"][-2L]),
              list(c("DN1", "DN6", "DN9"), c(1565.50, 3151.20)), tolerance = TOL_inv)
# zéro exact par construction (somme vide : aucune ligne d'échéancier échue de DN6)
verifier_egal("§ 5.10 bis : arrerages_echus de N6 nul exact", r_n$dossiers$montant[r_n$dossiers$poste == "arrerages_echus"][2L], 0)
verifier_egal("§ 5.6 : statut des unités : exact, sauf N6 (jugement_expert, code D03a, aux deux postes) et N7 (jugement_expert sans code, contrat individuel terminé sous maintien, #368)",
              list(r_n$dossiers$statut_resultat[r_n$dossiers$poste == "rentes_en_service"],
                   r_n$dossiers$hypotheses_defaut[r_n$dossiers$poste == "rentes_en_service"],
                   dos_n(r_n, "arrerages_echus", "DN6")$statut_resultat, dos_n(r_n, "arrerages_echus", "DN6")$hypotheses_defaut),
              list(c("exact", "exact", "exact", "jugement_expert", "jugement_expert", "exact", "exact"), c("", "", "", "D03a", "", "", ""),
                   "jugement_expert", "D03a"))
verifier_egal("M1270 : table dossiers : etat de l'automate à l'arrêté (invalidite) et date d'entrée dans cet état (passage_invalidite ; N4 : entree_invalidite du 2019-02-01, inchangée par le changement_categorie du 2023-04-01)",
              list(unique(r_n$dossiers$etat[r_n$dossiers$poste != "rentes_a_constituer"]),
                   format(r_n$dossiers$date_entree_etat[r_n$dossiers$poste == "rentes_en_service"])),
              list("invalidite", c("2020-06-15", "2006-09-01", "2019-02-01", "2021-10-01", "2022-03-01", "2023-05-01", "2025-11-10")))
verifier_egal("indicateurs du couple I5 : ANC_143_12 (taux 2,5 % au-dessus du plafond) ; borne_loi_maintien, une ligne par garantie souscrite de la population (GS1, GS2, GS4 : 62 sous la borne 62, depassement FALSE) ; contrat_individuel_termine (DN7, maintien), au seul poste rentes_en_service (DN7 n'est pas une unité des arrérages échus) ; poste rentes_a_constituer (#392, rang 3b ; spécification de B5f, § 4.12 et § 5.6) : borne_loi_maintien de GS1 (DN11), aucune ligne invalidite_sans_rente_en_service (DN11 valorisée ; émission par rentes_en_service retirée, QB5f-16)",
              ind_n(r_n, c("borne_loi_maintien", "invalidite_sans_rente_en_service", "contrat_individuel_termine"))[
                c("regle", "poste", "valeur_regle", "valeur_retenue", "depassement", "detail")],
              data.frame(regle = c(rep("borne_loi_maintien", 3L), "contrat_individuel_termine", "borne_loi_maintien"),
                         poste = c(rep("rentes_en_service", 4L), "rentes_a_constituer"), valeur_regle = c(62, 62, 62, NA, 62),
                         valeur_retenue = c(62, 62, 62, NA, 62), depassement = c(FALSE, FALSE, FALSE, NA, FALSE),
                         detail = c(paste0("usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=",
                                           c("GS1", "GS2", "GS4")),
                                    "id_dossier=DN7;id_contrat=CT2;date_fin=2024-12-31;hypothese=maintien",
                                    "usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=GS1"),
                         stringsAsFactors = FALSE))
verifier_egal("indicateurs du couple I5 : ordre ANC_143_12, borne_loi_maintien, contrat_individuel_termine du poste rentes_en_service, puis ANC_143_12 et borne_loi_maintien du poste rentes_a_constituer (spécification de B5f, § 4.12) ; aucune autre ligne",
              list(r_n$indicateurs$regle, r_n$indicateurs$poste),
              list(c("ANC_143_12", rep("borne_loi_maintien", 3L), "contrat_individuel_termine", "ANC_143_12", "borne_loi_maintien"),
                   c(rep("rentes_en_service", 5L), rep("rentes_a_constituer", 2L))))
# invariant du § 5.11, critère 4 (ADR 0014, point 23) : la réunion des lignes des deux postes est
# l'échéancier du noyau (.rentes_calcul(), un échéancier pour les deux postes)
cp_n <- canoniser_plan(plan_n())
cat_n <- catalogue_garanties()
v_n <- ns$vue_a_date(b5b_base_construite_invalidite_01(), A_inv, cp_n$donnees, cp_n$conventions)
rt_n <- ns$resoudre_tables(ns$.tables_plan_eclatees(cp_n$tables), par_identifiant(tb_n), ns$.usages_exiges(ns$.postes_plan(cp_n, cat_n), cp_n, cat_n))
noyau_n <- ns$.rentes_calcul(v_n, cp_n, rt_n$tables, cat_n, "invalidite", "rentes_en_service", "rentes_en_service", "arrerages_echus")
ech_n <- r_n$echeanciers[r_n$echeanciers$poste %in% c("rentes_en_service", "arrerages_echus"), ]
reunion_n <- ech_n[order(ech_n$cle, as.numeric(ech_n$date), ech_n$type_flux, method = "radix"),
                   c("cle", "date", "etat", "type_flux", "flux", "probabilite", "actualisation", "valeur_actuelle")]
e_noyau_n <- noyau_n$echeancier[order(noyau_n$echeancier$cle, as.numeric(noyau_n$echeancier$date), noyau_n$echeancier$type_flux,
                                      method = "radix"), names(reunion_n)]
rownames(reunion_n) <- NULL
rownames(e_noyau_n) <- NULL
verifier("§ 5.11, critère 4 (ADR 0014, point 23) : la réunion des lignes retenues par rentes_en_service et arrerages_echus est identical() à l'échéancier du noyau, sans ligne commune ni perdue ; aucune ligne pour DN7 sous fin_contrat n'est en cause ici (maintien)",
         identical(reunion_n, e_noyau_n) && !anyDuplicated(reunion_n) && nrow(reunion_n) > 0L)
verifier("ADR 0014, point 27 : montant de chaque dossier identical() à la somme commune de ses rentes (futurs, échus)",
         all(vapply(c("DN1", "DN2", "DN4", "DN6", "DN7", "DN8", "DN9"), function(d)
           identical(ns$somme_montants(noyau_n$rentes$valeur_futurs[noyau_n$rentes$cle == d])$montant, mt_n(r_n, "rentes_en_service", d)), NA)) &&
           all(vapply(c("DN1", "DN6", "DN9"), function(d)
             identical(ns$somme_montants(noyau_n$rentes$valeur_echus[noyau_n$rentes$cle == d])$montant, mt_n(r_n, "arrerages_echus", d)), NA)))

# taux_rente à paliers d'âge et par catégorie à la fois (revue finale, /code-review) : dictionnaire
# d'une vue propre modifié (dimension « categorie_invalidite;age_min;age_max » ; vue$ctx est un
# environnement, v_n n'est pas touchée) : erreur interne, .paliers_parametre() ne lisant pas la
# catégorie
v_pc <- ns$vue_a_date(b5b_base_construite_invalidite_01(), A_inv, cp_n$donnees, cp_n$conventions)
k_pc <- v_pc$ctx$dico$parametres$code_garantie == "invalidite" & v_pc$ctx$dico$parametres$parametre == "taux_rente"
v_pc$ctx$dico$parametres$dimension[k_pc] <- "categorie_invalidite;age_min;age_max"
# erreurs internes levées par stop() : les lettres accentuées se lisent par « .{1,8} » (sous une
# locale C, stop() les rend en <U+00E9>)
verifier_egal("taux_rente à paliers d'âge et par catégorie : erreur interne de .rentes_calcul()",
              tryCatch({ ns$.rentes_calcul(v_pc, cp_n, rt_n$tables, cat_n, "invalidite", "rentes_en_service", "rentes_en_service",
                                           "arrerages_echus"); "aucune erreur" },
                       error = function(e) grepl("^erreur interne de provie : \\.rentes_calcul\\(\\) : taux_rente .{1,8} paliers", conditionMessage(e))),
              TRUE)

section("rentes d'invalidité en service : bases d'essai (N3, N5, N10, variante de N4 ; § 5.10 bis, QB5b-3 (a) à QB5b-5 (a))")
r_n3 <- calc_n(b5b_cas_essai("N3"))
r_n5 <- calc_n(b5b_cas_essai("N5"))
r_n10 <- calc_n(b5b_cas_essai("N10"))
verifier_egal("N3 (entrée à 18 ans, p(18, 20) non publiée, QR-2 (a)), N5 (entrée à 61 ans, p(61, 0) non publiée, QR-1 (a)), N10 (age_fin_service 65, l(50, 15) non publiée) : poste arrêté hors_domaine, identifiant DN3, DN5, DN10 ; arrerages_echus arrêté de même (un échéancier)",
              lapply(list(r_n3, r_n5, r_n10), function(r) list(arret_n(r), cel_n(r, "arrerages_echus")$motif_arret)),
              list(list(c("arrete", "hors_domaine", "DN3"), "hors_domaine"), list(c("arrete", "hors_domaine", "DN5"), "hors_domaine"),
                   list(c("arrete", "hors_domaine", "DN10"), "hors_domaine")))
verifier_egal("N10 (§ 2.5, QB5b-3 (a)) : ligne borne_loi_maintien de GS3, valeur_regle 62, valeur_retenue 65, depassement TRUE, émise par le poste arrêté (après ANC_143_12) ; borne lue dans la table (origine$borne), non fixée",
              list(r_n10$indicateurs$regle, sans_noms(ind_n(r_n10, "borne_loi_maintien")[3L, c("valeur_regle", "valeur_retenue", "depassement", "detail")]),
                   tb_n$maintien_invalidite$origine$borne),
              list(c("ANC_143_12", rep("borne_loi_maintien", 4L), "ANC_143_12", "borne_loi_maintien"),
                   data.frame(valeur_regle = 62, valeur_retenue = 65, depassement = TRUE,
                              detail = "usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=GS3",
                              stringsAsFactors = FALSE), 62L))
# variante de I5 (M-A de la revue finale) : age_fin_service de GS4 à 62,5, refusé en portée ligne
# (hors_domaine) : le poste est arrêté et la garantie souscrite GS4 n'émet pas de ligne
# borne_loi_maintien (valeur refusée, non connue)
b_fs <- b5b_base_construite_invalidite_01()
b_fs$parametres$valeur[b_fs$parametres$id_garantie_souscrite == "GS4" & b_fs$parametres$parametre == "age_fin_service"] <- 62.5
r_fs <- calc_n(b_fs)
verifier_egal("§ 2.5, variante de I5 : age_fin_service de GS4 à 62,5 refusé en portée ligne : poste arrêté hors_domaine ; lignes borne_loi_maintien de GS1 et GS2 seules (aucune ligne 62 / 62,5 / TRUE pour GS4)",
              list(cel_n(r_fs, "rentes_en_service")[c("statut_calcul", "motif_arret")]$motif_arret,
                   sans_noms(ind_n(r_fs, "borne_loi_maintien")[ind_n(r_fs, "borne_loi_maintien")$poste == "rentes_en_service",
                                                                 c("valeur_retenue", "depassement", "detail")])),
              list("hors_domaine",
                   data.frame(valeur_retenue = c(62, 62), depassement = c(FALSE, FALSE),
                              detail = paste0("usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=",
                                              c("GS1", "GS2")), stringsAsFactors = FALSE)))
r_n4e <- calc_n(b5b_cas_essai("N4e"))
verifier_egal("N4, variante discriminante (§ 5.10 bis) : entrée lue au 2023-04-01 (passage_invalidite, x = 53) : 88 356,0653826344 au plan I5, soit - 2 180,14 face à N4 (entree_invalidite du 2019-02-01 gardée malgré le changement_categorie)",
              list(mt_n(r_n4e, "rentes_en_service", "DN4"), format(dos_n(r_n4e, "rentes_en_service", "DN4")$date_entree_etat),
                   round(mt_n(r_n4e, "rentes_en_service", "DN4") - mt_n(r_n, "rentes_en_service", "DN4"), 2)),
              list(88356.0653826344, "2023-04-01", -2180.14), tolerance = TOL_inv)
# N4 : taux_rente de la catégorie en vigueur (cat2, fixée par le changement_categorie) lu, sans effet
# sur le montant (rapport des taux 1) : absent, arrêt ; celui de cat1 absent, sans effet
sans_taux_n <- function(cat) {
  b <- b5b_base_construite_invalidite_01()
  b$parametres <- b$parametres[!(b$parametres$id_garantie_souscrite == "GS1" & b$parametres$categorie_invalidite %in% cat), ]
  b
}
verifier_egal("N4 (§ 5.2, point 4) : taux_rente de cat2 de GS1 absent : arrêt parametre_non_determine (DN1, plus petit dossier de GS1 en cat2) ; taux_rente de cat1 absent (catégorie de l'ouverture de N4) : résultat identical()",
              list(arret_n(calc_n(sans_taux_n("cat2"))), identical(calc_n(sans_taux_n("cat1"))$provisions, r_n$provisions)),
              list(c("arrete", "parametre_non_determine", "DN1"), TRUE))

section("rentes d'invalidité en service : contrat individuel terminé (#368 ; spécification de B5b, § 4, erratum 0.1.4 ; N7, N7b)")
r_n7f <- calc_n(p = plan_n("fin_contrat"))
r_n7bf <- calc_n(b5b_cas_essai("N7b"), plan_n("fin_contrat"))
r_n7bm <- calc_n(b5b_cas_essai("N7b"), plan_n("maintien"))
verifier_egal("N7 sous fin_contrat (date_fin 2024-12-31, antérieure au premier jour non payé) : aucune tranche transmise au noyau (aucune ligne d'échéancier de DN7), unité valorisée 0, jugement_expert sans code, ligne d'indicateur maintenue ; autres unités identical() au couple I5",
              list(mt_n(r_n7f, "rentes_en_service", "DN7"), sum(r_n7f$echeanciers$cle == "DN7"),
                   dos_n(r_n7f, "rentes_en_service", "DN7")[c("statut_resultat", "hypotheses_defaut")]$statut_resultat,
                   dos_n(r_n7f, "rentes_en_service", "DN7")$hypotheses_defaut, ind_n(r_n7f, "contrat_individuel_termine")$detail,
                   identical(r_n7f$dossiers[r_n7f$dossiers$id_dossier != "DN7", ], r_n$dossiers[r_n$dossiers$id_dossier != "DN7", ])),
              list(0, 0L, "jugement_expert", "", "id_dossier=DN7;id_contrat=CT2;date_fin=2024-12-31;hypothese=fin_contrat", TRUE))
verifier_egal("N7b (date_fin 2027-06-30, dernier jour couvert, M1261) : fin_contrat 14 895,6411248472 ; maintien 36 450,3516677502 (valeur de N7) ; jugement_expert ; une ligne d'indicateur",
              list(mt_n(r_n7bf, "rentes_en_service", "DN7"), mt_n(r_n7bm, "rentes_en_service", "DN7"),
                   dos_n(r_n7bf, "rentes_en_service", "DN7")$statut_resultat, ind_n(r_n7bf, "contrat_individuel_termine")$detail,
                   max(r_n7bf$echeanciers$date[r_n7bf$echeanciers$cle == "DN7"])),
              list(14895.6411248472, 36450.3516677502, "jugement_expert", "id_dossier=DN7;id_contrat=CT2;date_fin=2027-06-30;hypothese=fin_contrat",
                   D("2027-06-30")), tolerance = TOL_inv)
# une ligne d'indicateur par unité et par poste : N7 avec un échu non payé (paiement jusqu'au
# 2025-11-30) est une unité des deux postes
b_n7e <- b5b_base_construite_invalidite_01()
k_n7e <- b_n7e$prestations$id_prestation == "PN7"
b_n7e$prestations$debut_periode[k_n7e] <- D("2025-11-01")
b_n7e$prestations$fin_periode[k_n7e] <- D("2025-11-30")
b_n7e$prestations$date_reglement[k_n7e] <- D("2025-11-30")
b_n7e$prestations$date_saisie[k_n7e] <- D("2025-11-30")
b_n7e$prestations$montant[k_n7e] <- 900
r_n7e <- calc_n(b_n7e)
verifier_egal("#368 : une ligne contrat_individuel_termine par unité et par poste : DN7 avec l'échu de décembre (31 x 30 x 1,01 = 939,30) a une ligne à rentes_en_service et une à arrerages_echus, et le statut jugement_expert aux deux postes",
              list(ind_n(r_n7e, "contrat_individuel_termine")$poste, mt_n(r_n7e, "arrerages_echus", "DN7"),
                   dos_n(r_n7e, "arrerages_echus", "DN7")$statut_resultat),
              list(c("rentes_en_service", "arrerages_echus"), 939.30, "jugement_expert"), tolerance = TOL_inv)
# un dossier à deux rentes, la première non concernée, la seconde concernée (reprise du rang 4b,
# constat C1 d'audit) : N7b sous fin_contrat, rente RN0 ajoutée à DN7 avant RN7 (ouverte à
# l'entrée, 3 650 €/an, payée jusqu'au 2025-12-31, fin_service programmée au 2027-01-01, avant le
# lendemain de date_fin : non concernée) ; la ligne contrat_individuel_termine de DN7 est émise
b_2r <- b5b_cas_essai("N7b")
b_2r$rentes <- rbind(b2_tab("rentes", id_rente = "RN0", id_dossier = "DN7", date_saisie = D("2022-03-02")), b_2r$rentes)
b_2r$evenements <- rbind(b_2r$evenements,
  b5b_ev("EV0O", "SN7", "DN7", "RN0", "ouverture_service", "2022-03-01", "2022-03-03", montant = 3650),
  b5b_ev("EV0F", "SN7", "DN7", "RN0", "fin_service", "2027-01-01", "2025-12-01", motif = "retraite"))
b_2r$prestations <- rbind(b_2r$prestations,
  b2_tab("prestations", id_prestation = "PN0", id_dossier = "DN7", id_rente = "RN0", type_prestation = "arrerage",
         nature_mouvement = "paiement", date_reglement = D("2025-12-31"), debut_periode = D("2025-12-01"),
         fin_periode = D("2025-12-31"), montant = 310, date_saisie = D("2025-12-31")))
r_2r <- calc_n(b_2r, plan_n("fin_contrat"))
v_2r <- ns$vue_a_date(b_2r, A_inv, canoniser_plan(plan_n("fin_contrat"))$donnees, canoniser_plan(plan_n("fin_contrat"))$conventions)
verifier_egal("#368, dossier à deux rentes (RN0 non concernée, en premier ; RN7 concernée) : une ligne contrat_individuel_termine pour DN7 (fin_contrat, date_fin 2027-06-30), DN7 jugement_expert ; RN0 précède RN7 dans rentes_a_date()",
              list(ind_n(r_2r, "contrat_individuel_termine")$detail, dos_n(r_2r, "rentes_en_service", "DN7")$statut_resultat,
                   { x <- ns$rentes_a_date(v_2r, "engagement")$rentes; x$id_rente[x$id_dossier == "DN7"] }),
              list("id_dossier=DN7;id_contrat=CT2;date_fin=2027-06-30;hypothese=fin_contrat", "jugement_expert", c("RN0", "RN7")))
# rente sans fin finie d'un contrat individuel terminé (revue finale, /code-review ; latent avec le
# catalogue, le flux de l'invalidité lisant age_fin_service) : catalogue modifié dont le flux
# rente_periodique de invalidite ne lit que taux_rente, base réduite au cas N7, lue directement par
# .rentes_calcul() : sous fin_contrat, RN7 concernée, vide (fin au lendemain de date_fin, antérieure
# au premier jour non payé), valorisée 0, sans ligne d'échéancier ; sous maintien, fin inchangée
# (aucune fin finie : la loi est lue hors de son domaine, arrêt hors_domaine)
b_vi <- b5b_ajouter_cas(b5b_base_invalidite_vide(), "7", D("1968-07-05"), D("2022-03-01"), 10950, D("2025-12-31"), "GS4")
cat_vi <- catalogue_garanties()
cat_vi$flux$parametres[cat_vi$flux$code_garantie == "invalidite" & cat_vi$flux$type_flux == "rente_periodique"] <- "taux_rente"
noyau_vi <- function(cit) {
  cp <- canoniser_plan(plan_n(cit))
  v <- ns$vue_a_date(b_vi, A_inv, cp$donnees, cp$conventions)
  rt <- ns$resoudre_tables(ns$.tables_plan_eclatees(cp$tables), par_identifiant(tb_n), ns$.usages_exiges(ns$.postes_plan(cp, cat_n), cp, cat_n))
  x <- ns$.rentes_calcul(v, cp, rt$tables, cat_vi, "invalidite", "rentes_en_service", "rentes_en_service", "arrerages_echus")
  list(x$arret, x$identifiant, x$rentes[c("cle", "valeur_futurs", "valeur_echus", "statut")], x$contrat_individuel$hypothese,
       sum(x$echeancier$cle == "DN7"))
}
verifier_egal("#368, rente sans fin finie (fin NA) d'un contrat individuel terminé : fin_contrat : concernée, vide, valorisée 0, jugement_expert, sans ligne d'échéancier ; maintien : arrêt hors_domaine (DN7), fin inchangée",
              list(noyau_vi("fin_contrat"), noyau_vi("maintien")[1:2]),
              list(list(NA_character_, NA_character_,
                        data.frame(cle = "DN7", valeur_futurs = 0, valeur_echus = 0, statut = "jugement_expert", stringsAsFactors = FALSE),
                        "fin_contrat", 0L),
                   list("hors_domaine", "DN7")))
p_sans_cit <- plan_n()
p_sans_cit$conventions$contrat_individuel_termine <- NULL
p_sans_age <- plan_n()
p_sans_age$postes$invalidite$rentes_en_service$parametres$age_entree_d03a <- NULL
chemin_age_n <- "postes$invalidite$rentes_en_service$parametres$age_entree_d03a"
verifier_egal("#368, obligation (refus de lecture R1, rang des indemnités journalières) : conventions$contrat_individuel_termine absente, DN7 concernée : plan_incomplet qui nomme le chemin et le contrat CT2 ; age_entree_d03a et l'entrée absents : refus de D03a d'abord (#356, puis #368)",
              list(refus_n(calc_n(p = p_sans_cit)),
                   refus_n(calc_n(p = { p <- p_sans_age; p$conventions$contrat_individuel_termine <- NULL; p }))),
              list(list("plan_incomplet", "contrats", "date_fin", "CT2", "conventions$contrat_individuel_termine"),
                   list("plan_incomplet", "assures", "date_naissance", "AN6", chemin_age_n)))

section("rentes d'invalidité en service : D03a de l'assuré bénéficiaire (#356 ; spécification de B5b, § 3, § 5.2, point 7, erratum 0.1.5 ; N6)")
b_n6n <- b5b_base_construite_invalidite_01()
b_n6n$assures$date_naissance[b_n6n$assures$id_assure == "AN6"] <- D("1976-10-01")
r_n6n <- calc_n(b_n6n)
verifier_egal("N6 sous H (age_entree_d03a 45) : naissance imputée 1976-10-01 (naissance_imputee_d03a(), seule imputation) ; montants et échéancier de DN6 identical() à ceux de la base où AN6 naît le 1976-10-01, sans code ; code D03a et jugement_expert sous H",
              list(identical(mt_n(r_n, "rentes_en_service", "DN6"), mt_n(r_n6n, "rentes_en_service", "DN6")),
                   identical(r_n$echeanciers[r_n$echeanciers$cle == "DN6", ], r_n6n$echeanciers[r_n6n$echeanciers$cle == "DN6", ]),
                   dos_n(r_n6n, "rentes_en_service", "DN6")[c("statut_resultat", "hypotheses_defaut")]$statut_resultat,
                   format(structure(ns$naissance_imputee_d03a(as.numeric(D("2021-10-01")), 45L), class = "Date"))),
              list(TRUE, TRUE, "exact", "1976-10-01"))
verifier_egal("N6, QB5b-7 (a) : age_entree_d03a absent, une unité concernée : refus de lecture R1 plan_incomplet qui nomme le chemin et l'assuré AN6 ; base sans naissance manquante (N6 née le 1976-10-01) : plan sans age_entree_d03a calculé, valeurs identical()",
              list(refus_n(calc_n(p = p_sans_age)), identical(calc_n(b_n6n, p_sans_age)$provisions, r_n6n$provisions)),
              list(list("plan_incomplet", "assures", "date_naissance", "AN6", chemin_age_n), TRUE))
p_x_n <- plan_n()
p_x_n$donnees$hypotheses <- list()
p_x_n$donnees$exclusions <- lapply(setdiff(ns$FAMILLES_CALCUL, "triangle"), function(f) list(motif = "D03a", famille = f, action = "exclure"))
r_x_n <- calc_n(p = p_x_n)
verifier_egal("N6 sous X (ligne de l'assuré exclue) : unité hors de la population (comme le poste des indemnités journalières) : postes calculés, DN6 absente, total = total de I5 - valeurs de DN6, statut toujours jugement_expert (N7)",
              list(r_x_n$provisions$statut_calcul, "DN6" %in% r_x_n$dossiers$id_dossier,
                   cel_n(r_x_n, "rentes_en_service")$montant, cel_n(r_x_n, "rentes_en_service")$statut_resultat),
              list(rep("calcule", 4L), FALSE, 604187.701613764 - 103125.312251320, "jugement_expert"), tolerance = TOL_inv)
# N6 sur une garantie souscrite propre (GS5 de CT5, copies de GS1 et CT1) : sous X, DN6 hors de la
# population n'émet pas de ligne borne_loi_maintien (revue finale, /code-review) ; sous H, la ligne
# de GS5 est émise
b_x5 <- b5b_base_construite_invalidite_01()
b_x5$contrats <- rbind(b_x5$contrats, transform(b_x5$contrats[b_x5$contrats$id_contrat == "CT1", ], id_contrat = "CT5"))
b_x5$garanties_souscrites <- rbind(b_x5$garanties_souscrites,
                                   transform(b_x5$garanties_souscrites[b_x5$garanties_souscrites$id_garantie_souscrite == "GS1", ],
                                             id_garantie_souscrite = "GS5", id_contrat = "CT5"))
b_x5$parametres <- rbind(b_x5$parametres, transform(b_x5$parametres[b_x5$parametres$id_garantie_souscrite == "GS1", ],
                                                    id_garantie_souscrite = "GS5"))
b_x5$dossiers$id_garantie_souscrite[b_x5$dossiers$id_dossier == "DN6"] <- "GS5"
b_x5$affiliations$id_contrat[b_x5$affiliations$id_assure == "AN6"] <- "CT5"
gs_borne <- function(r) {
  x <- ind_n(r, "borne_loi_maintien")
  sub("^.*id_garantie_souscrite=", "", x$detail[x$poste == "rentes_en_service"])
}
r_x5 <- calc_n(b_x5, p_x_n)
verifier_egal("§ 2.5, N6 sous X sur sa garantie souscrite propre GS5 : postes calculés, DN6 absente, lignes borne_loi_maintien de GS1, GS2, GS4 (aucune de GS5) ; sous H : GS1, GS2, GS4, GS5",
              list(r_x5$provisions$statut_calcul, "DN6" %in% r_x5$dossiers$id_dossier, gs_borne(r_x5), gs_borne(calc_n(b_x5))),
              list(rep("calcule", 4L), FALSE, c("GS1", "GS2", "GS4"), c("GS1", "GS2", "GS4", "GS5")))
# plan (§ 5.2, point 7, erratum 0.1.5) : ecart_age_conjoint non exigé pour une garantie dont l'état
# payeur a l'individu assure (plan I4 : D03a `regle` des déclarations de v1-modeste-08, sans
# ecart_age_conjoint) ; age_entree_d03a refusé pour un poste vap_rente d'une garantie de bénéficiaire
# non assuré
p_rc <- b4_plan_rentes(A_inv, b4_tables_rentes(), b4_declarations_rentes(), "tous")
p_rc$postes$rente_conjoint$rentes_en_service$parametres$age_entree_d03a <- 45L
verifier_egal("plan : age_entree_d03a pour rente_conjoint : entrée inconnue du schéma (plan_invalide) ; plan I4 (D03a regle, sans ecart_age_conjoint ni age_entree_d03a) : valide",
              list(tryCatch({ canoniser_plan(p_rc); NULL }, refus_provie = function(e) list(e$motif, conditionMessage(e))),
                   is.list(canoniser_plan(entrees_couple(match("I4", COUPLES_REFERENCE$couple))$plan))),
              list(list("plan_invalide", "plan : postes$rente_conjoint$rentes_en_service$parametres$age_entree_d03a : entr\u00e9e inconnue du sch\u00e9ma"),
                   TRUE))

section("rentes d'invalidité en service : sortie sans motif (M1269) et sinistres sans rente en service (§ 5.3, erratum 0.1.5 (b))")
# M1269 : sortie de SN9 (N9, aucune prestation sur le sinistre) le 2025-12-15 sans motif, D05
# déclarée en signalement (la ligne est gardée : cause sortie_sans_motif de l'automate ; un motif
# hors de la liste, ou absent sur un sinistre payé, est refusé en portée ligne) : sortie absorbante
# à sa date, termes échus seuls (35 jours, du 2025-11-10 au 2025-12-14, à 60 €), jugement_expert,
# une ligne sortie_sans_motif par sinistre
b_ssm <- b5b_base_construite_invalidite_01()
b_ssm$evenements <- rbind(b_ssm$evenements, b5b_ev("EVS9", "SN9", NA, NA, "sortie", "2025-12-15", "2025-12-16"))
p_ssm <- plan_n()
p_ssm$donnees$hypotheses <- c(p_ssm$donnees$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
  list(motif = "D05", referentiel = r, poste = "tous", valeur = "signalement")))
r_ssm <- calc_n(b_ssm, p_ssm)
verifier_egal("M1269 : sortie sans motif de SN9 le 2025-12-15 : DN9 rentes_en_service 0, arrerages_echus 35 x 60 x 1,01 = 2 121, jugement_expert aux deux postes, sans code ; etat NA (non déterminé par l'automate), date d'entrée 2025-12-15 ; une ligne sortie_sans_motif (SN9) ; aucune ligne d'échéancier future de DN9 ; autres unités identical() au couple I5",
              list(mt_n(r_ssm, "arrerages_echus", "DN9"),
                   r_ssm$dossiers$statut_resultat[r_ssm$dossiers$id_dossier == "DN9"], r_ssm$dossiers$hypotheses_defaut[r_ssm$dossiers$id_dossier == "DN9"],
                   unique(r_ssm$dossiers$etat[r_ssm$dossiers$id_dossier == "DN9"]),
                   unique(format(r_ssm$dossiers$date_entree_etat[r_ssm$dossiers$id_dossier == "DN9"])),
                   ind_n(r_ssm, "sortie_sans_motif")[c("poste", "valeur_regle", "valeur_retenue", "depassement", "detail")],
                   sum(r_ssm$echeanciers$cle == "DN9" & r_ssm$echeanciers$date > A_inv),
                   identical(r_ssm$dossiers[r_ssm$dossiers$id_dossier != "DN9", ], r_n$dossiers[r_n$dossiers$id_dossier != "DN9", ])),
              list(2121, rep("jugement_expert", 2L), c("", ""), NA_character_, "2025-12-15",
                   data.frame(poste = "rentes_en_service", valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = NA,
                              detail = "id_sinistre=SN9;date_sortie=2025-12-15", stringsAsFactors = FALSE), 0L, TRUE), tolerance = TOL_inv)
# zéro exact par construction (somme vide : aucune ligne d'échéancier de DN9 à ce poste)
verifier_egal("M1269 : sortie sans motif de SN9 : DN9 rentes_en_service nul exact", mt_n(r_ssm, "rentes_en_service", "DN9"), 0)
# erratum 0.1.5 (b) : rente non ouverte (ouverture_service de RN1 retirée) ; rente éteinte
# (fin_service de RN1, motif autre) alors que l'automate rend invalidite. Depuis le rang 3b de B5f
# (spécification de B5f, § 4.12, QB5f-16) : la rente non ouverte est valorisée par le poste
# rentes_a_constituer (S1), sans ligne ; la rente éteinte y a une ligne invalidite_sans_rente_en_service
# (cause rente_eteinte_etat_payeur) ; le poste rentes_en_service n'émet plus l'indicateur
b_no <- b5b_base_construite_invalidite_01()
b_no$evenements <- b_no$evenements[b_no$evenements$id_evenement != "EV1O", ]
b_no$prestations <- b_no$prestations[b_no$prestations$id_prestation != "PN1", ]
b_et <- b5b_base_construite_invalidite_01()
b_et$evenements <- rbind(b_et$evenements, b5b_ev("EVF1", "SN1", "DN1", "RN1", "fin_service", "2025-11-30", "2025-12-02", motif = "autre"))
verifier_egal("§ 5.3, erratum 0.1.5 (b), et spécification de B5f, § 4.12 (rang 3b, QB5f-16) : RN1 non ouverte : DN1 hors des postes rentes_en_service et arrerages_echus, unité S1 (rente_non_ouverte) du poste rentes_a_constituer, aucune ligne invalidite_sans_rente_en_service ; RN1 éteinte sous l'état invalidite : DN1 sans unité, une ligne du poste rentes_a_constituer (DN1, cause rente_eteinte_etat_payeur) ; DN11 valorisée, sans ligne",
              lapply(list(b_no, b_et), function(b) {
                r <- calc_n(b)
                x <- ind_n(r, "invalidite_sans_rente_en_service")
                list(x$poste, x$detail, r$dossiers$poste[r$dossiers$id_dossier == "DN1"], r$dossiers$etat[r$dossiers$id_dossier == "DN1"])
              }),
              list(list(character(0), character(0), "rentes_a_constituer", "rente_non_ouverte"),
                   list("rentes_a_constituer", "id_dossier=DN1;id_sinistre=SN1;cause=rente_eteinte_etat_payeur", character(0),
                        character(0))))

# ligne sortie_sans_motif quelle que soit la règle de taux (revue finale, /code-review) : catalogue
# modifié dont la garantie invalidite n'est pas d'une famille de FAMILLES_ANC_143_12 (règle du tarif,
# taux_technique_tarif 1 % renseigné), lu directement par .rentes_calcul() : même ligne, à la suite
# de tarif_vie et A132_1 ; aucune ligne invalidite_sans_rente_en_service sous l'une ou l'autre règle
# (émission par .rentes_calcul() retirée au rang 3b de B5f, spécification de B5f, § 4.12, QB5f-16)
b_tt <- b_ssm
b_tt$garanties_souscrites$taux_technique_tarif <- 0.01
cp_tt <- canoniser_plan(p_ssm)
v_tt <- ns$vue_a_date(b_tt, A_inv, cp_tt$donnees, cp_tt$conventions)
rt_tt <- ns$resoudre_tables(ns$.tables_plan_eclatees(cp_tt$tables), par_identifiant(tb_n),
                            ns$.usages_exiges(ns$.postes_plan(cp_tt, cat_n), cp_tt, cat_n))
cat_tt <- cat_n
cat_tt$garanties$famille_garanties[cat_tt$garanties$code_garantie == "invalidite"] <- "famille_hors_143_12"
ind_tt <- function(ct) {
  x <- ns$.rentes_calcul(v_tt, cp_tt, rt_tt$tables, ct, "invalidite", "rentes_en_service", "rentes_en_service", "arrerages_echus")
  list(x$arret, x$indicateurs$regle, x$indicateurs$detail[x$indicateurs$regle %in% c("invalidite_sans_rente_en_service", "sortie_sans_motif")])
}
verifier_egal("M1269 sous la règle du tarif (garantie hors de FAMILLES_ANC_143_12) : ligne sortie_sans_motif (SN9) émise après tarif_vie et A132_1, comme sous la règle de 143-12 ; aucune ligne invalidite_sans_rente_en_service émise par .rentes_calcul() (spécification de B5f, § 4.12, rang 3b)",
              list(ind_tt(cat_tt), ind_tt(cat_n)),
              list(list(NA_character_, c(rep("tarif_vie", 3L), rep("A132_1", 6L), "sortie_sans_motif"),
                        "id_sinistre=SN9;date_sortie=2025-12-15"),
                   list(NA_character_, "sortie_sans_motif", "id_sinistre=SN9;date_sortie=2025-12-15")))

section("rentes d'invalidité en service : couple I4 (v1-modeste-08, loi maintien_invalidite_vraie_v1_08 ; § 5.8, § 5.9)")
e_i4 <- entrees_couple(match("I4", COUPLES_REFERENCE$couple))
r_i4 <- calculer_couple(e_i4)
p_i4 <- function(taux) {
  p <- e_i4$plan
  p$taux$invalidite$rentes_en_service$comptes_sociaux <- taux
  p$frais$invalidite$rentes_en_service$comptes_sociaux$taux_chargement_gestion <- 0
  p$frais$invalidite$arrerages_echus$comptes_sociaux$taux_chargement_psap <- 0
  p
}
r_i4_0 <- calculer_provisions(e_i4$base, p_i4(0), e_i4$tables)
r_i4_15 <- calculer_provisions(e_i4$base, p_i4(0.015), e_i4$tables)
verifier_egal("§ 5.9, prototype M7 retrouvé par le poste (RE004, DO0113, 2025-12-31, frais 0) : termes futurs 204 445,967539 au taux 0 et 186 325,686603 au taux 1,5 % (six décimales du prototype) ; échus 19 600 x 92 / 365 (le prototype lit le paiement arrondi, 4 940,27)",
              list(mt_n(r_i4_0, "rentes_en_service", "DO0113"), mt_n(r_i4_15, "rentes_en_service", "DO0113"),
                   mt_n(r_i4_0, "arrerages_echus", "DO0113")),
              list(204445.967539, 186325.686603, 19600 * 92 / 365), tolerance = 1e-11)
verifier_egal("§ 5.9, couple I4 (taux 1,5 %, frais 1 % aux deux postes) : provision totale = (futurs à 1,5 % + échus) x 1,01, statut exact ; une unité DO0113 aux deux postes, etat invalidite, entrée 2022-07-31 (M1270) ; loi constante en âge (maintien_invalidite_vraie_v1_08, § 5.8 : 734 cellules, borne 62)",
              list(cel_n(r_i4, "total")$montant, cel_n(r_i4, "total")$statut_resultat, r_i4$dossiers$id_dossier, unique(r_i4$dossiers$etat),
                   unique(format(r_i4$dossiers$date_entree_etat)), nrow(b5b_maintien_invalidite_vraie_v1_08()),
                   e_i4$tables$maintien_invalidite_vraie_v1_08$origine$borne),
              list((mt_n(r_i4_15, "rentes_en_service", "DO0113") + mt_n(r_i4_0, "arrerages_echus", "DO0113")) * 1.01, "exact",
                   c("DO0113", "DO0113"), "invalidite", "2022-07-31", 734L, 62L), tolerance = 1e-12)
verifier_egal("§ 2.5 (reprise du rang 4b, Q2 d'actuary) : couple I4 : une seule ligne borne_loi_maintien, celle de GS012 (garantie souscrite du seul dossier qui a une rente dans la population, DO0113 ; les dossiers DO0058 et DO0136, rentes éteintes par fin_service retraite, n'en émettent pas)",
              ind_n(r_i4, "borne_loi_maintien")[c("valeur_regle", "valeur_retenue", "depassement", "detail")],
              data.frame(valeur_regle = 62, valeur_retenue = 62, depassement = FALSE,
                         detail = "usage=maintien_invalidite;identifiant=maintien_invalidite_vraie_v1_08;id_garantie_souscrite=GS012",
                         stringsAsFactors = FALSE))

section("rentes d'invalidité à constituer : seule écriture du montant reconstitué et population de l'assuré (#392, rang 3a ; spécification de B5f, § 4)")
# Appels directs de .rentes_constituer_calcul() sur le catalogue livré (ligne
# invalidite,rentes_a_constituer de la § 4.1 et ses lignes de lectures.csv depuis le rang 3b ; au
# rang 3a, sur une copie altérée du catalogue qui les portait en mémoire) ; plan I5 canonique, dont
# le poste (§ 4.13 : origine_survie arrete, debut_service entree_etat, taux 2,5 %, frais 1 % et 1 %).
# Valeurs en dur du § 5.3 (M5 et M8, chemin indépendant, R base sans provie), tolérance 1e-10.
cat_c3 <- cat_n
cp_c3 <- function(part = NULL, debut = "entree_etat") {
  cp <- canoniser_plan(plan_n())
  par <- list(origine_survie = "arrete", debut_service = debut)
  if (!is.null(part)) par$part_securite_sociale_invalidite <- part
  cp$postes$invalidite$rentes_a_constituer <- list(methode = "vap_rente_reconstituee", parametres = par)
  cp$taux$invalidite$rentes_a_constituer <- list(comptes_sociaux = 0.025)
  cp$frais$invalidite$rentes_a_constituer <- list(comptes_sociaux = list(taux_chargement_gestion = 0.01, taux_chargement_psap = 0.01))
  cp
}
constituer_c3 <- function(b, cp = cp_c3(), modif = identity) {
  v <- modif(ns$vue_a_date(b, A_inv, cp$donnees, cp$conventions))
  ns$.rentes_constituer_calcul(v, cp, rt_n$tables, cat_c3, "invalidite", "rentes_a_constituer")
}
valeurs_c3 <- function(x) {
  rr <- x$calc$rentes
  list(x$arret, x$unites$cle, x$unites$etat, format(x$unites$date_entree_etat), rr$id_rente, rr$valeur_futurs, rr$valeur_echus,
       rr$valeur_futurs + rr$valeur_echus, rr$statut)
}
x_c3 <- constituer_c3(b5b_base_construite_invalidite_01())
verifier_egal("§ 4.2, § 5.3 (F1 = N11) : I5, population de l'assuré : DN11 seule (S2a, dossier_sans_rente, ouvert le 2025-10-02), N1 à N9 ayant une rente en service ; futurs 123 970,2590902101, échus 4 646,00 (92 j x 50 x 1,01), valeur de l'unité 128 616,2590902101 (M5), exact",
              valeurs_c3(x_c3),
              list(NA_character_, "DN11", "dossier_sans_rente", "2025-10-02", "DN11\rassure", 123970.2590902101, 4646,
                   128616.2590902101, "exact"), tolerance = TOL_inv)
verifier_egal("§ 4.6 : DN11 : lignes du noyau 394, dont 6 échues (octobre à décembre 2025, rente et frais) ; première échéance le 2025-10-31 (31 j x 50 = 1 550 ; frais 15,50), départ au jour de l'entrée dans l'état payeur (entree_etat)",
              list(nrow(x_c3$calc$echeancier), sum(x_c3$calc$echeancier$echu), format(x_c3$calc$echeancier$date[1:2]),
                   x_c3$calc$echeancier$flux[1:2]),
              list(394L, 6L, c("2025-10-31", "2025-10-31"), c(15.5, 1550)))
# S1 : rente de DN11 saisie, jamais ouverte (aucun ouverture_service) : même rente, même valeur
b_s1c3 <- b5b_base_construite_invalidite_01()
b_s1c3$rentes <- rbind(b_s1c3$rentes, b2_tab("rentes", id_rente = "RN11", id_dossier = "DN11", date_saisie = D("2025-10-05")))
verifier_egal("§ 4.2, S1 : rente RN11 de DN11 saisie le 2025-10-05, non ouverte : unité rente_non_ouverte, date de saisie, valeur de F1 (128 616,2590902101)",
              valeurs_c3(constituer_c3(b_s1c3)),
              list(NA_character_, "DN11", "rente_non_ouverte", "2025-10-05", "RN11", 123970.2590902101, 4646, 128616.2590902101, "exact"),
              tolerance = TOL_inv)
# hors de la population : sinistre sorti de l'invalidité (reprise du travail au 2025-12-15) ; dossier
# qui a une rente en service et une rente non ouverte (limite du § 4.2 : non valorisée)
b_soc3 <- b5b_base_construite_invalidite_01()
b_soc3$evenements <- rbind(b_soc3$evenements, b5b_ev("EVS11", "SN11", NA, NA, "sortie", "2025-12-15", "2025-12-16", motif = "reprise_travail"))
b_voc3 <- b5b_base_construite_invalidite_01()
b_voc3$rentes <- rbind(b_voc3$rentes, b2_tab("rentes", id_rente = "RN1B", id_dossier = "DN1", date_saisie = D("2025-06-01")))
verifier_egal("§ 4.2, § 4.3, § 4.12 (E14 (v)) : SN11 sortie de l'invalidité au 2025-12-15 sans rente ouverte : aucune unité, ligne invalidite_sans_rente_en_service du poste (cause=sortie_sans_rente_ouverte) ; DN1 (rente en service) et RN1B non ouverte : DN1 hors de la population, sans ligne, DN11 seule",
              list(nrow(constituer_c3(b_soc3)$unites), constituer_c3(b_soc3)$indicateurs[c("regle", "poste", "depassement", "detail")],
                   constituer_c3(b_voc3)$unites$cle, nrow(constituer_c3(b_voc3)$indicateurs)),
              list(0L, data.frame(regle = "invalidite_sans_rente_en_service", poste = "rentes_a_constituer", depassement = TRUE,
                                  detail = "id_dossier=DN11;id_sinistre=SN11;cause=sortie_sans_rente_ouverte", stringsAsFactors = FALSE),
                   "DN11", 0L))
# partition avec la provision d'invalidité en attente (§ 4.2, hypothèse à constater) : un dossier de
# chaque garantie (incapacite GS6, invalidite GS1) sur SN11 (invalidité) et sur SN12 (incapacité dès
# le 2025-06-01) ; l'automate rend le même état d'un sinistre aux deux appels, et la population ne
# retient que l'état invalidite
b_pa <- b5b_base_construite_invalidite_01()
b_pa$garanties_souscrites <- rbind(b_pa$garanties_souscrites,
                                   transform(b_pa$garanties_souscrites[b_pa$garanties_souscrites$id_garantie_souscrite == "GS1", ],
                                             id_garantie_souscrite = "GS6", code_garantie = "incapacite"))
b_pa <- b5b_ajouter_cas(b_pa, "12", D("1980-02-02"), D("2026-06-01"), NA, NA, "GS1")
b_pa$evenements <- b_pa$evenements[b_pa$evenements$id_evenement != "EV12B", ]
b_pa$dossiers$date_ouverture[b_pa$dossiers$id_dossier == "DN12"] <- D("2025-06-06")
b_pa$dossiers <- rbind(b_pa$dossiers, b2_tab("dossiers", id_dossier = c("DI11", "DI12"), id_sinistre = c("SN11", "SN12"),
                                             id_garantie_souscrite = "GS6", date_ouverture = D(c("2024-10-06", "2025-06-06"))))
v_pa <- ns$vue_a_date(b_pa, A_inv, cp_c3()$donnees, cp_c3()$conventions)
etat_pa <- function(g) {
  e <- ns$etats_a_date(v_pa, g, "engagement")
  e <- e[e$id_sinistre %in% c("SN11", "SN12"), , drop = FALSE]
  e <- e[order(e$id_sinistre, method = "radix"), , drop = FALSE]
  list(e$id_sinistre, e$etat, format(e$date_entree_etat))
}
verifier_egal("§ 4.2, partition : etats_a_date() rend le même état et la même date d'entrée pour SN11 (invalidite, 2025-10-01) et SN12 (incapacite, 2025-06-01) sous incapacite et sous invalidite ; rentes à constituer : DN11 seule (DN12, sinistre en incapacité, hors de la population)",
              list(etat_pa("incapacite"), etat_pa("invalidite"), constituer_c3(b_pa)$unites$cle),
              list(list(c("SN11", "SN12"), c("invalidite", "incapacite"), c("2025-10-01", "2025-06-01")),
                   list(c("SN11", "SN12"), c("invalidite", "incapacite"), c("2025-10-01", "2025-06-01")), "DN11"))
# déduction de la sécurité sociale (§ 4.5 ; F5) : version GS5 (copie de GS1 sous
# deduction_securite_sociale, contrat CT5) ; né le 1978-07-01, passage cat2 le 2025-07-01 ; part 0,3
b_f5 <- b5b_base_construite_invalidite_01()
b_f5$contrats <- rbind(b_f5$contrats, transform(b_f5$contrats[b_f5$contrats$id_contrat == "CT1", ], id_contrat = "CT5"))
b_f5$garanties_souscrites <- rbind(b_f5$garanties_souscrites,
                                   transform(b_f5$garanties_souscrites[b_f5$garanties_souscrites$id_garantie_souscrite == "GS1", ],
                                             id_garantie_souscrite = "GS5", id_contrat = "CT5", regle_complement = "deduction_securite_sociale"))
p_f5 <- b_f5$parametres[b_f5$parametres$id_garantie_souscrite == "GS1", ]
p_f5$id_garantie_souscrite <- "GS5"
b_f5$parametres <- rbind(b_f5$parametres, p_f5)
b_f5 <- b5b_ajouter_cas(b_f5, "F5", D("1978-07-01"), D("2025-07-01"), NA, NA, "GS5")
x_f5 <- constituer_c3(b_f5, cp_c3(0.3))
verifier_egal("§ 4.5, § 5.3 (F5) : déduction de la part de la sécurité sociale (0,5 - 0,3 = 0,2, soit 20 € par jour) : futurs 46 901,9462725214, échus 3 716,80 (184 j x 20 x 1,01), valeur 50 618,7462725214 (M8), jugement_expert ; DN11 inchangée",
              lapply(valeurs_c3(x_f5)[-c(1, 3, 4)], function(z) z[2:1]),
              list(c("DNF5", "DN11"), c("DNF5\rassure", "DN11\rassure"), c(46901.9462725214, 123970.2590902101), c(3716.80, 4646),
                   c(50618.7462725214, 128616.2590902101), c("jugement_expert", "exact")), tolerance = TOL_inv)
x_f5r <- constituer_c3(b_f5)
verifier("§ 4.11 (E5) : F5 sans part_securite_sociale_invalidite : aucun arrêt, refus de lecture R1 plan_incomplet qui nomme postes$invalidite$rentes_a_constituer$parametres$part_securite_sociale_invalidite et le dossier DNF5",
         is.na(x_f5r$arret) && identical(refus_n(x_f5r$refus())[c(1L, 5L)],
                                          list("plan_incomplet", "postes$invalidite$rentes_a_constituer$parametres$part_securite_sociale_invalidite")) &&
           identical(refus_n(x_f5r$refus())[[4L]], "DNF5"))
# seule écriture du montant (§ 4.5) : .montant_rente_reconstitue(assiette, tx, 1) identique au bit près
# à assiette x tx pour tx dans [0, 1] et pour tx manquant (résultat exact : 1 x max(0, tx - 0) = tx) ;
# tx < 0 en diffère (0 contre un montant négatif), mais n'atteint pas le calcul : le domaine de
# parametres.valeur (≥ 0) est refusé par D09 (traitement R), qui arrête tout poste qui lit la ligne
tirage_c3 <- ns$avec_graine(1L, list(assiette = runif(1e5, 0, 2e5), tx = c(0, 1, runif(1e5 - 2))))
verifier_egal("§ 4.5 : .montant_rente_reconstitue(assiette, tx, 1) identique à assiette x tx sur 10^5 tirages (tx dans [0, 1], 0 et 1 compris) et pour tx manquant",
              list(mapply(function(s, t) ns$.montant_rente_reconstitue(s, t, 1), tirage_c3$assiette, tirage_c3$tx),
                   ns$.montant_rente_reconstitue(36500, NA_real_, 1)),
              list(tirage_c3$assiette * tirage_c3$tx, 36500 * NA_real_))
b_neg <- b5b_base_construite_invalidite_01()
b_neg$parametres$valeur[b_neg$parametres$id_garantie_souscrite == "GS1" & b_neg$parametres$categorie_invalidite %in% "cat2"] <- -0.1
x_neg <- constituer_c3(b_neg)
verifier_egal("§ 4.5 : taux_rente négatif (cat2 de GS1 à -0,1) : .montant_rente_reconstitue() rendrait 0 au lieu de -3 650, mais le poste est arrêté D09 sur DN11 avant tout calcul",
              list(ns$.montant_rente_reconstitue(36500, -0.1, 1), 36500 * -0.1, x_neg$arret, x_neg$identifiant), list(0, -3650, "D09", "DN11"))
verifier("§ 4.6 : debut_service autre que entree_etat pour un bénéficiaire assuré (plan qui aurait échappé à la validation) : erreur interne",
         grepl("^erreur interne de provie : \\.rentes_constituer_calcul\\(\\) : debut_service mois_suivant_survenance sans branche de calcul pour un b.{1,8}n.{1,8}ficiaire assur.{1,8} \\(plan valid.{1,8}\\)$",
               tryCatch({ constituer_c3(b5b_base_construite_invalidite_01(), cp_c3(debut = "mois_suivant_survenance")); "" },
                        error = function(e) conditionMessage(e))))

section("rentes d'invalidité à constituer : erratum 0.1.4 de la spécification de B5f (QB5f-14 à QB5f-21 (a) ; essais E11 à E17, § 5.4)")
# Mêmes appels directs que la section précédente. Valeurs en dur du § 5.4 (prototype M11 à M13
# d'actuary ; calcul à la main : jours dus x 50 x 1,01).
ev_c3 <- function(b, ...) { b$evenements <- rbind(b$evenements, ...); b }
deces_c3 <- function(b, date, survenance = date) {
  b$sinistres <- rbind(b$sinistres, b2_tab("sinistres", id_sinistre = "SD11", id_assure = "AN11", nature_sinistre = "deces",
                                           date_survenance = D(survenance), date_declaration = D(date), date_instruction = D(date),
                                           canal_declaration = "assure", cause = "maladie", gestionnaire = "interne", date_saisie = D(date)))
  b
}
s1_c3 <- function(b, id = "RN11", saisie = "2025-10-05") {
  b$rentes <- rbind(b$rentes, b2_tab("rentes", id_rente = id, id_dossier = "DN11", date_saisie = D(saisie)))
  b
}
b0_c3 <- b5b_base_construite_invalidite_01()
ind_c3 <- function(x) x$indicateurs$detail
# QB5f-14 (a), E12 : décès connu de l'assuré lu comme un fait, fin exclusive au jour du décès
# (prorata_presence), exact, sans code ; D07a sans effet
h_c3 <- function(m, r, v) list(motif = m, referentiel = r, poste = "tous", valeur = v)
dcl_d07a <- b5b_declarations_construite()
dcl_d07a$hypotheses <- c(dcl_d07a$hypotheses, list(h_c3("D07a", "comptes_sociaux", "regle"), h_c3("D07a", "solvabilite_2", "signalement")))
cp_d07a <- cp_c3()
cp_d07a$donnees <- canoniser_plan(b5b_plan_invalidite("invalidite_construite", A_inv, tb_n, dcl_d07a, "tous"))$donnees
r524 <- lapply(list(constituer_c3(deces_c3(b0_c3, "2025-11-20")), constituer_c3(deces_c3(b0_c3, "2025-11-20"), cp_d07a),
                    constituer_c3(deces_c3(s1_c3(b0_c3), "2025-11-20"))),
               function(x) list(x$calc$rentes$valeur_futurs, x$calc$rentes$valeur_echus, x$calc$rentes$statut,
                                x$calc$rentes$codes_futurs, x$calc$rentes$codes_echus, x$unites$codes))
verifier_egal("§ 4.7, E12 : décès de AN11 le 2025-11-20 : échus du 2025-10-01 au 2025-11-19, 50 j x 50 x 1,01 = 2 525,00, aucun terme futur, exact, sans code (avant : 128 616,2590902102) ; même valeur sous D07a regle déclarée, et en S1 (RN11 saisie le 2025-10-05)",
              lapply(r524, `[`, -1L), rep(list(list(2525, "exact", "", "", "")), 3L), tolerance = TOL_inv)
# zéros exacts par construction (somme vide : aucune ligne d'échéancier future)
verifier_egal("§ 4.7, E12 : décès de AN11 le 2025-11-20 : aucun terme futur (0 exact)", lapply(r524, `[[`, 1L), rep(list(0), 3L))
r530 <- lapply(c("2025-10-01", "2025-09-15", "2025-12-31", "2026-01-15"), function(d) {
  x <- constituer_c3(deces_c3(b0_c3, d))
  list(x$unites$cle, x$calc$rentes$valeur_futurs + x$calc$rentes$valeur_echus)
})
verifier_egal("§ 4.7, E12, variantes : décès le 2025-10-01 (= entrée) ou le 2025-09-15 : 0, unité gardée ; le 2025-12-31 (= A) : 91 j, 4 595,50 ; le 2026-01-15 (après A) : non lu, 128 616,2590902102",
              r530[-(1:2)], list(list("DN11", 4595.50), list("DN11", 128616.2590902101)), tolerance = TOL_inv)
# zéros exacts par construction (aucun échéancier), unité gardée
verifier_egal("§ 4.7, E12 : décès à l'entrée ou avant : DN11 à 0 exact", r530[1:2], rep(list(list("DN11", 0)), 2L))
b_dnd <- deces_c3(b0_c3, "2025-11-20", "1800-01-01")
v_dnd <- ns$vue_a_date(b_dnd, A_inv, cp_c3()$donnees, cp_c3()$conventions)
dd_dnd <- ns$indemnites_a_date(v_dnd, "engagement")$dossiers
verifier_egal("§ 4.7, E12 : survenance du sinistre décès refusée de portée ligne (1800-01-01) : indemnites_a_date() rend date_deces_connu NA et deces_non_determine TRUE pour DN11 (FALSE ailleurs) ; poste arrêté parametre_non_determine, DN11 (avant : 128 616,2590902102)",
              list(dd_dnd$date_deces_connu[dd_dnd$id_dossier == "DN11"], dd_dnd$deces_non_determine[dd_dnd$id_dossier == "DN11"],
                   any(dd_dnd$deces_non_determine[dd_dnd$id_dossier != "DN11"]), constituer_c3(b_dnd)[c("arret", "identifiant")]),
              list(as.Date(NA), TRUE, FALSE, list(arret = "parametre_non_determine", identifiant = "DN11")))
# QB5f-15 (a), E13 : état non déterminé de SN11
dcl_d02a <- b5b_declarations_construite()
dcl_d02a$hypotheses <- c(dcl_d02a$hypotheses, list(h_c3("D02a", "comptes_sociaux", "regle"), h_c3("D02a", "solvabilite_2", "regle")))
cp_d02a <- cp_c3()
cp_d02a$donnees <- canoniser_plan(b5b_plan_invalidite("invalidite_construite", A_inv, tb_n, dcl_d02a, "tous"))$donnees
b_e13i <- b0_c3
b_e13i$evenements$date_effet[b_e13i$evenements$id_evenement == "EV11A"] <- D("2024-10-05")
b_e13ii <- b0_c3
b_e13ii$evenements <- b_e13ii$evenements[!(b_e13ii$evenements$id_evenement %in% c("EV11A", "EV11B")), ]
b_e13iii <- ev_c3(b0_c3, b5b_ev("EVS11", "SN11", NA, NA, "sortie", "2025-11-15", "2025-11-16"),
                  b5b_ev("EVR11", "SN11", NA, NA, "rechute", "2025-12-01", "2025-12-02"))
b_e13iv <- ev_c3(b0_c3, b5b_ev("EVS11", "SN11", NA, NA, "sortie", "2025-12-15", "2025-12-16"))
cause_c3 <- function(b, cp = cp_c3()) {
  v <- ns$vue_a_date(b, A_inv, cp$donnees, cp$conventions)
  nd <- attr(ns$etats_a_date(v, "invalidite", "engagement"), "etats_non_determines")
  nd$cause[nd$id_dossier == "DN11"]
}
verifier_egal("§ 4.2, § 4.11, E13 : état de SN11 non déterminé, causes date_inconnue (D02a sous H), sans_entree, rechute_apres_sortie_sans_motif : arrêt parametre_non_determine, DN11 (avant : hors population, aucun signal) ; sortie sans motif : hors population, ligne cause=sortie_sans_motif",
              list(cause_c3(b_e13i, cp_d02a), constituer_c3(b_e13i, cp_d02a)[c("arret", "identifiant")],
                   cause_c3(b_e13ii), constituer_c3(b_e13ii)[c("arret", "identifiant")],
                   cause_c3(b_e13iii), constituer_c3(b_e13iii)[c("arret", "identifiant")],
                   cause_c3(b_e13iv), nrow(constituer_c3(b_e13iv)$unites), ind_c3(constituer_c3(b_e13iv))),
              list("date_inconnue", list(arret = "parametre_non_determine", identifiant = "DN11"),
                   "sans_entree", list(arret = "parametre_non_determine", identifiant = "DN11"),
                   "rechute_apres_sortie_sans_motif", list(arret = "parametre_non_determine", identifiant = "DN11"),
                   "sortie_sans_motif", 0L, "id_dossier=DN11;id_sinistre=SN11;cause=sortie_sans_motif"))
# QB5f-16, E11 et E14 : causes de l'indicateur du poste, une ligne par dossier
b_e11 <- ev_c3(s1_c3(b0_c3), b5b_ev("EVF11", "SN11", "DN11", "RN11", "fin_service", "2025-11-30", "2025-12-01", motif = "autre"))
b_e14i <- ev_c3(b0_c3, b5b_ev("EVC11", "SN11", "DN11", NA, "cloture_dossier", "2025-11-30", "2025-12-01", motif = "refus"))
b_e14ii <- s1_c3(b0_c3)
exclure_rn11 <- function(v) { v$exclu$engagement$rentes[b_e14ii$rentes$id_rente == "RN11"] <- TRUE; v }
dcl_x <- b5b_declarations_construite()
dcl_x$hypotheses <- Filter(function(x) x$motif != "D03a", dcl_x$hypotheses)
dcl_x$exclusions <- c(dcl_x$exclusions, lapply(setdiff(ns$FAMILLES_CALCUL, "triangle"), function(f) list(motif = "D03a", famille = f, action = "exclure")))
cp_x <- cp_c3()
cp_x$donnees <- canoniser_plan(b5b_plan_invalidite("invalidite_construite", A_inv, tb_n, dcl_x, "tous"))$donnees
b_e14iii <- b0_c3
b_e14iii$assures$date_naissance[b_e14iii$assures$id_assure == "AN11"] <- NA
verifier_egal("§ 4.12, E11 et E14 : RN11 éteinte (fin_service) sous l'état invalidite : cause=rente_eteinte_etat_payeur ; DN11 clos (cloture_dossier) : cause=dossier_clos ; RN11 non ouverte de ligne exclue : cause=rente_non_ouverte_exclue ; AN11 sans naissance sous D03a X : cause=assure_exclu ; F1 (DN11 valorisée) : aucune ligne ; aucune unité dans les quatre premiers cas",
              list(ind_c3(constituer_c3(b_e11)), ind_c3(constituer_c3(b_e14i)), ind_c3(constituer_c3(b_e14ii, modif = exclure_rn11)),
                   ind_c3(constituer_c3(b_e14iii, cp_x)), ind_c3(x_c3),
                   vapply(list(constituer_c3(b_e11), constituer_c3(b_e14i), constituer_c3(b_e14ii, modif = exclure_rn11),
                               constituer_c3(b_e14iii, cp_x)), function(x) nrow(x$unites), 0L)),
              list("id_dossier=DN11;id_sinistre=SN11;cause=rente_eteinte_etat_payeur", "id_dossier=DN11;id_sinistre=SN11;cause=dossier_clos",
                   "id_dossier=DN11;id_sinistre=SN11;cause=rente_non_ouverte_exclue", "id_dossier=DN11;id_sinistre=SN11;cause=assure_exclu",
                   character(0), c(0L, 0L, 0L, 0L)))
# QB5f-17 (a), E15 : une rente par dossier
x_e15 <- constituer_c3(s1_c3(s1_c3(b0_c3, "RN11", "2025-10-20"), "RN11B", "2025-10-05"))
verifier_egal("§ 4.2, E15 : DN11 portant RN11 (saisie le 2025-10-20) et RN11B (2025-10-05), non ouvertes : une unité, RN11 seule (plus petite id_rente, radix), date_entree_etat 2025-10-20, 128 616,2590902101 (avant : 257 232,5181804203) ; aucune ligne d'indicateur",
              list(x_e15$unites$cle, format(x_e15$unites$date_entree_etat), x_e15$calc$rentes$id_rente,
                   sum(x_e15$calc$rentes$valeur_futurs + x_e15$calc$rentes$valeur_echus), nrow(x_e15$indicateurs)),
              list("DN11", "2025-10-20", "RN11", 128616.2590902101, 0L), tolerance = TOL_inv)
# QB5f-18 (a), E16 : sortie puis rechute ; la clôture du dossier prime, quel que soit l'ordre. Le
# délai de rechute est déterminé par un dossier incapacite DI11 (GS6, delai_rechute_jours 90) ;
# sans dossier incapacite, le délai n'est pas déterminé (limite déclarée QB5f-22 (a), #408, testée
# plus bas)
avec_delai_c3 <- function(b, jours = 90) {
  b$garanties_souscrites <- rbind(b$garanties_souscrites,
                                  transform(b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GS1", ],
                                            id_garantie_souscrite = "GS6", code_garantie = "incapacite"))
  b$parametres <- rbind(b$parametres, b2_tab("parametres", id_garantie_souscrite = "GS6", parametre = "delai_rechute_jours", valeur = jours))
  b$dossiers <- rbind(b$dossiers, b2_tab("dossiers", id_dossier = "DI11", id_sinistre = "SN11", id_garantie_souscrite = "GS6",
                                         date_ouverture = D("2024-10-06")))
  b
}
sortie_c3 <- b5b_ev("EVS11", "SN11", NA, NA, "sortie", "2025-11-15", "2025-11-16", motif = "reprise_travail")
rechute_c3 <- b5b_ev("EVR11", "SN11", NA, NA, "rechute", "2025-12-01", "2025-12-02")
cloture_c3 <- function(d) b5b_ev("EVC11", "SN11", "DN11", NA, "cloture_dossier", d, d, motif = "refus")
b_e16 <- avec_delai_c3(ev_c3(b0_c3, sortie_c3, rechute_c3))
v_e16 <- ns$vue_a_date(b_e16, A_inv, cp_c3()$donnees, cp_c3()$conventions)
ra_e16 <- ns$rentes_a_date(v_e16, "engagement")$dossiers
x_e16 <- constituer_c3(b_e16)
verifier_egal("§ 4.2 bis, E16 : SN11 sortie (reprise_travail, 2025-11-15) puis rechute dans le délai (2025-12-01) : rentes_a_date()$dossiers : classe extinction (sortie lue), classe_dossier non_ouvert (dossier seul) ; DN11 valorisée, 128 616,2590902101, échus de la reprise compris (QB5f-20 (a)) ; aucune ligne (avant : aucune unité)",
              list(ra_e16$classe[ra_e16$id_dossier == "DN11"], ra_e16$classe_dossier[ra_e16$id_dossier == "DN11"], x_e16$unites$cle,
                   sum(x_e16$calc$rentes$valeur_futurs + x_e16$calc$rentes$valeur_echus), nrow(x_e16$indicateurs)),
              list("extinction", "non_ouvert", "DN11", 128616.2590902101, 0L), tolerance = TOL_inv)
verifier_egal("§ 4.2 bis, E16, variantes : clôture de DN11 entre la sortie et la rechute : aucune unité, ligne cause=dossier_clos ; clôture et sortie sans rechute, dans les deux ordres : aucune unité, aucune ligne ; réouverture (reouverture_dossier) après la clôture, sans événement de service (QB5f-21 (a)) : dossier clos, ligne cause=dossier_clos",
              lapply(list(ev_c3(b0_c3, sortie_c3, cloture_c3("2025-11-20"), rechute_c3),
                          ev_c3(b0_c3, cloture_c3("2025-11-10"), sortie_c3), ev_c3(b0_c3, sortie_c3, cloture_c3("2025-11-20")),
                          ev_c3(b0_c3, cloture_c3("2025-11-20"), b5b_ev("EVO11", "SN11", "DN11", NA, "reouverture_dossier", "2025-12-01", "2025-12-02"))),
                     function(b) { x <- constituer_c3(avec_delai_c3(b)); list(nrow(x$unites), ind_c3(x)) }),
              list(list(0L, "id_dossier=DN11;id_sinistre=SN11;cause=dossier_clos"), list(0L, character(0)), list(0L, character(0)),
                   list(0L, "id_dossier=DN11;id_sinistre=SN11;cause=dossier_clos")))
# QB5f-19 (a), E17 : classe du dossier non déterminée (cloture_dossier de DN11 à date de saisie
# manquante : événement non déterminé qui peut suivre le dernier retenu)
b_e17 <- ev_c3(b0_c3, cloture_c3("2025-11-30"))
b_e17$evenements$date_saisie[b_e17$evenements$id_evenement == "EVC11"] <- NA
ra_e17 <- ns$rentes_a_date(ns$vue_a_date(b_e17, A_inv, cp_c3()$donnees, cp_c3()$conventions), "engagement")$dossiers
verifier_egal("§ 4.2 bis, E17 : classe_dossier de DN11 non déterminée (NA ; classe des rentes en service inchangée) : arrêt parametre_non_determine, DN11 (avant : DN11 valorisée, 128 616,2590902102)",
              list(ra_e17$classe_dossier[ra_e17$id_dossier == "DN11"], ra_e17$classe[ra_e17$id_dossier == "DN11"],
                   constituer_c3(b_e17)[c("arret", "identifiant")]),
              list(NA_character_, "non_ouvert", list(arret = "parametre_non_determine", identifiant = "DN11")))
verifier_egal("§ 4.12, sans ligne : sinistre SN12 en incapacité (dossier DN12 de la garantie invalidite) ; I5 : aucune ligne",
              list(ind_c3(constituer_c3(b_pa)), ind_c3(x_c3)), list(character(0), character(0)))
# QB5f-22 (a), limite déclarée (#408) : la rechute est valorisée depuis l'entrée initiale, que le
# délai de rechute soit non déterminé (aucun dossier incapacite : .delai_rechute() ne le lit que
# là) ou dépassé (délai de 10 jours, écart de 16 jours) ; ni arrêt ni ligne (les indemnités
# journalières, elles, arrêtent l'unité et signalent le hors délai)
e16_limite <- lapply(list(ev_c3(b0_c3, sortie_c3, rechute_c3), avec_delai_c3(ev_c3(b0_c3, sortie_c3, rechute_c3), 10)), function(b) {
  v <- ns$vue_a_date(b, A_inv, cp_c3()$donnees, cp_c3()$conventions)
  ea <- ns$etats_a_date(v, "invalidite", "engagement")
  x <- constituer_c3(b)
  list(ea$etat[ea$id_dossier == "DN11"], nrow(attr(ea, "rechutes_delai_non_determine")), nrow(attr(ea, "rechutes_hors_delai")), x$arret,
       x$unites$cle, sum(x$calc$rentes$valeur_futurs + x$calc$rentes$valeur_echus), ind_c3(x))
})
verifier_egal("QB5f-22 (a), limite déclarée (#408) : E16 sans dossier incapacite (délai non déterminé : rechutes_delai_non_determine, une ligne) et sous un délai de 10 jours (rechute hors délai : rechutes_hors_delai, une ligne) : état invalidite, DN11 valorisée 128 616,2590902102, sans arrêt ni ligne d'indicateur",
              e16_limite,
              list(list("invalidite", 1L, 0L, NA_character_, "DN11", 128616.2590902102, character(0)),
                   list("invalidite", 0L, 1L, NA_character_, "DN11", 128616.2590902102, character(0))), tolerance = TOL_inv)
# QB5f-19 (a), lecture de « quand la classe décide » (Q-B, conforme selon actuary) : classe de DN11
# non déterminée (cloture_dossier à saisie manquante) sous un état de sortie (reprise_travail) :
# arrêt ; sous l'état incapacite (passage_invalidite retiré) : ni arrêt, ni unité, ni ligne
cl_nd_c3 <- function(b) {
  b <- ev_c3(b, cloture_c3("2025-11-30"))
  b$evenements$date_saisie[b$evenements$id_evenement == "EVC11"] <- NA
  b
}
b_clnd_sortie <- cl_nd_c3(ev_c3(b0_c3, b5b_ev("EVS11", "SN11", NA, NA, "sortie", "2025-12-15", "2025-12-16", motif = "reprise_travail")))
b_clnd_incap <- cl_nd_c3(b0_c3)
b_clnd_incap$evenements <- b_clnd_incap$evenements[b_clnd_incap$evenements$id_evenement != "EV11B", ]
b_clnd_nd <- cl_nd_c3(b0_c3)
b_clnd_nd$evenements <- b_clnd_nd$evenements[!(b_clnd_nd$evenements$id_evenement %in% c("EV11A", "EV11B")), ]
etat_dn11_c3 <- function(b) {
  ea <- ns$etats_a_date(ns$vue_a_date(b, A_inv, cp_c3()$donnees, cp_c3()$conventions), "invalidite", "engagement")
  ea$etat[ea$id_dossier == "DN11"]
}
verifier_egal("§ 4.2 bis, § 4.11 (QB5f-19 (a)) : classe de DN11 non déterminée sous un état de sortie (sortie reprise_travail, état absorbant) : arrêt parametre_non_determine, DN11 ; sous un état non déterminé (EV11A et EV11B retirés, cause sans_entree) : même arrêt ; sous l'état incapacite : ni arrêt, ni unité, ni ligne",
              list(etat_dn11_c3(b_clnd_sortie), constituer_c3(b_clnd_sortie)[c("arret", "identifiant")],
                   cause_c3(b_clnd_nd), constituer_c3(b_clnd_nd)[c("arret", "identifiant")], etat_dn11_c3(b_clnd_incap),
                   { x <- constituer_c3(b_clnd_incap); list(x$arret, nrow(x$unites), ind_c3(x)) }),
              list("clos", list(arret = "parametre_non_determine", identifiant = "DN11"),
                   "sans_entree", list(arret = "parametre_non_determine", identifiant = "DN11"), "incapacite",
                   list(NA_character_, 0L, character(0))))
# § 4.12, cas « sans ligne » : dossier clos d'état non déterminé (clôture et aucun événement
# d'entrée, cause sans_entree) ; état de sortie d'un dossier dont une rente est éteinte ; dossier
# hors des dossiers possibles (dossier exclu pour engagement) ; sinistre en invalidité sans
# dossier de la garantie (DN11 retiré)
b_sl1 <- ev_c3(b0_c3, cloture_c3("2025-11-30"))
b_sl1$evenements <- b_sl1$evenements[!(b_sl1$evenements$id_evenement %in% c("EV11A", "EV11B")), ]
b_sl2 <- ev_c3(s1_c3(b0_c3), b5b_ev("EVF11", "SN11", "DN11", "RN11", "fin_service", "2025-11-30", "2025-12-01", motif = "autre"),
               b5b_ev("EVS11", "SN11", NA, NA, "sortie", "2025-12-15", "2025-12-16", motif = "reprise_travail"))
b_sl4 <- b0_c3
b_sl4$dossiers <- b_sl4$dossiers[b_sl4$dossiers$id_dossier != "DN11", ]
sans_ligne_c3 <- function(x) list(x$arret, nrow(x$unites), ind_c3(x))
verifier_egal("§ 4.12, sans ligne : DN11 clos d'état non déterminé (sans_entree) ; état de sortie (clos, sortie reprise_travail) de DN11 dont RN11 est éteinte ; DN11 exclu pour engagement ; SN11 sans dossier de la garantie : ni arrêt, ni unité, ni ligne",
              list(cause_c3(b_sl1), sans_ligne_c3(constituer_c3(b_sl1)), etat_dn11_c3(b_sl2), sans_ligne_c3(constituer_c3(b_sl2)),
                   sans_ligne_c3(constituer_c3(b0_c3, modif = function(v) { v$exclu$engagement$dossiers[b0_c3$dossiers$id_dossier == "DN11"] <- TRUE; v })),
                   sans_ligne_c3(constituer_c3(b_sl4))),
              c(list("sans_entree"), list(list(NA_character_, 0L, character(0))), list("clos"),
                rep(list(list(NA_character_, 0L, character(0))), 3L)))

section("rentes d'invalidité à constituer : poste, plan et couple I7 (#392, rang 3b ; spécification de B5f, § 4.1, § 4.12, § 4.13, § 5.3 à § 5.6)")
# Couple I7 (construite-invalidite-02, plan invalidite_constituer_construite, tests/b5f_bases.R) par
# calculer_provisions() : valeurs en dur du § 5.3 (M8, chemin indépendant, R base sans provie ;
# annotation 0.1.1), tolérance 1e-10 ; échus attendus à la main (jours de l'entrée à A, montant
# journalier, x 1,01).
e_i7 <- entrees_couple(match("I7", COUPLES_REFERENCE$couple))
r_i7 <- calculer_couple(e_i7)
f_i7 <- paste0("DF", 1:8)
rac_i7 <- r_i7$dossiers[r_i7$dossiers$poste == "rentes_a_constituer", , drop = FALSE]
ech_i7 <- r_i7$echeanciers[r_i7$echeanciers$poste == "rentes_a_constituer", , drop = FALSE]
verifier_egal("§ 5.6, couple I7 : arrerages_echus 1 565,50 et rentes_en_service 109 222,091026930 (F9 = N1), exact ; rentes_a_constituer 912 256,8044373671 (M8 ; F1 à F8), 8 dossiers, jugement_expert (F4, F5, F8), rattachement psap_arret_travail, méthode vap_rente_reconstituee recommandée ; provision totale de invalidite 1 023 044,3954642955, 9 dossiers (F10 dans aucun poste), jugement_expert",
              list(r_i7$provisions$poste, r_i7$provisions$montant, r_i7$provisions$nombre_dossiers, r_i7$provisions$statut_calcul,
                   r_i7$provisions$statut_resultat, cel_n(r_i7, "rentes_a_constituer")[c("provision", "methode", "statut_methode")]),
              list(c("arrerages_echus", "rentes_a_constituer", "rentes_en_service", "total"),
                   c(1565.50, 912256.8044373671, 109222.091026930, 1023044.3954642955), c(1L, 8L, 1L, 9L), rep("calcule", 4L),
                   c("exact", "jugement_expert", "exact", "jugement_expert"),
                   data.frame(provision = "psap_arret_travail", methode = "vap_rente_reconstituee", statut_methode = "recommandee",
                              stringsAsFactors = FALSE, row.names = 2L)), tolerance = TOL_inv)
verifier_egal("§ 5.3, F1 à F8 (M8) : valeur de chaque unité ; F1 = N11 (128 616,2590902101) ; F2 en S1 (rente RF2 saisie le 2023-06-16) ; S2a ailleurs (date d'ouverture du dossier) ; statut exact, sauf F4 (D03e), F5 (déduction, sans code) et F8 (D03a), jugement_expert",
              as.list(rac_i7[c("id_dossier", "etat", "date_entree_etat", "montant", "methode", "statut_resultat", "hypotheses_defaut")]),
              list(id_dossier = f_i7, etat = c("dossier_sans_rente", "rente_non_ouverte", rep("dossier_sans_rente", 6L)),
                   date_entree_etat = D(c("2025-10-02", "2023-06-16", "2024-03-02", "2025-11-16", "2025-07-02", "2024-09-02", "2025-03-02",
                                          "2025-12-02")),
                   montant = c(128616.2590902101, 91864.9836234175, 134728.6161879574, 144292.3199091574, 50618.7462725214,
                               35727.9796204789, 199025.3307548393, 127382.5689787850),
                   methode = rep("vap_rente_reconstituee", 8L),
                   statut_resultat = c("exact", "exact", "exact", "jugement_expert", "jugement_expert", "exact", "exact", "jugement_expert"),
                   hypotheses_defaut = c("", "", "", "D03e", "", "", "", "D03a")), tolerance = TOL_inv)
verifier_egal("§ 5.3 : échus de F1 à F8 (lignes datées au plus l'arrêté, rente et frais) : 4 646,00 ; 28 209,30 ; 40 662,60 (catégorie à l'arrêté, cat3, pour toute la rente, QB5f-5 (a)) ; 2 373,50 ; 3 716,80 ; 24 593,50 ; 15 453,00 ; 1 565,50 ; lignes de l'échéancier (dont échues) : 394 (6), 336 (62), 206 (44), 510 (4), 360 (12), 48 (32), 868 (20), 408 (2) (M9)",
              list(vapply(f_i7, function(d) sum(ech_i7$valeur_actuelle[ech_i7$cle == d & ech_i7$date <= A_inv]), 0, USE.NAMES = FALSE),
                   as.vector(table(factor(ech_i7$cle, levels = f_i7))),
                   as.vector(table(factor(ech_i7$cle[ech_i7$date <= A_inv], levels = f_i7)))),
              list(c(4646.00, 28209.30, 40662.60, 2373.50, 3716.80, 24593.50, 15453.00, 1565.50),
                   c(394L, 336L, 206L, 510L, 360L, 48L, 868L, 408L), c(6L, 62L, 44L, 4L, 12L, 32L, 20L, 2L)), tolerance = TOL_inv)
verifier_egal("§ 4.12, couple I7 : indicateurs dans l'ordre ANC_143_12 et borne_loi_maintien (GS1) du poste rentes_en_service, puis ANC_143_12, borne_loi_maintien (GS1, GS2 : garanties souscrites des unités) et invalidite_sans_rente_en_service du poste rentes_a_constituer (DF10, sortie de l'invalidité sans rente ouverte) ; aucune autre ligne",
              r_i7$indicateurs[c("regle", "poste", "valeur_regle", "valeur_retenue", "depassement")][-1L, ],
              data.frame(regle = c("borne_loi_maintien", "ANC_143_12", "borne_loi_maintien", "borne_loi_maintien",
                                   "invalidite_sans_rente_en_service"),
                         poste = c("rentes_en_service", rep("rentes_a_constituer", 4L)), valeur_regle = c(62, 0.015, 62, 62, NA),
                         valeur_retenue = c(62, 0.025, 62, 62, NA), depassement = c(FALSE, TRUE, FALSE, FALSE, TRUE),
                         stringsAsFactors = FALSE, row.names = 2:6), tolerance = 1e-12)
verifier_egal("§ 4.12 : détail des lignes du poste rentes_a_constituer de I7 ; ligne ANC_143_12 du poste égale à celle du poste rentes_en_service (même taux, même série)",
              list(r_i7$indicateurs$detail[4:6], identical(r_i7$indicateurs[3L, c("valeur_regle", "valeur_retenue", "depassement", "detail")],
                                                         { x <- r_i7$indicateurs[1L, c("valeur_regle", "valeur_retenue", "depassement", "detail")]
                                                           rownames(x) <- 3L; x })),
              list(c(paste0("usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=", c("GS1", "GS2")),
                     "id_dossier=DF10;id_sinistre=SF10;cause=sortie_sans_rente_ouverte"), TRUE))
verifier_egal("§ 5.6, F9 (copie de N1, hypothèse du § 5.6 constatée) : valeurs de DF9 sous le plan de I7 identical() à celles de DN1 sous le plan de I5 (rentes_en_service et arrerages_echus) ; populations disjointes : DF9 dans aucune unité du poste rentes_a_constituer, DF10 dans aucun poste",
              list(identical(mt_n(r_i7, "rentes_en_service", "DF9"), mt_n(r_n, "rentes_en_service", "DN1")),
                   identical(mt_n(r_i7, "arrerages_echus", "DF9"), mt_n(r_n, "arrerages_echus", "DN1")),
                   "DF9" %in% rac_i7$id_dossier, "DF10" %in% r_i7$dossiers$id_dossier),
              list(TRUE, TRUE, FALSE, FALSE))
verifier_egal("ADR 0014, point 27 : montant de chaque unité de I7 identical() à la somme commune de ses lignes du noyau (.rentes_constituer_calcul(), futurs et échus) ; échéancier du poste identical() à celui du noyau",
              { cp_i7 <- canoniser_plan(e_i7$plan)
                v_i7 <- ns$vue_a_date(e_i7$base, A_inv, cp_i7$donnees, cp_i7$conventions)
                rt_i7 <- ns$resoudre_tables(ns$.tables_plan_eclatees(cp_i7$tables), e_i7$tables,
                                            ns$.usages_exiges(ns$.postes_plan(cp_i7, cat_n), cp_i7, cat_n))
                x <- ns$.rentes_constituer_calcul(v_i7, cp_i7, rt_i7$tables, cat_n, "invalidite", "rentes_a_constituer")
                rr <- x$calc$rentes
                list(all(vapply(f_i7, function(d) identical(ns$somme_montants(c(rr$valeur_futurs[rr$cle == d], rr$valeur_echus[rr$cle == d]))$montant,
                                                            rac_i7$montant[rac_i7$id_dossier == d]), NA)),
                     identical(sans_noms(ech_i7[c("cle", "date", "etat", "type_flux", "flux", "probabilite", "actualisation", "valeur_actuelle")]),
                               sans_noms(x$calc$echeancier[c("cle", "date", "etat", "type_flux", "flux", "probabilite", "actualisation",
                                                             "valeur_actuelle")]))) },
              list(TRUE, TRUE))

# Couples I4 et I5 : postes existants inchangés (mesurés identical() à e5d1a96, compte rendu du rang
# 3b), cellule nouvelle ; I4 : aucune unité, total inchangé (193 178,620181383332, valeur de la
# référence)
verifier_egal("§ 5.6, couple I4 : cellule rentes_a_constituer 0, aucun dossier, exact, calculée ; total 193 178,620181383332 inchangé ; une ligne ANC_143_12 du poste (taux 1,5 %, plafond 2,25 %), aucune autre ligne du poste",
              list(cel_n(r_i4, "total")$montant, ind_n(r_i4, c("ANC_143_12", "borne_loi_maintien", "invalidite_sans_rente_en_service"))$poste,
                   ind_n(r_i4, "ANC_143_12")$valeur_retenue),
              list(193178.620181383332, c("rentes_en_service", "rentes_en_service", "rentes_a_constituer"), c(0.015, 0.015)),
              tolerance = 1e-12)
# zéros exacts par construction (cellule sans dossier : somme vide)
verifier_egal("§ 5.6, couple I4 : cellule rentes_a_constituer à 0 exact, aucun dossier, exact, calculée",
              cel_n(r_i4, "rentes_a_constituer")[c("montant", "nombre_dossiers", "statut_calcul", "statut_resultat")],
              data.frame(montant = 0, nombre_dossiers = 0L, statut_calcul = "calcule", statut_resultat = "exact", stringsAsFactors = FALSE,
                         row.names = 2L))
verifier_egal("§ 5.6, couple I5 : poste rentes_a_constituer, une unité DN11 (S2a), 394 lignes d'échéancier ; nombre_dossiers du total 8 (DN11 compté une fois)",
              list(r_n$dossiers$id_dossier[r_n$dossiers$poste == "rentes_a_constituer"], sum(r_n$echeanciers$poste == "rentes_a_constituer"),
                   cel_n(r_n, "total")$nombre_dossiers),
              list("DN11", 394L, 8L))

section("rentes d'invalidité à constituer : exigences du plan tirées de la méthode (#392, rang 3b ; spécification de B5f, § 4.6 et § 4.13)")
p_i7 <- e_i7$plan
refus_plan_i7 <- function(f) tryCatch({ canoniser_plan(f(p_i7)); "aucun refus" }, refus_provie = function(e) list(e$motif, conditionMessage(e)))
par_i7 <- function(nom, valeur) function(p) { p$postes$invalidite$rentes_a_constituer$parametres[[nom]] <- valeur; p }
chemin_i7 <- "plan : postes$invalidite$rentes_a_constituer"
verifier_egal("§ 4.13 : debut_service mois_suivant_survenance ou hors liste refusé (plan_invalide), absent exigé (plan_incomplet) ; ecart_age_conjoint, loi_age_enfant, poursuite_etudes, structure_familiale et age_entree_d03a (lu sur rentes_en_service, QB5f-9) : entrées inconnues du schéma ; part_securite_sociale_invalidite dans [0 ; 1], absente admise (exigée à la lecture seulement) ; noeud par champ refusé (méthode sans champ) ; poste, taux et frais du poste exigés ; taux_tarif refusé (143-12)",
              list(refus_plan_i7(par_i7("debut_service", "mois_suivant_survenance")), refus_plan_i7(par_i7("debut_service", "xx"))[[1L]],
                   refus_plan_i7(par_i7("debut_service", NULL)),
                   vapply(list(par_i7("ecart_age_conjoint", 3L), par_i7("loi_age_enfant", list(age = 5L, probabilite = 1)),
                               par_i7("poursuite_etudes", "certaine"), par_i7("structure_familiale", list()), par_i7("age_entree_d03a", 45L)),
                          function(f) refus_plan_i7(f)[[2L]], ""),
                   refus_plan_i7(par_i7("part_securite_sociale_invalidite", 1.5))[[1L]], refus_plan_i7(par_i7("part_securite_sociale_invalidite", NULL)),
                   refus_plan_i7(function(p) { p$postes$invalidite$rentes_a_constituer <- list(famille_connue = p$postes$invalidite$rentes_a_constituer); p })[[1L]],
                   refus_plan_i7(function(p) { p$postes$invalidite$rentes_a_constituer <- NULL; p })[[1L]],
                   refus_plan_i7(function(p) { p$taux$invalidite$rentes_a_constituer <- NULL; p })[[1L]],
                   refus_plan_i7(function(p) { p$frais$invalidite$rentes_a_constituer$comptes_sociaux$taux_chargement_psap <- NULL; p })[[1L]],
                   refus_plan_i7(function(p) { p$taux$invalidite$rentes_a_constituer$comptes_sociaux <- "taux_tarif"; p })[[1L]]),
              list(list("plan_invalide", paste0(chemin_i7, "$parametres$debut_service : valeur \u00ab mois_suivant_survenance \u00bb non admise ",
                                                "pour une garantie dont l'\u00e9tat payeur a l'individu assure (seule valeur admise : entree_etat)")),
                   "plan_invalide",
                   list("plan_incomplet", paste0("plan : entr\u00e9e exig\u00e9e absente : postes$invalidite$rentes_a_constituer$parametres$",
                                                 "debut_service (aucune valeur par d\u00e9faut)")),
                   paste0(chemin_i7, "$parametres$", c("ecart_age_conjoint", "loi_age_enfant", "poursuite_etudes", "structure_familiale",
                                                       "age_entree_d03a"), " : entr\u00e9e inconnue du sch\u00e9ma"),
                   "plan_invalide", "aucun refus", "plan_incomplet", "plan_incomplet", "plan_incomplet", "plan_incomplet", "plan_invalide"))
p_rc7 <- b4_plan_rentes(A_inv, b4_tables_rentes(), b4_declarations_rentes(), "tous")
debut_rc7 <- function(champ) {
  p <- p_rc7
  p$postes$rente_conjoint$rentes_a_constituer[[champ]]$parametres$debut_service <- "entree_etat"
  tryCatch({ canoniser_plan(p); "aucun refus" }, refus_provie = function(e) list(e$motif, conditionMessage(e)))
}
verifier_egal("§ 4.6, réciproquement : entree_etat refusé (plan_invalide) pour une garantie dont l'état payeur a l'individu beneficiaire (rente_conjoint, champs famille_connue et famille_inconnue) ; plan de R4 inchangé, valide",
              list(debut_rc7("famille_connue"), debut_rc7("famille_inconnue")[[1L]], is.list(canoniser_plan(p_rc7))),
              list(list("plan_invalide", paste0("plan : postes$rente_conjoint$rentes_a_constituer$famille_connue$parametres$debut_service : ",
                                                "valeur \u00ab entree_etat \u00bb non admise pour une garantie dont l'\u00e9tat payeur a ",
                                                "l'individu beneficiaire (seule valeur admise : mois_suivant_survenance)")),
                   "plan_invalide", TRUE))
# Égalité de part_securite_sociale_invalidite entre invalidite_en_attente et rentes_a_constituer
# (QB5f-8 (a), M1341) : plan de I7 étendu à la garantie incapacite de I6 (sections réunies, lien
# passage déclaré) ; `attente`, `constituer` : valeurs des deux postes (NULL : non déclarée)
p_i6 <- entrees_couple(match("I6", COUPLES_REFERENCE$couple))$plan
refus_parts <- function(attente, constituer) {
  refus_plan_i7(function(p) {
    p$perimetre$garanties <- c("incapacite", "invalidite")
    p$tables <- c(p$tables, p_i6$tables[setdiff(names(p_i6$tables), names(p$tables))])
    for (s in c("taux", "frais", "postes")) p[[s]]$incapacite <- p_i6[[s]]$incapacite
    p$revalorisation$rentes$incapacite <- p_i6$revalorisation$rentes$incapacite
    p$liens <- list(incapacite = list(invalidite = list(passage = list())))
    p$postes$incapacite$invalidite_en_attente$parametres$part_securite_sociale_invalidite <- attente
    p$postes$invalidite$rentes_a_constituer$parametres$part_securite_sociale_invalidite <- constituer
    p
  })
}
verifier_egal("QB5f-8 (a) : part_securite_sociale_invalidite 0,2 (invalidite_en_attente) et 0,3 (rentes_a_constituer) : plan_invalide qui nomme les deux chemins ; 0,3 et 0,3, une seule déclaration (l'un ou l'autre poste), aucune : admis",
              list(refus_parts(0.2, 0.3), refus_parts(0.3, 0.3), refus_parts(0.2, NULL), refus_parts(NULL, 0.3), refus_parts(NULL, NULL)),
              list(list("plan_invalide", paste0(chemin_i7, "$parametres$part_securite_sociale_invalidite : valeur diff\u00e9rente de celle de ",
                                                "postes$incapacite$invalidite_en_attente$parametres$part_securite_sociale_invalidite (QB5f-8)")),
                   "aucun refus", "aucun refus", "aucun refus", "aucun refus"))

section("rentes d'invalidité à constituer : essais du § 5.4 par calculer_provisions() sur construite-invalidite-02 (#392, rang 3b)")
b0_i7 <- e_i7$base
calc_i7 <- function(b = b0_i7, p = p_i7) {
  tryCatch(calculer_provisions(b, p, e_i7$tables), refus_provie = function(e) list(refus = list(e$motif, e$identifiants, e$attendu)))
}
arret_i7 <- function(r) {
  x <- cel_n(r, "rentes_a_constituer")
  list(x$statut_calcul, x$motif_arret, cel_n(r, "total")$motif_arret,
       ns$lire_liste(charToRaw(enc2utf8(r$fiche$parametres_retenus$postes$parametres[r$fiche$parametres_retenus$postes$poste ==
                                                                                        "rentes_a_constituer"])))$identifiant_arret,
       ind_n(r, c("ANC_143_12", "borne_loi_maintien", "invalidite_sans_rente_en_service"))$regle[
         ind_n(r, c("ANC_143_12", "borne_loi_maintien", "invalidite_sans_rente_en_service"))$poste == "rentes_a_constituer"])
}
# E1 : F1 né le 1964-06-15 (61 ans à l'entrée, p(61, 0) non publiée) ; E2 : DF1 sur un contrat
# individuel (CT3 de ASF1, GS3 copie de GS1, affiliation de ASF1 retirée) ; E3 : aucune affiliation
# ne couvre la survenance de SF1 (AFF1 retirée ; D11a déclarée conserver, précédent de
# calculer_provisions_periodes.R) ; E4 : age_fin_service 65 de GS2 (DF5) ; E8 : GS1 sans ligne taux_rente
# cat3 (catégorie en vigueur de F3)
b_e1 <- b0_i7
b_e1$assures$date_naissance[b_e1$assures$id_assure == "ASF1"] <- D("1964-06-15")
b_e2 <- b0_i7
b_e2$contrats <- rbind(b_e2$contrats, transform(b_e2$contrats[b_e2$contrats$id_contrat == "CT1", ], id_contrat = "CT3",
                                                nature_contrat = "individuel", id_adherent = NA_character_, id_assure = "ASF1"))
b_e2$garanties_souscrites <- rbind(b_e2$garanties_souscrites,
                                   transform(b_e2$garanties_souscrites[b_e2$garanties_souscrites$id_garantie_souscrite == "GS1", ],
                                             id_garantie_souscrite = "GS3", id_contrat = "CT3"))
b_e2$parametres <- rbind(b_e2$parametres, transform(b_e2$parametres[b_e2$parametres$id_garantie_souscrite == "GS1", ],
                                                    id_garantie_souscrite = "GS3"))
b_e2$dossiers$id_garantie_souscrite[b_e2$dossiers$id_dossier == "DF1"] <- "GS3"
b_e2$affiliations <- b_e2$affiliations[b_e2$affiliations$id_assure != "ASF1", ]
b_e3 <- b0_i7
b_e3$affiliations <- b_e3$affiliations[b_e3$affiliations$id_assure != "ASF1", ]
p_e3 <- p_i7
p_e3$donnees$exclusions <- lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D11a", famille = f, action = "conserver"))
b_e4 <- b0_i7
b_e4$parametres$valeur[b_e4$parametres$id_garantie_souscrite == "GS2" & b_e4$parametres$parametre == "age_fin_service"] <- 65
b_e8 <- b0_i7
b_e8$parametres <- b_e8$parametres[!(b_e8$parametres$id_garantie_souscrite == "GS1" & b_e8$parametres$categorie_invalidite %in% "cat3"), ]
r_e4 <- calc_i7(b_e4)
verifier_egal("§ 5.4, E1 (hors_domaine, M1330, DF1), E2 (contrat individuel : affiliation_non_determinee, motif constaté, #397), E3 (affiliation_non_determinee), E4 (hors_domaine), E8 (parametre_non_determine, DF3) : poste arrêté, total arrêté (poste_arrete:rentes_a_constituer), identifiant du dossier en cause ; lignes ANC_143_12 et borne_loi_maintien du poste rendues, aucune ligne invalidite_sans_rente_en_service (poste arrêté)",
              lapply(list(calc_i7(b_e1), calc_i7(b_e2), calc_i7(b_e3, p_e3), r_e4, calc_i7(b_e8)), arret_i7),
              list(list("arrete", "hors_domaine", "poste_arrete:rentes_a_constituer", "DF1", c("ANC_143_12", rep("borne_loi_maintien", 2L))),
                   list("arrete", "affiliation_non_determinee", "poste_arrete:rentes_a_constituer", "DF1",
                        c("ANC_143_12", rep("borne_loi_maintien", 3L))),
                   list("arrete", "affiliation_non_determinee", "poste_arrete:rentes_a_constituer", "DF1",
                        c("ANC_143_12", rep("borne_loi_maintien", 2L))),
                   list("arrete", "hors_domaine", "poste_arrete:rentes_a_constituer", "DF5", c("ANC_143_12", rep("borne_loi_maintien", 2L))),
                   list("arrete", "parametre_non_determine", "poste_arrete:rentes_a_constituer", "DF3",
                        c("ANC_143_12", rep("borne_loi_maintien", 2L)))))
verifier_egal("§ 5.4, E4 : ligne borne_loi_maintien de GS2 du poste rentes_a_constituer, 62 / 65, depassement TRUE ; postes rentes_en_service et arrerages_echus calculés, inchangés",
              list(sans_noms(ind_n(r_e4, "borne_loi_maintien")[ind_n(r_e4, "borne_loi_maintien")$poste == "rentes_a_constituer",
                                                               c("valeur_regle", "valeur_retenue", "depassement", "detail")]),
                   identical(cel_n(r_e4, "rentes_en_service")$montant, cel_n(r_i7, "rentes_en_service")$montant),
                   identical(cel_n(r_e4, "arrerages_echus")$montant, cel_n(r_i7, "arrerages_echus")$montant)),
              list(data.frame(valeur_regle = c(62, 62), valeur_retenue = c(62, 65), depassement = c(FALSE, TRUE),
                              detail = paste0("usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_garantie_souscrite=",
                                              c("GS1", "GS2")), stringsAsFactors = FALSE), TRUE, TRUE))
p_e6 <- p_i7
p_e6$postes$invalidite$rentes_en_service$parametres$age_entree_d03a <- NULL
p_e7 <- p_i7
p_e7$donnees$hypotheses <- Filter(function(h) h$motif != "D03e", p_e7$donnees$hypotheses)
verifier_egal("§ 5.4, E6 : F8 sans age_entree_d03a : refus de lecture R1 plan_incomplet qui nomme le chemin du poste rentes_en_service (QB5f-9) et l'assuré ASF8 ; E7 : F4 sans déclaration D03e : refus du bilan declaration_manquante (D03e)",
              list(calc_i7(p = p_e6)$refus, calc_i7(p = p_e7)$refus[1:2]),
              list(list("plan_incomplet", "ASF8", "postes$invalidite$rentes_en_service$parametres$age_entree_d03a"),
                   list("declaration_manquante", "D03e")))
# E9 : passage de F1 le 2025-12-31 (= A), saisi ce jour, dossier ouvert ce jour (variante : une
# saisie au lendemain serait invisible à l'arrêté) ; E10 : arrérage de novembre 2025 payé sur la
# rente non ouverte RF2 (limite #322)
b_e9 <- b0_i7
b_e9$evenements$date_effet[b_e9$evenements$id_evenement == "EVF1B"] <- A_inv
b_e9$evenements$date_saisie[b_e9$evenements$id_evenement == "EVF1B"] <- A_inv
b_e9$dossiers$date_ouverture[b_e9$dossiers$id_dossier == "DF1"] <- A_inv
r_e9 <- calc_i7(b_e9)
e_e9 <- r_e9$echeanciers[r_e9$echeanciers$cle == "DF1", , drop = FALSE]
b_e10 <- b0_i7
b_e10$prestations <- rbind(b_e10$prestations, b2_tab("prestations", id_prestation = "PF2", id_dossier = "DF2", id_rente = "RF2",
                                                     type_prestation = "arrerage", nature_mouvement = "paiement",
                                                     date_reglement = D("2025-11-30"), debut_periode = D("2025-11-01"),
                                                     fin_periode = D("2025-11-30"), montant = 900, date_saisie = D("2025-11-30")))
verifier_egal("§ 5.4, E9 : un jour échu (31 décembre 2025 : 50 + frais 0,50 = 50,50) ; premier terme futur au 2026-01-31 (31 j x 50 x 1,01, revalorisation du 1er janvier : 1 565,50) ; autres unités identical() ; E10 : arrérage payé sur RF2 non ouverte : unités du poste identical() (ni détecté ni déduit, limite #322)",
              list(sum(e_e9$valeur_actuelle[e_e9$date <= A_inv]), min(e_e9$date[e_e9$date > A_inv]),
                   e_e9$flux[e_e9$type_flux == "rente_periodique" & e_e9$date == min(e_e9$date[e_e9$date > A_inv])],
                   identical(r_e9$dossiers[r_e9$dossiers$id_dossier != "DF1", ], r_i7$dossiers[r_i7$dossiers$id_dossier != "DF1", ]),
                   identical(calc_i7(b_e10)$dossiers, r_i7$dossiers)),
              list(50.50, D("2026-01-31"), 1565.50, TRUE, TRUE), tolerance = 1e-12)

section("rentes d'invalidité à constituer sous hors_axes = derniere_valeur (#392, constat C1 de l'audit ; défaut né de #316)")
# Clé des lignes hors_axes_derniere_valeur du noyau : id_dossier pour toutes les unités (avant :
# "cle", refusée par indicateur_hors_axes() dès la première loi lue, erreur interne ; autres
# garanties : base_construite_rentes.R, M1366). Le format
# anc_600_2, seul admis au pas annuel de maintien_invalidite, ne rend aucun point hors des axes
# (.controler_anc_600_2() : âge et ancienneté hors des axes ramenés sur une cellule NA, hors
# domaine) : le cas qui lit hors des axes passe par l'adaptateur sur une table tronquée aux âges 0
# à 44, construite pour le test (hors de tout format).
dv_n <- function(p) { p$tables$maintien_invalidite$hors_axes <- "derniere_valeur"; p }
verifier_egal("C1, I5 et I7 sous derniere_valeur, aucun point hors des axes : postes calculés, provisions, dossiers et indicateurs identical() à ceux sous refus ; aucune ligne hors_axes_derniere_valeur",
              { r5d <- calc_n(p = dv_n(plan_n()))
                r7d <- calc_i7(p = dv_n(p_i7))
                list(identical(r5d$provisions, r_n$provisions), identical(r5d$dossiers, r_n$dossiers), identical(r5d$indicateurs, r_n$indicateurs),
                     identical(r7d$provisions, r_i7$provisions), identical(r7d$dossiers, r_i7$dossiers),
                     identical(r7d$indicateurs, r_i7$indicateurs),
                     sum(c(r5d$indicateurs$regle, r7d$indicateurs$regle) == "hors_axes_derniere_valeur")) },
              list(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, 0L))
ha_i7 <- function(ha) {
  cp <- canoniser_plan(if (ha == "refus") p_i7 else dv_n(p_i7))
  v <- ns$vue_a_date(b0_i7, A_inv, cp$donnees, cp$conventions)
  rt <- ns$resoudre_tables(ns$.tables_plan_eclatees(cp$tables), e_i7$tables, ns$.usages_exiges(ns$.postes_plan(cp, cat_n), cp, cat_n))
  tb <- rt$tables$maintien_invalidite
  k <- tb$axes$age <= 44L
  tb$valeurs <- tb$valeurs[k, , drop = FALSE]
  tb$axes$age <- tb$axes$age[k]
  rt$tables$maintien_invalidite <- tb
  ns$.engagement_rentes_a_constituer(v, cp, rt$tables, cat_n, "invalidite", "rentes_a_constituer")
}
x_had <- ha_i7("derniere_valeur")
verifier_egal("C1, table tronquée aux âges 0 à 44 : sous refus, poste arrêté hors_axes ; sous derniere_valeur, poste calculé, jugement_expert (DF1, exact au couple I7, l'est devenu) ; une ligne hors_axes_derniere_valeur par dossier entré au-delà de 44 ans, au poste rentes_a_constituer, clé id_dossier, axe age, valeur = âge à l'entrée (DF1 45, DF2 48, DF3 53, DF5 47, DF6 60, DF8 45 sous D03a) ; DF4 (40 ans) et DF7 (25 ans) sans ligne",
              list(ha_i7("refus")$cellules[c("statut_calcul", "motif_arret")], x_had$cellules[c("statut_calcul", "statut_resultat")],
                   x_had$dossiers$statut_resultat[x_had$dossiers$id_dossier == "DF1"],
                   sans_noms(x_had$indicateurs[x_had$indicateurs$regle == "hors_axes_derniere_valeur", c("poste", "depassement", "detail")])),
              list(data.frame(statut_calcul = "arrete", motif_arret = "hors_axes", stringsAsFactors = FALSE),
                   data.frame(statut_calcul = "calcule", statut_resultat = "jugement_expert", stringsAsFactors = FALSE), "jugement_expert",
                   data.frame(poste = "rentes_a_constituer", depassement = TRUE,
                              detail = paste0("usage=maintien_invalidite;identifiant=maintien_invalidite_fictif_b5b;id_dossier=",
                                              c("DF1", "DF2", "DF3", "DF5", "DF6", "DF8"), ";axe=age;valeurs=", c(45, 48, 53, 47, 60, 45)),
                              stringsAsFactors = FALSE)))

section("rentes d'invalidité à constituer : arrêt par les dossiers possibles et paliers d'âge (#392, constats M1 et CR2 de la revue finale)")
# E18 (M1, décision du mainteneur du 2026-12-21) : type_evenement manquant sur EVF1B (passage en
# invalidité de SF1) : DF1 sort de la population ; la ligne refusée est lue par les dossiers
# possibles (dossiers, sinistres, evenements, rentes, assures), le poste est arrêté, identifiant
# DF1 (avant : calculé, 783 640,5453471559, 7 dossiers, sans signal). Contre-épreuve EVF3C (DF3,
# unité : arrêt, inchangé) ; EVF9B (DF9, rente en service, hors des unités) : arrêt attendu et
# accepté, symétrique des rentes en service (avant : calculé, 8 dossiers). EVF2B (DF2, dossier S1,
# rente saisie non ouverte) : arrêt (avant : calculé, 820 391,8208139486, 7 dossiers)
ev_na_i7 <- function(ev) { b <- b0_i7; b$evenements$type_evenement[b$evenements$id_evenement == ev] <- NA; b }
arret_m1 <- function(d) list("arrete", "manquant_obligatoire", "poste_arrete:arrerages_echus;rentes_a_constituer;rentes_en_service", d,
                             c("ANC_143_12", rep("borne_loi_maintien", 2L)))
verifier_egal("M1, essai E18 : type_evenement NA sur EVF1B (DF1 hors de la population) : poste rentes_a_constituer arrêté manquant_obligatoire, identifiant DF1 (avant : calculé, 783 640,5453471559, 7 dossiers) ; contre-épreuves EVF3C (DF3), EVF9B (DF9, rente en service) et EVF2B (DF2, dossier S1) : arrêtés",
              lapply(c("EVF1B", "EVF3C", "EVF9B", "EVF2B"), function(ev) arret_i7(calc_i7(ev_na_i7(ev)))),
              list(arret_m1("DF1"), arret_m1("DF3"), arret_m1("DF9"), arret_m1("DF2")))
# CR2 : taux_rente à paliers d'âge pour un bénéficiaire assuré, inatteignable par le dictionnaire
# (invalidite : dimension categorie_invalidite) : dimensions_parametre() forcée à age_min, age_max
# pour invalidite/taux_rente, adaptateurs appelés directement sur la vue de I7 (le contrôle de la
# base refuse avant toute base à paliers) ; erreur interne (avant : aucune erreur, paliers lus sans
# la catégorie)
cp_cr2 <- canoniser_plan(p_i7)
v_cr2 <- ns$vue_a_date(b0_i7, A_inv, cp_cr2$donnees, cp_cr2$conventions)
rt_cr2 <- ns$resoudre_tables(ns$.tables_plan_eclatees(cp_cr2$tables), e_i7$tables, ns$.usages_exiges(ns$.postes_plan(cp_cr2, cat_n), cp_cr2, cat_n))
paliers_cr2 <- function(expr) {
  sauvee <- ns$dimensions_parametre
  remplacer <- function(f) { unlockBinding("dimensions_parametre", ns); assign("dimensions_parametre", f, envir = ns)
                             lockBinding("dimensions_parametre", ns) }
  f <- function(vue, garantie, parametre) {
    if (garantie == "invalidite" && parametre == "taux_rente") c("age_min", "age_max") else sauvee(vue, garantie, parametre)
  }
  remplacer(f)
  on.exit(remplacer(sauvee))
  tryCatch({ expr; "aucune erreur" }, error = function(e) conditionMessage(e))
}
motif_cr2 <- paste0("^erreur interne de provie : \\.rentes_calcul\\(\\) : taux_rente .{1,8} paliers d'.{1,8}ge pour un b.{1,8}n.{1,8}ficiaire ",
                    "assur.{1,8} : la d.{1,8}duction de la s.{1,8}curit.{1,8} sociale ne se compose pas avec le rapport des ",
                    "paliers \\(invalidite\\)$")
verifier_egal("CR2 : taux_rente à paliers d'âge forcés pour invalidite (bénéficiaire assuré) : erreur interne de .rentes_calcul(), par le poste rentes_a_constituer et par le poste rentes_en_service",
              grepl(motif_cr2, c(paliers_cr2(ns$.engagement_rentes_a_constituer(v_cr2, cp_cr2, rt_cr2$tables, cat_n, "invalidite", "rentes_a_constituer")),
                                 paliers_cr2(ns$.engagement_rentes(v_cr2, cp_cr2, rt_cr2$tables, cat_n, "invalidite", "rentes_en_service")))),
              c(TRUE, TRUE))

section("rentes d'invalidité à constituer : une implémentation (#392, rang 3b ; spécification de B5f, § 4.14 et § 4.17 ; ADR 0014, points 10 et 30)")
# Recherches citées (all.names() des corps du namespace) et test de suppression : chaque élément n'a
# qu'un lieu ; l'indicateur invalidite_sans_rente_en_service n'est plus émis par .rentes_calcul()
# (retrait du rang 3b) ; la branche des rentes à constituer n'écrit le nom d'aucune garantie de
# l'arrêt de travail
appelants_i7 <- function(f) {
  Filter(function(n) is.function(ns[[n]]) && f %in% all.names(body(ns[[n]])), sort(ls(ns, all.names = TRUE), method = "radix"))
}
litteraux_i7 <- function(g) {
  d <- deparse(body(ns[[g]]), width.cutoff = 500L)
  any(grepl("\"(invalidite|incapacite)\"", d))
}
verifier_egal("§ 4.14 : .sans_rente_en_service() et .REGLE_SANS_RENTE_EN_SERVICE lus par .rentes_constituer_calcul() seule (émission par .rentes_calcul() retirée) ; montant reconstitué (.montant_rente_reconstitue()) par .rentes_calcul() et .engagement_passage() seules ; noyau vap_rente() par les trois adaptateurs ; .rentes_constituer_calcul() par .engagement_rentes_a_constituer() seule ; borne par les quatre lecteurs de la loi de maintien (dont .engagement_maintien(), #414) ; aucun littéral de garantie de l'arrêt de travail dans .rentes_calcul(), .rentes_constituer_calcul() et .engagement_rentes_a_constituer()",
              list(appelants_i7(".sans_rente_en_service"), appelants_i7(".REGLE_SANS_RENTE_EN_SERVICE"), appelants_i7(".montant_rente_reconstitue"),
                   appelants_i7("vap_rente"), appelants_i7(".rentes_constituer_calcul"), appelants_i7(".indicateurs_borne_maintien"),
                   vapply(c(".rentes_calcul", ".rentes_constituer_calcul", ".engagement_rentes_a_constituer"), litteraux_i7, NA, USE.NAMES = FALSE)),
              list(".rentes_constituer_calcul", ".rentes_constituer_calcul", c(".engagement_passage", ".rentes_calcul"),
                   c(".engagement_indemnites", ".engagement_passage", ".rentes_calcul"), ".engagement_rentes_a_constituer",
                   c(".engagement_maintien", ".engagement_passage", ".rentes_calcul", ".rentes_constituer_calcul"), c(FALSE, FALSE, FALSE)))
