# Tests du module `triangle` (R/triangle.R) : reconstitution des triangles de nombres
# (spécification de B3, docs/specifications/b3-famille-triangle-v1.md, partie A ; #246,
# critères d'acceptation 1 à 6 ; le critère 7 est la batterie de reproductibilité et la
# concordance). Exécuté par tests/test_unitaires.R : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Couples de référence : tests/references.R ; base
# construite : tests/b2_bases.R.
# Valeurs en dur : § A.4, § A.8 et § A.12 de la spécification (mesures de la consultation 0b-1),
# comparées par identical() (verifier_egal(), tolérance nulle : des entiers).
# Partie B (Chain Ladder, écart-type de Mack et diagnostics ; #247, critères 1 à 5) : valeurs en
# dur de tests/contre_verification/b3_chainladder.R (hors CI, `ChainLadder`) et du § B.10 de la
# spécification (implémentation indépendante de la consultation 0b-2), comparées à 1e-10 mixte.

source(file.path(racine, "tests", "references.R"))
ns <- asNamespace("provie")
reconstituer <- function(vue, periode, maille = "ensemble") {
  ns$reconstituer_triangles(vue, "deces", "nombres", periode, maille)
}
PERIODES <- c("an", "trimestre", "mois")
ENSEMBLE <- "deces/ensemble/ensemble/nombres"
vue_entrees <- function(e) {
  cp <- canoniser_plan(e$plan)
  ns$vue_a_date(e$base, cp$arrete, cp$donnees, cp$conventions)
}
# dernière diagonale (lignes dans l'ordre des survenances)
diagonale <- function(m) {
  n <- nrow(m)
  m[cbind(seq_len(n), rev(seq_len(n)))]
}
ligne <- function(m, s) {
  x <- m[s, ]
  unname(x[!is.na(x)])
}
# matrice cumulée attendue d'un triangle annuel donné par ses lignes non nulles
cumule_attendu <- function(libelles, lignes) {
  n <- length(libelles)
  m <- matrix(0L, n, n, dimnames = list(survenance = libelles, developpement = as.character(seq_len(n) - 1L)))
  for (s in names(lignes)) m[s, seq_along(lignes[[s]])] <- as.integer(lignes[[s]])
  m[outer(seq_len(n) - 1L, seq_len(n) - 1L, `+`) > n - 1L] <- NA_integer_
  m
}

# --- Vues des dix couples (une vue par couple) ----------------------------------------------

# (les dix couples du capital décès, COUPLES_DECES ; les couples des rentes, #281, n'y entrent pas)
vues <- lapply(match(COUPLES_DECES, COUPLES_REFERENCE$couple), function(i) vue_entrees(entrees_couple(i)))
names(vues) <- COUPLES_DECES
res <- lapply(vues, function(v) stats::setNames(lapply(PERIODES, function(p) reconstituer(v, p)), PERIODES))
tri <- function(couple, periode) res[[couple]][[periode]]$triangles[[ENSEMBLE]]

section("triangle : critère 1, triangles des dix couples (spécification, § A.12.1 et § A.12.2)")

verifier_egal("dix couples, trois périodes : aucun motif, un seul triangle (ensemble), statut reconstitue, hors fenêtre 0",
              unlist(lapply(res, function(r) lapply(r, function(x) list(nrow(x$motifs), names(x$triangles),
                                                                         x$triangles[[1L]]$statut,
                                                                         x$triangles[[1L]]$hors_fenetre$nombre))),
                     use.names = FALSE),
              unlist(rep(list(list(0L, ENSEMBLE, "reconstitue", 0L)), 30L)))
verifier_egal("dimensions an / trimestre / mois (§ A.12.1) : J1, J3 8/32/96 ; J2, J4 7/28/84 ; C1, C3 9/36/108 ; C2, C4 9/33/97 ; V1 10/40/120 ; V2 9/36/108",
              t(vapply(COUPLES_DECES, function(c1) vapply(PERIODES, function(p) nrow(tri(c1, p)$cumule), 1L),
                       integer(3L))),
              matrix(c(8L, 32L, 96L, 7L, 28L, 84L, 8L, 32L, 96L, 7L, 28L, 84L, 9L, 36L, 108L, 9L, 33L, 97L, 9L, 36L, 108L,
                       9L, 33L, 97L, 10L, 40L, 120L, 9L, 36L, 108L), ncol = 3L, byrow = TRUE,
                     dimnames = list(COUPLES_DECES, PERIODES)))
j1 <- cumule_attendu(as.character(2018:2025), list(`2020` = c(0, 2, 2, 2, 2, 2), `2021` = c(1, 1, 1, 1, 1),
                                                    `2024` = c(1, 1)))
j2 <- cumule_attendu(as.character(2018:2024), list(`2020` = c(0, 2, 2, 2, 2), `2021` = c(1, 1, 1, 1), `2024` = 1))
verifier_egal("J1 et J3 (2025-12-31) : triangle annuel cumulé de la spécification (8 x 8 ; lignes 2020, 2021, 2024)",
              list(tri("J1", "an")$cumule, tri("J3", "an")$cumule), list(j1, j1))
verifier_egal("J2 et J4 (2024-12-31) : troncature à 2024 (7 x 7) ; dernière diagonale 0 0 2 1 0 0 1, somme 4",
              list(tri("J2", "an")$cumule, tri("J4", "an")$cumule, diagonale(tri("J2", "an")$cumule)),
              list(j2, j2, c(0L, 0L, 2L, 1L, 0L, 0L, 1L)))
c_an <- cumule_attendu(as.character(2017:2025), list(`2024` = c(5, 5)))
verifier_egal("C1 à C4 : lignes nulles sauf 2024 = 5 5 (9 x 9) ; dernière diagonale 0 0 0 0 0 0 0 5 0",
              c(lapply(c("C1", "C2", "C3", "C4"), function(c1) tri(c1, "an")$cumule), list(diagonale(tri("C1", "an")$cumule))),
              c(rep(list(c_an), 4L), list(c(0L, 0L, 0L, 0L, 0L, 0L, 0L, 5L, 0L))))
v1 <- cumule_attendu(as.character(2016:2025),
                     list(`2017` = rep(1, 9), `2018` = rep(1, 8), `2019` = c(3, rep(4, 6)), `2020` = rep(3, 6),
                          `2021` = rep(5, 5), `2022` = c(2, 3, 3, 3), `2023` = c(3, 3, 3), `2024` = c(5, 5), `2025` = 5))
v2 <- cumule_attendu(as.character(2016:2024),
                     list(`2017` = rep(1, 8), `2018` = rep(1, 7), `2019` = c(3, rep(4, 5)), `2020` = rep(3, 5),
                          `2021` = rep(5, 4), `2022` = c(2, 3, 3), `2023` = c(3, 3), `2024` = 5))
verifier_egal("V1 (2025-12-31) : triangle annuel de la spécification ; dernière diagonale 0 1 1 4 3 5 3 3 5 5, somme 30",
              list(tri("V1", "an")$cumule, diagonale(tri("V1", "an")$cumule)), list(v1, c(0L, 1L, 1L, 4L, 3L, 5L, 3L, 3L, 5L, 5L)))
verifier_egal("V2 (2024-12-31) : troncature à 2024 (9 x 9) ; dernière diagonale 0 1 1 4 3 5 3 3 5, somme 25",
              list(tri("V2", "an")$cumule, diagonale(tri("V2", "an")$cumule)), list(v2, c(0L, 1L, 1L, 4L, 3L, 5L, 3L, 3L, 5L)))
verifier_egal("fin de période (§ A.3) : FALSE pour C2 et C4 aux trois périodes, TRUE pour les huit autres couples",
              vapply(COUPLES_DECES, function(c1) all(vapply(PERIODES, function(p) tri(c1, p)$arrete_fin_de_periode, NA)), NA),
              stats::setNames(!(COUPLES_DECES %in% c("C2", "C4")), COUPLES_DECES))
verifier_egal("objet : classe triangle_reconstitue ; arrete (Date) ; facteurs_individuels et diagnostics NULL ; pas de methodes ; développement 0 .. n - 1 ; matrices integer",
              {
                t1 <- tri("C2", "trimestre")
                list(class(t1), t1$arrete, c("facteurs_individuels", "diagnostics") %in% names(t1),
                     is.null(t1$facteurs_individuels), is.null(t1$diagnostics), "methodes" %in% names(t1),
                     t1$developpement, typeof(t1$cumule), typeof(t1$increments), t1$survenance[c(1L, 33L)],
                     names(dimnames(t1$cumule)))
              },
              list("triangle_reconstitue", D("2025-01-01"), c(TRUE, TRUE), TRUE, TRUE, FALSE, 0:32, "integer", "integer",
                   c("2017-T1", "2025-T1"), c("survenance", "developpement")))

# placement par unité (§ A.12.2) : « survenance / développement »
placement <- function(couple, periode) {
  u <- tri(couple, periode)$unites
  stats::setNames(paste(u$survenance, u$developpement, sep = " / "), u$id_dossier)
}
verifier_egal("J (v1-modeste-04 et -07, quatre couples) : placement des quatre dossiers aux trois périodes (§ A.12.2)",
              lapply(c("J1", "J2", "J3", "J4"), function(c1) lapply(PERIODES, function(p) placement(c1, p))),
              rep(list(list(c(DO0060 = "2020 / 1", DO0061 = "2024 / 0", DO0064 = "2020 / 1", DO0065 = "2021 / 0"),
                            c(DO0060 = "2020-T4 / 2", DO0061 = "2024-T2 / 1", DO0064 = "2020-T4 / 2", DO0065 = "2021-T2 / 0"),
                            c(DO0060 = "2020-10 / 6", DO0061 = "2024-06 / 1", DO0064 = "2020-12 / 4", DO0065 = "2021-05 / 0"))), 4L))
dos_c <- c("DOR1", "DOR3", "DOR4", "DOR5A", "DOR5B")
verifier_egal("C1 à C4 : DOR1, DOR3, DOR4, DOR5A, DOR5B en 2024 / 0, 2024-T3 / 0, 2024-07 / 2",
              lapply(c("C1", "C2", "C3", "C4"), function(c1) lapply(PERIODES, function(p) placement(c1, p))),
              rep(list(list(stats::setNames(rep("2024 / 0", 5L), dos_c), stats::setNames(rep("2024-T3 / 0", 5L), dos_c),
                            stats::setNames(rep("2024-07 / 2", 5L), dos_c))), 4L))
pl_v1 <- data.frame(
  id = c("DO0189", "DO0190", "DO0191", "DO0192", "DO0193", "DO0194", "DO0195", "DO0196", "DO0197", "DO0198",
         "DO0199", "DO0200", "DO0201", "DO0202", "DO0204", "DO0205", "DO0206", "DO0207", "DO0208", "DO0209",
         "DO0210", "DO0211", "DO0212", "DO0213", "DO0214", "DO0215", "DO0216", "DO0217", "DO0218", "DO0219"),
  trimestre = c("2025-T1 / 2", "2023-T4 / 0", "2019-T3 / 1", "2021-T1 / 1", "2020-T3 / 0", "2018-T2 / 0", "2021-T3 / 0",
                "2022-T3 / 0", "2020-T2 / 0", "2021-T1 / 0", "2023-T1 / 0", "2019-T4 / 0", "2020-T4 / 0", "2024-T1 / 0",
                "2022-T1 / 1", "2022-T4 / 1", "2025-T1 / 1", "2024-T2 / 1", "2024-T3 / 1", "2017-T1 / 0", "2024-T4 / 0",
                "2024-T4 / 0", "2019-T4 / 1", "2025-T3 / 1", "2021-T1 / 2", "2019-T3 / 0", "2025-T4 / 0", "2025-T3 / 0",
                "2021-T4 / 0", "2023-T3 / 0"),
  mois = c("2025-02 / 6", "2023-11 / 1", "2019-07 / 3", "2021-03 / 1", "2020-07 / 1", "2018-04 / 2", "2021-08 / 0",
           "2022-08 / 0", "2020-05 / 1", "2021-01 / 0", "2023-02 / 1", "2019-12 / 0", "2020-12 / 0", "2024-02 / 1",
           "2022-02 / 2", "2022-12 / 2", "2025-03 / 2", "2024-06 / 1", "2024-09 / 1", "2017-01 / 1", "2024-12 / 0",
           "2024-12 / 0", "2019-12 / 1", "2025-09 / 1", "2021-03 / 4", "2019-07 / 0", "2025-10 / 1", "2025-07 / 1",
           "2021-11 / 1", "2023-08 / 1"),
  stringsAsFactors = FALSE)
pl_v1$an <- paste(substr(pl_v1$trimestre, 1L, 4L), ifelse(pl_v1$id %in% c("DO0205", "DO0212"), 1L, 0L), sep = " / ")
hors_v2 <- c("DO0189", "DO0206", "DO0213", "DO0216", "DO0217")
verifier_egal("V1 (30 dossiers) et V2 (les mêmes moins DO0189, DO0206, DO0213, DO0216, DO0217) : placement aux trois périodes (§ A.12.2 ; en annuel, DO0205 et DO0212 en développement 1, les autres en 0)",
              list(lapply(PERIODES, function(p) placement("V1", p)), lapply(PERIODES, function(p) placement("V2", p))),
              list(lapply(PERIODES, function(p) stats::setNames(pl_v1[[p]], pl_v1$id)),
                   lapply(PERIODES, function(p) stats::setNames(pl_v1[[p]], pl_v1$id)[!(pl_v1$id %in% hors_v2)])))

section("triangle : critère 2, cas construit K (départage des axes, arrêté hors fin de période, D02b ; § A.12.3)")

# K : base construite augmentée de cinq assurés, affiliations, sinistres et dossiers (copies de
# ASR1, AFR1, SIR1, DOR1), dates du tableau du § A.12.3 ; déclarations du plan de C1 plus
# l'hypothèse H de D02b (regle, poste tous, deux référentiels)
base_k <- function() {
  b <- b2_base_construite_deces_02()
  k <- paste0("K", 1:5)
  copier <- function(t, ref, cle, ids) {
    x <- b[[t]][rep(which(b[[t]][[cle]] == ref), 5L), , drop = FALSE]
    x[[cle]] <- ids
    x
  }
  as_k <- copier("assures", "ASR1", "id_assure", paste0("AS", k))
  af_k <- copier("affiliations", "AFR1", "id_affiliation", paste0("AF", k))
  af_k$id_assure <- paste0("AS", k)
  si_k <- copier("sinistres", "SIR1", "id_sinistre", paste0("SI", k))
  si_k$id_assure <- paste0("AS", k)
  si_k$date_instruction <- as.Date(NA)
  si_k$date_survenance <- D(c("2023-12-20", "2024-07-01", "2024-07-01", "2023-11-10", "2023-12-01"))
  si_k$date_declaration <- D(c("2023-12-28", "2024-12-30", "2024-12-30", "2024-01-03", "2023-12-15"))
  si_k$date_saisie <- D(c("2024-01-03", "2024-12-31", "2025-01-02", "2023-12-28", "2024-01-05"))
  do_k <- copier("dossiers", "DOR1", "id_dossier", paste0("DO", k))
  do_k$id_sinistre <- paste0("SI", k)
  do_k$date_ouverture <- D(c("2024-01-04", "2025-01-01", "2025-01-02", "2023-12-29", "2023-12-20"))
  b$assures <- rbind(b$assures, as_k)
  b$affiliations <- rbind(b$affiliations, af_k)
  b$sinistres <- rbind(b$sinistres, si_k)
  b$dossiers <- rbind(b$dossiers, do_k)
  for (t in c("assures", "affiliations", "sinistres", "dossiers")) rownames(b[[t]]) <- NULL
  b
}
# sinistre et dossier supplémentaires (copies de la ligne `ref` de K et de son dossier)
ajouter_k <- function(b, k, ref, survenance = NULL, declaration, saisie, ouverture) {
  si <- b$sinistres[b$sinistres$id_sinistre == ref, , drop = FALSE]
  si$id_sinistre <- paste0("SI", k)
  if (!is.null(survenance)) si$date_survenance <- D(survenance)
  si$date_declaration <- D(declaration)
  si$date_saisie <- D(saisie)
  do <- b$dossiers[b$dossiers$id_sinistre == ref, , drop = FALSE]
  do$id_dossier <- paste0("DO", k)
  do$id_sinistre <- paste0("SI", k)
  do$date_ouverture <- D(ouverture)
  b$sinistres <- rbind(b$sinistres, si)
  b$dossiers <- rbind(b$dossiers, do)
  rownames(b$sinistres) <- rownames(b$dossiers) <- NULL
  b
}
plan_c1 <- b2_plan_reference("recommandees", D("2025-12-31"), b2_tables())
hyp_regle <- function(motif) {
  lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = "tous", valeur = "regle"))
}
decl_k <- function(hypotheses = list(), exclusions = list()) {
  d <- plan_c1$donnees
  d$hypotheses <- c(d$hypotheses, hyp_regle("D02b"), hypotheses)
  d$exclusions <- c(d$exclusions, exclusions)
  d
}
# exclusion déclarée du motif pour chaque famille : `action` pour triangle, `autres` ailleurs
excl <- function(motif, action, autres = "exclure") {
  lapply(ns$FAMILLES_CALCUL, function(f) list(motif = motif, famille = f, action = if (f == "triangle") action else autres))
}
vue_k <- function(base, arrete, decl = decl_k()) b2_vue(base, arrete, decl, plan_c1$conventions)
K <- base_k()
vk <- lapply(c(A1 = "2024-12-31", A2 = "2025-01-01", A3 = "2025-12-31"), function(a) vue_k(K, D(a)))
rk <- lapply(vk, function(v) stats::setNames(lapply(PERIODES, function(p) reconstituer(v, p)), PERIODES))
tk <- function(a, p) rk[[a]][[p]]$triangles[[ENSEMBLE]]

verifier_egal("K à 2025-12-31 : hypothèse D02b, 2 lignes par référentiel ; aucun refus, aucune exclusion ; aucun motif",
              list(vk$A3$bilan$hypotheses_defaut$motif, vk$A3$bilan$hypotheses_defaut$nombre, nrow(vk$A3$bilan$refus_tables),
                   nrow(vk$A3$bilan$exclusions), unlist(lapply(rk, function(r) lapply(r, function(x) nrow(x$motifs))), use.names = FALSE)),
              list(c("D02b", "D02b"), c(2L, 2L), 0L, 0L, rep(0L, 9L)))
verifier_egal("K, triangle annuel (axe max3) : lignes 2023, 2024, 2025, unités et fin de période aux trois arrêtés (2024-12-31 : 0 3 | 5, 8 ; 2025-01-01 : 0 3 3 | 5 6 | 0, 9, DOK2 visible, DOK3 non ; 2025-12-31 : 0 3 3 | 5 7 | 0, 10)",
              lapply(names(vk), function(a) {
                t1 <- tk(a, "an")
                s <- intersect(c("2023", "2024", "2025"), t1$survenance)
                list(lapply(s, function(x) ligne(t1$cumule, x)), nrow(t1$unites), c("DOK2", "DOK3") %in% t1$unites$id_dossier,
                     vapply(PERIODES, function(p) tk(a, p)$arrete_fin_de_periode, NA))
              }),
              list(list(list(c(0L, 3L), 5L), 8L, c(FALSE, FALSE), c(an = TRUE, trimestre = TRUE, mois = TRUE)),
                   list(list(c(0L, 3L, 3L), c(5L, 6L), 0L), 9L, c(TRUE, FALSE), c(an = FALSE, trimestre = FALSE, mois = FALSE)),
                   list(list(c(0L, 3L, 3L), c(5L, 7L), 0L), 10L, c(TRUE, TRUE), c(an = TRUE, trimestre = TRUE, mois = TRUE))))
verifier_egal("K : dimensions 8 / 32 / 96 à 2024-12-31 ; 9 / 33 / 97 à 2025-01-01 ; 9 / 36 / 108 à 2025-12-31 ; lignes 2017 à 2022 nulles",
              list(lapply(names(vk), function(a) vapply(PERIODES, function(p) nrow(tk(a, p)$cumule), 1L, USE.NAMES = FALSE)),
                   all(tk("A3", "an")$cumule[as.character(2017:2022), ] %in% c(0L, NA))),
              list(list(c(8L, 32L, 96L), c(9L, 33L, 97L), c(9L, 36L, 108L)), TRUE))
dos_k <- c("DOK1", "DOK2", "DOK3", "DOK4", "DOK5", dos_c)
verifier_egal("K à 2025-12-31 : placement sous max3 (DOK1 2023-T4 / 1, 2023-12 / 1 ; DOK2, DOK3 2024-T3 / 2, 2024-07 / 6 ; DOK4 2023-T4 / 1, 2023-11 / 2 ; DOK5 2023-T4 / 1, 2023-12 / 1 ; DOR* 2024-T3 / 0, 2024-07 / 2) : départage de date_declaration (ligne 2023 : 2 3 3), de date_saisie (1 3 3) et de date_ouverture (2 3 3)",
              lapply(c("trimestre", "mois"), function(p) {
                u <- tk("A3", p)$unites
                stats::setNames(paste(u$survenance, u$developpement, sep = " / "), u$id_dossier)
              }),
              list(stats::setNames(c("2023-T4 / 1", "2024-T3 / 2", "2024-T3 / 2", "2023-T4 / 1", "2023-T4 / 1",
                                     rep("2024-T3 / 0", 5L)), dos_k),
                   stats::setNames(c("2023-12 / 1", "2024-07 / 6", "2024-07 / 6", "2023-11 / 2", "2023-12 / 1",
                                     rep("2024-07 / 2", 5L)), dos_k)))
# fenêtre d'historique (§ A.4) : K' = K avec debut_historique 2023-12-01, à 2025-12-31
K2 <- K
K2$extraction$debut_historique <- D("2023-12-01")
rk2 <- lapply(PERIODES, function(p) reconstituer(vue_k(K2, D("2025-12-31")), p)$triangles[[ENSEMBLE]])
verifier_egal("K' (debut_historique 2023-12-01) : première période, lignes, hors fenêtre et unités comptées (an : 2024, 2, 3, 7 ; trimestre : 2024-T1, 8, 3, 7 ; mois : 2023-12, 25, 1 (DOK4), 9)",
              lapply(rk2, function(t1) list(t1$survenance[1L], length(t1$survenance), t1$hors_fenetre, nrow(t1$unites))),
              list(list("2024", 2L, list(nombre = 3L, identifiants = "DOK1;DOK4;DOK5"), 7L),
                   list("2024-T1", 8L, list(nombre = 3L, identifiants = "DOK1;DOK4;DOK5"), 7L),
                   list("2023-12", 25L, list(nombre = 1L, identifiants = "DOK4"), 9L)))
K3 <- K
K3$extraction$debut_historique <- D("2025-06-02")
verifier_egal("fenêtre vide (§ A.4) : debut_historique 2025-06-02, arrêté 2025-12-31, période annuelle : motif fenetre_vide, toute la maille, aucun triangle ; en mensuel, la fenêtre commence en 2025-07",
              {
                v3 <- vue_k(K3, D("2025-12-31"))
                r3 <- reconstituer(v3, "an")
                list(r3$motifs$motif, r3$motifs$segment, length(r3$triangles), reconstituer(v3, "mois")$triangles[[1L]]$survenance[1L])
              },
              list("fenetre_vide", NA_character_, 0L, "2025-07"))

section("triangle : critère 3, invariants (§ A.11, I1 à I6)")

# triangles éprouvés : dix couples et K aux arrêtés 2023-12-31, 2024-12-31, 2025-01-01, 2025-12-31
vk$A0 <- vue_k(K, D("2023-12-31"))
rk$A0 <- stats::setNames(lapply(PERIODES, function(p) reconstituer(vk$A0, p)), PERIODES)
tous <- c(lapply(names(res), function(c1) res[[c1]]), lapply(c("A0", "A1", "A2", "A3"), function(a) rk[[a]]))
names(tous) <- c(names(res), paste0("K_", c("2023-12-31", "2024-12-31", "2025-01-01", "2025-12-31")))
invariants <- function(t1) {
  m <- t1$cumule
  n <- nrow(m)
  futur <- outer(seq_len(n) - 1L, seq_len(n) - 1L, `+`) > n - 1L
  inc <- m[, -1L, drop = FALSE] - m[, -n, drop = FALSE]
  c(I1 = identical(unname(is.na(m)), futur) && identical(unname(is.na(t1$increments)), futur),
    I2 = all(inc >= 0L, na.rm = TRUE),
    I3 = sum(diagonale(m)) == nrow(t1$unites),
    I4 = identical(m[, 1L], t1$increments[, 1L]) &&
      all(vapply(seq_len(n), function(i) sum(t1$unites$survenance == t1$survenance[i] & t1$unites$developpement == 0L) == m[i, 1L], NA)),
    increments = identical(t1$increments[!futur], (m - cbind(0L, m[, -n, drop = FALSE]))[!futur]))
}
verifier_egal("I1 (NA exactement sous la diagonale, cumulés et incréments), I2 (cumul non décroissant), I3 (dernière diagonale = nombre d'unités), I4 (période 0 = période de survenance), incréments = différences des cumulés : dix couples et K à quatre arrêtés, trois périodes",
              unlist(lapply(tous, function(r) lapply(r, function(x) invariants(x$triangles[[ENSEMBLE]])))),
              stats::setNames(rep(TRUE, 14L * 3L * 5L), names(unlist(lapply(tous, function(r) lapply(r, function(x) invariants(x$triangles[[ENSEMBLE]])))))))
# I5 : C_an(y, d) = somme sur les trimestres q de y (dans la fenêtre, au plus index_tri(A)) de
# C_tri(4y + q, min(4(y + d) + 3, index_tri(A)) - 4y - q)
index_tri <- function(lib) 4L * as.integer(substr(lib, 1L, 4L)) + as.integer(substr(lib, 7L, 7L)) - 1L
agrege <- function(r) {
  an <- r$an$triangles[[ENSEMBLE]]
  tr <- r$trimestre$triangles[[ENSEMBLE]]
  it <- index_tri(tr$survenance)
  ia <- max(it)
  n <- length(an$survenance)
  m <- matrix(NA_integer_, n, n, dimnames = dimnames(an$cumule))
  for (i in seq_len(n)) {
    y <- as.integer(an$survenance[i])
    for (d in seq_len(n - i + 1L) - 1L) {
      q <- 4L * y + 0:3
      q <- q[q <= ia]
      m[i, d + 1L] <- sum(vapply(q, function(x) tr$cumule[match(x, it), min(4L * (y + d) + 3L, ia) - x + 1L], 1L))
    }
  }
  identical(m, an$cumule)
}
verifier_egal("I5 : dernière diagonale annuelle (et tout le triangle annuel) égale à l'agrégation des trimestres : dix couples et K à quatre arrêtés",
              vapply(tous, agrege, NA), stats::setNames(rep(TRUE, 14L), names(tous)))
# I6 : emboîtement (§ A.2, (P3)) : le triangle à A' < A, réduit à ses diagonales complètes
# (toutes si A' est une fin de période, toutes sauf la dernière sinon), est la troncature du
# triangle à A aux mêmes diagonales
complet <- function(m, n, fin) {
  x <- m[seq_len(n), seq_len(n), drop = FALSE]
  x[outer(seq_len(n) - 1L, seq_len(n) - 1L, `+`) > n - 1L - !fin] <- NA_integer_
  x
}
emboite <- function(r, r2) {
  vapply(PERIODES, function(p) {
    t2 <- r2[[p]]$triangles[[ENSEMBLE]]
    n2 <- nrow(t2$cumule)
    identical(complet(r[[p]]$triangles[[ENSEMBLE]]$cumule, n2, t2$arrete_fin_de_periode),
              complet(t2$cumule, n2, t2$arrete_fin_de_periode))
  }, NA)
}
rk_k <- c(tous[c("K_2023-12-31", "K_2024-12-31", "K_2025-01-01")],
          list(`K_2025-06-30` = stats::setNames(lapply(PERIODES, function(p) reconstituer(vue_k(K, D("2025-06-30")), p)), PERIODES)))
paires <- list(c("J1", "J2"), c("J3", "J4"), c("C1", "C2"), c("C3", "C4"), c("V1", "V2"))
verifier_egal("I6 : emboîtement sur les cinq paires de bases et sur K (de 2025-12-31 vers 2023-12-31, 2024-12-31, 2025-01-01 et 2025-06-30, diagonales complètes), trois périodes",
              c(unlist(lapply(paires, function(p) emboite(tous[[p[1L]]], tous[[p[2L]]])), use.names = FALSE),
                unlist(lapply(rk_k, function(r2) emboite(tous[["K_2025-12-31"]], r2)), use.names = FALSE)),
              rep(TRUE, 27L))
verifier_egal("I6, témoin : à 2025-01-01 (diagonale partielle), la dernière diagonale annuelle de K (ligne 2024 : 5 6, DOK3 non visible) diffère de celle de K à 2025-12-31 tronqué (5 7)",
              list(ligne(tous[["K_2025-01-01"]]$an$triangles[[ENSEMBLE]]$cumule, "2024"),
                   unname(tous[["K_2025-12-31"]]$an$triangles[[ENSEMBLE]]$cumule["2024", 1:2])),
              list(c(5L, 6L), c(5L, 7L)))

section("triangle : critère 4, invariance par permutation des lignes de la base (§ A.11, I7)")

permuter <- function(base) {
  lapply(base, function(x) {
    if (nrow(x) < 2L) return(x)
    x <- x[rev(seq_len(nrow(x))), , drop = FALSE]
    rownames(x) <- NULL
    x
  })
}
e_v1 <- entrees_couple(which(COUPLES_REFERENCE$couple == "V1"))
e_v1$base <- permuter(e_v1$base)
v_v1p <- vue_entrees(e_v1)
nat <- list(nature_contrat = list(regle = "nature_contrat"))
verifier_egal("V1 et K (2025-01-01) aux lignes de chaque table en ordre inverse : résultats identical() aux trois périodes (V1 : maille ensemble et nature_contrat)",
              list(lapply(PERIODES, function(p) reconstituer(v_v1p, p)), lapply(PERIODES, function(p) reconstituer(v_v1p, p, nat)),
                   lapply(PERIODES, function(p) reconstituer(vue_k(permuter(K), D("2025-01-01")), p))),
              list(unname(res$V1), lapply(PERIODES, function(p) reconstituer(vues$V1, p, nat)), unname(rk$A2)))

section("triangle : critère 5, ligne exclue pour la famille triangle non comptée, ligne conservée comptée (§ A.8, I8)")

# D01b : K + SIK6, copie de SIK1 (même assuré, nature, survenance) saisie après l'original
K6 <- ajouter_k(K, "K6", "SIK1", declaration = "2023-12-28", saisie = "2024-02-01", ouverture = "2024-02-02")
d01b <- function(action) reconstituer(vue_k(K6, D("2025-12-31"), decl_k(exclusions = excl("D01b", action))), "an")
r_ex <- d01b("exclure")
r_co <- d01b("conserver")
verifier_egal("D01b (K + SIK6) : sous exclure, la copie est retirée, cellule (2023, 1) = 3 ; sous conserver, comptée à ses dates, = 4 ; aucun motif",
              list(r_ex$triangles[[ENSEMBLE]]$cumule["2023", "1"], "DOK6" %in% r_ex$triangles[[ENSEMBLE]]$unites$id_dossier,
                   r_co$triangles[[ENSEMBLE]]$cumule["2023", "1"], "DOK6" %in% r_co$triangles[[ENSEMBLE]]$unites$id_dossier,
                   nrow(r_ex$motifs), nrow(r_co$motifs)),
              list(3L, FALSE, 4L, TRUE, 0L, 0L))
# D02a : K + SIK7, survenance 2024-04-02 postérieure à la déclaration, max3 2024-03-30
K7 <- ajouter_k(K, "K7", "SIK1", survenance = "2024-04-02", declaration = "2024-03-28", saisie = "2024-03-29",
                ouverture = "2024-03-30")
d02a <- function(decl, p) reconstituer(vue_k(K7, D("2025-12-31"), decl), p)
r_ex <- d02a(decl_k(exclusions = excl("D02a", "exclure")), "mois")
r_co <- lapply(PERIODES, function(p) d02a(decl_k(exclusions = excl("D02a", "conserver")), p))
verifier_egal("D02a (K + SIK7) : sous exclure, l'unité n'est pas comptée (10 unités, aucun motif) ; sous conserver, comptée à ses dates brutes : en annuel (même année) 11 unités, en trimestriel et en mensuel developpement_negatif (DOK7), triangle non_determine sans cellule",
              list(nrow(r_ex$triangles[[ENSEMBLE]]$unites), nrow(r_ex$motifs), nrow(r_co[[1L]]$triangles[[ENSEMBLE]]$unites),
                   lapply(r_co[2:3], function(r) list(r$motifs$motif, r$motifs$segment, r$motifs$identifiants,
                                                      r$triangles[[ENSEMBLE]]$statut, is.null(r$triangles[[ENSEMBLE]]$cumule)))),
              list(10L, 0L, 11L, rep(list(list("developpement_negatif", "ensemble", "DOK7", "non_determine", TRUE)), 2L)))
r_h <- d02a(decl_k(hypotheses = hyp_regle("D02a")), "an")
verifier_egal("D02a sous H (K + SIK7) : survenance et déclaration tenues pour inconnues dans la vue ; motifs survenance_non_determinee et developpement_non_determine (DOK7), segment ensemble ; triangle non_determine",
              list(r_h$motifs$motif, r_h$motifs$identifiants, r_h$triangles[[ENSEMBLE]]$statut),
              list(c("survenance_non_determinee", "developpement_non_determine"), c("DOK7", "DOK7"), "non_determine"))
# D10b : dossier DOK2 rattaché à une garantie souscrite deces d'effet postérieur à l'arrêté (collège cadres)
K10 <- K
gs <- K10$garanties_souscrites[1L, ]
gs$id_garantie_souscrite <- "GSK2"
gs$college <- "cadres"
gs$date_effet <- D("2026-01-01")
K10$garanties_souscrites <- rbind(K10$garanties_souscrites, gs)
rownames(K10$garanties_souscrites) <- NULL
K10$dossiers$id_garantie_souscrite[K10$dossiers$id_dossier == "DOK2"] <- "GSK2"
d10b <- function(action) {
  reconstituer(vue_k(K10, D("2025-12-31"), decl_k(exclusions = c(excl("D10b", action, action), excl("D11b", "conserver", "conserver")))), "an")
}
r_ex <- d10b("exclure")
r_co <- d10b("conserver")
verifier_egal("D10b (garantie souscrite de DOK2 invisible à l'arrêté) : sous exclure, DOK2 n'est pas compté (9 unités, aucun motif) ; sous conserver, garantie_non_determinee (DOK2), toute la maille, aucun triangle",
              list(nrow(r_ex$triangles[[ENSEMBLE]]$unites), nrow(r_ex$motifs), r_co$motifs$motif, r_co$motifs$segment,
                   r_co$motifs$identifiants, length(r_co$triangles)),
              list(9L, 0L, "garantie_non_determinee", NA_character_, "DOK2", 0L))
verifier_egal("J3 et J4 (exclusions D01b, D02a, D04b déclarées pour triangle) : triangles identical() à ceux de J1 et J2 (mêmes bases, aucune ligne en cause)",
              list(res$J3, res$J4), list(res$J1, res$J2))

section("triangle : lecture sous refus et dates inconnues (§ A.6, § A.7 ; F4, F5)")

# D03g à l'extraction (S) : date_ouverture de DOK1 manquante, arrêté 2026-03-31
K_d03g <- K
K_d03g$dossiers$date_ouverture[K_d03g$dossiers$id_dossier == "DOK1"] <- as.Date(NA)
r <- reconstituer(vue_k(K_d03g, D("2026-03-31")), "an")
verifier_egal("D03g à l'extraction (DOK1 sans date d'ouverture) : developpement_non_determine (DOK1, segment ensemble) ; triangle non_determine, cumule, increments, unites et hors_fenetre NULL (§ A.5, erratum 1.1.1)",
              list(r$motifs$motif, r$motifs$identifiants, r$motifs$segment, r$triangles[[ENSEMBLE]]$statut,
                   is.null(r$triangles[[ENSEMBLE]]$cumule), is.null(r$triangles[[ENSEMBLE]]$increments),
                   is.null(r$triangles[[ENSEMBLE]]$unites), "hors_fenetre" %in% names(r$triangles[[ENSEMBLE]]),
                   is.null(r$triangles[[ENSEMBLE]]$hors_fenetre)),
              list("developpement_non_determine", "DOK1", "ensemble", "non_determine", TRUE, TRUE, TRUE, TRUE, TRUE))
r_d03g <- r
# D02c (refus de portée ligne) sur la survenance de SIK1
K_d02c <- K
K_d02c$sinistres$date_survenance[K_d02c$sinistres$id_sinistre == "SIK1"] <- D("1900-06-01")
r <- reconstituer(vue_k(K_d02c, D("2025-12-31")), "an")
verifier_egal("D02c sur sinistres.date_survenance de SIK1 (refus de portée ligne) : motif D02c (sinistres, date_survenance, DOK1), segment de l'unité ; triangle non_determine",
              list(r$motifs[c("motif", "table", "colonne", "segment", "nombre", "identifiants")], r$triangles[[ENSEMBLE]]$statut),
              list(data.frame(motif = "D02c", table = "sinistres", colonne = "date_survenance", segment = "ensemble",
                              nombre = 1L, identifiants = "DOK1", stringsAsFactors = FALSE), "non_determine"))
# D02c sur la déclaration de SIK1, postérieure à l'extraction, à l'arrêté de l'extraction : la
# date refusée (lue brute par la vue) placerait l'unité au-delà de l'arrêté ; le motif du refus
# est rendu, sans erreur interne
K_ext <- K
K_ext$sinistres$date_declaration[K_ext$sinistres$id_sinistre == "SIK1"] <- D("2027-01-01")
r <- reconstituer(vue_k(K_ext, D("2026-03-31")), "an")
verifier_egal("D02c sur sinistres.date_declaration de SIK1 (2027-01-01, après l'extraction), arrêté 2026-03-31 : motif D02c (DOK1), segment de l'unité, sans erreur interne ; triangle non_determine",
              list(r$motifs$motif, r$motifs$colonne, r$motifs$identifiants, r$motifs$segment, r$triangles[[ENSEMBLE]]$statut),
              list("D02c", "date_declaration", "DOK1", "ensemble", "non_determine"))
# D02c sur la déclaration de SIK1 : la visibilité de SIK1 (et de DOK1) n'est pas déterminée
K_vnd <- K
K_vnd$sinistres$date_declaration[K_vnd$sinistres$id_sinistre == "SIK1"] <- D("1900-06-01")
r <- reconstituer(vue_k(K_vnd, D("2025-12-31")), "an")
verifier_egal("D02c sur sinistres.date_declaration de SIK1 (visibilité sous D02b non déterminée) : visibilite_non_determinee sur sinistres (SIK1) et dossiers (DOK1), toute la maille, aucun triangle",
              list(r$motifs$motif, r$motifs$table, r$motifs$segment, r$motifs$identifiants, length(r$triangles)),
              list(rep("visibilite_non_determinee", 2L), c("sinistres", "dossiers"), c(NA_character_, NA_character_),
                   c("SIK1", "DOK1"), 0L))
# Q2 (§ A.7, erratum 1.1.1) : une valeur refusée ne sert qu'à arrêter ; developpement_negatif n'est
# pas calculé sur une date refusée : survenance de SIK1 en 2099 (D02c), arrêté 2025-12-31
K_2099 <- K
K_2099$sinistres$date_survenance[K_2099$sinistres$id_sinistre == "SIK1"] <- D("2099-01-01")
r <- reconstituer(vue_k(K_2099, D("2025-12-31")), "an")
verifier_egal("survenance de SIK1 refusée (D02c, 2099-01-01) : un seul motif, D02c (DOK1, segment ensemble), sans developpement_negatif calculé sur la date refusée",
              r$motifs[c("motif", "colonne", "segment", "identifiants")],
              data.frame(motif = "D02c", colonne = "date_survenance", segment = "ensemble", identifiants = "DOK1",
                         stringsAsFactors = FALSE))
# Q6 et C4 : garde (P1) en dates, non en index de période, unités hors fenêtre comprises sauf
# date de développement refusée ; vue rendue incohérente à la main par la date d'ouverture d'un
# dossier dans la base de la vue (`vue$ctx`, environnement : une vue neuve à chaque cas)
# (lettres accentuées lues par « .{1,8} » : sous une locale C, stop() les rend en <U+00E9>)
garde_p1 <- function(v, p) {
  tryCatch({ reconstituer(v, p); FALSE }, error = function(e) {
    grepl("^erreur interne de provie : reconstituer_triangles\\(\\) : date de d.{1,8}veloppement post.{1,8}rieure .{1,8} l'arr.{1,8}t.{1,8}$",
          conditionMessage(e))
  })
}
vue_ouverture <- function(base, arrete, dossier, ouverture) {
  v <- vue_k(base, D(arrete))
  i <- which(v$ctx$base$dossiers$id_dossier == dossier)
  v$ctx$base$dossiers$date_ouverture[i] <- D(ouverture)
  v
}
verifier_egal("garde (P1) en dates : K au 2025-01-01, date d'ouverture de DOK2 portée au 2025-01-02 dans la vue (même période que l'arrêté en an, trimestre et mois, mais après lui) : erreur interne aux trois périodes",
              vapply(PERIODES, function(p) garde_p1(vue_ouverture(K, "2025-01-01", "DOK2", "2025-01-02"), p), NA),
              stats::setNames(rep(TRUE, 3L), PERIODES))
verifier_egal("garde (P1), unité hors fenêtre à dates lues (C4) : K' au 2025-12-31, date d'ouverture de DOK4 (hors fenêtre en annuel) portée au 2030-01-01 dans la vue : erreur interne",
              garde_p1(vue_ouverture(K2, "2025-12-31", "DOK4", "2030-01-01"), "an"), TRUE)
# M910 (§ A.7, erratum 1.1.1) : unité hors fenêtre, aucune cause de développement ; K' (debut_historique
# 2023-12-01), arrêté 2026-03-31 (extraction), période mensuelle : DOK4 (survenance 2023-11) hors fenêtre
K2_d03g <- K2
K2_d03g$dossiers$date_ouverture[K2_d03g$dossiers$id_dossier == "DOK4"] <- as.Date(NA)
K2_d02c <- K2
K2_d02c$sinistres$date_declaration[K2_d02c$sinistres$id_sinistre == "SIK4"] <- D("2027-01-01")
K2_surv <- K2
K2_surv$sinistres$date_survenance[K2_surv$sinistres$id_sinistre == "SIK4"] <- D("1900-06-01")
hors_m <- function(b) {
  r <- reconstituer(vue_k(b, D("2026-03-31")), "mois")
  t1 <- r$triangles[[ENSEMBLE]]
  list(nrow(r$motifs), t1$statut, if (!is.null(t1$unites)) nrow(t1$unites), t1$hors_fenetre)
}
verifier_egal("hors fenêtre (M910) : K' mensuel à 2026-03-31, DOK4 hors fenêtre sans date d'ouverture (D03g), ou de déclaration refusée (D02c, 2027-01-01) : triangle reconstitué, 9 unités, hors_fenetre DOK4, aucun motif",
              list(hors_m(K2_d03g), hors_m(K2_d02c)),
              rep(list(list(0L, "reconstitue", 9L, list(nombre = 1L, identifiants = "DOK4"))), 2L))
r <- reconstituer(vue_k(K2_surv, D("2026-03-31")), "mois")
verifier_egal("hors fenêtre (M910), contre-cas : survenance de DOK4 refusée (D02c) : on ne sait pas qu'elle est hors fenêtre, motif D02c (DOK4), triangle non_determine",
              list(r$motifs$motif, r$motifs$colonne, r$motifs$identifiants, r$triangles[[ENSEMBLE]]$statut),
              list("D02c", "date_survenance", "DOK4", "non_determine"))
# M909 : copie de garanties_code_refuse() (engagement) dans triangle, gardée par équivalence ;
# code_garantie « Deces » (hors_domaine, portée ligne) sur GSC1 (dossiers de K) et GSI1 (sans dossier)
K_code <- K
K_code$garanties_souscrites$code_garantie[K_code$garanties_souscrites$id_garantie_souscrite %in% c("GSC1", "GSI1")] <- "Deces"
# (la garantie de code refusé rend D07c exigible : convention limite_age déclarée)
conv_limite <- c(plan_c1$conventions, list(limite_age = list(age = "revolu", regle = "atteinte")))
v_code <- b2_vue(K_code, D("2025-12-31"), decl_k(), conv_limite)
r <- reconstituer(v_code, "an")
verifier_egal("M909 : .garanties_code_refuse_triangle() égale à garanties_code_refuse(vue, \"triangle\") (engagement) sur K à code refusé (GSC1, GSI1 : deux lignes) et sur K sans refus (aucune) ; reconstitution : garantie_non_determinee (garanties_souscrites, code_garantie, 10 dossiers de GSC1), toute la maille",
              list(ns$.garanties_code_refuse_triangle(v_code), ns$.garanties_code_refuse_triangle(vk$A3),
                   length(ns$.garanties_code_refuse_triangle(v_code)), r$motifs$motif, r$motifs$table, r$motifs$nombre,
                   r$motifs$segment, length(r$triangles)),
              list(ns$garanties_code_refuse(v_code, "triangle"), ns$garanties_code_refuse(vk$A3, "triangle"), 2L,
                   "garantie_non_determinee", "garanties_souscrites", 10L, NA_character_, 0L))
# M18 (branche de couverture de la copie) : K à code refusé, contrat CTC1 sans date d'effet (D03i)
# exclu pour triangle : GSC1 sort de la sélection, GSI1 y reste ; aucun dossier visé, aucun motif
K_code_c <- K_code
K_code_c$contrats$date_effet[K_code_c$contrats$id_contrat == "CTC1"] <- as.Date(NA)
v_code_c <- b2_vue(K_code_c, D("2026-03-31"), decl_k(exclusions = excl("D03i", "exclure")), conv_limite)
r <- reconstituer(v_code_c, "an")
verifier_egal("M909, couverture exclue : code refusé sur GSC1 et GSI1, CTC1 exclu pour triangle (D03i exclure) : la copie et garanties_code_refuse() rendent GSI1 seule ; 0 unité, aucun motif",
              list(ns$.garanties_code_refuse_triangle(v_code_c), ns$garanties_code_refuse(v_code_c, "triangle"),
                   ns$valeurs_vue(v_code_c, "garanties_souscrites", "id_garantie_souscrite")[ns$.garanties_code_refuse_triangle(v_code_c)],
                   nrow(r$motifs), nrow(r$triangles[[ENSEMBLE]]$unites)),
              list(2L, 2L, "GSI1", 0L, 0L))
# dossier exclu pour triangle sous une garantie de code refusé : il ne compte pas dans le motif
# (K + SIK6, code « Deces » sur GSC1, D01b exclure ou conserver pour triangle)
K6_code <- K6
K6_code$garanties_souscrites$code_garantie[K6_code$garanties_souscrites$id_garantie_souscrite == "GSC1"] <- "Deces"
code_d01b <- function(action) {
  m <- reconstituer(b2_vue(K6_code, D("2025-12-31"), decl_k(exclusions = excl("D01b", action)), conv_limite), "an")$motifs
  list(m$motif, m$nombre, grepl("DOK6", m$identifiants, fixed = TRUE))
}
verifier_egal("code refusé et dossier exclu (D01b) : garantie_non_determinee compte 10 dossiers sous exclure (DOK6 exclu, absent), 11 sous conserver (DOK6 compté)",
              list(code_d01b("exclure"), code_d01b("conserver")),
              list(list("garantie_non_determinee", 10L, FALSE), list("garantie_non_determinee", 11L, TRUE)))
# C2 : couverture exclue pour triangle (D03i exclure sur CTC1, sans date d'effet), arrêté 2026-03-31
K_cou <- K
K_cou$contrats$date_effet[K_cou$contrats$id_contrat == "CTC1"] <- as.Date(NA)
v_cou <- vue_k(K_cou, D("2026-03-31"), decl_k(exclusions = excl("D03i", "exclure")))
r <- reconstituer(v_cou, "an")
verifier_egal("couverture exclue (C2) : CTC1 sans date d'effet, D03i exclure pour triangle : GSC1 à couverture exclue, aucun dossier exclu lui-même, 0 unité, aucun motif",
              list(ns$garanties_couverture_exclue(v_cou, "triangle"), sum(v_cou$exclu$triangle$dossiers), nrow(r$motifs),
                   nrow(r$triangles[[ENSEMBLE]]$unites)),
              list("GSC1", 0L, 0L, 0L))
# C3 : nature de sinistre refusée (« Deces », hors domaine) : on ne sait pas si DOK1 est une unité
K_nat <- K
K_nat$sinistres$nature_sinistre[K_nat$sinistres$id_sinistre == "SIK1"] <- "Deces"
r <- reconstituer(vue_k(K_nat, D("2025-12-31")), "an")
verifier_egal("nature refusée (C3) : nature_sinistre de SIK1 « Deces » : motif hors_domaine (sinistres, nature_sinistre, ensemble, DOK1) ; triangle non_determine",
              list(r$motifs[c("motif", "table", "colonne", "segment", "identifiants")], r$triangles[[ENSEMBLE]]$statut),
              list(data.frame(motif = "hors_domaine", table = "sinistres", colonne = "nature_sinistre", segment = "ensemble",
                              identifiants = "DOK1", stringsAsFactors = FALSE), "non_determine"))
# C6 (M13) : survenance refusée et date d'ouverture manquante : la survenance refusée ne place pas
# l'unité hors fenêtre, la cause de développement s'applique aussi
K_sd <- K
K_sd$sinistres$date_survenance[K_sd$sinistres$id_sinistre == "SIK1"] <- D("1900-06-01")
K_sd$dossiers$date_ouverture[K_sd$dossiers$id_dossier == "DOK1"] <- as.Date(NA)
r <- reconstituer(vue_k(K_sd, D("2026-03-31")), "an")
verifier_egal("survenance refusée (D02c, 1900-06-01) et date d'ouverture manquante (DOK1) : pas hors fenêtre ; motifs D02c et developpement_non_determine (DOK1, ensemble)",
              list(r$motifs$motif, r$motifs$identifiants, r$motifs$segment),
              list(c("D02c", "developpement_non_determine"), c("DOK1", "DOK1"), c("ensemble", "ensemble")))
# refus de portée table (D01a : identifiant de sinistre en double), déclarations requises par la base satisfaites
K_d01a <- K
K_d01a$sinistres <- rbind(K_d01a$sinistres, K_d01a$sinistres[1L, ])
d <- decl_k()
d$seuils$d07b_mois <- 6L
r <- reconstituer(b2_vue(K_d01a, D("2025-12-31"), d, conv_limite), "an")
verifier_egal("refus de portée table (D01a sur sinistres, refus induit sur dossiers) : motifs du bilan, toute la maille, aucun triangle",
              list(r$motifs$motif, r$motifs$table, r$motifs$colonne, r$motifs$segment, length(r$triangles)),
              list(c("D01a", "refus_induit"), c("sinistres", "dossiers"), c("id_sinistre", NA_character_),
                   c(NA_character_, NA_character_), 0L))
verifier_egal("listes fermées et précondition : garantie, grandeur, période, maille (annee_survenance, règle inconnue) hors liste, déclaration requise : erreurs internes",
              vapply(list(function() ns$reconstituer_triangles(vk$A3, "arret_travail", "nombres", "an", "ensemble"),
                          function() ns$reconstituer_triangles(vk$A3, "deces", "paiements", "an", "ensemble"),
                          function() ns$reconstituer_triangles(vk$A3, "deces", "nombres", "semestre", "ensemble"),
                          function() reconstituer(vk$A3, "an", list(s = list(regle = "annee_survenance"))),
                          function() reconstituer(vk$A3, "an", list(s = list(regle = "inconnue"))),
                          function() {
                            v <- vk$A3
                            v$bilan$declarations_requises <- data.frame(rubrique = "seuils", motif = "D07b", cle = "d07b_mois",
                                                                        traitements_admis = NA_character_, nombre_lignes = NA_integer_)
                            reconstituer(v, "an")
                          }),
                     function(f) tryCatch({ f(); "aucune erreur" }, error = function(e) startsWith(conditionMessage(e), "erreur interne de provie : reconstituer_triangles()")),
                     NA),
              rep(TRUE, 6L))

section("triangle : nature hors unité dans les deux sources de garantie_non_determinee (§ A.6, point 3 ; § A.7, erratum 1.1.8 ; #251)")

# K au 2025-12-31 plus DOK9 : sinistre SIK9 (copie de SIK1 déclarée le 2024-02-01, saisie le
# 2024-02-02), dossier ouvert le 2024-02-03, sur GSK9 (copie de GSC1, contrat CTC1) de code
# `code`, de nature `nature` ; `effet` et `college` de GSK9 si donnés. Mesures de la
# consultation 0b-1 de B3b (spécification, § A.7, « Nature hors unité »).
k9 <- function(code, nature, effet = NULL, college = NULL, survenance = NULL, b = K, k = "K9") {
  b <- ajouter_k(b, k, "SIK1", survenance = survenance, declaration = "2024-02-01", saisie = "2024-02-02",
                 ouverture = "2024-02-03")
  if (!("GSK9" %in% b$garanties_souscrites$id_garantie_souscrite)) {
    gs <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GSC1", , drop = FALSE]
    gs$id_garantie_souscrite <- "GSK9"
    gs$code_garantie <- code
    if (!is.null(effet)) gs$date_effet <- D(effet)
    if (!is.null(college)) gs$college <- college
    b$garanties_souscrites <- rbind(b$garanties_souscrites, gs)
    rownames(b$garanties_souscrites) <- NULL
  }
  b$dossiers$id_garantie_souscrite[b$dossiers$id_dossier == paste0("DO", k)] <- "GSK9"
  b$sinistres$nature_sinistre[b$sinistres$id_sinistre == paste0("SI", k)] <- nature
  b
}
# (la garantie de code refusé rend D07c exigible : convention limite_age déclarée, comme pour M909)
v_k9 <- function(b, decl = decl_k()) b2_vue(b, D("2025-12-31"), decl, conv_limite)
motif_gnd <- function(table, colonne, nombre, identifiants) {
  data.frame(motif = "garantie_non_determinee", table = table, colonne = colonne, segment = NA_character_,
             nombre = nombre, identifiants = identifiants, stringsAsFactors = FALSE)
}
# T1 : code « ArretTravail » refusé (hors_domaine), nature arret_travail lue et non refusée : DOK9
# n'est une unité pour aucune valeur du code ; résultat identical() à celui de K
v_t1 <- v_k9(k9("ArretTravail", "arret_travail"))
verifier_egal("nature hors unité (T1) : GSK9 de code « ArretTravail » (hors_domaine, portée ligne), SIK9 de nature arret_travail : refus du code au bilan ; résultat identical() à celui de K au 2025-12-31 aux trois périodes (10 unités, aucun motif)",
              list(v_t1$bilan$refus_tables[c("table", "colonne", "motif", "portee", "identifiants")],
                   lapply(PERIODES, function(p) reconstituer(v_t1, p))),
              list(data.frame(table = "garanties_souscrites", colonne = "code_garantie", motif = "hors_domaine", portee = "ligne",
                              identifiants = "GSK9", stringsAsFactors = FALSE),
                   unname(rk$A3)))
# T2 : même code refusé, nature refusée (hors_domaine, manquant_obligatoire, chaine_vide) : DOK9
# reste compté (la valeur refusée ne dit pas qu'il n'est pas une unité), une seule ligne (M951)
t2 <- lapply(list(hors_domaine = "Arret", manquant_obligatoire = NA_character_, chaine_vide = "  "), function(n) {
  v <- v_k9(k9("ArretTravail", n))
  rt <- v$bilan$refus_tables
  r <- reconstituer(v, "an")
  list(rt$motif[rt$table == "sinistres" & rt$colonne == "nature_sinistre" & rt$portee == "ligne"], r$motifs,
       length(r$triangles))
})
verifier_egal("nature refusée (T2) : même code refusé, nature de SIK9 « Arret » (hors_domaine), NA (manquant_obligatoire) ou blanche (chaine_vide), refusée en portée ligne : garantie_non_determinee (garanties_souscrites, code_garantie, 1, DOK9), une seule ligne, aucun triangle",
              unname(t2),
              lapply(names(t2), function(m) list(m, motif_gnd("garanties_souscrites", "code_garantie", 1L, "DOK9"), 0L)))
# T3 : même code refusé, nature iad ou deces (unité possible) : DOK9 compté
t3 <- list(reconstituer(v_k9(k9("ArretTravail", "iad")), "an"),
           reconstituer(v_k9(k9("ArretTravail", "deces", survenance = "2024-01-20")), "an"))
verifier_egal("nature d'unité (T3) : même code refusé, nature de SIK9 iad, ou deces (survenance 2024-01-20) : garantie_non_determinee (garanties_souscrites, code_garantie, 1, DOK9), une seule ligne, aucun triangle",
              lapply(t3, function(r) list(r$motifs, length(r$triangles))),
              rep(list(list(motif_gnd("garanties_souscrites", "code_garantie", 1L, "DOK9"), 0L)), 2L))
# T4 : DOK9 (arret_travail) et DOK10 (deces) sur GSK9 de code refusé : seul DOK10 est compté
b_t4 <- k9("ArretTravail", "deces", survenance = "2024-01-20", b = k9("ArretTravail", "arret_travail"), k = "K10")
r <- reconstituer(v_k9(b_t4), "an")
verifier_egal("deux dossiers sur GSK9 de code refusé (T4) : DOK9 (arret_travail) non compté, DOK10 (deces) compté : garantie_non_determinee (garanties_souscrites, code_garantie, 1, DOK10), aucun triangle",
              list(r$motifs, length(r$triangles)),
              list(motif_gnd("garanties_souscrites", "code_garantie", 1L, "DOK10"), 0L))
# T5 : GSK9 de code incapacite, d'effet au 2026-01-01 (invisible à l'arrêté), D10b et D11b
# conserver, nature arret_travail : DOK9 rendu par dossiers_garantie_invisible(), non compté
decl_inv <- decl_k(exclusions = c(excl("D10b", "conserver", "conserver"), excl("D11b", "conserver", "conserver")))
v_t5 <- v_k9(k9("incapacite", "arret_travail", effet = "2026-01-01"), decl_inv)
r <- reconstituer(v_t5, "an")
verifier_egal("garantie invisible, nature hors unité (T5) : GSK9 incapacite d'effet au 2026-01-01, D10b et D11b conserver, nature arret_travail : dossiers_garantie_invisible() rend DOK9 ; triangle reconstitué, 10 unités, cumulés de K, aucun motif",
              list(ns$dossiers_garantie_invisible(v_t5, "triangle"), r$triangles[[ENSEMBLE]]$statut,
                   nrow(r$triangles[[ENSEMBLE]]$unites), r$triangles[[ENSEMBLE]]$cumule, nrow(r$motifs)),
              list("DOK9", "reconstitue", 10L, tk("A3", "an")$cumule, 0L))
# T6 : même garantie invisible, nature refusée ; garantie invisible de code deces (collège cadres),
# nature deces (survenance 2024-01-20, hors du doublon D01b de SIK1) : DOK9 compté (source dossiers)
t6 <- list(reconstituer(v_k9(k9("incapacite", "Arret", effet = "2026-01-01"), decl_inv), "an"),
           reconstituer(v_k9(k9("deces", "deces", effet = "2026-01-01", college = "cadres", survenance = "2024-01-20"),
                             decl_inv), "an"))
verifier_egal("garantie invisible, unité possible (T6) : GSK9 incapacite invisible, nature « Arret » refusée ; GSK9 deces (collège cadres) invisible, nature deces (survenance 2024-01-20) : garantie_non_determinee (dossiers, id_garantie_souscrite, 1, DOK9), une seule ligne, aucun triangle",
              lapply(t6, function(r) list(r$motifs, length(r$triangles))),
              rep(list(list(motif_gnd("dossiers", "id_garantie_souscrite", 1L, "DOK9"), 0L)), 2L))
# T7 : maille nature_contrat sur le cas T1 : le segment collectif_obligatoire est reconstitué
r <- reconstituer(v_t1, "an", nat)
verifier_egal("nature hors unité, maille nature_contrat (T7) : cas T1 : un seul triangle, collectif_obligatoire, reconstitué à 10 unités, aucun motif",
              list(names(r$triangles), r$triangles[[1L]]$statut, nrow(r$triangles[[1L]]$unites), nrow(r$motifs)),
              list("deces/nature_contrat/collectif_obligatoire/nombres", "reconstitue", 10L, 0L))

section("triangle : critère 6, maille de calcul (§ A.9, I9)")

seg_v1 <- reconstituer(vues$V1, "an", nat)
seg_v2 <- reconstituer(vues$V2, "an", nat)
cle_seg <- function(s) paste0("deces/nature_contrat/", s, "/nombres")
ind <- cumule_attendu(as.character(2016:2025), list(`2021` = c(1, 1, 1, 1, 1), `2023` = c(1, 1, 1), `2025` = 1))
verifier_egal("V1, maille nature_contrat : deux segments (tri radix) ; individuel = DO0217, DO0218, DO0219, lignes 2021 1 1 1 1 1, 2023 1 1 1, 2025 1 ; collectif_obligatoire = les 27 autres",
              list(names(seg_v1$triangles), nrow(seg_v1$motifs), seg_v1$triangles[[cle_seg("individuel")]]$unites$id_dossier,
                   seg_v1$triangles[[cle_seg("individuel")]]$cumule, nrow(seg_v1$triangles[[cle_seg("collectif_obligatoire")]]$unites),
                   seg_v1$triangles[[cle_seg("individuel")]][c("segmentation", "segment")]),
              list(cle_seg(c("collectif_obligatoire", "individuel")), 0L, c("DO0217", "DO0218", "DO0219"), ind, 27L,
                   list(segmentation = "nature_contrat", segment = "individuel")))
verifier_egal("V1, collectif_obligatoire : lignes 2021 4 4 4 4 4, 2023 2 2 2, 2025 4, les autres comme ensemble",
              seg_v1$triangles[[cle_seg("collectif_obligatoire")]]$cumule, v1 - ind)
verifier_egal("V2, maille nature_contrat : individuel = DO0218, DO0219 ; C1 à C4 : un seul segment, collectif_obligatoire, de 5 dossiers",
              list(seg_v2$triangles[[cle_seg("individuel")]]$unites$id_dossier,
                   lapply(c("C1", "C2", "C3", "C4"), function(c1) {
                     r <- reconstituer(vues[[c1]], "an", nat)
                     list(names(r$triangles), nrow(r$triangles[[1L]]$unites))
                   })),
              list(c("DO0218", "DO0219"), rep(list(list(cle_seg("collectif_obligatoire"), 5L)), 4L)))
# C1 (§ A.5, erratum 1.1.2) : maille segmentée sans unité possible : triangles vide, motifs vides ;
# ensemble garde son triangle à 0 unité
v_vide <- vue_k(K, D("2022-12-31"))
gest <- list(g = list(regle = "gestionnaire", segment_non_determine = "inconnu"))
vide <- list(triangles = stats::setNames(list(), character(0)), motifs = ns$motifs_vides_triangle())
r0 <- reconstituer(v_vide, "an")
verifier_egal("maille sans unité possible (C1) : K au 2022-12-31 sous nature_contrat et gestionnaire, et K sous D03i exclure sur CTC1 au 2026-03-31 sous nature_contrat : triangles vide, motifs vides, sans erreur ; ensemble : triangle reconstitué à 0 unité, matrice nulle 2017 à 2022",
              list(reconstituer(v_vide, "an", nat), reconstituer(v_vide, "an", gest), reconstituer(v_cou, "an", nat),
                   names(r0$triangles), r0$triangles[[ENSEMBLE]]$statut, nrow(r0$triangles[[ENSEMBLE]]$unites),
                   r0$triangles[[ENSEMBLE]]$cumule, nrow(r0$motifs)),
              list(vide, vide, vide, ENSEMBLE, "reconstitue", 0L, cumule_attendu(as.character(2017:2022), list()), 0L))
# C5 (§ A.9, erratum 1.1.2) : un triangle par segment présent parmi les unités possibles
dec_c5 <- decl_k(exclusions = c(excl("D11a", "conserver", "conserver"), excl("D10b", "conserver", "conserver"),
                                excl("D11b", "conserver", "conserver"), excl("D11c", "conserver", "conserver")))
K_c5a <- K2
K_c5a$dossiers$id_garantie_souscrite[K_c5a$dossiers$id_dossier %in% c("DOK1", "DOK4", "DOK5")] <- "GSI1"
v_c5a <- vue_k(K_c5a, D("2025-12-31"), dec_c5)
r_e <- reconstituer(v_c5a, "an")
r_n <- reconstituer(v_c5a, "an", nat)
etat_seg <- function(t1) list(t1$statut, NROW(t1$unites), t1$hors_fenetre)
verifier_egal("segment présent par ses seules unités hors fenêtre (C5 a) : K', DOK1, DOK4, DOK5 sur GSI1 (individuel), annuel : individuel reconstitué à 0 unité, hors_fenetre 3 (DOK1;DOK4;DOK5) ; collectif_obligatoire 7 unités ; somme des hors_fenetre des segments = celle d'ensemble (3)",
              list(nrow(r_n$motifs), lapply(r_n$triangles, etat_seg), etat_seg(r_e$triangles[[ENSEMBLE]]),
                   sum(vapply(r_n$triangles, function(t1) t1$hors_fenetre$nombre, 1L)) == r_e$triangles[[ENSEMBLE]]$hors_fenetre$nombre),
              list(0L, list(`deces/nature_contrat/collectif_obligatoire/nombres` = list("reconstitue", 7L, list(nombre = 0L, identifiants = "")),
                            `deces/nature_contrat/individuel/nombres` = list("reconstitue", 0L, list(nombre = 3L, identifiants = "DOK1;DOK4;DOK5"))),
                   list("reconstitue", 7L, list(nombre = 3L, identifiants = "DOK1;DOK4;DOK5")), TRUE))
K_c5b <- K
K_c5b$dossiers$id_garantie_souscrite[K_c5b$dossiers$id_dossier == "DOK1"] <- "GSI1"
K_c5b$dossiers$date_ouverture[K_c5b$dossiers$id_dossier == "DOK1"] <- as.Date(NA)
r_b <- reconstituer(vue_k(K_c5b, D("2026-03-31"), dec_c5), "an", nat)
verifier_egal("segment présent par ses seules unités arrêtées (C5 b) : K, DOK1 seul sur GSI1 sans date d'ouverture, au 2026-03-31 : individuel non_determine (developpement_non_determine, DOK1) ; collectif_obligatoire reconstitué, 9 unités",
              list(r_b$motifs[c("motif", "segment", "identifiants")], lapply(r_b$triangles, etat_seg)),
              list(data.frame(motif = "developpement_non_determine", segment = "individuel", identifiants = "DOK1", stringsAsFactors = FALSE),
                   list(`deces/nature_contrat/collectif_obligatoire/nombres` = list("reconstitue", 9L, list(nombre = 0L, identifiants = "")),
                        `deces/nature_contrat/individuel/nombres` = list("non_determine", 0L, NULL))))
somme_segments <- function(v, p) {
  r <- reconstituer(v, p, nat)
  identical(Reduce(`+`, lapply(r$triangles, function(t1) t1$cumule)), reconstituer(v, p)$triangles[[ENSEMBLE]]$cumule)
}
verifier_egal("I9 : somme cellule à cellule des segments de nature_contrat = triangle ensemble (V1, V2, C1, trois périodes)",
              unlist(lapply(c("V1", "V2", "C1"), function(c1) vapply(PERIODES, function(p) somme_segments(vues[[c1]], p), NA))),
              stats::setNames(rep(TRUE, 9L), rep(PERIODES, 3L)))
# clé de maille d'une règle sans libellé refusée (§ A.6, point 1 ; § A.7, erratum 1.1.7 ; M933 ;
# #246) : K au 2025-12-31 ; CTC1 porte les dix unités de K (DOK1 à DOK5, DOR1, DOR3, DOR4,
# DOR5A, DOR5B), CTI3 aucune unité deces. Avant la correction, la valeur refusée devenait un
# segment (« Xyz », « ») ou la colonne refusée était lue (facteur)
nature_k <- function(contrat, valeur) {
  b <- K
  b$contrats$nature_contrat[b$contrats$id_contrat == contrat] <- valeur
  b
}
motifs_cle <- function(r) r$motifs[c("motif", "table", "colonne", "segment", "nombre")]
ligne_cle <- function(motif, nombre) {
  data.frame(motif = motif, table = "contrats", colonne = "nature_contrat", segment = NA_character_,
             nombre = as.integer(nombre), stringsAsFactors = FALSE)
}
K_fac <- K
K_fac$contrats$nature_contrat <- factor(K_fac$contrats$nature_contrat)
r_xyz <- reconstituer(vue_k(nature_k("CTC1", "Xyz"), D("2025-12-31")), "an", nat)
r_vide <- reconstituer(vue_k(nature_k("CTC1", ""), D("2025-12-31")), "an", nat)
r_fac <- reconstituer(vue_k(K_fac, D("2025-12-31")), "an", nat)
verifier_egal("clé de maille refusée (nature_contrat, M933) : CTC1 « Xyz » (hors_domaine) et « » (chaine_vide), portée ligne : triangles vide, une ligne (contrats, nature_contrat, segment NA, 10 unités touchées, leurs identifiants), aucun segment_inconnu ; colonne en facteur (type_incompatible, portée colonne) : triangles vide, nombre 3 de refus_tables",
              list(r_xyz$triangles, motifs_cle(r_xyz), r_xyz$motifs$identifiants, r_vide$triangles, motifs_cle(r_vide),
                   r_fac$triangles, motifs_cle(r_fac)),
              list(vide$triangles, ligne_cle("hors_domaine", 10L), "DOK1;DOK2;DOK3;DOK4;DOK5;DOR1;DOR3;DOR4;DOR5A;DOR5B",
                   vide$triangles, ligne_cle("chaine_vide", 10L), vide$triangles, ligne_cle("type_incompatible", 3L)))
r_cti3 <- reconstituer(vue_k(nature_k("CTI3", "Xyz"), D("2025-12-31")), "an", nat)
verifier_egal("clé de maille refusée sur un contrat sans unité (CTI3 « Xyz ») : triangle collectif_obligatoire rendu, motifs vides ; CTC1 « Xyz » sous la maille ensemble : résultat identical() à celui de K",
              list(names(r_cti3$triangles), r_cti3$triangles[[1L]]$statut, nrow(r_cti3$motifs),
                   identical(reconstituer(vue_k(nature_k("CTC1", "Xyz"), D("2025-12-31")), "an"),
                             reconstituer(vue_k(K, D("2025-12-31")), "an"))),
              list(cle_seg("collectif_obligatoire"), "reconstitue", 0L, TRUE))

# segment inconnu (§ A.7, ligne segment_inconnu, erratum 1.1.8 ; #256, M952, M953) : garde que
# plus aucun plan valide n'atteint (libellé de correspondance blanc refusé par valider_plan()),
# testée par appel direct. K au 2025-12-31, maille ligne_activite de libellé "  " : aucun
# triangle, une ligne segment_inconnu (table, colonne et segment NA ; les dix unités de K) ;
# témoin "prev" : le triangle deces/la/prev/nombres, 10 unités, aucun motif
la_k <- function(lib) list(la = list(regle = "ligne_activite", correspondance = list(deces = lib)))
r_blanc <- reconstituer(vk$A3, "an", la_k("  "))
r_prev <- reconstituer(vk$A3, "an", la_k("prev"))
verifier_egal("segment inconnu (#256) : K au 2025-12-31, ligne_activite de libellé « » blanc, appel direct : triangles vide, une ligne segment_inconnu (NA, NA, NA, 10 unités, leurs identifiants) ; témoin « prev » : deces/la/prev/nombres reconstitué, 10 unités, aucun motif",
              list(r_blanc$triangles, r_blanc$motifs, names(r_prev$triangles), r_prev$triangles[[1L]]$statut,
                   NROW(r_prev$triangles[[1L]]$unites), nrow(r_prev$motifs)),
              list(vide$triangles,
                   data.frame(motif = "segment_inconnu", table = NA_character_, colonne = NA_character_, segment = NA_character_,
                              nombre = 10L, identifiants = "DOK1;DOK2;DOK3;DOK4;DOK5;DOR1;DOR3;DOR4;DOR5A;DOR5B",
                              stringsAsFactors = FALSE),
                   "deces/la/prev/nombres", "reconstitue", 10L, 0L))

section("triangle : méthodes print et format (§ A.5 ; M911)")

t_rec <- tk("A3", "an")
t_nd <- r_d03g$triangles[[ENSEMBLE]]
verifier_egal("format() : décomptes seuls, aux deux statuts (reconstitue : K au 2025-12-31 ; non_determine : D03g de DOK1 au 2026-03-31, hors fin d'année, unités et hors fenêtre non déterminés)",
              list(format(t_rec), format(t_nd)),
              list(c("triangle deces / ensemble / ensemble (grandeur nombres, p\u00e9riode an)",
                     "  arr\u00eat\u00e9 2025-12-31, fin de p\u00e9riode oui, statut reconstitue",
                     "  9 p\u00e9riode(s) de survenance, unit\u00e9s 10, hors fen\u00eatre 0"),
                   c("triangle deces / ensemble / ensemble (grandeur nombres, p\u00e9riode an)",
                     "  arr\u00eat\u00e9 2026-03-31, fin de p\u00e9riode non, statut non_determine",
                     "  10 p\u00e9riode(s) de survenance, unit\u00e9s non d\u00e9termin\u00e9, hors fen\u00eatre non d\u00e9termin\u00e9")))
verifier_egal("format() : segment, période mensuelle, arrêté hors fin de période, hors fenêtre (V1 individuel ; K au 2025-01-01 ; K' mensuel)",
              list(format(seg_v1$triangles[[cle_seg("individuel")]])[1L], format(tk("A2", "mois"))[2:3], format(rk2[[3L]])[3L]),
              list("triangle deces / nature_contrat / individuel (grandeur nombres, p\u00e9riode an)",
                   c("  arr\u00eat\u00e9 2025-01-01, fin de p\u00e9riode non, statut reconstitue",
                     "  97 p\u00e9riode(s) de survenance, unit\u00e9s 9, hors fen\u00eatre 0"),
                   "  25 p\u00e9riode(s) de survenance, unit\u00e9s 9, hors fen\u00eatre 1"))
verifier_egal("print() : imprime format(x), rend l'objet invisible, aux deux statuts ; méthodes enregistrées (S3method du NAMESPACE)",
              list(lapply(list(t_rec, t_nd), function(x) {
                     vis <- NULL
                     sortie <- utils::capture.output(vis <- withVisible(print(x)))
                     list(sortie, identical(vis$value, x), vis$visible)
                   }),
                   vapply(c("format", "print"), function(m) !is.null(utils::getS3method(m, "triangle_reconstitue", optional = TRUE)), NA)),
              list(lapply(list(t_rec, t_nd), function(x) list(utils::capture.output(cat(format(x), sep = "\n")), TRUE, FALSE)),
                   c(format = TRUE, print = TRUE)))

section("triangle : témoin en R de base des quatre axes de K (§ A.12.3 ; suggestion de Q8)")

# lignes 2023 et 2024 du triangle annuel cumulé au 2025-12-31, calculées sur les colonnes brutes
# de K (tous les dossiers sont visibles à cette date), sans fonction de provie, pour chacun des
# quatre axes ; max3 est aussi comparé au module
axe_k <- function(axe) {
  si <- K$sinistres[match(K$dossiers$id_sinistre, K$sinistres$id_sinistre), ]
  dev <- switch(axe, max3 = pmax(si$date_declaration, si$date_saisie, K$dossiers$date_ouverture),
                date_declaration = si$date_declaration, date_saisie = si$date_saisie,
                date_ouverture = K$dossiers$date_ouverture)
  y <- as.integer(format(si$date_survenance, "%Y"))
  d <- as.integer(format(dev, "%Y")) - y
  lapply(c(`2023` = 2023L, `2024` = 2024L), function(a) vapply(0:(2025L - a), function(k) sum(y == a & d <= k), 1L))
}
verifier_egal("témoin des axes (§ A.12.3) : max3 0 3 3 | 5 7 (égal au module) ; date_declaration 2 3 3 | 7 7 ; date_saisie 1 3 3 | 6 7 ; date_ouverture 2 3 3 | 5 7",
              list(axe_k("max3"), lapply(c(`2023` = "2023", `2024` = "2024"), function(x) ligne(tk("A3", "an")$cumule, x)),
                   axe_k("date_declaration"), axe_k("date_saisie"), axe_k("date_ouverture")),
              list(list(`2023` = c(0L, 3L, 3L), `2024` = c(5L, 7L)), list(`2023` = c(0L, 3L, 3L), `2024` = c(5L, 7L)),
                   list(`2023` = c(2L, 3L, 3L), `2024` = c(7L, 7L)), list(`2023` = c(1L, 3L, 3L), `2024` = c(6L, 7L)),
                   list(`2023` = c(2L, 3L, 3L), `2024` = c(5L, 7L))))

# === Partie B : Chain Ladder, écart-type de Mack et diagnostics (spécification de B3, partie B ; #247) ===

q1 <- list(facteur = 1, ecart_type_estimation = 0, sigma = 0)
# objet triangle_reconstitue construit à partir d'une matrice cumulée (§ B.10, P5) : champs du § A.5
triangle_matrice <- function(C, survenance, fin = TRUE) {
  n <- nrow(C)
  m <- matrix(as.integer(C), n, n, dimnames = list(survenance = survenance, developpement = as.character(seq_len(n) - 1L)))
  structure(list(garantie = "deces", segmentation = "ensemble", segment = "ensemble", grandeur = "nombres",
                 periode = "an", survenance = survenance, developpement = seq_len(n) - 1L, cumule = m,
                 increments = cbind(m[, 1L], m[, -1L, drop = FALSE] - m[, -n, drop = FALSE]),
                 facteurs_individuels = NULL, diagnostics = NULL, arrete = D("2025-12-31"),
                 arrete_fin_de_periode = fin, statut = "reconstitue", hors_fenetre = list(nombre = 0L, identifiants = ""),
                 unites = NULL), class = "triangle_reconstitue")
}
mat <- function(lignes) {
  n <- length(lignes)
  m <- matrix(NA_real_, n, n)
  for (i in seq_len(n)) m[i, seq_along(lignes[[i]])] <- lignes[[i]]
  m
}
# triangle tronqué en tête : survenances à partir de la k-ième
tronquer <- function(t1, k) {
  n <- length(t1$survenance)
  triangle_matrice(t1$cumule[k:n, seq_len(n - k + 1L), drop = FALSE], t1$survenance[k:n], t1$arrete_fin_de_periode)
}
cl <- function(t1, queue = q1) ns$chain_ladder(t1, queue, "arreter")$methodes$chain_ladder
diag_tri <- function(t1) ns$diagnostiquer_triangle(t1)
# comparaison à 1e-10 mixte (§ B.10) ; les zéros attendus se comparent à part, exactement (zéros par
# construction : survenance entièrement développée sous la queue 1, diagonale nulle)
verifier_mixte <- function(nom, obtenu, attendu) {
  obtenu <- unname(obtenu)
  z <- attendu == 0
  verifier_egal(paste0(nom, " (1e-10 mixte)"), obtenu[!z], attendu[!z], tolerance = 1e-10)
  if (any(z)) verifier_egal(paste0(nom, " (zéros exacts)"), obtenu[z], attendu[z])
}
motifs_cl <- function(x) paste(x$motifs$motif, x$motifs$grandeur, x$motifs$portee, x$motifs$elements, sep = " | ")

section("triangle, partie B : critère 1, triangles publiés contre ChainLadder (§ B.9, § B.10, P1 à P3)")

# Valeurs imprimées par tests/contre_verification/b3_chainladder.R le 29/11/2026 sous R 4.3.3
# (2024-02-29) avec ChainLadder 0.2.21 (MackChainLadder(est.sigma = "Mack"), alpha = 1 ;
# dfCorTest() ; cyEffTest()) ; saisie des triangles identical() aux jeux RAA, GenIns et Mortgage
# du package ; régénération sur ordre du mainteneur (tableau avant / après).
RAA <- mat(list(
  c(5012, 8269, 10907, 11805, 13539, 16181, 18009, 18608, 18662, 18834),
  c(106, 4285, 5396, 10666, 13782, 15599, 15496, 16169, 16704),
  c(3410, 8992, 13873, 16141, 18735, 22214, 22863, 23466),
  c(5655, 11555, 15766, 21266, 23425, 26083, 27067),
  c(1092, 9565, 15836, 22169, 25955, 26180),
  c(1513, 6445, 11702, 12935, 15852),
  c(557, 4020, 10946, 12314),
  c(1351, 6947, 13112),
  c(3133, 5395),
  2063))
TAYLOR_ASHE <- mat(list(
  c(357848, 1124788, 1735330, 2218270, 2745596, 3319994, 3466336, 3606286, 3833515, 3901463),
  c(352118, 1236139, 2170033, 3353322, 3799067, 4120063, 4647867, 4914039, 5339085),
  c(290507, 1292306, 2218525, 3235179, 3985995, 4132918, 4628910, 4909315),
  c(310608, 1418858, 2195047, 3757447, 4029929, 4381982, 4588268),
  c(443160, 1136350, 2128333, 2897821, 3402672, 3873311),
  c(396132, 1333217, 2180715, 2985752, 3691712),
  c(440832, 1288463, 2419861, 3483130),
  c(359480, 1421128, 2864498),
  c(376686, 1363294),
  344014))
MORTGAGE <- mat(list(
  c(58046, 127970, 476599, 1027692, 1360489, 1647310, 1819179, 1906852, 1950105),
  c(24492, 141767, 984288, 2142656, 2961978, 3683940, 4048898, 4115760),
  c(32848, 274682, 1522637, 3203427, 4445927, 5158781, 5342585),
  c(21439, 529828, 2900301, 4999019, 6460112, 6853904),
  c(40397, 763394, 2920745, 4989572, 5648563),
  c(90748, 951994, 4210640, 5866482),
  c(62096, 868480, 1954797),
  c(24983, 284441),
  13121))
t_raa <- triangle_matrice(RAA, as.character(1981:1990))
t_ta <- triangle_matrice(TAYLOR_ASHE, as.character(1:10))
t_mo <- triangle_matrice(MORTGAGE, as.character(1:9))
x <- cl(t_raa)
verifier_mixte("P1, RAA : facteurs", x$facteurs_retenus,
               c(2.99935865133538, 1.62352275375345, 1.27088811503565, 1.17167463308837, 1.11338488620646,
                 1.04193463791101, 1.03326355378938, 1.01693648100756, 1.00921658986175))
verifier_mixte("P1, RAA : σ² (dont le dernier, extrapolé, Mack 1993, p. 217)", x$sigma2,
               c(27883.4793940436, 1108.52628613301, 691.442784577114, 61.2299953904416, 119.439053990894,
                 40.8198626850885, 1.34342546562446, 7.88320371458808, 1.34342546562446))
verifier_mixte("P1, RAA : provisions par survenance (IBNR)", x$provision,
               c(0, 153.953917050691, 617.370923814917, 1636.14216342089, 2746.73634342221, 3649.10318399638,
                 5435.30259029516, 10907.1925095073, 10649.9841007021, 16339.4425290003))
verifier_mixte("P1, RAA : ultimes", x$ultimes,
               c(18834, 16857.9539170507, 24083.3709238149, 28703.1421634209, 28926.7363434222, 19501.1031839964,
                 17749.3025902952, 24019.1925095073, 16044.9841007021, 18402.4425290003))
verifier_mixte("P1, RAA : écarts-types de Mack (Mack.S.E)", x$ecart_type,
               c(0, 206.22005940111, 623.376672631966, 747.175225081491, 1469.45714958943, 2001.85693093185,
                 2209.24209364208, 5357.86929769707, 6333.16586573636, 24566.2879109896))
verifier_mixte("P1, RAA : parts processus (Mack.ProcessRisk)", x$ecart_type_processus,
               c(0, 149.801798980489, 469.544052365724, 548.693347426867, 1226.85589571414, 1823.78748069173,
                 2041.68528878464, 4947.42523460203, 6034.84721700395, 23464.10638948))
verifier_mixte("P1, RAA : parts estimation (Mack.ParameterRisk)", x$ecart_type_estimation,
               c(0, 141.725558462849, 410.032753410842, 507.155230146625, 808.782372230595, 825.366825836869,
                 843.961971821253, 2056.63486288353, 1920.83548237424, 7275.86510793031))
verifier_mixte("P1, RAA : provision totale, écart-type total et ses parts (Total.Mack.S.E, Total.ProcessRisk, Total.ParameterRisk)",
               c(x$provision_totale, x$ecart_type_total, x$ecart_type_total_processus, x$ecart_type_total_estimation),
               c(52135.2282612101, 26909.0111556436, 24919.9622312918, 10153.3424922803))
verifier_egal("P1, RAA : origine des σ² (huit estimés, le dernier extrapolé), aucun motif, signalement facteur_sur_une_survenance (8-9)",
              list(unname(x$origine_sigma2), nrow(x$motifs), x$signalements$signalement, x$signalements$elements),
              list(c(rep("estime", 8L), "extrapole"), 0L, "facteur_sur_une_survenance", "8-9"))
d_raa <- diag_tri(t_raa)$diagnostics
verifier_mixte("P1, RAA : corrélation, T_d = 4/21, -9/28, 3/7, -1/5, 2/5, -1/2, 1 (Mack 1994, p. 161)",
               d_raa$correlation$paires$T_d, c(4 / 21, -9 / 28, 3 / 7, -1 / 5, 2 / 5, -1 / 2, 1))
verifier_mixte("P1, RAA : corrélation, T et Var (dfCorTest) ; borne à 50 % (§ B.10 : 0,127466)",
               c(d_raa$correlation$T, d_raa$correlation$variance, d_raa$correlation$bornes[2L]),
               c(0.0695578231292517, 0.0357142857142857, 0.127466581491494))
verifier_egal("P1, RAA : calendaire, table de la p. 167 ligne à ligne (cyEffTest : j, L_j, S_j, n, Z_j)",
              d_raa$calendaire$diagonales[c("diagonale", "L", "S", "N", "Z")],
              data.frame(diagonale = 2:9, L = c(1L, 0L, 1L, 3L, 3L, 4L, 4L, 4L), S = c(1L, 3L, 3L, 1L, 1L, 2L, 4L, 4L),
                         N = c(2L, 3L, 4L, 4L, 4L, 6L, 8L, 8L), Z = c(1L, 0L, 1L, 1L, 1L, 2L, 4L, 4L)))
verifier_mixte("P1, RAA : calendaire, moments par diagonale (E_Zj, Var_Zj de cyEffTest)",
               c(d_raa$calendaire$diagonales$esperance, d_raa$calendaire$diagonales$variance),
               c(0.5, 0.75, 1.25, 1.25, 1.25, 2.0625, 2.90625, 2.90625,
                 0.25, 0.1875, 0.4375, 0.4375, 0.4375, 0.62109375, 0.8037109375, 0.8037109375))
verifier_mixte("P1, RAA : calendaire, Z, E et Var (cyEffTest : 14 ; 12,875 ; 3,978515625)",
               c(d_raa$calendaire$Z, d_raa$calendaire$esperance, d_raa$calendaire$variance), c(14, 12.875, 3.978515625))
verifier_egal("P1, RAA : bornes au niveau de la source (Mack 1994, p. 167 : 8,886 et 16,864 avec z = 2, arrondies au millième) ; l'outil prend le quantile exact (z_0,975)",
              list(round(d_raa$calendaire$esperance + c(-2, 2) * sqrt(d_raa$calendaire$variance), 3),
                   d_raa$calendaire$bornes, d_raa$motifs$motif),
              list(c(8.886, 16.864), d_raa$calendaire$esperance + c(-1, 1) * stats::qnorm(0.975) * sqrt(d_raa$calendaire$variance),
                   character(0)))
x <- cl(t_ta)
verifier_mixte("P2, Taylor-Ashe : facteurs", x$facteurs_retenus,
               c(3.49060654793229, 1.74733264210049, 1.45741283601824, 1.17385170939979, 1.10382353224434,
                 1.08626936443639, 1.05387435550481, 1.07655517835294, 1.01772472521954))
verifier_mixte("P2, Taylor-Ashe : σ² (dernier terme 446,6166 : coquille « 0.477 » de la source, § B.0)", x$sigma2,
               c(160280.327480487, 37736.8550479964, 41965.2130174241, 15182.9026809765, 13731.3238919788,
                 8185.77162000964, 446.616550105362, 1147.36596842865, 446.616550105362))
verifier_mixte("P2, Taylor-Ashe : provisions", x$provision,
               c(0, 94633.8145487895, 469511.29006424, 709637.820825461, 984888.639049735, 1419459.45766166,
                 2177640.62013554, 3920301.01195249, 4278972.26326164, 4625810.69442472))
verifier_mixte("P2, Taylor-Ashe : écarts-types", x$ecart_type,
               c(0, 75535.0407574893, 121698.561645424, 133548.853012079, 261406.449342685, 411009.703881053,
                 558316.858071189, 875327.511911358, 971257.806469942, 1363154.91173231))
verifier_mixte("P2, Taylor-Ashe : parts processus et estimation par survenance",
               c(x$ecart_type_processus, x$ecart_type_estimation),
               c(0, 48831.5853052027, 90524.3854423113, 102622.015948711, 227879.864360169, 366582.078668889,
                 500202.461321128, 785740.553133014, 895570.4015347, 1284881.66599478,
                 0, 57628.280026531, 81338.0325976527, 85463.5476882644, 128078.488346565, 185867.039259754,
                 248022.603193278, 385759.039130847, 375892.780622053, 455269.609978957))
verifier_mixte("P2, Taylor-Ashe : provision totale, écart-type total et ses parts",
               c(x$provision_totale, x$ecart_type_total, x$ecart_type_total_processus, x$ecart_type_total_estimation),
               c(18680855.6119243, 2447094.86083466, 1878291.79790749, 1568532.17366966))
d_ta <- diag_tri(t_ta)$diagnostics
verifier_mixte("P2, Taylor-Ashe : corrélation T et Var (dfCorTest) ; calendaire Z, E, Var (cyEffTest)",
               c(d_ta$correlation$T, d_ta$correlation$variance, d_ta$calendaire$Z, d_ta$calendaire$esperance,
                 d_ta$calendaire$variance),
               c(-0.163605442176871, 0.0357142857142857, 12, 12.5, 3.345703125))
verifier_egal("P2, Taylor-Ashe : calendaire, diagonales retenues 3 à 9 (la diagonale 2, à un seul élément classé, est écartée : L + S < 2)",
              d_ta$calendaire$diagonales[c("diagonale", "L", "S", "Z")],
              data.frame(diagonale = 3:9, L = c(2L, 3L, 2L, 3L, 1L, 3L, 6L), S = c(1L, 1L, 3L, 3L, 6L, 3L, 1L),
                         Z = c(1L, 1L, 2L, 3L, 1L, 3L, 1L)))
x <- cl(t_mo)
verifier_mixte("P3, Mortgage sans queue : facteurs et σ²", c(x$facteurs_retenus, x$sigma2),
               c(11.1042588487786, 4.0922734796473, 1.70791312625766, 1.27591993725113, 1.13891244485835,
                 1.06869674646338, 1.02633486234076, 1.02268293501541,
                 1787484.68220652, 977085.645662365, 193722.965183144, 42842.8359747221, 26961.5689364477,
                 5565.42302349253, 1259.76417159463, 285.154562615369))
verifier_mixte("P3, Mortgage sans queue : provisions et écarts-types", c(x$provision, x$ecart_type),
               c(0, 93357.5166190136, 265073.152568718, 834259.217636676, 1567708.97457798, 3696120.03550217,
                 3487293.75405739, 2956125.67892843, 1646791.81457909,
                 0, 60883.4329928123, 139670.269759489, 319019.648368501, 596210.286499506, 1037861.75656197,
                 1298251.31074378, 1806031.70028271, 2182258.42584926))
verifier_mixte("P3, Mortgage sans queue : provision totale, écart-type total et ses parts",
               c(x$provision_totale, x$ecart_type_total, x$ecart_type_total_processus, x$ecart_type_total_estimation),
               c(14546730.1444695, 3728870.2412578, 3168803.64252705, 1965491.47829373))
q_mo <- list(facteur = 1.05, ecart_type_estimation = 0.02, sigma = 71)
x <- cl(t_mo, q_mo)
verifier_mixte("P3, Mortgage avec la queue de Mack (1999) (1,05 ; 0,02 ; 71) : ultimes", x$ultimes,
               c(2047610.25, 4419573.39244996, 5888041.06019715, 8072571.37851851, 7577085.57330687, 10040732.1372773,
                 5714195.29176026, 3402595.01287485, 1742908.45530804))
verifier_mixte("P3, Mortgage avec queue : provisions (IBNR)", x$provision,
               c(97505.25, 303813.392449965, 545456.060197155, 1218667.37851851, 1928522.57330687, 4174250.13727728,
                 3759398.29176026, 3118154.01287485, 1729787.45530804))
verifier_mixte("P3, Mortgage avec queue : écarts-types, parts processus et estimation",
               c(x$ecart_type, x$ecart_type_processus, x$ecart_type_estimation),
               c(106544.089978797, 179976.576653969, 249707.566706179, 417857.027862768, 670156.028528584, 1127984.06052938,
                 1377496.23367859, 1901740.29102647, 2293436.80863921,
                 99148.7735930203, 150040.281216498, 194300.700029806, 313194.538853639, 550760.140946407, 924240.77289261,
                 1263115.79081199, 1823421.07920238, 2249282.93612154,
                 39002.1, 99395.5841904256, 156847.399845354, 276611.056479242, 381801.47946007, 646627.43100739,
                 549576.539528489, 540140.446952357, 447860.099242669))
verifier_mixte("P3, Mortgage avec queue : provision totale, écart-type total (4 053 667,668) et ses parts",
               c(x$provision_totale, x$ecart_type_total, x$ecart_type_total_processus, x$ecart_type_total_estimation),
               c(16875554.5516929, 4053667.66802943, 3362341.97330231, 2264261.03119686))

section("triangle, partie B : critère 2, recoupement par stats::glm(family = quasipoisson) (§ B.7)")

# Montage du § B.7 : incréments observés ; lignes et colonnes de total observé nul retirées, leurs
# incréments futurs valant 0 (résultat exact : maximum de vraisemblance à la frontière) ; formule
# y ~ i + j ; glm.control(epsilon = 1e-12, maxit = 100). Tolérance : 1e-10 mixte, celle de l'ADR
# 0011, point 8 (seuil déclaré, jugement d'expert) ; mesuré à la consultation 0b-2 : écart mixte
# maximal par survenance de 3,8e-15 (Taylor-Ashe) avec epsilon = 1e-12, mais 1,5e-10 avec
# l'epsilon par défaut (1e-8), qui franchirait le seuil : l'epsilon fait partie de la déclaration.
# Recoupe les provisions de Chain Ladder E1 (queue (1, 0, 0)), non les σ² ni l'écart-type.
recoupement_glm <- function(C) {
  n <- nrow(C)
  inc <- cbind(C[, 1L], C[, -1L, drop = FALSE] - C[, -n, drop = FALSE])
  obs <- which(!is.na(inc), arr.ind = TRUE)
  d <- data.frame(y = inc[obs], i = obs[, 1L], j = obs[, 2L])
  li <- which(tapply(d$y, factor(d$i, levels = seq_len(n)), sum) > 0)
  lj <- which(tapply(d$y, factor(d$j, levels = seq_len(n)), sum) > 0)
  d <- d[d$i %in% li & d$j %in% lj, , drop = FALSE]
  d$i <- factor(d$i, levels = li)
  d$j <- factor(d$j, levels = lj)
  g <- stats::glm(y ~ i + j, family = stats::quasipoisson(), data = d,
                  control = stats::glm.control(epsilon = 1e-12, maxit = 100))
  fut <- expand.grid(i = li, j = lj)
  fut <- fut[fut$i + fut$j > n + 1L, , drop = FALSE]
  prov <- numeric(n)
  if (nrow(fut) > 0L) {
    p <- stats::predict(g, newdata = data.frame(i = factor(fut$i, levels = li), j = factor(fut$j, levels = lj)),
                        type = "response")
    for (k in seq_len(nrow(fut))) prov[fut$i[k]] <- prov[fut$i[k]] + p[[k]]
  }
  list(provision = prov, converge = g$converged)
}
t_v1p <- tronquer(tri("V1", "an"), 2L)
t_j2p <- tronquer(tri("J2", "an"), 3L)
T3 <- mat(list(c(0, 2, 2), c(4, 6), 3))
t_t3 <- triangle_matrice(T3, c("a", "b", "c"))
for (cas in list(list("Taylor-Ashe", t_ta), list("V1 tronqué (sans 2016)", t_v1p), list("J2 tronqué (2020-2024)", t_j2p),
                 list("T3 (cellule B.2)", t_t3))) {
  x <- cl(cas[[2L]])
  g <- recoupement_glm(matrix(as.numeric(cas[[2L]]$cumule), nrow(cas[[2L]]$cumule)))
  verifier_egal(paste0("glm : ", cas[[1L]], " : convergence atteinte, Chain Ladder déterminé"),
                list(g$converge, anyNA(x$provision)), list(TRUE, FALSE))
  verifier_mixte(paste0("glm : ", cas[[1L]], " : provisions par survenance du glm égales à Chain Ladder E1"),
                 g$provision, unname(x$provision))
  verifier_mixte(paste0("glm : ", cas[[1L]], " : provision totale (somme commune des provisions du glm)"),
                 ns$somme_montants(g$provision)$montant, x$provision_totale)
}
verifier_egal("glm : J2 tronqué, E1 : provision 2024 = 2 (E2 donnerait 0) ; T3 : provisions 0, 0, 3 (E2 donnerait 1,5)",
              list(unname(cl(t_j2p)$provision), unname(cl(t_t3)$provision)), list(c(0, 0, 0, 0, 2), c(0, 0, 3)))

section("triangle, partie B : critère 3, cas dégénérés et motifs (§ B.2, § B.4, § B.5, § B.10, P4 à P8)")

x <- cl(tri("V1", "an"))
verifier_egal("P4, V1 (2025-12-31) : 2016 ultime 0 (diagonale_nulle) ; 2017 à 2025 facteur_non_defini (8-9) ; total provision_non_determinee ; σ²_7 variance_non_definie (m = 1) ; total de l'écart-type ecart_type_non_determine",
              list(motifs_cl(x), x$signalements$signalement, x$signalements$elements, unname(x$ultimes[1L]),
                   unname(is.na(x$ultimes[-1L])), x$provision_totale),
              list(c("somme_colonne_nulle | facteurs_retenus | colonne | 8-9", "somme_colonne_nulle | sigma2 | colonne | 8-9",
                     paste0("facteur_non_defini | ", c("ultimes", "provision", "ecart_type"), " | survenance | ",
                            paste(2017:2025, collapse = ";")),
                     paste0("provision_non_determinee | provision_totale | survenance | ", paste(2017:2025, collapse = ";")),
                     "variance_non_definie | sigma2 | colonne | 7-8",
                     paste0("ecart_type_non_determine | ecart_type_total | survenance | ", paste(2017:2025, collapse = ";"))),
                   c("diagonale_nulle", "facteur_sur_une_survenance"), c("2016", "7-8"), 0, rep(TRUE, 9L), NA_real_))
verifier_mixte("P4, V1 : f_0 = 25/23, f_1 à f_7 = 1 ; σ²_0 = 0,0942028985507247, σ²_1 à σ²_6 = 0 (§ B.5)",
               c(x$facteurs_retenus[1:8], x$sigma2[1:7]), c(25 / 23, rep(1, 7L), 0.0942028985507247, rep(0, 6L)))
verifier_egal("P4, V1 : base des facteurs (S_d, m_d, c_d) ; f_8 et σ²_8 NA (jamais NaN, Inf ni 1 d'office)",
              list(x$base_facteurs$somme, x$base_facteurs$positives, x$base_facteurs$nulles_puis_positives,
                   unname(x$facteurs_retenus[9L]), unname(x$sigma2[8:9]), any(is.nan(unlist(x[c("facteurs_retenus", "sigma2", "ultimes")])))),
              list(c(23, 20, 17, 14, 9, 6, 2, 1, 0), c(8L, 7L, 6L, 5L, 4L, 3L, 2L, 1L, 0L), rep(0L, 9L), NA_real_,
                   c(NA_real_, NA_real_), FALSE))
x <- cl(t_v1p)
verifier_mixte("P5, V1 sans 2016, queue (1, 0, 0) : provisions (2025 = 0,434782608695652, autres 0), écarts-types (2025 = 0,757237708847138)",
               c(x$provision, x$ecart_type), c(rep(0, 8L), 0.434782608695652, rep(0, 8L), 0.757237708847138))
verifier_mixte("P5, V1 sans 2016 : σ²_7 extrapolé à 0 (convention de § B.1 : σ²_5 = 0) ; total et écart-type total",
               c(x$sigma2[8L], x$provision_totale, x$ecart_type_total), c(0, 0.434782608695652, 0.757237708847138))
verifier_egal("P5, V1 sans 2016 : origine extrapole du dernier σ², aucun motif",
              list(unname(x$origine_sigma2[8L]), nrow(x$motifs)), list("extrapole", 0L))
x <- cl(tronquer(tri("V2", "an"), 2L))
verifier_mixte("P5, V2 sans 2016 : provision totale 0,555555555555555, écart-type total 0,806672278319426",
               c(x$provision_totale, x$ecart_type_total), c(0.555555555555555, 0.806672278319426))
x <- cl(tk("A3", "an"))
verifier_egal("P6, K à 2025-12-31 : f_0 = 2, f_1 = 1 (E1) ; 2-3 à 7-8 somme_colonne_nulle ; 2023 et 2024 facteur_non_defini ; cellule (2023, 0-1) hypothese_mack_contredite (σ²_0, écarts-types et total) ; σ²_1 variance_non_definie",
              list(unname(x$facteurs_retenus), motifs_cl(x)),
              list(c(2, 1, rep(NA_real_, 6L)),
                   c("somme_colonne_nulle | facteurs_retenus | colonne | 2-3;3-4;4-5;5-6;6-7;7-8",
                     "somme_colonne_nulle | sigma2 | colonne | 2-3;3-4;4-5;5-6;6-7;7-8",
                     "facteur_non_defini | ultimes | survenance | 2023;2024", "facteur_non_defini | provision | survenance | 2023;2024",
                     "provision_non_determinee | provision_totale | survenance | 2023;2024",
                     "hypothese_mack_contredite | sigma2 | cellule | 2023/0-1",
                     "hypothese_mack_contredite | ecart_type | cellule | 2023/0-1",
                     "hypothese_mack_contredite | ecart_type_total | cellule | 2023/0-1",
                     "variance_non_definie | sigma2 | colonne | 1-2")))
verifier_egal("P6, K à 2025-12-31 : écarts-types de toutes les survenances (diagonales nulles comprises) et total NA (§ B.2, (ii))",
              list(unname(x$ecart_type), x$ecart_type_total), list(rep(NA_real_, 9L), NA_real_))
x <- cl(tk("A1", "an"))
verifier_egal("P6, K à 2024-12-31 : tous les facteurs non définis (somme_colonne_nulle ; ligne 2023 = 0 3, S_0 = 0)",
              list(unname(x$facteurs_retenus), x$motifs$motif[1:2], x$motifs$elements[1L]),
              list(rep(NA_real_, 7L), c("somme_colonne_nulle", "somme_colonne_nulle"), "0-1;1-2;2-3;3-4;4-5;5-6;6-7"))
for (cas in list(list("K à 2025-01-01", tk("A2", "an")), list("C2", tri("C2", "an")), list("C4 (trimestriel)", tri("C4", "trimestre")))) {
  x <- cl(cas[[2L]])
  d <- diag_tri(cas[[2L]])
  verifier_egal(paste0("P6, diagonale partielle (§ B.4, M894) : ", cas[[1L]], " : Chain Ladder, résidus et deux tests rendent diagonale_partielle, sans calcul ; facteurs individuels rendus"),
                list(motifs_cl(x), all(is.na(unlist(x[c("facteurs_retenus", "ultimes", "provision", "ecart_type")]))),
                     x$provision_totale, nrow(x$signalements), d$diagnostics$motifs$motif, d$diagnostics$motifs$grandeur,
                     is.null(d$diagnostics$residus$valeurs), is.matrix(d$facteurs_individuels$valeurs)),
                list("diagonale_partielle | tout | triangle | ", TRUE, NA_real_, 0L, rep("diagonale_partielle", 3L),
                     c("residus", "correlation", "calendaire"), TRUE, TRUE))
}
f_k <- diag_tri(tk("A2", "an"))$facteurs_individuels
n_k <- nrow(f_k$causes)
verifier_egal("P6, K à 2025-01-01 : facteurs individuels, cause diagonale_partielle sur les cellules dont le numérateur est sur la dernière diagonale (i + d + 1 = n - 1), et seulement sur elles",
              list(f_k$causes[cbind(n_k - seq_len(n_k - 1L), seq_len(n_k - 1L))], sum(f_k$causes == "diagonale_partielle"),
                   f_k$causes["2023", "0-1"], unname(f_k$valeurs["2023", "1-2"]), f_k$statut),
              list(rep("diagonale_partielle", n_k - 1L), n_k - 1L, "base_nulle_puis_positive", 1, "exact"))
x <- cl(tronquer(tk("A3", "an"), 7L))
verifier_egal("P6, K tronqué en tête (3 x 3) : provisions 0, 0, 0 ; écart-type hypothese_mack_contredite",
              list(unname(x$provision), x$provision_totale, unname(x$ecart_type), x$motifs$motif[x$motifs$grandeur == "ecart_type"]),
              list(c(0, 0, 0), 0, rep(NA_real_, 3L), "hypothese_mack_contredite"))
x <- cl(t_j2p)
verifier_egal("P7, J2 tronqué (2020-2024), E1 : f_0 = 3, provision 2024 = 2, total 2 ; écart-type hypothese_mack_contredite ; signalement facteur_sur_une_survenance (S_0 = 1)",
              list(unname(x$facteurs_retenus[1L]), x$base_facteurs$somme[1L], unname(x$provision), x$provision_totale,
                   x$motifs$motif, x$signalements$signalement, x$signalements$elements),
              list(3, 1, c(0, 0, 0, 0, 2), 2, rep("hypothese_mack_contredite", 3L), c("diagonale_nulle", "facteur_sur_une_survenance"),
                   c("2022;2023", "0-1;3-4")))
x <- cl(tri("J1", "an"))
verifier_egal("J1 (§ B.5) : 5-6 et 6-7 non définis ; 2020, 2021, 2024 facteur_non_defini ; diagonale_nulle 2018, 2019, 2022, 2023, 2025 ; cellule (2020, 0-1) ; f_0 = 2 (S_0 = 2, m_0 = 2) ; 4-5 variance_non_definie (m = 1)",
              list(x$motifs$elements[1L], x$motifs$elements[3L], x$signalements$elements[1L], x$motifs$elements[x$motifs$motif == "hypothese_mack_contredite"][1L],
                   unname(x$facteurs_retenus[1L]), x$base_facteurs$somme[1L], x$base_facteurs$positives[1L],
                   x$motifs$elements[x$motifs$motif == "variance_non_definie"]),
              list("5-6;6-7", "2020;2021;2024", "2018;2019;2022;2023;2025", "2020/0-1", 2, 2, 2L, "4-5"))
x <- cl(tri("C1", "an"))
verifier_egal("C1 (§ B.5) : 1-2 à 7-8 non définis ; 2024 facteur_non_defini ; 8 lignes à diagonale nulle ; f_0 = 1 (m_0 = 1)",
              list(x$motifs$elements[1L], x$motifs$elements[3L], length(strsplit(x$signalements$elements[1L], ";")[[1L]]),
                   unname(x$facteurs_retenus[1L]), x$base_facteurs$positives[1L]),
              list("1-2;2-3;3-4;4-5;5-6;6-7;7-8", "2024", 8L, 1, 1L))
x <- cl(tronquer(tri("C1", "an"), 8L))
verifier_egal("C1 tronqué (2 x 2) : écarts-types 0 bien que extrapolation_impossible s'applique à σ²_0 (règle de lecture, § B.5)",
              list(unname(x$ecart_type), x$ecart_type_total, motifs_cl(x)), list(c(0, 0), 0, "extrapolation_impossible | sigma2 | colonne | 0-1"))
verifier_egal("P8, T3 : provisions 0, 0, 3 (E1) ; f_0 = 2 ; écart-type hypothese_mack_contredite ; σ²_1 extrapolation_impossible (n < 4)",
              list(unname(cl(t_t3)$provision), unname(cl(t_t3)$facteurs_retenus[1L]), motifs_cl(cl(t_t3))),
              list(c(0, 0, 3), 2, c("hypothese_mack_contredite | sigma2 | cellule | a/0-1", "hypothese_mack_contredite | ecart_type | cellule | a/0-1",
                                    "hypothese_mack_contredite | ecart_type_total | cellule | a/0-1",
                                    "extrapolation_impossible | sigma2 | colonne | 1-2")))
# variance_non_definie et extrapolation_impossible lus par une survenance (motifs 8 et 9) ;
# écart-type total ecart_type_non_determine (motif 10)
x <- cl(triangle_matrice(mat(list(c(1, 2, 3, 3), c(0, 0, 0), c(1, 2), 1)), c("a", "b", "c", "d")))
verifier_egal("motifs 8 et 10 : 4 x 4, σ²_1 sur une seule ligne positive (m = 1, d = 1 <= n - 3) lu par c et d : variance_non_definie (σ² et écarts-types), total ecart_type_non_determine ; σ²_2 extrapolation_impossible (σ²_1 non estimé), lu par aucune survenance à Ĉ > 0 ; σ²_0 estimé, nul",
              list(motifs_cl(x), unname(x$sigma2[1L]), unname(x$origine_sigma2), unname(x$ecart_type[1:2])),
              list(c("variance_non_definie | sigma2 | colonne | 1-2", "variance_non_definie | ecart_type | survenance | c;d",
                     "extrapolation_impossible | sigma2 | colonne | 2-3",
                     "ecart_type_non_determine | ecart_type_total | survenance | c;d"),
                   0, c("estime", "non_defini", "non_defini"), c(0, 0)))
x <- cl(triangle_matrice(mat(list(c(2, 4), 3)), c("a", "b")))
verifier_egal("n = 2 : σ²_0 extrapolation_impossible (n < 4), lu par b ; a entièrement développée, écart-type 0",
              list(unname(x$ecart_type), unname(x$provision), motifs_cl(x)),
              list(c(0, NA_real_), c(0, 3), c("extrapolation_impossible | sigma2 | colonne | 0-1",
                                               "extrapolation_impossible | ecart_type | survenance | b",
                                               "ecart_type_non_determine | ecart_type_total | survenance | b")))
q_t <- list(facteur = 1.1, ecart_type_estimation = 0.05, sigma = 0.3)
x <- cl(triangle_matrice(matrix(7, 1L, 1L), "a"), q_t)
verifier_mixte("n = 1 (§ B.5) : ultime = C x f_ult = 7,7 ; erreur des seuls termes de queue (√(7 x 0,09 + 49 x 0,0025))",
               c(x$ultimes, x$provision, x$ecart_type, x$ecart_type_total), c(7.7, 0.7, sqrt(7 * 0.09 + 49 * 0.0025), sqrt(7 * 0.09 + 49 * 0.0025)))
verifier_egal("n = 1 : aucun facteur, aucun motif ; diagnostics : diagnostic_triangle_trop_court (corrélation et calendaire)",
              list(length(x$facteurs_retenus), nrow(x$motifs), diag_tri(triangle_matrice(matrix(7, 1L, 1L), "a"))$diagnostics$motifs$motif),
              list(0L, 0L, rep("diagnostic_triangle_trop_court", 2L)))
# montant_non_fini (motif 6) : cumulés réels proches du plus grand double, queue 8 : chaque
# provision (7e307, 7e307, 1,5e308) est finie, leur somme commune ne l'est pas ; la cellule B.2
# (a, 0-1) rend l'écart-type non déterminé sans calcul (Ĉ² déborderait)
t_grand <- triangle_matrice(mat(list(c(0, 1, 1), c(1, 1), 1)), c("a", "b", "c"))
t_grand$cumule <- mat(list(c(0, 1e307, 1e307), c(1e307, 1e307), 1e307))
x <- cl(t_grand, list(facteur = 8, ecart_type_estimation = 0, sigma = 0))
verifier_egal("montant_non_fini (motif 6) : provisions finies (7e307, 7e307, 1,5e308), somme commune non finie : provision totale NA, motif montant_non_fini",
              list(all(is.finite(x$provision)), x$provision_totale, motifs_cl(x)[1L]),
              list(TRUE, NA_real_, "montant_non_fini | provision_totale | triangle | "))
# débordement de la projection et de l'erreur (motif 6, § B.5, erratum 1.1.4, M923) : triangle
# de nombres valide de n périodes, ligne i (à partir de 1) à 1 jusqu'à la colonne n - i, puis
# 1e5 sur la diagonale (cas d'actuary-approfondi) ; décomptes mesurés par le package le
# 29/11/2026 (plus petits n : écart-type en motif 6 dès n = 41, ultime en motif 6 dès n = 90)
tri_deborde <- function(n) {
  C <- matrix(NA_real_, n, n)
  for (i in seq_len(n)) {
    k <- n + 1L - i
    C[i, seq_len(k)] <- 1
    C[i, k] <- if (k > 1L) 1e5 else 1
  }
  triangle_matrice(C, sprintf("s%03d", seq_len(n)))
}
elements_motif <- function(x, motif, grandeur) {
  e <- x$motifs$elements[x$motifs$motif == motif & x$motifs$grandeur == grandeur]
  if (length(e) == 0L) character(0) else strsplit(e, ";", fixed = TRUE)[[1L]]
}
jamais_nan_inf <- function(x) {
  v <- unlist(x[c("facteurs_retenus", "sigma2", "ultimes", "provision", "ecart_type", "ecart_type_processus", "ecart_type_estimation",
                  "provision_totale", "ecart_type_total", "ecart_type_total_processus", "ecart_type_total_estimation")])
  !any(is.nan(v) | is.infinite(v))
}
x <- cl(tri_deborde(60L))
verifier_egal("débordement, n = 60 : aucune erreur ; facteurs et σ² finis ; ultimes finis ; écart-type en montant_non_fini (P ou E non fini) pour 21 survenances (s040 à s060), parts NA ; écart-type total ecart_type_non_determine (ces 21) ; jamais NaN ni Inf",
              list(all(is.finite(x$facteurs_retenus)), all(is.finite(x$sigma2)), all(is.finite(x$ultimes)), is.finite(x$provision_totale),
                   motifs_cl(x)[1L], elements_motif(x, "montant_non_fini", "ecart_type"),
                   all(is.na(x$ecart_type_processus[40:60])), elements_motif(x, "ecart_type_non_determine", "ecart_type_total"),
                   x$motifs$motif, jamais_nan_inf(x)),
              list(TRUE, TRUE, TRUE, TRUE, paste0("montant_non_fini | ecart_type | survenance | ", paste(sprintf("s%03d", 40:60), collapse = ";")),
                   sprintf("s%03d", 40:60), TRUE, sprintf("s%03d", 40:60), c("montant_non_fini", "ecart_type_non_determine"), TRUE))
x <- cl(tri_deborde(120L))
verifier_egal("débordement, n = 120 : Ĉ non fini pour 32 survenances (s089 à s120) : ultime, provision et écart-type en montant_non_fini ; provision totale montant_non_fini (portée survenance) ; écart-type en motif 6 pour 81 survenances ; total ecart_type_non_determine ; jamais NaN ni Inf",
              list(elements_motif(x, "montant_non_fini", "ultimes"), elements_motif(x, "montant_non_fini", "provision"),
                   elements_motif(x, "montant_non_fini", "provision_totale"), length(elements_motif(x, "montant_non_fini", "ecart_type")),
                   all(is.na(x$ultimes[89:120])), all(is.finite(x$ultimes[1:88])), x$provision_totale,
                   x$motifs$motif[x$motifs$grandeur == "ecart_type_total"], jamais_nan_inf(x)),
              list(sprintf("s%03d", 89:120), sprintf("s%03d", 89:120), sprintf("s%03d", 89:120), 81L, TRUE, TRUE, NA_real_,
                   "ecart_type_non_determine", TRUE))
# débordement du seul total de l'écart-type (motif 6, portée triangle ; constat M1 de l'audit de la
# reprise, M929) : 5 x 5, cumulés à 1e154, queue (1 ; 1,2 ; 0) : chaque écart-type vaut 1,2e154
# (fini), TE = (5e154)² x 1,44 ne l'est pas
t_et <- triangle_matrice(mat(list(rep(1, 5), rep(1, 4), rep(1, 3), rep(1, 2), 1)), sprintf("s%d", 1:5))
t_et$cumule <- mat(list(rep(1e154, 5), rep(1e154, 4), rep(1e154, 3), rep(1e154, 2), 1e154))
x <- cl(t_et, list(facteur = 1, ecart_type_estimation = 1.2, sigma = 0))
verifier_egal("montant_non_fini (motif 6) de l'écart-type total : écarts-types de survenance finis (1,2e154), total NA, seul motif montant_non_fini portée triangle ; jamais NaN ni Inf",
              list(all(is.finite(x$ecart_type)), x$ecart_type_total, motifs_cl(x), jamais_nan_inf(x)),
              list(TRUE, NA_real_, "montant_non_fini | ecart_type_total | triangle | ", TRUE))
# terme reporté nul sous une queue extrême (#247, M914) : P = E = 0 ne se multiplie pas par
# f_ult², qui déborde (0 x Inf rendait NaN, puis montant_non_fini) ; la valeur exacte est 0
q_200 <- list(facteur = 1e200, ecart_type_estimation = 0, sigma = 0)
x <- cl(triangle_matrice(mat(list(c(1, 2, 4, 4), c(2, 4, 8), c(1, 2), 0)), sprintf("s%d", 1:4)), q_200)
verifier_egal("terme reporté nul, queue (1e200, 0, 0) : développement proportionnel (σ² nuls), diagonale nulle de s4 : écarts-types 0 (parts 0), écart-type total 0, aucun motif",
              list(unname(x$ecart_type), unname(x$ecart_type_processus), unname(x$ecart_type_estimation), x$ecart_type_total,
                   nrow(x$motifs)),
              list(rep(0, 4L), rep(0, 4L), rep(0, 4L), 0, 0L))
x <- cl(triangle_matrice(mat(list(c(1, 2, 2), c(1, 2), 0)), sprintf("s%d", 1:3)), q_200)
x2 <- cl(triangle_matrice(mat(list(c(1, 2, 2), c(1, 2), 1)), sprintf("s%d", 1:3)),
         list(facteur = 1e160, ecart_type_estimation = 0, sigma = 0))
verifier_egal("terme reporté nul : s1 entièrement développée et s3 de diagonale nulle sous (1e200, 0, 0), s1 sous (1e160, 0, 0) : écart-type 0, sans montant_non_fini ; s2 (σ² de 1-2 non extrapolable) reste en extrapolation_impossible",
              list(unname(x$ecart_type), motifs_cl(x), unname(x2$ecart_type), motifs_cl(x2)),
              list(c(0, NA, 0), c("extrapolation_impossible | sigma2 | colonne | 1-2", "extrapolation_impossible | ecart_type | survenance | s2",
                                  "ecart_type_non_determine | ecart_type_total | survenance | s2"),
                   c(0, NA, NA), c("extrapolation_impossible | sigma2 | colonne | 1-2", "extrapolation_impossible | ecart_type | survenance | s2;s3",
                                   "ecart_type_non_determine | ecart_type_total | survenance | s2;s3")))
# triangle non déterminé (motif 1)
x <- cl(t_nd)
d <- diag_tri(t_nd)
verifier_egal("triangle non_determine (motif 1, D03g de DOK1) : Chain Ladder et diagnostics rendent triangle_non_determine, sans calcul",
              list(motifs_cl(x), all(is.na(x$ultimes)), length(x$ultimes), x$provision_totale, d$diagnostics$motifs$motif,
                   is.null(d$facteurs_individuels$valeurs)),
              list("triangle_non_determine | tout | triangle | ", TRUE, 10L, NA_real_, "triangle_non_determine", TRUE))
# préconditions : erreurs internes
erreur_interne <- function(f) tryCatch({ f(); "aucune erreur" }, error = function(e) startsWith(conditionMessage(e), "erreur interne de provie"))
verifier_egal("queue obligatoire (§ B.3) : argument sans valeur par défaut, son absence est une erreur",
              list(identical(formals(ns$chain_ladder)$queue, quote(expr = )),
                   tryCatch({ ns$chain_ladder(t_raa, tete_sans_unite = "arreter"); FALSE }, error = function(e) TRUE)),
              list(TRUE, TRUE))
verifier_egal("queue contrainte (§ B.3) : incomplète, facteur 0, écart-type d'estimation négatif, non fini, sigma négatif, liste sans noms ; objet d'une autre classe ; cumul négatif : erreurs internes",
              vapply(list(function() ns$chain_ladder(t_raa, list(facteur = 1, sigma = 0), "arreter"),
                          function() ns$chain_ladder(t_raa, list(facteur = 0, ecart_type_estimation = 0, sigma = 0), "arreter"),
                          function() ns$chain_ladder(t_raa, list(facteur = 1, ecart_type_estimation = -0.1, sigma = 0), "arreter"),
                          function() ns$chain_ladder(t_raa, list(facteur = Inf, ecart_type_estimation = 0, sigma = 0), "arreter"),
                          function() ns$chain_ladder(t_raa, list(facteur = 1, ecart_type_estimation = 0, sigma = -0.1), "arreter"),
                          function() ns$chain_ladder(t_raa, list(1, 0, 0), "arreter"),
                          function() ns$chain_ladder(unclass(t_raa), q1, "arreter"),
                          function() ns$diagnostiquer_triangle(unclass(t_raa)),
                          function() ns$chain_ladder(triangle_matrice(mat(list(c(1, -1), 1)), c("a", "b")), q1, "arreter")),
                     function(f) isTRUE(erreur_interne(f)), NA),
              rep(TRUE, 9L))
# triangle à zéro période de survenance : erreur interne nommée, non une erreur brute de R
t_zero <- t_raa
t_zero$survenance <- character(0)
t_zero$developpement <- integer(0)
t_zero$cumule <- matrix(0L, 0L, 0L)
t_zero$increments <- matrix(0L, 0L, 0L)
verifier_egal("triangle sans période de survenance (survenance vide, cumulé 0 x 0) : chain_ladder() et diagnostiquer_triangle() lèvent l'erreur interne nommée",
              list(erreur_interne(function() ns$chain_ladder(t_zero, q1, "arreter")), erreur_interne(function() ns$diagnostiquer_triangle(t_zero))),
              list(TRUE, TRUE))
# forme canonique de la queue : l'ordre des noms passé par l'appelant ne change pas l'objet rendu
verifier_egal("queue : deux appels aux noms permutés donnent des objets identical() ; queue rendue dans l'ordre facteur, ecart_type_estimation, sigma",
              list(identical(ns$chain_ladder(t_raa, list(sigma = 0.1, facteur = 1.03, ecart_type_estimation = 0.02), "arreter"),
                             ns$chain_ladder(t_raa, list(facteur = 1.03, ecart_type_estimation = 0.02, sigma = 0.1), "arreter")),
                   names(cl(t_raa, list(sigma = 0.1, facteur = 1.03, ecart_type_estimation = 0.02))$queue)),
              list(TRUE, c("facteur", "ecart_type_estimation", "sigma")))

section("triangle, partie B : critère 4, facteur de queue (§ B.3)")

x <- cl(t_v1p, list(facteur = 1.02, ecart_type_estimation = 0.01, sigma = 0.2))
verifier_mixte("P5, V1 sans 2016, queue (1,02 ; 0,01 ; 0,2) : ultimes 1,02 ; 1,02 ; 4,08 ; 3,06 ; 5,1 ; 3,06 ; 3,06 ; 5,1 ; 5,54347826086957",
               x$ultimes, c(1.02, 1.02, 4.08, 3.06, 5.1, 3.06, 3.06, 5.1, 5.54347826086957))
verifier_mixte("P5, V1 sans 2016, queue : écarts-types par survenance et total 1,380794544014 ; provision totale 1,04347826086956",
               c(x$ecart_type, x$ecart_type_total, x$provision_totale),
               c(0.200249843945008, 0.200249843945008, 0.401995024844836, 0.347706773014274, 0.45, 0.347706773014274,
                 0.347706773014274, 0.45, 0.903836080124792, 1.380794544014, 1.04347826086956))
verifier_mixte("queue, effet en dur : V1 sans 2016, survenance 2017 entièrement développée, ultime 1,02, provision 0,02",
               c(x$ultimes[1L], x$provision[1L]), c(1.02, 0.02))
x0 <- cl(t_raa)
xq <- cl(t_raa, list(facteur = 1.03, ecart_type_estimation = 0, sigma = 0))
verifier_egal("exclusion déclarée de l'incertitude de la queue (s_ult = σ_ult = 0) : ultimes et écarts-types de Mack (1993) multipliés par f_ult (RAA, 1,03, à 1e-12 relatif) ; queue (1, 0, 0) : Mack (1993) ; statut de la queue jugement_expert",
              list(max(abs(xq$ultimes / (x0$ultimes * 1.03) - 1)) < 1e-12, max(abs(xq$ecart_type[-1L] / (x0$ecart_type[-1L] * 1.03) - 1)) < 1e-12,
                   xq$queue, xq$statuts[["queue"]]),
              list(TRUE, TRUE, list(facteur = 1.03, ecart_type_estimation = 0, sigma = 0), "jugement_expert"))

section("triangle, partie B : critère 5, somme commune et survenance entièrement développée (§ B.1, § B.3)")

for (cas in list(list("RAA", t_raa, q1), list("Mortgage avec queue", t_mo, q_mo), list("V1 sans 2016 avec queue", t_v1p, list(facteur = 1.02, ecart_type_estimation = 0.01, sigma = 0.2)),
                 list("Taylor-Ashe", t_ta, q1))) {
  x <- cl(cas[[2L]], cas[[3L]])
  n <- nrow(cas[[2L]]$cumule)
  verifier_egal(paste0(cas[[1L]], " : provision totale identical() à somme_montants() des provisions par survenance ; première survenance : ultime identical() à la dernière diagonale x f_ult"),
                list(x$provision_totale, unname(x$ultimes[1L])),
                list(ns$somme_montants(x$provision)$montant, as.numeric(cas[[2L]]$cumule[1L, n]) * cas[[3L]]$facteur))
}
verifier_egal("Mortgage, ligne 1 entièrement développée : ultime = 1 950 105 x 1,05 (identical())",
              unname(cl(t_mo, q_mo)$ultimes[1L]), 1950105 * 1.05)

section("triangle, partie B : diagnostics (§ B.6) et statuts (§ B.8)")

d <- diag_tri(t_raa)
f_ind <- d$facteurs_individuels$valeurs
verifier_egal("facteurs individuels (RAA) : F[i, d] = C[i, d + 1] / C[i, d] sur les cellules observées, NA au-delà ; causes observe / non_observe",
              list(unname(f_ind[!is.na(f_ind)]), sum(d$facteurs_individuels$causes == "observe"), sum(d$facteurs_individuels$causes == "non_observe"),
                   dimnames(f_ind)),
              list(unlist(lapply(1:9, function(k) RAA[seq_len(10L - k), k + 1L] / RAA[seq_len(10L - k), k])), 45L, 45L,
                   list(survenance = as.character(1981:1990), facteur = ns$.libelles_facteurs(10L))))
x <- cl(t_raa)
r_att <- unlist(lapply(1:9, function(k) {
  i <- seq_len(10L - k)
  (RAA[i, k + 1L] - x$facteurs_retenus[[k]] * RAA[i, k]) / sqrt(RAA[i, k])
}))
std_8 <- d$diagnostics$residus$standardises[, 1:8]
verifier_egal("résidus (RAA, Mack 1994, p. 125) : (C[i, d + 1] - f_d C[i, d]) / √C[i, d] ; standardisés r / σ_d sur les colonnes 1 à 8 (σ² estimé et > 0), à 1e-12",
              list(max(abs(d$diagnostics$residus$valeurs[!is.na(d$diagnostics$residus$valeurs)] - r_att)) < 1e-12,
                   max(abs(std_8[!is.na(std_8)] - (r_att / sqrt(rep(x$sigma2, 9:1)))[1:44])) < 1e-12,
                   d$diagnostics$residus$statut, d$diagnostics$correlation$statut, d$diagnostics$calendaire$statut),
              list(TRUE, TRUE, "exact", "asymptotique", "asymptotique"))
verifier_egal("résidus (RAA, M915) : colonne 8-9 (σ² extrapolé) : résidu standardisé NA, cause variance_extrapolee, résidu brut 0 (1981)",
              list(unname(d$diagnostics$residus$standardises["1981", "8-9"]), unname(d$diagnostics$residus$causes["1981", "8-9"]),
                   unname(d$diagnostics$residus$valeurs["1981", "8-9"])),
              list(NA_real_, "variance_extrapolee", 0))
d <- diag_tri(t_v1p)
verifier_egal("résidus (V1 sans 2016) : causes variance_nulle là où σ²_d estimé = 0 (colonnes 2 à 7), variance_extrapolee en 7-8 (σ² extrapolé à 0, prioritaire, M915) ; résidu brut rendu, standardisé NA ; observe en colonne 0-1",
              list(unique(d$diagnostics$residus$causes[, "0-1"][d$facteurs_individuels$causes[, "0-1"] == "observe"]),
                   unique(as.vector(d$diagnostics$residus$causes[, 2:7][d$facteurs_individuels$causes[, 2:7] == "observe"])),
                   unname(d$diagnostics$residus$causes[d$facteurs_individuels$causes[, "7-8"] == "observe", "7-8"]),
                   all(is.na(d$diagnostics$residus$standardises[, 2:8])), all(d$diagnostics$residus$valeurs[, 2:8] == 0, na.rm = TRUE)),
              list("observe", "variance_nulle", "variance_extrapolee", TRUE, TRUE))
d <- diag_tri(tk("A3", "an"))
verifier_egal("K à 2025-12-31 : cellule (2023, 0-1) rendue comme diagnostic (cause base_nulle_puis_positive, § B.2 (iii)) ; résidus de la colonne 0-1 variance_non_definie (σ²_0 non défini) ; corrélation aucune_paire_informative, calendaire aucune_diagonale_informative",
              list(d$facteurs_individuels$causes["2023", "0-1"], unname(d$diagnostics$residus$causes["2024", "0-1"]),
                   d$diagnostics$motifs$motif, d$diagnostics$correlation$T),
              list("base_nulle_puis_positive", "variance_non_definie", c("aucune_paire_informative", "aucune_diagonale_informative"), NA_real_))
verifier_egal("diagnostics des triangles annuels V1, V2, K, J1, C1 : aucune_paire_informative et aucune_diagonale_informative (§ B.6)",
              lapply(list(tri("V1", "an"), tri("V2", "an"), tk("A3", "an"), tri("J1", "an"), tri("C1", "an")),
                     function(t1) diag_tri(t1)$diagnostics$motifs$motif),
              rep(list(c("aucune_paire_informative", "aucune_diagonale_informative")), 5L))
d_t <- diag_tri(tri("V1", "trimestre"))$diagnostics
d_m <- diag_tri(tri("V1", "mois"))$diagnostics
verifier_mixte("V1 trimestriel et mensuel : T = 0,53748384988657 (Var = 1/15) et T = -0,0454545454545455 (Var = 1/22) (§ B.6)",
               c(d_t$correlation$T, d_t$correlation$variance, d_m$correlation$T, d_m$correlation$variance),
               c(0.53748384988657, 1 / 15, -0.0454545454545455, 1 / 22))
verifier_egal("V1 trimestriel et mensuel : calendaire aucune_diagonale_informative",
              list(d_t$motifs$motif, d_m$motifs$motif), list("aucune_diagonale_informative", "aucune_diagonale_informative"))
# décomptes du § B.5 en trimestriel et en mensuel (V1)
decompte_b5 <- function(t1) {
  x <- cl(t1)
  n <- length(t1$survenance)
  fs <- ns$.facteurs_sigma2_triangle(matrix(as.numeric(t1$cumule), n, n))
  list(n = n, f_nd = unname(which(is.na(x$facteurs_retenus))) - 1L, b2 = if (length(fs$cellules_b2)) nrow(fs$cellules_b2) else 0L,
       col_b2 = unique(fs$cellules_b2[, 2L]) - 1L, var_nd = which(fs$motif_sigma2 %in% "variance_non_definie") - 1L,
       surv4 = sum(is.na(x$ultimes)), diag0 = sum(x$ultimes %in% 0))
}
verifier_egal("§ B.5, V1 trimestriel : n 40 ; facteurs non définis d = 35 à 38 ; 5 cellules B.2 (colonne 0-1) ; variances intérieures non définies d = 30 à 34 ; 23 survenances en facteur_non_defini ; 17 diagonales nulles",
              decompte_b5(tri("V1", "trimestre")), list(n = 40L, f_nd = 35:38, b2 = 5L, col_b2 = 0L, var_nd = 30:34, surv4 = 23L, diag0 = 17L))
verifier_egal("§ B.5, V1 mensuel : n 120 ; facteurs non définis d = 107 à 118 ; 19 cellules B.2 (colonnes d = 0, 1, 5) ; 15 variances intérieures non définies ; 26 survenances en facteur_non_defini ; 94 diagonales nulles",
              decompte_b5(tri("V1", "mois")), list(n = 120L, f_nd = 107:118, b2 = 19L, col_b2 = c(0L, 1L, 5L), var_nd = 92:106, surv4 = 26L, diag0 = 94L))
verifier_egal("statuts (§ B.8, M896) : fixés par la spécification, identiques quel que soit le triangle (RAA, V1, K non déterminé) ; écart-type qualifié « approximation sous le modèle de Mack »",
              list(cl(t_raa)$statuts, cl(tri("V1", "an"))$statuts, cl(t_nd)$statuts, cl(t_raa)$qualification_ecart_type),
              c(rep(list(c(facteurs_retenus = "exact", base_facteurs = "exact", sigma2 = "exact", sigma2_extrapole = "jugement_expert",
                           ultimes = "exact", provision = "exact", provision_totale = "exact", queue = "jugement_expert",
                           ecart_type = "approximation_numerique", ecart_type_total = "approximation_numerique")), 3L),
                list("approximation sous le mod\u00e8le de Mack")))
t1 <- tk("A3", "an")
a1 <- ns$chain_ladder(t1, q1, "arreter")
b1 <- ns$diagnostiquer_triangle(t1)
autres <- setdiff(names(t1), c("facteurs_individuels", "diagnostics"))
verifier_egal("fonctions pures : chain_ladder() n'ajoute que methodes, diagnostiquer_triangle() ne remplit que facteurs_individuels et diagnostics ; chain_ladder() ne dépend pas des diagnostics",
              list(setdiff(names(a1), names(t1)), identical(unclass(a1)[names(t1)], unclass(t1)), identical(names(b1), names(t1)),
                   identical(unclass(b1)[autres], unclass(t1)[autres]), identical(ns$chain_ladder(b1, q1, "arreter")$methodes, a1$methodes),
                   class(a1), class(b1)),
              list("methodes", TRUE, TRUE, TRUE, TRUE, "triangle_reconstitue", "triangle_reconstitue"))

# C1 : rangs constants (§ B.6) : la paire 0-1 / 1-2 a trois paires, F[., 0-1] = 2, 2, 2 : T_d non défini
d <- diag_tri(triangle_matrice(mat(list(c(1, 2, 3, 4, 5), c(2, 4, 5, 6), c(3, 6, 8), c(1, 2), 1)), c("a", "b", "c", "d", "e")))$diagnostics
verifier_egal("corrélation, rangs constants (§ B.6) : 5 x 5, facteurs 0-1 tous égaux à 2 sur les trois paires : T_d de 0-1 / 1-2 NA (m = 3), table rendue",
              list(identical(d$correlation$paires$T_d[1L], NA_real_), d$correlation$paires$paires[1L], d$correlation$paires$facteurs),
              list(TRUE, 3L, c("0-1 / 1-2", "1-2 / 2-3")))
# C2 : bornes du motif diagnostic_triangle_trop_court (n < 4 corrélation, n < 3 calendaire)
verifier_egal("diagnostic_triangle_trop_court aux bornes (§ B.5, motif 11) : n = 2, corrélation et calendaire ; n = 3, corrélation seule (calendaire : aucune_diagonale_informative) ; n = 4, aucun des deux",
              lapply(list(mat(list(c(1, 2), 1)), mat(list(c(1, 2, 3), c(1, 2), 1)), mat(list(c(1, 2, 3, 4), c(2, 3, 5), c(1, 3), 2))),
                     function(C) {
                       m <- diag_tri(triangle_matrice(C, letters[seq_len(nrow(C))]))$diagnostics$motifs
                       paste(m$motif, m$grandeur)
                     }),
              list(c("diagnostic_triangle_trop_court correlation", "diagnostic_triangle_trop_court calendaire"),
                   c("diagnostic_triangle_trop_court correlation", "aucune_diagonale_informative calendaire"),
                   character(0)))
# C4 : fausses alarmes nominales (§ B.6 : 50 % pour la corrélation, choix de Mack ; 5 % pour le calendaire)
verifier_egal("fausses alarmes nominales (§ B.6) : 0,5 (corrélation) et 0,05 (calendaire), aussi sous un motif",
              list(d_raa$correlation$fausse_alarme, d_raa$calendaire$fausse_alarme,
                   diag_tri(t_nd)$diagnostics$correlation$fausse_alarme, diag_tri(t_nd)$diagnostics$calendaire$fausse_alarme),
              list(0.5, 0.05, 0.5, 0.05))

section("triangle, partie B : format() et print() étendus au décompte des grandeurs déterminées de methodes (M911, M924)")

ligne_cl <- function(t1) format(ns$chain_ladder(t1, q1, "arreter"))[4L]
verifier_egal("format() : une ligne par méthode exécutée, décompte des grandeurs déterminées (provisions et écarts-types sur n, totaux, nombre de motifs) ; inchangé sans methodes (K au 2025-12-31 : 7/9, 0/9, 9 motifs ; RAA : 10/10, 10/10, 0 motif ; RAA à diagonale partielle : 0/10, 0/10, 1 motif)",
              list(format(ns$chain_ladder(t_rec, q1, "arreter")), format(ns$diagnostiquer_triangle(t_rec)), length(format(t_rec)),
                   ligne_cl(t_raa), ligne_cl(triangle_matrice(RAA, as.character(1981:1990), fin = FALSE))),
              list(c(format(t_rec), "  m\u00e9thode chain_ladder : provisions d\u00e9termin\u00e9es 7/9, \u00e9carts-types d\u00e9termin\u00e9s 0/9, provision totale non d\u00e9termin\u00e9e, \u00e9cart-type total non d\u00e9termin\u00e9, 9 motif(s)"),
                   format(t_rec), 3L,
                   "  m\u00e9thode chain_ladder : provisions d\u00e9termin\u00e9es 10/10, \u00e9carts-types d\u00e9termin\u00e9s 10/10, provision totale d\u00e9termin\u00e9e, \u00e9cart-type total d\u00e9termin\u00e9, 0 motif(s)",
                   "  m\u00e9thode chain_ladder : provisions d\u00e9termin\u00e9es 0/10, \u00e9carts-types d\u00e9termin\u00e9s 0/10, provision totale non d\u00e9termin\u00e9e, \u00e9cart-type total non d\u00e9termin\u00e9, 1 motif(s)"))
verifier_egal("print() : imprime format(x) avec la ligne des méthodes, objet rendu invisible",
              {
                t1 <- ns$chain_ladder(t_nd, q1, "arreter")
                vis <- NULL
                s1 <- utils::capture.output(vis <- withVisible(print(t1)))
                list(s1, identical(vis$value, t1), vis$visible)
              },
              list(utils::capture.output(cat(format(ns$chain_ladder(t_nd, q1, "arreter")), sep = "\n")), TRUE, FALSE))

# === B3b, rang 4a : survenances de tête sans unité (spécification de B3b, § D.1 et § D.17, rang 4a ; #259) ===

section("triangle, B3b rang 4a : tete_sans_unite de chain_ladder() (§ D.1, points 1 à 3 ; M899, M967)")

cl_r <- function(t1, queue = q1) ns$chain_ladder(t1, queue, "retirer")$methodes$chain_ladder
sans_champ <- function(x) x[setdiff(names(x), "tete_sans_unite")]
NOMS_CL <- c("facteurs_retenus", "base_facteurs", "sigma2", "origine_sigma2", "queue", "ultimes", "provision", "ecart_type",
             "ecart_type_processus", "ecart_type_estimation", "provision_totale", "ecart_type_total",
             "ecart_type_total_processus", "ecart_type_total_estimation", "motifs", "signalements", "statuts",
             "qualification_ecart_type")
verifier_egal("signature (§ D.1, point 1) : chain_ladder(triangle, queue, tete_sans_unite), troisième argument sans valeur par défaut",
              list(names(formals(ns$chain_ladder)), identical(formals(ns$chain_ladder)$tete_sans_unite, quote(expr = ))),
              list(c("triangle", "queue", "tete_sans_unite"), TRUE))
verifier_egal("valeur hors liste ou absente (§ D.17, rang 4a, point 5) : absente, \"Retirer\", NA, deux valeurs, 1, \"\" : erreurs internes",
              vapply(list(function() ns$chain_ladder(t_raa, q1), function() ns$chain_ladder(t_raa, q1, "Retirer"),
                          function() ns$chain_ladder(t_raa, q1, NA_character_), function() ns$chain_ladder(t_raa, q1, c("retirer", "arreter")),
                          function() ns$chain_ladder(t_raa, q1, 1), function() ns$chain_ladder(t_raa, q1, "")),
                     function(f) isTRUE(erreur_interne(f)), NA),
              rep(TRUE, 6L))
verifier_egal("champ tete_sans_unite sous les deux modes (§ D.1, point 3 (h) ; décision Q-155 (a)) : les 18 champs de B3 plus tete_sans_unite après queue (19 champs), valeur \"arreter\" sous arreter et \"retirer\" sous retirer, motif global compris (RAA, J2, K non déterminé, C2 à diagonale partielle)",
              lapply(list(t_raa, tri("J2", "an"), t_nd, tri("C2", "an")),
                     function(t1) list(names(cl(t1)), cl(t1)$tete_sans_unite, names(cl_r(t1)), cl_r(t1)$tete_sans_unite)),
              rep(list(list(append(NOMS_CL, "tete_sans_unite", after = 5L), "arreter", append(NOMS_CL, "tete_sans_unite", after = 5L),
                            "retirer")), 4L))
t_vide3 <- triangle_matrice(mat(list(c(0, 0, 0), c(0, 0), 0)), c("a", "b", "c"))
verifier_egal("retirer sans tête à retirer (première ligne porteuse d'une unité, ou triangle sans unité : h = 0, § D.1, point 3), triangle non déterminé, diagonale partielle : objet identical() à celui d'arreter hors du champ tete_sans_unite, qui vaut \"retirer\" ; aucun signalement tete_retiree (RAA, Taylor-Ashe, Mortgage sous queue, V1 sans 2016, sans unité, K non déterminé, C2)",
              lapply(list(list(t_raa, q1), list(t_ta, q1), list(t_mo, q_mo), list(t_v1p, q1), list(t_vide3, q1), list(t_nd, q1),
                          list(tri("C2", "an"), q1)),
                     function(a) {
                       r <- cl_r(a[[1L]], a[[2L]])
                       list(identical(sans_champ(r), sans_champ(cl(a[[1L]], a[[2L]]))), r$tete_sans_unite,
                            "tete_retiree" %in% r$signalements$signalement)
                     }),
              rep(list(list(TRUE, "retirer", FALSE)), 7L))
x <- cl_r(t_vide3)
verifier_egal("triangle sans unité sous retirer : provisions 0, provision totale 0, rien retiré",
              list(unname(x$provision), x$provision_totale, x$signalements$signalement), list(c(0, 0, 0), 0, "diagonale_nulle"))

section("triangle, B3b rang 4a : valeurs en dur sous retirer, J2, V1, V2, J1, C1, C2 (§ D.17, rang 4a, points 2 et 3 ; 1e-10)")

x <- cl_r(tri("J2", "an"))
verifier_egal("J2 (retirer) : provision 2024 = 2, autres 0 ; f₀ = 3 ; σ²_{3-4} = 0 ; total 2 (1e-10)",
              list(unname(x$provision)[7L], x$facteurs_retenus[["0-1"]], x$provision_totale),
              list(2, 3, 2), tolerance = 1e-10)
# zéros exacts par construction (diagonale nulle, tête retirée ou facteurs égaux à 1 ; σ² extrapolé de σ² nuls)
verifier_egal("J2 (retirer) : provisions 2018 à 2023 et σ²_{3-4} à 0 exact",
              list(unname(x$provision)[-7L], x$sigma2[["3-4"]]), list(rep(0, 6L), 0))
verifier_egal("J2 (retirer) : origine de σ²_{3-4} extrapole ; motifs : somme_colonne_nulle des colonnes 4-5 et 5-6 (§ D.1, point 3 (b)), puis le motif 7 seul (hypothese_mack_contredite, cellule 2020/0-1) ; écarts-types NA, lignes retirées comprises (e) ; tete_retiree = 2018;2019",
              list(x$origine_sigma2[["3-4"]], motifs_cl(x), all(is.na(c(x$ecart_type, x$ecart_type_total))),
                   x$signalements),
              list("extrapole",
                   c("somme_colonne_nulle | facteurs_retenus | colonne | 4-5;5-6", "somme_colonne_nulle | sigma2 | colonne | 4-5;5-6",
                     "hypothese_mack_contredite | sigma2 | cellule | 2020/0-1", "hypothese_mack_contredite | ecart_type | cellule | 2020/0-1",
                     "hypothese_mack_contredite | ecart_type_total | cellule | 2020/0-1"),
                   TRUE,
                   data.frame(signalement = c("diagonale_nulle", "facteur_sur_une_survenance", "tete_retiree"),
                              portee = c("survenance", "colonne", "survenance"),
                              elements = c("2018;2019;2022;2023", "0-1;3-4", "2018;2019"), stringsAsFactors = FALSE)))
x1 <- cl_r(tri("V1", "an"))
x2 <- cl_r(tri("V2", "an"))
verifier_egal("V1 (retirer) : provision totale 0.43478260869565233, écart-type total 0.75723770884713815, parts P (variance de processus) 0.47101449275362334 et E (variance d'estimation) 0.10239445494643984 ; V2 : 0.55555555555555536 et 0.80667227831942589 (1e-10)",
              c(x1$provision_totale, x1$ecart_type_total, x1$ecart_type_total_processus^2, x1$ecart_type_total_estimation^2,
                x2$provision_totale, x2$ecart_type_total),
              c(0.43478260869565233, 0.75723770884713815, 0.47101449275362334, 0.10239445494643984, 0.55555555555555536,
                0.80667227831942589), tolerance = 1e-10)
verifier_egal("V1 et V2 (retirer) : tete_retiree = 2016 ; motifs somme_colonne_nulle seuls (8-9 ; 7-8)",
              list(x1$signalements$elements[x1$signalements$signalement == "tete_retiree"], motifs_cl(x1),
                   x2$signalements$elements[x2$signalements$signalement == "tete_retiree"], motifs_cl(x2)),
              list("2016", c("somme_colonne_nulle | facteurs_retenus | colonne | 8-9", "somme_colonne_nulle | sigma2 | colonne | 8-9"),
                   "2016", c("somme_colonne_nulle | facteurs_retenus | colonne | 7-8", "somme_colonne_nulle | sigma2 | colonne | 7-8")))
xj <- cl_r(tri("J1", "an"))
xc <- cl_r(tri("C1", "an"))
xd <- cl_r(tri("C2", "an"))
verifier_egal("J1 (retirer) : provision totale 0, tete_retiree 2018;2019 ; C1 : provision totale 0, écarts-types par survenance et total 0, tete_retiree 2017 à 2023 ; C2 : diagonale_partielle seul, rien calculé ni retiré",
              list(xj$provision_totale, xj$signalements$elements[xj$signalements$signalement == "tete_retiree"],
                   xc$provision_totale, unname(xc$ecart_type), xc$ecart_type_total,
                   xc$signalements$elements[xc$signalements$signalement == "tete_retiree"],
                   motifs_cl(xd), nrow(xd$signalements), all(is.na(xd$provision))),
              list(0, "2018;2019", 0, rep(0, 9L), 0, "2017;2018;2019;2020;2021;2022;2023",
                   "diagonale_partielle | tout | triangle | ", 0L, TRUE))

section("triangle, B3b rang 4a : identités du replacement (§ D.1, point 3, (a) à (f)) ; n' = 1")

# h + 1 = première ligne porteuse d'une unité (indices à partir de 1) : J1, J2 3 ; C1 8 ; V1, V2 2
cas_4a <- list(J1 = 3L, J2 = 3L, C1 = 8L, V1 = 2L, V2 = 2L)
verifier_egal("(a) à (c) : facteurs et base identical() au triangle entier (arreter) ; σ² et origines identical() hors de la colonne n' - 2 ; colonne n' - 2 : 0 extrapole (J1 4-5, J2 3-4, V1 7-8, V2 6-7), NA non_defini (C1 0-1, extrapolation_impossible) ; colonnes d >= n' - 1 : facteur NA, base (0, 0, 0)",
              lapply(names(cas_4a), function(c1) {
                t1 <- tri(c1, "an")
                a <- cl(t1)
                r <- cl_r(t1)
                np <- length(t1$survenance) - cas_4a[[c1]] + 1L
                j <- np - 1L
                hors <- setdiff(seq_along(r$sigma2), j)
                nul <- seq_along(r$sigma2) >= np
                list(identical(a$facteurs_retenus, r$facteurs_retenus), identical(a$base_facteurs, r$base_facteurs),
                     identical(a$sigma2[hors], r$sigma2[hors]), identical(a$origine_sigma2[hors], r$origine_sigma2[hors]),
                     names(r$sigma2)[j], unname(r$sigma2[j]), unname(r$origine_sigma2[j]),
                     all(is.na(r$facteurs_retenus[nul])), all(r$base_facteurs$somme[nul] == 0), all(r$base_facteurs$positives[nul] == 0L),
                     all(r$base_facteurs$nulles_puis_positives[nul] == 0L))
              }),
              list(list(TRUE, TRUE, TRUE, TRUE, "4-5", 0, "extrapole", TRUE, TRUE, TRUE, TRUE),
                   list(TRUE, TRUE, TRUE, TRUE, "3-4", 0, "extrapole", TRUE, TRUE, TRUE, TRUE),
                   list(TRUE, TRUE, TRUE, TRUE, "0-1", NA_real_, "non_defini", TRUE, TRUE, TRUE, TRUE),
                   list(TRUE, TRUE, TRUE, TRUE, "7-8", 0, "extrapole", TRUE, TRUE, TRUE, TRUE),
                   list(TRUE, TRUE, TRUE, TRUE, "6-7", 0, "extrapole", TRUE, TRUE, TRUE, TRUE)))
verifier_egal("(e) et (f) : lignes retirées à ultime et provision 0, écarts-types 0 (NA sous une cellule B.2 : J1, J2) ; lignes gardées et totaux identical() au calcul arreter sur le sous-triangle tronqué en tête ; signalements du sous-triangle, diagonale_nulle étendue aux lignes retirées, puis tete_retiree",
              lapply(names(cas_4a), function(c1) {
                t1 <- tri(c1, "an")
                r <- cl_r(t1)
                s <- cl(tronquer(t1, cas_4a[[c1]]))
                ret <- seq_len(cas_4a[[c1]] - 1L)
                g <- c("ultimes", "provision", "ecart_type", "ecart_type_processus", "ecart_type_estimation")
                tot <- c("provision_totale", "ecart_type_total", "ecart_type_total_processus", "ecart_type_total_estimation")
                sig_s <- s$signalements
                dn <- sig_s$signalement == "diagonale_nulle"
                e_dn <- c(t1$survenance[ret], unlist(strsplit(sig_s$elements[dn], ";")))
                sig_s <- rbind(data.frame(signalement = "diagonale_nulle", portee = "survenance",
                                          elements = paste(sort(e_dn, method = "radix"), collapse = ";")), sig_s[!dn, ])
                rownames(sig_s) <- NULL
                list(all(unlist(lapply(g[1:2], function(x) r[[x]][ret])) == 0),
                     unique(unlist(lapply(g[3:5], function(x) unname(r[[x]][ret])))),
                     identical(lapply(g, function(x) r[[x]][-ret]), lapply(g, function(x) s[[x]])), identical(r[tot], s[tot]),
                     identical(r$signalements, rbind(sig_s, data.frame(signalement = "tete_retiree", portee = "survenance",
                                                                       elements = paste(t1$survenance[ret], collapse = ";")))))
              }),
              list(list(TRUE, NA_real_, TRUE, TRUE, TRUE), list(TRUE, NA_real_, TRUE, TRUE, TRUE), list(TRUE, 0, TRUE, TRUE, TRUE),
                   list(TRUE, 0, TRUE, TRUE, TRUE), list(TRUE, 0, TRUE, TRUE, TRUE)))
x <- cl_r(triangle_matrice(mat(list(c(0, 0, 0), c(0, 0), 4)), c("a", "b", "c")), list(facteur = 1.02, ecart_type_estimation = 0.01, sigma = 0.2))
verifier_egal("n' = 1 (seule la dernière survenance porte une unité, 4 ; queue 1,02 ; 0,01 ; 0,2) : ultimes 0, 0, 4,08 ; provision totale 0,08 ; écart-type total √(4 × 0,04 + 16 × 0,0001) = √0,1616 ; facteurs et σ² NA, somme_colonne_nulle 0-1;1-2 ; tete_retiree a;b (1e-10)",
              list(unname(x$ultimes)[3L], x$provision_totale, x$ecart_type_total, unname(x$ecart_type)[3L],
                   all(is.na(c(x$facteurs_retenus, x$sigma2))), motifs_cl(x), x$signalements$elements[x$signalements$signalement == "tete_retiree"]),
              list(4.08, 0.08, sqrt(0.1616), sqrt(0.1616), TRUE,
                   c("somme_colonne_nulle | facteurs_retenus | colonne | 0-1;1-2", "somme_colonne_nulle | sigma2 | colonne | 0-1;1-2"), "a;b"),
              tolerance = 1e-10)
# zéros exacts par construction (survenances retirées de la tête : affectées à 0)
verifier_egal("n' = 1 : ultimes et écarts-types des survenances retirées à 0 exact",
              list(unname(x$ultimes)[-3L], unname(x$ecart_type)[-3L]), list(c(0, 0), c(0, 0)))
t1 <- tri("J2", "an")
a1 <- ns$chain_ladder(t1, q1, "retirer")
verifier_egal("diagnostics (§ D.1, point 5) : chain_ladder() sous retirer n'ajoute que methodes ; diagnostiquer_triangle() n'a que l'argument triangle",
              list(setdiff(names(a1), names(t1)), identical(unclass(a1)[names(t1)], unclass(t1)), names(formals(ns$diagnostiquer_triangle))),
              list("methodes", TRUE, "triangle"))

section("triangle, B3b rang 4a : table de correspondance METHODES_TRIANGLE (§ D.1, point 4 ; ADR 0013, point 25)")

verifier_egal("METHODES_TRIANGLE égale au littéral du recensement : (chain_ladder_nombres, chain_ladder, nombres, ouverture_rente faux), puis (deces_tardifs_taux_ouverture, chain_ladder, nombres, vrai) (spécification de B4c, § 3.3 ; #326) ; chaque estimateur est une fonction du module",
              list(ns$METHODES_TRIANGLE, vapply(ns$METHODES_TRIANGLE$estimateur, function(f) is.function(get(f, envir = ns)), NA,
                                                USE.NAMES = FALSE)),
              list(data.frame(code = c("chain_ladder_nombres", "deces_tardifs_taux_ouverture"), estimateur = "chain_ladder",
                              grandeur = "nombres", ouverture_rente = c(FALSE, TRUE), stringsAsFactors = FALSE),
                   c(TRUE, TRUE)))

section("triangle, B3b rang 4b : composante nombre du poste des tardifs (spécification de B3b, § D.4, § D.7 et § D.8 ; #259)")

# composante_triangle() est nouvelle au rang 4b (absente à d19492a : chaque test ci-dessous y
# échoue) ; valeurs en dur du § D.17 (rang 4a, critère 3 : V1) et mesurées au rang 4b.
cat_tr <- catalogue_garanties()
plan_couple <- function(couple, f = identity) {
  e <- entrees_couple(match(couple, COUPLES_REFERENCE$couple))
  e$plan <- f(e$plan)
  cp <- canoniser_plan(e$plan)
  list(vue = ns$vue_a_date(e$base, cp$arrete, cp$donnees, cp$conventions), plan = cp)
}
composante <- function(x) ns$composante_triangle(x$vue, x$plan, list(), cat_tr, "deces", "tardifs", "nombre")
nb_par <- function(nom, valeur) function(p) { p$postes$deces$tardifs$nombre$parametres[[nom]] <- valeur; p }
x_v1 <- plan_couple("V1")
c_v1 <- composante(x_v1)
t_v1 <- ns$chain_ladder(ns$diagnostiquer_triangle(ns$reconstituer_triangles(x_v1$vue, "deces", "nombres", "an", "ensemble")$triangles[[1L]]),
                        q1, "retirer")
u_v1 <- c_v1$unites
verifier_egal("V1 : sortie list(unites, arret, refus_ligne, indicateurs, population, segments, triangles, motifs) ; colonnes des unités (§ D.4, point 2) ; arret NA, exposition vide, aucun indicateur",
              list(names(c_v1), names(u_v1), c_v1$arret, c_v1$refus_ligne, nrow(c_v1$indicateurs)),
              list(c("unites", "arret", "refus_ligne", "indicateurs", "population", "segments", "triangles", "motifs"),
                   c("segment", "survenance", "debut", "fin", "valeur", "statut_resultat", "variance_processus", "variance_estimation",
                     "motif_variance", "diagonale", "ultime", "retiree"), NA, integer(0), 0L))
verifier_egal("V1 : dix survenances 2016 à 2025, bornes civiles ; N̂_2025 = 0,43478260869565233, autres 0 ; P et E de 2025 = 0,47101449275362334 et 0,10239445494643984 (carrés des parts de Mack, § D.17, rang 4a, critère 3) ; statut exact ; 2016 retirée (tête sans unité) ; 30 dossiers de population (1e-10)",
              list(u_v1$survenance, u_v1$debut, u_v1$fin, u_v1$valeur[10L], u_v1$variance_processus[10L], u_v1$variance_estimation[10L],
                   unique(u_v1$statut_resultat), u_v1$retiree, nrow(c_v1$population)),
              list(as.character(2016:2025), as.Date(sprintf("%d-01-01", 2016:2025)), as.Date(sprintf("%d-12-31", 2016:2025)),
                   0.43478260869565233, 0.47101449275362334, 0.10239445494643984, "exact",
                   c(TRUE, rep(FALSE, 9L)), 30L), tolerance = 1e-10)
# zéros exacts par construction (tête retirée, puis ultime égal à la diagonale sous des facteurs égaux à 1)
verifier_egal("V1 : N̂ de 2016 à 2024 à 0 exact", u_v1$valeur[-10L], rep(0, 9L))
verifier("V1 : valeur identical() à ultime - diagonale ; valeur, ultime et parts identiques à chain_ladder() sous retirer ; triangle restitué identical() à celui de la méthode ; population = unités du triangle",
         identical(u_v1$valeur, u_v1$ultime - u_v1$diagonale) &&
           identical(u_v1$valeur, unname(t_v1$methodes$chain_ladder$provision)) &&
           identical(u_v1$ultime, unname(t_v1$methodes$chain_ladder$ultimes)) &&
           identical(u_v1$variance_processus, unname(t_v1$methodes$chain_ladder$ecart_type_processus)^2) &&
           identical(c_v1$triangles[[1L]], t_v1) &&
           identical(c_v1$population$id_dossier, t_v1$unites$id_dossier) && identical(c_v1$population$survenance, t_v1$unites$survenance))
verifier_egal("J1 : motif de l'écart-type hypothese_mack_contredite (portée cellule) sur chaque survenance, sans arrêt (motif 7)",
              { c_j1 <- composante(plan_couple("J1")); list(c_j1$arret, unique(c_j1$unites$motif_variance), unique(c_j1$unites$valeur)) },
              list(NA, "hypothese_mack_contredite", 0))
# arrêts (§ D.7, (ii)) : a. causes de la reconstitution (premier motif ; premier identifiant, sinon
# segment, sinon NA ; Q17) ; b. méthode (premier motif de la liste fermée sur ultimes, provision ou
# provision_totale ; « segment/premier élément », ou « segment »)
x_k <- function(b, arrete, decl = decl_k(), f = identity) list(vue = vue_k(b, D(arrete), decl), plan = canoniser_plan(f(plan_c1)))
verifier_egal("arrêt par cause de reconstitution : deux causes cumulées (K + SIK7, D02a sous H : survenance_non_determinee puis developpement_non_determine) : premier motif, premier identifiant (DOK7), causes gardées dans motifs ; fenêtre vide (K3, portée maille, sans identifiant) : NA",
              list(local({ r <- composante(x_k(K7, "2025-12-31", decl_k(hypotheses = hyp_regle("D02a"))))
                           list(r$arret, r$motifs$motif, nrow(r$unites)) }),
                   composante(x_k(K3, "2025-12-31"))$arret),
              list(list(list(motif = "survenance_non_determinee", identifiant = "DOK7"),
                        c("survenance_non_determinee", "developpement_non_determine"), 0L),
                   list(motif = "fenetre_vide", identifiant = NA_character_)))
verifier_egal("arrêt par la méthode : C2 (motif 2, diagonale_partielle, portée triangle : identifiant ensemble) ; J2 sous arreter (motifs 4 et 5 : facteur_non_defini publié, ensemble/2020) ; V1, facteur de queue 1e308 (motif 6, montant_non_fini sur ultimes et provision, ensemble/2019)",
              list(composante(plan_couple("C2"))$arret, composante(plan_couple("J2", nb_par("tete_sans_unite", "arreter")))$arret,
                   composante(plan_couple("V1", nb_par("queue", list(facteur = 1e308, ecart_type_estimation = 0, sigma = 0))))$arret),
              list(list(motif = "diagonale_partielle", identifiant = "ensemble"), list(motif = "facteur_non_defini", identifiant = "ensemble/2020"),
                   list(motif = "montant_non_fini", identifiant = "ensemble/2019")))
# motif 3 seul (triangle construit 0 0 2 / 0 0 / 0 : S_0 = S_1 = 0, provision déterminée) ; motif
# 10 seul sur le total (ecart_type_non_determine) : aucun arrêt (Q13)
t_m3 <- ns$chain_ladder(triangle_matrice(mat(list(c(0, 0, 2), c(0, 0), 0)), c("a", "b", "c")), q1, "retirer")
t_m10 <- t_m3
t_m10$methodes$chain_ladder$motifs <- ns$.ligne_motif("ecart_type_non_determine", "ecart_type_total", "survenance", "a")
verifier_egal(".arret_methode_triangle() : motif 3 (somme_colonne_nulle sur facteurs_retenus et sigma2, avec le motif 7 de la cellule a/1-2), provision totale 0 déterminée : aucun arrêt ; motif 10 seul : aucun arrêt ; motif 6 sur l'écart-type seul : aucun arrêt",
              list(t_m3$methodes$chain_ladder$motifs$motif, t_m3$methodes$chain_ladder$provision_totale,
                   ns$.arret_methode_triangle(list(t_m3), "chain_ladder"), ns$.arret_methode_triangle(list(t_m10), "chain_ladder"),
                   local({ t6 <- t_m3; t6$methodes$chain_ladder$motifs <- ns$.ligne_motif("montant_non_fini", "ecart_type", "survenance", "a")
                           ns$.arret_methode_triangle(list(t6), "chain_ladder") })),
              list(c("somme_colonne_nulle", "somme_colonne_nulle", "hypothese_mack_contredite", "hypothese_mack_contredite"), 0, NULL,
                   NULL, NULL))
verifier("méthode hors de METHODES_TRIANGLE : erreur interne",
         tryCatch({ x <- x_v1; x$plan$postes$deces$tardifs$nombre$methode <- "chain_ladder_paiements"; composante(x); FALSE },
                  error = function(e) startsWith(conditionMessage(e), "erreur interne de provie : composante_triangle()")))
# exposition (§ D.8, point 1) : K' à l'extraction (2026-03-31, fin de trimestre), période
# trimestrielle, date de déclaration de SIK4 (unité hors fenêtre) refusée D02c en portée ligne : la
# reconstitution ne lit pas les dates de développement d'une unité hors fenêtre (M910) ; la ligne
# n'est pas exposée (avant la reprise du rang 4b : exposée, indice 1), sans arrêt ; témoin, K' sans
# refus : aucune exposition ; témoin, date de déclaration de SIK2 (unité dans la fenêtre, 2024-T3)
# refusée D02c : exposée (indice 1) et arrêt par la cause de la reconstitution (D02c, DOK2)
k_d02c <- function(si) {
  k <- K2
  k$sinistres$date_declaration[k$sinistres$id_sinistre == si] <- D("2027-01-01")
  x <- x_k(k, "2026-03-31", f = nb_par("periode", "trimestre"))
  r <- composante(x)
  list(as.list(x$vue$bilan$refus_tables[c("table", "colonne", "motif", "portee")]), r$refus_ligne, r$arret)
}
rt_d02c <- list(table = "sinistres", colonne = "date_declaration", motif = "D02c", portee = "ligne")
verifier_egal("exposition de la composante nombre : ligne D02c de portée ligne sur sinistres.date_declaration d'une unité hors fenêtre (K', SIK4, 2026-03-31, trimestre) : non exposée, poste non arrêté ; sans refus : vide ; d'une unité dans la fenêtre (SIK2) : exposée (indice 1), arrêt D02c (DOK2)",
              list(k_d02c("SIK4"), composante(x_k(K2, "2026-03-31", f = nb_par("periode", "trimestre")))$refus_ligne, k_d02c("SIK2")),
              list(list(rt_d02c, integer(0), NA), integer(0), list(rt_d02c, 1L, list(motif = "D02c", identifiant = "DOK2"))))
# même cas au niveau du poste (§ D.8, point 3) : la ligne D02c de SIK4 ne liste pas tardifs dans
# postes_arretes ; celle de SIK2 le liste (exposition de nombre) ; taux de revalorisation 2026
# ajouté (0,024, valeur de 2025) pour l'arrêté 2026-03-31
pa_d02c <- function(si) {
  k <- K2
  k$sinistres$date_declaration[k$sinistres$id_sinistre == si] <- D("2027-01-01")
  p <- nb_par("periode", "trimestre")(plan_c1)
  p$arrete <- D("2026-03-31")
  p$donnees <- decl_k()
  p$revalorisation$capital_deces$taux_par_annee <- c(p$revalorisation$capital_deces$taux_par_annee, `2026` = 0.024)
  r <- calculer_provisions(k, p, par_identifiant(b2_tables()))
  with(r$donnees$refus_tables, postes_arretes[table == "sinistres" & colonne == "date_declaration"])
}
verifier_egal("exposition au niveau du poste : K', D02c sur SIK4 (hors fenêtre) : tardifs absent de postes_arretes ; sur SIK2 (dans la fenêtre) : tardifs présent",
              list(grepl("deces/tardifs", pa_d02c("SIK4"), fixed = TRUE), grepl("deces/tardifs", pa_d02c("SIK2"), fixed = TRUE)),
              list(FALSE, TRUE))
# segments des unités (règle U2, segments_survenances()) : maille, annee_survenance (année de
# début), libellé segment_non_determine ; libellé absent : erreur interne
u_seg <- data.frame(segment = c("collectif_obligatoire", "individuel"), survenance = c("2024-T3", "2025-T1"),
                    debut = D(c("2024-07-01", "2025-01-01")), stringsAsFactors = FALSE)
seg_u2 <- list(an = list(regle = "annee_survenance"), ct = list(regle = "contrat", segment_non_determine = "nd_ct"),
               nc = list(regle = "nature_contrat"))
verifier_egal("segments_survenances() : maille nc (son segment), an (année du début), ct (libellé nd_ct), par segmentation dans l'ordre du plan",
              ns$segments_survenances(u_seg, seg_u2, "nc"),
              data.frame(segment_maille = rep(c("collectif_obligatoire", "individuel"), 3L), survenance = rep(c("2024-T3", "2025-T1"), 3L),
                         segmentation = rep(c("an", "ct", "nc"), each = 2L),
                         segment = c("2024", "2025", "nd_ct", "nd_ct", "collectif_obligatoire", "individuel"), stringsAsFactors = FALSE))
verifier("segments_survenances() : segmentation qui n'est pas la maille, sans segment_non_determine : erreur interne",
         tryCatch({ ns$segments_survenances(u_seg, seg_u2, "ensemble"); FALSE },
                  error = function(e) grepl("^erreur interne de provie : segments_survenances\\(\\) : segmentation nc", conditionMessage(e))))

section("triangle, B4c rang 3 : composante nombre deces_tardifs_taux_ouverture (spécification de B4c, § 3 et § 5.4 ; #326)")

# Base de test construite-rentes-04 (tests/b4_bases.R, sans couple ; spécification, § 6 ; M1165),
# appels directs (aucune ligne de catalogue avant #328). Valeurs en dur par deux chemins : (1) les
# fonctions du package ; (2) l'arithmétique de Mack à la main sur le triangle restreint (lignes
# non nulles 2016, 2017, 2018 : 1 ; 2019 et 2021 : 1 puis 2 ; 2023 : 2 puis 3 ; 2025 : 2) :
# f0 = 10/7, σ²_0 = (17/14)/5 = 17/70, autres σ² nuls ; survenance 2025 : ultime 20/7,
# N̂ = 6/7, P = (20/7)² (17/70)/(10/7)² / 2 = 17/35, E = (20/7)² (17/70)/(10/7)² / 7 = 34/245.
# Sans restriction (mutant), CT2 ajoute 2024 (1 puis 2) et 1 à 2025 : f0 = 12/8, N̂ 2025 = 3/2.
source(file.path(racine, "tests", "b4_bases.R"), local = TRUE)
b_r4 <- b4_base_construite_rentes_04()
vue_r4 <- function(b) ns$vue_a_date(b, D("2025-12-31"), b4_declarations_mesure(), b4_conventions_mesure())
plan_r4 <- function(g, tau) {
  par <- list(periode = "an", maille = "ensemble", queue = q1, tete_sans_unite = "retirer")
  p <- list(postes = list(), liens = list(), perimetre = list(segmentations = list()))
  p$postes[[g]] <- list(tardifs = list(nombre = list(methode = "deces_tardifs_taux_ouverture", parametres = par)))
  p$liens[[g]] <- list(deces = list(ouverture_rente = list(taux_ouverture = list(comptes_sociaux = tau))))
  p
}
TAU_R4 <- c(rente_conjoint = 0.6, rente_education = 1.2)
comp_r4 <- function(v, g) ns$composante_triangle(v, plan_r4(g, TAU_R4[[g]]), list(), cat_tr, g, "tardifs", "nombre")
v_r4 <- vue_r4(b_r4)
an_r4 <- as.character(2016:2025)
cum_restreint <- cumule_attendu(an_r4, list(`2016` = rep(1, 10), `2017` = rep(1, 9), `2018` = rep(1, 8), `2019` = c(1, rep(2, 6)),
                                            `2021` = c(1, rep(2, 4)), `2023` = c(2, 3, 3), `2025` = 2))
cum_entier <- cum_restreint
cum_entier["2024", 1:2] <- c(1L, 2L)
cum_entier["2025", 1L] <- 3L
rec_r4 <- function(restriction) ns$reconstituer_triangles(v_r4, "deces", "nombres", "an", "ensemble", restriction)
verifier_egal("construite-rentes-04 : aucune déclaration requise ; triangle des décès entier (P4, restriction NULL) et restreint à rente_conjoint et à rente_education (cumulés en dur) ; 15 et 12 unités ; aucun motif",
              list(nrow(v_r4$bilan$declarations_requises), rec_r4(NULL)$triangles[[1L]]$cumule, rec_r4("rente_conjoint")$triangles[[1L]]$cumule,
                   rec_r4("rente_education")$triangles[[1L]]$cumule, nrow(rec_r4(NULL)$triangles[[1L]]$unites),
                   nrow(rec_r4("rente_conjoint")$triangles[[1L]]$unites), nrow(rec_r4("rente_conjoint")$motifs)),
              list(0L, cum_entier, cum_restreint, cum_restreint, 15L, 12L, 0L))
c_rc4 <- comp_r4(v_r4, "rente_conjoint")
c_re4 <- comp_r4(v_r4, "rente_education")
u_rc4 <- c_rc4$unites
u_re4 <- c_re4$unites
nhat <- c(rep(0, 9L), 6 / 7)
verifier_egal("rente_conjoint (τ = 0,6) : colonnes du § D.4 puis deces et taux_ouverture ; N̂ = 6/7 en 2025, 0 ailleurs ; valeur = 0,6 N̂ ; statut exact si N̂ = 0, jugement_expert sinon ; parts τ² P + N̂ τ (1 - τ) et τ² E (P = 17/35, E = 34/245 en 2025 ; 0 ailleurs) ; aucun motif ; population : 12 dossiers deces de CT1 (1e-12)",
              list(names(u_rc4), u_rc4$deces[10L], u_rc4$valeur[10L], u_rc4$statut_resultat, u_rc4$variance_processus[10L],
                   u_rc4$variance_estimation[10L],
                   u_rc4$motif_variance, c_rc4$arret, sort(c_rc4$population$id_dossier, method = "radix")),
              list(c("segment", "survenance", "debut", "fin", "valeur", "statut_resultat", "variance_processus", "variance_estimation",
                     "motif_variance", "diagonale", "ultime", "retiree", "deces", "taux_ouverture"),
                   nhat[10L], 0.6 * nhat[10L], c(rep("exact", 9L), "jugement_expert"),
                   0.36 * 17 / 35 + 6 / 7 * 0.6 * 0.4, 0.36 * 34 / 245, rep(NA_character_, 10L), NA,
                   sort(paste0("DD", c(1:9, 16:18)), method = "radix")), tolerance = 1e-12)
# zéros exacts par construction (diagonale nulle ou facteurs égaux à 1 : N̂ nul, parts nulles)
verifier_egal("rente_conjoint (τ = 0,6) : deces, valeur et parts de 2016 à 2024 à 0 exact",
              list(u_rc4$deces[-10L], u_rc4$valeur[-10L], u_rc4$variance_processus[-10L], u_rc4$variance_estimation[-10L]),
              rep(list(rep(0, 9L)), 4L))
verifier("rente_conjoint et rente_education : valeur identical() à deces * taux_ouverture ; deces identical() à ultime - diagonale ; taux_ouverture constant (τ du plan)",
         identical(u_rc4$valeur, u_rc4$deces * u_rc4$taux_ouverture) && identical(u_rc4$deces, u_rc4$ultime - u_rc4$diagonale) &&
           identical(u_re4$valeur, u_re4$deces * u_re4$taux_ouverture) && identical(u_re4$deces, u_re4$ultime - u_re4$diagonale) &&
           identical(u_rc4$taux_ouverture, rep(0.6, 10L)) && identical(u_re4$taux_ouverture, rep(1.2, 10L)))
verifier_egal("rente_education (τ = 1,2, plusieurs bénéficiaires) : valeur = 1,2 N̂ ; de 2016 à 2024 (N̂ = 0) parts τ² P = τ² E = 0, motif NA ; en 2025 (N̂ ≠ 0) parts NA, motif variance_ouverture_non_definie (erratum du § 3.5) ; poste non arrêté (M905) (1e-12)",
              list(u_re4$valeur[10L], u_re4$statut_resultat, u_re4$variance_processus[10L], u_re4$variance_estimation[10L], u_re4$motif_variance,
                   c_re4$arret),
              list(1.2 * nhat[10L], c(rep("exact", 9L), "jugement_expert"), NA_real_, NA_real_,
                   c(rep(NA_character_, 9L), "variance_ouverture_non_definie"), NA), tolerance = 1e-12)
# zéros exacts par construction (N̂ nul de 2016 à 2024 : valeur et parts nulles)
verifier_egal("rente_education (τ = 1,2) : valeur et parts de 2016 à 2024 à 0 exact",
              list(u_re4$valeur[-10L], u_re4$variance_processus[-10L], u_re4$variance_estimation[-10L]), rep(list(rep(0, 9L)), 3L))
verifier_egal("mutant de la restriction (restriction ignorée) : le triangle entier donne N̂ 2025 = 3/2, non 6/7 (1e-12)",
              list(unname(ns$chain_ladder(ns$diagnostiquer_triangle(rec_r4(NULL)$triangles[[1L]]), q1, "retirer")$methodes$chain_ladder$provision[10L]),
                   u_rc4$deces[10L]),
              list(1.5, 6 / 7), tolerance = 1e-12)
ind_r4 <- function(g, n, ids) {
  data.frame(regle = "rentes_sans_garantie_deces", poste = "tardifs", garantie = g, valeur_regle = 0, valeur_retenue = n,
             depassement = n > 0, detail = ids, stringsAsFactors = FALSE)
}
verifier_egal("indicateur rentes_sans_garantie_deces (QB4c-2 (a)) : CT3 sans garantie décès, DC13 (2022) et DE14 (2024) comptés ; DC15 (2015, hors fenêtre) non compté ; DC1 et DE3 (CT1, dossier deces du sinistre) non comptés",
              list(c_rc4$indicateurs, c_re4$indicateurs),
              list(ind_r4("rente_conjoint", 1, "id_dossier=DC13"), ind_r4("rente_education", 1, "id_dossier=DE14")))
# verdict inconnu : version GS7 de rente_conjoint sur CT2, date d'effet hors bornes (D02c) : de
# visibilité non déterminée à l'arrêté (extraction postérieure), elle seule couvre les unités de
# CT2 : toute la maille arrêtée, garantie_non_determinee, dossiers deces de CT2
b_nd <- b_r4
b_nd$garanties_souscrites <- rbind(b_nd$garanties_souscrites, transform(b_nd$garanties_souscrites[2L, ], id_garantie_souscrite = "GS7",
                                                                        id_contrat = "CT2", date_effet = D("1900-01-01")))
b_nd$parametres <- rbind(b_nd$parametres, transform(b_nd$parametres[b_nd$parametres$id_garantie_souscrite == "GS2", ],
                                                    id_garantie_souscrite = "GS7"))
c_nd <- comp_r4(vue_r4(b_nd), "rente_conjoint")
verifier_egal("verdict inconnu (version de visibilité non déterminée, GS7) : arrêt garantie_non_determinee (DD10), motif de portée maille sur garanties_souscrites, trois dossiers ; aucune unité",
              list(c_nd$arret, c_nd$motifs, nrow(c_nd$unites)),
              list(list(motif = "garantie_non_determinee", identifiant = "DD10"),
                   data.frame(motif = "garantie_non_determinee", table = "garanties_souscrites", colonne = NA_character_,
                              segment = NA_character_, nombre = 3L, identifiants = "DD10;DD11;DD12", stringsAsFactors = FALSE),
                   0L))
# refus de portée ligne sur une version de la garantie de rente appariée : date de fin de GS2
# (CT1) hors bornes (D02c) : toute la maille, motif du refus, unités de CT1 avant la restriction
b_fin <- b_r4
b_fin$garanties_souscrites$date_fin[2L] <- D("1900-01-02")
c_fin <- comp_r4(vue_r4(b_fin), "rente_conjoint")
verifier_egal("refus de portée ligne (D02c) sur garanties_souscrites.date_fin de la version GS2 appariée : arrêt D02c (DD1), douze unités touchées ; ligne exposée (indice 1)",
              list(c_fin$arret, c_fin$motifs$motif, c_fin$motifs$colonne, c_fin$motifs$nombre, c_fin$refus_ligne),
              list(list(motif = "D02c", identifiant = "DD1"), "D02c", "date_fin", 12L, 1L))
verifier_egal("lien_ouverture() (garanties, seule lecture du taux) : garantie liée deces, τ du plan, un bénéficiaire pour rente_conjoint, plusieurs pour rente_education",
              list(ns$lien_ouverture(cat_tr, plan_r4("rente_conjoint", 0.6), "rente_conjoint", "comptes_sociaux"),
                   ns$lien_ouverture(cat_tr, plan_r4("rente_education", 1.2), "rente_education", "comptes_sociaux")),
              list(list(garantie_liee = "deces", taux_ouverture = 0.6, un_beneficiaire = TRUE),
                   list(garantie_liee = "deces", taux_ouverture = 1.2, un_beneficiaire = FALSE)))
verifier("lien_ouverture() : taux absent du plan, garantie sans lien : erreurs internes",
         all(vapply(list(function() ns$lien_ouverture(cat_tr, plan_r4("rente_conjoint", 0.6), "rente_conjoint", "solvabilite_2"),
                         function() ns$lien_ouverture(cat_tr, plan_r4("rente_conjoint", 0.6), "deces", "comptes_sociaux")),
                    function(f) tryCatch({ f(); FALSE }, error = function(e) startsWith(conditionMessage(e),
                                                                                         "erreur interne de provie : lien_ouverture()")),
                    NA)))
# lien d'ouverture du capital au second décès (#446 ; spécification de B6b, § 4 et § 7.1) : même lecture, entrée
# probabilite_ouverture, une ouverture au plus par décès ; aucun flux rente_periodique exigé
prob_446 <- list(age_min = c(0L, 40L), F = c(0.3, 0.5), M = c(0.3, 0.6))
plan_446 <- list(liens = list(double_effet = list(deces = list(double_effet = list(probabilite_ouverture = list(comptes_sociaux = prob_446))))))
verifier_egal("lien_ouverture(), double_effet : garantie liée deces, probabilité par sexe et tranche d'âge du plan, un bénéficiaire",
              ns$lien_ouverture(cat_tr, plan_446, "double_effet", "comptes_sociaux"),
              list(garantie_liee = "deces", probabilite_ouverture = prob_446, un_beneficiaire = TRUE))
verifier_egal("lien_ouverture() : probabilité absente du plan, deux liens d'ouverture au catalogue : erreurs internes",
              { deux <- cat_tr
                deux$liens <- rbind(deux$liens, data.frame(garantie = "double_effet", garantie_liee = "deces", lien = "ouverture_rente"))
                vapply(list(function() ns$lien_ouverture(cat_tr, plan_446, "double_effet", "solvabilite_2"),
                            function() ns$lien_ouverture(deux, plan_446, "double_effet", "comptes_sociaux")),
                       function(f) tryCatch({ f(); "" }, error = conditionMessage), "") },
              paste0("erreur interne de provie : lien_ouverture() : ",
                     c("entrée probabilite_ouverture absente (plan validé)", "un lien d'ouverture attendu au catalogue (double_effet)")))
# clé du verdict refusée en portée ligne (college de GS1, garantie souscrite des unités de CT1 :
# manquant, manquant_obligatoire ; « a b », hors_domaine) : l'unité n'est pas retirée par la
# restriction (verdict illisible), toute la maille est arrêtée sur le refus, ligne exposée
cle_r4 <- function(valeur) {
  b <- b_r4
  b$garanties_souscrites$college[1L] <- valeur
  r <- comp_r4(vue_r4(b), "rente_conjoint")
  list(r$arret, r$motifs[c("motif", "table", "colonne", "nombre")], r$refus_ligne, nrow(r$unites))
}
attendu_cle <- function(motif) {
  list(list(motif = motif, identifiant = "DD1"),
       data.frame(motif = motif, table = "garanties_souscrites", colonne = "college", nombre = 12L, stringsAsFactors = FALSE), 1L, 0L)
}
verifier_egal("clé du verdict refusée : college de GS1 manquant (manquant_obligatoire) et « a b » (hors_domaine) : arrêt sur le refus (DD1), colonne college, 12 unités de CT1, ligne exposée (indice 1), aucune unité",
              list(cle_r4(NA_character_), cle_r4("a b")), list(attendu_cle("manquant_obligatoire"), attendu_cle("hors_domaine")))
# une même ligne de refus_tables relevée comme clé du verdict (college de GS1, garantie souscrite des
# unités de CT1) et comme version refusée de la rente (college de GS2, rente_conjoint de CT1) : une
# seule ligne de motif, unités réunies (12, non 2 x 12 ; constat mineur de l'audit de la reprise du
# rang 3, porté au rang 5, #328)
b_cle2 <- b_r4
b_cle2$garanties_souscrites$college[1:2] <- NA_character_
v_cle2 <- vue_r4(b_cle2)
r_cle2 <- comp_r4(v_cle2, "rente_conjoint")
verifier_egal("clé du verdict et version de la rente refusées par la même ligne (college NA sur GS1 et GS2) : refus_tables d'une ligne (GS1;GS2) ; une seule ligne de motif manquant_obligatoire, colonne college, 12 unités ; arrêt (DD1), ligne exposée (indice 1)",
              list(v_cle2$bilan$refus_tables[c("table", "colonne", "motif", "identifiants")], r_cle2$arret,
                   r_cle2$motifs[c("motif", "table", "colonne", "nombre")], r_cle2$refus_ligne),
              list(data.frame(table = "garanties_souscrites", colonne = "college", motif = "manquant_obligatoire", identifiants = "GS1;GS2",
                              stringsAsFactors = FALSE),
                   list(motif = "manquant_obligatoire", identifiant = "DD1"),
                   data.frame(motif = "manquant_obligatoire", table = "garanties_souscrites", colonne = "college", nombre = 12L,
                              stringsAsFactors = FALSE), 1L))
# code_garantie refusé d'une version du contrat d'une unité possible : la version peut être celle
# de la rente ; GS7 de CT2 au code « rente_conjoin » (hors_domaine) : arrêt, 3 unités de CT2 ;
# cas de l'audit : sans DC1, code de GS2 (CT1) à « inconnue » : arrêt, 12 unités de CT1 (témoin
# sans refus : N̂ 2025 = 6/7, 12 unités) ; depuis le rang 4 (#327), la base porte aussi les dossiers
# de GS2 DC5, DC6 et DC8 (rentes de la fenêtre) : retirés avec DC1 et leurs rentes, pour qu'aucun
# dossier ne désigne GS2 (cas de l'audit inchangé)
code_r4 <- function(f) {
  r <- comp_r4(vue_r4(f(b_r4)), "rente_conjoint")
  list(r$arret, r$motifs[c("motif", "table", "colonne", "nombre")], r$refus_ligne)
}
sans_dc1 <- function(b) {
  for (t in c("dossiers", "rentes", "evenements", "prestations", "beneficiaires")) {
    b[[t]] <- b[[t]][!(b[[t]]$id_dossier %in% c("DC1", "DC5", "DC6", "DC8")), , drop = FALSE]
  }
  b
}
attendu_code <- function(id, n) {
  list(list(motif = "hors_domaine", identifiant = id),
       data.frame(motif = "hors_domaine", table = "garanties_souscrites", colonne = "code_garantie", nombre = n,
                  stringsAsFactors = FALSE), 1L)
}
verifier_egal("code_garantie refusé (hors_domaine) d'une version d'un contrat d'unité possible : GS7 « rente_conjoin » sur CT2 : arrêt (DD10), 3 unités ; sans DC1, GS2 « inconnue » : arrêt (DD1), 12 unités ; ligne exposée",
              list(code_r4(function(b) { b$garanties_souscrites <- rbind(b$garanties_souscrites, transform(b$garanties_souscrites[2L, ],
                     id_garantie_souscrite = "GS7", id_contrat = "CT2", code_garantie = "rente_conjoin")); b }),
                   code_r4(function(b) { b <- sans_dc1(b); b$garanties_souscrites$code_garantie[2L] <- "inconnue"; b })),
              list(attendu_code("DD10", 3L), attendu_code("DD1", 12L)))
verifier_egal("témoin du cas de l'audit (sans DC1, sans refus) : aucun arrêt, N̂ 2025 = 6/7, 12 unités (1e-12)",
              local({ r <- comp_r4(vue_r4(sans_dc1(b_r4)), "rente_conjoint"); list(r$arret, r$unites$deces[10L], nrow(r$population)) }),
              list(NA, 6 / 7, 12L), tolerance = 1e-12)

section("triangle, B4c : corrections de la revue finale (#326)")

# τ = 0 (#326 ; E[B] = τ = 0 et B >= 0 : R = 0 presque sûrement, Var(R) = 0, résultat exact) : parts
# de variance 0 et motif NA dans les deux branches (un bénéficiaire, plusieurs), même sous des parts
# de Mack NA (motif variance_non_definie), N̂ > 0 comme N̂ = 0. Avant c8752c9 + 1 : NA (τ² NA) sous le
# motif de Mack. Témoin : τ ≠ 0, N̂ = 0, P = E = NA : parts NA, motif de Mack gardé (inchangé).
u_mack_nd <- ns$.unites_nombre_vides()[c(1L, 1L), ]
u_mack_nd$segment <- "ensemble"
u_mack_nd$survenance <- c("2024", "2025")
u_mack_nd$valeur <- c(0, 2)
u_mack_nd$statut_resultat <- "approximation_numerique"
u_mack_nd$variance_processus <- NA_real_
u_mack_nd$variance_estimation <- NA_real_
u_mack_nd$motif_variance <- "variance_non_definie"
rownames(u_mack_nd) <- NULL
lien_t <- function(tau, un) list(garantie_liee = "deces", taux_ouverture = tau, un_beneficiaire = un)
ouv_t <- function(u, tau, un) ns$.unites_ouverture(u, lien_t(tau, un))[c("valeur", "statut_resultat", "variance_processus",
                                                                           "variance_estimation", "motif_variance", "deces")]
attendu_tau0 <- data.frame(valeur = c(0, 0), statut_resultat = c("exact", "jugement_expert"), variance_processus = c(0, 0),
                           variance_estimation = c(0, 0), motif_variance = NA_character_, deces = c(0, 2), stringsAsFactors = FALSE)
verifier_egal(".unites_ouverture(), τ = 0, parts de Mack NA (variance_non_definie), N̂ = 0 et N̂ = 2 : parts 0, motif NA, valeur 0, dans les deux branches (un bénéficiaire, plusieurs) ; témoin τ = 0,6, N̂ = 0, P = E = NA : parts NA, motif de Mack gardé (deux branches)",
              list(ouv_t(u_mack_nd, 0, TRUE), ouv_t(u_mack_nd, 0, FALSE),
                   lapply(c(TRUE, FALSE), function(un) ouv_t(u_mack_nd[1L, ], 0.6, un)[c("variance_processus", "variance_estimation",
                                                                                         "motif_variance")])),
              list(attendu_tau0, attendu_tau0,
                   rep(list(data.frame(variance_processus = NA_real_, variance_estimation = NA_real_,
                                       motif_variance = "variance_non_definie", stringsAsFactors = FALSE)), 2L)))
# un taux par unité (#446 ; taux moyen d'un segment, spécification de B6b, § 4.3) : N̂ = 2, P = 3, E = 5 ; à la main,
# τ = 0,5 : 0,25 P + 2 x 0,25 = 1,25 et 0,25 E = 1,25 ; τ = 0 : parts 0 ; plusieurs bénéficiaires : parts NA si τ non nul
u_446 <- u_mack_nd
u_446$valeur <- c(2, 2)
u_446$variance_processus <- 3
u_446$variance_estimation <- 5
u_446$motif_variance <- NA_character_
verifier_egal(".unites_ouverture(), un taux par unité (0,5 et 0) : valeur, parts, motif et taux de chaque unité à son taux, un bénéficiaire ou plusieurs",
              lapply(c(TRUE, FALSE), function(un) {
                as.list(ns$.unites_ouverture(u_446, lien_t(c(0.5, 0), un))[c("valeur", "variance_processus", "variance_estimation", "motif_variance",
                                                                            "taux_ouverture")])
              }),
              list(list(valeur = c(1, 0), variance_processus = c(1.25, 0), variance_estimation = c(1.25, 0), motif_variance = c(NA_character_, NA),
                        taux_ouverture = c(0.5, 0)),
                   list(valeur = c(1, 0), variance_processus = c(NA, 0), variance_estimation = c(NA, 0),
                        motif_variance = c("variance_ouverture_non_definie", NA), taux_ouverture = c(0.5, 0))))
verifier_egal(".unites_ouverture(), taux NA (spécification de B6b, § 4.3 ; M1484 ; #446) : segment sans aucun décès, valeur et parts à 0, motif NA, `exact` ; sinon erreur interne : taux NA d'un segment qui a des décès, ou nombre non nul d'un segment sans décès",
              { u <- u_446[1L, ]; u$valeur <- 0; u$variance_processus <- u$variance_estimation <- 0; u$motif_variance <- NA_character_
                lien <- function(tau, sans) list(garantie_liee = "deces", taux_ouverture = tau, un_beneficiaire = TRUE, sans_deces = sans)
                erreur <- function(...) tryCatch({ ns$.unites_ouverture(...); "aucune" }, error = function(e) substr(conditionMessage(e), 1L, 72L))
                y <- u; y$valeur <- 1
                list(as.list(ns$.unites_ouverture(u, lien(NA_real_, TRUE))[c("valeur", "statut_resultat", "variance_processus", "variance_estimation", "motif_variance", "deces", "taux_ouverture")]),
                     erreur(u, lien(NA_real_, FALSE)), erreur(u, lien_t(NA_real_, TRUE)), erreur(y, lien(NA_real_, TRUE))) },
              { e <- "erreur interne de provie : .unites_ouverture() : taux d'ouverture NA hor"
                list(list(valeur = 0, statut_resultat = "exact", variance_processus = 0, variance_estimation = 0, motif_variance = NA_character_, deces = 0, taux_ouverture = NA_real_), e, e, e) })
verifier_egal(".unites_ouverture() : nombre de taux autre que 1 ou que le nombre d'unités : erreur interne, zéro unité compris",
              vapply(list(list(u_446[c(1L, 2L, 1L), ], c(0.5, 0)), list(u_446, numeric(0)), list(u_446[0L, ], c(0.5, 0))),
                     function(x) tryCatch({ ns$.unites_ouverture(x[[1L]], lien_t(x[[2L]], TRUE)); "" }, error = conditionMessage), ""),
              paste0("erreur interne de provie : .unites_ouverture() : ", c("2 taux d'ouverture pour 3", "0 taux d'ouverture pour 2",
                                                                         "2 taux d'ouverture pour 0"), " unité(s)"))
# types des colonnes sur une sortie de zéro ligne (#326 ; ifelse() rendait statut_resultat et, sous
# plusieurs bénéficiaires, les parts en logical)
classes_ouv <- function(tau, un) {
  vapply(ns$.unites_ouverture(ns$.unites_nombre_vides(), lien_t(tau, un))[c("valeur", "statut_resultat", "variance_processus",
                                                                           "variance_estimation", "motif_variance", "deces",
                                                                           "taux_ouverture")], class, "")
}
classes_attendues <- c(valeur = "numeric", statut_resultat = "character", variance_processus = "numeric",
                       variance_estimation = "numeric", motif_variance = "character", deces = "numeric", taux_ouverture = "numeric")
verifier_egal(".unites_ouverture(.unites_nombre_vides(), …) : classes des colonnes conservées (character, numeric), un ou plusieurs bénéficiaires, τ = 0,6 et τ = 0",
              list(classes_ouv(0.6, TRUE), classes_ouv(0.6, FALSE), classes_ouv(0, TRUE), classes_ouv(0, FALSE)),
              rep(list(classes_attendues), 4L))
# τ = 0 et N̂ NA (défensif, #326) : parts NA, motif de Mack gardé, dans les deux branches ; la ligne
# de N̂ connu du même appel reste à parts 0, motif NA
u_nhat_na <- u_mack_nd
u_nhat_na$valeur <- c(NA, 2)
verifier_egal(".unites_ouverture(), τ = 0, N̂ NA (2024) et N̂ = 2 (2025), parts de Mack NA : parts NA, motif variance_non_definie en 2024 ; parts 0, motif NA en 2025 (un bénéficiaire, plusieurs)",
              lapply(c(TRUE, FALSE), function(un) ouv_t(u_nhat_na, 0, un)[c("variance_processus", "variance_estimation", "motif_variance")]),
              rep(list(data.frame(variance_processus = c(NA, 0), variance_estimation = c(NA, 0),
                                  motif_variance = c("variance_non_definie", NA), stringsAsFactors = FALSE)), 2L))
# indicateur rentes_sans_garantie_deces (#326) : population de .population_triangle() des deux côtés.
# D02a (date de fin avant la date d'effet) déclarée `exclure` pour la famille triangle sur une
# garantie souscrite (D10b, exigée par ses dossiers, déclarée `conserver`) : sa couverture est
# exclue pour triangle (garanties_couverture_exclue()), sans exclusion des dossiers
# (vue$exclu$triangle$dossiers inchangé). (a) côté rente : GS5
# (rente_conjoint de CT3, dossiers DC13 et DC15) : DC13 ne compte plus (0 ; avant : 1, DC13) ; (b)
# côté décès : GS8 deces ajoutée sur CT3 à la couverture exclue, dossier DD13 du sinistre SI13 de
# DC13 : DD13 ne compte pas comme décès compté, DC13 reste compté (1 ; avant : 0)
excl_d02a_tr <- c(lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D02a", famille = f, action = if (f == "triangle") "exclure" else "conserver")),
                  lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D10b", famille = f, action = "conserver")))
vue_d02a_tr <- function(b) ns$vue_a_date(b, D("2025-12-31"), c(b4_declarations_mesure(), list(exclusions = excl_d02a_tr)),
                                         b4_conventions_mesure())
b_ind_a <- b_r4
b_ind_a$garanties_souscrites$date_fin[b_ind_a$garanties_souscrites$id_garantie_souscrite == "GS5"] <- D("2009-01-01")
b_ind_b <- b_r4
b_ind_b$garanties_souscrites <- rbind(b_ind_b$garanties_souscrites,
                                      transform(b_ind_b$garanties_souscrites[1L, ], id_garantie_souscrite = "GS8", id_contrat = "CT3",
                                                date_fin = D("2009-01-01")))
b_ind_b$parametres <- rbind(b_ind_b$parametres, transform(b_ind_b$parametres[1L, ], id_garantie_souscrite = "GS8"))
b_ind_b$dossiers <- rbind(b_ind_b$dossiers, transform(b_ind_b$dossiers[b_ind_b$dossiers$id_dossier == "DC13", ], id_dossier = "DD13",
                                                      id_garantie_souscrite = "GS8"))
v_ind_a <- vue_d02a_tr(b_ind_a)
v_ind_b <- vue_d02a_tr(b_ind_b)
verifier_egal("indicateur rentes_sans_garantie_deces, population de .population_triangle() : (a) GS5 (rente_conjoint de CT3) à couverture exclue pour triangle : DC13 non compté (0) ; (b) dossier DD13 de SI13 sur GS8 deces à couverture exclue : ne retire pas DC13 (1, DC13) ; dossiers non exclus pour triangle (exclusion de la couverture seule) ; aucune déclaration requise",
              list(nrow(v_ind_a$bilan$declarations_requises), nrow(v_ind_b$bilan$declarations_requises),
                   ns$garanties_couverture_exclue(v_ind_a, "triangle"), ns$garanties_couverture_exclue(v_ind_b, "triangle"),
                   any(v_ind_a$exclu$triangle$dossiers), any(v_ind_b$exclu$triangle$dossiers),
                   comp_r4(v_ind_a, "rente_conjoint")$indicateurs, comp_r4(v_ind_b, "rente_conjoint")$indicateurs),
              list(0L, 0L, "GS5", "GS8", FALSE, FALSE, ind_r4("rente_conjoint", 0, "id_dossier="),
                   ind_r4("rente_conjoint", 1, "id_dossier=DC13")))
# verdict de garantie_en_vigueur_dossiers() sous D02a (#326 ; spécification de B4c, § 3.2,
# « verdict inconnu ») : GS7 rente_conjoint ajoutée sur CT2, retenue, date de fin avant la date
# d'effet, D02a sous H : ses deux dates sont inconnues dans la vue (dates_inconnues_vue()) ; elle
# « satisfait peut-être » à la survenance des décès de CT2 : verdict NA (DD10 à DD12), arrêt
# garantie_non_determinee de toute la maille (dossiers deces de CT2). Lecture des dates brutes
# (mutant) : verdict FALSE (fin < effet), unités de CT2 retirées sans arrêt.
b_d02a_h <- b_r4
b_d02a_h$garanties_souscrites <- rbind(b_d02a_h$garanties_souscrites,
                                       transform(b_d02a_h$garanties_souscrites[2L, ], id_garantie_souscrite = "GS7", id_contrat = "CT2",
                                                 date_fin = D("2009-01-01")))
b_d02a_h$parametres <- rbind(b_d02a_h$parametres, transform(b_d02a_h$parametres[b_d02a_h$parametres$id_garantie_souscrite == "GS2", ],
                                                            id_garantie_souscrite = "GS7"))
h_d02a_r4 <- lapply(ns$REFERENTIELS, function(r) list(motif = "D02a", referentiel = r, poste = "tous", valeur = "regle"))
v_d02a_h <- ns$vue_a_date(b_d02a_h, D("2025-12-31"), c(b4_declarations_mesure(), list(hypotheses = h_d02a_r4)), b4_conventions_mesure())
i_dd <- match(c("DD10", "DD11", "DD12", "DD1"), ns$valeurs_vue(v_d02a_h, "dossiers", "id_dossier"))
c_d02a_h <- comp_r4(v_d02a_h, "rente_conjoint")
verifier_egal("D02a sous H sur la version GS7 (rente_conjoint, CT2, fin avant effet) : dates inconnues dans la vue, version retenue ; verdict NA pour DD10 à DD12, TRUE pour DD1 (GS2) ; arrêt garantie_non_determinee (DD10), motif de portée maille, trois dossiers ; aucune unité",
              list(nrow(v_d02a_h$bilan$declarations_requises),
                   ns$dates_inconnues_vue(v_d02a_h, "garanties_souscrites", "date_effet")[7L],
                   ns$dates_inconnues_vue(v_d02a_h, "garanties_souscrites", "date_fin")[7L], v_d02a_h$retenu$garanties_souscrites[7L],
                   ns$garantie_en_vigueur_dossiers(v_d02a_h, "rente_conjoint", i_dd, D(c("2024-04-04", "2024-12-01", "2025-06-06", "2016-04-04"))),
                   c_d02a_h$arret, c_d02a_h$motifs, nrow(c_d02a_h$unites)),
              list(0L, TRUE, TRUE, TRUE, c(NA, NA, NA, TRUE), list(motif = "garantie_non_determinee", identifiant = "DD10"),
                   data.frame(motif = "garantie_non_determinee", table = "garanties_souscrites", colonne = NA_character_,
                              segment = NA_character_, nombre = 3L, identifiants = "DD10;DD11;DD12", stringsAsFactors = FALSE),
                   0L))
# garantie_en_vigueur_dossiers() sous un masque D02a partiel ou mêlé (#326, revue finale) : versions
# ajoutées sur CT2 (copie de GS2) ; survenances de DD10 (2024-04-04), DD11 (2024-12-01), DD12
# (2025-06-06), DD1 (2016-04-04, CT1, GS2). Un masque partiel ne naît pas d'un seul défaut D02a
# (les deux dates sont masquées) : il est injecté dans le contexte de la vue (ctx$d02a, environnement).
ajout_gs_r4 <- function(b, id, ...) {
  b$garanties_souscrites <- rbind(b$garanties_souscrites, transform(b$garanties_souscrites[2L, ], id_garantie_souscrite = id,
                                                                    id_contrat = "CT2", ...))
  b$parametres <- rbind(b$parametres, transform(b$parametres[b$parametres$id_garantie_souscrite == "GS2", ],
                                                id_garantie_souscrite = id))
  b
}
masquer_r4 <- function(v, colonne, id) {
  m <- v$ctx$base$garanties_souscrites$id_garantie_souscrite == id
  v$ctx$d02a$garanties_souscrites[[colonne]] <- list(masque = m, valeur = NULL)
  v
}
surv_dd <- D(c("2024-04-04", "2024-12-01", "2025-06-06", "2016-04-04"))
gev_dd <- function(v) ns$garantie_en_vigueur_dossiers(v, "rente_conjoint", match(c("DD10", "DD11", "DD12", "DD1"),
                                                                                  ns$valeurs_vue(v, "dossiers", "id_dossier")), surv_dd)
# (b) GS7 masquée (D02a sous H) et GS9, connue, qui couvre CT2 : TRUE (la version connue décide)
v_gev_b <- ns$vue_a_date(ajout_gs_r4(b_d02a_h, "GS9"), D("2025-12-31"), c(b4_declarations_mesure(), list(hypotheses = h_d02a_r4)),
                         b4_conventions_mesure())
# (d) GS9 d'effet connu 2025-01-01, date de fin seule masquée : 2024 exclues par l'effet (FALSE), 2025-06-06 NA
v_gev_d <- masquer_r4(vue_r4(ajout_gs_r4(b_r4, "GS9", date_effet = D("2025-01-01"))), "date_fin", "GS9")
# (e) GS9 de fin connue 2024-06-30, date d'effet seule masquée : 2024-04-04 NA, survenances postérieures FALSE
v_gev_e <- masquer_r4(vue_r4(ajout_gs_r4(b_r4, "GS9", date_fin = D("2024-06-30"))), "date_effet", "GS9")
verifier_egal("garantie_en_vigueur_dossiers(), masques D02a partiels ou mêlés (DD10, DD11, DD12, DD1) : (b) version masquée + version connue qui satisfait : TRUE ×4 ; (d) fin seule masquée, effet connu 2025-01-01 : FALSE FALSE NA TRUE ; (e) effet seul masqué, fin connue 2024-06-30 : NA FALSE FALSE TRUE",
              list(gev_dd(v_gev_b), gev_dd(v_gev_d), gev_dd(v_gev_e)),
              list(c(TRUE, TRUE, TRUE, TRUE), c(FALSE, FALSE, NA, TRUE), c(NA, FALSE, FALSE, TRUE)))
# (f) invariant (P2, M222) : une version de visibilité non déterminée est hors de la population de
# D02a, jamais masquée dans la vue, même de date de fin antérieure à sa date d'effet sous D02a
# déclaré H (GS7 sur CT2, date d'effet hors bornes comme b_nd, fin 1899-01-01) : ses dates sont lues
# brutes par .gev_brut(), aucune branche de garantie_en_vigueur_dossiers() pour un masque nd
v_gev_f <- ns$vue_a_date(ajout_gs_r4(b_r4, "GS7", date_effet = D("1900-01-01"), date_fin = D("1899-01-01")), D("2025-12-31"),
                         c(b4_declarations_mesure(), list(hypotheses = h_d02a_r4)), b4_conventions_mesure())
verifier_egal("D02a sous H, version GS7 de visibilité non déterminée, fin avant effet : date_effet et date_fin non masquées (FALSE, FALSE), non retenue (FALSE), non déterminée (TRUE)",
              list(ns$dates_inconnues_vue(v_gev_f, "garanties_souscrites", "date_effet")[7L],
                   ns$dates_inconnues_vue(v_gev_f, "garanties_souscrites", "date_fin")[7L],
                   v_gev_f$retenu$garanties_souscrites[7L], ns$.nd_vue(v_gev_f$ctx, "garanties_souscrites")[7L]),
              list(FALSE, FALSE, FALSE, TRUE))
# indicateur rentes_sans_garantie_deces, dossier décès exclu pour triangle (exclusion du dossier,
# vue$exclu$triangle$dossiers, non de la couverture) : DD1 (deces du sinistre de DC1) hors de la
# population de .population_triangle() ; DC1 compté avec DC13 (2). Avant e9c5a87 : 1, DC13.
v_ind_dd1 <- v_r4
v_ind_dd1$exclu$triangle$dossiers[ns$valeurs_vue(v_r4, "dossiers", "id_dossier") == "DD1"] <- TRUE
verifier_egal("indicateur rentes_sans_garantie_deces, DD1 exclu pour triangle (dossier, non couverture) : DC1 et DC13 comptés (2)",
              comp_r4(v_ind_dd1, "rente_conjoint")$indicateurs, ind_r4("rente_conjoint", 2, "id_dossier=DC1,DC13"))
