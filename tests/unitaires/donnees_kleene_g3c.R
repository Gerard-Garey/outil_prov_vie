# Tests unitaires du module `donnees` (R/donnees.R), part 6 sur 6 : logique de Kleene (lot V, G3c), lignes du paramètre (#125).
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_donnees.R.
source(file.path(racine, "tests", "aides_donnees.R"), local = TRUE)

section("donnees : #105, lot V, conversion G3c : D07c et D08 en logique de Kleene (M808 ; spécification `donnees`, erratum `1.9.7`, E-15 ; D-G3-1, D-G3-2, D-G3-4 à D-G3-6)")
# --- C-G3-2 : oracles par énumération exhaustive (constat de simulation : graine locale 20261128
# sous le générateur de outils::avec_graine(), état global rétabli ; nombre de cas annoncé par
# règle). Contexte réduit de la section G3b (ctx_g2b(), accesseurs de env_g3b, copiés dans env_g3c) ;
# D07c : arrêté a = 2025-02-10, plage des dates d'événement et de décès du 2025-01-01 au 2025-02-28,
# naissances du 1999-02-04 au 1999-02-16 (26e anniversaire, convention revolu, autour de l'arrêté),
# limites d'âge connues de 24 à 28 ; D08 : plage des survenances et des dates d'effet du 2025-01-01 au
# 2025-01-31, arrêté a = 2025-01-25, délais connus de 4 à 10 jours. Cellules tirées (au plus quatre,
# au plus 4 000 mondes) parmi les valeurs refusées des colonnes de E-15 (b) lues par la règle et les
# présences des lignes non déterminées ; mondes : produit des domaines (colonnes énumérées : domaine
# entier, l'absence comprise pour une colonne facultative ; dates : chaque jour de la plage de la
# naissance et, pour D08, de la survenance et de l'effet ; dates d'événement et de décès de D07c :
# bornes, a et chaque date connue du cas, avec la veille et le lendemain, et l'absence d'une date de
# décès ; valeur d'un paramètre : de 0 à 30 pour une limite d'âge, de 0 à 12 pour un délai ;
# présence : vrai, faux ; version valable d'un membre : ses versions possibles, l'absence comprise),
# verdict du monde par une réécriture directe de la règle (limite : valeur commune des lignes du
# paramètre, NA si elles diffèrent ; statut de service comme en G3b ; délai de S1 : lignes des
# dossiers retenus de S1 de code incapacite dans le monde). Verdict de l'oracle et cellules
# pertinentes : comme en G3b. Chemin forcé (`forcer`), comparé ligne à ligne au chemin rapide
# (rapide_force_g3c(), dès cette section : C-G3-4 sur les contextes des oracles). Attendu : hors (c)
# (D07c dossiers, D08, D07c rentes sans cellule sur un événement de la rente), verdict et
# index_pertinent identiques (cellule de choix de version : toutes les versions non déterminées du
# membre, E-15 (d)) ; sous (c), aucun verdict déterminé contraire, pertinence sur-ensemble ; tout
# verdict inconnu à pertinence non vide.
env_g3c <- new.env(parent = ns)
for (nom in ls(env_g3b, all.names = TRUE)) {
  g0 <- get(nom, envir = env_g3b)
  if (is.function(g0) && identical(environment(g0), env_g3b)) environment(g0) <- env_g3c
  assign(nom, g0, envir = env_g3c)
}
plages_g3c <- new.env()
plages_g3c$p <- list("famille.date_naissance" = as.numeric(D(c("1999-02-04", "1999-02-16"))))
env_g3c$.plage_date3 <- function(ctx, table, colonne) {
  p <- plages_g3c$p[[paste(table, colonne, sep = ".")]]
  if (is.null(p)) plage_g3b else p
}
# visibilité de famille du contexte réduit (lue par la lecture brute de D07c sur dossiers) : aucune
# candidate, membre par identifiant, version non déterminée de statut NA
env_g3c$.visibilite_a <- function(ctx, mode = "vue") {
  f <- ctx$base$famille
  nd <- env_g3c$.nd_vue(ctx, "famille")
  list(parties = ctx$parties, candidate = rep(FALSE, NROW(f)), membre = as.character(f$id_membre),
       statut = list(famille = ifelse(nd, NA, TRUE)))
}
avec_graine_g3c <- function(expr, graine = 20261128L) ns$avec_graine(graine, expr)
nais_g3c <- seq(plages_g3c$p[["famille.date_naissance"]][1L], plages_g3c$p[["famille.date_naissance"]][2L])
dates_g3c <- function(dates) {
  p <- sort(unique(c(plage_g3b, a_g3b + -1:1, dates + rep(-1:1, each = length(dates)))))
  p[p >= plage_g3b[1L] & p <= plage_g3b[2L]]
}
# domaines de l'oracle de D07c
dom_g3c <- function(tc, dates) {
  if (tc == "famille.date_naissance") return(nais_g3c)
  if (tc == "famille.date_deces") return(c(dates_g3c(dates), NA))
  if (tc == "evenements.date_effet") return(dates_g3c(dates))
  if (tc == "parametres.valeur") return(0:30)
  m <- strsplit(tc, ".", fixed = TRUE)[[1L]]
  ns$.domaine3(list(dico = d), m[1L], m[2L])
}
tirer_cel_g3c <- function(cand, base, max = 4L, dates = numeric(0), dom = dom_g3c, plafond = 4000) {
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
      } else {
        inc[[z$tc]] <- c(inc[[z$tc]], z$l)
        doms[[paste0(z$tc, "\r", z$l)]] <- dom(z$tc, dates)
      }
    }
    if (prod(as.numeric(lengths(doms))) <= plafond) return(list(noms = noms, inc = inc, nd = nd, doms = doms))
  }
}
# tirage des cas de #125 (E-17, `p125`) : une ou deux présences tirées d'abord parmi les éléments
# porteurs de lignes de P (`pres`, candidates de type "nd" : dossiers, garanties souscrites), puis au
# plus `max` autres cellules par tirer_cel_g3c() ; les lignes de parametres d'une garantie souscrite
# non déterminée sont non déterminées (parente_non_determinee, sans cellule propre). Hors `p125` :
# tirer_cel_g3c(), inchangé
tirer_p125_g3c <- function(p125, cand, pres, base, max, dates = numeric(0), dom = dom_g3c, plafond = 4000) {
  if (!p125) return(tirer_cel_g3c(cand, base, max, dates = dates, dom = dom, plafond = plafond))
  repeat {
    np <- names(pres)[sample.int(length(pres))][seq_len(sample(seq_len(min(2L, length(pres))), 1L))]
    x <- tirer_cel_g3c(cand, base, max, dates = dates, dom = dom, plafond = plafond / 2^length(np))
    for (nm in np) {
      z <- pres[[nm]]
      x$nd[[z$t]][z$l] <- TRUE
      x$doms[[paste0(z$t, "\r", z$l)]] <- c(TRUE, FALSE)
    }
    x$noms <- c(x$noms, np)
    g <- base$garanties_souscrites$id_garantie_souscrite[x$nd$garanties_souscrites]
    x$nd$parametres <- base$parametres$id_garantie_souscrite %in% g
    if (prod(as.numeric(lengths(x$doms))) <= plafond) return(x)
  }
}
# chemin rapide contre chemin forcé, ligne à ligne (comme rapide_force_g3b(), compteurs propres)
rapide_g3c <- new.env()
rapide_g3c$contextes <- 0L
rapide_g3c$lignes <- 0L
rapide_g3c$ecarts <- 0L
rapide_force_g3c <- function(f) {
  rf <- f(TRUE)
  rr <- tryCatch(f(FALSE), error = function(e) NULL)
  n <- length(rf)
  diff <- if (is.null(rr)) rep(TRUE, n) else vapply(seq_len(n), function(l) !identical(list(as.vector(rf)[l], pert_ip(attr(rf, "index_pertinent"), l)),
                                                    list(as.vector(rr)[l], pert_ip(attr(rr, "index_pertinent"), l))), NA)
  rapide_g3c$contextes <- rapide_g3c$contextes + 1L
  rapide_g3c$lignes <- rapide_g3c$lignes + n
  rapide_g3c$ecarts <- rapide_g3c$ecarts + sum(diff)
  rf
}
# valeur d'un paramètre dans chaque monde : valeur commune des lignes `ks`, NA si elles diffèrent ;
# `pres` (#125, E-17 (b)) : présence de la garantie souscrite qui porte les lignes (absente : aucune
# ligne, valeur NA, non ambiguë)
param_monde_g3c <- function(W, ks, pres = rep(TRUE, W$n)) {
  if (length(ks) == 0L) return(list(v = rep(NA_real_, W$n), amb = rep(FALSE, W$n)))
  m <- matrix(vapply(ks, function(k) as.numeric(W$V("parametres", "valeur", k)), numeric(W$n)), nrow = W$n)
  eg <- apply(m, 1L, function(r) length(unique(r)) == 1L)
  list(v = ifelse(eg & pres, m[, 1L], NA_real_), amb = !eg & pres)
}
# version `j` de famille à charge et éteinte (`eteint`) ou à charge et non éteinte, sous la
# garantie de ligne `w` (paramètres de la base de clé `cle`), dans chaque monde
enfant_monde_g3c <- function(W, base, j, w, cle, la, eteint) {
  lien <- W$V("famille", "lien", j)
  dd <- as.numeric(W$V("famille", "date_deces", j))
  nai <- as.numeric(W$V("famille", "date_naissance", j))
  st <- W$V("famille", "situation", j)
  ph <- W$V("garanties_souscrites", "prolongation_handicap", w)
  p <- base$parametres
  pres <- W$P("garanties_souscrites", w)
  l1 <- param_monde_g3c(W, which(p$id_garantie_souscrite == cle & p$parametre == "age_limite"), pres)
  l2 <- param_monde_g3c(W, which(p$id_garantie_souscrite == cle & p$parametre == "age_limite_etudes"), pres)
  etudes <- st %in% c("scolarise", "apprenti")
  lim <- ifelse(etudes & !is.na(l2$v), l2$v, l1$v)
  lim[etudes & l2$amb] <- NA
  lim <- lim + (la$regle == "depassement")
  age <- ns$calculer_age(structure(nai, class = "Date"), rep(structure(a_g3b, class = "Date"), W$n), la$age)
  hand <- ph %in% TRUE & st %in% "handicape"
  e <- !is.na(age) & !hand & !is.na(lim) & age >= lim
  lien %in% "enfant" & (is.na(dd) | dd > a_g3b) & (if (eteint) e else !e)
}
fam_g3c <- function(nf, id_assure = "AS1") {
  data.frame(id_membre = rep("ME1", nf), id_assure = id_assure, lien = sample(c("enfant", "enfant", "enfant", "conjoint"), nf, TRUE),
             date_naissance = D(sample(nais_g3c, nf, TRUE)), situation = sample(c("autre", "autre", "scolarise", "handicape", NA), nf, TRUE),
             date_deces = D(ifelse(runif(nf) < 0.8, NA, sample(c(plage_g3b[1L] + 20, plage_g3b[1L] + 50), nf, TRUE))),
             id_sinistre = "SI1", stringsAsFactors = FALSE)
}
par_g3c <- function(gs) {
  n1 <- sample(0:2, 1L, prob = c(1, 4, 2))
  n2 <- sample(0:1, 1L)
  data.frame(id_garantie_souscrite = rep(gs, n1 + n2), parametre = c(rep("age_limite", n1), rep("age_limite_etudes", n2)),
             valeur = c(sample(24:27, n1, TRUE), sample(26:28, n2, TRUE)), stringsAsFactors = FALSE)
}
cand_fam_g3c <- function(j, nom = "f") {
  x <- lapply(c("lien", "date_naissance", "situation", "date_deces"), function(c1) list(tc = paste0("famille.", c1), l = j))
  stats::setNames(x, paste0(nom, j, c("li", "na", "si", "dd")))
}
cand_par_g3c <- function(par, decal = 0L) {
  if (nrow(par) == 0L) return(list())
  stats::setNames(lapply(seq_len(nrow(par)) + decal, function(k) list(tc = "parametres.valeur", l = k)), paste0("pv", seq_len(nrow(par)) + decal))
}

# (a) D07c, rentes : RE1 (DO2, membre ME1) ; DO2 (SI1, G2 : rente_education le plus souvent) ; G2 de
# prolongation_handicap tirée, de zéro à deux lignes age_limite et zéro ou une age_limite_etudes ; ME1 :
# une version retenue, ou une ou deux versions non déterminées (cellule de choix : ces versions et
# l'absence), lien, naissance, situation et décès tirés ; un ou deux événements du service de RE1.
# Sous (c) : cellule sur un événement de RE1.
sim_d07c_ren_g3c <- function(nb, p125 = FALSE, graine = 20261128L) avec_graine_g3c(graine = graine, lapply(seq_len(nb), function(k) {
  ns1 <- sample(1:2, 1L)
  nv <- sample(c("retenue", "retenue", "nd1", "nd2"), 1L)
  nf <- if (nv == "nd2") 2L else 1L
  la <- list(regle = sample(c("atteinte", "depassement"), 1L), age = "revolu")
  ev <- evs_g3b(ns1, id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1", type = sample(types_service_g3b[1:5], ns1, TRUE),
                date = sample(jours_g3b, ns1, TRUE))
  par <- par_g3c("G2")
  fam <- fam_g3c(nf)
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = "G2", code_garantie = sample(c("rente_education", "rente_education",
                                                                                                         "rente_conjoint"), 1L),
                                                 prolongation_handicap = sample(c(TRUE, FALSE), 1L), stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO2", id_sinistre = "SI1", id_garantie_souscrite = "G2", stringsAsFactors = FALSE),
               famille = fam, rentes = data.frame(id_rente = "RE1", id_dossier = "DO2", id_membre = "ME1", stringsAsFactors = FALSE),
               parametres = par, evenements = ev)
  cand <- c(list(code = list(tc = "garanties_souscrites.code_garantie", l = 1L), ph = list(tc = "garanties_souscrites.prolongation_handicap", l = 1L)),
            cand_par_g3c(par), cand_fam_g3c(1L), cand_ev_g3b(seq_len(ns1)))
  x <- tirer_p125_g3c(p125, cand, list(gs = list(type = "nd", t = "garanties_souscrites", l = 1L)), base, if (p125) 3L else 4L,
                      dates = c(ev$date_effet, as.numeric(fam$date_deces[!is.na(fam$date_deces)])))
  versions <- if (nv == "retenue") 1L else c(seq_len(nf), NA)
  if (nv != "retenue") {
    x$nd$famille <- rep(TRUE, nf)
    x$doms[["choix"]] <- seq_along(versions)
    if (prod(as.numeric(lengths(x$doms))) > 8000) x$doms <- x$doms[!grepl("^famille.date_naissance", names(x$doms))]
  }
  garde <- names(x$doms)
  inc <- lapply(stats::setNames(names(x$inc), names(x$inc)), function(tc) x$inc[[tc]][paste0(tc, "\r", x$inc[[tc]]) %in% garde])
  inc <- inc[lengths(inc) > 0L]
  ctx <- ctx_g2b(base, inc, x$nd, arrete = D(a_g3b))
  r <- rapide_force_g3c(function(forcer) env_g3c$.verdict_d07c(ctx, "rentes", la, character(0), forcer = forcer))
  oracle <- enum_g2b(x$doms, function(g) {
    W <- monde_g3b(g, base, x$nd)
    cl <- classe_monde_g3b(W, seq_len(ns1), porteurs_rente_g3b, rep(FALSE, ns1), a_g3b)
    ch <- if (nv == "retenue") rep(1L, W$n) else val_g2b(g, "choix", 1L)
    enf <- rep(FALSE, W$n)
    for (z in seq_along(versions)) if (!is.na(versions[z])) enf <- enf | (ch == z & enfant_monde_g3c(W, base, versions[z], 1L, "G2", la, TRUE))
    W$V("garanties_souscrites", "code_garantie", 1L) %in% "rente_education" & cl %in% c("service", "suspension") & enf
  })
  carte <- function(id) if (id == "choix") paste0("famille\r", seq_len(nf)) else id
  cmp_g3b(r, 1L, oracle, any(grepl("^evenements", names(x$doms))), carte)
}))

# (b) D07c, dossiers : DO4 (SI1 de AS1, G5 : double_effet le plus souvent) ; G5 de
# prolongation_handicap et de paramètres tirés ; ME1 (une version retenue, ou deux versions non
# déterminées, cellule de choix) et ME2 (une version retenue, ou non déterminée, cellule de choix
# avec l'absence), l'une rattachée parfois à un autre assuré (AS9 : hors charge) ; zéro à deux
# événements de DO4 (cloture_dossier, second_deces ou rechute, date tirée).
sim_d07c_dos_g3c <- function(nb, p125 = FALSE, graine = 20261128L) avec_graine_g3c(graine = graine, lapply(seq_len(nb), function(k) {
  la <- list(regle = sample(c("atteinte", "depassement"), 1L), age = "revolu")
  v1 <- sample(c("retenue", "retenue", "nd2"), 1L)
  v2 <- sample(c("retenue", "nd"), 1L)
  n1 <- if (v1 == "nd2") 2L else 1L
  fam <- rbind(fam_g3c(n1), transform(fam_g3c(1L), id_membre = "ME2"))
  if (runif(1L) < 0.2) fam$id_assure[sample.int(nrow(fam), 1L)] <- "AS9"
  ne <- sample(0:2, 1L)
  ev <- evs_g3b(ne, id_sinistre = "SI1", id_dossier = "DO4", type = sample(c("cloture_dossier", "second_deces", "rechute"), ne, TRUE),
                date = sample(jours_g3b, ne, TRUE))
  par <- par_g3c("G5")
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = "G5", code_garantie = sample(c("double_effet", "double_effet", "deces"), 1L),
                                                 prolongation_handicap = sample(c(TRUE, FALSE), 1L), stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO4", id_sinistre = "SI1", id_garantie_souscrite = "G5", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = "SI1", id_assure = "AS1", stringsAsFactors = FALSE),
               famille = fam, parametres = par, evenements = ev)
  cand <- c(list(code = list(tc = "garanties_souscrites.code_garantie", l = 1L), ph = list(tc = "garanties_souscrites.prolongation_handicap", l = 1L)),
            cand_par_g3c(par), cand_fam_g3c(1L), cand_fam_g3c(n1 + 1L), cand_ev_g3b(seq_len(ne)))
  x <- tirer_p125_g3c(p125, cand, list(gs = list(type = "nd", t = "garanties_souscrites", l = 1L)), base, if (p125) 3L else 4L,
                      dates = c(ev$date_effet, as.numeric(fam$date_deces[!is.na(fam$date_deces)])), plafond = 2000)
  ver <- list(if (v1 == "retenue") 1L else c(1L, 2L, NA), if (v2 == "retenue") n1 + 1L else c(n1 + 1L, NA))
  x$nd$famille <- c(rep(v1 != "retenue", n1), v2 != "retenue")
  if (v1 != "retenue") x$doms[["choix1"]] <- seq_along(ver[[1L]])
  if (v2 != "retenue") x$doms[["choix2"]] <- seq_along(ver[[2L]])
  ctx <- ctx_g2b(base, x$inc, x$nd, arrete = D(a_g3b))
  r <- rapide_force_g3c(function(forcer) env_g3c$.verdict_d07c(ctx, "dossiers", la, character(0), forcer = forcer))
  oracle <- enum_g2b(x$doms, function(g) {
    W <- monde_g3b(g, base, x$nd)
    clos <- Reduce(`|`, lapply(seq_len(ne), function(e) W$P("evenements", e) & W$V("evenements", "type_evenement", e) %in% c("cloture_dossier", "second_deces") &
                                 W$V("evenements", "date_effet", e) <= a_g3b), rep(FALSE, W$n))
    ok <- rep(TRUE, W$n)
    un <- rep(FALSE, W$n)
    for (m in 1:2) {
      ch <- if (length(ver[[m]]) == 1L) rep(1L, W$n) else val_g2b(g, paste0("choix", m), 1L)
      for (z in seq_along(ver[[m]])) {
        j <- ver[[m]][z]
        if (is.na(j) || fam$id_assure[j] != "AS1") next
        ok <- ok & !(ch == z & enfant_monde_g3c(W, base, j, 1L, "G5", la, FALSE))
        un <- un | (ch == z & enfant_monde_g3c(W, base, j, 1L, "G5", la, TRUE))
      }
    }
    W$V("garanties_souscrites", "code_garantie", 1L) %in% "double_effet" & !clos & ok & un
  })
  carte <- function(id) if (id == "choix1") paste0("famille\r", 1:2) else if (id == "choix2") paste0("famille\r", n1 + 1L) else id
  cmp_g3b(r, 1L, oracle, FALSE, carte)
}))

# (c) D08 : SI3 (AS1), nouveau sinistre ; SI2 (AS1) et SI5 (AS2) ; dossiers retenus DO2 et DO3 de SI2
# (G2, G3 : incapacite le plus souvent) ; un ou deux délais pour G2, zéro ou un pour G3 (un, trois fois
# sur quatre) ; événements :
# un ou deux de SI2 (sortie ou rechute, reprise_travail ou fin_droits), un de SI5 (sortie
# reprise_travail, autre assuré), un de SI3 (le même sinistre) ; survenance de SI3 de deux jours avant
# à onze jours après l'effet du premier événement de SI2 ; verdict de SI3.
plage_d08_g3c <- as.numeric(D(c("2025-01-01", "2025-01-31")))
a_d08_g3c <- as.numeric(D("2025-01-25"))
jours_d08_g3c <- seq(plage_d08_g3c[1L], plage_d08_g3c[2L])
dom_d08_g3c <- function(tc, dates) {
  if (tc %in% c("sinistres.date_survenance", "evenements.date_effet")) return(jours_d08_g3c)
  if (tc == "parametres.valeur") return(0:12)
  m <- strsplit(tc, ".", fixed = TRUE)[[1L]]
  ns$.domaine3(list(dico = d), m[1L], m[2L])
}
sim_d08_g3c <- function(nb, p125 = FALSE, graine = 20261128L) avec_graine_g3c(graine = graine, lapply(seq_len(nb), function(k) {
  n2 <- sample(1:2, 1L)
  ev <- data.frame(id_evenement = sprintf("E%02d", seq_len(n2 + 2L)), id_sinistre = c(rep("SI2", n2), "SI5", "SI3"),
                   type_evenement = c(sample(c("sortie", "sortie", "rechute"), n2, TRUE), "sortie", "sortie"),
                   motif = c(sample(c("reprise_travail", "reprise_travail", "fin_droits"), n2, TRUE), "reprise_travail", "reprise_travail"),
                   date_effet = sample(jours_d08_g3c[1:20], n2 + 2L, TRUE), stringsAsFactors = FALSE)
  gp <- c(rep("G2", sample(1:2, 1L)), rep("G3", sample(0:1, 1L, prob = c(1, 3))))
  par <- data.frame(id_garantie_souscrite = gp, parametre = rep("delai_rechute_jours", length(gp)), stringsAsFactors = FALSE)
  par$valeur <- sample(4:10, nrow(par), TRUE)
  base <- list(sinistres = data.frame(id_sinistre = c("SI3", "SI2", "SI5"), id_assure = c("AS1", "AS1", "AS2"),
                                      nature_sinistre = c(sample(c("arret_travail", "arret_travail", "deces"), 2L, TRUE), "arret_travail"),
                                      date_survenance = c(ev$date_effet[1L] + sample(-2:11, 1L), sample(jours_d08_g3c, 2L, TRUE)),
                                      stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = c("DO2", "DO3"), id_sinistre = "SI2", id_garantie_souscrite = c("G2", "G3"), stringsAsFactors = FALSE),
               garanties_souscrites = data.frame(id_garantie_souscrite = c("G2", "G3"), code_garantie = c(sample(c("incapacite", "incapacite", "deces"), 1L),
                                                                                                         sample(c("incapacite", "invalidite"), 1L)),
                                                 stringsAsFactors = FALSE),
               parametres = par, evenements = ev)
  cand <- c(list(n3 = list(tc = "sinistres.nature_sinistre", l = 1L), s3 = list(tc = "sinistres.date_survenance", l = 1L),
                 n2 = list(tc = "sinistres.nature_sinistre", l = 2L), c2 = list(tc = "garanties_souscrites.code_garantie", l = 1L),
                 c3 = list(tc = "garanties_souscrites.code_garantie", l = 2L)),
            cand_par_g3c(par), cand_ev_g3b(seq_len(n2 + 1L), c("type_evenement", "motif", "date_effet")))
  pres <- list(d2 = list(type = "nd", t = "dossiers", l = 1L), d3 = list(type = "nd", t = "dossiers", l = 2L),
               g2 = list(type = "nd", t = "garanties_souscrites", l = 1L), g3 = list(type = "nd", t = "garanties_souscrites", l = 2L))
  x <- tirer_p125_g3c(p125, cand, pres, base, if (p125) 2L else 3L, dom = dom_d08_g3c)
  ctx <- ctx_g2b(base, x$inc, x$nd, arrete = D(a_d08_g3c))
  r <- rapide_force_g3c(function(forcer) env_g3c$.verdict_d08(ctx, character(0), forcer = forcer))
  oracle <- enum_g2b(x$doms, function(g) {
    W <- monde_g3b(g, base, x$nd)
    code <- function(q) W$V("garanties_souscrites", "code_garantie", q)
    dossiers <- which(base$dossiers$id_sinistre == "SI2")
    # délai de SI2 : lignes des garanties des dossiers de code incapacite, valeur commune ; (#125,
    # E-17 (b)) dossier et garantie présents
    m <- matrix(vapply(seq_len(nrow(par)), function(q) as.numeric(W$V("parametres", "valeur", q)), numeric(W$n)), nrow = W$n)
    actif <- matrix(vapply(seq_len(nrow(par)), function(q) {
      Reduce(`|`, lapply(dossiers, function(dq) code(match(base$dossiers$id_garantie_souscrite[dq], c("G2", "G3"))) %in% "incapacite" &
                           base$dossiers$id_garantie_souscrite[dq] == par$id_garantie_souscrite[q] & W$P("dossiers", dq)), rep(FALSE, W$n)) &
        W$P("garanties_souscrites", match(par$id_garantie_souscrite[q], c("G2", "G3")))
    }, logical(W$n)), nrow = W$n)
    delai <- vapply(seq_len(W$n), function(i) { y <- m[i, actif[i, ]]; if (length(y) && length(unique(y)) == 1L) y[1L] else NA_real_ }, 0)
    sv <- as.numeric(W$V("sinistres", "date_survenance", 1L))
    t <- rep(FALSE, W$n)
    for (e in seq_len(n2)) {
      ef <- as.numeric(W$V("evenements", "date_effet", e))
      ec <- sv - ef
      t <- t | (W$P("evenements", e) & W$V("evenements", "type_evenement", e) %in% "sortie" & W$V("evenements", "motif", e) %in% "reprise_travail" &
                  W$V("sinistres", "nature_sinistre", 2L) %in% "arret_travail" & (!x$nd$evenements[e] | (ef <= a_d08_g3c) %in% TRUE) &
                  (ec >= 0) %in% TRUE & (ec < delai) %in% TRUE)
    }
    W$V("sinistres", "nature_sinistre", 1L) %in% "arret_travail" & t
  })
  cmp_g3b(r, 1L, oracle, FALSE)
}))
x_d07c_ren_g3c <- sim_d07c_ren_g3c(400L)
x_d07c_dos_g3c <- sim_d07c_dos_g3c(400L)
plages_g3c$p <- list("sinistres.date_survenance" = plage_d08_g3c, "evenements.date_effet" = plage_d08_g3c)
x_d08_g3c <- sim_d08_g3c(400L)
plages_g3c$p <- list("famille.date_naissance" = as.numeric(D(c("1999-02-04", "1999-02-16"))))
cat("  G3c, C-G3-2 : (cas, hors (c), égaux, sous (c), contraires, sur-ensemble, inconnus à pertinence vide, inconnus) : D07c rentes",
    bilan_g3b(x_d07c_ren_g3c), "; D07c dossiers", bilan_g3b(x_d07c_dos_g3c), "; D08", bilan_g3b(x_d08_g3c), "\n")
verifier_egal("#105, G3c, C-G3-2 : oracles par énumération (graine 20261128), chemin forcé : D07c rentes 400 cas, D07c dossiers 400 cas, D08 400 cas : hors (c), verdict et index_pertinent identiques ; sous (c) (D07c rentes), aucun verdict contraire, pertinence sur-ensemble ; aucun verdict inconnu à pertinence vide",
              lapply(list(x_d07c_ren_g3c, x_d07c_dos_g3c, x_d08_g3c), function(x) {
                b <- bilan_g3b(x)
                c(b[["egaux"]] == b[["hors_c"]], b[["contraires"]] == 0, b[["sur_ensemble"]] == b[["sous_c"]], b[["vides"]] == 0,
                  b[["hors_c"]] > 0, b[["inconnus"]] > 0)
              }),
              rep(list(rep(TRUE, 6L)), 3L))
# (reprise de l'audit de G3c, m-1) deux contextes de plus pour la comparaison ligne à ligne : code de la
# garantie refusé (lu brut : rente_education, double_effet), seule inconnue, enfant ME1 de 26 ans révolus
# (limite 25) : l'arbre rend NA (code inconnu) ; un critère de complexité qui ignore le code inconnu
# rendrait le verdict brut vrai (écart)
code_g3c <- function(t) {
  par <- data.frame(id_garantie_souscrite = "G2", parametre = "age_limite", valeur = 25, stringsAsFactors = FALSE)
  fam <- data.frame(id_membre = "ME1", id_assure = "AS1", lien = "enfant", date_naissance = D("1999-02-04"), situation = "autre",
                    date_deces = D(NA), id_sinistre = "SI1", stringsAsFactors = FALSE)
  base <- list(garanties_souscrites = data.frame(id_garantie_souscrite = "G2", code_garantie = if (t == "rentes") "rente_education" else "double_effet",
                                                 prolongation_handicap = FALSE, stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO2", id_sinistre = "SI1", id_garantie_souscrite = "G2", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = "SI1", id_assure = "AS1", stringsAsFactors = FALSE), famille = fam, parametres = par,
               rentes = data.frame(id_rente = "RE1", id_dossier = "DO2", id_membre = "ME1", stringsAsFactors = FALSE),
               evenements = evs_g3b(if (t == "rentes") 1L else 0L, id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1",
                                    type = "ouverture_service", date = plage_g3b[1L]))
  if (t == "dossiers") base$rentes <- base$rentes[0L, ]
  ctx <- ctx_g2b(base, list("garanties_souscrites.code_garantie" = 1L), arrete = D(a_g3b))
  as.vector(rapide_force_g3c(function(forcer) env_g3c$.verdict_d07c(ctx, t, list(regle = "atteinte", age = "revolu"), character(0),
                                                                     forcer = forcer)))[1L]
}
code_contextes_g3c <- c(rentes = code_g3c("rentes"), dossiers = code_g3c("dossiers"))
verifier_egal("#105, G3c, C-G3-4 (reprise, m-1) : code de la garantie refusé, seule inconnue : D07c rentes et dossiers inconnus (chemin forcé)",
              code_contextes_g3c, c(rentes = NA, dossiers = NA))
cat("  G3c, C-G3-4 : chemin rapide contre chemin forcé sur les contextes de C-G3-2 :", rapide_g3c$contextes, "contextes,",
    rapide_g3c$lignes, "lignes,", rapide_g3c$ecarts, "écarts\n")
verifier_egal("#105, G3c, C-G3-4 : chemin rapide et chemin forcé sur les 1 200 contextes des oracles de C-G3-2 et les deux contextes du code refusé : verdict et cellules pertinentes identiques ligne à ligne",
              list(rapide_g3c$contextes, rapide_g3c$ecarts), list(1202L, 0L))

# (E-15 (d), exclusivité des versions) RE1, ME1 en deux versions candidates (la seconde sans date de
# saisie, non déterminée à A0) de même verdict (nées en 1990, éteintes) : vrai déterminé, RE1
# détectée ; versions de verdicts différents (la seconde née en 2015) : inconnu, version non
# déterminée pertinente, RE1 écartée (declaration_absente, D03g). Une valeur comparée de la cellule de
# choix lue après la boucle des versions (promesse non forcée de .feuille_choix3()) rendrait le premier
# cas inconnu (mutant détecté)
candidates_g3c <- function(n2) {
  b <- nais("1990-03-01")
  f <- b$famille[c(1L, 1L), ]
  f$date_saisie[2L] <- D(NA)
  f$date_naissance[2L] <- D(n2)
  b$famille <- f
  ctx <- vue_g3b(b, s07, A0)$ctx
  v <- ns$.verdict_d07c(ctx, "rentes", ctx$conventions$limite_age, character(0))
  r <- controler_base(b, A0, s07, cv34)
  list(as.vector(v), gsub("\r", ":", pert_ip(attr(v, "index_pertinent"), 1L)), co34(r, "D07c"), ne34(r, "D07c"))
}
verifier_egal("#105, G3c, E-15 (d) : ME1 en deux versions candidates de même verdict : vrai déterminé, RE1 détectée ; de verdicts différents : inconnu, version non déterminée pertinente, RE1 écartée (declaration_absente)",
              list(candidates_g3c("1990-03-01"), candidates_g3c("2015-03-01")),
              list(list(TRUE, character(0), "rentes exacte RE1", character(0)), list(NA, "famille:2", character(0), "rentes NA declaration_absente")))

# --- C-G3-4 : chemin rapide contre chemin forcé (copie de l'espace de noms où .verdict_d07c() et
# .verdict_d08() ont `forcer` vrai) : bilans identiques (controles, controles_non_executes,
# declarations_requises) sur 48 bases tirées (graine 20261128) : base de référence (ME1 né en 1990,
# éteint), double effet DO4 à un enfant (de()) et à deux enfants (deux_enfants_do4()), rechute
# (d08_34(), délai 60, et sans délai), chacune avec zéro à deux valeurs refusées tirées parmi les
# colonnes de E-15 (b) lues par G3c et, une fois sur trois, une date de saisie absente (ligne non
# déterminée à A0) ; arrêté A ou A0. Témoin de diversité : chaque clé (D07c rentes, D07c dossiers,
# D08) a une ligne détectée ou écartée sur au moins une base ; garde : hors des lignes complexes, une
# lecture brute indéterminée est une erreur interne (copie où le critère de complexité de D08 ne
# retient aucune ligne : sortie EV3 non déterminée à A0, lecture brute inconnue)
env_force_g3c <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_force_g3c
  assign(nom, g0, envir = env_force_g3c)
}
for (f in c(".verdict_d07c", ".verdict_d08")) {
  g0 <- get(f, envir = env_force_g3c); formals(g0)$forcer <- TRUE; assign(f, g0, envir = env_force_g3c)
}
inj_g3c <- list(c("famille", "lien", "zzz"), c("famille", "date_naissance", "1850-01-01"), c("famille", "situation", "zzz"),
                c("famille", "date_deces", "2090-01-01"), c("garanties_souscrites", "code_garantie", "zzz"), c("parametres", "valeur", "-1"),
                c("evenements", "type_evenement", "zzz"), c("evenements", "date_effet", "1850-01-01"), c("evenements", "motif", "zzz"),
                c("sinistres", "nature_sinistre", "zzz"), c("sinistres", "date_survenance", "1850-01-01"))
saisies_g3c <- list(c("evenements", "date_saisie"), c("sinistres", "date_saisie"), c("famille", "date_saisie"), c("rentes", "date_saisie"),
                    c("dossiers", "date_ouverture"))
bases_g3c <- list(nais("1990-03-01"), de("1999-03-01"), de("2010-03-01", clos = TRUE), deux_enfants_do4("1999-03-01"), d08_34(),
                  d08_34(delai = NA), d08_34(delai = 45))
tires_g3c <- avec_graine_g3c(lapply(seq_len(48L), function(k) {
  b <- bases_g3c[[sample.int(length(bases_g3c), 1L)]]
  for (q in seq_len(sample(0:2, 1L))) {
    z <- inj_g3c[[sample.int(length(inj_g3c), 1L)]]
    x <- b[[z[1L]]][[z[2L]]]; i <- sample.int(length(x), 1L)
    b[[z[1L]]][[z[2L]]][i] <- if (inherits(x, "Date")) D(z[3L]) else if (is.numeric(x)) as.numeric(z[3L]) else z[3L]
  }
  if (runif(1L) < 1 / 3) {
    z <- saisies_g3c[[sample.int(length(saisies_g3c), 1L)]]
    b[[z[1L]]][[z[2L]]][sample.int(nrow(b[[z[1L]]]), 1L)] <- D(NA)
  }
  list(b = b, arrete = if (runif(1L) < 0.4) A0 else A)
}))
bilan_force_g3c <- function(f, x) {
  r <- tryCatch(f(x$b, x$arrete, s07, cv("atteinte")), error = function(e) conditionMessage(e))
  if (is.character(r)) r else list(r$controles, r$controles_non_executes, r$declarations_requises)
}
rapides_g3c <- lapply(tires_g3c, function(x) bilan_force_g3c(ns$controler_base, x))
forces_g3c <- lapply(tires_g3c, function(x) bilan_force_g3c(env_force_g3c$controler_base, x))
touchees_g3c <- vapply(c("D07c rentes", "D07c dossiers", "D08 sinistres"), function(k) {
  m <- strsplit(k, " ")[[1L]]
  sum(vapply(forces_g3c, function(r) is.list(r) && (any(r[[1L]]$code == m[1L] & r[[1L]]$table == m[2L]) ||
                                                     any(r[[2L]]$code == m[1L] & r[[2L]]$table == m[2L] &
                                                           !(r[[2L]]$cause %in% c("declaration_absente", "parametre_non_defini")))), NA))
}, 0L)
garde_g3c <- local({
  env <- new.env(parent = ns)
  for (nom in ls(ns, all.names = TRUE)) {
    g0 <- get(nom, envir = ns)
    if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env
    assign(nom, g0, envir = env)
  }
  g0 <- env$.verdict_d08
  body(g0) <- parse(text = sub("complexe <- ctx$retenu$sinistres & (forcer | complexe)", "complexe <- ctx$retenu$sinistres & forcer",
                               paste(deparse(body(g0), width.cutoff = 500L), collapse = "\n"), fixed = TRUE))[[1L]]
  env$.verdict_d08 <- g0
  b <- within(d08_34(), evenements$date_saisie[3L] <- D(NA))
  garde <- function(f) tryCatch({ f(b, A0, s07, cv("atteinte")); "aucune" },
                                error = function(e) if (grepl("D08 : lecture brute ind", conditionMessage(e))) "erreur interne" else conditionMessage(e))
  c(garde(env$controler_base), garde(controler_base), ne34(controler_base(b, A0, s07, cv("atteinte")), "D08"))
})
# (reprise de l'audit de G3c, m-2) garde de D07c, symétrique : critère de complexité neutralisé, DO4 (double
# effet) dont l'enfant ME1 est non déterminé à A0 (sans date de saisie) : lecture brute inconnue, erreur
# interne ; la règle exacte écarte DO4 (declaration_absente)
garde_d07c_g3c <- local({
  env <- new.env(parent = ns)
  for (nom in ls(ns, all.names = TRUE)) {
    g0 <- get(nom, envir = ns)
    if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env
    assign(nom, g0, envir = env)
  }
  g0 <- env$.verdict_d07c
  body(g0) <- parse(text = sub("complexe <- ctx$retenu[[t]] & (forcer | complexe)", "complexe <- ctx$retenu[[t]] & forcer",
                               paste(deparse(body(g0), width.cutoff = 500L), collapse = "\n"), fixed = TRUE))[[1L]]
  env$.verdict_d07c <- g0
  b <- within(de("1999-03-01"), famille$date_saisie[1L] <- D(NA))
  garde <- function(f) tryCatch({ f(b, A0, s07, cv("atteinte")); "aucune" },
                                error = function(e) if (grepl("D07c : lecture brute ind", conditionMessage(e))) "erreur interne" else conditionMessage(e))
  c(garde(env$controler_base), garde(controler_base), ne34(controler_base(b, A0, s07, cv("atteinte")), "D07c"))
})
verifier_egal("#105, G3c, C-G3-4 (reprise, m-2) : garde de D07c : critère de complexité neutralisé sous un enfant non déterminé : erreur interne ; règle exacte : DO4 écarté",
              garde_d07c_g3c, c("erreur interne", "aucune", "dossiers NA declaration_absente"))
cat("  G3c, C-G3-4 : bases où chaque clé a une ligne détectée ou écartée :", paste(names(touchees_g3c), touchees_g3c, collapse = ", "), "\n")
verifier_egal("#105, G3c, C-G3-4 : chemin rapide et chemin forcé, 48 bases tirées (graine 20261128) : bilans identiques, aucune erreur ; chaque clé de G3c touchée ; garde : critère de complexité de D08 neutralisé sous une sortie non déterminée : erreur interne",
              list(identical(rapides_g3c, forces_g3c), sum(vapply(rapides_g3c, is.character, NA)), all(touchees_g3c > 0L), garde_g3c),
              list(TRUE, 0L, TRUE, c("erreur interne", "aucune", "sinistres NA declaration_absente")))

# --- C-G3-5 : invariance à l'ordre des lignes, en mode exact et au budget faible (40, copie de
# l'espace de noms env_e14) : limite age_limite de GS3 refusée (ME1 né en 1990), naissance de ME1
# refusée sur DO4 à deux enfants, date d'effet de la sortie EV3 refusée, code de GS2 refusé (rechute),
# type refusé d'une clôture de DO4 à A0 ; bilan identique après inversion des lignes et après une
# permutation tirée (graine 131), à A0 et à A
bases_ordre_g3c <- list(within(nais("1990-03-01"), parametres$valeur[6L] <- -1),
                        within(deux_enfants_do4("1999-03-01"), famille$date_naissance[1L] <- D("1850-01-01")),
                        within(d08_34(), evenements$date_effet[3L] <- D("1850-01-01")),
                        within(d08_34(), garanties_souscrites$code_garantie[2L] <- "zzz"),
                        within(de("1999-03-01", clos = TRUE), evenements$type_evenement[7L] <- "zzz"))
ordre_g3c <- function(f) lapply(bases_ordre_g3c, function(b) vapply(list(A0, A), function(a) {
  g <- function(x) f(x, a, s07, cv("atteinte"))
  r <- g(b)
  identical(g(inverser_lignes(b)), r) && identical(g(melanger_lignes(b, 131L)), r)
}, NA))
ordre_exact_g3c <- ordre_g3c(controler_base)
ordre_faible_g3c <- avec_budget_e14(40, list(ordre_g3c(env_e14$controler_base), etat_e14()), env = env_e14)
verifier_egal("#105, G3c, C-G3-5 : cinq bases à refus de G3c : bilan identique après inversion et après une permutation tirée (graine 131), à A0 et à A, en mode exact et au budget 40 (des arbres approchés)",
              list(ordre_exact_g3c, ordre_faible_g3c[[1L]], ordre_faible_g3c[[2L]][["approche"]] > 0L),
              list(rep(list(c(TRUE, TRUE)), 5L), rep(list(c(TRUE, TRUE)), 5L), TRUE))
cat("  G3c, C-G3-5 : arbres évalués / approchés au budget 40 :", paste(ordre_faible_g3c[[2L]], collapse = " / "), "\n")

# --- C-G3-6 : invariance à la valeur brute, valeurs discriminantes (comme en G3b) : refus injecté
# dans ctx$refus_valeur (hors_domaine) sur une cellule lue par G3c, puis deux valeurs brutes dont la
# lecture brute (.verdict_d07c_brut(), .verdict_d08_brut()) donne deux verdicts différents, à A :
# verdict et index_pertinent du noyau de Kleene identiques (mutant « valeur lue brute » détecté).
# Cas : naissance de ME1 (1990, 2015), limite age_limite de GS3 (26, 40), lien (enfant, conjoint),
# situation de ME1 sous age_limite_etudes 40 (autre, scolarise), décès de ME1 (absent, 2020),
# prolongation_handicap de GS3 sous la situation handicape (FALSE, TRUE) ; code de GS5 du double effet
# (double_effet, deces), type de la clôture EV9 (cloture_dossier, rechute) ; délai de GS2 (60, 30),
# motif de la sortie EV3 (reprise_travail, fin_droits), nature de SI2 (arret_travail, deces),
# survenance de SI3 (2024-10-15, 2024-08-15), code de GS2 (incapacite, deces)
noyaux_g3c <- list(
  d07c_r = function(ctx) list(ns$.verdict_d07c(ctx, "rentes", ctx$conventions$limite_age, character(0)),
                              ns$.verdict_d07c_brut(ctx, "rentes", ctx$conventions$limite_age)),
  d07c_d = function(ctx) list(ns$.verdict_d07c(ctx, "dossiers", ctx$conventions$limite_age, character(0)),
                              ns$.verdict_d07c_brut(ctx, "dossiers", ctx$conventions$limite_age)),
  d08 = function(ctx) list(ns$.verdict_d08(ctx, character(0)), ns$.verdict_d08_brut(ctx)))
inv_brut_g3c <- function(b, t, c1, l, valeurs, noyau, s = s34(1000)) {
  ctx <- vue_g3b(b, s)$ctx
  ctx$refus_valeur[[t]][[c1]] <- c(ctx$refus_valeur[[t]][[c1]], list(list(code = "hors_domaine", lignes = l)))
  out <- lapply(valeurs, function(x) {
    ctx$base[[t]][[c1]][l] <- x
    for (nm in grep("^(service|parametre_garantie)", ls(ctx), value = TRUE)) rm(list = nm, envir = ctx)
    r <- noyaux_g3c[[noyau]](ctx)
    list(kleene = list(as.vector(r[[1L]]), attr(r[[1L]], "index_pertinent")), brut = as.vector(r[[2L]]))
  })
  c(kleene = identical(out[[1L]]$kleene, out[[2L]]$kleene), brut = !identical(out[[1L]]$brut, out[[2L]]$brut))
}
etudes_re1_g3c <- within(nais("1990-03-01"), parametres <- rbind(parametres, tab("parametres", id_garantie_souscrite = "GS3",
                                                                                   parametre = "age_limite_etudes", valeur = 40)))
inv_g3c <- list(
  inv_brut_g3c(nais("1990-03-01"), "famille", "date_naissance", 1L, list(D("1990-03-01"), D("2015-03-01")), "d07c_r"),
  inv_brut_g3c(nais("1990-03-01"), "parametres", "valeur", 6L, list(26, 40), "d07c_r"),
  inv_brut_g3c(nais("1990-03-01"), "famille", "lien", 1L, list("enfant", "conjoint"), "d07c_r"),
  inv_brut_g3c(etudes_re1_g3c, "famille", "situation", 1L, list("autre", "scolarise"), "d07c_r"),
  inv_brut_g3c(nais("1990-03-01"), "famille", "date_deces", 1L, list(D(NA), D("2020-01-01")), "d07c_r"),
  inv_brut_g3c(within(nais("1990-03-01"), famille$situation <- "handicape"), "garanties_souscrites", "prolongation_handicap", 3L,
               list(FALSE, TRUE), "d07c_r"),
  inv_brut_g3c(de("1999-03-01"), "garanties_souscrites", "code_garantie", 5L, list("double_effet", "deces"), "d07c_d"),
  inv_brut_g3c(de("1999-03-01", clos = TRUE), "evenements", "type_evenement", 7L, list("cloture_dossier", "rechute"), "d07c_d"),
  inv_brut_g3c(d08_34(), "parametres", "valeur", 9L, list(60, 30), "d08"),
  inv_brut_g3c(d08_34(), "evenements", "motif", 3L, list("reprise_travail", "fin_droits"), "d08"),
  inv_brut_g3c(d08_34(), "sinistres", "nature_sinistre", 2L, list("arret_travail", "deces"), "d08"),
  inv_brut_g3c(d08_34(), "sinistres", "date_survenance", 3L, list(D("2024-10-15"), D("2024-08-15")), "d08"),
  inv_brut_g3c(d08_34(), "garanties_souscrites", "code_garantie", 2L, list("incapacite", "deces"), "d08"))
verifier_egal("#105, G3c, C-G3-6 : invariance à la valeur brute, treize cas discriminants (naissance, limite, lien, situation, décès, prolongation_handicap, code, type ; délai, motif, nature, survenance, code ; D07c, D08) : noyau de Kleene identique sous les deux valeurs brutes ; lecture brute différente (mutant détecté)",
              inv_g3c, rep(list(c(kleene = TRUE, brut = TRUE)), 13L))

# --- C-G3-7 : défaut corrigé (E-15 (c)) : la lecture brute de D07c sur rentes lisait brut le type
# refusé d'un événement retenu (.statut_service()) : EV11 de RE1 de type « xyz » (hors_domaine), ME1
# né en 1990 (éteint) : la lecture brute rend RE1 non éteinte, détectée ; le noyau de Kleene rend le
# statut inconnu, EV11 pertinente (type), RE1 écartée par D07c, cause hors_domaine. Avant (45f1ec0,
# mode bloquee) : D07c bloquée sur rentes et dossiers, cause hors_domaine, aucune détection ; témoin
# sans EV11 : RE1 détectée
m_g3c <- function(b) {
  ctx <- vue_g3b(b)$ctx
  v <- ns$.verdict_d07c(ctx, "rentes", ctx$conventions$limite_age, character(0))
  r <- controler_base(b, A, s07, cv34)
  list(as.vector(v)[1L], gsub("\r", ":", pert_ip(attr(v, "index_pertinent"), 1L)),
       as.vector(ns$.verdict_d07c_brut(ctx, "rentes", ctx$conventions$limite_age))[1L], ne34(r, "D07c"), co34(r, "D07c"))
}
verifier_egal("#105, G3c, C-G3-7 : EV11 de RE1 de type refusé (xyz), ME1 éteint : statut inconnu, EV11 pertinente, lecture brute vraie (défaut corrigé) ; RE1 écartée par D07c (hors_domaine), aucune détection ; témoin sans EV11 : RE1 détectée",
              list(m_g3c(ev_g3b(nais("1990-03-01"), "xyz", "2026-01-01")), co34(controler_base(nais("1990-03-01"), A, s07, cv34), "D07c")),
              list(list(NA, "evenements.type_evenement:7", TRUE, "rentes NA hors_domaine", character(0)), "rentes exacte RE1"))

# --- C-G3-8 (e) : paramètre non déterminable sous un refus de valeur (E-6 étendu, E-15 (e)). D07c,
# RE1 (ME1 né en 1990, 36 ans) : age_limite de GS3 refusée (-1, D09) seule (K = {u}) : limite
# indéterminée, RE1 écartée (D09), aucune ligne parametre_non_defini ; K = {26, u} (paliers 0-17 et
# 18-120) : de même ; K = {25, 26, u} (trois paliers) : deux valeurs connues distinctes, limite non
# définie : parametre_non_defini, RE1 non détectée, non écartée ; ME1 né en 2015 (11 ans) sous K = {26,
# u} : non éteinte quelle que soit u (u = 26 : sous la limite ; sinon non définie), ni écartée ni
# ligne. D08, SI3 (écart 44) : délai de GS2 refusé seul (-5, D09) : SI3 écarté (D09), aucune ligne ;
# K = {44, 60, u} (trois paliers) : parametre_non_defini, SI3 non détecté ; code de GS2 refusé (zzz) :
# SI3 écarté (hors_domaine ; le délai 60 détecte la paire sous le code incapacite, K est vide sous un
# autre code), une ligne par clé (hors_domaine, rang 3, avant parametre_non_defini) ; même refus, SI3
# survenu 70 jours après la sortie : non détecté sous tout code, mais K possiblement vide (lecture
# existentielle de « peut décider ») : parametre_non_defini. Avant (45f1ec0, mode bloquee) : règle
# bloquée dans chaque cas, D09 (D07c : sur rentes et dossiers) ou hors_domaine
paliers_g3c <- function(b, gs, nom, valeurs) {
  b$parametres <- b$parametres[!(b$parametres$id_garantie_souscrite == gs & b$parametres$parametre == nom), ]
  bornes <- list(c(0L, 17L), c(18L, 50L), c(51L, 120L))[seq_along(valeurs)]
  if (length(valeurs) == 2L) bornes <- list(c(0L, 17L), c(18L, 120L))
  b$parametres <- rbind(b$parametres, tab("parametres", id_garantie_souscrite = gs, parametre = nom, age_min = vapply(bornes, `[`, 0L, 1L),
                                          age_max = vapply(bornes, `[`, 0L, 2L), valeur = valeurs))
  b
}
e_g3c <- function(b, code) {
  r <- controler_base(b, A, s07, cv34)
  list(co34(r, code), ne34(r, code))
}
verifier_egal("#105, G3c, C-G3-8 (e) : D07c, age_limite refusée seule, avec 26, avec 25 et 26 (paliers), enfant jeune sous {26, u} ; D08, délai refusé seul, avec 44 et 60, code de la garantie refusé (écart 44, puis 70) : écartée (D09) sans ligne ; écartée sans ligne ; parametre_non_defini ; rien ; écarté (D09) ; parametre_non_defini ; écarté (hors_domaine) ; parametre_non_defini",
              list(e_g3c(paliers_g3c(nais("1990-03-01"), "GS3", "age_limite", -1), "D07c"),
                   e_g3c(paliers_g3c(nais("1990-03-01"), "GS3", "age_limite", c(26, -1)), "D07c"),
                   e_g3c(paliers_g3c(nais("1990-03-01"), "GS3", "age_limite", c(25, 26, -1)), "D07c"),
                   e_g3c(paliers_g3c(nais("2015-03-01"), "GS3", "age_limite", c(26, -1)), "D07c"),
                   e_g3c(paliers_g3c(d08_34(), "GS2", "delai_rechute_jours", -5), "D08"),
                   e_g3c(paliers_g3c(d08_34(), "GS2", "delai_rechute_jours", c(44, 60, -5)), "D08"),
                   e_g3c(within(d08_34(), garanties_souscrites$code_garantie[2L] <- "zzz"), "D08"),
                   e_g3c(within(d08_34("2024-11-10"), garanties_souscrites$code_garantie[2L] <- "zzz"), "D08")),
              list(list(character(0), "rentes NA D09"), list(character(0), "rentes NA D09"),
                   list(character(0), "rentes NA parametre_non_defini"), list(character(0), character(0)),
                   list(character(0), "sinistres NA D09"), list(character(0), "sinistres NA parametre_non_defini"),
                   list(character(0), "sinistres NA hors_domaine"), list(character(0), "sinistres NA parametre_non_defini")))

# --- C-G3-8 (e), lignes non déterminées sans refus (reprise de l'audit de G3c, M-1 ; avis d'actuary :
# « peut décider » se lit de façon existentielle sur la présence des lignes non déterminées, E-15 (b) et
# (e)), à A0 : D08, délai absent, sortie EV3 sans date de saisie (seule ligne non déterminée) : SI3 de
# verdict faux (aucun délai défini dans aucun monde, index_pertinent vide), parametre_non_defini (avant,
# 45f1ec0 : SI3 écarté, declaration_absente) ; D07c dossiers, age_limite absente de GS5 : ME1 seul membre,
# sans date de saisie (membre non déterminé), ou ME1 retenu conjoint et une seconde version, enfant, non
# déterminée : parametre_non_defini (avant : rien) ; D07c rentes, age_limite absente de GS3, événements de
# RE1 sans date de saisie (RE1 retenue, statut de service possiblement non éteint) : parametre_non_defini
# (avant : rien) ; RE1 elle-même non déterminée : rien (population des rentes : lignes retenues seulement,
# réserve D1 d'actuary)
nd_g3c <- function(b, code) {
  r <- controler_base(b, A0, s07, cv("atteinte"))
  x <- r$controles_non_executes
  x <- x[x$code == code & x$table != "evenements", , drop = FALSE]
  list(co34(r, code), paste(x$table, x$cause))
}
b_d08_nd_g3c <- within(d08_34(delai = NA), evenements$date_saisie[3L] <- D(NA))
v_d08_nd_g3c <- local({
  ctx <- vue_g3b(b_d08_nd_g3c, s34(1000), A0)$ctx
  x <- ns$.verdict_d08(ctx, character(0))
  list(as.vector(x)[3L], attr(x, "index_pertinent"))
})
de_conj_g3c <- de("1999-03-01", limites = c(age_limite_conjoint = 65))
verifier_egal("#105, G3c, C-G3-8 (e), lignes non déterminées sans refus, à A0 : D08, sortie non déterminée, délai absent : SI3 faux, index_pertinent vide, parametre_non_defini ; D07c dossiers, membre non déterminé, puis version non déterminée : parametre_non_defini ; D07c rentes, événements de RE1 non déterminés : parametre_non_defini ; RE1 non déterminée : rien",
              list(v_d08_nd_g3c, nd_g3c(b_d08_nd_g3c, "D08"),
                   nd_g3c(within(de_conj_g3c, famille$date_saisie[1L] <- D(NA)), "D07c"),
                   nd_g3c(within(de_conj_g3c, { famille$lien[1L] <- "conjoint"; famille$situation[1L] <- NA
                     famille <- rbind(famille, transform(famille[1L, ], lien = "enfant", date_saisie = D(NA))) }), "D07c"),
                   nd_g3c(within(sans_limite_re1, evenements$date_saisie[evenements$id_rente %in% "RE1"] <- D(NA)), "D07c"),
                   nd_g3c(within(sans_limite_re1, rentes$date_saisie[1L] <- D(NA)), "D07c")),
              list(list(FALSE, list()), list(character(0), "sinistres parametre_non_defini"),
                   list(character(0), "dossiers parametre_non_defini"),
                   list(character(0), c("dossiers parametre_non_defini", "rentes declaration_absente")),
                   list(character(0), "rentes parametre_non_defini"), list(character(0), character(0))))

# --- C-G3-8 (f) : D07c sans conventions$limite_age, ligne candidate lue de façon existentielle (E-15
# (f)) : code de GS3 (garantie de RE1) refusé : RE1 candidate possible, declaration_absente seule sur
# rentes et dossiers, exigences (avant, 45f1ec0 : cause hors_domaine sur les deux tables) ; sans
# candidat (GS3 rente_conjoint), code de GS4 (garantie décès de CT2, d'aucune rente ni d'aucun
# dossier) refusé : aucune ligne candidate, ni ligne ni exigence (avant : toute ligne candidate,
# exigences, hors_domaine) ; lien de ME1 refusé (colonne de la branche déclarée, valeur) : seule
# declaration_absente (avant : hors_domaine)
f_g3c <- function(b) {
  r <- controler_base(b, A, s07)
  list(sort(ne34(r, "D07c")[!grepl("^evenements", ne34(r, "D07c"))]), rq34(r, "D07c"))
}
exige_g3c <- c("conventions limite_age$age revolu;millesime NA", "conventions limite_age$regle atteinte;depassement NA")
verifier_egal("#105, G3c, C-G3-8 (f) : D07c sans limite_age : code de GS3 refusé : declaration_absente seule et exigences ; sans candidat, code de GS4 refusé : ni ligne ni exigence ; lien de ME1 refusé : declaration_absente seule",
              list(f_g3c(within(base_ref, garanties_souscrites$code_garantie[3L] <- "zzz")),
                   f_g3c(within(sans_candidat, garanties_souscrites$code_garantie[4L] <- "zzz")),
                   f_g3c(within(base_ref, famille$lien[1L] <- "zzz"))),
              list(list(c("dossiers NA declaration_absente", "rentes NA declaration_absente"), exige_g3c), list(character(0), character(0)),
                   list(c("dossiers NA declaration_absente", "rentes NA declaration_absente"), exige_g3c)))

# --- Charge (E-14) : DO4 (double effet) à dix enfants de AS1 nés de 1990 à 1999 (situation autre), dont
# quatre de naissance refusée (1850-01-01, D02c), age_limite de GS5 refusée (-1) : un arbre, verdict
# inconnu, DO4 écarté ; rechute : SI3 face à 120 sorties reprise_travail retenues de SI2 (EV3 de motif
# fin_droits), d'effet du 2024-07-01 au 2024-07-30 (écart de 77 à 106 jours), dont quatre de date
# d'effet refusée, délai 60 : un arbre, SI3 écarté ; au budget B : nombre d'arbres évalués et approchés,
# plus grand W (≤ B) et w_inf, verdicts ; temps à titre d'information
charge_g3c <- function(b, code) {
  t0 <- proc.time()[["elapsed"]]
  x <- avec_budget_e14(B_e14, {
    r <- env_e14$controler_base(b, A, s07, cv("atteinte"))
    list(ne34(r, code), co34(r, code), etat_e14(), journal_e14$w <= B_e14, journal_e14$w, journal_e14$w_inf)
  }, env = env_e14)
  c(x, temps = round(proc.time()[["elapsed"]] - t0, 1))
}
b10_g3c <- local({
  b <- de("1999-03-01", sit = "autre")
  f <- b$famille[rep(1L, 10L), ]
  f$id_membre <- sprintf("ME%02d", 1:10)
  f$date_naissance <- D(sprintf("%d-03-01", 1990:1999))
  f$date_naissance[c(2L, 4L, 6L, 8L)] <- D("1850-01-01")
  b$famille <- f
  b$parametres$valeur[b$parametres$id_garantie_souscrite == "GS5" & b$parametres$parametre == "age_limite"] <- -1
  b
})
b120_g3c <- local({
  b <- d08_34()
  e <- b$evenements[rep(3L, 120L), ]
  b$evenements$motif[3L] <- "fin_droits"
  e$id_evenement <- sprintf("EM%03d", 1:120)
  e$date_effet <- D("2024-07-01") + (0:119) %% 30
  e$date_effet[c(10L, 50L, 90L, 120L)] <- D("1850-01-01")
  b$evenements <- rbind(b$evenements, e)
  b
})
charge_10_g3c <- charge_g3c(b10_g3c, "D07c")
charge_120_g3c <- charge_g3c(b120_g3c, "D08")
cat("  G3c, charge : DO4 à 10 enfants, 5 cellules refusées : arbres", paste(charge_10_g3c[[3L]], collapse = " / "), ", W", charge_10_g3c[[5L]],
    ", w_inf", charge_10_g3c[[6L]], ",", charge_10_g3c$temps, "s ; 120 sorties, 4 dates refusées : arbres",
    paste(charge_120_g3c[[3L]], collapse = " / "), ", W", charge_120_g3c[[5L]], ", w_inf", charge_120_g3c[[6L]], ",", charge_120_g3c$temps, "s\n")
verifier_egal("#105, G3c, charge (E-14) : DO4 à dix enfants, 5 cellules refusées : DO4 écarté par D07c (D02c), 24 arbres (huit du contrôle dossier_rente_non_ouvert depuis #315), aucun approché, W = w_inf = 2 280 960 ≤ B ; 120 sorties, 4 dates refusées : SI3 écarté par D08 (D02c), 10 arbres, aucun approché, W = w_inf = 765 ≤ B",
              list(unname(charge_10_g3c[1:6]), unname(charge_120_g3c[1:6])),
              list(list("dossiers NA D02c", character(0), c(n = 24L, approche = 0L), TRUE, 2280960, 2280960),
                   list("sinistres NA D02c", character(0), c(n = 10L, approche = 0L), TRUE, 765, 765)))

section("donnees : lignes de visibilité non déterminée du paramètre (P), D07c et D08 (#125, M814, M829 ; spécification donnees, erratum 1.9.7, E-17)")
# Témoins d'actuary (spécification de #125, § 1 ; lecture (A) de « sinistre écarté », M829). D08 :
# SI3 (arret_travail de AS1) survenu 44 jours après la sortie reprise_travail EV3 de SI2 (sauf
# mention), délai 60 de GS2 (incapacite, dossier DO3 de SI2) ; DO5 (SI2, GS6 incapacite, collège
# cadres, délai d5) ajouté par avec_do5_125() ; dossier non déterminé : sans date d'ouverture (D03g
# non déclarée) ; garantie non déterminée : sans date d'effet sous D03i conserver (cons_125). D07c :
# age_limite 26 de GS3 (RE1, ME1) et de GS5 (DO4, de()) ; arrêté A0.
cons_125 <- c(s34(1000), list(exclusions = data.frame(motif = "D03i", famille = ns$FAMILLES_CALCUL, action = "conserver",
                                                      stringsAsFactors = FALSE)))
avec_do5_125 <- function(b, d5, o5 = D("2024-03-08")) {
  g <- b$garanties_souscrites[2L, ]; g$id_garantie_souscrite <- "GS6"; g$college <- "cadres"
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  b$parametres <- rbind(b$parametres, tab("parametres", id_garantie_souscrite = "GS6", parametre = c("franchise_jours", "delai_rechute_jours"),
                                          valeur = c(90, d5)))
  b$dossiers <- rbind(b$dossiers, tab("dossiers", id_dossier = "DO5", id_sinistre = "SI2", id_garantie_souscrite = "GS6", date_ouverture = o5))
  a2 <- b$affiliations[1L, ]; a2$id_affiliation <- "AF2"; a2$college <- "cadres"; b$affiliations <- rbind(b$affiliations, a2)
  b
}
nd_do3_125 <- function(b) within(b, dossiers$date_ouverture[3L] <- D(NA))
nd_gs_125 <- function(b, w) { b$garanties_souscrites$date_effet[w] <- D(NA); b }
# constats, lignes non exécutées, verdict du noyau et index_pertinent (« table:ligne ») d'un témoin
pr_125 <- function(b, code, s = s34(1000), t = if (code == "D08") "sinistres" else "rentes", a = A0) {
  r <- controler_base(b, a, s, cv34)
  ctx <- vue_g3b(b, s, a)$ctx
  v <- if (code == "D08") ns$.verdict_d08(ctx, character(0)) else ns$.verdict_d07c(ctx, t, ctx$conventions$limite_age, character(0))
  ip <- attr(v, "index_pertinent")
  x <- r$controles_non_executes
  list(co34(r, code), paste(x$table, x$colonne, x$cause)[x$code == code & x$table == t], as.vector(v),
       gsub("\r", ":", unlist(lapply(seq_along(v), function(l) pert_ip(ip, l)))))
}
# --- C125-1 (D08, problème 1) : DO3 seul dossier incapacite de SI2, non déterminé (T1) : SI3 de verdict
# inconnu (DO3 présent : délai 60, écart 44, paire détectée ; absent : aucune ligne, délai non défini,
# verdict faux), écarté, cause (γ) de DO3 (declaration_absente, D03g), index_pertinent {dossiers : 3} ;
# une seule rangée D08, aucune détection (avant, 011c892 : parametre_non_defini, verdict faux)
verifier_egal("#125, C125-1 : D08, DO3 non déterminé seul (T1) : SI3 inconnu, écarté (declaration_absente), index_pertinent dossiers:3, aucune détection",
              pr_125(nd_do3_125(d08_34()), "D08"),
              list(character(0), "sinistres NA declaration_absente", c(FALSE, FALSE, NA), "dossiers:3"))
# --- C125-2 (D08, garantie non déterminée) : DO3 retenu, GS2 sans date d'effet sous D03i conserver
# (C3) : écarté, cause D03i, index_pertinent {garanties_souscrites : 2} (une cellule par garantie,
# non par ligne de parametres)
verifier_egal("#125, C125-2 : D08, GS2 non déterminée (C3, D03i conserver) : SI3 écarté (D03i), index_pertinent garanties_souscrites:2",
              pr_125(nd_gs_125(d08_34(), 2L), "D08", cons_125),
              list(character(0), "sinistres NA D03i", c(FALSE, FALSE, NA), "garanties_souscrites:2"))
# --- C125-3 (D08, problème 2) : K = {60} (DO3 retenu), P = {30} (DO5 non déterminé), écart 44 (T2) ;
# K = {30} (DO5 retenu), P = {60} (DO3 non déterminé), écart 20 (T2d) : délai non défini quand
# l'élément non déterminé est présent, détecté sinon : écarté (declaration_absente), aucune détection
# (avant : détecté)
verifier_egal("#125, C125-3 : D08, K = {60} et P = {30}, écart 44 (T2) ; K = {30} et P = {60}, écart 20 (T2d) : SI3 écarté (declaration_absente), index_pertinent dossiers, aucune détection",
              list(pr_125(avec_do5_125(d08_34(), 30, D(NA)), "D08"), pr_125(nd_do3_125(avec_do5_125(d08_34("2024-09-21"), 30)), "D08")),
              list(list(character(0), "sinistres NA declaration_absente", c(FALSE, FALSE, NA), "dossiers:4"),
                   list(character(0), "sinistres NA declaration_absente", c(FALSE, FALSE, NA), "dossiers:3")))
# --- C125-4 (P ⊆ {d}) : K = {60} (DO3), P = {60} (DO5 non déterminé), écart 44 (T2c) : délai 60 dans
# toute affectation, SI3 détecté, aucune rangée D08
verifier_egal("#125, C125-4 : D08, K = {60} et P = {60} (T2c) : SI3 détecté, aucune rangée D08",
              pr_125(avec_do5_125(d08_34(), 60, D(NA)), "D08"),
              list("sinistres presomptive SI3", character(0), c(FALSE, FALSE, TRUE), character(0)))
# --- C125-5 (avis, lecture (A), E-17 (c)) : K et P vides (T1c, sans délai) et K = {60, 30} (T2e, DO3 et
# DO5 retenus) : parametre_non_defini ; K vide et P = {60}, écart 70 (T1b) et K = {30} retenu, P = {60},
# écart 44 (T2b) : verdict faux dans toute affectation, ni rangée ni détection (avant : T1b
# parametre_non_defini)
verifier_egal("#125, C125-5 : D08, avis : K et P vides (T1c), K = {60, 30} (T2e) : parametre_non_defini ; K vide et P = {60}, écart 70 (T1b), K = {30} et P = {60}, écart 44 (T2b) : ni rangée ni détection",
              lapply(list(nd_do3_125(d08_34(delai = NA)), avec_do5_125(d08_34(), 30), nd_do3_125(d08_34("2024-11-10")),
                          nd_do3_125(avec_do5_125(d08_34(), 30))), function(b) pr_125(b, "D08")[1:2]),
              list(list(character(0), "sinistres NA parametre_non_defini"), list(character(0), "sinistres NA parametre_non_defini"),
                   list(character(0), character(0)), list(character(0), character(0))))
# --- C125-6 (D07c rentes) : GS3 non déterminée (D03i conserver), age_limite 26, ME1 né en 1990 (T3) :
# limite définie si GS3 présente (RE1 éteinte), non définie sinon : RE1 inconnue, écartée (D03i),
# index_pertinent {garanties_souscrites : 3} ; ME1 né en 2015 (T3b) : non éteinte dans toute
# affectation, ni rangée ; age_limite {26, 30} en paliers (T5) : les deux lignes présentes ensemble
# (cellule partagée), limite ambiguë ou absente, ni rangée (avant : parametre_non_defini dans les
# trois cas)
verifier_egal("#125, C125-6 : D07c rentes, GS3 non déterminée : ME1 de 35 ans (T3) : RE1 écartée (D03i), index_pertinent garanties_souscrites:3 ; ME1 de 10 ans (T3b), paliers {26, 30} (T5) : ni rangée",
              list(pr_125(nd_gs_125(nais("1990-03-01"), 3L), "D07c", cons_125),
                   pr_125(nd_gs_125(nais("2015-03-01"), 3L), "D07c", cons_125)[1:2],
                   pr_125(nd_gs_125(paliers_g3c(nais("1990-03-01"), "GS3", "age_limite", c(26, 30)), 3L), "D07c", cons_125)[1:2]),
              list(list(character(0), "rentes NA D03i", NA, "garanties_souscrites:3"), list(character(0), character(0)),
                   list(character(0), character(0))))
# --- C125-7 (D07c dossiers) : GS5 (double_effet de DO4) non déterminée, ME1 né en 1999 (T4) : DO4
# écarté (D03i) ; RE1 reste détectée sur rentes
verifier_egal("#125, C125-7 : D07c dossiers, GS5 non déterminée (T4) : DO4 écarté (D03i), RE1 détectée",
              local({ x <- pr_125(nd_gs_125(de("1999-03-01"), 5L), "D07c", cons_125, "dossiers"); x[[3L]] <- x[[3L]][4L]; x }),
              list("rentes exacte RE1", "dossiers NA D03i", NA, "garanties_souscrites:5"))
# --- C125-8 (lignes invisibles de façon déterminée, E-17 (e), inchangé) : GS3 d'effet 2026-01-01 (C1,
# D07c rentes), GS2 d'effet 2025-12-01 (C2) et DO3 ouvert le 2025-08-01 (C4) (D08) : K et P vides,
# parametre_non_defini
verifier_egal("#125, C125-8 : garantie ou dossier invisibles de façon déterminée (C1, C2, C4) : parametre_non_defini, inchangé",
              list(pr_125(within(nais("1990-03-01"), garanties_souscrites$date_effet[3L] <- D("2026-01-01")), "D07c", cons_125)[1:2],
                   pr_125(within(d08_34(), garanties_souscrites$date_effet[2L] <- D("2025-12-01")), "D08")[1:2],
                   pr_125(within(d08_34(), dossiers$date_ouverture[3L] <- D("2025-08-01")), "D08")[1:2]),
              list(list(character(0), "rentes NA parametre_non_defini"), list(character(0), "sinistres NA parametre_non_defini"),
                   list(character(0), "sinistres NA parametre_non_defini")))
# --- Réserve R1 d'actuary (sonde) : une ligne de parametres non déterminée sous une garantie souscrite
# retenue est une erreur interne de .verdict_d08() et de .lectures_d07c3(), levée à sa lecture
# (parametres n'a pas de visibilité propre ; son seul lien de la règle 1 est sa garantie souscrite).
# Témoins de la sonde, à A0 : refus de valeur sur la ligne delai_rechute_jours de GS2 (D08 : valeur
# -5, D09 ; parametre zzz, hors_domaine ; categorie_invalidite zzz ; bornes d'âge 50 et 20 ; garantie
# GS9 orpheline, D04b) et sur la ligne age_limite de GS3 (D07c : valeur -1, D09) : aucune ligne de
# parametres non déterminée, aucune erreur ; témoin, GS2 sans date d'effet (D03i) : lignes 3 et 9 non
# déterminées sous leur garantie non déterminée (parente_non_determinee)
sonde_r1_125 <- function(b, s = s34(1000)) {
  ctx <- vue_g3b(b, s, A0)$ctx
  r <- tryCatch({ controler_base(b, A0, s, cv34); "aucune erreur" }, error = function(e) conditionMessage(e))
  list(which(ns$.nd_vue(ctx, "parametres") & !ctx$retenu$parametres), r)
}
k_drj_125 <- function(b) which(b$parametres$parametre == "delai_rechute_jours")
b_r1_125 <- d08_34()
k_r1_125 <- k_drj_125(b_r1_125)
verifier_egal("#125, réserve R1 (sonde) : refus de valeur sur une ligne de parametres sous une garantie retenue (valeur, parametre, categorie_invalidite, bornes d'âge, garantie orpheline ; D08 et D07c) : aucune ligne non déterminée, aucune erreur ; GS2 non déterminée : lignes 3 et 9 non déterminées",
              list(sonde_r1_125(within(b_r1_125, parametres$valeur[k_r1_125] <- -5)),
                   sonde_r1_125(within(b_r1_125, parametres$parametre[k_r1_125] <- "zzz")),
                   sonde_r1_125(within(b_r1_125, parametres$categorie_invalidite[k_r1_125] <- "zzz")),
                   sonde_r1_125(within(b_r1_125, { parametres$age_min[k_r1_125] <- 50L; parametres$age_max[k_r1_125] <- 20L })),
                   sonde_r1_125(within(b_r1_125, parametres$id_garantie_souscrite[k_r1_125] <- "GS9")),
                   sonde_r1_125(within(nais("1990-03-01"), parametres$valeur[parametres$parametre == "age_limite"] <- -1)),
                   sonde_r1_125(nd_gs_125(b_r1_125, 2L))),
              c(rep(list(list(integer(0), "aucune erreur")), 6L), list(list(c(3L, 9L), "aucune erreur"))))
# --- .valeur_parametre3(), argument `actif` (E-17 (b), une seule implémentation) : toutes les lignes
# actives = sans `actif` (D14) ; lignes {60, 30, u} sur trois affectations (u = 30) : actives {60},
# {30, u}, aucune : 60, 30, NA ; ambiguë seulement là où deux lignes actives diffèrent
vp_125 <- local({
  a <- list("parametres.valeur\r3" = c(30, 30, 30))
  val <- c(60, 30, NA)
  u <- c(FALSE, FALSE, TRUE)
  act <- matrix(c(TRUE, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, FALSE), nrow = 3L)
  list(identical(ns$.valeur_parametre3(a, 1:3, val, u, 3L), ns$.valeur_parametre3(a, 1:3, val, u, 3L, matrix(TRUE, 3L, 3L))),
       ns$.valeur_parametre3(a, 1:3, val, u, 3L, act),
       ns$.valeur_parametre3(a, 1:3, val, u, 3L, cbind(c(TRUE, TRUE, FALSE), act[, 2:3])))
})
verifier_egal("#125, .valeur_parametre3(), argument actif : toutes actives = sans actif ; actives {60}, {30, u = 30}, aucune : 60, 30, NA, jamais ambiguë ; {60, 30} active en deuxième affectation : ambiguë",
              vp_125, list(TRUE, list(val = c(60, 30, NA), ambigu = c(FALSE, FALSE, FALSE)),
                           list(val = c(60, NA, NA), ambigu = c(FALSE, TRUE, FALSE))))
# --- C125-9 : oracles de C-G3-2 étendus aux lignes de P (constat de simulation : graine locale
# 20261129, nombre de cas annoncé par règle) : mêmes contextes réduits et mêmes tirages, avec une ou
# deux présences tirées d'abord parmi les éléments porteurs de lignes de P (D07c : la garantie G2 de
# RE1 ou G5 de DO4 ; D08 : DO2, DO3, G2, G3), puis au plus trois (D07c) ou deux (D08) autres cellules ;
# lignes de parametres d'une garantie non déterminée non déterminées (tirer_p125_g3c()) ; monde : une
# ligne de P n'est active que si son dossier et sa garantie sont présents (param_monde_g3c(), délai
# de l'oracle de D08). Le contexte réduit n'a pas de lien d'ascendance : les présences y sont
# indépendantes, l'approximation d'E-17 (f) n'y joue pas, toute comparaison est exacte. Attendu :
# verdict et index_pertinent identiques à l'oracle (sous (c), pour D07c rentes : aucun verdict
# contraire, pertinence sur-ensemble) ; tout verdict inconnu à pertinence non vide ; des verdicts
# inconnus dont la pertinence porte une présence de dossier ou de garantie
avant_125 <- c(contextes = rapide_g3c$contextes, lignes = rapide_g3c$lignes, ecarts = rapide_g3c$ecarts)
x_d07c_ren_125 <- sim_d07c_ren_g3c(200L, p125 = TRUE, graine = 20261129L)
x_d07c_dos_125 <- sim_d07c_dos_g3c(200L, p125 = TRUE, graine = 20261129L)
plages_g3c$p <- list("sinistres.date_survenance" = plage_d08_g3c, "evenements.date_effet" = plage_d08_g3c)
x_d08_125 <- sim_d08_g3c(300L, p125 = TRUE, graine = 20261129L)
plages_g3c$p <- list("famille.date_naissance" = as.numeric(D(c("1999-02-04", "1999-02-16"))))
cat("  #125, C125-9 : (cas, hors (c), égaux, sous (c), contraires, sur-ensemble, inconnus à pertinence vide, inconnus) : D07c rentes",
    bilan_g3b(x_d07c_ren_125), "; D07c dossiers", bilan_g3b(x_d07c_dos_125), "; D08", bilan_g3b(x_d08_125), "\n")
verifier_egal("#125, C125-9 : oracles de C-G3-2 étendus aux lignes de P (graine 20261129), chemin forcé : D07c rentes 200 cas, D07c dossiers 200 cas, D08 300 cas : hors (c), verdict et index_pertinent identiques ; sous (c), aucun verdict contraire, pertinence sur-ensemble ; aucun verdict inconnu à pertinence vide",
              lapply(list(x_d07c_ren_125, x_d07c_dos_125, x_d08_125), function(x) {
                b <- bilan_g3b(x)
                c(b[["egaux"]] == b[["hors_c"]], b[["contraires"]] == 0, b[["sur_ensemble"]] == b[["sous_c"]], b[["vides"]] == 0,
                  b[["hors_c"]] > 0, b[["inconnus"]] > 0)
              }),
              rep(list(rep(TRUE, 6L)), 3L))
# --- C125-10 (C-G3-4 étendu) : chemin rapide contre chemin forcé, ligne à ligne, sur les 700 contextes de
# C125-9 ; puis bilans identiques (controles, controles_non_executes, declarations_requises) entre
# controler_base() et la copie à `forcer` vrai (env_force_g3c) sur 36 bases tirées (graine 20261129) :
# témoins de #125 (T1, T2, T2b, T2c, C3, T3, T4, T5), avec zéro à deux valeurs refusées tirées parmi les
# colonnes de E-15 (b) lues par G3c (inj_g3c), à A0 (sept fois sur huit) ou à A, sous D03i conserver.
# Témoin de diversité : D08 et D07c (rentes, dossiers) ont chacun une ligne écartée d'une cause (γ) de
# dossier ou de garantie non déterminés (declaration_absente ou D03i)
rapide_125 <- c(contextes = rapide_g3c$contextes, lignes = rapide_g3c$lignes, ecarts = rapide_g3c$ecarts) - avant_125
bases_125 <- list(nd_do3_125(d08_34()), avec_do5_125(d08_34(), 30, D(NA)), nd_do3_125(avec_do5_125(d08_34(), 30)),
                  avec_do5_125(d08_34(), 60, D(NA)), nd_gs_125(d08_34(), 2L), nd_gs_125(nais("1990-03-01"), 3L),
                  nd_gs_125(de("1999-03-01"), 5L), nd_gs_125(paliers_g3c(nais("1990-03-01"), "GS3", "age_limite", c(26, 30)), 3L))
tires_125 <- avec_graine_g3c(graine = 20261129L, lapply(seq_len(36L), function(k) {
  b <- bases_125[[sample.int(length(bases_125), 1L)]]
  for (q in seq_len(sample(0:2, 1L))) {
    z <- inj_g3c[[sample.int(length(inj_g3c), 1L)]]
    x <- b[[z[1L]]][[z[2L]]]; i <- sample.int(length(x), 1L)
    b[[z[1L]]][[z[2L]]][i] <- if (inherits(x, "Date")) D(z[3L]) else if (is.numeric(x)) as.numeric(z[3L]) else z[3L]
  }
  list(b = b, arrete = if (runif(1L) < 0.125) A else A0)
}))
bilan_force_125 <- function(f, x) {
  r <- tryCatch(f(x$b, x$arrete, cons_125, cv34), error = function(e) conditionMessage(e))
  if (is.character(r)) r else list(r$controles, r$controles_non_executes, r$declarations_requises)
}
rapides_125 <- lapply(tires_125, function(x) bilan_force_125(ns$controler_base, x))
forces_125 <- lapply(tires_125, function(x) bilan_force_125(env_force_g3c$controler_base, x))
touchees_125 <- vapply(c("D07c rentes", "D07c dossiers", "D08 sinistres"), function(k) {
  m <- strsplit(k, " ")[[1L]]
  sum(vapply(forces_125, function(r) is.list(r) && any(r[[2L]]$code == m[1L] & r[[2L]]$table == m[2L] &
                                                         r[[2L]]$cause %in% c("declaration_absente", "D03i")), NA))
}, 0L)
cat("  #125, C125-10 : contextes de C125-9 :", rapide_125[["contextes"]], "contextes,", rapide_125[["lignes"]], "lignes,", rapide_125[["ecarts"]],
    "écarts ; bases où chaque clé a une ligne écartée (declaration_absente ou D03i) :", paste(names(touchees_125), touchees_125, collapse = ", "), "\n")
verifier_egal("#125, C125-10 : chemin rapide et chemin forcé sur les 700 contextes de C125-9 (verdict et cellules pertinentes ligne à ligne) et sur 36 bases tirées à lignes de P (graine 20261129) : aucun écart, bilans identiques, aucune erreur ; chaque clé de G3c écartée sur une base",
              list(rapide_125[["contextes"]], rapide_125[["ecarts"]], identical(rapides_125, forces_125), sum(vapply(rapides_125, is.character, NA)),
                   all(touchees_125 > 0L)),
              list(700L, 0L, TRUE, 0L, TRUE))
# --- C125-11 (C-G3-5 étendu) : témoins de #125 à lignes de P (T1, T2, C3, T3, T4, T5) : bilan identique
# après inversion des lignes et après une permutation tirée (graine 131), à A0 et à A, en mode exact et
# au budget 40 (copie de l'espace de noms env_e14), sous D03i conserver
bases_ordre_125 <- bases_125[c(1L, 2L, 5L, 6L, 7L, 8L)]
ordre_125 <- function(f) lapply(bases_ordre_125, function(b) vapply(list(A0, A), function(a) {
  g <- function(x) f(x, a, cons_125, cv34)
  r <- g(b)
  identical(g(inverser_lignes(b)), r) && identical(g(melanger_lignes(b, 131L)), r)
}, NA))
ordre_exact_125 <- ordre_125(controler_base)
ordre_faible_125 <- avec_budget_e14(40, list(ordre_125(env_e14$controler_base), etat_e14()), env = env_e14)
cat("  #125, C125-11 : arbres évalués / approchés au budget 40 :", paste(ordre_faible_125[[2L]], collapse = " / "), "\n")
verifier_egal("#125, C125-11 : six témoins à lignes de P : bilan identique après inversion et après une permutation tirée (graine 131), à A0 et à A, en mode exact et au budget 40",
              list(ordre_exact_125, ordre_faible_125[[1L]]), list(rep(list(c(TRUE, TRUE)), 6L), rep(list(c(TRUE, TRUE)), 6L)))
# (reprise de l'audit, constat mineur 1) ordre du conditionnement des cellules de présence : un arbre à
# lignes de P approché au budget 60 (copie env_e14). SI2 à deux sorties reprise_travail (EV3 et une
# seconde, d'effet 2024-09-20), délai de GS2 refusé (-5, D09), à A0 : DO3 non déterminé, ou GS2 non
# déterminée (D03i conserver ; cause D03i au départage) ; la présence (2 représentants) est conditionnée avant
# parametres.valeur (.ORDRE_D08), qui dépasse le budget : deux arbres à présence approchés, W = 42.
# Sans "dossiers" ni "garanties_souscrites" dans l'ordre, la présence passe après parametres.valeur
# et rien n'est conditionné (W = 39 ; mutant a5, mesuré). Bilan invariant à l'ordre des lignes
journal_125 <- new.env()
arbre3_125 <- function(budget) {
  f <- ns$.arbre3
  function(arbre, ordre = "sinistres.date_survenance") {
    x <- f(arbre, ordre, budget = budget)
    if (any(grepl("^(dossiers|garanties_souscrites)\r", ns$.cellules3(arbre)))) {
      journal_125$x <- rbind(journal_125$x, c(approche = !x$exact || any(x$grilles > budget), w = x$w))
    }
    x
  }
}
budget_125 <- function(b, budget = 60) {
  ancien <- env_e14$.arbre3
  env_e14$.arbre3 <- arbre3_125(budget)
  on.exit(env_e14$.arbre3 <- ancien)
  journal_125$x <- NULL
  g <- function(x) env_e14$controler_base(x, A0, cons_125, cv34)
  r <- g(b)
  j <- journal_125$x
  # aucun arbre à présence (mutant) : 0 approché, W NA
  list(ne34(r, "D08"), if (is.null(j)) 0 else sum(j[, "approche"]), if (is.null(j)) NA_real_ else max(j[, "w"]), identical(g(inverser_lignes(b)), r) && identical(g(melanger_lignes(b, 131L)), r))
}
sorties_125 <- function(b, effets) {
  e <- b$evenements[rep(3L, length(effets)), ]
  e$id_evenement <- sprintf("EX%02d", seq_along(effets)); e$date_effet <- D(effets); e$date_saisie <- D(effets) + 1
  b$evenements <- rbind(b$evenements, e)
  b$parametres$valeur[b$parametres$parametre == "delai_rechute_jours"] <- -5
  b
}
budget_p_125 <- list(budget_125(nd_do3_125(sorties_125(d08_34(), "2024-09-20"))), budget_125(nd_gs_125(sorties_125(d08_34(), "2024-09-20"), 2L)))
cat("  #125, C125-11 (ordre des présences) : (cause, arbres à présence approchés, W, invariance) :",
    vapply(budget_p_125, function(x) paste(unlist(x), collapse = " "), ""), "\n")
verifier_egal("#125, C125-11 (reprise, constat mineur 1) : arbres à lignes de P au budget 60, DO3 ou GS2 non déterminés, délai refusé, deux sorties : SI3 écarté (D09 ; D03i sous GS2 non déterminée), deux arbres à présence approchés, présence conditionnée avant parametres.valeur (W = 42), bilan invariant à l'ordre des lignes",
              budget_p_125, list(list("sinistres NA D09", 2, 42, TRUE), list("sinistres NA D03i", 2, 42, TRUE)))

verifier_causes("donnees_kleene_g3c.R")
