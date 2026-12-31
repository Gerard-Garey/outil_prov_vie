# Tests unitaires du module `calculer_provisions` (R/calculer_provisions.R) et de segments_vue() (module
# `donnees`), part 1 sur 3 : point d'entrée, objet rendu, segments, fiche et rejeu, population sous couverture exclue, périodes manquantes.
# Point d'entrée, table ETAPES, objet resultat_provie et ses invariants (a) à (f) (ADR 0010, points 4 à 7),
# total arrêté (spécification de B2, § 6.1), refus d'appel et arrêt de poste distingués (point 11),
# declarations_requises vide (refus declaration_manquante), enjeu par poste, fiche et empreintes, rejeu
# (rejouer_fiche()) (#67 ; spécification de B2, § 7.7).
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_calculer_provisions.R.
source(file.path(racine, "tests", "aides_calculer_provisions.R"), local = TRUE)
EPS <- 1e-10   # tolérance des comparaisons de cette part, résolue dans le fichier par recensement_tolerances.R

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
         r_ad, list(list(segment = "ADC1", montant = 341949.85030136978, nombre = 4L),
                    list(segment = "ADC1", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("ADC1", "nd"), montant = c(565.31506849315065, 3710.6709819939083), nombre = c(0L, 0L)),
                    list(segment = c("ADC1", "nd"), montant = c(446451.16536986291, 3710.6709819939083), nombre = c(5L, 0L))))
b_se <- base
b_se$adherents$secteur_activite[b_se$adherents$id_adherent == "ADC1"] <- "S1"
r_se <- calc89(b_se, "secteur_activite")
temoin89("C89-2, secteur_activite, ADC1 au secteur S1 : mêmes montants que adherent, S1 à la place d'ADC1",
         r_se, list(list(segment = "S1", montant = 341949.85030136978, nombre = 4L),
                    list(segment = "S1", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("S1", "nd"), montant = c(565.31506849315065, 3710.6709819939083), nombre = c(0L, 0L)),
                    list(segment = c("S1", "nd"), montant = c(446451.16536986291, 3710.6709819939083), nombre = c(5L, 0L))))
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
         r_ge, list(list(segment = c("DEL1", "interne"), montant = c(173209.34399999998, 168740.50630136984), nombre = c(2L, 2L)),
                    list(segment = "interne", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("interne", "nd"), montant = c(3611.747188048319, 664.23886243873983), nombre = c(0L, 0L)),
                    list(segment = c("DEL1", "interne", "nd"), montant = c(173209.34399999998, 276288.25348941813, 664.23886243873983),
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
         r_co, list(list(segment = "ensemble", montant = 341949.85030136978, nombre = 4L),
                    list(segment = "ensemble", montant = 103935.99999999999, nombre = 1L),
                    list(segment = c("cadres;ensemble", "ensemble"), montant = c(565.31506849315065, 3710.6709819939083),
                         nombre = c(0L, 0L)),
                    list(segment = c("cadres;ensemble", "ensemble", "nd"), montant = c(565.31506849315065, 449596.52128336368, 0),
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
verifier("C89-5 : contrats.gestionnaire manquant sur CTC1, plan sans gestionnaire : total 450 161,83635185681 calculé, trois postes calculés, refus de portée ligne",
         egal_mixte(q_f2$montant[q_f2$poste == "total"], 450161.83635185681) && all(q_f2$statut_calcul == "calcule") &&
           identical(r_f2$donnees$refus_tables$motif, "manquant_obligatoire"))
r_f2g <- calc89(b_f2, "gestionnaire")
temoin89("C89-5 : même base, segmentation gestionnaire : CTC1 (P3) au libellé, dossiers à interne (sinistres.gestionnaire), aucun arrêt",
         r_f2g, list(list(segment = "interne", montant = 341949.85030136978, nombre = 4L),
                     list(segment = "interne", montant = 103935.99999999999, nombre = 1L),
                     list(segment = c("interne", "nd"), montant = c(3710.6709819939083, 565.31506849315065), nombre = c(0L, 0L)),
                     list(segment = c("interne", "nd"), montant = c(449596.52128336368, 565.31506849315065), nombre = c(5L, 0L))))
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
         r_cna, list(list(segment = "ensemble", montant = 341949.85030136978, nombre = 4L),
                     list(segment = "ensemble", montant = 103935.99999999999, nombre = 1L),
                     list(segment = c("ensemble", "nd"), montant = c(3710.6709819939083, 565.31506849315065), nombre = c(0L, 0L)),
                     list(segment = c("ensemble", "nd"), montant = c(449596.52128336368, 565.31506849315065), nombre = c(5L, 0L))))
verifier_egal("D4 (i) : refus manquant_obligatoire de portée ligne sur garanties_souscrites.college",
              as.list(r_cna$donnees$refus_tables[c("table", "colonne", "motif", "portee")]),
              list(table = "garanties_souscrites", colonne = "college", motif = "manquant_obligatoire", portee = "ligne"))
# D4 (ii) : contrats.date_debut_gestion manquante sur CTI1, segmentation gestionnaire : CTI1 au
# libellé (gestionnaire inconnu à l'arrêté), aucun poste arrêté
b_dna <- base
b_dna$contrats$date_debut_gestion[b_dna$contrats$id_contrat == "CTI1"] <- NA
r_dna <- calc89(b_dna, "gestionnaire")
temoin89("D4 (ii) : date_debut_gestion manquante sur CTI1 : CTI1 (P3) au libellé, aucun arrêt",
         r_dna, list(list(segment = "interne", montant = 341949.85030136978, nombre = 4L),
                     list(segment = "interne", montant = 103935.99999999999, nombre = 1L),
                     list(segment = c("interne", "nd"), montant = c(1229.5539309318906, 3046.4321195551684), nombre = c(0L, 0L)),
                     list(segment = c("interne", "nd"), montant = c(447115.4042323016783, 3046.4321195551684), nombre = c(5L, 0L))))
verifier_egal("D4 (ii) : refus manquant_obligatoire de portée ligne sur contrats.date_debut_gestion",
              as.list(r_dna$donnees$refus_tables[c("table", "colonne", "motif", "portee")]),
              list(table = "contrats", colonne = "date_debut_gestion", motif = "manquant_obligatoire", portee = "ligne"))
# C89-7 : collège à espace insécable (G7, M830, #232, m19.R) : GSC2 de collège « cadres » U+00A0
# « B » ; segment restitué tel quel, trié par octets
b_nb <- gsc2("cadres\u00a0B")
r_nb <- calc89(b_nb, "college")
# segments dans l'ordre des cellules (P2 : ensemble ; P3 : CTC1, puis ensemble ; tardifs : libellé nd, #259)
s_nb <- unique(r_nb$provisions$segment[r_nb$provisions$segmentation == "s"])
verifier_egal("C89-7 : collège à espace insécable : admis (0 refus), total ensemble 450 161,83635185681 inchangé, segment de CTC1 égal aux octets lus joints (63 61 64 72 65 73 c2 a0 42 ; « ; » ; ensemble)",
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
# postes de B2 seuls (le poste combiné des tardifs, #259, n'a pas de sortie de famille ici)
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
# sinistres déclarés et totaux : valeurs du § 7.8.4 augmentées de l'effet de #447 sur DOR5B (non instruit,
# famille connue : capital 78 000 -> 82 500 ; spécification de B6r, § 2 et § 6)
ATTENDU_784 <- list(
  c(P1, "ensemble", "ensemble", 341949.8503013698, 374204.3536000000, 342624.3815129232, 374942.5101331287),
  c(P1, "nature_contrat", "collectif_obligatoire", 341949.8503013698, 374204.3536000000, 342624.3815129232, 374942.5101331287),
  c(P2, "ensemble", "ensemble", 103936.0000000000, 101506.6739726027, 127666.8365965362, 127667.0328043410),
  c(P2, "nature_contrat", "collectif_obligatoire", 103936.0000000000, 101506.6739726027, 127666.8365965362, 127667.0328043410),
  c(P3, "ensemble", "ensemble", 4275.9860504871, 8038.5636343610, 4373.4310207322, 8132.1975478346),
  c(P3, "nature_contrat", "individuel", 3710.6709819939, 7476.3718535391, 3808.1159522391, 7570.0057670127),
  c(P3, "nature_contrat", "collectif_obligatoire", 565.3150684932, 562.1917808219, 565.3150684932, 562.1917808219),
  c("total", "ensemble", "ensemble", 450161.8363518568, 483749.5912069638, 474664.6491301916, 510741.7404853045),
  c("total", "nature_contrat", "individuel", 3710.6709819939, 7476.3718535391, 3808.1159522391, 7570.0057670127),
  c("total", "nature_contrat", "collectif_obligatoire", 446451.1653698629, 476273.2193534247, 470856.5331779525,
    503171.7347182917))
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
verifier("(4.1) (b) CTC1 exclu pour risque_en_cours : P3 = 3 710,6710 (sans CTC1) ; P1 341 949,8503013698 et P2 103 936 inchangés",
         egal_mixte(c(cel_x(r_b, P3)$montant, cel_x(r_b, P1)$montant, cel_x(r_b, P2)$montant),
                    c(3710.6709819939, 341949.8503013698, 103936)))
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
verifier("(4.1) (f2) D02a sur date_debut_gestion de CTI1, exclu pour risque_en_cours : P3 = 1 229,553930931891, total 447 115,404232301678, aucune cellule de P3 au segment CTI1 ; exclu pour engagement : P3 4 275,986050487058, total 450 161,8363518568",
         egal_mixte(c(cel_x(r_dg, P3)$montant, cel_x(r_dg, "total")$montant, cel_x(r_dg_e, P3)$montant,
                      cel_x(r_dg_e, "total")$montant),
                    c(1229.553930931891, 447115.404232301678, 4275.986050487058, 450161.8363518568)) &&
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
verifier("C84-3 (#84) : sous (f2), exclusion pour risque_en_cours, les seize cellules des provisions hors tardifs (#259) sont inchangées (P1 341 949,85030136978, P2 103 935,99999999999, P3 1 229,5539309318906, total 447 115,40423230168 ; segments ct et nc)",
         local({
           p <- hors_tardifs(r_dg$provisions)
           att <- data.frame(
             poste = rep(c(P2, P3, P1, "total"), c(3L, 5L, 3L, 5L)),
             segment = c("CTC1", "ensemble", "collectif_obligatoire", "CTC1", "CTI3", "ensemble", "collectif_obligatoire",
                         "individuel", "CTC1", "ensemble", "collectif_obligatoire", "CTC1", "CTI3", "ensemble",
                         "collectif_obligatoire", "individuel"),
             montant = c(rep(103935.99999999998545, 3L), 565.31506849315065, 664.23886243873983, 1229.55393093189059,
                         565.31506849315065, 664.23886243873983, rep(341949.85030136977909, 3L), 446451.16536986291064,
                         664.23886243873983, 447115.40423230167832, 446451.16536986291064, 664.23886243873983),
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
                    c(341949.8503013698, 103936, 4275.9860504871, 450161.8363518568)))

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
b_cf2 <- base  # debut_periode de COC1 manquante, mouvement au 2025-08-20
b_cf2$cotisations$debut_periode[b_cf2$cotisations$id_cotisation == "COC1"] <- as.Date(NA)
b_cf2$cotisations$date_mouvement[b_cf2$cotisations$id_cotisation == "COC1"] <- D("2025-08-20")
b_k <- base    # témoin de Kleene : debut_periode de COC2 manquante, fin 2025-06-30 au plus A
b_k$cotisations$debut_periode[b_k$cotisations$id_cotisation == "COC2"] <- as.Date(NA)
for (nom_s in names(segs_45)) {
  sg <- segs_45[[nom_s]]
  et <- paste0(" (", nom_s, " segmentation)")
  r_45a <- calculer_provisions(b_cf, plan_45(sg, ex = excl_x("D03f", "risque_en_cours")), tid)
  verifier(paste0("(4.5) (a) b_cf, D03f exclure : P3 3 710,670981993908, total 449 596,521283363678 ; exclusions D03f risque_en_cours exclure, 1 ligne", et),
           egal_mixte(c(cel_x(r_45a, P3)$montant, cel_x(r_45a, "total")$montant), c(3710.670981993908, 449596.521283363678)) &&
             identical(r_45a$donnees$exclusions$nombre_lignes[r_45a$donnees$exclusions$motif == "D03f" &
                                                                r_45a$donnees$exclusions$action == "exclure"], 1L))
  r_45b <- motif_de(r_45b_r <- calculer_provisions(b_cf, plan_45(sg, ex = excl_x("D03f", "aucune")), tid))
  q_b <- r_45b_r$provisions
  verifier_egal(paste0("(4.5) (b) b_cf, D03f conserver : P3 arrêté (parametre_non_determine, CTC1), total arrêté ; P1 et P2 inchangés ; P3 arrêté dans chaque segment restitué", et),
                list(r_45b, unique(q_b$motif_arret[q_b$poste == P3]), unique(q_b$statut_calcul[q_b$poste == P3]),
                     unique(q_b$motif_arret[q_b$poste == "total"]), id_arret(r_45b_r),
                     egal_mixte(c(cel_x(r_45b_r, P1)$montant, cel_x(r_45b_r, P2)$montant), c(341949.850301369779, 103936))),
                list("aucun", "parametre_non_determine", "arrete", "poste_arrete:provision_mathematique_temporaire_deces", "CTC1",
                     TRUE))
  r_45c <- calculer_provisions(b_cf, plan_45(sg, h = hyp_x("D03f")), tid)
  verifier(paste0("(4.5) (c) b_cf, D03f H (période 2025-07-01 au 2026-06-30) : P3 4 275,986050487058, total 450 161,836351856809, P3 jugement_expert ; hypotheses_defaut D03f, 1 ligne par référentiel", et),
           egal_mixte(c(cel_x(r_45c, P3)$montant, cel_x(r_45c, "total")$montant), c(4275.986050487058, 450161.836351856809)) &&
             identical(cel_x(r_45c, P3)$statut_resultat, "jugement_expert") &&
             identical(r_45c$donnees$hypotheses_defaut$nombre[r_45c$donnees$hypotheses_defaut$motif == "D03f"], c(1L, 1L)))
  r_45d_x <- calculer_provisions(b_cf2, plan_45(sg, ex = excl_x("D03f", "risque_en_cours")), tid)
  r_45d <- calculer_provisions(b_cf2, plan_45(sg, h = hyp_x("D03f")), tid)
  verifier(paste0("(4.5) (d) b_cf2 : D03f exclure : P3 3 710,670981993908 ; D03f H (période 2025-08-01 au 2026-07-31, fin_periode présente non lue) : P3 4 372,8079682953, total 450 258,6582696651, CTC1 662,1369863014", et),
           egal_mixte(c(cel_x(r_45d_x, P3)$montant, cel_x(r_45d, P3)$montant, cel_x(r_45d, "total")$montant),
                      c(3710.670981993908, 4372.8079682953, 450258.6582696651)) &&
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
verifier_egal("(4.5) (h) C90-1 : D02a sous H (R9, SIR4) : P2 arrêté (parametre_non_determine, DOR4), total arrêté ; P1 égal à sa valeur sous conserver ; hypotheses_defaut D02a, 1 ligne par référentiel",
              list(cel_x(r_h90, P2)$montant, unique(r_h90$provisions$motif_arret[r_h90$provisions$poste == P2]), id_arret_poste(r_h90, P2),
                   unique(r_h90$provisions$statut_calcul[r_h90$provisions$poste == "total"]),
                   cel_x(r_h90, P1)$montant == cel_x(calculer_provisions(b_h90, p_c90, tid), P1)$montant,
                   r_h90$donnees$hypotheses_defaut$nombre[r_h90$donnees$hypotheses_defaut$motif == "D02a"]),
              list(NA_real_, "parametre_non_determine", "DOR4", "arrete", TRUE, c(1L, 1L)))

verifier_resultats("calculer_provisions_population.R", environment())
