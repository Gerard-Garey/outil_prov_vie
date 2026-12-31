# Tests de la base construite `construite-deces-02` et de ses plans de référence (spécification
# de B2, docs/specifications/b2-capital-deces-v1.md, § 7.8, critères R.1 à R.4 ; ADR 0011,
# points 11 à 13 ; #67) sur les familles de calcul, avant calculer_provisions(). R.5 et R.7
# (calculer_provisions()) sont dans tests/unitaires/calculer_provisions_population.R ; R.6 (couverture des
# méthodes) est une section de la batterie de reproductibilité (ADR 0011, point 15).
# Exécuté par tests/test_unitaires.R : le package est installé et chargé, le harnais est
# sourcé, `racine` est défini. Base, plans et comparateur : tests/b2_bases.R et
# tests/references.R.
# Valeurs en dur : § 7.8.3 et § 7.8.4 (mesures m8 à m10 de la spécification), comparées élément
# par élément à la tolérance mixte |x - r| <= 1e-10 x max(1, |r|) par verifier(), jamais par
# verifier_egal(tolerance) (ADR 0011, r3) ; seconde voie en R de base, sans fonction de provie :
# formules fermées de la dernière colonne du § 7.8.3.

source(file.path(racine, "tests", "references.R"))
ns <- asNamespace("provie")
EPS <- 1e-10
egal_mixte <- function(x, r) {
  is.numeric(x) && length(x) == length(r) && !anyNA(x) && all(abs(x - r) <= EPS * pmax(1, abs(r)))
}
tb <- b2_tables()
tid <- par_identifiant(tb)
cat_g <- catalogue_garanties()
P1 <- "sinistres_declares_non_regles"
P2 <- "capitaux_non_reclames"
P3 <- "provision_mathematique_temporaire_deces"
A1 <- D("2025-12-31")
A0 <- D("2025-01-01")
base <- b2_base_construite_deces_02()
COUPLES_C <- list(C1 = list(plan = "recommandees", arrete = A1), C2 = list(plan = "recommandees", arrete = A0),
                  C3 = list(plan = "alternatives", arrete = A1), C4 = list(plan = "alternatives", arrete = A0))
plan_c <- function(k) b2_plan_reference(COUPLES_C[[k]]$plan, COUPLES_C[[k]]$arrete, tb)
vue_c <- function(b, p) b2_vue(b, p$arrete, p$donnees, p$conventions)

section("base construite construite-deces-02 : composition (R.1, § 7.8.1)")
verifier("quinze tables du dictionnaire 1.6, colonnes dans l'ordre du dictionnaire",
         identical(names(base), names(b2_base_capital())) &&
           all(vapply(names(base), function(t) identical(names(base[[t]]), b2_dico$colonnes$colonne[b2_dico$colonnes$table == t]), NA)))
cas <- c("R1", "R3", "R4", "R5A", "R5B")
verifier_egal("lignes par table et identifiants (§ 7.8.1)",
              list(base$extraction$date_extraction, base$adherents$id_adherent, base$contrats$id_contrat,
                   base$contrats$nature_contrat, base$garanties_souscrites$id_garantie_souscrite,
                   base$garanties_souscrites$periodicite_cotisation, base$garanties_souscrites$taux_technique_tarif,
                   paste(base$parametres$id_garantie_souscrite, base$parametres$parametre, base$parametres$valeur),
                   base$assures$id_assure, base$assures$date_naissance, base$affiliations$id_affiliation,
                   base$affiliations$salaire_reference, base$famille$id_membre, base$famille$lien, base$famille$date_naissance,
                   base$sinistres$id_sinistre, base$sinistres$date_instruction, base$dossiers$id_dossier,
                   base$beneficiaires$qualite, base$beneficiaires$id_membre, base$evenements$id_dossier,
                   base$evenements$montant, base$prestations$id_prestation, base$prestations$montant,
                   base$cotisations$id_cotisation, base$cotisations$debut_periode, base$cotisations$fin_periode,
                   base$cotisations$date_mouvement, base$cotisations$montant, nrow(base$rentes)),
              list(D("2026-03-31"), "ADC1", c("CTC1", "CTI1", "CTI3"), c("collectif_obligatoire", "individuel", "individuel"),
                   c("GSC1", "GSI1", "GSI3"), c("annuelle", "unique", "annuelle"), c(NA, 0.02, 0.02),
                   c("GSC1 taux_capital 2", "GSC1 age_fin_garantie 67", "GSC1 majoration_conjoint 0.5",
                     "GSC1 majoration_enfant 0.25", "GSI1 capital_forfaitaire 1e+05", "GSI1 age_fin_garantie 70",
                     "GSI3 capital_forfaitaire 1e+05", "GSI3 age_fin_garantie 70", "GSI3 prime_periodique 2300"),
                   c(paste0("AS", cas), "ASI1", "ASI3"), D(c(rep("1980-01-01", 5L), "1984-01-01", "1984-01-01")),
                   paste0("AF", cas), rep(30000, 5L), paste0("ME", rep(cas, each = 3L), 1:3),
                   rep(c("conjoint", "enfant", "enfant"), 5L), D(rep(c("1982-05-01", "2014-01-01", "1997-01-01"), 5L)),
                   paste0("SI", cas), D(c(rep("2024-09-10", 4L), NA)), paste0("DO", cas),
                   c("conjoint_survivant", "conjoint_survivant", "non_identifie", "conjoint_survivant", "conjoint_survivant"),
                   c("MER11", "MER31", NA, "MER5A1", "MER5B1"), c("DOR1", "DOR3", "DOR4"), rep(100000, 3L), "PRR3", 40000,
                   c("COC1", "COC2"), D(c("2025-07-01", "2024-07-01")), D(c("2026-06-30", "2025-06-30")),
                   D(c("2025-07-01", "2024-07-01")), c(1200, 1200), 0L))
for (k in c("C1", "C2")) {
  p <- plan_c(k)
  bl <- vue_c(base, p)$bilan
  verifier(paste0("(R.1) ", k, " (", format(p$arrete), ") : refus_tables, declarations_requises, visibilités non déterminées, ",
                  "exclusions, hypothèses par défaut et signalements vides"),
           nrow(bl$refus_tables) == 0L && nrow(bl$declarations_requises) == 0L && nrow(bl$vue$visibilite_non_determinee) == 0L &&
             nrow(bl$exclusions) == 0L && nrow(bl$hypotheses_defaut) == 0L && nrow(bl$signalements) == 0L)
}

section("plans de référence de la base construite (R.2, § 7.8.2)")
for (k in names(COUPLES_C)) {
  p <- plan_c(k)
  o <- ecrire_plan(p)
  verifier(paste0("(R.2) ", k, " : plan valide, aller-retour lire_plan(ecrire_plan()) identique au plan canonique, octet pour octet"),
           inherits(valider_plan(p), "plan_calcul") && identical(lire_plan(o), canoniser_plan(p)) &&
             identical(ecrire_plan(lire_plan(o)), o))
}
verifier("(R.2) les deux plans ne diffèrent que par les méthodes, les entrées des seules méthodes alternatives et les lois lues par la seule méthode décomposée du maintien (#414)",
         local({
           a <- plan_c("C1"); b <- plan_c("C3")
           a$postes <- b$postes <- NULL
           a$tables[c("maintien_incapacite", "passage_invalidite", "maintien_invalidite")] <- NULL
           b$revalorisation$capital_deces$taux_futur <- NULL
           b$revalorisation$capital_deces$duree_sans_depot_annees <- NULL
           identical(a, b)
         }))

section("recoupement par dossier et par contrat sur les familles (R.3, § 7.8.3)")
# Seconde voie, en R de base (dernière colonne du § 7.8.3).
F2 <- 1.015 * (1 + 0.024 / 365)
g <- 1 + 0.024 * 30 / 365
s <- 364 / 365
p1 <- 0.98 / (1 - 0.02 * s)
d1 <- 1 - p1
v1 <- 1.02^(-1 / 365)
v2 <- 1.02^(-(1 + 1 / 365))
q42 <- 0.03
Pz <- 2282.4557058603
base3 <- 100000 * (d1 * v1 + p1 * q42 * v2)
R1 <- 103936
R3 <- 103936 - 40000 * (1 + 0.024 * 305 / 365)
R4 <- 103936 * 1.024^8 * (1 + 0.024 * 244 / 365)
T2 <- 4882.6989619377
T3 <- 2593.6728916013
T5 <- 2687.3068050750
# DOR5B, non instruit, famille connue (conjoint, un enfant compté) : capital de DOR5A, 82 500 (#447 ;
# spécification de B6r, § 2) ; 78 000 au § 7.8.3, sous la structure familiale du plan
formules <- list(
  DOR1 = c(R1 * 1.01, 101000 * F2, R1 * g * 1.01, 101000 * F2 * g),
  DOR3 = c(R3 * 1.01, 101000 * F2, R3 * 1.01 * g, 101000 * F2 * g),
  DOR5A = c(83325 * 1.03936, 83325 * F2, 83325 * 1.03936 * g, 83325 * F2 * g),
  DOR5B = c(83325 * 1.03936, 83325 * F2, 83325 * 1.03936 * g, 83325 * F2 * g),
  DOR4 = c(R1, 100000 * F2, R4, 100000 * F2 * (1 + 0.024 * 364 / 365) * 1.024^8 * (1 + 0.024 * 244 / 365)),
  CTI1 = c(base3 + 100 * p1 * v1, T2, base3 + 100 * p1 * v1, T2),
  CTI3 = c(base3 - Pz * p1 * v1, T3, base3 - 2185 * p1 * v1, T5),
  CTC1 = c(1200 * 0.95 * 181 / 365, 1200 * 0.95 * 180 / 365, 1200 * 0.95 * 181 / 365, 1200 * 0.95 * 180 / 365))
# Valeurs en dur du § 7.8.3 (colonnes C1 à C4).
attendus <- list(
  DOR1 = c(104975.3600000000, 102521.7407123288, 105182.4346827397, 102723.9753789394),
  DOR3 = c(63765.1463013698, 102521.7407123288, 63890.9296036630, 102723.9753789394),
  DOR5A = c(86604.6720000000, 84580.4360876712, 86775.5086132602, 84747.2796876250),
  DOR5B = c(86604.6720000000, 84580.4360876712, 86775.5086132602, 84747.2796876250),
  DOR4 = c(103936.0000000000, 101506.6739726027, 127666.8365965362, 127667.0328043410),
  CTI1 = c(3046.4321195552, 4882.6989619377, 3046.4321195552, 4882.6989619377),
  CTI3 = c(664.2388624387, 2593.6728916013, 761.6838326839, 2687.3068050750),
  CTC1 = c(565.3150684932, 562.1917808219, 565.3150684932, 562.1917808219))
# Les valeurs du § 7.8.3 sont écrites à dix décimales : la seconde voie les recoupe à 5e-11 près.
verifier("(R.3) seconde voie en R de base : formules fermées du § 7.8.3 = valeurs en dur (à l'arrondi de la dixième décimale)",
         all(vapply(names(attendus), function(n) all(abs(formules[[n]] - attendus[[n]]) <= 5e-11 + EPS * pmax(1, abs(attendus[[n]]))), NA)))
familles <- lapply(names(COUPLES_C), function(k) {
  p <- plan_c(k)
  v <- vue_c(base, p)
  list(P1 = ns$calculer_engagement(v, p, tb, cat_g, "deces", P1), P2 = ns$calculer_engagement(v, p, tb, cat_g, "deces", P2),
       P3 = ns$calculer_risque_en_cours(v, p, tb, cat_g, "deces", P3),
       ind = ns$provisions_individuelles(v, p, tb, FALSE)$contrats, col = ns$provisions_collectives(v, p))
})
names(familles) <- names(COUPLES_C)
# Montant d'un dossier (dossiers de P1 et P2) ou d'un contrat (P3 : provisions_individuelles(),
# montant après plancher ; provisions_collectives()).
montant_unite <- function(f, id) {
  d <- rbind(f$P1$dossiers, f$P2$dossiers)
  if (id %in% d$id_dossier) return(d$montant[d$id_dossier == id])
  if (id %in% f$ind$id_contrat) return(f$ind$montant[f$ind$id_contrat == id])
  f$col$montant[f$col$id_contrat == id]
}
for (j in seq_along(COUPLES_C)) {
  k <- names(COUPLES_C)[j]
  f <- familles[[k]]
  obtenus <- vapply(names(attendus), function(n) montant_unite(f, n), 0)
  verifier(paste0("(R.3) ", k, " : montant de chaque dossier (P1, P2) et de chaque contrat (P3) = § 7.8.3, à 1e-10 (mixte)"),
           egal_mixte(unname(obtenus), vapply(attendus, function(a) a[j], 0, USE.NAMES = FALSE)))
  alt <- k %in% c("C3", "C4")
  verifier_egal(paste0("(R.3) ", k, " : statuts des dossiers et des contrats"),
                list(f$P1$dossiers$id_dossier, f$P1$dossiers$statut_resultat, f$P2$dossiers$statut_resultat,
                     f$ind$id_contrat, f$ind$hypothese_d03h, f$col$id_contrat, f$P3$cellules$statut_resultat),
                list(c("DOR1", "DOR3", "DOR5A", "DOR5B"),
                     if (alt) rep("jugement_expert", 4L) else c("exact", "exact", "exact", "jugement_expert"),
                     if (alt) "jugement_expert" else "exact", c("CTI1", "CTI3"), c(FALSE, FALSE), "CTC1",
                     "approximation_numerique"))
  dates <- switch(k, C1 = c("2026-01-01", "2026-01-01"), C2 = c("2025-01-02", "2025-01-02"),
                  C3 = c("2026-01-30", "2034-09-01"), C4 = c("2025-01-31", "2034-09-01"))
  verifier_egal(paste0("(R.3) ", k, " : dates des flux de P1 et de P2 ; lignes d'échéancier 8 (P1), 2 (P2), 6 (P3)"),
                list(unique(f$P1$echeanciers$date), unique(f$P2$echeanciers$date), nrow(f$P1$echeanciers),
                     nrow(f$P2$echeanciers), nrow(f$P3$echeanciers)),
                list(D(dates[1L]), D(dates[2L]), 8L, 2L, 6L))
  ind <- rbind(f$P1$indicateurs, f$P2$indicateurs)
  verifier_egal(paste0("(R.3) ", k, " : indicateurs : deux R132_3_1 par poste de P1 et P2 (2024 serie_incomplete, 2025), et 2026 pour C3 et pour P2 de C4 (#440) ; six pour P3, ",
                       "aucun methode_revalorisation_mixte ni depot_cdc_echu"),
                list(table(ind$regle, ind$poste)[["R132_3_1", P1]], table(ind$regle, ind$poste)[["R132_3_1", P2]],
                     sum(grepl("annee=2024", ind$detail) & grepl("serie_incomplete", ind$detail)), nrow(f$P3$indicateurs),
                     sum(ind$regle %in% c("methode_revalorisation_mixte", "depot_cdc_echu"))),
                list(if (k == "C3") 3L else 2L, if (alt) 3L else 2L, 2L, 6L, 0L))
  # année N+1 au taux_futur ; C4 (A = 2025-01-01) : le minimum de 2026 n'est pas encore connu
  i26 <- ind[grepl("annee=2026", ind$detail), c("poste", "valeur_regle", "valeur_retenue", "depassement", "detail")]
  verifier_egal(paste0("(R.3) ", k, " : lignes R132_3_1 de 2026 (spécification de B6r, § 4 ; #440)"), unname(as.list(i26)),
                switch(k, C3 = list(c(P1, P2), c(0.024, 0.024), c(0.024, 0.024), c(FALSE, FALSE), rep("annee=2026;minimum", 2L)),
                       C4 = list(P2, NA_real_, 0.024, NA, "annee=2026;minimum;minimum_inconnu_a_l_arrete"),
                       list(character(0), numeric(0), numeric(0), logical(0), character(0))))
}

section("cellules ensemble des familles (R.3, § 7.8.4)")
CELLULES <- list(  # P1, P2, P3 ensemble (C1 à C4)
  P1 = c(341949.8503013698, 374204.3536000000, 342624.3815129232, 374942.5101331287),
  P2 = c(103936.0000000000, 101506.6739726027, 127666.8365965362, 127667.0328043410),
  P3 = c(4275.9860504871, 8038.5636343610, 4373.4310207322, 8132.1975478346))
for (j in seq_along(COUPLES_C)) {
  k <- names(COUPLES_C)[j]
  f <- familles[[k]]
  verifier(paste0("(R.3) ", k, " : cellules ensemble de P1, P2 et P3 = § 7.8.4 ; nombre de dossiers 4, 1, 0"),
           egal_mixte(c(f$P1$cellules$montant, f$P2$cellules$montant, f$P3$cellules$montant),
                      c(CELLULES$P1[j], CELLULES$P2[j], CELLULES$P3[j])) &&
             identical(c(f$P1$cellules$nombre_dossiers, f$P2$cellules$nombre_dossiers, f$P3$cellules$nombre_dossiers),
                       c(4L, 1L, 0L)))
  verifier(paste0("(R.3) ", k, " : cellules ensemble = sommes des valeurs du § 7.8.3"),
           egal_mixte(c(f$P1$cellules$montant, f$P2$cellules$montant, f$P3$cellules$montant),
                      c(sum(vapply(c("DOR1", "DOR3", "DOR5A", "DOR5B"), function(n) attendus[[n]][j], 0)), attendus$DOR4[j],
                        sum(vapply(c("CTI1", "CTI3", "CTC1"), function(n) attendus[[n]][j], 0)))))
}

section("non-interférence (R.4, § 7.8.1) : chaque unité vaut sa base isolée")
isolees <- list(DOR1 = list(b2_base_capital(), "DO1", P1),
                DOR3 = list(b2_base_capital(paiements = data.frame(date = D("2025-03-01"), montant = 40000)), "DO1", P1),
                DOR4 = list(b2_base_capital(qualite = "non_identifie"), "DO1", P2),
                DOR5A = list(b2_base_capital(capital = NA), "DO1", P1),
                DOR5B = list(b2_base_capital(capital = NA, instruction = D(NA)), "DO1", P1),
                CTI1 = list(b2_base_p3(), "CT2", P3), CTI3 = list(b2_base_p3("annuelle", 2300), "CT2", P3),
                CTC1 = list(b2_base_p3(cotisation = data.frame(debut = D(c("2025-07-01", "2024-07-01")),
                                                               fin = D(c("2026-06-30", "2025-06-30")), montant = 1200,
                                                               mouvement = D(c("2025-07-01", "2024-07-01")))), "CT3", P3))
for (k in names(COUPLES_C)) {
  p <- plan_c(k)
  f <- familles[[k]]
  ok <- vapply(names(isolees), function(n) {
    x <- isolees[[n]]
    v <- vue_c(x[[1L]], p)
    seul <- if (x[[3L]] == P3) rbind(ns$provisions_individuelles(v, p, tb, FALSE)$contrats[c("id_contrat", "montant")],
                                     ns$provisions_collectives(v, p)) else
      ns$calculer_engagement(v, p, tb, cat_g, "deces", x[[3L]])$dossiers
    m <- if (x[[3L]] == P3) seul$montant[seul$id_contrat == x[[2L]]] else seul$montant[seul$id_dossier == x[[2L]]]
    egal_mixte(m, montant_unite(f, n))
  }, NA)
  verifier(paste0("(R.4) ", k, " : dossiers et contrats de la base construite = bases isolées (", paste(names(isolees), collapse = ", "),
                  ")"), all(ok))
}

# M704 (Q3 ; spécification `donnees` v1.9, § 9.6, D03i) : à l'arrêté égal à l'extraction
# (2026-03-31, taux de revalorisation 2026 de 0,024 ajouté au plan C1), une date de D03i
# manquante sous `conserver` arrête les postes des familles qui la conservent et lisent la
# colonne (motif D03i), sans erreur interne (avant : stop() de facteur_revalorisation() sur
# prestations.date_reglement) ; sous `exclure`, les postes sont calculés ; en déclaration mixte
# (engagement exclu), seuls les postes des familles sous conserver sont arrêtés
e_m704 <- entrees_couple(which(COUPLES_REFERENCE$couple == "C1"))
e_m704$plan$arrete <- e_m704$base$extraction$date_extraction
e_m704$plan$revalorisation$capital_deces$taux_par_annee <- c(e_m704$plan$revalorisation$capital_deces$taux_par_annee, `2026` = 0.024)
m704 <- function(table, colonne, i, actions) {
  b <- e_m704$base; b[[table]][[colonne]][i] <- NA
  p <- e_m704$plan
  p$donnees$exclusions <- c(p$donnees$exclusions, Map(function(f, a) list(motif = "D03i", famille = f, action = a),
                                                     ns$FAMILLES_CALCUL, actions))
  r <- tryCatch(calculer_provisions(b, p, e_m704$tables), error = function(e) conditionMessage(e))
  if (is.character(r)) return(r)
  pv <- r$provisions[r$provisions$segment == "ensemble" & r$provisions$poste != "total", ]
  stats::setNames(ifelse(pv$statut_calcul == "arrete", pv$motif_arret, pv$statut_calcul), pv$poste)
}
conserver4 <- rep("conserver", 4L)
verifier_egal("M704, C1 à l'extraction : prestations.date_reglement[1] -> P2 et P1 arrêtés (D03i) ; garanties_souscrites.date_effet[2] -> les trois ; contrats.date_effet[1] -> P3 ; cotisations.date_mouvement[1] -> P3 ; sous exclure, tous calculés ; mixte (engagement exclu) sur garanties_souscrites.date_effet[2] : P3 seul",
              unname(lapply(list(m704("prestations", "date_reglement", 1L, conserver4), m704("garanties_souscrites", "date_effet", 2L, conserver4),
                                 m704("contrats", "date_effet", 1L, conserver4), m704("cotisations", "date_mouvement", 1L, conserver4),
                                 m704("prestations", "date_reglement", 1L, rep("exclure", 4L)),
                                 m704("garanties_souscrites", "date_effet", 2L, c("exclure", "conserver", "conserver", "conserver"))),
                            function(x) if (is.null(names(x))) x else unname(x[c(P2, P3, P1)]))),
              list(c("D03i", "calcule", "D03i"), c("D03i", "D03i", "D03i"), c("calcule", "D03i", "calcule"),
                   c("calcule", "D03i", "calcule"), c("calcule", "calcule", "calcule"), c("calcule", "D03i", "calcule")))

section("#100 : P1, enfant sans date de naissance sous D03a `regle` (spécification de B4b, § 2.1, QB4b-4 (a), QB4b-5 (a))")
# DOR5A (SIR5A, survenue le 2024-07-01, instruit, GSC1 : majoration_enfant 0,25) : MER5A2 (né le
# 2014-01-01, 10 ans) sans date de naissance, D03a `regle` de tous ; MER5A3 (née le 1997-01-01,
# 27 ans à la survenance, au-delà d'age_limite_enfant_majoration 26) borne la censure à 27.
# Valeurs en dur mesurées sur la base : MER5A2 connu 86 604,672 (montant du plan recommandees),
# sans majoration de MER5A2 78 731,52 (MER5A2 né le 1997-01-01) ; seconde voie du mélange :
# 0,25 x 86 604,672 + 0,75 x 78 731,52 = 80 699,808.
plan_100 <- function(loi) {
  p <- b2_plan_reference("recommandees", A1, tb)
  p$donnees$hypotheses <- lapply(c("comptes_sociaux", "solvabilite_2"), function(r) {
    list(motif = "D03a", referentiel = r, poste = "tous", valeur = "regle")
  })
  for (k in c(P1, P2)) p$postes$deces[[k]]$parametres$loi_age_enfant <- loi
  p$postes$deces$tardifs$cout_moyen$parametres$loi_age_enfant <- loi
  p
}
b_100 <- b2_base_construite_deces_02()
b_100$famille$date_naissance[b_100$famille$id_membre == "MER5A2"] <- as.Date(NA)
dor5a <- function(loi) {
  d <- calculer_provisions(b_100, plan_100(loi), tid)$dossiers
  d[d$id_dossier == "DOR5A" & d$poste == P1, c("montant", "statut_resultat", "hypotheses_defaut")]
}
x100 <- lapply(list(list(age = 10L, probabilite = 1), list(age = 28L, probabilite = 1),
                    list(age = c(10L, 28L), probabilite = c(0.25, 0.75))), dor5a)
verifier("#100, P1 : DOR5A sous une loi dégénérée à 10 ans (majoration comptée) 86 604,672 ; à 28 ans (27 après censure : au-delà de 26 avec ou sans censure, sans majoration) 78 731,52 ; mélange 0,25 / 0,75 : 80 699,808 = 0,25 x 86 604,672 + 0,75 x 78 731,52",
         egal_mixte(vapply(x100, function(x) x$montant, 0), c(86604.672, 78731.52, 0.25 * 86604.672 + 0.75 * 78731.52)))
verifier_egal("#100, P1 : DOR5A jugement_expert, code D03a, sous les trois lois",
              lapply(x100, function(x) c(x$statut_resultat, x$hypotheses_defaut)), rep(list(c("jugement_expert", "D03a")), 3L))
# censure effective (constat 1 de l'audit léger) : MER5A3 née le 2004-07-01 (20 ans à la survenance,
# sous la limite 26) ; loi dégénérée à 28 ans : censurée à 20, la majoration de MER5A2 est comptée,
# 94 477,824 (= montant de MER5A2 connu à 20 ans, mesuré ; seconde voie : 86 604,672 + 7 873,152,
# majoration d'un enfant de DOR5A = 86 604,672 - 78 731,52) ; sans censure, 28 >= 26 : 86 604,672
b_100c <- b_100
b_100c$famille$date_naissance[b_100c$famille$id_membre == "MER5A3"] <- as.Date("2004-07-01")
d_100c <- calculer_provisions(b_100c, plan_100(list(age = 28L, probabilite = 1)), tid)$dossiers
verifier("#100, P1, censure : sœur connue de 20 ans, loi dégénérée à 28 ans : âge censuré à 20 < 26, majoration comptée, DOR5A 94 477,824 = 86 604,672 + (86 604,672 - 78 731,52)",
         egal_mixte(d_100c$montant[d_100c$id_dossier == "DOR5A" & d_100c$poste == P1], 86604.672 + (86604.672 - 78731.52)))

section("#423 : sinistre iad d'un assuré de contrat individuel, tableau avant / après (spécification de B6, § 2.3)")
# Base de C1, sinistre iad SIIAD de ASI1 (contrat CTI1, 3 046,4321195552) survenu le 2025-03-01 ; P1, P3 et
# total de la garantie. Avant #423 : P3 à 1 229,5539309319 sous tout sinistre iad.
evt_423 <- function(b, type, date, montant = NA_real_, motif = NA_character_, dossier = "DOIAD", sinistre = "SIIAD") {
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = paste0("EV", dossier, type), id_sinistre = sinistre, id_dossier = dossier,
                                             type_evenement = type, date_effet = D(date), date_saisie = D(date) + 1, montant = montant, motif = motif))
  b
}
iad_423 <- function(b, sinistre = "SIIAD", survenance = "2025-03-01", dossier = "DOIAD") {
  b$sinistres <- rbind(b$sinistres, b2_tab("sinistres", id_sinistre = sinistre, id_assure = "ASI1", nature_sinistre = "iad",
                                           date_survenance = D(survenance), date_declaration = D(survenance) + 19,
                                           date_instruction = D(survenance) + 31, canal_declaration = "assure", gestionnaire = "interne",
                                           date_saisie = D(survenance) + 20))
  if (!is.na(dossier)) b$dossiers <- rbind(b$dossiers, b2_tab("dossiers", id_dossier = dossier, id_sinistre = sinistre, id_garantie_souscrite = "GSI1",
                                                              date_ouverture = D(survenance) + 21))
  b
}
tot_423 <- function(b, p = 1) {
  q <- plan_c("C1")
  for (po in c(P1, P2)) q$postes$deces[[po]]$parametres$probabilite_reconnaissance_iad <- p
  # une clôture regle ou depot_cdc sans prestation est signalée (D06)
  q$donnees$hypotheses <- c(q$donnees$hypotheses, lapply(ns$REFERENTIELS, function(r) {
    list(motif = "D06", referentiel = r, poste = "tous", valeur = "signalement")
  }))
  x <- calculer_provisions(b, q, tid)$provisions
  x <- x[x$segmentation == "ensemble" & x$referentiel == "comptes_sociaux", ]
  c(x$montant[x$poste == P1], x$montant[x$poste == P3], x$montant[x$poste == "total"][1L])
}
ouvert_423 <- iad_423(base)
fixe_423 <- evt_423(ouvert_423, "fixation_capital", "2025-05-01", montant = 100000)
second_423 <- iad_423(evt_423(ouvert_423, "cloture_dossier", "2025-06-01", motif = "refus"), "SIIAE", "2025-02-15", "DOIAE")
CAS_423 <- list(
  list("sans iad (C1)", base, 1, c(341949.8503013698, 4275.9860504871, 450161.8363518568)),
  list("clos refus", evt_423(ouvert_423, "cloture_dossier", "2025-06-01", motif = "refus"), 1,
       c(341949.8503013698, 4275.9860504871, 450161.8363518568)),
  list("sans dossier", iad_423(base, dossier = NA), 1, c(341949.8503013698, 4275.9860504871, 450161.8363518568)),
  list("ouvert, probabilité 1", ouvert_423, 1, c(444975.3845479452, 1229.5539309319, 550140.9384788770)),
  list("ouvert, probabilité 0,4", ouvert_423, 0.4, c(383160.0639999999, 3057.4132026650, 490153.4772026649)),
  list("capital fixé 100 000", fixe_423, 1, c(444975.3845479452, 1229.5539309319, 550140.9384788770)),
  list("capital fixé, clos depot_cdc", evt_423(fixe_423, "cloture_dossier", "2025-06-01", motif = "depot_cdc"), 1,
       c(341949.8503013698, 1229.5539309319, 447115.4042323017)),
  list("deux dossiers, refus et ouvert, probabilité 0,4", second_423, 0.4,
       c(383197.2541369863, 3057.4132026650, 490190.6673396513)),
  list("deux dossiers, refus et capital fixé", evt_423(second_423, "fixation_capital", "2025-05-02", montant = 100000,
                                                       dossier = "DOIAE", sinistre = "SIIAE"), 0.4,
       c(445068.3598904109, 1229.5539309319, 550233.9138213428)))
for (x in CAS_423) {
  verifier(paste0("#423 ", x[[1L]], " : P1, P3 et total ", paste(sprintf("%.2f", x[[4L]]), collapse = " ; ")),
           egal_mixte(tot_423(x[[2L]], x[[3L]]), x[[4L]]))
}
# Dossier iad à capital fixé 100 000 sur une version de CTI1 invisible à l'arrêté (GSI1 close au 2026-01-14,
# GSI1B d'effet au 2026-01-15), D10b exclu pour engagement et triangle, conservé pour les deux autres
# familles : l'issue de l'IAD est inconnue pour P3 (dictionnaire 1.6, § 6, règle 1)
invisible_423 <- function(b) {
  g <- transform(b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GSI1", ],
                 id_garantie_souscrite = "GSI1B", date_effet = D("2026-01-15"))
  b$garanties_souscrites$date_fin[b$garanties_souscrites$id_garantie_souscrite == "GSI1"] <- D("2026-01-14")
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == "GSI1", ], id_garantie_souscrite = "GSI1B"))
  b$dossiers$id_garantie_souscrite[b$dossiers$id_dossier == "DOIAD"] <- "GSI1B"
  b
}
q_423 <- plan_c("C1")
q_423$donnees$exclusions <- c(q_423$donnees$exclusions, Map(function(f, a) list(motif = "D10b", famille = f, action = a),
                                                            c("engagement", "triangle", "risque_en_cours", "regle_comptable"),
                                                            c("exclure", "exclure", "conserver", "conserver"), USE.NAMES = FALSE))
x_423 <- calculer_provisions(invisible_423(fixe_423), q_423, tid)$provisions
x_423 <- x_423[x_423$segmentation == "ensemble" & x_423$referentiel == "comptes_sociaux", ]
verifier_egal("#423 dossier iad sur une version invisible, exclu pour engagement et conservé pour risque_en_cours : P3 arrêté (parametre_non_determine), total arrêté",
              list(x_423$montant[x_423$poste == P3], x_423$motif_arret[x_423$poste == P3], x_423$montant[x_423$poste == "total"][1L]),
              list(NA_real_, "parametre_non_determine", NA_real_))
