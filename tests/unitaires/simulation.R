# Tests unitaires du module `simulation` (R/simulation.R) et des fonctions ecrire_jeu() et
# lire_jeu() du module `lecture` (#19). Exécuté par tests/test_unitaires.R : le package est
# installé et chargé, le harnais est sourcé, `racine` est défini. Les jeux sont ceux de
# tests/jeux_v1.R (définitions des jeux versionnés) ; la comparaison aux fichiers versionnés
# sous inst/extdata/jeux/ est dans tests/test_reproductibilite.R.

ns <- asNamespace("provie")
source(file.path(racine, "tests", "jeux_v1.R"), local = TRUE)
d <- dictionnaire()
motif_de <- function(expr) tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif,
                                    error = function(e) paste("autre :", conditionMessage(e)))
A <- DATE_EXTRACTION_V1
A0 <- as.Date("2024-12-31")

section("simulation : exports et catalogue")
verifier("simuler_base(), ecrire_jeu() et lire_jeu() sont exportés",
         all(c("simuler_base", "ecrire_jeu", "lire_jeu") %in% getNamespaceExports("provie")))
verifier("catalogue des défauts simulés : rangs 1..n, codes et paramètres du dictionnaire (§ 9)",
         identical(ns$DEFAUTS_SIMULES$rang, seq_len(nrow(ns$DEFAUTS_SIMULES))) &&
           all(sub("[a-z]$", "", ns$DEFAUTS_SIMULES$code) %in% sub("[a-z]$", "", d$defauts$code)) &&
           all(mapply(function(code, p) p == d$defauts$parametre_intensite[d$defauts$code == code],
                      ns$DEFAUTS_SIMULES$code, ns$DEFAUTS_SIMULES$parametre)) &&
           all(mapply(function(code, t) t %in% strsplit(d$defauts$tables[d$defauts$code == code], ";")[[1L]],
                      ns$DEFAUTS_SIMULES$code, ns$DEFAUTS_SIMULES$table)))

section("simulation : forme du jeu simulé (ADR 0010, point 19)")
set.seed(4242)
etat <- .Random.seed
j1 <- simuler_jeu_v1("v1-modeste-04")
verifier("simuler_base() restaure l'état du générateur de l'appelant", identical(.Random.seed, etat))
j2 <- simuler_jeu_v1("v1-modeste-07")
obligatoires <- d$tables$table[d$tables$obligatoire == "O"]
verifier("classe jeu_simule ; champs base, loi_vraie, verite, manifeste, declarations",
         inherits(j1, "jeu_simule") && identical(names(j1), c("base", "loi_vraie", "verite", "manifeste", "declarations")))
verifier("base : les tables obligatoires du dictionnaire, dans son ordre",
         identical(names(j1$base), obligatoires))
verifier("base : colonnes de chaque table dans l'ordre du dictionnaire",
         all(vapply(names(j1$base), function(t) identical(names(j1$base[[t]]), d$colonnes$colonne[d$colonnes$table == t]), NA)))
verifier("base : types conformes au dictionnaire (controler_types)", {
  controler_types(j1$base); controler_types(j2$base); TRUE
})
verifier("base : noms de lignes automatiques",
         all(vapply(c(j1$base, j2$base), function(df) identical(attr(df, "row.names"), seq_len(nrow(df))) ||
                      (nrow(df) == 0L), NA)))
verifier_egal("loi vraie portée telle quelle", j2$loi_vraie, loi_vraie_v1("v1-modeste-07"))
verifier_egal("verite : tables de ce que l'organisme ignore et registre",
              names(j1$verite), c("flux_futurs", "etats_vrais", "familles_vraies", "sinistres_non_declares", "defauts"))
verifier_egal("registre : colonnes du point 19", names(j2$verite$defauts),
              c("code", "parametre", "rang", "table", "cle", "colonne", "valeur_propre", "valeur_injectee"))
verifier("registre du jeu sans défaut : vide", nrow(j1$verite$defauts) == 0L)
verifier("registre de v1-modeste-07 : chaque défaut simulé au moins une fois",
         setequal(unique(j2$verite$defauts$code), ns$DEFAUTS_SIMULES$code))
verifier_egal("manifeste : champs dans l'ordre de l'ADR 0010, onzième série, (c)", names(j1$manifeste),
              c("nom", "version_dictionnaire", "version_provie", "version_simulateur", "graines", "date_extraction",
                "volumetrie", "description", "date_visa", "colonnes_verite"))
verifier("manifeste : version_simulateur = VERSION_SIMULATEUR (entier)",
         identical(j1$manifeste$version_simulateur, ns$VERSION_SIMULATEUR) && is.integer(ns$VERSION_SIMULATEUR))
# maintien_deces (dictionnaire 1.6, P6) : constante du simulateur, hors de la loi vraie (M678 ;
# spécification `donnees` v1.9, § 9.7) : FALSE sur la garantie deces d'un contrat collectif,
# manquante ailleurs (une valeur présente hors condition serait hors_domaine)
maintien_attendu <- function(b) {
  gs <- b$garanties_souscrites
  nature <- b$contrats$nature_contrat[match(gs$id_contrat, b$contrats$id_contrat)]
  ifelse(gs$code_garantie == "deces" & nature != "individuel", FALSE, NA)
}
verifier("maintien_deces (P6, M678) : FALSE sur la garantie deces de chaque contrat collectif, manquante ailleurs (v1-modeste-04, -07)",
         identical(j1$base$garanties_souscrites$maintien_deces, maintien_attendu(j1$base)) &&
           identical(j2$base$garanties_souscrites$maintien_deces, maintien_attendu(j2$base)) &&
           sum(j1$base$garanties_souscrites$maintien_deces %in% FALSE) == 5L)
verifier("schéma de la vérité : tables et types de SCHEMA_VERITE, copiés dans manifeste$colonnes_verite",
         identical(names(j2$verite), names(ns$SCHEMA_VERITE)) &&
           all(vapply(names(ns$SCHEMA_VERITE), function(t) {
             identical(names(j2$verite[[t]]), names(ns$SCHEMA_VERITE[[t]])) &&
               identical(unname(vapply(j2$verite[[t]], function(x) if (inherits(x, "Date")) "Date" else class(x), "")),
                         unname(ns$SCHEMA_VERITE[[t]]))
           }, NA)) &&
           identical(j2$manifeste$colonnes_verite, lapply(ns$SCHEMA_VERITE, as.list)) &&
           identical(names(ns$SCHEMA_VERITE$defauts), ns$COLONNES_REGISTRE))
ff <- j1$verite$flux_futurs
debut_arret <- tapply(as.numeric(j1$verite$etats_vrais$date_debut), j1$verite$etats_vrais$id_sinistre, min)
en_arret <- ff$id_sinistre %in% names(debut_arret)
verifier("flux_futurs : date_survenance égale au début de la trajectoire vraie de l'arrêt (etats_vrais)",
         all(as.numeric(ff$date_survenance[en_arret]) == debut_arret[ff$id_sinistre[en_arret]]))
apres <- ff$date_survenance > A
fin_etat <- j1$verite$etats_vrais[j1$verite$etats_vrais$etat == "eteint", , drop = FALSE]
verifier("flux_futurs : id_sinistre_origine NA pour un sinistre survenu, arrêt éteint à la survenance du décès sinon (R4)",
         all(is.na(ff$id_sinistre_origine[!apres])) && any(apres) && !anyNA(ff$id_sinistre_origine[apres]) &&
           all(mapply(function(o, d) any(fin_etat$id_sinistre == o & fin_etat$date_debut == d),
                      ff$id_sinistre_origine[apres], ff$date_survenance[apres])))
verifier("flux_futurs : décès survenus après l'extraction distingués (date_survenance > extraction, sinistre inconnu)",
         any(ff$date_survenance > A) && all(!ff$sinistre_connu[ff$date_survenance > A]) &&
           all(ff$code_garantie[ff$date_survenance > A] == "deces"))
# chaînes attendues marquées UTF-8 (sous une locale C, un littéral accentué du script ne l'est pas)
u8 <- function(x) { Encoding(x) <- "UTF-8"; x }
verifier_egal("format() : décomptes du jeu (nom, versions, visa, tables, registre par code, déclarations)",
              format(j2)[c(1L, 2L, 4L, 5L)],
              u8(c("jeu simulé v1-modeste-07 (extraction du 2025-12-31)",
                paste0("  dictionnaire 1.6, simulateur 2, provie ", j2$manifeste$version_provie, ", visa ",
                       if (is.na(j2$manifeste$date_visa)) "non renseigné" else format(j2$manifeste$date_visa)),
                paste0("  registre des défauts : ", nrow(j2$verite$defauts), " ligne(s) ; par code : D01b 4, D02a 4, ",
                       "D02b 3, D03a 11, D03b 6, D03c 11, D03g 1, D04b 4, D05 2, D06 3, D09 1, D13 4"),
                "  déclarations : declarations, conventions")))
verifier("format() : lignes de chaque table de la base",
         identical(format(j1)[3L], paste0("  base : ", paste(paste0(names(j1$base), " ", vapply(j1$base, nrow, 0L)),
                                                             collapse = ", "))))
sortie <- utils::capture.output(rendu <- withVisible(print(j1)))
verifier("print() imprime format() et rend le jeu, invisible",
         identical(sortie, utils::capture.output(cat(format(j1), sep = "\n"))) && identical(rendu$value, j1) &&
           !rendu$visible)
verifier("manifeste : volumétrie = nombre de lignes de chaque table",
         identical(j2$manifeste$volumetrie, lapply(j2$base, nrow)))
verifier("manifeste : graines et date d'extraction consignées",
         identical(j1$manifeste$graines, GRAINES_V1) && identical(j1$manifeste$date_extraction, A))
verifier("volumétrie modeste : quelques centaines d'assurés, quelques dizaines de sinistres",
         nrow(j1$base$assures) >= 100L && nrow(j1$base$assures) <= 1000L &&
           nrow(j1$base$sinistres) >= 20L && nrow(j1$base$sinistres) <= 200L)
verifier("portefeuille à garanties liées : décès, incapacité, invalidité sur chaque contrat",
         all(vapply(split(j1$base$garanties_souscrites$code_garantie, j1$base$garanties_souscrites$id_contrat),
                    function(x) setequal(x, c("deces", "incapacite", "invalidite")), NA)) &&
           setequal(unique(j1$base$sinistres$nature_sinistre), c("deces", "arret_travail")))
verifier_egal("deux tirages de mêmes entrées : identiques", simuler_jeu_v1("v1-modeste-04"), j1)

section("simulation : flux séparés et défauts indépendants (E4.9)")
# Jeu propre reconstitué du jeu à défauts et de son registre (valeurs propres ; lignes
# ajoutées retirées) : identique au jeu sans défaut tiré aux mêmes graines.
reconstituer <- function(base, registre) {
  for (k in seq_len(nrow(registre))) {
    r <- registre[k, ]
    t <- base[[r$table]]
    i <- which(t[[1L]] == r$cle)
    if (is.na(r$colonne)) next
    x <- t[[r$colonne]]
    propre <- if (is.na(r$valeur_propre)) x[NA_integer_] else
      switch(class(x)[1L], Date = as.Date(r$valeur_propre), numeric = as.numeric(r$valeur_propre),
             integer = as.integer(r$valeur_propre), logical = r$valeur_propre == "T", r$valeur_propre)
    base[[r$table]][[r$colonne]][i] <- propre
  }
  ajoutees <- registre[is.na(registre$colonne), , drop = FALSE]
  for (t in unique(ajoutees$table)) {
    garder <- !(base[[t]][[1L]] %in% ajoutees$cle[ajoutees$table == t])
    base[[t]] <- base[[t]][garder, , drop = FALSE]
    rownames(base[[t]]) <- NULL
  }
  base
}
verifier_egal("jeu propre de v1-modeste-07 (base et registre) = base de v1-modeste-04",
              reconstituer(j2$base, j2$verite$defauts), j1$base)
verifier("tables de vérité du jeu propre inchangées par les défauts",
         identical(j1$verite[1:4], j2$verite[1:4]))
te <- d$types_evenements
complet <- ns$.injecter_defauts(j1$base, j2$loi_vraie$defauts, GRAINES_V1$defauts, A, te)
verifier_egal("injection sur le jeu propre = jeu simulé (base et registre)",
              complet, list(base = j2$base, registre = j2$verite$defauts))
# Chaque défaut désactivé : les autres défauts (registre) inchangés, et la base ne diffère que
# par les cellules et lignes du défaut retiré (reconstituées).
independants <- vapply(ns$DEFAUTS_SIMULES$parametre, function(p) {
  intensites <- j2$loi_vraie$defauts
  intensites[[p]] <- 0
  sans <- ns$.injecter_defauts(j1$base, intensites, GRAINES_V1$defauts, A, te)
  reg <- complet$registre
  du_defaut <- reg$parametre == p
  attendu <- reg[!du_defaut, , drop = FALSE]
  rownames(attendu) <- NULL
  identical(sans$registre, attendu) && identical(sans$base, reconstituer(complet$base, reg[du_defaut, , drop = FALSE]))
}, NA)
verifier("désactiver un défaut ne change ni le jeu propre ni les autres défauts (douze défauts)", all(independants))
seul <- vapply(ns$DEFAUTS_SIMULES$parametre, function(p) {
  intensites <- lapply(j2$loi_vraie$defauts, function(x) 0)
  intensites[[p]] <- j2$loi_vraie$defauts[[p]]
  r <- ns$.injecter_defauts(j1$base, intensites, GRAINES_V1$defauts, A, te)$registre
  attendu <- complet$registre[complet$registre$parametre == p, , drop = FALSE]
  rownames(attendu) <- NULL
  identical(r, attendu)
}, NA)
verifier("activer un défaut seul rend ses lignes du registre complet (douze défauts)", all(seul))
# A8 : un paramètre du flux information (cadence de saisie des événements) ne change pas les
# sorties des flux amont (population, famille, sinistres)
lv_cad <- loi_vraie_v1("v1-modeste-04")
lv_cad$cadences$saisie_evenement <- 21
cad <- simuler_base(lv_cad, GRAINES_V1, A, nom = "v1-modeste-98", description = "essai")
verifier("flux séparés : une autre cadence de saisie ne change ni trajectoires, ni familles, ni population, ni cotisations",
         identical(cad$verite$etats_vrais, j1$verite$etats_vrais) &&
           identical(cad$verite$familles_vraies[, 1:4], j1$verite$familles_vraies[, 1:4]) &&
           identical(cad$base$assures, j1$base$assures) && identical(cad$base$affiliations, j1$base$affiliations) &&
           identical(cad$base$cotisations, j1$base$cotisations) &&
           identical(cad$base$sinistres$date_survenance, j1$base$sinistres$date_survenance) &&
           !identical(cad$base$evenements$date_saisie, j1$base$evenements$date_saisie))
g_info <- GRAINES_V1
g_info$information <- 1L
autre <- simuler_base(loi_vraie_v1("v1-modeste-04"), g_info, A, nom = "v1-modeste-99", description = "essai")
verifier("flux séparés : une autre graine d'information ne change ni les trajectoires vraies ni les familles",
         identical(autre$verite$etats_vrais, j1$verite$etats_vrais) &&
           identical(autre$verite$familles_vraies[, 1:4], j1$verite$familles_vraies[, 1:4]) &&
           identical(autre$base$cotisations, j1$base$cotisations) &&
           !identical(autre$base$sinistres$date_saisie, j1$base$sinistres$date_saisie))

section("simulation : refus d'appel")
lv <- loi_vraie_v1("v1-modeste-04")
sim <- function(loi = lv, graines = GRAINES_V1, date = A, nom = "v1-modeste-04") {
  simuler_base(loi, graines, date, nom = nom, description = "essai")
}
verifier_egal("loi vraie sans argument : jeu_invalide", motif_de(simuler_base(lv, GRAINES_V1, A)), "jeu_invalide")
verifier_egal("graine manquante : jeu_invalide", motif_de(sim(graines = GRAINES_V1[-1])), "jeu_invalide")
verifier_egal("graine non entière : jeu_invalide",
              motif_de(sim(graines = replace(GRAINES_V1, "famille", list(1.5)))), "jeu_invalide")
verifier_egal("nom hors de la forme <jalon>-<volumetrie>-<nn> : jeu_invalide", motif_de(sim(nom = "jeu 1")),
              "jeu_invalide")
verifier_egal("date d'extraction non Date : jeu_invalide", motif_de(sim(date = "2025-12-31")), "jeu_invalide")
verifier_egal("loi vraie d'une autre version : jeu_invalide", motif_de(sim(loi = replace(lv, "version", list(2L)))),
              "jeu_invalide")
sans_cadence <- lv
sans_cadence$cadences$instruction <- NULL
verifier_egal("feuille de la loi vraie absente (aucune valeur par défaut) : jeu_invalide",
              motif_de(sim(loi = sans_cadence)), "jeu_invalide")
inconnu <- lv
inconnu$defauts$suite_impossible <- 0
verifier_egal("paramètre d'un défaut non simulé : jeu_invalide", motif_de(sim(loi = inconnu)), "jeu_invalide")
hors <- lv
hors$defauts$orpheline <- 1.5
verifier_egal("intensité hors de [0 ; 1] : jeu_invalide", motif_de(sim(loi = hors)), "jeu_invalide")
manque <- lv
manque$defauts$orpheline <- NULL
verifier_egal("intensité non déclarée : jeu_invalide", motif_de(sim(loi = manque)), "jeu_invalide")
verifier_egal("declarations d'une entrée inconnue : jeu_invalide",
              motif_de(simuler_base(lv, GRAINES_V1, A, nom = "v1-modeste-04", description = "essai",
                                    declarations = list(seuils = list()))), "jeu_invalide")
verifier("declarations réduites aux conventions : admises (A1)",
         identical(simuler_base(lv, GRAINES_V1, A, nom = "v1-modeste-04", description = "essai",
                                declarations = list(conventions = list(age = "revolu")))$declarations,
                   list(conventions = list(age = "revolu"))))
verifier_egal("extraction avant le début de l'historique : jeu_invalide",
              motif_de(sim(date = as.Date("2017-12-31"))), "jeu_invalide")
# revue finale, m6 : contrôles d'entrée (erreurs non classées ou acceptation silencieuse avant) ;
# appels différés (fonctions), évalués un à un sous motif_de()
modifier <- function(chemin, valeur) {
  l <- lv
  l[[chemin]] <- valeur
  l
}
cas_m6 <- list(
  list("date d'extraction infinie", function() sim(date = structure(Inf, class = "Date"))),
  list("date d'extraction non entière", function() sim(date = A + 0.5)),
  list("cadence négative", function() sim(loi = modifier(c("cadences", "saisie_sinistre"), -30))),
  list("taux d'incidence négatif", function() sim(loi = modifier(c("tables", "incidence_arret", "taux"),
                                                                  -lv$tables$incidence_arret$taux))),
  list("taux de cotisation infini", function() sim(loi = modifier(c("garanties", "deces", "taux_cotisation"), Inf))),
  list("aucun contrat", function() sim(loi = modifier(c("portefeuille", "nombre_contrats"), 0L))),
  list("aucun assuré par contrat", function() sim(loi = modifier(c("portefeuille", "assures_par_contrat"), 0L))),
  list("âge d'entrée minimal supérieur au maximal",
       function() sim(loi = modifier(c("portefeuille", "age_entree_min"), 59))),
  list("âge d'entrée maximal non inférieur à l'âge de retraite",
       function() sim(loi = modifier(c("portefeuille", "age_entree_max"), 62))),
  list("arrondi du salaire nul", function() sim(loi = modifier(c("portefeuille", "salaire_arrondi"), 0))),
  list("clé inconnue dans la loi vraie", function() sim(loi = modifier(c("portefeuille", "coquille"), 1))),
  list("sous-liste vide inconnue dans la loi vraie", function() sim(loi = modifier("annexe", list()))))
for (k in cas_m6) verifier_egal(paste0(k[[1L]], " : jeu_invalide (revue finale, m6)"), motif_de(k[[2L]]()), "jeu_invalide")
# revue finale, C6 : effet du dernier contrat possible (début de l'historique + 23 mois, le
# 1er décembre 2019) postérieur à l'extraction : refus ; extraction à cette date : admise
verifier_egal("extraction avant l'effet du dernier contrat possible : jeu_invalide (revue finale, C6)",
              motif_de(sim(date = as.Date("2019-11-30"))), "jeu_invalide")
verifier("extraction à l'effet du dernier contrat possible : admise, aucun contrat d'effet postérieur",
         { j <- sim(date = as.Date("2019-12-01")); all(j$base$contrats$date_effet <= as.Date("2019-12-01")) })
# revue finale, C7 : uniformes d'invalidité (une par mois sur l'écart des âges plus un an) qui
# ne couvrent pas l'horizon en pas de 30 jours : refus (écart de 70 ans) ; 68 ans : admis
verifier_egal("écart de 70 ans entre âge d'entrée minimal et retraite : jeu_invalide (revue finale, C7)",
              motif_de(sim(loi = { l <- modifier(c("portefeuille", "age_entree_min"), 0)
                                   l$portefeuille$age_retraite <- 70L; l })), "jeu_invalide")
verifier("écart de 68 ans : admis",
         inherits(sim(loi = { l <- modifier(c("portefeuille", "age_entree_min"), 0)
                              l$portefeuille$age_retraite <- 68L; l }), "jeu_simule"))

section("simulation : tables vides et cas limites (revue finale, M2, C2 à C5, C10)")
# Types de la vérité conformes à SCHEMA_VERITE (simuler_base() le contrôle aussi) et de la base
# au dictionnaire, pour un jeu aux tables éventuellement vides.
types_ok <- function(j) {
  controler_types(j$base)
  all(vapply(names(ns$SCHEMA_VERITE), function(t) {
    identical(vapply(j$verite[[t]], ns$.type_colonne, ""), ns$SCHEMA_VERITE[[t]])
  }, NA))
}
debut <- lv$portefeuille$debut_historique
sans_decalage <- modifier(c("portefeuille", "decalage_effet_mois_max"), 0L)
for (k in c(1, 30, 180)) {
  j <- sim(loi = sans_decalage, date = debut + k)
  verifier(paste0("extraction au début de l'historique + ", k, " jours (effets au début) : jeu rendu, types conformes"),
           inherits(j, "jeu_simule") && types_ok(j))
}
j <- sim(loi = sans_decalage, date = debut + 1)
verifier("début de l'historique + 1 jour : aucun sinistre, événement, prestation ni cotisation (tables vides typées)",
         all(vapply(j$base[c("sinistres", "dossiers", "evenements", "prestations", "cotisations")], nrow, 0L) == 0L) &&
           nrow(j$verite$flux_futurs) == 0L && is.character(j$verite$flux_futurs$id_sinistre_origine))
nuls <- lv
nuls$tables$incidence_arret$taux[] <- 0
nuls$tables$mortalite$qx_femmes[] <- 0
nuls$tables$mortalite$qx_hommes[] <- 0
j <- sim(loi = nuls)
verifier("incidence et mortalité nulles : aucun sinistre, jeu rendu, types conformes (aucun flux futur)",
         nrow(j$base$sinistres) == 0L && nrow(j$verite$flux_futurs) == 0L && types_ok(j))
sans_cot <- lv
for (g in c("deces", "incapacite", "invalidite")) sans_cot$garanties[[g]]$taux_cotisation <- 0
j <- sim(loi = sans_cot)
verifier("taux de cotisation nuls : aucune cotisation émise, table vide typée",
         nrow(j$base$cotisations) == 0L && types_ok(j))
j <- sim(loi = modifier(c("portefeuille", "part_conjoint"), 0))
verifier("part_conjoint nulle : familles_vraies vide, id_membre en texte (revue finale, C3)",
         nrow(j$verite$familles_vraies) == 0L && is.character(j$verite$familles_vraies$id_membre) && types_ok(j))
certain <- lv
certain$tables$mortalite$qx_femmes[] <- 1
certain$tables$mortalite$qx_hommes[] <- 1
j <- sim(loi = certain)
verifier("qx = 1 : décès certain au premier pas d'activité, jeu rendu (revue finale, C5)",
         inherits(j, "jeu_simule") && all(j$base$sinistres$nature_sinistre == "deces") && types_ok(j))
# revue finale, C10 : encaissements datés de l'extraction (le 14 février : émission au 14e jour
# de la période annuelle, encaissement 30 jours après) non éligibles à D01b ; chaque copie est
# datée après son original
doublons <- lv
doublons$defauts$doublon_contenu <- 1
j <- sim(loi = doublons, date = as.Date("2021-02-14"))
co <- j$base$cotisations
reg <- j$verite$defauts[j$verite$defauts$code == "D01b", , drop = FALSE]
verifier("D01b : encaissements datés de l'extraction non copiés, chaque copie datée après l'original (revue finale, C10)",
         any(co$nature_mouvement == "encaissement" & co$date_mouvement == as.Date("2021-02-14")) && nrow(reg) > 0L &&
           !any(reg$valeur_injectee %in% co$id_cotisation[co$date_mouvement == as.Date("2021-02-14")]) &&
           all(co$date_mouvement[match(reg$cle, co$id_cotisation)] >
                 co$date_mouvement[match(reg$valeur_injectee, co$id_cotisation)]))

section("simulation : controler_base() accepte chaque jeu (critère 8)")
# Déclarations du jeu complétées du seuil de D07 (b), d07b_mois = 6 (valeur des plans de
# référence, M337 ; spécification `donnees` v1.6, § 8.12) : sans lui, une unité en service à
# l'arrêté demande la déclaration (les jeux versionnés ne la portent pas, M189).
avec_d07b <- function(declarations) { declarations$seuils$d07b_mois <- 6L; declarations }
# Exclusion de D12 pour engagement, action conserver (valeur du plan de référence de V2, M337 ;
# spécification `donnees` v1.6, § 8.12) : au 2024-12-31, v1-modeste-06 détecte D12 sur SI0181
# (EV00429, suite visible commençant par une sortie), qui demande l'exclusion.
avec_d12 <- function(declarations) {
  declarations$exclusions <- list(list(motif = "D12", famille = "engagement", action = "conserver"))
  declarations
}
bilan_de <- function(j, arrete) {
  controler_base(j$base, arrete, avec_d07b(j$declarations$declarations), j$declarations$conventions)
}
# Nombre de lignes injectées par (code, table) : identifiants distincts du registre.
injectees <- function(reg) {
  cles <- unique(reg[, c("code", "table", "cle")])
  tapply(cles$cle, paste(cles$code, cles$table), length)
}
for (arrete in list(A, A0)) {
  etiquette <- format(arrete)
  r1 <- bilan_de(j1, arrete)
  verifier(paste0("v1-modeste-04 à ", etiquette, " : aucun constat, aucune déclaration requise, vue définitive"),
           nrow(r1$controles) == 0L && nrow(r1$declarations_requises) == 0L && nrow(r1$refus_tables) == 0L &&
             !r1$vue$provisoire)
  # D03d (#116) : écrit, non exécuté hors orchestration (appel autonome, population non transmise, M1136)
  verifier(paste0("v1-modeste-04 à ", etiquette, " : seuls non exécutés, les reports et les états transitoires déclarés (non_implemente ; D03h non lisible retiré par P6), et D03d sans population transmise (population_non_transmise, #116)"),
           all(r1$controles_non_executes$cause[r1$controles_non_executes$code != "D03d"] %in% "non_implemente") &&
             identical(r1$controles_non_executes$cause[r1$controles_non_executes$code == "D03d"], "population_non_transmise"))
  r2 <- bilan_de(j2, arrete)
  verifier(paste0("v1-modeste-07 à ", etiquette, " : jeu de contrôle, D09 refuse prestations.montant (seul refus)"),
           identical(r2$refus_tables[, c("table", "colonne", "motif")],
                     data.frame(table = "prestations", colonne = "montant", motif = "D09", stringsAsFactors = FALSE)))
  verifier(paste0("v1-modeste-07 à ", etiquette, " : aucune déclaration requise"), nrow(r2$declarations_requises) == 0L)
  reg <- j2$verite$defauts
  verifier(paste0("v1-modeste-07 à ", etiquette, " : chaque défaut injecté figure au bilan, aucun autre code"),
           setequal(paste(r2$controles$code, r2$controles$table), unique(paste(reg$code, reg$table))))
  # identifiants détectés : parmi les lignes injectées du même défaut
  inclus <- vapply(seq_len(nrow(r2$controles)), function(k) {
    ids <- strsplit(r2$controles$identifiants[k], ";", fixed = TRUE)[[1L]]
    all(ids %in% reg$cle[reg$code == r2$controles$code[k] & reg$table == r2$controles$table[k]])
  }, NA)
  verifier(paste0("v1-modeste-07 à ", etiquette, " : identifiants détectés parmi les lignes injectées"), all(inclus))
  n_inj <- injectees(reg)
  n_det <- tapply(r2$controles$nombre, paste(r2$controles$code, r2$controles$table), max)
  if (identical(arrete, A)) {
    verifier_egal("v1-modeste-07 à l'extraction : détection exacte = injection (spécification, § 2.5, critère 4)",
                  n_det[names(n_inj)], n_inj)
  } else {
    # règles B et P (base entière, indépendantes de l'arrêté) : exactes à tout arrêté ; règle V
    # (vue) : au plus les lignes injectées
    bp <- c("D02b prestations", "D02b evenements", "D03g prestations", "D04b cotisations", "D09 prestations")
    bp <- intersect(bp, names(n_inj))
    verifier_egal(paste0("v1-modeste-07 à ", etiquette, " : règles B et P exactes"), n_det[bp], n_inj[bp])
    verifier(paste0("v1-modeste-07 à ", etiquette, " : règle V, au plus les lignes injectées"),
             all(n_det[names(n_inj)] <= n_inj))
  }
}

# W8 (#40, précision P2) : sans déclaration au 2024-12-31, PR00027 (D03g) est non déterminée,
# hors de la population des règles V : aucune ligne de controles_non_executes pour son propre
# verdict (D02a sur prestations.fin_periode la détecte quand elle est visible) ; les autres
# lignes non exécutées sont celles du bilan avec déclarations, plus les seuils de D02c et la
# composante paiements_cumules de l'enjeu (inchangées à 325555f ; retirée par #72 : le refus D09
# de PR00010 est de portée ligne, le dossier de PR00027 ne lit pas cette ligne), et D07 (b) sans son seuil
# d07b_mois (un dossier incapacite en service, spécification `donnees` v1.6, § 8.2 ; le bilan
# avec déclarations le porte, avec_d07b()), et D12 (cause (γ) declaration_absente, D02b) : sans
# l'hypothèse de D02b, l'entree_incapacite EV00059 de SI0028 est non déterminée, et la sortie
# EV00063 retenue commence ou non la suite visible (§ 8.8)
r_sans <- controler_base(j2$base, A0, conventions = j2$declarations$conventions)
r_avec <- bilan_de(j2, A0)
cles_ne <- function(r) with(r$controles_non_executes, paste(code, table, colonne, cause))
verifier_egal("W8 (#40) : v1-modeste-07 sans déclaration au 2024-12-31 : PR00027 non déterminée (D03g), aucune ligne (D02a, prestations) dans controles_non_executes ; lignes non exécutées = celles avec déclarations, plus D02c (declaration_absente), D07b et D12 (plus paiements_cumules depuis #72 : refus D09 de PR00010 de portée ligne) ; D02a sur PR00039 seule",
              list(with(r_sans$vue$visibilite_non_determinee, identifiants[table == "prestations"]),
                   nrow(r_sans$controles_non_executes[r_sans$controles_non_executes$code == "D02a", ]),
                   setdiff(cles_ne(r_sans), cles_ne(r_avec)),
                   r_sans$controles$identifiants[r_sans$controles$code == "D02a"]),
              list("PR00027", 0L, c("D02c assures NA declaration_absente", "D02c famille NA declaration_absente",
                                    "D07b dossiers NA declaration_absente", "D12 evenements type_evenement declaration_absente"),
                   "PR00039"))

section("lecture : ecrire_jeu() et lire_jeu() (ADR 0010, point 20)")
dossier <- tempfile("jeu-")
verifier("ecrire_jeu() rend le dossier, invisible", identical(withVisible(ecrire_jeu(j2, dossier))$visible, FALSE))
attendus <- c("base", "declarations.txt", "empreintes.md5", "loi_vraie.txt", "manifeste.txt", "verite")
verifier_egal("disposition : base/, verite/, loi_vraie.txt, manifeste.txt, empreintes.md5, declarations.txt",
              sort(list.files(dossier), method = "radix"), attendus)
verifier_egal("base/<table>.csv : une par table", sort(list.files(file.path(dossier, "base")), method = "radix"),
              sort(paste0(names(j2$base), ".csv"), method = "radix"))
verifier_egal("lire_jeu(ecrire_jeu(j)) identique à j", lire_jeu(dossier), j2)
md5 <- readLines(file.path(dossier, "empreintes.md5"))
fichiers <- substring(md5, 35L)
verifier("empreintes.md5 : une ligne « md5  chemin » par fichier, triées, MD5 exacts",
         all(grepl("^[0-9a-f]{32}  ", md5)) && identical(fichiers, sort(fichiers, method = "radix")) &&
           length(fichiers) == length(j2$base) + length(j2$verite) + 3L &&
           identical(substr(md5, 1L, 32L), unname(as.character(tools::md5sum(file.path(dossier, fichiers))))))
d1 <- tempfile("jeu-")
ecrire_jeu(j1, d1)
verifier_egal("jeu sans défaut : aller-retour identique", lire_jeu(d1), j1)
sans_dec <- j1
sans_dec$declarations <- NULL
d3 <- tempfile("jeu-")
ecrire_jeu(sans_dec, d3)
verifier("jeu sans déclarations : pas de declarations.txt, aller-retour identique",
         !file.exists(file.path(d3, "declarations.txt")) && identical(lire_jeu(d3), sans_dec))
verifier_egal("dossier non vide : fichier_invalide", motif_de(ecrire_jeu(j1, d1)), "fichier_invalide")
verifier_egal("objet qui n'est pas un jeu simulé : jeu_invalide", motif_de(ecrire_jeu(unclass(j1), tempfile())),
              "jeu_invalide")
mauvais <- j1
mauvais$manifeste$colonnes_verite$defauts$rang <- "character"
verifier_egal("types de verite non décrits par le manifeste : jeu_invalide", motif_de(ecrire_jeu(mauvais, tempfile())),
              "jeu_invalide")
vide <- j1
vide$verite$etats_vrais$etat[1L] <- ""
e <- tryCatch({ ecrire_jeu(vide, tempfile()); NULL }, refus_provie = function(e) e)
verifier("refus d'écriture d'une table de vérité : message préfixé « ecrire_jeu() : verite/<nom> » (audit m2)",
         !is.null(e) && startsWith(conditionMessage(e), "ecrire_jeu() : verite/etats_vrais : "))
copie <- function(source) {
  cible <- tempfile("jeu-")
  dir.create(cible)
  file.copy(list.files(source, full.names = TRUE), cible, recursive = TRUE)
  cible
}
altere <- copie(dossier)
x <- readBin(file.path(altere, "loi_vraie.txt"), "raw", n = file.info(file.path(altere, "loi_vraie.txt"))$size)
x[length(x) - 1L] <- as.raw(as.integer(x[length(x) - 1L]) %% 255L + 1L)
writeBin(x, file.path(altere, "loi_vraie.txt"))
verifier_egal("fichier altéré : empreinte_discordante", motif_de(lire_jeu(altere)), "empreinte_discordante")
intrus <- copie(dossier)
writeLines("x", file.path(intrus, "notes.txt"))
verifier_egal("fichier inconnu dans le jeu : fichier_invalide", motif_de(lire_jeu(intrus)), "fichier_invalide")
non_liste <- copie(dossier)
writeLines("x", file.path(non_liste, "verite", "autre.csv"))
verifier_egal("fichier de verite non listé dans empreintes.md5 : fichier_invalide", motif_de(lire_jeu(non_liste)),
              "fichier_invalide")
verifier_egal("dossier introuvable : fichier_invalide", motif_de(lire_jeu(tempfile())), "fichier_invalide")
# audit m1 : table de base/ retirée, empreintes recalculées : refus (manifeste$volumetrie)
reecrire_md5 <- function(dossier) {
  f <- sort(c(intersect(list.files(dossier), c("declarations.txt", "loi_vraie.txt", "manifeste.txt")),
              file.path("base", list.files(file.path(dossier, "base"))),
              file.path("verite", list.files(file.path(dossier, "verite")))), method = "radix")
  writeLines(paste0(unname(as.character(tools::md5sum(file.path(dossier, f)))), "  ", f), file.path(dossier, "empreintes.md5"))
}
sans_table <- copie(dossier)
unlink(file.path(sans_table, "base", "rentes.csv"))
reecrire_md5(sans_table)
verifier_egal("table de base/ retirée (empreintes recalculées) : fichier_invalide (audit m1)",
              motif_de(lire_jeu(sans_table)), "fichier_invalide")
ligne_en_moins <- copie(dossier)
x <- readLines(file.path(ligne_en_moins, "base", "cotisations.csv"))
writeLines(x[-length(x)], file.path(ligne_en_moins, "base", "cotisations.csv"))
reecrire_md5(ligne_en_moins)
verifier_egal("ligne retirée d'une table de base/ (empreintes recalculées) : fichier_invalide (audit m1)",
              motif_de(lire_jeu(ligne_en_moins)), "fichier_invalide")
# réserve m3 : volumétrie non entière dans le manifeste (empreintes recalculées) : refus propre,
# sans avertissement (options(warn = 2) des batteries)
vol_reel <- copie(dossier)
mf <- readLines(file.path(vol_reel, "manifeste.txt"), encoding = "UTF-8")
i_vol <- grep("^volumetrie/rentes\t", mf)
mf[i_vol] <- sub("\tinteger\t", "\tdouble\t", mf[i_vol])
writeBin(charToRaw(paste0(paste(mf, collapse = "\n"), "\n")), file.path(vol_reel, "manifeste.txt"))
reecrire_md5(vol_reel)
verifier_egal("volumétrie de type double dans le manifeste : fichier_invalide, sans avertissement (audit m3)",
              motif_de(lire_jeu(vol_reel)), "fichier_invalide")
verifier("témoin : empreintes recalculées sur un jeu intact, relu identique",
         { intact <- copie(dossier); reecrire_md5(intact); identical(lire_jeu(intact), j2) })
# revue finale, m3 : fichier caché dans verite/, listé dans empreintes.md5 : refusé, comme dans base/
reecrire_md5_tous <- function(dossier) {
  f <- sort(c(intersect(list.files(dossier), c("declarations.txt", "loi_vraie.txt", "manifeste.txt")),
              file.path("base", list.files(file.path(dossier, "base"), all.files = TRUE, no.. = TRUE)),
              file.path("verite", list.files(file.path(dossier, "verite"), all.files = TRUE, no.. = TRUE))),
            method = "radix")
  writeLines(paste0(unname(as.character(tools::md5sum(file.path(dossier, f)))), "  ", f), file.path(dossier, "empreintes.md5"))
}
for (cache in c(".cache.csv", ".cache")) {
  cache_verite <- copie(dossier)
  writeLines("x", file.path(cache_verite, "verite", cache))
  reecrire_md5_tous(cache_verite)
  verifier_egal(paste0("fichier caché verite/", cache, " (empreintes recalculées) : fichier_invalide (revue finale, m3)"),
                motif_de(lire_jeu(cache_verite)), "fichier_invalide")
}
cache_base <- copie(dossier)
writeLines("x", file.path(cache_base, "base", ".cache"))
reecrire_md5_tous(cache_base)
verifier_egal("témoin : fichier caché base/.cache (empreintes recalculées) : fichier_invalide",
              motif_de(lire_jeu(cache_base)), "fichier_invalide")
# revue finale, m4 : refus d'ecrire_base() (chaîne vide) avant la création du dossier
chaine_vide <- j1
chaine_vide$base$contrats$gestionnaire[1L] <- ""
d4 <- tempfile("jeu-")
verifier("chaîne vide dans la base : refusée, aucun dossier créé (revue finale, m4)",
         motif_de(ecrire_jeu(chaine_vide, d4)) == "liste_invalide" && !file.exists(d4))
# revue finale, m5 : jeux que lire_jeu() ne relirait pas identiques, refusés avant écriture
vol_faux <- j1
vol_faux$manifeste$volumetrie$contrats <- 99L
ordre_faux <- j1
ordre_faux$base <- rev(ordre_faux$base)
dec_null <- unclass(j1)
dec_null["declarations"] <- list(NULL)
class(dec_null) <- "jeu_simule"
for (k in list(list("volumétrie incohérente", vol_faux), list("tables hors de l'ordre du dictionnaire", ordre_faux),
               list("declarations NULL explicite", dec_null))) {
  d5 <- tempfile("jeu-")
  verifier(paste0("ecrire_jeu() : ", k[[1L]], " : jeu_invalide, aucun dossier créé (revue finale, m5)"),
           motif_de(ecrire_jeu(k[[2L]], d5)) == "jeu_invalide" && !file.exists(d5))
}
# audit des corrections finales, n2 : table (base ou verite) à noms de lignes non automatiques ou
# à attribut que lire_jeu() ne relit pas : jeu_invalide avant toute écriture, message qui nomme
# la table (et la colonne) ; le dossier de destination, existant et vide, le reste
rn_base <- j2
rownames(rn_base$base$contrats) <- paste0("r", seq_len(nrow(rn_base$base$contrats)))
rn_verite <- j2
rn_verite$verite$etats_vrais <- rn_verite$verite$etats_vrais[rev(seq_len(nrow(rn_verite$verite$etats_vrais))), ]
at_base <- j2
attr(at_base$base$contrats$id_contrat, "note") <- "a"
at_verite <- j2
attr(at_verite$verite$etats_vrais$etat, "note") <- "a"
at_table <- j2
attr(at_table$base$contrats, "note") <- "a"
for (k in list(list("noms de lignes de la base", rn_base, "base/contrats"),
               list("noms de lignes de la vérité", rn_verite, "verite/etats_vrais"),
               list("attribut de colonne de la base", at_base, "base/contrats, colonne id_contrat"),
               list("attribut de colonne de la vérité", at_verite, "verite/etats_vrais, colonne etat"),
               list("attribut de table de la base", at_table, "base/contrats"))) {
  d6 <- tempfile("jeu-")
  dir.create(d6)
  e <- tryCatch({ ecrire_jeu(k[[2L]], d6); NULL }, refus_provie = function(e) e)
  verifier(paste0("ecrire_jeu() : ", k[[1L]], " : jeu_invalide nommant la table, aucun fichier écrit (audit n2)"),
           !is.null(e) && identical(e$motif, "jeu_invalide") && grepl(paste0("table ", k[[3L]]), conditionMessage(e), fixed = TRUE) &&
             length(list.files(d6, all.files = TRUE, no.. = TRUE)) == 0L)
}
sans_nom <- j2
attr(sans_nom$base$contrats, "row.names") <- seq_len(nrow(sans_nom$base$contrats))
d7 <- tempfile("jeu-")
verifier("témoin : noms de lignes 1..n posés explicitement (identiques à la relecture) : écrit, relu identique",
         { ecrire_jeu(sans_nom, d7); identical(lire_jeu(d7), j2) })
# audit des corrections finales, m1 : attribut du jeu, de la liste base ou de la liste verite, ou
# classe étendue : jeu_invalide avant toute écriture, message qui nomme l'élément, dossier
# existant resté vide
at_liste_base <- j2
attr(at_liste_base$base, "note") <- "x"
at_liste_verite <- j2
attr(at_liste_verite$verite, "note") <- "x"
at_jeu <- j2
attr(at_jeu, "note") <- "x"
classe_etendue <- j2
class(classe_etendue) <- c("autre", "jeu_simule")
for (k in list(list("attribut de la liste base", at_liste_base, "liste base"),
               list("attribut de la liste verite", at_liste_verite, "liste verite"),
               list("attribut du jeu", at_jeu, "attribut du jeu"),
               list("classe du jeu étendue", classe_etendue, "classe jeu_simule seule"))) {
  d8 <- tempfile("jeu-")
  dir.create(d8)
  e <- tryCatch({ ecrire_jeu(k[[2L]], d8); NULL }, refus_provie = function(e) e)
  verifier(paste0("ecrire_jeu() : ", k[[1L]], " : jeu_invalide nommant l'élément, aucun fichier écrit (audit m1)"),
           !is.null(e) && identical(e$motif, "jeu_invalide") && grepl(k[[3L]], conditionMessage(e), fixed = TRUE) &&
             length(list.files(d8, all.files = TRUE, no.. = TRUE)) == 0L)
}
# attribut de loi_vraie, de manifeste ou de declarations : déjà refusé par ecrire_liste(), avant écriture
for (champ in c("loi_vraie", "manifeste", "declarations")) {
  porte <- j2
  attr(porte[[champ]], "note") <- "x"
  d9 <- tempfile("jeu-")
  verifier(paste0("ecrire_jeu() : attribut de ", champ, " : liste_invalide (ecrire_liste()), aucun dossier créé (audit m1)"),
           motif_de(ecrire_jeu(porte, d9)) == "liste_invalide" && !file.exists(d9))
}

section("simulation : loi vraie version 2 et jeu v1-modeste-06 (#69 ; spécification de B2, § 7.9.2 et § 7.9.7, J.1 à J.5)")
lv3 <- LOI_VRAIE_V1_03
G3 <- GRAINES_V1_03
sim3 <- function(loi = lv3, graines = G3, date = A) simuler_base(loi, graines, date, nom = "v1-modeste-06", description = "essai")
avec <- function(l, chemin, valeur) { l[[strsplit(chemin, "/", fixed = TRUE)[[1L]]]] <- valeur; l }
# J.1 : version du simulateur inchangée, version 1 lue (identité des jeux 01 et 02 :
# tests/test_reproductibilite.R)
verifier("J.1 : VERSION_SIMULATEUR vaut 2 (dictionnaire 1.6, colonne maintien_deces, M678 ; inchangée en version 3 de la loi, M1013), VERSION_LOI_VRAIE vaut 3 (spécification de B4, § A.11) ; une loi de version 1 est lue",
         identical(ns$VERSION_SIMULATEUR, 2L) && identical(ns$VERSION_LOI_VRAIE, 3L) && inherits(j1, "jeu_simule") &&
           identical(j1$loi_vraie$version, 1L))
# J.2 : contrôles de la version 2, un témoin par refus
chemins_v2 <- vapply(ns$.SCHEMA_LOI_VRAIE_V2, `[`, "", 1L)
absente <- vapply(chemins_v2, function(ch) {
  l <- lv3
  parties <- strsplit(ch, "/", fixed = TRUE)[[1L]]
  l[[parties]] <- NULL
  motif_de(sim3(loi = l)) == "jeu_invalide"
}, NA)
verifier(paste0("J.2 : chaque clé nouvelle est exigée (", length(chemins_v2), " clés, aucune valeur par défaut) : jeu_invalide"),
         all(absente))
cas_j2 <- list(
  list("version 3", function() sim3(loi = avec(lv3, "version", 3L))),
  list("individuels/part_femmes > 1", function() sim3(loi = avec(lv3, "individuels/part_femmes", 1.5))),
  list("individuels/part_conjoint > 1", function() sim3(loi = avec(lv3, "individuels/part_conjoint", 1.01))),
  list("individuels/part_prime_unique > 1", function() sim3(loi = avec(lv3, "individuels/part_prime_unique", 2))),
  list("individuels/part_trimestrielle > 1", function() sim3(loi = avec(lv3, "individuels/part_trimestrielle", 1.2))),
  list("suites_deces/part_non_reclames > 1", function() sim3(loi = avec(lv3, "suites_deces/part_non_reclames", 1.1))),
  list("suites_deces/part_fixation_differee négative", function() sim3(loi = avec(lv3, "suites_deces/part_fixation_differee", -0.1))),
  list("individuels/taux_resiliation négatif", function() sim3(loi = avec(lv3, "individuels/taux_resiliation", -0.04))),
  list("individuels/nombre_contrats non entier", function() sim3(loi = avec(lv3, "individuels/nombre_contrats", 200))),
  list("durées de prime unique min > max", function() sim3(loi = avec(lv3, "individuels/duree_prime_unique_min", 11L))),
  list("durées périodiques min > max", function() sim3(loi = avec(lv3, "individuels/duree_periodique_max", 9L))),
  list("durée minimale nulle", function() sim3(loi = avec(lv3, "individuels/duree_prime_unique_min", 0L))),
  list("âges de souscription min > max", function() sim3(loi = avec(lv3, "individuels/age_souscription_min", 61))),
  list("âge de souscription maximal non inférieur à l'âge de fin de garantie",
       function() sim3(loi = avec(lv3, "individuels/age_fin_garantie", 60))),
  list("âge de souscription maximal à moins de 28 jours de l'âge de fin de garantie (décalage de naissance tiré)",
       function() sim3(loi = avec(lv3, "individuels/age_souscription_max", 70 - 27 / 365.25))),
  list("capitaux contenant NA", function() sim3(loi = avec(lv3, "individuels/capitaux", c(50000, NA, 300000)))),
  list("paliers du taux du tarif non croissants",
       function() sim3(loi = avec(lv3, "individuels/taux_tarif/annee", c(2016L, 2023L, 2020L)))),
  list("paliers du taux du tarif de longueurs différentes",
       function() sim3(loi = avec(lv3, "individuels/taux_tarif/taux", c(0.015, 0.005)))),
  list("premier palier postérieur à l'année du début de l'historique",
       function() sim3(loi = avec(lv3, "individuels/taux_tarif/annee", c(2017L, 2020L, 2023L)))),
  list("periode_cotisation hors liste fermée", function() sim3(loi = avec(lv3, "garanties/periode_cotisation", "mensuelle"))),
  list("dernière souscription postérieure à l'extraction",
       function() sim3(loi = avec(lv3, "individuels/derniere_souscription", as.Date("2026-01-01")))),
  list("dernière souscription antérieure au début de l'historique",
       function() sim3(loi = avec(lv3, "individuels/derniere_souscription", as.Date("2015-12-01")))),
  list("clé nouvelle (garanties/periode_cotisation) dans une loi de version 1",
       function() sim(loi = avec(lv, "garanties/periode_cotisation", "civile"))),
  list("section nouvelle (suites_deces) dans une loi de version 1", function() sim(loi = c(lv, list(suites_deces = lv3$suites_deces)))),
  list("graines de la version 1 pour une loi de version 2", function() sim3(graines = GRAINES_V1)),
  list("graines de la version 2 pour une loi de version 1", function() sim(graines = G3)))
for (k in cas_j2) verifier_egal(paste0("J.2 : ", k[[1L]], " : jeu_invalide"), motif_de(k[[2L]]()), "jeu_invalide")
verifier("J.2 : témoin : periode_cotisation civile, aucun contrat individuel, parts des suites nulles : admis",
         inherits(sim3(loi = { l <- avec(lv3, "garanties/periode_cotisation", "civile")
                               l <- avec(l, "individuels/nombre_contrats", 0L)
                               avec(l, "suites_deces/part_non_reclames", 0) }), "jeu_simule"))

j3 <- simuler_jeu_v1("v1-modeste-06")
b3 <- j3$base
# J.3 : indépendance des flux. Lignes collectives (préfixes CT, GS, AS) comparées hors des
# identifiants en numérotation commune (sinistres, événements, prestations, cotisations) ; un
# sinistre y est désigné par (assuré, survenance, nature).
collectif <- function(b) {
  cle_sin <- function(id) {
    s <- b$sinistres[match(id, b$sinistres$id_sinistre), ]
    paste(s$id_assure, s$date_survenance, s$nature_sinistre)
  }
  tri <- function(df) { df <- df[do.call(order, c(unname(lapply(df, as.character)), method = "radix")), , drop = FALSE]
                        rownames(df) <- NULL; df }
  s <- b$sinistres[startsWith(b$sinistres$id_assure, "AS"), ]
  ds <- b$dossiers[b$dossiers$id_sinistre %in% s$id_sinistre, ]
  ev <- b$evenements[b$evenements$id_sinistre %in% s$id_sinistre, setdiff(names(b$evenements), "id_evenement")]
  ev$id_sinistre <- cle_sin(ev$id_sinistre)
  pr <- b$prestations[b$prestations$id_dossier %in% ds$id_dossier, setdiff(names(b$prestations), "id_prestation")]
  ds$id_sinistre <- cle_sin(ds$id_sinistre)
  s$cle <- cle_sin(s$id_sinistre)
  fa <- b$famille[startsWith(b$famille$id_assure, "AS"), ]
  fa$id_sinistre <- cle_sin(fa$id_sinistre)
  list(contrats = b$contrats[startsWith(b$contrats$id_contrat, "CT"), ],
       garanties = b$garanties_souscrites[startsWith(b$garanties_souscrites$id_garantie_souscrite, "GS"), ],
       parametres = b$parametres[startsWith(b$parametres$id_garantie_souscrite, "GS"), ],
       assures = b$assures[startsWith(b$assures$id_assure, "AS"), ], affiliations = b$affiliations,
       famille = tri(fa),
       sinistres = tri(s[, setdiff(names(s), "id_sinistre")]), dossiers = tri(ds), evenements = tri(ev), prestations = tri(pr),
       beneficiaires = b$beneficiaires[b$beneficiaires$id_dossier %in% ds$id_dossier, ],
       cotisations = tri(b$cotisations[startsWith(b$cotisations$id_garantie_souscrite, "GS"),
                                       setdiff(names(b$cotisations), "id_cotisation")]))
}
g_ind <- G3
g_ind$individuels <- 1L
autre_ind <- sim3(graines = g_ind)
etats_sans_id <- function(j) {
  e <- j$verite$etats_vrais[, -1L]
  e <- e[do.call(order, c(unname(lapply(e, as.character)), method = "radix")), ]
  rownames(e) <- NULL
  e
}
verifier("J.3 : une autre graine individuels ne change aucune ligne collective (hors identifiants en numérotation commune), ni etats_vrais",
         identical(collectif(autre_ind$base), collectif(b3)) && identical(etats_sans_id(autre_ind), etats_sans_id(j3)) &&
           !identical(autre_ind$base$contrats, b3$contrats))
g_sd <- G3
g_sd$suites_deces <- 1L
autre_sd <- sim3(graines = g_sd)
hors_suites <- function(b) {
  dd <- b$dossiers$id_dossier[b$dossiers$id_sinistre %in% b$sinistres$id_sinistre[b$sinistres$nature_sinistre == "deces"]]
  ev <- b$evenements[!(b$evenements$id_dossier %in% dd & b$evenements$type_evenement %in% c("fixation_capital", "cloture_dossier")),
                     setdiff(names(b$evenements), "id_evenement")]
  pr <- b$prestations[b$prestations$type_prestation != "capital", setdiff(names(b$prestations), "id_prestation")]
  rownames(ev) <- NULL
  rownames(pr) <- NULL
  c(b[c("extraction", "adherents", "contrats", "garanties_souscrites", "parametres", "assures", "affiliations", "famille",
        "sinistres", "dossiers", "rentes", "cotisations")],
    list(evenements = ev, prestations = pr, beneficiaires = b$beneficiaires[, c("id_beneficiaire", "id_dossier")]))
}
verifier(paste0("J.3 : une autre graine suites_deces ne change que les qualités de bénéficiaires, les fixations, les ",
                "prestations capital et les clôtures des décès (et la vérité de leurs flux)"),
         identical(hors_suites(autre_sd$base), hors_suites(b3)) &&
           identical(autre_sd$verite[c("etats_vrais", "familles_vraies", "sinistres_non_declares")],
                     j3$verite[c("etats_vrais", "familles_vraies", "sinistres_non_declares")]) &&
           !identical(autre_sd$base$beneficiaires, b3$beneficiaires))
# J.4 : additivité, loi de v1-modeste-04 en version 2 aux valeurs neutres
neutre <- loi_vraie_v1("v1-modeste-04")
neutre$version <- 2L
neutre$garanties$periode_cotisation <- "civile"
neutre$garanties$deces$majoration_conjoint <- 0
neutre$individuels <- lv3$individuels
neutre$individuels$nombre_contrats <- 0L
neutre$individuels$derniere_souscription <- neutre$portefeuille$debut_historique
neutre$individuels$taux_tarif$annee <- c(2018L, 2020L, 2023L)
neutre$suites_deces <- list(part_non_reclames = 0, part_fixation_differee = 0, delai_fixation_differee = 1095)
g_neutre <- c(GRAINES_V1[c("population", "famille", "sinistres", "information")], list(individuels = 1L, suites_deces = 2L),
              GRAINES_V1["defauts"])
jn <- simuler_base(neutre, g_neutre, A, nom = "v1-modeste-04", description = j1$manifeste$description)
verifier("J.4 : loi de v1-modeste-04 en version 2 aux valeurs neutres : base et vérité identical à celles de v1-modeste-04",
         identical(jn$base, j1$base) && identical(jn$verite, j1$verite))
# J.5 : deux appels identiques ; aller-retour exact
verifier_egal("J.5 : deux tirages de v1-modeste-06 : identiques", simuler_jeu_v1("v1-modeste-06"), j3)
verifier_egal("maintien_deces (P6, M678) : v1-modeste-06, FALSE sur les six garanties deces collectives, manquante sur les 212 autres lignes (dont 200 décès individuels)",
              list(identical(j3$base$garanties_souscrites$maintien_deces, maintien_attendu(j3$base)),
                   table(j3$base$garanties_souscrites$maintien_deces, useNA = "always")[["FALSE"]],
                   sum(is.na(j3$base$garanties_souscrites$maintien_deces))),
              list(TRUE, 6L, 212L))
d3b <- tempfile("jeu-")
verifier_egal("J.5 : lire_jeu(ecrire_jeu(v1-modeste-06)) identique", lire_jeu(ecrire_jeu(j3, d3b)), j3)
# B1 (audit) : description du jeu, de sa loi vraie et statut sans octet écrit en clair (`<c3>`),
# signe d'un paste() de chaînes d'encodages mêlés sous une locale C
octets_clairs <- function(x) grepl("<[0-9a-f]{2}>", x)
verifier("descriptions des jeux, de leurs lois vraies et statuts : aucun motif <xx> (octet écrit en clair)",
         !any(vapply(setdiff(names(JEUX_V1), "v1-modeste-08"), function(n) {   # -08 : section du jeu à rentes
           j <- if (n == "v1-modeste-06") j3 else if (n == "v1-modeste-04") j1 else j2
           any(octets_clairs(c(j$manifeste$description, j$loi_vraie$description, j$loi_vraie$statut)))
         }, NA)))
verifier("v1-modeste-06 : contrats individuels à prime unique, annuelle et trimestrielle ; majoration du conjoint ; capitaux non réclamés",
         setequal(b3$garanties_souscrites$periodicite_cotisation[startsWith(b3$garanties_souscrites$id_garantie_souscrite, "GI")],
                  c("unique", "annuelle", "trimestrielle")) &&
           any(b3$parametres$parametre == "majoration_conjoint") && any(b3$beneficiaires$qualite == "non_identifie"))

section("jeu v1-modeste-06 : critères de visa V.1 à V.7 (spécification de B2, § 7.9.7 ; M188)")
source(file.path(racine, "tests", "b2_bases.R"), local = TRUE)
tb3 <- b2_tables_v1_03()
verifier_egal("tables fictives des plans des jeux : empreintes du § 3.6 (m15)",
              c(tb3$mortalite_tarif$origine$empreinte, tb3$serie_tme$origine$empreinte),
              c("4eb68f9af5835cad25255f14232f5df0", "a5b4c1cf5cf86afc6ac166504fe808d7"))
cat_g3 <- catalogue_garanties()
P1 <- "sinistres_declares_non_regles"
P2 <- "capitaux_non_reclames"
P3 <- "provision_mathematique_temporaire_deces"
calcul3 <- list()
for (arrete in list(A0, A)) {
  et_a <- format(arrete)
  bil <- controler_base(b3, arrete, avec_d12(avec_d07b(j3$declarations$declarations)), j3$declarations$conventions)
  verifier(paste0("V.1 à ", et_a, " : declarations_requises, refus_tables et visibilités non déterminées vides ; registre vide"),
           nrow(bil$declarations_requises) == 0L && nrow(bil$refus_tables) == 0L &&
             nrow(bil$vue$visibilite_non_determinee) == 0L && nrow(j3$verite$defauts) == 0L)
  plan <- valider_plan(plan_reference_jeu(j3, arrete, tb3))
  vue <- ns$vue_a_date(b3, arrete, plan$donnees, plan$conventions)
  r1 <- ns$calculer_engagement(vue, plan, tb3, cat_g3, "deces", P1)
  r2 <- ns$calculer_engagement(vue, plan, tb3, cat_g3, "deces", P2)
  r3 <- ns$calculer_risque_en_cours(vue, plan, tb3, cat_g3, "deces", P3)
  cel <- rbind(r1$cellules, r2$cellules, r3$cellules)
  verifier(paste0("V.2 à ", et_a, " : P1, P2 et P3 calculés, de montant > 0"),
           identical(cel$statut_calcul, rep("calcule", 3L)) && all(cel$montant > 0))
  et <- ns$etats_a_date(vue, "deces", "engagement")
  e1 <- et[match(r1$dossiers$id_dossier, et$id_dossier), ]
  gs1 <- b3$dossiers$id_garantie_souscrite[match(e1$id_dossier, b3$dossiers$id_dossier)]
  ind <- ns$provisions_individuelles(vue, plan, tb3, FALSE)$contrats
  nat <- b3$garanties_souscrites$periodicite_cotisation[match(ind$id_garantie_souscrite, b3$garanties_souscrites$id_garantie_souscrite)]
  co <- b3$cotisations[b3$cotisations$nature_mouvement == "emission" & b3$cotisations$date_mouvement <= arrete &
                         b3$cotisations$fin_periode > arrete &
                         b3$cotisations$id_garantie_souscrite %in%
                           b3$garanties_souscrites$id_garantie_souscrite[b3$garanties_souscrites$code_garantie == "deces" &
                                                                           startsWith(b3$garanties_souscrites$id_contrat, "CT")], ]
  non_civile <- format(co$debut_periode, "%m-%d") != "01-01" | format(co$fin_periode, "%m-%d") != "12-31"
  # V.3 sans la clause P1 capital_du (erratum v1.0.11) ; indicateur non bloquant à la place :
  # dossiers de P1 capital_du payés (prestation capital réglée au plus l'arrêté) et non payés
  du <- e1$id_dossier[e1$etat_dossier == "capital_du"]
  paye_du <- du %in% b3$prestations$id_dossier[b3$prestations$type_prestation == "capital" &
                                                 b3$prestations$date_reglement <= arrete]
  cat(sprintf("    [INDICATEUR] v1-modeste-06 à %s : dossiers de P1 capital_du payés / non payés : %d / %d\n", et_a,
              sum(paye_du), sum(!paye_du)))
  verifier(paste0("V.3 à ", et_a, " : >= 1 dossier de P2 ; >= 1 dossier de P1 ouvert ",
                  "d'un contrat collectif ; P3 individuel : chaque nature valorisée ; P3 collectif > 0, d'une période non civile"),
           nrow(r2$dossiers) >= 1L && any(e1$etat_dossier == "ouvert" & startsWith(gs1, "GS")) &&
             all(c("unique", "annuelle", "trimestrielle") %in% nat) &&
             sum(ns$provisions_collectives(vue, plan)$montant) > 0 && any(non_civile))
  # V.4 : affiliation visible à l'arrêté (saisie, et fin si sa saisie l'est) couvrant la survenance
  ouv <- et[et$etat_dossier == "ouvert", ]
  ct_o <- b3$garanties_souscrites$id_contrat[match(b3$dossiers$id_garantie_souscrite[match(ouv$id_dossier, b3$dossiers$id_dossier)],
                                                   b3$garanties_souscrites$id_garantie_souscrite)]
  col <- startsWith(ct_o, "CT")
  af <- b3$affiliations[b3$affiliations$date_saisie <= arrete, ]
  af_fin <- ifelse(!is.na(af$date_saisie_fin) & af$date_saisie_fin <= arrete, as.numeric(af$date_fin), Inf)
  as_o <- b3$sinistres$id_assure[match(ouv$id_sinistre, b3$sinistres$id_sinistre)]
  couvre <- mapply(function(a, ct, s) sum(af$id_assure == a & af$id_contrat == ct & af$date_debut <= s & af_fin >= as.numeric(s)),
                   as_o[col], ct_o[col], ouv$date_entree_etat[col])
  verifier(paste0("V.4 à ", et_a, " : chaque dossier collectif ouvert a une affiliation qui couvre sa survenance"),
           any(col) && all(couvre == 1L))
  # V.5 : capital_du sans paiement à l'arrêté : montant fixé = vérité (règlement futur ou dépôt,
  # ou règlement de la base entre l'arrêté et l'extraction)
  cd <- et[et$etat_dossier == "capital_du", ]
  cap <- b3$prestations[b3$prestations$type_prestation == "capital", ]
  cd <- cd[!(cd$id_dossier %in% cap$id_dossier[cap$date_reglement <= arrete]), ]
  vrai <- j3$verite$flux_futurs$montant[match(cd$id_dossier, j3$verite$flux_futurs$id_dossier)]
  vrai[is.na(vrai)] <- cap$montant[match(cd$id_dossier[is.na(vrai)], cap$id_dossier)]
  verifier(paste0("V.5 à ", et_a, " : dossiers capital_du sans paiement : montant fixé = montant de vérité"),
           nrow(cd) >= 1L && identical(cd$montant_en_vigueur, vrai))
  # V.6 : contrat individuel en cours à l'arrêté hors décès, exclu de P3 par un décès connu ;
  # contrat individuel de fin connue
  ci <- b3$contrats[b3$contrats$nature_contrat == "individuel", ]
  fin_age <- ns$date_atteinte_age(b3$assures$date_naissance[match(ci$id_assure, b3$assures$id_assure)], 70L, "revolu")
  morts <- b3$sinistres$id_assure[b3$sinistres$date_saisie <= arrete & b3$sinistres$date_survenance <= arrete]
  exclus <- ci$id_contrat[ci$id_assure %in% morts & pmin(as.numeric(ci$date_terme), as.numeric(fin_age)) > arrete]
  verifier(paste0("V.6 à ", et_a, " : >= 1 contrat individuel exclu de P3 par un décès ; >= 1 contrat de fin connue"),
           length(exclus) >= 1L && !any(exclus %in% ind$id_contrat) &&
             any(!is.na(ci$date_fin) & ci$date_saisie_fin <= arrete & ci$date_fin <= arrete))
  calcul3[[et_a]] <- list(r2 = r2, et = et)
}
# V.7 : P2 au 2025-12-31 recalculé par une voie indépendante : capital fixé (dernier
# fixation_capital) ou, pour un dossier ouvert, capital reconstitué (forfaitaire ; sinon taux du
# capital x salaire de l'affiliation + majoration du conjoint si la famille rattachée au sinistre
# en porte un, sinistre instruit) x F(survenance, A) (prorata simple par année civile, jours
# exacts, taux_par_annee du plan) x 1,01 (chargement)
taux3 <- c(`2016` = 0.02, `2017` = 0.02, `2018` = 0.02, `2019` = 0.02, `2020` = 0.02, `2021` = 0.01, `2022` = 0.01,
           `2023` = 0.0167, `2024` = 0.03, `2025` = 0.03)
facteur3 <- function(s, a) {
  f <- 1
  for (y in as.integer(format(s, "%Y")):as.integer(format(a, "%Y"))) {
    fin_an <- as.numeric(as.Date(sprintf("%d-12-31", y)))
    jours_an <- fin_an - as.numeric(as.Date(sprintf("%d-12-31", y - 1L)))
    part <- min(as.numeric(a), fin_an) - max(as.numeric(s), fin_an - jours_an)
    if (part > 0) f <- f * (1 + taux3[[as.character(y)]] * part / jours_an)
  }
  f
}
d2 <- calcul3[[format(A)]]$r2$dossiers
param3 <- function(gs, nom) { k <- b3$parametres$id_garantie_souscrite == gs & b3$parametres$parametre == nom
                               if (any(k)) b3$parametres$valeur[k] else 0 }
capital3 <- vapply(d2$id_dossier, function(d) {
  fx <- b3$evenements[b3$evenements$id_dossier %in% d & b3$evenements$type_evenement == "fixation_capital", ]
  if (nrow(fx)) return(fx$montant[order(fx$date_effet, decreasing = TRUE)[1L]])
  gs <- b3$dossiers$id_garantie_souscrite[b3$dossiers$id_dossier == d]
  if (param3(gs, "capital_forfaitaire") > 0) return(param3(gs, "capital_forfaitaire"))
  s <- b3$sinistres[b3$sinistres$id_sinistre == b3$dossiers$id_sinistre[b3$dossiers$id_dossier == d], ]
  ct <- b3$garanties_souscrites$id_contrat[b3$garanties_souscrites$id_garantie_souscrite == gs]
  af <- b3$affiliations[b3$affiliations$id_assure == s$id_assure & b3$affiliations$id_contrat == ct, ]
  conjoint <- if (!is.na(s$date_instruction)) any(b3$famille$id_sinistre %in% s$id_sinistre & b3$famille$lien == "conjoint") else 0.55
  af$salaire_reference * (param3(gs, "taux_capital") + param3(gs, "majoration_conjoint") * conjoint)
}, 0)
attendu3 <- capital3 * mapply(facteur3, d2$date_entree_etat, A) * 1.01
verifier("V.7 : chaque dossier de P2 au 2025-12-31 = capital x F(survenance, A) x 1,01, recalculé par une voie indépendante (1e-10 relatif)",
         nrow(d2) >= 1L && isTRUE(all.equal(unname(d2$montant), unname(attendu3), tolerance = 1e-10)) &&
           max(abs(d2$montant / attendu3 - 1)) < 1e-10)

section("simulation : loi vraie version 3 et jeu v1-modeste-08 (#280 ; spécification de B4, § A.11 à § A.17, critères 2 à 8 du § A.20)")
lv8 <- LOI_VRAIE_V1_08
G8 <- GRAINES_V1_08
sim8 <- function(loi = lv8, graines = G8) simuler_base(loi, graines, A, nom = "v1-modeste-08", description = "essai")
# Valeurs de contrôle de la mortalité vraie (§ A.12, calcul direct, %.15g)
q8 <- function(sexe, g, h, x) ns$.qx_vrai_rentes(lv8, sexe, g, h)[x + 1L]
verifier_egal("mortalité vraie des rentes : valeurs de contrôle du § A.12 (%.15g)",
              sprintf("%.15g", c(q8("F", 1950L, FALSE, 70L), q8("M", 1960L, FALSE, 70L), q8("F", 2015L, FALSE, 0L),
                                 q8("M", 1940L, FALSE, 109L), q8("F", 1980L, FALSE, 110L), q8("M", 2030L, TRUE, 110L),
                                 q8("F", 2000L, TRUE, 25L))),
              c("0.00806477337295963", "0.0143504629067953", "0.000109260037051148", "0.52853281002518", "1", "1",
                "0.000559569250024619"))
# Critère 4 : clés de la version 3 refusées en versions 1 et 2, exigées en version 3
chemins_v3 <- vapply(ns$.schema_loi_vraie(lv8), `[`, "", 1L)
chemins_v3 <- chemins_v3[!(chemins_v3 %in% vapply(c(ns$.SCHEMA_LOI_VRAIE, ns$.SCHEMA_LOI_VRAIE_V2), `[`, "", 1L))]
absente8 <- vapply(chemins_v3, function(ch) {
  l <- lv8
  l[[strsplit(ch, "/", fixed = TRUE)[[1L]]]] <- NULL
  motif_de(sim8(loi = l)) == "jeu_invalide"
}, NA)
verifier(paste0("critère 4 : chaque clé de la version 3 est exigée en version 3 (", length(chemins_v3),
                " clés, dépendantes comprises : age_terme, age_limite_etudes) : jeu_invalide"),
         length(chemins_v3) == 94L && all(c("garanties/rente_conjoint/cs2/age_terme", "garanties/rente_education/cs1/age_limite_etudes")
                                          %in% chemins_v3) && all(absente8))
cas_v3 <- list(
  list("section rentes dans une loi de version 2", function() sim3(loi = c(lv3, list(rentes = lv8$rentes)))),
  list("section stock dans une loi de version 1", function() sim(loi = c(lv, list(stock = lv8$stock)))),
  list("garanties/rente_conjoint dans une loi de version 2",
       function() sim3(loi = avec(lv3, "garanties/rente_conjoint", lv8$garanties$rente_conjoint))),
  list("intensité d'un défaut de la version 3 dans une loi de version 2",
       function() sim3(loi = avec(lv3, "defauts/manquant_taux_tarif", 0))),
  list("loi de version 3 sans les intensités des rangs 13 à 17",
       function() sim8(loi = avec(lv8, "defauts", lv3$defauts))),
  list("graines de la version 2 pour une loi de version 3", function() sim8(graines = G3)),
  list("graines de la version 3 pour une loi de version 2", function() sim3(graines = G8)),
  list("age_terme sur une rente viagère (clé dépendante refusée)",
       function() sim8(loi = avec(lv8, "garanties/rente_conjoint/cs1/age_terme", 65))),
  list("age_limite_etudes sans poursuite d'études", function() sim8(loi = avec(lv8, "garanties/rente_education/cs2/age_limite_etudes", 26))),
  list("critère 5 : rentes/remariage/taux_annuel non nul (M1024)", function() sim8(loi = avec(lv8, "rentes/remariage/taux_annuel", 0.01))),
  list("mortalité de référence dont la dernière valeur n'est pas 1",
       function() sim8(loi = avec(lv8, "rentes/mortalite/qx_ref_femmes", c(lv8$rentes$mortalite$qx_ref_femmes[-111L], 0.9)))),
  list("répartition dans l'année hors liste fermée", function() sim8(loi = avec(lv8, "rentes/mortalite/repartition_annee", "constante"))),
  list("nombre d'enfants : probabilités de somme différente de 1",
       function() sim8(loi = avec(lv8, "rentes/enfants/nombre_probabilites", c(0.4, 0.25, 0.25, 0.2)))),
  list("parts scolarisé et apprenti de somme supérieure à 1", function() sim8(loi = avec(lv8, "rentes/etudes/part_apprenti_16_25", 0.5))),
  list("revalorisation : années non consécutives",
       function() sim8(loi = avec(lv8, "rentes/revalorisation/annee", c(1996:2020, 2022:2026)))),
  list("revalorisation : années n'allant pas jusqu'à l'extraction",
       function() sim8(loi = { l <- avec(lv8, "rentes/revalorisation/annee", 1996:2024)
                               avec(l, "rentes/revalorisation/taux", lv8$rentes$revalorisation$taux[-30L]) })),
  list("stock : survenance au début de l'historique", function() sim8(loi = avec(lv8, "stock/fin_survenance", as.Date("2016-01-01")))),
  list("stock : motif de fin hors liste", function() sim8(loi = avec(lv8, "stock/motif_fin_second", "deces_assure"))),
  list("paliers d'âge non contigus", function() sim8(loi = avec(lv8, "garanties/rente_education/collectif/palier_age_min", c(0L, 13L, 18L)))),
  list("type de rente de conjoint hors liste", function() sim8(loi = avec(lv8, "garanties/rente_conjoint/collectif/type_rente_conjoint", "mixte"))),
  # domaines des âges, de l'amélioration et de la surmortalité (réserve m2 de l'audit du rang 3)
  list("age_terme 18,5 (non entier)", function() sim8(loi = avec(lv8, "garanties/rente_conjoint/cs2/age_terme", 18.5))),
  list("age_terme 200 (au-delà de 110)", function() sim8(loi = avec(lv8, "garanties/rente_conjoint/cs2/age_terme", 200))),
  list("age_limite_etudes 18,5 (non entier)", function() sim8(loi = avec(lv8, "garanties/rente_education/cs1/age_limite_etudes", 18.5))),
  list("age_limite_etudes 200 (au-delà de 110)", function() sim8(loi = avec(lv8, "garanties/rente_education/cs1/age_limite_etudes", 200))),
  list("amelioration 0,5 (survie vraie nulle d'un bénéficiaire au conditionnement)",
       function() sim8(loi = avec(lv8, "rentes/mortalite/amelioration", 0.5))),
  list("amelioration négative", function() sim8(loi = avec(lv8, "rentes/mortalite/amelioration", -0.01))),
  list("surmortalite_handicap inférieure à 1", function() sim8(loi = avec(lv8, "rentes/mortalite/surmortalite_handicap", 0.5))))
for (k in cas_v3) verifier_egal(paste0("version 3 : ", k[[1L]], " : jeu_invalide"), motif_de(k[[2L]]()), "jeu_invalide")
# Extraction alignée sur une fin de période de prestation (trimestrielle et mensuelle dans la loi
# de -08 ; spécification de B4, § A.16 ; ADR 0014, point 21) : refus nommé sinon
sim8_a <- function(date) simuler_base(lv8, G8, as.Date(date), nom = "v1-modeste-08", description = "essai")
verifier_egal("extraction non alignée sur une fin de trimestre (2025-11-15, 2025-11-30) : jeu_invalide ; alignée (2025-09-30) : admise",
              lapply(c("2025-11-15", "2025-11-30", "2025-09-30"), function(d) motif_de(sim8_a(d))),
              list("jeu_invalide", "jeu_invalide", "aucun"))
verifier("version 3 : borne des graines lue sur le catalogue de la version (17 défauts) ; une loi de version 2 garde la borne de 12",
         motif_de(sim8(graines = { g <- G8; g$defauts <- .Machine$integer.max - 16L; g })) == "jeu_invalide" &&
           identical(nrow(ns$.catalogue_defauts(3L)), 17L) && identical(ns$.catalogue_defauts(2L), ns$DEFAUTS_SIMULES))

j8 <- simuler_jeu_v1("v1-modeste-08")
b8 <- j8$base
# Critère 2 : régénération à l'identique à graines fixées (le jeu versionné : tests/test_reproductibilite.R)
verifier_egal("critère 2 : deux tirages de v1-modeste-08 : identiques", simuler_jeu_v1("v1-modeste-08"), j8)
verifier("v1-modeste-08 : manifeste (version du simulateur 2, graines de la version 3, schéma de la vérité de la version 3)",
         identical(j8$manifeste$version_simulateur, 2L) && identical(names(j8$manifeste$graines), ns$GRAINES_SIMULATION_V3) &&
           identical(j8$manifeste$colonnes_verite, lapply(ns$.schema_verite(3L), as.list)) && identical(j8$loi_vraie$version, 3L))
verifier("v1-modeste-08 : description, loi vraie et statut sans motif <xx> (octet écrit en clair)",
         !any(octets_clairs(c(j8$manifeste$description, j8$loi_vraie$description, j8$loi_vraie$statut))))
verifier("v1-modeste-08 : base conforme aux types du dictionnaire (controler_types)", { controler_types(b8); TRUE })
# Critère 3 : surensemble de v1-modeste-06 (§ A.13), dans le même ordre, pour la base et la vérité de la version 2
tete <- function(df, n) { x <- df[seq_len(n), , drop = FALSE]; rownames(x) <- NULL; x }
verifier("critère 3 : chaque table de la base de v1-modeste-06 = premières lignes de la table de v1-modeste-08, même ordre",
         all(vapply(names(b3), function(t) identical(tete(b8[[t]], nrow(b3[[t]])), b3[[t]]), NA)))
verifier("critère 3 : tables de vérité de la version 2 identiques ; registre de -08 réduit aux rangs 13 à 17",
         all(vapply(setdiff(names(j3$verite), "defauts"), function(t) identical(j8$verite[[t]], j3$verite[[t]]), NA)) &&
           nrow(j8$verite$defauts) > 0L && all(j8$verite$defauts$rang %in% 13:17))
verifier("v1-modeste-08 : rentes de conjoint et d'éducation, du stock et de la fenêtre, sur seize garanties de rente",
         sum(b8$garanties_souscrites$code_garantie %in% c("rente_conjoint", "rente_education")) == 16L &&
           all(c(TRUE, FALSE) %in% j8$verite$rentes_vraies$stock) &&
           setequal(j8$verite$rentes_vraies$code_garantie, c("rente_conjoint", "rente_education")))
# Critère 6 : vérité de la version 3 conforme au schéma ; flux_esperes_rentes recalculé (témoin)
verifier("critère 6 : tables de vérité de la version 3 : noms, colonnes et types de .schema_verite(3L)",
         identical(names(j8$verite), names(ns$.schema_verite(3L))) &&
           all(vapply(names(ns$.schema_verite(3L)), function(t) {
             identical(vapply(j8$verite[[t]], ns$.type_colonne, ""), ns$.schema_verite(3L)[[t]])
           }, NA)))
rv8 <- j8$verite$rentes_vraies
fe8 <- j8$verite$flux_esperes_rentes
verifier("vérité : flux espérés pour les seules rentes vraiment en service à l'extraction, périodes postérieures à l'extraction",
         setequal(unique(fe8$id_rente), rv8$id_rente[rv8$date_debut_service <= A & rv8$date_fin_service > A & !is.na(rv8$id_rente)]) &&
           all(fe8$debut_periode > A) && all(fe8$probabilite > 0 & fe8$probabilite <= 1))
# Témoins indépendants (R de base, sans fonction de provie, ni .flux_esperes() ni survie interne),
# recalculés des colonnes de rentes_vraies, de la base et des paramètres de la loi vraie : q de
# Makeham par génération (amélioration 1 % par génération, x 3 si handicap), forcé à 1 à 110 ;
# survie l(x + s) = l(x)(1 - s q_x) entre deux anniversaires ; P(mois m) = f(début(m)) x
# l(début(m)) / l(A + 1) ; montant = taux (palier d'âge revolu au début du mois) x salaire de
# l'affiliation x revalorisation au 1er janvier (table de la loi jusqu'à 2025, taux_futur
# au-delà, aucune après la fin d'un contrat résilié), arrondi au centime ; périodes calendaires
# commençant après A, omises si tous leurs mois sont nuls.
gs_rente <- function(id_dossier) b8$dossiers$id_garantie_souscrite[match(id_dossier, b8$dossiers$id_dossier)]
groupe_rente <- function(id_dossier) {
  ct <- b8$garanties_souscrites$id_contrat[match(gs_rente(id_dossier), b8$garanties_souscrites$id_garantie_souscrite)]
  ifelse(ct == "CS1", "cs1", ifelse(ct == "CS2", "cs2", "collectif"))
}
anniv_de <- function(nai) {
  lt <- as.POSIXlt(nai)
  as.numeric(as.Date(sprintf("%04d-%02d-%02d", lt$year + 1900L + 0:111, lt$mon + 1L, lt$mday)))
}
temoin_rente <- function(w, f_fun = NULL) {
  g <- groupe_rente(w$id_dossier)
  cfg <- lv8$garanties[[w$code_garantie]][[g]]
  anniv <- anniv_de(w$date_naissance)
  gen <- as.integer(format(w$date_naissance, "%Y"))
  q <- pmin(1, (1 - exp(-(0.0002 + (if (w$sexe == "F") 0.00001 else 0.00002) * 1.1^(0:110)))) * 0.99^(gen - 1950L))
  if (w$handicape) q <- pmin(1, 3 * q)
  q[111L] <- 1
  L <- c(1, cumprod(1 - q))
  l <- function(t) { x <- findInterval(t, anniv); ifelse(x >= 112L, 0, L[x] * (1 - (t - anniv[x]) / (anniv[x + 1L] - anniv[x]) * q[x])) }
  as_ <- b8$sinistres$id_assure[match(w$id_sinistre, b8$sinistres$id_sinistre)]
  sal <- b8$affiliations$salaire_reference[match(as_, b8$affiliations$id_assure)]
  fin_rv <- if (g == "cs2") 2021L else 9999L
  ry <- function(y) if (y <= 2025L) lv8$rentes$revalorisation$taux[y - 1995L] else lv8$rentes$revalorisation$taux_futur
  y0 <- as.integer(format(w$date_debut_service, "%Y"))
  montant <- function(t) {
    yt <- min(as.integer(format(as.Date(t, origin = "1970-01-01"), "%Y")), fin_rv)
    fac <- if (yt > y0) prod(vapply((y0 + 1L):yt, ry, 0) + 1) else 1
    taux <- if (w$code_garantie == "rente_conjoint") cfg$taux_rente else
      cfg$palier_taux[findInterval(findInterval(t, anniv) - 1L, cfg$palier_age_min)]
    round(taux * sal * fac, 2)
  }
  pm <- c(annuelle = 12L, semestrielle = 6L, trimestrielle = 3L, mensuelle = 1L)[[cfg$periodicite_prestation]]
  mois <- seq(as.Date("2026-01-01"), by = "month", length.out = 12L * 112L)
  mois <- mois[seq_len(pm * ceiling((sum(as.numeric(mois) < anniv[112L]) + 1L) / pm))]
  js <- as.numeric(mois)
  f <- if (is.null(f_fun)) rep(1, length(js)) else f_fun(js, anniv, cfg)
  p <- f * l(js) / l(as.numeric(A) + 1)
  a <- vapply(js, montant, 0) / 12
  per <- (seq_along(js) - 1L) %/% pm
  t <- data.frame(debut = vapply(split(js, per), min, 0), probabilite = as.vector(tapply(p, per, mean)),
                  flux_espere = as.vector(tapply(p * a, per, sum)), tous_nuls = as.vector(tapply(p == 0, per, all)))
  t$fin <- vapply(t$debut, function(d) as.numeric(seq(as.Date(d, origin = "1970-01-01"), by = paste(pm, "months"),
                                                       length.out = 2L)[2L]) - 1, 0)
  t <- t[!t$tous_nuls, ]
  t$echeance <- if (cfg$terme_prestation == "echu") t$fin else t$debut
  rownames(t) <- NULL
  t
}
compare_temoin <- function(w, t) {
  fe <- fe8[fe8$id_rente == w$id_rente, ]
  nrow(fe) == nrow(t) && nrow(fe) > 0L && all(as.numeric(fe$date_echeance) == t$echeance) &&
    all(abs(fe$probabilite - t$probabilite) <= 1e-10) &&
    all(abs(fe$flux_espere - t$flux_espere) <= 1e-10 * pmax(1, abs(t$flux_espere)))
}
en_service <- rv8[!is.na(rv8$id_rente) & !is.na(rv8$montant_annuel_extraction) & format(rv8$date_naissance, "%m-%d") != "02-29", ]
# (a) première rente de conjoint de la fenêtre ; (b) rente de CS1, revalorisations passées
for (cas in list(list("de conjoint de la fenêtre", en_service[!en_service$stock & en_service$code_garantie == "rente_conjoint", ][1L, ]),
                 list("de conjoint de CS1 (revalorisations depuis l'ouverture)",
                      en_service[en_service$code_garantie == "rente_conjoint" & groupe_rente(en_service$id_dossier) == "cs1", ][1L, ]))) {
  w <- cas[[2L]]
  verifier(paste0("critère 6 : flux_esperes_rentes de la rente ", cas[[1L]], " ", w$id_rente, " = témoin indépendant (1e-10)"),
           nrow(w) == 1L && !is.na(w$id_rente) && compare_temoin(w, temoin_rente(w)))
}
# (c) première rente de CS2 en service à A : mensuelle, à échoir, aucune revalorisation après la
# résiliation, bornée par age_terme (f = 1{début(m) < anniversaire de 65 ans})
w2 <- en_service[groupe_rente(en_service$id_dossier) == "cs2" & en_service$code_garantie == "rente_conjoint", ]
if (nrow(w2) == 0L) {
  informer("critère 6 : aucune rente de conjoint de CS2 en service à 2025-12-31 (constat)")
} else {
  w2 <- w2[1L, ]
  verifier(paste0("critère 6 : flux_esperes_rentes de la rente de CS2 ", w2$id_rente,
                  " (mensuelle, à échoir, bornée par age_terme) = témoin indépendant (1e-10)"),
           compare_temoin(w2, temoin_rente(w2, function(js, anniv, cfg) as.numeric(js < anniv[cfg$age_terme + 1L]))))
}
# (d) rentes d'éducation exposées à la poursuite d'études (poursuite_etudes, non handicapées) :
# une à charge, une en études à A ; f = 1 avant l'anniversaire de L ; pi m^(j + 1) / c si 0 <= j <
# E - L ; 0 au-delà (pi, c : moins de 16 ans à l'instruction, situation à l'instruction, âge à A)
m_ <- lv8$rentes$etudes$maintien_annuel
f_etudes <- function(w) function(js, anniv, cfg) {
  Lg <- cfg$age_limite
  E <- cfg$age_limite_etudes
  a_lim <- anniv[Lg + 1L]
  instr <- as.numeric(b8$sinistres$date_instruction[match(w$id_sinistre, b8$sinistres$id_sinistre)])
  situation <- b8$famille$situation[match(w$id_membre, b8$famille$id_membre)]
  if (as.numeric(A) < a_lim) {
    cc <- 1
    pi_ <- if (findInterval(instr, anniv) - 1L < 16L) lv8$rentes$etudes$part_etudes_age_limite else as.numeric(situation != "autre")
  } else {
    pi_ <- 1
    cc <- m_^(findInterval(as.numeric(A), anniv) - 1L - Lg + 1L)
  }
  j <- findInterval(js, anniv) - 1L - Lg
  ifelse(js < a_lim, 1, ifelse(j < E - Lg, pi_ * m_^(j + 1L) / cc, 0))
}
expo <- en_service[en_service$code_garantie == "rente_education" & !en_service$handicape &
                     groupe_rente(en_service$id_dossier) != "cs2" & !is.na(en_service$id_membre), ]
for (etat in c("enfant_a_charge", "enfant_etudes")) {
  w3 <- expo[expo$etat_vrai_extraction == etat, ][1L, ]
  verifier(paste0("critère 6 : flux_esperes_rentes de la rente d'éducation ", w3$id_rente, " (", etat,
                  " à A, poursuite d'études en loi) = témoin indépendant (1e-10)"),
           nrow(w3) == 1L && !is.na(w3$id_rente) && compare_temoin(w3, temoin_rente(w3, f_etudes(w3))))
}
# (e) branche « 16 ans ou plus à l'instruction » (pi = 1{situation à l'instruction autre que
# `autre`}), que (d) n'exerce pas (réserve m1' de l'audit du rang 3, reportée au rang 4a) :
# RR0012, apprenti de 17 ans à l'instruction (2025-06-26), enfant à charge à A
w4 <- expo[expo$id_rente %in% "RR0012", ]
verifier("critère 6 : flux_esperes_rentes de la rente d'éducation RR0012 (apprenti de 17 ans à l'instruction, enfant à charge à A, pi = 1{situation autre que autre}) = témoin indépendant (1e-10)",
         nrow(w4) == 1L && w4$etat_vrai_extraction == "enfant_a_charge" &&
           findInterval(as.numeric(b8$sinistres$date_instruction[match(w4$id_sinistre, b8$sinistres$id_sinistre)]),
                        anniv_de(w4$date_naissance)) - 1L >= 16L &&
           identical(b8$famille$situation[match(w4$id_membre, b8$famille$id_membre)], "apprenti") &&
           compare_temoin(w4, temoin_rente(w4, f_etudes(w4))))
# Critère 7 : registre = diff entre -08 et le même tirage aux intensités des rangs 13 à 17 nulles :
# chaque cellule effacée a sa ligne de registre (table, clé, colonne), et réciproquement ; chaque
# fin de service retirée a sa ligne D07c, et réciproquement ; une clôture retirée se rattache à la
# ligne D07c d'une fin de service de son dossier ; aucune autre ligne retirée ni ajoutée.
lv0 <- lv8
for (p in ns$DEFAUTS_SIMULES_V3$parametre) lv0$defauts[[p]] <- 0
p8 <- sim8(loi = lv0)$base
reg8 <- j8$verite$defauts
cellules <- character(0)
retirees <- character(0)
ajoutees <- character(0)
for (t in names(b8)) {
  a <- p8[[t]]
  b <- b8[[t]]
  i <- if (nrow(a) == nrow(b)) seq_len(nrow(a)) else match(b[[1L]], a[[1L]])
  retirees <- c(retirees, if (nrow(a) != nrow(b)) paste(t, setdiff(a[[1L]], b[[1L]])))
  ajoutees <- c(ajoutees, if (anyNA(i)) paste(t, b[[1L]][is.na(i)]))
  for (col in names(b)) {
    va <- a[[col]][i]
    vb <- b[[col]]
    d <- (is.na(va) != is.na(vb)) | (!is.na(va) & !is.na(vb) & va != vb)
    cellules <- c(cellules, if (any(d)) paste(t, b[[1L]][d], col))
  }
}
reg_cel <- reg8[!is.na(reg8$colonne), ]
reg_ret <- reg8[is.na(reg8$colonne), ]
ev0 <- p8$evenements
fins_ret <- paste("evenements", reg_ret$cle)
clotures <- setdiff(retirees, fins_ret)
cl_id <- sub("^evenements ", "", clotures)
verifier_egal("critère 7 : cellules effacées (diff au tirage sans défauts des rangs 13 à 17) = lignes de registre à colonne, une à une",
              sort(cellules, method = "radix"), sort(paste(reg_cel$table, reg_cel$cle, reg_cel$colonne), method = "radix"))
verifier("critère 7 : chaque fin de service retirée a sa ligne D07c et réciproquement ; chaque clôture retirée suit une fin de service D07c de son dossier ; aucune ligne ajoutée",
         length(ajoutees) == 0L && all(reg_ret$code == "D07c") && all(fins_ret %in% retirees) &&
           all(startsWith(retirees, "evenements ")) &&
           all(ev0$type_evenement[match(reg_ret$cle, ev0$id_evenement)] == "fin_service") &&
           all(ev0$type_evenement[match(cl_id, ev0$id_evenement)] == "cloture_dossier") &&
           all(ev0$id_dossier[match(cl_id, ev0$id_evenement)] %in% ev0$id_dossier[match(reg_ret$cle, ev0$id_evenement)]))
# Critère 8 : controler_base() de -08 détecte chaque code injecté ; identifiants complets des
# constats (lignes de la vue, sans la troncature à dix de controles$identifiants)
cb8 <- controler_base(b8, A, j8$declarations$declarations, j8$declarations$conventions)
vue8 <- ns$vue_a_date(b8, A, j8$declarations$declarations, j8$declarations$conventions)
detectes <- function(code) {
  unique(unlist(lapply(Filter(function(k) k$code == code, vue8$ctx$constats), function(k) b8[[k$table]][[1L]][k$lignes])))
}
cles_injectees <- function(code) {
  x <- reg8$cle[reg8$code == code]
  if (code == "D07c") ev0$id_rente[match(x, ev0$id_evenement)] else unique(x)
}
verifier("critère 8 : controler_base(v1-modeste-08) : aucune table refusée ; pour chaque code injecté, les identifiants détectés contiennent les clés injectées",
         nrow(cb8$refus_tables) == 0L &&
           all(vapply(unique(reg8$code), function(code) all(cles_injectees(code) %in% detectes(code)), NA)))
ev8 <- b8$evenements
cl_stock <- ev8$id_evenement[startsWith(ev8$id_evenement, "ER") & ev8$type_evenement == "cloture_dossier" &
                               ev8$motif %in% "regle" & ev8$date_effet < as.Date("2016-01-01") &
                               !(ev8$id_dossier %in% b8$prestations$id_dossier)]
verifier_egal("critère 8 : D06 détecté exactement sur la clé du registre et les clôtures regle du stock antérieures au 2016-01-01 sans prestation (13)",
              list(sort(detectes("D06"), method = "radix"), length(cl_stock)),
              list(sort(c(cles_injectees("D06"), cl_stock), method = "radix"), 13L))
