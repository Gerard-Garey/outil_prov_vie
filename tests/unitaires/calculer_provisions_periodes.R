# Tests unitaires du module `calculer_provisions` (R/calculer_provisions.R) et de segments_vue() (module
# `donnees`), part 2 sur 3 : périodes inversées, D02a, grain de S2, plus petit identifiant, D10b à l'arrêté, empreinte du code, lignes lues.
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_calculer_provisions.R.
source(file.path(racine, "tests", "aides_calculer_provisions.R"), local = TRUE)
EPS <- 1e-10   # tolérance des comparaisons de cette part, résolue dans le fichier par recensement_tolerances.R

section("période inversée ou nulle, cas limites et valeur de D03f d'une cotisation de P3 (critère (4.6), § 5.5, erratum v1.0.16, #92)")
# Base construite (copies : b2_base_construite_deces_02() n'est pas modifiée), plan recommandees
# à A = 2025-12-31 ; D02a déclaré conserver pour les quatre familles, plus D03f quand le cas le
# dit ; sans segmentation, puis avec nature_contrat et contrat. Valeurs en dur : § 7.7, critère
# (4.6) ; « avant » mesuré à 88b47f3 (m25).
cot_x <- function(id, ...) {   # copie de la base, colonnes de la cotisation `id` modifiées
  b <- base
  m <- list(...)
  for (n in names(m)) b$cotisations[[n]][b$cotisations$id_cotisation == id] <- m[[n]]
  b
}
d02a_c <- excl_x("D02a", "aucune")
b_46a <- cot_x("COC1", debut_periode = D("2026-03-31"), fin_periode = D("2026-03-30"))
b_46b <- cot_x("COC1", debut_periode = D("2026-03-31"), fin_periode = D("2026-01-05"))
b_46d <- cot_x("COC1", debut_periode = D("2026-03-31"), fin_periode = D("2025-06-30"))
b_46e <- cot_x("COC1", fin_periode = as.Date(NA), date_mouvement = D("2024-11-15"))
b_46f <- cot_x("COC1", debut_periode = as.Date(NA))
b_46g <- cot_x("COC1", fin_periode = A1)
b_46i <- cot_x("COC2", debut_periode = as.Date(NA), date_mouvement = D("2025-03-01"))
hyp_v <- function(m, v) lapply(ns$REFERENTIELS, function(r) list(motif = m, referentiel = r, poste = "tous", valeur = v))
arret_46 <- function(r) {
  q <- r$provisions
  list(unique(q$motif_arret[q$poste == P3]), unique(q$statut_calcul[q$poste == P3]),
       unique(q$motif_arret[q$poste == "total"]), id_arret(r))
}
arret_attendu <- list("parametre_non_determine", "arrete", "poste_arrete:provision_mathematique_temporaire_deces", "CTC1")
for (nom_s in names(segs_45)) {
  sg <- segs_45[[nom_s]]
  et <- paste0(" (", nom_s, " segmentation)")
  r_46a <- calculer_provisions(b_46a, plan_45(sg, ex = d02a_c), tid)
  verifier_egal(paste0("(4.6) (a) COC1 du 2026-03-31 au 2026-03-30 (longueur nulle), D02a conserver : P3 arrêté (parametre_non_determine, CTC1), total arrêté ; P1 337 225,959101369779 et P2 103 936 inchangés", et),
                c(arret_46(r_46a), egal_mixte(c(cel_x(r_46a, P1)$montant, cel_x(r_46a, P2)$montant), c(337225.959101369779, 103936))),
                c(arret_attendu, TRUE))
  r_46b <- calculer_provisions(b_46b, plan_45(sg, ex = d02a_c), tid)
  verifier_egal(paste0("(4.6) (b) COC1 du 2026-03-31 au 2026-01-05 (inversée), D02a conserver : même arrêt (avant : 4 850,670981993908)", et),
                arret_46(r_46b), arret_attendu)
  # (c) sous D02a H, les deux bornes sont tenues pour inconnues et D03f s'enchaîne (#90, R7 ; M688) :
  # sans D03f déclaré, refus declaration_manquante ; D03f conserver, même arrêt ; D03f H, règle du
  # dictionnaire (période 2025-07-01 au 2026-06-30, comme (4.5) (c)) ; D03f exclure, COC1 hors du calcul
  r_46c <- calculer_provisions(b_46b, plan_45(sg, ex = excl_x("D03f", "aucune"), h = hyp_x("D02a")), tid)
  verifier_egal(paste0("(4.6) (c) cas (b) sous D02a H (deux référentiels, poste tous), D03f conserver : même arrêt ; sans D03f déclaré : refus declaration_manquante", et),
                c(arret_46(r_46c), motif_de(calculer_provisions(b_46b, plan_45(sg, h = hyp_x("D02a")), tid))),
                c(arret_attendu, "declaration_manquante"))
  r_46c_h <- calculer_provisions(b_46b, plan_45(sg, h = c(hyp_x("D02a"), hyp_x("D03f"))), tid)
  r_46c_x <- calculer_provisions(b_46b, plan_45(sg, ex = excl_x("D03f", "risque_en_cours"), h = hyp_x("D02a")), tid)
  verifier(paste0("(4.6) (c) cas (b) sous D02a H : D03f H, P3 4 275,986050487058 jugement_expert, hypotheses_defaut D03f 1 ligne par référentiel ; D03f exclure pour risque_en_cours, P3 3 710,670981993908, exclusion D03f d'une ligne", et),
           egal_mixte(c(cel_x(r_46c_h, P3)$montant, cel_x(r_46c_x, P3)$montant), c(4275.986050487058, 3710.670981993908)) &&
             identical(cel_x(r_46c_h, P3)$statut_resultat, "jugement_expert") &&
             identical(r_46c_h$donnees$hypotheses_defaut$nombre[r_46c_h$donnees$hypotheses_defaut$motif == "D03f"], c(1L, 1L)) &&
             identical(r_46c_x$donnees$exclusions$nombre_lignes[r_46c_x$donnees$exclusions$motif == "D03f" &
                                                                  r_46c_x$donnees$exclusions$action == "exclure"], 1L))
  r_46d <- calculer_provisions(b_46d, plan_45(sg, ex = d02a_c), tid)
  verifier(paste0("(4.6) (d) COC1 du 2026-03-31 au 2025-06-30 (inversée, fin au plus A) : P3 3 710,670981993908 exact, aucune unité CTC1", et),
           egal_mixte(cel_x(r_46d, P3)$montant, 3710.670981993908) && identical(cel_x(r_46d, P3)$statut_resultat, "exact") &&
             nrow(cel_x(r_46d, P3, "CTC1")) == 0L)
  r_46e <- calculer_provisions(b_46e, plan_45(sg, ex = d02a_c, h = hyp_x("D03f")), tid)
  verifier(paste0("(4.6) (e) mi1 : fin_periode de COC1 manquante, mouvement 2024-11-15, D03f H (période échue) : P3 3 710,670981993908 jugement_expert, total 444 872,630083363678", et),
           egal_mixte(c(cel_x(r_46e, P3)$montant, cel_x(r_46e, "total")$montant), c(3710.670981993908, 444872.630083363678)) &&
             identical(cel_x(r_46e, P3)$statut_resultat, "jugement_expert"))
  if (nom_s == "avec") {
    verifier_egal("(4.6) (e) mi1 : CTC1 unité de montant nul : cellule de P3 du segment CTC1, montant 0, jugement_expert",
                  as.list(cel_x(r_46e, P3, "CTC1")[c("montant", "statut_resultat")]),
                  list(montant = 0, statut_resultat = "jugement_expert"))
  }
  r_46f <- calculer_provisions(b_46f, plan_45(sg, ex = rbind(d02a_c, excl_x("D03f", "aucune"))), tid)
  verifier_egal(paste0("(4.6) (f) mi2 : debut_periode de COC1 manquante, fin 2026-06-30 > A, D03f conserver : arrêt parametre_non_determine, CTC1", et),
                arret_46(r_46f), arret_attendu)
  r_46g <- calculer_provisions(b_46g, plan_45(sg, ex = d02a_c), tid)
  verifier(paste0("(4.6) (g) mi2 : fin_periode de COC1 = A (2025-12-31), sans défaut : P3 3 710,670981993908 exact (cotisation échue)", et),
           egal_mixte(cel_x(r_46g, P3)$montant, 3710.670981993908) && identical(cel_x(r_46g, P3)$statut_resultat, "exact"))
  verifier_egal(paste0("(4.6) (h) Q1 : cas (e) avec la valeur n_importe : refus plan_invalide, par valider_plan() (erratum v1.0.21, #99)", et),
                c(motif_de(valider_plan(plan_45(sg, ex = d02a_c, h = hyp_v("D03f", "n_importe")))),
                  motif_de(calculer_provisions(b_46e, plan_45(sg, ex = d02a_c, h = hyp_v("D03f", "n_importe")), tid))),
                c("plan_invalide", "plan_invalide"))
  r_46i <- calculer_provisions(b_46i, plan_45(sg, ex = d02a_c, h = hyp_x("D03f")), tid)
  verifier(paste0("(4.6) (i) Q2 (E16-2 (ii)) : debut_periode de COC2 manquante, fin 2025-06-30, mouvement 2025-03-01, D03f H : P3 4 275,986050487058 approximation_numerique (hypothèse non lue)", et),
           egal_mixte(cel_x(r_46i, P3)$montant, 4275.986050487058) &&
             identical(cel_x(r_46i, P3)$statut_resultat, "approximation_numerique"))
  # (k) Q-a : périodicité unique (règle non applicable), valeur invalide sous D03f H : refus au plan,
  # avant tout calcul (erratum v1.0.21, § 2.3, #99 ; avant : arrêt parametre_non_determine, non refus) ;
  # sous la valeur regle, arrêt
  verifier_egal(paste0("(4.6) (k) Q-a : COC1 de périodicité unique, fin_periode manquante, D03f H avec la valeur n_importe : refus plan_invalide au plan (avant #99 : arrêt) ; valeur regle : arrêt parametre_non_determine, CTC1", et),
                list(motif_de(calculer_provisions(b_un, plan_45(sg, ex = d02a_c, h = hyp_v("D03f", "n_importe")), tid)),
                     arret_46(calculer_provisions(b_un, plan_45(sg, ex = d02a_c, h = hyp_v("D03f", "regle")), tid))),
                list("plan_invalide", arret_attendu))
  # (l) Q-b : deux déclarations D03f (tous, puis P3), le poste P3 l'emportant sur tous ; une
  # valeur invalide est refusée au plan même quand une autre hypothèse est lue pour la ligne
  # (erratum v1.0.21, § 2.3, #99 ; avant : pas de refus)
  verifier_egal(paste0("(4.6) (l) Q-b : D03f tous invalide (n_importe), D03f P3 regle (comptes sociaux) : refus plan_invalide au plan (avant #99 : P3 3 710,670981993908 jugement_expert, sans refus)", et),
                motif_de(calculer_provisions(b_46e, plan_45(sg, ex = d02a_c, h = c(hyp_v("D03f", "n_importe"),
                                                                                 list(list(motif = "D03f", referentiel = "comptes_sociaux", poste = P3, valeur = "regle")))), tid)),
                "plan_invalide")
  verifier_egal(paste0("(4.6) (l) Q-b : D03f tous regle, D03f P3 invalide (n_importe, comptes sociaux) : refus plan_invalide", et),
                motif_de(calculer_provisions(b_46e, plan_45(sg, ex = d02a_c, h = c(hyp_v("D03f", "regle"),
                                                                                 list(list(motif = "D03f", referentiel = "comptes_sociaux", poste = P3, valeur = "n_importe")))), tid)),
                "plan_invalide")
}
# forme de D03f contrôlée au plan seulement (erratum v1.0.21, § 2.3, #99) : une valeur autre que
# regle qui atteindrait provisions_collectives() (vue modifiée à la main) est une erreur interne,
# non un refus ; témoin : la vue du plan valide
p_46x <- plan_45(list(), ex = d02a_c, h = hyp_x("D03f"))
v_46x <- b2_vue(b_46e, p_46x$arrete, p_46x$donnees, p_46x$conventions)
v_46n <- v_46x
v_46n$hypotheses <- lapply(v_46n$hypotheses, function(h) { if (h$motif == "D03f") h$valeur <- "n_importe"; h })
verifier_egal("(4.6) D03f : valeur autre que regle atteignant provisions_collectives() (vue modifiée à la main) : erreur interne ; témoin (regle) : calculé",
              list(startsWith(motif_de(ns$provisions_collectives(v_46n, p_46x)), "autre : erreur interne de provie : hypoth"),
                   motif_de(ns$provisions_collectives(v_46x, p_46x))),
              list(TRUE, "aucun"))
verifier("(4.6) (j) une seule constante des mois par périodicité dans R/ : MOIS_PERIODE_COTISATION, sans point, module donnees (E16-3 (a)) ; .MOIS_PERIODICITE supprimée",
         local({
           # toute définition de premier niveau dont la valeur (celle de l'espace de noms) a pour noms
           # les périodicités de MOIS_PERIODE_COTISATION, quels que soient son nom et l'ordre des noms
           per <- names(ns$MOIS_PERIODE_COTISATION)
           defs <- unlist(lapply(list.files(file.path(racine, "R"), pattern = "\\.R$", full.names = TRUE), function(f) {
             noms <- character()
             for (e in parse(f, keep.source = FALSE, encoding = "UTF-8")) {
               if (is.call(e) && (identical(e[[1L]], as.name("<-")) || identical(e[[1L]], as.name("="))) && is.name(e[[2L]])) {
                 v <- get0(as.character(e[[2L]]), envir = ns, inherits = FALSE)
                 if ((is.atomic(v) || is.list(v)) && setequal(names(v), per)) noms <- c(noms, as.character(e[[2L]]))
               }
             }
             if (length(noms)) paste0(basename(f), ":", unique(noms)) else NULL
           }))
           identical(defs, "donnees.R:MOIS_PERIODE_COTISATION") &&
             identical(ns$MOIS_PERIODE_COTISATION, c(annuelle = 12L, semestrielle = 6L, trimestrielle = 3L, mensuelle = 1L)) &&
             !exists(".MOIS_PERIODICITE", envir = ns, inherits = FALSE) && !exists(".MOIS_PERIODE_COTISATION", envir = ns, inherits = FALSE)
         }))

section("D02a sous H : dates tenues pour inconnues lues par les familles (#90 ; spécification donnees v1.9, § 9.4)")
# Base construite, plan recommandees à A = 2025-12-31 ; D02a déclaré en H (deux référentiels, poste
# tous), témoin sous D02a conserver. Lecture de Kleene : un poste qui lit une date tenue pour
# inconnue est arrêté, sauf si une condition connue décide ; jamais lu comme une date absente.
d02a_h <- function(p, h = TRUE) {
  if (h) p$donnees$hypotheses <- c(p$donnees$hypotheses, hyp_x("D02a"))
  else p$donnees$exclusions <- rbind(p$donnees$exclusions, excl_x("D02a", "aucune"))
  p
}
# erreur interne gardée (tryCatch) : un poste qui lirait une date inconnue comme une date échoue
# à l'assertion qui attend son arrêt, jamais par l'arrêt du fichier
calc_90 <- function(b, h, p = p_c1) tryCatch(calculer_provisions(b, d02a_h(p, h), tid), error = identity)
arret_90 <- function(r, po) list(unique(r$provisions$motif_arret[r$provisions$poste == po]), id_arret_poste(r, po))
b90 <- list(
  # R10 : instruction de SIR5A antérieure à sa déclaration ; DOR5A ouvert, capital reconstitué
  r10 = { b <- base; b$sinistres$date_instruction[b$sinistres$id_sinistre == "SIR5A"] <- D("2024-08-01"); b },
  # R5 : AFR5A de fin antérieure à son début ; AFR5A2, même assuré, même contrat, couvre la survenance
  r5 = { b <- base; a2 <- b$affiliations[b$affiliations$id_affiliation == "AFR5A", ]; a2$id_affiliation <- "AFR5A2"
         a2$date_debut <- D("2024-01-01"); b$affiliations <- rbind(b$affiliations, a2)
         i <- b$affiliations$id_affiliation == "AFR5A"; b$affiliations$date_fin[i] <- D("2019-06-01")
         b$affiliations$date_saisie_fin[i] <- D("2020-02-01"); b$affiliations$motif_fin[i] <- "depart_entreprise"; b },
  # R2 : terme de CTI1 antérieur à son effet
  r2 = { b <- base; b$contrats$date_terme[b$contrats$id_contrat == "CTI1"] <- D("2023-12-31"); b },
  # R9 : sinistre deces SIRI3 de l'assuré ASI3 (CTI3), déclaré avant sa survenance (2025-06-01)
  r9 = { b <- base; s <- b$sinistres[1L, ]; s$id_sinistre <- "SIRI3"; s$id_assure <- "ASI3"; s$date_survenance <- D("2025-06-01")
         s$date_declaration <- D("2025-05-01"); s$date_instruction <- as.Date(NA); s$date_saisie <- D("2025-05-02")
         b$sinistres <- rbind(b$sinistres, s); b })
r90 <- lapply(b90, function(b) list(h = calc_90(b, TRUE), c = calc_90(b, FALSE)))
verifier("#90, R10, R5, R2, R9 sous H et sous conserver : chaque calcul aboutit (arrêt ou montant, jamais une erreur interne)",
         !any(vapply(unlist(r90, recursive = FALSE), inherits, logical(1L), "error")))
verifier_egal("#90, R10 sous H : instruction de SIR5A inconnue (jamais « non instruit ») : P1 arrêté (parametre_non_determine, DOR5A) ; sous conserver, P1 337 225,959101369779 calculé",
              list(arret_90(r90$r10$h, P1), egal_mixte(cel_x(r90$r10$c, P1)$montant, 337225.959101369779)),
              list(list("parametre_non_determine", "DOR5A"), TRUE))
verifier_egal("#90, R5 sous H : dates de AFR5A inconnues, AFR5A peut couvrir la survenance : P1 arrêté (affiliation_non_determinee, DOR5A) ; sous conserver, AFR5A2 seule couvre, P1 337 225,959101369779 calculé",
              list(arret_90(r90$r5$h, P1), egal_mixte(cel_x(r90$r5$c, P1)$montant, 337225.959101369779)),
              list(list("affiliation_non_determinee", "DOR5A"), TRUE))
verifier_egal("#90, R2 sous H : effet et terme de CTI1 inconnus : P3 arrêté (parametre_non_determine, CTI1) ; sous conserver, CTI1 hors de la population (terme au plus A), P3 1 229,553930931891",
              list(arret_90(r90$r2$h, P3), egal_mixte(cel_x(r90$r2$c, P3)$montant, 1229.553930931891)),
              list(list("parametre_non_determine", "CTI1"), TRUE))
verifier_egal("#90, R9 sous H : survenance de SIRI3 inconnue, sinistre de l'assuré de CTI3 peut-être survenu au plus A : P3 arrêté (parametre_non_determine, CTI3) ; sous conserver, CTI3 sort par le sinistre",
              list(arret_90(r90$r9$h, P3), unique(r90$r9$c$provisions$statut_calcul[r90$r9$c$provisions$poste == P3])),
              list(list("parametre_non_determine", "CTI3"), "calcule"))
# R13 : mise à jour EVX de DOR4 datée avant la survenance, saisie le 2025-04-01 ; dernière information
# valide précédente : EVY (mise à jour de SIR4, sans dossier, effet 2025-03-01, saisie 2025-03-02) ;
# critère sans_evenement (12 mois, seuil 2024-12-31) : sous H, DOR4 a un événement récent (date
# substituée), il passe de P2 à P1 ; sous conserver (date brute 2024-06-01), il reste en P2
ev_90 <- function(b, id, dossier, effet, saisie) {
  e <- b$evenements[b$evenements$id_evenement == "EVR4", ]
  e$id_evenement <- id; e$id_dossier <- dossier; e$type_evenement <- "mise_a_jour"; e$montant <- NA_real_
  e$date_effet <- D(effet); e$date_saisie <- D(saisie)
  b$evenements <- rbind(b$evenements, e)
  b
}
b_r13 <- ev_90(ev_90(base, "EVY", NA_character_, "2025-03-01", "2025-03-02"), "EVX", "DOR4", "2024-06-01", "2025-04-01")
p_se <- p_c1
p_se$postes$deces$capitaux_non_reclames$parametres$critere <- "sans_evenement"
p_se$postes$deces$capitaux_non_reclames$parametres$mois_sans_evenement <- 12L
r_r13 <- list(h = calc_90(b_r13, TRUE, p_se), c = calc_90(b_r13, FALSE, p_se))
v_r13 <- ns$vue_a_date(b_r13, A1, d02a_h(p_se, TRUE)$donnees, p_se$conventions)
verifier_egal("#90, R13 sous H : date de EVX substituée par la règle écrite (2025-03-01, EVY), non tenue pour inconnue ; DOR4 en P1 (hypothèse D02a) ; sous conserver, DOR4 en P2",
              list(format(ns$valeurs_vue(v_r13, "evenements", "date_effet")[v_r13$ctx$base$evenements$id_evenement == "EVX"]),
                   any(ns$dates_inconnues_vue(v_r13, "evenements", "date_effet")),
                   unlist(r_r13$h$dossiers[r_r13$h$dossiers$id_dossier == "DOR4", c("poste", "hypotheses_defaut")]),
                   r_r13$c$dossiers$poste[r_r13$c$dossiers$id_dossier == "DOR4"]),
              list("2025-03-01", FALSE, c(poste = P1, hypotheses_defaut = "D02a"), P2))
# C90-5 (garde du point 1 de #112, M661) : CTI1 rejeté par R2 (terme) sous H : la partie de fin du
# contrat n'est pas touchée (decide_fin) ; rejeté par R1 (fin saisie le 2024-02-01) : touchée ; la
# ligne entière porte D02a dans les deux cas
fin_ct <- Filter(function(q) q$table == "contrats", ns$parties_ligne())[[1L]]$colonnes
b_r1 <- base
i_r1 <- b_r1$contrats$id_contrat == "CTI1"
b_r1$contrats$date_fin[i_r1] <- D("2023-12-01")
b_r1$contrats$date_saisie_fin[i_r1] <- D("2024-02-01")
b_r1$contrats$motif_fin[i_r1] <- "resiliation_adherent"
s2_ct <- function(b, lues) {
  v <- ns$vue_a_date(b, A1, d02a_h(p_c1, TRUE)$donnees, p_c1$conventions)
  ns$hypotheses_vue_unites(v, "comptes_sociaux", P3, "risque_en_cours", 1L, list(ns$lecture_unites("contrats", "id_contrat", "CTI1",
                                                                                                    lues = lues)))
}
verifier_egal("C90-5 : D02a sous H sur CTI1 : R2, partie de fin non touchée (\"\"), ligne entière D02a ; R1, partie de fin touchée (D02a)",
              list(s2_ct(b90$r2, fin_ct), s2_ct(b90$r2, NULL), s2_ct(b_r1, fin_ct)), list("", "D02a", "D02a"))
# C90-5 de bout en bout (site decide_fin de calculer_risque_en_cours()) : CTI1 rejeté par R2
# (terme au 2023-12-31) sous H, date_fin connue au 2025-06-01, saisie le 2025-06-05 : la partie
# de fin n'est pas touchée, la sortie par la fin est établie sans hypothèse ; P3 1 229,553930931891
# (CTI1 hors du calcul, comme au cas (4.1) (f2)), approximation_numerique, aucune unité CTI1
b_c905 <- b90$r2
i_c905 <- b_c905$contrats$id_contrat == "CTI1"
b_c905$contrats$date_fin[i_c905] <- D("2025-06-01")
b_c905$contrats$date_saisie_fin[i_c905] <- D("2025-06-05")
b_c905$contrats$motif_fin[i_c905] <- "resiliation_adherent"
r_c905 <- calc_90(b_c905, TRUE)
verifier_egal("C90-5 de bout en bout : CTI1 rejeté par R2 sous H, date_fin 2025-06-01 connue (saisie 2025-06-05) : P3 1 229,553930931891, approximation_numerique ; aucune unité CTI1 dans les échéanciers",
              list(egal_mixte(cel_x(r_c905, P3)$montant, 1229.553930931891), cel_x(r_c905, P3)$statut_resultat,
                   sum(r_c905$echeanciers$cle %in% "CTI1")),
              list(TRUE, "approximation_numerique", 0L))
# Garde par colonnes de la sortie par un sinistre (#90, point 1 de #112 étendu) : sinistre SIRI3
# deces de ASI3 (CTI3), survenance 2025-06-01 connue, instruction au 2025-06-05 antérieure à la
# déclaration du 2025-06-10 (R10) : D02a sous H porte sur la déclaration et l'instruction, non
# lues pour établir la sortie ; P3 identique au cas D02a conserver, approximation_numerique, sans
# unité CTI3 (avant : 3 611,747 en jugement_expert, CTI3 unité nulle)
b_sir <- base
s_sir <- b_sir$sinistres[1L, ]
s_sir$id_sinistre <- "SIRI3"; s_sir$id_assure <- "ASI3"; s_sir$date_survenance <- D("2025-06-01")
s_sir$date_declaration <- D("2025-06-10"); s_sir$date_instruction <- D("2025-06-05"); s_sir$date_saisie <- D("2025-06-11")
b_sir$sinistres <- rbind(b_sir$sinistres, s_sir)
r_sir <- list(h = calc_90(b_sir, TRUE), c = calc_90(b_sir, FALSE))
verifier_egal("#90, sortie par un sinistre : SIRI3 rejeté par R10 sous H (survenance connue) : CTI3 sorti sans hypothèse ; P3 identique à D02a conserver, approximation_numerique ; aucune unité CTI3 dans les échéanciers ; D02a placé sur SIRI3",
              list(identical(cel_x(r_sir$h, P3), cel_x(r_sir$c, P3)), cel_x(r_sir$h, P3)$statut_resultat,
                   sum(r_sir$h$echeanciers$cle %in% "CTI3"),
                   r_sir$h$donnees$controles$identifiants[r_sir$h$donnees$controles$code == "D02a"]),
              list(TRUE, "approximation_numerique", 0L, "SIRI3"))
# voie de sortie observée (s_place) : SIRI3 comme ci-dessus et SIRI4 deces de ASI3 (survenance
# 2025-07-01) sans date de saisie, sous D03g (délai 0, visible) : SIRI3, dont D02a ne porte sur
# aucune colonne lue, établit la sortie sans hypothèse ; CTI3 non restitué, P3 identique au cas
# D02a conserver (sans la garde sur s_place : CTI3 restitué à 0, jugement_expert)
b_sir2 <- b_sir
s_sir2 <- s_sir
s_sir2$id_sinistre <- "SIRI4"; s_sir2$date_survenance <- D("2025-07-01"); s_sir2$date_declaration <- D("2025-07-10")
s_sir2$date_instruction <- D("2025-07-20"); s_sir2$date_saisie <- as.Date(NA)
b_sir2$sinistres <- rbind(b_sir2$sinistres, s_sir2)
p_sir2 <- p_c1
p_sir2$donnees$hypotheses <- c(p_sir2$donnees$hypotheses, hyp_x("D03g"))
p_sir2$donnees$seuils$d03g_delai_jours <- list(sinistres = 0)
r_sir2 <- list(h = calc_90(b_sir2, TRUE, p_sir2), c = calc_90(b_sir2, FALSE, p_sir2))
verifier_egal("#90, sortie observée : SIRI3 (R10 sous H) et SIRI4 sous D03g, visible : CTI3 sorti par SIRI3 sans hypothèse ; P3 identique à D02a conserver ; aucune unité CTI3 dans les échéanciers",
              list(identical(cel_x(r_sir2$h, P3), cel_x(r_sir2$c, P3)), sum(r_sir2$h$echeanciers$cle %in% "CTI3")),
              list(TRUE, 0L))
# R13, candidats de la dernière information valide précédente (dictionnaire 1.6, § 4 : « la date
# de dernière information d'un dossier se reconstitue de ces dates ») : contre-témoin, EVX de
# DOR4 (effet 2024-06-01, saisie 2025-04-01) ; EVW, mise à jour antérieure de DOR4B, autre
# dossier de SIR4 (garantie GSC2, collège cadres), et EVD, demande_mise_a_jour antérieure de
# DOR4, ne sont pas candidates : repli sur l'instruction de SIR4 (2024-09-10) ; témoin : EVW
# rattachée à DOR4 est candidate (2025-03-01)
b_ct13 <- base
g_ct13 <- b_ct13$garanties_souscrites[b_ct13$garanties_souscrites$id_garantie_souscrite == "GSC1", ]
g_ct13$id_garantie_souscrite <- "GSC2"; g_ct13$college <- "cadres"
b_ct13$garanties_souscrites <- rbind(b_ct13$garanties_souscrites, g_ct13)
d_ct13 <- b_ct13$dossiers[b_ct13$dossiers$id_dossier == "DOR4", ]
d_ct13$id_dossier <- "DOR4B"; d_ct13$id_garantie_souscrite <- "GSC2"
b_ct13$dossiers <- rbind(b_ct13$dossiers, d_ct13)
b_ct13 <- ev_90(ev_90(b_ct13, "EVW", "DOR4B", "2025-03-01", "2025-03-02"), "EVD", "DOR4", "2025-03-10", "2025-03-11")
b_ct13$evenements$type_evenement[b_ct13$evenements$id_evenement == "EVD"] <- "demande_mise_a_jour"
b_ct13 <- ev_90(b_ct13, "EVX", "DOR4", "2024-06-01", "2025-04-01")
b_te13 <- ev_90(ev_90(base, "EVW", "DOR4", "2025-03-01", "2025-03-02"), "EVX", "DOR4", "2024-06-01", "2025-04-01")
effet_evx <- function(b) {
  v <- ns$vue_a_date(b, A1, d02a_h(p_c1, TRUE)$donnees, p_c1$conventions)
  e <- v$ctx$base$evenements$id_evenement == "EVX"
  list(format(ns$valeurs_vue(v, "evenements", "date_effet")[e]), ns$dates_inconnues_vue(v, "evenements", "date_effet")[e])
}
verifier_egal("#90, R13 contre-témoin : mise à jour d'un autre dossier du sinistre et demande_mise_a_jour du même dossier non candidates : EVX substituée par l'instruction de SIR4 (2024-09-10) ; témoin, mise à jour du même dossier : 2025-03-01",
              list(effet_evx(b_ct13), effet_evx(b_te13)), list(list("2024-09-10", FALSE), list("2025-03-01", FALSE)))
# R13, mise à jour de niveau sinistre (erratum 1.9.3, point (i), spécification `donnees` v1.9,
# § 9.4) : EVX sans dossier (effet 2024-06-01, saisie 2025-04-01), rejetée par R13 sous H ; EVW,
# mise à jour antérieure de DOR4 (effet 2025-03-01, saisie 2025-03-02), n'est pas candidate pour
# une mise à jour de niveau sinistre (seules les mises à jour de niveau sinistre le sont) : repli
# sur l'instruction de SIR4 (2024-09-10), non la date de EVW
b_si13 <- ev_90(ev_90(base, "EVW", "DOR4", "2025-03-01", "2025-03-02"), "EVX", NA_character_, "2024-06-01", "2025-04-01")
verifier_egal("#90, R13, mise à jour EVX de niveau sinistre rejetée sous H, mise à jour EVW de DOR4 saisie avant elle : EVX substituée par l'instruction de SIR4 (2024-09-10), non par EVW (2025-03-01)",
              effet_evx(b_si13), list("2024-09-10", FALSE))
# R13 sans valeur substituée, dossier clos (garde de Kleene du critère sans_evenement de P2) :
# SIR4 déclaré avant sa survenance (R9 : survenance et déclaration inconnues), instruction
# manquante ; DOR4 clos le 2024-12-01 (sans_suite) ; EVX de DOR4 (effet 2024-05-01, avant la
# survenance brute, saisie 2025-02-01) sans candidate : date restée inconnue, peut-être récente ;
# DOR4 sans événement récent connu, ouvert avant le seuil (2024-12-31) : partition non
# déterminée, P1 et P2 arrêtés (parametre_non_determine, DOR4), jamais DOR4 clos en P2 à 0
b_k13 <- base
i_k13 <- b_k13$sinistres$id_sinistre == "SIR4"
b_k13$sinistres$date_declaration[i_k13] <- D("2024-06-01")
b_k13$sinistres$date_instruction[i_k13] <- as.Date(NA)
b_k13 <- ev_90(b_k13, "EVC", "DOR4", "2024-12-01", "2024-12-02")
b_k13$evenements$type_evenement[b_k13$evenements$id_evenement == "EVC"] <- "cloture_dossier"
b_k13$evenements$motif[b_k13$evenements$id_evenement == "EVC"] <- "sans_suite"
b_k13 <- ev_90(b_k13, "EVX", "DOR4", "2024-05-01", "2025-02-01")
r_k13 <- calc_90(b_k13, TRUE, p_se)
verifier_egal("#90, R13 sans valeur substituée, DOR4 clos, critère sans_evenement : EVX inconnue ; P1 et P2 arrêtés (parametre_non_determine, DOR4) ; P3 calculé",
              list(effet_evx(b_k13)[[2L]], arret_90(r_k13, P1), arret_90(r_k13, P2), unique(r_k13$provisions$statut_calcul[r_k13$provisions$poste == P3])),
              list(TRUE, list("parametre_non_determine", "DOR4"), list("parametre_non_determine", "DOR4"), "calcule"))
# Garde du point 1 de #112 (M661) : les hypothèses de la vue D02b et D03g placées sur contrats
# portent la seule colonne date_saisie_fin (partie de fin du contrat) ; CTI1 : date_fin
# 2025-06-01 sans date de saisie (D03g) ; CTI3 : date_fin 2025-06-01 saisie le 2023-06-01, avant
# l'effet (D02b) ; D02b et D03g en H, délai D03g de contrats 0
b_g112 <- base
for (k in c("CTI1", "CTI3")) {
  i_g <- b_g112$contrats$id_contrat == k
  b_g112$contrats$date_fin[i_g] <- D("2025-06-01")
  b_g112$contrats$motif_fin[i_g] <- "resiliation_adherent"
  b_g112$contrats$date_saisie_fin[i_g] <- if (k == "CTI1") as.Date(NA) else D("2023-06-01")
}
d_g112 <- p_c1$donnees
d_g112$hypotheses <- c(d_g112$hypotheses, hyp_x("D02b"), hyp_x("D03g"))
d_g112$seuils$d03g_delai_jours <- list(contrats = 0)
h_g112 <- Filter(function(h) identical(h$table, "contrats") && h$motif %in% c("D02b", "D03g"),
                 ns$vue_a_date(b_g112, A1, d_g112, p_c1$conventions)$hypotheses)
verifier_egal("garde du point 1 de #112 : hypothèses de la vue D02b et D03g sur contrats (deux référentiels chacune) : colonnes = date_saisie_fin",
              list(sort(vapply(h_g112, `[[`, "", "motif"), method = "radix"), unique(lapply(h_g112, `[[`, "colonnes"))),
              list(c("D02b", "D02b", "D03g", "D03g"), list("date_saisie_fin")))

section("grain de la source S2 : colonnes lues par le poste (#112 point 2, Q-6 ; spécification de B2, § 5.8, erratum v1.0.24)")
# Spécification de B2, § 5.8, erratum v1.0.24, « Colonnes lues » (visa du mainteneur M780, V6 (b),
# V7 (a)) : une ligne lue pour une unité ne compte dans S2 que par les hypothèses de la vue dont
# l'emprise contient une colonne que le poste lit dans sa table (colonnes_lues() de `garanties`,
# lectures.csv, partie de ligne comprise ; seule dérivation, partagée avec la condition (1) de
# l'arrêt). Aucun montant ne change ; le statut et hypotheses_defaut de l'unité changent. Arrêté
# 2025-12-31, plan recommandees. b0_112 : DO1 au capital fixé (capital_du), paiement de 10 000 au
# 2024-10-01 (P1) ; b0n_112 : même base, bénéficiaire non identifié (P2) ; bR_112 : capital
# reconstitué (P1 lit les affiliations).
b0_112 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 10000))
b0n_112 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 10000), qualite = "non_identifie")
bR_112 <- b2_base_capital(capital = NA)
plan_112 <- function(motif, delai = NULL, q = p_c1) {
  q$donnees$hypotheses <- c(q$donnees$hypotheses, hyp_x(motif))
  if (!is.null(delai)) q$donnees$seuils$d03g_delai_jours <- delai
  q
}
# fin du contrat CT1 du dossier au 2025-06-30, saisie le `saisie` (NA : D03g ; 2019-06-01, avant
# l'effet du contrat : D02b)
fin_112 <- function(b, saisie) {
  b$contrats$date_fin <- D("2025-06-30")
  b$contrats$motif_fin <- "resiliation_adherent"
  b$contrats$date_saisie_fin <- saisie
  b
}
# dossiers du poste (identifiant, statut, hypotheses_defaut, montant) et cellule ensemble (statut,
# montant), comptes sociaux
dossier_112 <- function(b, q, poste) {
  r <- calculer_provisions(b, q, tid)
  d <- r$dossiers[r$dossiers$poste == poste & r$dossiers$referentiel == "comptes_sociaux", , drop = FALSE]
  ce <- r$provisions[r$provisions$poste == poste & r$provisions$referentiel == "comptes_sociaux" &
                       r$provisions$segmentation == "ensemble", , drop = FALSE]
  list(d$id_dossier, d$statut_resultat, d$hypotheses_defaut, d$montant, ce$statut_resultat, ce$montant)
}
# C112-1 (base S1) : la partie de fin de CT1 (date_fin, motif_fin, date_saisie_fin) n'est pas lue par
# P1 ni par P2, qui ne lisent de contrats que id_contrat et nature_contrat : D03g sur
# contrats.date_saisie_fin (délai de contrats 0) ne fait plus naître S2 pour DO1. Avant (aa64245) :
# DO1 et la cellule jugement_expert, hypotheses_defaut D03g, mêmes montants.
verifier_egal("#112 C112-1 : D03g sur contrats.date_saisie_fin (partie de fin non lue par P1 ni P2) : DO1 exact, sans code, P1 94 555,8158688524 ; P2 (non identifié) 93 619,6196721311 exact (avant : jugement_expert, D03g)",
              list(dossier_112(fin_112(b0_112, as.Date(NA)), plan_112("D03g", list(contrats = 0)), P1),
                   dossier_112(fin_112(b0n_112, as.Date(NA)), plan_112("D03g", list(contrats = 0)), P2)),
              list(list("DO1", "exact", "", 94555.8158688524, "exact", 94555.8158688524),
                   list("DO1", "exact", "", 93619.6196721311, "exact", 93619.6196721311)),
              tolerance = EPS)
# C112-2 (base S1 bis) : fin de CT1 saisie le 2019-06-01, avant l'effet du contrat : D02b sur
# contrats.date_saisie_fin. Avant (aa64245) : DO1 jugement_expert, hypotheses_defaut D02b.
verifier_egal("#112 C112-2 : D02b sur contrats.date_saisie_fin : DO1 exact, sans code, P1 94 555,8158688524 (avant : jugement_expert, D02b)",
              dossier_112(fin_112(b0_112, D("2019-06-01")), plan_112("D02b"), P1),
              list("DO1", "exact", "", 94555.8158688524, "exact", 94555.8158688524),
              tolerance = EPS)
# C112-3 (contre-témoin, champ (b) de P3) : P3 lit la partie de fin de contrats (lectures.csv, tenu
# par poste ; limite (i) du bloc « Colonnes lues ») : tests (4.7) (v) de
# tests/unitaires/risque_en_cours.R (CT3 sous D03g sur date_saisie_fin : jugement_expert,
# 3 482,0047792826), inchangés.
# C112-4 (contre-témoin) : D03g sur evenements.date_saisie (date de visibilité de la ligne : emprise,
# toutes les colonnes de la ligne, que P1 lit) : S2 gardé. C112-5 (contre-témoin, partie de ligne
# d'affiliations, capital reconstitué) : P1 lit affiliations.date_fin, donc toute la partie de fin ;
# D03g sur affiliations.date_saisie_fin reste S2. Identiques avant (aa64245).
verifier_egal("#112 C112-4 et C112-5 (contre-témoins) : D03g sur evenements.date_saisie : DO1 jugement_expert, D03g, 94 555,8158688524 ; D03g sur affiliations.date_saisie_fin, capital reconstitué : DO1 jugement_expert, D03g, 86 604,672",
              list(dossier_112(within(b0_112, evenements$date_saisie <- as.Date(NA)), plan_112("D03g", list(evenements = 0)), P1),
                   dossier_112(within(bR_112, { affiliations$date_fin <- D("2025-06-30"); affiliations$motif_fin <- "depart_entreprise"
                                                affiliations$date_saisie_fin <- as.Date(NA) }),
                               plan_112("D03g", list(affiliations = 0)), P1)),
              list(list("DO1", "jugement_expert", "D03g", 94555.8158688524, "jugement_expert", 94555.8158688524),
                   list("DO1", "jugement_expert", "D03g", 86604.672, "jugement_expert", 86604.672)),
              tolerance = EPS)
# C112-6 (base S5 ; V7 (a), P3 champ (a)) : sinistre SX (arret_travail) de AS2, instruit le
# 2025-03-10 avant sa déclaration du 2025-03-20 (R10) ; D02a sous H tient date_declaration et
# date_instruction pour inconnues, que P3 ne lit pas : la ligne de sinistres, lue pour le contrat
# de AS2, ne fait plus naître S2. Avant (aa64245) : cellule jugement_expert, même montant.
b5_112 <- b2_base_p3()
b5_112$sinistres <- b2_tab("sinistres", id_sinistre = "SX", id_assure = "AS2", nature_sinistre = "arret_travail",
                           date_survenance = D("2025-03-01"), date_declaration = D("2025-03-20"),
                           date_instruction = D("2025-03-10"), canal_declaration = "assure", gestionnaire = "interne",
                           date_saisie = D("2025-03-21"))
verifier_egal("#112 C112-6 : D02a de R10 sur un sinistre de l'assuré (date_declaration, date_instruction, non lues par P3) : cellule ensemble de P3 3 046,43211955517 exact (avant : jugement_expert)",
              dossier_112(b5_112, plan_112("D02a"), P3)[5:6],
              list("exact", 3046.43211955517),
              tolerance = EPS)
# C171-1 (base S3 ; même règle, visa M780, V6 (b)) : CT1 de date_debut_gestion 2019-01-01, avant
# sa date d'effet (D02a, R3), sous H : les dates tenues pour inconnues (date_effet,
# date_debut_gestion) ne sont pas lues par P1 ni P2 ; la ligne de contrats ne fait plus naître S2,
# pour les quatre méthodes. capital_dossier_reglement et capital_revalorise_reglement restent
# jugement_expert pour une autre cause (sans code d'hypothèse). Variante R1 : fin de CT1 au
# 2019-06-01, saisie le 2020-02-01 (D02a sur date_effet et date_fin), P1. Avant (aa64245) : les cinq
# dossiers jugement_expert, hypotheses_defaut D02a, mêmes montants.
s3_112 <- function(b) { b$contrats$date_debut_gestion <- D("2019-01-01"); b }
r1_112 <- function(b) {
  b$contrats$date_fin <- D("2019-06-01")
  b$contrats$motif_fin <- "resiliation_adherent"
  b$contrats$date_saisie_fin <- D("2020-02-01")
  b
}
verifier_egal("#112 C171-1 : D02a de R3 sur CT1 (date_effet, date_debut_gestion, non lues par P1 ni P2) : capital_dossier exact, sans code, 94 555,8158688524 ; capital_dossier_reglement jugement_expert, sans code, 94 742,3369302924 ; capital_revalorise exact, sans code, 93 619,6196721311 ; capital_revalorise_reglement jugement_expert, sans code, 114 995,003530171 ; variante R1 (P1) : exact, sans code (avant : jugement_expert, D02a)",
              list(dossier_112(s3_112(b0_112), plan_112("D02a"), P1)[1:4],
                   dossier_112(s3_112(b0_112), plan_112("D02a", q = p_alt), P1)[1:4],
                   dossier_112(s3_112(b0n_112), plan_112("D02a"), P2)[1:4],
                   dossier_112(s3_112(b0n_112), plan_112("D02a", q = p_alt), P2)[1:4],
                   dossier_112(r1_112(b0_112), plan_112("D02a"), P1)[1:4]),
              list(list("DO1", "exact", "", 94555.8158688524),
                   list("DO1", "jugement_expert", "", 94742.3369302924),
                   list("DO1", "exact", "", 93619.6196721311),
                   list("DO1", "jugement_expert", "", 114995.003530171),
                   list("DO1", "exact", "", 94555.8158688524)),
              tolerance = EPS)
# C112-7 (statique ; spécification `donnees`, § 9.4, erratum 1.9.5) : les colonnes d'une entrée de
# vue$hypotheses suffisent à l'emprise. Toute colonne de constat D02b ou D03g de niveau ligne (date
# qui décide de la visibilité de la ligne : .COLONNES_D03G ; colonnes de D02b, dérivées du code de
# .regle_prealable(), appels regle_p(ctx, "D02b", table, colonne) et liste `filles`, hors partie de
# ligne ; complétude : leurs tables, partie de fin de contrats comprise, sont celles de D02b dans
# defauts.csv) est lue par tout poste du catalogue qui lit la table ;
# la seule colonne de constat hors de ce cas, date_saisie_fin de contrats et d'affiliations, est une
# colonne de la partie de fin (emprise : la partie, colonnes_lues()).
cat_112 <- catalogue_garanties()
lec_112 <- cat_112$lectures
d02b_code_112 <- local({
  paires <- list()
  marcher <- function(e) {
    if (!is.call(e)) return(invisible(NULL))
    a <- as.list(e)
    if (identical(a[[1L]], as.name("regle_p")) && length(a) >= 5L && identical(a[[3L]], "D02b") && is.character(a[[4L]]) &&
        is.character(a[[5L]])) paires[[length(paires) + 1L]] <<- c(a[[4L]], a[[5L]])
    if (identical(a[[1L]], as.name("<-")) && identical(a[[2L]], as.name("filles"))) {
      for (f in eval(a[[3L]], baseenv())) paires[[length(paires) + 1L]] <<- c(f[[1L]], f[[2L]])
    }
    for (x in a[-1L]) marcher(x)
  }
  marcher(body(ns$.regle_prealable))
  p <- unique(do.call(rbind, paires))
  lapply(split(p[, 2L], p[, 1L]), unique)
})
en_partie_112 <- function(t, c1) any(vapply(ns$parties_ligne(), function(q) identical(q$table, t) && c1 %in% q$colonnes, NA))
d02b_112 <- Filter(length, Map(function(t, cs) cs[!vapply(cs, function(c1) en_partie_112(t, c1), NA)], names(d02b_code_112),
                               d02b_code_112))
def_112 <- ns$dictionnaire()$defauts
ligne_112 <- c(as.list(ns$.COLONNES_D03G), d02b_112)
lue_par_lecteurs_112 <- function(t, c1) {
  k <- unique(lec_112[lec_112$table == t, c("code_garantie", "poste")])
  all(vapply(seq_len(nrow(k)), function(j) c1 %in% ns$colonnes_lues(cat_112, k$code_garantie[j], k$poste[j], t, ns$parties_ligne()),
             NA))
}
verifier_egal("#112 C112-7 (statique) : colonnes de constat D02b (dérivées du code, tables complètes au regard de defauts.csv) et D03g de niveau ligne lues par tout poste qui lit leur table ; date_saisie_fin de contrats et d'affiliations, colonne de leur partie de fin",
              list(sort(names(d02b_code_112), method = "radix"),
                   sort(strsplit(def_112$tables[def_112$code == "D02b"], ";", fixed = TRUE)[[1L]], method = "radix"),
                   d02b_code_112$contrats,
                   all(unlist(Map(function(t, cs) all(vapply(cs, function(c1) lue_par_lecteurs_112(t, c1), NA)), names(ligne_112), ligne_112))),
                   vapply(c("contrats", "affiliations"), function(t) "date_saisie_fin" %in%
                            Filter(function(q) q$table == t, ns$parties_ligne())[[1L]]$colonnes, NA)),
              list(sort(strsplit(def_112$tables[def_112$code == "D02b"], ";", fixed = TRUE)[[1L]], method = "radix"),
                   sort(strsplit(def_112$tables[def_112$code == "D02b"], ";", fixed = TRUE)[[1L]], method = "radix"),
                   "date_saisie_fin", TRUE, c(contrats = TRUE, affiliations = TRUE)))
# C112-8 (statique) : (a) restrictions contrôlées de P3 (.LUES_SINISTRE_P3, sortie par un sinistre ;
# partie de fin de contrats, sortie par la fin) incluses dans les colonnes lues par P3 ; (b) les
# éléments de S2 (champ s2 vrai) des constructeurs portent `lues` = colonnes_lues() du poste : tous
# ceux de .lectures_contrats() (P3) et, depuis #171 (C171-1 ; assertion transitoire de #112
# renversée), tous ceux de .lectures_dossiers() (P1, P2 ; contrats : id_contrat, nature_contrat),
# aucun ne valant NULL ; (c) catalogue$lectures n'est lu que par .valider_catalogue(), colonnes_lues()
# et postes_a_arreter() (énumération des postes, colonnes par colonnes_lues()). lecture_unites()
# sans `lues` garde la ligne entière (C90-5, plus haut, inchangé).
v_112 <- b2_vue(bR_112, A1)
pop_112 <- ns$.population_p3(v_112, ns$.gs_deces_p3(v_112), p_c1)
lues_112 <- function(l) {
  l <- Filter(function(x) !identical(x$s2, FALSE), l)
  stats::setNames(lapply(l, function(x) x$lues), vapply(l, `[[`, "", "table"))
}
lit_112 <- function(poste, t) ns$colonnes_lues(cat_112, "deces", poste, t, ns$parties_ligne())
l3_112 <- lues_112(ns$.lectures_contrats(v_112, pop_112, as.numeric(A1), "prospective_prime_pure", ns$.lues_p3(cat_112)))
l1_112 <- lues_112(ns$.lectures_dossiers(v_112, ns$etats_a_date(v_112, "deces", "engagement"), TRUE,
                                         function(t) lit_112(P1, t)))
lisent_lectures_112 <- Filter(function(n) is.function(ns[[n]]) && any(grepl("$lectures", deparse(ns[[n]]), fixed = TRUE)),
                              sort(ls(ns, all.names = TRUE), method = "radix"))
# Avant #171 (008ec3f) : éléments de P1 autres que contrats NULL ; P1 et P2, un seul élément non NULL.
l2_112 <- lues_112(ns$.lectures_dossiers(v_112, ns$etats_a_date(v_112, "deces", "engagement"), TRUE,
                                         function(t) lit_112(P2, t)))
verifier_egal("#112 et #171 C112-8 (statique) : .LUES_SINISTRE_P3 et partie de fin de contrats incluses dans les colonnes lues par P3 ; lues des éléments S2 : P3, colonnes_lues() de chaque table ; P1 et P2, colonnes_lues() de chaque table, aucun NULL (contrats : id_contrat, nature_contrat) ; catalogue$lectures lu par .valider_catalogue(), colonnes_lues() et postes_a_arreter() seules",
              list(all(ns$.LUES_SINISTRE_P3 %in% lit_112(P3, "sinistres")),
                   all(Filter(function(q) q$table == "contrats", ns$parties_ligne())[[1L]]$colonnes %in% lit_112(P3, "contrats")),
                   names(l3_112), all(unlist(Map(function(t, x) identical(x, lit_112(P3, t)), names(l3_112), l3_112))),
                   names(l1_112), l1_112[["contrats"]],
                   all(unlist(Map(function(t, x) identical(x, lit_112(P1, t)), names(l1_112), l1_112))),
                   all(unlist(Map(function(t, x) identical(x, lit_112(P2, t)), names(l2_112), l2_112)))),
              list(TRUE, TRUE, c("contrats", "assures", "sinistres", "dossiers", "dossiers", "evenements", "cotisations"), TRUE,
                   c("dossiers", "sinistres", "evenements", "evenements", "prestations", "beneficiaires", "contrats",
                     "affiliations", "famille"),
                   c("id_contrat", "nature_contrat"), TRUE, TRUE))
# m4 : tout élément de S2 qui porte `lues` en porte au moins une colonne (un `lues` vide retirerait
# en silence toute hypothèse de la ligne) ; depuis #171, aucun élément S2 de P1 ni de P2 ne vaut
# NULL (avant, 008ec3f : un seul non NULL, contrats, pour chacun).
non_vide_112 <- function(l) all(vapply(Filter(Negate(is.null), l), function(x) length(x) > 0L, NA))
verifier_egal("#112 et #171 C112-8 : `lues` non vide pour tout élément S2 qui le porte ; aucun élément S2 NULL (P3 : 7, dont dossiers et evenements des sinistres iad, #423 ; P1 et P2 : 9)",
              list(non_vide_112(l3_112), length(Filter(Negate(is.null), l3_112)), non_vide_112(l1_112),
                   length(Filter(Negate(is.null), l1_112)), non_vide_112(l2_112), length(Filter(Negate(is.null), l2_112)),
                   any(vapply(c(l1_112, l2_112), is.null, NA))),
              list(TRUE, 7L, TRUE, 9L, TRUE, 9L, FALSE))
verifier_egal("#112 C112-8 (statique) : catalogue$lectures lu par .valider_catalogue(), colonnes_lues() et postes_a_arreter() seules (seule dérivation des colonnes lues par un poste), et par la seconde dérivation par famille lectrice (.familles_lectures(), colonnes_lues_famille() ; ADR 0013, point 21, #259)",
              lisent_lectures_112, c(".familles_lectures", ".valider_catalogue", "colonnes_lues", "colonnes_lues_famille",
                                     "postes_a_arreter"))

section("garde par colonnes de S2 étendue à toutes les lignes lues de P1 et P2 (#171 ; spécification de B2, § 5.8, erratum v1.0.24)")
# Spécification de B2, § 5.8, erratum v1.0.24, « Colonnes lues » (visa M780, V6 (b), V8 (a)) : la
# garde vaut pour toute ligne lue par S2 de P1 et de P2, chaque élément de .lectures_dossiers()
# portant `lues` = colonnes_lues() du poste (C112-8, plus haut). C171-1 : plus haut (#112). Base
# b0_112 (DO1 au capital fixé, paiement PR1 de 10 000 au 2024-10-01), D02a sous H.
# Garde au niveau de la fonction : D02a de R7 (période d'une prestation) n'est pas atteignable par
# la base en v1 (R7 inatteignable en décès : retour 0b-2, corrections au plan, P2) ; l'entrée de
# vue$hypotheses est injectée. D02a sur prestations, colonnes debut_periode et fin_periode (non
# lues par P1 ni P2, lectures.csv), ligne de PR1 : DO1 sans code. Avant (008ec3f) : "D02a" pour P1
# et P2 (ligne entière). Contre-témoin, D02a sur date_reglement (lue) : "D02a" avant comme après.
v_171 <- ns$vue_a_date(b0_112, A1, plan_112("D02a")$donnees, p_c1$conventions)
s2_171 <- function(colonnes, poste) {
  w <- v_171
  w$hypotheses <- c(w$hypotheses, list(list(motif = "D02a", referentiel = "comptes_sociaux", poste = "tous", valeur = "regle",
                                            table = "prestations", lignes = 1L, colonnes = colonnes)))
  et <- ns$etats_a_date(w, "deces", "engagement")
  l <- ns$.lectures_dossiers(w, et, FALSE, function(t) lit_112(poste, t))
  list(et$id_dossier, ns$hypotheses_vue_unites(w, "comptes_sociaux", poste, "engagement", nrow(et), l))
}
verifier_egal("#171 garde au niveau de la fonction (non atteignable par la base en v1) : D02a sur prestations.debut_periode et fin_periode (non lues), ligne de PR1 : DO1 sans code pour P1 et P2 (avant : D02a) ; contre-témoin, date_reglement (lue) : D02a",
              list(length(v_171$hypotheses), s2_171(c("debut_periode", "fin_periode"), P1), s2_171(c("debut_periode", "fin_periode"), P2),
                   s2_171("date_reglement", P1), s2_171("date_reglement", P2)),
              list(0L, list("DO1", ""), list("DO1", ""), list("DO1", "D02a"), list("DO1", "D02a")))
# Filtre de restitution de l'unité à montant nul (E18-1, E16-5 ; sortie_h de calculer_engagement(),
# s2_de("prestations")) soumis à la même garde, au niveau de la fonction : non atteignable par la
# base en v1 (R7 inatteignable en décès), l'entrée D02a de prestations est injectée dans
# vue$hypotheses avant l'appel de calculer_engagement(). DO1 au solde au plus nul (paiement PR1
# de 200 000, au-delà du capital), plan recommandees, D02a sous H. D02a sur debut_periode et
# fin_periode (non lues) : DO1 n'est pas restitué. Avant (008ec3f) : DO1 restitué à 0,
# jugement_expert, D02a, pour P1 et P2. Contre-témoin, date_reglement (lue) : DO1 restitué à 0,
# jugement_expert, D02a, avant comme après.
cp_171 <- ns$canoniser_plan(plan_112("D02a"))
rt_171 <- ns$resoudre_tables(cp_171$tables, tid, ns$.usages_exiges(ns$.postes_plan(cp_171, cat_112), cp_171, cat_112))
nul_171 <- function(b, colonnes, poste) {
  v <- ns$vue_a_date(b, cp_171$arrete, cp_171$donnees, cp_171$conventions)
  v$hypotheses <- c(v$hypotheses, list(list(motif = "D02a", referentiel = "comptes_sociaux", poste = "tous", valeur = "regle",
                                            table = "prestations", lignes = 1L, colonnes = colonnes)))
  d <- ns$calculer_engagement(v, cp_171, rt_171$tables, cat_112, "deces", poste)$dossiers
  d <- d[d$referentiel == "comptes_sociaux", , drop = FALSE]
  if (nrow(d) == 0L) "aucun dossier" else list(d$id_dossier, d$statut_resultat, d$hypotheses_defaut, d$montant)
}
bS_171 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 200000))
bSn_171 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 200000), qualite = "non_identifie")
verifier_egal("#171 filtre de restitution de l'unité à montant nul (E18-1, E16-5), au niveau de la fonction (non atteignable par la base en v1) : DO1 au solde au plus nul, D02a sur prestations.debut_periode et fin_periode (non lues) : DO1 non restitué pour P1 et P2 (avant : restitué à 0, jugement_expert, D02a) ; contre-témoin, date_reglement (lue) : restitué à 0, jugement_expert, D02a",
              list(nul_171(bS_171, c("debut_periode", "fin_periode"), P1), nul_171(bSn_171, c("debut_periode", "fin_periode"), P2),
                   nul_171(bS_171, "date_reglement", P1), nul_171(bSn_171, "date_reglement", P2)),
              list("aucun dossier", "aucun dossier", list("DO1", "jugement_expert", "D02a", 0), list("DO1", "jugement_expert", "D02a", 0)))
# C171-2 (contre-témoin, base S4) : mise à jour EVX de DO1, effet 2024-06-01 avant la survenance,
# saisie 2025-04-01 (R13, date substituée) ; D02a sous H sur evenements.date_effet, colonne lue par
# P1 et P2 : les quatre méthodes gardent D02a, aux montants de C171-1. Identique avant (008ec3f).
ev13_171 <- function(b) {
  e <- b$evenements[1L, ]
  e$id_evenement <- "EVX"; e$type_evenement <- "mise_a_jour"; e$montant <- NA_real_
  e$date_effet <- D("2024-06-01"); e$date_saisie <- D("2025-04-01")
  b$evenements <- rbind(b$evenements, e)
  b
}
verifier_egal("#171 C171-2 (contre-témoin) : D02a de R13 sur evenements.date_effet (lue par P1 et P2) : capital_dossier, capital_dossier_reglement, capital_revalorise et capital_revalorise_reglement jugement_expert, D02a, 94 555,8158688524 ; 94 742,3369302924 ; 93 619,6196721311 ; 114 995,003530171",
              list(dossier_112(ev13_171(b0_112), plan_112("D02a"), P1)[1:4],
                   dossier_112(ev13_171(b0_112), plan_112("D02a", q = p_alt), P1)[1:4],
                   dossier_112(ev13_171(b0n_112), plan_112("D02a"), P2)[1:4],
                   dossier_112(ev13_171(b0n_112), plan_112("D02a", q = p_alt), P2)[1:4]),
              list(list("DO1", "jugement_expert", "D02a", 94555.8158688524),
                   list("DO1", "jugement_expert", "D02a", 94742.3369302924),
                   list("DO1", "jugement_expert", "D02a", 93619.6196721311),
                   list("DO1", "jugement_expert", "D02a", 114995.003530171)),
              tolerance = EPS)
# C171-3 (limite (ii) du bloc « Colonnes lues », V8 (a), M780 ; échec attendu, #210) : base S6,
# instruction de SI1 au 2024-08-15, avant sa déclaration (R10) ; D02a sous H tient date_declaration
# et date_instruction pour inconnues. Au capital fixé, ni capital_dossier ni capital_revalorise ne
# les lisent, mais lectures.csv, tenu par poste, les compte pour P1 et P2 : DO1 reste
# jugement_expert, D02a (008ec3f et après #171). Comportement visé : capital_dossier exact, sans
# code, 94 555,8158688524 ; capital_dossier_reglement sans code ; capital_revalorise exact, sans
# code, 93 619,6196721311 ; capital_revalorise_reglement arrêté (parametre_non_determine), avant
# comme après.
r10_171 <- function(b) { b$sinistres$date_instruction <- D("2024-08-15"); b }
attendu_echec("#171 C171-3 limite : D02a de R10 sur sinistres.date_declaration et date_instruction, capital fixé : DO1 sans code (capital_dossier exact 94 555,8158688524 ; capital_dossier_reglement sans code ; capital_revalorise exact 93 619,6196721311 ; capital_revalorise_reglement arrêté parametre_non_determine) (aujourd'hui : jugement_expert, D02a)", "#210",
              { cd <- dossier_112(r10_171(b0_112), plan_112("D02a"), P1)
                cdr <- dossier_112(r10_171(b0_112), plan_112("D02a", q = p_alt), P1)
                cr <- dossier_112(r10_171(b0n_112), plan_112("D02a"), P2)
                r <- calculer_provisions(r10_171(b0n_112), plan_112("D02a", q = p_alt), tid)$provisions
                crr <- r[r$poste == P2 & r$referentiel == "comptes_sociaux" & r$segmentation == "ensemble", , drop = FALSE]
                identical(cd[1:3], list("DO1", "exact", "")) && isTRUE(abs(cd[[4L]] - 94555.8158688524) <= EPS * 94555.8158688524) &&
                  identical(cdr[c(1L, 3L)], list("DO1", "")) &&
                  identical(cr[1:3], list("DO1", "exact", "")) && isTRUE(abs(cr[[4L]] - 93619.6196721311) <= EPS * 93619.6196721311) &&
                  identical(list(crr$statut_calcul, crr$motif_arret), list("arrete", "parametre_non_determine")) })
# C171-4 (M722, critère (i) ; spécification `donnees` v1.9, § 9.4, erratum 1.9.5) : les motifs dont
# l'hypothèse est appliquée par la vue, .MOTIFS_HYPOTHESE_VUE_COMMUNE (`donnees`, règle du plan) et
# .MOTIFS_HYPOTHESE_VUE (`engagement`, détection S2), désignent le même ensemble : invariant déjà
# vrai à 008ec3f ; garde de non-régression (M722, critère (i)).
# C171-5 (V3 (c), base S8) : C174-12, plus bas, et test statique C174-14 de tests/unitaires/engagement.R
# (D02a, seul motif de .MOTIFS_HYPOTHESE_VUE qui admet garanties_souscrites). C174-12 reste
# discriminant sous la garde étendue : date_effet de garanties_souscrites est dans l'emprise de
# D02a et lue par P1, seul le champ s2 FALSE de la ligne l'écarte de S2.
verifier_egal("#171 C171-4 : .MOTIFS_HYPOTHESE_VUE_COMMUNE et .MOTIFS_HYPOTHESE_VUE égaux (D02a, D02b, D03g)",
              list(sort(ns$.MOTIFS_HYPOTHESE_VUE_COMMUNE, method = "radix"), sort(ns$.MOTIFS_HYPOTHESE_VUE, method = "radix")),
              list(c("D02a", "D02b", "D03g"), c("D02a", "D02b", "D03g")))

section("plus petit identifiant en cause : arrêts et refus de P1 et P2 indépendants de l'ordre des lignes (critère (4.14), #176)")
# Spécification de B2, § 6.2, « Identifiant publié » : tout identifiant et tout motif publiés par un
# arrêt ou un refus de `engagement` sont ceux du plus petit dossier en cause (tri radix), quel que
# soit l'ordre des lignes de `dossiers`. Base construite, A = 2025-12-31 ; « avant » mesuré à
# ca84b9e, lignes de `dossiers` en ordre inverse (le premier rencontré : DOR5B, DOR3, DOR5B,
# DOR5B et, pour le motif, affiliation_non_determinee). Un arrêt n'a ni montant ni total.
inv_dossiers <- function(b) { b$dossiers <- b$dossiers[rev(seq_len(nrow(b$dossiers))), , drop = FALSE]; b }
deux_ordres <- function(b, plan, poste = P1) {
  lapply(list(b, inv_dossiers(b)), function(x) arret_90(calculer_provisions(x, plan, tid), poste))
}
ev_sin <- function(b, id, k, effet, saisie) {
  b <- ev_90(b, id, paste0("DOR", k), effet, saisie)
  b$evenements$id_sinistre[b$evenements$id_evenement == id] <- paste0("SIR", k)
  b
}
# partition non déterminée : critère sans_evenement (12 mois), DOR5A et DOR5B déclarés avant leur
# survenance (R9) sans instruction, chacun avec une mise à jour datée avant la survenance
# (R13 sans valeur substituée) : dates d'événements inconnues sous D02a H, P1 et P2 arrêtés
b_176p <- base
for (k in c("5A", "5B")) {
  i_s <- b_176p$sinistres$id_sinistre == paste0("SIR", k)
  b_176p$sinistres$date_declaration[i_s] <- D("2024-06-01")
  b_176p$sinistres$date_instruction[i_s] <- as.Date(NA)
  b_176p <- ev_sin(b_176p, paste0("EVX", k), k, "2024-05-01", "2025-02-01")
}
p_176p <- d02a_h(p_se, TRUE)
p_176p$donnees$seuils$d07b_mois <- SEUIL_D07B_REFERENCE
verifier_egal("(4.14) #176, partition non déterminée (sans_evenement, D02a H) de DOR5A et DOR5B : P1 et P2 arrêtés (parametre_non_determine, DOR5A), lignes de dossiers en ordre direct comme en ordre inverse (avant : DOR5B en ordre inverse)",
              c(deux_ordres(b_176p, p_176p, P1), deux_ordres(b_176p, p_176p, P2)),
              rep(list(list("parametre_non_determine", "DOR5A")), 4L))
# date du sinistre tenue pour inconnue : SIR1 et SIR3 déclarés avant leur survenance (R9), D02a H
# (partition déterminée : critère beneficiaire_non_identifie)
b_176d <- base
for (k in c("1", "3")) b_176d$sinistres$date_declaration[b_176d$sinistres$id_sinistre == paste0("SIR", k)] <- D("2024-06-01")
verifier_egal("(4.14) #176, survenance de SIR1 et SIR3 inconnue (R9, D02a H) : P1 arrêté (parametre_non_determine, DOR1), lignes de dossiers en ordre direct comme en ordre inverse (avant : DOR3 en ordre inverse)",
              deux_ordres(b_176d, d02a_h(p_c1, TRUE)), rep(list(list("parametre_non_determine", "DOR1")), 2L))
# arrêt né du calcul : salaire de AFR5A manquant (D03c conserver : assiette_non_determinee) ;
# AFR5C, copie de AFR5B, couvre aussi la survenance (affiliation_non_determinee) : le motif publié
# est celui du plus petit dossier arrêté, DOR5A (m37)
b_176m <- base
b_176m$affiliations$salaire_reference[b_176m$affiliations$id_affiliation == "AFR5A"] <- NA_real_
b_176m$affiliations <- rbind(b_176m$affiliations, transform(b_176m$affiliations[b_176m$affiliations$id_affiliation == "AFR5B", ],
                                                          id_affiliation = "AFR5C"))
p_176m <- p_c1
p_176m$donnees$exclusions <- excl_x("D03c", "aucune")
verifier_egal("(4.14) #176, m37 : DOR5A sans salaire (assiette_non_determinee) et DOR5B à deux affiliations (affiliation_non_determinee) : P1 arrêté, motif et identifiant du plus petit dossier (assiette_non_determinee, DOR5A), lignes de dossiers en ordre direct comme en ordre inverse (avant : affiliation_non_determinee, DOR5B en ordre inverse)",
              deux_ordres(b_176m, p_176m), rep(list(list("assiette_non_determinee", "DOR5A")), 2L))
# année de taux_par_annee absente : refus plan_incomplet qui nomme l'année et le plus petit dossier
p_176a <- p_c1
p_176a$revalorisation$capital_deces$taux_par_annee <- c(`2025` = 0.024)
refus_176a <- function(b) {
  e <- tryCatch({ calculer_provisions(b, p_176a, tid); NULL }, refus_provie = function(e) e)
  list(e$motif, e$identifiants, grepl("2024 (plus petit dossier : DOR1)", conditionMessage(e), fixed = TRUE))
}
verifier_egal("(4.14) #176, taux_par_annee sans 2024 (survenance de tous les dossiers en 2024) : refus plan_incomplet, année 2024 et plus petit dossier DOR1, lignes de dossiers en ordre direct comme en ordre inverse (avant : DOR5B en ordre inverse)",
              list(refus_176a(base), refus_176a(inv_dossiers(base))), rep(list(list("plan_incomplet", "DOR1", TRUE)), 2L))
# montants identiques : base sans défaut, P1 et P2 égaux en ordre direct et en ordre inverse
verifier_egal("(4.14) #176, base sans défaut : montants de P1 et de P2 identiques en ordre direct et en ordre inverse des lignes de dossiers",
              lapply(list(base, inv_dossiers(base)), function(b) {
                r <- calculer_provisions(b, p_c1, tid)
                list(cel_x(r, P1)$montant, cel_x(r, P2)$montant) }),
              rep(list(list(337225.959101369779, 103936)), 2L), tolerance = EPS)

section("extrapolation de mortalite_tarif sous derniere_valeur : statut et trace (critère (4.8), § 5.8, S3, #91)")
# Cas T8 du § 7.4 de bout en bout : base de P3 (b2_base_p3()) avec date_terme de CT2 au
# 2028-01-01, A = 2025-01-01, plan b2_plan() complété de la section donnees du plan
# recommandees de la base construite ; valeurs mesurées le 12/11/2026 (avant #91 : P3
# 7 473,9357625788 exact, trois lignes d'indicateurs).
A_t8 <- D("2025-01-01")
b_t8 <- b2_base_p3()
b_t8$contrats$date_terme[1L] <- D("2028-01-01")
plan_t8 <- function(hors) {
  p <- b2_plan(tb, A_t8)
  p$donnees <- b2_plan_reference("recommandees", A_t8, tb)$donnees
  p$tables$mortalite_tarif$hors_axes <- hors
  p
}
cel_t8 <- function(r) r$provisions[r$provisions$poste == "provision_mathematique_temporaire_deces" &
                                     r$provisions$segmentation == "ensemble", , drop = FALSE]
r_t8 <- calculer_provisions(b_t8, plan_t8("derniere_valeur"), tid)
verifier_egal("(4.8) T8 (b) de bout en bout : P3 7 473,9357625788, jugement_expert (avant : exact) ; indicateurs tarif_vie, A132_1, A132_1, puis la ligne hors_axes_derniere_valeur (valeur_retenue 1, depassement TRUE, valeurs=43)",
              list(cel_t8(r_t8)$montant, cel_t8(r_t8)$statut_resultat, r_t8$indicateurs$regle,
                   r_t8$indicateurs$valeur_retenue[4L], r_t8$indicateurs$depassement[4L], r_t8$indicateurs$detail[4L]),
              list(7473.9357625788, "jugement_expert", c("tarif_vie", "A132_1", "A132_1", "hors_axes_derniere_valeur"), 1, TRUE,
                   "usage=mortalite_tarif;identifiant=mortalite_fictive_b2;id_contrat=CT2;axe=age;valeurs=43"), tolerance = EPS)
verifier_egal("(4.8) T8 (a) de bout en bout, hors_axes = refus : P3 arrêté (hors_axes), aucune ligne hors_axes_derniere_valeur ; (c) témoin T1 sous derniere_valeur : 4 786,6205305652 exact, aucune ligne",
              { r_a <- calculer_provisions(b_t8, plan_t8("refus"), tid)
                r_c <- calculer_provisions(b2_base_p3(), plan_t8("derniere_valeur"), tid)
                list(cel_t8(r_a)$statut_calcul, cel_t8(r_a)$motif_arret, sum(r_a$indicateurs$regle == "hors_axes_derniere_valeur"),
                     cel_t8(r_c)$montant, cel_t8(r_c)$statut_resultat, sum(r_c$indicateurs$regle == "hors_axes_derniere_valeur")) },
              list("arrete", "hors_axes", 0L, 4786.6205305652, "exact", 0L), tolerance = EPS)
verifier("(4.8) une seule implémentation : la chaîne hors_axes_derniere_valeur n'apparaît qu'une fois dans le code de R/ (hors commentaires), dans indicateur_hors_axes(), définie une fois, dans R/tables.R, et appelée par provisions_individuelles()",
         local({
           fichiers <- list.files(file.path(racine, "R"), pattern = "\\.R$", full.names = TRUE)
           chaines <- unlist(lapply(fichiers, function(f) {
             d <- utils::getParseData(parse(f, keep.source = TRUE, encoding = "UTF-8"))
             s <- d$text[d$token == "STR_CONST"]
             rep(basename(f), sum(s %in% c("\"hors_axes_derniere_valeur\"", "'hors_axes_derniere_valeur'")))
           }))
           defs <- unlist(lapply(fichiers, function(f) {
             if (any(grepl("^indicateur_hors_axes <- function", readLines(f, warn = FALSE)))) basename(f) else NULL
           }))
           dans <- function(f, x) grepl(x, paste(deparse(f), collapse = "\n"), fixed = TRUE)
           identical(chaines, "tables.R") && identical(defs, "tables.R") &&
             dans(ns$indicateur_hors_axes, "\"hors_axes_derniere_valeur\"") &&
             dans(ns$provisions_individuelles, "indicateur_hors_axes(")
         }))

section("#83 : D10b à l'arrêté, exception de la règle 1 (critère (4.4), § 5.3 ; spécification `donnees` v1.9, § 9.3, C83-1 et C83-2)")
# C83-1 : l'échec attendu de #83 (T6, § 9.8) passe, marque retirée
verifier("C83-1, (4.4) GSC1 d'effet au 2026-03-01, A = 2025-12-31, sans déclaration : D10b signalé et exigé (declarations_requises), refus declaration_manquante",
         local({
           v <- b2_vue(b_ge, A1, p_c1$donnees, p_c1$conventions)
           any(v$bilan$signalements$code == "D10b") && any(v$bilan$declarations_requises$motif == "D10b") &&
             identical(motif_de(calculer_provisions(b_ge, p_c1, tid)), "declaration_manquante")
         }))
# (poste maintien_garantie_deces, #414, écarté : ses arrêts sont testés dans base_construite_maintien.R)
cel_83 <- function(r) {
  x <- r$provisions[r$provisions$segmentation == "ensemble" & r$provisions$poste != POSTE_MAINTIEN, , drop = FALSE]
  pr <- r$fiche$parametres_retenus$postes
  ida <- vapply(x$poste, function(po) {
    if (po == "total") return("-")
    i <- ns$lire_liste(charToRaw(pr$parametres[pr$poste == po]))$identifiant_arret
    if (is.null(i)) "-" else i
  }, "", USE.NAMES = FALSE)
  paste(x$poste, x$statut_calcul, x$motif_arret, ida)
}
r_83x <- calculer_provisions(b_ge, plan_d10b(d10b("exclure", "conserver", "conserver", "conserver")), tid)
verifier_egal("C83-2, conserver : P1 et P2 arrêtés parametre_non_determine (identifiant DOR1), total arrêté ; P3 calculé, 3 710,67098199391 (inchangé) ; tardifs arrêté garantie_non_determinee (DOR1, garantie invisible : cause de la reconstitution, § A.7 de B3, #259)",
              list(cel_83(r_83c), r_83c$provisions$montant[r_83c$provisions$poste == P3 & r_83c$provisions$segmentation == "ensemble"]),
              list(c("capitaux_non_reclames arrete parametre_non_determine DOR1",
                     paste("provision_mathematique_temporaire_deces calcule NA -"),
                     "sinistres_declares_non_regles arrete parametre_non_determine DOR1",
                     "tardifs arrete garantie_non_determinee DOR1",
                     "total arrete poste_arrete:capitaux_non_reclames;maintien_garantie_deces;sinistres_declares_non_regles;tardifs -"), 3710.67098199391),
              tolerance = EPS)
verifier_egal("C83-2, exclure pour engagement : P1 = P2 = 0 calculés, aucun dossier ; exclusion D10b (engagement, exclure) de cinq lignes et cinq dossiers ; enjeu D10b de engagement non nul sur les cinq dossiers (capital_fixe 300 000, ensemble)",
              { pv <- r_83x$provisions[r_83x$provisions$segmentation == "ensemble", ]
                ex <- r_83x$donnees$exclusions
                en <- r_83x$donnees$enjeu
                en <- en[en$motif == "D10b" & en$famille == "engagement" & en$poste == "ensemble" & en$garantie == "ensemble" &
                           en$composante == "capital_fixe", ]
                list(pv$montant[pv$poste %in% c("sinistres_declares_non_regles", "capitaux_non_reclames")],
                     pv$statut_calcul[pv$poste %in% c("sinistres_declares_non_regles", "capitaux_non_reclames")], nrow(r_83x$dossiers),
                     with(ex[ex$motif == "D10b" & ex$famille == "engagement", ], paste(action, nombre_lignes, nombre_dossiers)),
                     en$montant, en$nombre_dossiers) },
              list(c(0, 0), c("calcule", "calcule"), 0L, "exclure 5 5", 3e5, 5L), tolerance = 0)
# C83-12 (spécification `donnees` v1.9, § 4.2, note v1.9.2, et § 9.3, bloc « Erratum 1.9.2 »,
# (iv)) : axe garantie de l'enjeu d'un dossier dont la garantie souscrite n'est pas retenue, lu
# sur la version extraite (GSC1, deces) : rangée deces de l'enjeu D10b (engagement, ensemble)
verifier_egal("C83-12, exclure pour engagement : enjeu D10b de engagement, rangée deces (poste ensemble) : paiements_cumules 40 000, capital_fixe 300 000, cinq dossiers, cause NA",
              { en <- r_83x$donnees$enjeu
                en <- en[en$motif == "D10b" & en$famille == "engagement" & en$poste == "ensemble" & en$garantie == "deces" &
                           en$composante %in% c("paiements_cumules", "capital_fixe"), ]
                list(en$composante, en$montant, en$nombre_dossiers, en$cause) },
              list(c("paiements_cumules", "capital_fixe"), c(4e4, 3e5), c(5L, 5L), c(NA_character_, NA_character_)), tolerance = 0)
detecte_d10b <- function(b, a) {
  v <- b2_vue(b, a, p_c1$donnees, p_c1$conventions)
  s <- v$bilan$signalements[v$bilan$signalements$code == "D10b", ]
  nrow(s) == 1L && s$identifiants == "DOR1;DOR3;DOR4;DOR5A;DOR5B" &&
    setequal(v$bilan$declarations_requises$cle[v$bilan$declarations_requises$motif == "D10b"], ns$FAMILLES_CALCUL)
}
b_ge2 <- base
b_ge2$garanties_souscrites$date_effet[1L] <- D("2025-01-01")
verifier("(4.4) témoins : D10b détecté (signalement, 5 dossiers DOR1;DOR3;DOR4;DOR5A;DOR5B ; exclusion exigée pour chaque famille) pour GSC1 d'effet au 2026-03-01 à A = 2026-03-31, et d'effet au 2025-01-01 à A = 2025-12-31",
         detecte_d10b(b_ge, D("2026-03-31")) && detecte_d10b(b_ge2, A1))
# Aucun poste calculé sur une garantie invisible ou inconnue sans arrêt ni signalement, aucune
# erreur interne (§ 9.3 (1) et (2)) : CTC1 d'effet au 2026-03-01 (GSC1, d'effet au 2020-01-01,
# masquée par son contrat ; D10b non détecté) ; D11a (sinistres hors couverture) déclaré : sous
# conserver, P1 et P2 arrêtés parametre_non_determine (DOR1 ; avant #83 : 0, en silence),
# parente_posterieure sur garanties_souscrites, affiliations et cotisations ; sous exclure de D11a
# pour engagement, sinistres exclus (cascade aux dossiers), P1 = P2 = 0
r_ct <- lapply(list(conserver = d11a("conserver", "conserver", "conserver", "conserver"),
                    exclure = d11a("exclure", "conserver", "conserver", "conserver")),
               function(x) calculer_provisions(b_ct, plan_d10b(x), tid))
verifier_egal("#83, contrat d'effet postérieur à A : sous conserver (D11a), P1 et P2 arrêtés parametre_non_determine (DOR1), parente_posterieure sur GSC1, AFR1;AFR3;AFR4;AFR5A;AFR5B et COC1;COC2 ; sous exclure (D11a, engagement), P1 et P2 calculés",
              list(cel_83(r_ct$conserver)[c(1L, 3L)],
                   with(r_ct$conserver$donnees$controles[r_ct$conserver$donnees$controles$code == "parente_posterieure", ], paste(table, identifiants)),
                   cel_83(r_ct$exclure)[c(1L, 3L)], motif_de(calculer_provisions(b_ct, p_c1, tid))),
              list(c("capitaux_non_reclames arrete parametre_non_determine DOR1", "sinistres_declares_non_regles arrete parametre_non_determine DOR1"),
                   c("garanties_souscrites GSC1", "affiliations AFR1;AFR3;AFR4;AFR5A;AFR5B", "cotisations COC1;COC2"),
                   c("capitaux_non_reclames calcule NA -", "sinistres_declares_non_regles calcule NA -"), "declaration_manquante"))
# Garantie de date d'effet manquante (D03i, inconnue) : ses dossiers restent dans la vue
# (exception) ; sous conserver de D03i, arrêt D03i (M703, M704) ; sous exclure de D03i pour
# engagement, la garantie exclue sort ses dossiers de la population (couverture exclue étendue
# aux lignes non retenues, dossiers_garantie_invisible()) : P1 = P2 = 0, comme avant #83
b_gi <- base
b_gi$garanties_souscrites$date_effet[1L] <- as.Date(NA)
d03i <- function(...) stats::setNames(list(...), rep("D03i", length(list(...))))
r_gi_x <- calculer_provisions(b_gi, plan_d10b(d03i("exclure", "conserver", "conserver", "conserver")), tid)
# C83-8 : enjeu des composantes 1 et 2 de D03i (engagement, ensemble) NA, cause
# visibilite_non_determinee (garantie de visibilité non déterminée : rattachement non déterminé)
verifier_egal("C83-8, #83, GSC1 d'effet manquant (D03i) à A : sous conserver, P1 et P2 arrêtés D03i ; sous exclure pour engagement, P1 et P2 calculés (0), sans arrêt parametre_non_determine ; enjeu D03i (engagement, ensemble, ensemble) de paiements_cumules et capital_fixe NA, cause visibilite_non_determinee",
              list(cel_83(calculer_provisions(b_gi, plan_d10b(d03i("conserver", "conserver", "conserver", "conserver")), tid))[c(1L, 3L)],
                   cel_83(r_gi_x)[c(1L, 3L)],
                   { en <- r_gi_x$donnees$enjeu
                     en <- en[en$motif == "D03i" & en$famille == "engagement" & en$poste == "ensemble" & en$garantie == "ensemble" &
                                en$composante %in% c("paiements_cumules", "capital_fixe"), ]
                     list(en$composante, en$montant, en$cause) }),
              list(c("capitaux_non_reclames arrete D03i -", "sinistres_declares_non_regles arrete D03i -"),
                   c("capitaux_non_reclames calcule NA -", "sinistres_declares_non_regles calcule NA -"),
                   list(c("paiements_cumules", "capital_fixe"), c(NA_real_, NA_real_),
                        c("visibilite_non_determinee", "visibilite_non_determinee"))))
# À l'arrêté égal à l'extraction (vue totale) : GSC1 visible, D10b détecté, aucun
# parente_posterieure ; sous conserver, P1 et P2 calculés sur la version extraite ; sous exclure,
# 0 ; sans déclaration, declaration_manquante (taux de revalorisation 2026 ajouté au plan)
p_ext <- p_c1
p_ext$revalorisation$capital_deces$taux_par_annee[["2026"]] <- p_ext$revalorisation$capital_deces$taux_par_annee[["2025"]]
E_ge <- D("2026-03-31")
r_ext <- lapply(list(conserver = d10b("conserver", "conserver", "conserver", "conserver"),
                     exclure = d10b("exclure", "exclure", "exclure", "exclure")),
                function(x) calculer_provisions(b_ge, plan_d10b(x, E_ge, p_ext), tid))
verifier_egal("#83, A = extraction : aucun parente_posterieure ; conserver : P1 et P2 calculés (339 221,59765386011 et 104 551,07331506848) ; exclure : 0 ; sans déclaration : declaration_manquante",
              list(vapply(r_ext, function(r) sum(r$donnees$controles$code == "parente_posterieure"), 0L),
                   r_ext$conserver$provisions$montant[r_ext$conserver$provisions$segmentation == "ensemble" &
                                                        r_ext$conserver$provisions$poste %in% c("sinistres_declares_non_regles", "capitaux_non_reclames")],
                   motif_de(calculer_provisions(b_ge, plan_d10b(list(), E_ge, p_ext), tid))),
              list(c(conserver = 0L, exclure = 0L), c(104551.07331506848, 339221.59765386011), "declaration_manquante"),
              tolerance = EPS)
# zéros exacts par construction (cellules sans dossier : somme vide)
verifier_egal("#83, A = extraction : exclure : P1 et P2 à 0 exact",
              r_ext$exclure$provisions$montant[r_ext$exclure$provisions$segmentation == "ensemble" &
                                                 r_ext$exclure$provisions$poste %in% c("sinistres_declares_non_regles", "capitaux_non_reclames")],
              c(0, 0))

section("empreinte du code : constantes, fonctions, environnements exclus, en-tête (critères (4.2) et (4.3))")
e0 <- ns$empreinte_code()
modifier_ns <- function(nom, valeur) {
  unlockBinding(nom, ns)
  assign(nom, valeur, envir = ns)
  lockBinding(nom, ns)
}
plafond <- get(".PLAFOND_A132_1_AUTRE", envir = ns)
modifier_ns(".PLAFOND_A132_1_AUTRE", 0.99)
e_const <- ns$empreinte_code()
modifier_ns(".PLAFOND_A132_1_AUTRE", plafond)
e_const_retablie <- ns$empreinte_code()
f_orig <- get("somme_montants", envir = ns)
f_mod <- f_orig
body(f_mod) <- quote(sum(x))
modifier_ns("somme_montants", f_mod)
e_fct <- ns$empreinte_code()
modifier_ns("somme_montants", f_orig)
e_fct_retablie <- ns$empreinte_code()
verifier("(4.2) une constante modifiée (.PLAFOND_A132_1_AUTRE = 0,99) change l'empreinte, rétablie elle redonne l'initiale ; même critère pour le corps d'une fonction (somme_montants)",
         e_const != e0 && identical(e_const_retablie, e0) && e_fct != e0 && identical(e_fct_retablie, e0))
verifier("(4.2) .__NAMESPACE__. et .__S3MethodsTable__. hors de la liste sérialisée (.HORS_EMPREINTE_CODE) ; seuls environnements de l'espace de noms",
         identical(ns$.HORS_EMPREINTE_CODE, c(".__NAMESPACE__.", ".__S3MethodsTable__.")) &&
           setequal(Filter(function(n) is.environment(get(n, envir = ns)), ls(ns, all.names = TRUE)), ns$.HORS_EMPREINTE_CODE))
verifier("(4.3) octets 7 à 10 de serialize(version = 2L) : 00, majeur, mineur, correctif de la version de R",
         identical(serialize(list(), NULL, version = 2L)[7:10],
                   as.raw(c(0L, as.integer(R.version$major), as.integer(strsplit(R.version$minor, ".", fixed = TRUE)[[1L]])))))

section("calculer_provisions : lignes lues par unité, code de garantie refusé, population de P3 (#174, commit 2/2 ; erratum B2 v1.0.23 et v1.0.24, donnees 1.9.4 ; M780)")
# Critères C174 de l'avis d'actuary (0b-1 et brief de 2/2) ; bases de errata_criteres_0b1 : « b0 »
# capital fixé de DO1 et paiement de 10 000 ; « bR » dossier ouvert, capital reconstitué ; plan
# recommandees au 2025-12-31 (pA : alternatives). Par poste (P1, P2, P3) : montant, motif,
# identifiant d'arrêt ; postes_arretes de la ligne de refus_tables. Avant (9847b90) : mesures du
# brief (repli de #72 : arrêts sans identifiant ; sur-ensemble de P3).
P1_174 <- "sinistres_declares_non_regles"; P2_174 <- "capitaux_non_reclames"; P3_174 <- "provision_mathematique_temporaire_deces"
pA_174 <- b2_plan_reference("alternatives", A1, tb)
c174 <- function(b, p = p_c1) {
  r <- calculer_provisions(b, p, tid)
  pr <- r$provisions[r$provisions$segmentation == "ensemble", , drop = FALSE]
  pp <- r$fiche$parametres_retenus$postes
  un <- function(po) {
    x <- pp$parametres[pp$poste == po]
    id <- if (length(x)) ns$lire_liste(charToRaw(x))$identifiant_arret else NULL
    list(pr$montant[pr$poste == po], pr$motif_arret[pr$poste == po], if (is.null(id)) NA_character_ else id)
  }
  list(P1 = un(P1_174), P2 = un(P2_174), P3 = un(P3_174), postes_arretes = r$donnees$refus_tables$postes_arretes)
}
calc_174 <- function(m) list(m, NA_character_, NA_character_)
b0_174 <- b2_base_capital(paiements = data.frame(date = D("2024-10-01"), montant = 10000))
bR_174 <- b2_base_capital(capital = NA)
inc_174 <- within(b0_174, {
  garanties_souscrites <- rbind(garanties_souscrites, b2_tab("garanties_souscrites", id_garantie_souscrite = "GS2", id_contrat = "CT1",
    code_garantie = "incapacite", college = "ensemble", date_effet = D("2020-01-01"), type_assiette = "autre",
    type_franchise = "continue", regle_complement = "forfaitaire", periodicite_prestation = "mensuelle", terme_prestation = "echu",
    periodicite_cotisation = "annuelle"))
  parametres <- rbind(parametres, b2_tab("parametres", id_garantie_souscrite = "GS2", parametre = "franchise_jours", valeur = 30))
})
c2478 <- c174(inc_174)
verifier_egal("C174-1 : b0, garantie incapacite GS2 de CT1 de type_assiette refusé : ligne lue par aucune unité ; P1 94 555,8158688524, P2 = P3 = 0, postes_arretes NA (avant : P1 et P2 arrêtés hors_domaine sans identifiant)",
              c2478[c("P1", "postes_arretes")], list(P1 = calc_174(94555.8158688524), postes_arretes = NA_character_),
              tolerance = EPS)
# zéros exacts par construction (postes sans dossier : somme vide)
verifier_egal("C174-1 : P2 et P3 à 0 exact", c2478[c("P2", "P3")], list(P2 = calc_174(0), P3 = calc_174(0)))
c2481 <- c174(within(bR_174, parametres$valeur[4L] <- -0.25))
verifier_egal("C174-4 et C174-5 : majoration_enfant de GS1 négative (D09) : bR (DO1 ouvert, lit les paramètres de sa garantie) : P1 arrêté (D09, DO1), P2 = P3 = 0, postes_arretes P1 ; b0 (capital fixé, ne les lit pas) : P1 94 555,8158688524 (avant : trois postes arrêtés D09 sans identifiant)",
              list(c2481[c("P1", "postes_arretes")], c174(within(b0_174, parametres$valeur[4L] <- -0.25))[c("P1", "postes_arretes")]),
              list(list(P1 = list(NA_real_, "D09", "DO1"), postes_arretes = "deces/sinistres_declares_non_regles"),
                   list(P1 = calc_174(94555.8158688524), postes_arretes = NA_character_)), tolerance = EPS)
# zéros exacts par construction (postes sans dossier : somme vide)
verifier_egal("C174-4 : bR : P2 et P3 à 0 exact", c2481[c("P2", "P3")], list(P2 = calc_174(0), P3 = calc_174(0)))
c2485 <- c174(within(bR_174, parametres$valeur[2L] <- -67))
verifier_egal("C174-6 : bR, age_fin_garantie de GS1 négatif (nom non lu par P1 et P2 ; CT1 collectif sans cotisation, hors de la population de P3) : P1 86 604,672, P3 = 0, postes_arretes NA",
              c2485[c("P1", "postes_arretes")], list(P1 = calc_174(86604.672), postes_arretes = NA_character_), tolerance = EPS)
# zéro exact par construction (poste sans dossier : somme vide)
verifier_egal("C174-6 : bR : P3 à 0 exact", c2485["P3"], list(P3 = calc_174(0)))
bp3_174 <- b2_base_p3(periodicite = "annuelle", prime = 500)
pp_174 <- within(bp3_174, parametres$valeur[parametres$parametre == "prime_periodique"] <- -500)
c2490 <- c174(pp_174, pA_174)
verifier_egal("C174-7 : prime_periodique de GS2 négative (D09) : recommandees (prime pure, non lue) P3 664,23886243874 ; alternatives (prime déclarée, lue) P3 arrêté (D09, CT2)",
              list(c174(pp_174)$P3, c2490["P3"]),
              list(calc_174(664.23886243874), list(P3 = list(NA_real_, "D09", "CT2"))), tolerance = EPS)
# zéro exact par construction (poste sans dossier : somme vide)
verifier_egal("C174-7 : alternatives : P1 à 0 exact", c2490["P1"], list(P1 = calc_174(0)))
verifier_egal("C174-8 et C174-9 (inchangés) : parametres.parametre hors domaine : portée table, trois postes arrêtés hors_domaine ; extraction.type_organisme hors domaine : refus extraction_invalide",
              list(vapply(c174(within(bR_174, parametres$parametre[2L] <- "zzz"))[1:3], `[[`, "", 2L),
                   motif_de(calculer_provisions(within(b0_174, extraction$type_organisme <- "zzz"), p_c1, tid))),
              list(c(P1 = "hors_domaine", P2 = "hors_domaine", P3 = "hors_domaine"), "extraction_invalide"))
p4_174 <- p_c1
p4_174$donnees$seuils$d07b_mois <- 24L
p4_174$conventions$limite_age <- list(regle = "atteinte", age = "revolu")
b3c_174 <- b2_base_p3(cotisation = data.frame(debut = D("2025-07-01"), fin = D("2026-06-30"), montant = 1200))
c2501 <- c174(within(b0_174, garanties_souscrites$code_garantie[1L] <- "Deces"), p4_174)
b2501 <- c174(within(b3c_174, garanties_souscrites$code_garantie[2L] <- "Deces"), p4_174)
verifier_egal("C174-10 et C174-10 bis : code_garantie refusé (Deces) : de GS1 (DO1, CT1 collectif sans cotisation) : P1 arrêté (hors_domaine, DO1), P2 = P3 = 0 ; de GS3 (CT3, cotisation admise) : P3 arrêté (hors_domaine, CT3), P1 = P2 = 0 ; contre-mesures interdites : P1 0 ; P3 3 046,43211955517 (témoin 3 611,74718804832)",
              list(c2501["P1"], b2501["P3"], c174(b3c_174, p4_174)$P3[[1L]]),
              list(list(P1 = list(NA_real_, "hors_domaine", "DO1")), list(P3 = list(NA_real_, "hors_domaine", "CT3")), 3611.74718804832),
              tolerance = EPS)
# zéros exacts par construction (postes sans dossier : somme vide)
verifier_egal("C174-10 et C174-10 bis : postes non arrêtés à 0 exact", list(c2501[c("P2", "P3")], b2501[c("P1", "P2")]),
              list(list(P2 = calc_174(0), P3 = calc_174(0)), list(P1 = calc_174(0), P2 = calc_174(0))))
fin_174 <- function(b) within(b, { contrats$date_fin[contrats$id_contrat == "CT2"] <- D("2025-06-30")
  contrats$motif_fin[contrats$id_contrat == "CT2"] <- "resiliation_adherent"; contrats$date_saisie_fin[contrats$id_contrat == "CT2"] <- D("2025-07-01") })
verifier_egal("C174-11 et C174-11 bis : date de naissance de AS2 hors bornes (D02c) : CT2 résilié le 2025-06-30 (voie observée, hors de la population) : P3 calculé, 0 sans cotisation, 565,315068493151 avec CO1 (avant : arrêté D02c, CT2) ; CT2 en cours : arrêté (D02c, CT2), inchangé",
              list(c174(within(fin_174(b3c_174), assures$date_naissance[1L] <- D("1890-01-01")))$P3,
                   c174(within(bp3_174, assures$date_naissance[1L] <- D("1890-01-01")))$P3),
              list(calc_174(565.315068493151), list(NA_real_, "D02c", "CT2")), tolerance = EPS)
# zéro exact par construction (aucun contrat dans la population : somme vide)
verifier_egal("C174-11 : CT2 résilié, sans cotisation : P3 à 0 exact",
              c174(within(fin_174(bp3_174), assures$date_naissance[1L] <- D("1890-01-01")))$P3, calc_174(0))
pH_174 <- p_c1
pH_174$donnees$hypotheses <- lapply(ns$REFERENTIELS, function(r) list(motif = "D02a", referentiel = r, poste = "tous", valeur = "regle"))
pH_174$donnees$exclusions <- data.frame(motif = "D10b", famille = ns$FAMILLES_CALCUL, action = "conserver", stringsAsFactors = FALSE)
verifier_egal("C174-12 (S8, V3 (c)) : date_fin de GS1 antérieure à sa date d'effet (D02a sous H) : la ligne de garanties_souscrites (s2 FALSE) n'entre pas dans S2 : DO1 exact, P1 94 555,8158688524 exact (inchangé)",
              { r <- calculer_provisions(within(b0_174, garanties_souscrites$date_fin[1L] <- D("2019-06-01")), pH_174, tid)
                q <- r$provisions[r$provisions$poste == P1_174 & r$provisions$segmentation == "ensemble", ]
                list(q$montant, q$statut_resultat, r$dossiers$statut_resultat[r$dossiers$poste == P1_174]) },
              list(94555.8158688524, "exact", "exact"), tolerance = EPS)
c2521 <- c174(within(b3c_174, parametres$valeur[parametres$id_garantie_souscrite == "GS2" & parametres$parametre == "age_fin_garantie"] <- -67))
verifier_egal("C174-16 et C174-17 : date_terme de CT2 hors bornes (D02c) : P3 arrêté (D02c, CT2), inchangé ; age_fin_garantie de GS2 négatif (D09) : âge de fin inconnu, CT2 unité possible : P3 arrêté (D09, CT2), P1 = P2 = 0 (avant : trois postes arrêtés D09 sans identifiant ; contre-mesure interdite : P3 calculé sans CT2)",
              list(c174(within(b3c_174, contrats$date_terme[1L] <- D("1890-01-01")))$P3,
                   c2521["P3"]),
              list(list(NA_real_, "D02c", "CT2"), list(P3 = list(NA_real_, "D09", "CT2"))), tolerance = EPS)
# zéros exacts par construction (postes sans dossier : somme vide)
verifier_egal("C174-17 : P1 et P2 à 0 exact", c2521[c("P1", "P2")], list(P1 = calc_174(0), P2 = calc_174(0)))
# C174-21 et C174-21 bis (avis d'actuary sur 2/2, correction 1) : b0, majoration_enfant de GS1
# négative (D09), plus EV2 mise_a_jour de SI1 dont source_information manque
# (manquant_obligatoire, portée ligne), colonne que l'automate du dossier ne lit pas : l'état de
# DO1 reste connu (capital_du), DO1 ne lit pas les paramètres de sa garantie ; EV2 de niveau
# sinistre (id_dossier NA) ou de niveau dossier (DO1). Contre-mesure interdite (diff de 2/2 avant
# la reprise, mesuré) : P1 arrêté (D09, DO1). Avant (9847b90) : trois postes arrêtés D09, id NA.
ev2_174 <- function(dossier) within(within(b0_174, parametres$valeur[4L] <- -0.25), evenements <- rbind(evenements,
  b2_tab("evenements", id_evenement = "EV2", id_sinistre = "SI1", id_dossier = dossier, type_evenement = "mise_a_jour",
         date_effet = D("2024-09-20"), date_saisie = D("2024-09-20"), source_information = NA_character_)))
c2534 <- lapply(c(NA_character_, "DO1"), function(d) c174(ev2_174(d)))
verifier_egal("C174-21 et C174-21 bis : source_information d'une mise_a_jour refusée (colonne non lue par l'automate), majoration_enfant refusée : DO1 capital_du, paramètres non lus : P1 94 555,8158688524, P2 = P3 = 0, postes_arretes NA (lignes de parametres et d'evenements) ; EV2 de niveau sinistre puis de niveau dossier",
              lapply(c2534, `[`, c("P1", "postes_arretes")),
              rep(list(list(P1 = calc_174(94555.8158688524), postes_arretes = c(NA_character_, NA_character_))), 2L),
              tolerance = EPS)
# zéros exacts par construction (postes sans dossier : somme vide)
verifier_egal("C174-21 et C174-21 bis : P2 et P3 à 0 exact", lapply(c2534, `[`, c("P2", "P3")),
              rep(list(list(P2 = calc_174(0), P3 = calc_174(0))), 2L))

verifier_resultats("calculer_provisions_periodes.R", environment())
