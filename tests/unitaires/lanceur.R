# Tests du lanceur parallèle des batteries (tests/lanceur.R ; #372) : répartition des tâches en
# parts et agrégation des bilans. Exécuté par tests/test_unitaires.R : le harnais est sourcé,
# `racine` est défini.

section("lanceur : répartition des tâches en parts")
lanceur <- new.env(parent = globalenv())
sys.source(file.path(racine, "tests", "lanceur.R"), envir = lanceur)

taches <- c(sprintf("t%02d.R", 1:17), "inconnu_a.R", "inconnu_b.R")
durees <- stats::setNames(c(900, 500, 300, 300, 120, 100, 90, 60, 40, 30, 20, 10, 5, 2, 1, 1, 1), sprintf("t%02d.R", 1:17))
parts <- lapply(1:6, function(n) lanceur$repartir_taches(taches, n, durees))
verifier("parts : pour n = 1 à 6, n parts dont l'union est exactement la liste des tâches, sans doublon, fichiers inconnus de la table compris",
         all(vapply(1:6, function(n) {
           u <- unlist(parts[[n]])
           length(parts[[n]]) == n && !anyDuplicated(u) && identical(sort(u, method = "radix"), sort(taches, method = "radix"))
         }, NA)))
verifier_egal("parts : répartition indépendante de l'ordre des tâches reçues",
              lapply(1:6, function(n) lanceur$repartir_taches(rev(taches), n, durees)), parts)
verifier_egal("parts : les plus longues d'abord, une tâche absente de la table comptée à la durée par défaut",
              list(lanceur$ordonner_taches(c("z.R", "t01.R", "t08.R", "t17.R"), durees),
                   lanceur$repartir_taches(c("t01.R", "t02.R", "t03.R", "t04.R"), 2L, durees)),
              list(c("t01.R", "t08.R", "z.R", "t17.R"), list(c("t01.R"), c("t02.R", "t03.R", "t04.R"))))
verifier_egal("parts : --part et --coeurs : lus, et refusés hors forme",
              list(lanceur$lire_part(NULL), lanceur$lire_part("2/3"), lanceur$nombre_coeurs("7"),
                   vapply(c("0/2", "3/2", "1", "a/b"),
                          function(v) inherits(tryCatch(lanceur$lire_part(v), error = identity), "error"), NA, USE.NAMES = FALSE),
                   vapply(c("0", "-1", "deux", ""),
                          function(v) inherits(tryCatch(lanceur$nombre_coeurs(v), error = identity), "error"), NA, USE.NAMES = FALSE)),
              list(NULL, c(k = 2L, n = 3L), 7L, rep(TRUE, 4L), rep(TRUE, 4L)))

section("lanceur : agrégation des bilans")
bilan_de <- function(sortie, statut) lanceur$lire_bilan(list(sortie = sortie, statut = statut, duree = 1))
ligne_bilan <- "Bilan : 3 OK, 1 ECHEC, 2 ATTENDU, 0 SUCCES INATTENDU"
compte <- function(ok, echec, attendu, inattendu) c(ok = ok, echec = echec, attendu = attendu, inattendu = inattendu)
verifier_egal("agrégation : tâche réussie : compteurs lus, ligne de bilan retirée, aucune anomalie",
              bilan_de(c("[OK] a", "", "Bilan : 1 OK, 0 ECHEC, 0 ATTENDU, 0 SUCCES INATTENDU"), 0L),
              list(sortie = c("[OK] a", ""), compteurs = compte(1L, 0L, 0L, 0L), anomalie = NULL))
verifier_egal("agrégation : tâche en échec : ses échecs sont comptés, sans anomalie en plus",
              bilan_de(c("[ECHEC] b", ligne_bilan), 1L)[c("compteurs", "anomalie")],
              list(compteurs = compte(3L, 1L, 2L, 0L), anomalie = NULL))
verifier_egal("agrégation : tâche morte sans bilan, bilan suivi d'une autre ligne, statut non nul sous un bilan sans échec, processus sans résultat : anomalie",
              list(bilan_de(c("[OK] a", "Erreur"), 1L)$anomalie, bilan_de(character(0), 137L)$anomalie,
                   bilan_de(c(ligne_bilan, "Exécution arrêtée"), 1L)$anomalie,
                   bilan_de("Bilan : 1 OK, 0 ECHEC, 0 ATTENDU, 0 SUCCES INATTENDU", 2L)$anomalie,
                   lanceur$lire_bilan(NULL)$anomalie),
              list("mort sans bilan (statut 1)", "mort sans bilan (statut 137)", "mort sans bilan (statut 1)",
                   "statut non nul (2) avec un bilan sans échec", "processus mort sans résultat"))
verifier_egal("agrégation : fichier unitaire sorti par bilan() puis quit(0), sans ligne « exécution de » : anomalie ; avec la ligne [OK] ou [ECHEC] de sa propre tâche : aucune ; la ligne d'une autre tâche ne compte pas",
              lapply(list(character(0), "[OK] exécution de tests/unitaires/x.R",
                          "[ECHEC] exécution de tests/unitaires/x.R -- panne", "[OK] exécution de tests/unitaires/y.R"),
                     function(l) is.null(lanceur$lire_bilan(list(sortie = c("[OK] a", l, "Bilan : 1 OK, 0 ECHEC, 0 ATTENDU, 0 SUCCES INATTENDU"),
                                                                  statut = 0L, duree = 1), "tests/unitaires/x.R")$anomalie)),
              list(FALSE, TRUE, TRUE, FALSE))
vide <- lanceur$lancer_rscript(c(file.path(racine, "tests", "test_unitaires.R"), "--part=999/999"))
verifier_egal("parts : une part sans tâche de la batterie unitaire échoue (--part=999/999 : statut 1, ligne [ECHEC])",
              list(vide$statut, any(startsWith(vide$sortie, "[ECHEC] batterie unitaire : au moins une tâche dans la part 999/999"))),
              list(1L, TRUE))
rendus <- list()
lanceur$executer_taches(c("a", "b", "c"), function(t) if (t == "b") stop("panne") else list(sortie = t, statut = 0L, duree = 0),
                        2L, function(t, r) rendus[[t]] <<- r$sortie)
verifier_egal("agrégation : exécution à deux : chaque tâche rendue une fois, y compris celle dont le lancement échoue",
              rendus[sort(names(rendus), method = "radix")],
              list(a = "a", b = "erreur du lanceur : panne", c = "c"))

section("lanceur : les matrices de la CI lancent toutes les parts")
verifier_egal("CI : .github/workflows/ci.yml : job tests : batterie unitaire en parts 1/n à n/n, reproductibilité et concordance ; job invariance : parts 1/n à n/n",
              lanceur$ecarts_matrices_ci(readLines(file.path(racine, ".github", "workflows", "ci.yml"), encoding = "UTF-8")),
              character(0))
# Témoins négatifs sur texte construit
u <- function(...) paste0("          - test_unitaires.R --part=", c(...))
autres <- c("          - test_reproductibilite.R", "          - concordance_doc_moteur.R --strict")
ci_essai <- function(batteries = c(u("1/3", "2/3", "3/3"), autres), parts = "        part: [1/2, 2/2]") {
  c("jobs:", "  tests:", "    strategy:", "      matrix:", "        batterie:", batteries, "    steps:",
    "      - name: Batterie", "        run: Rscript tests/${{ matrix.batterie }}", "", "  invariance:", "    strategy:",
    "      matrix:", parts, "    steps:", "      - name: Invariance",
    "        run: Rscript tests/controles/invariance_bilan.R --complet --part=${{ matrix.part }}")
}
ecarts <- function(...) lanceur$ecarts_matrices_ci(ci_essai(...))
verifier_egal("CI, témoin conforme : texte construit sans écart, commentaires compris",
              list(ecarts(), ecarts(batteries = c("          # quatre parts", u("2/3", "1/3", "3/3 # la dernière"), autres))),
              list(character(0), character(0)))
verifier_egal("CI, témoins négatifs de la batterie unitaire : part manquante, doublon, doublon en plus, n différents, part en commentaire",
              lapply(list(u("1/3", "3/3"), u("1/3", "2/3", "2/3"), u("1/3", "2/3", "3/3", "3/3"), u("1/3", "2/3", "3/4"),
                          c(u("1/3", "2/3"), "          # - test_unitaires.R --part=3/3")),
                     function(x) ecarts(batteries = c(x, autres))),
              rep(list("tests : parts incomplètes"), 5L))
verifier_egal("CI, témoins négatifs de l'invariance : part manquante, doublon, n différents, matrice en commentaire",
              lapply(c("        part: [1/2]", "        part: [1/2, 1/2]", "        part: [1/2, 2/3]", "        # part: [1/2, 2/2]"),
                     function(x) ecarts(parts = x)),
              c(rep(list("invariance : parts incomplètes"), 3L), list("invariance : matrice non reconnue")))
verifier_egal("CI, témoins négatifs de forme : batterie absente, exclude ajouté, parts en liste à puces, commande sans --part, job absent",
              list(ecarts(batteries = c(u("1/1"), autres[1L])),
                   ecarts(batteries = c(u("1/1"), autres, "        exclude:", "          - batterie: test_reproductibilite.R")),
                   ecarts(parts = c("        part:", "          - 1/1")),
                   lanceur$ecarts_matrices_ci(sub(" --part=${{ matrix.part }}", "", ci_essai(), fixed = TRUE)),
                   lanceur$ecarts_matrices_ci(sub("  invariance:", "  autre:", ci_essai(), fixed = TRUE))),
              list("tests : autres batteries", "tests : matrice non reconnue", "invariance : matrice non reconnue",
                   "invariance : commande", c("invariance : matrice non reconnue", "invariance : commande")))
