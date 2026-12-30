# Lancement des tâches en processus parallèles (#372), sourcé par tests/test_unitaires.R et
# tests/controles/invariance_bilan.R ; vérifié par tests/unitaires/lanceur.R. R base et package
# `parallel` (priorité base) seulement. Code sans dépendance au harnais.

# Valeur de l'option --nom=valeur parmi les arguments `args` ; `defaut` si elle est absente.
option_ligne <- function(args, nom, defaut = NULL) {
  prefixe <- paste0("--", nom, "=")
  v <- args[startsWith(args, prefixe)]
  if (!length(v)) return(defaut)
  substring(v[length(v)], nchar(prefixe) + 1L)
}

# Nombre de processus : --coeurs=N, à défaut le nombre de coeurs de la machine borné à 4.
nombre_coeurs <- function(valeur = NULL) {
  if (is.null(valeur)) {
    n <- parallel::detectCores()
    return(if (is.na(n)) 1L else as.integer(min(max(n, 1L), 4L)))
  }
  if (!grepl("^[1-9][0-9]{0,3}$", valeur)) stop("--coeurs=N : entier positif attendu, reçu ", valeur)
  as.integer(valeur)
}

# --part=k/n : c(k = , n = ), avec 1 <= k <= n ; NULL si l'option est absente.
lire_part <- function(valeur) {
  if (is.null(valeur)) return(NULL)
  if (!grepl("^[1-9][0-9]{0,2}/[1-9][0-9]{0,2}$", valeur)) stop("--part=k/n attendu, reçu ", valeur)
  v <- as.integer(strsplit(valeur, "/", fixed = TRUE)[[1L]])
  if (v[1L] > v[2L]) stop("--part=k/n : k <= n attendu, reçu ", valeur)
  c(k = v[1L], n = v[2L])
}

# Tâches rangées de la plus longue à la plus courte d'après les durées indicatives `durees`
# (secondes, nommées par tâche ; `defaut` pour une tâche absente de la table), le nom départageant.
ordonner_taches <- function(taches, durees, defaut = 60) {
  d <- unname(durees[taches])
  d[is.na(d)] <- defaut
  taches[order(-d, taches, method = "radix")]
}

# Répartition déterministe en `n` parts équilibrées : chaque tâche, de la plus longue à la plus
# courte, va à la part la moins chargée (la première à charge égale). Toute tâche est dans une
# part et une seule, qu'elle figure ou non dans `durees`.
repartir_taches <- function(taches, n, durees, defaut = 60) {
  stopifnot(!anyDuplicated(taches), n >= 1L)
  parts <- rep(list(character(0)), n)
  charge <- numeric(n)
  for (t in ordonner_taches(taches, durees, defaut)) {
    k <- which.min(charge)
    parts[[k]] <- c(parts[[k]], t)
    d <- unname(durees[t])
    charge[k] <- charge[k] + if (is.na(d)) defaut else d
  }
  parts
}

# Exécute `Rscript arguments...` : list(sortie (lignes, erreurs comprises), statut, duree (s)).
lancer_rscript <- function(arguments) {
  t0 <- Sys.time()
  sortie <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), shQuote(arguments),
                                     stdout = TRUE, stderr = TRUE))
  statut <- attr(sortie, "status")
  list(sortie = as.vector(sortie), statut = if (is.null(statut)) 0L else as.integer(statut),
       duree = as.numeric(difftime(Sys.time(), t0, units = "secs")))
}

# Applique `executer` (tâche -> résultat) à chaque tâche, au plus `coeurs` à la fois, dans
# l'ordre donné, et appelle `rendre(tache, resultat)` dans le processus appelant dès qu'une tâche
# finit : les sorties ne s'entrelacent pas. Un processus qui ne rend rien (tué) donne un résultat
# NULL ; une tâche n'est jamais perdue. Hors Unix (pas de fork), les tâches se suivent.
executer_taches <- function(taches, executer, coeurs, rendre) {
  sur <- function(t) tryCatch(executer(t), error = function(e) {
    list(sortie = paste("erreur du lanceur :", conditionMessage(e)), statut = 1L, duree = NA_real_)
  })
  if (coeurs <= 1L || .Platform$OS.type != "unix") {
    for (t in taches) rendre(t, sur(t))
    return(invisible(NULL))
  }
  attente <- taches
  actifs <- list()                      # tâches en cours, nommées par numéro de processus
  travaux <- list()
  while (length(attente) || length(actifs)) {
    while (length(attente) && length(actifs) < coeurs) {
      t <- attente[1L]
      attente <- attente[-1L]
      travail <- parallel::mcparallel(sur(t))
      actifs[[as.character(travail$pid)]] <- t
      travaux[[as.character(travail$pid)]] <- travail
    }
    prets <- suppressWarnings(parallel::mccollect(travaux, wait = FALSE, timeout = 1))
    for (pid in intersect(names(prets), names(actifs))) {
      t <- actifs[[pid]]
      actifs[[pid]] <- NULL
      travaux[[pid]] <- NULL
      rendre(t, prets[[pid]])
    }
  }
  invisible(NULL)
}

# Lit la sortie d'un processus qui finit par bilan() (tests/harnais.R). Rend list(sortie (sans
# la ligne de bilan), compteurs (ok, echec, attendu, inattendu), anomalie (NULL, ou la raison de
# compter la tâche en échec en plus de ses compteurs : pas de résultat, mort sans bilan en
# dernière ligne, pas de ligne « exécution de <tache> » pour un fichier unitaire `tache` (un bilan
# sorti avant la fin du fichier), statut non nul sans échec au bilan)).
lire_bilan <- function(resultat, tache = NULL) {
  zero <- c(ok = 0L, echec = 0L, attendu = 0L, inattendu = 0L)
  if (!is.list(resultat)) {
    return(list(sortie = character(0), compteurs = zero, anomalie = "processus mort sans résultat"))
  }
  s <- resultat$sortie
  pleines <- which(nzchar(s))
  motif <- "^Bilan : ([0-9]+) OK, ([0-9]+) ECHEC, ([0-9]+) ATTENDU, ([0-9]+) SUCCES INATTENDU$"
  dernier <- if (length(pleines)) max(pleines) else 0L
  if (dernier == 0L || !grepl(motif, s[dernier], useBytes = TRUE)) {
    return(list(sortie = s, compteurs = zero,
                anomalie = sprintf("mort sans bilan (statut %d)", resultat$statut)))
  }
  compteurs <- zero
  compteurs[] <- as.integer(regmatches(s[dernier], regexec(motif, s[dernier]))[[1L]][-1L])
  executee <- is.null(tache) || any(s == paste0("[OK] exécution de ", tache)) ||
    any(startsWith(s, paste0("[ECHEC] exécution de ", tache, " -- ")))
  anomalie <- if (!executee) {
    "sans ligne « exécution de » : fichier non exécuté jusqu'au bout"
  } else if (resultat$statut != 0L && compteurs[["echec"]] + compteurs[["inattendu"]] == 0L) {
    sprintf("statut non nul (%d) avec un bilan sans échec", resultat$statut)
  }
  list(sortie = s[-dernier], compteurs = compteurs, anomalie = anomalie)
}

# --- Matrices de la CI ----------------------------------------------------------------------
# Lecture ligne à ligne de .github/workflows/ci.yml (R base, sans lecteur YAML) : les jobs de la
# matrice doivent lancer exactement toutes les parts. Toute forme non reconnue est un écart.

# Premières lignes de `lignes` qui commencent par l'indentation `retrait`.
.bloc_ci <- function(lignes, retrait) {
  hors <- which(!startsWith(lignes, retrait))
  if (length(hors)) lignes[seq_len(hors[1L] - 1L)] else lignes
}

# Lignes du job `nom`, sans commentaires ni lignes vides ; NULL si le job n'est pas là une fois.
.job_ci <- function(lignes, nom) {
  u <- sub("[[:space:]]+#.*$", "", lignes)
  u <- u[!grepl("^[[:space:]]*(#.*)?$", u)]
  debut <- which(u == paste0("  ", nom, ":"))
  if (length(debut) != 1L) return(NULL)
  .bloc_ci(u[-seq_len(debut)], "    ")
}

# Contenu de l'unique bloc `matrix:` d'un job ; NULL sinon.
.matrice_ci <- function(job) {
  debut <- which(job == "      matrix:")
  if (length(debut) != 1L) return(NULL)
  .bloc_ci(job[-seq_len(debut)], "        ")
}

# Les textes `x` sont-ils les parts k/n, k = 1..n, d'un même n, sans trou ni doublon ?
.parts_completes <- function(x) {
  if (!length(x) || !all(grepl("^[1-9][0-9]{0,2}/[1-9][0-9]{0,2}$", x))) return(FALSE)
  k <- as.integer(sub("/.*$", "", x))
  n <- as.integer(sub("^.*/", "", x))
  all(n == n[1L]) && length(x) == n[1L] && identical(sort(k), seq_len(n[1L]))
}

# Écarts du workflow `lignes` : character(0) si la matrice du job `tests` porte la batterie
# unitaire en parts 1/n à n/n, les deux autres batteries et rien d'autre, et la matrice du job
# `invariance` les parts 1/n à n/n, chaque job lançant la commande de sa matrice.
ecarts_matrices_ci <- function(lignes) {
  ecarts <- character(0)
  noter <- function(texte) ecarts <<- c(ecarts, texte)

  job <- .job_ci(lignes, "tests")
  m <- if (is.null(job)) NULL else .matrice_ci(job)
  if (length(m) < 2L || m[1L] != "        batterie:" || !all(startsWith(m[-1L], "          - "))) {
    noter("tests : matrice non reconnue")
  } else {
    items <- substring(m[-1L], nchar("          - ") + 1L)
    prefixe <- "test_unitaires.R --part="
    unitaire <- startsWith(items, prefixe)
    if (!.parts_completes(substring(items[unitaire], nchar(prefixe) + 1L))) noter("tests : parts incomplètes")
    if (!identical(sort(items[!unitaire], method = "radix"),
                   c("concordance_doc_moteur.R --strict", "test_reproductibilite.R"))) {
      noter("tests : autres batteries")
    }
  }
  if (!"        run: Rscript tests/${{ matrix.batterie }}" %in% job) noter("tests : commande")

  job <- .job_ci(lignes, "invariance")
  m <- if (is.null(job)) NULL else .matrice_ci(job)
  if (length(m) != 1L || !grepl("^        part: \\[[^][]*\\]$", m)) {
    noter("invariance : matrice non reconnue")
  } else {
    items <- trimws(strsplit(sub("^.*\\[(.*)\\]$", "\\1", m), ",", fixed = TRUE)[[1L]])
    if (!.parts_completes(items)) noter("invariance : parts incomplètes")
  }
  commande <- "        run: Rscript tests/controles/invariance_bilan.R --complet --part=${{ matrix.part }}"
  if (!commande %in% job) noter("invariance : commande")
  ecarts
}
