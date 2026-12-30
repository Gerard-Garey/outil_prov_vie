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
# dans LECTURES_SEGMENTATION (`donnees`), hors de cette constante (M849) ; leurs refus sont lus
# pour une règle sans libellé (§ A.6, point 1 ; § A.7, erratum 1.1.7 ; M933). Les lectures
# cachées d'etats_a_date() (evenements, sinistres.date_instruction) n'y figurent pas (§ A.6).
LECTURES_TRIANGLE <- data.frame(
  table = c("extraction", "sinistres", "sinistres", "sinistres", "sinistres", "sinistres", "dossiers", "dossiers",
            "dossiers", "dossiers", "garanties_souscrites", "garanties_souscrites", "garanties_souscrites",
            "contrats"),
  colonne = c("debut_historique", "id_sinistre", "nature_sinistre", "date_survenance", "date_declaration",
              "date_saisie", "id_dossier", "id_sinistre", "id_garantie_souscrite", "date_ouverture",
              "id_garantie_souscrite", "code_garantie", "id_contrat", "id_contrat"),
  stringsAsFactors = FALSE)
# Colonnes lues en plus quand la garantie déclare une probabilité d'ouverture (spécification de B6b, § 4.3 et § 8.3 ;
# #446) : âge et sexe de l'assuré décédé. Un refus de portée ligne sur .COLONNES_ASSURE_TRIANGLE arrête la composante
# quel que soit le tableau déclaré, qu'il les lise ou non.
.COLONNES_ASSURE_TRIANGLE <- c("sexe", "date_naissance")
.LECTURES_ASSURE_TRIANGLE <- data.frame(table = c("sinistres", rep("assures", 3L)),
                                        colonne = c("id_assure", "id_assure", .COLONNES_ASSURE_TRIANGLE), stringsAsFactors = FALSE)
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
# Colonnes de `motifs` de la reconstitution, dans l'ordre (§ A.5) : seule liste, lue aussi par
# l'orchestration (.triangles_restitues(), champ `triangles` de l'objet retourné, § D.16).
COLONNES_MOTIFS_TRIANGLE <- c("motif", "table", "colonne", "segment", "nombre", "identifiants")
# Statut de chaque grandeur de methodes$chain_ladder, fixé par la spécification de B3, § B.8
# (F6, M896 : jamais déduit par le code). `sigma2` : σ² estimés ; `sigma2_extrapole` : dernier
# terme (règle de Mack 1993, p. 217) ; `ecart_type` et `ecart_type_total` couvrent leurs parts
# processus et estimation.
.STATUTS_CHAIN_LADDER <- c(facteurs_retenus = "exact", base_facteurs = "exact", sigma2 = "exact",
                           sigma2_extrapole = "jugement_expert", ultimes = "exact", provision = "exact",
                           provision_totale = "exact", queue = "jugement_expert",
                           ecart_type = "approximation_numerique", ecart_type_total = "approximation_numerique")
.QUALIFICATION_ECART_TYPE <- "approximation sous le mod\u00e8le de Mack"
# Liste fermée des motifs de la partie B (§ B.5, M891), dans l'ordre du tableau : l'ordre des
# lignes de `motifs`. Grandeurs d'une ligne de motif, dans l'ordre des lignes.
.MOTIFS_METHODE_TRIANGLE <- c("triangle_non_determine", "diagonale_partielle", "somme_colonne_nulle",
                              "facteur_non_defini", "provision_non_determinee", "montant_non_fini",
                              "hypothese_mack_contredite", "variance_non_definie", "extrapolation_impossible",
                              "ecart_type_non_determine", "diagnostic_triangle_trop_court",
                              "aucune_paire_informative", "aucune_diagonale_informative")
.GRANDEURS_MOTIFS_TRIANGLE <- c("tout", "facteurs_retenus", "sigma2", "ultimes", "provision", "ecart_type",
                                "provision_totale", "ecart_type_total", "facteurs_individuels", "residus",
                                "correlation", "calendaire")
# Table de correspondance des méthodes de la famille triangle (ADR 0013, point 25 ; spécification
# de B3b, § D.1, point 4) : code de méthode du catalogue, estimateur (fonction du module) et
# grandeur du triangle. La clé de l'objet reste methodes$<estimateur>.
# Colonne ouverture_rente (spécification de B4c, § 3.3 ; #326) : vrai si la méthode reconstitue le
# triangle de la garantie liée du lien d'ouverture (lien_ouverture() de `garanties` ; rente, ou capital dû
# au second décès, spécification de B6b, § 7.1, #446), restreint aux sinistres couverts par la garantie du
# poste (§ 3.2), et multiplie le nombre estimé par le taux d'ouverture (§ 3.1) ; faux sinon (triangle de la
# garantie du poste).
METHODES_TRIANGLE <- data.frame(code = c("chain_ladder_nombres", "deces_tardifs_taux_ouverture"),
                                estimateur = c("chain_ladder", "chain_ladder"), grandeur = c("nombres", "nombres"),
                                ouverture_rente = c(FALSE, TRUE), stringsAsFactors = FALSE)
# Colonnes de garanties_souscrites lues par la restriction de la population (spécification de B4c,
# § 3.2 ; QB4c-1 (a) ; garantie_en_vigueur_dossiers() de `donnees`), hors de LECTURES_TRIANGLE
# (code_garantie et id_contrat y sont déjà) : leur refus de portée colonne arrête toute la maille.
.LECTURES_RESTRICTION_TRIANGLE <- data.frame(table = "garanties_souscrites", colonne = c("date_effet", "date_fin", "college"),
                                             stringsAsFactors = FALSE)
# Référentiel du taux d'ouverture lu par la composante (spécification de B4c : comptes sociaux
# seuls ; section `liens` du plan, taux_ouverture$comptes_sociaux, M1127).
.REFERENTIEL_OUVERTURE_TRIANGLE <- "comptes_sociaux"
# Colonnes de la garantie souscrite d'une unité qui forment la clé du verdict de la restriction.
.COLONNES_CLE_RESTRICTION <- c("college", "id_contrat")
# Motif de l'écart-type d'une unité dont la variance du nombre de rentes ouvertes par décès n'est
# pas définie (garantie à plusieurs bénéficiaires : seule l'espérance est déclarée ; spécification
# de B4c, § 3.5 ; QB4c-4 (a)).
.MOTIF_VARIANCE_OUVERTURE <- "variance_ouverture_non_definie"
# Indicateur des dossiers sans dossier de la garantie liée, selon l'entrée que porte le lien d'ouverture
# (.ENTREES_OUVERTURE de `garanties`) : rentes (spécification de B4c, § 5.4 ; QB4c-2 (a), M1160) ; capital dû
# au second décès (spécification de B6b, § 8.5 ; #446). Indicateur de la probabilité moyenne d'ouverture (§ 8.5).
.INDICATEURS_SANS_DECES <- c(taux_ouverture = "rentes_sans_garantie_deces", probabilite_ouverture = "double_effet_sans_dossier_deces")
.INDICATEUR_PROBABILITE <- "probabilite_ouverture_moyenne"
# Traitement déclaré des survenances de tête sans unité (spécification de B3b, § D.1, M899).
.TETES_SANS_UNITE <- c("retirer", "arreter")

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
# survenue avant est hors fenêtre (champ `hors_fenetre`). Les clés de maille sont dans
# LECTURES_SEGMENTATION ; leurs refus sont lus pour une règle sans libellé (§ A.6, point 1 ;
# § A.7, erratum 1.1.7 ; M933) : colonnes de clé = lignes de la règle d'unité `dossiers`.
# Aucune valeur de repli (F4, § A.7) : un refus de portée table ou colonne (tables
# .TABLES_TRIANGLE, colonnes de LECTURES_TRIANGLE et, pour une règle sans libellé, colonnes de
# clé), un dossier de garantie invisible (dossiers_garantie_invisible()) ou de code de garantie
# refusé en portée ligne, sauf s'il est hors nature (nature lue, non refusée, renseignée, hors
# deces et iad : il n'est une unité pour aucune valeur de la garantie ; § A.6, point 3, et
# § A.7, erratum 1.1.8 ; .hors_nature_triangle(), complément des unités possibles), une ligne
# de sinistres ou de dossiers de visibilité non déterminée,
# une clé de maille (règle sans libellé, hors sinistres, dossiers et code_garantie) refusée en
# portée ligne pour une unité possible (motif du refus, nombre d'unités touchées), un segment
# inconnu (règle sans libellé : segment NA, vide ou blanc, sans clé refusée) ou une fenêtre
# vide arrêtent toute la maille (segment NA, `triangles` vide) ; une valeur refusée en portée
# ligne sur une colonne lue d'une unité, une survenance ou une date de développement inconnue,
# un développement négatif arrêtent le segment de l'unité (triangle `non_determine`, sans
# cellule, `hors_fenetre` NULL) ; les causes se cumulent, et aucune ne se calcule sur une
# valeur refusée (developpement_negatif hors de tout refus de portée ligne sur les dates lues) ;
# une unité hors fenêtre (survenance lue, non refusée, antérieure à la première période) ne
# reçoit aucune cause de développement (§ A.7, erratum 1.1.1, M910). Rend list(triangles,
# motifs) : `triangles`, liste nommée d'objets triangle_reconstitue (clé
# "<garantie>/<segmentation>/<segment>/<grandeur>", un par segment présent parmi les unités,
# segments en tri radix ; "ensemble" a toujours son triangle) ; `motifs`, data.frame
# (COLONNES_MOTIFS_TRIANGLE) de chaque cause, son nombre et ses dix premiers identifiants en
# tri radix joints par « ; ». Le résultat ne dépend pas de l'ordre des lignes de la base.
# Précondition : aucune déclaration requise dans le bilan (l'orchestration refuse
# declaration_manquante avant toute famille) ; sa violation, une garantie, une grandeur, une
# période ou une maille hors des listes fermées sont des erreurs internes.
# `restriction` (spécification de B4c, § 3.2 ; QB4c-1 (a) ; #326) : NULL (P4 : population, motifs
# et triangles inchangés), ou le code d'une garantie de rente : population restreinte par
# .population_triangle() aux unités dont le sinistre a, à sa survenance, une version de cette
# garantie en vigueur de même (id_contrat, college) que la garantie souscrite du dossier ; les
# colonnes de .LECTURES_RESTRICTION_TRIANGLE entrent à l'étape 1 ; une unité possible de verdict
# inconnu (version de visibilité non déterminée) arrête toute la maille
# (garantie_non_determinee, table garanties_souscrites, identifiants des dossiers), de même
# qu'une clé du verdict (college, id_contrat de la garantie souscrite d'une unité gardée)
# refusée en portée ligne (.refus_cle_triangle()) et qu'une ligne refusée en portée ligne d'une version de la garantie de rente appariée à une unité
# possible (.refus_restriction_triangle() : motif du refus, colonne, nombre d'unités touchées).
# `natures` : natures de sinistre d'une unité (.population_triangle()).
# Sans point : appelée par la famille de calcul (composante_triangle()) ; non exportée.
reconstituer_triangles <- function(vue, garantie, grandeur, periode, maille, restriction = NULL, natures = .NATURES_TRIANGLE) {
  if (!inherits(vue, "vue_provie")) stop("reconstituer_triangles() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  interne <- function(...) stop("erreur interne de provie : reconstituer_triangles() : ", ..., call. = FALSE)
  un_code <- function(x, admis) is.character(x) && length(x) == 1L && !is.na(x) && x %in% admis
  if (!un_code(garantie, .GARANTIES_TRIANGLE)) interne("garantie admise : ", paste(.GARANTIES_TRIANGLE, collapse = ", "))
  if (!un_code(grandeur, .GRANDEURS_TRIANGLE)) interne("grandeur admise : ", paste(.GRANDEURS_TRIANGLE, collapse = ", "))
  if (!un_code(periode, .PERIODES_TRIANGLE)) interne("p\u00e9riode admise : ", paste(.PERIODES_TRIANGLE, collapse = ", "))
  if (!is.null(restriction) && !(is.character(restriction) && length(restriction) == 1L && !is.na(restriction))) {
    interne("restriction : NULL ou un code de garantie")
  }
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
    m <- do.call(rbind, c(list(motifs_vides_triangle()), motifs))
    rownames(m) <- NULL
    list(triangles = triangles, motifs = m[COLONNES_MOTIFS_TRIANGLE])
  }
  maille_vide <- stats::setNames(list(), character(0))

  # colonnes de clé d'une règle sans libellé (§ A.6, point 1 ; § A.7, erratum 1.1.7 ; M933) :
  # lignes de LECTURES_SEGMENTATION de la règle, d'unité dossiers ; aucune pour "ensemble" ni
  # pour une règle à libellé (M849)
  cles <- LECTURES_SEGMENTATION[0L, c("table", "colonne")]
  if (!ensemble) {
    lsg <- LECTURES_SEGMENTATION[LECTURES_SEGMENTATION$regle == maille[[1L]]$regle, , drop = FALSE]
    if (!any(lsg$segment_non_determine)) cles <- lsg[lsg$unite == "dossiers", c("table", "colonne"), drop = FALSE]
  }

  # (1) refus de portée table (tables lues) ou de portée colonne (colonnes lues, clés comprises) :
  # toute la maille
  rt <- vue$bilan$refus_tables
  for (t in .TABLES_TRIANGLE) {
    if (!table_refusee_vue(vue, t)) next
    r <- rt[rt$table == t & rt$portee == "table", , drop = FALSE]
    if (nrow(r) == 0L) interne("table ", t, " refus\u00e9e sans ligne de port\u00e9e table dans refus_tables")
    for (j in seq_len(nrow(r))) ajouter(r$motif[j], t, r$colonne[j], NA_character_, r$nombre[j], r$identifiants[j])
  }
  lues <- paste(LECTURES_TRIANGLE$table, LECTURES_TRIANGLE$colonne, sep = ".")
  lues_cles <- c(lues, paste(cles$table, cles$colonne, sep = "."), .lues_restriction_triangle(restriction))
  r <- rt[rt$portee == "colonne" & paste(rt$table, rt$colonne, sep = ".") %in% lues_cles, , drop = FALSE]
  for (j in seq_len(nrow(r))) ajouter(r$motif[j], r$table[j], r$colonne[j], NA_character_, r$nombre[j], r$identifiants[j])
  if (length(motifs) > 0L) return(rendre(maille_vide))

  # (2) unités possibles : dossiers de la garantie, hors exclusions pour la famille triangle
  a <- as.numeric(vue$bilan$vue$date_arrete)
  pop <- .population_triangle(vue, garantie, restriction, natures)
  et <- pop$et
  i_d <- pop$i_d
  i_s <- pop$i_s
  id_dos_vue <- pop$id_dos_vue
  gs_dos_vue <- pop$gs_dos_vue
  # dossiers hors nature (§ A.7, « Nature hors unité », erratum 1.1.8 ; #251) : lus aux étapes 2 et 3
  hors_nature <- pop$hors_nature
  # fenêtre (§ A.4) et hors fenêtre (§ A.7, erratum 1.1.1, M910) des lignes de la population
  fen <- .fenetre_triangle(vue, pop, periode)

  # (3) dossier de garantie souscrite invisible, ou de code de garantie refusé en portée ligne :
  # toute la maille (le code masqué ou refusé ne dit pas si le dossier est une unité) ; un
  # dossier hors nature n'est une unité pour aucune valeur du code masqué ou refusé : il n'est
  # compté dans aucune des deux sources (erratum 1.1.8 ; dossiers_garantie_invisible(), partagée
  # avec `engagement`, n'est pas filtrée : le filtre s'applique sur sa sortie)
  invisibles <- dossiers_garantie_invisible(vue, "triangle")
  j_inv <- apparier_cles(invisibles, id_dos_vue)
  if (anyNA(j_inv)) interne("dossier de dossiers_garantie_invisible() sans ligne de dossiers dans la vue")
  invisibles <- invisibles[!hors_nature[j_inv]]
  if (length(invisibles) > 0L) {
    ajouter("garantie_non_determinee", "dossiers", "id_garantie_souscrite", NA_character_, length(invisibles),
            ids10(invisibles))
  }
  gs_refuse <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")[.garanties_code_refuse_triangle(vue)]
  d_refuse <- !is.na(id_dos_vue) & !vue$exclu$triangle$dossiers & !is.na(apparier_cles(gs_dos_vue, gs_refuse)) &
    !hors_nature
  if (any(d_refuse)) {
    ajouter("garantie_non_determinee", "garanties_souscrites", "code_garantie", NA_character_, sum(d_refuse),
            ids10(id_dos_vue[d_refuse]))
  }

  # (3 bis) restriction (spécification de B4c, § 3.2) : verdict inconnu d'une unité possible, puis
  # clé du verdict (college, id_contrat de la garantie souscrite d'une unité gardée) refusée en
  # portée ligne (.refus_cle_triangle()), puis ligne refusée en portée ligne d'une version de la
  # garantie de rente appariée (.refus_restriction_triangle()) : toute la maille. Une même ligne de
  # refus_tables relevée par les deux (collège refusé sur la garantie souscrite d'une unité et sur
  # une version de la rente) ne donne qu'une ligne de motif, à sa première place, sur la réunion des
  # unités touchées (OU, sur les lignes de pop$tous, dont pop$et est une partie)
  if (!is.null(restriction)) {
    inconnu <- pop$inconnu & !hors_nature[i_d]
    if (any(inconnu)) {
      ajouter("garantie_non_determinee", "garanties_souscrites", NA_character_, NA_character_, sum(inconnu),
              ids10(et$id_dossier[inconnu]))
    }
    rc <- .refus_cle_triangle(vue, pop)
    rr <- .refus_restriction_triangle(vue, pop, restriction)
    i_tous <- apparier_cles(et$id_dossier, pop$tous$id_dossier)
    if (anyNA(i_tous)) interne("unit\u00e9 gard\u00e9e absente de la population avant la restriction")
    sur_tous <- function(l) { x <- rep(FALSE, length(pop$tous$id_dossier)); x[i_tous[l]] <- TRUE; x }
    refus <- rbind(rc$refus, rr$refus)
    touchees <- c(lapply(rc$touchees, sur_tous), rr$touchees)
    for (k in unique(refus$indice)) {
      j <- which(refus$indice == k)
      touche <- Reduce(`|`, touchees[j])
      ajouter(refus$motif[j[1L]], "garanties_souscrites", refus$colonne[j[1L]], NA_character_, sum(touche),
              ids10(pop$tous$id_dossier[touche]))
    }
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
  dates <- list(date_declaration = as.numeric(valeurs_vue(vue, "sinistres", "date_declaration"))[i_s],
                date_saisie = as.numeric(valeurs_vue(vue, "sinistres", "date_saisie"))[i_s],
                date_ouverture = as.numeric(valeurs_vue(vue, "dossiers", "date_ouverture"))[i_d])
  inc <- list(date_declaration = inconnue("sinistres", "date_declaration", i_s),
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
  # une unité : nature deces ou iad ; une nature refusée ne dit pas si le dossier en est une
  # (complément du prédicat hors nature, § A.7, erratum 1.1.8)
  possible <- !hors_nature[i_d]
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
    # clé de maille refusée en portée ligne pour une unité possible (hors fenêtre comprises) :
    # toute la maille, un motif par colonne et motif de refus (§ A.7, erratum 1.1.7 ; M933) ;
    # code_garantie relève de garantie_non_determinee (étape 3)
    cle_refusee <- rep(FALSE, length(u))
    visees <- cles[!(cles$table %in% c("sinistres", "dossiers")) &
                     !(cles$table == "garanties_souscrites" & cles$colonne == "code_garantie"), , drop = FALSE]
    for (jc in seq_len(nrow(visees))) {
      t <- visees$table[jc]
      c1 <- visees$colonne[jc]
      # ligne de clé de chaque unité : contrat de l'unité (segments_vue()), garantie souscrite de
      # son dossier ; toute autre table est une erreur interne (garde pour une règle future)
      if (t == "contrats") {
        cle_u <- seg$id_contrat[j]
        cle_t <- "id_contrat"
      } else if (t == "garanties_souscrites") {
        cle_u <- gs_dos_vue[i_d[u]]
        cle_t <- "id_garantie_souscrite"
      } else {
        interne("cl\u00e9 de maille d'une table non pr\u00e9vue (", t, ".", c1, ")")
      }
      for (mo in sort(unique(rt$motif[rt$portee == "ligne" & rt$table == t & rt$colonne %in% c1]), method = "radix")) {
        lignes <- lignes_refus_ligne_vue(vue, t, c1, mo)
        touchee <- !is.na(apparier_cles(cle_u, valeurs_vue(vue, t, cle_t)[lignes]))
        if (!any(touchee)) next
        ajouter(mo, t, c1, NA_character_, sum(touchee), ids10(et$id_dossier[u][touchee]))
        cle_refusee <- cle_refusee | touchee
      }
    }
    # segment inconnu : NA, vide ou blanc (convention de .cle_segmentation() et d'apparier_cles()),
    # sans clé refusée. En v1, aucun plan valide n'atteint cette garde par un libellé : le libellé
    # de correspondance blanc de ligne_activite est refusé au plan (plan_invalide, #256), une clé
    # nature_contrat manquante ou blanche est refusée par la vue (§ A.7, erratum 1.1.8 ; M952,
    # M953). Motif gardé sans repli (F4), testé par appel direct
    inconnu <- !cle_renseignee(segment) & !cle_refusee
    if (any(inconnu)) {
      ajouter("segment_inconnu", NA_character_, NA_character_, NA_character_, sum(inconnu),
              ids10(et$id_dossier[u][inconnu]))
    }
  }

  # placement (index des périodes, § A.2)
  idx_surv <- fen$idx_surv[u]
  dev <- pmax(dates$date_declaration[u], dates$date_saisie[u], dates$date_ouverture[u])
  idx_dev <- .index_periode(dev, periode)
  idx_a <- .index_periode(a, periode)
  premier <- fen$premier
  if (premier > idx_a) {
    ajouter("fenetre_vide", "extraction", "debut_historique", NA_character_, 0L, "")
  }

  # refus de portée ligne des unités sur la survenance et sur les dates de développement
  refus_cols <- function(cols) {
    x <- refus_u[rl$table %in% c("sinistres", "dossiers") & rl$colonne %in% cols]
    Reduce(`|`, lapply(x, function(y) y[u]), rep(FALSE, length(u)))
  }
  refus_surv <- fen$refus_surv[u]
  refus_dev <- refus_cols(.DATES_DEV_TRIANGLE)
  # hors fenêtre (§ A.7, erratum 1.1.1, M910 ; .fenetre_triangle()) : aucune cause de
  # développement ne lui est appliquée
  hors <- fen$hors[u]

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

# Population de la reconstitution (§ A.1 ; étape 2 de reconstituer_triangles()), seule
# implémentation, lue aussi par l'exposition de la composante nombre (.exposition_triangle()) :
# lignes d'etats_a_date(vue, garantie, "triangle") non exclues pour la famille triangle
# (vue$exclu$triangle$dossiers, garanties_couverture_exclue()) ; i_d et i_s : lignes de dossiers
# et de sinistres de la vue de chaque état ; hors_nature : .hors_nature_triangle() sur les lignes
# de dossiers. Un état sans ligne de dossiers ou de sinistres est une erreur interne.
# `restriction` (spécification de B4c, § 3.2 ; #326) : NULL, population ci-dessus, inchangée ;
# sinon code d'une garantie de rente : verdict de garantie_en_vigueur_dossiers() (`donnees`) par
# ligne, sur la survenance lue par la reconstitution (.survenance_triangle()) ; une ligne de
# verdict faux est retirée si son verdict est lisible (survenance connue et non refusée en portée
# ligne, garantie souscrite du dossier dans la vue, de code non refusé, de collège et de contrat
# non refusés en portée ligne) ; sinon elle reste, et sa cause (survenance, garantie, clé du
# verdict : .refus_cle_triangle()) arrête la reconstitution. `inconnu` (une valeur par
# ligne gardée) : verdict inconnu (toujours faux sans restriction). `tous` : list(i_d,
# id_dossier) des lignes avant la restriction (unités possibles de .refus_restriction_triangle() :
# une version dont une valeur est refusée ne retire aucune unité avant d'être lue comme refusée).
# `natures` : natures de sinistre d'une unité, .NATURES_TRIANGLE, ou `deces` seule si le plan déclare qu'une IAD
# n'ouvre pas le droit (spécification de B6b, § 5.2 ; #446) : le dossier d'un sinistre d'une autre nature est hors
# nature, seul filtre, lu par la reconstitution, par l'exposition et, à travers elles, par la probabilité d'ouverture
# et par la fenêtre du coût.
.population_triangle <- function(vue, garantie, restriction = NULL, natures = .NATURES_TRIANGLE) {
  interne <- function(...) stop("erreur interne de provie : reconstituer_triangles() : ", ..., call. = FALSE)
  et <- etats_a_date(vue, garantie, "triangle")
  id_dos_vue <- valeurs_vue(vue, "dossiers", "id_dossier")
  gs_dos_vue <- valeurs_vue(vue, "dossiers", "id_garantie_souscrite")
  i_d <- apparier_cles(et$id_dossier, id_dos_vue)
  if (anyNA(i_d)) interne("unit\u00e9 d'etats_a_date() sans ligne de dossiers dans la vue")
  garde <- !vue$exclu$triangle$dossiers[i_d] &
    is.na(apparier_cles(gs_dos_vue[i_d], garanties_couverture_exclue(vue, "triangle")))
  et <- et[garde, , drop = FALSE]
  i_d <- i_d[garde]
  i_s <- apparier_cles(et$id_sinistre, valeurs_vue(vue, "sinistres", "id_sinistre"))
  if (anyNA(i_s)) interne("unit\u00e9 d'etats_a_date() sans ligne de sinistres dans la vue")
  inconnu <- rep(FALSE, nrow(et))
  tous <- list(i_d = i_d, id_dossier = et$id_dossier)
  if (!is.null(restriction)) {
    sv <- .survenance_triangle(vue, i_s)
    verdict <- garantie_en_vigueur_dossiers(vue, restriction, i_d, sv$surv)
    gs_id <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")
    # clé du verdict (college, id_contrat de la garantie souscrite du dossier) refusée en portée
    # ligne, tous motifs : verdict illisible (arrêt à l'étape 3 bis, .refus_cle_triangle())
    cle_refusee <- Reduce(`|`, lapply(.COLONNES_CLE_RESTRICTION, function(c1) lignes_refus_ligne_vue(vue, "garanties_souscrites", c1)))
    gs_lisible <- gs_id[setdiff(seq_along(gs_id), c(.garanties_code_refuse_triangle(vue), which(cle_refusee)))]
    lisible <- !is.na(sv$surv) & !sv$refus & !is.na(apparier_cles(gs_dos_vue[i_d], gs_lisible))
    garde <- !(verdict %in% FALSE & lisible)
    et <- et[garde, , drop = FALSE]
    i_d <- i_d[garde]
    i_s <- i_s[garde]
    inconnu <- is.na(verdict[garde])
  }
  list(et = et, i_d = i_d, i_s = i_s, id_dos_vue = id_dos_vue, gs_dos_vue = gs_dos_vue,
       hors_nature = .hors_nature_triangle(vue, natures), inconnu = inconnu, tous = tous)
}

# Lignes de refus_tables de portée ligne (tous motifs) sur une colonne de .COLONNES_CLE_RESTRICTION
# de garanties_souscrites dont une ligne refusée est la garantie souscrite du dossier d'une unité
# possible gardée de `pop` (.population_triangle(), restreinte ; nature deces, iad ou refusée) : clé
# du verdict de la restriction (spécification de B4c, § 3.2). Rend list(refus : data.frame
# (indice, motif, colonne), touchees : liste alignée, logique sur les lignes de `pop$et`), dans
# l'ordre de refus_tables.
.refus_cle_triangle <- function(vue, pop) {
  rt <- vue$bilan$refus_tables
  k <- which(rt$portee == "ligne" & rt$table == "garanties_souscrites" & rt$colonne %in% .COLONNES_CLE_RESTRICTION)
  gs_id <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")
  possible <- !pop$hors_nature[pop$i_d]
  gs_u <- pop$gs_dos_vue[pop$i_d]
  touchees <- lapply(k, function(j) {
    lignes <- lignes_refus_ligne_vue(vue, "garanties_souscrites", rt$colonne[j], rt$motif[j])
    possible & !is.na(apparier_cles(gs_u, gs_id[lignes]))
  })
  garde <- vapply(touchees, any, NA)
  list(refus = data.frame(indice = k[garde], motif = rt$motif[k[garde]], colonne = rt$colonne[k[garde]],
                          stringsAsFactors = FALSE),
       touchees = touchees[garde])
}

# Colonnes de la restriction lues à l'étape 1 (« table.colonne ») : aucune sans restriction.
.lues_restriction_triangle <- function(restriction) {
  if (is.null(restriction)) return(character(0))
  paste(.LECTURES_RESTRICTION_TRIANGLE$table, .LECTURES_RESTRICTION_TRIANGLE$colonne, sep = ".")
}

# Lignes de refus_tables de portée ligne sur une colonne de garanties_souscrites lue par la
# restriction (.LECTURES_RESTRICTION_TRIANGLE, code_garantie, id_contrat) dont une ligne refusée
# est une version retenue de la garantie de rente `restriction` (code de la vue ; toute version
# retenue pour un refus de code_garantie, son code ne disant pas si elle l'est) appariée à une
# unité possible de la population `pop` avant la restriction (pop$tous ; nature deces, iad ou
# refusée), c'est-à-dire de même id_contrat que la garantie souscrite de son dossier (appariement
# par contrat, plus large que celui du verdict : la valeur refusée, collège ou dates, n'est pas
# lue pour le restreindre ; spécification de B4c, § 3.2). Rend list(refus : data.frame (indice
# dans refus_tables, motif, colonne), touchees : liste alignée, unités touchées, logique sur les
# lignes de `pop$tous`), dans l'ordre de refus_tables. Une version de visibilité non déterminée
# n'est pas lue ici : elle rend le verdict inconnu (garantie_non_determinee).
.refus_restriction_triangle <- function(vue, pop, restriction) {
  rt <- vue$bilan$refus_tables
  cols <- c(.LECTURES_RESTRICTION_TRIANGLE$colonne, "code_garantie", "id_contrat")
  k <- which(rt$portee == "ligne" & rt$table == "garanties_souscrites" & rt$colonne %in% cols)
  vide <- list(refus = data.frame(indice = integer(0), motif = character(0), colonne = character(0), stringsAsFactors = FALSE),
               touchees = list())
  if (length(k) == 0L) return(vide)
  gs_id <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")
  gs_ct <- valeurs_vue(vue, "garanties_souscrites", "id_contrat")
  rente <- valeurs_vue(vue, "garanties_souscrites", "code_garantie") %in% restriction
  possible <- !pop$hors_nature[pop$tous$i_d]
  ct_u <- gs_ct[apparier_cles(pop$gs_dos_vue[pop$tous$i_d], gs_id)]
  touchees <- lapply(k, function(j) {
    lignes <- lignes_refus_ligne_vue(vue, "garanties_souscrites", rt$colonne[j], rt$motif[j])
    # un code refusé ne dit pas si la version est celle de la rente : toute version refusée du contrat
    if (rt$colonne[j] != "code_garantie") lignes <- lignes & rente
    possible & !is.na(apparier_cles(ct_u, gs_ct[lignes]))
  })
  garde <- vapply(touchees, any, NA)
  list(refus = data.frame(indice = k[garde], motif = rt$motif[k[garde]], colonne = rt$colonne[k[garde]],
                          stringsAsFactors = FALSE),
       touchees = touchees[garde])
}

# Fenêtre de la reconstitution (§ A.4) sur les lignes de la population `pop`
# (.population_triangle()) pour la période `periode`, seule implémentation du prédicat hors
# fenêtre, lue par reconstituer_triangles() et par l'exposition de la composante nombre
# (.exposition_triangle()) : premier, index de la première période (premier jour au moins
# extraction.debut_historique) ; idx_surv, index de la période de survenance de chaque ligne (NA
# pour une date inconnue, tenue pour inconnue par D02a sous H) ; refus_surv, survenance refusée en
# portée ligne sous un motif de refus_tables ; hors (§ A.7, erratum 1.1.1, M910) : survenance
# lue, non refusée, antérieure à la première période.
.fenetre_triangle <- function(vue, pop, periode) {
  sv <- .survenance_triangle(vue, pop$i_s)
  idx_surv <- .index_periode(sv$surv, periode)
  premier <- .premiere_periode_triangle(vue, periode)
  refus_surv <- sv$refus
  list(premier = premier, idx_surv = idx_surv, refus_surv = refus_surv,
       hors = !is.na(idx_surv) & !refus_surv & idx_surv < premier)
}

# Survenance des lignes `i_s` de sinistres de la vue, seule lecture de la reconstitution (lue par
# .fenetre_triangle(), la restriction de .population_triangle() et l'indicateur
# .rentes_sans_deces_triangle()) : surv, date (numérique ; NA si inconnue, tenue pour inconnue par
# D02a sous H) ; refus, survenance refusée en portée ligne sous un motif de refus_tables.
.survenance_triangle <- function(vue, i_s) {
  surv <- as.numeric(valeurs_vue(vue, "sinistres", "date_survenance"))[i_s]
  surv[dates_inconnues_vue(vue, "sinistres", "date_survenance")[i_s]] <- NA_real_
  rt <- vue$bilan$refus_tables
  mo <- unique(rt$motif[rt$portee == "ligne" & rt$table == "sinistres" & rt$colonne == "date_survenance"])
  refus <- Reduce(`|`, lapply(mo, function(m) lignes_refus_ligne_vue(vue, "sinistres", "date_survenance", m)[i_s]),
                  rep(FALSE, length(i_s)))
  list(surv = surv, refus = refus)
}

# Index de la première période de la fenêtre (§ A.4) : premier jour au moins
# extraction.debut_historique.
.premiere_periode_triangle <- function(vue, periode) {
  dh <- as.numeric(valeurs_vue(vue, "extraction", "debut_historique"))
  premier <- .index_periode(dh, periode)
  if (.premier_jour_periode(premier, periode) < dh) premier <- premier + 1L
  premier
}

# Motifs de non-détermination vides (COLONNES_MOTIFS_TRIANGLE, dans l'ordre), colonnes typées :
# seul modèle des colonnes et des types de `motifs`. Sans point : lue par l'orchestration
# (.triangles_restitues()) ; non exportée.
motifs_vides_triangle <- function() {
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

# Dossiers hors nature pour la famille triangle (spécification de B3, § A.7, « Nature hors
# unité », erratum 1.1.8 ; M950, M951 ; #251) : vecteur logique sur les lignes de dossiers,
# vrai si la nature du sinistre visé (dossiers.id_sinistre) est (i) lue dans la vue (ligne de
# sinistres retenue, appariée par apparier_cles()), (ii) refusée en portée ligne sous aucun
# motif, (iii) renseignée (cle_renseignee() ; garde : la vue refuse une nature NA ou blanche)
# et (iv) hors de `natures` (.NATURES_TRIANGLE par défaut). Seule implémentation du prédicat : son complément sur les
# unités d'etats_a_date() est celui des unités possibles (étape 2 ; nature deces ou iad, ou
# refusée), et il retire des deux sources de garantie_non_determinee (étape 3) les dossiers qui
# ne sont une unité pour aucune valeur de la garantie masquée ou du code refusé. Un dossier non
# retenu, ou dont le sinistre est hors de la vue, n'est pas hors nature.
.hors_nature_triangle <- function(vue, natures = .NATURES_TRIANGLE) {
  i <- apparier_cles(valeurs_vue(vue, "dossiers", "id_sinistre"), valeurs_vue(vue, "sinistres", "id_sinistre"))
  lue <- !is.na(i)
  lue[lue] <- vue$retenu$sinistres[i[lue]]
  nature <- valeurs_vue(vue, "sinistres", "nature_sinistre")[i]
  refusee <- lignes_refus_ligne_vue(vue, "sinistres", "nature_sinistre")[i]
  lue & !(refusee %in% TRUE) & cle_renseignee(nature) & !(nature %in% natures)
}

# --- Chain Ladder, écart-type de Mack et diagnostics (spécification de B3, partie B ; #247) ---

# Chain Ladder et écart-type de Mack sur le triangle reconstitué `triangle` (objet
# triangle_reconstitue), sous la queue déclarée `queue` = list(facteur, ecart_type_estimation,
# sigma) (f_ult fini > 0, s_ult et σ_ult finis >= 0 ; jugement d'expert, § B.3, M892 ; sans
# valeur par défaut). Rend le triangle, `methodes$chain_ladder` rempli (§ B.1 à § B.5, § B.8) :
# facteurs retenus (estimateur E1 de Mack 1993, p. 214, M890), base des facteurs (S_d, m_d, c_d),
# σ² et leur origine (`estime`, `extrapole` par la règle de Mack 1993, p. 217, convention 0,
# M893 ; `non_defini`), queue, ultimes, provisions, écarts-types de Mack et leurs parts processus
# et estimation par survenance (récursion de Mack 1999, p. 363-364, prolongée à la queue),
# provision totale (somme_montants(), F3), écart-type total et ses parts (Mack 1999, p. 366),
# motifs (liste fermée .MOTIFS_METHODE_TRIANGLE, un motif par grandeur non déterminée, NA_real_,
# jamais NaN, Inf ni facteur 1 d'office, F4 ; priorité du § B.5, M916, M917 ; un débordement
# en double précision rend le motif montant_non_fini, jamais une erreur interne, M923), signalements (`diagonale_nulle`,
# `facteur_sur_une_survenance`, et `tete_retiree` sous "retirer") et statuts (.STATUTS_CHAIN_LADDER, F6). Un triangle
# non_determine (motif triangle_non_determine) ou à diagonale partielle (§ B.4, M894) n'est pas
# calculé. Une queue hors contraintes, un objet d'une autre classe ou un cumulé hors du domaine
# du § B.0 (M922 : NA exactement au-delà de la diagonale, cellules finies >= 0) sont des
# erreurs internes (la validation du plan relève de B3b). Ne lit pas la vue ; sans point :
# appelée par la future famille de calcul (B3b) ; non exportée.
# Survenances de tête sans unité (spécification de B3b, § D.1 ; M899, M967) : `tete_sans_unite`,
# obligatoire, sans valeur par défaut, vaut "arreter" (motif strict de M891 : objet rendu
# identical() à celui d'avant l'argument, hors du champ `tete_sans_unite`) ou "retirer" (lignes
# 0 à h - 1 précédant la première ligne qui porte une unité, cumulé non nul sur une cellule
# observée, retirées : calcul sur le sous-triangle des lignes h à n - 1 et colonnes 0 à n - h - 1,
# la queue à l'âge n - h - 1, puis replacement dans l'objet de n survenances par .replacer_tete()) ;
# toute autre valeur, ou son absence, est une erreur interne (la validation du plan entre au
# rang 4b). Le champ `tete_sans_unite` de methodes$chain_ladder, après `queue`, porte la valeur
# déclarée sous les deux modes, motif global compris (M983, Q-155 (a)). Sans ligne qui porte une
# unité, rien n'est retiré. Un motif global (triangle non déterminé, diagonale partielle)
# l'emporte : rien n'est calculé ni retiré.
chain_ladder <- function(triangle, queue, tete_sans_unite) {
  .verifier_triangle(triangle, "chain_ladder")
  .verifier_queue(queue)
  if (missing(tete_sans_unite) || !is.character(tete_sans_unite) || length(tete_sans_unite) != 1L ||
        is.na(tete_sans_unite) || !(tete_sans_unite %in% .TETES_SANS_UNITE)) {
    stop("erreur interne de provie : chain_ladder() : `tete_sans_unite` doit valoir \"retirer\" ou \"arreter\"",
         call. = FALSE)
  }
  # forme canonique : l'ordre des noms passé par l'appelant ne change pas l'objet rendu
  queue <- list(facteur = queue$facteur, ecart_type_estimation = queue$ecart_type_estimation, sigma = queue$sigma)
  n <- length(triangle$survenance)
  surv <- triangle$survenance
  lib <- .libelles_facteurs(n)
  r <- .chain_ladder_vide(n, surv, lib, queue)
  r <- .avec_tete_sans_unite(r, tete_sans_unite)
  global <- .motif_global_triangle(triangle)
  if (!is.null(global)) {
    r$motifs <- .ligne_motif(global, "tout", "triangle", character(0))
    triangle$methodes$chain_ladder <- r
    return(triangle)
  }
  C <- .cumule_triangle(triangle)
  h <- 0L
  if (tete_sans_unite == "retirer") {
    porte <- vapply(seq_len(n), function(i) any(C[i, !is.na(C[i, ])] > 0), NA)
    if (any(porte)) h <- which(porte)[1L] - 1L
  }
  if (h > 0L) {
    k <- (h + 1L):n
    lib_k <- .libelles_facteurs(n - h)
    sous <- .chain_ladder_calcul(C[k, seq_len(n - h), drop = FALSE], surv[k], lib_k,
                                 .chain_ladder_vide(n - h, surv[k], lib_k, queue), queue)
    r <- .replacer_tete(r, sous, h, n, surv, lib)
  } else {
    r <- .chain_ladder_calcul(C, surv, lib, r, queue)
  }
  # aucune valeur de repli (F4) : jamais NaN ni Inf
  nombres <- c(unlist(r[c("facteurs_retenus", "sigma2", "ultimes", "provision", "ecart_type", "ecart_type_processus",
                          "ecart_type_estimation", "provision_totale", "ecart_type_total", "ecart_type_total_processus",
                          "ecart_type_total_estimation")]), r$base_facteurs$somme)
  if (any(is.nan(nombres) | is.infinite(nombres))) {
    stop("erreur interne de provie : chain_ladder() : valeur NaN ou infinie", call. = FALSE)
  }
  triangle$methodes$chain_ladder <- r
  triangle
}

# Chain Ladder et écart-type de Mack sur le cumulé C (n x n, forme du § A.5 vérifiée), libellés
# de survenance `surv` et de facteurs `lib`, sous la queue canonique `queue` : remplit `r` (forme
# de .chain_ladder_vide()) et le rend ; corps unique des deux modes de chain_ladder() (triangle
# entier, ou sous-triangle sous "retirer").
.chain_ladder_calcul <- function(C, surv, lib, r, queue) {
  n <- nrow(C)
  fs <- .facteurs_sigma2_triangle(C)
  K <- n - 1L
  f <- fs$facteurs
  s2 <- fs$sigma2
  r$facteurs_retenus[] <- f
  r$base_facteurs$somme <- fs$somme
  r$base_facteurs$positives <- fs$positives
  r$base_facteurs$nulles_puis_positives <- fs$nulles_puis_positives
  r$sigma2[] <- s2
  r$origine_sigma2[] <- fs$origine

  # ultimes et provisions (§ B.1) : récursion de gauche à droite depuis la diagonale ; une
  # diagonale nulle donne un ultime et une provision nuls, sans lire de facteur
  diagonale <- C[cbind(seq_len(n), rev(seq_len(n)))]
  chat <- matrix(NA_real_, n, n)
  lus <- function(i) if (n + 1L - i <= K) (n + 1L - i):K else integer(0)
  non_def <- logical(n)
  for (i in seq_len(n)) {
    k0 <- n + 1L - i
    if (diagonale[i] == 0) {
      chat[i, k0:n] <- 0
      next
    }
    chat[i, k0] <- diagonale[i]
    ks <- lus(i)
    if (anyNA(f[ks])) {
      non_def[i] <- TRUE
      next
    }
    for (k in ks) chat[i, k + 1L] <- chat[i, k] * f[k]
  }
  ult <- chat[, n] * queue$facteur
  # débordement de la projection (§ B.5, motif 6, erratum 1.1.4, M923) : un Ĉ[i, .] ou un ultime
  # non fini rend l'ultime, la provision et l'écart-type de la survenance non déterminés
  deborde <- !non_def & vapply(seq_len(n), function(i) !all(is.finite(c(chat[i, !is.na(chat[i, ])], ult[i]))), NA)
  ult[non_def | deborde] <- NA_real_
  r$ultimes[] <- ult
  r$provision[] <- ult - diagonale

  # écarts-types par survenance (§ B.1, § B.2) : un terme dont Ĉ[i, d] = 0 est nul et ne lit pas
  # σ²_d ; une diagonale nulle donne P = E = 0 sans lire de facteur. Priorité des motifs de
  # l'écart-type (§ B.5) : 7 > 4 > 8 > 9 > 6. Après une diagonale positive, Ĉ[i, d] = 0 n'arrive
  # que par un f non défini (motif 4) ou un dépassement par le bas : f_d = 0 annule les lignes de
  # base de la colonne d + 1, d'où S_{d+1} = 0 ; le terme P_d·f_d² reste porté dans ce cas.
  b2 <- fs$cellules_b2
  motif_et <- rep(NA_character_, n)
  # terme reporté x multiplié par g² : un terme nul reste exactement nul, sans lire g² (g² peut
  # déborder, 0·Inf rendrait NaN ; #247, M914) ; un x ou un g NA ou NaN se propage comme avant
  reporte <- function(x, g) if (!is.na(x) && x == 0 && !is.na(g)) 0 else x * g^2
  if (length(b2) == 0L) {
    for (i in which(!non_def)) {
      ks <- lus(i)
      ks <- ks[!is.na(chat[i, ks]) & chat[i, ks] > 0]
      manque <- ks[is.na(s2[ks])]
      if (length(manque) > 0L) {
        motif_et[i] <- if (any(manque <= K - 1L)) "variance_non_definie" else "extrapolation_impossible"
        next
      }
      if (deborde[i]) {
        motif_et[i] <- "montant_non_fini"
        next
      }
      p <- 0
      e <- 0
      if (diagonale[i] > 0) {
        for (k in lus(i)) {
          pos <- chat[i, k] > 0
          p <- (if (pos) chat[i, k] * s2[k] else 0) + reporte(p, f[k])
          e <- (if (pos) chat[i, k]^2 * s2[k] / fs$somme[k] else 0) + reporte(e, f[k])
        }
      }
      p <- chat[i, n] * queue$sigma^2 + reporte(p, queue$facteur)
      e <- chat[i, n]^2 * queue$ecart_type_estimation^2 + reporte(e, queue$facteur)
      if (!is.finite(p) || !is.finite(e)) {
        motif_et[i] <- "montant_non_fini"
        next
      }
      r$ecart_type[i] <- sqrt(p + e)
      r$ecart_type_processus[i] <- sqrt(p)
      r$ecart_type_estimation[i] <- sqrt(e)
    }
  }

  # totaux : provision (somme commune, F3 ; motif 5 > 6) ; écart-type (récursion de Mack 1999,
  # p. 366, sur A_d = {i >= n - 1 - d}, prolongée à la queue ; parts processus TP et estimation TE
  # par deux récursions séparées, § B.1, erratum 1.1.4, M925 ; motif 7 > 10 > 6)
  tot_non_fini <- FALSE
  if (!any(non_def) && !any(deborde)) {
    s <- somme_montants(r$provision)
    if (!s$non_fini) r$provision_totale <- s$montant else tot_non_fini <- TRUE
  }
  et_nd <- is.na(r$ecart_type)
  et_tot_non_fini <- FALSE
  if (length(b2) == 0L && !any(et_nd)) {
    tp <- 0
    te <- 0
    for (k in seq_len(K)) {
      sa <- sum(chat[(n + 1L - k):n, k])
      # une colonne sans Ĉ positif ni terme reporté n'est pas lue (f_d peut n'y être pas défini)
      if (sa > 0 || tp > 0 || te > 0) {
        if (sa > 0 && is.na(s2[k])) stop("erreur interne de provie : chain_ladder() : \u03c3\u00b2 non d\u00e9fini lu par le total", call. = FALSE)
        tp <- reporte(tp, f[k]) + (if (sa > 0) s2[k] * sa else 0)
        te <- reporte(te, f[k]) + (if (sa > 0) s2[k] / fs$somme[k] * sa^2 else 0)
      }
    }
    sn <- sum(chat[, n])
    tp <- reporte(tp, queue$facteur) + queue$sigma^2 * sn
    te <- reporte(te, queue$facteur) + queue$ecart_type_estimation^2 * sn^2
    if (is.finite(tp) && is.finite(te)) {
      r$ecart_type_total <- sqrt(tp + te)
      r$ecart_type_total_processus <- sqrt(tp)
      r$ecart_type_total_estimation <- sqrt(te)
    } else {
      et_tot_non_fini <- TRUE
    }
  }

  # motifs, dans l'ordre de la liste fermée (§ B.5), puis signalements
  m <- list()
  ajouter <- function(motif, grandeur, portee, elements) {
    if (length(elements) > 0L || portee == "triangle") m[[length(m) + 1L]] <<- .ligne_motif(motif, grandeur, portee, elements)
  }
  cellules <- if (length(b2) > 0L) paste0(surv[b2[, 1L]], "/", lib[b2[, 2L]]) else character(0)
  ajouter("somme_colonne_nulle", "facteurs_retenus", "colonne", lib[fs$motif_facteur %in% "somme_colonne_nulle"])
  ajouter("somme_colonne_nulle", "sigma2", "colonne", lib[fs$motif_sigma2 %in% "somme_colonne_nulle"])
  for (g in c("ultimes", "provision")) ajouter("facteur_non_defini", g, "survenance", surv[non_def])
  if (length(b2) == 0L) ajouter("facteur_non_defini", "ecart_type", "survenance", surv[non_def])
  if (any(non_def)) ajouter("provision_non_determinee", "provision_totale", "survenance", surv[non_def])
  for (g in c("ultimes", "provision")) ajouter("montant_non_fini", g, "survenance", surv[deborde])
  ajouter("montant_non_fini", "ecart_type", "survenance", surv[motif_et %in% "montant_non_fini"])
  if (!any(non_def) && any(deborde)) ajouter("montant_non_fini", "provision_totale", "survenance", surv[deborde])
  if (tot_non_fini) ajouter("montant_non_fini", "provision_totale", "triangle", character(0))
  if (et_tot_non_fini) ajouter("montant_non_fini", "ecart_type_total", "triangle", character(0))
  if (length(b2) > 0L) {
    col_b2 <- lib[fs$motif_sigma2 %in% "hypothese_mack_contredite"]
    ajouter("hypothese_mack_contredite", "sigma2", "cellule", cellules[lib[b2[, 2L]] %in% col_b2])
    ajouter("hypothese_mack_contredite", "ecart_type", "cellule", cellules)
    ajouter("hypothese_mack_contredite", "ecart_type_total", "cellule", cellules)
  }
  for (motif in c("variance_non_definie", "extrapolation_impossible")) {
    ajouter(motif, "sigma2", "colonne", lib[fs$motif_sigma2 %in% motif])
    ajouter(motif, "ecart_type", "survenance", surv[motif_et %in% motif])
  }
  if (length(b2) == 0L && any(et_nd)) ajouter("ecart_type_non_determine", "ecart_type_total", "survenance", surv[et_nd])
  r$motifs <- .lier_motifs(m)
  sig <- list()
  if (any(diagonale == 0)) sig[[1L]] <- .ligne_signalement("diagonale_nulle", "survenance", surv[diagonale == 0])
  if (any(fs$positives %in% 1L)) {
    sig[[length(sig) + 1L]] <- .ligne_signalement("facteur_sur_une_survenance", "colonne", lib[fs$positives %in% 1L])
  }
  r$signalements <- do.call(rbind, c(list(.signalements_vides()), sig))
  rownames(r$signalements) <- NULL
  r
}

# Replacement du calcul `sous` du sous-triangle (lignes h + 1 à n, colonnes 1 à n - h, indices à
# partir de 1) dans `r`, objet de n survenances (spécification de B3b, § D.1, point 3, (a) à
# (g)) : facteurs, base et σ² des colonnes d <= n - h - 2 (indices à partir de 0) pris du
# sous-triangle (identiques à ceux du triangle entier pour les facteurs et pour d <= n - h - 3 :
# une ligne nulle n'entre dans aucun facteur ni σ² ; σ²_{n-h-2} est le terme extrapolé du
# sous-triangle) ; colonnes d >= n - h - 1 : facteur et σ² NA, motif somme_colonne_nulle, base
# (0, 0, 0) (valeurs du triangle entier, dont les lignes de base y sont toutes retirées) ;
# lignes retirées : ultime et provision 0, écarts-types 0, ou NA si une cellule contredit le
# modèle (§ B.2 : toutes les survenances) ; totaux, autres motifs du sous-triangle ;
# signalements du sous-triangle, `diagonale_nulle` étendu aux lignes retirées (leur diagonale
# est nulle), puis `tete_retiree` (portée survenance, libellés retirés).
.replacer_tete <- function(r, sous, h, n, surv, lib) {
  k <- (h + 1L):n
  retirees <- surv[seq_len(h)]
  d <- seq_len(n - h - 1L)
  d_nulles <- setdiff(seq_along(lib), d)
  nulles <- lib[d_nulles]
  base <- c("somme", "positives", "nulles_puis_positives")
  r$facteurs_retenus[d] <- sous$facteurs_retenus
  r$sigma2[d] <- sous$sigma2
  r$origine_sigma2[d] <- sous$origine_sigma2
  r$base_facteurs[d, base] <- sous$base_facteurs[, base]
  r$base_facteurs[d_nulles, base] <- list(0, 0L, 0L)
  contredit <- any(sous$motifs$motif == "hypothese_mack_contredite")
  for (g in c("ultimes", "provision", "ecart_type", "ecart_type_processus", "ecart_type_estimation")) {
    r[[g]][k] <- sous[[g]]
    r[[g]][seq_len(h)] <- if (contredit && startsWith(g, "ecart_type")) NA_real_ else 0
  }
  for (g in c("provision_totale", "ecart_type_total", "ecart_type_total_processus", "ecart_type_total_estimation")) {
    r[[g]] <- sous[[g]]
  }
  # somme_colonne_nulle (facteurs puis σ², premières lignes possibles après les motifs globaux)
  # réunit les colonnes nulles du sous-triangle et les colonnes d >= n - h - 1
  m <- sous$motifs
  scn <- m$motif == "somme_colonne_nulle"
  elements <- function(x) if (length(x) == 1L && nzchar(x)) strsplit(x, ";", fixed = TRUE)[[1L]] else character(0)
  colonnes <- function(g) c(elements(m$elements[scn & m$grandeur == g]), nulles)
  r$motifs <- .lier_motifs(list(.ligne_motif("somme_colonne_nulle", "facteurs_retenus", "colonne", colonnes("facteurs_retenus")),
                                .ligne_motif("somme_colonne_nulle", "sigma2", "colonne", colonnes("sigma2")),
                                m[!scn, , drop = FALSE]))
  sig <- sous$signalements
  dn <- sig$signalement == "diagonale_nulle"
  r$signalements <- rbind(.ligne_signalement("diagonale_nulle", "survenance", c(retirees, elements(sig$elements[dn]))),
                          sig[!dn, , drop = FALSE], .ligne_signalement("tete_retiree", "survenance", retirees))
  rownames(r$signalements) <- NULL
  r
}

# Champ `tete_sans_unite` de methodes$chain_ladder, placé après `queue` (§ D.1, point 3, (h)).
.avec_tete_sans_unite <- function(r, tete_sans_unite) {
  i <- match("queue", names(r))
  c(r[seq_len(i)], list(tete_sans_unite = tete_sans_unite), r[-seq_len(i)])
}

# Diagnostics du triangle reconstitué `triangle` (spécification de B3, § B.4 et § B.6 ; M894,
# M895) : rend le triangle, `facteurs_individuels` (valeurs F[i, d] = C[i, d + 1] / C[i, d] si
# C[i, d] > 0, causes par cellule : observe, non_observe, base_nulle, base_nulle_puis_positive,
# diagonale_partielle ; statut exact) et `diagnostics` rempli : résidus de Mack (1994, p. 125)
# et résidus standardisés r / σ_d si σ²_d est estimé et > 0, jamais avec le σ² extrapolé (causes
# de F plus facteur_non_defini, variance_extrapolee, variance_nulle, variance_non_definie ;
# exact ; § B.6, erratum 1.1.4, M915), test de corrélation des facteurs successifs (Mack 1994,
# annexe G, généralisé : rangs moyens, poids m - 1 ; asymptotique, bornes à z_0,75) et test
# calendaire (annexe H, généralisé : médiane, égaux éliminés, moments exacts de la loi
# binomiale ; asymptotique, bornes à z_0,975), et leurs motifs. Ne dépend pas de la queue ; lit
# les facteurs et les σ² par .facteurs_sigma2_triangle(), comme chain_ladder(). Aucun verdict.
# Sans point : appelée par la future famille de calcul (B3b) ; non exportée.
diagnostiquer_triangle <- function(triangle) {
  .verifier_triangle(triangle, "diagnostiquer_triangle")
  n <- length(triangle$survenance)
  surv <- triangle$survenance
  lib <- .libelles_facteurs(n)
  fi <- list(valeurs = NULL, causes = NULL, statut = "exact")
  dg <- list(residus = list(valeurs = NULL, standardises = NULL, causes = NULL, statut = "exact"),
             correlation = list(paires = NULL, T = NA_real_, variance = NA_real_, u = NA_real_,
                                bornes = c(NA_real_, NA_real_), fausse_alarme = 0.5, statut = "asymptotique"),
             calendaire = list(diagonales = NULL, Z = NA_real_, esperance = NA_real_, variance = NA_real_,
                               u = NA_real_, bornes = c(NA_real_, NA_real_), fausse_alarme = 0.05,
                               statut = "asymptotique"),
             motifs = .motifs_methode_vides())
  rendre <- function(m) {
    dg$motifs <- .lier_motifs(m)
    triangle$facteurs_individuels <- fi
    triangle$diagnostics <- dg
    triangle
  }
  if (identical(triangle$statut, "non_determine")) return(rendre(list(.ligne_motif("triangle_non_determine", "tout", "triangle", character(0)))))
  C <- .cumule_triangle(triangle)
  K <- n - 1L
  noms <- list(survenance = surv, facteur = lib)
  fv <- matrix(NA_real_, n, K, dimnames = noms)
  fc <- matrix("non_observe", n, K, dimnames = noms)
  for (k in seq_len(K)) {
    for (i in seq_len(n - k)) {
      a <- C[i, k]
      b <- C[i, k + 1L]
      if (a > 0) {
        fv[i, k] <- b / a
        fc[i, k] <- "observe"
      } else {
        fc[i, k] <- if (b == 0) "base_nulle" else "base_nulle_puis_positive"
      }
    }
  }
  if (!isTRUE(triangle$arrete_fin_de_periode)) {
    # numérateur sur la dernière diagonale (i + d + 1 = n - 1, indices à partir de 0)
    for (k in seq_len(K)) fc[n - k, k] <- "diagonale_partielle"
    fi$valeurs <- fv
    fi$causes <- fc
    return(rendre(lapply(c("residus", "correlation", "calendaire"),
                         function(g) .ligne_motif("diagonale_partielle", g, "triangle", character(0)))))
  }
  fi$valeurs <- fv
  fi$causes <- fc
  fs <- .facteurs_sigma2_triangle(C)
  m <- list()

  # résidus (Mack 1994, p. 125) ; standardisés si σ²_d est estimé (origine `estime`) et > 0 ; le
  # σ²_{n-2} extrapolé n'en standardise aucun (variance_extrapolee, avant variance_nulle, M915)
  rv <- matrix(NA_real_, n, K, dimnames = noms)
  rs <- rv
  rc <- fc
  for (k in seq_len(K)) {
    for (i in which(fc[, k] == "observe")) {
      if (is.na(fs$facteurs[k])) {
        rc[i, k] <- "facteur_non_defini"
        next
      }
      rv[i, k] <- (C[i, k + 1L] - fs$facteurs[k] * C[i, k]) / sqrt(C[i, k])
      if (is.na(fs$sigma2[k])) {
        rc[i, k] <- "variance_non_definie"
      } else if (fs$origine[k] == "extrapole") {
        rc[i, k] <- "variance_extrapolee"
      } else if (fs$sigma2[k] == 0) {
        rc[i, k] <- "variance_nulle"
      } else {
        rs[i, k] <- rv[i, k] / sqrt(fs$sigma2[k])
      }
    }
  }
  dg$residus$valeurs <- rv
  dg$residus$standardises <- rs
  dg$residus$causes <- rc

  # corrélation des facteurs successifs (Mack 1994, annexe G) : d = 1 .. n - 3 (indices à partir
  # de 0), paires où F[i, d - 1] et F[i, d] sont définis
  if (n < 4L) {
    m[[length(m) + 1L]] <- .ligne_motif("diagnostic_triangle_trop_court", "correlation", "triangle", character(0))
  } else {
    ds <- 2:(n - 2L)
    td <- rep(NA_real_, length(ds))
    np <- integer(length(ds))
    for (j in seq_along(ds)) {
      k <- ds[j]
      lignes <- seq_len(n - k)
      x <- fv[lignes, k - 1L]
      y <- fv[lignes, k]
      p <- !is.na(x) & !is.na(y)
      np[j] <- sum(p)
      if (np[j] < 2L) next
      rx <- rank(x[p])
      ry <- rank(y[p])
      if (all(rx == rx[1L]) || all(ry == ry[1L])) next
      dx <- rx - mean(rx)
      dy <- ry - mean(ry)
      td[j] <- sum(dx * dy) / sqrt(sum(dx^2) * sum(dy^2))
    }
    dg$correlation$paires <- data.frame(facteurs = paste(lib[ds - 1L], lib[ds], sep = " / "), paires = np, T_d = td,
                                        stringsAsFactors = FALSE)
    if (all(is.na(td))) {
      m[[length(m) + 1L]] <- .ligne_motif("aucune_paire_informative", "correlation", "triangle", character(0))
    } else {
      w <- np[!is.na(td)] - 1L
      v <- 1 / sum(w)
      dg$correlation$T <- sum(w * td[!is.na(td)]) / sum(w)
      dg$correlation$variance <- v
      dg$correlation$u <- dg$correlation$T / sqrt(v)
      dg$correlation$bornes <- c(-1, 1) * stats::qnorm(0.75) * sqrt(v)
    }
  }

  # effet calendaire (Mack 1994, annexe H) : colonnes d = 0 .. n - 3, médiane des facteurs
  # définis, L (au-dessus) et S (au-dessous), égaux éliminés ; diagonale t = i + d + 1 retenue si
  # L_t + S_t >= 2
  if (n < 3L) {
    m[[length(m) + 1L]] <- .ligne_motif("diagnostic_triangle_trop_court", "calendaire", "triangle", character(0))
  } else {
    lab <- matrix("", n, K)
    for (k in seq_len(n - 2L)) {
      lignes <- seq_len(n - k)
      x <- fv[lignes, k]
      p <- !is.na(x)
      if (!any(p)) next
      med <- stats::median(x[p])
      lab[lignes[p & x > med], k] <- "L"
      lab[lignes[p & x < med], k] <- "S"
    }
    tab <- list()
    for (t in seq_len(K)) {
      k <- seq_len(min(t, n - 2L))
      l <- lab[cbind(t + 1L - k, k)]
      nl <- sum(l == "L")
      ns <- sum(l == "S")
      nt <- nl + ns
      if (nt < 2L) next
      z <- 0:nt
      pz <- stats::dbinom(z, nt, 0.5)
      mz <- pmin(z, nt - z)
      e <- sum(mz * pz)
      tab[[length(tab) + 1L]] <- data.frame(diagonale = t, L = nl, S = ns, N = nt, Z = min(nl, ns), esperance = e,
                                            variance = sum(mz^2 * pz) - e^2)
    }
    tab <- do.call(rbind, tab)
    if (is.null(tab) || sum(tab$variance) == 0) {
      m[[length(m) + 1L]] <- .ligne_motif("aucune_diagonale_informative", "calendaire", "triangle", character(0))
    } else {
      rownames(tab) <- NULL
      v <- sum(tab$variance)
      dg$calendaire$diagonales <- tab
      dg$calendaire$Z <- sum(tab$Z)
      dg$calendaire$esperance <- sum(tab$esperance)
      dg$calendaire$variance <- v
      dg$calendaire$u <- (dg$calendaire$Z - dg$calendaire$esperance) / sqrt(v)
      dg$calendaire$bornes <- dg$calendaire$esperance + c(-1, 1) * stats::qnorm(0.975) * sqrt(v)
    }
  }
  rendre(m)
}

# Facteurs et σ² d'un triangle cumulé C (matrice réelle n x n, NA au-delà de la diagonale) :
# l'implémentation unique de chain_ladder() et de diagnostiquer_triangle() (§ B.1, § B.2,
# § B.5). Pour k = 1 .. n - 1 (facteur f_d, d = k - 1, lignes de base 1 .. n - k) : somme S_d,
# positives m_d, nulles_puis_positives c_d ; facteur Σ C[., k + 1] / S_d si S_d > 0 (E1, toutes
# les lignes de base), sinon NA (somme_colonne_nulle) ; σ²_d (d <= n - 3) estimé sur les m_d
# lignes positives (diviseur m_d - 1) si c_d = 0 et m_d >= 2, sinon NA (hypothese_mack_contredite
# si c_d > 0, variance_non_definie si m_d <= 1) ; σ²_{n-2} extrapolé par min(σ⁴_{n-3} /
# σ²_{n-4}, σ²_{n-4}, σ²_{n-3}), 0 si σ²_{n-4} = 0, si n >= 4 et les deux termes sont estimés,
# sinon NA (extrapolation_impossible) ; S_d = 0 l'emporte. Cellules B.2 (C[i, d] = 0 < C[i, d + 1])
# en matrice (ligne, k), triées par k puis ligne.
.facteurs_sigma2_triangle <- function(C) {
  n <- nrow(C)
  K <- n - 1L
  f <- rep(NA_real_, K)
  s <- numeric(K)
  mp <- integer(K)
  cz <- integer(K)
  s2 <- rep(NA_real_, K)
  origine <- rep("non_defini", K)
  motif_f <- rep(NA_character_, K)
  motif_s <- rep(NA_character_, K)
  b2 <- matrix(integer(0), 0L, 2L)
  for (k in seq_len(K)) {
    lignes <- seq_len(n - k)
    a <- C[lignes, k]
    b <- C[lignes, k + 1L]
    s[k] <- sum(a)
    mp[k] <- sum(a > 0)
    nz <- which(a == 0 & b > 0)
    cz[k] <- length(nz)
    if (cz[k] > 0L) b2 <- rbind(b2, cbind(nz, k))
    if (s[k] > 0) {
      f[k] <- sum(b) / s[k]
    } else {
      motif_f[k] <- "somme_colonne_nulle"
    }
  }
  for (k in seq_len(K)) {
    if (!is.na(motif_f[k])) {
      motif_s[k] <- "somme_colonne_nulle"
    } else if (k <= K - 1L) {
      if (cz[k] > 0L) {
        motif_s[k] <- "hypothese_mack_contredite"
      } else if (mp[k] <= 1L) {
        motif_s[k] <- "variance_non_definie"
      } else {
        lignes <- seq_len(n - k)
        a <- C[lignes, k]
        b <- C[lignes, k + 1L]
        p <- a > 0
        s2[k] <- sum((b[p] - f[k] * a[p])^2 / a[p]) / (mp[k] - 1L)
        origine[k] <- "estime"
      }
    }
  }
  if (K >= 1L && is.na(motif_s[K])) {
    if (K >= 3L && origine[K - 1L] == "estime" && origine[K - 2L] == "estime") {
      a1 <- s2[K - 1L]
      a2 <- s2[K - 2L]
      s2[K] <- if (a2 == 0) 0 else min(a1^2 / a2, a2, a1)
      origine[K] <- "extrapole"
    } else {
      motif_s[K] <- "extrapolation_impossible"
    }
  }
  dimnames(b2) <- NULL
  list(facteurs = f, somme = s, positives = mp, nulles_puis_positives = cz, sigma2 = s2, origine = origine,
       motif_facteur = motif_f, motif_sigma2 = motif_s, cellules_b2 = if (nrow(b2) > 0L) b2 else integer(0))
}

# Libellés des facteurs d'un triangle de n périodes : "0-1", "1-2", ... (§ B.0).
.libelles_facteurs <- function(n) {
  if (n < 2L) return(character(0))
  paste0(seq_len(n - 1L) - 1L, "-", seq_len(n - 1L))
}

# Précondition des fonctions de la partie B : objet triangle_reconstitue de statut connu, au moins
# une période de survenance.
.verifier_triangle <- function(triangle, fonction) {
  if (!inherits(triangle, "triangle_reconstitue") ||
        !(identical(triangle$statut, "reconstitue") || identical(triangle$statut, "non_determine"))) {
    stop("erreur interne de provie : ", fonction, "() : `triangle` doit \u00eatre un objet triangle_reconstitue de statut reconstitue ou non_determine",
         call. = FALSE)
  }
  if (length(triangle$survenance) < 1L) {
    stop("erreur interne de provie : ", fonction, "() : `triangle` doit avoir au moins une p\u00e9riode de survenance",
         call. = FALSE)
  }
  invisible(NULL)
}

# Queue déclarée (§ B.3) : list(facteur, ecart_type_estimation, sigma), trois réels finis ;
# facteur > 0, les deux écarts-types >= 0 ; toute autre valeur est une erreur interne.
.verifier_queue <- function(queue) {
  noms <- c("facteur", "ecart_type_estimation", "sigma")
  reel <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  ok <- is.list(queue) && !is.null(names(queue)) && identical(sort(names(queue), method = "radix"), sort(noms, method = "radix")) &&
    all(vapply(queue, reel, NA))
  if (!ok || queue$facteur <= 0 || queue$ecart_type_estimation < 0 || queue$sigma < 0) {
    stop("erreur interne de provie : chain_ladder() : `queue` doit \u00eatre list(facteur, ecart_type_estimation, sigma), r\u00e9els finis, facteur > 0, \u00e9carts-types >= 0",
         call. = FALSE)
  }
  invisible(NULL)
}

# Motif qui arrête toute la partie B : triangle non déterminé (§ B.5, motif 1), puis diagonale
# partielle (§ B.4) ; NULL sinon.
.motif_global_triangle <- function(triangle) {
  if (identical(triangle$statut, "non_determine")) return("triangle_non_determine")
  if (!isTRUE(triangle$arrete_fin_de_periode)) return("diagonale_partielle")
  NULL
}

# Cumulé réel d'un triangle reconstitué : matrice n x n, NA exactement au-delà de la diagonale,
# cellules observées finies et >= 0 (précondition ; sinon erreur interne).
.cumule_triangle <- function(triangle) {
  n <- length(triangle$survenance)
  C <- triangle$cumule
  futur <- outer(seq_len(n) - 1L, seq_len(n) - 1L, `+`) > n - 1L
  if (!is.matrix(C) || !is.numeric(C) || !identical(dim(C), c(n, n)) || !identical(unname(is.na(C)), futur) ||
        any(!is.finite(C[!futur])) || any(C[!futur] < 0)) {
    stop("erreur interne de provie : cumul\u00e9 du triangle hors de la forme du \u00a7 A.5", call. = FALSE)
  }
  C <- matrix(as.numeric(C), n, n)
  C
}

# methodes$chain_ladder sans calcul : toutes les grandeurs à NA_real_ (base à NA, σ² non définis).
.chain_ladder_vide <- function(n, surv, lib, queue) {
  na_f <- stats::setNames(rep(NA_real_, length(lib)), lib)
  na_s <- stats::setNames(rep(NA_real_, n), surv)
  list(facteurs_retenus = na_f,
       base_facteurs = data.frame(facteur = lib, somme = rep(NA_real_, length(lib)), positives = rep(NA_integer_, length(lib)),
                                  nulles_puis_positives = rep(NA_integer_, length(lib)), stringsAsFactors = FALSE),
       sigma2 = na_f, origine_sigma2 = stats::setNames(rep("non_defini", length(lib)), lib), queue = queue,
       ultimes = na_s, provision = na_s, ecart_type = na_s, ecart_type_processus = na_s, ecart_type_estimation = na_s,
       provision_totale = NA_real_, ecart_type_total = NA_real_, ecart_type_total_processus = NA_real_,
       ecart_type_total_estimation = NA_real_, motifs = .motifs_methode_vides(), signalements = .signalements_vides(),
       statuts = .STATUTS_CHAIN_LADDER, qualification_ecart_type = .QUALIFICATION_ECART_TYPE)
}

# Motifs de la partie B (§ B.5) : data.frame (motif, grandeur, portee, elements), éléments en tri
# radix joints par « ; ».
.motifs_methode_vides <- function() {
  data.frame(motif = character(0), grandeur = character(0), portee = character(0), elements = character(0),
             stringsAsFactors = FALSE)
}

.ligne_motif <- function(motif, grandeur, portee, elements) {
  if (!(motif %in% .MOTIFS_METHODE_TRIANGLE) || !(grandeur %in% .GRANDEURS_MOTIFS_TRIANGLE)) {
    stop("erreur interne de provie : motif ou grandeur hors de la liste ferm\u00e9e du \u00a7 B.5", call. = FALSE)
  }
  data.frame(motif = motif, grandeur = grandeur, portee = portee,
             elements = paste(sort(elements, method = "radix"), collapse = ";"), stringsAsFactors = FALSE)
}

.lier_motifs <- function(m) {
  x <- do.call(rbind, c(list(.motifs_methode_vides()), m))
  rownames(x) <- NULL
  x
}

# Signalements (§ B.5, non bloquants) : data.frame (signalement, portee, elements).
.signalements_vides <- function() {
  data.frame(signalement = character(0), portee = character(0), elements = character(0), stringsAsFactors = FALSE)
}

.ligne_signalement <- function(signalement, portee, elements) {
  data.frame(signalement = signalement, portee = portee, elements = paste(sort(elements, method = "radix"), collapse = ";"),
             stringsAsFactors = FALSE)
}

# --- Composante `nombre` d'un poste combiné (spécification de B3b, § D.4 à § D.8 ; #259) ---

# Ordre de priorité des motifs de l'écart-type d'une survenance (§ B.5, motifs 7, 8, 9 et 6 ;
# motif 4 en dernier, le poste étant alors arrêté) et grandeurs dont un motif arrête le poste
# (§ D.7, (ii) b : motifs 1, 2, 4, 5 et 6 sur ces grandeurs ; Q13).
.MOTIFS_ECART_TYPE_UNITE <- c("hypothese_mack_contredite", "variance_non_definie", "extrapolation_impossible",
                              "montant_non_fini", "facteur_non_defini")
.GRANDEURS_ARRET_COMPOSANTE <- c("tout", "ultimes", "provision", "provision_totale")

# Point d'appel de composante de la famille « triangle » (ADR 0013, points 2, 3, 24 et 25 ;
# spécification de B3b, § D.4) : `vue` (vue_a_date()), `plan` (canonique), `tables` (tables
# résolues ; non lues en B3b), `catalogue` (catalogue_garanties()), `garantie`, `poste`,
# `composante` (seule sa déclaration plan$postes[[garantie]][[poste]][[composante]] est lue :
# méthode du catalogue et paramètres periode, maille, queue, tete_sans_unite ; la maille, nom
# d'une segmentation de plan$perimetre$segmentations ou "ensemble", est passée sous sa forme
# canonique). Enchaîne reconstituer_triangles(), puis, pour chaque triangle (segments en tri
# radix), diagnostiquer_triangle() et la méthode, choisie par un switch() sur l'estimateur de
# METHODES_TRIANGLE (grandeur du triangle contrôlée). Rend list(unites, arret, refus_ligne,
# indicateurs, population, segments, triangles, motifs) :
#   - unites : une ligne par période de survenance de chaque triangle (lignes vides comprises,
#     U1), triée par segment puis par début : segment, survenance, debut, fin (Date, bornes de la
#     période), valeur (N̂, provision de la méthode), statut_resultat (`exact`, § B.8),
#     variance_processus et variance_estimation (carrés des parts de Mack), motif_variance
#     (motif de l'écart-type de la survenance, .MOTIFS_ECART_TYPE_UNITE, ou NA), diagonale
#     (integer), ultime, retiree (logical) ; aucune ligne pour une composante arrêtée ;
#   - arret : list(motif, identifiant), ou NA : (a) causes de la reconstitution (`motifs` non
#     vide : motif de sa première ligne ; identifiant : premier de ses identifiants, sinon son
#     segment, sinon NA ; Q17) ; (b) méthode, triangles en tri radix : premier triangle dont une
#     ligne de motifs porte sur une grandeur de .GRANDEURS_ARRET_COMPOSANTE, motif le premier
#     dans l'ordre de la liste fermée du § B.5, identifiant « segment/premier élément » ou
#     « segment » pour une portée triangle ;
#   - refus_ligne : exposition aux lignes de portée ligne de refus_tables (.exposition_triangle()) ;
#   - indicateurs : aucun en B3b (data.frame vide) ;
#   - population : segment, survenance, id_dossier, id_sinistre (réunion des `unites` des
#     triangles) ;
#   - segments : segment de chaque unité pour chaque segmentation déclarée (segments_survenances()) ;
#   - triangles, motifs : valeur de la reconstitution, triangles complétés de leurs diagnostics et
#     de leur méthode (source de la restitution, rang 5a).
# Méthode de colonne ouverture_rente vraie (deces_tardifs_taux_ouverture ; spécification de B4c,
# § 3 ; #326) : garantie liée et taux d'ouverture τ lus par lien_ouverture() (`garanties`,
# référentiel .REFERENTIEL_OUVERTURE_TRIANGLE) ; triangle de la garantie liée, population
# restreinte à la garantie `garantie` (reconstituer_triangles(), `restriction`), exposition de
# même ; par unité, deces = N̂ (provision de la méthode, identique à ultime - diagonale),
# taux_ouverture = τ, valeur = deces * taux_ouverture (nombre de rentes) ; statut `exact` si
# N̂ = 0, `jugement_expert` sinon (τ déclaré sans diagnostic, § 3.3) ; parts de variance (§ 3.5,
# somme composée, B nombre de rentes ouvertes par décès) : garantie à un bénéficiaire (Bernoulli),
# variance_processus = τ² P + N̂ τ (1 - τ), variance_estimation = τ² E ; à plusieurs, là où N̂ ≠ 0,
# NA et motif .MOTIF_VARIANCE_OUVERTURE (à défaut d'un motif de Mack, gardé), τ² P et τ² E
# ailleurs (erratum du § 3.5) ; indicateurs : une ligne
# .INDICATEURS_SANS_DECES (.rentes_sans_deces_triangle()), sauf arrêt par la reconstitution.
# Lien qui porte une probabilité d'ouverture π selon l'âge et le sexe de l'assuré décédé (capital dû au second décès ;
# spécification de B6b, § 4.3 et § 7.1 ; #446) : taux d'une unité ω, moyenne de π sur les décès du triangle de son
# segment (.ouverture_moyenne_triangle()), une ligne .INDICATEUR_PROBABILITE par segment ; IAD retirées de la
# population si le plan déclare qu'elle n'ouvre pas le droit. Ordre : causes de la reconstitution ; refus du sexe ou de
# la naissance d'un assuré décédé ; arrêts de la méthode ; aucun π connu dans un segment (parametre_non_determine,
# identifiant le segment), même si N̂ = 0 ; puis, si la vue porte une IAD couverte dont le plan ne déclare pas l'effet et
# si le bilan n'arrête pas le poste, refus plan_incomplet (refuser_iad_absente() de `donnees`). Segment sans aucun
# décès : ω NA, N̂ x ω = 0, `exact` (M1484).
# Une méthode hors de METHODES_TRIANGLE ou une grandeur discordante sont des erreurs internes.
# Sans point : appelée par l'orchestration (`calculer_provisions`) ; non exportée.
composante_triangle <- function(vue, plan, tables, catalogue, garantie, poste, composante) {
  if (!inherits(vue, "vue_provie")) stop("composante_triangle() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  interne <- function(...) stop("erreur interne de provie : composante_triangle() : ", ..., call. = FALSE)
  declaration <- plan$postes[[garantie]][[poste]][[composante]]
  code <- declaration[["methode"]]
  par <- declaration[["parametres"]]
  mt <- METHODES_TRIANGLE[METHODES_TRIANGLE$code %in% code, , drop = FALSE]
  if (nrow(mt) != 1L) interne("m\u00e9thode ", paste(code, collapse = ", "), " hors de METHODES_TRIANGLE")
  maille <- if (identical(par$maille, "ensemble")) "ensemble" else plan$perimetre$segmentations[par$maille]
  if (!identical(par$maille, "ensemble") && (length(maille) != 1L || is.null(maille[[1L]]))) {
    interne("maille ", par$maille, " absente des segmentations du plan")
  }
  # garantie reconstituée et restriction (spécification de B4c, § 3.2 à § 3.4)
  lien <- NULL
  garantie_rec <- garantie
  restriction <- NULL
  natures <- .NATURES_TRIANGLE
  if (mt$ouverture_rente) {
    lien <- lien_ouverture(catalogue, plan, garantie, .REFERENTIEL_OUVERTURE_TRIANGLE)
    garantie_rec <- lien$garantie_liee
    restriction <- garantie
  }
  par_probabilite <- !is.null(lien$probabilite_ouverture)
  if (par_probabilite) {
    iad <- effet_iad_conjoint(catalogue, plan, garantie, .REFERENTIEL_OUVERTURE_TRIANGLE)
    if (identical(iad$effet, EFFETS_IAD[2L])) natures <- setdiff(.NATURES_TRIANGLE, "iad")
  }
  rec <- reconstituer_triangles(vue, garantie_rec, mt$grandeur, par$periode, maille, restriction, natures)
  triangles <- lapply(rec$triangles, function(t) {
    t <- diagnostiquer_triangle(t)
    if (!identical(t$grandeur, mt$grandeur)) interne("grandeur ", t$grandeur, " du triangle, ", mt$grandeur, " attendue")
    switch(mt$estimateur,
      chain_ladder = chain_ladder(t, par$queue, par$tete_sans_unite),
      interne("estimateur ", mt$estimateur, " sans branche de calcul"))
  })
  segmentation <- if (identical(par$maille, "ensemble")) "ensemble" else par$maille
  sortie <- list(unites = .unites_nombre_vides(), arret = NA,
                 refus_ligne = .exposition_triangle(vue, garantie_rec, maille, par$periode, restriction, natures, par_probabilite),
                 indicateurs = data.frame(regle = character(0), poste = character(0), garantie = character(0),
                                          valeur_regle = numeric(0), valeur_retenue = numeric(0), depassement = logical(0),
                                          detail = character(0), stringsAsFactors = FALSE),
                 population = data.frame(segment = character(0), survenance = character(0), id_dossier = character(0),
                                         id_sinistre = character(0), stringsAsFactors = FALSE),
                 segments = data.frame(segment_maille = character(0), survenance = character(0),
                                       segmentation = character(0), segment = character(0), stringsAsFactors = FALSE),
                 triangles = triangles, motifs = rec$motifs)
  # (a) causes de la reconstitution (§ D.7, (ii) a ; Q17)
  if (nrow(rec$motifs) > 0L) {
    m <- rec$motifs[1L, , drop = FALSE]
    ids <- if (nzchar(m$identifiants)) strsplit(m$identifiants, ";", fixed = TRUE)[[1L]] else character(0)
    sortie$arret <- list(motif = m$motif, identifiant = if (length(ids)) ids[1L] else if (!is.na(m$segment)) m$segment else
      NA_character_)
    return(sortie)
  }
  if (!is.null(lien)) {
    sans_deces <- .rentes_sans_deces_triangle(vue, garantie, lien, par$periode, poste, natures)
    if (par_probabilite) {
      ouverture <- .ouverture_moyenne_triangle(vue, triangles, lien$probabilite_ouverture, plan$conventions$age)
      if (!is.null(ouverture$arret)) {
        sortie$arret <- ouverture$arret
        return(sortie)
      }
      sans_deces <- rbind(.indicateurs_ouverture_triangle(ouverture$segments, poste, garantie), sans_deces)
    }
    sortie$indicateurs <- rbind(sortie$indicateurs, sans_deces)
  }
  # (b) motifs de la méthode qui portent sur la provision (§ D.7, (ii) b ; Q13)
  arret <- .arret_methode_triangle(triangles, mt$estimateur)
  if (!is.null(arret)) {
    sortie$arret <- arret
    return(sortie)
  }
  if (par_probabilite) {
    s <- ouverture$segments
    sans_pi <- s$segment[s$deces > 0L & s$ecartes == s$deces]
    if (length(sans_pi)) {
      sortie$arret <- list(motif = "parametre_non_determine", identifiant = sans_pi[1L])
      return(sortie)
    }
    if (is.null(iad)) {
      pa <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())$postes
      if (all(is.na(pa$motif_arret[pa$garantie == garantie & pa$poste == poste]))) {
        refuser_iad_absente(vue, "triangle", chemin_iad_conjoint(catalogue, garantie))
      }
    }
  }
  unites <- do.call(rbind, c(list(.unites_nombre_vides()), lapply(triangles, function(t) .unites_nombre(t, mt$estimateur))))
  unites <- unites[order(unites$segment, as.numeric(unites$debut), method = "radix"), , drop = FALSE]
  rownames(unites) <- NULL
  if (par_probabilite) {
    j <- match(unites$segment, s$segment)
    lien$taux_ouverture <- s$taux[j]
    lien$sans_deces <- s$deces[j] == 0L
  }
  if (!is.null(lien)) unites <- .unites_ouverture(unites, lien)
  population <- do.call(rbind, c(list(sortie$population), lapply(triangles, function(t) {
    data.frame(segment = rep(t$segment, nrow(t$unites)), survenance = t$unites$survenance, id_dossier = t$unites$id_dossier,
               id_sinistre = t$unites$id_sinistre, stringsAsFactors = FALSE)
  })))
  rownames(population) <- NULL
  sortie$unites <- unites
  sortie$population <- population
  sortie$segments <- segments_survenances(unites, plan$perimetre$segmentations, segmentation)
  sortie
}

# Arrêt de la composante nombre par la méthode (spécification de B3b, § D.7, (ii) b ; Q13) :
# triangles `triangles` (liste, segments en tri radix) calculés par l'estimateur `estimateur` ;
# premier triangle dont une ligne de methodes[[estimateur]]$motifs porte sur une grandeur de
# .GRANDEURS_ARRET_COMPOSANTE (motifs 1, 2, 4, 5 et 6 sur ces grandeurs) : list(motif, le premier
# dans l'ordre de la liste fermée du § B.5 ; identifiant, « segment/premier élément », ou
# « segment » pour une portée triangle) ; NULL sinon (motif 3 seul, motif 6 sur l'écart-type,
# motifs 7 à 10 : la provision est déterminée).
.arret_methode_triangle <- function(triangles, estimateur) {
  for (t in triangles) {
    mo <- t$methodes[[estimateur]]$motifs
    mo <- mo[mo$grandeur %in% .GRANDEURS_ARRET_COMPOSANTE, , drop = FALSE]
    if (nrow(mo) == 0L) next
    mo <- mo[order(match(mo$motif, .MOTIFS_METHODE_TRIANGLE), method = "radix"), , drop = FALSE][1L, , drop = FALSE]
    premier <- if (nzchar(mo$elements)) strsplit(mo$elements, ";", fixed = TRUE)[[1L]][1L] else character(0)
    return(list(motif = mo$motif, identifiant = if (length(premier)) paste0(t$segment, "/", premier) else t$segment))
  }
  NULL
}

# Unités de la méthode deces_tardifs_taux_ouverture (spécification de B4c, § 3.1, § 3.3 et § 3.5)
# à partir des unités `unites` de l'estimateur sur le triangle restreint (.unites_nombre()) et du
# lien `lien` (lien_ouverture()) : colonnes du § D.4, puis deces (N̂) et taux_ouverture (τ).
# lien$taux_ouverture : un taux pour toutes les unités, ou un par unité, dans leur ordre ; toute autre longueur
# est une erreur interne (aucun recyclage). lien$sans_deces (logique par unité ; absent : faux) : le segment de l'unité n'a
# aucun décès, seul cas où son taux est NA ; N̂ y est nul, et la valeur et les parts de variance sont écrites à 0,
# motif NA (spécification de B6b, § 4.3 ; M1484). Tout autre taux NA est une erreur interne.
# τ = 0 (#326) : parts de variance 0 et motif NA dans les deux branches (R = 0 presque sûrement) là
# où N̂ n'est pas NA (parts NA sinon) ;
# types des colonnes conservés sur une sortie de zéro ligne.
.unites_ouverture <- function(unites, lien) {
  tau <- lien$taux_ouverture
  if (!(length(tau) %in% c(1L, nrow(unites)))) {
    stop("erreur interne de provie : .unites_ouverture() : ", length(tau), " taux d'ouverture pour ", nrow(unites), " unit\u00e9(s)",
         call. = FALSE)
  }
  tau <- as.double(rep(tau, length.out = nrow(unites)))
  n_d <- unites$valeur
  sans <- if (is.null(lien$sans_deces)) rep(FALSE, nrow(unites)) else lien$sans_deces
  if (!identical(is.na(tau), sans) || any(!(n_d[sans] %in% 0))) {
    stop("erreur interne de provie : .unites_ouverture() : taux d'ouverture NA hors d'un segment sans aucun d\u00e9c\u00e8s, ou ",
         "segment sans d\u00e9c\u00e8s de nombre non nul", call. = FALSE)
  }
  valeur <- n_d * tau
  valeur[sans] <- 0
  unites$valeur <- valeur
  # écriture typée (#326) : ifelse() rendrait des colonnes logical sur une sortie de zéro ligne
  statut <- rep(NA_character_, nrow(unites))
  statut[!is.na(n_d) & n_d == 0] <- "exact"
  statut[!is.na(n_d) & n_d != 0] <- "jugement_expert"
  unites$statut_resultat <- statut
  vp <- tau^2 * unites$variance_processus
  ve <- tau^2 * unites$variance_estimation
  if (lien$un_beneficiaire) {
    vp <- vp + n_d * (tau * (1 - tau))
  } else {
    # Var(B) non définie : sans effet où N̂ = 0 (Var(R) = τ² Var(N), erratum du § 3.5)
    nz <- !is.na(n_d) & n_d != 0
    vp[nz | is.na(n_d)] <- NA_real_
    ve[nz | is.na(n_d)] <- NA_real_
    unites$motif_variance[nz & is.na(unites$motif_variance)] <- .MOTIF_VARIANCE_OUVERTURE
  }
  # τ = 0, dans les deux branches (#326) : E[B] = τ = 0 et B >= 0, donc R = 0 presque sûrement et
  # Var(R) = 0 (résultat exact), même si les parts de Mack de N̂ sont NA (motif de Mack retiré)
  # (défensif : là où N̂ est NA, parts NA, motif inchangé)
  nul <- sans | tau %in% 0
  vp[nul] <- ifelse(is.na(n_d[nul]), NA_real_, 0)
  ve[nul] <- ifelse(is.na(n_d[nul]), NA_real_, 0)
  unites$motif_variance[nul & !is.na(n_d)] <- NA_character_
  unites$variance_processus <- vp
  unites$variance_estimation <- ve
  unites$deces <- n_d
  unites$taux_ouverture <- tau
  unites
}

# Probabilité moyenne d'ouverture ω de chaque segment (spécification de B6b, § 4.3 ; #446) : `triangles` reconstitués
# (segments en tri radix), `tableau` de probabilités, `convention` d'âge. ω : moyenne de
# probabilite_ouverture_conjoint() (`donnees`) sur les dossiers du triangle, de toute survenance et de tout état, à la
# date de survenance (.survenance_triangle()) ; un décès de probabilité inconnue en sort et est compté. Rend list(arret :
# NULL, ou list(motif, identifiant) d'une ligne refusée de portée ligne du sexe ou de la naissance de l'assuré d'un de
# ces dossiers, lue ou non par le tableau : premier segment, première ligne de refus_tables, plus petit dossier (octets) ;
# ou d'une table ou d'une colonne refusée, que le bilan arrête, identifiant NA ; segments : data.frame (segment, taux (NA
# si aucun décès n'a de probabilité connue), deces, ecartes)).
.ouverture_moyenne_triangle <- function(vue, triangles, tableau, convention) {
  rt <- vue$bilan$refus_tables
  j <- which(rt$table == "assures" & (rt$portee == "table" | (rt$portee == "colonne" & rt$colonne %in% .LECTURES_ASSURE_TRIANGLE$colonne)))
  if (length(j)) return(list(arret = list(motif = rt$motif[j[1L]], identifiant = NA_character_), segments = NULL))
  id_s <- valeurs_vue(vue, "sinistres", "id_sinistre")
  sinistres <- lapply(triangles, function(t) apparier_cles(t$unites$id_sinistre, id_s))
  for (k in seq_along(triangles)) {
    r <- .refus_assures_triangle(vue, sinistres[[k]])
    if (length(r$indice)) {
      ids <- triangles[[k]]$unites$id_dossier[r$touches[[1L]]]
      return(list(arret = list(motif = rt$motif[r$indice[1L]], identifiant = sort(ids, method = "radix")[1L]), segments = NULL))
    }
  }
  par_segment <- lapply(seq_along(triangles), function(k) {
    surv <- structure(.survenance_triangle(vue, sinistres[[k]])$surv, class = "Date")
    p <- probabilite_ouverture_conjoint(vue, triangles[[k]]$unites$id_sinistre, surv, tableau, convention)
    connus <- p[!is.na(p)]
    data.frame(segment = triangles[[k]]$segment, taux = if (length(connus)) somme_montants(connus)$montant / length(connus) else NA_real_,
               deces = length(p), ecartes = sum(is.na(p)), stringsAsFactors = FALSE)
  })
  list(arret = NULL, segments = do.call(rbind, c(list(data.frame(segment = character(0), taux = numeric(0), deces = integer(0),
                                                                 ecartes = integer(0), stringsAsFactors = FALSE)), par_segment)))
}

# Lignes de refus_tables de portée ligne sur une colonne de .COLONNES_ASSURE_TRIANGLE dont une ligne refusée est l'assuré
# d'un des sinistres de lignes `i_s` : list(indice : dans refus_tables, dans son ordre ; touches : liste alignée, logique
# sur `i_s`). Seule écriture, lue par .ouverture_moyenne_triangle() et par .exposition_triangle().
.refus_assures_triangle <- function(vue, i_s) {
  rt <- vue$bilan$refus_tables
  k <- which(rt$portee == "ligne" & rt$table == "assures" & rt$colonne %in% .COLONNES_ASSURE_TRIANGLE)
  if (length(k) == 0L) return(list(indice = integer(0), touches = list()))
  i_as <- apparier_cles(valeurs_vue(vue, "sinistres", "id_assure")[i_s], valeurs_vue(vue, "assures", "id_assure"))
  touches <- lapply(k, function(j) lignes_refus_ligne_vue(vue, "assures", rt$colonne[j], rt$motif[j])[i_as] %in% TRUE)
  garde <- vapply(touches, any, NA)
  list(indice = k[garde], touches = touches[garde])
}

# Indicateurs .INDICATEUR_PROBABILITE (spécification de B6b, § 8.5) : une ligne par segment de `segments`
# (.ouverture_moyenne_triangle()) ; dépassement si un décès est écarté de la moyenne.
.indicateurs_ouverture_triangle <- function(segments, poste, garantie) {
  n <- nrow(segments)
  data.frame(regle = rep(.INDICATEUR_PROBABILITE, n), poste = rep(poste, n), garantie = rep(garantie, n), valeur_regle = rep(NA_real_, n),
             valeur_retenue = segments$taux, depassement = segments$ecartes > 0L,
             detail = paste0("segment=", segments$segment, ";deces=", segments$deces, ";ecartes=", segments$ecartes, recycle0 = TRUE),
             stringsAsFactors = FALSE)
}

# Indicateur .INDICATEURS_SANS_DECES (spécification de B4c, § 5.4 ; QB4c-2 (a), M1160) du poste
# `poste` de la garantie `garantie`, de lien d'ouverture `lien` (lien_ouverture()), de garantie liée `liee`. Lien qui
# porte une probabilité d'ouverture (spécification de B6b, § 8.5 ; #446) : la présence d'un dossier de la garantie liée se
# juge sur le contrat du dossier, non sur son sinistre, et un dossier d'un sinistre d'une nature hors de `natures` (IAD
# qui n'ouvre pas le droit) n'est pas compté ; rien ne change pour une rente. Dossiers retenus de la garantie (code de la garantie
# souscrite dans la vue), non exclus pour la famille triangle, dont la survenance du sinistre
# (.survenance_triangle(), connue, non refusée) est dans la fenêtre du triangle de période
# `periode` (§ A.4 : de .premiere_periode_triangle() à la période de l'arrêté) et dont le sinistre
# n'a aucun dossier retenu de la garantie liée `liee` : leurs tardifs ne sont pas estimés (limite
# déclarée, § 8). Des deux côtés, population de .population_triangle() (#326) : un dossier exclu
# pour la famille triangle, ou de garantie souscrite à couverture exclue pour elle
# (garanties_couverture_exclue()), n'est ni un dossier de rente compté ni un dossier de la
# garantie liée qui retire le sinistre du décompte. Minorant : un dossier de rente dont la
# survenance du sinistre est inconnue ou refusée, ou dont le code de la garantie souscrite est
# refusé ou hors de la vue, n'est pas compté (constat mineur 3 de l'audit du rang 3). Une ligne :
# valeur_regle 0, valeur_retenue le nombre de dossiers, depassement s'il est non nul, detail
# « id_dossier= » suivi des dix premiers identifiants (tri radix) joints par « , ».
.rentes_sans_deces_triangle <- function(vue, garantie, lien, periode, poste, natures = .NATURES_TRIANGLE) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  par_contrat <- !is.null(lien$probabilite_ouverture)
  i_g <- apparier_cles(vv("dossiers", "id_garantie_souscrite"), vv("garanties_souscrites", "id_garantie_souscrite"))
  code_d <- vv("garanties_souscrites", "code_garantie")[i_g]
  id_d <- vv("dossiers", "id_dossier")
  sin_d <- vv("dossiers", "id_sinistre")
  # population de .population_triangle() des deux côtés (#326) : dossier non exclu pour la famille
  # triangle, de garantie souscrite hors de garanties_couverture_exclue(vue, "triangle")
  garde <- !is.na(id_d) & !vue$exclu$triangle$dossiers &
    is.na(apparier_cles(vv("dossiers", "id_garantie_souscrite"), garanties_couverture_exclue(vue, "triangle")))
  iad_ecartee <- if (!("iad" %in% natures)) {
    apparier_cles(sin_d, vv("sinistres", "id_sinistre")) %in% which(vv("sinistres", "nature_sinistre") %in% "iad")
  } else rep(FALSE, length(id_d))
  k <- which(garde & code_d %in% garantie & !iad_ecartee)
  i_s <- apparier_cles(sin_d[k], vv("sinistres", "id_sinistre"))
  sv <- .survenance_triangle(vue, i_s)
  idx <- .index_periode(sv$surv, periode)
  dans <- !is.na(i_s) & !is.na(idx) & !sv$refus & idx >= .premiere_periode_triangle(vue, periode) &
    idx <= .index_periode(as.numeric(vue$bilan$vue$date_arrete), periode)
  # clé où se cherche un dossier de la garantie liée : le sinistre, ou le sinistre et le contrat
  cle_d <- sin_d
  if (par_contrat) {
    ct_d <- vv("garanties_souscrites", "id_contrat")[i_g]
    cle_d <- ifelse(cle_renseignee(sin_d) & cle_renseignee(ct_d), paste(sin_d, ct_d, sep = "\r"), NA_character_)
  }
  avec_deces <- cle_d[garde & code_d %in% lien$garantie_liee]
  sans <- k[dans & is.na(apparier_cles(cle_d[k], avec_deces))]
  ids <- utils::head(sort(unique(id_d[sans]), method = "radix"), 10L)
  data.frame(regle = .INDICATEURS_SANS_DECES[[intersect(names(.INDICATEURS_SANS_DECES), names(lien))]], poste = poste, garantie = garantie, valeur_regle = 0,
             valeur_retenue = as.numeric(length(sans)), depassement = length(sans) > 0L,
             detail = paste0("id_dossier=", paste(ids, collapse = ",")), stringsAsFactors = FALSE)
}

# Unités de la composante nombre, vides (colonnes du § D.4, point 2, dans l'ordre).
.unites_nombre_vides <- function() {
  data.frame(segment = character(0), survenance = character(0), debut = structure(numeric(0), class = "Date"),
             fin = structure(numeric(0), class = "Date"), valeur = numeric(0), statut_resultat = character(0),
             variance_processus = numeric(0), variance_estimation = numeric(0), motif_variance = character(0),
             diagonale = integer(0), ultime = numeric(0), retiree = logical(0), stringsAsFactors = FALSE)
}

# Unités d'un triangle calculé par l'estimateur `estimateur` (§ D.4, point 2) : une ligne par
# période de survenance ; bornes de la période par l'arithmétique des périodes civiles du module
# (.index_periode(), .premier_jour_periode() ; la dernière période est celle de l'arrêté, § A.4),
# libellés contrôlés contre .libelle_periode() ; valeur = provision, identique à ultime -
# diagonale ; motif de l'écart-type de chaque survenance : premier de .MOTIFS_ECART_TYPE_UNITE
# parmi les lignes de motifs de grandeur ecart_type de portée cellule (toutes les survenances) ou
# qui la nomment ; retiree : survenance du signalement tete_retiree.
.unites_nombre <- function(t, estimateur) {
  r <- t$methodes[[estimateur]]
  n <- length(t$survenance)
  idx <- .index_periode(as.numeric(t$arrete), t$periode) - n + seq_len(n)
  if (!identical(.libelle_periode(idx, t$periode), t$survenance)) {
    stop("erreur interne de provie : composante_triangle() : libell\u00e9s de survenance hors de l'arithm\u00e9tique des p\u00e9riodes",
         call. = FALSE)
  }
  diagonale <- as.integer(t$cumule[cbind(seq_len(n), rev(seq_len(n)))])
  elements <- function(x) if (nzchar(x)) strsplit(x, ";", fixed = TRUE)[[1L]] else character(0)
  mo <- r$motifs[r$motifs$grandeur == "ecart_type", , drop = FALSE]
  motif <- vapply(t$survenance, function(s) {
    k <- mo$portee == "cellule" | vapply(mo$elements, function(e) s %in% elements(e), NA, USE.NAMES = FALSE)
    m <- intersect(.MOTIFS_ECART_TYPE_UNITE, mo$motif[k])
    if (length(m)) m[1L] else NA_character_
  }, "", USE.NAMES = FALSE)
  sig <- r$signalements
  retirees <- unlist(lapply(sig$elements[sig$signalement == "tete_retiree"], elements), use.names = FALSE)
  data.frame(segment = rep(t$segment, n), survenance = t$survenance,
             debut = structure(.premier_jour_periode(idx, t$periode), class = "Date"),
             fin = structure(.premier_jour_periode(idx + 1L, t$periode) - 1, class = "Date"),
             valeur = unname(r$provision), statut_resultat = rep(.STATUTS_CHAIN_LADDER[["provision"]], n),
             variance_processus = unname(r$ecart_type_processus)^2, variance_estimation = unname(r$ecart_type_estimation)^2,
             motif_variance = motif, diagonale = diagonale, ultime = unname(r$ultimes), retiree = t$survenance %in% retirees,
             stringsAsFactors = FALSE)
}

# Segment de chaque unité `survenances` pour chaque segmentation déclarée (règle U2, seule
# implémentation ; ADR 0013, point 12 ; spécification de B3b, § D.4, point 2) : `unites`
# (segment de la maille, survenance, debut), `segmentations` (plan$perimetre$segmentations
# canonique), `maille` (nom de la segmentation qui est la maille, ou "ensemble"). Pour la
# maille, le segment de l'unité ; pour une règle annee_survenance, l'année civile de `debut` en
# caractères (forme de segments_vue()) ; sinon le libellé segment_non_determine de la
# segmentation (aucun emboîtement en B3b), exigé par valider_plan() (M904) : son absence est
# une erreur interne. Rend data.frame (segment_maille, survenance, segmentation, segment), par
# segmentation dans l'ordre du plan puis dans l'ordre des unités. Sans point : lue par
# composante_triangle() et ses tests ; non exportée.
segments_survenances <- function(unites, segmentations, maille) {
  lignes <- lapply(names(segmentations), function(nom) {
    s <- segmentations[[nom]]
    segment <- if (identical(nom, maille)) {
      unites$segment
    } else if (identical(s$regle, "annee_survenance")) {
      as.character(decomposer_date(as.numeric(unites$debut))$annee)
    } else {
      if (is.null(s$segment_non_determine)) {
        stop("erreur interne de provie : segments_survenances() : segmentation ", nom, " sans segment_non_determine",
             call. = FALSE)
      }
      rep(s$segment_non_determine, nrow(unites))
    }
    data.frame(segment_maille = unites$segment, survenance = unites$survenance, segmentation = rep(nom, nrow(unites)),
               segment = as.character(segment), stringsAsFactors = FALSE)
  })
  res <- do.call(rbind, c(list(data.frame(segment_maille = character(0), survenance = character(0),
                                          segmentation = character(0), segment = character(0), stringsAsFactors = FALSE)),
                          lignes))
  rownames(res) <- NULL
  res
}

# Exposition de la composante nombre aux lignes de portée ligne de refus_tables (#175 ;
# spécification de B3b, § D.8, point 1) : indices des lignes de vue$bilan$refus_tables de portée
# ligne, sur une colonne de LECTURES_TRIANGLE ou, pour une maille de règle sans libellé, sur
# une clé de maille, dont une ligne refusée (lignes_refus_ligne_vue()) est lue pour une unité
# possible de la maille (population de .population_triangle(), nature deces, iad ou refusée ;
# hors fenêtre comprises, sauf sur une date de développement .DATES_DEV_TRIANGLE, que la
# reconstitution ne lit pas pour une unité hors fenêtre de la période `periode`,
# .fenetre_triangle() ; leur survenance et leurs clés de maille restent lues, M933, erratum
# 1.1.7) : sinistres et dossiers de l'unité, garantie souscrite de son dossier
# (code_garantie : tout dossier retenu non exclu, hors nature exceptés, comme l'étape 3 de la
# reconstitution), contrat de cette garantie, ligne d'extraction. Calculée que la maille soit
# arrêtée ou non, dès que la population est lue ; vide si la reconstitution s'arrête à
# l'étape 1 (refus de portée table ou colonne). Triés.
# `restriction` (spécification de B4c, § 3.2 ; #326) : NULL, exposition ci-dessus ; sinon
# population restreinte (.population_triangle()), colonnes de .LECTURES_RESTRICTION_TRIANGLE lues
# en plus ; une ligne de garanties_souscrites est aussi exposée si elle est une version refusée de
# la garantie de rente appariée à une unité possible (.refus_restriction_triangle()), ou la
# garantie souscrite d'une unité gardée dont le collège ou le contrat, clé du verdict, est refusé
# (.refus_cle_triangle() : la reconstitution s'arrête sur ce refus) ; les dates d'effet et de fin
# de la garantie souscrite d'une unité ne sont pas lues. `natures` : .population_triangle(). `assures` (spécification de
# B6b, § 4.3 ; #446) : vrai si la probabilité d'ouverture se lit sur l'assuré décédé ; colonnes de
# .LECTURES_ASSURE_TRIANGLE lues en plus, et ligne de la table assures exposée si elle est l'assuré d'une unité dans la
# fenêtre (.refus_assures_triangle()).
.exposition_triangle <- function(vue, garantie, maille, periode, restriction = NULL, natures = .NATURES_TRIANGLE, assures = FALSE) {
  rt <- vue$bilan$refus_tables
  cles <- LECTURES_SEGMENTATION[0L, c("table", "colonne")]
  if (!identical(maille, "ensemble")) {
    lsg <- LECTURES_SEGMENTATION[LECTURES_SEGMENTATION$regle == maille[[1L]]$regle, , drop = FALSE]
    if (!any(lsg$segment_non_determine)) cles <- lsg[lsg$unite == "dossiers", c("table", "colonne"), drop = FALSE]
  }
  lues <- c(paste(LECTURES_TRIANGLE$table, LECTURES_TRIANGLE$colonne, sep = "."), paste(cles$table, cles$colonne, sep = "."),
            .lues_restriction_triangle(restriction),
            if (assures) paste(.LECTURES_ASSURE_TRIANGLE$table, .LECTURES_ASSURE_TRIANGLE$colonne, sep = "."))
  if (any(vapply(c(.TABLES_TRIANGLE, if (assures) "assures"), function(t) table_refusee_vue(vue, t), NA)) ||
      any(rt$portee == "colonne" & paste(rt$table, rt$colonne, sep = ".") %in% lues)) {
    return(integer(0))
  }
  candidates <- which(rt$portee == "ligne" & paste(rt$table, rt$colonne, sep = ".") %in% lues)
  if (length(candidates) == 0L) return(integer(0))
  pop <- .population_triangle(vue, garantie, restriction, natures)
  versions <- if (is.null(restriction)) integer(0) else
    c(.refus_restriction_triangle(vue, pop, restriction)$refus$indice, .refus_cle_triangle(vue, pop)$refus$indice)
  u <- !pop$hors_nature[pop$i_d]
  i_d <- pop$i_d[u]
  i_s <- pop$i_s[u]
  # date de développement : lue pour une unité dans la fenêtre seulement (M910)
  lue_dev <- !.fenetre_triangle(vue, pop, periode)$hors[u]
  assures_refuses <- if (assures) .refus_assures_triangle(vue, i_s[lue_dev])$indice else integer(0)
  gs_id <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")
  gs_u <- pop$gs_dos_vue[i_d]
  ct_u <- valeurs_vue(vue, "garanties_souscrites", "id_contrat")[apparier_cles(gs_u, gs_id)]
  expose <- vapply(candidates, function(j) {
    t <- rt$table[j]
    lignes <- lignes_refus_ligne_vue(vue, t, rt$colonne[j], rt$motif[j])
    dev <- rt$colonne[j] %in% .DATES_DEV_TRIANGLE
    switch(t,
      sinistres = any(lignes[i_s] & (lue_dev | !dev)),
      dossiers = any(lignes[i_d] & (lue_dev | !dev)),
      extraction = any(lignes),
      assures = j %in% assures_refuses,
      garanties_souscrites = if (j %in% versions) {
        TRUE
      } else if (rt$colonne[j] %in% c("date_effet", "date_fin")) {
        FALSE
      } else if (identical(rt$colonne[j], "code_garantie")) {
        any(!is.na(pop$id_dos_vue) & !vue$exclu$triangle$dossiers & !pop$hors_nature &
              !is.na(apparier_cles(pop$gs_dos_vue, gs_id[lignes])))
      } else {
        any(!is.na(apparier_cles(gs_u, gs_id[lignes])))
      },
      contrats = any(!is.na(apparier_cles(ct_u, valeurs_vue(vue, "contrats", "id_contrat")[lignes]))),
      stop("erreur interne de provie : .exposition_triangle() : table ", t, " non pr\u00e9vue", call. = FALSE))
  }, NA)
  sort(candidates[expose])
}

# --- Méthodes de la classe triangle_reconstitue (décomptes seuls) ----------------------

# Décomptes d'un triangle reconstitué (§ A.5 ; ADR 0010, point 13 ; M911), aucune somme :
# garantie, segmentation et segment, grandeur, période, arrêté, fin de période, statut, nombre
# de survenances, nombre d'unités et nombre hors fenêtre (« non déterminé » pour un
# triangle non déterminé, sans unités ni hors fenêtre) ; puis, par méthode exécutée (#247 ;
# § A.5, erratum 1.1.4, M924), le décompte de ses grandeurs déterminées : survenances à provision
# et à écart-type déterminés (sur n), provision totale et écart-type total (déterminés ou non),
# nombre de lignes de motifs ; les statuts épistémiques, constants (§ B.8), ne sont pas décomptés.
format.triangle_reconstitue <- function(x, ...) {
  t <- unclass(x)
  nd <- "non d\u00e9termin\u00e9"
  methodes <- vapply(sort(as.character(names(t$methodes)), method = "radix"), function(m) {
    x <- t$methodes[[m]]
    det <- function(v, f) paste0(if (is.na(v)) "non d\u00e9termin\u00e9" else "d\u00e9termin\u00e9", f)
    paste0("  m\u00e9thode ", m, " : provisions d\u00e9termin\u00e9es ", sum(!is.na(x$provision)), "/", length(x$provision),
           ", \u00e9carts-types d\u00e9termin\u00e9s ", sum(!is.na(x$ecart_type)), "/", length(x$ecart_type),
           ", provision totale ", det(x$provision_totale, "e"), ", \u00e9cart-type total ", det(x$ecart_type_total, ""),
           ", ", nrow(x$motifs), " motif(s)")
  }, "", USE.NAMES = FALSE)
  c(paste0("triangle ", t$garantie, " / ", t$segmentation, " / ", t$segment, " (grandeur ", t$grandeur,
           ", p\u00e9riode ", t$periode, ")"),
    paste0("  arr\u00eat\u00e9 ", format(t$arrete), ", fin de p\u00e9riode ", if (isTRUE(t$arrete_fin_de_periode)) "oui" else "non",
           ", statut ", t$statut),
    paste0("  ", length(t$survenance), " p\u00e9riode(s) de survenance, unit\u00e9s ",
           if (is.null(t$unites)) nd else nrow(t$unites), ", hors fen\u00eatre ",
           if (is.null(t$hors_fenetre)) nd else t$hors_fenetre$nombre),
    methodes)
}

print.triangle_reconstitue <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}
