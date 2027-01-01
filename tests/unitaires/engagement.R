# Tests unitaires du module `engagement` (R/engagement.R) ; spécification de B2, § 5.1 à § 5.4
# et § 7.3, critères (3.6), (3.7), (3.9), (3.12) à (3.15) et (3.17), cas R1 à R7 du § 7.4 (#66).
# Exécuté par tests/test_unitaires.R : le package est installé et chargé, le harnais est
# sourcé, `racine` est défini. Bases, tables fictives et plan minimal : tests/b2_bases.R.
# Valeurs en dur : cas R1 à R7 du § 7.4 (mesure m7 de la spécification, recoupement par un
# calcul indépendant en R de base), tolérance relative 1e-10 (critère 3.6).

source(file.path(racine, "tests", "b2_bases.R"))
ns <- asNamespace("provie")
motif_de <- function(expr) {
  tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif,
           error = function(e) paste("autre :", conditionMessage(e)))
}
TOL <- 1e-10
tb <- b2_tables()
cat_g <- catalogue_garanties()
A <- D("2025-12-31")
P1 <- "sinistres_declares_non_regles"
P2 <- "capitaux_non_reclames"
# colonnes lues par P1 dans une table (argument `lues` de .lectures_dossiers(), #112)
lues_p1 <- function(t) ns$colonnes_lues(cat_g, "deces", P1, t, ns$parties_ligne())
eng <- function(base, plan, poste = P1, arrete = A, declarations = NULL) {
  ns$calculer_engagement(b2_vue(base, arrete, declarations), plan, tb, cat_g, "deces", poste)
}
modifier <- function(plan, chemin, valeur) { plan[[chemin]] <- valeur; plan }
p <- b2_plan(tb)
p_compose <- modifier(p, c("revalorisation", "capital_deces", "prorata"), "compose")
# P2 en capital_revalorise_reglement (taux_futur 0,024 ; décès postérieur au 1er janvier 2015 :
# horizon de dépôt légal, connaissance + 10 ans)
p_depot <- function(plan = p) {
  plan$postes$deces$capitaux_non_reclames$methode <- "capital_revalorise_reglement"
  plan$revalorisation$capital_deces$taux_futur <- 0.024
  plan$revalorisation$capital_deces$duree_sans_depot_annees <- 5L
  plan
}
p_reglement <- function(plan = p, delai = 30L) {
  plan$postes$deces$sinistres_declares_non_regles$methode <- "capital_dossier_reglement"
  plan$postes$deces$sinistres_declares_non_regles$parametres$delai_reglement_jours <- delai
  plan$revalorisation$capital_deces$taux_futur <- 0.024
  plan
}
non_reclame <- b2_base_capital(qualite = "non_identifie")

section("engagement : facteur_revalorisation(), duree_annees(), valeur_actuelle_probable()")

conv <- p$conventions
# chemin du plan nommé par le refus (ADR 0014, point 8)
CH <- "revalorisation$capital_deces$taux_par_annee"
verifier_egal("facteur_revalorisation() : 183 jours de 2024 sur 366 et 365 jours de 2025 (fin de journée), simple : 1,015 x 1,024",
              ns$facteur_revalorisation(D("2024-07-01"), A, p$revalorisation$capital_deces$taux_par_annee, "simple", conv, A, NULL, CH),
              1.015 * 1.024, tolerance = TOL)
verifier_egal("facteur_revalorisation() : composé (1,03)^(183/366) x 1,024 ; intervalle vide : 1",
              ns$facteur_revalorisation(D(c("2024-07-01", "2025-12-31")), A, p$revalorisation$capital_deces$taux_par_annee,
                                        "compose", conv, A, NULL, CH),
              c(1.03^(183 / 366) * 1.024, 1), tolerance = TOL)
verifier_egal("facteur_revalorisation() : exact_365 : J_y = 365 (2024 : 1 + 0,03 x 183 / 365)",
              ns$facteur_revalorisation(D("2024-07-01"), D("2024-12-31"), c(`2024` = 0.03), "simple",
                                        list(decompte_jours = "exact_365"), A, NULL, CH),
              1 + 0.03 * 183 / 365, tolerance = TOL)
verifier_egal("facteur_revalorisation() : taux_futur au-delà de la dernière année déclarée et de l'année de l'arrêté (2026 : 0,05)",
              ns$facteur_revalorisation(A, D("2026-12-31"), c(`2025` = 0.024), "simple", conv, A, 0.05, CH), 1.05, tolerance = TOL)
verifier_egal("(3.14) facteur_revalorisation() : année antérieure ou égale à celle de l'arrêté absente de taux_par_annee : plan_incomplet (même avec taux_futur)",
              list(motif_de(ns$facteur_revalorisation(D("2024-07-01"), A, c(`2024` = 0.03), "simple", conv, A, 0.02, CH)),
                   motif_de(ns$facteur_revalorisation(A, D("2026-06-30"), c(`2025` = 0.024), "simple", conv, A, NULL, CH))),
              list("plan_incomplet", "plan_incomplet"))
verifier_egal("duree_annees() : exact_exact, fin de journée (2025-12-31 -> 2034-09-01 : 8 + 244/365 ans) ; exact_365 ; signe",
              c(ns$duree_annees(A, D("2034-09-01"), conv), ns$duree_annees(D("2024-01-01"), D("2025-01-01"), list(decompte_jours = "exact_365")),
                ns$duree_annees(D("2034-09-01"), A, conv)),
              c(8 + 244 / 365, 366 / 365, -(8 + 244 / 365)), tolerance = TOL)
ech_test <- data.frame(cle = c("K1", "K1", "K2"), date = D(c("2026-12-31", "2027-12-31", "2026-12-31")), etat = "deces",
                       type_flux = c("capital_unique", "frais", "capital_unique"), flux = c(100, 10, 50),
                       probabilite = c(0.5, 1, 1), stringsAsFactors = FALSE)
v_test <- ns$valeur_actuelle_probable(ech_test, list(type = "taux", taux = 0.02, origine = A), conv)
verifier_egal("valeur_actuelle_probable() : flux x probabilité x (1 + taux)^(-t), somme par clé ; sans actualisation, facteur 1",
              list(v_test$valeurs$valeur_actuelle, v_test$echeancier$actualisation,
                   ns$valeur_actuelle_probable(ech_test, list(type = "aucune"), conv)$valeurs$valeur_actuelle),
              list(c(50 / 1.02 + 10 / 1.02^2, 50 / 1.02), c(1 / 1.02, 1 / 1.02^2, 1 / 1.02), c(60, 50)), tolerance = TOL)
verifier_egal("valeur_actuelle_probable() : un flux daté de l'origine est une erreur de programmation",
              tryCatch({ ns$valeur_actuelle_probable(transform(ech_test, date = A), list(type = "taux", taux = 0.02, origine = A), conv)
                         "aucune" }, error = function(e) grepl("erreur interne", conditionMessage(e))), TRUE)
verifier_egal("valeur_actuelle_probable() : actualisation$type hors de TYPES_ACTUALISATION (courbe), de longueur 2, NA, facteur ou absent : erreur",
              vapply(list(list(type = "courbe"), list(type = c("aucune", "taux")), list(type = NA_character_),
                          list(type = factor("aucune")), list()),
                     function(a) tryCatch({ ns$valeur_actuelle_probable(ech_test, a, conv); FALSE },
                                          error = function(e) grepl("actualisation\\$type", conditionMessage(e))), NA),
              rep(TRUE, 5L))
# type admis par TYPES_ACTUALISATION sans branche de calcul (courbe ajoutée à la constante dans
# ce processus, puis rétablie) : erreur interne, jamais un facteur 1
types_act <- get("TYPES_ACTUALISATION", envir = ns)
unlockBinding("TYPES_ACTUALISATION", ns); assign("TYPES_ACTUALISATION", c(types_act, "courbe"), envir = ns)
err_courbe <- tryCatch({ ns$valeur_actuelle_probable(ech_test, list(type = "courbe"), conv); "aucune" },
                       error = function(e) conditionMessage(e))
assign("TYPES_ACTUALISATION", types_act, envir = ns); lockBinding("TYPES_ACTUALISATION", ns)
verifier("valeur_actuelle_probable() : type admis par TYPES_ACTUALISATION sans branche (courbe) : erreur interne ; constante rétablie",
         startsWith(err_courbe, "erreur interne de provie") && grepl("courbe", err_courbe) &&
           identical(get("TYPES_ACTUALISATION", envir = ns), c("aucune", "taux")))

# (3.7) une seule définition de valeur_actuelle_probable() et de facteur_revalorisation() dans R/
definitions <- function(nom) {
  n <- 0L
  for (f in list.files(file.path(racine, "R"), pattern = "\\.R$", full.names = TRUE)) {
    for (e in parse(f, keep.source = FALSE)) {
      if (is.call(e) && as.character(e[[1L]])[1L] %in% c("<-", "=") && identical(e[[2L]], as.name(nom))) n <- n + 1L
    }
  }
  n
}
verifier_egal("(3.7) une seule définition de valeur_actuelle_probable(), de facteur_revalorisation() et du découpage annuel dans R/",
              c(definitions("valeur_actuelle_probable"), definitions("facteur_revalorisation"), definitions(".parts_annuelles")),
              c(1L, 1L, 1L))

section("engagement : naissance_imputee_conjoint() (#325 ; spécification de B6, § 1)")

# huit cas en dur, un par ligne : écart nul à la survenance (conservé) puis postérieur d'un jour ;
# assuré né un 29 février (écarts 3, 4, -4, -3) ; naissance manquante ; survenance manquante
nc_assure <- D(c("2000-01-01", "2000-01-01", "1980-02-29", "1980-02-29", "1980-02-29", "1980-02-29", NA, "1990-05-31"))
nc_ecart <- c(20L, 20L, 3L, 4L, -4L, -3L, 3L, 1L)
nc_surv <- D(c("2020-01-01", "2019-12-31", "2024-05-05", "2024-05-05", "2024-05-05", "2024-05-05", "2024-05-05", NA))
nc_attendu <- as.numeric(D(c("2020-01-01", NA, "1983-03-01", "1984-02-29", "1976-02-29", "1977-03-01", NA, NA)))
verifier_egal("#325 : naissance_imputee_conjoint() : huit cas en un appel vectorisé (jours)",
              ns$naissance_imputee_conjoint(nc_assure, nc_ecart, nc_surv), nc_attendu)
verifier_egal("#325 : naissance_imputee_conjoint() : huit cas un par un ; dates en nombres de jours ; assuré et survenance de longueur 1, écarts vectorisés",
              list(vapply(seq_along(nc_ecart), function(i) ns$naissance_imputee_conjoint(nc_assure[i], nc_ecart[i], nc_surv[i]), 0),
                   ns$naissance_imputee_conjoint(as.numeric(nc_assure), nc_ecart, as.numeric(nc_surv)),
                   ns$naissance_imputee_conjoint(D("1980-02-29"), c(3L, 4L, -4L, -3L), D("2024-05-05"))),
              list(nc_attendu, nc_attendu, nc_attendu[3:6]))

section("engagement : P1 et P2, cas R1 à R7 (critère 3.6), recoupement (3.13), plan mixte (3.12)")

r1 <- eng(b2_base_capital(), p)
verifier_egal("R1 : capital fixé 100 000, capital_dossier, simple : 103 936 (facteur 1,03936)", r1$cellules$montant, 103936,
              tolerance = TOL)
verifier_egal("R1 : cellule, dossier et échéancier aux formes de l'ADR 0010, point 6 (annoté) ; statut exact ; flux daté du lendemain de l'arrêté",
              list(names(r1$cellules), names(r1$dossiers), names(r1$echeanciers), r1$cellules$statut_calcul,
                   r1$cellules$statut_methode, r1$dossiers$statut_resultat, r1$dossiers$id_dossier, r1$dossiers$hypotheses_defaut,
                   unique(r1$echeanciers$date), r1$echeanciers$type_flux, r1$cellules$nombre_dossiers, r1$cellules$provision),
              list(ns$COLONNES_CELLULES, ns$COLONNES_DOSSIERS, ns$COLONNES_ECHEANCIERS, "calcule", "recommandee", "exact", "DO1", "",
                   D("2026-01-01"), c("capital_unique", "frais"), 1L, "psap_vie"))
verifier_egal("R2 : idem, prorata compose : 103 924,6496265443", eng(b2_base_capital(), p_compose)$cellules$montant,
              103924.6496265443, tolerance = TOL)
verifier_egal("R3 : paiement partiel de 40 000 le 2025-03-01 (305 jours de revalorisation) : 63 133,8082191781",
              eng(b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 40000)), p)$cellules$montant,
              63133.8082191781, tolerance = TOL)
# R3b (erratum v1.0.11) : capital payé en totalité au nominal le 2025-03-01, clôture regle
# d'effet 2025-03-01 saisie après l'arrêté (2026-01-05) : solde = revalorisation non payée,
# revalorisée jusqu'à l'arrêté, 103 936 - 100 000 x (1 + 0,024 x 305 / 365) = 140 928 / 73 ;
# témoin : clôture saisie le 2025-03-05, dossier clos, P1 nul, aucun dossier
base_r3b <- function(saisie_cloture) {
  b <- b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 100000))
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = "DO1",
                                             type_evenement = "cloture_dossier", date_effet = D("2025-03-01"),
                                             date_saisie = saisie_cloture, motif = "regle"))
  b
}
r3b <- eng(base_r3b(D("2026-01-05")), p)
etat_r3b <- ns$etats_a_date(b2_vue(base_r3b(D("2026-01-05")), A), "deces", "engagement")
verifier_egal("R3b : payé au nominal, clôture saisie après l'arrêté : 1 930,5205479452054 (140 928 / 73), DO1, exact, capital_du",
              list(r3b$cellules$montant, r3b$dossiers$id_dossier, r3b$dossiers$statut_resultat,
                   etat_r3b$etat_dossier[etat_r3b$id_dossier == "DO1"]),
              list(1930.5205479452054, "DO1", "exact", "capital_du"), tolerance = TOL)
r3b_t <- eng(base_r3b(D("2025-03-05")), p)
verifier_egal("R3b, témoin : clôture saisie le 2025-03-05 : P1 nul, aucun dossier",
              list(r3b_t$cellules$montant, nrow(r3b_t$dossiers)), list(0, 0L))
r4 <- eng(non_reclame, p_depot(), P2)
verifier_egal("R4 : P2 (bénéficiaire non identifié), capital_revalorise_reglement, taux_futur 0,024, H = 2034-09-01 : 127 666,8365965362 ; écart à R1 : 23 730,8365965363 ; jugement_expert ; flux daté de H",
              list(r4$cellules$montant, r4$cellules$montant - r1$cellules$montant, r4$dossiers$statut_resultat,
                   unique(r4$echeanciers$date), r4$cellules$statut_methode),
              list(127666.8365965362, 23730.8365965363, "jugement_expert", D("2034-09-01"), "alternative"), tolerance = TOL)
verifier_egal("R4b : R4 avec taux_par_annee 2026 = 0,03 (N+1 déclarée) : 128 414,8844672191",
              eng(non_reclame, modifier(p_depot(), c("revalorisation", "capital_deces", "taux_par_annee"),
                                        c(`2024` = 0.03, `2025` = 0.024, `2026` = 0.03)), P2)$cellules$montant,
              128414.8844672191, tolerance = TOL)
r6 <- eng(b2_base_capital(), modifier(p_reglement(), c("revalorisation", "capital_deces", "taux_par_annee"),
                                      c(`2024` = 0.03, `2025` = 0.024, `2026` = 0.024)))
verifier_egal("R6 : R1 en capital_dossier_reglement, délai 30 jours, taux 2026 = 0,024 : 104 141,0244383562 ; flux daté de A + 30",
              list(r6$cellules$montant, unique(r6$echeanciers$date), r6$dossiers$statut_resultat),
              list(104141.0244383562, D("2026-01-30"), "jugement_expert"), tolerance = TOL)
r7 <- eng(non_reclame, p_depot(p_compose), P2)
e7 <- r7$echeanciers
v7 <- ns$valeur_actuelle_probable(e7[, c("cle", "date", "etat", "type_flux", "flux", "probabilite")],
                                  list(type = "taux", taux = 0.024, origine = A), p$conventions)
r2 <- eng(b2_base_capital(), p_compose)
verifier_egal("R7 : R2 en capital_revalorise_reglement (compose, sans année postérieure à 2025) : 127 644,9602960881 ; durée de A à H : 8,668493150684931 ans",
              list(r7$cellules$montant, ns$duree_annees(A, D("2034-09-01"), p$conventions)),
              list(127644.9602960881, 8.668493150684931), tolerance = TOL)
verifier("(3.13) recoupement exact (I1) : R7 actualisé de A à H au taux taux_futur par valeur_actuelle_probable() redonne R2 (écart < 1e-9 en valeur absolue)",
         abs(v7$valeurs$valeur_actuelle - r2$cellules$montant) < 1e-9 &&
           abs(v7$valeurs$valeur_actuelle - 103924.6496265443) < 1e-9)
p5 <- modifier(p, c("frais", "deces", P1, "comptes_sociaux", "taux_chargement_psap"), 0.01)
p5$postes$deces$sinistres_declares_non_regles$parametres$structure_familiale <- list(taux_conjoint = 0.6, nombre_enfants = 1.2)
r5a <- eng(b2_base_capital(capital = NA), p5)
r5b <- eng(b2_base_capital(capital = NA, instruction = D(NA)), p5)
verifier_egal("R5 (a) : capital non fixé, instruit, conjoint vivant et enfants de 10 et 27 ans : capital 82 500, provision avant revalorisation 83 325 (frais 1 %), facteur de R1 ; statut exact",
              list(r5a$cellules$montant, r5a$cellules$montant / 1.03936, r5a$dossiers$statut_resultat,
                   r5a$echeanciers$flux[r5a$echeanciers$type_flux == "capital_unique"] / 1.03936),
              list(83325 * 1.03936, 83325, "exact", 82500), tolerance = TOL)
verifier_egal("R5 (b) : non instruit, famille connue (conjoint, un enfant compté) : capital 82 500 et provision de R5 (a) (#447) ; statut jugement_expert",
              list(r5b$cellules$montant, r5b$cellules$montant / 1.03936, r5b$dossiers$statut_resultat, r5b$cellules$statut_resultat),
              list(83325 * 1.03936, 83325, "jugement_expert", "jugement_expert"), tolerance = TOL)
verifier_egal("facteur d'issue : dossier ouvert de sinistre deces, taux_sans_suite 0,1 : probabilité 0,9, jugement_expert",
              { r <- eng(b2_base_capital(capital = NA), modifier(p, c("postes", "deces", P1, "parametres", "taux_sans_suite"), 0.1))
                list(unique(r$echeanciers$probabilite), r$cellules$montant, r$dossiers$statut_resultat) },
              list(0.9, 0.9 * (60000 + 15000 + 7500) * 1.03936, "jugement_expert"), tolerance = TOL)

# partition P1 / P2 et population
verifier_egal("partition : le dossier de P2 (bénéficiaire non identifié) n'est pas dans P1 ; sans critère rempli, P2 vide (montant 0, aucun dossier)",
              list(eng(non_reclame, p)$cellules$montant, eng(non_reclame, p)$cellules$nombre_dossiers,
                   eng(b2_base_capital(), p, P2)$cellules$montant, nrow(eng(b2_base_capital(), p, P2)$dossiers)),
              list(0, 0L, 0, 0L))
p_sans_ev <- p
p_sans_ev$postes$deces$capitaux_non_reclames$parametres$critere <- "sans_evenement"
p_sans_ev$postes$deces$capitaux_non_reclames$parametres$mois_sans_evenement <- 12L
p_sans_ev_court <- p_sans_ev
p_sans_ev_court$postes$deces$capitaux_non_reclames$parametres$mois_sans_evenement <- 18L
verifier_egal("critère sans_evenement : aucun événement ni ouverture depuis 12 mois (dernier événement le 2024-09-15) : P2",
              eng(b2_base_capital(), p_sans_ev, P2)$cellules$montant, 103936, tolerance = TOL)
verifier_egal("critère sans_evenement : 18 mois (seuil 2024-06-30) : P1, P2 vide, montant 0 exact",
              eng(b2_base_capital(), p_sans_ev_court, P2)$cellules$montant, 0)
verifier_egal("solde nul (capital entièrement payé le 2024-10-01) : aucun dossier, provision nulle",
              { r2 <- eng(b2_base_capital(paiements = data.frame(date = D("2025-12-31"), montant = 103936)), p)
                list(nrow(r2$dossiers), r2$cellules$montant) },
              list(0L, 0))
clos <- b2_base_capital()
clos$evenements <- rbind(clos$evenements, b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = "DO1",
                                                 type_evenement = "cloture_dossier", date_effet = D("2025-03-01"),
                                                 date_saisie = D("2025-03-02"), motif = "regle"))
verifier_egal("dossier clos à l'arrêté : hors de P1 et de P2",
              list(eng(clos, p)$cellules$montant, eng(clos, p, P2)$cellules$montant), list(0, 0))

# indicateurs
verifier_egal("indicateurs R132_3_1 : une ligne par année de taux_par_annee employée (2024, 2025 ; 2026 en N+1 sous R6)",
              list(r1$indicateurs$detail, r6$indicateurs$detail[r6$indicateurs$regle == "R132_3_1"], names(r1$indicateurs)),
              list(c("annee=2024;minimum;serie_incomplete", "annee=2025;minimum"),
                   c("annee=2024;minimum;serie_incomplete", "annee=2025;minimum", "annee=2026;minimum"),
                   c("regle", "poste", "garantie", "valeur_regle", "valeur_retenue", "depassement", "detail")))
verifier_egal("(3.12) plan mixte (capital_dossier sur P1, capital_revalorise_reglement sur P2, et l'inverse) : calcul effectué, une ligne methode_revalorisation_mixte (appel de P1) ; plan homogène : aucune",
              list({ r <- eng(b2_base_capital(), p_depot()); c(r$cellules$statut_calcul, r$indicateurs$detail[r$indicateurs$regle == "methode_revalorisation_mixte"]) },
                   { r <- eng(b2_base_capital(), p_reglement()); r$indicateurs$detail[r$indicateurs$regle == "methode_revalorisation_mixte"] },
                   sum(r1$indicateurs$regle == "methode_revalorisation_mixte"),
                   sum(eng(non_reclame, p_depot(p_reglement()), P2)$indicateurs$regle == "methode_revalorisation_mixte"),
                   eng(non_reclame, p_depot(), P2)$indicateurs$regle),
              list(c("calcule", "sinistres_declares_non_regles=capital_dossier;capitaux_non_reclames=capital_revalorise_reglement;tardifs=cout_moyen_capital"),
                   "sinistres_declares_non_regles=capital_dossier_reglement;capitaux_non_reclames=capital_revalorise;tardifs=cout_moyen_capital",
                   0L, 0L, rep("R132_3_1", 3L)))
# M982 (Q-154 (a)) : indicateur étendu à la composante cout_moyen des tardifs ; une seule ligne
# dès que P1, P2 et tardifs/cout_moyen mêlent l'horizon arrete et un autre ; « ;tardifs=<méthode> »
# seulement si la composante est déclarée. Valeurs en dur ; à d19492a, la composante n'est pas
# lue : les cas (b) et (c) ne rendent aucune ligne, (e) rend la chaîne à deux postes.
mixte <- function(m1, m2, m3) {
  q <- list(postes = list(deces = list(sinistres_declares_non_regles = list(methode = m1), capitaux_non_reclames = list(methode = m2))))
  if (!is.null(m3)) q$postes$deces$tardifs <- list(cout_moyen = list(methode = m3))
  x <- ns$.indicateur_mixte(q, "deces")
  if (nrow(x) == 0L) "aucune" else paste(x$regle, x$poste, x$detail)
}
verifier_egal("M982 : indicateur de plan mixte à trois postes : (a) trois horizons arrete : aucune ligne ; (b) P1 et P2 arrete, tardifs règlement : une ligne ; (c) P1 règlement, P2 dépôt, tardifs arrete : une ligne ; (d) trois horizons autres qu'arrete : aucune ; (e) tardifs non déclaré, P1 et P2 mêlés : chaîne à deux postes inchangée",
              list(mixte("capital_dossier", "capital_revalorise", "cout_moyen_capital"),
                   mixte("capital_dossier", "capital_revalorise", "cout_moyen_capital_reglement"),
                   mixte("capital_dossier_reglement", "capital_revalorise_reglement", "cout_moyen_capital"),
                   mixte("capital_dossier_reglement", "capital_revalorise_reglement", "cout_moyen_capital_reglement"),
                   mixte("capital_dossier", "capital_revalorise_reglement", NULL)),
              list("aucune",
                   "methode_revalorisation_mixte ensemble sinistres_declares_non_regles=capital_dossier;capitaux_non_reclames=capital_revalorise;tardifs=cout_moyen_capital_reglement",
                   "methode_revalorisation_mixte ensemble sinistres_declares_non_regles=capital_dossier_reglement;capitaux_non_reclames=capital_revalorise_reglement;tardifs=cout_moyen_capital",
                   "aucune",
                   "methode_revalorisation_mixte ensemble sinistres_declares_non_regles=capital_dossier;capitaux_non_reclames=capital_revalorise_reglement"))
verifier_egal("capital_revalorise_reglement : décès antérieur au 1er janvier 2015, horizon A + duree_sans_depot_annees (5 ans : 2030-12-31) ; horizon de dépôt échu à l'arrêté (décès le 2015-01-01, connu le 2015-01-02 : H = 2025-01-02) : facteur 1, flux au lendemain de l'arrêté, ligne depot_cdc_echu",
              { b <- non_reclame; b$sinistres$date_survenance <- D("2014-06-01")
                b$sinistres$date_declaration <- D("2014-07-01")
                pp <- modifier(p_depot(), c("revalorisation", "capital_deces", "taux_par_annee"),
                               stats::setNames(rep(0.01, 12L), 2014:2025))
                r <- eng(b, pp, P2)
                b2 <- non_reclame; b2$sinistres$date_declaration <- D("2015-01-02"); b2$sinistres$date_survenance <- D("2015-01-01")
                pp2 <- modifier(p_depot(), c("revalorisation", "capital_deces", "taux_par_annee"),
                                stats::setNames(rep(0.01, 11L), 2015:2025))
                r2 <- eng(b2, pp2, P2)
                list(unique(r$echeanciers$date), r$indicateurs$regle, unique(r2$echeanciers$date),
                     r2$indicateurs$detail[r2$indicateurs$regle == "depot_cdc_echu"], r2$cellules$montant) },
              list(D("2030-12-31"), rep("R132_3_1", 13L), D("2026-01-01"), "id_dossier=DO1;facteur_horizon=1",
                   100000 * (1 + 0.01 * 364 / 365) * 1.01^10), tolerance = TOL)

# ligne R132_3_1 de l'année N+1 employée au taux_futur, et date à laquelle le minimum est connu (spécification de B6r,
# § 4 ; #440). Minimum 2026 de la série tme_fictive_b2 : 0,024 (X1 de tests/unitaires/tables.R).
lignes_440 <- function(...) {
  x <- eng(...)$indicateurs
  x <- x[x$regle == "R132_3_1", c("valeur_regle", "valeur_retenue", "depassement", "detail")]
  rownames(x) <- NULL
  x
}
ligne_440 <- function(x, annee) as.list(x[startsWith(x$detail, paste0("annee=", annee, ";")), ])
taux_440 <- function(plan, ...) modifier(plan, c("revalorisation", "capital_deces", "taux_par_annee"), c(`2024` = 0.03, `2025` = 0.024, ...))
futur_440 <- function(plan, taux) modifier(plan, c("revalorisation", "capital_deces", "taux_futur"), taux)
attendu_440 <- function(minimum, taux, depassement, detail) list(valeur_regle = minimum, valeur_retenue = taux, depassement = depassement, detail = detail)
verifier_egal("#440 : année N+1 employée au taux_futur (règlement à 30 jours) : ligne 2026, minimum 0,024 ; taux_futur 0,024 : FALSE ; 0,02 : TRUE",
              list(ligne_440(lignes_440(b2_base_capital(), p_reglement()), 2026),
                   ligne_440(lignes_440(b2_base_capital(), futur_440(p_reglement(), 0.02)), 2026)),
              list(attendu_440(0.024, 0.024, FALSE, "annee=2026;minimum"), attendu_440(0.024, 0.02, TRUE, "annee=2026;minimum")))
verifier("#440 : 2026 déclarée ou au taux_futur, même taux : mêmes lignes, à l'arrêté du 2025-12-31 et à celui du 2025-10-31",
         identical(lignes_440(b2_base_capital(), taux_440(p_reglement(), `2026` = 0.024)), lignes_440(b2_base_capital(), p_reglement())) &&
           identical(lignes_440(b2_base_capital(), taux_440(p_reglement(delai = 90L), `2026` = 0.024), arrete = D("2025-10-31")),
                     lignes_440(b2_base_capital(), p_reglement(delai = 90L), arrete = D("2025-10-31"))))
verifier_egal("#440 : règlement à 90 jours, arrêté au 2025-10-31 : minimum 2026 inconnu, ligne gardée ; au 2025-11-01 : 0,024",
              lapply(c("2025-10-31", "2025-11-01"), function(a) ligne_440(lignes_440(b2_base_capital(), p_reglement(delai = 90L), arrete = D(a)), 2026)),
              list(attendu_440(NA_real_, 0.024, NA, "annee=2026;minimum;minimum_inconnu_a_l_arrete"), attendu_440(0.024, 0.024, FALSE, "annee=2026;minimum")))
verifier_egal("#440 : dépôt à dix ans : 2024 à 2026, aucune ligne 2027 au taux_futur ; 2026 et 2027 déclarées : ligne 2027, minimum inconnu, aucune ligne 2028",
              list(lignes_440(non_reclame, p_depot(), P2)$detail, lignes_440(non_reclame, taux_440(p_depot(), `2026` = 0.024, `2027` = 0.024), P2)$detail),
              list(c("annee=2024;minimum;serie_incomplete", "annee=2025;minimum", "annee=2026;minimum"),
                   c("annee=2024;minimum;serie_incomplete", "annee=2025;minimum", "annee=2026;minimum", "annee=2027;minimum;minimum_inconnu_a_l_arrete")))
verifier_egal("#440 : N+1 non employée : aucune ligne 2026, taux_futur déclaré : méthodes à l'arrêté (P1, P2) ; règlement à 30 jours au 2025-06-30",
              list(lignes_440(b2_base_capital(), futur_440(p, 0.024))$detail, lignes_440(non_reclame, futur_440(p, 0.024), P2)$detail,
                   lignes_440(b2_base_capital(), p_reglement(), arrete = D("2025-06-30"))$detail),
              rep(list(c("annee=2024;minimum;serie_incomplete", "annee=2025;minimum")), 3L))

section("engagement : arrêts de poste, invariant (3.9), refus (3.14)")

verifier_egal("affiliation_non_determinee : capital non fixé sans affiliation qui couvre la survenance : poste arrêté, premier dossier en cause",
              { b <- b2_base_capital(capital = NA); b$affiliations$date_debut <- D("2024-08-01")
                r <- eng(b, p); list(r$cellules$statut_calcul, r$cellules$motif_arret, is.na(r$cellules$montant),
                                     attr(r$cellules, "identifiant_arret"), nrow(r$dossiers)) },
              list("arrete", "affiliation_non_determinee", TRUE, "DO1", 0L))
# montant de PR1 (paiement de DO1) manquant : refus de portée ligne (#72) ; DO1, de P1, lit la
# ligne : P1 arrêté du motif du refus ; P2 calculé (avant #72 : P1 et P2 arrêtés)
verifier_egal("arrêt lu sur le bilan : prestations.montant de PR1 refusé (portée ligne, #72) : P1, dont DO1 lit la ligne, arrêté du motif du refus ; P2 calculé",
              { b <- b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 40000))
                b$prestations$montant <- NA_real_
                list(eng(b, p)$cellules$motif_arret, eng(b, p, P2)$cellules$motif_arret) },
              list("manquant_obligatoire", NA_character_))
# (3.9) invariant : aucun dossier valorisé n'a instruit = NA ; une instruction illisible par sa
# forme (partie NA) arrête P1 et P2 (refus de portée colonne de sinistres.date_instruction)
illisible <- b2_base_capital(capital = NA)
illisible$sinistres$date_instruction <- "2024/09/10"
verifier_egal("(3.9) instruction illisible par sa forme : instruit = NA, P1 arrêté (type_incompatible) ; sur les cas R1 à R5, aucun dossier valorisé à instruction inconnue",
              list(ns$etats_a_date(b2_vue(illisible, A), "deces", "engagement")$instruit, eng(illisible, p5)$cellules$motif_arret,
                   all(vapply(list(b2_base_capital(), b2_base_capital(capital = NA), b2_base_capital(capital = NA, instruction = D(NA))),
                              function(b) { v <- b2_vue(b, A); r <- ns$calculer_engagement(v, p5, tb, cat_g, "deces", P1)
                                            e <- ns$etats_a_date(v, "deces", "engagement")
                                            !anyNA(e$instruit[e$id_dossier %in% r$dossiers$id_dossier]) }, NA))),
              list(NA, "type_incompatible", TRUE))
verifier_egal("(3.14) refus : année de l'arrêté absente de taux_par_annee (plan_incomplet, nomme l'année et le premier dossier) ; méthode « règlement » sans taux_futur ; capital_dossier_reglement sans delai_reglement_jours ; capital_revalorise_reglement sans duree_sans_depot_annees (valider_plan)",
              list(tryCatch({ eng(b2_base_capital(), modifier(p, c("revalorisation", "capital_deces", "taux_par_annee"), c(`2024` = 0.03)))
                              "aucun" }, refus_provie = function(e) c(e$motif, grepl("2025", e$message) && grepl("DO1", e$message))),
                   motif_de(valider_plan(modifier(p_reglement(), c("revalorisation", "capital_deces", "taux_futur"), NULL))),
                   motif_de(valider_plan(modifier(p_reglement(), c("postes", "deces", P1, "parametres", "delai_reglement_jours"), NULL))),
                   motif_de(valider_plan(modifier(p_depot(), c("revalorisation", "capital_deces", "duree_sans_depot_annees"), NULL)))),
              list(c("plan_incomplet", "TRUE"), "plan_incomplet", "plan_incomplet", "plan_incomplet"))
verifier_egal("calculer_engagement() : poste hors de la famille ou autre garantie : erreur de programmation",
              tryCatch({ ns$calculer_engagement(b2_vue(b2_base_capital(), A), p, tb, cat_g, "deces",
                                                "provision_mathematique_temporaire_deces"); "aucune" },
                       error = function(e) grepl("erreur interne", conditionMessage(e))), TRUE)
verifier("plan minimal de B2 valide (§ 7.5)", inherits(valider_plan(p), "plan_calcul"))

section("engagement : partie de ligne (erratum v1.0.5, § 6.2), réouverture (Q-a), exclusions, cas limites")

# Constat 2 de l'audit léger : affiliation AF1 terminée le 2024-03-31 (avant la survenance) ;
# fin saisie après l'extraction (D02c, motif R) : la partie de fin est inconnue, date_fin
# masquée ; une colonne de la partie vaut pour toute la partie (§ 6.2 (ii) et (iii)) : P1 et
# P2 arrêtés (D02c), postes_arretes porté par la ligne (affiliations, date_saisie_fin, D02c)
af_fin <- function(saisie_fin) {
  b <- b2_base_capital(capital = NA)
  b$affiliations <- b2_tab("affiliations", id_affiliation = "AF1", id_assure = "AS1", id_contrat = "CT1", college = "ensemble",
                           type_affiliation = "cotisant", date_debut = D("2020-01-01"), date_fin = D("2024-03-31"),
                           motif_fin = "autre", date_saisie_fin = D(saisie_fin), date_saisie = D("2020-01-05"),
                           salaire_reference = 30000)
  b
}
v_d02c <- b2_vue(af_fin("2027-01-01"), A)
pa_d02c <- ns$postes_a_arreter(cat_g, v_d02c$bilan, p$postes, ns$parties_ligne())$refus_tables
verifier_egal("partie de ligne : date_saisie_fin d'affiliation refusée (D02c) : P1 et P2 arrêtés (D02c), postes_arretes sur la ligne affiliations date_saisie_fin D02c (et tardifs, composante cout_moyen lectrice de la partie de fin des affiliations, #259 ; et maintien_garantie_deces, #414) ; témoin (fin saisie le 2024-04-10) : affiliation_non_determinee, inchangé",
              list(ns$calculer_engagement(v_d02c, p, tb, cat_g, "deces", P1)$cellules$motif_arret,
                   ns$calculer_engagement(v_d02c, p, tb, cat_g, "deces", P2)$cellules$motif_arret,
                   pa_d02c$postes_arretes[pa_d02c$table == "affiliations" & pa_d02c$colonne %in% "date_saisie_fin" &
                                            pa_d02c$motif == "D02c"],
                   eng(af_fin("2024-04-10"), p)$cellules$motif_arret),
              list("D02c", "D02c", "deces/capitaux_non_reclames;deces/maintien_garantie_deces;deces/sinistres_declares_non_regles;deces/tardifs",
                   "affiliation_non_determinee"))
# Q-a (erratum v1.0.5, § 4.2) : ouvert -> clos -> fixation 100 000 -> réouverture : capital_du
b_qa <- b2_base_capital(capital = NA)
b_qa$evenements <- b2_tab("evenements", id_evenement = c("EV1", "EV2", "EV3"), id_sinistre = "SI1", id_dossier = "DO1",
                          type_evenement = c("cloture_dossier", "fixation_capital", "reouverture_dossier"),
                          date_effet = D(c("2024-10-01", "2024-11-01", "2024-12-01")),
                          date_saisie = D(c("2024-10-01", "2024-11-01", "2024-12-01")),
                          montant = c(NA, 100000, NA), motif = c("sans_suite", NA, NA))
verifier_egal("Q-a : ouvert -> clos -> fixation 100 000 -> réouverture : capital_du, 100 000, à la date de la réouverture ; P1 = 103 936 (R1)",
              { e <- ns$etats_a_date(b2_vue(b_qa, A), "deces", "engagement")
                list(e$etat_dossier, e$montant_en_vigueur, e$date_etat_dossier, eng(b_qa, p)$cellules$montant) },
              list("capital_du", 100000, D("2024-12-01"), 103936), tolerance = TOL)
# affiliation exclue pour la famille engagement (D03c, salaire manquant, exclusion déclarée) :
# elle ne couvre rien, affiliation_non_determinee ; sans exclusion ni hypothèse :
# assiette_non_determinee (arrêt réel, non une garde, erratum v1.0.21 ; lecture de D03c sous H :
# critère (4.9), #75)
b_d03c <- b2_base_capital(capital = NA)
b_d03c$affiliations$salaire_reference <- NA_real_
excl_d03c <- list(exclusions = data.frame(motif = "D03c", famille = ns$FAMILLES_CALCUL,
                                          action = ifelse(ns$FAMILLES_CALCUL == "engagement", "exclure", "conserver"),
                                          stringsAsFactors = FALSE))
verifier_egal("affiliation exclue pour engagement (D03c, exclure) : affiliation_non_determinee ; non exclue (D03c, conserver partout) : assiette_non_determinee",
              list(eng(b_d03c, p, declarations = excl_d03c)$cellules$motif_arret,
                   eng(b_d03c, p, declarations = list(exclusions = transform(excl_d03c$exclusions, action = "conserver")))$cellules$motif_arret),
              list("affiliation_non_determinee", "assiette_non_determinee"))
# cas limites (mutants survivants de l'audit léger)
verifier_egal("majoration enfant : enfant de 26 ans exactement à la survenance (né le 1998-07-01), limite 26 : non compté (âge < limite) ; conjoint décédé le jour de la survenance : non compté (vivant : décès postérieur)",
              { b <- b2_base_capital(capital = NA); b$famille$date_naissance[3L] <- D("1998-07-01")
                b2 <- b2_base_capital(capital = NA); b2$famille$date_deces[1L] <- D("2024-07-01")
                c(eng(b, p)$echeanciers$flux[1L], eng(b2, p)$echeanciers$flux[1L]) / 1.03936 },
              c(60000 + 15000 + 7500, 60000 + 7500), tolerance = TOL)
verifier_egal("critère sans_evenement : événement daté du seuil (A - 12 mois = 2024-12-31) : non récent (date d'effet postérieure au seuil exigée), P2",
              (m_seuil <- { b <- b2_base_capital()
                            b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = "DO1",
                                                                       type_evenement = "demande_mise_a_jour", date_effet = D("2024-12-31"),
                                                                       date_saisie = D("2024-12-31")))
                            c(eng(b, p_sans_ev, P2)$cellules$montant,
                              eng(b2_base_capital(capital = NA), p_sans_ev_court, P2)$cellules$montant) })[1L], 103936, tolerance = TOL)
verifier_egal("critère sans_evenement : dossier ouvert après le seuil (18 mois : 2024-06-30) sans événement : l'ouverture compte comme événement, hors de P2 (P2 vide, montant 0 exact)",
              m_seuil[2L], 0)
verifier_egal("facteur d'issue : dossier ouvert de sinistre iad, probabilite_reconnaissance_iad 0,5 : probabilité 0,5, jugement_expert",
              { b <- b2_base_capital(capital = NA); b$sinistres$nature_sinistre <- "iad"; b$garanties_souscrites$option_iad <- TRUE
                iad <- c("parametres", "probabilite_reconnaissance_iad")
                # même valeur aux deux postes (#434)
                r <- eng(b, modifier(modifier(p, c("postes", "deces", P1, iad), 0.5), c("postes", "deces", P2, iad), 0.5))
                list(unique(r$echeanciers$probabilite), r$dossiers$statut_resultat, r$cellules$statut_calcul) },
              list(0.5, "jugement_expert", "calcule"))

# performance (sans horloge) : travail de .reconstituer_capital, n dossiers ouverts chacun son
# assuré et son affiliation, plus 4n affiliations d'autres assurés de fin saisie non
# déterminée (D03g, ligne de visibilité non déterminée) ; de 500 à 2 000 dossiers : linéaire,
# environ 4 ; produit dossiers x affiliations (boucle par dossier) : 16. Borne 8.
base_perf <- function(n) {
  b <- b2_base_capital(capital = NA)
  ids <- sprintf("%05d", seq_len(n))
  idm <- sprintf("X%05d", seq_len(4L * n))
  b$assures <- b2_tab("assures", id_assure = c(paste0("AS", ids), paste0("AS", idm)), sexe = "M", date_naissance = D("1980-01-01"))
  b$affiliations <- b2_tab("affiliations", id_affiliation = c(paste0("AF", ids), paste0("AF", idm)),
                           id_assure = c(paste0("AS", ids), paste0("AS", idm)), id_contrat = "CT1", college = "ensemble",
                           type_affiliation = "cotisant", date_debut = D("2020-01-01"),
                           date_fin = D(c(rep(NA, n), rep("2023-12-31", 4L * n))), motif_fin = c(rep(NA, n), rep("autre", 4L * n)),
                           date_saisie = D("2020-01-05"), salaire_reference = 30000)
  b$sinistres <- b2_tab("sinistres", id_sinistre = paste0("SI", ids), id_assure = paste0("AS", ids), nature_sinistre = "deces",
                        date_survenance = D("2024-07-01"), date_declaration = D("2024-09-01"), date_instruction = D("2024-09-10"),
                        canal_declaration = "beneficiaire", gestionnaire = "interne", date_saisie = D("2024-09-02"))
  b$dossiers <- b2_tab("dossiers", id_dossier = paste0("DO", ids), id_sinistre = paste0("SI", ids), id_garantie_souscrite = "GS1",
                       date_ouverture = D("2024-09-03"))
  b$famille <- b2_tab("famille", id_membre = paste0("ME", ids), id_assure = paste0("AS", ids), lien = "conjoint", sexe = "F",
                      date_naissance = D("1982-05-01"), id_sinistre = paste0("SI", ids), date_saisie = D("2024-09-10"))
  b$beneficiaires <- b2_tab("beneficiaires", id_beneficiaire = paste0("BE", ids), id_dossier = paste0("DO", ids),
                            id_membre = paste0("ME", ids), qualite = "conjoint_survivant", part = 1, date_saisie = D("2024-09-10"))
  b$evenements <- b2_tab("evenements")
  b
}
OPS_REC <- c("which", "match", "split", "unique", "order", "rep", "c", "==", "!=", "<=", ">=", "<", ">", "&", "|", "!",
             "is.na", "%in%", "paste", "tabulate", "unlist", "vapply", "lapply")
travail_rec <- function(n) {
  v <- b2_vue(base_perf(n), A)
  e <- ns$etats_a_date(v, "deces", "engagement")
  travail_de(ns$.reconstituer_capital, v, e, p$postes$deces[[P1]]$parametres, p$conventions, P1, ops = OPS_REC,
             sous = fonctions_de(ns))
}
nd_perf <- nrow(b2_vue(base_perf(500L), A)$bilan$vue$visibilite_non_determinee)
verifier("performance : travail de .reconstituer_capital de 500 à 2 000 dossiers ouverts (avec 4n affiliations de fin non déterminée, D03g) multiplié par moins de 8 (jointure : 4 ; boucle par dossier : 16)",
         nd_perf >= 1L && travail_rec(2000L) / travail_rec(500L) < 8)

section("engagement : famille d'âge inconnu ou exclue (erratum v1.0.6, § 5.3, § 6.2), bornes des affiliations, #76")

# Base R5 (a) : capital non fixé, instruit, conjoint ME1 vivant, enfants ME2 (10 ans) et ME3
# (27 ans), frais nuls ; capital 82 500 x 1,03936 = 85 747,20, instruit ou non (#447) ;
# non instruit, un conjoint et aucun enfant compté (moyenne du plan, 1,2) : 84 000 x 1,03936 = 87 306,24.
pB <- modifier(p, c("postes", "deces", P1, "parametres", "structure_familiale"), list(taux_conjoint = 0.6, nombre_enfants = 1.2))
F3 <- c("engagement", "risque_en_cours", "regle_comptable")   # D03a : signalement pour triangle (dictionnaire, § 9)
excl_fam <- function(motif, exclure, familles = ns$FAMILLES_CALCUL) {
  list(exclusions = data.frame(motif = motif, famille = familles, action = ifelse(familles %in% exclure, "exclure", "conserver"),
                               stringsAsFactors = FALSE))
}
cel <- function(r) list(r$cellules$montant, r$cellules$nombre_dossiers, r$cellules$statut_resultat, r$cellules$motif_arret,
                        attr(r$cellules, "identifiant_arret"))
arret_fam <- list(NA_real_, NA_integer_, NA_character_, "famille_non_determinee", "DO1")
calcule <- function(montant, statut) list(montant, 1L, statut, NA_character_, NULL)
me2_sans_date <- local({ b <- b2_base_capital(capital = NA); b$famille$date_naissance[2L] <- NA; b })
verifier_egal("famille_non_determinee (arrêt, DO1) : (1) ME2 sans date, D03a conserver ; (2) D03a exclure ; (4) sans déclaration de D03a (D03a dans declarations_requises) ; (11) ME3 (27 ans) seul d'âge inconnu",
              list(cel(eng(me2_sans_date, pB, declarations = excl_fam("D03a", character(0), F3))),
                   cel(eng(me2_sans_date, pB, declarations = excl_fam("D03a", "engagement", F3))),
                   cel(eng(me2_sans_date, pB)),
                   "D03a" %in% b2_vue(me2_sans_date, A)$bilan$declarations_requises$motif,
                   cel(eng(local({ b <- b2_base_capital(capital = NA); b$famille$date_naissance[3L] <- NA; b }), pB,
                           declarations = excl_fam("D03a", character(0), F3)))),
              list(arret_fam, arret_fam, arret_fam, TRUE, arret_fam))
# enfant né après la survenance (2024-07-01) et enregistré comme né : compté comme à naître (M1422, #435)
me2_posthume <- function(naissance = "2024-08-01", deces = NA) {
  b <- b2_base_capital(capital = NA)
  b$famille$date_naissance[2L] <- D(naissance)
  b$famille$date_deces[2L] <- D(deces)
  b
}
verifier_egal("#435 (DO1) : ME2 né le 2024-08-01, après la survenance : (3) 85 747,20 exact, même sous D02a exclure pour engagement, qui ne vise pas la famille (M662) ; même décédé le 2024-08-03 ; né le 2025-10-01, sans borne de délai",
              list(cel(eng(me2_posthume(), pB)), cel(eng(me2_posthume(), pB, declarations = excl_fam("D02a", "engagement"))),
                   cel(eng(me2_posthume(deces = "2024-08-03"), pB)), cel(eng(me2_posthume("2025-10-01"), pB))),
              rep(list(calcule(85747.2, "exact")), 4L), tolerance = TOL)
verifier_egal("#435 : ME2 né le 2024-08-01, décès antérieur à sa naissance (2024-07-11) : dates incohérentes, famille non déterminée ; handicape, compté par sa situation ; décédé le jour de sa naissance, compté ; décédé le jour de la survenance, non compté",
              list(cel(eng(me2_posthume(deces = "2024-07-11"), pB)),
                   cel(eng(local({ b <- me2_posthume(deces = "2024-07-11"); b$famille$situation[2L] <- "handicape"; b }), pB)),
                   cel(eng(me2_posthume(deces = "2024-08-01"), pB)), cel(eng(me2_posthume(deces = "2024-07-01"), pB))),
              list(arret_fam, calcule(85747.2, "exact"), calcule(85747.2, "exact"), calcule(77952, "exact")), tolerance = TOL)
verifier_egal("famille connue : (5) ME2 sans date, handicape ; (6) ME2 a_naitre sans date ; (7) conjoint sans date de naissance (non lue) : 85 747,20 exact ; (8) non instruit, ME2 sans date : conjoint connu, 1,2 enfant du plan, 87 306,24 jugement_expert (#447) ; (9) capital fixé (R1), ME2 sans date : 103 936 exact",
              list(cel(eng(local({ b <- me2_sans_date; b$famille$situation[2L] <- "handicape"; b }), pB,
                           declarations = excl_fam("D03a", character(0), F3))),
                   cel(eng(local({ b <- me2_sans_date; b$famille$situation[2L] <- "a_naitre"; b }), pB,
                           declarations = excl_fam("D03a", character(0), F3))),
                   cel(eng(local({ b <- b2_base_capital(capital = NA); b$famille$date_naissance[1L] <- NA; b }), pB,
                           declarations = excl_fam("D03a", character(0), F3))),
                   cel(eng(local({ b <- me2_sans_date; b$sinistres$date_instruction <- D(NA); b }), pB,
                           declarations = excl_fam("D03a", character(0), F3))),
                   cel(eng(local({ b <- b2_base_capital(); b$famille$date_naissance[2L] <- NA; b }), pB,
                           declarations = excl_fam("D03a", character(0), F3)))),
              list(calcule(85747.2, "exact"), calcule(85747.2, "exact"), calcule(85747.2, "exact"),
                   calcule(87306.24, "jugement_expert"), calcule(103936, "exact")), tolerance = TOL)
verifier_egal("(10) exclusion de ME2 pour triangle seulement (vue$exclu$triangle$famille) : sans effet sur P1, 85 747,20 ; la même pour engagement : arrêt famille_non_determinee",
              lapply(c("triangle", "engagement"), function(f) {
                v <- b2_vue(b2_base_capital(capital = NA), A)
                v$exclu[[f]]$famille[2L] <- TRUE
                cel(ns$calculer_engagement(v, pB, tb, cat_g, "deces", P1))
              }),
              list(calcule(85747.2, "exact"), arret_fam), tolerance = TOL)
# bornes des affiliations (§ 5.3, bornes incluses, dates en fin de journée)
af_borne <- function(fin) {
  b <- b2_base_capital(capital = NA)
  b$affiliations$date_fin <- D(fin)
  b$affiliations$motif_fin <- "autre"
  b$affiliations$date_saisie_fin <- D("2024-07-05")
  b
}
deux_af <- local({
  b <- b2_base_capital(capital = NA)
  b$affiliations <- b2_tab("affiliations", id_affiliation = c("AF1", "AF2"), id_assure = "AS1", id_contrat = "CT1",
                           college = "ensemble", type_affiliation = "cotisant", date_debut = D(c("2020-01-01", "2024-01-01")),
                           date_saisie = D(c("2020-01-05", "2024-01-05")), salaire_reference = c(30000, 40000))
  b
})
af_debut_deces <- local({ b <- b2_base_capital(capital = NA); b$affiliations$date_debut <- D("2024-07-01")
                           b$affiliations$date_saisie <- D("2024-07-01"); b })
verifier_egal("affiliation : fin le jour du décès (2024-07-01, borne incluse) : 85 747,20 exact ; fin la veille : affiliation_non_determinee ; début le jour du décès (borne incluse) : 85 747,20 ; deux affiliations retenues couvrant la survenance : affiliation_non_determinee (DO1)",
              list(cel(eng(af_borne("2024-07-01"), pB)), eng(af_borne("2024-06-30"), pB)$cellules$motif_arret,
                   cel(eng(af_debut_deces, pB)), cel(eng(deux_af, pB))),
              list(calcule(85747.2, "exact"), "affiliation_non_determinee", calcule(85747.2, "exact"),
                   list(NA_real_, NA_integer_, NA_character_, "affiliation_non_determinee", "DO1")), tolerance = TOL)
# (3.15) #76, erratum v1.0.7 (§ 5.3, § 6.2) : un paramètre lu (capital_forfaitaire,
# taux_capital, majoration_conjoint, majoration_enfant) dont une ligne retenue est exclue pour
# engagement n'est pas déterminé : arrêt parametre_non_determine, jamais 0 ni absent. D09 aux
# seuils (présomptif) n'est pas implémenté (CONTROLES_NON_IMPLEMENTES) : l'exclusion est posée
# sur la vue, lignes de `parametres` de b2_base_capital() : 1 taux_capital, 2 age_fin_garantie,
# 3 majoration_conjoint, 4 majoration_enfant (5 capital_forfaitaire, base `forfait`).
excl_par <- function(b, lignes, famille = "engagement", plan = pB, poste = P1) {
  v <- b2_vue(b, A)
  v$exclu[[famille]]$parametres[which(v$retenu$parametres)[lignes]] <- TRUE
  cel(ns$calculer_engagement(v, plan, tb, cat_g, "deces", poste))
}
arret_par <- list(NA_real_, NA_integer_, NA_character_, "parametre_non_determine", "DO1")
r5a <- b2_base_capital(capital = NA)
forfait <- local({ b <- r5a
  b$parametres <- b2_tab("parametres", id_garantie_souscrite = "GS1",
                         parametre = c("taux_capital", "age_fin_garantie", "majoration_conjoint", "majoration_enfant",
                                       "capital_forfaitaire"), valeur = c(2, 67, 0.5, 0.25, 50000))
  b })
verifier_egal("(3.15) ligne de parametres exclue pour engagement : (a) taux_capital, (b) majoration_conjoint, (c) majoration_enfant : arrêt parametre_non_determine (DO1) ; (d) taux_capital exclu pour triangle seulement : 85 747,20 exact ; (e) age_fin_garantie exclu : 85 747,20 exact ; (f) capital fixé (R1), taux_capital exclu : 103 936 exact",
              list(excl_par(r5a, 1L), excl_par(r5a, 3L), excl_par(r5a, 4L), excl_par(r5a, 1L, "triangle"), excl_par(r5a, 2L),
                   excl_par(b2_base_capital(), 1L)),
              list(arret_par, arret_par, arret_par, calcule(85747.2, "exact"), calcule(85747.2, "exact"),
                   calcule(103936, "exact")), tolerance = TOL)
verifier_egal("(3.15) arrêt parametre_non_determine (DO1) : (g) non instruit, majoration_enfant exclue ; (h) sans conjoint (ME1 décédé avant la survenance), majoration_conjoint exclue ; (i) capital_forfaitaire (50 000) exclu (pas de repli sur assiette x taux) ; (j) forfait présent, taux_capital exclu ; (k) P2 (beneficiaire_non_identifie), taux_capital exclu",
              list(excl_par(local({ b <- r5a; b$sinistres$date_instruction <- D(NA); b }), 4L),
                   excl_par(local({ b <- r5a; b$famille$date_deces <- D(c("2020-01-01", NA, NA)); b }), 3L),
                   excl_par(forfait, 5L), excl_par(forfait, 1L),
                   excl_par(b2_base_capital(capital = NA, qualite = "non_identifie"), 1L, plan = p, poste = P2)),
              rep(list(arret_par), 5L))
verifier_egal("(3.15) témoins sans exclusion : (g) non instruit, famille connue, 85 747,20 jugement_expert (#447) ; (h) sans conjoint 70 156,80 exact ; (i) et (j) forfait 51 968 exact ; (k) P2 85 747,20 exact",
              list(excl_par(local({ b <- r5a; b$sinistres$date_instruction <- D(NA); b }), integer(0)),
                   excl_par(local({ b <- r5a; b$famille$date_deces <- D(c("2020-01-01", NA, NA)); b }), integer(0)),
                   excl_par(forfait, integer(0)),
                   excl_par(b2_base_capital(capital = NA, qualite = "non_identifie"), integer(0), plan = p, poste = P2)),
              list(calcule(85747.2, "jugement_expert"), calcule(70156.8, "exact"), calcule(51968, "exact"),
                   calcule(85747.2, "exact")), tolerance = TOL)
# (3.15) portée : l'exclusion ne vaut que pour la garantie souscrite de sa ligne. Deux
# garanties (GS1 taux 2, GS2 taux 3, collège cadres), dossiers DO1 (GS1) et DO2 (GS2) du même
# sinistre ; affiliations AF1 (ensemble) et AF2 (cadres, mêmes dates et salaire 30 000 ;
# erratum v1.0.10, critère (3.17) : le collège de la garantie entre dans la clé de
# l'affiliation) ; sans exclusion, 85 747,20 et 116 928 (112 500 x 1,03936) ; taux_capital de
# l'une exclu pour engagement : arrêt sur son dossier, capital reconstitué de l'autre inchangé
# (82 500 ; 112 500).
deux_gs_sans_af2 <- local({ b <- r5a
  b$garanties_souscrites <- b$garanties_souscrites[c(1L, 1L), ]
  b$garanties_souscrites$id_garantie_souscrite <- c("GS1", "GS2")
  b$garanties_souscrites$college[2L] <- "cadres"
  b$parametres <- rbind(b$parametres, transform(b$parametres, id_garantie_souscrite = "GS2", valeur = c(3, 67, 0.5, 0.25)))
  b$dossiers <- rbind(b$dossiers, transform(b$dossiers, id_dossier = "DO2", id_garantie_souscrite = "GS2"))
  b$beneficiaires <- rbind(b$beneficiaires, transform(b$beneficiaires, id_beneficiaire = "BE2", id_dossier = "DO2"))
  b })
deux_gs <- local({ b <- deux_gs_sans_af2
  b$affiliations <- rbind(b$affiliations, transform(b$affiliations, id_affiliation = "AF2", college = "cadres"))
  b })
excl_gs <- function(gs) {
  v <- b2_vue(deux_gs, A)
  v$exclu$engagement$parametres[which(v$retenu$parametres & deux_gs$parametres$parametre == "taux_capital" &
                                        deux_gs$parametres$id_garantie_souscrite %in% gs)] <- TRUE
  e <- ns$etats_a_date(v, "deces", "engagement")
  e <- e[e$etat_dossier == "ouvert", , drop = FALSE]
  rc <- ns$.reconstituer_capital(v, e, pB$postes$deces[[P1]]$parametres, pB$conventions, P1)
  r <- ns$calculer_engagement(v, pB, tb, cat_g, "deces", P1)
  list(r$cellules$motif_arret, attr(r$cellules, "identifiant_arret"), rc$capital[match(c("DO1", "DO2"), e$id_dossier)],
       rc$arret[match(c("DO1", "DO2"), e$id_dossier)])
}
verifier_egal("(3.15) portée par garantie souscrite : sans exclusion, DO1 85 747,20 et DO2 116 928 exact ; taux_capital de GS2 exclu : arrêt DO2, capital de DO1 82 500 ; taux_capital de GS1 exclu : arrêt DO1, capital de DO2 112 500",
              list(eng(deux_gs, pB)$dossiers[c("id_dossier", "montant", "statut_resultat")], excl_gs("GS2"), excl_gs("GS1")),
              list(data.frame(id_dossier = c("DO1", "DO2"), montant = c(85747.2, 116928), statut_resultat = "exact",
                              stringsAsFactors = FALSE),
                   list("parametre_non_determine", "DO2", c(82500, NA), c(NA, "parametre_non_determine")),
                   list("parametre_non_determine", "DO1", c(NA, 112500), c("parametre_non_determine", NA))), tolerance = TOL)
verifier_egal("(3.17) base deux_gs sans AF2 : DO2 (GS2, collège cadres) sans affiliation de son collège : arrêt affiliation_non_determinee (DO2)",
              cel(eng(deux_gs_sans_af2, pB)), list(NA_real_, NA_integer_, NA_character_, "affiliation_non_determinee", "DO2"))

section("engagement : collège de l'affiliation (erratum v1.0.10, critère (3.17), § 5.3, § 6.2), #66")

# Base R5 (a) dont la garantie souscrite est dédoublée en GSN (non_cadres, taux_capital 2) et
# GSC (cadres, taux_capital 3), mêmes autres paramètres, au même contrat CT1 ; affiliations de
# AS1 à CT1 (2020-01-01, sans fin) aux collèges et salaires indiqués ; DO1 sur la garantie
# indiquée. Valeurs recalculées : facteur 1,015 x 1,024 = 1,03936 (2024 : 183/366 de 3 % ;
# 2025 : 2,4 %) ; instruit, conjoint ME1 et enfant ME2 (10 ans) : taux + 0,5 + 0,25 ; GSC :
# 3,75 ; GSN : 2,75. (b) 30 000 x 3,75 x 1,03936 = 116 928 ; (c) 50 000 x 3,75 x 1,03936 =
# 194 880 ; (d) 30 000 x 2,75 x 1,03936 = 85 747,20.
base_college <- function(gs_dossier, college, salaire, qualite = "conjoint_survivant") {
  b <- b2_base_capital(capital = NA, qualite = qualite)
  g <- b$garanties_souscrites[c(1L, 1L), ]
  g$id_garantie_souscrite <- c("GSN", "GSC")
  g$college <- c("non_cadres", "cadres")
  b$garanties_souscrites <- g
  b$parametres <- b2_tab("parametres", id_garantie_souscrite = rep(c("GSN", "GSC"), each = 4L),
                         parametre = rep(c("taux_capital", "age_fin_garantie", "majoration_conjoint", "majoration_enfant"), 2L),
                         valeur = c(2, 67, 0.5, 0.25, 3, 67, 0.5, 0.25))
  b$affiliations <- b2_tab("affiliations", id_affiliation = paste0("AF", seq_along(college)), id_assure = "AS1",
                           id_contrat = "CT1", college = college, type_affiliation = "cotisant", date_debut = D("2020-01-01"),
                           date_saisie = D("2020-01-05"), salaire_reference = salaire)
  b$dossiers$id_garantie_souscrite <- gs_dossier
  b
}
arret_af <- list(NA_real_, NA_integer_, NA_character_, "affiliation_non_determinee", "DO1")
fac <- 1.015 * 1.024
col_c <- base_college("GSC", c("non_cadres", "cadres"), c(30000, 50000))
verifier_egal("(3.17) (a) DO1 sur GSC, affiliation non_cadres seule : arrêt affiliation_non_determinee (DO1) ; (b) affiliation cadres : 116 928 exact ; (c) non_cadres (30 000) et cadres (50 000) : 194 880 exact ; (d) DO1 sur GSN, mêmes affiliations : 85 747,20 exact",
              list(cel(eng(base_college("GSC", "non_cadres", 30000), pB)), cel(eng(base_college("GSC", "cadres", 30000), pB)),
                   cel(eng(col_c, pB)), cel(eng(base_college("GSN", c("non_cadres", "cadres"), c(30000, 50000)), pB))),
              list(arret_af, calcule(30000 * 3.75 * fac, "exact"), calcule(50000 * 3.75 * fac, "exact"),
                   calcule(30000 * 2.75 * fac, "exact")), tolerance = TOL)
verifier_egal("(3.17) (e) cas (c), affiliation cadres exclue pour engagement : arrêt (la non_cadres n'est jamais prise à sa place) ; (f) deux affiliations cadres couvrant la survenance : arrêt",
              list({ v <- b2_vue(col_c, A); v$exclu$engagement$affiliations[2L] <- TRUE
                     cel(ns$calculer_engagement(v, pB, tb, cat_g, "deces", P1)) },
                   cel(eng(base_college("GSC", c("non_cadres", "cadres", "cadres"), c(30000, 50000, 50000)), pB))),
              list(arret_af, arret_af))
col_b <- base_college("GSC", "cadres", 30000)
# #72 : le refus de garanties_souscrites.college est de portée ligne ; la ligne de
# garanties_souscrites de la garantie du dossier est lue par unité (§ 5.8, erratum v1.0.23,
# #174 (2/2)) : DO1 (sur GSC) la lit, P1 et P2 arrêtés par leur famille (arret_refus_ligne()),
# identifiant DO1 (avant #174 (2/2) : table sans liste, repli de #72, sans identifiant) ;
# postes_a_arreter() ne remplit pas postes_arretes (calculer_provisions() le fait ; avant #72 :
# portée colonne, règle (ii))
verifier_egal("(3.17) (g) college de GSC à NA : refus de portée ligne (garanties_souscrites, college) lu par DO1, qui arrête P1 et P2 (motif de la ligne, DO1 ; #72, #174) ; college de l'affiliation à NA : P1 arrêté type_incompatible (témoin)",
              { b <- col_b; b$garanties_souscrites$college[2L] <- NA
                v <- b2_vue(b, A)
                rt <- ns$postes_a_arreter(cat_g, v$bilan, p$postes, ns$parties_ligne())$refus_tables
                l <- rt[rt$table == "garanties_souscrites" & rt$colonne %in% "college", , drop = FALSE]
                bp <- b; bp$beneficiaires$qualite <- "non_identifie"; bp$beneficiaires$id_membre <- NA_character_
                b2 <- col_b; b2$affiliations$college <- NA   # NA logique : type de colonne incompatible
                list(l$portee, l$motif, l$postes_arretes, cel(eng(b, pB)), cel(eng(bp, p, P2)), eng(b2, pB)$cellules$motif_arret) },
              list("ligne", "manquant_obligatoire", NA_character_,
                   list(NA_real_, NA_integer_, NA_character_, "manquant_obligatoire", "DO1"),
                   list(NA_real_, NA_integer_, NA_character_, "manquant_obligatoire", "DO1"), "type_incompatible"))
verifier_egal("(3.17) (h) P2 (beneficiaire_non_identifie) : cas (a) arrêt affiliation_non_determinee (DO1) ; cas (c) 194 880 exact",
              list(cel(eng(base_college("GSC", "non_cadres", 30000, "non_identifie"), p, P2)),
                   cel(eng(base_college("GSC", c("non_cadres", "cadres"), c(30000, 50000), "non_identifie"), p, P2))),
              list(arret_af, calcule(50000 * 3.75 * fac, "exact")), tolerance = TOL)
# Lecture de Kleene (§ 5.3) : un collège inconnu non refusé, de la garantie souscrite du dossier
# ou d'une affiliation de l'assuré au contrat couvrant la survenance, arrête le poste. Un NA
# dans la base est refusé (cas (g)) : le collège inconnu est posé dans la base de la vue, après
# les contrôles.
kleene_college <- function(b, table, ligne) {
  v <- b2_vue(b, A)
  v$ctx$base[[table]]$college[ligne] <- NA_character_
  cel(ns$calculer_engagement(v, pB, tb, cat_g, "deces", P1))
}
verifier_egal("(3.17) Kleene : collège inconnu non refusé de GSC (garantie du dossier) : arrêt ; de l'affiliation non_cadres couvrant la survenance, cas (c) : arrêt (et non 194 880) ; de GSN (autre garantie du contrat) : 194 880 exact ; affiliation non_cadres de collège inconnu terminée avant la survenance : 194 880 exact",
              list(kleene_college(col_c, "garanties_souscrites", 2L), kleene_college(col_c, "affiliations", 1L),
                   kleene_college(col_c, "garanties_souscrites", 1L),
                   kleene_college(local({ b <- col_c; b$affiliations$date_fin[1L] <- D("2023-12-31")
                                          b$affiliations$motif_fin[1L] <- "autre"; b$affiliations$date_saisie_fin[1L] <- D("2024-01-05")
                                          b }), "affiliations", 1L)),
              list(arret_af, arret_af, calcule(50000 * 3.75 * fac, "exact"), calcule(50000 * 3.75 * fac, "exact")),
              tolerance = TOL)
verifier_egal("(3.17) témoin : R5 (a), collège ensemble partout : 85 747,20 exact",
              cel(eng(r5a, pB)), calcule(85747.2, "exact"), tolerance = TOL)

# Plan canonique (#67) : canoniser_plan() porte revalorisation$capital_deces$taux_par_annee en
# liste nommée de doubles (forme de la fiche de calcul et du rejeu) ; les familles le lisent
# comme le double nommé d'un plan seulement validé. Avant la correction, calculer_engagement()
# d'un dossier valorisé sur le plan canonique s'arrêtait sur l'erreur de facteur_revalorisation()
# « taux_par_annee doit être un double nommé par année ». Bases R1, R3, R5 (a), R4 (P2) et P3
# (T1, T3), plans minimal et « règlement » (taux_futur, delai_reglement_jours) : résultats
# identiques (identical) avec le plan validé et avec le plan canonique.
verifier("plan canonique : taux_par_annee en liste nommée triée par année",
         is.list(canoniser_plan(p)$revalorisation$capital_deces$taux_par_annee))
meme_resultat <- function(base, plan, arrete = A) {
  cp <- canoniser_plan(plan)
  v <- b2_vue(base, arrete)
  all(vapply(c(P1, P2), function(po) identical(ns$calculer_engagement(v, plan, tb, cat_g, "deces", po),
                                               ns$calculer_engagement(v, cp, tb, cat_g, "deces", po)), NA)) &&
    identical(ns$calculer_risque_en_cours(v, plan, tb, cat_g, "deces", "provision_mathematique_temporaire_deces"),
              ns$calculer_risque_en_cours(v, cp, tb, cat_g, "deces", "provision_mathematique_temporaire_deces"))
}
verifier("plan canonique (#67) : P1, P2 et P3 identiques au plan validé (R1, R3, R5 (a), R4 en P2 ; plans minimal et règlement)",
         meme_resultat(b2_base_capital(), p) &&
           meme_resultat(b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 40000)), p) &&
           meme_resultat(b2_base_capital(capital = NA), p) && meme_resultat(non_reclame, p_depot()) &&
           meme_resultat(b2_base_capital(), p_reglement()))
verifier_egal("plan canonique (#67) : R1 sur le plan canonique, 103 936 (cas R1)",
              eng(b2_base_capital(), canoniser_plan(p))$cellules$montant, 103936, tolerance = TOL)
verifier("plan canonique (#67) : P3 (T1, T3) identique au plan validé",
         meme_resultat(b2_base_p3(), b2_plan(tb, D("2025-01-01")), D("2025-01-01")) &&
           meme_resultat(b2_base_p3("annuelle", 2300), b2_plan(tb, D("2025-01-01")), D("2025-01-01")))

section("engagement : lecture de D03c sous H par P1 et P2 (critère (4.9), § 5.9, décision E16-1, option B), #75")

# Base R5 (a) au salaire manquant (AF1), plan de (4.7) sans D03g : b2_plan() dont `donnees` est
# celui du plan `recommandees` de la base construite (seuils de D02c), plus la déclaration de
# D03c ; de bout en bout, par calculer_provisions(). Valeurs en dur : § 7.7, critère (4.9)
# (avant : arrêt assiette_non_determinee, m28). DO1 instruit : conjoint ME1 et enfant ME2
# (10 ans), majorations 0,5 et 0,25 ; facteur de R1 1,015 x 1,024 = 1,03936.
tid <- stats::setNames(unname(tb), vapply(tb, function(t) t$identifiant, ""))
p49 <- modifier(p, "donnees", list(seuils = list(
  d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
  d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110))))
hyp_d <- function(motif, valeur, poste = "tous") {
  lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = poste, valeur = valeur))
}
plan_49 <- function(hypotheses = list(), exclusions = NULL) {
  q <- p49
  q$donnees$hypotheses <- hypotheses
  if (!is.null(exclusions)) q$donnees$exclusions <- exclusions
  q
}
b_49 <- b2_base_capital(capital = NA)
b_49$affiliations$salaire_reference <- NA_real_
do1_49 <- function(r) {
  d <- r$dossiers[r$dossiers$poste == P1, , drop = FALSE]
  list(d$id_dossier, d$montant, d$statut_resultat, d$hypotheses_defaut)
}
p1_49 <- function(r) {
  q <- r$provisions[r$provisions$poste == P1 & r$provisions$segmentation == "ensemble", , drop = FALSE]
  list(q$montant, q$statut_resultat, q$statut_calcul, q$motif_arret)
}
verifier_egal("(4.9) D03c H, valeur ensemble=30000 : DO1 85 747,20, jugement_expert, D03c (= (30 000 x 2 + 30 000 x (0,5 + 0,25)) x 1,015 x 1,024 ; avant : arrêt assiette_non_determinee) ; cellule de P1 jugement_expert",
              { r <- calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=30000")), tid)
                c(do1_49(r), p1_49(r)[1:3]) },
              list("DO1", (30000 * 2 + 30000 * (0.5 + 0.25)) * 1.015 * 1.024, "jugement_expert", "D03c",
                   85747.2, "jugement_expert", "calcule"), tolerance = TOL)
verifier_egal("(4.9) D03c H, valeur ensemble=40000 : DO1 114 329,60 (= 40 000 x 2,75 x 1,03936), jugement_expert, D03c",
              do1_49(calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=40000")), tid)),
              list("DO1", 114329.6, "jugement_expert", "D03c"), tolerance = TOL)
verifier_egal("(4.9) D03c H, valeur salaire_par_defaut_du_college : refus plan_invalide par valider_plan() (erratum v1.0.21, #99), de même par calculer_provisions() ; cadres=40000 : refus plan_incomplet (collège absent, à la lecture)",
              list(motif_de(valider_plan(plan_49(hyp_d("D03c", "salaire_par_defaut_du_college")))),
                   motif_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", "salaire_par_defaut_du_college")), tid)),
                   motif_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", "cadres=40000")), tid))),
              list("plan_invalide", "plan_invalide", "plan_incomplet"))
# D03c H déclarée pour le seul poste P2 : refus declaration_manquante (R2, § 6.2, M756 ; #108 ;
# avant : P1 arrêté assiette_non_determinee) ; témoin vrai avant et après #108 : P1 sans montant
# (arrêté, ou plan refusé declaration_manquante), aucun montant jugement_expert pour P1
verifier_egal("(4.9) D03c H déclarée pour le seul poste capitaux_non_reclames : refus declaration_manquante (R2, § 6.2, M756, #108)",
              motif_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=30000", P2)), tid)), "declaration_manquante")
verifier("(4.9) D03c H déclarée pour le seul poste capitaux_non_reclames : P1 sans montant (arrêté, ou refus declaration_manquante), aucun montant jugement_expert pour P1",
         tryCatch({
           r <- calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=30000", P2)), tid)
           q <- r$provisions[r$provisions$poste == P1, , drop = FALSE]
           d <- r$dossiers[r$dossiers$poste == P1, , drop = FALSE]
           nrow(q) > 0L && all(is.na(q$montant)) && all(q$statut_calcul == "arrete") &&
             !any(!is.na(d$montant) & d$statut_resultat %in% "jugement_expert") &&
             !any(!is.na(q$montant) & q$statut_resultat %in% "jugement_expert")
         }, refus_provie = function(e) identical(e$motif, "declaration_manquante")))
verifier_egal("(4.9) D03c X pour engagement (conserver ailleurs) : P1 arrêté affiliation_non_determinee (inchangé)",
              p1_49(calculer_provisions(b_49, plan_49(exclusions = excl_fam("D03c", "engagement")$exclusions), tid)),
              list(NA_real_, NA_character_, "arrete", "affiliation_non_determinee"))
# témoin D03a (IP6) : salaire renseigné, date de naissance de l'enfant ME2 (né le 2014-01-01)
# manquante, D03a déclarée en H. Avant #100 : arrêt famille_non_determinee. Depuis #100
# (spécification de B4b, § 2.1, QB4b-5 (a)) : loi_age_enfant exigée au plan de chaque poste qui
# lit l'âge d'un enfant (plan_incomplet sans elle) ; sous une loi dégénérée à 10 ans (< 26),
# majoration comptée : même montant que la date de naissance connue, code D03a, jugement_expert
b_49a <- b2_base_capital(capital = NA)
b_49a$famille$date_naissance[b_49a$famille$id_membre == "ME2"] <- as.Date(NA)
avec_loi_49 <- function(q, loi) {
  for (g in names(q$postes)) for (po in names(q$postes[[g]])) {
    x <- q$postes[[g]][[po]]
    if (!is.null(x$parametres$age_limite_enfant_majoration)) q$postes[[g]][[po]]$parametres$loi_age_enfant <- loi
    if (is.null(x$methode)) for (k in names(x)) {
      if (!is.null(x[[k]]$parametres$age_limite_enfant_majoration)) q$postes[[g]][[po]][[k]]$parametres$loi_age_enfant <- loi
    }
  }
  q
}
verifier_egal("(4.9) témoin D03a (#100) : date de naissance de ME2 manquante, D03a H sans loi_age_enfant : plan_incomplet ; avec une loi dégénérée à 10 ans : DO1 au montant de la naissance connue, jugement_expert, D03a",
              list(motif_de(calculer_provisions(b_49a, plan_49(hyp_d("D03a", "regle")), tid)),
                   { r <- calculer_provisions(b_49a, avec_loi_49(plan_49(hyp_d("D03a", "regle")), list(age = 10L, probabilite = 1)), tid)
                     d <- do1_49(r)
                     list(d[[2L]] == do1_49(calculer_provisions(b2_base_capital(capital = NA), plan_49(), tid))[[2L]], d[[3L]], d[[4L]]) }),
              list("plan_incomplet", list(TRUE, "jugement_expert", "D03a")))
# cas de la règle hors des valeurs du critère : P2 lit D03c comme P1 ; hypothèse du poste de
# préférence à celle de `tous` (comme D03h) ; refus de collège absent levé seulement si aucun
# dossier n'arrête le poste (§ 5.9 : après les règles d'arrêt) ; valeur de forme invalide :
# refus au plan, quelles que soient les données (erratum v1.0.21, § 2.3, #99).
b_49n <- b2_base_capital(capital = NA, qualite = "non_identifie")
b_49n$affiliations$salaire_reference <- NA_real_
verifier_egal("(4.9) P2 (bénéficiaire non identifié) : D03c H ensemble=30000, DO1 jugement_expert, D03c, 85 747,20 (frais nuls)",
              { r <- calculer_provisions(b_49n, plan_49(hyp_d("D03c", "ensemble=30000")), tid)
                d <- r$dossiers[r$dossiers$poste == P2, , drop = FALSE]
                list(d$id_dossier, d$montant, d$statut_resultat, d$hypotheses_defaut) },
              list("DO1", 85747.2, "jugement_expert", "D03c"), tolerance = TOL)
verifier_egal("(4.9) préférence : D03c du poste P1 (ensemble=40000) et de tous (ensemble=30000) : P1 lit celle du poste, 114 329,60 ; P2 (non identifié) celle de tous, 85 747,20",
              { h <- c(hyp_d("D03c", "ensemble=30000"), list(list(motif = "D03c", referentiel = "comptes_sociaux", poste = P1,
                                                                   valeur = "ensemble=40000")))
                c(do1_49(calculer_provisions(b_49, plan_49(h), tid))[[2L]],
                  calculer_provisions(b_49n, plan_49(h), tid)$dossiers$montant) },
              c(114329.6, 85747.2), tolerance = TOL)
b_49f <- b_49
b_49f$famille$date_naissance[b_49f$famille$id_membre == "ME2"] <- as.Date(NA)
verifier_egal("(4.9) valeur invalide et dossier arrêté (ME2 d'âge inconnu, D03a conserver) : refus plan_invalide par valider_plan() et par calculer_provisions(), avant tout calcul (avant #99 : arrêt famille_non_determinee, sans refus) ; formes refusées (plan_invalide) : ensemble=30000; ; ensemble = 30000 ; ensemble=3e4 ; ensemble=30000;ensemble=40000 ; ensemble=-1",
              list(motif_de(valider_plan(plan_49(hyp_d("D03c", "n_importe"), excl_fam("D03a", character(0), F3)$exclusions))),
                   motif_de(calculer_provisions(b_49f, plan_49(hyp_d("D03c", "n_importe"), excl_fam("D03a", character(0), F3)$exclusions),
                                                tid)),
                   vapply(c("ensemble=30000;", "ensemble = 30000", "ensemble=3e4", "ensemble=30000;ensemble=40000", "ensemble=-1"),
                          function(v) motif_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", v)), tid)), "",
                          USE.NAMES = FALSE)),
              list("plan_invalide", "plan_invalide", rep("plan_invalide", 5L)))
# forme contrôlée au plan seulement : une valeur hors forme qui atteindrait le lecteur est une
# erreur interne, non un refus ; collège absent : NA sans refus, plan_incomplet avec refus
verifier_egal("(4.9) .salaire_d03c() : valeur hors forme (n_importe, ensemble=3e400, ensemble=1;ensemble=2) : erreur interne ; collège absent : NA, puis plan_incomplet ; ensemble=30000.5 : 30 000,5",
              list(vapply(c("n_importe", "ensemble=3e400", "ensemble=1;ensemble=2"),
                          function(v) startsWith(motif_de(ns$.salaire_d03c(v, "ensemble", P1, FALSE)),
                                                 "autre : erreur interne de provie : hypoth"), NA, USE.NAMES = FALSE),
                   ns$.salaire_d03c("cadres=1", "ensemble", P1, FALSE), motif_de(ns$.salaire_d03c("cadres=1", "ensemble", P1, TRUE)),
                   ns$.salaire_d03c("cadres=1;ensemble=30000.5", "ensemble", P1, FALSE)),
              list(rep(TRUE, 3L), NA_real_, "plan_incomplet", 30000.5))
# montant de forme valide mais hors de la plage des doubles (400 « 9 », non fini) : refus
# plan_invalide par valider_plan(), quelles que soient les données (erratum v1.0.21, § 2.3), jamais
# l'erreur brute de valeur_actuelle_probable()
d03c_inf <- paste0("ensemble=", strrep("9", 400L))
verifier_egal("(4.9) montant hors de la plage des doubles (ensemble= suivi de 400 « 9 », seul ou après cadres=50000;) : refus plan_invalide par valider_plan() et par calculer_provisions() ; dossier arrêté (ME2 d'âge inconnu) : même refus, avant tout calcul (avant #99 : arrêt famille_non_determinee) ; entrée valide ensemble=30000 inchangée : DO1 85 747,20",
              list(motif_de(valider_plan(plan_49(hyp_d("D03c", d03c_inf)))),
                   motif_de(valider_plan(plan_49(hyp_d("D03c", paste0("cadres=50000;", d03c_inf))))),
                   motif_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", d03c_inf)), tid)),
                   motif_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", paste0("cadres=50000;", d03c_inf))), tid)),
                   motif_de(calculer_provisions(b_49f, plan_49(hyp_d("D03c", d03c_inf), excl_fam("D03a", character(0), F3)$exclusions),
                                                tid)),
                   do1_49(calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=30000")), tid))[[2L]]),
              list("plan_invalide", "plan_invalide", "plan_invalide", "plan_invalide", "plan_invalide", 85747.2), tolerance = TOL)
# critère (4.12), #113, option (a) (§ 5.9, refus de lecture R3 ; erratum v1.0.21) : montant
# D03c de forme admise, fini en double, dont le capital reconstitué (x 2,75), le solde revalorisé
# (x 1,03936) ou le montant restitué (frais compris) déborde : refus plan_invalide qui nomme le
# plus petit dossier, levé après les arrêts du poste. Avant : erreur brute de
# valeur_actuelle_probable() (m32), ou montant infini calculé quand les frais sont non nuls.
d03c_n <- function(n) hyp_d("D03c", paste0("ensemble=", strrep("9", n)))
refus_de <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) list(e$motif, e$identifiants),
                                    error = function(e) list(paste("autre :", conditionMessage(e)), character(0)))
verifier_egal("(4.12) ensemble= suivi de n « 9 » : n = 300, 306, 307 calculés, DO1 2,85824e300, 2,85824e306, 2,85824e307, jugement_expert, D03c (inchangés)",
              lapply(c(300L, 306L, 307L), function(n) do1_49(calculer_provisions(b_49, plan_49(d03c_n(n)), tid))),
              list(list("DO1", 2.85824e300, "jugement_expert", "D03c"), list("DO1", 2.85824e306, "jugement_expert", "D03c"),
                   list("DO1", 2.85824e307, "jugement_expert", "D03c")), tolerance = TOL)
verifier_egal("(4.12) n = 308 (capital non fini) : refus plan_invalide, DO1 (avant : erreur brute de valeur_actuelle_probable(), m32) ; n = 309 : refus plan_invalide par valider_plan() (#99)",
              list(refus_de(calculer_provisions(b_49, plan_49(d03c_n(308L)), tid)), motif_de(valider_plan(plan_49(d03c_n(309L))))),
              list(list("plan_invalide", "DO1"), "plan_invalide"))
verifier_egal("(4.12) capital fini, solde non fini (ensemble=64 suivi de 306 « 0 » : capital 1,76e308, solde x 1,03936 infini) : refus plan_invalide, DO1 (avant : erreur brute)",
              refus_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", paste0("ensemble=64", strrep("0", 306L)))), tid)),
              list("plan_invalide", "DO1"))
# montant restitué non fini : ensemble=6e307 donne un montant de 1,714944e308, fini ; des frais de
# 0,1 le portent au-delà de la plage des doubles (avant : P1 infini, calculé)
p_frais <- function(plan, taux) {
  plan$frais$deces$sinistres_declares_non_regles$comptes_sociaux$taux_chargement_psap <- taux
  plan
}
d03c_6 <- hyp_d("D03c", paste0("ensemble=6", strrep("0", 307L)))
verifier_egal("(4.12) ensemble=6 suivi de 307 « 0 » : frais nuls, DO1 1,714944e308 calculé ; frais de 0,1, montant restitué non fini : refus plan_invalide, DO1 (avant : P1 infini, calculé)",
              list(do1_49(calculer_provisions(b_49, plan_49(d03c_6), tid))[[2L]],
                   refus_de(calculer_provisions(b_49, p_frais(plan_49(d03c_6), 0.1), tid))),
              list(1.714944e308, list("plan_invalide", "DO1")), tolerance = TOL)
# rang du refus R3 (§ 6.2) : un arrêt du poste l'emporte. Base à deux dossiers (modèle de
# deux_gs) : DO1 lu sous D03c (n = 308, débordement) ; DO2, autre sinistre SI2 de l'assuré AS2
# (affiliation AF2, salaire 30 000 connu), enfant ME2b d'âge inconnu (D03a conserver) : arrêt
# famille_non_determinee de DO2, sans refus (un refus levé avant l'arrêt rendrait
# plan_invalide DO1)
b_rang <- local({ b <- b_49
  b$assures <- rbind(b$assures, transform(b$assures, id_assure = "AS2"))
  b$affiliations <- rbind(b$affiliations, transform(b$affiliations, id_affiliation = "AF2", id_assure = "AS2",
                                                    salaire_reference = 30000))
  b$sinistres <- rbind(b$sinistres, transform(b$sinistres, id_sinistre = "SI2", id_assure = "AS2"))
  b$dossiers <- rbind(b$dossiers, transform(b$dossiers, id_dossier = "DO2", id_sinistre = "SI2"))
  b$beneficiaires <- rbind(b$beneficiaires, transform(b$beneficiaires, id_beneficiaire = "BE2", id_dossier = "DO2",
                                                      id_membre = NA_character_, qualite = "heritiers"))
  me <- b$famille[b$famille$id_membre == "ME2", , drop = FALSE]
  b$famille <- rbind(b$famille, transform(me, id_membre = "ME2b", id_assure = "AS2", id_sinistre = "SI2",
                                          date_naissance = as.Date(NA)))
  b })
verifier_egal("(4.12) rang : DO1 sous D03c (n = 308) et DO2 arrêté (ME2b d'âge inconnu, D03a conserver) : P1 arrêté famille_non_determinee, sans refus ; témoin, sans ME2b : refus plan_invalide, DO1",
              list(p1_49(calculer_provisions(b_rang, plan_49(d03c_n(308L), excl_fam("D03a", character(0), F3)$exclusions), tid)),
                   refus_de(calculer_provisions(within(b_rang, famille <- famille[famille$id_membre != "ME2b", , drop = FALSE]),
                                                plan_49(d03c_n(308L), excl_fam("D03a", character(0), F3)$exclusions), tid))),
              list(list(NA_real_, NA_character_, "arrete", "famille_non_determinee"), list("plan_invalide", "DO1")))
# critère (4.13), #108 (spécification de B2, § 5.9 et § 6.2, « Refus nés à la lecture »,
# erratum v1.0.21) : les refus de lecture de D03c, R2 (hypothèse appliquée à la ligne pour un
# autre poste seulement : declaration_manquante, qui nomme la plus petite affiliation en cause)
# et R1 (collège absent : plan_incomplet), sont levés après tous les arrêts du poste, arrêts de
# portée ligne d'appel différé compris ; puis R3. R2 et R1, ou R2 et R3, ne peuvent pas
# naître ensemble pour un poste : une hypothèse placée couvre toutes les lignes du constat D03c.
# « Avant » mesuré à 172986f.
id_p1_49 <- function(r) {
  pr <- r$fiche$parametres_retenus$postes
  ns$lire_liste(charToRaw(pr$parametres[pr$poste == P1]))$identifiant_arret
}
refus_tc <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) list(e$motif, e$table, e$colonne, e$identifiants))
verifier_egal("(4.13) R2 de D03c : hypothèse déclarée pour le seul poste capitaux_non_reclames, salaire de AF1 manquant : refus declaration_manquante sur affiliations, salaire_reference, AF1 (avant : P1 arrêté assiette_non_determinee)",
              refus_tc(calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=30000", P2)), tid)),
              list("declaration_manquante", "affiliations", "salaire_reference", "AF1"))
# (e) : ME2 née en 1890 (âge au-delà du seuil D02c de famille, 110) : refus D02c de portée ligne
# sur la ligne de famille lue pour le capital reconstitué de DO1 (appel différé, m36)
b_49e <- b_49
b_49e$famille$date_naissance[b_49e$famille$id_membre == "ME2"] <- D("1890-01-01")
verifier_egal("(4.13) (e) D03c cadres=40000 (collège ensemble absent), ME2 née en 1890 : P1 arrêté D02c (arrêt de portée ligne différé), sans refus (avant : refus plan_incomplet, m36) ; témoin, ME2 née en 2014 : refus plan_incomplet",
              list(p1_49(calculer_provisions(b_49e, plan_49(hyp_d("D03c", "cadres=40000")), tid)),
                   motif_de(calculer_provisions(b_49, plan_49(hyp_d("D03c", "cadres=40000")), tid))),
              list(list(NA_real_, NA_character_, "arrete", "D02c"), "plan_incomplet"))
# rang, plusieurs dossiers (base b_rang : DO1, AF1 au salaire manquant ; DO2, AF2) : un arrêt né
# d'un autre dossier l'emporte sur le refus de lecture du premier
b_r2 <- within(b_rang, affiliations$salaire_reference[affiliations$id_affiliation == "AF2"] <- NA_real_)
b_r2 <- within(b_r2, famille <- famille[famille$id_membre != "ME2b", , drop = FALSE])
b_r2e <- within(b_r2, { me <- famille[famille$id_membre == "ME2", , drop = FALSE]
  famille <- rbind(famille, transform(me, id_membre = "ME2b", id_assure = "AS2", id_sinistre = "SI2",
                                      date_naissance = D("1890-01-01"))); rm(me) })
verifier_egal("(4.13) rang : DO1 sous R2 (D03c du seul poste capitaux_non_reclames), DO2 arrêté famille_non_determinee (ME2b d'âge inconnu, D03a conserver) : P1 arrêté famille_non_determinee, DO2, sans refus (avant : arrêt assiette_non_determinee, DO1)",
              { r <- calculer_provisions(b_rang, plan_49(hyp_d("D03c", "ensemble=30000", P2),
                                                         excl_fam("D03a", character(0), F3)$exclusions), tid)
                c(p1_49(r), id_p1_49(r)) },
              list(NA_real_, NA_character_, "arrete", "famille_non_determinee", "DO2"))
verifier_egal("(4.13) rang : DO1 et DO2 sous R1 (cadres=40000), ME2b de DO2 née en 1890 : P1 arrêté D02c (arrêt de portée ligne différé de DO2), sans refus (avant : refus plan_incomplet)",
              p1_49(calculer_provisions(b_r2e, plan_49(hyp_d("D03c", "cadres=40000")), tid)),
              list(NA_real_, NA_character_, "arrete", "D02c"))
# plus petite affiliation en cause (§ 6.2, « Identifiant publié ») : AF1 de DO1 renommée AF3 ;
# DO1 (AF3) est le premier dossier, AF2 (DO2) la plus petite affiliation
verifier_egal("(4.13) R2, deux affiliations au salaire manquant, AF3 (DO1, premier dossier) et AF2 (DO2) : refus declaration_manquante, AF2 (avant : P1 arrêté assiette_non_determinee)",
              refus_tc(calculer_provisions(within(b_r2, affiliations$id_affiliation[affiliations$id_affiliation == "AF1"] <- "AF3"),
                                           plan_49(hyp_d("D03c", "ensemble=30000", P2)), tid))[[4L]],
              "AF2")
# R1 avant R3 : DO2 rattaché à une garantie GS2 de collège cadres (affiliation AF2 de collège
# cadres, salaire manquant) ; valeur ensemble= suivi de 308 « 9 » : DO1 déborde (R3), le collège
# cadres de DO2 est absent (R1) : plan_incomplet
b_r13 <- within(b_r2, {
  garanties_souscrites <- rbind(garanties_souscrites, transform(garanties_souscrites, id_garantie_souscrite = "GS2", college = "cadres"))
  parametres <- rbind(parametres, transform(parametres, id_garantie_souscrite = "GS2"))
  dossiers$id_garantie_souscrite[dossiers$id_dossier == "DO2"] <- "GS2"
  affiliations$college[affiliations$id_affiliation == "AF2"] <- "cadres" })
verifier_egal("(4.13) rang : DO1 sous R3 (ensemble= suivi de 308 « 9 ») et DO2 sous R1 (collège cadres absent) : refus plan_incomplet (R1 avant R3, inchangé) ; témoin, DO2 seul lu sous cadres=1 : refus plan_invalide, DO1",
              list(motif_de(calculer_provisions(b_r13, plan_49(d03c_n(308L)), tid)),
                   refus_tc(calculer_provisions(b_r13, plan_49(hyp_d("D03c", paste0("cadres=1;ensemble=", strrep("9", 308L)))),
                                                tid))[c(1L, 4L)]),
              list("plan_incomplet", list("plan_invalide", "DO1")))
# ordre défensif R2 avant R1 (§ 6.2) : rang inatteignable depuis les données (une hypothèse
# D03c placée couvre toutes les lignes du constat, R2 et R1 ne naissent donc pas ensemble pour un
# poste) ; figé par un appel direct de .refuser_lecture_d03c() sur un `calc` construit à la main,
# dossier R1 (collège ensemble absent de cadres=1) en premier, dossier R2 (AF2) ensuite
calc_r <- data.frame(id_dossier = c("DO1", "DO2"), refus = c("plan_incomplet", "declaration_manquante"),
                     refus_ligne = c("AF1", "AF2"), refus_valeur = c("cadres=1", NA), refus_college = c("ensemble", NA),
                     stringsAsFactors = FALSE)
verifier_egal("(4.13) .refuser_lecture_d03c(), rang inatteignable depuis les données : dossier R1 (premier) et dossier R2 : refus declaration_manquante, affiliations, salaire_reference, AF2 (R2 avant R1) ; R1 seul : plan_incomplet ; aucun refus marqué : rien",
              list(refus_tc(ns$.refuser_lecture_d03c(calc_r, P1)), motif_de(ns$.refuser_lecture_d03c(calc_r[1L, ], P1)),
                   motif_de(ns$.refuser_lecture_d03c(transform(calc_r, refus = NA_character_), P1))),
              list(list("declaration_manquante", "affiliations", "salaire_reference", "AF2"), "plan_incomplet", "aucun"))
# critère (4.14), #176 (§ 6.2, « Identifiant publié ») : R1 nomme le plus petit collège absent et
# la plus petite affiliation en cause de ce collège ; R3 nomme le plus petit dossier en débordement ;
# l'ordre des lignes est sans effet. « Avant » mesuré à ca84b9e (R1 : valeur et collège de la
# première ligne, aucune affiliation nommée ; R3 : déjà le plus petit dossier).
inverser <- function(b, tables) {
  for (nom in tables) b[[nom]] <- b[[nom]][rev(seq_len(nrow(b[[nom]]))), , drop = FALSE]
  b
}
ordres_176 <- c("dossiers", "affiliations")
# R1 : DO1 (AF1, collège ensemble) et DO2 (AF2, collège cadres) sous la valeur autres=1, aucun des
# deux collèges n'y figure : collège cadres, affiliation AF2, DO1 étant le premier dossier
r1_176 <- function(b) {
  e <- tryCatch({ calculer_provisions(b, plan_49(hyp_d("D03c", "autres=1")), tid); NULL }, refus_provie = function(e) e)
  list(e$motif, e$identifiants, grepl("coll\u00e8ge cadres (affiliation AF2)", conditionMessage(e), fixed = TRUE))
}
verifier_egal("(4.14) #176, R1 : DO1 (collège ensemble, AF1) et DO2 (collège cadres, AF2) sans salaire pour leur collège (valeur autres=1) : refus plan_incomplet qui nomme le plus petit collège absent (cadres) et son affiliation AF2, lignes en ordre direct comme en ordre inverse (avant : collège ensemble, aucune affiliation nommée)",
              list(r1_176(b_r13), r1_176(inverser(b_r13, ordres_176))),
              rep(list(list("plan_incomplet", "AF2", TRUE)), 2L))
# R1 par appel direct : collège cadres (AF3, AF2) et collège ensemble (AF1, plus petite affiliation
# en cause mais d'un collège plus grand) : collège cadres, affiliation AF2 (la plus petite de ce collège)
calc_r1 <- data.frame(id_dossier = c("DO1", "DO3", "DO2"), refus = "plan_incomplet", refus_ligne = c("AF1", "AF3", "AF2"),
                      refus_valeur = "autres=1", refus_college = c("ensemble", "cadres", "cadres"), stringsAsFactors = FALSE)
verifier_egal("(4.14) #176, R1 par appel direct de .refuser_lecture_d03c() : collèges ensemble (AF1) et cadres (AF3, AF2) absents : refus plan_incomplet, collège cadres, affiliations, salaire_reference, AF2, lignes de calc en ordre direct comme en ordre inverse",
              lapply(list(calc_r1, calc_r1[3:1, ]), function(cc) {
                refus_tc(ns$.refuser_lecture_d03c(cc, P1)) }),
              rep(list(list("plan_incomplet", "affiliations", "salaire_reference", "AF2")), 2L))
# R3 : DO1 et DO2 lus sous D03c (AF1 et AF2 sans salaire, collège ensemble, GS1), tous deux en
# débordement (ensemble= suivi de 308 « 9 »), le premier dossier étant DO2 en ordre inverse
verifier_egal("(4.14) #176, R3 : DO1 et DO2 en débordement sous D03c (ensemble= suivi de 308 « 9 ») : refus plan_invalide, DO1 (plus petit dossier), lignes de dossiers et d'affiliations en ordre direct comme en ordre inverse (inchangé : témoin de non-régression)",
              list(refus_tc(calculer_provisions(b_r2, plan_49(d03c_n(308L)), tid))[c(1L, 4L)],
                   refus_tc(calculer_provisions(inverser(b_r2, ordres_176), plan_49(d03c_n(308L)), tid))[c(1L, 4L)]),
              rep(list(list("plan_invalide", "DO1")), 2L))
# C190-2 (#190, M847, M848 ; spécification de B2, § 5.9 et § 6.2, erratum v1.0.26) : DO1 et DO2
# lus sous D03c (ensemble=6 suivi de 307 « 0 », frais nuls), chacun fini (1,714944e308 et
# 1,247232e308), leur somme ne l'est pas : filet commun, R3 inchangé : P1 arrêté
# montant_non_fini, sans identifiant publié, aucun dossier ; total arrêté par la règle du § 6.1.
# « Avant » mesuré à 50c170d : P1 Inf, jugement_expert, calculé ; total Inf, calculé ; deux
# dossiers restitués
r_c2 <- calculer_provisions(b_r2, plan_49(d03c_6), tid)
q_c2 <- r_c2$provisions
verifier_egal("(4.14) C190-2, DO1 et DO2 finis sous D03c (ensemble=6 suivi de 307 « 0 »), somme non finie : P1 arrêté montant_non_fini, montant NA, sans identifiant, aucun dossier ; total arrêté poste_arrete:sinistres_declares_non_regles ; P2 et P3 calculés à 0 (avant, 50c170d : P1 et total Inf, calculés)",
              list(as.list(q_c2[q_c2$poste == P1, c("montant", "nombre_dossiers", "statut_calcul", "motif_arret")]),
                   is.null(id_p1_49(r_c2)), nrow(r_c2$dossiers),
                   as.list(q_c2[q_c2$poste == "total", c("montant", "statut_calcul", "motif_arret")]),
                   q_c2$montant[q_c2$poste %in% c(P2, "provision_mathematique_temporaire_deces")]),
              list(list(montant = NA_real_, nombre_dossiers = NA_integer_, statut_calcul = "arrete", motif_arret = "montant_non_fini"),
                   TRUE, 0L,
                   list(montant = NA_real_, statut_calcul = "arrete", motif_arret = "poste_arrete:sinistres_declares_non_regles"),
                   c(0, 0)))
# témoin de la limite (§ 5.9) : le même débordement depuis la base, sans D03c, n'est pas refusé
# (#189) : salaire de 1e308, erreur brute (échec attendu, #189). Comportement visé : un refus
# classé ou une cellule arrêtée, jamais une erreur brute ni un calcul mené à son terme avec un
# montant non fini. Salaire de 6e307 et frais de 0,1 (dossier DO1 infini, exact) : P1 arrêté
# montant_non_fini par le filet de la somme commune (#190, M844 : marque d'échec attendu retirée)
classe_ou_arrete <- function(base, plan) {
  tryCatch({
    r <- calculer_provisions(base, plan, tid)
    q <- r$provisions[r$provisions$poste == P1 & r$provisions$segmentation == "ensemble", , drop = FALSE]
    nrow(q) > 0L && all(q$statut_calcul == "arrete")
  }, refus_provie = function(e) TRUE, error = function(e) FALSE)
}
b_s308 <- b2_base_capital(capital = NA)
b_s308$affiliations$salaire_reference <- 1e308
b_s6 <- b2_base_capital(capital = NA)
b_s6$affiliations$salaire_reference <- 6e307
attendu_echec("(4.12) limite : salaire de 1e308 dans la base, sans D03c : refus classé ou P1 arrêté (aujourd'hui : erreur brute)", "#189",
              classe_ou_arrete(b_s308, plan_49()))
# C190-9 : « avant » mesuré à 50c170d : P1 Inf, calculé, total Inf, calculé, un dossier restitué
r_s6 <- calculer_provisions(b_s6, p_frais(plan_49(), 0.1), tid)
q_s6 <- r_s6$provisions
verifier_egal("(4.12) C190-9, salaire de 6e307 dans la base et frais de 0,1, sans D03c : P1 arrêté montant_non_fini (montant, nombre de dossiers et statut NA), aucun dossier restitué, total arrêté poste_arrete:sinistres_declares_non_regles ; refus classé ou P1 arrêté (avant, 50c170d : P1 infini, calculé)",
              list(classe_ou_arrete(b_s6, p_frais(plan_49(), 0.1)),
                   as.list(q_s6[q_s6$poste == P1, c("montant", "nombre_dossiers", "statut_resultat", "statut_calcul", "motif_arret")]),
                   nrow(r_s6$dossiers), q_s6$motif_arret[q_s6$poste == "total"]),
              list(TRUE, list(montant = NA_real_, nombre_dossiers = NA_integer_, statut_resultat = NA_character_,
                              statut_calcul = "arrete", motif_arret = "montant_non_fini"),
                   0L, "poste_arrete:sinistres_declares_non_regles"))
verifier_egal("(4.9) liste à deux collèges cadres=50000;ensemble=40000 : collège ensemble lu, 114 329,60 ; montant décimal ensemble=30000.50",
              c(do1_49(calculer_provisions(b_49, plan_49(hyp_d("D03c", "cadres=50000;ensemble=40000")), tid))[[2L]],
                do1_49(calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=30000.50")), tid))[[2L]]),
              c(114329.6, 30000.5 * 2.75 * 1.03936), tolerance = TOL)
# unité à montant nul (§ 5.8, décision E16-5, option (a)) : un dossier lu sous D03c reste
# restitué, montant 0, jugement_expert, D03c, et compte dans nombre_dossiers ; témoin : même
# solde négatif sans hypothèse (salaire renseigné), aucun dossier (règle du § 5.3 inchangée)
paye_49 <- data.frame(date = D("2025-03-01"), montant = 100000)
b_49p <- b2_base_capital(capital = NA, paiements = paye_49)
b_49p$affiliations$salaire_reference <- NA_real_
p1_n <- function(r) {
  q <- r$provisions[r$provisions$poste == P1 & r$provisions$segmentation == "ensemble", , drop = FALSE]
  list(q$montant, q$nombre_dossiers, q$statut_resultat)
}
verifier_egal("(4.9) unité à montant nul : D03c ensemble=0 : DO1 0, jugement_expert, D03c, P1 0 sur 1 dossier jugement_expert ; paiement de 100 000 et D03c ensemble=30000 (solde négatif) : DO1 0, jugement_expert, D03c ; témoin, salaire renseigné, même paiement : aucun dossier, P1 0 sur 0 exact",
              { r0 <- calculer_provisions(b_49, plan_49(hyp_d("D03c", "ensemble=0")), tid)
                rp <- calculer_provisions(b_49p, plan_49(hyp_d("D03c", "ensemble=30000")), tid)
                rt <- calculer_provisions(b2_base_capital(capital = NA, paiements = paye_49), plan_49(), tid)
                list(do1_49(r0), p1_n(r0), do1_49(rp), p1_n(rp), nrow(rt$dossiers), p1_n(rt)) },
              list(list("DO1", 0, "jugement_expert", "D03c"), list(0, 1L, "jugement_expert"),
                   list("DO1", 0, "jugement_expert", "D03c"), list(0, 1L, "jugement_expert"), 0L, list(0, 0L, "exact")))
# vue$hypotheses : deux lecteurs exactement (erratum v1.0.17, décision E17-1) : hypothese_vue(),
# seule sélection d'une hypothèse par ligne, et cles_lignes_hypothese() (`donnees`), qui borne
# ses lectures aux lignes placées
verifier("hypothese_vue() : seule sélection d'une hypothèse par ligne, définie une fois, dans R/engagement.R, appelée par .reconstituer_capital() (D03c), taux_tarif_version() (D03h), provisions_collectives() (D03f) et hypotheses_vue_unites() (S2) ; vue$hypotheses lue dans le code de R/ par hypothese_vue() et cles_lignes_hypothese() seules",
         { src <- unlist(lapply(list.files(file.path(racine, "R"), "\\.R$", full.names = TRUE), readLines, encoding = "UTF-8"))
           sum(grepl("^hypothese_vue <- function", src)) == 1L &&
             any(grepl("^hypothese_vue <- function", readLines(file.path(racine, "R", "engagement.R"), encoding = "UTF-8"))) &&
             "hypothese_vue" %in% all.names(body(ns$.reconstituer_capital)) &&
             "hypothese_vue" %in% all.names(body(ns$taux_tarif_version)) &&
             "hypothese_vue" %in% all.names(body(ns$provisions_collectives)) &&
             "hypothese_vue" %in% all.names(body(ns$hypotheses_vue_unites)) &&
             !any(grepl("x\\$motif == \"D03[fh]\"", src)) &&
             sum(grepl("vue\\$hypotheses", sub("#.*$", "", src))) == 2L &&
             any(grepl("vue\\$hypotheses", sub("#.*$", "", deparse(ns$hypothese_vue)))) &&
             any(grepl("vue\\$hypotheses", sub("#.*$", "", deparse(ns$cles_lignes_hypothese)))) })

section("engagement : famille connue avant l'instruction (#447 ; spécification de B6r, § 2)")
# DO1 de B2, plan pB (majorations 0,5 et 0,25, structure_familiale 0,6 et 1,2) : capital 30 000 x (2 + 0,5 c + 0,25 e),
# calculé à la main ; montant = capital x 1,03936 (frais nuls)
f_447 <- b2_base_capital(capital = NA)$famille
membres_447 <- function(...) f_447[f_447$id_membre %in% c(...), , drop = FALSE]
poser_447 <- function(x, id, colonne, valeur) { x[[colonne]][x$id_membre == id] <- valeur; x }
base_447 <- function(famille = f_447, instruit = FALSE, nature = "deces", qualite = "conjoint_survivant") {
  b <- if (instruit) b2_base_capital(capital = NA, qualite = qualite) else b2_base_capital(capital = NA, instruction = D(NA), qualite = qualite)
  b$famille <- famille
  b$sinistres$nature_sinistre <- nature
  b
}
capital_447 <- function(b, plan = pB, poste = P1, declarations = NULL, vue = b2_vue(b, A, declarations)) {
  r <- ns$calculer_engagement(vue, plan, tb, cat_g, "deces", poste)
  if (!is.na(r$cellules$motif_arret)) return(c(r$cellules$motif_arret, attr(r$cellules, "identifiant_arret")))
  c(sprintf("%.6f", r$cellules$montant / 1.03936), r$dossiers$statut_resultat, r$dossiers$hypotheses_defaut)
}
avant_447 <- function(capital, codes = "") c(sprintf("%.6f", capital), "jugement_expert", codes)
apres_447 <- function(capital) c(sprintf("%.6f", capital), "exact", "")
sans_naissance_447 <- function(x, id) poser_447(x, id, "date_naissance", D(NA))
arret_447 <- c("famille_non_determinee", "DO1")
CAS_447 <- list(
  list("conjoint, un enfant compté, un trop âgé", f_447, 82500, apres_447(82500)),
  list("conjoint seul", membres_447("ME1"), 84000, apres_447(75000)),
  list("conjoint et enfant trop âgé", membres_447("ME1", "ME3"), 84000, apres_447(75000)),
  list("conjoint et enfant sans naissance, sans D03a", sans_naissance_447(membres_447("ME1", "ME2"), "ME2"), 84000, arret_447),
  list("un enfant compté seul (baisse de 1 500)", membres_447("ME2"), 76500, apres_447(67500)),
  list("deux enfants comptés, sans conjoint", poser_447(membres_447("ME2", "ME3"), "ME3", "date_naissance", D("2016-01-01")), 84000, apres_447(75000)),
  list("aucun membre", f_447[0L, ], 78000, apres_447(60000)),
  list("conjoint mort avant la survenance", poser_447(membres_447("ME1"), "ME1", "date_deces", D("2020-01-01")), 78000, apres_447(60000)),
  list("conjoint mort le jour de la survenance", poser_447(membres_447("ME1"), "ME1", "date_deces", D("2024-07-01")), 78000, apres_447(60000)),
  list("enfant trop âgé seul", membres_447("ME3"), 78000, apres_447(60000)),
  list("enfant sans naissance seul", sans_naissance_447(membres_447("ME2"), "ME2"), 78000, arret_447),
  list("lien autre seul", poser_447(membres_447("ME1"), "ME1", "lien", "autre"), 78000, apres_447(60000)),
  list("un enfant compté et un enfant sans naissance, sans D03a", sans_naissance_447(f_447, "ME3"), 82500, arret_447))
for (x in CAS_447) {
  verifier_egal(sprintf("%s : non instruit, capital %d, jugement_expert ; instruit : %s", x[[1L]], x[[3L]], paste(x[[4L]][1:2], collapse = " ")),
                list(capital_447(base_447(x[[2L]])), capital_447(base_447(x[[2L]], TRUE))), list(avant_447(x[[3L]]), x[[4L]]))
}
sans_concubin_447 <- modifier(pB, c("postes", "deces", P1, "parametres", "liens_conjoint_majoration"), c("conjoint", "partenaire_pacs"))
verifier_egal("conjoint de lien non admis à la majoration (concubin) : présence probante, majoration nulle ; avec un enfant compté 67 500, seul 69 000 (baisse de 9 000)",
              lapply(list(f_447, membres_447("ME1")), function(x) capital_447(base_447(poser_447(x, "ME1", "lien", "concubin")), sans_concubin_447)),
              list(avant_447(67500), avant_447(69000)))
verifier_egal("IAD non instruite, et capital non réclamé (P2) non instruit : famille connue, 82 500",
              list(capital_447(base_447(nature = "iad")),
                   capital_447(base_447(qualite = "non_identifie"), modifier(p, c("postes", "deces", P2, "parametres", "structure_familiale"),
                                                                           list(taux_conjoint = 0.6, nombre_enfants = 1.2)), P2)),
              list(avant_447(82500), avant_447(82500)))
verifier_egal("ligne de famille exclue pour engagement, non instruit : jamais probante, sans arrêt ; enfant ME2 (84 000), conjoint ME1 (76 500) ; instruit : arrêt",
              { exclure <- function(k, instruit = FALSE) { v <- b2_vue(base_447(instruit = instruit), A); v$exclu$engagement$famille[k] <- TRUE; capital_447(vue = v) }
                list(exclure(2L), exclure(1L), exclure(2L, TRUE)) },
              list(avant_447(84000), avant_447(76500), arret_447))
# D03a `regle`, loi 5 ans (0,4) ou 30 ans (0,6), limite 26 ans : 0,4 enfant à côté de ME2, compté comme handicapé (34 ans, borne
# de la censure) ; sans enfant compté, rien n'est imputé : moyenne du plan
pi_447 <- modifier(pB, c("postes", "deces", P1, "parametres", "loi_age_enfant"), list(age = c(5L, 30L), probabilite = c(0.4, 0.6)))
verifier_egal("D03a `regle` : avec un enfant compté, 1,4 enfant (85 500), instruit ou non ; code D03a ; sans enfant compté, moyenne du plan (84 000), aucun code",
              { d <- list(hypotheses = hyp_d("D03a", "regle"))
                x <- sans_naissance_447(poser_447(poser_447(f_447, "ME2", "situation", "handicape"), "ME2", "date_naissance", D("1990-01-01")), "ME3")
                list(capital_447(base_447(x), pi_447, declarations = d), capital_447(base_447(x, TRUE), pi_447, declarations = d),
                     capital_447(base_447(sans_naissance_447(membres_447("ME1", "ME2"), "ME2")), pi_447, declarations = d)) },
              list(avant_447(85500, "D03a"), avant_447(85500, "D03a"), avant_447(84000)))
verifier_egal("naissance d'enfant refusée (1800-01-01, D02c) : le poste arrête, instruit ou non ; capital forfaitaire non instruit : famille non lue, calculé",
              { x <- poser_447(f_447, "ME2", "date_naissance", D("1800-01-01"))
                b <- base_447(x)
                b$parametres <- rbind(b$parametres, b2_tab("parametres", id_garantie_souscrite = "GS1", parametre = "capital_forfaitaire", valeur = 50000))
                list(capital_447(base_447(x)), capital_447(base_447(x, TRUE)), capital_447(b)[1L]) },
              list(c("D02c", "DO1"), c("D02c", "DO1"), "50000.000000"))

section("engagement : statut sous une hypothèse de la vue, D02b et D03g (critère (4.7), § 5.8, source S2), #87")

# Plan de (4.7) : b2_plan() dont `donnees` est celui du plan `recommandees` de la base construite
# (seuils de D02c, p49), plus D03g en H (deux référentiels, poste tous, valeur regle) et
# les délais de seuils$d03g_delai_jours. Valeurs en dur : § 7.7, critère (4.7) ; (e) à (l)
# recalculées par un chemin indépendant du code (b87/temoins.R, visa d'actuary). R1 : facteur
# 1,015 x 1,024 = 1,03936 ; R3 : paiement de 40 000 le 2025-03-01 ; R3b : 140 928 / 73.
plan_87 <- function(delais = list(), hypotheses = hyp_d("D03g", "regle"), exclusions = NULL) {
  q <- p49
  if (length(delais)) q$donnees$seuils$d03g_delai_jours <- delais
  q$donnees$hypotheses <- hypotheses
  if (!is.null(exclusions)) q$donnees$exclusions <- exclusions
  q
}
dos_87 <- function(r, poste = P1) {
  d <- r$dossiers[r$dossiers$poste == poste, , drop = FALSE]
  list(d$id_dossier, d$etat, d$montant, d$statut_resultat, d$hypotheses_defaut)
}
cel_87 <- function(r, poste = P1) {
  q <- r$provisions[r$provisions$poste == poste & r$provisions$segmentation == "ensemble", , drop = FALSE]
  list(q$montant, q$nombre_dossiers, q$statut_resultat)
}
etat_87 <- function(base, plan) {
  cp <- ns$canoniser_plan(plan)
  e <- ns$etats_a_date(ns$vue_a_date(base, cp$arrete, cp$donnees, cp$conventions), "deces", "engagement")
  e$etat_dossier[e$id_dossier == "DO1"]
}
b_87 <- b2_base_capital()
b_87$evenements$date_saisie <- as.Date(NA)
verifier_egal("(4.7) (a) R1, date_saisie de EV1 manquante, D03g H, délai 0 : DO1 capital_du, 103 936, jugement_expert, D03g (avant : exact, vide)",
              { q <- plan_87(list(evenements = 0)); c(dos_87(calculer_provisions(b_87, q, tid)), etat_87(b_87, q)) },
              list("DO1", "deces", 103936, "jugement_expert", "D03g", "capital_du"), tolerance = TOL)
verifier_egal("(4.7) (b) délai 500 (visibilité 2026-01-28 > A) : DO1 ouvert, capital reconstitué 82 500, 85 747,20, jugement_expert, D03g (ligne invisible rattachée par cles_lignes_hypothese() ; avant : exact)",
              { q <- plan_87(list(evenements = 500)); c(dos_87(calculer_provisions(b_87, q, tid)), etat_87(b_87, q)) },
              list("DO1", "deces", 82500 * 1.03936, "jugement_expert", "D03g", "ouvert"), tolerance = TOL)
verifier_egal("(4.7) (c) témoin : date_saisie de EV1 renseignée (2024-09-16), même plan : 103 936 exact, vide",
              dos_87(calculer_provisions(b2_base_capital(), plan_87(list(evenements = 0)), tid)),
              list("DO1", "deces", 103936, "exact", ""), tolerance = TOL)
b_87d <- b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 40000))
b_87d$prestations$date_saisie <- as.Date(NA)
verifier_egal("(4.7) (d) provenance sans effet : R3, date_saisie de la prestation manquante, délai 0 puis 400 : 63 133,8082191781 dans les deux cas, jugement_expert, D03g (avant : exact, vide)",
              list(dos_87(calculer_provisions(b_87d, plan_87(list(prestations = 0)), tid)),
                   dos_87(calculer_provisions(b_87d, plan_87(list(prestations = 400)), tid))),
              rep(list(list("DO1", "deces", 63133.8082191781, "jugement_expert", "D03g")), 2L), tolerance = TOL)
# (e) R3b (capital payé au nominal le 2025-03-01) dont la clôture regle EV2 (effet 2025-03-01)
# a sa date_saisie manquante (D03g) : délai 0, clôture visible à A, dossier clos restitué à 0 ;
# délai 400 (visibilité 2026-04-05 > A), dossier non clos : 140 928 / 73
b_87e <- function(qualite = "conjoint_survivant") {
  b <- b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 100000), qualite = qualite)
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = "DO1",
                                             type_evenement = "cloture_dossier", date_effet = D("2025-03-01"),
                                             date_saisie = as.Date(NA), motif = "regle"))
  b
}
verifier_egal("(4.7) (e) dossier clos par une clôture rendue visible par D03g (délai 0) : DO1 restitué à 0 exact, jugement_expert, D03g, compté dans nombre_dossiers de P1 (partition du § 5.4) ; P2 sans dossier",
              (o_87e <- { r0 <- calculer_provisions(b_87e(), plan_87(list(evenements = 0)), tid)
                          r4 <- calculer_provisions(b_87e(), plan_87(list(evenements = 400)), tid)
                          list(dos_87(r0), cel_87(r0), cel_87(r0, P2), etat_87(b_87e(), plan_87(list(evenements = 0))),
                               dos_87(r4), cel_87(r4), etat_87(b_87e(), plan_87(list(evenements = 400)))) })[1:4],
              list(list("DO1", "deces", 0, "jugement_expert", "D03g"), list(0, 1L, "jugement_expert"), list(0, 0L, "exact"), "clos"))
verifier_egal("(4.7) (e) contre-témoin, délai 400 : DO1 capital_du, 1 930,5205479452054 (140 928 / 73), jugement_expert, D03g",
              o_87e[5:7],
              list(list("DO1", "deces", 140928 / 73, "jugement_expert", "D03g"), list(140928 / 73, 1L, "jugement_expert"),
                   "capital_du"), tolerance = TOL)
verifier_egal("(4.7) (e) partition : même dossier clos, bénéficiaire non identifié (critère de P2) : restitué à 0 dans P2, jugement_expert, D03g, compté dans nombre_dossiers de P2 ; P1 sans dossier",
              { r <- calculer_provisions(b_87e("non_identifie"), plan_87(list(evenements = 0)), tid)
                list(dos_87(r, P2), cel_87(r, P2), cel_87(r)) },
              list(list("DO1", "deces", 0, "jugement_expert", "D03g"), list(0, 1L, "jugement_expert"), list(0, 0L, "exact")))
# (h) EV2, doublon de contenu de EV1 (D01b), date_saisie manquante (D03g H) ; D01b exclu pour
# engagement : EV2 non lue (§ 5.3), DO1 exact, vide ; D01b conserver : jugement_expert, D03g ;
# témoin sans D03g (date_saisie de EV2 renseignée), D01b exclu : exact, vide
b_87h <- function(saisie) {
  b <- b2_base_capital()
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = "DO1",
                                             type_evenement = "fixation_capital", date_effet = D("2024-09-15"),
                                             date_saisie = saisie, montant = 100000))
  b
}
verifier_egal("(4.7) (h) ligne d'evenements sous D03g H exclue pour engagement par D01b : non lue, DO1 103 936 exact, vide, comme le témoin sans D03g ; D01b conserver : jugement_expert, D03g",
              list(dos_87(calculer_provisions(b_87h(as.Date(NA)), plan_87(list(evenements = 0),
                                                                        exclusions = excl_fam("D01b", "engagement")$exclusions), tid)),
                   dos_87(calculer_provisions(b_87h(D("2025-01-12")), plan_87(hypotheses = list(),
                                                                            exclusions = excl_fam("D01b", "engagement")$exclusions), tid)),
                   dos_87(calculer_provisions(b_87h(as.Date(NA)), plan_87(list(evenements = 0),
                                                                        exclusions = excl_fam("D01b", character(0))$exclusions), tid))),
              list(list("DO1", "deces", 103936, "exact", ""), list("DO1", "deces", 103936, "exact", ""),
                   list("DO1", "deces", 103936, "jugement_expert", "D03g")), tolerance = TOL)
# (i) sinistre SI1 à date_saisie manquante (D03g), délai 500 (visibilité 2026-01-14 > A) : SI1 et
# ses dossiers invisibles (règle 1), aucune unité (E17-2) ; bilan : une ligne D03g placée par
# référentiel ; témoin, délai 0 : DO1 103 936, jugement_expert, D03g
b_87i <- b2_base_capital()
b_87i$sinistres$date_saisie <- as.Date(NA)
verifier_egal("(4.7) (i) sinistre rendu invisible par D03g (délai 500) : aucune ligne de dossiers, P1 0 sur 0 dossier exact, hypotheses_defaut du bilan : D03g, 1 ligne par référentiel",
              (o_87i <- { r <- calculer_provisions(b_87i, plan_87(list(sinistres = 500)), tid)
                          h <- r$donnees$hypotheses_defaut
                          list(nrow(r$dossiers), cel_87(r), h$motif, h$referentiel, h$nombre,
                               dos_87(calculer_provisions(b_87i, plan_87(list(sinistres = 0)), tid))) })[1:5], list(0L, list(0, 0L, "exact"), c("D03g", "D03g"), c("comptes_sociaux", "solvabilite_2"), c(1L, 1L)))
verifier_egal("(4.7) (i) témoin délai 0 : DO1 103 936 jugement_expert D03g",
              o_87i[[6L]], list("DO1", "deces", 103936, "jugement_expert", "D03g"), tolerance = TOL)
# (j) arrêté égal à l'extraction (2026-03-31), taux 2026 de 0,02 (couverture de l'année) :
# D03g est un signalement, aucune hypothèse placée ; 103 936 x (1 + 0,02 x 90 / 365)
verifier_egal("(4.7) (j) arrêté égal à l'extraction, même base et même plan que (a) : aucune hypothèse dans vue$hypotheses, DO1 exact, vide, 104 448,5610958904 (= 103 936 x (1 + 0,02 x 90 / 365))",
              { q <- plan_87(list(evenements = 0))
                q$arrete <- D("2026-03-31")
                q$revalorisation$capital_deces$taux_par_annee <- c(`2024` = 0.03, `2025` = 0.024, `2026` = 0.02)
                cp <- ns$canoniser_plan(q)
                list(length(ns$vue_a_date(b_87, cp$arrete, cp$donnees, cp$conventions)$hypotheses),
                     dos_87(calculer_provisions(b_87, q, tid))) },
              list(0L, list("DO1", "deces", 103936 * (1 + 0.02 * 90 / 365), "exact", "")), tolerance = TOL)
# (k) R5 (a) au salaire manquant (D03c H, ensemble=30000) et un événement EV1 du dossier
# (demande_mise_a_jour, effet 2025-01-10) à date_saisie manquante (D03g H, délai 0)
b_87k <- b_49
b_87k$evenements <- b2_tab("evenements", id_evenement = "EV1", id_sinistre = "SI1", id_dossier = "DO1",
                           type_evenement = "demande_mise_a_jour", date_effet = D("2025-01-10"), date_saisie = as.Date(NA))
verifier_egal("(4.7) (k) D03c (S1) et D03g (S2) sur le même dossier : DO1 85 747,20, jugement_expert, hypotheses_defaut D03c;D03g",
              dos_87(calculer_provisions(b_87k, plan_87(list(evenements = 0),
                                                        c(hyp_d("D03g", "regle"), hyp_d("D03c", "ensemble=30000"))), tid)),
              list("DO1", "deces", 85747.2, "jugement_expert", "D03c;D03g"), tolerance = TOL)
# (l) accesseur de donnees : clé de la base d'une ligne placée, même invisible ; refus (erreur
# interne) d'une ligne non placée et d'une colonne qui n'est pas une clé du dictionnaire
v_87 <- local({ cp <- ns$canoniser_plan(plan_87(list(evenements = 500))); ns$vue_a_date(b_87, cp$arrete, cp$donnees, cp$conventions) })
verifier_egal("(4.7) (l) cles_lignes_hypothese() : EV1 invisible (délai 500) : valeurs_vue() NA, accesseur SI1 et DO1 ; ligne de evenements non placée (2) : erreur interne ; colonne montant (non clé) : erreur interne ; ligne de dossiers non placée : erreur interne",
              list(ns$valeurs_vue(v_87, "evenements", "id_sinistre"),
                   ns$cles_lignes_hypothese(v_87, "evenements", 1L, "id_sinistre"),
                   ns$cles_lignes_hypothese(v_87, "evenements", 1L, "id_dossier"),
                   grepl("erreur interne", motif_de(ns$cles_lignes_hypothese(v_87, "evenements", 2L, "id_sinistre"))),
                   grepl("erreur interne", motif_de(ns$cles_lignes_hypothese(v_87, "evenements", 1L, "montant"))),
                   grepl("erreur interne", motif_de(ns$cles_lignes_hypothese(v_87, "dossiers", 1L, "id_dossier")))),
              list(NA_character_, "SI1", "DO1", TRUE, TRUE, TRUE))
# `lignes` : vecteur numérique d'indices entiers, finis et positifs ; un logique (TRUE rend
# toutes les lignes), une chaîne, un indice fractionnaire, manquant, infini ou négatif est une
# erreur interne, même pour une ligne placée (ici EV1, ligne 1)
verifier_egal("(4.7) (l) cles_lignes_hypothese() : `lignes` d'un autre type ou hors indices entiers positifs (TRUE, \"1\", 1.5, NA, Inf, -1, 0) : erreur interne ; EV1 en double (1) ou en entier (1L) : SI1",
              list(vapply(list(TRUE, "1", 1.5, NA_integer_, Inf, -1, 0),
                          function(l) grepl("erreur interne", motif_de(ns$cles_lignes_hypothese(v_87, "evenements", l, "id_sinistre"))),
                          NA),
                   ns$cles_lignes_hypothese(v_87, "evenements", 1, "id_sinistre"),
                   ns$cles_lignes_hypothese(v_87, "evenements", 1L, "id_sinistre")),
              list(rep(TRUE, 7L), "SI1", "SI1"))
verifier("(4.7) une seule détection de S2 : hypotheses_vue_unites() définie une fois, dans R/engagement.R, appelée par la branche du capital de calculer_engagement() (.engagement_capital()), la branche des rentes (.rentes_calcul(), #281), provisions_individuelles() et provisions_collectives() ; cles_lignes_hypothese() définie une fois, dans R/donnees.R, appelée par hypotheses_vue_unites() seule",
         { src <- unlist(lapply(list.files(file.path(racine, "R"), "\\.R$", full.names = TRUE), readLines, encoding = "UTF-8"))
           sum(grepl("^hypotheses_vue_unites <- function", src)) == 1L &&
             any(grepl("^hypotheses_vue_unites <- function", readLines(file.path(racine, "R", "engagement.R"), encoding = "UTF-8"))) &&
             sum(grepl("^cles_lignes_hypothese <- function", src)) == 1L &&
             any(grepl("^cles_lignes_hypothese <- function", readLines(file.path(racine, "R", "donnees.R"), encoding = "UTF-8"))) &&
             "hypotheses_vue_unites" %in% all.names(body(ns$.engagement_capital)) &&
             "hypotheses_vue_unites" %in% all.names(body(ns$.rentes_calcul)) &&
             "hypotheses_vue_unites" %in% all.names(body(ns$provisions_individuelles)) &&
             "hypotheses_vue_unites" %in% all.names(body(ns$provisions_collectives)) &&
             identical(Filter(function(n) is.function(ns[[n]]) && "cles_lignes_hypothese" %in% all.names(body(ns[[n]])),
                              sort(ls(ns, all.names = TRUE), method = "radix")), "hypotheses_vue_unites") })
# Erratum v1.0.18 (constat M1 de l'audit, réserves R1 et R2 d'actuary, décision E18-1) : une
# unité sortie du calcul n'est restituée que si une ligne qui décide du filtre de sortie porte
# S2 ; l'unité restituée garde les deux lignes d'échéancier de capital_dossier, de flux 0
# (restitution des échéanciers `tous`).
tous_87 <- function(q) { q$restitution$echeanciers <- "tous"; q }
ech_87 <- function(r, cle = "DO1") {
  e <- r$echeanciers[r$echeanciers$cle == cle, , drop = FALSE]
  list(e$type_flux, e$flux, e$valeur_actuelle, e$date, e$probabilite, e$etat)
}
verifier_egal("(4.7) (e) R2 : dossier clos restitué (délai 0) : deux lignes d'échéancier capital_unique et frais, flux 0, valeur actuelle 0, datées de A + 1 (2026-01-01), probabilité 1, état deces",
              ech_87(calculer_provisions(b_87e(), tous_87(plan_87(list(evenements = 0))), tid)),
              list(c("capital_unique", "frais"), c(0, 0), c(0, 0), D(rep("2026-01-01", 2L)), c(1, 1), c("deces", "deces")))
# (m) R3b, clôture EV2 saisie le 2025-03-05 (au plus A), seule la prestation (paiement nominal
# du 2025-03-01) à date_saisie manquante sous D03g : la clôture ne doit rien à l'hypothèse
b_87m <- b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 100000))
b_87m$evenements <- rbind(b_87m$evenements, b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = "DO1",
                                                   type_evenement = "cloture_dossier", date_effet = D("2025-03-01"),
                                                   date_saisie = D("2025-03-05"), motif = "regle"))
b_87m$prestations$date_saisie <- as.Date(NA)
verifier_egal("(4.7) (m) contre-témoin : dossier clos par une clôture saisie, seule une prestation sous D03g (délai 0 puis 400) : pas d'unité, P1 0 sur 0 dossier exact (avant : DO1 restitué à 0, jugement_expert)",
              lapply(c(0, 400), function(d) { r <- calculer_provisions(b_87m, plan_87(list(prestations = d)), tid)
                                              list(nrow(r$dossiers), cel_87(r)) }),
              rep(list(list(0L, list(0, 0L, "exact"))), 2L))
# (o) même base, prestation saisie ; réouverture EV3 (effet 2025-06-01) à date_saisie manquante
# sous D03g : délai 400 (visibilité 2026-07-06 > A), réouverture invisible, dossier resté clos,
# restitué à 0 (E18-1) ; délai 0, réouverture visible : capital_du, 140 928 / 73
b_87o <- b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 100000))
b_87o$evenements <- rbind(b_87o$evenements, b2_tab("evenements", id_evenement = c("EV2", "EV3"), id_sinistre = "SI1",
                                                   id_dossier = "DO1", type_evenement = c("cloture_dossier", "reouverture_dossier"),
                                                   date_effet = D(c("2025-03-01", "2025-06-01")),
                                                   date_saisie = c(D("2025-03-05"), NA), motif = c("regle", NA)))
verifier_egal("(4.7) (o) réouverture placée sous D03g et rendue invisible (délai 400) : dossier clos restitué à 0 exact, jugement_expert, D03g, deux lignes d'échéancier de flux 0",
              (o_87o <- { q4 <- tous_87(plan_87(list(evenements = 400)))
                          r4 <- calculer_provisions(b_87o, q4, tid)
                          q0 <- plan_87(list(evenements = 0))
                          r0 <- calculer_provisions(b_87o, q0, tid)
                          list(etat_87(b_87o, q4), dos_87(r4), cel_87(r4), ech_87(r4), etat_87(b_87o, q0), dos_87(r0)) })[1:4],
              list("clos", list("DO1", "deces", 0, "jugement_expert", "D03g"), list(0, 1L, "jugement_expert"),
                   list(c("capital_unique", "frais"), c(0, 0), c(0, 0), D(rep("2026-01-01", 2L)), c(1, 1), c("deces", "deces"))))
verifier_egal("(4.7) (o) délai 0 (réouverture visible) : capital_du, 1 930,5205479452054 (140 928 / 73), jugement_expert, D03g",
              o_87o[5:6], list("capital_du", list("DO1", "deces", 140928 / 73, "jugement_expert", "D03g")), tolerance = TOL)
# m1 de l'audit (décision du mainteneur : restreindre) : l'accesseur n'admet que des colonnes
# d'identifiant ; famille (clé primaire id_membre;date_saisie), ligne ME1 placée sous D03g
b_87f <- b2_base_capital()
b_87f$famille$date_saisie[1L] <- as.Date(NA)
v_87f <- local({ cp <- ns$canoniser_plan(plan_87(list(famille = 0))); ns$vue_a_date(b_87f, cp$arrete, cp$donnees, cp$conventions) })
verifier_egal("(4.7) (l) accesseur restreint aux colonnes d'identifiant : famille ligne 1 placée, id_membre ME1, id_sinistre SI1 ; date_saisie (de la clé primaire) : erreur interne ; date_naissance : erreur interne",
              list(ns$cles_lignes_hypothese(v_87f, "famille", 1L, "id_membre"),
                   ns$cles_lignes_hypothese(v_87f, "famille", 1L, "id_sinistre"),
                   grepl("erreur interne.*colonne d'identifiant", motif_de(ns$cles_lignes_hypothese(v_87f, "famille", 1L, "date_saisie"))),
                   grepl("erreur interne.*colonne d'identifiant", motif_de(ns$cles_lignes_hypothese(v_87f, "famille", 1L, "date_naissance")))),
              list("ME1", "SI1", TRUE, TRUE))
verifier_egal("(4.7) (l) DO1 non instruit (#447) : ses lignes de famille sont lues, ME1 sous D03g : 85 747,20, jugement_expert, D03g ; témoin, date de saisie renseignée : aucun code",
              lapply(c(NA, "2024-09-10"), function(saisie) {
                b <- b2_base_capital(capital = NA, instruction = D(NA))
                b$famille$date_saisie[1L] <- D(saisie)
                dos_87(calculer_provisions(b, plan_87(list(famille = 0)), tid)) }),
              list(list("DO1", "deces", 85747.2, "jugement_expert", "D03g"), list("DO1", "deces", 85747.2, "jugement_expert", "")), tolerance = TOL)
# (p) contre-témoin (erratum v1.0.18, réserve R3) : clôture EV2 saisie ; seul un événement
# demande_mise_a_jour EV3 (effet 2025-06-01) à date_saisie manquante sous D03g, rendu visible
# (délai 0) : un type visible autre que cloture_dossier ou reouverture_dossier ne décide pas
b_87p <- b_87o
b_87p$evenements$type_evenement[b_87p$evenements$id_evenement == "EV3"] <- "demande_mise_a_jour"
verifier_egal("(4.7) (p) contre-témoin : dossier clos par une clôture saisie, seul un demande_mise_a_jour visible sous D03g : pas d'unité, P1 0 sur 0 dossier exact (avant : DO1 restitué à 0, jugement_expert)",
              { r <- calculer_provisions(b_87p, plan_87(list(evenements = 0)), tid); list(nrow(r$dossiers), cel_87(r)) },
              list(0L, list(0, 0L, "exact")))
verifier_egal("(4.7) (l) m3 : affiliations.college (composante de clé étrangère, hors id_*) : erreur interne ; id_assure admis par la borne de colonne (ligne non placée : erreur de ligne)",
              list(grepl("erreur interne.*colonne d'identifiant", motif_de(ns$cles_lignes_hypothese(v_87, "affiliations", 1L, "college"))),
                   grepl("non plac", motif_de(ns$cles_lignes_hypothese(v_87, "affiliations", 1L, "id_assure")))),
              list(TRUE, TRUE))
# (u) erratum v1.0.19 (réserve R7) : sinistre SI1 à deux dossiers ; DO1 clos par une clôture
# saisie, DO2 clos par une clôture sous D03g rendue visible (délai 0) ; la clôture de DO2 ne
# décide pas de celle de DO1 (lecture par id_dossier) ; D01b (doublon de contenu) en conserver
b_87u <- b2_base_capital()
b_87u$dossiers <- rbind(b_87u$dossiers, transform(b_87u$dossiers, id_dossier = "DO2"))
b_87u$beneficiaires <- rbind(b_87u$beneficiaires, transform(b_87u$beneficiaires, id_beneficiaire = "BE1b", id_dossier = "DO2"))
b_87u$evenements <- rbind(b_87u$evenements, transform(b_87u$evenements, id_evenement = "EV1b", id_dossier = "DO2"),
                          b2_tab("evenements", id_evenement = c("EV2", "EV3"), id_sinistre = "SI1", id_dossier = c("DO1", "DO2"),
                                 type_evenement = "cloture_dossier", date_effet = D("2025-03-01"),
                                 date_saisie = c(D("2025-03-05"), NA), motif = "sans_suite"))
verifier_egal("(4.7) (u) sinistre à deux dossiers, DO1 clos par une clôture saisie, DO2 par une clôture sous D03g visible : DO1 sans unité, DO2 restitué à 0, jugement_expert, D03g ; P1 0 sur 1 dossier jugement_expert (avant : DO1 et DO2 restitués)",
              { r <- calculer_provisions(b_87u, plan_87(list(evenements = 0), exclusions = excl_fam("D01b", character(0))$exclusions), tid)
                d <- r$dossiers
                list(d$id_dossier, d$montant, d$statut_resultat, d$hypotheses_defaut, cel_87(r)) },
              list("DO2", 0, "jugement_expert", "D03g", list(0, 1L, "jugement_expert")))

section("engagement : clé manquante ou vide dans les lectures S2 et la reconstitution du capital (#158 ; spécification donnees v1.8, § 2.2, B.4, « Clé vide », M396)")
# Appels internes sur une vue mutée (ctx$base, rétablie ou reconstruite à chaque cas) : aucun site
# n'est atteint par une base (sonde de #158 : une clé manquante ou vide refuse sa table en portée
# table, les postes sont arrêtés avant ces lectures). Chaque état pour "" et pour le témoin NA,
# contre un témoin à clés renseignées.
cles158 <- list(vide = "", manquante = NA_character_)
# Vue de la base `b` (b2_base_capital() par défaut) dont la base de la vue est mutée par `mut(base, cle)`
vue158 <- function(mut = NULL, cle = NULL, b = b2_base_capital()) {
  v <- b2_vue(b, A)
  if (!is.null(mut)) v$ctx$base <- mut(v$ctx$base, cle)
  v
}
# (1) lecture_unites() : une clé manquante ou vide ne rattache rien
verifier_egal("#158 (1) lecture_unites() : clés \"ASI1\", \"\" et NA : seule ASI1 est lue, rattachée à l'unité 1 ; \"\" et NA ne rattachent rien",
              ns$lecture_unites("sinistres", "id_assure", c("ASI1", "", NA))[c("cles", "unite")],
              list(cles = "ASI1", unite = 1L))
# (2) et (3) .lectures_dossiers() : clés des lectures de dossiers, contrats, sinistres et
# affiliations (clé composée assuré, contrat) du dossier DO1 / SI1 / GS1 / CT1 / AS1
lect158 <- function(mut = NULL, cle = NULL, d = "DO1", s = "SI1") {
  v <- vue158(mut, cle)
  e <- data.frame(id_dossier = d, id_sinistre = s, instruit = TRUE, stringsAsFactors = FALSE)
  l <- ns$.lectures_dossiers(v, e, TRUE, lues_p1)
  list(dossiers = l[[1L]]$cles, sinistres = l[[2L]]$cles, contrats = l[[7L]]$cles, affiliations = l[[8L]]$cles)
}
verifier_egal("#158 (2) témoin renseigné : DO1, SI1, CT1 et la clé d'affiliation AS1 / CT1",
              lect158(),
              list(dossiers = "DO1", sinistres = "SI1", contrats = "CT1", affiliations = "AS1\rCT1"))
for (k in names(cles158)) {
  cle <- cles158[[k]]
  verifier_egal(paste0("#158 (2) assuré du sinistre de clé ", k, " : aucune clé d'affiliation (jamais une clé composée à composante vide)"),
                lect158(function(b, c1) { b$sinistres$id_assure <- c1; b }, cle),
                list(dossiers = "DO1", sinistres = "SI1", contrats = "CT1", affiliations = character(0)))
  verifier_egal(paste0("#158 (2) contrat de la garantie souscrite de clé ", k, " : ni ligne de contrats ni clé d'affiliation"),
                lect158(function(b, c1) { b$garanties_souscrites$id_contrat <- c1; b }, cle),
                list(dossiers = "DO1", sinistres = "SI1", contrats = character(0), affiliations = character(0)))
  verifier_egal(paste0("#158 (3) dossier de clé ", k, " dans l'état et dans dossiers : aucun appariement (ni garantie souscrite, ni contrat, ni affiliation), aucune lecture de dossiers"),
                lect158(function(b, c1) { b$dossiers$id_dossier <- c1; b }, cle, d = cle),
                list(dossiers = character(0), sinistres = "SI1", contrats = character(0), affiliations = character(0)))
  verifier_egal(paste0("#158 (3) sinistre de clé ", k, " dans l'état et dans sinistres : aucun assuré, aucune clé d'affiliation, aucune lecture de sinistres"),
                lect158(function(b, c1) { b$sinistres$id_sinistre <- c1; b }, cle, s = cle),
                list(dossiers = "DO1", sinistres = character(0), contrats = "CT1", affiliations = character(0)))
  verifier_egal(paste0("#158 (3) garantie souscrite du dossier de clé ", k, " : aucun contrat, aucune clé d'affiliation"),
                lect158(function(b, c1) { b$garanties_souscrites$id_garantie_souscrite <- c1; b$dossiers$id_garantie_souscrite <- c1; b }, cle),
                list(dossiers = "DO1", sinistres = "SI1", contrats = character(0), affiliations = character(0)))
}
# (3) .reconstituer_capital() : DO1 ouvert (capital non fixé), taux_capital 2 x salaire 30 000
# + majorations de la famille (instruit : conjoint, deux enfants, § 7.4 R1), reconstitué
# (60 000 + 15 000 + 7 500 = 82 500 à A = 2025-12-31, avant revalorisation)
rec158 <- function(mut = NULL, cle = NULL, e_mut = NULL) {
  v <- vue158(b = b2_base_capital(capital = NA))
  e <- ns$etats_a_date(v, "deces", "engagement")   # état calculé avant la mutation de la vue
  if (!is.null(mut)) v$ctx$base <- mut(v$ctx$base, cle)
  if (!is.null(e_mut)) e <- e_mut(e, cle)
  r <- ns$.reconstituer_capital(v, e[e$etat_dossier == "ouvert", , drop = FALSE],
                                p$postes$deces$sinistres_declares_non_regles$parametres, p$conventions, P1)
  list(capital = r$capital, arret = r$arret)
}
verifier_egal("#158 (3) .reconstituer_capital() témoin renseigné : capital reconstitué 82 500, aucun arrêt",
              rec158(), list(capital = 82500, arret = NA_character_), tolerance = TOL)
for (k in names(cles158)) {
  cle <- cles158[[k]]
  verifier_egal(paste0("#158 (3) .reconstituer_capital(), dossier de clé ", k, " (état et dossiers) : aucune garantie souscrite ni paramètre, arrêt parametre_non_determine"),
                rec158(function(b, c1) { b$dossiers$id_dossier <- c1; b }, cle, function(e, c1) { e$id_dossier <- c1; e }),
                list(capital = NA_real_, arret = "parametre_non_determine"))
  verifier_egal(paste0("#158 (3) .reconstituer_capital(), garantie souscrite de clé ", k, " (dossiers, garanties_souscrites et parametres) : aucun paramètre lu, arrêt parametre_non_determine"),
                rec158(function(b, c1) { b$dossiers$id_garantie_souscrite <- c1; b$garanties_souscrites$id_garantie_souscrite <- c1
                                         b$parametres$id_garantie_souscrite <- c1; b }, cle),
                list(capital = NA_real_, arret = "parametre_non_determine"))
  verifier_egal(paste0("#158 (3) .reconstituer_capital(), contrat de clé ", k, " à la garantie souscrite et à l'affiliation : aucune affiliation, arrêt affiliation_non_determinee"),
                rec158(function(b, c1) { b$garanties_souscrites$id_contrat <- c1; b$affiliations$id_contrat <- c1; b }, cle),
                list(capital = NA_real_, arret = "affiliation_non_determinee"))
  verifier_egal(paste0("#158 (3) .reconstituer_capital(), assuré de clé ", k, " au sinistre et à l'affiliation : aucune affiliation, arrêt affiliation_non_determinee"),
                rec158(function(b, c1) { b$sinistres$id_assure <- c1; b$affiliations$id_assure <- c1; b }, cle),
                list(capital = NA_real_, arret = "affiliation_non_determinee"))
  verifier_egal(paste0("#158 (3) .reconstituer_capital(), sinistre de clé ", k, " (état et sinistres) : aucun assuré, arrêt affiliation_non_determinee"),
                rec158(function(b, c1) { b$sinistres$id_sinistre <- c1; b }, cle, function(e, c1) { e$id_sinistre <- c1; e }),
                list(capital = NA_real_, arret = "affiliation_non_determinee"))
}
# parametre_vue() : un paramètre de garantie souscrite de clé "" ou NA n'est apparié à aucune
# garantie souscrite, "" et NA compris (garanties "GS1", "" et NA ; exclusion du paramètre pour
# engagement : seule une ligne appariée est exclue). Avant #158 : une garantie "" prenait la valeur
# et l'exclusion d'un paramètre de clé ""
pv158 <- function(z) {
  v <- vue158()
  if (!is.null(z)) v$ctx$base$parametres$id_garantie_souscrite <- z
  v$exclu$engagement$parametres[] <- TRUE
  r <- ns$parametre_vue(v, "taux_capital", c("GS1", "", NA), "engagement")
  list(valeur = r$valeur, exclu = r$exclu)
}
verifier_egal("#158 (3) parametre_vue() : taux_capital de GS1, exclu pour engagement : valeur 2 et exclu pour GS1 seule ; paramètres de clé \"\" ou NA : aucune valeur, aucune exclusion, pour GS1, \"\" et NA",
              list(pv158(NULL), pv158(""), pv158(NA_character_)),
              list(list(valeur = c(2, NA, NA), exclu = c(TRUE, FALSE, FALSE)),
                   list(valeur = rep(NA_real_, 3L), exclu = rep(FALSE, 3L)),
                   list(valeur = rep(NA_real_, 3L), exclu = rep(FALSE, 3L))))
# (5) hypotheses_vue_unites() : base R1 de (4.7) (b_87, date_saisie de EV1 manquante), D03g en H, délai
# 0 : la ligne EV1 de evenements est placée ; la vue est construite une fois, la ligne est altérée
# après la construction (ctx est un environnement : la base est rétablie après chaque cas) et la
# lecture est passée à la main, sans lecture_unites(). Chaque unité porte D03g si la ligne lui est
# rattachée par ses clés.
v_158h <- local({ cp <- ns$canoniser_plan(plan_87(list(evenements = 0))); ns$vue_a_date(b_87, cp$arrete, cp$donnees, cp$conventions) })
s2_158 <- function(colonnes, cles, id_sinistre = "SI1", id_dossier = "DO1") {
  ctx <- v_158h$ctx
  base0 <- ctx$base
  on.exit(ctx$base <- base0)
  b <- base0
  b$evenements$id_sinistre[1L] <- id_sinistre
  b$evenements$id_dossier[1L] <- id_dossier
  ctx$base <- b
  ns$hypotheses_vue_unites(v_158h, "comptes_sociaux", P1, "engagement", length(cles),
                           list(list(table = "evenements", colonnes = colonnes, cles = cles, unite = seq_along(cles), admises = NULL)))
}
verifier_egal("#158 (5) hypotheses_vue_unites(), clé simple id_sinistre, unités \"SI1\" et \"\", ligne SI1 : D03g à l'unité \"SI1\" seule",
              s2_158("id_sinistre", c("SI1", "")), c("D03g", ""))
for (k in names(cles158)) {
  verifier_egal(paste0("#158 (5) hypotheses_vue_unites(), clé simple, ligne de clé ", k, " : aucune unité rattachée (la clé \"\" de l'unité 2 n'est pas appariée)"),
                s2_158("id_sinistre", c("SI1", ""), id_sinistre = cles158[[k]]), c("", ""))
}
verifier_egal("#158 (5) hypotheses_vue_unites(), clé composée (id_sinistre, id_dossier), unités \"SI1\\rDO1\" et \"SI1\\r\", ligne (SI1, DO1) : D03g à l'unité 1 seule",
              s2_158(c("id_sinistre", "id_dossier"), c("SI1\rDO1", "SI1\r")), c("D03g", ""))
verifier_egal("#158 (5) hypotheses_vue_unites(), clé composée, id_dossier de la ligne manquant : aucune unité rattachée (témoin NA, avant et après)",
              s2_158(c("id_sinistre", "id_dossier"), c("SI1\rDO1", "SI1\r"), id_dossier = NA_character_), c("", ""))
verifier_egal("#158 (5) hypotheses_vue_unites(), clé composée, id_dossier de la ligne \"\" : aucune unité rattachée, la composante vide de l'unité 2 n'est pas appariée (avant : D03g à l'unité 2)",
              s2_158(c("id_sinistre", "id_dossier"), c("SI1\rDO1", "SI1\r"), id_dossier = ""), c("", ""))

# (6) et (8b) calculer_engagement() : critères de P2, prestations capital et ligne de sinistres du
# dossier, appariés par apparier_cles() ; résultats inchangés (ces sites sont corrects tant que
# la population garantit des clés renseignées, M630). Clé "" ou NA du côté de la table lue :
# aucun appariement
c158 <- function(b, plan, poste, mut = NULL, cle = NULL) {
  v <- b2_vue(b, A)
  if (!is.null(mut)) v$ctx$base <- mut(v$ctx$base, cle)
  r <- ns$calculer_engagement(v, plan, tb, cat_g, "deces", poste)
  list(montant = r$cellules$montant, nombre_dossiers = r$cellules$nombre_dossiers)
}
# critère beneficiaire_non_identifie : DO1 de bénéficiaire non identifié est de P2, hors de P1 ;
# bénéficiaire de clé "" ou NA : non rattaché à DO1, DO1 reste de P1
verifier_egal("#158 (6) critère beneficiaire_non_identifie, témoin renseigné : DO1 de P2 (103 936), P1 vide",
              c158(non_reclame, p, P2), list(montant = 103936, nombre_dossiers = 1L), tolerance = TOL)
# zéros exacts par construction (aucun dossier : somme vide)
verifier_egal("#158 (6) critère beneficiaire_non_identifie, témoin renseigné : P1 vide (0 exact)",
              c158(non_reclame, p, P1), list(montant = 0, nombre_dossiers = 0L))
for (k in names(cles158)) {
  verifier_egal(paste0("#158 (6) critère beneficiaire_non_identifie, id_dossier du bénéficiaire ", k, " : DO1 non rattaché, hors de P2, de P1 (103 936)"),
                c158(non_reclame, p, P1, function(b, c1) { b$beneficiaires$id_dossier <- c1; b }, cles158[[k]]),
                list(montant = 103936, nombre_dossiers = 1L), tolerance = TOL)
  # zéros exacts par construction (aucun dossier : somme vide)
  verifier_egal(paste0("#158 (6) critère beneficiaire_non_identifie, id_dossier du bénéficiaire ", k, " : P2 vide (0 exact)"),
                c158(non_reclame, p, P2, function(b, c1) { b$beneficiaires$id_dossier <- c1; b }, cles158[[k]]),
                list(montant = 0, nombre_dossiers = 0L))
}
# critère sans_evenement (12 mois) : un événement récent du dossier l'écarte de P2 ; événement
# récent de clé de dossier "" ou NA : non rattaché, DO1 reste de P2
b158ev <- b2_base_capital()
b158ev$evenements <- rbind(b158ev$evenements, b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = "DO1",
                                                    type_evenement = "demande_mise_a_jour", date_effet = D("2025-06-01"),
                                                    date_saisie = D("2025-06-02")))
verifier_egal("#158 (6) critère sans_evenement, témoin renseigné : événement récent (2025-06-01) de DO1, DO1 hors de P2",
              c158(b158ev, p_sans_ev, P2), list(montant = 0, nombre_dossiers = 0L))
for (k in names(cles158)) {
  verifier_egal(paste0("#158 (6) critère sans_evenement, id_dossier de l'événement récent ", k, " : non rattaché à DO1, DO1 de P2 (103 936)"),
                c158(b158ev, p_sans_ev, P2, function(b, c1) { b$evenements$id_dossier[2L] <- c1; b }, cles158[[k]]),
                list(montant = 103936, nombre_dossiers = 1L), tolerance = TOL)
}
# prestations capital (capital_deces_dossier(), .annees_employees()) : un paiement de clé de dossier
# "" ou NA n'est imputé à aucun dossier ; témoin : paiement imputé à DO1
b158pa <- b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 40000))
verifier_egal("#158 (8b) prestations capital, témoin renseigné : paiement de 40 000 imputé à DO1 (63 133,8082191781, R3) ; sans paiement 103 936",
              list(c158(b158pa, p, P1)$montant, c158(b2_base_capital(), p, P1)$montant),
              list(63133.8082191781, 103936), tolerance = TOL)
for (k in names(cles158)) {
  verifier_egal(paste0("#158 (8b) prestations capital, id_dossier du paiement ", k, " : paiement imputé à aucun dossier, montant 103 936 comme sans paiement"),
                c158(b158pa, p, P1, function(b, c1) { b$prestations$id_dossier <- c1; b }, cles158[[k]])$montant,
                103936, tolerance = TOL)
}

section("engagement : arrêt par unité sur un refus de valeur de portée ligne (#72 ; spécification donnees v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6, § 2 et § 11.5)")

# Un poste qui lit la colonne refusée (condition (1)) n'est arrêté que si une ligne refusée est
# lue pour une de ses unités (condition (2) : lignes lues du § 5.8, rattachées par clés ;
# rattachement non déterminé, Kleene), avec le motif du refus et le premier dossier en cause ;
# avant #72, tout poste qui lit la colonne était arrêté. Base : capital fixé de DO1 (100 000),
# paiement PR1 de 10 000 ; témoin calculé.
c72 <- function(r) list(r$cellules$montant, r$cellules$motif_arret, attr(r$cellules, "identifiant_arret"),
                        attr(r$cellules, "refus_ligne"))
b72 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 10000))
t72 <- c72(eng(b72, p))
# garantie incapacite GS2 du même contrat, arrêt de travail SI2 et son dossier DO2, indemnité
# journalière PRI de montant `ij` (négatif : D09, refus de portée ligne)
inc72 <- function(b, ij) within(b, {
  garanties_souscrites <- rbind(garanties_souscrites, b2_tab("garanties_souscrites", id_garantie_souscrite = "GS2", id_contrat = "CT1",
    code_garantie = "incapacite", college = "ensemble", date_effet = D("2020-01-01"), type_assiette = "salaire_reference",
    type_franchise = "continue", regle_complement = "forfaitaire", periodicite_prestation = "mensuelle", terme_prestation = "echu",
    periodicite_cotisation = "annuelle"))
  parametres <- rbind(parametres, b2_tab("parametres", id_garantie_souscrite = "GS2", parametre = "franchise_jours", valeur = 30))
  sinistres <- rbind(sinistres, b2_tab("sinistres", id_sinistre = "SI2", id_assure = "AS1", nature_sinistre = "arret_travail",
    date_survenance = D("2024-02-01"), date_declaration = D("2024-02-05"), canal_declaration = "assure", gestionnaire = "interne",
    date_saisie = D("2024-02-06")))
  dossiers <- rbind(dossiers, b2_tab("dossiers", id_dossier = "DO2", id_sinistre = "SI2", id_garantie_souscrite = "GS2",
                                     date_ouverture = D("2024-02-07")))
  prestations <- rbind(prestations, b2_tab("prestations", id_prestation = "PRI", id_dossier = "DO2", type_prestation = "indemnite_journaliere",
    nature_mouvement = "paiement", date_reglement = D("2024-04-01"), montant = ij, date_saisie = D("2024-04-01"),
    debut_periode = D("2024-03-01"), fin_periode = D("2024-03-31")))
})
verifier_egal("#72 (a) : indemnité journalière négative (D09) du dossier incapacite DO2 : la ligne n'est lue par aucune unité, P1 et P2 calculés, égaux au témoin (avant #72 : arrêtés D09) ; refus de portée ligne",
              list(c72(eng(inc72(b72, -100), p)), b2_vue(inc72(b72, -100), A)$bilan$refus_tables$portee,
                   t72[[1L]], c72(eng(inc72(b72, 100), p))),
              list(t72, "ligne", 93619.6196721311, t72), tolerance = TOL)
# zéro exact par construction (aucun dossier à ce poste : somme vide)
verifier_egal("#72 (a) : dossier incapacite DO2 négatif : P2 à 0 exact, sans arrêt",
              c72(eng(inc72(b72, -100), p, P2)), list(0, NA_character_, NULL, NULL))
verifier_egal("#72 (b) : paiement PR1 de DO1 négatif (D09) : P1 arrêté (D09, DO1, ligne 1 de refus_tables), P2 calculé (DO1 est de P1 : bénéficiaire identifié)",
              list(c72(eng(within(b72, prestations$montant[1L] <- -10000), p)),
                   c72(eng(within(b72, prestations$montant[1L] <- -10000), p, P2))),
              list(list(NA_real_, "D09", "DO1", 1L), list(0, NA_character_, NULL, NULL)))
# (c) qualité du bénéficiaire BE1 de DO1 hors domaine : la partition P1 / P2 de DO1 n'est pas
# déterminée (Kleene), DO1 est une unité possible de P1 et de P2, qui lisent la ligne : les deux
# arrêtés, hors_domaine, DO1 ; (d) date d'effet de EV1 (fixation de DO1) hors bornes (D02c), à
# l'extraction (2026-03-31 ; avant l'extraction, la date refusée rend la visibilité de EV1 non
# déterminée et la règle (iii) arrête P1 et P2, règle 3 du § 6 inchangée, #105) : critère
# beneficiaire_non_identifie (DO1 de P1, déterminé) : P1 seul arrêté ; critère sans_evenement
# (6 mois) : la partition dépend de la date refusée, P1 et P2 arrêtés
p72_se <- p
p72_se$postes$deces$capitaux_non_reclames$parametres$critere <- "sans_evenement"
p72_se$postes$deces$capitaux_non_reclames$parametres$mois_sans_evenement <- 6L
b72d <- within(b72, evenements$date_effet[1L] <- D("2027-06-01"))
AX72 <- D("2026-03-31")
verifier_egal("#72 (c) et (d) : qualité de BE1 refusée : P1 et P2 arrêtés (hors_domaine, DO1) ; date d'effet de EV1 refusée (D02c) : critère beneficiaire_non_identifie, P1 seul arrêté ; critère sans_evenement, P1 et P2 arrêtés",
              list(c72(eng(within(b72, beneficiaires$qualite[1L] <- "ami"), p)), c72(eng(within(b72, beneficiaires$qualite[1L] <- "ami"), p, P2)),
                   b2_vue(b72d, AX72)$bilan$refus_tables$motif,
                   c72(eng(b72d, p, arrete = AX72))[[2L]], c72(eng(b72d, p, P2, arrete = AX72))[[2L]],
                   c72(eng(b72d, p72_se, arrete = AX72))[[2L]], c72(eng(b72d, p72_se, P2, arrete = AX72))[[2L]]),
              list(list(NA_real_, "hors_domaine", "DO1", 1L), list(NA_real_, "hors_domaine", "DO1", 1L), "D02c",
                   "D02c", NA_character_, "D02c", "D02c"))
# (e) type_assiette de GS1 refusé : la ligne de garanties_souscrites de la garantie du dossier est
# lue par unité (§ 5.8, erratum v1.0.23, #174 (2/2)) : P1 arrêté (hors_domaine, DO1) ; DO1 est de
# P1 (bénéficiaire identifié), P2 n'a aucune unité qui lise la ligne : calculé, 0 (avant #174
# (2/2) : table sans liste, repli de #72, P1 et P2 arrêtés sans identifiant ; visa M780) ;
# (f) salaire de AF1 négatif (D09) : lu pour un
# capital reconstitué (DO1 sans fixation) : P1 arrêté (D09, DO1) après le calcul du capital ;
# capital fixé : l'affiliation n'est pas lue, P1 calculé (témoin)
b72f <- within(b2_base_capital(capital = NA), affiliations$salaire_reference[1L] <- -30000)
verifier_egal("#72 (e) et (f) : type_assiette de GS1 refusé : P1 arrêté (hors_domaine, DO1), P2 calculé 0 (#174) ; salaire de AF1 refusé (D09) : capital reconstitué, P1 arrêté (D09, DO1) ; capital fixé, P1 calculé",
              list(c72(eng(within(b72, garanties_souscrites$type_assiette[1L] <- "autre"), p)),
                   c72(eng(within(b72, garanties_souscrites$type_assiette[1L] <- "autre"), p, P2)),
                   c72(eng(b72f, p)), c72(eng(within(b72, affiliations$salaire_reference[1L] <- -30000), p))),
              list(list(NA_real_, "hors_domaine", "DO1", 1L), list(0, NA_character_, NULL, NULL),
                   list(NA_real_, "D09", "DO1", 1L), t72))
# (g) paiement PR1 négatif (D09) saisi après l'arrêté (2026-02-01, invisible à A, visibilité
# déterminée) : la ligne n'est pas dans la vue, le calcul ne la lit pas : P1 calculé (103 936,
# capital revalorisé sans le paiement) ; (h) date d'ouverture de DO1 hors bornes (D02c), à
# l'extraction, critère sans_evenement (6 mois) : la partition de DO1 dépend de la date refusée,
# P1 et P2 arrêtés (D02c, DO1)
b72g <- within(b72, { prestations$montant[1L] <- -10000; prestations$date_saisie[1L] <- D("2026-02-01")
                      prestations$date_reglement[1L] <- D("2026-02-01") })
b72h <- within(b72, dossiers$date_ouverture[1L] <- D("1890-01-01"))
verifier_egal("#72 (g) et (h) : paiement refusé invisible à l'arrêté : P1 calculé (103 936) ; date d'ouverture de DO1 refusée, critère sans_evenement, à l'extraction : P1 et P2 arrêtés (D02c, DO1)",
              list(c72(eng(b72g, p)), c72(eng(b72h, p72_se, arrete = AX72)), c72(eng(b72h, p72_se, P2, arrete = AX72))),
              list(list(103936, NA_character_, NULL, NULL), list(NA_real_, "D02c", "DO1", 1L), list(NA_real_, "D02c", "DO1", 1L)),
              tolerance = TOL)

section("engagement : constructeur unique des lignes lues par unité, voie du capital (#174, commit 1/2, résultats identiques)")
# (1) test de suppression, statique (plan de Bdr-b4, P2) : lecture_unites() n'est appelée que par
# les deux constructeurs des lignes lues par unité, .lectures_dossiers() (P1, P2) et
# .lectures_contrats() (P3), et par l'exception nommée .lignes_sous_hypothese() (unités : les
# lignes de la table, sinistres ou contrats ; nommée .sinistres_sous_hypothese() en 1/2) ; chaque constructeur est appelé une fois par fonction de sa famille, avant
# le premier retour de calculer_engagement() et de calculer_risque_en_cours() ; la population de P3
# n'est lue que par .population_p3() et la voie du capital que par .voie_capital() ; la composante
# cout_moyen (.cout_moyen_capital(), #258) lit les deux mêmes fonctions de la famille. Avant (f387e10) :
# lecture_unites() appelée aussi par calculer_risque_en_cours(), provisions_individuelles() et
# provisions_collectives() ; .lectures_contrats(), .population_p3() et .voie_capital() absentes.
appelants_174 <- function(f) {
  Filter(function(n) is.function(ns[[n]]) && f %in% all.names(body(ns[[n]])), sort(ls(ns, all.names = TRUE), method = "radix"))
}
appels_174 <- function(f, g) sum(all.names(body(ns[[g]])) == f)
avant_retour_174 <- function(f, g) {
  d <- deparse(body(ns[[g]]), width.cutoff = 500L)
  length(grep(paste0(f, "("), d, fixed = TRUE)) == 1L && grep(paste0(f, "("), d, fixed = TRUE) < min(grep("return(", d, fixed = TRUE), Inf)
}
famille_p3_174 <- c("calculer_risque_en_cours", "provisions_collectives", "provisions_individuelles")
verifier_egal("#174 (1/2) suppression : lecture_unites() appelée par .lectures_contrats(), .lectures_dossiers(), l'exception .lignes_sous_hypothese(), la branche des rentes .rentes_calcul() (#281), celle des rentes à constituer .rentes_constituer_calcul() (#316), la composante cout_moyen des tardifs des rentes .cout_moyen_rentes() (#327) et la provision d'invalidité en attente .engagement_passage() (#391, versions candidates de la garantie liée) et .lectures_maintien() (maintien de la garantie décès, #414), .lectures_second_deces() et .engagement_conjoint() (capital dû au second décès, #430), .lectures_porteur() (règle du porteur, #443) et .lectures_ouverture() (dossiers à ouvrir, #445) seules ; .lectures_dossiers() par la population de P1 et P2 (.population_capital_deces(), appelée par .engagement_capital()), .cout_moyen_capital() (#258), la branche des indemnités journalières (.engagement_indemnites(), #345) et celle de la provision d'invalidité en attente (.engagement_passage(), #391) seules, une fois chacune, avant tout retour ; .lectures_contrats() et .population_p3() par les trois fonctions de P3, une fois chacune, avant tout retour de calculer_risque_en_cours() ; .voie_capital() par .reconstituer_capital(), .population_capital_deces(), .cout_moyen_capital() (#258), .capital_maintien_deces() (#414) et .lectures_second_deces() (#430)",
              list(appelants_174("lecture_unites"), appelants_174(".lectures_dossiers"), appels_174(".lectures_dossiers", ".population_capital_deces"),
                   avant_retour_174(".lectures_dossiers", ".population_capital_deces"),
                   avant_retour_174(".population_capital_deces", ".engagement_capital"),
                   appels_174(".lectures_dossiers", ".cout_moyen_capital"), avant_retour_174(".lectures_dossiers", ".cout_moyen_capital"),
                   appels_174(".lectures_dossiers", ".engagement_indemnites"),
                   avant_retour_174(".lectures_dossiers", ".engagement_indemnites"),
                   appels_174(".lectures_dossiers", ".engagement_passage"), avant_retour_174(".lectures_dossiers", ".engagement_passage"),
                   appelants_174(".lectures_contrats"), vapply(famille_p3_174, function(g) appels_174(".lectures_contrats", g), 0L),
                   appelants_174(".population_p3"), vapply(famille_p3_174, function(g) appels_174(".population_p3", g), 0L),
                   avant_retour_174(".lectures_contrats", "calculer_risque_en_cours"), appelants_174(".voie_capital")),
              list(c(".cout_moyen_rentes", ".engagement_conjoint", ".engagement_passage", ".lectures_contrats", ".lectures_dossiers", ".lectures_maintien",
                     ".lectures_ouverture", ".lectures_porteur", ".lectures_second_deces",
                     ".lignes_sous_hypothese", ".rentes_calcul", ".rentes_constituer_calcul"),
                   c(".cout_moyen_capital", ".engagement_indemnites", ".engagement_passage", ".population_capital_deces"), 1L, TRUE, TRUE, 1L, TRUE,
                   1L, TRUE, 1L, TRUE,
                   famille_p3_174, stats::setNames(rep(1L, 3L), famille_p3_174),
                   famille_p3_174, stats::setNames(rep(1L, 3L), famille_p3_174), TRUE,
                   c(".capital_maintien_deces", ".cout_moyen_capital", ".lectures_second_deces", ".population_capital_deces", ".reconstituer_capital")))
# (2) une ligne rattache la même unité pour S2 et pour l'arrêt par unité (une seule liste, lue par
# hypotheses_vue_unites() et par refus_ligne_unites()) : base R1 de (4.7) (EV1 de SI1 et DO1, date
# de saisie manquante, D03g sous H, délai 0 : ligne placée, visible), plus un dossier DO0 (sinistre
# SI0 de l'assuré AS0) rangé avant DO1. S2 : D03g à l'unité de DO1 seule ; arrêt (EV1 tenue pour
# refusée) : unité de DO1 seule. Un élément de champ `s2` FALSE (lecture_unites(), V3 (c)) n'est
# pas lu par S2 et reste lu par l'arrêt.
b_174 <- b_87
b_174$assures <- rbind(transform(b_174$assures, id_assure = "AS0"), b_174$assures)
b_174$sinistres <- rbind(transform(b_174$sinistres, id_sinistre = "SI0", id_assure = "AS0"), b_174$sinistres)
b_174$dossiers <- rbind(transform(b_174$dossiers, id_dossier = "DO0", id_sinistre = "SI0"), b_174$dossiers)
v_174 <- local({ cp <- ns$canoniser_plan(plan_87(list(evenements = 0))); ns$vue_a_date(b_174, cp$arrete, cp$donnees, cp$conventions) })
e_174 <- ns$etats_a_date(v_174, "deces", "engagement")
l_174 <- ns$.lectures_dossiers(v_174, e_174, FALSE, lues_p1)
l_174_sans_s2 <- lapply(l_174, function(l) { l$s2 <- FALSE; l })
verifier_egal("#174 (1/2) même ligne, même unité : dossiers DO0, DO1 ; EV1 sous D03g : S2 à DO1 seul (\"\", \"D03g\") ; EV1 refusée : arrêt par DO1 seul ; éléments de champ s2 FALSE : aucun code S2, arrêt inchangé",
              list(e_174$id_dossier, v_174$retenu$evenements,
                   ns$hypotheses_vue_unites(v_174, "comptes_sociaux", P1, "engagement", 2L, l_174),
                   ns$refus_ligne_unites(v_174, "engagement", 2L, l_174, "evenements", TRUE),
                   ns$hypotheses_vue_unites(v_174, "comptes_sociaux", P1, "engagement", 2L, l_174_sans_s2),
                   ns$refus_ligne_unites(v_174, "engagement", 2L, l_174_sans_s2, "evenements", TRUE)),
              list(c("DO0", "DO1"), TRUE, c("", "D03g"), c(FALSE, TRUE), c("", ""), c(FALSE, TRUE)))
# (3) voie du capital (.voie_capital(), seule fonction de choix, lue par .reconstituer_capital()) :
# DO1 ouvert (capital non fixé), GS1 à taux_capital 2 : reconstitution, capital reconstitué
# (`reconstitue`), aucun arrêt ; capital_forfaitaire 50 000 ajouté : forfait, capital 50 000 ;
# taux_capital retiré : aucune, arrêt parametre_non_determine ; paramètres de GS1 exclus pour
# engagement (vue altérée, comme pv158()) : non déterminée (NA), arrêt parametre_non_determine
voie_174 <- function(b, exclus = FALSE) {
  v <- b2_vue(b, A)
  if (exclus) v$exclu$engagement$parametres[] <- TRUE
  e <- ns$etats_a_date(v, "deces", "engagement")
  r <- ns$.reconstituer_capital(v, e, p$postes$deces[[P1]]$parametres, p$conventions, P1)
  list(ns$.voie_capital(v, "GS1")$voie, r$reconstitue, r$arret, r$capital)
}
b_174r <- b2_base_capital(capital = NA)
verifier_egal("#174 (1/2) .voie_capital() et .reconstituer_capital() : reconstitution (82 500), forfait (50 000), aucune (arrêt), non déterminée (arrêt)",
              list(voie_174(b_174r),
                   voie_174(within(b_174r, parametres <- rbind(parametres, transform(parametres[1L, ], parametre = "capital_forfaitaire",
                                                                                     valeur = 50000)))),
                   voie_174(within(b_174r, parametres <- parametres[parametres$parametre != "taux_capital", ])),
                   voie_174(b_174r, exclus = TRUE)),
              list(list("reconstitution", TRUE, NA_character_, 82500), list("forfait", FALSE, NA_character_, 50000),
                   list("aucune", FALSE, "parametre_non_determine", NA_real_),
                   list(NA_character_, FALSE, "parametre_non_determine", NA_real_)), tolerance = TOL)
# (4) lignes lues construites avant tout retour, lecture d'une colonne refusée : parametres.valeur
# de chaînes (refus type_incompatible, portée colonne, que la vue garde brute) : P1 et P2 arrêtés
# par le bilan (type_incompatible), sans lecture convertie de la colonne (le harnais tourne sous
# options(warn = 2) : un avertissement de conversion serait une erreur). Mesure de la version de
# travail avant ce test : avertissement « NAs introduced by coercion » dans parametre_vue() ;
# f387e10 : même résultat, sans avertissement (colonne lue après le retour du bilan).
b_174t <- within(b2_base_capital(capital = NA), { parametres$valeur <- as.character(parametres$valeur); parametres$valeur[1L] <- "abc" })
verifier_egal("#174 (1/2) parametres.valeur de chaînes (type_incompatible) : P1 et P2 arrêtés par le bilan, sans avertissement de conversion",
              lapply(c(P1, P2), function(q) eng(b_174t, p, q)$cellules[c("statut_calcul", "motif_arret")]),
              rep(list(data.frame(statut_calcul = "arrete", motif_arret = "type_incompatible", stringsAsFactors = FALSE)), 2L))
# (5) dossier de l'état sans identifiant, avant le retour du bilan (constat m1 de l'audit de #174
# (1/2)) : base R1 à l'extraction (arrêté = extraction : vue totale, la table dossiers refusée
# reste retenue, règle 3), dossier sans identifiant ajouté (sinistre SI0 de l'assuré AS0) :
# dossiers refusée (manquant_obligatoire, portée table) ; appel direct de calculer_engagement() :
# P1 et P2 arrêtés par le bilan (manquant_obligatoire), sans l'erreur interne « dossier de l'état
# sans identifiant ». f387e10 : même résultat ; version de travail avant la reprise : erreur
# interne pour P1 et P2.
b_174m <- b2_base_capital(extraction = A)
b_174m$assures <- rbind(transform(b_174m$assures, id_assure = "AS0"), b_174m$assures)
b_174m$sinistres <- rbind(transform(b_174m$sinistres, id_sinistre = "SI0", id_assure = "AS0"), b_174m$sinistres)
b_174m$dossiers <- rbind(transform(b_174m$dossiers, id_dossier = NA_character_, id_sinistre = "SI0"), b_174m$dossiers)
verifier_egal("#174 (1/2) m1 : dossier retenu sans identifiant (vue totale, dossiers refusée) : état sans identifiant ; P1 et P2 arrêtés manquant_obligatoire par le bilan, sans erreur interne",
              list(ns$etats_a_date(b2_vue(b_174m, A), "deces", "engagement")$id_dossier,
                   lapply(c(P1, P2), function(q) motif_de(eng(b_174m, p, q)$cellules[c("statut_calcul", "motif_arret")])),
                   lapply(c(P1, P2), function(q) eng(b_174m, p, q)$cellules[c("statut_calcul", "motif_arret")])),
              list(c(NA, "DO1"), list("aucun", "aucun"),
                   rep(list(data.frame(statut_calcul = "arrete", motif_arret = "manquant_obligatoire", stringsAsFactors = FALSE)), 2L)))

section("engagement : lignes lues par unité complétées, repli de #72 retiré, code de garantie refusé (#174, commit 2/2 ; erratum B2 v1.0.23 et v1.0.24, donnees 1.9.4 ; M780)")
# Critères de valeur (C174-1 à C174-17) : tests/unitaires/calculer_provisions_periodes.R ; population de P3
# (C174-18, C174-19) : tests/unitaires/risque_en_cours.R.
# (1) C174-13, couverture (statique) : pour chaque poste de deces, les tables de lectures.csv, hors
# extraction (refus d'appel, erratum donnees 1.9.4, (ii)), sont des tables des constructeurs des
# lignes lues par unité (.lectures_dossiers() pour P1 et P2, .lectures_contrats() pour P3) ;
# argument `repli` retiré d'arret_refus_ligne() ; une ligne candidate sur une table hors de
# `listees` est une erreur interne (appel direct : PR1 refusée D09, liste réduite à dossiers).
# Avant (9847b90) : garanties_souscrites et parametres absentes des deux constructeurs, repli
# (arrêt sans identifiant).
v_174b <- b2_vue(b2_base_capital(capital = NA), A)
pp_174b <- p
pop_174b <- ns$.population_p3(v_174b, ns$.gs_deces_p3(v_174b), pp_174b)
tables_174b <- list(P1 = unique(vapply(ns$.lectures_dossiers(v_174b, ns$etats_a_date(v_174b, "deces", "engagement"), TRUE, lues_p1), `[[`, "", "table")),
                    P3 = unique(vapply(ns$.lectures_contrats(v_174b, pop_174b, as.numeric(A), "prospective_prime_declaree", ns$.lues_p3(cat_g)), `[[`, "", "table")))
lect_174b <- cat_g$lectures[cat_g$lectures$code_garantie == "deces" & cat_g$lectures$table != "extraction", , drop = FALSE]
b_174e <- within(b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 10000)), prestations$montant[1L] <- -10000)
v_174e <- b2_vue(b_174e, A)
pa_174e <- ns$postes_a_arreter(cat_g, v_174e$bilan, p$postes, ns$parties_ligne())
verifier_egal("#174 (2/2) C174-13 : tables de lectures.csv (hors extraction) incluses dans les tables des constructeurs, par poste ; `repli` absent des arguments d'arret_refus_ligne() ; table candidate hors de `listees` : erreur interne",
              list(vapply(split(lect_174b$table, lect_174b$poste)[c(P1, P2, "provision_mathematique_temporaire_deces")],
                          function(t) all(t %in% tables_174b[[if ("cotisations" %in% t) "P3" else "P1"]]), NA),
                   "repli" %in% names(formals(ns$arret_refus_ligne)),
                   tryCatch(ns$arret_refus_ligne(v_174e, pa_174e, paste("deces", P1, sep = "/"), "engagement", 1L, list(), "DO1", "dossiers"),
                            error = function(e) grepl("arret_refus_ligne() : ligne de port", conditionMessage(e), fixed = TRUE) &&
                              grepl("table prestations lue par deces/sinistres_declares_non_regles, table sans liste", conditionMessage(e),
                                    fixed = TRUE))),
              list(c(sinistres_declares_non_regles = TRUE, capitaux_non_reclames = TRUE, provision_mathematique_temporaire_deces = TRUE),
                   FALSE, TRUE))
# (2) C174-14, extension du test de suppression de 1/2 : seuls les éléments de garanties_souscrites
# et de parametres portent `s2` FALSE (V3 (c)), dans les deux constructeurs ; statique : D02a est
# le seul motif de .MOTIFS_HYPOTHESE_VUE dont les tables (defauts.csv) admettent
# garanties_souscrites, aucun n'admet parametres (motif de V3 (c) : ces lignes n'entrent dans
# aucune source S2 en v1).
s2_faux_174 <- function(l) sort(unique(vapply(Filter(function(x) identical(x$s2, FALSE), l), `[[`, "", "table")), method = "radix")
def_174 <- ns$dictionnaire()$defauts
tables_motif_174 <- lapply(stats::setNames(ns$.MOTIFS_HYPOTHESE_VUE, ns$.MOTIFS_HYPOTHESE_VUE),
                           function(m) strsplit(def_174$tables[def_174$code == m], ";", fixed = TRUE)[[1L]])
verifier_egal("#174 (2/2) C174-14 : éléments de champ s2 FALSE : garanties_souscrites et parametres seuls (P1, P2 et P3) ; motifs de S2 admettant garanties_souscrites : D02a seul ; admettant parametres : aucun ; admettant cotisations : D02a seul (dates inconnues, jamais une ligne cachée : la case « cotisation cachée » de .population_p3() n'est pas codée)",
              list(s2_faux_174(ns$.lectures_dossiers(v_174b, ns$etats_a_date(v_174b, "deces", "engagement"), TRUE, lues_p1)),
                   s2_faux_174(ns$.lectures_contrats(v_174b, pop_174b, as.numeric(A), "prospective_prime_declaree", ns$.lues_p3(cat_g))),
                   names(Filter(function(t) "garanties_souscrites" %in% t, tables_motif_174)),
                   names(Filter(function(t) "parametres" %in% t, tables_motif_174)),
                   names(Filter(function(t) "cotisations" %in% t, tables_motif_174))),
              list(c("garanties_souscrites", "parametres"), c("garanties_souscrites", "parametres"), "D02a", character(0), "D02a"))
# (3) parametre_vue(), élément `refuse` (avis d'actuary, Q1) : ligne retenue du paramètre refusée de
# portée ligne sur `valeur` (age_fin_garantie de GS1 à -67, D09), valeur non masquée (-67) ;
# colonne `valeur` de chaînes (type_incompatible) : refusé pour tout paramètre présent, valeur NA ;
# paramètre absent : non refusé. Témoin : aucune valeur refusée.
pv_174 <- function(b, nom) { r <- ns$parametre_vue(b2_vue(b, A), nom, c("GS1", "GSX")); r[c("valeur", "refuse")] }
verifier_egal("#174 (2/2) parametre_vue() : élément refuse (ligne refusée de portée ligne, colonne non numérique ; paramètre absent : FALSE), valeur non masquée",
              list(pv_174(within(bR_174 <- b2_base_capital(capital = NA), parametres$valeur[2L] <- -67), "age_fin_garantie"),
                   pv_174(bR_174, "age_fin_garantie"),
                   pv_174(within(bR_174, parametres$valeur <- as.character(parametres$valeur)), "taux_capital"),
                   pv_174(bR_174, "capital_forfaitaire")),
              list(list(valeur = c(-67, NA), refuse = c(TRUE, FALSE)), list(valeur = c(67, NA), refuse = c(FALSE, FALSE)),
                   list(valeur = c(NA_real_, NA), refuse = c(TRUE, FALSE)), list(valeur = c(NA_real_, NA), refuse = c(FALSE, FALSE))))
# (4) état non déterminé et filtre par nom des lignes de parametres (P1, P2) : chaque ligne de
# parametres de GS1 (taux_capital, age_fin_garantie, majoration_conjoint, majoration_enfant) est
# tenue pour refusée seule, les autres non : est-elle lue par DO1 (refus_ligne_unites()) ? bR
# (ouvert) : lignes 1, 3 et 4 (noms de .PARAMETRES_CAPITAL), jamais age_fin_garantie (ligne 2,
# non refusée quand une ligne de capital l'est) ; b0 (capital_du) : aucune ; b0 dont le montant
# de EV1 (colonne lue par l'automate) est refusé (D09, portée ligne : état non déterminé) :
# lignes 1, 3 et 4 ; b0 dont EV1 est exclu pour engagement (vue altérée après etats_a_date(),
# comme pv158()) : aucune. Ajusté à la reprise de #175 (erratum donnees 1.9.6, (i), visé) : un
# événement exclu sort de la famille et ne rend plus l'état non déterminé (avant : lignes 1, 3
# et 4) ; le cas du montant refusé est ajouté pour garder la couverture de l'état non déterminé.
lp_par_174 <- function(b, exclure_ev = FALSE) {
  v <- b2_vue(b, A)
  e <- ns$etats_a_date(v, "deces", "engagement")
  if (exclure_ev) v$exclu$engagement$evenements[1L] <- TRUE
  l <- ns$.lectures_dossiers(v, e, FALSE, lues_p1)
  vapply(seq_len(nrow(b$parametres)), function(k) ns$refus_ligne_unites(v, "engagement", nrow(e), l, "parametres",
                                                                         seq_len(nrow(b$parametres)) == k), NA)
}
b0_174p <- b2_base_capital()
verifier_egal("#174 (2/2) parametres lus, ligne par ligne : bR (ouvert) lignes 1, 3, 4 (age_fin_garantie non lue) ; b0 (capital_du) aucune ; b0, montant de EV1 refusé : lignes 1, 3, 4 ; b0, EV1 exclu pour engagement : aucune (1.9.6 (i))",
              list(lp_par_174(bR_174), lp_par_174(b0_174p), lp_par_174(within(b0_174p, evenements$montant[1L] <- -1e5)),
                   lp_par_174(b0_174p, TRUE)),
              list(c(TRUE, FALSE, TRUE, TRUE), rep(FALSE, 4L), c(TRUE, FALSE, TRUE, TRUE), rep(FALSE, 4L)))
# (5) colonnes lues par l'automate (.COLONNES_AUTOMATE_EVENEMENTS, état non déterminé) : celles
# d'evenements que lisent P1 et P2 dans lectures.csv, hors id_sinistre (test statique ; avis
# d'actuary sur 2/2, correction 1)
verifier_egal("#174 (2/2) .COLONNES_AUTOMATE_EVENEMENTS = colonnes d'evenements de lectures.csv pour P1 et pour P2, hors id_sinistre",
              lapply(c(P1, P2), function(q) setdiff(cat_g$lectures$colonne[cat_g$lectures$code_garantie == "deces" &
                                                                         cat_g$lectures$poste == q & cat_g$lectures$table == "evenements"],
                                                    "id_sinistre")),
              rep(list(ns$.COLONNES_AUTOMATE_EVENEMENTS), 2L))

section("engagement : exposition aux lignes de portée ligne, postes_arretes indépendant de la préséance (#175 ; spécification donnees v1.9, § 9.2, erratum 1.9.4, (iii))")
# Condition (2) de postes_arretes évaluée par la famille avant tout retour, sans tenir compte des
# autres causes d'arrêt du poste ; son résultat (lignes de refus_tables) est l'attribut
# `refus_ligne` de toute cellule rendue ; motif et identifiant d'arrêt inchangés (première cause).
# Avant (a3219d4) : l'attribut ne portait que les lignes qui arrêtaient le poste par leur propre
# retour (NULL sous un arrêt antérieur ; sans les lignes différées sous un arrêt de phase 1).
c175 <- function(r) list(r$cellules$montant, r$cellules$motif_arret, attr(r$cellules, "identifiant_arret"),
                         attr(r$cellules, "refus_ligne"))
b0_175 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 10000))
bR_175 <- b2_base_capital(capital = NA, paiements = data.frame(date = D("2024-10-01"), montant = 10000))
# (1) .voie_capital(), élément reconstitution_possible (cas (e)) : GS1 et GSX (garantie hors de la
# vue) ; taux_capital seul : reconstitution possible ; capital_forfaitaire de 50 000 ajouté : FALSE
# (valeur connue) ; ce capital refusé (D09, -50 000) : possible (inconnu) ; ni taux_capital ni
# capital_forfaitaire : FALSE (absence connue) ; paramètres de GS1 exclus pour engagement (vue
# altérée) : possible ; GSX : toujours possible. Avant (a3219d4) : élément absent.
rp_175 <- function(b, exclus = FALSE) {
  v <- b2_vue(b, A)
  if (exclus) v$exclu$engagement$parametres[] <- TRUE
  ns$.voie_capital(v, c("GS1", "GSX"))$reconstitution_possible
}
bF_175 <- within(b2_base_capital(capital = NA), parametres <- rbind(parametres, b2_tab("parametres", id_garantie_souscrite = "GS1",
                                                                                     parametre = "capital_forfaitaire", valeur = 50000)))
verifier_egal("#175 .voie_capital() reconstitution_possible : taux seul TRUE ; capital forfaitaire connu FALSE, refusé TRUE ; ni l'un ni l'autre FALSE ; paramètres exclus TRUE ; garantie hors de la vue TRUE",
              list(rp_175(b2_base_capital(capital = NA)), rp_175(bF_175), rp_175(within(bF_175, parametres$valeur[5L] <- -50000)),
                   rp_175(within(b2_base_capital(capital = NA), parametres <- parametres[parametres$parametre != "taux_capital", ])),
                   rp_175(bF_175, exclus = TRUE)),
              list(c(TRUE, TRUE), c(FALSE, TRUE), c(TRUE, TRUE), c(FALSE, TRUE), c(TRUE, TRUE)))
# (2) cas (a) : salaire_reference de type character (type_incompatible, portée colonne : P1 et P2
# arrêtés par le bilan, table affiliations, qui ne décide pas de la population) et PR1 de DO1
# négatif (D09, ligne 2 de refus_tables) : P1, dont DO1 est l'unité, est exposé à la ligne 2 ;
# P2 ne l'est pas. Cas (b) : id_beneficiaire de BE1 manquant (portée table, beneficiaires décide
# de la partition) et PR1 négatif : P1 et P2 exposés à la ligne 2. Avant (a3219d4) : NULL partout.
verifier_egal("#175 cas (a) et (b) : P1 et P2 arrêtés par le bilan, motif inchangé ; (a) P1 exposé à PR1 (ligne 2), P2 non ; (b) P1 et P2 exposés",
              list(c175(eng(within(b0_175, { affiliations$salaire_reference <- as.character(affiliations$salaire_reference)
                                             prestations$montant[1L] <- -10000 }), p)),
                   c175(eng(within(b0_175, { affiliations$salaire_reference <- as.character(affiliations$salaire_reference)
                                             prestations$montant[1L] <- -10000 }), p, P2)),
                   c175(eng(within(b0_175, { beneficiaires$id_beneficiaire[1L] <- NA; prestations$montant[1L] <- -10000 }), p)),
                   c175(eng(within(b0_175, { beneficiaires$id_beneficiaire[1L] <- NA; prestations$montant[1L] <- -10000 }), p, P2))),
              list(list(NA_real_, "type_incompatible", NA_character_, 2L), list(NA_real_, "type_incompatible", NA_character_, NULL),
                   list(NA_real_, "manquant_obligatoire", NA_character_, 2L), list(NA_real_, "manquant_obligatoire", NA_character_, 2L)))
# (3) cas (e) et (f) : capital reconstitué (DO1 ouvert, taux_capital), salaire de AF1 négatif
# (D09, ligne 1, affiliations, table différée) et PR1 négatif (D09, ligne 2) : P1 arrêté par PR1
# (phase 1 : D09, DO1, motif et identifiant inchangés), exposé aux deux lignes ; P2 calculé (0),
# sans exposition. Cas (d) : qualité de BE1 refusée (hors_domaine, ligne 2 ; partition non
# déterminée, DO1 unité possible des deux postes) et salaire de AF1 négatif (ligne 1) : P1 et P2
# arrêtés (hors_domaine, DO1), exposés aux deux lignes ; capital fixé (DO1 capital_du, état
# déterminé) : affiliations non lues, exposés à la ligne 2 seule. Avant (a3219d4) : 2L partout.
verifier_egal("#175 cas (d), (e) et (f) : arrêt de phase 1 ou de partition, motif et identifiant inchangés ; ligne différée d'affiliations comprise dans l'exposition d'une unité ouverte de capital reconstitué ; non lue d'un dossier capital_du",
              list(c175(eng(within(bR_175, { affiliations$salaire_reference[1L] <- -30000; prestations$montant[1L] <- -10000 }), p)),
                   c175(eng(within(bR_175, { affiliations$salaire_reference[1L] <- -30000; prestations$montant[1L] <- -10000 }), p, P2)),
                   c175(eng(within(bR_175, { affiliations$salaire_reference[1L] <- -30000; beneficiaires$qualite[1L] <- "ami" }), p)),
                   c175(eng(within(bR_175, { affiliations$salaire_reference[1L] <- -30000; beneficiaires$qualite[1L] <- "ami" }), p, P2)),
                   c175(eng(within(b0_175, { affiliations$salaire_reference[1L] <- -30000; beneficiaires$qualite[1L] <- "ami" }), p, P2))),
              list(list(NA_real_, "D09", "DO1", 1:2), list(0, NA_character_, NULL, NULL),
                   list(NA_real_, "hors_domaine", "DO1", 1:2), list(NA_real_, "hors_domaine", "DO1", 1:2),
                   list(NA_real_, "hors_domaine", "DO1", 2L)))
# (4) erratum donnees 1.9.6, (i) (reprise ; visé) : capital fixé (b2_base_capital(), taux_capital
# présent), salaire de AF1 négatif (D09). T3 (garde) : EV1, seule fixation, exclu pour engagement
# (vue altérée) : l'automate ne le lit pas, DO1 ouvert, capital reconstitué : P1 arrêté (D09, DO1),
# ligne 1 (inchangé). Cas de Q1 : seconde fixation EV2, EV1 exclu : DO1 capital_du, état
# déterminé, affiliations non lues : P1 calculé (103 936), sans exposition. Avant la reprise :
# exposé à la ligne 1 (postes_arretes listait un poste calculé) ; a3219d4 : sans exposition.
q1_175 <- function(deux) {
  b <- within(b2_base_capital(), affiliations$salaire_reference[1L] <- -30000)
  if (deux) b$evenements <- rbind(b$evenements, transform(b$evenements, id_evenement = "EV2"))
  v <- b2_vue(b, A)
  v$exclu$engagement$evenements[1L] <- TRUE
  c175(ns$calculer_engagement(v, p, tb, cat_g, "deces", P1))
}
verifier_egal("#175 1.9.6 (i) : EV1 exclu pour engagement : seule fixation, P1 arrêté (D09, DO1), ligne 1 ; deux fixations, P1 calculé 103 936, sans exposition",
              list(q1_175(FALSE), q1_175(TRUE)),
              list(list(NA_real_, "D09", "DO1", 1L), list(103936, NA_character_, NULL, NULL)), tolerance = TOL)
# (5) constat M1 de la revue finale (#175 ; erratum donnees 1.9.4, (iii) (e)) : table parametres
# refusée en portée table (ligne au nom manquant, manquant_obligatoire) : ses lignes sont
# illisibles, l'absence de capital_forfaitaire et de taux_capital n'est pas connue : voie non
# déterminée (NA), reconstitution possible. Témoins : parametres à zéro ligne (absence connue :
# « aucune », FALSE) ; base intacte (« reconstitution », TRUE). Vue totale (A = extraction,
# 2026-03-31 : la table refusée n'est pas masquée, ses valeurs sont lues), ligne taux_capital
# retirée et ligne au nom manquant : voie NA, reconstitution possible. Avant (eeb6ce1) :
# « aucune », FALSE pour la table refusée (lue comme une absence connue), à A comme à la vue
# totale.
vc_175 <- function(b, a = A) { x <- ns$.voie_capital(b2_vue(b, a), "GS1"); list(x$voie, x$reconstitution_possible) }
nm_175 <- b2_tab("parametres", id_garantie_souscrite = "GS1", parametre = NA_character_, valeur = 1)
verifier_egal("#175 .voie_capital() : table parametres refusée en portée table (nom manquant) : voie NA, reconstitution possible, à A et à la vue totale (sans taux_capital) ; parametres vide : aucune, FALSE ; base intacte : reconstitution, TRUE",
              list(vc_175(within(b2_base_capital(capital = NA), parametres <- rbind(parametres, nm_175))),
                   vc_175(within(b2_base_capital(capital = NA), parametres <- rbind(parametres[parametres$parametre != "taux_capital", ], nm_175)),
                          D("2026-03-31")),
                   vc_175(within(b2_base_capital(capital = NA), parametres <- parametres[0L, ])),
                   vc_175(b2_base_capital(capital = NA))),
              list(list(NA_character_, TRUE), list(NA_character_, TRUE), list("aucune", FALSE), list("reconstitution", TRUE)))

section("engagement : composante cout_moyen du poste tardifs, coût d'un tardif (#258 ; spécification de B3b, partie C)")

# Point d'appel composante_engagement() (§ C.1), appelé directement au rang 3 : la population et
# les unités sont construites ici comme l'orchestration les passera (rang 4b, #259), à partir des
# triangles annuels de maille ensemble (reconstituer_triangles(), lu par les tests seuls).
# Valeurs en dur : § C.14 (calcul indépendant de la consultation 0b-2, c4.R et c5.R), tolérance
# mixte 1e-10 ; identical() pour les identités (§ C.15, points 2, 8 et 10). Paramètres des plans
# de référence : taux_sans_suite 0, taux_chargement_psap 0,01, survenances_cout 3,
# taux_evolution_capitaux 0 ; paramètres de reconstitution égaux à ceux de P1 (Q9).
source(file.path(racine, "tests", "references.R"))
TARD <- "tardifs"
# Catalogue de test : lignes de lectures du poste tardifs (§ C.13 : celles de P1, moins les 4
# lignes de beneficiaires, les 7 de prestations et contrats.nature_contrat, soit 45) ; le catalogue
# du package ne porte le poste qu'au rang 4b (#259). Sans elles, ni S2 ni l'arrêt par unité ne
# lisent de ligne pour le poste (colonnes_lues() vide).
# Depuis le rang 4b (#259), le catalogue du package porte ces lignes (composante cout_moyen) :
# cat_t est le catalogue du package ; cat_sans, le même sans les lignes du poste (témoin).
cat_t <- cat_g
cat_sans <- cat_g
cat_sans$lectures <- cat_g$lectures[cat_g$lectures$poste != TARD, ]
rownames(cat_sans$lectures) <- NULL
# Plan : composante cout_moyen déclarée sous postes$deces$tardifs, frais du poste ; `...`
# remplace des paramètres de la composante.
cm_plan <- function(plan, methode = "cout_moyen_capital", ...) {
  p1 <- plan$postes$deces$sinistres_declares_non_regles$parametres
  par <- list(taux_sans_suite = 0, structure_familiale = p1$structure_familiale,
              age_limite_enfant_majoration = p1$age_limite_enfant_majoration,
              liens_conjoint_majoration = p1$liens_conjoint_majoration, survenances_cout = 3L,
              date_deces = "milieu_periode", taux_evolution_capitaux = 0)
  par[names(list(...))] <- list(...)
  plan$postes$deces$tardifs <- list(cout_moyen = list(methode = methode, parametres = par))
  plan$frais$deces$tardifs <- list(comptes_sociaux = list(taux_chargement_psap = 0.01))
  plan
}
# Entrées d'un couple de référence : vue, plan canonique, tables par usage, unités (périodes
# annuelles du triangle, aucune à valoriser) et population (unités du triangle).
cm_couple <- function(couple) {
  i <- match(couple, COUPLES_REFERENCE$couple)
  e <- entrees_couple(i)
  cp <- canoniser_plan(e$plan)
  v <- ns$vue_a_date(e$base, cp$arrete, cp$donnees, cp$conventions)
  t <- ns$reconstituer_triangles(v, "deces", "nombres", "an", "ensemble")$triangles[[1L]]
  an <- as.integer(t$survenance)
  list(vue = v, plan = cp, tables = tables_reference(COUPLES_REFERENCE$donnees[i]),
       unites = data.frame(segment = "ensemble", survenance = t$survenance, debut = as.Date(sprintf("%d-01-01", an)),
                           fin = as.Date(sprintf("%d-12-31", an)), a_valoriser = FALSE, stringsAsFactors = FALSE),
       pop = data.frame(segment = "ensemble", survenance = t$unites$survenance, id_dossier = t$unites$id_dossier,
                        id_sinistre = t$unites$id_sinistre, stringsAsFactors = FALSE))
}
cm <- function(x, valoriser, plan = cm_plan(x$plan), unites = x$unites, pop = x$pop, vue = x$vue, catalogue = cat_g) {
  unites$a_valoriser <- unites$survenance %in% valoriser
  ns$composante_engagement(vue, plan, x$tables, catalogue, "deces", TARD, "cout_moyen", unites, pop)
}
# Base de B2 (b2_base_capital(), DO1 décédé le 2024-07-01, A = 2025-12-31) : unités 2023 à 2025,
# 2025 à valoriser ; population {DO1} en 2024 ; catalogue de test.
u_b2 <- data.frame(segment = "ensemble", survenance = c("2023", "2024", "2025"),
                   debut = D(c("2023-01-01", "2024-01-01", "2025-01-01")), fin = D(c("2023-12-31", "2024-12-31", "2025-12-31")),
                   a_valoriser = c(FALSE, FALSE, TRUE), stringsAsFactors = FALSE)
pop_b2 <- data.frame(segment = "ensemble", survenance = "2024", id_dossier = "DO1", id_sinistre = "SI1", stringsAsFactors = FALSE)
cm_b2 <- function(base, plan = cm_plan(p), declarations = NULL, catalogue = cat_t, vue = b2_vue(base, A, declarations)) {
  ns$composante_engagement(vue, plan, tb, catalogue, "deces", TARD, "cout_moyen", u_b2, pop_b2)
}
# arrêt (motif, identifiant) et exposition ; colonnes du coût et de son détail
arret_cm <- function(r) list(if (identical(r$arret, NA)) NA else unlist(r$arret, use.names = FALSE), r$refus_ligne)
COLS_C14 <- c("survenance", "date_deces_conventionnelle", "dossiers_fenetre", "capital_moyen", "facteur_revalorisation", "valeur",
              "variance_processus", "variance_estimation", "motif_variance", "statut_resultat", "part_sans_suite_observee",
              "cv_capitaux_fenetre", "capital_max_fenetre", "capitaux_reconstitues_fenetre")
c14 <- function(r) as.list(r$unites[COLS_C14])
produit_cm <- function(r) identical(r$unites$valeur, r$unites$capital_moyen * r$unites$facteur_revalorisation *
                                      r$unites$facteur_issue * r$unites$facteur_frais)
x_j2 <- cm_couple("J2")
x_j4 <- cm_couple("J4")
x_v1 <- cm_couple("V1")
x_v2 <- cm_couple("V2")
x_c1 <- cm_couple("C1")
r_j2 <- cm(x_j2, "2024")
r_j4 <- cm(x_j4, "2024")
r_v1 <- cm(x_v1, "2025")
r_v2 <- cm(x_v2, "2024")
r_c1 <- cm(x_c1, "2025")
r_v1e <- cm(x_v1, "2025", cm_plan(x_v1$plan, taux_evolution_capitaux = 0.02))
p_v1r <- cm_plan(x_v1$plan, "cout_moyen_capital_reglement", delai_reglement_jours = 30L)
p_v1r$revalorisation$capital_deces$taux_futur <- 0.03
r_v1r <- cm(x_v1, "2025", p_v1r)
r_v1t <- cm(x_v1, "2025", cm_plan(x_v1$plan, taux_sans_suite = 0.2))

verifier_egal("composante cout_moyen : catalogue du package, 45 lignes de lectures de la composante cout_moyen du décès (§ C.13 ; les tardifs des rentes ont les leurs, #328)",
              sum(cat_t$lectures$code_garantie == "deces" & cat_t$lectures$poste == TARD & cat_t$lectures$composante == "cout_moyen"), 45L)
# part_sans_suite_observee, nulle, se compare à part (après V2)
sans_part <- function(x) x[names(x) != "part_sans_suite_observee"]
verifier_egal("(C.15, 1) § C.14, J2 et J4 : 2024, t = 2024-07-01, n_f 1, c̄ 89 400, F 1,015, coût 91 648,41, variances NA (variance_capitaux_non_definie), approximation_numerique, sans suite 0, cv NA, max 89 400, reconstitués 0 ; sans arrêt",
              list(sans_part(c14(r_j2)), sans_part(c14(r_j4)), r_j2$arret, r_j4$arret),
              c(rep(list(list(survenance = "2024", date_deces_conventionnelle = D("2024-07-01"), dossiers_fenetre = 1L,
                              capital_moyen = 89400, facteur_revalorisation = 1.0149999999999999, valeur = 91648.409999999989,
                              variance_processus = NA_real_, variance_estimation = NA_real_,
                              motif_variance = "variance_capitaux_non_definie", statut_resultat = "approximation_numerique",
                              cv_capitaux_fenetre = NA_real_, capital_max_fenetre = 89400,
                              capitaux_reconstitues_fenetre = 0L)), 2L), list(NA, NA)), tolerance = TOL)
verifier_egal("(C.15, 1) § C.14, V1 : 2025, t = 2025-07-01, n_f 13, c̄ 98 092,307692307688, F 1,015041095890411, coût 100 563,40073340359, variances 1 949 852 649,0194595 et 149 988 665,3091892, approximation_numerique, sans suite 0 (5 clos), cv 0,43909748036335017, max 200 000, reconstitués 5",
              sans_part(c14(r_v1)),
              list(survenance = "2025", date_deces_conventionnelle = D("2025-07-01"), dossiers_fenetre = 13L,
                   capital_moyen = 98092.307692307688, facteur_revalorisation = 1.015041095890411, valeur = 100563.40073340359,
                   variance_processus = 1949852649.0194595, variance_estimation = 149988665.3091892, motif_variance = NA_character_,
                   statut_resultat = "approximation_numerique",
                   cv_capitaux_fenetre = 0.43909748036335017, capital_max_fenetre = 200000, capitaux_reconstitues_fenetre = 5L),
              tolerance = TOL)
verifier_egal("(C.15, 1) § C.14, V2 : 2024, n_f 11, c̄ 87 797,727272727279, F 1,015, coût 90 005,840113636354, variances 814 589 549,52613783 et 74 053 595,411467075, approximation_numerique, sans suite 0 (4 clos), cv 0,31710181449752006, max 126 675, reconstitués 4",
              sans_part(c14(r_v2)),
              list(survenance = "2024", date_deces_conventionnelle = D("2024-07-01"), dossiers_fenetre = 11L,
                   capital_moyen = 87797.727272727279, facteur_revalorisation = 1.0149999999999999, valeur = 90005.840113636354,
                   variance_processus = 814589549.52613783, variance_estimation = 74053595.411467075, motif_variance = NA_character_,
                   statut_resultat = "approximation_numerique",
                   cv_capitaux_fenetre = 0.31710181449752006, capital_max_fenetre = 126675, capitaux_reconstitues_fenetre = 4L),
              tolerance = TOL)
# zéros exacts par construction (aucun motif de clôture sans suite : 0 / nombre de dossiers clos)
verifier_egal("(C.15, 1) § C.14, J2, J4, V1 et V2 : part_sans_suite_observee 0 exacte",
              c(c14(r_j2)$part_sans_suite_observee, c14(r_j4)$part_sans_suite_observee,
                c14(r_v1)$part_sans_suite_observee, c14(r_v2)$part_sans_suite_observee), c(0, 0, 0, 0))
verifier_egal("(C.15, 1) § C.14, C1 en appel direct : 2025, n_f 5, c̄ 93 000 (DOR5B, famille connue, 82 500 ; #447), F 1,0120328767123288, coût 95 060,24810958904, variances 95 990 740,4964825 et 19 198 148,0992965, jugement_expert (DOR5B, non instruit), sans suite NA, cv 0,103066072648821, max 100 000, reconstitués 2",
              c14(r_c1),
              list(survenance = "2025", date_deces_conventionnelle = D("2025-07-01"), dossiers_fenetre = 5L,
                   capital_moyen = 93000, facteur_revalorisation = 1.0120328767123288, valeur = 95060.24810958904,
                   variance_processus = 95990740.496482536, variance_estimation = 19198148.099296506, motif_variance = NA_character_,
                   statut_resultat = "jugement_expert", part_sans_suite_observee = NA_real_,
                   cv_capitaux_fenetre = 0.10306607264882159, capital_max_fenetre = 100000, capitaux_reconstitues_fenetre = 2L),
              tolerance = TOL)
verifier_egal("(C.15, 1) § C.14, V1 sous e = 0,02 : c̄ 99 538,579443613271, F idem V1, coût 102 046,10624943815, jugement_expert ; V1 « règlement » (30 jours, taux_futur 0,03) : c̄ idem V1, F 1,015041095890411 x 1,0024657534246575 = 1,0175439369487709, coût 100 811,36528315718, jugement_expert ; V1 sous τ = 0,2 : coût 80 450,720586722877, variances 3 177 961 729,9463067 et 95 992 745,797881112, jugement_expert",
              list(as.list(r_v1e$unites[c("capital_moyen", "facteur_revalorisation", "valeur", "statut_resultat")]),
                   as.list(r_v1r$unites[c("capital_moyen", "facteur_revalorisation", "valeur", "statut_resultat")]),
                   as.list(r_v1t$unites[c("capital_moyen", "facteur_revalorisation", "valeur", "variance_processus",
                                          "variance_estimation", "facteur_issue", "statut_resultat")])),
              list(list(capital_moyen = 99538.579443613271, facteur_revalorisation = 1.015041095890411, valeur = 102046.10624943815,
                        statut_resultat = "jugement_expert"),
                   list(capital_moyen = 98092.307692307688, facteur_revalorisation = 1.0175439369487709, valeur = 100811.36528315718,
                        statut_resultat = "jugement_expert"),
                   list(capital_moyen = 98092.307692307688, facteur_revalorisation = 1.015041095890411, valeur = 80450.720586722877,
                        variance_processus = 3177961729.9463067, variance_estimation = 95992745.797881112, facteur_issue = 0.8,
                        statut_resultat = "jugement_expert")),
              tolerance = TOL)
verifier("(C.15, 1) § C.14, V1 « règlement » : F_u identical() au produit facteur_revalorisation(t_u, A) x facteur_revalorisation(A, A + 30), dans cet ordre (ordre de P1)",
         { rv <- p_v1r$revalorisation$capital_deces
           f <- function(d, fin) ns$facteur_revalorisation(d, fin, unlist(rv$taux_par_annee), rv$prorata, p_v1r$conventions,
                                                           D("2025-12-31"), rv$taux_futur, CH)
           identical(r_v1r$unites$facteur_revalorisation, f(D("2025-07-01"), D("2025-12-31")) * f(D("2025-12-31"), D("2026-01-30"))) })
verifier("(C.15, 2) valeur identical() au produit capital_moyen x facteur_revalorisation x facteur_issue x facteur_frais, dans cet ordre, sur les cas du § C.14",
         all(vapply(list(r_j2, r_j4, r_v1, r_v2, r_c1, r_v1e, r_v1r, r_v1t), produit_cm, NA)))
verifier_egal("(C.15, 1) § C.14, C1, unité 2023 demandée : refus plan_incomplet qui nomme l'année 2023 (facteur_revalorisation())",
              tryCatch({ cm(x_c1, c("2023", "2025")); "aucun refus" },
                       refus_provie = function(e) list(e$motif, grepl("taux_par_annee ne couvre pas", conditionMessage(e), fixed = TRUE) &&
                                                         endsWith(conditionMessage(e), " 2023"))),
              list("plan_incomplet", TRUE))
# recoupement avec P1 (§ C.14, dernière ligne ; § C.15, point 10) : population {DOR1}, unité 2024
pop_dor1 <- x_c1$pop[x_c1$pop$id_dossier == "DOR1", , drop = FALSE]
r_dor1 <- cm(x_c1, "2024", pop = pop_dor1)
res_c1 <- calculer_couple(entrees_couple(match("C1", COUPLES_REFERENCE$couple)))
verifier_egal("(C.15, 10) recoupement C1 / DOR1 : c̄ 100 000, t = 2024-07-01, F 1,03936, coût 104 975,36 identical() au montant de DOR1 dans P1 (calculer_provisions()), F_u identical() à facteur_revalorisation(t_u, A)",
              list(r_dor1$unites$capital_moyen, r_dor1$unites$date_deces_conventionnelle,
                   identical(r_dor1$unites$valeur, res_c1$dossiers$montant[res_c1$dossiers$id_dossier == "DOR1" & res_c1$dossiers$poste == P1]),
                   identical(r_dor1$unites$facteur_revalorisation,
                             ns$facteur_revalorisation(D("2024-07-01"), D("2025-12-31"), c(`2024` = 0.03, `2025` = 0.024), "simple",
                                                       x_c1$plan$conventions, D("2025-12-31"), NULL, CH)),
                   r_dor1$unites$valeur),
              list(100000, D("2024-07-01"), TRUE, TRUE, 104975.36), tolerance = TOL)
verifier_egal("(C.15, 9) seules les unités à valoriser sont lues et rendues : C1, unité 2023 non demandée, sans refus ; 2024 et 2025 demandées : deux lignes, triées par début (dates 2024-07-01 et 2025-07-01, même c̄)",
              list(r_c1$unites$survenance,
                   { r <- cm(x_c1, c("2025", "2024")); list(r$unites$survenance, r$unites$date_deces_conventionnelle, r$unites$capital_moyen) }),
              list("2025", list(c("2024", "2025"), D(c("2024-07-01", "2025-07-01")), c(93000, 93000))))
# date de décès conventionnelle (§ C.6, Q10 (a)) : quatrième trimestre 2025 (unités trimestrielles
# de 2024-T3 à 2025-T4, K = 6, DO1 en 2024-T3) : t = 2025-11-15 (46 jours avant A), F = 1 + 0,024 x
# 46 / 365 ; C2 (A = 2025-01-01, pas une fin de période) : t borné par A, F = 1
u_tri <- data.frame(segment = "ensemble", survenance = c("2024-T3", "2024-T4", "2025-T1", "2025-T2", "2025-T3", "2025-T4"),
                    debut = D(c("2024-07-01", "2024-10-01", "2025-01-01", "2025-04-01", "2025-07-01", "2025-10-01")),
                    fin = D(c("2024-09-30", "2024-12-31", "2025-03-31", "2025-06-30", "2025-09-30", "2025-12-31")),
                    a_valoriser = c(rep(FALSE, 5L), TRUE), stringsAsFactors = FALSE)
x_c2 <- cm_couple("C2")
verifier_egal("(§ C.6) date conventionnelle : 2025-T4, t = 2025-11-15, F = 1 + 0,024 x 46 / 365 ; C2 (A = 2025-01-01), unité 2025 : t = A, F = 1",
              list({ r <- ns$composante_engagement(b2_vue(b2_base_capital(), A), cm_plan(p, survenances_cout = 6L), tb, cat_t, "deces", TARD,
                                                   "cout_moyen", u_tri, transform(pop_b2, survenance = "2024-T3"))
                     list(r$unites$date_deces_conventionnelle, r$unites$facteur_revalorisation) },
                   { r <- cm(x_c2, "2025"); list(r$unites$date_deces_conventionnelle, r$unites$facteur_revalorisation) }),
              list(list(D("2025-11-15"), 1 + 0.024 * 46 / 365), list(D("2025-01-01"), 1)), tolerance = TOL)
verifier_egal("(C.15, 8) permutation des lignes de `population` et de `unites` (V1, 2024 et 2025 demandées) : sortie identical()",
              cm(x_v1, c("2024", "2025"), unites = x_v1$unites[rev(seq_len(nrow(x_v1$unites))), ],
                 pop = x_v1$pop[rev(seq_len(nrow(x_v1$pop))), ]),
              cm(x_v1, c("2024", "2025")))
verifier_egal("(C.15, 11) n_f < 2 (J2) : variances NA, motif variance_capitaux_non_definie, sans arrêt (vérifié ci-dessus) ; τ = 1 (b2_base_capital()) : valeur 0 exactement, jugement_expert",
              { r <- cm_b2(b2_base_capital(), cm_plan(p, taux_sans_suite = 1)); list(r$unites$valeur, r$unites$statut_resultat, r$arret) },
              list(0, "jugement_expert", NA))
# V1 « règlement » avec un taux 2026 déclaré : l'intervalle (A, A + 30] coupe 2026, employée par F_u
p_v1r26 <- p_v1r
p_v1r26$revalorisation$capital_deces$taux_par_annee[["2026"]] <- 0.024
r_v1r26 <- cm(x_v1, "2025", p_v1r26)
verifier_egal("composante cout_moyen : indicateurs R132_3_1 (poste tardifs, années employées par F_u) : J2 2024 ; V1 2025 ; V1 « règlement » 2025 et 2026 ((A, A + délai] lu ; 2026 au taux_futur, #440) ; V1 « règlement », taux 2026 déclaré : 2025 et 2026 ; aucun dossier_fenetre_exclu",
              lapply(list(r_j2, r_v1, r_v1r, r_v1r26), function(r) list(r$indicateurs$regle, r$indicateurs$poste, r$indicateurs$detail)),
              list(list("R132_3_1", TARD, "annee=2024;minimum;ip_renvoi_L932-23_incertain"), list("R132_3_1", TARD, "annee=2025;minimum"),
                   list(rep("R132_3_1", 2L), rep(TARD, 2L), c("annee=2025;minimum", "annee=2026;minimum")),
                   list(rep("R132_3_1", 2L), rep(TARD, 2L), c("annee=2025;minimum", "annee=2026;minimum"))))
verifier_egal("#440 : composante cout_moyen, V1 « règlement », taux_futur 0,03 : ligne 2026, minimum 0,03, taux 0,03, FALSE",
              as.list(r_v1r$indicateurs[2L, c("valeur_regle", "valeur_retenue", "depassement")]),
              list(valeur_regle = 0.03, valeur_retenue = 0.03, depassement = FALSE), tolerance = TOL)
verifier_egal("#440 : taux 2026 déclaré (0,024) et taux_futur (0,03) : la ligne 2026 porte le taux déclaré",
              r_v1r26$indicateurs$valeur_retenue[2L], 0.024, tolerance = TOL)

# (C.15, 5) dossier clos sans capital fixé : DOR5A de C1 clos (motif sans_suite, sans fixation),
# DOR3 clos (motif regle, capital fixé, paiement PRR3), DOR4 clos (motif refus, capital fixé) :
# DOR5A reconstitué (82 500, comme ouvert, c6.R), c̄ inchangé (93 000) ; part sans suite
# observée 2 / 3 (sans_suite et refus, .MOTIFS_SANS_SUITE ; 1 / 3 si refus n'y était pas)
b_clos <- entrees_couple(match("C1", COUPLES_REFERENCE$couple))$base
b_clos$evenements <- rbind(b_clos$evenements, b2_tab("evenements", id_evenement = c("EVC5A", "EVC3", "EVC4"),
                                                     id_sinistre = c("SIR5A", "SIR3", "SIR4"),
                                                     id_dossier = c("DOR5A", "DOR3", "DOR4"), type_evenement = "cloture_dossier",
                                                     date_effet = D("2025-02-01"), date_saisie = D("2025-02-02"),
                                                     motif = c("sans_suite", "regle", "refus")))
x_clos <- x_c1
x_clos$vue <- ns$vue_a_date(b_clos, x_c1$plan$arrete, x_c1$plan$donnees, x_c1$plan$conventions)
et_clos <- ns$etats_a_date(x_clos$vue, "deces", "engagement")
verifier_egal("(C.15, 5) DOR5A clos sans_suite sans montant, DOR3 clos regle, DOR4 clos refus : .capital_dossiers() reconstitue DOR5A (82 500) ; c̄ 93 000 ; reconstitués 2 ; part_sans_suite_observee 2 / 3 ; témoin capital_deces_dossier() (P1) : DOR5A clos, capital NA (non reconstitué)",
              { e5 <- et_clos[et_clos$id_dossier == "DOR5A", , drop = FALSE]
                par <- cm_plan(x_c1$plan)$postes$deces$tardifs$cout_moyen$parametres
                r <- cm(x_clos, "2025")
                list(e5$etat_dossier, ns$.capital_dossiers(x_clos$vue, e5, TRUE, par, x_c1$plan$conventions, TARD)$capital,
                     r$unites$capital_moyen, r$unites$capitaux_reconstitues_fenetre, r$unites$part_sans_suite_observee,
                     ns$capital_deces_dossier(x_clos$vue, x_c1$plan, e5, "capital_dossier",
                                              x_c1$plan$postes$deces$sinistres_declares_non_regles$parametres, integer(0), P1)$capital) },
              list("clos", 82500, 93000, 2L, 2 / 3, NA_real_))
# DO1 de B2 clos sans_suite sans fixation (capital reconstitué 82 500, famille réelle) : lu comme un
# dossier ouvert, il lit aussi les paramètres du capital ; majoration_conjoint négative (D09,
# portée ligne) : D09, DO1, exposé à la ligne 1 (témoin sans refus : calculé, part sans suite 1)
b_clos1 <- within(b2_base_capital(capital = NA), {
  evenements <- b2_tab("evenements", id_evenement = "EVC1", id_sinistre = "SI1", id_dossier = "DO1", type_evenement = "cloture_dossier",
                       date_effet = D("2025-02-01"), date_saisie = D("2025-02-02"), motif = "sans_suite")
})
verifier_egal("(C.15, 5) DO1 clos sans_suite sans fixation : c̄ 82 500, part_sans_suite_observee 1 ; majoration_conjoint de GS1 refusée (D09, portée ligne), lue pour le capital reconstitué du clos : D09, DO1, ligne 1",
              list({ r <- cm_b2(b_clos1); list(r$unites$capital_moyen, r$unites$part_sans_suite_observee, r$arret) },
                   arret_cm(cm_b2(within(b_clos1, parametres$valeur[parametres$parametre == "majoration_conjoint"] <- -0.5)))),
              list(list(82500, 1, NA), list(c("D09", "DO1"), 1L)))

# (C.15, 7) dossier de la fenêtre exclu pour engagement (vue altérée) : exclusion du dossier
# (DOR5A de C1 : c̄ = (3 x 100 000 + 82 500) / 4 = 95 625) ; couverture exclue (GS007 de V1, seule
# garantie de DO0199, capital 87 525 : c̄ = (13 x c̄ de V1 - 87 525) / 12 = 1 187 675 / 12)
v_ex <- x_c1$vue
v_ex$exclu$engagement$dossiers[match("DOR5A", ns$valeurs_vue(v_ex, "dossiers", "id_dossier"))] <- TRUE
r_ex <- cm(x_c1, "2025", vue = v_ex)
v_gs <- x_v1$vue
v_gs$exclu$engagement$garanties_souscrites[match("GS007", ns$valeurs_vue(v_gs, "garanties_souscrites", "id_garantie_souscrite"))] <- TRUE
r_gs <- cm(x_v1, "2025", vue = v_gs)
verifier_egal("(C.15, 7) dossier exclu pour engagement (DOR5A de C1) : retiré de c̄ (95 625), n_f 4, décompté (1), une ligne dossier_fenetre_exclu ; couverture exclue (GS007 de V1, DO0199) : c̄ 1 187 675 / 12, n_f 12, décompté (1), une ligne",
              list(as.list(r_ex$unites[c("capital_moyen", "dossiers_fenetre", "exclus_engagement_fenetre")]),
                   as.list(r_ex$indicateurs[r_ex$indicateurs$regle == "dossier_fenetre_exclu", c("poste", "depassement", "detail")]),
                   as.list(r_gs$unites[c("capital_moyen", "dossiers_fenetre", "exclus_engagement_fenetre")]),
                   r_gs$indicateurs$detail[r_gs$indicateurs$regle == "dossier_fenetre_exclu"]),
              list(list(capital_moyen = 95625, dossiers_fenetre = 4L, exclus_engagement_fenetre = 1L),
                   list(poste = TARD, depassement = TRUE, detail = "id_dossier=DOR5A;segment=ensemble"),
                   list(capital_moyen = 1187675 / 12, dossiers_fenetre = 12L, exclus_engagement_fenetre = 1L),
                   "id_dossier=DO0199;segment=ensemble"), tolerance = TOL)
# exclusion par déclaration réelle (Q2 (a), ADR 0013, point 20) : date de déclaration de SIR5A
# portée au 2024-06-01, antérieure à la survenance (2024-07-01 : D02a), D02a déclaré `exclure` pour
# engagement et `conserver` pour les autres familles ; population tirée de reconstituer_triangles()
# sur la vue déclarée (le triangle conserve DOR5A) ; même sortie que la vue altérée à la main
b_d02a <- entrees_couple(match("C1", COUPLES_REFERENCE$couple))$base
b_d02a$sinistres$date_declaration[b_d02a$sinistres$id_sinistre == "SIR5A"] <- D("2024-06-01")
donnees_d02a <- x_c1$plan$donnees
donnees_d02a$exclusions <- excl_fam("D02a", "engagement")$exclusions
v_d02a <- ns$vue_a_date(b_d02a, x_c1$plan$arrete, donnees_d02a, x_c1$plan$conventions)
t_d02a <- ns$reconstituer_triangles(v_d02a, "deces", "nombres", "an", "ensemble")$triangles[[1L]]
pop_d02a <- data.frame(segment = "ensemble", survenance = t_d02a$unites$survenance, id_dossier = t_d02a$unites$id_dossier,
                       id_sinistre = t_d02a$unites$id_sinistre, stringsAsFactors = FALSE)
r_d02a <- cm(x_c1, "2025", vue = v_d02a, pop = pop_d02a)
verifier_egal("(C.15, 7) exclusion déclarée (D02a sur SIR5A, exclure pour engagement, conserver ailleurs) : DOR5A dans la population du triangle ; c̄ 95 625, n_f 4, décompté (1), une ligne dossier_fenetre_exclu (DOR5A) ; valeur identical() à la vue altérée à la main",
              list("DOR5A" %in% pop_d02a$id_dossier,
                   as.list(r_d02a$unites[c("capital_moyen", "dossiers_fenetre", "exclus_engagement_fenetre")]),
                   r_d02a$indicateurs$detail[r_d02a$indicateurs$regle == "dossier_fenetre_exclu"],
                   identical(r_d02a$unites$valeur, r_ex$unites$valeur)),
              list(TRUE, list(capital_moyen = 95625, dossiers_fenetre = 4L, exclus_engagement_fenetre = 1L),
                   "id_dossier=DOR5A;segment=ensemble", TRUE), tolerance = TOL)

# (C.15, 6) arrêts et refus du § C.11, un par motif, sur la base de B2 (b2_base_capital(), DO1 ;
# catalogue de test). Témoins : P1 (calculer_engagement()) sur la même base, même motif et même
# dossier (ordre de P1) ; capital fixé : c̄ 100 000, coût 100 000 x 1,0120328767123288 x 1,01.
b_sal <- within(b2_base_capital(capital = NA), affiliations$salaire_reference <- NA_real_)
decl_d03c <- function(valeur, poste = "tous") { q <- p49; q$donnees$hypotheses <- hyp_d("D03c", valeur, poste); canoniser_plan(q)$donnees }
v_dos <- b2_vue(b2_base_capital(), A)
v_dos$exclu$engagement$dossiers[1L] <- TRUE
v_cou <- b2_vue(b2_base_capital(), A)
v_cou$exclu$engagement$contrats[1L] <- TRUE
hyp_d02a_cm <- data.frame(motif = "D02a", referentiel = ns$REFERENTIELS, poste = "tous", valeur = "regle", stringsAsFactors = FALSE)
excl_d03a_cm <- data.frame(motif = "D03a", famille = setdiff(ns$FAMILLES_CALCUL, "triangle"), action = "exclure", stringsAsFactors = FALSE)
b_r8_cm <- within(b2_base_capital(), assures$date_naissance[1L] <- D("2025-02-01"))
b_inv_cm <- within(b2_base_capital(), garanties_souscrites$date_effet[1L] <- D("2026-03-01"))
d10b_cm <- list(exclusions = data.frame(motif = "D10b", famille = ns$FAMILLES_CALCUL, action = "conserver", stringsAsFactors = FALSE))
verifier_egal("(C.15, 6) témoin : capital fixé de DO1, sans arrêt, coût 100 000 x 1,0120328767123288 x 1 x 1,01",
              { r <- cm_b2(b2_base_capital()); list(r$arret, r$unites$valeur, r$refus_ligne) },
              list(NA, 100000 * 1.0120328767123288 * 1.01, integer(0)), tolerance = TOL)
verifier_egal("(C.15, 6) point 1 : fenetre_cout_incomplete (K = 4 sur 3 unités ; C1, K = 10 sur 9), identifiant le segment ; cout_moyen_non_determine, tous les dossiers exclus (DO1 exclu pour engagement ; contrat CT1 exclu, couverture exclue), identifiant le segment",
              list(arret_cm(cm_b2(b2_base_capital(), cm_plan(p, survenances_cout = 4L))),
                   arret_cm(cm(x_c1, "2025", cm_plan(x_c1$plan, survenances_cout = 10L))),
                   arret_cm(cm_b2(vue = v_dos)), arret_cm(cm_b2(vue = v_cou))),
              list(list(c("fenetre_cout_incomplete", "ensemble"), integer(0)), list(c("fenetre_cout_incomplete", "ensemble"), integer(0)),
                   list(c("cout_moyen_non_determine", "ensemble"), integer(0)), list(c("cout_moyen_non_determine", "ensemble"), integer(0))))
verifier_egal("(C.15, 6) point 2 : garantie GS1 d'effet postérieur à l'arrêté (D10b conserver) : parametre_non_determine, DO1 (garde, appel direct) ; P1 : même arrêt",
              list(arret_cm(cm_b2(b_inv_cm, declarations = d10b_cm))[[1L]],
                   { r <- eng(b_inv_cm, p, declarations = d10b_cm); c(r$cellules$motif_arret, attr(r$cellules, "identifiant_arret")) }),
              list(c("parametre_non_determine", "DO1"), c("parametre_non_determine", "DO1")))
verifier_egal("(C.15, 6) point 3 : type_assiette de GS1 refusé (portée ligne) : hors_domaine, DO1, exposé à la ligne 1 (comme P1) ; catalogue sans lectures de tardifs : calculé (témoin) ; paiement PR1 négatif (D09), prestations non lues par la composante (§ C.13) : calculé, sans exposition (P1 arrêté D09)",
              list(arret_cm(cm_b2(within(b72, garanties_souscrites$type_assiette[1L] <- "autre"))),
                   arret_cm(cm_b2(within(b72, garanties_souscrites$type_assiette[1L] <- "autre"), catalogue = cat_sans)),
                   arret_cm(cm_b2(within(b72, prestations$montant[1L] <- -10000))),
                   eng(within(b72, prestations$montant[1L] <- -10000), p)$cellules$motif_arret),
              list(list(c("hors_domaine", "DO1"), 1L), list(NA, integer(0)), list(NA, integer(0)), "D09"))
verifier_egal("(C.15, 6) ordre : fenêtre incomplète (K = 4) et type_assiette refusé : fenetre_cout_incomplete (point 1 avant le point 3), exposition à la ligne 1 évaluée avant tout retour",
              arret_cm(cm_b2(within(b72, garanties_souscrites$type_assiette[1L] <- "autre"), cm_plan(p, survenances_cout = 4L))),
              list(c("fenetre_cout_incomplete", "ensemble"), 1L))
verifier_egal("(C.15, 6) point 4 : survenance de SI1 tenue pour inconnue (D02a sous H, R8) : parametre_non_determine, DO1 (comme P1)",
              list(arret_cm(cm_b2(b_r8_cm, declarations = list(hypotheses = hyp_d02a_cm, exclusions = excl_d03a_cm)))[[1L]],
                   eng(b_r8_cm, p, declarations = list(hypotheses = hyp_d02a_cm, exclusions = excl_d03a_cm))$cellules$motif_arret),
              list(c("parametre_non_determine", "DO1"), "parametre_non_determine"))
verifier_egal("(C.15, 6) point 6 : salaire de AF1 négatif (D09), capital reconstitué : D09, DO1, exposé à la ligne 1 ; arrêts nés du capital (DO1) : sans affiliation, affiliation_non_determinee ; sans taux_capital, parametre_non_determine ; salaire manquant sans D03c, assiette_non_determinee ; ME2 sans date de naissance (D03a conserver), famille_non_determinee",
              list(arret_cm(cm_b2(b72f)),
                   arret_cm(cm_b2(within(b2_base_capital(capital = NA), affiliations <- affiliations[0L, ])))[[1L]],
                   arret_cm(cm_b2(within(b2_base_capital(capital = NA), parametres <- parametres[parametres$parametre != "taux_capital", ])))[[1L]],
                   arret_cm(cm_b2(b_sal))[[1L]],
                   arret_cm(cm_b2(within(b2_base_capital(capital = NA), famille$date_naissance[2L] <- NA),
                                  declarations = excl_fam("D03a", character(0), F3)))[[1L]]),
              list(list(c("D09", "DO1"), 1L), c("affiliation_non_determinee", "DO1"), c("parametre_non_determine", "DO1"),
                   c("assiette_non_determinee", "DO1"), c("famille_non_determinee", "DO1")))
verifier_egal("(C.15, 6) point 7 : D03c pour capitaux_non_reclames seul (R2) : declaration_manquante ; cadres=40000 (R1) : plan_incomplet ; ensemble= suivi de 308 « 9 » (R3) : plan_invalide ; ensemble=30000 : calculé, c̄ 82 500, jugement_expert, D03c (source S1)",
              list(motif_de(cm_b2(b_sal, declarations = decl_d03c("ensemble=30000", P2))),
                   motif_de(cm_b2(b_sal, declarations = decl_d03c("cadres=40000"))),
                   motif_de(cm_b2(b_sal, declarations = decl_d03c(paste0("ensemble=", strrep("9", 308L))))),
                   { r <- cm_b2(b_sal, declarations = decl_d03c("ensemble=30000"))
                     list(r$unites$capital_moyen, r$unites$statut_resultat, r$unites$hypotheses_defaut) }),
              list("declaration_manquante", "plan_incomplet", "plan_invalide", list(82500, "jugement_expert", "D03c")))
verifier_egal("(C.15, 6) point 8 : capital fixé de 1,79e308 (coût non fini) : montant_non_fini, sans identifiant, aucune unité ; 1,7e308 (fini) : calculé",
              list(arret_cm(cm_b2(b2_base_capital(capital = 1.79e308))), nrow(cm_b2(b2_base_capital(capital = 1.79e308))$unites),
                   is.finite(cm_b2(b2_base_capital(capital = 1.7e308))$unites$valeur)),
              list(list(c("montant_non_fini", NA), integer(0)), 0L, TRUE))
# point 8 sur toute colonne numérique de la sortie (§ C.11, point 8, erratum 1.1.2, M992 : une
# valeur non finie ne sort jamais de la famille ; variances et cv non finis posés à NA, sans
# arrêt) : capital fixé de DOR1 de C1 (EVR1) porté à 1,5e154 (c̄ et coût finis, somme des carrés
# des écarts non finie : variances et cv Inf) puis à 1e200 (carré de c̄ non fini :
# variance_processus NaN sous tau = 0) : calculé, parts NA, motif montant_non_fini, cv NA, jamais
# NaN (avant, 29daded : montant_non_fini, sans identifiant, aucune unité) ; 1,3e154 : calculé,
# toutes les colonnes numériques finies ; n_f = 1 (DO1 de B2), capital 1,5e154 (carré de c̄ non
# fini) : calculé, variances NA posées (§ C.9), jamais NaN
cm_c1_dor1 <- function(montant, dossiers = "DOR1", pop = x_c1$pop, plan = cm_plan(x_c1$plan)) {
  b <- entrees_couple(match("C1", COUPLES_REFERENCE$couple))$base
  b$evenements$montant[b$evenements$id_dossier %in% dossiers] <- montant
  x <- x_c1
  x$vue <- ns$vue_a_date(b, x_c1$plan$arrete, x_c1$plan$donnees, x_c1$plan$conventions)
  cm(x, "2025", plan = plan, pop = pop)
}
r_154 <- cm_c1_dor1(1.5e154)
r_200 <- cm_c1_dor1(1e200)
r_13 <- cm_c1_dor1(1.3e154)
r_nf1 <- cm_b2(b2_base_capital(capital = 1.5e154))
# colonnes doubles de la sortie, hors date et part sans suite (NA par règle sur C1 : aucun clos)
numeriques_cm <- function(r) {
  unlist(r$unites[vapply(r$unites, is.double, NA) & !(names(r$unites) %in% c("date_deces_conventionnelle", "part_sans_suite_observee"))])
}
# parts, motif et cv d'une unité dont les parts débordent ; aucun NaN, colonnes doubles finies ou NA
debord_cm <- function(r) {
  u <- r$unites
  list(r$arret, nrow(u), u$variance_processus, u$variance_estimation, u$motif_variance, u$cv_capitaux_fenetre,
       u$statut_resultat, is.finite(c(u$valeur, u$capital_moyen)), any(is.nan(numeriques_cm(r))),
       all(is.finite(numeriques_cm(r)) | is.na(numeriques_cm(r))))
}
att_debord <- function(cv, statut = "approximation_numerique") {
  list(NA, 1L, NA_real_, NA_real_, "montant_non_fini", cv, statut, c(TRUE, TRUE), FALSE, TRUE)
}
verifier_egal("(C.15, 6) point 8, toute colonne numérique : DOR1 de C1 à 1,5e154 puis 1e200 : calculé, parts NA, motif montant_non_fini, cv non fini posé à NA, aucun NaN, jugement_expert (DOR5B, non instruit) (avant, 29daded : montant_non_fini, aucune unité) ; 1,3e154 : calculé, colonnes numériques finies (part sans suite NA, aucun clos) ; n_f = 1, capital 1,5e154 : calculé, variances NA et non NaN, cv NA",
              list(debord_cm(r_154), debord_cm(r_200),
                   list(r_13$arret, length(numeriques_cm(r_13)), all(is.finite(numeriques_cm(r_13))), r_13$unites$dossiers_fenetre,
                        r_13$unites$part_sans_suite_observee),
                   list(r_nf1$arret, r_nf1$unites$variance_processus, r_nf1$unites$variance_estimation,
                        is.nan(c(r_nf1$unites$variance_processus, r_nf1$unites$variance_estimation)), r_nf1$unites$cv_capitaux_fenetre,
                        is.finite(r_nf1$unites$valeur))),
              list(att_debord(NA_real_, "jugement_expert"), att_debord(NA_real_, "jugement_expert"),
                   list(NA, 9L, TRUE, 5L, NA_real_), list(NA, NA_real_, NA_real_, c(FALSE, FALSE), NA_real_, TRUE)))
# débordement des parts avec un cv fini (M992 : le cv n'est posé à NA que s'il est non fini) :
# population de l'unité 2025 de C1 réduite à DOR1, DOR3 et DOR4 (appel direct), capitaux fixés
# tous à 1,5e154 : s² = 0 et cv = 0 finis, carré de c̄ non fini ; tau = 0 : variance_processus NaN
# (0 x Inf) ; tau = 0,5 : Inf ; variance_estimation finie (0) dans les deux cas, posée à NA avec
# l'autre part (avant, 29daded : montant_non_fini, aucune unité)
pop_c1_3 <- x_c1$pop[x_c1$pop$id_dossier %in% c("DOR1", "DOR3", "DOR4"), , drop = FALSE]
r_cv0 <- cm_c1_dor1(1.5e154, c("DOR1", "DOR3", "DOR4"), pop_c1_3)
r_cv0_tau <- cm_c1_dor1(1.5e154, c("DOR1", "DOR3", "DOR4"), pop_c1_3, cm_plan(x_c1$plan, taux_sans_suite = 0.5))
verifier_egal("(C.15, 6) point 8, cv fini conservé : C1, population {DOR1, DOR3, DOR4} à 1,5e154 chacun (n_f = 3, c̄ 1,5e154) : calculé, parts NA, motif montant_non_fini, cv 0 conservé ; tau = 0,5 : idem, jugement_expert (avant, 29daded : montant_non_fini, aucune unité)",
              list(debord_cm(r_cv0), r_cv0$unites$dossiers_fenetre, r_cv0$unites$capital_moyen, debord_cm(r_cv0_tau)),
              list(att_debord(0), 3L, 1.5e154, att_debord(0, "jugement_expert")))
# débordement des parts sur V1 (mesure de #269) : capitaux de la base multipliés par 1e200
# (montants des événements, salaires de référence, capital_forfaitaire) : c̄ x k et coût finis,
# s² x k² non fini : calculé, parts NA, motif montant_non_fini, cv NA ; c̄ et coût ceux de V1
# multipliés par 1e200 (1e-10) (avant, 29daded : montant_non_fini, aucune unité)
b_v1_k <- entrees_couple(match("V1", COUPLES_REFERENCE$couple))$base
b_v1_k$evenements$montant <- b_v1_k$evenements$montant * 1e200
b_v1_k$affiliations$salaire_reference <- b_v1_k$affiliations$salaire_reference * 1e200
cf_v1_k <- b_v1_k$parametres$parametre == "capital_forfaitaire"
b_v1_k$parametres$valeur[cf_v1_k] <- b_v1_k$parametres$valeur[cf_v1_k] * 1e200
x_v1_k <- x_v1
x_v1_k$vue <- ns$vue_a_date(b_v1_k, x_v1$plan$arrete, x_v1$plan$donnees, x_v1$plan$conventions)
r_v1_k <- cm(x_v1_k, "2025")
verifier_egal("(C.15, 6) point 8, V1, capitaux x 1e200 : calculé, parts NA, motif montant_non_fini, cv NA, aucun NaN ; c̄ et coût de V1 x 1e200 (1e-10) (avant, 29daded : montant_non_fini, aucune unité)",
              list(debord_cm(r_v1_k), r_v1_k$unites$capital_moyen / 1e200, r_v1_k$unites$valeur / 1e200),
              list(att_debord(NA_real_), r_v1$unites$capital_moyen, r_v1$unites$valeur), tolerance = TOL)
verifier_egal("composante cout_moyen : source S2 (D03g sous H sur EV1 de DO1, délai 0) : jugement_expert, D03g ; catalogue sans lectures de tardifs : approximation_numerique, sans code (S2 suit les colonnes lues)",
              lapply(list(cat_t, cat_sans), function(k) {
                r <- cm_b2(b_87, declarations = canoniser_plan(plan_87(list(evenements = 0)))$donnees, catalogue = k)
                list(r$unites$capital_moyen, r$unites$statut_resultat, r$unites$hypotheses_defaut) }),
              list(list(100000, "jugement_expert", "D03g"), list(100000, "approximation_numerique", "")))
# (C.15, 12) aucun paramètre par défaut : une entrée absente en appel direct est une erreur
# interne (refus plan_incomplet de valider_plan() au rang 4b, #259) ; probabilite_reconnaissance_iad
# n'est pas lue (Q4 (a)) : une valeur quelconque est sans effet
exiges_cm <- c("taux_sans_suite", "structure_familiale", "age_limite_enfant_majoration", "liens_conjoint_majoration",
               "survenances_cout", "date_deces", "taux_evolution_capitaux")
sans_cm <- function(plan, nom) { plan$postes$deces$tardifs$cout_moyen$parametres[[nom]] <- NULL; plan }
interne_cm <- function(expr) tryCatch({ expr; "aucune erreur" }, error = function(e) startsWith(conditionMessage(e), "erreur interne de provie"))
verifier_egal("(C.15, 12) paramètre absent (chacun des sept ; delai_reglement_jours sous « règlement » ; taux_chargement_psap) : erreur interne ; probabilite_reconnaissance_iad = \"x\" : sortie identical()",
              list(vapply(exiges_cm, function(nm) isTRUE(interne_cm(cm_b2(b2_base_capital(), sans_cm(cm_plan(p), nm)))), NA),
                   interne_cm(cm_b2(b2_base_capital(), { q <- cm_plan(p, "cout_moyen_capital_reglement"); q$revalorisation$capital_deces$taux_futur <- 0.024; q })),
                   interne_cm(cm_b2(b2_base_capital(), { q <- cm_plan(p); q$frais$deces$tardifs <- NULL; q })),
                   identical(cm_b2(b2_base_capital(), cm_plan(p, probabilite_reconnaissance_iad = "x")), cm_b2(b2_base_capital()))),
              list(stats::setNames(rep(TRUE, 7L), exiges_cm), TRUE, TRUE, TRUE))
verifier_egal("composante_engagement() : méthode hors des deux branches, composante non déclarée, date_deces hors liste ou non chaîne (1 : jamais une branche choisie par sa position) : erreurs internes",
              list(interne_cm(cm_b2(b2_base_capital(), cm_plan(p, "capital_dossier"))),
                   interne_cm(cm_b2(b2_base_capital(), cm_plan(p, date_deces = "debut_periode"))),
                   interne_cm(cm_b2(b2_base_capital(), cm_plan(p, date_deces = 1))),
                   interne_cm(ns$composante_engagement(b2_vue(b2_base_capital(), A), { q <- p; q$postes$deces$tardifs <- NULL; q },
                                                       tb, cat_t, "deces", TARD, "cout_moyen", u_b2, pop_b2))),
              list(TRUE, TRUE, TRUE, TRUE))
# (C.15, 3 et 4) statique : une seule lecture du capital et une seule revalorisation
appelants_cm <- function(f) {
  Filter(function(n) is.function(ns[[n]]) && f %in% all.names(body(ns[[n]])), sort(ls(ns, all.names = TRUE), method = "radix"))
}
verifier_egal("(C.15, 3 et 4) .reconstituer_capital() appelée par .capital_dossiers() et, pour le capital au second décès (#430), .capital_second_deces() seules ; .capital_dossiers() par capital_deces_dossier() et .cout_moyen_capital() ; .cout_moyen_capital() lit facteur_revalorisation() et duree_annees(), ni capital_deces_dossier() ni .reconstituer_capital(), ni fonction du module triangle ; composante_engagement() appelle .cout_moyen_capital()",
              list(appelants_cm(".reconstituer_capital"), appelants_cm(".capital_dossiers"),
                   c("facteur_revalorisation", "duree_annees", "capital_deces_dossier", ".reconstituer_capital", "reconstituer_triangles",
                     "chain_ladder", "diagnostiquer_triangle") %in% all.names(body(ns$.cout_moyen_capital)),
                   appelants_cm(".cout_moyen_capital")),
              list(c(".capital_dossiers", ".capital_second_deces"), c(".cout_moyen_capital", "capital_deces_dossier"),
                   c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE), "composante_engagement"))

section("engagement : noyau vap_rente() (#281, rang 4a ; ADR 0014 ; spécification de B4, § B.4, § B.10, § B.13)")

# Tables du § B.13 (statut fictive, provenance « table fictive, sans source (tests B4) ») et
# table generation_fictive_b4 du § A.9 ; valeurs en dur N1 à N6 du § B.13 (mesure N),
# tolérance relative 1e-10 (§ B.13). Les autres cas sont des valeurs écrites à la main.
# Grille de survie du noyau (§ B.25, Q-181 (b), #291) : l'âge k est atteint au début du jour
# d'anniversaire D_k, soit à la fin de la journée D_k - 1 ; les valeurs de N1, N2, N4, N5, S1,
# du trou, de la troncature et de M1071 (b) sont les formes fermées sur cette grille (écrites à la
# main en R de base, sans le package), qui remplacent celles du § B.13 et de l'audit du rang 4a
# (grille des D_k : N1 1 615,4252370349, mutant tué).
PROV_B4 <- "table fictive, sans source (tests B4)"
t_age1 <- ns$construire_table(data.frame(age = 70:73, lx = c(100000, 90000, 72000, 0)), "lx_age", "age_fictive_b4_1",
                              "fictive", PROV_B4)
t_age2 <- ns$construire_table(data.frame(age = 70:73, lx = c(100000, 95000, 90250, 85737.5)), "lx_age", "age_fictive_b4_2",
                              "fictive", PROV_B4)
t_gen <- ns$construire_table(data.frame(generation = c(rep(1950L, 5L), rep(1951L, 6L), rep(1952L, 7L)),
                                        age = c(72:76, 71:76, 70:76),
                                        lx = c(100000, 97000, 93120, 88464, 82272, 100000, 97500, 94575, 91077, 86978, 82281,
                                               100000, 98000, 95550, 92683, 0, 0, 0)),
                             "lx_generation", "generation_fictive_b4", "fictive", PROV_B4)
verifier_egal("vap_rente() : empreintes des tables du § B.13 (age_fictive_b4_1, age_fictive_b4_2, generation_fictive_b4)",
              c(t_age1$origine$empreinte, t_age2$origine$empreinte, t_gen$origine$empreinte),
              c("46f63d684cda53dd0f4f3aaf4f4157bc", "4ce797b4dd2df4672e259b2701fcfec3", "2c6e715fe06881fcef7668563250af76"))
conv_r <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme",
               fractionnement = "echeances_exactes", decompte_jours = "exact_exact")
# tranche écrite à la main (colonnes de l'ADR 0014, point 4 ; spécification de B4, § B.4)
tranche_r <- function(id, naissance, debut, fin, montant, periodicite = "annuelle", terme = "echu", etat = "E", cle = "K1",
                      origine = A, effet = debut, sexe = NA_character_, entree = NA, presence = "presence_debut_mois") {
  data.frame(cle = cle, id_rente = id, etat = etat, debut = D(debut), fin = D(fin), montant_annuel = montant,
             date_effet_montant = D(effet), date_naissance = D(naissance), date_entree_etat = D(entree), origine_survie = origine,
             periodicite = periodicite, terme = terme, sexe = sexe, regle_presence = presence, stringsAsFactors = FALSE)
}
loi_r <- function(usage, table, hors_axes = "refus", causes_multiples = FALSE) {
  list(usage = usage, table = table, hors_axes = hors_axes, causes_multiples = causes_multiples)
}
# appel du noyau : un taux d'actualisation, des taux de frais et de revalorisation communs aux rentes
vr <- function(tranches, lois, taux = 0, gestion = 0, psap = 0, en_cours = 0, resilie = 0, fin_contrat = NA,
               arrete = A, conventions = conv_r, second_moment = FALSE) {
  ids <- unique(tranches$id_rente)
  ns$vap_rente(tranches, lois,
               data.frame(id_rente = ids, type = "taux", taux = taux, stringsAsFactors = FALSE),
               data.frame(id_rente = ids, taux_chargement_gestion = gestion, taux_chargement_psap = psap,
                          stringsAsFactors = FALSE),
               data.frame(id_rente = ids, taux_contrat_en_cours = en_cours, taux_contrat_resilie = resilie,
                          date_fin_contrat = D(fin_contrat), chemin = "revalorisation$rentes", stringsAsFactors = FALSE),
               conventions, arrete, list(garantie = "g", poste = "p", cle = "id_dossier"), second_moment = second_moment)
}
arrerages <- function(x) x$echeancier[x$echeancier$type_flux == "rente_periodique", , drop = FALSE]
interne_r <- function(expr) tryCatch({ expr; "aucune erreur" }, error = function(e) startsWith(conditionMessage(e), "erreur interne de provie"))

# N1 (§ B.25) : née le 1955-01-01, origine A = 2025-12-31 = D_71 - 1 (L(o) = 0,9) ; instants
# p_m - 1 de 2026 à d = 0, 31, ..., 334 jours de A (moyenne 166,5), s = d / 365 ; 2026 : S = 1 -
# 0,2 s, moyenne 331,7 / 365 ; 2027 : S = 0,8 (1 - s), moyenne 158,8 / 365 ; janvier 2028 (p_m =
# D_73, survie nulle, q72 = 1) non dû : horizon D_73 - 1 (§ B.25, détail du rang : aucune ligne
# de probabilité 0) ; valeur 1 200 x 490,5 / 365 = 588 600 / 365
n1 <- vr(tranche_r("N1", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m1", t_age1))))
verifier_egal("N1 (§ B.13, § B.25) : viagère sous age_fictive_b4_1, 1 200 €/an annuelle échue, i = 0 : 588 600 / 365 ; deux termes de 12 mois, de probabilités 331,7 / 365 et 158,8 / 365 ; janvier 2028 (73e anniversaire, survie nulle) non dû",
              list(n1$rentes$valeur_futurs, arrerages(n1)$date, arrerages(n1)$flux, arrerages(n1)$probabilite),
              list(588600 / 365, D(c("2026-12-31", "2027-12-31")), c(1200, 1200),
                   c(331.7 / 365, 158.8 / 365)), tolerance = TOL)
n2 <- vr(tranche_r("N2", "1955-01-01", "2026-01-01", "2027-01-01", 1200), list(E = list(loi_r("m1", t_age1))))
verifier_egal("N2 (§ B.13, § B.25) : temporaire finie le 2027-01-01 (fin déterministe au 1er du mois : janvier 2027 non dû) : 1 200 x 331,7 / 365 = 398 040 / 365, un terme",
              list(n2$rentes$valeur_futurs, nrow(arrerages(n2))), list(398040 / 365, 1L), tolerance = TOL)
n3 <- vr(rbind(tranche_r("N3", "1955-01-01", "2026-01-01", "2026-05-15", 1200, "trimestrielle"),
               tranche_r("N3", "1955-01-01", "2026-05-15", "2027-01-01", 2400, "trimestrielle")),
         list(E = list()), taux = 0.02)
verifier_egal("N3 (§ B.13) : service certain, deux tranches, trimestrielle échue, i = 0,02 : 1 874,0439831857 ; deux lignes le 2026-06-30 : 200 (tranche 1, avril et mai) puis 200 (tranche 2, juin)",
              list(n3$rentes$valeur_futurs, arrerages(n3)$date[2:3], arrerages(n3)$flux[2:3], arrerages(n3)$rang[2:3]),
              list(1874.0439831857, D(c("2026-06-30", "2026-06-30")), c(200, 200), 1:2), tolerance = TOL)
# N4 (§ B.25) : s de N1 ; 2026 : S = (1 - 0,2 s)(1 - 0,05 s) ; 2027 : 0,8 (1 - s) x 0,95 (1 - 0,05 s)
s_n <- as.numeric(seq(D("2026-01-01"), by = "month", length.out = 12L) - 1 - A) / 365
p_n4 <- c(mean((1 - 0.2 * s_n) * (1 - 0.05 * s_n)), mean(0.8 * (1 - s_n) * 0.95 * (1 - 0.05 * s_n)))
n4 <- vr(tranche_r("N4", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m1", t_age1), loi_r("m2", t_age2))))
verifier_egal("N4 (§ B.13, § B.25) : N1 sous age_fictive_b4_1 x age_fictive_b4_2 : 1 200 x (moyennes de (1 - 0,2 s)(1 - 0,05 s) et de 0,76 (1 - s)(1 - 0,05 s)) (1 555,0812114843) ; 2026-12-31 : probabilité 0,8888675048476887",
              list(n4$rentes$valeur_futurs, arrerages(n4)$probabilite[1L]), list(1200 * sum(p_n4), p_n4[1L]),
              tolerance = TOL)
verifier("composition (ADR 0014, point 18) : produit dans l'ordre radix des usages, indépendant de l'ordre des lois reçues (identical())",
         identical(vr(tranche_r("N4", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m2", t_age2), loi_r("m1", t_age1)))),
                   n4))
# N5 (§ B.25) : née le 1951-06-30, âge 74 à A, pas 2025-06-29 -> 2026-06-29 (365 jours), q74 = 1
# - 86 978 / 91 077 ; origine à 185 jours du début du pas, instants p_m - 1 à 185, 216, 244, 275,
# 305 et 336 jours ; S = (1 - q74 d / 365) / (1 - q74 x 185 / 365)
q74_n5 <- 1 - 86978 / 91077
p_n5 <- (1 - q74_n5 * c(185, 216, 244, 275, 305, 336) / 365) / (1 - q74_n5 * 185 / 365)
n5 <- vr(tranche_r("N5", "1951-06-30", "2026-01-01", "2026-06-30", 1200, "mensuelle"), list(E = list(loi_r("m1", t_gen))))
verifier_egal("N5 (§ B.13, § B.25) : table par génération (1951), finie le 2026-06-30, mensuelle échue : 100 x somme des (1 - q74 d / 365) / (1 - q74 x 185 / 365) (594,3091859298) ; probabilités 1, 0,9960883539650404, ..., 0,9809464983458412",
              list(n5$rentes$valeur_futurs, nrow(arrerages(n5)), arrerages(n5)$probabilite[c(1L, 2L, 6L)]),
              list(100 * sum(p_n5), 6L, p_n5[c(1L, 2L, 6L)]), tolerance = TOL)
n5b <- vr(tranche_r("N5b", "1951-06-30", "2026-01-01", NA, 1200, "mensuelle"), list(E = list(loi_r("m1", t_gen, "refus"))))
n5c <- vr(tranche_r("N5c", "1951-06-30", "2026-01-01", NA, 1200, "mensuelle"), list(E = list(loi_r("m1", t_gen, "derniere_valeur"))))
n6 <- vr(tranche_r("N6", "1950-06-30", "2022-01-01", NA, 1200, origine = D("2021-12-31")), list(E = list(loi_r("m1", t_gen))),
         arrete = D("2021-12-31"))
verifier_egal("N5b, N5c, N6 (§ B.13 ; § B.10) : viagère sous refus : hors_axes (âge 76, troisième point lu) ; sous derniere_valeur : horizon_non_borne (q extrapolé 0,0540021614661179 < 1) ; (71, 1950) : hors_domaine ; aucune ligne, valeurs NA",
              list(c(n5b$rentes$arret, n5c$rentes$arret, n6$rentes$arret),
                   attr(ns$probabilite(t_gen, age = c(74, 75, 76), generation = rep(1951, 3L), hors_axes = "refus"), "hors_axes"),
                   as.vector(ns$probabilite(t_gen, age = 76, generation = 1951, hors_axes = "derniere_valeur")),
                   nrow(n5b$echeancier) + nrow(n5c$echeancier) + nrow(n6$echeancier),
                   c(n5b$rentes$valeur_futurs, n6$rentes$valeur_echus)),
              list(c("hors_axes", "horizon_non_borne", "hors_domaine"), 3L, 0.0540021614661179, 0L, c(NA_real_, NA_real_)),
              tolerance = TOL)
verifier_egal("horizon (ADR 0014, point 9) : service certain sans fin déterministe : horizon_non_borne, jamais un montant",
              vr(tranche_r("R0", "1955-01-01", "2026-01-01", NA, 1200), list(E = list()))$rentes[c("valeur_futurs", "arret")],
              data.frame(valeur_futurs = NA_real_, arret = "horizon_non_borne", stringsAsFactors = FALSE))

# coupure, frais et revalorisation (§ B.4, points 3, 7 et 8 ; valeurs écrites à la main) :
# service certain d'octobre 2025 à décembre 2026, trimestrielle échue, 1 200 €/an, i = 0,
# frais de gestion 0,03 et de PSAP 0,01, revalorisation 0,01 au 1er janvier
ce <- vr(tranche_r("CE", "1955-01-01", "2025-10-01", "2027-01-01", 1200, "trimestrielle", effet = "2025-01-01"),
         list(E = list()), gestion = 0.03, psap = 0.01, en_cours = 0.01)
e_ce <- ce$echeancier
verifier_egal("coupure (ADR 0014, point 21) : terme du 2025-12-31 (= A) échu, probabilité 1, sans actualisation ni revalorisation (300 + frais PSAP 3) ; termes futurs revalorisés au 1er janvier 2026 (303) avec frais de gestion 0,03 x 303",
              list(e_ce$date, e_ce$type_flux, e_ce$echu, e_ce$flux, e_ce$probabilite, e_ce$actualisation,
                   ce$rentes$valeur_echus, ce$rentes$valeur_futurs),
              list(D(rep(c("2025-12-31", "2026-03-31", "2026-06-30", "2026-09-30", "2026-12-31"), each = 2L)),
                   rep(c("frais", "rente_periodique"), 5L), rep(c(TRUE, FALSE), c(2L, 8L)),
                   c(3, 300, rep(c(0.03 * 303, 303), 4L)), rep(1, 10L), rep(1, 10L), 303, 4 * 303 * 1.03),
              tolerance = TOL)
co <- vr(tranche_r("CO", "1955-01-01", "2025-10-01", "2027-01-01", 1200, "trimestrielle", origine = D("2025-06-30")),
         list(E = list(loi_r("m1", t_age1))))
verifier_egal("coupure : terme échu (2025-12-31) de probabilité 1 même sous une loi et une origine de la survie antérieure à A ; termes futurs de probabilité < 1",
              list(co$rentes$valeur_echus, arrerages(co)$probabilite[1L], all(arrerages(co)$probabilite[-1L] < 1)), list(300, 1, TRUE))
verifier("invariants (ADR 0014, point 5) : valeur d'une rente identical() à la somme (somme_montants()) de ses lignes futures, échues de même ; échéancier trié (cle, id_rente, date, rang, type_flux) en radix ; colonnes du noyau",
         identical(ce$rentes$valeur_futurs, ns$somme_montants(e_ce$valeur_actuelle[!e_ce$echu])$montant) &&
           identical(ce$rentes$valeur_echus, ns$somme_montants(e_ce$valeur_actuelle[e_ce$echu])$montant) &&
           identical(n3$rentes$valeur_futurs, ns$somme_montants(n3$echeancier$valeur_actuelle)$montant) &&
           identical(order(n3$echeancier$cle, n3$echeancier$id_rente, as.numeric(n3$echeancier$date), n3$echeancier$rang,
                           n3$echeancier$type_flux, method = "radix"), seq_len(nrow(n3$echeancier))) &&
           identical(names(n3$echeancier), c("cle", "date", "etat", "type_flux", "flux", "probabilite", "actualisation",
                                             "valeur_actuelle", "id_rente", "rang", "echu")))
# revalorisation par segment (§ B.4, point 7) : contrat résilié le 2026-06-30 (1er janvier 2026 au
# taux en cours 0,01 ; 1er janvier 2027 au taux du contrat résilié 0) ; montant programmé au
# 2026-06-01 (2 400 €/an) non revalorisé avant le 1er janvier 2027 (ancre)
rv_tr <- tranche_r("RV", "1955-01-01", "2026-01-01", "2028-01-01", 1200, "mensuelle", effet = "2025-01-01")
rv_res <- arrerages(vr(rv_tr, list(E = list()), en_cours = 0.01, resilie = 0, fin_contrat = "2026-06-30"))
rv_cours <- arrerages(vr(rv_tr, list(E = list()), en_cours = 0.01, resilie = 0))
rv_prog <- arrerages(vr(rbind(tranche_r("RP", "1955-01-01", "2026-01-01", "2026-06-01", 1200, "mensuelle", effet = "2025-01-01"),
                              tranche_r("RP", "1955-01-01", "2026-06-01", "2028-01-01", 2400, "mensuelle")),
                        list(E = list()), en_cours = 0.01))
verifier_egal("revalorisation palier_1er_janvier (QB4) : janvier 2026 et 2027 sous contrat résilié le 2026-06-30 : 101 et 101 ; contrat en cours : 101 et 102,01 ; montant programmé au 2026-06-01 : 200 en juin 2026, 202 en janvier 2027",
              list(rv_res$flux[c(1L, 13L)], rv_cours$flux[c(1L, 13L)], rv_prog$flux[c(1L, 6L, 13L)]),
              list(c(101, 101), c(101, 102.01), c(101, 200, 202)), tolerance = TOL)
# table par sexe (QB6) et indicateurs hors axes (ADR 0014, point 5 ; source S3 du § B.10)
verifier("table par sexe (§ B.2, QB6) : list(F, M) lue avec la table du sexe de la rente (M : identical() à la table seule)",
         identical(vr(tranche_r("N4", "1955-01-01", "2026-01-01", NA, 1200, sexe = "M"),
                      list(E = list(loi_r("m1", list(F = t_age1, M = t_age2)))))$rentes$valeur_futurs,
                   vr(tranche_r("N4", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m1", t_age2))))$rentes$valeur_futurs))
ha <- vr(rbind(tranche_r("H1", "1951-06-30", "2026-01-01", "2027-07-15", 1200, "mensuelle"),
               tranche_r("H2", "1951-06-30", "2026-01-01", "2027-07-15", 1200, "mensuelle")),
         list(E = list(loi_r("m1", t_gen, "derniere_valeur"))))
verifier_egal("hors axes sous derniere_valeur : rentes valorisées, hors_axes_lu ; une ligne d'indicateur par clé, usage, table et axe (deux rentes de la clé K1 : âge 76 lu deux fois), par indicateur_hors_axes()",
              list(ha$rentes$arret, ha$rentes$hors_axes_lu, ha$indicateurs$regle, ha$indicateurs$valeur_retenue, ha$indicateurs$detail,
                   n1$rentes$hors_axes_lu, nrow(n1$indicateurs)),
              list(c(NA_character_, NA_character_), c(TRUE, TRUE), "hors_axes_derniere_valeur", 2,
                   "usage=m1;identifiant=generation_fictive_b4;id_dossier=K1;axe=age;valeurs=76", FALSE, 0L))
verifier_egal("statut (Q-A4, M1042) : une loi, deux lois à une cause, une loi à plusieurs causes seule : exact ; loi à plusieurs causes composée avec une autre : erreur interne (troisième cas, B5)",
              list(n1$rentes$statut_resultat, n4$rentes$statut_resultat,
                   vr(tranche_r("N1", "1955-01-01", "2026-01-01", NA, 1200),
                      list(E = list(loi_r("m1", t_age1, causes_multiples = TRUE))))$rentes$statut_resultat,
                   interne_r(vr(tranche_r("N4", "1955-01-01", "2026-01-01", NA, 1200),
                                list(E = list(loi_r("m1", t_age1, causes_multiples = TRUE), loi_r("m2", t_age2)))))),
              list("exact", "exact", "exact", TRUE))
verifier_egal("entrées du noyau : état sans entrée de `lois`, tranches chevauchantes, fractionnement sans branche : erreurs internes",
              list(interne_r(vr(tranche_r("N1", "1955-01-01", "2026-01-01", NA, 1200), list(X = list()))),
                   interne_r(vr(rbind(tranche_r("N3", "1955-01-01", "2026-01-01", "2026-06-01", 1200),
                                      tranche_r("N3", "1955-01-01", "2026-05-01", "2027-01-01", 1200)), list(E = list()))),
                   interne_r(vr(tranche_r("N2", "1955-01-01", "2026-01-01", "2027-01-01", 1200), list(E = list()),
                                conventions = modifyList(conv_r, list(fractionnement = "approche"))))),
              list(TRUE, TRUE, TRUE))
verifier_egal("entrées du noyau : bénéficiaire né après l'origine de survie (2026-06-01 > 2025-12-31) : erreur interne, même en service certain ; né à l'origine : valorisé",
              list(interne_r(vr(tranche_r("NN", "2026-06-01", "2026-01-01", "2027-01-01", 1200), list(E = list()))),
                   vr(tranche_r("NN", "2025-12-31", "2026-01-01", "2027-01-01", 1200), list(E = list()))$rentes$valeur_futurs),
              list(TRUE, 1200))
# #381 (spécification de B5f, § 2 ; ADR 0014, point 4, annotation du 19 décembre 2026) : naissance
# admise manquante pour une rente dont aucune survie n'est lue (fin déterministe, aucune unité due
# d'instant postérieur à l'origine A = 2025-12-31 : octobre à décembre 2025, instants au plus le
# 2025-11-30), valeur et statut identical() à ceux de la même rente à naissance renseignée ; une
# survie lue (unités dues en 2026) : erreur interne du noyau, qui nomme la naissance
n381 <- vr(tranche_r("NA1", NA, "2025-10-01", "2026-01-01", 1200), list(E = list(loi_r("m1", t_age1))))
n381_t <- vr(tranche_r("NA1", "1955-01-01", "2025-10-01", "2026-01-01", 1200), list(E = list(loi_r("m1", t_age1))))
verifier_egal("#381 : rente sans survie lue, naissance manquante : valorisée (300 échus, aucun futur), exact, sans arrêt ; rentes et échéancier identical() à ceux de la naissance 1955-01-01",
              list(n381$rentes$valeur_echus, n381$rentes$valeur_futurs, n381$rentes$statut_resultat, n381$rentes$arret,
                   identical(n381$rentes, n381_t$rentes), identical(n381$echeancier, n381_t$echeancier)),
              list(300, 0, "exact", NA_character_, TRUE, TRUE))
garde_r4 <- function(expr) tryCatch({ expr; "aucune erreur" }, error = function(e)
  c(startsWith(conditionMessage(e), "erreur interne de provie"), grepl("date_naissance", conditionMessage(e), fixed = TRUE),
    grepl("survie lue", conditionMessage(e), fixed = TRUE)))
verifier_egal("#381 : rente à survie lue (unités dues en 2026), naissance manquante : erreur interne de la garde r4 (date_naissance, survie lue), sous une loi des âges et en service certain",
              lapply(list(list(E = list(loi_r("m1", t_age1))), list(E = list())), function(l)
                garde_r4(vr(tranche_r("NA2", NA, "2025-10-01", "2026-06-01", 1200), l))),
              list(c(TRUE, TRUE, TRUE), c(TRUE, TRUE, TRUE)))
# frontière sous prorata_presence (instant de survie : le jour dû, origine A) : fin A + 1 (dernier
# jour dû A, instant égal à l'origine) : aucune survie lue, 92 jours d'octobre à décembre 2025 x
# 1 200 / 365, échus ; fin A + 2 (jour dû A + 1, instant postérieur) : garde r4
n381_f <- vr(tranche_r("NA3", NA, "2025-10-01", "2026-01-01", 1200, presence = "prorata_presence"), list(E = list(loi_r("m1", t_age1))))
verifier_egal("#381, frontière en prorata_presence : fin A + 1 : 1 200 x 92 / 365 échus, aucun futur, exact ; fin A + 2 : erreur interne de la garde r4",
              list(n381_f$rentes$valeur_echus, n381_f$rentes$statut_resultat,
                   garde_r4(vr(tranche_r("NA3", NA, "2025-10-01", "2026-01-02", 1200, presence = "prorata_presence"),
                               list(E = list(loi_r("m1", t_age1)))))),
              list(1200 * 92 / 365, "exact", c(TRUE, TRUE, TRUE)), tolerance = TOL)
# zéro exact par construction (somme vide : aucune ligne future)
verifier_egal("#381, frontière en prorata_presence : fin A + 1 : futurs nuls exacts", n381_f$rentes$valeur_futurs, 0)
verifier("aucun nom de garantie, de poste ni de référentiel dans vap_rente() et ses auxiliaires (ADR 0014, points 2 et 7)",
         !any(grepl("deces|rente_conjoint|rente_education|comptes_sociaux|solvabilite|rentes_en_service|arrerages_echus",
                    unlist(lapply(c("vap_rente", ".arrerages_rente", ".lire_loi_rente", ".table_loi", ".statut_lois_rente",
                                    ".controler_entrees_rente"), function(f) deparse(ns[[f]]))))))

# facteur_revalorisation() (ADR 0014, point 8 ; § B.4, point 7) et survie_effet() (point 17)
verifier_egal("facteur_revalorisation(), palier_1er_janvier : 1er janvier y de (début, fin] seuls, sans prorata ; taux_par_annee vide admis (taux_futur) ; (A, 2028-03-01] : 1,01^3 ; (2026-01-01, 2026-12-31] : 1 ; (2026-03-15, 2027-01-01] : 1,01",
              ns$facteur_revalorisation(D(c("2025-12-31", "2026-01-01", "2026-03-15")), D(c("2028-03-01", "2026-12-31", "2027-01-01")),
                                        numeric(0), "palier_1er_janvier", conv, A, 0.01, "revalorisation$rentes"),
              c(1.01^3, 1, 1.01), tolerance = TOL)
refus_chemin <- function(expr) tryCatch({ expr; "aucun refus" }, refus_provie = function(e) {
  m <- conditionMessage(e)
  list(e$motif, startsWith(m, "plan : ") && grepl(" ne couvre pas l'ann", m, fixed = TRUE) && grepl(" 2026 (taux_futur non d", m, fixed = TRUE),
       sub(" ne couvre pas.*$", "", sub("^plan : ", "", m)), e$attendu)
})
verifier_egal("facteur_revalorisation() : le refus plan_incomplet nomme le chemin du plan reçu (ADR 0014, point 8) ; celui du capital décès inchangé",
              list(refus_chemin(ns$facteur_revalorisation(A, D("2026-06-30"), numeric(0), "palier_1er_janvier", conv, A, NULL,
                                                          "revalorisation$rentes$g$contrat_en_cours$taux_futur")),
                   refus_chemin(ns$facteur_revalorisation(A, D("2026-06-30"), c(`2025` = 0.024), "simple", conv, A, NULL, CH))),
              list(list("plan_incomplet", TRUE, "revalorisation$rentes$g$contrat_en_cours$taux_futur",
                        "revalorisation$rentes$g$contrat_en_cours$taux_futur$2026"),
                   list("plan_incomplet", TRUE, CH, "revalorisation$capital_deces$taux_par_annee$2026")))
verifier_egal("survie_effet() (déplacée, Q-A6 (a), M1023) : grille reçue ; uniforme et force_constante sur deux pas (q = 0,1 ; 0,2) ; 1971-07-02 : s = (182/365) / (364/365 + 1/366) (dates en fin de journée)",
              c(ns$survie_effet(c(0, 365, 730), c(0, 365, 730), c(0.1, 0.2), conv_r),
                ns$survie_effet(as.numeric(D(c("1970-01-01", "1971-01-01", "1972-01-01"))), as.numeric(D("1971-07-02")), c(0.1, 0.2),
                                modifyList(conv_r, list(repartition_annee = "force_constante")))),
              c(1, 0.9, 0.72, 0.9 * 0.8^((182 / 365) / (364 / 365 + 1 / 366))), tolerance = TOL)
verifier_egal("une seule définition de survie_effet() dans R/ (ancienne .survie_effet() retirée de risque_en_cours) ; rente_periodique dans TYPES_FLUX_ECHEANCIER",
              list(definitions("survie_effet"), definitions(".survie_effet"), "rente_periodique" %in% ns$TYPES_FLUX_ECHEANCIER),
              list(1L, 0L, TRUE))

# survie conditionnelle à l'origine (#281, constat 2 de l'audit du rang 4a ; règle d'actuary :
# résultat exact, prolongement continu de L(t) / L(o) si L(o) = 0) ; valeurs écrites à la main.
# S1 : née le 1953-06-30, âge 72 à A (q72 = 1 sous age_fictive_b4_1), origine A strictement à
# l'intérieur de l'année d'âge : sous force_constante, L(A) = 0 ; survie 1 au 2025-12-31 (= A),
# 0 ensuite ; six termes mensuels jusqu'au 73e anniversaire (2026-06-30)
s1_tr <- tranche_r("F1", "1953-06-30", "2026-01-01", NA, 1200, "mensuelle")
s1_fc <- vr(s1_tr, list(E = list(loi_r("m1", t_age1))), conventions = modifyList(conv_r, list(repartition_annee = "force_constante")))
verifier_egal("S1 sous force_constante (L(o) = 0) : valeur 100 exactement, sans arrêt, exact ; six termes du 2026-01-31 au 2026-06-30 de probabilités 1, 0, 0, 0, 0, 0",
              list(s1_fc$rentes$valeur_futurs, s1_fc$rentes$arret, s1_fc$rentes$statut_resultat, arrerages(s1_fc)$date,
                   arrerages(s1_fc)$probabilite),
              list(100, NA_character_, "exact", seq(D("2026-02-01"), by = "month", length.out = 6L) - 1,
                   c(1, 0, 0, 0, 0, 0)))
# S1 sous uniforme (§ B.25) : pas 2025-06-29 -> 2026-06-29, origine à 185 jours, instants à 185,
# 216, 244, 275, 305, 336 jours ; S = (365 - d) / 180 ; valeur 100 x 629 / 180 = 62 900 / 180
verifier_egal("S1 sous uniforme (L(o) > 0, quotient inchangé) : 62 900 / 180 ; sous force_constante, deux lois (age_fictive_b4_1 x age_fictive_b4_2) : 100",
              list(vr(s1_tr, list(E = list(loi_r("m1", t_age1))))$rentes$valeur_futurs,
                   vr(s1_tr, list(E = list(loi_r("m1", t_age1), loi_r("m2", t_age2))),
                      conventions = modifyList(conv_r, list(repartition_annee = "force_constante")))$rentes$valeur_futurs),
              list(62900 / 180, 100), tolerance = TOL)
g_sc <- as.numeric(D(c("2020-01-01", "2021-01-01", "2022-01-01")))
o_sc <- as.numeric(D("2021-07-02"))
verifier_egal("survie_conditionnelle() : L(o) = 0 (q = 1 au premier pas), forme directe depuis le pas de l'origine (o = 2021-07-02, t = 2021-10-01) : uniforme 457/548, force_constante 0,5^(91/365) ; t = o : 1 sous les deux",
              c(ns$survie_conditionnelle(g_sc, o_sc, as.numeric(D("2021-10-01")), c(1, 0.5), conv_r),
                ns$survie_conditionnelle(g_sc, o_sc, as.numeric(D("2021-10-01")), c(1, 0.5),
                                         modifyList(conv_r, list(repartition_annee = "force_constante"))),
                ns$survie_conditionnelle(g_sc, o_sc, o_sc, c(1, 0.5), conv_r),
                ns$survie_conditionnelle(g_sc, o_sc, o_sc, c(1, 0.5), modifyList(conv_r, list(repartition_annee = "force_constante")))),
              c(457 / 548, 0.5^(91 / 365), 1, 1), tolerance = TOL)
# pas suivants (k_t > k_o) : grille 2020 à 2024, q = (1 ; 0,5 ; 0,2 ; 0,1), o = 2021-07-02 ;
# t = 2022-07-02 (s_t = 182/365) et t = 2023-07-02 (s_t = (182/365) / (364/365 + 1/366), pas
# 2023-01-01 -> 2024-01-01 en fin de journée)
g_sc4 <- as.numeric(D(c("2020-01-01", "2021-01-01", "2022-01-01", "2023-01-01", "2024-01-01")))
s_23 <- (182 / 365) / (364 / 365 + 1 / 366)
verifier_egal("survie_conditionnelle() : L(o) = 0, pas suivants : uniforme 0,5 / (1 - 0,5 x 182/365) x (1 - 0,2 x 182/365), puis x 0,8 x (1 - 0,1 s) ; force_constante 0,5^(183/365) x 0,8^(182/365), puis 0,5^(183/365) x 0,8 x 0,9^s",
              c(ns$survie_conditionnelle(g_sc4, o_sc, as.numeric(D(c("2022-07-02", "2023-07-02"))), c(1, 0.5, 0.2, 0.1), conv_r),
                ns$survie_conditionnelle(g_sc4, o_sc, as.numeric(D(c("2022-07-02", "2023-07-02"))), c(1, 0.5, 0.2, 0.1),
                                         modifyList(conv_r, list(repartition_annee = "force_constante")))),
              c(0.5 / (1 - 0.5 * 182 / 365) * (1 - 0.2 * 182 / 365), 0.5 / (1 - 0.5 * 182 / 365) * 0.8 * (1 - 0.1 * s_23),
                0.5^(183 / 365) * 0.8^(182 / 365), 0.5^(183 / 365) * 0.8 * 0.9^s_23), tolerance = TOL)
# préconditions (#281, avis d'actuary) : origine strictement avant la dernière date de la grille
# (à la dernière date, s_o = 1 : 0 / 0 sous uniforme avec q = 1, NaN mesuré avant la garde) ;
# dates au plus la dernière date de la grille (au-delà, la formule extrapole : 0,6125941 mesuré
# avant la garde pour la seconde date ci-dessous)
err_sc <- function(expr) tryCatch({ expr; "aucune" }, error = function(e) startsWith(conditionMessage(e), "erreur interne de provie"))
verifier_egal("survie_conditionnelle() : origine à la dernière date de la grille (q = (0,3 ; 1)), date après la dernière date de la grille : erreur interne",
              c(err_sc(ns$survie_conditionnelle(g_sc, g_sc[3L], g_sc[3L], c(0.3, 1), conv_r)),
                err_sc(ns$survie_conditionnelle(g_sc, o_sc, g_sc[3L] + 100, c(0.3, 0.4), conv_r))),
              c(TRUE, TRUE))

# aucune loi lue quand aucun mois dû n'en dépend (#281, constat 3 ; règle d'actuary) : fin
# déterministe et aucun mois dû dont l'instant p_m - 1 soit postérieur à l'origine ; i = 0, sans
# frais. Bénéficiaire né le 1940-01-01 (85 ans à A, hors des axes de age_fictive_b4_1)
s15_tr <- tranche_r("T", "1940-01-01", "2025-01-01", "2025-07-01", 1200, "trimestrielle")
s15 <- lapply(c("refus", "derniere_valeur"), function(h) vr(s15_tr, list(E = list(loi_r("m1", t_age1, h)))))
verifier_egal("S15 (rente finie avant A) sous refus puis sous derniere_valeur : aucune loi lue ; futurs 0, échus 600, sans arrêt, hors_axes_lu FALSE, aucune ligne d'indicateur",
              lapply(s15, function(x) list(x$rentes$valeur_futurs, x$rentes$valeur_echus, x$rentes$arret, x$rentes$hors_axes_lu,
                                           nrow(x$indicateurs))),
              rep(list(list(0, 600, NA_character_, FALSE, 0L)), 2L))
s16 <- vr(tranche_r("U", "1940-01-01", "2025-10-01", "2026-02-01", 1200, "mensuelle"), list(E = list(loi_r("m1", t_age1))))
s16_fc <- vr(tranche_r("U", "1953-06-30", "2025-10-01", "2026-02-01", 1200, "mensuelle"), list(E = list(loi_r("m1", t_age1))),
             conventions = modifyList(conv_r, list(repartition_annee = "force_constante")))
verifier_egal("S16 (seul janvier 2026 futur, instant p_m - 1 = A = origine) : sous refus, futurs 100 (janvier, probabilité 1), échus 300, sans arrêt ; sous force_constante avec q(k0) = 1 (née le 1953-06-30) : 100",
              list(s16$rentes$valeur_futurs, arrerages(s16)$probabilite[!arrerages(s16)$echu], s16$rentes$valeur_echus,
                   s16$rentes$arret, s16_fc$rentes$valeur_futurs),
              list(100, 1, 300, NA_character_, 100))
verifier_egal("S17 (février 2026 dû, instant 2026-01-31 postérieur à l'origine) : loi lue, arrêt hors_axes inchangé ; variante de N6 finie avant A (2021-01-01 au 2021-07-01, mensuelle) : valorisée sans arrêt (futurs 0, échus 600)",
              list(vr(tranche_r("W", "1940-01-01", "2025-10-01", "2026-03-01", 1200, "mensuelle"), list(E = list(loi_r("m1", t_age1))))$rentes$arret,
                   vr(tranche_r("N6v", "1950-06-30", "2021-01-01", "2021-07-01", 1200, "mensuelle", origine = D("2021-12-31")),
                      list(E = list(loi_r("m1", t_gen))), arrete = D("2021-12-31"))$rentes[c("valeur_futurs", "valeur_echus", "arret")]),
              list("hors_axes", data.frame(valeur_futurs = 0, valeur_echus = 600, arret = NA_character_, stringsAsFactors = FALSE)))
# âge le plus élevé lu sous une fin déterministe (#281, audit du rang 4a, N1) : celui de la
# veille du dernier mois dû, toutes tranches ; une dernière tranche sans mois dû, après un trou,
# ne fait lire aucun âge de plus. Née le 1953-03-15, table t_nb (q de 70 à 72 ans, refus, q72 =
# 0,125), A = origine = 2025-12-31 ; janvier et février 2026 dus, instants 2025-12-31 et
# 2026-01-31 (292 et 323 jours après la veille des 72 ans, D_72 - 1 = 2025-03-14, § B.25 ; pas
# de 365 jours) : uniforme 100 + 100 (1 - 0,125 x 323/365) / (1 - 0,125 x 292/365) =
# 198,82039573820396, force_constante 100 + 100 x 0,875^(31/365) = 198,87230445834018 (inchangée :
# seul l'écart des instants compte) ; la tranche du 2026-06-02 au 2026-06-20 n'a aucun mois dû
t_nb <- ns$construire_table(data.frame(age = 70:73, lx = c(100000, 90000, 80000, 70000)), "lx_age", "nb_fictive_b4",
                            "fictive", PROV_B4)
trou_1 <- tranche_r("G", "1953-03-15", "2026-01-01", "2026-03-01", 1200, "mensuelle")
trou_2 <- rbind(trou_1, tranche_r("G", "1953-03-15", "2026-06-02", "2026-06-20", 1200, "mensuelle"))
trou <- lapply(list(conv_r, modifyList(conv_r, list(repartition_annee = "force_constante"))), function(cv)
  list(seule = vr(trou_1, list(E = list(loi_r("m1", t_nb))), conventions = cv),
       trou = vr(trou_2, list(E = list(loi_r("m1", t_nb))), conventions = cv)))
verifier_egal("dernière tranche sans mois dû après un trou : futurs 100 + 100 (1 - 0,125 x 323/365) / (1 - 0,125 x 292/365) (uniforme) et 100 + 100 x 0,875^(31/365) (force_constante), sans arrêt, sous la tranche seule comme avec la tranche vide",
              lapply(trou, function(x) list(x$seule$rentes$valeur_futurs, x$seule$rentes$arret, x$trou$rentes$arret)),
              list(list(100 + 100 * (1 - 0.125 * 323 / 365) / (1 - 0.125 * 292 / 365), NA_character_, NA_character_),
                   list(100 + 100 * 0.875^(31 / 365), NA_character_, NA_character_)),
              tolerance = TOL)
verifier("dernière tranche sans mois dû après un trou : résultat identique (identical()) à celui de la tranche seule, sous les deux répartitions",
         all(vapply(trou, function(x) identical(x$seule$rentes, x$trou$rentes) && identical(x$seule$echeancier, x$trou$echeancier) &&
                      identical(x$seule$indicateurs, x$trou$indicateurs), NA)))

# troncature de la survie avant l'origine (instant max(p_m - 1, o) ; demande d'actuary) : rente
# trimestrielle échue d'octobre 2025 à juin 2026, première période non payée, age_fictive_b4_1 ;
# probabilités recalculées à la main sur la grille des veilles des anniversaires (§ B.25) : pas
# 2024-12-31 -> 2025-12-31 (q70 = 0,1), puis 2025-12-31 -> 2026-12-31 (q71 = 0,2) ; L(d) = 1 -
# 0,1 d / 365 en 2025 (d : jours depuis le 2024-12-31), origine A = 2025-11-15 (d = 319) ;
# décembre 2025 : instant d = 334 ; 2026 : instants à 0, 31, 59, puis 90, 120, 151 jours de A
l_q1 <- function(d) 1 - 0.1 * d / 365
q1 <- function(a1) vr(tranche_r("Q1", "1955-01-01", "2025-10-01", "2026-07-01", 1200, "trimestrielle", origine = D(a1),
                                effet = "2025-01-01"), list(E = list(loi_r("m1", t_age1))), arrete = D(a1))
q1a <- arrerages(q1("2025-11-15"))
q1b <- arrerages(q1("2025-11-30"))
verifier_egal("troncature avant l'origine : A = 2025-11-15 : probabilités (2 + L(334) / L(319)) / 3, 0,9 (3 - 0,2 x 90/365) / (3 L(319)), 0,9 (3 - 0,2 x 361/365) / (3 L(319)) (0,9984989492644852 ; 0,9699789852897028 ; 0,9211648153707596)",
              q1a$probabilite, c((2 + l_q1(334) / l_q1(319)) / 3, 0.9 * (3 - 0.2 * (31 + 59) / 365) / (3 * l_q1(319)),
                                 0.9 * (3 - 0.2 * (90 + 120 + 151) / 365) / (3 * l_q1(319))), tolerance = TOL)
verifier_egal("troncature avant l'origine : A = 2025-11-30 : terme du 2025-12-31 futur (echu FALSE), probabilité exactement 1",
              list(q1b$date[1L], q1b$echu[1L], q1b$probabilite[1L]), list(D("2025-12-31"), FALSE, 1))

# M1071 (b) (constat mineur M1 de l'audit du rang 4a, écart d'un jour de k_fin) : rentière née le
# 1953-02-01 (73 ans le 2026-02-01), table t_nb, tranche du 2026-01-01 au 2026-02-02, mensuelle,
# A = 2025-12-31, hors_axes = refus : janvier et février dus, instants 2025-12-31 et 2026-01-31,
# âge le plus élevé lu 72 (veille du dernier mois dû) ; lire l'âge au premier jour du dernier mois
# dû (73 ans) sortirait des axes. Valeurs sur la grille des veilles (§ B.25 ; pas 2025-01-31 ->
# 2026-01-31, origine à 334 jours, février : instant à la dernière date de la grille) : 100 +
# 100 x 0,875 / (1 - 0,125 x 334/365) = 198,80123743232792 (uniforme ; 198,80170081175106 sur la
# grille des anniversaires, M1071) et 100 + 100 x 0,875^(31/365) = 198,87230445834018
# (force_constante), sans arrêt. Couverture d'un code antérieur juste (G7, M1063) : mutant
# max(max(dus$p), o) tué (mesure du rang 4b).
kfin <- lapply(list(conv_r, modifyList(conv_r, list(repartition_annee = "force_constante"))), function(cv)
  vr(tranche_r("K", "1953-02-01", "2026-01-01", "2026-02-02", 1200, "mensuelle"), list(E = list(loi_r("m1", t_nb))), conventions = cv)$rentes)
verifier_egal("M1071 (b) : née le 1953-02-01, tranche du 2026-01-01 au 2026-02-02, t_nb sous refus : futurs 100 + 100 x 0,875 / (1 - 0,125 x 334/365) (uniforme) et 100 + 100 x 0,875^(31/365) (force_constante), sans arrêt",
              lapply(kfin, function(x) list(x$valeur_futurs, x$arret)),
              list(list(100 + 100 * 0.875 / (1 - 0.125 * 334 / 365), NA_character_), list(100 + 100 * 0.875^(31 / 365), NA_character_)),
              tolerance = TOL)

# origine à la dernière date de la grille (§ B.25, #291) : née le 1953-01-01, A = origine =
# 2025-12-31 = D_73 - 1, âge 72 (q72 = 1 sous age_fictive_b4_1) : k_end = k0 = 72, grille
# (2024-12-31, 2025-12-31) dont l'origine est la dernière date ; horizon D_73 - 1 = A : seul
# décembre 2025 est dû (tranche du 2025-12-01, mensuelle échue), d'instant max(p_m - 1, o) = o :
# survie 1 sans lecture de la grille (survie_conditionnelle() refuserait une origine à la
# dernière date) ; terme du 2025-12-31 échu (100), janvier 2026 non dû (futurs 0).
og <- lapply(c("uniforme", "force_constante"), function(r)
  vr(tranche_r("OG", "1953-01-01", "2025-12-01", NA, 1200, "mensuelle"), list(E = list(loi_r("m1", t_age1))),
     conventions = modifyList(conv_r, list(repartition_annee = r))))
x2623 <- lapply(og, function(x) list(arrerages(x)$date, arrerages(x)$flux, arrerages(x)$probabilite, arrerages(x)$echu,
                                    x$rentes$valeur_futurs, x$rentes$valeur_echus, x$rentes$arret))
verifier_egal("origine à la dernière date de la grille (née le 1953-01-01, A = veille du 73e anniversaire, q72 = 1, tranche du 2025-12-01, mensuelle), uniforme puis force_constante : un terme (2025-12-31, 100, probabilité 1, échu), futurs 0, échus 100, sans arrêt ni erreur interne",
              lapply(x2623, `[`, -5L), rep(list(list(D("2025-12-31"), 100, 1, TRUE, 100, NA_character_)), 2L), tolerance = TOL)
# zéros exacts par construction (somme vide : aucune ligne future)
verifier_egal("origine à la dernière date de la grille : futurs nuls exacts (deux répartitions)", lapply(x2623, `[[`, 5L), rep(list(0), 2L))
verifier_egal("vap_rente() : instant_date autre que fin_journee (absente, debut_journee) : erreur interne (grille des veilles, § B.25)",
              list(interne_r(vr(tranche_r("N1", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m1", t_age1))),
                                conventions = conv_r[setdiff(names(conv_r), "instant_date")])),
                   interne_r(vr(tranche_r("N1", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m1", t_age1))),
                                conventions = modifyList(conv_r, list(instant_date = "debut_journee"))))),
              list(TRUE, TRUE))

# recoupement du noyau et des flux espérés du simulateur (§ B.25, § B.11, § A.16 ; Q-181 (b),
# #291) : sous un plan égal à la loi vraie de v1-modeste-08 (mortalité vraie des rentes de
# .qx_vrai_rentes(), en table lx_age par rente ; revolu, uniforme, decompte_jours = exact_365),
# la probabilité de chaque terme de vap_rente() égale celle de flux_esperes_rentes, à l'arrondi
# près (résultat exact). Rentes de conjoint des contrats collectifs de la fenêtre (hors CS1 et
# CS2, contrats du stock), viagères, sans remariage ni handicap, hors naissance un 29 février :
# 12 rentes, 2 564 termes trimestriels (2 559 complets et 5 coupés par l'horizon). Le dernier
# terme d'une rente, coupé par l'horizon (D_111), a moins de mois dus que la période
# calendaire : le noyau moyenne sur les mois dus, le
# simulateur sur les mois de la période ; la somme des survies mensuelles du terme est égale
# (5 termes). Un mois qui commence le jour D_111, de survie nulle, n'est pas dû (§ B.25, détail
# du rang : ligne retirée) : chaque terme du noyau a sa période du simulateur, et réciproquement
# (avant le retrait, RR0008 et RR0019 portaient une ligne de probabilité 0 sans période).
# Mesure : écarts de 4,4e-16 (probabilités) et 1,8e-15 (sommes) ; sur la grille des
# anniversaires D_k, 2,0e-4 et 5,9e-4 (mutant tué).
j8_r <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", "v1-modeste-08"))
rv_r <- j8_r$verite$rentes_vraies
fe_r <- j8_r$verite$flux_esperes_rentes
gs_r <- j8_r$base$dossiers$id_garantie_souscrite[match(rv_r$id_dossier, j8_r$base$dossiers$id_dossier)]
ct_r <- j8_r$base$garanties_souscrites$id_contrat[match(gs_r, j8_r$base$garanties_souscrites$id_garantie_souscrite)]
sel_r <- rv_r[!is.na(rv_r$id_rente) & rv_r$id_rente %in% fe_r$id_rente & rv_r$code_garantie == "rente_conjoint" &
                !(ct_r %in% c("CS1", "CS2")) & !rv_r$handicape & format(rv_r$date_naissance, "%m-%d") != "02-29", ]
conv_365 <- modifyList(conv_r, list(decompte_jours = "exact_365"))
rec <- do.call(rbind, lapply(seq_len(nrow(sel_r)), function(r) {
  w <- sel_r[r, ]
  q <- ns$.qx_vrai_rentes(j8_r$loi_vraie, w$sexe, as.integer(format(w$date_naissance, "%Y")), FALSE)
  tv <- ns$construire_table(data.frame(age = 0:111, lx = 1e5 * c(1, cumprod(1 - q))), "lx_age", paste0("vraie_", w$id_rente),
                            "fictive", "loi vraie de v1-modeste-08 (tests B4r)")
  f <- fe_r[fe_r$id_rente == w$id_rente, ]
  dp <- function(x) as.POSIXlt(x)
  P <- (dp(f$fin_periode[1L])$year - dp(f$debut_periode[1L])$year) * 12L + dp(f$fin_periode[1L])$mon -
    dp(f$debut_periode[1L])$mon + 1L
  x <- vr(tranche_r(w$id_rente, format(w$date_naissance), "2026-01-01", NA, 1200,
                    names(ns$MOIS_PERIODE_COTISATION)[ns$MOIS_PERIODE_COTISATION == P],
                    if (all(f$date_echeance == f$fin_periode)) "echu" else "a_echoir"),
          list(E = list(loi_r("m", tv))), conventions = conv_365)
  e <- arrerages(x)
  m <- match(e$date, f$date_echeance)
  data.frame(id = w$id_rente, date = e$date, mois = e$flux / 100, mois_periode = P, p = e$probabilite,
             p_sim = f$probabilite[m], n_sim = nrow(f), stringsAsFactors = FALSE)
}))
complet <- rec$mois == rec$mois_periode & !is.na(rec$p_sim)
coupe <- rec$mois < rec$mois_periode & !is.na(rec$p_sim)
verifier_egal("recoupement (§ B.25, #291) : 12 rentes de conjoint de v1-modeste-08 ; chaque période du simulateur a un terme du noyau à sa date ; probabilités égales sur les termes complets (2 559) et sommes des survies mensuelles égales sur les termes coupés par l'horizon (5), à 1e-14 près ; aucun terme du noyau sans période du simulateur, aucune probabilité nulle",
              list(nrow(sel_r), sum(!is.na(rec$p_sim)) == sum(fe_r$id_rente %in% sel_r$id_rente), sum(complet), sum(coupe),
                   max(abs(rec$p - rec$p_sim)[complet]) <= 1e-14,
                   max(abs(rec$p * rec$mois - rec$p_sim * rec$mois_periode)[coupe]) <= 1e-14,
                   sum(is.na(rec$p_sim)), sum(rec$p == 0)),
              list(12L, TRUE, 2559L, 5L, TRUE, TRUE, 0L, 0L))

section("engagement : noyau vap_rente(), loi de maintien, axe anciennete, règle de présence (l'issue 345, rang 4a ; ADR 0014, annotation du rang 0 de B5 ; spécification de B5, § 5.1)")

# Loi de maintien fictive au format anc_600_3 (statut fictive, aucune valeur de l'ANC, M1181),
# écrite à la main : âge 23 (ligne ouverte vers le bas) l = 10 000 aux mois 0 à 3, 8 030, 7 227,
# puis 5 781,6 jusqu'au mois 35 et 2 890,8 au mois 36, soit q(23, 3) = 0,197, q(23, 4) = 0,1,
# q(23, 5) = 0,2, q(23, m) = 0 de 6 à 34 et q(23, 35) = 0,5 ; âge 24 : l = 10 000 x 0,5^m,
# q = 0,5 à toute ancienneté (témoin de l'âge à l'entrée). Valeurs attendues : formes fermées
# écrites en R de base, sans le package ; montant annuel de 365 (un euro par jour sous
# prorata_presence, .JOURS_PAR_AN = 365), i = 0 sauf mention.
l23_4a <- c(rep(10000, 4L), 8030, 7227, rep(5781.6, 30L), 2890.8)
df_4a <- data.frame(age = 23:24)
for (j in 0:36) df_4a[[paste0("m", j)]] <- c(l23_4a[j + 1L], 10000 * 0.5^j)
t_mt <- ns$construire_table(df_4a, "anc_600_3", "maintien_fictif_4a", "fictive", "loi fictive, sans source (tests B5a, rang 4a)")
q3_4a <- 0.197
q4_4a <- 0.1
q5_4a <- 0.2
ij <- function(id, naissance, debut, fin, entree, presence = "prorata_presence", origine = A, montant = 365, effet = debut) {
  tranche_r(id, naissance, debut, fin, montant, "mensuelle", origine = origine, effet = effet, entree = entree, presence = presence)
}
verifier_egal("table de maintien du rang 4a : nature maintien, pas mois, axes age (0 à 24) et anciennete (0 à 35) ; q(23, 3), q(23, 4), q(23, 5), q(23, 35), q(24, 3) lus par 1 - probabilite()",
              list(t_mt$nature, t_mt$pas, names(t_mt$axes), range(t_mt$axes$age), range(t_mt$axes$anciennete),
                   1 - as.vector(ns$probabilite(t_mt, age = c(23, 23, 23, 23, 24), anciennete = c(3, 4, 5, 35, 3), hors_axes = "refus"))),
              list("maintien", "mois", c("age", "anciennete"), c(0L, 24L), c(0L, 35L), c(q3_4a, q4_4a, q5_4a, 0.5, 0.5)),
              tolerance = TOL)
# ancre de la grille (QB5-3 (a)) : l'ancienneté m est atteinte au début du jour
# ajouter_mois(entrée, m), soit à la fin de la journée de sa veille ; quantième absent : 1er du
# mois suivant ; le jour d'entrée appartient au pas 0 ; pas `an` : 12 mois
verifier_egal(".anciennete_rente() : entrée le 2025-01-31 ; jour d'entrée et 2025-02-27 : 0 ; 2025-02-28 (veille du 1er mars, quantième absent) : 1 ; 2025-03-29 : 1 ; 2025-03-30 (veille du 31 mars) : 2 ; au pas de 12 mois : 2026-01-29 : 0, 2026-01-30 : 1",
              list(ns$.anciennete_rente(as.numeric(D("2025-01-31")), as.numeric(D(c("2025-01-31", "2025-02-27", "2025-02-28", "2025-03-29",
                                                                                   "2025-03-30"))), 1L),
                   ns$.anciennete_rente(as.numeric(D("2025-01-31")), as.numeric(D(c("2026-01-29", "2026-01-30"))), 12L)),
              list(c(0L, 0L, 1L, 1L, 2L), c(0L, 1L)))

# Critère 3 (spécification de B5, § 5.1 ; M6) : entrée le 2025-01-01, origine A = 2025-03-31 =
# ajouter_mois(entrée, 3) - 1 (début du pas 3), tranche d'avril 2025 (pas de 30 jours), terme
# égal au pas, q = 0,197, uniforme : survie de fin de journée 1 - q j / 30, j = 1..30, somme
# n - q (n + 1) / 2 = 26,9465 (et non n (1 - q / 2) = 27,045, lecture « milieu ») ; probabilité
# 26,9465 / 30 = 0,898216666666667 (mesure M4, QB5-1 (a)). Sous presence_debut_mois, la même
# tranche vaut 365 / 12 (présence au premier jour, survie 1 à la veille du 1er avril = A).
c3_pp <- vr(ij("C3", "2001-02-01", "2025-04-01", "2025-05-01", "2025-01-01", origine = D("2025-03-31")),
            list(E = list(loi_r("m", t_mt))), arrete = D("2025-03-31"))
c3_dm <- vr(ij("C3", "2001-02-01", "2025-04-01", "2025-05-01", "2025-01-01", "presence_debut_mois", origine = D("2025-03-31")),
            list(E = list(loi_r("m", t_mt))), arrete = D("2025-03-31"))
verifier_egal("critère 3 : prorata_presence, pas de 30 jours, q = 0,197, terme égal au pas, uniforme : 26,9465 = 30 - 0,197 x 31 / 2 ; un terme au 2025-04-30, flux 30, probabilité 0,898216666666667 ; exact ; presence_debut_mois : 365 / 12",
              list(c3_pp$rentes$valeur_futurs, arrerages(c3_pp)$date, arrerages(c3_pp)$flux, arrerages(c3_pp)$probabilite,
                   c3_pp$rentes$statut_resultat, c3_dm$rentes$valeur_futurs),
              list(26.9465, D("2025-04-30"), 30, 26.9465 / 30, "exact", 365 / 12), tolerance = TOL)
# Critère 4, âge à l'entrée constant : la bénéficiaire de C3, née le 2001-02-01, a 23 ans à
# l'entrée et 24 ans à A ; la ligne 23 est lue tout du long. Témoin né le 2000-12-01 (24 ans à
# l'entrée) : ligne 24, q = 0,5, 30 - 0,5 x 31 / 2 = 22,25
c3_24 <- vr(ij("C3", "2000-12-01", "2025-04-01", "2025-05-01", "2025-01-01", origine = D("2025-03-31")),
            list(E = list(loi_r("m", t_mt))), arrete = D("2025-03-31"))
verifier_egal("critère 4 : âge à date_entree_etat constant le long de la trajectoire (23 ans à l'entrée, 24 à A : ligne 23, 26,9465) ; 24 ans à l'entrée : ligne 24, 22,25",
              c(c3_pp$rentes$valeur_futurs, c3_24$rentes$valeur_futurs), c(26.9465, 22.25), tolerance = TOL)

# Critère 4, début et fin en cours de mois, origine en cours de pas : entrée le 2025-01-15,
# grille des veilles 2025-04-14, 2025-05-14, 2025-06-14, 2025-07-14 (pas 3 à 5 de 30, 31 et 30
# jours) ; origine A = 2025-04-20, au 6e jour du pas 3 : L(o) = 1 - 6 q3 / 30 ; tranche du
# 2025-03-10 au 2025-06-20 (fin exclue) : mars échu (22 jours, probabilité 1, nominal), avril (20
# jours au plus l'origine, survie 1, puis d = 7..16 du pas 3), mai (d = 17..30 du pas 3, puis
# d' = 1..17 du pas 4), juin (d' = 18..31 du pas 4, puis d'' = 1..5 du pas 5, fin le 19)
lo_4a <- 1 - 6 * q3_4a / 30
s3_4a <- function(d) (1 - q3_4a * d / 30) / lo_4a
s4_4a <- function(d) (1 - q3_4a) * (1 - q4_4a * d / 31) / lo_4a
s5_4a <- function(d) (1 - q3_4a) * (1 - q4_4a) * (1 - q5_4a * d / 30) / lo_4a
sv_4a <- list(avril = c(rep(1, 20L), s3_4a(7:16)), mai = c(s3_4a(17:30), s4_4a(1:17)), juin = c(s4_4a(18:31), s5_4a(1:5)))
c4 <- vr(ij("C4", "2001-02-01", "2025-03-10", "2025-06-20", "2025-01-15", origine = D("2025-04-20")),
         list(E = list(loi_r("m", t_mt))), arrete = D("2025-04-20"))
verifier_egal("critère 4 : début (2025-03-10) et fin (2025-06-20) en cours de mois, origine en cours de pas (2025-04-20) : termes des 2025-03-31, 04-30, 05-31, 06-30, flux 22, 30, 31, 19 jours, probabilités 1 (échu) puis moyennes des survies de fin de journée ; futurs = somme des survies, échus 22",
              list(arrerages(c4)$date, arrerages(c4)$flux, arrerages(c4)$echu, arrerages(c4)$probabilite,
                   c4$rentes$valeur_futurs, c4$rentes$valeur_echus),
              list(D(c("2025-03-31", "2025-04-30", "2025-05-31", "2025-06-30")), c(22, 30, 31, 19), c(TRUE, FALSE, FALSE, FALSE),
                   c(1, unname(vapply(sv_4a, mean, 0))), sum(unlist(sv_4a)), 22), tolerance = TOL)

# Critère 4, ancienneté 36 (hors de l'axe 0 à 35) : entrée le 2023-01-15, A = 2025-12-31 dans le
# pas 35 (2025-12-14 au 2026-01-14, 31 jours, q = 0,5), tranche de janvier 2026 : le 2026-01-15,
# l'ancienneté 36 est lue. refus : arrêt hors_axes ; derniere_valeur : q(23, 35) = 0,5 reprise,
# valorisée, hors_axes_lu, une ligne d'indicateur (axe anciennete, valeur 36, un point) ; somme
# des survies (d = 18..31 du pas 35, puis d' = 1..17 du pas 36), rapportée à L(o) = 1 - 0,5 x 17 / 31
lo_36 <- 1 - 0.5 * 17 / 31
v_36 <- (sum(1 - 0.5 * (18:31) / 31) + sum(0.5 * (1 - 0.5 * (1:17) / 31))) / lo_36
c36_r <- vr(ij("C36", "2001-02-01", "2026-01-01", "2026-02-01", "2023-01-15"), list(E = list(loi_r("m", t_mt, "refus"))))
c36_d <- vr(ij("C36", "2001-02-01", "2026-01-01", "2026-02-01", "2023-01-15"), list(E = list(loi_r("m", t_mt, "derniere_valeur"))))
verifier_egal("critère 4 : ancienneté 36 sous refus : arrêt hors_axes, aucune ligne ; sous derniere_valeur : valorisée (somme des survies, 21,6777...), hors_axes_lu, ligne hors_axes_derniere_valeur sur l'axe anciennete",
              list(c36_r$rentes$arret, nrow(c36_r$echeancier), c36_r$rentes$valeur_futurs,
                   c36_d$rentes$arret, c36_d$rentes$valeur_futurs, c36_d$rentes$hors_axes_lu, c36_d$indicateurs$regle,
                   c36_d$indicateurs$valeur_retenue, c36_d$indicateurs$detail),
              list("hors_axes", 0L, NA_real_, NA_character_, v_36, TRUE, "hors_axes_derniere_valeur", 1,
                   "usage=m;identifiant=maintien_fictif_4a;id_dossier=K1;axe=anciennete;valeurs=36"), tolerance = TOL)

# Frontière g36 (reprise du rang 4b, #345 ; spécification de B5, § 5.3 ; .horloge_rente()$fin) :
# entrée le 2023-01-15, point de grille de l'ancienneté 36 au 2026-01-14 (veille du 2026-01-15).
# Tranche du 2026-01-01 au 2026-01-15 exclu : dernier jour dû au point de grille g36, survie à la
# fin du pas 35, la loi n'est pas lue en 36 : valorisée sous refus (somme des survies des jours
# d = 18..31 du pas 35, rapportée à L(o)) ; un jour de plus (fin exclue le 2026-01-16) : ancienneté
# 36 lue, arrêt hors_axes. Avant la retouche du noyau (k_fin lu à l'index de l'instant), le premier
# cas était arrêté hors_axes.
g36_r <- vr(ij("G36", "2001-02-01", "2026-01-01", "2026-01-15", "2023-01-15"), list(E = list(loi_r("m", t_mt, "refus"))))
g36_r1 <- vr(ij("G36", "2001-02-01", "2026-01-01", "2026-01-16", "2023-01-15"), list(E = list(loi_r("m", t_mt, "refus"))))
verifier_egal("frontière g36 : dernier jour dû au point de grille de l'ancienneté 36 (2026-01-14) : valorisé sous refus (survies des jours 18 à 31 du pas 35) ; un jour de plus : arrêt hors_axes",
              list(g36_r$rentes$arret, g36_r$rentes$valeur_futurs, g36_r1$rentes$arret),
              list(NA_character_, sum(1 - 0.5 * (18:31) / 31) / lo_36, "hors_axes"), tolerance = TOL)

# Survie nulle sous une loi de maintien (avis d'actuary, Q3) : table fictive où l(23, 4) = 0, soit
# q(23, 3) = 1 (anciennetés suivantes hors domaine, non lues). Entrée le 2025-01-01, origine A =
# 2025-03-31 (début du pas 3, avril, n = 30 jours), tranche du 2025-04-01 au 2025-05-15 :
# horizon au point de grille 2025-04-30 (survie nulle à la fin de cette journée). Le jour V =
# 2025-04-30, dont la fin coïncide avec ce point, n'est pas dû (règle du mois de #291 transposée
# au jour), ni aucun jour de mai : le terme d'avril porte n - 1 = 29 jours. uniforme : survies
# 1 - j / 30, j = 1..29, valeur 14,5 = somme des survies des 30 jours (celle de V est nulle),
# probabilité 0,5 ; force_constante : (1 - 1)^s = 0 dès l'intérieur du pas, la ligne du terme est
# gardée, de probabilité 0, valeur 0 (spécification de B4, § B.26 (e))
df_q1 <- data.frame(age = 23:24)
for (j in 0:36) df_q1[[paste0("m", j)]] <- c(if (j <= 3L) 10000 else 0, 10000 * 0.5^j)
t_q1 <- ns$construire_table(df_q1, "anc_600_3", "maintien_q1_4a", "fictive", "loi fictive, sans source (tests B5a, rang 4a)")
q1 <- lapply(c("uniforme", "force_constante"), function(r) {
  vr(ij("Q1", "2001-02-01", "2025-04-01", "2025-05-15", "2025-01-01", origine = D("2025-03-31")), list(E = list(loi_r("m", t_q1))),
     arrete = D("2025-03-31"), conventions = modifyList(conv_r, list(repartition_annee = r)))
})
lire_q1 <- function(x) list(arrerages(x)$date, arrerages(x)$flux, arrerages(x)$probabilite, x$rentes$valeur_futurs,
                           x$rentes$arret)
verifier_egal("q = 1 (Q3), uniforme : jour V (2025-04-30, fin de journée au point de survie nulle) exclu ; un terme au 2025-04-30 de n - 1 = 29 jours ; probabilité 0,5, valeur 14,5 = somme des survies 1 - j / 30, j = 1..30 ; sans arrêt",
              lire_q1(q1[[1L]]), list(D("2025-04-30"), 29, 0.5, sum(1 - (1:30) / 30), NA_character_), tolerance = TOL)
# zéros exacts par construction ((1 - 1)^s = 0, somme de produits nuls) : tolérance nulle (harnais, #110, M358)
verifier_egal("q = 1 (Q3), force_constante : jour V exclu ; ligne gardée, 29 jours, probabilité 0, valeur 0 ; sans arrêt",
              lire_q1(q1[[2L]]), list(D("2025-04-30"), 29, 0, 0, NA_character_), tolerance = 0)

# Critère 5 et revalorisation au jour : tranche du 2025-12-10 au 2026-02-10 (entrée le
# 2025-10-01, origine A, pas 2 : 2025-11-30 au 2025-12-31, puis pas 3 jusqu'au 2026-01-31, pas 4),
# revalorisation 0,01 au 1er janvier, frais de gestion 0,03 et de PSAP 0,01, i = 0,02 :
# prorata_presence, flux 22 (décembre, échu, nominal), 31 x 1,01 et 9 x 1,01 ;
# presence_debut_mois, janvier et février (le 1er décembre précède le début), 365 / 12 x 1,01
# chacun ; sous les deux, valeur d'une rente identical() à la somme (somme_montants()) de ses
# lignes, futures et échues
c5 <- lapply(c("prorata_presence", "presence_debut_mois"), function(r) {
  vr(ij("C5", "2001-02-01", "2025-12-10", "2026-02-10", "2025-10-01", r, effet = "2025-01-01"), list(E = list(loi_r("m", t_mt))),
     taux = 0.02, gestion = 0.03, psap = 0.01, en_cours = 0.01)
})
verifier_egal("critère 5 : flux revalorisés au jour (palier du 1er janvier) : prorata_presence 22, 31,31, 9,09 ; presence_debut_mois 30,7208333..., 30,7208333...",
              list(arrerages(c5[[1L]])$flux, arrerages(c5[[2L]])$flux), list(c(22, 31 * 1.01, 9 * 1.01), rep(365 / 12 * 1.01, 2L)),
              tolerance = TOL)
verifier("critère 5 : valeur d'une rente identical() à la somme (somme_montants()) de ses lignes, futures et échues, sous prorata_presence et sous presence_debut_mois (frais, actualisation, revalorisation)",
         all(vapply(c5, function(x) {
           e <- x$echeancier
           identical(x$rentes$valeur_futurs, ns$somme_montants(e$valeur_actuelle[!e$echu])$montant) &&
             identical(x$rentes$valeur_echus, ns$somme_montants(e$valeur_actuelle[e$echu])$montant) && nrow(e) > 0L
         }, NA)))

verifier_egal("entrées : règle de présence hors liste ; loi de maintien sans date_entree_etat, ou entrée postérieure à l'origine ; loi de maintien composée avec une loi des âges (horloges différentes) : erreurs internes",
              list(interne_r(vr(ij("E1", "2001-02-01", "2026-01-01", "2026-02-01", "2025-10-01", "prorata_mois"), list(E = list(loi_r("m", t_mt))))),
                   interne_r(vr(ij("E2", "2001-02-01", "2026-01-01", "2026-02-01", NA), list(E = list(loi_r("m", t_mt))))),
                   interne_r(vr(ij("E3", "2001-02-01", "2026-01-01", "2026-02-01", "2026-01-05"), list(E = list(loi_r("m", t_mt))))),
                   interne_r(vr(ij("E4", "2001-02-01", "2026-01-01", "2026-02-01", "2025-10-01"),
                                list(E = list(loi_r("m", t_mt), loi_r("n", t_age1)))))),
              list(TRUE, TRUE, TRUE, TRUE))
# #381 (spécification de B5f, § 2.2, erratum 0.1.3, QB5f-13 (a)) : rente sans survie lue (du
# 2025-10-01 au 2026-01-01, origine A), loi de maintien : à naissance renseignée (2001-06-01),
# erreurs internes de l'horloge inchangées (entrée manquante, antérieure à la naissance,
# postérieure à l'origine ; lois d'horloges différentes) ; à naissance manquante, contrôles qui ne
# lisent pas la naissance gardés (entrée manquante, postérieure à l'origine ; lois d'horloges
# différentes), l'entrée antérieure à la naissance n'étant pas contrôlable
h381 <- function(nai, entree, lois = list(E = list(loi_r("m", t_mt)))) interne_r(vr(ij("H1", nai, "2025-10-01", "2026-01-01", entree), lois))
deux_381 <- list(E = list(loi_r("m", t_mt), loi_r("n", t_age1)))
verifier_egal("#381 : sans survie lue, loi de maintien, naissance 2001-06-01 : entrée NA, 1990-01-01, 2026-03-01, lois d'horloges différentes : erreurs internes ; naissance NA : entrée NA, 2026-03-01, lois d'horloges différentes : erreurs internes, entrée 1990-01-01 : valorisée",
              list(h381("2001-06-01", NA), h381("2001-06-01", "1990-01-01"), h381("2001-06-01", "2026-03-01"),
                   h381("2001-06-01", "2025-06-01", deux_381),
                   h381(NA, NA), h381(NA, "2026-03-01"), h381(NA, "2025-06-01", deux_381), h381(NA, "1990-01-01")),
              list(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, "aucune erreur"))

# Critère 6 (grep) : une seule valeur_actuelle_probable(), une seule règle de fraction de pas
# (.pas_fraction(), survie_effet(), survie_conditionnelle()) ; aucun nom de garantie ni de poste
# du catalogue, ni de l'arrêt de travail, ni de référentiel dans la branche nouvelle
corps_4a <- unlist(lapply(c(".lire_loi_rente", ".probabilite_rente", ".horloge_rente", ".anciennete_rente", ".jours_dus",
                            ".arrerages_rente", ".controler_entrees_rente", "vap_rente"), function(f) deparse(ns[[f]])))
noms_4a <- unique(c(cat_g$garanties$code_garantie, cat_g$postes$poste, "incapacite", "invalidite", "indemnites_journalieres",
                    "comptes_sociaux", "solvabilite"))
verifier_egal("critère 6 : une définition de valeur_actuelle_probable(), .pas_fraction(), survie_effet(), survie_conditionnelle() dans R/ ; aucun nom de garantie, de poste ni de référentiel dans la branche nouvelle et le noyau",
              list(vapply(c("valeur_actuelle_probable", ".pas_fraction", "survie_effet", "survie_conditionnelle"), definitions, 0L),
                   noms_4a[vapply(noms_4a, function(g) any(grepl(g, corps_4a, fixed = TRUE)), NA)]),
              list(c(valeur_actuelle_probable = 1L, .pas_fraction = 1L, survie_effet = 1L, survie_conditionnelle = 1L), character(0)))

section("engagement : branche des rentes en service (#281, rang 4b ; ADR 0014, points 10 et 22 à 29 ; spécification de B4, § B.3 à § B.12)")
# forme (ADR 0014, point 10 ; G1) : la branche des rentes n'écrit le nom d'aucune garantie du
# catalogue ; calculer_engagement() choisit la branche par la méthode, une méthode sans branche est
# une erreur interne
corps_rentes <- unlist(lapply(c(".engagement_rentes", ".rentes_calcul", ".sexe_d03b", ".poste_methode"),
                              function(f) deparse(get(f, envir = ns))))
verifier("ADR 0014, point 10 : aucun code de garantie du catalogue (deces, rente_conjoint ; dictionnaire : rente_education, double_effet, incapacite, invalidite) écrit dans la branche des rentes",
         !any(vapply(c("\"deces\"", "\"rente_conjoint\"", "\"rente_education\"", "\"double_effet\"", "\"incapacite\"", "\"invalidite\""),
                     function(g) any(grepl(g, corps_rentes, fixed = TRUE)), NA)))
p_inc <- b2_plan()
p_inc$postes$deces$sinistres_declares_non_regles$methode <- "methode_inconnue"
verifier_egal("ADR 0014, point 10 : méthode sans branche : erreur interne de provie",
              tryCatch({ ns$calculer_engagement(b2_vue(b2_base_capital(), A), p_inc, b2_tables(), catalogue_garanties(), "deces",
                                                "sinistres_declares_non_regles"); "aucune" },
                       error = function(e) startsWith(conditionMessage(e), "erreur interne de provie : calculer_engagement() : m") &&
                         grepl("sans branche (garantie deces, poste sinistres_declares_non_regles)", conditionMessage(e), fixed = TRUE)),
              TRUE)

section("engagement : second moment du noyau vap_rente() (#332, rang 2a de B5f ; M1179 ; spécification de B5f, § 3.1 à § 3.3 ; ADR 0014, point 5)")
# E[V²] de la valeur actualisée des flux futurs, frais de gestion compris, au grain de l'unité de
# présence, recoupé par l'énumération exacte des temps de sortie, écrite à la main en R de base sans
# le package : la présence étant décroissante, V vaut C_k (cumul des k premières unités, rangées par
# instant de survie) avec la probabilité S_k - S_{k+1} (S_{n+1} = 0), d'où
# E[V²] = Σ_k (S_k - S_{k+1}) C_k² ; tolérance relative 1e-14 (critère 1 du § 3.7 : de l'ordre de
# 1e-15). Survies de N1 (age_fictive_b4_1, née le 1955-01-01, origine A) : unités de 2026,
# 1 - 0,2 s ; de 2027, 0,8 (1 - s), s = jours écoulés depuis A (puis depuis le 2026-12-31) / 365.
enum_m2 <- function(b, S) {
  C <- cumsum(b)
  sum((S - c(S[-1L], 0)) * C^2)
}
mois_m2 <- seq(D("2026-01-01"), by = "month", length.out = 24L)
s12_m2 <- as.numeric(mois_m2[1:12] - 1 - A) / 365
S_m2 <- c(1 - 0.2 * s12_m2, 0.8 * (1 - s12_m2))
# terme mensuel échu (dernier jour du mois) ou trimestriel échu (dernier jour du trimestre) ;
# 2026 et 2027 non bissextiles : durée exact_exact = jours depuis A / 365 ; b = 100 x 1,03 x 1,02^-t
fin_mois_m2 <- c(mois_m2[-1L], D("2028-01-01")) - 1
fin_trim_m2 <- fin_mois_m2[rep(seq(3L, 24L, by = 3L), each = 3L)]
b_m2 <- function(termes) 100 * 1.03 * 1.02^(-as.numeric(termes - A) / 365)
n1_m2 <- lapply(c("mensuelle", "trimestrielle"), function(p) {
  vr(tranche_r("N1", "1955-01-01", "2026-01-01", NA, 1200, p), list(E = list(loi_r("m1", t_age1))), taux = 0.02, gestion = 0.03,
     second_moment = TRUE)
})
verifier_egal("second moment, presence_debut_mois, N1 sous age_fictive_b4_1, i = 0,02, frais de gestion 0,03 : terme mensuel (une unité par terme) et trimestriel (trois unités par terme, sommation sur les mois) : E[V] égale à Σ b S écrite à la main, E[V²] égal à l'énumération exacte des temps de sortie",
              list(n1_m2[[1L]]$rentes$valeur_futurs, n1_m2[[1L]]$rentes$moment2_futurs,
                   n1_m2[[2L]]$rentes$valeur_futurs, n1_m2[[2L]]$rentes$moment2_futurs),
              list(sum(b_m2(fin_mois_m2) * S_m2), enum_m2(b_m2(fin_mois_m2), S_m2),
                   sum(b_m2(fin_trim_m2) * S_m2), enum_m2(b_m2(fin_trim_m2), S_m2)), tolerance = 1e-14)
# prorata_presence, sous la même loi : jours du 2026-01-01 au 2026-02-28 (fin exclue le
# 2026-03-01), instant de survie le jour dû, S = 1 - 0,2 (j - A) / 365 ; montant d'un jour 1 200 /
# 365, d'effet le 2025-01-01, revalorisé de 1 % au 1er janvier 2026 (ancre A) ; termes mensuels échus (31 janvier, 28 février)
jours_m2 <- seq(D("2026-01-01"), D("2026-02-28"), by = "day")
S_j2 <- 1 - 0.2 * as.numeric(jours_m2 - A) / 365
b_j2 <- 1200 / 365 * 1.01 * 1.03 * 1.02^(-as.numeric(ifelse(jours_m2 <= D("2026-01-31"), 31, 59)) / 365)
pp_m2 <- vr(tranche_r("PP", "1955-01-01", "2026-01-01", "2026-03-01", 1200, "mensuelle", effet = "2025-01-01", presence = "prorata_presence"),
            list(E = list(loi_r("m1", t_age1))), taux = 0.02, gestion = 0.03, en_cours = 0.01, second_moment = TRUE)
verifier_egal("second moment, prorata_presence (sommation jour par jour), revalorisation 0,01 au 1er janvier : E[V] et E[V²] égaux à Σ b S et à l'énumération exacte des 59 jours",
              list(pp_m2$rentes$valeur_futurs, pp_m2$rentes$moment2_futurs), list(sum(b_j2 * S_j2), enum_m2(b_j2, S_j2)),
              tolerance = 1e-14)
# DN11 (spécification de B5f, § 3.1, mesures M5 et M6 ; F1 du § 5.3) : rente d'invalidité de 50 €
# par jour (montant annuel 18 250), prorata_presence, mensuelle échue, entrée et début le
# 2025-10-01, née le 1980-02-02 (45 ans à l'entrée), fin exclusive le 2042-02-02, loi
# maintien_invalidite_fictif_b5b (tests/b5b_lois.R, fictive, AUCUNE VALEUR DE L'ANC, M1181),
# i = 0,025, frais de gestion et de PSAP 0,01, revalorisation 0,01 au 1er janvier depuis A :
# valeurs en dur de l'énumération exacte M5 (R base, sans le package) : E[V] = 123 970,2590902101,
# E[V²] = 23 305 380 589,505096 ; échus 4 646 (M6)
source(file.path(racine, "tests", "b5b_lois.R"))
t_inv_m2 <- ns$construire_table(b5b_maintien_invalidite_fictif(), "anc_600_2", "maintien_invalidite_fictif_b5b", "fictive",
                                PROVENANCE_LOIS_B5B)
dn11 <- function(second_moment) {
  vr(tranche_r("DN11", "1980-02-02", "2025-10-01", "2042-02-02", 50 * 365, "mensuelle", entree = "2025-10-01",
               presence = "prorata_presence"), list(E = list(loi_r("maintien_invalidite", t_inv_m2))),
     taux = 0.025, gestion = 0.01, psap = 0.01, en_cours = 0.01, resilie = 0.01, second_moment = second_moment)
}
dn11_m2 <- dn11(TRUE)
verifier_egal("second moment, DN11 (M5, M6) : loi de maintien, horloge des anciennetés, prorata_presence sur 5 876 jours futurs : E[V] = 123 970,2590902101 et E[V²] = 23 305 380 589,505096 de l'énumération exacte ; échus 4 646 ; exact",
              list(dn11_m2$rentes$valeur_futurs, dn11_m2$rentes$moment2_futurs, dn11_m2$rentes$valeur_echus,
                   dn11_m2$rentes$statut_resultat),
              list(123970.2590902101, 23305380589.505096, 4646, "exact"), tolerance = 1e-14)
# invariant (critère 1 du § 3.7) : sans la demande, sortie identical() à celle d'avant #332 (aucune
# colonne de plus) ; avec la demande, la colonne moment2_futurs vient après valeur_echus, et le reste
# de la sortie est identical() à la sortie sans la demande ; cas : N1, N3 (service certain, deux
# tranches), N4 (deux lois), C4 (loi de maintien), C36 (arrêt hors_axes et derniere_valeur, ligne
# d'indicateur), DN11, rente sans terme futur (#381)
cas_m2 <- list(
  N1 = function(sm) vr(tranche_r("N1", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m1", t_age1))), second_moment = sm),
  N3 = function(sm) vr(rbind(tranche_r("N3", "1955-01-01", "2026-01-01", "2026-05-15", 1200, "trimestrielle"),
                             tranche_r("N3", "1955-01-01", "2026-05-15", "2027-01-01", 2400, "trimestrielle")),
                       list(E = list()), taux = 0.02, second_moment = sm),
  N4 = function(sm) vr(tranche_r("N4", "1955-01-01", "2026-01-01", NA, 1200), list(E = list(loi_r("m1", t_age1), loi_r("m2", t_age2))),
                       second_moment = sm),
  C4 = function(sm) vr(ij("C4", "2001-02-01", "2025-03-10", "2025-06-20", "2025-01-15", origine = D("2025-04-20")),
                       list(E = list(loi_r("m", t_mt))), arrete = D("2025-04-20"), second_moment = sm),
  C36r = function(sm) vr(ij("C36", "2001-02-01", "2026-01-01", "2026-02-01", "2023-01-15"), list(E = list(loi_r("m", t_mt, "refus"))),
                         second_moment = sm),
  C36d = function(sm) vr(ij("C36", "2001-02-01", "2026-01-01", "2026-02-01", "2023-01-15"),
                         list(E = list(loi_r("m", t_mt, "derniere_valeur"))), second_moment = sm),
  DN11 = dn11,
  E381 = function(sm) vr(tranche_r("NA1", NA, "2025-10-01", "2026-01-01", 1200), list(E = list(loi_r("m1", t_age1))), second_moment = sm))
inv_m2 <- lapply(cas_m2, function(f) {
  x0 <- f(FALSE)
  x1 <- f(TRUE)
  c(sans_colonne = !("moment2_futurs" %in% names(x0$rentes)),
    place = identical(names(x1$rentes), append(names(x0$rentes), "moment2_futurs", after = match("valeur_echus", names(x0$rentes)))),
    reste = identical(x1$rentes[names(x1$rentes) != "moment2_futurs"], x0$rentes) && identical(x1$echeancier, x0$echeancier) &&
      identical(x1$indicateurs, x0$indicateurs) && identical(x0, f(FALSE)))
})
verifier_egal("invariant : sans la demande, aucune colonne moment2_futurs ; avec la demande, colonne après valeur_echus, rentes (hors colonne), échéancier et indicateurs identical() à la sortie sans la demande (N1, N3, N4, C4, C36 sous refus et derniere_valeur, DN11, rente sans terme futur)",
              inv_m2, lapply(cas_m2, function(f) c(sans_colonne = TRUE, place = TRUE, reste = TRUE)))
n3_m2 <- cas_m2$N3(TRUE)
verifier_egal("rente arrêtée (C36, hors_axes sous refus) : moment2_futurs NA ; rente sans terme futur (échus seuls, naissance manquante, #381) : 0 ; deux rentes d'une même clé : une valeur par rente",
              list(cas_m2$C36r(TRUE)$rentes$moment2_futurs, cas_m2$E381(TRUE)$rentes$moment2_futurs,
                   vr(rbind(tranche_r("R1", "1955-01-01", "2026-01-01", NA, 1200), tranche_r("R2", "1955-01-01", "2026-01-01", "2027-01-01", 1200)),
                      list(E = list(loi_r("m1", t_age1))), second_moment = TRUE)$rentes$moment2_futurs),
              list(NA_real_, 0, c(cas_m2$N1(TRUE)$rentes$moment2_futurs,
                                  vr(tranche_r("R2", "1955-01-01", "2026-01-01", "2027-01-01", 1200), list(E = list(loi_r("m1", t_age1))),
                                     second_moment = TRUE)$rentes$moment2_futurs)))
# service certain (S ≡ 1) : E[V²] = (Σ b)² = E[V]² ; variance lue par la règle du § 3.2
# (.variance_rente(), τ = 1e-12, QB5f-2 (a)) : 0 exactement, malgré le bruit d'arrondi de la soustraction
verifier_egal("service certain (N3, sans loi lue) : E[V²] = E[V]² (à 1e-15 relatif) ; variance 0 exactement par .variance_rente() (règle du § 3.2)",
              n3_m2$rentes$moment2_futurs, n3_m2$rentes$valeur_futurs^2, tolerance = 1e-15)
# zéro exact par construction (.variance_rente() affecte 0 sous son seuil relatif)
verifier_egal("service certain (N3) : variance 0 exacte par .variance_rente()",
              ns$.variance_rente(n3_m2$rentes$moment2_futurs, n3_m2$rentes$valeur_futurs), 0)
v2986 <- ns$.variance_rente(c(1e10 * (1 + 1e-13), 1e10 * (1 - 1e-13), NA, 104), c(1e5, 1e5, 1, 10))
verifier_egal(".variance_rente() (spécification de B5f, § 3.2) : τ = 1e-12 ; écart relatif au plus τ en valeur absolue : 0 ; au-delà : la différence (DN11 : 7 936 755 450,61, écart-type 89 088,469796 de M5) ; NA rendu NA ; en dessous de -τ E[V²] : erreur interne",
              list(ns$.TOLERANCE_VARIANCE_RENTE,
                   v2986[-(1:2)],
                   ns$.variance_rente(dn11_m2$rentes$moment2_futurs, dn11_m2$rentes$valeur_futurs),
                   interne_r(ns$.variance_rente(1e10 * (1 - 2e-12), 1e5))),
              list(1e-12, c(NA, 4), dn11_m2$rentes$moment2_futurs - dn11_m2$rentes$valeur_futurs^2, TRUE), tolerance = 1e-15)
# zéros exacts par construction (.variance_rente() affecte 0 sous son seuil relatif)
verifier_egal(".variance_rente() : écart relatif au plus τ en valeur absolue, des deux côtés : 0 exact", v2986[1:2], c(0, 0))
# moment ou espérance non finis (constat d'audit du rang 2b de B5f) : différence rendue telle quelle,
# jamais remise à 0 (avant : seuil τ x Inf = Inf, variance 0 en silence) ni erreur interne ; lue par
# .cout_moyen_rentes() comme montant_non_fini
verifier_egal(".variance_rente() : E[V²] = Inf (E[V] 1e150 ; 1e308 x 10, E[V] 1e153) : Inf ; E[V] = Inf : -Inf, sans erreur ; les deux Inf : NaN ; mêlé à une valeur finie, celle-ci suit la règle du § 3.2",
              list(ns$.variance_rente(c(Inf, 1e308 * 10), c(1e150, 1e153)), ns$.variance_rente(1e10, Inf), ns$.variance_rente(Inf, Inf),
                   ns$.variance_rente(c(Inf, 1e10 * (1 + 1e-13)), c(1e150, 1e5))),
              list(c(Inf, Inf), -Inf, NaN, c(Inf, 0)))
verifier_egal("DN11 : écart-type viager sqrt(.variance_rente()) = 89 088,469796 (M5, six décimales)",
              sqrt(ns$.variance_rente(dn11_m2$rentes$moment2_futurs, dn11_m2$rentes$valeur_futurs)), 89088.469796, tolerance = 1e-11)
verifier_egal("argument second_moment de vap_rente() : NA, \"oui\", c(TRUE, TRUE), 1 : erreurs internes qui nomment l'argument",
              lapply(list(NA, "oui", c(TRUE, TRUE), 1), function(sm) tryCatch({ cas_m2$N1(sm); "aucune erreur" }, error = function(e)
                startsWith(conditionMessage(e), "erreur interne de provie : vap_rente() : `second_moment`"))),
              list(TRUE, TRUE, TRUE, TRUE))

section("engagement : rentes d'invalidité en service, adaptateur des rentes paramétré (#377, rang 4a ; spécification de B5b, § 5.1 à 5.4 ; M1266)")
# v1-modeste-08 (dossiers invalidite RE001, RE004, RE005 ; § 5.3, mesure M3), loi fictive
# maintien_invalidite_fictif_b5b (tests/b5b_lois.R, format anc_600_2, statut fictive, AUCUNE
# VALEUR DES LOIS DE L'ANC, M1181), périmètre invalidite seul, comptes sociaux ; taux 0,015, frais
# 0,01 et 0,01, revalorisation 0 ; decompte_jours exact_365 (fraction d'un pas linéaire en jours,
# pour le recalcul indépendant de l'ancre). Aucune valeur des cas N1 à N11 ni du couple I4 (rang
# 4b). ecart_age_conjoint non déclaré : D03a `regle` des déclarations du jeu ne l'exige pas pour une
# garantie dont l'état payeur a l'individu assure (.v_rentes_hypotheses(), rang 4b). Les lignes
# borne_loi_maintien (rang 4b) sont testées par tests/unitaires/base_construite_invalidite.R et
# écartées ici (inv_sans_borne()). Poste rentes_a_constituer (exigé depuis le rang 3b de B5f, #392 ;
# plan du § 4.13 de la spécification de B5f) déclaré, ses cellules et ses lignes écartées ici
# (cel_inv(), inv_sans_borne()), sauf au test de la rente non ouverte.
source(file.path(racine, "tests", "b5b_lois.R"))
tb_inv <- b5_tables_incapacite("v1-modeste-08")
t_inv <- ns$construire_table(b5b_maintien_invalidite_fictif(), "anc_600_2", "maintien_invalidite_fictif_b5b", "fictive",
                             PROVENANCE_LOIS_B5B)
entree_inv <- function(t) list(identifiant = t$identifiant, empreinte = t$origine$empreinte, statut = "fictive", hors_axes = "refus")
plan_inv <- function(arrete) {
  p <- b5_plan_incapacite("incapacite", arrete, tb_inv, b5_declarations_incapacite(j8_r, arrete))
  p$perimetre$garanties <- "invalidite"
  p$tables <- list(maintien_invalidite = entree_inv(t_inv), serie_tme = p$tables$serie_tme)
  p$taux <- list(invalidite = list(rentes_en_service = list(comptes_sociaux = 0.015), rentes_a_constituer = list(comptes_sociaux = 0.015)))
  p$frais <- list(invalidite = list(rentes_en_service = list(comptes_sociaux = list(taux_chargement_gestion = 0.01)),
                                    arrerages_echus = list(comptes_sociaux = list(taux_chargement_psap = 0.01)),
                                    rentes_a_constituer = list(comptes_sociaux = list(taux_chargement_gestion = 0.01,
                                                                                       taux_chargement_psap = 0.01))))
  p$revalorisation <- list(rentes = list(invalidite = list(regle = "palier_1er_janvier", contrat_en_cours = list(taux_futur = 0),
                                                           contrat_resilie = list(taux_futur = 0))))
  p$conventions$decompte_jours <- "exact_365"
  p$postes <- list(invalidite = list(
    rentes_en_service = list(methode = "vap_rente", parametres = list(origine_survie = "arrete", rente_suspendue = "reprise_certaine")),
    arrerages_echus = list(methode = "termes_echus_non_payes", parametres = list()),
    rentes_a_constituer = list(methode = "vap_rente_reconstituee", parametres = list(origine_survie = "arrete", debut_service = "entree_etat"))))
  p$restitution$echeanciers <- "tous"
  p
}
tid_inv <- c(par_identifiant(tb_inv), list(maintien_invalidite_fictif_b5b = t_inv))
calc_inv <- function(base, arrete = D("2025-12-31"), p = plan_inv(arrete)) calculer_provisions(base, p, tid_inv)
inv_sans_borne <- function(r) {
  r$indicateurs[r$indicateurs$garantie == "invalidite" & r$indicateurs$regle != "borne_loi_maintien" &
                  r$indicateurs$poste != "rentes_a_constituer", ]
}
cel_inv <- function(r) {
  p <- r$provisions[r$provisions$garantie == "invalidite" & r$provisions$niveau == "calcul" & r$provisions$poste != "rentes_a_constituer", ,
                    drop = FALSE]
  p[order(p$poste), c("poste", "statut_calcul", "motif_arret", "statut_resultat")]
}
b_inv <- j8_r$base
r_inv <- calc_inv(b_inv)
d_inv <- r_inv$dossiers[r_inv$dossiers$garantie == "invalidite", ]
e_inv <- r_inv$echeanciers[r_inv$echeanciers$garantie == "invalidite", ]
ef_inv <- e_inv[e_inv$poste == "rentes_en_service" & e_inv$type_flux == "rente_periodique", ]
verifier_egal("2025-12-31 : deux postes calculés, statut exact (loi non décomposée appliquée seule, ADR 0014, point 19) ; une unité, DO0113 (RE004 ; RE001 et RE005 éteintes par fin_service retraite, § 5.3) ; date d'entrée restituée ; indicateurs : ANC_143_12 seule (ni tarif_vie ni A132_1, § 5.2, point 5), plafond de la série et taux déclaré",
              list(cel_inv(r_inv)$statut_calcul, cel_inv(r_inv)$statut_resultat, d_inv$id_dossier, d_inv$poste, format(d_inv$date_entree_etat),
                   unname(as.list(inv_sans_borne(r_inv)[c("regle", "poste", "valeur_retenue")]))),
              list(c("calcule", "calcule"), c("exact", "exact"), c("DO0113", "DO0113"), c("arrerages_echus", "rentes_en_service"),
                   c("2022-07-31", "2022-07-31"),
                   list("ANC_143_12", "rentes_en_service", 0.015)))
# présence au prorata des jours (§ 5.2, point 6 ; .JOURS_PAR_AN = 365) : flux d'un terme trimestriel
# = 19 600 x jours dus / 365 ; fin par age_fin_service = 62 sous conventions$age (revolu) : né le
# 17/10/1977, dernier jour dû le 16/10/2039, dernier terme le 31/12/2039 (16 jours)
fin_inv <- D("2039-10-17")
debut_trimestre <- function(d) as.Date(format(d - 80, "%Y-%m-01"))
verifier_egal("prorata_presence et fin par l'âge (§ 5.2, points 3 et 6) : 56 termes futurs, flux = 19 600 x jours dus / 365 à 1e-9 près, dernier terme le 2039-12-31 de 16 jours ; terme échu du 2025-12-31 (92 jours) au poste arrerages_echus",
              list(nrow(ef_inv), max(abs(ef_inv$flux - 19600 * as.numeric(pmin(ef_inv$date, fin_inv - 1) - debut_trimestre(ef_inv$date) + 1) / 365)) < 1e-9,
                   format(max(ef_inv$date)), abs(ef_inv$flux[nrow(ef_inv)] - 19600 * 16 / 365) < 1e-9,
                   abs(e_inv$flux[e_inv$poste == "arrerages_echus" & e_inv$type_flux == "rente_periodique"] - 19600 * 92 / 365) < 1e-9),
              list(56L, TRUE, "2039-12-31", TRUE, TRUE))
# ancre au pas an, de bout en bout (§ 5.2, point 7 ; QB5-3 (a)) : x = 44 (âge revolu à l'entrée du
# 31/07/2022), grille des veilles ajouter_mois(entrée, 12k) - 1 = 30 juillet de 2022 + k ; survie
# du jour j (fin de journée), conditionnelle à l'arrêté, recalculée sans le package sur les
# effectifs l(44, k) de la loi (uniforme : interpolation linéaire de l entre deux points de grille ;
# exact_365 : fraction linéaire en jours) ; probabilité d'un terme = moyenne des survies de ses jours
# dus. Mutant : grille des anniversaires sans la veille (31 juillet), écart > 1e-6 (mutant tué).
df_inv <- b5b_maintien_invalidite_fictif()
l44 <- df_inv$effectif[df_inv$age_min %in% 44L][order(df_inv$anciennete[df_inv$age_min %in% 44L])]
survie_inv <- function(g) {
  L <- function(t) {
    k <- findInterval(as.numeric(t), as.numeric(g))
    s <- (as.numeric(t) - as.numeric(g[k])) / (as.numeric(g[k + 1L]) - as.numeric(g[k]))
    l44[k] - s * (l44[k] - l44[k + 1L])
  }
  function(j) L(j) / L(D("2025-12-31"))
}
p_inv <- function(g) {
  S <- survie_inv(g)
  vapply(seq_len(nrow(ef_inv)), function(i) mean(S(seq(debut_trimestre(ef_inv$date[i]), min(ef_inv$date[i], fin_inv - 1), by = "day"))), 0)
}
verifier_egal("ancre au pas an de bout en bout (calculer_provisions() -> adaptateur -> noyau) : probabilités des 56 termes égales au recalcul sur la grille des veilles du 30 juillet à 1e-14 près ; le mutant (31 juillet) s'en écarte de plus de 1e-6 ; anciennetés 0 à 18 de l'âge 44 lues (cellule 44 + 18 = 62, borne)",
              list(max(abs(ef_inv$probabilite - p_inv(D(sprintf("%d-07-30", 2022:2040))))) <= 1e-14,
                   max(abs(ef_inv$probabilite - p_inv(D(sprintf("%d-07-31", 2022:2040))))) > 1e-6, length(l44)),
              list(TRUE, TRUE, 19L))
# 2024-12-31 : RE001 (DO0058, né le 17/02/1963) et RE004 en service ; RE001 finit à 62 ans le
# 17/02/2025 : dernier terme le 31/03/2025, 31 + 16 jours de 20 090 / 365
r_24 <- calc_inv(b_inv, D("2024-12-31"))
e_24 <- r_24$echeanciers[r_24$echeanciers$garantie == "invalidite" & r_24$echeanciers$poste == "rentes_en_service" &
                           r_24$echeanciers$type_flux == "rente_periodique" & r_24$echeanciers$cle == "DO0058", ]
verifier_egal("2024-12-31 : unités DO0058 et DO0113 des deux postes ; RE001 : un terme futur, le 2025-03-31, de 47 jours (fin à 62 ans le 2025-02-17)",
              list(sort(unique(r_24$dossiers$id_dossier[r_24$dossiers$garantie == "invalidite"])), format(e_24$date),
                   abs(e_24$flux - 20090 * 47 / 365) < 1e-9),
              list(c("DO0058", "DO0113"), "2025-03-31", TRUE))
# situations du § 5.3 : sinistre sorti (sortie fin_droits le 15/11/2025, état clos) alors que la
# rente est en service : tranche finie à la sortie, termes échus seuls (45 jours), aucune catégorie
# lue ; rente non ouverte (ouverture_service EV00289 retirée) : aucune unité des deux postes ; depuis
# le rang 3b de B5f (#392 ; spécification de B5f, § 4.2 et § 4.12, QB5f-16), unité S1 du poste
# rentes_a_constituer, sans ligne invalidite_sans_rente_en_service (émission par rentes_en_service
# retirée ; avant : ligne du sinistre SI0054)
b_sortie <- b_inv
ev_s <- b_sortie$evenements[b_sortie$evenements$id_evenement == "EV00291", ]
ev_s$id_evenement <- "EV99001"
ev_s$type_evenement <- "sortie"
ev_s$date_effet <- D("2025-11-15")
ev_s$date_saisie <- D("2025-11-20")
ev_s$categorie_invalidite <- NA_character_
ev_s$motif <- "fin_droits"
b_sortie$evenements <- rbind(b_sortie$evenements, ev_s)
r_s <- calc_inv(b_sortie)
e_s <- r_s$echeanciers[r_s$echeanciers$garantie == "invalidite", ]
b_sans <- b_inv
b_sans$evenements <- b_sans$evenements[b_sans$evenements$id_evenement != "EV00289", ]
r_n <- calc_inv(b_sans)
verifier_egal("§ 5.3 : sinistre clos le 2025-11-15, rente en service : rentes_en_service à 0 (unité DO0113), arrerages_echus = 19 600 x 45 / 365 x 1,01 ; aucune ligne future ; rente non ouverte : postes rentes_en_service et arrerages_echus calculés sans unité, ligne ANC_143_12 seule ; DO0113 unité S1 (rente_non_ouverte) du poste rentes_a_constituer, aucune ligne invalidite_sans_rente_en_service (spécification de B5f, § 4.12, rang 3b)",
              list(cel_inv(r_s)$statut_calcul, r_s$dossiers$montant[r_s$dossiers$garantie == "invalidite" & r_s$dossiers$poste == "rentes_en_service"],
                   abs(r_s$dossiers$montant[r_s$dossiers$garantie == "invalidite" & r_s$dossiers$poste == "arrerages_echus"] -
                         19600 * 45 / 365 * 1.01) < 1e-9, unique(e_s$poste[e_s$poste != "rentes_a_constituer"]),
                   cel_inv(r_n)$statut_calcul, sum(r_n$dossiers$garantie == "invalidite" & r_n$dossiers$poste != "rentes_a_constituer"),
                   inv_sans_borne(r_n)$regle,
                   as.list(r_n$dossiers[r_n$dossiers$garantie == "invalidite" & r_n$dossiers$poste == "rentes_a_constituer", c("id_dossier", "etat")]),
                   sum(r_n$indicateurs$regle == "invalidite_sans_rente_en_service")),
              list(c("calcule", "calcule"), 0, TRUE, "arrerages_echus", c("calcule", "calcule"), 0L, "ANC_143_12",
                   list(id_dossier = "DO0113", etat = "rente_non_ouverte"), 0L))
# arrêts (§ 5.2, points 2 à 4) : taux_rente de la catégorie en vigueur (cat2) absent ; témoin : cat1
# absente, sans effet ; age_fin_service absent ; passage_invalidite retiré (état incapacite à
# l'arrêté, autre que l'état payeur) : parametre_non_determine, DO0113, les deux postes ; ligne
# ANC_143_12 rendue par le poste arrêté
sans_param <- function(nom, categorie = NA_character_) {
  b <- b_inv
  k <- b$parametres$id_garantie_souscrite == "GS012" & b$parametres$parametre == nom &
    (is.na(categorie) | b$parametres$categorie_invalidite %in% categorie)
  b$parametres <- b$parametres[!k, ]
  b
}
b_passage <- b_inv
b_passage$evenements <- b_passage$evenements[b_passage$evenements$id_evenement != "EV00291", ]
arrets_inv <- lapply(list(sans_param("taux_rente", "cat2"), sans_param("age_fin_service"), b_passage), function(b) {
  r <- calc_inv(b)
  list(cel_inv(r)$motif_arret, inv_sans_borne(r)$regle)
})
verifier_egal("§ 5.2 : taux_rente de la catégorie en vigueur absent, age_fin_service absent, état à l'arrêté autre que l'état payeur : les deux postes arrêtés parametre_non_determine, ligne ANC_143_12 rendue ; témoin : taux_rente d'une autre catégorie absent, résultat inchangé",
              list(arrets_inv, identical(calc_inv(sans_param("taux_rente", "cat1"))$provisions, r_inv$provisions)),
              list(rep(list(list(rep("parametre_non_determine", 2L), "ANC_143_12")), 3L), TRUE))
# plan (§ 5.2, points 5 et 7 ; M1266) : taux_tarif refusé ; table par sexe refusée (pas de sexe,
# entrée simple) ; fin_fenetre_143_12 exigée ; table au pas mois sous maintien_invalidite refusée
# (contrôle du pas de resoudre_tables(), pas de l'usage lu dans transitions.csv par l'orchestration)
p_tt <- plan_inv(D("2025-12-31"))
p_tt$taux$invalidite$rentes_en_service$comptes_sociaux <- "taux_tarif"
p_sx <- plan_inv(D("2025-12-31"))
p_sx$tables$maintien_invalidite <- list(F = entree_inv(t_inv), M = entree_inv(t_inv))
p_ff <- plan_inv(D("2025-12-31"))
p_ff$tables$serie_tme$fin_fenetre_143_12 <- NULL
p_ps <- plan_inv(D("2025-12-31"))
p_ps$tables$maintien_invalidite <- entree_inv(tb_inv$maintien_incapacite)
refus_inv <- function(p) tryCatch({ calc_inv(b_inv, p = p); NULL }, refus_provie = function(e) list(e$motif, conditionMessage(e)))
verifier_egal("plan : taux_tarif refusé (plan_invalide) ; table par sexe : entrée inconnue (plan_invalide) ; fin_fenetre_143_12 absente : plan_incomplet ; loi anc_600_3 (pas mois) sous maintien_invalidite (pas an) : plan_invalide (M1266)",
              lapply(list(p_tt, p_sx, p_ff, p_ps), refus_inv),
              list(list("plan_invalide", paste0("plan : taux$invalidite$rentes_en_service$comptes_sociaux : taux_tarif refus\u00e9 pour la ",
                                                "m\u00e9thode vap_rente (l'art. 143-12 ne conna\u00eet pas de taux du tarif)")),
                   list("plan_invalide", "plan : tables$maintien_invalidite$F : entr\u00e9e inconnue du sch\u00e9ma"),
                   list("plan_incomplet", paste0("plan : entr\u00e9e exig\u00e9e absente : tables$serie_tme$fin_fenetre_143_12 (aucune ",
                                                 "valeur par d\u00e9faut)")),
                   list("plan_invalide", "plan : tables$maintien_invalidite : la table maintien_vraie_v1_08 est au pas mois ; pas de l'usage : an")))
# une méthode, une implémentation (§ 5.2, point 3 ; G1) : la fin par l'âge de fin de service des
# deux adaptateurs passe par .date_fin_service(), seule ; .engagement_indemnites() n'appelle plus
# date_atteinte_age() ; aucun nom de garantie dans l'adaptateur des rentes
corps_ij <- deparse(ns$.engagement_indemnites)
corps_rc <- deparse(ns$.rentes_calcul)
verifier_egal("G1 : .date_fin_service() appelée par .engagement_indemnites() et .rentes_calcul() ; plus aucun date_atteinte_age() dans .engagement_indemnites() ; .usages_exiges() porte le pas des usages (maintien_invalidite : an ; serie_tme : NA)",
              list(any(grepl(".date_fin_service(", corps_ij, fixed = TRUE)), any(grepl(".date_fin_service(", corps_rc, fixed = TRUE)),
                   any(grepl("date_atteinte_age(", corps_ij, fixed = TRUE)),
                   {
                     cp_inv <- ns$canoniser_plan(plan_inv(D("2025-12-31")))
                     u <- ns$.usages_exiges(ns$.postes_plan(cp_inv, cat_g), cp_inv, cat_g)
                     u[order(u$usage), c("usage", "pas")]
                   }),
              list(TRUE, TRUE, FALSE, data.frame(usage = c("maintien_invalidite", "serie_tme"), pas = c("an", NA), stringsAsFactors = FALSE)))
# refus de taux_tarif sous la règle de 143-12 : le message nomme la méthode du poste (revue finale,
# /code-review) : catalogue modifié où invalidite a aussi les postes rentes_a_constituer et tardifs
# de rente_conjoint (vap_rente_reconstituee, vap_moyenne_ouverture), validateur .v_taux() lu
# directement
verifier_egal("plan : taux_tarif refusé sous la règle de 143-12 : le message nomme la méthode du poste (vap_rente, vap_rente_reconstituee, vap_moyenne_ouverture)",
              {
                cat_tx <- cat_g
                ajout <- cat_tx$postes[cat_tx$postes$code_garantie == "rente_conjoint" & cat_tx$postes$poste %in% c("rentes_a_constituer", "tardifs"), ]
                ajout$code_garantie <- "invalidite"
                cat_tx$postes <- rbind(cat_tx$postes, ajout)
                v_tx <- ns$.v_taux(cat_tx, "invalidite", c("invalidite/rentes_en_service" = "vap_rente"))
                taux_tx <- function(p) {
                  x <- list(rentes_a_constituer = list(comptes_sociaux = 0.01), rentes_en_service = list(comptes_sociaux = 0.01),
                            tardifs = list(comptes_sociaux = 0.01))
                  x[[p]]$comptes_sociaux <- "taux_tarif"
                  tryCatch({ v_tx(list(invalidite = x), "taux"); "aucun refus" }, refus_provie = function(e) conditionMessage(e))
                }
                vapply(c("rentes_en_service", "rentes_a_constituer", "tardifs"), taux_tx, "", USE.NAMES = FALSE)
              },
              paste0("plan : taux$invalidite$", c("rentes_en_service", "rentes_a_constituer", "tardifs"),
                     "$comptes_sociaux : taux_tarif refus\u00e9 pour la m\u00e9thode ", c("vap_rente", "vap_rente_reconstituee", "vap_moyenne_ouverture"),
                     " (l'art. 143-12 ne conna\u00eet pas de taux du tarif)"))
# pas lu sur les transitions de la garantie (revue finale, /code-review) : catalogue modifié d'une
# transition au pas mois de maintien_invalidite depuis un état qui n'est l'état payeur d'aucune
# garantie : pas de maintien_invalidite toujours an pour invalidite (aucune erreur interne)
verifier_egal(".usages_exiges() : pas de l'usage lu sur les transitions de la garantie (transition étrangère au pas mois sans effet)",
              {
                cat_tr <- cat_g
                tr <- cat_tr$transitions[cat_tr$transitions$usage == "maintien_invalidite", , drop = FALSE][1L, ]
                tr$depuis <- "etat_hors_garantie"
                tr$pas <- "mois"
                cat_tr$transitions <- rbind(cat_tr$transitions, tr)
                cp_inv <- ns$canoniser_plan(plan_inv(D("2025-12-31")))
                u <- ns$.usages_exiges(ns$.postes_plan(cp_inv, cat_tr), cp_inv, cat_tr)
                u[order(u$usage), c("usage", "pas")]
              },
              data.frame(usage = c("maintien_invalidite", "serie_tme"), pas = c("an", NA), stringsAsFactors = FALSE))
# D03e (§ 5.2, point 4 ; § 5.6) : catégorie manquante sur l'événement qui l'a fixée (EV00291,
# passage_invalidite de SI0054) ; sous H (catégorie déclarée cat2, les deux référentiels) : valeurs
# égales au témoin (catégorie cat2 renseignée), statut jugement_expert, code D03e aux deux postes ;
# sans déclaration : refus declaration_manquante du bilan ; traitement X : non admis (defauts.csv :
# D03e traité H seul), plan_invalide
b_d03e <- b_inv
b_d03e$evenements$categorie_invalidite[b_d03e$evenements$id_evenement == "EV00291"] <- NA_character_
p_d03e <- plan_inv(D("2025-12-31"))
h_d03e <- function(r) list(motif = "D03e", referentiel = r, poste = "tous", valeur = "cat2")
p_d03e$donnees$hypotheses <- c(p_d03e$donnees$hypotheses, list(h_d03e("comptes_sociaux"), h_d03e("solvabilite_2")))
r_d03e <- calc_inv(b_d03e, p = p_d03e)
dd_d03e <- r_d03e$dossiers[r_d03e$dossiers$garantie == "invalidite", ]
p_x <- plan_inv(D("2025-12-31"))
p_x$donnees$exclusions <- c(p_x$donnees$exclusions, list(list(motif = "D03e", famille = "engagement", action = "exclure")))
verifier_egal("D03e sous H : montants des deux postes identical() au témoin cat2 renseignée, statut jugement_expert, code D03e ; sans déclaration : declaration_manquante ; X : plan_invalide (traitement H seul)",
              list(identical(dd_d03e$montant, d_inv$montant), dd_d03e$statut_resultat, dd_d03e$hypotheses_defaut,
                   cel_inv(r_d03e)$statut_resultat, refus_inv(plan_inv(D("2025-12-31")))[[1L]],
                   tryCatch({ calc_inv(b_d03e); NULL }, refus_provie = function(e) e$motif),
                   tryCatch({ calc_inv(b_d03e, p = p_x); NULL }, refus_provie = function(e) e$motif)),
              list(TRUE, rep("jugement_expert", 2L), rep("D03e", 2L), rep("jugement_expert", 2L), NULL, "declaration_manquante",
                   "plan_invalide"))
