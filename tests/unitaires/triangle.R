# Tests du module `triangle` (R/triangle.R) : reconstitution des triangles de nombres
# (spécification de B3, docs/specifications/b3-famille-triangle-v1.md, partie A ; #246,
# critères d'acceptation 1 à 6 ; le critère 7 est la batterie de reproductibilité et la
# concordance). Exécuté par tests/test_unitaires.R : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Couples de référence : tests/references.R ; base
# construite : tests/b2_bases.R.
# Valeurs en dur : § A.4, § A.8 et § A.12 de la spécification (mesures de la consultation 0b-1),
# comparées par identical() (verifier_egal(), tolérance nulle : des entiers).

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

vues <- lapply(seq_len(nrow(COUPLES_REFERENCE)), function(i) vue_entrees(entrees_couple(i)))
names(vues) <- COUPLES_REFERENCE$couple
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
              t(vapply(COUPLES_REFERENCE$couple, function(c1) vapply(PERIODES, function(p) nrow(tri(c1, p)$cumule), 1L),
                       integer(3L))),
              matrix(c(8L, 32L, 96L, 7L, 28L, 84L, 8L, 32L, 96L, 7L, 28L, 84L, 9L, 36L, 108L, 9L, 33L, 97L, 9L, 36L, 108L,
                       9L, 33L, 97L, 10L, 40L, 120L, 9L, 36L, 108L), ncol = 3L, byrow = TRUE,
                     dimnames = list(COUPLES_REFERENCE$couple, PERIODES)))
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
              vapply(COUPLES_REFERENCE$couple, function(c1) all(vapply(PERIODES, function(p) tri(c1, p)$arrete_fin_de_periode, NA)), NA),
              stats::setNames(!(COUPLES_REFERENCE$couple %in% c("C2", "C4")), COUPLES_REFERENCE$couple))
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
vide <- list(triangles = stats::setNames(list(), character(0)), motifs = ns$.motifs_vides_triangle())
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
