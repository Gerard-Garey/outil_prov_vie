# Module `calculer_provisions` (orchestration ; ADR 0006 ; ADR 0010, points 1, 4 à 7, 10 et 11 ;
# ADR 0011, point 4 ; spécification de B2, docs/specifications/b2-capital-deces-v1.md, § 6 et
# § 7.7) : point d'entrée unique calculer_provisions(donnees, plan, tables = list(),
# provenance = NULL), table des étapes ETAPES, restitution par segment et totaux, enjeu par
# poste, objet resultat_provie et rejeu d'une fiche (rejouer_fiche()). Aucun calcul de poste :
# les postes sont calculés par les familles (`engagement`, `risque_en_cours`) ; l'orchestration
# assemble leurs sorties, les somme par segment et par garantie, et écrit la fiche.
# Peut appeler tous les modules sauf `lecture` et `simulation` (graphe du point 1). Ne parle
# pas (point 12), hors des méthodes print.* et format.*. Aucun tirage en B2 : la graine du plan
# est consignée dans la fiche (point 21). Code ASCII hors commentaires (M112).
# Convention de ce fichier : une fonction dont le nom commence par un point est un
# auxiliaire du module ; la concordance documentation <-> code ne recense que les autres.

# --- Constantes ------------------------------------------------------------------

# Table des étapes (ADR 0010, point 4 ; spécification de B2, § 7.7) : calculer_provisions() la
# suit dans l'ordre, par une séquence d'appels explicite (aucun appel dynamique). Ordre entre
# familles fixé par `actuary` (§ 7.7) : aucun lien croisé en B2, `engagement` avant
# `risque_en_cours`.
ETAPES <- data.frame(
  etape = c("plan", "tables", "vue", "declarations", "arrets", "engagement", "risque_en_cours", "segments",
            "agregats", "enjeu", "fiche", "empreinte_resultat", "empreinte_code"),
  module = c("plan", "tables", "donnees", "calculer_provisions", "garanties", "engagement", "risque_en_cours",
             "donnees", "calculer_provisions", "calculer_provisions", "plan", "rapport", "rapport"),
  fonction = c("canoniser_plan", "resoudre_tables", "vue_a_date", ".controler_declarations", "postes_a_arreter",
               "calculer_engagement", "calculer_risque_en_cours", "segments_vue", ".agreger", ".enjeu_par_poste",
               "construire_fiche", "empreinte_resultat", "empreinte_code"),
  condition = c("toujours", "toujours", "toujours",
                "toujours ; refus declaration_manquante si declarations_requises n'est pas vide",
                "toujours", "chaque poste de la famille engagement au p\u00e9rim\u00e8tre",
                "chaque poste de la famille risque_en_cours au p\u00e9rim\u00e8tre",
                "toujours (vide sans segmentation d\u00e9clar\u00e9e)", "toujours", "toujours", "toujours", "toujours",
                "toujours"),
  stringsAsFactors = FALSE)

# Préfixe de motif_arret d'un total arrêté (spécification de B2, § 6.1) : « poste_arrete: »
# suivi des postes arrêtés de la garantie, triés, joints par « ; ».
PREFIXE_TOTAL_ARRETE <- "poste_arrete:"
# Motif d'arrêt né de la somme commune (somme_montants() de `outils` ; spécification de B2, § 6.1,
# § 6.2, § 6.4, erratum v1.0.26, #190, M847) : poste dont une cellule de segment n'est pas finie
# (.arreter_segments_non_finis()) ; cellule `total` dont la somme des postes calculés n'est pas
# finie, arrêtée seule (sans le préfixe « poste_arrete: »). Les familles le nomment en toutes
# lettres pour la somme de leurs unités.
.MOTIF_MONTANT_NON_FINI <- "montant_non_fini"
# Poste des totaux par garantie et par référentiel (ADR 0010, point 7 (f)).
POSTE_TOTAL <- "total"

# Usages de tables lus par chaque poste (fiche$parametres_retenus$postes$usages_tables et
# tables exigées) : série TME par les trois postes du capital décès en comptes sociaux
# (indicateurs R132_3_1 de P1 et P2, A132_1 de P3, spécification de B2, § 3.5) ; table de
# mortalité du tarif par P3 individuel sous une méthode prospective (§ 2.3). `methodes` vide :
# toute méthode du champ.
.USAGES_POSTES <- data.frame(
  garantie = c("deces", "deces", "deces", "deces"),
  poste = c("sinistres_declares_non_regles", "capitaux_non_reclames", "provision_mathematique_temporaire_deces",
            "provision_mathematique_temporaire_deces"),
  champ = c("", "", "", "individuel"),
  methodes = c("", "", "", "prospective_prime_pure;prospective_prime_declaree"),
  usage = c("serie_tme", "serie_tme", "serie_tme", "mortalite_tarif"),
  stringsAsFactors = FALSE)
# Colonnes des paramètres retenus fixées en (4) (spécification de B2, § 2.8 : « celles des cinq
# autres sont fixées en (4) ») pour les deux qui n'ont pas de source dans le bilan en B2.
.COLONNES_PLAFONDS <- c("regle", "garantie", "poste", "valeur")
.COLONNES_COLONNES_ECRASEES <- c("table", "colonne")

# --- Point d'entrée --------------------------------------------------------------

# Calcule les provisions demandées par le plan `plan` sur la base `donnees` (liste nommée de
# data.frame, une table du dictionnaire par élément), avec les tables importées `tables` (liste
# nommée par identifiant d'objets table_provie) et la provenance des fichiers `provenance`
# (NULL ou liste nommée sérialisable, reprise dans la fiche). Suit ETAPES : plan validé et
# canonisé (le calcul lit le plan canonique, celui de la fiche) ; tables par usage, empreintes
# contrôlées ; vue à l'arrêté et bilan ; refus declaration_manquante si une déclaration est
# requise ; postes arrêtés par le bilan (postes_arretes des lignes de refus_tables) ; postes de
# la famille engagement, puis risque_en_cours (une ligne de portée ligne n'arrête que les postes
# dont une unité la lit : postes_arretes complété par .postes_arretes_ligne(), #72) ; segments ;
# poste dont une cellule de segment n'est pas finie arrêté entier (montant_non_fini, #190) ;
# cellules par segment et totaux ; enjeu par poste ; fiche ; empreintes du résultat et du code. Refus d'appel (refus_provie) :
# ceux du plan, des tables, de la vue et declaration_manquante ; un poste arrêté ne refuse rien
# (cellule `arrete`, ADR 0010, point 11). Rend un objet resultat_provie (CHAMPS_RESULTAT de
# `rapport`) : provisions et dossiers triés par leurs clés, échéanciers selon
# plan$restitution$echeanciers (NULL pour `aucun`), triangles et passage NULL en B2,
# indicateurs, bilan du module donnees complété, fiche de calcul.
calculer_provisions <- function(donnees, plan, tables = list(), provenance = NULL) {
  catalogue <- catalogue_garanties()
  # plan
  cp <- canoniser_plan(plan)
  postes_plan <- .postes_plan(cp, catalogue)
  # tables
  rt <- resoudre_tables(cp$tables, tables, .usages_exiges(postes_plan, cp, catalogue))
  # vue
  vue <- vue_a_date(donnees, cp$arrete, cp$donnees, cp$conventions)
  # declarations
  .controler_declarations(vue$bilan)
  # arrets
  arrets <- postes_a_arreter(catalogue, vue$bilan, cp$postes, parties_ligne())
  # engagement, puis risque_en_cours ; affectation par `sorties[i] <- list(...)` : une sortie NULL
  # garde sa position (`sorties[[i]] <- NULL` supprimerait l'élément et décalerait les suivants, #244)
  sorties <- vector("list", nrow(postes_plan))
  for (i in which(postes_plan$famille == "engagement")) {
    sorties[i] <- list(calculer_engagement(vue, cp, rt$tables, catalogue, postes_plan$garantie[i],
                                           postes_plan$poste[i]))
  }
  for (i in which(postes_plan$famille == "risque_en_cours")) {
    sorties[i] <- list(calculer_risque_en_cours(vue, cp, rt$tables, catalogue, postes_plan$garantie[i],
                                                postes_plan$poste[i]))
  }
  # garde : chaque poste a la sortie de sa famille (#244)
  .controler_sorties_familles(postes_plan, sorties)
  # segments
  segments <- segments_vue(vue, cp$perimetre$segmentations, postes_plan[c("garantie", "famille", "unite")])
  # agregats : poste dont une cellule de segment n'est pas finie arrêté entier (#190), puis cellules
  sorties <- .arreter_segments_non_finis(postes_plan, sorties, segments, names(cp$perimetre$segmentations))
  provisions <- .agreger(postes_plan, sorties, segments, names(cp$perimetre$segmentations), cp, catalogue)
  # postes exposés par leur famille à une ligne de portée ligne de refus_tables (attribut
  # `refus_ligne` de la cellule, arrêtée ou non, #72, #175 ; arret_refus_ligne()) : ajoutés à
  # postes_arretes
  arrets$refus_tables <- .postes_arretes_ligne(arrets$refus_tables, postes_plan, sorties)
  # enjeu
  bilan <- vue$bilan
  bilan$refus_tables <- arrets$refus_tables
  bilan$enjeu <- .enjeu_par_poste(bilan$enjeu, postes_plan, catalogue, arrets$refus_tables)
  bilan$segments <- segments
  dossiers <- do.call(rbind, c(list(.dossiers_vides_cp()), lapply(sorties, function(s) s$dossiers)))
  dossiers <- dossiers[order(dossiers$garantie, dossiers$referentiel, dossiers$poste, dossiers$id_dossier,
                             method = "radix"), COLONNES_DOSSIERS, drop = FALSE]
  rownames(dossiers) <- NULL
  indicateurs <- do.call(rbind, c(list(.indicateurs_vides_cp()), lapply(sorties, function(s) s$indicateurs)))
  rownames(indicateurs) <- NULL
  # fiche
  identifiants <- vapply(rt$tables, function(t) t$identifiant, "", USE.NAMES = FALSE)
  tables_fiche <- stats::setNames(rt$tables, identifiants)[!duplicated(identifiants)]
  fiche <- construire_fiche(cp, donnees, .parametres_retenus(postes_plan, sorties, rt, bilan, cp), tables_fiche, provenance)
  resultat <- structure(list(
    provisions = provisions,
    dossiers = dossiers,
    echeanciers = .echeanciers_restitues(sorties, cp$restitution$echeanciers),
    triangles = NULL,
    passage = NULL,
    indicateurs = indicateurs,
    donnees = bilan,
    fiche = fiche), class = "resultat_provie")
  # empreinte_resultat, empreinte_code
  resultat$fiche$empreintes$resultat <- empreinte_resultat(resultat)
  resultat$fiche$empreintes$code <- empreinte_code()
  resultat
}

# Rejoue une fiche de calcul (ADR 0007, point 6 ; ADR 0010, point 5 ; spécification de B2,
# § 2.1) : contrôles d'entrée du rejeu (`plan`, dans cet ordre : version de la fiche, refus
# version_discordante ; versions de R et de provie, signalées sans refus ; empreintes des
# données reçues et des tables, refus empreinte_discordante ou table_absente), puis un appel de
# calculer_provisions() sur le plan canonique de la fiche, les tables `tables` (liste nommée
# par identifiant) et la provenance de la fiche. Rend list(resultat : objet resultat_provie,
# signalements : data.frame (grandeur, fiche, courant) des versions différentes).
rejouer_fiche <- function(donnees, fiche, tables = list()) {
  controle <- controler_rejeu(fiche, donnees, tables)
  resultat <- calculer_provisions(donnees, fiche$plan, tables, fiche$empreintes$fichiers)
  list(resultat = resultat, signalements = controle$signalements)
}

# Décomptes du résultat (aucune somme : une somme est une quantité de `rapport`).
format.resultat_provie <- function(x, ...) {
  p <- x$provisions
  n <- function(d) if (is.null(d)) 0L else nrow(d)
  arretees <- if (is.null(p)) 0L else sum(p$statut_calcul == "arrete")
  totaux <- if (is.null(p)) 0L else sum(p$poste == POSTE_TOTAL & p$segmentation == "ensemble")
  f <- x$fiche
  c(paste0("r\u00e9sultat de calcul (arr\u00eat\u00e9 ", if (inherits(f$plan$arrete, "Date")) format(f$plan$arrete) else
             "non renseign\u00e9", ", repr\u00e9sentation ", f$empreintes$representation, ")"),
    paste0("  provisions : ", n(p), " cellule(s), dont ", arretees, " arr\u00eat\u00e9e(s) ; ", totaux,
           " total(aux) par garantie et r\u00e9f\u00e9rentiel"),
    paste0("  dossiers : ", n(x$dossiers), " ligne(s) ; \u00e9ch\u00e9anciers : ",
           if (is.null(x$echeanciers)) "non restitu\u00e9s" else paste0(n(x$echeanciers), " ligne(s)"),
           " ; indicateurs : ", n(x$indicateurs), " ligne(s)"),
    paste0("  empreinte du r\u00e9sultat : ", f$empreintes$resultat))
}

print.resultat_provie <- function(x, ...) {
  cat(format(x), sep = "\n")
  invisible(x)
}

# --- Étapes de l'orchestration ---------------------------------------------------

# Postes du plan canonique, dans l'ordre du catalogue : data.frame (garantie, referentiel,
# poste, famille, unite, provision) ; un poste par garantie du périmètre, par référentiel du
# périmètre et par ligne de postes.csv de la garantie ; `unite` : type des unités de calcul du
# poste (colonne `unite` du catalogue, spécification de B2, § 4.1, erratum v1.0.26).
.postes_plan <- function(cp, catalogue) {
  lignes <- list()
  for (g in cp$perimetre$garanties) for (r in cp$perimetre$referentiels) {
    cat_g <- catalogue$postes[catalogue$postes$code_garantie == g, , drop = FALSE]
    if (nrow(cat_g) == 0L) next
    lignes[[length(lignes) + 1L]] <- data.frame(
      garantie = g, referentiel = r, poste = cat_g$poste, famille = cat_g$famille, unite = cat_g$unite,
      provision = if (r == "comptes_sociaux") cat_g$provision_comptes_sociaux else rep("meilleure_estimation", nrow(cat_g)),
      stringsAsFactors = FALSE)
  }
  if (length(lignes) == 0L) {
    return(data.frame(garantie = character(0), referentiel = character(0), poste = character(0), famille = character(0),
                      unite = character(0), provision = character(0), stringsAsFactors = FALSE))
  }
  res <- do.call(rbind, lignes)
  rownames(res) <- NULL
  res
}

# Usages lus par un poste du plan (.USAGES_POSTES), identifiés par leur nom d'usage.
.usages_poste <- function(cp, garantie, poste) {
  u <- .USAGES_POSTES[.USAGES_POSTES$garantie == garantie & .USAGES_POSTES$poste == poste, , drop = FALSE]
  garde <- vapply(seq_len(nrow(u)), function(i) {
    if (!nzchar(u$methodes[i])) return(TRUE)
    m <- if (nzchar(u$champ[i])) cp$postes[[garantie]][[poste]][[u$champ[i]]]$methode else cp$postes[[garantie]][[poste]]$methode
    !is.null(m) && m %in% strsplit(u$methodes[i], ";", fixed = TRUE)[[1L]]
  }, NA)
  sort(unique(u$usage[garde]), method = "radix")
}

# Usages exigés par les postes du plan, pour resoudre_tables() : data.frame (usage, garantie,
# nature) ; nature de la série TME : `taux` ; autres usages : nature de usages_tables.csv.
.usages_exiges <- function(postes_plan, cp, catalogue) {
  lignes <- list()
  for (i in seq_len(nrow(postes_plan))) {
    g <- postes_plan$garantie[i]
    for (u in .usages_poste(cp, g, postes_plan$poste[i])) {
      nature <- if (u == USAGE_SERIE_TME) "taux" else
        catalogue$usages_tables$nature[catalogue$usages_tables$code_garantie == g & catalogue$usages_tables$usage == u]
      lignes[[length(lignes) + 1L]] <- data.frame(usage = u, garantie = g, nature = nature, stringsAsFactors = FALSE)
    }
  }
  if (length(lignes) == 0L) {
    return(data.frame(usage = character(0), garantie = character(0), nature = character(0), stringsAsFactors = FALSE))
  }
  res <- unique(do.call(rbind, lignes))
  rownames(res) <- NULL
  res
}

# Garde « poste sans sortie de famille » (#244, M877) : chaque poste du plan a la sortie de sa
# famille, construite par les boucles de calculer_provisions() ; .arreter_segments_non_finis(),
# .agreger() et .parametres_retenus() la lisent sans la tester. Un poste dont la famille n'a pas
# de boucle (le catalogue actuel n'en a pas : le plan refuse d'abord un poste sans schéma de
# paramètres) est une incohérence interne du package, non une entrée invalide : erreur interne
# nommant la garantie, le poste et la famille du premier poste en cause (et le nombre de postes
# sans sortie s'ils sont plusieurs). `sorties` est préallouée par position et les boucles
# l'affectent par `sorties[i] <- list(...)`, qui garde la position d'une sortie NULL (une
# affectation `sorties[[i]] <- NULL` supprimerait l'élément et décalerait les suivants : aucun
# NULL ne resterait à repérer) ; le contrôle de longueur est un filet : une liste de longueur
# différente de celle du plan est une erreur interne (la parenthèse sur la sortie NULL n'est
# donnée que pour une liste plus courte que le plan). Aucun effet sur l'objet retourné.
.controler_sorties_familles <- function(postes_plan, sorties) {
  if (length(sorties) != nrow(postes_plan)) {
    stop("erreur interne de provie : liste des sorties de famille de longueur ", length(sorties), " pour ",
         nrow(postes_plan), " poste(s) du plan",
         if (length(sorties) < nrow(postes_plan)) " (une sortie NULL a supprim\u00e9 un \u00e9l\u00e9ment)" else "",
         call. = FALSE)
  }
  sans <- which(vapply(sorties, is.null, NA))
  if (length(sans) > 0L) {
    i <- sans[1L]
    stop("erreur interne de provie : poste sans sortie de famille (garantie ", postes_plan$garantie[i], ", poste ",
         postes_plan$poste[i], ", famille ", postes_plan$famille[i],
         if (length(sans) > 1L) paste0(" ; ", length(sans), " postes sans sortie") else "", ")", call. = FALSE)
  }
  invisible(NULL)
}

# Refus declaration_manquante si le bilan de la vue demande une déclaration (spécification
# `donnees`, § 6, point 2 ; ADR 0010, sixième série) : `declarations_requises` est toujours vide
# dans le résultat. Une action `non_declaree` dans l'enjeu sans déclaration requise est une
# erreur de programmation (spécification `donnees`, § 4.6, critère 7).
.controler_declarations <- function(bilan) {
  dr <- bilan$declarations_requises
  if (nrow(dr) > 0L) {
    premiere <- paste(vapply(names(dr), function(n) paste0(n, " = ", as.character(dr[[n]][1L])), ""), collapse = ", ")
    refuser(paste0("calculer_provisions() : d\u00e9claration requise par le bilan, absente du plan (", nrow(dr),
                   " ligne(s) de declarations_requises ; premi\u00e8re : ", premiere, ")"),
            "declaration_manquante", module = "calculer_provisions", nombre = nrow(dr),
            identifiants = unique(as.character(dr[[2L]])))
  }
  if (any(bilan$enjeu$action %in% "non_declaree")) {
    stop("erreur interne de provie : action non_declaree dans l'enjeu sans d\u00e9claration requise", call. = FALSE)
  }
  invisible(NULL)
}

.dossiers_vides_cp <- function() {
  data.frame(id_dossier = character(0), id_sinistre = character(0), garantie = character(0), referentiel = character(0),
             poste = character(0), etat = character(0), date_entree_etat = structure(numeric(0), class = "Date"),
             montant = numeric(0), methode = character(0), statut_resultat = character(0),
             hypotheses_defaut = character(0), stringsAsFactors = FALSE)
}

.indicateurs_vides_cp <- function() {
  data.frame(regle = character(0), poste = character(0), garantie = character(0), valeur_regle = numeric(0),
             valeur_retenue = numeric(0), depassement = logical(0), detail = character(0), stringsAsFactors = FALSE)
}

# Unités de calcul d'une sortie de famille, du type `unite` déclaré par le catalogue (colonne
# `unite` de postes.csv, spécification de B2, § 4.1 et § 6.4, point 1, erratum v1.0.26) :
# data.frame (id_dossier, id_contrat, champ, montant, statut_resultat), une ligne par ligne de
# l'élément de même nom de la sortie ; `dossiers` : id_contrat lu dans les segments ;
# `contrats` : id_dossier NA. Un élément absent de la sortie ou un type hors de la liste du
# catalogue est une erreur de programmation (le catalogue est validé à la lecture).
.unites <- function(sortie, unite, segments) {
  x <- sortie[[unite]]
  if (is.null(x)) {
    stop("erreur interne de provie : sortie sans \u00e9l\u00e9ment ", unite, " (unit\u00e9 du poste)", call. = FALSE)
  }
  switch(unite,
    dossiers = {
      lignes_d <- segments[!is.na(segments$id_dossier), , drop = FALSE]
      data.frame(id_dossier = x$id_dossier, id_contrat = lignes_d$id_contrat[match(x$id_dossier, lignes_d$id_dossier)],
                 champ = rep("", nrow(x)), montant = x$montant, statut_resultat = x$statut_resultat,
                 stringsAsFactors = FALSE)
    },
    contrats = data.frame(id_dossier = rep(NA_character_, nrow(x)), id_contrat = x$id_contrat, champ = x$champ,
                          montant = x$montant, statut_resultat = x$statut_resultat, stringsAsFactors = FALSE),
    stop("erreur interne de provie : type d'unit\u00e9 inconnu (", unite, ")", call. = FALSE))
}

# Segment de chaque unité pour la segmentation `nom` : dossier par id_dossier, contrat par
# id_contrat (lignes de contrat des segments, id_dossier NA). Un segment indéterminé d'une
# unité valorisée est une erreur de programmation : unité absente des segments (la population
# des segments est la réunion sur les familles qui valorisent le type d'unité, segments_vue()),
# ou clé NA d'une règle sans segment désigné (les postes de B2 lisent sa clé : un refus l'aurait
# arrêté) ; une règle à segment désigné ne rend jamais NA (segment_non_determine, #89).
.segment_unites <- function(unites, segments, nom) {
  s <- segments[segments$segmentation == nom, , drop = FALSE]
  sd <- s[!is.na(s$id_dossier), , drop = FALSE]
  sc <- s[is.na(s$id_dossier), , drop = FALSE]
  res <- ifelse(is.na(unites$id_dossier), sc$segment[match(unites$id_contrat, sc$id_contrat)],
                sd$segment[match(unites$id_dossier, sd$id_dossier)])
  if (anyNA(res)) {
    stop("erreur interne de provie : segment ind\u00e9termin\u00e9 d'une unit\u00e9 valoris\u00e9e (segmentation ", nom, ")",
         call. = FALSE)
  }
  as.character(res)
}

# Arrêt du poste entier par une cellule de segment non finie (spécification de B2, § 6.2 et § 6.4,
# point 2, erratum v1.0.26, #190, M847, option (a)) : pour chaque poste calculé et chaque
# segmentation déclarée, somme commune (somme_montants()) des unités de chaque segment ; une somme
# non finie, le poste étant fini (un montant d'unité positif et un autre négatif : P3 collectif),
# arrête le poste entier sous montant_non_fini, sans identifiant : la sortie de la famille est
# remplacée par celle d'un poste arrêté, de même forme que l'arrêt par la famille (cellule
# `arrete`, montant, nombre de dossiers et statut de résultat NA ; dossiers, échéanciers et
# contrats vides : un poste arrêté n'a pas d'unités connues, § 6.4, point 2 ; indicateurs réduits
# aux lignes du plan, de poste `ensemble`, que l'arrêt par la famille garde aussi
# (methode_revalorisation_mixte d'`engagement`), celles qui dérivent des unités, de poste égal au
# poste calculé (R132_3_1, depot_cdc_echu, tarif_vie, A132_1, hors_axes_derniere_valeur), étant
# retirées) ; l'attribut `refus_ligne` est gardé. Les autres sorties sont rendues inchangées.
.arreter_segments_non_finis <- function(postes_plan, sorties, segments, noms_segmentations) {
  if (length(noms_segmentations) == 0L) return(sorties)
  for (i in seq_len(nrow(postes_plan))) {
    cel <- sorties[[i]]$cellules
    if (cel$statut_calcul == "arrete") next
    u <- .unites(sorties[[i]], postes_plan$unite[i], segments)
    if (nrow(u) == 0L) next
    non_fini <- FALSE
    for (nom in noms_segmentations) {
      seg <- .segment_unites(u, segments, nom)
      for (s in unique(seg)) non_fini <- non_fini || somme_montants(u$montant[seg == s])$non_fini
    }
    if (!non_fini) next
    cel$montant <- NA_real_
    cel$nombre_dossiers <- NA_integer_
    cel$statut_resultat <- NA_character_
    cel$statut_calcul <- "arrete"
    cel$motif_arret <- .MOTIF_MONTANT_NON_FINI
    attr(cel, "identifiant_arret") <- NA_character_
    sortie <- lapply(sorties[[i]], function(x) if (is.data.frame(x)) x[0L, , drop = FALSE] else x)
    ind <- sorties[[i]]$indicateurs
    if (!is.null(ind)) {
      sortie$indicateurs <- ind[ind$poste == "ensemble", , drop = FALSE]
      rownames(sortie$indicateurs) <- NULL
    }
    sortie$cellules <- cel
    sorties[[i]] <- sortie
  }
  sorties
}

# Cellules restituées (ADR 0010, points 6 et 7 ; spécification de B2, § 6.1 et § 7.7) :
#   - par poste du plan, la cellule `ensemble` de la famille (niveau `calcul`) ;
#   - par segmentation déclarée et par segment où le poste a au moins une unité (du type de la
#     colonne `unite` du catalogue, .unites()) : cellule de niveau `calcul`, somme des unités du
#     segment (sum(sort())), nombre de dossiers du segment, statut le plus faible de ses unités ; pour un poste à
#     champs (P3), méthode et statut de méthode des seuls champs présents dans le segment ; un
#     poste arrêté a une cellule `arrete` (montant et nombre NA, motif du poste) par segment
#     restitué pour un autre poste de la garantie et du référentiel ; les unités d'un poste
#     calculé sont contrôlées une fois (exclusivité du type, aucune unité en double, somme des
#     unités identique à la cellule `ensemble`), sinon erreur interne (§ 6.4, point 1, erratum
#     v1.0.26) ;
#   - par garantie, référentiel, segmentation (`ensemble` comprise) et segment : la cellule
#     `total` de niveau `agregat` (invariant (f)), somme des cellules `calcul` des postes
#     (sum(sort())), nombre de dossiers sommé, statut le plus faible ; arrêtée dès qu'un poste
#     de la garantie et du référentiel est arrêté (montant et nombre NA, motif
#     « poste_arrete: » et postes arrêtés triés joints par « ; »), jamais la somme des postes
#     calculés (§ 6.1) ; sinon, arrêtée seule si la somme des postes calculés n'est pas finie
#     (motif montant_non_fini, les postes restant calculés : § 6.1, erratum v1.0.26, #190).
#     Famille, provision, méthode et statut de méthode d'un total : NA.
# Une cellule de segment non finie d'un poste calculé est une erreur interne : le poste a été
# arrêté entier en amont (.arreter_segments_non_finis()) ; invariant vérifié à la fin : aucune
# cellule `calcule` de montant non fini, sinon erreur interne (M844).
# Rend le data.frame `provisions` (COLONNES_CELLULES), trié par garantie, référentiel, poste,
# segmentation, segment (sort radix).
.agreger <- function(postes_plan, sorties, segments, noms_segmentations, cp, catalogue) {
  cellules <- list()
  ajouter <- function(x) cellules[[length(cellules) + 1L]] <<- x
  for (i in seq_len(nrow(postes_plan))) {
    cel <- sorties[[i]]$cellules[COLONNES_CELLULES]
    attr(cel, "identifiant_arret") <- NULL
    attr(cel, "refus_ligne") <- NULL
    rownames(cel) <- NULL
    ajouter(cel)
  }
  segment_cellule <- function(cel, segmentation, segment, montant, nombre, methode, statut_methode, statut_resultat) {
    cel$segmentation <- segmentation
    cel$segment <- segment
    cel$montant <- as.double(montant)
    cel$nombre_dossiers <- as.integer(nombre)
    cel$methode <- methode
    cel$statut_methode <- statut_methode
    cel$statut_resultat <- statut_resultat
    cel
  }
  cles_gr <- unique(postes_plan[c("garantie", "referentiel")])
  for (k in seq_len(nrow(cles_gr))) {
    g <- cles_gr$garantie[k]
    r <- cles_gr$referentiel[k]
    idx <- which(postes_plan$garantie == g & postes_plan$referentiel == r)
    ens <- lapply(idx, function(i) cellules[[i]])
    arretes <- vapply(ens, function(x) x$statut_calcul == "arrete", NA)
    # unités de chaque poste calculé, contrôlées une fois par poste, segmentations déclarées ou
    # non (spécification de B2, § 6.4, point 1, erratum v1.0.26) ; un écart est une erreur de
    # programmation :
    #   (i) exclusivité : la sortie ne porte aucune ligne sous un autre type d'unité du catalogue
    #       que celui du poste (élément absent toléré) ;
    #   (iii) aucune unité en double (dossier ; contrat et champ) : chaque unité valorisée est
    #       restituée une fois par segmentation ;
    #   (ii) identité du montant : la somme commune des montants des unités (somme_montants())
    #       est identique, sans tolérance, au montant de la cellule `ensemble` rendue par la
    #       famille ; résultat exact par construction sous l'hypothèse que le total d'un poste
    #       est la somme commune de ses unités (ADR 0010, invariant 7 (a)).
    types_unite <- unique(catalogue$postes$unite)
    unites_poste <- vector("list", length(idx))
    for (j in seq_along(idx)) {
      if (arretes[j]) next
      i <- idx[j]
      u <- .unites(sorties[[i]], postes_plan$unite[i], segments)
      for (autre in setdiff(types_unite, postes_plan$unite[i])) {
        if (NROW(sorties[[i]][[autre]]) != 0L) {
          stop("erreur interne de provie : ", NROW(sorties[[i]][[autre]]), " ligne(s) de type ", autre,
               " dans la sortie du poste ", postes_plan$poste[i], " d'unit\u00e9 ", postes_plan$unite[i], call. = FALSE)
        }
      }
      if (anyDuplicated(paste(u$id_dossier, u$id_contrat, u$champ, sep = "\r"))) {
        stop("erreur interne de provie : unit\u00e9 en double dans la sortie du poste ", postes_plan$poste[i],
             call. = FALSE)
      }
      if (!identical(somme_montants(u$montant)$montant, ens[[j]]$montant)) {
        stop("erreur interne de provie : somme des unit\u00e9s diff\u00e9rente du montant de la cellule ensemble (poste ",
             postes_plan$poste[i], ")", call. = FALSE)
      }
      unites_poste[[j]] <- u
    }
    for (nom in noms_segmentations) {
      vus <- character(0)
      par_poste <- list()
      for (j in seq_along(idx)) {
        if (arretes[j]) next
        i <- idx[j]
        u <- unites_poste[[j]]
        if (nrow(u) == 0L) next
        seg <- .segment_unites(u, segments, nom)
        par_poste[[j]] <- list(u = u, seg = seg)
        vus <- c(vus, seg)
      }
      vus <- sort(unique(vus), method = "radix")
      for (j in seq_along(idx)) {
        i <- idx[j]
        cel <- ens[[j]]
        if (arretes[j]) {
          for (s in vus) ajouter(segment_cellule(cel, nom, s, NA_real_, NA_integer_, cel$methode, cel$statut_methode,
                                                 NA_character_))
          next
        }
        if (j > length(par_poste) || is.null(par_poste[[j]])) next
        u <- par_poste[[j]]$u
        seg <- par_poste[[j]]$seg
        for (s in sort(unique(seg), method = "radix")) {
          us <- u[seg == s, , drop = FALSE]
          methode <- cel$methode
          statut_methode <- cel$statut_methode
          champs <- intersect(CHAMPS_POSTE, us$champ)
          if (length(champs) > 0L) {
            decl <- cp$postes[[g]][[postes_plan$poste[i]]]
            m <- vapply(champs, function(ch) decl[[ch]]$methode, "", USE.NAMES = FALSE)
            methode <- paste(paste0(champs, ":", m), collapse = ";")
            st <- vapply(seq_along(champs), function(h) {
              statut_methode_catalogue(catalogue, g, postes_plan$poste[i], champs[h], m[h])
            }, "")
            statut_methode <- if (all(st == "recommandee")) "recommandee" else "alternative"
          }
          somme <- somme_montants(us$montant)
          if (somme$non_fini) {
            stop("erreur interne de provie : cellule de segment non finie du poste calcul\u00e9 ", postes_plan$poste[i],
                 " (.arreter_segments_non_finis())", call. = FALSE)
          }
          ajouter(segment_cellule(cel, nom, s, somme$montant, sum(!is.na(us$id_dossier)), methode, statut_methode,
                                  statut_le_plus_faible(us$statut_resultat)))
        }
      }
    }
    # totaux
    tout <- do.call(rbind, cellules)
    calc <- tout[tout$garantie == g & tout$referentiel == r & tout$niveau == "calcul", , drop = FALSE]
    motif_total <- if (any(arretes)) {
      paste0(PREFIXE_TOTAL_ARRETE, paste(sort(postes_plan$poste[idx][arretes], method = "radix"), collapse = ";"))
    } else NA_character_
    for (nom in c("ensemble", noms_segmentations)) {
      cs <- calc[calc$segmentation == nom, , drop = FALSE]
      for (s in sort(unique(cs$segment), method = "radix")) {
        c1 <- cs[cs$segment == s, , drop = FALSE]
        # total arrêté seul, sans poste arrêté (§ 6.1, erratum v1.0.26, #190, M847) : somme non
        # finie des postes calculés, chacun fini ; les autres cellules `total` restent calculées
        somme <- if (is.na(motif_total)) somme_montants(c1$montant) else NULL
        motif <- if (!is.null(somme) && somme$non_fini) .MOTIF_MONTANT_NON_FINI else motif_total
        arrete <- !is.na(motif)
        ajouter(data.frame(
          garantie = g, referentiel = r, poste = POSTE_TOTAL, famille = NA_character_, provision = NA_character_,
          segmentation = nom, segment = s, niveau = "agregat",
          montant = if (arrete) NA_real_ else somme$montant,
          nombre_dossiers = if (arrete) NA_integer_ else as.integer(sum(c1$nombre_dossiers)),
          methode = NA_character_, statut_methode = NA_character_,
          statut_resultat = if (arrete) NA_character_ else statut_le_plus_faible(c1$statut_resultat),
          statut_calcul = if (arrete) "arrete" else "calcule", motif_arret = motif,
          stringsAsFactors = FALSE)[COLONNES_CELLULES])
      }
    }
  }
  res <- if (length(cellules) == 0L) NULL else do.call(rbind, cellules)
  if (is.null(res)) return(NULL)
  res <- res[order(res$garantie, res$referentiel, res$poste, res$segmentation, res$segment, method = "radix"), ,
             drop = FALSE]
  rownames(res) <- NULL
  # invariant de l'objet (M844 ; spécification de B2, § 6.4, point 9, erratum v1.0.26) : aucune
  # cellule `calcule` ne porte un montant non fini ; un écart est une erreur de programmation
  if (any(res$statut_calcul == "calcule" & !is.finite(res$montant))) {
    stop("erreur interne de provie : cellule calcul\u00e9e de montant non fini (",
         paste(unique(res$poste[res$statut_calcul == "calcule" & !is.finite(res$montant)]), collapse = ", "), ")",
         call. = FALSE)
  }
  res
}

# postes_arretes des lignes de portée ligne de refus_tables (spécification `donnees` v1.9,
# § 9.2, erratum 1.9.4, (iii) ; erratum du projet de dictionnaire 1.6, § 11.5, #72, #175) :
# postes arrêtés par la règle (iii) (postes_a_arreter()) et postes exposés à la ligne (attribut
# `refus_ligne` de la cellule rendue par la famille, arrêtée ou non, indices dans refus_tables :
# condition (2) évaluée sans tenir compte des autres causes d'arrêt, indépendante de leur
# préséance), « garantie/poste » joints par « ; », triés ; NA si aucun. Les autres lignes sont
# rendues inchangées.
.postes_arretes_ligne <- function(refus_tables, postes_plan, sorties) {
  ajout <- vector("list", nrow(refus_tables))
  for (i in seq_len(nrow(postes_plan))) {
    for (j in attr(sorties[[i]]$cellules, "refus_ligne")) {
      ajout[[j]] <- c(ajout[[j]], paste(postes_plan$garantie[i], postes_plan$poste[i], sep = "/"))
    }
  }
  for (j in which(lengths(ajout) > 0L)) {
    deja <- if (is.na(refus_tables$postes_arretes[j])) character(0) else
      strsplit(refus_tables$postes_arretes[j], ";", fixed = TRUE)[[1L]]
    refus_tables$postes_arretes[j] <- paste(sort(unique(c(deja, ajout[[j]])), method = "radix"), collapse = ";")
  }
  refus_tables
}

# Enjeu par poste (spécification `donnees`, § 4.5, point 3 ; spécification de B2, § 6.4, point 7,
# erratum v1.0.13, et § 7.7) : chaque rangée de l'enjeu du bilan de poste `ensemble`, d'une
# garantie du plan et d'une table renseignée (motif autre que `ensemble`) est suivie d'une copie
# par poste de cette garantie au périmètre (ordre du catalogue), selon son action ; la copie
# porte le code du poste, les autres colonnes inchangées (sans partage entre postes) :
#   - `refus` : postes de la même garantie nommés dans `postes_arretes` des lignes de
#     `refus_tables` (complété par postes_a_arreter() et .postes_arretes_ligne()) de mêmes
#     `table`, `colonne` et `motif` (prédicat de l'arrêt, § 6.2, parties de ligne comprises) ;
#   - `exclure` : postes dont la famille est celle de la rangée (toute famille pour la famille
#     `ensemble`) qui lisent une colonne quelconque de la table de la rangée (lectures.csv) :
#     l'exclusion écarte la ligne entière ;
#   - `conserver` (et toute autre action) : postes de la famille de la rangée (toute famille
#     pour `ensemble`) qui lisent la table de la rangée et, quand elle est renseignée, sa colonne.
.enjeu_par_poste <- function(enjeu, postes_plan, catalogue, refus_tables) {
  if (nrow(enjeu) == 0L) return(enjeu)
  pp <- unique(postes_plan[c("garantie", "poste", "famille")])
  idx <- integer(0)
  poste <- character(0)
  for (i in seq_len(nrow(enjeu))) {
    idx <- c(idx, i)
    poste <- c(poste, enjeu$poste[i])
    if (!identical(enjeu$poste[i], "ensemble") || is.na(enjeu$table[i]) || !(enjeu$garantie[i] %in% pp$garantie)) next
    if (identical(enjeu$action[i], "refus")) {
      j_rt <- which(refus_tables$table == enjeu$table[i] & refus_tables$motif == enjeu$motif[i] &
                      (refus_tables$colonne %in% enjeu$colonne[i]))
      arretes <- unlist(strsplit(refus_tables$postes_arretes[j_rt][!is.na(refus_tables$postes_arretes[j_rt])], ";",
                                 fixed = TRUE), use.names = FALSE)
    }
    for (j in which(pp$garantie == enjeu$garantie[i])) {
      lit <- if (identical(enjeu$action[i], "refus")) {
        paste(pp$garantie[j], pp$poste[j], sep = "/") %in% arretes
      } else {
        # colonnes lues par le poste (colonnes_lues(), seule dérivation, #112), à la colonne près :
        # sans les parties de ligne (`parties` vide), règle de l'enjeu inchangée
        lues <- colonnes_lues(catalogue, pp$garantie[j], pp$poste[j], enjeu$table[i], list())
        regle_table <- identical(enjeu$action[i], "exclure")
        enjeu$famille[i] %in% c(pp$famille[j], "ensemble") && length(lues) > 0L &&
          (regle_table || is.na(enjeu$colonne[i]) || enjeu$colonne[i] %in% lues)
      }
      if (lit) {
        idx <- c(idx, i)
        poste <- c(poste, pp$poste[j])
      }
    }
  }
  res <- enjeu[idx, , drop = FALSE]
  res$poste <- poste
  rownames(res) <- NULL
  res
}

# Échéanciers restitués (ADR 0010, point 6) selon plan$restitution$echeanciers : NULL pour
# `aucun` ; toutes les lignes pour `tous` ; sinon les lignes dont la clé (dossier ou contrat)
# est déclarée. Triés par référentiel, poste, clé, date, type de flux (sort radix, stable).
.echeanciers_restitues <- function(sorties, restitution) {
  if (identical(restitution, "aucun")) return(NULL)
  e <- do.call(rbind, lapply(sorties, function(s) s$echeanciers[COLONNES_ECHEANCIERS]))
  if (is.null(e)) return(NULL)
  if (!identical(restitution, "tous")) e <- e[e$cle %in% restitution, , drop = FALSE]
  e <- e[order(e$referentiel, e$poste, e$cle, as.numeric(e$date), e$type_flux, method = "radix"), , drop = FALSE]
  rownames(e) <- NULL
  e
}

# Texte canonique d'une liste (ecrire_liste(), relu par lire_liste()), en chaîne UTF-8.
.texte_liste <- function(x) {
  t <- rawToChar(ecrire_liste(x))
  Encoding(t) <- "UTF-8"
  t
}

# Paramètres retenus de la fiche (ADR 0010, point 10 ; spécification de B2, § 2.8) :
#   postes : une ligne par poste du plan (garantie, referentiel, poste, famille, methode,
#     statut_methode de la cellule `ensemble` ; parametres : texte canonique de
#     list(declaration = déclaration du poste au plan, identifiant_arret = plus petit dossier ou
#     contrat en cause d'un arrêt né de la famille, NULL sinon) ; usages_tables : identifiants
#     des tables lues, triés, joints par « ; »), puis une ligne `total` par garantie et
#     référentiel (famille, méthode et statut NA ; parametres : texte canonique de
#     list(postes = postes sommés)) ;
#   tables : lignes de resoudre_tables() ;
#   hypotheses_defaut, exclusions : ceux du bilan ;
#   plafonds : aucun plafond appliqué en B2 (regle, garantie, poste, valeur) ;
#   colonnes_ecrasees : aucune en B2 (table, colonne) ;
#   tables_absentes : tables facultatives absentes (table).
.parametres_retenus <- function(postes_plan, sorties, rt, bilan, cp) {
  ident <- stats::setNames(rt$parametres$identifiant, rt$parametres$usage)
  lignes <- lapply(seq_len(nrow(postes_plan)), function(i) {
    cel <- sorties[[i]]$cellules
    g <- postes_plan$garantie[i]
    p <- postes_plan$poste[i]
    id_arret <- attr(cel, "identifiant_arret")
    usages <- .usages_poste(cp, g, p)
    data.frame(garantie = g, referentiel = postes_plan$referentiel[i], poste = p, famille = postes_plan$famille[i],
               methode = cel$methode, statut_methode = cel$statut_methode,
               parametres = .texte_liste(list(declaration = cp$postes[[g]][[p]],
                                              identifiant_arret = if (is.null(id_arret) || is.na(id_arret)) NULL else id_arret)),
               usages_tables = paste(sort(unique(unname(ident[usages])), method = "radix"), collapse = ";"),
               stringsAsFactors = FALSE)
  })
  cles_gr <- unique(postes_plan[c("garantie", "referentiel")])
  for (k in seq_len(nrow(cles_gr))) {
    sommes <- postes_plan$poste[postes_plan$garantie == cles_gr$garantie[k] & postes_plan$referentiel == cles_gr$referentiel[k]]
    lignes[[length(lignes) + 1L]] <- data.frame(
      garantie = cles_gr$garantie[k], referentiel = cles_gr$referentiel[k], poste = POSTE_TOTAL, famille = NA_character_,
      methode = NA_character_, statut_methode = NA_character_, parametres = .texte_liste(list(postes = sommes)),
      usages_tables = "", stringsAsFactors = FALSE)
  }
  postes <- do.call(rbind, lignes)
  rownames(postes) <- NULL
  vide <- function(colonnes) {
    stats::setNames(as.data.frame(lapply(colonnes, function(x) character(0)), stringsAsFactors = FALSE), colonnes)
  }
  plafonds <- vide(.COLONNES_PLAFONDS)
  plafonds$valeur <- numeric(0)
  list(postes = postes, tables = rt$parametres, hypotheses_defaut = bilan$hypotheses_defaut,
       exclusions = bilan$exclusions, plafonds = plafonds, colonnes_ecrasees = vide(.COLONNES_COLONNES_ECRASEES),
       tables_absentes = data.frame(table = as.character(bilan$tables_absentes), stringsAsFactors = FALSE))
}
