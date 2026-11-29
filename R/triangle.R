# Module `triangle` (ADR 0005, point 6 ; ADR 0010, points 1 et 8 ; spécification de B3,
# docs/specifications/b3-famille-triangle-v1.md, partie A ; #246) : famille de calcul
# « triangle », reconstitution des triangles à partir de la vue à l'arrêté. Un triangle n'est
# jamais une entrée (E2.12). En v1, la garantie admise est `deces` et la grandeur `nombres`
# (dossiers comptés à leur date de visibilité, axe `max3`, § A.1 et § A.2).
# N'appelle que les modules `garanties`, `donnees` et `outils` (graphe du point 1), et
# seulement leurs fonctions sans point. Lit la vue à l'arrêté (vue_a_date()), jamais la base
# brute. Ne parle pas (point 12). Code ASCII hors commentaires (M112).
# Convention de ce fichier : une fonction dont le nom commence par un point est un
# auxiliaire du module ; la concordance documentation <-> code ne recense que les autres.

# --- Constantes ------------------------------------------------------------------

# Colonnes lues par la reconstitution du triangle des nombres (spécification de B3, § A.10 ;
# source des lignes de `lectures.csv` de B3b) : une ligne par colonne. Les clés de maille sont
# dans LECTURES_SEGMENTATION (`donnees`), hors de cette constante (M849). Les lectures cachées
# d'etats_a_date() (evenements, sinistres.date_instruction) n'y figurent pas (§ A.6).
LECTURES_TRIANGLE <- data.frame(
  table = c("extraction", "sinistres", "sinistres", "sinistres", "sinistres", "sinistres", "dossiers", "dossiers",
            "dossiers", "dossiers", "garanties_souscrites", "garanties_souscrites", "garanties_souscrites",
            "contrats"),
  colonne = c("debut_historique", "id_sinistre", "nature_sinistre", "date_survenance", "date_declaration",
              "date_saisie", "id_dossier", "id_sinistre", "id_garantie_souscrite", "date_ouverture",
              "id_garantie_souscrite", "code_garantie", "id_contrat", "id_contrat"),
  stringsAsFactors = FALSE)
# Listes fermées de la v1 (§ A.0) : toute autre valeur est une erreur interne (la validation du
# plan relève de B3b). Natures de sinistre d'une unité (§ A.1 : IAD comprise).
.GARANTIES_TRIANGLE <- "deces"
.GRANDEURS_TRIANGLE <- "nombres"
.PERIODES_TRIANGLE <- c("an", "trimestre", "mois")
.NATURES_TRIANGLE <- c("deces", "iad")
# Tables dont un refus de portée table arrête toute la maille (§ A.6, point 1).
.TABLES_TRIANGLE <- c("sinistres", "dossiers", "garanties_souscrites", "contrats")
# Règles de segmentation à segment désigné absentes de la maille admise (§ A.9).
.REGLES_EXCLUES_TRIANGLE <- "annee_survenance"
# Dates de développement d'une unité (axe max3, § A.2), sans la survenance.
.DATES_DEV_TRIANGLE <- c("date_declaration", "date_saisie", "date_ouverture")
.COLONNES_MOTIFS_TRIANGLE <- c("motif", "table", "colonne", "segment", "nombre", "identifiants")

# --- Reconstitution ------------------------------------------------------------------

# Triangles d'une grandeur reconstitués de la vue `vue` (objet vue_a_date()) pour la garantie
# `garantie`, la grandeur `grandeur`, la période `periode` (an, trimestre, mois : périodes
# civiles, § A.2) et la maille `maille` ("ensemble", ou une segmentation déclarée sous sa forme
# canonique : liste nommée d'un élément, nom -> list(regle, ...), règle de REGLES_SEGMENTATION
# hors annee_survenance, § A.9) (spécification de B3, partie A ; ADR 0010, point 8 ; #246).
# Unité (§ A.1) : dossier retenu de la garantie (etats_a_date(), famille `triangle`), non exclu
# pour la famille (vue$exclu$triangle$dossiers, cascade comprise), de garantie souscrite hors
# garanties_couverture_exclue(vue, "triangle"), de sinistre de nature deces ou iad, quel que soit
# son état (règle S1). Placement (§ A.2) : survenance = période de sinistres.date_survenance ;
# développement = index(date_dev) - index(survenance), date_dev = max(date_declaration,
# date_saisie, date_ouverture) (axe `max3`). Fenêtre (§ A.4) : de la première période dont le
# premier jour est au moins extraction.debut_historique à la période de l'arrêté ; une unité
# survenue avant est hors fenêtre (champ `hors_fenetre`). Aucune valeur de repli (F4, § A.7) :
# un refus de portée table ou colonne (tables .TABLES_TRIANGLE, colonnes de LECTURES_TRIANGLE),
# un dossier de garantie invisible (dossiers_garantie_invisible()) ou de code de garantie refusé
# en portée ligne, une ligne de sinistres ou de dossiers de visibilité non déterminée, un
# segment inconnu (règle sans libellé) ou une fenêtre vide arrêtent toute la maille (segment
# NA, `triangles` vide) ; une valeur refusée en portée ligne sur une colonne lue d'une unité,
# une survenance ou une date de développement inconnue, un développement négatif arrêtent le
# segment de l'unité (triangle `non_determine`, sans cellule, `hors_fenetre` NULL) ; les causes
# se cumulent, et aucune ne se calcule sur une valeur refusée (developpement_negatif hors de
# tout refus de portée ligne sur les dates lues) ; une unité hors fenêtre (survenance lue, non
# refusée, antérieure à la première période) ne reçoit aucune cause de développement (§ A.7,
# erratum 1.1.1, M910). Rend list(triangles, motifs) :
# `triangles`, liste nommée d'objets triangle_reconstitue (clé
# "<garantie>/<segmentation>/<segment>/<grandeur>", un par segment présent parmi les unités,
# segments en tri radix ; "ensemble" a toujours son triangle) ; `motifs`, data.frame
# (.COLONNES_MOTIFS_TRIANGLE) de chaque cause, son nombre et ses dix premiers identifiants en
# tri radix joints par « ; ». Le résultat ne dépend pas de l'ordre des lignes de la base.
# Précondition : aucune déclaration requise dans le bilan (l'orchestration refuse
# declaration_manquante avant toute famille) ; sa violation, une garantie, une grandeur, une
# période ou une maille hors des listes fermées sont des erreurs internes. Sans point : appelée
# par la future famille de calcul (B3b) ; non exportée.
reconstituer_triangles <- function(vue, garantie, grandeur, periode, maille) {
  if (!inherits(vue, "vue_provie")) stop("reconstituer_triangles() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  interne <- function(...) stop("erreur interne de provie : reconstituer_triangles() : ", ..., call. = FALSE)
  un_code <- function(x, admis) is.character(x) && length(x) == 1L && !is.na(x) && x %in% admis
  if (!un_code(garantie, .GARANTIES_TRIANGLE)) interne("garantie admise : ", paste(.GARANTIES_TRIANGLE, collapse = ", "))
  if (!un_code(grandeur, .GRANDEURS_TRIANGLE)) interne("grandeur admise : ", paste(.GRANDEURS_TRIANGLE, collapse = ", "))
  if (!un_code(periode, .PERIODES_TRIANGLE)) interne("p\u00e9riode admise : ", paste(.PERIODES_TRIANGLE, collapse = ", "))
  ensemble <- identical(maille, "ensemble")
  if (!ensemble) {
    regles <- setdiff(REGLES_SEGMENTATION, .REGLES_EXCLUES_TRIANGLE)
    if (!(is.list(maille) && length(maille) == 1L && !is.null(names(maille)) && !is.na(names(maille)) &&
          nzchar(names(maille)) && is.list(maille[[1L]]) && un_code(maille[[1L]]$regle, regles))) {
      interne("maille admise : \"ensemble\" ou une segmentation de r\u00e8gle ", paste(regles, collapse = ", "))
    }
  }
  if (NROW(vue$bilan$declarations_requises) > 0L) interne("d\u00e9claration requise dans le bilan de la vue")
  segmentation <- if (ensemble) "ensemble" else names(maille)
  motifs <- list()
  ajouter <- function(motif, table, colonne, segment, nombre, identifiants) {
    motifs[[length(motifs) + 1L]] <<- data.frame(motif = motif, table = table, colonne = colonne, segment = segment,
                                                 nombre = as.integer(nombre), identifiants = identifiants,
                                                 stringsAsFactors = FALSE)
  }
  ids10 <- function(x) paste(utils::head(sort(unique(x), method = "radix"), 10L), collapse = ";")
  rendre <- function(triangles) {
    m <- do.call(rbind, c(list(.motifs_vides_triangle()), motifs))
    rownames(m) <- NULL
    list(triangles = triangles, motifs = m[.COLONNES_MOTIFS_TRIANGLE])
  }
  maille_vide <- stats::setNames(list(), character(0))

  # (1) refus de portée table (tables lues) ou de portée colonne (colonnes lues) : toute la maille
  rt <- vue$bilan$refus_tables
  for (t in .TABLES_TRIANGLE) {
    if (!table_refusee_vue(vue, t)) next
    r <- rt[rt$table == t & rt$portee == "table", , drop = FALSE]
    if (nrow(r) == 0L) interne("table ", t, " refus\u00e9e sans ligne de port\u00e9e table dans refus_tables")
    for (j in seq_len(nrow(r))) ajouter(r$motif[j], t, r$colonne[j], NA_character_, r$nombre[j], r$identifiants[j])
  }
  lues <- paste(LECTURES_TRIANGLE$table, LECTURES_TRIANGLE$colonne, sep = ".")
  r <- rt[rt$portee == "colonne" & paste(rt$table, rt$colonne, sep = ".") %in% lues, , drop = FALSE]
  for (j in seq_len(nrow(r))) ajouter(r$motif[j], r$table[j], r$colonne[j], NA_character_, r$nombre[j], r$identifiants[j])
  if (length(motifs) > 0L) return(rendre(maille_vide))

  # (2) unités possibles : dossiers de la garantie, hors exclusions pour la famille triangle
  a <- as.numeric(vue$bilan$vue$date_arrete)
  et <- etats_a_date(vue, garantie, "triangle")
  id_dos_vue <- valeurs_vue(vue, "dossiers", "id_dossier")
  id_sin_vue <- valeurs_vue(vue, "sinistres", "id_sinistre")
  gs_dos_vue <- valeurs_vue(vue, "dossiers", "id_garantie_souscrite")
  i_d <- apparier_cles(et$id_dossier, id_dos_vue)
  if (anyNA(i_d)) interne("unit\u00e9 d'etats_a_date() sans ligne de dossiers dans la vue")
  garde <- !vue$exclu$triangle$dossiers[i_d] &
    is.na(apparier_cles(gs_dos_vue[i_d], garanties_couverture_exclue(vue, "triangle")))
  et <- et[garde, , drop = FALSE]
  i_d <- i_d[garde]
  i_s <- apparier_cles(et$id_sinistre, id_sin_vue)
  if (anyNA(i_s)) interne("unit\u00e9 d'etats_a_date() sans ligne de sinistres dans la vue")

  # (3) dossier de garantie souscrite invisible, ou de code de garantie refusé en portée ligne :
  # toute la maille (le code masqué ou refusé ne dit pas si le dossier est une unité)
  invisibles <- dossiers_garantie_invisible(vue, "triangle")
  if (length(invisibles) > 0L) {
    ajouter("garantie_non_determinee", "dossiers", "id_garantie_souscrite", NA_character_, length(invisibles),
            ids10(invisibles))
  }
  gs_refuse <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")[.garanties_code_refuse_triangle(vue)]
  d_refuse <- !is.na(id_dos_vue) & !vue$exclu$triangle$dossiers & !is.na(apparier_cles(gs_dos_vue, gs_refuse))
  if (any(d_refuse)) {
    ajouter("garantie_non_determinee", "garanties_souscrites", "code_garantie", NA_character_, sum(d_refuse),
            ids10(id_dos_vue[d_refuse]))
  }

  # (4) visibilité non déterminée d'une ligne de sinistres ou de dossiers : toute la maille
  vnd <- vue$bilan$vue$visibilite_non_determinee
  for (t in c("sinistres", "dossiers")) {
    n <- sum(lignes_visibilite_nd_vue(vue, t))
    if (n == 0L) next
    ids <- unlist(strsplit(vnd$identifiants[vnd$table == t], ";", fixed = TRUE))
    ajouter("visibilite_non_determinee", t, NA_character_, NA_character_, n, ids10(ids[nzchar(ids)]))
  }

  # dates lues par unité (une valeur tenue pour inconnue par D02a sous H est NA dans la vue)
  inconnue <- function(t, c1, i) dates_inconnues_vue(vue, t, c1)[i]
  dates <- list(date_survenance = as.numeric(valeurs_vue(vue, "sinistres", "date_survenance"))[i_s],
                date_declaration = as.numeric(valeurs_vue(vue, "sinistres", "date_declaration"))[i_s],
                date_saisie = as.numeric(valeurs_vue(vue, "sinistres", "date_saisie"))[i_s],
                date_ouverture = as.numeric(valeurs_vue(vue, "dossiers", "date_ouverture"))[i_d])
  inc <- list(date_survenance = inconnue("sinistres", "date_survenance", i_s),
              date_declaration = inconnue("sinistres", "date_declaration", i_s),
              date_saisie = inconnue("sinistres", "date_saisie", i_s),
              date_ouverture = inconnue("dossiers", "date_ouverture", i_d))
  for (c1 in names(dates)) dates[[c1]][inc[[c1]]] <- NA_real_

  # refus de portée ligne sur une colonne lue d'une ligne de sinistres ou de dossiers : par motif
  rl <- rt[rt$portee == "ligne" & rt$table %in% c("sinistres", "dossiers") &
             paste(rt$table, rt$colonne, sep = ".") %in% lues, , drop = FALSE]
  rl <- unique(rl[c("table", "colonne", "motif")])
  refus_u <- lapply(seq_len(nrow(rl)), function(j) {
    lignes <- lignes_refus_ligne_vue(vue, rl$table[j], rl$colonne[j], rl$motif[j])
    if (rl$table[j] == "sinistres") lignes[i_s] else lignes[i_d]
  })
  nature_refusee <- if (length(refus_u)) Reduce(`|`, refus_u[rl$table == "sinistres" & rl$colonne == "nature_sinistre"],
                                                rep(FALSE, nrow(et))) else rep(FALSE, nrow(et))
  # une unité : nature deces ou iad ; une nature refusée ne dit pas si le dossier en est une
  possible <- et$etat %in% .NATURES_TRIANGLE | nature_refusee
  u <- which(possible)
  u <- u[order(et$id_dossier[u], method = "radix")]

  # segments des unités possibles
  if (ensemble) {
    segment <- rep("ensemble", length(u))
  } else {
    seg <- segments_vue(vue, maille, data.frame(garantie = garantie, famille = "triangle", unite = "dossiers",
                                                stringsAsFactors = FALSE))
    seg <- seg[!is.na(seg$id_dossier), , drop = FALSE]
    j <- apparier_cles(et$id_dossier[u], seg$id_dossier)
    if (anyNA(j)) interne("unit\u00e9 absente de segments_vue()")
    segment <- seg$segment[j]
    if (anyNA(segment)) {
      ajouter("segment_inconnu", NA_character_, NA_character_, NA_character_, sum(is.na(segment)),
              ids10(et$id_dossier[u][is.na(segment)]))
    }
  }

  # placement (index des périodes, § A.2)
  idx_surv <- .index_periode(dates$date_survenance[u], periode)
  dev <- pmax(dates$date_declaration[u], dates$date_saisie[u], dates$date_ouverture[u])
  idx_dev <- .index_periode(dev, periode)
  idx_a <- .index_periode(a, periode)
  dh <- as.numeric(valeurs_vue(vue, "extraction", "debut_historique"))
  premier <- .index_periode(dh, periode)
  if (.premier_jour_periode(premier, periode) < dh) premier <- premier + 1L
  if (premier > idx_a) {
    ajouter("fenetre_vide", "extraction", "debut_historique", NA_character_, 0L, "")
  }

  # refus de portée ligne des unités sur la survenance et sur les dates de développement
  refus_cols <- function(cols) {
    x <- refus_u[rl$table %in% c("sinistres", "dossiers") & rl$colonne %in% cols]
    Reduce(`|`, lapply(x, function(y) y[u]), rep(FALSE, length(u)))
  }
  refus_surv <- refus_cols("date_survenance")
  refus_dev <- refus_cols(.DATES_DEV_TRIANGLE)
  # hors fenêtre (§ A.7, erratum 1.1.1, M910) : survenance lue, non refusée, antérieure à la
  # première période ; aucune cause de développement ne lui est appliquée
  hors <- !is.na(idx_surv) & !refus_surv & idx_surv < premier

  # causes par unité, sur le segment de l'unité
  arret_u <- rep(FALSE, length(u))
  par_segment <- function(motif, table, colonne, x) {
    if (!any(x)) return(invisible(NULL))
    for (s in sort(unique(segment[x & !is.na(segment)]), method = "radix")) {
      k <- x & segment %in% s
      ajouter(motif, table, colonne, s, sum(k), ids10(et$id_dossier[u][k]))
    }
    arret_u <<- arret_u | x
  }
  for (j in seq_len(nrow(rl))) {
    x <- refus_u[[j]][u]
    if (rl$colonne[j] %in% .DATES_DEV_TRIANGLE) x <- x & !hors
    par_segment(rl$motif[j], rl$table[j], rl$colonne[j], x)
  }
  par_segment("survenance_non_determinee", "sinistres", "date_survenance", is.na(idx_surv))
  par_segment("developpement_non_determine", NA_character_, NA_character_, is.na(idx_dev) & !hors)
  # developpement_negatif : jamais calculé sur une date refusée (§ A.7, erratum 1.1.1)
  par_segment("developpement_negatif", NA_character_, NA_character_,
              !is.na(idx_surv) & !is.na(idx_dev) & idx_surv > idx_dev & !refus_surv & !refus_dev & !hors)
  # une unité retenue sans cause est visible à l'arrêté : date_dev au plus l'arrêté, en dates
  # (§ A.2, (P1)) ; seule une unité hors fenêtre dont une date de développement est refusée en
  # est dispensée (la date refusée n'est pas lue, M910)
  if (any(!arret_u & !(hors & refus_dev) & dev > a, na.rm = TRUE)) {
    interne("date de d\u00e9veloppement post\u00e9rieure \u00e0 l'arr\u00eat\u00e9")
  }
  # une cause de portée maille (segment NA) : aucun triangle
  if (anyNA(vapply(motifs, function(m) m$segment, ""))) return(rendre(maille_vide))

  # triangles : un par segment présent parmi les unités possibles ("ensemble" toujours)
  n <- idx_a - premier + 1L
  libelles <- .libelle_periode(premier + seq_len(n) - 1L, periode)
  fin <- .index_periode(a + 1, periode) != idx_a
  segments <- if (ensemble) "ensemble" else sort(unique(segment), method = "radix")
  triangles <- lapply(segments, function(s) {
    k <- segment == s
    obj <- list(garantie = garantie, segmentation = segmentation, segment = s, grandeur = grandeur, periode = periode,
                survenance = libelles, developpement = seq_len(n) - 1L, cumule = NULL, increments = NULL,
                facteurs_individuels = NULL, diagnostics = NULL, arrete = structure(a, class = "Date"),
                arrete_fin_de_periode = fin, statut = "non_determine", hors_fenetre = NULL, unites = NULL)
    if (any(k & arret_u)) return(structure(obj, class = "triangle_reconstitue"))
    compte <- which(k & !hors)
    obj$hors_fenetre <- list(nombre = sum(k & hors), identifiants = ids10(et$id_dossier[u][k & hors]))
    i <- idx_surv[compte] - premier
    d <- idx_dev[compte] - idx_surv[compte]
    cellules <- .cellules_triangle(i, d, n, libelles)
    obj$cumule <- cellules$cumule
    obj$increments <- cellules$increments
    unites <- data.frame(id_dossier = et$id_dossier[u][compte], id_sinistre = et$id_sinistre[u][compte],
                         survenance = libelles[i + 1L], developpement = as.integer(d), stringsAsFactors = FALSE)
    rownames(unites) <- NULL
    obj$unites <- unites
    obj$statut <- "reconstitue"
    structure(obj, class = "triangle_reconstitue")
  })
  # une maille segmentée sans unité possible n'a aucun segment présent : `triangles` vide, sans
  # motif (§ A.5, erratum 1.1.2) ; paste() d'un vecteur vide rendrait une clé
  cles <- if (length(segments) > 0L) paste(garantie, segmentation, segments, grandeur, sep = "/") else character(0)
  rendre(stats::setNames(triangles, cles))
}

# Motifs de non-détermination vides (colonnes .COLONNES_MOTIFS_TRIANGLE).
.motifs_vides_triangle <- function() {
  data.frame(motif = character(0), table = character(0), colonne = character(0), segment = character(0),
             nombre = integer(0), identifiants = character(0), stringsAsFactors = FALSE)
}

# Index d'une date (jours depuis 1970-01-01) dans la période civile `periode` (§ A.2, résultat
# exact par définition) : an : a ; trimestre : 4a + (m - 1) %/% 3 ; mois : 12a + m - 1 (a
# l'année, m le mois, decomposer_date()). NA pour une date NA.
.index_periode <- function(jours, periode) {
  x <- decomposer_date(jours)
  switch(periode,
         an = as.integer(x$annee),
         trimestre = as.integer(4L * x$annee + (x$mois - 1L) %/% 3L),
         mois = as.integer(12L * x$annee + x$mois - 1L))
}

# Premier jour (jours depuis 1970-01-01) de la période d'index `idx` (composer_date()).
.premier_jour_periode <- function(idx, periode) {
  switch(periode,
         an = composer_date(idx, 1L, 1L),
         trimestre = composer_date(idx %/% 4L, 3L * (idx %% 4L) + 1L, 1L),
         mois = composer_date(idx %/% 12L, idx %% 12L + 1L, 1L))
}

# Libellés des périodes d'index `idx` : "2024", "2024-T3", "2024-07" (§ A.2).
.libelle_periode <- function(idx, periode) {
  switch(periode,
         an = as.character(idx),
         trimestre = paste0(idx %/% 4L, "-T", idx %% 4L + 1L),
         mois = sprintf("%d-%02d", idx %/% 12L, idx %% 12L + 1L))
}

# Cellules d'un triangle de n périodes (§ A.5) : unités placées en (i, d) (indices à partir de
# 0, i + d <= n - 1) ; increments[i, d] = nombre d'unités en (i, d), cumule[i, d] = somme des
# increments de la ligne jusqu'à d ; NA au-delà de la diagonale (i + d > n - 1). Matrices
# integer n x n, dimnames (survenance = libellés, developpement = 0 .. n - 1).
.cellules_triangle <- function(i, d, n, libelles) {
  if (any(i < 0L | d < 0L | i + d > n - 1L)) {
    stop("erreur interne de provie : unit\u00e9 plac\u00e9e hors du triangle", call. = FALSE)
  }
  noms <- list(survenance = libelles, developpement = as.character(seq_len(n) - 1L))
  increments <- matrix(tabulate(i + d * n + 1L, nbins = n * n), n, n, dimnames = noms)
  cumule <- increments
  for (j in seq_len(n - 1L)) cumule[, j + 1L] <- cumule[, j] + increments[, j + 1L]
  futur <- outer(seq_len(n) - 1L, seq_len(n) - 1L, `+`) > n - 1L
  cumule[futur] <- NA_integer_
  increments[futur] <- NA_integer_
  list(cumule = cumule, increments = increments)
}

# Garanties souscrites de code de garantie refusé pour la famille triangle (§ A.7 ; M909) :
# indices des lignes de garanties_souscrites retenues à l'arrêté, d'identifiant renseigné, dont
# code_garantie porte un refus de portée ligne, hors couverture exclue pour la famille triangle.
# Copie de garanties_code_refuse() de `engagement`, que le graphe des modules (ADR 0010, point 1)
# interdit à `triangle` ; gardée par un test d'équivalence (tests/unitaires/triangle.R) ; à
# remplacer par la sélection unique déplacée dans `donnees` (#250).
.garanties_code_refuse_triangle <- function(vue) {
  id <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")
  k <- which(vue$retenu$garanties_souscrites & lignes_refus_ligne_vue(vue, "garanties_souscrites", "code_garantie") &
               cle_renseignee(id))
  k[is.na(apparier_cles(id[k], garanties_couverture_exclue(vue, "triangle")))]
}

# --- Méthodes de la classe triangle_reconstitue (décomptes seuls) ----------------------

# Décomptes d'un triangle reconstitué (§ A.5 ; ADR 0010, point 13 ; M911), aucune somme :
# garantie, segmentation et segment, grandeur, période, arrêté, fin de période, statut, nombre
# de survenances, nombre d'unités et nombre hors fenêtre (« non déterminé » pour un
# triangle non déterminé, sans unités ni hors fenêtre).
format.triangle_reconstitue <- function(x, ...) {
  t <- unclass(x)
  nd <- "non d\u00e9termin\u00e9"
  c(paste0("triangle ", t$garantie, " / ", t$segmentation, " / ", t$segment, " (grandeur ", t$grandeur,
           ", p\u00e9riode ", t$periode, ")"),
    paste0("  arr\u00eat\u00e9 ", format(t$arrete), ", fin de p\u00e9riode ", if (isTRUE(t$arrete_fin_de_periode)) "oui" else "non",
           ", statut ", t$statut),
    paste0("  ", length(t$survenance), " p\u00e9riode(s) de survenance, unit\u00e9s ",
           if (is.null(t$unites)) nd else nrow(t$unites), ", hors fen\u00eatre ",
           if (is.null(t$hors_fenetre)) nd else t$hors_fenetre$nombre))
}

print.triangle_reconstitue <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}
