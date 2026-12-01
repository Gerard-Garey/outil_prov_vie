# Module `engagement` (ADR 0005, point 5 ; ADR 0010, points 1, 6 et 14 ; spécification de B2,
# docs/specifications/b2-capital-deces-v1.md, § 5.1 à § 5.4) : famille de calcul
# « engagement » du capital décès en comptes sociaux (P1 sinistres déclarés non réglés, P2
# capitaux non réclamés), revalorisation légale (facteur_revalorisation(), seule
# implémentation) et valeur actuelle probable d'un échéancier (valeur_actuelle_probable(),
# seule fonction de valeur actuelle probable du package, appelée aussi par
# `risque_en_cours`).
# N'appelle que les modules `tables`, `garanties`, `donnees` et `outils` (graphe du point 1),
# et seulement leurs fonctions sans point. Lit la vue à l'arrêté (vue_a_date()), jamais la
# base brute. Ne parle pas (point 12). Code ASCII hors commentaires (M112).
# Convention de ce fichier : une fonction dont le nom commence par un point est un
# auxiliaire du module ; la concordance documentation <-> code ne recense que les autres.

# --- Constantes ------------------------------------------------------------------

# Colonnes des éléments rendus par une famille de calcul (ADR 0010, point 6, annoté par la
# spécification de B2, § 9, point 6 : `cle` et `type_flux` dans l'échéancier), dans cet ordre ;
# lues aussi par `risque_en_cours`.
COLONNES_CELLULES <- c("garantie", "referentiel", "poste", "famille", "provision", "segmentation", "segment",
                       "niveau", "montant", "nombre_dossiers", "methode", "statut_methode", "statut_resultat",
                       "statut_calcul", "motif_arret")
COLONNES_DOSSIERS <- c("id_dossier", "id_sinistre", "garantie", "referentiel", "poste", "etat", "date_entree_etat",
                       "montant", "methode", "statut_resultat", "hypotheses_defaut")
COLONNES_ECHEANCIERS <- c("cle", "referentiel", "poste", "date", "etat", "type_flux", "flux", "probabilite",
                          "actualisation", "valeur_actuelle")
# Statuts de résultat lus en B2, du plus fort au plus faible (le statut d'une cellule est le
# plus faible de ses dossiers ou contrats, spécification de B2, § 7.7) ; lus par
# statut_le_plus_faible() seule, que `risque_en_cours` et `calculer_provisions` appellent.
STATUTS_RESULTAT_B2 <- c("exact", "approximation_numerique", "jugement_expert")
# Types d'actualisation admis par valeur_actuelle_probable() en B2 (spécification de B2,
# § 5.2 ; la courbe entre en B6 sans changer la signature).
TYPES_ACTUALISATION <- c("aucune", "taux")
TYPES_FLUX_ECHEANCIER <- c("capital_unique", "prime_periodique", "frais")
# Postes de la famille et méthodes (spécification de B2, § 5.4) : horizon de la revalorisation ;
# méthodes de la composante cout_moyen du poste des tardifs (spécification de B3b, § C.7 ;
# M982, Q-154 (a)), lues par l'indicateur de plan mixte.
.POSTES_ENGAGEMENT <- c("sinistres_declares_non_regles", "capitaux_non_reclames")
.HORIZONS <- c(capital_dossier = "arrete", capital_revalorise = "arrete", capital_dossier_reglement = "reglement",
               capital_revalorise_reglement = "depot", cout_moyen_capital = "arrete",
               cout_moyen_capital_reglement = "reglement")
# Dépôt à la Caisse des dépôts et consignations dix ans après la connaissance du décès
# (L132-27-2, I, vérifié en 0a) ; décès antérieur au 1er janvier 2015 : sans dépôt légal
# (horizon déclaré, duree_sans_depot_annees).
.ANNEES_DEPOT_CDC <- 10L
.DEBUT_DEPOT_LEGAL <- as.Date("2015-01-01")
.REFERENTIEL_B2 <- "comptes_sociaux"

# --- Durées et revalorisation -------------------------------------------------------

# Parts annuelles de l'intervalle (début, fin] (dates en fin de journée, spécification de B2,
# § 2.5) : pour chaque paire i et chaque année civile y qui coupe l'intervalle, j_y = min(fin ;
# 31/12/y) - max(début ; 31/12/(y - 1)) jours (> 0) et J_y (longueur de l'année y en
# `exact_exact`, 365 en `exact_365`). Seul découpage du package, lu par duree_annees() et par
# facteur_revalorisation() (le même découpage rend exact le recoupement du critère 3.13).
.parts_annuelles <- function(debut, fin, decompte) {
  a <- as.numeric(debut)
  b <- as.numeric(fin)
  vide <- list(i = integer(0), annee = integer(0), jours = numeric(0), longueur = numeric(0))
  if (length(a) == 0L) return(vide)
  ya <- as.POSIXlt(structure(a, class = "Date"))$year + 1900L
  yb <- as.POSIXlt(structure(b, class = "Date"))$year + 1900L
  n <- yb - ya + 1L
  i <- rep(seq_along(a), n)
  y <- ya[i] + sequence(n) - 1L
  # 31 décembre de y et de y - 1, sans chaîne ni as.Date (le 1er janvier de y est
  # 12 (y - 1970) mois après 1970-01-01, jour 0)
  fin_y <- ajouter_mois(0, 12L * (y + 1L - 1970L)) - 1
  debut_y <- ajouter_mois(0, 12L * (y - 1970L)) - 1
  jours <- pmin(b[i], fin_y) - pmax(a[i], debut_y)
  garde <- jours > 0
  longueur <- if (decompte == "exact_exact") fin_y - debut_y else rep(365, length(y))
  list(i = i[garde], annee = y[garde], jours = jours[garde], longueur = longueur[garde])
}

.controler_dates <- function(x, nom, fonction) {
  if (!identical(class(x), "Date") || anyNA(x)) {
    stop(paste0(fonction, "() : `", nom, "` doit \u00eatre un vecteur de Date renseign\u00e9"), call. = FALSE)
  }
  invisible(NULL)
}

.decompte <- function(conventions, fonction) {
  d <- conventions$decompte_jours
  if (!(is.character(d) && length(d) == 1L && !is.na(d) && d %in% c("exact_exact", "exact_365"))) {
    stop(paste0(fonction, "() : conventions$decompte_jours doit valoir exact_exact ou exact_365"), call. = FALSE)
  }
  d
}

# Durée en années de `debut` à `fin` (vecteurs de Date de même longueur, ou l'un de longueur
# 1) selon conventions$decompte_jours (spécification de B2, § 2.6) : `exact_exact`, somme sur
# les années civiles des j_y / J_y (.parts_annuelles()) ; `exact_365`, jours / 365. Négative si
# `fin` précède `debut`. Sans point : lue par `risque_en_cours` (fraction écoulée d'un pas) ;
# non exportée.
duree_annees <- function(debut, fin, conventions) {
  .controler_dates(debut, "debut", "duree_annees")
  .controler_dates(fin, "fin", "duree_annees")
  decompte <- .decompte(conventions, "duree_annees")
  n <- max(length(debut), length(fin))
  if (!(length(debut) %in% c(1L, n)) || !(length(fin) %in% c(1L, n))) {
    stop("duree_annees() : longueurs incompatibles", call. = FALSE)
  }
  a <- rep_len(as.numeric(debut), n)
  b <- rep_len(as.numeric(fin), n)
  signe <- ifelse(b < a, -1, 1)
  bas <- structure(pmin(a, b), class = "Date")
  haut <- structure(pmax(a, b), class = "Date")
  if (decompte == "exact_365") return(signe * (as.numeric(haut) - as.numeric(bas)) / 365)
  p <- .parts_annuelles(bas, haut, decompte)
  res <- rep(0, n)
  if (length(p$i)) {
    s <- vapply(split(p$jours / p$longueur, factor(p$i, levels = seq_len(n))), sum, 0)
    res <- unname(s)
  }
  signe * res
}

# Facteur de revalorisation légale de `debut` à `fin` (dates en fin de journée ; spécification
# de B2, § 2.5 et § 5.4), vectorisé sur les paires (début, fin] (même longueur, ou l'un de
# longueur 1 ; début au plus fin) : produit, sur les années civiles y qui coupent
# l'intervalle, de 1 + r_y j_y / J_y (`prorata` = "simple") ou (1 + r_y)^(j_y / J_y)
# ("compose"), J_y selon conventions$decompte_jours ; r_y = taux_par_annee[y] (noms : années
# sur quatre chiffres), ou `taux_futur` pour une année postérieure à la dernière année
# déclarée et à l'année de l'arrêté `arrete` ; `taux_futur` NULL : non déclaré. Une année
# manquante que taux_futur ne couvre pas est un refus plan_incomplet qui nomme l'année.
# Statut : exact sous les taux déclarés. Seule implémentation du package (reprise par
# cout_moyen_capital en B3). Sans point : non exportée ; l'argument `arrete`, absent de la
# signature du § 5.4, porte la règle « postérieure à l'arrêté » de taux_futur.
facteur_revalorisation <- function(debut, fin, taux_par_annee, prorata, conventions, arrete, taux_futur) {
  .controler_dates(debut, "debut", "facteur_revalorisation")
  .controler_dates(fin, "fin", "facteur_revalorisation")
  .controler_dates(arrete, "arrete", "facteur_revalorisation")
  decompte <- .decompte(conventions, "facteur_revalorisation")
  if (!(is.character(prorata) && length(prorata) == 1L && prorata %in% c("simple", "compose"))) {
    stop("facteur_revalorisation() : `prorata` doit valoir simple ou compose", call. = FALSE)
  }
  if (!is.double(taux_par_annee) || is.null(names(taux_par_annee)) || anyNA(taux_par_annee) ||
      !all(grepl("^[0-9]{4}$", names(taux_par_annee)))) {
    stop("facteur_revalorisation() : `taux_par_annee` doit \u00eatre un double nomm\u00e9 par ann\u00e9e", call. = FALSE)
  }
  if (!is.null(taux_futur) && !(is.double(taux_futur) && length(taux_futur) == 1L && is.finite(taux_futur))) {
    stop("facteur_revalorisation() : `taux_futur` doit \u00eatre un double fini ou NULL", call. = FALSE)
  }
  n <- max(length(debut), length(fin))
  if (!(length(debut) %in% c(1L, n)) || !(length(fin) %in% c(1L, n))) {
    stop("facteur_revalorisation() : longueurs incompatibles", call. = FALSE)
  }
  debut <- structure(rep_len(as.numeric(debut), n), class = "Date")
  fin <- structure(rep_len(as.numeric(fin), n), class = "Date")
  if (any(as.numeric(fin) < as.numeric(debut))) {
    stop("facteur_revalorisation() : `fin` ant\u00e9rieure \u00e0 `debut`", call. = FALSE)
  }
  p <- .parts_annuelles(debut, fin, decompte)
  if (length(p$i) == 0L) return(rep(1, n))
  annees <- as.integer(names(taux_par_annee))
  annee_arrete <- as.POSIXlt(arrete)$year + 1900L
  r <- unname(taux_par_annee[as.character(p$annee)])
  manque <- is.na(r)
  futur <- manque & p$annee > max(annees) & p$annee > annee_arrete
  if (!is.null(taux_futur)) r[futur] <- taux_futur
  manque <- is.na(r)
  if (any(manque)) {
    y <- min(p$annee[manque])
    refuser(paste0("plan : revalorisation$capital_deces$taux_par_annee ne couvre pas l'ann\u00e9e ", y,
                   if (y > annee_arrete && y > max(annees)) " (taux_futur non d\u00e9clar\u00e9)" else ""),
            "plan_incomplet", module = "engagement", attendu = paste0("revalorisation$capital_deces$taux_par_annee$", y))
  }
  f <- if (prorata == "simple") 1 + r * p$jours / p$longueur else (1 + r)^(p$jours / p$longueur)
  res <- rep(1, n)
  produits <- vapply(split(f, factor(p$i, levels = seq_len(n))), prod, 0)
  res[] <- unname(produits)
  res
}

# --- Valeur actuelle probable ------------------------------------------------------

# Seule fonction de valeur actuelle probable du package (ADR 0010, point 14 ; spécification de
# B2, § 5.2 ; une méthode, une implémentation, ADR 0005, point 3), appelée par P1, P2 et P3.
# `echeancier` : data.frame long (cle, date (Date), etat, type_flux (TYPES_FLUX_ECHEANCIER),
# flux (euros, signé : engagement de l'organisme positif, prime de l'assuré négative),
# probabilite dans [0 ; 1]) ; `actualisation` : list(type = "aucune") (valeur nominale) ou
# list(type = "taux", taux = <double>, origine = <Date>) : facteur (1 + taux)^(-t), t =
# duree_annees(origine, date) ; une ligne de date au plus l'origine est une erreur de
# programmation (l'appelant date ses flux après l'arrêté). Rend list(echeancier : l'échéancier
# complété des colonnes `actualisation` (facteur) et `valeur_actuelle` = flux x probabilite x
# facteur ; valeurs : data.frame (cle, valeur_actuelle), somme par clé dans l'ordre de première
# apparition). Statut : exact (somme finie). Sans point : appelée aussi par
# `risque_en_cours`, non exportée.
valeur_actuelle_probable <- function(echeancier, actualisation, conventions) {
  colonnes <- c("cle", "date", "etat", "type_flux", "flux", "probabilite")
  if (!is.data.frame(echeancier) || !all(colonnes %in% names(echeancier))) {
    stop(paste0("valeur_actuelle_probable() : `echeancier` doit porter les colonnes ", paste(colonnes, collapse = ", ")),
         call. = FALSE)
  }
  if (!identical(class(echeancier$date), "Date") || anyNA(echeancier$date) || !is.double(echeancier$flux) ||
      anyNA(echeancier$flux) || !is.double(echeancier$probabilite) || anyNA(echeancier$probabilite) ||
      any(echeancier$probabilite < 0 | echeancier$probabilite > 1) ||
      !all(echeancier$type_flux %in% TYPES_FLUX_ECHEANCIER)) {
    stop("valeur_actuelle_probable() : dates, flux, probabilit\u00e9s ou types de flux invalides", call. = FALSE)
  }
  if (!is.list(actualisation) || !(is.character(actualisation$type) && length(actualisation$type) == 1L &&
                                    actualisation$type %in% TYPES_ACTUALISATION)) {
    stop(paste0("valeur_actuelle_probable() : `actualisation$type` dans ", paste(TYPES_ACTUALISATION, collapse = ", ")),
         call. = FALSE)
  }
  n <- nrow(echeancier)
  facteur <- rep(1, n)
  if (actualisation$type == "taux") {
    taux <- actualisation$taux
    origine <- actualisation$origine
    if (!(is.double(taux) && length(taux) == 1L && is.finite(taux) && taux > -1)) {
      stop("valeur_actuelle_probable() : `actualisation$taux` doit \u00eatre un double fini > -1", call. = FALSE)
    }
    .controler_dates(origine, "actualisation$origine", "valeur_actuelle_probable")
    if (length(origine) != 1L) stop("valeur_actuelle_probable() : une seule origine", call. = FALSE)
    if (any(as.numeric(echeancier$date) <= as.numeric(origine))) {
      stop("erreur interne de provie : valeur_actuelle_probable() : flux dat\u00e9 au plus l'origine", call. = FALSE)
    }
    if (n > 0L) facteur <- (1 + taux)^(-duree_annees(origine, echeancier$date, conventions))
  } else if (actualisation$type != "aucune") {
    # type admis par TYPES_ACTUALISATION sans branche : jamais un facteur 1 par défaut
    stop("erreur interne de provie : valeur_actuelle_probable() : type d'actualisation ", actualisation$type,
         " sans branche de calcul", call. = FALSE)
  }
  echeancier$actualisation <- facteur
  echeancier$valeur_actuelle <- echeancier$flux * echeancier$probabilite * facteur
  cles <- unique(as.character(echeancier$cle))
  somme <- vapply(split(echeancier$valeur_actuelle, factor(as.character(echeancier$cle), levels = cles)), sum, 0)
  list(echeancier = echeancier,
       valeurs = data.frame(cle = cles, valeur_actuelle = unname(somme), stringsAsFactors = FALSE))
}

# --- Capital décès d'un dossier -----------------------------------------------------

# Paramètre `nom` de chaque garantie souscrite `gs` (identifiants), dans la vue : valeur
# unique, NA s'il manque ; `ambigu` s'il porte plusieurs valeurs distinctes (aucune n'est
# choisie) ; si `famille` (famille de calcul) est donnée, `exclu` : une ligne retenue du
# paramètre pour la garantie souscrite est exclue pour cette famille (vue$exclu[[famille]]
# $parametres ; spécification de B2, § 5.3, erratum v1.0.7 ; § 5.5, erratum v1.0.9). Une
# colonne `valeur` qui n'est pas numérique (refus type_incompatible, portée colonne : la vue la
# garde brute, sans la convertir) n'est pas lue : valeurs inconnues (NA) ; les postes qui la
# lisent sont arrêtés par le bilan. `refuse` (toujours rendu) : une ligne retenue du paramètre
# pour la garantie souscrite porte un refus de portée ligne sur `valeur`
# (lignes_refus_ligne_vue() de `donnees`), ou la colonne `valeur` n'est pas numérique ; la
# valeur n'est pas masquée (une valeur refusée reste lue brute dans `valeur`, jamais tenue pour
# absente) : le lecteur qui en décide d'une population la lit comme inconnue (.population_p3()
# de `risque_en_cours` ; spécification `donnees` v1.9, § 9.2, erratum 1.9.4, (iii) ; #174). À une
# vue totale, les valeurs d'une table `parametres` refusée en portée table sont lues ; un lecteur
# qui en tire un prédicat de Kleene hors du cas (b) les tient pour inconnues (table_refusee_vue() ;
# #175). Sans point : seule lecture des paramètres d'une garantie souscrite, lue aussi par
# `risque_en_cours` (famille « risque_en_cours ») ; non exportée.
parametre_vue <- function(vue, nom, gs, famille = NULL) {
  id <- valeurs_vue(vue, "parametres", "id_garantie_souscrite")
  v <- valeurs_vue(vue, "parametres", "valeur")
  numerique <- is.numeric(v)
  if (!numerique) v <- rep(NA_real_, length(v))
  # une clé manquante ou vide ne s'apparie à rien, d'un côté comme de l'autre (apparier_cles(), #158)
  k <- which(valeurs_vue(vue, "parametres", "parametre") %in% nom & cle_renseignee(id))
  z <- lapply(split(v[k], as.character(id[k])), unique)
  i <- apparier_cles(gs, names(z))
  n <- lengths(z, use.names = FALSE)[i]
  valeur <- vapply(z, function(x) if (length(x) == 1L) as.numeric(x) else NA_real_, 0, USE.NAMES = FALSE)[i]
  refusee <- lignes_refus_ligne_vue(vue, "parametres", "valeur")
  res <- list(valeur = valeur, ambigu = !is.na(i) & n > 1L,
              refuse = !is.na(i) & (!numerique | !is.na(apparier_cles(gs, id[k][refusee[k]]))))
  if (!is.null(famille)) {
    res$exclu <- !is.na(apparier_cles(gs, id[k][vue$exclu[[famille]]$parametres[k]]))
  }
  res
}

# Valeurs (chaînes) de l'hypothèse du motif `motif` placée par la vue (vue$hypotheses ; ADR
# 0010, point 9) pour le référentiel `referentiel` et chaque ligne de `lignes` (indices) de la
# table `table`, lue par le poste `poste` : hypothèse du poste de préférence à celle de `tous`,
# puis la première placée (spécification de B2, § 5.5, D03h ; § 5.9, D03c) ; NA pour une ligne
# sans hypothèse appliquée. `colonnes` : NULL (toute hypothèse de la ligne), ou colonnes de la
# table lues par le poste : seules comptent les hypothèses dont une colonne (`colonnes` de
# l'entrée de vue$hypotheses) en fait partie (garde du point 1 de #112, M661 ; spécification
# `donnees` v1.9, § 9.4). Ne contrôle pas la forme de la valeur, contrôlée au plan par
# lire_declarations() (`donnees`, erratum v1.0.21, § 2.3, #99). `autre_poste` : FALSE (défaut),
# ou TRUE pour ne sélectionner que les hypothèses placées pour un poste autre que `poste` et
# `tous` (refus de lecture R2 : hypothèse appliquée à la ligne pour un autre poste seulement,
# spécification de B2, § 6.2, erratum v1.0.21, #108). Sans point : seule sélection d'une
# hypothèse par ligne, lue aussi par `risque_en_cours` (D03h, D03f) ; non exportée.
hypothese_vue <- function(vue, motif, referentiel, table, lignes, poste, colonnes = NULL, autre_poste = FALSE) {
  h <- Filter(function(x) x$motif == motif && x$referentiel == referentiel && x$table == table &&
                xor(x$poste %in% c(poste, "tous"), autre_poste) && (is.null(colonnes) || any(x$colonnes %in% colonnes)),
              vue$hypotheses)
  res <- rep(NA_character_, length(lignes))
  postes <- vapply(h, `[[`, "", "poste")
  # priorité décroissante ; affectées de la plus faible à la plus forte, qui l'emporte
  ordre <- c(which(postes == poste), which(postes != poste))
  for (j in rev(ordre)) res[lignes %in% h[[j]]$lignes] <- h[[j]]$valeur
  res
}

# Motifs des hypothèses appliquées par la vue (spécification de B2, § 5.8, source S2 : D02b,
# D03g ; D02a, dates rejetées tenues pour inconnues, spécification `donnees` v1.9, § 9.4, #90).
# Même ensemble que .MOTIFS_HYPOTHESE_VUE_COMMUNE de `donnees` (règle du plan) : invariant
# contrôlé par un test (M722 ; spécification `donnees` v1.9, § 9.4, erratum 1.9.5, #171).
.MOTIFS_HYPOTHESE_VUE <- c("D02a", "D02b", "D03g")

# Codes des hypothèses appliquées par la vue (source S2 du § 5.8, erratum v1.0.17, #87 ;
# décisions E16-4, E17-1 et E17-3) aux lignes lues pour chacune des `n` unités d'un poste de la
# famille `famille` : `lectures`, liste d'éléments de lecture_unites(). Une ligne compte si elle
# figure parmi les lignes d'une hypothèse d'un motif de .MOTIFS_HYPOTHESE_VUE placée pour
# `referentiel` et le poste `poste` ou `tous` (hypothese_vue(), seule sélection), qu'elle l'ait
# rendue visible ou invisible (provenance, non effet), si elle n'est pas exclue pour la famille
# (vue$exclu[[famille]] : une ligne exclue n'est pas lue), si elle est admise par la lecture et
# si l'emprise de l'hypothèse contient une colonne du champ `lues` de l'élément (`lues` NULL : la
# ligne entière ; spécification de B2, § 5.8, erratum v1.0.24, « Colonnes lues », #112, #171) ;
# elle est rattachée à une unité par ses clés, lues par cles_lignes_hypothese() (`donnees`),
# seul accès aux clés d'une ligne cachée ; une clé qui ne rattache la ligne à aucune unité ne
# produit rien. Un élément de `lectures` dont le champ `s2` vaut FALSE (lecture_unites()) n'est
# pas lu : ligne lue pour l'arrêt par unité seulement (spécification de B2, § 5.8, erratum
# v1.0.24, V3 (c)). Rend un character de longueur `n` : codes de l'unité joints par
# joindre_codes(), "" sans hypothèse. Sans point : seule détection de S2, lue aussi par
# `risque_en_cours` (P3) ; non exportée.
hypotheses_vue_unites <- function(vue, referentiel, poste, famille, n, lectures) {
  unite <- integer(0)
  code <- character(0)
  for (l in lectures) {
    if (identical(l$s2, FALSE)) next
    nt <- length(valeurs_vue(vue, l$table, l$colonnes[1L]))
    exclu <- vue$exclu[[famille]][[l$table]]
    if (is.null(exclu)) exclu <- rep(FALSE, nt)
    par_cle <- split(seq_along(l$cles), l$cles)
    for (m in .MOTIFS_HYPOTHESE_VUE) {
      placees <- which(!is.na(hypothese_vue(vue, m, referentiel, l$table, seq_len(nt), poste, l$lues)))
      placees <- placees[!exclu[placees] & (if (is.null(l$admises)) TRUE else l$admises[placees])]
      if (length(placees) == 0L || length(l$cles) == 0L) next
      k <- lapply(l$colonnes, function(c1) as.character(cles_lignes_hypothese(vue, l$table, placees, c1)))
      # une composante manquante ou vide ne rattache rien (cle_renseignee(), #158) : la clé composée
      # est jointe après ce filtre, la jointure par « \r » rendant une composante vide non détectable
      connue <- Reduce(`&`, lapply(k, cle_renseignee))
      cle <- do.call(paste, c(k, sep = "\r"))[connue]
      j <- unlist(par_cle[cle], use.names = FALSE)
      unite <- c(unite, l$unite[j])
      code <- c(code, rep(m, length(j)))
    }
  }
  par_unite <- split(code, factor(unite, levels = seq_len(n)))
  joindre_codes(vapply(par_unite, paste, "", collapse = ";", USE.NAMES = FALSE))
}

# Unités d'un poste qui lisent une ligne refusée de portée ligne (règle d'arrêt par unité,
# condition (2) : spécification `donnees` v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6,
# § 2 et § 11.5, #72) : `lectures` (éléments de lecture_unites() : lignes lues par unité du § 5.8
# de la spécification de B2), `table`, `refusees` (logique sur les lignes de `table`,
# lignes_refus_ligne_vue() de `donnees`). Une ligne refusée compte si elle est retenue à
# l'arrêté (une ligne hors de la vue n'est pas lue par le calcul ; ses clés ne sont pas
# lisibles, valeurs_vue()), non exclue pour la famille `famille` et admise par la lecture ; elle
# est rattachée à une unité par ses clés (une clé manquante ou vide ne rattache rien,
# cle_renseignee(), #158). Rend un logique de longueur `n`. Sans point : seule détection de la
# condition (2), lue aussi par `risque_en_cours` (P3) ; non exportée.
refus_ligne_unites <- function(vue, famille, n, lectures, table, refusees) {
  res <- rep(FALSE, n)
  exclu <- vue$exclu[[famille]][[table]]
  if (is.null(exclu)) exclu <- rep(FALSE, length(refusees))
  for (l in lectures) {
    if (l$table != table || length(l$cles) == 0L) next
    k <- which(refusees & vue$retenu[[table]] & !exclu & (if (is.null(l$admises)) TRUE else l$admises))
    if (length(k) == 0L) next
    cles <- lapply(l$colonnes, function(c1) as.character(valeurs_vue(vue, table, c1)[k]))
    connue <- Reduce(`&`, lapply(cles, cle_renseignee))
    cle <- do.call(paste, c(cles, sep = "\r"))[connue]
    res[l$unite[!is.na(apparier_cles(l$cles, cle))]] <- TRUE
  }
  res
}

# Arrêt d'un poste par les lignes de portée ligne de refus_tables (règle d'arrêt par unité ;
# spécification `donnees` v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6, § 11.5, #72) :
# `pa` (postes_a_arreter() : refus_tables et candidats, condition (1) : le poste lit la colonne),
# `cle` (« garantie/poste »), `famille`, `n` unités d'identifiants `ids`, `lectures` (lignes lues
# par unité, lecture_unites()) ; `listees` : tables pour lesquelles la famille établit les lignes
# lues par unité ; `evaluees` : celles qu'établissent les `lectures` de cet appel (les autres
# tables listées sont évaluées par un autre appel). Une ligne candidate arrête le poste si une de
# ses lignes refusées est lue pour une unité (refus_ligne_unites()). Une ligne candidate sur une
# table hors de `listees` est une erreur interne : toute table que lit un poste implémenté a une
# liste (`lectures.csv`, hors `extraction`, dont toute anomalie est un refus d'appel) ; le repli
# de #72 (arrêt sans identifiant) est retiré (spécification `donnees` v1.9, § 9.2, erratum 1.9.4,
# (i) et (ii) ; spécification de B2, § 6.2, erratum v1.0.23 ; #174). Rend list(lignes : indices
# dans refus_tables des lignes qui arrêtent le poste, dans l'ordre du bilan ; motif : motif de la
# première, NA sans arrêt ; identifiant : plus petit identifiant des unités en cause pour cette
# ligne (tri radix : indépendant de l'ordre des lignes de la base), NA sans arrêt). Sans point :
# seule implémentation de l'arrêt par unité, lue aussi par `risque_en_cours` (P3) ; non exportée.
arret_refus_ligne <- function(vue, pa, cle, famille, n, lectures, ids, listees, evaluees = listees) {
  rt <- pa$refus_tables
  lignes <- integer(0)
  identifiant <- character(0)
  for (i in seq_len(nrow(rt))) {
    if (!(cle %in% pa$candidats[[i]])) next
    t <- rt$table[i]
    if (!(t %in% listees)) {
      stop("erreur interne de provie : arret_refus_ligne() : ligne de port\u00e9e ligne de la table ", t, " lue par ", cle,
           ", table sans liste de lignes lues par unit\u00e9", call. = FALSE)
    }
    if (!(t %in% evaluees)) next
    u <- refus_ligne_unites(vue, famille, n, lectures, t, lignes_refus_ligne_vue(vue, t, rt$colonne[i], rt$motif[i]))
    if (any(u)) {
      lignes <- c(lignes, i)
      identifiant <- c(identifiant, sort(as.character(ids[u]), method = "radix")[1L])
    }
  }
  list(lignes = lignes, motif = if (length(lignes)) rt$motif[lignes[1L]] else NA_character_,
       identifiant = if (length(lignes)) identifiant[1L] else NA_character_)
}

# Codes d'hypothèse d'unités (§ 5.3 et § 5.8) : chaque argument est un character de même
# longueur (une valeur par unité, codes joints par « ; », "" sans code), sources S1 et S2
# réunies (« ou ») ; rend, par unité, les codes uniques, triés (method = "radix"), joints par
# « ; », "" sans code. Sans point : seule réunion des codes d'une unité, lue par
# calculer_engagement() (hypotheses_defaut, statut, unité à montant nul) et par
# `risque_en_cours` (statut des contrats de P3) ; non exportée.
joindre_codes <- function(...) {
  x <- list(...)
  n <- length(x[[1L]])
  if (any(lengths(x) != n)) stop("erreur interne de provie : joindre_codes() : longueurs incompatibles", call. = FALSE)
  vapply(seq_len(n), function(i) {
    k <- unlist(strsplit(vapply(x, function(v) as.character(v[i]), ""), ";", fixed = TRUE), use.names = FALSE)
    paste(sort(unique(k[nzchar(k)]), method = "radix"), collapse = ";")
  }, "")
}

# Lecture d'une table pour la détection S2 (§ 5.8) : `table`, `colonnes` (une colonne de clé du
# dictionnaire, ou deux pour une clé composée), `cles` (clé lue, colonnes jointes par un retour
# chariot, une par couple), `unite` (indice de l'unité de chaque couple ; par défaut, une clé
# par unité), `garde` (couples retenus : l'unité lit la table), `admises` (NULL, ou logique sur
# les lignes de la table : lignes que le poste peut lire), `lues` (NULL : la ligne entière ; ou
# colonnes lues : seules comptent les hypothèses qui portent sur l'une d'elles, hypothese_vue(),
# garde du point 1 de #112). Une clé manquante ou vide ne rattache
# rien (cle_renseignee(), #158) ; pour une clé composée, l'appelant donne NA dès qu'une composante
# est manquante ou vide (la clé jointe par « \r » n'est jamais vide). `s2` : TRUE (défaut), ou
# FALSE pour une ligne lue par l'arrêt par unité seulement, que la détection S2 ne lit pas
# (spécification de B2, § 5.8, erratum v1.0.24, V3 (c) : lignes de garanties_souscrites et de
# parametres). Rend un élément de `lectures` de hypotheses_vue_unites() et de
# arret_refus_ligne(), construit par les seuls constructeurs des lignes lues par unité,
# .lectures_dossiers() (P1, P2) et .lectures_contrats() (P3, `risque_en_cours`). Sans point :
# lue aussi par `risque_en_cours` (P3) ; non exportée.
lecture_unites <- function(table, colonnes, cles, unite = seq_along(cles), garde = TRUE, admises = NULL, lues = NULL,
                           s2 = TRUE) {
  g <- rep_len(garde, length(cles)) & cle_renseignee(cles)
  list(table = table, colonnes = colonnes, cles = as.character(cles[g]), unite = unite[g], admises = admises, lues = lues,
       s2 = s2)
}

# Tables qui décident de la population de P1 et de P2 ou du rattachement de leurs lignes lues
# (spécification `donnees` v1.9, § 9.2, erratum 1.9.4, (iii) (b) ; #175) : un arrêt du bilan sur
# l'une d'elles laisse le rattachement non déterminé (la vue ne rend aucune ligne d'une table
# refusée).
.TABLES_POPULATION_ENGAGEMENT <- c("dossiers", "garanties_souscrites", "sinistres", "evenements", "beneficiaires")

# Arrêt du poste `poste` de `garantie` par le bilan `bilan` réduit (postes_a_arreter(), seule
# implémentation des règles d'arrêt du bilan ; spécification `donnees` v1.9, § 9.2, erratum 1.9.4,
# (iii) (b), et erratum 1.9.6, (iii) ; #175) : TRUE si postes_a_arreter() arrête le poste sur le
# bilan dont refus_tables et vue$visibilite_non_determinee sont restreints aux lignes des tables
# `tables` (NULL : toutes) et dont `controles` est vidé (la règle (iv), constat D03i, n'y entre
# pas) ; `visibilite_seule` TRUE vide aussi refus_tables (règle (iii) seule, descendance comprise).
# Cas (b) : tables qui décident de la population de la famille (.TABLES_POPULATION_ENGAGEMENT,
# .TABLES_POPULATION_P3 de `risque_en_cours`) ; erratum 1.9.6, (iii) : visibilité seule, toutes
# tables. Sans point : lue aussi par `risque_en_cours` (P3) ; non exportée.
arret_bilan_population <- function(catalogue, bilan, postes, garantie, poste, tables, visibilite_seule = FALSE) {
  rt <- bilan$refus_tables
  nd <- bilan$vue$visibilite_non_determinee
  garder_rt <- if (visibilite_seule) rep(FALSE, nrow(rt)) else if (is.null(tables)) rep(TRUE, nrow(rt)) else
    rt$table %in% tables
  garder_nd <- if (is.null(tables)) rep(TRUE, nrow(nd)) else nd$table %in% tables
  bilan$refus_tables <- rt[garder_rt, , drop = FALSE]
  bilan$vue$visibilite_non_determinee <- nd[garder_nd, , drop = FALSE]
  bilan$controles <- bilan$controles[0L, , drop = FALSE]
  pb <- postes_a_arreter(catalogue, bilan, postes, parties_ligne())$postes
  any(!is.na(pb$motif_arret[pb$garantie == garantie & pb$poste == poste]))
}

# Paramètres de la voie du capital (.voie_capital()) lus par unité pour un dossier d'état
# `ouvert` ou non déterminé (spécification de B2, § 5.8, erratum v1.0.23, #174).
.PARAMETRES_CAPITAL <- c("capital_forfaitaire", "taux_capital", "majoration_conjoint", "majoration_enfant")

# Colonnes d'evenements lues par l'automate du dossier (etats_a_date() de `donnees` : événements
# de niveau dossier rattachés par id_dossier) : celles que lisent P1 et P2 dans lectures.csv, hors
# id_sinistre (test statique). Une valeur refusée de portée ligne de l'une d'elles rend l'état du
# dossier non déterminé (.lectures_dossiers() ; #174, avis d'actuary sur 2/2, correction 1 ;
# erratum 1.9.6, (i) : un événement exclu pour engagement ne le rend plus non déterminé).
.COLONNES_AUTOMATE_EVENEMENTS <- c("id_evenement", "id_dossier", "type_evenement", "date_effet", "date_saisie", "montant",
                                   "motif")

# Garanties souscrites de code de garantie refusé (spécification de B2, § 5.8, erratum v1.0.23,
# « Code de garantie refusé », #174 ; lecture de Kleene : le code refusé peut être `deces`) :
# indices des lignes de garanties_souscrites retenues à l'arrêté, d'identifiant renseigné
# (cle_renseignee()), dont la valeur de code_garantie porte un refus de portée ligne
# (lignes_refus_ligne_vue() de `donnees`), hors couverture exclue pour la famille `famille`
# (garanties_couverture_exclue()). Le contrat d'etats_a_date() ne change pas : la famille ajoute
# elle-même les unités possibles qu'elles ouvrent. Sans point : seule sélection, lue par
# calculer_engagement() (dossiers de ces garanties, unités possibles de P1 et de P2) et par
# `risque_en_cours` (sélection de la population de P3, .population_p3()) ; non exportée.
garanties_code_refuse <- function(vue, famille) {
  id <- valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")
  k <- which(vue$retenu$garanties_souscrites & lignes_refus_ligne_vue(vue, "garanties_souscrites", "code_garantie") &
               cle_renseignee(id))
  k[is.na(apparier_cles(id[k], garanties_couverture_exclue(vue, famille)))]
}

# Constructeur des lignes lues par unité de P1 et P2 (liste des lignes lues du § 5.8 de la
# spécification de B2, complétée par l'erratum v1.0.23, déclarée pour les deux postes de la
# famille ; seule construction de la famille, lue par la détection S2, hypotheses_vue_unites(),
# et par l'arrêt par unité, arret_refus_ligne(), #72, #174) : pour chaque dossier de `etats`,
# visibles ou non à A, la ligne de dossiers du dossier, celle de sinistres de son sinistre, les
# lignes d'evenements du sinistre ou du dossier, de prestations et de beneficiaires du dossier,
# la ligne de contrats du contrat de sa garantie souscrite ; si le capital est reconstitué
# (`reconstitue`, logique recyclé sur les dossiers : voie "reconstitution" de .voie_capital()
# pour un dossier ouvert), les lignes d'affiliations de clé (assuré du sinistre, contrat) et, si
# le dossier est instruit, les lignes de famille du sinistre ; la ligne de garanties_souscrites
# de sa garantie souscrite et, pour un dossier d'état `ouvert` ou non déterminé, les lignes de
# parametres de cette garantie nommées dans .PARAMETRES_CAPITAL (un nom refusé de portée ligne
# est inconnu, donc admis), ces deux dernières de champ `s2` FALSE (lues par l'arrêt seulement,
# V3 (c)). État non déterminé : `etat_dossier` NA (unité possible ouverte par un code de
# garantie refusé, garanties_code_refuse()), ou un événement retenu et non exclu pour engagement
# porte sur une colonne de .COLONNES_AUTOMATE_EVENEMENTS une valeur refusée de portée ligne
# (lignes_refus_ligne_vue()), ou est d'un type de TYPES_AUTOMATE et de date d'effet tenue pour
# inconnue (dates_inconnues_vue() ; erratum 1.9.6, (i)) ; rattachement par id_dossier, comme l'automate (un
# événement de niveau sinistre n'en décide pas), ou par id_sinistre pour un événement dont
# id_dossier est refusé de portée ligne (clé inconnue). Clés des unités lues dans la vue (le
# dossier est une ligne de etats_a_date(), ou une ligne de même forme) ; éléments de
# lecture_unites(), dans cet ordre. Rend la liste `lectures` de hypotheses_vue_unites() et de
# arret_refus_ligne().
# `lues` : fonction d'une table qui rend les colonnes que le poste y lit (colonnes_lues() de
# `garanties`, seule dérivation ; spécification de B2, § 5.8, erratum v1.0.24, « Colonnes lues »,
# #112 point 2, #171) : champ `lues` de chaque élément lu par S2, toutes tables (une hypothèse de
# la vue n'y compte dans S2 que si son emprise contient une colonne lue ; contrats : id_contrat et
# nature_contrat en v1, ni partie de fin ni dates) ; sans effet sur l'arrêt, refus_ligne_unites()
# ne lisant pas `lues`.
# `exposition` (#175 ; spécification `donnees` v1.9, § 9.2, erratum 1.9.4, (iii)) : NULL, ou
# list(etats, possible) : unités possibles du poste, sans tenir compte de ses autres causes d'arrêt
# (lignes de même forme que `etats`, dossiers des garanties invisibles compris, cas (c)), et
# `possible` (reconstitution possible de chacune, .voie_capital(), cas (e) et (f)). La liste de
# Kleene, construite par la même règle, est alors l'attribut `exposition` du résultat, lu par
# calculer_engagement() pour postes_arretes seulement (jamais par S2 ni par l'arrêt) : affiliations
# lues pour une unité d'état `ouvert` ou non déterminé dont la reconstitution est possible, famille
# de plus si `instruit` vaut TRUE ou est inconnu ; une unité dont la garantie souscrite n'est pas
# dans la vue (cas (c), erratum 1.9.6, (ii)) lit, de rattachement non déterminé, toute ligne de
# contrats et les lignes d'affiliations de l'assuré de son sinistre (toutes si cet assuré n'est
# pas connu), rattachées à la première telle unité (seule l'existence d'une lecture compte :
# aucun identifiant n'en est publié).
.lectures_dossiers <- function(vue, etats, reconstitue, lues, exposition = NULL) {
  vv <- function(t, c1) as.character(valeurs_vue(vue, t, c1))
  # état non déterminé (spécification `donnees` v1.9, § 9.2, erratum 1.9.6, (i) ; #175) : événement
  # retenu, non exclu pour engagement (un événement exclu sort de la famille et n'est pas lu par
  # l'automate : spécification de B2, § 4.2, erratum v1.0.5, Q-b ; la limite de D04b devient la
  # règle générale), qui porte une valeur refusée de portée ligne sur une colonne de
  # .COLONNES_AUTOMATE_EVENEMENTS (quel que soit son type : le type lui-même peut être refusé), ou
  # dont la date d'effet est tenue pour inconnue (dates_inconnues_vue()) et le type est lu par
  # l'automate (TYPES_AUTOMATE de `donnees`, seule liste, lue par etats_a_date()) ; rattaché par
  # id_dossier, ou par id_sinistre si id_dossier est refusé. Même prédicat pour la liste lue par S2
  # et par l'arrêt et pour la liste de Kleene
  ev_refuse <- Reduce(`|`, lapply(.COLONNES_AUTOMATE_EVENEMENTS,
                                  function(c1) lignes_refus_ligne_vue(vue, "evenements", c1)))
  ev_nd <- vue$retenu$evenements & !vue$exclu$engagement$evenements &
    (ev_refuse | (dates_inconnues_vue(vue, "evenements", "date_effet") &
                    valeurs_vue(vue, "evenements", "type_evenement") %in% TYPES_AUTOMATE))
  cle_refusee <- lignes_refus_ligne_vue(vue, "evenements", "id_dossier")
  adm_par <- valeurs_vue(vue, "parametres", "parametre") %in% .PARAMETRES_CAPITAL |
    lignes_refus_ligne_vue(vue, "parametres", "parametre")
  # `kleene` FALSE : affiliations lues si `reconstitue`, famille si de plus instruit ; TRUE :
  # `reconstitue` est la reconstitution possible, affiliations lues pour un état ouvert ou non
  # déterminé, famille de plus si instruit n'est pas connu faux
  construire <- function(etats, reconstitue, kleene) {
    d <- etats$id_dossier
    s <- as.character(etats$id_sinistre)
    # clés appariées : une clé manquante ou vide ne s'apparie à rien (apparier_cles(), #158) ; clé
    # d'affiliation composée seulement si l'assuré et le contrat sont renseignés
    gs <- vv("dossiers", "id_garantie_souscrite")[apparier_cles(d, vv("dossiers", "id_dossier"))]
    i_gs <- apparier_cles(gs, vv("garanties_souscrites", "id_garantie_souscrite"))
    contrat <- vv("garanties_souscrites", "id_contrat")[i_gs]
    assure <- vv("sinistres", "id_assure")[apparier_cles(s, vv("sinistres", "id_sinistre"))]
    cle_af <- rep(NA_character_, length(d))
    ok_af <- cle_renseignee(assure) & cle_renseignee(contrat)
    cle_af[ok_af] <- paste(assure[ok_af], contrat[ok_af], sep = "\r")
    nd <- is.na(etats$etat_dossier) | !is.na(apparier_cles(d, vv("evenements", "id_dossier")[ev_nd & !cle_refusee])) |
      !is.na(apparier_cles(s, vv("evenements", "id_sinistre")[ev_nd & cle_refusee]))
    lit_par <- etats$etat_dossier %in% "ouvert" | nd
    lit_af <- if (kleene) lit_par & reconstitue else reconstitue
    lit_fam <- if (kleene) lit_af & !(etats$instruit %in% FALSE) else reconstitue & etats$instruit %in% TRUE
    res <- list(lecture_unites("dossiers", "id_dossier", d, lues = lues("dossiers")),
                lecture_unites("sinistres", "id_sinistre", s, lues = lues("sinistres")),
                lecture_unites("evenements", "id_sinistre", s, lues = lues("evenements")),
                lecture_unites("evenements", "id_dossier", d, lues = lues("evenements")),
                lecture_unites("prestations", "id_dossier", d, lues = lues("prestations")),
                lecture_unites("beneficiaires", "id_dossier", d, lues = lues("beneficiaires")),
                lecture_unites("contrats", "id_contrat", contrat, lues = lues("contrats")),
                lecture_unites("affiliations", c("id_assure", "id_contrat"), cle_af, garde = lit_af,
                               lues = lues("affiliations")),
                lecture_unites("famille", "id_sinistre", s, garde = lit_fam, lues = lues("famille")),
                lecture_unites("garanties_souscrites", "id_garantie_souscrite", gs, s2 = FALSE),
                lecture_unites("parametres", "id_garantie_souscrite", gs, garde = lit_par, admises = adm_par,
                               s2 = FALSE))
    # garantie souscrite hors de la vue (Kleene seulement ; erratum 1.9.6, (ii)) : le contrat de la
    # garantie n'est pas lisible ; toute ligne retenue de contrats, et les lignes d'affiliations de
    # l'assuré du sinistre de l'unité (toutes si cet assuré n'est pas connu), sous la garde lit_af,
    # sont rattachées à la première unité en cause (seule l'existence d'une lecture compte).
    # garanties_souscrites et parametres ne sont pas lues : la garantie de l'unité, désignée par sa
    # clé, n'est pas retenue, et ses paramètres sont masqués avec elle
    u <- which(cle_renseignee(gs) & is.na(i_gs))
    if (kleene && length(u)) {
      ct <- vv("contrats", "id_contrat")
      ct <- ct[cle_renseignee(ct)]
      af_as <- vv("affiliations", "id_assure")
      af_ct <- vv("affiliations", "id_contrat")
      ass_u <- assure[u]
      af_ok <- cle_renseignee(af_as) & cle_renseignee(af_ct) &
        (any(!cle_renseignee(ass_u)) | !is.na(apparier_cles(af_as, ass_u)))
      ca <- paste(af_as[af_ok], af_ct[af_ok], sep = "\r")
      res <- c(res, list(
        lecture_unites("contrats", "id_contrat", ct, unite = rep(u[1L], length(ct)), lues = lues("contrats")),
        lecture_unites("affiliations", c("id_assure", "id_contrat"), ca, unite = rep(u[1L], length(ca)),
                       garde = any(lit_af[u]), lues = lues("affiliations"))))
    }
    res
  }
  res <- construire(etats, reconstitue, FALSE)
  if (!is.null(exposition)) attr(res, "exposition") <- construire(exposition$etats, exposition$possible, TRUE)
  res
}

# Salaire de référence par défaut sous l'hypothèse D03c (spécification de B2, § 5.9 ; décision
# E16-1 du mainteneur, option B) : `valeur` déclarée, de forme `<college>=<montant>` joints
# par « ; », et `college` de l'affiliation. La forme de la valeur (collège du domaine de
# college, montant décimal à point, positif ou nul, fini ; collèges distincts) est contrôlée au
# plan par lire_declarations() (`donnees`, erratum v1.0.21, § 2.3, #99), seul lieu de ce
# contrôle ; ici, une valeur vide, un élément sans « = », un montant qui n'est pas un nombre fini
# ou deux collèges égaux sont une erreur interne (le reste de la forme n'est pas revérifié). Rend
# le montant ; collège absent de la liste (contenu qui dépend des données) : NA si `refus` est
# faux, sinon refus plan_incomplet (le lecteur ne refuse qu'une fois les arrêts du poste connus) ;
# `ligne` : affiliation en cause (identifiant publié du refus, #176), NA sans affiliation connue.
.salaire_d03c <- function(valeur, college, poste, refus, ligne = NA_character_) {
  morceaux <- strsplit(valeur, ";", fixed = TRUE)[[1L]]
  cles <- sub("=.*$", "", morceaux)
  montants <- suppressWarnings(as.numeric(sub("^[^=]*=", "", morceaux)))
  if (length(morceaux) == 0L || !all(grepl("=", morceaux, fixed = TRUE)) || !all(is.finite(montants)) ||
      anyDuplicated(cles)) {
    stop("erreur interne de provie : hypoth\u00e8se D03c de valeur \u00ab ", valeur,
         " \u00bb, hors de la forme contr\u00f4l\u00e9e au plan (lire_declarations())", call. = FALSE)
  }
  i <- match(college, cles)
  if (is.na(i)) {
    if (!refus) return(NA_real_)
    refuser(paste0("plan : hypoth\u00e8se D03c (comptes_sociaux, ", poste, ") : valeur \u00ab ", valeur,
                   " \u00bb sans salaire pour le coll\u00e8ge ", college,
                   if (!is.na(ligne)) paste0(" (affiliation ", ligne, ")")), "plan_incomplet", module = "engagement",
            table = if (!is.na(ligne)) "affiliations" else NA_character_,
            colonne = if (!is.na(ligne)) "salaire_reference" else NA_character_,
            identifiants = if (!is.na(ligne)) ligne else character(0),
            attendu = paste0(college, "=<montant>"), recu = valeur)
  }
  montants[i]
}

# Refus de lecture R3 (spécification de B2, § 5.9 et § 6.2, erratum v1.0.21, #113, option (a)) :
# un dossier dont l'assiette est lue sous D03c (`d03c` vrai) et dont une des grandeurs `...`
# (vecteurs parallèles à `id_dossier` : capital, solde, montant) est infinie ou NaN donne un
# refus plan_invalide qui nomme le plus petit dossier en cause (ordre des octets). Un
# débordement d'un dossier hors D03c (valeur de la base) n'est pas refusé ici (limite, #189) :
# erreur brute de valeur_actuelle_probable() à frais nuls (salaire de 1e308), montant infini
# calculé avec des frais (salaire de 6e307, frais de 0,1) ; total de poste qui déborde sur des
# dossiers finis : #190.
# L'appelant ne l'appelle qu'une fois tous les arrêts du poste écartés (rang du § 6.2).
.refuser_debordement_d03c <- function(id_dossier, d03c, ..., poste) {
  deborde <- Reduce(`|`, lapply(list(...), function(x) is.infinite(x) | is.nan(x)), rep(FALSE, length(id_dossier)))
  en_cause <- id_dossier[d03c & deborde]
  if (length(en_cause) == 0L) return(invisible(NULL))
  premier <- sort(as.character(en_cause), method = "radix")[1L]
  refuser(paste0("plan : hypoth\u00e8se D03c (comptes_sociaux, ", poste, ") : capital, solde ou montant non fini du ",
                 "dossier ", premier, " sous le salaire d\u00e9clar\u00e9 (d\u00e9bordement des doubles)"),
          "plan_invalide", module = "engagement", identifiants = premier,
          attendu = "capital, solde et montant finis sous le salaire d\u00e9clar\u00e9")
}

# Refus de lecture R2 puis R1 de D03c (spécification de B2, § 5.9 et § 6.2, erratum v1.0.21,
# #108), dans cet ordre, à partir des colonnes `refus`, `refus_ligne`, `refus_valeur` et
# `refus_college` de capital_deces_dossier() (`calc`) : R2, salaire manquant d'une affiliation
# sans hypothèse D03c du poste ou de `tous`, avec une hypothèse D03c de comptes_sociaux appliquée
# à la ligne pour un autre poste seulement : refus declaration_manquante qui nomme la plus petite
# affiliation en cause (ordre des octets) ; R1, collège de l'affiliation absent de la valeur
# lue : refus plan_incomplet de .salaire_d03c(), qui nomme le plus petit collège absent (ordre des
# octets) et, parmi les affiliations en cause de ce collège, la plus petite (§ 6.2, « Identifiant
# publié », #176 ; la valeur lue est celle de cette affiliation). L'appelant ne l'appelle qu'une
# fois tous les arrêts du poste écartés (rang du § 6.2).
.refuser_lecture_d03c <- function(calc, poste) {
  r2 <- which(calc$refus %in% "declaration_manquante")
  if (length(r2)) {
    premier <- sort(calc$refus_ligne[r2], method = "radix")[1L]
    refuser(paste0("engagement : salaire de r\u00e9f\u00e9rence manquant de l'affiliation ", premier,
                   " sans hypoth\u00e8se D03c d\u00e9clar\u00e9e pour ", poste, " ou tous (comptes_sociaux), ",
                   "hypoth\u00e8se d\u00e9clar\u00e9e pour un autre poste seulement"),
            "declaration_manquante", module = "engagement", table = "affiliations", colonne = "salaire_reference",
            identifiants = premier)
  }
  r1 <- which(calc$refus %in% "plan_incomplet")
  if (length(r1)) {
    j <- r1[order(calc$refus_college[r1], calc$refus_ligne[r1], method = "radix")[1L]]
    .salaire_d03c(calc$refus_valeur[j], calc$refus_college[j], poste, TRUE, calc$refus_ligne[j])
  }
  invisible(NULL)
}

# Voie du capital des dossiers de garanties souscrites `gs` (identifiants, un par dossier ;
# spécification de B2, § 5.3 ; spécification `donnees` v1.9, § 9.2, erratum 1.9.4, (iii) (e)) :
# paramètres lus par parametre_vue() pour la famille engagement, capital_forfaitaire,
# taux_capital, majoration_conjoint et majoration_enfant. Rend list(voie, forfait, taux,
# majoration_conjoint, majoration_enfant, reconstitution_possible) (paramètres : éléments de
# parametre_vue()) ; `voie`, une valeur par dossier : NA (non déterminée : l'un des quatre
# paramètres est lu à plusieurs valeurs, ou une de ses lignes retenues est exclue pour
# engagement, erratum v1.0.7, ou la table `parametres` est refusée en portée table,
# table_refusee_vue(), quelle qu'en soit la cause ; #175), sinon
# "forfait" (capital_forfaitaire présent), "reconstitution" (taux_capital présent, sans
# capital_forfaitaire : affiliations, et famille si le dossier est instruit, lues) ou "aucune"
# (ni l'un ni l'autre). `reconstitution_possible`, une valeur par dossier (lecture de Kleene,
# erratum 1.9.4, (iii) (e) ; #175) : FALSE seulement si une valeur connue exclut la
# reconstitution, capital_forfaitaire unique, connu, non exclu et non refusé (parametre_vue(),
# élément `refuse`), ou ni capital_forfaitaire ni taux_capital présent (absence connue : aucune
# ligne, ni ambiguë, ni exclue, ni refusée, dans une table `parametres` lue) ; table
# `parametres` refusée en portée table : non déterminée, reconstitution possible ; une garantie
# souscrite hors de la vue (non retenue, ses paramètres masqués, ou clé manquante) la laisse
# possible. Elle coïncide avec la voie
# "reconstitution" quand ces valeurs sont déterminées. Calcule la voie sans calculer le montant.
# Seule fonction de choix de la voie, lue par .reconstituer_capital() (calcul du capital) et par
# calculer_engagement() (lignes d'affiliations et de famille lues par unité, arrêt par unité et
# S2 ; `reconstitution_possible` : lignes lues pour postes_arretes, #175).
.voie_capital <- function(vue, gs) {
  forfait <- parametre_vue(vue, "capital_forfaitaire", gs, "engagement")
  taux <- parametre_vue(vue, "taux_capital", gs, "engagement")
  mc <- parametre_vue(vue, "majoration_conjoint", gs, "engagement")
  me <- parametre_vue(vue, "majoration_enfant", gs, "engagement")
  # table parametres refusée en portée table : ses lignes sont illisibles, l'absence n'est pas
  # connue (erratum 1.9.4, (iii) (e) ; #175)
  illisible <- table_refusee_vue(vue, "parametres")
  indetermine <- forfait$ambigu | taux$ambigu | mc$ambigu | me$ambigu |
    forfait$exclu | taux$exclu | mc$exclu | me$exclu | illisible
  voie <- rep(NA_character_, length(gs))
  voie[!indetermine] <- "aucune"
  voie[!indetermine & !is.na(taux$valeur)] <- "reconstitution"
  voie[!indetermine & !is.na(forfait$valeur)] <- "forfait"
  sur <- function(x) !x$ambigu & !x$exclu & !x$refuse
  dans_vue <- !is.na(apparier_cles(gs, valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite")))
  exclue <- (!is.na(forfait$valeur) & sur(forfait)) |
    (is.na(forfait$valeur) & sur(forfait) & is.na(taux$valeur) & sur(taux))
  list(voie = voie, forfait = forfait, taux = taux, majoration_conjoint = mc, majoration_enfant = me,
       reconstitution_possible = !dans_vue | illisible | !exclue)
}

# Capital reconstitué des dossiers `ouvert` (spécification de B2, § 5.3) : `etats` (lignes de
# etats_a_date()) ; `parametres` : paramètres du poste (plan). capital_forfaitaire s'il est
# présent ; sinon assiette (salaire_reference de l'affiliation retenue de l'assuré du sinistre
# sous le contrat et au collège de la garantie, erratum v1.0.10, dont [date_debut ; date_fin]
# contient la survenance) x
# taux_capital + majorations (affiliations exclues pour la famille « engagement »,
# vue$exclu$engagement$affiliations, hors du choix : une affiliation exclue ne couvre rien) :
# instruit, famille retenue rattachée au sinistre (un conjoint
# vivant à la survenance, de lien déclaré, ouvre majoration_conjoint ; chaque enfant vivant à la
# survenance d'âge inférieur à age_limite_enfant_majoration, ou a_naitre, ou handicape, ouvre
# majoration_enfant) ; non instruit, structure_familiale du plan (espérance, jugement
# d'expert) ; une majoration absente vaut 0. Salaire manquant d'une affiliation dont la ligne
# porte une hypothèse D03c placée (comptes_sociaux, poste `poste` ou `tous`) : salaire déclaré
# pour son collège (§ 5.9, option B ; forme de la valeur contrôlée au plan, erratum v1.0.21).
# Rend data.frame (capital, structure, arret, d03c, reconstitue, refus, refus_ligne,
# refus_valeur, refus_college) : `refus` : refus de lecture différé du dossier (§ 6.2, erratum
# v1.0.21, #108), jamais levé ici : declaration_manquante (R2 : salaire manquant, hypothèse D03c
# de comptes_sociaux appliquée à la ligne pour un autre poste seulement), plan_incomplet (R1 :
# collège de l'affiliation absent de la valeur lue), NA sinon ; le capital du dossier reste
# alors NA ; `refus_ligne` : affiliation en cause ; `refus_valeur`, `refus_college` : valeur
# lue et collège (R1) ; `structure` vrai si la structure familiale du plan entre dans le
# montant ; `d03c` vrai si le salaire déclaré sous D03c entre dans le montant (source S1, § 5.8) ;
# `reconstitue` vrai si le capital est reconstitué (sans capital_forfaitaire : affiliations, et
# famille si instruit, lues ; lignes lues de la source S2, § 5.8) ;
# `arret` : motif d'arrêt du poste né du dossier (affiliation_non_determinee : aucune ou
# plusieurs affiliations de ce collège couvrent la survenance, ou collège inconnu de la
# garantie ou d'une affiliation de l'assuré au contrat couvrant la survenance ; parametre_non_determine : taux_capital et
# capital_forfaitaire absents, ou paramètre lu à plusieurs valeurs ou dont une ligne retenue
# est exclue pour engagement, erratum v1.0.7 ; assiette_non_determinee, arrêt réel et non une
# garde (erratum v1.0.21) : salaire de l'affiliation manquant sans hypothèse D03c du poste ou
# de `tous` appliquée à la ligne ; famille_non_determinee :
# dossier instruit dont une ligne de famille rattachée au sinistre est exclue pour engagement,
# ou dont un enfant vivant a un âge inconnu sans situation a_naitre ou handicape, erratum
# v1.0.6), NA sinon.
.reconstituer_capital <- function(vue, etats, parametres, conventions, poste) {
  n <- nrow(etats)
  res <- data.frame(capital = rep(NA_real_, n), structure = rep(FALSE, n), arret = rep(NA_character_, n),
                    d03c = rep(FALSE, n), reconstitue = rep(FALSE, n), refus = rep(NA_character_, n),
                    refus_ligne = rep(NA_character_, n), refus_valeur = rep(NA_character_, n),
                    refus_college = rep(NA_character_, n), stringsAsFactors = FALSE)
  if (n == 0L) return(res)
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  # clés appariées : une clé manquante ou vide ne s'apparie à rien (apparier_cles(), #158)
  i_dos <- apparier_cles(etats$id_dossier, vv("dossiers", "id_dossier"))
  gs <- vv("dossiers", "id_garantie_souscrite")[i_dos]
  i_sin <- apparier_cles(etats$id_sinistre, vv("sinistres", "id_sinistre"))
  assure <- vv("sinistres", "id_assure")[i_sin]
  survenance <- as.numeric(etats$date_entree_etat)
  contrat <- vv("garanties_souscrites", "id_contrat")[apparier_cles(gs, vv("garanties_souscrites", "id_garantie_souscrite"))]
  # voie du capital (.voie_capital(), seule fonction de choix, lue aussi par calculer_engagement()
  # pour les lignes lues par unité) : capital_forfaitaire présent, capital forfaitaire ; voie non
  # déterminée (paramètre lu à plusieurs valeurs, ou ligne retenue exclue pour engagement,
  # erratum v1.0.7 : une valeur exclue ne vaut jamais 0 et n'est jamais lue comme absente), ou ni
  # capital_forfaitaire ni taux_capital : arrêt parametre_non_determine ; sinon, reconstitution
  vc <- .voie_capital(vue, gs)
  forfait <- vc$forfait
  taux <- vc$taux
  mc <- vc$majoration_conjoint
  me <- vc$majoration_enfant
  avec_forfait <- vc$voie %in% "forfait"
  res$capital[avec_forfait] <- forfait$valeur[avec_forfait]
  res$arret[!(vc$voie %in% c("forfait", "reconstitution"))] <- "parametre_non_determine"
  a_calculer <- which(vc$voie %in% "reconstitution")
  res$reconstitue[a_calculer] <- TRUE
  if (length(a_calculer) == 0L) return(res)
  # assiette : affiliation retenue, non exclue pour la famille, de l'assuré sous le contrat et
  # au collège de la garantie souscrite du dossier, couvrant la survenance (erratum v1.0.10) ;
  # jointure par clé (assuré, contrat), sans produit croisé, puis filtre sur le collège.
  # Lecture de Kleene : un collège inconnu de la garantie souscrite, ou d'une affiliation de
  # l'assuré au contrat couvrant la survenance, rend l'affiliation non déterminée.
  college <- vv("garanties_souscrites", "college")[apparier_cles(gs, vv("garanties_souscrites", "id_garantie_souscrite"))]
  af_assure <- as.character(vv("affiliations", "id_assure"))
  af_contrat <- as.character(vv("affiliations", "id_contrat"))
  af_college <- as.character(vv("affiliations", "college"))
  af_id <- as.character(vv("affiliations", "id_affiliation"))
  af_debut <- as.numeric(vv("affiliations", "date_debut"))
  af_fin <- as.numeric(vv("affiliations", "date_fin"))
  # dates tenues pour inconnues par D02a sous H (R5 ; dates_inconnues_vue(), spécification
  # `donnees` v1.9, § 9.4, #90) : couverture de la survenance inconnue, jamais une fin ouverte
  af_inconnue <- dates_inconnues_vue(vue, "affiliations", "date_debut") | dates_inconnues_vue(vue, "affiliations", "date_fin")
  af_fin[is.na(af_fin)] <- Inf
  salaire <- vv("affiliations", "salaire_reference")
  # clé (assuré, contrat) composée seulement si ses deux composantes sont renseignées (#158)
  af_ok <- which(cle_renseignee(af_assure) & cle_renseignee(af_contrat) & (!is.na(af_debut) | af_inconnue) &
                   !vue$exclu$engagement$affiliations)
  par_cle <- split(af_ok, paste(af_assure[af_ok], af_contrat[af_ok], sep = "\r"))
  cle_dossier <- rep(NA_character_, length(a_calculer))
  ok_cle <- cle_renseignee(assure[a_calculer]) & cle_renseignee(contrat[a_calculer])
  cle_dossier[ok_cle] <- paste(as.character(assure[a_calculer][ok_cle]), as.character(contrat[a_calculer][ok_cle]), sep = "\r")
  cand <- par_cle[cle_dossier]
  cand[vapply(cand, is.null, NA)] <- list(integer(0))
  ii <- rep(seq_along(a_calculer), lengths(cand))
  kk <- unlist(cand, use.names = FALSE)
  couvre <- af_debut[kk] <= survenance[a_calculer][ii] & af_fin[kk] >= survenance[a_calculer][ii]
  # affiliation de dates inconnues (Kleene) : peut couvrir la survenance ; de collège égal ou
  # inconnu, elle rend l'affiliation non déterminée
  couvre_inconnu <- af_inconnue[kk] & (is.na(af_college[kk]) | (af_college[kk] == as.character(college[a_calculer][ii])) %in% TRUE)
  couvre[af_inconnue[kk]] <- FALSE
  college_inconnu <- is.na(college[a_calculer]) |
    tabulate(ii[couvre & is.na(af_college[kk])], nbins = length(a_calculer)) > 0L |
    tabulate(ii[couvre_inconnu], nbins = length(a_calculer)) > 0L
  couvre <- couvre & (af_college[kk] == as.character(college[a_calculer][ii])) %in% TRUE
  nb <- tabulate(ii[couvre], nbins = length(a_calculer))
  k1 <- rep(NA_integer_, length(a_calculer))
  k1[ii[couvre]] <- kk[couvre]
  assiette <- rep(NA_real_, n)
  res$arret[a_calculer[nb != 1L | college_inconnu]] <- "affiliation_non_determinee"
  un <- nb == 1L & !college_inconnu
  sal <- salaire[k1[un]]
  # salaire manquant : hypothèse D03c de la ligne de l'affiliation (§ 5.9), valeur lue ici sans
  # refus ; refus de lecture différés, marqués dans `refus` (levés par calculer_engagement() une
  # fois tous les arrêts du poste écartés, § 6.2, erratum v1.0.21, #108) : hypothèse D03c de
  # comptes_sociaux appliquée à la ligne pour un autre poste seulement (R2,
  # declaration_manquante) ; collège absent de la valeur lue (R1, plan_incomplet). Sans
  # hypothèse D03c appliquée à la ligne (traitement X conserver) : arrêt assiette_non_determinee
  # (arrêt réel, non une garde)
  manque <- which(is.na(sal))
  h_d03c <- hypothese_vue(vue, "D03c", .REFERENTIEL_B2, "affiliations", k1[un][manque], poste)
  lue <- !is.na(h_d03c)
  autre <- !lue & !is.na(hypothese_vue(vue, "D03c", .REFERENTIEL_B2, "affiliations", k1[un][manque], poste,
                                       autre_poste = TRUE))
  d03c <- list(i = a_calculer[un][manque][lue], valeur = h_d03c[lue], college = af_college[k1[un][manque][lue]],
               ligne = af_id[k1[un][manque][lue]])
  res$arret[a_calculer[un][manque][!lue & !autre]] <- "assiette_non_determinee"
  r2 <- a_calculer[un][manque][autre]
  res$refus[r2] <- "declaration_manquante"
  res$refus_ligne[r2] <- af_id[k1[un][manque][autre]]
  res$d03c[d03c$i] <- TRUE
  assiette[a_calculer[un]] <- sal
  assiette[d03c$i] <- vapply(seq_along(d03c$i), function(j) .salaire_d03c(d03c$valeur[j], d03c$college[j], poste, FALSE),
                             0)
  r1 <- which(is.na(assiette[d03c$i]))
  res$refus[d03c$i[r1]] <- "plan_incomplet"
  res$refus_ligne[d03c$i[r1]] <- d03c$ligne[r1]
  res$refus_valeur[d03c$i[r1]] <- d03c$valeur[r1]
  res$refus_college[d03c$i[r1]] <- d03c$college[r1]
  a_calculer <- a_calculer[is.na(res$arret[a_calculer])]
  if (length(a_calculer) == 0L) return(res)
  mc0 <- ifelse(is.na(mc$valeur), 0, mc$valeur)
  me0 <- ifelse(is.na(me$valeur), 0, me$valeur)
  base <- assiette * taux$valeur
  instruit <- etats$instruit
  # instruction tenue pour inconnue par D02a sous H (R10 ; etats_a_date() rend NA) : structure du
  # plan ou famille réelle, non déterminé ; arrêt parametre_non_determine
  instr_inconnue <- dates_inconnues_vue(vue, "sinistres", "date_instruction")[i_sin] %in% TRUE
  res$arret[a_calculer[is.na(instruit[a_calculer]) & instr_inconnue[a_calculer]]] <- "parametre_non_determine"
  a_calculer <- a_calculer[is.na(res$arret[a_calculer])]
  if (length(a_calculer) == 0L) return(res)
  if (anyNA(instruit[a_calculer])) {
    i <- a_calculer[is.na(instruit[a_calculer])][1L]
    stop("erreur interne de provie : dossier \u00e0 reconstituer dont l'instruction est inconnue (", etats$id_dossier[i],
         ") : le poste aurait d\u00fb \u00eatre arr\u00eat\u00e9 (sp\u00e9cification de B2, \u00a7 4.3)", call. = FALSE)
  }
  # non instruit : structure familiale du plan (espérance, jugement d'expert)
  ni <- a_calculer[!instruit[a_calculer]]
  if (length(ni)) {
    sf <- parametres$structure_familiale
    res$capital[ni] <- base[ni] + assiette[ni] * (mc0[ni] * sf$taux_conjoint + me0[ni] * sf$nombre_enfants)
    res$structure[ni] <- TRUE
  }
  # instruit : famille retenue rattachée au sinistre, jointure par id_sinistre ; lecture de
  # Kleene (erratum v1.0.6) : une ligne exclue pour engagement est inconnue (lien et âge), un
  # enfant vivant d'âge inconnu sans situation a_naitre ou handicape a une majoration inconnue ;
  # dans les deux cas, arrêt famille_non_determinee (jamais compté pour zéro). La date de
  # naissance d'un conjoint n'est pas lue ; date_deces manquante : vivant.
  ins <- a_calculer[instruit[a_calculer]]
  if (length(ins)) {
    f_sin <- as.character(vv("famille", "id_sinistre"))
    f_ok <- which(!is.na(f_sin))
    par_sin <- split(f_ok, f_sin[f_ok])
    cf <- par_sin[as.character(etats$id_sinistre[ins])]
    cf[vapply(cf, is.null, NA)] <- list(integer(0))
    jj <- rep(seq_along(ins), lengths(cf))
    k <- unlist(cf, use.names = FALSE)
    exclue <- vue$exclu$engagement$famille[k]
    surv <- survenance[ins][jj]
    f_deces <- as.numeric(vv("famille", "date_deces"))[k]
    lien <- vv("famille", "lien")[k]
    vivant <- is.na(f_deces) | f_deces > surv
    conjoint <- tabulate(jj[!exclue & vivant & lien %in% parametres$liens_conjoint_majoration], nbins = length(ins)) > 0L
    enf <- !exclue & vivant & lien %in% "enfant"
    age <- calculer_age(vv("famille", "date_naissance")[k][enf], etats$date_entree_etat[ins][jj[enf]], conventions$age)
    compte <- (age < parametres$age_limite_enfant_majoration) |
      vv("famille", "situation")[k][enf] %in% c("a_naitre", "handicape")
    inconnu <- tabulate(c(jj[exclue], jj[enf][is.na(compte)]), nbins = length(ins)) > 0L
    enfants <- tabulate(jj[enf][compte %in% TRUE], nbins = length(ins))
    connu <- !inconnu
    res$capital[ins[connu]] <- base[ins[connu]] + assiette[ins[connu]] * (mc0[ins[connu]] * conjoint[connu] +
                                                                           me0[ins[connu]] * enfants[connu])
    res$arret[ins[inconnu]] <- "famille_non_determinee"
  }
  res
}

# Capital des dossiers `etats` (lignes de etats_a_date()) (spécification de B2, § 5.3 ;
# spécification de B3b, § C.4, Q3 (a), M958) : `a_reconstituer` (logique, un par dossier, sans
# NA) désigne les dossiers dont le capital est reconstitué par .reconstituer_capital() (forfait,
# assiette avec famille réelle, ou structure familiale du plan) ; les autres prennent
# montant_en_vigueur. capital_deces_dossier() (P1, P2) passe les dossiers `ouvert` ; la composante
# cout_moyen y ajoute les dossiers `clos` sans montant en vigueur. Rend un data.frame, une ligne
# par dossier : capital, structure, d03c, reconstitue, arret, refus, refus_ligne, refus_valeur,
# refus_college (colonnes de .reconstituer_capital() ; FALSE ou NA pour un dossier qui n'est pas
# reconstitué). Seule lecture du capital d'un dossier de la famille.
.capital_dossiers <- function(vue, etats, a_reconstituer, parametres, conventions, poste) {
  n <- nrow(etats)
  if (!is.logical(a_reconstituer) || length(a_reconstituer) != n || anyNA(a_reconstituer)) {
    stop("erreur interne de provie : .capital_dossiers() : `a_reconstituer` doit \u00eatre un logique sans NA, un par dossier",
         call. = FALSE)
  }
  rec <- .reconstituer_capital(vue, etats[a_reconstituer, , drop = FALSE], parametres, conventions, poste)
  res <- data.frame(capital = etats$montant_en_vigueur, structure = rep(FALSE, n), d03c = rep(FALSE, n),
                    reconstitue = rep(FALSE, n), arret = rep(NA_character_, n), refus = rep(NA_character_, n),
                    refus_ligne = rep(NA_character_, n), refus_valeur = rep(NA_character_, n),
                    refus_college = rep(NA_character_, n), stringsAsFactors = FALSE)
  for (col in names(res)) res[[col]][a_reconstituer] <- rec[[col]]
  res
}

# Capital, solde et montant des dossiers `etats` (lignes de etats_a_date() de la population
# d'un poste de P1 ou P2) sous la méthode `methode` (spécification de B2, § 5.3 et § 5.4 ; une
# seule fonction pour les quatre méthodes, `switch` à branches explicites sur l'horizon) :
# capital (montant_en_vigueur d'un capital_du ; capital reconstitué d'un ouvert), facteur
# d'issue (ouvert de sinistre deces : 1 - taux_sans_suite ; ouvert de sinistre iad :
# probabilite_reconnaissance_iad ; capital_du : 1), solde revalorisé à l'arrêté = capital x
# F(survenance, A) - somme des prestations capital retenues du dossier x F(règlement, A),
# montant = solde x F(A, horizon) (horizon : A pour `arrete` ; A + delai_reglement_jours pour
# `reglement` ; pour `depot`, connaissance du décès + 10 ans, ou A + duree_sans_depot_annees
# ans pour un décès antérieur au 1er janvier 2015 (anniversaires ; un 29 février donne le
# 1er mars) ; F = 1 si l'horizon est au plus l'arrêté), date du flux (horizon, au plus tôt
# A + 1), statut du dossier. `prestations` : lignes de la vue non exclues (indices) ; `poste` :
# poste du calcul (hypothèse D03c du poste ou de `tous`, § 5.9). Rend un data.frame, une ligne
# par dossier (`d03c` : salaire déclaré sous D03c lu, source S1 du § 5.8 ; `reconstitue` :
# capital reconstitué, affiliations et famille lues, lignes lues de la source S2 ; `refus`,
# `refus_ligne`, `refus_valeur`, `refus_college` : refus de lecture différé de
# .reconstituer_capital(), NA pour un dossier qui n'est pas ouvert ; solde et montant NA).
capital_deces_dossier <- function(vue, plan, etats, methode, parametres, prestations, poste) {
  horizon <- .HORIZONS[[methode]]
  a <- vue$bilan$vue$date_arrete
  rv <- .revalorisation_plan(plan)
  conventions <- plan$conventions
  n <- nrow(etats)
  # capital des dossiers (.capital_dossiers(), seule lecture du capital, partagée avec la
  # composante cout_moyen) : seuls les dossiers `ouvert` sont reconstitués
  ouvert <- etats$etat_dossier == "ouvert"
  cap <- .capital_dossiers(vue, etats, ouvert, parametres, conventions, poste)
  capital <- cap$capital
  structure_f <- cap$structure
  arret <- cap$arret
  d03c <- cap$d03c
  reconstitue <- cap$reconstitue
  refus <- cap[c("refus", "refus_ligne", "refus_valeur", "refus_college")]
  issue <- rep(1, n)
  issue[ouvert & etats$etat %in% "deces"] <- 1 - parametres$taux_sans_suite
  issue[ouvert & etats$etat %in% "iad"] <- parametres$probabilite_reconnaissance_iad
  res <- data.frame(id_dossier = etats$id_dossier, capital = capital, issue = issue, structure = structure_f,
                    d03c = d03c, reconstitue = reconstitue, arret = arret, solde = rep(NA_real_, n),
                    montant = rep(NA_real_, n),
                    date_flux = structure(rep(as.numeric(a) + 1, n), class = "Date"),
                    horizon = structure(rep(as.numeric(a), n), class = "Date"), horizon_echu = rep(FALSE, n),
                    refus, stringsAsFactors = FALSE)
  # dossier à refus de lecture différé (R1, R2) : capital inconnu, ni solde ni montant
  ok <- which(is.na(arret) & is.na(refus$refus))
  if (length(ok) == 0L) return(res)
  taux_futur <- rv$taux_futur
  f <- function(debut, fin) facteur_revalorisation(debut, fin, rv$taux_par_annee, rv$prorata, conventions, a, taux_futur)
  solde <- capital[ok] * f(etats$date_entree_etat[ok], a)
  # prestations capital retenues du dossier (paiements et régularisations, signées)
  ptype <- valeurs_vue(vue, "prestations", "type_prestation")[prestations]
  k <- prestations[ptype %in% "capital"]
  if (length(k)) {
    pm <- valeurs_vue(vue, "prestations", "montant")[k]
    pr <- valeurs_vue(vue, "prestations", "date_reglement")[k]
    j <- apparier_cles(valeurs_vue(vue, "prestations", "id_dossier")[k], etats$id_dossier[ok])
    garde <- !is.na(j)
    if (any(garde)) {
      paye <- pm[garde] * f(pr[garde], a)
      s <- vapply(split(paye, factor(j[garde], levels = seq_along(ok))), sum, 0)
      solde <- solde - unname(s)
    }
  }
  res$solde[ok] <- solde
  fin_h <- switch(horizon,
    arrete = rep(as.numeric(a), length(ok)),
    reglement = rep(as.numeric(a) + parametres$delai_reglement_jours, length(ok)),
    depot = {
      decl <- valeurs_vue(vue, "sinistres", "date_declaration")[apparier_cles(etats$id_sinistre[ok],
                                                                              valeurs_vue(vue, "sinistres", "id_sinistre"))]
      legal <- as.numeric(etats$date_entree_etat[ok]) >= as.numeric(.DEBUT_DEPOT_LEGAL)
      h <- as.numeric(date_atteinte_age(rep(a, length(ok)), rv$duree_sans_depot_annees, "revolu"))
      h[legal] <- as.numeric(date_atteinte_age(decl[legal], .ANNEES_DEPOT_CDC, "revolu"))
      h
    })
  echu <- fin_h <= as.numeric(a)
  fin_h[echu] <- as.numeric(a)
  res$montant[ok] <- solde * f(rep(a, length(ok)), structure(fin_h, class = "Date"))
  res$date_flux[ok] <- structure(pmax(fin_h, as.numeric(a) + 1), class = "Date")
  res$horizon[ok] <- structure(fin_h, class = "Date")
  res$horizon_echu[ok] <- echu & horizon == "depot"
  res
}

# --- Point d'appel de la famille -----------------------------------------------------

# Cellule d'un poste (ADR 0010, point 6) : segmentation et segment `ensemble`, niveau `calcul`.
.cellule <- function(garantie, poste, famille, provision, montant, nombre, methode, statut_methode, statut_resultat,
                     motif_arret) {
  res <- data.frame(garantie = garantie, referentiel = .REFERENTIEL_B2, poste = poste, famille = famille,
                    provision = provision, segmentation = "ensemble", segment = "ensemble", niveau = "calcul",
                    montant = as.double(montant), nombre_dossiers = as.integer(nombre), methode = methode,
                    statut_methode = statut_methode, statut_resultat = statut_resultat,
                    statut_calcul = if (is.na(motif_arret)) "calcule" else "arrete", motif_arret = motif_arret,
                    stringsAsFactors = FALSE)
  res[COLONNES_CELLULES]
}

# Statut le plus faible d'un ensemble de statuts (STATUTS_RESULTAT_B2) ; `exact` sans élément.
# Sans point : lue aussi par `risque_en_cours` ; non exportée.
statut_le_plus_faible <- function(statuts) {
  if (length(statuts) == 0L) return("exact")
  STATUTS_RESULTAT_B2[max(match(statuts, STATUTS_RESULTAT_B2))]
}

.dossiers_vides <- function() {
  data.frame(id_dossier = character(0), id_sinistre = character(0), garantie = character(0), referentiel = character(0),
             poste = character(0), etat = character(0), date_entree_etat = structure(numeric(0), class = "Date"),
             montant = numeric(0), methode = character(0), statut_resultat = character(0),
             hypotheses_defaut = character(0), stringsAsFactors = FALSE)
}

.echeancier_vide <- function() {
  data.frame(cle = character(0), referentiel = character(0), poste = character(0),
             date = structure(numeric(0), class = "Date"), etat = character(0), type_flux = character(0),
             flux = numeric(0), probabilite = numeric(0), actualisation = numeric(0), valeur_actuelle = numeric(0),
             stringsAsFactors = FALSE)
}

.indicateurs_vides <- function() {
  data.frame(regle = character(0), poste = character(0), garantie = character(0), valeur_regle = numeric(0),
             valeur_retenue = numeric(0), depassement = logical(0), detail = character(0), stringsAsFactors = FALSE)
}

# Statut d'une méthode dans le catalogue (spécification de B2, § 4.1) : la première méthode du
# champ est la recommandée, les suivantes alternatives. Sans point : lue aussi par
# `risque_en_cours`, non exportée.
statut_methode_catalogue <- function(catalogue, garantie, poste, champ, methode) {
  ligne <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  m <- methodes_poste(ligne$methodes, poste, "methodes", ligne$composantes)
  m <- m$methode[m$champ == champ]
  if (!(methode %in% m)) stop("erreur interne de provie : m\u00e9thode ", methode, " hors du catalogue du poste ", poste,
                              call. = FALSE)
  if (identical(methode, m[1L])) "recommandee" else "alternative"
}

# Ligne d'indicateur de plan mixte (spécification de B2, § 5.4 ; étendue à la composante
# cout_moyen du poste des tardifs, M982, Q-154 (a)) : une seule ligne, de poste `ensemble`, dès
# que les méthodes déclarées parmi P1, P2 et tardifs/cout_moyen mêlent l'horizon `arrete` et un
# autre (« règlement » ou dépôt) ; aucune ligne pour un plan homogène, ni sans P1 ou P2 déclaré.
# Détail : « poste=méthode » de P1 et de P2 joints par « ; », puis « ;tardifs=<méthode> » si la
# composante est déclarée (chaîne à deux postes inchangée sans elle).
.indicateur_mixte <- function(plan, garantie) {
  m1 <- plan$postes[[garantie]]$sinistres_declares_non_regles$methode
  m2 <- plan$postes[[garantie]]$capitaux_non_reclames$methode
  m3 <- plan$postes[[garantie]]$tardifs$cout_moyen$methode
  if (is.null(m1) || is.null(m2)) return(.indicateurs_vides())
  arrete <- vapply(c(m1, m2, m3), function(m) .HORIZONS[[m]] == "arrete", NA)
  if (all(arrete) || !any(arrete)) return(.indicateurs_vides())
  data.frame(regle = "methode_revalorisation_mixte", poste = "ensemble", garantie = garantie, valeur_regle = NA_real_,
             valeur_retenue = NA_real_, depassement = TRUE,
             detail = paste0("sinistres_declares_non_regles=", m1, ";capitaux_non_reclames=", m2,
                             if (!is.null(m3)) paste0(";tardifs=", m3) else ""), stringsAsFactors = FALSE)
}

# Exposition du poste `poste` de `garantie` aux lignes de portée ligne de refus_tables (condition
# (2) de postes_arretes, #175 ; spécification `donnees` v1.9, § 9.2, erratum 1.9.4, (iii)) :
# indices dans pa_tout$refus_tables (postes_a_arreter()), évaluée sans tenir compte des autres
# causes d'arrêt du poste. Cas (b) : poste arrêté par le bilan (règles (i) à (iii)) sur une table
# qui décide de sa population ou du rattachement de ses lignes (.TABLES_POPULATION_ENGAGEMENT) :
# toute ligne candidate ; sinon, lignes candidates dont une ligne refusée est lue pour une unité
# possible d'identifiant `ids` (arret_refus_ligne(), seule détection de la condition (2), sur la
# liste de Kleene `exposition`, attribut de .lectures_dossiers() : cas (a), (c) à (f) ; `listees` :
# tables de ses lignes lues par unité). Cas (a), erratum 1.9.6, (iii) : s'y ajoute toute ligne
# candidate dont une ligne refusée est de visibilité entière non déterminée
# (lignes_visibilite_nd_vue() de `donnees`) et non exclue pour engagement, si le poste est arrêté
# par la règle (iii) seule, descendance comprise (arret_bilan_population(), visibilité seule,
# toutes tables) : la ligne refusée n'est pas dans la vue, mais pourrait l'être. Seule
# implémentation, lue par calculer_engagement() (P1, P2) et par la composante cout_moyen.
.exposition_refus_ligne <- function(vue, catalogue, plan, pa_tout, garantie, poste, ids, exposition, listees) {
  cle_poste <- paste(garantie, poste, sep = "/")
  candidates <- which(vapply(pa_tout$candidats, function(x) cle_poste %in% x, NA))
  if (arret_bilan_population(catalogue, vue$bilan, plan$postes, garantie, poste, .TABLES_POPULATION_ENGAGEMENT)) {
    return(candidates)
  }
  expose <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", length(ids), exposition, ids, listees)$lignes
  reste <- setdiff(candidates, expose)
  if (length(reste) && arret_bilan_population(catalogue, vue$bilan, plan$postes, garantie, poste, NULL, TRUE)) {
    rt <- pa_tout$refus_tables
    for (i in reste) {
      t <- rt$table[i]
      cachee <- lignes_refus_ligne_vue(vue, t, rt$colonne[i], rt$motif[i]) & lignes_visibilite_nd_vue(vue, t) &
        !vue$exclu$engagement[[t]]
      if (any(cachee)) expose <- c(expose, i)
    }
    expose <- sort(expose)
  }
  expose
}

# Point d'appel d'un poste de la famille « engagement » par l'orchestration (spécification de
# B2, § 5.1, § 5.3 et § 5.4) : `vue` (vue_a_date()), `plan` (validé et canonique), `tables`
# (tables résolues par usage, dont serie_tme pour les indicateurs R132_3_1), `catalogue`
# (catalogue_garanties()), `garantie` ("deces"), `poste` (sinistres_declares_non_regles ou
# capitaux_non_reclames). Rend list(cellules, dossiers, echeanciers, indicateurs) aux formes
# de l'ADR 0010, point 6 (COLONNES_CELLULES, COLONNES_DOSSIERS, COLONNES_ECHEANCIERS,
# COLONNES_INDICATEURS de `tables`). Poste arrêté (postes_a_arreter() sur le bilan de la vue ;
# ligne de portée ligne de refus_tables dont une ligne refusée est lue pour une unité de la
# population, arret_refus_ligne(), #72 : motif du refus, plus petit dossier en cause (tri
# radix) ; motifs nés de la famille :
# affiliation_non_determinee, parametre_non_determine, assiette_non_determinee,
# famille_non_determinee ; en dernier, après les refus de lecture R1 à R3, montant_non_fini :
# somme non finie des dossiers, sans identifiant, #190) : cellule `arrete`, montant et nombre de
# dossiers NA, aucun dossier ni échéancier ; le dossier en cause retenu est l'attribut
# `identifiant_arret` de la cellule. Toute
# cellule rendue, arrêtée ou non, porte l'attribut `refus_ligne` (s'il n'est pas vide) : lignes de
# portée ligne de refus_tables auxquelles le poste est exposé (condition (2) de postes_arretes,
# évaluée sans tenir compte des autres causes d'arrêt ; spécification `donnees` v1.9, § 9.2,
# erratum 1.9.4, (iii), #175).
# Population (§ 5.3, § 5.4) : dossiers de etats_a_date(vue, "deces", "engagement") non exclus pour la
# famille engagement, de garantie souscrite hors de garanties_couverture_exclue(vue,
# "engagement") (erratum v1.0.13) ; P2 = ceux qui remplissent le critère du plan (réunion), P1 =
# les autres, partition faite avant le filtre des dossiers clos ; un dossier clos n'est pas
# calculé, sauf si une ligne d'evenements du dossier (lecture par id_dossier seule : un événement
# d'un autre dossier du sinistre ne décide pas, erratum v1.0.19, réserve R7) porte une hypothèse
# de la vue (S2 ; visible de type cloture_dossier ou reouverture_dossier, ou invisible) : unité
# restituée à 0, jugement_expert, deux lignes d'échéancier de flux 0 (§ 5.8, errata v1.0.17 et v1.0.18, E18-1) ; un dossier de solde au
# plus nul n'entre pas dans `dossiers`, sauf sous D03c (S1) ou si une ligne de prestations du
# dossier porte S2 (unité à montant nul, § 5.8, E16-5 : montant 0). Indicateurs : une
# ligne R132_3_1 par année de taux_par_annee employée ; la ligne methode_revalorisation_mixte
# (émise par l'appel de P1) ; une ligne depot_cdc_echu par dossier de P2 dont l'horizon de
# dépôt est échu à l'arrêté sous capital_revalorise_reglement (F = 1, aucune correction).
calculer_engagement <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!identical(garantie, "deces") || !(poste %in% .POSTES_ENGAGEMENT)) {
    stop("erreur interne de provie : calculer_engagement() ne calcule que P1 et P2 de la garantie deces", call. = FALSE)
  }
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  declaration <- plan$postes[[garantie]][[poste]]
  methode <- declaration$methode
  parametres <- declaration$parametres
  statut_methode <- statut_methode_catalogue(catalogue, garantie, poste, "", methode)
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  frais <- plan$frais[[garantie]][[poste]][[.REFERENTIEL_B2]]$taux_chargement_psap
  indicateurs <- if (poste == "sinistres_declares_non_regles") .indicateur_mixte(plan, garantie) else .indicateurs_vides()
  # `refus_ligne` (attribut de toute cellule rendue, arrêtée ou non, s'il n'est pas vide) : lignes
  # de portée ligne de refus_tables auxquelles le poste est exposé (`expose`, évalué avant tout
  # retour, plus bas), lu par calculer_provisions() pour postes_arretes (#72, #175)
  arreter <- function(motif, identifiant) {
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_,
                    methode, statut_methode, NA_character_, motif)
    attr(cel, "identifiant_arret") <- identifiant
    if (length(expose)) attr(cel, "refus_ligne") <- expose
    list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = indicateurs)
  }
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  pa <- pa_tout$postes
  # population et lignes lues par unité, construites avant tout retour (les arrêts du poste se
  # lisent ensuite dans l'ordre ci-dessous)
  a <- vue$bilan$vue$date_arrete
  etats <- etats_a_date(vue, garantie, "engagement")
  # ligne de dossiers de l'état : un identifiant de dossier manquant ou vide ne s'apparie à rien
  # (apparier_cles(), #154, règle (iii)). Un tel état n'est atteint que si le poste est arrêté
  # par le bilan (refus de la table dossiers, M239) : la population et les lignes lues se
  # construisent ici sur les seuls états appariés, et l'état non apparié est une erreur interne
  # après les retours du bilan et des garanties invisibles, jamais un retrait silencieux de la
  # population (décision du mainteneur du 16 novembre 2026)
  i_dos <- apparier_cles(etats$id_dossier, valeurs_vue(vue, "dossiers", "id_dossier"))
  non_apparie <- anyNA(i_dos)
  etats <- etats[!is.na(i_dos), , drop = FALSE]
  i_dos <- i_dos[!is.na(i_dos)]
  exclu <- vue$exclu$engagement
  # code de garantie refusé (spécification de B2, § 5.8, erratum v1.0.23, A3, #174 ; lecture de
  # Kleene) : dossier retenu, de garantie souscrite d'une ligne rendue par garanties_code_refuse()
  # (seule sélection, partagée avec P3), qui n'est pas une ligne de etats_a_date() (contrat
  # inchangé) : unité possible de P1 ou de P2, d'état non déterminé (ligne de même forme, valeurs
  # NA hors des clés), soumise aux mêmes filtres d'exclusion, de couverture et de partition que
  # les autres ; elle lit la ligne refusée de sa garantie souscrite et arrête le poste plus bas
  # (arret_refus_ligne()). Un identifiant de dossier manquant ou vide suit la règle ci-dessus
  dos_id <- valeurs_vue(vue, "dossiers", "id_dossier")
  dos_gs <- valeurs_vue(vue, "dossiers", "id_garantie_souscrite")
  k_cr <- which(vue$retenu$dossiers & !is.na(apparier_cles(dos_gs, valeurs_vue(vue, "garanties_souscrites",
                                                                                "id_garantie_souscrite")[garanties_code_refuse(vue, "engagement")])))
  k_cr <- k_cr[is.na(apparier_cles(dos_id[k_cr], etats$id_dossier))]
  non_apparie <- non_apparie || !all(cle_renseignee(dos_id[k_cr]))
  k_cr <- k_cr[cle_renseignee(dos_id[k_cr])]
  code_refuse <- etats[rep(NA_integer_, length(k_cr)), , drop = FALSE]
  code_refuse$id_dossier <- dos_id[k_cr]
  code_refuse$id_sinistre <- valeurs_vue(vue, "dossiers", "id_sinistre")[k_cr]
  etats <- rbind(etats, code_refuse)
  rownames(etats) <- NULL
  i_dos <- c(i_dos, k_cr)
  # couverture exclue (erratum v1.0.13) : dossier d'une garantie souscrite, ou d'un contrat, exclu
  # pour engagement hors de la population (garanties_couverture_exclue(), seule implémentation ;
  # identifiants rendus jamais NA ni "", appariement par apparier_cles(), #154)
  couverture_exclue <- !is.na(apparier_cles(dos_gs[i_dos], garanties_couverture_exclue(vue, "engagement")))
  # population avant le filtre des dossiers clos (§ 5.8, erratum v1.0.17 : un dossier clos sous
  # une hypothèse de la vue est une unité restituée à 0, au poste de la partition du § 5.4)
  garde <- !exclu$dossiers[i_dos] & !couverture_exclue
  etats <- etats[garde, , drop = FALSE]
  ids_code_refuse <- dos_id[k_cr]
  # partition P1 / P2 selon le critère de P2 (réunion des critères déclarés) ; une valeur
  # refusée de portée ligne (lignes_refus_ligne_vue(), #72) y est inconnue (Kleene)
  refusee <- function(t, c1) lignes_refus_ligne_vue(vue, t, c1)
  p2 <- plan$postes[[garantie]]$capitaux_non_reclames$parametres
  non_reclame <- rep(FALSE, nrow(etats))
  if ("beneficiaire_non_identifie" %in% p2$critere) {
    b <- which(vue$retenu$beneficiaires & !exclu$beneficiaires)
    b_dos <- valeurs_vue(vue, "beneficiaires", "id_dossier")[b]
    q_inc <- refusee("beneficiaires", "qualite")[b]
    ni <- b_dos[!q_inc & valeurs_vue(vue, "beneficiaires", "qualite")[b] %in% "non_identifie"]
    crit <- !is.na(apparier_cles(etats$id_dossier, ni))
    crit[!crit & !is.na(apparier_cles(etats$id_dossier, b_dos[q_inc]))] <- NA
    non_reclame <- non_reclame | crit
  }
  if ("sans_evenement" %in% p2$critere) {
    seuil <- ajouter_mois(a, -as.integer(p2$mois_sans_evenement))
    e <- which(vue$retenu$evenements & !exclu$evenements)
    effet_inc <- dates_inconnues_vue(vue, "evenements", "date_effet")[e] | refusee("evenements", "date_effet")[e]
    recent <- as.numeric(valeurs_vue(vue, "evenements", "date_effet")[e]) > seuil
    actifs <- valeurs_vue(vue, "evenements", "id_dossier")[e][recent %in% TRUE & !effet_inc]
    # événement de date tenue pour inconnue par D02a sous H (R12, R13 sans valeur substituée) ou
    # refusée de portée ligne : peut être récent ; le critère est inconnu pour un dossier sans
    # événement récent connu
    inconnus <- valeurs_vue(vue, "evenements", "id_dossier")[e][effet_inc]
    i_ouv <- apparier_cles(etats$id_dossier, valeurs_vue(vue, "dossiers", "id_dossier"))
    ouverture <- as.numeric(valeurs_vue(vue, "dossiers", "date_ouverture"))[i_ouv]
    ancien <- (ouverture <= seuil) %in% TRUE
    ancien[refusee("dossiers", "date_ouverture")[i_ouv]] <- NA
    sans_ev <- is.na(apparier_cles(etats$id_dossier, actifs)) & ancien
    sans_ev[sans_ev %in% TRUE & !is.na(apparier_cles(etats$id_dossier, inconnus))] <- NA
    non_reclame <- non_reclame | sans_ev
  }
  # unités du poste : population avant le filtre des dossiers clos, dont celles de partition non
  # déterminée (Kleene : elles sont unités possibles de P1 et de P2). Lignes lues par unité
  # (§ 5.8 ; .lectures_dossiers(), seule construction de la famille, une fois) : lues par
  # l'arrêt par unité (#72) et par la détection S2 ; affiliations et famille lues pour un dossier
  # ouvert de voie "reconstitution" (.voie_capital(), même choix que .reconstituer_capital())
  cle_poste <- paste(garantie, poste, sep = "/")
  dans_poste <- !((if (poste == "capitaux_non_reclames") non_reclame else !non_reclame) %in% FALSE)
  unites <- etats[dans_poste, , drop = FALSE]
  ouvert <- unites$etat_dossier %in% "ouvert"
  # unités possibles du poste pour postes_arretes (#175 ; spécification `donnees` v1.9, § 9.2,
  # erratum 1.9.4, (iii)) : les unités, puis les dossiers de dossiers_garantie_invisible() (seule
  # implémentation de la garde, cas (c) : unités possibles de P1 et de P2, d'état non déterminé,
  # lignes de même forme), voie du capital lue pour toutes (.voie_capital(), un appel)
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  dos_inv <- etats[rep(NA_integer_, length(invisibles)), , drop = FALSE]
  dos_inv$id_dossier <- invisibles
  dos_inv$id_sinistre <- valeurs_vue(vue, "dossiers", "id_sinistre")[apparier_cles(invisibles, dos_id)]
  possibles <- rbind(unites, dos_inv)
  rownames(possibles) <- NULL
  vc <- .voie_capital(vue, dos_gs[apparier_cles(possibles$id_dossier, dos_id)])
  voie <- rep(NA_character_, nrow(unites))
  voie[ouvert] <- vc$voie[seq_len(nrow(unites))][ouvert]
  # colonnes lues par le poste dans une table (colonnes_lues(), seule dérivation, partagée avec la
  # condition (1) de l'arrêt : même grain, #112) : champ `lues` des lignes lues de S2
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  lectures <- .lectures_dossiers(vue, unites, ouvert & voie %in% "reconstitution", lues,
                                 list(etats = possibles, possible = vc$reconstitution_possible))
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  differees <- c("affiliations", "famille")
  # exposition du poste aux lignes de portée ligne (.exposition_refus_ligne()), évaluée ici, avant
  # tout retour ; seule la préséance des retours ci-dessous décide du motif et de l'identifiant
  expose <- .exposition_refus_ligne(vue, catalogue, plan, pa_tout, garantie, poste, possibles$id_dossier,
                                    attr(lectures, "exposition"), listees)
  # arrêt de poste lu sur le bilan (M239)
  motif_bilan <- pa$motif_arret[pa$garantie == garantie & pa$poste == poste]
  if (length(motif_bilan) == 1L && !is.na(motif_bilan)) return(arreter(motif_bilan, NA_character_))
  # dossier de la population dont la garantie souscrite n'est pas retenue à l'arrêté (exception
  # de la règle 1 : garantie d'effet postérieur à l'arrêté, D10b, ou de contrat d'effet postérieur,
  # D11a, ou de visibilité non déterminée ; dossier non exclu pour engagement, ni à couverture
  # exclue ; spécification `donnees` v1.9, § 9.3 (1) et bloc « Erratum 1.9.2 », (i) et (vii),
  # M509, #83) : le poste lit les colonnes de la garantie, jamais lues sur une version non
  # retenue : arrêt parametre_non_determine, plus petit dossier en cause (tri radix, rendu ainsi
  # par dossiers_garantie_invisible(), seule implémentation)
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  if (non_apparie) {
    stop("erreur interne de provie : calculer_engagement() : dossier de l'\u00e9tat sans identifiant (manquant ou vide), ",
         "aucune ligne de dossiers appari\u00e9e", call. = FALSE)
  }
  # arrêt par les lignes de portée ligne de refus_tables (#72 ; arret_refus_ligne(), condition
  # (2)), avant toute lecture des valeurs des unités, sur les tables hors capital reconstitué
  # (affiliations et famille, évaluées après le calcul du capital)
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", nrow(unites), lectures, unites$id_dossier, listees,
                          setdiff(listees, differees))
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  # une unité ouverte par un code de garantie refusé lit la ligne refusée de sa garantie souscrite
  # (condition (1) : P1 et P2 lisent code_garantie) : elle a arrêté le poste ci-dessus
  if (!all(is.na(apparier_cles(unites$id_dossier, ids_code_refuse)))) {
    stop("erreur interne de provie : calculer_engagement() : dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9",
         call. = FALSE)
  }
  # partition non déterminée (Kleene : un critère connu vrai décide) : P1 et P2 arrêtés
  if (anyNA(non_reclame)) {
    return(arreter("parametre_non_determine", sort(as.character(etats$id_dossier[is.na(non_reclame)]), method = "radix")[1L]))
  }
  etats <- etats[if (poste == "capitaux_non_reclames") non_reclame else !non_reclame, , drop = FALSE]
  # dossiers clos du poste : hors du calcul ; restitués à 0 sous une hypothèse de la vue (S2)
  clos <- etats[etats$etat_dossier %in% "clos", , drop = FALSE]
  etats <- etats[!(etats$etat_dossier %in% "clos"), , drop = FALSE]
  # dates du sinistre tenues pour inconnues par D02a sous H (dates_inconnues_vue(), `donnees` ;
  # spécification `donnees` v1.9, § 9.4, #90) : la survenance (R8, R9) est lue par toute méthode
  # (revalorisation, reconstitution) ; la déclaration (R9, R10), par l'horizon de dépôt d'un
  # décès de 2015 ou après. Arrêt parametre_non_determine, plus petit dossier en cause (tri radix)
  i_s <- apparier_cles(etats$id_sinistre, valeurs_vue(vue, "sinistres", "id_sinistre"))
  date_inconnue <- dates_inconnues_vue(vue, "sinistres", "date_survenance")[i_s] %in% TRUE |
    (.HORIZONS[[methode]] == "depot" & dates_inconnues_vue(vue, "sinistres", "date_declaration")[i_s] %in% TRUE &
       (as.numeric(etats$date_entree_etat) >= as.numeric(.DEBUT_DEPOT_LEGAL)) %in% TRUE)
  if (any(date_inconnue)) {
    return(arreter("parametre_non_determine", sort(as.character(etats$id_dossier[date_inconnue]), method = "radix")[1L]))
  }
  # couverture de taux_par_annee : chaque année de la survenance la plus ancienne à l'arrêté
  rv <- .revalorisation_plan(plan)
  if (nrow(etats) > 0L) {
    annee_a <- as.POSIXlt(a)$year + 1900L
    debut <- as.POSIXlt(etats$date_entree_etat)$year + 1900L
    for (y in seq.int(min(debut), annee_a)) {
      if (!(as.character(y) %in% names(rv$taux_par_annee))) {
        premier <- sort(as.character(etats$id_dossier[debut <= y]), method = "radix")[1L]
        refuser(paste0("plan : revalorisation$capital_deces$taux_par_annee ne couvre pas l'ann\u00e9e ", y,
                       " (plus petit dossier : ", premier, ")"), "plan_incomplet", module = "engagement",
                attendu = paste0("revalorisation$capital_deces$taux_par_annee$", y), identifiants = premier)
      }
    }
  }
  prestations <- which(vue$retenu$prestations & !exclu$prestations)
  calc <- capital_deces_dossier(vue, plan, etats, methode, parametres, prestations, poste)
  # arrêt par une ligne refusée de portée ligne lue pour un capital reconstitué (affiliations, et
  # famille si le dossier est instruit, § 5.8 ; #72), avant les arrêts nés du calcul. Mêmes
  # unités et même liste que l'arrêt ci-dessus : la partition est déterminée, les unités sont
  # les dossiers du poste ; un dossier clos n'est pas ouvert, il ne lit ni affiliations ni famille
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", nrow(unites),
                          Filter(function(l) l$table %in% differees, lectures),
                          unites$id_dossier, listees, differees)
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  # plus petit dossier arrêté (tri radix), avec son propre motif : l'identifiant et le motif publiés
  # ne dépendent pas de l'ordre des lignes (§ 6.2, « Identifiant publié », #176, m37)
  arret <- which(!is.na(calc$arret))
  if (length(arret)) {
    j <- arret[order(as.character(calc$id_dossier[arret]), method = "radix")[1L]]
    return(arreter(calc$arret[j], calc$id_dossier[j]))
  }
  # refus de lecture R2 puis R1 de D03c (§ 5.9 et § 6.2, erratum v1.0.21, #108), levés ici, une
  # fois tous les arrêts du poste écartés (arrêts de portée ligne, appel différé compris, et
  # arrêts nés du calcul), avant R3
  .refuser_lecture_d03c(calc, poste)
  # débordement d'un dossier lu sous D03c (refus de lecture R3, #113, option (a), § 5.9 et
  # § 6.2) : capital reconstitué, solde revalorisé ou montant non fini, levé ici, une fois tous
  # les arrêts du poste écartés ; avant valeur_actuelle_probable(), où un flux NaN (frais nuls
  # x montant infini) est une erreur brute (m32)
  .refuser_debordement_d03c(calc$id_dossier, calc$d03c, calc$capital, calc$solde, calc$montant, poste = poste)
  # invariant (spécification de B2, § 4.3) : aucun dossier valorisé à instruction inconnue par sa
  # partie de ligne ; une instruction tenue pour inconnue par D02a sous H (R10) n'est lue que pour
  # un capital reconstitué, arrêté plus haut (.reconstituer_capital())
  nd_instr <- is.na(etats$instruit) & !(dates_inconnues_vue(vue, "sinistres", "date_instruction")[i_s] %in% TRUE)
  if (any(nd_instr)) {
    stop("erreur interne de provie : dossier valoris\u00e9 \u00e0 instruction inconnue (", etats$id_dossier[nd_instr][1L],
         ")", call. = FALSE)
  }
  # codes des sources S1 (D03c) et S2 (hypothèses de la vue, hypotheses_vue_unites()) du
  # dossier, réunis (§ 5.8, #87) : statut et hypotheses_defaut de toute unité restituée. Liste
  # lue : celle de l'arrêt (`lectures`, unités `unites`) ; codes rendus dans l'ordre des
  # dossiers calculés puis des dossiers clos (`ordre`, rang de chacun dans `unites`)
  ordre <- apparier_cles(c(etats$id_dossier, clos$id_dossier), unites$id_dossier)
  if (anyNA(ordre) || length(ordre) != nrow(unites)) {
    stop("erreur interne de provie : calculer_engagement() : dossiers du poste hors des unit\u00e9s des lignes lues",
         call. = FALSE)
  }
  s2_de <- function(tables) {
    hypotheses_vue_unites(vue, .REFERENTIEL_B2, poste, "engagement", nrow(unites),
                          Filter(function(l) l$table %in% tables, lectures))[ordre]
  }
  s2 <- s2_de(unique(vapply(lectures, `[[`, "", "table")))
  codes <- joindre_codes(c("", "D03c")[1L + calc$d03c], s2[seq_len(nrow(etats))])
  # unité sortie du calcul restituée à 0 seulement si une ligne qui décide du filtre de sortie
  # porte S2 (errata v1.0.18 et v1.0.19, constat M1, réserves R1, R3, R7 ; décision E18-1) :
  # dossier clos, une ligne d'evenements du dossier visible de type cloture_dossier ou
  # reouverture_dossier, ou invisible quel que soit son type ; solde au plus nul, une ligne de
  # prestations du dossier (ou le salaire déclaré sous D03c, S1, E16-5)
  i_clos <- nrow(etats) + seq_len(nrow(clos))
  ev_decide <- !vue$retenu$evenements |
    valeurs_vue(vue, "evenements", "type_evenement") %in% c("cloture_dossier", "reouverture_dossier")
  # lecture par id_dossier seule : un événement d'un autre dossier du sinistre ne décide pas de
  # la clôture (erratum v1.0.19, réserve R7) ; la lecture par id_sinistre reste celle du statut
  lect_ev <- lapply(Filter(function(l) l$table == "evenements" && identical(l$colonnes, "id_dossier"), lectures),
                    function(l) { l$admises <- ev_decide; l })
  garde_clos <- nzchar(hypotheses_vue_unites(vue, .REFERENTIEL_B2, poste, "engagement", nrow(unites), lect_ev)[ordre][i_clos])
  codes_clos <- s2[i_clos][garde_clos]
  clos <- clos[garde_clos, , drop = FALSE]
  sous_h <- nzchar(codes)
  sortie_h <- calc$d03c | nzchar(s2_de("prestations")[seq_len(nrow(etats))])
  valorise <- which(calc$solde > 0 | (sortie_h & !is.na(calc$solde)))
  nc <- nrow(clos)
  et <- etats[valorise, , drop = FALSE]
  cc <- calc[valorise, , drop = FALSE]
  cc$montant <- pmax(cc$montant, 0)
  nv <- length(valorise)
  # dossier clos restitué : les deux lignes de capital_dossier, de flux 0, probabilité 1, au
  # lendemain de l'arrêté (§ 5.3 ; erratum v1.0.18, réserve R2)
  ech <- data.frame(cle = rep(c(cc$id_dossier, clos$id_dossier), each = 2L),
                    date = structure(c(rep(as.numeric(cc$date_flux), each = 2L), rep(as.numeric(a) + 1, 2L * nc)),
                                     class = "Date"),
                    etat = rep(c(et$etat, clos$etat), each = 2L),
                    type_flux = rep(c("capital_unique", "frais"), nv + nc),
                    flux = c(as.vector(rbind(cc$montant, frais * cc$montant)), rep(0, 2L * nc)),
                    probabilite = c(rep(cc$issue, each = 2L), rep(1, 2L * nc)), stringsAsFactors = FALSE)
  vap <- valeur_actuelle_probable(ech, list(type = "aucune"), plan$conventions)
  montant <- vap$valeurs$valeur_actuelle[apparier_cles(cc$id_dossier, vap$valeurs$cle)]
  # montant restitué du dossier (frais compris) non fini sous D03c : même refus R3
  .refuser_debordement_d03c(cc$id_dossier, cc$d03c, montant, poste = poste)
  # total du poste par la somme commune (#190) : somme non finie (débordement de la somme de
  # dossiers finis, D03c compris, ou dossier déjà non fini hors D03c) : poste arrêté sous
  # `montant_non_fini`, sans identifiant, évalué en dernier, après R1 à R3 (spécification de B2,
  # § 6.2, erratum v1.0.26 ; M844, M847, M848)
  somme <- somme_montants(if (nv) montant else numeric(0))
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  reglement <- .HORIZONS[[methode]] != "arrete"
  # jugement_expert : méthode « règlement », structure familiale du plan, facteur d'issue, ou
  # valeur des sources S1 (salaire déclaré sous D03c, § 5.9) et S2 (hypothèse de la vue, #87)
  # du § 5.8 ; codes dans hypotheses_defaut (§ 5.3)
  statut <- ifelse(reglement | cc$structure | cc$issue < 1 | sous_h[valorise], "jugement_expert", "exact")
  dossiers <- data.frame(id_dossier = cc$id_dossier, id_sinistre = et$id_sinistre, garantie = rep(garantie, nv),
                         referentiel = rep(.REFERENTIEL_B2, nv), poste = rep(poste, nv), etat = et$etat,
                         date_entree_etat = et$date_entree_etat, montant = if (nv) montant else numeric(0),
                         methode = rep(methode, nv), statut_resultat = statut,
                         hypotheses_defaut = codes[valorise],
                         stringsAsFactors = FALSE)
  # dossiers clos sous une hypothèse de la vue (S2) : unités restituées à 0, jugement_expert
  # (aucun capital calculé ; § 5.8, errata v1.0.17 et v1.0.18, E17-2, E18-1)
  dossiers <- rbind(dossiers, data.frame(id_dossier = clos$id_dossier, id_sinistre = clos$id_sinistre,
                                         garantie = rep(garantie, nc), referentiel = rep(.REFERENTIEL_B2, nc),
                                         poste = rep(poste, nc), etat = clos$etat,
                                         date_entree_etat = clos$date_entree_etat,
                                         montant = rep(0, nc), methode = rep(methode, nc),
                                         statut_resultat = rep("jugement_expert", nc), hypotheses_defaut = codes_clos,
                                         stringsAsFactors = FALSE))
  dossiers <- dossiers[order(dossiers$id_dossier, method = "radix"), COLONNES_DOSSIERS, drop = FALSE]
  rownames(dossiers) <- NULL
  e <- vap$echeancier
  echeanciers <- data.frame(cle = e$cle, referentiel = rep(.REFERENTIEL_B2, nrow(e)), poste = rep(poste, nrow(e)),
                            date = e$date, etat = e$etat, type_flux = e$type_flux, flux = e$flux,
                            probabilite = e$probabilite, actualisation = e$actualisation,
                            valeur_actuelle = e$valeur_actuelle, stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
  # indicateurs R132_3_1 : années de taux_par_annee employées par les facteurs du poste
  annees <- .annees_employees(etats, calc, prestations, vue, a, rv$taux_par_annee)
  if (length(annees)) {
    st <- plan$tables$serie_tme
    indicateurs <- rbind(indicateurs,
                         indicateur_r132_3_1(tables$serie_tme, annees, st$decalage_publication_mois,
                                             unname(rv$taux_par_annee[as.character(annees)]), poste, garantie,
                                             valeurs_vue(vue, "extraction", "type_organisme")))
  }
  echus <- calc$id_dossier[calc$horizon_echu & calc$solde > 0]
  if (length(echus)) {
    indicateurs <- rbind(indicateurs, data.frame(regle = "depot_cdc_echu", poste = poste, garantie = garantie,
                                                 valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = TRUE,
                                                 detail = paste0("id_dossier=", echus, ";facteur_horizon=1"),
                                                 stringsAsFactors = FALSE))
  }
  rownames(indicateurs) <- NULL
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nv + nc, methode,
                  statut_methode, statut_le_plus_faible(c(statut, rep("jugement_expert", nc))), NA_character_)
  if (length(expose)) attr(cel, "refus_ligne") <- expose
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs)
}

# Section revalorisation$capital_deces du plan, `taux_par_annee` lu en double nommé par année :
# le plan canonique (canoniser_plan(), fiche de calcul, rejeu) le porte en liste nommée de
# doubles triée par année (ecrire_liste() n'écrit pas un vecteur portant des noms), un plan
# seulement validé en double nommé ; les deux formes donnent le même vecteur (#67).
.revalorisation_plan <- function(plan) {
  rv <- plan$revalorisation$capital_deces
  t <- rv$taux_par_annee
  if (is.list(t)) {
    rv$taux_par_annee <- stats::setNames(vapply(t, function(x) x, 0, USE.NAMES = FALSE), names(t))
  }
  rv
}

# Années de taux_par_annee employées par les facteurs de revalorisation du poste : années
# civiles qui coupent (survenance, A], (règlement, A] des prestations capital des dossiers et
# (A, horizon] des méthodes « règlement », restreintes aux années déclarées ; triées.
.annees_employees <- function(etats, calc, prestations, vue, a, taux_par_annee) {
  if (nrow(etats) == 0L) return(integer(0))
  debuts <- c(as.numeric(etats$date_entree_etat))
  fins <- rep(as.numeric(a), nrow(etats))
  k <- prestations[valeurs_vue(vue, "prestations", "type_prestation")[prestations] %in% "capital" &
                     !is.na(apparier_cles(valeurs_vue(vue, "prestations", "id_dossier")[prestations], etats$id_dossier))]
  if (length(k)) {
    debuts <- c(debuts, as.numeric(valeurs_vue(vue, "prestations", "date_reglement")[k]))
    fins <- c(fins, rep(as.numeric(a), length(k)))
  }
  h <- as.numeric(calc$horizon)
  apres <- !is.na(calc$montant) & h > as.numeric(a)
  debuts <- c(debuts, rep(as.numeric(a), sum(apres)))
  fins <- c(fins, h[apres])
  # une année n'est employée que si l'intervalle y a au moins un jour (fin de journée)
  p <- .parts_annuelles(structure(debuts, class = "Date"), structure(fins, class = "Date"), "exact_exact")
  ans <- intersect(sort(unique(p$annee)), as.integer(names(taux_par_annee)))
  as.integer(ans)
}

# --- Composante `cout_moyen` du poste `tardifs` ----------------------------------------

# Motifs de clôture comptés par la part sans suite observée (§ C.12).
.MOTIFS_SANS_SUITE <- c("sans_suite", "refus")

# Sortie `unites` vide de la composante cout_moyen (spécification de B3b, § C.12) : colonnes
# typées, dans l'ordre de la sortie (clés, coût d'un tardif et son détail, diagnostics de la
# fenêtre) ; rendue telle quelle par une composante arrêtée.
.unites_cout_moyen_vides <- function() {
  data.frame(segment = character(0), survenance = character(0), valeur = numeric(0), capital_moyen = numeric(0),
             facteur_revalorisation = numeric(0), facteur_issue = numeric(0), facteur_frais = numeric(0),
             date_deces_conventionnelle = structure(numeric(0), class = "Date"), dossiers_fenetre = integer(0),
             variance_processus = numeric(0), variance_estimation = numeric(0), motif_variance = character(0),
             statut_resultat = character(0), hypotheses_defaut = character(0), capitaux_reconstitues_fenetre = integer(0),
             part_sans_suite_observee = numeric(0), cv_capitaux_fenetre = numeric(0), capital_max_fenetre = numeric(0),
             exclus_engagement_fenetre = integer(0), dossiers_iad_fenetre = integer(0), stringsAsFactors = FALSE)
}

# Point d'appel de composante de la famille « engagement » (ADR 0013, points 2 à 4 et 24 ;
# spécification de B3b, § C.1 ; #258) : `vue` (vue_a_date()), `plan` (canonique), `tables`
# (tables résolues par usage, dont serie_tme pour les indicateurs R132_3_1), `catalogue`
# (catalogue_garanties()), `garantie`, `poste`, `composante` (nom de la composante : seule sa
# déclaration plan$postes[[garantie]][[poste]][[composante]] est lue), `unites` (data.frame, une
# ligne par unité de la maille, lignes vides comprises : segment, survenance, debut, fin (Date),
# a_valoriser) et `population` (segment, survenance, id_dossier, id_sinistre), passées par
# l'orchestration. Choix de la méthode par un switch à branches explicites : cout_moyen_capital
# (horizon `arrete`) et cout_moyen_capital_reglement (horizon `reglement`), une seule
# implémentation (.cout_moyen_capital()) ; toute autre méthode est une erreur interne. Rend
# list(unites, arret, refus_ligne, indicateurs) (ADR 0013, point 3). Sans point : seul point
# d'appel de composante de la famille, appelé par l'orchestration (rang 4b, #259) ; non exportée.
composante_engagement <- function(vue, plan, tables, catalogue, garantie, poste, composante, unites, population) {
  if (!inherits(vue, "vue_provie")) stop("composante_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  declaration <- plan$postes[[garantie]][[poste]][[composante]]
  methode <- declaration[["methode"]]
  if (!(is.character(methode) && length(methode) == 1L && !is.na(methode))) {
    stop("erreur interne de provie : composante_engagement() : composante ", garantie, "/", poste, "/", composante,
         " sans m\u00e9thode d\u00e9clar\u00e9e", call. = FALSE)
  }
  switch(methode,
    cout_moyen_capital = .cout_moyen_capital(vue, plan, tables, catalogue, garantie, poste, declaration[["parametres"]],
                                             unites, population, "arrete"),
    cout_moyen_capital_reglement = .cout_moyen_capital(vue, plan, tables, catalogue, garantie, poste,
                                                       declaration[["parametres"]], unites, population, "reglement"),
    stop("erreur interne de provie : composante_engagement() : m\u00e9thode ", methode, " sans branche de calcul",
         call. = FALSE))
}

# Coût d'un tardif par unité (segment de la maille, période de survenance) du capital décès
# (spécification de B3b, § C.2 à § C.12 ; M903, M947, M956 à M966), horizon de revalorisation
# `horizon` (`arrete` ou `reglement`). Fenêtre W_s : les survenances_cout unités du segment de
# plus grand début (moins d'unités : arrêt fenetre_cout_incomplete, identifiant le segment) ;
# dossiers de la fenêtre : lignes de `population` de clé dans W_s ; un dossier exclu pour
# engagement (vue$exclu$engagement$dossiers, ou garantie souscrite de
# garanties_couverture_exclue()) sort du capital moyen, décompté et restitué par une ligne
# d'indicateur dossier_fenetre_exclu ; aucun dossier retenu : arrêt cout_moyen_non_determine.
# Capital d'un dossier : .capital_dossiers(), dossiers `ouvert` et `clos` sans montant en vigueur
# reconstitués, poste du calcul `poste`. Date de décès conventionnelle t_u = min((debut - 1) +
# floor(L / 2), A), L = fin - debut + 1 jours ; X_d = C_d (1 + e)^duree_annees(survenance_d,
# t_u) ; c_bar = somme_montants(X) / n_f ; s2 = somme triée des (X - c_bar)^2 / (n_f - 1) ; F_u =
# facteur_revalorisation(t_u, A), multiplié par facteur_revalorisation(A, A +
# delai_reglement_jours) sous `reglement` (ordre de P1) ; valeur = c_bar x F x (1 - tau) x
# (1 + g), de gauche à droite ; parts de variance du § C.9 (NA, motif
# variance_capitaux_non_definie, si n_f < 2 ; NA, motif montant_non_fini, sans arrêt, si une part
# n'est pas finie ; cv non fini posé à NA, M992) ; statut jugement_expert (méthode « règlement »,
# structure familiale du plan, source S1 ou S2 d'un dossier retenu, tau > 0, e non nul) ou
# approximation_numerique. Arrêts dans l'ordre du § C.11 ; le résultat ne dépend pas de l'ordre
# des lignes de `unites` et de `population`.
.cout_moyen_capital <- function(vue, plan, tables, catalogue, garantie, poste, parametres, unites, population, horizon) {
  interne <- function(...) stop(paste0("erreur interne de provie : composante cout_moyen : ", ...), call. = FALSE)
  if (!identical(garantie, "deces")) interne("garantie ", garantie, " hors du capital d\u00e9c\u00e8s")
  # entrées exigées (§ C.2), sans valeur par défaut ; au rang 3, une entrée absente est une erreur
  # interne (refus plan_incomplet de valider_plan() au rang 4b, #259)
  exiges <- c("taux_sans_suite", "structure_familiale", "age_limite_enfant_majoration", "liens_conjoint_majoration",
              "survenances_cout", "date_deces", "taux_evolution_capitaux",
              if (horizon == "reglement") "delai_reglement_jours")
  absents <- exiges[vapply(exiges, function(x) is.null(parametres[[x]]), NA)]
  if (length(absents)) interne("param\u00e8tre(s) absent(s) : ", paste(absents, collapse = ", "))
  g <- plan$frais[[garantie]][[poste]][[.REFERENTIEL_B2]][["taux_chargement_psap"]]
  if (is.null(g)) interne("frais$", garantie, "$", poste, "$", .REFERENTIEL_B2, "$taux_chargement_psap absent")
  rv <- .revalorisation_plan(plan)
  if (is.null(rv$taux_par_annee) || is.null(rv$prorata) || (horizon == "reglement" && is.null(rv$taux_futur))) {
    interne("revalorisation$capital_deces incompl\u00e8te")
  }
  conventions <- plan$conventions
  tau <- parametres$taux_sans_suite
  e <- parametres$taux_evolution_capitaux
  k_fen <- parametres$survenances_cout
  a <- vue$bilan$vue$date_arrete
  # préconditions sur les unités et la population (§ C.1)
  if (!is.data.frame(unites) || !all(c("segment", "survenance", "debut", "fin", "a_valoriser") %in% names(unites)) ||
      !is.character(unites$segment) || anyNA(unites$segment) || !is.character(unites$survenance) ||
      anyNA(unites$survenance) || !identical(class(unites$debut), "Date") || anyNA(unites$debut) ||
      !identical(class(unites$fin), "Date") || anyNA(unites$fin) || !is.logical(unites$a_valoriser) ||
      anyNA(unites$a_valoriser)) {
    interne("`unites` hors de la forme du \u00a7 C.1")
  }
  if (!is.data.frame(population) || !all(c("segment", "survenance", "id_dossier", "id_sinistre") %in% names(population)) ||
      !is.character(population$segment) || !is.character(population$survenance) ||
      !all(cle_renseignee(population$id_dossier))) {
    interne("`population` hors de la forme du \u00a7 C.1")
  }
  cle_u <- paste(unites$segment, unites$survenance, sep = "\r")
  cle_p <- paste(population$segment, population$survenance, sep = "\r")
  if (anyDuplicated(cle_u)) interne("cl\u00e9 (segment, survenance) en double dans `unites`")
  if (any(as.numeric(unites$debut) > as.numeric(unites$fin))) interne("d\u00e9but de p\u00e9riode post\u00e9rieur \u00e0 sa fin")
  if (!any(unites$a_valoriser)) interne("aucune unit\u00e9 \u00e0 valoriser")
  if (anyNA(apparier_cles(cle_p, cle_u))) interne("cl\u00e9 de `population` absente de `unites`")
  if (anyDuplicated(as.character(population$id_dossier))) interne("dossier en double dans `population`")

  # fenêtre W_s de chaque segment à valoriser (§ C.3, point 1) : les K unités de plus grand début
  # (départage par la clé de survenance, tri radix : indépendant de l'ordre des lignes)
  segments <- sort(unique(unites$segment[unites$a_valoriser]), method = "radix")
  fenetres <- lapply(segments, function(s) {
    k <- which(unites$segment == s)
    k <- k[order(-as.numeric(unites$debut[k]), unites$survenance[k], method = "radix")]
    k[seq_len(min(k_fen, length(k)))]
  })
  incomplete <- lengths(fenetres) < k_fen
  # dossiers de la fenêtre (point 2), triés par segment puis dossier (tri radix), et exclusions
  # pour engagement (point 3 ; ADR 0013, points 20 et 24 ; Q2 (a)) : les deux filtres de P1,
  # jamais un retrait silencieux
  pf <- population[!is.na(apparier_cles(cle_p, cle_u[unlist(fenetres)])), , drop = FALSE]
  pf <- pf[order(pf$segment, as.character(pf$id_dossier), method = "radix"), , drop = FALSE]
  rownames(pf) <- NULL
  dos_id <- valeurs_vue(vue, "dossiers", "id_dossier")
  dos_gs <- valeurs_vue(vue, "dossiers", "id_garantie_souscrite")
  i_dos <- apparier_cles(pf$id_dossier, dos_id)
  if (anyNA(i_dos)) interne("dossier de la population hors de la table dossiers de la vue")
  exclu_f <- vue$exclu$engagement$dossiers[i_dos] |
    !is.na(apparier_cles(dos_gs[i_dos], garanties_couverture_exclue(vue, "engagement")))
  exclus <- pf[exclu_f, , drop = FALSE]
  pr <- pf[!exclu_f, , drop = FALSE]
  n_f <- vapply(segments, function(s) sum(pr$segment == s), 0L, USE.NAMES = FALSE)
  # garantie invisible d'un dossier de la fenêtre (§ C.11, point 2 ; garde : `nombre` arrête
  # d'abord la maille par le même service) ; ligne d'état des autres (§ C.3, point 5)
  invisibles <- intersect(dossiers_garantie_invisible(vue, "engagement"), pr$id_dossier)
  etats_tous <- etats_a_date(vue, garantie, "engagement")
  pr <- pr[is.na(apparier_cles(pr$id_dossier, invisibles)), , drop = FALSE]
  rownames(pr) <- NULL
  j <- apparier_cles(pr$id_dossier, etats_tous$id_dossier)
  if (anyNA(j)) interne("dossier retenu de la fen\u00eatre sans ligne d'\u00e9tat (", pr$id_dossier[is.na(j)][1L], ")")
  etats <- etats_tous[j, , drop = FALSE]
  rownames(etats) <- NULL
  n <- nrow(etats)
  # dossiers à capital reconstitué (§ C.4) : `ouvert`, ou `clos` sans montant en vigueur ; lus par
  # .lectures_dossiers() comme un dossier `ouvert` (affiliations, famille et paramètres du capital)
  a_reconstituer <- etats$etat_dossier == "ouvert" | (etats$etat_dossier == "clos" & is.na(etats$montant_en_vigueur))
  lus_comme <- function(x) {
    x$etat_dossier[x$etat_dossier %in% "clos" & is.na(x$montant_en_vigueur)] <- "ouvert"
    x
  }
  # unités possibles (Kleene) : dossiers retenus, puis dossiers de garantie invisible (lignes de
  # même forme, d'état non déterminé), voie du capital lue pour toutes (.voie_capital(), un appel)
  dos_inv <- etats_tous[rep(NA_integer_, length(invisibles)), , drop = FALSE]
  dos_inv$id_dossier <- invisibles
  dos_inv$id_sinistre <- valeurs_vue(vue, "dossiers", "id_sinistre")[apparier_cles(invisibles, dos_id)]
  possibles <- rbind(lus_comme(etats), dos_inv)
  rownames(possibles) <- NULL
  vc <- .voie_capital(vue, dos_gs[apparier_cles(possibles$id_dossier, dos_id)])
  voie <- vc$voie[seq_len(n)]
  # colonnes lues par la composante dans sa famille (seconde dérivation, ADR 0013, point 21) : les
  # lignes de lectures.csv de la composante cout_moyen, jamais celles de la composante nombre
  lues <- function(t) colonnes_lues_famille(catalogue, garantie, poste, "engagement", t, parties_ligne())
  lectures <- .lectures_dossiers(vue, lus_comme(etats), a_reconstituer & voie %in% "reconstitution", lues,
                                 list(etats = possibles, possible = vc$reconstitution_possible))
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  differees <- c("affiliations", "famille")
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  cle_poste <- paste(garantie, poste, sep = "/")
  # exposition aux lignes de portée ligne (élément `refus_ligne`, comme l'attribut de P1, #175),
  # évaluée avant tout retour
  expose <- .exposition_refus_ligne(vue, catalogue, plan, pa_tout, garantie, poste, possibles$id_dossier,
                                    attr(lectures, "exposition"), listees)
  arreter <- function(motif, identifiant) {
    list(unites = .unites_cout_moyen_vides(), arret = list(motif = motif, identifiant = identifiant),
         refus_ligne = expose, indicateurs = .indicateurs_vides())
  }
  # arrêts et refus dans l'ordre du § C.11
  if (any(incomplete)) return(arreter("fenetre_cout_incomplete", segments[incomplete][1L]))
  if (any(n_f == 0L)) return(arreter("cout_moyen_non_determine", segments[n_f == 0L][1L]))
  if (length(invisibles)) return(arreter("parametre_non_determine", sort(invisibles, method = "radix")[1L]))
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", n, lectures, etats$id_dossier, listees,
                          setdiff(listees, differees))
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  i_s <- apparier_cles(etats$id_sinistre, valeurs_vue(vue, "sinistres", "id_sinistre"))
  date_inconnue <- dates_inconnues_vue(vue, "sinistres", "date_survenance")[i_s] %in% TRUE
  if (any(date_inconnue)) {
    return(arreter("parametre_non_determine", sort(as.character(etats$id_dossier[date_inconnue]), method = "radix")[1L]))
  }
  if (anyNA(etats$date_entree_etat)) interne("dossier retenu de la fen\u00eatre sans date de survenance")
  # unités à valoriser, triées par segment puis par début ; date conventionnelle (§ C.6) et
  # facteur de revalorisation (§ C.7 ; refus plan_incomplet levé par facteur_revalorisation())
  uv <- unites[unites$a_valoriser, , drop = FALSE]
  uv <- uv[order(uv$segment, as.numeric(uv$debut), method = "radix"), , drop = FALSE]
  rownames(uv) <- NULL
  nu <- nrow(uv)
  # switch() sur une chaîne seulement (un nombre y choisirait une branche par sa position)
  if (!(is.character(parametres$date_deces) && length(parametres$date_deces) == 1L && !is.na(parametres$date_deces))) {
    interne("date_deces doit \u00eatre une cha\u00eene")
  }
  date_deces <- switch(parametres$date_deces,
    milieu_periode = {
      longueur <- as.numeric(uv$fin) - as.numeric(uv$debut) + 1
      structure(pmin(as.numeric(uv$debut) - 1 + floor(longueur / 2), as.numeric(a)), class = "Date")
    },
    interne("date_deces ", parametres$date_deces, " sans branche de calcul"))
  f <- function(debut, fin) facteur_revalorisation(debut, fin, rv$taux_par_annee, rv$prorata, conventions, a, rv$taux_futur)
  fin_h <- switch(horizon,
    arrete = a,
    reglement = structure(as.numeric(a) + parametres$delai_reglement_jours, class = "Date"),
    interne("horizon ", horizon, " sans branche de calcul"))
  facteur <- f(date_deces, a)
  if (horizon == "reglement") facteur <- facteur * f(a, fin_h)
  # capital (§ C.4), puis refus de portée ligne des lignes lues pour un capital reconstitué, puis
  # arrêts nés du capital (plus petit dossier, tri radix)
  cap <- .capital_dossiers(vue, etats, a_reconstituer, parametres, conventions, poste)
  sans_montant <- !a_reconstituer & is.na(cap$capital)
  if (any(sans_montant)) {
    interne("dossier ", etats$etat_dossier[sans_montant][1L], " sans montant en vigueur (", etats$id_dossier[sans_montant][1L],
            ")")
  }
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", n, Filter(function(l) l$table %in% differees, lectures),
                          etats$id_dossier, listees, differees)
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  arret <- which(!is.na(cap$arret))
  if (length(arret)) {
    k <- arret[order(as.character(etats$id_dossier[arret]), method = "radix")[1L]]
    return(arreter(cap$arret[k], etats$id_dossier[k]))
  }
  # refus de lecture R2, R1 puis R3 de D03c (spécification de B2, § 5.9 et § 6.2)
  .refuser_lecture_d03c(cap, poste)
  .refuser_debordement_d03c(etats$id_dossier, cap$d03c, cap$capital, poste = poste)
  # codes des sources S1 (D03c) et S2 (hypothèses de la vue) de chaque dossier retenu (§ C.10)
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_B2, poste, "engagement", n, lectures)
  codes <- joindre_codes(c("", "D03c")[1L + cap$d03c], s2)
  # coût d'un tardif par unité (§ C.5, § C.8, § C.9) et diagnostics de la fenêtre (§ C.12)
  facteur_issue <- 1 - tau
  facteur_frais <- 1 + g
  res <- lapply(seq_len(nu), function(i) {
    r <- which(pr$segment == uv$segment[i])
    nf <- length(r)
    x <- cap$capital[r] * (1 + e)^duree_annees(etats$date_entree_etat[r], date_deces[i], conventions)
    c_bar <- somme_montants(x)$montant / nf
    s2_u <- if (nf >= 2L) sum(sort((x - c_bar)^2)) / (nf - 1) else NA_real_
    phi <- facteur[i] * facteur_frais
    clos <- r[etats$etat_dossier[r] == "clos"]
    # n_f < 2 : parts de variance posées à NA_real_ (§ C.9), jamais tirées de la propagation de NA
    # (0 x Inf y donnerait NaN sous tau = 0 et un c̄ dont le carré déborde)
    list(capital_moyen = c_bar, valeur = c_bar * facteur[i] * facteur_issue * facteur_frais,
         variance_processus = if (nf >= 2L) phi^2 * ((1 - tau) * s2_u + tau * (1 - tau) * c_bar^2) else NA_real_,
         variance_estimation = if (nf >= 2L) phi^2 * (1 - tau)^2 * s2_u / nf else NA_real_,
         cv = if (nf >= 2L && c_bar != 0) sqrt(s2_u) / c_bar else NA_real_, clos = length(clos),
         dossiers = nf, hypotheses = joindre_codes(paste(codes[r], collapse = ";")),
         structure = any(cap$structure[r]), reconstitues = sum(cap$reconstitue[r]),
         sans_suite = if (length(clos)) sum(etats$motif_cloture[clos] %in% .MOTIFS_SANS_SUITE) / length(clos) else NA_real_,
         capital_max = max(cap$capital[r]), exclus = sum(exclus$segment == uv$segment[i]),
         iad = sum(etats$etat[r] %in% "iad"))
  })
  champ <- function(nom, type) vapply(res, function(x) x[[nom]], type)
  capital_moyen <- champ("capital_moyen", 0)
  valeur <- champ("valeur", 0)
  dossiers <- champ("dossiers", 0L)
  # en dernier, montant_non_fini, sans identifiant (§ C.11, point 8, Q8 (a) ; erratum 1.1.2,
  # M992) : sur c̄, valeur, capital_max_fenetre et part_sans_suite_observee ; NaN n'est jamais
  # admis, NA seulement là où une règle le pose (part sans suite sans dossier clos retenu). Le
  # facteur de revalorisation n'est pas contrôlé à part : valeur = c̄ x facteur x (1 - tau) x
  # (1 + g), un produit IEEE, est non finie dès que le facteur l'est (Inf x 0 = NaN, NA propagé),
  # et la colonne facteur_revalorisation ne sort qu'avec elle
  fini <- function(v, na_admis) all(is.finite(v) | (na_admis & is.na(v) & !is.nan(v)))
  variance_processus <- champ("variance_processus", 0)
  variance_estimation <- champ("variance_estimation", 0)
  cv <- champ("cv", 0)
  capital_max <- champ("capital_max", 0)
  sans_suite <- champ("sans_suite", 0)
  if (!fini(capital_moyen, FALSE) || !fini(valeur, FALSE) || !fini(capital_max, FALSE) ||
      !fini(sans_suite, champ("clos", 0L) == 0L)) {
    return(arreter("montant_non_fini", NA_character_))
  }
  # variances et cv, sans arrêt (M905, M992) : n_f < 2, NA posés plus haut (motif
  # variance_capitaux_non_definie) ; n_f >= 2 et une part non finie (Inf, ou NaN de 0 x Inf : tau
  # = 0 et c̄² non fini, tau = 1 et s² non fini), les deux parts de l'unité à NA_real_, motif
  # montant_non_fini ; cv non fini à NA_real_ (NA déjà posé si n_f < 2 ou c̄ = 0), sans motif
  # propre
  deborde <- dossiers >= 2L & !(is.finite(variance_processus) & is.finite(variance_estimation))
  variance_processus[deborde] <- NA_real_
  variance_estimation[deborde] <- NA_real_
  cv[!is.finite(cv)] <- NA_real_
  motif_variance <- ifelse(dossiers < 2L, "variance_capitaux_non_definie",
                           ifelse(deborde, "montant_non_fini", NA_character_))
  hypotheses <- champ("hypotheses", "")
  jugement <- horizon == "reglement" | champ("structure", NA) | nzchar(hypotheses) | tau > 0 | e != 0
  sortie <- data.frame(segment = uv$segment, survenance = uv$survenance, valeur = valeur, capital_moyen = capital_moyen,
                       facteur_revalorisation = facteur, facteur_issue = rep(facteur_issue, nu),
                       facteur_frais = rep(facteur_frais, nu), date_deces_conventionnelle = date_deces,
                       dossiers_fenetre = dossiers, variance_processus = variance_processus,
                       variance_estimation = variance_estimation,
                       motif_variance = motif_variance,
                       statut_resultat = ifelse(jugement, "jugement_expert", "approximation_numerique"),
                       hypotheses_defaut = hypotheses, capitaux_reconstitues_fenetre = champ("reconstitues", 0L),
                       part_sans_suite_observee = sans_suite, cv_capitaux_fenetre = cv,
                       capital_max_fenetre = capital_max, exclus_engagement_fenetre = champ("exclus", 0L),
                       dossiers_iad_fenetre = champ("iad", 0L), stringsAsFactors = FALSE)
  # indicateurs (§ C.12, Q7 (a)) : une ligne R132_3_1 par année de taux_par_annee employée par les
  # F_u (années qui coupent (t_u, A], et (A, A + délai] sous `reglement`), puis une ligne
  # dossier_fenetre_exclu par dossier exclu pour engagement (segment, puis dossier, tri radix)
  debuts <- c(as.numeric(date_deces), if (horizon == "reglement") as.numeric(a))
  fins <- c(rep(as.numeric(a), nu), if (horizon == "reglement") as.numeric(fin_h))
  p <- .parts_annuelles(structure(debuts, class = "Date"), structure(fins, class = "Date"), "exact_exact")
  annees <- as.integer(intersect(sort(unique(p$annee)), as.integer(names(rv$taux_par_annee))))
  indicateurs <- .indicateurs_vides()
  if (length(annees)) {
    indicateurs <- rbind(indicateurs,
                         indicateur_r132_3_1(tables$serie_tme, annees, plan$tables$serie_tme$decalage_publication_mois,
                                             unname(rv$taux_par_annee[as.character(annees)]), poste, garantie,
                                             valeurs_vue(vue, "extraction", "type_organisme")))
  }
  if (nrow(exclus)) {
    indicateurs <- rbind(indicateurs, data.frame(regle = "dossier_fenetre_exclu", poste = poste, garantie = garantie,
                                                 valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = TRUE,
                                                 detail = paste0("id_dossier=", exclus$id_dossier, ";segment=",
                                                                 exclus$segment),
                                                 stringsAsFactors = FALSE))
  }
  rownames(indicateurs) <- NULL
  list(unites = sortie[names(.unites_cout_moyen_vides())], arret = NA, refus_ligne = expose, indicateurs = indicateurs)
}
