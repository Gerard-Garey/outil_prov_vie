# Controle : invariance du bilan de controler_base() sous inversion et permutation des lignes
# (#149 ; critere C131-1 de la specification `donnees` v1.7 : le bilan est identical() sous
# inversion et sous permutation des lignes de chaque table, pour CHAQUE appel des tests du module
# `donnees`, tests/unitaires/donnees_*.R). Principe 7 de CLAUDE.md : un controle mecanique est un
# script.
#
# Deroulement :
#   1. le package est installe (installer_provie) une seule fois, dans une bibliotheque temporaire ;
#      chaque fichier tests/unitaires/donnees_*.R (une "part") est ensuite traite dans son propre
#      Rscript, au plus --coeurs=N a la fois (#372 ; defaut : les coeurs de la machine, 4 au plus) ;
#      --part=k/n (#372) ne traite que les fichiers de la k-ieme tranche d'une repartition des
#      fichiers en n tranches equilibrees (repartir_taches() de tests/lanceur.R, durees
#      indicatives DUREES ci-dessous : deterministe ; l'union des n tranches est la liste
#      complete) ; sans l'option : tous les fichiers ; un --part mal forme est refuse et une
#      tranche sans fichier fait echouer (n superieur au nombre de fichiers) ;
#   2. dans le processus d'une part, la fonction controler_base() de l'espace de noms de provie est
#      remplacee, le temps de la collecte, par un enregistreur qui garde les arguments de chaque
#      appel et son issue (bilan, ou condition de refus), puis appelle la fonction d'origine ; la
#      part est executee (sortie jetee : la batterie unitaire est celle qui la juge) ; l'espace de
#      noms est ensuite retabli ;
#   3. chaque appel de la part est rejoue sur ses tables inversees (rev des lignes), puis sur ses
#      tables permutees (une permutation par table, sample.int sous la graine de la part + numero
#      d'appel dans la part, par outils::avec_graine : generateur fixe, graine locale explicite,
#      etat du generateur global retabli) ; la graine de la part de rang k (noms tries, liste
#      complete des fichiers : la meme avec ou sans --part) est GRAINE + 10000 k, consignee en
#      ligne [INFO] ; les noms de lignes sont remis a leur valeur automatique ;
#   4. l'issue rejouee doit etre identical() a l'issue d'origine (un refus se compare par sa
#      classe, son message et ses champs, hors appel) ; echec au premier ecart de chaque passe
#      d'une part, avec la part, le numero d'appel, les tailles des tables et la premiere
#      composante differente.
# Le processus appelant somme les parts : une part qui ne rend pas de resultat, ou une passe qui
# rejoue moins d'appels que la part n'en a collecte, fait echouer le controle.
# Duree (collecte, chaque passe), nombre d'appels, graine et version de R sont consignes en
# lignes [INFO]. Duree de l'ordre d'une heure de calcul, repartie entre les processus : ce
# controle n'entre ni dans les batteries de CLAUDE.md ni dans circuit-technique.js (M603) ; il
# tourne dans ses propres jobs de .github/workflows/ci.yml.
#
# Limites connues (#140 ; chacune mesuree, sur le depot d'alors ou sur une racine reduite a un
# fichier de tests de deux appels, avec une instruction ajoutee a controler_base() dans la
# copie) :
#   - seuls les appels des fichiers donnees_*.R sont rejoues : 2326 appels collectes sur le depot
#     (#372) ; les mentions de controler_base( de garanties.R, plan.R et simulation.R ne sont pas
#     executees ; un appel fait par une copie de l'espace de noms (copie_ns(), changement
#     d'environnement de la fonction) n'est pas enregistre (quatre appels dont un par copie :
#     trois enregistres) ;
#   - les tables sont petites (a la mesure de #140, 1236 des 1262 appels d'alors n'avaient aucune
#     table de plus de 20 lignes) ; une dependance a l'ordre qui ne se manifeste que sur un plus
#     gros volume n'est pas exercee ;
#   - un seul ordre tire par table et par passe, en plus de l'ordre inverse : sur une table de
#     trois lignes (six ordres), une dependance a l'ordre [AS2, AS1, AS3], [AS3, AS1, AS2] ou
#     [AS2, AS3, AS1] peut passer, l'ordre [AS3, AS2, AS1] est vu par l'inversion, les autres
#     selon la permutation tiree pour cet appel ;
#   - seules les lignes des data.frame de `donnees` sont transformees : une dependance a l'ordre
#     des colonnes d'une table, a l'ordre des elements de `donnees`, ou a celui des entrees de
#     `declarations` et de `conventions` (passees telles quelles) passe.
#
# Garde : tests/test_unitaires.R lance chaque tests/controles/*.R avec la racine en argument.
# Sans l'option --complet, ce script ne fait donc rien (une ligne [INFO], statut 0).
# Usage : Rscript tests/controles/invariance_bilan.R --complet [--coeurs=N] [--part=k/n] [racine]
# (--part-fichier, --graine, --bibliotheque et --resultat : usage interne, processus d'une part.)
# Verification du controle lui-meme : lancer sur une copie du depot dont .cause_retenue() est
# rendue dependante de l'ordre des candidates (voir le compte rendu de #149) : echec attendu.

options(warn = 2)
GRAINE <- 20261115L
# Durees indicatives en secondes par fichier (collecte et deux passes ; mesure de #372) : elles ne
# servent qu'a equilibrer les tranches de --part et a lancer les plus longs d'abord ; un fichier
# absent de la table est pris quand meme, a la duree par defaut.
DUREES <- c("donnees_regles_et_valeurs.R" = 1120, "donnees_trois_valeurs.R" = 1000,
            "donnees_vue_et_kleene_g1.R" = 820, "donnees_kleene_g2b_et_fin.R" = 680,
            "donnees_kleene_g3c.R" = 610, "donnees_kleene_g2c_g3b.R" = 540)

args <- commandArgs(TRUE)
complet <- "--complet" %in% args
positionnels <- args[!startsWith(args, "--")]
if (!complet) {
  cat("[INFO] invariance_bilan.R : controle long (hors batteries), lancer avec --complet\n")
  quit(save = "no", status = 0L)
}
if (length(positionnels)) {
  racine <- normalizePath(positionnels[1L], mustWork = TRUE)
} else {
  fichier <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  racine <- normalizePath(file.path(dirname(fichier), "..", ".."), mustWork = TRUE)
}
source(file.path(racine, "tests", "harnais.R"))
source(file.path(racine, "tests", "lanceur.R"))
part <- option_ligne(args, "part-fichier")

# --- Processus appelant : installe, lance une part par processus, somme ---------------------

if (is.null(part)) {
  coeurs <- nombre_coeurs(option_ligne(args, "coeurs"))
  tranche <- tryCatch({
    if ("--part" %in% args) stop("--part=k/n attendu, recu --part")
    lire_part(option_ligne(args, "part"))
  }, error = function(e) {
    cat(sprintf("[ECHEC] invariance_bilan.R : %s\n", conditionMessage(e)))
    quit(save = "no", status = 1L)
  })
  informer(sprintf("racine : %s ; %s ; graine locale : %d (part de rang k : graine + 10000 k, + numero d'appel dans la part), generateur de avec_graine ; %d processus a la fois",
                   racine, R.version.string, GRAINE, coeurs))
  fichiers_donnees <- sort(list.files(file.path(racine, "tests", "unitaires"), pattern = "^donnees.*\\.R$"),
                           method = "radix")
  verifier("au moins un fichier tests/unitaires/donnees*.R", length(fichiers_donnees) > 0L)
  # la graine d'un fichier tient a son rang dans la liste complete, non dans la tranche
  graines <- stats::setNames(GRAINE + 10000L * seq_along(fichiers_donnees), fichiers_donnees)
  parts <- fichiers_donnees
  if (!is.null(tranche)) {
    parts <- sort(repartir_taches(fichiers_donnees, tranche[["n"]], DUREES)[[tranche[["k"]]]], method = "radix")
    informer(sprintf("tranche %d/%d : %d fichiers sur %d : %s", tranche[["k"]], tranche[["n"]], length(parts),
                     length(fichiers_donnees), paste(parts, collapse = ", ")))
    verifier(sprintf("la tranche %d/%d porte au moins un fichier", tranche[["k"]], tranche[["n"]]), length(parts) > 0L)
    if (!length(parts)) bilan()
  }
  bibliotheque <- installer_provie(racine)
  fichiers <- stats::setNames(tempfile(rep("part-", length(parts)), fileext = ".rds"), parts)
  t0 <- Sys.time()
  resultats <- list()
  executer <- function(p) {
    lancer_rscript(c(file.path(racine, "tests", "controles", "invariance_bilan.R"), "--complet",
                     paste0("--part-fichier=", p), paste0("--graine=", graines[[p]]),
                     paste0("--bibliotheque=", bibliotheque), paste0("--resultat=", fichiers[[p]]), racine))
  }
  rendre <- function(p, r) {
    if (is.list(r)) cat(r$sortie, sep = "\n")
    if (is.list(r) && r$statut == 0L && file.exists(fichiers[[p]])) resultats[[p]] <<- readRDS(fichiers[[p]])
    flush(stdout())
  }
  executer_taches(ordonner_taches(parts, DUREES), executer, coeurs, rendre)
  resultats <- resultats[intersect(parts, names(resultats))]

  absentes <- setdiff(parts, names(resultats))
  verifier(sprintf("chaque part rend son resultat (%d parts)%s", length(parts),
                   if (length(absentes)) paste0(" -- sans resultat : ", paste(absentes, collapse = ", ")) else ""),
           length(absentes) == 0L)
  total <- sum(vapply(resultats, `[[`, 0L, "appels"))
  informer(sprintf("collecte : %d appels de controler_base() dans tests/unitaires/donnees*.R", total))
  tous <- function(condition) length(resultats) == length(parts) && all(vapply(resultats, condition, NA))
  verifier("collecte : les fichiers donnees*.R s'executent sans verification en echec ni succes inattendu (la batterie le juge aussi)",
           tous(function(r) r$echecs_tests == 0L))
  verifier("collecte : au moins un appel enregistre", tous(function(r) r$appels > 0L))
  verifier("collecte : toute issue est renseignee", tous(function(r) r$issues_completes))
  for (mode in c("inversion", "permutation")) {
    echecs <- unlist(lapply(names(resultats), function(p) {
      x <- resultats[[p]][[mode]]
      if (!is.null(x$echec)) paste0(p, ", ", x$echec)
      else if (x$rejoues != resultats[[p]]$appels) sprintf("%s : %d appels rejoues sur %d", p, x$rejoues, resultats[[p]]$appels)
    }))
    verifier(sprintf("invariance du bilan sous %s des lignes, %d appels%s", mode, total,
                     if (length(echecs)) paste0(" -- ", paste(echecs, collapse = " ; ")) else ""),
             tous(function(r) is.null(r[[mode]]$echec) && r[[mode]]$rejoues == r$appels))
  }
  verifier("etat du generateur global retabli", tous(function(r) r$generateur_retabli))
  informer(sprintf("duree totale : %.0f s", as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  bilan()
  quit(save = "no", status = 0L)
}

# --- Processus d'une part -------------------------------------------------------------------

graine <- as.integer(option_ligne(args, "graine"))
.libPaths(c(option_ligne(args, "bibliotheque"), .libPaths()))
library(provie)
ns <- asNamespace("provie")
avec_graine <- get("avec_graine", envir = ns)

# --- 1. Collecte ------------------------------------------------------------------------

# Issue d'un appel : le bilan, ou, pour un refus, ses composantes hors appel (comparables).
issue_valeur <- function(valeur) list(bilan = valeur)
issue_erreur <- function(e) {
  list(refus = list(classe = class(e), message = conditionMessage(e),
                    champs = unclass(e)[setdiff(names(e), c("call", "message"))]))
}
issue <- function(expr) tryCatch(issue_valeur(expr), error = issue_erreur)

# L'enregistreur garde le corps de controler_base() et y ajoute, en tete, l'enregistrement des
# arguments et, a la sortie, celui de l'issue (returnValue() ; un refus est vu par un
# gestionnaire d'appel, qui ne l'intercepte pas : il remonte aux tests comme avant). Il n'a
# aucune variable libre hors base et espace de noms : plusieurs tests de donnees_*.R recopient les
# fonctions du package dans un autre environnement (copie_ns()), ou ils remplacent des fonctions
# internes par des espions ; seuls les appels de la fonction de l'espace de noms lui-meme
# (environment(sys.function()) identique a ns) sont enregistres, car le rejeu appelle la
# fonction d'origine. Un appel sans `arrete` (refus plan_incomplet) n'est pas enregistre.
origine <- get("controler_base", envir = ns)
noms_args <- names(formals(origine))
collecte <- new.env(parent = emptyenv())
collecte$appels <- list()
collecte$derniere <- NULL
sentinelle <- structure(list(), class = "sans_valeur")
collecte$ouvrir <- function(args) {
  collecte$appels[[length(collecte$appels) + 1L]] <- list(args = args, issue = NULL)
  collecte$derniere <- NULL
  length(collecte$appels)
}
collecte$noter <- function(e) collecte$derniere <- e
collecte$clore <- function(rang, valeur) {
  r <- if (identical(valeur, sentinelle)) issue_erreur(collecte$derniere) else issue_valeur(valeur)
  collecte$appels[[rang]]$issue <- r
  invisible(NULL)
}
enregistreur <- origine
body(enregistreur) <- bquote({
  .rang <- NULL
  if (!missing(arrete) && identical(environment(sys.function()), .(ns))) {
    .rang <- .(collecte$ouvrir)(list(donnees = donnees, arrete = arrete,
                                     declarations = declarations, conventions = conventions,
                                     lecteurs_famille = lecteurs_famille))
    on.exit(.(collecte$clore)(.rang, returnValue(.(sentinelle))))
  }
  withCallingHandlers(.(body(origine)), error = .(collecte$noter))
})
stopifnot(identical(noms_args, c("donnees", "arrete", "declarations", "conventions", "lecteurs_famille")))

t0 <- Sys.time()
unlockBinding("controler_base", ns)
assign("controler_base", enregistreur, envir = ns)
restaure <- function() {
  assign("controler_base", origine, envir = ns)
  lockBinding("controler_base", ns)
}
sortie_tests <- tryCatch({
  capture.output(source(file.path(racine, "tests", "unitaires", part),
                        local = new.env(parent = globalenv())))
}, finally = restaure())
# Un echec ou un succes inattendu (marque d'echec attendu devenue caduque) de la collecte : lignes
# rendues visibles, et nombre remonte au processus appelant.
n_echecs_tests <- .harnais$compteurs[["echec"]] + .harnais$compteurs[["inattendu"]]
if (n_echecs_tests > 0L) cat(sortie_tests[grepl("^\\[(ECHEC|SUCCES INATTENDU)\\]", sortie_tests)], sep = "\n")
appels <- collecte$appels
informer(sprintf("%s : collecte : %d appels de controler_base(), %.0f s ; graine %d", part, length(appels),
                 as.numeric(difftime(Sys.time(), t0, units = "secs")), graine))

# Etat du generateur global avant le rejeu (les tests de la collecte peuvent l'avoir touche) :
# le rejeu, qui tire ses permutations par avec_graine(), ne doit pas le faire bouger.
avait_graine <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
etat_initial <- if (avait_graine) get(".Random.seed", envir = globalenv()) else NULL

# --- 2. Rejeu ---------------------------------------------------------------------------

transformer <- function(donnees, mode, graine) {
  ordre <- function(n) if (mode == "inversion") rev(seq_len(n)) else sample.int(n)
  avec_graine(graine, {
    for (nom in names(donnees)) {
      x <- donnees[[nom]]
      if (!is.data.frame(x)) next
      x <- x[ordre(nrow(x)), , drop = FALSE]
      rownames(x) <- NULL
      donnees[[nom]] <- x
    }
    donnees
  })
}

premier_ecart <- function(a, b) {
  if (!is.null(a$refus) || !is.null(b$refus)) return("refus ou bilan different")
  for (nom in union(names(a$bilan), names(b$bilan))) {
    if (!identical(a$bilan[[nom]], b$bilan[[nom]])) return(paste0("composante `", nom, "` du bilan"))
  }
  "structure du bilan"
}

passe <- function(mode) {
  t1 <- Sys.time()
  echec <- NULL
  i <- 0L
  for (i in seq_along(appels)) {
    a <- appels[[i]]
    args <- a$args
    args$donnees <- transformer(args$donnees, mode, graine + i)
    r <- issue(do.call(origine, args))
    if (!identical(r, a$issue)) {
      tailles <- vapply(a$args$donnees, function(x) if (is.data.frame(x)) nrow(x) else NA_integer_, 1L)
      echec <- sprintf("appel %d (%s) : %s ; lignes par table : %s", i, mode,
                       premier_ecart(a$issue, r),
                       paste(names(tailles), tailles, sep = "=", collapse = " "))
      break
    }
  }
  rejoues <- if (is.null(echec)) length(appels) else i
  informer(sprintf("%s : passe %s : %d appels rejoues, %.0f s", part, mode, rejoues,
                   as.numeric(difftime(Sys.time(), t1, units = "secs"))))
  list(rejoues = as.integer(rejoues), echec = echec)
}
inversion <- passe("inversion")
permutation <- passe("permutation")

saveRDS(list(appels = length(appels), echecs_tests = n_echecs_tests,
             issues_completes = all(vapply(appels, function(a) !is.null(a$issue), NA)),
             inversion = inversion, permutation = permutation,
             generateur_retabli = identical(exists(".Random.seed", envir = globalenv(), inherits = FALSE), avait_graine) &&
               identical(if (avait_graine) get(".Random.seed", envir = globalenv()) else NULL, etat_initial)),
        option_ligne(args, "resultat"))
