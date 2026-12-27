# Tests unitaires du module `calculer_provisions` (R/calculer_provisions.R) et de segments_vue()
# (module `donnees`) : point d'entrée, table ETAPES, objet resultat_provie et ses invariants (a)
# à (f) (ADR 0010, points 4 à 7), total arrêté (spécification de B2, § 6.1), refus d'appel et
# arrêt de poste distingués (point 11), declarations_requises vide (refus declaration_manquante),
# enjeu par poste, fiche et empreintes, rejeu (rejouer_fiche()) (#67 ; spécification de B2,
# § 7.7).
# Exécuté par tests/test_unitaires.R : le package est installé et chargé, le harnais est
# sourcé, `racine` est défini. Bases, plans et couples : tests/b2_bases.R et tests/references.R.

source(file.path(racine, "tests", "references.R"))
ns <- asNamespace("provie")
motif_de <- function(expr) {
  tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif,
           error = function(e) paste("autre :", conditionMessage(e)))
}
EPS <- 1e-10
egal_mixte <- function(x, r) is.numeric(x) && length(x) == length(r) && all(abs(x - r) <= EPS * pmax(1, abs(r)))
tb <- b2_tables()
tid <- par_identifiant(tb)
A1 <- D("2025-12-31")
base <- b2_base_construite_deces_02()
p_c1 <- b2_plan_reference("recommandees", A1, tb)
r_c1 <- calculer_provisions(base, p_c1, tid)
couple <- function(nom) {
  i <- match(nom, COUPLES_REFERENCE$couple)
  e <- entrees_couple(i)
  list(e = e, r = calculer_couple(e))
}
j3 <- couple("J3")
v1 <- couple("V1")
CLES <- c("garantie", "referentiel", "poste", "segmentation", "segment")
# Cellules hors du poste des tardifs (#259) et du libellé « non_determine » de ses unités sous
# une segmentation qui n'est pas sa maille (M904) : les tests de B2 qui énumèrent les cellules
# les lisent ainsi ; les cellules des tardifs sont testées à part.
POSTE_MAINTIEN <- "maintien_garantie_deces"
hors_tardifs <- function(q) {
  q <- q[!(q$poste %in% c("tardifs", POSTE_MAINTIEN)) & q$segment != "non_determine", , drop = FALSE]
  rownames(q) <- NULL
  q
}

section("calculer_provisions : signature, exports, table ETAPES (ADR 0010, points 4 et 5)")
verifier_egal("signature à quatre arguments : calculer_provisions(donnees, plan, tables = list(), provenance = NULL)",
              formals(calculer_provisions), as.pairlist(alist(donnees = , plan = , tables = list(), provenance = NULL)))
verifier_egal("rejouer_fiche(donnees, fiche, tables = list())",
              formals(rejouer_fiche), as.pairlist(alist(donnees = , fiche = , tables = list())))
verifier("calculer_provisions et rejouer_fiche exportées ; representation_resultat interne",
         all(c("calculer_provisions", "rejouer_fiche") %in% getNamespaceExports("provie")) &&
           !("representation_resultat" %in% getNamespaceExports("provie")))
verifier_egal("ETAPES : quatre colonnes (etape, module, fonction, condition), étapes du § 7.7 dans l'ordre",
              list(names(ns$ETAPES), ns$ETAPES$etape),
              list(c("etape", "module", "fonction", "condition"),
                   c("plan", "tables", "vue", "declarations", "arrets", "engagement", "risque_en_cours", "composante_triangle",
                     "composante_engagement", "combinaison", "segments", "agregats", "enjeu", "fiche", "empreinte_resultat",
                     "empreinte_code")))
corps <- paste(deparse(body(calculer_provisions)), collapse = "\n")
positions <- vapply(ns$ETAPES$fonction, function(f) regexpr(paste0(f, "("), corps, fixed = TRUE)[[1L]], 0L)
verifier("calculer_provisions() appelle chaque fonction de ETAPES, dans l'ordre de la table (séquence explicite)",
         all(positions > 0L) && !is.unsorted(positions, strictly = TRUE))
verifier("chaque fonction de ETAPES est définie dans le module qu'elle nomme",
         all(vapply(seq_len(nrow(ns$ETAPES)), function(i) {
           f <- ns$ETAPES$fonction[i]
           fichier <- file.path(racine, "R", paste0(ns$ETAPES$module[i], ".R"))
           any(grepl(paste0("^", gsub(".", "\\.", f, fixed = TRUE), " <- function"), readLines(fichier, warn = FALSE)))
         }, NA)))

section("objet resultat_provie : champs, classe, invariants (ADR 0010, points 6 et 7)")
verifier_egal("classe resultat_provie, neuf champs dans l'ordre du point 6 (survenances après dossiers, ADR 0013, point 15) ; triangles restitués (plan de référence : postes, § D.16 de B3b, #260) ; passage NULL",
              list(class(r_c1), names(r_c1), names(r_c1$triangles), is.null(r_c1$passage), class(r_c1$fiche)),
              list("resultat_provie", c("provisions", "dossiers", "survenances", "echeanciers", "triangles", "passage", "indicateurs",
                                        "donnees", "fiche"), c("triangles", "motifs"), TRUE, "fiche_calcul"))
verifier_egal("colonnes de provisions, dossiers, échéanciers et indicateurs (formes du point 6, annoté)",
              list(names(r_c1$provisions), names(r_c1$dossiers), names(r_c1$echeanciers), names(r_c1$indicateurs)),
              list(ns$COLONNES_CELLULES, ns$COLONNES_DOSSIERS, ns$COLONNES_ECHEANCIERS, ns$COLONNES_INDICATEURS))
invariants <- function(r) {
  p <- r$provisions
  d <- r$dossiers
  ag <- p[p$niveau == "agregat", ]
  a <- all(vapply(seq_len(nrow(ag)), function(i) {
    if (ag$statut_calcul[i] == "arrete") return(TRUE)
    c1 <- p[p$niveau == "calcul" & p$garantie == ag$garantie[i] & p$referentiel == ag$referentiel[i] &
              p$segmentation == ag$segmentation[i] & p$segment == ag$segment[i], ]
    egal_mixte(ag$montant[i], sum(c1$montant))
  }, NA)) && all(vapply(which(p$famille %in% "engagement" & p$segmentation == "ensemble" & p$statut_calcul == "calcule"), function(i) {
    egal_mixte(sum(d$montant[d$garantie == p$garantie[i] & d$referentiel == p$referentiel[i] & d$poste == p$poste[i]]), p$montant[i])
  }, NA))
  b <- all(is.na(p$montant[p$statut_calcul == "arrete"])) && all(nzchar(p$motif_arret[p$statut_calcul == "arrete"])) &&
    !anyNA(p$motif_arret[p$statut_calcul == "arrete"]) && all(is.na(p$motif_arret[p$statut_calcul == "calcule"]))
  pr <- r$fiche$parametres_retenus$postes
  cle_pr <- paste(pr$garantie, pr$referentiel, pr$poste)
  c_ <- all(paste(p$garantie, p$referentiel, p$poste) %in% cle_pr) && all(paste(d$garantie, d$referentiel, d$poste) %in% cle_pr)
  d_ <- !is.unsorted(do.call(order, c(unname(as.list(p[CLES])), list(method = "radix")))) &&
    !is.unsorted(do.call(order, c(unname(as.list(d[c("garantie", "referentiel", "poste", "id_dossier")])), list(method = "radix"))))
  feuilles <- function(x) if (is.list(x)) unlist(lapply(x, feuilles), recursive = FALSE) else list(x)
  e <- !any(vapply(c(feuilles(unclass(r)[setdiff(names(r), "fiche")]), feuilles(unclass(r$fiche))),
                   function(x) inherits(x, "POSIXt"), NA))
  totaux <- p[p$poste == "total", ]
  f <- all(totaux$niveau == "agregat") && nrow(unique(p[c("garantie", "referentiel")])) ==
    nrow(totaux[totaux$segmentation == "ensemble", ])
  c(a = a, b = b, c = c_, d = d_, e = e, f = f)
}
for (x in list(list("C1", r_c1), list("J3", j3$r), list("V1", v1$r))) {
  inv <- invariants(x[[2L]])
  verifier(paste0(x[[1L]], " : invariants (a) à (f) de l'ADR 0010, point 7 (", paste(names(inv)[!inv], collapse = ", "), ")"), all(inv))
}
verifier("V1 : total deces = P1 + P2 + P3 + tardifs (mesures m24 : 541 440,13 + 552 375,52 + 559 589,67 ; tardifs 43 723,22, spécification de B3b, § D.14), calculé, statut approximation_numerique",
         local({
           p <- v1$r$provisions
           t <- p[p$poste == "total" & p$segmentation == "ensemble", ]
           t$statut_calcul == "calcule" && abs(t$montant - (541440.13 + 552375.52 + 559589.67 + 43723.22)) < 0.02 &&
             t$statut_resultat == "approximation_numerique"
         }))

section("population de D03d transmise par l'orchestration (#116 ; Q-196 (a), M1136)")
# lecteurs_famille : garanties du périmètre dont un poste lit assures.situation_familiale au
# catalogue (.lecteurs_famille()) ; depuis #316, le poste rentes_a_constituer des garanties de
# rente la lit ; aucun poste de deces : vecteur vide pour un plan du capital décès, D03d exécuté à
# vide (aucune ligne population_non_transmise dans le bilan du résultat). Catalogue altéré : une
# lecture de assures.situation_familiale pour (deces, P1), poste sans champ famille_inconnue :
# erreur interne (constat C2 de l'audit de #116 ; avant #316 : deces, transmis à vue_a_date(), qui
# le refusait plan_invalide).
k116 <- catalogue_garanties()
pp116 <- ns$.postes_plan(canoniser_plan(p_c1), k116)
k116_l <- k116
k116_l$lectures <- rbind(k116_l$lectures, data.frame(code_garantie = "deces", poste = "sinistres_declares_non_regles", composante = "",
                                                     table = "assures", colonne = "situation_familiale", stringsAsFactors = FALSE))
verifier_egal("#116, #316 : .lecteurs_famille() : catalogue livré, plan du capital décès : vide ; lecture de assures.situation_familiale ajoutée pour un poste de deces : erreur interne ; D03d absent de controles_non_executes de C1, J3 et V1",
              list(ns$.lecteurs_famille(pp116, k116),
                   tryCatch(ns$.lecteurs_famille(pp116, k116_l), error = function(e) startsWith(conditionMessage(e), "erreur interne")),
                   vapply(list(r_c1, j3$r, v1$r), function(r) sum(r$donnees$controles_non_executes$code == "D03d"), 0L)),
              list(character(0), TRUE, c(0L, 0L, 0L)))

section("total arrêté et arrêt de poste (spécification de B2, § 6.1 et § 6.2 ; ADR 0010, point 11)")
p3 <- j3$r$provisions
# #72 (spécification `donnees` v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6, § 2 et
# § 11.5) : le refus D09 de PR00010 (indemnité journalière du dossier DO0014, garantie
# incapacite) a la portée ligne ; aucune unité de P1 ni de P2 ne lit la ligne : P1, P2 et le
# total sont calculés, à 0 exact (avant #72 : arrêtés D09, total poste_arrete:...)
verifier_egal("J3 (v1-modeste-07) : P1, P2 et P3 calculés (0), total calculé (0) ; la ligne refusée PR00010 n'est lue par aucune unité (#72)",
              lapply(c("sinistres_declares_non_regles", "capitaux_non_reclames", "provision_mathematique_temporaire_deces", "total"),
                     function(po) as.list(p3[p3$poste == po, c("montant", "nombre_dossiers", "statut_calcul", "motif_arret")])),
              rep(list(list(montant = 0, nombre_dossiers = 0L, statut_calcul = "calcule", motif_arret = NA_character_)), 4L))
verifier_egal("J3 : la ligne de refus_tables (prestations.montant, D09) est de portée ligne et n'arrête aucun poste : postes_arretes NA (#72 ; avant : P1 et P2)",
              as.list(j3$r$donnees$refus_tables[, c("table", "colonne", "motif", "portee", "identifiants", "postes_arretes")]),
              list(table = "prestations", colonne = "montant", motif = "D09", portee = "ligne", identifiants = "PR00010",
                   postes_arretes = NA_character_))
# Arrêt né d'une famille : P1 sur un capital à reconstituer sans affiliation (affiliation_non_determinee).
# Sans affiliation, la survenance n'est couverte par aucun contrat : D11 (S + X, spécification
# `donnees` v1.6, § 8.7) demande l'exclusion par famille, déclarée `conserver` (la ligne reste lue).
sans_af <- b2_base_capital(capital = NA)
sans_af$affiliations <- sans_af$affiliations[0, ]
p_af <- p_c1
p_af$donnees$exclusions <- lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D11a", famille = f, action = "conserver"))
r_af <- calculer_provisions(sans_af, p_af, tid)
pa <- r_af$provisions
pr_af <- r_af$fiche$parametres_retenus$postes
verifier_egal("arrêt né d'une famille : cellule P1 arrêtée (affiliation_non_determinee), total arrêté ; seul segment restitué : nature_contrat/non_determine, celui des unités des tardifs (M904, #259) ; premier dossier en cause (DO1) dans fiche$parametres_retenus$postes$parametres",
              list(pa$motif_arret[pa$poste == "sinistres_declares_non_regles"], pa$motif_arret[pa$poste == "total"],
                   unique(pa$segmentation), ns$lire_liste(charToRaw(pr_af$parametres[pr_af$poste == "sinistres_declares_non_regles"]))$identifiant_arret,
                   ns$lire_liste(charToRaw(pr_af$parametres[pr_af$poste == "capitaux_non_reclames"]))$identifiant_arret),
              list(rep("affiliation_non_determinee", 2L), rep("poste_arrete:sinistres_declares_non_regles", 2L),
                   c("ensemble", "nature_contrat"), "DO1", NULL))
b_ar <- base
b_ar$garanties_souscrites$taux_technique_tarif[2L] <- -1   # hors domaine : refus de valeur sur une colonne lue par P3 seul
r_ar <- calculer_provisions(b_ar, p_c1, tid)
pr <- r_ar$provisions
verifier_egal("refus de valeur sur une colonne lue par P3 seul : P3 arrêté (ensemble et segments de P1, P2 et des tardifs), totaux arrêtés, P1 et P2 calculés",
              list(pr$statut_calcul[pr$poste == "provision_mathematique_temporaire_deces"],
                   pr$segment[pr$poste == "provision_mathematique_temporaire_deces"],
                   unique(pr$statut_calcul[pr$poste == "total"]), unique(pr$motif_arret[pr$poste == "total"]),
                   unique(pr$statut_calcul[pr$poste %in% c("sinistres_declares_non_regles", "capitaux_non_reclames")])),
              list(rep("arrete", 3L), c("ensemble", "collectif_obligatoire", "non_determine"), "arrete",
                   "poste_arrete:provision_mathematique_temporaire_deces", "calcule"))

section("refus d'appel (ADR 0010, point 11 (a)) : aucun objet rendu")
verifier_egal("plan invalide, table absente, empreinte discordante, données qui ne sont pas une liste de data.frame, arrêté postérieur à l'extraction",
              list(motif_de(calculer_provisions(base, within(p_c1, graine <- 1.5), tid)),
                   motif_de(calculer_provisions(base, p_c1, tid["tme_fictive_b2"])),
                   motif_de(calculer_provisions(base, within(p_c1, tables$serie_tme$empreinte <- strrep("0", 32L)), tid)),
                   motif_de(calculer_provisions(list(1), p_c1, tid)),
                   motif_de(calculer_provisions(base, within(p_c1, arrete <- D("2026-06-30")), tid))),
              list("plan_invalide", "table_absente", "empreinte_discordante", "liste_invalide", "arrete_posterieur_extraction"))
verifier_egal("declaration_manquante : plan sans les seuils D02c que le bilan demande (six declarations_requises, m8)",
              motif_de(calculer_provisions(base, within(p_c1, donnees <- list()), tid)), "declaration_manquante")
# #89 (erratum v1.0.26, M849 ; avant : plan_invalide, « règle de segmentation reportée après B2 ») :
# adherent restituée avec son segment désigné ; sans segment_non_determine, plan_incomplet dès
# valider_plan() (étape plan), le même refus que calculer_provisions()
verifier_egal("segmentation de règle adherent (#89) : sans segment_non_determine, plan_incomplet dès valider_plan() (étape plan), le même refus que calculer_provisions() ; avec, restituée ; ligne_activite, contrat et annee_survenance restituées",
              list(motif_de(valider_plan(within(p_c1, perimetre$segmentations <- list(a = list(regle = "adherent"))))),
                   motif_de(calculer_provisions(base, within(p_c1, perimetre$segmentations <- list(a = list(regle = "adherent"))), tid)),
                   tryCatch(calculer_provisions(base, within(p_c1, perimetre$segmentations <- list(a = list(regle = "adherent"))), tid),
                            refus_provie = function(e) e$module),
                   motif_de(calculer_provisions(base, within(p_c1, perimetre$segmentations <- list(
                     a = list(regle = "adherent", segment_non_determine = "sans_adherent"))), tid)),
                   motif_de(calculer_provisions(base, within(p_c1, perimetre$segmentations <- list(
                     l = list(regle = "ligne_activite", correspondance = list(deces = "ldec"), segment_non_determine = "non_determine"), c = list(regle = "contrat", segment_non_determine = "non_determine"),
                     s = list(regle = "annee_survenance"))), tid))),
              list("plan_incomplet", "plan_incomplet", "plan", "aucun", "aucun"))
verifier("declarations_requises vide et aucune action non_declaree dans le bilan du résultat (C1, J3, V1)",
         all(vapply(list(r_c1, j3$r, v1$r), function(r) {
           nrow(r$donnees$declarations_requises) == 0L && !any(r$donnees$enjeu$action %in% "non_declaree")
         }, NA)))

section("segments (segments_vue(), module donnees) et cellules par segment")
# types d'unités des postes du plan de C1, comme les passe calculer_provisions() (colonne `unite`
# du catalogue, #85)
unites_c1 <- ns$.postes_plan(canoniser_plan(p_c1), catalogue_garanties())[c("garantie", "famille", "unite")]
# unités lignes de la vue seules (ADR 0013, point 12) : le poste des tardifs (survenances) n'est pas passé
unites_c1 <- unites_c1[unites_c1$unite %in% c("dossiers", "contrats"), , drop = FALSE]
s <- r_c1$donnees$segments
verifier_egal("C1 : segments nature_contrat : cinq dossiers (CTC1) et trois contrats",
              list(names(s), s$id_contrat, s$id_dossier, s$segment),
              list(c("id_dossier", "id_sinistre", "id_contrat", "segmentation", "segment"),
                   c("CTC1", rep("CTC1", 5L), "CTI1", "CTI3"), c(NA, "DOR1", "DOR3", "DOR4", "DOR5A", "DOR5B", NA, NA),
                   c(rep("collectif_obligatoire", 6L), "individuel", "individuel")))
r_seg <- calculer_provisions(base, within(p_c1, perimetre$segmentations <- list(
  ct = list(regle = "contrat", segment_non_determine = "non_determine"), la = list(regle = "ligne_activite", correspondance = list(deces = "ldec"), segment_non_determine = "non_determine"))), tid)
q <- r_seg$provisions
verifier("segmentations contrat et ligne_activite : total par contrat = somme des postes du contrat ; ligne d'activité ldec + segment non_determine des tardifs (M904, 0 sur C1) = total ensemble",
         egal_mixte(q$montant[q$poste == "total" & q$segmentation == "ct" & q$segment == "CTI1"], 3046.4321195552) &&
           identical(q$segment[q$poste == "total" & q$segmentation == "la"], c("ldec", "non_determine")) &&
           egal_mixte(sum(q$montant[q$poste == "total" & q$segmentation == "la"]), q$montant[q$poste == "total" & q$segmentation == "ensemble"]) &&
           egal_mixte(sum(q$montant[q$poste == "total" & q$segmentation == "ct"]),
                      q$montant[q$poste == "total" & q$segmentation == "ensemble"]))
# annee_survenance (§ 2.2 et § 5.5, erratum v1.0.12) : P1 et P2, année de survenance du sinistre
# du dossier ; P3, segment hors_survenance.
r_an <- calculer_provisions(base, within(p_c1, perimetre$segmentations <- list(an = list(regle = "annee_survenance"))), tid)
q_an <- r_an$provisions[r_an$provisions$segmentation == "an", ]
q_en <- r_an$provisions[r_an$provisions$segmentation == "ensemble", ]
# tardifs (#259) : une unité par année de survenance 2017 à 2025 (année de début de la période,
# règle U2), toutes à 0 exact sur C1 ; totaux des années sans autre poste : 0
q_tard <- q_an[q_an$poste == "tardifs", ]
q_tot <- q_an[q_an$poste == "total" & !(q_an$segment %in% c("2024", "hors_survenance")), ]
verifier_egal("annee_survenance (C1), tardifs (#259) : segments 2017 à 2025 (année de début de la période), 0 exact, nombre_dossiers 0 ; totaux des années hors 2024 : 0 exact",
              list(q_tard$segment, unique(q_tard$montant), unique(q_tard$statut_resultat), unique(q_tard$nombre_dossiers),
                   q_tot$segment, unique(q_tot$montant), unique(q_tot$statut_resultat)),
              list(as.character(2017:2025), 0, "exact", 0L, as.character(c(2017:2023, 2025)), 0, "exact"))
q_an <- q_an[q_an$poste != "tardifs" & !(q_an$poste == "total" & !(q_an$segment %in% c("2024", "hors_survenance"))), ]
verifier_egal("annee_survenance (C1) : P1 et P2 au segment 2024 (survenances 2024-07-01), P3 au segment hors_survenance ; montants, dossiers et statuts des cellules ensemble ; totaux 2024 = P1 + P2, hors_survenance = P3",
              list(paste(q_an$poste, q_an$segment), q_an$montant[q_an$poste != "total"], q_an$nombre_dossiers,
                   q_an$statut_resultat, q_an$montant[q_an$poste == "total"]),
              list(c("capitaux_non_reclames 2024", "provision_mathematique_temporaire_deces hors_survenance",
                     "sinistres_declares_non_regles 2024", "total 2024", "total hors_survenance"),
                   q_en$montant[match(c("capitaux_non_reclames", "provision_mathematique_temporaire_deces",
                                        "sinistres_declares_non_regles"), q_en$poste)],
                   c(1L, 0L, 4L, 5L, 0L), c("exact", "approximation_numerique", "jugement_expert", "jugement_expert",
                                            "approximation_numerique"),
                   c(sum(sort(q_en$montant[q_en$poste %in% c("capitaux_non_reclames", "sinistres_declares_non_regles")])),
                     q_en$montant[q_en$poste == "provision_mathematique_temporaire_deces"])))
b_an <- base
b_an$sinistres$date_survenance[b_an$sinistres$id_sinistre == "SIR1"] <- D("2023-12-31")
s_an <- ns$segments_vue(b2_vue(b_an, A1, p_c1$donnees, p_c1$conventions), list(an = list(regle = "annee_survenance")), unites_c1)
verifier_egal("segments_vue(), annee_survenance : année civile de sinistres.date_survenance (SIR1 au 2023-12-31 : 2023), hors_survenance pour chaque contrat",
              list(s_an$id_dossier, s_an$segment),
              list(c(NA, "DOR1", "DOR3", "DOR4", "DOR5A", "DOR5B", NA, NA),
                   c("hors_survenance", "2023", "2024", "2024", "2024", "2024", "hors_survenance", "hors_survenance")))
# C89-8 : test reciblé sur une règle inconnue (avant #89 : adherent, hors de REGLES_SEGMENTATION_B2)
verifier("C89-8 : segments_vue() : une règle hors de REGLES_SEGMENTATION (plan non validé) est une erreur interne, non un refus",
         grepl("^autre : erreur interne de provie : r.{1,8}gle de segmentation hors de REGLES_SEGMENTATION \\(inconnue\\)",
               motif_de(ns$segments_vue(b2_vue(base, A1, p_c1$donnees, p_c1$conventions),
                                        list(a = list(regle = "inconnue")), unites_c1))))
verifier("jeux sans segmentation : segments vides, cellules ensemble seules",
         nrow(v1$r$donnees$segments) == 0L && all(v1$r$provisions$segmentation == "ensemble"))

section("#89 : règles adherent, secteur_activite, college et gestionnaire (spécification de B2, § 2.2 et § 6.4, point 10, erratum v1.0.26)")
# Plans de test : copie du plan de C1 (segmentation nature_contrat gardée), une segmentation
# ajoutée ; la base construite n'est pas modifiée dans son constructeur, les tests mutent des
# copies (avis 0b-1, G6). Valeurs attendues : témoins de l'avis 0b-1 (G6, m16.R), obtenus par un
# chemin indépendant (unités de r$dossiers et cellules de la segmentation contrat), remesurés.
# Avant #89 (efd731d) : chaque plan est refusé plan_invalide, « règle de segmentation reportée
# après B2 ».
ensemble89 <- function(r) {
  q <- r$provisions[r$provisions$segmentation == "ensemble", ]
  rownames(q) <- NULL
  q
}
seg89 <- function(regle, libelle = "nd") list(s = list(regle = regle, segment_non_determine = libelle))
calc89 <- function(b, regle, libelle = "nd") {
  calculer_provisions(b, within(p_c1, perimetre$segmentations <- c(perimetre$segmentations, seg89(regle, libelle))), tid)
}
P1_89 <- "sinistres_declares_non_regles"
P2_89 <- "capitaux_non_reclames"
P3_89 <- "provision_mathematique_temporaire_deces"
cellules89 <- function(r, poste) {
  q <- r$provisions[r$provisions$segmentation == "s" & r$provisions$poste == poste, , drop = FALSE]
  list(segment = q$segment, montant = q$montant, nombre = q$nombre_dossiers, statut = unique(q$statut_calcul))
}
temoin89 <- function(nom, r, attendu) {
  obtenu <- lapply(c(P1_89, P2_89, P3_89, "total"), function(po) cellules89(r, po))
  verifier(nom, all(vapply(seq_along(attendu), function(h) {
    a <- attendu[[h]]
    o <- obtenu[[h]]
    identical(o$segment, a$segment) && egal_mixte(o$montant, a$montant) && identical(o$nombre, a$nombre) &&
      identical(o$statut, "calcule")
  }, NA)))
}
b_ad <- base
r_ad <- calc89(b_ad, "adherent")
temoin89("C89-2, adherent, base telle quelle : ADC1 pour CTC1 et ses dossiers, contrats individuels (CTI1, CTI3) au libellé",
         r_ad, list(list(segment = "ADC1", montant = 337225.95910136978, nombre = 4L),
                    list(segment = "ADC1", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("ADC1", "nd"), montant = c(565.31506849315065, 3710.6709819939083), nombre = c(0L, 0L)),
                    list(segment = c("ADC1", "nd"), montant = c(441727.27416986291, 3710.6709819939083), nombre = c(5L, 0L))))
b_se <- base
b_se$adherents$secteur_activite[b_se$adherents$id_adherent == "ADC1"] <- "S1"
r_se <- calc89(b_se, "secteur_activite")
temoin89("C89-2, secteur_activite, ADC1 au secteur S1 : mêmes montants que adherent, S1 à la place d'ADC1",
         r_se, list(list(segment = "S1", montant = 337225.95910136978, nombre = 4L),
                    list(segment = "S1", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("S1", "nd"), montant = c(565.31506849315065, 3710.6709819939083), nombre = c(0L, 0L)),
                    list(segment = c("S1", "nd"), montant = c(441727.27416986291, 3710.6709819939083), nombre = c(5L, 0L))))
r_se0 <- calc89(base, "secteur_activite")
# poste maintien_garantie_deces (#414), sans unité donc sans cellule de segment, écarté
q_se0 <- r_se0$provisions[r_se0$provisions$poste != POSTE_MAINTIEN, ]
verifier_egal("C89-2, secteur_activite, base telle quelle (secteur d'ADC1 manquant) : un seul segment, le libellé, de cellules égales aux cellules ensemble",
              list(unique(q_se0$segment[q_se0$segmentation == "s"]),
                   q_se0$montant[q_se0$segmentation == "s"], q_se0$nombre_dossiers[q_se0$segmentation == "s"]),
              list("nd", q_se0$montant[q_se0$segmentation == "ensemble"], q_se0$nombre_dossiers[q_se0$segmentation == "ensemble"]))
b_ge <- base
b_ge$sinistres$gestionnaire[b_ge$sinistres$id_sinistre %in% c("SIR5A", "SIR5B")] <- "DEL1"
b_ge$contrats$date_debut_gestion[b_ge$contrats$id_contrat == "CTI3"] <- D("2026-02-01")
r_ge <- calc89(b_ge, "gestionnaire")
temoin89("C89-2, gestionnaire, SIR5A et SIR5B au délégataire DEL1, début de gestion de CTI3 au 2026-02-01 (après l'arrêté) : dossiers par sinistres.gestionnaire, CTI3 au libellé",
         r_ge, list(list(segment = c("DEL1", "interne"), montant = c(168485.45279999997, 168740.50630136984), nombre = c(2L, 2L)),
                    list(segment = "interne", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("interne", "nd"), montant = c(3611.747188048319, 664.23886243873983), nombre = c(0L, 0L)),
                    list(segment = c("DEL1", "interne", "nd"), montant = c(168485.45279999997, 276288.25348941813, 664.23886243873983),
                         nombre = c(2L, 3L, 0L))))
# GSC2 : copie de GSC1 (CTC1), collège « cadres », sans dossier ni cotisation
gsc2 <- function(college) {
  b <- base
  g <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GSC1", ]
  g$id_garantie_souscrite <- "GSC2"
  g$college <- college
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  b
}
b_co <- gsc2("cadres")
r_co <- calc89(b_co, "college")
temoin89("C89-2, college, GSC2 (copie de GSC1, collège cadres) : dossiers au collège de leur garantie souscrite (ensemble), CTC1 à la réunion triée « cadres;ensemble », contrats individuels à ensemble ; total du libellé nd : unités des tardifs (0, #259)",
         r_co, list(list(segment = "ensemble", montant = 337225.95910136978, nombre = 4L),
                    list(segment = "ensemble", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("cadres;ensemble", "ensemble"), montant = c(565.31506849315065, 3710.6709819939083),
                         nombre = c(0L, 0L)),
                    list(segment = c("cadres;ensemble", "ensemble", "nd"), montant = c(565.31506849315065, 444872.63008336368, 0),
                         nombre = c(0L, 5L, 0L))))
verifier_egal("C89-2, college, GSC2 : aucun refus, cellules ensemble identiques à C1",
              list(nrow(r_co$donnees$refus_tables), ensemble89(r_co)),
              list(0L, ensemble89(r_c1)))
# C89-3 et C89-4 : pour chaque poste (et le total) et chaque règle, somme des segments égale à la
# cellule ensemble ; cellules ensemble et segmentation nature_contrat identical() au plan sans
# la segmentation (même base)
paires89 <- list(list(r_ad, base), list(r_se, b_se), list(r_se0, base), list(r_ge, b_ge), list(r_co, b_co))
verifier("C89-3 : pour chaque poste, le total et chacune des quatre règles, somme des cellules de segment égale à la cellule ensemble",
         all(vapply(paires89, function(x) {
           q <- x[[1L]]$provisions
           all(vapply(unique(q$poste), function(po) {
             egal_mixte(sum(sort(q$montant[q$poste == po & q$segmentation == "s"])), q$montant[q$poste == po & q$segmentation == "ensemble"]) &&
               sum(q$nombre_dossiers[q$poste == po & q$segmentation == "s"]) == q$nombre_dossiers[q$poste == po & q$segmentation == "ensemble"]
           }, NA))
         }, NA)))
verifier("C89-4 : cellules ensemble et nature_contrat (totaux compris) identical() entre le plan avec et le plan sans la segmentation",
         all(vapply(paires89, function(x) {
           q <- x[[1L]]$provisions
           q0 <- calculer_provisions(x[[2L]], p_c1, tid)$provisions
           avec <- q[q$segmentation != "s", ]
           rownames(avec) <- NULL
           identical(avec, q0)
         }, NA)))
# C89-5 : contre-témoin de F2 (constat 11 du plan, m10.R) : contrats.gestionnaire manquant sur
# CTC1 (refus de portée ligne), plan sans segmentation par gestionnaire : aucun poste arrêté ;
# avec la segmentation gestionnaire : CTC1 au libellé, aucun arrêt
b_f2 <- base
b_f2$contrats$gestionnaire[b_f2$contrats$id_contrat == "CTC1"] <- NA
r_f2 <- calculer_provisions(b_f2, p_c1, tid)
q_f2 <- r_f2$provisions[r_f2$provisions$segmentation == "ensemble", ]
verifier("C89-5 : contrats.gestionnaire manquant sur CTC1, plan sans gestionnaire : total 445 437,94515185681 calculé, trois postes calculés, refus de portée ligne",
         egal_mixte(q_f2$montant[q_f2$poste == "total"], 445437.94515185681) && all(q_f2$statut_calcul == "calcule") &&
           identical(r_f2$donnees$refus_tables$motif, "manquant_obligatoire"))
r_f2g <- calc89(b_f2, "gestionnaire")
temoin89("C89-5 : même base, segmentation gestionnaire : CTC1 (P3) au libellé, dossiers à interne (sinistres.gestionnaire), aucun arrêt",
         r_f2g, list(list(segment = "interne", montant = 337225.95910136978, nombre = 4L),
                     list(segment = "interne", montant = 103935.99999999999, nombre = 1L),
                     list(segment = c("interne", "nd"), montant = c(3710.6709819939083, 565.31506849315065), nombre = c(0L, 0L)),
                     list(segment = c("interne", "nd"), montant = c(444872.63008336368, 565.31506849315065), nombre = c(5L, 0L))))
# clé indéterminée d'un dossier : sinistres.gestionnaire blanc sur SIR1 (refus chaine_vide de
# portée ligne, colonne lue par aucun poste) : DOR1 au libellé, P1 calculé ; DOR1 vaut
# 104 975,359999999986 (avis 0b-1, G6)
b_bl <- base
b_bl$sinistres$gestionnaire[b_bl$sinistres$id_sinistre == "SIR1"] <- " "
r_bl <- calc89(b_bl, "gestionnaire")
s_bl <- r_bl$donnees$segments[r_bl$donnees$segments$segmentation == "s", ]
c_bl <- cellules89(r_bl, P1_89)
verifier("clé indéterminée, valeur refusée : sinistres.gestionnaire blanc sur SIR1 (chaine_vide) : DOR1 au libellé, P1 calculé ; segment nd de P1 égal au montant de DOR1",
         identical(s_bl$segment[s_bl$id_dossier %in% "DOR1"], "nd") && identical(r_bl$donnees$refus_tables$motif, "chaine_vide") &&
           identical(c_bl$segment, c("interne", "nd")) && identical(c_bl$statut, "calcule") &&
           egal_mixte(c_bl$montant[2L], 104975.359999999986) && identical(c_bl$nombre, c(3L, 1L)))
# C89-6 : collision : valeur de clé lue égale au libellé : refus plan_invalide (module donnees),
# message qui nomme la segmentation et la valeur ; pour un contrat sous college, chaque collège
# lu (CTC1 : « cadres;ensemble », collège cadres égal au libellé)
refus89 <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) e)
e_ge <- refus89(calc89(base, "gestionnaire", "interne"))
e_co <- refus89(calc89(b_co, "college", "cadres"))
verifier("C89-6 : collision, libellé interne de la segmentation gestionnaire : plan_invalide (donnees), segmentation et valeur nommées",
         !is.null(e_ge) && identical(e_ge$motif, "plan_invalide") && identical(e_ge$module, "donnees") &&
           grepl("perimetre$segmentations$s$segment_non_determine", conditionMessage(e_ge), fixed = TRUE) &&
           grepl("segmentation s, valeur ", conditionMessage(e_ge), fixed = TRUE) && identical(e_ge$recu, "interne"))
verifier("C89-6 : collision, libellé cadres de la segmentation college : un collège de CTC1 (réunion cadres;ensemble) lui est égal : plan_invalide",
         !is.null(e_co) && identical(e_co$motif, "plan_invalide") && identical(e_co$recu, "cadres"))
# C89-6 (reprise, D1) : une valeur de segment déterminée égale au libellé est aussi une collision :
# GSC2 au collège cadres, collège de CTI3 manquant (CTI3 au libellé), libellé « cadres;ensemble »,
# réunion des collèges de CTC1 (avant la reprise : aucun refus, P3 « cadres;ensemble »
# 1 229,5539309318906, CTC1 et CTI3 confondus)
b_cv <- b_co
b_cv$garanties_souscrites$college[b_cv$garanties_souscrites$id_contrat == "CTI3"] <- NA
e_cv <- refus89(calc89(b_cv, "college", "cadres;ensemble"))
verifier("C89-6 : collision sur la valeur restituée : libellé cadres;ensemble égal à la réunion des collèges de CTC1 (CTI3 de collège manquant) : plan_invalide (donnees), segmentation et valeur nommées",
         !is.null(e_cv) && identical(e_cv$motif, "plan_invalide") && identical(e_cv$module, "donnees") &&
           grepl("segmentation s, valeur ", conditionMessage(e_cv), fixed = TRUE) &&
           grepl("cadres;ensemble", conditionMessage(e_cv), fixed = TRUE) && identical(e_cv$recu, "cadres;ensemble"))
# D4 (i) : GSC2 (copie de GSC1) de collège manquant (refus manquant_obligatoire de portée ligne,
# garantie souscrite sans dossier) : P1 et P2 calculés ; CTC1 au libellé (un collège
# indéterminé : tout le contrat), contrats individuels à ensemble
b_cna <- gsc2(NA_character_)
r_cna <- calc89(b_cna, "college")
temoin89("D4 (i) : GSC2 de collège manquant : CTC1 (P3) au libellé, dossiers à ensemble, aucun arrêt",
         r_cna, list(list(segment = "ensemble", montant = 337225.95910136978, nombre = 4L),
                     list(segment = "ensemble", montant = 103935.99999999999, nombre = 1L),
                     list(segment = c("ensemble", "nd"), montant = c(3710.6709819939083, 565.31506849315065), nombre = c(0L, 0L)),
                     list(segment = c("ensemble", "nd"), montant = c(444872.63008336368, 565.31506849315065), nombre = c(5L, 0L))))
verifier_egal("D4 (i) : refus manquant_obligatoire de portée ligne sur garanties_souscrites.college",
              as.list(r_cna$donnees$refus_tables[c("table", "colonne", "motif", "portee")]),
              list(table = "garanties_souscrites", colonne = "college", motif = "manquant_obligatoire", portee = "ligne"))
# D4 (ii) : contrats.date_debut_gestion manquante sur CTI1, segmentation gestionnaire : CTI1 au
# libellé (gestionnaire inconnu à l'arrêté), aucun poste arrêté
b_dna <- base
b_dna$contrats$date_debut_gestion[b_dna$contrats$id_contrat == "CTI1"] <- NA
r_dna <- calc89(b_dna, "gestionnaire")
temoin89("D4 (ii) : date_debut_gestion manquante sur CTI1 : CTI1 (P3) au libellé, aucun arrêt",
         r_dna, list(list(segment = "interne", montant = 337225.95910136978, nombre = 4L),
                     list(segment = "interne", montant = 103935.99999999999, nombre = 1L),
                     list(segment = c("interne", "nd"), montant = c(1229.5539309318906, 3046.4321195551684), nombre = c(0L, 0L)),
                     list(segment = c("interne", "nd"), montant = c(442391.5130323016783, 3046.4321195551684), nombre = c(5L, 0L))))
verifier_egal("D4 (ii) : refus manquant_obligatoire de portée ligne sur contrats.date_debut_gestion",
              as.list(r_dna$donnees$refus_tables[c("table", "colonne", "motif", "portee")]),
              list(table = "contrats", colonne = "date_debut_gestion", motif = "manquant_obligatoire", portee = "ligne"))
# C89-7 : collège à espace insécable (G7, M830, #232, m19.R) : GSC2 de collège « cadres » U+00A0
# « B » ; segment restitué tel quel, trié par octets
b_nb <- gsc2("cadres\u00a0B")
r_nb <- calc89(b_nb, "college")
# segments dans l'ordre des cellules (P2 : ensemble ; P3 : CTC1, puis ensemble ; tardifs : libellé nd, #259)
s_nb <- unique(r_nb$provisions$segment[r_nb$provisions$segmentation == "s"])
verifier_egal("C89-7 : collège à espace insécable : admis (0 refus), total ensemble 445 437,94515185681 inchangé, segment de CTC1 égal aux octets lus joints (63 61 64 72 65 73 c2 a0 42 ; « ; » ; ensemble)",
              list(nrow(r_nb$donnees$refus_tables), lapply(s_nb, charToRaw),
                   identical(ensemble89(r_nb), ensemble89(r_c1))),
              list(0L, list(charToRaw("ensemble"), as.raw(c(0x63, 0x61, 0x64, 0x72, 0x65, 0x73, 0xc2, 0xa0, 0x42, 0x3b, 0x65, 0x6e,
                                                             0x73, 0x65, 0x6d, 0x62, 0x6c, 0x65)), charToRaw("nd")), TRUE))
# C89-8 : une seule liste de règles, dans `donnees` ; ses huit règles dérivées de la table des
# lectures (F2), dont les colonnes sont des colonnes du dictionnaire et hors de lectures.csv pour
# les règles à segment désigné (sauf garanties_souscrites.college, lue par P1 et P2)
lect89 <- ns$LECTURES_SEGMENTATION
dico89 <- dictionnaire()$colonnes
lu89 <- utils::read.csv(system.file("extdata", "garanties", "lectures.csv", package = "provie"), stringsAsFactors = FALSE)
verifier_egal("C89-8 : REGLES_SEGMENTATION tenue par donnees seule (plan ne la définit plus, REGLES_SEGMENTATION_B2 retirée), dérivée de LECTURES_SEGMENTATION",
              list(any(grepl("^REGLES_SEGMENTATION", readLines(file.path(racine, "R", "plan.R"), warn = FALSE))),
                   exists("REGLES_SEGMENTATION_B2", envir = ns, inherits = FALSE), ns$REGLES_SEGMENTATION,
                   sort(unique(lect89$regle[lect89$segment_non_determine]), method = "radix")),
              list(FALSE, FALSE, c("contrat", "adherent", "college", "gestionnaire", "nature_contrat", "secteur_activite",
                                   "annee_survenance", "ligne_activite"),
                   c("adherent", "college", "gestionnaire", "secteur_activite")))
cles_lu89 <- paste(lu89$table, lu89$colonne, sep = ".")
nd89 <- lect89[lect89$segment_non_determine, ]
verifier_egal("C89-8 (F2) : chaque colonne de LECTURES_SEGMENTATION est une colonne du dictionnaire ; colonnes des règles à segment désigné lues par aucun poste (lectures.csv), sauf garanties_souscrites.college",
              list(all(paste(lect89$table, lect89$colonne) %in% paste(dico89$table, dico89$colonne)),
                   sort(unique(paste(nd89$table, nd89$colonne, sep = ".")[paste(nd89$table, nd89$colonne, sep = ".") %in% cles_lu89]),
                        method = "radix")),
              list(TRUE, "garanties_souscrites.college"))
# D4 (v) : lignes déclaratives de LECTURES_SEGMENTATION (segment_non_determine faux) : la colonne
# est lue (lectures.csv) par chaque poste du catalogue qui valorise ce type d'unité
postes89 <- catalogue_garanties()$postes
decl89 <- lect89[!lect89$segment_non_determine, ]
manque89 <- unlist(lapply(seq_len(nrow(decl89)), function(i) {
  pp <- postes89[postes89$unite == decl89$unite[i], c("code_garantie", "poste"), drop = FALSE]
  cle <- paste(pp$code_garantie, pp$poste, decl89$table[i], decl89$colonne[i], sep = ".")
  if (nrow(pp) == 0L) paste(decl89$regle[i], decl89$unite[i], "sans poste")
  else cle[!(cle %in% paste(lu89$code_garantie, lu89$poste, lu89$table, lu89$colonne, sep = "."))]
}))
verifier_egal("D4 (v) : chaque ligne déclarative de LECTURES_SEGMENTATION (sept) est lue par chaque poste qui valorise son type d'unité",
              list(nrow(decl89), as.character(manque89)), list(7L, character(0)))
# C89-9 : forme de la restitution (§ 6.4) inchangée : colonnes des cellules et des segments
verifier_egal("C89-9 : forme du § 6.4 inchangée : colonnes de provisions et des cinq colonnes de segments (F1)",
              lapply(list(r_ad, r_se, r_ge, r_co), function(r) list(names(r$provisions), names(r$donnees$segments))),
              rep(list(list(names(r_c1$provisions), c("id_dossier", "id_sinistre", "id_contrat", "segmentation", "segment"))), 4L))

section("#85 : unité de calcul déclarée par le catalogue (spécification de B2, § 4.1 et § 6.4, point 1, erratum v1.0.26)")
# Sorties des familles du plan de C1, assemblées comme dans calculer_provisions() ; le
# « catalogue fictif » est une copie des postes du plan où la famille de P3 est changée, son
# unité gardée (la cellule rendue par la famille est inchangée).
cp85 <- canoniser_plan(p_c1)
cat85 <- catalogue_garanties()
pp85 <- ns$.postes_plan(cp85, cat85)
# postes de B2 seuls (le poste combiné des tardifs, #259, n'a pas de sortie de famille ici)
pp85 <- pp85[pp85$famille != "combinaison", , drop = FALSE]
rownames(pp85) <- NULL
rt85 <- ns$resoudre_tables(cp85$tables, tid, ns$.usages_exiges(pp85, cp85, cat85))
vue85 <- ns$vue_a_date(base, cp85$arrete, cp85$donnees, cp85$conventions)
sorties85 <- lapply(seq_len(nrow(pp85)), function(i) {
  if (pp85$famille[i] == "engagement") ns$calculer_engagement(vue85, cp85, rt85$tables, cat85, pp85$garantie[i], pp85$poste[i])
  else ns$calculer_risque_en_cours(vue85, cp85, rt85$tables, cat85, pp85$garantie[i], pp85$poste[i])
})
p3 <- "provision_mathematique_temporaire_deces"
verifier_egal("#85 : postes du plan de C1 : unité du catalogue (dossiers, dossiers, contrats ; dossiers pour maintien_garantie_deces, #414)", pp85$unite,
              c("dossiers", "dossiers", "contrats", "dossiers"))
agreger85 <- function(pp, segments = ns$segments_vue(vue85, cp85$perimetre$segmentations, pp[c("garantie", "famille", "unite")]),
                      sorties = sorties85) {
  ns$.agreger(pp, sorties, segments, names(cp85$perimetre$segmentations), cp85, cat85)
}
# cellules de C1 hors du poste des tardifs (#259) : ses cellules (0) et le segment
# nature_contrat/non_determine de ses unités, que les sorties assemblées ici ne portent pas
sans_tardifs85 <- function(q) {
  q <- q[q$poste != "tardifs" & !(q$segmentation == "nature_contrat" & q$segment == "non_determine"), , drop = FALSE]
  rownames(q) <- NULL
  q
}
verifier("#85 : .agreger() sur les sorties assemblées : cellules identiques à celles de calculer_provisions() (C1, hors tardifs)",
         identical(agreger85(pp85), sans_tardifs85(r_c1$provisions)))
# C85-2 : P3 en famille engagement, unité contrats. Avant (#85, unité déduite de la famille) :
# .unites() lisait l'élément `dossiers` (vide) de la sortie de P3, 0 unité, sans erreur, aucune
# cellule de segment de P3 (avis 0b-1, m7.R, (1)).
pp_f <- pp85
pp_f$famille[pp_f$poste == p3] <- "engagement"
q_f <- agreger85(pp_f)
c3 <- q_f[q_f$poste == p3, , drop = FALSE]
verifier("C85-2 : P3 en famille engagement, unité contrats : segments nature_contrat déterminés (collectif_obligatoire, individuel), somme des cellules de segment = cellule ensemble ; cellules identiques à celles de C1",
         identical(c3$segment[c3$segmentation != "ensemble"], c("collectif_obligatoire", "individuel")) &&
           egal_mixte(sum(c3$montant[c3$segmentation != "ensemble"]), c3$montant[c3$segmentation == "ensemble"]) &&
           identical(q_f, sans_tardifs85(r_c1$provisions)))
# C85-3 : CTI1 exclu (D02a, date_debut_gestion avant date_effet) pour une famille ; population
# d'un type d'unité = réunion sur les familles qui le valorisent. Avant (#85) : un poste
# d'engagement qui valorise CTI1, exclu pour risque_en_cours seulement, finissait en erreur
# interne « segment indéterminé » (avis 0b-1, m7.R, (2)).
b85 <- base
b85$contrats$date_debut_gestion[b85$contrats$id_contrat == "CTI1"] <- D("2023-01-01")
vue_excl85 <- function(famille) {
  q <- p_c1
  q$donnees$exclusions <- data.frame(motif = "D02a", famille = ns$FAMILLES_CALCUL,
                                     action = ifelse(ns$FAMILLES_CALCUL == famille, "exclure", "conserver"),
                                     stringsAsFactors = FALSE)
  cq <- canoniser_plan(q)
  ns$vue_a_date(b85, cq$arrete, cq$donnees, cq$conventions)
}
v_rec85 <- vue_excl85("risque_en_cours")
v_eng85 <- vue_excl85("engagement")
contrats85 <- function(v, unites) {
  s <- ns$segments_vue(v, list(ct = list(regle = "contrat")), unites)
  s$id_contrat[is.na(s$id_dossier)]
}
u_double <- rbind(pp85[c("garantie", "famille", "unite")],
                  data.frame(garantie = "deces", famille = "engagement", unite = "contrats", stringsAsFactors = FALSE))
verifier_egal("C85-3 : CTI1 exclu pour risque_en_cours, seule famille qui valorise les contrats : hors de la population ; exclu pour engagement seulement : gardé ; contrats valorisés aussi par engagement (réunion) : gardé",
              list(contrats85(v_rec85, pp85[c("garantie", "famille", "unite")]),
                   contrats85(v_eng85, pp85[c("garantie", "famille", "unite")]),
                   contrats85(v_rec85, u_double)),
              list(c("CTC1", "CTI3"), c("CTC1", "CTI1", "CTI3"), c("CTC1", "CTI1", "CTI3")))
sortie_cti1 <- list(dossiers = sorties85[[1L]]$dossiers[0L, ],
                    contrats = data.frame(id_contrat = "CTI1", champ = "individuel", montant = 100, statut_resultat = "exact",
                                          stringsAsFactors = FALSE))
s_double <- ns$segments_vue(v_rec85, list(ct = list(regle = "contrat")), u_double)
verifier_egal("C85-3 : poste d'engagement qui valorise CTI1 (exclu pour risque_en_cours seulement) : segment déterminé, CTI1",
              ns$.segment_unites(ns$.unites(sortie_cti1, "contrats", s_double), s_double, "ct"), "CTI1")
verifier_egal("C85-3 : segments des dossiers inchangés par l'exclusion de CTI1 pour risque_en_cours (unités d'un autre type)",
              {
                s <- ns$segments_vue(v_rec85, list(ct = list(regle = "contrat")), pp85[c("garantie", "famille", "unite")])
                s$id_dossier[!is.na(s$id_dossier)]
              }, c("DOR1", "DOR3", "DOR4", "DOR5A", "DOR5B"))
# Unité lue dans le catalogue, non déduite de la famille : catalogue fictif où P3 passe en
# famille engagement, son unité gardée (tue le mutant « unite <- famille == engagement ? dossiers :
# contrats » de .postes_plan(), constat 2 de l'audit léger, m4.R)
cat_fictif <- cat85
cat_fictif$postes$famille[cat_fictif$postes$poste == p3] <- "engagement"
verifier_egal("#85 : .postes_plan() sur un catalogue fictif (P3 en famille engagement) : unité du catalogue (dossiers, dossiers, contrats ; survenances pour les tardifs ; dossiers pour maintien_garantie_deces, #414)",
              ns$.postes_plan(cp85, cat_fictif)$unite, c("dossiers", "dossiers", "contrats", "survenances", "dossiers"))
# C85-4 : contrôles des unités d'un poste calculé dans .agreger(), une fois par poste, par
# sorties construites (avant #85 : contrôles absents). Les lettres accentuées des messages
# d'erreur sont lues par « .{1,8} » : sous une locale C, stop() les rend en <U+00E9>.
sorties_dup <- sorties85
sorties_dup[[1L]]$dossiers <- sorties_dup[[1L]]$dossiers[c(1L, seq_len(nrow(sorties_dup[[1L]]$dossiers))), , drop = FALSE]
verifier("C85-4 : dossier valorisé deux fois par P1 (sortie construite) : erreur interne, unité en double",
         grepl("^autre : erreur interne de provie : unit.{1,8} en double dans la sortie du poste sinistres_declares_non_regles$",
               motif_de(agreger85(pp85, sorties = sorties_dup))))
# (a) P3 déclaré en unité dossiers : sa sortie porte un élément `dossiers` vide et ses contrats.
# Avant le contrôle d'exclusivité (audit léger, m6.R) : 0 unité restituée, sans erreur, et les
# cellules de segment de P3 disparaissaient.
pp_d <- pp85
pp_d$unite[pp_d$poste == p3] <- "dossiers"
motif_excl <- paste0("^autre : erreur interne de provie : 3 ligne\\(s\\) de type contrats dans la sortie du poste ", p3,
                     " d'unit.{1,8} dossiers$")
verifier("C85-4 (a) : P3 déclaré en unité dossiers (sortie de C1) : erreur interne d'exclusivité, non 0 unité restituée",
         grepl(motif_excl, motif_de(agreger85(pp_d))))
verifier("C85-4 (a) : de même sans segmentation déclarée (contrôle une fois par poste)",
         grepl(motif_excl, motif_de(ns$.agreger(pp_d, sorties85, ns$segments_vue(vue85, list(), pp_d[c("garantie", "famille", "unite")]),
                                                character(0), cp85, cat85))))
# (b) le même cas, montants de P3 tous nuls (cellule ensemble à 0) : l'identité du montant
# tiendrait (somme de 0 dossier = 0) ; seule l'exclusivité l'attrape
sorties_nul <- sorties85
i3 <- which(pp85$poste == p3)
sorties_nul[[i3]]$contrats$montant <- rep(0, nrow(sorties_nul[[i3]]$contrats))
sorties_nul[[i3]]$cellules$montant <- 0
verifier("C85-4 (b) : P3 déclaré en unité dossiers, montants de P3 tous nuls : erreur interne d'exclusivité",
         grepl(motif_excl, motif_de(agreger85(pp_d, sorties = sorties_nul))))
verifier("C85-4 (b) : témoin, P3 en unité contrats et montants nuls : aucune erreur, P3 ensemble 0",
         {
           q <- agreger85(pp85, sorties = sorties_nul)
           identical(q$montant[q$poste == p3 & q$segmentation == "ensemble"], 0)
         })
# (c) identité du montant violée : un dossier de P1 augmenté de 1 sans changer la cellule
sorties_id <- sorties85
sorties_id[[1L]]$dossiers$montant[1L] <- sorties_id[[1L]]$dossiers$montant[1L] + 1
verifier("C85-4 (c) : somme des unités de P1 différente de sa cellule ensemble (sortie construite) : erreur interne",
         grepl(paste0("^autre : erreur interne de provie : somme des unit.{1,8}s diff.{1,8}rente du montant de la cellule ensemble ",
                      "\\(poste sinistres_declares_non_regles\\)$"),
               motif_de(agreger85(pp85, sorties = sorties_id))))
pp_c <- pp85
pp_c$unite[pp_c$poste == "sinistres_declares_non_regles"] <- "contrats"
verifier("C85-4 : P1 déclaré en unité contrats, sortie sans élément contrats : erreur interne, non 0 unité restituée",
         grepl("^autre : erreur interne de provie : sortie sans .{1,8}l.{1,8}ment contrats", motif_de(agreger85(pp_c))))
pp_x <- pp85
pp_x$unite[pp_x$poste == p3] <- "lignes"
verifier("C85-4 : type d'unité hors de la liste du catalogue : erreur interne de segments_vue()",
         grepl("^autre : erreur interne de provie : type d'unit.{1,8} inconnu de segments_vue\\(\\) \\(lignes\\)",
               motif_de(agreger85(pp_x))))
# C85-6 : test de suppression : plus aucun nom de famille dans le code de segments_vue(),
# .unites() ni .segment_unites() (avant #85 : .unites() testait famille == "engagement")
familles85 <- sort(unique(c(ns$FAMILLES_CALCUL, ns$.FAMILLES_POSTE)), method = "radix")
corps85 <- function(f) paste(deparse(body(f), width.cutoff = 500L), collapse = "\n")
verifier_egal("C85-6 : aucun nom de famille dans segments_vue(), .unites() ni .segment_unites()",
              lapply(list(ns$segments_vue, ns$.unites, ns$.segment_unites), function(f) {
                familles85[vapply(familles85, function(x) grepl(paste0("\\b", x, "\\b"), corps85(f)), NA)]
              }), list(character(0), character(0), character(0)))
verifier("C85-6 : témoin du test de suppression : le nom engagement est trouvé dans le corps de calculer_provisions()",
         grepl("\\bengagement\\b", corps85(calculer_provisions)))

section("enjeu par poste (spécification donnees, § 4.5, point 3)")
en <- j3$r$donnees$enjeu
copies <- en[en$poste != "ensemble", ]
verifier_egal("J3 : copies par poste de l'enjeu : D01b de cotisations, famille risque_en_cours, garantie deces -> P3 (lit cotisations)",
              local({ u <- unique(copies[c("table", "motif", "famille", "garantie", "poste")]); rownames(u) <- NULL; u }),
              data.frame(table = "cotisations", motif = "D01b", famille = "risque_en_cours", garantie = "deces",
                         poste = "provision_mathematique_temporaire_deces", stringsAsFactors = FALSE))
verifier("J3 : enjeu du bilan de la vue retrouvé en retirant les copies par poste (rangées, ordre, valeurs)",
         local({
           vue <- ns$vue_a_date(j3$e$base, j3$e$plan$arrete, j3$e$plan$donnees, j3$e$plan$conventions)
           x <- en[en$poste == "ensemble", ]
           rownames(x) <- NULL
           identical(x, vue$bilan$enjeu)
         }))

# Rangée de refus (§ 6.4, point 7) : copiée vers les postes de postes_arretes de la même garantie,
# jointure par (table, colonne, motif) ; motif_fin est une colonne de la partie de ligne de fin
# des affiliations (§ 4.3) : un poste qui lit cette partie la lit (condition (1)), bien que
# lectures.csv ne nomme pas affiliations.motif_fin. Portée ligne (#72 ; erratum du projet de
# dictionnaire 1.6, § 11.5) : seuls les postes dont une unité lit la ligne refusée sont arrêtés.
# AFR5A est l'affiliation lue pour le capital reconstitué du dossier DOR5A, de P1 : P1 arrêté
# (hors_domaine, DOR5A), postes_arretes = P1, rangées deces de la table copiées vers P1 seul ;
# témoin AFR1 (dossier DOR1, de capital fixé : affiliation non lue) : aucun arrêt, postes_arretes
# NA, aucune copie (avant #72 : P1 et P2 arrêtés dans les deux cas, copies vers P1 puis P2)
mf <- function(id) {
  b <- base
  b$affiliations$motif_fin[b$affiliations$id_affiliation == id] <- "zzz"   # hors domaine : refus de portée ligne
  calculer_provisions(b, p_c1, tid)
}
r_mf <- mf("AFR5A")
en_mf <- r_mf$donnees$enjeu
co_mf <- en_mf[en_mf$poste != "ensemble", ]
pr_mf <- r_mf$provisions[r_mf$provisions$segmentation == "ensemble" & r_mf$provisions$poste != "total", ]
r_mf1 <- mf("AFR1")
verifier_egal("refus de portée ligne sur affiliations.motif_fin de AFR5A (capital reconstitué de DOR5A, P1) : P1 arrêté (hors_domaine, DOR5A), P2, P3, tardifs (aucune unité à valoriser) et maintien_garantie_deces (aucune unité, #414) calculés ; postes_arretes = P1 ; chaque rangée deces de la table copiée vers P1 seul ; témoin AFR1 (capital fixé) : aucun arrêt, postes_arretes NA, aucune copie",
              list(r_mf$donnees$refus_tables$portee, r_mf$donnees$refus_tables$postes_arretes,
                   any(catalogue_garanties()$lectures$table == "affiliations" & catalogue_garanties()$lectures$colonne %in% "motif_fin"),
                   pr_mf$motif_arret, pr_mf$statut_calcul,
                   local({ pr <- r_mf$fiche$parametres_retenus$postes
                           ns$lire_liste(charToRaw(pr$parametres[pr$poste == "sinistres_declares_non_regles"]))$identifiant_arret }),
                   local({ u <- unique(co_mf[c("table", "colonne", "motif", "garantie")]); rownames(u) <- NULL; u }),
                   unique(co_mf$poste),
                   nrow(co_mf) == sum(en_mf$poste == "ensemble" & en_mf$garantie == "deces" & en_mf$table %in% "affiliations"),
                   r_mf1$donnees$refus_tables$postes_arretes, unique(r_mf1$provisions$statut_calcul),
                   sum(r_mf1$donnees$enjeu$poste != "ensemble" & r_mf1$donnees$enjeu$table %in% "affiliations")),
              list("ligne", "deces/sinistres_declares_non_regles", FALSE,
                   c(NA, NA, NA, "hors_domaine", NA), c("calcule", "calcule", "calcule", "arrete", "calcule"), "DOR5A",
                   data.frame(table = "affiliations", colonne = "motif_fin", motif = "hors_domaine", garantie = "deces",
                              stringsAsFactors = FALSE),
                   "sinistres_declares_non_regles", TRUE, NA_character_, "calcule", 0L))
verifier("J3 : la rangée de refus D09 (prestations.montant d'une indemnité journalière, garantie hors du plan) n'est copiée vers aucun poste du décès (depuis #72, postes_arretes NA)",
         !any(copies$motif == "D09") && any(en$motif == "D09" & en$action == "refus"))

section("fiche de calcul, empreintes, graine (ADR 0010, points 10, 21 et 22)")
f <- r_c1$fiche
verifier_egal("fiche : plan canonique, représentation, graine et générateur consignés, empreintes des tables reçues",
              list(f$plan, f$empreintes$representation, f$graine, f$empreintes$tables),
              list(canoniser_plan(p_c1), "provie-resultat-2", list(valeur = 1L, generateur = c("Mersenne-Twister", "Inversion", "Rejection")),
                   { x <- lapply(par_identifiant(tb), function(t) t$origine$empreinte); x[sort(names(x), method = "radix")] }))
verifier("empreinte du résultat = MD5 de ecrire_liste(representation_resultat()) (octets de resultat.txt) ; empreinte du code : 32 hexadécimaux",
         identical(f$empreintes$resultat, ns$empreinte(ecrire_liste_resultat(r_c1))) && grepl("^[0-9a-f]{32}$", f$empreintes$code))
verifier_egal("fiche$parametres_retenus$postes : cinq postes (tardifs, #259 ; maintien_garantie_deces, #414) et le total ; usages des tables ; texte des paramètres relu par lire_liste()",
              list(f$parametres_retenus$postes$poste, f$parametres_retenus$postes$usages_tables,
                   ns$lire_liste(charToRaw(f$parametres_retenus$postes$parametres[6L]))),
              list(c("sinistres_declares_non_regles", "capitaux_non_reclames", "provision_mathematique_temporaire_deces", "tardifs",
                     "maintien_garantie_deces", "total"),
                   c("tme_fictive_b2", "tme_fictive_b2", "mortalite_fictive_b2;tme_fictive_b2", "tme_fictive_b2",
                     "maintien_fictif_b5;maintien_invalidite_fictif_b5b;mortalite_fictive_v1_03;passage_fictif_b5e;tme_fictive_b2", ""),
                   list(postes = c("sinistres_declares_non_regles", "capitaux_non_reclames", "provision_mathematique_temporaire_deces",
                                   "tardifs", "maintien_garantie_deces"))))
verifier("fiche relue : ecrire_fiche() / lire_fiche() aller-retour octet pour octet",
         identical(ecrire_fiche(lire_fiche(ecrire_fiche(f))), ecrire_fiche(f)))
prov <- list(base = list(contrats.csv = strrep("a", 32L)))
verifier_egal("provenance reprise dans fiche$empreintes$fichiers, et sans effet sur les provisions",
              list(calculer_provisions(base, p_c1, tid, prov)$fiche$empreintes$fichiers,
                   identical(calculer_provisions(base, p_c1, tid, prov)$provisions, r_c1$provisions)),
              list(prov, TRUE))
verifier("deux appels identiques (identical, empreintes comprises) ; état du générateur de l'appelant inchangé",
         local({
           set.seed(11L)
           etat <- .Random.seed
           r2 <- calculer_provisions(base, p_c1, tid)
           identical(r2, r_c1) && identical(.Random.seed, etat)
         }))

# Empreinte du code indépendante de la locale (§ 6.4, point 8) : deux processus R distincts,
# LC_ALL=C et LC_ALL=C.UTF-8, sur le package installé par la batterie.
empreinte_sous <- function(locale) {
  expr <- paste0(".libPaths(c(", deparse(dirname(find.package("provie"))), ", .libPaths())); ",
                 "cat(Sys.getlocale('LC_CTYPE'), provie:::empreinte_code(), sep = '|')")
  sortie <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", "-e", shQuote(expr)),
                                     stdout = TRUE, stderr = FALSE, env = paste0("LC_ALL=", locale)))
  strsplit(utils::tail(sortie, 1L), "|", fixed = TRUE)[[1L]]
}
e_c <- empreinte_sous("C")
e_u <- empreinte_sous("C.UTF-8")
verifier("empreinte du code : identique sous LC_ALL=C et LC_ALL=C.UTF-8 (deux processus R), et égale à celle de la fiche ; la seconde locale est bien UTF-8",
         length(e_c) == 2L && length(e_u) == 2L && e_c[1L] == "C" && grepl("utf-?8", e_u[1L], ignore.case = TRUE) &&
           identical(e_c[2L], e_u[2L]) && identical(e_c[2L], f$empreintes$code))

section("restitution des échéanciers (plan$restitution$echeanciers)")
verifier_egal("tous : 16 lignes (8 P1, 2 P2, 6 P3) ; aucun : NULL ; identifiants : lignes de ces clés seules",
              list(nrow(r_c1$echeanciers), table(r_c1$echeanciers$poste)[["sinistres_declares_non_regles"]],
                   is.null(calculer_provisions(base, within(p_c1, restitution$echeanciers <- "aucun"), tid)$echeanciers),
                   unique(calculer_provisions(base, within(p_c1, restitution$echeanciers <- c("CTI1", "DOR4")), tid)$echeanciers$cle)),
              list(16L, 8L, TRUE, c("DOR4", "CTI1")))
# Colonne `garantie` et tri des échéanciers (spécification de B4, § B.25, erratum du § B.12,
# M1105 ; #293) : colonne après `cle`, contenu égal à la garantie du poste ; tri par référentiel,
# garantie, poste, clé, date, type de flux, stable. Sorties fabriquées : deux garanties au même
# référentiel et au même poste, dont les clés s'entrelacent (la garantie `g_b` a la clé `A1`,
# la garantie `g_a` la clé `B1`), et trois lignes de même clé complète produites dans un ordre
# que ne reproduit le tri d'aucune autre colonne (flux, état, probabilité, actualisation,
# valeur actuelle) : un tri sans `garantie` met `A1` avant `B1`, un tri qui départage les ex
# aequo par une autre colonne ou qui ne garde pas l'ordre de production les réordonne.
COL_293 <- c("cle", "garantie", "referentiel", "poste", "date", "etat", "type_flux", "flux", "probabilite", "actualisation",
             "valeur_actuelle")
verifier_egal("échéanciers : colonnes cle, garantie, referentiel, poste, date, etat, type_flux, flux, probabilite, actualisation, valeur_actuelle (M1105) ; C1 : garantie deces sur toutes les lignes, celle du poste qui produit la ligne",
              list(names(r_c1$echeanciers), ns$COLONNES_ECHEANCIERS, unique(r_c1$echeanciers$garantie),
                   names(ns$.echeancier_vide()), names(ns$.echeanciers_vides_cp())),
              list(COL_293, COL_293, "deces", COL_293, COL_293))
ech_293 <- function(cle, garantie, poste, date, type_flux, flux, etat = rep("service", length(cle))) {
  n <- length(cle)
  data.frame(cle = cle, garantie = garantie, referentiel = rep("comptes_sociaux", n), poste = poste,
             date = as.Date(date), etat = etat, type_flux = type_flux, flux = flux, probabilite = 1 - flux / 1000,
             actualisation = 1 - flux / 2000, valeur_actuelle = flux * (1 - flux / 1000) * (1 - flux / 2000),
             stringsAsFactors = FALSE)
}
sorties_293 <- list(
  list(echeanciers = ech_293(rep("A1", 2L), "g_b", "p", c("2026-06-30", "2026-03-31"), "rente_periodique", c(50, 40))),
  NULL,
  list(echeanciers = ech_293(rep("B1", 5L), "g_a", "p", c("2026-06-30", "2026-06-30", "2026-06-30", "2026-06-30", "2026-03-31"),
                             c("rente_periodique", "rente_periodique", "frais", "rente_periodique", "rente_periodique"),
                             c(200, 100, 5, 300, 10), etat = c("m", "z", "service", "a", "service"))))
e_293 <- ns$.echeanciers_restitues(sorties_293, "tous")
verifier_egal("échéanciers : tri (référentiel, garantie, poste, clé, date, type de flux) stable ; garantie avant clé (g_a/B1 avant g_b/A1) ; trois lignes de même clé complète dans l'ordre de production (flux 200, 100, 300)",
              list(e_293$garantie, e_293$cle, e_293$flux, e_293$etat, rownames(e_293)),
              list(c(rep("g_a", 5L), rep("g_b", 2L)), c(rep("B1", 5L), rep("A1", 2L)), c(10, 5, 200, 100, 300, 40, 50),
                   c("service", "service", "m", "z", "a", "service", "service"), as.character(1:7)))
verifier_egal("échéanciers : restitution par identifiants sur les sorties fabriquées : lignes de A1 seules, dans l'ordre du tri ; montants inchangés ligne à ligne",
              list(ns$.echeanciers_restitues(sorties_293, "A1")$flux, ns$.echeanciers_restitues(sorties_293, "A1")$valeur_actuelle,
                   is.null(ns$.echeanciers_restitues(sorties_293, "aucun"))),
              list(c(40, 50), c(40 * 0.96 * 0.98, 50 * 0.95 * 0.975), TRUE))

section("rejeu d'une fiche (rejouer_fiche(), ADR 0007, point 6)")
rj <- rejouer_fiche(base, r_c1$fiche, tid)
verifier_egal("rejeu de la fiche du calcul : même objet, aucun signalement de version",
              list(identical(rj$resultat, r_c1), nrow(rj$signalements)), list(TRUE, 0L))
verifier("rejeu de la fiche écrite puis relue (lire_fiche(ecrire_fiche())) : même objet",
         identical(rejouer_fiche(base, lire_fiche(ecrire_fiche(r_c1$fiche)), tid)$resultat, r_c1))
r_prov <- calculer_provisions(base, p_c1, tid, prov)
rj_prov <- rejouer_fiche(base, lire_fiche(ecrire_fiche(r_prov$fiche)), tid)$resultat
verifier("rejeu d'une fiche à provenance non NULL, écrite puis relue : même objet (provenance reprise de fiche$empreintes$fichiers)",
         identical(rj_prov, r_prov) && identical(rj_prov$fiche$empreintes$fichiers, prov))
f_v <- r_c1$fiche
f_v$versions$fiche <- 2L
f_p <- r_c1$fiche
f_p$versions$provie <- "0.0.1"
b_m <- base
b_m$prestations$montant <- 40001
verifier_egal("rejeu : version de fiche différente (version_discordante) ; base modifiée (empreinte_discordante) ; table non reçue (table_absente) ; version de provie différente signalée sans refus",
              list(motif_de(rejouer_fiche(base, f_v, tid)), motif_de(rejouer_fiche(b_m, r_c1$fiche, tid)),
                   motif_de(rejouer_fiche(base, r_c1$fiche, tid["tme_fictive_b2"])),
                   rejouer_fiche(base, f_p, tid)$signalements$grandeur),
              list("version_discordante", "empreinte_discordante", "table_absente", "provie"))

section("méthodes print et format (décomptes seuls)")
verifier("format.resultat_provie() : six lignes de décomptes (dont survenances et triangles, #268) ; print() rend l'objet, invisible",
         length(format(r_c1)) == 6L && local({ sortie <- utils::capture.output(v <- withVisible(print(r_c1)))
                                               identical(v$visible, FALSE) && identical(v$value, r_c1) &&
                                                 length(sortie) == 6L }) &&
           grepl("14 cellule\\(s\\), dont 0", format(r_c1)[2L]))

# --- Base construite construite-deces-02 : critères R.5 et R.7 (spécification de B2, § 7.8.4 et
# § 7.8.6), et unités de P3 (élément `contrats` de calculer_risque_en_cours()). Valeurs en dur du
# § 7.8.4, comparées élément par élément à la tolérance mixte (ADR 0011, r3).
P1 <- "sinistres_declares_non_regles"
P2 <- "capitaux_non_reclames"
P3 <- "provision_mathematique_temporaire_deces"
A0 <- D("2025-01-01")
COUPLES_C <- list(C1 = list(plan = "recommandees", arrete = A1), C2 = list(plan = "recommandees", arrete = A0),
                  C3 = list(plan = "alternatives", arrete = A1), C4 = list(plan = "alternatives", arrete = A0))
plan_c <- function(k) b2_plan_reference(COUPLES_C[[k]]$plan, COUPLES_C[[k]]$arrete, tb)

section("unités de P3 : élément contrats de calculer_risque_en_cours() (restitution par segment)")
for (k in names(COUPLES_C)) {
  p <- plan_c(k)
  v <- b2_vue(base, p$arrete, p$donnees, p$conventions)
  ct <- ns$calculer_risque_en_cours(v, p, tb, catalogue_garanties(), "deces", P3)$contrats
  ind <- ns$provisions_individuelles(v, p, tb, FALSE)$contrats
  col <- ns$provisions_collectives(v, p)
  verifier_egal(paste0(k, " : contrats (id_contrat, champ, statut) ; montants = provisions_individuelles() (après plancher) et provisions_collectives()"),
                list(ct$id_contrat, ct$champ, ct$statut_resultat, ct$montant),
                list(c("CTC1", "CTI1", "CTI3"), c("collectif", "individuel", "individuel"),
                     c("approximation_numerique", "exact", "exact"), c(col$montant, ind$montant)))
}

section("calculer_provisions() sur la base construite (R.5, § 7.8.4)")
ATTENDU_784 <- list(
  c(P1, "ensemble", "ensemble", 337225.9591013698, 369590.8752679452, 337891.1719521999, 370319.9312410764),
  c(P1, "nature_contrat", "collectif_obligatoire", 337225.9591013698, 369590.8752679452, 337891.1719521999, 370319.9312410764),
  c(P2, "ensemble", "ensemble", 103936.0000000000, 101506.6739726027, 127666.8365965362, 127667.0328043410),
  c(P2, "nature_contrat", "collectif_obligatoire", 103936.0000000000, 101506.6739726027, 127666.8365965362, 127667.0328043410),
  c(P3, "ensemble", "ensemble", 4275.9860504871, 8038.5636343610, 4373.4310207322, 8132.1975478346),
  c(P3, "nature_contrat", "individuel", 3710.6709819939, 7476.3718535391, 3808.1159522391, 7570.0057670127),
  c(P3, "nature_contrat", "collectif_obligatoire", 565.3150684932, 562.1917808219, 565.3150684932, 562.1917808219),
  c("total", "ensemble", "ensemble", 445437.9451518568, 479136.1128749090, 469931.4395694683, 506119.1615932522),
  c("total", "nature_contrat", "individuel", 3710.6709819939, 7476.3718535391, 3808.1159522391, 7570.0057670127),
  c("total", "nature_contrat", "collectif_obligatoire", 441727.2741698629, 471659.7410213699, 466123.3236172292,
    498549.1558262394))
resultats_c <- lapply(names(COUPLES_C), function(k) calculer_provisions(base, plan_c(k), tid))
names(resultats_c) <- names(COUPLES_C)
for (j in seq_along(COUPLES_C)) {
  k <- names(COUPLES_C)[j]
  pr <- resultats_c[[k]]$provisions
  cle <- paste(pr$poste, pr$segmentation, pr$segment)
  att <- vapply(ATTENDU_784, function(a) as.numeric(a[3L + j]), 0)
  cles_att <- vapply(ATTENDU_784, function(a) paste(a[1:3], collapse = " "), "")
  # poste des tardifs (#259 ; spécification de B3b, § D.14) : C1 et C3, 0 (aucun tardif estimé),
  # unités sous le libellé non_determine de nature_contrat (M904), totaux du § 7.8.4 inchangés ;
  # C2 et C4, poste arrêté (diagonale_partielle, arrêté au 2025-01-01, M894), cellules arrêtées
  # pour les segments des autres postes, totaux arrêtés (poste_arrete:tardifs)
  tard_calcule <- k %in% c("C1", "C3")
  cles_tard <- if (tard_calcule) c("tardifs ensemble ensemble", "tardifs nature_contrat non_determine",
                                   "total nature_contrat non_determine") else
    c("tardifs ensemble ensemble", "tardifs nature_contrat collectif_obligatoire", "tardifs nature_contrat individuel")
  calc_att <- if (tard_calcule) seq_along(ATTENDU_784) else 1:7
  verifier(paste0("(R.5) ", k, " : dix cellules du § 7.8.4 (totaux arrêtés poste_arrete:tardifs pour C2 et C4) et les trois cellules des tardifs (#259), celle de maintien_garantie_deces (0, aucune unité, #414), et aucune autre, à 1e-10 (mixte)"),
           setequal(cle, c(cles_att, cles_tard, "maintien_garantie_deces ensemble ensemble")) && length(cle) == 14L &&
             identical(pr$montant[pr$poste == POSTE_MAINTIEN], 0) &&
             egal_mixte(pr$montant[match(cles_att[calc_att], cle)], att[calc_att]) &&
             if (tard_calcule) {
               identical(pr$montant[match(cles_tard, cle)], c(0, 0, 0)) &&
                 identical(pr$statut_resultat[match(cles_tard, cle)], rep("exact", 3L))
             } else {
               i_ar <- match(c(cles_att[8:10], cles_tard), cle)
               all(is.na(pr$montant[i_ar])) && all(pr$statut_calcul[i_ar] == "arrete") &&
                 identical(pr$motif_arret[i_ar], c(rep("poste_arrete:tardifs", 3L), rep("diagonale_partielle", 3L)))
             })
  alt <- k %in% c("C3", "C4")
  sm <- if (alt) "alternative" else "recommandee"
  # « Détail des cellules » du § 7.8.4 (erratum v1.0.12) : une ligne par cellule de ATTENDU_784,
  # (nombre_dossiers, statut_methode, statut_resultat)
  detail <- list(list(4L, sm, "jugement_expert"), list(4L, sm, "jugement_expert"),
                 list(1L, sm, if (alt) "jugement_expert" else "exact"), list(1L, sm, if (alt) "jugement_expert" else "exact"),
                 list(0L, sm, "approximation_numerique"), list(0L, sm, "exact"), list(0L, "recommandee", "approximation_numerique"),
                 list(5L, NA_character_, "jugement_expert"), list(0L, NA_character_, "exact"),
                 list(5L, NA_character_, "jugement_expert"))
  verifier_egal(paste0("(R.5) ", k, " : nombre de dossiers, statut de méthode et statut de résultat des dix cellules (sept pour C2 et C4, totaux arrêtés), segments et totaux compris (§ 7.8.4, détail des cellules)"),
                lapply(match(cles_att[calc_att], cle), function(i) list(pr$nombre_dossiers[i], pr$statut_methode[i], pr$statut_resultat[i])),
                detail[calc_att])
  x <- pr[pr$poste == P3 & pr$segment == "individuel", ]
  verifier_egal(paste0("(R.5) ", k, " : P3 segment individuel : méthode du seul champ individuel, statut exact"),
                list(x$methode, x$statut_resultat),
                list(paste0("individuel:", if (alt) "prospective_prime_declaree" else "prospective_prime_pure"), "exact"))
  # invariant (a) de l'ADR 0010, point 7 : cellule agregat = somme des cellules calcul de même segmentation et segment
  ag <- pr[pr$niveau == "agregat" & pr$statut_calcul == "calcule", ]
  verifier(paste0("(R.5) ", k, " : invariant (a) : chaque total calculé = somme des cellules calcul de son segment ; dossiers = cellules ",
                  "ensemble de P1 et de P2"),
           all(vapply(seq_len(nrow(ag)), function(i) {
             c1 <- pr[pr$niveau == "calcul" & pr$segmentation == ag$segmentation[i] & pr$segment == ag$segment[i], ]
             egal_mixte(ag$montant[i], sum(c1$montant))
           }, NA)) &&
             all(vapply(c(P1, P2), function(po) {
               egal_mixte(sum(resultats_c[[k]]$dossiers$montant[resultats_c[[k]]$dossiers$poste == po]),
                          pr$montant[pr$poste == po & pr$segmentation == "ensemble"])
             }, NA)))
}

section("empreintes de la base dans la fiche (R.7, ADR 0011, point 13)")
modifiee <- base
modifiee$cotisations$montant[1L] <- 1201
fiche_mod <- calculer_provisions(modifiee, plan_c("C1"), tid)$fiche
ec <- comparer_feuilles(liste_fiche(fiche_mod), liste_fiche(resultats_c$C1$fiche), exclusions = EXCLUSIONS_FICHE)
verifier("(R.7) une modification de la base (montant de COC1) fait échouer la comparaison de l'empreinte de la table cotisations",
         "empreintes/donnees/cotisations" %in% ec$chemin && !any(grepl("^empreintes/donnees/(contrats|dossiers)", ec$chemin)))
verifier("(R.7) témoin : la base inchangée ne donne aucun écart de fiche",
         nrow(comparer_feuilles(liste_fiche(calculer_provisions(base, plan_c("C1"), tid)$fiche), liste_fiche(resultats_c$C1$fiche),
                                exclusions = EXCLUSIONS_FICHE)) == 0L)

section("restitution par segment : hypothèse D03h d'un contrat individuel (risque_en_cours, statut jugement_expert)")
b_h <- base
b_h$garanties_souscrites$taux_technique_tarif[b_h$garanties_souscrites$id_garantie_souscrite == "GSI1"] <- NA_real_
p_h <- p_c1
p_h$donnees$hypotheses <- c(p_h$donnees$hypotheses,
                            list(list(motif = "D03h", referentiel = "comptes_sociaux", poste = "tous", valeur = "0"),
                                 list(motif = "D03h", referentiel = "solvabilite_2", poste = "tous", valeur = "0")))
r_h <- calculer_provisions(b_h, p_h, tid)
q_h <- r_h$provisions
cel_h <- function(po, sg) q_h[q_h$poste == po & q_h$segment == sg, c("statut_calcul", "statut_resultat")]
verifier_egal("CTI1 sans taux du tarif, D03h déclarée : P3 et total du segment individuel jugement_expert (contrat sous hypothèse), segment collectif_obligatoire de P3 inchangé (approximation_numerique), P3 ensemble jugement_expert",
              lapply(list(c(P3, "individuel"), c("total", "individuel"), c(P3, "collectif_obligatoire"), c(P3, "ensemble")),
                     function(x) { y <- cel_h(x[1L], x[2L]); rownames(y) <- NULL; as.list(y) }),
              list(list(statut_calcul = "calcule", statut_resultat = "jugement_expert"),
                   list(statut_calcul = "calcule", statut_resultat = "jugement_expert"),
                   list(statut_calcul = "calcule", statut_resultat = "approximation_numerique"),
                   list(statut_calcul = "calcule", statut_resultat = "jugement_expert")))

section("scénarios adverses : unités valorisées et segments (contrat exclu, garantie souscrite exclue)")
# Aucun de ces cas ne finit en stop() « segment indéterminé » de .segment_unites() : chacun rend
# un objet resultat_provie (exclusion déclarée au bilan, ou poste calculé) ou un refus classé.
excl_x <- function(motifs, famille) {
  do.call(rbind, lapply(motifs, function(m) data.frame(motif = m, famille = ns$FAMILLES_CALCUL,
                                                       action = ifelse(ns$FAMILLES_CALCUL == famille, "exclure", "conserver"),
                                                       stringsAsFactors = FALSE)))
}
segs_x <- list(nc = list(regle = "nature_contrat", segment_non_determine = "non_determine"), ct = list(regle = "contrat", segment_non_determine = "non_determine"), an = list(regle = "annee_survenance"),
               la = list(regle = "ligne_activite", correspondance = list(deces = "ldec"), segment_non_determine = "non_determine"))
b_ct <- base   # CTC1 : date de fin antérieure à l'effet (D02a sur contrats), fin saisie avant l'arrêté
b_ct$contrats$date_fin[1L] <- D("2019-06-01")
b_ct$contrats$date_saisie_fin[1L] <- D("2025-06-02")
b_ct$contrats$motif_fin[1L] <- "resiliation_adherent"
b_gs <- base   # GSC1 : date de fin antérieure à l'effet (D02a sur garanties_souscrites ; D10b induit)
b_gs$garanties_souscrites$date_fin[1L] <- D("2019-06-01")
scenarios <- list(
  list("contrat CTC1 exclu pour engagement (D02a, exclure)", b_ct, excl_x("D02a", "engagement")),
  list("contrat CTC1 exclu pour risque_en_cours (D02a, exclure)", b_ct, excl_x("D02a", "risque_en_cours")),
  list("garantie souscrite GSC1 exclue pour engagement (D02a, D10b, exclure)", b_gs, excl_x(c("D02a", "D10b"), "engagement")),
  list("garantie souscrite GSC1 exclue pour risque_en_cours (D02a, D10b, exclure)", b_gs,
       excl_x(c("D02a", "D10b"), "risque_en_cours")))
for (sc in scenarios) {
  p_x <- within(p_c1, perimetre$segmentations <- segs_x)
  if (!is.null(sc[[3L]])) p_x$donnees$exclusions <- sc[[3L]]
  issue <- tryCatch(calculer_provisions(sc[[2L]], p_x, tid), refus_provie = function(e) e, error = function(e) e)
  verifier(paste0("scénario adverse : ", sc[[1L]], " : resultat_provie ou refus classé, jamais une erreur interne (",
                  if (inherits(issue, "error")) conditionMessage(issue) else class(issue)[1L], ")"),
           inherits(issue, "resultat_provie") || inherits(issue, "refus_provie"))
}

section("population sous couverture exclue (critère (4.1), § 5.3, § 5.5, § 5.6, erratum v1.0.13)")
# Valeurs en dur de (a), (b) et (c) : § 7.7, critère (4.1) ; (a) et (c) constatées à la reprise
# (P1 = P2 = 0) ; (b) : valeurs de la reprise de #67 (P3 sans CTC1).
seg_nc_ct <- list(nc = list(regle = "nature_contrat", segment_non_determine = "non_determine"), ct = list(regle = "contrat", segment_non_determine = "non_determine"))
calc_x <- function(b, ex) {
  p_x <- within(p_c1, perimetre$segmentations <- seg_nc_ct)
  p_x$donnees$exclusions <- ex
  calculer_provisions(b, p_x, tid)
}
cel_x <- function(r, po, sg = "ensemble") {
  x <- r$provisions[r$provisions$poste == po & r$provisions$segment == sg, c("montant", "nombre_dossiers", "statut_resultat")]
  rownames(x) <- NULL
  x
}
copies_x <- function(r) {
  e <- r$donnees$enjeu
  e <- e[e$poste != "ensemble" & e$table %in% c("contrats", "garanties_souscrites"), c("table", "motif", "famille", "action", "poste")]
  e <- unique(e)
  rownames(e) <- NULL
  e
}
r_a <- calc_x(b_ct, excl_x("D02a", "engagement"))
verifier_egal("(4.1) (a) CTC1 exclu pour engagement (D02a) : P1 = P2 = 0 (ensemble, 0 dossier, exact) ; aucune cellule de P1 ni de P2 dans les segments ; P3 inchangé (4 275,9861, avec CTC1) ; aucune ligne de dossiers ; exclusions D02a engagement exclure, 1 ligne, 5 dossiers",
              list(cel_x(r_a, P1), cel_x(r_a, P2),
                   sum(r_a$provisions$poste %in% c(P1, P2) & r_a$provisions$segmentation != "ensemble"),
                   egal_mixte(cel_x(r_a, P3)$montant, 4275.9860504871), nrow(r_a$dossiers),
                   as.list(r_a$donnees$exclusions[r_a$donnees$exclusions$action == "exclure",
                                                  c("motif", "famille", "nombre_lignes", "nombre_dossiers")])),
              list(data.frame(montant = 0, nombre_dossiers = 0L, statut_resultat = "exact", stringsAsFactors = FALSE),
                   data.frame(montant = 0, nombre_dossiers = 0L, statut_resultat = "exact", stringsAsFactors = FALSE),
                   0L, TRUE, 0L, list(motif = "D02a", famille = "engagement", nombre_lignes = 1L, nombre_dossiers = 5L)))
verifier_egal("(4.1) (a) segments : aucune ligne de dossier (aucune colonne de la ligne de contrats exclue n'est lue pour une unité de P1 ou P2) ; enjeu : rangée contrats D02a engagement exclure copiée vers P1, P2, maintien_garantie_deces (#414) et tardifs (composante cout_moyen, famille engagement, ADR 0013, point 23), risque_en_cours conserver vers P3 seul",
              list(sum(!is.na(r_a$donnees$segments$id_dossier)), copies_x(r_a)),
              list(0L, data.frame(table = "contrats", motif = "D02a",
                                  famille = c("engagement", "engagement", "engagement", "engagement", "risque_en_cours"),
                                  action = c("exclure", "exclure", "exclure", "exclure", "conserver"),
                                  poste = c(P1, P2, "tardifs", POSTE_MAINTIEN, P3),
                                  stringsAsFactors = FALSE)))
r_b <- calc_x(b_ct, excl_x("D02a", "risque_en_cours"))
verifier("(4.1) (b) CTC1 exclu pour risque_en_cours : P3 = 3 710,6710 (sans CTC1) ; P1 337 225,9591013698 et P2 103 936 inchangés",
         egal_mixte(c(cel_x(r_b, P3)$montant, cel_x(r_b, P1)$montant, cel_x(r_b, P2)$montant),
                    c(3710.6709819939, 337225.9591013698, 103936)))
verifier_egal("(4.1) (b) enjeu : rangée contrats D02a risque_en_cours exclure copiée vers P3 seul ; engagement conserver vers maintien_garantie_deces seul (#414 ; P1 et P2 ne lisent pas contrats.date_fin)",
              copies_x(r_b),
              data.frame(table = "contrats", motif = "D02a", famille = c("engagement", "risque_en_cours"), action = c("conserver", "exclure"),
                         poste = c(POSTE_MAINTIEN, P3),
                         stringsAsFactors = FALSE))
r_c <- calc_x(b_gs, rbind(excl_x("D02a", "engagement"), excl_x("D10b", "aucune")))
verifier_egal("(4.1) (c) GSC1 exclue pour engagement (D02a), D10b conserver partout : P1 = P2 = 0 (par la garantie souscrite exclue ; lignes de dossiers gardées sous D10b) ; P3 inchangé",
              list(cel_x(r_c, P1)$montant, cel_x(r_c, P2)$montant, egal_mixte(cel_x(r_c, P3)$montant, 4275.9860504871),
                   unique(r_c$donnees$exclusions$action[r_c$donnees$exclusions$motif == "D10b"])),
              list(0, 0, TRUE, "conserver"))
verifier("(4.1) (d) une seule implémentation : garanties_couverture_exclue() définie une fois, dans R/donnees.R ; appelée par la population de P1 et P2 (.population_capital_deces(), lue par .engagement_capital()), par la branche des rentes (.rentes_calcul(), #281) et, pour P3, une seule fois, dans .gs_deces_p3() (seule sélection des garanties souscrites deces de P3, audit de #72, m1), elle-même appelée par provisions_individuelles(), provisions_collectives() et calculer_risque_en_cours()",
         local({
           defs <- unlist(lapply(list.files(file.path(racine, "R"), pattern = "\\.R$", full.names = TRUE), function(f) {
             l <- readLines(f, warn = FALSE)
             if (any(grepl("^garanties_couverture_exclue <- function", l))) basename(f) else NULL
           }))
           appels <- function(f, g) {
             x <- gregexpr(paste0(g, "("), paste(deparse(f), collapse = "\n"), fixed = TRUE)[[1L]]
             sum(x > 0L)
           }
           p3 <- c("provisions_individuelles", "provisions_collectives", "calculer_risque_en_cours")
           identical(defs, "donnees.R") && appels(ns$.population_capital_deces, "garanties_couverture_exclue") >= 1L && appels(ns$.engagement_capital, ".population_capital_deces") == 1L &&
             appels(ns$.rentes_calcul, "garanties_couverture_exclue") >= 1L &&
             appels(ns$.gs_deces_p3, "garanties_couverture_exclue") == 1L &&
             all(vapply(p3, function(f) appels(ns[[f]], ".gs_deces_p3") == 1L &&
                          appels(ns[[f]], "garanties_couverture_exclue") == 0L, NA))
         }))
decl_a <- p_c1$donnees
decl_a$exclusions <- excl_x("D02a", "engagement")
verifier_egal("(4.1) (d) garanties_couverture_exclue() : GSC1 sous (a) pour engagement, rien pour risque_en_cours ; GSC1 sous (c) ; rien sans exclusion",
              list(ns$garanties_couverture_exclue(b2_vue(b_ct, A1, decl_a,
                                                         p_c1$conventions), "engagement"),
                   ns$garanties_couverture_exclue(b2_vue(b_ct, A1, decl_a,
                                                         p_c1$conventions), "risque_en_cours"),
                   ns$garanties_couverture_exclue(b2_vue(base, A1, p_c1$donnees, p_c1$conventions), "engagement")),
              list("GSC1", character(0), character(0)))
# (f1) P3 individuel au niveau de la fonction (champ (a)) : ligne CTI1 de contrats, puis de
# garanties_souscrites, exclue pour risque_en_cours dans la vue ; témoin : la même exclusion
# pour engagement est sans effet sur P3.
v_ind <- b2_vue(base, A1, p_c1$donnees, p_c1$conventions)
ind_x <- function(v) {
  x <- ns$provisions_individuelles(v, p_c1, tb, FALSE)$contrats
  list(x$id_contrat, x$montant)
}
ligne_cti1 <- function(v, t) which(as.character(ns$valeurs_vue(v, t, "id_contrat")) == "CTI1")
verifier("(4.1) (f1) provisions_individuelles() : sans exclusion CTI1 3 046,432119555 et CTI3 664,238862439 ; CTI1 exclu pour risque_en_cours (contrats, puis garanties_souscrites) : CTI3 seul ; même exclusion pour engagement : les deux contrats",
         local({
           ok <- function(r, ids, m) identical(r[[1L]], ids) && egal_mixte(r[[2L]], m)
           res <- ok(ind_x(v_ind), c("CTI1", "CTI3"), c(3046.432119555168, 664.23886243874))
           for (t in c("contrats", "garanties_souscrites")) {
             v_r <- v_ind
             v_r$exclu$risque_en_cours[[t]][ligne_cti1(v_ind, t)] <- TRUE
             v_e <- v_ind
             v_e$exclu$engagement[[t]][ligne_cti1(v_ind, t)] <- TRUE
             res <- res && ok(ind_x(v_r), "CTI3", 664.23886243874) &&
               ok(ind_x(v_e), c("CTI1", "CTI3"), c(3046.432119555168, 664.23886243874))
           }
           res
         }))
# (f2) De bout en bout : D02a sur contrats.date_debut_gestion de CTI1 (2023-01-01, avant l'effet ;
# colonne lue par aucun poste de B2), exclu pour risque_en_cours : seule l'exclusion de la ligne
# sort CTI1 de P3 ; témoin : exclu pour engagement, P3 et total inchangés (§ 7.7, (4.1) (f2),
# erratum v1.0.14 ; valeurs d'actuary, remesurées).
b_dg <- base
b_dg$contrats$date_debut_gestion[b_dg$contrats$id_contrat == "CTI1"] <- D("2023-01-01")
r_dg <- calc_x(b_dg, excl_x("D02a", "risque_en_cours"))
r_dg_e <- calc_x(b_dg, excl_x("D02a", "engagement"))
verifier("(4.1) (f2) D02a sur date_debut_gestion de CTI1, exclu pour risque_en_cours : P3 = 1 229,553930931891, total 442 391,513032301678, aucune cellule de P3 au segment CTI1 ; exclu pour engagement : P3 4 275,986050487058, total 445 437,9451518568",
         egal_mixte(c(cel_x(r_dg, P3)$montant, cel_x(r_dg, "total")$montant, cel_x(r_dg_e, P3)$montant,
                      cel_x(r_dg_e, "total")$montant),
                    c(1229.553930931891, 442391.513032301678, 4275.986050487058, 445437.9451518568)) &&
           nrow(cel_x(r_dg, P3, "CTI1")) == 0L &&
           identical(r_dg$donnees$exclusions$nombre_lignes[r_dg$donnees$exclusions$action == "exclure"], 1L))
# (f3) et critères de #84 (option 84-A, visa 0d-2, M852, M853 ; spécification de B2 1.0.27,
# § 7.7, C84-1 à C84-6 ; spécification `donnees`, erratum 1.9.7, E-20) : un écart de contrats ou
# de garanties_souscrites est rattaché, quelle que soit l'action, à la garantie de chaque
# garantie souscrite couverte, même sans dossier ; composantes 1 à 4 sommées sur les dossiers
# rattachés de la garantie (0 sans dossier) ; la provision retirée se mesure en comparant deux
# plans. (f3) était codé en échec attendu (#84) jusqu'au commit parent 9faf54d : la marque est
# retirée (C84-2). « Avant » de chaque test mesuré sur 9faf54d.
enjeu_p3 <- function(r, tables = c("contrats", "garanties_souscrites")) {
  e <- r$donnees$enjeu
  e <- e[e$poste == P3 & e$table %in% tables, c("table", "colonne", "motif", "famille", "action", "garantie", "composante",
                                                  "montant", "nombre_dossiers", "nombre_valeurs", "cause")]
  rownames(e) <- NULL
  e
}
copies_deces <- function(table, colonne, montant, nombre_dossiers, nombre_valeurs) {
  data.frame(table = table, colonne = colonne, motif = "D02a", famille = "risque_en_cours", action = "exclure",
             garantie = "deces", composante = c("paiements_cumules", "capital_fixe"), montant = montant,
             nombre_dossiers = nombre_dossiers, nombre_valeurs = nombre_valeurs, cause = NA_character_,
             stringsAsFactors = FALSE)
}
# C84-1 et C84-2 ; avant (9faf54d) : 32 rangées, aucune de garantie deces, aucune copie vers P3.
verifier_egal("(4.1) (f3), C84-1, C84-2 (#84) : sous (f2), exclusion pour risque_en_cours : 50 rangées d'enjeu, dont 18 de garantie deces ; deux copies vers P3 de garantie deces, montants égaux à ceux des dossiers rattachés (CTI1 sans dossier : paiements_cumules 0 et capital_fixe 0, 0 dossier, 0 valeur, cause NA) ; provision retirée par la comparaison de deux plans",
              list(nrow(r_dg$donnees$enjeu), sum(r_dg$donnees$enjeu$garantie == "deces"), enjeu_p3(r_dg)),
              list(50L, 18L, copies_deces("contrats", "date_debut_gestion", c(0, 0), c(0L, 0L), c(0L, 0L))))
# C84-3, contre-témoin : provisions inchangées sous (f2) (mesuré : identical() entre 9faf54d et
# ce commit) ; toutes les cellules, valeurs en dur.
verifier("C84-3 (#84) : sous (f2), exclusion pour risque_en_cours, les seize cellules des provisions hors tardifs (#259) sont inchangées (P1 337 225,95910136978, P2 103 935,99999999999, P3 1 229,5539309318906, total 442 391,51303230168 ; segments ct et nc)",
         local({
           p <- hors_tardifs(r_dg$provisions)
           att <- data.frame(
             poste = rep(c(P2, P3, P1, "total"), c(3L, 5L, 3L, 5L)),
             segment = c("CTC1", "ensemble", "collectif_obligatoire", "CTC1", "CTI3", "ensemble", "collectif_obligatoire",
                         "individuel", "CTC1", "ensemble", "collectif_obligatoire", "CTC1", "CTI3", "ensemble",
                         "collectif_obligatoire", "individuel"),
             montant = c(rep(103935.99999999998545, 3L), 565.31506849315065, 664.23886243873983, 1229.55393093189059,
                         565.31506849315065, 664.23886243873983, rep(337225.95910136977909, 3L), 441727.27416986291064,
                         664.23886243873983, 442391.51303230167832, 441727.27416986291064, 664.23886243873983),
             stringsAsFactors = FALSE)
           identical(nrow(p), 16L) && identical(p$poste, att$poste) && identical(p$segment, att$segment) &&
             egal_mixte(p$montant, att$montant) && all(p$statut_calcul == "calcule")
         }))
# C84-4, contre-témoin : CTC1 exclu pour risque_en_cours (scénario (b)) : copies vers P3 des
# capitaux de ses cinq dossiers gardées (M853, V4 (a)) ; mesuré identique sur 9faf54d.
verifier_egal("C84-4 (#84) : CTC1 exclu pour risque_en_cours (D02a sur date_fin) : copies vers P3 inchangées, paiements_cumules 40 000 (5 dossiers, 1 valeur) et capital_fixe 300 000 (5 dossiers, 3 valeurs)",
              enjeu_p3(r_b), copies_deces("contrats", "date_fin", c(40000, 300000), c(5L, 5L), c(1L, 3L)))
# C84-5 : écart de garanties_souscrites sans dossier, GSI1 de date de fin antérieure à son effet
# (D02a), exclu pour risque_en_cours ; avant (9faf54d) : 32 rangées, aucune copie vers P3.
b_gi <- base
b_gi$garanties_souscrites$date_fin[b_gi$garanties_souscrites$id_garantie_souscrite == "GSI1"] <- D("2019-06-01")
r_gi <- calc_x(b_gi, excl_x("D02a", "risque_en_cours"))
verifier_egal("C84-5 (#84) : GSI1 (sans dossier) exclue pour risque_en_cours (D02a sur garanties_souscrites.date_fin) : 52 rangées (deux copies vers maintien_garantie_deces, qui lit cette date, #414), dont 20 de garantie deces ; deux copies vers P3 de garantie deces, paiements_cumules 0 et capital_fixe 0, 0 dossier, 0 valeur",
              list(nrow(r_gi$donnees$enjeu), sum(r_gi$donnees$enjeu$garantie == "deces"), enjeu_p3(r_gi)),
              list(52L, 20L, copies_deces("garanties_souscrites", "date_fin", c(0, 0), c(0L, 0L), c(0L, 0L))))
# C84-6 : code_garantie de GSI1 refusé de portée ligne (« zzz », hors_domaine) sous (f2) : aucune
# rangée de garantie pour les écarts de contrats et de garanties_souscrites (40 rangées,
# identiques sur 9faf54d) ; témoin à code lisible, (f2) : garanties deces et ensemble (sur
# 9faf54d : ensemble seule, d'où l'échec du test avant).
b_cz <- b_dg
b_cz$garanties_souscrites$code_garantie[b_cz$garanties_souscrites$id_garantie_souscrite == "GSI1"] <- "zzz"
r_cz <- calc_x(b_cz, excl_x("D02a", "risque_en_cours"))
garanties_ecarts <- function(r) {
  e <- r$donnees$enjeu
  sort(unique(e$garantie[e$table %in% c("contrats", "garanties_souscrites")]), method = "radix")
}
verifier_egal("C84-6 (#84) : code_garantie de GSI1 refusé de portée ligne (hors_domaine), CTI1 exclu pour risque_en_cours : écarts de contrats et de garanties_souscrites de la seule garantie ensemble, 40 rangées, aucune copie vers P3 ; témoin à code lisible (f2) : garanties deces et ensemble",
              list(garanties_ecarts(r_dg), garanties_ecarts(r_cz),
                   nrow(r_cz$donnees$enjeu), nrow(enjeu_p3(r_cz)),
                   r_cz$donnees$refus_tables[r_cz$donnees$refus_tables$table == "garanties_souscrites",
                                             c("colonne", "motif", "portee")]),
              list(c("deces", "ensemble"), "ensemble", 40L, 0L,
                   data.frame(colonne = "code_garantie", motif = "hors_domaine", portee = "ligne", stringsAsFactors = FALSE)))
# Filtre de visibilité de E-20 (jugement d'expert d'`actuary`, reprise du rang 5, #84) : une
# garantie souscrite couverte invisible à l'arrêté de façon déterminée (.connus(), règle 1 :
# statut propre ET statut du contrat) ne crée aucune rangée de garantie ; une visibilité non
# déterminée est gardée. Contre-témoins : valeurs identiques sur 9faf54d ; ils échouent sur la
# première version du rattachement, sans filtre (50, 12 et 12 rangées, garantie deces).
gsi1 <- base$garanties_souscrites$id_garantie_souscrite == "GSI1"
cti1 <- base$contrats$id_contrat == "CTI1"
b_v1 <- b_dg   # (a)1 : CTI1 exclu (f2), GSI1 d'effet postérieur à l'arrêté
b_v1$garanties_souscrites$date_effet[gsi1] <- D("2026-03-01")
r_v1 <- calc_x(b_v1, excl_x("D02a", "risque_en_cours"))
r_v1_e <- calc_x(b_v1, data.frame(motif = "D02a", famille = ns$FAMILLES_CALCUL, action = "conserver", stringsAsFactors = FALSE))
verifier_egal("#84, filtre de visibilité (a)1 : CTI1 exclu pour risque_en_cours, GSI1 d'effet au 2026-03-01 (invisible à l'arrêté) : 32 rangées, garantie ensemble seule, aucune copie vers P3 ; P3 identique sous exclure et sous conserver (provision retirée nulle), 1 229,5539309318906",
              list(nrow(r_v1$donnees$enjeu), sort(unique(r_v1$donnees$enjeu$garantie), method = "radix"), nrow(enjeu_p3(r_v1)),
                   egal_mixte(c(cel_x(r_v1, P3)$montant, cel_x(r_v1_e, P3)$montant), rep(1229.5539309318906, 2L))),
              list(32L, "ensemble", 0L, TRUE))
# (a)4 : visibilité non déterminée, gardée : GSI1 de date d'effet manquante (D03i), sous (f2) ;
# D03i déclarée exclure pour les quatre familles (déclaration requise). Échoue sous un filtre
# qui ne garderait que les garanties souscrites visibles (« %in% TRUE » : 60 rangées, garantie
# ensemble seule, aucune copie) ; avant (9faf54d) : rangées de la seule garantie ensemble.
b_v4 <- b_dg
b_v4$garanties_souscrites$date_effet[gsi1] <- NA
r_v4 <- calc_x(b_v4, rbind(excl_x("D02a", "risque_en_cours"),
                           data.frame(motif = "D03i", famille = ns$FAMILLES_CALCUL, action = "exclure", stringsAsFactors = FALSE)))
verifier_egal("#84, filtre de visibilité (a)4 : GSI1 de date d'effet manquante (visibilité non déterminée, D03i exclure), CTI1 exclu pour risque_en_cours : garantie souscrite gardée, 104 rangées (98, 4 copies vers tardifs, #259, et 2 vers maintien_garantie_deces, #414), garanties deces et ensemble, 4 copies vers P3",
              list(nrow(r_v4$donnees$enjeu), sort(unique(r_v4$donnees$enjeu$garantie), method = "radix"),
                   sum(r_v4$donnees$enjeu$poste == P3), sum(r_v4$donnees$enjeu$poste == "tardifs")),
              list(104L, c("deces", "ensemble"), 4L, 4L))
# (a)2 et (a)3 : CTI1 d'effet postérieur à l'arrêté (invisible), motif_fin « zzz » (refus
# hors_domaine de la ligne) ; GSI1 invisible par son effet (a)2, ou par son contrat seul (a)3,
# règle 1.
b_v2 <- base
b_v2$contrats$date_effet[cti1] <- D("2026-03-01")
b_v2$contrats$date_debut_gestion[cti1] <- D("2026-03-01")
b_v2$contrats$motif_fin[cti1] <- "zzz"
b_v3 <- b_v2
b_v2$garanties_souscrites$date_effet[gsi1] <- D("2026-03-01")
r_v2 <- calc_x(b_v2, excl_x("D02a", "risque_en_cours"))
r_v3 <- calc_x(b_v3, excl_x("D02a", "risque_en_cours"))
verifier_egal("#84, filtre de visibilité (a)2 et (a)3 : CTI1 invisible (effet au 2026-03-01), motif_fin hors_domaine ; GSI1 invisible par son effet (a)2 ou par son contrat (a)3, règle 1 : 8 rangées, garantie ensemble seule, dans les deux cas",
              lapply(list(r_v2, r_v3), function(r) list(nrow(r$donnees$enjeu), unique(r$donnees$enjeu$garantie))),
              list(list(8L, "ensemble"), list(8L, "ensemble")))
# Garde « lecture empêchée » de E-20 : (f2) avec code_garantie en entiers (refus
# type_incompatible de portée colonne) ; plan de C1 complété des déclarations que le bilan
# requiert alors. Avant (9faf54d) : identique ; une garde toujours franchie donne 56 rangées
# (garanties 1, 2 et 3).
b_ti <- b_dg
b_ti$garanties_souscrites$code_garantie <- seq_len(nrow(b_ti$garanties_souscrites))
p_ti <- within(p_c1, perimetre$segmentations <- seg_nc_ct)
p_ti$revalorisation$capital_deces$taux_par_annee <- c(`2024` = 0.03, `2025` = 0.024, `2026` = 0.024)
p_ti$donnees$seuils$d07b_mois <- 6L
p_ti$donnees$conventions <- NULL
p_ti$conventions$limite_age <- list(regle = "atteinte", age = "revolu")
p_ti$donnees$exclusions <- excl_x("D02a", "risque_en_cours")
r_ti <- calculer_provisions(b_ti, p_ti, tid)
gar_ecart <- function(r, t, m, a) {
  e <- r$donnees$enjeu
  sort(unique(e$garantie[e$table %in% t & e$motif %in% m & e$action %in% a]), method = "radix")
}
verifier_egal("#84, garde de lecture : code_garantie en entiers (type_incompatible, portée colonne, GSC1, GSI1, GSI3, 5 dossiers) : 42 rangées ; écarts D02a de contrats (conserver, exclure) de garantie ensemble seule ; écart type_incompatible : non_rattache et ensemble ; provisions arrêtées",
              list(nrow(r_ti$donnees$enjeu), gar_ecart(r_ti, "contrats", "D02a", "conserver"), gar_ecart(r_ti, "contrats", "D02a", "exclure"),
                   gar_ecart(r_ti, "garanties_souscrites", "type_incompatible", "refus"),
                   r_ti$donnees$refus_tables[r_ti$donnees$refus_tables$table == "garanties_souscrites",
                                             c("colonne", "motif", "portee", "nombre", "identifiants", "nombre_dossiers")],
                   unique(r_ti$provisions$statut_calcul)),
              list(42L, "ensemble", "ensemble", c("ensemble", "non_rattache"),
                   data.frame(colonne = "code_garantie", motif = "type_incompatible", portee = "colonne", nombre = 3L,
                              identifiants = "GSC1;GSI1;GSI3", nombre_dossiers = 5L, stringsAsFactors = FALSE),
                   "arrete"))
verifier("(4.1) (e) témoins : sans exclusion, les cellules de la base construite (C1) sont celles du § 7.8.4 (ensemble)",
         egal_mixte(vapply(c(P1, P2, P3, "total"), function(po) cel_x(r_c1, po)$montant, 0),
                    c(337225.9591013698, 103936, 4275.9860504871, 445437.9451518568)))

section("clé manquante ou vide dans la population de couverture exclue (#154 ; spécification donnees v1.8, § 2.2, B.4, « Sites résiduels »)")
# Appels internes sur la vue de la base construite à A1, mutée (ctx$base, vue$exclu) : aucun site
# n'est atteint par une base à l'arrêté A1 (sonde de #154 : la clé défectueuse refuse sa table en
# portée table, les postes sont arrêtés avant l'appel). Chaque état est mesuré pour "" et pour le
# témoin NA (C123-8), contre le témoin à clés renseignées (règles (i) à (iii) de #154, Q-B4 (T1)).
v154 <- function(f, cle) {   # f : mutation, rend la vue (vue$exclu est une copie, ctx un environnement)
  f(b2_vue(base, A1, p_c1$donnees, p_c1$conventions), cle)
}
ligne154 <- function(v, t, col, id) which(as.character(ns$valeurs_vue(v, t, col)) == id)
cles154 <- list(vide = "", manquante = NA_character_)
gce154 <- ns$garanties_couverture_exclue
# (i) contrat exclu : CTI1 exclu pour risque_en_cours ; GSI3 rattachée au contrat de clé `cle`
mut_ct <- function(v, cle) {
  if (!is.null(cle)) v$ctx$base$contrats$id_contrat[ligne154(v, "contrats", "id_contrat", "CTI1")] <- cle
  v$exclu$risque_en_cours$contrats[2L] <- TRUE
  if (!is.null(cle)) v$ctx$base$garanties_souscrites$id_contrat[3L] <- cle
  v
}
# (ii) identifiants rendus : GSI1 et GSI3 d'identifiant `cle`, GSI1 seule exclue (deux familles)
mut_id <- function(v, cle) {
  if (!is.null(cle)) v$ctx$base$garanties_souscrites$id_garantie_souscrite[c(2L, 3L)] <- cle
  v$exclu$engagement$garanties_souscrites[2L] <- TRUE
  v$exclu$risque_en_cours$garanties_souscrites[2L] <- TRUE
  v
}
for (k in names(cles154)) {
  cle <- cles154[[k]]
  verifier_egal(paste0("#154 garanties_couverture_exclue(), contrat exclu de clé ", k, " : GSI3, de contrat de clé ", k,
                       ", n'est pas exclue (aucun appariement) ; témoin renseigné : GSI1"),
                list(gce154(v154(mut_ct, cle), "risque_en_cours"), gce154(v154(mut_ct, NULL), "risque_en_cours")),
                list(character(0), "GSI1"))
  verifier_egal(paste0("#154 garanties_couverture_exclue(), GSI1 exclue d'identifiant ", k,
                       " : aucun identifiant NA ni \"\" rendu, aucune erreur ; témoin renseigné : GSI1"),
                list(gce154(v154(mut_id, cle), "engagement"), gce154(v154(mut_id, cle), "risque_en_cours"),
                     gce154(v154(mut_id, NULL), "engagement")),
                list(character(0), character(0), "GSI1"))
}
# même état atteint par une base, à l'arrêté égal à l'extraction (vue totale) : GSC1 d'identifiant
# manquant ou vide (table refusée en portée table), contrat CTC1 exclu pour risque_en_cours (D02a) ;
# témoin renseigné : GSC1 rendue
b154 <- base
b154$contrats$date_fin[1L] <- D("2019-06-01")
b154$contrats$date_saisie_fin[1L] <- D("2025-06-02")
b154$contrats$motif_fin[1L] <- "resiliation_adherent"
d154 <- p_c1$donnees
d154$exclusions <- do.call(rbind, lapply("D02a", function(m) data.frame(
  motif = m, famille = ns$FAMILLES_CALCUL, action = ifelse(ns$FAMILLES_CALCUL == "risque_en_cours", "exclure", "conserver"),
  stringsAsFactors = FALSE)))
AX154 <- D("2026-03-31")
for (k in names(cles154)) {
  b <- b154
  b$garanties_souscrites$id_garantie_souscrite[1L] <- cles154[[k]]
  verifier_egal(paste0("#154 base, arrêté à l'extraction : GSC1 d'identifiant ", k, ", CTC1 exclu (D02a, risque_en_cours) : ",
                       "aucun identifiant rendu ; témoin renseigné : GSC1"),
                list(gce154(b2_vue(b, AX154, d154, p_c1$conventions), "risque_en_cours"),
                     gce154(b2_vue(b154, AX154, d154, p_c1$conventions), "risque_en_cours")),
                list(character(0), "GSC1"))
}
# segments_vue() (exclue_d, exclue_c ; règle (ii)) : une garantie souscrite d'identifiant
# manquant ou vide ne porte aucune unité contrat, exclue ou non
unites154 <- function(v) {
  s <- ns$segments_vue(v, list(ct = list(regle = "contrat")), unites_c1)
  sort(unique(s$id_contrat[is.na(s$id_dossier)]), method = "radix")
}
mut_seg <- function(v, cle) {
  if (!is.null(cle)) v$ctx$base$garanties_souscrites$id_garantie_souscrite[2L] <- cle
  v
}
for (k in names(cles154)) {
  cle <- cles154[[k]]
  verifier_egal(paste0("#154 segments_vue() : GSI1 d'identifiant ", k, " : CTI1 n'est pas une unité ; GSI1 et GSI3 d'identifiant ", k,
                       ", GSI1 exclue : ni CTI1 ni CTI3 ; témoins renseignés : CTC1, CTI1, CTI3 et CTC1, CTI3"),
                list(unites154(v154(mut_seg, cle)), unites154(v154(mut_id, cle)),
                     unites154(v154(mut_seg, NULL)), unites154(v154(mut_id, NULL))),
                list(c("CTC1", "CTI3"), "CTC1", c("CTC1", "CTI1", "CTI3"), c("CTC1", "CTI3")))
}
# segments_vue(), codes de garantie d'un contrat (ligne_activite ; #158, site 4) : le code d'une
# garantie souscrite d'id_contrat manquant ou vide n'est jamais attribué à un contrat (comparaison
# par apparier_cles(), non par ==, qui laissait un NA au vecteur des codes) ; résultat identique
# avant et après. GSI1.id_contrat de clé `cle` : CTI1 n'est plus une unité, les autres gardent
# leur ligne d'activité
mut_seg_ct <- function(v, cle) {
  if (!is.null(cle)) v$ctx$base$garanties_souscrites$id_contrat[2L] <- cle
  v
}
la154 <- function(cle) {
  s <- ns$segments_vue(v154(mut_seg_ct, cle), list(la = list(regle = "ligne_activite", correspondance = list(deces = "ldec"))),
                       unites_c1)
  s <- s[is.na(s$id_dossier), , drop = FALSE]
  list(s$id_contrat, s$segment)
}
for (k in names(cles154)) {
  verifier_egal(paste0("#158 segments_vue(), ligne_activite : GSI1.id_contrat de clé ", k, " : unités contrat CTC1 et CTI3, ligne ldec ; ",
                       "témoin renseigné : CTC1, CTI1, CTI3"),
                list(la154(cles154[[k]]), la154(NULL)),
                list(list(c("CTC1", "CTI3"), c("ldec", "ldec")), list(c("CTC1", "CTI1", "CTI3"), rep("ldec", 3L))))
}
# engagement : contrat de la garantie souscrite des dossiers (couverture_exclue) et ligne du
# dossier de l'état (i_dos)
cat154 <- catalogue_garanties()
p1_154 <- function(v) {
  x <- ns$calculer_engagement(v, p_c1, tb, cat154, "deces", "sinistres_declares_non_regles")$cellules
  x <- x[x$segment == "ensemble", ]
  list(montant = x$montant, nombre_dossiers = x$nombre_dossiers, motif_arret = x$motif_arret)
}
mut_eng_ct <- function(v, cle) {
  if (!is.null(cle)) {
    v$ctx$base$contrats$id_contrat[1L] <- cle
    v$ctx$base$garanties_souscrites$id_contrat[1L] <- cle
  }
  v$exclu$engagement$contrats[1L] <- TRUE
  v
}
# DOR1 et DOR3 de clé `cle`, DOR3 seul exclu pour engagement
mut_eng_dos <- function(v, cle) {
  if (!is.null(cle)) v$ctx$base$dossiers$id_dossier[c(1L, 2L)] <- cle
  v$exclu$engagement$dossiers[2L] <- TRUE
  v
}
for (k in names(cles154)) {
  cle <- cles154[[k]]
  verifier_egal(paste0("#154 calculer_engagement() : CTC1 exclu pour engagement, CTC1 et GSC1.id_contrat de clé ", k,
                       " : GSC1 n'est rattachée à aucun contrat, ni exclue par lui (ses dossiers restent dans la population, ",
                       "affiliation non déterminée) ; témoin renseigné : P1 = 0, 0 dossier"),
                list(p1_154(v154(mut_eng_ct, cle)), p1_154(v154(mut_eng_ct, NULL))),
                list(list(montant = NA_real_, nombre_dossiers = NA_integer_, motif_arret = "affiliation_non_determinee"),
                     list(montant = 0, nombre_dossiers = 0L, motif_arret = NA_character_)))
  verifier(paste0("#154 calculer_engagement() : DOR1 et DOR3 d'identifiant ", k, ", DOR3 seul exclu (appel interne, état ",
                  "inatteignable par une base) : erreur interne, jamais un retrait silencieux de la population ; ",
                  "témoin renseigné : aucune erreur"),
           local({
             m <- tryCatch({ p1_154(v154(mut_eng_dos, cle)); "aucune erreur" }, error = function(e) conditionMessage(e))
             t <- tryCatch({ p1_154(v154(mut_eng_dos, NULL)); "aucune erreur" }, error = function(e) conditionMessage(e))
             startsWith(m, "erreur interne de provie : calculer_engagement() : dossier") && identical(t, "aucune erreur")
           }))
  # sonde par une base : un identifiant de dossier manquant ou vide refuse dossiers en portée
  # table ; P1 et P2 sont arrêtés avant etats_a_date() (M239), sans erreur
  b_dos <- base
  b_dos$dossiers$id_dossier[1L] <- cle
  p_dos <- p_c1   # déclarations exigées par le bilan de cette base (D07, limite d'âge, D04a, D04b)
  p_dos$revalorisation$capital_deces$taux_par_annee <- c(`2024` = 0.03, `2025` = 0.024, `2026` = 0.024)
  p_dos$donnees$seuils$d07b_mois <- 6L
  p_dos$donnees$conventions <- NULL
  p_dos$conventions$limite_age <- list(regle = "atteinte", age = "revolu")
  p_dos$donnees$exclusions <- do.call(rbind, lapply(c("D04a", "D04b"), function(m) data.frame(
    motif = m, famille = ns$FAMILLES_CALCUL, action = "conserver", stringsAsFactors = FALSE)))
  verifier_egal(paste0("#154 calculer_provisions(), base : DOR1 d'identifiant ", k, " : P1 et P2 arrêtés, aucune erreur"),
                local({
                  r <- tryCatch(calculer_provisions(b_dos, p_dos, tid), error = function(e) e)
                  if (inherits(r, "error")) conditionMessage(r) else {
                    x <- r$provisions[r$provisions$segment == "ensemble" & r$provisions$poste %in% c(P1, P2), ]
                    unique(x$statut_calcul)
                  }
                }),
                "arrete")
}
# P3 individuel : garantie souscrite → contrat, contrat → assuré, assuré → sinistre
ind154 <- function(v) {
  x <- ns$provisions_individuelles(v, p_c1, tb, FALSE)
  list(id_contrat = x$contrats$id_contrat, arret = x$arret, identifiant = x$identifiant)
}
mut_ind_gs <- function(v, cle) {   # CTI1 et GSI3.id_contrat de clé `cle`, aucune exclusion
  if (!is.null(cle)) {
    v$ctx$base$contrats$id_contrat[2L] <- cle
    v$ctx$base$garanties_souscrites$id_contrat[3L] <- cle
  }
  v
}
mut_ind_as <- function(v, cle) {   # CTI1.id_assure et la ligne ASI3 de assures de clé `cle`
  if (!is.null(cle)) {
    v$ctx$base$contrats$id_assure[2L] <- cle
    v$ctx$base$assures$id_assure[ligne154(v, "assures", "id_assure", "ASI3")] <- cle
  }
  v
}
mut_ind_si <- function(v, cle) {   # CTI1.id_assure et SIR1.id_assure (décès survenu avant A1) de clé `cle`
  v$ctx$base$contrats$id_assure[2L] <- if (is.null(cle)) "ASI1" else cle
  v$ctx$base$sinistres$id_assure[1L] <- if (is.null(cle)) "ASI1" else cle
  v
}
for (k in names(cles154)) {
  cle <- cles154[[k]]
  verifier_egal(paste0("#154 provisions_individuelles() : GSI1 d'identifiant ", k, " hors de la population (CTI3 seul) ; ",
                       "GSI1 et GSI3 d'identifiant ", k, ", GSI1 exclue : aucun contrat ; témoin renseigné : CTI1, CTI3"),
                list(ind154(v154(mut_seg, cle)), ind154(v154(mut_id, cle)), ind154(v154(mut_seg, NULL))),
                list(list(id_contrat = "CTI3", arret = NA_character_, identifiant = NA_character_),
                     list(id_contrat = NULL, arret = NA_character_, identifiant = NA_character_),
                     list(id_contrat = c("CTI1", "CTI3"), arret = NA_character_, identifiant = NA_character_)))
  verifier_egal(paste0("#154 provisions_individuelles() : CTI1 et GSI3.id_contrat de clé ", k, " : aucune garantie appariée à un ",
                       "contrat (aucun contrat) ; témoin renseigné : CTI1, CTI3"),
                list(ind154(v154(mut_ind_gs, cle)), ind154(v154(mut_ind_gs, NULL))),
                list(list(id_contrat = NULL, arret = NA_character_, identifiant = NA_character_),
                     list(id_contrat = c("CTI1", "CTI3"), arret = NA_character_, identifiant = NA_character_)))
  verifier_egal(paste0("#154 provisions_individuelles() : CTI1.id_assure et ASI3 de clé ", k, " : assuré de CTI1 non apparié, ",
                       "naissance inconnue, poste arrêté (parametre_non_determine, CTI1)"),
                ind154(v154(mut_ind_as, cle)),
                list(id_contrat = NULL, arret = "parametre_non_determine", identifiant = "CTI1"))
  verifier_egal(paste0("#154 provisions_individuelles() : CTI1.id_assure et SIR1.id_assure de clé ", k, " : le décès n'est pas ",
                       "apparié à l'assuré (assuré non apparié, poste arrêté sur CTI1) ; témoin renseigné ASI1 : CTI1 sort, CTI3 seul"),
                list(ind154(v154(mut_ind_si, cle)), ind154(v154(mut_ind_si, NULL))),
                list(list(id_contrat = NULL, arret = "parametre_non_determine", identifiant = "CTI1"),
                     list(id_contrat = "CTI3", arret = NA_character_, identifiant = NA_character_)))
}
# P3 collectif : contrat ↔ garantie souscrite, cotisation → garantie souscrite
col154 <- function(v) {
  x <- ns$provisions_collectives(v, p_c1)
  list(id_contrat = x$id_contrat, arret = attr(x, "arret"))
}
mut_col_ct <- function(v, cle) {   # CTC1 et GSC1.id_contrat de clé `cle`
  if (!is.null(cle)) {
    v$ctx$base$contrats$id_contrat[1L] <- cle
    v$ctx$base$garanties_souscrites$id_contrat[1L] <- cle
  }
  v
}
mut_col_gs <- function(v, cle) {   # GSC1 et ses cotisations COC1, COC2 de clé `cle`
  if (!is.null(cle)) {
    v$ctx$base$garanties_souscrites$id_garantie_souscrite[1L] <- cle
    v$ctx$base$cotisations$id_garantie_souscrite[] <- cle
  }
  v
}
for (k in names(cles154)) {
  cle <- cles154[[k]]
  verifier_egal(paste0("#154 provisions_collectives() : CTC1 et GSC1.id_contrat de clé ", k, " : aucun contrat du champ ; ",
                       "GSC1 et ses cotisations de clé ", k, " : aucun contrat du champ ; témoin renseigné : CTC1"),
                list(col154(v154(mut_col_ct, cle)), col154(v154(mut_col_gs, cle)), col154(v154(mut_col_ct, NULL))),
                list(list(id_contrat = character(0), arret = NA_character_), list(id_contrat = character(0), arret = NA_character_),
                     list(id_contrat = "CTC1", arret = NA_character_)))
}

section("période couverte manquante d'une cotisation de P3 (critère (4.5), § 5.5, § 5.6, § 6.2, erratum v1.0.15)")
# Base construite, plan recommandees à A = 2025-12-31 ; D03f déclaré pour risque_en_cours (les
# trois autres familles en conserver), ou en hypothèse H (deux référentiels, poste tous) ; sans
# segmentation, puis avec nature_contrat et contrat. Valeurs en dur : § 7.7, critère (4.5).
hyp_x <- function(m) lapply(ns$REFERENTIELS, function(r) list(motif = m, referentiel = r, poste = "tous", valeur = "regle"))
plan_45 <- function(seg, ex = NULL, h = NULL) {
  q <- p_c1
  q$perimetre$segmentations <- seg
  if (!is.null(ex)) q$donnees$exclusions <- ex
  if (!is.null(h)) q$donnees$hypotheses <- h
  q
}
segs_45 <- list(sans = list(), avec = list(nc = list(regle = "nature_contrat", segment_non_determine = "non_determine"), ct = list(regle = "contrat", segment_non_determine = "non_determine")))
b_cf <- base   # fin_periode de COC1 manquante
b_cf$cotisations$fin_periode[b_cf$cotisations$id_cotisation == "COC1"] <- as.Date(NA)
b_cf2 <- base  # debut_periode de COC1 manquante, mouvement au 2025-08-20
b_cf2$cotisations$debut_periode[b_cf2$cotisations$id_cotisation == "COC1"] <- as.Date(NA)
b_cf2$cotisations$date_mouvement[b_cf2$cotisations$id_cotisation == "COC1"] <- D("2025-08-20")
b_un <- b_cf   # périodicité unique : règle H non applicable
b_un$garanties_souscrites$periodicite_cotisation[b_un$garanties_souscrites$id_garantie_souscrite == "GSC1"] <- "unique"
b_k <- base    # témoin de Kleene : debut_periode de COC2 manquante, fin 2025-06-30 au plus A
b_k$cotisations$debut_periode[b_k$cotisations$id_cotisation == "COC2"] <- as.Date(NA)
id_arret <- function(r) {
  pr <- r$fiche$parametres_retenus$postes
  ns$lire_liste(charToRaw(pr$parametres[pr$poste == P3]))$identifiant_arret
}
for (nom_s in names(segs_45)) {
  sg <- segs_45[[nom_s]]
  et <- paste0(" (", nom_s, " segmentation)")
  r_45a <- calculer_provisions(b_cf, plan_45(sg, ex = excl_x("D03f", "risque_en_cours")), tid)
  verifier(paste0("(4.5) (a) b_cf, D03f exclure : P3 3 710,670981993908, total 444 872,630083363678 ; exclusions D03f risque_en_cours exclure, 1 ligne", et),
           egal_mixte(c(cel_x(r_45a, P3)$montant, cel_x(r_45a, "total")$montant), c(3710.670981993908, 444872.630083363678)) &&
             identical(r_45a$donnees$exclusions$nombre_lignes[r_45a$donnees$exclusions$motif == "D03f" &
                                                                r_45a$donnees$exclusions$action == "exclure"], 1L))
  r_45b <- motif_de(r_45b_r <- calculer_provisions(b_cf, plan_45(sg, ex = excl_x("D03f", "aucune")), tid))
  q_b <- r_45b_r$provisions
  verifier_egal(paste0("(4.5) (b) b_cf, D03f conserver : P3 arrêté (parametre_non_determine, CTC1), total arrêté ; P1 et P2 inchangés ; P3 arrêté dans chaque segment restitué", et),
                list(r_45b, unique(q_b$motif_arret[q_b$poste == P3]), unique(q_b$statut_calcul[q_b$poste == P3]),
                     unique(q_b$motif_arret[q_b$poste == "total"]), id_arret(r_45b_r),
                     egal_mixte(c(cel_x(r_45b_r, P1)$montant, cel_x(r_45b_r, P2)$montant), c(337225.959101369779, 103936))),
                list("aucun", "parametre_non_determine", "arrete", "poste_arrete:provision_mathematique_temporaire_deces", "CTC1",
                     TRUE))
  r_45c <- calculer_provisions(b_cf, plan_45(sg, h = hyp_x("D03f")), tid)
  verifier(paste0("(4.5) (c) b_cf, D03f H (période 2025-07-01 au 2026-06-30) : P3 4 275,986050487058, total 445 437,945151856809, P3 jugement_expert ; hypotheses_defaut D03f, 1 ligne par référentiel", et),
           egal_mixte(c(cel_x(r_45c, P3)$montant, cel_x(r_45c, "total")$montant), c(4275.986050487058, 445437.945151856809)) &&
             identical(cel_x(r_45c, P3)$statut_resultat, "jugement_expert") &&
             identical(r_45c$donnees$hypotheses_defaut$nombre[r_45c$donnees$hypotheses_defaut$motif == "D03f"], c(1L, 1L)))
  r_45d_x <- calculer_provisions(b_cf2, plan_45(sg, ex = excl_x("D03f", "risque_en_cours")), tid)
  r_45d <- calculer_provisions(b_cf2, plan_45(sg, h = hyp_x("D03f")), tid)
  verifier(paste0("(4.5) (d) b_cf2 : D03f exclure : P3 3 710,670981993908 ; D03f H (période 2025-08-01 au 2026-07-31, fin_periode présente non lue) : P3 4 372,8079682953, total 445 534,7670696651, CTC1 662,1369863014", et),
           egal_mixte(c(cel_x(r_45d_x, P3)$montant, cel_x(r_45d, P3)$montant, cel_x(r_45d, "total")$montant),
                      c(3710.670981993908, 4372.8079682953, 445534.7670696651)) &&
             egal_mixte(cel_x(r_45d, P3)$montant - 3710.670981993908, 1200 * 0.95 * 212 / 365))
  r_45e <- calculer_provisions(b_un, plan_45(sg, h = hyp_x("D03f")), tid)
  verifier_egal(paste0("(4.5) (e) périodicité unique, D03f H : P3 arrêté, parametre_non_determine, CTC1", et),
                list(cel_x(r_45e, P3)$montant, unique(r_45e$provisions$motif_arret[r_45e$provisions$poste == P3]), id_arret(r_45e)),
                list(NA_real_, "parametre_non_determine", "CTC1"))
  r_45f <- calculer_provisions(b_k, plan_45(sg, ex = excl_x("D03f", "aucune")), tid)
  verifier(paste0("(4.5) (f) témoin de Kleene : debut_periode de COC2 manquante, fin 2025-06-30 au plus A, D03f conserver : P3 4 275,986050487058, calculé", et),
           egal_mixte(cel_x(r_45f, P3)$montant, 4275.986050487058) &&
             all(r_45f$provisions$statut_calcul[r_45f$provisions$poste == P3] == "calcule"))
}
v_g <- b2_vue(base, A1, p_c1$donnees, p_c1$conventions)
v_g$ctx$base$cotisations$montant[v_g$ctx$base$cotisations$id_cotisation == "COC1"] <- NA_real_
verifier("(4.5) (g) provisions_collectives() : une cotisation de montant NA dans la vue est une erreur interne explicite, jamais un montant amputé",
         startsWith(motif_de(ns$provisions_collectives(v_g, p_c1)), "autre : erreur interne de provie"))
verifier_egal("(4.5) periode_cotisation_regle() : premier jour du mois du mouvement, p = 12, 6, 3, 1 mois ; unique, valeur illisible ou mouvement manquant : NA",
              lapply(ns$periode_cotisation_regle(D(c("2025-08-20", "2025-01-31", "2024-02-29", "2025-12-05", "2025-08-20", "2025-08-20", NA)),
                                                 c("annuelle", "semestrielle", "trimestrielle", "mensuelle", "unique", "bimestrielle",
                                                   "annuelle")), format),
              list(debut = c("2025-08-01", "2025-01-01", "2024-02-01", "2025-12-01", NA, NA, NA),
                   fin = c("2026-07-31", "2025-06-30", "2024-04-30", "2025-12-31", NA, NA, NA)))
# (h) C90-1 (#90 ; spécification `donnees` v1.9, § 9.4 ; T7 levé) : D02a sous H, relation R9 :
# survenance et déclaration de SIR4 tenues pour inconnues dans la vue ; P2 lit la survenance
# (revalorisation) : arrêt parametre_non_determine, DOR4 ; P1 inchangé (aucun dossier de SIR4).
b_h90 <- base
b_h90$sinistres$date_declaration[3L] <- D("2024-06-01")
p_alt <- b2_plan_reference("alternatives", A1, tb)
p_h90 <- p_alt
p_h90$donnees$hypotheses <- c(p_h90$donnees$hypotheses, hyp_x("D02a"))
p_c90 <- p_alt
p_c90$donnees$exclusions <- rbind(p_c90$donnees$exclusions, excl_x("D02a", "aucune"))
verifier("(4.5) (h) témoin : D02a sur sinistres.date_declaration (SIR4 au 2024-06-01), plan alternatives, D02a conserver : P2 126 906,734629181941",
         egal_mixte(cel_x(calculer_provisions(b_h90, p_c90, tid), P2)$montant, 126906.734629181941))
# erreur interne gardée (tryCatch) : une date inconnue lue comme une date échoue à l'assertion
r_h90 <- tryCatch(calculer_provisions(b_h90, p_h90, tid), error = identity)
verifier("(4.5) (h) C90-1 : D02a sous H (R9, SIR4) : le calcul aboutit (arrêt du poste, jamais une erreur interne)",
         !inherits(r_h90, "error"))
id_arret_poste <- function(r, po) {
  pr <- r$fiche$parametres_retenus$postes
  ns$lire_liste(charToRaw(pr$parametres[pr$poste == po]))$identifiant_arret
}
verifier_egal("(4.5) (h) C90-1 : D02a sous H (R9, SIR4) : P2 arrêté (parametre_non_determine, DOR4), total arrêté ; P1 égal à sa valeur sous conserver ; hypotheses_defaut D02a, 1 ligne par référentiel",
              list(cel_x(r_h90, P2)$montant, unique(r_h90$provisions$motif_arret[r_h90$provisions$poste == P2]), id_arret_poste(r_h90, P2),
                   unique(r_h90$provisions$statut_calcul[r_h90$provisions$poste == "total"]),
                   cel_x(r_h90, P1)$montant == cel_x(calculer_provisions(b_h90, p_c90, tid), P1)$montant,
                   r_h90$donnees$hypotheses_defaut$nombre[r_h90$donnees$hypotheses_defaut$motif == "D02a"]),
              list(NA_real_, "parametre_non_determine", "DOR4", "arrete", TRUE, c(1L, 1L)))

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
b_ge <- base   # GSC1 : effet postérieur à l'arrêté, invisible à A ; ses dossiers restent dans la vue (exception de la règle 1)
b_ge$garanties_souscrites$date_effet[1L] <- D("2026-03-01")
# C83-1 : l'échec attendu de #83 (T6, § 9.8) passe, marque retirée
verifier("C83-1, (4.4) GSC1 d'effet au 2026-03-01, A = 2025-12-31, sans déclaration : D10b signalé et exigé (declarations_requises), refus declaration_manquante",
         local({
           v <- b2_vue(b_ge, A1, p_c1$donnees, p_c1$conventions)
           any(v$bilan$signalements$code == "D10b") && any(v$bilan$declarations_requises$motif == "D10b") &&
             identical(motif_de(calculer_provisions(b_ge, p_c1, tid)), "declaration_manquante")
         }))
# C83-2 : sous conserver, P1 et P2 (qui lisent les colonnes de la garantie) arrêtés
# parametre_non_determine, premier dossier en cause DOR1, jamais calculés sur la version invisible
# (avant #83 : P1 = P2 = 0, dossiers sortis de la vue en silence) ; P3 inchangé ; sous exclure
# pour engagement, dossiers exclus (P1 = P2 = 0), enjeu de D10b sur les cinq dossiers
plan_d10b <- function(actions, a = A1, base_plan = p_c1) {
  p <- base_plan
  p$arrete <- a
  p$donnees$exclusions <- c(p$donnees$exclusions, lapply(seq_along(actions), function(i) {
    list(motif = names(actions)[i], famille = ns$FAMILLES_CALCUL[(i - 1L) %% 4L + 1L], action = actions[[i]])
  }))
  p
}
d10b <- function(...) stats::setNames(list(...), rep("D10b", length(list(...))))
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
r_83c <- calculer_provisions(b_ge, plan_d10b(d10b("conserver", "conserver", "conserver", "conserver")), tid)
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
b_ct <- base
b_ct$contrats$date_effet[b_ct$contrats$id_contrat == "CTC1"] <- D("2026-03-01")
d11a <- function(...) stats::setNames(list(...), rep("D11a", length(list(...))))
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
verifier_egal("#175 1.9.6 (i) T1 et T2 : événement exclu (D01b) : état déterminé, affiliations non lues : postes_arretes NA (affiliations ; evenements) ; P1 337 225,95910136978, P2 103 936, P3 4 275,98605048706, tardifs 0 (#259), total 445 437,94515185681, calculés",
              lapply(r2725, function(z) { z[[3L]] <- z[[3L]][-4L]; z }),
              list(list(NA_character_, rep("calcule", 5L), c(103936, 4275.98605048706, 337225.95910136978, 445437.94515185681)),
                   list(c(NA_character_, NA_character_), rep("calcule", 5L),
                        c(103936, 4275.98605048706, 337225.95910136978, 445437.94515185681))), tolerance = EPS)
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
# C175-6 (invariant) : sur tous les résultats de calculer_provisions() gardés par ce fichier (objets
# resultat_provie, à toute profondeur des listes de l'environnement du fichier), chaque poste de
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
# C190-3 (m14) : base construite, salaires x 1,0659e303, COC1 = 1e306 : P1, P2 et P3 finis,
# totaux `ensemble` et `collectif_obligatoire` non finis
b_m14 <- base
b_m14$affiliations$salaire_reference <- b_m14$affiliations$salaire_reference * 1.0659e303
b_m14$cotisations$montant[b_m14$cotisations$id_cotisation == "COC1"] <- 1e306
r_m14 <- essai_190(b_m14, p_c1)
verifier_egal("C190-3 : postes finis, totaux ensemble et collectif_obligatoire non finis : ces deux cellules seules arrêtées montant_non_fini (total arrêté sans poste arrêté) ; P1 1,7958864413951997e308, P2 103 935,99999999999, P3 4,7109589041095883e305, calculés ; total individuel 3 710,6709819939083 (avant, 50c170d : les deux totaux Inf, calculés)",
              list(cel_190(r_m14, "total"), cel_190(r_m14, "total", "collectif_obligatoire"), cel_190(r_m14, "total", "individuel"),
                   cel_190(r_m14, "sinistres_declares_non_regles"), cel_190(r_m14, "capitaux_non_reclames"), cel_190(r_m14, P3_190)),
              list(arrete_190("montant_non_fini"), arrete_190("montant_non_fini"),
                   list(3710.6709819939083, 0L, "exact", "calcule", NA_character_),
                   list(1.7958864413951997e308, 4L, "jugement_expert", "calcule", NA_character_),
                   list(103935.99999999999, 1L, "exact", "calcule", NA_character_),
                   list(4.7109589041095883e305, 0L, "approximation_numerique", "calcule", NA_character_)))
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
                   337225.95910136978, TRUE))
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
# résultats de calculer_provisions() gardés par ce fichier (même parcours que C175-6 : objets
# resultat_provie à toute profondeur des listes de l'environnement du fichier, dix couples de
# référence compris), dont les bases adverses ci-dessus (avant, 50c170d : violé par C190-3, C190-4
# et C190-6 ; C190-5, erreur interne)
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
verifier_egal("C167-1 (#167) : PRR3 exclue sous D03g : P1 378 436,17279999994 et total 486 648,15885048697 calculés ; DOR3 104 975,35999999999 ; enjeu prestations_ecartees 40 000 (1 dossier) copié vers P1 et P2",
              list(ens_167(r_167_g),
                   r_167_g$dossiers$montant[r_167_g$dossiers$poste == "sinistres_declares_non_regles" &
                                              r_167_g$dossiers$id_dossier == "DOR3"],
                   enj_167(r_167_g)),
              list(list(c("sinistres_declares_non_regles", "total"), c("calcule", "calcule"), c(NA_character_, NA_character_),
                        c(378436.17279999994, 486648.15885048697)),
                   104975.35999999999,
                   list(c("ensemble", "sinistres_declares_non_regles", "capitaux_non_reclames", "ensemble"), rep(40000, 4L),
                        rep(1L, 4L), rep(NA_character_, 4L))),
              tolerance = EPS)
# C167-2 : PRR3 sans date de règlement (D03i), exclure : mêmes P1 et total ; à A < extraction,
# l'enjeu de la ligne est NA, cause visibilite_non_determinee (4 rangées engagement, § 4.2)
verifier_egal("C167-2 (#167) : PRR3 exclue sous D03i : P1 et total de C167-1 ; enjeu prestations_ecartees NA, cause visibilite_non_determinee (4 rangées engagement)",
              list(ens_167(r_167_i), enj_167(r_167_i)),
              list(list(c("sinistres_declares_non_regles", "total"), c("calcule", "calcule"), c(NA_character_, NA_character_),
                        c(378436.17279999994, 486648.15885048697)),
                   list(c("ensemble", "sinistres_declares_non_regles", "capitaux_non_reclames", "ensemble"), rep(NA_real_, 4L),
                        rep(NA_integer_, 4L), rep("visibilite_non_determinee", 4L))),
              tolerance = EPS)
# C167-3 : traitement central déjà déclarable : D03g en hypothèse H, délai de prestations 0
# (PRR3 visible, gardée) : P1 de la base (DOR3 jugement_expert, D03g)
q_167 <- p_c1
q_167$donnees$hypotheses <- c(q_167$donnees$hypotheses, hyp_x("D03g"))
q_167$donnees$seuils$d03g_delai_jours <- list(prestations = 0)
r_167_h <- calculer_provisions(prr3_167("date_saisie"), q_167, tid)
verifier_egal("C167-3 (#167) : D03g sous H, délai 0 : P1 337 225,95910136978 et total 445 437,94515185681 calculés ; DOR3 63 765,146301369845, jugement_expert, D03g",
              list(ens_167(r_167_h),
                   as.list(r_167_h$dossiers[r_167_h$dossiers$poste == "sinistres_declares_non_regles" & r_167_h$dossiers$id_dossier == "DOR3",
                                            c("montant", "statut_resultat", "hypotheses_defaut")])),
              list(list(c("sinistres_declares_non_regles", "total"), c("calcule", "calcule"), c(NA_character_, NA_character_),
                        c(337225.95910136978, 445437.94515185681)),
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
verifier_egal("C167-5 (#167, contre-témoin D01b) : doublon PRR3B : sous exclure, P1 337 225,95910136978 ; sous conserver, P1 296 015,74540273967",
              lapply(c("exclure", "conserver"), function(a)
                ens_167(calculer_provisions(prr3b_167(base), excl_175("D01b", a), tid))[[4L]][1L]),
              list(337225.95910136978, 296015.74540273967), tolerance = EPS)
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
verifier_egal("§ D.14 (visa M980) : provisions totales deces, comptes_sociaux, ensemble : J2, J4 183 296,81999999998 ; C1 445 437,94515185681 et C3 469 931,43956946838 inchangés ; C2, C4 arrêtés poste_arrete:tardifs ; V1 1 697 128,5409129704 ; V2 1 253 441,8002023592 (1e-10)",
              r3217[!(names(r3217) %in% c("J1", "J3"))],
              lapply(list(J2 = 183296.81999999998, J4 = 183296.81999999998, C1 = 445437.94515185681, C2 = NA,
                          C3 = 469931.43956946838, C4 = NA, V1 = 1697128.5409129704, V2 = 1253441.8002023592),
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
