# Voie 2 de la spécification de B6 (§ 9.4) : prototype de l'adaptateur sur les fonctions du package (2768828),
# à partir de la base construite seule (aucune donnée recopiée).
source("tests/contre_verification/b6/env.R"); source("tests/contre_verification/b6/base.R")
A <- D("2025-12-31"); an_ <- as.numeric(A)
conv <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme", fractionnement = "echeances_exactes",
             decompte_jours = "exact_exact", limite_age = list(regle = "atteinte", age = "revolu"))
h <- function(m, r, v) list(motif = m, referentiel = r, poste = "tous", valeur = v)
decl <- list(hypotheses = unlist(lapply(c("comptes_sociaux", "solvabilite_2"), function(r) list(h("D03a", r, "regle"), h("D03h", r, "0"), h("D07c", r, "regle"),
  h("D14", r, "signalement"))), recursive = FALSE), seuils = list(d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
  d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110), d07b_mois = 6L))
decl$hypotheses <- lapply(decl$hypotheses, function(x) x)
decl$hypotheses <- do.call(rbind, lapply(decl$hypotheses, as.data.frame, stringsAsFactors = FALSE))
base <- b6_base_construite_double_effet_01()
vue <- ns$vue_a_date(base, A, decl, conv[c("age", "limite_age")])
vv <- function(t, c1) ns$valeurs_vue(vue, t, c1)
qx <- ifelse(18:110 >= 110, 1, ifelse(18:110 >= 100, 0.40, ifelse(18:110 >= 90, 0.20, ifelse(18:110 >= 80, 0.08, ifelse(18:110 >= 70, 0.03,
  ifelse(18:110 >= 60, 0.012, ifelse(18:110 >= 50, 0.006, ifelse(18:110 >= 40, 0.0025, 0.001))))))))
table_conjoint <- ns$construire_table(data.frame(age = 18:111, lx = cumprod(c(100000, 1 - qx))), "lx_age", "mortalite_conjoint_fictive_b6", "fictive",
                                      "table fictive, sans source (tests B6)")
legal <- c(`2021` = 0.01, `2022` = 0.01, `2023` = 0.0167, `2024` = 0.03, `2025` = 0.03)
loi <- list(age = 0:17, probabilite = rep(1 / 18, 18)); ecart <- -4L
suivi <- function() { # rang 3
  code <- vv("garanties_souscrites", "code_garantie")[match(vv("dossiers", "id_garantie_souscrite"), vv("garanties_souscrites", "id_garantie_souscrite"))]
  k <- which(code == "double_effet"); ev <- base$evenements
  do.call(rbind, lapply(k, function(i) {
    d <- base$dossiers$id_dossier[i]; s <- base$dossiers$id_sinistre[i]; js <- match(s, base$sinistres$id_sinistre)
    S <- base$sinistres$date_survenance[js]; e <- ev[ev$id_dossier %in% d & ev$date_effet <= A, ]
    e <- e[order(e$date_effet, match(e$type_evenement, ns$dictionnaire()$types_evenements$type_evenement)), ]
    st <- "ouvert"; m <- NA; t2 <- as.Date(NA)
    for (z in seq_len(nrow(e))) switch(e$type_evenement[z], second_deces = { t2 <- e$date_effet[z]; if (st != "clos") st <- "capital_du" },
      fixation_capital = { m <- e$montant[z]; if (st != "clos") st <- "capital_du" }, cloture_dossier = st <- "clos",
      reouverture_dossier = if (st == "clos") st <- if (is.na(m) && is.na(t2)) "ouvert" else "capital_du", NULL)
    fx <- e$date_effet[e$type_evenement == "fixation_capital"]
    info <- c(S, base$sinistres$date_instruction[js], e$date_effet[e$type_evenement == "mise_a_jour"]); info <- info[!is.na(info) & info <= A]
    D1 <- max(info); if (st == "capital_du" && is.na(t2)) t2 <- max(info[info <= min(fx)])
    data.frame(id = d, sin = s, gs = base$dossiers$id_garantie_souscrite[i], S = S, etat = st, montant = m, t2 = t2, D = D1, stringsAsFactors = FALSE)
  }))
}
u <- suivi()
par_ <- function(gs, nom) ns$parametre_vue(vue, nom, gs, "engagement")$valeur
dossier <- function(r, p) {
  g <- match(r$gs, base$garanties_souscrites$id_garantie_souscrite); ct <- base$garanties_souscrites$id_contrat[g]
  gd <- attr(ns$garantie_en_vigueur_cles(vue, "deces", ct, "ensemble", r$S, versions = TRUE), "versions")[[1]]
  f <- base$famille[base$famille$id_sinistre %in% r$sin, ]; cj <- f[f$lien != "enfant", ]; en <- f[f$lien == "enfant", ]
  as_ <- base$sinistres$id_assure[match(r$sin, base$sinistres$id_sinistre)]
  # capital décès contractuel de la version deces : .voie_capital(), .assiette_affiliation(), majorations de la famille réelle (règle de .reconstituer_capital())
  vc <- ns$.voie_capital(vue, gd)
  C0 <- if (vc$voie == "forfait") vc$forfait$valeur else {
    ast <- ns$.assiette_affiliation(vue, as_, ct, "ensemble", as.numeric(r$S), "x")$assiette
    age <- ns$calculer_age(en$date_naissance, rep(r$S, nrow(en)), "revolu"); viv <- is.na(cj$date_deces) | cj$date_deces > r$S
    ast * vc$taux$valeur + ast * (vc$majoration_conjoint$valeur * viv + vc$majoration_enfant$valeur * sum(age < 26 | en$situation %in% c("a_naitre", "handicape"))) }
  K0 <- C0 * par_(r$gs, "taux_capital"); rc <- par_(r$gs, "taux_revalorisation")
  Rc <- function(t) { ys <- as.integer(format(r$S, "%Y")):2025; ns$facteur_revalorisation(rep(r$S, length(t)), t, stats::setNames(rep(rc, length(ys)), ys),
    "palier_1er_janvier", conv, A, rc, "x") }
  Rl <- function(a, b, fut = NULL) ns$facteur_revalorisation(a, b, legal, "simple", conv, A, fut, "revalorisation$capital_deces$taux_par_annee")
  # fins de charge
  ph <- base$garanties_souscrites$prolongation_handicap[g]; borne <- ns$.borne_age_enfant(en$date_naissance, r$S)
  ff <- lapply(seq_len(nrow(en)), function(i) {
    ef <- ns$etat_fin_charge(en$situation[i], ph); if (ef == "handicap") return(list(f = Inf, p = 1))
    lim <- par_(r$gs, "age_limite"); le <- par_(r$gs, "age_limite_etudes"); if (ef == "etudes" && !is.na(le)) lim <- le
    n <- en$date_naissance[i]; po <- 1
    if (is.na(n)) if (en$situation[i] %in% "a_naitre") n <- A + 1 else { la <- ns$.ages_enfant_d03a(loi, borne); n <- structure(ns$naissance_imputee_d03a(r$S, la$age), class = "Date"); po <- la$poids }
    list(f = as.numeric(ns$date_atteinte_age(n, ns$age_limite_effectif(lim, "atteinte"), "revolu")) - 1, p = po) })
  mode <- base$garanties_souscrites$versement_double_effet[g]
  nb <- function(v) { x <- vapply(ff, function(e) sum(e$p[e$f >= v]), 0); if (mode == "global") max(x) else sum(x) }
  if (r$etat == "capital_du" || (!is.na(r$t2))) return(list(K0 = K0, C0 = C0, Rc = Rc, Rl = Rl, nb = nb, ff = ff))
  n <- cj$date_naissance
  if (is.na(n)) n <- structure(ns$ajouter_mois(as.numeric(base$assures$date_naissance[match(as_, base$assures$id_assure)]), 12L * ecart), class = "Date")
  q <- pmin(1, p$kappa * as.vector(ns$probabilite(table_conjoint, age = 18:110, hors_axes = "refus"))); kb <- which(q == 1)[1]; q <- q[1:kb]
  grille <- as.numeric(ns$date_atteinte_age(rep(n, kb + 1), 18:(18 + kb), "revolu")) - 1
  fin <- min(max(unlist(lapply(ff, `[[`, "f"))), grille[kb + 1]); du <- par_(r$gs, "duree_garantie_mois"); lc <- par_(r$gs, "age_limite_conjoint")
  if (!is.na(du)) fin <- min(fin, ns$ajouter_mois(as.numeric(r$S), as.integer(du)))
  if (!is.na(lc)) fin <- min(fin, as.numeric(ns$date_atteinte_age(n, lc, "revolu")) - 1)
  coupes <- unlist(lapply(ff, `[[`, "f")); coupes <- coupes[is.finite(coupes)]
  pas <- function(o, f1) { if (f1 <= o) return(NULL); m <- ns$ajouter_mois(rep(o, 1500), 1:1500); b <- sort(unique(c(o, m[m < f1], coupes[coupes > o & coupes < f1], f1)))
    s <- ns$survie_conditionnelle(grille, as.numeric(r$D), b, q, conv); data.frame(u = b[-length(b)], v = b[-1], p = s[-length(s)] - s[-1], d = ns$date_capital_pas(b[-length(b)], b[-1], p$regle)) }
  val <- function(x, ty) { if (is.null(x)) return(0); d <- structure(x$d, class = "Date"); K <- K0 * Rc(d) * vapply(x$v, nb, 0) * (if (ty == "DE2") Rl(d, rep(A, length(d))) else 1)
    ch <- if (ty == "DE2") p$g2 else p$g1
    e <- data.frame(cle = r$id, date = rep(d, 2), etat = "conjoint_decede", type_flux = rep(c("capital_unique", "frais"), each = length(d)), flux = c(K, K * ch), probabilite = rep(x$p, 2), stringsAsFactors = FALSE)
    ti <- if (is.null(p$taux)) { z <- base$garanties_souscrites$taux_technique_tarif[g]; if (is.na(z)) 0 else z } else p$taux
    ns$valeur_actuelle_probable(e, if (ty == "DE2") list(type = "aucune") else list(type = "taux", taux = ti, origine = A), conv)$valeurs$valeur_actuelle }
  c(DE1 = val(pas(an_, fin), "DE1"), DE2 = val(pas(as.numeric(r$D), min(an_, fin)), "DE2"), f = fin)
}
p <- list(kappa = 1.5, regle = "milieu_pas", g1 = 0.02, g2 = 0.01, taux = NULL)
if (identical(Sys.getenv("V2_RUN"), "1")) {
  print(u)
  ou <- u[u$etat == "ouvert" & !(u$id %in% c("DE12", "DE13")), ]
  t0 <- Sys.time(); r <- t(vapply(seq_len(nrow(ou)), function(i) dossier(ou[i, ], p), c(DE1 = 0, DE2 = 0, f = 0))); rownames(r) <- ou$id
  x <- readRDS(file.path(Sys.getenv("B6_SORTIES", dirname(tempdir())), "b6_v1.rds"))$tab
  j <- match(sub("DE", "N", ou$id), rownames(x))
  print(data.frame(DE1 = sprintf("%.10f", r[, 1]), DE2 = sprintf("%.10f", r[, 2]), f = as.Date(r[, 3]), row.names = ou$id))
  rel <- function(a, b) abs(a - b) / pmax(1, abs(b))
  cat("ecart relatif max DE1, DE2 :", max(rel(r[, 1], x[j, 3])), max(rel(r[, 2], x[j, 4])), " temps", format(Sys.time() - t0), "\n")
  ud <- u[u$etat == "capital_du", ]; ud <- rbind(ud, transform(u[u$id == "DE13", ], etat = "capital_du", t2 = D("2025-08-11")))
  for (i in seq_len(nrow(ud))) { z <- dossier(ud[i, ], p); t2 <- ud$t2[i]; K <- if (is.na(ud$montant[i])) z$K0 * z$Rc(t2) * z$nb(as.numeric(t2)) else ud$montant[i]
    pr <- base$prestations[base$prestations$id_dossier == ud$id[i], ]; sol <- K * z$Rl(t2, A) - sum(pr$montant * if (nrow(pr)) z$Rl(pr$date_reglement, rep(A, nrow(pr))) else 0)
    cat(ud$id[i], format(t2), sprintf("%.10f %.10f\n", K, sol * 1.01)) }
}
