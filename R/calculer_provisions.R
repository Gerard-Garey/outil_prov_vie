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
# `risque_en_cours`. Poste combiné (ADR 0013, point 9 ; spécification de B3b, § D.12) : trois
# lignes après `risque_en_cours`, une par appel de composante et une pour la combinaison.
ETAPES <- data.frame(
  etape = c("plan", "tables", "vue", "declarations", "arrets", "engagement", "risque_en_cours", "composante_triangle",
            "composante_engagement", "combinaison", "segments", "agregats", "enjeu", "fiche", "empreinte_resultat",
            "empreinte_code"),
  module = c("plan", "tables", "donnees", "calculer_provisions", "garanties", "engagement", "risque_en_cours", "triangle",
             "engagement", "calculer_provisions", "donnees", "calculer_provisions", "calculer_provisions", "plan",
             "rapport", "rapport"),
  fonction = c("canoniser_plan", "resoudre_tables", "vue_a_date", ".controler_declarations", "postes_a_arreter",
               "calculer_engagement", "calculer_risque_en_cours", "composante_triangle", "composante_engagement",
               ".combiner_produit", "segments_vue", ".agreger", ".enjeu_par_poste", "construire_fiche",
               "empreinte_resultat", "empreinte_code"),
  condition = c("toujours", "toujours", "toujours",
                "toujours ; refus declaration_manquante si declarations_requises n'est pas vide",
                "toujours", "chaque poste de la famille engagement au p\u00e9rim\u00e8tre",
                "chaque poste de la famille risque_en_cours au p\u00e9rim\u00e8tre",
                "chaque poste combin\u00e9 au p\u00e9rim\u00e8tre", "chaque poste combin\u00e9 au p\u00e9rim\u00e8tre",
                "chaque poste combin\u00e9 au p\u00e9rim\u00e8tre",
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
# mortalité du tarif par P3 individuel sous une méthode prospective (§ 2.3) ; série TME par le
# poste des tardifs (indicateur R132_3_1 de sa composante cout_moyen, spécification de B3b,
# § C.12 et § D.12) et par le poste des capitaux dus au second décès (indicateur R132_3_1, spécification de
# B6, § 7.3 ; #431). `methodes` vide : toute méthode du champ.
.USAGES_POSTES <- data.frame(
  garantie = c("deces", "deces", "deces", "deces", "deces", "deces", "double_effet"),
  poste = c("sinistres_declares_non_regles", "capitaux_non_reclames", "provision_mathematique_temporaire_deces",
            "provision_mathematique_temporaire_deces", "tardifs", "maintien_garantie_deces", "capitaux_dus"),
  champ = c("", "", "", "individuel", "", "", ""),
  methodes = c("", "", "", "prospective_prime_pure;prospective_prime_declaree", "", "", ""),
  usage = c("serie_tme", "serie_tme", "serie_tme", "mortalite_tarif", "serie_tme", "serie_tme", "serie_tme"),
  stringsAsFactors = FALSE)
# Colonnes des paramètres retenus fixées en (4) (spécification de B2, § 2.8 : « celles des cinq
# autres sont fixées en (4) ») pour les deux qui n'ont pas de source dans le bilan en B2.
.COLONNES_PLAFONDS <- c("regle", "garantie", "poste", "valeur")
# Règles d'indicateur dont les lignes forment les plafonds retenus (ADR 0007 ; spécification de B5,
# § 5.10, point 2 ; #345) : une ligne de plafonds par ligne d'indicateur de ces règles.
.REGLES_PLAFONDS <- "ANC_143_12"
# Règles d'indicateur dont les lignes signalent la base, non un calcul sous un référentiel : restituées
# une fois par poste, avec son premier référentiel (.indicateurs_restitues() ; spécification de B5c,
# § 9.4 ; #106).
.REGLES_PAR_POSTE <- "maintien_deces_presume"
# Colonnes du champ `survenances` de l'objet retourné (ADR 0013, point 15 ; M945 ; spécification
# de B3b, § D.10), dans cet ordre : colonnes génériques de l'orchestration, puis colonnes de
# chaque composante, préfixées par « <composante>_ » (Q-surv, M979) : nombre (§ D.4, point 2),
# cout_moyen (§ C.12, 12 colonnes par unité et 6 de diagnostic). Étendue par la branche qui
# ajoute une composante. Tardifs des rentes (spécification de B4c, § 5.5 ; QB4c-5 (a), M1163 ;
# #328) : colonnes des facteurs du nombre (deces, taux_ouverture) et du coût d'une rente tardive
# (valeur_futurs, valeur_echus, rentes_fenetre, cv_valeurs_fenetre, valeur_max_fenetre,
# dossiers_sans_rente_fenetre, sinistres_sans_dossier_fenetre), après celles de la composante,
# NA pour le poste des tardifs du décès ; les autres colonnes de la composante cout_moyen des
# rentes sont réemployées à sens égal.
COLONNES_SURVENANCES <- c(
  "garantie", "referentiel", "poste", "segmentation", "segment", "survenance", "debut", "fin", "methode", "montant",
  "statut_resultat", "ecart_type", "ecart_type_processus", "ecart_type_estimation", "motif_ecart_type",
  "nombre_valeur", "nombre_statut_resultat", "nombre_variance_processus", "nombre_variance_estimation",
  "nombre_motif_variance", "nombre_diagonale", "nombre_ultime", "nombre_retiree", "nombre_deces",
  "nombre_taux_ouverture",
  "cout_moyen_valeur", "cout_moyen_capital_moyen", "cout_moyen_facteur_revalorisation", "cout_moyen_facteur_issue",
  "cout_moyen_facteur_frais", "cout_moyen_date_deces_conventionnelle", "cout_moyen_dossiers_fenetre",
  "cout_moyen_variance_processus", "cout_moyen_variance_estimation", "cout_moyen_motif_variance",
  "cout_moyen_statut_resultat", "cout_moyen_hypotheses_defaut", "cout_moyen_capitaux_reconstitues_fenetre",
  "cout_moyen_part_sans_suite_observee", "cout_moyen_cv_capitaux_fenetre", "cout_moyen_capital_max_fenetre",
  "cout_moyen_exclus_engagement_fenetre", "cout_moyen_dossiers_iad_fenetre", "cout_moyen_valeur_futurs",
  "cout_moyen_valeur_echus", "cout_moyen_rentes_fenetre", "cout_moyen_cv_valeurs_fenetre", "cout_moyen_valeur_max_fenetre",
  "cout_moyen_dossiers_sans_rente_fenetre", "cout_moyen_sinistres_sans_dossier_fenetre")
# Colonnes génériques du champ `survenances` (les 15 premières de COLONNES_SURVENANCES).
.COLONNES_SURVENANCES_GENERIQUES <- COLONNES_SURVENANCES[seq_len(15L)]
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
# dont une unité la lit : postes_arretes complété par .postes_arretes_ligne(), #72) ; postes
# combinés (composantes et règle de combinaison, ADR 0013) ; segments ;
# poste dont une cellule de segment n'est pas finie arrêté entier (montant_non_fini, #190) ;
# cellules par segment et totaux ; enjeu par poste ; fiche ; empreintes du résultat et du code. Refus d'appel (refus_provie) :
# ceux du plan, des tables, de la vue et declaration_manquante ; un poste arrêté ne refuse rien
# (cellule `arrete`, ADR 0010, point 11). Rend un objet resultat_provie (CHAMPS_RESULTAT de
# `rapport`) : provisions et dossiers triés par leurs clés, survenances (unités des postes
# combinés, ADR 0013, point 15), échéanciers selon
# plan$restitution$echeanciers (NULL pour `aucun`), triangles selon plan$restitution$triangles
# (NULL pour `aucun` ; triangles lus par les postes combinés pour `postes`, .triangles_restitues()),
# passage NULL, indicateurs, bilan du module donnees complété, fiche de calcul.
calculer_provisions <- function(donnees, plan, tables = list(), provenance = NULL) {
  catalogue <- catalogue_garanties()
  # plan
  cp <- canoniser_plan(plan)
  postes_plan <- .postes_plan(cp, catalogue)
  # tables
  rt <- resoudre_tables(.tables_plan_eclatees(cp$tables), tables, .usages_exiges(postes_plan, cp, catalogue))
  rt$parametres <- .absences_declarees(rt$parametres, cp, postes_plan, catalogue)
  # lignes hausse_loi_maintien des tables de maintien résolues (spécification de B5e, § 2.3 et § 4.4) ;
  # elles et celles du contrôle passage <= maintien, faites juste après resoudre_tables(), relèvent
  # de l'étape `tables` de ETAPES (pas d'étape propre ; Q-253, décision du mainteneur du 17 décembre 2026)
  hausses <- .indicateurs_hausse_maintien(rt$tables, postes_plan, cp, catalogue)
  # contrôle passage <= maintien, une fois par couple (garantie, usage de part) résolu (spécification
  # de B5e, § 4.4) : signalement, lignes restituées après celles de hausse_loi_maintien du même poste
  passages <- .indicateurs_passage_maintien(rt$tables, postes_plan, cp, catalogue)
  hausses <- lapply(seq_along(hausses), function(i) {
    if (is.null(passages[[i]])) hausses[[i]] else if (is.null(hausses[[i]])) passages[[i]] else rbind(hausses[[i]], passages[[i]])
  })
  # vue
  vue <- vue_a_date(donnees, cp$arrete, cp$donnees, cp$conventions, .lecteurs_famille(postes_plan, catalogue))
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
  # composante_triangle, composante_engagement, combinaison : postes combinés (ADR 0013, points 5
  # à 9), règle de combinaison du catalogue ; triangles et motifs lus par chaque poste gardés pour
  # la restitution (`lus`, rang 5a), poste arrêté compris
  lus <- vector("list", nrow(postes_plan))
  for (i in which(postes_plan$famille == "combinaison")) {
    pp <- postes_plan[i, , drop = FALSE]
    comp <- .composantes_combinees(catalogue, pp)
    sorties[i] <- list(switch(attr(comp, "regle"),
      produit = {
        s1 <- composante_triangle(vue, cp, rt$tables, catalogue, pp$garantie, pp$poste, comp$nom[1L])
        lus[i] <- list(.triangles_lus(cp, pp, comp$nom[1L], s1))
        demande <- .unites_demandees(s1, arrets, pp)
        s2 <- if (is.null(demande)) NULL else
          composante_engagement(vue, cp, rt$tables, catalogue, pp$garantie, pp$poste, comp$nom[2L], demande, s1$population)
        .combiner_produit(cp, catalogue, arrets, pp, comp, s1, s2)
      },
      stop("erreur interne de provie : r\u00e8gle de combinaison ", attr(comp, "regle"), " sans branche", call. = FALSE)))
  }
  # garde : chaque poste a la sortie de sa famille (#244)
  .controler_sorties_familles(postes_plan, sorties)
  # segments
  # unités lignes de la vue seules (ADR 0013, point 12) : les unités `survenances` ont leurs
  # segments dans la sortie de leur poste
  pv <- postes_plan[postes_plan$unite %in% c("dossiers", "contrats"), c("garantie", "famille", "unite"), drop = FALSE]
  # unités d'unité `dossiers` sans dossier de la base (rentes à constituer, S3, #316), rangées comme
  # le dossier qu'elles désignent (élément unites_sans_dossier de la sortie de la famille)
  sans_dossier <- do.call(rbind, c(list(data.frame(cle = character(0), id_sinistre = character(0),
                                                   id_garantie_souscrite = character(0), stringsAsFactors = FALSE)),
                                   lapply(sorties, function(x) x$unites_sans_dossier)))
  segments <- segments_vue(vue, cp$perimetre$segmentations, pv, sans_dossier)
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
  bilan$segments <- segments[setdiff(names(segments), "nature")]
  dossiers <- do.call(rbind, c(list(.dossiers_vides_cp()), lapply(sorties, function(s) s$dossiers)))
  dossiers <- dossiers[order(dossiers$garantie, dossiers$referentiel, dossiers$poste, dossiers$id_dossier,
                             method = "radix"), COLONNES_DOSSIERS, drop = FALSE]
  rownames(dossiers) <- NULL
  # lignes hausse_loi_maintien, puis du contrôle passage <= maintien, d'un poste avant ses indicateurs
  # (spécification de B5e, § 4.4)
  indicateurs <- .indicateurs_restitues(postes_plan, sorties, hausses)
  survenances <- .survenances_restituees(sorties)
  # fiche
  identifiants <- vapply(rt$tables, function(t) t$identifiant, "", USE.NAMES = FALSE)
  tables_fiche <- stats::setNames(rt$tables, identifiants)[!duplicated(identifiants)]
  fiche <- construire_fiche(cp, donnees, .parametres_retenus(postes_plan, sorties, rt, bilan, cp, catalogue), tables_fiche,
                            provenance)
  resultat <- structure(list(
    provisions = provisions,
    dossiers = dossiers,
    survenances = survenances,
    echeanciers = .echeanciers_restitues(sorties, cp$restitution$echeanciers),
    triangles = .triangles_restitues(lus, cp$restitution$triangles),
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

# Décomptes du résultat (aucune somme : une somme est une quantité de `rapport`) ; `survenances` :
# nombre de lignes du champ, sans décompte par unité ; `triangles` : « non restitués » pour NULL
# (plan$restitution$triangles = aucun), sinon nombres de triangles et de lignes de motifs (#268).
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
    paste0("  survenances : ", n(x$survenances), " ligne(s)"),
    paste0("  triangles : ",
           if (is.null(x$triangles)) "non restitu\u00e9s" else
             paste0(length(x$triangles$triangles), " triangle(s), ", n(x$triangles$motifs), " ligne(s) de motifs")),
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
# poste (colonne `unite` du catalogue, spécification de B2, § 4.1, erratum v1.0.26) ; `provision` en
# comptes sociaux : provision_poste() de `garanties` (colonne du catalogue, ou `rattachement` du plan
# pour le maintien de la garantie décès ; spécification de B5c, § 7.1).
.postes_plan <- function(cp, catalogue) {
  lignes <- list()
  for (g in cp$perimetre$garanties) for (r in cp$perimetre$referentiels) {
    cat_g <- catalogue$postes[catalogue$postes$code_garantie == g, , drop = FALSE]
    if (nrow(cat_g) == 0L) next
    lignes[[length(lignes) + 1L]] <- data.frame(
      garantie = g, referentiel = r, poste = cat_g$poste, famille = cat_g$famille, unite = cat_g$unite,
      provision = if (r == "comptes_sociaux") {
        vapply(cat_g$poste, function(p) provision_poste(catalogue, g, p, cp$postes[[g]][[p]]), "", USE.NAMES = FALSE)
      } else rep("meilleure_estimation", nrow(cat_g)),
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

# Garanties du périmètre dont un poste lit assures.situation_familiale au catalogue, dans l'ordre
# de `postes_plan` (.postes_plan()) : argument `lecteurs_famille` de vue_a_date(), population de
# D03d (Q-196 (a), M1136 ; ADR 0010, annotation du 6 décembre 2026 ; spécification de B4b, § 3).
# Colonnes lues par colonnes_lues() de `garanties`, seule dérivation de ce qu'un poste lit. Vecteur
# character, vide si aucun poste ne la lit (poste rentes_a_constituer, #316 : rente_conjoint et
# rente_education) ; jamais NULL : l'orchestration transmet toujours la population. Un poste
# lecteur doit être le poste à champs dont le champ famille_inconnue porte la méthode
# .METHODE_FAMILLE_INCONNUE (catalogue) : la population de D03d est celle que lit ce champ, et le
# domaine de l'argument de vue_a_date() est celui de ces garanties ; un autre lecteur est une
# incohérence du catalogue, erreur interne (non un plan_invalide : constat C2 de l'audit de #116).
.METHODE_FAMILLE_INCONNUE <- "ouverture_ponderee"
.lecteurs_famille <- function(postes_plan, catalogue) {
  parties <- parties_ligne()
  lit <- vapply(seq_len(nrow(postes_plan)), function(i) {
    "situation_familiale" %in% colonnes_lues(catalogue, postes_plan$garantie[i], postes_plan$poste[i], "assures", parties)
  }, NA)
  cp <- catalogue$postes
  champ_inconnu <- vapply(seq_len(nrow(postes_plan)), function(i) {
    l <- cp[cp$code_garantie == postes_plan$garantie[i] & cp$poste == postes_plan$poste[i], , drop = FALSE]
    m <- methodes_poste(l$methodes, l$poste, "methodes", l$composantes)
    any(m$champ == "famille_inconnue" & m$methode == .METHODE_FAMILLE_INCONNUE)
  }, NA)
  if (any(lit & !champ_inconnu)) {
    i <- which(lit & !champ_inconnu)[1L]
    stop("erreur interne de provie : .lecteurs_famille() : le poste ", postes_plan$poste[i], " de ", postes_plan$garantie[i],
         " lit assures.situation_familiale sans champ famille_inconnue (", .METHODE_FAMILLE_INCONNUE, ")", call. = FALSE)
  }
  unique(as.character(postes_plan$garantie[lit]))
}

# Méthodes des postes de rente (ADR 0014, points 13 et 22) : leurs usages sont ceux des lois de
# sortie de la garantie (lois_garantie() de `garanties`, seule dérivation), non des lignes de
# .USAGES_POSTES (constat 9 de l'ADR 0014) ; la série TME est lue par le poste vap_rente
# (indicateurs A132_1, spécification de B4, § B.8).
.METHODES_RENTE_CP <- c("vap_rente", "termes_echus_non_payes")
# Méthodes du poste à champs des rentes à constituer (spécification de B4b, § 4.1) : usages des
# lois de sortie de la garantie, sans la série TME (aucun indicateur A132_1 : la PSAP vie n'a pas
# de règle de taux, D1).
.METHODES_CONSTITUER_CP <- c("vap_rente_reconstituee", "ouverture_ponderee")
# Méthode de la composante cout_moyen du poste des tardifs des rentes (spécification de B4c, § 5.1 ;
# #328) : chemin du champ famille_connue des rentes à constituer, mêmes usages (lois de sortie de la
# garantie, sans la série TME) ; tardifs du capital dû au second décès (spécification de B6b, § 7 et § 8.3 ; #446) : la
# mortalité du conjoint et la série TME (.tardifs_conjoint()).
.METHODES_TARDIFS_OUVERTURE_CP <- "vap_moyenne_ouverture"
# Méthode du poste des indemnités journalières en cours (spécification de B5, § 5.6 ; #345) : usages
# des lois de sortie de la garantie (même dérivation) et série TME (ligne ANC_143_12).
.METHODE_IJ_CP <- "vap_indemnites_journalieres"
# Méthode du poste de la provision d'invalidité en attente (spécification de B5e, § 5.3 et § 5.12 ;
# #391) : usages des lois de sortie de la garantie, série TME (ligne ANC_143_12), usage de part
# (.avec_parts()) et usages des lois de sortie de la garantie liée par le lien `passage`
# (garantie_liee_passage() de `garanties` : loi des rentes fictives).
.METHODE_PASSAGE_CP <- "passage_pondere"
# Absence déclarée d'une loi au plan (ADR 0014, point 14 ; M1021).
.ABSENCE_LOI_CP <- "aucun"

# Usages lus par un poste du plan (.USAGES_POSTES), identifiés par leur nom d'usage ; pour un
# poste de rente, usages des lois de sortie déclarés par une table (une table par sexe : usages
# « <usage>/F » et « <usage>/M » ; une absence déclarée n'est pas lue), plus serie_tme pour le
# poste vap_rente ; poste des rentes à constituer (champ famille_connue) et poste des tardifs des
# rentes (composante cout_moyen, .METHODES_TARDIFS_OUVERTURE_CP) : usages des lois de sortie. Poste
# dont une méthode déclarée est de METHODES_PART de `garanties` : usages de part en plus
# (.parts_poste(), spécification de B5e, § 4.3). Poste passage_pondere
# (.METHODE_PASSAGE_CP) : usages des lois de sortie de la garantie et de sa garantie liée par le lien
# `passage`, plus serie_tme (spécification de B5e, § 5.12). Poste dont la méthode est de
# METHODES_MAINTIEN_DECES (.lit_maintien_deces()) : usages_maintien_deces() de `garanties`
# (mortalité des assurés en arrêt de travail et, pour la méthode décomposée, lois des garanties liées ;
# spécification de B5c, § 10.4), plus la série TME (.USAGES_POSTES). Poste dont la méthode est de
# METHODES_DECES_CONJOINT ou de METHODES_OUVERTURE_CONJOINT (.lit_deces_conjoint()) : mortalité du conjoint, par sexe si elle est déclarée
# ainsi, et série TME (indicateurs A132_1 ou R132_3_1 ; spécification de B6, § 5.5 et § 7.3 ; #430). De même
# pour le poste des tardifs de la même garantie (.tardifs_conjoint() ; R132_3_1 ; spécification de B6b, § 8.5 ; #446).
.usages_poste <- function(cp, garantie, poste, catalogue) {
  if (.tardifs_conjoint(cp, garantie, poste) || .lit_deces_conjoint(cp, garantie, poste)) {
    return(sort(c(.usages_par_sexe(cp, USAGE_MORTALITE_CONJOINT), USAGE_SERIE_TME), method = "radix"))
  }
  m <- cp$postes[[garantie]][[poste]]$methode
  if (is.null(m) && !is.null(cp$postes[[garantie]][[poste]]$famille_connue$methode) &&
      cp$postes[[garantie]][[poste]]$famille_connue$methode %in% .METHODES_CONSTITUER_CP) {
    m <- cp$postes[[garantie]][[poste]]$famille_connue$methode
  }
  if (is.null(m) && !is.null(cp$postes[[garantie]][[poste]]$cout_moyen$methode) &&
      cp$postes[[garantie]][[poste]]$cout_moyen$methode %in% .METHODES_TARDIFS_OUVERTURE_CP) {
    m <- cp$postes[[garantie]][[poste]]$cout_moyen$methode
  }
  if (!is.null(m) && m %in% c(.METHODES_RENTE_CP, .METHODES_CONSTITUER_CP, .METHODES_TARDIFS_OUVERTURE_CP, .METHODE_IJ_CP,
                              .METHODE_PASSAGE_CP)) {
    res <- character(0)
    lois <- unique(lois_garantie(catalogue, garantie)$usage)
    if (m == .METHODE_PASSAGE_CP) lois <- unique(c(lois, lois_garantie(catalogue, garantie_liee_passage(catalogue, garantie))$usage))
    for (us in lois) {
      if (identical(cp$tables[[us]], .ABSENCE_LOI_CP)) next
      res <- c(res, .usages_par_sexe(cp, us))
    }
    if (m %in% c("vap_rente", .METHODE_IJ_CP, .METHODE_PASSAGE_CP)) res <- c(res, USAGE_SERIE_TME)
    return(.avec_parts(res, cp, garantie, poste, catalogue))
  }
  u <- .USAGES_POSTES[.USAGES_POSTES$garantie == garantie & .USAGES_POSTES$poste == poste, , drop = FALSE]
  garde <- vapply(seq_len(nrow(u)), function(i) {
    if (!nzchar(u$methodes[i])) return(TRUE)
    m <- if (nzchar(u$champ[i])) cp$postes[[garantie]][[poste]][[u$champ[i]]]$methode else cp$postes[[garantie]][[poste]]$methode
    !is.null(m) && m %in% strsplit(u$methodes[i], ";", fixed = TRUE)[[1L]]
  }, NA)
  maintien <- if (.lit_maintien_deces(cp, garantie, poste)) {
    usages_maintien_deces(catalogue, garantie, cp$postes[[garantie]][[poste]]$methode)
  }
  .avec_parts(c(u$usage[garde], maintien), cp, garantie, poste, catalogue)
}

# Le poste `poste` est celui des tardifs (composante cout_moyen de .METHODES_TARDIFS_OUVERTURE_CP) d'une garantie dont un
# poste déclare une méthode de METHODES_DECES_CONJOINT (capital dû au second décès ; spécification de B6b, § 7 ; #446).
.tardifs_conjoint <- function(cp, garantie, poste) {
  isTRUE(cp$postes[[garantie]][[poste]]$cout_moyen$methode %in% .METHODES_TARDIFS_OUVERTURE_CP) &&
    any(vapply(names(cp$postes[[garantie]]), function(p) .lit_deces_conjoint(cp, garantie, p), NA))
}

# Usages d'une table déclarée au plan canonique `cp` sous l'usage `usage` : « <usage>/F » et « <usage>/M »
# pour une table par sexe, l'usage sinon.
.usages_par_sexe <- function(cp, usage) {
  x <- cp$tables[[usage]]
  if (is.list(x) && identical(names(x), c("F", "M"))) paste0(usage, c("/F", "/M")) else usage
}

# Le poste `poste` de la garantie `garantie` déclare au plan canonique `cp` une méthode de
# METHODES_DECES_CONJOINT ou de METHODES_OUVERTURE_CONJOINT de `garanties` (méthode du poste, ou d'un de ses champs) :
# lecteur de la mortalité du conjoint survivant.
.lit_deces_conjoint <- function(cp, garantie, poste) {
  any(.methodes_du_poste(cp, garantie, poste) %in% c(METHODES_DECES_CONJOINT, METHODES_OUVERTURE_CONJOINT))
}

# Le poste `poste` de la garantie `garantie` déclare au plan canonique `cp` une méthode de
# METHODES_PART de `garanties` (méthode du poste, ou d'un de ses champs) : lecteur de la part.
.lit_part <- function(cp, garantie, poste) any(.methodes_du_poste(cp, garantie, poste) %in% METHODES_PART)

# Méthodes déclarées au plan canonique `cp` pour le poste `poste` de la garantie `garantie` (méthode du
# poste, ou de ses champs).
.methodes_du_poste <- function(cp, garantie, poste) {
  x <- cp$postes[[garantie]][[poste]]
  if (!is.null(x$methode)) x$methode else unlist(lapply(x, function(ch) if (is.list(ch)) ch$methode), use.names = FALSE)
}

# Parts de passage lues par le poste `poste` de la garantie `garantie` (parts_lues() de `garanties` :
# parts de la garantie, ou des garanties liées pour le maintien de la garantie décès ; spécification
# de B5c, § 9.3), une ligne par part, colonnes de parts_garantie() ; NULL si le poste n'en lit pas.
.parts_poste <- function(cp, garantie, poste, catalogue) {
  m <- intersect(.methodes_du_poste(cp, garantie, poste), METHODES_PART)
  unique(do.call(rbind, lapply(m, function(x) parts_lues(catalogue, garantie, x))))
}

# Usages `res` d'un poste, complétés des usages de part qu'il lit (.parts_poste()), triés (radix) et
# uniques.
.avec_parts <- function(res, cp, garantie, poste, catalogue) {
  sort(unique(c(res, .parts_poste(cp, garantie, poste, catalogue)$usage_part)), method = "radix")
}

# Le poste `poste` de la garantie `garantie` déclare au plan canonique `cp` une méthode de
# METHODES_MAINTIEN_DECES de `garanties` (poste sans champ ; spécification de B5c, § 10.2 ; #413) :
# lecteur de la mortalité des assurés en arrêt de travail et des garanties liées par le lien
# maintien_garantie_deces.
.lit_maintien_deces <- function(cp, garantie, poste) {
  m <- cp$postes[[garantie]][[poste]][["methode"]]
  !is.null(m) && m %in% METHODES_MAINTIEN_DECES
}

# Garantie dont la ligne de usages_tables.csv porte l'usage `usage` (sans suffixe de sexe) lu par le
# poste `poste` de la garantie `garantie` : la garantie du poste si elle a la ligne (série TME
# comprise, sans ligne) ; sinon la garantie liée par le lien `passage` (poste passage_pondere ;
# spécification de B5e, § 5.12), ou celle des garanties liées par le lien maintien_garantie_deces
# (garanties_liees_maintien() ; poste du maintien de la garantie décès ; spécification de B5c,
# § 10.1) qui a la ligne ; aucune ou plusieurs : erreur interne.
.garantie_usage <- function(cp, garantie, poste, usage, catalogue) {
  ut <- catalogue$usages_tables
  if (usage == USAGE_SERIE_TME || any(ut$code_garantie == garantie & ut$usage == usage)) return(garantie)
  if (identical(cp$postes[[garantie]][[poste]]$methode, .METHODE_PASSAGE_CP)) return(garantie_liee_passage(catalogue, garantie))
  if (!.lit_maintien_deces(cp, garantie, poste)) return(garantie)
  liees <- garanties_liees_maintien(catalogue, garantie)
  liees <- liees[vapply(liees, function(l) any(ut$code_garantie == l & ut$usage == usage), NA)]
  if (length(liees) != 1L) {
    stop("erreur interne de provie : .garantie_usage() : usage ", usage, " port\u00e9 par ", length(liees),
         " garantie(s) li\u00e9e(s) \u00e0 ", garantie, " (une attendue)", call. = FALSE)
  }
  liees
}

# Usages exigés par les postes du plan, pour resoudre_tables() : data.frame (usage, garantie,
# nature, axes, pas) ; série TME : nature `taux`, axes AXES_SERIE_TME de `tables` (seul format de
# nature taux, que lisent les indicateurs) ; autres usages : nature et formes d'axes admises de usages_tables.csv
# (spécification de B4, § B.25) ; pas : colonne `pas` de transitions.csv (spécification de B5b,
# § 5.6, erratum 0.1.2 ; M1266), lu sur les transitions de la garantie (lois_garantie() : transitions
# qui partent de ses états payeurs), NA pour un usage sans transition de la garantie (série TME
# comprise) ; usage de part : pas de la transition qui le porte (parts_garantie() ; spécification de
# B5e, § 4.3), contrôlé par resoudre_tables() comme celui d'une loi. Usage d'une loi de la garantie
# liée par le lien `passage` d'un poste passage_pondere (spécification de B5e, § 5.12), sans ligne de
# usages_tables.csv pour la garantie du poste : ligne de la garantie liée (garantie, nature, axes,
# pas de ses transitions) ; de même pour le lien maintien_garantie_deces (.garantie_usage() ;
# spécification de B5c, § 10.1). Usage qu'aucune transition ne porte
# (mortalité des assurés en arrêt de travail, mortalité du conjoint dont le décès ouvre un capital) : pas
# de PAS_USAGES_SANS_TRANSITION de `garanties`, contrôlé par resoudre_tables() comme celui d'une loi
# (ADR 0014, point 13, annotations des 22 et 24 décembre 2026 ; #413, #430).
.usages_exiges <- function(postes_plan, cp, catalogue) {
  lignes <- list()
  ut <- catalogue$usages_tables
  for (i in seq_len(nrow(postes_plan))) {
    g0 <- postes_plan$garantie[i]
    for (u in .usages_poste(cp, g0, postes_plan$poste[i], catalogue)) {
      # usage d'une table par sexe (« <usage>/F », « <usage>/M ») : nature et axes de l'usage
      base <- sub("/[FM]$", "", u)
      g <- .garantie_usage(cp, g0, postes_plan$poste[i], base, catalogue)
      lg <- lois_garantie(catalogue, g)
      pg <- parts_garantie(catalogue, g)
      j <- ut$code_garantie == g & ut$usage == base
      nature <- if (u == USAGE_SERIE_TME) "taux" else ut$nature[j]
      axes <- if (u == USAGE_SERIE_TME) AXES_SERIE_TME else ut$axes[j]
      # pas de l'usage (transitions.csv ; M1266) : un seul par usage et par garantie, NA sans
      # transition de la garantie, sauf un usage de PAS_USAGES_SANS_TRANSITION (pas déclaré)
      pas <- unique(c(lg$pas[lg$usage == base], pg$pas[pg$usage_part == base],
                      unname(PAS_USAGES_SANS_TRANSITION[names(PAS_USAGES_SANS_TRANSITION) == base])))
      if (length(pas) > 1L) {
        stop("erreur interne de provie : .usages_exiges() : usage ", base, " \u00e0 plusieurs pas (",
             g, ")", call. = FALSE)
      }
      if (length(pas) == 0L) pas <- NA_character_
      lignes[[length(lignes) + 1L]] <- data.frame(usage = u, garantie = g, nature = nature, axes = axes, pas = pas,
                                                  stringsAsFactors = FALSE)
    }
  }
  if (length(lignes) == 0L) {
    return(data.frame(usage = character(0), garantie = character(0), nature = character(0), axes = character(0),
                      pas = character(0), stringsAsFactors = FALSE))
  }
  res <- unique(do.call(rbind, lignes))
  rownames(res) <- NULL
  res
}

# Section `tables` du plan canonique, telle que la lit resoudre_tables() de `tables` (seule
# résolution) : une entrée de table par sexe d'un usage de rente (list(F, M) ; spécification de
# B4, § B.2, QB6) est éclatée sous les usages « <usage>/F » et « <usage>/M » ; une absence
# déclarée (« aucun ») n'est pas résolue. Plan sans usage de rente : section inchangée.
.tables_plan_eclatees <- function(pt) {
  eclatees <- list()
  for (nom in names(pt)) {
    x <- pt[[nom]]
    if (identical(x, .ABSENCE_LOI_CP)) next
    if (is.list(x) && identical(names(x), c("F", "M"))) {
      eclatees[[paste0(nom, "/F")]] <- x$F
      eclatees[[paste0(nom, "/M")]] <- x$M
    } else {
      eclatees[[nom]] <- x
    }
  }
  eclatees
}

# Lignes des absences déclarées ajoutées aux paramètres retenus `parametres` des tables (rendus
# par resoudre_tables()) : une ligne d'identifiant « aucun », NA ailleurs (§ B.2, « Fiche »), par
# usage déclaré absent et par garantie du périmètre dont un poste de rente lit l'usage ; trié par
# usage puis garantie (ordre de resoudre_tables()). Sans absence déclarée : `parametres` inchangé.
.absences_declarees <- function(parametres, cp, postes_plan, catalogue) {
  pt <- cp$tables
  absentes <- list()
  for (i in seq_len(nrow(postes_plan))) {
    g <- postes_plan$garantie[i]
    m <- cp$postes[[g]][[postes_plan$poste[i]]]$methode
    if (is.null(m) || !(m %in% .METHODES_RENTE_CP)) next
    for (us in unique(lois_garantie(catalogue, g)$usage)) {
      if (identical(pt[[us]], .ABSENCE_LOI_CP)) absentes[[length(absentes) + 1L]] <- c(us, g)
    }
  }
  if (length(absentes)) {
    ab <- unique(do.call(rbind, absentes))
    na <- rep(NA_character_, nrow(ab))
    p <- rbind(parametres, data.frame(usage = ab[, 1L], garantie = ab[, 2L], identifiant = rep(.ABSENCE_LOI_CP, nrow(ab)),
                                      statut = na, format_natif = na, provenance = na, conversion = na, empreinte = na,
                                      stringsAsFactors = FALSE))
    p <- p[order(p$usage, p$garantie, method = "radix"), , drop = FALSE]
    rownames(p) <- NULL
    return(p)
  }
  parametres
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

# Indicateurs de l'objet retourné, dans l'ordre des postes de `postes_plan` : lignes de l'orchestration
# (`tables` : liste alignée, NULL ou lignes des tables du poste, hausse_loi_maintien puis contrôle
# passage <= maintien), puis indicateurs de la sortie du poste (`sorties`) ; une ligne d'une règle de
# .REGLES_PAR_POSTE n'est gardée que pour le premier référentiel du poste.
.indicateurs_restitues <- function(postes_plan, sorties, tables) {
  suivant <- duplicated(postes_plan[c("garantie", "poste")])
  res <- do.call(rbind, c(list(.indicateurs_vides_cp()), lapply(seq_along(sorties), function(i) {
    x <- sorties[[i]]$indicateurs
    if (suivant[i]) x <- x[!(x$regle %in% .REGLES_PAR_POSTE), , drop = FALSE]
    if (is.null(tables[[i]])) x else rbind(tables[[i]], x)
  })))
  rownames(res) <- NULL
  res
}

# Code de `regle` de la ligne d'indicateur des transitions croissantes d'une loi de maintien (#355 ;
# spécification de B5e, § 2.3 et § 4.4 ; QB5e-1 (a), M1292).
.REGLE_HAUSSE_MAINTIEN <- "hausse_loi_maintien"

# Lignes d'indicateur .REGLE_HAUSSE_MAINTIEN (spécification de B5e, § 2.3 et § 4.4), émises par
# l'orchestration juste après resoudre_tables() : une ligne par usage résolu de `tables` (liste
# nommée usage -> table_provie, triée, rendue par resoudre_tables()) dont la table, de nature
# maintien, porte origine$transitions_croissantes (format anc_600_3), information : valeur_regle
# NA, valeur_retenue = nombre de positions, depassement NA, detail
# « usage=…;identifiant=…;positions=âge:mois,… » (positions d'origine$transitions_croissantes,
# triées par âge puis mois). Poste : premier poste lecteur de l'usage (.usages_poste(), seule
# dérivation des usages d'un poste) dans l'ordre de postes.csv, puis du référentiel dans `postes_plan` ;
# garantie : celle de ce poste. Rend une liste de longueur nrow(postes_plan) : pour chaque poste,
# NULL ou le data.frame (COLONNES_INDICATEURS) de ses lignes, dans l'ordre des usages, restituées
# avant les indicateurs du poste. Aucune ligne sans transition croissante.
.indicateurs_hausse_maintien <- function(tables, postes_plan, cp, catalogue) {
  res <- vector("list", nrow(postes_plan))
  cles_cat <- paste(catalogue$postes$code_garantie, catalogue$postes$poste, sep = "\r")
  for (u in names(tables)) {
    t <- tables[[u]]
    pos <- t$origine$transitions_croissantes
    if (!identical(t$nature, "maintien") || is.null(pos)) next
    lecteurs <- which(vapply(seq_len(nrow(postes_plan)), function(i) {
      u %in% .usages_poste(cp, postes_plan$garantie[i], postes_plan$poste[i], catalogue)
    }, NA))
    if (length(lecteurs) == 0L) {
      stop("erreur interne de provie : .indicateurs_hausse_maintien() : usage r\u00e9solu ", u, " sans poste lecteur",
           call. = FALSE)
    }
    rang <- match(paste(postes_plan$garantie[lecteurs], postes_plan$poste[lecteurs], sep = "\r"), cles_cat)
    i <- lecteurs[order(rang, lecteurs, method = "radix")][1L]
    ligne <- data.frame(regle = .REGLE_HAUSSE_MAINTIEN, poste = postes_plan$poste[i], garantie = postes_plan$garantie[i],
                        valeur_regle = NA_real_, valeur_retenue = as.double(nrow(pos)), depassement = NA,
                        detail = paste0("usage=", u, ";identifiant=", t$identifiant, ";positions=",
                                        paste(paste0(pos$age, ":", pos$anciennete), collapse = ",")),
                        stringsAsFactors = FALSE)
    res[[i]] <- rbind(if (is.null(res[[i]])) .indicateurs_vides_cp() else res[[i]], ligne)
  }
  res
}

# Lignes du contrôle passage <= maintien (controle_passage_maintien() de `tables` ; spécification
# de B5e, § 4.4 ; QB5e-3 (a), M1293 ; QB5-6 (a), M1195 amendée par M1245), émises par
# l'orchestration juste après resoudre_tables() : pour chaque garantie de `postes_plan` dont un
# poste déclare une méthode de METHODES_PART (.lit_part()), et chaque part que lit son premier poste
# lecteur (.parts_poste() : parts de la garantie, ou des garanties liées pour le maintien de la
# garantie décès, spécification de B5c, § 9.3, M1389) dont les deux usages sont résolus dans `tables`
# (liste nommée usage -> table_provie, rendue par resoudre_tables()), un appel ; aucun appel sinon. Une
# ligne par couple (usage, usage de part) :
# un usage de part n'est porté que par une transition (contrôle 5 de .valider_catalogue(),
# Q-251 (a)), le § 4.4 (un appel par ligne) et le § 4.6, critère 2 (un appel par couple)
# coïncident. Poste : premier poste de la garantie lecteur de la part dans l'ordre de postes.csv,
# puis du référentiel dans `postes_plan` ; les lignes sont rendues une fois par couple et par garantie
# lectrice (deux garanties qui lisent les mêmes lois portent chacune le signalement).
# Signalement seul : ni refus ni arrêt, statut des postes inchangé. Rend une liste de longueur
# nrow(postes_plan) : pour chaque poste, NULL ou le data.frame (COLONNES_INDICATEURS) de ses
# lignes, dans l'ordre de .parts_poste().
.indicateurs_passage_maintien <- function(tables, postes_plan, cp, catalogue) {
  res <- vector("list", nrow(postes_plan))
  cles_cat <- paste(catalogue$postes$code_garantie, catalogue$postes$poste, sep = "\r")
  lecteurs <- which(vapply(seq_len(nrow(postes_plan)), function(i) .lit_part(cp, postes_plan$garantie[i], postes_plan$poste[i]),
                           NA))
  for (g in unique(postes_plan$garantie[lecteurs])) {
    lg <- lecteurs[postes_plan$garantie[lecteurs] == g]
    rang <- match(paste(g, postes_plan$poste[lg], sep = "\r"), cles_cat)
    i <- lg[order(rang, lg, method = "radix")][1L]
    couples <- .parts_poste(cp, g, postes_plan$poste[i], catalogue)
    for (k in seq_len(nrow(couples))) {
      u <- couples$usage[k]
      up <- couples$usage_part[k]
      if (!(u %in% names(tables) && up %in% names(tables))) next
      lignes <- controle_passage_maintien(tables[[u]], tables[[up]], u, up, g, postes_plan$poste[i])
      if (nrow(lignes) == 0L) next
      res[[i]] <- rbind(if (is.null(res[[i]])) .indicateurs_vides_cp() else res[[i]], lignes)
    }
  }
  res
}

# Clé d'appariement d'unités de type `dossiers`, de natures `nature` (`dossier` ou `composite`,
# segments_vue()) et d'identifiants `id` (#424 ; ADR 0010, point 6, annotation du 26 décembre 2026) :
# un dossier de la base peut porter un identifiant égal à la clé composite d'une unité sans dossier ;
# segments et décomptes s'apparient donc sur (nature, identifiant), par cette fonction seule. NA sans
# identifiant (contrat, unité `survenances`).
.cle_unite <- function(nature, id) ifelse(is.na(id), NA_character_, paste(nature, id, sep = "\r"))

# Unités de calcul d'une sortie de famille, du type `unite` déclaré par le catalogue (colonne
# `unite` de postes.csv, spécification de B2, § 4.1 et § 6.4, point 1, erratum v1.0.26) :
# data.frame (id_dossier, nature, id_contrat, champ, montant, statut_resultat, segment_maille,
# survenance), une ligne par ligne de l'élément de même nom de la sortie ; `dossiers` : nature
# (#424) `composite` pour les clés de l'élément unites_sans_dossier de la sortie, `dossier` sinon
# (une clé est unique dans un poste, contrôle (iii) d'.agreger()), id_contrat lu dans les segments
# par .cle_unite() ; nature NA pour les autres types ; `contrats` : id_dossier NA ;
# `survenances` (ADR 0013, point 11) : id_dossier et id_contrat NA, champ "", clé (segment de la
# maille, période de survenance), attribut `segments` (élément `segments` de la sortie, lu par .segment_unites()) ;
# segment_maille et survenance NA pour les deux autres types. Un élément absent de la sortie ou un
# type hors de la liste du catalogue est une erreur de programmation (le catalogue est validé à
# la lecture).
.unites <- function(sortie, unite, segments) {
  x <- sortie[[unite]]
  if (is.null(x)) {
    stop("erreur interne de provie : sortie sans \u00e9l\u00e9ment ", unite, " (unit\u00e9 du poste)", call. = FALSE)
  }
  sans_cle <- rep(NA_character_, nrow(x))
  switch(unite,
    dossiers = {
      lignes_d <- segments[!is.na(segments$id_dossier), , drop = FALSE]
      nature <- ifelse(x$id_dossier %in% sortie$unites_sans_dossier$cle, "composite", "dossier")
      j <- match(.cle_unite(nature, x$id_dossier), .cle_unite(lignes_d$nature, lignes_d$id_dossier))
      data.frame(id_dossier = x$id_dossier, nature = as.character(nature), id_contrat = lignes_d$id_contrat[j],
                 champ = rep("", nrow(x)), montant = x$montant, statut_resultat = x$statut_resultat,
                 segment_maille = sans_cle, survenance = sans_cle, stringsAsFactors = FALSE)
    },
    contrats = data.frame(id_dossier = sans_cle, nature = sans_cle, id_contrat = x$id_contrat, champ = x$champ,
                          montant = x$montant, statut_resultat = x$statut_resultat, segment_maille = sans_cle,
                          survenance = sans_cle, stringsAsFactors = FALSE),
    survenances = structure(data.frame(id_dossier = sans_cle, nature = sans_cle, id_contrat = sans_cle, champ = rep("", nrow(x)),
                                       montant = x$montant, statut_resultat = x$statut_resultat, segment_maille = x$segment,
                                       survenance = x$survenance, stringsAsFactors = FALSE),
                            segments = sortie$segments),
    stop("erreur interne de provie : type d'unit\u00e9 inconnu (", unite, ")", call. = FALSE))
}

# Segment de chaque unité pour la segmentation `nom` : dossier par .cle_unite() (#424), contrat par
# id_contrat (lignes de contrat des segments, id_dossier NA), unité `survenances` par sa clé
# (segment de la maille, survenance) dans l'attribut `segments` de .unites(). Un segment indéterminé d'une
# unité valorisée est une erreur de programmation : unité absente des segments (la population
# des segments est la réunion sur les familles qui valorisent le type d'unité, segments_vue()),
# ou clé NA d'une règle sans segment désigné (les postes de B2 lisent sa clé : un refus l'aurait
# arrêté) ; une règle à segment désigné ne rend jamais NA (segment_non_determine, #89).
.segment_unites <- function(unites, segments, nom) {
  s <- segments[segments$segmentation == nom, , drop = FALSE]
  sd <- s[!is.na(s$id_dossier), , drop = FALSE]
  sc <- s[is.na(s$id_dossier), , drop = FALSE]
  res <- ifelse(is.na(unites$id_dossier), sc$segment[match(unites$id_contrat, sc$id_contrat)],
                sd$segment[match(.cle_unite(unites$nature, unites$id_dossier), .cle_unite(sd$nature, sd$id_dossier))])
  # unités `survenances` : segment lu dans l'attribut `segments` de .unites() (règle U2, écrite
  # dans `triangle` seule ; ADR 0013, point 12)
  sv <- !is.na(unites$survenance)
  if (any(sv)) {
    ss <- attr(unites, "segments")
    ss <- ss[ss$segmentation == nom, , drop = FALSE]
    res[sv] <- ss$segment[match(paste(unites$segment_maille[sv], unites$survenance[sv], sep = "\r"),
                                paste(ss$segment_maille, ss$survenance, sep = "\r"))]
  }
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
    #   (iii) aucune unité en double (dossier ; contrat et champ ; segment de la maille et
    #       survenance, ADR 0013, point 11) : chaque unité valorisée est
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
      if (anyDuplicated(paste(u$id_dossier, u$id_contrat, u$champ, u$segment_maille, u$survenance, sep = "\r"))) {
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
    # nombre de dossiers d'une cellule `total` (ADR 0014, point 25 ; Q-A2 (b), M1020, M1062) :
    # un dossier présent dans plusieurs postes d'unité `dossiers` de la garantie et du
    # référentiel y est compté une fois (dossiers distincts, au sens de .cle_unite(), des unités
    # de ces postes dans le segment ; #424) ; les postes d'autres unités y contribuent par leur
    # nombre de dossiers, comme avant. `nom` : segmentation (`ensemble` : toutes les unités), `s` : segment.
    nombre_total <- function(c1, nom, s) {
      unite <- postes_plan$unite[idx][match(c1$poste, postes_plan$poste[idx])]
      ids <- character(0)
      for (j in seq_along(idx)) {
        if (arretes[j] || postes_plan$unite[idx[j]] != "dossiers" || is.null(unites_poste[[j]])) next
        uj <- unites_poste[[j]]
        if (nom != "ensemble" && nrow(uj) > 0L) uj <- uj[.segment_unites(uj, segments, nom) == s, , drop = FALSE]
        ids <- c(ids, .cle_unite(uj$nature, uj$id_dossier))
      }
      as.integer(length(unique(ids)) + sum(c1$nombre_dossiers[unite != "dossiers"]))
    }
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
          nombre_dossiers = if (arrete) NA_integer_ else nombre_total(c1, nom, s),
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

# --- Postes combinés (ADR 0013, points 5 à 11 ; spécification de B3b, § D.5 à § D.10) ---

.echeanciers_vides_cp <- function() {
  data.frame(cle = character(0), garantie = character(0), referentiel = character(0), poste = character(0),
             date = structure(numeric(0), class = "Date"), etat = character(0), type_flux = character(0),
             flux = numeric(0), probabilite = numeric(0), actualisation = numeric(0), valeur_actuelle = numeric(0),
             stringsAsFactors = FALSE)
}

# Champ `survenances` vide (COLONNES_SURVENANCES, dans l'ordre), colonnes typées : génériques,
# puis celles des composantes (types de leurs sorties, § D.4 et § C.12) ; une ligne indexée par
# NA y donne les valeurs manquantes typées d'une composante non demandée.
.survenances_vides <- function() {
  ch <- character(0)
  nu <- numeric(0)
  en <- integer(0)
  da <- structure(numeric(0), class = "Date")
  data.frame(garantie = ch, referentiel = ch, poste = ch, segmentation = ch, segment = ch, survenance = ch, debut = da,
             fin = da, methode = ch, montant = nu, statut_resultat = ch, ecart_type = nu, ecart_type_processus = nu,
             ecart_type_estimation = nu, motif_ecart_type = ch,
             nombre_valeur = nu, nombre_statut_resultat = ch, nombre_variance_processus = nu,
             nombre_variance_estimation = nu, nombre_motif_variance = ch, nombre_diagonale = en, nombre_ultime = nu,
             nombre_retiree = logical(0), nombre_deces = nu, nombre_taux_ouverture = nu,
             cout_moyen_valeur = nu, cout_moyen_capital_moyen = nu, cout_moyen_facteur_revalorisation = nu,
             cout_moyen_facteur_issue = nu, cout_moyen_facteur_frais = nu, cout_moyen_date_deces_conventionnelle = da,
             cout_moyen_dossiers_fenetre = en, cout_moyen_variance_processus = nu, cout_moyen_variance_estimation = nu,
             cout_moyen_motif_variance = ch, cout_moyen_statut_resultat = ch, cout_moyen_hypotheses_defaut = ch,
             cout_moyen_capitaux_reconstitues_fenetre = en, cout_moyen_part_sans_suite_observee = nu,
             cout_moyen_cv_capitaux_fenetre = nu, cout_moyen_capital_max_fenetre = nu,
             cout_moyen_exclus_engagement_fenetre = en, cout_moyen_dossiers_iad_fenetre = en, cout_moyen_valeur_futurs = nu,
             cout_moyen_valeur_echus = nu, cout_moyen_rentes_fenetre = en, cout_moyen_cv_valeurs_fenetre = nu,
             cout_moyen_valeur_max_fenetre = nu, cout_moyen_dossiers_sans_rente_fenetre = en,
             cout_moyen_sinistres_sans_dossier_fenetre = en,
             stringsAsFactors = FALSE)[COLONNES_SURVENANCES]
}

# Composantes du poste combiné `pp` (ligne de .postes_plan(), famille `combinaison`) : colonne
# `composantes` du catalogue (« nom:famille », validée à la lecture du catalogue), découpée par
# composantes_catalogue() de `garanties`, data.frame (nom, famille), attribut `regle` (colonne `regle_combinaison`), lu par le switch() à branches
# explicites de calculer_provisions() (ADR 0013, point 5 ; ADR 0010, point 16) ; règle `produit`
# en B3b : deux composantes, un nombre de la famille `triangle` puis un coût de la famille
# `engagement`. Garde inatteignable sur un catalogue lu : la forme est refusée catalogue_invalide à
# la lecture (.valider_postes_combines() de `garanties`, #276) ; elle reste une erreur interne,
# défense contre un catalogue construit hors de catalogue_garanties() (test de #265).
.composantes_combinees <- function(catalogue, pp) {
  ligne <- catalogue$postes[catalogue$postes$code_garantie == pp$garantie & catalogue$postes$poste == pp$poste, ,
                            drop = FALSE]
  comp <- composantes_catalogue(ligne$composantes, ligne$poste)
  if (identical(ligne$regle_combinaison, "produit") && !identical(comp$famille, c("triangle", "engagement"))) {
    stop("erreur interne de provie : r\u00e8gle produit : composantes de familles triangle puis engagement attendues",
         call. = FALSE)
  }
  structure(comp, regle = ligne$regle_combinaison)
}

# Unités demandées à la composante de coût sous la règle `produit` (ADR 0013, point 6 ;
# spécification de B3b, § D.5, point 1, (3)) : NULL si le poste est arrêté par le bilan ou par la
# composante nombre `s1`, ou si aucune unité n'a N̂ != 0 (la composante n'est pas appelée) ;
# sinon les unités de `s1` (segment, survenance, debut, fin) et a_valoriser = N̂ != 0.
.unites_demandees <- function(s1, arrets, pp) {
  motif_bilan <- arrets$postes$motif_arret[arrets$postes$garantie == pp$garantie & arrets$postes$poste == pp$poste]
  if (length(motif_bilan) == 1L && !is.na(motif_bilan)) return(NULL)
  if (!identical(s1$arret, NA)) return(NULL)
  nz <- s1$unites$valeur != 0
  if (!any(nz)) return(NULL)
  data.frame(s1$unites[c("segment", "survenance", "debut", "fin")], a_valoriser = nz, stringsAsFactors = FALSE)
}

# Règle `produit` (ADR 0013, points 5 à 8 ; spécification de B3b, § D.5 à § D.10), sur les
# sorties `s1` de composante_triangle() et `s2` de composante_engagement() (NULL si elle n'est
# pas appelée, .unites_demandees()), appelées par calculer_provisions(). Ordre des arrêts : (1)
# bilan (motif de postes_a_arreter(), identifiant NA) ; (2) composante nombre (appelée même sous
# l'arrêt du bilan, Q19 : motif et identifiant rendus) ; (3) composante de coût ; (4)
# combinaison : montant d'une unité = N̂ x coût, une multiplication, 0 exactement si N̂ = 0 (le
# coût n'est pas lu, zéro exact, point 6) ; total = somme_montants() des unités ; en dernier,
# montant_non_fini (produit ou somme non fini, sans identifiant). Statut d'une unité de nombre
# nul : celui de la composante nombre (`exact` si N̂ = 0 ; `jugement_expert` pour un nombre de
# rentes nul par un taux d'ouverture nul, #328), sinon statut_le_plus_faible() de N̂, du coût et
# d'approximation_numerique ;
# cellule : statut le plus faible des unités, méthode « <composante>:<méthode> » joints par
# « ; », statut de méthode `recommandee` si chaque composante l'est, `alternative` sinon,
# nombre_dossiers 0 (Q16). Écart-type par unité (§ D.6) : N̂ != 0, ecart_type = sqrt(v² (P + E)
# + N̂ s²_proc + (N̂² + E) s²_est), parts sqrt(v² P + N̂ s²_proc) et sqrt(v² E + (N̂² + E) s²_est) ;
# invariant : motif de variance de N̂ NA => P et E déterminées, sinon erreur interne (#271) ;
# N̂ = 0, 0 si P = E = 0 ; sinon NA, motif (premier applicable) : motif de l'écart-type de N̂,
# variance du coût non définie, cout_non_demande, montant_non_fini ; un écart-type non déterminé
# n'arrête jamais le poste (M905). Cellule arrêtée : forme de B2 (montant, nombre et statut NA,
# aucune unité ni ligne de `survenances`, aucun indicateur). Attribut `refus_ligne` : réunion des
# expositions des composantes calculées (§ D.8). Indicateurs : ceux de la composante nombre
# (rentes_sans_garantie_deces des tardifs des rentes, spécification de B4c, § 5.4 ; aucun pour le
# décès), puis ceux de la composante de coût.
# Rend la sortie du poste, de la forme d'une sortie de famille (ADR 0013, point 9), avec les
# éléments `survenances` (champ du § D.10) et `segments` (de `s1`, lu par .segment_unites()).
.combiner_produit <- function(cp, catalogue, arrets, pp, comp, s1, s2) {
  g <- pp$garantie
  p <- pp$poste
  decl <- cp$postes[[g]][[p]]
  m <- vapply(comp$nom, function(k) decl[[k]]$methode, "", USE.NAMES = FALSE)
  methode <- paste(paste0(comp$nom, ":", m), collapse = ";")
  st <- vapply(seq_len(nrow(comp)), function(h) statut_methode_catalogue(catalogue, g, p, comp$nom[h], m[h]), "")
  statut_methode <- if (all(st == "recommandee")) "recommandee" else "alternative"
  sortie <- function(montant, nombre, statut_resultat, motif, identifiant, expose, survenances, segments, indicateurs) {
    cel <- data.frame(garantie = g, referentiel = pp$referentiel, poste = p, famille = pp$famille, provision = pp$provision,
                      segmentation = "ensemble", segment = "ensemble", niveau = "calcul", montant = as.double(montant),
                      nombre_dossiers = as.integer(nombre), methode = methode, statut_methode = statut_methode,
                      statut_resultat = statut_resultat, statut_calcul = if (is.na(motif)) "calcule" else "arrete",
                      motif_arret = motif, stringsAsFactors = FALSE)[COLONNES_CELLULES]
    attr(cel, "identifiant_arret") <- identifiant
    if (length(expose)) attr(cel, "refus_ligne") <- expose
    list(cellules = cel, dossiers = .dossiers_vides_cp(), echeanciers = .echeanciers_vides_cp(), indicateurs = indicateurs,
         survenances = survenances, segments = segments)
  }
  arreter <- function(motif, identifiant, expose) {
    sortie(NA_real_, NA_integer_, NA_character_, motif, identifiant, expose, .survenances_vides(),
           data.frame(segment_maille = character(0), survenance = character(0), segmentation = character(0),
                      segment = character(0), stringsAsFactors = FALSE), .indicateurs_vides_cp())
  }
  # (1) bilan, (2) composante nombre (appelée sous l'arrêt du bilan, Q19)
  motif_bilan <- arrets$postes$motif_arret[arrets$postes$garantie == g & arrets$postes$poste == p]
  if (length(motif_bilan) == 1L && !is.na(motif_bilan)) return(arreter(motif_bilan, NA_character_, s1$refus_ligne))
  if (!identical(s1$arret, NA)) return(arreter(s1$arret$motif, s1$arret$identifiant, s1$refus_ligne))
  u1 <- s1$unites
  n <- nrow(u1)
  nz <- u1$valeur != 0
  if (any(nz) != !is.null(s2)) {
    stop("erreur interne de provie : r\u00e8gle produit : composante de co\u00fbt appel\u00e9e ssi une unit\u00e9 a un nombre non nul",
         call. = FALSE)
  }
  # (3) composante de coût, appelée sur les seules unités à N̂ != 0 (zéro exact, point 6)
  expose <- sort(unique(c(s1$refus_ligne, s2$refus_ligne)))
  if (!is.null(s2) && !identical(s2$arret, NA)) return(arreter(s2$arret$motif, s2$arret$identifiant, expose))
  u2 <- if (is.null(s2)) NULL else s2$unites
  j <- if (is.null(u2)) rep(NA_integer_, n) else
    match(paste(u1$segment, u1$survenance, sep = "\r"), paste(u2$segment, u2$survenance, sep = "\r"))
  if (anyNA(j[nz]) || (!is.null(u2) && (nrow(u2) != sum(nz) || anyNA(match(seq_len(nrow(u2)), j))))) {
    stop("erreur interne de provie : r\u00e8gle produit : unit\u00e9s du co\u00fbt diff\u00e9rentes des unit\u00e9s demand\u00e9es",
         call. = FALSE)
  }
  # (4) combinaison : montant et statut par unité
  montant <- rep(0, n)
  montant[nz] <- u1$valeur[nz] * u2$valeur[j[nz]]
  # unité à N̂ x τ nul : statut de sa valeur nulle, celui de la composante nombre (`exact` si N̂ = 0,
  # `jugement_expert` si τ = 0 ; ADR 0013, point 6 ; M947)
  statut <- u1$statut_resultat
  for (i in which(nz)) statut[i] <- statut_le_plus_faible(c(u1$statut_resultat[i], u2$statut_resultat[j[i]],
                                                            "approximation_numerique"))
  # écart-type par unité (§ D.6)
  et <- etp <- ete <- rep(NA_real_, n)
  motif_et <- rep(NA_character_, n)
  for (i in seq_len(n)) {
    P <- u1$variance_processus[i]
    E <- u1$variance_estimation[i]
    N <- u1$valeur[i]
    if (!is.na(u1$motif_variance[i])) {
      motif_et[i] <- u1$motif_variance[i]
    } else if (anyNA(c(P, E))) {
      stop("erreur interne de provie : r\u00e8gle produit : variance de nombre non d\u00e9termin\u00e9e sous un motif de variance NA",
           call. = FALSE)
    } else if (!nz[i]) {
      if (P == 0 && E == 0) {
        et[i] <- 0
        etp[i] <- 0
        ete[i] <- 0
      } else {
        motif_et[i] <- "cout_non_demande"
      }
    } else if (!is.na(u2$motif_variance[j[i]])) {
      motif_et[i] <- u2$motif_variance[j[i]]
    } else {
      v <- u2$valeur[j[i]]
      s2p <- u2$variance_processus[j[i]]
      s2e <- u2$variance_estimation[j[i]]
      processus <- v^2 * P + N * s2p
      estimation <- v^2 * E + (N^2 + E) * s2e
      total <- v^2 * (P + E) + N * s2p + (N^2 + E) * s2e
      if (all(is.finite(c(processus, estimation, total)))) {
        et[i] <- sqrt(total)
        etp[i] <- sqrt(processus)
        ete[i] <- sqrt(estimation)
      } else {
        motif_et[i] <- "montant_non_fini"
      }
    }
  }
  # en dernier, montant_non_fini (§ D.7, (iii))
  somme <- somme_montants(montant)
  if (!all(is.finite(montant)) || somme$non_fini) return(arreter(.MOTIF_MONTANT_NON_FINI, NA_character_, expose))
  # champ `survenances` : colonnes génériques, puis colonnes de chaque composante préfixées
  sv <- .survenances_vides()[rep(NA_integer_, n), , drop = FALSE]
  sv$garantie <- rep(g, n)
  sv$referentiel <- rep(pp$referentiel, n)
  sv$poste <- rep(p, n)
  sv$segmentation <- rep(if (length(s1$triangles)) s1$triangles[[1L]]$segmentation else "ensemble", n)
  sv$segment <- u1$segment
  sv$survenance <- u1$survenance
  sv$debut <- u1$debut
  sv$fin <- u1$fin
  sv$methode <- rep(methode, n)
  sv$montant <- montant
  sv$statut_resultat <- statut
  sv$ecart_type <- et
  sv$ecart_type_processus <- etp
  sv$ecart_type_estimation <- ete
  sv$motif_ecart_type <- motif_et
  remplir <- function(sv, u, nom, lignes, sources) {
    for (col in setdiff(names(u), c("segment", "survenance", "debut", "fin"))) {
      cible <- paste0(nom, "_", col)
      if (!(cible %in% names(sv))) {
        stop("erreur interne de provie : colonne ", cible, " absente de COLONNES_SURVENANCES", call. = FALSE)
      }
      sv[[cible]][lignes] <- u[[col]][sources]
    }
    sv
  }
  sv <- remplir(sv, u1, comp$nom[1L], seq_len(n), seq_len(n))
  if (!is.null(u2)) sv <- remplir(sv, u2, comp$nom[2L], which(nz), j[nz])
  rownames(sv) <- NULL
  indicateurs <- do.call(rbind, list(.indicateurs_vides_cp(), s1$indicateurs, if (!is.null(s2)) s2$indicateurs))
  rownames(indicateurs) <- NULL
  sortie(somme$montant, 0L, statut_le_plus_faible(statut), NA_character_, NA_character_, expose, sv, s1$segments, indicateurs)
}

# Triangles et motifs lus par la composante `composante` (famille triangle) du poste combiné `pp`
# (ligne de .postes_plan()), sortie `s1` de composante_triangle() (spécification de B3b, § D.4,
# point 2) : list(triangles, motifs) tels quels, avec la garantie, la segmentation (maille de la
# déclaration, ou "ensemble") et la grandeur de la méthode (METHODES_TRIANGLE), qui préfixent les
# lignes de `motifs` à la restitution (§ D.16). Clé des triangles (#266 ; spécification de B4c,
# § 2, Q-200 (a) ; ADR 0013, point 27 ; ADR 0010, point 6), écrite ici seulement :
# « <garantie du poste lecteur>/<segmentation>/<segment>/<grandeur> », de pp$garantie et des
# champs segmentation, segment et grandeur de chaque objet ; l'objet garde sa garantie (ce qui est
# compté), la clé dit quel poste l'a lu : deux postes de garanties différentes qui lisent le même
# triangle ont deux clés. Pour un poste qui lit le triangle de sa garantie, clé de la
# reconstitution inchangée ; une clé n'est en double que par deux postes combinés d'une même
# garantie, refusés à la lecture du catalogue (.valider_postes_combines() de `garanties`).
.triangles_lus <- function(cp, pp, composante, s1) {
  decl <- cp$postes[[pp$garantie]][[pp$poste]][[composante]]
  cles <- vapply(s1$triangles, function(t) paste(pp$garantie, t$segmentation, t$segment, t$grandeur, sep = "/"), "",
                 USE.NAMES = FALSE)
  list(garantie = pp$garantie, segmentation = decl$parametres$maille,
       grandeur = METHODES_TRIANGLE$grandeur[METHODES_TRIANGLE$code == decl$methode],
       triangles = stats::setNames(s1$triangles, cles), motifs = s1$motifs)
}

# Champ `triangles` de l'objet retourné (ADR 0010, point 6 ; spécification de B3b, § D.16 ; M948,
# M942) selon plan$restitution$triangles : NULL pour `aucun` ; pour `postes`, list(triangles,
# motifs) des éléments `lus` (.triangles_lus(), un par poste combiné et référentiel, NULL pour
# les autres postes ; poste arrêté compris, sous l'arrêt du bilan aussi, Q19) : `triangles`, les
# objets rendus par composante_triangle() (diagnostics et méthodes compris), réunis sous leur clé
# « garantie/segmentation/segment/grandeur », en tri radix des clés ; `motifs`, garantie,
# segmentation et grandeur, puis les colonnes de `motifs` de la reconstitution, par bloc
# (garantie, segmentation, grandeur) en tri radix, l'ordre des lignes d'un bloc conservé (sa
# première ligne est le motif publié, § D.7). Une même clé, ou un même bloc, lus par deux
# référentiels portent des objets identiques ; sinon, erreur interne. Erreur interne aussi si les
# colonnes (noms, ordre) ou les types d'un `motifs` lu diffèrent de motifs_vides_triangle().
# Aucun calcul.
.triangles_restitues <- function(lus, restitution) {
  if (identical(restitution, "aucun")) return(NULL)
  if (!identical(restitution, "postes")) {
    stop("erreur interne de provie : restitution des triangles ", restitution, " sans branche", call. = FALSE)
  }
  interne <- function(cle) {
    stop("erreur interne de provie : restitution des triangles : ", cle,
         " lu deux fois (postes ou r\u00e9f\u00e9rentiels) avec des objets diff\u00e9rents", call. = FALSE)
  }
  triangles <- stats::setNames(list(), character(0))
  blocs <- stats::setNames(list(), character(0))
  for (l in lus) {
    if (is.null(l)) next
    for (k in names(l$triangles)) {
      if (k %in% names(triangles)) {
        if (!identical(triangles[[k]], l$triangles[[k]])) interne(k)
      } else {
        triangles[k] <- list(l$triangles[[k]])
      }
    }
    if (!identical(names(l$motifs), COLONNES_MOTIFS_TRIANGLE) ||
        !identical(lapply(l$motifs, class), lapply(motifs_vides_triangle(), class))) {
      stop("erreur interne de provie : restitution des triangles : colonnes ou types de `motifs` hors de ",
           "COLONNES_MOTIFS_TRIANGLE", call. = FALSE)
    }
    n <- nrow(l$motifs)
    m <- data.frame(garantie = rep(l$garantie, n), segmentation = rep(l$segmentation, n), grandeur = rep(l$grandeur, n),
                    l$motifs, stringsAsFactors = FALSE)
    b <- paste(l$garantie, l$segmentation, l$grandeur, sep = "/")
    if (b %in% names(blocs)) {
      if (!identical(blocs[[b]], m)) interne(b)
    } else {
      blocs[b] <- list(m)
    }
  }
  # modèle : les trois colonnes de préfixe, puis motifs_vides_triangle() (module triangle, seule
  # définition des colonnes et des types du § A.5) ; rbind() ne fixe pas les colonnes d'après un
  # argument sans ligne, d'où la garde sur les noms et les types de chaque `motifs` lu
  vide <- data.frame(garantie = character(0), segmentation = character(0), grandeur = character(0),
                     motifs_vides_triangle(), stringsAsFactors = FALSE)
  motifs <- do.call(rbind, c(list(vide), unname(blocs[order(names(blocs), method = "radix")])))
  rownames(motifs) <- NULL
  list(triangles = triangles[order(names(triangles), method = "radix")], motifs = motifs)
}

# Champ `survenances` de l'objet retourné (ADR 0013, point 15 ; spécification de B3b, § D.10) :
# réunion des éléments `survenances` des sorties (postes combinés calculés ; aucune ligne d'un
# poste arrêté), COLONNES_SURVENANCES, triée par garantie, référentiel, poste, segmentation,
# segment, survenance (tri radix) ; zéro ligne, mêmes colonnes, sans poste combiné.
.survenances_restituees <- function(sorties) {
  s <- do.call(rbind, c(list(.survenances_vides()), lapply(sorties, function(x) x$survenances)))
  s <- s[order(s$garantie, s$referentiel, s$poste, s$segmentation, s$segment, s$survenance, method = "radix"),
         COLONNES_SURVENANCES, drop = FALSE]
  rownames(s) <- NULL
  s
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
# Un poste combiné est de la famille de la rangée si l'une de ses composantes l'est et lit la
# table (et la colonne, selon l'action) : seconde dérivation colonnes_lues_famille() (ADR 0013,
# point 23).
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
        # colonnes lues par le poste (colonnes_lues(), seule dérivation, #112), à la colonne près,
        # pour la famille `ensemble` ; pour une autre famille, colonnes lues par ses lecteurs de
        # cette famille (le poste, ou ses composantes de la famille pour un poste combiné :
        # colonnes_lues_famille(), ADR 0013, points 21 et 23) ; sans les parties de ligne
        # (`parties` vide), règle de l'enjeu inchangée
        lues <- if (identical(enjeu$famille[i], "ensemble")) {
          colonnes_lues(catalogue, pp$garantie[j], pp$poste[j], enjeu$table[i], list())
        } else {
          colonnes_lues_famille(catalogue, pp$garantie[j], pp$poste[j], enjeu$famille[i], enjeu$table[i], list())
        }
        regle_table <- identical(enjeu$action[i], "exclure")
        length(lues) > 0L && (regle_table || is.na(enjeu$colonne[i]) || enjeu$colonne[i] %in% lues)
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
# est déclarée. Triés par référentiel, garantie, poste, clé, date, type de flux (sort radix,
# stable : à clé égale, deux tranches d'une rente à la même date, l'ordre de production est
# gardé ; spécification de B4, § B.25, erratum du § B.12, M1105, #293).
.echeanciers_restitues <- function(sorties, restitution) {
  if (identical(restitution, "aucun")) return(NULL)
  e <- do.call(rbind, lapply(sorties, function(s) s$echeanciers[COLONNES_ECHEANCIERS]))
  if (is.null(e)) return(NULL)
  if (!identical(restitution, "tous")) e <- e[e$cle %in% restitution, , drop = FALSE]
  e <- e[order(e$referentiel, e$garantie, e$poste, e$cle, as.numeric(e$date), e$type_flux, method = "radix"), ,
         drop = FALSE]
  rownames(e) <- NULL
  e
}

# Texte canonique d'une liste (ecrire_liste(), relu par lire_liste()), en chaîne UTF-8.
.texte_liste <- function(x) {
  t <- rawToChar(ecrire_liste(x))
  Encoding(t) <- "UTF-8"
  t
}

# Plafonds retenus de la fiche (spécification de B5, § 5.10, point 2 ; #345) : une ligne (regle,
# garantie, poste, valeur = valeur_regle, NA si la série est incomplète, ligne gardée) par ligne
# d'indicateur d'une règle de .REGLES_PLAFONDS des sorties des postes, dans l'ordre des postes et
# de leurs lignes. Sans ligne, data.frame vide construit exactement comme en B2 (`vide`, colonnes
# de texte, puis valeur numeric(0)) : un data.frame() vide range ses attributs dans un autre ordre,
# ce qui changerait les octets sérialisés et les empreintes des couples existants.
.plafonds_retenus <- function(sorties, vide) {
  plafonds <- vide(.COLONNES_PLAFONDS)
  plafonds$valeur <- numeric(0)
  ind <- do.call(rbind, c(list(.indicateurs_vides_cp()), lapply(sorties, function(s) s$indicateurs)))
  k <- which(ind$regle %in% .REGLES_PLAFONDS)
  if (length(k) == 0L) return(plafonds)
  res <- data.frame(regle = ind$regle[k], garantie = ind$garantie[k], poste = ind$poste[k], valeur = as.double(ind$valeur_regle[k]),
                    stringsAsFactors = FALSE)
  rownames(res) <- NULL
  res[.COLONNES_PLAFONDS]
}

# Paramètres retenus de la fiche (ADR 0010, point 10 ; spécification de B2, § 2.8) :
#   postes : une ligne par poste du plan (garantie, referentiel, poste, famille, methode,
#     statut_methode de la cellule `ensemble` ; parametres : texte canonique de
#     list(declaration = déclaration du poste au plan, identifiant_arret = plus petit dossier ou
#     contrat en cause d'un arrêt né de la famille, NULL sinon), complétée pour un poste combiné
#     de regle_combinaison et composantes (colonnes du catalogue, spécification de B3b, § D.12) ; usages_tables : identifiants
#     des tables lues, triés, joints par « ; »), puis une ligne `total` par garantie et
#     référentiel (famille, méthode et statut NA ; parametres : texte canonique de
#     list(postes = postes sommés)) ;
#   tables : lignes de resoudre_tables() ;
#   hypotheses_defaut, exclusions : ceux du bilan ;
#   plafonds : une ligne (regle, garantie, poste, valeur = valeur_regle) par ligne d'indicateur
#     d'une règle de .REGLES_PLAFONDS des sorties (.plafonds_retenus()) ; aucune en B2 ;
#   colonnes_ecrasees : aucune en B2 (table, colonne) ;
#   tables_absentes : tables facultatives absentes (table).
.parametres_retenus <- function(postes_plan, sorties, rt, bilan, cp, catalogue) {
  ident <- stats::setNames(rt$parametres$identifiant, rt$parametres$usage)
  lignes <- lapply(seq_len(nrow(postes_plan)), function(i) {
    cel <- sorties[[i]]$cellules
    g <- postes_plan$garantie[i]
    p <- postes_plan$poste[i]
    id_arret <- attr(cel, "identifiant_arret")
    usages <- .usages_poste(cp, g, p, catalogue)
    parametres <- list(declaration = cp$postes[[g]][[p]],
                       identifiant_arret = if (is.null(id_arret) || is.na(id_arret)) NULL else id_arret)
    if (postes_plan$famille[i] == "combinaison") {
      # poste combiné (ADR 0013, point 9 ; spécification de B3b, § D.12) : règle de combinaison et
      # composantes avec leur famille, colonnes du catalogue
      ligne <- catalogue$postes[catalogue$postes$code_garantie == g & catalogue$postes$poste == p, , drop = FALSE]
      parametres <- c(parametres, list(regle_combinaison = ligne$regle_combinaison, composantes = ligne$composantes))
    }
    data.frame(garantie = g, referentiel = postes_plan$referentiel[i], poste = p, famille = postes_plan$famille[i],
               methode = cel$methode, statut_methode = cel$statut_methode,
               parametres = .texte_liste(parametres),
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
  plafonds <- .plafonds_retenus(sorties, vide)
  list(postes = postes, tables = rt$parametres, hypotheses_defaut = bilan$hypotheses_defaut,
       exclusions = bilan$exclusions, plafonds = plafonds, colonnes_ecrasees = vide(.COLONNES_COLONNES_ECRASEES),
       tables_absentes = data.frame(table = as.character(bilan$tables_absentes), stringsAsFactors = FALSE))
}
