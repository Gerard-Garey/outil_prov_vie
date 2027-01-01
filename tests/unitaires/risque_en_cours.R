# Tests unitaires du module `risque_en_cours` (R/risque_en_cours.R) ; spécification de B2,
# § 5.5 et § 7.3, critères (3.6), (3.16) et (3.18), cas T1 à T7 du § 7.4 (#66). Exécuté par
# tests/test_unitaires.R : le package est installé et chargé, le harnais est sourcé, `racine`
# est défini. Bases, tables fictives et plan minimal : tests/b2_bases.R.
# Valeurs en dur : cas T1 à T7 du § 7.4 (mesure m7 de la spécification ; T3, T4 et T6 selon
# l'erratum v1.0.4 : durées exact_exact du § 2.5, 2024 bissextile, la durée de 2024-01-01 à
# 2025-01-01 valant 365/366 + 1/365), tolérance relative 1e-10 (critère 3.6). Valeurs de
# `lifecontingencies` en dur : critère (3.11), § 7.6 (après T6).

source(file.path(racine, "tests", "b2_bases.R"))
ns <- asNamespace("provie")
motif_de <- function(expr) {
  tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif,
           error = function(e) paste("autre :", conditionMessage(e)))
}
TOL <- 1e-10
tb <- b2_tables()
cat_g <- catalogue_garanties()
P3 <- "provision_mathematique_temporaire_deces"
A1 <- D("2025-01-01")
plan_p3 <- function(arrete = A1, gestion = 0, acquisition = 0, cotisation = 0, methode = "prospective_prime_pure") {
  p <- b2_plan(tb, arrete)
  fr <- list(taux_chargement_gestion = gestion, taux_chargement_acquisition = acquisition,
             taux_chargement_cotisation = cotisation)
  p$frais$deces[[P3]]$comptes_sociaux <- fr
  p$postes$deces[[P3]]$individuel$methode <- methode
  p
}
indiv <- function(base, plan, arrete = plan$arrete, declarations = NULL) {
  ns$provisions_individuelles(b2_vue(base, arrete, declarations), plan, tb, TRUE)
}
risque <- function(base, plan, arrete = plan$arrete, declarations = NULL) {
  ns$calculer_risque_en_cours(b2_vue(base, arrete, declarations), plan, tb, cat_g, "deces", P3)
}

section("risque_en_cours : P3 individuel, cas T1 à T6 (critère 3.6)")

t1 <- indiv(b2_base_p3(), plan_p3())$contrats
verifier_egal("T1 : prime unique, taux_chargement_gestion 0 : 4 786,6205305652", t1$montant, 4786.6205305652, tolerance = TOL)
verifier_egal("T2 : T1 avec taux_chargement_gestion 0,001 : 4 882,6989619377",
              indiv(b2_base_p3(), plan_p3(gestion = 0.001))$contrats$montant, 4882.6989619377, tolerance = TOL)
t3 <- indiv(b2_base_p3("annuelle"), plan_p3(acquisition = 0.01))$contrats
verifier_egal("T3 (erratum v1.0.4) : primes annuelles, prospective_prime_pure, acquisition 0,01 : prime pure 1 937,9979846645 ; A_effet 5 626,2288966461 ; ä_effet 2,9031139047 ; P_z 2 282,4557058603 ; provision 2 593,6728916013 = T1 - P_z x 0,98 / 1,02",
              c(t3$a_effet / t3$a_double_effet, t3$a_effet, t3$a_double_effet, t3$prime, t3$montant,
                t1$montant - t3$prime * 0.98 / 1.02),
              c(1937.9979846645, 5626.2288966461, 2.9031139047, 2282.4557058603, 2593.6728916013, 2593.6728916013),
              tolerance = TOL)
t4 <- indiv(b2_base_p3("annuelle"), plan_p3())$contrats
verifier_egal("T4 (erratum v1.0.4) : acquisition 0 : 2 924,6224668679 ; rétrospective avant la prime de l'échéance A : 986,6244822033",
              c(t4$montant, t4$retro_avant_prime), c(2924.6224668679, 986.6244822033), tolerance = TOL)
verifier("T4 : recoupement exact prospective = rétrospective (Norberg) : prime de l'échéance A comprise, écart relatif < 1e-10 ; témoin jamais restitué (montant = prospective)",
         abs(t4$retro_apres_prime - t4$montant) < 1e-10 * t4$montant &&
           abs(t4$retro_apres_prime - t4$retro_avant_prime - t4$prime) < 1e-9 &&
           isTRUE(all.equal(risque(b2_base_p3("annuelle"), plan_p3())$cellules$montant, t4$montant, tolerance = 0)))
verifier_egal("T5 : prospective_prime_declaree, prime_periodique 2 300, taux_chargement_cotisation 0,05 : 2 687,3068050750",
              indiv(b2_base_p3("annuelle", prime = 2300), plan_p3(cotisation = 0.05, methode = "prospective_prime_declaree"))$contrats$montant,
              2687.3068050750, tolerance = TOL)
t6 <- indiv(b2_base_p3("annuelle"), plan_p3(D("2024-01-01"), acquisition = 0.03))$contrats
verifier_egal("T6 : T3 avec acquisition 0,03, arrêté à la date d'effet (prime de l'effet passée) : valeur avant plancher négative, provision 0 (plancher par contrat)",
              list(t6$valeur < 0, t6$montant), list(TRUE, 0))
verifier_egal("T6 (erratum v1.0.4) : valeur avant plancher -28,6288517481", t6$valeur, -28.6288517481, tolerance = TOL)

# Contre-vérification par `lifecontingencies` (critère 3.11, spécification de B2, § 7.6, #66). Valeurs
# imprimées par tests/contre_verification/b2_lifecontingencies.R, hors CI, le 12/11/2026 : R version
# 4.3.3 (2024-02-29), lifecontingencies 1.6.0 (la 1.6.3 exige R >= 4.4.0 : 1.6.0 installée depuis
# l'archive CRAN, avec Rcpp 1.1.2 et ggplot2 4.0.3), commande
#   R_LIBS=<bibliothèque> Rscript tests/contre_verification/b2_lifecontingencies.R
# (%.10f). T1 = Axn(x = 41, n = 2) x 100 000 ; A_effet = Axn(x = 40, n = 3) x 100 000 ; ä_effet =
# axn(x = 40, n = 3), table fictive du § 3.6, taux 0,02. `Axn` et `axn` comptent des durées entières :
# elles se comparent aux valeurs à durées entières recalculées ici en R de base ; l'écart du code
# (durée 2024-01-01 à 2025-01-01 = 365/366 + 1/365, 29 février 2024, § 2.5) est vérifié à part.
# Régénération sur ordre du mainteneur, avec tableau avant / après.
lc_t1 <- 4786.6205305652
lc_a_effet <- 5626.2297306466
lc_a_effet_vie <- 2.9031141869
lx_lc <- c(100000, 99000, 97020, 94109.4)
v_lc <- 1 / 1.02
dx_lc <- lx_lc[-4L] - lx_lc[-1L]
ent_t1 <- 100000 * sum(v_lc^(1:2) * dx_lc[2:3]) / lx_lc[2L]
ent_a_effet <- 100000 * sum(v_lc^(1:3) * dx_lc[1:3]) / lx_lc[1L]
ent_a_effet_vie <- sum(v_lc^(0:2) * lx_lc[1:3]) / lx_lc[1L]
# Les trois valeurs sont supérieures à 1 : tolérance relative 1e-10, qui couvre l'arrondi de l'impression
# (5e-11 en absolu, soit 1,7e-11 en relatif pour ä_effet, la plus petite) ; un appel par valeur.
verifier_egal("lifecontingencies 1.6.0 (R 4.3.3, 12/11/2026) : T1 = Axn(41, 2) x 100 000 = 4 786,6205305652, égal à la valeur à durées entières recalculée en R de base",
              lc_t1, ent_t1, tolerance = TOL)
verifier_egal("lifecontingencies 1.6.0 : A_effet = Axn(40, 3) x 100 000 = 5 626,2297306466, égal à la valeur à durées entières recalculée en R de base",
              lc_a_effet, ent_a_effet, tolerance = TOL)
verifier_egal("lifecontingencies 1.6.0 : ä_effet = axn(40, 3), paiement d'avance = 2,9031141869, égal à la valeur à durées entières recalculée en R de base",
              lc_a_effet_vie, ent_a_effet_vie, tolerance = TOL)
verifier_egal("T1 du code égal à la valeur de lifecontingencies (4 786,6205305652), aucun effet du 29 février 2024",
              t1$montant, lc_t1, tolerance = TOL)
ecart_lc <- c(a_effet = (lc_a_effet - t3$a_effet) / t3$a_effet,
              a_effet_vie = (lc_a_effet_vie - t3$a_double_effet) / t3$a_double_effet)
verifier("A_effet et ä_effet du code sous les valeurs de lifecontingencies, d'un écart relatif entre 5e-8 et 3e-7 (mesuré : 1,48e-7 et 9,7e-8), dû au 29 février 2024 (durée 2024 = 365/366 + 1/365, § 2.5 ; § 7.6)",
         all(ecart_lc > 5e-8 & ecart_lc < 3e-7))

# arrêté entre deux anniversaires (fraction s de l'année d'assurance, répartition uniforme ou
# force constante ; spécification de B2, § 5.5), calcul indépendant
A_mi <- D("2025-07-01")
s <- 181 / 365
t_1 <- 184 / 365
attendu_mi <- function(p_s) {
  p1 <- 0.98
  d1 <- 1 - p1 / p_s
  100000 * (d1 * 1.02^(-t_1) + (p1 / p_s) * 0.03 * 1.02^(-(t_1 + 1)))
}
verifier_egal("arrêté en cours d'année (2025-07-01, s = 181/365) : décès jusqu'à l'anniversaire 1 - p(1)/p(s), uniforme p(s) = 1 - s q ; force constante p(s) = (1 - q)^s",
              c(indiv(b2_base_p3(), plan_p3(A_mi))$contrats$montant,
                indiv(b2_base_p3(), local({ p <- plan_p3(A_mi); p$conventions$repartition_annee <- "force_constante"; p }))$contrats$montant),
              c(attendu_mi(1 - s * 0.02), attendu_mi(0.98^s)), tolerance = TOL)
p_mois <- plan_p3()
p_mois$postes$deces[[P3]]$individuel$parametres$pas <- "mois"
e_mois <- indiv(b2_base_p3(), p_mois)$echeancier
verifier_egal("pas mensuel : douze pas dans l'année d'assurance 2025, probabilités de décès sommées à q_41 = 0,02 (uniforme) ; flux au terme du pas",
              list(sum(as.numeric(format(e_mois$date, "%Y")) == 2025 | e_mois$date == D("2026-01-01")) >= 12L,
                   sum(e_mois$probabilite[e_mois$date <= D("2026-01-01")]), e_mois$date[1L]),
              list(TRUE, 0.02, D("2025-02-01")), tolerance = TOL)
p_milieu <- plan_p3()
p_milieu$postes$deces[[P3]]$individuel$parametres$paiement_capital <- "milieu_pas"
verifier_egal("paiement_capital milieu_pas : début du pas + partie entière de la moitié des jours (2025-01-01 + 182 ; 2026-01-01 + 182)",
              indiv(b2_base_p3(), p_milieu)$echeancier$date, D(c("2025-07-02", "2026-07-02")))

section("risque_en_cours : P3 collectif (T7), cellule, indicateurs, hypothèse D03h, arrêts")

A7 <- D("2025-12-31")
t7 <- ns$provisions_collectives(b2_vue(b2_base_p3(cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"),
                                                                          montant = 1200)), A7),
                                plan_p3(A7, cotisation = 0.10))
verifier_egal("T7 : prorata_cotisation, émission 1 200 du 2025-07-01 au 2026-06-30, chargement 0,10, arrêté 2025-12-31 : 535,5616438356 (181 jours sur 365)",
              list(t7$id_contrat, t7$montant), list("CT3", 535.5616438356), tolerance = TOL)
verifier_egal("prorata_cotisation : période entièrement postérieure à l'arrêté (2026-02-01 au 2026-12-31) : part 1 (jours postérieurs bornés à la période) ; période échue : rien",
              ns$provisions_collectives(b2_vue(b2_base_p3(cotisation = data.frame(debut = D(c("2026-02-01", "2025-01-01")),
                                                                                  fin = D(c("2026-12-31", "2025-12-31")),
                                                                                  montant = c(1000, 500),
                                                                                  mouvement = D("2025-12-15"))), A7),
                                        plan_p3(A7))$montant,
              1000, tolerance = TOL)
r3 <- risque(b2_base_p3("annuelle", cotisation = data.frame(debut = D("2024-07-01"), fin = D("2025-06-30"), montant = 1200)),
             plan_p3(acquisition = 0.01))
verifier_egal("cellule P3 : champs individuel et collectif réunis, méthode « individuel:...;collectif:... », statut le plus faible (approximation_numerique du collectif), aucun dossier",
              list(names(r3$cellules), r3$cellules$methode, r3$cellules$statut_resultat, r3$cellules$statut_methode,
                   r3$cellules$montant, nrow(r3$dossiers), r3$cellules$provision, unique(r3$echeanciers$cle)),
              list(ns$COLONNES_CELLULES, "individuel:prospective_prime_pure;collectif:prorata_cotisation", "approximation_numerique",
                   "recommandee", t3$montant + 1200 * 180 / 365, 0L, "provision_mathematique_vie", "CT2"), tolerance = TOL)
verifier_egal("indicateurs P3 : tarif_vie (taux retenu 0,02 = taux du tarif : pas de dépassement), A132_1 à la date d'effet de la version de garantie et à l'arrêté (approximation_arrete), primes périodiques (X5 : référence 0,018, TRUE)",
              list(r3$indicateurs$regle, r3$indicateurs$depassement, r3$indicateurs$valeur_regle[2L],
                   grepl("approximation_arrete", r3$indicateurs$detail), grepl("date=2024-01-01", r3$indicateurs$detail[2L])),
              list(c("tarif_vie", "A132_1", "A132_1"), c(FALSE, TRUE, TRUE), 0.018, c(FALSE, FALSE, TRUE), TRUE), tolerance = TOL)
# D03h : taux du tarif manquant ; hypothèse déclarée (0 %) appliquée à la prime pure, à tarif_vie
d03h <- list(hypotheses = list(list(motif = "D03h", referentiel = "comptes_sociaux", poste = "tous", valeur = "0"),
                               list(motif = "D03h", referentiel = "solvabilite_2", poste = "tous", valeur = "0.01")))
r_h <- risque(b2_base_p3(tarif = NA), plan_p3(), declarations = d03h)
c_h <- indiv(b2_base_p3(tarif = NA), plan_p3(), declarations = d03h)$contrats
verifier_egal("D03h : taux du tarif manquant, hypothèse 0 % (comptes_sociaux) : taux du tarif 0, statut jugement_expert, tarif_vie en dépassement (0,02 > 0), mention hypothese_D03h",
              list(c_h$taux_tarif, c_h$hypothese_d03h, r_h$cellules$statut_resultat, r_h$indicateurs$depassement[1L],
                   r_h$indicateurs$detail[1L]),
              list(0, TRUE, "jugement_expert", TRUE, "id_contrat=CT2;hypothese_D03h"))
verifier_egal("D03h : sans hypothèse déclarée, declaration_manquante ; valeur non décimale, plan_invalide (au plan, par lire_declarations() de vue_a_date(), erratum v1.0.21, #99)",
              list(motif_de(risque(b2_base_p3(tarif = NA), plan_p3())),
                   motif_de(risque(b2_base_p3(tarif = NA), plan_p3(),
                                   declarations = list(hypotheses = lapply(d03h$hypotheses, function(h) { h$valeur <- "zero"; h }))))),
              list("declaration_manquante", "plan_invalide"))
# forme contrôlée au plan seulement (erratum v1.0.21, § 2.3, #99) : une valeur hors forme qui
# atteindrait le lecteur (vue modifiée à la main) est une erreur interne, non un refus
v_h <- b2_vue(b2_base_p3(tarif = NA), plan_p3()$arrete, d03h)
v_h$hypotheses <- lapply(v_h$hypotheses, function(h) { h$valeur <- "zero"; h })
verifier_egal("D03h : valeur hors forme atteignant taux_tarif_version() (vue modifiée à la main) : erreur interne ; valeur de la vue : 0, tirée de l'hypothèse",
              list(startsWith(motif_de(ns$taux_tarif_version(v_h, "comptes_sociaux", P3, 1L)), "autre : erreur interne de provie : hypoth"),
                   ns$taux_tarif_version(b2_vue(b2_base_p3(tarif = NA), plan_p3()$arrete, d03h), "comptes_sociaux", P3, 1L)),
              list(TRUE, data.frame(taux = 0, d03h = TRUE, manquant = FALSE)))
verifier_egal("taux_tarif_version() : taux renseigné lu, hypothèse non lue ; taux manquant sans hypothèse appliquée au poste : manquant, taux NA, aucun refus levé",
              list(ns$taux_tarif_version(b2_vue(b2_base_p3(), plan_p3()$arrete, d03h), "comptes_sociaux", P3, c(1L, 1L)),
                   ns$taux_tarif_version(b2_vue(b2_base_p3(tarif = NA), plan_p3()$arrete), "comptes_sociaux", P3, 1L)),
              list(data.frame(taux = c(0.02, 0.02), d03h = c(FALSE, FALSE), manquant = c(FALSE, FALSE)),
                   data.frame(taux = NA_real_, d03h = FALSE, manquant = TRUE)))
verifier_egal("arrêt hors_axes (hors_axes = refus) : assuré de 45 ans à l'effet (table 40 à 42) : poste arrêté, contrat en cause ; derniere_valeur : calculé",
              { b <- b2_base_p3(); b$assures$date_naissance <- D("1979-01-01")
                r <- risque(b, plan_p3())
                p_dv <- plan_p3(); p_dv$tables$mortalite_tarif$hors_axes <- "derniere_valeur"
                list(r$cellules$statut_calcul, r$cellules$motif_arret, attr(r$cellules, "identifiant_arret"),
                     risque(b, p_dv)$cellules$statut_calcul) },
              list("arrete", "hors_axes", "CT2", "calcule"))
# critère (4.13), #108 (spécification de B2, § 5.5, § 5.6 et § 6.2, « Refus nés à la lecture »,
# erratum v1.0.21) : le refus declaration_manquante de D03h (taux du tarif manquant sans
# hypothèse D03h de P3 ou de `tous`) et celui de D03f appliquée pour un autre poste seulement
# (R2) sont levés après tous les arrêts du poste, les deux champs compris (hors_axes du champ
# (a), parametre_non_determine du champ (b)) ; champ (a) avant champ (b). Valeurs en dur :
# assuré AS2 né le 1979-01-01 (45 ans à l'effet, table de 40 à 42 ans) ; « avant » mesuré à
# 172986f.
hyp_p <- function(motif, valeur, poste) {
  lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = poste, valeur = valeur))
}
d03h_autre <- hyp_p("D03h", "0", "sinistres_declares_non_regles")
d03f_autre <- hyp_p("D03f", "regle", "sinistres_declares_non_regles")
d03f_conserver <- data.frame(motif = "D03f", famille = ns$FAMILLES_CALCUL, action = "conserver", stringsAsFactors = FALSE)
issue_p3 <- function(expr) {
  tryCatch({ r <- expr; list(r$cellules$statut_calcul, r$cellules$motif_arret, attr(r$cellules, "identifiant_arret")) },
           refus_provie = function(e) list("refus", e$motif, e$identifiants))
}
hors_a <- b2_base_p3(tarif = NA)
hors_a$assures$date_naissance <- D("1979-01-01")
# cotisation de CT3 sans debut_periode, de fin postérieure à l'arrêté (période non déterminée)
cot_nd <- data.frame(debut = D(NA), fin = D("2025-06-30"), montant = 1200, mouvement = D("2024-07-01"))
verifier_egal("(4.13) (a) P3 individuel, taux du tarif manquant, assuré hors des axes (hors_axes = refus), D03h déclarée pour un autre poste seulement : arrêt hors_axes, CT2 (avant : refus declaration_manquante) ; même cas sans aucune D03h : même arrêt",
              list(issue_p3(risque(hors_a, plan_p3(), declarations = list(hypotheses = d03h_autre))),
                   issue_p3(risque(hors_a, plan_p3()))),
              list(list("arrete", "hors_axes", "CT2"), list("arrete", "hors_axes", "CT2")))
verifier_egal("(4.13) (b) même cas, assuré dans les axes : refus declaration_manquante, GS2 (inchangé)",
              issue_p3(risque(b2_base_p3(tarif = NA), plan_p3(), declarations = list(hypotheses = d03h_autre))),
              list("refus", "declaration_manquante", "GS2"))
verifier_egal("(4.13) (c) taux du tarif manquant de CT2, D03h pour un autre poste ; cotisation de CT3 de période non déterminée (D03f conserver) : arrêt parametre_non_determine, CT3 (avant : refus declaration_manquante) ; témoin, D03h tous : même arrêt",
              list(issue_p3(risque(b2_base_p3(tarif = NA, cotisation = cot_nd), plan_p3(),
                                   declarations = list(exclusions = d03f_conserver, hypotheses = d03h_autre))),
                   issue_p3(risque(b2_base_p3(tarif = NA, cotisation = cot_nd), plan_p3(),
                                   declarations = list(exclusions = d03f_conserver, hypotheses = hyp_p("D03h", "0", "tous"))))),
              list(list("arrete", "parametre_non_determine", "CT3"), list("arrete", "parametre_non_determine", "CT3")))
refus_p3 <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) list(e$motif, e$table, e$colonne, e$identifiants))
verifier_egal("(4.13) (d) cotisation de CT3 de période non déterminée (debut_periode manquante), D03f regle déclarée pour un autre poste seulement : refus declaration_manquante sur cotisations, debut_periode, CO1 (avant : arrêt parametre_non_determine, CT3) ; témoin, D03f tous : calculé",
              list(refus_p3(risque(b2_base_p3(cotisation = cot_nd), plan_p3(), declarations = list(hypotheses = d03f_autre))),
                   issue_p3(risque(b2_base_p3(cotisation = cot_nd), plan_p3(),
                                   declarations = list(hypotheses = hyp_p("D03f", "regle", "tous"))))[[1L]]),
              list(list("declaration_manquante", "cotisations", "debut_periode", "CO1"), "calcule"))
verifier_egal("(4.13) (f) D03h de valeur zero : refus plan_invalide par valider_plan(), avant tout calcul",
              motif_de(valider_plan(local({ q <- plan_p3(); q$donnees$hypotheses <- hyp_p("D03h", "zero", "tous"); q }))),
              "plan_invalide")
# rang, plusieurs contrats : CT2 au taux du tarif manquant (D03h d'un autre poste), en première
# ligne ; CT4 (GS4, assuré AS4 né le 1979-01-01, taux du tarif 0,02) hors des axes : l'arrêt
# hors_axes de CT4 l'emporte sur le refus né de CT2 (avant : refus declaration_manquante, GS2)
deux_ind <- local({
  b <- b2_base_p3(tarif = NA)
  b$contrats <- rbind(b$contrats, transform(b$contrats[1L, ], id_contrat = "CT4", id_assure = "AS4"))
  b$garanties_souscrites <- rbind(b$garanties_souscrites,
                                  transform(b$garanties_souscrites[1L, ], id_garantie_souscrite = "GS4", id_contrat = "CT4",
                                            taux_technique_tarif = 0.02))
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == "GS2", , drop = FALSE],
                                                id_garantie_souscrite = "GS4"))
  b$assures <- rbind(b$assures, transform(b$assures, id_assure = "AS4", date_naissance = D("1979-01-01")))
  b
})
verifier_egal("(4.13) rang : CT2 sans taux du tarif (D03h d'un autre poste), en première ligne, et CT4 hors des axes : arrêt hors_axes, CT4 (avant : refus declaration_manquante, GS2) ; témoin, CT4 dans les axes : refus declaration_manquante, GS2",
              list(issue_p3(risque(deux_ind, plan_p3(), declarations = list(hypotheses = d03h_autre))),
                   issue_p3(risque(within(deux_ind, assures$date_naissance <- D("1984-01-01")), plan_p3(),
                                   declarations = list(hypotheses = d03h_autre)))),
              list(list("arrete", "hors_axes", "CT4"), list("refus", "declaration_manquante", "GS2")))
# deux refus R2 concurrents : D03h du champ (a) (CT2) et D03f du champ (b) (CT3), chacun déclaré
# pour un autre poste seulement : le champ (a) passe avant le champ (b)
verifier_egal("(4.13) rang : refus R2 de D03h (champ (a), GS2) et de D03f (champ (b), CO1) : declaration_manquante sur garanties_souscrites, GS2 (champ (a) avant champ (b), inchangé)",
              tryCatch({ risque(b2_base_p3(tarif = NA, cotisation = cot_nd), plan_p3(),
                                declarations = list(hypotheses = c(d03h_autre, d03f_autre))); NULL },
                       refus_provie = function(e) list(e$motif, e$table, e$colonne, e$identifiants)),
              list("declaration_manquante", "garanties_souscrites", "taux_technique_tarif", "GS2"))
# plus petit identifiant de la cotisation en cause (§ 6.2, « Identifiant publié ») : deux
# cotisations de période non déterminée, CO2 (debut_periode manquante) avant CO1 (debut_periode
# 2024-07-01, fin_periode manquante) dans l'ordre des lignes ; colonne publiée : la borne
# manquante de la cotisation retenue
verifier_egal("(4.13) D03f d'un autre poste, deux cotisations de période non déterminée (CO2 sans début avant CO1 sans fin dans la table) : refus declaration_manquante sur cotisations, fin_periode, CO1 (avant : arrêt parametre_non_determine, CT3)",
              refus_p3(risque(within(b2_base_p3(cotisation = rbind(cot_nd, cot_nd)), {
                                cotisations$id_cotisation <- c("CO2", "CO1")
                                cotisations$debut_periode[2L] <- D("2024-07-01")
                                cotisations$fin_periode[2L] <- D(NA) }),
                              plan_p3(), declarations = list(hypotheses = d03f_autre))),
              list("declaration_manquante", "cotisations", "fin_periode", "CO1"))
# deux bornes manquantes de la cotisation retenue : colonne publiée fin_periode, borne qui fait
# naître le refus (§ 5.5, ordre d'évaluation, puce (1) ; avis d'actuary sur #108)
verifier_egal("(4.13) D03f d'un autre poste, cotisation CO1 sans début ni fin : refus declaration_manquante sur cotisations, fin_periode, CO1 (avant : arrêt parametre_non_determine, CT3)",
              refus_p3(risque(within(b2_base_p3(cotisation = cot_nd), cotisations$fin_periode <- D(NA)),
                              plan_p3(), declarations = list(hypotheses = d03f_autre))),
              list("declaration_manquante", "cotisations", "fin_periode", "CO1"))
# critère (4.14), #176 (spécification de B2, § 6.2, « Identifiant publié ») : tout identifiant
# publié par un arrêt ou un refus de P3 est le plus petit en cause (tri radix), quel que soit
# l'ordre des lignes de la base. Un test par site, en ordre direct et en ordre inverse des
# lignes ; « avant » mesuré à ca84b9e (le premier rencontré dans l'ordre des lignes) : les
# identifiants de l'ordre inverse sont CT4, GS4 et CT5.
inverser <- function(b, tables) {
  for (nom in tables) b[[nom]] <- b[[nom]][rev(seq_len(nrow(b[[nom]]))), , drop = FALSE]
  b
}
# deux contrats individuels CT2 (GS2, AS2) et CT4 (GS4, AS4), mêmes paramètres ; taux du tarif
# et date de naissance des deux assurés donnés (1979 : 45 ans à l'effet, hors des axes de 40 à 42)
deux_176 <- function(tarif, naissance) {
  b <- b2_base_p3(tarif = tarif[1L])
  b$contrats <- rbind(b$contrats, transform(b$contrats[1L, ], id_contrat = "CT4", id_assure = "AS4"))
  b$garanties_souscrites <- rbind(b$garanties_souscrites,
                                  transform(b$garanties_souscrites[1L, ], id_garantie_souscrite = "GS4", id_contrat = "CT4",
                                            taux_technique_tarif = tarif[2L]))
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == "GS2", , drop = FALSE],
                                                id_garantie_souscrite = "GS4"))
  b$assures <- rbind(b$assures, transform(b$assures, id_assure = "AS4"))
  b$assures$date_naissance <- D(naissance)
  b
}
inv_ind <- c("contrats", "garanties_souscrites")
h_176 <- deux_176(c(0.02, 0.02), c("1979-01-01", "1979-01-01"))
verifier_egal("(4.14) #176, hors_axes = refus, CT2 et CT4 lus hors des axes : arrêt hors_axes, CT2 (plus petit contrat), lignes de contrats et de garanties_souscrites en ordre direct comme en ordre inverse (avant : CT4 en ordre inverse)",
              list(issue_p3(risque(h_176, plan_p3())), issue_p3(risque(inverser(h_176, inv_ind), plan_p3()))),
              rep(list(list("arrete", "hors_axes", "CT2")), 2L))
d_176 <- deux_176(c(NA, NA), c("1984-01-01", "1984-01-01"))
verifier_egal("(4.14) #176, CT2 et CT4 sans taux du tarif (D03h pour un autre poste seulement), dans les axes : refus declaration_manquante, GS2 (plus petite garantie souscrite), ordre direct comme ordre inverse (avant : GS4 en ordre inverse)",
              list(issue_p3(risque(d_176, plan_p3(), declarations = list(hypotheses = d03h_autre))),
                   issue_p3(risque(inverser(d_176, inv_ind), plan_p3(), declarations = list(hypotheses = d03h_autre)))),
              rep(list(list("refus", "declaration_manquante", "GS2")), 2L))
# deux contrats collectifs CT3 (cotisation CO1) et CT5 (GS5, cotisation CO2), période non
# déterminée (debut_periode manquante, fin postérieure à l'arrêté ; D03f conserver)
c_176 <- local({
  b <- b2_base_p3(cotisation = rbind(cot_nd, cot_nd))
  b$contrats <- rbind(b$contrats, transform(b$contrats[b$contrats$id_contrat == "CT3", , drop = FALSE], id_contrat = "CT5"))
  b$garanties_souscrites <- rbind(b$garanties_souscrites,
                                  transform(b$garanties_souscrites[b$garanties_souscrites$id_contrat == "CT3", , drop = FALSE],
                                            id_garantie_souscrite = "GS5", id_contrat = "CT5"))
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == "GS3", , drop = FALSE],
                                                id_garantie_souscrite = "GS5"))
  b$cotisations$id_garantie_souscrite[2L] <- "GS5"
  b })
verifier_egal("(4.14) #176, champ (b), CT3 (CO1) et CT5 (CO2) de période non déterminée : arrêt parametre_non_determine, CT3 (plus petit contrat), lignes de cotisations en ordre direct comme en ordre inverse (avant : CT5 en ordre inverse)",
              list(issue_p3(risque(c_176, plan_p3(), declarations = list(exclusions = d03f_conserver))),
                   issue_p3(risque(inverser(c_176, "cotisations"), plan_p3(), declarations = list(exclusions = d03f_conserver)))),
              rep(list(list("arrete", "parametre_non_determine", "CT3")), 2L))
# T8 (spécification de B2, § 7.4, erratum v1.0.16 ; #91, source S3 du § 5.8) : T1 avec
# date_terme 2028-01-01, âges lus 40 à 43, 43 hors des axes de la table (40 à 42). Valeur en
# dur : formule fermée T1 + 100 000 x 0,98 x 0,97 x 0,03 x 1,02^(-t3), t3 = 364/365 + 2 +
# 1/366 (durées en fin de journée, exact_exact) ; mesurée le 12/11/2026 (7 473,9357625788 ;
# avant #91 : même montant, statut exact, aucune ligne).
b_t8 <- b2_base_p3()
b_t8$contrats$date_terme[1L] <- D("2028-01-01")
p_t8 <- plan_p3()
p_t8$tables$mortalite_tarif$hors_axes <- "derniere_valeur"
r_t8 <- risque(b_t8, p_t8)
s3_t8 <- r_t8$indicateurs[r_t8$indicateurs$regle == "hors_axes_derniere_valeur", , drop = FALSE]
verifier_egal("T8 (a) (#91) : hors_axes = refus : arrêt hors_axes, CT2",
              { r <- risque(b_t8, plan_p3()); list(r$cellules$statut_calcul, r$cellules$motif_arret, attr(r$cellules, "identifiant_arret")) },
              list("arrete", "hors_axes", "CT2"))
verifier_egal("T8 (b) (#91) : derniere_valeur : 7 473,9357625788 (formule fermée, t3 = 2,9999925144), jugement_expert (cellule et contrat CT2 ; avant : exact)",
              list(r_t8$cellules$montant, r_t8$cellules$statut_resultat, r_t8$contrats$statut_resultat),
              list(7473.9357625788, "jugement_expert", "jugement_expert"), tolerance = TOL)
# Écart mesuré le 14/11/2026 : -5,5e-12, soit 6 pas de 9,1e-13 (le pas des flottants voisins de 7 474) ; tolérance absolue déclarée 1e-10 (110 pas).
# zero_compense : montant moins formule fermée, deux termes d'environ 7 474
verifier_egal("T8 (b) (#91) : derniere_valeur : écart à la formule fermée, nul à la tolérance absolue déclarée 1e-10 (zéro de compensation)",
              r_t8$cellules$montant - (t1$montant + 100000 * 0.98 * 0.97 * 0.03 * 1.02^(-(364 / 365 + 2 + 1 / 366))), 0, tolerance = 1e-10)
verifier_egal("T8 (b) (#91) : une ligne hors_axes_derniere_valeur, après les lignes A132_1 : valeur_regle NA, valeur_retenue 1, depassement TRUE, detail usage=mortalite_tarif;identifiant=mortalite_fictive_b2;id_contrat=CT2;axe=age;valeurs=43",
              list(r_t8$indicateurs$regle, s3_t8$poste, s3_t8$garantie, s3_t8$valeur_regle, s3_t8$valeur_retenue, s3_t8$depassement,
                   s3_t8$detail),
              list(c("tarif_vie", "A132_1", "A132_1", "hors_axes_derniere_valeur"), P3, "deces", NA_real_, 1, TRUE,
                   "usage=mortalite_tarif;identifiant=mortalite_fictive_b2;id_contrat=CT2;axe=age;valeurs=43"))
verifier_egal("T8 (c) (#91) : témoin T1 (terme 2027-01-01) sous derniere_valeur : 4 786,6205305652, exact, aucune ligne hors_axes_derniere_valeur",
              { r <- risque(b2_base_p3(), p_t8)
                list(r$cellules$montant, r$cellules$statut_resultat, sum(r$indicateurs$regle == "hors_axes_derniere_valeur"),
                     indiv(b2_base_p3(), p_t8)$contrats$extrapole) },
              list(4786.6205305652, "exact", 0L, FALSE), tolerance = TOL)
verifier_egal("T8 (#91) : une seule règle de statut : D03h et extrapolation réunies, contrat jugement_expert, mention hypothese_D03h et ligne S3",
              { r <- risque(local({ b <- b_t8; b$garanties_souscrites$taux_technique_tarif[1L] <- NA; b }), p_t8, declarations = d03h)
                list(r$cellules$statut_resultat, r$contrats$statut_resultat, r$indicateurs$detail[1L],
                     sum(r$indicateurs$regle == "hors_axes_derniere_valeur")) },
              list("jugement_expert", "jugement_expert", "id_contrat=CT2;hypothese_D03h", 1L))
verifier_egal("population : contrat dont l'assuré a un sinistre deces survenu au plus l'arrêté : hors de P3 ; couverture échue (arrêté au terme) : hors de P3",
              { b <- b2_base_p3()
                b$sinistres <- b2_tab("sinistres", id_sinistre = "SI9", id_assure = "AS2", nature_sinistre = "deces",
                                      date_survenance = D("2024-12-01"), date_declaration = D("2024-12-05"),
                                      canal_declaration = "beneficiaire", gestionnaire = "interne", date_saisie = D("2024-12-06"))
                list(is.null(indiv(b, plan_p3())$contrats), is.null(indiv(b2_base_p3(extraction = D("2027-06-30")), plan_p3(D("2027-01-01")))$contrats)) },
              list(TRUE, TRUE))
verifier_egal("calculer_risque_en_cours() : autre poste : erreur de programmation",
              tryCatch({ ns$calculer_risque_en_cours(b2_vue(b2_base_p3(), A1), plan_p3(), tb, cat_g, "deces",
                                                     "capitaux_non_reclames"); "aucune" },
                       error = function(e) grepl("erreur interne", conditionMessage(e))), TRUE)

section("risque_en_cours : partie de ligne de contrats (erratum v1.0.5, § 6.2), témoin à la demande")

verifier_egal("partie de ligne : date_saisie_fin du contrat CT2 refusée (D02c, fin saisie après l'extraction) : P3 arrêté (D02c), postes_arretes sur la ligne contrats date_saisie_fin D02c (P3 et maintien_garantie_deces, qui lit la fin du contrat, #414)",
              { b <- b2_base_p3(); b$contrats$date_fin[1L] <- D("2024-06-30"); b$contrats$motif_fin[1L] <- "resiliation_adherent"
                b$contrats$date_saisie_fin[1L] <- D("2027-01-01")
                v <- b2_vue(b, A1)
                rt <- ns$postes_a_arreter(cat_g, v$bilan, plan_p3()$postes, ns$parties_ligne())$refus_tables
                list(ns$calculer_risque_en_cours(v, plan_p3(), tb, cat_g, "deces", P3)$cellules$motif_arret,
                     rt$postes_arretes[rt$table == "contrats" & rt$colonne %in% "date_saisie_fin" & rt$motif == "D02c"]) },
              list("D02c", "deces/maintien_garantie_deces;deces/provision_mathematique_temporaire_deces"))
verifier_egal("témoin rétrospectif calculé seulement à la demande (temoin = FALSE : NA, provision inchangée) ; temoin hors TRUE/FALSE : erreur de programmation",
              { t4f <- ns$provisions_individuelles(b2_vue(b2_base_p3("annuelle"), A1), plan_p3(), tb, FALSE)$contrats
                list(t4f$retro_avant_prime, t4f$retro_apres_prime, t4f$montant,
                     tryCatch({ ns$provisions_individuelles(b2_vue(b2_base_p3(), A1), plan_p3(), tb, NA); "aucune" },
                              error = function(e) grepl("erreur interne", conditionMessage(e)))) },
              list(NA_real_, NA_real_, 2924.6224668679, TRUE), tolerance = TOL)

verifier_egal("témoin rétrospectif : NA pour une prime unique (CTI1 de la base construite à l'arrêté 2025-01-01, avant : -1 010,1010101010), à l'effet comme après ; contrat à primes périodiques (CTI3) : recoupement de Norberg inchangé ; provisions inchangées (#80)",
              { bc <- b2_base_construite_deces_02()
                r <- ns$provisions_individuelles(b2_vue(bc, A1), plan_p3(), tb, TRUE)$contrats
                u <- r[r$id_contrat == "CTI1", ]; pe <- r[r$id_contrat == "CTI3", ]
                bu <- b2_base_p3(); effet_u <- ns$provisions_individuelles(b2_vue(bu, D("2024-01-01")), plan_p3(D("2024-01-01")), tb, TRUE)$contrats
                list(u$nature_primes, u$retro_avant_prime, u$retro_apres_prime, effet_u$retro_avant_prime, effet_u$retro_apres_prime,
                     pe$nature_primes, pe$retro_avant_prime, pe$retro_apres_prime, u$montant, pe$montant) },
              list("unique", NA_real_, NA_real_, NA_real_, NA_real_,
                   "periodique", 986.6244822033, 2924.6224668679, 4786.6205305652, 2924.6224668679), tolerance = TOL)

section("risque_en_cours : paramètre de P3 exclu pour risque_en_cours (erratum v1.0.9, critère (3.16), § 5.5), #78")

# Exclusion posée sur la vue (vue$exclu[[famille]]$parametres, D09 présomptif n'étant pas
# implémenté), lignes de `parametres` désignées par (garantie souscrite, paramètre). Valeurs
# recalculées par un chemin indépendant : T1 à l'arrêté 2025-01-01, q_41 = 0,02, q_42 = 0,03,
# 100 000 x (0,02 / 1,02 + 0,98 x 0,03 / 1,02^2) ; à l'arrêté 2025-12-31 (s = 364/365,
# répartition uniforme), même formule que l'arrêté en cours d'année ci-dessus ; T7 : 1 200 x
# 0,90 x 181 / 365.
excl_p3 <- function(base, plan, exclusions = list(), famille = "risque_en_cours") {
  v <- b2_vue(base, plan$arrete)
  for (x in exclusions) {
    v$exclu[[famille]]$parametres[which(v$retenu$parametres & base$parametres$id_garantie_souscrite == x[1L] &
                                          base$parametres$parametre == x[2L])] <- TRUE
  }
  r <- ns$calculer_risque_en_cours(v, plan, tb, cat_g, "deces", P3)
  list(r$cellules$montant, r$cellules$nombre_dossiers, r$cellules$statut_resultat, r$cellules$motif_arret,
       attr(r$cellules, "identifiant_arret"))
}
arret_p3 <- function(id = "CT2") list(NA_real_, NA_integer_, NA_character_, "parametre_non_determine", id)
calcule_p3 <- function(montant, statut = "exact") list(montant, 0L, statut, NA_character_, NULL)
v_t1 <- 100000 * (0.02 / 1.02 + 0.98 * 0.03 / 1.02^2)
GS2_CF <- c("GS2", "capital_forfaitaire")
GS2_AF <- c("GS2", "age_fin_garantie")
GS2_PP <- c("GS2", "prime_periodique")
p_dec <- plan_p3(cotisation = 0.05, methode = "prospective_prime_declaree")
verifier_egal("(3.16) arrêt parametre_non_determine (CT2) : (a) T1, capital_forfaitaire exclu ; (b) T1, age_fin_garantie exclu ; (c) T3, capital_forfaitaire exclu ; (d) T5 (prospective_prime_declaree), prime_periodique exclu",
              list(excl_p3(b2_base_p3(), plan_p3(), list(GS2_CF)), excl_p3(b2_base_p3(), plan_p3(), list(GS2_AF)),
                   excl_p3(b2_base_p3("annuelle"), plan_p3(acquisition = 0.01), list(GS2_CF)),
                   excl_p3(b2_base_p3("annuelle", prime = 2300), p_dec, list(GS2_PP))),
              rep(list(arret_p3()), 4L))
verifier_egal("(3.16) (e) base de T5 sous prospective_prime_pure, prime_periodique exclu (non lu) : 2 593,6728916013 (T3) exact ; (f) T1 avec prime_periodique 2 300 sous prospective_prime_declaree : sans exclusion 4 786,6205305652 exact, prime_periodique exclu : arrêt (CT2, quelle que soit la périodicité) ; (g) capital_forfaitaire exclu pour engagement, puis pour triangle : 4 786,6205305652 exact",
              list(excl_p3(b2_base_p3("annuelle", prime = 2300), plan_p3(acquisition = 0.01), list(GS2_PP)),
                   excl_p3(b2_base_p3(prime = 2300), p_dec), excl_p3(b2_base_p3(prime = 2300), p_dec, list(GS2_PP)),
                   excl_p3(b2_base_p3(), plan_p3(), list(GS2_CF), "engagement"),
                   excl_p3(b2_base_p3(), plan_p3(), list(GS2_CF), "triangle")),
              list(calcule_p3(2593.6728916013), calcule_p3(v_t1), arret_p3(), calcule_p3(v_t1), calcule_p3(v_t1)),
              tolerance = TOL)
t1_40 <- local({ b <- b2_base_p3(); b$parametres$valeur[b$parametres$parametre == "age_fin_garantie" &
                                                         b$parametres$id_garantie_souscrite == "GS2"] <- 40; b })
verifier_egal("(3.16) (h) age_fin_garantie 40 (atteint le 2024-01-01) : sans exclusion, hors de la population, 0 exact ; exclu : arrêt CT2 (Kleene, et non 0) ; (i) arrêté 2027-01-01 (terme), age_fin_garantie exclu : 0 exact (fin de couverture par date_terme)",
              list(excl_p3(t1_40, plan_p3()), excl_p3(t1_40, plan_p3(), list(GS2_AF)),
                   excl_p3(b2_base_p3(extraction = D("2027-06-30")), plan_p3(D("2027-01-01")), list(GS2_AF))),
              list(calcule_p3(0), arret_p3(), calcule_p3(0)))
base_j <- b2_base_p3(cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200))
p_j <- plan_p3(D("2025-12-31"), cotisation = 0.10)
s_j <- 364 / 365
p_sj <- 1 - s_j * 0.02
v_j <- 100000 * ((1 - 0.98 / p_sj) * 1.02^(-1 / 365) + (0.98 / p_sj) * 0.03 * 1.02^(-(1 / 365 + 1))) + 1200 * 0.9 * 181 / 365
verifier_egal("(3.16) (j) T1 et cotisation T7, arrêté 2025-12-31 : taux_capital et age_fin_garantie de GS3 (collectif) exclus : 3 482,0047792826 approximation_numerique, comme sans exclusion ; capital_forfaitaire de GS2 exclu : arrêt CT2 (cellule unique du poste)",
              list(excl_p3(base_j, p_j), excl_p3(base_j, p_j, list(c("GS3", "taux_capital"), c("GS3", "age_fin_garantie"))),
                   excl_p3(base_j, p_j, list(GS2_CF))),
              list(calcule_p3(v_j, "approximation_numerique"), calcule_p3(v_j, "approximation_numerique"), arret_p3()),
              tolerance = TOL)
deux_ind <- local({ b <- b2_base_p3()
  b$contrats <- b$contrats[c(1L, 1L, 2L), ]
  b$contrats$id_contrat[2L] <- "CT4"
  b$contrats$id_assure[2L] <- "AS4"
  b$garanties_souscrites <- b$garanties_souscrites[c(1L, 1L, 2L), ]
  b$garanties_souscrites$id_garantie_souscrite[2L] <- "GS4"
  b$garanties_souscrites$id_contrat[2L] <- "CT4"
  b$parametres <- rbind(b$parametres[1:2, ], transform(b$parametres[1:2, ], id_garantie_souscrite = "GS4"), b$parametres[3:4, ])
  b$assures <- rbind(b$assures, transform(b$assures, id_assure = "AS4"))
  b })
verifier_egal("(3.16) (k) deux contrats individuels identiques (CT2 / GS2, CT4 / GS4) : sans exclusion 9 573,2410611304 (2 x T1) exact ; capital_forfaitaire de GS4 exclu : arrêt CT4 ; de GS2 et GS4 : arrêt CT2 (plus petit identifiant en cause)",
              list(excl_p3(deux_ind, plan_p3()), excl_p3(deux_ind, plan_p3(), list(c("GS4", "capital_forfaitaire"))),
                   excl_p3(deux_ind, plan_p3(), list(GS2_CF, c("GS4", "capital_forfaitaire")))),
              list(calcule_p3(2 * v_t1), arret_p3("CT4"), arret_p3()), tolerance = TOL)
# identifiant en cause indépendant de l'ordre des lignes (audit de #72, m2) : garanties souscrites
# et contrats en ordre inverse (GS4 avant GS2) ; avant la correction, arrêt CT4 (premier rencontré)
deux_inv <- within(deux_ind, { garanties_souscrites <- garanties_souscrites[3:1, ]; contrats <- contrats[3:1, ] })
verifier_egal("(3.16) (l) base de (k), lignes de contrats et de garanties_souscrites en ordre inverse, capital_forfaitaire de GS2 et GS4 exclu : arrêt CT2, comme dans l'ordre direct (plus petit identifiant, tri radix)",
              excl_p3(deux_inv, plan_p3(), list(GS2_CF, c("GS4", "capital_forfaitaire"))), arret_p3())

section("risque_en_cours : assuré et sinistres exclus pour risque_en_cours (erratum v1.0.10, critère (3.18), § 5.5), #82")

# Exclusions posées sur la vue (vue$exclu[[famille]]$assures, vue$exclu[[famille]]$sinistres),
# base de P3 (contrat T1 CT2 / GS2, assuré AS2), arrêté 2025-01-01 sauf mention ; sinistre
# ajouté SI2 de AS2, survenu le 2024-07-01, déclaré le 2024-09-01, saisi le 2024-09-02. Lecture
# de Kleene stricte (Q-82, tranchée le 11/11/2026) : une ligne exclue est inconnue (date de
# naissance ; nature et date du sinistre), le contrat ne sort de la population que par une
# condition connue. Valeur T1 recalculée (v_t1, ci-dessus).
avec_si2 <- function(base, nature = "deces", copie = FALSE) {
  s <- b2_tab("sinistres", id_sinistre = "SI2", id_assure = "AS2", nature_sinistre = nature, date_survenance = D("2024-07-01"),
              date_declaration = D("2024-09-01"), canal_declaration = "beneficiaire", gestionnaire = "interne",
              date_saisie = D("2024-09-02"))
  if (copie) s <- rbind(s, transform(s, id_sinistre = "SI2B", date_saisie = D("2024-09-03")))
  base$sinistres <- s
  base
}
excl_ligne <- function(base, plan = plan_p3(), table = NULL, lignes = integer(0), famille = "risque_en_cours") {
  v <- b2_vue(base, plan$arrete)
  if (!is.null(table)) v$exclu[[famille]][[table]][lignes] <- TRUE
  r <- ns$calculer_risque_en_cours(v, plan, tb, cat_g, "deces", P3)
  list(r$cellules$montant, r$cellules$nombre_dossiers, r$cellules$statut_resultat, r$cellules$motif_arret,
       attr(r$cellules, "identifiant_arret"))
}
p_27 <- plan_p3(D("2027-01-01"))
b_27 <- b2_base_p3(extraction = D("2027-06-30"))
verifier_egal("(3.18) assures : (a) AS2 exclu pour risque_en_cours : arrêt parametre_non_determine (CT2) ; (b) exclu pour engagement : 4 786,6205305652 exact",
              (o_318a <- list(excl_ligne(b2_base_p3(), table = "assures", lignes = 1L),
                              excl_ligne(b2_base_p3(), table = "assures", lignes = 1L, famille = "engagement"),
                              excl_ligne(b_27, p_27, "assures", 1L)))[1:2], list(arret_p3(), calcule_p3(v_t1)), tolerance = TOL)
verifier_egal("(3.18) assures : (c) arrêté 2027-01-01, AS2 exclu : 0 exact (fin de couverture par date_terme)",
              o_318a[3L], list(calcule_p3(0)))
verifier_egal("(3.18) sinistres : (d) SI2 deces retenu : 0 exact (témoin) ; (e) SI2 deces exclu pour risque_en_cours : arrêt (CT2) ; (f) exclu pour engagement : 0 exact ; (g) SI2 et copie SI2B, SI2B seul exclu : 0 exact (sinistre connu) ; (h) arrêté 2027-01-01, SI2 exclu : 0 exact",
              list(excl_ligne(avec_si2(b2_base_p3())), excl_ligne(avec_si2(b2_base_p3()), table = "sinistres", lignes = 1L),
                   excl_ligne(avec_si2(b2_base_p3()), table = "sinistres", lignes = 1L, famille = "engagement"),
                   excl_ligne(avec_si2(b2_base_p3(), copie = TRUE), table = "sinistres", lignes = 2L),
                   excl_ligne(avec_si2(b_27), p_27, "sinistres", 1L)),
              list(calcule_p3(0), arret_p3(), calcule_p3(0), calcule_p3(0), calcule_p3(0)))
verifier_egal("(3.18) (i) SI2 arret_travail retenu : 4 786,6205305652 exact ; exclu pour risque_en_cours : arrêt (CT2, nature inconnue)",
              list(excl_ligne(avec_si2(b2_base_p3(), "arret_travail")),
                   excl_ligne(avec_si2(b2_base_p3(), "arret_travail"), table = "sinistres", lignes = 1L)),
              list(calcule_p3(v_t1), arret_p3()), tolerance = TOL)

section("risque_en_cours : statut sous une hypothèse de la vue, contrat individuel de P3 (critère (4.7) (f) et (g), § 5.8, S2), #87")

# T1 (CT2 / GS2, assuré AS2) et sinistre deces SI2 de AS2 (survenance 2024-07-01, déclaration
# 2024-09-01) à date_saisie manquante (D03g H, deux référentiels, poste tous) ; arrêté
# 2025-01-01 ; segmentation `contrat`. (f) délai 0 (visibilité 2024-09-01 <= A) : contrat sorti
# de la population par le sinistre, restitué à 0, jugement_expert ; (g) délai 400 (visibilité
# 2025-10-06 > A) : sinistre invisible, rattaché à AS2 par cles_lignes_hypothese(), contrat
# dans la population, T1 4 786,6205305652, jugement_expert. Témoin : sinistre saisi
# (avec_si2()), 0 exact (critère (3.18) (d)). Valeurs : b87/temoins.R.
tid <- stats::setNames(unname(tb), vapply(tb, function(t) t$identifiant, ""))
plan_87p3 <- function(delai) {
  q <- plan_p3()
  q$donnees$seuils <- list(d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
                           d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110),
                           d03g_delai_jours = list(sinistres = delai))
  q$donnees$hypotheses <- lapply(ns$REFERENTIELS, function(r) list(motif = "D03g", referentiel = r, poste = "tous",
                                                                     valeur = "regle"))
  q$perimetre$segmentations <- list(ct = list(regle = "contrat", segment_non_determine = "non_determine"))
  q
}
b_87p3 <- avec_si2(b2_base_p3())
b_87p3$sinistres$date_saisie <- as.Date(NA)
p3_87 <- function(r) {
  q <- r$provisions[r$provisions$poste == P3, , drop = FALSE]
  q <- q[order(q$segmentation, q$segment, method = "radix"), , drop = FALSE]
  list(q$segmentation, q$segment, q$montant, q$statut_resultat)
}
verifier_egal("(4.7) (f) sinistre deces de AS2 rendu visible par D03g (délai 0) : cellule du segment CT2 à 0, jugement_expert ; cellule ensemble de P3 0, jugement_expert (avant : CT2 absent, P3 0 exact)",
              p3_87(calculer_provisions(b_87p3, plan_87p3(0), tid)),
              list(c("ct", "ensemble"), c("CT2", "ensemble"), c(0, 0), c("jugement_expert", "jugement_expert")))
verifier_egal("(4.7) (g) même contrat, sinistre rendu invisible à A (délai 400) : contrat dans la population, 4 786,6205305652, jugement_expert (segment CT2 et ensemble)",
              p3_87(calculer_provisions(b_87p3, plan_87p3(400), tid)),
              list(c("ct", "ensemble"), c("CT2", "ensemble"), rep(v_t1, 2L), c("jugement_expert", "jugement_expert")),
              tolerance = TOL)
verifier_egal("(4.7) (f) témoin : sinistre saisi le 2024-09-02 (sans D03g), même plan : CT2 absent, P3 0 exact",
              { q <- plan_87p3(0)
                q$donnees$hypotheses <- list()
                q$donnees$seuils$d03g_delai_jours <- NULL
                p3_87(calculer_provisions(avec_si2(b2_base_p3()), q, tid)) },
              list("ensemble", "ensemble", 0, "exact"))
verifier_egal("(4.7) (f) R2 : contrat sorti restitué (délai 0), restitution des échéanciers `tous` : deux lignes CT2, capital_unique et frais, flux 0, valeur actuelle 0, datées de A + 1 (2025-01-02), probabilité 1, état actif",
              { q <- plan_87p3(0)
                q$restitution$echeanciers <- "tous"
                e <- calculer_provisions(b_87p3, q, tid)$echeanciers
                e <- e[e$poste == P3 & e$cle == "CT2", , drop = FALSE]
                list(e$type_flux, e$flux, e$valeur_actuelle, e$date, e$probabilite, e$etat) },
              list(c("capital_unique", "frais"), c(0, 0), c(0, 0), D(rep("2025-01-02", 2L)), c(1, 1), c("actif", "actif")))
# (n) contre-témoin (erratum v1.0.18) : SI2 deces saisi (il sort CT2), seul SI3 arret_travail de
# AS2 (survenance 2024-03-01) à date_saisie manquante sous D03g (délai 0, visible) : ne décide
# pas de la sortie, pas d'unité
b_87n <- avec_si2(b2_base_p3())
b_87n$sinistres <- rbind(b_87n$sinistres, transform(b_87n$sinistres, id_sinistre = "SI3", nature_sinistre = "arret_travail",
                                                    date_survenance = D("2024-03-01"), date_declaration = D("2024-04-01"),
                                                    date_saisie = as.Date(NA)))
verifier_egal("(4.7) (n) contre-témoin : contrat sorti par un sinistre deces saisi, seul un sinistre arret_travail du même assuré sous D03g : CT2 absent, P3 0 exact (avant : segment CT2 à 0, jugement_expert)",
              p3_87(calculer_provisions(b_87n, plan_87p3(0), tid)),
              list("ensemble", "ensemble", 0, "exact"))
# (q), (r) contre-témoins (erratum v1.0.18, réserve R4) : CT2 sorti par SI2 deces saisi le
# 2024-09-02 ; (q) seule la partie de fin du contrat sous D03g (date_fin 2025-06-30 > A,
# date_saisie_fin manquante) ; (r) seul un sinistre SI3 deces de AS2 (déclaration 2024-11-01)
# sous D03g, rendu invisible (délai 400) : ni l'une ni l'autre ne décide de la sortie
b_87q <- avec_si2(b2_base_p3())
b_87q$contrats$date_fin[b_87q$contrats$id_contrat == "CT2"] <- D("2025-06-30")
b_87q$contrats$motif_fin[b_87q$contrats$id_contrat == "CT2"] <- "resiliation_adherent"
plan_87ct <- function(delai) {
  q <- plan_87p3(0)
  q$donnees$seuils$d03g_delai_jours <- list(contrats = delai)
  q
}
b_87r <- avec_si2(b2_base_p3())
b_87r$sinistres <- rbind(b_87r$sinistres, transform(b_87r$sinistres, id_sinistre = "SI3", date_survenance = D("2024-10-01"),
                                                    date_declaration = D("2024-11-01"), date_saisie = as.Date(NA)))
verifier_egal("(4.7) (q) et (r) contre-témoins : CT2 sorti par un sinistre deces saisi ; (q) date_saisie_fin sous D03g d'une date_fin postérieure à A ; (r) seul un sinistre de l'assuré caché sous D03g (délai 400) : CT2 absent, P3 0 exact dans les deux cas",
              list(p3_87(calculer_provisions(b_87q, plan_87ct(0), tid)),
                   p3_87(calculer_provisions(b_87r, plan_87p3(400), tid))),
              rep(list(list("ensemble", "ensemble", 0, "exact")), 2L))
# (s) E18-2 : T1 sans sinistre, date_fin de CT2 au 2024-10-31, date_saisie_fin manquante sous
# D03g ; délai 0 (visibilité 2024-10-31 <= A) : contrat sorti par sa fin de couverture,
# restitué à 0, jugement_expert, deux lignes de flux 0 ; délai 400 (2025-12-05 > A) : fin
# inconnue à A, contrat dans la population, T1 4 786,6205305652, jugement_expert
b_87s <- b2_base_p3()
b_87s$contrats$date_fin[b_87s$contrats$id_contrat == "CT2"] <- D("2024-10-31")
b_87s$contrats$motif_fin[b_87s$contrats$id_contrat == "CT2"] <- "resiliation_adherent"
verifier_egal("(4.7) (s) contrat sorti par sa date_fin rendue visible par D03g (délai 0) : segment CT2 à 0 exact, jugement_expert, deux lignes d'échéancier de flux 0",
              (o_87s <- { q0 <- plan_87ct(0)
                          q0$restitution$echeanciers <- "tous"
                          r0 <- calculer_provisions(b_87s, q0, tid)
                          e <- r0$echeanciers[r0$echeanciers$poste == P3 & r0$echeanciers$cle == "CT2", , drop = FALSE]
                          list(p3_87(r0), list(e$type_flux, e$flux), p3_87(calculer_provisions(b_87s, plan_87ct(400), tid))) })[1:2],
              list(list(c("ct", "ensemble"), c("CT2", "ensemble"), c(0, 0), c("jugement_expert", "jugement_expert")),
                   list(c("capital_unique", "frais"), c(0, 0))))
verifier_egal("(4.7) (s) délai 400 : 4 786,6205305652, jugement_expert",
              o_87s[[3L]], list(c("ct", "ensemble"), c("CT2", "ensemble"), rep(v_t1, 2L), c("jugement_expert", "jugement_expert")),
              tolerance = TOL)
# (t) contre-témoins (erratum v1.0.19, réserve R6) : voie de sortie observée. (t1) date_fin de
# CT2 au 2024-10-31 sous D03g, visible (délai 0), et SI2 deces saisi ; (t2) sans date_fin, SI2
# deces saisi et SI3 deces (survenance 2024-08-01) sous D03g, visible : la sortie est établie
# par le sinistre saisi, pas de restitution
b_87t1 <- avec_si2(b_87s)
b_87t2 <- avec_si2(b2_base_p3())
b_87t2$sinistres <- rbind(b_87t2$sinistres, transform(b_87t2$sinistres, id_sinistre = "SI3", date_survenance = D("2024-08-01"),
                                                      date_declaration = D("2024-10-02"), date_saisie = as.Date(NA)))
verifier_egal("(4.7) (t) contre-témoins : date_fin au plus A sous D03g visible et sinistre deces saisi ; deux sinistres deces, l'un saisi, l'autre sous D03g visible : CT2 absent, P3 0 exact dans les deux cas (avant : segment CT2 à 0, jugement_expert)",
              list(p3_87(calculer_provisions(b_87t1, plan_87ct(0), tid)),
                   p3_87(calculer_provisions(b_87t2, plan_87p3(0), tid))),
              rep(list(list("ensemble", "ensemble", 0, "exact")), 2L))
# (v) détection S2 du champ collectif (provisions_collectives()), ligne de contrats sous D03g H
# sur date_saisie_fin (partie de fin du contrat, non lue par le champ : la ligne ne décide pas de
# la sortie du contrat). Arrêté 2025-12-31 ; cotisation 1 200 du 2025-07-01 au 2026-06-30.
# (i) contre-témoin : CT3 vivant (date_fin 2026-06-30 > A, date_saisie_fin manquante), chargement
# 0,10 : montant de T7 (535,5616438356), statut jugement_expert (attribut `hypothese`), cellule
# ensemble de P3 (T1 de CT2 + collectif) en jugement_expert ; (iii) témoin date_saisie_fin
# renseignée (2025-06-01) : aucune hypothèse, approximation_numerique du collectif. (ii) CT5
# collectif résilié le 2021-12-31, seule cotisation en 2021, date_saisie_fin manquante, délai 0
# puis 2000, avec puis sans cotisation de CT5 (chargement 0) : CT5 non restitué (ni unité à 0,
# ni segment), cellule ensemble de P3 en approximation_numerique (avant : segment CT5 à 0,
# cellule en jugement_expert, montants inchangés).
plan_87co <- function() {
  q <- plan_p3(A7, cotisation = 0.10)
  q$donnees <- plan_87ct(0)$donnees
  q
}
b_87u <- b2_base_p3(cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200))
b_87u$contrats$date_fin[b_87u$contrats$id_contrat == "CT3"] <- D("2026-06-30")
b_87u$contrats$motif_fin[b_87u$contrats$id_contrat == "CT3"] <- "resiliation_adherent"
b_87u$contrats$date_saisie_fin[b_87u$contrats$id_contrat == "CT3"] <- as.Date(NA)
b_87ut <- b_87u
b_87ut$contrats$date_saisie_fin[b_87ut$contrats$id_contrat == "CT3"] <- D("2025-06-01")
pc_87u <- function(b) {
  q <- plan_87co()
  cp <- ns$canoniser_plan(q)
  r <- ns$provisions_collectives(ns$vue_a_date(b, cp$arrete, cp$donnees, cp$conventions), q)
  list(r$id_contrat, r$montant, attr(r, "hypothese"))
}
verifier_egal("(4.7) (v) provisions_collectives(), CT3 vivant sous D03g sur contrats.date_saisie_fin : CT3 535,5616438356, sous hypothèse (CT3) ; témoin date_saisie_fin renseignée : CT3 535,5616438356, aucune hypothèse",
              lapply(list(b_87u, b_87ut), pc_87u),
              list(list("CT3", 535.5616438356, "CT3"), list("CT3", 535.5616438356, character(0))),
              tolerance = TOL)
p3_87u <- function(b, q = plan_87co()) {
  q <- calculer_provisions(b, q, tid)$provisions
  q <- q[q$poste == P3, , drop = FALSE]
  q <- q[order(q$segmentation, q$segment, method = "radix"), , drop = FALSE]
  list(q$segmentation, q$segment, q$montant, q$statut_resultat)
}
verifier_egal("(4.7) (v) bout en bout, cellule ensemble de P3 (T1 de CT2 2 946,4431354470 + collectif) : CT3 vivant sous D03g : 3 482,0047792826, jugement_expert ; témoin : 3 482,0047792826, approximation_numerique",
              lapply(list(b_87u, b_87ut), function(b) { r <- p3_87u(b); lapply(r, function(x) x[length(x)]) }),
              list(list("ensemble", "ensemble", 3482.0047792826, "jugement_expert"),
                   list("ensemble", "ensemble", 3482.0047792826, "approximation_numerique")),
              tolerance = TOL)
b_87v <- b2_base_p3(cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200))
b_87v$contrats <- rbind(b_87v$contrats, transform(b_87v$contrats[2L, ], id_contrat = "CT5", date_effet = D("2018-01-01"),
                                                  date_debut_gestion = D("2018-01-01"), date_fin = D("2021-12-31"),
                                                  motif_fin = "resiliation_adherent", date_saisie_fin = as.Date(NA)))
b_87v$garanties_souscrites <- rbind(b_87v$garanties_souscrites, transform(b_87v$garanties_souscrites[2L, ],
                                                                          id_garantie_souscrite = "GS5", id_contrat = "CT5",
                                                                          date_effet = D("2018-01-01")))
b_87v1 <- b_87v
b_87v1$cotisations <- rbind(b_87v$cotisations, transform(b_87v$cotisations[1L, ], id_cotisation = "CO9",
                                                         id_garantie_souscrite = "GS5", debut_periode = D("2021-01-01"),
                                                         fin_periode = D("2021-12-31"), date_mouvement = D("2021-01-01"),
                                                         montant = 900))
plan_87v <- function(delai) {
  q <- plan_p3(A7)
  q$donnees <- plan_87ct(delai)$donnees
  q$perimetre$segmentations <- list(ct = list(regle = "contrat", segment_non_determine = "non_determine"))
  q
}
verifier_egal("(4.7) (v) CT5 résilié (2021-12-31) sous D03g sur date_saisie_fin, délai 0 puis 2000, avec puis sans cotisation 2021 : CT5 non restitué (segments CT2, CT3 et ensemble), CT3 595,0684931507, cellule ensemble 3 541,5116285977 en approximation_numerique (avant : segment CT5 à 0, jugement_expert)",
              list(p3_87u(b_87v1, plan_87v(0)), p3_87u(b_87v1, plan_87v(2000)),
                   p3_87u(b_87v, plan_87v(0)), p3_87u(b_87v, plan_87v(2000))),
              rep(list(list(c("ct", "ct", "ensemble"), c("CT2", "CT3", "ensemble"),
                            c(2946.4431354470, 595.0684931507, 3541.5116285977),
                            c("exact", "approximation_numerique", "approximation_numerique"))), 4L),
              tolerance = TOL)

section("clé manquante ou vide dans la population de P3 (#154 ; spécification donnees v1.8, § 2.2, B.4, « Sites résiduels »)")
# Appels internes sur une vue mutée (ctx$base) : une clé manquante ou vide refuse sa table en
# portée table, les postes sont arrêtés avant l'appel (sonde de #154). Chaque état pour "" et le
# témoin NA (C123-8), contre un témoin à clés renseignées.
vue154 <- function(b, q) {
  cp <- ns$canoniser_plan(q)
  ns$vue_a_date(b, cp$arrete, cp$donnees, cp$conventions)
}
cles154 <- list(vide = "", manquante = NA_character_)
# (a) sortis (P3 individuel, sinistre_obs) : base de (4.7) (t1), CT2 sorti par sa date_fin au plus
# A sous D03g (délai 0) et SI2 deces saisi ; l'assuré de CT2 et celui de SI2 de clé `cle` : SI2
# ne s'apparie pas à l'assuré, la sortie n'est pas observée par le sinistre, CT2 restitué
# (sortis) ; témoin renseigné (AS2) : sortie observée, aucun contrat restitué
sortis154 <- function(cle) {
  v <- vue154(b_87t1, plan_87ct(0))
  if (!is.null(cle)) {
    v$ctx$base$contrats$id_assure[v$ctx$base$contrats$id_contrat == "CT2"] <- cle
    v$ctx$base$sinistres$id_assure[v$ctx$base$sinistres$id_sinistre == "SI2"] <- cle
  }
  ns$provisions_individuelles(v, plan_87ct(0), tb, FALSE)$sortis
}
for (k in names(cles154)) {
  verifier_egal(paste0("#154 provisions_individuelles(), sortis : assuré de CT2 et de SI2 de clé ", k,
                       " : sortie par le sinistre non observée, CT2 restitué ; témoin renseigné : aucun"),
                list(sortis154(cles154[[k]]), sortis154(NULL)), list("CT2", character(0)))
}
# (b) champ collectif (provisions_collectives()), base de T7 à A7 : CT3 et GS3.id_contrat de clé
# `cle` : le contrat n'est apparié à aucune garantie souscrite (site `ct`), aucun contrat du
# champ ; témoin renseigné : CT3
col154 <- function(cle) {
  q <- plan_p3(A7)
  v <- vue154(b2_base_p3(cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200)), q)
  if (!is.null(cle)) {
    v$ctx$base$contrats$id_contrat[v$ctx$base$contrats$id_contrat %in% "CT3"] <- cle
    v$ctx$base$garanties_souscrites$id_contrat[v$ctx$base$garanties_souscrites$id_contrat %in% "CT3"] <- cle
  }
  r <- ns$provisions_collectives(v, q)
  list(r$id_contrat, attr(r, "arret"))
}
for (k in names(cles154)) {
  verifier_egal(paste0("#154 provisions_collectives(), CT3 et GS3.id_contrat de clé ", k,
                       " : aucun contrat du champ ; témoin renseigné : CT3"),
                list(col154(cles154[[k]]), col154(NULL)), list(list(character(0), NA_character_), list("CT3", NA_character_)))
}
# (c) identifiant de garantie souscrite manquant ou vide (provisions_collectives(), filtre
# cle_renseignee() sur garanties_souscrites.id_garantie_souscrite, seul site qui ne change ni la
# liste des contrats ni les montants) : base b_87u (CT3 collectif, sa ligne de contrats sous
# D03g) à laquelle s'ajoute CT4 (GS4, une cotisation, date_saisie_fin renseignée) ; GS3 et ses
# cotisations de clé `cle` dans la vue. GS3 n'est d'aucune population, ses cotisations ne
# s'apparient à rien : CT4 seul au champ, et CT3, qui n'a plus de garantie souscrite retenue, ne
# figure pas dans l'attribut `hypothese` ; sans le filtre, GS3 reste dans `gs` et CT3 y figure.
# Témoin renseigné : CT3 et CT4 au champ, hypothèse D03g sur CT3 seul (CT4 a sa date de saisie)
gs154 <- function(cle) {
  b <- b_87u
  b$contrats <- rbind(b$contrats, transform(b$contrats[b$contrats$id_contrat == "CT3", ], id_contrat = "CT4",
                                            date_fin = as.Date(NA), motif_fin = NA, date_saisie_fin = D("2025-06-01")))
  b$garanties_souscrites <- rbind(b$garanties_souscrites,
                                  transform(b$garanties_souscrites[b$garanties_souscrites$id_contrat == "CT3", ],
                                            id_garantie_souscrite = "GS4", id_contrat = "CT4"))
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == "GS3", ],
                                                id_garantie_souscrite = "GS4"))
  b$cotisations <- rbind(b$cotisations, transform(b$cotisations, id_cotisation = "CO9", id_garantie_souscrite = "GS4"))
  q <- plan_87co()
  v <- vue154(b, q)
  if (!is.null(cle)) {
    v$ctx$base$garanties_souscrites$id_garantie_souscrite[v$ctx$base$garanties_souscrites$id_garantie_souscrite %in% "GS3"] <- cle
    v$ctx$base$cotisations$id_garantie_souscrite[v$ctx$base$cotisations$id_garantie_souscrite %in% "GS3"] <- cle
  }
  r <- ns$provisions_collectives(v, q)
  list(r$id_contrat, attr(r, "hypothese"))
}
for (k in names(cles154)) {
  verifier_egal(paste0("#154 provisions_collectives(), GS3 et ses cotisations de clé ", k,
                       " : CT4 seul au champ, hypothèse vide (CT3 hors de l'attribut)"),
                list(gs154(cles154[[k]]), gs154(NULL)), list(list("CT4", character(0)), list(c("CT3", "CT4"), "CT3")))
}

section("risque_en_cours : arrêt par unité sur un refus de valeur de portée ligne (#72 ; spécification donnees v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6, § 11.5)")

# Unités de P3 : contrats d'une garantie souscrite deces (sur-ensemble des deux champs) ; lignes
# lues du § 5.8 : contrats, et assures et sinistres de l'assuré (individuel), cotisations des
# garanties deces (collectif) ; nature refusée : les deux. P3 n'est arrêté que si une ligne
# refusée est lue pour un contrat (avant #72 : dès qu'il lit la colonne). Base : CT2 individuel
# (AS2), CT3 collectif (cotisation CO1 de 1 200), primes annuelles ; témoin calculé.
c72 <- function(r) list(r$cellules$montant, r$cellules$motif_arret, attr(r$cellules, "identifiant_arret"),
                        attr(r$cellules, "refus_ligne"))
p3_72 <- b2_plan(tb)
b3_72 <- b2_base_p3(periodicite = "annuelle", prime = 500,
                    cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200))
t3_72 <- c72(risque(b3_72, p3_72))
as9_72 <- within(b3_72, assures <- rbind(assures, transform(assures, id_assure = "AS9", date_naissance = D("1800-01-01"))))
verifier_egal("#72 : P3 témoin 1 603,72713169517 ; naissance de AS2 (assuré de CT2) hors bornes (D02c) : arrêté (D02c, CT2) ; cotisation CO1 de CT3 négative (D09) : arrêté (D09, CT3) ; nature de CT2 refusée : arrêté (hors_domaine, CT2) ; naissance hors bornes de AS9, assuré d'aucun contrat : calculé, égal au témoin",
              list(t3_72[[1L]], c72(risque(within(b3_72, assures$date_naissance[1L] <- D("1800-01-01")), p3_72)),
                   c72(risque(within(b3_72, cotisations$montant[1L] <- -1200), p3_72)),
                   c72(risque(within(b3_72, contrats$nature_contrat[1L] <- "zzz"), p3_72))[2:3],
                   c72(risque(as9_72, p3_72)), b2_vue(as9_72, p3_72$arrete)$bilan$refus_tables$portee),
              list(1603.72713169517, list(NA_real_, "D02c", "CT2", 1L), list(NA_real_, "D09", "CT3", 1L),
                   list("hors_domaine", "CT2"), t3_72, "ligne"), tolerance = TOL)
# nature de CT2 refusée et naissance de son assuré AS2 hors bornes : CT2 est une unité possible
# des deux champs, les lignes de contrats et de assures sont lues : les deux lignes de
# refus_tables arrêtent P3 (contrats, puis assures, ordre du bilan)
verifier_egal("#72 : nature de CT2 refusée et naissance de AS2 hors bornes : P3 arrêté (hors_domaine, CT2), lignes 1 (contrats.nature_contrat) et 2 (assures.date_naissance) en cause",
              c72(risque(within(b3_72, { contrats$nature_contrat[1L] <- "zzz"; assures$date_naissance[1L] <- D("1800-01-01") }), p3_72)),
              list(NA_real_, "hors_domaine", "CT2", 1:2))
# ligne refusée exclue pour la famille : CO1 sans début de période (D03f), exclue pour
# risque_en_cours, au montant négatif (D09) : la ligne n'est pas lue (§ 5.3), P3 calculé, égal
# à sa valeur quand le montant de CO1 est positif (1 008,65863854448)
ex72 <- list(exclusions = data.frame(motif = "D03f", famille = ns$FAMILLES_CALCUL,
                                     action = ifelse(ns$FAMILLES_CALCUL == "risque_en_cours", "exclure", "conserver"),
                                     stringsAsFactors = FALSE))
b3x_72 <- within(b3_72, cotisations$debut_periode[1L] <- NA)
verifier_egal("#72 : cotisation CO1 de montant refusé (D09), exclue pour risque_en_cours (D03f) : non lue, P3 calculé (1 008,65863854448, comme au montant positif)",
              list(c72(risque(within(b3x_72, cotisations$montant[1L] <- -1200), p3_72, declarations = ex72)),
                   c72(risque(b3x_72, p3_72, declarations = ex72))[[1L]]),
              list(list(1008.65863854448, NA_character_, NULL, NULL), 1008.65863854448), tolerance = TOL)
# identifiant en cause de l'arrêt par unité indépendant de l'ordre des lignes (audit de #72, m2 ;
# arret_refus_ligne(), plus petit identifiant, tri radix) : nature de CT2 et de CT3 refusée, lignes
# de contrats dans l'ordre direct puis inverse ; avant la correction, CT2 puis CT3
nat72 <- within(b3_72, contrats$nature_contrat <- "zzz")
verifier_egal("#72 : nature de CT2 et de CT3 refusée : arrêt (hors_domaine, CT2), lignes de contrats dans l'ordre direct comme en ordre inverse",
              list(c72(risque(nat72, p3_72))[2:3], c72(risque(within(nat72, contrats <- contrats[2:1, ]), p3_72))[2:3]),
              list(list("hors_domaine", "CT2"), list("hors_domaine", "CT2")))
# cotisations lues par P3 (liste du § 5.8 désignée par l'erratum du projet de dictionnaire 1.6,
# § 11.5 ; avis d'actuary sur #72, R1) : natures emission, annulation, regularisation, cotisation de
# fin_periode connue au plus A (2025-12-31) retirée ; une nature refusée est inconnue, donc admise
# (lecture de Kleene). Cotisation CO9 ajoutée à GS3 (CT3 collectif), sans montant (manquant_obligatoire,
# portée ligne) ou de nature hors domaine (hors_domaine). Avant la correction : les quatre cas arrêtés.
co9_72 <- function(nature, debut, fin, mt, mouvement = debut) {
  within(b3_72, cotisations <- rbind(cotisations, transform(cotisations, id_cotisation = "CO9", nature_mouvement = nature,
                                                           debut_periode = D(debut), fin_periode = D(fin),
                                                           date_mouvement = D(mouvement), montant = mt)))
}
verifier_egal("#72 : CO9 sans montant (manquant_obligatoire) : encaissement 2021 (nature non lue) et emission 2021 (fin_periode au plus A) : P3 calculé, égal au témoin ; emission 2025-07-01 / 2026-06-30 (lue) : arrêté (manquant_obligatoire, CT3)",
              list(c72(risque(co9_72("encaissement", "2021-01-01", "2021-12-31", NA_real_), p3_72)),
                   c72(risque(co9_72("emission", "2021-01-01", "2021-12-31", NA_real_), p3_72)),
                   c72(risque(co9_72("emission", "2025-07-01", "2026-06-30", NA_real_), p3_72))),
              list(t3_72, t3_72, list(NA_real_, "manquant_obligatoire", "CT3", 1L)), tolerance = TOL)
verifier_egal("#72 : CO9 de nature refusée (hors_domaine), montant 100 : période 2025-07-01 / 2026-06-30, nature inconnue, admise : arrêté (hors_domaine, CT3) ; période 2021 (fin_periode au plus A) : retirée, P3 calculé, égal au témoin ; emission du 2021-01-01 de période 1800-01-01 / 1800-12-31 (bornes hors bornes, D02c) : fin_periode refusée, inconnue, admise : arrêté (D02c, CT3, lignes debut_periode et fin_periode)",
              list(c72(risque(co9_72("zzz", "2025-07-01", "2026-06-30", 100), p3_72)),
                   c72(risque(co9_72("zzz", "2021-01-01", "2021-12-31", 100), p3_72)),
                   c72(risque(co9_72("emission", "1800-01-01", "1800-12-31", 100, "2021-01-01"), p3_72))),
              list(list(NA_real_, "hors_domaine", "CT3", 1L), t3_72, list(NA_real_, "D02c", "CT3", 1:2)), tolerance = TOL)

section("risque_en_cours : population et lignes lues par unité de P3 (#174, commit 1/2, résultats identiques)")
# (1) population de P3 (.population_p3(), fonction à trois valeurs) : CT2 individuel, CT3
# collectif ; arrêté A1 (2025-01-01) : CT2 sans sortie, critères connus, CT3 de cotisation admise
# (fin 2025-06-30 > A1) : appartenance TRUE, TRUE ; nature de CT3 refusée (hors_domaine) : champ
# non déterminé (NA), appartenance NA. Avant 2/2 (9847b90) : aucun filtre évalué, appartenance NA,
# NA (sur-ensemble de #72) ; changement validé par actuary (V2 (ii), #174 (2/2))
pop_174 <- function(b) { v <- b2_vue(b, A1); ns$.population_p3(v, ns$.gs_deces_p3(v), plan_p3())[c("id_contrat", "individuel", "appartenance", "id_garantie_souscrite", "unite_gs")] }
b3_174 <- b2_base_p3(cotisation = data.frame(debut = D("2024-07-01"), fin = D("2025-06-30"), montant = 1200))
verifier_egal("#174 (1/2, attendu de 2/2) .population_p3() : CT2 individuel, CT3 collectif, appartenance TRUE, TRUE ; nature de CT3 refusée : individuel NA, appartenance TRUE, NA",
              list(pop_174(b3_174), pop_174(within(b3_174, contrats$nature_contrat[2L] <- "zzz"))[c("individuel", "appartenance")]),
              list(list(id_contrat = c("CT2", "CT3"), individuel = c(TRUE, FALSE), appartenance = c(TRUE, TRUE),
                        id_garantie_souscrite = c("GS2", "GS3"), unite_gs = 1:2),
                   list(individuel = c(TRUE, NA), appartenance = c(TRUE, NA))))
# (2) une ligne rattache la même unité pour S2 et pour l'arrêt par unité (liste de
# .lectures_contrats(), lue par hypotheses_vue_unites() et par refus_ligne_unites()) : entrée de
# vue$hypotheses écrite à la main, de la forme de vue_a_date() (D02a sous H) ; ligne de contrats de
# CT2 : S2 et arrêt à CT2 seul ; cotisation CO1 (GS3, admise : emission, fin postérieure à A1) :
# S2 et arrêt à CT3 seul
lp_174 <- function(table, colonnes) {
  v <- b2_vue(b3_174, A1)
  v$hypotheses <- list(list(motif = "D02a", referentiel = "comptes_sociaux", poste = "tous", valeur = "regle", table = table,
                            lignes = 1L, colonnes = colonnes))
  pop <- ns$.population_p3(v, ns$.gs_deces_p3(v), plan_p3())
  l <- ns$.lectures_contrats(v, pop, as.numeric(A1), "prospective_prime_pure", ns$.lues_p3(cat_g))
  list(ns$hypotheses_vue_unites(v, "comptes_sociaux", P3, "risque_en_cours", 2L, l),
       ns$refus_ligne_unites(v, "risque_en_cours", 2L, l, table, seq_len(nrow(b3_174[[table]])) == 1L))
}
verifier_egal("#174 (1/2) même ligne, même unité (P3) : ligne de contrats de CT2 : S2 et arrêt à CT2 ; cotisation CO1 de GS3 : S2 et arrêt à CT3",
              list(lp_174("contrats", "date_fin"), lp_174("cotisations", c("debut_periode", "fin_periode"))),
              list(list(c("D02a", ""), c(TRUE, FALSE)), list(c("", "D02a"), c(FALSE, TRUE))))
# (3) lignes lues construites avant tout retour, lecture d'une colonne refusée : cotisations
# .fin_periode de chaînes (refus type_incompatible, portée colonne, que la vue garde brute) : P3
# arrêté par le bilan (type_incompatible), sans lecture convertie de la colonne (harnais sous
# options(warn = 2)). Mesure de la version de travail avant ce test : avertissement « NAs
# introduced by coercion » dans .cotisations_admises_p3() ; f387e10 : même résultat, sans
# avertissement (colonne lue après le retour du bilan).
b_174t <- within(b3_174, { cotisations$fin_periode <- as.character(cotisations$fin_periode); cotisations$fin_periode[1L] <- "abc" })
verifier_egal("#174 (1/2) cotisations.fin_periode de chaînes (type_incompatible) : P3 arrêté par le bilan, sans avertissement de conversion",
              risque(b_174t, plan_p3())$cellules[c("statut_calcul", "motif_arret")],
              data.frame(statut_calcul = "arrete", motif_arret = "type_incompatible", stringsAsFactors = FALSE))

section("risque_en_cours : population de P3 à trois valeurs (V2 (ii)), table de vérité et témoins de la vue (#174, commit 2/2 ; erratum B2 v1.0.23, avis d'actuary Q3 et Q5 ; M780)")
# (1) C174-18, table de vérité de .population_p3() (avis d'actuary, Q3), une assertion par case ;
# arrêté 2025-12-31 (plan p3_72), base b3_72 : CT2 individuel (GS2 en vigueur, terme 2027-01-01,
# âge de fin 70, AS2 né en 1984), CT3 collectif (CO1 emission du 2025-07-01 au 2026-06-30).
# Appartenance de CT2 puis de CT3 ; vue de vue_174() (déclarations du plan, ou `declarations`) ;
# `vue` : altération de la vue (exclusion) après vue_a_date().
vue_174 <- function(b, plan, declarations = NULL) {
  ns$vue_a_date(b, plan$arrete, if (is.null(declarations)) plan$donnees else declarations, plan$conventions)
}
app_174 <- function(b, plan = p3_72, declarations = NULL, vue = identity) {
  v <- vue(vue_174(b, plan, declarations))
  pop <- ns$.population_p3(v, ns$.gs_deces_p3(v), plan)
  stats::setNames(pop$appartenance, pop$id_contrat)
}
ct2_174 <- function(b, colonne, valeur) { b$contrats[[colonne]][b$contrats$id_contrat == "CT2"] <- valeur; b }
par2_174 <- function(b, nom, valeur) { b$parametres$valeur[b$parametres$id_garantie_souscrite == "GS2" & b$parametres$parametre == nom] <- valeur; b }
fin2_174 <- function(b, saisie) {
  b <- ct2_174(ct2_174(b, "date_fin", D("2025-06-30")), "motif_fin", "resiliation_adherent")
  ct2_174(b, "date_saisie_fin", saisie)
}
hyp_174 <- function(motif) lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = "tous", valeur = "regle"))
p_d03g_174 <- p3_72
p_d03g_174$donnees$seuils <- list(d03g_delai_jours = list(contrats = 0))
p_d03g_174$donnees$hypotheses <- hyp_174("D03g")
p_d02a_174 <- p3_72
p_d02a_174$donnees$hypotheses <- hyp_174("D02a")
p_d03f_174 <- p3_72
p_d03f_174$donnees$hypotheses <- hyp_174("D03f")
b2s_174 <- within(b3_72, garanties_souscrites$date_fin[1L] <- D("2025-06-30"))
verifier_egal("#174 (2/2) C174-18, champ (a) (CT2), FALSE : aucune version deces en vigueur ; date_terme au plus A ; date_fin au plus A observée ; âge de fin (40) atteint ; sinistre deces observé ; TRUE : témoin (aucune sortie, critères connus) ; date_fin au plus A rendue visible par D03g (restitué à 0)",
              list(app_174(b2s_174)[["CT2"]], app_174(ct2_174(b3_72, "date_terme", D("2025-06-30")))[["CT2"]],
                   app_174(fin2_174(b3_72, D("2025-07-01")))[["CT2"]], app_174(par2_174(b3_72, "age_fin_garantie", 40))[["CT2"]],
                   app_174(avec_si2(b3_72))[["CT2"]], app_174(b3_72)[["CT2"]],
                   app_174(fin2_174(b3_72, as.Date(NA)), p_d03g_174)[["CT2"]]),
              list(FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE))
verifier_egal("#174 (2/2) C174-18, champ (a) (CT2), NA : date_terme refusée (D02c) ; date_terme tenue pour inconnue (D02a sous H) ; date_fin au plus A saisie, motif_fin refusé (partie de fin inconnue, § 6.2, erratum v1.0.5 ; audit B1) ; sinistre deces de AS2 exclu ; âge de fin exclu (vue altérée ; un paramètre ambigu n'est atteint que par une ligne exclue, avis d'actuary, Q4) ; âge de fin refusé (D09) ; code de garantie de GS2 refusé",
              list(app_174(ct2_174(b3_72, "date_terme", D("1890-01-01")))[["CT2"]],
                   app_174(ct2_174(b3_72, "date_terme", D("2023-01-01")), p_d02a_174)[["CT2"]],
                   app_174(ct2_174(fin2_174(b3_72, D("2025-07-01")), "motif_fin", "zzz"))[["CT2"]],
                   app_174(avec_si2(b3_72), vue = function(v) { v$exclu$risque_en_cours$sinistres[1L] <- TRUE; v })[["CT2"]],
                   app_174(b3_72, vue = function(v) { v$exclu$risque_en_cours$parametres[2L] <- TRUE; v })[["CT2"]],
                   app_174(par2_174(b3_72, "age_fin_garantie", -67))[["CT2"]],
                   app_174(within(b3_72, garanties_souscrites$code_garantie[1L] <- "Deces"))[["CT2"]]),
              rep(list(NA), 7L))
co1_174 <- function(b, colonne, valeur) { b$cotisations[[colonne]][1L] <- valeur; b }
verifier_egal("#174 (2/2) C174-18, champ (b) (CT3), FALSE : seule cotisation échue (fin_periode 2025-06-30) ; aucune cotisation ; TRUE : témoin (cotisation admise) ; fin_periode manquante sous D03f H (règle) ; NA : nature refusée ; fin_periode refusée (D02c) ; cotisation exclue (début manquant, D03f exclure)",
              list(app_174(co1_174(co1_174(b3_72, "debut_periode", D("2024-07-01")), "fin_periode", D("2025-06-30")))[["CT3"]],
                   app_174(b2_base_p3(periodicite = "annuelle", prime = 500))[["CT3"]], app_174(b3_72)[["CT3"]],
                   app_174(co1_174(b3_72, "fin_periode", as.Date(NA)), p_d03f_174)[["CT3"]],
                   app_174(co1_174(b3_72, "nature_mouvement", "zzz"))[["CT3"]],
                   app_174(co1_174(co1_174(b3_72, "debut_periode", D("1800-01-01")), "fin_periode", D("1800-12-31")))[["CT3"]],
                   app_174(co1_174(b3_72, "debut_periode", as.Date(NA)), declarations = ex72)[["CT3"]]),
              list(FALSE, FALSE, TRUE, TRUE, NA, NA, NA))
ct3n_174 <- within(b3_72, contrats$nature_contrat[2L] <- "zzz")
verifier_egal("#174 (2/2) C174-18, champ non déterminé (nature de CT3 refusée) : FALSE si les deux champs sont sortis (terme au plus A, aucune cotisation) ; NA sinon (cotisation admise)",
              list(app_174(within(ct3n_174, { cotisations <- cotisations[0L, ]; contrats$date_terme[2L] <- D("2025-06-30") }))[["CT3"]],
                   app_174(ct3n_174)[["CT3"]]),
              list(FALSE, NA))
# Invariant (C174-18) : un contrat d'appartenance FALSE n'est ni calculé, ni restitué, ni identifiant
# d'un arrêt de P3, sur les bases de cette section, celles de #72 et les cas T1 à T7.
bases_174 <- list(list(b2s_174), list(ct2_174(b3_72, "date_terme", D("2025-06-30"))), list(fin2_174(b3_72, D("2025-07-01"))),
                  list(par2_174(b3_72, "age_fin_garantie", 40)), list(avec_si2(b3_72)), list(b3_72),
                  list(fin2_174(b3_72, as.Date(NA)), p_d03g_174), list(ct2_174(b3_72, "date_terme", D("1890-01-01"))),
                  list(par2_174(b3_72, "age_fin_garantie", -67)), list(within(b3_72, garanties_souscrites$code_garantie[1L] <- "Deces")),
                  list(co1_174(co1_174(b3_72, "debut_periode", D("2024-07-01")), "fin_periode", D("2025-06-30"))),
                  list(co1_174(b3_72, "fin_periode", as.Date(NA)), p_d03f_174), list(co1_174(b3_72, "nature_mouvement", "zzz")),
                  list(within(b3_72, assures$date_naissance[1L] <- D("1800-01-01"))), list(nat72), list(as9_72),
                  list(fin2_174(within(b3_72, assures$date_naissance[1L] <- D("1890-01-01")), D("2025-07-01"))),
                  list(ct2_174(fin2_174(b3_72, D("2025-07-01")), "motif_fin", "zzz")),
                  list(ct2_174(fin2_174(within(b3_72, cotisations <- cotisations[0L, ]), D("2025-07-01")), "motif_fin", NA_character_)),
                  list(b2_base_p3(), plan_p3()), list(b2_base_p3("annuelle"), plan_p3()),
                  list(b2_base_p3(cotisation = data.frame(debut = D("2024-07-01"), fin = D("2025-06-30"), montant = 1200)), plan_p3()))
inv_174 <- vapply(bases_174, function(x) {
  plan <- if (length(x) > 1L) x[[2L]] else p3_72
  a <- app_174(x[[1L]], plan)
  sortis <- names(a)[a %in% FALSE]
  r <- ns$calculer_risque_en_cours(vue_174(x[[1L]], plan), plan, tb, cat_g, "deces", P3)
  !any(c(r$contrats$id_contrat, attr(r$cellules, "identifiant_arret")) %in% sortis)
}, NA)
verifier_egal("#174 (2/2) C174-18 invariant : contrat d'appartenance FALSE ni calculé, ni restitué, ni identifiant d'un arrêt (22 bases, dont deux à partie de fin refusée)",
              inv_174, rep(TRUE, 22L))
# (2) C174-19, témoins construits par vue_a_date() (avis d'actuary, Q5 ; le test (2) de 1/2, écrit à
# la main, reste le seul témoin de la branche des cotisations, que la vue ne sait pas produire en
# v1, R7 inatteignable) : base b3_72, date_fin au 2025-06-30, motif_fin renseigné, date_saisie_fin
# manquante, D03g sous H, délai 0, (a) sur CT2, (b) sur CT3 : la source S2 rend un code pour ce
# contrat seul, et l'arrêt (ligne de contrats tenue pour refusée) vise ce contrat seul.
temoin_174 <- function(id) {
  b <- b3_72
  k <- b$contrats$id_contrat == id
  b$contrats$date_fin[k] <- D("2025-06-30"); b$contrats$motif_fin[k] <- "resiliation_adherent"; b$contrats$date_saisie_fin[k] <- as.Date(NA)
  v <- vue_174(b, p_d03g_174)
  pop <- ns$.population_p3(v, ns$.gs_deces_p3(v), p_d03g_174)
  l <- ns$.lectures_contrats(v, pop, as.numeric(p_d03g_174$arrete), "prospective_prime_pure", ns$.lues_p3(cat_g))
  list(pop$id_contrat, ns$hypotheses_vue_unites(v, "comptes_sociaux", P3, "risque_en_cours", length(pop$id_contrat), l),
       ns$refus_ligne_unites(v, "risque_en_cours", length(pop$id_contrat), l, "contrats", k))
}
verifier_egal("#174 (2/2) C174-19 : même ligne, même unité, témoins de vue_a_date() : date_saisie_fin manquante sous D03g (délai 0) de CT2 : S2 et arrêt à CT2 seul ; de CT3 : S2 et arrêt à CT3 seul",
              list(temoin_174("CT2"), temoin_174("CT3")),
              list(list(c("CT2", "CT3"), c("D03g", ""), c(TRUE, FALSE)), list(c("CT2", "CT3"), c("", "D03g"), c(FALSE, TRUE))))

section("risque_en_cours : exposition de P3 aux lignes de portée ligne (#175 ; spécification donnees v1.9, § 9.2, erratum 1.9.4, (iii) (b))")
# Cas (b) : fin_periode de cotisations de type character (type_incompatible, portée colonne : P3
# arrêté par le bilan sur une table de sa population, ligne 2 de refus_tables) et naissance de
# AS2, assuré de CT2, hors bornes (D02c, portée ligne, ligne 1) : la population n'est pas
# déterminée, P3 est exposé à la ligne 1 ; motif (type_incompatible) et identifiant (NA)
# inchangés. Témoin : sans le refus de type, P3 arrêté par la ligne (D02c, CT2), exposé à la
# ligne 1 (inchangé). Avant (a3219d4) : attribut NULL sous l'arrêt du bilan.
b3_175 <- b2_base_p3(periodicite = "annuelle", prime = 500,
                     cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200))
verifier_egal("#175 P3, cas (b) : arrêté par le bilan (type_incompatible, NA), exposé à la ligne D02c de AS2 ; témoin : arrêté (D02c, CT2), ligne 1",
              list(c72(risque(within(b3_175, { cotisations$fin_periode <- as.character(cotisations$fin_periode)
                                               assures$date_naissance[1L] <- D("1800-01-01") }), p3_72)),
                   c72(risque(within(b3_175, assures$date_naissance[1L] <- D("1800-01-01")), p3_72))),
              list(list(NA_real_, "type_incompatible", NA_character_, 1L), list(NA_real_, "D02c", "CT2", 1L)))
# .TABLES_POPULATION_P3 (statique) : les tables que P3 lit dans lectures.csv, hors extraction (refus
# d'appel) ; .TABLES_POPULATION_ENGAGEMENT (`engagement`) : tables lues par P1 et par P2. Avant
# (a3219d4) : constantes absentes.
lec_175 <- cat_g$lectures[cat_g$lectures$code_garantie == "deces", , drop = FALSE]
verifier_egal("#175 tables de population : .TABLES_POPULATION_P3 = tables de P3 dans lectures.csv hors extraction ; .TABLES_POPULATION_ENGAGEMENT incluse dans les tables de P1 et dans celles de P2",
              list(sort(ns$.TABLES_POPULATION_P3, method = "radix"),
                   vapply(c("sinistres_declares_non_regles", "capitaux_non_reclames"),
                          function(q) all(ns$.TABLES_POPULATION_ENGAGEMENT %in% lec_175$table[lec_175$poste == q]), NA)),
              list(sort(setdiff(unique(lec_175$table[lec_175$poste == P3]), "extraction"), method = "radix"),
                   c(sinistres_declares_non_regles = TRUE, capitaux_non_reclames = TRUE)))

section("risque_en_cours : P3, survie conditionnelle à l'arrêté quand la survie à l'arrêté est nulle (#288 ; M1067 ; consultation 0b d'actuary-approfondi)")
# Statut des valeurs : résultat exact quand L(o) > 0 ; quand L(o) = 0 (beta, alpha sous
# force_constante), prolongement continu, limite quand q -> 1- (convention de M1067).
# Échéancier d'un contrat individuel, appel direct de .echeancier_contrat() : effet 2023-01-01,
# arrêté = origine 2025-06-30, fin 2028-01-01, pas annuel, prime mensuelle, frais 10,
# exact_exact, fin_journée. Cas alpha : q = 1 dans l'année de l'arrêté (3e année) ; cas beta :
# q = 1 sur une année passée (2e année). Avant (2674aa7) : la division par s0 donnait 0 / 0 :
# alpha sous force_constante et beta sous les deux répartitions levaient « dates, flux,
# probabilités ou types de flux invalides » à la valeur actuelle probable (échéancier à
# probabilités NaN) ; alpha sous uniforme rendait déjà la valeur ci-dessous. Valeurs en dur
# (formes fermées recalculées en R de base ci-dessous), tolérance 1e-12.
e288 <- D("2023-01-01")
o288 <- D("2025-06-30")
fin288 <- D("2028-01-01")
q288 <- list(alpha = c(0.01, 0.02, 1, 0.04, 0.05), beta = c(0.2, 1, 0.03, 0.04, 0.05),
             ordinaire = c(0.01, 0.02, 0.03, 0.04, 0.05))
ech288 <- function(q, repartition, paiement) {
  cv <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = repartition, decompte_jours = "exact_exact")
  ns$.echeancier_contrat("CT", e288, o288, fin288, q, 1, 120, 12L, 10, list(pas = "an", paiement_capital = paiement), cv)
}
# probabilités de décès par pas et survie aux deux échéances annuelles (lignes de frais)
lire288 <- function(r) {
  cap <- r[r$type_flux == "capital_unique", ]
  list(deces = cap$probabilite, survie = r$probabilite[r$type_flux == "frais"], date_capital = format(cap$date))
}
so288 <- 180 / 365
s1288 <- c(uniforme = 0.97 / (1 - 0.03 * so288), force_constante = 0.97^(1 - so288))
valeurs288 <- list(
  alpha = list(deces = c(1, 0, 0), survie = c(0, 0)),
  beta = list(uniforme = list(deces = c(0.0154338153504, 0.0393826473860, 0.0472591768632),
                              survie = c(0.9845661846496, 0.9451835372636)),
              force_constante = list(deces = c(0.0153196698978, 0.0393872132041, 0.0472646558449),
                                     survie = c(0.9846803301022, 0.9452931168982))))
dates288 <- list(fin_pas = c("2026-01-01", "2027-01-01", "2028-01-01"),
                 milieu_pas = c("2025-09-30", "2026-07-02", "2027-07-02"))
for (rep288 in c("uniforme", "force_constante")) for (pc288 in c("fin_pas", "milieu_pas")) {
  for (cas288 in c("alpha", "beta")) {
    v <- if (cas288 == "alpha") valeurs288$alpha else valeurs288$beta[[rep288]]
    r <- lire288(ech288(q288[[cas288]], rep288, pc288))
    verifier_egal(sprintf("#288 P3 (%s, %s, %s) : probabilités de décès par pas, survie aux échéances 2026-01-01 et 2027-01-01 et dates du capital, valeurs en dur (avant : NaN puis erreur%s)",
                          rep288, pc288, cas288, if (cas288 == "alpha" && rep288 == "uniforme") " ; sauf alpha uniforme, même valeur" else ""),
                  r, c(v, list(date_capital = dates288[[pc288]])), 1e-12)
    if (cas288 == "beta") {
      # formes fermées : S1 = survie à l'échéance 2026-01-01, puis x 0,96 et x 0,95
      s <- s1288[[rep288]] * c(1, 0.96)
      verifier_egal(sprintf("#288 P3 (%s, %s, beta) : formes fermées recalculées (S1 = %s, x 0,96, x 0,95)", rep288, pc288,
                            if (rep288 == "uniforme") "0,97 / (1 - 0,03 s_o)" else "0,97^(1 - s_o)"),
                    list(r$survie, r$deces), list(s, c(1 - s[1L], s[1L] * 0.04, s[2L] * 0.05)), 1e-12)
    }
  }
}
# témoin métamorphique : beta (q = 1 sur une année passée) rend la sortie de q ordinaire, la 2e
# année étant sans effet sur la survie conditionnelle à l'arrêté
for (rep288 in c("uniforme", "force_constante")) for (pc288 in c("fin_pas", "milieu_pas")) {
  q_b <- q288$beta
  q_b[2L] <- 0.02
  q_b[1L] <- 0.01
  verifier_egal(sprintf("#288 P3 (%s, %s) : témoin métamorphique, beta (q = 0,2 ; 1 ; 0,03...) rend l'échéancier de q = (0,01 ; 0,02 ; 0,03...)", rep288, pc288),
                ech288(q288$beta, rep288, pc288), ech288(q_b, rep288, pc288), 1e-12)
}
# égalité à l'identique, hors des cas qui levaient une erreur : formule d'avant (survies de
# survie_effet() divisées par la survie à l'arrêté), alpha sous uniforme et q ordinaires
avant288 <- function(q, repartition, paiement) {
  cv <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = repartition, decompte_jours = "exact_exact")
  r <- ech288(q, repartition, paiement)
  s0 <- ns$.survie_p3(e288, o288, q, cv)
  bornes <- c(o288, D(c("2026-01-01", "2027-01-01", "2028-01-01")))
  sb <- ns$.survie_p3(e288, bornes, q, cv) / s0
  r$probabilite[r$type_flux == "capital_unique"] <- sb[-length(sb)] - sb[-1L]
  for (t in c("prime_periodique", "frais")) {
    k <- r$type_flux == t
    r$probabilite[k] <- ns$.survie_p3(e288, r$date[k], q, cv) / s0
  }
  r
}
for (pc288 in c("fin_pas", "milieu_pas")) {
  verifier_egal(sprintf("#288 P3 (%s) : alpha sous uniforme et q ordinaires sous les deux répartitions identiques (identical) à la formule d'avant, survie divisée par s0 (mêmes opérations)", pc288),
                list(ech288(q288$alpha, "uniforme", pc288), ech288(q288$ordinaire, "uniforme", pc288), ech288(q288$ordinaire, "force_constante", pc288)),
                list(avant288(q288$alpha, "uniforme", pc288), avant288(q288$ordinaire, "uniforme", pc288), avant288(q288$ordinaire, "force_constante", pc288)))
}

# Défaut connu (#310) : le témoin rétrospectif divise par va x sa ; quand l'arrêté est une date de
# pas (2025-01-01) et que q = 1 sur une année passée (2e année), sa = 0 et le témoin vaut +/-Inf
# (ou NaN si la valeur accumulée est nulle). Aucun effet sur les provisions (témoin non restitué).
# Le critère de l'échec attendu est neutre entre les traitements (NA proposé dans l'issue, ou
# autre) : ni Inf ni NaN. La garde ordinaire ci-dessous (calcul sans erreur, vecteur réel de
# longueur 2) reste vraie après correction : une erreur future ne passe pas pour l'échec attendu.
cv310 <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme", decompte_jours = "exact_exact")
retro310 <- tryCatch(ns$.retrospective("CT", D("2023-01-01"), D("2025-01-01"), D("2028-01-01"), q288$beta, 1, 120, 12L, 10, 0, 0.01,
                                       list(pas = "an", paiement_capital = "fin_pas"), cv310),
                     error = function(e) e)
verifier("#310 P3 : témoin rétrospectif de la survie nulle à l'arrêté, calculé sans erreur (vecteur réel de longueur 2 ; garde de l'échec attendu de #310)",
         is.numeric(retro310) && length(retro310) == 2L)
attendu_echec("#310 P3 : témoin rétrospectif ni Inf ni NaN quand la survie à l'arrêté est nulle (q = 1 sur une année passée, arrêté sur une date de pas ; aujourd'hui : Inf)", "#310",
              is.numeric(retro310) && !any(is.infinite(retro310) | is.nan(retro310)))

section("risque_en_cours : contrat individuel et sinistre iad (#423 ; spécification de B6, § 2 ; spécification de B5c, § 4.3)")
# Base T1 (CT2 / GS2, assuré AS2 : v_t1, 4 786,6205305652 au 2025-01-01) et sinistre iad SI2 de AS2
# (survenance 2024-07-01) ; dossiers `deces` de ce sinistre au contrat CT2. Règle d'issue_iad_contrats()
# (`engagement`), partagée avec le maintien. Avant #423 : tout sinistre iad retirait le contrat (0).
dos423 <- function(b, id = "DI1", gs = "GS2", sinistre = "SI2") {
  b$dossiers <- rbind(b$dossiers, b2_tab("dossiers", id_dossier = id, id_sinistre = sinistre, id_garantie_souscrite = gs,
                                         date_ouverture = D("2024-09-03")))
  b
}
ev423 <- function(b, type, date, montant = NA_real_, motif = NA_character_, dossier = "DI1", saisie = D(date) + 1) {
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = paste0("E", nrow(b$evenements) + 1L), id_sinistre = "SI2",
                                             id_dossier = dossier, type_evenement = type, date_effet = D(date), date_saisie = saisie,
                                             montant = montant, motif = motif))
  b
}
fixe423 <- function(b, ...) ev423(b, "fixation_capital", "2024-10-01", montant = 100000, ...)
clos423 <- function(b, motif, ...) ev423(b, "cloture_dossier", "2024-11-01", motif = motif, ...)
plan423 <- function(p) {
  q <- plan_p3()
  # même valeur aux deux postes (#434)
  for (po in c("sinistres_declares_non_regles", "capitaux_non_reclames")) q$postes$deces[[po]]$parametres$probabilite_reconnaissance_iad <- p
  q
}
# montant, statut, motif d'arrêt, contrat en cause, contrats restitués, détail des lignes iad_en_cours
res423 <- function(b, p = 0.4, vue = identity) {
  q <- plan423(p)
  r <- ns$calculer_risque_en_cours(vue(b2_vue(b, q$arrete)), q, tb, cat_g, "deces", P3)
  k <- r$indicateurs[r$indicateurs$regle == "iad_en_cours", , drop = FALSE]
  list(r$cellules$montant, r$cellules$statut_resultat, r$cellules$motif_arret, attr(r$cellules, "identifiant_arret"),
       r$contrats$id_contrat, paste(k$valeur_retenue, k$detail))
}
reste423 <- list(v_t1, "exact", NA_character_, NULL, "CT2", character(0))
sort423 <- list(0, "exact", NA_character_, NULL, character(0), character(0))
cours423 <- function(p, statut, dossier = "DI1") {
  list((1 - p) * v_t1, statut, NA_character_, NULL, "CT2", paste0(p, " id_contrat=CT2;dossier_iad=", dossier))
}
arret423 <- function(motif, id = "CT2") list(NA_real_, NA_character_, motif, id, character(0), character(0))
b423 <- avec_si2(b2_base_p3(), "iad")
d423 <- dos423(b423)
verifier_egal("#423 (iv) sinistre iad sans dossier, puis de dossier au seul contrat CT3 (ouvert, puis à capital fixé, puis à capital refusé) : sans effet, T1",
              list(res423(b423), res423(dos423(b423, gs = "GS3")), res423(fixe423(dos423(b423, gs = "GS3"))),
                   res423(ev423(dos423(b423, gs = "GS3"), "fixation_capital", "2024-10-01", montant = -5))),
              rep(list(reste423), 4L), tolerance = TOL)
verifier_egal("#423 (ii) dossier ouvert sans capital fixé : T1 x (1 - p), ligne iad_en_cours ; jugement_expert pour p = 0,4, exact pour p = 0 et p = 1",
              list(res423(d423), res423(d423, 0)),
              list(cours423(0.4, "jugement_expert"), cours423(0, "exact")), tolerance = TOL)
# zéro exact par construction (p = 1 : probabilités des flux multipliées par 1 - 1)
verifier_egal("#423 (ii) dossier ouvert sans capital fixé, p = 1 : 0 exact", res423(d423, 1), cours423(1, "exact"))
verifier_egal("#423 (i) capital fixé non clos ; clos regle ou depot_cdc, capital fixé ou non ; clos par refus puis rouvert, capital fixé : contrat hors du poste",
              c(list(res423(fixe423(d423))), lapply(c("regle", "depot_cdc"), function(m) res423(clos423(fixe423(d423), m))),
                lapply(c("regle", "depot_cdc"), function(m) res423(clos423(d423, m))),
                list(res423(ev423(clos423(fixe423(d423), "refus"), "reouverture_dossier", "2024-12-01")))),
              rep(list(sort423), 6L))
verifier_egal("#423 (iii) dossier clos refus, sans_suite, prescription, autre, extinction ou de motif manquant, capital fixé ou non : sans effet, T1",
              unlist(lapply(c("refus", "sans_suite", "prescription", "autre", "extinction", NA), function(m) {
                list(res423(clos423(d423, m)), res423(clos423(fixe423(d423), m)))
              }), recursive = FALSE), rep(list(reste423), 12L), tolerance = TOL)
# deux dossiers DI1 et DI0 (DI0 second dans la table, premier dans l'ordre radix)
d2_423 <- dos423(clos423(d423, "refus"), "DI0")
verifier_egal("#423 deux dossiers : refus et ouvert, un facteur ; deux ouverts, un seul facteur (0,6, non 0,36), plus petit dossier ; ouvert et fixé : hors du poste ; deux refus : T1",
              list(res423(d2_423), res423(dos423(d423, "DI0")), res423(fixe423(dos423(d423, "DI0"), dossier = "DI0")),
                   res423(clos423(d2_423, "refus", dossier = "DI0"))),
              list(cours423(0.4, "jugement_expert", "DI0"), cours423(0.4, "jugement_expert", "DI0"), sort423, reste423), tolerance = TOL)
# état non déterminé : montant de fixation refusé (D09, arrêt par la ligne refusée lue), ou date d'effet
# tenue pour inconnue (masque posé sur la vue : D02a ne rejette aucune date de ces types en v1)
nd423 <- function(j) function(v) {
  n <- length(v$retenu$evenements)
  v$ctx$d02a$evenements$date_effet <- list(masque = seq_len(n) %in% j, valeur = NULL)
  v
}
nd2_423 <- fixe423(clos423(dos423(d423, "DI0"), "regle"), dossier = "DI0")
verifier_egal("#423 dossier d'état non déterminé : montant refusé, arrêt D09 (CT2) ; date d'effet inconnue : parametre_non_determine (CT2), même avec un dossier clos regle ; sinistre deces de l'assuré en plus : hors du poste",
              list(res423(ev423(d423, "fixation_capital", "2024-10-01", montant = -5)), res423(fixe423(d423), vue = nd423(1L)),
                   res423(nd2_423, vue = nd423(2L)), res423(nd2_423),
                   res423(within(fixe423(d423), sinistres <- rbind(sinistres, transform(sinistres, id_sinistre = "SI3",
                                                                                         nature_sinistre = "deces"))), vue = nd423(1L))),
              list(arret423("D09"), arret423("parametre_non_determine"), arret423("parametre_non_determine"), sort423, sort423))
excl423 <- function(table) function(v) { v$exclu$risque_en_cours[[table]][1L] <- TRUE; v }
verifier_egal("#423 sinistre iad exclu pour risque_en_cours : arrêt inchangé, quel que soit le dossier ; dossier exclu : non lu, T1 ; fixation exclue : dossier ouvert",
              list(res423(b423, vue = excl423("sinistres")), res423(fixe423(d423), vue = excl423("sinistres")),
                   res423(fixe423(d423), vue = excl423("dossiers")), res423(fixe423(d423), vue = excl423("evenements"))),
              list(arret423("parametre_non_determine"), arret423("parametre_non_determine"), reste423, cours423(0.4, "jugement_expert")),
              tolerance = TOL)
# population à trois valeurs (.population_p3()) : issue -> appartenance de CT2
pop423 <- function(b, vue = identity) {
  v <- vue(b2_vue(b, A1))
  pop <- ns$.population_p3(v, ns$.gs_deces_p3(v), plan_p3())
  pop$appartenance[pop$id_contrat == "CT2"]
}
verifier_egal("#423 .population_p3() : sans dossier, ouvert, refus : TRUE ; fixé, regle : FALSE ; non déterminé, sinistre exclu : NA",
              c(pop423(b423), pop423(d423), pop423(clos423(d423, "refus")), pop423(fixe423(d423)), pop423(clos423(d423, "regle")),
                pop423(fixe423(d423), nd423(1L)), pop423(fixe423(d423), excl423("sinistres"))),
              c(TRUE, TRUE, TRUE, FALSE, FALSE, NA, NA))
# version de la garantie souscrite du dossier invisible à l'arrêté (dictionnaire 1.6, § 6, règle 1) : version
# de `gs` close au 2025-03-31, GSB d'effet au 2025-04-01 (A = 2025-01-01)
inv423 <- function(b, gs = "GS2") {
  g <- transform(b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == gs, ],
                 id_garantie_souscrite = "GSB", date_effet = D("2025-04-01"))
  b$garanties_souscrites$date_fin[b$garanties_souscrites$id_garantie_souscrite == gs] <- D("2025-03-31")
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == gs, ], id_garantie_souscrite = "GSB"))
  b
}
# sinistre SI9 de nature `nature` de l'assuré `assure`, dossier DI9 sur la version invisible (garantie
# incapacite pour un arrêt de travail : sur une garantie deces, D10a arrête le poste)
autre423 <- function(nature, assure) {
  b <- inv423(b2_base_p3())
  if (nature == "arret_travail") {
    b$garanties_souscrites$code_garantie[b$garanties_souscrites$id_garantie_souscrite == "GSB"] <- "incapacite"
    b$parametres <- b$parametres[b$parametres$id_garantie_souscrite != "GSB", ]
  }
  if (assure != "AS2") b$assures <- rbind(b$assures, transform(b$assures, id_assure = assure))
  x <- avec_si2(b, nature)$sinistres
  b$sinistres <- transform(x, id_sinistre = "SI9", id_assure = assure)
  dos423(b, "DI9", "GSB", "SI9")
}
i423 <- dos423(inv423(b423), gs = "GSB")
verifier_egal("#423 dossier iad sur une version invisible à l'arrêté : ouvert ; capital fixé ; version d'un autre contrat (CT3) ; en plus d'un dossier visible clos regle, ou ouvert : parametre_non_determine, identifiant du dossier (DI1)",
              list(res423(i423), res423(fixe423(i423)), res423(dos423(inv423(b423, "GS3"), gs = "GSB")),
                   res423(clos423(dos423(i423, "DI0"), "regle", dossier = "DI0")), res423(dos423(i423, "DI0"))),
              rep(list(arret423("parametre_non_determine", "DI1")), 5L))
verifier_egal("#423 version invisible : deux dossiers, plus petit identifiant (DI0) ; en plus d'un dossier visible d'état non déterminé (DI0) : dossier invisible (DI1) ; dossier d'état non déterminé seul : contrat (CT2)",
              list(res423(dos423(i423, "DI0", "GSB")), res423(fixe423(dos423(i423, "DI0"), dossier = "DI0"), vue = nd423(1L)),
                   res423(fixe423(d423), vue = nd423(1L))),
              list(arret423("parametre_non_determine", "DI0"), arret423("parametre_non_determine", "DI1"), arret423("parametre_non_determine")))
verifier_egal("#423 version invisible, et sinistre exclu de l'assuré (autre arrêt, au contrat) : dossier publié avant le contrat",
              res423(within(i423, sinistres <- rbind(sinistres, transform(sinistres, id_sinistre = "SI3"))),
                     vue = function(v) { v$exclu$risque_en_cours$sinistres[ns$valeurs_vue(v, "sinistres", "id_sinistre") == "SI3"] <- TRUE; v }),
              arret423("parametre_non_determine", "DI1"))
verifier_egal("#423 version invisible : dossier exclu pour risque_en_cours, contrat gardé, T1 ; sinistre deces de l'assuré en plus : hors du poste",
              list(res423(i423, vue = excl423("dossiers")), res423(fixe423(i423), vue = excl423("dossiers")),
                   res423(within(i423, sinistres <- rbind(sinistres, transform(sinistres, id_sinistre = "SI3", nature_sinistre = "deces"))))),
              list(reste423, reste423, sort423), tolerance = TOL)
verifier_egal("#423 version invisible : dossier d'un sinistre deces, arret_travail ou iad d'un autre assuré, ou arret_travail de l'assuré : contrat gardé, T1",
              list(res423(autre423("deces", "AS9")), res423(autre423("arret_travail", "AS9")), res423(autre423("iad", "AS9")),
                   res423(autre423("arret_travail", "AS2"))),
              rep(list(reste423), 4L), tolerance = TOL)
verifier_egal("#423 .population_p3(), version invisible : dossier ouvert ou à capital fixé : NA ; dossier exclu : TRUE",
              c(pop423(i423), pop423(fixe423(i423)), pop423(i423, excl423("dossiers"))), c(NA, NA, TRUE))
# source S2 et unités restituées à 0 (`sortis`) : D03g sous H, délai 0 (visible) ou 400 jours (caché),
# sur le sinistre, le dossier ou un événement ; probabilité 0 : seul le statut distingue la provenance
s2_423 <- function(b, table, delai) {
  q <- plan_87p3(delai)
  q$donnees$seuils$d03g_delai_jours <- stats::setNames(list(delai), table)
  for (po in c("sinistres_declares_non_regles", "capitaux_non_reclames")) q$postes$deces[[po]]$parametres$probabilite_reconnaissance_iad <- 0
  cp <- ns$canoniser_plan(q)
  r <- ns$calculer_risque_en_cours(ns$vue_a_date(b, cp$arrete, cp$donnees, cp$conventions), q, tb, cat_g, "deces", P3)
  list(r$cellules$montant, r$cellules$statut_resultat, r$contrats$id_contrat)
}
sans423 <- function(b, table, colonne, j = 1L) { b[[table]][[colonne]][j] <- as.Date(NA); b }
f423 <- fixe423(d423)
h0_423 <- list(0, "jugement_expert", "CT2")
h1_423 <- list(v_t1, "jugement_expert", "CT2")
verifier_egal("#423 S2, retrait décidé par une hypothèse de la vue, contrat restitué à 0, jugement_expert : D03g (délai 0) sur le sinistre, sur la fixation ; clôture par refus cachée (délai 400)",
              list(s2_423(sans423(f423, "sinistres", "date_saisie"), "sinistres", 0),
                   s2_423(sans423(f423, "evenements", "date_saisie"), "evenements", 0),
                   s2_423(sans423(clos423(f423, "refus"), "evenements", "date_saisie", 2L), "evenements", 400)),
              rep(list(h0_423), 3L))
verifier_egal("#423 S2, contrat maintenu, jugement_expert : fixation cachée, sinistre caché, dossier caché (délai 400) ; clôture par refus visible (délai 0)",
              list(s2_423(sans423(f423, "evenements", "date_saisie"), "evenements", 400),
                   s2_423(sans423(f423, "sinistres", "date_saisie"), "sinistres", 400),
                   s2_423(sans423(f423, "dossiers", "date_ouverture"), "dossiers", 400),
                   s2_423(sans423(clos423(f423, "refus"), "evenements", "date_saisie", 2L), "evenements", 0)),
              rep(list(h1_423), 4L), tolerance = TOL)
b2h_423 <- fixe423(dos423(f423, "DI0"), dossier = "DI0")
verifier_egal("#423 S2, retrait observé par un second dossier sans hypothèse ; hypothèse sur l'événement d'un dossier d'un autre contrat : aucune restitution, T1 exact",
              s2_423(sans423(fixe423(dos423(b423, gs = "GS3")), "evenements", "date_saisie"), "evenements", 0),
              list(v_t1, "exact", "CT2"), tolerance = TOL)
# zéro exact par construction (aucun contrat restitué : somme vide)
verifier_egal("#423 S2, retrait observé par un second dossier sans hypothèse : 0 exact",
              s2_423(sans423(b2h_423, "evenements", "date_saisie"), "evenements", 0), list(0, "exact", character(0)))
# colonne dossier_lu (#443 ; spécification de B6b, § 5.2) : IAD refusée distincte d'une IAD sans dossier, issue `aucune` toutes deux
lu_443 <- function(b, contrat = "CT2", f = identity, ...) {
  x <- ns$issue_iad_contrats(f(b2_vue(b, D("2025-01-01"))), "deces", "engagement", rep("AS2", length(contrat)), contrat, ...)
  paste(x$issue, x$dossier, x$dossier_lu)
}
exclu_443 <- function(v) { v$exclu$engagement$dossiers[ns$valeurs_vue(v, "dossiers", "id_dossier") %in% "DI1"] <- TRUE; v }
sin_443 <- function(b) rep(FALSE, nrow(b$sinistres))
verifier_egal("#443, issue_iad_contrats() : aucun dossier iad lu (aucun dossier ; dossier d'un autre contrat, exclu, ou d'un sinistre hors de `sinistres`) : FALSE ; clos par refus, ouvert, capital fixé : TRUE",
              list(lu_443(b423), lu_443(dos423(b423, gs = "GS3"), c("CT2", "CT3")), lu_443(d423, f = exclu_443), lu_443(d423, sinistres = sin_443(d423)),
                   lu_443(clos423(d423, "refus")), lu_443(d423), lu_443(f423)),
              list("aucune NA FALSE", c("aucune NA FALSE", "en_cours DI1 TRUE"), "aucune NA FALSE", "aucune NA FALSE",
                   "aucune NA TRUE", "en_cours DI1 TRUE", "retrait NA TRUE"))
verifier_egal("#443, issue non_determine : dossier de garantie invisible (DI1), contrat inconnu, FALSE ; un dossier lu en plus (DI0) : TRUE ; dossier lu d'état non déterminé : TRUE",
              list(lu_443(i423), lu_443(dos423(i423, "DI0")), lu_443(f423, f = nd423(1L))),
              list("non_determine DI1 FALSE", "non_determine DI1 TRUE", "non_determine NA TRUE"))
# statique : colonnes qui décident de la sortie incluses dans celles que P3 lit ; une seule règle
appelants_423 <- Filter(function(n) is.function(ns[[n]]) && "issue_iad_contrats" %in% all.names(body(ns[[n]])),
                        sort(ls(ns, all.names = TRUE), method = "radix"))
verifier_egal("#423 (statique) : .LUES_DOSSIER_IAD_P3 et .LUES_EVENEMENT_IAD_P3 = colonnes de dossiers et d'evenements lues par P3 ; issue_iad_contrats() lue par le maintien, par .issue_iad_p3() et par la règle du porteur du double effet (#443) seuls",
              list(ns$.lues_p3(cat_g)("dossiers"), ns$.lues_p3(cat_g)("evenements"), appelants_423),
              list(ns$.LUES_DOSSIER_IAD_P3, ns$.LUES_EVENEMENT_IAD_P3, c(".issue_iad_p3", ".population_maintien", ".reconnaissances_iad")))
