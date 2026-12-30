# Tests unitaires du module `donnees` (R/donnees.R), part 4 sur 6 : logique de Kleene (lot V, G2b), espaces non ASCII, liens de conjoint, dossier de rente non ouvert, D03d.
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_donnees.R.
source(file.path(racine, "tests", "aides_donnees.R"), local = TRUE)

section("donnees : règles V de G2b en logique de Kleene sous un refus de valeur (#105, lot V, G2b ; M810 ; D-G2-2, R-G2a-1 à titre provisoire)")
# Conversion G2b : D10c, D10d, D14 en mode kleene ; .garantie_en_vigueur3() et .couverture3() à
# trois valeurs (argument `inconnues`, NULL par défaut : lecture inchangée pour .maintien_d11(),
# D11a et D11b, encore en mode bloquee), garde du collège restreinte aux causes de forme ou de
# portée table (M626) ; formules en arbre, verdict et pertinence exacts (.arbre3() :
# conditionnement sur les cellules partagées, propagation de couples). Sur 25ee736, chaque cas
# ci-dessous est une règle bloquée (aucune détection, une ligne non exécutée de cause le motif du
# refus) ; les oracles (constat de simulation) appellent les noyaux sur un contexte simulé.
g2b_v105 <- function(b, code, table, arrete = A, ...) {
  r <- cb(b, arrete, ...)
  list(det = unique(ligne(r$controles, code, table)$identifiants), ne = ligne(r$controles_non_executes, code, table)$cause)
}
# (1) .arbre3() : c XOR d (deux feuilles qui lisent c et d) : inconnu, c et d pertinentes ; c ET NON c
# (cellule partagée) : faux déterminé (Kleene naïf : inconnu) ; c OU vrai : vrai ; c ET d, d privée
# toujours fausse : faux
f_c <- ns$.feuille3("c", function(sigs) list(c = c(TRUE, FALSE)), function(a, n) a$c)
f_d <- ns$.feuille3("d", function(sigs) list(d = c(TRUE, FALSE)), function(a, n) a$d)
non3 <- function(x) ns$.noeud3("non", list(x))
xor3 <- ns$.noeud3("ou", list(ns$.noeud3("et", list(f_c, non3(f_d))), ns$.noeud3("et", list(non3(f_c), f_d))))
verifier_egal("#105, G2b, .arbre3() : XOR : inconnu, c et d pertinentes ; c ET NON c : faux ; c OU vrai : vrai ; c ET faux : faux",
              list(ns$.arbre3(xor3)[c("v", "pert")], ns$.arbre3(ns$.noeud3("et", list(f_c, non3(f_c))))$v,
                   ns$.arbre3(ns$.noeud3("ou", list(f_c, ns$.constante3(TRUE))))$v,
                   ns$.arbre3(ns$.noeud3("et", list(f_c, ns$.constante3(FALSE))))$v),
              list(list(v = NA, pert = c("c", "d")), FALSE, TRUE, FALSE))
# (2) D10c : DO2 (rente_education, GS3) et DO1 (décès, GS1) de SI1 ; sans DO1 : DO2 détecté.
# (a) code de GS1 refusé, sans DO1 : décès souscrit possible, inconnu (hors_domaine) ; (b) code de
# GS3 refusé, avec DO1 : faux (DO1 est un dossier décès ; si GS3 était décès, DO2 le serait) ;
# (c) survenance refusée, sans DO1 : inconnu (D02c) ; (d) GS1 sans date d'effet (D03i, défaut
# latent (ii)), sans DO1, à l'extraction et à A0 : inconnu (D03i) ; (e) fin de GS1 refusée (défaut
# latent (i) : lue brute avant), sans DO1 : inconnu (D02c) ; (f) couplage : GS1 d'effet 1901-01-01
# finie le 2019-12-31 et GS5 décès du 2020-01-01, survenance refusée, sans DO1 : une version couvre
# toute survenance, DO2 détecté (Kleene naïf, version par version : inconnu)
sans_do1_g2b <- function(f = identity) avec(function(b) { b$dossiers <- b$dossiers[-1L, ]; f(b) })
verifier_egal("#105, G2b, D10c : code du décès refusé : inconnu ; code de la garantie du dossier refusé avec DO1 : faux ; survenance refusée : inconnu ; date d'effet manquante (D03i) : inconnu, à A et à A0 ; fin refusée : inconnu ; deux versions complémentaires sous une survenance refusée : détecté",
              list(g2b_v105(sans_do1_g2b(), "D10c", "dossiers"),
                   g2b_v105(sans_do1_g2b(function(b) { b$garanties_souscrites$code_garantie[1L] <- "zzz"; b }), "D10c", "dossiers"),
                   g2b_v105(avec(function(b) { b$garanties_souscrites$code_garantie[3L] <- "zzz"; b }), "D10c", "dossiers"),
                   g2b_v105(sans_do1_g2b(function(b) { b$sinistres$date_survenance[1L] <- D("1850-01-01"); b }), "D10c", "dossiers"),
                   g2b_v105(sans_do1_g2b(function(b) { b$garanties_souscrites$date_effet[1L] <- NA; b }), "D10c", "dossiers"),
                   g2b_v105(sans_do1_g2b(function(b) { b$garanties_souscrites$date_effet[1L] <- NA; b }), "D10c", "dossiers", A0),
                   g2b_v105(sans_do1_g2b(function(b) { b$garanties_souscrites$date_fin[1L] <- D("1850-01-01"); b }), "D10c", "dossiers"),
                   g2b_v105(sans_do1_g2b(function(b) {
                     g5 <- b$garanties_souscrites[1L, ]; g5$id_garantie_souscrite <- "GS5"; g5$date_effet <- D("2020-01-01")
                     b$garanties_souscrites$date_effet[1L] <- D("1901-01-01"); b$garanties_souscrites$date_fin[1L] <- D("2019-12-31")
                     b$garanties_souscrites <- rbind(b$garanties_souscrites, g5)
                     b$sinistres$date_survenance[1L] <- D("1850-01-01"); b }), "D10c", "dossiers")),
              list(detecte_v105("DO2"), ecarte_v105("hors_domaine"), detecte_v105(character(0)), ecarte_v105("D02c"),
                   ecarte_v105("D03i"), ecarte_v105("D03i"), ecarte_v105("D02c"), detecte_v105("DO2")))
# (3) D10d : EV7, passage_invalidite de SI2 (dossier DO3 sur GS2, incapacite) : détecté. (a) code de
# GS2 refusé : invalidité possible, inconnu ; (b) type de EV1 (SI2) refusé : passage possible non
# couvert, inconnu, EV7 détecté ; sans dossier : SI3 (AS1), couvert par AF1 (CT1, ensemble) et GS5
# (invalidite, CT1, ensemble) : non détecté ; (c) survenance de SI3 refusée : inconnu (D02c) ;
# (d) début de AF1 refusé : inconnu ; (e) GS5 sans date d'effet (D03i), à A et à A0 : inconnu ;
# (f) contrat individuel CT2 (AS2) de nature refusée et de date d'effet manquante (D03i), SI3 de
# AS2 : couverture possible, inconnu
verifier_egal("#105, G2b, D10d : code refusé : inconnu ; type refusé : inconnu ; sans dossier, couvert : rien ; survenance refusée, début d'affiliation refusé, date d'effet manquante (D03i, à A et à A0), contrat individuel de nature refusée et sans date d'effet : inconnu",
              list(g2b_v105(avec(ev7), "D10d", "evenements"),
                   g2b_v105(avec(function(b) { b <- ev7(b); b$garanties_souscrites$code_garantie[2L] <- "zzz"; b }), "D10d", "evenements"),
                   g2b_v105(avec(function(b) { b <- ev7(b); b$evenements$type_evenement[1L] <- "zzz"; b }), "D10d", "evenements"),
                   g2b_v105(sd_v105(), "D10d", "evenements"),
                   g2b_v105(sd_v105(function(b) { b$sinistres$date_survenance[3L] <- D("1850-01-01"); b }), "D10d", "evenements"),
                   g2b_v105(sd_v105(function(b) { b$affiliations$date_debut[1L] <- D("1850-01-01"); b }), "D10d", "evenements"),
                   g2b_v105(sd_v105(function(b) { b$garanties_souscrites$date_effet[5L] <- NA; b }), "D10d", "evenements"),
                   g2b_v105(sd_v105(function(b) { b$garanties_souscrites$date_effet[5L] <- NA; b }), "D10d", "evenements", A0),
                   g2b_v105(sd_v105(function(b) { b$contrats$nature_contrat[2L] <- "zzz"; b$contrats$date_effet[2L] <- NA
                                                  b$garanties_souscrites$id_contrat[5L] <- "CT2"; b }, "AS2"), "D10d", "evenements")),
              list(detecte_v105("EV7"), ecarte_v105("hors_domaine"), ecarte_v105("hors_domaine", "EV7"), detecte_v105(character(0)),
                   ecarte_v105("D02c"), ecarte_v105("D02c"), ecarte_v105("D03i"), ecarte_v105("D03i"), ecarte_v105("hors_domaine")))
# (4) D14 (base de la section D14 : GS6 double_effet, conjoint ME2, enfant ME1 de 14 ans, limite 18) :
# conjoint_vise refusé, lien du conjoint refusé, naissance de l'enfant refusée (posthume, sous la
# limite ou atteinte), valeur du paramètre age_limite refusée (cause D09, le motif ; non
# parametre_non_defini), survenance refusée, nature refusée, code de la garantie du dossier décès
# refusé : inconnu ; sans conventions$limite_age, lien refusé : candidat (declaration_absente)
d14_v105 <- function(f, conv = cv34) {
  r <- controler_base(f(d14_34()), A, s34(1000), conv)
  list(co = co34(r, "D14"), ne = ne34(r, "D14"))
}
verifier_egal("#105, G2b, D14 : conjoint_vise, lien, naissance, age_limite, survenance, nature, code du dossier décès refusés : inconnu, cause le motif ; sans convention, lien refusé : candidat",
              list(d14_v105(identity),
                   d14_v105(function(b) { b$garanties_souscrites$conjoint_vise[5L] <- "zzz"; b }),
                   d14_v105(function(b) { b$famille$lien[2L] <- "zzz"; b }),
                   d14_v105(function(b) { b$famille$date_naissance[1L] <- D("1850-01-01"); b }),
                   d14_v105(function(b) { b$parametres$valeur[9L] <- -5; b }),
                   d14_v105(function(b) { b$sinistres$date_survenance[1L] <- D("1850-01-01"); b }),
                   d14_v105(function(b) { b$sinistres$nature_sinistre[1L] <- "zzz"; b }),
                   d14_v105(function(b) { b$garanties_souscrites$code_garantie[1L] <- "zzz"; b }),
                   d14_v105(function(b) { b$famille$lien[2L] <- "zzz"; b }, list(age = "revolu"))),
              c(list(list(co = "sinistres exacte SI1", ne = character(0))),
                lapply(c("hors_domaine", "hors_domaine", "D02c", "D09", "D02c", "hors_domaine", "hors_domaine", "declaration_absente"),
                       function(x) list(co = character(0), ne = paste("sinistres NA", x)))))
# (5) collège refusé (M626) : appel interne de .garantie_en_vigueur3() avec `inconnues` : colonne
# refusée pour sa valeur (collège blanc de GS1, chaine_vide ou hors domaine : valeur inconnue) :
# lecture existentielle, sans erreur (GS1, seule version décès de CT1, de collège opaque : peut
# valoir « ensemble » ou non, inconnu) ; cause de forme (colonne en nombre) : erreur interne ; avec
# `inconnues` NULL (mode bloquee) : erreur interne inchangée sur toute cause
ctx_col <- function(x) ctx_v105(avec(function(b) { b$garanties_souscrites$college[1L] <- x; b }), A)
gev_col <- function(ctx, inconnues) tryCatch({
  g <- ns$.garantie_en_vigueur3(ctx, "deces", list(contrat = "CT1", college = "ensemble"), as.numeric(D("2025-01-10")),
                                inconnues = inconnues)
  if (is.null(inconnues)) g$valeurs else ns$.arbre3(g$arbres[[1L]])$v
}, error = function(e) "erreur interne")
ctx_forme <- ctx_v105(avec(function(b) { b$garanties_souscrites$college <- seq_len(4L); b }), A)
inc_col <- list(survenance = NA_character_, college = NA_character_)
verifier_egal("#105, G2b, M626 : collège refusé pour sa valeur : lecture existentielle (GS1 : inconnu) ; cause de forme : erreur interne ; mode bloquee : erreur interne sur un refus de valeur",
              list(!is.null(ns$.lignes_refusees(ctx_col("en semble"), "garanties_souscrites", "college")),
                   gev_col(ctx_col("en semble"), inc_col), gev_col(ctx_forme, inc_col), gev_col(ctx_col("en semble"), NULL)),
              list(TRUE, NA, "erreur interne", "erreur interne"))
# (6a) .garantie_en_vigueur3() (décès, contrat C1, collège a) : une à trois versions (code, collège a
# ou b, effet, fin ou absente), cellules inconnues tirées parmi la survenance, le collège de
# l'élément, et le code, le collège, l'effet, la fin et la présence de chaque version (quatre au plus)
sim_gev <- function(nb) avec_graine_v105(vapply(seq_len(nb), function(k) {
  m <- sample(1:3, 1L)
  e <- sample(J, m, replace = TRUE)
  f <- ifelse(runif(m) < 0.4, NA, pmin(e + sample(0:8, m, replace = TRUE), max(J)))
  gs <- data.frame(id_garantie_souscrite = paste0("G", 1:m), id_contrat = "C1", stringsAsFactors = FALSE,
                   code_garantie = sample(c("deces", "incapacite"), m, replace = TRUE, prob = c(0.75, 0.25)),
                   college = sample(c("a", "b"), m, replace = TRUE, prob = c(0.7, 0.3)), date_effet = e, date_fin = f)
  s0 <- sample(J, 1L)
  cand <- c("s", "ce", as.vector(outer(c("code_garantie", "college", "date_effet", "date_fin", "p"), 1:m, paste, sep = "|")))
  cel <- cand[sample.int(length(cand))][seq_len(sample(0:4, 1L))]
  inc <- list(); nd <- rep(FALSE, m); doms <- list()
  for (z in cel) {
    if (z == "s") { doms[["sinistres.date_survenance\r1"]] <- J; next }
    if (z == "ce") { doms[["garanties_souscrites.college\r9"]] <- c("a", "b", "x", "y"); next }
    y <- strsplit(z, "|", fixed = TRUE)[[1L]]; j <- as.integer(y[2L])
    if (y[1L] == "p") { nd[j] <- TRUE; doms[[paste0("garanties_souscrites\r", j)]] <- c(TRUE, FALSE); next }
    tc <- paste0("garanties_souscrites.", y[1L])
    inc[[tc]] <- c(inc[[tc]], j)
    doms[[paste0(tc, "\r", j)]] <- switch(y[1L], code_garantie = dom_code_g2b, college = c("a", "b", "x", "y"), date_effet = J,
                                         date_fin = c(J, NA))
  }
  ctx <- ctx_g2b(list(garanties_souscrites = gs), inc, list(garanties_souscrites = nd))
  sid <- if ("s" %in% cel) "sinistres.date_survenance\r1" else NA_character_
  cid <- if ("ce" %in% cel) "garanties_souscrites.college\r9" else NA_character_
  x <- env_g2b$.garantie_en_vigueur3(ctx, "deces", list(contrat = "C1", college = "a"), s0, inconnues = list(survenance = sid, college = cid))
  noyau <- ns$.arbre3(x$arbres[[1L]])
  o <- enum_g2b(doms, function(g) {
    s <- val_g2b(g, "sinistres.date_survenance\r1", s0); ce <- val_g2b(g, "garanties_souscrites.college\r9", "a")
    Reduce(`|`, lapply(1:m, function(j) {
      v <- function(c1) val_g2b(g, paste0("garanties_souscrites.", c1, "\r", j), gs[[c1]][j])
      ef <- v("date_effet"); fi <- v("date_fin")
      val_g2b(g, paste0("garanties_souscrites\r", j), TRUE) & v("code_garantie") == "deces" & v("college") == ce & ef <= s &
        (is.na(fi) | fi >= s)
    }), FALSE)
  })
  egal_g2b(noyau, o)
}, NA))
# (6b) .couverture3() (assuré AS1) : une ou deux affiliations, un contrat individuel ou non, cellules
# inconnues tirées parmi la date de l'élément, et le début, la fin, le terme, la nature, la présence
# et la partie de fin (connue, non connue ou non déterminée, vue partielle) de chaque ligne
sim_cv <- function(nb) avec_graine_v105(vapply(seq_len(nb), function(k) {
  ma <- sample(1:2, 1L); mc <- sample(0:1, 1L)
  db <- sample(J, ma, replace = TRUE)
  af <- data.frame(id_affiliation = paste0("A", 1:ma), id_assure = "AS1", id_contrat = "C1", college = "a", date_debut = db,
                   date_fin = ifelse(runif(ma) < 0.4, NA, pmin(db + sample(0:8, ma, replace = TRUE), max(J))), stringsAsFactors = FALSE)
  base <- list(affiliations = af)
  if (mc == 1L) {
    de <- sample(J, 1L)
    base$contrats <- data.frame(id_contrat = "C2", id_assure = "AS1", nature_contrat = sample(c("individuel", "collectif_obligatoire"), 1L),
                                date_effet = de, date_fin = if (runif(1L) < 0.5) NA else min(de + sample(0:8, 1L), max(J)),
                                date_terme = if (runif(1L) < 0.5) NA else min(de + sample(0:8, 1L), max(J)), stringsAsFactors = FALSE)
  }
  parties <- if (runif(1L) < 0.5) list() else lapply(base, function(x) sample(c(TRUE, FALSE, NA), nrow(x), replace = TRUE, prob = c(0.6, 0.2, 0.2)))
  d0 <- sample(J, 1L)
  cand <- c("d", paste0("affiliations|", as.vector(outer(c("date_debut", "date_fin", "p"), 1:ma, paste, sep = "|"))),
            if (mc == 1L) paste0("contrats|", c("date_effet", "date_fin", "date_terme", "nature_contrat", "p"), "|1"))
  cel <- cand[sample.int(length(cand))][seq_len(sample(0:3, 1L))]
  inc <- list(); nd <- lapply(base, function(x) rep(FALSE, nrow(x))); doms <- list()
  for (z in cel) {
    if (z == "d") { doms[["sinistres.date_survenance\r1"]] <- J; next }
    y <- strsplit(z, "|", fixed = TRUE)[[1L]]; t <- y[1L]; l <- as.integer(y[3L])
    if (y[2L] == "p") { nd[[t]][l] <- TRUE; doms[[paste0(t, "\r", l)]] <- c(TRUE, FALSE); next }
    tc <- paste(t, y[2L], sep = ".")
    inc[[tc]] <- c(inc[[tc]], l)
    doms[[paste0(tc, "\r", l)]] <- if (y[2L] == "nature_contrat") ns$.domaine3(list(dico = d), "contrats", "nature_contrat") else
      if (y[2L] %in% c("date_fin", "date_terme")) c(J, NA) else J
  }
  # partie non déterminée : cellule de la ligne retenue (date de saisie de fin), ou de la ligne non
  # déterminée (rattachée à la ligne)
  for (t in names(parties)) for (l in which(is.na(parties[[t]]))) {
    doms[[if (nd[[t]][l]) paste0(t, "\r", l, "\rp") else paste0(t, ".date_saisie_fin\r", l)]] <- c(TRUE, FALSE)
  }
  ctx <- ctx_g2b(base, inc, nd, parties)
  did <- if ("d" %in% cel) "sinistres.date_survenance\r1" else NA_character_
  cv <- env_g2b$.couverture3(ctx, "AS1", d0, inconnues = list(date = did))
  fe <- attr(cv, "feuilles")
  noyau <- ns$.arbre3(if (length(fe) > 0L) ns$.noeud3("ou", fe) else ns$.constante3(FALSE))
  o <- enum_g2b(doms, function(g) {
    dt <- val_g2b(g, "sinistres.date_survenance\r1", d0)
    Reduce(`|`, lapply(names(base), function(t) Reduce(`|`, lapply(seq_len(nrow(base[[t]])), function(l) {
      v <- function(c1) val_g2b(g, paste0(t, ".", c1, "\r", l), base[[t]][[c1]][l])
      deb <- v(if (t == "affiliations") "date_debut" else "date_effet"); fi <- v("date_fin")
      te <- if (t == "contrats") v("date_terme") else NA
      pa <- if (length(parties) == 0L) TRUE else if (is.na(parties[[t]][l])) {
        val_g2b(g, if (nd[[t]][l]) paste0(t, "\r", l, "\rp") else paste0(t, ".date_saisie_fin\r", l), NA)
      } else parties[[t]][l]
      r <- val_g2b(g, paste0(t, "\r", l), TRUE) & deb <= dt & (is.na(te) | dt <= te) & (is.na(fi) | dt <= fi | !pa)
      if (t == "contrats") r <- r & v("nature_contrat") %in% "individuel"
      r
    }), FALSE)), FALSE)
  })
  egal_g2b(noyau, o)
}, NA))
# (6e) D14 (.verdict_d14_3(), `ne` faux, limite atteinte, âge révolu) : SI1 décès instruit (survenance
# du 2025-01-01 au 2025-01-15), DO1 (GS1, décès), GS6 double_effet (C1, effet), conjoint ME2 (lien
# conjoint, décès absent ou daté), enfant ME1 scolarisé (naissance du 2007-01-01 au 2007-01-15 :
# 17 ou 18 ans à la survenance), age_limite 18 de GS6 ; cellules tirées parmi la survenance, la
# naissance et la situation de ME1, le décès, le lien et la présence de ME2, conjoint_vise et
# l'effet de GS6, la valeur d'age_limite, le code de GS1 (cellule partagée par le dossier décès, la
# version candidate et le dossier double_effet ; trois au plus)
verifier_egal("#105, G2b, constat de simulation (graine 20261125) : .garantie_en_vigueur3() 300 cas, .couverture3() 300 cas, D10c 200, D10d 200, D14 200 (cellules partagées, cellule comparée elle-même inconnue) : verdict et cellules pertinentes (index_pertinent) des noyaux égaux à l'énumération exhaustive",
              list(sum(sim_gev(300L)), sum(sim_cv(300L)), sum(sim_d10c(200L)), sum(sim_d10d(200L)), sum(sim_d14(200L))),
              list(300L, 300L, 200L, 200L, 200L))
# --- Reprise de G2b (audit : B1, M1, m1, m2 ; actuary : Q1, Q5, garde de .couverture3()) ---
# (7) B1 : sans conventions$limite_age, valeur d'age_limite de GS6 refusée (D09) : les paramètres
# de limite ne sont pas lus (l'enfant né compte comme `ne`) ; deux membres (conjoint ME2 et enfant
# ME1) : candidat, declaration_absente, à A et à A0 (avant la reprise : erreur interne de
# .cause_nd() à A0) ; un seul membre (ME1, aucun conjoint) : aucun candidat, D14 exécutée, rien
# (avant : erreur interne « feuille sans représentant »). M1 : cellule partagée ou privée sans
# représentant : erreur interne de .arbre3()
d14_sc <- function(un_membre, arrete) tryCatch({
  b <- d14_34(); b$parametres$valeur[9L] <- -5
  if (un_membre) b$famille <- b$famille[b$famille$id_membre != "ME2", ]
  ne34(controler_base(b, arrete, s34(1000), list(age = "revolu")), "D14")
}, error = function(e) conditionMessage(e))
f_vide <- function() ns$.feuille3("c", function(sigs) list(), function(a, n) a$c %in% TRUE)
err_arbre <- function(x) tryCatch(ns$.arbre3(x)$v, error = function(e) sub(" :.*$", "", sub("^.*\\.arbre3\\(\\) : ", "", conditionMessage(e))))
verifier_egal("#105, G2b, B1 : sans convention, age_limite refusée : deux membres, candidat (declaration_absente) à A et à A0 ; un membre, rien, sans erreur ; M1 : cellule sans représentant, partagée ou privée : erreur interne",
              list(d14_sc(FALSE, A), d14_sc(FALSE, A0), d14_sc(TRUE, A), d14_sc(TRUE, A0),
                   grepl("erreur interne", tryCatch(ns$.arbre3(ns$.noeud3("ou", list(f_vide(), f_vide()))), error = function(e) conditionMessage(e))),
                   grepl("erreur interne", tryCatch(ns$.arbre3(f_vide()), error = function(e) conditionMessage(e)))),
              list("sinistres NA declaration_absente", "sinistres NA declaration_absente", character(0), character(0), TRUE, TRUE))
# (8) garde de .couverture3() : collège et inconnues ensemble : erreur interne jusqu'à G2c ; retirée à la
# conversion G2c (E-13 (e)) : lecture à trois valeurs dans le collège, AF1 (ensemble) couvre SI1
# (2025-01-10) dans le collège ensemble (vrai), non dans le collège cadres (faux)
cv_col_g2c <- function(college) {
  cv <- ns$.couverture3(ctx_v105(base_ref, A), "AS1", as.numeric(D("2025-01-10")), college = college, inconnues = list(date = NA_character_))
  fe <- attr(cv, "feuilles")
  ns$.arbre3(if (length(fe) > 0L) ns$.noeud3("ou", fe) else ns$.constante3(FALSE))$v
}
verifier_egal("#105, G2b (8), garde retirée à G2c (E-13 (e)) : .couverture3() avec collège et inconnues : AF1 couvre SI1 dans le collège ensemble, non dans le collège cadres",
              list(cv_col_g2c("ensemble"), cv_col_g2c("cadres")), list(TRUE, FALSE))
# (9) Q5 d'`actuary` : parametre_non_defini lu de façon existentielle ; age_limite de GS6 absent,
# situation du conjoint ME2 refusée (sans rapport avec la limite) : SI1 non détecté, ligne
# parametre_non_defini (avant la reprise : aucune ligne, faute de lecture des seules présences)
verifier_egal("#105, G2b, Q5 : age_limite absent, situation du conjoint refusée : parametre_non_defini, aucune détection",
              d14_v105(function(b) { b$parametres <- b$parametres[b$parametres$id_garantie_souscrite != "GS6", ]
                                     b$famille$situation[2L] <- "zzz"; b }),
              list(co = character(0), ne = "sinistres NA parametre_non_defini"))
# (10) invariance de bout en bout au collège refusé (audit de G2b, m2) : collège de GS1, GS3, GS2,
# GS5, GS6 refusé sous deux valeurs hors domaine (« en semble », « x y ») : bilan identique ; sous
# la valeur blanche (chaine_vide) : mêmes lignes, cause chaine_vide au lieu de hors_domaine ; GS2
# (incapacite) n'est pas candidate pour EV7 (version invalidite attendue) : EV7 reste détecté
col_cas <- list(
  d10c_gs1 = function(x) list(sans_do1_g2b(function(b) { b$garanties_souscrites$college[1L] <- x; b }), A, "D10c"),
  d10c_gs3 = function(x) list(sans_do1_g2b(function(b) { b$garanties_souscrites$college[3L] <- x; b }), A, "D10c"),
  d10c_gs1_A0 = function(x) list(sans_do1_g2b(function(b) { b$garanties_souscrites$college[1L] <- x; b }), A0, "D10c"),
  d10d_gs2 = function(x) list(avec(function(b) { b <- ev7(b); b$garanties_souscrites$college[2L] <- x; b }), A, "D10d"),
  d10d_gs5 = function(x) list(sd_v105(function(b) { b$garanties_souscrites$college[5L] <- x; b }), A, "D10d"),
  d14_gs6 = function(x) list(within(d14_34(), garanties_souscrites$college[5L] <- x), A, "D14"),
  d14_gs1 = function(x) list(within(d14_34(), garanties_souscrites$college[1L] <- x), A, "D14"))
col_inv <- vapply(names(col_cas), function(nm) {
  rs <- lapply(c("en semble", "x y", " "), function(x) {
    z <- col_cas[[nm]](x)
    r <- if (z[[3L]] == "D14") controler_base(z[[1L]], z[[2L]], s34(1000), cv34) else cb(z[[1L]], z[[2L]])
    list(det = ligne(r$controles, z[[3L]])$identifiants, ne = ligne(r$controles_non_executes, z[[3L]])$cause)
  })
  blanc <- rs[[3L]]; blanc$ne <- sub("^chaine_vide$", "hors_domaine", blanc$ne)
  if (identical(rs[[1L]], rs[[2L]]) && identical(rs[[1L]], blanc)) paste(c(rs[[1L]]$det, rs[[1L]]$ne), collapse = " ") else "DIFFERENT"
}, "")
verifier_egal("#105, G2b, collège refusé de bout en bout (D10c, D10d, D14 ; sept cas) : bilan invariant à la valeur refusée, cause chaine_vide sous la valeur blanche",
              unname(col_inv), c("hors_domaine", "hors_domaine", "hors_domaine", "EV7", "hors_domaine", "hors_domaine", "hors_domaine"))
# (11) oracles de l'audit de G2b (m2 ; constat de simulation, graines 777 et 4242) : D10d à deux
# dossiers (retenus, non déterminés ou absents), quatre versions sur deux contrats, collèges
# refusés (versions, affiliation), nature du contrat individuel ; D14 sans convention à deux dossiers
# décès et deux versions double_effet, collèges et effets refusés : verdict et cellules pertinentes
# égaux à l'énumération exhaustive (collège : a, b et deux valeurs neuves)
COL <- c("a", "b", "x", "y")
sim_d10d_col <- function(nb) ns$avec_graine(777L, vapply(seq_len(nb), function(k) {
  etats <- sample(c("retenu", "nd", "absent"), 2L, TRUE)
  ed <- sample(J, 4L, TRUE)
  gs <- data.frame(id_garantie_souscrite = c("G1", "G2", "G3", "G4"), id_contrat = c("C1", "C1", "C1", "C2"),
                   code_garantie = c("incapacite", "invalidite", "invalidite", "invalidite"),
                   college = c(sample(c("a", "b"), 3L, TRUE), NA), date_effet = ed,
                   date_fin = ifelse(runif(4) < .5, NA, pmin(ed + sample(0:8, 4, TRUE), max(J))), stringsAsFactors = FALSE)
  da <- sample(J, 1L); dc <- sample(J, 1L)
  af <- data.frame(id_affiliation = "AF1", id_assure = "AS1", id_contrat = "C1", college = sample(c("a", "b"), 1L), date_debut = da,
                   date_fin = if (runif(1) < .5) NA else min(da + sample(0:8, 1), max(J)), stringsAsFactors = FALSE)
  ct <- data.frame(id_contrat = "C2", id_assure = "AS1", nature_contrat = sample(c("individuel", "collectif_obligatoire"), 1L), date_effet = dc,
                   date_fin = NA_real_, date_terme = NA_real_, stringsAsFactors = FALSE)
  dos <- data.frame(id_dossier = c("DO1", "DO2"), id_sinistre = "SI1", id_garantie_souscrite = c("G1", "G2"), stringsAsFactors = FALSE)
  keep <- etats != "absent"; dos <- dos[keep, , drop = FALSE]; et <- etats[keep]
  s0 <- sample(J, 1L)
  base <- list(evenements = data.frame(id_evenement = "EV1", id_sinistre = "SI1", type_evenement = "passage_invalidite", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = "SI1", id_assure = "AS1", date_survenance = s0, stringsAsFactors = FALSE),
               dossiers = dos, garanties_souscrites = gs, affiliations = af, contrats = ct)
  cand <- c("s", "col1", "col2", "col3", "colaf", "code3", "effet3", "nat")
  cel <- tirer_g2b(cand, 3L)
  inc <- list(); nd <- list(dossiers = et == "nd"); doms <- list()
  for (j in which(et == "nd")) doms[[paste0("dossiers\r", j)]] <- c(TRUE, FALSE)
  ajouter <- function(tc, j, dom) { inc[[tc]] <<- c(inc[[tc]], j); doms[[paste0(tc, "\r", j)]] <<- dom }
  for (z in cel) switch(z, s = ajouter("sinistres.date_survenance", 1L, J),
                        col1 = ajouter("garanties_souscrites.college", 1L, COL), col2 = ajouter("garanties_souscrites.college", 2L, COL),
                        col3 = ajouter("garanties_souscrites.college", 3L, COL), colaf = ajouter("affiliations.college", 1L, COL),
                        code3 = ajouter("garanties_souscrites.code_garantie", 3L, dom_code_g2b),
                        effet3 = ajouter("garanties_souscrites.date_effet", 3L, J),
                        nat = ajouter("contrats.nature_contrat", 1L, ns$.domaine3(list(dico = d), "contrats", "nature_contrat")))
  ctx <- ctx_g2b(base, inc, nd)
  r <- tryCatch(env_g2b$.verdict_d10d(ctx, character(0)), error = function(e) NULL)
  if (is.null(r)) return(FALSE)
  noyau <- list(v = as.vector(r)[1L], pert = pert_ip(attr(r, "index_pertinent"), 1L))
  o <- enum_g2b(doms, function(g) {
    v <- function(tc, j, x) val_g2b(g, paste0(tc, "\r", j), x)
    s <- v("sinistres.date_survenance", 1L, s0)
    colv <- function(j) v("garanties_souscrites.college", j, gs$college[j])
    ver <- function(j, contrat, college) {
      fi <- gs$date_fin[j]; ef <- v("garanties_souscrites.date_effet", j, gs$date_effet[j])
      r <- gs$id_contrat[j] == contrat & v("garanties_souscrites.code_garantie", j, gs$code_garantie[j]) == "invalidite" &
        ef <= s & (is.na(fi) | fi >= s)
      if (!is.null(college)) r <- r & !is.na(colv(j)) & colv(j) == college
      r
    }
    inv <- function(contrat, college) Reduce(`|`, lapply(1:4, function(j) ver(j, contrat, college)))
    pres <- function(q) if (et[q] == "nd") val_g2b(g, paste0("dossiers\r", q), TRUE) else rep(TRUE, nrow(g))
    jg <- match(dos$id_garantie_souscrite, gs$id_garantie_souscrite)
    par_dos <- lapply(seq_along(et), function(q) pres(q) & inv(gs$id_contrat[jg[q]], colv(jg[q])))
    couvert <- Reduce(`|`, par_dos, FALSE)
    if (!any(et == "retenu")) {
      absents <- Reduce(`&`, lapply(seq_along(et), function(q) !pres(q)), TRUE)
      cva <- af$date_debut <= s & (is.na(af$date_fin) | s <= af$date_fin) & inv("C1", v("affiliations.college", 1L, af$college))
      cvc <- v("contrats.nature_contrat", 1L, ct$nature_contrat) %in% "individuel" & ct$date_effet <= s & inv("C2", NULL)
      couvert <- couvert | (absents & (cva | cvc))
    }
    !couvert
  })
  ok <- egal_g2b(noyau, o)
  ok
}, NA))

sim_d14_col <- function(nb) ns$avec_graine(4242L, vapply(seq_len(nb), function(k) {
  s0 <- sample(J, 1L); e <- sample(J, 4L, TRUE)
  et <- sample(c("retenu", "nd"), 2L, TRUE)
  gs <- data.frame(id_garantie_souscrite = c("G1", "G2", "G5", "G6"), id_contrat = "C1",
                   code_garantie = c("deces", "deces", "double_effet", "double_effet"),
                   college = sample(c("a", "b"), 4L, TRUE), date_effet = e, date_fin = NA,
                   conjoint_vise = c(NA, NA, "marie", "marie"), prolongation_handicap = c(NA, NA, FALSE, FALSE), stringsAsFactors = FALSE)
  base <- list(sinistres = data.frame(id_sinistre = "SI1", nature_sinistre = "deces", date_survenance = s0, date_instruction = as.numeric(D("2025-02-01")), stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = c("DO1", "DO2"), id_sinistre = "SI1", id_garantie_souscrite = c("G1", "G2"), stringsAsFactors = FALSE),
               garanties_souscrites = gs,
               parametres = data.frame(id_garantie_souscrite = character(0), parametre = character(0), valeur = numeric(0), stringsAsFactors = FALSE),
               famille = data.frame(id_membre = c("ME1", "ME2"), id_sinistre = "SI1", lien = c("enfant", "conjoint"), date_naissance = c(NA, as.numeric(D("1968-01-01"))),
                                    situation = c("a_naitre", NA), date_deces = c(NA, NA), stringsAsFactors = FALSE))
  cel <- tirer_g2b(c("s", "c1", "c2", "c5", "c6", "e5", "e6"), 4L)
  inc <- list(); nd <- list(dossiers = et == "nd", famille = c(FALSE, FALSE)); doms <- list()
  for (j in which(et == "nd")) doms[[paste0("dossiers\r", j)]] <- c(TRUE, FALSE)
  ajouter <- function(tc, j, dom) { inc[[tc]] <<- c(inc[[tc]], j); doms[[paste0(tc, "\r", j)]] <<- dom }
  for (z in cel) switch(z, s = ajouter("sinistres.date_survenance", 1L, J),
                        c1 = ajouter("garanties_souscrites.college", 1L, COL), c2 = ajouter("garanties_souscrites.college", 2L, COL),
                        c5 = ajouter("garanties_souscrites.college", 3L, COL), c6 = ajouter("garanties_souscrites.college", 4L, COL),
                        e5 = ajouter("garanties_souscrites.date_effet", 3L, J), e6 = ajouter("garanties_souscrites.date_effet", 4L, J))
  ctx <- ctx_g2b(base, inc, nd)
  x <- tryCatch(env_g2b$.verdict_d14_3(ctx, NULL, FALSE), error = function(e) NULL)
  if (is.null(x)) return(FALSE)
  noyau <- list(v = x$v[1L], pert = sort(x$pert[[1L]]))
  o <- enum_g2b(doms, function(g) {
    v <- function(tc, j, x) val_g2b(g, paste0(tc, "\r", j), x)
    s <- v("sinistres.date_survenance", 1L, s0)
    col <- function(j) v("garanties_souscrites.college", j, gs$college[j])
    pres <- function(q) if (et[q] == "nd") val_g2b(g, paste0("dossiers\r", q), TRUE) else rep(TRUE, nrow(g))
    ver <- function(w, q) v("garanties_souscrites.date_effet", w, gs$date_effet[w]) <= s & col(w) == col(q)
    Reduce(`|`, lapply(1:2, function(q) pres(q) & (ver(3L, q) | ver(4L, q))), FALSE)
  })
  ok <- egal_g2b(noyau, o)
  ok
}, NA))

verifier_egal("#105, G2b, constat de simulation (audit, m2) : D10d 400 cas et D14 400 cas à plusieurs dossiers, versions et collèges refusés : verdict et cellules pertinentes égaux à l'énumération exhaustive",
              list(sum(sim_d10d_col(400L)), sum(sim_d14_col(400L))), list(400L, 400L))
# (12) chemin rapide contre chemin forcé (actuary Q1, audit m1) : copie de l'espace de noms où
# .verdict_d10c(), .verdict_d10d() et .verdict_d14_k() (et, depuis G2c, .verdict_d11() et
# .verdict_d11b()) ont `forcer` vrai (toute ligne par .arbre3()) ;
# sur les bases de la section (refus planifiés) et sur 40 bases tirées (graine 20261125 : base de
# référence, base D14, bases D10d avec et sans dossier ; une ou deux valeurs refusées tirées parmi
# les colonnes lues par D10c, D10d, D14 ; arrêté A ou A0) : controles, controles_non_executes et
# declarations_requises identiques
env_force <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_force
  assign(nom, g0, envir = env_force)
}
for (f in c(".verdict_d10c", ".verdict_d10d", ".verdict_d14_k", ".verdict_d11", ".verdict_d11b")) {
  g0 <- get(f, envir = env_force); formals(g0)$forcer <- TRUE; assign(f, g0, envir = env_force)
}
inj_force <- list(c("garanties_souscrites", "code_garantie", "zzz"), c("garanties_souscrites", "college", "a b"),
                  c("garanties_souscrites", "date_effet", "1850-01-01"), c("garanties_souscrites", "date_effet", NA),
                  c("garanties_souscrites", "date_fin", "1850-01-01"), c("garanties_souscrites", "conjoint_vise", "zzz"),
                  c("sinistres", "date_survenance", "1850-01-01"), c("sinistres", "nature_sinistre", "zzz"),
                  c("sinistres", "date_instruction", "1850-01-01"), c("evenements", "type_evenement", "zzz"),
                  c("famille", "lien", "zzz"), c("famille", "date_naissance", "1850-01-01"), c("famille", "situation", "zzz"),
                  c("famille", "date_deces", "1850-01-01"), c("parametres", "valeur", "-5"), c("contrats", "nature_contrat", "zzz"),
                  c("contrats", "date_effet", NA), c("affiliations", "date_debut", "1850-01-01"))
bases_force <- list(base_ref, d14_34(), sd_v105(), avec(ev7))
tires_force <- avec_graine_v105(lapply(seq_len(40L), function(k) {
  b <- bases_force[[sample.int(length(bases_force), 1L)]]
  for (q in seq_len(sample(1:2, 1L))) {
    z <- inj_force[[sample.int(length(inj_force), 1L)]]
    x <- b[[z[1L]]][[z[2L]]]; i <- sample.int(length(x), 1L)
    b[[z[1L]]][[z[2L]]][i] <- if (is.na(z[3L])) NA else if (inherits(x, "Date")) D(z[3L]) else if (is.numeric(x)) as.numeric(z[3L]) else z[3L]
  }
  list(b = b, arrete = if (runif(1L) < 0.3) A0 else A)
}))
planifies_force <- c(
  lapply(list(sans_do1_g2b(), sans_do1_g2b(function(b) { b$garanties_souscrites$code_garantie[1L] <- "zzz"; b }),
              avec(function(b) { b$garanties_souscrites$code_garantie[3L] <- "zzz"; b }),
              sans_do1_g2b(function(b) { b$garanties_souscrites$date_effet[1L] <- NA; b }),
              sd_v105(function(b) { b$affiliations$date_debut[1L] <- D("1850-01-01"); b }),
              sd_v105(function(b) { b$garanties_souscrites$date_effet[5L] <- NA; b }),
              within(d14_34(), famille$date_naissance[1L] <- D("1850-01-01")), within(d14_34(), parametres$valeur[9L] <- -5)),
         function(b) list(b = b, arrete = A0)),
  tires_force)
bilan_force <- function(f, x) {
  r <- tryCatch(f(x$b, x$arrete, s34(1000), cv34), error = function(e) conditionMessage(e))
  if (is.character(r)) r else list(r$controles, r$controles_non_executes, r$declarations_requises)
}
rapides_force <- lapply(planifies_force, function(x) bilan_force(ns$controler_base, x))
ecarts_force <- vapply(seq_along(planifies_force), function(k) !identical(rapides_force[[k]], bilan_force(env_force$controler_base, planifies_force[[k]])), NA)
verifier_egal("#105, G2b, chemin rapide et chemin forcé : 48 bases (8 planifiées à A0, 40 tirées) : bilans identiques",
              list(length(planifies_force), sum(ecarts_force)), list(48L, 0L))
# témoin de diversité (actuary R3, seconde reprise) : nombre de bases où D10c, D10d et D14 ont au
# moins une détection ou une ligne de controles_non_executes, et où parametre_non_defini est émis
# (chemin rapide) ; chacun strictement positif
touche_force <- function(code) sum(vapply(rapides_force, function(r) !is.character(r) &&
  (any(r[[1L]]$code %in% code) || any(r[[2L]]$code %in% code)), NA))
div_force <- c(D10c = touche_force("D10c"), D10d = touche_force("D10d"), D14 = touche_force("D14"),
               parametre_non_defini = sum(vapply(rapides_force, function(r) !is.character(r) &&
                 any(r[[2L]]$code %in% "D14" & r[[2L]]$cause %in% "parametre_non_defini"), NA)))
cat("  diversité des 48 bases (chemin rapide) :", paste(names(div_force), div_force, sep = " = ", collapse = ", "), "\n")
verifier("#105, G2b, chemin rapide et chemin forcé, témoin de diversité : D10c, D10d, D14 touchés (détection ou ligne non exécutée) et parametre_non_defini émis sur au moins une base chacun",
         all(div_force > 0L))
# G2c (E-12 (a), E-13) : chemin rapide contre chemin forcé de D11a et D11b, sur les bases du sous-cas du
# maintien (mm34(), maint34() à sortie, cadres_m34(), cadres34(), D11a sans dossier) et 40 bases
# tirées (graine 20261126 ; une ou deux valeurs refusées parmi les colonnes lues par le cœur et
# le sous-cas ; arrêté A ou A0) : bilans identiques ; témoin de diversité : D11a et D11b touchés
inj_d11 <- list(c("sinistres", "nature_sinistre", "zzz"), c("sinistres", "date_survenance", "1850-01-01"),
                c("garanties_souscrites", "maintien_deces", NA), c("garanties_souscrites", "college", "a b"),
                c("garanties_souscrites", "date_effet", "1850-01-01"), c("garanties_souscrites", "code_garantie", "zzz"),
                c("evenements", "type_evenement", "zzz"), c("evenements", "date_effet", "1850-01-01"), c("evenements", "date_saisie", "1850-01-01"),
                c("affiliations", "date_debut", "1850-01-01"), c("affiliations", "date_fin", "1850-01-01"), c("contrats", "nature_contrat", "zzz"),
                c("contrats", "date_terme", "1850-01-01"))
bases_d11 <- list(mm34(), maint34("2024-09-01", maintien = TRUE), cadres_m34(TRUE), cadres34(base_ref),
                  within(mm34(), { dossiers <- dossiers[dossiers$id_sinistre != "SI1", ]
                                   evenements <- evenements[!(evenements$id_sinistre %in% "SI1") | is.na(evenements$id_dossier), ] }))
tires_d11 <- ns$avec_graine(20261126L, lapply(seq_len(40L), function(k) {
  b <- bases_d11[[sample.int(length(bases_d11), 1L)]]
  for (q in seq_len(sample(1:2, 1L))) {
    z <- inj_d11[[sample.int(length(inj_d11), 1L)]]
    x <- b[[z[1L]]][[z[2L]]]; i <- sample.int(length(x), 1L)
    b[[z[1L]]][[z[2L]]][i] <- if (is.na(z[3L])) NA else if (inherits(x, "Date")) D(z[3L]) else if (is.numeric(x)) as.numeric(z[3L]) else z[3L]
  }
  list(b = b, arrete = if (runif(1L) < 0.3) A0 else A)
}))
planifies_d11 <- c(lapply(bases_d11, function(b) list(b = b, arrete = A)), lapply(bases_d11, function(b) list(b = b, arrete = A0)), tires_d11)
rapides_d11 <- lapply(planifies_d11, function(x) bilan_force(ns$controler_base, x))
ecarts_d11 <- vapply(seq_along(planifies_d11), function(k) !identical(rapides_d11[[k]], bilan_force(env_force$controler_base, planifies_d11[[k]])), NA)
touche_d11 <- function(code) sum(vapply(rapides_d11, function(r) !is.character(r) && (any(r[[1L]]$code %in% code) || any(r[[2L]]$code %in% code)), NA))
div_d11 <- c(D11a = touche_d11("D11a"), D11b = touche_d11("D11b"))
cat("  diversité des 50 bases G2c (chemin rapide) :", paste(names(div_d11), div_d11, sep = " = ", collapse = ", "), "\n")
verifier_egal("#105, G2c, chemin rapide et chemin forcé de D11a et D11b : 50 bases (10 planifiées, 40 tirées) : bilans identiques, aucune erreur ; D11a et D11b touchés",
              list(length(planifies_d11), sum(ecarts_d11), sum(vapply(rapides_d11, is.character, NA)), all(div_d11 > 0L)), list(50L, 0L, 0L, TRUE))
# (13) Q5 d'`actuary`, noyau (.verdict_d14_3() sur le contexte simulé) : SI1 décès, DO1 (G1),
# G6 double_effet, enfant ME1 scolarisé de 17 ans, conjoint ME2, aucun age_limite pour G6 :
# parametre_non_defini sans cellule inconnue, sous la situation du conjoint refusée et sous le
# décès de l'enfant refusé (avant la reprise : non émis dès qu'une cellule de valeur est inconnue)
base_q5 <- list(sinistres = data.frame(id_sinistre = "SI1", nature_sinistre = "deces", date_survenance = as.numeric(D("2025-01-05")),
                                       date_instruction = as.numeric(D("2025-02-01")), stringsAsFactors = FALSE),
                dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G1", stringsAsFactors = FALSE),
                garanties_souscrites = data.frame(id_garantie_souscrite = c("G1", "G6"), id_contrat = "C1", code_garantie = c("deces", "double_effet"),
                                                  college = "a", date_effet = as.numeric(D("2025-01-01")), date_fin = NA, conjoint_vise = c(NA, "marie"),
                                                  prolongation_handicap = c(NA, FALSE), stringsAsFactors = FALSE),
                parametres = data.frame(id_garantie_souscrite = "G6", parametre = "autre", valeur = 18, stringsAsFactors = FALSE),
                famille = data.frame(id_membre = c("ME1", "ME2"), id_sinistre = "SI1", lien = c("enfant", "conjoint"),
                                     date_naissance = as.numeric(c(D("2007-01-10"), D("1968-01-01"))), situation = c("scolarise", NA),
                                     date_deces = NA, stringsAsFactors = FALSE))
verifier_egal("#105, G2b, Q5 (noyau) : parametre_non_defini sans inconnue, sous la situation du conjoint refusée, sous le décès de l'enfant refusé",
              vapply(list(list(), list("famille.situation" = 2L), list("famille.date_deces" = 1L)),
                     function(inc) env_g2b$.verdict_d14_3(ctx_g2b(base_q5, inc), la_g2b, FALSE)$non_defini, NA),
              c(TRUE, TRUE, TRUE))
# (14) seconde reprise de G2b (actuary R1, E-12 (d)) : parametre_non_defini est recherché aussi sur
# un sinistre de visibilité non déterminée (il entre dans base_possible) ; base_q5, lien du conjoint
# ME2 refusé : sinistre retenu (témoin) et sinistre non déterminé dans la vue : émis (avant la
# reprise : non émis pour le sinistre non déterminé). Émission en trop déclarée par E-12 (d) :
# enfant ME1 posthume (né le 2026-03-01), décès refusé ; survenance connue : non émis ; survenance
# refusée aussi : émis, sans affectation qui le justifie (l'enfant posthume est tenu pour non
# certain dès que la survenance est inconnue)
q5_post <- within(base_q5, famille$date_naissance[1L] <- as.numeric(D("2026-03-01")))
q5_post$famille$date_deces[1L] <- as.numeric(D("2026-03-02"))
nd_q5 <- function(b, inc, nd = list()) env_g2b$.verdict_d14_3(ctx_g2b(b, inc, nd), la_g2b, FALSE)$non_defini
verifier_egal("#105, G2b, R1 : lien du conjoint refusé, sinistre retenu et sinistre non déterminé dans la vue : parametre_non_defini ; enfant posthume, décès refusé : non émis, survenance refusée aussi : émis (signalement en trop, E-12 (d))",
              list(nd_q5(base_q5, list("famille.lien" = 2L)), nd_q5(base_q5, list("famille.lien" = 2L), list(sinistres = TRUE)),
                   nd_q5(q5_post, list("famille.date_deces" = 1L)),
                   nd_q5(q5_post, list("famille.date_deces" = 1L, "sinistres.date_survenance" = 1L))),
              list(TRUE, TRUE, FALSE, TRUE))
# (15) seconde reprise de G2b (audit M2, E-12 (d)) : une version candidate certainement hors vigueur
# à la survenance ne porte pas parametre_non_defini ; d14_34(age_limite = 10) (ME1 de 14 ans,
# au-delà de la limite de GS6) et GS7 double_effet sans age_limite, (a) d'effet 2026-01-01, GS6
# finie le 2025-12-31, (b) de 2010-01-01 à 2014-12-31 ; sans refus et sous la situation du conjoint
# ME2 refusée (sans rapport avec la limite) : ni détection, ni ligne (avant la reprise : ligne
# parametre_non_defini sous le refus, dans les deux cas) ; témoin : GS7 d'effet 2025-01-01, GS6
# finie le 2024-12-31 (GS7 seule en vigueur à la survenance du 2025-01-10) : parametre_non_defini
gs7_14 <- function(effet, fin = NA, fin6 = NA, sit = FALSE) {
  b <- d14_34(age_limite = 10)
  k6 <- b$garanties_souscrites$id_garantie_souscrite == "GS6"
  g <- b$garanties_souscrites[k6, ]
  b$garanties_souscrites$date_fin[k6] <- D(fin6)
  g$id_garantie_souscrite <- "GS7"; g$date_effet <- D(effet); g$date_fin <- D(fin)
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  if (sit) b$famille$situation[2L] <- "zzz"
  r <- controler_base(b, A, s34(1000), cv34)
  c(co34(r, "D14"), ne34(r, "D14"))
}
verifier_egal("#105, G2b, M2 : version double_effet sans age_limite certainement hors vigueur à la survenance (postérieure, antérieure), avec ou sans refus de la situation du conjoint : ni détection, ni parametre_non_defini ; témoin en vigueur : parametre_non_defini, avec ou sans refus",
              list(gs7_14("2026-01-01", NA, "2025-12-31"), gs7_14("2026-01-01", NA, "2025-12-31", TRUE),
                   gs7_14("2010-01-01", "2014-12-31"), gs7_14("2010-01-01", "2014-12-31", sit = TRUE),
                   gs7_14("2025-01-01", NA, "2024-12-31"), gs7_14("2025-01-01", NA, "2024-12-31", TRUE)),
              c(rep(list(character(0)), 4L), rep(list("sinistres NA parametre_non_defini"), 2L)))

# --- #191 : espaces non ASCII admis (option (a), M830) ------------------------------------
# Décision M830, option (a) ; erratum du dictionnaire 1.6, § 1.6 et § 9 : U+00A0, U+202F et les
# autres espaces non ASCII sont admis et lus comme des caractères ; seuls les blancs ASCII de
# `.BLANCS` (" \t\n\v\f\r") comptent (chaîne vide, domaine du collège, forme des listes par clé).
# Toutes les chaînes non ASCII sont écrites par échappements \u (le fichier reste ASCII pour ces
# caractères). Mutants rejoués hors du dépôt, sur une copie de la bibliothèque : μ1, détection des
# espaces Unicode dans .contient_blanc() ; μ2, U+00A0 ajouté à .BLANCS : chacun fait échouer au
# moins un test de cette section. μ3, [[:space:]] : sous sa forme Perl (perl = TRUE), la classe ne
# reconnaît aucun de ces espaces (R 4.3.3, mesuré sous les locales C et C.utf8) : mutant équivalent
# sur les chaînes UTF-8 valides, aucun test ne le tue ; sous sa forme par défaut (TRE), elle ne reconnaît U+3000 et U+2003 que sous
# une locale UTF-8 (C.utf8) : le mutant survit sous la locale C et n'est tué que sous C.utf8.
section("donnees : #191, espaces non ASCII admis (option (a), M830 ; dictionnaire 1.6, § 1.6 et § 9)")
espaces_191 <- c(u00a0 = "\u00a0", u202f = "\u202f", u3000 = "\u3000", u2003 = "\u2003", ufeff = "\ufeff")

# C191-1 : collège de GS2 (garanties_souscrites), domaine du collège (M656) : un refus de domaine
# ne vient que d'un blanc ASCII. Les cinq valeurs donnent aussi un constat D11b (le collège de GS2
# diffère de celui de AF1, dont DO3 dépend) : constat de couverture, sans rapport avec le domaine.
college_gs2_191 <- function(x) { b <- base_ref; b$garanties_souscrites$college[2L] <- x; b }
bilan_college_191 <- function(x) {
  r <- controler_base(college_gs2_191(x), A)
  k <- r$controles$table == "garanties_souscrites" & r$controles$colonne %in% "college"
  list(refus = paste(r$refus_tables$motif, r$refus_tables$table, r$refus_tables$colonne),
       controles = paste(r$controles$code[k]))
}
for (nom in names(espaces_191)) {
  verifier_egal(paste0("#191, C191-1 : collège de GS2 « A<", sub("^U", "U+", toupper(nom)), ">B » (espace non ASCII) : aucun refus, aucun constat sur college"),
                bilan_college_191(paste0("A", espaces_191[[nom]], "B")), list(refus = character(0), controles = character(0)))
}
# chaque cas positif a les mêmes contrôles et les mêmes refus que le témoin « AB » (sans espace)
resume_college_191 <- function(x) { r <- controler_base(college_gs2_191(x), A); list(r$controles, r$refus_tables) }
verifier_egal("#191, C191-1 : collège de GS2 avec espace non ASCII : mêmes contrôles et mêmes refus que le témoin « AB » (sans espace), pour chacun des cinq espaces",
              lapply(espaces_191, function(e) identical(resume_college_191(paste0("A", e, "B")), resume_college_191("AB"))),
              lapply(espaces_191, function(e) TRUE))
for (cas in list(list("U+0020", "A B"), list("U+0009", "A\tB"))) {
  verifier_egal(paste0("#191, C191-1 : contre-témoin, collège de GS2 « A<", cas[[1L]], ">B » (blanc ASCII) : refus hors_domaine de college (règle du domaine du collège)"),
                bilan_college_191(cas[[2L]]),
                list(refus = "hors_domaine garanties_souscrites college", controles = "hors_domaine"))
}
verifier_egal("#191, C191-1 : .contient_blanc() ne retient que les blancs ASCII ; .BLANCS est la classe fermée \" \\t\\n\\v\\f\\r\"",
              list(ns$.contient_blanc(paste0("A", c(espaces_191, "\u00e9", ""), "B")),
                   ns$.contient_blanc(c("A B", "A\tB", "A\nB", "A\vB", "A\fB", "A\rB")), ns$.BLANCS),
              list(rep(FALSE, 7L), rep(TRUE, 6L), " \t\n\v\f\r"))

# C191-2 : forme des hypothèses D03c (.forme_hypothese_admise(motif, valeur) ; montant de forme
# .FORME_MONTANT_D03C, « [0-9]+(\.[0-9]+)? ») : un espace non ASCII fait partie du collège, jamais
# du montant.
verifier_egal("#191, C191-2 : D03c, collège avec espace non ASCII (U+00A0, U+202F, U+3000, U+2003, U+FEFF) : forme admise",
              vapply(paste0("A", espaces_191, "B=100"), function(v) ns$.forme_hypothese_admise("D03c", v), NA, USE.NAMES = FALSE),
              rep(TRUE, 5L))
verifier_egal("#191, C191-2 : D03c, collège avec blanc ASCII, ou blanc (ASCII ou non ASCII) dans le montant : forme refusée",
              vapply(c("A B=100", "A\tB=100", "ensemble=30 000", "ensemble= 30000", "ensemble=30\u00a0000", "ensemble=\u00a030000",
                       "ensemble=30000\u202f"), function(v) ns$.forme_hypothese_admise("D03c", v), NA, USE.NAMES = FALSE),
              rep(FALSE, 7L))

# C191-3 : de bout en bout. Collège « non<U+00A0>cadres » dans GS1 à GS3 et AF1 (salaire manquant :
# D03c), hypothèse D03c déclarée pour les deux référentiels. Écrite avec le même collège : aucun
# refus, la déclaration couvre le constat ; écrite avec U+0020 : plan_invalide (blanc ASCII dans le
# collège de la déclaration, forme refusée par lire_declarations()).
college_nbsp_191 <- "non\u00a0cadres"
base_d03c_191 <- local({
  b <- base_ref
  b$garanties_souscrites$college[1:3] <- college_nbsp_191
  b$affiliations$college <- college_nbsp_191
  b$affiliations$salaire_reference <- NA_real_
  b
})
decl_d03c_191 <- function(valeur) list(hypotheses = hyp2("D03c", valeur = valeur))
bilan_d03c_191 <- function(valeur) {
  r <- controler_base(base_d03c_191, A, declarations = decl_d03c_191(valeur))
  list(nrow(r$refus_tables), paste(r$hypotheses_defaut$motif, r$hypotheses_defaut$referentiel, r$hypotheses_defaut$nombre),
       any(r$declarations_requises$motif == "D03c"))
}
verifier_egal("#191, C191-3 : collège « non<U+00A0>cadres », déclaration D03c du même collège : aucun refus, D03c en hypotheses_defaut sous comptes_sociaux (1) et solvabilite_2 (1), aucune déclaration D03c attendue",
              bilan_d03c_191("non\u00a0cadres=30000"),
              list(0L, paste("D03c", c("comptes_sociaux", "solvabilite_2"), 1L), FALSE))
verifier_egal("#191, C191-3 : même déclaration D03c écrite avec U+0020 (« non cadres=30000 ») : plan_invalide",
              motif_de(bilan_d03c_191("non cadres=30000")), "plan_invalide")
# Contre-témoin « autre=30000 » : controler_base() ne lit pas le collège des clés (le bilan est le même
# que pour « non<U+00A0>cadres=30000 », aucun refus) ; seul .salaire_d03c() distingue le collège et ne
# trouve aucun salaire pour « non<U+00A0>cadres » sous la clé « autre ».
verifier_egal("#191, C191-3 : contre-témoin, déclaration D03c « autre=30000 » : même bilan que pour le collège « non<U+00A0>cadres » (aucun refus, D03c en hypotheses_defaut)",
              bilan_d03c_191("autre=30000"), bilan_d03c_191("non\u00a0cadres=30000"))
verifier_egal("#191, C191-3 : .salaire_d03c() : 30000 pour la clé « non<U+00A0>cadres » du collège « non<U+00A0>cadres », NA pour la clé « non cadres » (U+0020) et pour la clé « autre »",
              c(ns$.salaire_d03c("non\u00a0cadres=30000", college_nbsp_191, "tous", FALSE),
                ns$.salaire_d03c("non cadres=30000", college_nbsp_191, "tous", FALSE),
                ns$.salaire_d03c("autre=30000", college_nbsp_191, "tous", FALSE)),
              c(30000, NA_real_, NA_real_))

# C191-4 : clés. Un espace non ASCII est un caractère de la clé : renseignée, non vide ; une clé
# faite seulement de U+0020 est une chaîne vide (chaine_vide, sans appariement).
verifier_egal("#191, C191-4 : cle_renseignee() : VRAI pour U+00A0 seul, FAUX pour U+0020 seul et pour la chaîne vide",
              ns$cle_renseignee(c("\u00a0", " ", "")), c(TRUE, FALSE, FALSE))
id_dossier_ev2_191 <- function(x) {
  b <- base_ref; b$evenements$id_dossier[2L] <- x
  r <- controler_base(b, A)
  list(paste(r$controles$code, r$controles$table, r$controles$colonne, r$controles$identifiants), paste(r$refus_tables$motif, r$refus_tables$table, r$refus_tables$colonne))
}
verifier_egal("#191, C191-4 : id_dossier de EV2 = U+00A0 : D04b (référence orpheline) sur EV2, aucun chaine_vide, aucun refus",
              id_dossier_ev2_191("\u00a0"), list("D04b evenements id_dossier EV2", character(0)))
verifier_egal("#191, C191-4 : contre-témoin, id_dossier de EV2 = U+0020 : chaine_vide sur EV2, pas de D04b",
              id_dossier_ev2_191(" "), list("chaine_vide evenements id_dossier EV2", "chaine_vide evenements id_dossier"))
base_do3_191 <- local({
  b <- base_ref
  for (t in names(b)) for (cn in names(b[[t]])) {
    if (is.character(b[[t]][[cn]])) b[[t]][[cn]][b[[t]][[cn]] %in% "DO3"] <- "DO\u00a03"
  }
  b
})
# Le renommage est cohérent : le résultat entier de controler_base() (11 composants) est identique à celui
# de base_ref, y compris sous U+0020 (une clé peut contenir un U+0020) ; la non-vacuité de la comparaison se
# lit sur un renommage partiel (dossiers seulement), qui crée des références orphelines et change le résultat.
bilan_do3_191 <- function() {
  r <- controler_base(base_do3_191, A)
  list(sum(unlist(lapply(base_do3_191, function(x) unlist(lapply(x, function(y) y %in% "DO\u00a03"))))), nrow(r$refus_tables),
       nrow(r$controles), identical(r, controler_base(base_ref, A)))
}
verifier_egal("#191, C191-4 : dossier DO3 renommé « DO<U+00A0>3 » partout (dossiers, evenements, prestations, evaluations_gestion) : aucun refus, aucun constat, résultat de controler_base() identique à celui de base_ref",
              bilan_do3_191(), list(4L, 0L, 0L, TRUE))
verifier("#191, C191-4 : témoin de non-vacuité, DO3 renommé « DO<U+00A0>3 » dans dossiers seulement : résultat de controler_base() différent de celui de base_ref",
         { b <- base_ref; b$dossiers$id_dossier[b$dossiers$id_dossier == "DO3"] <- "DO\u00a03"
           !identical(controler_base(b, A), controler_base(base_ref, A)) })

section("donnees : une seule liste des liens de conjoint (#292, rang 2 de B4r)")
# LIENS_CONJOINTS (R/donnees.R) fait foi ; plan et engagement la lisent ; .LIENS_CONJOINT_VISE
# (valeur de conjoint_vise -> liens couverts) n'est pas une copie, ses valeurs restent dans la liste.
verifier_egal("#292 : toutes les valeurs de .LIENS_CONJOINT_VISE (marie, marie_pacs, marie_pacs_concubin) sont dans LIENS_CONJOINTS ; chaque valeur de conjoint_vise couvre au moins un lien",
              list(names(ns$.LIENS_CONJOINT_VISE), setdiff(unlist(ns$.LIENS_CONJOINT_VISE, use.names = FALSE), ns$LIENS_CONJOINTS),
                   all(lengths(ns$.LIENS_CONJOINT_VISE) >= 1L)),
              list(c("marie", "marie_pacs", "marie_pacs_concubin"), character(0), TRUE))

section("donnees : dossier de rente non ouvert, contrôle hors dictionnaire (#315, rang 1 de B4b ; spécification de B4b, § 1)")
# Contrôle `dossier_rente_non_ouvert` (CONTROLES_HORS_DICTIONNAIRE ; forme fixée par `architect`,
# feuille de route, § 1.30, « Forme retenue pour QB4b-11 », point 3) : D14 transposé aux garanties
# de rente (S2b, § 1.1), constat sur sinistres, colonne NA, détection exacte, traitement S fixé,
# non déclarable ; prédicat unique par (sinistre, garantie), verdict_dossier_rente_non_ouvert(), lu
# par le contrôle (disjonction par sinistre) et par le poste rentes_a_constituer (rang 4).
cv315 <- list(age = "revolu", limite_age = list(regle = "atteinte", age = "revolu"))
verifier_egal("#315 : CONTROLES_HORS_DICTIONNAIRE, liste fermée d'une ligne (dossier_rente_non_ouvert, sinistres, NA, exacte, S) ; codes disjoints de controles.csv, defauts.csv et COMPOSANTES_ENJEU",
              list(ns$CONTROLES_HORS_DICTIONNAIRE,
                   intersect(ns$CONTROLES_HORS_DICTIONNAIRE$code, c(d$controles$code, d$defauts$code, ns$COMPOSANTES_ENJEU$composante))),
              list(data.frame(code = "dossier_rente_non_ouvert", table = "sinistres", colonne = NA_character_, detection = "exacte",
                              traitement = "S", stringsAsFactors = FALSE), character(0)))
# Bases : base_ref (SI1 décès instruit, dossiers DO1 deces et DO2 rente_education, enfant ME1
# scolarisé né en 2010 ; AF1 affilie AS1 à CT1 depuis 2015), sans DO2 (et ses lignes RE1, EV5, EV6,
# PR3) ; GS5 rente_conjoint de CT1 (conjoint_vise marie), conjoint ME2 de SI1 né le 1972-01-01
# (53 ans à la survenance du 2025-01-10) ; sans DO1 (et BE1, EV4, PR2) : repli de la recherche de
# la version par l'affiliation qui couvre la survenance.
sans_do2_315 <- function(b = base_ref) {
  b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DO2", ]
  b$rentes <- b$rentes[0L, ]
  b$evenements <- b$evenements[!(b$evenements$id_evenement %in% c("EV5", "EV6")), ]
  b$prestations <- b$prestations[b$prestations$id_prestation != "PR3", ]
  b
}
sans_do1_315 <- function(b) {
  b$dossiers <- b$dossiers[b$dossiers$id_dossier != "DO1", ]
  b$beneficiaires <- b$beneficiaires[0L, ]
  b$evenements <- b$evenements[b$evenements$id_evenement != "EV4", ]
  b$prestations <- b$prestations[b$prestations$id_prestation != "PR2", ]
  b
}
conjoint_315 <- function(b = base_ref, type = "viagere", age_terme = NULL) {
  b$garanties_souscrites <- rbind(b$garanties_souscrites, tab("garanties_souscrites", id_garantie_souscrite = "GS5", id_contrat = "CT1",
    code_garantie = "rente_conjoint", college = "ensemble", date_effet = D("2015-01-01"), type_assiette = "salaire_reference",
    periodicite_prestation = "trimestrielle", terme_prestation = "echu", periodicite_cotisation = "mensuelle",
    taux_technique_tarif = 0.01, conjoint_vise = "marie", type_rente_conjoint = type))
  b$parametres <- rbind(b$parametres, tab("parametres", id_garantie_souscrite = "GS5", parametre = c("taux_rente", if (!is.null(age_terme)) "age_terme"),
                                          valeur = c(0.2, age_terme)))
  b$famille <- rbind(b$famille, tab("famille", id_membre = "ME2", id_assure = "AS1", lien = "conjoint", sexe = "M",
                                    date_naissance = D("1972-01-01"), id_sinistre = "SI1", date_saisie = D("2025-02-01")))
  b
}
# GS6 double_effet de CT1 (conjoint_vise marie, age_limite 26), conjoint ME2 : D14 (repli de la
# recherche de la version sans dossier deces, spécification de B4b, § 1.2, confirmé par `actuary`)
double_effet_315 <- function(b = base_ref) {
  b$garanties_souscrites <- rbind(b$garanties_souscrites, tab("garanties_souscrites", id_garantie_souscrite = "GS6", id_contrat = "CT1",
    code_garantie = "double_effet", college = "ensemble", date_effet = D("2015-01-01"), type_assiette = "salaire_reference",
    periodicite_cotisation = "mensuelle", conjoint_vise = "marie", prolongation_handicap = FALSE, versement_double_effet = "global",
    non_remariage = FALSE, maintien_double_effet = FALSE))
  b$parametres <- rbind(b$parametres, tab("parametres", id_garantie_souscrite = "GS6", parametre = c("taux_capital", "age_limite"),
                                          valeur = c(1, 26)))
  b$famille <- rbind(b$famille, tab("famille", id_membre = "ME2", id_assure = "AS1", lien = "conjoint", sexe = "M",
                                    date_naissance = D("1972-01-01"), id_sinistre = "SI1", date_saisie = D("2025-02-01")))
  b
}
avec_do_conjoint_315 <- function(b) {
  b$dossiers <- rbind(b$dossiers, tab("dossiers", id_dossier = "DO4", id_sinistre = "SI1", id_garantie_souscrite = "GS5",
                                      date_ouverture = D("2025-02-02")))
  b
}
detection_315 <- function(r) {
  co <- ligne(r$controles, "dossier_rente_non_ouvert", "sinistres", NA_character_)
  si <- ligne(r$signalements, "dossier_rente_non_ouvert", "sinistres", NA_character_)
  ne <- ligne(r$controles_non_executes, "dossier_rente_non_ouvert", "sinistres", NA_character_)
  list(controles = paste(co$detection, co$nombre, co$identifiants), signalements = paste(si$detection, si$nombre, si$identifiants),
       non_executes = ne$cause)
}
vu_315 <- function(ids, ne = character(0)) list(controles = if (length(ids)) paste("exacte", length(ids), paste(ids, collapse = ";")) else character(0),
                                                 signalements = if (length(ids)) paste("exacte", length(ids), paste(ids, collapse = ";")) else character(0),
                                                 non_executes = ne)
bases_315 <- list(
  ref = base_ref, sans_do2 = sans_do2_315(), conjoint = conjoint_315(), conjoint_dossier = avec_do_conjoint_315(conjoint_315()),
  temporaire_60 = conjoint_315(type = "temporaire", age_terme = 60), temporaire_50 = conjoint_315(type = "temporaire", age_terme = 50),
  temporaire_sans_terme = conjoint_315(type = "temporaire"), repli = sans_do1_315(conjoint_315()),
  repli_hors_couverture = within(sans_do1_315(conjoint_315()), affiliations$date_debut <- D("2025-06-01")))
attendus_315 <- list(ref = vu_315(character(0)), sans_do2 = vu_315("SI1"), conjoint = vu_315("SI1"), conjoint_dossier = vu_315(character(0)),
                     temporaire_60 = vu_315("SI1"), temporaire_50 = vu_315(character(0)),
                     temporaire_sans_terme = vu_315(character(0), "parametre_non_defini"), repli = vu_315("SI1"),
                     repli_hors_couverture = vu_315(character(0)))
for (A315 in list(A, A0)) {
  verifier_egal(paste0("#315, détections à ", format(A315), " : base_ref, aucune (DO2 ouvert) ; sans DO2, SI1 (enfant ME1 sous sa limite) ; rente_conjoint viagère, SI1 (conjoint ME2) ; avec le dossier DO4 de GS5, aucune ; temporaire, age_terme 60 : SI1, 50 : aucune (53 ans), sans age_terme : aucune et parametre_non_defini ; sans dossier deces (repli par l'affiliation AF1), SI1 ; affiliation postérieure à la survenance, aucune ; signalement de même clé, sans déclaration"),
                lapply(bases_315, function(b) detection_315(controler_base(b, A315, NULL, cv315))), attendus_315)
}
# sans conventions$limite_age : l'enfant né de SI1 décide (compté ou non sous sa limite) : non
# exécuté (declaration_absente), déclarations requises de la limite d'âge, motif du contrôle ;
# rente_conjoint viagère : la limite ne décide pas, contrôle exécuté
r_sans_la_315 <- controler_base(sans_do2_315(), A)
r_cj_sans_la_315 <- controler_base(conjoint_315(), A)
verifier_egal("#315, sans conventions$limite_age : sans DO2, non exécuté (declaration_absente) et limite_age$regle, limite_age$age requises (motif dossier_rente_non_ouvert) ; rente_conjoint viagère : SI1 détecté",
              list(detection_315(r_sans_la_315),
                   sort(r_sans_la_315$declarations_requises$cle[r_sans_la_315$declarations_requises$motif == "dossier_rente_non_ouvert"]),
                   detection_315(r_cj_sans_la_315)),
              list(vu_315(character(0), "declaration_absente"), c("limite_age$age", "limite_age$regle"), vu_315("SI1")))
verifier_egal("#315, non déclarable : exclusion et hypothèse (signalement ou valeur) de motif dossier_rente_non_ouvert refusées (plan_invalide)",
              list(motif_de(controler_base(base_ref, A, list(exclusions = list(list(motif = "dossier_rente_non_ouvert", famille = "engagement",
                                                                                         action = "exclure"))), cv315)),
                   motif_de(controler_base(base_ref, A, list(hypotheses = list(list(motif = "dossier_rente_non_ouvert", referentiel = "comptes_sociaux",
                                                                                         poste = "tous", valeur = "signalement"))), cv315)),
                   motif_de(controler_base(base_ref, A, list(hypotheses = list(list(motif = "dossier_rente_non_ouvert", referentiel = "comptes_sociaux",
                                                                                         poste = "tous", valeur = "regle"))), cv315))),
              list("plan_invalide", "plan_invalide", "plan_invalide"))
# Prédicat unique (critère 1 du § 1.4) : sur chaque base et aux deux arrêtés, les sinistres
# détectés par le contrôle sont exactement ceux dont le prédicat est vrai pour l'une des deux
# garanties ; le contrôle et le prédicat appellent tous deux .verdict_d14_k() pour rente_conjoint et
# rente_education (trace), seuls appelants hors D14 (recherche des appelants : .verdict_garanties_d14()
# depuis la règle, .verdict_ne_d14() depuis la règle et le prédicat).
identite_315 <- function(b, arrete) {
  vue <- ns$vue_a_date(b, arrete, NULL, cv315)
  p <- lapply(ns$.GARANTIES_DOSSIER_RENTE, function(g) ns$verdict_dossier_rente_non_ouvert(vue, g))
  vrais <- sort(unique(unlist(lapply(p, function(x) x$id_sinistre[x$verdict %in% TRUE]))), method = "radix")
  co <- ligne(vue$bilan$controles, "dossier_rente_non_ouvert", "sinistres", NA_character_)
  identical(vrais, if (nrow(co)) strsplit(co$identifiants, ";", fixed = TRUE)[[1L]] else character(0)) &&
    identical(p[[1L]]$id_sinistre, as.character(b$sinistres$id_sinistre[vue$retenu$sinistres]))
}
verifier_egal("#315, prédicat unique : sinistres détectés par le contrôle = sinistres de prédicat vrai (rente_conjoint ou rente_education), neuf bases, deux arrêtés ; une ligne du prédicat par sinistre retenu",
              unname(unlist(lapply(list(A, A0), function(a1) vapply(bases_315, identite_315, NA, a1)))), rep(TRUE, 2L * length(bases_315)))
appels_315 <- function(expr) {
  .GlobalEnv$.codes_315 <- character(0)
  suppressMessages(trace(".verdict_d14_k", where = ns, print = FALSE,
                         tracer = quote(.GlobalEnv$.codes_315 <- c(.GlobalEnv$.codes_315, code))))
  on.exit({ suppressMessages(untrace(".verdict_d14_k", where = ns)); rm(".codes_315", envir = .GlobalEnv) })
  force(expr)
  sort(unique(.GlobalEnv$.codes_315), method = "radix")
}
vue_315 <- ns$vue_a_date(conjoint_315(), A, NULL, cv315)
verifier_egal("#315, prédicat unique : codes passés à .verdict_d14_k() par controler_base() (D14 et le contrôle) et par verdict_dossier_rente_non_ouvert() (une garantie par appel)",
              list(appels_315(controler_base(conjoint_315(), A, NULL, cv315)),
                   appels_315(ns$verdict_dossier_rente_non_ouvert(vue_315, "rente_conjoint")),
                   appels_315(ns$verdict_dossier_rente_non_ouvert(vue_315, "rente_education"))),
              list(c("double_effet", "rente_conjoint", "rente_education"), "rente_conjoint", "rente_education"))
appelants_315 <- function(cible) {
  noms <- ls(ns, all.names = TRUE)
  sort(Filter(function(f) { g <- get(f, envir = ns); is.function(g) && f != cible &&
    grepl(paste0(cible, "("), paste(deparse(g), collapse = " "), fixed = TRUE) }, noms), method = "radix")
}
verifier_egal("#315, recherche des appelants : .verdict_d14_k() (D14 et rentes : .verdict_garanties_d14(), et le corps du prédicat, .verdict_non_ouvert()), .verdict_ne_d14() (la règle et le prédicat), .verdict_garanties_d14() (la règle et .verdict_ne_d14())",
              list(appelants_315(".verdict_d14_k"), appelants_315(".verdict_ne_d14"), appelants_315(".verdict_garanties_d14")),
              list(c(".verdict_garanties_d14", ".verdict_non_ouvert"), c(".regle_v_dossier_non_ouvert", ".verdict_non_ouvert"),
                   c(".regle_v_dossier_non_ouvert", ".verdict_ne_d14")))
verifier_egal("#315, prédicat : verdict par sinistre retenu (SI1 vrai pour rente_conjoint, faux pour rente_education : DO2 ouvert ; SI2 arrêt de travail, faux) ; refus d'une garantie hors de la liste (rentes et double_effet, #430) et d'une vue qui n'en est pas une",
              list(ns$verdict_dossier_rente_non_ouvert(vue_315, "rente_conjoint"), ns$verdict_dossier_rente_non_ouvert(vue_315, "rente_education"),
                   inherits(tryCatch(ns$verdict_dossier_rente_non_ouvert(vue_315, "deces"), error = function(e) e), "error"),
                   inherits(tryCatch(ns$verdict_dossier_rente_non_ouvert(list(), "rente_conjoint"), error = function(e) e), "error")),
              list(data.frame(id_sinistre = c("SI1", "SI2"), verdict = c(TRUE, FALSE), stringsAsFactors = FALSE),
                   data.frame(id_sinistre = c("SI1", "SI2"), verdict = c(FALSE, FALSE), stringsAsFactors = FALSE), TRUE, TRUE))
# Chemin rapide et chemin forcé (toute ligne par .verdict_d14_3()) : bilans identiques sur les neuf
# bases, aux deux arrêtés, avec une valeur refusée sur la naissance du conjoint ou le type de rente
env_f315 <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_f315
  assign(nom, g0, envir = env_f315)
}
g0 <- get(".verdict_d14_k", envir = env_f315); formals(g0)$forcer <- TRUE; assign(".verdict_d14_k", g0, envir = env_f315)
bases_f315 <- c(bases_315, list(
  naissance_refusee = within(conjoint_315(type = "temporaire", age_terme = 60), famille$date_naissance[2L] <- D("1850-01-01")),
  type_refuse = within(conjoint_315(type = "temporaire", age_terme = 60), garanties_souscrites$type_rente_conjoint[5L] <- "zzz"),
  terme_refuse = within(conjoint_315(type = "temporaire", age_terme = 60), parametres$valeur[10L] <- -5),
  d14_repli = sans_do1_315(double_effet_315()),
  d14_hors_couverture = within(sans_do1_315(double_effet_315()), affiliations$date_debut <- D("2025-06-01")),
  d14_debut_refuse = within(sans_do1_315(double_effet_315()), affiliations$date_debut <- D("1850-01-01"))))
ecarts_f315 <- unlist(lapply(list(A, A0), function(a1) vapply(bases_f315, function(b) {
  x <- controler_base(b, a1, NULL, cv315)
  y <- env_f315$controler_base(b, a1, NULL, cv315)
  !identical(x[c("controles", "controles_non_executes", "signalements")], y[c("controles", "controles_non_executes", "signalements")])
}, NA)))
verifier_egal("#315, chemin rapide et chemin forcé : quinze bases (dont trois de D14 par le repli), deux arrêtés, bilans identiques (controles, controles_non_executes, signalements)",
              sum(ecarts_f315), 0L)
verifier_egal("#315, valeurs refusées (A) : naissance du conjoint refusée, type de rente refusé, age_terme refusé : SI1 écarté (verdict inconnu), ligne de controles_non_executes de cause directe",
              lapply(bases_f315[c("naissance_refusee", "type_refuse", "terme_refuse")], function(b) detection_315(controler_base(b, A, NULL, cv315))),
              list(naissance_refusee = vu_315(character(0), "D02c"), type_refuse = vu_315(character(0), "hors_domaine"),
                   terme_refuse = vu_315(character(0), "D09")))
verifier_egal("#315, type_rente_conjoint manquant (refusé, manquant_obligatoire, requis pour rente_conjoint) : SI1 écarté, cause du refus manquant_obligatoire",
              detection_315(controler_base(within(conjoint_315(type = "temporaire", age_terme = 60), garanties_souscrites$type_rente_conjoint[5L] <- NA),
                                           A, NULL, cv315)),
              vu_315(character(0), "manquant_obligatoire"))
# Mutant (critère 3 du § 1.4) : copie de l'espace de noms dont .regle_v_dossier_rente() ne fait rien ;
# la détection de la base sans DO2 n'y est plus : le test des détections est tué
env_m315 <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_m315
  assign(nom, g0, envir = env_m315)
}
assign(".regle_v_dossier_rente", function(ctx) invisible(NULL), envir = env_m315)
verifier("#315, mutant sans le contrôle : la détection de SI1 (base sans DO2) disparaît, le test des détections échoue",
         !identical(detection_315(env_m315$controler_base(bases_315$sans_do2, A, NULL, cv315)), attendus_315$sans_do2) &&
           identical(detection_315(controler_base(bases_315$sans_do2, A, NULL, cv315)), attendus_315$sans_do2))

# D14 par le repli (critère C14-8 ; spécification de B4b, § 1.2 ; avis d'`actuary` : une seule
# recherche de la version, contrat individuel admis) : SI1 sans dossier deces (DO1 retiré), couvert
# par AF1 (CT1, qui porte GS6 double_effet), conjoint ME2 et enfant ME1 sous sa limite, sans dossier
# double_effet : détecté ; avec DO1 : détecté (recherche par le dossier) ; affiliation postérieure à
# la survenance : non détecté ; début d'affiliation refusé (1850-01-01) : SI1 écarté, cause D02c
d14_315 <- function(r) {
  co <- ligne(r$controles, "D14", "sinistres", NA_character_)
  list(controles = co$identifiants, non_executes = ligne(r$controles_non_executes, "D14", "sinistres", NA_character_)$cause)
}
attendus_d14_315 <- list(dossier = list(controles = "SI1", non_executes = character(0)),
                         repli = list(controles = "SI1", non_executes = character(0)),
                         hors_couverture = list(controles = character(0), non_executes = character(0)),
                         debut_refuse = list(controles = character(0), non_executes = "D02c"))
bases_d14_315 <- list(dossier = double_effet_315(), repli = bases_f315$d14_repli, hors_couverture = bases_f315$d14_hors_couverture,
                      debut_refuse = bases_f315$d14_debut_refuse)
for (A315 in list(A, A0)) {
  verifier_egal(paste0("#315, D14 par le repli (C14-8) à ", format(A315), " : avec DO1, SI1 ; sans dossier deces, couvert par AF1 (CT1 porte GS6 double_effet), SI1 ; affiliation postérieure à la survenance, aucun ; début d'affiliation refusé, SI1 écarté (D02c)"),
                lapply(bases_d14_315, function(b) d14_315(controler_base(b, A315, NULL, cv315))), attendus_d14_315)
}
# mutant : copie de l'espace de noms dont .couverture3() ne rend aucun contrat (repli retiré) : la
# détection de D14 par le repli disparaît, celle par le dossier deces reste
env_r315 <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_r315
  assign(nom, g0, envir = env_r315)
}
assign(".couverture3", function(ctx, assure, date, college = NULL, inconnues = NULL) {
  structure(data.frame(i = integer(0), contrat = character(0), affiliation = logical(0), college = character(0), certain = logical(0),
                       tc = character(0), ligne = integer(0), college_id = character(0), stringsAsFactors = FALSE), feuilles = list())
}, envir = env_r315)
verifier_egal("#315, mutant sans le repli (.couverture3() vide) : D14 de SI1 sans dossier deces non détecté (le test C14-8 échoue), D14 par le dossier DO1 détecté",
              list(d14_315(env_r315$controler_base(bases_d14_315$repli, A, NULL, cv315))$controles,
                   d14_315(env_r315$controler_base(bases_d14_315$dossier, A, NULL, cv315))$controles),
              list(character(0), "SI1"))
# Prédicat sans limite d'âge (constat m2 de l'audit) : base sans DO2, GS5 rente_conjoint viagère,
# second décès SI3 (dossier deces DO5) dont la famille compte le conjoint ME2 : l'enfant né de SI1
# décide pour rente_education (SI1 candidat) : contrôle non exécuté (declaration_absente), aucune
# détection ; prédicat : SI1 inconnu pour rente_education, SI3 vrai pour rente_conjoint (la limite
# ne décide pas), que le bilan ne signale pas
m2_315 <- local({
  b <- conjoint_315(sans_do2_315())
  b$sinistres <- rbind(b$sinistres, transform(b$sinistres[1L, ], id_sinistre = "SI3"))
  b$dossiers <- rbind(b$dossiers, tab("dossiers", id_dossier = "DO5", id_sinistre = "SI3", id_garantie_souscrite = "GS1",
                                      date_ouverture = D("2025-01-22")))
  b$famille$id_sinistre[b$famille$id_membre == "ME2"] <- "SI3"
  b
})
vue_m2_315 <- ns$vue_a_date(m2_315, A, NULL, NULL)
p_m2_315 <- lapply(c(rente_conjoint = "rente_conjoint", rente_education = "rente_education"), function(g) {
  x <- ns$verdict_dossier_rente_non_ouvert(vue_m2_315, g)
  stats::setNames(x$verdict, x$id_sinistre)[c("SI1", "SI3")]
})
verifier_egal("#315, prédicat sans conventions$limite_age : contrôle non exécuté (declaration_absente), aucune détection ; prédicat : SI1 inconnu (rente_education), SI3 vrai (rente_conjoint)",
              list(detection_315(vue_m2_315$bilan), p_m2_315),
              list(vu_315(character(0), "declaration_absente"),
                   list(rente_conjoint = c(SI1 = FALSE, SI3 = TRUE), rente_education = c(SI1 = NA, SI3 = FALSE))))
# Concordance du site de .regle_vue() du contrôle avec CONTROLES_HORS_DICTIONNAIRE (constat m1 de
# l'audit) : code, table et colonne littéraux au site (exigés par le registre des règles V),
# traitement et détection lus de la constante ; le bilan porte la ligne de la constante
site_315 <- Filter(function(m) identical(m$code, "dossier_rente_non_ouvert"), sites_v105)
h_315 <- ns$CONTROLES_HORS_DICTIONNAIRE
r_c315 <- controler_base(bases_315$sans_do2, A, NULL, cv315)
verifier_egal("#315, concordance site <-> CONTROLES_HORS_DICTIONNAIRE : un site, table et colonne littérales égales à la constante, traitement et détection lus de la constante ; constat du bilan de même table, colonne et détection, signalé (traitement S)",
              list(length(site_315), site_315[[1L]]$table, litteral_v105(site_315[[1L]]$colonne),
                   deparse(site_315[[1L]]$traitement), deparse(site_315[[1L]]$detection),
                   unlist(ligne(r_c315$controles, h_315$code)[, c("table", "colonne", "detection")]),
                   nrow(ligne(r_c315$signalements, h_315$code))),
              list(1L, h_315$table, h_315$colonne, "h$traitement", "h$detection",
                   c(table = h_315$table, colonne = h_315$colonne, detection = h_315$detection), 1L))

section("donnees : D03d, situation de famille absente ou périmée (#116, rang 3 de B4b ; spécification de B4b, § 3 ; M1136)")
# Population : sinistres lus par le champ famille_inconnue du poste rentes_a_constituer (#316, rang
# 4 : .population_d03d(), réunion des situations de .situations_rente() ; population non vide sur
# construite-rentes-02 : tests/unitaires/base_construite_rentes.R, section #316). La base de
# référence n'a aucune garantie de rente : population vide. Les cas à population non vide sont
# construits ici dans une copie de l'espace de noms dont la population est donnée (lignes de
# sinistres). Base de référence : AS1, marie, situation déclarée le
# 2015-01-05 ; SI1 (deces, 2025-01-10) et SI2 (arret_travail, 2024-03-01), tous deux d'AS1.
pop_d03d <- function(lignes) {
  env <- copie_ns()
  env$.population_d03d <- function(ctx) seq_len(NROW(ctx$base$sinistres)) %in% lignes
  env
}
s_d03d <- function(m) list(seuils = list(d03d_mois = m))
cb_d03d <- function(b, declarations = s_d03d(24), lignes = 1L, lecteurs = character(0), env = pop_d03d(lignes)) {
  env$controler_base(b, A, declarations, lecteurs_famille = lecteurs)
}
vu_d03d <- function(r) {
  x <- ligne(r$controles, "D03d", "assures", "situation_familiale")
  list(controles = paste(x$nombre, x$identifiants),
       non_executes = ligne(r$controles_non_executes, "D03d", "assures", "situation_familiale")$cause,
       requises = with(r$declarations_requises[r$declarations_requises$motif %in% "D03d", , drop = FALSE],
                       paste(rubrique, cle, traitements_admis)))
}
aucun_d03d <- list(controles = character(0), non_executes = character(0), requises = character(0))

verifier_egal("#116 : D03d hors de CONTROLES_NON_IMPLEMENTES (critère de l'issue) ; traitement H du dictionnaire ; seuil d03d_mois (SEUIL_MOIS_D03D) ; cause population_non_transmise au rang 8, sans renuméroter",
              list(sum(ns$CONTROLES_NON_IMPLEMENTES$code == "D03d"), d$defauts$traitements[d$defauts$code == "D03d"],
                   ns$SEUIL_MOIS_D03D, unname(ns$.RANGS_CAUSES[c("non_implemente", "vue_empechee", "population_non_transmise")])),
              list(0L, "H", "d03d_mois", c(1L, 7L, 8L)))
# appel autonome, population transmise vide (orchestration), lecteurs non vides sans garantie de rente
verifier_egal("#116 : appel autonome (lecteurs_famille NULL) : D03d non exécuté, cause population_non_transmise, aucun seuil requis ; lecteurs_famille vide : exécuté à vide (aucune ligne) ; rente_conjoint et rente_education sur la base de référence, sans garantie de rente : population vide (#316), aucune ligne, sans seuil",
              list(vu_d03d(controler_base(base_ref, A)), vu_d03d(controler_base(base_ref, A, lecteurs_famille = character(0))),
                   vu_d03d(controler_base(base_ref, A, lecteurs_famille = c("rente_conjoint", "rente_education")))),
              list(list(controles = character(0), non_executes = "population_non_transmise", requises = character(0)), aucun_d03d, aucun_d03d))
verifier_egal("#116 : vue_a_date() porte la même règle (lecteurs_famille NULL par défaut : population_non_transmise ; vide : aucune ligne)",
              list(vu_d03d(ns$vue_a_date(base_ref, A, NULL, NULL)$bilan)$non_executes,
                   vu_d03d(ns$vue_a_date(base_ref, A, NULL, NULL, character(0))$bilan)$non_executes),
              list("population_non_transmise", character(0)))
# population non vide (SI1)
verifier_egal("#116 : population SI1 sans seuil : non exécuté (declaration_absente), déclaration requise (seuils, d03d_mois) ; population vide sans seuil : rien",
              list(vu_d03d(cb_d03d(base_ref, NULL)), vu_d03d(cb_d03d(base_ref, NULL, lignes = integer(0)))),
              list(list(controles = character(0), non_executes = "declaration_absente", requises = "seuils d03d_mois NA"), aucun_d03d))
b_manque <- within(base_ref, { assures$situation_familiale[1L] <- NA; assures$date_situation_familiale[1L] <- as.Date(NA) })
b_recente <- within(base_ref, assures$date_situation_familiale[1L] <- as.Date("2024-01-01"))
verifier_egal("#116 : seuil 24 : situation manquante : AS1 détecté ; situation de 2015-01-05, survenance 2025-01-10 : périmée, AS1 détecté ; situation de 2024-01-01 : récente, aucune ligne ; constat H sans hypothèse déclarée : hypotheses requises pour les deux référentiels",
              list(vu_d03d(cb_d03d(b_manque)), vu_d03d(cb_d03d(base_ref)), vu_d03d(cb_d03d(b_recente))),
              list(list(controles = "1 AS1", non_executes = character(0), requises = c("hypotheses comptes_sociaux H", "hypotheses solvabilite_2 H")),
                   list(controles = "1 AS1", non_executes = character(0), requises = c("hypotheses comptes_sociaux H", "hypotheses solvabilite_2 H")),
                   aucun_d03d))
# limite stricte : survenance au 2025-01-05, situation au 2015-01-05 (120 mois exactement)
b_limite <- within(base_ref, sinistres$date_survenance[1L] <- as.Date("2025-01-05"))
verifier_egal("#116 : comparaison stricte : situation datée de 120 mois exactement avant la survenance : non périmée sous d03d_mois = 120, périmée sous 119 ; d03d_mois = 0 : toute date antérieure à la survenance",
              list(vu_d03d(cb_d03d(b_limite, s_d03d(120)))$controles, vu_d03d(cb_d03d(b_limite, s_d03d(119)))$controles,
                   vu_d03d(cb_d03d(b_recente, s_d03d(0)))$controles),
              list(character(0), "1 AS1", "1 AS1"))
h_d03d <- list(seuils = list(d03d_mois = 24),
               hypotheses = data.frame(motif = "D03d", referentiel = c("comptes_sociaux", "solvabilite_2"),
                                       poste = "tous", valeur = "regle", stringsAsFactors = FALSE))
r_h <- cb_d03d(base_ref, h_d03d)
verifier_egal("#116 : hypothèse D03d regle déclarée pour les deux référentiels : placée (hypotheses_defaut, une ligne par référentiel), aucune déclaration requise",
              list(paste(r_h$hypotheses_defaut$motif, r_h$hypotheses_defaut$referentiel, r_h$hypotheses_defaut$valeur, r_h$hypotheses_defaut$nombre),
                   vu_d03d(r_h)$requises),
              list(c("D03d comptes_sociaux regle 1", "D03d solvabilite_2 regle 1"), character(0)))
# deux sinistres de la population pour AS1 : la plus tardive survenance décide (d03d_mois = 115 :
# 2015-01-05 + 115 mois = 2024-08-05, après la survenance de SI2, avant celle de SI1)
verifier_egal("#116 : deux sinistres d'AS1 dans la population (SI1 2025-01-10, SI2 2024-03-01), d03d_mois = 115 : périmée au regard de SI1, AS1 détecté une fois ; SI2 seul : non périmée",
              list(vu_d03d(cb_d03d(base_ref, s_d03d(115), lignes = 1:2))$controles, vu_d03d(cb_d03d(base_ref, s_d03d(115), lignes = 2L))$controles),
              list("1 AS1", character(0)))
# trois valeurs : survenance refusée (manquante), date de la situation refusée (manquante sous une
# situation renseignée) : verdict inconnu, ligne écartée, cause le motif du refus
b_surv <- within(base_ref, sinistres$date_survenance[1L] <- as.Date(NA))
b_date <- within(base_ref, assures$date_situation_familiale[1L] <- as.Date(NA))
verifier_egal("#116 : survenance de SI1 manquante, date de la situation d'AS1 manquante (situation renseignée) : aucune détection, D03d non exécuté, cause manquant_obligatoire",
              list(vu_d03d(cb_d03d(b_surv))[1:2], vu_d03d(cb_d03d(b_date))[1:2]),
              list(list(controles = character(0), non_executes = "manquant_obligatoire"), list(controles = character(0), non_executes = "manquant_obligatoire")))
# invariance à la valeur brute sous population injectée (C147-4 et G1 (14) pour D03d) : situation
# d'AS1 "" et "zz", puis "zz1" et "zz2" ; date de la situation et survenance de SI1 refusées sous deux
# valeurs (valeurs_refusees() de G1 (14)) : bilans identiques hors cause et hors refus de la
# cellule ; verdict inconnu, D03d non exécuté
inv_d03d <- function(t, c1, v1, v2, b0 = base_ref) {
  rs <- lapply(list(v1, v2), function(v) { b <- b0; b[[t]][[c1]][1L] <- v; cb_d03d(b) })
  sans <- function(r) { r$controles_non_executes$cause <- NULL
                        r$controles <- r$controles[!(r$controles$table == t & r$controles$colonne %in% c1), , drop = FALSE]
                        r$refus_tables <- r$refus_tables[!(r$refus_tables$table == t & r$refus_tables$colonne %in% c1), , drop = FALSE]
                        rownames(r$controles) <- rownames(r$refus_tables) <- NULL
                        r$enjeu <- NULL
                        r }
  c(identical(sans(rs[[1L]]), sans(rs[[2L]])), vu_d03d(rs[[1L]])$controles, vu_d03d(rs[[1L]])$non_executes)
}
verifier_egal("#116 : D03d, invariance à la valeur brute sous population SI1 : situation \"\" / \"zz\" sous une date périmée (2015) : AS1 détecté (la date décide) ; sous une date récente (2024) : \"\" / \"zz\" et \"zz1\" / \"zz2\", verdict inconnu, non exécuté ; date de la situation 1850 / 2090, survenance de SI1 1850 / 2090 : verdict inconnu ; bilans identiques hors cause et hors refus",
              list(inv_d03d("assures", "situation_familiale", "", "zz"),
                   inv_d03d("assures", "situation_familiale", "", "zz", b_recente),
                   inv_d03d("assures", "situation_familiale", "zz1", "zz2", b_recente),
                   inv_d03d("assures", "date_situation_familiale", D("1850-01-01"), D("2090-01-01")),
                   inv_d03d("sinistres", "date_survenance", D("1850-01-01"), D("2090-01-01"))),
              list(c("TRUE", "1 AS1"), c("TRUE", "chaine_vide"), c("TRUE", "hors_domaine"), c("TRUE", "D02c"), c("TRUE", "D02c")))
# assuré de SI1 refusé pour sa valeur (NA, "", assuré inconnu) : cause de colonne lue, la règle est
# bloquée avant le verdict (jamais appelé), une ligne de controles_non_executes au motif du refus,
# aucune détection (ces refus sont de colonne : .inconnu() reste faux, mesuré) ; un assuré refusé
# par ligne, injecté par .inconnu(), arrête le verdict (erreur interne)
bloque_d03d <- function(v) {
  env <- pop_d03d(1L)
  appels <- 0L
  v0 <- env$.verdict_d03d
  env$.verdict_d03d <- function(...) { appels <<- appels + 1L; v0(...) }
  b <- base_ref
  b$sinistres$id_assure[1L] <- v
  r <- cb_d03d(b, env = env)
  c(vu_d03d(r)$controles, vu_d03d(r)$non_executes, appels)
}
verifier_egal("#116 : sinistres.id_assure de SI1 NA, \"\", ZZ9 : D03d bloqué avant le verdict (0 appel), cause manquant_obligatoire, chaine_vide, D04b, aucune détection ; verdict appelé sur un assuré refusé : erreur interne",
              list(bloque_d03d(NA_character_), bloque_d03d(""), bloque_d03d("ZZ9"),
                   tryCatch({ env <- pop_d03d(1L)
                              env$.inconnu <- function(ctx, table, colonne) {
                                if (table == "sinistres" && colonne == "id_assure") seq_len(NROW(ctx$base$sinistres)) == 1L
                                else ns$.inconnu(ctx, table, colonne)
                              }
                              cb_d03d(base_ref, env = env); "aucune" },
                            error = function(e) grepl("erreur interne de provie : D03d", conditionMessage(e)))),
              list(c("manquant_obligatoire", "0"), c("chaine_vide", "0"), c("D04b", "0"), TRUE))
# refus d'appel
seuil_d03d <- function(v) motif_de(cb_d03d(base_ref, s_d03d(v)))
lect_d03d <- function(v) motif_de(controler_base(base_ref, A, lecteurs_famille = v))
verifier_egal("#116 : d03d_mois : -1, 1,5, NA, \"24\", c(1, 2), Inf, .MOIS_D07B_MAX + 1 refusés (plan_invalide) ; 0 et .MOIS_D07B_MAX admis",
              list(vapply(list(-1, 1.5, NA, "24", c(1, 2), Inf, ns$.MOIS_D07B_MAX + 1), seuil_d03d, ""),
                   seuil_d03d(0), seuil_d03d(ns$.MOIS_D07B_MAX)),
              list(rep("plan_invalide", 7L), "aucun", "aucun"))
verifier_egal("#116 : lecteurs_famille : NA, deces, doublon, nombre, facteur, vecteur nommé refusés (plan_invalide) ; vide et rente_education admis",
              list(vapply(list(NA_character_, "deces", c("rente_conjoint", "rente_conjoint"), 1, factor("rente_conjoint"),
                               c(a = "rente_conjoint")), lect_d03d, ""), lect_d03d(character(0)), lect_d03d("rente_education")),
              list(rep("plan_invalide", 6L), "aucun", "aucun"))
# contrat du point d'accroche : une population qui désigne un sinistre non retenu est une erreur interne
b_nr <- within(base_ref, sinistres$date_saisie[1L] <- as.Date("2026-01-01"))
verifier_egal("#116 : population hors contrat (sinistre non retenu à l'arrêté, NA) : erreur interne",
              list(tryCatch({ pop_d03d(1L)$controler_base(b_nr, A0, s_d03d(24), lecteurs_famille = character(0)); "aucune" },
                            error = function(e) grepl("erreur interne de provie : population de D03d", conditionMessage(e))),
                   tryCatch({ env <- copie_ns(); env$.population_d03d <- function(ctx) c(NA, FALSE)
                              env$controler_base(base_ref, A, s_d03d(24), lecteurs_famille = character(0)); "aucune" },
                            error = function(e) grepl("erreur interne de provie : population de D03d", conditionMessage(e)))),
              list(TRUE, TRUE))
# rang 8 : toute autre cause de la même clé l'emporte
verifier_egal("#116 : rang 8 de population_non_transmise : non_implemente, cause directe, declaration_absente, refus_induit et vue_empechee l'emportent",
              vapply(c("non_implemente", "manquant_obligatoire", "declaration_absente", "refus_induit", "vue_empechee"),
                     function(x) ns$.cause_retenue(c("population_non_transmise", x), d), "", USE.NAMES = FALSE),
              c("non_implemente", "manquant_obligatoire", "declaration_absente", "refus_induit", "vue_empechee"))
# mutants : comparaison large, plus ancienne survenance, règle retirée
mutant_d03d <- function(de, vers) {
  env <- pop_d03d(1:2)
  f <- env$.verdict_d03d
  src <- paste(deparse(f), collapse = "\n")
  stopifnot(grepl(de, src, fixed = TRUE))
  f2 <- eval(parse(text = sub(de, vers, src, fixed = TRUE)))
  environment(f2) <- env
  env$.verdict_d03d <- f2
  env
}
m_large <- mutant_d03d("< x$survenance", "<= x$survenance")
m_min <- mutant_d03d("max(surv[connues])", "min(surv[connues])")
m_retire <- pop_d03d(1L)
m_retire$.regle_v_d03d <- function(ctx) invisible(NULL)
verifier_egal("#116 : mutants : comparaison large (<=) : limite détectée ; plus ancienne survenance (min) : SI1 et SI2 sous d03d_mois = 115, non détecté ; règle retirée : situation manquante non détectée, et aucune ligne population_non_transmise hors orchestration",
              list(vu_d03d(cb_d03d(b_limite, s_d03d(120), env = m_large))$controles,
                   vu_d03d(cb_d03d(base_ref, s_d03d(115), env = m_min))$controles,
                   vu_d03d(cb_d03d(b_manque, env = m_retire))$controles,
                   vu_d03d(m_retire$controler_base(base_ref, A))$non_executes),
              list("1 AS1", character(0), character(0), character(0)))

verifier_causes("donnees_kleene_g2b_et_fin.R")
