# Batterie unitaire (CLAUDE.md, « Commandes » ; ADR 0010, point 25). À lancer depuis la
# racine du dépôt : Rscript tests/test_unitaires.R
# Demande une locale UTF-8 et s'arrête d'emblée sinon (#433) : sous une locale C ou POSIX,
# LC_ALL=C.UTF-8 Rscript tests/test_unitaires.R
# Exécute les scripts de contrôle de tests/controles/*.R (statut lu, et tout [ECHEC] de leur
# sortie fait échouer la batterie ; ADR 0010, points 25 et 26) et les fichiers
# tests/unitaires/*.R (un par module ou par partie de module). Chaque tâche tourne dans son propre
# Rscript (#372) ; le package est installé une seule fois dans une bibliothèque temporaire
# commune. La sortie de chaque tâche s'imprime d'un bloc à sa fin, avec sa durée, puis un seul
# bilan, somme des tâches ; statut 1 si une vérification échoue, si une tâche meurt sans bilan
# ou finit sur un statut non nul, si un fichier unitaire ne va pas jusqu'à sa ligne « exécution de »,
# ou si la part demandée n'a aucune tâche.
# Options : --coeurs=N, nombre de processus à la fois (défaut : les coeurs de la machine, 4 au
# plus) ; --part=k/n, la k-ième part d'une répartition des tâches en n parts équilibrées (sans
# l'option : tout). Usage interne : --tache=<fichier> --bibliotheque=<dossier> exécute un fichier
# de tests/unitaires/ dans le processus courant.

options(warn = 2)
# Hors UTF-8, des vérifications qui comparent des messages accentués échouent (#433). Message
# sans accent, pour rester lisible sous la locale C.
if (!isTRUE(l10n_info()[["UTF-8"]])) {
  cat(sprintf(paste0("[ECHEC] batterie unitaire : locale non UTF-8 (LC_CTYPE = %s).\n",
                     "Cause : hors UTF-8, des tests qui comparent des messages avec accents tombent.\n",
                     "La batterie s'interrompt sans rien lancer. Commande : ",
                     "LC_ALL=C.UTF-8 Rscript tests/test_unitaires.R\n"),
              Sys.getlocale("LC_CTYPE")))
  quit(save = "no", status = 1L)
}
fichier <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
racine <- normalizePath(file.path(dirname(fichier), ".."), mustWork = TRUE)
source(file.path(racine, "tests", "harnais.R"))
source(file.path(racine, "tests", "lanceur.R"))

args <- commandArgs(TRUE)
if (!all(grepl("^--(coeurs|part|tache|bibliotheque)=", args))) {
  cat(sprintf("[ECHEC] batterie unitaire : argument inconnu parmi %s (--coeurs=N, --part=k/n)\n",
              paste(args, collapse = " ")))
  quit(save = "no", status = 1L)
}

# Une tâche unitaire, dans son processus : le fichier est sourcé comme le fait la batterie.
tache <- option_ligne(args, "tache")
if (!is.null(tache)) {
  .libPaths(c(option_ligne(args, "bibliotheque"), .libPaths()))
  library(provie)
  script <- file.path(racine, tache)
  verifier(paste("exécution de", tache), {
    source(script, local = new.env(parent = globalenv()))
    TRUE
  })
  bilan()
  quit(save = "no", status = 0L)
}

coeurs <- nombre_coeurs(option_ligne(args, "coeurs"))
part <- lire_part(option_ligne(args, "part"))

# Durées indicatives en secondes (mesure de #372, 4 processus sur 4 coeurs) : elles ne servent qu'à
# équilibrer les parts et à lancer les plus longues d'abord ; un fichier absent de la table est pris
# quand même, à la durée par défaut.
DUREES <- c(
  "tests/unitaires/base_construite_double_effet.R" = 713,
  "tests/unitaires/base_construite_arret.R" = 678,
  "tests/unitaires/base_construite_rentes.R" = 635,
  "tests/unitaires/donnees_regles_et_valeurs.R" = 539,
  "tests/unitaires/donnees_trois_valeurs.R" = 512,
  "tests/unitaires/base_construite_maintien.R" = 441,
  "tests/unitaires/controles.R" = 405,
  "tests/unitaires/donnees_kleene_g2c_g3b.R" = 391,
  "tests/unitaires/donnees_kleene_g2b_et_fin.R" = 386,
  "tests/unitaires/donnees_vue_et_kleene_g1.R" = 357,
  "tests/unitaires/engagement.R" = 354,
  "tests/unitaires/donnees_kleene_g3c.R" = 343,
  "tests/unitaires/calculer_provisions_arrets.R" = 342,
  "tests/unitaires/calculer_provisions_periodes.R" = 341,
  "tests/unitaires/calculer_provisions_population.R" = 285,
  "tests/controles/graphe_modules.R" = 258,
  "tests/unitaires/base_construite_invalidite.R" = 206,
  "tests/controles/frontiere_calcul_affichage.R" = 202,
  "tests/unitaires/base_construite_attente.R" = 178,
  "tests/unitaires/risque_en_cours.R" = 165,
  "tests/unitaires/plan.R" = 159,
  "tests/unitaires/triangle.R" = 71,
  "tests/unitaires/base_construite.R" = 69,
  "tests/unitaires/concordance.R" = 69,
  "tests/unitaires/simulation.R" = 65,
  "tests/unitaires/dictionnaire.R" = 42,
  "tests/controles/appariements_cles.R" = 39,
  "tests/controles/references_renommees.R" = 30,
  "tests/unitaires/harnais.R" = 21,
  "tests/unitaires/outils.R" = 20,
  "tests/controles/recensement_tolerances.R" = 14,
  "tests/controles/absence_java.R" = 11,
  "tests/unitaires/lecture.R" = 7,
  "tests/unitaires/rapport.R" = 7,
  "tests/unitaires/garanties.R" = 5,
  "tests/unitaires/references.R" = 5,
  "tests/unitaires/voie_git.R" = 4,
  "tests/unitaires/tables.R" = 2,
  "tests/controles/caracteres_controle.R" = 1,
  "tests/controles/concordance_dictionnaire.R" = 1,
  "tests/controles/egalite_jeux.R" = 1,
  "tests/controles/image_reference.R" = 1,
  "tests/controles/invariance_bilan.R" = 1,
  "tests/controles/liste_blanche_description.R" = 1,
  "tests/controles/preambule_latex.R" = 1,
  "tests/unitaires/lanceur.R" = 1
)

lister <- function(dossier) {
  noms <- sort(list.files(file.path(racine, "tests", dossier), pattern = "\\.R$"), method = "radix")
  if (length(noms)) file.path("tests", dossier, noms) else character(0)
}
controles <- lister("controles")
unitaires <- lister("unitaires")
toutes <- c(controles, unitaires)
taches <- if (is.null(part)) toutes else repartir_taches(toutes, part[["n"]], DUREES)[[part[["k"]]]]
taches <- ordonner_taches(taches, DUREES)
if (!length(taches)) {
  verifier(sprintf("batterie unitaire : au moins une tâche%s",
                   if (is.null(part)) "" else sprintf(" dans la part %d/%d", part[["k"]], part[["n"]])), FALSE)
  bilan()
}
informer(sprintf("batterie unitaire : %d tâches sur %d%s, %d processus à la fois", length(taches), length(toutes),
                 if (is.null(part)) "" else sprintf(" (part %d/%d)", part[["k"]], part[["n"]]), coeurs))

bibliotheque <- if (any(taches %in% unitaires)) installer_provie(racine) else ""

executer <- function(t) {
  lancer_rscript(if (t %in% controles) {
    c(file.path(racine, t), racine)
  } else {
    c(file.path(racine, "tests", "test_unitaires.R"), paste0("--tache=", t), paste0("--bibliotheque=", bibliotheque))
  })
}

durees_mesurees <- stats::setNames(rep(NA_real_, length(taches)), taches)
rendre <- function(t, resultat) {
  duree <- if (is.list(resultat)) resultat$duree else NA_real_
  durees_mesurees[t] <<- duree
  section(sprintf("tâche %s (%.0f s)", t, duree))
  if (t %in% controles) {
    sortie <- if (is.list(resultat)) resultat$sortie else "processus mort sans résultat"
    cat(paste0("    ", sortie), sep = "\n")
    verifier(paste("contrôle", t),
             is.list(resultat) && resultat$statut == 0L && !any(grepl("^\\[ECHEC\\]", sortie)))
  } else {
    b <- lire_bilan(resultat, t)
    cat(b$sortie, sep = "\n")
    .harnais$compteurs <- .harnais$compteurs + b$compteurs
    if (!is.null(b$anomalie)) verifier(paste0("tâche ", t, " : ", b$anomalie), FALSE)
  }
  flush(stdout())
}
t0 <- Sys.time()
executer_taches(taches, executer, coeurs, rendre)

section("durées des tâches")
for (t in names(durees_mesurees)[order(-durees_mesurees, names(durees_mesurees))]) {
  informer(sprintf("%6.0f s  %s", durees_mesurees[[t]], t))
}
informer(sprintf("durée totale des tâches : %.0f s ; durée écoulée : %.0f s",
                 sum(durees_mesurees, na.rm = TRUE), as.numeric(difftime(Sys.time(), t0, units = "secs"))))
bilan()
