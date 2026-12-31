# Tests unitaires du module `calculer_provisions` (R/calculer_provisions.R) et de segments_vue() (module
# `donnees`), part 3 sur 3 : postes arrêtés, montants non finis, unité d'exclusion, poste combiné des tardifs, triangles, hausse de la loi de maintien.
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_calculer_provisions.R.
source(file.path(racine, "tests", "aides_calculer_provisions.R"), local = TRUE)
EPS <- 1e-10   # tolérance des comparaisons de cette part, résolue dans le fichier par recensement_tolerances.R

section("#175 : postes_arretes d'une ligne de portée ligne indépendant de la préséance des arrêts (spécification donnees v1.9, § 9.2, erratum 1.9.4, (iii) et (iv) ; spécification de B2, § 6.4, point 7, erratum v1.0.23)")
# postes_arretes d'une ligne de portée ligne : postes qui lisent sa colonne et dont une unité
# possible lit une de ses lignes refusées, sans tenir compte des autres causes d'arrêt ; motifs
# et identifiants d'arrêt inchangés ; copies `refus` de l'enjeu : l'exposition, non la cause.
# Plan de référence recommandées à 2025-12-31 (p_c1). Avant (a3219d4) : NA pour une ligne dont le
# poste était arrêté plus tôt par une autre cause (bilan, garde des garanties invisibles, arrêt de
# phase 1 avant les tables différées).
rt_175 <- function(r) with(r$donnees$refus_tables, paste(table, colonne, motif, postes_arretes))
# (poste maintien_garantie_deces, #414, écarté des cellules ; présent dans postes_arretes et les copies)
arr_175 <- function(r) with(r$provisions[r$provisions$segmentation == "ensemble" & r$provisions$poste != POSTE_MAINTIEN, ], paste(poste, statut_calcul, motif_arret))
cop_175 <- function(r) with(r$donnees$enjeu[r$donnees$enjeu$poste != "ensemble" & r$donnees$enjeu$action %in% "refus", ],
                            paste(poste, table, colonne, motif, composante))
b0_175 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 10000))
bR_175 <- b2_base_capital(capital = NA, paiements = data.frame(date = D("2024-10-01"), montant = 10000))
# C175-1 (mesure m175-1 d'actuary) : salaire_reference de type character (type_incompatible) et PR1
# négatif (D09) : la ligne D09 liste P1 (NA avant) ; copies de l'enjeu 4 -> 5 (P1, prestations,
# montant, D09, prestations_ecartees) ; arrêts inchangés
r_175_1 <- calculer_provisions(within(b0_175, { affiliations$salaire_reference <- as.character(affiliations$salaire_reference)
                                                prestations$montant[1L] <- -10000 }), p_c1, tid)
verifier_egal("#175 C175-1 : ligne D09 de PR1 : postes_arretes deces/sinistres_declares_non_regles ; neuf copies refus (deux vers tardifs : arrêt du bilan sur une colonne lue par la composante cout_moyen, limite du § D.7, (i), #259 ; deux vers maintien_garantie_deces, qui la lit aussi, #414) ; P1, P2 et tardifs arrêtés type_incompatible, P3 calculé",
              list(rt_175(r_175_1), cop_175(r_175_1), arr_175(r_175_1)),
              list(c("affiliations salaire_reference type_incompatible deces/capitaux_non_reclames;deces/maintien_garantie_deces;deces/sinistres_declares_non_regles;deces/tardifs",
                     "prestations montant D09 deces/sinistres_declares_non_regles"),
                   c("sinistres_declares_non_regles affiliations salaire_reference type_incompatible paiements_cumules",
                     "capitaux_non_reclames affiliations salaire_reference type_incompatible paiements_cumules",
                     "tardifs affiliations salaire_reference type_incompatible paiements_cumules",
                     "maintien_garantie_deces affiliations salaire_reference type_incompatible paiements_cumules",
                     "sinistres_declares_non_regles affiliations salaire_reference type_incompatible capital_fixe",
                     "capitaux_non_reclames affiliations salaire_reference type_incompatible capital_fixe",
                     "tardifs affiliations salaire_reference type_incompatible capital_fixe",
                     "maintien_garantie_deces affiliations salaire_reference type_incompatible capital_fixe",
                     "sinistres_declares_non_regles prestations montant D09 prestations_ecartees"),
                   c("capitaux_non_reclames arrete type_incompatible", "provision_mathematique_temporaire_deces calcule NA",
                     "sinistres_declares_non_regles arrete type_incompatible", "tardifs arrete type_incompatible",
                     "total arrete poste_arrete:capitaux_non_reclames;maintien_garantie_deces;sinistres_declares_non_regles;tardifs")))
# C175-2 (constat M1 de l'audit de #72) : capital reconstitué, salaire de AF1 négatif et PR1
# négatif (D09 tous deux) : la ligne d'affiliations liste P1 (NA avant) ; copies 1 -> 3 ; P1
# arrêté D09 (PR1, phase 1), P2 et P3 calculés
r_175_2 <- calculer_provisions(within(bR_175, { affiliations$salaire_reference[1L] <- -30000; prestations$montant[1L] <- -10000 }),
                               p_c1, tid)
verifier_egal("#175 C175-2 : ligne D09 d'AF1 : postes_arretes deces/sinistres_declares_non_regles ; trois copies refus ; P1 arrêté D09",
              list(rt_175(r_175_2), cop_175(r_175_2), arr_175(r_175_2)),
              list(c("affiliations salaire_reference D09 deces/sinistres_declares_non_regles",
                     "prestations montant D09 deces/sinistres_declares_non_regles"),
                   c("sinistres_declares_non_regles affiliations salaire_reference D09 paiements_cumules",
                     "sinistres_declares_non_regles affiliations salaire_reference D09 capital_fixe",
                     "sinistres_declares_non_regles prestations montant D09 prestations_ecartees"),
                   c("capitaux_non_reclames calcule NA", "provision_mathematique_temporaire_deces calcule NA",
                     "sinistres_declares_non_regles arrete D09", "tardifs calcule NA",
                     "total arrete poste_arrete:sinistres_declares_non_regles")))
# C175-3 (invariance) : quatre causes, nature_contrat de type integer (type_incompatible, arrêt du
# bilan sur contrats, qui ne décide pas de la population de P1), PR1 négatif (D09, prestations,
# phase 1), salaire de AF1 négatif (D09, affiliations, table différée), ligne de parametres de GS1
# au nom manquant (manquant_obligatoire, table parametres refusée en portée table : voie du
# capital non déterminée, reconstitution possible ; constat M1 de la revue finale) ; base à deux
# paiements (PR1, PR2) et deux affiliations (AF1, AF9 d'un assuré AS9 sans sinistre). Les lignes
# D09 listent P1 avec les quatre causes, sans chacune des autres, seules, AF1 avec chaque autre
# cause seule, et lignes de prestations, d'affiliations, d'assures et de parametres en ordre
# inverse ; motif publié avec les quatre causes : type_incompatible (mesuré). Avant (a3219d4) : NA
# avec les trois premières causes (arrêt du bilan) ; avant (eeb6ce1) : NA pour la ligne
# d'affiliations dès que la cause parametres est présente.
b3_175 <- b2_base_capital(capital = NA, paiements = data.frame(date = D(c("2024-10-01", "2024-11-01")), montant = c(10000, 5000)))
b3_175$affiliations <- rbind(b3_175$affiliations, transform(b3_175$affiliations, id_affiliation = "AF9", id_assure = "AS9"))
b3_175$assures <- rbind(b3_175$assures, transform(b3_175$assures, id_assure = "AS9"))
causes_175 <- list(bilan = function(b) { b$contrats$nature_contrat <- 1L; b },
                   pr1 = function(b) { b$prestations$montant[1L] <- -10000; b },
                   af1 = function(b) { b$affiliations$salaire_reference[1L] <- -30000; b },
                   parametres = function(b) { b$parametres <- rbind(b$parametres, b2_tab("parametres", id_garantie_souscrite = "GS1",
                                                                                        parametre = NA_character_, valeur = 1)); b })
avec_175 <- function(noms) Reduce(function(x, f) f(x), causes_175[noms], b3_175)
d09_175 <- function(b) { r <- calculer_provisions(b, p_c1, tid); x <- r$donnees$refus_tables
  list(paste(x$table, x$postes_arretes)[x$motif == "D09"], arr_175(r)[3L]) }
inverse_175 <- local({ b <- avec_175(names(causes_175))
  for (t in c("prestations", "affiliations", "assures", "parametres")) b[[t]] <- b[[t]][rev(seq_len(nrow(b[[t]]))), ]
  b })
p1_175 <- "deces/sinistres_declares_non_regles"
# maintien_garantie_deces (#414) : exposé à la ligne d'affiliations quand la cause `bilan` (nature_contrat
# illisible) laisse sa population non déterminée (cas (b)) ; aucune unité sinon ; prestations non lues
m1_175 <- paste0("deces/maintien_garantie_deces;", p1_175)
verifier_egal("#175 C175-3 : postes_arretes des lignes D09 identiques (hors maintien_garantie_deces, exposé sous la cause bilan, #414) avec les quatre causes, sans le bilan, sans PR1, sans AF1, sans parametres, PR1 et AF1 seules, AF1 avec chaque autre cause seule, et en ordre inverse des lignes ; P1 arrêté type_incompatible avec le bilan, manquant_obligatoire avec parametres sans le bilan, D09 sinon",
              list(d09_175(avec_175(names(causes_175))), d09_175(avec_175(c("pr1", "af1", "parametres"))),
                   d09_175(avec_175(c("bilan", "af1", "parametres"))), d09_175(avec_175(c("bilan", "pr1", "parametres"))),
                   d09_175(avec_175(c("bilan", "pr1", "af1"))), d09_175(avec_175("pr1")), d09_175(avec_175("af1")),
                   d09_175(avec_175(c("af1", "bilan"))), d09_175(avec_175(c("af1", "pr1"))), d09_175(avec_175(c("af1", "parametres"))),
                   d09_175(inverse_175)),
              list(list(paste(c("affiliations", "prestations"), c(m1_175, p1_175)), "sinistres_declares_non_regles arrete type_incompatible"),
                   list(paste(c("affiliations", "prestations"), p1_175), "sinistres_declares_non_regles arrete manquant_obligatoire"),
                   list(paste("affiliations", m1_175), "sinistres_declares_non_regles arrete type_incompatible"),
                   list(paste("prestations", p1_175), "sinistres_declares_non_regles arrete type_incompatible"),
                   list(paste(c("affiliations", "prestations"), c(m1_175, p1_175)), "sinistres_declares_non_regles arrete type_incompatible"),
                   list(paste("prestations", p1_175), "sinistres_declares_non_regles arrete D09"),
                   list(paste("affiliations", p1_175), "sinistres_declares_non_regles arrete D09"),
                   list(paste("affiliations", m1_175), "sinistres_declares_non_regles arrete type_incompatible"),
                   list(paste(c("affiliations", "prestations"), p1_175), "sinistres_declares_non_regles arrete D09"),
                   list(paste("affiliations", p1_175), "sinistres_declares_non_regles arrete manquant_obligatoire"),
                   list(paste(c("affiliations", "prestations"), c(m1_175, p1_175)), "sinistres_declares_non_regles arrete type_incompatible")))
# C175-3 bis (constat M1 de la revue finale ; erratum donnees 1.9.4, (iii) (e)) : capital
# reconstitué, salaire de AF1 négatif (D09), table parametres refusée en portée table par une
# autre cause que le nom manquant : nom hors du domaine (capital_forfaitair, hors_domaine) ou
# ligne d'une garantie souscrite GSX absente (D04b) ; la ligne d'affiliations liste P1, ses deux
# copies refus de l'enjeu y sont (P1 exposé à AF1) ; motif publié : celui de parametres.
# Témoin de restriction : parametres à zéro ligne (absence connue, voie « aucune ») : la ligne
# reste à NA, aucune copie, P1 arrêté parametre_non_determine. Avant (eeb6ce1) : NA et aucune
# copie dans les deux premiers cas.
k_175 <- within(b2_base_capital(capital = NA), affiliations$salaire_reference[1L] <- -30000)
kr_175 <- function(b) { r <- calculer_provisions(b, p_c1, tid)
  list(rt_175(r), grep(" affiliations ", cop_175(r), value = TRUE), arr_175(r)[3L]) }
af1_cop_175 <- c("sinistres_declares_non_regles affiliations salaire_reference D09 paiements_cumules",
                 "sinistres_declares_non_regles affiliations salaire_reference D09 capital_fixe")
verifier_egal("#175 C175-3 bis : table parametres refusée (hors_domaine, D04b) : ligne D09 d'AF1 à P1, deux copies refus ; parametres vide (témoin) : NA, aucune copie, P1 arrêté parametre_non_determine ; la ligne de portée table liste aussi tardifs (composante cout_moyen, lectrice de parametres, #259)",
              list(kr_175(within(k_175, parametres <- rbind(parametres, b2_tab("parametres", id_garantie_souscrite = "GS1",
                                                                               parametre = "capital_forfaitair", valeur = 1)))),
                   kr_175(within(k_175, parametres <- rbind(parametres, b2_tab("parametres", id_garantie_souscrite = "GSX",
                                                                               parametre = "capital_forfaitaire", valeur = 1)))),
                   kr_175(within(k_175, parametres <- parametres[0L, ]))),
              list(list(c("parametres parametre hors_domaine deces/capitaux_non_reclames;deces/maintien_garantie_deces;deces/provision_mathematique_temporaire_deces;deces/sinistres_declares_non_regles;deces/tardifs",
                          paste("affiliations salaire_reference D09", p1_175)), af1_cop_175, "sinistres_declares_non_regles arrete hors_domaine"),
                   list(c("parametres id_garantie_souscrite D04b deces/capitaux_non_reclames;deces/maintien_garantie_deces;deces/provision_mathematique_temporaire_deces;deces/sinistres_declares_non_regles;deces/tardifs",
                          paste("affiliations salaire_reference D09", p1_175)), af1_cop_175, "sinistres_declares_non_regles arrete D04b"),
                   list("affiliations salaire_reference D09 NA", character(0), "sinistres_declares_non_regles arrete parametre_non_determine")))
# C175-3 ter (non-régression de P3, témoin) : base de P3 à cotisation (b2_base_p3()), nature du
# premier contrat hors du domaine (portée ligne) et ligne de parametres de GS2 au nom manquant
# (table refusée) : la ligne de contrats liste toujours P3 (le prédicat de l'âge de fin reste
# inconnu, .population_p3(), sans changement de code) ; les trois postes arrêtés
# manquant_obligatoire.
p3_175 <- within(b2_base_p3(cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200)),
                 { contrats$nature_contrat[1L] <- "hors"
                   parametres <- rbind(parametres, b2_tab("parametres", id_garantie_souscrite = "GS2", parametre = NA_character_, valeur = 1)) })
r_175_p3 <- calculer_provisions(p3_175, p_c1, tid)
verifier_egal("#175 C175-3 ter : nature hors domaine et parametres refusée : la ligne de contrats liste P3 ; trois postes arrêtés manquant_obligatoire",
              list(rt_175(r_175_p3)[1L], arr_175(r_175_p3)[1:3]),
              list("contrats nature_contrat hors_domaine deces/provision_mathematique_temporaire_deces",
                   c("capitaux_non_reclames arrete manquant_obligatoire", "provision_mathematique_temporaire_deces arrete manquant_obligatoire",
                     "sinistres_declares_non_regles arrete manquant_obligatoire")))
# C175-4 (cas (b)) : id_beneficiaire de BE1 manquant (portée table : beneficiaires décide de la
# partition, P1 et P2 arrêtés par le bilan) et PR1 négatif : la ligne D09 liste P1 et P2 (NA
# avant) ; deux copies refus de plus (prestations_ecartees, P1 et P2)
r_175_4 <- calculer_provisions(within(b0_175, { beneficiaires$id_beneficiaire[1L] <- NA; prestations$montant[1L] <- -10000 }),
                               p_c1, tid)
verifier_egal("#175 C175-4 : ligne D09 de PR1 : postes_arretes P2 et P1 ; copies refus de la ligne D09 pour P1 et P2 ; P1 et P2 arrêtés manquant_obligatoire",
              list(rt_175(r_175_4)[2L], grep(" prestations ", cop_175(r_175_4), value = TRUE), arr_175(r_175_4)[c(1L, 3L)]),
              list("prestations montant D09 deces/capitaux_non_reclames;deces/sinistres_declares_non_regles",
                   c("sinistres_declares_non_regles prestations montant D09 prestations_ecartees",
                     "capitaux_non_reclames prestations montant D09 prestations_ecartees"),
                   c("capitaux_non_reclames arrete manquant_obligatoire", "sinistres_declares_non_regles arrete manquant_obligatoire")))
# C175-5 (cas (c), garde des garanties invisibles) : base construite, contrat CTC1 d'effet au
# 2026-03-01 (D11a conserver) ou garantie GSC1 d'effet au 2026-03-01 (D10b conserver), paiement
# PRR3 du dossier DOR3 négatif (D09) : DOR3, dossier de l'exception, unité possible de P1 et de
# P2, lit PRR3 par sa clé : postes_arretes P2 et P1 (NA avant) ; P1 et P2 arrêtés
# parametre_non_determine (garde, inchangé), P3 calculé (3 710,67098199391, inchangé). GSC1
# invisible, salaire de AFR1 (contrat CTC1, retenu) négatif : affiliations rattachées par la
# garantie souscrite, rattachement non déterminé : P2 et P1 (NA avant)
prr3_175 <- function(b) within(b, prestations$montant[prestations$id_prestation == "PRR3"] <- -40000)
b_ge_175 <- base
b_ge_175$garanties_souscrites$date_effet[1L] <- D("2026-03-01")
r_175_5 <- list(calculer_provisions(prr3_175(b_ct), plan_d10b(d11a("conserver", "conserver", "conserver", "conserver")), tid),
                calculer_provisions(prr3_175(b_ge_175), plan_d10b(d10b("conserver", "conserver", "conserver", "conserver")), tid),
                calculer_provisions(within(b_ge_175, affiliations$salaire_reference[affiliations$id_affiliation == "AFR1"] <- -30000),
                                    plan_d10b(d10b("conserver", "conserver", "conserver", "conserver")), tid))
verifier_egal("#175 C175-5 : dossiers des garanties invisibles, unités possibles de P1 et de P2 : PRR3 de DOR3 refusée (CTC1 ou GSC1 d'effet postérieur) et AFR1 refusée (rattachement non déterminé) : postes_arretes P2 et P1 ; P1 et P2 arrêtés parametre_non_determine, P3 calculé",
              lapply(r_175_5, function(r) list(rt_175(r), arr_175(r)[1:3],
                                               r$provisions$montant[r$provisions$poste == P3 & r$provisions$segmentation == "ensemble"])),
              c(rep(list(list("prestations montant D09 deces/capitaux_non_reclames;deces/sinistres_declares_non_regles",
                              c("capitaux_non_reclames arrete parametre_non_determine", "provision_mathematique_temporaire_deces calcule NA",
                                "sinistres_declares_non_regles arrete parametre_non_determine"), 3710.67098199391)), 2L),
                list(list("affiliations salaire_reference D09 deces/capitaux_non_reclames;deces/sinistres_declares_non_regles",
                          c("capitaux_non_reclames arrete parametre_non_determine", "provision_mathematique_temporaire_deces calcule NA",
                            "sinistres_declares_non_regles arrete parametre_non_determine"), 3710.67098199391))),
              tolerance = EPS)
# Erratum donnees 1.9.6 (#175, reprise ; visa du mainteneur) : (i) état non déterminé : un
# événement exclu pour engagement ne le rend plus non déterminé ; seule une valeur refusée d'une
# colonne lue par l'automate, ou une date d'effet tenue pour inconnue d'un événement d'un type de
# TYPES_AUTOMATE, le rend. T1 : base construite, EVR1B copie de EVR1 saisie un jour plus tard
# (D01b, exclure pour les quatre familles), salaire de AFR1 négatif (D09) : DOR1 capital_du,
# affiliations non lues : postes_arretes NA ; T2 : de plus, montant de EVR1B négatif (D09, ligne
# exclue) : NA pour les deux lignes. Provisions inchangées, toutes calculées. Avant la reprise :
# P1 listé (Q1, invariant violé) ; a3219d4 : NA (sans exposition), même résultat.
evr1b_175 <- function(b) { e <- b$evenements[b$evenements$id_evenement == "EVR1", ]; e$id_evenement <- "EVR1B"
  e$date_saisie <- e$date_saisie + 1; b$evenements <- rbind(b$evenements, e); b }
af_175 <- function(b, id) { b$affiliations$salaire_reference[b$affiliations$id_affiliation == id] <- -30000; b }
excl_175 <- function(m, action) { p <- p_c1; p$donnees$exclusions <- c(p$donnees$exclusions, lapply(ns$FAMILLES_CALCUL, function(f)
  list(motif = m, famille = f, action = action))); p }
b_t1_175 <- af_175(evr1b_175(base), "AFR1")
b_t2_175 <- within(b_t1_175, evenements$montant[evenements$id_evenement == "EVR1B"] <- -1e5)
r_175_t <- list(calculer_provisions(b_t1_175, excl_175("D01b", "exclure"), tid), calculer_provisions(b_t2_175, excl_175("D01b", "exclure"), tid))
r2725 <- lapply(r_175_t, function(r) { x <- r$provisions[r$provisions$segmentation == "ensemble" & r$provisions$poste != POSTE_MAINTIEN, ]
  list(r$donnees$refus_tables$postes_arretes, x$statut_calcul, x$montant) })
verifier_egal("#175 1.9.6 (i) T1 et T2 : événement exclu (D01b) : état déterminé, affiliations non lues : postes_arretes NA (affiliations ; evenements) ; P1 341 949,85030136978, P2 103 936, P3 4 275,98605048706, tardifs 0 (#259), total 450 161,83635185681, calculés",
              lapply(r2725, function(z) { z[[3L]] <- z[[3L]][-4L]; z }),
              list(list(NA_character_, rep("calcule", 5L), c(103936, 4275.98605048706, 341949.85030136978, 450161.83635185681)),
                   list(c(NA_character_, NA_character_), rep("calcule", 5L),
                        c(103936, 4275.98605048706, 341949.85030136978, 450161.83635185681))), tolerance = EPS)
# zéros exacts par construction (tardifs : nombre nul, montant affecté à 0 par la règle produit)
verifier_egal("#175 1.9.6 (i) T1 et T2 : tardifs à 0 exact", lapply(r2725, function(z) z[[3L]][4L]), rep(list(0), 2L))
# (ii) cas (c), garantie GSC1 d'effet au 2026-03-01 (D10b conserver) : une unité dont la
# garantie est hors de la vue ne lit ni garanties_souscrites ni parametres, et seulement les
# affiliations de l'assuré de son sinistre. (a) capital_forfaitaire de GSI1 (contrat individuel)
# négatif : P3 seul ; (b) AFX d'un assuré ASX sans sinistre (contrat CTC1), salaire négatif : NA,
# P1 et P2 arrêtés parametre_non_determine, P3 3 710,67098199391 ; (c) AFR1 (assuré ASR1 de
# DOR1) : P2 et P1 (C175-5, inchangé). Avant la reprise : (a) P2, P3 et P1 ; (b) P2 et P1.
b_ge2_175 <- base
b_ge2_175$garanties_souscrites$date_effet[1L] <- D("2026-03-01")
p_ge_175 <- excl_175("D10b", "conserver")
b_qa_175 <- within(b_ge2_175, parametres$valeur[parametres$id_garantie_souscrite == "GSI1" & parametres$parametre == "capital_forfaitaire"] <- -100000)
b_qb_175 <- b_ge2_175
b_qb_175$assures <- rbind(b_qb_175$assures, transform(b_qb_175$assures[b_qb_175$assures$id_assure == "ASR1", ], id_assure = "ASX"))
b_qb_175$affiliations <- rbind(b_qb_175$affiliations, transform(b_qb_175$affiliations[1L, ], id_affiliation = "AFX", id_assure = "ASX",
                                                                salaire_reference = -30000))
r_175_q <- list(calculer_provisions(b_qa_175, p_ge_175, tid), calculer_provisions(b_qb_175, p_ge_175, tid))
verifier_egal("#175 1.9.6 (ii) cas (c) : (a) paramètre refusé de GSI1 : postes_arretes P3 seul ; (b) affiliation d'un assuré sans sinistre : NA, P1 et P2 arrêtés parametre_non_determine, P3 3 710,67098199391",
              list(r_175_q[[1L]]$donnees$refus_tables$postes_arretes, r_175_q[[2L]]$donnees$refus_tables$postes_arretes, arr_175(r_175_q[[2L]])[1:3],
                   r_175_q[[2L]]$provisions$montant[r_175_q[[2L]]$provisions$poste == P3 & r_175_q[[2L]]$provisions$segmentation == "ensemble"]),
              list("deces/provision_mathematique_temporaire_deces", NA_character_,
                   c("capitaux_non_reclames arrete parametre_non_determine", "provision_mathematique_temporaire_deces calcule NA",
                     "sinistres_declares_non_regles arrete parametre_non_determine"), 3710.67098199391), tolerance = EPS)
# (iii) ligne refusée de visibilité non déterminée (P1 et P2) : date d'effet de CTC1 manquante
# (D03i) ; sous conserver, P1, P2 et P3 arrêtés D03i ; W1 et W2 : salaire de AFR5A, de AFR3
# négatif (lignes masquées par leur contrat, identifiants dans la ligne affiliations de
# visibilite_non_determinee) : P2 et P1 (NA avant) ; W3 : PRR3 négatif (DOR3 retenu) : P2 et P1
# (inchangé depuis la première version de #175 ; NA sur a3219d4) ; W4 : D03i sous exclure, AFR5A :
# NA, P1 = P2 = 0, P3 3 710,67098199391.
b_w_175 <- base
b_w_175$contrats$date_effet[b_w_175$contrats$id_contrat == "CTC1"] <- NA
r_175_w <- list(calculer_provisions(af_175(b_w_175, "AFR5A"), excl_175("D03i", "conserver"), tid),
                calculer_provisions(af_175(b_w_175, "AFR3"), excl_175("D03i", "conserver"), tid),
                calculer_provisions(within(b_w_175, prestations$montant[prestations$id_prestation == "PRR3"] <- -40000),
                                    excl_175("D03i", "conserver"), tid),
                calculer_provisions(af_175(b_w_175, "AFR5A"), excl_175("D03i", "exclure"), tid))
p12_175 <- "deces/capitaux_non_reclames;deces/sinistres_declares_non_regles"
# lignes d'affiliations : maintien_garantie_deces aussi (#414), sa population étant non déterminée sous D03i
m12_175 <- "deces/capitaux_non_reclames;deces/maintien_garantie_deces;deces/sinistres_declares_non_regles"
d03i_175 <- c("capitaux_non_reclames arrete D03i", "provision_mathematique_temporaire_deces arrete D03i",
              "sinistres_declares_non_regles arrete D03i")
# tardifs (#259) : sous conserver, arrêté D03i par le bilan, règle générale du § D.7, (i) : la
# ligne de CTC1, de visibilité non déterminée, est lue par la composante nombre (contrats.id_contrat,
# LECTURES_TRIANGLE ; famille triangle, qui n'exclut pas D03i), la population des survenances est
# donc indéterminée ; ce n'est pas la limite du § D.7, (i) (refus sur une colonne lue par cout_moyen
# seule, sans unité valorisée) ; calculé (0) sous exclure
d03i_tard_175 <- c(d03i_175, "tardifs arrete D03i")
r2776 <- lapply(r_175_w, function(r) { x <- r$provisions[r$provisions$segmentation == "ensemble" & !(r$provisions$poste %in% c("total", POSTE_MAINTIEN)), ]
  list(r$donnees$refus_tables$postes_arretes, paste(x$poste, x$statut_calcul, x$motif_arret), x$montant) })
verifier_egal("#175 1.9.6 (iii) W1 à W4 : AFR5A, AFR3, PRR3 refusées sous D03i conserver : P2 et P1, quatre postes arrêtés D03i (tardifs, #259 : règle générale du § D.7, (i), contrats.id_contrat de CTC1 lu par la composante nombre, population des survenances indéterminée) ; AFR5A sous exclure : NA, P1 = P2 = tardifs = 0, P3 3 710,67098199391",
              c(r2776[1:3], list(list(r2776[[4L]][[1L]], r2776[[4L]][[2L]], r2776[[4L]][[3L]][-c(1L, 3L, 4L)]))),
              c(lapply(c(m12_175, m12_175, p12_175), function(x) list(x, d03i_tard_175, rep(NA_real_, 4L))),
                list(list(NA_character_, c("capitaux_non_reclames calcule NA", "provision_mathematique_temporaire_deces calcule NA",
                                           "sinistres_declares_non_regles calcule NA", "tardifs calcule NA"),
                          3710.67098199391))), tolerance = EPS)
# zéros exacts par construction (postes sans dossier : somme vide ; tardifs : nombre nul)
verifier_egal("#175 1.9.6 (iii) W4 : AFR5A sous exclure : P2, P1 et tardifs à 0 exact", r2776[[4L]][[3L]][c(1L, 3L, 4L)], c(0, 0, 0))
# D1 (audit, constat A ; actuary) : la ligne refusée masquée est reconnue par son statut de
# visibilité (lignes_visibilite_nd_vue()), non par les identifiants publiés (dix au plus) : onze
# affiliations de plus sous CTC1 (AFA01 à AFA11, seize lignes masquées), D03i conserver : AFR5A
# refusée, P2 et P1 (avant la correction : NA) ; sans ajout, même valeur (W1) ; AFA01 refusée
# (hors des dix identifiants publiés) : P2 et P1 (avant : NA). a3219d4 : NA dans les trois cas.
x_175 <- b_w_175$affiliations[b_w_175$affiliations$id_affiliation == "AFR5A", ]
b_d1_175 <- b_w_175
b_d1_175$affiliations <- rbind(b_d1_175$affiliations, do.call(rbind, lapply(sprintf("AFA%02d", 1:11), function(i) transform(x_175, id_affiliation = i))))
r_175_d1 <- list(calculer_provisions(af_175(b_d1_175, "AFR5A"), excl_175("D03i", "conserver"), tid),
                 calculer_provisions(af_175(b_d1_175, "AFA01"), excl_175("D03i", "conserver"), tid))
verifier_egal("#175 D1 : seize affiliations masquées : AFR5A refusée, puis AFA01 refusée : postes_arretes P2 et P1 ; P1, P2, P3 arrêtés D03i",
              lapply(r_175_d1, function(r) list(r$donnees$refus_tables$postes_arretes, arr_175(r)[1:3])),
              rep(list(list(m12_175, d03i_175)), 2L))
# T4 : l'invariant ci-dessous parcourt aussi les dix couples de référence
# (les dix couples du capital décès, COUPLES_DECES ; les couples des rentes, #281, n'y entrent pas)
i_deces <- match(COUPLES_DECES, COUPLES_REFERENCE$couple)
couples_175 <- lapply(i_deces, function(i) calculer_couple(entrees_couple(i)))
# C175-6 (invariant) : sur tous les résultats de calculer_provisions() gardés par cette part (objets
# resultat_provie, à toute profondeur des listes de son environnement ; les deux autres parts le
# vérifient sur les leurs par verifier_resultats(), aides), chaque poste de
# postes_arretes d'une ligne de refus_tables est arrêté (statut_calcul `arrete`, segmentation
# ensemble) ; au moins une ligne de portée ligne liste un poste arrêté par une autre cause que la
# sienne (exposition : NA avant, a3219d4).
env_175 <- environment()
resultats_175 <- list()
parcourir_175 <- function(x, prof) {
  if (inherits(x, "resultat_provie")) resultats_175[[length(resultats_175) + 1L]] <<- x
  else if (is.list(x) && is.null(oldClass(x)) && prof < 3L) for (y in x) parcourir_175(y, prof + 1L)
}
for (n in ls(env_175)) parcourir_175(get(n, envir = env_175), 0L)
inv_175 <- vapply(resultats_175, function(r) {
  rt <- r$donnees$refus_tables
  pv <- r$provisions[r$provisions$segmentation == "ensemble", ]
  arretes <- paste(pv$garantie, pv$poste, sep = "/")[pv$statut_calcul == "arrete"]
  all(unlist(strsplit(rt$postes_arretes[!is.na(rt$postes_arretes)], ";", fixed = TRUE)) %in% arretes)
}, NA)
autre_175 <- vapply(resultats_175, function(r) {
  rt <- r$donnees$refus_tables
  pv <- r$provisions[r$provisions$segmentation == "ensemble", ]
  m <- stats::setNames(pv$motif_arret, paste(pv$garantie, pv$poste, sep = "/"))
  any(vapply(which(rt$portee == "ligne" & !is.na(rt$postes_arretes)), function(i) {
    any(m[strsplit(rt$postes_arretes[i], ";", fixed = TRUE)[[1L]]] != rt$motif[i])
  }, NA))
}, NA)
verifier("#175 C175-6 : postes_arretes inclus dans les postes arrêtés, sur tous les résultats gardés par ce fichier ; au moins une ligne de portée ligne liste un poste arrêté par une autre cause",
         length(resultats_175) > 20L && all(inv_175) && any(autre_175))
informer(paste0("#175 C175-6 : ", length(resultats_175), " résultats de calculer_provisions() parcourus, ", sum(autre_175),
                " avec une ligne de portée ligne exposée à un poste arrêté par une autre cause"))

section("#190 (2/2) : arrêt montant_non_fini du poste, du segment et du total (spécification de B2, § 6.1, § 6.2, § 6.4, erratum v1.0.26 ; M844, M847, M848)")

# Bases adverses (« avant » mesuré à 50c170d, parent du commit ; scénarios de l'avis 0b-1, m14 et
# m15, reconstruits d'après leur description, mêmes valeurs avant). Un calcul qui lève une
# erreur rend son message, pour que le constat avant reste lisible.
essai_190 <- function(b, pl) tryCatch(calculer_provisions(b, pl, tid), error = function(e) conditionMessage(e))
P3_190 <- "provision_mathematique_temporaire_deces"
cel_190 <- function(r, poste, seg = "ensemble") {
  if (is.character(r)) return(r)
  q <- r$provisions[r$provisions$poste == poste & r$provisions$segment == seg, , drop = FALSE]
  list(q$montant, q$nombre_dossiers, q$statut_resultat, q$statut_calcul, q$motif_arret)
}
cellules_190 <- function(r) {
  if (is.character(r)) return(r)
  # maintien_garantie_deces (#414), calculé à 0 sans unité, écarté
  x <- r$provisions[r$provisions$poste != POSTE_MAINTIEN, ]
  paste(x$poste, x$segmentation, x$segment, x$statut_calcul, x$motif_arret)
}
arrete_190 <- function(motif) list(NA_real_, NA_integer_, NA_character_, "arrete", motif)
# C190-3 (m14) : base construite, salaires x 1,0368e303, COC1 = 1e306 : P1, P2 et P3 finis,
# totaux `ensemble` et `collectif_obligatoire` non finis
b_m14 <- base
b_m14$affiliations$salaire_reference <- b_m14$affiliations$salaire_reference * 1.0368e303
b_m14$cotisations$montant[b_m14$cotisations$id_cotisation == "COC1"] <- 1e306
r_m14 <- essai_190(b_m14, p_c1)
verifier_egal("C190-3 : postes finis, totaux ensemble et collectif_obligatoire non finis : ces deux cellules seules arrêtées montant_non_fini (total arrêté sans poste arrêté) ; P1 1,79583447859200e308, P2 103 935,99999999999, P3 4,7109589041095883e305, calculés ; total individuel 3 710,6709819939083 (avant, 50c170d : les deux totaux Inf, calculés)",
              list(cel_190(r_m14, "total"), cel_190(r_m14, "total", "collectif_obligatoire"), cel_190(r_m14, "total", "individuel"),
                   cel_190(r_m14, "sinistres_declares_non_regles"), cel_190(r_m14, "capitaux_non_reclames"), cel_190(r_m14, P3_190)),
              list(arrete_190("montant_non_fini"), arrete_190("montant_non_fini"),
                   list(3710.6709819939083, 0L, "exact", "calcule", NA_character_),
                   list(1.7958344785920001e308, 4L, "jugement_expert", "calcule", NA_character_),
                   list(103935.99999999999, 1L, "exact", "calcule", NA_character_),
                   list(4.7109589041095883e305, 0L, "approximation_numerique", "calcule", NA_character_)), tolerance = EPS)
# C190-4 et C190-5 (m15) : COC1 = 1,6e308 (part de P3 infinie) ; et une annulation de -1,6e308
# sur la même période (parts opposées : rowsum() rend NaN)
b_m15 <- base
b_m15$cotisations$montant[b_m15$cotisations$id_cotisation == "COC1"] <- 1.6e308
b_m15n <- b_m15
co_190 <- b_m15n$cotisations[b_m15n$cotisations$id_cotisation == "COC1", , drop = FALSE]
co_190$id_cotisation <- "COC3"
co_190$nature_mouvement <- "annulation"
co_190$montant <- -1.6e308
b_m15n$cotisations <- rbind(b_m15n$cotisations, co_190)
r_m15 <- essai_190(b_m15, p_c1)
r_m15n <- essai_190(b_m15n, p_c1)
cellules_m15 <- c(paste(P3_190, "ensemble ensemble arrete montant_non_fini"),
                  paste(P3_190, "nature_contrat collectif_obligatoire arrete montant_non_fini"),
                  paste("capitaux_non_reclames", c("ensemble ensemble", "nature_contrat collectif_obligatoire"), "calcule NA"),
                  paste("sinistres_declares_non_regles", c("ensemble ensemble", "nature_contrat collectif_obligatoire"), "calcule NA"),
                  paste("total", c("ensemble ensemble", "nature_contrat collectif_obligatoire"), "arrete", paste0("poste_arrete:", P3_190)))
cellules_m15 <- cellules_m15[c(3L, 4L, 1L, 2L, 5L, 6L, 7L, 8L)]
# tardifs (#259) : cellules ensemble et nature_contrat/non_determine (0, calculées) ; P3 arrêté
# et total arrêtés aussi pour ce segment
cellules_m15 <- c(cellules_m15[1:4], paste(P3_190, "nature_contrat non_determine arrete montant_non_fini"), cellules_m15[5:6],
                  paste("tardifs", c("ensemble ensemble", "nature_contrat non_determine"), "calcule NA"), cellules_m15[7:8],
                  paste("total nature_contrat non_determine arrete", paste0("poste_arrete:", P3_190)))
verifier_egal("C190-4 et C190-5 : COC1 = 1,6e308 (P3 Inf), puis avec une annulation de -1,6e308 (P3 NaN) : P3 arrêté montant_non_fini, sans identifiant publié, ses cellules de segment comprises ; totaux arrêtés poste_arrete ; P1 et P2 inchangés (avant, 50c170d : P3 et totaux Inf, calculés ; avec l'annulation : erreur interne « montant NA dans le total de P3 »)",
              list(cellules_190(r_m15), cellules_190(r_m15n), cel_190(r_m15, P3_190), cel_190(r_m15n, P3_190),
                   cel_190(r_m15n, "sinistres_declares_non_regles")[[1L]],
                   if (is.character(r_m15n)) r_m15n else
                     is.null(ns$lire_liste(charToRaw(with(r_m15n$fiche$parametres_retenus$postes, parametres[poste == P3_190])))$identifiant_arret)),
              list(cellules_m15, cellules_m15, arrete_190("montant_non_fini"), arrete_190("montant_non_fini"),
                   341949.85030136978, TRUE))
# C190-6 : segment non fini d'un poste fini, de bout en bout. Base construite et trois contrats
# collectifs de garantie deces (copies de CTC1, GSC1 et de ses paramètres), chacun d'une
# cotisation d'un jour (2026-01-01, part = montant x (1 - 0,05)) : CTC2 et CTC3 obligatoires,
# 1e308 chacun (parts 9,5e307) ; CTF1 facultatif, annulation de -1e308 (part -9,5e307, P3 collectif
# n'a pas de plancher). P3 = 9,4999999999999993e307, fini ; segment collectif_obligatoire Inf.
b_seg <- base
ct_190 <- base$contrats[base$contrats$id_contrat == "CTC1", , drop = FALSE]
gs_190 <- base$garanties_souscrites[base$garanties_souscrites$id_garantie_souscrite == "GSC1", , drop = FALSE]
pa_190 <- base$parametres[base$parametres$id_garantie_souscrite == "GSC1", , drop = FALSE]
co1_190 <- base$cotisations[base$cotisations$id_cotisation == "COC1", , drop = FALSE]
for (k in 1:3) {
  idc <- c("CTC2", "CTC3", "CTF1")[k]
  idg <- c("GSC2", "GSC3", "GSF1")[k]
  b_seg$contrats <- rbind(b_seg$contrats, transform(ct_190, id_contrat = idc,
                                                    nature_contrat = c("collectif_obligatoire", "collectif_obligatoire", "collectif_facultatif")[k]))
  b_seg$garanties_souscrites <- rbind(b_seg$garanties_souscrites, transform(gs_190, id_garantie_souscrite = idg, id_contrat = idc))
  b_seg$parametres <- rbind(b_seg$parametres, transform(pa_190, id_garantie_souscrite = idg))
  b_seg$cotisations <- rbind(b_seg$cotisations, transform(co1_190, id_cotisation = c("COC4", "COC5", "COF1")[k], id_garantie_souscrite = idg,
                                                          debut_periode = D("2026-01-01"), fin_periode = D("2026-01-01"),
                                                          date_mouvement = D("2025-12-15"), montant = c(1e308, 1e308, -1e308)[k],
                                                          nature_mouvement = c("emission", "emission", "annulation")[k]))
}
r_seg_nc <- essai_190(b_seg, p_c1)
r_seg_ct <- essai_190(b_seg, within(p_c1, perimetre$segmentations <- list(ct = list(regle = "contrat", segment_non_determine = "non_determine"))))
verifier_egal("C190-6 : segment collectif_obligatoire de P3 non fini (9,5e307 + 9,5e307), P3 fini (9,4999999999999993e307) : P3 arrêté entier montant_non_fini (cellule ensemble et cellule de segment), sans identifiant publié, aucun indicateur de P3 ; totaux arrêtés poste_arrete ; témoin, segmentation contrat (segments d'une unité, finis) : P3 calculé, 9,4999999999999993e307 (avant, 50c170d : segment Inf, calculé ; P3 et total ensemble 9,4999999999999993e307, calculés)",
              list(cel_190(r_seg_nc, P3_190), cel_190(r_seg_nc, P3_190, "collectif_obligatoire"),
                   if (is.character(r_seg_nc)) r_seg_nc else
                     list(sum(r_seg_nc$indicateurs$poste == P3_190),
                          is.null(ns$lire_liste(charToRaw(with(r_seg_nc$fiche$parametres_retenus$postes, parametres[poste == P3_190])))$identifiant_arret)),
                   cel_190(r_seg_nc, "total")[4:5], cel_190(r_seg_nc, "total", "collectif_obligatoire")[4:5],
                   cel_190(r_seg_nc, P3_190, "collectif_facultatif"),
                   cel_190(r_seg_ct, P3_190)),
              list(arrete_190("montant_non_fini"), arrete_190("montant_non_fini"), list(0L, TRUE),
                   list("arrete", paste0("poste_arrete:", P3_190)), list("arrete", paste0("poste_arrete:", P3_190)),
                   list(numeric(0), integer(0), character(0), character(0), character(0)),
                   list(9.4999999999999993e307, 0L, "approximation_numerique", "calcule", NA_character_)))
# C190-6, forme de la sortie d'un poste arrêté par un segment (reprise d'audit m1, réserve R1
# d'actuary) : appel direct de .arreter_segments_non_finis() sur une sortie synthétique de P1
# (dossiers D1 et D2 de 1e308 au segment C1, D3 de -1,7e308 au segment C2 : segment C1 Inf,
# poste fini) : cellule arrêtée montant_non_fini, identifiant NA, attribut refus_ligne gardé ;
# dossiers et échéanciers vides ; indicateurs réduits à la ligne du plan de poste `ensemble`
# (methode_revalorisation_mixte, comme l'arrêt par la famille), la ligne R132_3_1 du poste
# retirée ; témoin : sans segmentation déclarée, sortie inchangée. « Avant » : fonction absente à
# 50c170d ; à la première version du rang 3, indicateurs entièrement vidés
P1_190 <- "sinistres_declares_non_regles"
pp_190 <- data.frame(garantie = "deces", referentiel = "comptes_sociaux", poste = P1_190, famille = "engagement",
                     unite = "dossiers", stringsAsFactors = FALSE)
cel_s190 <- r_c1$provisions[r_c1$provisions$poste == P1_190 & r_c1$provisions$segmentation == "ensemble", ns$COLONNES_CELLULES]
rownames(cel_s190) <- NULL
cel_s190$montant <- 3e307
cel_s190$nombre_dossiers <- 3L
attr(cel_s190, "refus_ligne") <- 2L
sortie_s190 <- list(cellules = cel_s190,
                    dossiers = data.frame(id_dossier = c("D1", "D2", "D3"), montant = c(1e308, 1e308, -1.7e308),
                                          statut_resultat = "exact", stringsAsFactors = FALSE),
                    echeanciers = data.frame(cle = c("D1", "D2", "D3"), flux = c(1e308, 1e308, -1.7e308), stringsAsFactors = FALSE),
                    indicateurs = data.frame(regle = c("methode_revalorisation_mixte", "R132_3_1"), poste = c("ensemble", P1_190),
                                             garantie = "deces", valeur_regle = NA_real_, valeur_retenue = NA_real_,
                                             depassement = c(TRUE, FALSE), detail = c("plan", "annee=2025"), stringsAsFactors = FALSE))
seg_s190 <- data.frame(id_dossier = c("D1", "D2", "D3"), id_sinistre = NA_character_, id_contrat = c("C1", "C1", "C2"),
                       segmentation = "ct", segment = c("C1", "C1", "C2"), nature = "dossier", stringsAsFactors = FALSE)
a_s190 <- tryCatch(ns$.arreter_segments_non_finis(pp_190, list(sortie_s190), seg_s190, "ct")[[1L]], error = function(e) conditionMessage(e))
verifier_egal("C190-6 (forme) : .arreter_segments_non_finis(), segment C1 non fini (1e308 + 1e308), poste fini : cellule arrete montant_non_fini, montant, nombre et statut NA, identifiant NA, refus_ligne gardé ; dossiers et échéanciers vides ; indicateurs : la seule ligne du plan methode_revalorisation_mixte (poste ensemble) ; sans segmentation : sortie inchangée (avant, 50c170d : fonction absente)",
              if (is.character(a_s190)) a_s190 else
                list(as.list(a_s190$cellules[c("montant", "nombre_dossiers", "statut_resultat", "statut_calcul", "motif_arret")]),
                     attr(a_s190$cellules, "identifiant_arret"), attr(a_s190$cellules, "refus_ligne"),
                     nrow(a_s190$dossiers), nrow(a_s190$echeanciers), a_s190$indicateurs,
                     identical(ns$.arreter_segments_non_finis(pp_190, list(sortie_s190), seg_s190, character(0))[[1L]], sortie_s190)),
              list(list(montant = NA_real_, nombre_dossiers = NA_integer_, statut_resultat = NA_character_, statut_calcul = "arrete",
                        motif_arret = "montant_non_fini"),
                   NA_character_, 2L, 0L, 0L, { x <- sortie_s190$indicateurs[1L, ]; rownames(x) <- NULL; x }, TRUE))
# invariant M844 porté par .agreger() (réserve R2 d'actuary) : une cellule `calcule` de montant
# non fini (sortie synthétique de P1, dossier D1 Inf, cellule ensemble Inf calculée) est une
# erreur interne à chaque appel de calculer_provisions() ; le test échoue si l'assertion est
# retirée (avant, 50c170d et première version du rang 3 : objet rendu, cellule Inf calculée)
cel_i190 <- cel_s190
attr(cel_i190, "refus_ligne") <- NULL
cel_i190$montant <- Inf
cel_i190$nombre_dossiers <- 1L
sortie_i190 <- list(cellules = cel_i190, dossiers = data.frame(id_dossier = "D1", montant = Inf, statut_resultat = "exact",
                                                                stringsAsFactors = FALSE))
verifier_egal("M844 : .agreger() d'une cellule calcule de montant Inf : erreur interne « cellule calculée de montant non fini (sinistres_declares_non_regles) » (avant, 50c170d : objet rendu)",
              { m <- tryCatch({ ns$.agreger(pp_190, list(sortie_i190), seg_s190[0L, ], character(0), canoniser_plan(p_c1),
                                            catalogue_garanties())
                                "aucune erreur" }, error = function(e) conditionMessage(e))
                c(startsWith(m, "erreur interne de provie : cellule calcul"),
                  endsWith(m, "e de montant non fini (sinistres_declares_non_regles)")) },
              c(TRUE, TRUE))
# priorité (reprise d'audit m2) : base de C190-3 avec P2 de 1,04e306 (EVR4 à 1e306), P1 + P2
# non fini : totaux arrêtés seuls montant_non_fini ; avec en plus P3 arrêté
# (parametre_non_determine : age_fin_garantie de GSI1 retiré), les totaux portent
# poste_arrete:provision_mathematique_temporaire_deces, la règle du § 6.1 l'emportant sur
# montant_non_fini (avant, 50c170d : totaux Inf calculés ; avec P3 arrêté : poste_arrete, inchangé)
b_p190 <- b_m14
b_p190$evenements$montant[b_p190$evenements$id_evenement == "EVR4"] <- 1e306
b_p190a <- b_p190
b_p190a$parametres <- b_p190a$parametres[!(b_p190a$parametres$id_garantie_souscrite == "GSI1" &
                                             b_p190a$parametres$parametre == "age_fin_garantie"), ]
r_p190 <- essai_190(b_p190, p_c1)
r_p190a <- essai_190(b_p190a, p_c1)
verifier_egal("C190 priorité : P1 + P2 non fini, postes finis : totaux ensemble et collectif_obligatoire arrêtés montant_non_fini ; P3 arrêté en plus (parametre_non_determine) : totaux poste_arrete:provision_mathematique_temporaire_deces, P1 et P2 calculés (avant, 50c170d : totaux Inf calculés ; avec P3 arrêté : poste_arrete)",
              list(cel_190(r_p190, "total")[4:5], cel_190(r_p190, "total", "collectif_obligatoire")[4:5],
                   cel_190(r_p190a, "total")[4:5], cel_190(r_p190a, "total", "collectif_obligatoire")[4:5],
                   cel_190(r_p190a, P3_190)[4:5], cel_190(r_p190a, "capitaux_non_reclames")[[4L]],
                   cel_190(r_p190a, "sinistres_declares_non_regles")[[4L]]),
              list(list("arrete", "montant_non_fini"), list("arrete", "montant_non_fini"),
                   list("arrete", paste0("poste_arrete:", P3_190)), list("arrete", paste0("poste_arrete:", P3_190)),
                   list("arrete", "parametre_non_determine"), "calcule", "calcule"))
# C190-7 (invariant, M844) : aucune cellule `calcule` ne porte un montant non fini, sur tous les
# résultats de calculer_provisions() gardés par cette part (même parcours que C175-6 : objets
# resultat_provie à toute profondeur des listes de son environnement, dix couples de référence
# compris ; les deux autres parts : verifier_resultats(), aides), dont les bases adverses ci-dessus
# (avant, 50c170d : violé par C190-3, C190-4 et C190-6 ; C190-5, erreur interne)
resultats_190 <- list()
parcourir_190 <- function(x, prof) {
  if (inherits(x, "resultat_provie")) resultats_190[[length(resultats_190) + 1L]] <<- x
  else if (is.list(x) && is.null(oldClass(x)) && prof < 3L) for (y in x) parcourir_190(y, prof + 1L)
}
for (n in setdiff(ls(env_175), "resultats_190")) parcourir_190(get(n, envir = env_175), 0L)
viole_190 <- vapply(resultats_190, function(r) any(r$provisions$statut_calcul == "calcule" & !is.finite(r$provisions$montant)), NA)
verifier("C190-7 (M844) : aucune cellule calcule de montant non fini, sur tous les résultats gardés par ce fichier (dix couples et bases adverses de #190 compris) ; les quatre bases adverses rendent un résultat",
         length(resultats_190) > length(resultats_175) && !any(viole_190) &&
           !any(vapply(list(r_m14, r_m15, r_m15n, r_seg_nc, r_p190, r_p190a), is.character, NA)))
informer(paste0("C190-7 : ", length(resultats_190), " résultats de calculer_provisions() parcourus"))

section("unité d'exclusion d'une ligne de paiement : le paiement seul (#167, option 167-A ; spécification donnees, E-21)")
# Spécification de B2, 1.0.28, § 7.7, C167-1 à C167-6 ; spécification `donnees`, § 9.2, E-21
# (visa 0d-2, M854, M856) : l'exclusion X d'une ligne de prestations retire le paiement, non son
# dossier ; engagement voit alors le paiement comme non réglé. Aucun code modifié : ces tests
# figent le comportement existant et passent sur le parent (293a81f). Base construite, plan
# recommandees à A = 2025-12-31 (avant l'extraction) ; PRR3 (40 000, dossier DOR3) est la seule
# ligne de prestations. Exclusions déclarées pour les quatre familles (excl_175()).
prr3_167 <- function(col) { b <- base; b$prestations[[col]][b$prestations$id_prestation == "PRR3"] <- as.Date(NA); b }
ens_167 <- function(r) { x <- r$provisions[r$provisions$segmentation == "ensemble" &
                                             r$provisions$poste %in% c("sinistres_declares_non_regles", "total"), ]
  list(x$poste, x$statut_calcul, x$motif_arret, x$montant) }
r_167_g <- calculer_provisions(prr3_167("date_saisie"), excl_175("D03g", "exclure"), tid)
r_167_i <- calculer_provisions(prr3_167("date_reglement"), excl_175("D03i", "exclure"), tid)
enj_167 <- function(r) { e <- r$donnees$enjeu
  e <- e[e$table %in% "prestations" & e$famille == "engagement", ]
  list(e$poste, e$montant, e$nombre_dossiers, e$cause) }
# Sous D03g et D03i, la ligne PRR3 est hors de la vue avant toute exclusion : C167-1 et C167-2 ne
# discriminent pas seuls le mécanisme « le paiement seul, non son dossier » ; C167-5 (D01b, ligne
# visible) le discrimine.
# C167-1 : PRR3 sans date de saisie (D03g), exclure : DOR3 valorisé au capital revalorisé, comme
# DOR1 ; enjeu 40 000 (un dossier) copié vers P1 et P2 (rangées engagement de prestations)
verifier_egal("C167-1 (#167) : PRR3 exclue sous D03g : P1 383 160,06399999994 et total 491 372,05005048697 calculés ; DOR3 104 975,35999999999 ; enjeu prestations_ecartees 40 000 (1 dossier) copié vers P1 et P2",
              list(ens_167(r_167_g),
                   r_167_g$dossiers$montant[r_167_g$dossiers$poste == "sinistres_declares_non_regles" &
                                              r_167_g$dossiers$id_dossier == "DOR3"],
                   enj_167(r_167_g)),
              list(list(c("sinistres_declares_non_regles", "total"), c("calcule", "calcule"), c(NA_character_, NA_character_),
                        c(383160.06399999994, 491372.05005048697)),
                   104975.35999999999,
                   list(c("ensemble", "sinistres_declares_non_regles", "capitaux_non_reclames", "ensemble"), rep(40000, 4L),
                        rep(1L, 4L), rep(NA_character_, 4L))),
              tolerance = EPS)
# C167-2 : PRR3 sans date de règlement (D03i), exclure : mêmes P1 et total ; à A < extraction,
# l'enjeu de la ligne est NA, cause visibilite_non_determinee (4 rangées engagement, § 4.2)
verifier_egal("C167-2 (#167) : PRR3 exclue sous D03i : P1 et total de C167-1 ; enjeu prestations_ecartees NA, cause visibilite_non_determinee (4 rangées engagement)",
              list(ens_167(r_167_i), enj_167(r_167_i)),
              list(list(c("sinistres_declares_non_regles", "total"), c("calcule", "calcule"), c(NA_character_, NA_character_),
                        c(383160.06399999994, 491372.05005048697)),
                   list(c("ensemble", "sinistres_declares_non_regles", "capitaux_non_reclames", "ensemble"), rep(NA_real_, 4L),
                        rep(NA_integer_, 4L), rep("visibilite_non_determinee", 4L))),
              tolerance = EPS)
# C167-3 : traitement central déjà déclarable : D03g en hypothèse H, délai de prestations 0
# (PRR3 visible, gardée) : P1 de la base (DOR3 jugement_expert, D03g)
q_167 <- p_c1
q_167$donnees$hypotheses <- c(q_167$donnees$hypotheses, hyp_x("D03g"))
q_167$donnees$seuils$d03g_delai_jours <- list(prestations = 0)
r_167_h <- calculer_provisions(prr3_167("date_saisie"), q_167, tid)
verifier_egal("C167-3 (#167) : D03g sous H, délai 0 : P1 341 949,85030136978 et total 450 161,83635185681 calculés ; DOR3 63 765,146301369845, jugement_expert, D03g",
              list(ens_167(r_167_h),
                   as.list(r_167_h$dossiers[r_167_h$dossiers$poste == "sinistres_declares_non_regles" & r_167_h$dossiers$id_dossier == "DOR3",
                                            c("montant", "statut_resultat", "hypotheses_defaut")])),
              list(list(c("sinistres_declares_non_regles", "total"), c("calcule", "calcule"), c(NA_character_, NA_character_),
                        c(341949.85030136978, 450161.83635185681)),
                   list(montant = 63765.146301369845, statut_resultat = "jugement_expert", hypotheses_defaut = "D03g")),
              tolerance = EPS)
# C167-4 : D03i sous conserver, à A < extraction : P1 arrêté D03i, total arrêté
verifier_egal("C167-4 (#167) : D03i sous conserver : P1 arrêté D03i, total arrêté (poste_arrete P2 et P1)",
              ens_167(calculer_provisions(prr3_167("date_reglement"), excl_175("D03i", "conserver"), tid)),
              list(c("sinistres_declares_non_regles", "total"), c("arrete", "arrete"),
                   c("D03i", "poste_arrete:capitaux_non_reclames;sinistres_declares_non_regles"), c(NA_real_, NA_real_)))
# C167-5 (contre-témoin de la cascade au dossier, écartée) : PRR3B, doublon de PRR3 saisi un jour
# plus tard (D01b) ; sous exclure, le doublon seul est retiré (P1 de la base) ; sous conserver,
# les deux paiements sont déduits. Une cascade sous D01b retirerait DOR3 à tort.
prr3b_167 <- function(b) { p <- b$prestations[b$prestations$id_prestation == "PRR3", ]; p$id_prestation <- "PRR3B"
  p$date_saisie <- p$date_saisie + 1; b$prestations <- rbind(b$prestations, p); b }
verifier_egal("C167-5 (#167, contre-témoin D01b) : doublon PRR3B : sous exclure, P1 341 949,85030136978 ; sous conserver, P1 300 739,63660273967",
              lapply(c("exclure", "conserver"), function(a)
                ens_167(calculer_provisions(prr3b_167(base), excl_175("D01b", a), tid))[[4L]][1L]),
              list(341949.85030136978, 300739.63660273967), tolerance = EPS)
# C167-6 : aucun des dix couples n'exclut une ligne de prestations pour engagement, ni ne porte
# D03g ou D03i sur prestations : 167-A, sans code, ne touche aucun couple (les provisions des dix
# couples sont comparées aux références par tests/test_reproductibilite.R). Seuls J3 et J4 ont un
# écart de prestations : D02a sur fin_periode (exclure pour triangle seul) et D09 (refus).
enj_c_167 <- lapply(couples_175, function(r) r$donnees$enjeu[r$donnees$enjeu$table %in% "prestations", ])
verifier_egal("C167-6 (#167) : dix couples : écarts de prestations dans J3 et J4 seuls (D02a, D09) ; aucune exclusion de prestations pour engagement, aucun D03g ni D03i",
              list(COUPLES_DECES[vapply(enj_c_167, nrow, 0L) > 0L],
                   sort(unique(unlist(lapply(enj_c_167, function(e) e$motif)))),
                   sum(vapply(enj_c_167, function(e) sum(e$famille == "engagement" & e$action == "exclure"), 0L))),
              list(c("J3", "J4"), c("D02a", "D09"), 0L))

section("#244 : garde « poste sans sortie de famille » (M877)")
# Sorties du plan de C1 (sorties85, #85) dont le poste P3 est déclaré de famille `triangle`,
# famille sans boucle dans calculer_provisions() : sa sortie est NULL. Aucun catalogue ne porte
# aujourd'hui un tel poste (le plan refuse d'abord plan_incomplet, puis catalogue_invalide) : le
# cas se construit à la couture, comme les catalogues fictifs de #85. Avant la garde, les trois
# consommateurs de `sorties` rendaient une erreur brute (mesurée sur b650f92 : « argument is of
# length zero », « subscript out of bounds », « arguments imply differing number of rows: 1, 0 »).
pp_244 <- pp85
pp_244$famille[pp_244$poste == p3] <- "triangle"
s_244 <- sorties85
s_244[which(pp_244$poste == p3)] <- list(NULL)
seg_244 <- ns$segments_vue(vue85, cp85$perimetre$segmentations, pp85[c("garantie", "famille", "unite")])
nom_244 <- names(cp85$perimetre$segmentations)
garde_244 <- "^erreur interne de provie : poste sans sortie de famille \\(garantie deces, poste provision_mathematique_temporaire_deces, famille triangle\\)$"
# chaque consommateur est appelé deux fois : sans la garde, il lève une erreur brute de R, qui ne
# commence pas par « erreur interne de provie » (la garde est nécessaire ; le texte brut dépend de la
# langue de R, mesuré en anglais sur b650f92 : « argument is of length zero », « subscript out of
# bounds », « arguments imply differing number of rows: 1, 0 ») ; après la garde, dans l'ordre de
# calculer_provisions(), l'erreur interne nommée (le consommateur n'est pas atteint)
msg_244 <- function(expr) tryCatch({ expr; "aucune erreur" }, error = function(e) conditionMessage(e))
brute_244 <- function(msg) !identical(msg, "aucune erreur") && !startsWith(msg, "erreur interne de provie")
gardee_244 <- function(consommateur) msg_244({ ns$.controler_sorties_familles(pp_244, s_244); consommateur() })
verifier_egal("#244 (1) : .arreter_segments_non_finis() sous segmentation déclarée : sans la garde, erreur brute de R ; après la garde, l'erreur interne nommée",
              if (length(nom_244) > 0L) {
                f <- function() ns$.arreter_segments_non_finis(pp_244, s_244, seg_244, nom_244)
                list(brute_244(msg_244(f())), grepl(garde_244, gardee_244(f)))
              } else "aucune segmentation déclarée",
              list(TRUE, TRUE))
verifier_egal("#244 (2) : .agreger() sans segmentation : sans la garde, erreur brute de R ; après la garde, l'erreur interne nommée",
              {
                f <- function() ns$.agreger(pp_244, s_244, seg_244, character(0), cp85, cat85)
                list(brute_244(msg_244(f())), grepl(garde_244, gardee_244(f)))
              },
              list(TRUE, TRUE))
verifier_egal("#244 (3) : .parametres_retenus() : sans la garde, erreur brute de R ; après la garde, l'erreur interne nommée",
              {
                f <- function() ns$.parametres_retenus(pp_244, s_244, rt85, vue85$bilan, cp85)
                list(brute_244(msg_244(f())), grepl(garde_244, gardee_244(f)))
              },
              list(TRUE, TRUE))
# liste raccourcie (M1 de l'audit léger) : une famille qui affecterait NULL à son élément le
# supprimerait (`sorties[[i]] <- NULL`), aucun NULL ne resterait et les sorties suivantes seraient
# attribuées au poste précédent : élément retiré au milieu, en fin de liste, plusieurs éléments
raccourcie_244 <- function(retire) msg_244(ns$.controler_sorties_familles(pp85, sorties85[-retire]))
# (lettres accentuées lues par « .{1,8} » : sous une locale C, stop() les rend en <U+00E9>)
motif_raccourcie_244 <- function(n) paste0("^erreur interne de provie : liste des sorties de famille de longueur ", n,
                                           " pour 4 poste\\(s\\) du plan \\(une sortie NULL a supprim.{1,8} un .{1,8}l.{1,8}ment\\)$")
verifier_egal("#244 : liste des sorties raccourcie (élément du milieu, dernier, deux éléments) : erreur interne de longueur, avec la longueur reçue et celle du plan",
              mapply(function(retire, n) grepl(motif_raccourcie_244(n), raccourcie_244(retire)),
                     list(2L, 4L, c(1L, 3L)), c(3L, 3L, 2L)),
              c(TRUE, TRUE, TRUE))
# liste plus longue que le plan : erreur interne de longueur, sans la parenthèse sur la sortie
# NULL (une affectation NULL raccourcit la liste, elle ne l'allonge pas)
verifier_egal("#244 : liste des sorties plus longue que le plan (un élément ajouté) : erreur interne de longueur, sans la parenthèse « une sortie NULL a supprimé un élément »",
              msg_244(ns$.controler_sorties_familles(pp85, c(sorties85, sorties85[1L]))),
              "erreur interne de provie : liste des sorties de famille de longueur 5 pour 4 poste(s) du plan")
# forme de la garde : premier poste nommé, nombre de postes sans sortie si plusieurs ; témoin
# des sorties complètes : aucune erreur, aucune valeur
s_244b <- s_244
s_244b[1L] <- list(NULL)
verifier_egal("#244 : garde, deux postes sans sortie : le premier du plan est nommé (garantie, poste, famille) et le nombre est donné ; sorties complètes (C1) : aucune erreur, valeur invisible NULL",
              list(tryCatch(ns$.controler_sorties_familles(pp_244, s_244b), error = function(e) conditionMessage(e)),
                   withVisible(ns$.controler_sorties_familles(pp85, sorties85))),
              list("erreur interne de provie : poste sans sortie de famille (garantie deces, poste sinistres_declares_non_regles, famille engagement ; 2 postes sans sortie)",
                   list(value = NULL, visible = FALSE)))
# sortie NULL d'une famille dans les boucles de calculer_provisions() (m3 de la revue finale) :
# les instructions du corps, de la préallocation de `sorties` à la garde, sont exécutées telles
# quelles, familles remplacées par des fonctions qui rendent la sortie de chaque poste ; le premier
# poste (risque_en_cours) rend NULL. Avant la correction, `sorties[[i]] <- NULL` supprimait
# l'élément et la garde nommait P_eng_b (mesuré sur 43e9011)
instr_244 <- as.list(body(calculer_provisions))[-1L]
texte_244 <- vapply(instr_244, function(e) paste(deparse(e), collapse = " "), "")
de_244 <- which(startsWith(texte_244, "sorties <- vector(\"list\", nrow(postes_plan))"))
a_244 <- which(startsWith(texte_244, ".controler_sorties_familles(postes_plan, sorties)"))
boucles_244 <- function() {
  sortie_poste <- list(P_rec_NULL = NULL, P_eng_b = list(id = "b"), P_rec_c = list(id = "c"))
  env <- new.env(parent = asNamespace("provie"))
  env$postes_plan <- data.frame(garantie = "g", poste = c("P_rec_NULL", "P_eng_b", "P_rec_c"),
                                famille = c("risque_en_cours", "engagement", "risque_en_cours"), stringsAsFactors = FALSE)
  env$vue <- env$cp <- env$rt <- env$catalogue <- NULL
  env$calculer_engagement <- env$calculer_risque_en_cours <- function(vue, cp, tables, catalogue, garantie, poste) sortie_poste[[poste]]
  msg_244(for (e in instr_244[de_244:a_244]) eval(e, env))
}
verifier_egal("#244 : sortie NULL du premier poste (risque_en_cours) dans les boucles du corps de calculer_provisions() : la garde nomme ce poste (position gardée)",
              list(length(de_244), length(a_244), boucles_244()),
              list(1L, 1L, "erreur interne de provie : poste sans sortie de famille (garantie g, poste P_rec_NULL, famille risque_en_cours)"))
# place de la garde dans calculer_provisions() : après les boucles des familles, avant les trois
# consommateurs de `sorties` (le premier est l'étape `segments`, la garde la précède). Le repère
# `calculer_risque_en_cours(` devra devenir la dernière boucle de famille quand la branche du poste
# ajoutera la boucle `triangle` (B3b) : le repère suivra cette boucle.
pos_244 <- vapply(c("calculer_risque_en_cours(", ".controler_sorties_familles(", ".arreter_segments_non_finis(", ".agreger(",
                   ".parametres_retenus("), function(f) regexpr(f, corps, fixed = TRUE)[[1L]], 0L)
verifier("#244 : calculer_provisions() appelle la garde une fois, après la boucle de la dernière famille et avant .arreter_segments_non_finis(), .agreger() et .parametres_retenus()",
         all(pos_244 > 0L) && !is.unsorted(pos_244, strictly = TRUE) &&
           lengths(regmatches(corps, gregexpr(".controler_sorties_familles(", corps, fixed = TRUE))) == 1L)

section("poste combiné des tardifs : orchestration, règle produit, champ survenances (spécification de B3b, § D.5 à § D.15 ; ADR 0013 ; #259)")

# Tableau du § D.14 remesuré (visa M980) sur les dix couples (couples_175, plus haut) : provisions
# totales deces, cellules tardifs/ensemble, champ survenances, écarts-types d'unité, indicateurs.
# Valeurs en dur du § D.14 ; à d19492a, le poste n'existe pas (cellule absente, totaux d'avant).
names(couples_175) <- COUPLES_DECES
cel_t <- function(r, po) {
  p <- r$provisions
  x <- p[p$poste == po & p$segmentation == "ensemble", c("montant", "statut_resultat", "statut_calcul", "motif_arret", "nombre_dossiers")]
  rownames(x) <- NULL
  as.list(x)
}
att_t <- function(m, s, n = 0L) list(montant = m, statut_resultat = s, statut_calcul = "calcule", motif_arret = NA_character_,
                                     nombre_dossiers = n)
att_ar <- function(motif) list(montant = NA_real_, statut_resultat = NA_character_, statut_calcul = "arrete", motif_arret = motif,
                               nombre_dossiers = NA_integer_)
r3211 <- lapply(couples_175, cel_t, "tardifs")
verifier_egal("§ D.14 : cellule tardifs/ensemble des dix couples : 0 exact (J1, J3, C1, C3), 183 296,82 (J2, J4), 43 723,217710175486 (V1), 50 003,244507575735 (V2), approximation_numerique ; C2, C4 arrêtés diagonale_partielle ; nombre_dossiers 0 (Q16), NA arrêté (1e-10)",
              r3211[!(names(r3211) %in% c("J1", "J3", "C1", "C3"))],
              list(J2 = att_t(183296.81999999998, "approximation_numerique"),
                   J4 = att_t(183296.81999999998, "approximation_numerique"), C2 = att_ar("diagonale_partielle"),
                   C4 = att_ar("diagonale_partielle"), V1 = att_t(43723.217710175486, "approximation_numerique"),
                   V2 = att_t(50003.244507575735, "approximation_numerique")), tolerance = 1e-10)
# zéros exacts par construction (tardifs : nombre nul, montant affecté à 0 ; nombre_dossiers 0, Q16)
verifier_egal("§ D.14 : cellule tardifs/ensemble de J1, J3, C1 et C3 : 0 exact", r3211[c("J1", "J3", "C1", "C3")],
              list(J1 = att_t(0, "exact"), J3 = att_t(0, "exact"), C1 = att_t(0, "exact"), C3 = att_t(0, "exact")))
r3217 <- lapply(couples_175, function(r) cel_t(r, "total")[c("montant", "statut_calcul", "motif_arret")])
att3217 <- function(m) list(montant = as.double(m), statut_calcul = if (is.na(m)) "arrete" else "calcule",
                            motif_arret = if (is.na(m)) "poste_arrete:tardifs" else NA_character_)
verifier_egal("§ D.14 (visa M980) : provisions totales deces, comptes_sociaux, ensemble : J2, J4 183 296,81999999998 ; C1 450 161,83635185681 et C3 474 664,64913019167 (#447) ; C2, C4 arrêtés poste_arrete:tardifs ; V1 1 697 128,5409129704 ; V2 1 253 441,8002023592 (1e-10)",
              r3217[!(names(r3217) %in% c("J1", "J3"))],
              lapply(list(J2 = 183296.81999999998, J4 = 183296.81999999998, C1 = 450161.83635185681, C2 = NA,
                          C3 = 474664.64913019167, C4 = NA, V1 = 1697128.5409129704, V2 = 1253441.8002023592),
                     att3217), tolerance = 1e-10)
# zéros exacts par construction (aucun dossier ni tardif : somme vide)
verifier_egal("§ D.14 : provisions totales deces de J1 et J3 : 0 exact", r3217[c("J1", "J3")], lapply(list(J1 = 0, J3 = 0), att3217))
verifier_egal("§ D.14 : lignes de provisions (J, V : 6 ; C : 14 ; dont maintien_garantie_deces, #414) et du champ survenances (J1 8, J2 7, J3 8, J4 7, C1 9, C2 0, C3 9, C4 0, V1 10, V2 9)",
              list(vapply(couples_175, function(r) nrow(r$provisions), 0L), vapply(couples_175, function(r) nrow(r$survenances), 0L)),
              list(c(J1 = 6L, J2 = 6L, J3 = 6L, J4 = 6L, C1 = 14L, C2 = 14L, C3 = 14L, C4 = 14L, V1 = 6L, V2 = 6L),
                   c(J1 = 8L, J2 = 7L, J3 = 8L, J4 = 7L, C1 = 9L, C2 = 0L, C3 = 9L, C4 = 0L, V1 = 10L, V2 = 9L)))
et_u <- function(r) {
  s <- r$survenances[r$survenances$nombre_valeur != 0, , drop = FALSE]
  list(s$survenance, s$ecart_type, s$ecart_type_processus, s$ecart_type_estimation, s$motif_ecart_type)
}
verifier_egal("§ D.14 : écart-type d'unité (§ D.6) : V1 2025 81 794,599863502619 (processus 74 907,479203238137, estimation 32 851,577226169036) ; V2 2024 75 877,525606922485 (67 661,548244597609 ; 34 341,138323782565) ; J2, J4 2024 : NA, hypothese_mack_contredite (1e-10)",
              list(et_u(couples_175$V1), et_u(couples_175$V2), et_u(couples_175$J2), et_u(couples_175$J4)),
              list(list("2025", 81794.599863502619, 74907.479203238137, 32851.577226169036, NA_character_),
                   list("2024", 75877.525606922485, 67661.548244597609, 34341.138323782565, NA_character_),
                   list("2024", NA_real_, NA_real_, NA_real_, "hypothese_mack_contredite"),
                   list("2024", NA_real_, NA_real_, NA_real_, "hypothese_mack_contredite")), tolerance = 1e-10)
verifier_egal("§ D.14 : écarts-types des unités à N̂ = 0 : J1, J3 NA (motif 7, hypothese_mack_contredite) ; C1, C3, et les autres unités de V1 et V2 : 0",
              lapply(couples_175[c("J1", "J3", "C1", "C3", "V1", "V2")], function(r) {
                s <- r$survenances[r$survenances$nombre_valeur == 0, , drop = FALSE]
                list(unique(s$ecart_type), unique(s$motif_ecart_type))
              }),
              list(J1 = list(NA_real_, "hypothese_mack_contredite"), J3 = list(NA_real_, "hypothese_mack_contredite"),
                   C1 = list(0, NA_character_), C3 = list(0, NA_character_), V1 = list(0, NA_character_), V2 = list(0, NA_character_)))
verifier_egal("§ D.14 : indicateurs R132_3_1 du poste tardifs : une ligne pour J2, J4 (2024), V1 (2025), V2 (2024), aucune ailleurs",
              lapply(couples_175, function(r) {
                i <- r$indicateurs[r$indicateurs$poste == "tardifs", , drop = FALSE]
                paste(i$regle, sub(";.*$", "", i$detail))
              }),
              list(J1 = character(0), J2 = "R132_3_1 annee=2024", J3 = character(0), J4 = "R132_3_1 annee=2024", C1 = character(0),
                   C2 = character(0), C3 = character(0), C4 = character(0), V1 = "R132_3_1 annee=2025", V2 = "R132_3_1 annee=2024"))
verifier_egal("§ D.14 : C1 et C3, segment nature_contrat/non_determine des unités des tardifs (M904) : tardifs et total à 0, exact, nombre_dossiers 0",
              lapply(couples_175[c("C1", "C3")], function(r) {
                p <- r$provisions[r$provisions$segment == "non_determine", c("poste", "montant", "statut_resultat", "nombre_dossiers")]
                rownames(p) <- NULL
                p
              }),
              stats::setNames(rep(list(data.frame(poste = c("tardifs", "total"), montant = 0, statut_resultat = "exact",
                                                  nombre_dossiers = 0L, stringsAsFactors = FALSE)), 2L), c("C1", "C3")))
# invariants du champ survenances (§ D.10)
inv_sv <- function(r) {
  s <- r$survenances
  nz <- s$nombre_valeur != 0
  p <- r$provisions
  calc <- p[p$segmentation == "ensemble" & p$poste %in% unique(s$poste), , drop = FALSE]
  c(colonnes = identical(names(s), ns$COLONNES_SURVENANCES),
    tri = !is.unsorted(do.call(order, c(unname(as.list(s[CLES_SURVENANCES])), list(method = "radix")))),
    montant = identical(s$montant[nz], s$nombre_valeur[nz] * s$cout_moyen_valeur[nz]) && identical(s$montant[!nz], rep(0, sum(!nz))),
    zero_sans_cout = all(is.na(s$cout_moyen_valeur[!nz])),
    produit_cout = identical(s$cout_moyen_valeur[nz], s$cout_moyen_capital_moyen[nz] * s$cout_moyen_facteur_revalorisation[nz] *
                               s$cout_moyen_facteur_issue[nz] * s$cout_moyen_facteur_frais[nz]),
    somme = all(vapply(seq_len(nrow(calc)), function(i) {
      identical(ns$somme_montants(s$montant[s$poste == calc$poste[i] & s$referentiel == calc$referentiel[i]])$montant, calc$montant[i])
    }, NA)),
    arrete = !any(paste(s$referentiel, s$poste) %in% paste(p$referentiel, p$poste)[p$statut_calcul == "arrete"]),
    dossiers = !any(r$dossiers$poste == "tardifs"),
    statut = all(s$statut_resultat[!nz] == "exact") && all(s$statut_resultat[nz] %in% c("approximation_numerique", "jugement_expert")))
}
for (k in names(couples_175)) {
  inv <- inv_sv(couples_175[[k]])
  verifier(paste0(k, " : invariants du champ survenances (§ D.10 : colonnes, tri, montant = N̂ x coût ou 0 exact, coût non lu si N̂ = 0, coût = produit des quatre facteurs, somme commune = cellule ensemble, aucune ligne d'un poste arrêté, aucune ligne de dossiers pour tardifs, statuts) (",
                  paste(names(inv)[!inv], collapse = ", "), ")"), all(inv))
}
e_v1 <- entrees_couple(match("V1", COUPLES_REFERENCE$couple))
e_perm <- e_v1
e_perm$base <- lapply(e_v1$base, function(t) t[rev(seq_len(nrow(t))), , drop = FALSE])
r_perm <- calculer_couple(e_perm)
verifier("§ D.10 : invariance par permutation des lignes de la base (V1, chaque table en ordre inverse) : provisions et survenances identical()",
         identical(r_perm$provisions, couples_175$V1$provisions) && identical(r_perm$survenances, couples_175$V1$survenances))
# zéro exact (§ D.17, rang 4b, critère 2) : une unité à N̂ = 0 d'une année absente de
# taux_par_annee n'est pas lue (J2 : taux 2024 et 2025 seuls ; unités 2018 à 2023 à N̂ = 0)
e_j2 <- entrees_couple(match("J2", COUPLES_REFERENCE$couple))
e_j2$plan$revalorisation$capital_deces$taux_par_annee <- c(`2024` = 0.03, `2025` = 0.03)
verifier_egal("zéro exact : J2 avec taux_par_annee 2024 et 2025 seuls : aucun refus ; tardifs 183 296,81999999998, identique au couple J2",
              { r <- calculer_couple(e_j2); cel_t(r, "tardifs") }, cel_t(couples_175$J2, "tardifs"))
# fiche, étapes, usages (§ D.12)
pr_t <- couples_175$V1$fiche$parametres_retenus$postes
lu_t <- ns$lire_liste(charToRaw(pr_t$parametres[pr_t$poste == "tardifs"]))
verifier_egal("§ D.12 : ligne tardifs des paramètres retenus : famille combinaison, méthode nombre:chain_ladder_nombres;cout_moyen:cout_moyen_capital recommandee, usage serie_tme ; parametres = list(declaration, identifiant_arret, regle_combinaison = produit, composantes = nombre:triangle;cout_moyen:engagement)",
              list(as.list(pr_t[pr_t$poste == "tardifs", c("famille", "methode", "statut_methode", "usages_tables")]), names(lu_t),
                   identical(lu_t$declaration, canoniser_plan(e_v1$plan)$postes$deces$tardifs), lu_t$regle_combinaison, lu_t$composantes,
                   ns$.USAGES_POSTES[ns$.USAGES_POSTES$poste == "tardifs", c("garantie", "champ", "methodes", "usage")]),
              list(list(famille = "combinaison", methode = "nombre:chain_ladder_nombres;cout_moyen:cout_moyen_capital",
                        statut_methode = "recommandee", usages_tables = "tme_fictive_v1_03"),
                   c("declaration", "identifiant_arret", "regle_combinaison", "composantes"), TRUE, "produit",
                   "nombre:triangle;cout_moyen:engagement",
                   structure(list(garantie = "deces", champ = "", methodes = "", usage = "serie_tme"), row.names = 5L,
                             class = "data.frame")))
# arrêt par la composante cout_moyen (§ D.7, (ii′)) : V1, survenances_cout 11 > 10 unités
e_k11 <- e_v1
e_k11$plan$postes$deces$tardifs$cout_moyen$parametres$survenances_cout <- 11L
r_k11 <- calculer_couple(e_k11)
pr_k11 <- r_k11$fiche$parametres_retenus$postes
verifier_egal("arrêt par cout_moyen : V1, survenances_cout 11 : tardifs arrêté fenetre_cout_incomplete, identifiant ensemble (fiche), total arrêté poste_arrete:tardifs ; aucune ligne du champ survenances ; aucun indicateur du poste",
              list(cel_t(r_k11, "tardifs"), cel_t(r_k11, "total")$motif_arret,
                   ns$lire_liste(charToRaw(pr_k11$parametres[pr_k11$poste == "tardifs"]))$identifiant_arret, nrow(r_k11$survenances),
                   sum(r_k11$indicateurs$poste == "tardifs")),
              list(att_ar("fenetre_cout_incomplete"), "poste_arrete:tardifs", "ensemble", 0L, 0L))
# couverture de cout_moyen_capital_reglement (Q20 (a), M974 ; échec attendu de la batterie de
# reproductibilité, #262) : base de V1 sous la méthode « règlement », délai 30 jours, taux_futur 0,03
e_rg <- e_v1
e_rg$plan <- b2_avec_tardifs(e_rg$plan, "cout_moyen_capital_reglement")
e_rg$plan$revalorisation$capital_deces$taux_futur <- 0.03
r_rg <- calculer_couple(e_rg)
verifier_egal("Q20 (a) : V1 sous cout_moyen_capital_reglement (30 jours, taux_futur 0,03) : tardifs 0,43478260869565233 x 100 811,36528315718 = 43 831,0283839814 (§ D.15), jugement_expert, alternative ; coût et facteur de revalorisation de l'unité 2025 (§ C.14) (1e-10)",
              list(cel_t(r_rg, "tardifs")$montant, cel_t(r_rg, "tardifs")$statut_resultat,
                   r_rg$provisions$statut_methode[r_rg$provisions$poste == "tardifs"],
                   unlist(r_rg$survenances[r_rg$survenances$nombre_valeur != 0, c("cout_moyen_valeur", "cout_moyen_facteur_revalorisation")])),
              list(43831.0283839814, "jugement_expert", "alternative",
                   c(cout_moyen_valeur = 100811.36528315718, cout_moyen_facteur_revalorisation = 1.0175439369487709)), tolerance = 1e-10)
# montant_non_fini de cout_moyen (§ C.11, point 8 ; audit M-1) : V1 sous la méthode « règlement »,
# délai 2 000 000 000 jours, taux_futur 0,03 : facteur de revalorisation non fini, donc coût non fini
r_rg_nf <- calculer_couple(within(e_rg, plan$postes$deces$tardifs$cout_moyen$parametres$delai_reglement_jours <- 2000000000L))
verifier_egal("montant_non_fini de cout_moyen : V1 sous cout_moyen_capital_reglement, délai 2e9 jours, taux_futur 0,03 : tardifs NA arrêté montant_non_fini ; total arrêté poste_arrete:tardifs",
              list(cel_t(r_rg_nf, "tardifs"), cel_t(r_rg_nf, "total")[c("statut_calcul", "motif_arret")]),
              list(att_ar("montant_non_fini"), list(statut_calcul = "arrete", motif_arret = "poste_arrete:tardifs")))
# débordement des parts de variance de cout_moyen (§ C.11, point 8, erratum 1.1.2, M992 ; #269) :
# capitaux de V1 multipliés par 1e200 (montants des événements, salaires de référence,
# capital_forfaitaire) : coût fini, s² x k² non fini ; tardifs calculé, montant de V1 x 1e200
# (1e-10), écart-type de l'unité 2025 NA, motif montant_non_fini repris de cout_moyen (§ D.6) ;
# total calculé (avant, 29daded : tardifs arrêté montant_non_fini, total poste_arrete:tardifs)
b_k <- e_v1$base
b_k$evenements$montant <- b_k$evenements$montant * 1e200
b_k$affiliations$salaire_reference <- b_k$affiliations$salaire_reference * 1e200
cf_k <- b_k$parametres$parametre == "capital_forfaitaire"
b_k$parametres$valeur[cf_k] <- b_k$parametres$valeur[cf_k] * 1e200
r_k <- calculer_provisions(b_k, e_v1$plan, e_v1$tables)
sv_k <- r_k$survenances[r_k$survenances$nombre_valeur != 0, ]
verifier_egal("débordement des parts de cout_moyen (#269) : V1, capitaux x 1e200 : tardifs calculé, 43 723,217710175486 x 1e200, approximation_numerique ; unité 2025 : écart-type et parts NA, motif montant_non_fini (cout_moyen_motif_variance montant_non_fini) ; total calculé (1e-10) (avant, 29daded : tardifs arrêté montant_non_fini)",
              list(cel_t(r_k, "tardifs"), cel_t(r_k, "total")[c("statut_calcul", "motif_arret")],
                   as.list(sv_k[c("survenance", "ecart_type", "ecart_type_processus", "ecart_type_estimation", "motif_ecart_type",
                                  "cout_moyen_motif_variance", "cout_moyen_variance_processus", "cout_moyen_variance_estimation")])),
              list(att_t(43723.217710175486e200, "approximation_numerique"), list(statut_calcul = "calcule", motif_arret = NA_character_),
                   list(survenance = "2025", ecart_type = NA_real_, ecart_type_processus = NA_real_, ecart_type_estimation = NA_real_,
                        motif_ecart_type = "montant_non_fini", cout_moyen_motif_variance = "montant_non_fini",
                        cout_moyen_variance_processus = NA_real_, cout_moyen_variance_estimation = NA_real_)), tolerance = 1e-10)
# nombre appelée sous l'arrêt du bilan (Q19 (a)) : V1, salaire_reference de type character (refus
# de portée colonne, lu par cout_moyen : tardifs arrêté par le bilan) et nature hors domaine d'un
# sinistre de décès (portée ligne, lue par nombre) : motif publié du bilan ; la ligne de nature
# liste tardifs (exposition de nombre, calculée sous l'arrêt)
b_q19 <- e_v1$base
b_q19$affiliations$salaire_reference <- as.character(b_q19$affiliations$salaire_reference)
b_q19$sinistres$nature_sinistre[which(b_q19$sinistres$nature_sinistre == "deces")[1L]] <- "zzz"
r_q19 <- calculer_provisions(b_q19, e_v1$plan, e_v1$tables)
verifier_egal("Q19 : composante nombre appelée sous l'arrêt du bilan : tardifs arrêté type_incompatible (bilan) ; ligne sinistres.nature_sinistre (hors_domaine, portée ligne) : postes_arretes P1 et tardifs",
              list(cel_t(r_q19, "tardifs")$motif_arret,
                   with(r_q19$donnees$refus_tables, postes_arretes[table == "sinistres" & colonne == "nature_sinistre"])),
              list("type_incompatible", "deces/sinistres_declares_non_regles;deces/tardifs"))
# limite déclarée (§ D.8, point 3 ; Q18 (a), M972 ; #261) : une composante non calculée parce que
# le poste est arrêté par une source antérieure n'expose rien. C2 (arrêté diagonale_partielle par
# nombre), salaire de AFR5A négatif (D09, portée ligne, lu pour le capital reconstitué de DOR5A,
# lu aussi par cout_moyen) : la ligne ne liste que P1 ; tardifs absent de postes_arretes
b_lim <- base
b_lim$affiliations$salaire_reference[b_lim$affiliations$id_affiliation == "AFR5A"] <- -30000
r_lim <- calculer_provisions(b_lim, b2_plan_reference("recommandees", D("2025-01-01"), tb), tid)
verifier_egal("limite du § D.8 (#261) : C2, salaire de AFR5A négatif (D09) : tardifs arrêté diagonale_partielle par nombre, cout_moyen non calculée : la ligne d'affiliations liste P1 seul (tardifs absent : limite déclarée)",
              list(cel_t(r_lim, "tardifs")$motif_arret,
                   with(r_lim$donnees$refus_tables, postes_arretes[table == "affiliations" & colonne == "salaire_reference"])),
              list("diagonale_partielle", "deces/sinistres_declares_non_regles"))
# règle produit sur des sorties construites (.combiner_produit() ; § D.6 et § D.7, (iii)) : sorties
# réelles de V1, valeurs altérées
cp_v1 <- canoniser_plan(e_v1$plan)
cat_v1 <- catalogue_garanties()
vue_v1 <- ns$vue_a_date(e_v1$base, cp_v1$arrete, cp_v1$donnees, cp_v1$conventions)
pp_v1 <- ns$.postes_plan(cp_v1, cat_v1)
pp_v1 <- pp_v1[pp_v1$poste == "tardifs", , drop = FALSE]
comp_v1 <- ns$.composantes_combinees(cat_v1, pp_v1)
# garde interne de .composantes_combinees() (#265 ; constat m-2 de la revue finale de B3b) : la règle
# `produit` exige deux composantes, de familles triangle puis engagement ; un catalogue lu qui s'en
# écarte est refusé catalogue_invalide à la lecture (.valider_postes_combines(), #276) ; la garde
# reste une erreur interne, défense contre un catalogue construit hors de catalogue_garanties(),
# exercée ici sur un catalogue modifié en mémoire
cat_comp <- function(composantes) {
  ct <- cat_v1
  ct$postes$composantes[ct$postes$code_garantie == "deces" & ct$postes$poste == "tardifs"] <- composantes
  ct
}
# message attendu : « r.{1,8}gle » tolère le rendu du è selon la locale (comme les tests voisins)
msg_garde_produit <- "^autre : erreur interne de provie : r.{1,8}gle produit : composantes de familles triangle puis engagement attendues$"
cas_garde <- c("cout_moyen:engagement;nombre:triangle", "nombre:triangle", "cout_moyen:engagement",
               "nombre:triangle;cout_moyen:triangle", "nombre:engagement;cout_moyen:engagement",
               "nombre:triangle;cout_moyen:engagement;frais:engagement")
verifier_egal("garde de .composantes_combinees() (#265) : catalogue embarqué (nombre:triangle;cout_moyen:engagement) : composantes (nom, famille) rendues, règle produit, pas d'erreur",
              list(comp_v1$nom, comp_v1$famille, attr(comp_v1, "regle")),
              list(c("nombre", "cout_moyen"), c("triangle", "engagement"), "produit"))
verifier_egal("garde de .composantes_combinees() (#265) : composantes inversées (engagement puis triangle), une seule composante (triangle, engagement), familles autres (deux triangle, deux engagement), trois composantes : erreur interne « règle produit : composantes de familles triangle puis engagement attendues », message exact",
              vapply(cas_garde, function(x) grepl(msg_garde_produit, motif_de(ns$.composantes_combinees(cat_comp(x), pp_v1))), NA),
              setNames(rep(TRUE, length(cas_garde)), cas_garde))
arr_v1 <- ns$postes_a_arreter(cat_v1, vue_v1$bilan, cp_v1$postes, ns$parties_ligne())
tb_v1 <- tables_reference("v1-modeste-06")
s1_v1 <- ns$composante_triangle(vue_v1, cp_v1, tb_v1, cat_v1, "deces", "tardifs", "nombre")
s2_v1 <- ns$composante_engagement(vue_v1, cp_v1, tb_v1, cat_v1, "deces", "tardifs", "cout_moyen",
                                  ns$.unites_demandees(s1_v1, arr_v1, pp_v1), s1_v1$population)
combiner <- function(s1 = s1_v1, s2 = s2_v1) ns$.combiner_produit(cp_v1, cat_v1, arr_v1, pp_v1, comp_v1, s1, s2)
sv_c <- function(o) o$survenances[c("survenance", "montant", "ecart_type", "motif_ecart_type")]
verifier("règle produit, sorties de V1 inchangées : cellule et survenances identical() à celles de calculer_provisions()",
         identical(combiner()$survenances, couples_175$V1$survenances) &&
           identical(combiner()$cellules$montant, cel_t(couples_175$V1, "tardifs")$montant))
s1_nf <- s1_v1
s1_nf$unites$valeur[10L] <- 1e300
s2_nf <- s2_v1
s2_nf$unites$valeur <- 1e10
verifier_egal("montant_non_fini du produit (§ D.7, (iii)) : N̂ 1e300 x coût 1e10 : poste arrêté montant_non_fini, sans identifiant, aucune ligne de survenances",
              { o <- combiner(s1_nf, s2_nf); list(o$cellules$statut_calcul, o$cellules$motif_arret, attr(o$cellules, "identifiant_arret"),
                                                  nrow(o$survenances)) },
              list("arrete", "montant_non_fini", NA_character_, 0L))
s2_n1 <- s2_v1
s2_n1$unites$variance_processus <- NA_real_
s2_n1$unites$variance_estimation <- NA_real_
s2_n1$unites$motif_variance <- "variance_capitaux_non_definie"
s1_cnd <- s1_v1
s1_cnd$unites$variance_processus[1L] <- 0.5
s1_m89 <- s1_v1
s1_m89$unites[c(9L, 10L), c("variance_processus", "variance_estimation")] <- NA_real_
s1_m89$unites$motif_variance[c(9L, 10L)] <- c("extrapolation_impossible", "variance_non_definie")
s2_inf <- s2_v1
s2_inf$unites$valeur <- 1e200   # v² déborde : msep non finie, montant N̂ x v fini
d3437 <- sv_c(combiner(s1 = s1_m89))[9:10, ]
verifier_egal("écart-type du produit (§ D.6) : n_f = 1 avec Mack déterminé : NA, variance_capitaux_non_definie ; N̂ = 0 avec P > 0 : NA, cout_non_demande ; motifs 8 et 9 de nombre : NA, sans arrêt ; msep non finie : NA, montant_non_fini, sans arrêt ; montants inchangés",
              list(sv_c(combiner(s2 = s2_n1))[10L, ], d3437[names(d3437) != "montant"], d3437$montant[2L],
                   sv_c(combiner(s2 = s2_inf))[10L, ], combiner(s2 = s2_inf)$cellules$statut_calcul),
              list(data.frame(survenance = "2025", montant = 43723.217710175486, ecart_type = NA_real_,
                              motif_ecart_type = "variance_capitaux_non_definie", stringsAsFactors = FALSE, row.names = 10L),
                   data.frame(survenance = c("2024", "2025"), ecart_type = NA_real_,
                              motif_ecart_type = c("extrapolation_impossible", "variance_non_definie"), stringsAsFactors = FALSE,
                              row.names = 9:10),
                   43723.217710175486,
                   data.frame(survenance = "2025", montant = 0.43478260869565233 * 1e200, ecart_type = NA_real_,
                              motif_ecart_type = "montant_non_fini", stringsAsFactors = FALSE, row.names = 10L),
                   "calcule"), tolerance = 1e-10)
# zéros exacts par construction (nombre nul : montant affecté à 0 par la règle produit)
verifier_egal("écart-type du produit (§ D.6) : N̂ = 0 : montants 0 exacts (cout_non_demande avec P > 0 ; survenance 2024)",
              list(sv_c(combiner(s1 = s1_cnd))[1L, ], d3437$montant[1L]),
              list(data.frame(survenance = "2016", montant = 0, ecart_type = NA_real_, motif_ecart_type = "cout_non_demande",
                              stringsAsFactors = FALSE), 0))
# taux d'ouverture nul (#326, revue finale de B4c) : nombre de V1 aux parts de Mack NA (motifs 8 et
# 9 sur 2024 et 2025, s1_m89) passé par .unites_ouverture() sous τ = 0, un ou plusieurs
# bénéficiaires : parts 0, motif NA ; écart-type du poste combiné 0 sur toutes les unités, montant
# 0, coût non demandé (s2 NULL). Avant : parts NA sous le motif de Mack, écart-type NA (motifs 8 et 9)
s1_tau0 <- function(un) {
  s <- s1_m89
  s$unites <- ns$.unites_ouverture(s$unites, list(garantie_liee = "deces", taux_ouverture = 0, un_beneficiaire = un))
  s
}
verifier_egal("règle produit, τ = 0 sur des parts de Mack NA (motifs 8 et 9) : écart-type 0, parts 0, motif NA, montant 0 sur les dix unités, un ou plusieurs bénéficiaires",
              lapply(c(TRUE, FALSE), function(un) {
                o <- combiner(s1_tau0(un), NULL)$survenances
                list(o$montant, o$ecart_type, o$ecart_type_processus, o$ecart_type_estimation, o$motif_ecart_type)
              }),
              rep(list(list(rep(0, 10L), rep(0, 10L), rep(0, 10L), rep(0, 10L), rep(NA_character_, 10L))), 2L))
# invariant « motif_variance de nombre NA => variances déterminées » (#271 ; visa 0d de B3r, M1004) :
# sortie de nombre qui le viole (variance NA sous motif NA), sur une unité à N̂ = 0 (garde
# `P == 0 && E == 0`) ou à N̂ != 0 : erreur interne nommée. À 689473f, `if` s'arrête sur une erreur R
# non nommée pour N̂ = 0, et l'unité N̂ != 0 passe en montant_non_fini sans erreur. Motif non NA sous
# variance NA (motifs 8 et 9, testés ci-dessus) : aucune erreur
s1_inv0 <- s1_v1
s1_inv0$unites$variance_processus[1L] <- NA_real_
s1_inv1 <- s1_v1
s1_inv1$unites$variance_estimation[10L] <- NA_real_
msg_271 <- function(s1) tryCatch({ combiner(s1); "aucune erreur" }, error = function(e) conditionMessage(e))
motif_271 <- "^erreur interne de provie : r.{1,8}gle produit : variance de nombre non d.{1,8}termin.{1,8}e sous un motif de variance NA$"
verifier_egal("invariant de nombre (#271) : variance NA sous motif NA, unité N̂ = 0 ou N̂ != 0 : erreur interne nommée (avant, 689473f : erreur R non nommée pour N̂ = 0, aucune erreur pour N̂ != 0) ; sorties de V1 et motifs 8 et 9 : aucune erreur",
              list(grepl(motif_271, msg_271(s1_inv0)), grepl(motif_271, msg_271(s1_inv1)), msg_271(s1_v1), msg_271(s1_m89)),
              list(TRUE, TRUE, "aucune erreur", "aucune erreur"))
# forme (§ D.17, rang 4b, critère 11 ; ADR 0013, conséquences) : aucun nom de garantie ni de
# composante dans .unites(), .segment_unites(), .agreger() et segments_vue() ; aucun service de
# `donnees` appelé avec le code « combinaison » (la valeur n'apparaît dans R/ qu'au catalogue des
# familles de poste et dans la boucle des postes combinés de calculer_provisions())
noms_interdits <- c("deces", "tardifs", "nombre", "cout_moyen", "sinistres_declares_non_regles", "capitaux_non_reclames",
                    "provision_mathematique_temporaire_deces")
chaines_de <- function(f) {
  x <- character(0)
  parcourir <- function(e) {
    if (is.character(e)) x <<- c(x, e)
    if (is.call(e) || is.pairlist(e) || is.expression(e)) for (k in as.list(e)) if (!missing(k)) parcourir(k)
  }
  parcourir(body(f))
  x
}
lignes_combinaison <- unlist(lapply(list.files(file.path(racine, "R"), pattern = "\\.R$", full.names = TRUE), function(f) {
  l <- readLines(f, warn = FALSE)
  k <- grep("\"combinaison\"", l, fixed = TRUE)
  if (length(k)) paste0(basename(f), ":", trimws(l[k])) else character(0)
}))
verifier_egal("forme : aucun nom de garantie ni de composante (chaîne littérale) dans .unites(), .segment_unites(), .agreger(), segments_vue() ; « combinaison » écrit dans garanties.R (.FAMILLES_POSTE, validation) et dans la boucle de calculer_provisions() seulement, jamais passé à un service de donnees",
              list(lapply(list(ns$.unites, ns$.segment_unites, ns$.agreger, ns$segments_vue), function(f) intersect(chaines_de(f), noms_interdits)),
                   sort(unique(sub(":.*$", "", lignes_combinaison)), method = "radix"),
                   any(grepl("(etats_a_date|garanties_couverture_exclue|dossiers_garantie_invisible|segments_vue)\\([^)]*\"combinaison\"",
                             lignes_combinaison))),
              list(rep(list(character(0)), 4L), c("calculer_provisions.R", "garanties.R"), FALSE))
# refus de collision étendu à toute segmentation qui porte un libellé (ADR 0013, point 13 ; M904) :
# contrat de libellé CTI1 (identifiant d'un contrat de C1), ligne_activite de libellé égal à sa
# correspondance : plan_invalide né de segments_vue() (module donnees) ; à d19492a, refus du
# module plan (entrée inconnue du schéma)
coll <- function(segs) tryCatch({ calculer_provisions(base, within(p_c1, perimetre$segmentations <- segs), tid); "aucun" },
                                refus_provie = function(e) c(e$motif, e$module, e$recu))
verifier_egal("collision du libellé (M904) : contrat de libellé CTI1, ligne_activite de libellé ldec : plan_invalide (donnees), libellé reçu ; libellé distinct : calculé",
              list(coll(list(ct = list(regle = "contrat", segment_non_determine = "CTI1"))),
                   coll(list(la = list(regle = "ligne_activite", correspondance = list(deces = "ldec"), segment_non_determine = "ldec"))),
                   coll(list(ct = list(regle = "contrat", segment_non_determine = "sans_contrat")))),
              list(c("plan_invalide", "donnees", "CTI1"), c("plan_invalide", "donnees", "ldec"), "aucun"))

section("restitution des triangles (plan$restitution$triangles ; spécification de B3b, § D.16 et § D.17, rang 5a ; M948, M942 ; #260)")

# Les plans de référence déclarent `postes` (§ D.16) : couples_175 porte les triangles restitués.
# À c4724f5, `postes` est refusé (plan_invalide) et le champ vaut NULL : chaque test ci-dessous y
# échoue. (1) `aucun` : NULL ; (3) aucun recalcul : sous `aucun`, chaque champ hors `triangles`
# et `fiche` est identical() à celui de `postes`, et la fiche ne diffère que par le plan
# (restitution$triangles) et l'empreinte du résultat
couples_aucun <- lapply(i_deces, function(i) {
  e <- entrees_couple(i)
  e$plan$restitution$triangles <- "aucun"
  calculer_couple(e)
})
names(couples_aucun) <- COUPLES_DECES
sans_triangles <- function(r) unclass(r)[setdiff(names(r), c("triangles", "fiche"))]
fiche_comparee <- function(f) {
  f$plan$restitution$triangles <- NULL
  f$empreintes$resultat <- NULL
  f
}
verifier_egal("§ D.17, rang 5a, critères 1 et 3 : dix couples, `aucun` : triangles NULL ; provisions, dossiers, survenances, échéanciers, indicateurs, donnees identical() à ceux de `postes` ; fiche identique hors plan$restitution$triangles et empreinte du résultat",
              lapply(names(couples_aucun), function(k) {
                a <- couples_aucun[[k]]
                p <- couples_175[[k]]
                list(is.null(a$triangles), identical(sans_triangles(a), sans_triangles(p)),
                     identical(fiche_comparee(a$fiche), fiche_comparee(p$fiche)),
                     c(a$fiche$plan$restitution$triangles, p$fiche$plan$restitution$triangles))
              }),
              rep(list(list(TRUE, TRUE, TRUE, c("aucun", "postes"))), 10L))
# (5) feuilles du § D.16 (mesuré, prototype d6.R) : un triangle deces/ensemble/ensemble/nombres et
# 0 ligne de motifs par couple ; colonnes de motifs : garantie, segmentation, grandeur, puis
# celles du § A.5 ; lignes de texte du champ dans la représentation (resultat.txt)
lignes_triangles <- function(r) {
  l <- strsplit(rawToChar(ecrire_liste_resultat(r)), "\n", fixed = TRUE)[[1L]]
  sum(startsWith(l, "triangles"))
}
verifier_egal("§ D.16, feuilles nouvelles des dix couples : clés, lignes de motifs, colonnes de motifs, lignes de texte (J1 et J3 128, J2 et J4 121, C1 et C3 135, C2 et C4 112, V1 142, V2 135)",
              lapply(couples_175, function(r) list(names(r$triangles), names(r$triangles$triangles), nrow(r$triangles$motifs),
                                                   names(r$triangles$motifs), lignes_triangles(r))),
              lapply(c(J1 = 128L, J2 = 121L, J3 = 128L, J4 = 121L, C1 = 135L, C2 = 112L, C3 = 135L, C4 = 112L, V1 = 142L,
                       V2 = 135L),
                     function(n) list(c("triangles", "motifs"), "deces/ensemble/ensemble/nombres", 0L,
                                      c("garantie", "segmentation", "grandeur", "motif", "table", "colonne", "segment", "nombre",
                                        "identifiants"), n)))
# (6) format() annonce les survenances et les triangles (#268) : « non restitués » sous `aucun`,
# sinon nombres de triangles et de lignes de motifs ; survenances : nombre de lignes du champ (0 si
# NULL) ; aucune somme ni décompte par unité. À b519acf, format() rend quatre lignes, sans
# survenances ni triangles : ce test et celui des méthodes print et format échouent.
ligne_de <- function(r, debut) grep(paste0("^  ", debut, " : "), format(r), value = TRUE)
r_sans_surv <- unclass(couples_175$V1)
r_sans_surv$survenances <- NULL
r_sans_surv <- structure(r_sans_surv, class = class(couples_175$V1))
verifier_egal("#268 : V1 sous `postes` : 10 lignes de survenances, 1 triangle, 0 ligne de motifs ; sous `aucun` : triangles non restitués, survenances inchangées ; survenances NULL : 0 ligne ; six lignes",
              list(ligne_de(couples_175$V1, "survenances"), ligne_de(couples_175$V1, "triangles"),
                   ligne_de(couples_aucun$V1, "survenances"), ligne_de(couples_aucun$V1, "triangles"),
                   ligne_de(r_sans_surv, "survenances"), length(format(couples_175$V1)), length(format(couples_aucun$V1)),
                   ligne_de(r_83c, "triangles")),
              list("  survenances : 10 ligne(s)", "  triangles : 1 triangle(s), 0 ligne(s) de motifs",
                   "  survenances : 10 ligne(s)", "  triangles : non restitu\u00e9s", "  survenances : 0 ligne(s)", 6L, 6L,
                   "  triangles : 0 triangle(s), 1 ligne(s) de motifs"))
# (2) objets identical() à ceux qu'a lus le poste (sortie de composante_triangle(), diagnostics et
# méthode compris) : V1 (calculé) ; C2 (arrêté diagonale_partielle par la méthode) ; Q19, V1
# arrêté type_incompatible par le bilan (r_q19, plus haut) ; cause de la reconstitution (C83-2,
# r_83c, plus haut : tardifs arrêté garantie_non_determinee), motifs préfixés de garantie,
# segmentation et grandeur
s1_de <- function(b, plan, tables) {
  cp <- canoniser_plan(plan)
  v <- ns$vue_a_date(b, cp$arrete, cp$donnees, cp$conventions)
  ns$composante_triangle(v, cp, tables, catalogue_garanties(), "deces", "tardifs", "nombre")
}
e_c2 <- entrees_couple(match("C2", COUPLES_REFERENCE$couple))
s1_c2 <- s1_de(e_c2$base, e_c2$plan, tb)
s1_q19 <- s1_de(b_q19, e_v1$plan, tb_v1)
p_83c <- plan_d10b(d10b("conserver", "conserver", "conserver", "conserver"))
s1_83c <- s1_de(b_ge, p_83c, tb)
prefixe <- function(m) data.frame(garantie = rep("deces", nrow(m)), segmentation = rep("ensemble", nrow(m)),
                                  grandeur = rep("nombres", nrow(m)), m, stringsAsFactors = FALSE)
verifier_egal("§ D.17, rang 5a, critère 2 : triangles et motifs restitués identical() à la sortie de composante_triangle() : V1 calculé, C2 arrêté par la méthode, V1 arrêté par le bilan (Q19), cause de la reconstitution (C83-2 : motifs non vides, préfixés)",
              list(identical(couples_175$V1$triangles$triangles, s1_v1$triangles),
                   identical(couples_175$V1$triangles$motifs, prefixe(s1_v1$motifs)),
                   cel_t(couples_175$C2, "tardifs")$motif_arret, identical(couples_175$C2$triangles$triangles, s1_c2$triangles),
                   cel_t(r_q19, "tardifs")$motif_arret, identical(r_q19$triangles$triangles, s1_q19$triangles),
                   identical(r_q19$triangles$motifs, prefixe(s1_q19$motifs)),
                   cel_t(r_83c, "tardifs")$motif_arret, nrow(r_83c$triangles$motifs) > 0L,
                   identical(r_83c$triangles$motifs, prefixe(s1_83c$motifs)), identical(r_83c$triangles$triangles, s1_83c$triangles)),
              list(TRUE, TRUE, "diagonale_partielle", TRUE, "type_incompatible", TRUE, TRUE, "garantie_non_determinee", TRUE, TRUE,
                   TRUE))
# réunion sur les postes et les référentiels (.triangles_restitues() ; aucun cas en v1 : un seul
# référentiel admis avant B6) : éléments construits ; une même clé, ou un même bloc de motifs,
# lus deux fois avec des objets identical() : rendus une fois ; objets différents : erreur
# interne ; clés et blocs en tri radix, ordre des lignes d'un bloc conservé
lu_v1 <- ns$.triangles_lus(cp_v1, pp_v1, "nombre", s1_v1)
lu_b <- list(garantie = "arret_travail", segmentation = "ensemble", grandeur = "nombres",
             triangles = list(`arret_travail/ensemble/ensemble/nombres` = s1_v1$triangles[[1L]]),
             motifs = data.frame(motif = c("m2", "m1"), table = "t", colonne = "c", segment = NA_character_, nombre = 1:2,
                                 identifiants = "", stringsAsFactors = FALSE))
lu_alt <- lu_v1
lu_alt$triangles[[1L]]$cumule[1L, 1L] <- 99L
lu_mot <- lu_v1
lu_mot$motifs <- lu_b$motifs
interne_de <- function(expr) tryCatch({ expr; "aucune" }, error = function(e) conditionMessage(e))
tr <- ns$.triangles_restitues(list(NULL, lu_v1, lu_b, lu_v1), "postes")
verifier_egal(".triangles_restitues() : NULL sous aucun ; même clé lue deux fois (deux référentiels) rendue une fois ; clés et blocs en tri radix (arret_travail avant deces), lignes d'un bloc dans leur ordre ; objets différents sous une même clé, ou motifs différents d'un même bloc : erreur interne",
              list(ns$.triangles_restitues(list(lu_v1), "aucun"), names(tr$triangles), tr$motifs$garantie, tr$motifs$motif,
                   identical(ns$.triangles_restitues(list(lu_v1, lu_v1), "postes"), ns$.triangles_restitues(list(lu_v1), "postes")),
                   startsWith(interne_de(ns$.triangles_restitues(list(lu_v1, lu_alt), "postes")), "erreur interne de provie"),
                   startsWith(interne_de(ns$.triangles_restitues(list(lu_v1, lu_mot), "postes")), "erreur interne de provie")),
              list(NULL, c("arret_travail/ensemble/ensemble/nombres", "deces/ensemble/ensemble/nombres"),
                   c("arret_travail", "arret_travail"), c("m2", "m1"), TRUE, TRUE, TRUE))
# clé des triangles restitués (#266 ; spécification de B4c, § 2, Q-200 (a) ; ADR 0013, point 27) :
# « <garantie du poste lecteur>/<segmentation>/<segment>/<grandeur> », écrite par .triangles_lus() ;
# le catalogue embarqué n'ayant qu'un poste combiné, appel direct : le triangle des décès lu par
# le poste tardifs de deces, puis, restreint (objet différent), par un poste de rente_conjoint
# (plan et ligne de .postes_plan() construits) : deux clés, plus d'erreur interne ; l'objet garde
# sa garantie (deces) ; pour deces, clé de la reconstitution inchangée ; motifs non vides (ceux de
# lu_b : deux lignes pour rente_conjoint, une pour deces), lus dans l'ordre inverse : blocs rangés
# deces puis rente_conjoint, lignes d'un bloc dans leur ordre
cp_rc <- cp_v1
cp_rc$postes$rente_conjoint <- list(tardifs = cp_v1$postes$deces$tardifs)
pp_rc <- pp_v1
pp_rc$garantie <- "rente_conjoint"
s1_rc <- s1_v1
s1_rc$triangles[[1L]]$cumule[1L, 1L] <- 99L
s1_rc$motifs <- lu_b$motifs
lu_rc <- ns$.triangles_lus(cp_rc, pp_rc, "nombre", s1_rc)
lu_dm <- lu_v1
lu_dm$motifs <- lu_b$motifs[2L, , drop = FALSE]
tr_rc <- ns$.triangles_restitues(list(lu_rc, lu_dm), "postes")
verifier_egal(".triangles_lus() (#266) : clé du poste lecteur ; deces : clé de la reconstitution ; rente_conjoint : sa clé, objet de garantie deces ; réunion sans erreur interne, deux clés en tri radix, objets tels quels",
              list(identical(names(lu_v1$triangles), names(s1_v1$triangles)), names(lu_v1$triangles), names(lu_rc$triangles),
                   lu_rc$triangles[[1L]]$garantie, interne_de(ns$.triangles_restitues(list(lu_v1, lu_rc), "postes")),
                   names(tr_rc$triangles),
                   identical(unname(tr_rc$triangles), c(unname(s1_v1$triangles), unname(s1_rc$triangles))),
                   tr_rc$motifs$garantie, tr_rc$motifs$motif),
              list(TRUE, "deces/ensemble/ensemble/nombres", "rente_conjoint/ensemble/ensemble/nombres", "deces", "aucune",
                   c("deces/ensemble/ensemble/nombres", "rente_conjoint/ensemble/ensemble/nombres"), TRUE,
                   c("deces", "rente_conjoint", "rente_conjoint"), c("m1", "m2", "m1")))
# garde des colonnes de `motifs` (COLONNES_MOTIFS_TRIANGLE, motifs_vides_triangle()) : rbind() ne
# fixe pas les colonnes d'après un argument sans ligne ; colonne en trop (sans ligne ou avec une
# ligne), colonnes permutées, type différent (nombre double) : erreur interne ; le modèle rend les
# trois colonnes de préfixe puis COLONNES_MOTIFS_TRIANGLE, avec les types de motifs_vides_triangle()
avec_motifs <- function(m) { x <- lu_b; x$motifs <- m; x }
m_trop0 <- cbind(ns$motifs_vides_triangle(), extra = character(0), stringsAsFactors = FALSE)
m_trop1 <- cbind(lu_b$motifs, extra = "x", stringsAsFactors = FALSE)
m_perm <- lu_b$motifs[c(2L, 1L, 3:6)]
m_type <- lu_b$motifs
m_type$nombre <- as.double(m_type$nombre)
tr0 <- ns$.triangles_restitues(list(avec_motifs(ns$motifs_vides_triangle())), "postes")
msg_garde <- "erreur interne de provie : restitution des triangles : colonnes ou types de `motifs` hors de COLONNES_MOTIFS_TRIANGLE"
verifier_egal(".triangles_restitues() : garde des colonnes de motifs : colonne en trop (0 ou 1 ligne), colonnes permutées, nombre double : erreur interne ; motifs vides : préfixe puis COLONNES_MOTIFS_TRIANGLE, types de motifs_vides_triangle()",
              list(interne_de(ns$.triangles_restitues(list(avec_motifs(m_trop0)), "postes")),
                   interne_de(ns$.triangles_restitues(list(avec_motifs(m_trop1)), "postes")),
                   interne_de(ns$.triangles_restitues(list(avec_motifs(m_perm)), "postes")),
                   interne_de(ns$.triangles_restitues(list(avec_motifs(m_type)), "postes")),
                   names(tr0$motifs), nrow(tr0$motifs), lapply(tr0$motifs[-(1:3)], class)),
              list(msg_garde, msg_garde, msg_garde, msg_garde,
                   c("garantie", "segmentation", "grandeur", ns$COLONNES_MOTIFS_TRIANGLE), 0L,
                   lapply(ns$motifs_vides_triangle(), class)))
# (4) représentation et fiche (§ D.11) : aller-retour lire_liste(ecrire_liste()) identical() de la
# représentation, matrices comprises (cumule, increments) ; fiche écrite puis relue rejouée :
# même objet, même empreinte du résultat, deux fois
rt_ok <- vapply(couples_175, function(r) {
  rep <- ns$representation_resultat(r)
  identical(ns$lire_liste(ns$ecrire_liste(rep)), rep) && is.matrix(r$triangles$triangles[[1L]]$cumule)
}, NA)
rj_v1 <- rejouer_fiche(e_v1$base, lire_fiche(ecrire_fiche(couples_175$V1$fiche)), e_v1$tables)$resultat
rj_c2 <- rejouer_fiche(e_c2$base, lire_fiche(ecrire_fiche(couples_175$C2$fiche)), e_c2$tables)$resultat
verifier_egal("§ D.17, rang 5a, critère 4 : représentation des dix couples, aller-retour identical() (triangle matriciel) ; fiche de V1 et de C2 écrite, relue et rejouée : même objet, empreinte du résultat stable",
              list(rt_ok, identical(rj_v1, couples_175$V1), identical(rj_c2, couples_175$C2),
                   identical(ns$empreinte_resultat(rj_v1), couples_175$V1$fiche$empreintes$resultat),
                   identical(rj_c2$fiche$empreintes$resultat, couples_175$C2$fiche$empreintes$resultat)),
              list(stats::setNames(rep(TRUE, 10L), COUPLES_DECES), TRUE, TRUE, TRUE, TRUE))

section("calculer_provisions : nombre de dossiers de la cellule total, un dossier présent dans deux postes d'unité dossiers (#281, rang 4b ; ADR 0014, point 25 ; Q-A2 (b), M1020, M1062)")
# critère (iii) de M1062 : .agreger() sur des sorties synthétiques d'une garantie g, deux postes
# d'unité dossiers, A (dossiers D1 et D2) et B (dossier D2), et un poste d'unité contrats C (un
# contrat, nombre de dossiers 0 comme P3) ; segmentation s : D1 et le contrat K1 au segment x, D2
# au segment y. Total : D2 compté une fois (2 dossiers et non 3 ; segment y : 1 et non 2) ; le
# poste C contribue par son nombre, comme avant.
cel_syn <- function(poste, montant, nombre) {
  ns$.cellule("g", poste, "engagement", "psap_vie", montant, nombre, "m", "recommandee", "exact", NA_character_)
}
dos_syn <- function(ids, montants) {
  data.frame(id_dossier = ids, id_sinistre = ids, garantie = "g", referentiel = "comptes_sociaux", poste = "p", etat = "service",
             date_entree_etat = D(NA), montant = montants, methode = "m", statut_resultat = "exact", hypotheses_defaut = "",
             stringsAsFactors = FALSE)
}
pp_syn <- data.frame(garantie = "g", referentiel = "comptes_sociaux", poste = c("A", "B", "C"), famille = "engagement",
                     unite = c("dossiers", "dossiers", "contrats"), provision = "psap_vie", stringsAsFactors = FALSE)
so_syn <- list(list(cellules = cel_syn("A", 30, 2L), dossiers = dos_syn(c("D1", "D2"), c(10, 20))),
               list(cellules = cel_syn("B", 5, 1L), dossiers = dos_syn("D2", 5)),
               list(cellules = cel_syn("C", 7, 0L), contrats = data.frame(id_contrat = "K1", champ = "", montant = 7,
                                                                         statut_resultat = "exact", stringsAsFactors = FALSE)))
seg_syn <- data.frame(id_dossier = c("D1", "D2", NA), id_sinistre = c("D1", "D2", NA), id_contrat = c("K1", "K1", "K1"),
                      segmentation = "s", segment = c("x", "y", "x"), nature = c("dossier", "dossier", NA), stringsAsFactors = FALSE)
ag_syn <- ns$.agreger(pp_syn, so_syn, seg_syn, "s", list(postes = list()), catalogue_garanties())
tot_syn <- ag_syn[ag_syn$poste == "total", c("segmentation", "segment", "montant", "nombre_dossiers")]
rownames(tot_syn) <- NULL
verifier_egal("M1062, critère (iii) : total de g : ensemble 2 dossiers (D2 dans A et B, compté une fois ; C : 0), segment x 1, segment y 1 ; montants inchangés (somme des postes)",
              tot_syn, data.frame(segmentation = c("ensemble", "s", "s"), segment = c("ensemble", "x", "y"), montant = c(42, 17, 25),
                                  nombre_dossiers = c(2L, 1L, 1L), stringsAsFactors = FALSE))
# #424 : unité sans dossier (clé composite) d'identifiant égal à celui d'un dossier de la même
# garantie. Postes A (dossiers K|G et D2), B (dossier K|G) et E, F (unité composite K|G) : trois
# unités distinctes, le dossier K|G (A, B) et l'unité composite K|G (E, F) comptés une fois chacun
uc_syn <- data.frame(cle = "K|G", id_sinistre = "K", id_garantie_souscrite = "G", stringsAsFactors = FALSE)
pp_424 <- pp_syn[c(1L, 2L, 2L, 2L), ]
pp_424$poste <- c("A", "B", "E", "F")
so_424 <- list(list(cellules = cel_syn("A", 30, 2L), dossiers = dos_syn(c("K|G", "D2"), c(10, 20))),
               list(cellules = cel_syn("B", 5, 1L), dossiers = dos_syn("K|G", 5)),
               list(cellules = cel_syn("E", 100, 1L), dossiers = dos_syn("K|G", 100), unites_sans_dossier = uc_syn),
               list(cellules = cel_syn("F", 1000, 1L), dossiers = dos_syn("K|G", 1000), unites_sans_dossier = uc_syn))
seg_424 <- data.frame(id_dossier = c("D2", "K|G", "K|G"), id_sinistre = c("D2", "D1", "K"), id_contrat = c("K1", "K1", "K2"),
                      segmentation = "s", segment = c("y", "x", "y"), nature = c("dossier", "dossier", "composite"),
                      stringsAsFactors = FALSE)
ag_424 <- ns$.agreger(pp_424, so_424, seg_424, "s", list(postes = list()), catalogue_garanties())
verifier_egal("#424 : dossier et unité composite de même identifiant : total de 3 unités (2 avant), segment x 1 unité et 15, segment y 2 unités et 1 120 (avant : x 1 115)",
              as.list(ag_424[ag_424$poste == "total", c("segment", "montant", "nombre_dossiers")]),
              list(segment = c("ensemble", "x", "y"), montant = c(1135, 15, 1120), nombre_dossiers = c(3L, 1L, 2L)))
verifier_egal("#424 : .unites() : nature et contrat des unités de A et de E, de même identifiant (avant : contrat K1 pour les deux)",
              lapply(so_424[c(1L, 3L)], function(x) as.list(ns$.unites(x, "dossiers", seg_424)[c("id_dossier", "nature", "id_contrat")])),
              list(list(id_dossier = c("K|G", "D2"), nature = c("dossier", "dossier"), id_contrat = c("K1", "K1")),
                   list(id_dossier = "K|G", nature = "composite", id_contrat = "K2")))

section("calculer_provisions : refus nommé d'une table aux axes non admis et témoin « forme admise lisible » (#294 ; ADR 0014, point 15, annotation du rang 0 de B4r ; spécification de B4, § B.25)")
# Corps de #294 : sur C1, la table lx_generation rentes_fictive_b4_f (tests/b4_bases.R) déclarée
# pour mortalite_tarif sortait une simpleError de probabilite() ; refus plan_invalide attendu à la
# résolution des tables, avant tout calcul.
t_gen <- b4_tables_rentes()$mortalite_conjoint_cs_f
p_294 <- p_c1
p_294$tables$mortalite_tarif$identifiant <- t_gen$identifiant
p_294$tables$mortalite_tarif$empreinte <- t_gen$origine$empreinte
tid_294 <- tid
tid_294[[t_gen$identifiant]] <- t_gen
r_294 <- tryCatch(calculer_provisions(base, p_294, tid_294), refus_provie = function(e) e, error = function(e) e)
verifier("#294 : C1, lx_generation déclarée pour mortalite_tarif : refus plan_invalide qui nomme l'usage, la table, ses axes et la forme admise (et non une erreur R brute)",
         inherits(r_294, "refus_provie") && identical(r_294$motif, "plan_invalide") && identical(r_294$usage, "mortalite_tarif") &&
           identical(r_294$recu, "rentes_fictive_b4_f") &&
           identical(conditionMessage(r_294), paste0("plan : tables$mortalite_tarif : la table rentes_fictive_b4_f a pour axes age, ",
                                                     "generation ; formes admises pour l'usage : age")))
# Témoin « forme admise lisible » (avis d'architect sur #294, feuille de route, § 1.29, P2 ; ADR 0014,
# point 15) : pour chaque ligne de usages_tables.csv et chaque forme admise, une table de cette forme
# et de la nature de l'usage est lue par le lecteur de la méthode qui consomme l'usage : usages des
# lois de rente (vap_rente) par .lire_loi_rente() du noyau ; usages de P3 (.USAGES_POSTES, hors
# série TME) par .lire_mortalite_tarif() de `risque_en_cours`, seule lecture de mortalite_tarif dans
# P3, que le témoin appelle au lieu d'en recopier l'appel. Un usage sans lecteur connu, ou une forme
# sans table de témoin, fait échouer le témoin : un usage nouveau (B4b, B5) l'étend avec son lecteur.
# Table du témoin : construite dans un format natif de la nature de l'usage et de la forme quand il
# en existe un ; faute de format natif (remariage, nature incidence : aucun format de cette nature
# dans formats_tables()), table de mortalité de même forme dont la nature est changée en mémoire.
# Cette substitution ne vérifie que les axes (forme lisible par le lecteur), non la lecture d'une
# table de la nature de l'usage : le verrou ci-dessous la fait retirer dès qu'un format natif
# incidence existe.
donnees_temoin <- list(
  age = list(lx_age = data.frame(age = 60:80, lx = 100000 * 0.98^(0:20))),
  "age;generation" = list(lx_generation = data.frame(generation = rep(1945:1955, each = 21L), age = rep(60:80, 11L),
                                                     lx = rep(100000 * 0.98^(0:20), 11L))),
  # loi de maintien (usage maintien_incapacite, #345, rang 4b de B5a) : maintien_fictif_b5, format
  # natif anc_600_3 (tests/b5_lois.R, sourcé par tests/references.R)
  # loi de passage (usage de part passage_invalidite, #390, rang 3 de B5e) : passage_fictif_b5,
  # format natif anc_600_4
  "age;anciennete" = list(anc_600_3 = b5_maintien_fictif(), anc_600_4 = b5_passage_fictif()))
table_temoin <- function(axes, nature) {
  candidats <- donnees_temoin[[axes]]
  if (is.null(candidats)) return(NULL)
  f <- ns$formats_tables()
  natifs <- intersect(names(candidats), f$format[f$nature == nature])
  format <- if (length(natifs)) natifs[1L] else names(candidats)[1L]
  t <- ns$construire_table(candidats[[format]], format, paste0("temoin_", format), "fictive",
                           "table fictive, sans source (tests #294)")
  if (!length(natifs)) t$nature <- nature
  t
}
verifier("verrou du témoin pour remariage : aucun format natif de nature incidence dans formats_tables() (s'il en apparaît un, donner à table_temoin() une table de ce format pour remariage et retirer la substitution de nature ; #294, B5)",
         !("incidence" %in% ns$formats_tables()$nature))
lisible_par <- function(catalogue) {
  usages_rente <- ns$.usages_rente_catalogue(catalogue)
  # usages des lois de la méthode vap_indemnites_journalieres (#345) : lus par .lire_loi_rente() du
  # noyau, à l'âge à l'entrée et aux anciennetés 0 à 2
  usages_ij <- unique(unlist(lapply(ns$.garanties_ij_catalogue(catalogue), function(g) ns$lois_garantie(catalogue, g)$usage)))
  # usages des lois de maintien des rentes servies à l'assuré (maintien_invalidite, #377, rang 4a de
  # B5b ; vap_rente, entrée simple) : même lecture, à l'âge à l'entrée et aux anciennetés 0 à 2
  usages_ij <- c(usages_ij, unique(unlist(lapply(ns$.garanties_rente_assure(catalogue),
                                                 function(g) ns$lois_garantie(catalogue, g)$usage))))
  usages_p3 <- setdiff(ns$.USAGES_POSTES$usage, ns$USAGE_SERIE_TME)
  # usages de part (passage_invalidite, #390, rang 3 de B5e) : lus par controle_passage_maintien(),
  # seul lecteur avant #391, par probabilite() sous refus, aux âges et anciennetés de la loi de passage
  usages_part <- unique(catalogue$transitions$usage_part[nzchar(catalogue$transitions$usage_part)])
  # mortalité des assurés en arrêt de travail (mortalite_arret_travail, #413, #414) : les deux formes
  # sont lues par .lire_mortalite_arret(), seule lecture de l'usage par les deux méthodes du maintien ;
  # mortalité du conjoint survivant (mortalite_conjoint_capital, #430) : par .mortalite_second_deces(), aux
  # âges 70 à 72
  u <- catalogue$usages_tables
  unlist(lapply(seq_len(nrow(u)), function(i) {
    vapply(strsplit(u$axes[i], "|", fixed = TRUE)[[1L]], function(forme) {
      t <- table_temoin(forme, u$nature[i])
      if (is.null(t)) return("forme sans table de témoin")
      v <- tryCatch(
        if (u$usage[i] %in% usages_rente) ns$.lire_loi_rente(t, 70:72, 1950, "refus")$valeurs else
          if (u$usage[i] == ns$USAGE_MORTALITE_ARRET) ns$.lire_mortalite_arret(t, 70:72, D("1950-06-15"), "refus")$valeurs else
          if (u$usage[i] == ns$USAGE_MORTALITE_CONJOINT) {
            ns$.mortalite_second_deces(t, as.numeric(D("1950-06-15")), as.numeric(D("2020-12-31")), as.numeric(D("2022-12-31")), 1, "refus",
                                       list(age = "revolu"))$lecture$valeurs
          } else
          if (u$usage[i] %in% usages_ij) ns$.lire_loi_rente(t, rep(40, 3L), 1985, "refus", 0:2)$valeurs else
          if (u$usage[i] %in% usages_p3) ns$.lire_mortalite_tarif(t, 70:72, "refus") else
          if (u$usage[i] %in% usages_part) ns$probabilite(t, age = rep(40, 3L), anciennete = 0:2, hors_axes = "refus") else
            "usage sans lecteur connu",
        error = function(e) paste("erreur :", conditionMessage(e)))
      if (is.character(v)) v else if (is.numeric(v) && length(v) == 3L && all(is.finite(v))) "lisible" else "valeurs non finies"
    }, "", USE.NAMES = FALSE)
  }))
}
k_294 <- catalogue_garanties()
verifier_egal("témoin « forme admise lisible » : chaque forme de chaque usage du catalogue (13 formes, 9 usages ; maintien_incapacite, #345 ; maintien_invalidite, #377 ; passage_invalidite, #390 ; mortalite_arret_travail, #413 ; mortalite_conjoint_capital, #430) est lue par la méthode qui consomme l'usage",
              lisible_par(k_294), rep("lisible", 13L))
k_mut <- k_294
k_mut$usages_tables$axes[k_mut$usages_tables$usage == "mortalite_tarif"] <- "age|age;generation"
verifier("témoin « forme admise lisible » : une forme age;generation admise pour mortalite_tarif (que P3 ne lit pas) le fait échouer",
         identical(lisible_par(k_mut)[1:2], c("lisible", "erreur : probabilite() : axes attendus, dans cet ordre : age, generation")))

section("calculer_provisions : lignes hausse_loi_maintien par appel direct de .indicateurs_hausse_maintien() (#355 ; spécification de B5e, § 2.3 et § 4.4 ; constat C1 de l'audit du rang 1)")
# Loi fictive (AUCUNE VALEUR DE L'ANC, M1181) : maintien_fictif_b5 dont les effectifs de l'âge 62
# sont doublés à partir du mois 33 (une position, 62:32) ; même table sous deux usages
# (maintien_incapacite, maintien_invalidite) ; maintien_invalidite a trois postes lecteurs
# (rentes_en_service, arrerages_echus puis rentes_a_constituer dans postes.csv, ce dernier depuis le
# rang 3b de B5f, #392) ; deux garanties, deux référentiels ;
# une table de nature maintien sans hausse (ignorée).
df_h355 <- b5_maintien_fictif()
df_h355[df_h355$age == 62L, paste0("m", 33:36)] <- 2 * df_h355[df_h355$age == 62L, paste0("m", 33:36)]
t_h355 <- ns$construire_table(df_h355, "anc_600_3", "maintien_h355", "fictive", PROVENANCE_LOIS_B5)
t_s355 <- ns$construire_table(b5_maintien_fictif(), "anc_600_3", "maintien_s355", "fictive", PROVENANCE_LOIS_B5)
cat_355 <- catalogue_garanties()
cp_355 <- list(perimetre = list(garanties = c("invalidite", "incapacite"), referentiels = c("comptes_sociaux", "solvabilite_2")),
               postes = list(invalidite = list(rentes_en_service = list(methode = "vap_rente"),
                                               arrerages_echus = list(methode = "termes_echus_non_payes"),
                                               rentes_a_constituer = list(methode = "vap_rente_reconstituee")),
                             incapacite = list(indemnites_journalieres_en_cours = list(methode = "vap_indemnites_journalieres"))),
               tables = list(maintien_invalidite = list(identifiant = "maintien_h355"),
                             maintien_incapacite = list(identifiant = "maintien_h355")))
pp_355 <- ns$.postes_plan(cp_355, cat_355)
lignes_355 <- function(pp, tables) {
  r <- ns$.indicateurs_hausse_maintien(tables, pp, cp_355, cat_355)
  list(rangs = which(!vapply(r, is.null, NA)),
       lignes = do.call(rbind, r[!vapply(r, is.null, NA)]))
}
h355 <- lignes_355(pp_355, list(maintien_incapacite = t_h355, maintien_invalidite = t_h355))
# (incapacite porte depuis le rang 4b de B5e, #391, un second poste lecteur de maintien_incapacite,
# invalidite_en_attente, après indemnites_journalieres_en_cours dans postes.csv)
verifier_egal("deux usages à hausse, deux garanties, deux référentiels : une ligne par usage ; maintien_invalidite sous rentes_en_service (premier lecteur dans postes.csv, comptes_sociaux), maintien_incapacite sous indemnites_journalieres_en_cours (premier lecteur dans postes.csv, avant invalidite_en_attente, comptes_sociaux) ; information, une position",
              list(pp_355$garantie, pp_355$referentiel, pp_355$poste, h355$rangs, lapply(as.list(h355$lignes), unname)),
              list(c(rep("invalidite", 6L), rep("incapacite", 4L)),
                   c(rep(c("comptes_sociaux", "solvabilite_2"), each = 3L), rep(c("comptes_sociaux", "solvabilite_2"), each = 2L)),
                   c(rep(c("rentes_en_service", "arrerages_echus", "rentes_a_constituer"), 2L),
                     "indemnites_journalieres_en_cours", "invalidite_en_attente", "indemnites_journalieres_en_cours", "invalidite_en_attente"),
                   c(1L, 7L),
                   list(regle = rep("hausse_loi_maintien", 2L), poste = c("rentes_en_service", "indemnites_journalieres_en_cours"),
                        garantie = c("invalidite", "incapacite"), valeur_regle = c(NA_real_, NA_real_), valeur_retenue = c(1, 1),
                        depassement = c(NA, NA),
                        detail = c("usage=maintien_invalidite;identifiant=maintien_h355;positions=62:32",
                                   "usage=maintien_incapacite;identifiant=maintien_h355;positions=62:32"))))
# lignes du plan permutées (arrerages_echus avant rentes_en_service) : la ligne suit l'ordre de
# postes.csv, non celui des lignes reçues
pp_perm <- pp_355[c(2L, 1L, 3L, 5L, 4L, 6L, 7:10), ]
rownames(pp_perm) <- NULL
h_perm <- lignes_355(pp_perm, list(maintien_incapacite = t_h355, maintien_invalidite = t_h355))
verifier_egal("lignes du plan permutées : maintien_invalidite toujours sous rentes_en_service (rang 2 de la liste permutée, comptes_sociaux)",
              list(h_perm$rangs, h_perm$lignes$poste), list(c(2L, 7L), c("rentes_en_service", "indemnites_journalieres_en_cours")))
h_sans <- lignes_355(pp_355, list(maintien_incapacite = t_s355, maintien_invalidite = t_h355))
verifier_egal("table de nature maintien sans hausse (maintien_incapacite) ignorée : une seule ligne, maintien_invalidite",
              list(h_sans$rangs, h_sans$lignes$detail), list(1L, "usage=maintien_invalidite;identifiant=maintien_h355;positions=62:32"))
verifier("aucune table à hausse : aucune ligne (liste de NULL, longueur nrow(postes_plan))",
         { r <- ns$.indicateurs_hausse_maintien(list(maintien_incapacite = t_s355), pp_355, cp_355, cat_355)
           length(r) == nrow(pp_355) && all(vapply(r, is.null, NA)) })
e_355 <- tryCatch({ ns$.indicateurs_hausse_maintien(list(maintien_autre = t_h355), pp_355, cp_355, cat_355); "aucune" },
                  error = function(e) conditionMessage(e))
verifier("usage résolu sans poste lecteur : erreur interne nommant l'usage",
         grepl("^erreur interne de provie : \\.indicateurs_hausse_maintien\\(\\) : usage r.{1,8}solu maintien_autre sans poste lecteur$",
               e_355))

verifier_resultats("calculer_provisions_arrets.R", environment())
