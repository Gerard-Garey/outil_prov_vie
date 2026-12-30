# Définitions communes aux parts des tests du module `calculer_provisions`,
# tests/unitaires/calculer_provisions_*.R (#372). Sourcé en tête de chaque part (source(..., local =
# TRUE)) ; le package est installé et chargé, le harnais est sourcé, `racine` est défini. Bases, plans
# et couples : tests/b2_bases.R et tests/references.R. Aucune vérification jouée au chargement.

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

# --- définitions de calculer_provisions_population.R -------------------------------
corps <- paste(deparse(body(calculer_provisions)), collapse = "\n")
# Sorties des familles du plan de C1, assemblées comme dans calculer_provisions() ; le
# « catalogue fictif » est une copie des postes du plan où la famille de P3 est changée, son
# unité gardée (la cellule rendue par la famille est inchangée).
cp85 <- canoniser_plan(p_c1)
cat85 <- catalogue_garanties()
pp85 <- ns$.postes_plan(cp85, cat85)
pp85 <- pp85[pp85$famille != "combinaison", , drop = FALSE]
rownames(pp85) <- NULL
rt85 <- ns$resoudre_tables(cp85$tables, tid, ns$.usages_exiges(pp85, cp85, cat85))
vue85 <- ns$vue_a_date(base, cp85$arrete, cp85$donnees, cp85$conventions)
sorties85 <- lapply(seq_len(nrow(pp85)), function(i) {
  if (pp85$famille[i] == "engagement") ns$calculer_engagement(vue85, cp85, rt85$tables, cat85, pp85$garantie[i], pp85$poste[i])
  else ns$calculer_risque_en_cours(vue85, cp85, rt85$tables, cat85, pp85$garantie[i], pp85$poste[i])
})
p3 <- "provision_mathematique_temporaire_deces"
P1 <- "sinistres_declares_non_regles"
P2 <- "capitaux_non_reclames"
P3 <- "provision_mathematique_temporaire_deces"
excl_x <- function(motifs, famille) {
  do.call(rbind, lapply(motifs, function(m) data.frame(motif = m, famille = ns$FAMILLES_CALCUL,
                                                       action = ifelse(ns$FAMILLES_CALCUL == famille, "exclure", "conserver"),
                                                       stringsAsFactors = FALSE)))
}
cel_x <- function(r, po, sg = "ensemble") {
  x <- r$provisions[r$provisions$poste == po & r$provisions$segment == sg, c("montant", "nombre_dossiers", "statut_resultat")]
  rownames(x) <- NULL
  x
}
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
b_un <- b_cf   # périodicité unique : règle H non applicable
b_un$garanties_souscrites$periodicite_cotisation[b_un$garanties_souscrites$id_garantie_souscrite == "GSC1"] <- "unique"
id_arret <- function(r) {
  pr <- r$fiche$parametres_retenus$postes
  ns$lire_liste(charToRaw(pr$parametres[pr$poste == P3]))$identifiant_arret
}
p_alt <- b2_plan_reference("alternatives", A1, tb)
id_arret_poste <- function(r, po) {
  pr <- r$fiche$parametres_retenus$postes
  ns$lire_liste(charToRaw(pr$parametres[pr$poste == po]))$identifiant_arret
}

# --- définitions de calculer_provisions_periodes.R -------------------------------
b_ge <- base   # GSC1 : effet postérieur à l'arrêté, invisible à A ; ses dossiers restent dans la vue (exception de la règle 1)
b_ge$garanties_souscrites$date_effet[1L] <- D("2026-03-01")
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
r_83c <- calculer_provisions(b_ge, plan_d10b(d10b("conserver", "conserver", "conserver", "conserver")), tid)
b_ct <- base
b_ct$contrats$date_effet[b_ct$contrats$id_contrat == "CTC1"] <- D("2026-03-01")
d11a <- function(...) stats::setNames(list(...), rep("D11a", length(list(...))))

# --- Propriétés universelles sur les résultats d'une part ------------------------------------
# C175-6 (#175) et C190-7 (#190, M844) portent sur tous les résultats de calculer_provisions() des
# tests du module ; les parts tournant dans des processus distincts (#372), chacune les vérifie sur
# les siens : verifier_resultats(), sa dernière ligne. Les conditions existentielles restent dans
# calculer_provisions_arrets.R.
# Objets resultat_provie de l'environnement `env` d'une part (ceux des aides compris), à toute
# profondeur des listes simples (trois niveaux) ; les listes de résultats déjà collectés par les
# vérifications d'arrets sont écartées.
resultats_de <- function(env) {
  resultats <- list()
  parcourir <- function(x, prof) {
    if (inherits(x, "resultat_provie")) resultats[[length(resultats) + 1L]] <<- x
    else if (is.list(x) && is.null(oldClass(x)) && prof < 3L) for (y in x) parcourir(y, prof + 1L)
  }
  for (n in setdiff(ls(env), c("resultats_175", "resultats_190"))) parcourir(get(n, envir = env), 0L)
  resultats
}
verifier_resultats <- function(part, env) {
  resultats <- resultats_de(env)
  inclus <- vapply(resultats, function(r) {
    rt <- r$donnees$refus_tables
    pv <- r$provisions[r$provisions$segmentation == "ensemble", ]
    arretes <- paste(pv$garantie, pv$poste, sep = "/")[pv$statut_calcul == "arrete"]
    all(unlist(strsplit(rt$postes_arretes[!is.na(rt$postes_arretes)], ";", fixed = TRUE)) %in% arretes)
  }, NA)
  non_fini <- vapply(resultats, function(r) any(r$provisions$statut_calcul == "calcule" & !is.finite(r$provisions$montant)), NA)
  verifier(sprintf("#175 C175-6 (%s) : postes_arretes inclus dans les postes arrêtés, sur tous les résultats de la part", part),
           length(resultats) > 0L && all(inclus))
  verifier(sprintf("C190-7 (M844, %s) : aucune cellule calcule de montant non fini, sur tous les résultats de la part", part),
           length(resultats) > 0L && !any(non_fini))
  informer(sprintf("%s : %d résultats de calculer_provisions() parcourus (C175-6, C190-7)", part, length(resultats)))
}
