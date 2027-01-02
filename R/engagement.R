# Module `engagement` (ADR 0005, point 5 ; ADR 0010, points 1, 6 et 14 ; spécification de B2,
# docs/specifications/b2-capital-deces-v1.md, § 5.1 à § 5.4) : famille de calcul
# « engagement » du capital décès en comptes sociaux (P1 sinistres déclarés non réglés, P2
# capitaux non réclamés), revalorisation légale (facteur_revalorisation(), seule
# implémentation), valeur actuelle probable d'un échéancier (valeur_actuelle_probable(),
# seule fonction de valeur actuelle probable du package, appelée aussi par
# `risque_en_cours`), survie sur une fraction de pas (survie_effet(), seule implémentation,
# appelée aussi par `risque_en_cours`), noyau vap_rente() de la valeur actuelle probable
# d'une rente (ADR 0014 ; spécification de B4, § B.4) et branche des rentes en service
# (adaptateur, postes rentes_en_service et arrerages_echus ; #281, rang 4b).
# N'appelle que les modules `tables`, `garanties`, `donnees` et `outils` (graphe du point 1),
# et seulement leurs fonctions sans point. Lit la vue à l'arrêté (vue_a_date()), jamais la
# base brute. Ne parle pas (point 12). Code ASCII hors commentaires (M112).
# Convention de ce fichier : une fonction dont le nom commence par un point est un
# auxiliaire du module ; la concordance documentation <-> code ne recense que les autres.

# --- Constantes ------------------------------------------------------------------

# Colonnes des éléments rendus par une famille de calcul (ADR 0010, point 6, annoté par la
# spécification de B2, § 9, point 6 : `cle` et `type_flux` dans l'échéancier ; puis par la
# spécification de B4, § B.25, erratum du § B.12, M1105 : `garantie` du poste après `cle`, #293),
# dans cet ordre ; lues aussi par `risque_en_cours`.
COLONNES_CELLULES <- c("garantie", "referentiel", "poste", "famille", "provision", "segmentation", "segment",
                       "niveau", "montant", "nombre_dossiers", "methode", "statut_methode", "statut_resultat",
                       "statut_calcul", "motif_arret")
COLONNES_DOSSIERS <- c("id_dossier", "id_sinistre", "garantie", "referentiel", "poste", "etat", "date_entree_etat",
                       "montant", "methode", "statut_resultat", "hypotheses_defaut")
COLONNES_ECHEANCIERS <- c("cle", "garantie", "referentiel", "poste", "date", "etat", "type_flux", "flux",
                          "probabilite", "actualisation", "valeur_actuelle")
# Statuts de résultat lus en B2, du plus fort au plus faible (le statut d'une cellule est le
# plus faible de ses dossiers ou contrats, spécification de B2, § 7.7) ; lus par
# statut_le_plus_faible() seule, que `risque_en_cours` et `calculer_provisions` appellent.
STATUTS_RESULTAT_B2 <- c("exact", "approximation_numerique", "jugement_expert")
# Types d'actualisation admis par valeur_actuelle_probable() en B2 (spécification de B2,
# § 5.2 ; la courbe entre en B6 sans changer la signature).
TYPES_ACTUALISATION <- c("aucune", "taux")
TYPES_FLUX_ECHEANCIER <- c("capital_unique", "prime_periodique", "frais", "rente_periodique")
# Valeurs de l'argument `prorata` de facteur_revalorisation() (spécification de B2, § 5.4 ;
# palier_1er_janvier : spécification de B4, § B.4, point 7). Ne pas confondre avec
# PRORATAS_REVALORISATION de `plan` (simple, compose) : valeurs admises au plan pour
# revalorisation$capital_deces$prorata, sous-ensemble de celles-ci ; palier_1er_janvier n'y est
# pas déclarable, vap_rente() le passe d'office.
.PRORATAS_FACTEUR <- c("simple", "compose", "palier_1er_janvier")
# Postes de la famille et méthodes (spécification de B2, § 5.4) : horizon de la revalorisation ;
# méthodes de la composante cout_moyen du poste des tardifs (spécification de B3b, § C.7 ;
# M982, Q-154 (a)), lues par l'indicateur de plan mixte. POSTE_P1 : poste dont le paramètre
# probabilite_reconnaissance_iad s'applique à une IAD en cours (spécification de B5c, § 4.3 ;
# spécification de B6, § 2), lu aussi par `risque_en_cours`.
POSTE_P1 <- "sinistres_declares_non_regles"
.POSTES_ENGAGEMENT <- c(POSTE_P1, "capitaux_non_reclames")
.HORIZONS <- c(capital_dossier = "arrete", capital_revalorise = "arrete", capital_dossier_reglement = "reglement",
               capital_revalorise_reglement = "depot", cout_moyen_capital = "arrete",
               cout_moyen_capital_reglement = "reglement")
# Dépôt à la Caisse des dépôts et consignations dix ans après la connaissance du décès
# (L132-27-2, I, vérifié en 0a) ; décès antérieur au 1er janvier 2015 : sans dépôt légal
# (horizon déclaré, duree_sans_depot_annees).
.ANNEES_DEPOT_CDC <- 10L
.DEBUT_DEPOT_LEGAL <- as.Date("2015-01-01")
.REFERENTIEL_B2 <- "comptes_sociaux"
# Chemin du plan que nomme le refus de facteur_revalorisation() pour le capital décès (P1, P2,
# cout_moyen_capital ; ADR 0014, point 8).
.CHEMIN_TAUX_CAPITAL <- "revalorisation$capital_deces$taux_par_annee"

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
# ("compose"), J_y selon conventions$decompte_jours ; "palier_1er_janvier" (revalorisation
# d'une rente, spécification de B4, § B.4, point 7 ; QB4, M1047) : produit des 1 + r_y sur
# les seuls 1er janvier y de l'intervalle (début, fin], soit les années postérieures à celle
# de `debut`, sans prorata. r_y = taux_par_annee[y] (noms : années sur quatre chiffres ; vide
# admis), ou `taux_futur` pour une année postérieure à la dernière année déclarée et à
# l'année de l'arrêté `arrete` ; `taux_futur` NULL : non déclaré. Une année manquante que
# taux_futur ne couvre pas est un refus plan_incomplet qui nomme l'année et le chemin du plan
# `chemin` (ADR 0014, point 8). Statut : exact sous les taux déclarés. Seule implémentation du
# package (reprise par cout_moyen_capital en B3 et par vap_rente() en B4). Sans point : non
# exportée ; l'argument `arrete`, absent de la signature du § 5.4, porte la règle
# « postérieure à l'arrêté » de taux_futur.
facteur_revalorisation <- function(debut, fin, taux_par_annee, prorata, conventions, arrete, taux_futur, chemin) {
  .controler_dates(debut, "debut", "facteur_revalorisation")
  .controler_dates(fin, "fin", "facteur_revalorisation")
  .controler_dates(arrete, "arrete", "facteur_revalorisation")
  decompte <- .decompte(conventions, "facteur_revalorisation")
  if (!(is.character(prorata) && length(prorata) == 1L && prorata %in% .PRORATAS_FACTEUR)) {
    stop("facteur_revalorisation() : `prorata` doit valoir simple, compose ou palier_1er_janvier", call. = FALSE)
  }
  if (!is.double(taux_par_annee) || (length(taux_par_annee) > 0L && is.null(names(taux_par_annee))) ||
      anyNA(taux_par_annee) || !all(grepl("^[0-9]{4}$", names(taux_par_annee)))) {
    stop("facteur_revalorisation() : `taux_par_annee` doit \u00eatre un double nomm\u00e9 par ann\u00e9e", call. = FALSE)
  }
  if (!(is.character(chemin) && length(chemin) == 1L && !is.na(chemin) && nzchar(chemin))) {
    stop("facteur_revalorisation() : `chemin` doit \u00eatre une cha\u00eene non vide", call. = FALSE)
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
  if (prorata == "palier_1er_janvier") {
    # 1er janvier y dans (début, fin] : années de l'intervalle postérieures à celle du début
    garde <- p$annee > decomposer_date(as.numeric(debut))$annee[p$i]
    p <- lapply(p, function(x) x[garde])
  }
  if (length(p$i) == 0L) return(rep(1, n))
  annees <- as.integer(names(taux_par_annee))
  derniere <- if (length(annees)) max(annees) else -Inf
  annee_arrete <- as.POSIXlt(arrete)$year + 1900L
  r <- unname(taux_par_annee[as.character(p$annee)])
  manque <- is.na(r)
  futur <- manque & p$annee > derniere & p$annee > annee_arrete
  if (!is.null(taux_futur)) r[futur] <- taux_futur
  manque <- is.na(r)
  if (any(manque)) {
    y <- min(p$annee[manque])
    refuser(paste0("plan : ", chemin, " ne couvre pas l'ann\u00e9e ", y,
                   if (y > annee_arrete && y > derniere) " (taux_futur non d\u00e9clar\u00e9)" else ""),
            "plan_incomplet", module = "engagement", attendu = paste0(chemin, "$", y))
  }
  f <- switch(prorata,
    simple = 1 + r * p$jours / p$longueur,
    compose = (1 + r)^(p$jours / p$longueur),
    palier_1er_janvier = 1 + r)
  res <- rep(1, n)
  produits <- vapply(split(f, factor(p$i, levels = seq_len(n))), prod, 0)
  res[] <- unname(produits)
  res
}

# --- Survie sur une fraction de pas --------------------------------------------------

# Survie aux dates `dates` (jours) sur la grille `grille` (jours, croissante, une date
# de plus que `q` ; `dates` au moins grille[1], au plus la dernière date de la grille) :
# produit des (1 - q) des pas complets, puis p(s) de la fraction s du pas en cours (s =
# duree_annees(grille[k], date) / duree_annees(grille[k], grille[k + 1])) sous
# conventions$repartition_annee : `uniforme`, p(s) = 1 - s q ; `force_constante`, p(s) =
# (1 - q)^s (spécification de B2, § 2.6 et § 5.5). `q` : probabilités de sortie des pas 1, 2...
# de la grille. Rend L(t), survie depuis grille[1] ; la survie de t1 à t2 est L(t2) / L(t1).
# Seule implémentation de la règle (ADR 0014, point 17 ; Q-A6 (a), M1023), déplacée de
# `risque_en_cours` avec l'argument `grille` (spécification de B4, § B.4, point 4) : P3 y passe
# les anniversaires d'effet, vap_rente() les veilles D_k - 1 des dates d'atteinte des âges
# (§ B.25, #291) ou celles des anciennetés mensuelles, ajouter_mois(entrée, m M) - 1 (B5a) : la
# grille n'est donc pas toujours annuelle. Sans point : lue par `risque_en_cours` ; non exportée.
survie_effet <- function(grille, dates, q, conventions) {
  ks <- .pas_fraction(grille, dates, q, "survie_effet", conventions)
  k <- ks$k
  s <- ks$s
  qk <- q[k]
  cumul <- c(1, cumprod(1 - q))[k]
  p <- if (conventions$repartition_annee == "uniforme") 1 - s * qk else (1 - qk)^s
  cumul * p
}

# Pas k de la grille qui contient chaque date (dernier pas pour la dernière date) et fraction
# s du pas écoulée, s = duree_annees(grille[k], date) / duree_annees(grille[k], grille[k + 1]) ;
# seul calcul de (k, s), lu par survie_effet() et survie_conditionnelle().
.pas_fraction <- function(grille, dates, q, fonction, conventions) {
  k_max <- length(q)
  if (length(grille) != k_max + 1L) {
    stop("erreur interne de provie : ", fonction, "() : `grille` doit porter une date de plus que `q`", call. = FALSE)
  }
  an <- grille
  k <- findInterval(dates, an, rightmost.closed = TRUE)
  k[k > k_max] <- k_max
  debut <- an[k]
  fin <- an[k + 1L]
  d <- function(x) structure(x, class = "Date")
  s <- duree_annees(d(debut), d(dates), conventions) / duree_annees(d(debut), d(fin), conventions)
  list(k = k, s = s)
}

# Survie aux dates `dates` (jours, au moins `origine`, au plus la dernière date de la grille :
# au-delà, la formule extrapole sans sens) conditionnelle à la présence à la date `origine`
# (jours, une seule, au moins grille[1] et strictement avant la dernière date de la grille :
# à la dernière date, s_o = 1 et `uniforme` avec q = 1 donnerait 0 / 0), sur la grille et sous
# les conventions de survie_effet() (#281 ; résultat exact, prolongement continu de
# L(t) / L(o)). Si L(o) > 0 : survie_effet(dates) /
# survie_effet(origine), sans autre calcul. Si L(o) = 0 (force_constante et q = 1 dans le pas
# k_o de l'origine, origine à l'intérieur du pas ; ou q = 1 dans un pas antérieur), le
# quotient 0 / 0 est remplacé par la forme directe depuis le pas k_o, les pas antérieurs
# ignorés (s_o, s_t : fractions de .pas_fraction()) :
#   uniforme : k_t = k_o : (1 - s_t q_ko) / (1 - s_o q_ko) ; sinon (1 - q_ko) / (1 - s_o q_ko)
#     x produit des (1 - q_j), k_o < j < k_t, x (1 - s_t q_kt) ;
#   force_constante : k_t = k_o : (1 - q_ko)^(s_t - s_o) ; sinon (1 - q_ko)^(1 - s_o) x produit
#     des (1 - q_j), k_o < j < k_t, x (1 - q_kt)^s_t ;
# 0^0 vaut 1 (t = o : survie 1). Sans point : lue par vap_rente() (.arrerages_rente()) et par
# .echeancier_contrat() de risque_en_cours (P3, #288) ; non exportée.
survie_conditionnelle <- function(grille, origine, dates, q, conventions) {
  fin_grille <- grille[length(grille)]
  if (length(origine) != 1L || any(dates < origine) || any(dates > fin_grille) || origine < grille[1L] ||
      origine >= fin_grille) {
    stop("erreur interne de provie : survie_conditionnelle() : une origine, au plus chaque date, ",
         "dates au plus la derni\u00e8re date de la grille, origine dans [premi\u00e8re date, derni\u00e8re date) ",
         "de la grille", call. = FALSE)
  }
  l_o <- survie_effet(grille, origine, q, conventions)
  if (l_o > 0) return(survie_effet(grille, dates, q, conventions) / l_o)
  po <- .pas_fraction(grille, origine, q, "survie_conditionnelle", conventions)
  pt <- .pas_fraction(grille, dates, q, "survie_conditionnelle", conventions)
  ko <- po$k
  so <- po$s
  qo <- q[ko]
  milieu <- vapply(pt$k, function(kt) if (kt > ko + 1L) prod(1 - q[(ko + 1L):(kt - 1L)]) else 1, 0)
  meme <- pt$k == ko
  qt <- q[pt$k]
  st <- pt$s
  if (conventions$repartition_annee == "uniforme") {
    ifelse(meme, (1 - st * qo) / (1 - so * qo), (1 - qo) / (1 - so * qo) * milieu * (1 - st * qt))
  } else {
    ifelse(meme, (1 - qo)^(st - so), (1 - qo)^(1 - so) * milieu * (1 - qt)^st)
  }
}

# Date du capital décès d'un pas ]debut, fin] (jours, vecteurs alignés ; spécification de B2, § 5.5 ;
# spécification de B5c, § 5.3 ; #414) selon `regle` (paiement_capital du plan) : `fin_pas`, sa fin ;
# `milieu_pas`, début + partie entière de la moitié des jours, ou la fin si cette date est le début.
# Seule écriture de la règle, lue par P3 (`risque_en_cours`) et par le maintien de la garantie
# décès. Sans point ; non exportée.
date_capital_pas <- function(debut, fin, regle) {
  switch(regle,
    fin_pas = fin,
    milieu_pas = {
      m <- debut + floor((fin - debut) / 2)
      ifelse(m > debut, m, fin)
    },
    stop("erreur interne de provie : date_capital_pas() : r\u00e8gle ", regle, " sans branche", call. = FALSE))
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

# --- Valeur actuelle probable d'une rente (noyau vap_rente) -------------------------

# Colonnes des tranches de service reçues par vap_rente() (ADR 0014, point 4 ; spécification de
# B4, § B.4), dans cet ordre ; `fin`, `date_entree_etat` et `sexe` admettent NA. `regle_presence`
# (ADR 0014, point 4, amendé par l'annotation du rang 0 de B5 ; spécification de B5, § 5.1) :
# règle de présence, dans .REGLES_PRESENCE.
.COLONNES_TRANCHES <- c("cle", "id_rente", "etat", "debut", "fin", "montant_annuel", "date_effet_montant",
                        "date_naissance", "date_entree_etat", "origine_survie", "periodicite", "terme", "sexe",
                        "regle_presence")
# Colonnes d'une rente constantes sur ses tranches.
.COLONNES_RENTE <- c("cle", "date_naissance", "origine_survie", "periodicite", "terme", "sexe", "regle_presence")
.TERMES_RENTE <- c("a_echoir", "echu")
# Règles de présence (liste fermée, lue par un switch() dans .arrerages_rente()) :
# presence_debut_mois, un mois est dû en entier si la tranche couvre son premier jour (règle de
# B4) ; prorata_presence, l'unité due est le jour (spécification de B5, § 5.1).
.REGLES_PRESENCE <- c("presence_debut_mois", "prorata_presence")
# Jours par an du rapport entre le montant annuel d'une tranche et le montant d'un jour, sous
# prorata_presence (QB5-2 (a) ; spécification de B5, § 5.1) : constante unique, partagée par le
# noyau et l'adaptateur qui convertit le montant journalier de la base en montant annuel.
.JOURS_PAR_AN <- 365
# Motifs d'arrêt d'une rente nés dans le noyau, dans l'ordre de priorité de la spécification de
# B4, § B.10 (après parametre_non_determine et famille_non_determinee, motifs de l'adaptateur).
.ARRETS_VAP_RENTE <- c("hors_domaine", "hors_axes", "horizon_non_borne")
.COLONNES_ECHEANCIER_RENTE <- c("cle", "date", "etat", "type_flux", "flux", "probabilite", "actualisation",
                                "valeur_actuelle", "id_rente", "rang", "echu")

.interne_rente <- function(...) stop("erreur interne de provie : vap_rente() : ", ..., call. = FALSE)

# Premier jour du mois de chaque date (jours).
.premier_du_mois <- function(x) {
  d <- decomposer_date(as.numeric(x))
  composer_date(d$annee, d$mois, 1L)
}

# Table d'une loi pour une rente : la table_provie de la loi, ou celle du sexe de la rente si
# la loi est déclarée par sexe (list(F = , M = ) ; spécification de B4, § B.2, QB6), le sexe
# étant résolu par l'adaptateur (D03b).
.table_loi <- function(loi, sexe) {
  if (inherits(loi$table, "table_provie")) return(loi$table)
  if (is.list(loi$table) && setequal(names(loi$table), c("F", "M")) && length(loi$table) == 2L &&
      all(vapply(loi$table, inherits, NA, "table_provie"))) {
    if (!(is.character(sexe) && length(sexe) == 1L && !is.na(sexe) && sexe %in% c("F", "M"))) {
      .interne_rente("loi ", loi$usage, " d\u00e9clar\u00e9e par sexe, sexe de la rente non r\u00e9solu")
    }
    return(loi$table[[sexe]])
  }
  .interne_rente("loi ", loi$usage, " : table_provie ou list(F, M) attendue")
}

# Lecture d'une loi sur les points de la trajectoire (génération fixe), par probabilite() seule :
# coordonnées lues sur les axes de la table (ADR 0014, point 15), par un switch() fermé (age,
# generation, anciennete) ; la nature de la table dit le sens de la valeur et celui de l'axe age
# (point 16 ; annotation du rang 0 de B5) : mortalite et incidence, probabilité de sortie par pas,
# `ages` âges atteints ; maintien, probabilité p de rester d'une ancienneté à la suivante, rendue
# à la règle de survie en probabilité de sortie du pas 1 - p (attributs de probabilite()
# gardés), `ages` âge à l'entrée dans l'état répété, `anciennetes` anciennetés entières
# (spécification de B5, § 5.1). L'axe anciennete n'est lu que d'une table maintien. Rend
# list(table, points, valeurs).
.lire_loi_rente <- function(table, ages, generation, hors_axes, anciennetes = NULL) {
  maintien <- switch(table$nature, mortalite = , incidence = FALSE, maintien = TRUE,
                     .interne_rente("nature de table ", table$nature, " sans branche de calcul"))
  axes <- names(table$axes)
  if (!("age" %in% axes)) .interne_rente("table ", table$identifiant, " sans axe age")
  if (("anciennete" %in% axes) != maintien) {
    .interne_rente("table ", table$identifiant, " : axe anciennete lu des seules tables de nature maintien")
  }
  points <- lapply(axes, function(x) switch(x,
    age = as.numeric(ages),
    generation = rep(as.numeric(generation), length(ages)),
    anciennete = as.numeric(anciennetes),
    .interne_rente("axe ", x, " de la table ", table$identifiant, " sans branche de calcul")))
  names(points) <- axes
  valeurs <- .probabilite_rente(table, points, hors_axes)
  list(table = table, points = points, valeurs = if (maintien) 1 - valeurs else valeurs)
}

# probabilite() sur les points d'une rente, par un switch() fermé sur les axes de la table
# (lus dans l'ordre de names(table$axes)) : age ; age et generation ; age et anciennete.
.probabilite_rente <- function(table, points, hors_axes) {
  switch(paste(names(table$axes), collapse = ","),
    age = probabilite(table, age = points$age, hors_axes = hors_axes),
    "age,generation" = probabilite(table, age = points$age, generation = points$generation, hors_axes = hors_axes),
    "age,anciennete" = probabilite(table, age = points$age, anciennete = points$anciennete, hors_axes = hors_axes),
    .interne_rente("axes ", paste(names(table$axes), collapse = ", "), " de la table ", table$identifiant,
                   " sans branche de calcul"))
}

# Statut d'une rente selon la règle de Q-A4 (ADR 0014, point 19 ; M1042), avant l'abaissement
# par l'adaptateur : une loi, ou des lois indépendantes portant chacune une seule cause,
# composées par le produit : exact ; une loi à plusieurs causes appliquée seule à un flux payé
# tant que l'état dure : exact ; une loi à plusieurs causes composée avec une autre relève du
# troisième cas (décomposition déclarée au plan, contrat de B5) : erreur interne en B4.
.statut_lois_rente <- function(lois_etat) {
  multiples <- vapply(lois_etat, function(l) isTRUE(l$causes_multiples), NA)
  if (length(lois_etat) >= 2L && any(multiples)) {
    .interne_rente("loi \u00e0 plusieurs causes compos\u00e9e avec une autre : d\u00e9composition d\u00e9clar\u00e9e attendue (B5)")
  }
  "exact"
}

# Contrôle des entrées de vap_rente() (erreurs internes : l'adaptateur les construit).
.controler_entrees_rente <- function(tranches, lois, actualisation, frais, revalorisation, conventions, arrete,
                                     etiquettes) {
  if (!is.data.frame(tranches) || !identical(names(tranches), .COLONNES_TRANCHES)) {
    .interne_rente("`tranches` : colonnes attendues, dans cet ordre : ", paste(.COLONNES_TRANCHES, collapse = ", "))
  }
  textes <- c("cle", "id_rente", "etat", "periodicite", "terme", "sexe", "regle_presence")
  dates <- c("debut", "fin", "date_effet_montant", "date_naissance", "date_entree_etat", "origine_survie")
  # date_naissance admise NA : contrôlée par .arrerages_rente(), qui ne l'admet que pour une rente
  # dont aucune survie n'est lue (#381 ; spécification de B5f, § 2 ; ADR 0014, point 4, annotation
  # du 19 décembre 2026)
  admis_na <- c("fin", "date_naissance", "date_entree_etat", "sexe")
  for (x in textes) if (!is.character(tranches[[x]])) .interne_rente("`tranches$", x, "` : texte attendu")
  for (x in dates) if (!identical(class(tranches[[x]]), "Date")) .interne_rente("`tranches$", x, "` : Date attendue")
  if (!is.double(tranches$montant_annuel) || any(!is.finite(tranches$montant_annuel))) {
    .interne_rente("`tranches$montant_annuel` : double fini attendu")
  }
  for (x in setdiff(names(tranches), admis_na)) if (anyNA(tranches[[x]])) .interne_rente("`tranches$", x, "` manquant")
  # bénéficiaire né au plus à l'origine de survie (.rentes_calcul() arrête une naissance de
  # conjoint imputée par D03a postérieure à la survenance, et toute naissance postérieure à l'arrêté,
  # sauf la naissance substituée de l'enfant posthume des rentes à constituer, d'origine de survie
  # sa naissance, #299)
  if (any((tranches$date_naissance > tranches$origine_survie) %in% TRUE)) {
    .interne_rente("`tranches$date_naissance` post\u00e9rieure \u00e0 `tranches$origine_survie`")
  }
  if (!all(tranches$terme %in% .TERMES_RENTE) || !all(tranches$periodicite %in% names(MOIS_PERIODE_COTISATION)) ||
      !all(tranches$regle_presence %in% .REGLES_PRESENCE)) {
    .interne_rente("`tranches` : terme, p\u00e9riodicit\u00e9 ou r\u00e8gle de pr\u00e9sence hors liste")
  }
  if (!is.list(lois) || (length(lois) > 0L && is.null(names(lois))) || !all(tranches$etat %in% names(lois))) {
    .interne_rente("`lois` : liste nomm\u00e9e par \u00e9tat payeur, chaque \u00e9tat des tranches pr\u00e9sent")
  }
  for (e in names(lois)) {
    for (l in lois[[e]]) {
      if (!(is.list(l) && is.character(l$usage) && length(l$usage) == 1L && !is.na(l$usage) &&
            is.character(l$hors_axes) && length(l$hors_axes) == 1L && is.logical(l$causes_multiples) &&
            length(l$causes_multiples) == 1L && !is.na(l$causes_multiples))) {
        .interne_rente("`lois$", e, "` : list(usage, table, hors_axes, causes_multiples) attendue par loi")
      }
    }
  }
  ids <- unique(tranches$id_rente)
  par_rente <- list(actualisation = actualisation, frais = frais, revalorisation = revalorisation)
  for (nom in names(par_rente)) {
    x <- par_rente[[nom]]
    if (!is.data.frame(x) || !is.character(x$id_rente) || anyDuplicated(x$id_rente) || !setequal(x$id_rente, ids)) {
      .interne_rente("`", nom, "` : data.frame d'une ligne par rente des tranches (id_rente)")
    }
  }
  if (!(is.character(actualisation$type) && all(actualisation$type %in% TYPES_ACTUALISATION) &&
        is.double(actualisation$taux))) {
    .interne_rente("`actualisation` : colonnes type (TYPES_ACTUALISATION) et taux (double)")
  }
  taux_frais <- c(frais$taux_chargement_gestion, frais$taux_chargement_psap)
  if (!(is.double(taux_frais) && length(taux_frais) == 2L * nrow(frais) && all(is.finite(taux_frais)))) {
    .interne_rente("`frais` : colonnes taux_chargement_gestion et taux_chargement_psap (double fini)")
  }
  taux_rv <- c(revalorisation$taux_contrat_en_cours, revalorisation$taux_contrat_resilie)
  if (!(is.double(taux_rv) && length(taux_rv) == 2L * nrow(revalorisation) && all(is.finite(taux_rv)) &&
        identical(class(revalorisation$date_fin_contrat), "Date") && is.character(revalorisation$chemin) &&
        !anyNA(revalorisation$chemin))) {
    .interne_rente("`revalorisation` : colonnes taux_contrat_en_cours, taux_contrat_resilie (double fini), ",
                   "date_fin_contrat (Date) et chemin (texte)")
  }
  if (!(identical(class(arrete), "Date") && length(arrete) == 1L && !is.na(arrete))) {
    .interne_rente("`arrete` : une Date attendue")
  }
  if (!(is.list(etiquettes) && all(c("garantie", "poste", "cle") %in% names(etiquettes)))) {
    .interne_rente("`etiquettes` : list(garantie, poste, cle) attendue")
  }
  invisible(NULL)
}

# Mois dus d'une rente (spécification de B4, § B.4, point 1) : premiers du mois p_m de chaque
# tranche i tels que début_i <= p_m < fin_i (fin NA : sans fin) et p_m au plus `horizon`
# (jours ; Inf : sans horizon). Rend data.frame (rang, p), NULL si aucun mois n'est dû.
.mois_dus <- function(deb, fin, horizon) {
  mois <- lapply(seq_along(deb), function(i) {
    p0 <- .premier_du_mois(deb[i])
    if (p0 < deb[i]) p0 <- ajouter_mois(p0, 1L)
    limite <- min(if (is.na(fin[i])) Inf else fin[i] - 1, horizon)
    if (p0 > limite) return(NULL)
    d0 <- decomposer_date(p0)
    d1 <- decomposer_date(limite)
    nb <- (d1$annee - d0$annee) * 12L + d1$mois - d0$mois + 1L
    p <- ajouter_mois(rep(p0, nb), 0:(nb - 1L))
    p <- p[p <= limite]
    if (length(p) == 0L) return(NULL)
    data.frame(rang = i, p = p, stringsAsFactors = FALSE)
  })
  do.call(rbind, mois)
}

# Jours dus d'une rente sous prorata_presence (spécification de B5, § 5.1) : jours j de chaque
# tranche i tels que début_i <= j < fin_i (fin NA : sans fin) et j avant `horizon` (jours ; Inf :
# sans horizon), soit l'instant de survie j (fin de la journée) avant le point de survie nulle,
# comme l'instant p_m - 1 d'un mois dû de .mois_dus(). Rend data.frame (rang, p : le jour), NULL
# si aucun jour n'est dû.
.jours_dus <- function(deb, fin, horizon) {
  jours <- lapply(seq_along(deb), function(i) {
    limite <- min(if (is.na(fin[i])) Inf else fin[i] - 1, horizon - 1)
    if (deb[i] > limite) return(NULL)
    data.frame(rang = i, p = deb[i] + seq.int(0L, limite - deb[i]), stringsAsFactors = FALSE)
  })
  do.call(rbind, jours)
}

# Anciennetés entières, au pas de `M` mois, atteintes à la fin de la journée de chaque date `d`
# (jours) depuis l'entrée dans l'état `e` (jours, une date, au plus chaque d) : plus grand m >= 0
# tel que ajouter_mois(e, m M) - 1 <= d ; l'ancienneté m est atteinte au début du jour
# ajouter_mois(e, m M), soit à la fin de la journée de sa veille (QB5-3 (a)), et le jour
# d'entrée appartient au pas 0 (spécification de B5, § 5.1). Le candidat de départ, mois
# calendaires écoulés divisés par M, plus un, majore l'ancienneté ; il est abaissé jusqu'à elle.
.anciennete_rente <- function(e, d, M) {
  de <- decomposer_date(e)
  dd <- decomposer_date(d)
  m <- ((dd$annee - de$annee) * 12L + dd$mois - de$mois) %/% M + 1L
  repeat {
    trop <- as.numeric(ajouter_mois(rep(e, length(m)), m * M)) - 1 > d
    if (!any(trop)) break
    m[trop] <- m[trop] - 1L
  }
  m
}

# Horloge d'une rente (ADR 0014, points 15 à 17, annotation du rang 0 de B5 ; spécification de
# B5, § 5.1) : coordonnée lue le long de la trajectoire et grille de survie de ses lois, qui
# partagent une horloge (une grille unique ; lois d'horloges différentes : erreur interne). Pas
# lu sur la table (table$pas), jamais passé en argument :
#   - tables de nature mortalite ou incidence, pas `an` : âge atteint par calculer_age() sous
#     conventions$age ; grille des veilles D_k - 1 des dates d'atteinte D_k des âges (§ B.25, #291) ;
#   - tables de nature maintien, pas `mois` ou `an` (M = 1 ou 12 mois) : ancienneté depuis
#     date_entree_etat (.anciennete_rente()) ; grille des veilles ajouter_mois(entrée, m M) - 1
#     (QB5-3 (a)) ; axe age lu à l'âge à date_entree_etat par calculer_age() sous
#     conventions$age, constant le long de la trajectoire ; date_entree_etat requise, constante
#     sur les tranches, au moins la naissance, au plus l'origine de survie.
# `lois_etat` : lois de l'état payeur (tables seules ou par sexe, toutes lues ; sans loi : horloge
# des âges, dont les coordonnées ne servent qu'à borner la fin) ; `t` : tranches de la rente.
# Rend list(axe : nom de l'axe de la coordonnée, index : function(dates) coordonnées entières,
# fin : function(date) coordonnée la plus élevée dont la loi est lue pour la survie à la fin de la
# journée `date` (plus grand k dont le point de grille précède strictement la date : un instant
# situé sur le point de grille k ne lit pas la loi en k, la survie y étant celle de la fin du pas
# k - 1 ; sous l'horloge des âges, calculer_age() lui-même, par construction de la grille des
# veilles ; sous celle des anciennetés, l'ancienneté de la veille, comme les âges, QB5-3 (a) ;
# spécification de B5, § 5.3 : la dernière journée due d'une durée maximale de 36 mois civils
# tombe dans l'ancienneté 35), grille : function(k) veilles (jours), lire : function(table, k,
# hors_axes) lecture par .lire_loi_rente() aux coordonnées k). `controles_seuls` (naissance
# manquante d'une rente dont aucune survie n'est lue, #381 ; spécification de B5f, § 2.2, erratum
# 0.1.3) : contrôles qui ne lisent pas la naissance seuls (lois d'horloges différentes, horloge
# sans branche de calcul, date_entree_etat manquante, non constante ou postérieure à l'origine
# de survie sous une loi de maintien), rend NULL.
.horloge_rente <- function(lois_etat, t, conventions, controles_seuls = FALSE) {
  tables <- unlist(lapply(lois_etat, function(l) if (inherits(l$table, "table_provie")) list(l$table) else l$table),
                   recursive = FALSE)
  cles <- if (length(lois_etat) == 0L) "age an" else unique(vapply(tables, function(tb) {
    paste(if (identical(tb$nature, "maintien")) "anciennete" else "age", format(tb$pas))
  }, ""))
  if (length(cles) != 1L) {
    .interne_rente("rente ", t$id_rente[1L], " : lois d'horloges diff\u00e9rentes (", paste(cles, collapse = ", "), ")")
  }
  nai <- t$date_naissance[1L]
  if (cles == "age an") {
    if (controles_seuls) return(NULL)
    generation <- decomposer_date(as.numeric(nai))$annee
    index <- function(d) calculer_age(nai, structure(as.numeric(d), class = "Date"), conventions$age)
    return(list(
      axe = "age",
      index = index,
      fin = index,
      grille = function(k) as.numeric(date_atteinte_age(nai, k, conventions$age)) - 1,
      lire = function(table, k, hors_axes) .lire_loi_rente(table, k, generation, hors_axes)))
  }
  M <- switch(cles, "anciennete mois" = 1L, "anciennete an" = 12L,
              .interne_rente("rente ", t$id_rente[1L], " : horloge ", cles, " sans branche de calcul"))
  e <- t$date_entree_etat
  if (anyNA(e) || length(unique(e)) != 1L || isTRUE(e[1L] < nai) || e[1L] > t$origine_survie[1L]) {
    .interne_rente("rente ", t$id_rente[1L], " : date_entree_etat manquante, non constante, ant\u00e9rieure \u00e0 la ",
                   "naissance ou post\u00e9rieure \u00e0 l'origine de survie (loi de maintien)")
  }
  if (controles_seuls) return(NULL)
  generation <- decomposer_date(as.numeric(nai))$annee
  e <- as.numeric(e[1L])
  age_e <- calculer_age(nai, structure(e, class = "Date"), conventions$age)
  list(
    axe = "anciennete",
    index = function(d) .anciennete_rente(e, as.numeric(d), M),
    fin = function(d) if (as.numeric(d) - 1 < e) 0L else .anciennete_rente(e, as.numeric(d) - 1, M),
    grille = function(k) as.numeric(ajouter_mois(rep(e, length(k)), k * M)) - 1,
    lire = function(table, k, hors_axes) .lire_loi_rente(table, rep(age_e, length(k)), generation, hors_axes, k))
}

# Taux de revalorisation selon la fin du contrat (spécification de B4, § B.4, point 7 ; spécification
# de B5c, § 6.3), arguments taux_par_annee et taux_futur de facteur_revalorisation() après l'arrêté
# `arrete` : `en_cours` aux 1ers janvier au plus la fin `date_fin` du contrat (NA : contrat en cours,
# tous), `resilie` aux suivants. Seule écriture de la règle, lue par .arrerages_rente() et par
# .valoriser_deces_arret() (maintien de la garantie décès).
.taux_revalorisation_contrat <- function(en_cours, resilie, date_fin, arrete) {
  annee_a <- decomposer_date(as.numeric(arrete))$annee
  if (is.na(date_fin)) return(list(par_annee = stats::setNames(numeric(0), character(0)), futur = en_cours))
  y <- decomposer_date(as.numeric(date_fin))$annee
  annees <- if (y > annee_a) seq.int(annee_a + 1L, y) else integer(0)
  list(par_annee = stats::setNames(rep(en_cours, length(annees)), as.character(annees)), futur = resilie)
}

# Échéancier des arrérages d'une rente (tranches `t` d'une même rente, triées par début) :
# règles du mois dû, du terme, de la coupure, de la survie, de la composition, de l'horizon et
# de la revalorisation (spécification de B4, § B.4, points 1 à 7), sur l'horloge de ses lois
# (.horloge_rente()) et sous sa règle de présence (spécification de B5, § 5.1) :
#   presence_debut_mois : unité due le mois p_m (.mois_dus()), instant de survie p_m - 1, montant
#     annuel / 12 ;
#   prorata_presence : unité due le jour j (.jours_dus()), instant de survie j, fin de la journée
#     du jour dû (QB5-1 (a)), montant annuel / .JOURS_PAR_AN ;
# sous les deux, flux d'un terme = somme des montants revalorisés de ses unités (date de
# revalorisation : p_m ou j), probabilité = moyenne de leurs survies. Rend list(lignes : data.frame
# (cle, date, etat, type_flux, flux, probabilite, id_rente, rang, echu) des arrérages, NULL si la
# rente est arrêtée ; arret : motif ou NA ; hors_axes_lu : un point lu hors des axes sous
# derniere_valeur ; lois_lues : list(table, usage, points) des lois lues sous derniere_valeur,
# list() si aucune loi n'est lue ; unites : list(ligne : rang dans `lignes` du terme de l'unité,
# montant revalorisé, survie, instant de survie) des unités dues, NULL si aucune n'est due ou si
# la rente est arrêtée, lue par .moment2_rente() seule).
.arrerages_rente <- function(t, lois, rv, conventions, arrete) {
  a <- as.numeric(arrete)
  deb <- as.numeric(t$debut)
  fin <- as.numeric(t$fin)
  n_t <- nrow(t)
  if (any(!is.na(fin) & fin <= deb) || (n_t > 1L && any(is.na(fin[-n_t]) | fin[-n_t] > deb[-1L]))) {
    .interne_rente("rente ", t$id_rente[1L], " : tranches vides, chevauchantes ou ouvertes avant la derni\u00e8re")
  }
  for (x in .COLONNES_RENTE) {
    if (length(unique(t[[x]])) != 1L) .interne_rente("rente ", t$id_rente[1L], " : ", x, " non constant sur ses tranches")
  }
  etats <- unique(t$etat)
  lois_etat <- lois[[etats[1L]]]
  if (!all(vapply(etats, function(e) identical(lois[[e]], lois_etat), NA))) {
    .interne_rente("rente ", t$id_rente[1L], " : \u00e9tats payeurs \u00e0 lois de sortie diff\u00e9rentes (hors B4)")
  }
  lois_etat <- lois_etat[order(vapply(lois_etat, function(l) l$usage, ""), method = "radix")]
  statut <- .statut_lois_rente(lois_etat)
  o <- as.numeric(t$origine_survie[1L])
  # règle de présence : unités dues, décalage de l'instant de survie, montant annuel par unité
  regle <- switch(t$regle_presence[1L],
    presence_debut_mois = list(dues = .mois_dus, decalage = 1, diviseur = 12),
    prorata_presence = list(dues = .jours_dus, decalage = 0, diviseur = .JOURS_PAR_AN),
    .interne_rente("r\u00e8gle de pr\u00e9sence ", t$regle_presence[1L], " sans branche de calcul"))
  # horloge des lois (.horloge_rente()) construite dès que la naissance est renseignée, comme
  # avant #381 ; naissance manquante : omise, contrôles qui ne lisent pas la naissance seuls, ci-après
  # (spécification de B5f, § 2.2, erratum 0.1.3, QB5f-13 (a))
  nai_na <- is.na(t$date_naissance[1L])
  if (!nai_na) {
    h <- .horloge_rente(lois_etat, t, conventions)
    k0 <- h$index(o)
  }
  fin_der <- fin[n_t]
  # aucune loi lue (#281, constat 3) : fin déterministe et aucune unité due (début <= p < fin,
  # sans horizon de loi) dont l'instant de survie soit postérieur à l'origine ; S = 1, ni motif
  # d'arrêt ni indicateur de loi ; statut selon les lois déclarées (Q-A4)
  sans_loi <- FALSE
  if (!is.na(fin_der)) {
    dus <- regle$dues(deb, fin, Inf)
    sans_loi <- is.null(dus) || !any(dus$p - regle$decalage > o)
  }
  # naissance manquante (#381 ; spécification de B5f, § 2) : contrôles de l'horloge qui ne la lisent
  # pas ; admise seulement si aucune survie n'est lue (sans_loi), erreur interne sinon (garde r4)
  if (nai_na) {
    .horloge_rente(lois_etat, t, conventions, controles_seuls = TRUE)
    if (!sans_loi) .interne_rente("`tranches$date_naissance` manquant (rente ", t$id_rente[1L], ", survie lue)")
  }
  if (sans_loi) {
    lois_lues <- list()
    hors_axes_lu <- FALSE
    horizon <- Inf
  } else {
    # coordonnée (âge ou ancienneté) la plus élevée lue sous une fin déterministe : celle de la
    # dernière date de survie d'une unité due (veille du dernier mois dû, ou dernier jour dû,
    # `dus`, toutes tranches, même si la dernière n'en a aucune), au moins celle de l'origine
    k_fin <- if (is.na(fin_der)) NA_integer_ else max(k0, h$fin(max(max(dus$p) - regle$decalage, o)))
    # horizon (point 6) : première lecture jusqu'à la fin, ou une coordonnée au-delà de l'axe sans fin
    lu <- lapply(lois_etat, function(l) {
      tb <- .table_loi(l, t$sexe[1L])
      haut <- if (is.na(k_fin)) max(k0, max(tb$axes[[h$axe]]) + 1L) else k_fin
      x <- h$lire(tb, k0:haut, l$hors_axes)
      borne <- which(!is.na(x$valeurs) & x$valeurs == 1)
      list(table = tb, loi = l, ages = k0:haut, borne = if (length(borne)) k0 + borne[1L] - 1L else NA_integer_)
    })
    bornes <- vapply(lu, function(x) x$borne, 0L)
    k_borne <- if (any(!is.na(bornes))) min(bornes, na.rm = TRUE) else NA_integer_
    k_end <- if (is.na(k_fin)) k_borne else if (is.na(k_borne)) k_fin else min(k_fin, k_borne)
    borne <- !is.na(k_end)
    # seconde lecture sur la trajectoire seule (jusqu'à la borne ; tout ce qui a été lu sans borne)
    lois_lues <- lapply(lu, function(x) {
      ages <- if (borne) k0:k_end else x$ages
      c(h$lire(x$table, ages, x$loi$hors_axes), list(usage = x$loi$usage, hors_axes = x$loi$hors_axes))
    })
    motifs <- character(0)
    for (x in lois_lues) {
      if (length(attr(x$valeurs, "hors_domaine"))) motifs <- c(motifs, "hors_domaine")
      if (anyNA(x$valeurs[attr(x$valeurs, "hors_axes")])) motifs <- c(motifs, "hors_axes")
    }
    if (!borne) motifs <- c(motifs, "horizon_non_borne")
    if (length(motifs)) {
      return(list(lignes = NULL, arret = .ARRETS_VAP_RENTE[min(match(motifs, .ARRETS_VAP_RENTE))],
                  hors_axes_lu = FALSE, statut = statut, lois_lues = list()))
    }
    # S3 (spécification de B4, § B.10) : un point lu hors des axes sous derniere_valeur
    hors_axes_lu <- any(vapply(lois_lues, function(x) length(attr(x$valeurs, "hors_axes")) > 0L, NA))
    # survie nulle à la fin de l'âge k_borne (q = 1), soit à la fin de la journée D_{k_borne+1} - 1
    # (§ B.25) : un mois est dû si p_m < D_{k_borne+1}, comme sous une fin déterministe ; le mois
    # qui commence le jour D_{k_borne+1}, de survie nulle, n'est pas dû (cette seule ligne est
    # retirée ; avis d'actuary, rang de #291). Sous force_constante, la survie est nulle dès
    # l'intérieur de l'année d'âge k_borne ((1 - q)^s = 0 pour s > 0) : les mois dus dont
    # l'instant y tombe gardent une ligne de probabilité 0, sans effet sur les montants
    # (spécification de B4, § B.26 (e)). Même règle sur la grille d'une ancienneté (point de
    # grille k_borne + 1) et pour un jour dû (instant j avant ce point)
    horizon <- if (is.na(k_borne)) Inf else h$grille(k_borne + 1L)
  }
  # unités dues (point 1) : début <= p < fin, et instant de survie avant l'horizon (survie nulle
  # au-delà) ; `mois` : mois ou jours dus selon la règle de présence
  mois <- regle$dues(deb, fin, horizon)
  vide <- data.frame(cle = character(0), date = structure(numeric(0), class = "Date"), etat = character(0),
                     type_flux = character(0), flux = numeric(0), probabilite = numeric(0), id_rente = character(0),
                     rang = integer(0), echu = logical(0), stringsAsFactors = FALSE)
  if (is.null(mois)) return(list(lignes = vide, arret = NA_character_, hors_axes_lu = hors_axes_lu, statut = statut,
                                 lois_lues = lois_lues))
  # survie (points 4 et 5) : S = produit, dans l'ordre radix des usages, des survies de
  # l'instant (p_m - 1 d'un mois, j d'un jour) conditionnelles à l'origine
  # (survie_conditionnelle() : L(instant) / L(o), forme directe si L(o) = 0) de chaque loi, sur
  # la grille de l'horloge, points k0..k_end + 1 : veilles D_k - 1 des dates d'atteinte D_k des
  # âges (l'âge k est atteint au début du jour D_k, soit à la fin de la journée D_k - 1 sous
  # instant_date = fin_journee ; § B.25, Q-181 (b), #291), ou veilles des dates d'atteinte des
  # anciennetés (QB5-3 (a)) ; 1 avant l'origine et à l'origine (instant = o : survie 1, sans
  # lecture de la grille, dont o peut être la dernière date si k_end = k0)
  instant <- pmax(mois$p - regle$decalage, o)
  survie <- rep(1, nrow(mois))
  apres <- instant > o
  if (length(lois_lues) && any(apres)) {
    grille <- h$grille(k0:(k_end + 1L))
    for (x in lois_lues) {
      q <- as.vector(x$valeurs)
      survie[apres] <- survie[apres] * survie_conditionnelle(grille, o, instant[apres], q, conventions)
    }
  }
  # montant de l'unité revalorisé (point 7) : ancre = max(A, date d'effet du montant), 1er janvier
  # y de (ancre, p] au taux du segment (résilié si la fin du contrat précède le 1er janvier y)
  ancre <- pmax(a, as.numeric(t$date_effet_montant[mois$rang]))
  taux_rv <- .taux_revalorisation_contrat(rv$taux_contrat_en_cours, rv$taux_contrat_resilie, rv$date_fin_contrat, arrete)
  d <- function(x) structure(x, class = "Date")
  facteur <- facteur_revalorisation(d(ancre), d(pmax(mois$p, ancre)), taux_rv$par_annee, "palier_1er_janvier",
                                    conventions, arrete, taux_rv$futur, rv$chemin)
  montant <- t$montant_annuel[mois$rang] / regle$diviseur * facteur
  # termes (point 2) : périodes calendaires de P mois ; une ligne par terme et par tranche
  P <- MOIS_PERIODE_COTISATION[[t$periodicite[1L]]]
  dm <- decomposer_date(mois$p)
  periode <- ((dm$annee * 12L + dm$mois - 1L) %/% P) * P
  debut_periode <- composer_date(periode %/% 12L, periode %% 12L + 1L, 1L)
  date_terme <- switch(t$terme[1L],
    echu = ajouter_mois(debut_periode, P) - 1,
    a_echoir = debut_periode)
  groupe <- factor(paste(mois$rang, periode), levels = unique(paste(mois$rang, periode)))
  premiere <- !duplicated(groupe)
  flux <- unname(vapply(split(montant, groupe), sum, 0))
  proba <- unname(vapply(split(survie, groupe), mean, 0))
  date <- date_terme[premiere]
  rang <- mois$rang[premiere]
  # coupure (point 3) : un terme daté au plus l'arrêté est échu, de probabilité 1
  echu <- date <= a
  proba[echu] <- 1
  lignes <- data.frame(cle = t$cle[1L], date = d(date), etat = t$etat[rang], type_flux = "rente_periodique",
                       flux = flux, probabilite = proba, id_rente = t$id_rente[1L], rang = as.integer(rang),
                       echu = echu, stringsAsFactors = FALSE)
  list(lignes = lignes, arret = NA_character_, hors_axes_lu = hors_axes_lu, statut = statut, lois_lues = lois_lues,
       unites = list(ligne = as.integer(groupe), montant = montant, survie = survie, instant = instant))
}

# Second moment de la valeur actualisée des flux futurs d'une rente (#332 ; M1179 ; spécification
# de B5f, § 3.1 ; ADR 0014, point 5, annotations du 10 et du 19 décembre 2026), au grain de l'unité
# de présence (mois sous presence_debut_mois, jour sous prorata_presence ; un terme trimestriel ou
# plus long en compte plusieurs) : E[V²] = Σ_u b_u S_u (b_u + 2 Σ_{u' avant u} b_u'), unités des
# termes futurs rangées par instant de survie (ordre indifférent entre ex aequo, de même survie),
# b_u = montant revalorisé x (1 + frais de gestion) x facteur d'actualisation du terme, S_u la
# survie de l'unité (la présence est décroissante : E[1_u 1_u'] = S de la plus tardive). `u` :
# élément `unites` de .arrerages_rente() (NULL : aucune unité due) ; `echu`, `act` : colonnes echu
# et actualisation des lignes d'arrérages ; `gestion` : taux de chargement de gestion. Lignes
# échues exclues ; aucune unité future : 0. Statut : résultat exact (somme finie).
.moment2_rente <- function(u, echu, act, gestion) {
  if (is.null(u)) return(0)
  f <- !echu[u$ligne]
  if (!any(f)) return(0)
  b <- u$montant[f] * (1 + gestion) * act[u$ligne[f]]
  s <- u$survie[f]
  o <- order(u$instant[f], method = "radix")
  b <- b[o]
  s <- s[o]
  avant <- c(0, cumsum(b)[-length(b)])
  somme_montants(b * s * (b + 2 * avant))$montant
}

# Valeur actuelle probable de rentes (ADR 0014 ; spécification de B4, § B.4) : construit
# l'échéancier probabilisé de chaque rente décrite par ses tranches de service et le passe à
# valeur_actuelle_probable(), seule actualisation. Entrées (construites par l'adaptateur de la
# méthode appelante ; jamais la vue, le plan entier ni le catalogue) :
#   `tranches` : data.frame aux colonnes .COLONNES_TRANCHES, une ligne par tranche (intervalle
#     [debut, fin) d'état payeur et de montant annuel constants ; fin NA : sans fin
#     déterministe ; date_effet_montant : date d'effet du montant, ancre de la revalorisation ;
#     origine_survie : date à laquelle le bénéficiaire est tenu pour présent ; periodicite dans
#     names(MOIS_PERIODE_COTISATION), terme echu ou a_echoir ; sexe F ou M, lu seulement par une
#     loi déclarée par sexe ; date_entree_etat : date d'entrée dans l'état, origine de
#     l'ancienneté, lue seulement par une loi de maintien ; regle_presence dans
#     .REGLES_PRESENCE, constante par rente) ;
#   `lois` : liste nommée par état payeur des lois de sortie (list(usage, table (table_provie
#     ou list(F, M)), hors_axes, causes_multiples)), de nature mortalite, incidence ou maintien,
#     d'une même horloge par rente (.horloge_rente()) ; liste vide : service certain ;
#   `actualisation` : data.frame (id_rente, type, taux), lignes futures ; échues : aucune ;
#   `frais` : data.frame (id_rente, taux_chargement_gestion, taux_chargement_psap) ;
#   `revalorisation` : data.frame (id_rente, taux_contrat_en_cours, taux_contrat_resilie,
#     date_fin_contrat (NA : contrat en cours), chemin : chemin du plan des taux) ;
#   `conventions` (section du plan), `arrete` (Date) ;
#   `etiquettes` : list(garantie, poste, cle) des lignes d'indicateur, seul usage.
# Rend list(echeancier : data.frame .COLONNES_ECHEANCIER_RENTE trié (cle, id_rente, date, rang,
# type_flux) en radix, types rente_periodique et frais ; rentes : data.frame (cle, id_rente,
# valeur_futurs, valeur_echus (somme_montants() des lignes futures et échues), statut_resultat
# (règle de Q-A4, avant l'abaissement par l'adaptateur), hors_axes_lu (source S3 du § B.10 :
# point lu hors des axes sous derniere_valeur), arret (motif de .ARRETS_VAP_RENTE, valeurs NA ;
# NA si la rente est valorisée)) trié (cle, id_rente) ; indicateurs : lignes
# hors_axes_derniere_valeur par indicateur_hors_axes() seule, une par clé, usage, table et axe
# sorti, sur les rentes valorisées). Statut : exact sous les hypothèses déclarées
# (somme finie d'espérances, § B.4, point 2). `second_moment` (#332 ; spécification de B5f,
# § 3.1 ; ADR 0014, point 5) : TRUE ou FALSE ; sous TRUE, `rentes` reçoit après valeur_echus la
# colonne moment2_futurs, E[V²] de la valeur actualisée des flux futurs, frais de gestion compris
# (.moment2_rente() ; NA si la rente est arrêtée, 0 sans terme futur) ; sous FALSE, sortie
# inchangée. Aucune agrégation ni pondération ici (adaptateurs). Aucun nom de garantie, de poste
# ni de référentiel. Sans point, non exportée (ADR 0014, point 2) ; appelée par la branche des
# rentes (.rentes_calcul(), rang 4b) et par les tests.
vap_rente <- function(tranches, lois, actualisation, frais, revalorisation, conventions, arrete, etiquettes,
                      second_moment = FALSE) {
  .controler_entrees_rente(tranches, lois, actualisation, frais, revalorisation, conventions, arrete, etiquettes)
  if (!(is.logical(second_moment) && length(second_moment) == 1L && !is.na(second_moment))) {
    .interne_rente("`second_moment` : TRUE ou FALSE attendu")
  }
  switch(conventions$fractionnement, echeances_exactes = NULL,
         .interne_rente("fractionnement ", conventions$fractionnement, " sans branche de calcul"))
  # la grille de survie des veilles D_k - 1, l'instant p_m - 1 du mois et l'origine en fin de
  # journée (§ B.4, point 1 ; § B.25) supposent instant_date = fin_journee, seule valeur de
  # INSTANTS_DATE : une autre valeur demande une branche de calcul
  if (!identical(conventions$instant_date, "fin_journee")) {
    .interne_rente("instant_date ", format(conventions$instant_date), " sans branche de calcul")
  }
  tranches <- tranches[order(tranches$cle, tranches$id_rente, as.numeric(tranches$debut), method = "radix"), ,
                       drop = FALSE]
  ids <- unique(tranches$id_rente)
  if (any(vapply(ids, function(i) length(unique(tranches$cle[tranches$id_rente == i])) != 1L, NA))) {
    .interne_rente("une rente porte plusieurs cl\u00e9s")
  }
  lignes <- vector("list", length(ids))
  rentes <- vector("list", length(ids))
  lois_lues <- list()
  for (j in seq_along(ids)) {
    id <- ids[j]
    t <- tranches[tranches$id_rente == id, , drop = FALSE]
    x <- .arrerages_rente(t, lois, revalorisation[revalorisation$id_rente == id, , drop = FALSE], conventions, arrete)
    valeur_futurs <- NA_real_
    valeur_echus <- NA_real_
    moment2 <- NA_real_
    if (is.na(x$arret)) {
      ar <- x$lignes
      fr <- frais[frais$id_rente == id, , drop = FALSE]
      # frais (point 8) : une ligne par arrérage, même date et même probabilité
      lf <- ar
      lf$type_flux <- rep("frais", nrow(lf))
      lf$flux <- ar$flux * ifelse(ar$echu, fr$taux_chargement_psap, fr$taux_chargement_gestion)
      ech <- rbind(ar, lf)
      # actualisation (point 9) : valeur_actuelle_probable() seule ; échues en valeur nominale
      ac <- actualisation[actualisation$id_rente == id, , drop = FALSE]
      act_futur <- switch(ac$type, aucune = list(type = "aucune"),
                          taux = list(type = "taux", taux = ac$taux, origine = arrete),
                          .interne_rente("actualisation ", ac$type, " sans branche de calcul"))
      ech$actualisation <- rep(NA_real_, nrow(ech))
      ech$valeur_actuelle <- rep(NA_real_, nrow(ech))
      for (echu in c(FALSE, TRUE)) {
        k <- which(ech$echu == echu)
        if (length(k) == 0L) next
        v <- valeur_actuelle_probable(ech[k, , drop = FALSE], if (echu) list(type = "aucune") else act_futur,
                                      conventions)$echeancier
        ech$actualisation[k] <- v$actualisation
        ech$valeur_actuelle[k] <- v$valeur_actuelle
      }
      # second moment sur demande : facteurs des lignes d'arrérages (les nrow(ar) premières, avant le tri)
      if (second_moment) moment2 <- .moment2_rente(x$unites, ar$echu, ech$actualisation[seq_len(nrow(ar))],
                                                   fr$taux_chargement_gestion)
      ech <- ech[order(ech$date, ech$rang, ech$type_flux, method = "radix"), .COLONNES_ECHEANCIER_RENTE, drop = FALSE]
      lignes[[j]] <- ech
      valeur_futurs <- somme_montants(ech$valeur_actuelle[!ech$echu])$montant
      valeur_echus <- somme_montants(ech$valeur_actuelle[ech$echu])$montant
      for (l in x$lois_lues) {
        if (l$hors_axes == "derniere_valeur") {
          lois_lues[[length(lois_lues) + 1L]] <- list(cle = t$cle[1L], usage = l$usage, table = l$table, points = l$points)
        }
      }
    }
    rentes[[j]] <- data.frame(cle = t$cle[1L], id_rente = id, valeur_futurs = valeur_futurs, valeur_echus = valeur_echus,
                              statut_resultat = x$statut, hors_axes_lu = x$hors_axes_lu, arret = x$arret,
                              stringsAsFactors = FALSE)
    if (second_moment) rentes[[j]] <- .colonne_moment2(rentes[[j]], moment2)
  }
  vide <- data.frame(cle = character(0), date = structure(numeric(0), class = "Date"), etat = character(0),
                     type_flux = character(0), flux = numeric(0), probabilite = numeric(0), actualisation = numeric(0),
                     valeur_actuelle = numeric(0), id_rente = character(0), rang = integer(0), echu = logical(0),
                     stringsAsFactors = FALSE)
  echeancier <- do.call(rbind, c(list(vide), lignes))
  echeancier <- echeancier[order(echeancier$cle, echeancier$id_rente, as.numeric(echeancier$date), echeancier$rang,
                                 echeancier$type_flux, method = "radix"), , drop = FALSE]
  rownames(echeancier) <- NULL
  vide_r <- data.frame(cle = character(0), id_rente = character(0), valeur_futurs = numeric(0),
                       valeur_echus = numeric(0), statut_resultat = character(0),
                       hors_axes_lu = logical(0), arret = character(0), stringsAsFactors = FALSE)
  if (second_moment) vide_r <- .colonne_moment2(vide_r, numeric(0))
  rentes <- do.call(rbind, c(list(vide_r), rentes))
  rownames(rentes) <- NULL
  # indicateurs hors axes : une construction par clé, usage et table, points des rentes valorisées
  indicateurs <- .indicateurs_vides()
  if (length(lois_lues)) {
    groupe <- vapply(lois_lues, function(l) paste(l$cle, l$usage, l$table$identifiant, sep = "\r"), "")
    for (g in unique(groupe)[order(unique(groupe), method = "radix")]) {
      ls <- lois_lues[groupe == g]
      tb <- ls[[1L]]$table
      points <- lapply(names(tb$axes), function(ax) unlist(lapply(ls, function(l) l$points[[ax]])))
      names(points) <- names(tb$axes)
      valeurs <- .probabilite_rente(tb, points, "derniere_valeur")
      indicateurs <- rbind(indicateurs, indicateur_hors_axes(tb, points, valeurs, ls[[1L]]$usage, etiquettes$cle,
                                                             ls[[1L]]$cle, etiquettes$poste, etiquettes$garantie))
    }
  }
  list(echeancier = echeancier, rentes = rentes, indicateurs = indicateurs)
}

# Colonne moment2_futurs insérée après valeur_echus d'un data.frame de rentes (vap_rente(),
# .rentes_calcul() ; #332) ; `m2` : une valeur par ligne.
.colonne_moment2 <- function(x, m2) {
  k <- match("valeur_echus", names(x))
  data.frame(x[seq_len(k)], moment2_futurs = as.double(m2), x[-seq_len(k)], stringsAsFactors = FALSE)
}

# Tolérance relative de la variance d'une rente lue comme E[V²] - E[V]² (#332 ; QB5f-2 (a), M1335 ;
# spécification de B5f, § 3.2) : jugement d'expert, 10⁴ fois le bruit d'arrondi mesuré (2 x 10⁻¹⁷
# relatif, rentes en service certain de R1 et R2). Au moins égale à .TOLERANCE_LOI_ENFANT
# (R/plan.R) : une loi D03a admise à 1 ± .TOLERANCE_LOI_ENFANT près laisse une variance relative de
# cet ordre, mise à 0 ici (invariant testé, tests/unitaires/base_construite_rentes.R ; les deux
# valent 1e-12, marge de l'ordre de 1e-16 mesurée).
.TOLERANCE_VARIANCE_RENTE <- 1e-12

# Variance de la valeur actualisée des flux futurs d'une rente (spécification de B5f, § 3.2) :
# `moment2` (moment2_futurs de vap_rente()) moins le carré de `esperance` (valeur_futurs) ; un
# écart au plus .TOLERANCE_VARIANCE_RENTE x moment2 en valeur absolue vaut 0 (bruit d'arrondi :
# service certain) ; en dessous de -.TOLERANCE_VARIANCE_RENTE x moment2 : erreur interne. Ces deux
# règles ne valent que si `moment2` et `esperance` sont finis : sinon la différence est rendue telle
# quelle (non finie, lue par l'appelant : montant_non_fini de .cout_moyen_rentes()), jamais remise à
# 0. NA (rente arrêtée) rendu NA. Seule règle de la soustraction, lue par .cout_moyen_rentes() (P7) et, sur la somme
# des deux parts d'un dossier, par .cout_moyen_second_deces().
.variance_rente <- function(moment2, esperance) {
  v <- moment2 - esperance^2
  seuil <- .TOLERANCE_VARIANCE_RENTE * moment2
  fini <- is.finite(moment2) & is.finite(esperance)
  if (any((fini & v < -seuil) %in% TRUE)) {
    stop("erreur interne de provie : .variance_rente() : second moment inf\u00e9rieur au carr\u00e9 de l'esp\u00e9rance",
         call. = FALSE)
  }
  v[(fini & abs(v) <= seuil) %in% TRUE] <- 0
  v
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
# #175). `categorie` (NULL, ou une catégorie renseignée) : seules les lignes du paramètre de
# cette valeur de parametres.categorie_invalidite sont lues (paramètre à dimension catégorie, taux
# de la rente d'invalidité ; spécification de B5b, § 5.2, point 4 ; #377). Sans point : seule
# lecture des paramètres d'une garantie souscrite, lue aussi par `risque_en_cours` (famille
# « risque_en_cours ») ; non exportée.
parametre_vue <- function(vue, nom, gs, famille = NULL, categorie = NULL) {
  id <- valeurs_vue(vue, "parametres", "id_garantie_souscrite")
  v <- valeurs_vue(vue, "parametres", "valeur")
  numerique <- is.numeric(v)
  if (!numerique) v <- rep(NA_real_, length(v))
  # une clé manquante ou vide ne s'apparie à rien, d'un côté comme de l'autre (apparier_cles(), #158)
  k <- which(valeurs_vue(vue, "parametres", "parametre") %in% nom & cle_renseignee(id))
  if (!is.null(categorie)) {
    if (!(is.character(categorie) && length(categorie) == 1L && !is.na(categorie))) {
      stop("erreur interne de provie : parametre_vue() : `categorie` doit \u00eatre une cha\u00eene renseign\u00e9e", call. = FALSE)
    }
    k <- k[valeurs_vue(vue, "parametres", "categorie_invalidite")[k] %in% categorie]
  }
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

# Taux technique du tarif des lignes `lignes` de garanties_souscrites (indices), ou hypothèse D03h
# appliquée à la ligne s'il manque (hypothese_vue(), seule sélection : poste `poste` de préférence à
# `tous`, référentiel `referentiel`), lue comme un taux décimal (spécification de B2, § 5.5 ;
# spécification de B5c, § 7.2 ; #414). Rend data.frame(taux, d03h : taux tiré de l'hypothèse,
# manquant : ni taux ni hypothèse appliquée, taux NA ; refus de lecture R2 différé, à la charge de
# l'appelant), une ligne par ligne reçue. La forme de la valeur (décimal dans [-0,05 ; 0,10]) est
# contrôlée au plan par lire_declarations() (`donnees`, spécification de B2, erratum v1.0.21, § 2.3,
# #99) : une valeur qui n'est pas un nombre fini ici est une erreur interne. Seule lecture, commune à
# P3 (`risque_en_cours`), aux rentes et au maintien de la garantie décès. Sans point ; non exportée.
taux_tarif_version <- function(vue, referentiel, poste, lignes) {
  taux <- as.double(valeurs_vue(vue, "garanties_souscrites", "taux_technique_tarif")[lignes])
  k <- which(is.na(taux))
  h <- hypothese_vue(vue, "D03h", referentiel, "garanties_souscrites", lignes[k], poste)
  lue <- !is.na(h)
  valeur <- suppressWarnings(as.numeric(h[lue]))
  if (any(!is.finite(valeur))) {
    stop("erreur interne de provie : hypoth\u00e8se D03h de valeur \u00ab ", h[lue][!is.finite(valeur)][1L],
         " \u00bb, hors de la forme contr\u00f4l\u00e9e au plan (lire_declarations())", call. = FALSE)
  }
  taux[k[lue]] <- valeur
  d03h <- rep(FALSE, length(lignes))
  d03h[k[lue]] <- TRUE
  data.frame(taux = taux, d03h = d03h, manquant = is.na(taux))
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
# produit rien ; une ligne cachée dont la colonne `cachee_sans` de l'élément est renseignée ne compte
# pas (#438). Un élément de `lectures` dont le champ `s2` vaut FALSE (lecture_unites()) n'est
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
      if (!is.null(l$cachee_sans)) {
        placees <- placees[vue$retenu[[l$table]][placees] | !cle_renseignee(cles_lignes_hypothese(vue, l$table, placees, l$cachee_sans))]
      }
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
# parametres). `cachee_sans` (NULL, ou colonne d'identifiant ; S2 seule) : une ligne hors de la vue ne
# compte que si cette colonne est vide dans la base (événement cité par le sinistre et non par un
# dossier ; spécification de B6r, § 5, #438). Rend un élément de `lectures` de hypotheses_vue_unites() et de
# arret_refus_ligne(), construit par les seuls constructeurs des lignes lues par unité,
# .lectures_dossiers() (P1, P2) et .lectures_contrats() (P3, `risque_en_cours`). Sans point :
# lue aussi par `risque_en_cours` (P3) ; non exportée.
lecture_unites <- function(table, colonnes, cles, unite = seq_along(cles), garde = TRUE, admises = NULL, lues = NULL,
                           s2 = TRUE, cachee_sans = NULL) {
  g <- rep_len(garde, length(cles)) & cle_renseignee(cles)
  list(table = table, colonnes = colonnes, cles = as.character(cles[g]), unite = unite[g], admises = admises, lues = lues,
       s2 = s2, cachee_sans = cachee_sans)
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
# Colonnes d'evenements lues par l'automate du sinistre d'arrêt de travail (etats_a_date() de
# `donnees` pour GARANTIES_ETATS_ARRET : événements rattachés par id_sinistre ; spécification de
# B5, § 4.2, errata 1.0.8 et 1.1.0 ; #170, #350) : celles-là seules, en extension ; id_dossier et
# montant n'en sont pas (le montant relève de la règle ij_en_vigueur, ij_non_determine_vue()).
.COLONNES_AUTOMATE_EVENEMENTS_ARRET <- c("id_evenement", "id_sinistre", "type_evenement", "date_effet", "date_saisie",
                                         "motif", "categorie_invalidite")

# Événements qui rendent non déterminé l'état d'un dossier de la garantie deces (logique sur les lignes
# d'evenements ; spécification `donnees` v1.9, § 9.2, erratum 1.9.6, (i)) : ligne de la vue, non exclue
# pour la famille `famille`, qui porte une valeur refusée de portée ligne sur une colonne de
# .COLONNES_AUTOMATE_EVENEMENTS, ou de date d'effet tenue pour inconnue et de type lu par l'automate
# (TYPES_AUTOMATE de `donnees`). Seule écriture, lue par .lectures_dossiers() et issue_iad_contrats().
.evenements_deces_nd <- function(vue, famille) {
  refuse <- Reduce(`|`, lapply(.COLONNES_AUTOMATE_EVENEMENTS, function(c1) lignes_refus_ligne_vue(vue, "evenements", c1)))
  vue$retenu$evenements & !vue$exclu[[famille]]$evenements &
    (refuse | (dates_inconnues_vue(vue, "evenements", "date_effet") &
                 valeurs_vue(vue, "evenements", "type_evenement") %in% TYPES_AUTOMATE))
}

# Événements qui rendent non déterminé l'état d'un sinistre d'arrêt de travail (logique sur les lignes
# d'evenements ; spécification de B5, § 4.2) : ligne de la vue, non exclue pour engagement, lue par
# l'automate (TYPES_AUTOMATE_ARRET de `donnees`, seule liste, lue par etats_a_date()) ou de type refusé
# de portée ligne, qui porte une valeur refusée de portée ligne sur une colonne de
# `colonnes`, ou ligne lue de date d'effet tenue pour inconnue
# (dates_inconnues_vue()). `colonnes` : colonnes d'evenements que lit l'appelant, un refus sur une colonne
# qu'il ne lit pas ne comptant pas (.COLONNES_AUTOMATE_EVENEMENTS_ARRET pour les postes de l'arrêt ; sans
# categorie_invalidite pour le maintien de la garantie décès). Seule écriture, lue par
# .lectures_dossiers() et par .population_maintien().
.evenements_arret_nd <- function(vue, colonnes) {
  type_ev <- valeurs_vue(vue, "evenements", "type_evenement")
  lu <- type_ev %in% TYPES_AUTOMATE_ARRET
  refuse <- Reduce(`|`, lapply(colonnes, function(c1) lignes_refus_ligne_vue(vue, "evenements", c1)))
  vue$retenu$evenements & !vue$exclu$engagement$evenements &
    ((refuse & (lu | lignes_refus_ligne_vue(vue, "evenements", "type_evenement"))) |
       (dates_inconnues_vue(vue, "evenements", "date_effet") & lu))
}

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
# pour un dossier ouvert), les lignes d'affiliations de clé (assuré du sinistre, contrat) et les
# lignes de famille du sinistre, instruit ou non (#447) ; la ligne de garanties_souscrites
# de sa garantie souscrite et, pour un dossier d'état `ouvert` ou non déterminé, les lignes de
# parametres de cette garantie nommées dans .PARAMETRES_CAPITAL (un nom refusé de portée ligne
# est inconnu, donc admis), ces deux dernières de champ `s2` FALSE (lues par l'arrêt seulement,
# V3 (c)) ; enfin, de champ `s2` FALSE, pour une unité de l'arrêt de travail dont la trajectoire
# porte une rechute qui rend l'état antérieur (rechute_etat_anterieur_vue(), garde ; spécification
# de B5, § 4.5, annotation 1.1.0, QB5a-8 (a), #351), les lignes de parametres nommées
# delai_rechute_jours (ou de nom refusé) des garanties souscrites de code incapacite des dossiers
# de son sinistre (élément distinct : seconde lecture, sous sa garde). État non déterminé :
# `etat_dossier` NA (unité possible ouverte par un code de garantie refusé,
# garanties_code_refuse()), ou un événement retenu et non exclu pour engagement
# porte sur une colonne de .COLONNES_AUTOMATE_EVENEMENTS une valeur refusée de portée ligne
# (lignes_refus_ligne_vue()), ou est d'un type de TYPES_AUTOMATE et de date d'effet tenue pour
# inconnue (dates_inconnues_vue() ; erratum 1.9.6, (i)) ; rattachement par id_dossier, comme l'automate (un
# événement de niveau sinistre n'en décide pas), ou par id_sinistre pour un événement dont
# id_dossier est refusé de portée ligne (clé inconnue). Dossier d'une garantie de
# GARANTIES_ETATS_ARRET (code_garantie de sa garantie souscrite dans la vue ; spécification de B5,
# § 4.1, #170 ; même prédicat sur l'automate du sinistre, sans seconde implémentation) : `etat` NA,
# ou un événement retenu et non exclu pour engagement du sinistre (rattachement par id_sinistre,
# comme l'automate), de type de TYPES_AUTOMATE_ARRET ou de type refusé, porte sur une colonne de
# .COLONNES_AUTOMATE_EVENEMENTS_ARRET une valeur refusée de portée ligne, ou est d'un type de
# TYPES_AUTOMATE_ARRET et de date d'effet tenue pour inconnue ; ou un état déterminé a une date
# d'entrée inconnue (`date_entree_etat` NA : survenance inconnue) ; ou, pour un dossier
# incapacite, le montant en vigueur est non déterminé (ij_non_determine_vue(), prédicat de la
# règle ij_en_vigueur ; spécification de B5, § 4.2, erratum 1.1.0 ; #350). Clés des unités lues
# dans la vue (le dossier est une ligne de etats_a_date(), ou une ligne de même forme) ; éléments de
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
# et famille lues pour une unité d'état `ouvert` ou non déterminé dont la reconstitution est
# possible, instruite ou non (#447) ; une unité dont la garantie souscrite n'est pas dans la vue
# (cas (c), erratum 1.9.6, (ii)) lit, de rattachement non déterminé, toute ligne de contrats et les
# lignes d'affiliations de l'assuré de son sinistre (toutes si cet assuré n'est pas connu),
# rattachées à la première telle unité (seule l'existence d'une lecture compte : aucun identifiant
# n'en est publié).
# `arret` (lecteur des dossiers de l'arrêt de travail, .engagement_indemnites() ; spécification de
# B5, § 5.9, critère (iv), et § 5.10, point 6 ; #345) : NULL (P1, P2 : liste inchangée), ou
# list(population : logique sur les lignes de `etats`, unités de la population du poste, S1 à S4 ;
# parametres : noms des paramètres que le poste lit). Pour un dossier d'une garantie de
# GARANTIES_ETATS_ARRET, `lit_par` est alors la population ou un état non déterminé (jamais
# etat_dossier, NA « sans objet ») ; ses lignes de parametres sont lues par un élément propre
# (13e), admises sous `parametres` (hors delai_rechute_jours, lu sous sa garde par le 12e) ou un nom
# refusé de portée ligne, champ `s2` FALSE ; la ligne
# d'assures de l'assuré de son sinistre est lue (14e élément) ; la famille n'est pas lue.
.lectures_dossiers <- function(vue, etats, reconstitue, lues, exposition = NULL, arret = NULL) {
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
  ev_nd <- .evenements_deces_nd(vue, "engagement")
  cle_refusee <- lignes_refus_ligne_vue(vue, "evenements", "id_dossier")
  # automate du sinistre d'arrêt de travail : rattaché par id_sinistre
  ev_nd_a <- .evenements_arret_nd(vue, .COLONNES_AUTOMATE_EVENEMENTS_ARRET)
  adm_par <- valeurs_vue(vue, "parametres", "parametre") %in% .PARAMETRES_CAPITAL |
    lignes_refus_ligne_vue(vue, "parametres", "parametre")
  # délai de rechute (spécification de B5, § 4.5, annotation 1.1.0 ; QB5a-8 (a) ; #351) : lignes
  # delai_rechute_jours (un nom refusé de portée ligne est inconnu, donc admis, comme pour adm_par
  # et l'attribut `inconnu` de la recherche du délai ; cas inatteignable aujourd'hui :
  # parametres.parametre n'a aucun code de défaut de portée ligne, un nom hors domaine est refusé
  # de portée table et arrête le poste par le bilan) des garanties souscrites de code incapacite
  # des dossiers du sinistre de l'unité (lecture de l'automate), dans la vue
  adm_delai <- valeurs_vue(vue, "parametres", "parametre") %in% "delai_rechute_jours" |
    lignes_refus_ligne_vue(vue, "parametres", "parametre")
  gs_dos <- vv("dossiers", "id_garantie_souscrite")
  sin_dos <- vv("dossiers", "id_sinistre")
  code_dos <- vv("garanties_souscrites", "code_garantie")[apparier_cles(gs_dos, vv("garanties_souscrites", "id_garantie_souscrite"))]
  sin_dos[!(code_dos %in% "incapacite") | !cle_renseignee(sin_dos)] <- NA
  gs_incap_sin <- split(gs_dos, sin_dos)
  # `kleene` FALSE : affiliations et famille lues si `reconstitue` ; TRUE : `reconstitue` est la
  # reconstitution possible, affiliations et famille lues pour un état ouvert ou non déterminé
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
    code <- vv("garanties_souscrites", "code_garantie")[i_gs]
    arret <- code %in% GARANTIES_ETATS_ARRET
    # dossier incapacite dont le montant en vigueur est non déterminé (règle ij_en_vigueur,
    # ij_non_determine_vue() de `donnees`, seul prédicat ; #350)
    incap <- which(code %in% "incapacite")
    ij_nd <- rep(FALSE, length(d))
    if (length(incap)) ij_nd[incap] <- ij_non_determine_vue(vue, "engagement", d[incap], s[incap])
    # état déterminé de date d'entrée inconnue (survenance inconnue : ancienneté inconnue ; #350)
    nd[arret] <- (is.na(etats$etat) | (!is.na(etats$etat) & is.na(etats$date_entree_etat)) |
                    !is.na(apparier_cles(s, vv("evenements", "id_sinistre")[ev_nd_a])) | ij_nd)[arret]
    lit_par <- etats$etat_dossier %in% "ouvert" | nd
    lecteur_arret <- !kleene && !is.null(arret_lec)
    if (lecteur_arret) lit_par[arret] <- (rep_len(arret_lec$population, length(d)) | nd)[arret]
    # délai de rechute lu pour une unité de l'arrêt de travail dont la trajectoire porte une rechute
    # qui rend l'état antérieur (rechute_etat_anterieur_vue() de `donnees`, même automate), seulement
    rechute <- rep(FALSE, length(d))
    if (any(arret)) rechute[arret] <- rechute_etat_anterieur_vue(vue, "engagement", s[arret])
    ur <- which(rechute & cle_renseignee(s))
    gs_delai <- unname(gs_incap_sin[s[ur]])
    lit_af <- if (kleene) lit_par & reconstitue else reconstitue
    # famille d'un capital reconstitué : lue avant comme après l'instruction (#447)
    lit_fam <- lit_af
    if (lecteur_arret) lit_fam[arret] <- FALSE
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
                lecture_unites("parametres", "id_garantie_souscrite", gs, garde = if (lecteur_arret) lit_par & !arret else lit_par,
                               admises = adm_par, s2 = FALSE),
                lecture_unites("parametres", "id_garantie_souscrite", as.character(unlist(gs_delai, use.names = FALSE)),
                               unite = rep(ur, lengths(gs_delai)), admises = adm_delai, s2 = FALSE))
    if (lecteur_arret) {
      # delai_rechute_jours : lu sous sa seule garde (12e élément, QB5a-8 (a))
      adm_arret <- valeurs_vue(vue, "parametres", "parametre") %in% setdiff(arret_lec$parametres, "delai_rechute_jours") |
        lignes_refus_ligne_vue(vue, "parametres", "parametre")
      res <- c(res, list(lecture_unites("parametres", "id_garantie_souscrite", gs, garde = lit_par & arret, admises = adm_arret,
                                        s2 = FALSE),
                         lecture_unites("assures", "id_assure", assure, garde = arret, lues = lues("assures"))))
    }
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
  arret_lec <- arret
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
# fois tous les arrêts du poste écartés (rang du § 6.2). `rang` : refus levés, R2 puis R1 par
# défaut ; "R2" ou "R1" seul quand l'appelant intercale d'autres refus (rentes à constituer : tous
# les R2 du poste avant tout R1, § 6.2).
.refuser_lecture_d03c <- function(calc, poste, rang = c("R2", "R1")) {
  r2 <- if (any(rang == "R2")) which(calc$refus %in% "declaration_manquante") else integer(0)
  if (length(r2)) {
    premier <- sort(calc$refus_ligne[r2], method = "radix")[1L]
    refuser(paste0("engagement : salaire de r\u00e9f\u00e9rence manquant de l'affiliation ", premier,
                   " sans hypoth\u00e8se D03c d\u00e9clar\u00e9e pour ", poste, " ou tous (comptes_sociaux), ",
                   "hypoth\u00e8se d\u00e9clar\u00e9e pour un autre poste seulement"),
            "declaration_manquante", module = "engagement", table = "affiliations", colonne = "salaire_reference",
            identifiants = premier)
  }
  r1 <- if (any(rang == "R1")) which(calc$refus %in% "plan_incomplet") else integer(0)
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
# capital_forfaitaire : affiliations et famille lues) ou "aucune"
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

# --- Âge par défaut d'un enfant sous D03a `regle` (#100) --------------------------------

# Âge du plus jeune enfant connu d'un sinistre à sa survenance (spécification de B4b, § 2.1,
# QB4b-4 (a) : borne de la censure) : `naissances` (Date, naissances valides des autres enfants
# du sinistre, NA admis et ignorés), `survenance` (Date, une valeur). Âge revolu (la loi est celle
# de l'âge révolu, quelle que soit conventions$age) ; NA si aucun enfant n'est né au plus tard à
# la survenance.
.borne_age_enfant <- function(naissances, survenance) {
  if (length(naissances) == 0L) return(NA_integer_)
  age <- calculer_age(naissances, rep(survenance, length(naissances)), "revolu")
  if (all(is.na(age))) NA_integer_ else min(age, na.rm = TRUE)
}

# Support de la loi de l'âge imputé d'un enfant sans date de naissance sous D03a `regle`
# (spécification de B4b, § 2.1, QB4b-4 (a)) : `loi` (loi_age_enfant canonique du plan :
# list(age, probabilite)), `borne` (âge du plus jeune enfant connu, .borne_age_enfant(), ou NA :
# sans borne). Censure : chaque âge a devient min(a, borne), les probabilités des âges confondus
# sont additionnées ; un âge de poids nul est retiré (aucune sous-rente ni règle d'arrêt pour un
# âge impossible). Rend data.frame (age, poids), âges distincts croissants. Seule lecture de la
# loi, partagée par la reconstitution du capital (P1, P2, composante cout_moyen) et par la rente
# d'éducation (mélange exact).
.ages_enfant_d03a <- function(loi, borne) {
  age <- as.integer(loi$age)
  if (!is.na(borne)) age <- pmin(age, as.integer(borne))
  u <- sort(unique(age), method = "radix")
  res <- data.frame(age = u, poids = vapply(u, function(x) sum(loi$probabilite[age == x]), 0))
  res <- res[res$poids > 0, , drop = FALSE]
  rownames(res) <- NULL
  res
}

# Naissance imputée sous D03a `regle` d'une personne d'âge révolu `age` à la date `date` (#100 ;
# spécification de B4b, § 2.1, erratum 1.0.3 ; #356, spécification de B5b, § 3.1, QB5b-6 (a)) :
# date la plus tardive dont l'âge révolu à `date` vaut `age`, ajouter_mois(date, -12 age), sauf
# `date` un 29 février et année date - age commune : 28 février de cette année (le report au 1er
# mars de composer_date() donnerait age - 1 révolu). Sous conventions$age `revolu`, `millesime` ou
# `plus_proche`, calculer_age(naissance, date) vaut `age` ; sous `naissance_31_decembre`, il vaut
# `age` si (mois, jour) de `date` est au plus le 1er juillet ou le 31 décembre, `age` - 1 sinon
# (limite : l'âge lu sous cette convention peut être inférieur d'un an à l'âge déclaré ; tests du
# module, tests/unitaires/base_construite_arret.R, « naissance_imputee_d03a() »). `date` (nombre de
# jours ou Date) et `age` (entiers) vectorisés, de même longueur ou l'un de longueur 1. Rend des
# nombres de jours. Seule imputation d'une naissance sous D03a à partir d'un âge du package : enfant (âge de
# loi_age_enfant à la survenance), lue par la reconstitution du capital (P1, P2, cout_moyen) et par
# la rente d'éducation ; assuré d'un arrêt de travail (âge déclaré age_entree_d03a à la date
# d'entrée dans l'état), lue par le poste des indemnités journalières en cours et par celui des
# rentes d'invalidité en service (.rentes_calcul(), bénéficiaire assuré) ; la naissance d'un
# conjoint (ecart_age_conjoint) n'y passe pas : naissance_imputee_conjoint(). Sans point
# (spécification de B5b, § 3.1) ; non exportée.
naissance_imputee_d03a <- function(date, age) {
  n <- longueur_commune(length(date), length(age), "naissance_imputee_d03a")
  s <- rep_len(as.numeric(date), n)
  nai <- ajouter_mois(s, -12L * rep_len(as.integer(age), n))
  ds <- decomposer_date(s)
  dn <- decomposer_date(nai)
  report <- !is.na(nai) & ds$mois == 2L & ds$jour == 29L & dn$mois == 3L & dn$jour == 1L
  nai[report] <- nai[report] - 1
  nai
}

# Naissance imputée d'un conjoint (#325 ; spécification de B6, § 1) : naissance de l'assuré
# `naissance_assure` + `ecart` ans (ajouter_mois(), 12 x ecart ; un écart négatif donne un
# conjoint plus âgé), tenue pour inconnue (NA) si la naissance de l'assuré ou la survenance
# `survenance` manque, ou si elle est strictement postérieure à la survenance. L'écart est un
# argument : le plan n'est pas lu. `naissance_assure` et `survenance` (nombres de jours ou Date)
# et `ecart` (entiers) vectorisés, de même longueur ou de longueur 1. Rend des nombres de jours.
# Seule imputation de la naissance d'un conjoint : conjoint d'une rente en service sous D03a
# `regle` (.rentes_calcul()) et conjoint fictif des rentes à constituer
# (.rentes_constituer_calcul()). Sans point ; non exportée.
naissance_imputee_conjoint <- function(naissance_assure, ecart, survenance) {
  n <- longueur_commune(longueur_commune(length(naissance_assure), length(ecart), "naissance_imputee_conjoint"),
                        length(survenance), "naissance_imputee_conjoint")
  nai <- as.numeric(ajouter_mois(rep_len(as.numeric(naissance_assure), n), 12L * rep_len(as.integer(ecart), n)))
  s <- rep_len(as.numeric(survenance), n)
  nai[is.na(s) | (nai > s) %in% TRUE] <- NA_real_
  nai
}

# Pondération des lignes d'un échéancier (spécification de B4b, § 4.6, Q-189 (a)) : `probabilite`
# et `valeur_actuelle` de chaque ligne de `lignes` multipliées par `poids` (un par ligne, ou un
# seul). Seule pondération, appelée après le noyau vap_rente(), qu'elle ne modifie pas : mélange
# des âges imputés de la rente d'éducation (#100), puis ouverture_ponderee (T-k, #316).
.ponderer_lignes <- function(lignes, poids) {
  if (!(length(poids) == 1L || length(poids) == nrow(lignes)) || anyNA(poids)) {
    stop("erreur interne de provie : .ponderer_lignes() : poids NA ou de longueur incompatible", call. = FALSE)
  }
  lignes$probabilite <- lignes$probabilite * poids
  lignes$valeur_actuelle <- lignes$valeur_actuelle * poids
  lignes
}

# Assiette de l'affiliation qui couvre la survenance (spécification de B2, § 5.3, erratum
# v1.0.10, § 5.9 ; spécification de B4b, § 4.4 : même recherche et mêmes motifs pour le montant
# reconstitué d'une rente à constituer) : `assure`, `contrat`, `college` (garantie souscrite) et
# `survenance` (jours), vecteurs parallèles ; `poste` : poste des hypothèses D03c lues. Affiliation
# retenue, non exclue pour la famille engagement, de l'assuré sous le contrat et au collège de la
# garantie souscrite, couvrant la survenance ; jointure par clé (assuré, contrat), sans produit
# croisé, puis filtre sur le collège. Lecture de Kleene : un collège inconnu de la garantie
# souscrite, ou d'une affiliation de l'assuré au contrat couvrant la survenance, rend
# l'affiliation non déterminée. Rend data.frame (assiette, arret, d03c, refus, refus_ligne,
# refus_valeur, refus_college), une ligne par entrée : `arret` affiliation_non_determinee (aucune
# ou plusieurs affiliations, collège inconnu) ou assiette_non_determinee (salaire manquant sans
# hypothèse D03c du poste ou de `tous` appliquée à la ligne) ; salaire manquant sous D03c : salaire
# déclaré pour le collège (`d03c` vrai) ; refus de lecture différés, jamais levés ici
# (.refuser_lecture_d03c()) : declaration_manquante (R2), plan_incomplet (R1). Seule recherche de
# l'assiette, lue par .reconstituer_capital() (P1, P2, composante cout_moyen) et par le poste des
# rentes à constituer.
.assiette_affiliation <- function(vue, assure, contrat, college, survenance, poste) {
  m <- length(assure)
  res <- data.frame(assiette = rep(NA_real_, m), arret = rep(NA_character_, m), d03c = rep(FALSE, m),
                    refus = rep(NA_character_, m), refus_ligne = rep(NA_character_, m), refus_valeur = rep(NA_character_, m),
                    refus_college = rep(NA_character_, m), stringsAsFactors = FALSE)
  if (m == 0L) return(res)
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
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
  cle_dossier <- rep(NA_character_, m)
  ok_cle <- cle_renseignee(assure) & cle_renseignee(contrat)
  cle_dossier[ok_cle] <- paste(as.character(assure[ok_cle]), as.character(contrat[ok_cle]), sep = "\r")
  cand <- par_cle[cle_dossier]
  cand[vapply(cand, is.null, NA)] <- list(integer(0))
  ii <- rep(seq_len(m), lengths(cand))
  kk <- unlist(cand, use.names = FALSE)
  couvre <- af_debut[kk] <= survenance[ii] & af_fin[kk] >= survenance[ii]
  # affiliation de dates inconnues (Kleene) : peut couvrir la survenance ; de collège égal ou
  # inconnu, elle rend l'affiliation non déterminée
  couvre_inconnu <- af_inconnue[kk] & (is.na(af_college[kk]) | (af_college[kk] == as.character(college[ii])) %in% TRUE)
  couvre[af_inconnue[kk]] <- FALSE
  college_inconnu <- is.na(college) | tabulate(ii[couvre & is.na(af_college[kk])], nbins = m) > 0L |
    tabulate(ii[couvre_inconnu], nbins = m) > 0L
  couvre <- couvre & (af_college[kk] == as.character(college[ii])) %in% TRUE
  nb <- tabulate(ii[couvre], nbins = m)
  k1 <- rep(NA_integer_, m)
  k1[ii[couvre]] <- kk[couvre]
  res$arret[nb != 1L | college_inconnu] <- "affiliation_non_determinee"
  un <- which(nb == 1L & !college_inconnu)
  sal <- salaire[k1[un]]
  # salaire manquant : hypothèse D03c de la ligne de l'affiliation (§ 5.9), valeur lue ici sans
  # refus ; refus de lecture différés, marqués dans `refus` : hypothèse D03c de comptes_sociaux
  # appliquée à la ligne pour un autre poste seulement (R2, declaration_manquante) ; collège absent
  # de la valeur lue (R1, plan_incomplet). Sans hypothèse D03c appliquée à la ligne (traitement X
  # conserver) : arrêt assiette_non_determinee (arrêt réel, non une garde)
  manque <- which(is.na(sal))
  h_d03c <- hypothese_vue(vue, "D03c", .REFERENTIEL_B2, "affiliations", k1[un][manque], poste)
  lue <- !is.na(h_d03c)
  autre <- !lue & !is.na(hypothese_vue(vue, "D03c", .REFERENTIEL_B2, "affiliations", k1[un][manque], poste,
                                       autre_poste = TRUE))
  d03c <- list(i = un[manque][lue], valeur = h_d03c[lue], college = af_college[k1[un][manque][lue]],
               ligne = af_id[k1[un][manque][lue]])
  res$arret[un[manque][!lue & !autre]] <- "assiette_non_determinee"
  r2 <- un[manque][autre]
  res$refus[r2] <- "declaration_manquante"
  res$refus_ligne[r2] <- af_id[k1[un][manque][autre]]
  res$d03c[d03c$i] <- TRUE
  res$assiette[un] <- sal
  res$assiette[d03c$i] <- vapply(seq_along(d03c$i), function(j) .salaire_d03c(d03c$valeur[j], d03c$college[j], poste, FALSE),
                                 0)
  r1 <- which(is.na(res$assiette[d03c$i]))
  res$refus[d03c$i[r1]] <- "plan_incomplet"
  res$refus_ligne[d03c$i[r1]] <- d03c$ligne[r1]
  res$refus_valeur[d03c$i[r1]] <- d03c$valeur[r1]
  res$refus_college[d03c$i[r1]] <- d03c$college[r1]
  res
}

# Capital reconstitué sous une structure familiale (spécification de B2, § 5.3 ;
# spécification de B5c, § 6.1 ; #414) : `assiette` x (`taux` + `majoration_conjoint` x taux_conjoint +
# `majoration_enfant` x nombre_enfants), vecteurs alignés ; une majoration absente (NA) vaut 0 ;
# `structure` : list(taux_conjoint, nombre_enfants), de longueur 1 (structure_familiale du poste, espérance,
# jugement d'expert) ou une valeur par assiette (famille connue). Seule écriture, lue par
# .reconstituer_capital() (P1, P2, tardifs, double effet) et par .capital_maintien_deces().
.capital_structure_familiale <- function(assiette, taux, majoration_conjoint, majoration_enfant, structure) {
  zero <- function(x) ifelse(is.na(x), 0, x)
  assiette * taux + assiette * (zero(majoration_conjoint) * structure$taux_conjoint + zero(majoration_enfant) * structure$nombre_enfants)
}

# Capital reconstitué des dossiers `ouvert` (spécification de B2, § 5.3) : `etats` (lignes de
# etats_a_date()) ; `parametres` : paramètres du poste (plan) ; `version` (identifiants) et `survenance`
# (Date), une valeur par dossier : version de la garantie dont le capital est lu et date du premier
# décès, quand elles ne sont pas celles du dossier (capital dû au second décès, .capital_second_deces() ;
# spécification de B6, § 4, #430) ; NULL (défaut) : version du dossier et date_entree_etat ;
# `famille_supposee` : TRUE pour des dossiers que l'on suppose ouverts, dont la famille en base n'est pas lue
# (.capital_unites_conjoint() ; spécification de B6b, § 3.3 et § 3.4).
# capital_forfaitaire s'il est
# présent ; sinon assiette (salaire_reference de l'affiliation retenue de l'assuré du sinistre
# sous le contrat et au collège de la garantie, erratum v1.0.10, dont [date_debut ; date_fin]
# contient la survenance) x
# taux_capital + majorations (affiliations exclues pour la famille « engagement »,
# vue$exclu$engagement$affiliations, hors du choix : une affiliation exclue ne couvre rien) :
# instruit, famille retenue rattachée au sinistre (un conjoint
# vivant à la survenance, de lien déclaré, ouvre majoration_conjoint ; chaque enfant vivant à la
# survenance d'âge inférieur à age_limite_enfant_majoration, ou a_naitre, ou handicape, ou né après
# la survenance, compté comme à naître à cette date, sans borne de délai et même décédé depuis
# (M1422, #435), ouvre majoration_enfant) ; non instruit, même famille, majoration par majoration (spécification
# de B6r, § 2 ; #447) : une présence est probante, une absence ne l'est pas ; un conjoint vivant à la
# survenance, quel que soit son lien, rend la première connue, un enfant compté la seconde ; sinon,
# taux_conjoint ou nombre_enfants de structure_familiale du plan (espérance, jugement d'expert) ; une
# majoration absente vaut 0. Salaire manquant d'une affiliation dont la ligne
# porte une hypothèse D03c placée (comptes_sociaux, poste `poste` ou `tous`) : salaire déclaré
# pour son collège (§ 5.9, option B ; forme de la valeur contrôlée au plan, erratum v1.0.21).
# Enfant vivant sans date de naissance, hors situation a_naitre ou handicape, dont la ligne porte
# une hypothèse D03a `regle` placée (comptes_sociaux, poste `poste` ou `tous` ; #100,
# spécification de B4b, § 2.1) : majoration_enfant x assiette x P_π(âge à date_entree_etat <
# age_limite_enfant_majoration), loi_age_enfant π du plan censurée au plus jeune enfant connu du
# sinistre (.ages_enfant_d03a()), naissance imputée survenance - a ans ; `d03a` vrai.
# Rend data.frame (capital, structure, arret, d03c, reconstitue, refus, refus_ligne,
# refus_valeur, refus_college, d03a) : `refus` : refus de lecture différé du dossier (§ 6.2, erratum
# v1.0.21, #108), jamais levé ici : declaration_manquante (R2 : salaire manquant, hypothèse D03c
# de comptes_sociaux appliquée à la ligne pour un autre poste seulement), plan_incomplet (R1 :
# collège de l'affiliation absent de la valeur lue), NA sinon ; le capital du dossier reste
# alors NA ; `refus_ligne` : affiliation en cause ; `refus_valeur`, `refus_college` : valeur
# lue et collège (R1) ; `structure` vrai si le dossier n'est pas instruit (famille non établie,
# jugement d'expert, même si la structure familiale du plan n'entre pas dans le montant, #447) ;
# `d03c` vrai si le salaire déclaré sous D03c entre dans le montant (source S1, § 5.8) ;
# `reconstitue` vrai si le capital est reconstitué (sans capital_forfaitaire : affiliations et
# famille lues ; lignes lues de la source S2, § 5.8) ;
# `arret` : motif d'arrêt du poste né du dossier (affiliation_non_determinee : aucune ou
# plusieurs affiliations de ce collège couvrent la survenance, ou collège inconnu de la
# garantie ou d'une affiliation de l'assuré au contrat couvrant la survenance ; parametre_non_determine : taux_capital et
# capital_forfaitaire absents, ou paramètre lu à plusieurs valeurs ou dont une ligne retenue
# est exclue pour engagement, erratum v1.0.7 ; assiette_non_determinee, arrêt réel et non une
# garde (erratum v1.0.21) : salaire de l'affiliation manquant sans hypothèse D03c du poste ou
# de `tous` appliquée à la ligne ; famille_non_determinee :
# dossier instruit dont une ligne de famille rattachée au sinistre est exclue pour engagement,
# ou dont un enfant vivant a un âge inconnu sans situation a_naitre ou handicape, erratum
# v1.0.6 (avant l'instruction, ces lignes ne sont pas probantes, sans arrêt, #447) ; un enfant né après la
# survenance n'est pas d'âge inconnu, #435, sauf si son décès précède sa naissance), NA sinon.
.reconstituer_capital <- function(vue, etats, parametres, conventions, poste, version = NULL, survenance = NULL,
                                  famille_supposee = FALSE) {
  n <- nrow(etats)
  if (!(is.null(version) || length(version) == n) || !(is.null(survenance) || length(survenance) == n)) {
    stop("erreur interne de provie : .reconstituer_capital() : `version` et `survenance` : une valeur par dossier", call. = FALSE)
  }
  res <- data.frame(capital = rep(NA_real_, n), structure = rep(FALSE, n), arret = rep(NA_character_, n),
                    d03c = rep(FALSE, n), reconstitue = rep(FALSE, n), refus = rep(NA_character_, n),
                    refus_ligne = rep(NA_character_, n), refus_valeur = rep(NA_character_, n),
                    refus_college = rep(NA_character_, n), d03a = rep(FALSE, n), stringsAsFactors = FALSE)
  if (n == 0L) return(res)
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  # clés appariées : une clé manquante ou vide ne s'apparie à rien (apparier_cles(), #158)
  i_dos <- apparier_cles(etats$id_dossier, vv("dossiers", "id_dossier"))
  gs <- if (is.null(version)) vv("dossiers", "id_garantie_souscrite")[i_dos] else version
  i_sin <- apparier_cles(etats$id_sinistre, vv("sinistres", "id_sinistre"))
  assure <- vv("sinistres", "id_assure")[i_sin]
  date_survenance <- if (is.null(survenance)) etats$date_entree_etat else survenance
  survenance <- as.numeric(date_survenance)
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
  # assiette (.assiette_affiliation(), seule recherche, lue aussi par le poste des rentes à
  # constituer) : arrêts affiliation_non_determinee et assiette_non_determinee, refus différés
  college <- vv("garanties_souscrites", "college")[apparier_cles(gs, vv("garanties_souscrites", "id_garantie_souscrite"))]
  aa <- .assiette_affiliation(vue, assure[a_calculer], contrat[a_calculer], college[a_calculer], survenance[a_calculer], poste)
  assiette <- rep(NA_real_, n)
  assiette[a_calculer] <- aa$assiette
  res$arret[a_calculer] <- aa$arret
  for (x in c("d03c", "refus", "refus_ligne", "refus_valeur", "refus_college")) res[[x]][a_calculer] <- aa[[x]]
  a_calculer <- a_calculer[is.na(res$arret[a_calculer])]
  if (length(a_calculer) == 0L) return(res)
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
  res$structure[a_calculer] <- !instruit[a_calculer]
  # majorations de chaque dossier : nombre de conjoints et d'enfants, d'abord ceux du plan
  taux_conjoint <- rep(parametres$structure_familiale$taux_conjoint, n)
  nombre_enfants <- rep(parametres$structure_familiale$nombre_enfants, n)
  # famille retenue rattachée au sinistre, jointure par id_sinistre ; instruit : lecture de
  # Kleene (erratum v1.0.6) : une ligne exclue pour engagement est inconnue (lien et âge), un
  # enfant vivant d'âge inconnu sans situation a_naitre ou handicape a une majoration inconnue ;
  # dans les deux cas, arrêt famille_non_determinee (jamais compté pour zéro). Un enfant né après
  # la survenance, sans âge à cette date (calculer_age() rend NA), n'est pas d'âge inconnu : il est
  # compté comme à naître (M1422, #435), sauf décès antérieur à sa naissance (dates incohérentes : âge
  # inconnu) ; naissance ou survenance inconnue : règle sans effet. La date de
  # naissance d'un conjoint n'est pas lue ; date_deces manquante : vivant. Non instruit (spécification
  # de B6r, § 2 ; #447) : une ligne exclue, un enfant d'âge inconnu ou une absence ne prouvent rien ; la
  # majoration que ne prouve aucune présence garde la valeur du plan.
  if (!famille_supposee) {
    ins <- a_calculer
    etabli <- instruit[ins]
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
    un_conjoint <- function(admis) tabulate(jj[!exclue & vivant & admis], nbins = length(ins)) > 0L
    conjoint <- un_conjoint(lien %in% parametres$liens_conjoint_majoration)
    enf <- !exclue & vivant & lien %in% "enfant"
    nai_enf <- vv("famille", "date_naissance")[k][enf]
    entree_enf <- date_survenance[ins][jj[enf]]
    age <- calculer_age(nai_enf, entree_enf, conventions$age)
    compte <- (age < parametres$age_limite_enfant_majoration) |
      vv("famille", "situation")[k][enf] %in% c("a_naitre", "handicape") |
      ((as.numeric(nai_enf) > surv[enf]) %in% TRUE & !((f_deces[enf] < as.numeric(nai_enf)) %in% TRUE))
    # enfant d'âge inconnu dont la ligne porte D03a `regle` (#100) : majoration en espérance sous
    # loi_age_enfant, censurée au plus jeune enfant connu du sinistre (naissance renseignée) ;
    # survenance inconnue : non imputée, famille non déterminée ; avant l'instruction, imputé seulement
    # à côté d'un enfant compté, qui rend la majoration connue
    certains <- tabulate(jj[enf][compte %in% TRUE], nbins = length(ins))
    enfants_connus <- etabli | certains > 0L
    nd <- which(is.na(compte) & enfants_connus[jj[enf]])
    h_d03a <- hypothese_vue(vue, "D03a", .REFERENTIEL_B2, "famille", k[enf][nd], poste, "date_naissance") %in% "regle" &
      !is.na(surv[enf][nd])
    p_d03a <- numeric(length(ins))
    for (m in nd[h_d03a]) {
      if (is.null(parametres$loi_age_enfant)) {
        stop("erreur interne de provie : .reconstituer_capital() : D03a sans loi_age_enfant (plan valid\u00e9)", call. = FALSE)
      }
      j <- jj[enf][m]
      surv_m <- structure(surv[enf][m], class = "Date")
      la <- .ages_enfant_d03a(parametres$loi_age_enfant, .borne_age_enfant(nai_enf[jj[enf] == j], surv_m))
      nai_a <- structure(naissance_imputee_d03a(surv_m, la$age), class = "Date")
      ok <- calculer_age(nai_a, rep(entree_enf[m], nrow(la)), conventions$age) < parametres$age_limite_enfant_majoration
      p_d03a[j] <- p_d03a[j] + sum(la$poids[ok %in% TRUE])
      res$d03a[ins[j]] <- TRUE
    }
    inconnu <- etabli & tabulate(c(jj[exclue], jj[enf][nd[!h_d03a]]), nbins = length(ins)) > 0L
    conjoint_connu <- etabli | un_conjoint(lien %in% LIENS_CONJOINTS)
    taux_conjoint[ins[conjoint_connu]] <- as.numeric(conjoint[conjoint_connu])
    nombre_enfants[ins[enfants_connus]] <- (certains + p_d03a)[enfants_connus]
    res$arret[ins[inconnu]] <- "famille_non_determinee"
    a_calculer <- ins[!inconnu]
  }
  k <- a_calculer
  res$capital[k] <- .capital_structure_familiale(assiette[k], taux$valeur[k], mc$valeur[k], me$valeur[k],
                                                 list(taux_conjoint = taux_conjoint[k], nombre_enfants = nombre_enfants[k]))
  res
}

# Capital des dossiers `etats` (lignes de etats_a_date()) (spécification de B2, § 5.3 ;
# spécification de B3b, § C.4, Q3 (a), M958) : `a_reconstituer` (logique, un par dossier, sans
# NA) désigne les dossiers dont le capital est reconstitué par .reconstituer_capital() (forfait,
# assiette avec famille réelle, ou dossier non instruit, #447) ; les autres prennent
# montant_en_vigueur. capital_deces_dossier() (P1, P2) passe les dossiers `ouvert` ; la composante
# cout_moyen y ajoute les dossiers `clos` sans montant en vigueur. Rend un data.frame, une ligne
# par dossier : capital, structure, d03c, reconstitue, arret, refus, refus_ligne, refus_valeur,
# refus_college, d03a (colonnes de .reconstituer_capital() ; FALSE ou NA pour un dossier qui n'est pas
# reconstitué). Seule lecture du capital d'un dossier pour P1, P2 et la composante cout_moyen ; le capital
# au second décès passe par .capital_second_deces().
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
                    refus_college = rep(NA_character_, n), d03a = rep(FALSE, n), stringsAsFactors = FALSE)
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
# par dossier (`d03c` : salaire déclaré sous D03c lu, source S1 du § 5.8 ; `d03a` : âge d'un
# enfant imputé sous D03a `regle`, source S1, #100 ; `reconstitue` :
# capital reconstitué, affiliations et famille lues, lignes lues de la source S2 ; `refus`,
# `refus_ligne`, `refus_valeur`, `refus_college` : refus de lecture différé de
# .reconstituer_capital(), NA pour un dossier qui n'est pas ouvert ; solde et montant NA). `capitaux` :
# capital de chaque dossier, aux colonnes de .capital_dossiers(), quand il n'est pas celui de P1 et P2
# (capitaux dus au second décès, .capitaux_second_deces() ; spécification de B6, § 8, #431) ; la
# revalorisation part toujours de date_entree_etat.
capital_deces_dossier <- function(vue, plan, etats, methode, parametres, prestations, poste, capitaux = NULL) {
  horizon <- .HORIZONS[[methode]]
  a <- vue$bilan$vue$date_arrete
  rv <- .revalorisation_plan(plan)
  conventions <- plan$conventions
  n <- nrow(etats)
  # capital des dossiers (.capital_dossiers(), seule lecture du capital de P1, de P2 et de la
  # composante cout_moyen) : seuls les dossiers `ouvert` sont reconstitués
  ouvert <- etats$etat_dossier == "ouvert"
  cap <- if (is.null(capitaux)) .capital_dossiers(vue, etats, ouvert, parametres, conventions, poste) else capitaux
  capital <- cap$capital
  structure_f <- cap$structure
  arret <- cap$arret
  d03c <- cap$d03c
  d03a <- cap$d03a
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
                    refus, d03a = d03a, stringsAsFactors = FALSE)
  # dossier à refus de lecture différé (R1, R2) : capital inconnu, ni solde ni montant
  ok <- which(is.na(arret) & is.na(refus$refus))
  if (length(ok) == 0L) return(res)
  taux_futur <- rv$taux_futur
  f <- function(debut, fin) facteur_revalorisation(debut, fin, rv$taux_par_annee, rv$prorata, conventions, a, taux_futur,
                                                    .CHEMIN_TAUX_CAPITAL)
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
  data.frame(cle = character(0), garantie = character(0), referentiel = character(0), poste = character(0),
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
# `population` : tables qui décident de la population du poste.
.exposition_refus_ligne <- function(vue, catalogue, plan, pa_tout, garantie, poste, ids, exposition, listees,
                                    population = .TABLES_POPULATION_ENGAGEMENT) {
  cle_poste <- paste(garantie, poste, sep = "/")
  candidates <- which(vapply(pa_tout$candidats, function(x) cle_poste %in% x, NA))
  if (arret_bilan_population(catalogue, vue$bilan, plan$postes, garantie, poste, population)) {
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
# (catalogue_garanties()), `garantie`, `poste` (branche du capital : sinistres_declares_non_regles ou
# capitaux_non_reclames de "deces", capitaux dus au second décès ; postes de rente : .engagement_rentes()). Rend list(cellules, dossiers, echeanciers, indicateurs) aux formes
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
# ligne R132_3_1 par année employée de .taux_legaux() ; la ligne methode_revalorisation_mixte
# (émise par l'appel de P1) ; une ligne depot_cdc_echu par dossier de P2 dont l'horizon de
# dépôt est échu à l'arrêté sous capital_revalorise_reglement (F = 1, aucune correction).
# Point d'appel de la famille (ADR 0014, point 10) : la branche est choisie par la méthode
# déclarée au plan pour le poste, par un switch() à branches explicites (ADR 0010, point 16) :
# méthodes du capital décès (.engagement_capital() ; P1, P2 et capitaux dus au second décès), méthodes des rentes
# en service (.engagement_rentes(), vap_rente et termes_echus_non_payes ; aucune garantie
# nommée), méthodes des rentes à constituer (.engagement_rentes_a_constituer(),
# vap_rente_reconstituee et ouverture_ponderee, poste à champs : méthode du champ
# famille_connue), méthode des indemnités journalières en cours (.engagement_indemnites(),
# vap_indemnites_journalieres ; spécification de B5, § 5), méthode de la provision d'invalidité en
# attente (.engagement_passage(), passage_pondere ; spécification de B5e, § 5), méthodes du maintien de
# la garantie décès pendant l'arrêt de travail (.engagement_maintien(), maintien_deces_decompose et
# temporaire_deces_arret ; spécification de B5c), méthodes du capital dû au second décès
# (.engagement_conjoint(), temporaire_deces_conjoint et deces_conjoint_non_connus ; spécification de B6), de ses dossiers à ouvrir
# (.engagement_a_ouvrir(), METHODES_OUVERTURE_CONJOINT, poste à champs puis poste sans champ ; spécification de B6b) ; toute autre méthode est une erreur interne
# (« méthode sans branche »).
calculer_engagement <- function(vue, plan, tables, catalogue, garantie, poste) {
  methode <- plan$postes[[garantie]][[poste]]$methode
  # poste à champs de la famille (rentes à constituer) : méthode du champ famille_connue, les deux
  # champs étant calculés par la même branche
  if (is.null(methode)) methode <- plan$postes[[garantie]][[poste]]$famille_connue$methode
  switch(if (is.character(methode) && length(methode) == 1L && !is.na(methode)) methode else "",
    capital_dossier = , capital_dossier_reglement = , capital_revalorise = , capital_revalorise_reglement =
      .engagement_capital(vue, plan, tables, catalogue, garantie, poste),
    vap_rente = , termes_echus_non_payes = .engagement_rentes(vue, plan, tables, catalogue, garantie, poste),
    vap_rente_reconstituee = , ouverture_ponderee = .engagement_rentes_a_constituer(vue, plan, tables, catalogue, garantie, poste),
    vap_indemnites_journalieres = .engagement_indemnites(vue, plan, tables, catalogue, garantie, poste),
    passage_pondere = .engagement_passage(vue, plan, tables, catalogue, garantie, poste),
    maintien_deces_decompose = , temporaire_deces_arret = .engagement_maintien(vue, plan, tables, catalogue, garantie, poste),
    temporaire_deces_conjoint = , deces_conjoint_non_connus = .engagement_conjoint(vue, plan, tables, catalogue, garantie, poste),
    temporaire_deces_conjoint_a_ouvrir = , seconds_deces_a_ouvrir = .engagement_a_ouvrir(vue, plan, tables, catalogue, garantie, poste),
    stop("erreur interne de provie : calculer_engagement() : m\u00e9thode sans branche (garantie ", garantie, ", poste ",
         poste, ")", call. = FALSE))
}

# Population de P1 ou de P2 (`poste`) et lignes lues par unité (corps de B2, inchangé), configuration de
# .engagement_capital() : `lues` : colonnes lues par le poste dans une table. Rend list(etats : lignes de
# etats_a_date(), dossiers clos compris ; non_reclame : partition de P2, NA si elle n'est pas déterminée ;
# unites : celles du poste ou de partition non déterminée ; ids_code_refuse ; sans_identifiant : un état sans
# identifiant de dossier ; lignes_lues (.lectures_dossiers()) ; exposition : leur liste de Kleene ; possibles :
# identifiants de ses unités ; invisibles (dossiers_garantie_invisible()) ; differees : tables évaluées après le
# calcul du capital ; indetermines : dossiers arrêtés sans calcul (aucun)).
.population_capital_deces <- function(vue, plan, garantie, poste, lues) {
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
  lectures <- .lectures_dossiers(vue, unites, ouvert & voie %in% "reconstitution", lues,
                                 list(etats = possibles, possible = vc$reconstitution_possible))
  list(etats = etats, non_reclame = non_reclame, unites = unites, ids_code_refuse = ids_code_refuse, sans_identifiant = non_apparie,
       lignes_lues = lectures, exposition = attr(lectures, "exposition"), possibles = possibles$id_dossier, invisibles = invisibles,
       differees = c("affiliations", "famille"), indetermines = character(0))
}

# Branche des méthodes du capital décès (corps de B2) : P1, P2, et capitaux dus au second décès
# (spécification de B6, § 8 ; #431), poste d'une garantie dont un poste admet une méthode de
# METHODES_DECES_CONJOINT de `garanties`. Seule la population les distingue, configuration du même calcul
# (.population_capital_deces(), .population_capital_conjoint()) ; pour ces capitaux : revalorisation depuis le
# second décès (date_entree_etat de la population), capital de .capitaux_second_deces(), paramètres et
# hypothèses du poste des engagements en cours (`poste_h`), délai de règlement du poste, dossiers à 0
# restitués (§ 7.2), lignes du § 7.3 (.indicateurs_capitaux_conjoint()).
.engagement_capital <- function(vue, plan, tables, catalogue, garantie, poste) {
  conjoint <- any(unlist(lapply(catalogue$postes$methodes[catalogue$postes$code_garantie == garantie], eclater_champ)) %in% METHODES_DECES_CONJOINT)
  if (!conjoint && (!identical(garantie, "deces") || !(poste %in% .POSTES_ENGAGEMENT))) {
    stop("erreur interne de provie : calculer_engagement() ne calcule que P1 et P2 de la garantie deces", call. = FALSE)
  }
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  declaration <- plan$postes[[garantie]][[poste]]
  methode <- declaration$methode
  poste_h <- if (conjoint) .poste_methode(catalogue, garantie, METHODES_DECES_CONJOINT[1L]) else poste
  parametres <- c(if (conjoint) plan$postes[[garantie]][[poste_h]]$parametres, declaration$parametres)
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
  cle_poste <- paste(garantie, poste, sep = "/")
  motif_bilan <- pa$motif_arret[pa$garantie == garantie & pa$poste == poste]
  arret_bilan <- length(motif_bilan) == 1L && !is.na(motif_bilan)
  # colonnes lues par le poste dans une table (colonnes_lues(), seule dérivation, partagée avec la
  # condition (1) de l'arrêt : même grain, #112) : champ `lues` des lignes lues de S2
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  # population et lignes lues par unité, construites avant tout retour (les arrêts du poste se
  # lisent ensuite dans l'ordre ci-dessous)
  a <- vue$bilan$vue$date_arrete
  tables_population <- if (conjoint) .TABLES_POPULATION_CONJOINT else .TABLES_POPULATION_ENGAGEMENT
  pop <- if (conjoint) {
    .population_capital_conjoint(vue, plan, catalogue, garantie, lues, arret_bilan &&
                                   arret_bilan_population(catalogue, vue$bilan, plan$postes, garantie, poste, tables_population))
  } else {
    .population_capital_deces(vue, plan, garantie, poste, lues)
  }
  etats <- pop$etats
  non_reclame <- pop$non_reclame
  unites <- pop$unites
  lectures <- pop$lignes_lues
  invisibles <- pop$invisibles
  differees <- pop$differees
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  # exposition du poste aux lignes de portée ligne (.exposition_refus_ligne()), évaluée ici, avant
  # tout retour ; seule la préséance des retours ci-dessous décide du motif et de l'identifiant
  expose <- .exposition_refus_ligne(vue, catalogue, plan, pa_tout, garantie, poste, pop$possibles, pop$exposition, listees,
                                    tables_population)
  # arrêt de poste lu sur le bilan (M239)
  if (arret_bilan) return(arreter(motif_bilan, NA_character_))
  # dossier de la population dont la garantie souscrite n'est pas retenue à l'arrêté (exception
  # de la règle 1 : garantie d'effet postérieur à l'arrêté, D10b, ou de contrat d'effet postérieur,
  # D11a, ou de visibilité non déterminée ; dossier non exclu pour engagement, ni à couverture
  # exclue ; spécification `donnees` v1.9, § 9.3 (1) et bloc « Erratum 1.9.2 », (i) et (vii),
  # M509, #83) : le poste lit les colonnes de la garantie, jamais lues sur une version non
  # retenue : arrêt parametre_non_determine, plus petit dossier en cause (tri radix, rendu ainsi
  # par dossiers_garantie_invisible(), seule implémentation)
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  if (pop$sans_identifiant) {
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
  if (!all(is.na(apparier_cles(unites$id_dossier, pop$ids_code_refuse)))) {
    stop("erreur interne de provie : calculer_engagement() : dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9",
         call. = FALSE)
  }
  # règle du porteur (IAD et décès d'un même assuré) : dossiers du poste et leur poids
  if (conjoint) {
    pop <- .population_capital_porteur(pop, vue, plan, catalogue, garantie, parametres, poste_h)
    etats <- pop$etats
    non_reclame <- pop$non_reclame
  }
  # partition non déterminée (Kleene : un critère connu vrai décide) : P1 et P2 arrêtés
  if (anyNA(non_reclame)) {
    return(arreter("parametre_non_determine", sort(as.character(etats$id_dossier[is.na(non_reclame)]), method = "radix")[1L]))
  }
  etats <- etats[if (poste == "capitaux_non_reclames") non_reclame else !non_reclame, , drop = FALSE]
  # dossiers clos du poste : hors du calcul ; restitués à 0 sous une hypothèse de la vue (S2)
  clos <- etats[etats$etat_dossier %in% "clos", , drop = FALSE]
  etats <- etats[!(etats$etat_dossier %in% "clos") & is.na(apparier_cles(etats$id_dossier, pop$indetermines)), , drop = FALSE]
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
  prestations <- which(vue$retenu$prestations & !vue$exclu$engagement$prestations)
  capitaux <- if (conjoint) {
    rang <- apparier_cles(etats$id_dossier, pop$suivi$id_dossier)
    .capitaux_second_deces(vue, etats, pop$suivi[rang, , drop = FALSE], garantie_capital_conjoint(catalogue, garantie), parametres, plan$conventions,
                           poste_h, membre_service = pop$iad$membre_service[rang])
  }
  calc <- capital_deces_dossier(vue, plan, etats, methode, parametres, prestations, poste_h, capitaux)
  # arrêt par une ligne refusée de portée ligne lue pour un capital reconstitué (affiliations et
  # famille, § 5.8 ; #72, #447), avant les arrêts nés du calcul. Mêmes
  # unités et même liste que l'arrêt ci-dessus : la partition est déterminée, les unités sont
  # les dossiers du poste ; un dossier clos n'est pas ouvert, il ne lit ni affiliations ni famille
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", nrow(unites),
                          Filter(function(l) l$table %in% differees, lectures),
                          unites$id_dossier, listees, differees)
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  # plus petit dossier arrêté (tri radix), avec son propre motif : l'identifiant et le motif publiés
  # ne dépendent pas de l'ordre des lignes (§ 6.2, « Identifiant publié », #176, m37)
  arret <- which(!is.na(calc$arret))
  if (length(arret) || length(pop$indetermines) || length(pop$arrets$ids)) {
    ids <- c(as.character(calc$id_dossier[arret]), pop$indetermines, pop$arrets$ids)
    motifs <- c(calc$arret[arret], rep("parametre_non_determine", length(pop$indetermines)), pop$arrets$motifs)
    # même dossier arrêté par le calcul et par la règle du porteur : premier motif de la liste
    j <- order(ids, match(motifs, .ARRETS_SECOND_DECES), method = "radix")[1L]
    return(arreter(motifs[j], ids[j]))
  }
  # refus de lecture R2 puis R1 de D03c (§ 5.9 et § 6.2, erratum v1.0.21, #108), levés ici, une
  # fois tous les arrêts du poste écartés (arrêts de portée ligne, appel différé compris, et
  # arrêts nés du calcul), avant R3
  .refuser_lecture_d03c(calc, poste_h)
  if (isTRUE(pop$sans_effet)) refuser_iad_absente(vue, "engagement", chemin_iad_conjoint(catalogue, garantie))
  # débordement d'un dossier lu sous D03c (refus de lecture R3, #113, option (a), § 5.9 et
  # § 6.2) : capital reconstitué, solde revalorisé ou montant non fini, levé ici, une fois tous
  # les arrêts du poste écartés ; avant valeur_actuelle_probable(), où un flux NaN (frais nuls
  # x montant infini) est une erreur brute (m32)
  .refuser_debordement_d03c(calc$id_dossier, calc$d03c, calc$capital, calc$solde, calc$montant, poste = poste_h)
  if (conjoint && !all(is.finite(c(calc$solde, calc$montant, frais * calc$montant)))) return(arreter("montant_non_fini", NA_character_))
  # invariant (spécification de B2, § 4.3) : aucun dossier valorisé à instruction inconnue par sa
  # partie de ligne ; une instruction tenue pour inconnue par D02a sous H (R10) n'est lue que pour
  # un capital reconstitué, arrêté plus haut (.reconstituer_capital())
  nd_instr <- is.na(etats$instruit) & !(dates_inconnues_vue(vue, "sinistres", "date_instruction")[i_s] %in% TRUE)
  if (any(nd_instr)) {
    stop("erreur interne de provie : dossier valoris\u00e9 \u00e0 instruction inconnue (", etats$id_dossier[nd_instr][1L],
         ")", call. = FALSE)
  }
  # codes des sources S1 (D03c, D03a) et S2 (hypothèses de la vue, hypotheses_vue_unites()) du
  # dossier, réunis (§ 5.8, #87) : statut et hypotheses_defaut de toute unité restituée. Liste
  # lue : celle de l'arrêt (`lectures`, unités `unites`) ; codes rendus dans l'ordre des
  # dossiers calculés puis des dossiers clos (`ordre`, rang de chacun dans `unites`)
  ordre <- apparier_cles(c(etats$id_dossier, clos$id_dossier), unites$id_dossier)
  if (anyNA(ordre) || length(ordre) + (if (conjoint) pop$hors_poste else 0L) != nrow(unites)) {
    stop("erreur interne de provie : calculer_engagement() : dossiers du poste hors des unit\u00e9s des lignes lues",
         call. = FALSE)
  }
  s2_de <- function(tables) {
    hypotheses_vue_unites(vue, .REFERENTIEL_B2, poste_h, "engagement", nrow(unites),
                          Filter(function(l) l$table %in% tables, lectures))[ordre]
  }
  s2 <- s2_de(unique(vapply(lectures, `[[`, "", "table")))
  codes <- joindre_codes(c("", "D03c")[1L + calc$d03c], c("", "D03a")[1L + calc$d03a], s2[seq_len(nrow(etats))],
                         if (conjoint) capitaux$codes else rep("", nrow(etats)))
  # unité sortie du calcul restituée à 0 seulement si une ligne qui décide du filtre de sortie
  # porte S2 (errata v1.0.18 et v1.0.19, constat M1, réserves R1, R3, R7 ; décision E18-1) :
  # dossier clos, une ligne d'evenements du dossier visible de type cloture_dossier ou
  # reouverture_dossier, ou invisible quel que soit son type ; solde au plus nul, une ligne de
  # prestations du dossier (ou le salaire déclaré sous D03c, S1, E16-5 ; ou l'âge d'un enfant imputé
  # sous D03a, S1, même règle, #100)
  i_clos <- nrow(etats) + seq_len(nrow(clos))
  ev_decide <- !vue$retenu$evenements |
    valeurs_vue(vue, "evenements", "type_evenement") %in% c("cloture_dossier", "reouverture_dossier")
  # lecture par id_dossier seule : un événement d'un autre dossier du sinistre ne décide pas de
  # la clôture (erratum v1.0.19, réserve R7) ; la lecture par id_sinistre reste celle du statut
  lect_ev <- lapply(Filter(function(l) l$table == "evenements" && identical(l$colonnes, "id_dossier"), lectures),
                    function(l) { l$admises <- ev_decide; l })
  garde_clos <- nzchar(hypotheses_vue_unites(vue, .REFERENTIEL_B2, poste_h, "engagement", nrow(unites), lect_ev)[ordre][i_clos])
  codes_clos <- s2[i_clos][garde_clos]
  clos <- clos[garde_clos, , drop = FALSE]
  sous_h <- nzchar(codes)
  sortie_h <- calc$d03c | calc$d03a | nzchar(s2_de("prestations")[seq_len(nrow(etats))])
  valorise <- which(calc$solde > 0 | ((sortie_h | conjoint) & !is.na(calc$solde)))
  nc <- nrow(clos)
  et <- etats[valorise, , drop = FALSE]
  cc <- calc[valorise, , drop = FALSE]
  cc$montant <- pmax(cc$montant, 0)
  nv <- length(valorise)
  # dossier clos restitué : les deux lignes de capital_dossier, de flux 0, probabilité 1, au
  # lendemain de l'arrêté (§ 5.3 ; erratum v1.0.18, réserve R2)
  ech <- .lignes_capital(c(cc$id_dossier, clos$id_dossier), c(as.numeric(cc$date_flux), rep(as.numeric(a) + 1, nc)), c(et$etat, clos$etat),
                         c(cc$montant, rep(0, nc)), frais, c(cc$issue, rep(1, nc)))
  vap <- valeur_actuelle_probable(ech, list(type = "aucune"), plan$conventions)
  montant <- vap$valeurs$valeur_actuelle[apparier_cles(cc$id_dossier, vap$valeurs$cle)]
  # poids de la règle du porteur, `plein` : montant sans elle
  plein <- montant
  poids <- if (conjoint) pop$iad$poids[apparier_cles(cc$id_dossier, pop$suivi$id_dossier)] else rep(1, nv)
  if (any(poids != 1)) {
    montant <- montant * poids
    poids_e <- poids[apparier_cles(vap$echeancier$cle, cc$id_dossier)]
    vap$echeancier <- .ponderer_lignes(vap$echeancier, ifelse(is.na(poids_e), 1, poids_e))
  }
  # montant restitué du dossier (frais compris) non fini sous D03c : même refus R3
  .refuser_debordement_d03c(cc$id_dossier, cc$d03c, montant, poste = poste_h)
  # total du poste par la somme commune (#190) : somme non finie (débordement de la somme de
  # dossiers finis, D03c compris, ou dossier déjà non fini hors D03c) : poste arrêté sous
  # `montant_non_fini`, sans identifiant, évalué en dernier, après R1 à R3 (spécification de B2,
  # § 6.2, erratum v1.0.26 ; M844, M847, M848)
  somme <- somme_montants(if (nv) montant else numeric(0))
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  reglement <- .HORIZONS[[methode]] != "arrete"
  # jugement_expert : méthode « règlement », dossier non instruit (#447), facteur d'issue, ou
  # valeur des sources S1 (salaire déclaré sous D03c, § 5.9) et S2 (hypothèse de la vue, #87)
  # du § 5.8 ; codes dans hypotheses_defaut (§ 5.3) ; capital dû au second décès : aussi un capital non
  # fixé, ou un second décès lu hors du dossier (spécification de B6, § 5.4)
  expert <- if (conjoint) capitaux$expert else rep(FALSE, nrow(etats))
  statut <- ifelse(reglement | cc$structure | cc$issue < 1 | poids < 1 | sous_h[valorise] | expert[valorise], "jugement_expert", "exact")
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
  echeanciers <- data.frame(cle = e$cle, garantie = rep(garantie, nrow(e)), referentiel = rep(.REFERENTIEL_B2, nrow(e)),
                            poste = rep(poste, nrow(e)), date = e$date, etat = e$etat, type_flux = e$type_flux, flux = e$flux,
                            probabilite = e$probabilite, actualisation = e$actualisation,
                            valeur_actuelle = e$valeur_actuelle, stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
  # indicateurs R132_3_1 : années employées par les facteurs du poste
  indicateurs <- rbind(indicateurs, .indicateurs_legale(vue, plan, tables, garantie, poste, .annees_employees(etats, calc, prestations, vue, a)))
  if (conjoint) {
    indicateurs <- rbind(.mention_second_deces(indicateurs, as.character(valeurs_vue(vue, "extraction", "type_organisme"))[1L]),
                         .indicateurs_capitaux_conjoint(vue, garantie, poste, dossiers, pop, capitaux, parametres, plan$conventions, poste_h,
                                                        plein[apparier_cles(etats$id_dossier, cc$id_dossier)]))
  }
  echus <- calc$id_dossier[calc$horizon_echu & calc$solde > 0]
  if (length(echus)) {
    indicateurs <- rbind(indicateurs, data.frame(regle = "depot_cdc_echu", poste = poste, garantie = garantie,
                                                 valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = TRUE,
                                                 detail = paste0("id_dossier=", echus, ";facteur_horizon=1"),
                                                 stringsAsFactors = FALSE))
  }
  # conjoint retenu désigné comme l'assuré décédé (#436)
  if (conjoint) {
    membres <- pop$suivi$id_membre[apparier_cles(dossiers$id_dossier, pop$suivi$id_dossier)]
    indicateurs <- rbind(indicateurs, .indicateurs_membre_assure(vue, poste, garantie, dossiers$id_dossier, dossiers$id_sinistre, membres))
  }
  rownames(indicateurs) <- NULL
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nv + nc, methode,
                  statut_methode, statut_le_plus_faible(c(statut, rep("jugement_expert", nc))), NA_character_)
  if (length(expose)) attr(cel, "refus_ligne") <- expose
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs)
}

# Échéancier d'un capital payé en une fois : par clé `cle`, une ligne capital_unique de flux `montant` et une ligne de
# frais, `frais` fois ce montant, à la date `date` (jours), d'état `etat` et de probabilité `probabilite`. Lu par
# .engagement_capital() et, pour un second décès connu sans dossier, par .engagement_a_ouvrir().
.lignes_capital <- function(cle, date, etat, montant, frais, probabilite) {
  data.frame(cle = rep(cle, each = 2L), date = structure(rep(as.numeric(date), each = 2L), class = "Date"), etat = rep(etat, each = 2L),
             type_flux = rep(c("capital_unique", "frais"), length(cle)), flux = as.vector(rbind(montant, frais * montant)),
             probabilite = rep(probabilite, each = 2L), stringsAsFactors = FALSE)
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

# Taux de la revalorisation légale contrôlés contre le minimum de R132-3-1, double nommé par année : taux_par_annee,
# complété de l'année qui suit celle de l'arrêté `a` au taux_futur quand il est déclaré et que facteur_revalorisation()
# l'emploie pour elle (année postérieure à la dernière déclarée). Aucune année au-delà : son minimum n'existe pas encore
# (spécification de B6r, § 4 ; #440). Seule écriture de ce complément.
.taux_legaux <- function(plan, a) {
  rv <- .revalorisation_plan(plan)
  taux <- rv$taux_par_annee
  suivante <- as.POSIXlt(a)$year + 1901L
  if (!is.null(rv$taux_futur) && all(as.integer(names(taux)) < suivante)) taux[[as.character(suivante)]] <- rv$taux_futur
  taux
}

# Lignes R132_3_1 du poste `poste` : une par année de .taux_legaux() parmi les années civiles employées `annees`, triées ;
# .indicateurs_vides() sans aucune. Lue par toutes les branches qui emploient la revalorisation légale.
.indicateurs_legale <- function(vue, plan, tables, garantie, poste, annees) {
  a <- vue$bilan$vue$date_arrete
  taux <- .taux_legaux(plan, a)
  annees <- sort(intersect(annees, as.integer(names(taux))))
  if (length(annees) == 0L) return(.indicateurs_vides())
  indicateur_r132_3_1(tables$serie_tme, annees, plan$tables$serie_tme$decalage_publication_mois, unname(taux[as.character(annees)]),
                      poste, garantie, as.character(valeurs_vue(vue, "extraction", "type_organisme"))[1L], a)
}

# Années civiles employées par les facteurs de revalorisation du poste : celles qui coupent
# (survenance, A], (règlement, A] des prestations capital des dossiers et (A, horizon] des
# méthodes « règlement » ; triées. .indicateurs_legale() les restreint à celles de .taux_legaux().
.annees_employees <- function(etats, calc, prestations, vue, a) {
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
  sort(unique(.parts_annuelles(structure(debuts, class = "Date"), structure(fins, class = "Date"), "exact_exact")$annee))
}

# --- Rentes en service : adaptateur et branche des rentes (ADR 0014, points 10, 21 à 29) -------

# Motifs d'arrêt d'une rente dans l'ordre de priorité de la spécification de B4, § B.10 : ceux
# de l'adaptateur, puis ceux du noyau (.ARRETS_VAP_RENTE).
.ARRETS_RENTE <- c("parametre_non_determine", "famille_non_determinee", .ARRETS_VAP_RENTE)
.REFERENTIEL_RENTE <- "comptes_sociaux"
# Configuration de la fin de charge (spécification de B4, § B.6 ; rente d'éducation, sans
# fonction propre à la garantie) : lue quand le flux rente_periodique de la garantie lit le
# paramètre PARAMETRE_FIN_CHARGE (flux.csv ; garantie_plusieurs_beneficiaires() de `garanties`) ; états payeurs du catalogue (etats.csv) de chaque
# état de fin de charge d'etat_fin_charge() de `donnees` (règle commune avec D07 (c)) : charge
# avant age_limite, poursuite d'études jusqu'au paramètre PARAMETRE_ETUDES de `donnees`,
# prolongation pour handicap sans limite d'âge. Valeurs de poursuite_etudes : `certaine` seule
# en B4 (service certain jusqu'à age_limite_etudes, E2.15).
.ETATS_FIN_CHARGE <- c(charge = "enfant_a_charge", etudes = "enfant_etudes", handicap = "enfant_handicape")
# Paramètre à paliers d'âge du montant d'une rente (spécification de B4, § B.3 et § B.6, QB5).
.PARAMETRE_TAUX_RENTE <- "taux_rente"
# Dimension catégorie d'un paramètre (parametres.csv, colonne `dimension`) : taux_rente de la rente
# d'invalidité, lu pour la catégorie en vigueur (spécification de B5b, § 5.2, point 4).
.DIMENSION_CATEGORIE <- "categorie_invalidite"
# Paramètre de la fin de service par l'âge d'un arrérage servi à l'assuré (flux.csv ; indemnités
# journalières, spécification de B5, § 5.3 ; rentes d'invalidité en service, spécification de B5b,
# § 5.2, point 3) : nom du paramètre lu par les deux adaptateurs (.engagement_indemnites() et
# .rentes_calcul()), dont la valeur passe à .date_fin_service().
.PARAMETRE_FIN_SERVICE <- "age_fin_service"
# Codes de `regle` des indicateurs de la branche des rentes d'un bénéficiaire assuré (rentes
# d'invalidité en service ; spécification de B5b, § 2.5, § 5.3 et § 5.6 ; erratum 0.1.5 (b) ;
# décision M1269 du mainteneur ; #377) : borne de la loi de maintien (information, une ligne par
# poste lecteur et par garantie souscrite des dossiers qui ont au moins une rente dans la population
# du § 5.3 ; erratum 0.1.6 du § 2.5 ; poste des rentes à constituer : garanties souscrites de ses
# unités, spécification de B5f, § 4.12), dossier sans rente en service non valorisé par le poste des
# rentes à constituer (signal, une ligne par dossier, émise par ce poste ; spécification de B5f,
# § 4.12, QB5f-16), sortie sans motif lue comme une sortie absorbante (jugement d'expert, une ligne
# par sinistre).
.REGLE_BORNE_MAINTIEN <- "borne_loi_maintien"
.REGLE_SANS_RENTE_EN_SERVICE <- "invalidite_sans_rente_en_service"
.REGLE_SORTIE_SANS_MOTIF <- "sortie_sans_motif"

# Dossiers « sans rente en service » (spécification de B5b, § 5.3, erratum 0.1.5 (b) ; spécification
# de B5f, § 4.2 et § 4.14) : pour chaque identifiant de `dossiers`, vrai si aucune rente de `rentes`
# (rentes_a_date()$rentes : rentes retenues, exclues comprises) n'est rattachée au dossier, ou si
# toutes celles qui le sont ont la classe non_ouvert (une classe non déterminée n'est pas
# non_ouvert). Seule définition, lue par la population des rentes à constituer d'un bénéficiaire
# assuré et par son indicateur .REGLE_SANS_RENTE_EN_SERVICE (.rentes_constituer_calcul()).
.sans_rente_en_service <- function(rentes, dossiers) {
  j <- apparier_cles(rentes$id_dossier, dossiers)
  # classes par dossier : split() sur les indices des dossiers (linéaire ; rentes sans dossier
  # écartées, ordre des rentes gardé dans chaque dossier)
  par_dossier <- split(rentes$classe, factor(j, levels = seq_along(dossiers)))
  vapply(par_dossier, function(x) length(x) == 0L || all(x %in% "non_ouvert"), NA, USE.NAMES = FALSE)
}

# Lignes d'indicateur .REGLE_BORNE_MAINTIEN (spécification de B5b, § 2.5, QB5b-3 (a)) du poste
# `poste` de la garantie `garantie` : pour chaque usage de nature maintien d'un état de `etats`
# (lois_garantie()) dont la table résolue (`tables`) porte origine$borne (format anc_600_2), une
# ligne par garantie souscrite de `gs` (dossiers du poste qui ont une rente dans la population)
# dont age_fin_service est connu (parametre_vue() : présent, non ambigu, non exclu, non refusé en
# portée ligne ; sinon la ligne n'est pas émise, l'unité étant arrêtée par l'adaptateur), garanties
# souscrites dans l'ordre des octets : valeur_regle = borne B, valeur_retenue = age_fin_service,
# depassement = age_fin_service > B, detail « usage=…;identifiant=…;id_garantie_souscrite=… ».
# Émise aussi quand le poste est arrêté.
.indicateurs_borne_maintien <- function(vue, tables, catalogue, garantie, etats, poste, gs) {
  lg <- lois_garantie(catalogue, garantie)
  usages <- unique(lg$usage[lg$etat %in% etats & lg$nature == "maintien"])
  gs <- sort(unique(gs[cle_renseignee(gs)]), method = "radix")
  lignes <- list(.indicateurs_vides())
  for (u in usages) {
    t <- tables[[u]]
    if (!inherits(t, "table_provie") || is.null(t$origine$borne) || length(gs) == 0L) next
    pf <- parametre_vue(vue, .PARAMETRE_FIN_SERVICE, gs, "engagement")
    k <- which(!is.na(pf$valeur) & !pf$ambigu & !pf$exclu & !pf$refuse)
    lignes[[length(lignes) + 1L]] <- .lignes_indicateurs_engagement(
      length(k), .REGLE_BORNE_MAINTIEN, poste, garantie, t$origine$borne, pf$valeur[k], pf$valeur[k] > t$origine$borne,
      paste0("usage=", u, ";identifiant=", t$identifiant, ";id_garantie_souscrite=", gs[k]))
  }
  x <- do.call(rbind, lignes)
  rownames(x) <- NULL
  x
}

# Date de fin de service par l'âge (spécification de B5b, § 5.2, point 3 ; G1) : date d'atteinte de
# l'âge `age` (années) par un assuré né le `naissance` (jours ou Date), sous la convention de l'axe
# `age` des lois (conventions$age, `conventions` : section du plan), non sous
# conventions$limite_age$age (règle des enfants, spécification de B4, § B.3) : le mélange des
# conventions lit la cellule « 63 » (spécification de B5b, § 5.4, mesure M2). Seule
# implémentation, lue par .engagement_indemnites() et par l'adaptateur des rentes en service
# (.rentes_calcul()) ; rend des jours (numérique), fin exclusive de la dernière tranche.
.date_fin_service <- function(naissance, age, conventions) {
  as.numeric(date_atteinte_age(structure(as.numeric(naissance), class = "Date"), age, conventions$age))
}

# Limite d'âge de la charge d'un enfant (spécification de B4, § B.6 ; spécification de B6, § 5.1 ; #430)
# de situation `situation` sous la garantie souscrite `gs` (identifiant), de prolongation_handicap `ph` :
# état d'etat_fin_charge() de `donnees` (règle de D07 (c)), age_limite, et age_limite_etudes pour un
# enfant en études si `lire_etudes`. Rend list(arret : prolongation inconnue d'un enfant handicapé,
# age_limite absent, ambigu, exclu ou refusé, ou age_limite_etudes ambigu, exclu ou refusé ; etat ; charge : age_limite, NA
# sous la prolongation pour handicap ; etudes : age_limite_etudes, NA s'il ne s'applique pas ; limite :
# âge où la charge finit, `etudes` à défaut `charge`). Seule écriture, lue par .rentes_calcul() et par
# .enfants_charge().
.limites_charge <- function(vue, gs, situation, ph, lire_etudes) {
  res <- list(arret = FALSE, etat = NA_character_, charge = NA_real_, etudes = NA_real_, limite = NA_real_)
  if (is.na(ph) && situation %in% SITUATION_HANDICAP) {
    res$arret <- TRUE
    return(res)
  }
  res$etat <- etat_fin_charge(situation, ph)
  if (res$etat == "handicap") return(res)
  p1 <- parametre_vue(vue, PARAMETRE_FIN_CHARGE, gs, "engagement")
  if (is.na(p1$valeur) || p1$ambigu || p1$exclu || p1$refuse) {
    res$arret <- TRUE
    return(res)
  }
  res$charge <- p1$valeur
  if (lire_etudes && res$etat == "etudes") {
    p2 <- parametre_vue(vue, PARAMETRE_ETUDES, gs, "engagement")
    if (p2$ambigu || p2$exclu || p2$refuse) {
      res$arret <- TRUE
      return(res)
    }
    res$etudes <- p2$valeur
  }
  res$limite <- if (is.na(res$etudes)) res$charge else res$etudes
  res
}

# Date (jours) d'atteinte d'une limite d'âge contractuelle `limite` (années) par une personne née le
# `naissance` (Date, vecteur), sous conventions$limite_age (règle et convention d'âge ; spécification de
# B4, § B.3, QB13) : fin exclusive, la veille est le dernier jour couvert. Seule écriture, lue par
# .rentes_calcul() (terme d'une rente temporaire, fin de charge) et par le capital au second décès (fin
# de charge, âge limite du conjoint ; spécification de B6, § 5.1, #430).
.date_limite_age <- function(naissance, limite, conventions) {
  la <- conventions$limite_age
  as.numeric(date_atteinte_age(naissance, age_limite_effectif(limite, la$regle), la$age))
}

# Vrai si la limite d'âge contractuelle `limite` (années, vecteur, NA : sans limite) dépasse, une fois
# rendue effective, le domaine de .date_limite_age() (AGE_MAXIMUM). Lue par le capital au second décès,
# qui tient une telle limite pour non déterminée, comme .population_p3() (#430).
.limite_age_excessive <- function(limite, conventions) {
  (age_limite_effectif(limite, conventions$limite_age$regle) > AGE_MAXIMUM) %in% TRUE
}

# Poste de la garantie `garantie` qui admet la méthode `methode` au catalogue (postes.csv) : un
# seul ; une autre configuration est une erreur interne.
.poste_methode <- function(catalogue, garantie, methode) {
  cp <- catalogue$postes[catalogue$postes$code_garantie == garantie, , drop = FALSE]
  admet <- vapply(seq_len(nrow(cp)), function(i) {
    any(methodes_poste(cp$methodes[i], cp$poste[i], "methodes", cp$composantes[i])$methode == methode)
  }, NA)
  if (sum(admet) != 1L) {
    stop("erreur interne de provie : garantie ", garantie, " : un poste de la m\u00e9thode ", methode, " attendu", call. = FALSE)
  }
  cp$poste[admet]
}

# Paliers d'âge du paramètre `nom` de la garantie souscrite `gs` (identifiant unique) dans la vue
# (spécification de B4, § B.3 et § B.6, QB5) : NULL si aucune ligne retenue du paramètre pour `gs`
# ne porte d'age_min (paramètre sans palier, lu par parametre_vue(), seule lecture d'une valeur
# unique) ; sinon data.frame (age_min, age_max, valeur) de ces lignes, une ligne sans age_min
# valant [0, 120] (convention du contrôle de chevauchement des paliers de `donnees`), d'attribut
# `non_determine` : une ligne d'age_max inconnu sous un age_min présent, ou de valeur inconnue (une
# colonne age_min, age_max ou valeur non numérique, refusée par le bilan, n'est pas lue). Les
# exclusions sont lues par parametre_vue() (champ `exclu`).
.paliers_parametre <- function(vue, nom, gs) {
  id <- valeurs_vue(vue, "parametres", "id_garantie_souscrite")
  k <- which(valeurs_vue(vue, "parametres", "parametre") %in% nom & cle_renseignee(id) & !is.na(apparier_cles(id, gs)))
  lire <- function(c1) {
    x <- valeurs_vue(vue, "parametres", c1)
    if (is.numeric(x)) as.numeric(x[k]) else rep(NA_real_, length(k))
  }
  amin <- lire("age_min")
  if (is.numeric(valeurs_vue(vue, "parametres", "age_min")) && all(is.na(amin))) return(NULL)
  amax <- lire("age_max")
  v <- lire("valeur")
  res <- data.frame(age_min = ifelse(is.na(amin), 0, amin), age_max = ifelse(is.na(amin), 120, amax), valeur = v)
  attr(res, "non_determine") <- anyNA(res$age_max) || anyNA(v) || !is.numeric(valeurs_vue(vue, "parametres", "age_min"))
  res
}

# Taux du palier de chaque âge de `age` (entiers, NA admis) sous les paliers `pal`
# (.paliers_parametre()) : valeur des lignes d'age_min <= âge <= age_max, NA si aucune ne le
# couvre ou si l'âge manque ; `ambigu` si des lignes de valeurs distinctes le couvrent (aucune
# n'est choisie) ; `palier` : « age_min-age_max » de la première ligne qui le couvre.
.taux_palier <- function(pal, age) {
  n <- length(age)
  res <- list(valeur = rep(NA_real_, n), ambigu = rep(FALSE, n), palier = rep(NA_character_, n))
  for (i in seq_len(n)) {
    if (is.na(age[i])) next
    k <- which(pal$age_min <= age[i] & age[i] <= pal$age_max)
    if (length(k) == 0L) next
    if (length(unique(pal$valeur[k])) > 1L) { res$ambigu[i] <- TRUE; next }
    res$valeur[i] <- pal$valeur[k[1L]]
    res$palier[i] <- paste0(pal$age_min[k[1L]], "-", pal$age_max[k[1L]])
  }
  res
}

# Lignes d'indicateur palier_non_enregistre (spécification de B4, § B.6) : `lignes`, liste de
# data.frame aux colonnes de .indicateurs_vides() plus cle et id_rente, triées par (cle, id_rente)
# en radix ; colonnes de .indicateurs_vides() seules.
.lignes_palier <- function(lignes) {
  x <- do.call(rbind, c(list(cbind(.indicateurs_vides(), cle = character(0), id_rente = character(0))), lignes))
  x <- x[order(x$cle, x$id_rente, method = "radix"), names(.indicateurs_vides()), drop = FALSE]
  rownames(x) <- NULL
  x
}

# Calcul commun des deux postes de rente d'une garantie (spécification de B4, § B.3, § B.5 à § B.10 ;
# ADR 0014, point 23 : deux postes, un échéancier) : adaptateur (population, données de chaque
# rente, hypothèses par défaut du § B.9, tranches de service : un état payeur, ou ceux de la fin de
# charge, configuration lue sur les paramètres du flux rente_periodique, et paliers d'âge de
# taux_rente lus selon le dictionnaire ; aucun nom de garantie), appel du noyau vap_rente()
# par groupe de sexe (une loi déclarée par sexe est résolue ici, avec sa déclaration hors_axes),
# arrêts, refus de lecture différés et indicateurs. `p_rente`, `p_echus` : postes de la garantie
# des méthodes vap_rente et termes_echus_non_payes ; les hypothèses sont lues pour `p_rente` ou
# `tous` (QB12). Rend list(arret, identifiant, expose, refus (fonction qui lève les refus de
# lecture différés, ou NULL), unites (data.frame : id_dossier, id_sinistre, etat, date_entree_etat,
# s2), rentes (data.frame par rente valorisée : id_rente, cle, valeur_futurs, valeur_echus,
# statut, codes_futurs, codes_echus, hors_axes_lu, id_membre), echeancier (noyau, trié), indicateurs
# (dont palier_non_enregistre, § B.6)).
# `second_moment` (#332 ; spécification de B5f, § 3.3) : TRUE ou FALSE, transmis au noyau ; sous
# TRUE, `rentes` reçoit après valeur_echus la colonne moment2_futurs, par rente après repli des
# sous-rentes (mélange D03a : Σ π(a) E[V_a²] ; rente vide : 0) ; un poids d'ouverture autre que 1
# est alors une erreur interne. Seul appelant qui le demande : .cout_moyen_rentes() (P7).
# `constituer` (poste des rentes à constituer, spécification de B4b, § 4.4 à § 4.6 ; NULL pour les
# rentes en service) : liste préparée par .rentes_constituer_calcul() (population, arrêts du poste
# et unités déjà établis) : `unites` (cle, id_sinistre), `rentes` (une ligne par bénéficiaire, aux
# colonnes de rentes_a_date()$rentes, plus ig : ligne de la version, debut_service, assiette,
# poids, fictif, f_lien, f_naissance, f_sexe, f_situation), `decl` (paramètres du champ
# famille_connue), `loi_fictif` (loi de l'âge de l'enfant fictif) ; bénéficiaire assuré
# (spécification de B5f, § 4) : `unites` porte aussi id_assure (assuré du sinistre), `decl` les
# paramètres du poste (méthode sans champ), `etats` l'automate (etats_a_date()) lu pour la
# population. Le corps du calcul par rente
# (version, fin de charge, paliers, tranches, noyau) est alors celui des rentes en service ; seuls
# changent le début (debut_service), le montant (toujours reconstitué, .montant_rente_reconstitue(),
# seule écriture : taux_rente x r$assiette, diminué pour le bénéficiaire assuré de la part de la
# sécurité sociale sous deduction_securite_sociale), le bénéficiaire fictif et la pondération (.ponderer_lignes()), la naissance
# substituée de l'enfant posthume (#299 : lendemain de l'arrêté, origine de survie, S4), les frais
# et le taux du poste, et les hypothèses lues pour `poste` ou `tous` ; ni unités rendues, ni
# indicateurs hors des lignes du noyau d'une garantie de la règle de 143-12 (hors axes ;
# spécification de B5f, § 4.12). Enfant posthume, rentes en service comme à constituer (#299) : début et palier de la
# date d'effet au plus tôt à la naissance retenue.
# Bénéficiaire assuré (rentes d'invalidité en service ; spécification de B5b, § 5.2 et § 5.3 ;
# #377), lu sur le catalogue (individu `assure` de l'état payeur) : naissance de l'assuré, état, date
# d'entrée et catégorie par l'automate (etats_a_date()), loi de maintien sur l'horloge des
# anciennetés, fin par age_fin_service (.date_fin_service()), taux_rente de la catégorie en
# vigueur, prorata_presence ; règle de 143-12 pour une garantie d'une famille de
# FAMILLES_ANC_143_12 (taux du tarif non lu, ni tarif_vie ni A132_1) ; même noyau, sans amendement.
.rentes_calcul <- function(vue, plan, tables, catalogue, garantie, poste, p_rente, p_echus, constituer = NULL,
                           second_moment = FALSE) {
  if (!(is.logical(second_moment) && length(second_moment) == 1L && !is.na(second_moment))) {
    stop("erreur interne de provie : .rentes_calcul() : `second_moment` : TRUE ou FALSE attendu", call. = FALSE)
  }
  a <- vue$bilan$vue$date_arrete
  conv <- plan$conventions
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  exclu <- vue$exclu$engagement
  res <- list(arret = NA_character_, identifiant = NA_character_, expose = integer(0), refus = NULL)
  p6 <- !is.null(constituer)
  # poste des hypothèses, du taux et des frais : rentes_en_service (QB12), ou le poste des rentes à
  # constituer
  p_hyp <- if (p6) poste else p_rente
  # bénéficiaire assuré (spécification de B5b, § 5.2, point 1 ; #377) : l'état payeur de l'arrérage
  # a l'individu `assure` (etats.csv) ; naissance lue dans `assures`, aucune ligne de `famille`,
  # date d'entrée dans l'état et catégorie lues sur l'automate de l'arrêt de travail
  # (etats_a_date()), présence au prorata des jours (point 6). Lu sur le catalogue, jamais sur un
  # nom de garantie
  etats_rp <- etats_payeurs(catalogue, garantie, "rente_periodique")
  ind_payeur <- catalogue$etats$individu[match(etats_rp, catalogue$etats$etat)]
  assure_payeur <- any(ind_payeur %in% "assure")
  if (assure_payeur && length(ind_payeur) != 1L) {
    stop("erreur interne de provie : .rentes_calcul() : b\u00e9n\u00e9ficiaire assur\u00e9 sous un seul \u00e9tat payeur des ",
         "rentes attendu (", garantie, ")", call. = FALSE)
  }
  # rentes à constituer d'un bénéficiaire assuré (spécification de B5f, § 4.14 : garde levée pour la
  # seule voie des rentes à constituer) : population, automate et assurés établis par
  # .rentes_constituer_calcul() ; aucune transposition des tardifs (.cout_moyen_rentes(), colonne
  # `decalage`) ni second moment, qu'aucun poste ne demande pour ce bénéficiaire
  if (assure_payeur && p6 && (is.null(constituer$etats) || !is.null(constituer$rentes[["decalage"]]) || second_moment)) {
    stop("erreur interne de provie : .rentes_calcul() : rentes \u00e0 constituer d'un b\u00e9n\u00e9ficiaire assur\u00e9 sans ",
         "automate transmis, transpos\u00e9es, ou avec second moment (", garantie, ")", call. = FALSE)
  }
  # règle de taux de 143-12 (spécification de B5b, § 5.2, point 5, QB5b-10) : garantie d'une famille
  # de FAMILLES_ANC_143_12 de `garanties` ; taux du tarif non lu, ni tarif_vie ni A132_1
  anc_143_12 <- catalogue$garanties$famille_garanties[catalogue$garanties$code_garantie == garantie] %in% FAMILLES_ANC_143_12
  # règle de présence (spécification de B5b, § 5.2, point 6, QB5b-11) : prorata_presence pour le
  # bénéficiaire assuré (constante .JOURS_PAR_AN, M1197), presence_debut_mois sinon (B4)
  presence <- if (assure_payeur) "prorata_presence" else "presence_debut_mois"
  dos_id <- vv("dossiers", "id_dossier")
  dos_gs <- vv("dossiers", "id_garantie_souscrite")
  gs_id <- vv("garanties_souscrites", "id_garantie_souscrite")
  gs_code <- vv("garanties_souscrites", "code_garantie")
  h <- function(motif, table, ligne, colonnes = NULL) {
    hypothese_vue(vue, motif, .REFERENTIEL_RENTE, table, ligne, p_hyp, colonnes)
  }
  arreter <- function(motif, identifiant) { res$arret <- motif; res$identifiant <- identifiant; res }
  if (p6) {
    u_id <- constituer$unites$cle
    u_sin <- constituer$unites$id_sinistre
    r <- constituer$rentes
    ra <- list(montants = data.frame(id_rente = character(0), date_effet = structure(numeric(0), class = "Date"),
                                     montant = numeric(0), stringsAsFactors = FALSE),
               paiements_sans_periode = data.frame(id_rente = character(0), ligne = integer(0),
                                                   date_reglement = structure(numeric(0), class = "Date"),
                                                   stringsAsFactors = FALSE))
    d06 <- rep(FALSE, nrow(r))
    hors_r <- rep(FALSE, nrow(r))
    n <- nrow(r)
    # bénéficiaire assuré : assuré du sinistre de chaque unité et automate, transmis (unités D03a
    # sous X déjà retirées de la population)
    if (assure_payeur) {
      u_as <- constituer$unites$id_assure
      ea <- constituer$etats
    }
  } else {
  # population (§ B.3) : rentes retenues de la vue, de dossier retenu de la garantie, non exclus
  # pour engagement, de couverture non exclue
  ra <- rentes_a_date(vue, "engagement")
  couverture <- garanties_couverture_exclue(vue, "engagement")
  # unités possibles : dossiers retenus, non exclus, de couverture non exclue, de la garantie ou
  # d'un code de garantie refusé (garanties_code_refuse(), lecture de Kleene comme P1 et P2)
  refuses <- gs_id[garanties_code_refuse(vue, "engagement")]
  code_d <- gs_code[apparier_cles(dos_gs, gs_id)]
  k_u <- which(vue$retenu$dossiers & !exclu$dossiers & is.na(apparier_cles(dos_gs, couverture)) &
                 cle_renseignee(dos_id) & ((code_d == garantie) %in% TRUE | !is.na(apparier_cles(dos_gs, refuses))))
  k_u <- k_u[order(dos_id[k_u], method = "radix")]
  u_id <- dos_id[k_u]
  u_sin <- vv("dossiers", "id_sinistre")[k_u]
  u_gs <- dos_gs[k_u]
  u_ct <- vv("garanties_souscrites", "id_contrat")[apparier_cles(u_gs, gs_id)]
  u_as <- vv("sinistres", "id_assure")[apparier_cles(u_sin, vv("sinistres", "id_sinistre"))]
  r <- ra$rentes
  r <- r[!is.na(apparier_cles(r$id_dossier, u_id)) & !exclu$rentes[r$ligne], , drop = FALSE]
  r <- r[(gs_code[apparier_cles(dos_gs[apparier_cles(r$id_dossier, dos_id)], gs_id)] == garantie) %in% TRUE, , drop = FALSE]
  # classe : service, suspension, ou extinction par un fin_service sous D06 `regle` (§ B.9) ;
  # rentes de la population (`dans`), appliquée après les arrêts
  d06 <- rep(FALSE, nrow(r))
  for (i in which(r$classe %in% "extinction")) {
    l <- r$ligne_classe[i]
    d06[i] <- (vv("evenements", "type_evenement")[l] %in% "fin_service") &&
      (vv("evenements", "motif")[l] %in% "deces_beneficiaire") && (h("D06", "evenements", l) %in% "regle")
  }
  dans <- is.na(r$classe) | r$evenement_exclu | r$non_eteinte %in% TRUE | d06
  # bénéficiaire assuré : rente hors de la population (D03a sous X, comme le poste des indemnités
  # journalières) : naissance de l'assuré du sinistre manquante et ligne de l'assuré exclue ; seule
  # définition, lue par la borne ci-dessous et par la boucle des rentes
  hors_r <- rep(FALSE, nrow(r))
  if (assure_payeur) {
    i_as_r <- apparier_cles(u_as[apparier_cles(r$id_dossier, u_id)], vv("assures", "id_assure"))
    hors_r <- !is.na(i_as_r) & is.na(vv("assures", "date_naissance")[i_as_r]) & exclu$assures[i_as_r] %in% TRUE
  }
  # borne de la loi de maintien (spécification de B5b, § 2.5, QB5b-3 (a)) : lignes rendues par le
  # poste rentes_en_service, arrêté compris (.engagement_rentes()), établies avant les arrêts ; une
  # par garantie souscrite des dossiers qui ont au moins une rente dans la population (§ 5.3), hors
  # des rentes hors de la population
  if (assure_payeur) {
    res$borne <- .indicateurs_borne_maintien(vue, tables, catalogue, garantie, etats_rp, p_rente,
                                             dos_gs[apparier_cles(r$id_dossier[dans & !hors_r], dos_id)])
  }
  r_unite <- apparier_cles(r$id_dossier, u_id)
  # lignes lues par unité (§ 5.8 de la spécification de B2) : lues par l'arrêt par unité (#72) et
  # par la détection S2 ; famille des membres des rentes de l'unité, assurés de son sinistre
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  lectures <- list(lecture_unites("dossiers", "id_dossier", u_id, lues = lues("dossiers")),
                   lecture_unites("sinistres", "id_sinistre", u_sin, lues = lues("sinistres")),
                   lecture_unites("evenements", "id_sinistre", u_sin, lues = lues("evenements")),
                   lecture_unites("evenements", "id_dossier", u_id, lues = lues("evenements")),
                   lecture_unites("prestations", "id_dossier", u_id, lues = lues("prestations")),
                   lecture_unites("rentes", "id_dossier", u_id, lues = lues("rentes")),
                   if (!assure_payeur) lecture_unites("famille", "id_membre", r$id_membre, unite = r_unite, lues = lues("famille")),
                   lecture_unites("assures", "id_assure", u_as, lues = lues("assures")),
                   lecture_unites("contrats", "id_contrat", u_ct, lues = lues("contrats")),
                   lecture_unites("garanties_souscrites", "id_garantie_souscrite", u_gs, s2 = FALSE),
                   lecture_unites("parametres", "id_garantie_souscrite", u_gs, s2 = FALSE))
  # bénéficiaire assuré : aucune ligne de famille lue (élément NULL retiré)
  lectures <- lectures[!vapply(lectures, is.null, NA)]
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  cle_poste <- paste(garantie, poste, sep = "/")
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", length(u_id), lectures, u_id, listees)
  res$expose <- ar$lignes
  motif_bilan <- pa_tout$postes$motif_arret[pa_tout$postes$garantie == garantie & pa_tout$postes$poste == poste]
  if (length(motif_bilan) == 1L && !is.na(motif_bilan)) return(arreter(motif_bilan, NA_character_))
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  if (!all(is.na(apparier_cles(u_gs, refuses)))) {
    stop("erreur interne de provie : .rentes_calcul() : dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9", call. = FALSE)
  }
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, p_rente, "engagement", length(u_id), lectures)
  r <- r[dans, , drop = FALSE]
  d06 <- d06[dans]
  hors_r <- hors_r[dans]
  n <- nrow(r)
  # bénéficiaire assuré (spécification de B5b, § 5.2, points 2 et 4 ; § 5.3) : état du sinistre à
  # l'arrêté, date d'entrée dans l'état et catégorie en vigueur par l'automate de l'arrêt de travail
  # (etats_a_date(), seul automate ; un changement_categorie ne change pas la date d'entrée) ;
  # cause sortie_sans_motif de l'automate (état non déterminé, date d'entrée : effet de la sortie)
  # lue comme une sortie absorbante (décision M1269 du mainteneur) ; les dossiers de la garantie
  # sans rente en service ne sont pas signalés ici : l'indicateur .REGLE_SANS_RENTE_EN_SERVICE est
  # émis par le poste des rentes à constituer (spécification de B5f, § 4.12, QB5f-16 ;
  # .rentes_constituer_calcul()) ; son émission par le poste rentes_en_service est retirée (rang 3b)
  if (assure_payeur) ea <- etats_a_date(vue, garantie, "engagement")
  }
  # bénéficiaire assuré, rentes en service comme à constituer (automate lu par
  # .rentes_constituer_calcul() pour sa population, transmis) : état à l'arrêté, date d'entrée,
  # catégorie en vigueur et cause sortie_sans_motif de chaque rente
  if (assure_payeur) {
    j_ea <- apparier_cles(r$id_dossier, ea$id_dossier)
    etat_a <- ea$etat[j_ea]
    entree_a <- as.numeric(ea$date_entree_etat)[j_ea]
    categorie_a <- ea$categorie_invalidite[j_ea]
    # événement qui a fixé la catégorie (hypothèse D03e, catégorie manquante)
    ligne_cat_a <- attr(ea, "lignes_categorie")[j_ea]
    nd_ea <- attr(ea, "etats_non_determines")
    ssm_a <- !is.na(apparier_cles(r$id_dossier, nd_ea$id_dossier[nd_ea$cause == "sortie_sans_motif"]))
  }
  # états payeurs de l'arrérage (un seul, ou ceux de la fin de charge, § B.6, configuration lue sur
  # les paramètres du flux, flux.csv) et lois de sortie de ces états (lois_garantie(), seule
  # dérivation, point 13)
  etats <- etats_payeurs(catalogue, garantie, "rente_periodique")
  # un seul flux rente_periodique par garantie de rente (flux.csv) : ses paramètres configurent
  # l'arrérage unique de la rente
  params_flux <- catalogue$flux$parametres[catalogue$flux$code_garantie == garantie &
                                             catalogue$flux$type_flux == "rente_periodique"]
  if (length(params_flux) != 1L) {
    stop("erreur interne de provie : .rentes_calcul() : ", length(params_flux), " flux rente_periodique pour ", garantie,
         " (un seul attendu)", call. = FALSE)
  }
  params_flux <- eclater_champ(params_flux)
  fin_charge <- garantie_plusieurs_beneficiaires(catalogue, garantie)
  if (if (fin_charge) !setequal(etats, .ETATS_FIN_CHARGE) else length(etats) != 1L) {
    stop("erreur interne de provie : .rentes_calcul() : \u00e9tats payeurs de l'arr\u00e9rage inattendus (", garantie, ")",
         call. = FALSE)
  }
  lg <- lois_garantie(catalogue, garantie)
  # une loi par usage et par état payeur (loi non décomposée, plusieurs transitions d'un usage :
  # ADR 0014, point 19, précision 2 ; causes_multiples lu sur toutes ses lignes) : vaut pour toute
  # garantie de rente (une loi à plusieurs causes n'est appliquée qu'une fois au noyau)
  lg <- lg[lg$etat %in% etats & !duplicated(paste(lg$etat, lg$usage, sep = "\r")), , drop = FALSE]
  par_sexe <- vapply(lg$usage, function(u) is.list(plan$tables[[u]]) && setequal(names(plan$tables[[u]]), c("F", "M")),
                     NA, USE.NAMES = FALSE)
  # lois déclarées (une absence déclarée, `aucun`, n'est pas lue)
  declaree <- !vapply(lg$usage, function(u) identical(plan$tables[[u]], "aucun"), NA, USE.NAMES = FALSE)
  decl <- if (p6) constituer$decl else plan$postes[[garantie]][[p_rente]]$parametres
  # taux_rente à paliers d'âge si le dictionnaire lui donne la dimension age_min (parametres.csv) ;
  # par catégorie d'invalidité s'il lui donne la dimension categorie_invalidite (spécification de
  # B5b, § 5.2, point 4)
  a_paliers <- "age_min" %in% dimensions_parametre(vue, garantie, .PARAMETRE_TAUX_RENTE)
  a_categorie <- .DIMENSION_CATEGORIE %in% dimensions_parametre(vue, garantie, .PARAMETRE_TAUX_RENTE)
  # paliers d'âge et catégorie à la fois : .paliers_parametre() ne lit pas la catégorie (aucune
  # garantie du dictionnaire ne porte les deux dimensions) ; erreur interne
  if (a_paliers && a_categorie) {
    stop("erreur interne de provie : .rentes_calcul() : taux_rente \u00e0 paliers d'\u00e2ge et par cat\u00e9gorie (", garantie,
         ") : paliers lus sans la cat\u00e9gorie", call. = FALSE)
  }
  # bénéficiaire assuré et paliers d'âge (constat CR2 de la revue finale de #392) : la déduction de
  # la sécurité sociale ne se compose pas avec le rapport des paliers (aucune garantie de bénéficiaire
  # assuré du dictionnaire ne porte la dimension age_min) ; erreur interne
  if (assure_payeur && a_paliers) {
    stop("erreur interne de provie : .rentes_calcul() : taux_rente \u00e0 paliers d'\u00e2ge pour un b\u00e9n\u00e9ficiaire assur\u00e9 : ",
         "la d\u00e9duction de la s\u00e9curit\u00e9 sociale ne se compose pas avec le rapport des paliers (", garantie, ")",
         call. = FALSE)
  }
  fin_etudes <- fin_charge && any(params_flux == PARAMETRE_ETUDES)
  if (fin_etudes && !identical(decl$poursuite_etudes, "certaine")) {
    stop("erreur interne de provie : .rentes_calcul() : poursuite_etudes ", format(decl$poursuite_etudes),
         " sans branche de calcul (plan valid\u00e9)", call. = FALSE)
  }
  taux_plan <- plan$taux[[garantie]][[p_hyp]][[.REFERENTIEL_RENTE]]
  # début de la fenêtre d'historique (extraction, une ligne) : borne le premier mois non payé
  # d'une rente sans paiement visible (§ B.3, Q1 (a))
  debut_hist <- as.numeric(vv("extraction", "debut_historique"))[1L]
  # rente d'un enfant sans date de naissance sous D03a `regle`, sous une fin de charge (#100 ;
  # spécification de B4b, § 2.1, QB4b-4 (a)) : mélange exact, une sous-rente par âge imputé a du
  # support de loi_age_enfant censuré au plus jeune enfant connu du sinistre (.ages_enfant_d03a()),
  # naissance survenance - a ans, poids π(a) appliqué aux lignes après le noyau
  # (.ponderer_lignes()) ; sous-rentes repliées sur leur rente avant la sortie. Ligne exclue,
  # survenance inconnue ou autre lien : non dupliquée (arrêts de la boucle). `r0` : rentes de la
  # population ; `src` : rente de chaque sous-rente ; `id_calc` : identifiant passé au noyau.
  i_fam <- apparier_cles(r$id_membre, vv("famille", "id_membre"))
  r0 <- r
  src <- seq_len(n)
  age_imp <- rep(NA_integer_, n)
  poids <- rep(1, n)
  if (fin_charge && n > 0L) {
    f_sin <- vv("famille", "id_sinistre")
    f_nai <- vv("famille", "date_naissance")
    f_deces <- as.numeric(vv("famille", "date_deces"))
    sin_r <- u_sin[apparier_cles(r$id_dossier, u_id)]
    surv_r <- vv("sinistres", "date_survenance")[apparier_cles(sin_r, vv("sinistres", "id_sinistre"))]
    cand <- which(!is.na(i_fam) & !is.na(surv_r))
    cand <- cand[!exclu$famille[i_fam[cand]] & vv("famille", "lien")[i_fam[cand]] %in% "enfant" & is.na(f_nai[i_fam[cand]])]
    cand <- cand[h("D03a", "famille", i_fam[cand], "date_naissance") %in% "regle"]
    if (length(cand) && is.null(decl$loi_age_enfant)) {
      stop("erreur interne de provie : .rentes_calcul() : D03a sans loi_age_enfant (plan valid\u00e9)", call. = FALSE)
    }
    supports <- vector("list", n)
    for (i in cand) {
      s_i <- surv_r[i]
      # enfants connus du sinistre vivants à la survenance : date_deces manquante, ou postérieure ou
      # égale à la survenance (spécification de B4b, erratum 1.0.2)
      autres <- which(cle_renseignee(f_sin) & f_sin == sin_r[i] & vv("famille", "lien") %in% "enfant" & !exclu$famille &
                        !is.na(f_nai) & (is.na(f_deces) | f_deces >= as.numeric(s_i)))
      supports[[i]] <- .ages_enfant_d03a(decl$loi_age_enfant, .borne_age_enfant(f_nai[autres], s_i))
    }
    # enfant fictif de la structure familiale par défaut (rentes à constituer, ouverture_ponderee ;
    # spécification de B4b, § 4.5) : âge selon la loi de la structure, sans borne faute d'enfant
    # connu ; même mélange exact
    if (p6) {
      for (i in which(r$fictif & r$f_lien %in% "enfant" & !is.na(surv_r))) {
        supports[[i]] <- .ages_enfant_d03a(constituer$loi_fictif, NA_integer_)
      }
    }
    k <- lengths(lapply(supports, function(x) if (is.null(x)) 1L else x$age))
    src <- rep(seq_len(n), k)
    age_imp <- unlist(lapply(seq_len(n), function(i) if (is.null(supports[[i]])) NA_integer_ else supports[[i]]$age))
    poids <- unlist(lapply(seq_len(n), function(i) if (is.null(supports[[i]])) 1 else supports[[i]]$poids))
    r <- r[src, , drop = FALSE]
    rownames(r) <- NULL
    d06 <- d06[src]
    hors_r <- hors_r[src]
    i_fam <- i_fam[src]
    n <- length(src)
  }
  # poids d'ouverture de l'unité (rentes à constituer, § 4.5 et § 4.6), multiplié par π(a)
  if (p6) poids <- poids * r$poids
  # garde du second moment (#332 ; spécification de B5f, § 3.3) : le mélange Σ π E[V²] n'est valide
  # que sous des poids de probabilité ; un poids d'ouverture autre que 1 (nombre moyen τ
  # d'ouverture_ponderee, poids d'une unité des rentes à constituer) ne l'est pas
  if (second_moment && p6 && !all(r$poids %in% 1)) {
    stop("erreur interne de provie : .rentes_calcul() : second moment demand\u00e9 sous un poids d'ouverture autre que 1 ",
         "(poids qui n'est pas une probabilit\u00e9)", call. = FALSE)
  }
  id_calc <- ifelse(is.na(age_imp), r$id_rente, paste0(r$id_rente, "\r", sprintf("%02d", age_imp)))
  # données de chaque rente (§ B.3, § B.5, § B.6, § B.9)
  arret <- rep(NA_character_, n)
  codes_f <- rep("", n)
  codes_e <- rep("", n)
  sexe <- rep(NA_character_, n)
  # sexe lu (une loi d'un état payeur de la rente est déclarée par sexe) ; rangs des tranches d'un
  # âge qu'aucun palier ne couvre (§ B.6, montant inconnu, valorisées à 0 puis contrôlées) ;
  # lignes palier_non_enregistre (§ B.6)
  lit_sexe <- rep(FALSE, n)
  # enfant posthume (#299) ; naissance substituée (lendemain de l'arrêté, rentes à constituer, S4)
  posthume <- rep(FALSE, n)
  substituee <- rep(FALSE, n)
  # survenance du sinistre de l'unité de chaque rente (enfant posthume, #299)
  surv_u <- vv("sinistres", "date_survenance")[apparier_cles(u_sin[apparier_cles(r$id_dossier, u_id)], vv("sinistres", "id_sinistre"))]
  non_couvert <- vector("list", n)
  ind_palier <- list()
  refus_d03b_dm <- character(0)
  refus_d03b_pi <- character(0)
  refus_d03h <- character(0)
  tranches <- vector("list", n)
  taux_r <- rep(NA_real_, n)
  fin_contrat <- structure(rep(NA_real_, n), class = "Date")
  vide <- rep(FALSE, n)
  # bénéficiaire assuré : naissance manquante sous D03a `regle` sans age_entree_d03a (rente en
  # attente, refus de lecture R1, #356) ; contrat individuel terminé (#368 : rente concernée,
  # contrat, hypothèse lue, attente de l'entrée) ; statut abaissé à jugement_expert (#368 ;
  # sortie_sans_motif, M1269) ; sortie sans motif lue comme une sortie absorbante (M1269)
  # rentes à constituer d'un bénéficiaire assuré (spécification de B5f, § 4.5, § 4.11, § 6 ;
  # QB5f-8 (a), QB5f-9 (a)) : age_entree_d03a lu sur le poste des rentes en service (un âge à l'entrée
  # en invalidité ; refus R1 sur son chemin) ; part de la sécurité sociale sous
  # deduction_securite_sociale de la version du dossier, paramètre du poste, absente : rente en
  # attente (refus de lecture R1 après les arrêts)
  age_d03a <- .age_entree_d03a(if (p6 && assure_payeur) plan$postes[[garantie]][[p_rente]]$parametres else decl)
  attente_d03a <- rep(FALSE, n)
  attente_ss <- rep(FALSE, n)
  contrat_r <- rep(NA_character_, n)
  cit <- rep(FALSE, n)
  hyp_cit <- rep(NA_character_, n)
  attente_cit <- rep(FALSE, n)
  jugement <- rep(FALSE, n)
  ssm <- rep(FALSE, n)
  info_gs <- data.frame(id_garantie_souscrite = character(0), id_contrat = character(0), tarif = numeric(0),
                        d03h = logical(0), stringsAsFactors = FALSE)
  ajouter <- function(x, code) joindre_codes(x, code)
  for (i in seq_len(n)) {
    if (is.na(r$classe[i]) || r$evenement_exclu[i]) { arret[i] <- "parametre_non_determine"; next }
    # bénéficiaire fictif (rentes à constituer, famille_inconnue) : aucune ligne de famille
    fict <- p6 && r$fictif[i]
    ig <- if (p6) r$ig[i] else apparier_cles(dos_gs[apparier_cles(r$id_dossier[i], dos_id)], gs_id)
    periodicite <- vv("garanties_souscrites", "periodicite_prestation")[ig]
    terme <- vv("garanties_souscrites", "terme_prestation")[ig]
    if (!(periodicite %in% names(MOIS_PERIODE_COTISATION)) || !(terme %in% .TERMES_RENTE)) {
      arret[i] <- "parametre_non_determine"
      next
    }
    # contrat : date de fin connue à l'arrêté (partie de fin non déterminée : arrêt)
    ic <- apparier_cles(vv("garanties_souscrites", "id_contrat")[ig], vv("contrats", "id_contrat"))
    if (is.na(ic) || is.na(vue$parties$contrats[ic])) { arret[i] <- "parametre_non_determine"; next }
    fin_contrat[i] <- vv("contrats", "date_fin")[ic]
    contrat_r[i] <- vv("contrats", "id_contrat")[ic]
    # bénéficiaire assuré (spécification de B5b, § 5.2, point 2 ; § 5.3) : état du sinistre à
    # l'arrêté par l'automate ; état payeur : date d'entrée dans l'état (origine de l'ancienneté de la
    # loi de maintien) ; état absorbant (clos, deces, retraite) alors que la rente est en service : la
    # tranche finit à la sortie (date d'entrée de cet état, au plus l'arrêté : termes échus seuls,
    # aucune loi lue) ; cause sortie_sans_motif (état d'arrivée inconnu parmi les états absorbants) :
    # sortie absorbante à sa date, jugement_expert, ligne d'indicateur (décision M1269 du mainteneur) ;
    # autre état, état ou date non déterminés : arrêt
    entree <- NA_real_
    sortie <- NA_real_
    if (assure_payeur) {
      if (is.na(etat_a[i]) && ssm_a[i] && !is.na(entree_a[i])) {
        ssm[i] <- TRUE
        jugement[i] <- TRUE
        sortie <- entree_a[i]
        entree <- sortie
      } else if (is.na(etat_a[i]) || is.na(entree_a[i])) {
        arret[i] <- "parametre_non_determine"
        next
      } else if (etat_a[i] %in% etats_rp) {
        entree <- entree_a[i]
      } else if (catalogue$etats$absorbant[match(etat_a[i], catalogue$etats$etat)] %in% TRUE) {
        sortie <- entree_a[i]
        entree <- sortie
      } else {
        arret[i] <- "parametre_non_determine"
        next
      }
    }
    # fin déterministe par age_terme (rente temporaire, § B.5 ; QB13)
    limite <- NA_real_
    if (any(params_flux == "age_terme")) {
      type_rc <- vv("garanties_souscrites", "type_rente_conjoint")[ig]
      if (is.na(type_rc)) { arret[i] <- "parametre_non_determine"; next }
      if (type_rc == "temporaire") {
        pv <- parametre_vue(vue, "age_terme", gs_id[ig], "engagement")
        if (is.na(pv$valeur) || pv$ambigu || pv$exclu) { arret[i] <- "parametre_non_determine"; next }
        limite <- pv$valeur
      }
    }
    # taux_rente, lu pour toute rente (§ B.3 ; § B.22, M1080) : exclu, arrêt ; sans palier d'âge,
    # absent ou ambigu, arrêt ; à paliers d'âge (§ B.6 ; paramètre de dimension age_min au
    # dictionnaire et lignes de la version à age_min), paliers lus par .paliers_parametre(), un
    # palier non déterminé arrête. Le montant du mois est celui de
    # l'événement en vigueur multiplié par le rapport des taux du palier du mois et de celui de
    # l'événement (§ B.6), égal à 1 sans palier : le taux unique n'entre pas dans le montant.
    # À dimension categorie_invalidite (spécification de B5b, § 5.2, point 4) : lu pour la catégorie
    # en vigueur à l'arrêté (automate ; manquante, arrêt) ; absent, ambigu ou exclu, arrêt ; le
    # montant reste celui des événements de la rente (rapport des taux 1, aucun changement de
    # catégorie futur). Sinistre sorti de l'état payeur (termes échus seuls) : aucune catégorie en
    # vigueur, taux non lu
    if (a_categorie && !assure_payeur) {
      stop("erreur interne de provie : .rentes_calcul() : taux_rente par cat\u00e9gorie sans b\u00e9n\u00e9ficiaire assur\u00e9 (",
           garantie, ")", call. = FALSE)
    }
    lire_taux <- !(a_categorie && !is.na(sortie))
    # catégorie manquante sur l'événement qui l'a fixée : hypothèse D03e (spécification de B5b,
    # § 5.2, point 4 ; traitement H seul, defauts.csv) : catégorie déclarée, code D03e (statut
    # jugement_expert) ; sans hypothèse, arrêt
    categorie_i <- if (assure_payeur) categorie_a[i] else NA_character_
    if (a_categorie && lire_taux && is.na(categorie_i) && !is.na(ligne_cat_a[i])) {
      categorie_i <- h("D03e", "evenements", ligne_cat_a[i], "categorie_invalidite")
      if (!is.na(categorie_i)) {
        codes_f[i] <- ajouter(codes_f[i], "D03e")
        codes_e[i] <- ajouter(codes_e[i], "D03e")
      }
    }
    if (a_categorie && lire_taux && is.na(categorie_i)) { arret[i] <- "parametre_non_determine"; next }
    pt <- parametre_vue(vue, .PARAMETRE_TAUX_RENTE, gs_id[ig], "engagement", categorie = if (a_categorie && lire_taux) categorie_i)
    pal <- if (a_paliers) .paliers_parametre(vue, .PARAMETRE_TAUX_RENTE, gs_id[ig])
    if (lire_taux && (pt$exclu || (if (is.null(pal)) is.na(pt$valeur) || pt$ambigu else attr(pal, "non_determine")))) {
      arret[i] <- "parametre_non_determine"
      next
    }
    # bénéficiaire : ligne valable de famille à l'arrêté, non exclue ; bénéficiaire assuré : aucune
    # ligne de famille (spécification de B5b, § 5.2, point 1)
    f <- i_fam[i]
    if (!fict && !assure_payeur && (is.na(f) || exclu$famille[f])) { arret[i] <- "famille_non_determinee"; next }
    lien <- if (fict) r$f_lien[i] else if (assure_payeur) NA_character_ else vv("famille", "lien")[f]
    conjoint <- lien %in% LIENS_CONJOINTS
    # fin de charge (§ B.6 ; .limites_charge()) : état d'etat_fin_charge() de `donnees` (règle de D07 (c) ; situation
    # manquante lue « autre », M2 (a)) : prolongation pour handicap (état handicapé dès l'arrêté,
    # sans fin déterministe), poursuite d'études certaine jusqu'à age_limite_etudes (enfant
    # scolarisé ou apprenti, si le paramètre existe), sinon charge jusqu'à age_limite ; une
    # prolongation inconnue n'arrête que pour un enfant handicapé, age_limite_etudes ambigu ou
    # exclu que pour un enfant en études (comme D07 (c))
    etat_r <- etats
    etudes <- FALSE
    l_charge <- NA_real_
    l_fin <- NA_real_
    if (fin_charge) {
      sit <- if (fict) r$f_situation[i] else vv("famille", "situation")[f]
      ph <- vv("garanties_souscrites", "prolongation_handicap")[ig]
      lc <- .limites_charge(vue, gs_id[ig], sit, ph, fin_etudes)
      if (lc$arret) { arret[i] <- "parametre_non_determine"; next }
      l_charge <- lc$charge
      l_fin <- lc$limite
      etudes <- !is.na(lc$etudes)
      etat_r <- unname(.ETATS_FIN_CHARGE[if (lc$etat == "handicap") "handicap" else c("charge", if (etudes) "etudes")])
    }
    lit_sexe[i] <- any(par_sexe[lg$etat %in% etat_r])
    if (assure_payeur && lit_sexe[i]) {
      stop("erreur interne de provie : .rentes_calcul() : loi par sexe d'un b\u00e9n\u00e9ficiaire assur\u00e9 (plan valid\u00e9)",
           call. = FALSE)
    }
    nai <- if (fict) r$f_naissance[i] else if (assure_payeur) {
      i_as <- apparier_cles(u_as[apparier_cles(r$id_dossier[i], u_id)], vv("assures", "id_assure"))
      if (is.na(i_as)) structure(NA_real_, class = "Date") else vv("assures", "date_naissance")[i_as]
    } else vv("famille", "date_naissance")[f]
    # naissance de l'assuré du sinistre de la rente (règle du poste des indemnités journalières,
    # .engagement_indemnites()) : manquante, ligne exclue (D03a sous X), rente hors de la population ;
    # D03a sous H `regle` (#356 ; spécification de B5b, § 3.1, § 3.1 bis, QB5b-6 (a)) : naissance
    # imputée de l'âge déclaré age_entree_d03a à la date d'entrée retenue (naissance_imputee_d03a(),
    # seule imputation), code D03a ; paramètre absent : rente en attente (§ 3.2, QB5b-7 (a)), sans
    # fin par l'âge ni tranches, refus de lecture R1 après les arrêts (.refuser_lecture_d03a()) ;
    # sinon, manquante, postérieure à l'arrêté ou à la date d'entrée dans l'état : arrêt
    if (assure_payeur && is.na(nai)) {
      if (hors_r[i]) { arret[i] <- "hors_population"; next }
      if (!is.na(i_as) && h("D03a", "assures", i_as, "date_naissance") %in% "regle") {
        if (is.na(age_d03a)) {
          attente_d03a[i] <- TRUE
        } else {
          nai <- structure(naissance_imputee_d03a(entree, age_d03a), class = "Date")
          codes_f[i] <- ajouter(codes_f[i], "D03a")
          codes_e[i] <- ajouter(codes_e[i], "D03a")
        }
      }
    }
    if (assure_payeur && !attente_d03a[i] && (is.na(nai) || nai > a || as.numeric(nai) > entree)) {
      arret[i] <- "parametre_non_determine"
      next
    }
    # enfant posthume (#299 ; spécification de B4b, § 5, erratum 1.0.7, G1 et G2, M1144) : enfant
    # de la famille dont la ligne valable à l'arrêté est `a_naitre` ou porte une naissance
    # postérieure à la survenance du sinistre de l'unité ; rentes à constituer et rentes en
    # service. Naissance retenue : l'enregistrée si elle est antérieure ou égale à l'arrêté
    # (constatée ; origine de survie l'arrêté) ; sinon, rentes à constituer seules, le lendemain de
    # l'arrêté (substituée, jugement d'expert S4 ; vivante et certaine, origine de survie la
    # naissance). Rentes en service, naissance inconnue ou postérieure à l'arrêté : arrêt maintenu
    # ci-dessous (§ B.24 de la spécification de B4). Mois antérieurs à la naissance non dus et
    # palier de la naissance (début et paliers ci-dessous)
    posthume[i] <- !fict && lien %in% "enfant" &&
      (vv("famille", "situation")[f] %in% "a_naitre" || (nai > surv_u[i]) %in% TRUE)
    substituee[i] <- p6 && posthume[i] && (is.na(nai) || nai > a)
    if (substituee[i]) nai <- structure(as.numeric(a) + 1, class = "Date")
    if (assure_payeur) {
      # bénéficiaire assuré : naissance lue ou imputée ci-dessus (D03a de l'assuré)
    } else if (is.na(nai) && !is.na(age_imp[i])) {
      # D03a sous H `regle`, enfant (#100) : naissance imputée de la sous-rente (naissance_imputee_d03a()) ;
      # enfant fictif (rentes à constituer) : même imputation, sans code D03a
      nai <- structure(naissance_imputee_d03a(surv_r[src[i]], age_imp[i]), class = "Date")
      if (!fict) {
        codes_f[i] <- ajouter(codes_f[i], "D03a")
        codes_e[i] <- ajouter(codes_e[i], "D03a")
      }
    } else if (is.na(nai) && fict) {
      # conjoint fictif sans naissance (naissance de l'assuré inconnue) : bénéficiaire non déterminé
      arret[i] <- "famille_non_determinee"
      next
    } else if (is.na(nai)) {
      # D03a sous H `regle` : conjoint né à la naissance de l'assuré + ecart_age_conjoint ans
      if (!(h("D03a", "famille", f, "date_naissance") %in% "regle") || !conjoint) {
        arret[i] <- "famille_non_determinee"
        next
      }
      n_as <- vv("assures", "date_naissance")[apparier_cles(vv("famille", "id_assure")[f], vv("assures", "id_assure"))]
      if (is.null(decl$ecart_age_conjoint)) {
        stop("erreur interne de provie : .rentes_calcul() : D03a sans ecart_age_conjoint (plan valid\u00e9)", call. = FALSE)
      }
      # naissance de l'assuré inconnue, naissance imputée postérieure (stricte) à la survenance du
      # sinistre de la rente, ou survenance inconnue (naissance_imputee_conjoint()) : naissance
      # tenue pour inconnue, comme une date rejetée par D02a
      sin_i <- u_sin[apparier_cles(r$id_dossier[i], u_id)]
      surv <- vv("sinistres", "date_survenance")[apparier_cles(sin_i, vv("sinistres", "id_sinistre"))]
      nai <- structure(naissance_imputee_conjoint(n_as, decl$ecart_age_conjoint, surv), class = "Date")
      if (length(nai) != 1L || is.na(nai)) { arret[i] <- "famille_non_determinee"; next }
      codes_f[i] <- ajouter(codes_f[i], "D03a")
      if (!is.na(limite)) codes_e[i] <- ajouter(codes_e[i], "D03a")
    }
    # naissance (enregistrée ou imputée) postérieure (stricte) à l'arrêté : bénéficiaire non
    # déterminé à l'arrêté, rente arrêtée (les arrêts parametre_non_determine posés plus haut
    # dans la boucle gardent la priorité, § B.10) ; sauf naissance substituée d'un enfant posthume
    # des rentes à constituer (#299, naissance tenue au lendemain de l'arrêté)
    if (!attente_d03a[i] && !substituee[i] && nai > a) { arret[i] <- "famille_non_determinee"; next }
    # tardifs des rentes (spécification de B4c, § 4.1 ; .cout_moyen_rentes()) : bénéficiaire
    # transposé à la date de décès conventionnelle, naissance enregistrée ou imputée décalée de
    # t_u - s_r jours (colonne `decalage` de `constituer$rentes`, absente des rentes à constituer) ;
    # contrôles ci-dessus sur la naissance non décalée. Naissance déjà substituée (#299, « à naître
    # à A ») : non décalée. Naissance décalée postérieure à l'arrêté (enfant posthume né entre s_r
    # et A) : tenue au lendemain de l'arrêté et substituée, règle et statut de #299 (S4)
    if (p6 && !is.null(r[["decalage"]]) && !substituee[i]) {
      nai <- structure(as.numeric(nai) + r[["decalage"]][i], class = "Date")
      if (nai > a) {
        substituee[i] <- TRUE
        nai <- structure(as.numeric(a) + 1, class = "Date")
      }
    }
    # sexe, lu si une loi d'un état payeur de la rente est déclarée par sexe (D03b)
    if (lit_sexe[i] && fict) {
      # sexe du conjoint fictif (sexe_conjoint de la structure) ; inconnu : non déterminé
      if (is.na(r$f_sexe[i])) { arret[i] <- "famille_non_determinee"; next }
      sexe[i] <- r$f_sexe[i]
    } else if (lit_sexe[i]) {
      sx <- vv("famille", "sexe")[f]
      if (is.na(sx)) {
        val <- h("D03b", "famille", f, "sexe")
        if (is.na(val)) {
          refus_d03b_dm <- c(refus_d03b_dm, vv("famille", "id_membre")[f])
        } else {
          sx <- .sexe_d03b(val, if (conjoint) "conjoint" else if (lien %in% "enfant") "enfant" else "autre",
                           vv("assures", "sexe")[apparier_cles(vv("famille", "id_assure")[f], vv("assures", "id_assure"))])
          if (is.na(sx)) refus_d03b_pi <- c(refus_d03b_pi, vv("famille", "id_membre")[f]) else codes_f[i] <- ajouter(codes_f[i], "D03b")
        }
      }
      sexe[i] <- sx
    }
    # fin de la dernière période payée (D03f sous H : période qui finit à la date de règlement)
    fin_payee <- as.numeric(r$fin_payee[i])
    sp <- ra$paiements_sans_periode[ra$paiements_sans_periode$id_rente == r$id_rente[i], , drop = FALSE]
    for (j in seq_len(nrow(sp))) {
      if (!(h("D03f", "prestations", sp$ligne[j]) %in% "regle")) { arret[i] <- "parametre_non_determine"; break }
      fin_payee <- max(fin_payee, as.numeric(sp$date_reglement[j]), na.rm = TRUE)
      codes_f[i] <- ajouter(codes_f[i], "D03f")
      codes_e[i] <- ajouter(codes_e[i], "D03f")
    }
    if (!is.na(arret[i])) next
    # premier mois non payé (§ B.3) : mois qui suit fin_payee ; sans paiement visible, premier mois
    # de p_m >= max(date_ouverture, extraction.debut_historique) (décision Q1 (a) du mainteneur du
    # 3 décembre 2026 : un arrérage antérieur à la fenêtre d'historique, dont le paiement n'est pas
    # extrait, n'est pas tenu pour échu) ; début inconnu (dont celui de l'historique) : arrêt
    debut <- if (p6) {
      # rentes à constituer : début du service, premier jour du mois qui suit la survenance
      # (spécification de B4b, § 4.3 et § 4.4) ; enfant posthume (#299, § 5) : mois antérieurs à la
      # naissance non dus, début au plus tôt à la naissance (un mois est dû si début <= p_m)
      as.numeric(r$debut_service[i])
    } else if (is.na(fin_payee)) {
      max(as.numeric(r$date_ouverture[i]), debut_hist)
    } else if (presence == "prorata_presence") {
      # présence au prorata des jours (spécification de B5b, § 5.2, point 6) : premier jour non payé,
      # lendemain de fin_payee
      fin_payee + 1
    } else {
      ajouter_mois(as.numeric(.premier_du_mois(fin_payee)), 1L)
    }
    # enfant posthume (#299, § 5, G1 et G2) : début au plus tôt à la naissance retenue (mois
    # commencés avant la naissance non dus ; rentes en service : ouverture antérieure à la naissance)
    if (posthume[i]) debut <- max(debut, as.numeric(nai))
    if (is.na(debut)) { arret[i] <- "parametre_non_determine"; next }
    if (d06[i]) {
      codes_f[i] <- ajouter(codes_f[i], "D06")
      codes_e[i] <- ajouter(codes_e[i], "D06")
    }
    # fins : déterministe (.date_limite_age(), règle de conventions$limite_age), fin_service
    # programmé, extinctions sous H (D07a, D10f : mois dus jusqu'au mois du décès inclus)
    fins <- numeric(0)
    if (!is.na(limite)) {
      fins <- c(fins, .date_limite_age(nai, limite, conv))
    }
    # fin de charge (§ B.6) : F1 (age_limite), F2 (age_limite_etudes) ; la charge finit en F2 sous
    # la poursuite d'études, en F1 sinon ; aucune fin déterministe sous la prolongation pour handicap
    f1 <- if (is.na(l_charge)) NA_real_ else .date_limite_age(nai, l_charge, conv)
    if (!is.na(f1)) fins <- c(fins, .date_limite_age(nai, l_fin, conv))
    if (!is.na(r$fin_programmee[i])) fins <- c(fins, as.numeric(r$fin_programmee[i]))
    # rentes à constituer d'un bénéficiaire assuré (spécification de B5f, § 4.7 et § 6, QB5f-14 (a)) :
    # D07a n'est pas lu (le décès connu de l'assuré est lu comme un fait, ci-dessous)
    if (!(p6 && assure_payeur) && !is.na(r$ligne[i]) && h("D07a", "rentes", r$ligne[i]) %in% "regle") {
      if (is.na(r$date_deces_connu[i])) { arret[i] <- "parametre_non_determine"; next }
      fins <- c(fins, ajouter_mois(as.numeric(.premier_du_mois(r$date_deces_connu[i])), 1L))
      codes_f[i] <- ajouter(codes_f[i], "D07a")
      codes_e[i] <- ajouter(codes_e[i], "D07a")
    }
    if (!is.na(r$ligne[i]) && h("D07c", "rentes", r$ligne[i]) %in% "regle") {
      codes_f[i] <- ajouter(codes_f[i], "D07c")
      codes_e[i] <- ajouter(codes_e[i], "D07c")
    }
    # rentes à constituer : second décès présent sur un sinistre qui n'a pas une seule rente de
    # conjoint non éteinte (.rentes_constituer_calcul()) : arrêt, avant D10f
    if (p6 && r$second_deces_nd[i]) { arret[i] <- "famille_non_determinee"; next }
    if (!is.na(r$ligne_second_deces[i]) && (h("D10f", "evenements", r$ligne_second_deces[i]) %in% "regle")) {
      if (r$conjoints_non_eteints[i] > 1L) { arret[i] <- "famille_non_determinee"; next }
      fins <- c(fins, ajouter_mois(as.numeric(.premier_du_mois(r$date_second_deces[i])), 1L))
      codes_f[i] <- ajouter(codes_f[i], "D10f")
      codes_e[i] <- ajouter(codes_e[i], "D10f")
    }
    # rentes à constituer : décès connu du bénéficiaire, lu comme un fait (.rentes_constituer_calcul(),
    # CR1) : mois dus jusqu'au mois du décès inclus, sans code ; sous prorata_presence (bénéficiaire
    # assuré ; spécification de B5f, § 4.7, QB5f-14 (a), règle au jour de M1311) : jours dus jusqu'à
    # la veille du décès (fin exclusive au jour du décès) ; date du décès non déterminée (colonne
    # deces_non_determine, bénéficiaire assuré seul) : arrêt
    if (p6 && !is.null(r[["deces_non_determine"]]) && r$deces_non_determine[i]) { arret[i] <- "parametre_non_determine"; next }
    if (p6 && !is.na(r$deces_beneficiaire[i])) {
      fins <- c(fins, if (presence == "prorata_presence") as.numeric(r$deces_beneficiaire[i])
                      else ajouter_mois(as.numeric(.premier_du_mois(r$deces_beneficiaire[i])), 1L))
    }
    # fin par l'âge de fin de service (spécification de B5b, § 5.2, point 3), si le flux
    # rente_periodique lit le paramètre : convention de l'axe `age` (conventions$age), fonction
    # partagée avec .engagement_indemnites() ; absent, ambigu ou exclu : arrêt
    if (any(params_flux == .PARAMETRE_FIN_SERVICE)) {
      pf <- parametre_vue(vue, .PARAMETRE_FIN_SERVICE, gs_id[ig], "engagement")
      if (is.na(pf$valeur) || pf$ambigu || pf$exclu) { arret[i] <- "parametre_non_determine"; next }
      if (!attente_d03a[i]) fins <- c(fins, .date_fin_service(nai, pf$valeur, conv))
    }
    # sinistre sorti de l'état payeur (§ 5.3) : la tranche finit à la sortie
    if (!is.na(sortie)) fins <- c(fins, sortie)
    fin <- if (length(fins)) min(fins) else NA_real_
    # montant en vigueur (§ B.3) : dernier événement de montant de date d'effet au plus le premier
    # jour du mois ; un événement postérieur au début ouvre une tranche (M1071)
    m <- ra$montants[ra$montants$id_rente == r$id_rente[i], , drop = FALSE]
    if (p6 && !is.na(r$assiette[i])) {
      # montant reconstitué (rentes à constituer, § 4.4) : taux_rente (palier de l'âge au début ;
      # bénéficiaire assuré : taux de la catégorie en vigueur à l'arrêté, lu ci-dessus) x
      # salaire_reference de l'affiliation qui couvre la survenance, d'effet au début ; le rapport
      # des paliers ci-dessous donne le taux du palier de chaque mois. Enfant posthume (#299, § 5) :
      # montant d'effet au début du service, qui fixe celui du premier mois dû au palier de la
      # naissance retenue (taux lu à l'âge au début, postérieur ou égal à la naissance). Seule
      # écriture du montant reconstitué, .montant_rente_reconstitue() (spécification de B5f, § 4.5) :
      # une part, déduction nulle, sauf bénéficiaire assuré sous deduction_securite_sociale de la
      # version du dossier (taux diminué de part_securite_sociale_invalidite, au plus bas 0,
      # jugement_expert) ; regle_complement hors de forfaitaire et deduction_securite_sociale : arrêt
      tx <- if (is.null(pal)) pt$valeur else .taux_palier(pal, calculer_age(nai, structure(debut, class = "Date"), conv$age))$valeur
      if (is.na(tx)) { arret[i] <- "parametre_non_determine"; next }
      deduction <- 0
      if (assure_payeur) {
        regle_c <- vv("garanties_souscrites", "regle_complement")[ig]
        if (!(regle_c %in% c("forfaitaire", "deduction_securite_sociale"))) { arret[i] <- "parametre_non_determine"; next }
        if (regle_c == "deduction_securite_sociale") {
          jugement[i] <- TRUE
          if (is.null(decl$part_securite_sociale_invalidite)) attente_ss[i] <- TRUE else deduction <- decl$part_securite_sociale_invalidite
        }
      }
      m <- data.frame(id_rente = r$id_rente[i], date_effet = structure(as.numeric(r$debut_service[i]), class = "Date"),
                      montant = .montant_rente_reconstitue(r$assiette[i], tx, 1, deduction), stringsAsFactors = FALSE)
    }
    if (anyNA(m$montant) || anyNA(m$date_effet)) { arret[i] <- "parametre_non_determine"; next }
    avant <- which(as.numeric(m$date_effet) <= debut)
    if (length(avant) == 0L) { arret[i] <- "parametre_non_determine"; next }
    # taux de la rente (§ B.8) : déclaré, ou taux du tarif de la version du dossier (D03h) ; règle de
    # 143-12 (spécification de B5b, § 5.2, point 5) : taux déclaré (taux_tarif refusé au plan), taux
    # du tarif non lu
    if (anc_143_12) {
      taux_r[i] <- taux_plan
    } else {
      tv <- taux_tarif_version(vue, .REFERENTIEL_RENTE, p_hyp, ig)
      tarif <- tv$taux
      d03h <- tv$d03h
      if (tv$manquant) refus_d03h <- c(refus_d03h, gs_id[ig])
      if (!any(info_gs$id_garantie_souscrite == gs_id[ig])) {
        info_gs <- rbind(info_gs, data.frame(id_garantie_souscrite = gs_id[ig], id_contrat = vv("contrats", "id_contrat")[ic],
                                             tarif = tarif, d03h = d03h, stringsAsFactors = FALSE))
      }
      taux_r[i] <- if (identical(taux_plan, "taux_tarif")) tarif else taux_plan
      if (identical(taux_plan, "taux_tarif") && d03h) codes_f[i] <- ajouter(codes_f[i], "D03h")
    }
    # rente en attente de age_entree_d03a ou de part_securite_sociale_invalidite : contrôles faits,
    # aucune tranche (refus R1 ci-après)
    if (attente_d03a[i] || attente_ss[i]) next
    # contrat individuel terminé (#368 ; spécification de B5b, § 4.1 et § 4.2, erratum 0.1.4 ;
    # bénéficiaire assuré seul, § 4.2, limite) : une seule lecture pour les deux postes (échéancier
    # commun), fin appliquée avant le noyau ; rente concernée abaissée à jugement_expert ;
    # fin_contrat : fin au lendemain de date_fin (M1261), rente vide possible (valorisée 0, sans
    # tranche) ; entrée absente : rente en attente (refus de lecture R1 après les arrêts) ; rente sans
    # fin finie (fin NA) : fin Inf transmise (concernée dès que date_fin est renseignée), fin NA
    # gardée sous maintien
    if (assure_payeur) {
      ct_i <- .contrat_individuel_termine(conv, vv("contrats", "nature_contrat")[ic], as.numeric(fin_contrat[i]),
                                          if (is.na(fin)) Inf else if (fin > debut) fin else NA_real_)
      if (ct_i$concernee) {
        cit[i] <- TRUE
        jugement[i] <- TRUE
        hyp_cit[i] <- ct_i$hypothese
        if (is.na(ct_i$hypothese)) { attente_cit[i] <- TRUE; next }
        fin <- if (is.finite(ct_i$fin)) ct_i$fin else NA_real_
      }
    }
    if (!is.na(fin) && fin <= debut) { vide[i] <- TRUE; next }
    apres <- which(as.numeric(m$date_effet) > debut & (is.na(fin) | as.numeric(m$date_effet) < fin))
    bornes <- c(debut, as.numeric(m$date_effet[apres]))
    effets <- c(as.numeric(m$date_effet[max(avant)]), as.numeric(m$date_effet[apres]))
    montants <- c(m$montant[max(avant)], m$montant[apres])
    # tranches de même date de début : le dernier événement de la date l'emporte
    garde <- !duplicated(bornes, fromLast = TRUE)
    bornes <- bornes[garde]
    effets <- effets[garde]
    montants <- montants[garde]
    # coupes (§ B.6) : passage de la charge aux études en F1 ; anniversaires où le palier de
    # taux_rente change (le palier s'applique ainsi à partir du premier mois commencé à
    # l'anniversaire ou après, règle du mois dû du § B.4, point 1)
    coupes <- c(if (etudes) f1, if (!is.null(pal)) {
      ages <- as.integer(sort(unique(c(pal$age_min, pal$age_max + 1)), method = "radix"))
      as.numeric(date_atteinte_age(rep(nai, length(ages)), ages, conv$age))
    })
    coupes <- coupes[coupes > debut & (is.na(fin) | coupes < fin)]
    if (length(coupes)) {
      nb <- sort(unique(c(bornes, coupes)), method = "radix")
      j_b <- findInterval(nb, bornes)
      bornes <- nb
      effets <- effets[j_b]
      montants <- montants[j_b]
    }
    etat_t <- if (etudes) unname(.ETATS_FIN_CHARGE[ifelse(bornes < f1, "charge", "etudes")]) else rep(etat_r, length(bornes))
    # montant d'un mois (§ B.6, QB5) : montant de l'événement en vigueur, multiplié par le taux du
    # palier de l'âge au mois et divisé par celui de l'âge à la date d'effet de l'événement ; un
    # palier ambigu, ou un âge sans palier à la date d'effet, arrête. Taux nul à la date d'effet
    # (M1) : un mois du palier de la date d'effet garde le montant de l'événement (rapport 1, sans
    # division), un mois d'un autre palier est un âge sans palier. Une tranche d'un âge sans
    # palier (montant non déterminé) arrête la rente avant le noyau si elle contient un mois dû
    # échu (début <= p_m <= A, probabilité 1) ou si son état payeur n'a aucune loi déclarée
    # (service certain) ; sinon elle est valorisée à 0, puis contrôlée après le noyau (§ B.10, m4)
    if (!is.null(pal)) {
      en_date <- function(x) structure(as.numeric(x), class = "Date")
      tb <- .taux_palier(pal, calculer_age(rep(nai, length(bornes)), en_date(bornes), conv$age))
      # palier de la date d'effet ; enfant posthume (#299, G1 et G2) : lu à max(date d'effet,
      # naissance retenue), palier de la naissance pour un effet antérieur à la naissance
      te <- .taux_palier(pal, calculer_age(rep(nai, length(effets)), en_date(if (posthume[i]) pmax(effets, as.numeric(nai)) else effets),
                                           conv$age))
      if (any(tb$ambigu) || any(te$ambigu) || anyNA(te$valeur)) { arret[i] <- "parametre_non_determine"; next }
      zero <- te$valeur == 0
      nc <- is.na(tb$valeur) | (zero & !(!is.na(tb$palier) & tb$palier == te$palier))
      montants <- ifelse(nc, 0, ifelse(zero, montants, montants * tb$valeur / te$valeur))
      if (any(nc)) {
        pm <- as.numeric(.premier_du_mois(bornes))
        p0 <- ifelse(pm == bornes, pm, as.numeric(ajouter_mois(pm, 1L)))
        fins_t <- c(bornes[-1L], fin)
        du <- is.na(fins_t) | p0 < fins_t
        if (any(nc & du & (p0 <= as.numeric(a) | !(etat_t %in% lg$etat[declaree])))) {
          arret[i] <- "parametre_non_determine"
          next
        }
      }
      non_couvert[[i]] <- which(nc)
      # palier_non_enregistre (§ B.6) : palier de l'arrêté autre que celui de la date d'effet de
      # l'événement de montant en vigueur à l'arrêté
      k_a <- which(as.numeric(m$date_effet) <= as.numeric(a))
      if (length(k_a)) {
        d_ev <- m$date_effet[max(k_a)]
        pa <- .taux_palier(pal, calculer_age(rep(nai, 2L), en_date(c(d_ev, a)), conv$age))
        if (!anyNA(pa$palier) && pa$palier[1L] != pa$palier[2L]) {
          ind_palier[[length(ind_palier) + 1L]] <- data.frame(
            regle = "palier_non_enregistre", poste = p_rente, garantie = garantie, valeur_regle = pa$valeur[1L],
            valeur_retenue = pa$valeur[2L], depassement = TRUE,
            detail = paste0("id_dossier=", r$id_dossier[i], ";id_rente=", r$id_rente[i], ";palier_evenement=", pa$palier[1L],
                            ";palier_arrete=", pa$palier[2L], if (!is.na(age_imp[i])) paste0(";age_impute=", age_imp[i])),
            cle = r$id_dossier[i], id_rente = r$id_rente[i],
            stringsAsFactors = FALSE)
        }
      }
    }
    nt <- length(bornes)
    # origine de survie : l'arrêté ; naissance substituée (#299) : la naissance, vivante et certaine ;
    # règle de présence des rentes : presence_debut_mois (règle de B4, spécification de B5, § 5.1),
    # prorata_presence pour le bénéficiaire assuré ; date d'entrée dans l'état : celle de l'automate
    # pour le bénéficiaire assuré (loi de maintien, horloge des anciennetés), NA sinon
    tranches[[i]] <- data.frame(cle = r$id_dossier[i], id_rente = id_calc[i], etat = etat_t,
                                debut = structure(bornes, class = "Date"),
                                fin = structure(c(bornes[-1L], fin), class = "Date"), montant_annuel = as.double(montants),
                                date_effet_montant = structure(effets, class = "Date"), date_naissance = nai,
                                date_entree_etat = structure(entree, class = "Date"), origine_survie = if (substituee[i]) nai else a,
                                periodicite = periodicite, terme = terme, sexe = sexe[i],
                                regle_presence = presence, stringsAsFactors = FALSE)[seq_len(nt), ]
  }
  # noyau, par groupe de sexe (lois résolues ; spécification de B4, § B.2, QB6)
  # rentes valorisées par le noyau : sans arrêt, non vides, de taux connu (une rente dont le taux
  # attend un refus de lecture D03h n'est pas valorisée ; le refus est levé après les arrêts)
  ok <- which(is.na(arret) & !vide & !vapply(tranches, is.null, NA) & !is.na(taux_r))
  ech <- list()
  rn <- list()
  ind_h <- list()
  # groupe de sexe d'une rente : son sexe si une loi est déclarée par sexe (sexe manquant : refus
  # de lecture D03b en attente, rente non valorisée), "" sinon
  # (groupe "" : rentes dont aucune loi n'est déclarée par sexe) ; lois des états payeurs des
  # tranches du groupe
  groupes <- ifelse(lit_sexe[ok], sexe[ok], "")
  for (gx in sort(unique(groupes), method = "radix")) {
    ii <- ok[which(groupes == gx)]
    tr <- do.call(rbind, tranches[ii])
    etats_g <- unique(tr$etat)
    lois_g <- lapply(etats_g, function(e) lapply(which(lg$etat == e & declaree), function(j) {
      u <- lg$usage[j]
      # loi de maintien : lue depuis la date d'entrée dans l'état, connue du seul bénéficiaire assuré
      # (spécification de B5b, § 5.2, points 2 et 7)
      if (!(lg$nature[j] == "mortalite" || (lg$nature[j] == "maintien" && assure_payeur))) {
        stop("erreur interne de provie : .rentes_calcul() : loi de nature ", lg$nature[j], " sans format (#283)", call. = FALSE)
      }
      if (par_sexe[j]) {
        list(usage = u, table = tables[[paste0(u, "/", gx)]], hors_axes = plan$tables[[u]][[gx]]$hors_axes,
             causes_multiples = lg$causes_multiples[j])
      } else {
        list(usage = u, table = tables[[u]], hors_axes = plan$tables[[u]]$hors_axes, causes_multiples = lg$causes_multiples[j])
      }
    }))
    tr$sexe <- rep(NA_character_, nrow(tr))
    rownames(tr) <- NULL
    ids <- id_calc[ii]
    # clé des lignes hors_axes_derniere_valeur (indicateur_hors_axes() : id_contrat ou id_dossier) :
    # id_dossier, la clé de l'unité étant celle de la colonne id_dossier de la table dossiers du
    # poste (rentes en service, rentes à constituer, unités S3 de clé composite id_sinistre|garantie
    # comprises ; avant : "cle" pour les rentes à constituer, refusée dès la première loi lue sous
    # derniere_valeur, défaut né de #316) ; restitution de ces lignes par le poste pour rente_conjoint
    # et rente_education : #410
    v <- vap_rente(tr, stats::setNames(lois_g, etats_g),
                   data.frame(id_rente = ids, type = "taux", taux = as.double(taux_r[ii]), stringsAsFactors = FALSE),
                   data.frame(id_rente = ids,
                              taux_chargement_gestion = plan$frais[[garantie]][[p_hyp]][[.REFERENTIEL_RENTE]]$taux_chargement_gestion,
                              taux_chargement_psap = plan$frais[[garantie]][[if (p6) poste else p_echus]][[.REFERENTIEL_RENTE]]$taux_chargement_psap,
                              stringsAsFactors = FALSE),
                   data.frame(id_rente = ids,
                              taux_contrat_en_cours = plan$revalorisation$rentes[[garantie]]$contrat_en_cours$taux_futur,
                              taux_contrat_resilie = plan$revalorisation$rentes[[garantie]]$contrat_resilie$taux_futur,
                              date_fin_contrat = fin_contrat[ii], chemin = paste0("revalorisation$rentes$", garantie),
                              stringsAsFactors = FALSE),
                   conv, a, list(garantie = garantie, poste = p_hyp, cle = "id_dossier"),
                   second_moment = second_moment)
    ech[[length(ech) + 1L]] <- v$echeancier
    rn[[length(rn) + 1L]] <- v$rentes
    ind_h[[length(ind_h) + 1L]] <- v$indicateurs
  }
  vide_rn <- data.frame(cle = character(0), id_rente = character(0), valeur_futurs = numeric(0),
                        valeur_echus = numeric(0), statut_resultat = character(0), hors_axes_lu = logical(0),
                        arret = character(0), stringsAsFactors = FALSE)
  if (second_moment) vide_rn <- .colonne_moment2(vide_rn, numeric(0))
  rn <- do.call(rbind, c(list(vide_rn), rn))
  j_rn <- apparier_cles(id_calc, rn$id_rente)
  arret[is.na(arret) & !is.na(j_rn)] <- rn$arret[j_rn[is.na(arret) & !is.na(j_rn)]]
  # tranches d'un âge sans palier d'un état sous une loi, sans mois dû échu (§ B.6 ; les autres ont
  # arrêté la rente avant le noyau) : un mois de probabilité positive arrête la rente, sauf arrêt du
  # noyau, dont le motif est conservé ; les lignes restantes de ces tranches (flux nul) sont
  # retirées de l'échéancier
  ech <- do.call(rbind, ech)
  for (i in which(lengths(non_couvert) > 0L & is.na(arret) & !is.na(j_rn))) {
    k <- ech$id_rente == id_calc[i] & ech$rang %in% non_couvert[[i]]
    if (any(ech$probabilite[k] > 0)) arret[i] <- "parametre_non_determine" else ech <- ech[!k, , drop = FALSE]
  }
  # rentes hors de la population (bénéficiaire assuré, D03a sous X) : ni arrêt ni valeur
  hors <- arret %in% "hors_population"
  # arrêts nés du calcul (§ B.10) : plus petit dossier (tri radix), premier motif de ses rentes
  if (any(!is.na(arret) & !hors)) {
    k <- which(!is.na(arret) & !hors)
    k <- k[order(r$id_dossier[k], match(arret[k], .ARRETS_RENTE), method = "radix")][1L]
    return(arreter(arret[k], r$id_dossier[k]))
  }
  # refus de lecture différés (§ B.10, rang 5), levés par l'appelant : R2 (D03b, D03h) puis R1
  # (D03b, clé absente ; puis, bénéficiaire assuré, D03a sans age_entree_d03a, #356, puis
  # conventions$contrat_individuel_termine absente, #368 : ordre du poste des indemnités
  # journalières) ; `rang` : "R2" ou "R1" seul quand l'appelant intercale d'autres refus
  # (rentes à constituer, .rentes_constituer_calcul())
  if (length(refus_d03b_dm) || length(refus_d03h) || length(refus_d03b_pi) || any(attente_d03a) || any(attente_ss) ||
      any(attente_cit)) {
    res$refus <- function(rang = c("R2", "R1")) {
      if (any(rang == "R2")) {
        .refuser_sexe_manquant(refus_d03b_dm, p_hyp)
        .refuser_tarif_manquant(refus_d03h, p_hyp)
      }
      if (any(rang == "R1")) .refuser_cle_d03b(refus_d03b_pi, p_hyp)
      if (any(rang == "R1")) {
        .refuser_lecture_d03a(garantie, p_rente, attente_d03a, u_as[apparier_cles(r$id_dossier, u_id)], r$id_dossier)
        # rentes à constituer d'un bénéficiaire assuré (spécification de B5f, § 4.11) : part de la
        # sécurité sociale, après D03a, avant conventions$contrat_individuel_termine
        .refuser_lecture_parametre(garantie, poste, "part_securite_sociale_invalidite", attente_ss, r$id_dossier,
                                   "garantie sous deduction_securite_sociale")
        .refuser_lecture_contrat_individuel(attente_cit, contrat_r, r$id_dossier, fin_contrat)
      }
      invisible(NULL)
    }
    return(res)
  }
  # rentes valorisées : valeurs du noyau, rentes vides à 0
  val_f <- rep(0, n)
  val_e <- rep(0, n)
  statut <- rep("exact", n)
  hal <- rep(FALSE, n)
  val_f[!is.na(j_rn)] <- rn$valeur_futurs[j_rn[!is.na(j_rn)]]
  val_e[!is.na(j_rn)] <- rn$valeur_echus[j_rn[!is.na(j_rn)]]
  statut[!is.na(j_rn)] <- rn$statut_resultat[j_rn[!is.na(j_rn)]]
  hal[!is.na(j_rn)] <- rn$hors_axes_lu[j_rn[!is.na(j_rn)]]
  # second moment sur demande (#332) : celui du noyau, rentes vides à 0
  m2 <- rep(0, n)
  if (second_moment) m2[!is.na(j_rn)] <- rn$moment2_futurs[j_rn[!is.na(j_rn)]]
  # S4 (#299 ; spécification de B4b, § 4.4, erratum 1.0.7) : naissance substituée, jugement
  # d'expert non déclaré dans le plan, sans code dans hypotheses_defaut ; montant inchangé
  statut[substituee] <- "jugement_expert"
  # contrat individuel terminé (#368, sous les deux valeurs de l'entrée) et sortie sans motif
  # (M1269) : jugement d'expert, sans code dans hypotheses_defaut (codes réservés au dictionnaire)
  statut[jugement] <- vapply(statut[jugement], function(x) statut_le_plus_faible(c(x, "jugement_expert")), "", USE.NAMES = FALSE)
  # mélange des âges imputés (#100) : lignes des sous-rentes pondérées par π(a)
  # (.ponderer_lignes()) et rendues sous l'identifiant de leur rente ; valeurs de la rente :
  # sommes communes de ses lignes pondérées futures et échues ; statut le plus faible, codes réunis
  # et hors axes de ses sous-rentes (une sous-rente vide n'a aucune ligne)
  # rentes à constituer : toutes les lignes portent le poids d'ouverture (§ 4.6)
  melange <- !is.na(age_imp) | p6
  if (any(melange)) {
    if (!is.null(ech)) {
      j_e <- apparier_cles(ech$id_rente, id_calc)
      m_e <- melange[j_e]
      ech[m_e, ] <- .ponderer_lignes(ech[m_e, , drop = FALSE], poids[j_e[m_e]])
      ech$id_rente <- r$id_rente[j_e]
    }
    plier <- function(f, type) vapply(seq_len(nrow(r0)), function(j) f(which(src == j)), type)
    somme_lignes <- function(id, echu) {
      somme_montants(if (is.null(ech)) numeric(0) else ech$valeur_actuelle[ech$id_rente == id & ech$echu == echu])$montant
    }
    val_f <- plier(function(k) if (melange[k[1L]]) somme_lignes(r$id_rente[k[1L]], FALSE) else val_f[k], 0)
    val_e <- plier(function(k) if (melange[k[1L]]) somme_lignes(r$id_rente[k[1L]], TRUE) else val_e[k], 0)
    # second moment d'une rente à mélange (#332 ; spécification de B5f, § 3.3) : Σ_a π(a) E[V_a²],
    # mélange fini d'alternatives exclusives à poids de probabilité (garde ci-dessus)
    if (second_moment) m2 <- plier(function(k) if (melange[k[1L]]) somme_montants(poids[k] * m2[k])$montant else m2[k], 0)
    statut <- plier(function(k) statut_le_plus_faible(statut[k]), "")
    hal <- plier(function(k) any(hal[k]), NA)
    codes_f <- plier(function(k) joindre_codes(paste(codes_f[k], collapse = ";")), "")
    codes_e <- plier(function(k) joindre_codes(paste(codes_e[k], collapse = ";")), "")
    r <- r0
  }
  # rentes hors de la population (D03a sous X, bénéficiaire assuré seul, jamais sous un mélange) :
  # retirées des rentes, des unités et des indicateurs
  if (any(hors) && any(melange)) {
    stop("erreur interne de provie : .rentes_calcul() : rente hors de la population sous un m\u00e9lange", call. = FALSE)
  }
  garde_r <- if (any(melange)) rep(TRUE, nrow(r)) else !hors
  if (!is.null(ech)) {
    ech <- ech[order(ech$cle, ech$id_rente, as.numeric(ech$date), ech$rang, ech$type_flux, method = "radix"), , drop = FALSE]
    rownames(ech) <- NULL
  }
  # id_membre : bénéficiaire lu dans `famille`, NA pour un bénéficiaire assuré (aucune ligne lue)
  res$rentes <- data.frame(id_rente = r$id_rente, cle = r$id_dossier, valeur_futurs = val_f, valeur_echus = val_e,
                           statut = statut, codes_futurs = codes_f, codes_echus = codes_e, hors_axes_lu = hal,
                           id_membre = if (assure_payeur) rep(NA_character_, nrow(r)) else as.character(r$id_membre),
                           stringsAsFactors = FALSE)[garde_r, , drop = FALSE]
  if (second_moment) res$rentes <- .colonne_moment2(res$rentes, m2[garde_r])
  rownames(res$rentes) <- NULL
  res$echeancier <- ech
  # unités : dossiers qui ont au moins une rente dans la population (rentes à constituer : unités
  # établies par l'appelant) ; état et date d'entrée dans l'état : classe de service du dossier
  # (rentes_a_date()) ; bénéficiaire assuré : état de l'automate à l'arrêté et date d'entrée dans cet
  # état (etats_a_date(), comme le poste des indemnités journalières ; décision M1270 du mainteneur)
  if (!p6) {
    ju <- apparier_cles(unique(r$id_dossier[garde_r]), u_id)
    ju <- ju[order(u_id[ju], method = "radix")]
    i_d <- apparier_cles(u_id[ju], ra$dossiers$id_dossier)
    res$unites <- data.frame(id_dossier = u_id[ju], id_sinistre = u_sin[ju], etat = ra$dossiers$classe[i_d],
                             date_entree_etat = ra$dossiers$date_classe[i_d], s2 = s2[ju], stringsAsFactors = FALSE)
    if (assure_payeur) {
      i_e <- apparier_cles(u_id[ju], ea$id_dossier)
      res$unites$etat <- ea$etat[i_e]
      res$unites$date_entree_etat <- ea$date_entree_etat[i_e]
    }
    # contrat individuel terminé (#368) : une ligne par unité concernée, pour chaque poste dont elle
    # est une unité (.engagement_rentes() ; .indicateurs_contrat_individuel())
    k_c <- if (any(melange)) integer(0) else which(garde_r & cit)
    k_c <- k_c[!duplicated(r$id_dossier[k_c])]
    k_c <- k_c[order(r$id_dossier[k_c], method = "radix")]
    res$contrat_individuel <- data.frame(id_dossier = r$id_dossier[k_c], id_contrat = contrat_r[k_c],
                                         date_fin = fin_contrat[k_c], hypothese = hyp_cit[k_c], stringsAsFactors = FALSE)
  }
  # indicateurs (rentes_en_service seul, § B.8) : tarif_vie, A132_1 à la date d'effet de la
  # version puis à l'arrêté, hors axes, par version des dossiers valorisés triée
  info_gs <- info_gs[order(info_gs$id_garantie_souscrite, method = "radix"), , drop = FALSE]
  indicateurs <- .indicateurs_vides()
  if (nrow(info_gs) && poste == p_rente) {
    ig <- apparier_cles(info_gs$id_garantie_souscrite, gs_id)
    ic <- apparier_cles(info_gs$id_contrat, vv("contrats", "id_contrat"))
    retenu <- if (identical(taux_plan, "taux_tarif")) info_gs$tarif else rep(taux_plan, nrow(info_gs))
    cle_v <- paste0(info_gs$id_contrat, ";id_garantie_souscrite=", info_gs$id_garantie_souscrite)
    tarif_vie <- indicateur_tarif_vie(info_gs$tarif, retenu, info_gs$d03h, cle_v, poste, garantie)
    pc <- vv("garanties_souscrites", "periodicite_cotisation")[ig]
    nature <- ifelse(is.na(pc), NA_character_, ifelse(pc == "unique", "unique", "periodique"))
    effet <- vv("garanties_souscrites", "date_effet")[ig]
    terme <- vv("contrats", "date_terme")[ic]
    st <- plan$tables$serie_tme
    a132 <- function(date, approx) {
      indicateur_a132_1(tables$serie_tme, date, nature, effet, terme, st$decalage_publication_mois, info_gs$tarif, cle_v,
                        poste, garantie, vv("extraction", "type_organisme"), approx)
    }
    indicateurs <- rbind(tarif_vie, a132(effet, FALSE), a132(a, TRUE), do.call(rbind, c(list(.indicateurs_vides()), ind_h)),
                         .lignes_palier(ind_palier))
    rownames(indicateurs) <- NULL
  }
  # règle de 143-12 (spécification de B5b, § 5.2, point 5) : ni tarif_vie ni A132_1 (la ligne
  # ANC_143_12 est rendue par .engagement_rentes(), poste arrêté compris) ; hors axes, paliers ;
  # rentes à constituer (spécification de B5f, § 4.12 : la ligne ANC_143_12 est rendue par
  # .engagement_rentes_a_constituer()) : hors axes du noyau seuls (aucun événement de montant, aucun
  # palier)
  if (anc_143_12 && (poste == p_rente || p6)) {
    indicateurs <- rbind(do.call(rbind, c(list(.indicateurs_vides()), ind_h)), if (!p6) .lignes_palier(ind_palier))
    rownames(indicateurs) <- NULL
  }
  # bénéficiaire assuré, quelle que soit la règle de taux : sortie sans motif lue comme une sortie
  # absorbante (M1269), une ligne par sinistre, à la suite des lignes de la règle de taux
  if (assure_payeur && !p6 && poste == p_rente) {
    k_s <- which(garde_r & ssm)
    s_s <- unique(data.frame(id_sinistre = u_sin[apparier_cles(r$id_dossier[k_s], u_id)],
                             date_sortie = structure(entree_a[k_s], class = "Date"), stringsAsFactors = FALSE))
    s_s <- s_s[order(s_s$id_sinistre, as.numeric(s_s$date_sortie), method = "radix"), , drop = FALSE]
    ind_ssm <- .lignes_indicateurs_engagement(nrow(s_s), .REGLE_SORTIE_SANS_MOTIF, p_rente, garantie, NA_real_, NA_real_, NA,
                                              paste0("id_sinistre=", s_s$id_sinistre, ";date_sortie=", format(s_s$date_sortie)))
    indicateurs <- rbind(indicateurs, ind_ssm)
    rownames(indicateurs) <- NULL
  }
  res$indicateurs <- indicateurs
  res
}

# Sexe sous l'hypothèse D03b (spécification de B4, § B.9) : valeur `valeur` de forme
# <cle>=<valeur> (forme contrôlée au plan par lire_declarations()), clé `cle` du membre
# (conjoint, enfant, autre) ; oppose_assure et identique_assure lisent `sexe_assure`, à défaut la
# clé `assure` de la même valeur. NA si la clé lue est absente (refus plan_incomplet différé).
.sexe_d03b <- function(valeur, cle, sexe_assure) {
  el <- strsplit(valeur, ";", fixed = TRUE)[[1L]]
  cles <- sub("=.*$", "", el)
  valeurs <- sub("^[^=]*=", "", el)
  lire <- function(k) if (any(cles == k)) valeurs[cles == k][1L] else NA_character_
  x <- lire(cle)
  if (is.na(x)) return(NA_character_)
  if (x %in% c("F", "M")) return(x)
  sa <- if (length(sexe_assure) == 1L && !is.na(sexe_assure)) sexe_assure else lire("assure")
  if (is.na(sa)) return(NA_character_)
  switch(x, identique_assure = sa, oppose_assure = if (sa == "F") "M" else "F",
         stop("erreur interne de provie : hypoth\u00e8se D03b de valeur ", valeur, call. = FALSE))
}

# Sexe d'un conjoint fictif (spécification de B4b, § 4.5 ; spécification de B6b, § 3.3) : `sexe_conjoint` de la
# structure déclarée (F, M, identique_assure, oppose_assure), `sexe_assure` ; NA si le sexe lu est inconnu.
.sexe_conjoint_fictif <- function(sexe_conjoint, sexe_assure) {
  switch(sexe_conjoint, F = "F", M = "M",
         identique_assure = if (sexe_assure %in% c("F", "M")) sexe_assure else NA_character_,
         oppose_assure = if (sexe_assure %in% "F") "M" else if (sexe_assure %in% "M") "F" else NA_character_)
}

# Refus de lecture différés de D03b et de D03h (spécification de B4, § B.10 ; spécification de B5c, § 9.1 ;
# spécification de B6, § 7.1), levés après les arrêts du poste ; sans élément en cause, rien ; sinon le
# plus petit identifiant (ordre des octets) est nommé. .refuser_sexe_manquant() : membres `membres` de sexe
# manquant, lu, sans hypothèse D03b appliquée (R2, declaration_manquante) ; .refuser_cle_d03b() : clé du
# membre absente de la valeur lue (R1, plan_incomplet) ; .refuser_tarif_manquant() : garanties souscrites
# `versions` sans taux du tarif ni hypothèse D03h appliquée (R2, declaration_manquante). `poste` : poste des
# hypothèses. Seules écritures, communes aux rentes, au maintien de la garantie décès et au capital dû au
# second décès.
.refuser_sexe_manquant <- function(membres, poste) {
  if (length(membres) == 0L) return(invisible(NULL))
  premier <- sort(membres, method = "radix")[1L]
  refuser(paste0("engagement : sexe manquant du membre ", premier, " (loi d\u00e9clar\u00e9e par sexe) sans hypoth\u00e8se D03b ",
                 "d\u00e9clar\u00e9e pour ", poste, " ou tous (comptes_sociaux)"), "declaration_manquante",
          module = "engagement", table = "famille", colonne = "sexe", identifiants = premier)
}
.refuser_cle_d03b <- function(membres, poste) {
  if (length(membres) == 0L) return(invisible(NULL))
  premier <- sort(membres, method = "radix")[1L]
  refuser(paste0("plan : hypoth\u00e8se D03b (comptes_sociaux, ", poste, ") : cl\u00e9 du membre ", premier, " absente"),
          "plan_incomplet", module = "engagement", table = "famille", colonne = "sexe", identifiants = premier)
}
.refuser_tarif_manquant <- function(versions, poste) {
  if (length(versions) == 0L) return(invisible(NULL))
  premier <- sort(versions, method = "radix")[1L]
  refuser(paste0("engagement : taux du tarif manquant pour la garantie souscrite ", premier, " sans hypoth\u00e8se D03h ",
                 "d\u00e9clar\u00e9e pour ", poste, " ou tous (comptes_sociaux)"), "declaration_manquante",
          module = "engagement", table = "garanties_souscrites", colonne = "taux_technique_tarif", identifiants = premier)
}

# Branche des rentes en service (ADR 0014, points 10, 22 à 27 ; spécification de B4, § B.3 à
# § B.12) : poste `poste` de la garantie `garantie`, de la méthode vap_rente (lignes futures de
# l'échéancier, valeur actuelle probable) ou termes_echus_non_payes (lignes échues, valeur
# nominale) ; les deux postes passent par .rentes_calcul() (un échéancier, point 23). Aucun nom
# de garantie. Rend list(cellules, dossiers, echeanciers, indicateurs) aux formes de l'ADR 0010,
# point 6 ; poste arrêté : cellule `arrete`, attribut `identifiant_arret` ; attribut
# `refus_ligne` de toute cellule rendue (lignes de portée ligne auxquelles le poste est exposé).
# Unités : rentes_en_service, les dossiers qui ont au moins une rente dans la population ;
# arrerages_echus, ceux qui ont au moins une ligne échue, plus ceux dont une hypothèse par défaut
# du § B.9 entre dans les termes échus (unité restituée à 0, § B.7). Statut d'un dossier : le plus
# faible de ses rentes, jugement_expert sous une hypothèse par défaut (S1), une hypothèse de la
# vue (S2) ou, pour les termes futurs, un point lu hors des axes sous derniere_valeur (S3) (§ B.10).
.engagement_rentes <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  methode <- plan$postes[[garantie]][[poste]]$methode
  statut_methode <- statut_methode_catalogue(catalogue, garantie, poste, "", methode)
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  p_rente <- .poste_methode(catalogue, garantie, "vap_rente")
  p_echus <- .poste_methode(catalogue, garantie, "termes_echus_non_payes")
  echus <- poste == p_echus
  # ligne ANC_143_12 du poste vap_rente d'une garantie d'une famille de FAMILLES_ANC_143_12 de
  # `garanties` (spécification de B5b, § 5.2, point 5, QB5b-10 ; comme le poste des indemnités
  # journalières, rendue aussi par un poste arrêté)
  ind_anc <- .indicateurs_vides()
  if (poste == p_rente &&
      catalogue$garanties$famille_garanties[catalogue$garanties$code_garantie == garantie] %in% FAMILLES_ANC_143_12) {
    st <- plan$tables$serie_tme
    ind_anc <- indicateur_anc_143_12(tables$serie_tme, vue$bilan$vue$date_arrete, st$decalage_publication_mois,
                                     st$fin_fenetre_143_12, plan$taux[[garantie]][[poste]][[.REFERENTIEL_RENTE]], poste,
                                     garantie, as.character(valeurs_vue(vue, "extraction", "type_organisme"))[1L])
  }
  calc <- .rentes_calcul(vue, plan, tables, catalogue, garantie, poste, p_rente, p_echus)
  # lignes borne_loi_maintien du poste vap_rente (spécification de B5b, § 2.5 ; bénéficiaire assuré),
  # après ANC_143_12, rendues aussi par le poste arrêté
  if (poste == p_rente && !is.null(calc$borne)) {
    ind_anc <- rbind(ind_anc, calc$borne)
    rownames(ind_anc) <- NULL
  }
  arreter <- function(motif, identifiant) {
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_,
                    methode, statut_methode, NA_character_, motif)
    attr(cel, "identifiant_arret") <- identifiant
    if (length(calc$expose)) attr(cel, "refus_ligne") <- calc$expose
    list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = ind_anc)
  }
  if (!is.na(calc$arret)) return(arreter(calc$arret, calc$identifiant))
  if (!is.null(calc$refus)) calc$refus()
  rr <- calc$rentes
  u <- calc$unites
  codes <- if (echus) rr$codes_echus else rr$codes_futurs
  valeur <- if (echus) rr$valeur_echus else rr$valeur_futurs
  e <- calc$echeancier
  e_poste <- if (is.null(e)) NULL else e[e$echu == echus, , drop = FALSE]
  # unités du poste et leur montant (somme commune de leurs rentes, point 27)
  j <- apparier_cles(rr$cle, u$id_dossier)
  garde <- if (echus) {
    vapply(seq_len(nrow(u)), function(k) any(e_poste$cle == u$id_dossier[k]) || any(nzchar(codes[j == k])), NA)
  } else rep(TRUE, nrow(u))
  u <- u[garde, , drop = FALSE]
  montants <- vapply(u$id_dossier, function(d) somme_montants(valeur[rr$cle == d])$montant, 0, USE.NAMES = FALSE)
  codes_u <- vapply(u$id_dossier, function(d) joindre_codes(paste(codes[rr$cle == d], collapse = ";")), "",
                    USE.NAMES = FALSE)
  codes_u <- joindre_codes(codes_u, u$s2)
  s3 <- vapply(u$id_dossier, function(d) !echus && any(rr$hors_axes_lu[rr$cle == d]), NA, USE.NAMES = FALSE)
  statut <- vapply(seq_len(nrow(u)), function(k) {
    statut_le_plus_faible(c(rr$statut[rr$cle == u$id_dossier[k]],
                            if (nzchar(codes_u[k]) || s3[k]) "jugement_expert"))
  }, "")
  somme <- somme_montants(montants)
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  nu <- nrow(u)
  dossiers <- data.frame(id_dossier = u$id_dossier, id_sinistre = u$id_sinistre, garantie = rep(garantie, nu),
                         referentiel = rep(.REFERENTIEL_RENTE, nu), poste = rep(poste, nu), etat = u$etat,
                         date_entree_etat = u$date_entree_etat, montant = as.double(montants), methode = rep(methode, nu),
                         statut_resultat = statut, hypotheses_defaut = codes_u, stringsAsFactors = FALSE)[COLONNES_DOSSIERS]
  rownames(dossiers) <- NULL
  echeanciers <- .echeancier_vide()
  if (!is.null(e_poste) && nrow(e_poste)) {
    echeanciers <- data.frame(cle = e_poste$cle, garantie = rep(garantie, nrow(e_poste)),
                              referentiel = rep(.REFERENTIEL_RENTE, nrow(e_poste)), poste = rep(poste, nrow(e_poste)),
                              date = e_poste$date, etat = e_poste$etat, type_flux = e_poste$type_flux, flux = e_poste$flux, probabilite = e_poste$probabilite,
                              actualisation = e_poste$actualisation, valeur_actuelle = e_poste$valeur_actuelle,
                              stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
  }
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nu, methode,
                  statut_methode, statut_le_plus_faible(statut), NA_character_)
  if (length(calc$expose)) attr(cel, "refus_ligne") <- calc$expose
  indicateurs <- calc$indicateurs
  if (nrow(ind_anc)) {
    indicateurs <- rbind(ind_anc, indicateurs)
    rownames(indicateurs) <- NULL
  }
  # contrat individuel terminé (#368 ; spécification de B5b, § 4.1) : une ligne par unité concernée
  # du poste (deux postes, un échéancier : une ligne par unité et par poste)
  if (!is.null(calc$contrat_individuel)) {
    ci <- calc$contrat_individuel[!is.na(apparier_cles(calc$contrat_individuel$id_dossier, u$id_dossier)), , drop = FALSE]
    indicateurs <- rbind(indicateurs, .indicateurs_contrat_individuel(poste, garantie, ci$id_dossier, ci$id_contrat, ci$date_fin,
                                                                      ci$hypothese))
  }
  # bénéficiaire désigné comme l'assuré décédé (#436), rentes des unités du poste
  j <- apparier_cles(rr$cle, u$id_dossier)
  indicateurs <- rbind(indicateurs, .indicateurs_membre_assure(vue, poste, garantie, rr$cle, u$id_sinistre[j], rr$id_membre))
  rownames(indicateurs) <- NULL
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs)
}

# --- Rentes à constituer : deux adaptateurs du noyau (ADR 0014, point 31 ; spécification de B4b, § 4) --

# Codes de situation du poste des rentes à constituer (spécification de B4b, § 4.8 : colonne
# `etat` de `dossiers`) et champ de chaque situation (§ 4.2).
.SITUATIONS_CONSTITUER <- c(rente_non_ouverte = "famille_connue", dossier_sans_rente = "famille_connue",
                            instruction_pendante = "famille_inconnue", instruction_absente = "famille_inconnue")


# Lignes de rentes d'une unité des rentes à constituer (spécification de B4b, § 4.4) aux colonnes de
# rentes_a_date()$rentes, sans événement : `id_rente`, `membre` (bénéficiaires, une ligne par
# élément), clé `cle` de l'unité et son sinistre `id_sinistre` ; rente non ouverte, aucune ligne de
# la table, aucune fin ni décès connu. Seul gabarit, lu par .rentes_constituer_calcul() (champs
# famille_connue et famille_inconnue) et par .cout_moyen_rentes() (rentes transposées des
# tardifs).
.gabarit_rente_constituer <- function(id_rente, cle, membre, id_sinistre) {
  data.frame(id_rente = id_rente, ligne = NA_integer_, id_dossier = cle, id_membre = membre,
             id_sinistre = id_sinistre, classe = "non_ouvert", non_eteinte = FALSE, ligne_classe = NA_integer_,
             date_classe = structure(NA_real_, class = "Date"), evenement_exclu = FALSE,
             date_ouverture = structure(NA_real_, class = "Date"), fin_payee = structure(NA_real_, class = "Date"),
             fin_programmee = structure(NA_real_, class = "Date"), date_deces_connu = structure(NA_real_, class = "Date"),
             ligne_second_deces = NA_integer_, date_second_deces = structure(NA_real_, class = "Date"),
             conjoints_non_eteints = 0L, stringsAsFactors = FALSE)
}
# Population, arrêts et calcul du poste des rentes à constituer de la garantie `garantie`
# (spécification de B4b, § 4.2 à § 4.7) : unités par situation, une seule chacune :
#   - S1 (rente_non_ouverte, famille_connue) : dossier retenu de la garantie, non exclu, de
#     couverture non exclue, non clos, qui a une rente retenue non exclue de classe non_ouvert
#     (rentes_a_date(), .statut_service() de `donnees`) ; bénéficiaire : le membre de la rente ;
#   - S2a (dossier_sans_rente) : dossier sans rente (situations_rentes_a_constituer() de
#     `donnees`, seule implémentation, lue aussi par D03d) ; avec famille, famille_connue,
#     bénéficiaires du dossier ou membres éligibles de la famille du sinistre ; sans famille,
#     famille_inconnue, bénéficiaire fictif, ouverture certaine (poids 1 pour une garantie à un
#     bénéficiaire, max(1, τ) sinon) ;
#   - S3 : une unité par (sinistre, version de la garantie), chaque contrat payant sa rente entière
#     (spécification de B4bs, § 1 ; #450) ;
#   - S3a (instruction_pendante) et S3b (instruction_absente, D13 sous H seulement : valeur p de
#     l'hypothèse lue pour le poste ou `tous`), famille_inconnue : bénéficiaire fictif, poids τ
#     (taux d'ouverture du lien ouverture_rente, plan$liens) sous D03d (hypothèse placée sur
#     l'assuré), sinon poids de la situation récente (conjoint : 1 si la situation se lit en un lien
#     couvert par conjoint_vise, 0 sinon ; enfants : nombre_enfants_charge, à défaut τ) ; S3b : x p.
# Décès instruit, contrat sans dossier de la garantie : jamais valorisé, ligne contrat_sans_dossier_rente
# (.indicateurs_contrat_sans_dossier()). Unité dont la seule couverture est exclue : hors du poste, ligne
# unite_couverture_exclue (.indicateurs_couverture_exclue()).
# Une garantie à plusieurs bénéficiaires est celle dont le flux rente_periodique lit le paramètre
# de fin de charge (garantie_plusieurs_beneficiaires() ; sans nom de garantie). Bénéficiaire fictif (structure
# familiale par défaut, § 4.5, une seule construction) : conjoint né à la naissance de l'assuré +
# ecart_age_conjoint ans (naissance de l'assuré inconnue, ou postérieure à la survenance : non
# déterminé), sexe selon sexe_conjoint (oppose_assure, identique_assure : sexe de l'assuré) ;
# enfant d'âge imputé par la loi de la structure sans borne, situation situation_enfant. Début :
# premier jour du mois qui suit la survenance ; montant reconstitué, taux_rente x assiette de
# l'affiliation qui couvre la survenance (.assiette_affiliation()). Une rente non ouverte dont la
# date d'ouverture serait visible à l'arrêté est une erreur interne (ouverture_service n'est pas
# programmable : la vue l'exclut ; avis d'actuary, Q1).
# Bénéficiaire assuré (individu `assure` de l'état payeur, lu sur le catalogue ; spécification de
# B5f, § 4.2 à § 4.7 et § 4.12, erratum 0.1.4 ; ADR 0014, point 10) : S1 et S2a seules, réduites aux
# dossiers non clos (classe du dossier sur ses seuls événements, classe_dossier de rentes_a_date())
# dont le sinistre est dans l'état payeur à l'arrêté (etats_a_date()) et qui n'ont aucune rente en
# service (.sans_rente_en_service()), D03a sous X hors de la population ; une rente par dossier
# (S1 : plus petite id_rente ; S2a : l'assuré) ; ni lien ouverture_rente, ni S3, ni S2b, ni
# bénéficiaire fictif ; champ vide (méthode sans champ), paramètres du poste ; début : date d'entrée
# dans l'état payeur (debut_service entree_etat) ; décès connu de l'assuré lu comme un fait
# (indemnites_a_date()), D07a non lu ; arrêts de plus : état non déterminé d'une cause de
# .CAUSES_ND_ARRET_IJ, classe du dossier non déterminée ; lignes invalidite_sans_rente_en_service
# des dossiers non valorisés (élément `indicateurs` du résultat, poste calculé).
# Arrêts, dans cet ordre (motifs existants seuls, § 4.7) : bilan (postes_a_arreter()) ; dossier de
# garantie invisible ; ligne de portée ligne lue par une unité (arret_refus_ligne()) ; rente de la
# garantie de classe non déterminée ou d'événement exclu, S3 dont le contrat a une autre version de la
# garantie pour ce sinistre, unité ou dossier d'un autre collège (parametre_non_determine) ; assiette (affiliation_non_determinee, assiette_non_determinee) ; puis
# ceux du calcul par rente (.rentes_calcul()) ; plus petite clé en cause (tri radix). Rend
# list(arret, identifiant, expose, refus, unites (cle, id_sinistre, champ, etat, date_entree_etat,
# s2, codes), calc (sortie de .rentes_calcul()), indicateurs et borne (bénéficiaire assuré seul ;
# borne rendue aussi sous un arrêt), sans_dossier (lignes contrat_sans_dossier_rente), perdues (lignes
# unite_couverture_exclue)).
.rentes_constituer_calcul <- function(vue, plan, tables, catalogue, garantie, poste) {
  a <- vue$bilan$vue$date_arrete
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  exclu <- vue$exclu$engagement
  res <- list(arret = NA_character_, identifiant = NA_character_, expose = integer(0), refus = NULL)
  arreter <- function(motif, identifiant) { res$arret <- motif; res$identifiant <- identifiant; res }
  h <- function(motif, table, ligne, colonnes = NULL) hypothese_vue(vue, motif, .REFERENTIEL_RENTE, table, ligne, poste, colonnes)
  p_rente <- .poste_methode(catalogue, garantie, "vap_rente")
  p_echus <- .poste_methode(catalogue, garantie, "termes_echus_non_payes")
  dc <- plan$postes[[garantie]][[poste]]
  sf <- dc$famille_inconnue$parametres$structure_familiale
  # bénéficiaire assuré (spécification de B5f, § 4.2 ; ADR 0014, point 10) : l'état payeur de
  # l'arrérage a l'individu `assure` (etats.csv), lu sur le catalogue, jamais sur un nom de
  # garantie ; méthode vap_rente_reconstituee sans champ (paramètres du poste), aucun lien
  # ouverture_rente ni bénéficiaire fictif
  etats_rp <- etats_payeurs(catalogue, garantie, "rente_periodique")
  assure_payeur <- any(catalogue$etats$individu[match(etats_rp, catalogue$etats$etat)] %in% "assure")
  # taux d'ouverture du lien ouverture_rente : seule lecture, lien_ouverture() de `garanties`
  # (spécification de B4c, § 3.4 ; Q-201 (a), M1156)
  # et règle des plusieurs bénéficiaires (garantie_plusieurs_beneficiaires(), qui exige un seul flux
  # rente_periodique, comme .rentes_calcul())
  if (!assure_payeur) {
    lien <- lien_ouverture(catalogue, plan, garantie, .REFERENTIEL_RENTE)
    tau <- lien$taux_ouverture
    plusieurs <- !lien$un_beneficiaire
  }
  dos_id <- vv("dossiers", "id_dossier")
  dos_gs <- vv("dossiers", "id_garantie_souscrite")
  dos_sin <- vv("dossiers", "id_sinistre")
  gs_id <- vv("garanties_souscrites", "id_garantie_souscrite")
  gs_code <- vv("garanties_souscrites", "code_garantie")
  id_s <- vv("sinistres", "id_sinistre")
  surv_s <- as.numeric(vv("sinistres", "date_survenance"))
  couverture <- garanties_couverture_exclue(vue, "engagement")
  refuses <- gs_id[garanties_code_refuse(vue, "engagement")]
  code_d <- gs_code[apparier_cles(dos_gs, gs_id)]
  # dossiers possibles : retenus, non exclus, de couverture non exclue, de la garantie ou d'un code
  # refusé (lecture de Kleene, comme les rentes en service)
  k_g <- which(vue$retenu$dossiers & !exclu$dossiers & is.na(apparier_cles(dos_gs, couverture)) & cle_renseignee(dos_id) &
                 ((code_d == garantie) %in% TRUE | !is.na(apparier_cles(dos_gs, refuses))))
  # S1 : rentes non ouvertes des dossiers non clos ; rentes de classe non déterminée (arrêt)
  ra <- rentes_a_date(vue, "engagement")
  rr <- ra$rentes[!is.na(apparier_cles(ra$rentes$id_dossier, dos_id[k_g])) & !exclu$rentes[ra$rentes$ligne], , drop = FALSE]
  classe_dos <- ra$dossiers$classe[apparier_cles(rr$id_dossier, ra$dossiers$id_dossier)]
  nd_rente <- rr$id_dossier[is.na(rr$classe) | (rr$evenement_exclu & !(rr$classe %in% "extinction"))]
  non_ouvertes <- function(r, classe) r[r$classe %in% "non_ouvert" & !r$evenement_exclu & !(classe %in% "extinction"), , drop = FALSE]
  s1 <- non_ouvertes(rr, classe_dos)
  if (assure_payeur) {
    # bénéficiaire assuré (spécification de B5f, § 4.2, § 4.2 bis, § 4.3 et § 4.12, erratum 0.1.4) :
    # par dossier possible, état du sinistre à l'arrêté par l'automate de l'arrêt de travail
    # (etats_a_date(), seul automate) et cause d'un état non déterminé ; dossier clos : classe
    # `extinction` du dossier sur ses seuls événements, sortie du sinistre non lue
    # (rentes_a_date()$dossiers$classe_dossier, QB5f-18 (a) ; reouverture_dossier sans événement de
    # service : clos, QB5f-21 (a)) ; sans rente en service (.sans_rente_en_service(), seule
    # définition) ; D03a sous X (naissance de l'assuré manquante, ligne de l'assuré exclue).
    # Population : état payeur, dossier non clos, sans rente en service, assuré non exclu ; S1 : une
    # rente par dossier, la plus petite id_rente (ordre radix) des rentes non ouvertes non exclues
    # (QB5f-17 (a)) ; S2a : dossier sans rente retenue. Arrêts (parametre_non_determine, rangés
    # avec les rentes de classe non déterminée) : dossier non clos sans rente en service d'état non
    # déterminé d'une cause de .CAUSES_ND_ARRET_IJ (QB5f-15 (a)) ; classe du dossier non déterminée
    # quand elle décide (sans rente en service, état payeur, de sortie ou non déterminé ; QB5f-19 (a))
    ea <- etats_a_date(vue, garantie, "engagement")
    nd_ea <- attr(ea, "etats_non_determines")
    j_ea_g <- apparier_cles(dos_id[k_g], ea$id_dossier)
    etat_g <- ea$etat[j_ea_g]
    cause_g <- nd_ea$cause[apparier_cles(dos_id[k_g], nd_ea$id_dossier)]
    cl_g <- ra$dossiers$classe_dossier[apparier_cles(dos_id[k_g], ra$dossiers$id_dossier)]
    clos_g <- cl_g %in% "extinction"
    ouvert_g <- !is.na(cl_g) & !clos_g
    payeur_g <- etat_g %in% etats_rp
    absorbant_g <- etat_g %in% catalogue$etats$etat[catalogue$etats$absorbant %in% TRUE]
    ssm_g <- is.na(etat_g) & cause_g %in% "sortie_sans_motif"
    sans_g <- .sans_rente_en_service(ra$rentes, dos_id[k_g])
    j_rg <- apparier_cles(ra$rentes$id_dossier, dos_id[k_g])
    # classes et lignes des rentes par dossier possible : split() sur les indices de k_g (linéaire)
    f_rg <- factor(j_rg, levels = seq_along(k_g))
    classes_g <- unname(split(ra$rentes$classe, f_rg))
    aucune_g <- lengths(classes_g) == 0L
    eteinte_g <- vapply(classes_g, function(x) length(x) > 0L && all(x %in% c("non_ouvert", "extinction")) && any(x %in% "extinction"), NA)
    exclues_g <- vapply(split(ra$rentes$ligne, f_rg), function(l) length(l) > 0L && all(exclu$rentes[l]), NA, USE.NAMES = FALSE)
    i_as_d <- apparier_cles(vv("sinistres", "id_assure")[apparier_cles(dos_sin, id_s)], vv("assures", "id_assure"))
    hors_d <- !is.na(i_as_d) & is.na(vv("assures", "date_naissance")[i_as_d]) & exclu$assures[i_as_d] %in% TRUE
    hors_g <- hors_d[k_g]
    # état NA sans cause : erreur interne (l'automate rend une cause pour tout état non déterminé)
    sans_cause_g <- !is.na(j_ea_g) & is.na(etat_g) & is.na(cause_g)
    nd_g <- (ouvert_g & sans_g & cause_g %in% .CAUSES_ND_ARRET_IJ) |
      (is.na(cl_g) & sans_g & (payeur_g | absorbant_g | is.na(etat_g)))
    pop_g <- payeur_g & ouvert_g & sans_g & !hors_g
    k_p <- k_g[pop_g]
    s1 <- rr[rr$classe %in% "non_ouvert" & !rr$evenement_exclu & !is.na(apparier_cles(rr$id_dossier, dos_id[k_p])), , drop = FALSE]
    s1 <- s1[order(s1$id_dossier, s1$id_rente, method = "radix"), , drop = FALSE]
    s1 <- s1[!duplicated(s1$id_dossier), , drop = FALSE]
    k_s2 <- k_g[pop_g & aucune_g]
    k_s2 <- k_s2[order(dos_id[k_s2], method = "radix")]
    # borne de la loi de maintien (spécification de B5b, § 2.5 ; spécification de B5f, § 4.12) :
    # lignes du poste, une par garantie souscrite de ses unités (S1 et S2a), établies avant les
    # arrêts et rendues aussi par le poste arrêté (.engagement_rentes_a_constituer())
    res$borne <- .indicateurs_borne_maintien(vue, tables, catalogue, garantie, etats_rp, poste,
                                             dos_gs[apparier_cles(c(s1$id_dossier, dos_id[k_s2]), dos_id)])
    st <- data.frame(id_sinistre = dos_sin[k_s2], id_dossier = dos_id[k_s2], situation = rep("dossier_sans_rente", length(k_s2)),
                     id_garantie_souscrite = dos_gs[k_s2], versions = rep(1L, length(k_s2)), sans_famille = rep(FALSE, length(k_s2)),
                     membres = rep("", length(k_s2)), cle = dos_id[k_s2], ligne_sinistre = apparier_cles(dos_sin[k_s2], id_s),
                     conjoint_couvert = rep(NA, length(k_s2)), enfants = rep(NA_real_, length(k_s2)), stringsAsFactors = FALSE)
    # indicateur invalidite_sans_rente_en_service du poste (§ 4.12, QB5f-16) : dossiers possibles non
    # valorisés dont aucune rente n'est en service, suspendue ou de classe non déterminée, une ligne
    # par dossier (ordre radix), première cause applicable
    valorise_g <- !is.na(apparier_cles(dos_id[k_g], c(s1$id_dossier, dos_id[k_s2])))
    cause_ind <- ifelse(payeur_g & eteinte_g, "rente_eteinte_etat_payeur",
                 ifelse(payeur_g & sans_g & clos_g, "dossier_clos",
                 ifelse(payeur_g & ouvert_g & sans_g & !aucune_g & exclues_g, "rente_non_ouverte_exclue",
                 ifelse(payeur_g & ouvert_g & sans_g & hors_g, "assure_exclu",
                 ifelse(absorbant_g & ouvert_g & sans_g, "sortie_sans_rente_ouverte",
                 ifelse(ssm_g & ouvert_g & sans_g, "sortie_sans_motif", NA_character_))))))
    k_i <- which(!valorise_g & !is.na(cause_ind))
    k_i <- k_i[order(dos_id[k_g][k_i], method = "radix")]
    ind_sans_c <- .lignes_indicateurs_engagement(length(k_i), .REGLE_SANS_RENTE_EN_SERVICE, poste, garantie, NA_real_, NA_real_,
                                                TRUE, paste0("id_dossier=", dos_id[k_g][k_i], ";id_sinistre=", dos_sin[k_g][k_i],
                                                             ";cause=", cause_ind[k_i]))
  }
  saisie_s1 <- as.numeric(vv("rentes", "date_saisie"))[s1$ligne]
  # S2a, S3 : situations de `donnees` ; S2a des dossiers possibles ; S3 de sinistre non exclu, sans les
  # versions de couverture exclue (#439) ni les affiliations exclues (#454) ; S3b sous H de D13
  # seulement ; décès instruits à part, hors du poste
  if (!assure_payeur) {
    possibles <- function(x, k) x[(x$situation == "dossier_sans_rente" & !is.na(apparier_cles(x$id_dossier, dos_id[k]))) |
                                    (x$situation != "dossier_sans_rente" & !exclu$sinistres[x$ligne_sinistre]), , drop = FALSE]
    st <- possibles(situations_rentes_a_constituer(vue, garantie, "engagement"), k_g)
    instruits <- st[st$situation == "instruit", , drop = FALSE]
    st <- st[st$situation != "instruit", , drop = FALSE]
    # unités perdues par l'exclusion de leur couverture (spécification de B4bs, § 3 ; #454) : mêmes situations sans les
    # exclusions, moins celles du poste ; `perdus` : leurs dossiers possibles (S1, S2a), de couverture exclue
    code_refuse <- lignes_refus_ligne_vue(vue, "garanties_souscrites", "code_garantie")
    perdus <- which(!exclu$dossiers & !is.na(apparier_cles(dos_gs, couverture)) &
                      ((code_d == garantie) %in% TRUE | code_refuse[apparier_cles(dos_gs, gs_id)] %in% TRUE))
    rx <- ra$rentes[!is.na(apparier_cles(ra$rentes$id_dossier, dos_id[perdus])) & !exclu$rentes[ra$rentes$ligne], , drop = FALSE]
    s1_x <- non_ouvertes(rx, ra$dossiers$classe[apparier_cles(rx$id_dossier, ra$dossiers$id_dossier)])
    st_x <- possibles(situations_rentes_a_constituer(vue, garantie, "engagement", exclusions = FALSE), perdus)
    st_x <- st_x[st_x$situation != "instruit" & is.na(apparier_cles(st_x$cle, st$cle)), , drop = FALSE]
  }
  # S3b sans hypothèse D13 du poste ou de `tous` : sous S (aucune hypothèse placée), hors du poste ;
  # avec une hypothèse D13 de comptes_sociaux appliquée à la ligne pour un autre poste seulement,
  # refus de lecture R2 (declaration_manquante, comme D03c et D03f), différé après les arrêts :
  # unité gardée, valorisée à 0 d'ici là ; sans hypothèse placée, nature ou instruction refusée (D13 ne la
  # détecte pas) ou survenance inconnue : hors du poste sous `signalement` déclaré pour lui ou `tous`, sinon unité
  # gardée, qui arrête le poste (spécification de B4bs, § 2 ; #453)
  lecture_d13 <- function(st) {
    p <- rep(1, nrow(st))
    refus <- character(0)
    absente <- which(st$situation == "instruction_absente")
    if (length(absente)) {
      v13 <- h("D13", "sinistres", st$ligne_sinistre[absente])
      p[absente] <- suppressWarnings(as.numeric(v13))
      autre13 <- is.na(v13) & !is.na(hypothese_vue(vue, "D13", .REFERENTIEL_RENTE, "sinistres", st$ligne_sinistre[absente], poste,
                                                    autre_poste = TRUE))
      p[absente[autre13]] <- 0
      douteux <- (lignes_refus_ligne_vue(vue, "sinistres", "nature_sinistre") | lignes_refus_ligne_vue(vue, "sinistres", "date_survenance") |
                    lignes_refus_ligne_vue(vue, "sinistres", "date_instruction") |
                    dates_inconnues_vue(vue, "sinistres", "date_survenance"))[st$ligne_sinistre[absente]]
      if (!(.traitement_declare(plan, "D13", poste) %in% "signalement")) p[absente[douteux & is.na(v13)]] <- 0
      refus <- as.character(st$id_sinistre[absente[autre13]])
    }
    list(p = p, refus = refus)
  }
  d13 <- lecture_d13(st)
  refus_d13 <- d13$refus
  garde <- !is.na(d13$p)
  st <- st[garde, , drop = FALSE]
  p_d13 <- d13$p[garde]
  # unités
  u1 <- unique(s1$id_dossier)
  u1 <- u1[order(u1, method = "radix")]
  i_u1 <- apparier_cles(u1, dos_id)
  unites <- data.frame(cle = c(u1, st$cle), id_sinistre = c(dos_sin[i_u1], st$id_sinistre),
                       etat = c(rep("rente_non_ouverte", length(u1)), st$situation),
                       ligne_dossier = c(i_u1, apparier_cles(st$id_dossier, dos_id)),
                       id_garantie_souscrite = c(dos_gs[i_u1], st$id_garantie_souscrite),
                       versions = c(rep(1L, length(u1)), st$versions),
                       sans_famille = c(rep(FALSE, length(u1)), st$sans_famille %in% TRUE),
                       membres = c(rep("", length(u1)), st$membres), conjoint_couvert = c(rep(NA, length(u1)), st$conjoint_couvert),
                       enfants = c(rep(NA_real_, length(u1)), st$enfants), p_d13 = c(rep(1, length(u1)), p_d13),
                       stringsAsFactors = FALSE)
  unites$champ <- unname(.SITUATIONS_CONSTITUER[unites$etat])
  unites$champ[unites$etat == "dossier_sans_rente" & unites$sans_famille] <- "famille_inconnue"
  # bénéficiaire assuré : méthode sans champ (postes.csv), champ vide
  if (assure_payeur) unites$champ <- rep("", nrow(unites))
  if (anyDuplicated(unites$cle)) {
    stop("erreur interne de provie : .rentes_constituer_calcul() : cl\u00e9 d'unit\u00e9 en double (identifiant de dossier ",
         "\u00e9crit sous la forme d'une paire)", call. = FALSE)
  }
  # S2b (dossier de rente non ouvert, § 1.2) : signalé par `donnees`, jamais valorisé ; prédicat
  # unique verdict_dossier_rente_non_ouvert(), lu ici : un sinistre détecté n'est d'aucune
  # situation du poste (instruit, sans dossier de la garantie), sinon erreur interne
  if (!assure_payeur) {
    s2b <- verdict_dossier_rente_non_ouvert(vue, garantie)
    if (any(!is.na(apparier_cles(unites$id_sinistre, s2b$id_sinistre[s2b$verdict %in% TRUE])))) {
      stop("erreur interne de provie : .rentes_constituer_calcul() : sinistre de dossier de rente non ouvert (S2b) dans la ",
           "population du poste", call. = FALSE)
    }
  }
  o <- order(unites$cle, method = "radix")
  unites <- unites[o, , drop = FALSE]
  rownames(unites) <- NULL
  nu <- nrow(unites)
  i_sin <- apparier_cles(unites$id_sinistre, id_s)
  surv <- surv_s[i_sin]
  ig_u <- apparier_cles(unites$id_garantie_souscrite, gs_id)
  assure <- vv("sinistres", "id_assure")[i_sin]
  i_as <- apparier_cles(assure, vv("assures", "id_assure"))
  # lignes lues par unité (arrêt par unité, détection S2)
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  u_ct <- vv("garanties_souscrites", "id_contrat")[ig_u]
  cle_af <- ifelse(cle_renseignee(assure) & cle_renseignee(u_ct), paste(assure, u_ct, sep = "\r"), NA_character_)
  u_dos <- dos_id[unites$ligne_dossier]
  lectures <- list(lecture_unites("dossiers", "id_dossier", u_dos, lues = lues("dossiers")),
                   lecture_unites("sinistres", "id_sinistre", unites$id_sinistre, lues = lues("sinistres")),
                   lecture_unites("evenements", "id_sinistre", unites$id_sinistre, lues = lues("evenements")),
                   lecture_unites("evenements", "id_dossier", u_dos, lues = lues("evenements")),
                   lecture_unites("prestations", "id_dossier", u_dos, lues = lues("prestations")),
                   lecture_unites("rentes", "id_dossier", u_dos, lues = lues("rentes")),
                   lecture_unites("beneficiaires", "id_dossier", u_dos, lues = lues("beneficiaires")),
                   lecture_unites("famille", "id_sinistre", unites$id_sinistre, lues = lues("famille")),
                   lecture_unites("assures", "id_assure", assure, lues = lues("assures")),
                   lecture_unites("affiliations", c("id_assure", "id_contrat"), cle_af, lues = lues("affiliations")),
                   lecture_unites("contrats", "id_contrat", u_ct, lues = lues("contrats")),
                   lecture_unites("garanties_souscrites", "id_garantie_souscrite", unites$id_garantie_souscrite, s2 = FALSE),
                   lecture_unites("parametres", "id_garantie_souscrite", unites$id_garantie_souscrite, s2 = FALSE))
  # bénéficiaire assuré : ni bénéficiaires ni famille lus (comme les rentes en service)
  if (assure_payeur) lectures <- lectures[!vapply(lectures, `[[`, "", "table") %in% c("beneficiaires", "famille")]
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  # arrêt par unité (§ 4.11 de la spécification de B5f ; constat M1 de la revue finale de #392,
  # décision du mainteneur du 2026-12-21) : bénéficiaire assuré, la population et l'indicateur se
  # décident sur les dossiers possibles k_g ; une ligne refusée qui ferait sortir un dossier de la
  # population est lue par ce dossier (comme .rentes_calcul(), qui lit tous les dossiers
  # possibles) : dossiers, sinistres, evenements, rentes et assures par dossier possible
  # (identifiants triés radix) ; tables du calcul (prestations, affiliations, contrats,
  # garanties_souscrites, parametres) par les seules unités. La détection S2 garde `lectures`
  # (unités seules) ; famille : inchangée
  ids_ar <- unites$cle
  lect_ar <- lectures
  n_ar <- nu
  if (assure_payeur) {
    ids_ar <- dos_id[k_g][order(dos_id[k_g], method = "radix")]
    s_ar <- dos_sin[apparier_cles(ids_ar, dos_id)]
    as_ar <- vv("sinistres", "id_assure")[apparier_cles(s_ar, id_s)]
    u_ar <- apparier_cles(u_dos, ids_ar)
    if (anyNA(u_ar)) {
      stop("erreur interne de provie : .rentes_constituer_calcul() : unit\u00e9 hors des dossiers possibles", call. = FALSE)
    }
    lect_ar <- list(lecture_unites("dossiers", "id_dossier", ids_ar, lues = lues("dossiers")),
                    lecture_unites("sinistres", "id_sinistre", s_ar, lues = lues("sinistres")),
                    lecture_unites("evenements", "id_sinistre", s_ar, lues = lues("evenements")),
                    lecture_unites("evenements", "id_dossier", ids_ar, lues = lues("evenements")),
                    lecture_unites("prestations", "id_dossier", u_dos, unite = u_ar, lues = lues("prestations")),
                    lecture_unites("rentes", "id_dossier", ids_ar, lues = lues("rentes")),
                    lecture_unites("assures", "id_assure", as_ar, lues = lues("assures")),
                    lecture_unites("affiliations", c("id_assure", "id_contrat"), cle_af, unite = u_ar, lues = lues("affiliations")),
                    lecture_unites("contrats", "id_contrat", u_ct, unite = u_ar, lues = lues("contrats")),
                    lecture_unites("garanties_souscrites", "id_garantie_souscrite", unites$id_garantie_souscrite, unite = u_ar,
                                   s2 = FALSE),
                    lecture_unites("parametres", "id_garantie_souscrite", unites$id_garantie_souscrite, unite = u_ar, s2 = FALSE))
    n_ar <- length(ids_ar)
  }
  # dossiers possibles d'une garantie de code refusé, qui peut être celle du poste : ils lisent sa ligne (#453)
  k_ref <- k_g[!is.na(apparier_cles(dos_gs[k_g], refuses))]
  lect_ar <- c(lect_ar, list(lecture_unites("garanties_souscrites", "id_garantie_souscrite", dos_gs[k_ref], unite = n_ar + seq_along(k_ref),
                                            s2 = FALSE)))
  ids_ar <- c(ids_ar, dos_id[k_ref])
  n_ar <- n_ar + length(k_ref)
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  ar <- arret_refus_ligne(vue, pa_tout, paste(garantie, poste, sep = "/"), "engagement", n_ar, lect_ar, ids_ar, listees)
  res$expose <- ar$lignes
  motif_bilan <- pa_tout$postes$motif_arret[pa_tout$postes$garantie == garantie & pa_tout$postes$poste == poste]
  if (length(motif_bilan) == 1L && !is.na(motif_bilan)) return(arreter(motif_bilan, NA_character_))
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  if (length(k_ref)) {
    stop("erreur interne de provie : .rentes_constituer_calcul() : dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9",
         call. = FALSE)
  }
  # ouverture_service n'est pas programmable (types_evenements.csv) : une rente non ouverte dont la
  # date d'ouverture est visible à l'arrêté est exclue par la vue (D02b sous H : visible à son effet
  # seulement ; D02c : effet postérieur à l'extraction, ligne refusée, poste arrêté ci-dessus) ; le
  # montant est toujours reconstitué (spécification de B4b, § 4.4 ; avis d'actuary, Q1)
  if (any(!is.na(s1$date_ouverture))) {
    stop("erreur interne de provie : .rentes_constituer_calcul() : rente non_ouvert dont la date d'ouverture est visible (",
         s1$id_rente[!is.na(s1$date_ouverture)][1L], ")", call. = FALSE)
  }
  if (assure_payeur && any(sans_cause_g)) {
    stop("erreur interne de provie : .rentes_constituer_calcul() : \u00e9tat non d\u00e9termin\u00e9 sans cause (dossier ",
         dos_id[k_g][sans_cause_g][1L], ")", call. = FALSE)
  }
  pnd <- sort(c(as.character(nd_rente), unites$cle[unites$versions != 1L | is.na(ig_u) | is.na(surv)],
                if (assure_payeur) as.character(dos_id[k_g][nd_g])), method = "radix")
  if (length(pnd)) return(arreter("parametre_non_determine", pnd[1L]))
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, poste, "engagement", nu, lectures)
  # début du service : premier jour du mois qui suit la survenance (debut_service
  # mois_suivant_survenance) ; bénéficiaire assuré (spécification de B5f, § 4.6, QB5f-3 (a)) : date
  # d'entrée dans l'état payeur rendue par l'automate, au jour près (debut_service entree_etat)
  if (assure_payeur) {
    if (!identical(dc$parametres$debut_service, "entree_etat")) {
      stop("erreur interne de provie : .rentes_constituer_calcul() : debut_service ", format(dc$parametres$debut_service),
           " sans branche de calcul pour un b\u00e9n\u00e9ficiaire assur\u00e9 (plan valid\u00e9)", call. = FALSE)
    }
    debut_u <- as.numeric(ea$date_entree_etat)[apparier_cles(unites$cle, ea$id_dossier)]
  } else {
    debut_u <- as.numeric(ajouter_mois(as.numeric(.premier_du_mois(structure(surv, class = "Date"))), 1L))
  }
  # assiette de l'affiliation qui couvre la survenance (une unité de famille connue sans
  # bénéficiaire n'a aucun montant à reconstituer)
  a_reconstituer <- !(unites$etat == "dossier_sans_rente" & unites$champ == "famille_connue" & !nzchar(unites$membres))
  aa <- .assiette_affiliation(vue, assure, u_ct, vv("garanties_souscrites", "college")[ig_u], surv, poste)
  aa$arret[!a_reconstituer] <- NA_character_
  # assiette en attente d'un refus de lecture D03c (levé après les arrêts du calcul) : valorisée à
  # 0 d'ici là
  assiette_u <- ifelse(is.na(aa$assiette) & !is.na(aa$refus), 0, aa$assiette)
  if (any(!is.na(aa$arret))) {
    k <- which(!is.na(aa$arret))[1L]
    return(arreter(aa$arret[k], unites$cle[k]))
  }
  # codes de l'unité : D03c (assiette sous le salaire déclaré), D03d (hypothèse placée sur
  # l'assuré, champ famille_inconnue), D13 (instruction absente)
  h_d03d <- h("D03d", "assures", ifelse(is.na(i_as), 0L, i_as))
  d03d <- unites$champ == "famille_inconnue" & !is.na(i_as) & h_d03d %in% "regle"
  # sans hypothèse D03d du poste ou de `tous`, avec une hypothèse D03d de comptes_sociaux appliquée
  # à l'assuré pour un autre poste seulement : refus de lecture R2 (declaration_manquante, comme
  # D03c et D03f), différé après les arrêts ; plus petit assuré en cause
  d03d_autre <- unites$champ == "famille_inconnue" & !is.na(i_as) & is.na(h_d03d) &
    !is.na(hypothese_vue(vue, "D03d", .REFERENTIEL_RENTE, "assures", ifelse(is.na(i_as), 0L, i_as), poste, autre_poste = TRUE))
  refus_d03d <- as.character(assure[d03d_autre])
  codes_u <- joindre_codes(ifelse(aa$d03c & a_reconstituer, "D03c", ""), ifelse(d03d, "D03d", ""),
                           ifelse(unites$etat == "instruction_absente", "D13", ""))
  # bénéficiaires : une ligne par membre (famille_connue) ou bénéficiaire fictif (famille_inconnue)
  gabarit <- function(k, id_rente, membre) .gabarit_rente_constituer(id_rente, unites$cle[k], membre, unites$id_sinistre[k])
  lignes_r <- list()
  sexe_as <- vv("assures", "sexe")[i_as]
  nai_as <- as.numeric(vv("assures", "date_naissance")[i_as])
  for (k in seq_len(nu)) {
    extra <- data.frame(ig = ig_u[k], debut_service = debut_u[k], assiette = if (a_reconstituer[k]) assiette_u[k] else NA_real_,
                        poids = 1, fictif = FALSE, f_lien = NA_character_, f_naissance = structure(NA_real_, class = "Date"),
                        f_sexe = NA_character_, f_situation = NA_character_, stringsAsFactors = FALSE)
    if (unites$etat[k] == "rente_non_ouverte") {
      x <- s1[s1$id_dossier == unites$cle[k], names(gabarit(1L, "", NA_character_)), drop = FALSE]
      e <- extra[rep(1L, nrow(x)), , drop = FALSE]
      lignes_r[[length(lignes_r) + 1L]] <- cbind(x, e)
    } else if (assure_payeur) {
      # S2a d'un bénéficiaire assuré : une rente, celle de l'assuré du sinistre (aucun membre)
      lignes_r[[length(lignes_r) + 1L]] <- cbind(gabarit(k, paste0(unites$cle[k], "\rassure"), NA_character_), extra)
    } else if (unites$champ[k] == "famille_connue") {
      m <- eclater_champ(unites$membres[k])
      if (length(m)) lignes_r[[length(lignes_r) + 1L]] <- cbind(gabarit(k, paste0(unites$cle[k], "\r", m), m),
                                                                extra[rep(1L, length(m)), , drop = FALSE])
    } else {
      # bénéficiaire fictif et poids d'ouverture (§ 4.5)
      poids <- if (unites$etat[k] == "dossier_sans_rente") {
        if (plusieurs) max(1, tau) else 1
      } else if (d03d[k]) {
        tau
      } else if (plusieurs) {
        if (is.na(unites$enfants[k])) tau else unites$enfants[k]
      } else {
        as.numeric(unites$conjoint_couvert[k] %in% TRUE)
      }
      extra$poids <- poids * unites$p_d13[k]
      extra$fictif <- TRUE
      if (plusieurs) {
        extra$f_lien <- "enfant"
        extra$f_situation <- sf$situation_enfant
      } else {
        extra$f_lien <- LIENS_CONJOINTS[1L]
        extra$f_naissance <- structure(naissance_imputee_conjoint(nai_as[k], sf$ecart_age_conjoint, surv[k]), class = "Date")
        extra$f_sexe <- .sexe_conjoint_fictif(sf$sexe_conjoint, sexe_as[k])
      }
      lignes_r[[length(lignes_r) + 1L]] <- cbind(gabarit(k, paste0(unites$cle[k], "\rfictif"), NA_character_), extra)
    }
  }
  r <- do.call(rbind, c(list(cbind(gabarit(1L, "", NA_character_), data.frame(
    ig = 0L, debut_service = 0, assiette = 0, poids = 0, fictif = FALSE, f_lien = "", f_naissance = structure(0, class = "Date"),
    f_sexe = "", f_situation = "", stringsAsFactors = FALSE))[0L, , drop = FALSE]), lignes_r))
  rownames(r) <- NULL
  # second décès (D10 (f), S1 ; décision du mainteneur du 8 décembre 2026) : un second_deces ne
  # s'attache pas à un membre ; lu seulement si le sinistre n'a qu'une rente de conjoint non
  # éteinte, toutes classes comprises (non_ouvert, service, suspension ; rentes retenues de
  # rentes_a_date(), classe non déterminée non comptée, comme conjoints_non_eteints) ; sinon,
  # second décès présent : arrêt famille_non_determinee de la rente (§ 4.7, comme D10f en P5).
  # Classe non éteinte lue par la colonne non_eteinte de rentes_a_date() (NA si la classe l'est) ;
  # appariement par sinistre sous la règle de la clé vide (M396) : une clé vide ne compte rien
  conj_ne <- (gs_code[apparier_cles(dos_gs[apparier_cles(ra$rentes$id_dossier, dos_id)], gs_id)] == "rente_conjoint") %in% TRUE &
    (ra$rentes$non_eteinte %in% TRUE | ra$rentes$classe %in% "non_ouvert")
  sin_conj <- as.character(ra$rentes$id_sinistre)
  conj_ne <- conj_ne & cle_renseignee(sin_conj)
  n_conj <- vapply(as.character(r$id_sinistre), function(s) sum(conj_ne & sin_conj == s, na.rm = TRUE), 0L, USE.NAMES = FALSE)
  s1_r <- !is.na(r$ligne)
  sd_present <- s1_r & !is.na(r$date_second_deces)
  r$second_deces_nd <- sd_present & n_conj != 1L
  # décès connu d'un bénéficiaire (S1, S2a avec famille ; décision du mainteneur du 8 décembre
  # 2026, CR1 et son complément) : le plus ancien de famille.date_deces et, pour S1, du décès
  # connu ailleurs (date_deces_connu) et du second décès lu ci-dessus ; lu comme un fait s'il est
  # au plus tard à l'arrêté, quelle que soit sa position par rapport à la survenance : mois dus
  # jusqu'au mois du décès inclus (convention de D07a), sans code ; décès au plus tard à la
  # survenance : aucun mois dû (le service commence le mois qui suit), valeur 0, unité gardée
  # (décès le jour de la survenance : membre vivant à la survenance, éligible en S2a, spécification
  # de B4b, § 4.2, erratum 1.0.6 ; décès antérieur : en S2a, membre non éligible, rien ne change) ;
  # postérieur à l'arrêté : non lu
  i_fd <- apparier_cles(r$id_membre, vv("famille", "id_membre"))
  dd <- suppressWarnings(pmin(as.numeric(vv("famille", "date_deces"))[i_fd],
                              ifelse(s1_r, as.numeric(r$date_deces_connu), NA_real_),
                              # garde redondante : une rente à second décès présent et n_conj != 1 est
                              # arrêtée (second_deces_nd) avant toute lecture des fins ; gardée par sûreté
                              ifelse(sd_present & n_conj == 1L, as.numeric(r$date_second_deces), NA_real_), na.rm = TRUE))
  dd[r$fictif | !(dd <= as.numeric(a)) %in% TRUE] <- NA_real_
  r$deces_beneficiaire <- structure(dd, class = "Date")
  if (assure_payeur) {
    # bénéficiaire assuré (spécification de B5f, § 4.7 et § 6, QB5f-14 (a)) : décès connu de l'assuré lu
    # comme un fait (règle de CR1), S1 comme S2a : date indemnites_a_date()$dossiers$date_deces_connu
    # (cas (i) de D07 (a), au plus l'arrêté), jamais celle de rentes_a_date() ; date non déterminée
    # (deces_non_determine) : arrêt par .rentes_calcul() ; D07a non lu
    dd_dos <- indemnites_a_date(vue, "engagement")$dossiers
    j_dd <- apparier_cles(r$id_dossier, dd_dos$id_dossier)
    r$deces_beneficiaire <- structure(as.numeric(dd_dos$date_deces_connu)[j_dd], class = "Date")
    r$deces_non_determine <- dd_dos$deces_non_determine[j_dd] %in% TRUE
  }
  calc <- .rentes_calcul(vue, plan, tables, catalogue, garantie, poste, p_rente, p_echus,
                         constituer = list(unites = data.frame(unites[c("cle", "id_sinistre")], id_assure = assure,
                                                               stringsAsFactors = FALSE),
                                           rentes = r, decl = if (assure_payeur) dc$parametres else dc$famille_connue$parametres,
                                           loi_fictif = sf$loi_age_enfant, etats = if (assure_payeur) ea))
  if (!is.na(calc$arret)) return(arreter(calc$arret, calc$identifiant))
  # refus de lecture différés : tous les R2 (declaration_manquante) avant tout R1 (plan_incomplet)
  # (spécification de B2, § 6.2) ; R2 dans l'ordre D03c (assiette), D03d et D13 (hypothèse pour un
  # autre poste seulement), D03b et D03h du calcul par rente ; R1 dans l'ordre D03c (collège
  # absent), D03b du calcul par rente (clé absente). L'ordre entre motifs d'un même rang est un
  # jugement d'expert de rang (aucun texte ne le fixe)
  ref_d03c <- aa[a_reconstituer, , drop = FALSE]
  refus_d03c <- any(!is.na(ref_d03c$refus))
  if (refus_d03c || length(refus_d03d) || length(refus_d13) || !is.null(calc$refus)) {
    res$refus <- function() {
      if (refus_d03c) .refuser_lecture_d03c(ref_d03c, poste, "R2")
      if (length(refus_d03d)) {
        premier <- sort(refus_d03d, method = "radix")[1L]
        refuser(paste0("engagement : situation familiale absente ou p\u00e9rim\u00e9e de l'assur\u00e9 ", premier,
                       " sans hypoth\u00e8se D03d d\u00e9clar\u00e9e pour ", poste, " ou tous (comptes_sociaux), ",
                       "hypoth\u00e8se d\u00e9clar\u00e9e pour un autre poste seulement"),
                "declaration_manquante", module = "engagement", table = "assures", colonne = "situation_familiale",
                identifiants = premier)
      }
      if (length(refus_d13)) {
        premier <- sort(refus_d13, method = "radix")[1L]
        refuser(paste0("engagement : instruction absente du sinistre ", premier, " sans hypoth\u00e8se D13 d\u00e9clar\u00e9e pour ",
                       poste, " ou tous (comptes_sociaux), hypoth\u00e8se d\u00e9clar\u00e9e pour un autre poste seulement"),
                "declaration_manquante", module = "engagement", table = "sinistres", colonne = "date_instruction",
                identifiants = premier)
      }
      if (!is.null(calc$refus)) calc$refus("R2")
      if (refus_d03c) .refuser_lecture_d03c(ref_d03c, poste, "R1")
      if (!is.null(calc$refus)) calc$refus("R1")
    }
    return(res)
  }
  date_entree <- ifelse(unites$etat == "rente_non_ouverte",
                        vapply(unites$cle, function(d) suppressWarnings(min(saisie_s1[s1$id_dossier == d])), 0),
                        ifelse(unites$etat == "dossier_sans_rente", as.numeric(vv("dossiers", "date_ouverture")[unites$ligne_dossier]),
                               as.numeric(vv("sinistres", "date_declaration")[i_sin])))
  res$unites <- data.frame(cle = unites$cle, id_sinistre = unites$id_sinistre, id_garantie_souscrite = unites$id_garantie_souscrite,
                           champ = unites$champ, etat = unites$etat,
                           date_entree_etat = structure(as.numeric(date_entree), class = "Date"), s2 = s2, codes = codes_u,
                           stringsAsFactors = FALSE)
  res$calc <- calc
  # bénéficiaire assuré : lignes invalidite_sans_rente_en_service du poste (§ 4.12), poste calculé
  if (assure_payeur) res$indicateurs <- ind_sans_c
  else {
    res$sans_dossier <- .indicateurs_contrat_sans_dossier(vue, poste, garantie, instruits, s2b$id_sinistre[s2b$verdict %in% TRUE])
    # unité perdue que D13 aurait mise hors du poste : aucune ligne
    res$perdues <- .indicateurs_couverture_exclue(poste, garantie, c(s1_x$id_dossier, st_x$cle[!is.na(lecture_d13(st_x)$p)]))
  }
  res
}

# Lignes d'indicateur contrat_sans_dossier_rente du poste calculé des rentes à constituer (spécification de B4bs, § 1 ;
# #450), une par unité, triées par clé (octets) : décès instruit qui ouvre droit à la rente, ou peut l'ouvrir (condition de
# famille indéterminée), sur un contrat où il n'a aucun dossier de la garantie ; la rente n'est pas valorisée.
# `instruits` : lignes `instruit` de situations_rentes_a_constituer() ; condition de famille de la version :
# verdict_dossier_rente_non_ouvert(), argument `unites`. `signales` : sinistres que le même prédicat, lu par sinistre,
# dit remplir la condition (bilan, dossier_rente_non_ouvert).
.indicateurs_contrat_sans_dossier <- function(vue, poste, garantie, instruits, signales) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  gs <- "garanties_souscrites"
  contrat <- function(ids) vv(gs, "id_contrat")[apparier_cles(ids, vv(gs, "id_garantie_souscrite"))]
  code <- function(ids) vv(gs, "code_garantie")[apparier_cles(ids, vv(gs, "id_garantie_souscrite"))]
  paire <- function(sinistre, ids) paste(sinistre, contrat(ids), sep = "\r")
  d <- which(vue$retenu$dossiers & code(vv("dossiers", "id_garantie_souscrite")) %in% garantie)
  avec <- paire(vv("dossiers", "id_sinistre")[d], vv("dossiers", "id_garantie_souscrite")[d])
  x <- instruits[code(instruits$id_garantie_souscrite) %in% garantie & is.na(apparier_cles(instruits$id_sinistre, signales)) &
                   is.na(apparier_cles(paire(instruits$id_sinistre, instruits$id_garantie_souscrite), avec)), , drop = FALSE]
  droit <- verdict_dossier_rente_non_ouvert(vue, garantie, unites = data.frame(
    sinistre = x$ligne_sinistre, version = apparier_cles(x$id_garantie_souscrite, vv(gs, "id_garantie_souscrite"))))
  cles <- sort(x$cle[!(droit %in% FALSE)], method = "radix")
  .lignes_indicateurs_engagement(length(cles), "contrat_sans_dossier_rente", poste, garantie, NA_real_, NA_real_, TRUE,
                                 paste0("id_dossier=", cles, recycle0 = TRUE))
}

# Lignes d'indicateur unite_couverture_exclue du poste calculé des rentes à constituer (spécification de B4bs, § 3 ;
# #454), une par unité de clé dans `cles`, triées par clé (octets) : unité que le poste aurait comptée, valorisée ou
# arrêtée par une valeur refusée, sans l'exclusion pour `engagement` de l'affiliation, du contrat ou de la version qui la
# couvre, et que nul autre élément de même version ne couvre. Une rente dont l'état à l'arrêté n'est pas déterminé n'en est
# pas une : elle peut être en service (spécification de B4bs, § 3, limite 5).
.indicateurs_couverture_exclue <- function(poste, garantie, cles) {
  cles <- sort(unique(cles), method = "radix")
  .lignes_indicateurs_engagement(length(cles), "unite_couverture_exclue", poste, garantie, NA_real_, NA_real_, TRUE,
                                 paste0("id_dossier=", cles, recycle0 = TRUE))
}

# Méthode et statut de la cellule d'un poste à champs : « champ:méthode » de chaque champ de `champs`, joints par « ; »
# (`methode_champ` : méthode d'un champ ; champ "" : sans préfixe) ; `recommandee` si toutes le sont.
.methode_cellule <- function(catalogue, garantie, poste, champs, methode_champ) {
  m <- vapply(champs, methode_champ, "", USE.NAMES = FALSE)
  st <- vapply(seq_along(champs), function(k) statut_methode_catalogue(catalogue, garantie, poste, champs[k], m[k]), "")
  list(methode = paste(ifelse(nzchar(champs), paste0(champs, ":", m), m), collapse = ";"),
       statut = if (all(st == "recommandee")) "recommandee" else "alternative")
}

# Branche du poste des rentes à constituer (ADR 0014, points 10 et 31 ; spécification de B4b,
# § 4.1, § 4.4 à § 4.8) : méthodes vap_rente_reconstituee (champ famille_connue) et
# ouverture_ponderee (champ famille_inconnue), qui se partagent la population
# (.rentes_constituer_calcul() ; S2b, dossier de rente non ouvert, signalé par `donnees` et lu par
# verdict_dossier_rente_non_ouvert(), n'est jamais valorisé). Termes futurs et échus dans le poste
# (PSAP vie, D1). Rend
# list(cellules, dossiers, echeanciers, indicateurs, unites_sans_dossier) aux formes de l'ADR 0010,
# point 6 (unites_sans_dossier : cle, id_sinistre, id_garantie_souscrite des unités S3, lu par
# l'orchestration pour leur segment, segments_vue()) : une ligne de `dossiers` par unité (etat : code de la situation ; date_entree_etat : saisie de la rente,
# ouverture du dossier ou déclaration du sinistre ; methode : méthode du champ ; montant : somme
# commune des lignes pondérées de ses bénéficiaires ; hypotheses_defaut : D03a, D03c, D03d, D13 et
# codes S2) ; échéancier de toutes les lignes, clé de l'unité ; indicateurs : bénéficiaire
# désigné comme l'assuré (.indicateurs_membre_assure(), #436), contrat sans dossier de rente d'un décès instruit
# (.indicateurs_contrat_sans_dossier(), #450), unité de couverture exclue (.indicateurs_couverture_exclue(),
# #454), et ceux du bénéficiaire assuré. Statut d'une
# unité : famille_connue, le plus faible de ses rentes, jugement_expert sous une hypothèse par
# défaut, une hypothèse de la vue ou un point lu hors des axes ; famille_inconnue, jugement_expert.
# Méthode de la cellule : « champ:méthode » des champs présents parmi les unités (les deux sans
# unité), joints par « ; » ; méthode sans champ (bénéficiaire assuré, postes.csv) : la méthode du
# poste (plan$postes[[garantie]][[poste]]$methode).
# Bénéficiaire assuré (spécification de B5f, § 4.10 et § 4.12) : indicateurs, dans l'ordre, ligne
# ANC_143_12 du poste (garantie d'une famille de FAMILLES_ANC_143_12, taux du poste), lignes
# borne_loi_maintien des garanties souscrites des unités (rendues l'une et l'autre aussi par le poste
# arrêté), lignes invalidite_sans_rente_en_service (.rentes_constituer_calcul(), poste calculé
# seulement), lignes du noyau (hors axes).
.engagement_rentes_a_constituer <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  dc <- plan$postes[[garantie]][[poste]]
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  champs_cat <- unique(methodes_poste(ligne_cat$methodes, poste, "methodes", ligne_cat$composantes)$champ)
  # méthode d'un champ ; champ "" : méthode sans champ, noeud du poste (règle de .v_poste() de `plan`)
  methode_champ <- function(ch) if (nzchar(ch)) dc[[ch]]$methode else dc$methode
  methode_cellule <- function(champs) .methode_cellule(catalogue, garantie, poste, champs, methode_champ)
  # ligne ANC_143_12 du poste d'une garantie d'une famille de FAMILLES_ANC_143_12 (spécification de
  # B5f, § 4.10 ; règle de .engagement_rentes()), rendue aussi par un poste arrêté
  ind_anc <- .indicateurs_vides()
  if (catalogue$garanties$famille_garanties[catalogue$garanties$code_garantie == garantie] %in% FAMILLES_ANC_143_12) {
    st <- plan$tables$serie_tme
    ind_anc <- indicateur_anc_143_12(tables$serie_tme, vue$bilan$vue$date_arrete, st$decalage_publication_mois,
                                     st$fin_fenetre_143_12, plan$taux[[garantie]][[poste]][[.REFERENTIEL_RENTE]], poste,
                                     garantie, as.character(valeurs_vue(vue, "extraction", "type_organisme"))[1L])
  }
  calc <- .rentes_constituer_calcul(vue, plan, tables, catalogue, garantie, poste)
  # lignes borne_loi_maintien (bénéficiaire assuré), après ANC_143_12, rendues aussi par le poste arrêté
  if (!is.null(calc$borne)) {
    ind_anc <- rbind(ind_anc, calc$borne)
    rownames(ind_anc) <- NULL
  }
  if (!is.na(calc$arret)) {
    mc <- methode_cellule(champs_cat)
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_,
                    mc$methode, mc$statut, NA_character_, calc$arret)
    attr(cel, "identifiant_arret") <- calc$identifiant
    if (length(calc$expose)) attr(cel, "refus_ligne") <- calc$expose
    return(list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = ind_anc))
  }
  if (!is.null(calc$refus)) calc$refus()
  u <- calc$unites
  rr <- calc$calc$rentes
  e <- calc$calc$echeancier
  valeur <- function(d) {
    k <- rr$cle == d
    somme_montants(c(rr$valeur_futurs[k], rr$valeur_echus[k]))$montant
  }
  montants <- vapply(u$cle, valeur, 0, USE.NAMES = FALSE)
  codes_r <- vapply(u$cle, function(d) joindre_codes(paste(c(rr$codes_futurs[rr$cle == d], rr$codes_echus[rr$cle == d]), collapse = ";")),
                    "", USE.NAMES = FALSE)
  codes_u <- joindre_codes(codes_r, u$codes, u$s2)
  statut <- vapply(seq_len(nrow(u)), function(k) {
    if (u$champ[k] == "famille_inconnue") return("jugement_expert")
    statut_le_plus_faible(c(rr$statut[rr$cle == u$cle[k]], if (nzchar(codes_u[k]) || any(rr$hors_axes_lu[rr$cle == u$cle[k]])) "jugement_expert"))
  }, "")
  champs <- champs_cat[champs_cat %in% u$champ]
  mc <- methode_cellule(if (length(champs)) champs else champs_cat)
  somme <- somme_montants(montants)
  if (somme$non_fini) {
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_,
                    mc$methode, mc$statut, NA_character_, "montant_non_fini")
    attr(cel, "identifiant_arret") <- NA_character_
    if (length(calc$expose)) attr(cel, "refus_ligne") <- calc$expose
    return(list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = ind_anc))
  }
  nu <- nrow(u)
  dossiers <- data.frame(id_dossier = u$cle, id_sinistre = u$id_sinistre, garantie = rep(garantie, nu),
                         referentiel = rep(.REFERENTIEL_RENTE, nu), poste = rep(poste, nu), etat = u$etat,
                         date_entree_etat = u$date_entree_etat, montant = as.double(montants),
                         methode = vapply(u$champ, methode_champ, "", USE.NAMES = FALSE),
                         statut_resultat = statut, hypotheses_defaut = codes_u, stringsAsFactors = FALSE)[COLONNES_DOSSIERS]
  rownames(dossiers) <- NULL
  echeanciers <- .echeancier_vide()
  if (!is.null(e) && nrow(e)) {
    echeanciers <- data.frame(cle = e$cle, garantie = rep(garantie, nrow(e)), referentiel = rep(.REFERENTIEL_RENTE, nrow(e)),
                              poste = rep(poste, nrow(e)), date = e$date, etat = e$etat, type_flux = e$type_flux, flux = e$flux,
                              probabilite = e$probabilite, actualisation = e$actualisation, valeur_actuelle = e$valeur_actuelle,
                              stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
  }
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nu, mc$methode,
                  mc$statut, statut_le_plus_faible(statut), NA_character_)
  if (length(calc$expose)) attr(cel, "refus_ligne") <- calc$expose
  # unités sans dossier de la base (S3, clé composite) : rangées par segments_vue() comme le
  # dossier qu'elles désignent (sinistre, garantie souscrite de la version)
  s3 <- u$etat %in% c("instruction_pendante", "instruction_absente")
  sans_dossier <- data.frame(cle = u$cle[s3], id_sinistre = u$id_sinistre[s3], id_garantie_souscrite = u$id_garantie_souscrite[s3],
                             stringsAsFactors = FALSE)
  # indicateurs (bénéficiaire assuré ; vides sinon) : ANC_143_12 et borne_loi_maintien, puis
  # invalidite_sans_rente_en_service (.rentes_constituer_calcul()), puis lignes du noyau ; bénéficiaire
  # désigné comme l'assuré décédé (#436), toute garantie ; puis contrat_sans_dossier_rente (#450) et
  # unite_couverture_exclue (#454)
  indicateurs <- rbind(ind_anc, if (!is.null(calc$indicateurs)) calc$indicateurs, calc$calc$indicateurs,
                       .indicateurs_membre_assure(vue, poste, garantie, rr$cle, u$id_sinistre[apparier_cles(rr$cle, u$cle)], rr$id_membre),
                       calc$sans_dossier, calc$perdues)
  rownames(indicateurs) <- NULL
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs,
       unites_sans_dossier = sans_dossier)
}

# --- Indemnités journalières en cours : adaptateur du noyau (spécification de B5, § 5.2 à § 5.7 ; #345) --

# Motifs d'arrêt d'une unité des indemnités journalières, dans l'ordre de priorité de la
# spécification de B5, § 5.7 : celui de l'adaptateur, puis ceux du noyau (.ARRETS_VAP_RENTE).
.ARRETS_IJ <- c("parametre_non_determine", .ARRETS_VAP_RENTE)
# Situations d'une unité (spécification de B5, § 5.2 ; QB5-5 (a)) : S1 service ouvert (sans ligne
# d'indicateur), S1s service suspendu, S2 service non ouvert, S3 service éteint, S4 sorti avec des
# échus non payés ; valeurs écrites dans le détail de la ligne situation_indemnites.
.SITUATIONS_IJ <- c(S1 = "service_ouvert", S1s = "service_suspendu", S2 = "service_non_ouvert", S3 = "service_eteint",
                    S4 = "sorti_echus")
# Causes de etats_non_determines qui arrêtent l'unité (critère 8 du § 4.5 ; § 5.10, point 5) ;
# sortie_sans_motif met le dossier hors de la population (D05).
.CAUSES_ND_ARRET_IJ <- c("date_inconnue", "rechute_apres_sortie_sans_motif", "sans_entree")

# Population commune des postes de l'arrêt de travail de la garantie `garantie` (spécification de
# B5, § 5.2 ; spécification de B5e, § 5.4 : même population, mêmes exclusions et mêmes arrêts que le
# poste des indemnités journalières, une seule implémentation, extraite de .engagement_indemnites()
# sans changer ce poste) : dossiers retenus de la garantie (ou de code de garantie refusé, lecture de
# Kleene), non exclus pour engagement, de couverture non exclue, hors D05 (sortie sans motif) ; état
# de l'automate du sinistre (etats_a_date(), attributs lus avant tout sous-ensemble, critère (iii)) ;
# situation S1, S1s, S2, S3 (état incapacite) ou S4 (sorti avec des indemnités échues non payées) ;
# unités non déterminées (`nd`). Rend list(etats : lignes des unités (population ou non
# déterminées), triées par dossier, situation, nd, sit_ij, premier_non_paye, survenance_sin (alignés
# sur `etats`), ij (indemnites_a_date()), hors_delai (attribut rechutes_hors_delai), dos_id, dos_gs,
# gs_id (colonnes de la vue), k_cr (lignes de dossiers de code de garantie refusé)).
.population_arret <- function(vue, garantie) {
  a <- vue$bilan$vue$date_arrete
  an <- as.numeric(a)
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  exclu <- vue$exclu$engagement
  # états de l'automate du sinistre et leurs attributs, lus avant tout sous-ensemble (critère (iii))
  etats <- etats_a_date(vue, garantie, "engagement")
  hors_delai <- attr(etats, "rechutes_hors_delai")
  non_det <- attr(etats, "etats_non_determines")
  delai_nd <- attr(etats, "rechutes_delai_non_determine")
  # population (comme .engagement_capital()) : dossiers appariés, puis dossiers de code de garantie
  # refusé (lignes de même forme, valeurs NA hors des clés), hors dossiers exclus et couverture exclue
  dos_id <- vv("dossiers", "id_dossier")
  dos_gs <- vv("dossiers", "id_garantie_souscrite")
  gs_id <- vv("garanties_souscrites", "id_garantie_souscrite")
  i_dos <- apparier_cles(etats$id_dossier, dos_id)
  etats <- etats[!is.na(i_dos), , drop = FALSE]
  i_dos <- i_dos[!is.na(i_dos)]
  k_cr <- which(vue$retenu$dossiers & !is.na(apparier_cles(dos_gs, gs_id[garanties_code_refuse(vue, "engagement")])) &
                  cle_renseignee(dos_id))
  k_cr <- k_cr[is.na(apparier_cles(dos_id[k_cr], etats$id_dossier))]
  code_refuse <- etats[rep(NA_integer_, length(k_cr)), , drop = FALSE]
  code_refuse$id_dossier <- dos_id[k_cr]
  code_refuse$id_sinistre <- vv("dossiers", "id_sinistre")[k_cr]
  etats <- rbind(etats, code_refuse)
  rownames(etats) <- NULL
  i_dos <- c(i_dos, k_cr)
  couverture <- !is.na(apparier_cles(dos_gs[i_dos], garanties_couverture_exclue(vue, "engagement")))
  # D05 (sortie sans motif) : hors population, avant les lignes lues par unité (§ 5.10, point 5)
  d05 <- !is.na(apparier_cles(etats$id_dossier, non_det$id_dossier[non_det$cause == "sortie_sans_motif"]))
  garde <- !exclu$dossiers[i_dos] & !couverture & !d05
  etats <- etats[garde, , drop = FALSE]
  i_dos <- i_dos[garde]
  o <- order(etats$id_dossier, method = "radix")
  etats <- etats[o, , drop = FALSE]
  i_dos <- i_dos[o]
  rownames(etats) <- NULL
  n <- nrow(etats)
  ij <- indemnites_a_date(vue, "engagement")
  j_ij <- apparier_cles(etats$id_dossier, ij$dossiers$id_dossier)
  sit_ij <- ij$dossiers[j_ij, , drop = FALSE]
  survenance_sin <- as.numeric(vv("sinistres", "date_survenance"))[apparier_cles(etats$id_sinistre, vv("sinistres", "id_sinistre"))]
  # situation (§ 5.2) : S1 à S3 selon la classe de service (.statut_service(), seule
  # implémentation) sous l'état incapacite ; une rechute postérieure à l'extinction sans nouvelle
  # ouverture est un service non ouvert (S2, début à la rechute) ; S4 : état de sortie, sortie de
  # l'incapacité connue (indemnites_a_date()), premier jour non payé antérieur à la sortie (ou paiement
  # sans période), sans condition de montant : un montant absent ou non déterminé rend l'unité non
  # déterminée (arrêt), jamais hors de la population
  premier_non_paye <- pmax(as.numeric(sit_ij$ouverture), as.numeric(sit_ij$fin_payee) + 1, na.rm = TRUE)
  situation <- rep(NA_character_, n)
  incap <- etats$etat %in% "incapacite"
  rechute_ap <- incap & sit_ij$classe %in% "extinction" & !is.na(sit_ij$rechute) &
    as.numeric(sit_ij$rechute) >= as.numeric(sit_ij$date_classe)
  situation[incap] <- c(service = "S1", suspension = "S1s", non_ouvert = "S2", extinction = "S3")[sit_ij$classe[incap]]
  situation[rechute_ap] <- "S2"
  sortis <- which(etats$etat %in% c("clos", "deces", "retraite", "invalidite") & !is.na(sit_ij$sortie_incapacite))
  for (i in sortis) {
    sortie <- as.numeric(sit_ij$sortie_incapacite[i])
    if ((premier_non_paye[i] < sortie) %in% TRUE || any(ij$paiements_sans_periode$id_dossier == etats$id_dossier[i])) {
      situation[i] <- "S4"
    }
  }
  # unités non déterminées (état, date d'entrée, montant, délai de rechute, classe) : unités de
  # l'arrêt par unité (`lit_par`) et arrêtées parametre_non_determine
  nd_cause <- !is.na(apparier_cles(etats$id_dossier, non_det$id_dossier[non_det$cause %in% .CAUSES_ND_ARRET_IJ]))
  nd_delai <- !is.na(apparier_cles(etats$id_dossier, delai_nd$id_dossier))
  nd_ij <- if (n) ij_non_determine_vue(vue, "engagement", etats$id_dossier, etats$id_sinistre) else logical(0)
  # montant en vigueur ou délai de rechute (absent ou refusé ; décision Q1 (a) du mainteneur, #345)
  # non déterminés : unité de la population (S1 à S4) ; un dossier sorti sans échus non payés n'est
  # pas une unité, quel que soit son montant ou son délai
  # survenance du sinistre du dossier postérieure à l'arrêté (D02a sous `conserver` : ancienneté
  # négative, jamais bornée) : unité de la population non déterminée (#345) ; en incapacité, la date
  # d'entrée est cette survenance, rechute comprise ; sous D08 H, avant le rattachement
  post <- (incap | !is.na(situation)) & (survenance_sin > an) %in% TRUE
  nd <- nd_cause | ((nd_delai | nd_ij) & (incap | !is.na(situation))) | post | is.na(etats$etat) |
    (incap & (is.na(etats$date_entree_etat) | is.na(sit_ij$classe) | sit_ij$evenement_exclu %in% TRUE))
  pop <- !is.na(situation)
  unites <- pop | nd
  etats_u <- etats[unites, , drop = FALSE]
  situation <- situation[unites]
  nd <- nd[unites]
  sit_ij <- sit_ij[unites, , drop = FALSE]
  premier_non_paye <- premier_non_paye[unites]
  survenance_sin <- survenance_sin[unites]
  list(etats = etats_u, situation = situation, nd = nd, sit_ij = sit_ij, premier_non_paye = premier_non_paye,
       survenance_sin = survenance_sin, ij = ij, hors_delai = hors_delai, dos_id = dos_id, dos_gs = dos_gs, gs_id = gs_id,
       k_cr = k_cr)
}

# Branche de la méthode vap_indemnites_journalieres (spécification de B5, § 5.2 à § 5.7 ; ADR 0014,
# annotation du rang 0 de B5 : adaptateur du noyau vap_rente(), aucun nom de garantie lu ; les
# paramètres sont ceux du flux rente_periodique de la garantie, flux.csv). Population : dossiers
# retenus de la garantie (ou de code de garantie refusé, lecture de Kleene, comme les rentes), non
# exclus pour engagement, de couverture non exclue, état de l'automate du sinistre
# (etats_a_date(), attributs lus avant tout sous-ensemble, critère (iii)) incapacite (S1 à S3) ou
# sorti au plus l'arrêté avec des indemnités échues non payées (S4) ; un dossier de cause
# sortie_sans_motif sort de la population (D05) avant la construction des lignes lues par unité
# (.lectures_dossiers(), `lit_par` posé sur la population, critère (iv)). Arrêts, dans l'ordre :
# bilan (postes_a_arreter()), garantie invisible, lignes refusées lues par unité
# (arret_refus_ligne()), puis, par unité (plus petit dossier, premier motif de .ARRETS_IJ) :
# parametre_non_determine (cause de .CAUSES_ND_ARRET_IJ, ligne de rechutes_delai_non_determine,
# survenance inconnue sous un état déterminé ou postérieure à l'arrêté, montant en vigueur non
# déterminé, classe de service non déterminée, paramètre absent, ambigu ou exclu, assiette
# inconnue, naissance inconnue (S1, S1s, S2 ; en S3 et S4, naissance non lue, #381) sans D03a
# `regle` ou sous D03a `regle` sans date d'entrée, période de
# paiement manquante sans D03f `regle`), puis ceux du noyau ; le poste non arrêté, refus de lecture
# différés, dans l'ordre : D03c (R2 puis R1), puis R1 de D03a (age_entree_d03a absent quand une
# unité porte une naissance manquante sous D03a `regle` : unité en attente, contrôlée sans fin par
# l'âge ni tranches ; .age_entree_d03a(), .refuser_lecture_d03a(), #356), puis R1 de
# conventions$contrat_individuel_termine (absente quand une unité est concernée : unité en attente,
# sans tranches ; .contrat_individuel_termine(), .refuser_lecture_contrat_individuel(), #368).
# Tranches : § 5.3 (règle de présence
# prorata_presence, origine de survie l'arrêté, ancienneté depuis la survenance d'origine) ; montant
# journalier lu (une tranche par événement de montant, programmés compris) ou reconstitué (S2) ;
# montant annuel = montant journalier x .JOURS_PAR_AN (constante du noyau). Statut : exact, abaissé à
# jugement_expert par une hypothèse par défaut (S1 : D03a, D03c, D03f, D07a ; S2 de la vue), unité
# concernée par conventions$contrat_individuel_termine (#368, sous les deux valeurs), S2 sous
# deduction_securite_sociale avec part_securite_sociale, franchise discontinue (S2), rechute dans
# la trajectoire (QB5-12), point lu hors des axes sous derniere_valeur. Indicateurs, dans cet ordre :
# ANC_143_12 (méthode de METHODES_ANC_143_12 de `garanties`, liste lue ici, ADR 0007, complément du
# 11 décembre 2026 ; une ligne pour tout le poste, même arrêté), situation_indemnites (une par unité
# hors S1, information), rechute_hors_delai (une par ligne de l'attribut d'une unité, signal),
# incapacite_sans_dossier (une par sinistre en incapacité sans dossier de la garantie, retenu et
# non exclu, signal), contrat_individuel_termine (une par unité concernée, #368 ;
# .indicateurs_contrat_individuel()), hors_axes_derniere_valeur (noyau).
.engagement_indemnites <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  declaration <- plan$postes[[garantie]][[poste]]
  methode <- declaration$methode
  par <- declaration$parametres
  statut_methode <- statut_methode_catalogue(catalogue, garantie, poste, "", methode)
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  a <- vue$bilan$vue$date_arrete
  an <- as.numeric(a)
  conv <- plan$conventions
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  exclu <- vue$exclu$engagement
  h <- function(motif, table, ligne, colonnes = NULL) hypothese_vue(vue, motif, .REFERENTIEL_RENTE, table, ligne, poste, colonnes)
  taux <- plan$taux[[garantie]][[poste]][[.REFERENTIEL_RENTE]]
  # ligne ANC_143_12 du poste (spécification de B5, § 5.4 et § 5.10, point 3) : liste des méthodes
  # lue par l'appelant d'indicateur_anc_143_12() (ADR 0007, complément du 11 décembre 2026)
  ind_anc <- .indicateurs_vides()
  if (methode %in% METHODES_ANC_143_12) {
    st <- plan$tables$serie_tme
    ind_anc <- indicateur_anc_143_12(tables$serie_tme, a, st$decalage_publication_mois, st$fin_fenetre_143_12, taux, poste,
                                     garantie, as.character(vv("extraction", "type_organisme"))[1L])
  }
  expose <- integer(0)
  arreter <- function(motif, identifiant) {
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_,
                    methode, statut_methode, NA_character_, motif)
    attr(cel, "identifiant_arret") <- identifiant
    if (length(expose)) attr(cel, "refus_ligne") <- expose
    list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = ind_anc)
  }
  # population commune de l'arrêt de travail (.population_arret(), seule construction, lue aussi par
  # le poste de la provision d'invalidité en attente ; spécification de B5e, § 5.4)
  pa <- .population_arret(vue, garantie)
  etats_u <- pa$etats
  situation <- pa$situation
  nd <- pa$nd
  sit_ij <- pa$sit_ij
  premier_non_paye <- pa$premier_non_paye
  survenance_sin <- pa$survenance_sin
  ij <- pa$ij
  hors_delai <- pa$hors_delai
  dos_id <- pa$dos_id
  dos_gs <- pa$dos_gs
  gs_id <- pa$gs_id
  k_cr <- pa$k_cr
  nu0 <- nrow(etats_u)
  # lignes lues par unité (.lectures_dossiers(), seule construction de la famille ; affiliations
  # lues pour un service non ouvert, S2 ; paramètres du flux rente_periodique de la garantie)
  params_flux <- catalogue$flux$parametres[catalogue$flux$code_garantie == garantie & catalogue$flux$type_flux == "rente_periodique"]
  if (length(params_flux) != 1L) {
    stop("erreur interne de provie : .engagement_indemnites() : un seul flux rente_periodique attendu (", garantie, ")",
         call. = FALSE)
  }
  params_flux <- eclater_champ(params_flux)
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  lectures <- .lectures_dossiers(vue, etats_u, situation %in% "S2", lues,
                                 arret = list(population = !is.na(situation), parametres = params_flux))
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  ar <- arret_refus_ligne(vue, pa_tout, paste(garantie, poste, sep = "/"), "engagement", nu0, lectures, etats_u$id_dossier,
                          listees)
  expose <- ar$lignes
  motif_bilan <- pa_tout$postes$motif_arret[pa_tout$postes$garantie == garantie & pa_tout$postes$poste == poste]
  if (length(motif_bilan) == 1L && !is.na(motif_bilan)) return(arreter(motif_bilan, NA_character_))
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  if (any(!is.na(apparier_cles(etats_u$id_dossier, dos_id[k_cr])))) {
    stop("erreur interne de provie : .engagement_indemnites() : dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9",
         call. = FALSE)
  }
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, poste, "engagement", nu0, lectures)
  # données de chaque unité (§ 5.2 à § 5.4)
  arret <- ifelse(nd, "parametre_non_determine", NA_character_)
  codes <- rep("", nu0)
  jugement <- rep(FALSE, nu0)
  montant_j <- rep(NA_real_, nu0)
  origine_montant <- rep(NA_character_, nu0)
  regle_c <- rep(NA_character_, nu0)
  tranches <- vector("list", nu0)
  vide <- rep(FALSE, nu0)
  fin_contrat <- structure(rep(NA_real_, nu0), class = "Date")
  # contrat individuel terminé (#368) : unités concernées, contrat, hypothèse lue ; en attente si
  # conventions$contrat_individuel_termine est absente (refus de lecture R1 après les arrêts)
  contrat_u <- rep(NA_character_, nu0)
  nature_u <- rep(NA_character_, nu0)
  cit_u <- rep(FALSE, nu0)
  hyp_cit <- rep(NA_character_, nu0)
  attente_cit <- rep(FALSE, nu0)
  refus_d03c <- NULL
  gs_u <- dos_gs[apparier_cles(etats_u$id_dossier, dos_id)]
  ig_u <- apparier_cles(gs_u, gs_id)
  sin_id <- vv("sinistres", "id_sinistre")
  as_u <- vv("sinistres", "id_assure")[apparier_cles(etats_u$id_sinistre, sin_id)]
  i_as <- apparier_cles(as_u, vv("assures", "id_assure"))
  rechute_u <- if (nu0) rechute_etat_anterieur_vue(vue, "engagement", etats_u$id_sinistre) else logical(0)
  # naissance manquante de l'assuré sous D03a `regle` (#356 ; spécification de B5b, § 3.1, § 3.2) :
  # unités de la population concernées, en S1, S1s et S2 seules (en S3 et S4, ni survie ni fin par
  # l'âge : naissance non lue, ni imputée ni exigée, #381 ; spécification de B5f, § 2) ; âge déclaré
  # à l'entrée lu par .age_entree_d03a() (NA si absent : unités en attente, refus de lecture R1
  # après les arrêts, .refuser_lecture_d03a())
  nai_as <- rep(NA_real_, nu0)
  nai_as[!is.na(i_as)] <- as.numeric(vv("assures", "date_naissance"))[i_as[!is.na(i_as)]]
  d03a_u <- !is.na(i_as) & is.na(nai_as) & !(exclu$assures[i_as] %in% TRUE) & situation %in% c("S1", "S1s", "S2") &
    h("D03a", "assures", i_as, "date_naissance") %in% "regle"
  age_d03a <- .age_entree_d03a(par)
  attente_d03a <- rep(FALSE, nu0)
  # date d'entrée dans l'état, restituée dans `dossiers` ; sous D08 H (S1, S1s, S2), survenance initiale
  # employée par le calcul (en S4, le calcul lit la survenance du sinistre, aucune survie n'étant lue)
  entree_u <- as.numeric(etats_u$date_entree_etat)
  jpa <- par$jours_par_an
  d <- function(x) structure(as.numeric(x), class = "Date")
  pv <- function(nom, ig) parametre_vue(vue, nom, gs_id[ig], "engagement")
  for (i in which(is.na(arret))) {
    ig <- ig_u[i]
    sit <- situation[i]
    futur <- sit %in% c("S1", "S1s", "S2")
    periodicite <- vv("garanties_souscrites", "periodicite_prestation")[ig]
    terme <- vv("garanties_souscrites", "terme_prestation")[ig]
    regle_c[i] <- vv("garanties_souscrites", "regle_complement")[ig]
    if (!(periodicite %in% names(MOIS_PERIODE_COTISATION)) || !(terme %in% .TERMES_RENTE)) {
      arret[i] <- "parametre_non_determine"
      next
    }
    ic <- apparier_cles(vv("garanties_souscrites", "id_contrat")[ig], vv("contrats", "id_contrat"))
    if (is.na(ic) || is.na(vue$parties$contrats[ic])) { arret[i] <- "parametre_non_determine"; next }
    fin_contrat[i] <- vv("contrats", "date_fin")[ic]
    contrat_u[i] <- vv("contrats", "id_contrat")[ic]
    nature_u[i] <- vv("contrats", "nature_contrat")[ic]
    # naissance de l'assuré (âge à l'entrée, fin par l'âge ; D03a : ligne exclue, unité hors de la
    # population ; `regle`, naissance imputée après la date d'entrée, ci-dessous ; sinon arrêt ;
    # S3 et S4, ligne de l'assuré lue et non exclue : naissance non lue, unité poursuivie sans
    # elle, #381 ; ligne de l'assuré introuvable : arrêt, borne retenue sur avis d'actuary, dont
    # l'atteignabilité après le traitement de D04a n'est pas mesurée)
    nai <- nai_as[i]
    if (is.na(nai) && !d03a_u[i]) {
      if (!is.na(i_as[i]) && exclu$assures[i_as[i]]) { arret[i] <- "hors_population"; next }
      if (futur || is.na(i_as[i])) { arret[i] <- "parametre_non_determine"; next }
    }
    # date d'entrée dans l'état (origine de l'ancienneté) : survenance d'origine (§ 5.3) ; S4 : survenance
    # du sinistre (état de sortie : aucune survie lue, tous les termes étant échus)
    entree <- if (etats_u$etat[i] %in% "incapacite") as.numeric(etats_u$date_entree_etat[i]) else survenance_sin[i]
    # D08 sous H (rattachement déclaré, § 6) : ancienneté et durée maximale depuis la survenance du
    # sinistre initial (survenance_rattachement_d08_vue() de `donnees`, chaîne remontée) ; sans paire
    # lue, arrêt ; en S2, début à la survenance du sinistre rattaché, sans nouvelle franchise (§ 5.2)
    i_s <- apparier_cles(etats_u$id_sinistre[i], sin_id)
    d08h <- futur && !is.na(i_s) && h("D08", "sinistres", i_s) %in% "regle"
    if (d08h) {
      initiale <- survenance_rattachement_d08_vue(vue, "engagement", etats_u$id_sinistre[i])
      if (is.na(initiale)) { arret[i] <- "parametre_non_determine"; next }
      entree <- min(entree, initiale)
      entree_u[i] <- entree
      codes[i] <- joindre_codes(codes[i], "D08")
    }
    # D03a sous H `regle` (#356 ; spécification de B5b, § 3.1, QB5b-6 (a)) : naissance imputée de
    # l'âge déclaré à la date d'entrée retenue (axe `age` de la loi, fin par age_fin_service) ;
    # jugement_expert par le code ; date d'entrée inconnue : arrêt ; paramètre absent : unité en
    # attente (§ 3.2, erratum 0.1.3) : elle poursuit les contrôles qui ne lisent pas la naissance,
    # qui peuvent l'arrêter, sans fin par l'âge ni tranches (hors du noyau)
    if (d03a_u[i]) {
      if (is.na(entree)) { arret[i] <- "parametre_non_determine"; next }
      if (is.na(age_d03a)) {
        attente_d03a[i] <- TRUE
      } else {
        nai <- naissance_imputee_d03a(entree, age_d03a)
        codes[i] <- joindre_codes(codes[i], "D03a")
      }
    }
    # fin de la dernière période payée (D03f sous H : période qui finit à la date de règlement)
    sp <- ij$paiements_sans_periode[ij$paiements_sans_periode$id_dossier == etats_u$id_dossier[i], , drop = FALSE]
    fin_payee <- as.numeric(sit_ij$fin_payee[i])
    for (j in seq_len(nrow(sp))) {
      if (!(h("D03f", "prestations", sp$ligne[j]) %in% "regle")) { arret[i] <- "parametre_non_determine"; break }
      fin_payee <- .max_na(fin_payee, as.numeric(sp$date_reglement[j]))
      codes[i] <- joindre_codes(codes[i], "D03f")
    }
    if (!is.na(arret[i])) next
    # premier jour non payé : ouverture du service en cours, au plus tôt le lendemain de fin_payee
    debut <- .max_na(as.numeric(sit_ij$ouverture[i]), fin_payee + 1)
    m <- ij$montants[ij$montants$id_dossier == etats_u$id_dossier[i], , drop = FALSE]
    if (anyNA(m$montant) || anyNA(m$date_effet)) { arret[i] <- "parametre_non_determine"; next }
    lire <- function(nom) {
      x <- pv(nom, ig)
      if (is.na(x$valeur) || x$ambigu || x$exclu) NA_real_ else x$valeur
    }
    if (sit == "S2") {
      franchise <- lire("franchise_jours")
      taux_ind <- lire("taux_indemnite")
      tf <- vv("garanties_souscrites", "type_franchise")[ig]
      if (is.na(franchise) || is.na(taux_ind) || is.na(entree) || !(tf %in% c("continue", "discontinue")) ||
          !(regle_c[i] %in% c("forfaitaire", "deduction_securite_sociale"))) {
        arret[i] <- "parametre_non_determine"
        next
      }
      if (tf == "discontinue") jugement[i] <- TRUE
      # début : fin de franchise ; après une rechute sans nouvelle ouverture, la rechute, sans
      # nouvelle franchise (§ 5.2) ; au plus tôt le lendemain de la dernière période payée
      apres_rechute <- !is.na(sit_ij$rechute[i]) && sit_ij$classe[i] %in% "extinction"
      debut <- .max_na(if (apres_rechute) as.numeric(sit_ij$rechute[i]) else if (d08h) survenance_sin[i] else entree + franchise,
                       fin_payee + 1)
      ct <- vv("garanties_souscrites", "id_contrat")[ig]
      assiette <- .assiette_affiliation(vue, as_u[i], ct, vv("garanties_souscrites", "college")[ig],
                                        as.numeric(vv("sinistres", "date_survenance"))[apparier_cles(etats_u$id_sinistre[i], sin_id)],
                                        poste)
      if (!is.na(assiette$refus)) { refus_d03c <- rbind(refus_d03c, assiette); next }
      if (!is.na(assiette$arret) || is.na(assiette$assiette)) { arret[i] <- "parametre_non_determine"; next }
      if (assiette$d03c) codes[i] <- joindre_codes(codes[i], "D03c")
      brut <- taux_ind * assiette$assiette / jpa
      mj <- brut
      if (regle_c[i] == "deduction_securite_sociale") {
        mss <- unique(ij$montants_securite_sociale$montant_securite_sociale[ij$montants_securite_sociale$id_dossier ==
                                                                              etats_u$id_dossier[i]])
        if (length(mss) > 1L) { arret[i] <- "parametre_non_determine"; next }
        if (length(mss) == 1L) {
          mj <- max(0, brut - mss)
        } else {
          mj <- max(0, taux_ind - par$part_securite_sociale) * assiette$assiette / jpa
          jugement[i] <- TRUE
        }
      }
      montant_j[i] <- mj
      origine_montant[i] <- "reconstitue"
      effets <- entree + franchise
      bornes <- debut
      montants <- mj
    } else {
      # montant lu : événement en vigueur au début, puis une tranche par événement de montant
      # (programmés compris) ; S3 et S4 : montant du dernier service (en vigueur à l'extinction ou à
      # la sortie)
      if (is.na(debut)) { arret[i] <- "parametre_non_determine"; next }
      avant <- which(as.numeric(m$date_effet) <= debut)
      if (length(avant) == 0L) { arret[i] <- "parametre_non_determine"; next }
      origine_montant[i] <- "lu"
      bornes <- debut
      effets <- as.numeric(m$date_effet[max(avant)])
      montants <- m$montant[max(avant)]
      montant_j[i] <- if (sit %in% c("S1", "S1s")) etats_u$montant_en_vigueur[i] else montants
      if (sit %in% c("S1", "S1s") && is.na(montant_j[i])) { arret[i] <- "parametre_non_determine"; next }
    }
    # fin (exclusive, § 5.3) : durée maximale, âge de fin de service, fin_service programmé, décès
    # connu (D07a sous H) ; S3, S4 : extinction ou sortie
    fins <- numeric(0)
    if (futur) {
      duree <- lire("duree_max_jours")
      age_fin <- lire(.PARAMETRE_FIN_SERVICE)
      if (is.na(duree) || is.na(age_fin) || is.na(entree)) { arret[i] <- "parametre_non_determine"; next }
      origine_duree <- switch(par$origine_duree_max,
        survenance = entree,
        fin_franchise = {
          fr <- lire("franchise_jours")
          if (is.na(fr)) { arret[i] <- "parametre_non_determine"; next }
          entree + fr
        },
        stop("erreur interne de provie : .engagement_indemnites() : origine_duree_max sans branche", call. = FALSE))
      fins <- c(fins, origine_duree + duree)
      if (!attente_d03a[i]) fins <- c(fins, .date_fin_service(nai, age_fin, conv))
      if (!is.na(sit_ij$fin_programmee[i])) fins <- c(fins, as.numeric(sit_ij$fin_programmee[i]))
    } else if (sit == "S3") {
      fins <- as.numeric(sit_ij$date_classe[i])
    } else {
      fins <- as.numeric(sit_ij$sortie_incapacite[i])
    }
    if (h("D07a", "dossiers", sit_ij$ligne[i]) %in% "regle") {
      if (is.na(sit_ij$date_deces_connu[i])) { arret[i] <- "parametre_non_determine"; next }
      fins <- c(fins, as.numeric(sit_ij$date_deces_connu[i]))
      codes[i] <- joindre_codes(codes[i], "D07a")
    }
    # unité en attente de age_entree_d03a : contrôles faits, aucune tranche (refus R1 ci-après)
    if (attente_d03a[i]) next
    fin <- min(fins)
    # contrat individuel terminé (#368 ; spécification de B5b, § 4.1 et § 4.2) : unité concernée
    # (fin de sa dernière tranche, s'il en a une, postérieure au lendemain de date_fin) abaissée à
    # jugement_expert ; fin_contrat : fin au lendemain de date_fin (dernier jour couvert, M1261),
    # tranche vide possible (unité valorisée 0, sans tranche) ; entrée absente : unité en attente
    ct_i <- .contrat_individuel_termine(conv, nature_u[i], as.numeric(fin_contrat[i]), if (fin > debut) fin else NA_real_)
    if (ct_i$concernee) {
      cit_u[i] <- TRUE
      jugement[i] <- TRUE
      hyp_cit[i] <- ct_i$hypothese
      if (is.na(ct_i$hypothese)) { attente_cit[i] <- TRUE; next }
      fin <- ct_i$fin
    }
    if (is.na(entree)) entree <- min(debut, an)
    if ((entree > an) %in% TRUE) {
      stop("erreur interne de provie : .engagement_indemnites() : date d'entr\u00e9e post\u00e9rieure \u00e0 l'arr\u00eat\u00e9 (",
           etats_u$id_dossier[i], ")", call. = FALSE)
    }
    if (fin <= debut) { vide[i] <- TRUE; next }
    if (origine_montant[i] == "lu") {
      apres <- which(as.numeric(m$date_effet) > debut & as.numeric(m$date_effet) < fin)
      bornes <- c(bornes, as.numeric(m$date_effet[apres]))
      effets <- c(effets, as.numeric(m$date_effet[apres]))
      montants <- c(montants, m$montant[apres])
      garde_t <- !duplicated(bornes, fromLast = TRUE)
      bornes <- bornes[garde_t]
      effets <- effets[garde_t]
      montants <- montants[garde_t]
    }
    nt <- length(bornes)
    tranches[[i]] <- data.frame(cle = etats_u$id_dossier[i], id_rente = etats_u$id_dossier[i], etat = "incapacite",
                                debut = d(bornes), fin = d(c(bornes[-1L], fin)), montant_annuel = as.double(montants) * .JOURS_PAR_AN,
                                date_effet_montant = d(effets), date_naissance = d(nai), date_entree_etat = d(entree),
                                origine_survie = a, periodicite = periodicite, terme = terme, sexe = NA_character_,
                                regle_presence = "prorata_presence", stringsAsFactors = FALSE)[seq_len(nt), ]
  }
  # unités hors de la population (D03a sous X) : retirées
  hors <- arret %in% "hors_population"
  # noyau (une loi par usage de l'état payeur, loi non décomposée : ADR 0014, point 19)
  lg <- lois_garantie(catalogue, garantie)
  lg <- lg[lg$etat == "incapacite" & !duplicated(lg$usage), , drop = FALSE]
  ok <- which(is.na(arret) & !vide & !vapply(tranches, is.null, NA))
  rn <- NULL
  ech <- NULL
  ind_h <- .indicateurs_vides()
  if (length(ok)) {
    tr <- do.call(rbind, tranches[ok])
    rownames(tr) <- NULL
    lois <- list(incapacite = lapply(seq_len(nrow(lg)), function(j) {
      list(usage = lg$usage[j], table = tables[[lg$usage[j]]], hors_axes = plan$tables[[lg$usage[j]]]$hors_axes,
           causes_multiples = lg$causes_multiples[j])
    }))
    ids <- etats_u$id_dossier[ok]
    v <- vap_rente(tr, lois, data.frame(id_rente = ids, type = "taux", taux = as.double(taux), stringsAsFactors = FALSE),
                   data.frame(id_rente = ids,
                              taux_chargement_gestion = plan$frais[[garantie]][[poste]][[.REFERENTIEL_RENTE]]$taux_chargement_gestion,
                              taux_chargement_psap = plan$frais[[garantie]][[poste]][[.REFERENTIEL_RENTE]]$taux_chargement_psap,
                              stringsAsFactors = FALSE),
                   data.frame(id_rente = ids,
                              taux_contrat_en_cours = plan$revalorisation$rentes[[garantie]]$contrat_en_cours$taux_futur,
                              taux_contrat_resilie = plan$revalorisation$rentes[[garantie]]$contrat_resilie$taux_futur,
                              date_fin_contrat = fin_contrat[ok], chemin = paste0("revalorisation$rentes$", garantie),
                              stringsAsFactors = FALSE),
                   conv, a, list(garantie = garantie, poste = poste, cle = "id_dossier"))
    rn <- v$rentes
    ech <- v$echeancier
    ind_h <- v$indicateurs
    j_rn <- apparier_cles(etats_u$id_dossier, rn$id_rente)
    arret[is.na(arret) & !is.na(j_rn)] <- rn$arret[j_rn[is.na(arret) & !is.na(j_rn)]]
  }
  # arrêts nés du calcul (§ 5.7) : plus petit dossier (tri radix), premier motif
  k <- which(!is.na(arret) & !hors)
  if (length(k)) {
    k <- k[order(etats_u$id_dossier[k], match(arret[k], .ARRETS_IJ), method = "radix")][1L]
    return(arreter(arret[k], etats_u$id_dossier[k]))
  }
  # refus de lecture différés, après les arrêts (poste non arrêté) : D03c (R2 puis R1), puis R1 de
  # D03a (age_entree_d03a absent, unité en attente ; #356), puis R1 de
  # conventions$contrat_individuel_termine (absente, unité concernée en attente ; #368)
  if (!is.null(refus_d03c)) .refuser_lecture_d03c(refus_d03c, poste)
  .refuser_lecture_d03a(garantie, poste, attente_d03a, as_u, etats_u$id_dossier)
  .refuser_lecture_contrat_individuel(attente_cit, contrat_u, etats_u$id_dossier, fin_contrat)
  # unités valorisées
  garde_u <- !hors
  ind_cit <- .indicateurs_contrat_individuel(poste, garantie, etats_u$id_dossier[garde_u & cit_u], contrat_u[garde_u & cit_u],
                                             fin_contrat[garde_u & cit_u], hyp_cit[garde_u & cit_u])
  etats_u <- etats_u[garde_u, , drop = FALSE]
  entree_u <- entree_u[garde_u]
  situation <- situation[garde_u]
  codes <- codes[garde_u]
  jugement <- jugement[garde_u] | rechute_u[garde_u]
  montant_j <- montant_j[garde_u]
  origine_montant <- origine_montant[garde_u]
  regle_c <- regle_c[garde_u]
  s2 <- s2[garde_u]
  nu <- nrow(etats_u)
  j_rn <- if (is.null(rn)) rep(NA_integer_, nu) else apparier_cles(etats_u$id_dossier, rn$id_rente)
  futurs <- ifelse(is.na(j_rn), 0, rn$valeur_futurs[j_rn])
  echus <- ifelse(is.na(j_rn), 0, rn$valeur_echus[j_rn])
  hal <- if (is.null(rn)) rep(FALSE, nu) else !is.na(j_rn) & rn$hors_axes_lu[j_rn] %in% TRUE
  statut_noyau <- ifelse(is.na(j_rn), "exact", rn$statut_resultat[j_rn])
  codes_u <- joindre_codes(codes, s2)
  statut <- vapply(seq_len(nu), function(k) {
    statut_le_plus_faible(c(statut_noyau[k], if (nzchar(codes_u[k]) || jugement[k] || hal[k]) "jugement_expert"))
  }, "")
  montants <- vapply(seq_len(nu), function(k) somme_montants(c(futurs[k], echus[k]))$montant, 0)
  somme <- somme_montants(montants)
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  dossiers <- data.frame(id_dossier = etats_u$id_dossier, id_sinistre = etats_u$id_sinistre, garantie = rep(garantie, nu),
                         referentiel = rep(.REFERENTIEL_RENTE, nu), poste = rep(poste, nu), etat = etats_u$etat,
                         date_entree_etat = structure(entree_u, class = "Date"), montant = as.double(montants),
                         methode = rep(methode, nu),
                         statut_resultat = statut, hypotheses_defaut = codes_u, stringsAsFactors = FALSE)[COLONNES_DOSSIERS]
  rownames(dossiers) <- NULL
  echeanciers <- .echeancier_vide()
  if (!is.null(ech) && nrow(ech)) {
    ech <- ech[order(ech$cle, ech$id_rente, as.numeric(ech$date), ech$rang, ech$type_flux, method = "radix"), , drop = FALSE]
    echeanciers <- data.frame(cle = ech$cle, garantie = rep(garantie, nrow(ech)), referentiel = rep(.REFERENTIEL_RENTE, nrow(ech)),
                              poste = rep(poste, nrow(ech)), date = ech$date, etat = ech$etat, type_flux = ech$type_flux,
                              flux = ech$flux, probabilite = ech$probabilite, actualisation = ech$actualisation,
                              valeur_actuelle = ech$valeur_actuelle, stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
    rownames(echeanciers) <- NULL
  }
  # indicateurs (§ 5.7 ; § 5.10, points 3 et 4 ; QB5-5 (a), QB5-9 (a))
  hors_s1 <- which(situation != "S1")
  ind_sit <- .lignes_indicateurs_engagement(length(hors_s1),
    "situation_indemnites", poste, garantie, NA_real_, montant_j[hors_s1], NA,
    paste0("id_dossier=", etats_u$id_dossier[hors_s1], ";situation=", .SITUATIONS_IJ[situation[hors_s1]],
           ";origine_montant=", origine_montant[hors_s1], ";regle_complement=", ifelse(is.na(regle_c[hors_s1]), "NA",
                                                                                   regle_c[hors_s1])))
  hd <- hors_delai[!is.na(apparier_cles(hors_delai$id_dossier, etats_u$id_dossier)), , drop = FALSE]
  hd <- hd[order(hd$id_dossier, hd$id_evenement, method = "radix"), , drop = FALSE]
  ind_hd <- .lignes_indicateurs_engagement(nrow(hd),
    "rechute_hors_delai", poste, garantie, hd$delai_rechute_jours, hd$ecart_jours, TRUE,
    paste0("id_dossier=", hd$id_dossier, ";id_sinistre=", hd$id_sinistre, ";id_evenement=", hd$id_evenement))
  # sinistres en incapacité sans dossier de la garantie (QB5-9 (a)) : sinistres retenus, non exclus
  # pour engagement, sans dossier retenu de la garantie, d'état incapacite par l'automate
  sin_ret <- which(vue$retenu$sinistres & !exclu$sinistres & cle_renseignee(sin_id))
  code_dos <- vv("garanties_souscrites", "code_garantie")[apparier_cles(dos_gs, gs_id)]
  avec_dossier <- vv("dossiers", "id_sinistre")[vue$retenu$dossiers & code_dos %in% garantie]
  sans <- sort(sin_id[sin_ret][is.na(apparier_cles(sin_id[sin_ret], avec_dossier))], method = "radix")
  sans <- sans[etat_sinistre_arret_vue(vue, "engagement", sans) %in% "incapacite"]
  ind_sd <- .lignes_indicateurs_engagement(length(sans), "incapacite_sans_dossier", poste, garantie, NA_real_, NA_real_, TRUE,
                                           paste0("id_sinistre=", sans))
  indicateurs <- rbind(ind_anc, ind_sit, ind_hd, ind_sd, ind_cit, ind_h)
  rownames(indicateurs) <- NULL
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nu, methode,
                  statut_methode, statut_le_plus_faible(statut), NA_character_)
  if (length(expose)) attr(cel, "refus_ligne") <- expose
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs)
}

# --- Provision d'invalidité en attente (passage_pondere ; spécification de B5e, § 5) ------------

# Méthode du poste des indemnités journalières de la garantie, dont l'adaptateur lit les paramètres
# d'état (age_entree_d03a ; spécification de B5e, § 5.4 : une seule déclaration, un seul âge à
# l'arrêt pour les deux postes) ; codes de `regle` des lignes d'indicateur propres au poste
# (spécification de B5e, § 5.4 et § 5.9, point 5) ; motifs d'arrêt dans l'ordre de priorité (§ 5.11 :
# ceux de l'adaptateur, puis ceux du noyau).
.METHODE_INDEMNITES <- "vap_indemnites_journalieres"
.REGLE_GARANTIE_LIEE_ABSENTE <- "garantie_liee_absente"
.REGLE_ENTREE_HORS_DOMAINE <- "entree_hors_domaine_maintien"
.ARRETS_PASSAGE <- c("parametre_non_determine", .ARRETS_VAP_RENTE)

# Montant annuel reconstitué d'une rente d'invalidité au montant moyen des catégories (spécification
# de B5e, § 5.6 et § 5.13 ; QB5e-8 (a)) : `assiette` (salaire_reference de l'affiliation, euros par
# an) x somme, dans l'ordre de `taux`, des parts `parts` (répartition déclarée, alignée) x taux_rente
# de chaque catégorie `taux`, diminué de `deduction` (part de la sécurité sociale, en part de l'assiette,
# 0 sans déduction) au plus tôt jusqu'à 0 catégorie par catégorie (avis d'actuary sur Q3 du rang 4a :
# une catégorie dont le taux est sous la part ne compense pas les autres). Résultat exact pour
# l'espérance (linéarité). Seule écriture du montant
# reconstitué taux_rente[catégorie] x salaire_reference, réemployable par les rentes à constituer de
# l'invalidité (B5f).
.montant_rente_reconstitue <- function(assiette, taux, parts, deduction = 0) {
  assiette * sum(parts * pmax(0, taux - deduction))
}

# Dates de passage (jours, fin de journée) des mois `mois` (anciennetés entières, au moins `k`, au
# plus T - 1) d'une unité d'ancienneté `k` à l'arrêté `a` (jours), sur la grille `grille` des veilles
# t_0, ..., t_T des dates d'atteinte des anciennetés (spécification de B5e, § 5.6 ; QB5e-7 (a)) :
# intervalle [t_m, t_{m+1}] d'un mois m > k, [a, t_{k+1}] du mois en cours k ; `regle`
# (date_passage_mois du plan) : debut_mois, son début ; milieu_mois, début + plancher(longueur / 2) ;
# fin_mois, sa fin.
.dates_passage <- function(grille, a, k, mois, regle) {
  debut <- ifelse(mois == k, a, grille[mois + 1L])
  fin <- grille[mois + 2L]
  switch(regle,
    debut_mois = debut,
    milieu_mois = debut + floor((fin - debut) / 2),
    fin_mois = fin,
    stop("erreur interne de provie : .dates_passage() : r\u00e8gle ", regle, " sans branche", call. = FALSE))
}

# Part des sorties du mois en cours k postérieures à l'arrêté (rho_k ; spécification de B5e, § 5.7 :
# proportion constante des causes de sortie dans le mois) : `l_a` survie L(x, A) (survie_effet(),
# seule règle de la fraction de pas), `l_k` survie L(x, k) au début du mois, `p_k` probabilité de
# rester du mois k (non lue si `s` = 0), `s` fraction du mois écoulée (.pas_fraction()) :
# (L(x, A) / L(x, k) - p_k) / (1 - p_k) ; s = 0 (l'arrêté est le début du mois) ou p_k = 1 : 1 - s
# (prolongement continu, limite exacte sous les deux conventions de repartition_annee).
.part_apres_arrete <- function(l_a, l_k, p_k, s) {
  if (s == 0 || p_k == 1) return(1 - s)
  (l_a / l_k - p_k) / (1 - p_k)
}

# Poids des rentes fictives d'une unité (spécification de B5e, § 5.7) : mois de passage `mois`
# (anciennetés entières, au moins `k`) de flux de passage `phi` (phi(x, m), loi de passage lue) :
# phi / L(x, A), multiplié par `rho` (.part_apres_arrete()) pour le mois en cours k ; terme (`terme`
# TRUE, une valeur) : `part_terme` (part_passage_terme du plan) x L(x, T) / L(x, A). Rend un réel par
# mois, suivi du poids du terme si `terme`.
.poids_passage <- function(phi, mois, k, rho, l_a, terme, part_terme, l_t) {
  w <- phi * ifelse(mois == k, rho, 1) / l_a
  if (terme) w <- c(w, part_terme * l_t / l_a)
  w
}

# Rente fictive arrêtée hors du domaine de la loi de son état par la seule cellule d'entrée
# (spécification de B5e, § 5.9, point 5 ; QB5e-6 (b), M1296, portée M1299) : vrai si chaque loi de
# `lois_etat` lue sur les anciennetés que lit le noyau pour la rente (tranche `t`, horloge
# .horloge_rente() ; de 0 à celle de la veille de la dernière journée due, comme .arrerages_rente())
# n'a, hors du domaine, que l'ancienneté 0 (cellule d'entrée p(y, 0)), aucun point hors des axes lu
# manquant, et qu'au moins une loi l'a ; faux sinon (âge de fin de service au-delà de la borne de
# la loi, cellule hors domaine au-delà de l'entrée : lettre de B5b, arrêt).
.entree_seule_hors_domaine <- function(lois_etat, t, conventions) {
  h <- .horloge_rente(lois_etat, t, conventions)
  o <- as.numeric(t$origine_survie[1L])
  k_fin <- max(0L, h$fin(max(as.numeric(t$fin[nrow(t)]) - 1, o)))
  entree <- FALSE
  for (l in lois_etat) {
    x <- h$lire(.table_loi(l, t$sexe[1L]), 0:k_fin, l$hors_axes)
    hd <- attr(x$valeurs, "hors_domaine")
    if (anyNA(x$valeurs[attr(x$valeurs, "hors_axes")]) || any(hd != 1L)) return(FALSE)
    entree <- entree || length(hd) > 0L
  }
  entree
}

# Refus de lecture R1 d'un paramètre du poste exigé seulement si une unité en a besoin
# (spécification de B5e, § 5.9, point 5, et § 5.12 : entree_hors_domaine, part_securite_sociale_invalidite ;
# précédent d'age_entree_d03a, .refuser_lecture_d03a()) : `attente` (logique), unités qui le lisent ;
# `dossiers` leurs identifiants ; `motif` texte du message. Sans unité en attente, rien ; sinon refus
# plan_incomplet qui nomme le chemin postes$<garantie>$<poste>$parametres$<nom> et le plus petit
# dossier en attente (ordre des octets).
.refuser_lecture_parametre <- function(garantie, poste, nom, attente, dossiers, motif) {
  if (!any(attente)) return(invisible(NULL))
  chemin <- paste("postes", garantie, poste, "parametres", nom, sep = "$")
  d <- sort(dossiers[attente], method = "radix")[1L]
  refuser(paste0("plan : entr\u00e9e exig\u00e9e absente : ", chemin, " (", motif, ", dossier ", d, ")"), "plan_incomplet",
          module = "engagement", table = "dossiers", colonne = "id_dossier", identifiants = d, attendu = chemin)
}

# Branche de la méthode passage_pondere : provision d'invalidité en attente (spécification de B5e,
# § 5.2 à § 5.11 ; #391 ; ADR 0014, point 31 : adaptateur du noyau vap_rente(), noyau inchangé,
# aucun nom de garantie lu). Transition qui porte la part (parts_garantie() de `garanties`, une
# seule) : loi de maintien de l'état payeur, usage de part (loi de passage) et état d'arrivée, dont
# la rente est servie par la garantie liée par le lien `passage` (garantie_liee_passage()), lois de
# cet état par lois_garantie() de la garantie liée. Terme T de la loi de passage : dernière ancienneté
# de son axe plus un, lu sur la table.
# Population (§ 5.4) : celle du poste des indemnités journalières (.population_arret(), mêmes
# exclusions et mêmes arrêts), réduite aux unités dans l'état de l'automate (S1, S1s, S2, S3) et aux
# unités non déterminées (S4 exclu) ; lignes lues par unité (.lectures_dossiers(), affiliations lues
# pour toute unité : assiette) ; arrêts du bilan, garantie invisible, lignes refusées comme ce poste.
# Garantie liée (§ 5.5) : version en vigueur à la survenance du sinistre, de même contrat et de même
# collège que la garantie du dossier (garantie_en_vigueur_dossiers() de `donnees`, règle de D10d) ;
# aucune : unité hors de la population, ligne garantie_liee_absente (information) ; non déterminée
# ou plusieurs : parametre_non_determine. Version liée et lignes borne_loi_maintien (B5b, § 2.5) de
# ses versions établies avant tout arrêt (bilan, garantie invisible, lignes refusées) et rendues
# aussi par un poste arrêté ; lignes garanties_souscrites et parametres des versions candidates de la
# garantie liée lues par l'arrêt par unité (Q-256 (a) : motif du refus).
# Par unité (§ 5.6 à § 5.9) : âge x à l'entrée (date d'entrée de l'automate, D08 sous `regle` :
# survenance du sinistre initial ; D03a sous `regle` : naissance imputée de age_entree_d03a du poste
# des indemnités) ; montant annuel .montant_rente_reconstitue() (taux_rente des catégories de part
# positive de repartition_categories, assiette .assiette_affiliation(), D03c lu), sous
# deduction_securite_sociale de la version liée, taux de chaque catégorie diminué de
# part_securite_sociale_invalidite, au plus tôt 0 (jugement_expert) ; fin par age_fin_service de la
# version liée (.date_fin_service()), par le décès connu sous D07a `regle` (Q-257 (a)) ou par la fin
# du contrat individuel (.contrat_individuel_termine(), un appel) ; grille t_0..t_T des veilles des
# dates d'atteinte des anciennetés mensuelles, ancienneté k et fraction s à l'arrêté
# (.pas_fraction()) ; A > t_T : arrêt hors_axes, A = t_T : rente du terme seule (Q-255 (a)) ; une
# rente fictive par mois de passage k..T - 1
# (.dates_passage()) et une au terme t_T, construite seulement si elle a un terme dû (lendemain de la
# date de passage avant la fin) ; aucune : unité valorisée 0 sans lecture de loi. Lois de l'unité
# lues avant la valorisation des rentes (M1300) : maintien p(x, 0..), passage phi(x, m) des mois
# construits, par probabilite() sous hors_axes déclaré ; point hors domaine : hors_domaine ; hors des
# axes : arrêt hors_axes sous refus, ligne hors_axes_derniere_valeur et jugement_expert sous
# derniere_valeur ; L(x, A) nulle : hors_domaine. Poids .poids_passage() (rho_k
# .part_apres_arrete() ; L(x, A) par survie_effet(), seule règle de la fraction de pas).
# Rentes fictives (tranche [d_m + 1, fin), état d'arrivée, date d'entrée, origine de survie et date
# d'effet du montant d_m, prorata_presence) valorisées par vap_rente() (taux du poste, frais de
# gestion du poste, aucun terme échu ; revalorisation de la garantie liée) ; rente arrêtée
# hors_domaine par la seule cellule d'entrée (.entree_seule_hors_domaine()) : sous
# entree_hors_domaine `survie_certaine`, service certain (lois vides, même noyau), ligne
# entree_hors_domaine_maintien ; sous `arret`, arrêt de l'unité ; absente, unité en attente (refus de
# lecture R1). Lignes de chaque rente pondérées par .ponderer_lignes() ; valeur de l'unité :
# somme_montants() de ses lignes. Arrêts, dans l'ordre (plus petit dossier, premier motif de
# .ARRETS_PASSAGE) ; le poste non arrêté, refus de lecture différés : D03c (R2 puis R1), puis R1 de
# age_entree_d03a (chemin du poste des indemnités), de conventions$contrat_individuel_termine,
# d'entree_hors_domaine, de part_securite_sociale_invalidite. Statut : jugement_expert (poids, D-AT2
# (a)), abaissé par statut_le_plus_faible() seule. Indicateurs, dans cet ordre : ANC_143_12,
# borne_loi_maintien, garantie_liee_absente, entree_hors_domaine_maintien, contrat_individuel_termine,
# hors_axes_derniere_valeur (lectures de l'unité, puis noyau). Échéancier : lignes pondérées de toutes
# les rentes de l'unité sous la clé du dossier (ADR 0014, point 27).
.engagement_passage <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  declaration <- plan$postes[[garantie]][[poste]]
  methode <- declaration$methode
  par <- declaration$parametres
  statut_methode <- statut_methode_catalogue(catalogue, garantie, poste, "", methode)
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  a <- vue$bilan$vue$date_arrete
  an <- as.numeric(a)
  conv <- plan$conventions
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  exclu <- vue$exclu$engagement
  h <- function(motif, table, ligne, colonnes = NULL) hypothese_vue(vue, motif, .REFERENTIEL_RENTE, table, ligne, poste, colonnes)
  d <- function(x) structure(as.numeric(x), class = "Date")
  taux <- plan$taux[[garantie]][[poste]][[.REFERENTIEL_RENTE]]
  ind_anc <- .indicateurs_vides()
  if (methode %in% METHODES_ANC_143_12) {
    st <- plan$tables$serie_tme
    ind_anc <- indicateur_anc_143_12(tables$serie_tme, a, st$decalage_publication_mois, st$fin_fenetre_143_12, taux, poste,
                                     garantie, as.character(vv("extraction", "type_organisme"))[1L])
  }
  ind_borne <- .indicateurs_vides()
  expose <- integer(0)
  arreter <- function(motif, identifiant) {
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_,
                    methode, statut_methode, NA_character_, motif)
    attr(cel, "identifiant_arret") <- identifiant
    if (length(expose)) attr(cel, "refus_ligne") <- expose
    list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = rbind(ind_anc, ind_borne))
  }
  # transition qui porte la part, garantie liée et lois de l'état d'arrivée (catalogue)
  pg <- parts_garantie(catalogue, garantie)
  if (nrow(pg) != 1L) {
    stop("erreur interne de provie : .engagement_passage() : une transition portant une part attendue (", garantie, ")",
         call. = FALSE)
  }
  etat_l <- pg$vers
  liee <- garantie_liee_passage(catalogue, garantie)
  lg_l <- lois_garantie(catalogue, liee)
  lg_l <- lg_l[lg_l$etat == etat_l & !duplicated(lg_l$usage), , drop = FALSE]
  lois_l <- stats::setNames(list(lapply(seq_len(nrow(lg_l)), function(j) {
    list(usage = lg_l$usage[j], table = tables[[lg_l$usage[j]]], hors_axes = plan$tables[[lg_l$usage[j]]]$hors_axes,
         causes_multiples = lg_l$causes_multiples[j])
  })), etat_l)
  t_m <- tables[[pg$usage]]
  ha_m <- plan$tables[[pg$usage]]$hors_axes
  t_p <- tables[[pg$usage_part]]
  ha_p <- plan$tables[[pg$usage_part]]$hors_axes
  T_ <- as.integer(max(t_p$axes$anciennete)) + 1L
  p_ij <- .poste_methode(catalogue, garantie, .METHODE_INDEMNITES)
  age_d03a <- .age_entree_d03a(plan$postes[[garantie]][[p_ij]]$parametres)
  repartition <- unlist(par$repartition_categories)
  repartition <- repartition[repartition > 0]
  # population commune (§ 5.4), sans S4 (sorti de l'incapacité)
  pa <- .population_arret(vue, garantie)
  garde_p <- !(pa$situation %in% "S4")
  etats_u <- pa$etats[garde_p, , drop = FALSE]
  rownames(etats_u) <- NULL
  situation <- pa$situation[garde_p]
  nd <- pa$nd[garde_p]
  survenance_sin <- pa$survenance_sin[garde_p]
  dos_id <- pa$dos_id
  dos_gs <- pa$dos_gs
  gs_id <- pa$gs_id
  nu0 <- nrow(etats_u)
  sit_ij <- pa$sit_ij[garde_p, , drop = FALSE]
  arret <- ifelse(nd, "parametre_non_determine", NA_character_)
  # assuré de chaque unité ; D03a sous X (naissance manquante, ligne de l'assuré exclue) : unité hors
  # de la population, comme au poste des indemnités (§ 5.4 : mêmes exclusions) et comme hors_r du
  # poste des rentes, retirée avant la garantie liée (ni garantie_liee_absente, ni version liée
  # lue, ni borne_loi_maintien, ni ligne candidate ; constat M1 de la revue finale de B5e). Dans le
  # même ordre que les deux autres postes, le contrat de la garantie du dossier se contrôle avant
  # D03a : introuvable ou de partie non déterminée, parametre_non_determine (l'unité n'est pas
  # retirée et lit ses versions candidates)
  sin_id <- vv("sinistres", "id_sinistre")
  as_u <- vv("sinistres", "id_assure")[apparier_cles(etats_u$id_sinistre, sin_id)]
  i_as <- apparier_cles(as_u, vv("assures", "id_assure"))
  nai_as <- rep(NA_real_, nu0)
  nai_as[!is.na(i_as)] <- as.numeric(vv("assures", "date_naissance"))[i_as[!is.na(i_as)]]
  hors_d03a <- !is.na(i_as) & is.na(nai_as) & exclu$assures[i_as] %in% TRUE
  i_d <- apparier_cles(etats_u$id_dossier, dos_id)
  ic_u <- apparier_cles(vv("garanties_souscrites", "id_contrat")[apparier_cles(dos_gs[i_d], gs_id)], vv("contrats", "id_contrat"))
  contrat_nd <- is.na(ic_u) | is.na(vue$parties$contrats[ic_u])
  arret[is.na(arret) & hors_d03a & contrat_nd] <- "parametre_non_determine"
  arret[is.na(arret) & hors_d03a] <- "hors_population"
  # garantie liée en vigueur à la survenance (§ 5.5 ; règle de D10d) : absente, hors de la
  # population ; non déterminée ou plusieurs versions, parametre_non_determine. Établie avant les
  # arrêts du bilan, d'une garantie invisible et des lignes refusées (B5b, § 2.5 ; M1300), comme les
  # lignes borne_loi_maintien de ses versions (une version non déterminée ou de paramètre refusé
  # n'en émet pas, .indicateurs_borne_maintien())
  absente <- rep(FALSE, nu0)
  gs_l <- rep(NA_character_, nu0)
  ok <- which(is.na(arret))
  if (length(ok)) {
    gv <- garantie_en_vigueur_dossiers(vue, liee, i_d[ok], survenance_sin[ok], versions = TRUE)
    nv <- lengths(attr(gv, "versions"))
    absente[ok] <- gv %in% FALSE
    # plusieurs versions en vigueur : garde défensive (un chevauchement de versions de même contrat,
    # collège et code est arrêté en amont par le bilan ; inatteignable, mesure de l'audit du rang 4a)
    arret[ok[is.na(gv) | (gv %in% TRUE & nv != 1L)]] <- "parametre_non_determine"
    un <- gv %in% TRUE & nv == 1L
    gs_l[ok[un]] <- vapply(attr(gv, "versions")[un], `[`, "", 1L)
  }
  # borne de la loi de maintien de l'état d'arrivée (B5b, § 2.5 ; M1299) : versions liées des unités
  ind_borne <- .indicateurs_borne_maintien(vue, tables, catalogue, liee, etat_l, poste, gs_l[!is.na(gs_l)])
  ind_borne$garantie <- rep(garantie, nrow(ind_borne))
  params_flux <- catalogue$flux$parametres[catalogue$flux$code_garantie == garantie & catalogue$flux$type_flux == "rente_periodique"]
  if (length(params_flux) != 1L) {
    stop("erreur interne de provie : .engagement_passage() : un seul flux rente_periodique attendu (", garantie, ")",
         call. = FALSE)
  }
  params_flux <- eclater_champ(params_flux)
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  lectures <- .lectures_dossiers(vue, etats_u, rep(TRUE, nu0), lues,
                                 arret = list(population = !is.na(situation), parametres = params_flux))
  # lignes des versions candidates de la garantie liée (même contrat que la garantie du dossier, code
  # de la garantie liée : celles que lit la règle de D10d), garanties_souscrites et parametres, lues
  # par l'arrêt par unité (règle #72, comme B5b ; Q-256 (a) : arrêt au motif du refus) ; aucune pour
  # une unité retirée hors de la population sous D03a, qui ne lit pas la garantie liée (une unité
  # déjà arrêtée, parametre_non_determine, garde les siennes)
  ct_gs <- vv("garanties_souscrites", "id_contrat")
  code_gs <- vv("garanties_souscrites", "code_garantie")
  ct_u <- ct_gs[apparier_cles(dos_gs[i_d], gs_id)]
  cand <- lapply(seq_len(nu0), function(i) {
    if (hors_d03a[i] && arret[i] %in% "hors_population") return(character(0))
    gs_id[cle_renseignee(gs_id) & code_gs %in% liee & !is.na(apparier_cles(ct_gs, ct_u[i]))]
  })
  u_cand <- rep(seq_len(nu0), lengths(cand))
  cand <- as.character(unlist(cand))
  lectures <- c(lectures, list(lecture_unites("garanties_souscrites", "id_garantie_souscrite", cand, unite = u_cand, s2 = FALSE),
                               lecture_unites("parametres", "id_garantie_souscrite", cand, unite = u_cand, s2 = FALSE)))
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  ar <- arret_refus_ligne(vue, pa_tout, paste(garantie, poste, sep = "/"), "engagement", nu0, lectures, etats_u$id_dossier,
                          listees)
  expose <- ar$lignes
  motif_bilan <- pa_tout$postes$motif_arret[pa_tout$postes$garantie == garantie & pa_tout$postes$poste == poste]
  if (length(motif_bilan) == 1L && !is.na(motif_bilan)) return(arreter(motif_bilan, NA_character_))
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  if (any(!is.na(apparier_cles(etats_u$id_dossier, dos_id[pa$k_cr])))) {
    stop("erreur interne de provie : .engagement_passage() : dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9",
         call. = FALSE)
  }
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, poste, "engagement", nu0, lectures)
  # données de chaque unité (assuré et naissance : ci-dessus, avant la garantie liée)
  d03a_u <- !is.na(i_as) & is.na(nai_as) & !(exclu$assures[i_as] %in% TRUE) &
    h("D03a", "assures", i_as, "date_naissance") %in% "regle"
  entree_u <- as.numeric(etats_u$date_entree_etat)
  codes <- rep("", nu0)
  vide <- rep(FALSE, nu0)
  fin_contrat <- structure(rep(NA_real_, nu0), class = "Date")
  contrat_u <- rep(NA_character_, nu0)
  nature_u <- rep(NA_character_, nu0)
  cit_u <- rep(FALSE, nu0)
  hyp_cit <- rep(NA_character_, nu0)
  attente_cit <- rep(FALSE, nu0)
  attente_d03a <- rep(FALSE, nu0)
  attente_ss <- rep(FALSE, nu0)
  refus_d03c <- NULL
  tranches <- list()
  poids <- numeric(0)
  rentes_u <- list()
  lus_ha <- list()
  # paramètre de la version liée (une ligne refusée de portée ligne a arrêté le poste au motif du
  # refus, arret_refus_ligne() ci-dessus)
  lire_l <- function(nom, ig) {
    x <- parametre_vue(vue, nom, gs_id[ig], "engagement")
    if (is.na(x$valeur) || x$ambigu || x$exclu) NA_real_ else x$valeur
  }
  for (i in which(is.na(arret) & !absente)) {
    id <- etats_u$id_dossier[i]
    ig <- apparier_cles(dos_gs[i_d[i]], gs_id)
    il <- apparier_cles(gs_l[i], gs_id)
    # version liée : périodicité, terme, règle de complément, âge de fin de service, taux par catégorie
    periodicite <- vv("garanties_souscrites", "periodicite_prestation")[il]
    terme <- vv("garanties_souscrites", "terme_prestation")[il]
    regle_c <- vv("garanties_souscrites", "regle_complement")[il]
    if (!(periodicite %in% names(MOIS_PERIODE_COTISATION)) || !(terme %in% .TERMES_RENTE) ||
        !(regle_c %in% c("forfaitaire", "deduction_securite_sociale"))) {
      arret[i] <- "parametre_non_determine"
      next
    }
    afs <- lire_l(.PARAMETRE_FIN_SERVICE, il)
    tx <- vapply(names(repartition), function(c) {
      x <- parametre_vue(vue, .PARAMETRE_TAUX_RENTE, gs_id[il], "engagement", categorie = c)
      if (is.na(x$valeur) || x$ambigu || x$exclu) NA_real_ else x$valeur
    }, 0)
    if (is.na(afs) || anyNA(tx)) { arret[i] <- "parametre_non_determine"; next }
    ic <- apparier_cles(vv("garanties_souscrites", "id_contrat")[ig], vv("contrats", "id_contrat"))
    if (is.na(ic) || is.na(vue$parties$contrats[ic])) { arret[i] <- "parametre_non_determine"; next }
    fin_contrat[i] <- vv("contrats", "date_fin")[ic]
    contrat_u[i] <- vv("contrats", "id_contrat")[ic]
    nature_u[i] <- vv("contrats", "nature_contrat")[ic]
    # naissance de l'assuré (D03a : ligne exclue, unité retirée avant la garantie liée, hors_d03a ;
    # `regle`, imputée ci-dessous)
    nai <- nai_as[i]
    if (is.na(nai) && !d03a_u[i]) {
      if (hors_d03a[i]) {
        stop("erreur interne de provie : .engagement_passage() : unit\u00e9 hors de la population sous D03a non retir\u00e9e (",
             etats_u$id_dossier[i], ")", call. = FALSE)
      }
      arret[i] <- "parametre_non_determine"
      next
    }
    # date d'entrée dans l'état (origine de l'ancienneté, automate) ; D08 sous `regle` : survenance du
    # sinistre initial (survenance_rattachement_d08_vue() de `donnees`)
    entree <- entree_u[i]
    i_s <- apparier_cles(etats_u$id_sinistre[i], sin_id)
    if (!is.na(i_s) && h("D08", "sinistres", i_s) %in% "regle") {
      initiale <- survenance_rattachement_d08_vue(vue, "engagement", etats_u$id_sinistre[i])
      if (is.na(initiale)) { arret[i] <- "parametre_non_determine"; next }
      entree <- min(entree, initiale)
      entree_u[i] <- entree
      codes[i] <- joindre_codes(codes[i], "D08")
    }
    if (d03a_u[i]) {
      if (is.na(age_d03a)) {
        attente_d03a[i] <- TRUE
      } else {
        nai <- naissance_imputee_d03a(entree, age_d03a)
        codes[i] <- joindre_codes(codes[i], "D03a")
      }
    }
    # assiette (seule recherche, D03c lu) et montant annuel reconstitué (§ 5.6)
    assiette <- .assiette_affiliation(vue, as_u[i], contrat_u[i], vv("garanties_souscrites", "college")[ig], survenance_sin[i],
                                      poste)
    if (!is.na(assiette$refus)) { refus_d03c <- rbind(refus_d03c, assiette); next }
    if (!is.na(assiette$arret) || is.na(assiette$assiette)) { arret[i] <- "parametre_non_determine"; next }
    if (assiette$d03c) codes[i] <- joindre_codes(codes[i], "D03c")
    # sous deduction_securite_sociale de la version liée : part de la sécurité sociale déduite du taux de
    # chaque catégorie, au plus tôt 0 par catégorie (avis d'actuary sur Q3) ; part absente : unité en
    # attente (refus de lecture R1), montant sans déduction pour les contrôles qui précèdent
    part_ss <- 0
    if (regle_c == "deduction_securite_sociale") {
      if (is.null(par$part_securite_sociale_invalidite)) attente_ss[i] <- TRUE else part_ss <- par$part_securite_sociale_invalidite
    }
    montant <- .montant_rente_reconstitue(assiette$assiette, tx, repartition, part_ss)
    # D07a sous `regle` (Q-257 (a), comme le poste des indemnités, et dans le même ordre : avant l'attente
    # de D03a, l'arrêt précédant les refus de lecture différés, § 5.11) : fin au décès connu, ni passage
    # ni terme au-delà ; décès au plus l'arrêté : aucune rente construite, unité à 0 ; date non
    # déterminée : arrêt
    fins <- numeric(0)
    if (h("D07a", "dossiers", sit_ij$ligne[i]) %in% "regle") {
      if (is.na(sit_ij$date_deces_connu[i])) { arret[i] <- "parametre_non_determine"; next }
      fins <- as.numeric(sit_ij$date_deces_connu[i])
      codes[i] <- joindre_codes(codes[i], "D07a")
    }
    if (attente_d03a[i]) next
    # fin par l'âge de la version liée, par le décès connu, ou par le contrat individuel terminé (#368,
    # un appel) ; unité sans terme dû possible (fin au plus A + 1) : non concernée, comme une unité sans
    # tranche (spécification de B5b, § 4.2, erratum 0.1.4) ; sous fin_contrat, la fin ramenée peut tomber
    # à A + 1 ou avant (unité concernée, valorisée 0 par le test qui suit, jugement_expert)
    fin <- min(c(.date_fin_service(nai, afs, conv), fins))
    ct_i <- .contrat_individuel_termine(conv, nature_u[i], as.numeric(fin_contrat[i]), if ((fin > an + 1) %in% TRUE) fin else NA_real_)
    if (ct_i$concernee) {
      cit_u[i] <- TRUE
      hyp_cit[i] <- ct_i$hypothese
      if (is.na(ct_i$hypothese)) { attente_cit[i] <- TRUE; next }
      fin <- ct_i$fin
    }
    # aucun terme dû possible (fin au plus le lendemain de l'arrêté : toute rente fictive commence au
    # plus tôt à A + 1) : unité valorisée 0 sans lecture ni arrêt, avant le bord A > t_T (§ 5.9, point 1 ;
    # lecture d'actuary, motif de M1309)
    if ((fin <= an + 1) %in% TRUE) { vide[i] <- TRUE; next }
    if ((entree > an) %in% TRUE || is.na(entree)) {
      stop("erreur interne de provie : .engagement_passage() : date d'entr\u00e9e inconnue ou post\u00e9rieure \u00e0 l'arr\u00eat\u00e9 (",
           id, ")", call. = FALSE)
    }
    # grille des anciennetés, ancienneté k et fraction s à l'arrêté (§ 1, § 5.7) ; A > t_T : hors des
    # axes des deux lois (§ 5.9, point 3)
    grille <- as.numeric(ajouter_mois(rep(entree, T_ + 1L), 0:T_)) - 1
    if (an > grille[T_ + 1L]) { arret[i] <- "hors_axes"; next }
    if (an == grille[T_ + 1L]) {
      # bord A = t_T (Q-255 (a), erratum) : ancienneté T atteinte à l'arrêté, seule la rente du terme
      # (poids pi_T, L(x, T) = L(x, A)), aucun mois de passage
      k <- T_
      s <- 0
      mois <- integer(0)
    } else {
      ks <- .pas_fraction(grille, an, rep(0, T_), ".engagement_passage", conv)
      k <- ks$k - 1L
      s <- ks$s
      mois <- k:(T_ - 1L)
    }
    dates <- c(if (length(mois)) .dates_passage(grille, an, k, mois, par$date_passage_mois), grille[T_ + 1L])
    rangs <- c(mois, T_)
    dues <- dates + 1 < fin
    if (!any(dues)) { vide[i] <- TRUE; next }
    terme_du <- dues[length(dues)]
    m_phi <- mois[dues[-length(dues)]]
    # lectures de l'unité, avant la valorisation des rentes (M1300) : loi de maintien de 0 à la
    # dernière ancienneté utile, loi de passage des mois construits
    x <- calculer_age(d(nai), d(entree), conv$age)
    mp <- if (terme_du) T_ - 1L else if (s > 0) k else k - 1L
    lects <- list()
    if (mp >= 0L) lects$m <- list(table = t_m, usage = pg$usage, points = list(age = rep(x, mp + 1L), anciennete = 0:mp),
                                  hors_axes = ha_m)
    if (length(m_phi)) lects$p <- list(table = t_p, usage = pg$usage_part, points = list(age = rep(x, length(m_phi)),
                                                                                          anciennete = m_phi), hors_axes = ha_p)
    motifs <- character(0)
    for (nm in names(lects)) {
      l <- lects[[nm]]
      v <- probabilite(l$table, age = l$points$age, anciennete = l$points$anciennete, hors_axes = l$hors_axes)
      lects[[nm]]$valeurs <- v
      if (length(attr(v, "hors_domaine"))) motifs <- c(motifs, "hors_domaine")
      if (anyNA(v[attr(v, "hors_axes")])) motifs <- c(motifs, "hors_axes")
    }
    if (length(motifs)) { arret[i] <- .ARRETS_VAP_RENTE[min(match(motifs, .ARRETS_VAP_RENTE))]; next }
    for (l in lects) {
      if (length(attr(l$valeurs, "hors_axes"))) {
        lus_ha[[length(lus_ha) + 1L]] <- c(l, list(id = id))
      }
    }
    q <- if (mp >= 0L) 1 - as.vector(lects$m$valeurs) else numeric(0)
    l_a <- survie_effet(grille[seq_len(mp + 2L)], an, q, conv)
    if (!(l_a > 0)) { arret[i] <- "hors_domaine"; next }
    l_k <- c(1, cumprod(1 - q))[k + 1L]
    rho <- .part_apres_arrete(l_a, l_k, if (s > 0) 1 - q[k + 1L] else NA_real_, s)
    phi <- if (length(m_phi)) as.vector(lects$p$valeurs) else numeric(0)
    w <- .poids_passage(phi, m_phi, k, rho, l_a, terme_du, par$part_passage_terme, if (terme_du) prod(1 - q) else NA_real_)
    # rentes fictives (§ 5.6) : une par mois de passage construit et une au terme
    dc <- dates[dues]
    rc <- rangs[dues]
    ids_r <- sprintf("%s/%02d", id, rc)
    tranches[[length(tranches) + 1L]] <- data.frame(
      cle = id, id_rente = ids_r, etat = etat_l, debut = d(dc + 1), fin = d(rep(fin, length(dc))),
      montant_annuel = rep(as.double(montant), length(dc)), date_effet_montant = d(dc), date_naissance = d(rep(nai, length(dc))),
      date_entree_etat = d(dc), origine_survie = d(dc), periodicite = periodicite, terme = terme, sexe = NA_character_,
      regle_presence = "prorata_presence", stringsAsFactors = FALSE)
    poids <- c(poids, stats::setNames(w, ids_r))
    rentes_u[[length(rentes_u) + 1L]] <- data.frame(id_rente = ids_r, unite = i, mois = rc,
                                                    age_entree = calculer_age(d(nai), d(dc), conv$age), stringsAsFactors = FALSE)
  }
  # unités hors de la population (D03a sous X) : retirées
  hors <- arret %in% "hors_population"
  tr <- do.call(rbind, tranches)
  rentes_u <- do.call(rbind, c(list(data.frame(id_rente = character(0), unite = integer(0), mois = integer(0),
                                               age_entree = numeric(0), stringsAsFactors = FALSE)), rentes_u))
  ech <- NULL
  rn <- NULL
  ind_h <- .indicateurs_vides()
  ehd <- rep(FALSE, nrow(rentes_u))
  attente_ehd <- rep(FALSE, nu0)
  if (!is.null(tr) && nrow(tr)) {
    rownames(tr) <- NULL
    ids <- tr$id_rente
    entrees <- function(ids) {
      list(actualisation = data.frame(id_rente = ids, type = "taux", taux = as.double(taux), stringsAsFactors = FALSE),
           frais = data.frame(id_rente = ids,
                              taux_chargement_gestion = plan$frais[[garantie]][[poste]][[.REFERENTIEL_RENTE]]$taux_chargement_gestion,
                              taux_chargement_psap = 0, stringsAsFactors = FALSE),
           revalorisation = data.frame(id_rente = ids,
                                       taux_contrat_en_cours = plan$revalorisation$rentes[[liee]]$contrat_en_cours$taux_futur,
                                       taux_contrat_resilie = plan$revalorisation$rentes[[liee]]$contrat_resilie$taux_futur,
                                       date_fin_contrat = fin_contrat[rentes_u$unite[apparier_cles(ids, rentes_u$id_rente)]],
                                       chemin = paste0("revalorisation$rentes$", liee), stringsAsFactors = FALSE))
    }
    etiq <- list(garantie = garantie, poste = poste, cle = "id_dossier")
    e1 <- entrees(ids)
    v <- vap_rente(tr, lois_l, e1$actualisation, e1$frais, e1$revalorisation, conv, a, etiq)
    rn <- v$rentes
    ech <- v$echeancier
    ind_h <- v$indicateurs
    # rentes arrêtées par le noyau : entrée seule hors du domaine (§ 5.9, point 5 ; M1299) sous
    # entree_hors_domaine, sinon arrêt de l'unité
    j_rn <- apparier_cles(rentes_u$id_rente, rn$id_rente)
    certaines <- character(0)
    for (r in which(!is.na(rn$arret[j_rn]))) {
      i <- rentes_u$unite[r]
      mot <- rn$arret[j_rn[r]]
      if (mot == "hors_domaine" && .entree_seule_hors_domaine(lois_l[[etat_l]], tr[tr$id_rente == rentes_u$id_rente[r], , drop = FALSE],
                                                              conv)) {
        h_ehd <- par$entree_hors_domaine
        if (is.null(h_ehd)) {
          attente_ehd[i] <- TRUE
        } else if (h_ehd == "survie_certaine") {
          ehd[r] <- TRUE
          certaines <- c(certaines, rentes_u$id_rente[r])
          next
        }
        if (is.null(h_ehd)) next
      }
      if (is.na(arret[i]) || match(mot, .ARRETS_PASSAGE) < match(arret[i], .ARRETS_PASSAGE)) arret[i] <- mot
    }
    # survie certaine jusqu'à la fin déterministe (lois vides : service certain, même noyau)
    if (length(certaines)) {
      e2 <- entrees(certaines)
      v2 <- vap_rente(tr[!is.na(apparier_cles(tr$id_rente, certaines)), , drop = FALSE], stats::setNames(list(list()), etat_l), e2$actualisation,
                      e2$frais, e2$revalorisation, conv, a, etiq)
      if (any(!is.na(v2$rentes$arret))) {
        stop("erreur interne de provie : .engagement_passage() : rente en service certain arr\u00eat\u00e9e", call. = FALSE)
      }
      rn <- rbind(rn[is.na(apparier_cles(rn$id_rente, certaines)), , drop = FALSE], v2$rentes)
      ech <- rbind(ech[is.na(apparier_cles(ech$id_rente, certaines)), , drop = FALSE], v2$echeancier)
    }
  }
  # arrêts (§ 5.11) : plus petit dossier (tri radix), premier motif
  k_a <- which(!is.na(arret) & !hors)
  if (length(k_a)) {
    k_a <- k_a[order(etats_u$id_dossier[k_a], match(arret[k_a], .ARRETS_PASSAGE), method = "radix")][1L]
    return(arreter(arret[k_a], etats_u$id_dossier[k_a]))
  }
  # refus de lecture différés, après les arrêts : D03c (R2 puis R1), puis R1 d'age_entree_d03a (poste
  # des indemnités), de conventions$contrat_individuel_termine, d'entree_hors_domaine et de
  # part_securite_sociale_invalidite
  if (!is.null(refus_d03c)) .refuser_lecture_d03c(refus_d03c, poste)
  .refuser_lecture_d03a(garantie, p_ij, attente_d03a, as_u, etats_u$id_dossier)
  .refuser_lecture_contrat_individuel(attente_cit, contrat_u, etats_u$id_dossier, fin_contrat)
  .refuser_lecture_parametre(garantie, poste, "entree_hors_domaine", attente_ehd, etats_u$id_dossier,
                             "rente fictive d'entr\u00e9e hors du domaine de la loi de la garantie li\u00e9e")
  .refuser_lecture_parametre(garantie, poste, "part_securite_sociale_invalidite", attente_ss, etats_u$id_dossier,
                             "garantie li\u00e9e sous deduction_securite_sociale")
  # unités valorisées (hors de la population : garantie liée absente, D03a sous X)
  garde_u <- !hors & !absente
  ids_u <- etats_u$id_dossier[garde_u]
  nu <- length(ids_u)
  echeanciers <- .echeancier_vide()
  montants <- rep(0, nu)
  statut_r <- rep("exact", nu)
  if (!is.null(ech) && nrow(ech)) {
    if (any(ech$echu)) stop("erreur interne de provie : .engagement_passage() : terme \u00e9chu d'une rente fictive", call. = FALSE)
    ech <- .ponderer_lignes(ech, unname(poids[ech$id_rente]))
    ech <- ech[order(ech$cle, ech$id_rente, as.numeric(ech$date), ech$rang, ech$type_flux, method = "radix"), , drop = FALSE]
    montants <- vapply(ids_u, function(x) somme_montants(ech$valeur_actuelle[ech$cle == x])$montant, 0, USE.NAMES = FALSE)
    statut_r <- vapply(ids_u, function(x) statut_le_plus_faible(rn$statut_resultat[rn$cle == x]), "", USE.NAMES = FALSE)
    echeanciers <- data.frame(cle = ech$cle, garantie = rep(garantie, nrow(ech)), referentiel = rep(.REFERENTIEL_RENTE, nrow(ech)),
                              poste = rep(poste, nrow(ech)), date = ech$date, etat = ech$etat, type_flux = ech$type_flux,
                              flux = ech$flux, probabilite = ech$probabilite, actualisation = ech$actualisation,
                              valeur_actuelle = ech$valeur_actuelle, stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
    rownames(echeanciers) <- NULL
  }
  somme <- somme_montants(montants)
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  codes_u <- joindre_codes(codes[garde_u], s2[garde_u])
  # statut : jugement_expert par le poids (D-AT2 (a)), quels que soient les autres abaissements de
  # l'unité (D03a, D03c, D08, S2 de la vue, contrat individuel terminé, survie certaine, déduction de
  # la sécurité sociale, point lu sous derniere_valeur), restitués dans hypotheses_defaut et les
  # indicateurs
  statut <- vapply(seq_len(nu), function(j) statut_le_plus_faible(c(statut_r[j], "jugement_expert")), "")
  dossiers <- data.frame(id_dossier = ids_u, id_sinistre = etats_u$id_sinistre[garde_u], garantie = rep(garantie, nu),
                         referentiel = rep(.REFERENTIEL_RENTE, nu), poste = rep(poste, nu), etat = etats_u$etat[garde_u],
                         date_entree_etat = structure(entree_u[garde_u], class = "Date"), montant = as.double(montants),
                         methode = rep(methode, nu), statut_resultat = statut, hypotheses_defaut = codes_u,
                         stringsAsFactors = FALSE)[COLONNES_DOSSIERS]
  rownames(dossiers) <- NULL
  # indicateurs (§ 5.11)
  ab <- which(absente & !hors)
  ab <- ab[order(etats_u$id_dossier[ab], method = "radix")]
  ind_ab <- .lignes_indicateurs_engagement(length(ab), .REGLE_GARANTIE_LIEE_ABSENTE, poste, garantie, NA_real_, NA_real_, NA,
                                           paste0("id_dossier=", etats_u$id_dossier[ab], ";lien=", LIEN_PASSAGE))
  re <- rentes_u[ehd, , drop = FALSE]
  re <- re[order(etats_u$id_dossier[re$unite], re$mois, method = "radix"), , drop = FALSE]
  ind_ehd <- .lignes_indicateurs_engagement(nrow(re), .REGLE_ENTREE_HORS_DOMAINE, poste, garantie, NA_real_, NA_real_, NA,
                                            paste0("id_dossier=", etats_u$id_dossier[re$unite], ";mois=", re$mois, ";age_entree=",
                                                   re$age_entree, ";hypothese=survie_certaine"))
  ind_cit <- .indicateurs_contrat_individuel(poste, garantie, etats_u$id_dossier[garde_u & cit_u], contrat_u[garde_u & cit_u],
                                             fin_contrat[garde_u & cit_u], hyp_cit[garde_u & cit_u])
  ind_lu <- .indicateurs_vides()
  for (l in lus_ha) {
    ind_lu <- rbind(ind_lu, indicateur_hors_axes(l$table, l$points, l$valeurs, l$usage, "id_dossier", l$id, poste, garantie))
  }
  indicateurs <- rbind(ind_anc, ind_borne, ind_ab, ind_ehd, ind_cit, ind_lu, ind_h)
  rownames(indicateurs) <- NULL
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nu, methode,
                  statut_methode, statut_le_plus_faible(statut), NA_character_)
  if (length(expose)) attr(cel, "refus_ligne") <- expose
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs)
}

# --- Maintien de la garantie décès pendant l'arrêt de travail (spécification de B5c, § 5 et § 6) ---

# Méthodes maintien_deces_decompose et temporaire_deces_arret (METHODES_MAINTIEN_DECES de `garanties` ;
# #414 ; ADR 0014, point 31, annotation du 22 décembre 2026) : la probabilité de mourir en arrêt pendant
# chaque mois d'ancienneté est calculée ici, par unité (.deces_arret_unite()), puis des flux datés
# capital_unique et frais sont remis à valeur_actuelle_probable() (.valoriser_deces_arret()) ; ni
# vap_rente() ni ses auxiliaires de rente ne sont appelés, sauf la lecture d'une loi
# (.lire_loi_rente()), l'ancienneté atteinte (.anciennete_rente()) et les taux de revalorisation selon la
# fin du contrat (.taux_revalorisation_contrat()). Adaptateur du poste (population, regroupement des
# arrêts d'un assuré, refus, indicateurs, cellules) : .engagement_maintien().

# États de l'unité (spécification de B5c, § 4.1) ; garanties dont l'âge de fin de service borne
# l'arrêt, dans l'ordre de lecture (§ 5.6) ; colonnes des pas rendus par .deces_arret_unite().
.ETATS_ARRET_MAINTIEN <- c("incapacite", "invalidite")
.GARANTIES_TERME_ARRET <- c("invalidite", "incapacite")
.COLONNES_PAS_MAINTIEN <- c("chaine", "etat", "debut", "fin", "poids", "occupation", "deces", "passage", "autres", "date",
                            "probabilite")
# Écart de probabilité sous lequel le plafond n'est pas réputé jouer (arrondi des différences de
# survies) : décompte des pas plafonnés seulement, aucun montant n'en dépend.
.TOLERANCE_PLAFOND <- 1e-12

.interne_maintien <- function(...) {
  stop("erreur interne de provie : .deces_arret_unite() : ", ..., call. = FALSE)
}

# Lecture de la mortalité déclarée des assurés en arrêt de travail (usage mortalite_arret_travail) aux
# âges `ages` pour un assuré né le `naissance` (jours) : formes admises de l'usage, age ou age et
# generation, par .lire_loi_rente(). Seule lecture de cet usage, appelée aussi par le témoin « forme
# admise lisible » des tests (#294).
.lire_mortalite_arret <- function(table, ages, naissance, hors_axes) {
  .lire_loi_rente(table, ages, decomposer_date(as.numeric(naissance))$annee, hors_axes)
}

# Motif d'arrêt d'une lecture (`valeurs` : rendu de probabilite()) : hors_domaine, puis hors_axes sous
# `refus` ; NA sinon.
.motif_lecture <- function(valeurs) {
  if (length(attr(valeurs, "hors_domaine"))) return("hors_domaine")
  if (anyNA(valeurs[attr(valeurs, "hors_axes")])) return("hors_axes")
  NA_character_
}

# Nombre d'anciennetés à lire de probabilités de sortie `valeurs` lues depuis l'ancienneté 0
# (spécification de B5c, § 5.4, f)) : jusqu'à la première qui vaut 1, qui épuise la loi (même test que
# .arrerages_rente()) ; toutes sinon.
.anciennetes_lues <- function(valeurs) {
  k <- which(!is.na(valeurs) & valeurs == 1)
  if (length(k)) k[1L] else length(valeurs)
}

# Bornes des pas d'une unité ou d'une chaîne (spécification de B5c, § 5.3 ; jours, fin de journée) :
# `origine`, veilles t_j des dates d'atteinte des anciennetés mensuelles depuis `entree` strictement
# comprises entre `origine` et `fin`, puis `fin` (entree <= origine < fin).
.bornes_maintien <- function(entree, origine, fin) {
  k <- .anciennete_rente(entree, c(origine, fin - 1), 1L)
  j <- k[1L] + seq_len(k[2L] - k[1L])
  c(origine, if (length(j)) as.numeric(ajouter_mois(rep(entree, length(j)), j)) - 1, fin)
}

# Probabilité de décès de chaque pas ]bornes[j], bornes[j + 1]] sachant la vie au début du pas
# (spécification de B5c, § 5.2) : 1 - S(v) / S(u), S survie de survie_effet() sous q' = min(1,
# `coefficient` x q), sur la grille des veilles des dates d'atteinte des âges (`mortalite` :
# list(grille, q)) ; S(u) = 0 : forme directe de survie_conditionnelle(). Toutes causes : seule
# conversion annuel vers pas mensuel.
.deces_pas <- function(mortalite, bornes, coefficient, conventions) {
  q <- pmin(1, coefficient * mortalite$q)
  s <- survie_effet(mortalite$grille, bornes, q, conventions)
  n <- length(bornes)
  p <- 1 - s[-1L] / s[-n]
  for (j in which(!(s[-n] > 0))) p[j] <- 1 - survie_conditionnelle(mortalite$grille, bornes[j], bornes[j + 1L], q, conventions)
  p
}

# Pas d'une chaîne (data.frame .COLONNES_PAS_MAINTIEN) : `chaine` NA pour l'état en cours à l'arrêté,
# mois de passage (ancienneté) sinon ; `occupation` au début du pas, `deces`, `passage` et `autres`
# (autres sorties) rapportés à l'effectif de la chaîne ; `probabilite` = `poids` x `deces`, vue de
# l'arrêté ; `date` : date_capital_pas().
.pas_maintien <- function(chaine, etat, bornes, poids, occupation, deces, passage, autres, regle) {
  n <- length(bornes)
  data.frame(chaine = rep(chaine, n - 1L), etat = rep(etat, n - 1L), debut = bornes[-n], fin = bornes[-1L],
             poids = rep(poids, n - 1L), occupation = occupation, deces = deces, passage = passage, autres = autres,
             date = date_capital_pas(bornes[-n], bornes[-1L], regle), probabilite = poids * deces,
             stringsAsFactors = FALSE)[.COLONNES_PAS_MAINTIEN]
}

# Chaînes d'invalidité d'une unité (spécification de B5c, § 5.4, c) et d)) : `chaines`, data.frame
# (chaine, entree, origine, poids) : invalidité en cours (origine A) ou nées d'un passage (origine =
# entrée) ; `fin` : dernier instant couvert, postérieur à chaque origine. Loi de l'état lue en une fois
# pour toutes les chaînes, à l'âge à l'entrée et aux anciennetés annuelles 0 à celle de la veille de
# `fin`. Pas : décès = min(J(u) q ; J(u) - J(v)), J par survie_conditionnelle(), au moins 0 quand la loi
# n'a aucune sortie ou croît. Loi épuisée (f) : lue jusqu'à k*, première ancienneté de probabilité de
# sortie 1 ; pas arrêtés à la fin de cette ancienneté si elle précède `fin` ; épuisée au plus tard à
# l'origine de la chaîne, hors_domaine. Cellule d'entrée p(y, 0) seule hors du domaine : selon
# `regle_entree` (entree_hors_domaine), mortalite_seule (J(v) = J(u)(1 - q) jusqu'à `fin`, sans plafond),
# arret (hors_domaine), ou NULL (attente : refus de lecture R1 à la charge de l'appelant). Rend list(pas, arret, attente, plafonnes,
# hors_domaine : chaînes sous mortalite_seule, lecture).
.chaines_invalidite <- function(chaines, fin, naissance, loi, mortalite, coefficient, regle_entree, regle_date, conventions) {
  d <- function(x) structure(x, class = "Date")
  y <- calculer_age(d(naissance), d(chaines$entree), conventions$age)
  n <- vapply(chaines$entree, function(e) if (fin - 1 < e) 0L else .anciennete_rente(e, fin - 1, 12L), 0L) + 1L
  lire <- function(n) .lire_loi_rente(loi$table, rep(y, n), decomposer_date(naissance)$annee, loi$hors_axes, sequence(n) - 1L)
  n <- vapply(split(as.vector(lire(n)$valeurs), rep(seq_along(n), n)), .anciennetes_lues, 0L, USE.NAMES = FALSE)
  lecture <- lire(n)
  hd <- rep(FALSE, length(lecture$valeurs))
  hd[attr(lecture$valeurs, "hors_domaine")] <- TRUE
  na_axes <- is.na(lecture$valeurs) & !hd
  res <- list(pas = NULL, arret = NA_character_, attente = FALSE, plafonnes = 0L, hors_domaine = 0L, lecture = lecture)
  pas <- vector("list", nrow(chaines))
  motifs <- character(0)
  for (j in seq_len(nrow(chaines))) {
    i <- sum(n[seq_len(j - 1L)]) + seq_len(n[j])
    e <- chaines$entree[j]
    q_v <- as.vector(lecture$valeurs)[i]
    epuisee <- q_v[n[j]] %in% 1
    grille <- as.numeric(ajouter_mois(rep(e, n[j] + 1L), 12L * (0:n[j]))) - 1
    if (epuisee && grille[n[j] + 1L] <= chaines$origine[j]) { motifs <- c(motifs, "hors_domaine"); next }
    entree_seule <- hd[i[1L]] && !any(hd[i[-1L]]) && !any(na_axes[i])
    if (any(hd[i]) && !(entree_seule && !identical(regle_entree, "arret"))) { motifs <- c(motifs, "hors_domaine"); next }
    if (any(na_axes[i])) { motifs <- c(motifs, "hors_axes"); next }
    if (entree_seule && is.null(regle_entree)) { res$attente <- TRUE; next }
    b <- .bornes_maintien(e, chaines$origine[j], if (epuisee && !entree_seule) min(fin, grille[n[j] + 1L]) else fin)
    m <- length(b)
    q <- .deces_pas(mortalite, b, coefficient, conventions)
    if (entree_seule) {
      if (regle_entree != "mortalite_seule") .interne_maintien("entree_hors_domaine ", regle_entree, " sans branche")
      occ <- cumprod(c(1, 1 - q))[-m]
      deces <- occ * q
      autres <- rep(0, m - 1L)
      res$hors_domaine <- res$hors_domaine + 1L
    } else {
      s <- survie_conditionnelle(grille, chaines$origine[j], b, q_v, conventions)
      occ <- s[-m]
      sorties <- occ - s[-1L]
      deces <- pmax(0, pmin(occ * q, sorties))
      autres <- sorties - deces
      res$plafonnes <- res$plafonnes + sum(occ * q > pmax(0, sorties) + .TOLERANCE_PLAFOND)
    }
    pas[[j]] <- .pas_maintien(chaines$chaine[j], "invalidite", b, chaines$poids[j], occ, deces, 0, autres, regle_date)
  }
  if (length(motifs)) res$arret <- .ARRETS_VAP_RENTE[min(match(motifs, .ARRETS_VAP_RENTE))]
  res$pas <- pas
  res
}

# Méthode maintien_deces_decompose (spécification de B5c, § 5.4) pour une unité en incapacité entrée
# le `entree`, d'origine l'arrêté `a` et de dernier instant couvert `fin` : a) décès pendant
# l'incapacité, plafonnés par les sorties du pas hors passages, min(I(u) q ; (1 - pi_m) x sorties), au
# moins 0 ; pi_m = phi(x, m) / (L(x, m) - L(x, m + 1)), 0 si le mois n'a aucune sortie ; b) une chaîne
# d'invalidité par mois de passage m, née en delta_m (.dates_passage()) si delta_m < fin, de poids
# .poids_passage(), et une au terme T de la loi de passage (dernière ancienneté de son axe plus un) si
# t_T < fin, de poids part_passage_terme x L(x, T) / L(x, A), aucun décès n'étant compté à l'instant du
# terme ; c), d) .chaines_invalidite(). A > t_T : hors_axes ; A = t_T : chaîne du terme seule. Lois lues :
# maintien de 0 au dernier mois utile, passage des mois utiles. L(x, A) nulle : hors_domaine.
# f) loi de maintien épuisée au mois m* (première probabilité de sortie 1) : lue jusqu'à m* ; A au moins
# t_{m* + 1} : hors_domaine ; sinon pas arrêtés à t_{m* + 1}, passages des mois au plus m*, aucune chaîne
# du terme, même si m* = T - 1.
# Un passage du mois supérieur aux sorties de la loi de maintien n'est pas corrigé ici : décès du pas
# nul, le pas étant compté parmi les pas plafonnés, et autres sorties négatives (§ 5.2). Son contrôle
# relève de l'orchestration, sur les lois du plan (.indicateurs_passage_maintien() de
# `calculer_provisions` ; § 9.3, M1389), non de cette fonction ni du poste.
.pas_incapacite_maintien <- function(entree, a, fin, naissance, lois, mortalite, surmortalite, parametres, conventions) {
  d <- function(x) structure(x, class = "Date")
  arreter <- function(motif) list(arret = motif, attente = FALSE, lois_lues = list())
  generation <- decomposer_date(naissance)$annee
  T_ <- max(lois$passage$table$axes$anciennete) + 1L
  grille <- as.numeric(ajouter_mois(rep(entree, T_ + 1L), 0:T_)) - 1
  t_terme <- grille[T_ + 1L]
  if (a > t_terme) return(arreter("hors_axes"))
  fi <- min(fin, t_terme)
  terme <- t_terme < fin
  x <- calculer_age(d(naissance), d(entree), conventions$age)
  lire <- function(dernier) {
    .lire_loi_rente(lois$incapacite$table, rep(x, dernier + 1L), generation, lois$incapacite$hors_axes, 0:dernier)
  }
  utiles <- .anciennete_rente(entree, fi - 1, 1L)
  dernier <- .anciennetes_lues(as.vector(lire(utiles)$valeurs)) - 1L
  l_m <- lire(dernier)
  if (as.vector(l_m$valeurs)[dernier + 1L] %in% 1) {
    if (a >= grille[dernier + 2L]) return(arreter("hors_domaine"))
    fi <- min(fi, grille[dernier + 2L])
    terme <- FALSE
  }
  if (a < t_terme) {
    ks <- .pas_fraction(grille, a, rep(0, T_), ".deces_arret_unite", conventions)
    k <- ks$k - 1L
    s <- ks$s
    mois <- k:dernier
  } else {
    k <- T_
    s <- 0
    mois <- integer(0)
  }
  l_p <- list(age = rep(x, length(mois)), anciennete = mois)
  phi <- if (length(mois)) {
    probabilite(lois$passage$table, age = l_p$age, anciennete = l_p$anciennete, hors_axes = lois$passage$hors_axes)
  } else {
    numeric(0)
  }
  motifs <- c(.motif_lecture(l_m$valeurs), if (length(mois)) .motif_lecture(phi))
  if (any(!is.na(motifs))) return(arreter(.ARRETS_VAP_RENTE[min(match(motifs, .ARRETS_VAP_RENTE), na.rm = TRUE)]))
  lois_lues <- list(c(lois$incapacite, list(points = l_m$points, valeurs = l_m$valeurs)),
                   if (length(mois)) c(lois$passage, list(points = l_p, valeurs = phi)))
  phi <- as.vector(phi)
  q_m <- as.vector(l_m$valeurs)
  effectif <- c(1, cumprod(1 - q_m))
  grille_lue <- grille[seq_len(dernier + 2L)]
  l_a <- survie_effet(grille_lue, a, q_m, conventions)
  if (!(l_a > 0)) return(arreter("hors_domaine"))
  pas <- NULL
  plafonnes <- 0L
  if (length(mois)) {
    b <- .bornes_maintien(entree, a, fi)
    m <- length(b)
    i_u <- survie_effet(grille_lue, b, q_m, conventions) / l_a
    sorties <- i_u[-m] - i_u[-1L]
    sorties_mois <- effectif[mois + 1L] - effectif[mois + 2L]
    part <- ifelse(sorties_mois > 0, phi / sorties_mois, 0)
    bruts <- i_u[-m] * .deces_pas(mortalite, b, surmortalite$incapacite, conventions)
    plafond <- (1 - part) * sorties
    deces <- pmax(0, pmin(bruts, plafond))
    plafonnes <- sum(bruts > pmax(0, plafond) + .TOLERANCE_PLAFOND)
    pas <- .pas_maintien(NA_integer_, "incapacite", b, 1, i_u[-m], deces, part * sorties, plafond - deces,
                         parametres$paiement_capital)
  }
  rho <- .part_apres_arrete(l_a, effectif[k + 1L], if (s > 0) 1 - q_m[k + 1L] else NA_real_, s)
  dates <- c(if (length(mois)) .dates_passage(grille, a, k, mois, parametres$date_passage_mois), if (terme) t_terme)
  poids <- .poids_passage(phi, mois, k, rho, l_a, terme, parametres$part_passage_terme, if (terme) effectif[T_ + 1L] else NA_real_)
  nees <- dates < fin
  chaines <- data.frame(chaine = as.integer(c(mois, if (terme) T_)), entree = dates, origine = dates, poids = poids)[nees, ]
  res <- list(pas = NULL, arret = NA_character_, attente = FALSE, plafonnes = 0L, hors_domaine = 0L, lecture = NULL)
  if (nrow(chaines)) {
    res <- .chaines_invalidite(chaines, fin, naissance, lois$invalidite, mortalite, surmortalite$invalidite,
                               parametres$entree_hors_domaine, parametres$paiement_capital, conventions)
    lois_lues <- c(lois_lues, list(c(lois$invalidite, list(points = res$lecture$points, valeurs = res$lecture$valeurs))))
  }
  list(pas = c(list(pas), res$pas), arret = res$arret, attente = res$attente, plafonnes = plafonnes + res$plafonnes,
       hors_domaine = res$hors_domaine, lois_lues = lois_lues)
}

# Décès en arrêt de travail d'une unité (spécification de B5c, § 5.2 à § 5.6 ; #414), sous la méthode
# `methode` (METHODES_MAINTIEN_DECES) : probabilité, vue de l'arrêté `arrete`, de mourir en arrêt
# pendant chaque pas, et date du décès dans le pas. `unite` : list(etat, date_entree_etat,
# date_naissance (Date), age_fin_garantie, age_terme (âge de terme de l'arrêt, .terme_arret_deces())).
# `lois` : list(mortalite, incapacite, passage, invalidite), chacune list(usage, table, hors_axes) ;
# temporaire_deces_arret ne lit que `mortalite`. `surmortalite` : list(incapacite, invalidite),
# coefficients du plan. `parametres` : paiement_capital ; pour maintien_deces_decompose,
# date_passage_mois, part_passage_terme et, si une chaîne est concernée, entree_hors_domaine.
# Date de fin F = .date_fin_service(naissance, min(age_fin_garantie, age_terme)), exclue, pour les deux
# méthodes ; dernier instant couvert F - 1 ; F <= A + 1 : aucun pas, valeur nulle, aucune loi lue.
#   maintien_deces_decompose : .pas_incapacite_maintien(), ou .chaines_invalidite() (une chaîne
#     d'origine A) pour une unité en invalidité ;
#   temporaire_deces_arret : aucune sortie autre que le décès, coefficient de l'invalidité, ou le plus
#     grand des deux pour une unité en incapacité ; majorant de la précédente sous les
#     conditions du § 5.5 pour une unité en invalidité, constaté et non garanti pour une incapacité.
# Précondition : la date d'entrée est connue et au plus l'arrêté, la naissance connue. Une date
# d'entrée NA ou postérieure à l'arrêté est une erreur interne, jamais une valeur nulle : l'appelant
# arrête alors le poste (§ 9.1) avant l'appel.
# Rend list(pas : data.frame .COLONNES_PAS_MAINTIEN ; fin : F (Date) ; arret : hors_domaine, hors_axes ou
# NA ; attente_entree : entree_hors_domaine exigé et absent (refus de lecture R1) ; plafonnes : nombre de
# pas dont le plafond joue ; hors_domaine : nombre de chaînes sous mortalite_seule ; lois_lues : lois lues
# (usage, table, hors_axes, points, valeurs), pour indicateur_hors_axes()). `pas` a zéro ligne sous un
# arrêt ou une attente. Statut : jugement d'expert (mortalité et coefficients déclarés).
.deces_arret_unite <- function(unite, methode, lois, surmortalite, parametres, conventions, arrete) {
  a <- as.numeric(arrete)
  entree <- as.numeric(unite$date_entree_etat)
  naissance <- as.numeric(unite$date_naissance)
  if (length(entree) != 1L || is.na(entree) || entree > a) {
    .interne_maintien("date d'entr\u00e9e dans l'\u00e9tat inconnue ou post\u00e9rieure \u00e0 l'arr\u00eat\u00e9")
  }
  if (length(naissance) != 1L || is.na(naissance)) .interne_maintien("date de naissance inconnue")
  if (!(unite$etat %in% .ETATS_ARRET_MAINTIEN)) .interne_maintien("\u00e9tat ", unite$etat, " hors de la liste")
  if (anyNA(c(unite$age_fin_garantie, unite$age_terme)) || length(c(unite$age_fin_garantie, unite$age_terme)) != 2L) {
    .interne_maintien("\u00e2ge de fin inconnu")
  }
  date_fin <- .date_fin_service(naissance, min(unite$age_fin_garantie, unite$age_terme), conventions)
  fin <- date_fin - 1
  rendre <- function(pas = NULL, arret = NA_character_, attente = FALSE, plafonnes = 0L, hors_domaine = 0L, lois_lues = list()) {
    p <- if (is.na(arret) && !attente && length(pas)) do.call(rbind, pas)
    if (is.null(p)) p <- .pas_maintien(NA_integer_, unite$etat, a, 1, numeric(0), numeric(0), numeric(0), numeric(0), "fin_pas")
    rownames(p) <- NULL
    list(pas = p, fin = structure(date_fin, class = "Date"), arret = arret, attente_entree = attente && is.na(arret),
         plafonnes = as.integer(plafonnes), hors_domaine = as.integer(hors_domaine), lois_lues = Filter(Negate(is.null), lois_lues))
  }
  if (fin <= a) return(rendre())
  # mortalité lue une fois, aux âges atteints après l'arrêté et jusqu'à la fin (grille des veilles)
  d <- function(x) structure(x, class = "Date")
  ages <- seq.int(calculer_age(d(naissance), d(a + 1), conventions$age), calculer_age(d(naissance), d(fin), conventions$age))
  lm <- .lire_mortalite_arret(lois$mortalite$table, ages, naissance, lois$mortalite$hors_axes)
  motif <- .motif_lecture(lm$valeurs)
  if (!is.na(motif)) return(rendre(arret = motif))
  mortalite <- list(grille = as.numeric(date_atteinte_age(d(naissance), c(ages, max(ages) + 1L), conventions$age)) - 1,
                    q = as.vector(lm$valeurs))
  lois_lues <- list(c(lois$mortalite, list(points = lm$points, valeurs = lm$valeurs)))
  switch(methode,
    temporaire_deces_arret = {
      kappa <- if (unite$etat == "invalidite") surmortalite$invalidite else max(surmortalite$incapacite, surmortalite$invalidite)
      b <- .bornes_maintien(entree, a, fin)
      q <- .deces_pas(mortalite, b, kappa, conventions)
      occ <- cumprod(c(1, 1 - q))[-length(b)]
      rendre(list(.pas_maintien(NA_integer_, unite$etat, b, 1, occ, occ * q, 0, 0, parametres$paiement_capital)), lois_lues = lois_lues)
    },
    maintien_deces_decompose = {
      r <- if (unite$etat == "incapacite") {
        .pas_incapacite_maintien(entree, a, fin, naissance, lois, mortalite, surmortalite, parametres, conventions)
      } else {
        x <- .chaines_invalidite(data.frame(chaine = NA_integer_, entree = entree, origine = a, poids = 1), fin, naissance,
                                 lois$invalidite, mortalite, surmortalite$invalidite, parametres$entree_hors_domaine,
                                 parametres$paiement_capital, conventions)
        c(x, list(lois_lues = list(c(lois$invalidite, list(points = x$lecture$points, valeurs = x$lecture$valeurs)))))
      }
      rendre(r$pas, r$arret, r$attente, if (is.null(r$plafonnes)) 0L else r$plafonnes,
             if (is.null(r$hors_domaine)) 0L else r$hors_domaine, c(lois_lues, r$lois_lues))
    },
    .interne_maintien("m\u00e9thode ", methode, " sans branche de calcul"))
}

# Valeur d'une unité de clé `cle` (spécification de B5c, § 5.1) : `pas`, élément `pas` de
# .deces_arret_unite() ; `capital` (euros) ; `taux` d'actualisation (réel) ; `chargement` (réel) ;
# `revalorisation` : list(en_cours, resilie, date_fin (Date, NA : contrat en cours), chemin : chemin du
# plan). Deux lignes d'échéancier par pas, de même date et de même probabilité, état `deces` :
# capital_unique, capital x revalorisation palier_1er_janvier de l'arrêté à la date du décès, et frais,
# capital_unique x chargement ; somme par valeur_actuelle_probable(). Rend list(valeur, echeancier) ;
# aucun pas : 0 et échéancier de zéro ligne.
.valoriser_deces_arret <- function(cle, pas, capital, taux, chargement, revalorisation, conventions, arrete) {
  dates <- structure(as.numeric(pas$date), class = "Date")
  rv <- .taux_revalorisation_contrat(revalorisation$en_cours, revalorisation$resilie, revalorisation$date_fin, arrete)
  flux <- capital * facteur_revalorisation(rep(arrete, length(dates)), dates, rv$par_annee, "palier_1er_janvier", conventions,
                                           arrete, rv$futur, revalorisation$chemin)
  n <- length(dates)
  ech <- data.frame(cle = rep(cle, 2L * n), date = rep(dates, 2L), etat = rep("deces", 2L * n),
                    type_flux = rep(c("capital_unique", "frais"), each = n), flux = c(flux, flux * chargement),
                    probabilite = rep(pas$probabilite, 2L), stringsAsFactors = FALSE)
  v <- valeur_actuelle_probable(ech, list(type = "taux", taux = taux, origine = arrete), conventions)
  list(valeur = if (n == 0L) 0 else v$valeurs$valeur_actuelle, echeancier = v$echeancier)
}

# Capital décès des unités du maintien (spécification de B5c, § 6.1) : `gs`, version de la garantie
# décès en vigueur à la survenance (identifiants) ; `assure`, `survenance` de l'arrêt (jours ou Date) ;
# `structure`, structure_familiale du poste ; `poste` : poste des hypothèses (D03c). Voie par
# .voie_capital() : forfait, ou reconstitution .capital_structure_familiale() sur l'assiette
# .assiette_affiliation(). Rend data.frame(capital, arret, d03c, refus, refus_ligne, refus_valeur,
# refus_college), une ligne par unité : `arret` parametre_non_determine (voie), ou motif de l'assiette ;
# refus D03c différés (.refuser_lecture_d03c()).
.capital_maintien_deces <- function(vue, gs, assure, survenance, structure, poste) {
  n <- length(gs)
  res <- data.frame(capital = rep(NA_real_, n), arret = rep(NA_character_, n), d03c = rep(FALSE, n), refus = rep(NA_character_, n),
                    refus_ligne = rep(NA_character_, n), refus_valeur = rep(NA_character_, n),
                    refus_college = rep(NA_character_, n), stringsAsFactors = FALSE)
  if (n == 0L) return(res)
  vc <- .voie_capital(vue, gs)
  res$arret[!(vc$voie %in% c("forfait", "reconstitution"))] <- "parametre_non_determine"
  f <- vc$voie %in% "forfait"
  res$capital[f] <- vc$forfait$valeur[f]
  r <- which(vc$voie %in% "reconstitution")
  if (length(r) == 0L) return(res)
  i <- apparier_cles(gs[r], valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite"))
  aa <- .assiette_affiliation(vue, assure[r], valeurs_vue(vue, "garanties_souscrites", "id_contrat")[i],
                              valeurs_vue(vue, "garanties_souscrites", "college")[i], as.numeric(survenance)[r], poste)
  for (x in c("arret", "d03c", "refus", "refus_ligne", "refus_valeur", "refus_college")) res[[x]][r] <- aa[[x]]
  res$capital[r] <- .capital_structure_familiale(aa$assiette, vc$taux$valeur[r], vc$majoration_conjoint$valeur[r],
                                                 vc$majoration_enfant$valeur[r], structure)
  res
}

# Âge de terme de l'arrêt (spécification de B5c, § 5.6 ; QB5c-1 (a), QB5c-3 (a), M1379, M1381) des unités
# de clé (`contrat`, `college`, `survenance`) du contrat qui couvre le décès : age_fin_service de la
# version de la garantie invalidite en vigueur à la survenance (garantie_en_vigueur_cles()), à défaut
# de version, de celle de la garantie incapacite, à défaut `age_fin_arret` du plan (NULL : non
# déclaré). Rend data.frame(age, origine (invalidite, incapacite, plan ; NA sinon), version :
# identifiant de la version trouvée, unique, dont le paramètre est lu, déterminé ou non (NA sinon), arret :
# parametre_non_determine si le verdict est inconnu, si plusieurs versions sont en vigueur ou si le
# paramètre d'une version trouvée n'est pas déterminé, attente : age_fin_arret exigé et absent, refus de
# lecture R1 à la charge de l'appelant), une ligne par unité. Une survenance NA, que
# garantie_en_vigueur_cles() rendrait FALSE, est une erreur interne : l'appelant arrête le poste avant.
.terme_arret_deces <- function(vue, contrat, college, survenance, age_fin_arret) {
  if (anyNA(survenance)) {
    stop("erreur interne de provie : .terme_arret_deces() : survenance inconnue", call. = FALSE)
  }
  n <- length(survenance)
  res <- data.frame(age = rep(NA_real_, n), origine = rep(NA_character_, n), version = rep(NA_character_, n),
                    arret = rep(NA_character_, n), attente = rep(FALSE, n), stringsAsFactors = FALSE)
  for (code in .GARANTIES_TERME_ARRET) {
    k <- which(is.na(res$origine) & is.na(res$arret))
    if (length(k) == 0L) break
    v <- garantie_en_vigueur_cles(vue, code, contrat[k], college[k], survenance[k], versions = TRUE)
    versions <- attr(v, "versions")
    res$arret[k[is.na(v) | (v %in% TRUE & lengths(versions) != 1L)]] <- "parametre_non_determine"
    un <- which(v %in% TRUE & lengths(versions) == 1L)
    if (length(un) == 0L) next
    res$version[k[un]] <- unlist(versions[un])
    p <- parametre_vue(vue, .PARAMETRE_FIN_SERVICE, unlist(versions[un]), "engagement")
    nd <- is.na(p$valeur) | p$ambigu | p$exclu | p$refuse
    res$arret[k[un[nd]]] <- "parametre_non_determine"
    res$age[k[un[!nd]]] <- p$valeur[!nd]
    res$origine[k[un[!nd]]] <- code
  }
  k <- is.na(res$origine) & is.na(res$arret)
  if (is.null(age_fin_arret)) {
    res$attente[k] <- TRUE
  } else {
    res$age[k] <- age_fin_arret
    res$origine[k] <- "plan"
  }
  res
}

# Lignes d'indicateur .REGLE_MAINTIEN_PRESUME du poste `poste` de la garantie `garantie` (deces)
# (spécification de B5c, § 9.4 ; #106 ; condition suffisante seulement) : une ligne par garantie
# souscrite de ce code, retenue, de couverture non exclue pour engagement
# (garanties_couverture_exclue()), d'un contrat collectif, de clause maintien_deces FALSE, en vigueur à
# l'arrêté, dont le contrat et le collège portent chacune des garanties de .GARANTIES_TERME_ARRET en
# vigueur à l'arrêté (garantie_en_vigueur_cles(), seule règle, lue à la date d'arrêté) ; lignes dans
# l'ordre des octets des garanties souscrites. Une garantie d'arrêt exclue pour engagement compte comme
# portée ; contrats.date_fin n'est pas lue. Condition non établie : aucune ligne, la donnée étant déjà
# nommée au bilan de la base. Cas : table contrats ou garanties_souscrites refusée en portée table, ou
# colonne de .LECTURES_MAINTIEN_PRESUME refusée en portée colonne (rien n'est lu) ; clause manquante ;
# nature, collège ou date de la version (décès) refusés en portée ligne ; garantie d'arrêt sans version
# en vigueur dont les deux dates sont acceptées (garantie_en_vigueur_cles() lit une date refusée en
# portée ligne : écartée ici) ; date tenue pour inconnue par D02a. Signalement seul : valeur_regle et
# valeur_retenue NA, depassement TRUE, detail « id_contrat=…;id_garantie_souscrite=… ». Appelée une
# fois par le poste (.engagement_maintien()), avant tout arrêt, donc émise aussi par un poste arrêté.
.REGLE_MAINTIEN_PRESUME <- "maintien_deces_presume"
.LECTURES_MAINTIEN_PRESUME <- list(
  contrats = c("id_contrat", "nature_contrat"),
  garanties_souscrites = c("id_garantie_souscrite", "id_contrat", "code_garantie", "college", "date_effet", "date_fin",
                           "maintien_deces"))
.indicateurs_maintien_presume <- function(vue, garantie, poste) {
  rt <- vue$bilan$refus_tables
  for (t in names(.LECTURES_MAINTIEN_PRESUME)) {
    colonnes <- rt$colonne[rt$table == t & rt$portee == "colonne"]
    if (table_refusee_vue(vue, t) || length(intersect(colonnes, .LECTURES_MAINTIEN_PRESUME[[t]]))) return(.indicateurs_vides())
  }
  gs <- "garanties_souscrites"
  vv <- function(colonne) valeurs_vue(vue, gs, colonne)
  id <- as.character(vv("id_garantie_souscrite"))
  code_g <- vv("code_garantie")
  clause <- vv("maintien_deces")
  nature <- valeurs_vue(vue, "contrats", "nature_contrat")
  nature[lignes_refus_ligne_vue(vue, "contrats", "nature_contrat")] <- NA
  nature <- nature[apparier_cles(vv("id_contrat"), valeurs_vue(vue, "contrats", "id_contrat"))]
  k <- which(!is.na(code_g) & code_g == garantie & clause %in% FALSE & cle_renseignee(id) &
               is.na(apparier_cles(id, garanties_couverture_exclue(vue, "engagement"))) &
               !is.na(nature) & !(nature %in% "individuel") &
               !lignes_refus_ligne_vue(vue, gs, "college"))
  k <- k[order(id[k], method = "radix")]
  contrat <- as.character(vv("id_contrat"))[k]
  college <- as.character(vv("college"))[k]
  # versions de `code` en vigueur à l'arrêté, dont aucune date n'est refusée en portée ligne
  dates_sures <- id[!lignes_refus_ligne_vue(vue, gs, "date_effet") & !lignes_refus_ligne_vue(vue, gs, "date_fin")]
  en_vigueur <- function(code) {
    v <- garantie_en_vigueur_cles(vue, code, contrat, college, rep(vue$bilan$vue$date_arrete, length(k)), versions = TRUE)
    lapply(attr(v, "versions"), function(x) x[!is.na(apparier_cles(x, dates_sures))])
  }
  # la version elle-même, et non une autre version de même contrat et de même collège
  versions <- en_vigueur(garantie)
  presume <- vapply(seq_along(k), function(j) !is.na(apparier_cles(id[k[j]], versions[[j]])), NA)
  for (code in .GARANTIES_TERME_ARRET) presume <- presume & lengths(en_vigueur(code)) > 0L
  .lignes_indicateurs_engagement(sum(presume), .REGLE_MAINTIEN_PRESUME, poste, garantie, NA_real_, NA_real_, TRUE,
                                 paste0("id_contrat=", contrat[presume], ";id_garantie_souscrite=", id[k][presume]))
}

# --- Maintien de la garantie décès : adaptateur du poste (spécification de B5c, § 4, § 6, § 7 et § 9 ; #414) ---

# Motifs d'arrêt d'une unité, dans l'ordre de priorité du § 9.1, point 2.
.ARRETS_MAINTIEN <- c("parametre_non_determine", "affiliation_non_determinee", "assiette_non_determinee", .ARRETS_VAP_RENTE)
# Paramètre de la version décès lu avec le terme de l'arrêt (§ 5.6) ; paramètres lus sur cette version ;
# colonnes d'evenements de l'automate de l'arrêt que lit le poste (lectures.csv, § 10.3 : la catégorie
# d'invalidité n'en est pas, aucun montant n'en dépend).
.PARAMETRE_FIN_GARANTIE <- "age_fin_garantie"
.PARAMETRES_MAINTIEN <- c(.PARAMETRES_CAPITAL, .PARAMETRE_FIN_GARANTIE)
.COLONNES_EVENEMENTS_MAINTIEN <- setdiff(.COLONNES_AUTOMATE_EVENEMENTS_ARRET, "categorie_invalidite")
# Motifs de clôture d'un dossier d'IAD dont le capital a été versé (§ 4.3, cas (i)) : la couverture décès
# est éteinte. Sous un autre motif, ou un motif manquant, rien n'est versé.
.MOTIFS_CAPITAL_VERSE <- c("regle", "depot_cdc")

# Issue de l'invalidité absolue et définitive (IAD) de l'assuré `assure` pour le contrat `contrat`
# (vecteurs parallèles, un couple par ligne rendue ; spécification de B5c, § 4.3 ; spécification de B6,
# § 2 ; #423) : un même capital se compte une fois et une seule, la couverture décès n'est éteinte que si
# le capital est versé ou encore dû. Dossiers lus : ceux de la garantie `garantie` du même contrat, d'un
# sinistre iad de l'assuré, non exclus pour la famille `famille` ; `sinistres` et `dossiers` (NULL : tous,
# ou logique sur les lignes de la table) les restreignent à ceux que l'appelant lit. `issue`, dans cet
# ordre de priorité :
#   non_determine : un dossier d'état ou d'événement non déterminé (.evenements_deces_nd()), ou un dossier
#     d'un sinistre iad de l'assuré dont la garantie souscrite n'est pas lisible à l'arrêté
#     (dossiers_garantie_invisible(), seule implémentation ; dictionnaire 1.6, § 6, règle 1) : rattaché à
#     un contrat inconnu, il vaut pour tous ceux de l'assuré ; rien n'est lu de cette garantie ;
#   retrait : un dossier clos de motif .MOTIFS_CAPITAL_VERSE (capital fixé ou non), ou non clos à capital
#     fixé (P1 ou P2 le porte) ;
#   en_cours : un dossier ouvert sans capital fixé ; `dossier` : le plus petit (tri radix), un seul
#     facteur 1 - probabilite_reconnaissance_iad quel que soit leur nombre ;
#   aucune : dossiers clos d'un autre motif ou de motif manquant, capital fixé ou non, ou aucun dossier.
# Rend data.frame(issue ; dossier : celui d'une issue en_cours ; sous non_determine, le plus petit (tri radix)
# des dossiers iad de l'assuré à garantie souscrite non lisible, NA pour un état non déterminé sur une
# version lisible ; NA sinon ; dossier_lu : un dossier iad de l'assuré au moins est lu sur ce contrat, qui
# sépare, sous l'issue `aucune`, l'IAD refusée de l'IAD sans dossier (spécification de B6b, § 5.2 ; #443) ;
# un dossier de garantie souscrite non lisible, de contrat inconnu, n'est pas lu). Sans point : seule
# règle, lue par le maintien de la garantie décès (.population_maintien(), famille engagement), par la
# temporaire décès (`risque_en_cours`) et par le capital dû au second décès (.reconnaissances_iad()) ; non
# exportée.
issue_iad_contrats <- function(vue, garantie, famille, assure, contrat, sinistres = NULL, dossiers = NULL) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  res <- data.frame(issue = rep("aucune", length(contrat)), dossier = rep(NA_character_, length(contrat)),
                    dossier_lu = rep(FALSE, length(contrat)), stringsAsFactors = FALSE)
  ia <- etats_a_date(vue, garantie, famille)
  i_d <- apparier_cles(ia$id_dossier, vv("dossiers", "id_dossier"))
  i_s <- apparier_cles(ia$id_sinistre, vv("sinistres", "id_sinistre"))
  # dossier d'un sinistre iad dont la garantie souscrite n'est pas lisible : contrat inconnu
  invisibles <- dossiers_garantie_invisible(vue, famille)
  j_d <- apparier_cles(invisibles, vv("dossiers", "id_dossier"))
  j_s <- apparier_cles(vv("dossiers", "id_sinistre")[j_d], vv("sinistres", "id_sinistre"))
  sans_contrat <- vv("sinistres", "nature_sinistre")[j_s] %in% "iad"
  if (!is.null(sinistres)) sans_contrat <- sans_contrat & sinistres[j_s] %in% TRUE
  if (!is.null(dossiers)) sans_contrat <- sans_contrat & dossiers[j_d] %in% TRUE
  # premier rang apparié : le plus petit dossier (dossiers_garantie_invisible() est triée)
  i_inv <- apparier_cles(assure, vv("sinistres", "id_assure")[j_s[sans_contrat]])
  res$dossier <- as.character(invisibles[sans_contrat])[i_inv]
  res$issue[!is.na(i_inv)] <- "non_determine"
  lu <- ia$etat %in% "iad" & !is.na(i_d) & !(vue$exclu[[famille]]$dossiers[i_d] %in% TRUE)
  if (!is.null(sinistres)) lu <- lu & sinistres[i_s] %in% TRUE
  if (!is.null(dossiers)) lu <- lu & dossiers[i_d] %in% TRUE
  k <- which(lu)
  k <- k[order(ia$id_dossier[k], method = "radix")]
  if (length(k) == 0L) return(res)
  ia <- ia[k, , drop = FALSE]
  ct_ia <- vv("garanties_souscrites", "id_contrat")[apparier_cles(vv("dossiers", "id_garantie_souscrite")[i_d[k]],
                                                                  vv("garanties_souscrites", "id_garantie_souscrite"))]
  as_ia <- vv("sinistres", "id_assure")[i_s[k]]
  nd <- is.na(ia$etat_dossier) |
    !is.na(apparier_cles(ia$id_dossier, vv("evenements", "id_dossier")[.evenements_deces_nd(vue, famille)]))
  # capital versé, ou encore dû (P1 ou P2 le porte)
  retrait <- ifelse(ia$etat_dossier == "clos", ia$motif_cloture %in% .MOTIFS_CAPITAL_VERSE, !is.na(ia$montant_en_vigueur))
  for (i in which(!is.na(apparier_cles(contrat, ct_ia)) & !is.na(apparier_cles(assure, as_ia)))) {
    m <- which(!is.na(apparier_cles(ct_ia, contrat[i])) & !is.na(apparier_cles(as_ia, assure[i])))
    if (length(m) == 0L) next
    res$dossier_lu[i] <- TRUE
    if (res$issue[i] != "aucune") next
    ouverts <- m[ia$etat_dossier[m] %in% "ouvert"]
    if (any(nd[m])) {
      res$issue[i] <- "non_determine"
    } else if (any(retrait[m])) {
      res$issue[i] <- "retrait"
    } else if (length(ouverts)) {
      res$issue[i] <- "en_cours"
      res$dossier[i] <- ia$id_dossier[ouverts[1L]]
    }
  }
  res
}

# Codes de `regle` des indicateurs du poste (§ 9.3 ; iad_en_cours, sans point, lu aussi par
# `risque_en_cours`) ; garanties dont les prestations ouvertes en maintien ne sont pas provisionnées
# (M1190, B6) ; limites déclarées (détail fixe).
.REGLE_CAPITAL_SEUL <- "maintien_capital_seul"
.REGLE_FIN_AVANT_TERME <- "fin_garantie_avant_terme"
.REGLE_TERME_DECLARE <- "terme_arret_declare"
.REGLE_ARRETS_MULTIPLES <- "arrets_multiples"
REGLE_IAD_EN_COURS <- "iad_en_cours"
.REGLE_RECHUTE_DELAI_ND <- "rechute_delai_non_determine"
.REGLE_PLAFOND_DECES <- "part_deces_plafonnee"
.REGLE_RECOUVREMENT <- "recouvrement_prorata"
.REGLE_LIMITES_MAINTIEN <- "maintien_limites"
.GARANTIES_NON_MAINTENUES <- c("rente_conjoint", "rente_education", "double_effet")
.LIMITES_MAINTIEN <- "arrets_non_declares;rechute_apres_resiliation;exoneration_supposee;reprise_non_connue"
# Mois du majorant du recouvrement avec les cotisations non échues de P3 (§ 8 : cotisations annuelles ou
# plus courtes).
.MOIS_RECOUVREMENT <- 12L

# Population du poste du maintien de la garantie `garantie` (spécification de B5c, § 4.1 à § 4.3 et
# § 9.1) : une unité par couple (sinistre d'arrêt de travail, version de la garantie). Ordre de lecture :
#   1. sinistres arret_travail (ou de nature refusée de portée ligne) retenus, non exclus pour
#      engagement ; un sinistre exclu est écarté avant toute lecture de sa cause ;
#   2. hors population : état terminé (clos, deces, retraite, sortie sans motif : D05) déterminé ; assuré
#      d'un sinistre deces retenu survenu au plus tard à l'arrêté (§ 4.3, pour tous ses contrats) ;
#      assuré exclu sous D03a, sans date de naissance ;
#   3. état non déterminé (`nd`) : cause de .CAUSES_ND_ARRET_IJ, événement de l'automate refusé
#      (.evenements_arret_nd()), nature refusée, survenance inconnue (absente, refusée, D02a sous H) ou
#      postérieure à l'arrêté, date d'entrée NA, sinistre deces de l'assuré de survenance inconnue ;
#      l'appartenance se lit à trois valeurs : versions collectives de clause TRUE ou non déterminée des
#      (contrat, collège) auxquels l'assuré est ou a été affilié, sans condition de date (tous les
#      contrats si l'assuré n'est pas connu) : parametre_non_determine ; toutes FALSE : hors population ;
#   4. état déterminé : affiliation retenue et non exclue couvrant la survenance (type_affiliation n'est
#      pas lu : portabilité incluse), puis version en vigueur à la survenance
#      (garantie_en_vigueur_cles()) ; clause FALSE : hors population ; clause non déterminée, plusieurs
#      versions, version de date, de collège ou de code refusés ou inconnus : parametre_non_determine ;
#      couverture de la survenance par l'affiliation, ou son collège, non déterminés :
#      affiliation_non_determinee.
# Contrat individuel et garantie de couverture exclue : hors population. IAD (§ 4.3 ;
# issue_iad_contrats(), seule règle) : non_determine, parametre_non_determine ; retrait, unité retirée ;
# en_cours, `dossier_iad`. Rend data.frame(cle, id_sinistre, version, contrat, college, assure,
# survenance (jours), etat, entree (jours, automate), arret, dossier_iad), une ligne par unité, triée par
# clé ; `version` NA : version de visibilité non déterminée (clé : le sinistre) ; attributs
# rechutes_hors_delai et rechutes_delai_non_determine de l'automate.
.population_maintien <- function(vue, garantie) {
  an <- as.numeric(vue$bilan$vue$date_arrete)
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  texte <- function(t, c1) as.character(vv(t, c1))
  refusee <- function(t, c1) lignes_refus_ligne_vue(vue, t, c1)
  inconnue <- function(t, c1) refusee(t, c1) | dates_inconnues_vue(vue, t, c1)
  exclu <- vue$exclu$engagement
  # 1. sinistres d'arrêt de travail
  id_s <- texte("sinistres", "id_sinistre")
  assure_s <- texte("sinistres", "id_assure")
  nature_s <- vv("sinistres", "nature_sinistre")
  nature_nd <- refusee("sinistres", "nature_sinistre")
  surv_s <- as.numeric(vv("sinistres", "date_survenance"))
  surv_nd <- is.na(surv_s) | inconnue("sinistres", "date_survenance")
  assure_nd <- !cle_renseignee(assure_s) | refusee("sinistres", "id_assure")
  k <- which(vue$retenu$sinistres & !exclu$sinistres & cle_renseignee(id_s) & (nature_s %in% "arret_travail" | nature_nd))
  k <- k[order(id_s[k], method = "radix")]
  e <- etats_sinistres_arret_vue(vue, "engagement", id_s[k])
  # 2. et 3. sinistres deces de l'assuré ; D03a exclu ; état non déterminé
  dc <- which(vue$retenu$sinistres & nature_s %in% "deces" & !nature_nd & !assure_nd)
  decede <- !assure_nd[k] & !is.na(apparier_cles(assure_s[k], assure_s[dc[!surv_nd[dc] & surv_s[dc] <= an]]))
  decede_nd <- !assure_nd[k] & !is.na(apparier_cles(assure_s[k], assure_s[dc[surv_nd[dc]]]))
  i_as <- apparier_cles(assure_s[k], vv("assures", "id_assure"))
  hors_d03a <- !is.na(i_as) & is.na(vv("assures", "date_naissance")[i_as]) & exclu$assures[i_as] %in% TRUE
  en_arret <- e$etat %in% .ETATS_ARRET_MAINTIEN
  nd <- nature_nd[k] | e$cause %in% .CAUSES_ND_ARRET_IJ |
    !is.na(apparier_cles(id_s[k], texte("evenements", "id_sinistre")[.evenements_arret_nd(vue, .COLONNES_EVENEMENTS_MAINTIEN)])) |
    (en_arret & (surv_nd[k] | surv_s[k] > an | is.na(e$date_entree_etat) | decede_nd))
  garde <- (nd | en_arret) & !decede & !hors_d03a
  k <- k[garde]
  nd <- nd[garde]
  # versions de la garantie, collectives, de couverture non exclue, par contrat
  gs <- "garanties_souscrites"
  id_g <- texte(gs, "id_garantie_souscrite")
  ct_g <- texte(gs, "id_contrat")
  col_g <- texte(gs, "college")
  code_g <- texte(gs, "code_garantie")
  code_nd <- refusee(gs, "code_garantie")
  code_nd[garanties_code_refuse(vue, "engagement")] <- TRUE
  nature_c <- vv("contrats", "nature_contrat")
  nature_c[refusee("contrats", "nature_contrat")] <- NA
  nature_g <- nature_c[apparier_cles(ct_g, vv("contrats", "id_contrat"))]
  clause <- vv(gs, "maintien_deces")
  clause[refusee(gs, "maintien_deces")] <- NA
  col_nd <- !cle_renseignee(col_g) | refusee(gs, "college")
  effet <- as.numeric(vv(gs, "date_effet"))
  effet[inconnue(gs, "date_effet")] <- NA
  fin <- as.numeric(vv(gs, "date_fin"))
  fin_nd <- inconnue(gs, "date_fin")
  fin[fin_nd] <- NA
  floue <- code_nd | col_nd | is.na(effet) | fin_nd
  v <- which(vue$retenu[[gs]] & cle_renseignee(id_g) & cle_renseignee(ct_g) & ((!is.na(code_g) & code_g == garantie) | code_nd) &
               is.na(apparier_cles(id_g, garanties_couverture_exclue(vue, "engagement"))) & !(nature_g %in% "individuel"))
  par_contrat <- split(v, ct_g[v])
  # versions du contrat `ct` au collège `col` (NA : non déterminé), dont les dates connues n'excluent pas `s`
  versions <- function(ct, col, s = NA_real_) {
    j <- par_contrat[[ct]]
    j <- j[is.na(col) | col_nd[j] | (col_g[j] == col) %in% TRUE]
    if (is.na(s)) return(j)
    j[!((effet[j] > s) %in% TRUE | (fin[j] < s) %in% TRUE)]
  }
  # affiliations retenues et non exclues, par assuré
  af <- "affiliations"
  af_as <- texte(af, "id_assure")
  af_ct <- texte(af, "id_contrat")
  af_col <- texte(af, "college")
  af_col[!cle_renseignee(af_col) | refusee(af, "college")] <- NA
  af_deb <- as.numeric(vv(af, "date_debut"))
  af_deb[inconnue(af, "date_debut")] <- NA
  af_fin <- as.numeric(vv(af, "date_fin"))
  af_fin_nd <- inconnue(af, "date_fin")
  af_fin[af_fin_nd] <- NA
  l_af <- which(vue$retenu[[af]] & !exclu[[af]] & cle_renseignee(af_as) & cle_renseignee(af_ct))
  par_assure <- split(l_af, af_as[l_af])
  # 4. couples (contrat, collège) des affiliations couvrant la survenance, et versions en vigueur
  paires <- lapply(seq_along(k), function(i) {
    if (nd[i] || assure_nd[k[i]]) return(NULL)
    l <- par_assure[[assure_s[k[i]]]]
    s <- surv_s[k[i]]
    l <- l[!((af_deb[l] > s) %in% TRUE | (af_fin[l] < s) %in% TRUE)]
    if (length(l) == 0L) return(NULL)
    sure <- !is.na(af_deb[l]) & !af_fin_nd[l] & !is.na(af_col[l])
    x <- data.frame(i = i, contrat = af_ct[l], college = af_col[l], sure = sure, stringsAsFactors = FALSE)
    x <- x[order(!x$sure), , drop = FALSE]
    x[!duplicated(x[c("contrat", "college")]), , drop = FALSE]
  })
  paires <- do.call(rbind, c(list(data.frame(i = integer(0), contrat = character(0), college = character(0), sure = logical(0),
                                             stringsAsFactors = FALSE)), paires))
  gv <- garantie_en_vigueur_cles(vue, garantie, paires$contrat, paires$college, surv_s[k[paires$i]], versions = TRUE)
  trouvees <- attr(gv, "versions")
  unites <- list()
  ajouter <- function(i, j, arret) {
    if (length(j)) unites[[length(unites) + 1L]] <<- data.frame(i = i, j = j, arret = arret, stringsAsFactors = FALSE)
  }
  ouverte <- function(j) j[!(clause[j] %in% FALSE)]
  for (i in which(nd | assure_nd[k])) {
    if (assure_nd[k[i]]) {
      ajouter(i, ouverte(v), "parametre_non_determine")
      next
    }
    l <- par_assure[[assure_s[k[i]]]]
    j <- unlist(lapply(l, function(x) versions(af_ct[x], af_col[x])))
    ajouter(i, ouverte(unique(j)), "parametre_non_determine")
  }
  for (p in seq_len(nrow(paires))) {
    i <- paires$i[p]
    j <- versions(paires$contrat[p], paires$college[p], surv_s[k[i]])
    if (!paires$sure[p]) {
      ajouter(i, ouverte(j), "affiliation_non_determinee")
      next
    }
    # une version de dates, de collège et de code connus, en vigueur, décide seule ; sinon les versions floues
    sures <- j[!floue[j] & !is.na(apparier_cles(id_g[j], trouvees[[p]]))]
    if (length(sures) == 1L) {
      ajouter(i, ouverte(sures), if (is.na(clause[sures]) || is.na(nature_g[sures])) "parametre_non_determine" else NA_character_)
    } else if (length(sures) > 1L) {
      ajouter(i, ouverte(sures), "parametre_non_determine")
    } else if (any(floue[j])) {
      ajouter(i, ouverte(j[floue[j]]), "parametre_non_determine")
    } else if (is.na(gv[p])) {
      ajouter(i, NA_integer_, "parametre_non_determine")
    }
  }
  x <- do.call(rbind, c(list(data.frame(i = integer(0), j = integer(0), arret = character(0), stringsAsFactors = FALSE)), unites))
  # une unité par (sinistre, version) : un arrêt prime sur une unité déterminée
  x <- x[order(x$i, x$j, match(x$arret, .ARRETS_MAINTIEN)), , drop = FALSE]
  x <- x[!duplicated(x[c("i", "j")]), , drop = FALSE]
  s <- k[x$i]
  j_e <- apparier_cles(id_s[s], e$id_sinistre)
  cle <- rep(NA_character_, nrow(x))
  av <- !is.na(x$j)
  cle[av] <- .cle_maintien(id_s[s[av]], id_g[x$j[av]])
  cle[!av] <- id_s[s[!av]]
  u <- data.frame(cle = cle, id_sinistre = id_s[s], version = id_g[x$j], contrat = ct_g[x$j], college = col_g[x$j],
                  assure = assure_s[s], survenance = surv_s[s], etat = e$etat[j_e], entree = as.numeric(e$date_entree_etat)[j_e],
                  arret = x$arret, dossier_iad = rep(NA_character_, nrow(x)), stringsAsFactors = FALSE)
  # invalidité absolue et définitive déclarée au même contrat (§ 4.3)
  iad <- issue_iad_contrats(vue, garantie, "engagement", u$assure, u$contrat)
  u$arret[iad$issue == "non_determine"] <- "parametre_non_determine"
  u$dossier_iad <- ifelse(iad$issue == "en_cours", iad$dossier, NA_character_)
  u <- u[iad$issue != "retrait", , drop = FALSE]
  u <- u[order(u$cle, method = "radix"), , drop = FALSE]
  rownames(u) <- NULL
  for (a in c("rechutes_hors_delai", "rechutes_delai_non_determine")) attr(u, a) <- attr(e, a)
  u
}

# Population lisible malgré un arrêt du bilan (`pa` : postes_a_arreter()) : les lignes de refus_tables de
# portée table ou colonne qui arrêtent le poste portent toutes sur une table ou une colonne qui ne décide
# ni de la population ni des lignes lues par unité (parametres en portée table ; .COLONNES_HORS_POPULATION),
# et aucun arrêt ne vient d'une visibilité non déterminée. L'exposition du poste aux lignes de portée
# ligne ne dépend alors pas de l'arrêt du bilan (spécification `donnees` v1.9, § 9.2, erratum 1.9.4 ; #175).
.COLONNES_HORS_POPULATION <- c("affiliations.salaire_reference", "contrats.date_terme", "garanties_souscrites.periodicite_cotisation",
                               "garanties_souscrites.taux_technique_tarif", "garanties_souscrites.type_assiette")
.population_maintien_lisible <- function(vue, plan, catalogue, garantie, poste, pa) {
  if (arret_bilan_population(catalogue, vue$bilan, plan$postes, garantie, poste, NULL, TRUE)) return(FALSE)
  rt <- pa$refus_tables
  cle <- paste(garantie, poste, sep = "/")
  arrete <- !is.na(rt$postes_arretes) & rt$portee != "ligne" &
    vapply(strsplit(as.character(rt$postes_arretes), ";", fixed = TRUE), function(x) any(x == cle), NA)
  hors <- (rt$table == "parametres" & rt$portee == "table") | paste(rt$table, rt$colonne, sep = ".") %in% .COLONNES_HORS_POPULATION
  any(arrete) && all(hors[arrete])
}

# Clé d'une unité (spécification de B5c, § 4.5) : identifiant composite (sinistre, version de la garantie).
.cle_maintien <- function(id_sinistre, version) {
  if (length(id_sinistre) == 0L) return(character(0))
  identifiant_composite(list(as.character(id_sinistre), as.character(version)))
}

# Lignes lues par chaque unité `u` (.population_maintien()) du poste (§ 9.1, point 1 ; arrêt par unité et
# détection S2) : sinistre de l'arrêt et événements lus par son automate ; sinistres deces et iad de
# l'assuré, dossiers et événements de ses sinistres iad (§ 4.3) ; contrat, assuré, affiliations de
# l'assuré au contrat ; version de la garantie et ses paramètres (voie du capital, âge de fin) ;
# versions candidates des garanties `liees` du même contrat et du même collège (code, collège ou date
# refusés compris : .terme_arret_deces() lit une version de date refusée) et age_fin_service de la
# version trouvée, `terme`. Un paramètre de nom refusé est lu. `lues` : colonnes lues par le poste dans
# une table. Dossiers d'arrêt de l'assuré non lus : ils ne servent qu'au signal du délai de rechute.
# Ligne hors de la vue : nature ou type masqué, donc inconnu, admise (lecture de Kleene, comme
# .evenements_iad_admis() ; spécification de B6r, § 5, #438) ; citée par le sinistre de l'arrêt, sans
# dossier dans la base seulement (`cachee_sans`).
.lectures_maintien <- function(vue, u, liees, terme, lues) {
  texte <- function(t, c1) as.character(valeurs_vue(vue, t, c1))
  refusee <- function(t, c1) lignes_refus_ligne_vue(vue, t, c1)
  n <- nrow(u)
  nature <- texte("sinistres", "nature_sinistre")
  as_s <- texte("sinistres", "id_assure")
  iad <- which(vue$retenu$sinistres & nature %in% "iad" & cle_renseignee(as_s))
  par_assure <- split(texte("sinistres", "id_sinistre")[iad], as_s[iad])
  sin_iad <- unname(par_assure[u$assure])
  u_iad <- rep(seq_len(n), lengths(sin_iad))
  sin_iad <- as.character(unlist(sin_iad))
  dos_id <- texte("dossiers", "id_dossier")
  dos_sin <- texte("dossiers", "id_sinistre")
  dos_iad <- lapply(sin_iad, function(s) dos_id[!is.na(apparier_cles(dos_sin, s))])
  type_ev <- texte("evenements", "type_evenement")
  type_nd <- refusee("evenements", "type_evenement") | !vue$retenu$evenements
  cle_af <- ifelse(cle_renseignee(u$assure) & cle_renseignee(u$contrat), paste(u$assure, u$contrat, sep = "\r"), NA_character_)
  # versions candidates des garanties liées
  gs <- "garanties_souscrites"
  id_g <- texte(gs, "id_garantie_souscrite")
  ct_g <- texte(gs, "id_contrat")
  col_g <- texte(gs, "college")
  l <- which(vue$retenu[[gs]] & cle_renseignee(id_g) & cle_renseignee(ct_g) &
               (!is.na(apparier_cles(texte(gs, "code_garantie"), liees)) | refusee(gs, "code_garantie")))
  par_contrat <- split(l, ct_g[l])
  col_nd <- refusee(gs, "college")
  cand <- lapply(seq_len(n), function(i) {
    j <- if (is.na(u$contrat[i])) NULL else par_contrat[[u$contrat[i]]]
    id_g[j[col_nd[j] | (col_g[j] == u$college[i]) %in% TRUE]]
  })
  nom <- texte("parametres", "parametre")
  nom_nd <- refusee("parametres", "parametre")
  list(lecture_unites("sinistres", "id_sinistre", u$id_sinistre, lues = lues("sinistres")),
       lecture_unites("sinistres", "id_assure", u$assure, lues = lues("sinistres"),
                      admises = nature %in% c("deces", "iad") | refusee("sinistres", "nature_sinistre") | !vue$retenu$sinistres),
       lecture_unites("evenements", "id_sinistre", u$id_sinistre, lues = lues("evenements"),
                      admises = type_ev %in% TYPES_AUTOMATE_ARRET | type_nd, cachee_sans = "id_dossier"),
       lecture_unites("dossiers", "id_sinistre", sin_iad, unite = u_iad, lues = lues("dossiers")),
       lecture_unites("evenements", "id_dossier", as.character(unlist(dos_iad)), unite = rep(u_iad, lengths(dos_iad)),
                      lues = lues("evenements"), admises = type_ev %in% TYPES_AUTOMATE | type_nd),
       lecture_unites("contrats", "id_contrat", u$contrat, lues = lues("contrats")),
       lecture_unites("assures", "id_assure", u$assure, lues = lues("assures")),
       lecture_unites("affiliations", c("id_assure", "id_contrat"), cle_af, lues = lues("affiliations")),
       lecture_unites(gs, "id_garantie_souscrite", u$version, s2 = FALSE),
       lecture_unites(gs, "id_garantie_souscrite", as.character(unlist(cand)), unite = rep(seq_len(n), lengths(cand)), s2 = FALSE),
       lecture_unites("parametres", "id_garantie_souscrite", u$version, s2 = FALSE,
                      admises = nom %in% .PARAMETRES_MAINTIEN | nom_nd),
       lecture_unites("parametres", "id_garantie_souscrite", terme, s2 = FALSE, admises = nom %in% .PARAMETRE_FIN_SERVICE | nom_nd))
}

# Lignes d'indicateur de taux du poste sous le rattachement provision_mathematique_vie (§ 7.2) : tarif_vie
# (142-3), puis A132_1 à la date d'effet de la version, puis à l'arrêté, une ligne par version valorisée
# de `versions` (data.frame ig : ligne de garanties_souscrites, tarif, d03h, retenu), triée. Mutuelle :
# mention mutuelle_par_interpretation à la suite du détail des lignes A132_1 (QB5c-4 (a), M1382). Lue aussi
# par les engagements en cours du capital dû au second décès (spécification de B6, § 5.6 et § 7.3).
.indicateurs_tarif_maintien <- function(vue, plan, tables, garantie, poste, versions) {
  if (nrow(versions) == 0L) return(.indicateurs_vides())
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  gs <- "garanties_souscrites"
  ig <- versions$ig
  contrat <- vv(gs, "id_contrat")[ig]
  cle <- paste0(contrat, ";id_garantie_souscrite=", vv(gs, "id_garantie_souscrite")[ig])
  tarif_vie <- indicateur_tarif_vie(versions$tarif, versions$retenu, versions$d03h, cle, poste, garantie)
  pc <- vv(gs, "periodicite_cotisation")[ig]
  nature <- ifelse(is.na(pc), NA_character_, ifelse(pc == "unique", "unique", "periodique"))
  effet <- vv(gs, "date_effet")[ig]
  terme <- vv("contrats", "date_terme")[apparier_cles(contrat, vv("contrats", "id_contrat"))]
  organisme <- as.character(vv("extraction", "type_organisme"))[1L]
  a132 <- function(date, approx) {
    x <- indicateur_a132_1(tables$serie_tme, date, nature, effet, terme, plan$tables$serie_tme$decalage_publication_mois,
                           versions$tarif, cle, poste, garantie, organisme, approx)
    if (organisme %in% "mutuelle") x$detail <- paste0(x$detail, ";mutuelle_par_interpretation")
    x
  }
  rbind(tarif_vie, a132(effet, FALSE), a132(vue$bilan$vue$date_arrete, TRUE))
}

# Branche des méthodes maintien_deces_decompose et temporaire_deces_arret : poste du maintien de la
# garantie décès pendant l'arrêt de travail (spécification de B5c, § 4 à § 9 ; #414 ; ADR 0014, point 31,
# annotation du 22 décembre 2026). Garanties de l'arrêt de travail : celles du lien
# maintien_garantie_deces du catalogue (garanties_liees_maintien()). Unités : .population_maintien() ;
# calcul d'une unité : .deces_arret_unite() ; valeur : .valoriser_deces_arret(), probabilités multipliées par
# 1 - probabilite_reconnaissance_iad de P1 pour une IAD en cours. Données : naissance (D03a : age_entree_d03a
# du poste sous `regle`), date d'entrée de l'automate (D08 sous `regle`, incapacité : au plus tard la
# survenance du sinistre initial, survenance_rattachement_d08_vue()), âge de fin (.terme_arret_deces(),
# age_fin_garantie), capital (.capital_maintien_deces()), taux du plan ou du tarif de la version
# (taux_tarif_version(), D03h). Ordre (§ 9.1) : arrêts du bilan, garantie invisible, lignes refusées lues
# par une unité ; arrêts par unité (plus petite clé, premier motif de .ARRETS_MAINTIEN) ; refus de lecture
# différés, D03c (R2, R1), D03h (R2), puis R1 d'age_entree_d03a, d'age_fin_arret et d'entree_hors_domaine,
# puis R3 de D03c ; montant_non_fini. Un assuré, un contrat : un seul capital, l'arrêt de plus grande
# valeur (à égalité, le plus petit sinistre ; § 4.4), les autres hors population.
# Provision, taux et chargement selon `rattachement` (provision_poste(), maintien_sous_anc_143_12()).
# Statut : jugement_expert pour toute unité ; poste sans unité : 0, exact. Toutes les unités sont sans
# dossier de la base (unites_sans_dossier : clé composite). Indicateurs, dans l'ordre du § 9.3 ; un poste
# arrêté ou sans unité émet ANC_143_12, borne_loi_maintien et maintien_deces_presume seuls ; sans
# borne_loi_maintien si le bilan rend ses unités illisibles. Le contrôle
# passage <= maintien relève de l'orchestration.
.engagement_maintien <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  declaration <- plan$postes[[garantie]][[poste]]
  methode <- declaration$methode
  par <- declaration$parametres
  statut_methode <- statut_methode_catalogue(catalogue, garantie, poste, "", methode)
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  provision <- provision_poste(catalogue, garantie, poste, declaration)
  a <- vue$bilan$vue$date_arrete
  an <- as.numeric(a)
  conv <- plan$conventions
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  d <- function(x) structure(as.numeric(x), class = "Date")
  h <- function(motif, table, ligne, colonnes = NULL) hypothese_vue(vue, motif, .REFERENTIEL_RENTE, table, ligne, poste, colonnes)
  taux_plan <- plan$taux[[garantie]][[poste]][[.REFERENTIEL_RENTE]]
  frais <- plan$frais[[garantie]][[poste]][[.REFERENTIEL_RENTE]]
  anc <- maintien_sous_anc_143_12(declaration)
  chargement <- if (anc) frais$taux_chargement_psap else frais$taux_chargement_gestion
  ind_anc <- .indicateurs_vides()
  if (anc) {
    st <- plan$tables$serie_tme
    ind_anc <- indicateur_anc_143_12(tables$serie_tme, a, st$decalage_publication_mois, st$fin_fenetre_143_12, taux_plan, poste,
                                     garantie, as.character(vv("extraction", "type_organisme"))[1L])
    ind_anc$detail <- paste0(ind_anc$detail, ";par_analogie")
  }
  ind_presume <- .indicateurs_maintien_presume(vue, garantie, poste)
  ind_borne <- .indicateurs_vides()
  expose <- integer(0)
  arreter <- function(motif, identifiant) {
    cel <- .cellule(garantie, poste, ligne_cat$famille, provision, NA_real_, NA_integer_, methode, statut_methode, NA_character_,
                    motif)
    attr(cel, "identifiant_arret") <- identifiant
    if (length(expose)) attr(cel, "refus_ligne") <- expose
    ind <- rbind(ind_anc, ind_borne, ind_presume)
    rownames(ind) <- NULL
    list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = ind)
  }
  # arrêts du bilan (§ 9.1, point 1) : retour avant toute lecture des unités si leur population n'est
  # pas lisible (.population_maintien_lisible()) ; exposition : toute ligne candidate (cas (b) de
  # .exposition_refus_ligne()) ; sinon, retour après l'évaluation des lignes lues par unité
  cle_poste <- paste(garantie, poste, sep = "/")
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  motif_bilan <- pa_tout$postes$motif_arret[pa_tout$postes$garantie == garantie & pa_tout$postes$poste == poste]
  arret_bilan <- length(motif_bilan) == 1L && !is.na(motif_bilan)
  if (arret_bilan && !.population_maintien_lisible(vue, plan, catalogue, garantie, poste, pa_tout)) {
    expose <- which(vapply(pa_tout$candidats, function(x) any(x == cle_poste), NA))
    return(arreter(motif_bilan, NA_character_))
  }
  # lois lues : mortalité déclarée ; méthode décomposée : loi de maintien et part de passage de la
  # transition qui porte la part (parts_lues()), loi de maintien de l'état d'arrivée
  loi <- function(usage) list(usage = usage, table = tables[[usage]], hors_axes = plan$tables[[usage]]$hors_axes)
  surmortalite <- plan$tables[[USAGE_MORTALITE_ARRET]]$surmortalite
  lois <- list(mortalite = loi(USAGE_MORTALITE_ARRET))
  liees <- garanties_liees_maintien(catalogue, garantie)
  parts <- parts_lues(catalogue, garantie, methode)
  if (methode %in% METHODES_PART) {
    if (nrow(parts) != 1L) {
      stop("erreur interne de provie : .engagement_maintien() : une transition portant une part attendue (", garantie, ")",
           call. = FALSE)
    }
    porte <- vapply(liees, function(g) any(lois_garantie(catalogue, g)$etat == parts$vers), NA, USE.NAMES = FALSE)
    lg <- lois_garantie(catalogue, liees[porte][1L])
    lois <- c(lois, list(incapacite = loi(parts$usage), passage = loi(parts$usage_part),
                         invalidite = loi(unique(lg$usage[lg$etat == parts$vers]))))
  }
  # unités et données lues sans arrêt : terme de l'arrêt et borne de la loi d'invalidité (rendue aussi par
  # un poste arrêté), des unités déterminées
  u <- .population_maintien(vue, garantie)
  n <- nrow(u)
  arret <- u$arret
  ok <- which(is.na(arret))
  terme <- .terme_arret_deces(vue, u$contrat[ok], u$college[ok], u$survenance[ok], par$age_fin_arret)
  rang <- rep(NA_integer_, n)
  rang[ok] <- seq_along(ok)
  terme <- terme[rang, , drop = FALSE]
  if (methode %in% METHODES_PART) {
    ind_borne <- .indicateurs_borne_maintien(vue, tables, catalogue, liees[porte][1L], parts$vers, poste,
                                             terme$version[!is.na(terme$version)])
    ind_borne$garantie <- rep(garantie, nrow(ind_borne))
  }
  # arrêts du bilan, garantie invisible, lignes refusées lues par une unité (§ 9.1, point 1)
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  lectures <- .lectures_maintien(vue, u, liees, terme$version, lues)
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", n, lectures, u$cle,
                          unique(vapply(lectures, `[[`, "", "table")))
  expose <- ar$lignes
  if (arret_bilan) return(arreter(motif_bilan, NA_character_))
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, poste, "engagement", n, lectures)
  # données de chaque unité (§ 6.2)
  codes <- rep("", n)
  ajouter_code <- function(i, code) if (length(i)) codes[i] <<- joindre_codes(codes[i], rep(code, length(i)))
  i_as <- apparier_cles(u$assure, vv("assures", "id_assure"))
  ic <- apparier_cles(u$contrat, vv("contrats", "id_contrat"))
  ig <- apparier_cles(u$version, vv("garanties_souscrites", "id_garantie_souscrite"))
  fin_contrat <- vv("contrats", "date_fin")[ic]
  arret[is.na(arret) & (is.na(ic) | is.na(vue$parties$contrats[ic]) | is.na(i_as))] <- "parametre_non_determine"
  arret[is.na(arret) & !is.na(terme$arret)] <- "parametre_non_determine"
  afg <- parametre_vue(vue, .PARAMETRE_FIN_GARANTIE, u$version, "engagement")
  arret[is.na(arret) & (is.na(afg$valeur) | afg$ambigu | afg$exclu | afg$refuse)] <- "parametre_non_determine"
  entree <- u$entree
  i_s <- apparier_cles(u$id_sinistre, vv("sinistres", "id_sinistre"))
  d08 <- which(is.na(arret) & u$etat %in% "incapacite" & h("D08", "sinistres", i_s) %in% "regle")
  if (length(d08)) {
    initiale <- survenance_rattachement_d08_vue(vue, "engagement", u$id_sinistre[d08])
    arret[d08[is.na(initiale)]] <- "parametre_non_determine"
    d08 <- d08[!is.na(initiale)]
    entree[d08] <- pmin(entree[d08], initiale[!is.na(initiale)])
    ajouter_code(d08, "D08")
  }
  naissance <- as.numeric(vv("assures", "date_naissance"))[i_as]
  sans <- is.na(arret) & is.na(naissance)
  d03a <- sans & h("D03a", "assures", i_as, "date_naissance") %in% "regle"
  arret[sans & !d03a] <- "parametre_non_determine"
  age_d03a <- .age_entree_d03a(par)
  attente_d03a <- d03a & is.na(age_d03a)
  impute <- which(d03a & !attente_d03a)
  naissance[impute] <- vapply(impute, function(i) as.numeric(naissance_imputee_d03a(entree[i], age_d03a)), 0)
  ajouter_code(impute, "D03a")
  attente_terme <- is.na(arret) & terme$attente %in% TRUE
  # capital (§ 6.1) des unités non arrêtées (survenance et version connues) : D03c, refus différés
  ok <- which(is.na(arret))
  rang <- rep(NA_integer_, n)
  rang[ok] <- seq_along(ok)
  capital <- .capital_maintien_deces(vue, u$version[ok], u$assure[ok], u$survenance[ok], par$structure_familiale, poste)
  capital <- capital[rang, , drop = FALSE]
  k <- is.na(arret) & !is.na(capital$arret)
  arret[k] <- capital$arret[k]
  ajouter_code(which(is.na(arret) & capital$d03c %in% TRUE), "D03c")
  # taux (§ 7.2) : taux du tarif lu sous provision_mathematique_vie seulement (contrôle et valeur)
  tarif <- if (anc) NULL else taux_tarif_version(vue, .REFERENTIEL_RENTE, poste, ig)
  au_tarif <- identical(taux_plan, "taux_tarif")
  taux <- if (au_tarif) tarif$taux else rep(taux_plan, n)
  if (au_tarif) ajouter_code(which(is.na(arret) & tarif$d03h), "D03h")
  # probabilité de décès en arrêt, par unité (§ 5)
  calc <- vector("list", n)
  for (i in which(is.na(arret) & !attente_d03a & !attente_terme)) {
    calc[[i]] <- .deces_arret_unite(list(etat = u$etat[i], date_entree_etat = d(entree[i]), date_naissance = d(naissance[i]),
                                         age_fin_garantie = afg$valeur[i], age_terme = terme$age[i]),
                                    methode, lois, surmortalite, par, conv, a)
    arret[i] <- calc[[i]]$arret
  }
  # arrêts par unité (§ 9.1, point 2) : plus petite clé (tri radix), premier motif
  k <- which(!is.na(arret))
  if (length(k)) {
    k <- k[order(u$cle[k], match(arret[k], .ARRETS_MAINTIEN), method = "radix")][1L]
    return(arreter(arret[k], u$cle[k]))
  }
  # refus de lecture différés (§ 9.1, point 3)
  .refuser_lecture_d03c(capital, poste)
  if (!anc) .refuser_tarif_manquant(u$version[tarif$manquant], poste)
  .refuser_lecture_d03a(garantie, poste, attente_d03a, u$assure, u$cle)
  .refuser_lecture_parametre(garantie, poste, "age_fin_arret", attente_terme, u$cle,
                             "arr\u00eat dont le contrat d\u00e9c\u00e8s ne porte pas le terme")
  attente_entree <- vapply(calc, function(x) isTRUE(x$attente_entree), NA)
  .refuser_lecture_parametre(garantie, poste, "entree_hors_domaine", attente_entree, u$cle,
                             "entr\u00e9e en invalidit\u00e9 hors du domaine de la loi")
  .refuser_debordement_d03c(u$cle, capital$d03c, capital$capital, poste = poste)
  if (any(!is.finite(capital$capital))) return(arreter("montant_non_fini", NA_character_))
  # valeur de chaque unité (§ 5.1, § 6.3)
  rv <- plan$revalorisation$maintien_garantie_deces
  p_iad <- plan$postes[[garantie]][[POSTE_P1]]$parametres$probabilite_reconnaissance_iad
  valeurs <- lapply(seq_len(n), function(i) {
    pas <- calc[[i]]$pas
    if (!is.na(u$dossier_iad[i])) pas$probabilite <- pas$probabilite * (1 - p_iad)
    .valoriser_deces_arret(u$cle[i], pas, capital$capital[i], taux[i], chargement,
                           list(en_cours = rv$contrat_en_cours$taux_futur, resilie = rv$contrat_resilie$taux_futur,
                                date_fin = d(fin_contrat[i]), chemin = "revalorisation$maintien_garantie_deces"), conv, a)
  })
  montant <- vapply(valeurs, function(x) as.double(x$valeur), 0)
  if (any(!is.finite(montant))) return(arreter("montant_non_fini", NA_character_))
  # un seul capital par assuré et par contrat (§ 4.4) : arrêt de plus grande valeur
  groupe <- as.integer(factor(paste(u$assure, u$contrat, sep = "\r")))
  o <- order(groupe, -montant, u$id_sinistre, method = "radix")
  retenue <- rep(FALSE, n)
  retenue[o[!duplicated(groupe[o])]] <- TRUE
  j <- which(retenue)
  nu <- length(j)
  somme <- somme_montants(montant[j])
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  dossiers <- data.frame(id_dossier = u$cle[j], id_sinistre = u$id_sinistre[j], garantie = rep(garantie, nu),
                         referentiel = rep(.REFERENTIEL_RENTE, nu), poste = rep(poste, nu), etat = u$etat[j],
                         date_entree_etat = d(u$entree[j]), montant = montant[j], methode = rep(methode, nu),
                         statut_resultat = rep("jugement_expert", nu), hypotheses_defaut = joindre_codes(codes[j], s2[j]),
                         stringsAsFactors = FALSE)[COLONNES_DOSSIERS]
  ech <- do.call(rbind, lapply(valeurs[j], `[[`, "echeancier"))
  echeanciers <- .echeancier_vide()
  if (!is.null(ech) && nrow(ech)) {
    ne <- nrow(ech)
    echeanciers <- data.frame(cle = ech$cle, garantie = rep(garantie, ne), referentiel = rep(.REFERENTIEL_RENTE, ne),
                              poste = rep(poste, ne), date = ech$date, etat = ech$etat, type_flux = ech$type_flux, flux = ech$flux,
                              probabilite = ech$probabilite, actualisation = ech$actualisation,
                              valeur_actuelle = ech$valeur_actuelle, stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
  }
  # indicateurs (§ 9.3)
  ind <- list(ind_anc)
  if (!anc && nu) {
    vers <- j[!duplicated(u$version[j])]
    vers <- vers[order(u$version[vers], method = "radix")]
    ind[[2L]] <- .indicateurs_tarif_maintien(vue, plan, tables, garantie, poste,
                                             data.frame(ig = ig[vers], tarif = tarif$taux[vers], d03h = tarif$d03h[vers],
                                                        retenu = taux[vers]))
  }
  ind <- c(ind, list(ind_borne, ind_presume))
  if (nu) {
    ligne <- function(k, regle, valeur_regle, valeur_retenue, depassement, detail) {
      .lignes_indicateurs_engagement(length(k), regle, poste, garantie, valeur_regle, valeur_retenue, depassement, detail)
    }
    unite <- function(k) paste0("id_dossier=", u$cle[k])
    nombre <- function(champ) vapply(calc, function(x) x[[champ]], 0L)
    # contrats valorisés qui portent des garanties dont les prestations ouvertes en maintien ne sont pas provisionnées
    vers <- j[!duplicated(u$version[j])]
    vers <- vers[order(u$version[vers], method = "radix")]
    ct_g <- vv("garanties_souscrites", "id_contrat")
    code_g <- vv("garanties_souscrites", "code_garantie")
    portees <- vapply(vers, function(i) {
      c1 <- code_g[!is.na(apparier_cles(ct_g, u$contrat[i]))]
      paste(.GARANTIES_NON_MAINTENUES[!is.na(apparier_cles(.GARANTIES_NON_MAINTENUES, c1))], collapse = ",")
    }, "")
    seul <- vers[nzchar(portees)]
    avant <- j[afg$valeur[j] < terme$age[j]]
    plan_t <- j[terme$origine[j] %in% "plan"]
    multiples <- j[tabulate(groupe)[groupe[j]] > 1L]
    ecartes <- lapply(multiples, function(i) which(!retenue & groupe == groupe[i]))
    en_cours <- j[!is.na(u$dossier_iad[j])]
    # une ligne par couple (unité, rechute) : un sinistre a plusieurs unités sous plusieurs contrats
    par_sinistre <- split(u$cle[j], u$id_sinistre[j])
    rechutes <- function(attribut) {
      x <- attr(u, attribut)
      cles <- unname(par_sinistre[x$id_sinistre])
      x <- cbind(x[rep(seq_len(nrow(x)), lengths(cles)), , drop = FALSE], cle = as.character(unlist(cles)), stringsAsFactors = FALSE)
      x[order(x$cle, x$id_evenement, method = "radix"), , drop = FALSE]
    }
    hd <- rechutes("rechutes_hors_delai")
    dnd <- rechutes("rechutes_delai_non_determine")
    ehd <- j[nombre("hors_domaine")[j] > 0L]
    plafond <- j[nombre("plafonnes")[j] > 0L]
    proche <- as.numeric(ech$date) <= as.numeric(ajouter_mois(an, .MOIS_RECOUVREMENT))
    ind_ha <- lapply(j, function(i) do.call(rbind, lapply(calc[[i]]$lois_lues, function(l) {
      indicateur_hors_axes(l$table, l$points, l$valeurs, l$usage, "id_dossier", u$cle[i], poste, garantie)
    })))
    # montants écrits dans `detail`, comparé exactement : arrondis au centime (indépendants de la plateforme)
    ind <- c(ind, list(
      ligne(seul, .REGLE_CAPITAL_SEUL, NA_real_, NA_real_, NA,
            paste0("id_contrat=", u$contrat[seul], ";id_garantie_souscrite=", u$version[seul], ";garanties=", portees[nzchar(portees)])),
      ligne(avant, .REGLE_FIN_AVANT_TERME, terme$age[avant], afg$valeur[avant], TRUE, unite(avant)),
      ligne(plan_t, .REGLE_TERME_DECLARE, NA_real_, terme$age[plan_t], NA, unite(plan_t)),
      ligne(multiples, .REGLE_ARRETS_MULTIPLES, NA_real_, montant[multiples], NA,
            paste0(unite(multiples), ";id_assure=", u$assure[multiples], ";id_contrat=", u$contrat[multiples], ";ecartes=",
                   vapply(ecartes, function(x) paste(u$cle[x], collapse = ","), ""), ";somme_ecartee=",
                   vapply(ecartes, function(x) sprintf("%.2f", sum(montant[x])), ""))),
      ligne(en_cours, REGLE_IAD_EN_COURS, NA_real_, p_iad, NA, paste0(unite(en_cours), ";dossier_iad=", u$dossier_iad[en_cours])),
      ligne(hd$cle, "rechute_hors_delai", hd$delai_rechute_jours, hd$ecart_jours, TRUE,
            paste0("id_dossier=", hd$cle, ";id_sinistre=", hd$id_sinistre, ";id_evenement=", hd$id_evenement)),
      ligne(dnd$cle, .REGLE_RECHUTE_DELAI_ND, NA_real_, dnd$ecart_jours, NA,
            paste0("id_dossier=", dnd$cle, ";id_sinistre=", dnd$id_sinistre, ";id_evenement=", dnd$id_evenement, ";cause=", dnd$cause)),
      ligne(ehd, .REGLE_ENTREE_HORS_DOMAINE, NA_real_, nombre("hors_domaine")[ehd], NA, paste0(unite(ehd), ";hypothese=mortalite_seule")),
      ligne(plafond, .REGLE_PLAFOND_DECES, NA_real_, nombre("plafonnes")[plafond], TRUE, unite(plafond)),
      ligne(1L, .REGLE_RECOUVREMENT, NA_real_, somme_montants(ech$valeur_actuelle[proche])$montant, NA,
            paste0("mois=", .MOIS_RECOUVREMENT)),
      ligne(1L, .REGLE_LIMITES_MAINTIEN, NA_real_, NA_real_, NA, .LIMITES_MAINTIEN)), ind_ha)
  }
  indicateurs <- do.call(rbind, ind)
  rownames(indicateurs) <- NULL
  cel <- .cellule(garantie, poste, ligne_cat$famille, provision, somme$montant, nu, methode, statut_methode,
                  statut_le_plus_faible(dossiers$statut_resultat), NA_character_)
  if (length(expose)) attr(cel, "refus_ligne") <- expose
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs,
       unites_sans_dossier = data.frame(cle = u$cle[j], id_sinistre = u$id_sinistre[j], id_garantie_souscrite = u$version[j],
                                        stringsAsFactors = FALSE))
}

# Âge déclaré à l'entrée dans l'état d'un assuré sans date de naissance sous D03a `regle`
# (paramètre age_entree_d03a ; spécification de B5b, § 3.1 et § 3.2, QB5b-6 (a), QB5b-7 (a),
# erratum 0.1.3 ; #356) : lecture dans `par`, paramètres canoniques du poste ; rend l'entier
# déclaré, ou NA s'il est absent (aucun refus ici : l'unité qui en a besoin est mise en attente par
# l'appelant, refus de lecture R1 par .refuser_lecture_d03a()). Commune au poste des indemnités
# journalières en cours et à celui des rentes d'invalidité en service (.rentes_calcul()).
.age_entree_d03a <- function(par) {
  if (is.null(par$age_entree_d03a)) NA_integer_ else par$age_entree_d03a
}

# Refus de lecture R1 de D03a (spécification de B5b, § 3.2, erratum 0.1.3 ; spécification de B2,
# § 6.2 ; #356) : `attente` (logique), unités dont l'assuré porte une naissance manquante sous
# D03a `regle` sans age_entree_d03a déclaré ; `assures`, `dossiers`, identifiants de l'assuré et du
# dossier de chaque unité. Sans unité en attente, rien ; sinon refus plan_incomplet qui nomme le
# chemin du plan postes$<garantie>$<poste>$parametres$age_entree_d03a et l'assuré du plus petit
# dossier en attente (ordre des octets). L'appelant ne l'appelle qu'une fois les arrêts du poste
# écartés, après ses autres refus de lecture (D03c, R2 puis R1, .refuser_lecture_d03c() ; rentes :
# D03b, D03h, puis R1 de D03b). Commune au poste des indemnités journalières en cours et à celui
# des rentes d'invalidité en service (.rentes_calcul()).
.refuser_lecture_d03a <- function(garantie, poste, attente, assures, dossiers) {
  if (!any(attente)) return(invisible(NULL))
  chemin <- paste("postes", garantie, poste, "parametres", "age_entree_d03a", sep = "$")
  j <- which(attente)[order(dossiers[attente], method = "radix")[1L]]
  refuser(paste0("plan : entr\u00e9e exig\u00e9e absente : ", chemin, " (naissance manquante de l'assur\u00e9 ", assures[j],
                 " sous l'hypoth\u00e8se D03a regle, dossier ", dossiers[j], ")"), "plan_incomplet", module = "engagement",
          table = "assures", colonne = "date_naissance", identifiants = assures[j], attendu = chemin)
}

# Hypothèse de prestations après la fin d'un contrat individuel pour une unité (#368 ;
# spécification de B5b, § 4.1 et § 4.2, QB5b-8 (a) ; décision M1261 du mainteneur : date_fin est le
# dernier jour couvert). Seule lecture de conventions$contrat_individuel_termine (`conv`,
# conventions canoniques du plan). `nature` : nature_contrat du contrat de l'unité ; `date_fin` :
# sa date de fin visible à l'arrêté (numérique, NA si inconnue ou invisible) ; `fin` : fin
# exclusive de la dernière tranche de l'unité sans l'hypothèse (numérique, NA si l'unité n'a pas de
# tranche, Inf si sa dernière tranche n'a pas de fin finie : rente sans fin, .rentes_calcul()).
# Unité concernée : contrat individuel, date_fin renseignée, date_fin + 1 < fin (vrai pour fin =
# Inf). Rend list(concernee, hypothese, fin) : `hypothese` NA si l'unité n'est pas concernée ou si
# l'entrée est absente (l'appelant met l'unité en attente, refus
# .refuser_lecture_contrat_individuel()) ; `fin` : fin retenue, min(fin, date_fin + 1) sous
# fin_contrat (date_fin + 1 pour fin = Inf ; tranche vide possible : fin au plus le premier jour non
# payé, l'appelant ne transmet alors aucune tranche au noyau), `fin` sinon (Inf rendu tel quel sous
# maintien, que l'appelant relit comme une fin non finie).
# Commune au poste des indemnités journalières en cours et à ceux des rentes d'invalidité en service
# et des arrérages échus (.rentes_calcul(), un seul appel pour les deux postes, échéancier commun).
.contrat_individuel_termine <- function(conv, nature, date_fin, fin) {
  concernee <- nature %in% "individuel" && !is.na(date_fin) && !is.na(fin) && date_fin + 1 < fin
  if (!concernee) return(list(concernee = FALSE, hypothese = NA_character_, fin = fin))
  h <- conv$contrat_individuel_termine
  if (is.null(h)) return(list(concernee = TRUE, hypothese = NA_character_, fin = fin))
  if (!(is.character(h) && length(h) == 1L && h %in% HYPOTHESES_CONTRAT_INDIVIDUEL_TERMINE)) {
    stop("erreur interne de provie : conventions$contrat_individuel_termine hors de la liste ferm\u00e9e", call. = FALSE)
  }
  list(concernee = TRUE, hypothese = h, fin = if (h == "fin_contrat") min(fin, date_fin + 1) else fin)
}

# Refus de lecture R1 de conventions$contrat_individuel_termine (#368 ; spécification de B5b,
# § 4.2 ; spécification de B2, § 6.2) : `attente` (logique), unités concernées sans l'entrée ;
# `contrats`, `dossiers`, `dates_fin` : contrat, dossier et date de fin du contrat de chaque unité.
# Sans unité en attente, rien ; sinon refus plan_incomplet qui nomme le chemin
# conventions$contrat_individuel_termine et le contrat du plus petit dossier en attente (ordre des
# octets). L'appelant ne l'appelle qu'une fois les arrêts du poste écartés, après les autres refus de
# lecture (R2, puis R1 de D03c et de D03a). Commune aux postes qui lisent l'entrée.
.refuser_lecture_contrat_individuel <- function(attente, contrats, dossiers, dates_fin) {
  if (!any(attente)) return(invisible(NULL))
  chemin <- "conventions$contrat_individuel_termine"
  j <- which(attente)[order(dossiers[attente], method = "radix")[1L]]
  refuser(paste0("plan : entr\u00e9e exig\u00e9e absente : ", chemin, " (contrat individuel ", contrats[j], " termin\u00e9 le ",
                 format(structure(as.numeric(dates_fin[j]), class = "Date")), ", dossier ", dossiers[j], ")"), "plan_incomplet",
          module = "engagement", table = "contrats", colonne = "date_fin", identifiants = contrats[j], attendu = chemin)
}

# Lignes d'indicateur contrat_individuel_termine (#368 ; spécification de B5b, § 4.1) : une par
# unité concernée (`dossiers`, `contrats`, `dates_fin`, `hypotheses`, vecteurs alignés, dans l'ordre
# des unités), sous les deux valeurs de l'entrée ; valeur_regle, valeur_retenue et depassement NA.
# Commune aux postes qui lisent l'entrée.
.indicateurs_contrat_individuel <- function(poste, garantie, dossiers, contrats, dates_fin, hypotheses) {
  .lignes_indicateurs_engagement(length(dossiers), "contrat_individuel_termine", poste, garantie, NA_real_, NA_real_, NA,
                                 paste0("id_dossier=", dossiers, ";id_contrat=", contrats, ";date_fin=",
                                        format(structure(as.numeric(dates_fin), class = "Date")), ";hypothese=", hypotheses))
}

# Plus grande valeur non manquante, NA si toutes manquent (jours).
.max_na <- function(...) {
  x <- c(...)
  if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
}

# `n` lignes d'indicateur de la famille (colonnes de .indicateurs_vides() ; arguments recyclés).
.lignes_indicateurs_engagement <- function(n, regle, poste, garantie, valeur_regle, valeur_retenue, depassement, detail) {
  if (n == 0L) return(.indicateurs_vides())
  data.frame(regle = rep_len(regle, n), poste = rep_len(poste, n), garantie = rep_len(garantie, n),
             valeur_regle = rep_len(as.double(valeur_regle), n), valeur_retenue = rep_len(as.double(valeur_retenue), n),
             depassement = rep_len(as.logical(depassement), n), detail = detail, stringsAsFactors = FALSE)
}

# Membre de la famille désigné comme l'assuré du sinistre lui-même (spécification de B6r, § 1 ; #436) : ce lien
# (famille.id_assure_membre) est écarté par `donnees` (.assure_autre_que()) et signalé ici.
.REGLE_MEMBRE_ASSURE <- "membre_assure_lui_meme"

# Lignes d'indicateur .REGLE_MEMBRE_ASSURE d'un poste calculé, une par unité et membre au lien fautif
# (membre_est_assure()), triées par unité puis membre (octets) : `ids`, `sinistres`, `membres`, vecteurs
# alignés, unité restituée par le poste, son sinistre et un bénéficiaire de rente ou le conjoint retenu (NA :
# aucun). Seule écriture ; rendues après les autres lignes du poste.
.indicateurs_membre_assure <- function(vue, poste, garantie, ids, sinistres, membres) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  lien <- vv("famille", "id_assure_membre")[apparier_cles(membres, vv("famille", "id_membre"))]
  assure <- vv("sinistres", "id_assure")[apparier_cles(sinistres, vv("sinistres", "id_sinistre"))]
  k <- which(membre_est_assure(lien, assure))
  k <- k[order(ids[k], membres[k], method = "radix")]
  k <- k[!duplicated(data.frame(ids[k], membres[k]))]
  .lignes_indicateurs_engagement(length(k), .REGLE_MEMBRE_ASSURE, poste, garantie, NA_real_, NA_real_, TRUE,
                                 paste0("id_dossier=", ids[k], ";id_membre=", membres[k], recycle0 = TRUE))
}

# --- Capital dû au second décès : adaptateur de calcul (spécification de B6, § 4 et § 5 ; #430) ---

# Capital payé au décès du conjoint survivant tant qu'un enfant est à charge (ADR 0014, point 31,
# annotation du 24 décembre 2026) : la probabilité que le conjoint meure pendant chaque mois est calculée
# ici, vue de la dernière information (.pas_second_deces()), puis des flux datés capital_unique et frais
# sont remis à valeur_actuelle_probable() (.valoriser_second_deces()), par une même fonction pour les deux
# parts d'une valeur coupée à l'arrêté : après lui, engagement en cours, actualisé ; jusqu'à lui, second
# décès survenu et non connu, revalorisé. vap_rente() n'est pas appelé. Aucun nom de garantie : celle dont
# le capital est repris est un argument. Point d'entrée : .second_deces_calcul(), sans population,
# arrêts du poste, refus levés, indicateurs ni cellules : .engagement_conjoint().

# Motifs d'arrêt d'un dossier, par priorité (spécification de B6, § 7.1).
.ARRETS_SECOND_DECES <- c("parametre_non_determine", "famille_non_determinee", "affiliation_non_determinee",
                          "assiette_non_determinee", .ARRETS_VAP_RENTE)

.interne_second_deces <- function(...) {
  stop("erreur interne de provie : capital au second d\u00e9c\u00e8s : ", ..., call. = FALSE)
}

# Capital des unités `etats` (id_sinistre, instruit lus : lignes d'etats_a_date(), ou unités de
# .second_deces_calcul(), avec ou sans dossier) au second décès, avant revalorisation, pour un versement
# (spécification de B6, § 4 ; M1416) : taux_capital de la version de l'unité `version` (identifiants) x capital,
# majorations comprises, de la version de la garantie `garantie_capital` de même contrat et de même collège
# en vigueur à la date du premier décès `survenance` (Date), par .reconstituer_capital(), seule
# implémentation (`parametres`, `conventions`, `poste` : ceux de ses hypothèses ;
# `famille_supposee` : son argument). Rend son data.frame, `capital` multiplié par le taux ; arret
# parametre_non_determine si cette version manque, est multiple, de verdict inconnu ou de couverture exclue pour
# engagement, ou si le taux est absent, ambigu, exclu ou refusé.
.capital_second_deces <- function(vue, etats, version, survenance, garantie_capital, parametres, conventions, poste,
                                  famille_supposee = FALSE) {
  liee <- .version_capital(vue, version, survenance, garantie_capital)
  # version NA : aucune voie, donc parametre_non_determine (.voie_capital())
  res <- .reconstituer_capital(vue, etats, parametres, conventions, poste, version = liee, survenance = survenance,
                               famille_supposee = famille_supposee)
  taux <- parametre_vue(vue, "taux_capital", version, "engagement")
  res$arret[is.na(taux$valeur) | taux$ambigu | taux$exclu | taux$refuse] <- "parametre_non_determine"
  res$capital <- res$capital * taux$valeur
  res$capital[!is.na(res$arret)] <- NA_real_
  res
}

# Version de la garantie `garantie_capital` dont le capital est repris au second décès, pour chaque version
# `version` (identifiants) et date de premier décès `survenance` (Date) : même contrat, même collège, en
# vigueur à cette date, unique et de couverture non exclue pour engagement ; NA sinon (spécification de B6,
# § 4). Lue par .capital_second_deces() et par les lignes lues par unité (.lectures_second_deces()).
.version_capital <- function(vue, version, survenance, garantie_capital) {
  n <- length(version)
  gs <- "garanties_souscrites"
  i <- apparier_cles(version, valeurs_vue(vue, gs, "id_garantie_souscrite"))
  v <- garantie_en_vigueur_cles(vue, garantie_capital, valeurs_vue(vue, gs, "id_contrat")[i], valeurs_vue(vue, gs, "college")[i],
                                survenance, versions = TRUE)
  versions <- attr(v, "versions")
  une <- which(v %in% TRUE & lengths(versions) == 1L)
  liee <- rep(NA_character_, n)
  liee[une] <- as.character(unlist(versions[une]))
  liee[!is.na(apparier_cles(liee, garanties_couverture_exclue(vue, "engagement")))] <- NA_character_
  liee
}

# Derniers jours à charge des enfants d'un sinistre (spécification de B6, § 5.1) : `famille`, data.frame
# des lignes rattachées au sinistre (lien, situation, date_naissance, date_deces (Date, NA au-delà de
# l'arrêté), deces_inconnu, exclue, d03a : hypothèse D03a `regle` appliquée) ; `survenance` (Date) ;
# `limites` : function(situation) rend .limites_charge() pour la version du dossier ; `loi_age` :
# loi_age_enfant (NULL : non déclarée). Rend list(enfants : data.frame (enfant, fin : dernier jour à
# charge en jours, Inf sous la prolongation pour handicap, poids), arret, d03a, substituee,
# sans_vivant : aucun enfant vivant au premier décès). Fin : veille
# de .date_limite_age(), et au plus la veille du décès. Naissance d'un enfant à naître non enregistrée, ou
# postérieure à l'arrêté : lendemain de l'arrêté (`substituee`, règle de #299). Naissance manquante sous
# D03a `regle` : une ligne par âge de loi_age_enfant, censurée au plus jeune enfant connu du sinistre
# (vivant à la survenance), poids de la loi ; sans hypothèse, famille_non_determinee, comme sans
# enfant, sous une ligne exclue ou un décès de date inconnue. Limite au-delà d'AGE_MAXIMUM
# (.limite_age_excessive()) : parametre_non_determine. Enfant décédé au plus tard à la survenance :
# ni limite ni naissance lues. `decalage` (jours ; NULL : aucun) : dossier transposé à la date survenance + decalage
# (coût d'un tardif ; spécification de B6b, § 7.2, #446) : naissance, imputée comprise, décalée d'autant, ramenée au
# lendemain de l'arrêté au-delà ; naissance substituée non décalée ; décès de l'enfant postérieur à la survenance non lu.
.enfants_charge <- function(famille, survenance, limites, loi_age, conventions, arrete, decalage = NULL) {
  a <- as.numeric(arrete)
  s <- as.numeric(survenance)
  transpose <- !is.null(decalage)
  if (!transpose) decalage <- 0
  jour <- function(x) structure(as.numeric(x), class = "Date")
  arreter <- function(motif) list(enfants = NULL, arret = motif, d03a = FALSE, substituee = FALSE, sans_vivant = FALSE)
  e <- famille[famille$lien %in% "enfant", , drop = FALSE]
  if (any(famille$exclue) || nrow(e) == 0L || any(e$deces_inconnu)) return(arreter("famille_non_determinee"))
  deces <- as.numeric(e$date_deces)
  connus <- e$date_naissance[!is.na(e$date_naissance) & (is.na(deces) | deces >= s)]
  if (transpose) deces[(deces > s) %in% TRUE] <- NA_real_
  d03a <- FALSE
  substituee <- FALSE
  arrets <- character(0)
  lignes <- vector("list", nrow(e))
  for (k in seq_len(nrow(e))) {
    if ((deces[k] <= s) %in% TRUE) {
      lignes[[k]] <- data.frame(enfant = k, fin = deces[k] - 1 + decalage, poids = 1)
      next
    }
    lim <- limites(e$situation[k])
    if (lim$arret || .limite_age_excessive(lim$limite, conventions)) { arrets <- c(arrets, "parametre_non_determine"); next }
    fin <- Inf
    poids <- 1
    if (lim$etat != "handicap") {
      nai <- as.numeric(e$date_naissance[k])
      if ((is.na(nai) && e$situation[k] %in% "a_naitre") || (nai > a) %in% TRUE) {
        nai <- a + 1
        substituee <- TRUE
      } else {
        if (is.na(nai)) {
          if (!e$d03a[k]) { arrets <- c(arrets, "famille_non_determinee"); next }
          if (is.null(loi_age)) .interne_second_deces("D03a sans loi_age_enfant (plan valid\u00e9)")
          la <- .ages_enfant_d03a(loi_age, .borne_age_enfant(connus, survenance))
          nai <- naissance_imputee_d03a(survenance, la$age)
          poids <- la$poids
          d03a <- TRUE
        }
        if (transpose) {
          nai <- nai + decalage
          substituee <- substituee || any(nai > a)
          nai <- pmin(nai, a + 1)
        }
      }
      fin <- .date_limite_age(jour(nai), lim$limite, conventions) - 1
    }
    if (!is.na(deces[k])) fin <- pmin(fin, deces[k] - 1)
    lignes[[k]] <- data.frame(enfant = k, fin = fin, poids = poids)
  }
  if (length(arrets)) return(arreter(.ARRETS_SECOND_DECES[min(match(arrets, .ARRETS_SECOND_DECES))]))
  list(enfants = do.call(rbind, lignes), arret = NA_character_, d03a = d03a, substituee = substituee, sans_vivant = all((deces <= s) %in% TRUE))
}

# Nombre d'enfants à charge jusqu'à chaque date `dates` (jours) comprise (spécification de B6, § 5.2) :
# `enfants` de .enfants_charge() ; `versement` (versement_double_effet) : `par_enfant`, somme des
# probabilités P(date <= fin) ; `global`, leur plus grande valeur. P vaut 0 ou 1, ou la somme des poids des
# âges imputés (D03a) dont la fin atteint la date. loi_age_enfant est la loi du plus jeune enfant : sous
# `global`, la plus grande valeur est exacte sous la loi déclarée si les enfants ont la même limite d'âge,
# un majorant sinon ; sous `par_enfant`, la somme est exacte sous la loi pour une seule naissance
# manquante, un majorant (prudent) au-delà. `carre` vrai : espérance du carré du nombre de versements (spécification de
# B6b, § 7.5 ; #446) : `global`, un versement au plus, la même valeur, exacte sous la loi ; `par_enfant`, (somme P)^2 +
# somme P(1 - P), exacte si les âges imputés sont indépendants.
.nombre_enfants_charge <- function(enfants, dates, versement, carre = FALSE) {
  p <- vapply(split(enfants[c("fin", "poids")], enfants$enfant), function(e) {
    vapply(dates, function(t) sum(e$poids[e$fin >= t]), 0)
  }, numeric(length(dates)))
  p <- matrix(p, nrow = length(dates))
  switch(versement,
    par_enfant = if (carre) rowSums(p)^2 + rowSums(p * (1 - p)) else rowSums(p),
    global = if (length(dates)) apply(p, 1L, max) else numeric(0),
    .interne_second_deces("versement ", versement, " sans branche de calcul"))
}

# Mortalité du conjoint né le `naissance` (jours) après `depart` (jours) et jusqu'à `fin` (jours, Inf :
# sans autre terme que la table ; fin > depart) (spécification de B6, § 5.1 et § 5.3) : probabilités
# annuelles de `table` (table_provie) aux âges atteints (.lire_loi_rente(), sous `hors_axes`), corrigées
# q' = min(1, `coefficient` x q), ou 1 si q vaut 1 : le dernier âge ferme la table quel que soit le
# coefficient, nul compris ; sur la grille des veilles des dates d'atteinte des âges. Lue jusqu'au
# premier âge où q' vaut 1, qui borne aussi la fin (dernier jour de cet âge). Rend list(arret :
# hors_domaine, hors_axes, horizon_non_borne (table qui n'atteint jamais 1, sans aucune fin ou lue au-delà d'AGE_MAXIMUM), NA ;
# grille, q, fin, lecture : points et valeurs lus, avant correction).
.mortalite_second_deces <- function(table, naissance, depart, fin, coefficient, hors_axes, conventions) {
  d <- function(x) structure(x, class = "Date")
  generation <- decomposer_date(naissance)$annee
  x0 <- calculer_age(d(naissance), d(depart + 1), conventions$age)
  x1 <- if (is.finite(fin)) calculer_age(d(naissance), d(fin), conventions$age) else max(x0, as.integer(max(table$axes$age)))
  lire <- function(ages) .lire_loi_rente(table, ages, generation, hors_axes)
  corriger <- function(l) {
    q <- as.vector(l$valeurs)
    ifelse(q == 1, 1, pmin(1, coefficient * q))
  }
  ages <- seq.int(x0, x1)
  ages <- ages[seq_len(.anciennetes_lues(corriger(lire(ages))))]
  lecture <- lire(ages)
  arret <- .motif_lecture(lecture$valeurs)
  if (!is.na(arret)) return(list(arret = arret))
  if (max(ages) + 1L > AGE_MAXIMUM) return(list(arret = "horizon_non_borne"))
  q <- corriger(lecture)
  grille <- as.numeric(date_atteinte_age(d(naissance), c(ages, max(ages) + 1L), conventions$age)) - 1
  if (q[length(q)] == 1) fin <- min(fin, grille[length(grille)])
  if (!is.finite(fin)) return(list(arret = "horizon_non_borne"))
  list(arret = NA_character_, grille = grille, q = q, fin = fin, lecture = lecture)
}

# Pas de ]`origine` ; `fin`] (jours ; zéro pas si fin <= origine) (spécification de B6, § 5.3) : bornes à
# l'origine, aux dates ajouter_mois(origine, j), aux `coupes` (derniers jours à charge) et à la fin ; le
# nombre d'enfants, constant sur chaque pas, se lit donc à sa fin. `probabilite` : L(debut) - L(fin),
# survie du conjoint vue de `depart` (survie_conditionnelle(), `mortalite` de .mortalite_second_deces()) ;
# `date` : date_capital_pas() selon `regle` (paiement_capital). Rend data.frame(debut, fin, date
# (jours), probabilite).
.pas_second_deces <- function(origine, fin, depart, mortalite, coupes, regle, conventions) {
  if (fin <= origine) return(data.frame(debut = numeric(0), fin = numeric(0), date = numeric(0), probabilite = numeric(0)))
  j <- decomposer_date(c(origine, fin))
  m <- 12L * diff(j$annee) + diff(j$mois) + 1L
  b <- as.numeric(ajouter_mois(rep(origine, m), seq_len(m)))
  b <- sort(unique(c(origine, b[b < fin], coupes[coupes > origine & coupes < fin], fin)))
  n <- length(b)
  s <- survie_conditionnelle(mortalite$grille, depart, b, mortalite$q, conventions)
  # pmax() : un arrondi de force_constante ne rend pas une probabilité négative
  data.frame(debut = b[-n], fin = b[-1L], date = date_capital_pas(b[-n], b[-1L], regle), probabilite = pmax(0, s[-n] - s[-1L]))
}

# Dernier jour (jours, Inf : sans terme) où le second décès ouvre le capital, hors de la fin de la table
# (spécification de B6, § 5.1) : le plus petit du dernier jour à charge du dernier des `enfants`
# (.enfants_charge()), de ajouter_mois(survenance, duree), ce jour compris, et de la veille de l'atteinte
# d'age_limite par le conjoint né le `naissance` (Date, lue si age_limite n'est pas NA) ; `duree` (mois) et
# `age_limite` (années), NA : sans limite. Seule écriture, lue par .second_deces_unite() et
# .fins_second_deces().
.fin_second_deces <- function(enfants, survenance, duree, naissance, age_limite, conventions) {
  min(max(enfants$fin), if (!is.na(duree)) as.numeric(ajouter_mois(as.numeric(survenance), as.integer(duree))),
      if (!is.na(age_limite)) .date_limite_age(naissance, age_limite, conventions) - 1)
}

# Second décès d'une unité (spécification de B6, § 5.1 et § 5.3) : `unite`, list(survenance, depart
# (dernière information, au plus l'arrêté), naissance du conjoint (Date), enfants (.enfants_charge()),
# duree (mois) et age_limite (années) de la garantie, NA : sans limite) ; `table`, `hors_axes`,
# `coefficient` : mortalité déclarée du conjoint ; `regle` : paiement_capital. Dernier jour f où le
# décès ouvre le capital : le plus petit du dernier jour à charge du dernier enfant, de
# ajouter_mois(survenance, duree), ce jour compris, de la veille de l'atteinte d'age_limite et de la fin
# de la table. Rend list(arret, fin : f (Date), terme_non_borne : aucune fin autre que celle de la
# table, avant et apres : pas de ]depart ; min(arrêté, f)] et de ]arrêté ; f], .pas_second_deces(), lecture
# (NULL si f <= depart : aucune loi lue), lecture_avant : ses âges au plus celui de min(arrêté, f), seuls lus
# par la part antérieure (NULL si elle est vide)).
.second_deces_unite <- function(unite, table, hors_axes, coefficient, regle, conventions, arrete) {
  a <- as.numeric(arrete)
  depart <- as.numeric(unite$depart)
  naissance <- as.numeric(unite$naissance)
  if (anyNA(c(depart, naissance, unite$survenance)) || depart > a) {
    .interne_second_deces("derni\u00e8re information, naissance ou survenance inconnue, ou post\u00e9rieure \u00e0 l'arr\u00eat\u00e9")
  }
  fin <- .fin_second_deces(unite$enfants, unite$survenance, unite$duree, unite$naissance, unite$age_limite, conventions)
  non_borne <- !is.finite(fin)
  mortalite <- NULL
  if (fin > depart) {
    mortalite <- .mortalite_second_deces(table, naissance, depart, fin, coefficient, hors_axes, conventions)
    if (!is.na(mortalite$arret)) return(list(arret = mortalite$arret, terme_non_borne = non_borne))
    fin <- mortalite$fin
  }
  pas <- function(origine, f) .pas_second_deces(origine, f, depart, mortalite, unite$enfants$fin, regle, conventions)
  list(arret = NA_character_, fin = structure(fin, class = "Date"), terme_non_borne = non_borne, avant = pas(depart, min(a, fin)),
       apres = pas(a, fin), lecture = mortalite$lecture,
       lecture_avant = if (depart < min(a, fin)) {
         .debut_lecture(mortalite$lecture, calculer_age(unite$naissance, structure(min(a, fin), class = "Date"), conventions$age))
       })
}

# Lecture `lecture` de .mortalite_second_deces() réduite aux âges au plus `age` : points, et valeurs avec
# l'attribut hors_axes de probabilite() (indicateur_hors_axes()).
.debut_lecture <- function(lecture, age) {
  garde <- which(lecture$points$age <= age)
  dehors <- attr(lecture$valeurs, "hors_axes")
  valeurs <- as.vector(lecture$valeurs)[garde]
  attr(valeurs, "hors_axes") <- dehors[dehors %in% garde]
  list(points = lapply(lecture$points, `[`, garde), valeurs = valeurs)
}

# Facteurs de la revalorisation contractuelle `taux` du capital, à chaque 1er janvier de ]`survenance` ; `dates`]
# (Date) (spécification de B6, § 4). Seule écriture, lue par .valoriser_second_deces() et
# .capitaux_second_deces().
.revalorisation_contrat <- function(survenance, dates, taux, conventions, arrete) {
  annees <- decomposer_date(as.numeric(c(survenance, arrete)))$annee
  annees <- seq.int(annees[1L], annees[2L])
  facteur_revalorisation(rep(survenance, length(dates)), dates, stats::setNames(rep(as.double(taux), length(annees)), annees),
                         "palier_1er_janvier", conventions, arrete, as.double(taux), "taux_revalorisation")
}

# Valeur d'une part de clé `cle` (spécification de B6, § 4 et § 5.4), commune aux deux : `pas` de
# .pas_second_deces() ; `capital` d'un versement ; `nombre` d'enfants à charge par pas ; revalorisation
# contractuelle `taux_contrat` à chaque 1er janvier de ]`survenance` ; date du décès] ; revalorisation
# légale `legale`, list(taux_par_annee, prorata), de la date du décès à l'arrêté, ou NULL (décès
# postérieur) ; `actualisation` : argument de valeur_actuelle_probable() ; `chargement` (réel). Deux lignes
# d'échéancier par pas, de même date et de même probabilité, état `conjoint_decede` : capital_unique et
# frais. Rend list(valeur, echeancier) ; aucun pas : 0 et échéancier de zéro ligne ; flux non fini
# (débordement) : Inf et NULL. `carre` (NULL : non demandé ; spécification de B6b, § 7.5 ; #446) : espérance du carré du
# nombre de versements par pas ; ajoute moment2, second moment de la valeur, frais compris : somme sur les pas de
# probabilite x (versement actualisé ou revalorisé, frais compris)^2 x carre, un seul décès au plus.
.valoriser_second_deces <- function(cle, pas, capital, nombre, survenance, taux_contrat, legale, actualisation, chargement,
                                    conventions, arrete, carre = NULL) {
  n <- nrow(pas)
  dates <- structure(as.numeric(pas$date), class = "Date")
  versement <- capital * .revalorisation_contrat(survenance, dates, taux_contrat, conventions, arrete)
  flux <- versement * nombre
  if (!is.null(legale)) {
    revalorisation <- facteur_revalorisation(dates, rep(arrete, n), legale$taux_par_annee, legale$prorata, conventions, arrete, NULL,
                                             .CHEMIN_TAUX_CAPITAL)
    flux <- flux * revalorisation
    versement <- versement * revalorisation
  }
  if (any(!is.finite(c(flux, flux * chargement)))) return(c(list(valeur = Inf, echeancier = NULL), if (!is.null(carre)) list(moment2 = Inf)))
  ech <- data.frame(cle = rep(cle, 2L * n), date = rep(dates, 2L), etat = rep("conjoint_decede", 2L * n),
                    type_flux = rep(c("capital_unique", "frais"), each = n), flux = c(flux, flux * chargement),
                    probabilite = rep(pas$probabilite, 2L), stringsAsFactors = FALSE)
  v <- valeur_actuelle_probable(ech, actualisation, conventions)
  res <- list(valeur = if (n == 0L) 0 else v$valeurs$valeur_actuelle, echeancier = v$echeancier)
  if (!is.null(carre)) {
    res$moment2 <- sum(pas$probabilite * (versement * (1 + chargement) * v$echeancier$actualisation[seq_len(n)])^2 * carre)
  }
  res
}

# Lignes de famille de la vue, dans leur ordre, à la forme de .enfants_charge() : décès postérieur à l'arrêté
# non connu ; `d03a` : hypothèse D03a `regle` appliquée à la naissance (poste `poste` ou `tous`).
.famille_second_deces <- function(vue, poste) {
  fv <- function(c1) valeurs_vue(vue, "famille", c1)
  d03a <- hypothese_vue(vue, "D03a", .REFERENTIEL_RENTE, "famille", seq_along(fv("id_membre")), poste, "date_naissance") %in% "regle"
  deces <- as.numeric(fv("date_deces"))
  deces[(deces > as.numeric(vue$bilan$vue$date_arrete)) %in% TRUE] <- NA_real_
  data.frame(lien = fv("lien"), situation = fv("situation"), date_naissance = fv("date_naissance"),
             date_deces = structure(deces, class = "Date"), deces_inconnu = dates_inconnues_vue(vue, "famille", "date_deces"),
             exclue = vue$exclu$engagement$famille, d03a = d03a, stringsAsFactors = FALSE)
}

# Naissance (jours) du conjoint retenu, ligne `f` de `famille` (.famille_second_deces()) : enregistrée, ou
# imputée par `ecart` ans sous D03a `regle` (`d03a` vrai) ; NA si elle est inconnue ou postérieure à
# `survenance`. Rend list(naissance, d03a).
.naissance_second_deces <- function(vue, famille, f, survenance, ecart) {
  naissance <- as.numeric(famille$date_naissance)[f]
  d03a <- is.na(naissance) && famille$d03a[f]
  if (d03a) {
    if (is.null(ecart)) .interne_second_deces("D03a sans ecart_age_conjoint (plan valid\u00e9)")
    i_as <- apparier_cles(valeurs_vue(vue, "famille", "id_assure")[f], valeurs_vue(vue, "assures", "id_assure"))
    naissance <- naissance_imputee_conjoint(valeurs_vue(vue, "assures", "date_naissance")[i_as], ecart, survenance)
  }
  list(naissance = if ((naissance <= as.numeric(survenance)) %in% TRUE) as.numeric(naissance) else NA_real_, d03a = d03a)
}

# Unités de .second_deces_calcul() des dossiers `etats` (lignes d'etats_a_date()) : version et survenance lues du
# dossier et de son sinistre, famille réelle.
.unites_dossiers_conjoint <- function(vue, etats) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  data.frame(id_dossier = etats$id_dossier, id_sinistre = etats$id_sinistre, instruit = etats$instruit,
             version = as.character(vv("dossiers", "id_garantie_souscrite"))[apparier_cles(etats$id_dossier, vv("dossiers", "id_dossier"))],
             survenance = structure(as.numeric(vv("sinistres", "date_survenance"))[apparier_cles(etats$id_sinistre, vv("sinistres", "id_sinistre"))],
                                    class = "Date"),
             famille_inconnue = rep(FALSE, nrow(etats)), enfant_suppose = rep(FALSE, nrow(etats)),
             sans_conjoint = rep(FALSE, nrow(etats)), stringsAsFactors = FALSE)
}

# Enfant d'un dossier que l'on suppose ouvert (spécification de B6b, § 3.3), à la forme de .famille_second_deces() : sans
# naissance, d'âge selon loi_age_enfant, de situation situation_enfant de `famille_ouverture` (NULL : aucune unité n'en lit).
.enfant_fictif <- function(famille_ouverture) {
  jour <- structure(NA_real_, class = "Date")
  data.frame(lien = "enfant", situation = as.character(c(famille_ouverture$situation_enfant, NA))[1L], date_naissance = jour, date_deces = jour,
             deces_inconnu = FALSE, exclue = FALSE, d03a = TRUE, stringsAsFactors = FALSE)
}

# Naissance (jours) du conjoint d'un dossier que l'on suppose ouvert (§ 3.3) : celle de l'assuré du sinistre `id_sinistre`,
# plus `ecart` ans ; NA si elle est inconnue, ou postérieure à `survenance`.
.naissance_conjoint_suppose <- function(vue, id_sinistre, survenance, ecart) {
  if (is.null(ecart)) .interne_second_deces("famille inconnue sans ecart_age_conjoint (plan valid\u00e9)")
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  assure <- vv("sinistres", "id_assure")[apparier_cles(id_sinistre, vv("sinistres", "id_sinistre"))]
  naissance_imputee_conjoint(vv("assures", "date_naissance")[apparier_cles(assure, vv("assures", "id_assure"))], ecart, survenance)
}

# Capital des unités `unites` (.capital_second_deces()) ; `supposees` (logique) : famille d'un dossier que l'on suppose
# ouvert, majoration du conjoint entière et nombre moyen d'enfants de `famille_ouverture` (spécification de B6b, § 3.3
# et § 3.4), famille en base non lue ; les autres selon la famille en base et `instruit` (.reconstituer_capital()).
.capital_unites_conjoint <- function(vue, unites, supposees, garantie_capital, parametres, famille_ouverture, conventions, poste) {
  unites$instruit[supposees] <- FALSE
  p_ouvert <- parametres
  p_ouvert$structure_familiale <- list(taux_conjoint = 1, nombre_enfants = famille_ouverture$nombre_enfants)
  capital_de <- function(k, p, supposee) {
    .capital_second_deces(vue, unites[k, , drop = FALSE], unites$version[k], unites$survenance[k], garantie_capital, p, conventions, poste,
                          famille_supposee = supposee)
  }
  k <- which(!supposees)
  j <- which(supposees)
  rbind(capital_de(k, parametres, FALSE), if (length(j)) capital_de(j, p_ouvert, TRUE))[order(c(k, j)), , drop = FALSE]
}

# Valeurs des unités `unites` et `suivi` (lignes alignées de suivi_conjoint_a_date()), avec ou sans dossier
# (spécification de B6, § 4 et § 5, #430 ; spécification de B6b, § 2 et § 3, #445) ; l'appelant ne passe
# aucune unité dont le second décès est connu (dossiers : groupe en_cours de partage_dossiers_conjoint()).
# `unites`, data.frame : id_dossier (identifiant du dossier, .unites_dossiers_conjoint(), ou clé d'une unité sans
# dossier, jamais appariée à un dossier) ; id_sinistre ; version (garantie souscrite) ; survenance (Date) ;
# instruit : majorations du capital selon la famille réelle ; sinon, selon ses présences, à défaut
# structure_familiale de `parametres` (#447) ;
# famille_inconnue : valeur d'un dossier que l'on suppose ouvert (§ 3.3), vue de la survenance, sans lire la
# famille ni les causes de `suivi` : conjoint fictif né à la naissance de l'assuré plus ecart_age_conjoint, enfant
# d'âge selon loi_age_enfant, sans censure, `famille_ouverture` : list(nombre_enfants (m), situation_enfant,
# sexe_conjoint), NULL sans une telle unité ; capital : majoration du conjoint entière et m majorations d'enfant ;
# m versements sous `par_enfant` ; naissance de l'assuré, ou sexe lu, inconnu : famille_non_determinee. Le poids
# d'une unité (probabilité d'ouverture, reconnaissance) n'est pas appliqué ici.
# `transposition` (NULL : aucune ; coût d'un décès tardif, spécification de B6b, § 7.2 et § 7.5, #446) : list(date (une
# Date t, au plus l'arrêté), taux_evolution_capitaux (e)) : chaque unité est valorisée comme si le premier décès, et la
# dernière information, étaient à t. Capital reconstitué à la survenance S, x (1 + e)^durée(S, t) ; naissances du conjoint et
# des enfants décalées de t - S jours, après imputation D03a (.enfants_charge(), `decalage`) ; duree_garantie_mois et
# revalorisation contractuelle comptées de t ; version, paramètres et tarif du dossier. Le second décès de `suivi` n'est pas
# lu : l'appelant a écarté les décès simultanés et ceux dont la date ne se compare pas à S. `dossiers` porte en plus
# moment2, second moment de la somme des deux parts, et hors_axes, un point lu hors des axes de la table par l'une d'elles.
# `garantie_capital` : code de la garantie dont le capital est repris ; `loi` : list(usage, table (table_provie), hors_axes, surmortalite :
# list(conjoint_survivant)), ou une loi par sexe du conjoint, list(F, M) ; `parametres` : paramètres et hypothèses du poste `poste`,
# lus pour les deux parts (paiement_capital, structure_familiale, age_limite_enfant_majoration,
# liens_conjoint_majoration, ecart_age_conjoint, loi_age_enfant) ; `taux` : réel ou "taux_tarif", part
# postérieure à l'arrêté ; `chargements` : list(apres, avant) ; `legale` : list(taux_par_annee, prorata).
# Rend list(dossiers, echeanciers : list(apres, avant), listes par dossier (NULL : dossier non valorisé),
# lois_lues : par dossier, list(apres, avant), chacun list(usage, table, hors_axes, points, valeurs), avant
# réduit aux âges lus par la part antérieure ; une part sans pas : NULL). `dossiers`,
# data.frame :
#   id_dossier ; arret : premier motif de .ARRETS_SECOND_DECES, ou NA ;
#   valeur_apres, valeur_avant : NA si le dossier est arrêté, en refus de lecture différé (taux du tarif
#     manquant : valeur_apres seule) ou de capital non fini ; unite_avant :
#     la dernière information précède min(arrêté, f) (§ 7.2) ;
#   cause_nulle : dossier à 0 sans calcul, simultane, ou cause non_vise ou decede_avant du suivi ; NA ;
#   capital (d'un versement), fin (f, Date), terme_non_borne ;
#   statut_apres : exact si le coefficient vaut 1, sans hypothèse par défaut, dossier non instruit (#447), naissance
#     substituée, famille inconnue ni point lu hors des axes, et si le dossier n'est pas à 0 pour un décès
#     simultané non reconnu (M1415) ; jugement_expert sinon (§ 5.4). La part antérieure est toujours jugement_expert ;
#   codes : hypothèses par défaut des deux parts (D03a, D03b, D03c) ; codes_apres : les mêmes et D03h, si
#     le taux du tarif est lu ;
#   structure, substituee ; sans_enfant : aucun enfant vivant au premier décès ; tarif, d03h, d03h_manquant (taux_tarif_version()) ;
#   refus, refus_ligne, refus_valeur, refus_college : refus différés de D03c (.refuser_lecture_d03c()) ;
#   refus_d03b : declaration_manquante ou plan_incomplet, sexe du conjoint lu (table par sexe) et inconnu.
# Refus différés et taux du tarif manquant sont rendus, jamais levés ici ; seule exception,
# facteur_revalorisation() refuse une année absente de `legale` (plan_incomplet).
.second_deces_calcul <- function(vue, unites, suivi, garantie_capital, loi, parametres, taux, chargements, legale, conventions,
                                 poste, famille_ouverture = NULL, transposition = NULL) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  jour <- function(x) structure(as.numeric(x), class = "Date")
  transpose <- !is.null(transposition)
  a <- vue$bilan$vue$date_arrete
  n <- nrow(unites)
  if (!identical(unites$id_dossier, suivi$id_dossier)) .interne_second_deces("`unites` et `suivi` non align\u00e9s")
  gs <- "garanties_souscrites"
  version <- unites$version
  ig <- apparier_cles(version, vv(gs, "id_garantie_souscrite"))
  survenance <- unites$survenance
  inconnue <- unites$famille_inconnue
  if (any(inconnue) && is.null(famille_ouverture)) .interne_second_deces("famille inconnue sans famille_ouverture (plan valid\u00e9)")
  depart <- suivi$date_derniere_information
  depart[inconnue] <- survenance[inconnue]
  # date d'où partent la garantie, la revalorisation contractuelle et, transposée, l'information
  origine <- survenance
  decalage <- NULL
  if (transpose) {
    if (any(inconnue)) .interne_second_deces("transposition d'une unit\u00e9 de famille inconnue")
    origine[] <- depart[] <- transposition$date
    decalage <- as.numeric(origine) - as.numeric(survenance)
  }
  versement <- vv(gs, "versement_double_effet")[ig]
  prolongation <- vv(gs, "prolongation_handicap")[ig]
  tarif <- taux_tarif_version(vue, .REFERENTIEL_RENTE, poste, ig)
  au_tarif <- identical(taux, "taux_tarif")
  taux_d <- if (au_tarif) tarif$taux else rep(as.double(taux), n)
  nulle <- as.character(ifelse(suivi$simultane, "simultane",
                               ifelse(suivi$cause_conjoint %in% c("non_vise", "decede_avant"), suivi$cause_conjoint, NA)))
  nulle[inconnue] <- NA
  # motifs par dossier : le premier de .ARRETS_SECOND_DECES l'emporte
  arret <- rep(NA_character_, n)
  arreter <- function(k, motif) {
    arret[k] <<- .ARRETS_SECOND_DECES[min(match(c(arret[k], motif), .ARRETS_SECOND_DECES), na.rm = TRUE)]
  }
  calcules <- which(is.na(nulle))
  # paramètres de la version : facultatifs, NA s'ils sont absents
  lire <- function(nom, exige) {
    p <- parametre_vue(vue, nom, version, "engagement")
    for (k in calcules[(p$ambigu | p$exclu | p$refuse | (exige & is.na(p$valeur)))[calcules]]) arreter(k, "parametre_non_determine")
    p$valeur
  }
  duree <- lire("duree_garantie_mois", FALSE)
  age_limite <- lire("age_limite_conjoint", FALSE)
  taux_contrat <- lire("taux_revalorisation", TRUE)
  for (k in calcules[.limite_age_excessive(age_limite[calcules], conventions)]) arreter(k, "parametre_non_determine")
  for (k in calcules[is.na(ig[calcules]) | is.na(survenance[calcules]) | is.na(depart[calcules]) | is.na(versement[calcules]) |
                       (suivi$cause_conjoint %in% "non_determine" & !inconnue)[calcules]]) arreter(k, "parametre_non_determine")
  for (k in calcules[(suivi$cause_conjoint %in% c("absent", "plusieurs") & !inconnue)[calcules]]) arreter(k, "famille_non_determinee")
  # capital (§ 4) ; famille inconnue : dossier supposé ouvert, donc conjoint certain et nombre moyen d'enfants d'un tel dossier
  capital <- .capital_unites_conjoint(vue, unites[calcules, , drop = FALSE], inconnue[calcules], garantie_capital, parametres, famille_ouverture,
                                      conventions, poste)[match(seq_len(n), calcules), , drop = FALSE]
  for (k in calcules[!is.na(capital$arret[calcules])]) arreter(k, capital$arret[k])
  if (transpose) {
    capital$capital <- capital$capital * (1 + transposition$taux_evolution_capitaux)^duree_annees(survenance, origine, conventions)
  }
  # famille
  fv <- function(c1) vv("famille", c1)
  famille <- .famille_second_deces(vue, poste)
  rang_f <- apparier_cles(fv("id_sinistre"), unites$id_sinistre[calcules])
  enfant_fictif <- .enfant_fictif(famille_ouverture)
  i_as <- apparier_cles(vv("sinistres", "id_assure")[apparier_cles(unites$id_sinistre, vv("sinistres", "id_sinistre"))], vv("assures", "id_assure"))
  i_conjoint <- apparier_cles(suivi$id_membre, fv("id_membre"))
  par_sexe <- is.null(loi$usage)
  kappa <- rep(NA_real_, n)
  codes <- rep("", n)
  ajouter <- function(k, code) codes[k] <<- joindre_codes(codes[k], code)
  for (k in calcules[capital$d03c[calcules] %in% TRUE]) ajouter(k, "D03c")
  for (k in calcules[capital$d03a[calcules] %in% TRUE]) ajouter(k, "D03a")
  valeur_apres <- valeur_avant <- as.double(ifelse(is.na(nulle), NA, 0))
  moment2 <- valeur_apres
  unite_avant <- terme_non_borne <- substituee <- sans_enfant <- hors_axes_lu <- hors_axes_avant <- rep(FALSE, n)
  fin <- rep(NA_real_, n)
  refus_d03b <- rep(NA_character_, n)
  echeanciers <- list(apres = vector("list", n), avant = vector("list", n))
  lois_lues <- vector("list", n)
  for (r in seq_along(calcules)) {
    k <- calcules[r]
    if (is.na(ig[k]) || is.na(survenance[k])) next
    # enfants (§ 5.1) ; premier dossier d'un sinistre dans `rang_f`, partagé par ses autres dossiers
    r_s <- apparier_cles(unites$id_sinistre[k], unites$id_sinistre[calcules])
    enf <- .enfants_charge(if (inconnue[k]) enfant_fictif else famille[which(rang_f == r_s), , drop = FALSE], survenance[k],
                           function(situation) .limites_charge(vue, version[k], situation, prolongation[k], TRUE),
                           parametres$loi_age_enfant, conventions, a, decalage[k])
    if (!is.na(enf$arret)) arreter(k, enf$arret)
    if (enf$d03a && !inconnue[k]) ajouter(k, "D03a")
    substituee[k] <- enf$substituee
    sans_enfant[k] <- enf$sans_vivant
    # conjoint retenu : naissance (D03a : écart d'âge), sexe si la table est par sexe (D03b) ; ou conjoint fictif
    f <- i_conjoint[k]
    if (is.na(f) && !inconnue[k]) next
    nc <- if (!inconnue[k]) {
      .naissance_second_deces(vue, famille, f, survenance[k], parametres$ecart_age_conjoint)
    } else {
      list(naissance = .naissance_conjoint_suppose(vue, unites$id_sinistre[k], survenance[k], parametres$ecart_age_conjoint), d03a = FALSE)
    }
    naissance <- if (transpose) nc$naissance + decalage[k] else nc$naissance
    if (nc$d03a) ajouter(k, "D03a")
    if (is.na(naissance)) arreter(k, "famille_non_determinee")
    sexe <- NA_character_
    if (par_sexe && inconnue[k]) {
      sexe <- .sexe_conjoint_fictif(famille_ouverture$sexe_conjoint, vv("assures", "sexe")[i_as[k]])
      if (is.na(sexe)) arreter(k, "famille_non_determinee")
    } else if (par_sexe) {
      sexe <- fv("sexe")[f]
      if (is.na(sexe)) {
        h <- hypothese_vue(vue, "D03b", .REFERENTIEL_RENTE, "famille", f, poste, "sexe")
        if (!is.na(h)) sexe <- .sexe_d03b(h, "conjoint", vv("assures", "sexe")[apparier_cles(fv("id_assure")[f], vv("assures", "id_assure"))])
        if (is.na(sexe)) refus_d03b[k] <- if (is.na(h)) "declaration_manquante" else "plan_incomplet" else ajouter(k, "D03b")
      }
    }
    if (!is.na(arret[k]) || !is.na(refus_d03b[k])) next
    l <- if (par_sexe) loi[[sexe]] else loi
    kappa[k] <- l$surmortalite$conjoint_survivant
    u <- .second_deces_unite(list(survenance = origine[k], depart = depart[k], naissance = jour(naissance), enfants = enf$enfants,
                                  duree = duree[k], age_limite = age_limite[k]),
                             l$table, l$hors_axes, kappa[k], parametres$paiement_capital, conventions, a)
    terme_non_borne[k] <- u$terme_non_borne
    if (!is.na(u$arret)) { arreter(k, u$arret); next }
    fin[k] <- as.numeric(u$fin)
    unite_avant[k] <- as.numeric(depart[k]) < min(as.numeric(a), fin[k])
    if (!is.null(u$lecture)) {
      lue <- function(x) if (!is.null(x)) list(usage = l$usage, table = l$table, hors_axes = l$hors_axes, points = x$points, valeurs = x$valeurs)
      # part postérieure sans pas (garantie finie au plus tard à l'arrêté) : aucune loi lue par elle
      lecture_apres <- if (nrow(u$apres)) u$lecture
      lois_lues[[k]] <- list(apres = lue(lecture_apres), avant = lue(u$lecture_avant))
      hors_axes_lu[k] <- length(attr(lecture_apres$valeurs, "hors_axes")) > 0L
      hors_axes_avant[k] <- length(attr(u$lecture_avant$valeurs, "hors_axes")) > 0L
    }
    if (!is.finite(capital$capital[k])) next
    # enfant fictif, sous `par_enfant` : autant de versements que le nombre moyen d'enfants (§ 3.3)
    versements <- if (inconnue[k] && versement[k] == "par_enfant") famille_ouverture$nombre_enfants else 1
    valoriser <- function(pas, legale, actualisation, chargement) {
      .valoriser_second_deces(unites$id_dossier[k], pas, capital$capital[k],
                              .nombre_enfants_charge(enf$enfants, pas$fin, versement[k]) * versements,
                              origine[k], taux_contrat[k], legale, actualisation, chargement, conventions, a,
                              if (transpose) .nombre_enfants_charge(enf$enfants, pas$fin, versement[k], TRUE))
    }
    avant <- valoriser(u$avant, legale, list(type = "aucune"), chargements$avant)
    valeur_avant[k] <- avant$valeur
    echeanciers$avant[[k]] <- avant$echeancier
    # taux du tarif manquant sans hypothèse : part postérieure non valorisée (refus de lecture différé)
    if (is.na(taux_d[k])) next
    apres <- valoriser(u$apres, NULL, list(type = "taux", taux = taux_d[k], origine = a), chargements$apres)
    valeur_apres[k] <- apres$valeur
    echeanciers$apres[[k]] <- apres$echeancier
    if (transpose) moment2[k] <- avant$moment2 + apres$moment2
  }
  codes_apres <- if (n && au_tarif) joindre_codes(codes, ifelse(tarif$d03h & is.na(nulle), "D03h", "")) else codes
  structure_f <- capital$structure %in% TRUE
  # dossier à 0 sans calcul : coefficient déclaré, le plus éloigné de 1 des deux tables par sexe
  k_plan <- if (par_sexe) c(loi$F$surmortalite$conjoint_survivant, loi$M$surmortalite$conjoint_survivant) else loi$surmortalite$conjoint_survivant
  kappa[is.na(kappa)] <- k_plan[which.max(abs(k_plan - 1))]
  exact <- kappa == 1 & codes_apres == "" & !structure_f & !inconnue & !substituee & !hors_axes_lu & !(nulle %in% "simultane")
  dossiers <- data.frame(id_dossier = unites$id_dossier, arret = arret, valeur_apres = valeur_apres, valeur_avant = valeur_avant,
                         unite_avant = unite_avant, cause_nulle = nulle, capital = capital$capital, fin = jour(fin),
                         terme_non_borne = terme_non_borne, statut_apres = as.character(ifelse(exact, "exact", "jugement_expert")),
                         codes = codes, codes_apres = codes_apres, structure = structure_f, substituee = substituee,
                         sans_enfant = sans_enfant,
                         tarif = tarif$taux, d03h = tarif$d03h, d03h_manquant = tarif$manquant,
                         capital[c("refus", "refus_ligne", "refus_valeur", "refus_college")], refus_d03b = refus_d03b,
                         row.names = NULL, stringsAsFactors = FALSE)
  if (transpose) dossiers <- data.frame(dossiers, moment2 = moment2, hors_axes = hors_axes_lu | hors_axes_avant)
  list(dossiers = dossiers, echeanciers = echeanciers, lois_lues = lois_lues)
}

# Branche des méthodes temporaire_deces_conjoint et deces_conjoint_non_connus (METHODES_DECES_CONJOINT de
# `garanties` ; spécification de B6, § 3, § 5 à § 7 ; #430) : engagements en cours et seconds décès non
# connus, deux parts d'un seul calcul (.second_deces_calcul()) sous les paramètres, le taux et les
# hypothèses du premier poste. Aucun nom de garantie. Population : partage_dossiers_conjoint() de
# `donnees`, seule écriture ; unités du premier poste, dossiers du groupe en_cours, à 0 compris, et
# dossiers clos sans second décès connu ni capital fixé dont une hypothèse de la vue décide de la clôture
# (à 0, règle de P1) ; du second, celles dont la dernière information précède la plus proche de l'arrêté et
# de la fin de la garantie (§ 7.2). Ordre (§ 7.1) : arrêts du bilan, garantie invisible, lignes refusées
# lues par une unité, avant tout calcul ; arrêt par unité, plus petit dossier (octets) et premier motif de
# .ARRETS_SECOND_DECES, dossier d'état non déterminé compris ; refus de lecture différés, D03c (R2, R1),
# D03b, D03h (premier poste seul) ; R3 de D03c ; montant_non_fini. Statut : premier poste, statut_apres du
# calcul, jugement_expert sous une hypothèse de la vue (S2) ou D07c `regle` ; second, jugement_expert.
# Indicateurs dans l'ordre du § 7.3 (.indicateurs_second_deces()). Rend list(cellules, dossiers,
# echeanciers, indicateurs) aux formes de l'ADR 0010, point 6.

# Tables qui décident de la population et du suivi du conjoint (suivi_conjoint_a_date()) : refusées par le
# bilan, elles ne sont pas lues, le poste est rendu arrêté avant toute lecture des unités.
.TABLES_POPULATION_CONJOINT <- c("dossiers", "garanties_souscrites", "sinistres", "evenements", "famille", "rentes")
# De même pour les dossiers à ouvrir, dont la population lit aussi la couverture de l'assuré et le capital réglé.
.TABLES_POPULATION_OUVERTURE <- c(.TABLES_POPULATION_CONJOINT, "contrats", "affiliations", "prestations")
# Codes de `regle` des indicateurs du poste (spécification de B6, § 7.3) ; .REGLE_REMARIAGE_IGNORE compte
# les dossiers calculés, échus compris ; .REGLE_SANS_ENFANT (aucun enfant vivant au premier décès) : ligne
# ajoutée à la liste visée (#430), parallèle à .REGLE_SANS_CONJOINT.
.REGLE_MORTALITE_CORRIGEE <- "mortalite_corrigee"
.REGLE_CONTRAT_RESILIE <- "contrat_resilie"
.REGLE_TERME_NON_BORNE <- "terme_non_borne"
.REGLE_REMARIAGE_IGNORE <- "remariage_ignore"
.REGLE_DECES_SIMULTANE <- "deces_simultane_non_reconnu"
.REGLE_SANS_CONJOINT <- "sans_conjoint_survivant"
.REGLE_SANS_ENFANT <- "sans_enfant_a_charge"
.REGLE_ENFANT_NON_RATTACHE <- "enfant_non_rattache"
.REGLE_DOSSIERS_POTENTIELS <- "dossiers_potentiels"
.REGLE_SECOND_DECES_AILLEURS <- "second_deces_connu_ailleurs"
.REGLE_SECOND_DECES_SUPPOSEE <- "date_second_deces_supposee"
.REGLE_SECOND_DECES_HORS_GARANTIE <- "second_deces_hors_garantie"
.REGLE_SECOND_DECES_CLOS <- "second_deces_dossier_clos"
# Motifs de clôture d'un droit réglé, déposé ou refusé, sans ligne .REGLE_SECOND_DECES_CLOS (§ 3.5).
.MOTIFS_CLOS_REGLES <- c("regle", "depot_cdc", "refus")
# Cause ajoutée aux trois causes visées de dossiers_potentiels (§ 7.3 ; #430) : verdict de D14 inconnu.
.CAUSE_NON_OUVERT_INDETERMINE <- "dossier_non_ouvert_indetermine"
.REGLE_LIMITES_SECOND_DECES <- "double_effet_limites"
.LIMITES_SECOND_DECES <- paste0("maintien;victimes_non_declarees;deces_enfant_ignore;",
                                "clause_simultane_absente;clause_resiliation_absente;iad_conjoint;deces_simultanes")

# Lignes lues pour chaque unité (dossier) du poste (lecture_unites() ; arrêt par unité et détection S2 ;
# spécification de B6, § 6.1, § 7.1) : `u`, data.frame (id_dossier, id_sinistre, version, assure, contrat,
# college, membre : conjoint retenu, liee : version dont le capital est repris, nulle : dossier à 0 sans
# calcul, clos ; fixe : capital fixé, dont ni la reconstitution ni les paramètres ne sont lus ; propre : second
# décès du dossier lui-même, qui dispense de lire les autres sources ; naissance_lue : naissance du conjoint
# lue ; lecteur : peut lire un second décès d'un autre sinistre, .lectures_porteur()) ; `garantie_capital` ; `noms` :
# paramètres lus de la version du dossier ; `sexe_lu` : mortalité
# déclarée par sexe ; `lues` : colonnes lues par le poste dans une table. Unité sans dossier (#445 ; `dossier` NA, `ouvrir`
# vrai) : mêmes lignes, sans dossier propre, et celles de .lectures_ouverture(). Dossier, sinistre et ses
# événements sans dossier, ou de dossier refusé (.evenements_conjoint_nd()) ; dossiers du sinistre de la
# garantie ou de code refusé et leurs événements, jamais ceux d'un dossier d'une autre garantie ; rentes du
# conjoint et leurs événements ; sinistres du conjoint assuré ; famille du sinistre (capital fixé sans second
# décès propre : ses seules lignes de lien de conjoint ou de lien refusé, qui datent le décès) ; contrat ; versions
# candidates du capital repris (même contrat, même collège ; code ou collège refusés compris) ; capital
# reconstitué : affiliations de l'assuré au contrat ; assuré, si la naissance du conjoint manque, ou son
# sexe quand il est lu ; prestations du dossier. Un paramètre de nom refusé est lu. Dossier clos (`clos`) :
# seules les lignes qui décident de la clôture, le dossier, son sinistre et ses événements ; une ligne
# refusée de famille ou de contrat ne le concerne plus, comme pour P1. Dossier non clos d'un assuré qui a un
# sinistre iad dans la vue (`iad`) : aussi les lignes de la règle du porteur (.lectures_porteur()), et celles des unités
# sans dossier `o` (.unites_sans_dossier()) du même assuré, qu'elle lit aussi ; `base` (.unites_conjoint(), NULL sans
# `iad`) : tous les dossiers de la garantie. Ligne hors de la vue : nature, type ou lien masqué, donc inconnu, admise
# (spécification de B6r, § 5, #438) ; événement cité par le sinistre : sans dossier dans la base seulement (`cachee_sans`).
.lectures_second_deces <- function(vue, u, garantie, garantie_capital, noms, sexe_lu, lues, o, base = NULL) {
  texte <- function(t, c1) as.character(valeurs_vue(vue, t, c1))
  refusee <- function(t, c1) lignes_refus_ligne_vue(vue, t, c1)
  n <- nrow(u)
  gs <- "garanties_souscrites"
  id_g <- texte(gs, "id_garantie_souscrite")
  code_g <- texte(gs, "code_garantie")
  code_nd <- refusee(gs, "code_garantie")
  # lignes de `cles` d'une table liées à une unité : list(unite, valeur)
  liees <- function(cles, valeur, unites) {
    l <- lapply(unites, function(x) valeur[!is.na(apparier_cles(cles, x))])
    list(unite = rep(seq_len(n), lengths(l)), valeur = as.character(unlist(l)))
  }
  i_gd <- apparier_cles(texte("dossiers", "id_garantie_souscrite"), id_g)
  meme <- (code_g[i_gd] == garantie) %in% TRUE | code_nd[i_gd] %in% TRUE
  dos <- liees(ifelse(meme, texte("dossiers", "id_sinistre"), NA), texte("dossiers", "id_dossier"), u$id_sinistre)
  rente <- liees(texte("rentes", "id_membre"), texte("rentes", "id_rente"), u$membre)
  i_m <- apparier_cles(u$membre, texte("famille", "id_membre"))
  # l'assuré lui-même, enregistré comme son conjoint, ne désigne personne (#436)
  as_m <- texte("famille", "id_assure_membre")[i_m]
  as_m[membre_est_assure(as_m, u$assure)] <- NA
  ct_g <- texte(gs, "id_contrat")
  col_g <- texte(gs, "college")
  col_nd <- refusee(gs, "college")
  l <- which(vue$retenu[[gs]] & cle_renseignee(id_g) & ((code_g == garantie_capital) %in% TRUE | code_nd))
  cand <- lapply(seq_len(n), function(i) {
    j <- l[!is.na(apparier_cles(ct_g[l], u$contrat[i]))]
    id_g[j[col_nd[j] | (col_g[j] == u$college[i]) %in% TRUE]]
  })
  ouvert <- !u$clos
  ailleurs <- ouvert & !u$propre
  calcule <- !u$nulle
  reconstitue <- calcule & .voie_capital(vue, u$liee)$voie %in% "reconstitution"
  cle_af <- ifelse(cle_renseignee(u$assure) & cle_renseignee(u$contrat), paste(u$assure, u$contrat, sep = "\r"), NA_character_)
  lit_assure <- calcule & u$naissance_lue & !is.na(i_m) & (is.na(valeurs_vue(vue, "famille", "date_naissance")[i_m]) |
                                                             (sexe_lu & is.na(valeurs_vue(vue, "famille", "sexe")[i_m])))
  nom <- texte("parametres", "parametre")
  nom_nd <- refusee("parametres", "parametre")
  type_nd <- refusee("evenements", "type_evenement") | !vue$retenu$evenements
  type <- texte("evenements", "type_evenement")
  suivi_lu <- .evenements_suivi_lus(vue)
  # dossiers du sinistre : le dossier lui-même seul pour un dossier clos, ou de second décès propre
  lit_dos <- ailleurs[dos$unite] | (dos$valeur == u$dossier[dos$unite]) %in% TRUE
  # unités sans dossier : la sienne ; pour un dossier que lit la règle du porteur, celles de son assuré
  p_o <- lapply(seq_len(n), function(i) {
    if (u$ouvrir[i]) which(o$id_dossier == u$id_dossier[i]) else if (u$iad[i]) which(!is.na(apparier_cles(o$assure, u$assure[i])))
  })
  c(.lectures_porteur(vue, u, garantie, garantie_capital, lues, base),
    .lectures_ouverture(vue, rep(seq_len(n), lengths(p_o)), o[as.integer(unlist(p_o)), , drop = FALSE], garantie_capital, noms, lues),
    list(lecture_unites("dossiers", "id_dossier", u$dossier, lues = lues("dossiers")),
       lecture_unites("dossiers", "id_dossier", dos$valeur, unite = dos$unite, garde = lit_dos, lues = lues("dossiers")),
       lecture_unites("sinistres", "id_sinistre", u$id_sinistre, lues = lues("sinistres")),
       lecture_unites("sinistres", "id_assure", as_m, garde = ailleurs, lues = lues("sinistres"),
                      admises = texte("sinistres", "nature_sinistre") %in% "deces" | refusee("sinistres", "nature_sinistre") |
                        !vue$retenu$sinistres),
       lecture_unites("evenements", "id_sinistre", u$id_sinistre, garde = ouvert, lues = lues("evenements"),
                      admises = suivi_lu$sinistre, cachee_sans = "id_dossier"),
       lecture_unites("evenements", "id_dossier", dos$valeur, unite = dos$unite, garde = lit_dos, lues = lues("evenements"),
                      admises = suivi_lu$dossier),
       lecture_unites("evenements", "id_rente", rente$valeur, unite = rente$unite, garde = ailleurs[rente$unite], lues = lues("evenements"),
                      admises = type %in% "fin_service" | type_nd),
       lecture_unites("rentes", "id_rente", rente$valeur, unite = rente$unite, garde = ailleurs[rente$unite], lues = lues("rentes")),
       lecture_unites("famille", "id_sinistre", u$id_sinistre, garde = ouvert & !u$fixe, lues = lues("famille")),
       lecture_unites("famille", "id_sinistre", u$id_sinistre, garde = ailleurs & u$fixe, lues = lues("famille"),
                      admises = texte("famille", "lien") %in% LIENS_CONJOINTS | refusee("famille", "lien") | !vue$retenu$famille),
       lecture_unites("prestations", "id_dossier", u$dossier, garde = ouvert, lues = lues("prestations")),
       lecture_unites("contrats", "id_contrat", u$contrat, garde = ouvert, lues = lues("contrats")),
       lecture_unites("assures", "id_assure", u$assure, garde = lit_assure, lues = lues("assures")),
       lecture_unites("affiliations", c("id_assure", "id_contrat"), cle_af, garde = reconstitue, lues = lues("affiliations")),
       lecture_unites(gs, "id_garantie_souscrite", u$version, garde = ouvert, s2 = FALSE),
       lecture_unites(gs, "id_garantie_souscrite", as.character(unlist(cand)), unite = rep(seq_len(n), lengths(cand)),
                      garde = rep(ouvert & !u$fixe, lengths(cand)), s2 = FALSE),
       lecture_unites("parametres", "id_garantie_souscrite", u$version, garde = calcule, s2 = FALSE, admises = nom %in% noms | nom_nd),
       lecture_unites("parametres", "id_garantie_souscrite", u$liee, garde = calcule, s2 = FALSE,
                      admises = nom %in% .PARAMETRES_CAPITAL | nom_nd)))
}

# Événements lus par le suivi d'un dossier (suivi_conjoint_a_date()), logiques sur les lignes d'evenements : types de
# l'automate, mise_a_jour (dernière information, date supposée d'un capital fixé), type refusé ou masqué (ligne hors de
# la vue ; #438) ; `dossier` : à rattacher par id_dossier ; `sinistre` : par id_sinistre, sans dossier ou de dossier
# refusé, ou hors de la vue, dossier masqué : lecture à `cachee_sans` = id_dossier.
.evenements_suivi_lus <- function(vue) {
  refusee <- function(c1) lignes_refus_ligne_vue(vue, "evenements", c1)
  type <- valeurs_vue(vue, "evenements", "type_evenement")
  dossier <- type %in% TYPES_AUTOMATE_CONJOINT | type %in% "mise_a_jour" | refusee("type_evenement") | !vue$retenu$evenements
  list(dossier = dossier, sinistre = dossier & (!cle_renseignee(as.character(valeurs_vue(vue, "evenements", "id_dossier"))) | refusee("id_dossier")))
}

# Lignes qui décident d'une unité sans dossier et de sa valeur (spécification de B6b, § 1.2, § 1.3, § 4 et § 5.6 ; #445),
# hors de celles qu'elle partage avec un dossier : `unite` : rang de l'unité, ou du dossier que la règle du porteur
# compare à elle, et `o`, ligne alignée de .unites_sans_dossier() : sinistre et ses événements sans dossier ; dossiers du
# sinistre sur la garantie du capital, ou de code refusé, et leurs prestations (instruction absente) ; famille du
# sinistre ; assuré (âge et sexe de la probabilité d'ouverture, conjoint supposé), ses affiliations et ses contrats
# individuels (couverture) ; paramètres `noms` de la version. Événement hors de la vue : type masqué, admis s'il est sans
# dossier dans la base (`cachee_sans` ; #438).
.lectures_ouverture <- function(vue, unite, o, garantie_capital, noms, lues) {
  if (length(unite) == 0L) return(list())
  texte <- function(t, c1) as.character(valeurs_vue(vue, t, c1))
  refusee <- function(t, c1) lignes_refus_ligne_vue(vue, t, c1)
  gs <- "garanties_souscrites"
  i_g <- apparier_cles(texte("dossiers", "id_garantie_souscrite"), texte(gs, "id_garantie_souscrite"))
  admis <- which((texte(gs, "code_garantie")[i_g] == garantie_capital) %in% TRUE | refusee(gs, "code_garantie")[i_g] %in% TRUE)
  dos <- lapply(o$id_sinistre, function(s) texte("dossiers", "id_dossier")[admis][!is.na(apparier_cles(texte("dossiers", "id_sinistre")[admis], s))])
  rang <- rep(unite, lengths(dos))
  dos <- as.character(unlist(dos))
  type <- texte("evenements", "type_evenement") %in% "mise_a_jour" | refusee("evenements", "type_evenement") | !vue$retenu$evenements
  nom <- texte("parametres", "parametre") %in% noms | refusee("parametres", "parametre")
  lire <- function(table, colonne, cles, rangs = unite, admises = NULL, s2 = TRUE, cachee_sans = NULL) {
    lecture_unites(table, colonne, cles, unite = rangs, admises = admises, lues = if (s2) lues(table), s2 = s2, cachee_sans = cachee_sans)
  }
  list(lire("sinistres", "id_sinistre", o$id_sinistre),
       lire("evenements", "id_sinistre", o$id_sinistre, admises = type & !cle_renseignee(texte("evenements", "id_dossier")),
            cachee_sans = "id_dossier"),
       lire("dossiers", "id_dossier", dos, rang), lire("prestations", "id_dossier", dos, rang),
       lire("famille", "id_sinistre", o$id_sinistre), lire("assures", "id_assure", o$assure),
       lire("affiliations", "id_assure", o$assure),
       lire("contrats", "id_assure", o$assure, admises = texte("contrats", "nature_contrat") %in% "individuel" | refusee("contrats", "nature_contrat")),
       lire("parametres", "id_garantie_souscrite", o$version, admises = nom, s2 = FALSE))
}

# Lignes lues par la règle du porteur (.regle_porteur() ; spécification de B6b, § 5.2, « Lignes lues par unité » ;
# #443) pour chaque unité `u` de .lectures_second_deces() marquée `iad` ; aucune sans elle : sinistres iad et
# deces de l'assuré ; leurs dossiers de la garantie, de la garantie du capital, ou de code refusé, et les événements
# de ces dossiers ; leurs lignes de famille de lien de conjoint, les rentes et les sinistres deces de ces
# conjoints ; affiliations de l'assuré et ses contrats individuels. Une nature, un lien, un type ou un code
# refusé est lu, comme une ligne hors de la vue, où il est masqué (#438). Second décès supposé (capital fixé)
# d'un dossier de `base` sur un autre de ces sinistres, si l'unité peut
# lire un fait (`lecteur`) : les événements du suivi de ce dossier (.evenements_suivi_lus()), dont les mise_a_jour, qui
# donnent la date supposée, ou de date inconnue, de date ou de type refusé, qui pourraient la donner ; sauf capital versé sur le contrat de
# l'unité, où aucun fait n'est lu.
.lectures_porteur <- function(vue, u, garantie, garantie_capital, lues, base) {
  if (!any(u$iad)) return(list())
  texte <- function(t, c1) as.character(valeurs_vue(vue, t, c1))
  refusee <- function(t, c1) lignes_refus_ligne_vue(vue, t, c1)
  gs <- "garanties_souscrites"
  n <- nrow(u)
  # valeurs `valeur` des lignes admises dont la clé `cles` est celle d'un élément de `x`, list(unite, valeur)
  lier <- function(x, cles, valeur, admises) {
    l <- lapply(x$valeur, function(v) valeur[admises & !is.na(apparier_cles(cles, v))])
    list(unite = rep(x$unite, lengths(l)), valeur = as.character(unlist(l)))
  }
  nature <- texte("sinistres", "nature_sinistre")
  nature_nd <- refusee("sinistres", "nature_sinistre") | !vue$retenu$sinistres
  evenement <- nature %in% c("deces", "iad") | nature_nd
  k <- which(u$iad)
  sin <- lier(list(unite = k, valeur = u$assure[k]), texte("sinistres", "id_assure"), texte("sinistres", "id_sinistre"), evenement)
  i_g <- apparier_cles(texte("dossiers", "id_garantie_souscrite"), texte(gs, "id_garantie_souscrite"))
  admis_d <- texte(gs, "code_garantie")[i_g] %in% c(garantie, garantie_capital) | refusee(gs, "code_garantie")[i_g] %in% TRUE
  dos <- lier(sin, texte("dossiers", "id_sinistre"), texte("dossiers", "id_dossier"), admis_d)
  conjoint <- texte("famille", "lien") %in% LIENS_CONJOINTS | refusee("famille", "lien") | !vue$retenu$famille
  membre <- lier(sin, texte("famille", "id_sinistre"), texte("famille", "id_membre"), conjoint)
  as_m <- lier(sin, texte("famille", "id_sinistre"), texte("famille", "id_assure_membre"), conjoint)
  # ces sinistres sont ceux de l'assuré de l'unité : son propre identifiant ne désigne personne (#436)
  as_m$valeur[membre_est_assure(as_m$valeur, u$assure[as_m$unite])] <- NA
  rente <- lier(membre, texte("rentes", "id_membre"), texte("rentes", "id_rente"), TRUE)
  type <- texte("evenements", "type_evenement")
  type_nd <- refusee("evenements", "type_evenement") | !vue$retenu$evenements
  lire <- function(table, colonne, x, admises = NULL, cachee_sans = NULL) {
    lecture_unites(table, colonne, x$valeur, unite = x$unite, admises = admises, lues = lues(table), cachee_sans = cachee_sans)
  }
  assure <- list(unite = k, valeur = u$assure[k])
  fixe <- which(base$suivi$source_second_deces %in% "supposee" & !(base$partage$motif %in% "exclu"))
  id_f <- as.character(base$suivi$id_dossier[fixe])
  sin_f <- as.character(base$suivi$id_sinistre[fixe])
  contrat_f <- texte(gs, "id_contrat")[i_g[apparier_cles(id_f, texte("dossiers", "id_dossier"))]]
  verse_f <- base$etats$motif_cloture[fixe] %in% .MOTIFS_CAPITAL_VERSE
  suppose <- lier(sin, sin_f, id_f, TRUE)
  j <- apparier_cles(suppose$valeur, id_f)
  garde <- u$lecteur[suppose$unite] & sin_f[j] != u$id_sinistre[suppose$unite] & !(verse_f[j] & (contrat_f[j] == u$contrat[suppose$unite]) %in% TRUE)
  suppose <- lapply(suppose, `[`, garde)
  suivi_lu <- .evenements_suivi_lus(vue)
  effet <- as.numeric(valeurs_vue(vue, "evenements", "date_effet"))
  inconnu <- is.na(effet) | type_nd | refusee("evenements", "date_effet") | dates_inconnues_vue(vue, "evenements", "date_effet", substituees = TRUE)
  # événement de date inconnue (D02a, même substituée ; hors de la vue, date masquée), de date ou de type refusé, ou
  # daté de la date supposée d'un dossier de clé `cles`
  dater <- function(cle, cles) inconnu | !is.na(apparier_cles(paste(texte("evenements", cle), effet), paste(cles, as.numeric(base$suivi$date_second_deces[fixe]))))
  list(lire("evenements", "id_dossier", suppose, suivi_lu$dossier & dater("id_dossier", id_f)),
       lire("evenements", "id_sinistre", list(unite = suppose$unite, valeur = sin_f[j[garde]]), suivi_lu$sinistre & dater("id_sinistre", sin_f),
            cachee_sans = "id_dossier"),
       lire("sinistres", "id_assure", assure, evenement),
       lire("dossiers", "id_dossier", dos),
       lire("evenements", "id_dossier", dos, type %in% TYPES_AUTOMATE_CONJOINT | type_nd),
       lire("famille", "id_sinistre", sin, conjoint),
       lire("rentes", "id_rente", rente),
       lire("evenements", "id_rente", rente, type %in% "fin_service" | type_nd),
       lire("sinistres", "id_assure", as_m, nature %in% "deces" | nature_nd),
       lire("affiliations", "id_assure", assure),
       lire("contrats", "id_assure", assure, texte("contrats", "nature_contrat") %in% "individuel" | refusee("contrats", "nature_contrat")))
}

# Unités possibles des postes d'un capital dû au second décès, et lignes qu'elles lisent (spécification de
# B6, § 7.1 et § 7.2) : `capitaux` : poste des capitaux dus, ou un des deux autres. Dossiers du groupe du
# poste au partage (partage_dossiers_conjoint() de `donnees`) et d'état non déterminé ; dossiers clos, qui
# relèvent des capitaux dus si un second décès est connu ou un capital fixé, des deux autres sinon ;
# dossiers d'une garantie de code refusé (garanties_code_refuse(), lecture de Kleene comme P1), qui arrêtent
# le poste ; dossiers non clos des autres postes d'un assuré qui a un sinistre iad dans la vue (`autre`) : la
# règle du porteur (.regle_porteur()) lit ensemble tous ceux d'un contrat, et peut en changer le poste. `a_ouvrir` vrai :
# postes des dossiers à ouvrir (#445), dont les unités n'ont pas de dossier ; des dossiers, seuls les non clos d'un
# tel assuré, que lit la règle du porteur. `par_sexe` : sexe du conjoint lu ; `lues` : colonnes lues par le poste dans une table. Rend
# list(unites : `u` de .lectures_second_deces() ; groupe : en_cours, capitaux_dus, non_determine (motif du
# partage sur un capital dû compris), clos ou code_refuse ; etats, suivi : lignes d'etats_a_date() et de
# suivi_conjoint_a_date(), NA hors des clés pour un code refusé ; lignes_lues), alignés sur les unités ; autre :
# logique, de même ; base : list(etats, suivi, partage) de tous les dossiers de la garantie ; ouvrir et suivi_ouvrir :
# unités sans dossier (.unites_sans_dossier()) et leur suivi, celles d'un assuré qui a un sinistre iad seules, sauf
# `a_ouvrir` ; ids : identifiants des lignes_lues, dossiers puis, sous `a_ouvrir`, unités non seulement comptées.
.unites_conjoint <- function(vue, plan, catalogue, garantie, capitaux, par_sexe, lues, a_ouvrir = FALSE) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  garantie_capital <- garantie_capital_conjoint(catalogue, garantie)
  etats <- etats_a_date(vue, garantie, "engagement")
  suivi <- suivi_conjoint_a_date(vue, "engagement")
  partage <- partage_dossiers_conjoint(vue, "engagement")
  dos_id <- vv("dossiers", "id_dossier")
  dos_gs <- vv("dossiers", "id_garantie_souscrite")
  gs_id <- vv("garanties_souscrites", "id_garantie_souscrite")
  du <- !is.na(etats$montant_en_vigueur) | !is.na(suivi$source_second_deces)
  clos <- partage$motif %in% "clos" & du == capitaux
  groupe <- ifelse(clos, "clos", ifelse(partage$groupe %in% "capitaux_dus" & !is.na(partage$motif), "non_determine", partage$groupe))
  poste_u <- if (capitaux) "capitaux_dus" else "en_cours"
  # assurés qui ont un sinistre iad dans la vue, ou de nature refusée, qui peut en être un (spécification de B6b, § 5.2, `0.1.19`)
  assure_s <- as.character(vv("sinistres", "id_assure"))
  iad_s <- vue$retenu$sinistres & (vv("sinistres", "nature_sinistre") %in% "iad" | lignes_refus_ligne_vue(vue, "sinistres", "nature_sinistre"))
  de_iad <- !is.na(apparier_cles(assure_s[apparier_cles(etats$id_sinistre, vv("sinistres", "id_sinistre"))], assure_s[iad_s]))
  autre <- de_iad & partage$groupe %in% setdiff(c("en_cours", "capitaux_dus"), poste_u)
  k <- which(if (a_ouvrir) de_iad & partage$groupe %in% c("en_cours", "capitaux_dus", "non_determine") else
    partage$groupe == poste_u | partage$groupe == "non_determine" | clos | autre)
  base <- list(etats = etats, suivi = suivi, partage = partage)
  refuses <- which(!a_ouvrir & vue$retenu$dossiers & !vue$exclu$engagement$dossiers & cle_renseignee(dos_id) &
                     !is.na(apparier_cles(dos_gs, gs_id[garanties_code_refuse(vue, "engagement")])))
  nc <- length(refuses)
  k_n <- c(k, rep(NA_integer_, nc))
  etats <- etats[k_n, , drop = FALSE]
  suivi <- suivi[k_n, , drop = FALSE]
  rownames(etats) <- rownames(suivi) <- NULL
  r <- length(k) + seq_len(nc)
  etats$id_dossier[r] <- suivi$id_dossier[r] <- as.character(dos_id[refuses])
  etats$id_sinistre[r] <- suivi$id_sinistre[r] <- as.character(vv("dossiers", "id_sinistre")[refuses])
  groupe <- c(groupe[k], rep("code_refuse", nc))
  id_s <- as.character(etats$id_sinistre)
  version <- as.character(dos_gs)[apparier_cles(etats$id_dossier, dos_id)]
  ig <- apparier_cles(version, gs_id)
  i_s <- apparier_cles(id_s, vv("sinistres", "id_sinistre"))
  autre <- c(autre[k], rep(FALSE, nc))
  capitaux <- capitaux != autre
  fixe <- capitaux & !is.na(etats$montant_en_vigueur)
  sans_droit <- function(s) (s$simultane | s$cause_conjoint %in% c("non_vise", "decede_avant")) %in% TRUE
  nulle <- ifelse(capitaux, fixe, sans_droit(suivi))
  u <- data.frame(id_dossier = etats$id_dossier, dossier = etats$id_dossier, id_sinistre = id_s, version = version,
                  assure = as.character(vv("sinistres", "id_assure"))[i_s], contrat = as.character(vv("garanties_souscrites", "id_contrat"))[ig],
                  college = as.character(vv("garanties_souscrites", "college"))[ig], membre = suivi$id_membre,
                  liee = .version_capital(vue, version, vv("sinistres", "date_survenance")[i_s], garantie_capital),
                  nulle = nulle | groupe == "clos", clos = groupe == "clos", fixe = fixe,
                  propre = capitaux & suivi$source_second_deces %in% "second_deces",
                  naissance_lue = !capitaux | !is.na(parametre_vue(vue, "age_limite_conjoint", version, "engagement")$valeur),
                  lecteur = !capitaux & !nulle & is.na(suivi$source_second_deces),
                  iad = c(de_iad[k], rep(FALSE, nc)) & groupe != "clos", ouvrir = rep(FALSE, length(groupe)), stringsAsFactors = FALSE)
  # unités sans dossier : toutes, ou celles que lit la règle du porteur
  x_o <- .unites_sans_dossier(vue, plan, catalogue, garantie, if (!a_ouvrir) as.character(unique(assure_s[iad_s])))
  o <- x_o$unites
  m <- nrow(o)
  u_o <- data.frame(id_dossier = o$id_dossier, dossier = rep(NA_character_, m), o[c("id_sinistre", "version", "assure", "contrat", "college")],
                    membre = x_o$suivi$id_membre, liee = .version_capital(vue, o$version, o$survenance, garantie_capital), nulle = rep(FALSE, m),
                    clos = rep(FALSE, m), fixe = rep(FALSE, m), propre = rep(FALSE, m), naissance_lue = rep(TRUE, m),
                    lecteur = is.na(x_o$suivi$source_second_deces) & (o$famille_inconnue | !sans_droit(x_o$suivi)),
                    iad = !is.na(apparier_cles(o$assure, assure_s[iad_s])), ouvrir = rep(TRUE, m), stringsAsFactors = FALSE)
  u_l <- rbind(u, if (a_ouvrir) u_o[!(o$groupe %in% c("comptee", "sans_droit")), , drop = FALSE])
  noms <- unique(unlist(lapply(catalogue$flux$parametres[catalogue$flux$code_garantie == garantie], eclater_champ), use.names = FALSE))
  list(unites = u, groupe = groupe, etats = etats, suivi = suivi, autre = autre, base = base, ouvrir = o, suivi_ouvrir = x_o$suivi,
       lignes_lues = .lectures_second_deces(vue, u_l, garantie, garantie_capital, noms, par_sexe, lues, o, base), ids = u_l$id_dossier)
}

# --- Invalidité absolue et définitive (IAD) et décès d'un même assuré : règle du porteur ----------
# (spécification de B6b, § 5.2 et § 5.6 ; M1448, M1458, M1461, M1462, M1465 à M1472 ; #443)

# Codes de `regle` des lignes de l'IAD (§ 8.5), dans l'ordre où elles s'appliquent, et ligne d'un second décès
# enregistré pour une autre personne.
.REGLES_IAD <- c("double_effet_deja_verse", "iad_sans_effet", "iad_suivie_deces", "iad_non_reconnue", "iad_assimilee")
.REGLE_AUTRE_PERSONNE <- "second_deces_autre_personne"
# Source d'un second décès lu d'un autre sinistre (SOURCES_SECOND_DECES de `donnees`).
.SOURCE_AUTRE_EVENEMENT <- "autre_evenement"
# Reconnaissance d'un événement, dans l'ordre où il est retenu (§ 5.6, « ordre complet ») : IAD reconnue,
# décès, IAD en cours ou sans dossier iad, IAD non reconnue.
.RECONNAISSANCES <- c("reconnue", "deces", "en_cours", "non_reconnue")

# Reconnaissance de chaque ligne de `ev` (evenements_iad_conjoint() de `donnees`), un code de .RECONNAISSANCES, NA si
# l'issue d'une IAD ne se détermine pas : issue_iad_contrats() pour la garantie `garantie_capital`, un appel par
# sinistre iad (§ 5.2). Sans dossier iad lu sur le contrat, l'IAD est en cours.
.reconnaissances_iad <- function(vue, ev, garantie_capital) {
  res <- rep("deces", nrow(ev))
  id_s <- valeurs_vue(vue, "sinistres", "id_sinistre")
  for (s in unique(ev$id_sinistre[ev$nature == "iad"])) {
    k <- which(ev$id_sinistre == s)
    x <- issue_iad_contrats(vue, garantie_capital, "engagement", ev$assure[k], ev$contrat[k], sinistres = !is.na(apparier_cles(id_s, s)))
    res[k] <- ifelse(x$issue == "non_determine", NA,
                     ifelse(x$issue == "retrait", "reconnue", ifelse(x$issue == "aucune" & x$dossier_lu, "non_reconnue", "en_cours")))
  }
  res
}

# Événement porteur d'un contrat (§ 5.6, étapes 2 à 4) : `ev`, ses événements (id_sinistre, survenance,
# reconnaissance, sans_droit : décès sans droit), sans ceux que l'effet déclaré écarte ; `elements`, ce qui peut
# provisionner le capital (id_sinistre ; unite : sans dossier ; candidat : peut porter ; renseigne : second décès connu).
# Dans l'ordre des événements (reconnaissance, survenance, identifiant en octets), le premier qui a un élément candidat
# et renseigné, dossier avant unité. À défaut : le premier qui a un dossier candidat (étape 4, (i) et (ii)) ; puis une
# unité candidate, (iii) de l'événement retenu, le premier, ou d'un autre de même reconnaissance (plusieurs décès,
# plusieurs IAD), ou (iv), M1472, d'une IAD en cours si l'événement retenu est un décès et qu'aucun décès n'ouvre de droit.
# NA sinon.
.evenement_porteur <- function(ev, elements) {
  ev <- ev[order(match(ev$reconnaissance, .RECONNAISSANCES), ev$survenance, ev$id_sinistre, method = "radix"), , drop = FALSE]
  premier <- function(admis, parmi = TRUE) ev$id_sinistre[parmi & !is.na(apparier_cles(ev$id_sinistre, elements$id_sinistre[admis]))][1L]
  fait <- elements$candidat & elements$renseigne
  if (any(fait)) {
    j <- premier(fait & !elements$unite)
    return(if (is.na(j)) premier(fait & elements$unite) else j)
  }
  unite <- elements$candidat & elements$unite
  j <- premier(elements$candidat & !elements$unite)
  if (is.na(j)) j <- premier(unite, ev$reconnaissance %in% ev$reconnaissance[1L])
  deces <- ev$reconnaissance %in% "deces"
  if (is.na(j) && deces[1L] %in% TRUE && all(ev$sans_droit[deces])) j <- premier(unite, ev$reconnaissance %in% "en_cours")
  j
}

# Règle du porteur appliquée aux unités `x` d'un poste (.unites_conjoint()), une fois ses arrêts du bilan écartés :
# le capital n'est dû qu'une fois par (assuré, contrat), règle du projet (M1458 à M1472) et clause
# usuelle, qu'aucun texte ne fixe. Seule écriture, lue par les cinq postes, qui trouvent le même porteur : aucune table de
# mortalité n'est lue (fin de la garantie : .fins_second_deces()). Éléments : dossiers non clos et unités sans dossier
# valorisées (#445). `parametres`, `poste` : du poste des engagements en cours. Rend `x`, où groupe et suivi d'un
# élément gardé dont le second décès est lu d'un autre sinistre sont ceux d'un capital dû (source
# .SOURCE_AUTRE_EVENEMENT), plus :
#   iad, data.frame aligné sur les dossiers : arret (premier motif de .ARRETS_SECOND_DECES, ou NA) ; poids (r, 1
#     hors de la règle ; il multiplie probabilité et valeur actuelle) ; regle (.REGLES_IAD, NA) ; valeur_regle,
#     depassement, detail de sa ligne ; suite, non_verifiee : fin de détail et dépassement de la ligne
#     second_deces_connu_ailleurs ; autre : fin de détail de la ligne .REGLE_AUTRE_PERSONNE, NA sans elle ;
#     membre_service : conjoint dont la fin de service d'une rente donne la date du second décès, du sinistre de
#     l'élément ou d'un autre (.capitaux_second_deces(), D10f) ;
#   iad_ouvrir : de même, aligné sur les unités sans dossier `ouvrir`, dont le groupe devient `ecartee` (droit porté
#     ailleurs : l'unité n'existe pas) ou `aucune` (IAD sans effet déclaré, ou non reconnue) ;
#   arrets_unites, arrets_dossiers, data.frame (id, motif) : arrêts des unités sans dossier d'un contrat où un dossier est
#     lu, qui arrêtent aussi les postes des dossiers, et inversement ;
#   sans_effet : l'entrée `iad` du plan manque ; la règle n'est pas appliquée, ses arrêts le sont ; l'appelant la refuse
#     si la vue porte une IAD couverte (refuser_iad_absente() de `donnees`).
# Contrat qui ne couvre aucune IAD d'un assuré qui en a une : .lecture_sans_iad_couverte(), seule addition.
.regle_porteur <- function(vue, plan, catalogue, garantie, x, parametres, poste) {
  nd <- nrow(x$unites)
  o <- x$ouvrir
  n <- nd + nrow(o)
  unite <- seq_len(n) > nd
  # valeurs des unités sans dossier, à la suite d'une même valeur des dossiers
  des_unites <- function(valeurs, dossiers) c(rep(dossiers, nd), valeurs)
  colonnes <- c("id_dossier", "id_sinistre", "assure", "contrat")
  u <- rbind(x$unites[colonnes], o[colonnes])
  s <- rbind(x$suivi, x$suivi_ouvrir)
  groupe <- c(x$groupe, o$groupe)
  res <- data.frame(arret = rep(NA_character_, n), poids = rep(1, n), regle = rep(NA_character_, n), valeur_regle = rep(NA_real_, n),
                    depassement = rep(NA, n), detail = rep("", n), suite = rep("", n), non_verifiee = rep(FALSE, n),
                    autre = rep(NA_character_, n), membre_service = .membre_service(s), stringsAsFactors = FALSE)
  ev <- evenements_iad_conjoint(vue, "engagement")
  declare <- effet_iad_conjoint(catalogue, plan, garantie, .REFERENTIEL_RENTE)
  ouvre <- identical(declare$effet, EFFETS_IAD[1L])
  x$sans_effet <- is.null(declare)
  # clé (assuré, contrat), NA si une composante manque : elle ne s'apparie à rien
  cle <- function(assure, contrat) ifelse(cle_renseignee(assure) & cle_renseignee(contrat), paste(assure, contrat, sep = "\r"), NA_character_)
  ev_cle <- cle(ev$assure, ev$contrat)
  u_cle <- cle(u$assure, u$contrat)
  ev$reconnaissance <- .reconnaissances_iad(vue, ev, garantie_capital_conjoint(catalogue, garantie))
  # unité d'une IAD : aucune si l'IAD n'ouvre rien, ou n'est pas reconnue
  rec_u <- ev$reconnaissance[apparier_cles(paste(u$id_sinistre, u_cle, sep = "\r"), paste(ev$id_sinistre, ev_cle, sep = "\r"))]
  groupe[des_unites(o$nature %in% "iad", FALSE) & ((!is.null(declare) & !ouvre) | rec_u %in% "non_reconnue")] <- "aucune"
  arreter <- function(k, motif) {
    for (i in k) res$arret[i] <<- .ARRETS_SECOND_DECES[min(match(c(res$arret[i], motif), .ARRETS_SECOND_DECES), na.rm = TRUE)]
  }
  petit <- function(k) k[order(u$id_dossier[k], method = "radix")[1L]]
  # unité dont un second décès lu ailleurs suppose un droit entier : aucune ligne d'enfant, ou aucun conjoint retenu
  suppose <- !o$enfants | o$sans_conjoint
  # fait `i` de second_deces_autre_sinistre(), lu par l'élément `m`
  fait_lu <- function(m, fait, i) {
    if (!is.na(fait$date[i])) {
      groupe[m] <<- "capitaux_dus"
      s$date_second_deces[m] <<- structure(fait$date[i], class = "Date")
      s$source_second_deces[m] <<- .SOURCE_AUTRE_EVENEMENT
      res$suite[m] <<- paste0(";id_sinistre=", fait$id_sinistre[i], if (!fait$verifiee[i]) ";identite=non_verifiee")
      res$non_verifiee[m] <<- !fait$verifiee[i]
      res$membre_service[m] <<- fait$membre_service[i]
      if (unite[m]) {
        o$connu[m - nd] <<- TRUE
        o$famille_inconnue[m - nd] <<- FALSE
        o$enfant_suppose[m - nd] <<- suppose[m - nd]
        o$instruit[m - nd] <<- !suppose[m - nd]
      }
    } else if (!is.na(fait$date_autre[i])) {
      res$autre[m] <<- paste0(";id_sinistre=", fait$id_sinistre_autre[i], ";date_second_deces=",
                              format(structure(fait$date_autre[i], class = "Date")))
    }
  }
  rendre <- function() {
    arrets <- function(k) data.frame(id = as.character(u$id_dossier[k]), motif = as.character(res$arret[k]), stringsAsFactors = FALSE)
    actif <- groupe %in% c("en_cours", "capitaux_dus", "non_determine") & !is.na(apparier_cles(u_cle, ev_cle))
    arretes <- function(ceux, autres) which(actif & ceux & !is.na(res$arret) & !is.na(apparier_cles(u_cle, u_cle[actif & autres])))
    o$groupe <- groupe[unite]
    x$arrets_unites <- arrets(arretes(unite, !unite))
    x$arrets_dossiers <- arrets(arretes(!unite, unite))
    x$groupe <- groupe[!unite]
    x$suivi <- s[!unite, , drop = FALSE]
    x$iad <- res[!unite, , drop = FALSE]
    x$ouvrir <- o
    x$suivi_ouvrir <- s[unite, , drop = FALSE]
    x$iad_ouvrir <- res[unite, , drop = FALSE]
    x
  }
  # droit des éléments `k` par leurs seules données : fin de la garantie, second décès connu ; `lecture` : fin
  # opposable à un second décès lu ailleurs, d'après la famille réelle (droit entier supposé sans ligne d'enfant)
  inconnue <- des_unites(o$famille_inconnue, FALSE)
  sans_conjoint <- des_unites(o$sans_conjoint, FALSE)
  fixe <- c(!is.na(x$etats$montant_en_vigueur), rep(FALSE, nrow(o)))
  cours <- groupe == "en_cours"
  nulle <- (s$simultane | s$cause_conjoint %in% c("non_vise", "decede_avant")) %in% TRUE & !inconnue
  depart <- ifelse(inconnue, des_unites(as.numeric(o$survenance), NA_real_), as.numeric(s$date_derniere_information))
  colonnes_u <- c("id_dossier", "id_sinistre", "instruit", "version", "survenance", "famille_inconnue", "enfant_suppose", "sans_conjoint")
  lignes_u <- rbind(.unites_dossiers_conjoint(vue, x$etats)[colonnes_u], o[colonnes_u])
  ouverture <- .famille_ouverture_plan(plan, catalogue, garantie)
  fins_de <- function(k, lignes) .fins_second_deces(vue, lignes[k, , drop = FALSE], s[k, , drop = FALSE], parametres, plan$conventions, poste, ouverture)
  droits <- function(k) {
    k <- k[(cours[k] & !nulle[k]) | (!cours[k] & !fixe[k])]
    fin <- rep(NA_real_, n)
    arret <- rep(NA_character_, n)
    if (length(k)) {
      g <- fins_de(k, lignes_u)
      fin[k] <- g$fin
      arret[k] <- g$arret
    }
    lecture <- fin
    k <- k[inconnue[k] | sans_conjoint[k]]
    if (length(k)) {
      reelle <- lignes_u
      reelle$famille_inconnue <- FALSE
      reelle$enfant_suppose <- des_unites(suppose, FALSE)
      g <- fins_de(k, reelle)
      # famille réelle sans fin déterminée : le capital dû, s'il est lu, s'arrête sous son propre motif
      lecture[k] <- ifelse(is.na(g$arret), g$fin, Inf)
    }
    list(fin = fin, lecture = lecture, arret = arret,
         sans_droit = ifelse(cours, nulle | (fin <= depart) %in% TRUE, (as.numeric(s$date_second_deces) > fin) %in% TRUE))
  }
  lire <- function(k, lecture, natures) {
    second_deces_autre_sinistre(vue, "engagement", data.frame(id_sinistre = u$id_sinistre[k], id_membre = s$id_membre[k], sans_conjoint = sans_conjoint[k],
                                                              fin = lecture[k], stringsAsFactors = FALSE), x$base$suivi, x$base$partage, natures)
  }
  # dossiers clos, non exclus, de chaque contrat : capital versé, ou sans paiement
  clos <- which(x$base$partage$motif %in% "clos")
  i_g <- apparier_cles(valeurs_vue(vue, "dossiers", "id_garantie_souscrite")[apparier_cles(x$base$etats$id_dossier[clos], valeurs_vue(vue, "dossiers", "id_dossier"))],
                       valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite"))
  clos_s <- as.character(x$base$etats$id_sinistre[clos])
  clos_cle <- cle(valeurs_vue(vue, "sinistres", "id_assure")[apparier_cles(clos_s, valeurs_vue(vue, "sinistres", "id_sinistre"))],
                  valeurs_vue(vue, "garanties_souscrites", "id_contrat")[i_g])
  verse <- x$base$etats$motif_cloture[clos] %in% .MOTIFS_CAPITAL_VERSE
  actif <- groupe %in% c("en_cours", "capitaux_dus", "non_determine")
  .lecture_sans_iad_couverte(vue, which(actif & !is.na(u_cle) & is.na(apparier_cles(u_cle, ev_cle))), u, u_cle, unite, cours,
                             data.frame(cle = clos_cle, id_sinistre = clos_s, stringsAsFactors = FALSE)[verse, , drop = FALSE], droits, lire,
                             fait_lu, arreter)
  # éléments d'un événement du contrat
  j <- which(actif & !is.na(apparier_cles(u_cle, ev_cle)))
  if (length(j) == 0L) return(rendre())
  arreter(j[groupe[j] == "non_determine"], "parametre_non_determine")
  # survenance inconnue, ou reconnaissance non déterminée, d'un événement : plus petit élément du contrat
  par_contrat <- split(j, u_cle[j])
  indetermine <- unique(ev_cle[is.na(ev$survenance) | (ouvre & is.na(ev$reconnaissance))])
  for (co in intersect(names(par_contrat), indetermine)) {
    k <- par_contrat[[co]]
    # élément en cause : celui du sinistre dont l'état manque, à défaut le plus petit du contrat
    cause <- k[!is.na(apparier_cles(u$id_sinistre[k], ev$id_sinistre[ev_cle == co & (is.na(ev$survenance) | is.na(ev$reconnaissance))]))]
    arreter(petit(if (length(cause)) cause else k), "parametre_non_determine")
  }
  connue <- cours & !inconnue
  # une unité non instruite à plusieurs conjoints n'arrête qu'une fois établi qu'aucun second décès n'est lu
  arreter(j[connue[j] & !sans_conjoint[j] & s$cause_conjoint[j] %in% c("absent", "plusieurs")], "famille_non_determinee")
  arreter(j[connue[j] & s$cause_conjoint[j] %in% "non_determine"], "parametre_non_determine")
  dr <- droits(j[is.na(res$arret[j])])
  for (i in which(!is.na(dr$arret))) arreter(i, dr$arret[i])
  if (is.null(declare)) return(rendre())
  sans_droit <- dr$sans_droit
  de_iad <- !is.na(apparier_cles(u$id_sinistre, ev$id_sinistre[ev$nature == "iad"]))
  candidat <- !sans_droit & (ouvre | !de_iad)
  propre <- !cours & !sans_droit
  for (co in names(par_contrat)) {
    k <- par_contrat[[co]]
    if (any(!is.na(res$arret[k]))) next
    e <- ev[ev_cle == co, , drop = FALSE]
    verses <- x$base$etats[clos[which(verse & clos_cle == co & !is.na(apparier_cles(clos_s, e$id_sinistre)))], , drop = FALSE]
    if (nrow(verses)) {
      v <- order(verses$id_dossier, method = "radix")[1L]
      groupe[k[unite[k]]] <- "ecartee"
      k <- k[!unite[k]]
      res$regle[k] <- .REGLES_IAD[1L]
      res$poids[k] <- 0
      res$depassement[k] <- TRUE
      res$detail[k] <- paste0(";dossier_verse=", verses$id_dossier[v], ";motif_cloture=", verses$motif_cloture[v], recycle0 = TRUE)
      next
    }
    renseigne <- propre[k]
    fait <- NULL
    if (!any(candidat[k] & renseigne)) {
      # étape 3 : faits lus d'un autre sinistre, par les éléments candidats non renseignés
      l <- k[candidat[k]]
      fait <- lire(l, dr$lecture, c("deces", "iad"))
      arreter(l[fait$inconnue], "parametre_non_determine")
      if (all(is.na(fait$date))) arreter(l[connue[l] & sans_conjoint[l]], "famille_non_determinee")
      if (any(!is.na(res$arret[l]))) next
      renseigne <- k %in% l[!is.na(fait$date)]
    }
    # décès sans droit : dossier sans droit, ou clos sans paiement ; unité à 0 ; sinistre instruit dont la famille n'ouvre
    # aucun droit. Une unité seulement comptée ne l'est pas
    au_contrat <- unite & (u_cle == co) %in% TRUE
    nul <- c(u$id_sinistre[k[sans_droit[k]]], u$id_sinistre[au_contrat & groupe == "sans_droit"], clos_s[which(!verse & clos_cle == co)])
    vif <- c(u$id_sinistre[k[!sans_droit[k]]], u$id_sinistre[au_contrat & groupe %in% c("comptee", "non_declaree")])
    e$sans_droit <- !is.na(apparier_cles(e$id_sinistre, nul)) & is.na(apparier_cles(e$id_sinistre, vif))
    porteur <- .evenement_porteur(e[ouvre | e$nature != "iad", , drop = FALSE],
                                  data.frame(id_sinistre = u$id_sinistre[k], unite = unite[k], candidat = candidat[k], renseigne = renseigne,
                                             stringsAsFactors = FALSE))
    # sans porteur, un élément sans droit garde sa ligne à 0 ; une unité qui aurait une valeur est écartée
    garde <- if (is.na(porteur)) !(unite[k] & candidat[k]) else u$id_sinistre[k] == porteur
    # étape 5 : poids d'un élément de l'IAD ; une IAD reconnue, ou un décès couvert, rend le capital certain, sauf pour
    # l'unité d'une IAD en cours face à des décès sans droit (étape 4, (iv)), M1472
    certain <- any(e$reconnaissance %in% c("reconnue", "deces"))
    repli <- !any(e$reconnaissance %in% "reconnue") & !any(renseigne)
    for (i in seq_along(k)) {
      m <- k[i]
      reconnaissance <- e$reconnaissance[apparier_cles(u$id_sinistre[m], e$id_sinistre)]
      if (unite[m] && !garde[i]) {
        groupe[m] <- "ecartee"
      } else if (de_iad[m] && !ouvre) {
        res$regle[m] <- .REGLES_IAD[2L]
        res$poids[m] <- 0
      } else if (!garde[i]) {
        res$regle[m] <- .REGLES_IAD[3L]
        res$poids[m] <- 0
        res$detail[m] <- paste0(";dossier_retenu=", u$id_dossier[petit(k[garde])])
      } else if (de_iad[m] && reconnaissance == "non_reconnue") {
        res$regle[m] <- .REGLES_IAD[4L]
        res$depassement[m] <- TRUE
      } else if (de_iad[m]) {
        res$regle[m] <- .REGLES_IAD[5L]
        res$poids[m] <- res$valeur_regle[m] <- if (certain && !(unite[m] && repli)) 1 else declare$probabilite
      }
    }
    if (is.null(fait) || is.na(porteur)) next
    for (i in which(u$id_sinistre[l] == porteur)) fait_lu(l[i], fait, i)
  }
  rendre()
}

# Contrats sans IAD couverte d'un assuré qui a une IAD (spécification de B6b, § 5.6, « Champ », `0.1.18`, application de
# M1469 ; #445) : seule addition aux règles des dossiers et des unités, un dossier non clos d'un décès, ni sans droit ni
# renseigné, ou l'unité valorisée d'un décès, lit le second décès des sinistres iad de l'assuré, et d'eux seuls, aux
# conditions de la règle du porteur. Par contrat, un seul sinistre deces lit, tous ses dossiers compris : le premier qui
# trouve une date, ou un décès de date inconnue, dossiers avant unités, puis survenance et identifiant (octets) ; aucun, si
# un autre y porte un second décès connu par ses propres données, ou un dossier clos par un paiement (`verses`,
# data.frame (cle, id_sinistre)). Ni porteur, ni poids, ni ligne de l'IAD, dont l'effet déclaré n'est ni lu ni exigé.
# `k` : éléments de ces contrats, rangs de `u`, `cle` (assuré, contrat), `unite` et `cours` ; `droits`, `lire`, `fait_lu`,
# `arreter` : fonctions de .regle_porteur(), qui l'appelle seule et dont elles changent l'état.
.lecture_sans_iad_couverte <- function(vue, k, u, cle, unite, cours, verses, droits, lire, fait_lu, arreter) {
  vv <- function(c1) valeurs_vue(vue, "sinistres", c1)
  iad <- vue$retenu$sinistres & !vue$exclu$engagement$sinistres & vv("nature_sinistre") %in% "iad" &
    (as.numeric(vv("date_survenance")) <= as.numeric(vue$bilan$vue$date_arrete)) %in% TRUE & !dates_inconnues_vue(vue, "sinistres", "date_survenance")
  k <- k[!is.na(apparier_cles(u$assure[k], vv("id_assure")[iad]))]
  if (length(k) == 0L) return(invisible(NULL))
  dr <- droits(k)
  survenance <- as.numeric(vv("date_survenance"))[apparier_cles(u$id_sinistre, vv("id_sinistre"))]
  for (kc in split(k, cle[k])) {
    connus <- c(u$id_sinistre[kc[!cours[kc] & !dr$sans_droit[kc]]], verses$id_sinistre[!is.na(apparier_cles(verses$cle, cle[kc[1L]]))])
    l <- kc[cours[kc] & !dr$sans_droit[kc] & is.na(dr$arret[kc])]
    l <- l[vapply(l, function(i) all(connus == u$id_sinistre[i]), NA)]
    if (length(l) == 0L) next
    fait <- lire(l, dr$lecture, "iad")
    trouve <- !is.na(fait$date) | fait$inconnue
    t <- l[trouve]
    lecteur <- u$id_sinistre[t[order(unite[t], survenance[t], u$id_sinistre[t], method = "radix")[1L]]]
    for (i in seq_along(l)) {
      if (trouve[i] && u$id_sinistre[l[i]] != lecteur) next
      if (fait$inconnue[i]) arreter(l[i], "parametre_non_determine") else fait_lu(l[i], fait, i)
    }
  }
  invisible(NULL)
}

# Lignes de l'IAD d'un poste (spécification de B6b, § 8.5) : `ids` : dossiers unités du poste ; `iad` : leurs lignes de
# .regle_porteur() ; `plein` : part du poste sans la règle, à r = 1 ; `montant` : montant restitué. Montant écarté
# (`plein`) pour un dossier mis à 0, montant restitué pour un dossier gardé ; ordre de .REGLES_IAD, puis des
# identifiants (octets).
.lignes_iad <- function(ids, iad, plein, montant, garantie, poste) {
  k <- which(!is.na(iad$regle))
  k <- k[order(match(iad$regle[k], .REGLES_IAD), ids[k], method = "radix")]
  ecarte <- iad$regle[k] %in% .REGLES_IAD[1:3]
  .lignes_indicateurs_engagement(length(k), iad$regle[k], poste, garantie, iad$valeur_regle[k], ifelse(ecarte, plein[k], montant[k]),
                                 iad$depassement[k], paste0("id_dossier=", ids[k], iad$detail[k], recycle0 = TRUE))
}

# --- Capitaux dus au second décès (spécification de B6, § 8 ; #431) -------------------------------

# Population des capitaux dus au second décès, configuration de .engagement_capital() aux éléments de
# .population_capital_deces() (.unites_conjoint()) : état `conjoint_decede`, dossier `capital_du` même si le
# second décès est appris ailleurs, date d'entrée dans l'état = date du second décès, d'où part la
# revalorisation légale ; `indetermines` : dossiers dont le poste ou la date du second décès ne se détermine
# pas ; en plus : suivi ; conjoint : .unites_conjoint(), sur laquelle .population_capital_porteur() applique la
# règle du porteur, une fois les arrêts du bilan écartés ; `illisible` : le bilan refuse une table qui décide de
# la population, aucune unité n'est lue.
.population_capital_conjoint <- function(vue, plan, catalogue, garantie, lues, illisible) {
  if (illisible) {
    return(list(etats = NULL, non_reclame = logical(0), unites = NULL, ids_code_refuse = character(0), sans_identifiant = FALSE,
                lignes_lues = list(), exposition = list(), possibles = character(0), invisibles = character(0), differees = character(0),
                indetermines = character(0)))
  }
  x <- .unites_conjoint(vue, plan, catalogue, garantie, TRUE, FALSE, lues)
  c(.etats_capital_conjoint(x),
    list(unites = x$etats, ids_code_refuse = x$etats$id_dossier[x$groupe == "code_refuse"], sans_identifiant = FALSE,
         lignes_lues = x$lignes_lues, exposition = x$lignes_lues, possibles = x$etats$id_dossier,
         invisibles = dossiers_garantie_invisible(vue, "engagement"), differees = character(0), conjoint = x))
}

# États, dossiers non réclamés, dossiers non déterminés et suivi des unités `x` (.unites_conjoint()) au poste des
# capitaux dus.
.etats_capital_conjoint <- function(x) {
  etats <- x$etats
  du <- x$groupe == "capitaux_dus"
  etats$etat_dossier[du] <- "capital_du"
  etats$etat[du] <- "conjoint_decede"
  datee <- du | x$groupe == "clos"
  etats$date_entree_etat[datee] <- x$suivi$date_second_deces[datee]
  list(etats = etats, non_reclame = rep(FALSE, nrow(etats)), indetermines = etats$id_dossier[x$groupe == "non_determine"], suivi = x$suivi)
}

# Population `pop` après la règle du porteur (.regle_porteur()) : dossiers dont le second décès est lu d'un autre
# sinistre compris, ceux des autres postes retirés ; `arrets` : list(ids, motifs) de la règle, unités sans dossier comprises ; iad : ses lignes,
# alignées sur suivi ; sans_effet ; `hors_poste` : nombre de dossiers retirés, dont les lignes restent lues.
.population_capital_porteur <- function(pop, vue, plan, catalogue, garantie, parametres, poste) {
  x <- .regle_porteur(vue, plan, catalogue, garantie, pop$conjoint, parametres, poste)
  arrets <- which(!is.na(x$iad$arret))
  arrets <- list(ids = c(x$etats$id_dossier[arrets], x$arrets_unites$id), motifs = c(x$iad$arret[arrets], x$arrets_unites$motif))
  garde <- x$groupe != "en_cours"
  for (champ in c("etats", "suivi", "iad")) x[[champ]] <- x[[champ]][garde, , drop = FALSE]
  rownames(x$etats) <- rownames(x$suivi) <- rownames(x$iad) <- NULL
  x$groupe <- x$groupe[garde]
  res <- .etats_capital_conjoint(x)
  pop[names(res)] <- res
  c(pop, list(arrets = arrets, iad = x$iad, sans_effet = x$sans_effet, hors_poste = sum(!garde)))
}

# Fin de la garantie des unités `unites` (.unites_dossiers_conjoint(), ou unités sans dossier, .unites_sans_dossier()) et
# `suivi` (lignes alignées de suivi_conjoint_a_date()), hors de la fin de la table (spécification de B6, § 5.1 et
# § 3.3) : le conjoint n'est lu que si age_limite_conjoint est renseigné. Famille inconnue : conjoint et enfant d'un
# dossier que l'on suppose ouvert, `famille_ouverture` (spécification de B6b, § 3.3) ; enfant_suppose : aucune ligne
# d'enfant, un droit entier et sans terme est supposé (§ 3.4) ; sans_conjoint : unité non instruite sans conjoint
# retenu, à laquelle age_limite_conjoint n'est pas opposé (§ 5.6, « Qui lit », `0.1.19`). Rend list(arret : premier motif de
# .ARRETS_SECOND_DECES, NA ; fin (jours) ; enfants : .enfants_charge(), NULL sous un arrêt ; d03a : naissance
# d'un enfant ou du conjoint imputée ; taux_contrat, versement : de la version de l'unité).
.fins_second_deces <- function(vue, unites, suivi, parametres, conventions, poste, famille_ouverture = NULL) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  gs <- "garanties_souscrites"
  n <- nrow(unites)
  ig <- apparier_cles(unites$version, vv(gs, "id_garantie_souscrite"))
  survenance <- unites$survenance
  versement <- vv(gs, "versement_double_effet")[ig]
  prolongation <- vv(gs, "prolongation_handicap")[ig]
  p <- lapply(c(duree = "duree_garantie_mois", age_limite = "age_limite_conjoint", taux = "taux_revalorisation"),
              function(nom) parametre_vue(vue, nom, unites$version, "engagement"))
  mauvais <- Reduce(`|`, lapply(p, function(x) x$ambigu | x$exclu | x$refuse)) | is.na(p$taux$valeur) | is.na(ig) | is.na(survenance) |
    is.na(versement) | .limite_age_excessive(p$age_limite$valeur, conventions)
  famille <- .famille_second_deces(vue, poste)
  id_s <- vv("famille", "id_sinistre")
  i_conjoint <- apparier_cles(suivi$id_membre, vv("famille", "id_membre"))
  arret <- rep(NA_character_, n)
  fin <- rep(NA_real_, n)
  d03a <- rep(FALSE, n)
  enfants <- vector("list", n)
  for (k in seq_len(n)) {
    motifs <- if (mauvais[k]) "parametre_non_determine"
    naissance <- NA_real_
    if (!is.na(survenance[k])) {
      lignes <- if (unites$famille_inconnue[k]) .enfant_fictif(famille_ouverture) else {
        famille[which(!is.na(apparier_cles(id_s, unites$id_sinistre[k]))), , drop = FALSE]
      }
      enf <- if (unites$enfant_suppose[k]) {
        list(enfants = data.frame(enfant = 1L, fin = Inf, poids = 1), arret = NA_character_, d03a = FALSE)
      } else {
        .enfants_charge(lignes, survenance[k], function(situation) .limites_charge(vue, unites$version[k], situation, prolongation[k], TRUE),
                        parametres$loi_age_enfant, conventions, vue$bilan$vue$date_arrete)
      }
      motifs <- c(motifs, enf$arret)
      d03a[k] <- enf$d03a && !unites$famille_inconnue[k]
      if (!is.na(p$age_limite$valeur[k]) && unites$famille_inconnue[k]) {
        naissance <- .naissance_conjoint_suppose(vue, unites$id_sinistre[k], survenance[k], parametres$ecart_age_conjoint)
        if (is.na(naissance)) motifs <- c(motifs, "famille_non_determinee")
      } else if (!is.na(p$age_limite$valeur[k]) && !unites$sans_conjoint[k]) {
        if (suivi$cause_conjoint[k] %in% "non_determine") motifs <- c(motifs, "parametre_non_determine")
        if (!is.na(i_conjoint[k])) {
          nc <- .naissance_second_deces(vue, famille, i_conjoint[k], survenance[k], parametres$ecart_age_conjoint)
          naissance <- nc$naissance
          d03a[k] <- d03a[k] || nc$d03a
        }
        if (is.na(naissance)) motifs <- c(motifs, "famille_non_determinee")
      }
    }
    motifs <- motifs[!is.na(motifs)]
    if (length(motifs)) { arret[k] <- .ARRETS_SECOND_DECES[min(match(motifs, .ARRETS_SECOND_DECES))]; next }
    enfants[[k]] <- enf$enfants
    fin[k] <- .fin_second_deces(enf$enfants, survenance[k], p$duree$valeur[k], structure(naissance, class = "Date"),
                                if (unites$sans_conjoint[k] && !unites$famille_inconnue[k]) NA_real_ else p$age_limite$valeur[k],
                                conventions)
  }
  list(arret = arret, fin = fin, enfants = enfants, d03a = d03a, taux_contrat = p$taux$valeur, versement = versement)
}

# Conjoint retenu dont la fin de service d'une rente donne la date du second décès de `suivi` (lignes de
# suivi_conjoint_a_date()), NA pour toute autre source.
.membre_service <- function(suivi) {
  as.character(ifelse(suivi$source_second_deces %in% "fin_service", suivi$id_membre, NA))
}

# Capital dû des dossiers `etats` (population de .population_capital_conjoint(), date_entree_etat : second
# décès T2) et `suivi` alignés (spécification de B6, § 3.3, § 3.5, § 4 et § 8) : montant fixé, un total que ni
# la famille, ni la fin de la garantie, ni le nombre d'enfants ne modifient ; sinon capital d'un versement
# (.capital_second_deces()) x revalorisation contractuelle jusqu'à T2 x nombre d'enfants à charge en T2, 0
# si T2 est postérieure à la fin de la garantie. Rend les colonnes de .capital_dossiers(), plus
# hors_garantie ; fin (Date, NA pour un montant fixé) ; expert : capital non fixé, ou second décès lu hors du
# dossier ou supposé (§ 5.4) ; codes : D07c du dossier, et D10f si la date vient d'une fin de service de rente,
# sous `regle` (§ 3.4, § 3.7). `unites` (NULL : dossiers) : unités sans dossier alignées (.unites_sans_dossier() ;
# spécification de B6b, § 3.4 ; #445), sans montant fixé ; sans ligne d'enfant (enfant_suppose), un droit entier est
# supposé : majorations et, sous `par_enfant`, versements du nombre moyen d'enfants de `famille_ouverture`.
# `membre_service` : colonne de .regle_porteur(), qui suit aussi une date lue d'un autre sinistre (#443).
.capitaux_second_deces <- function(vue, etats, suivi, garantie_capital, parametres, conventions, poste, unites = NULL, famille_ouverture = NULL,
                                   membre_service = .membre_service(suivi)) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  n <- nrow(etats)
  res <- data.frame(capital = etats$montant_en_vigueur, structure = rep(FALSE, n), d03c = rep(FALSE, n), reconstitue = rep(FALSE, n),
                    arret = rep(NA_character_, n), refus = rep(NA_character_, n), refus_ligne = rep(NA_character_, n),
                    refus_valeur = rep(NA_character_, n), refus_college = rep(NA_character_, n), d03a = rep(FALSE, n),
                    hors_garantie = rep(FALSE, n), fin = structure(rep(NA_real_, n), class = "Date"),
                    expert = is.na(etats$montant_en_vigueur) | !(suivi$source_second_deces %in% "second_deces"), stringsAsFactors = FALSE)
  # fin de service par décès des rentes du conjoint (D10f), quand elle donne la date
  fin_service <- which(vv("evenements", "type_evenement") %in% "fin_service" & vv("evenements", "motif") %in% "deces_beneficiaire" &
                         hypothese_vue(vue, "D10f", .REFERENTIEL_RENTE, "evenements", seq_along(vv("evenements", "id_evenement")), poste) %in% "regle")
  membres <- vv("rentes", "id_membre")[apparier_cles(vv("evenements", "id_rente")[fin_service], vv("rentes", "id_rente"))]
  d10f <- !is.na(apparier_cles(membre_service, membres))
  d07c <- is.null(unites) &
    hypothese_vue(vue, "D07c", .REFERENTIEL_RENTE, "dossiers", apparier_cles(etats$id_dossier, vv("dossiers", "id_dossier")), poste) %in% "regle"
  res$codes <- joindre_codes(ifelse(d07c, "D07c", ""), ifelse(d10f, "D10f", ""))
  r <- which(is.na(etats$montant_en_vigueur))
  if (length(r) == 0L) return(res)
  e <- etats[r, , drop = FALSE]
  u <- if (is.null(unites)) .unites_dossiers_conjoint(vue, e) else unites[r, , drop = FALSE]
  g <- .fins_second_deces(vue, u, suivi[r, , drop = FALSE], parametres, conventions, poste, famille_ouverture)
  cap <- .capital_unites_conjoint(vue, u, u$enfant_suppose, garantie_capital, parametres, famille_ouverture, conventions, poste)
  for (i in seq_along(r)) {
    motifs <- c(g$arret[i], cap$arret[i])
    motifs <- motifs[!is.na(motifs)]
    if (length(motifs)) { cap$arret[i] <- .ARRETS_SECOND_DECES[min(match(motifs, .ARRETS_SECOND_DECES))]; cap$capital[i] <- NA_real_; next }
    t2 <- e$date_entree_etat[i]
    res$hors_garantie[r[i]] <- as.numeric(t2) > g$fin[i]
    nombre <- if (res$hors_garantie[r[i]]) 0 else .nombre_enfants_charge(g$enfants[[i]], as.numeric(t2), g$versement[i])
    if (u$enfant_suppose[i] && g$versement[i] == "par_enfant") nombre <- nombre * famille_ouverture$nombre_enfants
    cap$capital[i] <- cap$capital[i] * .revalorisation_contrat(u$survenance[i], t2, g$taux_contrat[i], conventions, vue$bilan$vue$date_arrete) * nombre
  }
  cap$d03a <- cap$d03a | g$d03a
  for (x in names(cap)) res[[x]][r] <- cap[[x]]
  res$fin[r] <- structure(g$fin, class = "Date")
  res
}

# Lignes d'indicateur propres au poste des capitaux dus au second décès, dans l'ordre du § 7.3 de la
# spécification de B6, après R132_3_1 : `dossiers` : unités restituées ; `pop` :
# .population_capital_conjoint() ; `capitaux` : .capitaux_second_deces() des dossiers calculés, dans l'ordre de
# `pop`. contrat_resilie (contrat, sa fin et date du second décès, antérieure ou postérieure à elle) ;
# second_deces_connu_ailleurs (source et date ; `survenance_ecartee` si une date égale
# au premier décès a été écartée, M1425) ; date_second_deces_supposee ; second_deces_hors_garantie (date et fin
# de la garantie), `valeur_retenue` : montant du dossier. second_deces_dossier_clos (§ 3.5) : dossier clos par un
# autre motif que .MOTIFS_CLOS_REGLES, hors population, dont le second décès est connu et n'est pas
# postérieur à la fin de la garantie, ou ne s'y compare pas (dépassement). Avant elle, les lignes de l'IAD
# (.lignes_iad() ; `plein` : montant de chaque dossier calculé, sans la règle du porteur). Second décès lu d'un
# autre sinistre : son identifiant, et une identité non vérifiée, un dépassement (spécification de B6b, § 8.5).
.indicateurs_capitaux_conjoint <- function(vue, garantie, poste, dossiers, pop, capitaux, parametres, conventions, poste_h, plein) {
  ligne <- function(n, regle, valeur_retenue, depassement, detail) {
    .lignes_indicateurs_engagement(n, regle, poste, garantie, NA_real_, valeur_retenue, depassement, detail)
  }
  calcules <- pop$etats$id_dossier[!(pop$etats$etat_dossier %in% "clos")]
  j <- apparier_cles(calcules, dossiers$id_dossier)
  rang <- apparier_cles(calcules, pop$suivi$id_dossier)
  iad <- pop$iad[rang, , drop = FALSE]
  montant <- dossiers$montant[j]
  # dossiers clos, exclus de la population
  k <- which(pop$etats$etat_dossier %in% "clos" & !(pop$etats$motif_cloture %in% .MOTIFS_CLOS_REGLES) & !is.na(pop$suivi$source_second_deces))
  k <- k[order(pop$etats$id_dossier[k], method = "radix")]
  t2 <- pop$suivi$date_second_deces[k]
  if (length(k)) {
    apres <- as.numeric(t2) > .fins_second_deces(vue, .unites_dossiers_conjoint(vue, pop$etats[k, , drop = FALSE]), pop$suivi[k, , drop = FALSE], parametres, conventions, poste_h)$fin
    t2 <- t2[!(apres %in% TRUE)]
    k <- k[!(apres %in% TRUE)]
  }
  rbind(.lignes_second_deces_connu(vue, .unites_dossiers_conjoint(vue, pop$etats[apparier_cles(calcules, pop$etats$id_dossier), , drop = FALSE]),
                                   pop$suivi[rang, , drop = FALSE], iad, capitaux, montant, garantie, poste),
        .lignes_iad(calcules, iad, plein, montant, garantie, poste),
        ligne(length(k), .REGLE_SECOND_DECES_CLOS, NA_real_, TRUE,
              paste0("id_dossier=", pop$etats$id_dossier[k], ";source=", pop$suivi$source_second_deces[k], ";date_second_deces=", format(t2),
                     ";motif_cloture=", pop$etats$motif_cloture[k])))
}

# Lignes communes aux seconds décès connus, avec ou sans dossier (spécification de B6, § 7.3 ; spécification de B6b,
# § 8.5) : `unites` (.unites_dossiers_conjoint(), ou unités sans dossier), `s` leur suivi, `iad` leurs lignes de
# .regle_porteur(), `capitaux` (.capitaux_second_deces()) et `montant` alignés ; ordre des identifiants (octets).
.lignes_second_deces_connu <- function(vue, unites, s, iad, capitaux, montant, garantie, poste) {
  ids <- unites$id_dossier
  o <- order(ids, method = "radix")
  date <- paste0(";date_second_deces=", format(s$date_second_deces))
  lignes <- function(test, regle, detail, depassement = rep(NA, length(ids))) {
    k <- o[test[o] %in% TRUE]
    .lignes_indicateurs_engagement(length(k), regle, poste, garantie, NA_real_, montant[k], depassement[k], paste0("id_dossier=", ids[k], detail[k]))
  }
  resilies <- .contrats_resilies(vue, unites$id_sinistre, unites$version)
  origine <- s$source_second_deces
  rbind(lignes(resilies$resilie, .REGLE_CONTRAT_RESILIE, paste0(resilies$detail, date)),
        lignes(!(origine %in% c("second_deces", "supposee")), .REGLE_SECOND_DECES_AILLEURS,
               paste0(";source=", origine, date, ifelse(s$survenance_ecartee & origine != .SOURCE_AUTRE_EVENEMENT, ";survenance_ecartee", ""), iad$suite),
               ifelse(iad$non_verifiee, TRUE, NA)),
        lignes(origine %in% "supposee", .REGLE_SECOND_DECES_SUPPOSEE, date),
        lignes(capitaux$hors_garantie, .REGLE_SECOND_DECES_HORS_GARANTIE, paste0(date, ";fin_garantie=", format(capitaux$fin))))
}

# Contrat collectif des versions `version` (identifiants) fini entre le premier décès, sinistre `id_sinistre`, et
# l'arrêté (spécification de B6, § 7.3 ; M1412) : list(resilie (logique), detail : contrat et date de fin).
.contrats_resilies <- function(vue, id_sinistre, version) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  contrat <- vv("garanties_souscrites", "id_contrat")[apparier_cles(version, vv("garanties_souscrites", "id_garantie_souscrite"))]
  ic <- apparier_cles(contrat, vv("contrats", "id_contrat"))
  fin <- as.numeric(vv("contrats", "date_fin"))[ic]
  survenance <- as.numeric(vv("sinistres", "date_survenance"))[apparier_cles(id_sinistre, vv("sinistres", "id_sinistre"))]
  list(resilie = (startsWith(as.character(vv("contrats", "nature_contrat"))[ic], "collectif") & fin >= survenance &
                    fin <= as.numeric(vue$bilan$vue$date_arrete)) %in% TRUE,
       detail = paste0(";id_contrat=", contrat, ";date_fin=", format(structure(fin, class = "Date"))))
}

# Lignes R132_3_1 `lignes` d'une revalorisation qui part du second décès : mention d'une lecture par
# interprétation pour une institution de prévoyance ou une mutuelle (spécification de B6, § 7.3 ; M1411).
.mention_second_deces <- function(lignes, organisme) {
  if (nrow(lignes) && organisme %in% c("institution_prevoyance", "mutuelle")) {
    lignes$detail <- paste0(lignes$detail, ";depart_second_deces_par_interpretation")
  }
  lignes
}

# Lignes R132_3_1 du poste `poste` (spécification de B6, § 7.3 ; spécification de B6b, § 8.5) : une par année civile
# employée par la revalorisation légale (.indicateurs_legale()), de la plus ancienne des `dates` de flux antérieurs à
# l'arrêté jusqu'à lui, et par `annees` ; .indicateurs_vides() sans aucune. Lue par .indicateurs_second_deces() et par le coût des
# tardifs (.cout_moyen_second_deces()).
.indicateurs_legale_second_deces <- function(vue, plan, tables, garantie, poste, dates, annees = integer(0)) {
  a <- vue$bilan$vue$date_arrete
  d <- as.numeric(dates)
  if (length(d)) annees <- c(annees, .parts_annuelles(structure(min(d), class = "Date"), a, "exact_exact")$annee)
  .mention_second_deces(.indicateurs_legale(vue, plan, tables, garantie, poste, annees),
                        as.character(valeurs_vue(vue, "extraction", "type_organisme"))[1L])
}

# Loi du conjoint déclarée au plan, aux tables résolues `tables` : list(usage, table, hors_axes, surmortalite), ou une
# par sexe, list(F, M), si elle est déclarée ainsi.
.loi_conjoint <- function(plan, tables) {
  entree <- plan$tables[[USAGE_MORTALITE_CONJOINT]]
  loi_de <- function(suffixe, x) {
    list(usage = USAGE_MORTALITE_CONJOINT, table = tables[[paste0(USAGE_MORTALITE_CONJOINT, suffixe)]], hors_axes = x$hors_axes,
         surmortalite = x$surmortalite)
  }
  if (identical(names(entree), c("F", "M"))) list(F = loi_de("/F", entree$F), M = loi_de("/M", entree$M)) else loi_de("", entree)
}

# Arrêt publié (spécification de B6, § 7.1) parmi des arrêts d'identifiants `ids` et de motifs `motifs` : plus petit
# identifiant (octets), son premier motif de .ARRETS_SECOND_DECES ; NULL sans arrêt.
.premier_arret <- function(ids, motifs) {
  if (length(ids) == 0L) return(NULL)
  j <- order(ids, match(motifs, .ARRETS_SECOND_DECES), method = "radix")[1L]
  list(id = ids[j], motif = motifs[j])
}

.engagement_conjoint <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  methode <- plan$postes[[garantie]][[poste]]$methode
  en_cours <- identical(methode, METHODES_DECES_CONJOINT[1L])
  p1 <- .poste_methode(catalogue, garantie, METHODES_DECES_CONJOINT[1L])
  p2 <- .poste_methode(catalogue, garantie, METHODES_DECES_CONJOINT[2L])
  par <- plan$postes[[garantie]][[p1]]$parametres
  garantie_capital <- garantie_capital_conjoint(catalogue, garantie)
  statut_methode <- statut_methode_catalogue(catalogue, garantie, poste, "", methode)
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  a <- vue$bilan$vue$date_arrete
  conv <- plan$conventions
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  expose <- integer(0)
  arreter <- function(motif, identifiant) {
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_, methode,
                    statut_methode, NA_character_, motif)
    attr(cel, "identifiant_arret") <- identifiant
    if (length(expose)) attr(cel, "refus_ligne") <- expose
    list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = .indicateurs_vides())
  }
  # arrêts du bilan : retour avant toute lecture des unités si une table qui décide de leur population est
  # refusée (exposition : toute ligne candidate), après l'évaluation des lignes lues par unité sinon
  cle_poste <- paste(garantie, poste, sep = "/")
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  motif_bilan <- pa_tout$postes$motif_arret[pa_tout$postes$garantie == garantie & pa_tout$postes$poste == poste]
  arret_bilan <- length(motif_bilan) == 1L && !is.na(motif_bilan)
  if (arret_bilan && arret_bilan_population(catalogue, vue$bilan, plan$postes, garantie, poste, .TABLES_POPULATION_CONJOINT)) {
    expose <- which(vapply(pa_tout$candidats, function(x) any(x == cle_poste), NA))
    return(arreter(motif_bilan, NA_character_))
  }
  # unités possibles et lignes qu'elles lisent
  entree <- plan$tables[[USAGE_MORTALITE_CONJOINT]]
  par_sexe <- identical(names(entree), c("F", "M"))
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  x_u <- .unites_conjoint(vue, plan, catalogue, garantie, FALSE, par_sexe, lues)
  u <- x_u$unites
  etats <- x_u$etats
  groupe <- x_u$groupe
  lectures <- x_u$lignes_lues
  dos_id <- vv("dossiers", "id_dossier")
  n <- nrow(u)
  loi <- .loi_conjoint(plan, tables)
  # arrêts du bilan, garantie invisible, lignes refusées lues par une unité (§ 7.1, point 1)
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  expose <- .exposition_refus_ligne(vue, catalogue, plan, pa_tout, garantie, poste, u$id_dossier, lectures, listees)
  if (arret_bilan) return(arreter(motif_bilan, NA_character_))
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", n, lectures, u$id_dossier, listees)
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  if (any(groupe == "code_refuse")) stop("erreur interne de provie : .engagement_conjoint() : dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9", call. = FALSE)
  # règle du porteur (IAD et décès d'un même assuré), calcul, puis arrêts par unité (§ 7.1, point 2)
  x_u <- .regle_porteur(vue, plan, catalogue, garantie, x_u, par, p1)
  suivi <- x_u$suivi
  groupe <- x_u$groupe
  iad <- x_u$iad
  frais <- plan$frais[[garantie]]
  k_c <- which(groupe == "en_cours")
  calc <- .second_deces_calcul(vue, .unites_dossiers_conjoint(vue, etats[k_c, , drop = FALSE]), suivi[k_c, , drop = FALSE],
                               garantie_capital, loi, par,
                               plan$taux[[garantie]][[p1]][[.REFERENTIEL_RENTE]],
                               list(apres = frais[[p1]][[.REFERENTIEL_RENTE]]$taux_chargement_gestion,
                                    avant = frais[[p2]][[.REFERENTIEL_RENTE]]$taux_chargement_psap),
                               .revalorisation_plan(plan), conv, p1)
  x <- calc$dossiers
  arret <- ifelse(groupe == "non_determine", "parametre_non_determine", iad$arret)
  arret[k_c] <- .ARRETS_SECOND_DECES[pmin(match(x$arret, .ARRETS_SECOND_DECES), match(iad$arret[k_c], .ARRETS_SECOND_DECES), na.rm = TRUE)]
  j <- which(!is.na(arret))
  premier <- .premier_arret(c(u$id_dossier[j], x_u$arrets_unites$id), c(arret[j], x_u$arrets_unites$motif))
  if (!is.null(premier)) return(arreter(premier$motif, premier$id))
  # refus de lecture différés (§ 7.1, point 3), puis R3 de D03c
  .refuser_lecture_d03c(x, p1)
  membre <- u$membre[k_c]
  .refuser_sexe_manquant(membre[x$refus_d03b %in% "declaration_manquante"], p1)
  .refuser_cle_d03b(membre[x$refus_d03b %in% "plan_incomplet"], p1)
  calcule <- is.na(x$cause_nulle)
  if (en_cours) .refuser_tarif_manquant(u$version[k_c][calcule & x$d03h_manquant], p1)
  if (x_u$sans_effet) refuser_iad_absente(vue, "engagement", chemin_iad_conjoint(catalogue, garantie))
  valeur <- if (en_cours) x$valeur_apres else x$valeur_avant
  # un taux du tarif manquant est un refus du premier poste seul : la part antérieure ne le lit pas
  .refuser_debordement_d03c(x$id_dossier, grepl("D03c", x$codes, fixed = TRUE), x$capital, valeur, poste = p1)
  if (any(!is.finite(valeur)) || any(!is.finite(x$capital[calcule]))) return(arreter("montant_non_fini", NA_character_))
  # unités du poste, codes (S1, S2, D07c), statut
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, p1, "engagement", n, lectures)
  ev_decide <- !vue$retenu$evenements | vv("evenements", "type_evenement") %in% c("cloture_dossier", "reouverture_dossier")
  lecture_clos <- lecture_unites("evenements", "id_dossier", u$id_dossier, lues = lues("evenements"), admises = ev_decide)
  clos_h <- groupe == "clos" & nzchar(hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, p1, "engagement", n, list(lecture_clos)))
  # poids de la règle du porteur, `plein` : part du poste sans elle
  poids <- iad$poids[k_c]
  plein <- valeur
  valeur <- valeur * poids
  montant <- rep(0, n)
  montant[k_c] <- valeur
  codes <- rep("", n)
  codes[k_c] <- if (en_cours) x$codes_apres else x$codes
  exact <- rep(FALSE, n)
  exact[k_c] <- en_cours & x$statut_apres == "exact" & poids == 1
  d07c <- hypothese_vue(vue, "D07c", .REFERENTIEL_RENTE, "dossiers", apparier_cles(u$id_dossier, dos_id), p1) %in% "regle"
  codes <- joindre_codes(codes, s2, ifelse(d07c, "D07c", ""))
  retenu <- rep(FALSE, n)
  retenu[k_c] <- if (en_cours) TRUE else x$unite_avant
  if (en_cours) retenu[clos_h] <- TRUE
  j <- which(retenu)
  j <- j[order(u$id_dossier[j], method = "radix")]
  nu <- length(j)
  statut <- ifelse(exact[j] & !nzchar(s2[j]) & !d07c[j], "exact", "jugement_expert")
  somme <- somme_montants(montant[j])
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  e <- etats[j, , drop = FALSE]
  dossiers <- data.frame(id_dossier = u$id_dossier[j], id_sinistre = u$id_sinistre[j], garantie = rep(garantie, nu),
                         referentiel = rep(.REFERENTIEL_RENTE, nu), poste = rep(poste, nu), etat = e$etat,
                         date_entree_etat = e$date_entree_etat, montant = montant[j], methode = rep(methode, nu),
                         statut_resultat = as.character(statut), hypotheses_defaut = codes[j], stringsAsFactors = FALSE)[COLONNES_DOSSIERS]
  rang <- rep(NA_integer_, n)
  rang[k_c] <- seq_along(k_c)
  rang <- rang[j]
  part <- if (en_cours) calc$echeanciers$apres else calc$echeanciers$avant
  ponderes <- which(poids != 1 & !vapply(part, is.null, NA))
  part[ponderes] <- lapply(ponderes, function(k) .ponderer_lignes(part[[k]], poids[k]))
  ech <- do.call(rbind, part[rang[!is.na(rang)]])
  echeanciers <- .echeancier_vide()
  if (!is.null(ech) && nrow(ech)) {
    ne <- nrow(ech)
    echeanciers <- data.frame(cle = ech$cle, garantie = rep(garantie, ne), referentiel = rep(.REFERENTIEL_RENTE, ne),
                              poste = rep(poste, ne), date = ech$date, etat = ech$etat, type_flux = ech$type_flux, flux = ech$flux,
                              probabilite = ech$probabilite, actualisation = ech$actualisation,
                              valeur_actuelle = ech$valeur_actuelle, stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
  }
  indicateurs <- .indicateurs_second_deces(vue, plan, tables, garantie, poste, en_cours, u[k_c, , drop = FALSE], x, valeur, loi,
                                           calc$lois_lues, ech, iad[k_c, , drop = FALSE], plein, plan$taux[[garantie]][[p1]][[.REFERENTIEL_RENTE]],
                                           if (en_cours) {
                                             .lignes_indicateurs_engagement(1L, .REGLE_LIMITES_SECOND_DECES, poste, garantie, NA_real_, NA_real_, NA,
                                                                            .LIMITES_SECOND_DECES)
                                           })
  indicateurs <- rbind(indicateurs, .indicateurs_membre_assure(vue, poste, garantie, dossiers$id_dossier, dossiers$id_sinistre, u$membre[j]))
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nu, methode, statut_methode,
                  statut_le_plus_faible(dossiers$statut_resultat), NA_character_)
  if (length(expose)) attr(cel, "refus_ligne") <- expose
  rownames(dossiers) <- NULL
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs)
}

# Indicateurs d'un poste calculé, dans l'ordre du § 7.3 de la spécification de B6 : `u` et `x`, unités du
# groupe en_cours et leurs résultats (.second_deces_calcul()$dossiers), alignés ; `valeur` : montant de la
# part du poste ; `loi` : loi du conjoint, ou une par sexe ; `lois_lues` ; `ech` : échéancier de la part.
# Engagements en cours (`en_cours`) : tarif_vie et A132_1 par version valorisée (.indicateurs_tarif_maintien()),
# mortalite_corrigee par table si le coefficient diffère de 1 (dépassement si la table est homologuée :
# corrigée, elle ne l'est plus à la lettre ; NA pour tout autre statut), puis lignes par dossier ; seconds décès
# non connus : R132_3_1 par année de la revalorisation légale employée. Les deux : contrat_resilie (contrat
# collectif fini entre le premier décès et l'arrêté), hors_axes_derniere_valeur (aux
# âges que lit la part du poste). Avant `suite`, les lignes de l'IAD (.lignes_iad() ; `iad` : lignes de
# .regle_porteur() ; `plein` : part du poste sans la règle du porteur) et, engagements en cours, les dossiers
# gardés dont un autre sinistre date le décès d'une autre personne (spécification de B6b, § 8.5). Les lignes
# de `suite` (data.frame, NULL : aucune), propres au poste, les suivent, même sans unité. `taux` : taux déclaré des deux
# premiers postes ; `annees` : autres années de la revalorisation légale employées (R132_3_1). Lue aussi par les
# dossiers à ouvrir (.engagement_a_ouvrir() ; spécification de B6b, § 8.5) : `en_cours`, leur premier poste.
.indicateurs_second_deces <- function(vue, plan, tables, garantie, poste, en_cours, u, x, valeur, loi, lois_lues, ech, iad, plein, taux, suite = NULL,
                                      annees = integer(0)) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  gs <- "garanties_souscrites"
  ig <- apparier_cles(u$version, vv(gs, "id_garantie_souscrite"))
  o <- order(u$id_dossier, method = "radix")
  calcule <- is.na(x$cause_nulle)
  ligne <- function(k, regle, valeur_regle, valeur_retenue, depassement, detail) {
    .lignes_indicateurs_engagement(length(k), regle, poste, garantie, valeur_regle, valeur_retenue, depassement, detail)
  }
  unite <- function(k) paste0("id_dossier=", u$id_dossier[k])
  concerne <- function(test) o[test[o] %in% TRUE]
  ind <- list()
  if (en_cours) {
    j <- concerne(calcule)
    vers <- j[!duplicated(u$version[j])]
    vers <- vers[order(u$version[vers], method = "radix")]
    if (length(vers)) {
      retenu <- if (identical(taux, "taux_tarif")) x$tarif[vers] else rep(as.double(taux), length(vers))
      ind <- c(ind, list(.indicateurs_tarif_maintien(vue, plan, tables, garantie, poste,
                                                     data.frame(ig = ig[vers], tarif = x$tarif[vers], d03h = x$d03h[vers], retenu = retenu))))
    }
    par_sexe <- is.null(loi$usage)
    for (s in if (par_sexe) c("F", "M") else "") {
      l <- if (par_sexe) loi[[s]] else loi
      kappa <- l$surmortalite$conjoint_survivant
      if (kappa != 1) {
        ind <- c(ind, list(ligne(1L, .REGLE_MORTALITE_CORRIGEE, 1, kappa, if (l$table$statut == "homologuee") TRUE else NA,
                                 paste0("usage=", l$usage, ";identifiant=", l$table$identifiant, if (par_sexe) paste0(";sexe=", s)))))
      }
    }
  } else {
    ind <- c(ind, list(.indicateurs_legale_second_deces(vue, plan, tables, garantie, poste, ech$date, annees)))
  }
  # contrat collectif fini entre le premier décès et l'arrêté (M1412)
  resilies <- .contrats_resilies(vue, u$id_sinistre, u$version)
  dans_poste <- if (en_cours) rep(TRUE, nrow(u)) else x$unite_avant
  fini <- concerne(dans_poste & resilies$resilie)
  ind <- c(ind, list(ligne(fini, .REGLE_CONTRAT_RESILIE, NA_real_, valeur[fini], NA, paste0(unite(fini), resilies$detail[fini]))))
  d <- which(dans_poste)
  lignes_iad <- .lignes_iad(u$id_dossier[d], iad[d, , drop = FALSE], plein[d], valeur[d], garantie, poste)
  if (!en_cours) ind <- c(ind, list(lignes_iad))
  if (en_cours) {
    personne <- concerne(!is.na(iad$autre))
    sans_terme <- concerne(x$terme_non_borne)
    remariage <- concerne(calcule & vv(gs, "non_remariage")[ig])
    simultane <- concerne(x$cause_nulle == "simultane")
    sans_conjoint <- concerne(x$cause_nulle %in% c("non_vise", "decede_avant"))
    sans_enfant <- concerne(x$sans_enfant)
    nr <- .enfants_non_rattaches(vue, u, concerne(calcule), plan$conventions)
    ind <- c(ind, list(
      ligne(sans_terme, .REGLE_TERME_NON_BORNE, NA_real_, valeur[sans_terme], NA, unite(sans_terme)),
      ligne(if (length(remariage)) 1L, .REGLE_REMARIAGE_IGNORE, NA_real_, length(remariage), NA, "remariage=ignore"),
      ligne(simultane, .REGLE_DECES_SIMULTANE, NA_real_, 0, NA, unite(simultane)),
      ligne(sans_conjoint, .REGLE_SANS_CONJOINT, NA_real_, 0, NA, paste0(unite(sans_conjoint), ";cause=", x$cause_nulle[sans_conjoint])),
      # ligne ajoutée à la liste visée (§ 7.3) : aucun enfant vivant au premier décès
      ligne(sans_enfant, .REGLE_SANS_ENFANT, NA_real_, 0, NA, unite(sans_enfant)),
      ligne(nr$k, .REGLE_ENFANT_NON_RATTACHE, NA_real_, NA_real_, TRUE, paste0(unite(nr$k), ";id_membre=", nr$membre)),
      lignes_iad,
      ligne(personne, .REGLE_AUTRE_PERSONNE, NA_real_, valeur[personne], TRUE, paste0(unite(personne), iad$autre[personne]))))
  }
  ind <- c(ind, list(suite))
  for (k in o[dans_poste[o]]) {
    l <- lois_lues[[k]]
    l <- if (en_cours) l$apres else l$avant
    if (!is.null(l)) ind <- c(ind, list(indicateur_hors_axes(l$table, l$points, l$valeurs, l$usage, "id_dossier", u$id_dossier[k], poste, garantie)))
  }
  res <- do.call(rbind, c(list(.indicateurs_vides()), ind))
  rownames(res) <- NULL
  res
}

# Enfants de l'assuré décédé qui pourraient prolonger la garantie d'un dossier sans être rattachés à son
# sinistre (spécification de B6, § 5.1) : lignes de famille de lien enfant de l'assuré, non exclues, d'un
# autre sinistre ou d'aucun, sans décès connu à l'arrêté, sous leur limite à l'arrêté (.limites_charge(),
# .date_limite_age() ; naissance ou limite inconnue : retenue). `k` : rangs dans `u` des dossiers lus. Rend
# list(k, membre), une valeur par couple (dossier, enfant), triés.
.enfants_non_rattaches <- function(vue, u, k, conventions) {
  vv <- function(c1) valeurs_vue(vue, "famille", c1)
  a <- as.numeric(vue$bilan$vue$date_arrete)
  enfant <- which(vv("lien") %in% "enfant" & !vue$exclu$engagement$famille & !((as.numeric(vv("date_deces")) <= a) %in% TRUE))
  ph <- valeurs_vue(vue, "garanties_souscrites", "prolongation_handicap")[
    apparier_cles(u$version, valeurs_vue(vue, "garanties_souscrites", "id_garantie_souscrite"))]
  res <- lapply(k, function(i) {
    f <- enfant[!is.na(apparier_cles(vv("id_assure")[enfant], u$assure[i])) & is.na(apparier_cles(vv("id_sinistre")[enfant], u$id_sinistre[i]))]
    sous <- vapply(f, function(j) {
      l <- .limites_charge(vue, u$version[i], vv("situation")[j], ph[i], TRUE)
      if (l$arret || l$etat == "handicap" || .limite_age_excessive(l$limite, conventions) || is.na(vv("date_naissance")[j])) return(TRUE)
      .date_limite_age(vv("date_naissance")[j], l$limite, conventions) > a
    }, NA)
    sort(as.character(vv("id_membre")[f[sous]]), method = "radix")
  })
  list(k = rep(k, lengths(res)), membre = as.character(unlist(res)))
}

# --- Dossiers à ouvrir du capital dû au second décès (spécification de B6b, § 1 à § 6 et § 8.5 ; #445) ---

# Causes des lignes dossiers_potentiels, en plus de celles de .MOTIFS_OUVERTURE et de .CAUSE_NON_OUVERT_INDETERMINE.
.CAUSE_SECOND_DECES_CONNU <- "second_deces_connu"
.CAUSE_DROIT_AILLEURS <- "droit_porte_ailleurs"
.REGLE_SANS_DOSSIER_DECES <- "ouverture_sans_dossier_deces"
# Défaut dont le traitement déclaré décide de la valorisation d'une unité, par situation (§ 1.3).
.MOTIFS_OUVERTURE <- c(instruction_absente = "D13", dossier_non_ouvert = "D14")

# Valeur déclarée au plan pour le défaut `motif` en comptes sociaux : pour `poste`, à défaut pour `tous` ; NA sans elle.
.traitement_declare <- function(plan, motif, poste) {
  lue <- function(p) {
    unlist(lapply(plan$donnees$hypotheses, function(h) if (h$motif == motif && h$referentiel == .REFERENTIEL_RENTE && h$poste == p) h$valeur))
  }
  c(lue(poste), lue("tous"), NA_character_)[1L]
}

# Famille d'un dossier que l'on suppose ouvert (§ 3.3) : paramètre famille_ouverture du champ famille_inconnue.
.famille_ouverture_plan <- function(plan, catalogue, garantie) {
  p <- .poste_methode(catalogue, garantie, METHODES_OUVERTURE_CONJOINT[["famille_inconnue"]])
  plan$postes[[garantie]][[p]]$famille_inconnue$parametres$famille_ouverture
}

# Unités sans dossier de la garantie (§ 1), avant la règle du porteur : unites_a_ouvrir() de `donnees` (seules celles des
# assurés `assures`, NULL : toutes), plus :
#   sans_conjoint : unité non instruite sans conjoint retenu, qui lit un second décès d'un autre sinistre (§ 5.6, « Qui
#     lit », `0.1.19`) ; connu : second décès connu (sources de suivi_conjoint_a_date()) ; famille_inconnue : instruction pendante ou absente,
#     et famille qui ne remplit pas la condition de D14 ; enfant_suppose : second décès connu, aucune ligne d'enfant ;
#     instruit : majorations du capital selon la famille réelle ;
#   motif : D13 ou D14, "" ; traitement : valeur déclarée au plan pour le poste, ou `tous`, en comptes sociaux ;
#   groupe : sans_droit (hors population) ; comptee (`signalement`) ; non_declaree (refus différé) ; non_determine
#     (deux versions en vigueur du même contrat et du même collège : garde défensive, le bilan refusant la table des
#     garanties souscrites pour chevauchement ; survenance inconnue ; second décès de date inconnue ou antérieure au
#     premier) ; capitaux_dus (second décès connu) ; en_cours.
# Rend list(unites, suivi : lignes alignées de suivi_conjoint_a_date()).
.unites_sans_dossier <- function(vue, plan, catalogue, garantie, assures = NULL) {
  o <- unites_a_ouvrir(vue, "engagement", assures)
  s <- suivi_conjoint_a_date(vue, "engagement", o)
  s <- s[nrow(s) - nrow(o) + seq_len(nrow(o)), , drop = FALSE]
  poste <- .poste_methode(catalogue, garantie, METHODES_OUVERTURE_CONJOINT[["famille_connue"]])
  o$motif <- unname(.MOTIFS_OUVERTURE[o$situation])
  o$motif[is.na(o$motif)] <- ""
  o$traitement <- vapply(o$motif, function(m) .traitement_declare(plan, m, poste), "", USE.NAMES = FALSE)
  # survenance inconnue : ni second décès ni famille ne se jugent, l'unité arrête
  o$connu <- !is.na(s$source_second_deces) & !is.na(o$survenance)
  o$famille_inconnue <- !o$connu & o$situation %in% c("instruction_pendante", "instruction_absente") & !(o$verdict %in% TRUE)
  o$enfant_suppose <- o$connu & !o$enfants
  o$instruit <- !(o$famille_inconnue | o$enfant_suppose)
  o$sans_conjoint <- !o$connu & o$situation %in% c("instruction_pendante", "instruction_absente") & is.na(s$id_membre)
  o$groupe <- .groupes_ouverture(o, as.numeric(s$date_second_deces))
  list(unites = o, suivi = s)
}

# Groupe de chaque unité `o` de .unites_sans_dossier(), de second décès `t2` (jours, NA) ; le dernier qui s'applique.
.groupes_ouverture <- function(o, t2) {
  groupe <- rep("en_cours", nrow(o))
  groupe[o$connu] <- "capitaux_dus"
  groupe[o$versions > 1L | is.na(o$survenance) | (o$connu & !((t2 >= as.numeric(o$survenance)) %in% TRUE))] <- "non_determine"
  groupe[nzchar(o$motif) & is.na(o$traitement)] <- "non_declaree"
  groupe[o$traitement %in% "signalement"] <- "comptee"
  groupe[o$situation == "sans_droit"] <- "sans_droit"
  groupe
}

# Lignes dossiers_potentiels du premier poste (§ 8.5) : unités `o` de .unites_sans_dossier(), après la règle du porteur, que
# le poste ne valorise pas ; une ligne par cause non nulle, dans cet ordre : instruction_absente, dossier_non_ouvert,
# .CAUSE_NON_OUVERT_INDETERMINE (famille non déterminée), .CAUSE_SECOND_DECES_CONNU, comptées sous `signalement` ;
# .CAUSE_DROIT_AILLEURS, écartées par la règle du porteur. Puis .REGLE_SANS_DOSSIER_DECES : nombre d'unités valorisées
# dont le contrat n'a pas de dossier de la garantie du capital (recouvrement avec les tardifs, § 8.6), s'il n'est pas nul.
.indicateurs_dossiers_potentiels <- function(o, garantie, poste) {
  cause <- ifelse(o$groupe == "ecartee", .CAUSE_DROIT_AILLEURS, ifelse(o$connu, .CAUSE_SECOND_DECES_CONNU,
    ifelse(o$situation == "dossier_non_ouvert" & is.na(o$verdict), .CAUSE_NON_OUVERT_INDETERMINE, o$situation)))
  causes <- c(names(.MOTIFS_OUVERTURE), .CAUSE_NON_OUVERT_INDETERMINE, .CAUSE_SECOND_DECES_CONNU, .CAUSE_DROIT_AILLEURS)
  nombre <- vapply(causes, function(x) sum(cause == x & o$groupe %in% c("comptee", "ecartee")), 0L)
  nombre <- nombre[nombre > 0L]
  sans <- sum(o$groupe %in% c("en_cours", "capitaux_dus") & !o$dossier_deces)
  un <- as.integer(sans > 0L)
  rbind(.lignes_indicateurs_engagement(length(nombre), .REGLE_DOSSIERS_POTENTIELS, poste, garantie, NA_real_, nombre, TRUE,
                                       paste0("cause=", names(nombre), ";non_valorises", recycle0 = TRUE)),
        .lignes_indicateurs_engagement(un, .REGLE_SANS_DOSSIER_DECES, poste, garantie, NA_real_, rep(sans, un), NA,
                                       "contrat_sans_dossier_deces"))
}

# Branche des méthodes de METHODES_OUVERTURE_CONJOINT (spécification de B6b ; #445 ; ADR 0014, point 31) : décès couverts
# sans dossier de la garantie, un poste à champs (engagements : second décès postérieur à l'arrêté) et un poste sans champ
# (second décès survenu, connu ou non), deux parts d'un seul calcul, celui des dossiers : .second_deces_calcul() et, pour
# un second décès connu, .capitaux_second_deces() et capital_deces_dossier() sous la méthode du poste des capitaux dus.
# Paramètres, hypothèses et taux du poste des engagements en cours ; chargement de gestion du premier poste, chargement
# PSAP du second. Population : .unites_sans_dossier(), puis .regle_porteur(). Poids d'une unité : r (règle du porteur), et,
# famille inconnue, x probabilité d'ouverture (probabilite_ouverture_conjoint()) x valeur déclarée de D13. Ordre des arrêts
# et des refus : .engagement_conjoint() ; une unité à second décès connu n'arrête que le second poste, sauf par la
# règle du porteur ; puis R2 de D13 et de D14 non déclarés. Unités du premier poste : toutes celles sans second décès
# connu, à 0 compris ; du second : celles dont la dernière information précède la plus proche de l'arrêté et de la fin
# de la garantie, et les seconds décès connus. Statut : jugement_expert, sauf une famille connue du premier poste sans
# hypothèse, de statut celui du calcul. Rend list(cellules, dossiers, echeanciers, indicateurs, unites_sans_dossier : clés
# de toutes les unités valorisées, les mêmes dans les deux postes).
.engagement_a_ouvrir <- function(vue, plan, tables, catalogue, garantie, poste) {
  if (!inherits(vue, "vue_provie")) stop("calculer_engagement() : `vue` doit \u00eatre un objet vue_provie", call. = FALSE)
  po1 <- .poste_methode(catalogue, garantie, METHODES_OUVERTURE_CONJOINT[["famille_connue"]])
  po2 <- .poste_methode(catalogue, garantie, METHODES_OUVERTURE_CONJOINT[["seconds_deces"]])
  premier_poste <- identical(poste, po1)
  p1 <- .poste_methode(catalogue, garantie, METHODES_DECES_CONJOINT[1L])
  p3 <- .poste_methode(catalogue, garantie, "capital_dossier")
  par <- plan$postes[[garantie]][[p1]]$parametres
  ouverture <- .famille_ouverture_plan(plan, catalogue, garantie)
  garantie_capital <- garantie_capital_conjoint(catalogue, garantie)
  dc <- plan$postes[[garantie]][[poste]]
  champs_cat <- if (premier_poste) setdiff(names(METHODES_OUVERTURE_CONJOINT), "seconds_deces") else ""
  methode_champ <- function(ch) if (nzchar(ch)) dc[[ch]]$methode else dc$methode
  ligne_cat <- catalogue$postes[catalogue$postes$code_garantie == garantie & catalogue$postes$poste == poste, , drop = FALSE]
  a <- vue$bilan$vue$date_arrete
  conv <- plan$conventions
  expose <- integer(0)
  arreter <- function(motif, identifiant) {
    mc <- .methode_cellule(catalogue, garantie, poste, champs_cat, methode_champ)
    cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, NA_real_, NA_integer_, mc$methode, mc$statut,
                    NA_character_, motif)
    attr(cel, "identifiant_arret") <- identifiant
    if (length(expose)) attr(cel, "refus_ligne") <- expose
    list(cellules = cel, dossiers = .dossiers_vides(), echeanciers = .echeancier_vide(), indicateurs = .indicateurs_vides())
  }
  # arrêts du bilan, garantie invisible, lignes refusées lues par une unité : ordre d'.engagement_conjoint()
  cle_poste <- paste(garantie, poste, sep = "/")
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  motif_bilan <- pa_tout$postes$motif_arret[pa_tout$postes$garantie == garantie & pa_tout$postes$poste == poste]
  arret_bilan <- length(motif_bilan) == 1L && !is.na(motif_bilan)
  if (arret_bilan && arret_bilan_population(catalogue, vue$bilan, plan$postes, garantie, poste, .TABLES_POPULATION_OUVERTURE)) {
    expose <- which(vapply(pa_tout$candidats, function(x) any(x == cle_poste), NA))
    return(arreter(motif_bilan, NA_character_))
  }
  loi <- .loi_conjoint(plan, tables)
  lues <- function(t) colonnes_lues(catalogue, garantie, poste, t, parties_ligne())
  x_u <- .unites_conjoint(vue, plan, catalogue, garantie, FALSE, is.null(loi$usage), lues, TRUE)
  lectures <- x_u$lignes_lues
  ids <- x_u$ids
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  expose <- .exposition_refus_ligne(vue, catalogue, plan, pa_tout, garantie, poste, ids, lectures, listees, .TABLES_POPULATION_OUVERTURE)
  if (arret_bilan) return(arreter(motif_bilan, NA_character_))
  invisibles <- dossiers_garantie_invisible(vue, "engagement")
  if (length(invisibles)) return(arreter("parametre_non_determine", invisibles[1L]))
  ar <- arret_refus_ligne(vue, pa_tout, cle_poste, "engagement", length(ids), lectures, ids, listees)
  if (length(ar$lignes)) return(arreter(ar$motif, ar$identifiant))
  # codes S2 des unités, dont les lignes lues suivent celles des dossiers
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, p1, "engagement", length(ids), lectures)
  nd <- nrow(x_u$unites)
  s2 <- s2[nd + apparier_cles(x_u$ouvrir$id_dossier, ids[seq_along(ids) > nd])]
  s2[is.na(s2)] <- ""
  # règle du porteur, puis unités valorisées : sans second décès connu (k_c), à second décès connu (k_s)
  x_u <- .regle_porteur(vue, plan, catalogue, garantie, x_u, par, p1)
  o <- x_u$ouvrir
  suivi <- x_u$suivi_ouvrir
  iad <- x_u$iad_ouvrir
  k_c <- which(o$groupe == "en_cours")
  k_s <- if (premier_poste) integer(0) else which(o$groupe == "capitaux_dus")
  frais <- lapply(plan$frais[[garantie]], `[[`, .REFERENTIEL_RENTE)
  taux <- plan$taux[[garantie]][[p1]][[.REFERENTIEL_RENTE]]
  psap <- frais[[po2]]$taux_chargement_psap
  calc <- .second_deces_calcul(vue, o[k_c, , drop = FALSE], suivi[k_c, , drop = FALSE], garantie_capital, loi, par, taux,
                               list(apres = frais[[po1]]$taux_chargement_gestion, avant = psap), .revalorisation_plan(plan), conv, p1, ouverture)
  x <- calc$dossiers
  # poids hors de la règle du porteur : famille inconnue, probabilité d'ouverture et valeur de D13
  inconnue <- o$famille_inconnue[k_c]
  p_ouverture <- probabilite_ouverture_conjoint(vue, o$id_sinistre[k_c], o$survenance[k_c],
                                                lien_ouverture(catalogue, plan, garantie, .REFERENTIEL_RENTE)$probabilite_ouverture, conv$age)
  p_d13 <- rep(1, length(k_c))
  d13 <- o$motif[k_c] == "D13"
  p_d13[d13] <- as.numeric(o$traitement[k_c[d13]])
  p_ouverture <- ifelse(inconnue, p_ouverture * p_d13, 1)
  poids <- iad$poids[k_c] * p_ouverture
  # arrêts par unité
  arret <- iad$arret
  arreter_unites <- function(k, motifs) {
    arret[k] <<- .ARRETS_SECOND_DECES[pmin(match(arret[k], .ARRETS_SECOND_DECES), match(motifs, .ARRETS_SECOND_DECES), na.rm = TRUE)]
  }
  k <- which(o$groupe == "non_determine" & !(premier_poste & o$connu))
  arreter_unites(k, rep("parametre_non_determine", length(k)))
  arreter_unites(k_c, x$arret)
  arreter_unites(k_c, ifelse(is.na(p_ouverture), "famille_non_determinee", NA_character_))
  capitaux <- NULL
  if (length(k_s)) {
    etats_s <- data.frame(o[k_s, c("id_dossier", "id_sinistre", "instruit")], etat_dossier = "capital_du", etat = "conjoint_decede",
                          montant_en_vigueur = NA_real_, date_entree_etat = suivi$date_second_deces[k_s], row.names = NULL, stringsAsFactors = FALSE)
    capitaux <- .capitaux_second_deces(vue, etats_s, suivi[k_s, , drop = FALSE], garantie_capital, par, conv, p1, o[k_s, , drop = FALSE], ouverture,
                                       iad$membre_service[k_s])
    arreter_unites(k_s, capitaux$arret)
  }
  j <- which(!is.na(arret))
  premier <- .premier_arret(c(o$id_dossier[j], x_u$arrets_dossiers$id), c(arret[j], x_u$arrets_dossiers$motif))
  if (!is.null(premier)) return(arreter(premier$motif, premier$id))
  # refus de lecture différés
  colonnes_d03c <- c("refus", "refus_ligne", "refus_valeur", "refus_college")
  .refuser_lecture_d03c(rbind(x[colonnes_d03c], capitaux[colonnes_d03c]), p1)
  membre <- suivi$id_membre[k_c]
  .refuser_sexe_manquant(membre[x$refus_d03b %in% "declaration_manquante"], p1)
  .refuser_cle_d03b(membre[x$refus_d03b %in% "plan_incomplet"], p1)
  calcule <- is.na(x$cause_nulle)
  if (premier_poste) .refuser_tarif_manquant(o$version[k_c][calcule & x$d03h_manquant], p1)
  if (x_u$sans_effet) refuser_iad_absente(vue, "engagement", chemin_iad_conjoint(catalogue, garantie))
  .refuser_ouverture_non_declaree(o[o$groupe == "non_declaree", , drop = FALSE], po1)
  valeur <- if (premier_poste) x$valeur_apres else x$valeur_avant
  .refuser_debordement_d03c(x$id_dossier, grepl("D03c", x$codes, fixed = TRUE), x$capital, valeur, poste = p1)
  if (any(!is.finite(valeur)) || any(!is.finite(x$capital[calcule]))) return(arreter("montant_non_fini", NA_character_))
  # part du poste, `plein` : sans la règle du porteur
  plein <- valeur * p_ouverture
  valeur <- valeur * poids
  retenu <- premier_poste | x$unite_avant
  part <- if (premier_poste) calc$echeanciers$apres else calc$echeanciers$avant
  ponderes <- which(!vapply(part, is.null, NA))
  part[ponderes] <- lapply(ponderes, function(k) .ponderer_lignes(part[[k]], poids[k]))
  ech <- ech_c <- do.call(rbind, part[retenu])
  codes_c <- if (premier_poste) x$codes_apres else x$codes
  # seconds décès connus : capital dû en entier, revalorisé depuis lui
  montant_s <- numeric(0)
  codes_s <- character(0)
  annees <- integer(0)
  suite <- if (premier_poste) .indicateurs_dossiers_potentiels(o, garantie, poste)
  if (length(k_s)) {
    dc3 <- plan$postes[[garantie]][[p3]]
    cs <- capital_deces_dossier(vue, plan, etats_s, dc3$methode, c(par, dc3$parametres), integer(0), p1, capitaux)
    .refuser_debordement_d03c(cs$id_dossier, cs$d03c, cs$capital, cs$solde, cs$montant, poste = p1)
    if (!all(is.finite(c(cs$montant, psap * cs$montant)))) return(arreter("montant_non_fini", NA_character_))
    vap <- valeur_actuelle_probable(.lignes_capital(cs$id_dossier, cs$date_flux, etats_s$etat, cs$montant, psap, cs$issue), list(type = "aucune"), conv)
    plein_s <- vap$valeurs$valeur_actuelle[apparier_cles(cs$id_dossier, vap$valeurs$cle)]
    montant_s <- plein_s * iad$poids[k_s]
    ech <- rbind(ech, .ponderer_lignes(vap$echeancier, iad$poids[k_s][apparier_cles(vap$echeancier$cle, cs$id_dossier)]))
    codes_s <- joindre_codes(capitaux$codes, c("", "D03c")[1L + capitaux$d03c], c("", "D03a")[1L + capitaux$d03a])
    annees <- .annees_employees(etats_s, cs, integer(0), vue, a)
    suite <- rbind(.lignes_second_deces_connu(vue, o[k_s, , drop = FALSE], suivi[k_s, , drop = FALSE], iad[k_s, , drop = FALSE], capitaux, montant_s,
                                              garantie, poste),
                   .lignes_iad(o$id_dossier[k_s], iad[k_s, , drop = FALSE], plein_s, montant_s, garantie, poste))
  }
  # unités restituées, triées par clé
  j <- c(k_c[retenu], k_s)
  montant <- c(valeur[retenu], montant_s)
  somme <- somme_montants(montant)
  if (somme$non_fini) return(arreter("montant_non_fini", NA_character_))
  codes <- joindre_codes(c(codes_c[retenu], codes_s), o$motif[j], s2[j])
  exact <- c((premier_poste & x$statut_apres == "exact" & !inconnue & poids == 1)[retenu], rep(FALSE, length(k_s))) & !nzchar(codes)
  ordre <- order(o$id_dossier[j], method = "radix")
  j <- j[ordre]
  nu <- length(j)
  champ <- if (premier_poste) c("famille_connue", "famille_inconnue")[1L + o$famille_inconnue[j]] else rep("", nu)
  dossiers <- data.frame(id_dossier = o$id_dossier[j], id_sinistre = o$id_sinistre[j], garantie = rep(garantie, nu),
                         referentiel = rep(.REFERENTIEL_RENTE, nu), poste = rep(poste, nu), etat = o$situation[j], date_entree_etat = o$date_entree[j],
                         montant = montant[ordre], methode = vapply(champ, methode_champ, "", USE.NAMES = FALSE),
                         statut_resultat = c("jugement_expert", "exact")[1L + exact[ordre]], hypotheses_defaut = codes[ordre],
                         stringsAsFactors = FALSE)[COLONNES_DOSSIERS]
  echeanciers <- .echeancier_vide()
  if (!is.null(ech) && nrow(ech)) {
    ne <- nrow(ech)
    echeanciers <- data.frame(cle = ech$cle, garantie = rep(garantie, ne), referentiel = rep(.REFERENTIEL_RENTE, ne), poste = rep(poste, ne),
                              date = ech$date, etat = ech$etat, type_flux = ech$type_flux, flux = ech$flux, probabilite = ech$probabilite,
                              actualisation = ech$actualisation, valeur_actuelle = ech$valeur_actuelle, stringsAsFactors = FALSE)[COLONNES_ECHEANCIERS]
  }
  indicateurs <- .indicateurs_second_deces(vue, plan, tables, garantie, poste, premier_poste, o[k_c, , drop = FALSE], x, valeur, loi, calc$lois_lues,
                                           ech_c, iad[k_c, , drop = FALSE], plein, taux, suite, annees)
  indicateurs <- rbind(indicateurs, .indicateurs_membre_assure(vue, poste, garantie, dossiers$id_dossier, dossiers$id_sinistre, suivi$id_membre[j]))
  presents <- champs_cat[champs_cat %in% champ]
  mc <- .methode_cellule(catalogue, garantie, poste, if (length(presents)) presents else champs_cat, methode_champ)
  cel <- .cellule(garantie, poste, ligne_cat$famille, ligne_cat$provision_comptes_sociaux, somme$montant, nu, mc$methode, mc$statut,
                  statut_le_plus_faible(dossiers$statut_resultat), NA_character_)
  if (length(expose)) attr(cel, "refus_ligne") <- expose
  k <- which(o$groupe %in% c("en_cours", "capitaux_dus"))
  list(cellules = cel, dossiers = dossiers, echeanciers = echeanciers, indicateurs = indicateurs,
       unites_sans_dossier = data.frame(cle = o$id_dossier[k], id_sinistre = o$id_sinistre[k], id_garantie_souscrite = o$version[k],
                                        stringsAsFactors = FALSE))
}

# Refus de lecture R2 (§ 1.3) : unités `o` dont le traitement, D13 ou D14, n'est déclaré ni pour `poste` ni pour `tous`,
# le bilan ne l'ayant pas exigé ; D13 d'abord, plus petit sinistre. Sans unité, rien.
.refuser_ouverture_non_declaree <- function(o, poste) {
  if (nrow(o) == 0L) return(invisible(NULL))
  k <- order(o$motif, o$id_sinistre, method = "radix")[1L]
  refuser(paste0("engagement : ", c(D13 = "instruction absente", D14 = "dossier non ouvert")[[o$motif[k]]], " du sinistre ", o$id_sinistre[k],
                 " sans hypoth\u00e8se ", o$motif[k], " d\u00e9clar\u00e9e pour ", poste, " ou tous (comptes_sociaux)"),
          "declaration_manquante", module = "engagement", table = "sinistres", colonne = "date_instruction", identifiants = o$id_sinistre[k])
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
# implémentation (.cout_moyen_capital()) ; vap_moyenne_ouverture (tardifs des rentes,
# .cout_moyen_rentes() ; spécification de B4c, § 4 ; tardifs du capital dû au second décès,
# .cout_moyen_second_deces() ; spécification de B6b, § 7.2, #446) ; toute autre méthode est une erreur interne. Rend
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
    vap_moyenne_ouverture = {
      # élément de la moyenne, selon l'entrée que porte le lien d'ouverture : rente, ou dossier du capital dû au second décès
      lien <- lien_ouverture(catalogue, plan, garantie, .REFERENTIEL_RENTE)
      cout <- if (is.null(lien$probabilite_ouverture)) .cout_moyen_rentes else .cout_moyen_second_deces
      cout(vue, plan, tables, catalogue, garantie, poste, declaration[["parametres"]], unites, population)
    },
    stop("erreur interne de provie : composante_engagement() : m\u00e9thode ", methode, " sans branche de calcul",
         call. = FALSE))
}

# --- Services communs des composantes cout_moyen (fenêtre, date conventionnelle) ----------

# Préconditions des entrées d'une composante cout_moyen (spécification de B3b, § C.1) :
# `unites` (segment, survenance, debut, fin, a_valoriser ; clé (segment, survenance) unique, une
# unité au moins à valoriser) et `population` (segment, survenance, id_dossier unique et
# renseigné, id_sinistre ; clé présente dans `unites`) ; `interne` : fonction d'erreur interne
# de l'appelant. Rend list(unites, population) : clés (segment, survenance) jointes par « \r ».
# Seul contrôle, lu par .cout_moyen_capital(), .cout_moyen_rentes() et .cout_moyen_second_deces().
.controler_entrees_cout <- function(unites, population, interne) {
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
  list(unites = cle_u, population = cle_p)
}

# Fenêtre W_s de chaque segment à valoriser (spécification de B3b, § C.3, point 1 ; spécification
# de B4c, § 4.2) : les `k_fen` unités du segment de plus grand début (départage par la clé de
# survenance, tri radix : indépendant de l'ordre des lignes). Rend list(segments : segments à
# valoriser, triés radix ; fenetres : indices dans `unites` des unités de la fenêtre de chacun ;
# incomplete : moins de `k_fen` unités, arrêt fenetre_cout_incomplete de l'appelant). Seule
# implémentation de la fenêtre.
.fenetres_cout <- function(unites, k_fen) {
  segments <- sort(unique(unites$segment[unites$a_valoriser]), method = "radix")
  fenetres <- lapply(segments, function(s) {
    k <- which(unites$segment == s)
    k <- k[order(-as.numeric(unites$debut[k]), unites$survenance[k], method = "radix")]
    k[seq_len(min(k_fen, length(k)))]
  })
  list(segments = segments, fenetres = fenetres, incomplete = lengths(fenetres) < k_fen)
}

# Unités à valoriser de `unites`, triées par segment puis par début (tri radix).
.unites_a_valoriser <- function(unites) {
  uv <- unites[unites$a_valoriser, , drop = FALSE]
  uv <- uv[order(uv$segment, as.numeric(uv$debut), method = "radix"), , drop = FALSE]
  rownames(uv) <- NULL
  uv
}

# Date de décès conventionnelle t_u de chaque unité de `uv` (spécification de B3b, § C.6 ;
# spécification de B4c, § 4.1) sous la règle `date_deces` (chaîne : switch() sur une chaîne
# seulement, un nombre y choisirait une branche par sa position) : milieu_periode, t_u =
# min((debut - 1) + floor(L / 2), A), L = fin - debut + 1 jours ; toute autre règle est une erreur
# interne (`interne`). Seule implémentation, lue par .cout_moyen_capital(), .cout_moyen_rentes() et
# .cout_moyen_second_deces().
.date_deces_conventionnelle <- function(uv, date_deces, a, interne) {
  if (!(is.character(date_deces) && length(date_deces) == 1L && !is.na(date_deces))) {
    interne("date_deces doit \u00eatre une cha\u00eene")
  }
  switch(date_deces,
    milieu_periode = {
      longueur <- as.numeric(uv$fin) - as.numeric(uv$debut) + 1
      structure(pmin(as.numeric(uv$debut) - 1 + floor(longueur / 2), as.numeric(a)), class = "Date")
    },
    interne("date_deces ", date_deces, " sans branche de calcul"))
}

# Lignes d'indicateur dossier_fenetre_exclu (spécification de B3b, § C.3, point 3, Q2 ;
# spécification de B4c, § 4.2), une par élément de `detail`, aux colonnes de .indicateurs_vides().
.lignes_fenetre_exclu <- function(detail, poste, garantie) {
  data.frame(regle = rep("dossier_fenetre_exclu", length(detail)), poste = rep(poste, length(detail)),
             garantie = rep(garantie, length(detail)), valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = TRUE,
             detail = detail, stringsAsFactors = FALSE)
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
# dossier retenu reconstitué non instruit, source S1 ou S2 d'un dossier retenu, tau > 0, e non nul) ou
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
  # préconditions sur les unités et la population (§ C.1) ; fenêtre W_s de chaque segment à
  # valoriser (§ C.3, point 1)
  cles <- .controler_entrees_cout(unites, population, interne)
  cle_u <- cles$unites
  cle_p <- cles$population
  fen <- .fenetres_cout(unites, k_fen)
  segments <- fen$segments
  fenetres <- fen$fenetres
  incomplete <- fen$incomplete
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
  uv <- .unites_a_valoriser(unites)
  nu <- nrow(uv)
  date_deces <- .date_deces_conventionnelle(uv, parametres$date_deces, a, interne)
  f <- function(debut, fin) facteur_revalorisation(debut, fin, rv$taux_par_annee, rv$prorata, conventions, a, rv$taux_futur,
                                                    .CHEMIN_TAUX_CAPITAL)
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
  # codes des sources S1 (D03c, D03a) et S2 (hypothèses de la vue) de chaque dossier retenu (§ C.10)
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_B2, poste, "engagement", n, lectures)
  codes <- joindre_codes(c("", "D03c")[1L + cap$d03c], c("", "D03a")[1L + cap$d03a], s2)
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
  # indicateurs (§ C.12, Q7 (a)) : une ligne R132_3_1 par année employée par les
  # F_u (.indicateurs_legale() ; années qui coupent (t_u, A], et (A, A + délai] sous `reglement`), puis une ligne
  # dossier_fenetre_exclu par dossier exclu pour engagement (segment, puis dossier, tri radix)
  debuts <- c(as.numeric(date_deces), if (horizon == "reglement") as.numeric(a))
  fins <- c(rep(as.numeric(a), nu), if (horizon == "reglement") as.numeric(fin_h))
  p <- .parts_annuelles(structure(debuts, class = "Date"), structure(fins, class = "Date"), "exact_exact")
  indicateurs <- .indicateurs_legale(vue, plan, tables, garantie, poste, unique(p$annee))
  if (nrow(exclus)) {
    indicateurs <- rbind(indicateurs, .lignes_fenetre_exclu(paste0("id_dossier=", exclus$id_dossier, ";segment=", exclus$segment),
                                                            poste, garantie))
  }
  rownames(indicateurs) <- NULL
  list(unites = sortie[names(.unites_cout_moyen_vides())], arret = NA, refus_ligne = expose, indicateurs = indicateurs)
}

# --- Services communs du coût moyen d'un dossier ouvert (vap_moyenne_ouverture) -----------
# Fenêtre, tri, exclusions, moyenne et parts de variance (spécification de B4c, § 4 ; spécification de B6b, § 7.2 ;
# #446) : seule la valeur d'un élément, rente ou dossier, est propre à la garantie. Aucun nom de garantie.

# Dossiers de la fenêtre `fen` (.fenetres_cout()) de la garantie `garantie` ; `population` et ses clés `cles`
# (.controler_entrees_cout()) : population du nombre. Rend une liste :
#   dossiers : dossiers retenus des sinistres de la fenêtre, de la garantie ou d'un code de garantie refusé (lecture de
#     Kleene, comme P6), un par (segment, dossier), triés par segment puis dossier (tri radix) : segment, ligne (de la
#     table dossiers), id_dossier, exclu (dossier exclu pour engagement, ou garantie souscrite de couverture exclue) ;
#   sans_dossier : segment de chaque sinistre de la fenêtre sans dossier retenu de la garantie (un dossier exclu compte
#     parmi les exclusions, non ici) ;
#   possibles : dossiers retenus de ces sinistres, de toute garantie, où se cherche une garantie invisible ;
#   refuses : garanties souscrites de code refusé.
.dossiers_fenetre <- function(vue, garantie, population, cles, fen) {
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  # sinistres de la fenêtre : une ligne par (segment, sinistre) de la population
  pf <- population[!is.na(apparier_cles(cles$population, cles$unites[unlist(fen$fenetres)])), , drop = FALSE]
  pf <- data.frame(segment = pf$segment, id_sinistre = as.character(pf$id_sinistre), stringsAsFactors = FALSE)
  pf <- pf[cle_renseignee(pf$id_sinistre) & !duplicated(paste(pf$segment, pf$id_sinistre, sep = "\r")), , drop = FALSE]
  dos_id <- as.character(vv("dossiers", "id_dossier"))
  dos_gs <- vv("dossiers", "id_garantie_souscrite")
  dos_sin <- as.character(vv("dossiers", "id_sinistre"))
  gs_id <- vv("garanties_souscrites", "id_garantie_souscrite")
  code_d <- vv("garanties_souscrites", "code_garantie")[apparier_cles(dos_gs, gs_id)]
  refuses <- gs_id[garanties_code_refuse(vue, "engagement")]
  dans_fenetre <- vue$retenu$dossiers & cle_renseignee(dos_id) & cle_renseignee(dos_sin) &
    !is.na(apparier_cles(dos_sin, pf$id_sinistre))
  k_d <- which(dans_fenetre & ((code_d == garantie) %in% TRUE | !is.na(apparier_cles(dos_gs, refuses))))
  paires <- lapply(k_d, function(k) which(pf$id_sinistre == dos_sin[k]))
  fd <- data.frame(segment = pf$segment[unlist(paires)], ligne = rep(k_d, lengths(paires)),
                   id_dossier = dos_id[rep(k_d, lengths(paires))], stringsAsFactors = FALSE)
  fd$exclu <- vue$exclu$engagement$dossiers[fd$ligne] |
    !is.na(apparier_cles(dos_gs[fd$ligne], garanties_couverture_exclue(vue, "engagement")))
  fd <- fd[order(fd$segment, fd$id_dossier, method = "radix"), , drop = FALSE]
  rownames(fd) <- NULL
  sans_dossier <- pf$segment[is.na(apparier_cles(paste(pf$segment, pf$id_sinistre, sep = "\r"),
                                                 paste(fd$segment, dos_sin[fd$ligne], sep = "\r")))]
  list(dossiers = fd, sans_dossier = sans_dossier, possibles = dos_id[dans_fenetre], refuses = refuses)
}

# Premiers arrêts d'une composante, dans l'ordre du § 4.5 de la spécification de B4c : fenêtre `fen` incomplète ;
# segment sans élément (`effectifs` : nombre d'éléments par segment de `fen`) ; garantie invisible de l'un des dossiers
# `possibles` (.dossiers_fenetre()) ; ligne refusée lue (`ar`, arret_refus_ligne()). Rend list(motif, identifiant), ou
# NULL sans arrêt.
.arret_fenetre <- function(vue, fen, effectifs, possibles, ar) {
  arret <- function(motif, identifiant) list(motif = motif, identifiant = identifiant)
  if (any(fen$incomplete)) return(arret("fenetre_cout_incomplete", fen$segments[fen$incomplete][1L]))
  if (any(effectifs == 0L)) return(arret("cout_moyen_non_determine", fen$segments[effectifs == 0L][1L]))
  invisibles <- intersect(dossiers_garantie_invisible(vue, "engagement"), possibles)
  if (length(invisibles)) return(arret("parametre_non_determine", sort(invisibles, method = "radix")[1L]))
  if (length(ar$lignes)) return(arret(ar$motif, ar$identifiant))
  NULL
}

# Coût moyen par unité (spécification de B4c, § 4.1 et § 4.3 ; spécification de B5f, § 3.4). `elements` : une liste par
# unité, de vecteurs alignés sur ses éléments, un au moins : futurs, echus (les deux parts de la valeur), variance (de
# la valeur de l'élément, définie par l'appelant : flux futurs d'une rente, somme des deux parts d'un dossier).
# x = somme_montants(futurs, echus) ; valeur = somme_montants(x) / n, futurs et echus de même ; s2 = somme triée des (x - valeur)^2 / (n - 1) ; variance_processus = s2 + moyenne des variances (loi de
# la variance totale), variance_estimation = s2 / n seule : NA si n < 2, motif `motif_effectif` ; NA, motif
# montant_non_fini, sans arrêt, si l'une n'est pas finie. cv : de s2 seule, NA s'il n'est pas fini. Rend un data.frame,
# une ligne par unité (valeur, futurs, echus, nombre, variance_processus, variance_estimation, motif_variance, cv, max),
# ou NULL si une valeur, une part ou un maximum n'est pas fini : l'appelant arrête, montant_non_fini, sans identifiant,
# en dernier (§ 4.5 ; règle du § C.11, point 8, de la spécification de B3b).
.moyenne_fenetre <- function(elements, motif_effectif) {
  moyenne <- function(v) somme_montants(v)$montant / length(v)
  par_unite <- lapply(elements, function(u) {
    x <- vapply(seq_along(u$futurs), function(m) somme_montants(c(u$futurs[m], u$echus[m]))$montant, 0)
    n <- length(x)
    v <- moyenne(x)
    s2 <- if (n >= 2L) sum(sort((x - v)^2)) / (n - 1) else NA_real_
    v_bar <- moyenne(u$variance)
    data.frame(valeur = v, futurs = moyenne(u$futurs), echus = moyenne(u$echus), nombre = n,
               variance_processus = if (n >= 2L) s2 + v_bar else NA_real_,
               variance_estimation = if (n >= 2L) s2 / n else NA_real_, motif_variance = NA_character_,
               cv = if (n >= 2L && is.finite(v) && v != 0) sqrt(s2) / v else NA_real_, max = max(x), stringsAsFactors = FALSE)
  })
  m <- do.call(rbind, par_unite)
  if (!all(is.finite(c(m$valeur, m$futurs, m$echus, m$max)))) return(NULL)
  deborde <- m$nombre >= 2L & !(is.finite(m$variance_processus) & is.finite(m$variance_estimation))
  m$variance_processus[deborde] <- NA_real_
  m$variance_estimation[deborde] <- NA_real_
  m$cv[!is.finite(m$cv)] <- NA_real_
  m$motif_variance <- ifelse(m$nombre < 2L, motif_effectif, ifelse(deborde, "montant_non_fini", NA_character_))
  m
}

# Indicateurs dossier_fenetre_exclu d'une composante : une ligne par élément écarté de la moyenne, `exclus` (segment,
# id_dossier, precision : complément du détail, « ;champ=valeur », ou chaîne vide pour le dossier entier), triés par
# segment, dossier, précision (tri radix). Sans exclusion : .indicateurs_vides().
.indicateurs_fenetre_exclu <- function(exclus, poste, garantie) {
  if (nrow(exclus) == 0L) return(.indicateurs_vides())
  exclus <- exclus[order(paste(exclus$segment, exclus$id_dossier, exclus$precision, sep = "\r"), method = "radix"), , drop = FALSE]
  .lignes_fenetre_exclu(paste0("id_dossier=", exclus$id_dossier, exclus$precision, ";segment=", exclus$segment), poste, garantie)
}

# --- Composante `cout_moyen` des tardifs du capital dû au second décès (vap_moyenne_ouverture) ---

# Sortie `unites` vide (spécification de B6b, § 7.6) : colonnes de .unites_vap_moyenne_vides() sauf celles des rentes, et
# dossiers_iad_fenetre ; `dossiers_fenetre` : dossiers de la moyenne.
.unites_second_deces_vides <- function() {
  u <- .unites_vap_moyenne_vides()
  data.frame(u[setdiff(names(u), c("rentes_fenetre", "dossiers_sans_rente_fenetre"))], dossiers_iad_fenetre = integer(0),
             stringsAsFactors = FALSE)
}
# Cause d'un dossier de la fenêtre écarté de la moyenne : conjoint mort le jour du premier décès.
.CAUSE_FENETRE_SIMULTANE <- "deces_simultane"

# Second décès des dossiers de la fenêtre, vu du premier (spécification de B6b, § 7.3 ; M1483 ; #446) : `suivi`, lignes de
# suivi_conjoint_a_date() (NA pour un dossier de garantie de code refusé), `survenance` (jours). Rend list(simultane :
# reconnu ou non, le conjoint est mort le jour du premier décès : colonne `simultane`, ou date connue du second décès
# égale à lui, d'une source autre que `supposee` ; indetermine : on ne sait pas si le dossier est simultané : second
# décès de source connue sans date, conjoint non déterminé, ou second décès antérieur au premier ; jamais pour un
# conjoint non visé ou mort avant l'assuré, dossier sans droit, à 0).
.simultaneite_fenetre <- function(suivi, survenance) {
  t2 <- as.numeric(suivi$date_second_deces)
  origine <- suivi$source_second_deces
  simultane <- suivi$simultane %in% TRUE | ((t2 == survenance) %in% TRUE & !(origine %in% "supposee"))
  indetermine <- (!is.na(origine) & is.na(t2)) | suivi$cause_conjoint %in% "non_determine" | (t2 < survenance) %in% TRUE
  list(simultane = simultane, indetermine = indetermine & !simultane & !(suivi$cause_conjoint %in% c("non_vise", "decede_avant")))
}

# Coût d'un décès tardif par unité (segment de la maille, période de survenance) d'une garantie dont le capital est dû au
# second décès (spécification de B6b, § 7.2 à § 7.6 ; M1451 ; #446) : valeur d'un élément, le dossier de la garantie, les
# services communs faisant le reste (.dossiers_fenetre(), .arret_fenetre(), .moyenne_fenetre(),
# .indicateurs_fenetre_exclu()). Fenêtre par sinistre ; dossiers retenus de tout état, clos compris, lus et valorisés
# comme un dossier ouvert au capital reconstitué ; un dossier exclu pour engagement, puis un décès simultané
# (.simultaneite_fenetre()) sortent de la moyenne, chacun par une ligne dossier_fenetre_exclu. Valeur : les deux parts de
# .second_deces_calcul() transposé à la date de décès conventionnelle, seul calcul, sous les paramètres et les hypothèses du
# poste des engagements en cours (METHODES_DECES_CONJOINT), le taux et les frais du poste `poste` ; un dossier sans droit vaut 0
# et reste dans la moyenne. Variance d'un dossier : .variance_rente() sur la somme des deux parts. Statut
# approximation_numerique, jugement_expert si le statut d'un dossier l'est (coefficient de mortalité, hypothèse par
# défaut, dossier non instruit, naissance substituée), si un point est lu hors des axes ou si le taux d'évolution n'est pas nul.
# Arrêts (§ 7.2) : fenêtre incomplète ; aucun dossier (un dossier simultané dont une ligne lue est refusée compte, l'arrêt
# nommant alors la ligne) ; garantie invisible ; ligne refusée, lue par un dossier non exclu, simultané compris ; second décès
# indéterminé (parametre_non_determine) ; calcul d'un dossier ; plus petit dossier (octets), toutes unités confondues ;
# refus de lecture différés ; montant_non_fini. Indicateurs (§ 8.5) : R132_3_1 par année de la revalorisation légale des
# parts antérieures, toutes unités confondues, puis dossier_fenetre_exclu. L'effet d'une IAD non déclaré est refusé par la composante nombre.
.cout_moyen_second_deces <- function(vue, plan, tables, catalogue, garantie, poste, parametres, unites, population) {
  interne <- function(...) stop(paste0("erreur interne de provie : composante cout_moyen : ", ...), call. = FALSE)
  exiges <- c("survenances_cout", "date_deces", "taux_evolution_capitaux")
  absents <- exiges[vapply(exiges, function(x) is.null(parametres[[x]]), NA)]
  if (length(absents)) interne("param\u00e8tre(s) absent(s) : ", paste(absents, collapse = ", "))
  fr <- plan$frais[[garantie]][[poste]][[.REFERENTIEL_RENTE]]
  taux <- plan$taux[[garantie]][[poste]][[.REFERENTIEL_RENTE]]
  if (is.null(fr$taux_chargement_gestion) || is.null(fr$taux_chargement_psap) || is.null(taux)) {
    interne("frais ou taux de ", garantie, "/", poste, " (", .REFERENTIEL_RENTE, ") incomplets")
  }
  p1 <- .poste_methode(catalogue, garantie, METHODES_DECES_CONJOINT[1L])
  par <- plan$postes[[garantie]][[p1]]$parametres
  garantie_capital <- garantie_capital_conjoint(catalogue, garantie)
  conventions <- plan$conventions
  e <- parametres$taux_evolution_capitaux
  a <- vue$bilan$vue$date_arrete
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  cles <- .controler_entrees_cout(unites, population, interne)
  fen <- .fenetres_cout(unites, parametres$survenances_cout)
  df <- .dossiers_fenetre(vue, garantie, population, cles, fen)
  fd <- df$dossiers
  fn <- fd[!fd$exclu, , drop = FALSE]
  # un dossier par ligne, état et suivi NA pour une garantie de code refusé (arrêté par la ligne refusée)
  ud <- sort(unique(fn$id_dossier), method = "radix")
  n <- length(ud)
  etats <- etats_a_date(vue, garantie, "engagement")
  etats <- etats[apparier_cles(ud, etats$id_dossier), , drop = FALSE]
  suivi <- suivi_conjoint_a_date(vue, "engagement")
  suivi <- suivi[apparier_cles(ud, suivi$id_dossier), , drop = FALSE]
  rownames(etats) <- rownames(suivi) <- NULL
  ligne_d <- apparier_cles(ud, vv("dossiers", "id_dossier"))
  code_refuse <- !is.na(apparier_cles(vv("dossiers", "id_garantie_souscrite")[ligne_d], df$refuses))
  if (anyNA(suivi$id_dossier[!code_refuse]) || anyNA(etats$id_dossier[!code_refuse])) interne("dossier de la fen\u00eatre sans \u00e9tat ni suivi")
  etats$id_dossier <- suivi$id_dossier <- ud
  etats$id_sinistre <- as.character(vv("dossiers", "id_sinistre"))[ligne_d]
  u <- .unites_dossiers_conjoint(vue, etats)
  second <- .simultaneite_fenetre(suivi, as.numeric(u$survenance))
  # lignes lues par dossier, avant de retirer les décès simultanés : celles d'un dossier ouvert, au capital reconstitué
  i_s <- apparier_cles(u$id_sinistre, vv("sinistres", "id_sinistre"))
  ig <- apparier_cles(u$version, vv("garanties_souscrites", "id_garantie_souscrite"))
  loi <- .loi_conjoint(plan, tables)
  faux <- rep(FALSE, n)
  lus <- data.frame(id_dossier = ud, dossier = ud, id_sinistre = u$id_sinistre, version = u$version,
                    assure = as.character(vv("sinistres", "id_assure"))[i_s], contrat = as.character(vv("garanties_souscrites", "id_contrat"))[ig],
                    college = as.character(vv("garanties_souscrites", "college"))[ig], membre = suivi$id_membre,
                    liee = .version_capital(vue, u$version, u$survenance, garantie_capital),
                    nulle = second$simultane | suivi$cause_conjoint %in% c("non_vise", "decede_avant"), clos = faux, fixe = faux,
                    propre = suivi$source_second_deces %in% "second_deces", naissance_lue = !faux, iad = faux, ouvrir = faux,
                    stringsAsFactors = FALSE)
  noms <- unique(unlist(lapply(catalogue$flux$parametres[catalogue$flux$code_garantie == garantie], eclater_champ), use.names = FALSE))
  lues <- function(t) colonnes_lues_famille(catalogue, garantie, poste, "engagement", t, parties_ligne())
  lectures <- .lectures_second_deces(vue, lus, garantie, garantie_capital, noms, is.null(loi$usage), lues,
                                     data.frame(id_dossier = character(0), assure = character(0), stringsAsFactors = FALSE))
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  ar <- arret_refus_ligne(vue, pa_tout, paste(garantie, poste, sep = "/"), "engagement", n, lectures, ud, listees)
  expose <- ar$lignes
  arreter <- function(motif, identifiant) {
    list(unites = .unites_second_deces_vides(), arret = list(motif = motif, identifiant = identifiant), refus_ligne = expose,
         indicateurs = .indicateurs_vides())
  }
  rt <- pa_tout$refus_tables
  refuse <- faux
  for (j in ar$lignes) {
    refuse <- refuse | refus_ligne_unites(vue, "engagement", n, lectures, rt$table[j], lignes_refus_ligne_vue(vue, rt$table[j], rt$colonne[j], rt$motif[j]))
  }
  # arrêts dans l'ordre du § 7.2
  compte <- function(x, s) vapply(s, function(y) sum(x == y), 0L, USE.NAMES = FALSE)
  rang <- apparier_cles(fn$id_dossier, ud)
  premier <- .arret_fenetre(vue, fen, compte(fn$segment[(!second$simultane | refuse)[rang]], fen$segments), df$possibles, ar)
  if (!is.null(premier)) return(arreter(premier$motif, premier$identifiant))
  if (any(code_refuse)) interne("dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9")
  if (any(second$indetermine)) return(arreter("parametre_non_determine", ud[second$indetermine][1L]))
  # dossiers de la moyenne, transposés à la date de décès conventionnelle de chaque unité à valoriser
  fm <- fn[!second$simultane[rang], , drop = FALSE]
  uv <- .unites_a_valoriser(unites)
  nu <- nrow(uv)
  date_deces <- .date_deces_conventionnelle(uv, parametres$date_deces, a, interne)
  dates_avant <- numeric(0)
  res <- lapply(seq_len(nu), function(i) {
    k <- apparier_cles(fm$id_dossier[fm$segment == uv$segment[i]], ud)
    x <- .second_deces_calcul(vue, u[k, , drop = FALSE], suivi[k, , drop = FALSE], garantie_capital, loi, par, taux,
                              list(apres = fr$taux_chargement_gestion, avant = fr$taux_chargement_psap), .revalorisation_plan(plan), conventions,
                              p1, transposition = list(date = date_deces[i], taux_evolution_capitaux = e))
    dates_avant <<- c(dates_avant, unlist(lapply(x$echeanciers$avant, function(y) as.numeric(y$date))))
    x <- x$dossiers
    data.frame(x, unite = rep(i, nrow(x)), membre = suivi$id_membre[k], version = u$version[k], iad = vv("sinistres", "nature_sinistre")[i_s[k]] %in% "iad",
               stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, res)
  premier <- .premier_arret(x$id_dossier[!is.na(x$arret)], x$arret[!is.na(x$arret)])
  if (!is.null(premier)) return(arreter(premier$motif, premier$id))
  # refus de lecture différés, puis débordement
  .refuser_lecture_d03c(x, p1)
  .refuser_sexe_manquant(x$membre[x$refus_d03b %in% "declaration_manquante"], p1)
  .refuser_cle_d03b(x$membre[x$refus_d03b %in% "plan_incomplet"], p1)
  calcule <- is.na(x$cause_nulle)
  if (identical(taux, "taux_tarif")) .refuser_tarif_manquant(x$version[calcule & x$d03h_manquant], p1)
  .refuser_debordement_d03c(x$id_dossier, grepl("D03c", x$codes, fixed = TRUE), x$capital, x$valeur_apres, x$valeur_avant, poste = p1)
  valeurs <- c(x$valeur_apres, x$valeur_avant, x$capital[calcule])
  if (!all(is.finite(valeurs))) return(arreter("montant_non_fini", NA_character_))
  # coût par unité ; variance de la somme des deux parts, un seul calcul (§ 7.5)
  x$variance <- .variance_rente(x$moment2, x$valeur_apres + x$valeur_avant)
  par_unite <- lapply(seq_len(nu), function(i) x[x$unite == i, , drop = FALSE])
  m <- .moyenne_fenetre(lapply(par_unite, function(y) list(futurs = y$valeur_apres, echus = y$valeur_avant, variance = y$variance)),
                        "variance_capitaux_non_definie")
  if (is.null(m)) return(arreter("montant_non_fini", NA_character_))
  s2 <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, p1, "engagement", n, lectures)
  hypotheses <- vapply(par_unite, function(y) joindre_codes(paste(c(y$codes, y$codes_apres, s2[apparier_cles(y$id_dossier, ud)]), collapse = ";")), "")
  jugement <- vapply(par_unite, function(y) any(y$statut_apres != "exact") || any(y$hors_axes), NA) | e != 0 | nzchar(hypotheses)
  fx <- fd[fd$exclu, , drop = FALSE]
  fs <- fn[second$simultane[rang], , drop = FALSE]
  exclus <- data.frame(segment = c(fx$segment, fs$segment), id_dossier = c(fx$id_dossier, fs$id_dossier),
                       precision = c(rep("", nrow(fx)), rep(paste0(";cause=", .CAUSE_FENETRE_SIMULTANE), nrow(fs))), stringsAsFactors = FALSE)
  sortie <- data.frame(segment = uv$segment, survenance = uv$survenance, valeur = m$valeur, valeur_futurs = m$futurs, valeur_echus = m$echus,
                       date_deces_conventionnelle = date_deces, dossiers_fenetre = m$nombre, variance_processus = m$variance_processus,
                       variance_estimation = m$variance_estimation, motif_variance = m$motif_variance,
                       statut_resultat = ifelse(jugement, "jugement_expert", "approximation_numerique"), hypotheses_defaut = hypotheses,
                       cv_valeurs_fenetre = m$cv, valeur_max_fenetre = m$max, exclus_engagement_fenetre = compte(fx$segment, uv$segment),
                       sinistres_sans_dossier_fenetre = compte(df$sans_dossier, uv$segment),
                       dossiers_iad_fenetre = vapply(par_unite, function(y) sum(y$iad), 0L), stringsAsFactors = FALSE)
  list(unites = sortie[names(.unites_second_deces_vides())], arret = NA, refus_ligne = expose,
       indicateurs = rbind(.indicateurs_legale_second_deces(vue, plan, tables, garantie, poste, dates_avant),
                           .indicateurs_fenetre_exclu(exclus, poste, garantie)))
}

# --- Composante `cout_moyen` des tardifs des rentes (vap_moyenne_ouverture) -----------------

# Sortie `unites` vide de la composante cout_moyen vap_moyenne_ouverture (spécification de B4c,
# § 4.5) : colonnes typées, dans l'ordre de la sortie (clés, coût d'une rente tardive et ses deux
# parts, fenêtre, parts de variance, statut, diagnostics de la fenêtre) ; rendue telle quelle par
# une composante arrêtée.
.unites_vap_moyenne_vides <- function() {
  data.frame(segment = character(0), survenance = character(0), valeur = numeric(0), valeur_futurs = numeric(0),
             valeur_echus = numeric(0), date_deces_conventionnelle = structure(numeric(0), class = "Date"),
             dossiers_fenetre = integer(0), rentes_fenetre = integer(0), variance_processus = numeric(0),
             variance_estimation = numeric(0), motif_variance = character(0), statut_resultat = character(0),
             hypotheses_defaut = character(0), cv_valeurs_fenetre = numeric(0), valeur_max_fenetre = numeric(0),
             exclus_engagement_fenetre = integer(0), dossiers_sans_rente_fenetre = integer(0),
             sinistres_sans_dossier_fenetre = integer(0), stringsAsFactors = FALSE)
}

# Coût d'une rente tardive par unité (segment de la maille, période de survenance) des garanties
# de rente (méthode vap_moyenne_ouverture ; spécification de B4c, § 4 ; QB4c-3, QB4c-4) :
# valeur d'un élément, la rente, les services communs faisant le reste (.dossiers_fenetre(), .arret_fenetre(),
# .moyenne_fenetre(), .indicateurs_fenetre_exclu() ; #446) ; adaptateur du noyau vap_rente() (ADR 0014, point 31, ligne B4c), par le chemin du champ
# famille_connue des rentes à constituer (.rentes_calcul(), argument `constituer` ; spécification
# de B4b, § 4.4). Fenêtre W_s (.fenetres_cout(), règle de P4) ; rentes de la fenêtre : rentes
# retenues de rentes_a_date() (toutes classes) des dossiers retenus de la garantie `garantie` dont
# le sinistre est celui d'une ligne de `population` (population du nombre, dossiers `deces`
# restreints) d'une unité de W_s ; un dossier de rente exclu pour engagement, de garantie souscrite
# de couverture exclue, ou une rente exclue, sort de la moyenne, décompté
# (exclus_engagement_fenetre) et restitué par une ligne d'indicateur dossier_fenetre_exclu ; un
# dossier sans rente retenue (S2a) est décompté (dossiers_sans_rente_fenetre), comme un sinistre
# de la fenêtre sans dossier retenu de la garantie (sinistres_sans_dossier_fenetre). Transposition de
# chaque rente r à la date de décès conventionnelle t_u (.date_deces_conventionnelle()) : même
# bénéficiaire, naissance décalée de t_u - s_r jours (colonne `decalage` de `constituer` ; naissance
# substituée de #299 non décalée ; naissance décalée postérieure à A tenue à A + 1, substituée), début
# du service le premier jour du mois qui suit t_u, montant reconstitué taux_rente x
# salaire_reference de l'affiliation qui couvre s_r (.assiette_affiliation()) x (1 +
# taux_evolution_rentes)^duree_annees(s_r, t_u), aucun événement ni décès connu du bénéficiaire
# lu ; origine de survie l'arrêté ; taux et frais du poste `poste` (comptes_sociaux). X_r =
# somme_montants(futurs, échus) ; valeur = somme_montants(X) / n_u, valeur_futurs et valeur_echus
# de même ; s2 = somme triée des (X - valeur)^2 / (n_u - 1) ; variance_processus = s2 + v̄, v̄ la
# moyenne sur les n_u rentes de la variance de la valeur des flux futurs de chaque rente
# (.variance_rente() du second moment de .rentes_calcul() ; rente vide 0, mélange D03a compris ;
# #332, spécification de B5f, § 3.4 : loi de la variance totale, temps de sortie de la rente
# tardive indépendant du tirage), variance_estimation = s2 / n_u (NA, motif
# variance_rentes_non_definie, si n_u < 2 ; NA, motif montant_non_fini, sans arrêt, si une part
# n'est pas finie ; cv, de s2 seule, non fini posé à NA) ; statut
# jugement_expert (hypothèse de la vue ou par défaut d'une rente, D03c de l'assiette, point lu
# hors des axes, naissance substituée S4, taux d'évolution non nul) ou approximation_numerique,
# jamais exact. Arrêts dans l'ordre du § 4.5 (aucun motif nouveau) : fenêtre
# (fenetre_cout_incomplete, cout_moyen_non_determine) ; garantie invisible d'un dossier d'un
# sinistre de la fenêtre ; ligne refusée de portée ligne lue ; rente de classe non déterminée, ou
# survenance ou version inconnue (parametre_non_determine) ; assiette ; arrêts du calcul par
# rente (unités dans l'ordre de .unites_a_valoriser()) ; refus de lecture R2 puis R1 ; en
# dernier, montant_non_fini. Aucun nom de garantie ; le résultat ne dépend pas de l'ordre des
# lignes de `unites` et de `population`.
.cout_moyen_rentes <- function(vue, plan, tables, catalogue, garantie, poste, parametres, unites, population) {
  interne <- function(...) stop(paste0("erreur interne de provie : composante cout_moyen : ", ...), call. = FALSE)
  # entrées exigées (§ 4.5), sans valeur par défaut ; une entrée absente est une erreur interne
  # (refus du plan au rang 5, #328)
  exiges <- c("survenances_cout", "date_deces", "taux_evolution_rentes", "origine_survie", "debut_service")
  absents <- exiges[vapply(exiges, function(x) is.null(parametres[[x]]), NA)]
  if (length(absents)) interne("param\u00e8tre(s) absent(s) : ", paste(absents, collapse = ", "))
  if (!identical(parametres$origine_survie, "arrete")) interne("origine_survie sans branche de calcul")
  if (!identical(parametres$debut_service, "mois_suivant_survenance")) interne("debut_service sans branche de calcul")
  fr <- plan$frais[[garantie]][[poste]][[.REFERENTIEL_RENTE]]
  if (is.null(fr$taux_chargement_gestion) || is.null(fr$taux_chargement_psap)) {
    interne("frais$", garantie, "$", poste, "$", .REFERENTIEL_RENTE, " incomplets")
  }
  if (is.null(plan$taux[[garantie]][[poste]][[.REFERENTIEL_RENTE]])) {
    interne("taux$", garantie, "$", poste, "$", .REFERENTIEL_RENTE, " absent")
  }
  conventions <- plan$conventions
  e <- parametres$taux_evolution_rentes
  a <- vue$bilan$vue$date_arrete
  vv <- function(t, c1) valeurs_vue(vue, t, c1)
  exclu <- vue$exclu$engagement
  cles <- .controler_entrees_cout(unites, population, interne)
  fen <- .fenetres_cout(unites, parametres$survenances_cout)
  segments <- fen$segments
  # dossiers de la fenêtre, exclus compris (.dossiers_fenetre())
  df <- .dossiers_fenetre(vue, garantie, population, cles, fen)
  fd <- df$dossiers
  refuses <- df$refuses
  dos_id <- as.character(vv("dossiers", "id_dossier"))
  dos_gs <- vv("dossiers", "id_garantie_souscrite")
  dos_sin <- as.character(vv("dossiers", "id_sinistre"))
  gs_id <- vv("garanties_souscrites", "id_garantie_souscrite")
  # rentes retenues des dossiers non exclus (rentes_a_date(), toutes classes), triées par segment,
  # dossier puis rente ; une rente exclue sort de la moyenne
  ra <- rentes_a_date(vue, "engagement")
  ra_dos <- as.character(ra$rentes$id_dossier)
  fn <- fd[!fd$exclu, , drop = FALSE]
  jr <- lapply(fn$id_dossier, function(d) which(!is.na(apparier_cles(ra_dos, d))))
  rf <- data.frame(segment = rep(fn$segment, lengths(jr)), ligne_dossier = rep(fn$ligne, lengths(jr)),
                   id_dossier = rep(fn$id_dossier, lengths(jr)), k = as.integer(unlist(jr)), stringsAsFactors = FALSE)
  rf$id_rente <- as.character(ra$rentes$id_rente[rf$k])
  rf <- rf[order(rf$segment, rf$id_dossier, rf$id_rente, method = "radix"), , drop = FALSE]
  rf$exclue <- exclu$rentes[ra$rentes$ligne[rf$k]]
  # dossiers non exclus qui ont au moins une rente retenue, exclue ou non (les autres : sans rente)
  avec_rente <- unique(paste(rf$segment, rf$id_dossier, sep = "\r"))
  exclues <- rf[rf$exclue, , drop = FALSE]
  rf <- rf[!rf$exclue, , drop = FALSE]
  rownames(rf) <- NULL
  n_seg <- vapply(segments, function(s) sum(rf$segment == s), 0L, USE.NAMES = FALSE)
  # lignes lues par dossier de la fenêtre (spécification de B2, § 5.8 ; lignes de lectures.csv de
  # la composante dans sa famille, ADR 0013, point 21) : arrêt par unité et détection S2
  ud <- sort(unique(rf$id_dossier), method = "radix")
  i_ud <- apparier_cles(ud, dos_id)
  ud_sin <- dos_sin[i_ud]
  ig_ud <- apparier_cles(dos_gs[i_ud], gs_id)
  ud_ct <- vv("garanties_souscrites", "id_contrat")[ig_ud]
  ud_as <- vv("sinistres", "id_assure")[apparier_cles(ud_sin, vv("sinistres", "id_sinistre"))]
  cle_af <- ifelse(cle_renseignee(ud_as) & cle_renseignee(ud_ct), paste(ud_as, ud_ct, sep = "\r"), NA_character_)
  lues <- function(t) colonnes_lues_famille(catalogue, garantie, poste, "engagement", t, parties_ligne())
  lectures <- list(lecture_unites("dossiers", "id_dossier", ud, lues = lues("dossiers")),
                   lecture_unites("sinistres", "id_sinistre", ud_sin, lues = lues("sinistres")),
                   lecture_unites("evenements", "id_sinistre", ud_sin, lues = lues("evenements")),
                   lecture_unites("evenements", "id_dossier", ud, lues = lues("evenements")),
                   lecture_unites("prestations", "id_dossier", ud, lues = lues("prestations")),
                   lecture_unites("rentes", "id_dossier", ud, lues = lues("rentes")),
                   lecture_unites("beneficiaires", "id_dossier", ud, lues = lues("beneficiaires")),
                   lecture_unites("famille", "id_sinistre", ud_sin, lues = lues("famille")),
                   lecture_unites("assures", "id_assure", ud_as, lues = lues("assures")),
                   lecture_unites("affiliations", c("id_assure", "id_contrat"), cle_af, lues = lues("affiliations")),
                   lecture_unites("contrats", "id_contrat", ud_ct, lues = lues("contrats")),
                   lecture_unites("garanties_souscrites", "id_garantie_souscrite", dos_gs[i_ud], s2 = FALSE),
                   lecture_unites("parametres", "id_garantie_souscrite", dos_gs[i_ud], s2 = FALSE))
  listees <- unique(vapply(lectures, `[[`, "", "table"))
  pa_tout <- postes_a_arreter(catalogue, vue$bilan, plan$postes, parties_ligne())
  ar <- arret_refus_ligne(vue, pa_tout, paste(garantie, poste, sep = "/"), "engagement", length(ud), lectures, ud, listees)
  expose <- ar$lignes
  arreter <- function(motif, identifiant) {
    list(unites = .unites_vap_moyenne_vides(), arret = list(motif = motif, identifiant = identifiant), refus_ligne = expose,
         indicateurs = .indicateurs_vides())
  }
  # arrêts et refus dans l'ordre du § 4.5
  premier <- .arret_fenetre(vue, fen, n_seg, df$possibles, ar)
  if (!is.null(premier)) return(arreter(premier$motif, premier$identifiant))
  if (!all(is.na(apparier_cles(dos_gs[rf$ligne_dossier], refuses)))) {
    interne("dossier de code de garantie refus\u00e9 non arr\u00eat\u00e9")
  }
  # classe non déterminée (règle de P5 et P6), survenance ou version inconnue : plus petit dossier
  rk <- ra$rentes[rf$k, , drop = FALSE]
  ig <- apparier_cles(dos_gs[rf$ligne_dossier], gs_id)
  i_s <- apparier_cles(dos_sin[rf$ligne_dossier], vv("sinistres", "id_sinistre"))
  surv <- as.numeric(vv("sinistres", "date_survenance"))[i_s]
  nd <- is.na(rk$classe) | (rk$evenement_exclu & !(rk$classe %in% "extinction")) | is.na(ig) | is.na(surv) |
    dates_inconnues_vue(vue, "sinistres", "date_survenance")[i_s] %in% TRUE
  if (any(nd)) return(arreter("parametre_non_determine", sort(rf$id_dossier[nd], method = "radix")[1L]))
  # assiette de l'affiliation qui couvre la survenance (une par rente, plus petit dossier en cause)
  aa <- .assiette_affiliation(vue, vv("sinistres", "id_assure")[i_s], vv("garanties_souscrites", "id_contrat")[ig],
                              vv("garanties_souscrites", "college")[ig], surv, poste)
  # motif pris d'abord dans l'ordre du § 4.5, puis plus petit dossier en cause, tous segments (#327)
  if (any(!is.na(aa$arret))) {
    m <- c("affiliation_non_determinee", "assiette_non_determinee")
    en_cause <- lapply(m, function(x) !is.na(aa$arret) & aa$arret == x)
    h <- which(vapply(en_cause, any, NA))[1L]
    if (is.na(h)) interne("motif d'arr\u00eat de l'assiette hors de la liste du \u00a7 4.5")
    return(arreter(m[h], sort(rf$id_dossier[en_cause[[h]]], method = "radix")[1L]))
  }
  # assiette en attente d'un refus de lecture D03c (levé après les arrêts du calcul) : 0 d'ici là
  assiette <- ifelse(is.na(aa$assiette) & !is.na(aa$refus), 0, aa$assiette)
  s2_d <- hypotheses_vue_unites(vue, .REFERENTIEL_RENTE, poste, "engagement", length(ud), lectures)
  codes_r <- joindre_codes(ifelse(aa$d03c, "D03c", ""), s2_d[apparier_cles(rf$id_dossier, ud)])
  # unités à valoriser et date de décès conventionnelle t_u (règle de P4)
  uv <- .unites_a_valoriser(unites)
  nu <- nrow(uv)
  date_deces <- .date_deces_conventionnelle(uv, parametres$date_deces, a, interne)
  p_rente <- .poste_methode(catalogue, garantie, "vap_rente")
  p_echus <- .poste_methode(catalogue, garantie, "termes_echus_non_payes")
  # rentes transposées de l'unité i (bénéficiaire de la rente, champ famille_connue des rentes à
  # constituer : lignes de .gabarit_rente_constituer()), valorisées par .rentes_calcul() ; arrêt :
  # plus petit dossier de l'unité ; refus de lecture différés, levés après toutes les unités
  refus_calc <- list()
  res <- vector("list", nu)
  for (i in seq_len(nu)) {
    k <- which(rf$segment == uv$segment[i])
    t_u <- as.numeric(date_deces[i])
    debut <- as.numeric(ajouter_mois(as.numeric(.premier_du_mois(date_deces[i])), 1L))
    evolution <- (1 + e)^duree_annees(structure(surv[k], class = "Date"), date_deces[i], conventions)
    d_u <- unique(rf$id_dossier[k])
    lignes <- cbind(.gabarit_rente_constituer(rf$id_rente[k], rf$id_dossier[k], as.character(rk$id_membre[k]),
                                              dos_sin[rf$ligne_dossier[k]]),
                    data.frame(ig = ig[k], debut_service = debut, assiette = assiette[k] * evolution, poids = 1, fictif = FALSE,
                               f_lien = NA_character_, f_naissance = structure(NA_real_, class = "Date"), f_sexe = NA_character_,
                               f_situation = NA_character_, second_deces_nd = FALSE,
                               deces_beneficiaire = structure(NA_real_, class = "Date"), decalage = t_u - surv[k],
                               stringsAsFactors = FALSE))
    calc <- .rentes_calcul(vue, plan, tables, catalogue, garantie, poste, p_rente, p_echus,
                           constituer = list(unites = data.frame(cle = d_u, id_sinistre = dos_sin[apparier_cles(d_u, dos_id)],
                                                                 stringsAsFactors = FALSE),
                                             rentes = lignes, decl = parametres, loi_fictif = NULL),
                           second_moment = TRUE)
    if (!is.na(calc$arret)) return(arreter(calc$arret, calc$identifiant))
    if (!is.null(calc$refus)) {
      refus_calc[[length(refus_calc) + 1L]] <- calc$refus
      next
    }
    j <- apparier_cles(rf$id_rente[k], calc$rentes$id_rente)
    x <- calc$rentes[j, , drop = FALSE]
    # variance de la valeur des flux futurs de chaque rente (#332 ; spécification de B5f, § 3.2 et
    # § 3.4) : rente vide 0, mélange D03a compris (.rentes_calcul()) ; arrêtée : NA
    res[[i]] <- list(futurs = x$valeur_futurs, echus = x$valeur_echus,
                     variance = .variance_rente(x$moment2_futurs, x$valeur_futurs), statut = x$statut,
                     codes = joindre_codes(paste(c(x$codes_futurs, x$codes_echus, codes_r[k]), collapse = ";")),
                     hors_axes = any(x$hors_axes_lu), dossiers = length(d_u))
  }
  # refus de lecture différés : tous les R2 (D03c, puis ceux du calcul par rente) avant tout R1
  # (spécification de B2, § 6.2 ; règle de P6)
  refus_d03c <- any(!is.na(aa$refus))
  if (refus_d03c || length(refus_calc)) {
    if (refus_d03c) .refuser_lecture_d03c(aa, poste, "R2")
    for (f in refus_calc) f("R2")
    if (refus_d03c) .refuser_lecture_d03c(aa, poste, "R1")
    for (f in refus_calc) f("R1")
    interne("refus de lecture diff\u00e9r\u00e9 non lev\u00e9")
  }
  # coût par unité (§ 4.1, § 4.3) et diagnostics de la fenêtre (§ 4.5) ; en dernier, montant_non_fini
  m <- .moyenne_fenetre(res, "variance_rentes_non_definie")
  if (is.null(m)) return(arreter("montant_non_fini", NA_character_))
  hypotheses <- vapply(res, function(x) x$codes, "")
  statut <- vapply(seq_len(nu), function(i) {
    jugement <- e != 0 || nzchar(hypotheses[i]) || res[[i]]$hors_axes
    statut_le_plus_faible(c("approximation_numerique", res[[i]]$statut, if (jugement) "jugement_expert"))
  }, "")
  compte <- function(x) vapply(uv$segment, function(s) sum(x == s), 0L, USE.NAMES = FALSE)
  sans_rente <- fn$segment[is.na(apparier_cles(paste(fn$segment, fn$id_dossier, sep = "\r"), avec_rente))]
  # dossiers exclus, puis rentes exclues d'un dossier retenu
  fx <- fd[fd$exclu, , drop = FALSE]
  exclus <- data.frame(segment = c(fx$segment, exclues$segment), id_dossier = c(fx$id_dossier, exclues$id_dossier),
                       precision = c(rep("", nrow(fx)), paste0(";id_rente=", exclues$id_rente, recycle0 = TRUE)),
                       stringsAsFactors = FALSE)
  sortie <- data.frame(segment = uv$segment, survenance = uv$survenance, valeur = m$valeur, valeur_futurs = m$futurs,
                       valeur_echus = m$echus, date_deces_conventionnelle = date_deces,
                       dossiers_fenetre = vapply(res, function(x) x$dossiers, 0L), rentes_fenetre = m$nombre,
                       variance_processus = m$variance_processus, variance_estimation = m$variance_estimation,
                       motif_variance = m$motif_variance, statut_resultat = statut, hypotheses_defaut = hypotheses,
                       cv_valeurs_fenetre = m$cv, valeur_max_fenetre = m$max, exclus_engagement_fenetre = compte(exclus$segment),
                       dossiers_sans_rente_fenetre = compte(sans_rente), sinistres_sans_dossier_fenetre = compte(df$sans_dossier),
                       stringsAsFactors = FALSE)
  list(unites = sortie[names(.unites_vap_moyenne_vides())], arret = NA, refus_ligne = expose,
       indicateurs = .indicateurs_fenetre_exclu(exclus, poste, garantie))
}
