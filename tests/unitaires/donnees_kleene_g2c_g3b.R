# Tests unitaires du module `donnees` (R/donnees.R), part 5 sur 6 : logique de Kleene (lot V, G2c et G3b).
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_donnees.R.
source(file.path(racine, "tests", "aides_donnees.R"), local = TRUE)

section("donnees : #105, lot V, conversion G2c : D11a et D11b en logique de Kleene (M808, M811 ; spécification `donnees`, erratum `1.9.7`, E-13)")
# (1) refus de valeur sur une colonne lue par le seul sous-cas du maintien (.LIT_MAINTIEN_D11) : la
# lecture grossière ne s'applique plus (E-13 (a)) ; aucune ligne (D11a, sinistres, NA) ni (D11b,
# dossiers, NA) ; une ligne au sous-cas inconnu est écartée par le mécanisme commun, cause = motif
# du refus (ligne (D11a, sinistres, date_survenance) ou (D11b, dossiers, id_garantie_souscrite)).
# Bases : mm34() (SI1 non détecté, sous-cas vrai), maint34("2024-09-01", maintien = TRUE) (sortie EV3
# de SI2 avant la fin de AF1 : SI1 détecté), cadres_m34(TRUE) (D11b, DO1 non détecté, sous-cas vrai
# restreint au collège cadres). Les cas lecture grossière (type_incompatible, C11-9, C81-5) sont
# rejoués inchangés plus haut. La date de saisie de EV3 refusée ne change pas le verdict (E-13 (b))
cb_g2c <- function(b, a = A) controler_base(b, a, s34(1000), cv34)
d11_g2c <- function(b, a = A) { r <- cb_g2c(b, a); list(co34(r, "D11a"), ne34(r, "D11a"), co34(r, "D11b"), ne34(r, "D11b")) }
mms_g2c <- maint34("2024-09-01", maintien = TRUE)
refus_g2c <- list(
  nature_si1 = within(mm34(), sinistres$nature_sinistre[1L] <- "zzz"), nature_si2 = within(mm34(), sinistres$nature_sinistre[2L] <- "zzz"),
  maintien = within(mm34(), garanties_souscrites$maintien_deces[1L] <- NA),
  code = within(mm34(), garanties_souscrites$code_garantie[1L] <- "zzz"), college = within(mm34(), garanties_souscrites$college[1L] <- "a b"),
  effet = within(mm34(), garanties_souscrites$date_effet[1L] <- D("1850-01-01")),
  fin = within(mm34(), garanties_souscrites$date_fin[1L] <- D("1850-01-01")),
  type = within(mms_g2c, evenements$type_evenement[3L] <- "zzz"), date = within(mms_g2c, evenements$date_effet[3L] <- D("1850-01-01")))
motif_g2c <- c(nature_si1 = "hors_domaine", nature_si2 = "hors_domaine", maintien = "manquant_obligatoire", code = "hors_domaine",
               college = "hors_domaine", effet = "D02c", fin = "D02c", type = "hors_domaine", date = "D02c")
r_refus_g2c <- lapply(refus_g2c, d11_g2c)
verifier_egal("#105, G2c (1), E-13 (a) : refus de valeur sur nature_sinistre (décès, arrêt), maintien_deces, code_garantie, college, date_effet, date_fin de la garantie, type_evenement et date_effet de l'événement : aucune ligne (D11a, sinistres, NA), SI1 écarté, (D11a, sinistres, date_survenance) de cause le motif ; D11b inchangé",
              r_refus_g2c, lapply(motif_g2c, function(m) list(character(0), paste("sinistres date_survenance", m), character(0), character(0))))
verifier_egal("#105, G2c (1), E-13 (b) : date de saisie de EV3 refusée (D02c) : même verdict que sans refus (SI1 détecté, aucune ligne)",
              d11_g2c(within(mms_g2c, evenements$date_saisie[3L] <- D("1850-01-01"))), d11_g2c(mms_g2c))
cm_g2c <- cadres_m34(TRUE)
refus_b_g2c <- list(maintien = within(cm_g2c, garanties_souscrites$maintien_deces[5L] <- NA),
                    nature_si1 = within(cm_g2c, sinistres$nature_sinistre[1L] <- "zzz"), nature_si2 = within(cm_g2c, sinistres$nature_sinistre[2L] <- "zzz"),
                    college_gs5 = within(cm_g2c, garanties_souscrites$college[5L] <- "a b"))
verifier_egal("#105, G2c (1), D11b : maintien_deces de GS5, nature de SI1 et de SI2, collège de GS5 refusés : aucune ligne (D11b, dossiers, NA), DO1 écarté, (D11b, dossiers, id_garantie_souscrite) de cause le motif ; DO3 détecté",
              lapply(refus_b_g2c, d11_g2c),
              lapply(c(maintien = "manquant_obligatoire", nature_si1 = "hors_domaine", nature_si2 = "hors_domaine", college_gs5 = "hors_domaine"),
                     function(m) list(character(0), character(0), rep("dossiers exacte DO3", 2L), paste("dossiers id_garantie_souscrite", m))))
# (2) sous-cas inconnu par une seule valeur refusée, pour D11a avec dossier, D11a sans dossier (SI1
# sans dossier : la couverture par tout contrat) et D11b : maintien_deces refusé, nature du décès
# refusée, nature de l'arrêt refusée, type de la sortie EV3 refusé (SI2 fini à la fin de AF1 si
# c'est une sortie), date d'effet de la rechute EV7 refusée (sortie EV3 puis rechute EV7 : en cours
# si la rechute précède la fin) ; témoins sans refus : sous-cas vrai (non détecté) ou faux (détecté)
sans_g2c <- function(b) within(b, {
  dossiers <- dossiers[dossiers$id_sinistre != "SI1", ]
  evenements <- evenements[!(evenements$id_sinistre %in% "SI1") | is.na(evenements$id_dossier), ]
})
rech_g2c <- function(b) ev34(b, id_evenement = "EV7", id_sinistre = "SI2", type_evenement = "rechute", date_effet = D("2024-10-01"),
                             date_saisie = D("2024-10-02"))
sortie_g2c <- function(b) ev34(b, id_evenement = "EV3", id_sinistre = "SI2", type_evenement = "sortie", date_effet = D("2024-09-01"),
                               date_saisie = D("2024-09-02"), motif = "reprise_travail")
cas_g2c <- function(b0, avec_ev3) list(
  temoin = b0, maintien = within(b0, garanties_souscrites$maintien_deces[garanties_souscrites$maintien_deces %in% TRUE] <- NA),
  nature_deces = within(b0, sinistres$nature_sinistre[1L] <- "zzz"), nature_arret = within(b0, sinistres$nature_sinistre[2L] <- "zzz"),
  type_sortie = { b <- if (avec_ev3) b0 else sortie_g2c(b0); b$evenements$type_evenement[b$evenements$id_evenement == "EV3"] <- "zzz"; b },
  date_rechute = { b <- rech_g2c(if (avec_ev3) within(b0, evenements$date_effet[3L] <- D("2024-09-01")) else sortie_g2c(b0))
    b$evenements$date_effet[b$evenements$id_evenement == "EV7"] <- D("1850-01-01"); b })
sous_g2c <- list(d11a = lapply(cas_g2c(mm34(), FALSE), function(b) d11_g2c(b)[1:2]),
                 d11a_sans = lapply(cas_g2c(sans_g2c(mm34()), FALSE), function(b) d11_g2c(b)[1:2]),
                 d11b = lapply(cas_g2c(cm_g2c, FALSE), function(b) d11_g2c(b)[3:4]))
attendu_a <- function(m) list(character(0), paste("sinistres date_survenance", m))
attendu_b <- function(m) list(rep("dossiers exacte DO3", 2L), paste("dossiers id_garantie_souscrite", m))
motifs_sous <- c(maintien = "manquant_obligatoire", nature_deces = "hors_domaine", nature_arret = "hors_domaine", type_sortie = "hors_domaine",
                 date_rechute = "D02c")
verifier_egal("#105, G2c (2), E-13 (b) et (c) : D11a avec dossier, D11a sans dossier, D11b : maintien_deces, nature du décès, nature de l'arrêt, type de la sortie, date de la rechute refusés : sous-cas inconnu, ligne écartée, cause = motif ; témoins : sous-cas vrai, non détecté",
              sous_g2c,
              list(d11a = c(list(temoin = list(character(0), character(0))), lapply(motifs_sous, attendu_a)),
                   d11a_sans = c(list(temoin = list(character(0), character(0))), lapply(motifs_sous, attendu_a)),
                   d11b = c(list(temoin = list(rep("dossiers exacte DO3", 2L), character(0))), lapply(motifs_sous, attendu_b))))
# déterminé malgré le refus (E-13 (c)) : sortie EV3 (2024-09-01) puis rechute EV7 (2024-10-01) ; EV8 de
# type refusé daté du 2024-08-01, qui ne peut pas suivre le dernier retenu EV7 : SI1 non détecté,
# aucune ligne ; daté du 2024-11-01 (peut suivre, avant la fin de AF1) : écarté, hors_domaine
ev8_g2c <- function(effet) ev34(rech_g2c(mms_g2c), id_evenement = "EV8", id_sinistre = "SI2", type_evenement = "zzz", date_effet = D(effet),
                                date_saisie = D(effet) + 1)
verifier_egal("#105, G2c (2), E-13 (c) : événement de type refusé qui ne peut pas suivre le dernier retenu : verdict déterminé (SI1 non détecté, aucune ligne) ; qui peut le suivre : SI1 écarté, hors_domaine",
              list(d11_g2c(ev8_g2c("2024-08-01"))[1:2], d11_g2c(ev8_g2c("2024-11-01"))[1:2]),
              list(list(character(0), character(0)), list(character(0), "sinistres date_survenance hors_domaine")))
# (3) constat de simulation (graine 20261126) : D11a (.verdict_d11(), chemin forcé, contexte simulé de
# la section G2b) contre l'énumération exhaustive (dates quotidiennes sur 15 jours, types du
# domaine, natures du domaine, collège opaque a, b et deux valeurs neuves, maintien vrai ou faux,
# présence) : SI1 décès (DO1 sur G1, C1, collège a), SI2 arrêt, AF1 (début, fin), G1 (effet,
# maintien), zéro à trois événements de SI2 (sortie, rechute, passage_invalidite) ; zéro à trois
# cellules inconnues tirées. Aucun verdict déterminé contraire à l'oracle ; sans cellule d'événement
# (fin, décès, survenance de l'arrêt, maintien, natures, collège inconnus ; événements de date
# connue), verdict et cellules pertinentes égaux à l'oracle (E-13 (d), exact) ; nombre de cas
# inconnus d'oracle déterminé (approximation E-13 (c)) rapporté
env_g2c <- env_g2b
sim_d11a <- function(nb, graine = 20261126L) ns$avec_graine(graine, lapply(seq_len(nb), function(k) {
  dom_type <- ns$.domaine3(list(dico = d), "evenements", "type_evenement")
  dom_nat <- ns$.domaine3(list(dico = d), "sinistres", "nature_sinistre")
  deb <- sample(J[1:5], 1L); fin <- sample(J[3:11], 1L); s1 <- sample(J[6:15], 1L); s2 <- sample(J[1:12], 1L)
  ne <- sample(0:3, 1L)
  ev <- data.frame(id_evenement = sprintf("E%d", seq_len(ne)), id_sinistre = rep("SI2", ne),
                   type_evenement = sample(c("sortie", "rechute", "passage_invalidite"), ne, replace = TRUE, prob = c(0.45, 0.4, 0.15)),
                   date_effet = J[sample.int(length(J), ne, replace = TRUE)], date_saisie = max(J) + seq_len(ne), stringsAsFactors = FALSE)
  base <- list(sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                                      date_survenance = c(s1, s2), stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G1", stringsAsFactors = FALSE),
               garanties_souscrites = data.frame(id_garantie_souscrite = "G1", id_contrat = "C1", code_garantie = "deces", college = "a",
                                                 date_effet = sample(J[1:4], 1L), date_fin = NA_real_, maintien_deces = runif(1L) < 0.7,
                                                 stringsAsFactors = FALSE),
               affiliations = data.frame(id_affiliation = "AF1", id_assure = "AS1", id_contrat = "C1", college = "a", date_debut = deb,
                                         date_fin = fin, stringsAsFactors = FALSE),
               evenements = ev)
  cel <- tirer_g2b(c("s1", "s2", "deb", "fin", "mt", "eg", "n1", "n2", "col",
                     if (ne > 0L) as.vector(outer(c("type", "date", "p"), seq_len(ne), paste, sep = "|"))), 3L)
  inc <- list(); nd <- list(evenements = rep(FALSE, ne)); doms <- list()
  ajouter <- function(tc, j, dom) { inc[[tc]] <<- c(inc[[tc]], j); doms[[paste0(tc, "\r", j)]] <<- dom }
  for (z in cel) {
    y <- strsplit(z, "|", fixed = TRUE)[[1L]]
    switch(y[1L], s1 = ajouter("sinistres.date_survenance", 1L, J), s2 = ajouter("sinistres.date_survenance", 2L, J),
           deb = ajouter("affiliations.date_debut", 1L, J), fin = ajouter("affiliations.date_fin", 1L, c(J, NA)),
           mt = ajouter("garanties_souscrites.maintien_deces", 1L, c(TRUE, FALSE)), eg = ajouter("garanties_souscrites.date_effet", 1L, J),
           n1 = ajouter("sinistres.nature_sinistre", 1L, dom_nat), n2 = ajouter("sinistres.nature_sinistre", 2L, dom_nat),
           col = ajouter("affiliations.college", 1L, c("a", "b", "x", "y")),
           type = ajouter("evenements.type_evenement", as.integer(y[2L]), dom_type), date = ajouter("evenements.date_effet", as.integer(y[2L]), J),
           p = { nd$evenements[as.integer(y[2L])] <- TRUE; doms[[paste0("evenements\r", y[2L])]] <- c(TRUE, FALSE) })
  }
  r <- env_g2c$.verdict_d11(ctx_g2b(base, inc, nd), character(0), forcer = TRUE)
  noyau <- list(v = as.vector(r)[1L], pert = pert_ip(attr(r, "index_pertinent"), 1L))
  te <- d$types_evenements
  o <- enum_g2b(doms, function(g) vapply(seq_len(nrow(g)), function(i) {
    gi <- g[i, , drop = FALSE]
    v <- function(t, c1, l) val_g2b(gi, paste0(t, ".", c1, "\r", l), base[[t]][[c1]][l])
    s1 <- v("sinistres", "date_survenance", 1L); de <- v("affiliations", "date_debut", 1L); fi <- v("affiliations", "date_fin", 1L)
    if (de <= s1 & (is.na(fi) | s1 <= fi)) return(FALSE)
    if (!(v("sinistres", "nature_sinistre", 1L) %in% "deces") || is.na(fi) || !(fi < s1)) return(TRUE)
    en_cours <- function(s, t, strict) {
      if (s != 2L || ne == 0L) return(TRUE)
      typ <- vapply(seq_len(ne), function(e) v("evenements", "type_evenement", e), "")
      dt <- vapply(seq_len(ne), function(e) v("evenements", "date_effet", e), 0)
      pr <- vapply(seq_len(ne), function(e) val_g2b(gi, paste0("evenements\r", e), TRUE), NA)
      k <- which(pr & typ %in% c("sortie", "rechute") & (if (strict) dt < t else dt <= t))
      if (length(k) == 0L) return(TRUE)
      k <- k[order(dt[k], te$ordre[match(typ[k], te$type_evenement)], ev$date_saisie[k], method = "radix")]
      typ[k[length(k)]] != "sortie"
    }
    !any(vapply(1:2, function(s) {
      sv <- v("sinistres", "date_survenance", s)
      v("sinistres", "nature_sinistre", s) %in% "arret_travail" && de <= sv && sv <= fi && v("affiliations", "college", 1L) == "a" &&
        v("garanties_souscrites", "date_effet", 1L) <= sv && isTRUE(v("garanties_souscrites", "maintien_deces", 1L)) &&
        en_cours(s, fi, FALSE) && en_cours(s, s1, TRUE)
    }, NA))
  }, NA))
  list(exact = !any(grepl("^evenements", names(doms))), egal = egal_g2b(noyau, o), noyau = noyau$v, oracle = o$v)
}))
x_d11a <- sim_d11a(400L)
ex_d11a <- vapply(x_d11a, `[[`, NA, "exact")
contraire_d11a <- vapply(x_d11a, function(z) !is.na(z$noyau) && !identical(z$noyau, z$oracle), NA)
approx_d11a <- vapply(x_d11a, function(z) is.na(z$noyau) && !is.na(z$oracle), NA)
cat("  G2c, oracle D11a : 400 cas,", sum(ex_d11a), "sans cellule d'événement ;", sum(approx_d11a),
    "inconnus d'oracle déterminé (approximation E-13 (c))\n")
verifier_egal("#105, G2c (3), constat de simulation (graine 20261126) : D11a 400 cas : aucun verdict déterminé contraire à l'oracle ; sans cellule d'événement, verdict et cellules pertinentes égaux à l'oracle (exact, E-13 (d))",
              list(sum(contraire_d11a), all(vapply(x_d11a[ex_d11a], `[[`, NA, "egal"))), list(0L, TRUE))
# (4) .couverture3() avec `college` et `inconnues` (E-13 (e)) contre l'énumération exhaustive
# (graine 20261126) : une ou deux affiliations de AS1 (collège a ou b), date, début, fin, collège
# de chaque affiliation, collège de l'élément (a) et présence tirés inconnus (trois au plus) ;
# verdict « il existe une couverture dans ce collège » et cellules pertinentes
sim_cvc <- function(nb) ns$avec_graine(20261126L, vapply(seq_len(nb), function(k) {
  ma <- sample(1:2, 1L)
  db <- sample(J, ma, replace = TRUE)
  af <- data.frame(id_affiliation = paste0("A", 1:ma), id_assure = "AS1", id_contrat = "C1", college = sample(c("a", "b"), ma, replace = TRUE),
                   date_debut = db, date_fin = ifelse(runif(ma) < 0.4, NA, pmin(db + sample(0:8, ma, replace = TRUE), max(J))),
                   stringsAsFactors = FALSE)
  d0 <- sample(J, 1L)
  cel <- tirer_g2b(c("d", "ce", as.vector(outer(c("date_debut", "date_fin", "college", "p"), 1:ma, paste, sep = "|"))), 3L)
  inc <- list(); nd <- list(affiliations = rep(FALSE, ma)); doms <- list()
  for (z in cel) {
    if (z == "d") { doms[["sinistres.date_survenance\r1"]] <- J; next }
    if (z == "ce") { doms[["garanties_souscrites.college\r9"]] <- c("a", "b", "x", "y"); next }
    y <- strsplit(z, "|", fixed = TRUE)[[1L]]; l <- as.integer(y[2L])
    if (y[1L] == "p") { nd$affiliations[l] <- TRUE; doms[[paste0("affiliations\r", l)]] <- c(TRUE, FALSE); next }
    tc <- paste0("affiliations.", y[1L])
    inc[[tc]] <- c(inc[[tc]], l)
    doms[[paste0(tc, "\r", l)]] <- switch(y[1L], date_debut = J, date_fin = c(J, NA), college = c("a", "b", "x", "y"))
  }
  ctx <- ctx_g2b(list(affiliations = af), inc, nd)
  did <- if ("d" %in% cel) "sinistres.date_survenance\r1" else NA_character_
  cid <- if ("ce" %in% cel) "garanties_souscrites.college\r9" else NA_character_
  cv <- env_g2c$.couverture3(ctx, "AS1", d0, college = "a", inconnues = list(date = did, college = cid))
  fe <- attr(cv, "feuilles")
  noyau <- ns$.arbre3(if (length(fe) > 0L) ns$.noeud3("ou", fe) else ns$.constante3(FALSE))
  o <- enum_g2b(doms, function(g) {
    dt <- val_g2b(g, "sinistres.date_survenance\r1", d0); ce <- val_g2b(g, "garanties_souscrites.college\r9", "a")
    Reduce(`|`, lapply(1:ma, function(l) {
      v <- function(c1) val_g2b(g, paste0("affiliations.", c1, "\r", l), af[[c1]][l])
      fi <- v("date_fin")
      val_g2b(g, paste0("affiliations\r", l), TRUE) & v("date_debut") <= dt & (is.na(fi) | dt <= fi) & v("college") == ce
    }), FALSE)
  })
  egal_g2b(noyau, o)
}, NA))
verifier_egal("#105, G2c (4), constat de simulation (graine 20261126) : .couverture3(college, inconnues) 300 cas : verdict et cellules pertinentes égaux à l'énumération exhaustive",
              sum(sim_cvc(300L)), 300L)
# (5) collège refusé sur l'affiliation (appel interne, contexte simulé : DO1 sur G5, C1 collège cadres ;
# AF1 de AS1 à C1, collège ensemble, couvre SI1 : D11b vrai) : collège de AF1 inconnu : inconnu,
# pertinent affiliations.college ; collège de G5 inconnu : inconnu, pertinent garanties_souscrites.college ;
# nature de C1 inconnue : inconnu, pertinente ; maintien_deces refusé de valeur brute TRUE (AF2 cadres
# finie avant le décès, arrêt SI2 en cours) : jamais « sous-cas vrai » (inconnu) ; témoins
base_b_g2c <- function(maintien = FALSE) list(
  sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                         date_survenance = c(J[12], J[3]), stringsAsFactors = FALSE),
  dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G5", stringsAsFactors = FALSE),
  garanties_souscrites = data.frame(id_garantie_souscrite = "G5", id_contrat = "C1", code_garantie = "deces", college = "cadres",
                                    date_effet = J[1], date_fin = NA_real_, maintien_deces = maintien, stringsAsFactors = FALSE),
  contrats = data.frame(id_contrat = "C1", id_assure = NA_character_, nature_contrat = "collectif_obligatoire", date_effet = J[1],
                        date_fin = NA_real_, date_terme = NA_real_, stringsAsFactors = FALSE),
  affiliations = data.frame(id_affiliation = c("AF1", "AF2"), id_assure = "AS1", id_contrat = "C1", college = c("ensemble", "cadres"),
                            date_debut = c(J[10], J[1]), date_fin = c(NA, J[8]), stringsAsFactors = FALSE),
  evenements = data.frame(id_evenement = character(0), id_sinistre = character(0), type_evenement = character(0), date_effet = numeric(0),
                          date_saisie = numeric(0), stringsAsFactors = FALSE))
v11b_g2c <- function(inc, maintien = FALSE) {
  r <- env_g2c$.verdict_d11b(ctx_g2b(base_b_g2c(maintien), inc), character(0), forcer = TRUE)
  list(as.vector(r)[1L], as.character(pert_ip(attr(r, "index_pertinent"), 1L)))
}
verifier_egal("#105, G2c (5), D11b (appel interne) : témoin vrai ; collège de AF1 refusé : inconnu (affiliations.college 1) ; collège de G5 refusé : inconnu (garanties_souscrites.college 1) ; nature de C1 refusée : inconnu (contrats.nature_contrat 1) ; maintien TRUE : faux (sous-cas vrai) ; maintien refusé de valeur brute TRUE : inconnu",
              list(v11b_g2c(list()), v11b_g2c(list("affiliations.college" = 1L)), v11b_g2c(list("garanties_souscrites.college" = 1L)),
                   v11b_g2c(list("contrats.nature_contrat" = 1L)), v11b_g2c(list(), TRUE),
                   v11b_g2c(list("garanties_souscrites.maintien_deces" = 1L), TRUE)),
              list(list(TRUE, character(0)), list(NA, "affiliations.college\r1"), list(NA, "garanties_souscrites.college\r1"),
                   list(NA, "contrats.nature_contrat\r1"), list(FALSE, character(0)), list(NA, "garanties_souscrites.maintien_deces\r1")))
# de bout en bout : collège de GS5 refusé (D11b positif de C81-4) : DO1 écarté, hors_domaine ; nature de
# CT1 refusée : écarté (un contrat de nature inconnue peut être individuel, E-13 (b))
verifier_egal("#105, G2c (5), D11b de bout en bout : collège de la garantie du dossier refusé, nature du contrat refusée : DO1 écarté, (D11b, dossiers, id_garantie_souscrite) hors_domaine ; témoin : DO1 détecté",
              list(d11_g2c(cadres34(base_ref))[3:4], d11_g2c(within(cadres34(base_ref), garanties_souscrites$college[5L] <- "a b"))[3:4],
                   d11_g2c(within(cadres34(base_ref), contrats$nature_contrat[1L] <- "zzz"))[3:4]),
              list(list(rep("dossiers exacte DO1", 2L), character(0)), list(character(0), "dossiers id_garantie_souscrite hors_domaine"),
                   list(character(0), "dossiers id_garantie_souscrite hors_domaine")))
# maintien_deces refusé de valeur brute TRUE sur D11a (appel interne, base de (3) sans événement,
# sous-cas vrai sans refus) : inconnu, jamais vrai ; date de saisie et identifiant d'un événement
# refusés : verdict identique (E-13 (b))
base_a_g2c <- list(
  sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                         date_survenance = c(J[12], J[3]), stringsAsFactors = FALSE),
  dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G1", stringsAsFactors = FALSE),
  garanties_souscrites = data.frame(id_garantie_souscrite = "G1", id_contrat = "C1", code_garantie = "deces", college = "a", date_effet = J[1],
                                    date_fin = NA_real_, maintien_deces = TRUE, stringsAsFactors = FALSE),
  affiliations = data.frame(id_affiliation = "AF1", id_assure = "AS1", id_contrat = "C1", college = "a", date_debut = J[1], date_fin = J[8],
                            stringsAsFactors = FALSE),
  evenements = data.frame(id_evenement = c("E1", "E2"), id_sinistre = "SI2", type_evenement = c("sortie", "rechute"), date_effet = c(J[4], J[4]),
                          date_saisie = c(J[5], J[6]), stringsAsFactors = FALSE))
v11a_g2c <- function(inc) {
  r <- env_g2c$.verdict_d11(ctx_g2b(base_a_g2c, inc), character(0), forcer = TRUE)
  list(as.vector(r)[1L], as.character(pert_ip(attr(r, "index_pertinent"), 1L)))
}
verifier_egal("#105, G2c (5), D11a (appel interne) : sortie E1 et rechute E2 du même jour (rechute après la sortie, § 4.2) : sous-cas vrai, faux ; maintien refusé de valeur brute TRUE : inconnu ; date de saisie, identifiant de E1 ou de E2 refusés : faux, comme sans refus",
              list(v11a_g2c(list()), v11a_g2c(list("garanties_souscrites.maintien_deces" = 1L)), v11a_g2c(list("evenements.date_saisie" = 1:2)),
                   v11a_g2c(list("evenements.id_evenement" = 1:2))),
              list(list(FALSE, character(0)), list(NA, "garanties_souscrites.maintien_deces\r1"), list(FALSE, character(0)),
                   list(FALSE, character(0))))
# approximation sûre (E-14 (d)) : verdict déterminé égal à l'oracle, cellules pertinentes de
# l'oracle comprises dans celles du noyau, verdict inconnu à pertinence non vide
sur_g2b <- function(x, y) (is.na(x$v) || identical(x$v, y$v)) && all(as.character(y$pert) %in% as.character(x$pert)) &&
  (!is.na(x$v) || length(x$pert) > 0L)
# (m1, R2) oracle du collège : D11a et D11b (chemin forcé) contre l'énumération exhaustive (graine
# 20261127) : DO1 de SI1 (décès de AS1) sur G5 (C1, collège tiré, maintien tiré) ; G6 (C1,
# ensemble, maintien tiré) ; AF1 et AF2 (AS1, C1, collèges, débuts, fins tirés) ; SI2 (arrêt, aucun
# événement) ; cellules tirées parmi les collèges de AF1, AF2 et G5, la fin de AF1 et la survenance
# du décès (trois au plus). Collège : colonne obligatoire, domaine ensemble, cadres et deux valeurs
# neuves, sans l'absence (.feuille_college3(), comme .versions3()). Rend, par cas, l'égalité (ou
# l'approximation sûre, selon egal_g2b) de D11a et de D11b.
dom_col_e14 <- c("ensemble", "cadres", "x", "y")
base_col_e14 <- function(col_aff, col_gs, deb, fin, s1, s2, mt) list(
  sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                         date_survenance = c(s1, s2), stringsAsFactors = FALSE),
  dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G5", stringsAsFactors = FALSE),
  garanties_souscrites = data.frame(id_garantie_souscrite = c("G5", "G6"), id_contrat = "C1", code_garantie = "deces",
                                    college = c(col_gs, "ensemble"), date_effet = J[1], date_fin = NA_real_, maintien_deces = mt,
                                    stringsAsFactors = FALSE),
  contrats = data.frame(id_contrat = "C1", id_assure = NA_character_, nature_contrat = "collectif_obligatoire", date_effet = J[1],
                        date_fin = NA_real_, date_terme = NA_real_, stringsAsFactors = FALSE),
  affiliations = data.frame(id_affiliation = c("AF1", "AF2"), id_assure = "AS1", id_contrat = "C1", college = col_aff, date_debut = deb,
                            date_fin = fin, stringsAsFactors = FALSE),
  evenements = data.frame(id_evenement = character(0), id_sinistre = character(0), type_evenement = character(0), date_effet = numeric(0),
                          date_saisie = numeric(0), stringsAsFactors = FALSE))
sim_col_e14 <- function(nb) ns$avec_graine(20261127L, lapply(seq_len(nb), function(k) {
  mt <- runif(2L) < 0.6
  b <- base_col_e14(sample(c("ensemble", "cadres"), 2L, TRUE), sample(c("ensemble", "cadres"), 1L), sample(J[1:6], 2L, TRUE),
                    ifelse(runif(2L) < 0.3, NA, sample(J[5:12], 2L, TRUE)), sample(J[8:15], 1L), sample(J[1:10], 1L), mt)
  cel <- tirer_g2b(c("ac1", "ac2", "gc", "f1", "s1"), 3L)
  inc <- list(); doms <- list()
  ajouter <- function(tc, j, dom) { inc[[tc]] <<- c(inc[[tc]], j); doms[[paste0(tc, "\r", j)]] <<- dom }
  for (z in cel) switch(z, ac1 = ajouter("affiliations.college", 1L, dom_col_e14), ac2 = ajouter("affiliations.college", 2L, dom_col_e14),
                        gc = ajouter("garanties_souscrites.college", 1L, dom_col_e14), f1 = ajouter("affiliations.date_fin", 1L, c(J, NA)),
                        s1 = ajouter("sinistres.date_survenance", 1L, J))
  ctx <- ctx_g2b(b, inc)
  noyau <- function(r) list(v = as.vector(r)[1L], pert = pert_ip(attr(r, "index_pertinent"), 1L))
  na <- noyau(env_g2c$.verdict_d11(ctx, character(0), forcer = TRUE))
  nb_ <- noyau(env_g2c$.verdict_d11b(ctx, character(0), forcer = TRUE))
  oracle <- function(d11b) enum_g2b(doms, function(g) {
    v <- function(t, c1, l) val_g2b(g, paste0(t, ".", c1, "\r", l), b[[t]][[c1]][l])
    s1 <- v("sinistres", "date_survenance", 1L)
    s2 <- b$sinistres$date_survenance[2L]
    cg <- v("garanties_souscrites", "college", 1L)
    aff <- lapply(1:2, function(a) list(col = v("affiliations", "college", a), deb = v("affiliations", "date_debut", a),
                                        fin = v("affiliations", "date_fin", a)))
    couvre <- function(x, d) x$deb <= d & (is.na(x$fin) | d <= x$fin)
    # paire (affiliation, arrêt SI2) du sous-cas : fin antérieure au décès, arrêt survenu pendant
    # l'affiliation, maintien_deces TRUE d'une version (G5, G6 ; en vigueur) de même collège
    paire <- function(x) !is.na(x$fin) & x$fin < s1 & couvre(x, s2) & ((cg == x$col & mt[1L]) | ("ensemble" == x$col & mt[2L])) &
      (if (d11b) x$col == cg else TRUE)
    sous <- Reduce(`|`, lapply(aff, paire))
    if (!d11b) return(!Reduce(`|`, lapply(aff, couvre, s1)) & !sous)
    !Reduce(`|`, lapply(aff, function(x) couvre(x, s1) & x$col == cg)) & Reduce(`|`, lapply(aff, function(x) couvre(x, s1) & x$col != cg)) & !sous
  })
  c(d11a = egal_g2b(na, oracle(FALSE)), d11b = egal_g2b(nb_, oracle(TRUE)))
}))
x_col_e14 <- do.call(rbind, sim_col_e14(300L))
verifier_egal("#105, G2c, reprise (m1, R2), constat de simulation (graine 20261127) : D11a et D11b 300 cas, collèges de l'affiliation et de la garantie refusés (colonnes obligatoires, sans l'absence), fin, survenance : verdict et cellules pertinentes égaux à l'énumération exhaustive",
              colSums(x_col_e14), c(d11a = 300, d11b = 300))
# C-E14-1 : budget infini (argument interne) : identité avec l'exact sur les oracles D10c, D10d, D14,
# D11a (sans cellule d'événement) et D11b ; au budget B, aucun arbre de ces oracles n'est approché
d11a_e14 <- function(nb) {
  x <- sim_d11a(nb)
  ex <- vapply(x, `[[`, NA, "exact")
  c(contraire = sum(vapply(x, function(z) !is.na(z$noyau) && !identical(z$noyau, z$oracle), NA)),
    egal = sum(vapply(x[ex], `[[`, NA, "egal")), exact = sum(ex))
}
e14_1 <- avec_budget_e14(Inf, list(sum(sim_d10c(100L)), sum(sim_d10d(100L)), sum(sim_d14(100L)), d11a_e14(150L),
                                   colSums(do.call(rbind, sim_col_e14(100L)))))
e14_1d <- avec_budget_e14(B_e14, { sim_d10c(100L); sim_d10d(100L); sim_d14(100L); sim_d11a(150L); sim_col_e14(100L); etat_e14() })
verifier_egal("#105, E-14, C-E14-1 : budget infini : D10c, D10d, D14 100 cas chacun, D11a 150 cas (sans cellule d'événement), D11a et D11b 100 cas du collège : égaux à l'énumération exhaustive ; au budget B, aucun arbre approché",
              list(e14_1[1:3], e14_1[[4]][c("contraire", "egal")] - c(0, e14_1[[4]][["exact"]]), e14_1[[5]], e14_1d[["approche"]]),
              list(list(100L, 100L, 100L), c(contraire = 0, egal = 0), c(d11a = 100, d11b = 100), 0L))
# C-E14-2 : budget faible forcé (8, 40 et 200) : aucun verdict déterminé contraire à l'oracle,
# cellules pertinentes de l'oracle comprises, verdict inconnu à pertinence non vide (sur_g2b) ;
# nombre d'arbres approchés rapporté, strictement positif à chaque budget
egal_exact_e14 <- egal_g2b
egal_g2b <- sur_g2b
e14_2 <- lapply(c(8, 40, 200), function(bu) avec_budget_e14(bu, list(
  ok = c(sum(sim_d10c(100L)), sum(sim_d10d(100L)), sum(sim_d14(100L)), d11a_e14(150L)[["contraire"]],
         colSums(do.call(rbind, sim_col_e14(100L)))),
  etat = etat_e14())))
egal_g2b <- egal_exact_e14
cat("  E-14, C-E14-2 : arbres approchés / évalués aux budgets 8, 40, 200 :",
    paste(vapply(e14_2, function(z) paste(z$etat[["approche"]], z$etat[["n"]], sep = "/"), ""), collapse = ", "), "\n")
verifier_egal("#105, E-14, C-E14-2 : budget faible forcé (8, 40, 200) : D10c, D10d, D14 100 cas, D11a 150 cas (aucun verdict contraire), D11a et D11b 100 cas du collège : approximation sûre (verdict déterminé exact, pertinence sur-ensemble, inconnu à pertinence non vide) ; des arbres approchés à chaque budget",
              lapply(e14_2, function(z) list(z$ok, z$etat[["approche"]] > 0L)),
              rep(list(list(c(100, 100, 100, 0, d11a = 100, d11b = 100), TRUE)), 3L))
# C-E14-3 : invariance à l'ordre des lignes en mode approché (budget 40, copie de l'espace de noms) :
# base de l'audit à 7 refus, base du maintien à sortie refusée, bases D10d et D14 à refus ; bilan
# identique après inversion et après une permutation tirée (graine 131) ; arbres approchés
refus7_e14 <- function(k = 7L) {
  b <- maint34("2024-09-01", maintien = TRUE)
  etapes <- list(function(b) { b$sinistres$date_survenance[1L] <- D("1850-01-01"); b },
                 function(b) { b$sinistres$date_survenance[2L] <- D("1850-01-01"); b },
                 function(b) { b$affiliations$date_fin[1L] <- D("1850-01-01"); b },
                 function(b) { b$garanties_souscrites$maintien_deces[1L] <- NA; b },
                 function(b) { b$evenements$type_evenement[3L] <- "zzz"; b },
                 function(b) { b$evenements$type_evenement[1L] <- "zzz"; b },
                 function(b) { b$affiliations$date_debut[1L] <- D("1850-01-01"); b })
  for (q in seq_len(k)) b <- etapes[[q]](b)
  b
}
bases_e14 <- list(refus7_e14(5L), within(mm34("2024-09-01"), evenements$date_effet[3L] <- D("1850-01-01")),
                  sd_v105(function(b) { b$affiliations$date_debut[1L] <- D("1850-01-01"); b$sinistres$date_survenance[1L] <- D("1850-01-01"); b }),
                  within(d14_34(), { famille$date_naissance[1L] <- D("1850-01-01"); sinistres$date_survenance[1L] <- D("1850-01-01") }))
e14_3 <- avec_budget_e14(40, list(lapply(bases_e14, function(b) {
  f <- function(x) env_e14$controler_base(x, A, s34(1000), cv34)
  r <- f(b)
  c(inversion = identical(f(inverser_lignes(b)), r), permutation = identical(f(melanger_lignes(b, 131L)), r))
}), etat_e14()), env = env_e14)
verifier_egal("#105, E-14, C-E14-3 : budget 40 : 4 bases à refus (7 refus de l'audit jusqu'au cinquième, sortie refusée, D10d, D14) : bilan identique après inversion des lignes et après une permutation tirée (graine 131) ; des arbres approchés",
              list(e14_3[[1L]], e14_3[[2L]][["approche"]] > 0L), list(rep(list(c(inversion = TRUE, permutation = TRUE)), 4L), TRUE))
# C-E14-4 : cas de l'audit (7 refus, de bout en bout), D10d (4 dossiers non déterminés), D14 (2
# enfants) : nombre d'arbres évalués et approchés, décompte W avec toutes les cellules partagées
# (champ interne `w_inf` de .arbre3(), sans évaluation, sans chronomètre) des arbres approchés, au-
# dessus de B, et assertion W ≤ B sur le plus grand décompte W(C) des arbres évalués (sans
# chronomètre ; W ≤ B n'est vrai par construction que si C est non vide, un groupe qui ferait
# dépasser B n'étant pas pris ; avec C vide, W = décompte(C) n'est pas comparé au budget dans
# .arbre3() et peut le dépasser : l'assertion porte sur ce cas ; réserve M-1 de l'audit de G3a) ;
# verdicts inchangés (valeurs de l'évaluation exacte de 8029af5,
# mesurées : D11a écarté, manquant_obligatoire ; D10d et D14 inconnus, toutes les cellules
# pertinentes ; D14 sans parametre_non_defini)
e14_4a <- avec_budget_e14(B_e14, {
  r <- env_e14$controler_base(refus7_e14(), A, s34(1000), cv34)
  list(co34(r, "D11a"), co34(r, "D11b"), ne34(r, "D11a"), ne34(r, "D11b"), etat_e14(), range(journal_e14$w_inf_approches),
       journal_e14$w_inf, journal_e14$w <= B_e14)
}, env = env_e14)
d10d_e14 <- function(m) {
  gs <- data.frame(id_garantie_souscrite = paste0("G", 1:m), id_contrat = paste0("C", 1:m), code_garantie = "invalidite", college = "a",
                   date_effet = J[1] + 0:(m - 1), date_fin = NA_real_, stringsAsFactors = FALSE)
  af <- data.frame(id_affiliation = paste0("AF", 1:m), id_assure = "AS1", id_contrat = paste0("C", 1:m), college = "a",
                   date_debut = J[2] + 0:(m - 1), date_fin = J[8] + 0:(m - 1), stringsAsFactors = FALSE)
  dos <- data.frame(id_dossier = paste0("DO", 1:m), id_sinistre = "SI1", id_garantie_souscrite = paste0("G", 1:m), stringsAsFactors = FALSE)
  base <- list(evenements = data.frame(id_evenement = "EV1", id_sinistre = "SI1", type_evenement = "passage_invalidite", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = "SI1", id_assure = "AS1", date_survenance = J[5], stringsAsFactors = FALSE),
               dossiers = dos, garanties_souscrites = gs, affiliations = af)
  inc <- list("sinistres.date_survenance" = 1L, "garanties_souscrites.date_effet" = 1:m, "affiliations.date_debut" = 1:m,
              "affiliations.date_fin" = 1:m, "evenements.type_evenement" = 1L)
  r <- env_g2b$.verdict_d10d(ctx_g2b(base, inc, list(dossiers = rep(TRUE, m), affiliations = rep(FALSE, m))), character(0))
  list(as.vector(r), length(pert_ip(attr(r, "index_pertinent"), 1L)))
}
d14_e14 <- function(m) {
  base <- list(sinistres = data.frame(id_sinistre = "SI1", nature_sinistre = "deces", date_survenance = J[5],
                                      date_instruction = as.numeric(D("2025-02-01")), stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G1", stringsAsFactors = FALSE),
               garanties_souscrites = data.frame(id_garantie_souscrite = c("G1", "G6"), id_contrat = "C1", code_garantie = c("deces", "double_effet"),
                                                 college = "a", date_effet = c(min(J), J[3]), date_fin = NA, conjoint_vise = c(NA, "marie"),
                                                 prolongation_handicap = c(NA, FALSE), stringsAsFactors = FALSE),
               parametres = data.frame(id_garantie_souscrite = "G6", parametre = "age_limite", valeur = 18, stringsAsFactors = FALSE),
               famille = data.frame(id_membre = c(paste0("ME", 1:m), "MC"), id_sinistre = "SI1", lien = c(rep("enfant", m), "conjoint"),
                                    date_naissance = c(J_n[1:m], as.numeric(D("1968-01-01"))), situation = c(rep("scolarise", m), NA),
                                    date_deces = NA_real_, stringsAsFactors = FALSE))
  inc <- list("sinistres.date_survenance" = 1L, "famille.date_naissance" = 1:m, "famille.situation" = 1:m, "famille.date_deces" = m + 1L,
              "garanties_souscrites.date_effet" = 2L, "garanties_souscrites.code_garantie" = 1L)
  x <- env_g2b$.verdict_d14_3(ctx_g2b(base, inc, list(famille = rep(FALSE, m + 1L))), la_g2b, FALSE)
  list(x$v, length(x$pert[[1L]]))
}
e14_4b <- list(avec_budget_e14(B_e14, list(d10d_e14(4L), etat_e14(), journal_e14$w_inf_approches, journal_e14$w_inf, journal_e14$w <= B_e14)),
               avec_budget_e14(B_e14, list(d14_e14(2L), etat_e14(), journal_e14$w_inf_approches, journal_e14$w_inf, journal_e14$w <= B_e14)))
cat("  E-14, C-E14-4 : arbres évalués / approchés (7 refus, D10d, D14) :",
    paste(vapply(list(e14_4a[[5L]], e14_4b[[1L]][[2L]], e14_4b[[2L]][[2L]]), paste, "", collapse = " / "), collapse = " ; "),
    "; w_inf des arbres approchés :", paste(vapply(list(e14_4a[[6L]], e14_4b[[1L]][[3L]], e14_4b[[2L]][[3L]]), function(z)
      paste(format(z, big.mark = " "), collapse = ", "), ""), collapse = " ; "), "; B =", format(B_e14, big.mark = " "), "\n")
verifier_egal("#105, E-14, C-E14-4 : 7 refus de l'audit (de bout en bout) : 3 arbres approchés sur 29 (D11a et D11b ; depuis G3b, sept arbres de plus, non approchés, des règles D07a, D07b et D10f converties ; depuis G3c, deux de plus, non approchés, de D08 ; depuis #315, huit de plus, non approchés, du contrôle dossier_rente_non_ouvert), w_inf de 6 350 400 à 7 408 800 (> B), W ≤ B ; D10d à 4 dossiers non déterminés : 1 arbre approché sur 1 (w_inf 316 763 136), W ≤ B ; D14 à 2 enfants : 1 arbre approché sur 6 (w_inf 119 439 360), W ≤ B ; verdicts de l'évaluation exacte (D11a écarté, manquant_obligatoire ; D10d inconnu, 18 cellules pertinentes ; D14 inconnu, 8)",
              list(e14_4a, e14_4b),
              list(list(character(0), character(0), "sinistres date_survenance manquant_obligatoire", character(0),
                        c(n = 29L, approche = 3L), c(6350400, 7408800), 7408800, TRUE),
                   list(list(list(NA, 18L), c(n = 1L, approche = 1L), 316763136, 316763136, TRUE),
                        list(list(NA, 8L), c(n = 6L, approche = 1L), 119439360, 119439360, TRUE))))
# C-E14-5 : feuille de l'arrêt en cours (.arret_feuille3()) évaluée événement par événement contre
# l'énumération de ses cellules (`lineaire` faux), 200 arbres tirés (graine 20261128) : zéro à six
# événements facultatifs de SI2 (type, date d'effet ou les deux refusés, ou non déterminé) parmi
# zéro à deux événements connus ; t connu ou inconnu (fin d'affiliation), strict ou non ; la
# feuille seule, sa négation, ou avec une feuille de seuil ou une seconde feuille de l'arrêt qui
# lisent t (conditionné) : verdict et cellules pertinentes identiques. Décompte linéaire : 20
# événements de type refusé, t connu : grille propre de 41 (une issue par type possible et le
# verdict de base ; l'énumération en compterait 3^20), inconnu, 20 cellules pertinentes
sim_arret_e14 <- function(nb) ns$avec_graine(20261128L, vapply(seq_len(nb), function(k) {
  nf <- sample(0:6, 1L)
  ne <- nf + sample(0:2, 1L)
  ev <- data.frame(id_evenement = sprintf("E%d", seq_len(ne)), id_sinistre = rep("SI2", ne),
                   type_evenement = sample(c("sortie", "rechute", "passage_invalidite"), ne, replace = TRUE),
                   date_effet = J[sample.int(length(J), ne, replace = TRUE)], date_saisie = max(J) + seq_len(ne), stringsAsFactors = FALSE)
  base <- list(sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                                      date_survenance = c(J[12], J[2]), stringsAsFactors = FALSE), evenements = ev)
  inc <- list(); nd <- list(evenements = rep(FALSE, ne))
  for (e in sample.int(ne, nf)) {
    z <- sample(c("type", "date", "les_deux", "nd"), 1L)
    if (z %in% c("type", "les_deux")) inc[["evenements.type_evenement"]] <- c(inc[["evenements.type_evenement"]], e)
    if (z %in% c("date", "les_deux")) inc[["evenements.date_effet"]] <- c(inc[["evenements.date_effet"]], e)
    if (z == "nd") nd$evenements[e] <- TRUE
  }
  ctx <- ctx_g2b(base, inc, nd)
  ev3 <- env_g2b$.evenements_d11(ctx)
  tid <- if (runif(1L) < 0.5) "affiliations.date_fin\r1" else NA_character_
  strict <- runif(1L) < 0.5
  fe <- env_g2b$.arret_feuille3(ctx, ev3, 2L, sample(J, 1L), tid, strict, range(J), TRUE, "u", new.env())
  forme <- if (is.na(tid)) sample(1:2, 1L) else sample(1:4, 1L)
  seuil <- sample(J, 1L)
  arbre <- switch(forme, fe, ns$.noeud3("non", list(fe)),
                  ns$.noeud3(sample(c("et", "ou"), 1L), list(fe, ns$.feuille3(tid, function(sigs) stats::setNames(list(ns$.reps_date3(range(J), TRUE, seuil)), tid),
                                                                              function(a, n) a[[tid]] <= seuil))),
                  ns$.noeud3("et", list(fe, env_g2b$.arret_feuille3(ctx, ev3, 2L, NA, tid, !strict, range(J), TRUE, "v", new.env()))))
  x1 <- ns$.arbre3(arbre)
  x0 <- ns$.arbre3(arbre, lineaire = FALSE)
  identical(list(x1$v, sort(x1$pert)), list(x0$v, sort(x0$pert)))
}, NA))
ctx20_e14 <- ctx_g2b(list(sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                                                 date_survenance = c(J[12], J[2]), stringsAsFactors = FALSE),
                          evenements = data.frame(id_evenement = sprintf("E%d", 1:20), id_sinistre = "SI2", type_evenement = "sortie",
                                                  date_effet = J[3], date_saisie = max(J) + 1:20, stringsAsFactors = FALSE)),
                     list("evenements.type_evenement" = 1:20))
x20_e14 <- ns$.arbre3(env_g2b$.arret_feuille3(ctx20_e14, env_g2b$.evenements_d11(ctx20_e14), 2L, J[10], NA_character_, FALSE, range(J), TRUE,
                                              "u", new.env()))
verifier_egal("#105, E-14, C-E14-5 : feuille de l'arrêt événement par événement contre l'énumération, 200 arbres (0 à 6 facultatifs) : identiques ; 20 facultatifs : grille propre 41 (linéaire), W = 21 × 41, inconnu, 20 cellules pertinentes",
              list(sum(sim_arret_e14(200L)), x20_e14$grilles, x20_e14$w, x20_e14$v, length(x20_e14$pert)),
              list(200L, 41, 21 * 41, NA, 20L))
# C-E14-6 : la grille n'est jamais matérialisée : 40 cellules partagées booléennes (grille de
# 2^40 affectations), deux feuilles par cellule, OU des ET : budget infini, inconnu dès la seconde
# affectation, les 40 cellules pertinentes ; budget B : C vide, cellules lues indépendamment,
# même verdict et mêmes cellules
ids_e14 <- paste0("x.c\r", 1:40)
feuille_e14 <- function(id) ns$.feuille3(id, function(sigs) stats::setNames(list(c(FALSE, TRUE)), id), function(a, n) a[[id]])
arbre40_e14 <- ns$.noeud3("ou", lapply(ids_e14, function(id) ns$.noeud3("et", list(feuille_e14(id), feuille_e14(id)))))
x40_e14 <- list(ns$.arbre3(arbre40_e14, budget = Inf), ns$.arbre3(arbre40_e14))
verifier_egal("#105, E-14, C-E14-6 : grille de 2^40 affectations parcourue sans être construite (budget infini, exact) ; au budget B, approché : inconnu, 40 cellules pertinentes dans les deux cas",
              lapply(x40_e14, function(x) list(x$v, sort(x$pert), x$exact)),
              list(list(NA, sort(ids_e14), TRUE), list(NA, sort(ids_e14), FALSE)))
# (R1, m3) double sortie gardée : C11-9 (date d'effet de evenements de type incompatible, cause de
# forme : ligne (D11a, sinistres, NA) type_incompatible), puis en plus maintien_deces de GS1
# manquant (refus de valeur, pertinent pour SI1) : SI1 écarté sous le refus (date_survenance,
# manquant_obligatoire) et ligne de lecture grossière (type_incompatible) ; témoin sans refus
dbl_e14 <- function(f) {
  b <- f(mm34())
  r <- controler_base(b, A, s34(1000), cv34)
  list(co34(r, "D11a"), ne34(r, "D11a"))
}
forme_e14 <- function(b) { b$evenements$date_effet <- as.character(b$evenements$date_effet); b }
verifier_egal("#105, G2c, reprise (R1, m3) : evenements.date_effet de type incompatible : (D11a, sinistres, NA) type_incompatible ; et maintien_deces de GS1 manquant : en plus SI1 écarté (date_survenance, manquant_obligatoire) ; témoin : rien",
              list(dbl_e14(identity), dbl_e14(forme_e14), dbl_e14(function(b) { b <- forme_e14(b); b$garanties_souscrites$maintien_deces[1L] <- NA; b })),
              list(list(character(0), character(0)), list(character(0), "sinistres NA type_incompatible"),
                   list(character(0), c("sinistres NA type_incompatible", "sinistres date_survenance manquant_obligatoire"))))
# (R3) témoin construit de l'approximation E-13 (c) (base de D11c, début de AF2 refusé et fin en
# 1902, AF2 retirée ; AF1 finie le 2024-06-30 ; maintien TRUE ; sortie EV3 au 2024-04-01, rechute
# EV7 de date tirée parmi huit, sortie EV8 au 2024-09-01) : SI1 détecté pour les huit dates
# connues ; date de EV7 refusée (1850-01-01) : SI1 écarté, (D11a, sinistres, date_survenance) D02c
temoin_e14 <- function(date7) {
  b <- d11c_v105("1850-01-01", "1902-01-01")
  b$affiliations <- b$affiliations[b$affiliations$id_affiliation != "AF2", ]
  b$affiliations$date_fin[b$affiliations$id_affiliation == "AF1"] <- D("2024-06-30")
  b$garanties_souscrites$maintien_deces[b$garanties_souscrites$id_garantie_souscrite == "GS1"] <- TRUE
  e <- b$evenements
  e$date_effet[e$id_evenement == "EV3"] <- D("2024-04-01"); e$date_saisie[e$id_evenement == "EV3"] <- D("2024-04-03")
  r7 <- e[e$id_evenement == "EV3", ]; r7$id_evenement <- "EV7"; r7$type_evenement <- "rechute"; r7$motif <- NA
  r7$date_effet <- D(date7); r7$date_saisie <- D("2024-04-05")
  r8 <- e[e$id_evenement == "EV3", ]; r8$id_evenement <- "EV8"; r8$date_effet <- D("2024-09-01"); r8$date_saisie <- D("2024-09-03")
  b$evenements <- rbind(e, r7, r8)
  r <- controler_base(b, A)
  list(unique(ligne(r$controles, "D11a")$identifiants), ne34(r, "D11a"))
}
dates_e14 <- c("2024-05-01", "2024-08-01", "2024-10-01", "2025-03-01", "2024-03-20", "2024-12-01", "2024-06-30", "2024-06-29")
verifier_egal("#105, G2c, reprise (R3) : témoin de l'approximation E-13 (c) : SI1 détecté pour huit dates connues de la rechute EV7 ; date de EV7 refusée : SI1 écarté, (D11a, sinistres, date_survenance) D02c",
              list(lapply(dates_e14, temoin_e14), temoin_e14("1850-01-01")),
              list(rep(list(list("SI1", character(0))), 8L), list(character(0), "sinistres date_survenance D02c")))
# (m2) .issue_d11() : verdict inconnu sans cellule pertinente ni lecture grossière : erreur
# interne ; avec une cellule de lecture grossière retirée : faux, écarté
issue_e14 <- function(pert) tryCatch({
  x <- ns$.issue_d11(list(v = NA, pert = pert), 1L, 1L, list(), list(), new.env(), function(m) integer(0))
  list(x$v, x$ecarte)
}, error = function(e) "erreur interne")
verifier_egal("#105, G2c, reprise (m2) : .issue_d11() : inconnu sans cellule pertinente : erreur interne ; seule une cellule de lecture grossière : faux, écarté",
              list(issue_e14(character(0)), issue_e14("grossier\r0\r1")), list("erreur interne", list(FALSE, TRUE)))
# Q1 (a) d'`actuary` (#173, hors périmètre) : présence d'une ligne non déterminée lue par le cœur et
# par le sous-cas de D11a. DO1 non déterminé (C1, maintien TRUE, arrêt en cours) et DO2 retenu (C2,
# aucune affiliation) : DO1 présent, D11a faux ; absent, vrai ; attendu inconnu. AF1 non
# déterminée (partie de fin connue, finie avant le décès, arrêt survenu pendant elle, maintien
# TRUE, arrêt en cours) : présente, faux ; absente, vrai ; attendu inconnu
q1a_e14 <- function(af_nd) {
  dos <- data.frame(id_dossier = c("DO1", "DO2"), id_sinistre = "SI1", id_garantie_souscrite = c("G1", "G2"), stringsAsFactors = FALSE)
  if (af_nd) dos <- dos[1L, ]
  base <- list(sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                                      date_survenance = c(J[12], J[4]), stringsAsFactors = FALSE),
               dossiers = dos,
               garanties_souscrites = data.frame(id_garantie_souscrite = c("G1", "G2"), id_contrat = c("C1", "C2"), code_garantie = "deces",
                                                 college = "a", date_effet = J[1], date_fin = NA_real_, maintien_deces = c(TRUE, FALSE),
                                                 stringsAsFactors = FALSE),
               affiliations = data.frame(id_affiliation = "AF1", id_assure = "AS1", id_contrat = "C1", college = "a", date_debut = J[2],
                                         date_fin = J[8], stringsAsFactors = FALSE),
               evenements = data.frame(id_evenement = character(0), id_sinistre = character(0), type_evenement = character(0),
                                       date_effet = numeric(0), date_saisie = numeric(0), stringsAsFactors = FALSE))
  ctx <- if (af_nd) ctx_g2b(base, list(), list(affiliations = TRUE), list(affiliations = TRUE, sinistres = c(TRUE, TRUE)), arrete = A0) else
    ctx_g2b(base, list(), list(dossiers = c(TRUE, FALSE), evenements = logical(0)))
  as.vector(env_g2c$.verdict_d11(ctx, character(0), forcer = TRUE))[1L]
}
attendu_echec("#105, G2c, Q1 (a) : DO1 non déterminé (C1, maintien TRUE, arrêt en cours), DO2 retenu (C2 non couvert) : D11a de SI1 inconnu (aujourd'hui : vrai)",
              "#173", identical(q1a_e14(FALSE), NA))
attendu_echec("#105, G2c, Q1 (a) : AF1 non déterminée (partie de fin connue, fin avant le décès, arrêt pendant elle, maintien TRUE, arrêt en cours) : D11a de SI1 inconnu (aujourd'hui : vrai)",
              "#173", identical(q1a_e14(TRUE), NA))

section("donnees : #105, lot V, conversion G3b : D07a, D07b et D10f en logique de Kleene (M808 ; spécification `donnees`, erratum `1.9.7`, E-15 ; D-G3-1, D-G3-2, D-G3-5, D-G3-6)")
# --- C-G3-2 : oracles par énumération exhaustive (constat de simulation : graine locale 20261127
# sous le générateur de outils::avec_graine(), état global rétabli ; nombre de cas annoncé par
# règle). Contexte réduit de la section G2b (ctx_g2b(), accesseurs de env_g2b), plage des dates
# du 2025-01-01 au 2025-02-28, arrêté a = 2025-02-10, d07b_mois 1 (seuil de la référence :
# s = 2025-01-10). Cellules tirées (au plus quatre, au plus 4 000 mondes) parmi les valeurs
# refusées des colonnes de E-15 (b) lues par la règle et les présences des lignes non
# déterminées ; mondes : produit des domaines (types d'événement, natures, codes, liens, motifs,
# natures et types de prestation : domaine entier de la colonne, l'absence comprise pour une
# colonne facultative ; dates : bornes de la plage, a, s et chaque date connue du cas, avec la
# veille et le lendemain ; présence : vrai, faux ; version valable d'un membre : ses versions
# possibles, l'absence comprise), verdict du monde par une réécriture directe de la règle
# (statut de service : classe du dernier événement porteur présent d'effet au plus a, dans l'ordre
# date d'effet, ordre du type, date de saisie). Verdict de l'oracle : vrai (faux) si tous les
# mondes le sont, inconnu sinon ; cellule pertinente : deux mondes qui ne diffèrent que par elle
# donnent deux verdicts. Chemin forcé (`forcer`). Attendu : hors (c) (aucune cellule sur un
# événement du statut de service lu par la ligne), verdict et index_pertinent identiques (cellule
# de choix de version : versions non déterminées qu'elle départage) ; sous (c), aucun verdict
# déterminé contraire, cellules pertinentes de l'oracle comprises dans index_pertinent (une cellule
# d'un événement non déterminé est couverte par l'événement entier, « evenements », convention de
# E-13 (c)), tout verdict inconnu à pertinence non vide.
s_g3b <- as.numeric(D("2025-01-10"))
avec_graine_g3b <- function(expr) ns$avec_graine(20261127L, expr)
# domaines de l'oracle d'une cellule « table.colonne\rligne » (dates : points de rupture du cas)
dom_g3b <- function(tc, dates) {
  if (tc %in% c("sinistres.date_survenance", "evenements.date_effet", "prestations.date_reglement")) {
    p <- sort(unique(c(plage_g3b, a_g3b + -1:1, s_g3b + -1:1, dates + rep(-1:1, each = length(dates)))))
    return(p[p >= plage_g3b[1L] & p <= plage_g3b[2L]])
  }
  m <- strsplit(tc, ".", fixed = TRUE)[[1L]]
  ns$.domaine3(list(dico = d), m[1L], m[2L])
}
# classe du statut de service dans chaque monde : événements `evs` (ordre de saisie croissant),
# rattachés par l'unité (`porteurs`) ou par le sinistre (`sortie`, vrai : la sortie compte)
porteurs_dossier_g3b <- c(porteurs_rente_g3b, "cloture_dossier")
# tirage des cellules d'un cas : candidates `cand` (nom -> list(tc ou "table", ligne, nd)) ; au plus
# `max` cellules et 4 000 mondes ; rend inc, nd, doms
tirer_cel_g3b <- function(cand, base, max = 4L, dates = numeric(0)) {
  repeat {
    noms <- tirer_g2b(names(cand), max)
    inc <- list()
    nd <- lapply(base, function(x) rep(FALSE, nrow(x)))
    doms <- list()
    for (nm in noms) {
      z <- cand[[nm]]
      if (identical(z$type, "nd")) {
        nd[[z$t]][z$l] <- TRUE
        doms[[paste0(z$t, "\r", z$l)]] <- c(TRUE, FALSE)
      } else if (identical(z$type, "choix")) {
        doms[["choix"]] <- z$dom
        for (l in z$nd) nd[[z$t]][l] <- TRUE
      } else {
        inc[[z$tc]] <- c(inc[[z$tc]], z$l)
        doms[[paste0(z$tc, "\r", z$l)]] <- dom_g3b(z$tc, dates)
      }
    }
    if (prod(as.numeric(lengths(doms))) <= 4000) return(list(noms = noms, inc = inc, nd = nd, doms = doms))
  }
}
# chemin rapide contre chemin forcé sur chaque contexte des oracles (C-G3-4, reprise de l'audit de
# G3b, MAJEUR-1) : `f(forcer)` évalué des deux façons ; rend le verdict du chemin forcé et compte,
# ligne à ligne (toutes les lignes de la table), les écarts de verdict ou de cellules pertinentes ;
# une erreur du chemin rapide compte chaque ligne
rapide_g3b <- new.env()
rapide_g3b$contextes <- 0L
rapide_g3b$lignes <- 0L
rapide_g3b$ecarts <- 0L
rapide_force_g3b <- function(f) {
  rf <- f(TRUE)
  rr <- tryCatch(f(FALSE), error = function(e) NULL)
  n <- length(rf)
  # erreur du chemin rapide (garde : lecture brute indéterminée hors des lignes complexes) : chaque
  # ligne compte comme un écart
  diff <- if (is.null(rr)) rep(TRUE, n) else vapply(seq_len(n), function(l) !identical(list(as.vector(rf)[l], pert_ip(attr(rf, "index_pertinent"), l)),
                                                    list(as.vector(rr)[l], pert_ip(attr(rr, "index_pertinent"), l))), NA)
  rapide_g3b$contextes <- rapide_g3b$contextes + 1L
  rapide_g3b$lignes <- rapide_g3b$lignes + n
  rapide_g3b$ecarts <- rapide_g3b$ecarts + sum(diff)
  rf
}

# (a) D07a, dossiers : DO1 (SI1, G1) ; un à trois événements de DO1 (rattachés par le dossier et par
# SI1) ; SI2 et SI3 de AS1 (ou AS2), nature et survenance tirées
sim_d07a_dos_g3b <- function(nb) avec_graine_g3b(lapply(seq_len(nb), function(k) {
  ne <- sample(1:3, 1L)
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = "G1", code_garantie = sample(c("incapacite", "incapacite", "deces"), 1L),
                                                 stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G1", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = c("SI1", "SI2", "SI3"), id_assure = c("AS1", "AS1", sample(c("AS1", "AS2"), 1L)),
                                      nature_sinistre = c("arret_travail", sample(c("deces", "arret_travail"), 2L, TRUE)),
                                      date_survenance = c(plage_g3b[1L], sample(jours_g3b, 2L, TRUE)), stringsAsFactors = FALSE),
               evenements = evs_g3b(ne, id_sinistre = "SI1", id_dossier = "DO1", type = sample(types_service_g3b, ne, TRUE),
                                    date = sample(jours_g3b, ne, TRUE)))
  cand <- c(list(code = list(tc = "garanties_souscrites.code_garantie", l = 1L)),
            unlist(lapply(2:3, function(s) list(list(tc = "sinistres.nature_sinistre", l = s), list(tc = "sinistres.date_survenance", l = s),
                                                 list(type = "nd", t = "sinistres", l = s))), recursive = FALSE),
            cand_ev_g3b(seq_len(ne)))
  names(cand)[2:7] <- paste0("s", 1:6)
  x <- tirer_cel_g3b(cand, base, dates = c(base$evenements$date_effet, base$sinistres$date_survenance))
  ctx <- ctx_g2b(base, x$inc, x$nd, arrete = a_g3b)
  r <- rapide_force_g3b(function(forcer) env_g3b$.verdict_d07a(ctx, "dossiers", character(0), forcer = forcer))
  oracle <- enum_g2b(x$doms, function(g) {
    W <- monde_g3b(g, base, x$nd)
    cl <- classe_monde_g3b(W, seq_len(ne), porteurs_dossier_g3b, rep(TRUE, ne), a_g3b)
    dec <- Reduce(`|`, lapply(1:3, function(s) W$P("sinistres", s) & base$sinistres$id_assure[s] == "AS1" &
                                W$V("sinistres", "nature_sinistre", s) %in% "deces" & W$V("sinistres", "date_survenance", s) <= a_g3b))
    W$V("garanties_souscrites", "code_garantie", 1L) %in% "incapacite" & cl %in% c("service", "suspension") & dec
  })
  cmp_g3b(r, 1L, oracle, any(grepl("^(type_evenement|date_effet|nde)", x$noms)))
}))

# (b) D07a, rentes : RE1 (DO2, membre ME1) et RE2 (DO2, ME1) ; DO2 (SI1, G2 : rente_education,
# rente_conjoint ou invalidite) ; DO5 (sinistre tiré SI1 ou SI9, G5 double_effet) ; SI1 (AS1) et
# SI2 (AS2, assuré du membre), nature et survenance tirées ; ME1 : une version retenue, ou une ou
# deux versions non déterminées (cellule de choix : ces versions et l'absence), lien et sinistre
# rattaché tirés ; événements : un ou deux du service de RE1, un second_deces de DO5, un
# fin_service deces_beneficiaire de RE2. Sous (c) : cellule sur un événement de RE1.
sim_d07a_ren_g3b <- function(nb) avec_graine_g3b(lapply(seq_len(nb), function(k) {
  ns1 <- sample(1:2, 1L)
  nv <- sample(c("retenue", "nd1", "nd2"), 1L)
  nf <- if (nv == "nd2") 2L else 1L
  ev <- rbind(evs_g3b(ns1, id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1", type = sample(types_service_g3b[1:5], ns1, TRUE),
                      date = sample(jours_g3b, ns1, TRUE)),
              evs_g3b(2L, id_sinistre = c("SI9", "SI1"), id_dossier = c("DO5", "DO2"), id_rente = c(NA, "RE2"),
                      type = c("second_deces", "fin_service"), date = sample(jours_g3b, 2L, TRUE), motif = c(NA, "deces_beneficiaire")))
  ev$id_evenement <- sprintf("E%02d", seq_len(nrow(ev)))
  ev$date_saisie <- plage_g3b[2L] + seq_len(nrow(ev))
  s5 <- sample(c("SI1", "SI9"), 1L)
  ev$id_sinistre[ns1 + 1L] <- s5
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = c("G2", "G5"),
                                                 code_garantie = c(sample(c("rente_education", "rente_conjoint", "invalidite"), 1L), "double_effet"),
                                                 stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = c("DO2", "DO5"), id_sinistre = c("SI1", s5), id_garantie_souscrite = c("G2", "G5"),
                                     stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = c("SI1", "SI2", "SI9"), id_assure = c("AS1", "AS2", "AS9"),
                                      nature_sinistre = c(sample(c("deces", "arret_travail"), 2L, TRUE), "deces"),
                                      date_survenance = c(sample(jours_g3b, 2L, TRUE), plage_g3b[1L]), stringsAsFactors = FALSE),
               famille = data.frame(id_membre = rep("ME1", nf), id_assure_membre = "AS2", id_sinistre = sample(c("SI1", "SI9"), nf, TRUE),
                                    lien = sample(c("conjoint", "concubin", "enfant"), nf, TRUE), stringsAsFactors = FALSE),
               rentes = data.frame(id_rente = c("RE1", "RE2"), id_dossier = "DO2", id_membre = "ME1", stringsAsFactors = FALSE),
               evenements = ev)
  ne <- nrow(ev)
  cand <- c(list(c2 = list(tc = "garanties_souscrites.code_garantie", l = 1L), c5 = list(tc = "garanties_souscrites.code_garantie", l = 2L)),
            stats::setNames(unlist(lapply(1:2, function(s) list(list(tc = "sinistres.nature_sinistre", l = s),
                                                                 list(tc = "sinistres.date_survenance", l = s))), recursive = FALSE),
                            paste0("s", 1:4)),
            list(nd2 = list(type = "nd", t = "sinistres", l = 2L), lien = list(tc = "famille.lien", l = 1L)),
            cand_ev_g3b(seq_len(ns1)), cand_ev_g3b(ns1 + 1L), cand_ev_g3b(ns1 + 2L, c("type_evenement", "motif", "date_effet")))
  if (nv == "retenue") cand$nd2 <- cand$nd2 else cand <- cand[setdiff(names(cand), "lien")]
  x <- tirer_cel_g3b(cand, base, 3L, dates = c(ev$date_effet, base$sinistres$date_survenance))
  versions <- if (nv == "retenue") 1L else c(seq_len(nf), NA)
  if (nv != "retenue") {
    x$nd$famille <- rep(TRUE, nf)
    x$doms[["choix"]] <- seq_along(versions)
    if (prod(as.numeric(lengths(x$doms))) > 4000) x$doms <- x$doms[!grepl("^sinistres", names(x$doms))]
    for (nm in setdiff(names(x$inc), character(0))) NULL
  }
  inc <- x$inc
  nd <- x$nd
  # cohérence : cellules gardées seulement
  garde <- names(x$doms)
  inc <- lapply(stats::setNames(names(inc), names(inc)), function(tc) inc[[tc]][paste0(tc, "\r", inc[[tc]]) %in% garde])
  inc <- inc[lengths(inc) > 0L]
  for (t in setdiff(names(nd), "famille")) nd[[t]] <- nd[[t]] & paste0(t, "\r", seq_along(nd[[t]])) %in% garde
  ctx <- ctx_g2b(base, inc, nd, arrete = a_g3b)
  r <- rapide_force_g3b(function(forcer) env_g3b$.verdict_d07a(ctx, "rentes", character(0), forcer = forcer))
  conj <- c("conjoint", "partenaire_pacs", "concubin")
  oracle <- enum_g2b(x$doms, function(g) {
    W <- monde_g3b(g, base, nd)
    code <- function(gs) W$V("garanties_souscrites", "code_garantie", match(gs, base$garanties_souscrites$id_garantie_souscrite))
    code2 <- code("G2")
    deces <- function(as) Reduce(`|`, lapply(1:3, function(s) W$P("sinistres", s) & base$sinistres$id_assure[s] %in% as &
                                               W$V("sinistres", "nature_sinistre", s) %in% "deces" & W$V("sinistres", "date_survenance", s) <= a_g3b))
    sd <- function(S) Reduce(`|`, lapply(seq_len(ne), function(e) {
      dos <- match(ev$id_dossier[e], base$dossiers$id_dossier)
      W$P("evenements", e) & W$V("evenements", "type_evenement", e) %in% "second_deces" & W$V("evenements", "date_effet", e) <= a_g3b &
        code(base$dossiers$id_garantie_souscrite[dos]) %in% "double_effet" & base$dossiers$id_sinistre[dos] %in% S
    }))
    cl <- classe_monde_g3b(W, seq_len(ns1), porteurs_rente_g3b, rep(FALSE, ns1), a_g3b)
    ch <- if (nv == "retenue") rep(1L, W$n) else val_g2b(g, "choix", 1L)
    d_m <- rep(FALSE, W$n)
    for (z in seq_along(versions)) {
      j <- versions[z]
      if (is.na(j)) next
      lien <- W$V("famille", "lien", j)
      at <- deces(base$famille$id_assure_membre[j]) |
        (sd(base$famille$id_sinistre[j]) & lien %in% conj & !(code2 %in% "rente_conjoint" & base$famille$id_sinistre[j] == "SI1"))
      d_m <- d_m | (ch == z & at)
    }
    fs <- ns1 + 2L
    d_iii <- W$P("evenements", fs) & W$V("evenements", "type_evenement", fs) %in% "fin_service" &
      W$V("evenements", "motif", fs) %in% "deces_beneficiaire" & W$V("evenements", "date_effet", fs) <= a_g3b
    cl %in% c("service", "suspension") & ((code2 %in% "invalidite" & deces("AS1")) | (!(code2 %in% "invalidite") & d_m) | d_iii)
  })
  carte <- function(id) if (id == "choix") paste0("famille\r", seq_len(nf)) else id
  cmp_g3b(r, 1L, oracle, any(grepl(paste0("^evenements[.a-z_]*\r(", paste(seq_len(ns1), collapse = "|"), ")$"), names(x$doms))), carte)
}))

# (c) D07b : unité RE1 (rentes) ou DO3 (dossiers, G3 incapacite ou deces) ; un à deux événements de
# service (ouverture_service le plus souvent), un à trois paiements (nature et type tirés) ; d07b_mois
# 1. Sous (c) : cellule sur un événement de l'unité.
sim_d07b_g3b <- function(nb) avec_graine_g3b(lapply(seq_len(nb), function(k) {
  rentes <- runif(1L) < 0.5
  ns1 <- sample(1:2, 1L)
  np <- sample(1:3, 1L)
  ev <- evs_g3b(ns1, id_sinistre = "SI1", id_dossier = if (rentes) "DO2" else "DO3", id_rente = if (rentes) "RE1" else NA,
                type = sample(c("ouverture_service", "ouverture_service", "suspension", "fin_service", "reprise_service"), ns1, TRUE),
                date = sample(jours_g3b, ns1, TRUE))
  pr <- data.frame(id_prestation = sprintf("P%d", seq_len(np)), id_rente = if (rentes) "RE1" else NA_character_,
                   id_dossier = if (rentes) "DO2" else "DO3", nature_mouvement = sample(c("paiement", "paiement", "regularisation"), np, TRUE),
                   type_prestation = if (rentes) "arrerage" else sample(c("indemnite_journaliere", "arrerage"), np, TRUE, prob = c(3, 1)),
                   date_reglement = sample(jours_g3b, np, TRUE), stringsAsFactors = FALSE)
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = "G3", code_garantie = if (rentes) "rente_education" else
                                                   sample(c("incapacite", "incapacite", "deces"), 1L), stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = if (rentes) "DO2" else "DO3", id_sinistre = "SI1", id_garantie_souscrite = "G3",
                                     stringsAsFactors = FALSE),
               rentes = data.frame(id_rente = if (rentes) "RE1" else character(0), id_dossier = if (rentes) "DO2" else character(0),
                                   id_membre = if (rentes) "ME1" else character(0), stringsAsFactors = FALSE),
               evenements = ev, prestations = pr)
  cand <- c(if (!rentes) list(code = list(tc = "garanties_souscrites.code_garantie", l = 1L)), cand_ev_g3b(seq_len(ns1)),
            unlist(lapply(seq_len(np), function(q) stats::setNames(c(list(list(type = "nd", t = "prestations", l = q),
                                                                           list(tc = "prestations.nature_mouvement", l = q),
                                                                           list(tc = "prestations.date_reglement", l = q)),
                                                                      if (!rentes) list(list(tc = "prestations.type_prestation", l = q))),
                                                                    paste0(c("ndp", "nm", "dr", if (!rentes) "tp"), q))), recursive = FALSE))
  x <- tirer_cel_g3b(cand, base, 4L, dates = c(ev$date_effet, pr$date_reglement))
  ctx <- ctx_g2b(base, x$inc, x$nd, arrete = a_g3b)
  t <- if (rentes) "rentes" else "dossiers"
  r <- rapide_force_g3b(function(forcer) env_g3b$.verdict_d07b(ctx, t, 1L, character(0), forcer = forcer))
  oracle <- enum_g2b(x$doms, function(g) {
    W <- monde_g3b(g, base, x$nd)
    cl <- classe_monde_g3b(W, seq_len(ns1), if (rentes) porteurs_rente_g3b else porteurs_dossier_g3b, rep(!rentes, ns1), a_g3b)
    detecte <- function(dd) !is.na(dd) & as.numeric(ns$ajouter_mois(ifelse(is.na(dd), 0, dd), 1L)) < a_g3b
    maxp <- rep(-Inf, W$n)
    for (q in seq_len(np)) {
      dr <- W$V("prestations", "date_reglement", q)
      ok <- W$P("prestations", q) & W$V("prestations", "nature_mouvement", q) %in% "paiement" &
        (rentes | !(W$V("prestations", "type_prestation", q) %in% "arrerage")) & dr <= a_g3b
      maxp[ok] <- pmax(maxp[ok], dr[ok])
    }
    mino <- rep(Inf, W$n)
    for (q in seq_len(ns1)) {
      de <- as.numeric(W$V("evenements", "date_effet", q))
      ok <- W$P("evenements", q) & W$V("evenements", "type_evenement", q) %in% "ouverture_service" & de <= a_g3b
      mino[ok] <- pmin(mino[ok], de[ok])
    }
    ref <- ifelse(is.finite(maxp), maxp, ifelse(is.finite(mino), mino, NA))
    unite <- rentes | W$V("garanties_souscrites", "code_garantie", 1L) %in% "incapacite"
    unite & cl == "service" & detecte(ref)
  })
  cmp_g3b(r, 1L, oracle, any(grepl("^(type_evenement|date_effet|nde)", x$noms)))
}))

# (d) D10f : DO5 (SI1, G6 double_effet), DO6 (sinistre tiré SI1 ou SI3, G7 rente_conjoint), DO7 (SI1,
# G6), RE3 (DO6) ; événements : E01 second_deces de DO5, E02 fin_service deces_beneficiaire de RE3,
# un événement de service de RE3, E04 second_deces de DO7 ; verdict de E01 et de E02. Sous (c) :
# cellule sur un événement de RE3.
sim_d10f_g3b <- function(nb) avec_graine_g3b(lapply(seq_len(nb), function(k) {
  s6 <- sample(c("SI1", "SI1", "SI3"), 1L)
  ev <- evs_g3b(4L, id_sinistre = c("SI1", s6, s6, "SI1"), id_dossier = c("DO5", "DO6", "DO6", "DO7"), id_rente = c(NA, "RE3", "RE3", NA),
                type = c("second_deces", "fin_service", sample(c("ouverture_service", "suspension", "fin_service"), 1L), "second_deces"),
                date = sample(jours_g3b, 4L, TRUE), motif = c(NA, "deces_beneficiaire", NA, NA))
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = c("G6", "G7"), code_garantie = c("double_effet", "rente_conjoint"),
                                                 stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = c("DO5", "DO6", "DO7"), id_sinistre = c("SI1", s6, "SI1"), id_garantie_souscrite = c("G6", "G7", "G6"),
                                     stringsAsFactors = FALSE),
               rentes = data.frame(id_rente = "RE3", id_dossier = "DO6", id_membre = "ME2", stringsAsFactors = FALSE),
               evenements = ev)
  cand <- c(list(c6 = list(tc = "garanties_souscrites.code_garantie", l = 1L), c7 = list(tc = "garanties_souscrites.code_garantie", l = 2L),
                 ndr = list(type = "nd", t = "rentes", l = 1L), ndd5 = list(type = "nd", t = "dossiers", l = 1L),
                 ndd7 = list(type = "nd", t = "dossiers", l = 3L)),
            cand_ev_g3b(1L, nd = FALSE), cand_ev_g3b(2L, c("type_evenement", "motif", "date_effet"), nd = FALSE), cand_ev_g3b(3:4))
  x <- tirer_cel_g3b(cand, base, 3L, dates = ev$date_effet)
  ctx <- ctx_g2b(base, x$inc, x$nd, arrete = a_g3b)
  r <- rapide_force_g3b(function(forcer) env_g3b$.verdict_d10f(ctx, character(0), forcer = forcer))
  verdicts <- lapply(1:2, function(l) enum_g2b(x$doms, function(g) {
    W <- monde_g3b(g, base, x$nd)
    code_d <- function(q) W$V("garanties_souscrites", "code_garantie", match(base$dossiers$id_garantie_souscrite[q], c("G6", "G7")))
    dos_e <- function(e) match(ev$id_dossier[e], base$dossiers$id_dossier)
    ty <- W$V("evenements", "type_evenement", l)
    da <- W$V("evenements", "date_effet", l)
    ne_r <- classe_monde_g3b(W, 2:3, porteurs_rente_g3b, c(FALSE, FALSE), a_g3b) %in% c("service", "suspension")
    sin_e <- base$dossiers$id_sinistre[dos_e(l)]
    s1 <- ty %in% "second_deces" & da <= a_g3b & code_d(dos_e(l)) %in% "double_effet" &
      (W$P("rentes", 1L) & s6 == sin_e & code_d(2L) %in% "rente_conjoint" & ne_r)
    s2 <- if (is.na(ev$id_rente[l])) rep(FALSE, W$n) else {
      de <- Reduce(`|`, lapply(1:3, function(q) W$P("dossiers", q) & base$dossiers$id_sinistre[q] == s6 & code_d(q) %in% "double_effet"))
      sd <- Reduce(`|`, lapply(1:4, function(e) W$P("evenements", e) & W$V("evenements", "type_evenement", e) %in% "second_deces" &
                                  code_d(dos_e(e)) %in% "double_effet" & base$dossiers$id_sinistre[dos_e(e)] == s6 &
                                  W$V("evenements", "date_effet", e) <= a_g3b))
      ty %in% "fin_service" & W$V("evenements", "motif", l) %in% "deces_beneficiaire" & da <= a_g3b & code_d(2L) %in% "rente_conjoint" & de & !sd
    }
    s1 | s2
  }))
  service <- any(grepl("^evenements[.a-z_]*\r(2|3)$", names(x$doms)))
  rbind(cmp_g3b(r, 1L, verdicts[[1L]], service), cmp_g3b(r, 2L, verdicts[[2L]], service))
}))
# événement ajouté à une base (EV11 : identifiant libre dans toutes les bases de la section)
x_d07a_dos_g3b <- sim_d07a_dos_g3b(400L)
x_d07a_ren_g3b <- sim_d07a_ren_g3b(400L)
x_d07b_g3b <- sim_d07b_g3b(400L)
x_d10f_g3b <- sim_d10f_g3b(300L)
cat("  G3b, C-G3-2 : (cas, hors (c), égaux, sous (c), contraires, sur-ensemble, inconnus à pertinence vide, inconnus) : D07a dossiers",
    bilan_g3b(x_d07a_dos_g3b), "; D07a rentes", bilan_g3b(x_d07a_ren_g3b), "; D07b", bilan_g3b(x_d07b_g3b), "; D10f", bilan_g3b(x_d10f_g3b), "\n")
verifier_egal("#105, G3b, C-G3-2 : oracles par énumération (graine 20261127), chemin forcé : D07a dossiers 400 cas, D07a rentes 400 cas, D07b 400 cas (rentes et dossiers), D10f 300 cas (deux événements) : hors (c), verdict et index_pertinent identiques ; sous (c), aucun verdict contraire, pertinence sur-ensemble ; aucun verdict inconnu à pertinence vide",
              lapply(list(x_d07a_dos_g3b, x_d07a_ren_g3b, x_d07b_g3b, x_d10f_g3b), function(x) {
                b <- bilan_g3b(x)
                c(b[["egaux"]] == b[["hors_c"]], b[["contraires"]] == 0, b[["sur_ensemble"]] == b[["sous_c"]], b[["vides"]] == 0,
                  b[["hors_c"]] > 0, b[["sous_c"]] > 0, b[["inconnus"]] > 0)
              }),
              rep(list(rep(TRUE, 7L)), 4L))

# --- C-G3-3 : feuille du dernier événement (.dernier_feuille3()), statut de service (E-15 (c)) :
# évaluée événement par événement (champ `lin`) contre l'énumération de ses cellules (`lineaire`
# faux), 200 arbres tirés (graine 20261127) : RE1, zéro à deux événements retenus connus et zéro à
# six facultatifs (type, date d'effet ou les deux refusés, ou non déterminé ; types tirés parmi les
# porteurs, rechute comprise) ; classes non éteinte ou service ; la feuille seule, sa négation, ou
# avec une feuille de présence (et, ou) : verdict et cellules pertinentes identiques. Décompte
# linéaire : 20 facultatifs de type refusé après une ouverture retenue : grille propre de 61 (une
# issue par classe possible de chaque facultatif et le verdict de base ; l'énumération en compterait
# 4^20), inconnu, 20 cellules pertinentes. La feuille de l'arrêt en cours reste celle de C-E14-5
# (même implémentation, test inchangé).
sim_feuille_g3b <- function(nb) avec_graine_g3b(vapply(seq_len(nb), function(k) {
  nf <- sample(0:6, 1L)
  ne <- nf + sample(0:2, 1L)
  ev <- evs_g3b(ne, id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1",
                type = sample(c("ouverture_service", "suspension", "fin_service", "reprise_service", "rechute"), ne, TRUE),
                date = sample(jours_g3b, ne, TRUE))
  base <- list(rentes = data.frame(id_rente = "RE1", id_dossier = "DO2", stringsAsFactors = FALSE), evenements = ev,
               sinistres = data.frame(id_sinistre = "SI9", stringsAsFactors = FALSE))
  inc <- list()
  nd <- list(evenements = rep(FALSE, ne), sinistres = runif(1L) < 0.5)
  for (e in sample.int(ne, nf)) {
    z <- sample(c("type", "date", "les_deux", "nd"), 1L)
    if (z %in% c("type", "les_deux")) inc[["evenements.type_evenement"]] <- c(inc[["evenements.type_evenement"]], e)
    if (z %in% c("date", "les_deux")) inc[["evenements.date_effet"]] <- c(inc[["evenements.date_effet"]], e)
    if (z == "nd") nd$evenements[e] <- TRUE
  }
  ctx <- ctx_g2b(base, inc, nd, arrete = a_g3b)
  sk <- env_g3b$.service_k3(ctx, "rentes")
  fe <- env_g3b$.feuille_service3(ctx, sk, 1L, if (runif(1L) < 0.5) ns$.NON_ETEINT else "service", new.env())
  pres <- ns$.feuille3("sinistres\r1", function(sigs) list("sinistres\r1" = c(TRUE, FALSE)), function(a, n) a[["sinistres\r1"]])
  arbre <- switch(sample(1:4, 1L), fe, ns$.noeud3("non", list(fe)), ns$.noeud3("et", list(fe, pres)), ns$.noeud3("ou", list(fe, pres)))
  x1 <- ns$.arbre3(arbre, ns$.ORDRE_G3B)
  x0 <- ns$.arbre3(arbre, ns$.ORDRE_G3B, lineaire = FALSE)
  identical(list(x1$v, sort(x1$pert)), list(x0$v, sort(x0$pert)))
}, NA))
ctx20_g3b <- ctx_g2b(list(rentes = data.frame(id_rente = "RE1", stringsAsFactors = FALSE),
                          evenements = evs_g3b(21L, id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1", type = "ouverture_service",
                                               date = c(jours_g3b[1L], rep(jours_g3b[3L], 20L)))),
                     list("evenements.type_evenement" = 2:21), arrete = a_g3b)
x20_g3b <- ns$.arbre3(env_g3b$.feuille_service3(ctx20_g3b, env_g3b$.service_k3(ctx20_g3b, "rentes"), 1L, ns$.NON_ETEINT, new.env()))
verifier_egal("#105, G3b, C-G3-3 : feuille du statut de service événement par événement contre l'énumération, 200 arbres (0 à 6 facultatifs) : identiques ; 20 facultatifs de type refusé : grille propre 61 (linéaire), W = 21 × 61, inconnu, 20 cellules pertinentes",
              list(sum(sim_feuille_g3b(200L)), x20_g3b$grilles, x20_g3b$w, x20_g3b$v, length(x20_g3b$pert)),
              list(200L, 61, 21 * 61, NA, 20L))
# témoin de la perte connue (E-15 (c)) : la seule ouverture_service de RE1 (EV5), retenue, de date
# d'effet refusée (1850-01-01, D02c), à l'arrêté égal à l'extraction : base « non ouvert »,
# l'ouverture facultative ; statut inconnu (sa date, certainement antérieure à l'arrêté, n'est pas
# lue) : RE1 écartée par D07a (base du décès de l'assuré du membre) et par D07b, cause D02c ; feuille
# inconnue, EV5 seule pertinente (date d'effet)
ev5_g3b <- function(b) within(b, evenements$date_effet[5L] <- D("1850-01-01"))
temoin_g3b <- local({
  ctx <- vue_g3b(ev5_g3b(membre34))$ctx
  x <- ns$.arbre3(ns$.feuille_service3(ctx, ns$.service_k3(ctx, "rentes"), 1L, ns$.NON_ETEINT, new.env()))
  list(x$v, gsub("\r", ":", x$pert), ne34(controler_base(ev5_g3b(membre34), A, s34(1000), cv34), "D07a"),
       ne34(controler_base(ev5_g3b(base_ref), A, s34(6), cv34), "D07b"))
})
verifier_egal("#105, G3b, C-G3-3, témoin : seule ouverture_service de RE1, retenue, de date refusée, A = extraction : statut inconnu (EV5 pertinente, date d'effet) ; RE1 écartée par D07a et par D07b, cause D02c",
              temoin_g3b, list(NA, "evenements.date_effet:5:sv", "rentes NA D02c", "rentes NA D02c"))

# --- C-G3-4 : chemin rapide contre chemin forcé (copie de l'espace de noms où .verdict_d07a(),
# .verdict_d07b() et .verdict_d10f() ont `forcer` vrai : toute ligne de la population par
# .arbre3()) : bilans identiques (controles, controles_non_executes, declarations_requises) sur 48
# bases tirées (graine 20261127) : base de référence, membre34, inc34, inv34, iii34, de34 (rente sur
# DO2 et sur DO6), fs34, pr_nd34, chacune avec zéro à deux valeurs refusées tirées parmi les colonnes
# de E-15 (b) lues par G3b et, une fois sur trois, une date de saisie absente (ligne non déterminée à
# A0) ; arrêté A ou A0, d07b_mois 6. Témoin de diversité : chaque clé (D07a rentes, D07a dossiers,
# D07b rentes, D07b dossiers, D10f) a une ligne détectée ou écartée sur au moins une base ; garde :
# hors des lignes complexes, une lecture brute indéterminée est une erreur interne (copie où le
# statut de service ne déclare aucune unité complexe, fin_service non déterminé du dossier incapacite
# DO3 en service à A0, assuré décédé : D07a ; la règle exacte l'écarte, declaration_absente)
env_force_g3b <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_force_g3b
  assign(nom, g0, envir = env_force_g3b)
}
for (f in c(".verdict_d07a", ".verdict_d07b", ".verdict_d10f")) {
  g0 <- get(f, envir = env_force_g3b); formals(g0)$forcer <- TRUE; assign(f, g0, envir = env_force_g3b)
}
inj_g3b <- list(c("evenements", "type_evenement", "zzz"), c("evenements", "date_effet", "1850-01-01"), c("evenements", "motif", "zzz"),
                c("sinistres", "nature_sinistre", "zzz"), c("sinistres", "date_survenance", "1850-01-01"),
                c("garanties_souscrites", "code_garantie", "zzz"), c("famille", "lien", "zzz"), c("prestations", "date_reglement", "1850-01-01"),
                c("prestations", "nature_mouvement", "zzz"), c("prestations", "type_prestation", "zzz"))
saisies_g3b <- list(c("evenements", "date_saisie"), c("sinistres", "date_saisie"), c("prestations", "date_saisie"), c("rentes", "date_saisie"),
                    c("dossiers", "date_ouverture"))
bases_g3b <- list(base_ref, membre34, inc34, inv34, iii34, de34("DO2"), de34("DO6"), fs34(sans_sd34(de34("DO6"))), pr_nd34)
tires_g3b <- avec_graine_g3b(lapply(seq_len(48L), function(k) {
  b <- bases_g3b[[sample.int(length(bases_g3b), 1L)]]
  for (q in seq_len(sample(0:2, 1L))) {
    z <- inj_g3b[[sample.int(length(inj_g3b), 1L)]]
    x <- b[[z[1L]]][[z[2L]]]; i <- sample.int(length(x), 1L)
    b[[z[1L]]][[z[2L]]][i] <- if (inherits(x, "Date")) D(z[3L]) else z[3L]
  }
  if (runif(1L) < 1 / 3) {
    z <- saisies_g3b[[sample.int(length(saisies_g3b), 1L)]]
    b[[z[1L]]][[z[2L]]][sample.int(nrow(b[[z[1L]]]), 1L)] <- D(NA)
  }
  list(b = b, arrete = if (runif(1L) < 0.4) A0 else A)
}))
bilan_force_g3b <- function(f, x) {
  r <- tryCatch(f(x$b, x$arrete, s34(6), cv34), error = function(e) conditionMessage(e))
  if (is.character(r)) r else list(r$controles, r$controles_non_executes, r$declarations_requises)
}
rapides_g3b <- lapply(tires_g3b, function(x) bilan_force_g3b(ns$controler_base, x))
forces_g3b <- lapply(tires_g3b, function(x) bilan_force_g3b(env_force_g3b$controler_base, x))
touchees_g3b <- vapply(c("D07a rentes", "D07a dossiers", "D07b rentes", "D07b dossiers", "D10f evenements"), function(k) {
  m <- strsplit(k, " ")[[1L]]
  sum(vapply(forces_g3b, function(r) is.list(r) && (any(r[[1L]]$code == m[1L] & r[[1L]]$table == m[2L]) ||
                                                     any(r[[2L]]$code == m[1L] & r[[2L]]$table == m[2L] & r[[2L]]$cause != "declaration_absente")), NA))
}, 0L)
garde_g3b <- local({
  env <- new.env(parent = ns)
  for (nom in ls(ns, all.names = TRUE)) {
    g0 <- get(nom, envir = ns)
    if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env
    assign(nom, g0, envir = env)
  }
  sk0 <- env$.service_k3
  env$.service_k3 <- function(ctx, table) { x <- sk0(ctx, table); x$complexe[] <- FALSE; x }
  b <- ev_g3b(inc34, "fin_service", "2025-03-01", rente = NA, dossier = "DO3", sinistre = "SI2", motif = "autre", saisie = NA)
  garde <- function(f) tryCatch({ f(b, A0, s34(1000), cv34); "aucune" },
                                error = function(e) if (grepl("D07a : lecture brute ind", conditionMessage(e))) "erreur interne" else conditionMessage(e))
  c(garde(env$controler_base), garde(controler_base), ne34(controler_base(b, A0, s34(1000), cv34), "D07a"))
})
cat("  G3b, C-G3-4 : bases où chaque clé a une ligne détectée ou écartée :", paste(names(touchees_g3b), touchees_g3b, collapse = ", "), "\n")
verifier_egal("#105, G3b, C-G3-4 : chemin rapide et chemin forcé, 48 bases tirées (graine 20261127) : bilans identiques, aucune erreur ; chaque clé de G3b touchée ; garde : statut de service déclaré simple sous un événement non déterminé : erreur interne",
              list(identical(rapides_g3b, forces_g3b), sum(vapply(rapides_g3b, is.character, NA)), all(touchees_g3b > 0L), garde_g3b),
              list(TRUE, 0L, TRUE, c("erreur interne", "aucune", "dossiers NA declaration_absente")))
# (reprise de l'audit de G3b, MAJEUR-1) chemin rapide contre chemin forcé, ligne à ligne (verdict et
# cellules pertinentes), sur chaque contexte des oracles de C-G3-2 (1 500 contextes, même graine) :
# un critère de complexité affaibli (lecture brute déterminée mais fausse, hors des lignes complexes)
# y donne des écarts (mesure de l'audit : mutants m4, m8, m10 de scratchpad/audit19)
cat("  G3b, C-G3-4 : chemin rapide contre chemin forcé sur les contextes de C-G3-2 :", rapide_g3b$contextes, "contextes,",
    rapide_g3b$lignes, "lignes,", rapide_g3b$ecarts, "écarts\n")
verifier_egal("#105, G3b, C-G3-4 (reprise, MAJEUR-1) : chemin rapide et chemin forcé sur les 1 500 contextes des oracles de C-G3-2 : verdict et cellules pertinentes identiques ligne à ligne",
              list(rapide_g3b$contextes, rapide_g3b$ecarts), list(1500L, 0L))

# --- C-G3-5 : invariance à l'ordre des lignes, en mode exact et au budget faible (40, copie de
# l'espace de noms env_e14) : bases à refus de chaque règle de G3b (type d'un événement de RE1, date
# d'un paiement, nature du décès de l'assuré du membre, code de la garantie du dossier de la rente de
# conjoint, motif du fin_service, événement non déterminé à A0) ; bilan identique après inversion des
# lignes et après une permutation tirée (graine 131), à A0 et à A
bases_ordre_g3b <- list(ev_g3b(membre34, "xyz", "2026-01-01"),
                        within(pr_nd34, prestations$date_reglement[3L] <- D("1850-01-01")),
                        within(membre34, sinistres$nature_sinistre[3L] <- "xyz"),
                        within(fs34(sans_sd34(de34("DO6"))), { garanties_souscrites$code_garantie[6L] <- "xyz"; evenements$motif[8L] <- "xyz" }),
                        ev_g3b(de34("DO6"), "fin_service", "2025-03-01", rente = "RE3", dossier = "DO6", motif = "deces_beneficiaire", saisie = NA))
ordre_g3b <- function(f) lapply(bases_ordre_g3b, function(b) vapply(list(A0, A), function(a) {
  g <- function(x) f(x, a, s34(6), cv34)
  r <- g(b)
  identical(g(inverser_lignes(b)), r) && identical(g(melanger_lignes(b, 131L)), r)
}, NA))
ordre_exact_g3b <- ordre_g3b(controler_base)
ordre_faible_g3b <- avec_budget_e14(40, list(ordre_g3b(env_e14$controler_base), etat_e14()), env = env_e14)
verifier_egal("#105, G3b, C-G3-5 : cinq bases à refus de G3b : bilan identique après inversion et après une permutation tirée (graine 131), à A0 et à A, en mode exact et au budget 40 (des arbres approchés)",
              list(ordre_exact_g3b, ordre_faible_g3b[[1L]], ordre_faible_g3b[[2L]][["approche"]] > 0L),
              list(rep(list(c(TRUE, TRUE)), 5L), rep(list(c(TRUE, TRUE)), 5L), TRUE))
cat("  G3b, C-G3-5 : arbres approchés / évalués au budget 40 :", paste(ordre_faible_g3b[[2L]], collapse = " / "), "\n")

# --- C-G3-6 : invariance à la valeur brute, valeurs discriminantes : refus injecté dans
# ctx$refus_valeur (hors_domaine) sur une cellule lue par G3b, puis deux valeurs brutes, posées dans la
# base du contexte (vue inchangée), dont la lecture brute donne deux verdicts différents, à A
# (l'invariance du bilan sous deux valeurs refusées de même motif est le test (14) de G1, piloté par le
# registre, qui couvre les colonnes de G3b) : verdict et index_pertinent du noyau de Kleene
# identiques ; la lecture brute (.verdict_d07a_brut(), .verdict_d07b_brut(), .verdict_d10f_brut(),
# règle du mode bloquee) les distingue (mutant « valeur lue brute » détecté). Cas : type d'un
# événement de RE1 (fin_service, ouverture_service) et sa date d'effet (avant, après l'arrêté) ;
# nature du décès de l'assuré du membre (deces, arret_travail) ; lien du conjoint ME2 rattaché au
# sinistre du second_deces (conjoint, enfant) ; code de la garantie du dossier incapacite DO3
# (incapacite, deces) ; motif du fin_service de l'autre rente du membre (deces_beneficiaire, autre) ;
# date du dernier paiement de RE1 (2025-04-01, 2026-12-01 ; d07b_mois 6) ; type du paiement de DO3
# (indemnite_journaliere, arrerage ; d07b_mois 30) ; type du second_deces EV9 (second_deces, rechute)
# et code de la garantie de la rente de conjoint (rente_conjoint, rente_education) pour D10f
noyaux_g3b <- list(
  d07a_r = function(ctx) list(ns$.verdict_d07a(ctx, "rentes", character(0)), ns$.verdict_d07a_brut(ctx, "rentes")),
  d07a_d = function(ctx) list(ns$.verdict_d07a(ctx, "dossiers", character(0)), ns$.verdict_d07a_brut(ctx, "dossiers")),
  d07b_r = function(ctx) list(ns$.verdict_d07b(ctx, "rentes", ctx$declarations$seuils$d07b_mois, character(0)),
                              ns$.verdict_d07b_brut(ctx, "rentes", ctx$declarations$seuils$d07b_mois)),
  d07b_d = function(ctx) list(ns$.verdict_d07b(ctx, "dossiers", ctx$declarations$seuils$d07b_mois, character(0)),
                              ns$.verdict_d07b_brut(ctx, "dossiers", ctx$declarations$seuils$d07b_mois)),
  d10f = function(ctx) list(ns$.verdict_d10f(ctx, character(0)), ns$.verdict_d10f_brut(ctx)))
inv_brut_g3b <- function(b, t, c1, l, valeurs, noyau, s = s34(1000)) {
  ctx <- vue_g3b(b, s)$ctx
  ctx$refus_valeur[[t]][[c1]] <- c(ctx$refus_valeur[[t]][[c1]], list(list(code = "hors_domaine", lignes = l)))
  out <- lapply(valeurs, function(x) {
    # valeur brute changée dans la base du contexte, vue inchangée ; mémoires du statut de service vidées
    ctx$base[[t]][[c1]][l] <- x
    for (nm in grep("^service", ls(ctx), value = TRUE)) rm(list = nm, envir = ctx)
    r <- noyaux_g3b[[noyau]](ctx)
    list(kleene = list(as.vector(r[[1L]]), attr(r[[1L]], "index_pertinent")), brut = as.vector(r[[2L]]))
  })
  c(kleene = identical(out[[1L]]$kleene, out[[2L]]$kleene), brut = !identical(out[[1L]]$brut, out[[2L]]$brut))
}
inv_g3b <- list(
  inv_brut_g3b(ev_g3b(membre34, "fin_service", "2026-01-01"), "evenements", "type_evenement", 7L, list("fin_service", "ouverture_service"), "d07a_r"),
  inv_brut_g3b(ev_g3b(membre34, "fin_service", "2026-01-01"), "evenements", "date_effet", 7L, list(D("2026-01-01"), D("2028-01-01")), "d07a_r"),
  inv_brut_g3b(membre34, "sinistres", "nature_sinistre", 3L, list("deces", "arret_travail"), "d07a_r"),
  inv_brut_g3b(de34("DO2"), "famille", "lien", 2L, list("conjoint", "enfant"), "d07a_r"),
  inv_brut_g3b(inc34, "garanties_souscrites", "code_garantie", 2L, list("incapacite", "deces"), "d07a_d"),
  inv_brut_g3b(iii34, "evenements", "motif", 8L, list("deces_beneficiaire", "autre"), "d07a_r"),
  inv_brut_g3b(base_ref, "prestations", "date_reglement", 3L, list(D("2025-04-01"), D("2026-12-01")), "d07b_r", s34(6)),
  inv_brut_g3b(inc34, "prestations", "type_prestation", 1L, list("indemnite_journaliere", "arrerage"), "d07b_d", s34(30)),
  inv_brut_g3b(de34("DO6"), "evenements", "type_evenement", 8L, list("second_deces", "rechute"), "d10f"),
  inv_brut_g3b(fs34(sans_sd34(de34("DO6"))), "garanties_souscrites", "code_garantie", 6L, list("rente_conjoint", "rente_education"), "d10f"))
verifier_egal("#105, G3b, C-G3-6 : invariance à la valeur brute, dix cas discriminants (type, date d'effet, nature, lien, code, motif, date de règlement, type de prestation ; D07a, D07b, D10f) : noyau de Kleene identique sous les deux valeurs brutes ; lecture brute différente (mutant détecté)",
              inv_g3b, rep(list(c(kleene = TRUE, brut = TRUE)), 10L))

# --- C-G3-7 : défaut corrigé (E-15 (c) ; mesure m4 d'actuary) : la règle bloquée lisait brutes la
# date et le type refusés d'un événement retenu (.statut_service()) : EV11 de RE1 (membre34 : décès de
# l'assuré du membre, D07a), de type « xyz » (hors_domaine) ou fin_service daté 1850-01-01 (D02c) : la
# lecture brute rend RE1 non éteinte, détectée (service) ; le noyau de Kleene rend le statut inconnu,
# EV11 pertinente (type, ou date d'effet), RE1 écartée par D07a, cause du refus. Avant (a29c088, mode
# bloquee) : D07a et D07b bloquées sur rentes et dossiers, cause du refus, aucune détection
m4_g3b <- function(b) {
  ctx <- vue_g3b(b)$ctx
  v <- ns$.verdict_d07a(ctx, "rentes", character(0))
  list(as.vector(v)[1L], gsub("\r", ":", pert_ip(attr(v, "index_pertinent"), 1L)), as.vector(ns$.verdict_d07a_brut(ctx, "rentes"))[1L],
       ne34(controler_base(b, A, s34(1000), cv34), c("D07a", "D07b")), co34(controler_base(b, A, s34(1000), cv34), "D07a"))
}
verifier_egal("#105, G3b, C-G3-7 : EV11 de RE1 de type refusé (xyz) ou fin_service daté 1850 : statut inconnu, EV11 pertinente, lecture brute vraie (défaut corrigé) ; RE1 écartée par D07a (hors_domaine ; D02c), aucune détection ; témoin sans EV11 : RE1 détectée",
              list(m4_g3b(ev_g3b(membre34, "xyz", "2026-01-01")), m4_g3b(ev_g3b(membre34, "fin_service", "1850-01-01", motif = "autre")),
                   co34(controler_base(membre34, A, s34(1000), cv34), "D07a")),
              list(list(NA, "evenements.type_evenement:7", TRUE, "rentes NA hors_domaine", character(0)),
                   list(NA, "evenements.date_effet:7", TRUE, "rentes NA D02c", character(0)), "rentes exacte RE1"))

# --- C-G3-8 (f) : D07b sans d07b_mois, lecture existentielle (E-15 (f)) : une valeur refusée rend
# l'unité possiblement en service, « colonne illisible » réduit aux causes de forme ou de portée
# table. EV11 de RE1 de type refusé (RE1 en service par EV5) : exigence d07b_mois, (D07b, rentes)
# declaration_absente seule (avant, a29c088 : en plus hors_domaine sur rentes et dossiers, exigence) ;
# RE1 éteinte (eteinte34) et type refusé de EV1 (entree_incapacite de SI2, sortie possible de DO3, qui
# ne peut suivre la sortie EV3) : aucune unité possiblement en service, ni exigence ni ligne (avant :
# exigence, hors_domaine) ; type refusé de la fin EV6 de RE1 : RE1 possiblement en service, exigence
d07b_f_g3b <- function(b) {
  r <- controler_base(b, A, conventions = cv34)
  list(ne34(r, "D07b"), rq34(r, "D07b"))
}
verifier_egal("#105, G3b, C-G3-8 (f) : D07b sans seuil : type refusé d'un événement de RE1 en service : declaration_absente seule et exigence ; RE1 éteinte, type refusé de EV1 qui ne peut suivre la sortie de DO3 : ni ligne ni exigence ; type refusé de la fin de RE1 : exigence",
              list(d07b_f_g3b(ev_g3b(base_ref, "xyz", "2026-01-01")), d07b_f_g3b(within(eteinte34, evenements$type_evenement[1L] <- "xyz")),
                   d07b_f_g3b(within(eteinte34, evenements$type_evenement[6L] <- "xyz"))),
              list(list("rentes NA declaration_absente", "seuils d07b_mois NA NA"), list(character(0), character(0)),
                   list("rentes NA declaration_absente", "seuils d07b_mois NA NA")))

# --- Charge (E-14) : RE1 à 200 événements (ouverture puis 199 modifications de montant), six
# cellules refusées (trois types « xyz », dont le dernier événement, trois dates 1850-01-01), base
# membre34 (D07a, D07b) : statut inconnu (le dernier peut être une fin), RE1 écartée ; unité D07b de
# 120 paiements de RE1 (de 2017-01-01 à 2021-11-21), quatre dates de règlement refusées
# (1850-01-01) : la référence peut être postérieure au seuil, RE1 écartée ; au budget B : nombre
# d'arbres évalués et approchés, plus grand W (≤ B) et w_inf, verdicts ; temps à titre d'information
charge_g3b <- function(b) {
  t0 <- proc.time()[["elapsed"]]
  x <- avec_budget_e14(B_e14, {
    r <- env_e14$controler_base(b, A, s34(6), cv34)
    list(ne34(r, c("D07a", "D07b")), co34(r, c("D07a", "D07b")), etat_e14(), journal_e14$w <= B_e14, journal_e14$w, journal_e14$w_inf)
  }, env = env_e14)
  c(x, temps = round(proc.time()[["elapsed"]] - t0, 1))
}
b200_g3b <- local({
  b <- membre34
  e <- b$evenements[b$evenements$id_rente %in% "RE1", ]
  b$evenements <- b$evenements[!(b$evenements$id_rente %in% "RE1"), ]
  n <- tab("evenements", id_evenement = sprintf("EM%03d", 1:199), id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1",
           type_evenement = "modification_montant", date_effet = D("2025-02-01") + 1:199, date_saisie = D("2025-02-01") + 1:199, montant = 3000)
  n$type_evenement[c(50L, 120L, 199L)] <- "xyz"
  n$date_effet[c(80L, 150L, 190L)] <- D("1850-01-01")
  b$evenements <- rbind(b$evenements, e, n)
  b
})
b120_g3b <- local({
  b <- base_ref
  p <- b$prestations[3L, ][rep(1L, 120L), ]
  p$id_prestation <- sprintf("PM%03d", 1:120)
  p$date_reglement <- D("2017-01-01") + 15 * (0:119)
  p$date_saisie <- p$date_reglement
  p$date_reglement[c(10L, 50L, 90L, 120L)] <- D("1850-01-01")
  b$prestations <- rbind(b$prestations[-3L, ], p)
  b
})
charge_200_g3b <- charge_g3b(b200_g3b)
charge_120_g3b <- charge_g3b(b120_g3b)
cat("  G3b, charge : RE1 à 200 événements, 6 cellules refusées : arbres", paste(charge_200_g3b[[3L]], collapse = " / "), ", W", charge_200_g3b[[5L]],
    ", w_inf", charge_200_g3b[[6L]], ",", charge_200_g3b$temps, "s ; 120 paiements, 4 dates refusées : arbres",
    paste(charge_120_g3b[[3L]], collapse = " / "), ", W", charge_120_g3b[[5L]], ", w_inf", charge_120_g3b[[6L]], ",", charge_120_g3b$temps, "s\n")
verifier_egal("#105, G3b, charge (E-14) : RE1 à 200 événements, 6 cellules refusées : RE1 écartée par D07a et D07b (hors_domaine), 20 arbres (depuis G3c, deux de D07c), aucun approché, W = w_inf = 300 ≤ B ; 120 paiements, 4 dates refusées : RE1 écartée par D07b (D02c), 2 arbres, aucun approché, W = w_inf = 116 640 ≤ B",
              list(unname(charge_200_g3b[1:6]), unname(charge_120_g3b[1:6])),
              list(list(c("rentes NA hors_domaine", "rentes NA hors_domaine"), character(0), c(n = 20L, approche = 0L), TRUE, 300, 300),
                   list("rentes NA D02c", character(0), c(n = 2L, approche = 0L), TRUE, 116640, 116640)))

# --- Reprise de l'audit de G3b : témoins des mineurs MINEUR-1 à MINEUR-3 (contexte réduit de
# C-G3-2, plage du 2025-01-01 au 2025-02-28, arrêté 2025-02-10)
# (MINEUR-1) feuille constante évaluée à la construction (.constante_forcee3()) : RE1 sur DO2
# (rente_conjoint, SI1), ME1 en deux versions non déterminées rattachées à SI1 puis à SI9 (cellule de
# choix), second_deces de DO5 (double_effet, SI1), aucun décès de l'assuré du membre : la version
# rattachée à SI1 est hors de la configuration de D10f exclue de D07a (rente de conjoint du même
# sinistre), l'autre sans second_deces : D07a faux, sans cellule pertinente, dans les deux ordres des
# versions (une promesse lue après la boucle des versions rendait « même sinistre » faux et le verdict
# inconnu ; mesure de l'audit, mutant m1)
promesse_g3b <- function(fs) {
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = c("G2", "G5"), code_garantie = c("rente_conjoint", "double_effet"),
                                                 stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = c("DO2", "DO5"), id_sinistre = "SI1", id_garantie_souscrite = c("G2", "G5"), stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = c("AS1", "AS2"), nature_sinistre = "arret_travail",
                                      date_survenance = plage_g3b[1L] + 5, stringsAsFactors = FALSE),
               famille = data.frame(id_membre = c("ME1", "ME1"), id_assure_membre = "AS2", id_sinistre = fs, lien = "conjoint", stringsAsFactors = FALSE),
               rentes = data.frame(id_rente = "RE1", id_dossier = "DO2", id_membre = "ME1", stringsAsFactors = FALSE),
               evenements = evs_g3b(2L, id_sinistre = "SI1", id_dossier = c("DO2", "DO5"), id_rente = c("RE1", NA),
                                    type = c("ouverture_service", "second_deces"), date = plage_g3b[1L] + c(2, 10)))
  r <- env_g3b$.verdict_d07a(ctx_g2b(base, list(), list(famille = c(TRUE, TRUE)), arrete = a_g3b), "rentes", character(0), forcer = TRUE)
  list(as.vector(r)[1L], pert_ip(attr(r, "index_pertinent"), 1L))
}
# (MINEUR-2) branche des ouvertures de D07b : RE1 sans paiement, ouverture EV0 retenue au 2025-01-25 et
# événement E01 de type refusé au 2025-01-20, entre le seuil (s = 2025-01-10, d07b_mois 1) et l'arrêté,
# antérieur à EV0 (il ne peut suivre la base du statut de service) : la première ouverture possible est
# postérieure au seuil, non détectée, D07b faux sans cellule pertinente (une ouverture lue sans le seuil
# rendait le verdict inconnu ; mutant m2) ; témoin, E01 au 2025-01-05, avant le seuil : inconnu, E01
# pertinente (type)
ouverture_g3b <- function(d1) {
  ev <- evs_g3b(2L, id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1", type = "ouverture_service",
                date = as.numeric(D(c(d1, "2025-01-25"))))
  base <- list(rentes = data.frame(id_rente = "RE1", id_dossier = "DO2", id_membre = "ME1", stringsAsFactors = FALSE), evenements = ev,
               dossiers = data.frame(id_dossier = "DO2", id_sinistre = "SI1", id_garantie_souscrite = "G3", stringsAsFactors = FALSE),
               garanties_souscrites = data.frame(id_garantie_souscrite = "G3", code_garantie = "rente_education", stringsAsFactors = FALSE),
               prestations = data.frame(id_prestation = character(0), id_rente = character(0), id_dossier = character(0),
                                        nature_mouvement = character(0), type_prestation = character(0), date_reglement = numeric(0),
                                        stringsAsFactors = FALSE))
  r <- env_g3b$.verdict_d07b(ctx_g2b(base, list("evenements.type_evenement" = 1L), arrete = a_g3b), "rentes", 1L, character(0))
  list(as.vector(r)[1L], gsub("\r", ":", pert_ip(attr(r, "index_pertinent"), 1L)))
}
# (MINEUR-3) cellule de choix sans version non déterminée à inscrire (deux versions retenues de ME1,
# état hors de la vue réelle, où la clé de famille est unique) : le verdict inconnu n'a aucune
# cellule pertinente à inscrire, .issue3() s'arrête (erreur interne) au lieu de rendre une pertinence
# « famille » vide (constat de l'audit, s10.R)
doublon_g3b <- local({
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = "G2", code_garantie = "rente_education", stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO2", id_sinistre = "SI1", id_garantie_souscrite = "G2", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = c("AS1", "AS2"), nature_sinistre = c("arret_travail", "deces"),
                                      date_survenance = plage_g3b[1L] + 5, stringsAsFactors = FALSE),
               famille = data.frame(id_membre = c("ME1", "ME1"), id_assure_membre = c("AS2", "AS9"), id_sinistre = "SI1", lien = "enfant",
                                    stringsAsFactors = FALSE),
               rentes = data.frame(id_rente = "RE1", id_dossier = "DO2", id_membre = "ME1", stringsAsFactors = FALSE),
               evenements = evs_g3b(1L, id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1", type = "ouverture_service", date = plage_g3b[1L] + 2))
  tryCatch({ env_g3b$.verdict_d07a(ctx_g2b(base, arrete = a_g3b), "rentes", character(0), forcer = TRUE); "aucune" },
           error = function(e) if (grepl("verdict inconnu sans cellule pertinente", conditionMessage(e))) "erreur interne" else conditionMessage(e))
})
verifier_egal("#105, G3b, reprise de l'audit (MINEUR-1 à MINEUR-3) : D07a, ME1 en deux versions non déterminées (SI1, SI9) : faux, aucune cellule pertinente, dans les deux ordres ; D07b sans paiement, ouverture de type refusé entre le seuil et l'arrêté : faux ; avant le seuil : inconnu, E01 pertinente ; choix de version sans version non déterminée : erreur interne",
              list(promesse_g3b(c("SI1", "SI9")), promesse_g3b(c("SI9", "SI1")), ouverture_g3b("2025-01-20"), ouverture_g3b("2025-01-05"), doublon_g3b),
              list(list(FALSE, NULL), list(FALSE, NULL), list(FALSE, character(0)),
                   list(NA, "evenements.type_evenement:1"), "erreur interne"))

# --- #436 (spécification de B6r, § 1) : D07a, cas (i), membre ME1 dont id_assure_membre est l'assuré AS1 du sinistre
# de sa rente RE1, mort (SI1) : lien ignoré, sauf rente d'invalidité (cas (i) par l'assuré du sinistre) ; lecture
# brute et arbre forcé. `code` : garantie du dossier, `lien` : id_assure_membre des versions de ME1, `inc`
# cellules inconnues, `fin` : autre rente RE2 de ME1 close par son décès (cas (iii))
lien_436 <- function(code = "rente_education", lien = "AS1", inc = list(), nd = list(), fin = FALSE, assure = "AS1") {
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = "G2", code_garantie = code, stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO2", id_sinistre = "SI1", id_garantie_souscrite = "G2", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = c("SI1", "SI2"), id_assure = c(assure, "AS2"), nature_sinistre = "deces",
                                      date_survenance = plage_g3b[1L] + 5, stringsAsFactors = FALSE),
               famille = data.frame(id_membre = "ME1", id_assure_membre = lien, id_sinistre = "SI1", lien = "enfant", stringsAsFactors = FALSE),
               rentes = data.frame(id_rente = c("RE1", "RE2"), id_dossier = "DO2", id_membre = "ME1", stringsAsFactors = FALSE),
               evenements = evs_g3b(if (fin) 3L else 2L, id_sinistre = "SI1", id_dossier = "DO2", id_rente = c("RE1", "RE2", if (fin) "RE2"),
                                    type = c("ouverture_service", "ouverture_service", if (fin) "fin_service"),
                                    date = plage_g3b[1L] + c(2, 2, if (fin) 10), motif = c(NA, NA, if (fin) "deces_beneficiaire")))
  ctx <- ctx_g2b(base, inc, nd, arrete = a_g3b)
  c(force = as.vector(env_g3b$.verdict_d07a(ctx, "rentes", character(0), forcer = TRUE))[1L],
    rapide = as.vector(env_g3b$.verdict_d07a(ctx, "rentes", character(0)))[1L],
    brut = as.vector(env_g3b$.verdict_d07a_brut(ctx, "rentes"))[1L])
}
verifier_egal("#436 : D07a, lien vers l'assuré du sinistre : ignoré (rente d'éducation, de conjoint), rente d'invalidité détectée ; témoin (AS2, mort) détecté ; cas (iii) toujours lu ; lien manquant ; arbre forcé, chemin rapide et lecture brute d'accord",
              list(lien_436(), lien_436("rente_conjoint"), lien_436("invalidite"), lien_436(lien = "AS2"), lien_436(fin = TRUE), lien_436(lien = NA_character_)),
              lapply(c(FALSE, FALSE, TRUE, TRUE, TRUE, FALSE), function(x) c(force = x, rapide = x, brut = x)))
verifier_egal("#436 : aucun cas inconnu ajouté : survenance du décès de l'assuré inconnue, faux (rente d'éducation) ; deux versions non déterminées, AS1 et AS1, faux ; AS1 et AS2, inconnu",
              list(lien_436(inc = list("sinistres.date_survenance" = 1L))[1:2],
                   lien_436(lien = c("AS1", "AS1"), nd = list(famille = c(TRUE, TRUE)))[1:2],
                   lien_436(lien = c("AS1", "AS2"), nd = list(famille = c(TRUE, TRUE)))[1:2]),
              lapply(c(FALSE, FALSE, NA), function(x) c(force = x, rapide = x)))

verifier_causes("donnees_kleene_g2c_g3b.R")
