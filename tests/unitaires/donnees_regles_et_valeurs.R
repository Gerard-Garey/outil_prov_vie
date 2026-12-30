# Tests unitaires du module `donnees` (R/donnees.R), part 1 sur 6 : base de référence, refus d'appel, règles B, P et V, vue, enjeu, refus de valeur, vue_a_date().
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_donnees.R.
source(file.path(racine, "tests", "aides_donnees.R"), local = TRUE)

section("donnees : exports et base de référence")
verifier("controler_base() est exportée", "controler_base" %in% getNamespaceExports("provie"))
verifier("les auxiliaires du module ne sont pas exportés",
         !any(grepl("^\\.", getNamespaceExports("provie"))))
verifier("la base de référence est conforme à controler_types()", identical(controler_types(base_ref), base_ref))
r0 <- cb(base_ref)
verifier_egal("éléments du bilan, dans l'ordre de l'ADR 0010 (point 9 et annotations)", names(r0),
              c("controles", "controles_non_executes", "refus_tables", "exclusions", "hypotheses_defaut",
                "signalements", "declarations_requises", "enjeu", "vue", "segments", "tables_absentes"))
verifier_egal("colonnes de controles", names(r0$controles),
              c("code", "table", "colonne", "detection", "nombre", "identifiants"))
verifier_egal("colonnes de controles_non_executes", names(r0$controles_non_executes),
              c("code", "table", "colonne", "cause"))
verifier_egal("colonnes de refus_tables (portée, origine, nombre_visibles ; aucun enjeu_montant)",
              names(r0$refus_tables), c("table", "colonne", "motif", "portee", "origine", "nombre",
                                        "nombre_visibles", "identifiants", "nombre_dossiers", "postes_arretes"))
verifier_egal("colonnes de signalements", names(r0$signalements),
              c("code", "table", "colonne", "detection", "nombre", "identifiants"))
verifier_egal("colonnes de declarations_requises", names(r0$declarations_requises),
              c("rubrique", "motif", "cle", "traitements_admis", "nombre_lignes"))
verifier_egal("colonnes de enjeu (table longue, M152)", names(r0$enjeu),
              c("table", "colonne", "motif", "famille", "action", "garantie", "poste", "composante", "unite",
                "montant", "nombre_dossiers", "nombre_valeurs", "cause"))
# sans conventions ni seuils : D02c (âge, quatre tables), D07c (rentes, dossiers) et D07b (rentes,
# RE1 en service) non exécutés, cause declaration_absente (une clé par sous-cas de D07, M660) ;
# appel autonome (sans lecteurs_famille) : D03d non exécuté, cause population_non_transmise (#116,
# M1136)
verifier("base de référence : aucun constat ; seuls les contrôles non implémentés, D02c (âge), D07b et D07c sans déclaration et D03d sans population transmise sont non exécutés (D03h non lisible retiré par P6, dictionnaire 1.6) ; aucune table absente",
         nrow(r0$controles) == 0L && nrow(r0$refus_tables) == 0L && length(r0$tables_absentes) == 0L &&
           all(r0$controles_non_executes$cause %in% c("non_implemente", "declaration_absente", "population_non_transmise")) &&
           sum(r0$controles_non_executes$cause == "declaration_absente") == 7L &&
           identical(r0$controles_non_executes$code[r0$controles_non_executes$cause == "population_non_transmise"], "D03d") &&
           nrow(r0$controles_non_executes) == nrow(ni_present(base_ref)) + 8L)
verifier_egal("état partiel porté par l'objet : chaque contrôle non implémenté est une ligne non exécutée",
              ns$.trier(r0$controles_non_executes[r0$controles_non_executes$cause == "non_implemente",
                                                  c("code", "table", "colonne")], d),
              ns$.trier(ni_present(base_ref), d))
x <- ligne(r0$controles_non_executes, "D03h", "garanties_souscrites")
verifier_egal("D03h : plus de sous-cas non_lisible (maintien_deces lue, dictionnaire 1.6, P6 ; spécification `donnees` v1.9, § 9.6)",
              nrow(x), 0L)
# Couverture des codes de controles.csv : aucun n'est absent à la fois des contrôles écrits
# (chaînes des règles du module, plus les codes de constater_forme()) et de
# CONTROLES_NON_IMPLEMENTES.
ecrits <- unique(unlist(lapply(c(".regle_forme", ".regles_generiques", ".regle_date_programmable", ".regles_propres",
                                 ".regle_signe", ".regle_cles", ".orphelines", ".refus_induits", ".regle_prealable",
                                 ".refus_p_empechee", ".regle_v", ".regle_v_parente_posterieure"), function(f) {
  txt <- paste(deparse(get(f, envir = ns)), collapse = " ")
  regmatches(txt, gregexpr("\"(D[0-9]{2}[a-z]?|[a-z_]+)\"", txt))[[1L]]
})))
ecrits <- c(gsub("\"", "", ecrits), "colonne_absente", "colonne_inconnue", "type_incompatible")
verifier("couverture : chaque code de controles.csv est écrit ou déclaré non implémenté",
         all(d$controles$code %in% c(ecrits, ns$CONTROLES_NON_IMPLEMENTES$code)))
# Couverture des défauts du § 9 par (code, table) (réserves r1 et M1) : la référence est
# tirée de defauts.csv (une paire par table de la colonne `tables`), par sous-cas pour un
# défaut à sous-cas lettrés (D07a à D07c, D10a à D10h, D11a à D11c : lignes de defauts.csv
# depuis le dictionnaire 1.6, chacune avec ses tables ; spécification `donnees` v1.9, § 9.8),
# la ligne parente (D07, D10, D11) étant hors référence ; les règles écrites sont relevées en
# exécution, par trace() de .regle() sur la base de référence à l'arrêté égal à l'extraction,
# avec le seuil de D07 (b) et la règle de limite d'âge de D07 (c) déclarés (sans eux, ces
# sous-cas ne sont pas exécutés). Une paire est couverte par une règle écrite de ce code qui
# porte son constat sur la table (`tr$table`), par une ligne de CONTROLES_NON_IMPLEMENTES de ce
# code sur la table, ou par la liste fermée LUES des tables que le CSV nomme parce que le
# défaut les lit, sans y porter de constat.
regles_tracees <- function(b, arrete, ...) {
  .GlobalEnv$.regles_tracees <- list()
  suppressMessages(trace(".regle", where = ns, print = FALSE, tracer = quote(
    .GlobalEnv$.regles_tracees[[length(.GlobalEnv$.regles_tracees) + 1L]] <-
      data.frame(code = code, table = table, colonne = colonne,
                 lue = unique(c(table, sub("\\..*$", "", lit))), stringsAsFactors = FALSE))))
  on.exit({ suppressMessages(untrace(".regle", where = ns)); rm(".regles_tracees", envir = .GlobalEnv) })
  controler_base(b, arrete, ...)
  unique(do.call(rbind, .GlobalEnv$.regles_tracees))
}
tr <- regles_tracees(base_ref, A, declarations = list(seuils = list(d07b_mois = 6)),
                     conventions = list(limite_age = list(regle = "depassement", age = "revolu")))
# D03d (#116) : population vide tant que le poste rentes_a_constituer n'est pas écrit (#316) ; la
# règle est relevée dans une copie de l'espace de noms dont la population est SI1 (point
# d'accroche .population_d03d()), seuil déclaré
regles_tracees_d03d <- function(b, arrete, ...) {
  env <- copie_ns()
  env$.population_d03d <- function(ctx) seq_len(NROW(ctx$base$sinistres)) == 1L
  journal <- new.env()
  journal$l <- list()
  regle0 <- env$.regle
  env$.regle <- function(ctx, code, table, colonne, lit, ...) {
    journal$l[[length(journal$l) + 1L]] <- data.frame(code = code, table = table, colonne = colonne,
                                                      lue = unique(c(table, sub("\\..*$", "", lit))), stringsAsFactors = FALSE)
    regle0(ctx, code, table, colonne, lit, ...)
  }
  env$controler_base(b, arrete, ..., lecteurs_famille = character(0))
  x <- unique(do.call(rbind, journal$l))
  x[x$code == "D03d", , drop = FALSE]
}
tr <- rbind(tr, regles_tracees_d03d(base_ref, A, declarations = list(seuils = list(d03d_mois = 24))))
defaut_de <- function(code) ifelse(code %in% d$defauts$code | !grepl("^D[0-9]{2}[a-z]$", code), code, sub("[a-z]$", "", code))
tr$defaut <- defaut_de(tr$code)
ni <- ns$CONTROLES_NON_IMPLEMENTES
paires <- function(code, tables) data.frame(code = code, table = tables, stringsAsFactors = FALSE)
parents_sc <- unique(d$defauts$parent[nzchar(d$defauts$parent)])
# Tables lues sans constat (D04a ne nomme plus dossiers depuis le dictionnaire 1.6, P14) : D07a, extinction (constat sur rentes et dossiers, evenements lus ;
# spécification `donnees` v1.6, §§ 8.1 et 8.2) ; D08, rechute (constat sur le nouveau sinistre,
# dossiers et evenements lus) ; D10a, garanties_souscrites et sinistres (lues par le sous-cas
# (a) ; constat sur dossiers, rentes, prestations) ; D11a, hors couverture (constat sur
# sinistres, contrats et affiliations lus) ; D14, dossier double effet non ouvert (constat sur
# sinistres, famille lue ; § 8.9).
LUES <- rbind(paires("D07a", "evenements"), paires("D08", c("dossiers", "evenements")),
              paires("D10a", c("garanties_souscrites", "sinistres")), paires("D11a", c("contrats", "affiliations")),
              paires("D14", "famille"))
reference <- do.call(rbind, lapply(seq_len(nrow(d$defauts)), function(i) {
  if (d$defauts$code[i] %in% parents_sc) return(NULL)
  paires(d$defauts$code[i], ns$eclater_champ(d$defauts$tables[i]))
}))
reference <- reference[!(paste(reference$code, reference$table) %in% paste(LUES$code, LUES$table)), , drop = FALSE]
manquantes_de <- function(tr) {
  couverte <- function(code, table) table %in% tr$table[tr$code == code] || table %in% ni$table[ni$code == code]
  m <- reference[!mapply(couverte, reference$code, reference$table), , drop = FALSE]
  paste(m$code, m$table)
}
verifier_egal("couverture (code, table) : chaque table de chaque défaut du § 9 (par sous-cas pour D07, D10 et D11) porte une règle écrite ou déclarée non implémentée",
              manquantes_de(tr), character(0))
verifier("couverture (code, table) : LUES tirée du CSV (chaque paire de LUES est une paire de defauts.csv) ; tables d'un défaut à sous-cas = union de celles de ses sous-cas",
         all(paste(LUES$code, LUES$table) %in% paste(rep(d$defauts$code, lengths(strsplit(d$defauts$tables, ";"))),
                                                     unlist(strsplit(d$defauts$tables, ";")))) &&
           all(vapply(parents_sc, function(p) {
             setequal(ns$eclater_champ(d$defauts$tables[d$defauts$code == p]),
                      unlist(lapply(d$defauts$tables[d$defauts$parent == p], ns$eclater_champ)))
           }, NA)))
verifier("couverture (code, table) : les tables lues sans constat d'un défaut écrit le sont bien par une de ses règles (D04a, D10a, D11a)",
         all(c("garanties_souscrites", "sinistres") %in% tr$lue[tr$code == "D10a"]) && "dossiers" %in% tr$lue[tr$code == "D04a"] &&
           all(c("contrats", "affiliations") %in% tr$lue[tr$code == "D11a"]))
verifier_egal("couverture (code, table) : témoins, la suppression d'une règle écrite est vue (D02b sur catastrophes, D10b, D07c)",
              list(manquantes_de(tr[!(tr$code == "D02b" & tr$table == "catastrophes"), ]),
                   manquantes_de(tr[tr$code != "D10b", ]), manquantes_de(tr[tr$code != "D07c", ])),
              list("D02b catastrophes", "D10b dossiers", c("D07c dossiers", "D07c rentes")))
# codes connus : codes du dictionnaire, et liste fermée des contrôles hors dictionnaire (#315)
verifier("règles tracées : codes connus (dictionnaire ou CONTROLES_HORS_DICTIONNAIRE), tables du dictionnaire",
         all(tr$defaut %in% c(d$defauts$code, d$controles$code, ns$CONTROLES_HORS_DICTIONNAIRE$code)) &&
           all(tr$table %in% d$tables$table))
# Ce qui est écrit n'est plus déclaré non implémenté : aucune ligne de CONTROLES_NON_IMPLEMENTES
# ne désigne une règle écrite (code, table, colonne) ; une ligne de colonne NA sur une table où
# le code est écrit n'est admise que pour le sous-cas D09 (seuils).
cle3 <- function(x) paste(x$code, x$table, x$colonne)
verifier_egal("CONTROLES_NON_IMPLEMENTES : aucune règle écrite n'y figure", intersect(cle3(ni), cle3(tr)), character(0))
verifier_egal("CONTROLES_NON_IMPLEMENTES : colonne NA sur une table écrite seulement pour D09 (seuils)",
              unique(ni$code[is.na(ni$colonne) & paste(ni$code, ni$table) %in% paste(tr$code, tr$table)]),
              "D09")
verifier("CONTROLES_NON_IMPLEMENTES : codes connus, tables et colonnes du dictionnaire, sans doublon",
         {
           all(ni$code %in% d$controles$code | sub("[a-z]$", "", ni$code) %in% d$defauts$code | ni$code %in% d$defauts$code) &&
             all(ni$table %in% d$tables$table) &&
             all(is.na(ni$colonne) | paste(ni$table, ni$colonne) %in% paste(d$colonnes$table, d$colonnes$colonne)) &&
             !anyDuplicated(ni[, c("code", "table", "colonne")])
         })
# D02b et D03g : écrits, plus déclarés (assertion restaurée à la levée de T5, D02b sur
# prestations, au commit de #83 ; T3, D03g sur dossiers, catastrophes, victimes, levé au commit
# 60b de #60 ; spécification `donnees` v1.9, § 9.8) ; parente_posterieure écrit (T4 levé à #83).
verifier("D02c (âge) : écrit, plus déclaré ; D02b, D03g, D03i, D04a, D04b, somme_parts, parente_posterieure : écrits, plus déclarés (T4 et T5 levés, § 9.8)",
         !any(c("D02c", "D02b", "D03g", "D03i", "D04a", "D04b", "somme_parts", "parente_posterieure") %in% ni$code))
# Report déclaré à la fermeture de #18 (décision du mainteneur ; #34, #18) :
# CONTROLES_NON_IMPLEMENTES ne contient que les contrôles reportés, liste figée de cinq rangées :
# D09 aux seuils (#115, M336), D03d étant écrit par #116 ; D07 (a) et (b), D08, D10 (d) à (f),
# D11, D12 et D14 sont écrits (spécification `donnees` v1.6, § 8.0). Dictionnaire 1.6 : les
# rangées des états transitoires de la spécification `donnees` v1.9, § 9.8, sont toutes
# retirées : T2 (D03i) et T3 (D03g) au commit 60b de #60, T4 (parente_posterieure) et T5 (D02b
# sur prestations) au commit de #83, T9 (D11b, D11c) au commit de #81 (C81-6) ; la liste égale
# celle de e881de8, moins D03d (#116).
verifier_egal("CONTROLES_NON_IMPLEMENTES : contrôles reportés (#18, #115), cinq rangées (T9 levé à #81, § 9.8 ; D03d écrit, #116)",
              cle3(ni), c("D09 parametres NA", "D09 affiliations NA", "D09 evenements NA", "D09 prestations NA",
                          "D09 cotisations NA"))
# États transitoires du dictionnaire 1.6 (spécification `donnees` v1.9, § 9.8, liste fermée T1 à
# T12 ; M687, M689) : rangées de CONTROLES_NON_IMPLEMENTES (T9, levé à #81) et échecs attendus
# nouveaux (T1, T8, T10 ; T7 : échec attendu existant de tests/unitaires/calculer_provisions_population.R),
# chacun levé par le commit nommé (T10 levé à #81 : test ordinaire C81-1, section D11 ; T1 levé
# à #72 : test ordinaire ci-dessous). T2, T3 (rangées et garde), T11 et T12 levés au commit 60b de
# #60 : tests ordinaires ci-dessous (C60b-1 à C60b-5) ; T4, T5 et T6 levés au commit de #83 :
# tests ordinaires (C83-1 à C83-5, ici et dans tests/unitaires/calculer_provisions_periodes.R).
# T1 levé (#72 ; spécification `donnees` v1.9, § 9.2) : un refus de valeur identifié par ligne sur
# une colonne non clé a la portée ligne dans refus_tables (avant #72 : colonne) ; une clé
# étrangère garde la portée table, un défaut de forme d'une colonne non clé la portée colonne
r_t1 <- cb(avec(function(b) { b$assures$sexe[1L] <- "X"; b }))
verifier_egal("T1 levé (#72) : hors_domaine sur une colonne non clé (assures.sexe) : portée ligne ; sur une clé étrangère (contrats.id_adherent) : table ; type_incompatible d'une colonne non clé (sinistres.canal_declaration en entier) : colonne",
              list(refus(r_t1, "hors_domaine", "assures", "sexe")$portee,
                   refus(cb(avec(function(b) { b$contrats$id_adherent[2L] <- "AD1"; b })), "hors_domaine", "contrats", "id_adherent")$portee,
                   refus(cb(avec(function(b) { b$sinistres$canal_declaration <- 1:2; b })), "type_incompatible", "sinistres",
                         "canal_declaration")$portee),
              list("ligne", "table", "colonne"))
# C60b-1 (P18 (a), T3 levé : rangées et garde retirées) : dossiers.date_ouverture manquante
# relève de D03g, non de manquant_obligatoire : S à l'extraction ; avant, H (visibilité du
# sinistre plus le délai de la table) ou X ; sans déclaration, ligne de visibilité non déterminée
# sous D03g et déclarations requises (exclusions, hypothèses, délai de dossiers)
r_t3 <- cb(avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b }))
verifier_egal("C60b-1, T3 levé : dossiers.date_ouverture manquante, à l'extraction : D03g signalé (S), aucun manquant_obligatoire, aucune ligne non_implemente ; sans garde, l'absence est admise sur les trois colonnes de T3",
              list(paste(ligne(r_t3$controles, "D03g", "dossiers")$colonne, ligne(r_t3$controles, "D03g", "dossiers")$identifiants),
                   ligne(r_t3$signalements, "D03g", "dossiers")$nombre,
                   nrow(refus(r_t3, "manquant_obligatoire", "dossiers")),
                   nrow(ligne(r_t3$controles_non_executes, "D03g")),
                   ns$.absence_refusee("O", "D02b;D03g")),
              list("date_ouverture DO1", 1L, 0L, 0L, FALSE))
b_c1 <- avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b })
hyp_c1 <- data.frame(motif = "D03g", referentiel = ns$REFERENTIELS, poste = "tous", valeur = "regle", stringsAsFactors = FALSE)
nd_de0 <- function(r) with(r$vue$visibilite_non_determinee, paste(table, colonne, motif, origine, nombre, identifiants))
r_c1 <- cb(b_c1, A0)
ctx_c1 <- function(delai, arrete) {
  ns$vue_a_date(b_c1, arrete, list(hypotheses = hyp_c1, seuils = list(d03g_delai_jours = list(dossiers = delai))), NULL)
}
verifier_egal("C60b-1, à A0 : sans déclaration, DO1 non déterminée sous D03g (filles sous parente_non_determinee), exclusions, hypothèses et délai de dossiers requis ; sous H, DO1 visible à la saisie de SI1 (2025-01-21) plus le délai (0 jour : retenue à A0 ; 200 jours : invisible à A0, retenue au 2025-08-09)",
              list(nd_de0(r_c1), paste(r_c1$declarations_requises$rubrique, r_c1$declarations_requises$cle),
                   ctx_c1(0, A0)$retenu$dossiers[1L], ctx_c1(200, A0)$retenu$dossiers[1L], ctx_c1(200, D("2025-08-09"))$retenu$dossiers[1L],
                   ctx_c1(200, D("2025-08-08"))$retenu$dossiers[1L]),
              list(c("dossiers NA D03g NA 1 DO1", "beneficiaires NA parente_non_determinee NA 1 BE1",
                     "evenements NA parente_non_determinee NA 1 EV4", "prestations NA parente_non_determinee NA 1 PR2"),
                   c(paste("exclusions", ns$FAMILLES_CALCUL), "hypotheses comptes_sociaux", "hypotheses solvabilite_2",
                     "seuils d03g_delai_jours$dossiers"),
                   TRUE, FALSE, TRUE, FALSE))
# C60b-1, catastrophes (date d'effet : date_evenement) et victimes (visibilité de la catastrophe)
b_ca <- avec(function(b) { b$catastrophes$date_saisie <- as.Date(NA); b$victimes$date_saisie <- as.Date(NA); b })
vue_ca <- function(arrete) {
  ns$vue_a_date(b_ca, arrete, list(hypotheses = hyp_c1, seuils = list(d03g_delai_jours = list(catastrophes = 3, victimes = 1))),
                NULL)$retenu[c("catastrophes", "victimes")]
}
verifier_egal("C60b-1, catastrophes et victimes sans date de saisie, sous H : CA1 visible à date_evenement (2026-06-01) plus 3 jours, VI1 à la visibilité de CA1 plus 1 jour",
              list(vue_ca(D("2026-06-03")), vue_ca(D("2026-06-04")), vue_ca(D("2026-06-05"))),
              list(list(catastrophes = FALSE, victimes = FALSE), list(catastrophes = TRUE, victimes = FALSE),
                   list(catastrophes = TRUE, victimes = TRUE)))
# M702 (spécification `donnees` v1.9, § 9.6, P18 (a), « victime : sa catastrophe ») : date de
# saisie retenue de la victime = max(visibilité de la catastrophe + délai, visibilité des
# parentes selon la règle 1) ; CA1 saisie le 2024-12-02, VI1 rattachée à SI1 saisi le 2025-01-21,
# délai 10 jours : VI1 visible le 2025-01-21 (avant M702 : max des parentes + délai, 2025-01-31)
b_vi <- avec(function(b) { b$catastrophes$date_evenement <- D("2024-12-01"); b$catastrophes$date_saisie <- D("2024-12-02")
  b$victimes$date_saisie <- as.Date(NA); b$victimes$id_sinistre <- "SI1"; b$victimes$id_assure <- "AS1"; b })
vue_vi <- function(arrete) {
  ns$vue_a_date(b_vi, arrete, list(hypotheses = hyp_c1, seuils = list(d03g_delai_jours = list(victimes = 10))), NULL)$retenu$victimes
}
verifier_egal("C60b-1, M702 : victime rattachée à une catastrophe (saisie 2024-12-02) et à un sinistre (saisi 2025-01-21), délai 10 jours : invisible le 2025-01-20, visible du 2025-01-21 (et non du 2025-01-31)",
              vapply(D(c("2025-01-20", "2025-01-21", "2025-01-30")), vue_vi, NA), c(FALSE, TRUE, TRUE))
# M702, dossiers (« dossier : son sinistre »), lu selon M705 (spécification `donnees` v1.9,
# § 9.6, P18 (a), note v1.9.2) : la garantie souscrite d'un dossier n'est pas une parente de la
# règle 1 (.liens_regle1()), la date retenue est la visibilité du sinistre + délai. DO1 sans date
# d'ouverture, délai 10 jours, SI1 saisi le 2025-01-21 : DO1 retenu à partir du 2025-01-31, que
# GS1 soit d'effet au 2025-02-15 (invisible du 2025-01-31 au 2025-02-14 : exception de la règle
# 1 ; avant M705 : retenu le 2025-02-15 seulement) ou au 2015-01-01 (témoin)
vue_do <- function(effet, arrete) {
  b <- avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b$garanties_souscrites$date_effet[1L] <- D(effet); b })
  ns$vue_a_date(b, arrete, list(hypotheses = hyp_c1, seuils = list(d03g_delai_jours = list(dossiers = 10))), NULL)$retenu$dossiers[1L]
}
verifier_egal("C60b-1, M702 et M705, dossiers : GS1 d'effet 2025-02-15 : DO1 non retenu le 2025-01-30, retenu les 2025-01-31, 2025-02-14 et 2025-02-15 ; GS1 d'effet 2015-01-01 : non retenu le 2025-01-30, retenu le 2025-01-31",
              list(vapply(D(c("2025-01-30", "2025-01-31", "2025-02-14", "2025-02-15")), function(a) vue_do("2025-02-15", a), NA),
                   vapply(D(c("2025-01-30", "2025-01-31")), function(a) vue_do("2015-01-01", a), NA)),
              list(c(FALSE, TRUE, TRUE, TRUE), c(FALSE, TRUE)))
# C83-6 (M705 ; spécification `donnees` v1.9, § 9.3, bloc « Erratum 1.9.2 », (v), et § 9.6, P18
# (a), note v1.9.2) : DO1 sans date d'ouverture, GS1 d'effet au 2025-08-01 (> A0), H de D03g pour
# dossiers (délai 0), à A0 : DO1 retenu (visibilité de SI1), D10b (S et X) sur DO1, comme le témoin
# à date d'ouverture connue (avant M705 : DO1 non retenu, D10b absent)
decl_c83_6 <- list(hypotheses = hyp_c1, seuils = list(d03g_delai_jours = list(dossiers = 0)))
v_c83_6 <- lapply(list(sans_ouverture = avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b$garanties_souscrites$date_effet[1L] <- D("2025-08-01"); b }),
                       temoin = avec(function(b) { b$garanties_souscrites$date_effet[1L] <- D("2025-08-01"); b })),
                  function(b) ns$vue_a_date(b, A0, decl_c83_6, NULL))
verifier_egal("C83-6, M705 : DO1 sans date d'ouverture, GS1 d'effet au 2025-08-01, H de D03g (délai 0), à A0 : DO1 retenu, GS1 non retenue, D10b (S et X) sur DO1 ; témoin à date d'ouverture connue : de même",
              lapply(v_c83_6, function(v) list(v$retenu$dossiers[1L], v$retenu$garanties_souscrites[1L],
                                               ligne(v$bilan$controles, "D10b")$identifiants)),
              list(sans_ouverture = list(TRUE, FALSE, c("DO1", "DO1")), temoin = list(TRUE, FALSE, c("DO1", "DO1"))))
verifier("C60b-1 : les trois tables de D03g ajoutées sont des noms admis de seuils$d03g_delai_jours ; .absence_refusee() n'a plus de garde (dictionnaire 1.6 : « D02b;D03g » et « D02a;D02c;D03i » admettent l'absence)",
         all(c("dossiers", "catastrophes", "victimes") %in% ns$.TABLES_D03G) && is.null(ns[[".GARDE_T3"]]) &&
           !ns$.absence_refusee("O", "D02b;D03g") && !ns$.absence_refusee("O", "D02a;D02c;D03i") &&
           ns$.absence_refusee("O", "D02a"))
# C90-3 et C90-6 (R11, M662 ; spécification `donnees` v1.9, § 9.4 ; T8 levé, #90) : un enfant né
# après la survenance du sinistre rattaché n'est pas rejeté, quel que soit le délai ; un autre
# lien l'est (conjoint : situation sans objet, NA)
r_t8 <- lapply(list(enfant = "enfant", conjoint = "conjoint"), function(l) {
  cb(avec(function(b) {
    b$famille$date_naissance[1L] <- D("2025-01-11"); b$famille$lien[1L] <- l
    if (l != "enfant") b$famille$situation[1L] <- NA
    b
  }))
})
verifier_egal("C90-3, C90-6 (R11, M662, T8 levé) : ME1 né le lendemain de la survenance de SI1 : enfant, pas de D02a ; conjoint, D02a sur famille.date_naissance (ME1)",
              lapply(r_t8, function(r) ligne(r$controles, "D02a", "famille")$identifiants),
              list(enfant = character(0), conjoint = "ME1|2025-02-01"))
# C90-2 (R9 sous H ; spécification `donnees` v1.9, § 9.4, #90) : déclaration de SI1 antérieure à sa
# survenance, à A0 ; sous H, survenance et déclaration tenues pour inconnues dans la vue (NA,
# dates_inconnues_vue()), les autres dates lues ; visibilité inchangée (retenu, parties et
# visibilite_non_determinee identical() avec D02a conserver) ; la ligne est une hypothèse de la
# vue de motif D02a, colonnes de la relation
hyp_d02a <- data.frame(motif = "D02a", referentiel = ns$REFERENTIELS, poste = "tous", valeur = "regle", stringsAsFactors = FALSE)
excl_d02a <- data.frame(motif = "D02a", famille = ns$FAMILLES_CALCUL, action = "conserver", stringsAsFactors = FALSE)
b_r9 <- avec(function(b) { b$sinistres$date_declaration[1L] <- D("2025-01-05"); b })
v_r9 <- list(h = ns$vue_a_date(b_r9, A0, list(hypotheses = hyp_d02a), NULL),
             c = ns$vue_a_date(b_r9, A0, list(exclusions = excl_d02a), NULL))
lire_r9 <- function(v) lapply(c("date_survenance", "date_declaration", "date_instruction"),
                              function(c1) as.character(ns$valeurs_vue(v, "sinistres", c1)[1L]))
verifier_egal("C90-2 (R9 sous H) : survenance et déclaration de SI1 inconnues (NA), instruction lue ; sous conserver, les trois lues ; retenu, parties et visibilite_non_determinee identiques ; hypothèse D02a de colonnes date_survenance et date_declaration",
              list(lire_r9(v_r9$h), lire_r9(v_r9$c), ns$dates_inconnues_vue(v_r9$h, "sinistres", "date_declaration"),
                   identical(v_r9$h$retenu, v_r9$c$retenu), identical(v_r9$h$parties, v_r9$c$parties),
                   identical(v_r9$h$bilan$vue$visibilite_non_determinee, v_r9$c$bilan$vue$visibilite_non_determinee),
                   unique(lapply(v_r9$h$hypotheses, `[[`, "colonnes"))),
              list(list(NA_character_, NA_character_, "2025-02-01"), list("2025-01-10", "2025-01-05", "2025-02-01"), c(TRUE, FALSE),
                   TRUE, TRUE, TRUE, list(c("date_survenance", "date_declaration"))))
# C90-4 (R8 sous H, sans D03a déclaré ; M688) : naissance de AS1 postérieure à ses deux
# survenances ; la naissance est inconnue dans la vue et D03a, qui s'enchaîne, est exigée comme
# pour une ligne de ce défaut (exclusion par famille hors triangle, hypothèse par référentiel),
# sans constat D03a ; déclaré `exclure`, la ligne de assures est exclue
b_r8 <- avec(function(b) { b$assures$date_naissance[1L] <- D("2025-02-01"); b })
r_r8 <- controler_base(b_r8, A, list(hypotheses = hyp_d02a))
dr_r8 <- ligne(r_r8$declarations_requises, "D03a", champ = "motif")
excl_d03a <- data.frame(motif = "D03a", famille = setdiff(ns$FAMILLES_CALCUL, "triangle"), action = "exclure",
                        stringsAsFactors = FALSE)
v_r8 <- ns$vue_a_date(b_r8, A, list(hypotheses = hyp_d02a, exclusions = excl_d03a), NULL)
verifier_egal("C90-4 (R8 sous H) : D02a sur sinistres.date_survenance (SI1, SI2) ; D03a exigée (exclusions : engagement, risque_en_cours, regle_comptable ; hypotheses : deux référentiels ; 1 ligne), sans constat D03a ; D03a exclure : AS1 exclue pour engagement, naissance de AS1 inconnue",
              list(ligne(r_r8$controles, "D02a", "sinistres")$identifiants, paste(dr_r8$rubrique, dr_r8$cle, dr_r8$nombre_lignes),
                   nrow(ligne(r_r8$controles, "D03a")), v_r8$exclu$engagement$assures,
                   format(ns$valeurs_vue(v_r8, "assures", "date_naissance")), nrow(v_r8$bilan$declarations_requises[
                     v_r8$bilan$declarations_requises$motif == "D03a", ])),
              list("SI1;SI2", c("exclusions engagement 1", "exclusions risque_en_cours 1", "exclusions regle_comptable 1",
                                "hypotheses comptes_sociaux 1", "hypotheses solvabilite_2 1"),
                   0L, c(TRUE, FALSE), c(NA, "1960-01-01"), 0L))
# C60b-2 (P18 (b), T2 levé ; S-3 (a), M686) : date d'effet de visibilité manquante, D03i,
# détection exacte, X par famille à tout arrêté ; sous `conserver` à A0, ligne de visibilité non
# déterminée de motif D03i, d'origine « table.colonne », cause (γ) D03i d'une règle V qu'elle
# fait écarter (D11a sur SI1, dont le contrat CT1 n'a pas de date d'effet) ; à l'extraction, ligne
# visible, aucune ligne non déterminée ; aucun manquant_obligatoire, aucune ligne non_implemente
excl_d03i <- function(action) data.frame(motif = "D03i", famille = ns$FAMILLES_CALCUL, action = action, stringsAsFactors = FALSE)
b_c2 <- avec(function(b) { b$contrats$date_effet[1L] <- NA; b })
r_c2 <- lapply(list(sans_a0 = list(A0, NULL), conserver_a0 = list(A0, excl_d03i("conserver")),
                    sans_a = list(A, NULL), conserver_a = list(A, excl_d03i("conserver")), exclure_a = list(A, excl_d03i("exclure"))),
               function(x) cb(b_c2, x[[1L]], declarations = if (is.null(x[[2L]])) NULL else list(exclusions = x[[2L]])))
verifier_egal("C60b-2, contrats.date_effet de CT1 manquante : D03i (exacte) à tout arrêté ; sans déclaration, quatre exclusions requises (X) ; sous conserver à A0, CT1 non déterminée sous D03i (origine contrats.date_effet), D11a sur sinistres écarté, cause D03i ; à l'extraction, ni ligne non déterminée ni refus ; exclusions placées par famille et action",
              list(vapply(r_c2, function(r) paste(ligne(r$controles, "D03i")$table, ligne(r$controles, "D03i")$colonne,
                                                   ligne(r$controles, "D03i")$detection, ligne(r$controles, "D03i")$identifiants), ""),
                   lapply(r_c2[c("sans_a0", "sans_a")], function(r) paste(r$declarations_requises$rubrique, r$declarations_requises$motif,
                                                                         r$declarations_requises$cle, r$declarations_requises$traitements_admis)),
                   nd_de0(r_c2$conserver_a0)[1L], ligne(r_c2$conserver_a0$controles_non_executes, "D11a", "sinistres")$cause,
                   vapply(r_c2[c("sans_a", "conserver_a", "exclure_a")], function(r) nrow(r$vue$visibilite_non_determinee) + nrow(r$refus_tables), 0L),
                   lapply(r_c2[c("conserver_a", "exclure_a")], function(r) unique(paste(r$exclusions$motif, r$exclusions$action))),
                   unique(unlist(lapply(r_c2, function(r) c(r$refus_tables$motif, ligne(r$controles_non_executes, "D03i")$cause))))),
              list(stats::setNames(rep("contrats date_effet exacte CT1", 5L), names(r_c2)),
                   list(sans_a0 = paste("exclusions D03i", ns$FAMILLES_CALCUL, "X"), sans_a = paste("exclusions D03i", ns$FAMILLES_CALCUL, "X")),
                   "contrats NA D03i contrats.date_effet 1 CT1", "D03i", c(sans_a = 0L, conserver_a = 0L, exclure_a = 0L),
                   list(conserver_a = "D03i conserver", exclure_a = "D03i exclure"), character(0)))
verifier_egal("C60b-2 : les quatre colonnes de D03i (contrats et garanties_souscrites.date_effet, prestations.date_reglement, cotisations.date_mouvement) : D03i à A0, ligne non déterminée sous D03i d'origine la colonne ; jamais manquant_obligatoire",
              lapply(list(c("contrats", "date_effet", 2L), c("garanties_souscrites", "date_effet", 2L), c("prestations", "date_reglement", 2L),
                          c("cotisations", "date_mouvement", 1L)), function(x) {
                r <- cb(avec(function(b) { b[[x[1L]]][[x[2L]]][as.integer(x[3L])] <- NA; b }), A0)
                nd <- r$vue$visibilite_non_determinee
                list(ligne(r$controles, "D03i", x[1L], x[2L])$nombre, paste(nd$motif, nd$origine)[nd$table == x[1L]],
                     nrow(refus(r, "manquant_obligatoire", x[1L])))
              }),
              list(list(1L, "D03i contrats.date_effet", 0L), list(1L, "D03i garanties_souscrites.date_effet", 0L),
                   list(1L, "D03i prestations.date_reglement", 0L), list(1L, "D03i cotisations.date_mouvement", 0L)))
# C60b-3 et C60b-5 (T11 levé, M655) : une chaîne faite seulement de blancs (U+0020, U+0009 à
# U+000D) est une chaîne vide (chaine_vide, une anomalie, un code) ; pour une clé, règle de la
# clé manquante (ni D04b ni appariement) ; une valeur qui contient un autre caractère est lue
# telle quelle, blancs compris (classe explicite, jamais [[:space:]] : U+00A0 n'est pas un blanc)
blancs <- c(" ", "\t", "\n", "\v", "\f", "\r", " \t\r\n ")
r_t11 <- cb(avec(function(b) { b$adherents$secteur_activite[1L] <- " "; b }))
verifier("C60b-3, T11 levé : chaîne faite d'un blanc (adherents.secteur_activite = \" \") : chaine_vide (M655)",
         nrow(refus(r_t11, "chaine_vide", "adherents", "secteur_activite")) == 1L)
verifier_egal("C60b-3 : chaque blanc de la classe fermée, seul ou combiné, est chaine_vide ; \"A B\", \" A\", \"\\u00a0\" lus tels quels (aucun refus) ; .chaine_vide() hors du type character : faux",
              list(vapply(blancs, function(x) {
                     r <- cb(avec(function(b) { b$adherents$secteur_activite[1L] <- x; b }))
                     paste(r$refus_tables$motif, collapse = ";")
                   }, "", USE.NAMES = FALSE),
                   vapply(c("A B", " A", "\u00a0"), function(x) {
                     nrow(cb(avec(function(b) { b$adherents$secteur_activite[1L] <- x; b }))$refus_tables)
                   }, 0L, USE.NAMES = FALSE),
                   ns$.chaine_vide(c(1, NA)), ns$.chaine_vide(c(" ", NA, "", "x y", "\u00a0"))),
              list(rep("chaine_vide", length(blancs)), c(0L, 0L, 0L), c(FALSE, FALSE), c(TRUE, FALSE, TRUE, FALSE, FALSE)))
r_cle <- cb(avec(function(b) { b$evenements$id_dossier[2L] <- " "; b }))
verifier_egal("C60b-3, clé \" \" : règle de la clé manquante (evenements.id_dossier de EV2 : chaine_vide seul, ni D04b ni appariement) ; cle_renseignee() et apparier_cles() : un blanc ne s'apparie à rien",
              list(paste(r_cle$refus_tables$motif, r_cle$refus_tables$table, r_cle$refus_tables$colonne),
                   nrow(ligne(r_cle$controles, "D04b", "evenements")),
                   ns$cle_renseignee(c(" ", "\t", "", NA, "A B")), ns$apparier_cles(c(" ", "", "\t", "x"), c("x", " ", "", "\t"))),
              list("chaine_vide evenements id_dossier", 0L, c(FALSE, FALSE, FALSE, FALSE, TRUE), c(NA, NA, NA, 1L)))
# C60b-4 et C60b-5 (T12 levé, M656) : collège qui contient un blanc, « ; » ou « = » : hors_domaine ;
# collège fait seulement de blancs : chaine_vide seul
r_t12 <- cb(avec(function(b) { b$garanties_souscrites$college[2L] <- "A B"; b }))
verifier("C60b-4, T12 levé : collège « A B » (blanc intérieur) : hors_domaine (M656)",
         nrow(refus(r_t12, "hors_domaine", "garanties_souscrites", "college")) == 1L)
verifier_egal("C60b-4 : collèges \"A B\", \"A;B\", \"A=B\", \"A\\tB\" : hors_domaine (GS2) ; \" \" : chaine_vide seul ; \"cadres\" : aucun refus",
              lapply(c("A B", "A;B", "A=B", "A\tB", " ", "cadres"), function(x) {
                r <- cb(avec(function(b) { b$garanties_souscrites$college[2L] <- x; b }))
                paste(r$refus_tables$motif, r$refus_tables$colonne, r$refus_tables$identifiants)
              }),
              list("hors_domaine college GS2", "hors_domaine college GS2", "hors_domaine college GS2", "hors_domaine college GS2",
                   "chaine_vide college GS2", character(0)))
# #83 (spécification `donnees` v1.9, § 9.3 ; dictionnaire 1.6, § 6, règle 1, et § 9, D02b et D10b ;
# T4, T5, T6 levés, § 9.8). C83-3 : affiliation saisie au plus A0 d'un contrat d'effet postérieur
# à A0 : parente_posterieure (S, colonne NA), ligne masquée ; les versions du contrat aussi ; à
# l'extraction (vue totale), aucun constat ni ligne de controles_non_executes
b_c83_3 <- avec(function(b) { b$contrats$date_effet[1L] <- D("2025-08-01"); b })
pp_de <- function(r) {
  co <- ligne(r$controles, "parente_posterieure")
  list(paste(co$table, co$colonne, co$detection, co$identifiants), nrow(ligne(r$signalements, "parente_posterieure")),
       nrow(ligne(r$controles_non_executes, "parente_posterieure")))
}
v_c83_3 <- ns$vue_a_date(b_c83_3, A0, NULL, NULL)
verifier_egal("C83-3 : CT1 d'effet au 2025-08-01, à A0 : parente_posterieure sur garanties_souscrites (GS1;GS2;GS3) et affiliations (AF1), exacte, colonne NA, signalés ; lignes masquées (hors de la vue, hors de visibilite_non_determinee ; GS4, de CT2, retenue) ; à l'extraction : rien",
              list(pp_de(sans_requises_hors_constat(v_c83_3$bilan)), v_c83_3$retenu$affiliations, v_c83_3$retenu$garanties_souscrites,
                   nrow(v_c83_3$bilan$vue$visibilite_non_determinee), pp_de(cb(b_c83_3, A))),
              list(list(c("garanties_souscrites NA exacte GS1;GS2;GS3", "affiliations NA exacte AF1"), 2L, 0L), FALSE, c(FALSE, FALSE, FALSE, TRUE), 0L,
                   list(character(0), 0L, 0L)))
verifier_egal("C83-3 : traitement S de parente_posterieure (controles.csv, P17) ; T4 levé : aucune rangée parente_posterieure dans CONTROLES_NON_IMPLEMENTES ; base de référence à A0 : aucun constat",
              list(ns$.traitement_code_controle(d, "parente_posterieure"), sum(ns$CONTROLES_NON_IMPLEMENTES$code == "parente_posterieure"),
                   pp_de(cb(base_ref, A0))),
              list("S", 0L, list(character(0), 0L, 0L)))
# Exception (1) de la règle 1 : GS1 d'effet au 2025-08-01 (> A0) ; DO1 (ouvert le 2025-01-22, SI1
# visible) reste dans la vue, ses filles aussi (BE1) ; D10b (S + X) détecté sur DO1, exclusions
# requises pour les quatre familles ; la garantie reste invisible ; la cotisation CO1 portée au
# 2025-01-05, masquée par GS1, est signalée parente_posterieure
b_c83_e <- avec(function(b) { b$garanties_souscrites$date_effet[1L] <- D("2025-08-01"); b$cotisations$date_mouvement[1L] <- D("2025-01-05"); b })
excl_d10b <- function(action) data.frame(motif = "D10b", famille = ns$FAMILLES_CALCUL, action = action, stringsAsFactors = FALSE)
v_e <- lapply(list(sans = NULL, conserver = excl_d10b("conserver"), exclure = excl_d10b(c("exclure", "conserver", "conserver", "conserver"))),
              function(x) ns$vue_a_date(b_c83_e, A0, if (is.null(x)) NULL else list(exclusions = x), NULL))
verifier_egal("exception (1) de la règle 1, à A0 : DO1 et BE1 retenus, GS1 non retenue ; D10b S et X sur DO1 ; exclusions D10b requises (X) pour les quatre familles ; parente_posterieure sur cotisations (CO1)",
              list(v_e$sans$retenu$dossiers, v_e$sans$retenu$beneficiaires, v_e$sans$retenu$garanties_souscrites[1L],
                   paste(ligne(v_e$sans$bilan$controles, "D10b")$identifiants), ligne(v_e$sans$bilan$signalements, "D10b")$identifiants,
                   with(ligne(v_e$sans$bilan$declarations_requises, "D10b", champ = "motif"), paste(rubrique, cle, traitements_admis)),
                   pp_de(v_e$sans$bilan)[[1L]]),
              list(c(TRUE, TRUE, TRUE), TRUE, FALSE, c("DO1", "DO1"), "DO1", paste("exclusions", ns$FAMILLES_CALCUL, "X"),
                   "cotisations NA exacte CO1"))
verifier_egal("exception (1), dossiers_garantie_invisible() : DO1 sous conserver (et sans déclaration) ; rien sous exclure pour engagement (dossier exclu, enjeu) ; DO1 pour risque_en_cours, qui le conserve ; à l'extraction, rien (vue totale)",
              list(ns$dossiers_garantie_invisible(v_e$sans, "engagement"), ns$dossiers_garantie_invisible(v_e$conserver, "engagement"),
                   ns$dossiers_garantie_invisible(v_e$exclure, "engagement"), ns$dossiers_garantie_invisible(v_e$exclure, "risque_en_cours"),
                   ns$dossiers_garantie_invisible(ns$vue_a_date(b_c83_e, A, list(exclusions = excl_d10b("conserver")), NULL), "engagement")),
              list("DO1", "DO1", character(0), "DO1", character(0)))
verifier_egal("exception (1) : seul lien retiré de la règle 1, dossiers.id_garantie_souscrite (.liens_regle1(), lue aussi par l'hypothèse de D03g, M705 : C83-6) ; la cascade des exclusions garde .liens_visibilite()",
              { l1 <- ns$.liens_visibilite(d); l2 <- ns$.liens_regle1(d)
                list(setdiff(paste(l1$table, l1$colonne), paste(l2$table, l2$colonne)), nrow(l1) - nrow(l2)) },
              list("dossiers id_garantie_souscrite", 1L))
verifier("exception (1) : une erreur interne de dossiers_garantie_invisible() pour une famille hors FAMILLES_CALCUL ; aucun calcul de la garantie invisible (valeurs_vue() la masque)",
         identical(motif_de(ns$dossiers_garantie_invisible(v_e$sans, "toutes")), "autre") &&
           is.na(ns$valeurs_vue(v_e$sans, "garanties_souscrites", "code_garantie")[1L]))
# C83-4 : D02b étendu à prestations : PR1 saisie avant l'ouverture de DO3, PR3 réglée avant la
# saisie de RE1 ; S à l'extraction ; avant, visibilité non déterminée sous D02b (hypothèse requise)
b_c83_4 <- avec(function(b) { b$prestations$date_saisie[1L] <- D("2024-03-01"); b$prestations$date_reglement[3L] <- D("2025-01-15"); b })
r_c83_4 <- list(a = cb(b_c83_4, A), a0 = cb(b_c83_4, A0))
verifier_egal("C83-4 : D02b sur prestations : date_saisie (PR1, avant l'ouverture de DO3) et date_reglement (PR3, avant la saisie de RE1), exacte ; signalés à l'extraction ; à A0, PR1;PR3 non déterminées sous D02b, hypothèse D02b requise ; T5 levé",
              list(lapply(r_c83_4, function(r) with(ligne(r$controles, "D02b", "prestations"), paste(colonne, detection, identifiants))),
                   nrow(ligne(r_c83_4$a$signalements, "D02b", "prestations")),
                   with(r_c83_4$a0$vue$visibilite_non_determinee, paste(table, colonne, motif, identifiants)),
                   unique(ligne(r_c83_4$a0$declarations_requises, "D02b", champ = "motif")$rubrique),
                   sum(ns$CONTROLES_NON_IMPLEMENTES$code == "D02b")),
              list(list(a = c("date_reglement exacte PR3", "date_saisie exacte PR1"), a0 = c("date_reglement exacte PR3", "date_saisie exacte PR1")),
                   2L, "prestations NA D02b PR1;PR3", "hypotheses", 0L))
# C83-4, les deux autres paires : PR2 réglée (2025-01-21) avant l'ouverture de DO1 (2025-01-22),
# sans rente ; PR3 saisie (2025-02-01) avant la saisie de RE1 (2025-02-02), après l'ouverture de
# DO2 (avancée au 2025-01-25) : seules les paires (date_reglement, dossiers) et (date_saisie,
# rentes) les détectent
b_c83_4b <- avec(function(b) { b$prestations$date_reglement[2L] <- D("2025-01-21"); b$dossiers$date_ouverture[2L] <- D("2025-01-25")
  b$prestations$date_saisie[3L] <- D("2025-02-01"); b })
verifier_egal("C83-4 : D02b sur prestations, paires date_reglement -> dossiers (PR2, avant l'ouverture de DO1) et date_saisie -> rentes (PR3, avant la saisie de RE1), exacte, à l'extraction et à A0 ; à A0, PR2;PR3 non déterminées sous D02b",
              list(lapply(list(A, A0), function(a) with(ligne(cb(b_c83_4b, a)$controles, "D02b"), paste(table, colonne, detection, identifiants))),
                   with(cb(b_c83_4b, A0)$vue$visibilite_non_determinee, paste(table, colonne, motif, identifiants))),
              list(list(c("prestations date_reglement exacte PR2", "prestations date_saisie exacte PR3"),
                        c("prestations date_reglement exacte PR2", "prestations date_saisie exacte PR3")),
                   "prestations NA D02b PR2;PR3"))
verifier_egal("C83-4, témoin : base de référence, aucune prestation saisie ou réglée avant sa parente : aucun D02b sur prestations, à l'extraction et à A0",
              lapply(list(A, A0), function(a) nrow(ligne(cb(base_ref, a)$controles, "D02b", "prestations"))), list(0L, 0L))
# C83-5 : garantie en double à contrats divergents (GS2 sous CT1 et sous CT2) : D10b non exécuté,
# cause D01a (lecture par .joindre3(), M663 ; cas latent : refus D01a de portée table), aucune
# détection, à l'extraction et à A0
b_c83_5 <- avec(function(b) { g <- b$garanties_souscrites; x <- g[2L, ]; x$id_contrat <- "CT2"; b$garanties_souscrites <- rbind(g, x); b })
verifier_egal("C83-5 : GS2 en double (CT1, CT2) : D10b non exécuté, cause D01a, non détecté (à l'extraction et à A0)",
              lapply(list(A, A0), function(a) { r <- cb(b_c83_5, a)
                list(ligne(r$controles_non_executes, "D10b", "dossiers")$cause, nrow(ligne(r$controles, "D10b"))) }),
              list(list("D01a", 0L), list("D01a", 0L)))
# C83-9 (spécification `donnees` v1.9, § 9.3, bloc « Erratum 1.9.2 », (vi) ; M185, M213) :
# garanties_souscrites.date_effet de type character, à A0, sans déclaration : la vue de dossiers
# ne lit plus cette colonne (.liens_regle1()) ; les règles sur dossiers qui ne la lisent pas comme
# valeur prennent refus_induit (D07b : declaration_absente) au lieu de type_incompatible ; celles
# qui la lisent (D07c, D10c, D10b) gardent type_incompatible ; D11b (écrit à #81, non_implemente
# auparavant) ne la lit pas comme valeur (le sous-cas du maintien, qui la lit, suit la lecture
# grossière, décision du mainteneur du 19/11/2026) : refus_induit
r_c83_9 <- cb(avec(function(b) { b$garanties_souscrites$date_effet <- as.character(b$garanties_souscrites$date_effet); b }), A0)
verifier_egal("C83-9, (vi) : date_effet de garanties_souscrites type_incompatible, à A0 : causes des règles sur dossiers (D01b, D07a refus_induit ; D07b declaration_absente ; D07c, D10c, D10b type_incompatible ; D11b, D02b, D03g refus_induit) ; garanties_souscrites vue_empechee, dossiers refus_induit",
              list(with(r_c83_9$controles_non_executes[r_c83_9$controles_non_executes$table == "dossiers", ], paste(code, colonne, cause)),
                   with(r_c83_9$refus_tables[r_c83_9$refus_tables$table %in% c("garanties_souscrites", "dossiers"), ], paste(table, motif))),
              list(c("D01b NA refus_induit", "D07a NA refus_induit", "D07b NA declaration_absente", "D07c NA type_incompatible",
                     "D10c NA type_incompatible", "D10b id_garantie_souscrite type_incompatible",
                     "D11b id_garantie_souscrite refus_induit", "D02b date_ouverture refus_induit", "D03g date_ouverture refus_induit"),
                   c("garanties_souscrites vue_empechee", "garanties_souscrites type_incompatible", "dossiers refus_induit")))
# C83-10 (§ 9.3, bloc « Erratum 1.9.2 », (vii)) : la garde ne filtre pas sur le code extrait de la
# garantie : GS2 (incapacite) d'effet au 2025-08-01, à A0, D10b conserver : DO3 rendu par
# dossiers_garantie_invisible() pour engagement (qui arrête alors P1 et P2 de deces), DO3 hors de
# etats_a_date() de deces (garantie lue par la vue)
v_c83_10 <- ns$vue_a_date(avec(function(b) { b$garanties_souscrites$date_effet[2L] <- D("2025-08-01"); b }), A0,
                          list(exclusions = excl_d10b("conserver")), NULL)
verifier_egal("C83-10, (vii) : GS2 (incapacite) invisible à A0 : dossiers_garantie_invisible(engagement) rend DO3 ; etats_a_date(deces, engagement) rend DO1 ; GS2 non retenue, DO3 retenu",
              list(ns$dossiers_garantie_invisible(v_c83_10, "engagement"), as.character(ns$etats_a_date(v_c83_10, "deces", "engagement")$id_dossier),
                   v_c83_10$retenu$garanties_souscrites[2L], v_c83_10$retenu$dossiers[3L]),
              list("DO3", "DO1", FALSE, TRUE))
# C83-11 (§ 9.3, bloc « Erratum 1.9.2 », (iii) ; #125) : D07c lit age_limite dans les paramètres
# de la vue, masqués avec leur garantie : GS3 d'effet au 2025-08-01, à A0 : (D07c, rentes, NA)
# non exécuté, cause parametre_non_defini ; D10b (S et X) sur DO2 ; base de référence : rien
conv_c83_11 <- list(limite_age = list(regle = "atteinte", age = "revolu"))
r_c83_11 <- lapply(list(gs3 = avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-08-01"); b }), ref = base_ref),
                   function(b) cb(b, A0, NULL, conv_c83_11))
verifier_egal("C83-11, (iii) : GS3 d'effet au 2025-08-01, à A0 : D07c sur rentes non exécuté (parametre_non_defini), D10b sur DO2 ; base de référence : ni l'un ni l'autre",
              lapply(r_c83_11, function(r) list(with(ligne(r$controles_non_executes, "D07c"), paste(table, colonne, cause)),
                                                ligne(r$controles, "D10b")$identifiants)),
              list(gs3 = list("rentes NA parametre_non_defini", c("DO2", "DO2")), ref = list(character(0), character(0))))
# parente_posterieure à trois valeurs (§ 9.3 (2)) : ligne de visibilité propre ou d'ascendance non
# déterminée qui pourrait être signalée : écartée, cause (γ)
k_pp <- lapply(list(
  ct_d03i = function(b) { b$contrats$date_effet[1L] <- NA; b },
  af_d03g = function(b) { b$contrats$date_effet[1L] <- D("2025-08-01"); b$affiliations$date_saisie[1L] <- NA; b },
  af_d03g_ct_visible = function(b) { b$affiliations$date_saisie[1L] <- NA; b },
  co_d03i = function(b) { b$garanties_souscrites$date_effet[1L] <- D("2025-08-01"); b$cotisations$date_mouvement[1L] <- NA; b }),
  function(f) { r <- cb(avec(f), A0)
    ne <- ligne(r$controles_non_executes, "parente_posterieure")
    list(pp_de(r)[[1L]], paste(ne$table, ne$cause)) })
verifier_egal("parente_posterieure, Kleene, à A0 : CT1 d'effet manquant (D03i) : GS1 à GS3 et AF1 écartées, cause D03i (ascendante, .cause_nd()) ; AF1 sans saisie (D03g, sans déclaration) sous CT1 d'effet > A0 : écartée, declaration_absente (versions signalées) ; AF1 sans saisie sous CT1 visible : rien ; CO1 sans date de mouvement (D03i) sous GS1 d'effet > A0 : écartée, D03i",
              k_pp,
              list(ct_d03i = list(character(0), c("garanties_souscrites D03i", "affiliations D03i")),
                   af_d03g = list("garanties_souscrites NA exacte GS1;GS2;GS3", "affiliations declaration_absente"),
                   af_d03g_ct_visible = list(character(0), character(0)),
                   co_d03i = list(character(0), "cotisations D03i")))
r <- controler_base(base_ref, A, conventions = NULL)
verifier_egal("sans conventions : D02c (âge) et D07c non exécutés, cause declaration_absente, colonne NA ; D07a et D07b écrits : aucune ligne D07 sur evenements",
              list(ligne(r$controles_non_executes, "D02c", NULL, NA)$table, unique(ligne(r$controles_non_executes, "D02c", NULL)$cause),
                   c(ligne(r$controles_non_executes, "D07c", "rentes", NA)$cause, ligne(r$controles_non_executes, "D07c", "dossiers", NA)$cause),
                   ligne(r$controles_non_executes, c("D07", "D07a", "D07b", "D07c"), "evenements", NA)$cause),
              list(c("assures", "famille", "designations", "ayants_droit_sante"), "declaration_absente",
                   rep("declaration_absente", 2L), character(0)))
# conventions$limite_age conditionnée (spécification de B2, § 6.3, niveau 1) : exigée seulement
# s'il existe une ligne candidate de D07 (c) dans la vue (rente d'une garantie rente_education,
# dossier double_effet, retenus ou de visibilité non déterminée ; jointure illisible : candidate)
# Lignes (D07c, rentes|dossiers) de toute cause (declaration_absente, ou une cause directe qui
# l'emporte, spécification `donnees` v1.9.1, § 9.6, point (3)) et clés requises de D07c.
d07_exige <- function(r) {
  ne <- r$controles_non_executes
  ne <- ne[ne$code == "D07c" & ne$table %in% c("rentes", "dossiers"), , drop = FALSE]
  list(sort(paste(ne$table, ne$cause)), r$declarations_requises$cle[r$declarations_requises$motif == "D07c"])
}
exige_d07 <- list(c("dossiers declaration_absente", "rentes declaration_absente"), c("limite_age$age", "limite_age$regle"))
rente_nd <- avec(function(b) { b$rentes$date_saisie <- D(NA); b })   # RE1 non déterminée à A0 (manquant_obligatoire)
illisible_d07 <- avec(function(b) { b$garanties_souscrites$code_garantie[3L] <- "rente_conjoint"; b$rentes$id_dossier <- 2L; b })
# seuil de D07 (b) fourni : (b) demande d07b_mois pour une unité en service (spécification
# `donnees` v1.6, § 8.2), hors de l'objet de ces tests
verifier_egal("limite_age conditionnée (§ 6.3) : sans ligne candidate (RE1 d'une garantie rente_conjoint), aucune ligne D07 declaration_absente ni déclaration requise, aux deux arrêtés ; témoin base de référence (RE1 rente_education) : exigée",
              list(d07_exige(controler_base(sans_candidat, A, s07)), d07_exige(controler_base(sans_candidat, A0, s07)),
                   d07_exige(controler_base(base_ref, A, s07))),
              list(list(character(0), character(0)), list(character(0), character(0)), exige_d07))
# dossier double_effet (GS1) : exigée ; GS1 et GS3 changés de code portent des refus de colonnes
# que D07c lit (prolongation_handicap manquante sur GS1, présente sur GS3 : manquant_obligatoire
# et hors_domaine, refus de valeur ; parametres refusée en portée table, parametres.parametre
# hors_domaine) : depuis G3c (#105, lot V ; erratum E-15 (f)), le site sans `f` est en mode kleene
# et ne reçoit plus que les causes de forme ou de portée table : hors_domaine (parametres, portée
# table) l'emporte sur declaration_absente (v1.9.1, point (3)) ; avant (mode bloquee) : la cause
# directe la plus petite, manquant_obligatoire, refus de valeur
verifier_egal("limite_age conditionnée (§ 6.3) : candidate de visibilité non déterminée (RE1 sans date de saisie, A0) : exigée ; dossier double_effet : exigée, cause de portée table hors_domaine avant declaration_absente (refus de valeur sans effet, E-15 (f))",
              list(d07_exige(controler_base(rente_nd, A0, s07)),
                   d07_exige(controler_base(avec(function(b) {
                     b$garanties_souscrites$code_garantie[3L] <- "rente_conjoint"
                     b$garanties_souscrites$code_garantie[1L] <- "double_effet"; b }), A, s07))),
              list(exige_d07, list(c("dossiers hors_domaine", "rentes hors_domaine"), exige_d07[[2L]])))
# jointure illisible (rentes.id_dossier en entier) : candidate (déclaration exigée) ; sans
# déclaration, D07b et D07c reçoivent aussi les causes candidates de la règle bloquée de leur
# branche déclarée, et la cause directe (rang 3) l'emporte sur declaration_absente (rang 6)
# (spécification `donnees` v1.9.1, § 9.6, point (3), critère C-D07-1) : (D07c, rentes) et
# (D07b, rentes) type_incompatible ; (D07c, dossiers) hors_domaine
# (garanties_souscrites.prolongation_handicap, colonne lue par la règle, non par la sonde) ;
# declarations_requises inchangé (D07c, D07b et D02c toujours requis)
ne_d07 <- function(r, code, table) ligne(r$controles_non_executes, code, table, NA)$cause
r_ill <- controler_base(illisible_d07, A)
r_ill_s07 <- controler_base(illisible_d07, A, s07)
verifier_egal("C-D07-1 : base illisible_d07 sans déclaration : (D07c, rentes) et (D07b, rentes) type_incompatible, (D07c, dossiers) hors_domaine ; limite_age$age, limite_age$regle (D07c) et d07b_mois (D07b) restent requis ; avec d07b_mois : D07c inchangé, D07b non requis",
              list(ne_d07(r_ill, "D07c", "rentes"), ne_d07(r_ill, "D07b", "rentes"), ne_d07(r_ill, "D07c", "dossiers"),
                   sort(r_ill$declarations_requises$cle[r_ill$declarations_requises$motif %in% c("D07b", "D07c")]),
                   ne_d07(r_ill_s07, "D07c", "rentes"), ne_d07(r_ill_s07, "D07c", "dossiers"),
                   sort(r_ill_s07$declarations_requises$cle[r_ill_s07$declarations_requises$motif %in% c("D07b", "D07c")])),
              list("type_incompatible", "type_incompatible", "hors_domaine", c("d07b_mois", "limite_age$age", "limite_age$regle"),
                   "type_incompatible", "hors_domaine", c("limite_age$age", "limite_age$regle")))
# C-D07-2 (spécification `donnees` v1.9.1, § 9.6, point (3)) : sans déclaration, la cause d'une
# clé (D07b|D07c, t, NA) est la plus petite, dans l'ordre (rang, position), entre
# declaration_absente et la cause de blocage de la même clé avec déclaration (d07b_mois et
# conventions$limite_age fournies). Arrêté égal à l'extraction (vue totale) : aucune ligne n'y
# est écartée pour un verdict inconnu (cause (γ)), et une cause de rang 3 ou 7 avec déclaration
# est donc celle d'une règle bloquée ; une cause d'un autre rang (parametre_non_defini : règle
# exécutée) n'en est pas une. Bases : référence, jointure illisible, double effet à refus,
# colonnes illisibles propres à D07b (prestations.date_reglement) et à D07c
# (famille.date_naissance), colonne illisible lue par les deux (evenements.date_effet), table
# rentes refusée en portée table (clé primaire en double, D01a), table sinistres refusée en
# portée table (D01a ; refus_induit, rang 7, sur les tables qui la visent : declaration_absente
# l'emporte).
cv_d07 <- list(limite_age = list(regle = "atteinte", age = "revolu"))
c_d07_2 <- function(b) {
  ne0 <- controler_base(b, A)$controles_non_executes
  ne1 <- controler_base(b, A, s07, cv_d07)$controles_non_executes
  ne0 <- ne0[ne0$code %in% c("D07b", "D07c") & is.na(ne0$colonne), , drop = FALSE]
  ne1 <- ne1[ne1$code %in% c("D07b", "D07c") & is.na(ne1$colonne), , drop = FALSE]
  c1 <- ne1$cause[match(paste(ne0$code, ne0$table), paste(ne1$code, ne1$table))]
  bloc <- vapply(c1, function(x) !is.na(x) && ns$.cle_causes(x, d)$rang %in% c(3L, 7L), NA)
  attendu <- vapply(seq_along(c1), function(i) ns$.cause_retenue(c("declaration_absente", if (bloc[i]) c1[i]), d), "")
  c(cles = nrow(ne0), conformes = sum(ne0$cause == attendu), directes = sum(ne0$cause != "declaration_absente"))
}
en_texte07 <- function(t, c1) avec(function(b) { b[[t]][[c1]] <- as.character(b[[t]][[c1]]); b })
bases_d07_2 <- list(
  reference = base_ref, illisible = illisible_d07,
  double_effet = avec(function(b) {
    b$garanties_souscrites$code_garantie[3L] <- "rente_conjoint"
    b$garanties_souscrites$code_garantie[1L] <- "double_effet"; b }),
  reglement_texte = en_texte07("prestations", "date_reglement"), naissance_texte = en_texte07("famille", "date_naissance"),
  effet_texte = en_texte07("evenements", "date_effet"),
  rente_double = avec(function(b) { b$rentes <- b$rentes[c(1L, 1L), , drop = FALSE]; b }),
  sinistre_double = avec(function(b) { b$sinistres <- b$sinistres[c(1L, seq_len(nrow(b$sinistres))), , drop = FALSE]; b }))
m_d07_2 <- vapply(bases_d07_2, c_d07_2, c(cles = 0L, conformes = 0L, directes = 0L))
verifier("C-D07-2 : huit bases, arrêté égal à l'extraction : chaque clé D07b ou D07c sans déclaration porte la plus petite cause entre declaration_absente et la cause de blocage avec déclaration ; une cause directe au moins sur la jointure illisible, le double effet et les colonnes propres à D07b et à D07c",
         all(m_d07_2["cles", ] > 0L) && all(m_d07_2["conformes", ] == m_d07_2["cles", ]) &&
           all(m_d07_2["directes", c("illisible", "double_effet", "reglement_texte", "naissance_texte")] > 0L) &&
           m_d07_2["directes", "reference"] == 0L)
verifier("limite_age conditionnée (§ 6.3) : ligne candidate invisible de façon déterminée (RE1 saisie après A0) : aucune exigence",
         identical(d07_exige(controler_base(avec(function(b) { b$rentes$date_saisie <- D("2025-09-01"); b }), A0, s07)),
                   list(character(0), character(0))))
verifier_egal("vue : date d'arrêté et date d'extraction", r0$vue[c("date_arrete", "date_extraction")],
              list(date_arrete = A, date_extraction = A))
verifier("la base n'est pas modifiée (aucune correction silencieuse)", {
  b <- base_ref; b$prestations$montant[1L] <- -5; avant <- b; cb(b); identical(b, avant)
})

section("donnees : refus d'appel (M143, M147, M153)")
verifier_egal("arrete absent : plan_incomplet", motif_de(controler_base(base_ref)), "plan_incomplet")
for (cas in list(list("chaîne", "2026-12-31"), list("deux dates", as.Date(c("2026-12-31", "2026-12-30"))),
                 list("NA", as.Date(NA)), list("Date stockée en entier", structure(20818L, class = "Date")),
                 list("POSIXct", as.POSIXct("2026-12-31", tz = "UTC")))) {
  verifier_egal(paste0("arrete mal formé (", cas[[1L]], ") : plan_invalide"), motif_de(cb(base_ref, cas[[2L]])), "plan_invalide")
}
verifier_egal("arrete postérieur à l'extraction : arrete_posterieur_extraction",
              motif_de(cb(base_ref, as.Date("2027-01-01"))), "arrete_posterieur_extraction")
verifier_egal("arrete égal à l'extraction : admis", motif_de(cb(base_ref, A)), "aucun")
verifier_egal("donnees qui n'est pas une liste : liste_invalide", motif_de(cb(base_ref$contrats)), "liste_invalide")
verifier_egal("tables sans nom : liste_invalide", motif_de(cb(unname(base_ref))), "liste_invalide")
verifier_egal("table inconnue : liste_invalide", motif_de(cb(c(base_ref, list(sinistre = base_ref$sinistres)))),
              "liste_invalide")
verifier_egal("table qui n'est pas un data.frame : liste_invalide",
              motif_de(cb(avec(function(b) { b$adherents <- as.list(b$adherents); b }))), "liste_invalide")
verifier_egal("noms de colonnes en double : liste_invalide",
              motif_de(cb(avec(function(b) { names(b$adherents)[2L] <- "id_adherent"; b }))), "liste_invalide")
e <- refus_de(cb(avec(function(b) { b$dossiers <- NULL; b })))
verifier("table obligatoire absente : table_base_absente, table nommée",
         !is.null(e) && e$motif == "table_base_absente" && e$table == "dossiers")
verifier_egal("extraction absente : table_base_absente", motif_de(cb(avec(function(b) { b$extraction <- NULL; b }))),
              "table_base_absente")
alt_ext <- function(f) cb(avec(function(b) { b$extraction <- f(b$extraction); b }))
verifier_egal("extraction d'une autre version : extraction_invalide",
              motif_de(alt_ext(function(x) { x$version_dictionnaire <- "1.4"; x })), "extraction_invalide")
verifier_egal("extraction de deux lignes : extraction_invalide", motif_de(alt_ext(function(x) rbind(x, x))),
              "extraction_invalide")
verifier_egal("extraction, colonne inconnue : colonne_inconnue", motif_de(alt_ext(function(x) { x$autre <- 1; x })),
              "colonne_inconnue")
verifier_egal("extraction, colonne absente : colonne_absente", motif_de(alt_ext(function(x) { x$devise <- NULL; x })),
              "colonne_absente")
verifier_egal("extraction, type incompatible : type_incompatible",
              motif_de(alt_ext(function(x) { x$date_extraction <- "2026-12-31"; x })), "type_incompatible")
verifier_egal("extraction, devise hors domaine : extraction_invalide",
              motif_de(alt_ext(function(x) { x$devise <- "USD"; x })), "extraction_invalide")
verifier_egal("extraction, date manquante : extraction_invalide",
              motif_de(alt_ext(function(x) { x$debut_historique <- as.Date(NA); x })), "extraction_invalide")
verifier_egal("extraction, début d'historique après l'extraction : extraction_invalide",
              motif_de(alt_ext(function(x) { x$debut_historique <- as.Date("2027-01-01"); x })), "extraction_invalide")
for (cas in list(list("age hors liste", list(age = "exact")), list("entrée inconnue", list(ages = "revolu")),
                 list("limite_age sans age", list(limite_age = list(regle = "atteinte"))),
                 list("limite_age$regle hors liste", list(limite_age = list(regle = "avant", age = "revolu"))),
                 list("limite_age$age naissance_31_decembre (M154)",
                      list(limite_age = list(regle = "atteinte", age = "naissance_31_decembre"))),
                 list("limite_age$age plus_proche", list(limite_age = list(regle = "depassement", age = "plus_proche"))),
                 list("non nommée", list("revolu")), list("chaîne", "revolu"))) {
  verifier_egal(paste0("conventions : ", cas[[1L]], " : plan_invalide"),
                motif_de(cb(base_ref, conventions = cas[[2L]])), "plan_invalide")
}
for (convention in c("revolu", "millesime", "plus_proche", "naissance_31_decembre")) {
  verifier_egal(paste0("conventions$age = ", convention, " : admise"),
                motif_de(cb(base_ref, conventions = list(age = convention))), "aucun")
}
verifier_egal("conventions$limite_age (depassement, millesime) : admise",
              motif_de(cb(base_ref, conventions = list(limite_age = list(regle = "depassement", age = "millesime")))),
              "aucun")
verifier_egal("declarations, rubrique inconnue : plan_invalide",
              motif_de(cb(base_ref, declarations = list(exclusion = list()))), "plan_invalide")

section("donnees : règle B, forme (constater_forme(), M143)")
r <- cb(avec(function(b) { b$adherents$autre <- 1; b }))
x <- refus(r, "colonne_inconnue", "adherents", "autre")
verifier("colonne inconnue : refus de la table (portée table, colonne d'origine nommée), toutes les lignes",
         nrow(x) == 1L && x$portee == "table" && x$nombre == 1L && x$identifiants == "AD1")
verifier("colonne inconnue d'adherents : refus induit de contrats, origine adherents",
         nrow(refus(r, "refus_induit", "contrats", NA)) == 1L && refus(r, "refus_induit", "contrats", NA)$origine == "adherents")
r <- cb(avec(function(b) { b$contrats$gestionnaire <- NULL; b }))
verifier("colonne O absente : colonne_absente, portée table",
         nrow(refus(r, "colonne_absente", "contrats", "gestionnaire")) == 1L &&
           refus(r, "colonne_absente", "contrats", "gestionnaire")$portee == "table")
verifier_egal("colonne F absente : sans effet", nrow(cb(avec(function(b) { b$contrats$date_fin <- NULL; b }))$controles), 0L)
r <- cb(avec(function(b) { b$sinistres$date_survenance <- as.character(b$sinistres$date_survenance); b }))
x <- refus(r, "type_incompatible", "sinistres", "date_survenance")
verifier("type incompatible sur une colonne ordinaire : portée colonne, aucun refus induit",
         nrow(x) == 1L && x$portee == "colonne" && x$nombre == 2L && !any(r$refus_tables$motif == "refus_induit"))
nx <- r$controles_non_executes[r$controles_non_executes$table == "sinistres", ]
verifier("contrôles d'une colonne refusée pour son type : non exécutés, cause type_incompatible (D02c, manquant)",
         all(c("D02c", "manquant_obligatoire") %in%
               nx$code[nx$colonne %in% "date_survenance" & nx$cause == "type_incompatible"]) &&
           all(nx$cause %in% c("type_incompatible", "non_implemente")))
verifier("un contrôle non exécuté n'est pas dans controles",
         !any(r$controles$code == "D02c" & r$controles$table == "sinistres"))
r <- cb(avec(function(b) { b$sinistres$id_sinistre <- factor(b$sinistres$id_sinistre); b }))
verifier("type incompatible sur une clé primaire : portée table et refus induits (dossiers, evenements, famille, victimes)",
         refus(r, "type_incompatible", "sinistres", "id_sinistre")$portee == "table" &&
           all(c("famille", "dossiers", "evenements", "victimes") %in% refus(r, "refus_induit", NULL)$table))
verifier("clé étrangère vers une clé mal typée : D04b non exécuté, cause type_incompatible",
         nrow(ligne(r$controles_non_executes, "D04b", "dossiers", "id_sinistre")) == 1L &&
           ligne(r$controles_non_executes, "D04b", "dossiers", "id_sinistre")$cause == "type_incompatible")
r <- cb(avec(function(b) { b$prestations$date_reglement <- structure(as.integer(b$prestations$date_reglement), class = "Date"); b }))
verifier("Date stockée en entier : type_incompatible", nrow(refus(r, "type_incompatible", "prestations", "date_reglement")) == 1L)
r <- cb(avec(function(b) { b$evaluations_gestion$montant_restant <- "0"; b }))
verifier("anomalie de T18 seule : bilan complet, refus de la table seule, aucun refus induit (dictionnaire, § 7.5)",
         nrow(r$refus_tables) == 1L && r$refus_tables$table == "evaluations_gestion" && r$refus_tables$portee == "table")
r <- cb(avec(function(b) { b$cotisations$montant <- as.character(b$cotisations$montant)
                           b$parametres$valeur <- as.integer(b$parametres$valeur); b }))
verifier("deux tables mal typées : toutes deux au bilan",
         all(c("parametres", "cotisations") %in% refus(r, "type_incompatible", NULL)$table))
r <- cb(avec(function(b) { b$victimes <- NULL; b }))
x <- refus(r, "table_conditionnelle_absente", "catastrophes", NA)
verifier("victimes absente, catastrophes présente : refus R de catastrophes, colonne NA ; victimes hors de tables_absentes",
         nrow(x) == 1L && x$portee == "table" && x$nombre == 1L && !("victimes" %in% r$tables_absentes))
r <- cb(avec(function(b) { b[c("catastrophes", "victimes", "evaluations_gestion", "designations", "ayants_droit_sante")] <- NULL; b }))
verifier_egal("tables facultatives absentes : tables_absentes, aucun refus", r$tables_absentes,
              c("catastrophes", "victimes", "evaluations_gestion", "designations", "ayants_droit_sante"))
verifier("tables facultatives absentes : aucun constat", nrow(r$controles) == 0L)

section("donnees : règle B, domaine")
r <- cb(avec(function(b) { b$assures$sexe[2L] <- ""; b$adherents$id_adherent <- ""; b$contrats$id_adherent[1L] <- ""; b }))
verifier("chaîne vide dans une colonne character : chaine_vide, portée ligne (#72 ; avant : colonne), pas hors_domaine",
         refus(r, "chaine_vide", "assures", "sexe")$portee == "ligne" && nrow(refus(r, "hors_domaine", "assures", "sexe")) == 0L)
verifier("chaîne vide dans une clé : portée table", refus(r, "chaine_vide", "adherents", "id_adherent")$portee == "table")
r <- cb(avec(function(b) { b$contrats$id_adherent[1L] <- ""; b }))
verifier("chaîne vide seule dans une clé étrangère : chaine_vide seul, pas D04b (réserve m1)",
         nrow(refus(r, "chaine_vide", "contrats", "id_adherent")) == 1L && nrow(refus(r, "D04b", "contrats")) == 0L &&
           !any(r$controles$code == "D04b"))
r <- cb(avec(function(b) { b$sinistres$canal_declaration[1L] <- "courriel"; b$contrats$gestionnaire[2L] <- NA; b }))
verifier("modalité hors liste : hors_domaine, portée colonne",
         refus(r, "hors_domaine", "sinistres", "canal_declaration")$identifiants == "SI1")
verifier("manquant dans une colonne O sans défaut au § 9 : manquant_obligatoire",
         refus(r, "manquant_obligatoire", "contrats", "gestionnaire")$identifiants == "CT2")
r <- cb(avec(function(b) { b$assures$sexe[1L] <- NA; b$assures$date_naissance[1L] <- NA; b$affiliations$salaire_reference <- NA
                           b$sinistres$date_saisie[1L] <- NA; b }))
verifier("manquant qui a un défaut au § 9 (D03a, D03b, D03c, D03g) : pas manquant_obligatoire",
         !any(r$controles$code == "manquant_obligatoire"))
r <- cb(avec(function(b) { b$adherents$id_adherent <- NA_character_; b }))
verifier("manquant dans une clé primaire : manquant_obligatoire, portée table",
         refus(r, "manquant_obligatoire", "adherents", "id_adherent")$portee == "table")
r <- cb(avec(function(b) { b$prestations$montant[2L] <- NaN; b$cotisations$montant[1L] <- Inf; b }))
verifier("réel non fini (NaN, Inf) : hors_domaine, NaN n'est pas un manquant",
         nrow(refus(r, "hors_domaine", "prestations", "montant")) == 1L && nrow(refus(r, "hors_domaine", "cotisations", "montant")) == 1L &&
           !any(r$controles$code == "manquant_obligatoire"))
r <- cb(avec(function(b) { b$contrats$id_adherent[2L] <- "AD1"; b$contrats$motif_fin[1L] <- "terme"; b }))
verifier("colonne C présente hors condition : hors_domaine (portée table pour une clé étrangère)",
         refus(r, "hors_domaine", "contrats", "id_adherent")$portee == "table" &&
           nrow(refus(r, "hors_domaine", "contrats", "motif_fin")) == 1L)
r <- cb(avec(function(b) { b$contrats$date_fin[1L] <- as.Date("2026-06-30"); b }))
verifier("colonne C manquante sous sa condition : manquant_obligatoire (motif_fin) ; date_saisie_fin manquante : D03g, pas un refus",
         nrow(refus(r, "manquant_obligatoire", "contrats", "motif_fin")) == 1L &&
           nrow(ligne(r$controles, "manquant_obligatoire", "contrats", "date_saisie_fin")) == 0L)
r <- cb(avec(function(b) { b$garanties_souscrites$type_franchise[1L] <- "continue"; b$garanties_souscrites$option_iad[1L] <- NA
                           b$garanties_souscrites$taux_technique_tarif[2L] <- 0.01; b$garanties_souscrites$taux_technique_tarif[3L] <- 0.2; b }))
verifier("garanties_souscrites : colonne d'une autre garantie, colonne requise manquante, taux hors bornes",
         nrow(refus(r, "hors_domaine", "garanties_souscrites", "type_franchise")) == 1L &&
           nrow(refus(r, "manquant_obligatoire", "garanties_souscrites", "option_iad")) == 1L &&
           refus(r, "hors_domaine", "garanties_souscrites", "taux_technique_tarif")$nombre == 2L)
r <- cb(avec(function(b) { b$garanties_souscrites$taux_technique_tarif[3L] <- NA; b }))
verifier("taux du tarif manquant là où il est requis : D03h (règle V), pas un refus", nrow(r$refus_tables) == 0L)
r <- cb(avec(function(b) { b$parametres$parametre[3L] <- "taux_capital"; b$parametres$age_max[4L] <- NA
                           b$parametres$categorie_invalidite[1L] <- "cat1"; b$parametres$valeur[2L] <- 67.5; b }))
verifier("parametres : paramètre d'une autre garantie, age_max manquant, catégorie hors dimension, âge non entier",
         nrow(refus(r, "hors_domaine", "parametres", "parametre")) == 1L &&
           nrow(refus(r, "manquant_obligatoire", "parametres", "age_max")) == 1L &&
           nrow(refus(r, "hors_domaine", "parametres", "categorie_invalidite")) == 1L &&
           nrow(refus(r, "hors_domaine", "parametres", "valeur")) == 1L)
r <- cb(avec(function(b) { b$contrats$mois_echeance[1L] <- 13L; b$contrats$mois_echeance[2L] <- 2L
                           b$contrats$jour_echeance[2L] <- 30L; b$assures$nombre_enfants_charge[2L] <- 3L; b }))
verifier("bornes écrites dans le domaine (mois, jour valide avec le mois) ; condition (date_situation_familiale)",
         nrow(refus(r, "hors_domaine", "contrats", "mois_echeance")) == 1L &&
           refus(r, "hors_domaine", "contrats", "jour_echeance")$identifiants == "CT2" &&
           nrow(refus(r, "manquant_obligatoire", "assures", "date_situation_familiale")) == 1L)
# Revue finale, M1 : mois_echeance sans aucune valeur dans 1:12 (vecteur logique NA) ; le
# maximum du jour se lit par match(), une valeur par ligne : ni ligne fantôme (n = 1, diviseur
# de 12) ni avertissement de recyclage (n = 5, erreur sous warn = 2).
for (n in c(1L, 5L)) {
  r <- cb(avec(function(b) {
    b$contrats <- b$contrats[rep_len(1L, n), , drop = FALSE]
    b$contrats$id_contrat <- paste0("CT", c(1L, seq_len(n - 1L) + 2L))
    rownames(b$contrats) <- NULL
    b$contrats$mois_echeance <- NA_integer_
    b$contrats$jour_echeance[1L] <- 0L
    b
  }))
  x <- refus(r, "hors_domaine", "contrats", "jour_echeance")
  verifier(paste0("jour_echeance hors domaine, mois_echeance tous manquants, ", n, " contrat(s) : une ligne, CT1"),
           nrow(x) == 1L && x$nombre == 1L && x$identifiants == "CT1")
}
r <- cb(avec(function(b) { b$famille$situation <- "a_naitre"; b$evenements$montant[1L] <- 10; b$evenements$motif[2L] <- "age_limite"
                           b$evenements$motif[3L] <- "fin_etudes"; b$prestations$debut_periode[2L] <- as.Date("2025-01-01"); b }))
verifier("naissance renseignée d'un enfant à naître ; montant hors type ; motif hors du type ; période d'un capital",
         nrow(refus(r, "hors_domaine", "famille", "date_naissance")) == 1L &&
           nrow(refus(r, "hors_domaine", "evenements", "montant")) == 1L &&
           refus(r, "hors_domaine", "evenements", "motif")$identifiants == "EV2;EV3" &&
           nrow(refus(r, "hors_domaine", "prestations", "debut_periode")) == 1L)
r <- cb(avec(function(b) { b$evenements$motif[6L] <- NA; b }))
verifier("motif manquant d'un fin_service : manquant_obligatoire", nrow(refus(r, "manquant_obligatoire", "evenements", "motif")) == 1L)
r <- cb(avec(function(b) { b$evenements$motif[3L] <- NA; b }))
verifier("motif manquant d'une sortie, prestation sur un dossier du sinistre : manquant_obligatoire",
         nrow(refus(r, "manquant_obligatoire", "evenements", "motif")) == 1L)
r <- cb(avec(function(b) { b$evenements$motif[3L] <- NA; b$prestations <- b$prestations[-1L, ]; b$evaluations_gestion <- NULL; b }))
verifier("motif manquant d'une sortie sans prestation du sinistre : D05 (règle V), pas un refus",
         nrow(refus(r, "manquant_obligatoire", "evenements", "motif")) == 0L)
r <- cb(avec(function(b) { b$evenements$id_dossier[1L] <- "DO3"; b$evenements$id_rente[2L] <- "RE1"; b$evenements$id_dossier[4L] <- NA
                           b$evenements$type_evenement[5L] <- "fixation_capital"; b }))
verifier("evenements : dossier d'un événement de niveau sinistre ; rente d'un dossier incapacité ; dossier requis ; type d'une autre garantie",
         nrow(refus(r, "hors_domaine", "evenements", "id_dossier")) == 1L &&
           nrow(refus(r, "hors_domaine", "evenements", "id_rente")) == 1L &&
           nrow(refus(r, "manquant_obligatoire", "evenements", "id_dossier")) == 1L &&
           refus(r, "hors_domaine", "evenements", "type_evenement")$identifiants == "EV5")

section("donnees : règle B, D02c (date hors domaine) et D09 (signe)")
r <- cb(avec(function(b) { b$assures$date_naissance[1L] <- as.Date("1900-01-01"); b$cotisations$date_mouvement[1L] <- as.Date("2027-01-01")
                           b$contrats$date_fin[1L] <- as.Date("2030-12-31"); b$contrats$motif_fin[1L] <- "terme"
                           b$contrats$date_saisie_fin[1L] <- as.Date("2026-10-01"); b }))
verifier("date antérieure à 1901 et date future hors futur admis : D02c, portée ligne (#72 ; avant : colonne) ; futur admis accepté",
         refus(r, "D02c", "assures", "date_naissance")$portee == "ligne" &&
           nrow(refus(r, "D02c", "cotisations", "date_mouvement")) == 1L && nrow(refus(r, "D02c", "contrats")) == 0L)
r <- cb(avec(function(b) { b$contrats$date_fin[1L] <- as.Date("9999-12-31"); b$contrats$motif_fin[1L] <- "terme"
                           b$contrats$date_saisie_fin[1L] <- as.Date("2026-10-01"); b }))
verifier("sentinelle 9999-12-31 dans une colonne future admise : hors_domaine",
         nrow(refus(r, "hors_domaine", "contrats", "date_fin")) == 1L)
r <- cb(avec(function(b) { b$evenements$date_effet[5L] <- as.Date("2027-02-01"); b$evenements$motif[6L] <- "deces_beneficiaire"; b }))
verifier("date d'effet future : D02c pour un type non programmable et pour un motif non programmable",
         refus(r, "D02c", "evenements", "date_effet")$identifiants == "EV5;EV6")
r <- cb(avec(function(b) { b$famille$date_saisie <- as.Date("2027-01-01"); b }))
verifier("D02c sur une colonne de la clé primaire (famille.date_saisie) : portée table",
         refus(r, "D02c", "famille", "date_saisie")$portee == "table")
r <- cb(avec(function(b) { b$prestations$montant[1L] <- -5; b$cotisations$montant[1L] <- -1000; b$cotisations$montant[2L] <- 0
                           b$affiliations$salaire_reference <- -1; b$parametres$valeur[1L] <- -2; b$evenements$montant[2L] <- -40; b }))
verifier("signe contraire au domaine : D09, portée ligne (M145 ; #72, avant : colonne), sur les cinq colonnes du § 9",
         all(c("prestations", "cotisations", "affiliations", "parametres", "evenements") %in% refus(r, "D09", NULL)$table) &&
           all(refus(r, "D09", NULL)$portee == "ligne"))
verifier("zéro là où le domaine exige un montant non nul : hors_domaine, pas D09",
         refus(r, "hors_domaine", "cotisations", "montant")$identifiants == "CO2" && refus(r, "D09", "cotisations")$identifiants == "CO1")

section("donnees : règle B, clés (D01a, D04, D10 (a) et (h), chevauchement), refus induits")
r <- cb(avec(function(b) { b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b }))
x <- refus(r, "D01a", "sinistres")
verifier("doublon de clé primaire : D01a, portée table, une ligne en trop comptée, identifiant", nrow(x) == 1L &&
           x$portee == "table" && x$nombre == 1L && x$identifiants == "SI1" && x$colonne == "id_sinistre")
x <- refus(r, "refus_induit", NULL)
verifier_egal("refus induits de proche en proche, dans l'ordre du dictionnaire", x$table,
              c("famille", "dossiers", "beneficiaires", "rentes", "evenements", "prestations", "victimes", "evaluations_gestion"))
verifier_egal("origine d'un refus induit : tables visées refusées, ordre du dictionnaire",
              x$origine[x$table == "evenements"], "sinistres;dossiers;rentes")
verifier("refus induit : colonne NA, toutes les lignes", all(is.na(x$colonne)) && x$nombre[x$table == "evenements"] == 6L)
r <- cb(avec(function(b) { b$famille <- rbind(b$famille, b$famille); b$parametres <- rbind(b$parametres, b$parametres[1L, ]); b }))
verifier("clé composite : doublon détecté, un manquant comptant comme une valeur (parametres)",
         refus(r, "D01a", "famille")$identifiants == "ME1|2025-02-01" &&
           refus(r, "D01a", "parametres")$identifiants == "GS1|taux_capital|\\N|NA")
r <- cb(avec(function(b) { b$famille$id_assure <- "AS9"; b }))
verifier("clé étrangère orpheline d'une table R (famille) : D04b, portée table ; refus induits de beneficiaires et rentes",
         refus(r, "D04b", "famille", "id_assure")$portee == "table" &&
           all(c("beneficiaires", "rentes") %in% refus(r, "refus_induit", NULL)$table))
r <- cb(avec(function(b) { b$affiliations$college <- "cadres"; b }))
verifier("référence composite : collège qui n'existe pas sous le contrat : D04b de affiliations",
         nrow(refus(r, "D04b", "affiliations", "college")) == 1L)
r <- cb(avec(function(b) { b$garanties_souscrites <- rbind(b$garanties_souscrites, transform(b$garanties_souscrites[2L, ],
                  id_garantie_souscrite = "GS5", college = "cadres")); b$affiliations$college <- "cadres"; b$affiliations$id_contrat <- "CT1"; b }))
verifier("référence composite satisfaite : collège existant sous le même contrat, aucun D04b",
         nrow(refus(r, "D04b", "affiliations")) == 0L)
r <- cb(avec(function(b) { b$dossiers$id_garantie_souscrite[3L] <- "GS1"; b$rentes$id_dossier <- "DO1"
                           b$prestations$type_prestation[2L] <- "arrerage"; b$prestations$id_rente[2L] <- "RE1"; b }))
verifier("D10 (a) : garantie incompatible avec la nature, rente d'un dossier non rente, type de prestation : portée table",
         nrow(refus(r, "D10a", "dossiers")) == 1L && nrow(refus(r, "D10a", "rentes")) == 1L &&
           nrow(refus(r, "D10a", "prestations")) >= 1L && all(refus(r, "D10a", NULL)$portee == "table"))
r <- cb(avec(function(b) { b$victimes$id_assure <- "AS2"; b$victimes$id_sinistre <- "SI1"; b }))
verifier("D10 (h) : victime dont le sinistre est d'un autre assuré : refus R de victimes",
         refus(r, "D10h", "victimes", "id_sinistre")$portee == "table")
r <- cb(avec(function(b) { b$garanties_souscrites <- rbind(b$garanties_souscrites, transform(b$garanties_souscrites[1L, ],
                  id_garantie_souscrite = "GS6", date_effet = as.Date("2020-01-01"))); b }))
verifier("versions d'une même garantie et d'un même collège qui se chevauchent : chevauchement, colonne NA, portée table",
         refus(r, "chevauchement", "garanties_souscrites", NA)$identifiants == "GS1;GS6")
r <- cb(avec(function(b) { b$garanties_souscrites <- rbind(b$garanties_souscrites, transform(b$garanties_souscrites[1L, ],
                  id_garantie_souscrite = "GS6", date_effet = as.Date("2020-01-01")))
                  b$garanties_souscrites$date_fin[1L] <- as.Date("2019-12-31"); b }))
verifier("versions successives sans recouvrement : aucun chevauchement", nrow(refus(r, "chevauchement", NULL)) == 0L)
r <- cb(avec(function(b) { b$parametres$age_min[5L] <- 17L; b }))
verifier("paliers d'un même paramètre qui se chevauchent : chevauchement de parametres", refus(r, "chevauchement", "parametres")$nombre == 2L)
# #121 (spécification v1.7, § 2.2, B.4, clé manquante, forme « chevauchement ») : une ligne dont
# une composante de clé du groupe manque est hors du contrôle ; l'absence de catégorie reste une
# valeur du groupe ; une absence ne se confond jamais avec un « NA » littéral
verifier_egal("#121 : paliers sans catégorie d'un même (garantie, paramètre) qui se recouvrent : chevauchement (l'absence de catégorie est une valeur du groupe)",
              list(all(is.na(base_ref$parametres$categorie_invalidite[4:5])), refus(r, "chevauchement", "parametres")$identifiants),
              list(TRUE, "GS3|taux_rente|\\N|0;GS3|taux_rente|\\N|17"))
gsx <- function(id) avec(function(b) { g <- b$garanties_souscrites; x <- g[1L, ]; x$id_garantie_souscrite <- "GSX"
                                         g <- rbind(g, x); g$id_contrat[c(1L, 5L)] <- id; b$garanties_souscrites <- g; b })
verifier_egal("#121, site 40 : GS1 et sa copie GSX, toutes deux sans id_contrat, de même code et collège, aux dates qui se recouvrent : aucun chevauchement (manquant_obligatoire seul)",
              list(nrow(refus(cb(gsx(NA)), "chevauchement", NULL)), refus(cb(gsx(NA)), "manquant_obligatoire", "garanties_souscrites", "id_contrat")$identifiants),
              list(0L, "GS1;GSX"))
verifier_egal("#121, site 40, témoin : GS1 sans id_contrat et GSX d'id_contrat littéral « NA » : pas du même groupe, aucun chevauchement",
              nrow(refus(cb(gsx(c(NA, "NA"))), "chevauchement", NULL)), 0L)
verifier_egal("#121, site 40, témoin : GS1 et GSX d'id_contrat renseigné et égal : chevauchement GS1;GSX (inchangé)",
              refus(cb(gsx("CT1")), "chevauchement", "garanties_souscrites")$identifiants, "GS1;GSX")
r <- cb(avec(function(b) { p <- b$parametres; x <- p[1L, ]; x$categorie_invalidite <- "NA"; b$parametres <- rbind(p, x); b }))
verifier_egal("#121, site 41, témoin : deux lignes (GS1, taux_capital), l'une sans catégorie, l'autre de catégorie littérale « NA » (hors_domaine) : deux groupes, aucun chevauchement",
              list(nrow(refus(r, "chevauchement", NULL)), refus(r, "hors_domaine", "parametres", "categorie_invalidite")$nombre),
              list(0L, 1L))
r <- cb(avec(function(b) { b$parametres$id_garantie_souscrite[c(2L, 8L)] <- NA; b }))
verifier_egal("#121, site 41 : deux lignes age_fin_garantie sans id_garantie_souscrite : hors du contrôle, aucun chevauchement",
              nrow(refus(r, "chevauchement", NULL)), 0L)
r <- cb(avec(function(b) { b$parametres$id_garantie_souscrite[2L] <- NA; b$parametres$id_garantie_souscrite[8L] <- "NA"; b }))
verifier_egal("#121, site 41, témoin : age_fin_garantie sans id_garantie_souscrite et d'id_garantie_souscrite littéral « NA » : pas du même groupe, aucun chevauchement",
              nrow(refus(r, "chevauchement", NULL)), 0L)
verifier_egal("#121 : .code_groupe() : une absence n'égale que l'absence, jamais « NA » ; composante de clé manquante : code NA",
              list(ns$.code_groupe(list(c("a", NA, "NA", NA, "a"))),
                   ns$.code_groupe(list(c("g", "g", NA, "g"), c(NA, "NA", NA, NA)), cles = 1L)),
              list(c(1L, 2L, 3L, 2L, 1L), c(1L, 2L, NA, 1L)))
# #143 (spécification v1.8, § 2.2, B.4, « Clé primaire à composante manquante (D01a) ») : une
# composante de clé primaire vide, ou manquante alors que son absence est un refus, met la ligne
# hors de D01a (elle garde son seul refus de portée table) ; une absence légitime (categorie_invalidite,
# age_min, famille.date_saisie) reste une valeur
r <- cb(avec(function(b) { b$parametres$id_garantie_souscrite[c(2L, 8L)] <- NA; b }))
verifier_egal("#143, C143-1 : deux lignes age_fin_garantie sans id_garantie_souscrite (T4) : manquant_obligatoire sans D01a",
              list(nrow(refus(r, "D01a", NULL)), refus(r, "manquant_obligatoire", "parametres", "id_garantie_souscrite")$nombre),
              list(0L, 2L))
r <- cb(avec(function(b) { b$parametres$parametre[1:2] <- NA; b }))
verifier_egal("#143, C143-1 : deux lignes de GS1 sans parametre : manquant_obligatoire sans D01a",
              list(nrow(refus(r, "D01a", NULL)), refus(r, "manquant_obligatoire", "parametres", "parametre")$nombre),
              list(0L, 2L))
r <- cb(avec(function(b) { b$contrats$id_contrat <- NA_character_; b }))
verifier_egal("#143, C143-2 : deux contrats sans id_contrat (clé simple) : manquant_obligatoire sans D01a",
              list(nrow(refus(r, "D01a", "contrats")), refus(r, "manquant_obligatoire", "contrats", "id_contrat")$nombre),
              list(0L, 2L))
r <- cb(avec(function(b) { b$contrats$id_contrat <- ""; b }))
verifier_egal("#143, C143-3 : deux contrats d'id_contrat \"\" (clé simple) : chaine_vide sans D01a",
              list(nrow(refus(r, "D01a", "contrats")), refus(r, "chaine_vide", "contrats", "id_contrat")$nombre),
              list(0L, 2L))
r <- cb(avec(function(b) { b$parametres$id_garantie_souscrite[c(2L, 8L)] <- ""; b }))
verifier_egal("#143, C143-3 : deux lignes age_fin_garantie d'id_garantie_souscrite \"\" (composante d'une clé composite) : chaine_vide sans D01a",
              list(nrow(refus(r, "D01a", NULL)), refus(r, "chaine_vide", "parametres", "id_garantie_souscrite")$nombre),
              list(0L, 2L))
# (garantie, paramètre) = (GS1, taux_capital) : la ligne 1 et sa copie (une ligne d'écart), puis deux
# copies de catégorie "" (la ligne de catégorie "" précède, dans l'ordre canonique, les lignes de
# catégorie absente : elle n'est ni l'original de l'autre ni son double) ; avant #143 : deux lignes
# d'écart (la seconde copie de catégorie "" s'y ajoutait)
r <- cb(avec(function(b) { p <- b$parametres; b$parametres <- rbind(p, p[1L, ], p[1L, ], p[1L, ])
                           b$parametres$categorie_invalidite[nrow(p) + 2:3] <- ""; b }))
verifier_egal("#143 : une ligne de composante vide n'est le doublon d'aucune ligne et aucune ligne n'est son doublon : la copie de la ligne 1 reste seule en écart D01a (les deux copies de catégorie \"\" : chaine_vide, hors D01a)",
              list(refus(r, "D01a", "parametres")$identifiants, refus(r, "D01a", "parametres")$nombre,
                   refus(r, "chaine_vide", "parametres", "categorie_invalidite")$nombre),
              list("GS1|taux_capital|\\N|NA", 1L, 2L))
# même cas, composante manquante par refus : deux copies de la ligne 2 (GS1, age_fin_garantie) sans id_garantie_souscrite
r <- cb(avec(function(b) { p <- b$parametres; b$parametres <- rbind(p, p[1L, ], p[2L, ], p[2L, ])
                           b$parametres$id_garantie_souscrite[nrow(p) + 2:3] <- NA; b }))
verifier_egal("#143 : une ligne de composante manquante par refus n'est le doublon d'aucune ligne : la copie de la ligne 1 reste seule en écart D01a (les deux copies sans id_garantie_souscrite : manquant_obligatoire, hors D01a)",
              list(refus(r, "D01a", "parametres")$identifiants, refus(r, "D01a", "parametres")$nombre,
                   refus(r, "manquant_obligatoire", "parametres", "id_garantie_souscrite")$nombre),
              list("GS1|taux_capital|\\N|NA", 1L, 2L))
r <- cb(avec(function(b) { p <- b$parametres; b$parametres <- rbind(p, p[3L, ]); b }))
verifier_egal("#143, C143-4, témoin : deux paliers sans categorie_invalidite d'un même (garantie, paramètre) et sans age_min : D01a inchangé",
              refus(r, "D01a", "parametres")$identifiants, "GS2|franchise_jours|\\N|NA")
r <- cb(avec(function(b) { b$famille <- rbind(b$famille, b$famille); b$famille$date_saisie <- as.Date(NA); b }))
verifier_egal("#143, C143-4, témoin : deux lignes (ME1, sans date de saisie) : D01a inchangé (le manquant de famille.date_saisie est le défaut D03g, une valeur de la clé)",
              refus(r, "D01a", "famille")$identifiants, "ME1|NA")
r <- cb(avec(function(b) { b$parametres$id_garantie_souscrite[c(2L, 8L)] <- ""; b }))
verifier_egal("#143, C143-8, site 41 : deux lignes age_fin_garantie d'id_garantie_souscrite \"\" : chaine_vide sans chevauchement",
              list(nrow(refus(r, "chevauchement", NULL)), refus(r, "chaine_vide", "parametres", "id_garantie_souscrite")$nombre),
              list(0L, 2L))
# C143-8 bis (décision du mainteneur du 16 novembre 2026, lecture A) : une catégorie vide met la
# ligne hors du contrôle (apparier deux chaînes vides inventerait un lien, M396) ; une catégorie
# absente reste une valeur du groupe
r <- cb(avec(function(b) { b$parametres$age_min[5L] <- 17L; b$parametres$categorie_invalidite[4:5] <- ""; b }))
verifier_egal("#143, C143-8 bis, site 41 : deux paliers de même (garantie, paramètre), de catégorie \"\", qui se recouvrent : chaine_vide sans chevauchement",
              list(nrow(refus(r, "chevauchement", NULL)), refus(r, "chaine_vide", "parametres", "categorie_invalidite")$nombre),
              list(0L, 2L))
r <- cb(avec(function(b) { b$parametres$age_min[5L] <- 17L; b$parametres$categorie_invalidite[4L] <- ""; b }))
verifier_egal("#143, C143-8 bis, site 41 : deux paliers qui se recouvrent, l'un de catégorie \"\", l'autre sans catégorie : pas du même groupe, aucun chevauchement",
              nrow(refus(r, "chevauchement", NULL)), 0L)
r <- cb(avec(function(b) { b$parametres$age_min[5L] <- 17L; stopifnot(all(is.na(b$parametres$categorie_invalidite[4:5]))); b }))
verifier_egal("#143, C143-8 bis, témoin : deux paliers de même (garantie, paramètre), sans catégorie, qui se recouvrent : chevauchement (l'absence de catégorie reste une valeur du groupe)",
              list(refus(r, "chevauchement", "parametres")$identifiants, nrow(refus(r, "chaine_vide", NULL))),
              list("GS3|taux_rente|\\N|0;GS3|taux_rente|\\N|17", 0L))
verifier_egal("#143, C143-8, site 40 : GS1 et sa copie GSX, toutes deux d'id_contrat \"\", de même code et collège, aux dates qui se recouvrent : chaine_vide sans chevauchement",
              list(nrow(refus(cb(gsx("")), "chevauchement", NULL)), refus(cb(gsx("")), "chaine_vide", "garanties_souscrites", "id_contrat")$identifiants),
              list(0L, "GS1;GSX"))
verifier_egal("#143, C143-8, témoin : GS1 d'id_contrat \"\" et GSX sans id_contrat : bilan sans chevauchement, comme pour deux clés NA",
              nrow(refus(cb(gsx(c("", NA))), "chevauchement", NULL)), 0L)
verifier_egal("#143, C143-8, témoin NA : GS1 et GSX sans id_contrat : aucun chevauchement (inchangé, #121)",
              nrow(refus(cb(gsx(NA)), "chevauchement", NULL)), 0L)
# #35 : .chevauchements, comparée à une énumération des paires sur des intervalles tirés
# (groupes, bornes manquantes, fin infinie, intervalles renversés, bornes égales : intervalle
# fermé) ; puis complexité, mesurée sans horloge (une durée dépend de la charge de la
# machine) : (1) travail de .chevauchements, somme des longueurs des arguments de ses appels
# aux opérations vectorielles de base (comparaisons, indexation, which, match, order...),
# de 2 000 à 8 000 groupes de 3 intervalles : rapport 4 si linéaire, 16 pour la boucle par
# groupe de 5c53ad4 (mesuré : 4,00 et 15,9) ; borne 6 ; (2) controler_base, sur 200 puis
# 800 garanties de 3 paramètres chacune (chacune sous un collège propre : un groupe par
# garantie), appelle .chevauchements le même nombre de fois, une fois par table sur toutes
# ses lignes (aucune boucle par garantie autour du contrôle).
chev_paires <- function(groupe, debut, fin) {
  n <- length(groupe)
  ok <- !is.na(groupe) & !is.na(debut) & !is.na(fin) & debut <= fin
  vapply(seq_len(n), function(a) ok[a] && any(ok & groupe %in% groupe[a] & seq_len(n) != a & debut <= fin[a] & debut[a] <= fin), TRUE)
}
set.seed(35)
ecarts_chev <- vapply(1:300, function(k) {
  n <- sample(0:25, 1L)
  g <- sample(c("a", "b", "c", NA), n, TRUE)
  d <- sample(c(0:10, NA, Inf, -Inf), n, TRUE)
  f <- ifelse(runif(n) < 0.3, Inf, d + sample(c(-3:8, NA), n, TRUE))
  !identical(ns$.chevauchements(g, d, f), chev_paires(g, d, f))
}, TRUE)
verifier("chevauchements : identique à l'énumération des paires sur 300 tirages (groupes, manquants, fin infinie, renversés)", !any(ecarts_chev))
# travail de .chevauchements : travail_de() de tests/harnais.R, aux opérations vectorielles
# de base que la fonction appelle
OPS_CHEV <- c("which", "match", "unique", "order", "rep", "c", "seq_along", "seq_len", "==", "!=", "<=", ">=",
              "<", ">", "&", "|", "!", "is.na", "[", "[<-", "length")
groupes_chev <- function(n) list(groupe = rep(sprintf("G%06d", seq_len(n)), each = 3L), debut = rep(c(0, 5, 20), n),
                                 fin = rep(c(10, 15, 30), n))
travail_chev <- vapply(c(2000L, 8000L), function(n) do.call(travail_de, c(list(ns$.chevauchements), groupes_chev(n), list(ops = OPS_CHEV))), 0)
verifier("performance : travail de .chevauchements de 2 000 à 8 000 groupes de 3 intervalles multiplié par moins de 6 (linéaire : 4 ; boucle par groupe : 16 ; #35)",
         travail_chev[2L] / travail_chev[1L] < 6)
perf_garanties <- function(n) {
  b <- base_ref
  gs <- b$garanties_souscrites[rep(3L, n), ]
  gs$id_garantie_souscrite <- sprintf("GX%06d", seq_len(n)); gs$college <- sprintf("C%06d", seq_len(n))
  pa <- b$parametres[rep(4:6, n), ]
  pa$id_garantie_souscrite <- rep(gs$id_garantie_souscrite, each = 3L)
  b$garanties_souscrites <- rbind(b$garanties_souscrites, gs); b$parametres <- rbind(b$parametres, pa)
  b
}
# longueurs des appels de .chevauchements par controler_base (trace(), comme regles_tracees())
appels_chev <- function(b) {
  .GlobalEnv$.appels_chev <- integer(0)
  suppressMessages(trace(".chevauchements", where = ns, print = FALSE, tracer = quote(
    .GlobalEnv$.appels_chev <- c(.GlobalEnv$.appels_chev, length(groupe)))))
  on.exit({ suppressMessages(untrace(".chevauchements", where = ns)); rm(".appels_chev", envir = .GlobalEnv) })
  cb(b)
  .GlobalEnv$.appels_chev
}
verifier_egal("performance : controler_base appelle .chevauchements une fois par table (garanties_souscrites, parametres) sur toutes ses lignes, à 200 comme à 800 garanties (#35)",
              lapply(c(200L, 800L), function(n) appels_chev(perf_garanties(n))),
              list(c(4L + 200L, 8L + 3L * 200L), c(4L + 800L, 8L + 3L * 800L)))

section("donnees : traitement des codes de contrôle, portée effective, partition, tri, invariance")
verifier("règle provisoire : un code de portée ligne est un signalement (S), tout autre un refus (R)",
         all(vapply(d$controles$code, function(k) ns$.traitement_code_controle(d, k), "") ==
               ifelse(d$controles$portee == "ligne", "S", "R")))
verifier("aucun code de portée ligne ne porte de motif de refus d'appel",
         all(d$controles$motif_refus_appel[d$controles$portee == "ligne"] == ""))
# #72 (spécification `donnees` v1.9, § 9.2) : ligne_table et un défaut de portée non fixée (D09,
# D02c) donnent ligne sur une colonne ordinaire (avant #72 : colonne) ; colonne_table
# (type_incompatible) donne colonne
verifier_egal("portée effective : ligne_table et colonne_table résolues (colonne ordinaire, clé primaire, référence), D09 et D02c (ligne, #72), D10a, T18",
              c(ns$.portee_effective(d, "hors_domaine", "sinistres", "canal_declaration"),
                ns$.portee_effective(d, "hors_domaine", "sinistres", "id_sinistre"),
                ns$.portee_effective(d, "hors_domaine", "dossiers", "id_sinistre"),
                ns$.portee_effective(d, "D09", "prestations", "montant"),
                ns$.portee_effective(d, "D10a", "prestations", "type_prestation"),
                ns$.portee_effective(d, "hors_domaine", "evaluations_gestion", "montant_restant"),
                ns$.portee_effective(d, "colonne_absente", "contrats", "gestionnaire"),
                ns$.portee_effective(d, "type_incompatible", "sinistres", "canal_declaration"),
                ns$.portee_effective(d, "type_incompatible", "sinistres", "id_assure"),
                ns$.portee_effective(d, "D02c", "sinistres", "date_survenance"),
                ns$.portee_effective(d, "manquant_obligatoire", "dossiers", "date_ouverture")),
              c("ligne", "table", "table", "ligne", "table", "table", "table", "colonne", "table", "ligne", "ligne"))
r <- cb(multi)
verifier("partition : chaque ligne de controles est dans exactement un élément de traitement", partition(r))
# EV1 (entree_incapacite) à une date future : D02c refuse evenements.date_effet, que D02a lit
# (règle V non exécutée, cause D02c, décision D3) ; evenements est de plus refusée par
# induction (D01a de sinistres) : aucun constat en attente de déclaration (réserve m3)
verifier("multi : D02a sur evenements non exécuté (colonne et table refusées en règle B)",
         nrow(ligne(r$controles, "D02a", "evenements")) == 0L &&
           nrow(ligne(r$controles_non_executes, "D02a", "evenements", "date_effet")) == 1L)
# #72 : un refus de valeur identifié par ligne a la portée effective ligne (avant : colonne)
verifier("aucun code de portée ligne (signalement) dans refus_tables ; portée effective ligne, colonne ou table seulement, ligne pour chaque refus de valeur d'une colonne non clé",
         !any(r$refus_tables$motif %in% d$controles$code[d$controles$portee == "ligne"]) &&
           all(r$refus_tables$portee %in% c("ligne", "colonne", "table")) &&
           all(r$refus_tables$portee[r$refus_tables$motif %in% c("chaine_vide", "D09", "hors_domaine") &
                                       r$refus_tables$portee != "table"] == "ligne"))
verifier("controles_non_executes : causes parmi les codes de refus, declaration_absente et population_non_transmise (D03d, #116)",
         all(r$controles_non_executes$cause %in% c(d$controles$code, d$defauts$code, "declaration_absente",
                                                   "non_implemente", "non_lisible", "population_non_transmise")))
verifier("controler_base() ne rend aucun poste arrêté (B2) ; nombre_visibles au plus nombre (à l'extraction, égal)",
         all(is.na(r$refus_tables$postes_arretes)) &&
           identical(r$refus_tables$nombre_visibles[!is.na(r$refus_tables$nombre_visibles)],
                     r$refus_tables$nombre[!is.na(r$refus_tables$nombre_visibles)]))
melange <- lapply(multi, function(t) if (nrow(t) > 1L) t[rev(seq_len(nrow(t))), rev(names(t)), drop = FALSE] else t)
verifier_egal("tri reproductible : bilan identique, lignes et colonnes des tables dans un autre ordre", cb(melange), r)
verifier_egal("tri : ordre des tables du dictionnaire, colonnes, code",
              unique(r$controles$table), d$tables$table[d$tables$table %in% r$controles$table])
r_a0 <- cb(multi, A0)
# à A0, la règle P empêchée sur contrats (date_effet de type incompatible) ajoute ses refus
# (D12 : vue_empechee sur contrats, dictionnaire 1.6, P12 ; refus_induit par les clés
# étrangères sur garanties_souscrites, cotisations) ;
# la règle B est inchangée. Exception propre aux bases à défaut de forme (M178 maintenue pour
# ce cas, M199) : un refus de valeur n'induit aucun refus (invariance testée sans exception,
# section #33)
sans_d12 <- function(x, champ) {
  x <- x[!(x[[champ]] %in% c("refus_induit", "vue_empechee") & x$table %in% c("contrats", "garanties_souscrites", "cotisations")),
         , drop = FALSE]
  rownames(x) <- NULL
  x
}
verifier_egal("invariance en A (règle B) : controles identiques à deux arrêtés, hors les refus induits d'une règle P empêchée (D12, à A0 seulement)",
              list(sans_d12(r_a0$controles, "code"), any(r$controles$code %in% c("refus_induit", "vue_empechee") & r$controles$table == "contrats")),
              list(r$controles, FALSE))
verifier_egal("invariance en A (règle B) : refus_tables (hors nombre_visibles et nombre_dossiers, comptes à l'arrêté, et hors D12) identiques",
              sans_d12(r_a0$refus_tables, "motif")[, !(names(r$refus_tables) %in% c("nombre_visibles", "nombre_dossiers"))],
              r$refus_tables[, !(names(r$refus_tables) %in% c("nombre_visibles", "nombre_dossiers"))])
verifier_egal("vue : date d'arrêté consignée", r_a0$vue$date_arrete, A0)

section("donnees : règle P (D02b, D03g) et vue à une date (règles I, 1, M156)")
verifier_egal("vue de la base de référence : sous-éléments, aucune visibilité non déterminée",
              list(names(r0$vue), nrow(r0$vue$visibilite_non_determinee), r0$vue$provisoire),
              list(c("date_arrete", "date_extraction", "visibilite_non_determinee", "provisoire"), 0L, FALSE))
verifier_egal("colonnes de vue$visibilite_non_determinee (origine : M202, #33)", names(r0$vue$visibilite_non_determinee),
              c("table", "colonne", "motif", "origine", "nombre", "identifiants"))
r <- cb(pb)
x <- ligne(r$controles, "D02b", NULL)
verifier_egal("D02b détecté sur la base entière : saisie avant l'effet, avant la déclaration, fille avant parente, fin de contrat",
              paste(x$table, x$colonne, x$identifiants),
              c("contrats date_saisie_fin CT2", "sinistres date_saisie SI2", "beneficiaires date_saisie BE1",
                "evenements date_saisie EV2", "catastrophes date_saisie CA1"))
x <- ligne(r$controles, "D03g", NULL)
verifier_egal("D03g : date de saisie manquante, date de saisie de fin manquante sous sa condition",
              paste(x$table, x$colonne, x$identifiants),
              c("affiliations date_saisie_fin AF1", "prestations date_saisie PR1"))
verifier("règle I : à l'arrêté égal à l'extraction, D02b et D03g sont des signalements, aucune visibilité non déterminée",
         all(c("D02b", "D03g") %in% r$signalements$code) && nrow(r$vue$visibilite_non_determinee) == 0L &&
           !r$vue$provisoire && partition(r))
r_a0 <- cb(pb, A0)
verifier_egal("invariance (règle P) : lignes de D02b et D03g identiques à deux arrêtés",
              ligne(r_a0$controles, c("D02b", "D03g"), NULL), ligne(r$controles, c("D02b", "D03g"), NULL))
verifier("arrêté antérieur : D02b et D03g attendent une déclaration, hors des signalements",
         !any(c("D02b", "D03g") %in% r_a0$signalements$code))
x <- r_a0$vue$visibilite_non_determinee
# v1.5 (#43, M216) : la fin d'AF1 (date_fin 2026-06-30 > A0, D03g sans hypothèse) est masquée de
# façon déterminée, et CA1 (saisie 2026-05-31 > A0, D02b sans hypothèse) invisible de façon
# déterminée : ni l'une ni l'autre n'est inscrite
verifier_egal("arrêté antérieur : visibilité non déterminée par table, colonne (partie de ligne ; NA : ligne entière) et motif, filles recensées (M156, D1) ; ligne ou partie invisible de façon déterminée non inscrite (v1.5, #43)",
              paste(x$table, x$colonne, x$motif, x$nombre, x$identifiants),
              c("contrats date_saisie_fin D02b 1 CT2", "sinistres NA D02b 1 SI2",
                "dossiers NA parente_non_determinee 1 DO3", "beneficiaires NA D02b 1 BE1", "evenements NA D02b 1 EV2",
                "evenements NA parente_non_determinee 2 EV1;EV3", "prestations NA D03g 1 PR1",
                "evaluations_gestion NA parente_non_determinee 1 EG1"))
verifier("arrêté antérieur : vue$provisoire vrai", isTRUE(r_a0$vue$provisoire))
ctx <- ctx_vue(pb, A0)
verifier("vue : une ligne de visibilité non déterminée est tenue hors de la vue, et ses filles avec elle (règle 1)",
         !ctx$retenu$sinistres[2L] && !any(ctx$retenu$evenements[1:3]) && !ctx$retenu$dossiers[3L] &&
           !ctx$retenu$prestations[1L])
verifier("vue : une partie de ligne indéterminée laisse la ligne dans la vue, partie masquée (D1, A1)",
         ctx$retenu$contrats[2L] && ctx$retenu$affiliations[1L] &&
           is.na(ns$.valeurs_vue(ctx, "contrats", "date_fin")[2L]) && is.na(ns$.valeurs_vue(ctx, "affiliations", "date_fin")[1L]))
ctx <- ctx_vue(base_ref, A0)
verifier_egal("vue de la base de référence au 2025-06-30 : lignes visibles selon le § 6",
              lapply(ctx$retenu[c("contrats", "sinistres", "dossiers", "evenements", "prestations", "cotisations",
                                  "catastrophes", "victimes", "designations")], which),
              list(contrats = 1:2, sinistres = 1:2, dossiers = 1:3, evenements = 1:6, prestations = 1:3,
                   cotisations = integer(0), catastrophes = integer(0), victimes = integer(0), designations = 1L))
ctx <- ctx_vue(base_ref, D("2024-05-15"))
verifier_egal("vue au 2024-05-15 : fille d'une parente invisible invisible ; assuré retenu s'il est référencé",
              list(which(ctx$retenu$dossiers), which(ctx$retenu$evenements), which(ctx$retenu$prestations),
                   which(ctx$retenu$beneficiaires), which(ctx$retenu$assures)),
              list(3L, 1L, integer(0), integer(0), 1:2))
b <- avec(function(b) { b$famille <- rbind(b$famille, transform(b$famille, date_saisie = D("2025-09-01"), situation = "apprenti")); b })
verifier_egal("vue : seule la dernière saisie retenue d'un membre de famille est valable",
              c(which(ctx_vue(b, A0)$retenu$famille), which(ctx_vue(b, A)$retenu$famille)), c(1L, 2L))
b <- avec(function(b) { b$contrats$date_fin[1L] <- D("2026-06-30"); b$contrats$motif_fin[1L] <- "resiliation_adherent"
                        b$contrats$date_saisie_fin[1L] <- D("2026-04-01"); b$sinistres$date_instruction[2L] <- D("2025-09-01"); b })
ctx <- ctx_vue(b, A0)
verifier_egal("vue : partie de ligne inconnue à l'arrêté (fin saisie après, instruction postérieure) manquante",
              list(ns$.valeurs_vue(ctx, "contrats", "date_fin")[1L], ns$.valeurs_vue(ctx, "sinistres", "date_instruction")[2L],
                   ns$.valeurs_vue(ctx_vue(b, D("2026-05-01")), "contrats", "date_fin")[1L]),
              list(as.Date(NA), as.Date(NA), D("2026-06-30")))
r <- cb(avec(function(b) { b$evenements$date_saisie <- as.character(b$evenements$date_saisie); b }), A0)
verifier("règle P et vue : une date de saisie mal typée empêche D02b, D03g et les règles de la vue qui la lisent",
         all(c("D02b", "D03g") %in% ligne(r$controles_non_executes, c("D02b", "D03g"), "evenements", "date_saisie")$code) &&
           all(ligne(r$controles_non_executes, c("D02b", "D03g"), "evenements")$cause == "type_incompatible"))
verifier("Q4 : une règle P non exécutée à un arrêté antérieur rend la vue provisoire ; à l'extraction, non",
         isTRUE(r$vue$provisoire) && nrow(r$vue$visibilite_non_determinee) == 0L &&
           !cb(avec(function(b) { b$evenements$date_saisie <- as.character(b$evenements$date_saisie); b }))$vue$provisoire)
verifier_egal("m6 : famille.id_membre et famille.date_saisie lues pour établir la vue de famille, à tout arrêté",
              list(ctx_vue(base_ref, A)$lit_vue$famille, all(c("famille.id_membre", "famille.date_saisie") %in%
                                                              ctx_vue(base_ref, A0)$lit_vue$famille)),
              list(c("famille.id_membre", "famille.date_saisie"), TRUE))
pc <- avec(function(b) { b$contrats$date_fin[1L] <- D("2026-03-31"); b$contrats$motif_fin[1L] <- "resiliation_adherent"
                         b$garanties_souscrites$taux_technique_tarif[3L] <- NA; b$affiliations$salaire_reference <- NA_real_; b })
r <- cb(pc, D("2026-06-30"))
verifier("D1 : date_saisie_fin manquante d'un contrat : partie recensée, le contrat et ses garanties et affiliations restent dans la vue (D03h, D03c détectés)",
         identical(paste(r$vue$visibilite_non_determinee$table, r$vue$visibilite_non_determinee$colonne),
                   "contrats date_saisie_fin") &&
           ligne(r$controles, "D03h", "garanties_souscrites")$identifiants == "GS3" &&
           ligne(r$controles, "D03c", "affiliations")$identifiants == "AF1")
r <- cb(avec(function(b) { b$assures$sexe <- c("X", NA); b }))
# #105, lot V, G1 (M808) : D03b s'exécute en logique de Kleene ; le sexe refusé de AS1 (colonne
# obligatoire) est présent, AS1 n'est ni détecté ni écarté ; AS2 (sexe manquant) est détecté
# (avant G1 : D03b non exécuté, cause hors_domaine, M169)
verifier("D3 : une colonne refusée pour une valeur (hors_domaine, portée ligne) est lue en logique de Kleene par la règle V (#105, G1) : D03b exécuté, AS2 détecté, aucune ligne non exécutée",
         identical(ligne(r$controles, "D03b", "assures")$identifiants, "AS2") &&
           nrow(ligne(r$controles_non_executes, "D03b", "assures", "sexe")) == 0L)
r <- cb(avec(function(b) { b$assures <- rbind(b$assures, transform(b$assures[1L, ], sexe = NA_character_)); b }))
verifier("A9 : une table refusée (D01a) n'est pas lue par la règle V (D03b non exécuté, cause D01a)",
         nrow(ligne(r$controles, "D03b", "assures")) == 0L &&
           identical(ligne(r$controles_non_executes, "D03b", "assures", "sexe")$cause, "D01a"))
r <- cb(avec(function(b) { b$sinistres$date_saisie[2L] <- D("2027-01-05"); b$sinistres$date_declaration[2L] <- D("2027-01-02"); b }), A0)
# #105, lot V, G1 (M808) : D01b et D02a sur sinistres s'exécutent en logique de Kleene ; SI2,
# de visibilité non déterminée, est hors de leur population, SI1 n'est pas écarté (avant G1 :
# trois lignes non exécutées, cause D02c, M169)
verifier("D3 : une date de visibilité refusée (D02c, SI2) rend la ligne de visibilité non déterminée à un arrêté antérieur ; la règle P s'exécute sur les autres lignes (détection partielle, cause D02c) ; les règles V de sinistres qui lisent date_saisie ou date_declaration comme valeur s'exécutent (D01b, D02a ; #105, G1), sans ligne non exécutée (#33, M199, M200)",
         identical(ligne(r$controles_non_executes, "D02b", "sinistres", "date_saisie")$cause, "D02c") &&
           nrow(ligne(r$controles_non_executes, c("D01b", "D02a"), "sinistres")) == 0L &&
           isTRUE(r$vue$provisoire))
verifier_egal("D3, ordre (ADR 0010, quatorzième série, (b)) : les deux lignes D02c de SI2 dans visibilite_non_determinee, triées par origine (sinistres.date_declaration, puis sinistres.date_saisie)",
              r$vue$visibilite_non_determinee$origine[r$vue$visibilite_non_determinee$motif == "D02c"],
              c("sinistres.date_declaration", "sinistres.date_saisie"))
r <- cb(avec(function(b) { b$sinistres$date_saisie[2L] <- D("2027-01-05"); b$sinistres$date_declaration[2L] <- D("2027-01-02")
                           b$sinistres$date_instruction[1L] <- NA; b }), A0)
verifier_egal("D3 : une règle V de sinistres qui ne lit ces colonnes que pour la vue s'exécute sur SI1 (D13 détecté sur SI1, aucune ligne D13 dans controles_non_executes ; #33, M200)",
              list(ligne(r$controles, "D13", "sinistres")$identifiants, nrow(ligne(r$controles_non_executes, "D13", "sinistres"))),
              list("SI1", 0L))

section("donnees : orphelines traitées X (D04a, D04b) et somme_parts (règle V)")
ob <- avec(function(b) { b$prestations$id_dossier[1L] <- "DOX"; b$prestations$id_dossier[2L] <- NA
                         b$evenements$id_sinistre[1L] <- "SIX"; b$victimes$id_catastrophe <- "CAX"; b })
r <- cb(ob)
x <- ligne(r$controles, c("D04a", "D04b"), NULL)
verifier_egal("orphelines X détectées (prestation au dossier absent ou manquant, événement, victime)",
              paste(x$code, x$table, x$colonne, x$identifiants),
              c("D04b evenements id_sinistre EV1", "D04a prestations id_dossier PR1;PR2", "D04b victimes id_catastrophe VI1"))
verifier("orphelines X : aucun refus, aucun refus induit (traitement X, attente d'une déclaration)",
         nrow(r$refus_tables) == 0L && !any(c("D04a", "D04b") %in% r$signalements$code))
# lignes comparées sans leurs noms de ligne : la sortie de EV1 de SI2 fait aussi détecter D12 sur
# EV3 (suite commençant par une sortie) aux arrêtés où EV3 est visible
sans_noms <- function(x) { rownames(x) <- NULL; x }
verifier("orphelines X : détection sur la base entière, identique à tout arrêté (A3 ; spécification, § 2.5, critères 1 et 3)",
         identical(sans_noms(ligne(cb(ob, A0)$controles, c("D04a", "D04b"), NULL)), sans_noms(x)) &&
           identical(sans_noms(ligne(cb(ob, D("2024-05-15"))$controles, c("D04a", "D04b"), NULL)), sans_noms(x)))
sb <- avec(function(b) { b$beneficiaires <- rbind(b$beneficiaires, transform(b$beneficiaires, id_beneficiaire = "BE2", part = 0.25)); b })
r <- cb(sb)
x <- ligne(r$signalements, "somme_parts", "beneficiaires", "part")
verifier("somme_parts : parts d'un dossier de somme 1,25, toutes les lignes du dossier signalées (S)",
         nrow(x) == 1L && x$identifiants == "BE1;BE2" && x$nombre == 2L && partition(r))
r <- cb(avec(function(b) { b$beneficiaires <- rbind(b$beneficiaires, b$beneficiaires, b$beneficiaires)
                           b$beneficiaires$id_beneficiaire <- c("BE1", "BE2", "BE3"); b$beneficiaires$part <- 1 / 3; b }))
verifier("somme_parts : trois tiers en double précision ne sont pas signalés", !any(r$controles$code == "somme_parts"))
verifier_egal("somme_parts sur la vue : bénéficiaires invisibles au 2024-05-15, rien de signalé",
              nrow(ligne(cb(sb, D("2024-05-15"))$controles, "somme_parts", NULL)), 0L)
r <- cb(ob)
verifier("partition : un constat qui attend une déclaration (X) est placé dans declarations_requises (sans déclaration)",
         partition(r) && all(c("D04a", "D04b") %in% r$declarations_requises$motif))
verifier("partition (M2) : le prédicat bascule si un constat en attente n'est placé nulle part (témoin)", {
  r$declarations_requises <- r$declarations_requises[r$declarations_requises$motif != "D04a", , drop = FALSE]
  !partition(r)
})

section("donnees : règle V, manquants (D03a à D03c, D03e, D03f, D03h) et ordre des dates (D02a)")
mb <- avec(function(b) {
  b$assures$date_naissance[2L] <- NA; b$famille$sexe <- NA_character_; b$affiliations$salaire_reference <- NA_real_
  b$evenements <- rbind(b$evenements, transform(b$evenements[1L, ], id_evenement = "EV7", type_evenement = "passage_invalidite",
                                                date_effet = D("2024-06-01"), date_saisie = D("2024-06-02")))
  b$prestations$fin_periode[1L] <- NA; b$cotisations$debut_periode[2L] <- NA
  b$garanties_souscrites$taux_technique_tarif[c(3L, 4L)] <- NA; b })
r <- cb(mb)
x <- ligne(r$controles, c("D03a", "D03b", "D03c", "D03e", "D03f", "D03h"), NULL)
verifier_egal("manquants qui ont un défaut au § 9 : détectés sur la vue, un constat par table (D03a : deux, X;H et S pour la famille triangle)",
              paste(x$code, x$table, x$colonne, x$identifiants),
              c("D03h garanties_souscrites taux_technique_tarif GS3;GS4", "D03a assures date_naissance AS2",
                "D03a assures date_naissance AS2", "D03c affiliations salaire_reference AF1", "D03b famille sexe ME1|2025-02-01",
                "D03e evenements categorie_invalidite EV7", "D03f prestations NA PR1", "D03f cotisations NA CO2"))
verifier("manquants : aucun refus (le manquant relève du défaut, non de manquant_obligatoire)", nrow(r$refus_tables) == 0L)
r <- cb(avec(function(b) { b$famille$date_naissance <- NA; b$famille$situation <- "a_naitre"; b }))
verifier("D03a : naissance manquante d'un enfant à naître non détectée", !any(r$controles$code == "D03a"))
# P6 (dictionnaire 1.6 ; spécification `donnees` v1.9, § 9.6) : maintien_deces, colonne C requise
# pour la garantie deces d'un contrat collectif (GS1 de CT1 dans la base de référence), manquante
# ailleurs ; D03h étendu au décès collectif à maintien_deces TRUE ; un taux présent sur un décès
# collectif à maintien_deces FALSE est hors condition (l'admission de la version 1.5 est retirée)
gs <- function(f) avec(function(b) { b$garanties_souscrites <- f(b$garanties_souscrites); b })
r <- cb(gs(function(g) { g$taux_technique_tarif[1L] <- NA; g }))
verifier("P6, D03h : décès collectif à maintien_deces FALSE, taux manquant : ni D03h ni refus, aucune ligne non_lisible (sous-cas retiré)",
         !any(r$controles$code == "D03h") && nrow(r$refus_tables) == 0L &&
           nrow(ligne(r$controles_non_executes, "D03h", "garanties_souscrites")) == 0L)
r <- cb(gs(function(g) { g$maintien_deces[1L] <- TRUE; g }))
verifier_egal("P6, D03h : décès collectif à maintien_deces TRUE, taux manquant : D03h (GS1), aucun refus",
              list(paste(ligne(r$controles, "D03h", "garanties_souscrites")$identifiants), nrow(r$refus_tables)), list("GS1", 0L))
r <- cb(gs(function(g) { g$maintien_deces[1L] <- TRUE; g$taux_technique_tarif[1L] <- 0.01; g }))
verifier("P6 : décès collectif à maintien_deces TRUE, taux présent : ni D03h ni refus",
         !any(r$controles$code == "D03h") && nrow(r$refus_tables) == 0L)
r <- cb(gs(function(g) { g$taux_technique_tarif[1L] <- 0.01; g }))
verifier_egal("P6 : décès collectif à maintien_deces FALSE, taux présent : hors_domaine (taux hors condition), GS1",
              as.list(refus(r, "hors_domaine", "garanties_souscrites", "taux_technique_tarif")[, c("portee", "identifiants")]),
              list(portee = "ligne", identifiants = "GS1"))
r <- cb(gs(function(g) { g$maintien_deces[1L] <- NA; g }))
verifier_egal("P6 : maintien_deces manquant sur le décès collectif : manquant_obligatoire (GS1) ; D03h, qui la lit, non exécuté, cause directe (M169)",
              list(refus(r, "manquant_obligatoire", "garanties_souscrites", "maintien_deces")$identifiants,
                   ligne(r$controles_non_executes, "D03h", "garanties_souscrites", "taux_technique_tarif")$cause),
              list("GS1", "manquant_obligatoire"))
r <- cb(gs(function(g) { g$maintien_deces[c(2L, 4L)] <- c(TRUE, FALSE); g }))
verifier_egal("P6 : maintien_deces présent hors condition (incapacite GS2 du contrat collectif, décès GS4 du contrat individuel) : hors_domaine",
              refus(r, "hors_domaine", "garanties_souscrites", "maintien_deces")$identifiants, "GS2;GS4")
r <- cb(gs(function(g) { g$maintien_deces[1L] <- NA; g$taux_technique_tarif[1L] <- 0.01; g }))
verifier_egal("P6, règle B à trois valeurs : maintien_deces refusé, taux présent sur le décès collectif : verdict du taux inconnu, ligne écartée (cause manquant_obligatoire), aucun refus du taux",
              list(nrow(refus(r, "hors_domaine", "garanties_souscrites", "taux_technique_tarif")),
                   ligne(r$controles_non_executes, "hors_domaine", "garanties_souscrites", "taux_technique_tarif")$cause),
              list(0L, "manquant_obligatoire"))
r <- cb(avec(function(b) {
  b$garanties_souscrites$maintien_deces[1L] <- TRUE
  b$contrats$nature_contrat[1L] <- "collectif_facultatif"; b }))
verifier_egal("P6, D03h : contrat collectif facultatif, maintien_deces TRUE, taux manquant : D03h (GS1)",
              ligne(r$controles, "D03h", "garanties_souscrites")$identifiants, "GS1")
# C-P6-orph (spécification `donnees` v1.9.1, § 9.6, P6 ; M695) : garantie deces orpheline (GS1
# rattachée à un contrat absent, D04b) : nature du contrat non déterminée, maintien_deces libre,
# ni requise ni interdite ; le refus D04b est celui de la même base à maintien_deces FALSE
orph <- function(m) cb(gs(function(g) { g$id_contrat[1L] <- "CT9"; g$maintien_deces[1L] <- m; g }))
sur_maintien <- function(r) {
  c(sum(r$controles$colonne %in% "maintien_deces"), sum(r$refus_tables$colonne %in% "maintien_deces"),
    sum(r$controles_non_executes$colonne %in% "maintien_deces"))
}
r_orph <- lapply(list(faux = FALSE, manquant = NA, vrai = TRUE), orph)
d04b_orph <- lapply(r_orph, function(r) refus(r, "D04b", "garanties_souscrites"))
verifier_egal("C-P6-orph : garantie deces orpheline (GS1, contrat CT9 absent), maintien_deces manquant puis TRUE : aucun constat, refus ni ligne non exécutée sur maintien_deces ; refus D04b (garanties_souscrites.id_contrat, portée table, GS1) inchangé, égal à celui de maintien_deces FALSE",
              list(sur_maintien(r_orph$manquant), sur_maintien(r_orph$vrai),
                   as.list(d04b_orph$faux[, c("colonne", "portee", "identifiants")]),
                   identical(d04b_orph$manquant, d04b_orph$faux), identical(d04b_orph$vrai, d04b_orph$faux)),
              list(c(0L, 0L, 0L), c(0L, 0L, 0L),
                   list(colonne = "id_contrat", portee = "table", identifiants = "GS1"), TRUE, TRUE))
r <- cb(mb, D("2024-05-15"))
x <- ligne(r$controles, c("D03a", "D03b", "D03c", "D03e", "D03f", "D03h"), NULL)
verifier_egal("manquants sur la vue au 2024-05-15 : lignes invisibles écartées (EV7, PR1, CO2, membre de 2025)",
              paste(x$code, x$table), c("D03h garanties_souscrites", "D03a assures", "D03a assures", "D03c affiliations"))
ob <- avec(function(b) {
  b$contrats$date_debut_gestion[1L] <- D("2014-12-31"); b$garanties_souscrites$date_fin[2L] <- D("2014-06-30")
  b$affiliations$date_fin <- D("2014-12-31"); b$affiliations$motif_fin <- "depart_entreprise"; b$affiliations$date_saisie_fin <- D("2015-01-06")
  b$ayants_droit_sante$fin_couverture <- D("2014-01-01"); b$prestations$debut_periode[1L] <- D("2024-07-01")
  b$sinistres$date_declaration[1L] <- D("2025-01-05"); b$sinistres$date_instruction[1L] <- D("2025-01-03")
  b$famille$date_naissance <- D("2025-03-01"); b$famille$lien <- "conjoint"; b$famille$situation <- NA_character_
  b$assures$date_naissance[1L] <- D("2024-04-01")
  b$evenements$date_effet[1L] <- D("2024-03-02"); b })
r <- cb(ob)
x <- ligne(r$controles, "D02a", NULL)
verifier_egal("D02a : chaque sous-cas détecté sur sa colonne (date qui devrait être la plus tardive)",
              paste(x$table, x$colonne, x$identifiants),
              c("contrats date_debut_gestion CT1", "garanties_souscrites date_fin GS2", "affiliations date_fin AF1",
                "famille date_naissance ME1|2025-02-01", "sinistres date_survenance SI2", "sinistres date_declaration SI1",
                "sinistres date_instruction SI1", "evenements date_effet EV1", "prestations fin_periode PR1",
                "ayants_droit_sante fin_couverture AY1"))
verifier("D02a : traitement X ou H en attente de déclaration, hors des refus et des signalements",
         !any(r$refus_tables$motif == "D02a") && !any(r$signalements$code == "D02a"))
r <- cb(avec(function(b) { b$famille$date_naissance <- NA; b$famille$situation <- "a_naitre"; b }))
verifier("D02a : un enfant à naître n'est jamais rejeté", !any(r$controles$code == "D02a"))
r <- cb(avec(function(b) { b$evenements <- rbind(b$evenements, transform(b$evenements[4L, ], id_evenement = "EV7",
                             type_evenement = "mise_a_jour", date_effet = D("2025-01-01"), montant = NA)); b }))
verifier_egal("D02a : mise à jour datée avant la survenance", ligne(r$controles, "D02a", "evenements")$identifiants, "EV7")
b <- avec(function(b) { b$sinistres$date_instruction[1L] <- D("2025-09-01"); b$sinistres$date_declaration[1L] <- D("2025-08-01")
                        b$sinistres$date_saisie[1L] <- D("2025-01-21"); b })
verifier_egal("D02a sur la vue : un sinistre de visibilité non déterminée (D02b) est hors de la vue à un arrêté antérieur",
              ligne(cb(b, A0)$controles, "D02a", "sinistres")$colonne, character(0))

section("donnees : règle V, doublons de contenu (D01b), clôtures (D05, D06, D13), garanties (D10 b et c)")
db <- avec(function(b) {
  b$prestations <- rbind(b$prestations, transform(b$prestations[1L, ], id_prestation = "PR0", date_saisie = D("2025-09-01")))
  b$sinistres <- rbind(b$sinistres, transform(b$sinistres[2L, ], id_sinistre = "SI0", date_saisie = D("2024-03-07")))
  b$cotisations <- rbind(b$cotisations, transform(b$cotisations[1L, ], id_cotisation = "CO0"))
  b })
r <- cb(db)
x <- ligne(r$controles, "D01b", NULL)
verifier_egal("D01b : la copie saisie après l'original est comptée (à date égale, la clé départage), colonne NA ; S + X : deux lignes",
              paste(x$table, x$colonne, x$identifiants),
              rep(c("sinistres NA SI0", "prestations NA PR0", "cotisations NA CO1"), each = 2L))
verifier_egal("D01b, S + X (A5) : le signalement est placé, l'exclusion attend sa déclaration",
              paste(ligne(r$signalements, "D01b", NULL)$table), c("sinistres", "prestations", "cotisations"))
verifier_egal("D01b sur la vue : au 2025-06-30, la copie PR0 (saisie en septembre) n'est pas visible",
              unique(paste(ligne(cb(db, A0)$controles, "D01b", NULL)$table)), "sinistres")
r <- cb(avec(function(b) { b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b }))
verifier("D01b : un doublon d'identifiant (D01a) n'est pas une copie sous un nouvel identifiant", !any(r$controles$code == "D01b"))
r <- cb(avec(function(b) { b$evenements$motif[3L] <- NA; b$prestations <- b$prestations[-1L, ]; b$evaluations_gestion <- NULL; b }))
x <- ligne(r$controles, "D05", "evenements", "motif")
verifier("D05 : sortie au motif manquant sans prestation du sinistre, en attente de déclaration (H ou S)",
         nrow(x) == 1L && x$identifiants == "EV3" && !any(r$signalements$code == "D05") && !any(r$refus_tables$motif == "D05"))
r <- cb(avec(function(b) { b$evenements$justificatif[3L] <- NA; b$evenements$motif[6L] <- "deces_beneficiaire"
                           b$evenements$date_effet[6L] <- D("2026-03-01")
                           b$evenements <- rbind(b$evenements, transform(b$evenements[4L, ], id_evenement = "EV7",
                             type_evenement = "cloture_dossier", motif = "depot_cdc", montant = NA, date_effet = D("2025-02-10"),
                             date_saisie = D("2025-02-11")), transform(b$evenements[2L, ], id_evenement = "EV8",
                             type_evenement = "cloture_dossier", motif = "regle", montant = NA, id_dossier = "DO3"))
                           b$prestations <- b$prestations[-1L, ]; b$evaluations_gestion <- NULL; b }))
verifier_egal("D06 : sortie et fin de service sans justificatif ; clôture regle sans prestation ; depot_cdc avec capital non détecté",
              ligne(r$controles, "D06", "evenements", "justificatif")$identifiants, "EV3;EV6;EV8")
ib <- avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b })
verifier_egal("D13 : sinistre décès sans instruction dont le dossier décès a une prestation capital",
              ligne(cb(ib)$controles, "D13", "sinistres", "date_instruction")$identifiants, "SI1")
verifier_egal("D13 sur la vue : au 2025-02-15, la prestation capital (réglée en mars) n'est pas visible",
              nrow(ligne(cb(ib, D("2025-02-15"))$controles, "D13", NULL)), 0L)
verifier_egal("D13 sur la vue : instruction postérieure à l'arrêté = instruction absente à l'arrêté",
              ligne(cb(avec(function(b) { b$prestations$date_reglement[2L] <- D("2025-01-30")
                                          b$prestations$date_saisie[2L] <- D("2025-01-30"); b }), D("2025-01-31"))$controles,
                    "D13", NULL)$identifiants, "SI1")
gb <- avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-06-01"); b$dossiers$id_garantie_souscrite[1L] <- "GS4"; b })
r <- cb(gb)
x <- ligne(r$controles, "D10b", "dossiers", "id_garantie_souscrite")
verifier("D10 (b) : version hors vigueur à la survenance : deux lignes de même clé (S et X), le signalement placé",
         nrow(x) == 2L && all(x$identifiants == "DO2") &&
           ligne(r$signalements, "D10b", "dossiers", "id_garantie_souscrite")$identifiants == "DO2")
r <- cb(avec(function(b) { b$dossiers <- b$dossiers[-1L, ]; b$beneficiaires <- b$beneficiaires[0L, ]
                           b$evenements <- b$evenements[-4L, ]; b$prestations <- b$prestations[-2L, ]; b }))
x <- ligne(r$signalements, "D10c", "dossiers", NA)
verifier("D10 (c) : dossier de rente d'éducation sans dossier décès du sinistre, garantie décès souscrite au contrat : signalement",
         nrow(x) == 1L && x$identifiants == "DO2")
verifier("D10 (c) : rien sur la base de référence (dossier décès DO1 du même sinistre)", !any(r0$controles$code == "D10c"))
sans_do1 <- function(b) { b$dossiers <- b$dossiers[-1L, ]; b$beneficiaires <- b$beneficiaires[0L, ]
                          b$evenements <- b$evenements[-4L, ]; b$prestations <- b$prestations[-2L, ]; b }
verifier("D10 (c) (A6) : garantie décès d'un autre collège, ou d'une version hors vigueur à la survenance : pas de signalement",
         !any(cb(avec(function(b) { b <- sans_do1(b); b$garanties_souscrites$college[1L] <- "cadres"
                                    b$affiliations$college <- "cadres"; b }))$controles$code == "D10c") &&
           !any(cb(avec(function(b) { b <- sans_do1(b); b$garanties_souscrites$date_fin[1L] <- D("2020-12-31"); b }))$controles$code == "D10c"))
verifier("D10 (c) (A6) : la garantie décès doit être retenue dans la vue (version d'effet postérieur à l'arrêté : rien)",
         !any(cb(avec(function(b) { b <- sans_do1(b); b$garanties_souscrites$date_effet[1L] <- D("2025-01-01"); b }),
                 D("2024-12-31"))$controles$code == "D10c"))

section("donnees : même bilan par lire_base() d'un CSV et par le data.frame (M144, M150)")
b <- avec(function(b) { b$sinistres$canal_declaration[1L] <- "courriel"; b$prestations$montant[1L] <- -5; b })
dossier <- tempfile("base-")
ecrire_base(b, dossier)
verifier_egal("bilan identique par le CSV et par le data.frame", cb(lire_base(dossier)), cb(b))
texte <- readLines(file.path(dossier, "assures.csv"), encoding = "UTF-8")
texte[3L] <- sub("^\"AS2\",\"M\"", "\"AS2\",\"\"", texte[3L])
writeLines(texte, file.path(dossier, "assures.csv"))
r <- cb(lire_base(dossier))
verifier("\"\" d'un CSV dans une colonne character : chaine_vide au bilan, sans interruption",
         refus(r, "chaine_vide", "assures", "sexe")$identifiants == "AS2")

section("donnees : reprise de l'audit (m2, m3, identifiants)")
r <- cb(avec(function(b) { b$dossiers$id_sinistre <- factor(b$dossiers$id_sinistre); b$evenements$id_dossier[1L] <- "DO3"; b }))
verifier("r2 : une clé détectée par une règle et non exécutée par une autre est dans les deux éléments (détection partielle, cause gardée)",
         nrow(ligne(r$controles, "hors_domaine", "evenements", "id_dossier")) == 1L &&
           ligne(r$controles, "hors_domaine", "evenements", "id_dossier")$identifiants == "EV1" &&
           identical(ligne(r$controles_non_executes, "hors_domaine", "evenements", "id_dossier")$cause, "type_incompatible"))
r <- cb(avec(function(b) { b$dossiers$id_sinistre <- factor(b$dossiers$id_sinistre); b }))
verifier("m2 : sans détection, la règle non exécutée reste dans controles_non_executes (pas de zéro rassurant)",
         nrow(ligne(r$controles_non_executes, "hors_domaine", "evenements", "id_dossier")) == 1L &&
           nrow(ligne(r$controles, "hors_domaine", "evenements", "id_dossier")) == 0L)
r <- cb(avec(function(b) { b$dossiers$id_sinistre <- factor(b$dossiers$id_sinistre); b$prestations$montant[1L] <- -5; b }))
verifier("r2 : une seule ligne non exécutée par (code, table, colonne), la première cause gardée",
         !anyDuplicated(r$controles_non_executes[, c("code", "table", "colonne")]) &&
           identical(ligne(r$controles_non_executes, "hors_domaine", "evenements", "id_dossier")$cause, "type_incompatible"))
b <- base_ref; b$assures$date_naissance[2L] <- as.Date("1900-06-01")
ctx <- ns$.contexte(b, d, list(date_extraction = A), A)
ns$.ajouter_constat(ctx, "D02c", "assures", "date_naissance", 2L, "R", "exacte")
ns$.ajouter_constat(ctx, "D02c", "assures", "date_naissance", 1L, "S", "exacte")
r <- ns$.bilan(ctx)
verifier("m3 : même code et même colonne sous deux traitements : deux lignes, un refus R et un signalement S",
         nrow(ligne(r$controles, "D02c", "assures", "date_naissance")) == 2L &&
           refus(r, "D02c", "assures", "date_naissance")$identifiants == "AS2" &&
           ligne(r$signalements, "D02c", "assures", "date_naissance")$identifiants == "AS1" && partition(r))
r <- cb(avec(function(b) { b$famille$id_membre <- "ME|1;x\\y"; b$famille <- rbind(b$famille, b$famille); b }))
verifier_egal("identifiants composites : « | », « ; » et « \\ » d'une valeur échappés",
              refus(r, "D01a", "famille")$identifiants, "ME\\x7c1\\x3bx\\\\y|2025-02-01")

section("donnees : déclarations (sous-schéma donnees, ADR 0010, point 17) et placement des constats (§ 3)")
# valeur par défaut de la forme du motif (dictionnaire 1.6, § 9 ; erratum v1.0.21 de la
# spécification de B2, § 2.3, #99) : `regle`, sauf les motifs à liste par clé, à décimal ou à
# catégorie
for (cas in list(
  list("exclusions, motif inconnu", list(exclusions = excl4("D99"))),
  list("exclusions, motif d'un défaut sans X (D03b)", list(exclusions = excl4("D03b"))),
  list("exclusions, sous-cas g de D10 (non attribué)", list(exclusions = excl4("D10g"))),
  list("exclusions, famille inconnue", list(exclusions = data.frame(motif = "D04a", famille = "autre", action = "exclure"))),
  list("exclusions, action inconnue", list(exclusions = data.frame(motif = "D04a", famille = "triangle", action = "garder"))),
  list("exclusions, deux lignes pour un (motif, famille)", list(exclusions = rbind(excl4("D04a"), excl4("D04a")[1L, ]))),
  list("exclusions, colonne en trop", list(exclusions = cbind(excl4("D04a"), poste = "tous"))),
  list("exclusions, valeur manquante", list(exclusions = transform(excl4("D04a"), action = NA_character_))),
  list("exclusions, liste incomplète", list(exclusions = list(list(motif = "D04a", famille = "triangle")))),
  list("exclusions, chaîne", list(exclusions = "D04a")),
  list("hypotheses, motif d'un défaut sans H (D04a)", list(hypotheses = hyp2("D04a"))),
  list("hypotheses, référentiel inconnu", list(hypotheses = hyp2("D03b", "ifrs17"))),
  list("hypotheses, deux lignes pour un (motif, referentiel, poste)", list(hypotheses = c(hyp2("D03b"), hyp2("D03b")))),
  list("seuils non nommés", list(seuils = list(1))),
  list("evaluations_gestion sans diagnostics", list(evaluations_gestion = list(autre = TRUE))),
  list("evaluations_gestion$diagnostics manquant", list(evaluations_gestion = list(diagnostics = NA))))) {
  verifier_egal(paste0("declarations, ", cas[[1L]], " : plan_invalide"),
                motif_de(cb(base_ref, declarations = cas[[2L]])), "plan_invalide")
}
verifier_egal("declarations admises : seuils nommés, evaluations_gestion$diagnostics, rubriques vides",
              motif_de(cb(base_ref, declarations = list(exclusions = list(), hypotheses = NULL, seuils = list(n = 1),
                                                        evaluations_gestion = list(diagnostics = TRUE)))), "aucun")
gX <- avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-06-01"); b })   # D10b sur DO2
verifier_egal("declarations : data.frame et liste de listes donnent le même bilan (sous-cas D10b admis)",
              cb(gX, declarations = list(exclusions = excl4("D10b"))),
              cb(gX, declarations = list(exclusions = lapply(1:4, function(i) as.list(excl4("D10b")[i, ])))))
oX <- avec(function(b) { b$prestations$id_dossier[1L] <- "DOX"; b$prestations$id_dossier[2L] <- NA
                         b$evenements$id_sinistre[1L] <- "SIX"; b$victimes$id_catastrophe <- "CAX"; b })
r <- cb(oX)
verifier_egal("bilan sans déclaration (M148) : declarations = NULL et list() identiques", cb(oX, declarations = list()), r)
x <- r$declarations_requises
verifier_egal("sans déclaration : un constat X attend une exclusion par famille de calcul, aucune exclusion placée",
              list(nrow(r$exclusions), unique(x$rubrique), x$cle[x$motif == "D04a"], x$nombre_lignes[x$motif == "D04a"],
                   x$nombre_lignes[x$motif == "D04b"], unique(x$traitements_admis)),
              list(0L, "exclusions", ns$FAMILLES_CALCUL, rep(2L, 4L), rep(2L, 4L), "X"))
r <- cb(oX, declarations = list(exclusions = rbind(excl4("D04a"), excl4("D04b", "conserver")[1:2, ])))
verifier_egal("exclusions déclarées : une ligne par (motif, famille, action), lignes et dossiers comptés ; familles sans déclaration en attente",
              list(paste(r$exclusions$motif, r$exclusions$famille, r$exclusions$action, r$exclusions$nombre_lignes,
                         r$exclusions$nombre_dossiers),
                   paste(r$declarations_requises$motif, r$declarations_requises$cle)),
              list(c(paste("D04a", ns$FAMILLES_CALCUL, "exclure 2 0"), "D04b engagement conserver 2 0", "D04b triangle conserver 2 0"),
                   c("D04b risque_en_cours", "D04b regle_comptable", "D12 engagement")))
# D12 sur EV3 (SI2 sans son entree_incapacite EV1, orpheline) : exclusion attendue pour engagement
# seulement (spécification `donnees` v1.6, § 8.8)
verifier("critère 7 (§ 4.6) : non_declaree seulement pour un (motif, famille) non couvert ; partition",
         setequal(unique(paste(r$enjeu$motif, r$enjeu$famille)[r$enjeu$action == "non_declaree" & r$enjeu$motif != "ensemble"]),
                  c("D04b risque_en_cours", "D04b regle_comptable", "D12 engagement")) && partition(r))
r <- cb(oX, D("2024-05-15"))
verifier_egal("orphelines X : seules les lignes de visibilité propre à l'arrêté sont traitées (au 2024-05-15 : aucune prestation, EV1 seul)",
              list(ligne(r$controles, "D04a", "prestations")$nombre, unique(ligne(r$declarations_requises, "D04a", champ = "motif")$nombre_lignes),
                   ligne(r$controles, "D04b", NULL)$nombre, unique(ligne(r$declarations_requises, "D04b", champ = "motif")$nombre_lignes)),
              list(2L, 0L, c(1L, 1L), 1L))
mX <- avec(function(b) { b$affiliations$salaire_reference <- NA_real_; b })   # D03c (X;H) sur AF1
r <- cb(mX)
verifier_egal("constat à choix (X;H) sans déclaration : chaque famille et chaque référentiel en attente, traitements admis X;H",
              paste(r$declarations_requises$rubrique, r$declarations_requises$cle, r$declarations_requises$traitements_admis),
              c(paste("exclusions", ns$FAMILLES_CALCUL, "X;H"), paste("hypotheses", ns$REFERENTIELS, "X;H")))
r <- cb(mX, declarations = list(hypotheses = hyp2("D03c")))
verifier("constat à choix couvert par l'hypothèse (deux référentiels) : hypotheses_defaut, aucune attente, aucun enjeu",
         identical(paste(r$hypotheses_defaut$motif, r$hypotheses_defaut$referentiel, r$hypotheses_defaut$nombre),
                   paste("D03c", ns$REFERENTIELS, 1L)) &&
           nrow(r$declarations_requises) == 0L && nrow(r$exclusions) == 0L && nrow(r$enjeu) == 0L && partition(r))
r <- cb(mX, declarations = list(exclusions = excl4("D03c")[1L, ]))
verifier_egal("constat à choix partiellement déclaré : exclusion placée, le reste en attente (une hypothèse avec l'exclusion : plan_invalide, D8)",
              list(nrow(r$exclusions), nrow(r$hypotheses_defaut), paste(r$declarations_requises$cle),
                   unique(r$enjeu$action[r$enjeu$famille == "engagement"]),
                   unique(r$enjeu$action[r$enjeu$famille == "triangle"])),
              list(1L, 0L, c("triangle", "risque_en_cours", "regle_comptable", "comptes_sociaux", "solvabilite_2"), "exclure",
                   "non_declaree"))
r <- cb(mX, declarations = list(hypotheses = hyp2("D03c", "comptes_sociaux")))
verifier_egal("constat à choix partiellement déclaré : hypothèse placée pour un référentiel, le reste en attente",
              list(nrow(r$exclusions), paste(r$hypotheses_defaut$referentiel), paste(r$declarations_requises$cle)),
              list(0L, "comptes_sociaux", c(ns$FAMILLES_CALCUL, "solvabilite_2")))
r <- cb(avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b }))
verifier_egal("H;S (D13) sans déclaration : hypothèse attendue par référentiel, traitements admis H;S, pas de signalement",
              list(paste(r$declarations_requises$rubrique, r$declarations_requises$cle, r$declarations_requises$traitements_admis),
                   any(r$signalements$code == "D13")),
              list(paste("hypotheses", ns$REFERENTIELS, "H;S"), FALSE))
r_nd <- cb(pb, A0)
r <- cb(pb, A0, declarations = list(hypotheses = hyp2("D02b")))
verifier("D02b à un arrêté antérieur, hypothèse déclarée pour les deux référentiels : placée, appliquée à la vue (plus de visibilité non déterminée D02b ni de fille recensée)",
         identical(r$hypotheses_defaut$nombre, c(5L, 5L)) && !any(r$declarations_requises$motif == "D02b") &&
           identical(paste(r$vue$visibilite_non_determinee$table, r$vue$visibilite_non_determinee$motif), "prestations D03g") &&
           any(r_nd$vue$visibilite_non_determinee$motif == "D02b") && partition(r))
r <- cb(pb, A0, declarations = list(hypotheses = hyp2("D02b", "comptes_sociaux")))
verifier("D02b, hypothèse déclarée pour un seul référentiel : vue inchangée, l'autre référentiel attendu",
         identical(r$vue, r_nd$vue) && identical(r$declarations_requises$cle[r$declarations_requises$motif == "D02b"], "solvabilite_2"))
ctx_h <- function(b, arrete, declarations) {
  ctx <- ns$.contexte(b, d, list(date_extraction = A), arrete)
  ctx$declarations <- ns$lire_declarations(declarations, d)
  ns$.refus_regle_b(ctx); ns$.initialiser_visibilite(ctx); ns$.regle_prealable(ctx); ns$.construire_vue(ctx)
  ctx
}
b <- avec(function(b) { b$evenements$date_saisie[2L] <- D("2024-05-01"); b$evenements$date_effet[2L] <- D("2024-06-15"); b })
verifier_egal("hypothèse de D02b appliquée : visibilité = max(saisie, effet) (événement saisi le 2024-05-01, effet le 2024-06-15)",
              c(ctx_h(b, D("2024-06-01"), list(hypotheses = hyp2("D02b")))$retenu$evenements[2L],
                ctx_h(b, D("2024-06-20"), list(hypotheses = hyp2("D02b")))$retenu$evenements[2L]), c(FALSE, TRUE))
r <- cb(pb, A, declarations = list(hypotheses = hyp2("D02b")))
verifier("D02b à l'extraction : signalement, l'hypothèse déclarée est sans objet (aucune ligne d'hypothèse)",
         "D02b" %in% r$signalements$code && nrow(r$hypotheses_defaut) == 0L)

section("donnees : vue provisoire, orphelines, nombre_visibles et nombre_dossiers (réserves Q, QC)")
r <- cb(avec(function(b) { b$catastrophes <- rbind(b$catastrophes, b$catastrophes); b }), A0)
verifier("règle P empêchée sur une table refusée en portée table (D01a de catastrophes) : vue non provisoire",
         !r$vue$provisoire && identical(ligne(r$controles_non_executes, "D02b", "catastrophes")$cause, "D01a"))
r <- cb(avec(function(b) { b$evenements$date_effet <- as.character(b$evenements$date_effet); b }), A0)
verifier("règle P empêchée sur une table lue par la vue (evenements.date_effet de type incompatible) : vue provisoire",
         isTRUE(r$vue$provisoire) && identical(ligne(r$controles_non_executes, "D02b", "evenements", "date_saisie")$cause,
                                               "type_incompatible"))
r <- cb(avec(function(b) { b$dossiers$id_sinistre[3L] <- "SIX"; b }))
verifier("dossier sans sinistre : aucun D04a ; D04b R de dossiers et refus induits des tables qui visent dossiers",
         !any(r$controles$code == "D04a") && identical(refus(r, "D04b", "dossiers", "id_sinistre")$identifiants, "DO3") &&
           refus(r, "D04b", "dossiers", "id_sinistre")$portee == "table" &&
           all(c("beneficiaires", "rentes", "evenements", "prestations", "evaluations_gestion") %in%
                 refus(r, "refus_induit", NULL)$table))
r <- cb(avec(function(b) { b$prestations$montant[3L] <- -750; b }), D("2025-03-15"))
x <- refus(r, "D09", "prestations", "montant")
verifier_egal("critère 5 (§ 2.5) : refus D09 d'une prestation saisie après l'arrêté : compté, nombre_visibles = 0 ; dossier rattaché par une ligne invisible : non rattaché à l'arrêté, nombre_dossiers 0 (#44, M219)",
              list(x$nombre, x$nombre_visibles, x$identifiants, x$nombre_dossiers), list(1L, 0L, "PR3", 0L))
b <- avec(function(b) { b$assures <- rbind(b$assures, b$assures[1L, ]); b })
verifier_egal("nombre_visibles (Q8 a) : assures visibles s'ils sont référencés par une ligne visible (CT1 en vigueur depuis 2015 ; avant : invisible)",
              c(refus(cb(b, A0), "D01a", "assures")$nombre_visibles, refus(cb(b), "D01a", "assures")$nombre_visibles,
                refus(cb(b, D("2014-06-30")), "D01a", "assures")$nombre_visibles), c(1L, 1L, 0L))
r <- cb(avec(function(b) { b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b }))
verifier_egal("nombre_dossiers d'un refus : dossiers rattachés distincts (D01a de SI1 : DO1, DO2 ; evenements induit : trois ; cotisations, evaluations_gestion : aucun)",
              c(refus(r, "D01a", "sinistres")$nombre_dossiers, refus(r, "refus_induit", "evenements")$nombre_dossiers,
                refus(r, "refus_induit", "evaluations_gestion")$nombre_dossiers), c(2L, 3L, 0L))

section("donnees : enjeu (§ 4, M151, M152)")
verifier("COMPOSANTES_ENJEU : liste fermée de huit composantes, dix couples (composante, unite) distincts",
         nrow(ns$COMPOSANTES_ENJEU) == 10L && length(unique(ns$COMPOSANTES_ENJEU$composante)) == 8L &&
           !anyDuplicated(ns$COMPOSANTES_ENJEU[, c("composante", "unite")]) &&
           all(ns$COMPOSANTES_ENJEU$unite %in% c("euro", "euro_par_an", "euro_par_jour")))
invariants_enjeu <- function(r) {
  e <- r$enjeu
  couple <- paste(e$composante, e$unite) %in% paste(ns$COMPOSANTES_ENJEU$composante, ns$COMPOSANTES_ENJEU$unite)
  na_ssi_cause <- identical(is.na(e$montant), !is.na(e$cause))
  m <- e[e$motif != "ensemble" & !is.na(e$montant), ]
  ens <- e[e$motif == "ensemble" & !is.na(e$montant), ]
  if (nrow(m) == 0L) return(all(couple) && na_ssi_cause && all(e$poste == "ensemble") && nrow(ens) == 0L)
  somme <- aggregate(montant ~ famille + action + garantie + composante + unite, data = m, FUN = sum)
  k <- match(paste(ens$famille, ens$action, ens$garantie, ens$composante, ens$unite),
             paste(somme$famille, somme$action, somme$garantie, somme$composante, somme$unite))
  all(couple) && na_ssi_cause && all(e$poste == "ensemble") &&
    all(is.na(k) | abs(ens$montant) <= abs(somme$montant[k]) + 1e-9)
}
r <- cb(gX, declarations = list(exclusions = excl4("D10b")))
x <- ligne(r$enjeu, "D10b", "dossiers", "id_garantie_souscrite", "motif")
x <- x[x$famille == "engagement" & x$garantie == "rente_education", ]
verifier_egal("critère 3 (§ 4.6) : dossier exclu (D10b, DO2 rente d'éducation) : paiements (PR3) et rente en vigueur (EV5 ; fin de service programmée en 2036)",
              paste(x$composante, x$unite, x$montant, x$nombre_dossiers, x$nombre_valeurs),
              c("paiements_cumules euro 750 1 1", "rente_annuelle_en_vigueur euro_par_an 3000 1 1"))
verifier_egal("exclusions : nombre de dossiers rattachés (D10b : DO2)", unique(r$exclusions$nombre_dossiers), 1L)
verifier("enjeu : action déclarée (exclure) pour chaque famille, aucune non_declaree ; invariants (§ 4.5)",
         setequal(unique(r$enjeu$action), "exclure") && setequal(unique(r$enjeu$famille), ns$FAMILLES_CALCUL) &&
           invariants_enjeu(r))
r0x <- cb(gX)
verifier("enjeu sans déclaration (M152) : action non_declaree pour chaque famille, mêmes montants qu'avec la déclaration",
         setequal(unique(r0x$enjeu$action), "non_declaree") &&
           identical(r0x$enjeu$montant, r$enjeu$montant) && invariants_enjeu(r0x))
verifier_egal("critère 2 (§ 4.6) : bilan identique avec ou sans T18 (hors tables_absentes)",
              cb(avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-06-01"); b$evaluations_gestion <- NULL; b }))[-11L],
              r0x[-11L])
r <- cb(oX)
x <- ligne(r$enjeu, "D04a", "prestations", "id_dossier", "motif")
x <- x[x$famille == "engagement" & x$garantie == "ensemble", ]
orph <- !(oX$prestations$id_dossier %in% oX$dossiers$id_dossier)
verifier_egal("critère 1 (§ 4.6) : prestations écartées (D04a) égales à un recalcul indépendant par jointure",
              list(x$composante, x$montant, x$nombre_valeurs, x$nombre_dossiers),
              list("prestations_ecartees", sum(oX$prestations$montant[orph]), sum(orph), 0L))
verifier("enjeu : une prestation orpheline n'a pas de garantie (non_rattache) ; table sans enjeu (designations) : aucune rangée",
         "non_rattache" %in% ligne(r$enjeu, "D04a", "prestations", NULL, "motif")$garantie &&
           !any(cb(avec(function(b) { b$designations$id_affiliation <- "AFX"; b }))$enjeu$table %in% "designations") &&
           "D04b" %in% cb(avec(function(b) { b$designations$id_affiliation <- "AFX"; b }))$declarations_requises$motif)
# ME1 conjoint (situation NA) : un enfant né après la survenance n'est plus rejeté (R11, M662, #90)
d2 <- avec(function(b) {
  b$garanties_souscrites$date_effet[3L] <- D("2025-06-01"); b$famille$date_naissance <- D("2025-03-01")
  b$famille$lien <- "conjoint"; b$famille$situation <- NA_character_; b
})
r <- cb(d2)
x <- r$enjeu[r$enjeu$famille == "engagement" & r$enjeu$garantie == "ensemble" & r$enjeu$composante == "paiements_cumules", ]
verifier_egal("critère 5 (§ 4.6) : dossier touché par D02a (famille) et D10b compté une fois dans la rangée ensemble",
              paste(x$motif, x$montant, x$nombre_dossiers), c("D02a 60750 2", "D10b 750 1", "ensemble 60750 2"))
verifier("invariants de l'enjeu sur plusieurs bilans (couples fermés, NA si et seulement si cause, ensemble au plus la somme)",
         invariants_enjeu(r) && invariants_enjeu(cb(mb)) && invariants_enjeu(cb(db)) && invariants_enjeu(cb(pb, A0)) &&
           invariants_enjeu(cb(multi)))
e1 <- avec(function(b) { b$evenements <- rbind(b$evenements, transform(b$evenements[4L, ], id_evenement = "EV7",
                                                                       date_saisie = D("2025-02-05"))); b })
x <- cb(e1)$enjeu
x <- x[x$motif == "D01b" & x$famille == "engagement" & x$garantie == "deces", ]
verifier_egal("événement exclu seul (D01b, copie d'un fixation_capital) : montant propre en euros, capital fixé et paiements du dossier",
              paste(x$composante, x$unite, x$montant), c("paiements_cumules euro 60000", "capital_fixe euro 60000",
                                                         "montant_evenement euro 60000"))
e2 <- avec(function(b) { b$evenements <- rbind(b$evenements, transform(b$evenements[2L, ], id_evenement = "EV7",
                                                                       date_saisie = D("2024-06-15"))); b })
ij <- function(arrete) {
  x <- cb(e2, arrete)$enjeu
  x <- x[x$motif == "D01b" & x$famille == "engagement" & x$garantie == "incapacite", ]
  paste(x$composante, x$unite, x$montant, x$nombre_valeurs)
}
verifier_egal("indemnité journalière : en vigueur avant la sortie (2024-08-01), éteinte après (sortie du 2024-09-01) ; montant propre en euros par jour",
              list(ij(D("2024-08-01")), ij(A)),
              list(c("paiements_cumules euro 1240 1", "ij_en_vigueur euro_par_jour 40 1", "montant_evenement euro_par_jour 40 1"),
                   c("paiements_cumules euro 1240 1", "ij_en_vigueur euro_par_jour 0 0", "montant_evenement euro_par_jour 40 1")))
x <- cb(db)$enjeu
x <- x[x$table %in% "cotisations" & x$famille == "engagement" & x$garantie == "deces", ]
verifier_egal("cotisations exclues (D01b, copie d'une émission) : émises nettes et encaissées, sans dossier",
              paste(x$composante, x$montant, x$nombre_dossiers), c("cotisations_emises_nettes 1000 0", "cotisations_encaissees 0 0"))
r <- cb(avec(function(b) { b$prestations$montant[1L] <- -5; b }))
x <- ligne(r$enjeu, "D09", "prestations", "montant", "motif")
verifier("critère 4 (§ 4.6) : une composante qui lit une colonne refusée vaut NA, cause renseignée, et figure dans controles_non_executes",
         all(is.na(x$montant)) && all(x$cause == "D09") &&
           identical(ligne(r$controles_non_executes, "prestations_ecartees", "prestations", "montant")$cause, "D09") &&
           invariants_enjeu(r))
verifier_egal("enjeu : tri reproductible (lignes et colonnes des tables dans un autre ordre)",
              cb(lapply(d2, function(t) if (nrow(t) > 1L) t[rev(seq_len(nrow(t))), rev(names(t)), drop = FALSE] else t))$enjeu,
              r <- cb(d2)$enjeu)

section("donnees : reprise de (ii-b) (décisions D4 à D7, réserves d'actuary Q2 à Q11, constats M1 à M3, m1 à m3)")
valider <- function(declarations, b = base_ref, arrete = A) motif_de(cb(b, arrete, declarations = declarations))
verifier_egal("D8 : motif à traitement unique (D03c) déclaré en exclusion et en hypothèse : plan_invalide, quelles qu'en soient les familles (quatre, triangle seule) ou les référentiels",
              c(valider(list(exclusions = excl4("D03c"), hypotheses = hyp2("D03c")), mX),
                valider(list(exclusions = excl4("D03c")[2L, ], hypotheses = hyp2("D03c", "comptes_sociaux")), mX)),
              c("plan_invalide", "plan_invalide"))
verifier_egal("D8 : chacun des quatre motifs de la liste (D02a, D03a, D03c, D03f) déclaré dans les deux rubriques : plan_invalide (contrôle statique, sans constat) ; D03g n'y est plus (D11)",
              list(vapply(ns$.MOTIFS_TRAITEMENT_UNIQUE, function(m) {
                     valider(list(exclusions = excl4(m)[1L, ], hypotheses = hyp2(m)))
                   }, ""), valider(list(exclusions = excl4("D03g")[1L, ], hypotheses = hyp2("D03g")))),
              list(stats::setNames(rep("plan_invalide", 4L), c("D02a", "D03a", "D03c", "D03f")), "aucun"))
b13 <- avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b })   # D13 (H;S) sur SI1
r <- cb(b13, declarations = list(hypotheses = hyp2("D13", valeur = "signalement")))
verifier("D4 : signalement déclaré pour les deux référentiels : signalements, ni hypothèse ni attente",
         "D13" %in% r$signalements$code && nrow(r$hypotheses_defaut) == 0L && nrow(r$declarations_requises) == 0L && partition(r))
r <- cb(b13, declarations = list(hypotheses = c(hyp2("D13", "comptes_sociaux", "signalement"), hyp2("D13", "solvabilite_2"))))
verifier("D4 : signalement pour un référentiel, hypothèse pour l'autre : signalements et hypotheses_defaut (solvabilite_2)",
         "D13" %in% r$signalements$code && identical(r$hypotheses_defaut$referentiel, "solvabilite_2") &&
           nrow(r$declarations_requises) == 0L && partition(r))
r <- cb(b13, declarations = list(hypotheses = hyp2("D13", "comptes_sociaux", "signalement")))
verifier("D4 : signalement pour un seul référentiel : l'autre attendu, constat signalé",
         "D13" %in% r$signalements$code && identical(r$declarations_requises$cle, "solvabilite_2") && partition(r))
for (cas in list(
  list("signalement d'un motif sans S (D03c)", list(hypotheses = hyp2("D03c", valeur = "signalement"))),
  list("signalement et autre ligne pour un même (motif, referentiel)",
       list(hypotheses = c(hyp2("D13", "comptes_sociaux", "signalement"),
                           list(list(motif = "D13", referentiel = "comptes_sociaux", poste = "pm", valeur = "0.5"))))),
  list("D10 sans sous-cas en exclusion (m1)", list(exclusions = excl4("D10"))),
  list("D10 sans sous-cas en hypothèse (m1)", list(hypotheses = hyp2("D10"))),
  list("D07 sans sous-cas en hypothèse (lettrage du dictionnaire 1.6, M660)", list(hypotheses = hyp2("D07"))),
  list("D07 sans sous-cas en exclusion (lettrage du dictionnaire 1.6, M660)", list(exclusions = excl4("D07"))),
  list("D07 sans sous-cas en signalement (lettrage du dictionnaire 1.6, M660)", list(hypotheses = hyp2("D07", valeur = "signalement"))),
  list("D11 sans sous-cas en exclusion (dictionnaire 1.6, M675)", list(exclusions = excl4("D11"))),
  list("hypothèse de D07b (X ou S, sans H)", list(hypotheses = hyp2("D07b"))),
  list("signalement de D01b (S cumulatif, traitements X;S, M692)", list(hypotheses = hyp2("D01b", valeur = "signalement"))),
  list("exclusion de D03a pour la famille triangle (Q2)", list(exclusions = excl4("D03a"))),
  list("exclusion de D12 pour la famille triangle (Q2)", list(exclusions = excl4("D12")[2L, ])),
  list("D02b, valeurs différentes entre référentiels (Q4)",
       list(hypotheses = list(list(motif = "D02b", referentiel = "comptes_sociaux", poste = "tous", valeur = "max"),
                              list(motif = "D02b", referentiel = "solvabilite_2", poste = "tous", valeur = "autre")))),
  list("D02b, poste autre que tous (Q4)",
       list(hypotheses = list(list(motif = "D02b", referentiel = "comptes_sociaux", poste = "pm", valeur = "regle")))),
  list("D02a, valeurs différentes entre référentiels (M717)",
       list(hypotheses = list(list(motif = "D02a", referentiel = "comptes_sociaux", poste = "tous", valeur = "regle"),
                              list(motif = "D02a", referentiel = "solvabilite_2", poste = "tous", valeur = "autre")))),
  list("D02a, poste autre que tous, pour un seul poste (M717)",
       list(hypotheses = lapply(ns$REFERENTIELS, function(r) list(motif = "D02a", referentiel = r,
                                                                  poste = "capitaux_non_reclames", valeur = "regle")))),
  list("D02a, poste tous pour un référentiel et poste autre pour l'autre (M717)",
       list(hypotheses = list(list(motif = "D02a", referentiel = "comptes_sociaux", poste = "tous", valeur = "regle"),
                              list(motif = "D02a", referentiel = "solvabilite_2", poste = "pm", valeur = "regle")))),
  list("D03g, signalement déclaré (Q4)", list(hypotheses = hyp2("D03g", valeur = "signalement"))),
  list("D03g, action conserver (D5)", list(exclusions = excl4("D03g", "conserver"))),
  list("délai de D03g négatif (D5)", list(seuils = list(d03g_delai_jours = list(prestations = -1)))),
  list("délai de D03g pour une table hors D03g (D5)", list(seuils = list(d03g_delai_jours = list(cotisations = 30)))),
  list("délai de D03g non entier (D5)", list(seuils = list(d03g_delai_jours = list(prestations = 1.5)))),
  list("délai de D03g non nommé (D5)", list(seuils = list(d03g_delai_jours = list(30)))))) {
  verifier_egal(paste0("declarations, ", cas[[1L]], " : plan_invalide"), valider(cas[[2L]]), "plan_invalide")
}
verifier_egal("declarations admises : D02a poste tous, même valeur pour les deux référentiels (M717)",
              valider(list(hypotheses = hyp2("D02a"))), "aucun")
verifier_egal("declarations admises : D02b même valeur pour les deux référentiels, délai de D03g nommé par table",
              valider(list(hypotheses = hyp2("D02b"), seuils = list(d03g_delai_jours = list(prestations = 30, contrats = 0)))),
              "aucun")
r <- cb(mb)
x <- ligne(r$declarations_requises, "D03a", champ = "motif")
verifier_egal("Q2 : D03a sans déclaration : exclusion attendue pour trois familles (triangle traité S, hors attente et hors enjeu)",
              list(x$cle[x$rubrique == "exclusions"], any(r$enjeu$motif == "D03a" & r$enjeu$famille == "triangle")),
              list(setdiff(ns$FAMILLES_CALCUL, "triangle"), FALSE))
r <- cb(mb, declarations = list(exclusions = excl4("D03a")[-2L, ]))
verifier("Q2 : D03a exclu pour les trois autres familles : couvert, aucune attente pour D03a",
         identical(unique(ligne(r$exclusions, "D03a", champ = "motif")$famille), setdiff(ns$FAMILLES_CALCUL, "triangle")) &&
           !any(r$declarations_requises$motif == "D03a") && partition(r))
seuils_requis <- function(r) sort(r$declarations_requises$cle[r$declarations_requises$rubrique == "seuils"])
r <- cb(pb, A0)
verifier_egal("Q6 : sans déclaration à un arrêté antérieur, le délai de D03g est attendu par table (rubrique seuils, seule ligne seuils)",
              seuils_requis(r), c("d03g_delai_jours$affiliations", "d03g_delai_jours$prestations"))
verifier("Q6 : aucune ligne seuils à l'extraction (D03g signalé) ni sur les bases sans D03g",
         all(vapply(list(cb(pb), cb(mb), cb(db), cb(multi), cb(oX), cb(mb, A0)), function(r) length(seuils_requis(r)) == 0L, NA)))
dec_h <- function(delai) list(hypotheses = c(hyp2("D02b"), hyp2("D03g")), seuils = list(d03g_delai_jours = delai))
r <- cb(pb, A0, declarations = dec_h(list(prestations = 30, affiliations = 0)))
ctx <- ctx_h(pb, A0, dec_h(list(prestations = 30, affiliations = 0)))
verifier("D5 : hypothèse de D03g déclarée avec délai : appliquée à la vue (PR1 : ouverture de DO3 le 2024-03-07 + 30 jours ; fin d'AF1 : date_fin + 0), placée, vue non provisoire",
         identical(ctx$date_g$prestations[1L], as.numeric(D("2024-04-06"))) &&
           identical(ctx$partie_h$affiliations[1L], as.numeric(D("2026-06-30"))) && isTRUE(ctx$retenu$prestations[1L]) &&
           identical(ligne(r$hypotheses_defaut, "D03g", champ = "motif")$nombre, c(2L, 2L)) &&
           nrow(r$declarations_requises) == 0L && !r$vue$provisoire && partition(r))
ctx <- ctx_h(pb, D("2024-04-01"), dec_h(list(prestations = 30, affiliations = 0)))
verifier("D5 : hypothèse de D03g : la prestation n'est pas visible avant la date retenue (2024-04-01 < 2024-04-06)",
         identical(ctx$retenu$prestations[1L], FALSE))
r <- cb(pb, A0, declarations = dec_h(list(affiliations = 0)))
verifier("D5 : hypothèse de D03g sans le délai d'une table : ses lignes restent de visibilité non déterminée, l'hypothèse n'est pas placée pour elle, délai attendu",
         identical(seuils_requis(r), "d03g_delai_jours$prestations") &&
           identical(ligne(r$hypotheses_defaut, "D03g", champ = "motif")$nombre, c(1L, 1L)) &&
           any(r$vue$visibilite_non_determinee$table == "prestations" & r$vue$visibilite_non_determinee$motif == "D03g") &&
           r$vue$provisoire && partition(r))
r <- cb(pb, A0, declarations = list(hypotheses = hyp2("D02b"), exclusions = excl4("D03g")))
ctx <- ctx_h(pb, A0, list(hypotheses = hyp2("D02b"), exclusions = excl4("D03g")))
x <- r$enjeu[r$enjeu$table %in% "prestations" & r$enjeu$motif == "D03g" & r$enjeu$garantie == "ensemble", ]
verifier("D5, D9 : exclusion de D03g pour les quatre familles : la ligne entière sort de la vue, placée dans exclusions, enjeu chiffré (PR1 : 1240) ; la fin d'AF1 (partie de ligne) attend l'hypothèse et son délai ; masquée de façon déterminée (date_fin 2026-06-30 > A0), elle n'est pas inscrite et la vue n'est pas provisoire (v1.5, #43)",
         identical(ctx$retenu$prestations[1L], FALSE) && nrow(ligne(r$exclusions, "D03g", champ = "motif")) == 4L &&
           identical(unique(x$action), "exclure") && identical(unique(x$montant), 1240) &&
           identical(paste(r$declarations_requises$rubrique, r$declarations_requises$cle, r$declarations_requises$traitements_admis),
                     c("hypotheses comptes_sociaux H", "hypotheses solvabilite_2 H", "seuils d03g_delai_jours$affiliations NA")) &&
           nrow(r$vue$visibilite_non_determinee) == 0L && !r$vue$provisoire && partition(r))
r <- cb(pb, A0, declarations = list(hypotheses = hyp2("D02b"), exclusions = excl4("D03g")[1:3, ]))
x <- ligne(r$declarations_requises, "D03g", champ = "motif")
verifier("D5 : exclusion de D03g incomplète (trois familles) : non appliquée ni placée, la famille manquante, les référentiels et le délai attendus",
         !any(r$exclusions$motif == "D03g") && identical(unique(x$cle[x$rubrique == "exclusions"]), "regle_comptable") &&
           setequal(x$cle[x$rubrique == "hypotheses"], ns$REFERENTIELS) && length(seuils_requis(r)) == 2L &&
           r$vue$provisoire && !any(r$enjeu$motif == "D03g" & r$enjeu$action == "exclure"))
provisoire_requiert <- function(r) !(nrow(r$vue$visibilite_non_determinee) > 0L) || nrow(r$declarations_requises) > 0L
verifier("Q5 : une vue provisoire par visibilité non déterminée a toujours une déclaration requise (bases et arrêtés du lot)",
         all(vapply(list(pb, mb, db, multi, oX, gX, b13, mX), function(b) {
           all(vapply(list(A0, D("2024-05-15")), function(a) provisoire_requiert(cb(b, a)), NA))
         }, NA)) && provisoire_requiert(cb(pb, A0, declarations = list(hypotheses = hyp2("D02b")))))
verifier_egal("Q8 (a), M2 : la fille d'une ligne invisible n'est pas comptée visible, avec ou sans hypothèse de D02b (bénéficiaire de DO1, sinistre saisi après l'arrêté)",
              lapply(list(NULL, list(hypotheses = hyp2("D02b"))), function(dec) {
                x <- refus(cb(b8, A0, declarations = dec), "D01a", "beneficiaires")
                c(x$nombre_visibles, x$nombre_dossiers)
              }), list(c(0L, 0L), c(0L, 0L)))
b10 <- avec(function(b) { b$garanties_souscrites$date_effet[2L] <- D("2024-06-01")   # D10b sur DO3 (incapacite)
  b$sinistres$date_saisie[2L] <- D("2024-03-04"); b$prestations$date_saisie[1L] <- NA; b })   # D02b de SI2, D03g de PR1
r <- cb(b10, A0, declarations = list(hypotheses = hyp2("D02b")))
x <- ligne(r$enjeu, "D10b", "dossiers", champ = "motif")
x <- x[x$famille == "engagement" & x$garantie == "incapacite", ]
verifier_egal("Q8 (b) : porteur dont une prestation est de visibilité non déterminée (PR1, D03g) : montant et nombre_valeurs NA, cause visibilite_non_determinee",
              paste(x$composante, x$montant, x$nombre_valeurs, x$cause),
              c("paiements_cumules NA NA visibilite_non_determinee", "ij_en_vigueur 0 0 NA"))
verifier("Q8 (b) : la visibilité non déterminée ne va pas dans controles_non_executes ; invariants de l'enjeu",
         !any(r$controles_non_executes$cause == "visibilite_non_determinee") && invariants_enjeu(r))
r <- cb(avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-06-01"); b$evenements$montant[4L] <- -60000; b }))
x <- r$enjeu[r$enjeu$motif == "D10b" & r$enjeu$famille == "engagement" & r$enjeu$garantie == "ensemble", ]
# #72 : le montant refusé (D09) de EV4, fixation du capital de DO1, est de portée ligne ; DO2
# (seul dossier de l'écart D10b) ne lit pas EV4 : ses composantes sont chiffrées, aucune ligne de
# composante dans controles_non_executes (avant #72 : composantes 2 à 4 empêchées sans porteur,
# cause D09)
verifier_egal("Q10 : evenements.montant de EV4 (DO1) refusé, écart D10b sur DO2 (rente_education) qui ne lit pas EV4 : composantes chiffrées (750, 0, 3 000, 0), aucune ligne ij_en_vigueur dans controles_non_executes (#72 ; avant : NA, D09)",
              list(paste(x$composante, x$montant, x$cause), ligne(r$controles_non_executes, "ij_en_vigueur", "evenements", "montant")$cause),
              list(c("paiements_cumules 750 NA", "capital_fixe 0 NA", "rente_annuelle_en_vigueur 3000 NA", "ij_en_vigueur 0 NA"), character(0)))
r <- cb(avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-06-01"); b$garanties_souscrites$code_garantie[3L] <- "zzz"; b }))
x <- r$enjeu[r$enjeu$motif == "D10b" & r$enjeu$famille == "engagement", ]
# règle B à trois valeurs (#42, M217) : le code refusé de GS3 est inconnu ; D10 (a) sur
# prestations.type_prestation (PR3, arrérage de la rente de GS3) est écarté de la détection,
# prestations n'est plus refusée en portée table et son paiement (750) est lu (avant #42 :
# paiements NA, cause D10a)
verifier_egal("Q10 : garantie dont le code est refusé : non_rattache, composantes 2 à 4 NA (cause hors_domaine) ; paiements chiffrés (750), D10 (a) de prestations écarté par la règle B à trois valeurs (#42)",
              paste(x$garantie, x$composante, x$montant, x$cause),
              c("non_rattache paiements_cumules 750 NA", "ensemble paiements_cumules 750 NA", "ensemble capital_fixe NA hors_domaine",
                "ensemble rente_annuelle_en_vigueur NA hors_domaine", "ensemble ij_en_vigueur NA hors_domaine"))
rechute <- function(nouvelle_ouverture) avec(function(b) {
  b$evenements <- rbind(b$evenements, transform(b$evenements[2L, ], id_evenement = "EV7", date_saisie = D("2024-06-15")),
                        transform(b$evenements[3L, ], id_evenement = "EV8", type_evenement = "rechute", date_effet = D("2024-10-01"),
                                  date_saisie = D("2024-10-02"), motif = NA, justificatif = NA))
  if (nouvelle_ouverture) {
    b$evenements <- rbind(b$evenements, transform(b$evenements[2L, ], id_evenement = "EV9", date_effet = D("2024-10-01"),
                                                  date_saisie = D("2024-10-03"), montant = 45))
  }
  b })
ij_de <- function(b) { x <- cb(b)$enjeu
  x <- x[x$motif == "D01b" & x$famille == "engagement" & x$garantie == "incapacite" & x$composante == "ij_en_vigueur", ]
  c(x$montant, x$nombre_valeurs) }
verifier_egal("Q11 : indemnité journalière éteinte par la sortie ; une rechute seule ne la rallume pas, une nouvelle ouverture postérieure la rallume (45 par jour)",
              list(ij_de(rechute(FALSE)), ij_de(rechute(TRUE))), list(c(0, 0L), c(45, 1L)))
r <- cb(avec(function(b) { b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b }))
y <- r$enjeu[r$enjeu$motif == "D01a" & r$enjeu$garantie == "ensemble", ]
verifier_egal("D7 : refus d'une clé (D01a de SI1) : le refus induit qu'il entraîne ne bloque pas son enjeu, la cascade est chiffrée",
              paste(y$composante, y$montant, y$nombre_dossiers, y$cause),
              c("paiements_cumules 60750 2 NA", "capital_fixe 60000 2 NA", "rente_annuelle_en_vigueur 3000 2 NA", "ij_en_vigueur 0 2 NA"))
r <- cb(avec(function(b) { b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b$affiliations$salaire_reference <- NA_real_; b }))
y <- r$enjeu[r$enjeu$motif == "D03c" & r$enjeu$famille == "engagement" & r$enjeu$garantie == "ensemble", ]
verifier("D7 : le refus induit issu d'un autre écart (D01a de sinistres) bloque l'enjeu d'une exclusion (D03c) qui lit dossiers",
         all(is.na(y$montant)) && all(y$cause == "refus_induit") && invariants_enjeu(r))
x <- cb(db)$enjeu
x <- x[x$motif == "ensemble" & x$famille == "engagement", ]
verifier_egal("M3 : rangée ensemble : un dossier rattaché par une prestation écartée n'est compté que pour prestations_ecartees, sans rangée de cotisations pour sa garantie",
              list(x$nombre_dossiers[x$garantie == "ensemble" & x$composante %in% c("paiements_cumules", "prestations_ecartees")],
                   x$composante[x$garantie == "incapacite"]),
              list(c(0L, 1L), "prestations_ecartees"))
b3 <- avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-06-01")
  p <- b$prestations[rep(3L, 3L), ]; p$id_prestation <- c("PR3", "PR4", "PR5"); p$montant <- c(0.1, 0.2, 0.3)
  b$prestations <- rbind(b$prestations[1:2, ], p); b })
verifier_egal("m3 : sommes de l'enjeu indépendantes de l'ordre des lignes (0,1 + 0,2 + 0,3 en double précision)",
              cb(lapply(b3, function(t) if (nrow(t) > 1L) t[rev(seq_len(nrow(t))), , drop = FALSE] else t)), cb(b3))

section("donnees : reprise de (ii-c) (décisions D8 à D10, réserves d'actuary Q2 à Q13, constats c1 à c3)")
for (cas in list(
  list("signalement de D03a (S pour la famille triangle seulement)", list(hypotheses = hyp2("D03a", valeur = "signalement"))),
  list("signalement de D11 (S cumulatif)", list(hypotheses = hyp2("D11a", valeur = "signalement"))),
  list("signalement de D12 (S pour la famille triangle seulement)", list(hypotheses = hyp2("D12", valeur = "signalement"))),
  list("signalement de D02c (S cumulatif)", list(hypotheses = hyp2("D02c", valeur = "signalement"))),
  list("signalement de D09", list(hypotheses = hyp2("D09", valeur = "signalement"))),
  list("signalement de D10b (S automatique, c3)", list(hypotheses = hyp2("D10b", valeur = "signalement"))),
  list("hypothèse de D10b (S + X, c3)", list(hypotheses = hyp2("D10b"))),
  list("hypothèse de D10e (X, c3)", list(hypotheses = hyp2("D10e"))),
  list("exclusion de D10c (S, c3)", list(exclusions = excl4("D10c"))),
  list("exclusion de D10f (H ou S, c3)", list(exclusions = excl4("D10f"))),
  list("exclusion de D10a (R, c3)", list(exclusions = excl4("D10a"))))) {
  verifier_egal(paste0("declarations, ", cas[[1L]], " : plan_invalide"), valider(cas[[2L]]), "plan_invalide")
}
# Listes dérivées de defauts.csv (dictionnaire 1.6, P7, P8 ; spécification `donnees` v1.9, § 9.6) :
# égales aux listes tenues à la main à a5e8970 (écrites ici), aux changements de l'erratum du
# projet de dictionnaire 1.6, § 11.3 (b), près : D07 remplacé par D07a, D07b et D07c dans les
# motifs à signalement alternatif ; sous-cas de D07 et de D11 ajoutés aux sous-cas lettrés ;
# traitements comparés comme ensembles (le CSV écrit X;S pour D10b, la liste S;X)
ensembles <- function(x) lapply(x, function(t) sort(ns$eclater_champ(t)))
a5e_exceptions <- data.frame(motif = c("D03a", rep("D12", 3L)), famille = c("triangle", "triangle", "risque_en_cours", "regle_comptable"),
                             stringsAsFactors = FALSE)
a5e_signalement <- c("D05", "D06", "D07", "D08", "D10f", "D13", "D14")
a5e_sous_cas_d10 <- c(D10a = "R", D10b = "S;X", D10c = "S", D10d = "S", D10e = "X", D10f = "H;S", D10h = "R")
verifier_egal("listes dérivées de defauts.csv (P7, P8) = listes de a5e8970 aux changements du § 11.3 (b) près : exceptions de famille égales ; signalement alternatif : D07 -> D07a, D07b, D07c ; sous-cas : D10a à D10h égaux (ensembles), D07a à D07c et D11a à D11c ajoutés ; codes à sous-cas D07, D10, D11",
              list(ns$.exceptions_famille(d), ns$.motifs_signalement(d), ensembles(ns$.traitements_sous_cas(d)), ns$.codes_a_sous_cas(d)),
              list(a5e_exceptions, append(setdiff(a5e_signalement, "D07"), D07S, after = 2L),
                   ensembles(c(c(D07a = "H;S", D07b = "X;S", D07c = "H;S"), a5e_sous_cas_d10, c(D11a = "X;S", D11b = "X;S", D11c = "X;S"))),
                   c("D07", "D10", "D11")))
verifier_egal("declarations admises : signalement des motifs à signalement alternatif (D05, D06, D07a, D07b, D07c, D08, D10f, D13, D14), hypothèse de D10f, exclusion de D10b et D10e",
              c(vapply(ns$.motifs_signalement(d), function(m) valider(list(hypotheses = hyp2(m, valeur = "signalement"))), ""),
                valider(list(hypotheses = hyp2("D10f"), exclusions = rbind(excl4("D10b"), excl4("D10e"))))),
              c(stats::setNames(rep("aucun", 9L), ns$.motifs_signalement(d)), "aucun"))
verifier_egal("declarations des sous-cas lettrés de D07 et de D11 (dictionnaire 1.6) : D07a et D07c en hypothèse, D07b et D11a à D11c en exclusion : admises",
              c(valider(list(hypotheses = c(hyp2("D07a"), hyp2("D07c")))),
                valider(list(exclusions = rbind(excl4("D07b"), excl4("D11a"), excl4("D11b"), excl4("D11c"))))),
              c("aucun", "aucun"))
r <- cb(mb)
verifier("Q2 : D03a écrit dans signalements dès sa détection (part S de la famille triangle), sans déclaration ; attente pour X ou H (traitements admis X;H)",
         nrow(ligne(r$signalements, "D03a", "assures", "date_naissance")) == 1L &&
           identical(unique(ligne(r$declarations_requises, "D03a", champ = "motif")$traitements_admis), "X;H") && partition(r))
r <- cb(mb, declarations = list(hypotheses = hyp2("D03a")))
verifier("Q2 : D03a couvert par l'hypothèse : hypotheses_defaut et signalements (deux constats de même clé), aucune attente pour D03a",
         nrow(ligne(r$hypotheses_defaut, "D03a", champ = "motif")) == 2L && nrow(ligne(r$signalements, "D03a")) == 1L &&
           !any(r$declarations_requises$motif == "D03a") && partition(r))
c9 <- avec(function(b) { b$contrats$date_fin[1L] <- D("2026-06-30"); b$contrats$motif_fin[1L] <- "resiliation_adherent"; b })
# même partie, de date_fin au plus A0 : de visibilité non déterminée sans hypothèse (v1.5, #43)
r <- cb(c9, A0, declarations = list(exclusions = excl4("D03g")))
verifier_egal("D9 : fin de CT1 sans date de saisie (partie de ligne), exclusion de D03g déclarée : la partie n'est pas exclue (la ligne reste dans la vue), elle attend l'hypothèse et son délai ; date_fin 2026-06-30 > A0 : partie masquée de façon déterminée, non inscrite, vue non provisoire (v1.5, #43)",
              list(nrow(r$exclusions), nrow(r$enjeu),
                   paste(r$declarations_requises$rubrique, r$declarations_requises$cle, r$declarations_requises$traitements_admis),
                   paste(r$vue$visibilite_non_determinee$table, r$vue$visibilite_non_determinee$colonne), r$vue$provisoire,
                   isTRUE(ctx_h(c9, A0, list(exclusions = excl4("D03g")))$retenu$contrats[1L])),
              list(0L, 0L, c("hypotheses comptes_sociaux H", "hypotheses solvabilite_2 H", "seuils d03g_delai_jours$contrats NA"),
                   character(0), FALSE, TRUE))
r <- cb(c9b, A0, declarations = list(exclusions = excl4("D03g")))
verifier_egal("D9 : même partie, date_fin 2025-03-01 au plus A0 : de visibilité non déterminée, inscrite sous sa colonne, vue provisoire (v1.5, #43, V9)",
              list(paste(r$vue$visibilite_non_determinee$table, r$vue$visibilite_non_determinee$colonne), r$vue$provisoire),
              list("contrats date_saisie_fin", TRUE))
r <- cb(c9, A0, declarations = list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(contrats = 10))))
verifier("D9 : la même partie sous l'hypothèse de D03g et son délai : connue à date_fin + délai, placée, vue non provisoire",
         identical(r$hypotheses_defaut$nombre, c(1L, 1L)) && nrow(r$declarations_requises) == 0L && !r$vue$provisoire &&
           identical(ctx_h(c9, A0, list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(contrats = 10))))$partie_h$contrats[1L],
                     as.numeric(D("2026-07-10"))))
e4 <- avec(function(b) { b$evenements$date_saisie[4L] <- NA; b })   # EV4 fixation_capital, effet 2025-02-01
montant_ev4 <- function(r) { x <- r$enjeu
  x <- x[x$table %in% "evenements" & x$motif == "D03g" & x$famille == "engagement" & x$garantie == "ensemble" &
           x$composante == "montant_evenement" & x$unite == "euro", ]
  c(x$montant, x$nombre_valeurs) }
verifier_egal("Q4 : ligne exclue de D03g (EV4, effet 2025-02-01) : visible pour l'enjeu à sa date d'effet, non avant (A1 = 2025-01-25 : 0 ; A0 : 60000)",
              list(montant_ev4(cb(e4, D("2025-01-25"), declarations = list(exclusions = excl4("D03g")))),
                   montant_ev4(cb(e4, A0, declarations = list(exclusions = excl4("D03g"))))),
              list(c(0, 0L), c(60000, 1L)))
verifier_egal("Q8 : enjeu non déclaré d'un écart de D03g calculé pour montrer l'exposition avant le choix (même règle de visibilité : EV4 à A1 et à A0 ; PR1 à A0 et au 2024-06-15)",
              list(montant_ev4(cb(e4, D("2025-01-25"))), montant_ev4(cb(e4, A0)),
                   lapply(list(A0, D("2024-06-15")), function(a) {
                     x <- cb(avec(function(b) { b$prestations$date_saisie[1L] <- NA; b }), a)$enjeu
                     x <- x[x$motif == "D03g" & x$famille == "engagement" & x$garantie == "ensemble", ]
                     paste(x$action, x$montant, x$nombre_valeurs, x$cause)
                   })),
              list(c(0, 0L), c(60000, 1L), list("non_declaree 1240 1 NA", "non_declaree 0 0 NA")))
r <- cb(o5, A0, declarations = dec5)
verifier_egal("Q5 : hypothèse de D03g dont la date ne se calcule pas (PR1 orpheline sans date propre) : hors de hypotheses_defaut (PR2 seule), ligne non déterminée, exclusion attendue (X) pour chaque famille",
              list(r$hypotheses_defaut$nombre, paste(r$vue$visibilite_non_determinee$table, r$vue$visibilite_non_determinee$identifiants),
                   paste(r$declarations_requises$rubrique, r$declarations_requises$cle, r$declarations_requises$traitements_admis,
                         r$declarations_requises$nombre_lignes), r$vue$provisoire),
              list(c(1L, 1L), "prestations PR1", paste("exclusions", ns$FAMILLES_CALCUL, "X", 1L), TRUE))
provisoire_garanti <- function(r) !isTRUE(r$vue$provisoire) || nrow(r$declarations_requises) > 0L || nrow(r$refus_tables) > 0L
verifier("c1, Q5 : toute vue provisoire porte une déclaration requise ou un refus R (visibilité non déterminée, hypothèse non calculable, règle P empêchée : evenements.date_effet et sinistres.date_declaration de type incompatible ; dossiers.date_ouverture manquante : ligne de visibilité non déterminée, #33)",
         provisoire_requiert(r) && r$vue$provisoire && nrow(r$declarations_requises) > 0L &&
           all(vapply(list(cb(o5, A0, declarations = dec5),
                           cb(avec(function(b) { b$evenements$date_effet <- as.character(b$evenements$date_effet); b }), A0),
                           cb(avec(function(b) { b$sinistres$date_declaration <- as.character(b$sinistres$date_declaration); b }), A0),
                           cb(avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b }), A0),
                           cb(pb, A0), cb(pb, D("2024-05-15")), cb(c9b, A0, declarations = list(exclusions = excl4("D03g")))),
                      function(r) isTRUE(r$vue$provisoire) && provisoire_garanti(r), NA)))
f9 <- avec(function(b) { f2 <- b$famille; f2$date_saisie <- D("2025-03-01"); b$famille$lien <- "zzz"; b$famille <- rbind(b$famille, f2); b })
verifier_egal("Q9 : nombre_visibles de famille : seule la version valable à l'arrêté compte (ME1 hors domaine le 2025-02-01, remplacée le 2025-03-01 : 0 à A0, 1 au 2025-02-15)",
              c(refus(cb(f9, A0), "hors_domaine", "famille", "lien")$nombre_visibles,
                refus(cb(f9, D("2025-02-15")), "hors_domaine", "famille", "lien")$nombre_visibles), c(0L, 1L))
u11 <- avec(function(b) { b$garanties_souscrites$code_garantie <- 1:4
  b$evenements <- rbind(b$evenements, transform(b$evenements[5L, ], id_evenement = "EV7", date_saisie = D("2025-02-15")),
                        transform(b$evenements[2L, ], id_evenement = "EV8", date_saisie = D("2024-06-15"))); b })
x <- cb(u11)$enjeu
x <- x[x$table %in% "evenements" & x$motif == "D01b" & x$famille == "engagement" & x$garantie == "ensemble" &
         x$composante == "montant_evenement", ]
verifier_egal("Q11 : unité d'un événement de service lue sur id_rente, sans la garantie (code_garantie illisible) : euro_par_an 3000 (EV7, rente), euro_par_jour 40 (EV8, dossier incapacite)",
              paste(x$unite, x$montant, x$nombre_valeurs, x$cause), c("euro 0 0 NA", "euro_par_an 3000 1 NA", "euro_par_jour 40 1 NA"))
g13 <- avec(function(b) { b$garanties_souscrites$date_effet[3L] <- D("2025-06-01")   # D10b sur DO2
  b$evenements <- rbind(b$evenements,
    transform(b$evenements[6L, ], id_evenement = "EV7", date_effet = D("2025-06-01"), date_saisie = D("2025-06-02")),
    transform(b$evenements[5L, ], id_evenement = "EV8", date_effet = D("2025-09-01"), date_saisie = D("2025-09-02"), montant = 3500))
  b })
rente13 <- function(a) { x <- cb(g13, a)$enjeu
  x <- x[x$motif == "D10b" & x$famille == "engagement" & x$garantie == "rente_education" & x$composante == "rente_annuelle_en_vigueur", ]
  c(x$montant, x$nombre_valeurs) }
verifier_egal("Q13 : rente éteinte par fin_service (2025-06-01), rallumée par une nouvelle ouverture postérieure (2025-09-01, 3500 par an)",
              list(rente13(D("2025-07-01")), rente13(A)), list(c(0, 0L), c(3500, 1L)))
verifier("Q12, Q13 : définitions des composantes 3 et 4 : règle d'ordre du § 4.2 (réouverture et rechute)",
         grepl("dernier dans l'ordre", ns$COMPOSANTES_ENJEU$definition[3L], fixed = TRUE) &&
           grepl("rechute suivie d'une nouvelle ouverture", ns$COMPOSANTES_ENJEU$definition[4L], fixed = TRUE))
d01a <- function(t, i, f = identity) {
  x <- cb(avec(function(b) { b[[t]] <- rbind(b[[t]], f(b[[t]][i, ])); b }))$enjeu
  x <- x[x$motif == "D01a" & x$table %in% t & x$garantie == "ensemble", ]
  paste(x$composante, x$unite, x$montant, x$cause)
}
verifier_egal("D10 : le doublon de clé qui constitue l'écart ne bloque pas son enjeu (dossiers, evenements, prestations, cotisations, rentes dupliqués à l'identique : chiffrés ; la rente RE1 doublée comptée une fois, M1)",
              list(d01a("dossiers", 1L), d01a("evenements", 4L), d01a("prestations", 1L), d01a("cotisations", 1L),
                   d01a("rentes", 1L)),
              list(c("paiements_cumules euro 60000 NA", "capital_fixe euro 60000 NA", "rente_annuelle_en_vigueur euro_par_an 0 NA",
                     "ij_en_vigueur euro_par_jour 0 NA"),
                   c("paiements_cumules euro 60000 NA", "capital_fixe euro 60000 NA", "rente_annuelle_en_vigueur euro_par_an 0 NA",
                     "ij_en_vigueur euro_par_jour 0 NA", "montant_evenement euro 60000 NA", "montant_evenement euro_par_an 0 NA",
                     "montant_evenement euro_par_jour 0 NA"),
                   "prestations_ecartees euro 1240 NA",
                   c("cotisations_emises_nettes euro 1000 NA", "cotisations_encaissees euro 0 NA"),
                   c("paiements_cumules euro 750 NA", "capital_fixe euro 0 NA", "rente_annuelle_en_vigueur euro_par_an 3000 NA",
                     "ij_en_vigueur euro_par_jour 0 NA")))
verifier_egal("D10 : doublons qui divergent sur une colonne lue : la composante est sans valeur, cause D01a (garantie de DO1 divergente : composantes 2 à 4 ; montant de PR1 divergent : prestations_ecartees), les autres chiffrées",
              list(d01a("dossiers", 1L, function(x) transform(x, id_garantie_souscrite = "GS4")),
                   d01a("prestations", 1L, function(x) transform(x, montant = 1300))),
              list(c("paiements_cumules euro 60000 NA", "capital_fixe euro NA D01a", "rente_annuelle_en_vigueur euro_par_an NA D01a",
                     "ij_en_vigueur euro_par_jour NA D01a"),
                   "prestations_ecartees euro NA D01a"))
r <- cb(avec(function(b) { b$prestations <- rbind(b$prestations, b$prestations[1L, ]); b$affiliations$salaire_reference <- NA_real_; b }))
y <- r$enjeu[r$enjeu$motif == "D03c" & r$enjeu$famille == "engagement" & r$enjeu$garantie == "ensemble", ]
verifier("D10 : un autre refus direct (D01a de prestations) bloque toujours l'enjeu d'un autre écart (D03c) qui lit la table",
         identical(y$cause[y$composante == "paiements_cumules"], "D01a") && invariants_enjeu(r))

section("donnees : seconde reprise de (ii-c) (décisions D11 et D12, constat M1, réserves Q4, Q-b, Q2 (b), performance)")
# D11 : X et H de D03g déclarés ensemble : X pour toutes les lignes entières, H pour les parties de ligne
dec11 <- list(hypotheses = hyp2("D03g"), exclusions = rbind(excl4("D04a", "conserver"), excl4("D03g")),
              seuils = list(d03g_delai_jours = list(prestations = 0)))
r <- cb(o5, A0, declarations = dec11)
verifier_egal("D11 : X et H de D03g ensemble (PR1 orpheline sans date propre, PR2) : les deux lignes entières exclues, aucune hypothèse placée, aucune attente, vue non provisoire",
              list(ligne(r$exclusions, "D03g", champ = "motif")$nombre_lignes, nrow(r$hypotheses_defaut), nrow(r$declarations_requises),
                   r$vue$provisoire, partition(r)),
              list(rep(2L, 4L), 0L, 0L, FALSE, TRUE))
c11 <- avec(function(b) { b$contrats$date_fin[1L] <- D("2026-06-30"); b$contrats$motif_fin[1L] <- "resiliation_adherent"
                          b$prestations$date_saisie[2L] <- NA; b })
r <- cb(c11, A0, declarations = list(hypotheses = hyp2("D03g"), exclusions = excl4("D03g"),
                                     seuils = list(d03g_delai_jours = list(contrats = 10))))
r2 <- cb(c11, A0, declarations = list(hypotheses = hyp2("D03g"), exclusions = excl4("D03g")))
verifier_egal("D11 : X et H ensemble, ligne entière (PR2) et partie de ligne (fin de CT1) : la ligne exclue, la partie sous l'hypothèse ; sans délai pour contrats, la partie attend son délai (date_fin 2026-06-30 > A0 : masquée de façon déterminée, non inscrite, v1.5, #43)",
              list(ligne(r$exclusions, "D03g", champ = "motif")$nombre_lignes, r$hypotheses_defaut$nombre, nrow(r$declarations_requises),
                   r$vue$provisoire, paste(r2$declarations_requises$rubrique, r2$declarations_requises$cle),
                   paste(r2$vue$visibilite_non_determinee$table, r2$vue$visibilite_non_determinee$colonne)),
              list(rep(1L, 4L), c(1L, 1L), 0L, FALSE, "seuils d03g_delai_jours$contrats", character(0)))
# Q2 (b) : ME1 orpheline sans date propre (non calculable par elle-même), BE1 sa fille sans date de saisie
r <- cb(q2, A0, declarations = list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(famille = 0, beneficiaires = 0))))
nd <- r$vue$visibilite_non_determinee
verifier_egal("Q2 (b) : sous l'hypothèse de D03g, la fille non calculable à cause de sa parente (BE1) n'attend aucune exclusion propre : parente_non_determinee ; seule ME1 attend X",
              list(unique(r$declarations_requises$nombre_lignes), unique(r$declarations_requises$traitements_admis),
                   nd$motif[nd$table == "famille"], nd$motif[nd$table == "beneficiaires"], nrow(r$hypotheses_defaut)),
              list(1L, "X", "D03g", "parente_non_determinee", 0L))
r <- cb(q2, A0, declarations = list(hypotheses = hyp2("D03g"), exclusions = excl4("D03g"),
                                    seuils = list(d03g_delai_jours = list(famille = 0, beneficiaires = 0))))
verifier("Q2 (b) : l'exclusion de D03g déclarée avec l'hypothèse (D11) résout la parente et sa fille",
         nrow(r$declarations_requises) == 0L && !r$vue$provisoire && nrow(r$vue$visibilite_non_determinee) == 0L)
# Q4 : la clé étrangère refusée qui constitue l'écart ne bloque pas son enjeu
r <- cb(avec(function(b) { b$dossiers$id_sinistre[3L] <- "SIX"; b$evenements$id_sinistre[2L] <- "SIX"; b }))
x <- r$enjeu[r$enjeu$motif == "D04b" & r$enjeu$table %in% "dossiers" & r$enjeu$garantie == "ensemble", ]
verifier_egal("Q4 : D04b sur dossiers.id_sinistre d'un dossier incapacite en service (DO3) : ij_en_vigueur chiffré (40 par jour), sans cause ; le lien n'est pas résolu",
              paste(x$composante, x$montant, x$cause),
              c("paiements_cumules 1240 NA", "capital_fixe 0 NA", "rente_annuelle_en_vigueur 0 NA", "ij_en_vigueur 40 NA"))
r <- cb(avec(function(b) { b$dossiers$id_sinistre[3L] <- "SIX"; b }))
x <- r$enjeu[r$enjeu$motif == "D04b" & r$enjeu$table %in% "dossiers" & r$enjeu$garantie == "ensemble", ]
verifier_egal("Q4 : le refus d'une autre colonne lue (evenements.id_dossier hors domaine) bloque toujours",
              x$cause[x$composante == "ij_en_vigueur"], "hors_domaine")
# Q-b : la cascade d'un écart D01a n'est pas chiffrée quand la table de l'écart porte un autre refus direct
r <- cb(avec(function(b) { b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b$sinistres$id_assure[2L] <- NA; b }))
x <- r$enjeu[r$enjeu$motif == "D01a" & r$enjeu$famille == "ensemble" & r$enjeu$garantie == "ensemble", ]
verifier_egal("Q-b : D01a de sinistres et manquant_obligatoire de sinistres.id_assure : l'autre refus direct bloque la cascade (composantes 1 à 4 sans valeur)",
              paste(x$composante, x$montant, x$cause),
              paste(ns$COMPOSANTES_ENJEU$composante[1:4], NA, "refus_induit"))
# D12 (M178, maintenue pour le défaut de forme par M199) : règle P empêchée par un défaut de
# forme à un arrêté antérieur sur une table lue par la vue : refus de portée table, code
# vue_empechee sur la table d'origine (dictionnaire 1.6, P12, M182 ; spécification `donnees`
# v1.9, § 9.1, C-VE1 à C-VE3), refus_induit sur ses filles. Un refus de valeur (d12$dossiers :
# dossiers.date_ouverture hors bornes, D02c ; avant le dictionnaire 1.6, 60b, la date manquante,
# devenue D03g, P18 (a)) n'en induit aucun : la ligne est de visibilité non déterminée (#33,
# section suivante)
origine_d12 <- function(r, t, code = "vue_empechee") refus(r, code, t)$origine
verifier_egal("D12, C-VE1 : défaut de forme : vue_empechee de portée table sur la table d'origine, origine la colonne qui empêche la règle P (evenements.date_effet, sinistres.date_declaration), sans refus_induit sur elle ; refus_induit sur les filles, origine la table ; refus de valeur (dossiers.date_ouverture hors bornes, D02c) : aucun refus de portée table (#33, M199)",
              list(origine_d12(cb(d12$evenements, A0), "evenements"), origine_d12(cb(d12$sinistres, A0), "sinistres"),
                   origine_d12(cb(d12$sinistres, A0), "dossiers", "refus_induit"), refus(cb(d12$sinistres, A0), "vue_empechee", "sinistres")$portee,
                   nrow(refus(cb(d12$sinistres, A0), "refus_induit", "sinistres")),
                   any(cb(d12$dossiers, A0)$refus_tables$motif %in% c("refus_induit", "vue_empechee"))),
              list("evenements.date_effet", "sinistres.date_declaration", "sinistres", "table", 0L, FALSE))
verifier("D12, C-VE2 : à l'arrêté égal à l'extraction (vue totale), ni vue_empechee ni refus induit ; la règle P empêchée garde sa cause d'origine",
         all(vapply(d12, function(b) !any(cb(b)$refus_tables$motif %in% c("refus_induit", "vue_empechee")), NA)) &&
           identical(ligne(cb(d12$evenements, A0)$controles_non_executes, "D02b", "evenements", "date_saisie")$cause,
                     "type_incompatible"))
# invariant de la vue provisoire (spécification v1.3, § 3.2 ; #33) : provisoire si et seulement
# si visibilite_non_determinee n'est pas vide ou une règle P a été empêchée par un défaut de
# forme (vue_empechee de portée table d'origine « table.colonne », dictionnaire 1.6 ; aucun
# refus_induit n'a une colonne pour origine) ; chaque ligne de
# visibilite_non_determinee a sa justification : D02b ou D03g, une ligne de
# declarations_requises du motif (origine NA) ; motif de refus, la ligne de refus_tables de
# même table, colonne (celle de l'origine) et motif ; parente_non_determinee, une parente
# (lien de la règle 1) de visibilité non déterminée (origine NA)
cas_d12 <- list(cb(d12$evenements, A0), cb(d12$sinistres, A0), cb(d12$dossiers, A0), cb(multi, A0),
                cb(d12$sinistres, D("2024-05-15")), cb(o5, A0, declarations = dec5), cb(q2, A0, declarations =
                  list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(famille = 0, beneficiaires = 0)))),
                cb(pb, A0), cb(c9b, A0, declarations = list(exclusions = excl4("D03g"))))
verifier("D12, #33 : toute vue provisoire l'est par une visibilité non déterminée justifiée ou par une règle P empêchée par un défaut de forme (invariant réécrit, spécification v1.3, § 3.2)",
         all(vapply(cas_d12, function(r) isTRUE(r$vue$provisoire) && invariant_vue(r), NA)))

section("donnees : refus de valeur sur une colonne lue par la vue, portée ligne (#33, M199 à M204)")
# Un refus de valeur identifié par ligne (manquant_obligatoire, hors_domaine, chaine_vide, D02c)
# sur une colonne lue par la vue (colonne de visibilité, ou lue par une règle P) fait passer la
# ligne, à un arrêté antérieur à l'extraction, en visibilité non déterminée (motif : code du
# refus ; origine : « table.colonne »), sans refus induit (spécification v1.3, § 2.2).
# Dictionnaire 1.6 (60b) : le manquant des colonnes de visibilité de date_ouverture,
# garanties_souscrites.date_effet, prestations.date_reglement et cotisations.date_mouvement relève
# de D03g ou de D03i (P18), non plus de manquant_obligatoire : le refus de valeur y est une date
# hors bornes (D02c, 1900-01-01) ; D03g et D03i : C60b-1 et C60b-2.
r33 <- lapply(v33, cb, arrete = A0)
# contexte complet jusqu'à la vue (règle B, refus, règle P, vue), sans déclaration
r <- r33$date_ouverture
verifier_egal("#33, critère 1 : dossiers.date_ouverture[1] hors bornes (D02c ; manquante avant le dictionnaire 1.6), à A0 : seule la ligne D02c (portée ligne, #72 ; avant : colonne) dans refus_tables ; DO1 non déterminée (origine dossiers.date_ouverture), ses filles sous parente_non_determinee ; DO2 et DO3 retenus ; vue provisoire ; declarations_requises de la base sans défaut",
              list(paste(r$refus_tables$table, r$refus_tables$colonne, r$refus_tables$motif, r$refus_tables$portee), nd_de(r),
                   which(ctx_complet(v33$date_ouverture, A0)$retenu$dossiers), r$vue$provisoire,
                   identical(r$declarations_requises, cb(base_ref, A0)$declarations_requises)),
              list("dossiers date_ouverture D02c ligne",
                   c("dossiers NA D02c dossiers.date_ouverture 1 DO1",
                     "beneficiaires NA parente_non_determinee NA 1 BE1", "evenements NA parente_non_determinee NA 1 EV4",
                     "prestations NA parente_non_determinee NA 1 PR2"), 2:3, TRUE, TRUE))
r <- r33$gs_effet
# Depuis #83 (exception de la règle 1, spécification `donnees` v1.9, § 9.3 (1)) : le dossier DO1 et
# ses filles ne suivent plus GS1 (avant : DO1, BE1, EV4, PR2 sous parente_non_determinee)
verifier_egal("#33, critère 2 et D-2 : garanties_souscrites.date_effet[1] hors bornes (D02c ; manquante avant le dictionnaire 1.6) (colonne de visibilité que ne lit aucune règle P), à A0 : GS1 non déterminée, avec ses parametres (ses dossiers restent dans la vue, exception de la règle 1, #83) ; GS2 à GS4 retenues ; vue provisoire",
              list(nd_de(r), which(ctx_complet(v33$gs_effet, A0)$retenu$garanties_souscrites), r$vue$provisoire,
                   which(ctx_complet(v33$gs_effet, A0)$retenu$dossiers)),
              list(c("garanties_souscrites NA D02c garanties_souscrites.date_effet 1 GS1",
                     "parametres NA parente_non_determinee NA 2 GS1|age_fin_garantie|\\N|NA;GS1|taux_capital|\\N|NA"),
                   2:4, TRUE, 1:3))
r <- r33$ev_type
verifier_egal("#33, critère 3 (Q5, logique de Kleene) : evenements.type_evenement[1] hors domaine (colonne lue par D02b), à A0 : EV1, saisi après sa date d'effet, a un verdict de D02b déterminé (faux) quel que soit son type : évalué, visible, hors de visibilite_non_determinee ; D02b détecté sur EV2 ; aucune ligne écartée, donc aucune ligne D02b dans controles_non_executes (M200)",
              list(nd_de(r), ctx_complet(v33$ev_type, A0)$retenu$evenements[1L], ligne(r$controles, "D02b", "evenements")$identifiants,
                   nrow(ligne(r$controles_non_executes, "D02b", "evenements"))),
              list("evenements NA D02b NA 1 EV2", TRUE, "EV2", 0L))
r <- r33$ct_fin
ctx <- ctx_complet(v33$ct_fin, A0)
verifier_egal("#33, critère 3, partie de ligne : contrats.date_fin[1] hors domaine (9999-12-31, lue par D03g), à A0 : seule la partie est masquée et recensée sous la colonne date_saisie_fin ; CT1 reste dans la vue ; D03g gardé dans controles_non_executes, cause hors_domaine",
              list(nd_de(r), ctx$retenu$contrats[1L], ns$.valeurs_vue(ctx, "contrats", "date_fin")[1L],
                   ligne(r$controles_non_executes, "D03g", "contrats", "date_saisie_fin")$cause, r$vue$provisoire),
              list("contrats date_saisie_fin hors_domaine contrats.date_fin 1 CT1", TRUE, as.Date(NA), "hors_domaine", TRUE))
r <- r33$ev_motif
verifier_egal("#33, Q5 (logique de Kleene) : evenements.motif[3] chaîne vide (EV3, sortie, saisi après sa date d'effet), à A0 : verdict de D02b déterminé (faux) : visible (nombre_visibles 1 sous chaine_vide, seul refus depuis #123 ; avant : chaine_vide et hors_domaine), aucune ligne non déterminée, aucune ligne D02b dans controles_non_executes, vue non provisoire",
              list(paste(r$refus_tables$motif, r$refus_tables$nombre_visibles), nrow(r$vue$visibilite_non_determinee),
                   nrow(ligne(r$controles_non_executes, "D02b", "evenements")), r$vue$provisoire),
              list("chaine_vide 1", 0L, 0L, FALSE))
# type ou motif refusé qui peut changer la visibilité (Q5) : EV1 et EV2 de type hors domaine,
# saisis avant leur date d'effet (EV1 : 2025-09-01, postérieure à A0 ; EV2 : 2024-05-30,
# antérieure) ; EV3 (sortie, programmable selon le motif) à motif vide, saisi avant sa date
# d'effet (2025-09-01)
ev_vise <- avec(function(b) {
  b$evenements$type_evenement[1L] <- "zzz"; b$evenements$date_effet[1L] <- D("2025-09-01")
  b$evenements$type_evenement[2L] <- "zzz"; b$evenements$date_saisie[2L] <- D("2024-05-01")
  b$evenements$motif[3L] <- ""; b$evenements$date_effet[3L] <- D("2025-09-01"); b })
r33$ev_vise <- cb(ev_vise, A0)
verifier_egal("#33, motifs de refus de valeur (hors_domaine, chaine_vide, D02c ; manquant_obligatoire avant le dictionnaire 1.6, 60b) sur une colonne lue par la vue, à A0 : la ligne (ou la partie) seule non déterminée, sous le code et son origine, aucun refus induit (critère 2 de #33 ; chaine_vide et hors_domaine sur une colonne de texte lue par D02b, aucune colonne de date n'admettant de chaîne : type ou motif refusé d'une ligne saisie avant sa date d'effet, Q5 ; EV3 sous le seul couple (chaine_vide, evenements.motif) depuis #123, avant sous chaque couple (motif, origine), cas limite 1)",
              lapply(r33[c("date_ouverture", "ct_fin", "ev_vise", "si_saisie")], function(r) {
                x <- r$vue$visibilite_non_determinee
                list(any(r$refus_tables$motif == "refus_induit"), paste(x$motif, x$origine, x$identifiants)[!is.na(x$origine)])
              }),
              list(date_ouverture = list(FALSE, "D02c dossiers.date_ouverture DO1"),
                   ct_fin = list(FALSE, "hors_domaine contrats.date_fin CT1"),
                   ev_vise = list(FALSE, c("chaine_vide evenements.motif EV3", "hors_domaine evenements.type_evenement EV1;EV2")),
                   si_saisie = list(FALSE, "D02c sinistres.date_saisie SI2")))
r <- cb(ev_vise, A0, declarations = list(hypotheses = hyp2("D02b")))
verifier_egal("#33, Q5, sous l'hypothèse de D02b déclarée (visibilité = max(saisie, effet)) : le type ou le motif refusé ne change la visibilité que si la date d'effet est postérieure à A0 : EV1 et EV3 non déterminés, EV2 (effet antérieur à A0) visible",
              list(nd_de(r), ctx_complet(ev_vise, A0)$retenu$evenements[2L]),
              list(c("evenements NA chaine_vide evenements.motif 1 EV3", "evenements NA hors_domaine evenements.type_evenement 1 EV1"),
                   FALSE))
r <- cb(avec(function(b) { b$evenements$date_effet[c(2L, 6L)] <- D("1900-01-01"); b }), A0)
verifier_egal("#33, Q5 : evenements.date_effet refusée (D02c, EV2 et EV6) : D02b ne vise pas un type programmable (EV6, fin_service age_limite : verdict déterminé), la valeur refusée ne change pas sa visibilité ; EV2 (ouverture_service, verdict inconnu) non déterminé et écarté de D02b (ligne partielle, cause D02c) ; EV6 seul refusé : aucune ligne écartée",
              list(refus(r, "D02c", "evenements", "date_effet")$identifiants, nd_de(r),
                   ligne(r$controles_non_executes, "D02b", "evenements", "date_saisie")$cause,
                   nrow(ligne(cb(avec(function(b) { b$evenements$date_effet[6L] <- D("1900-01-01"); b }), A0)$controles_non_executes,
                              "D02b", "evenements"))),
              list("EV2;EV6", "evenements NA D02c evenements.date_effet 1 EV2", "D02c", 0L))
verifier_egal("#33, Q5, partie de ligne : contrats.date_fin[1] hors domaine et date_saisie_fin lisible (2024-11-15, antérieure à A0 ; 2026-01-01, postérieure) : la fin est connue (ou inconnue) à sa date de saisie, date_fin ne la détermine pas : aucune ligne non déterminée, vue non provisoire",
              lapply(D(c("2024-11-15", "2026-01-01")), function(s) {
                r <- cb(avec(function(b) { b$contrats$date_fin[1L] <- D("9999-12-31"); b$contrats$motif_fin[1L] <- "resiliation_adherent"
                                           b$contrats$date_saisie_fin[1L] <- s; b }), A0)
                list(refus(r, "hors_domaine", "contrats", "date_fin")$identifiants, nrow(r$vue$visibilite_non_determinee), r$vue$provisoire,
                     nrow(ligne(r$controles_non_executes, "D03g", "contrats")))
              }),
              list(list("CT1", 0L, FALSE, 0L), list("CT1", 0L, FALSE, 0L)))
verifier_egal("#33, D-2 : colonnes de visibilité que ne lit aucune règle P (prestations.date_reglement, cotisations.date_mouvement ; sinistres.date_instruction, partie de ligne) : ligne non déterminée, ou partie seule, aucun refus induit",
              lapply(r33[c("pr_reglement", "co_mouvement", "si_instruction")],
                     function(r) list(nd_de(r), any(r$refus_tables$motif == "refus_induit"))),
              list(pr_reglement = list("prestations NA D02c prestations.date_reglement 1 PR2", FALSE),
                   co_mouvement = list("cotisations NA D02c cotisations.date_mouvement 1 CO1", FALSE),
                   si_instruction = list("sinistres date_instruction D02c sinistres.date_instruction 1 SI1", FALSE)))
r <- cb(avec(function(b) { b$prestations$date_saisie[2L] <- D("2025-08-01"); b$prestations$date_reglement[2L] <- D("1900-01-01"); b }), A0)
verifier_egal("#33, logique à trois valeurs : prestation saisie après A0 (date lisible) à date_reglement refusée (D02c ; manquante avant le dictionnaire 1.6) : invisible, hors de visibilite_non_determinee ; vue non provisoire",
              list(refus(r, "D02c", "prestations")$nombre_visibles, nrow(r$vue$visibilite_non_determinee),
                   r$vue$provisoire),
              list(0L, 0L, FALSE))
r <- cb(avec(function(b) { b$dossiers$id_sinistre[3L] <- NA; b }), A0)
verifier_egal("#33, clé exclue : dossiers.id_sinistre manquante (clé étrangère) : refus de portée table et refus induits de la règle B inchangés, aucune ligne de visibilité non déterminée",
              list(refus(r, "manquant_obligatoire", "dossiers")$portee, origine_d12(r, "beneficiaires", "refus_induit"),
                   nrow(r$vue$visibilite_non_determinee)),
              list("table", "dossiers", 0L))
# une règle V qui ne lit la colonne refusée que pour la vue n'est pas bloquée : D10b s'exécute
# (aucune ligne) ; D10c s'exécute, mais DO1, dossier décès de SI1, est de visibilité non
# déterminée : DO2 est écarté (verdict inconnu), cause = motif du refus de DO1 (#40, W1, M209)
# #105, lot V, G1 : D01b s'exécute en logique de Kleene (DO1, non déterminé, hors de sa population ;
# avant G1 : bloquée, cause D02c) ; D10b (G2a) écarte DO1 (D02c) ; D10c (G2b, avant : bloquée,
# cause D02c) s'exécute : DO2 faux déterminé, DO1, dossier décès retenu de SI1, en tient lieu
verifier_egal("#33, M169 : une règle V qui lit la colonne refusée comme valeur : D10b écarte DO1, cause = motif ; D10c (garanties_souscrites.date_effet, G2b) exécutée, DO2 déterminé ; D01b (dossiers.date_ouverture, G1) s'exécute, sans ligne non exécutée (#105) ; une règle V qui ne la lit que pour la vue n'est pas bloquée (D10b exécuté ; D10c exécuté, DO2 écarté sous le refus de DO1, #40, W1)",
              list(ligne(r33$date_ouverture$controles_non_executes, "D01b", "dossiers")$cause,
                   ligne(r33$gs_effet$controles_non_executes, c("D10b", "D10c"), "dossiers")$cause,
                   with(ligne(r33$date_ouverture$controles_non_executes, c("D10b", "D10c"), "dossiers"), paste(code, cause))),
              list(character(0), "D02c", "D10c D02c"))
r <- cb(avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b$sinistres$canal_declaration[1L] <- "zzz"; b }), A0)
x <- r$enjeu[r$enjeu$motif == "hors_domaine" & r$enjeu$famille == "ensemble" & r$enjeu$composante == "paiements_cumules", ]
verifier_egal("#33, M201 : enjeu d'un écart du sinistre SI1 (canal hors domaine) : le porteur DO1, de visibilité non déterminée, sans valeur, cause visibilite_non_determinee ; DO2 chiffré (750) ; aucune composante empêchée par dossiers.date_ouverture",
              list(paste(x$garantie, x$montant, x$cause),
                   nrow(ligne(r$controles_non_executes, ns$COMPOSANTES_ENJEU$composante, "dossiers"))),
              list(c("deces NA visibilite_non_determinee", "rente_education 750 NA", "ensemble NA visibilite_non_determinee"), 0L))
verifier("#33, écart assumé (M203) : aucune déclaration requise ne naît d'un refus de valeur (exclusion déclarée reportée au dictionnaire 1.6, point P18)",
         !any(unlist(lapply(r33, function(r) r$declarations_requises$motif)) %in%
                c("manquant_obligatoire", "hors_domaine", "chaine_vide", "D02c")))
verifier("#33, invariant de la vue provisoire (spécification v1.3, § 3.2) sur les bases à refus de valeur, à A0 (vue provisoire, sauf ev_motif : Q5) et à l'extraction (vue totale, aucune ligne non déterminée)",
         all(vapply(r33, invariant_vue, NA)) &&
           identical(names(r33)[!vapply(r33, function(r) r$vue$provisoire, NA)], "ev_motif") &&
           all(vapply(v33, function(b) { r <- cb(b); !r$vue$provisoire && invariant_vue(r) }, NA)))
# cas limite 2 : EV4 sans date de saisie (D03g) et de date d'effet refusée (D02c, 2027-02-01)
g33 <- avec(function(b) { b$evenements$date_saisie[4L] <- NA; b$evenements$date_effet[4L] <- D("2027-02-01"); b })
rh <- cb(g33, A0, declarations = list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(evenements = 0))))
rx <- cb(g33, A0, declarations = list(exclusions = excl4("D03g")))
verifier_egal("#33, cas limite 2 : refus de valeur (D02c sur evenements.date_effet) et D03g sur EV4 : sous H de D03g, la ligne reste non déterminée sous le motif du refus et attend l'exclusion (X) ; sous X, elle sort de la vue et le refus reste dans refus_tables",
              list(nd_de(rh), paste(rh$declarations_requises$rubrique, rh$declarations_requises$traitements_admis),
                   nrow(rx$vue$visibilite_non_determinee), refus(rx, "D02c", "evenements", "date_effet")$identifiants,
                   invariant_vue(rh), invariant_vue(rx)),
              list("evenements NA D02c evenements.date_effet 1 EV4", rep("exclusions X", 4L), 0L, "EV4", TRUE, TRUE))
# logique de Kleene de la règle P (avis d'`actuary`, #33) : un verdict déterminé malgré une
# valeur refusée est évalué normalement
r <- cb(m6, A0); rh <- cb(m6, A0, declarations = list(hypotheses = hyp2("D02b")))
verifier_egal("#33, Kleene : motif hors domaine d'un type non programmable (EV2, ouverture_service) saisi avant sa date d'effet (2025-09-01) : D02b vrai quel que soit le motif, EV2 détecté ; sans hypothèse, hypothèse requise, aucune ligne partielle, et invisible de façon déterminée (effet postérieur à A0 : v1.5, #43), non inscrit (nombre_visibles 0) ; sous H, invisible (nombre_visibles 0)",
              list(ligne(r$controles, "D02b", "evenements")$identifiants, nd_de(r), unique(r$declarations_requises$motif),
                   nrow(ligne(r$controles_non_executes, "D02b", "evenements")), refus(r, "hors_domaine", "evenements", "motif")$nombre_visibles,
                   ligne(rh$controles, "D02b", "evenements")$identifiants,
                   nrow(rh$vue$visibilite_non_determinee), refus(rh, "hors_domaine", "evenements", "motif")$nombre_visibles),
              list("EV2", character(0), "D02b", 0L, 0L, "EV2", 0L, 0L))
r <- cb(avec(function(b) { b$evenements$motif[2L] <- "zzz"; b$evenements$date_saisie[2L] <- D("2027-01-05"); b }), A0)
verifier_egal("#33, Kleene : motif hors domaine d'un type non programmable et date de saisie refusée (EV2) : verdict inconnu par la saisie seule, la ligne figure sous l'origine evenements.date_saisie, pas sous evenements.motif (le motif ne joue que pour un type inconnu ou oui:<motifs>)",
              nd_de(r)[grepl("EV2", nd_de(r))], "evenements NA D02c evenements.date_saisie 1 EV2")
r <- cb(avec(function(b) { b$evenements$type_evenement[3L] <- "zzz"; b$evenements$motif[3L] <- "zzz"
                           b$evenements$date_saisie[3L] <- D("2024-08-01"); b }), A0)
verifier_egal("#33, lecture existentielle de (c) : type et motif refusés sur EV3, saisi avant son effet : le type pourrait être oui:<motifs>, la ligne figure sous chaque origine (cas limite 1)",
              nd_de(r), c("evenements NA hors_domaine evenements.motif 1 EV3", "evenements NA hors_domaine evenements.type_evenement 1 EV3"))
r <- cb(avec(function(b) { b$evenements$type_evenement[1L] <- "zzz"; b$evenements$date_saisie[1L] <- D("2027-02-01"); b }), A0)
verifier_egal("#33, D2 : type refusé et date de saisie refusée (D02c) sur EV1 : la saisie pourrait précéder l'effet, la ligne figure sous les deux origines",
              nd_de(r), c("evenements NA D02c evenements.date_saisie 1 EV1", "evenements NA hors_domaine evenements.type_evenement 1 EV1"))
r <- cb(avec(function(b) { b$evenements$type_evenement[1L] <- "zzz"; b$evenements$date_effet[1L] <- b$evenements$date_saisie[1L]; b }), A0)
verifier_egal("#33, bord : type refusé, saisie égale à la date d'effet (D02b exige une saisie strictement antérieure) : verdict faux, EV1 visible, aucune ligne non déterminée ni partielle",
              list(nrow(r$vue$visibilite_non_determinee), nrow(ligne(r$controles_non_executes, "D02b", "evenements"))), list(0L, 0L))
b5 <- avec(function(b) { b$evenements$type_evenement[1L] <- "zzz"; b$evenements$date_effet[1L] <- A0; b$evenements$date_saisie[1L] <- A0 - 30; b })
verifier_egal("#33, bord sous H de D02b : type refusé, saisie antérieure à un effet égal à A0 : visible dans tous les cas (max(saisie, effet) = A0), non déterminé sans H",
              list(nrow(cb(b5, A0, declarations = list(hypotheses = hyp2("D02b")))$vue$visibilite_non_determinee), nd_de(cb(b5, A0))),
              list(0L, "evenements NA hors_domaine evenements.type_evenement 1 EV1"))
verifier_egal("#33, hypothèse de D02b déclarée pour un seul référentiel : non appliquée (la vue est commune) ; EV2 de ev_vise (effet antérieur à A0) reste non déterminé",
              nd_de(cb(ev_vise, A0, declarations = list(hypotheses = hyp2("D02b", ns$REFERENTIELS[1L]))))[2L],
              "evenements NA hors_domaine evenements.type_evenement 2 EV1;EV2")
r <- cb(avec(function(b) { b$contrats$date_fin[1L] <- D("9999-12-31"); b$contrats$motif_fin[1L] <- "resiliation_adherent"
                           b$contrats$date_saisie_fin[1L] <- D("2027-03-01"); b }), A0)
verifier_egal("#33, lecture existentielle de (c) : date_fin et date_saisie_fin de CT1 toutes deux refusées : la partie figure sous chaque origine",
              nd_de(r), c("contrats date_saisie_fin D02c contrats.date_saisie_fin 1 CT1",
                          "contrats date_saisie_fin hors_domaine contrats.date_fin 1 CT1"))
r <- cb(avec(function(b) { b$sinistres$date_saisie[2L] <- NA; b$sinistres$date_declaration[2L] <- D("2027-01-02"); b }), A0)
verifier_egal("#33, Kleene : SI2 sans date de saisie (connue absente, D03g) et de date de déclaration refusée (D02c) : D02b (saisie avant la déclaration) est faux quelle que soit la déclaration ; aucune ligne D02b de sinistres dans controles_non_executes ; D03g détecté sur SI2",
              list(nrow(ligne(r$controles_non_executes, "D02b", "sinistres")), ligne(r$controles, "D03g", "sinistres")$identifiants),
              list(0L, "SI2"))
r <- cb(avec(function(b) { b$evenements$date_saisie[6L] <- D("2027-02-01"); b$evenements$type_evenement[2L] <- "zzz"
                           b$evenements$date_saisie[2L] <- D("2024-05-01"); b }), A0)
verifier_egal("#33, Kleene, cause de la ligne partielle : EV6 (programmable) de date de saisie refusée a un verdict de D02b déterminé (faux) et n'est pas écarté ; EV2, de type refusé et saisi avant son effet, l'est : cause hors_domaine (evenements.type_evenement), non D02c (colonne lue plus tôt, qui n'explique aucune ligne écartée)",
              ligne(r$controles_non_executes, "D02b", "evenements", "date_saisie")$cause, "hors_domaine")
# test par substitution (critère d'`actuary`, #33) : la valeur refusée d'une colonne lue par
# une règle P est remplacée par des valeurs admises contrastées ; si le statut de la ligne (ou
# de la partie) à A0 diffère entre les substitutions, elle doit être non déterminée sous un
# refus ; s'il est le même, hors refus restant, elle doit avoir ce statut
statut33 <- function(b, table, i, partie, declarations) {
  r <- cb(b, A0, declarations = declarations)
  id <- b[[table]][[1L]][i]
  nd <- r$vue$visibilite_non_determinee
  sel <- nd$table == table & (if (partie) nd$colonne %in% "date_saisie_fin" else is.na(nd$colonne)) &
    vapply(strsplit(nd$identifiants, ";", fixed = TRUE), function(z) id %in% z, NA)
  if (any(sel)) return(if (any(!is.na(nd$origine[sel]))) "nd_refus" else paste("nd", paste(sort(nd$motif[sel]), collapse = ",")))
  ctx <- ctx_complet(b, A0, declarations)
  if (!partie) return(if (ctx$retenu[[table]][i]) "visible" else "invisible")
  dh <- ctx$partie_h[[table]]
  sf <- as.numeric(b[[table]]$date_saisie_fin[i])
  if (!is.null(dh) && !is.na(dh[i])) sf <- dh[i]
  if (!is.na(sf) && sf <= as.numeric(A0)) "connue" else "inconnue"
}
# chaque cas : base, table, ligne, substitutions (valeurs admises de la ligne, colonne
# refusée comprise ; un type programmable selon le motif reçoit un motif qui le rend
# programmable), partie de ligne
sub_type <- list(list(type_evenement = "entree_incapacite"), list(type_evenement = "sortie", motif = "retraite"))
sub_type2 <- list(list(type_evenement = "ouverture_service"), list(type_evenement = "modification_montant"))
sub_motif <- list(list(motif = "reprise_travail"), list(motif = "retraite"))
sub_date <- function(col, x) lapply(D(x), function(z) stats::setNames(list(z), col))
effets <- avec(function(b) { b$evenements$date_effet[c(2L, 6L)] <- D("1900-01-01"); b })
ct_saisie <- function(s) avec(function(b) { b$contrats$date_fin[1L] <- D("9999-12-31"); b$contrats$motif_fin[1L] <- "resiliation_adherent"
                                            b$contrats$date_saisie_fin[1L] <- D(s); b })
# ouverture_service n'admet aucun motif (m6 : seule l'absence est admise) ; m6b : même cas sur
# suspension, type non programmable aux motifs justificatif_manquant et autre
m6b <- avec(function(b) { b$evenements$type_evenement[2L] <- "suspension"; b$evenements$motif[2L] <- "zzz"
                          b$evenements$montant[2L] <- NA; b$evenements$date_saisie[2L] <- D("2024-05-01")
                          b$evenements$date_effet[2L] <- D("2025-09-01"); b })
cas_sub <- list(
  list(v33$ev_type, "evenements", 1L, sub_type),
  list(v33$ev_motif, "evenements", 3L, sub_motif),
  list(ev_vise, "evenements", 1L, sub_type),
  list(ev_vise, "evenements", 2L, sub_type2),
  list(ev_vise, "evenements", 3L, sub_motif),
  list(m6, "evenements", 2L, list(list(motif = NA_character_))),
  list(m6b, "evenements", 2L, list(list(motif = "justificatif_manquant"), list(motif = "autre"), list(motif = NA_character_))),
  list(effets, "evenements", 2L, sub_date("date_effet", c("2024-05-01", "2025-09-01"))),
  list(effets, "evenements", 6L, sub_date("date_effet", c("2024-05-01", "2025-09-01"))),
  list(v33$date_ouverture, "dossiers", 1L, sub_date("date_ouverture", c("2025-01-22", "2025-08-01"))),
  list(v33$si_saisie, "sinistres", 2L, sub_date("date_saisie", c("2024-03-06", "2025-08-01"))),
  list(v33$ct_fin, "contrats", 1L, c(sub_date("date_fin", c("2024-01-01", "2030-12-31")),
                                     list(list(date_fin = D(NA), motif_fin = NA_character_))), TRUE),
  list(ct_saisie("2024-11-15"), "contrats", 1L, sub_date("date_fin", c("2024-01-01", "2030-12-31")), TRUE),
  list(ct_saisie("2026-01-01"), "contrats", 1L, sub_date("date_fin", c("2024-01-01", "2030-12-31")), TRUE))
substitution_ok <- function(k, declarations = NULL) {
  partie <- length(k) > 4L && k[[5L]]
  s <- vapply(k[[4L]], function(v) {
    b <- k[[1L]]
    for (c1 in names(v)) b[[k[[2L]]]][[c1]][k[[3L]]] <- v[[c1]]
    statut33(b, k[[2L]], k[[3L]], partie, declarations)
  }, "")
  o <- statut33(k[[1L]], k[[2L]], k[[3L]], partie, declarations)
  if (length(unique(s)) > 1L || all(s == "nd_refus")) o == "nd_refus" else o == s[1L]
}
verifier("#33, test par substitution, sans déclaration et sous l'hypothèse de D02b : une ligne (ou une partie) à valeur refusée lue par une règle P est non déterminée si et seulement si la valeur peut changer son statut à A0 (type, motif, date d'effet, date d'ouverture, date de saisie, date de fin)",
         all(vapply(cas_sub, substitution_ok, NA)) &&
           all(vapply(cas_sub, substitution_ok, NA, declarations = list(hypotheses = hyp2("D02b")))))
# R1 d'`actuary` : date de déclaration et date d'événement refusées (D02c), lues par D02b, sous
# les trois plans de D03g (sans déclaration, hypothèse, exclusion)
plans_d03g <- list(sans = NULL, h = list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(sinistres = 0))),
                   x = list(exclusions = excl4("D03g")))
si_decl <- function(s) avec(function(b) { b$sinistres$date_declaration[2L] <- D("2027-01-02"); b$sinistres$date_saisie[2L] <- D(s); b })
ca_evt <- function(s) avec(function(b) { b$catastrophes$date_evenement[1L] <- D("2027-01-01"); b$catastrophes$date_saisie[1L] <- D(s); b })
verifier_egal("#33, R1 (b) : sinistres.date_declaration refusée sur SI2 sans date de saisie : sans déclaration, non déterminé sous D03g et sous D02c sinistres.date_declaration (date d'effet de l'hypothèse, P1 ; v1.5.1, #43) ; sous H de D03g, non déterminé sous D02c sinistres.date_declaration, quatre exclusions X requises ; sous X, aucune ligne non déterminée",
              lapply(plans_d03g, function(p) {
                r <- cb(si_decl(NA), A0, declarations = p)
                list(nd_de(r)[startsWith(nd_de(r), "sinistres")],
                     sum(r$declarations_requises$rubrique == "exclusions" & r$declarations_requises$traitements_admis == "X"))
              }),
              list(sans = list(c("sinistres NA D02c sinistres.date_declaration 1 SI2", "sinistres NA D03g NA 1 SI2"), 0L),
                   h = list("sinistres NA D02c sinistres.date_declaration 1 SI2", 4L), x = list(character(0), 0L)))
verifier_egal("#33, R1 (c) : catastrophes.date_evenement refusée sur CA1 : non déterminé si la saisie est antérieure à A0 (2025-01-01), invisible sinon (2026-06-02)",
              lapply(c("2025-01-01", "2026-06-02"), function(s) nd_de(cb(ca_evt(s), A0))),
              list("catastrophes NA D02c catastrophes.date_evenement 1 CA1", character(0)))
# table de vérité de .avant3() (constat 1 de l'audit) : x de {1 ; 3 ; absente connue ;
# inconnue}, y de {2 ; 0 ; absente connue ; inconnue}
x3 <- expand.grid(i = 1:4, j = 1:4)
verifier_egal(".avant3 : table de vérité à trois valeurs (16 cas) ; une date inconnue face à une date absente connue donne FALSE",
              matrix(ns$.avant3(c(1, 3, NA, NA)[x3$i], (1:4 == 4L)[x3$i], c(2, 0, NA, NA)[x3$j], (1:4 == 4L)[x3$j]), 4L),
              matrix(c(TRUE, FALSE, FALSE, NA,   FALSE, FALSE, FALSE, NA,   FALSE, FALSE, FALSE, FALSE,   NA, NA, FALSE, NA), 4L))
cas_sub_d03g <- list(
  list(si_decl("2024-03-06"), "sinistres", 2L, sub_date("date_declaration", c("2024-03-05", "2025-08-01"))),
  list(si_decl(NA), "sinistres", 2L, sub_date("date_declaration", c("2024-03-05", "2025-08-01"))),
  list(ca_evt("2025-01-01"), "catastrophes", 1L, sub_date("date_evenement", c("2024-12-01", "2025-03-01"))),
  list(ca_evt("2026-06-02"), "catastrophes", 1L, sub_date("date_evenement", c("2024-12-01", "2025-03-01"))))
# v1.5.1 (#43, Q1, décision du mainteneur) : sans déclaration, la date de déclaration de SI2
# sans date de saisie est la date d'effet de l'hypothèse de D03g, qui peut rendre la ligne
# invisible (2025-08-01 > A0, point P1) : la ligne est inscrite sous D03g et sous le refus
verifier("#33, R1 (b) et (c), test par substitution sous les trois plans de D03g : date de déclaration de SI2 refusée (saisie antérieure à A0, puis absente) et date d'événement de CA1 refusée (saisie antérieure, puis postérieure à A0)",
         all(vapply(plans_d03g, function(p) all(vapply(cas_sub_d03g, substitution_ok, NA, declarations = p)), NA)))
# cas limite 3 : défaut de forme (evenements.motif numérique) et refus de valeur (EV1 de type
# hors domaine) dans la même table : la portée table l'emporte, la colonne refusée pour sa
# valeur n'est ni la cause ni l'origine (audit, C1)
r <- cb(avec(function(b) { b$evenements$type_evenement[1L] <- "zzz"; b$evenements$motif <- as.numeric(seq_len(6L)); b }), A0)
verifier_egal("#33, cas limite 3 : défaut de forme et refus de valeur dans evenements, à A0 : vue_empechee de portée table d'origine evenements.motif (dictionnaire 1.6, P12) ; D02b dans controles_non_executes, cause type_incompatible ; aucune ligne non déterminée sous hors_domaine",
              list(refus(r, "vue_empechee", "evenements")$origine, refus(r, "vue_empechee", "evenements")$portee,
                   ligne(r$controles_non_executes, "D02b", "evenements", "date_saisie")$cause,
                   any(r$vue$visibilite_non_determinee$motif == "hors_domaine"), r$vue$provisoire),
              list("evenements.motif", "table", "type_incompatible", FALSE, TRUE))
# règle P partielle (audit, C2) : une fille qui vise une parente de date refusée pour sa
# valeur a un verdict inconnu et est écartée de la détection, une fille d'une parente lisible
# ne l'est pas
r_a <- cb(avec(function(b) { b$sinistres$date_saisie[1L] <- D("2027-01-05"); b$dossiers$date_ouverture[3L] <- D("2024-03-05"); b }), A0)
r_c <- cb(avec(function(b) { b$evenements$type_evenement[2L] <- "zzz"; b$evenements$date_saisie[2L] <- D("2024-05-01")
                             b$evenements$date_saisie[3L] <- D("2024-08-01"); b }), A0)
verifier_egal("#33, M200, règle P partielle : D02b de dossiers, SI1 de date de saisie refusée (D02c) : DO1 et DO2 (fille de SI1) écartés, DO3 (fille de SI2, ouvert avant la saisie de SI2) détecté, ligne dans controles_non_executes, cause D02c ; D02b de evenements, EV2 de type refusé saisi avant son effet écarté, EV3 détecté, cause hors_domaine",
              list(ligne(r_a$controles, "D02b", "dossiers")$identifiants,
                   ligne(r_a$controles_non_executes, "D02b", "dossiers", "date_ouverture")$cause,
                   ligne(r_c$controles, "D02b", "evenements")$identifiants,
                   ligne(r_c$controles_non_executes, "D02b", "evenements", "date_saisie")$cause),
              list("DO3", "D02c", "EV3", "hors_domaine"))
# cause de la ligne partielle (spécification, § 2.2, (b) ; revue finale, #33) : le premier
# refus de valeur qui touche une ligne écartée, non le premier code de la colonne. (a)
# dossiers.date_ouverture : DO1 hors bornes (D02c, 1900-01-01) sous SI1 sans date de saisie
# (connue absente : verdict faux), DO3 hors bornes (D02c, postérieure à l'extraction) sous SI2
# saisi : seul DO3 est écarté ; (b) evenements.motif : EV3 (sortie, saisi après son
# effet : verdict faux) vide et hors domaine, EV1 (sortie, saisi avant son effet) hors
# domaine : seul EV1 est écarté ; (c) date de la parente : DO1 hors bornes (D02c), DO2 hors
# bornes (postérieure à l'extraction) ; RE1, fille de DO2, est écartée de D02b sur rentes, sous
# D02c. Dictionnaire 1.6 (60b) : une date de dossiers manquante relève de D03g (P18 (a)), non plus
# de manquant_obligatoire (avant : DO3 et DO2 manquantes, cause manquant_obligatoire) ; le choix
# entre deux codes d'une même colonne reste éprouvé par (b)
r_a <- cb(avec(function(b) { b$sinistres$date_saisie[1L] <- NA; b$dossiers$date_ouverture[1L] <- D("1900-01-01")
                             b$dossiers$date_ouverture[3L] <- D("2027-01-05"); b }), A0)
r_b <- cb(avec(function(b) { b$evenements$motif[3L] <- ""; b$evenements$type_evenement[1L] <- "sortie"
                             b$evenements$motif[1L] <- "zzz"; b$evenements$date_effet[1L] <- D("2024-03-10"); b }), A0)
r_c <- cb(avec(function(b) { b$dossiers$date_ouverture[1L] <- D("1900-01-01"); b$dossiers$date_ouverture[2L] <- D("2027-01-05"); b }), A0)
verifier_egal("#33, cause de la ligne partielle : premier refus de valeur qui touche une ligne écartée (D02b de dossiers : D02c de DO3, DO1 au verdict faux non écarté ; D02b de evenements : hors_domaine de EV1, non chaine_vide de EV3 au verdict faux ; D02b de rentes, par la parente : D02c de DO2, parente de RE1)",
              list(paste(r_a$refus_tables$motif[r_a$refus_tables$table == "dossiers"], r_a$refus_tables$identifiants[r_a$refus_tables$table == "dossiers"]),
                   ligne(r_a$controles_non_executes, "D02b", "dossiers", "date_ouverture")$cause,
                   ligne(r_b$controles_non_executes, "D02b", "evenements", "date_saisie")$cause,
                   paste(r_c$refus_tables$motif[r_c$refus_tables$table == "dossiers"], r_c$refus_tables$identifiants[r_c$refus_tables$table == "dossiers"]),
                   ligne(r_c$controles_non_executes, "D02b", "rentes", "date_saisie")$cause),
              list("D02c DO1;DO3", "D02c", "hors_domaine", "D02c DO1;DO2", "D02c"))
# date de visibilité refusée pour sa valeur et enjeu de D03g (spécification, § 4.2 ; M199,
# M201) : PR1 sans date de saisie (D03g), date de règlement après l'extraction (D02c) ; la
# valeur refusée n'est pas lue : visibilité non déterminée pour l'enjeu, prestations_ecartees
# sans valeur, cause visibilite_non_determinee (avant : 0, la date refusée lue la rendant
# invisible à A0) ; date de règlement admise (2025-01-05) : 1240 ; le refus D02c a
# nombre_visibles NA (ligne de visibilité non déterminée ; § 4.4, Q7) et nombre_dossiers NA
# (DO3, connu à A0, rattaché par la seule PR1, non déterminée : rattachement non déterminé,
# #44, M219)
enjeu_pr1 <- function(dr) {
  r <- cb(avec(function(b) { b$prestations$date_saisie[1L] <- NA; b$prestations$date_reglement[1L] <- D(dr); b }), A0)
  e <- r$enjeu[r$enjeu$table %in% "prestations" & r$enjeu$motif == "D03g", , drop = FALSE]
  list(unique(e$montant), unique(e$nombre_valeurs), unique(e$cause), r)
}
e_refuse <- enjeu_pr1("2027-01-05")
k_refuse <- refus(e_refuse[[4L]], "D02c", "prestations", "date_reglement")
verifier_egal("#33, M199 : date de règlement refusée (D02c) d'une prestation de D03g, à A0 : enjeu sans valeur, cause visibilite_non_determinee, refus D02c à nombre_visibles NA et nombre_dossiers NA (#44) ; admise : 1240",
              list(e_refuse[1:3], k_refuse$nombre_visibles, k_refuse$nombre_dossiers, enjeu_pr1("2025-01-05")[1:3]),
              list(list(NA_real_, NA_integer_, "visibilite_non_determinee"), NA_integer_, NA_integer_,
                   list(1240, 1L, NA_character_)))
# cas limite 3 étendu (spécification, § 2.2, cas limite (3), et § 3.1) : sur une table refusée
# en portée table, le refus de valeur d'une colonne lue seulement par la règle P ou pour la
# vue n'est pas une cause ; le refus de portée table l'est (refus induit compris) ; une règle
# qui lit la colonne comme valeur garde la cause directe (M169, M185). sinistres.date_declaration
# en texte (défaut de forme, refus induit à A0 propagé à dossiers et à ses filles) et
# dossiers.date_ouverture[1] hors bornes (D02c ; manquante avant le dictionnaire 1.6, devenue
# D03g à 60b) ; puis dossiers refusée par D01a
q1_33 <- avec(function(b) { b$sinistres$date_declaration <- as.character(b$sinistres$date_declaration)
                            b$dossiers$date_ouverture[1L] <- D("1900-01-01"); b })
d01_33 <- avec(function(b) { b$dossiers <- rbind(b$dossiers, transform(b$dossiers[2L, ], id_garantie_souscrite = "GS1"))
                             b$dossiers$date_ouverture[1L] <- D("1900-01-01"); b })
causes_d02b <- function(r) {
  ne <- r$controles_non_executes
  ne <- ne[ne$code == "D02b" & ne$table %in% c("dossiers", "beneficiaires", "rentes", "evenements"), , drop = FALSE]
  paste(ne$table, ne$cause)
}
verifier_egal("#33, cas limite 3 étendu : D02b de dossiers, beneficiaires, rentes, evenements à A0 : refus_induit (table refusée par propagation), non D02c ; à l'extraction : D02c (détection partielle) ; dossiers refusée par D01a : D01a aux deux arrêtés",
              list(causes_d02b(cb(q1_33, A0)), causes_d02b(cb(q1_33)), causes_d02b(cb(d01_33, A0)), causes_d02b(cb(d01_33))),
              list(c("dossiers refus_induit", "beneficiaires refus_induit", "rentes refus_induit", "evenements refus_induit"),
                   c("dossiers D02c", "beneficiaires D02c", "evenements D02c"),
                   c("dossiers D01a", "beneficiaires D01a", "rentes D01a", "evenements D01a"),
                   c("dossiers D01a", "beneficiaires D01a", "rentes D01a", "evenements D01a")))
# #131 : clé primaire en double (D01a), lecture existentielle sur les occurrences
# (spécification `donnees` v1.7, § 2.2, B.4, « Clé primaire en double » ; Q-40 (b)) : une
# valeur jointe sur une clé portée par k ≥ 2 lignes est connue si les occurrences concordent,
# inconnue sinon (ligne écartée, cause candidate D01a) ; lignes de l'écart D01a en ordre
# canonique. Invariance par permutation des lignes de chaque table (C131-1, C131-2) :
# inversion, puis permutation tirée sous graine locale explicite, état du générateur rétabli.
invariant_131 <- function(b, arrete) {
  r <- controler_base(b, arrete)
  c(inversion = identical(controler_base(inverser_lignes(b), arrete), r),
    permutation = identical(controler_base(melanger_lignes(b, 131L), arrete), r))
}
etat_avant <- if (exists(".Random.seed", globalenv())) get(".Random.seed", globalenv())
verifier_egal("#131, C131-1 et C131-2 : cas d01_33 (DO2 en double, GS3 puis GS1), à A0 et à A : bilan identique après inversion des lignes de chaque table et après une permutation tirée sous graine (131), état du générateur rétabli",
              list(invariant_131(d01_33, A0), invariant_131(d01_33, A),
                   identical(if (exists(".Random.seed", globalenv())) get(".Random.seed", globalenv()), etat_avant)),
              list(c(inversion = TRUE, permutation = TRUE), c(inversion = TRUE, permutation = TRUE), TRUE))
# occurrences divergentes : DO2 en double, garanties GS3 (rente_education) et GS1 (deces), sans
# autre défaut ; la garantie jointe par DO2 est inconnue, de domaine {rente_education, deces}
d01_131 <- avec(function(b) { b$dossiers <- rbind(b$dossiers, transform(b$dossiers[2L, ], id_garantie_souscrite = "GS1")); b })
cles_131 <- function(df) paste(df$code, df$table, df$colonne, df$cause)
r131 <- list(direct = cb(d01_131), inverse = cb(inverser_lignes(d01_131)))
verifier_egal("#131, occurrences divergentes (C131-2) : DO2 en double sur deux garanties : ni D10a (rentes.id_dossier, prestations.type_prestation) ni hors_domaine (evenements.type_evenement) dans les deux ordres ; lignes écartées, cause D01a",
              lapply(r131, function(r) list(
                nrow(refus(r, "D10a", "rentes")) + nrow(refus(r, "D10a", "prestations")) +
                  nrow(refus(r, "hors_domaine", "evenements", "type_evenement")),
                intersect(cles_131(r$controles_non_executes),
                          c("D10a rentes id_dossier D01a", "D10a prestations type_prestation D01a",
                            "hors_domaine evenements type_evenement D01a")))),
              stats::setNames(rep(list(list(0L, c("D10a rentes id_dossier D01a", "hors_domaine evenements type_evenement D01a",
                                                  "D10a prestations type_prestation D01a"))), 2L), c("direct", "inverse")))
enjeu_131 <- function(r) {
  e <- r$enjeu[r$enjeu$table == "dossiers" & r$enjeu$motif == "D01a", , drop = FALSE]
  sort(unique(e$garantie), method = "radix")
}
verifier_egal("#131, lignes de l'écart D01a : garantie d'un dossier dont les doubles divergent sur id_garantie_souscrite : non_rattache (rangées de l'écart sous non_rattache et ensemble seulement), dans les deux ordres",
              lapply(r131, enjeu_131), list(direct = c("ensemble", "non_rattache"), inverse = c("ensemble", "non_rattache")))
# occurrences concordantes : DO3 (incapacite) en double, même garantie, date d'ouverture
# postérieure à A0 pour la copie ; PR4, capital sur DO3 : D10a détecté (garantie jointe connue)
d01_131c <- avec(function(b) {
  b$dossiers <- rbind(transform(b$dossiers[3L, ], date_ouverture = D("2025-09-01")), b$dossiers)
  b$prestations <- rbind(b$prestations, transform(b$prestations[2L, ], id_prestation = "PR4", id_dossier = "DO3"))
  b
})
r131c <- list(direct = controler_base(d01_131c, A0), inverse = controler_base(inverser_lignes(d01_131c), A0))
verifier_egal("#131, occurrences concordantes : DO3 en double sur la même garantie (incapacite) : D10a de PR4 (capital) détecté, aucune ligne écartée de cause D01a en règle B ; ligne de l'écart D01a : la copie ouverte après A0 (ordre canonique), invisible à A0 ; bilan identique dans les deux ordres",
              list(refus(r131c$direct, "D10a", "prestations")$identifiants,
                   grep("^D10a .* D01a$", cles_131(r131c$direct$controles_non_executes), value = TRUE),
                   refus(r131c$direct, "D01a", "dossiers")$nombre_visibles, identical(r131c$direct, r131c$inverse)),
              list("PR4", character(0), 0L, TRUE))
# C131-3 : doublons à l'identique d'un dossier (DO2) : aucun verdict inconnu nouveau (garde de
# l'option (a) écartée, Q-40)
r <- cb(avec(function(b) { b$dossiers <- rbind(b$dossiers, b$dossiers[2L, ]); b }))
verifier_egal("#131, C131-3 : DO2 en double à l'identique : aucune ligne écartée de cause D01a en règle B (rentes, prestations, evenements)",
              grep("^(D10a|hors_domaine) .* D01a$", cles_131(r$controles_non_executes), value = TRUE), character(0))
# ordre canonique sur une colonne non atomique (défaut de forme : liste) : ordre total, sans erreur
b <- avec(function(b) { b$dossiers <- rbind(b$dossiers, b$dossiers[2L, ])
                        b$dossiers$date_ouverture <- I(as.list(b$dossiers$date_ouverture)); b })
r <- tryCatch(cb(b), error = function(e) conditionMessage(e))
verifier_egal("#131, lignes de l'écart D01a en ordre canonique, colonne de type liste (type_incompatible) dans la table : bilan rendu, D01a et type_incompatible sur dossiers",
              if (is.character(r)) r else paste(refus(r, c("D01a", "type_incompatible"), "dossiers")$motif),
              c("D01a", "type_incompatible"))
# ordre canonique : NA et NaN d'une colonne en double précision départagés (clé is.nan()),
# même ordre des valeurs quel que soit l'ordre des lignes
ordre_montants <- function(m) {
  b <- avec(function(b) { b$prestations <- b$prestations[c(1L, 1L, 1L), ]; b$prestations$montant <- m; b })
  ctx <- ns$.contexte(b, d, list(date_extraction = A), A)
  m[ns$.ordre_canonique(ctx, "prestations")]
}
verifier_egal("#131, ordre canonique : montants (NA, NaN, 1) et (1, NaN, NA) rangés dans le même ordre (1, NA, NaN)",
              list(ordre_montants(c(NA, NaN, 1)), ordre_montants(c(1, NaN, NA))), list(c(1, NA, NaN), c(1, NA, NaN)))
# lignes de l'écart D01a dont les doubles divergent (.divergences_d01a()) : identifiants
# regroupés à l'égalité exacte de chaque composante de clé, un « NA » littéral distinct de
# l'absence (#121 (iii)). Cas sur une composante dont l'absence est une valeur (#143, v1.8 :
# parametres.categorie_invalidite ; une absence d'identifiant n'entre plus dans l'écart D01a) :
# la ligne 1 de parametres (GS1, taux_capital, sans catégorie), sa copie (ligne 9, sans catégorie)
# et une seconde copie (ligne 10), de catégorie absente ou littérale « NA », ces lignes portant
# les valeurs `valeurs` ; lignes de l'écart lues dans le placement de la vue (celles du bilan)
divergences_131 <- function(valeurs, categorie) {
  b <- avec(function(b) { p <- b$parametres; b$parametres <- rbind(p, p[1L, ], p[1L, ])
                          n <- nrow(b$parametres); b$parametres$valeur[c(1L, n - 1L, n)] <- valeurs
                          b$parametres$categorie_invalidite[n] <- categorie; b })
  v <- ns$vue_a_date(b, A, NULL, NULL)
  ecart <- Filter(function(e) e$table == "parametres" && e$motif == "D01a", v$ctx$placement$ecarts)
  list(ecart = ecart[[1L]]$lignes, divergentes = ns$.divergences_d01a(v$ctx, "parametres", ecart[[1L]]$lignes, "valeur"))
}
verifier_egal("#131, #143 : .divergences_d01a() sur l'écart D01a de parametres : la copie de catégorie littérale « NA » (ligne 10) n'est pas regroupée avec les lignes de catégorie absente (1 et 9) : valeurs concordantes (2, 2) : aucune divergence ; valeur divergente (2, 5) : lignes 1 et 9 seulement",
              list(divergences_131(c(2, 2, 3), "NA"), divergences_131(c(2, 5, 3), "NA")),
              list(list(ecart = 9L, divergentes = integer(0)), list(ecart = 9L, divergentes = c(1L, 9L))))
verifier_egal("#131, #143 : .divergences_d01a(), témoin : la copie de catégorie absente (ligne 10) est regroupée avec les lignes 1 et 9 : deux lignes d'écart, divergence (2, 2, 3) sur les trois",
              divergences_131(c(2, 2, 3), NA_character_), list(ecart = 9:10, divergentes = c(1L, 9L, 10L)))
# rattachement d'une affiliation par une garantie souscrite en double (#131, Q3 d'`actuary`) :
# lecture existentielle sur les occurrences ; une copie de GS1 (ou GS2) sur CT2 rend le
# rattachement des dossiers non déterminé (nombre_dossiers NA de l'écart d'affiliations), dans les
# deux ordres ; témoin : une copie à l'identique (CT1) rattache (3 dossiers)
ratt_131 <- function(k, contrat) {
  b <- avec(function(b) {
    b$garanties_souscrites <- rbind(b$garanties_souscrites, transform(b$garanties_souscrites[k, ], id_contrat = contrat)); b })
  r <- list(controler_base(b, A), controler_base(inverser_lignes(b), A))
  list(identique = identical(r[[1L]], r[[2L]]),
       nombre_dossiers = vapply(r, function(x) refus(x, "refus_induit", "affiliations")$nombre_dossiers, 0L))
}
verifier_egal("#131, rattachement d'affiliations, copie de GS1 sur CT2 : bilan identique dans les deux ordres, nombre_dossiers de l'écart d'affiliations NA",
              ratt_131(1L, "CT2"), list(identique = TRUE, nombre_dossiers = c(NA_integer_, NA_integer_)))
verifier_egal("#131, rattachement d'affiliations, copie de GS2 sur CT2 : bilan identique, nombre_dossiers NA ; témoin, copie de GS2 à l'identique (CT1) : 3 dossiers dans les deux ordres",
              list(ratt_131(2L, "CT2"), ratt_131(2L, "CT1")),
              list(list(identique = TRUE, nombre_dossiers = c(NA_integer_, NA_integer_)),
                   list(identique = TRUE, nombre_dossiers = c(3L, 3L))))
# affiliation d'id_contrat manquant : une clé manquante ne s'apparie à aucune ligne, aucune
# paire (0 dossier), seule ou avec GS1 en double (sur CT2), dans les deux ordres
ratt_na_131 <- function(double) {
  b <- avec(function(b) {
    # copie sur le contrat individuel CT2 : maintien_deces manquant (hors condition, dictionnaire 1.6)
    if (double) b$garanties_souscrites <- rbind(b$garanties_souscrites, transform(b$garanties_souscrites[1L, ], id_contrat = "CT2",
                                                                                  maintien_deces = NA))
    b$affiliations$id_contrat[1L] <- NA
    b
  })
  r <- tryCatch(list(controler_base(b, A), controler_base(inverser_lignes(b), A)), error = function(e) conditionMessage(e))
  if (is.character(r)) return(r)
  x <- r[[1L]]$refus_tables
  list(identique = identical(r[[1L]], r[[2L]]),
       nombre_dossiers = stats::setNames(x$nombre_dossiers[x$table == "affiliations"], x$motif[x$table == "affiliations"]))
}
verifier_egal("#131, rattachement d'une affiliation d'id_contrat manquant : bilan rendu, 0 dossier ; avec GS1 en double (CT2) : 0 dossier ; dans les deux ordres",
              list(ratt_na_131(FALSE), ratt_na_131(TRUE)),
              list(list(identique = TRUE, nombre_dossiers = c(manquant_obligatoire = 0L)),
                   list(identique = TRUE, nombre_dossiers = c(refus_induit = 0L, manquant_obligatoire = 0L))))
# .verdict3() : lignes à domaine propre regroupées sur une clé injective (constat d'`audit`) :
# séparateurs dans une valeur, NA contre NaN ; verdict de chaque ligne égal à celui de la ligne
# seule
e_sep <- list(tc = "sinistres.id_assure", valeurs = c(NA, NA), inconnu = c(TRUE, TRUE), index = NULL, domaine = NULL,
              domaines = list(c("a\002=b", "c"), c("a", "b\002=c")), d01a = c(TRUE, TRUE))
e_nan <- list(tc = "t.x", valeurs = c(NA, NA), inconnu = c(TRUE, TRUE), index = NULL, domaine = NULL,
              domaines = list(c(NaN, 1), c(NA, 1)), d01a = c(TRUE, TRUE))
verifier_egal("#131, .verdict3(), domaines propres : clé injective (séparateurs dans une chaîne ; NA et NaN distincts) : TRUE puis NA ; FALSE puis NA",
              list(as.vector(ns$.verdict3(list(assure = e_sep, local = ns$.connue3("famille.id_assure", c("a", "a"))),
                                          function(x) !is.na(x$assure) & x$assure != x$local)),
                   as.vector(ns$.verdict3(list(x = e_nan), function(x) x$x %in% NA_real_))),
              list(c(TRUE, NA), c(FALSE, NA)))
# bout en bout : SI1 et SI2 en double, assurés « a\002=b » ou « c », « a » ou « b\002=c » ;
# famille de l'assuré « a » sur chacun : même bilan dans les deux ordres
b <- avec(function(b) {
  s <- b$sinistres
  b$sinistres <- rbind(transform(s[1L, ], id_assure = "a\002=b"), transform(s[1L, ], id_assure = "c"),
                       transform(s[2L, ], id_assure = "a"), transform(s[2L, ], id_assure = "b\002=c"))
  f <- b$famille[c(1L, 1L), ]
  f$id_sinistre <- c("SI1", "SI2")
  f$id_assure <- "a"
  b$famille <- f
  b
})
verifier("#131, .verdict3(), domaines propres à séparateurs : bilan identique dans les deux ordres",
         identical(controler_base(b, A), controler_base(inverser_lignes(b), A)))
# #146 : clé injective des domaines propres quels que soient la locale et le marquage des chaînes
# (octets de chaque texte ; seules les chaînes marquées latin1 sont converties en UTF-8 ; marque
# U / S / B selon l'encodage déclaré, sans lire la locale) :
# (a) « ééé S4: » marqué latin1 et « b » contre « ééé » et « S1:b » (sous une locale UTF-8, paste0()
# traduit le latin1 et la longueur annoncée ne couvre plus le texte inscrit) ; (b) « é » en octets
# UTF-8 sans marque contre le texte « <c3><a9> » (sous une locale non UTF-8, enc2utf8() réécrirait
# la première en échappements identiques à la seconde) ; (c) « é » marqué bytes contre « é » unknown
# de mêmes octets (R les tient pour différentes, `==` FALSE : clés distinctes, marques B et U) ;
# (d) mêmes octets, « é » unknown contre « é » marqué UTF-8 : R les tient pour différentes sous
# LC_ALL=C (`==` FALSE, marques U et S, clés distinctes, verdicts TRUE NA ; NA TRUE) et pour égales
# sous LC_ALL=C.UTF-8 (`==` TRUE : le verdict est celui de deux domaines égaux, NA NA, que donne le
# cas (e), « é » UTF-8 dans les deux domaines ; les deux clés distinctes ne font que découper
# les lignes en deux groupes essayés séparément). Chaque cas dans un sous-processus R, sous
# LC_ALL=C et sous LC_ALL=C.UTF-8, sur le package installé par la batterie : verdicts de .verdict3()
# dans les deux ordres des domaines, avec un prédicat où chaque domaine a un verdict distinct
# (A : NA, B : TRUE).
verdicts_146 <- function(locale) {
  script <- tempfile(fileext = ".R")
  writeLines(c(
    sprintf(".libPaths(c(%s, .libPaths()))", deparse(dirname(find.package("provie")))),
    'ns <- asNamespace("provie")',
    'ent <- function(doms) list(tc = "t.x", valeurs = c(NA, NA), inconnu = c(TRUE, TRUE), index = NULL, domaine = NULL,',
    '                           domaines = doms, d01a = c(TRUE, TRUE))',
    'p <- function(x) !is.na(x$assure) & x$assure != x$local',
    'v <- function(a, b, loc) {',
    '  l <- ns$.connue3("famille.id_assure", c(loc, loc))',
    '  c(as.vector(ns$.verdict3(list(assure = ent(list(a, b)), local = l), p)),',
    '    as.vector(ns$.verdict3(list(assure = ent(list(b, a)), local = l), p)))',
    '}',
    'lat <- iconv("\\u00e9\\u00e9\\u00e9S4:", "UTF-8", "latin1")',
    'o <- rawToChar(as.raw(c(0xc3, 0xa9)))',
    'u <- o; Encoding(u) <- "UTF-8"',
    'by <- o; Encoding(by) <- "bytes"',
    'cat(Sys.getlocale("LC_CTYPE"), Encoding(lat), Encoding(o), Encoding(u), o == u,',
    '    v(c(lat, "b"), c("\\u00e9\\u00e9\\u00e9", "S1:b"), "b"), v(c(o, "b"), c("<c3><a9>", "b"), o),',
    '    v(c(by, "b"), c(o, "b"), o), v(c(o, "b"), c(u, "b"), u), v(c(u, "b"), c(u, "b"), u), sep = "|")'),
    script)
  sortie <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(script)),
                                     stdout = TRUE, stderr = FALSE, env = paste0("LC_ALL=", locale)))
  unlink(script)
  if (length(sortie) == 0L) return(character(0))
  strsplit(utils::tail(sortie, 1L), "|", fixed = TRUE)[[1L]]
}
v_c <- verdicts_146("C")
v_u <- verdicts_146("C.UTF-8")
# cas (a) à (c) et témoin (e) : mêmes verdicts sous les deux locales ; cas (d) : TRUE NA ; NA TRUE
# sous C (o != u), NA NA ; NA NA sous C.UTF-8 (o == u, comme le cas (e))
v_abc <- c("NA", "TRUE", "TRUE", "NA", "NA", "TRUE", "TRUE", "NA", "TRUE", "NA", "NA", "TRUE")
verifier("#146, .verdict3(), clé injective sous LC_ALL=C et LC_ALL=C.UTF-8 (deux processus R) : latin1 contre UTF-8, octets sans marque contre échappements littéraux, bytes contre unknown, unknown contre UTF-8 (égales pour R sous C.UTF-8, différentes sous C), dans les deux ordres des domaines ; chaînes bien marquées latin1, unknown et UTF-8",
         length(v_c) == 25L && length(v_u) == 25L && v_c[1L] == "C" && grepl("utf-?8", v_u[1L], ignore.case = TRUE) &&
           identical(v_c[2:4], c("latin1", "unknown", "UTF-8")) && identical(v_u[2:4], c("latin1", "unknown", "UTF-8")) &&
           identical(v_c[5L], "FALSE") && identical(v_u[5L], "TRUE") &&
           identical(v_c[6:17], v_abc) && identical(v_u[6:17], v_abc) &&
           identical(v_c[18:21], c("TRUE", "NA", "NA", "TRUE")) && identical(v_u[18:21], rep("NA", 4L)) &&
           identical(v_c[22:25], rep("NA", 4L)) && identical(v_u[22:25], rep("NA", 4L)))
# conversion des chaînes latin1 en UTF-8 dans la clé de découpage (code_valeurs() de .verdict3()) :
# le « é » latin1 et le « é » UTF-8 de deux domaines égaux sous LC_ALL=C.UTF-8 reçoivent la même
# clé (lignes essayées ensemble) : 2 appels du prédicat ; sans la conversion, deux clés distinctes :
# 3 appels (mesuré sur le mutant sans la ligne `x[lat] <- enc2utf8(x[lat])`). Le verdict est NA NA
# dans les deux cas, seul le nombre d'appels distingue le mutant. Sous-processus R forcé sous
# LC_ALL=C.UTF-8, sur le package installé par la batterie.
appels_146 <- function(locale) {
  script <- tempfile(fileext = ".R")
  writeLines(c(
    sprintf(".libPaths(c(%s, .libPaths()))", deparse(dirname(find.package("provie")))),
    'ns <- asNamespace("provie")',
    'ent <- function(doms) list(tc = "t.x", valeurs = c(NA, NA), inconnu = c(TRUE, TRUE), index = NULL, domaine = NULL,',
    '                           domaines = doms, d01a = c(TRUE, TRUE))',
    'appels <- 0L',
    'p <- function(x) { appels <<- appels + 1L; !is.na(x$assure) & x$assure != x$local }',
    'l1 <- iconv("\\u00e9", "UTF-8", "latin1")',
    'u1 <- "\\u00e9"',
    'r <- ns$.verdict3(list(assure = ent(list(c(l1, "b"), c(u1, "b"))), local = ns$.connue3("famille.id_assure", c("b", "b"))), p)',
    'cat(Sys.getlocale("LC_CTYPE"), Encoding(l1), Encoding(u1), l1 == u1, as.vector(r), appels, sep = "|")'),
    script)
  sortie <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", shQuote(script)),
                                     stdout = TRUE, stderr = FALSE, env = paste0("LC_ALL=", locale)))
  unlink(script)
  if (length(sortie) == 0L) return(character(0))
  strsplit(utils::tail(sortie, 1L), "|", fixed = TRUE)[[1L]]
}
a_u <- appels_146("C.UTF-8")
verifier("#146, .verdict3(), conversion latin1 vers UTF-8 de la clé de découpage : « é » latin1 et « é » UTF-8 dans deux domaines égaux (sous LC_ALL=C.UTF-8, `==` TRUE), verdict NA NA, 2 appels du prédicat (3 sans la conversion)",
         length(a_u) == 7L && grepl("utf-?8", a_u[1L], ignore.case = TRUE) && identical(a_u[2:4], c("latin1", "UTF-8", "TRUE")) &&
           identical(a_u[5:6], c("NA", "NA")) && identical(a_u[7L], "2"))
# bout en bout (locale de la batterie) : SI1 et SI2 en double avec ces domaines, assuré « b » en
# famille ; bilan identique dans les deux ordres, latin1 comme UTF-8
b_enc <- function(latin1) avec(function(b) {
  s <- b$sinistres
  a1 <- "\u00e9\u00e9\u00e9S4:"
  if (latin1) a1 <- iconv(a1, "UTF-8", "latin1")
  b$sinistres <- rbind(transform(s[1L, ], id_assure = a1), transform(s[1L, ], id_assure = "b"),
                       transform(s[2L, ], id_assure = "\u00e9\u00e9\u00e9"), transform(s[2L, ], id_assure = "S1:b"))
  f <- b$famille[c(1L, 1L), ]
  f$id_sinistre <- c("SI1", "SI2")
  f$id_assure <- "b"
  b$famille <- f
  b
})
verifier_egal("#146, bout en bout : la colonne porte bien la marque latin1 (témoin), bilan identique dans les deux ordres, latin1 comme UTF-8",
              list(Encoding(b_enc(TRUE)$sinistres$id_assure[1L]),
                   identical(controler_base(b_enc(TRUE), A), controler_base(inverser_lignes(b_enc(TRUE)), A)),
                   identical(controler_base(b_enc(FALSE), A), controler_base(inverser_lignes(b_enc(FALSE)), A))),
              list("latin1", TRUE, TRUE))
# règle écrite sur dossiers à A0 (aucune règle V ne lit dossiers.date_ouverture comme valeur :
# .regle() appelée directement) : colonne lue comme valeur, cause directe ; lue pour la vue
# seulement (dans la table ou dans la parente), refus de portée table
ctx <- ctx_complet(q1_33, A0)
ns$.regle(ctx, "essai", "dossiers", "date_ouverture", character(0), "S", "exacte", function() rep(FALSE, 3L))
ns$.regle(ctx, "essai", "dossiers", "id_garantie_souscrite", character(0), "S", "exacte", function() rep(FALSE, 3L),
          vue = "dossiers.date_ouverture")
ns$.regle(ctx, "essai", "beneficiaires", "part", character(0), "S", "exacte", function() FALSE, vue = "dossiers.date_ouverture")
verifier_egal("#33, cas limite 3 étendu, règle V sur une table refusée par propagation (dossiers, à A0) : dossiers.date_ouverture lue comme valeur : D02c (M169) ; lue pour la vue seulement : refus_induit",
              vapply(tail(ctx$non_executes, 3L), `[[`, "", "cause"), c("D02c", "refus_induit", "refus_induit"))
# garde de .regle() en mode partiel : un verdict inconnu (NA) sans refus de valeur qui
# l'explique est une erreur interne (une valeur refusée, D02c de SI1, rend la règle partielle ;
# le verdict NA rendu sur DO3, fille de SI2, n'en procède pas)
ctx <- ctx_complet(avec(function(b) { b$sinistres$date_saisie[1L] <- D("2027-01-05"); b }), A0)
garde <- tryCatch({
  ns$.regle(ctx, "essai", "dossiers", "date_ouverture", c("dossiers.id_sinistre", "sinistres.id_sinistre", "sinistres.date_saisie"),
            "S", "exacte", function() c(FALSE, FALSE, NA), partiel = TRUE, parente = c("id_sinistre", "sinistres", "id_sinistre"))
  "aucune erreur"
}, error = function(e) conditionMessage(e))
verifier("#33, garde de la règle P partielle : verdict inconnu sans refus de valeur qui l'explique : erreur interne de provie",
         startsWith(garde, "erreur interne de provie : ") && grepl("sans refus de valeur", garde, fixed = TRUE))
# logique à trois valeurs par la parente (audit, M4) : DO3, de date d'ouverture refusée (D02c ;
# manquante avant le dictionnaire 1.6, devenue D03g à 60b), a pour parente SI2, saisi après A0 :
# invisible de façon déterminée
r <- cb(avec(function(b) { b$sinistres$date_saisie[2L] <- D("2025-08-01"); b$dossiers$date_ouverture[3L] <- D("1900-01-01"); b }), A0)
verifier_egal("#33, logique à trois valeurs par la parente : dossiers.date_ouverture[3] refusée (D02c), SI2 saisi après A0 : DO3 invisible de façon déterminée, hors de visibilite_non_determinee (nombre_visibles 0)",
              list(any(r$vue$visibilite_non_determinee$table == "dossiers"),
                   refus(r, "D02c", "dossiers", "date_ouverture")$nombre_visibles),
              list(FALSE, 0L))
r <- cb(avec(function(b) { b$prestations$date_saisie[2L] <- NA; b$prestations$date_reglement[2L] <- NA; b }), A0,
        declarations = list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(prestations = 0))))
verifier_egal("#33, cas limite 2, autre date de visibilité : PR2 sans date de saisie (D03g) et de date de règlement manquante, sous H de D03g : la date de saisie retenue ne détermine pas la visibilité, PR2 non déterminée sous D03i, d'origine prestations.date_reglement (dictionnaire 1.6, P18 (b) ; avant : sous le refus manquant_obligatoire) (audit, M18)",
              nd_de(r), "prestations NA D03i prestations.date_reglement 1 PR2")
verifier_egal("#33, M201 : SI2 de date de saisie refusée (D02c), à A0 : visibilité non déterminée pour les comptes du bilan (nombre_visibles NA), quelle que soit la valeur refusée, qui n'est pas lue (audit, M6)",
              refus(r33$si_saisie, "D02c", "sinistres", "date_saisie")$nombre_visibles, NA_integer_)
# décision du mainteneur du 9 novembre 2026 (Q2) : à l'extraction, la vue est la base entière
# et une composante qui ne lit une colonne que pour la visibilité n'est plus empêchée par son
# refus ; une composante qui la lit comme valeur le reste (M169)
r <- cb(avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b$sinistres$canal_declaration[1L] <- "zzz"; b }))
x <- r$enjeu[r$enjeu$motif == "hors_domaine" & r$enjeu$famille == "ensemble" & r$enjeu$garantie == "ensemble", ]
verifier_egal("#33, Q2 : dossiers.date_ouverture[1] manquante, enjeu d'un écart de SI1 à l'extraction : les quatre composantes chiffrées (DO1 compris : 60750, 60000, 3000, 0), aucune empêchée",
              list(paste(x$composante, x$montant, x$cause), nrow(ligne(r$controles_non_executes, ns$COMPOSANTES_ENJEU$composante, "dossiers"))),
              list(paste(ns$COMPOSANTES_ENJEU$composante[1:4], c(60750, 60000, 3000, 0), NA), 0L))
r <- cb(avec(function(b) { b$evenements$date_saisie[4L] <- D("2027-02-01"); b$sinistres$canal_declaration[1L] <- "zzz"; b }))
# Portée ligne (#72) : seul le porteur qui lit la ligne refusée EV4 (fixation de DO1) comme
# valeur est sans valeur : capital_fixe de DO1, cause D02c ; la rente de DO2 (3 000) et
# l'indemnité journalière (0) sont chiffrées (avant #72 : composantes 2 à 4 empêchées pour tout
# porteur, trois lignes D02c dans controles_non_executes)
verifier_egal("#33, Q2 et M169 : evenements.date_saisie[4] refusée (D02c), à l'extraction : capital_fixe de DO1, qui lit EV4 comme valeur (départage des derniers événements, spécification, § 4.2), reste sans valeur, cause D02c ; rente (3 000), indemnité journalière (0) et paiements_cumules (60 750) chiffrés (#72)",
              list(ligne(r$controles_non_executes, ns$COMPOSANTES_ENJEU$composante[1:4], "evenements", "date_saisie")$code,
                   ligne(r$controles_non_executes, ns$COMPOSANTES_ENJEU$composante[1:4], "evenements", "date_saisie")$cause,
                   with(r$enjeu[r$enjeu$motif == "hors_domaine" & r$enjeu$famille == "ensemble" & r$enjeu$garantie == "ensemble" &
                                  !is.na(r$enjeu$table), ], paste(composante, montant, cause))),
              list("capital_fixe", "D02c", c("paiements_cumules 60750 NA", "capital_fixe NA D02c", "rente_annuelle_en_vigueur 3000 NA",
                                             "ij_en_vigueur 0 NA")))
# codes détectés par la règle V (sur la vue à l'arrêté : hors du critère d'invariance) ; D10c
# sous dossiers.date_ouverture manquante n'est plus détecté à A0 sur DO2 : DO1, dossier décès
# du même sinistre, n'est que non déterminé, DO2 est écarté (#40, W1, M209)
codes_v <- c("somme_parts", "D01b", "D02a", "D03a", "D03b", "D03c", "D03e", "D03f", "D03h", "D05", "D06", D07S,
             "D10b", "D10c", "D13")
sans_v <- function(x) { x <- x[!(x$code %in% codes_v), , drop = FALSE]; rownames(x) <- NULL; x }
sans_comptes <- function(x) x[, !(names(x) %in% c("nombre_visibles", "nombre_dossiers")), drop = FALSE]
verifier("#33, invariance en A (spécification, § 2.5, critère 1) : bases à refus de valeur, controles des règles B et P et refus_tables (hors nombre_visibles et nombre_dossiers) identiques à l'extraction et à A0, sans exception",
         all(vapply(names(v33), function(n) {
           ra <- cb(v33[[n]]); r0 <- r33[[n]]
           identical(sans_v(ra$controles), sans_v(r0$controles)) &&
             identical(sans_comptes(ra$refus_tables), sans_comptes(r0$refus_tables))
         }, NA)) && nrow(ligne(r33$date_ouverture$controles, "D10c", "dossiers")) == 0L)
# performance : rattachement des événements par le sinistre restreint aux événements sans dossier (linéaire)
perf <- function(nd) {
  b <- base_ref
  dz <- b$dossiers[rep(1L, nd), ]; dz$id_dossier <- sprintf("DX%06d", seq_len(nd)); b$dossiers <- rbind(b$dossiers, dz)
  ez <- b$evenements[rep(4L, nd), ]; ez$id_evenement <- sprintf("EX%06d", seq_len(nd)); ez$id_dossier <- dz$id_dossier
  b$evenements <- rbind(b$evenements, ez, ez[1L, ])   # D01a sur evenements : l'enjeu rattache les événements
  b
}
verifier_egal("performance : paires de clés (.paires, .composer) sans jointure par merge, triées par i puis j, doublons de clé compris",
              list(ns$.paires(c("a", NA, "b", "a"), c("b", "a", "a", NA)),
                   ns$.composer(data.frame(i = 1:2, j = c(2L, 1L)), data.frame(i = c(1L, 2L, 2L), j = c(10L, 20L, 30L)))),
              list(data.frame(i = c(1L, 1L, 3L, 4L, 4L), j = c(2L, 3L, 1L, 2L, 3L)), data.frame(i = c(1L, 1L, 2L), j = c(20L, 30L, 10L))))
# croissance plutôt que durée, et travail plutôt qu'horloge (une durée dépend de la charge de
# la machine ; réserve m-a de l'audit, #45) : travail de controler_base (travail_de() de
# tests/harnais.R : somme des tailles des arguments des opérations vectorielles de base,
# comptées dans controler_base et dans toutes les fonctions du package qu'elle appelle),
# rapport du travail à 2 000 et 500 dossiers : environ 3,5 (linéaire, frais fixes compris ;
# 4 sans eux) ; 12 si le rattachement par le sinistre n'est pas restreint aux événements sans
# dossier (rattachement d'avant (ii-c), paires de chaque événement avec tous les dossiers du
# sinistre ; mesuré). Borne 6 : seule une croissance quadratique la franchit.
verifier("performance : travail de controler_base de 500 à 2 000 dossiers d'un même sinistre (écart D01a sur evenements) multiplié par moins de 6 (rattachement linéaire ; quadratique : 12)",
         travail_cb(perf(2000L)) / travail_cb(perf(500L)) < 6)

section("donnees : règle B à trois valeurs, par strates (#42, M217 ; spécification v1.5, § 2.2, B.1 à B.5 ; § 2.5, critères B1 à B8)")
# B8 (i) : acyclicité de la constante interne .LECTURES_REGLE_B (tri topologique de Kahn
# complet, .strates_regle_b()) et strates du § 2.2, B.3 (résultat exact à 26c23c9)
strate_de <- function(k) sort(names(st)[st == k], method = "radix")
site8 <- paste0("garanties_souscrites.", c("type_franchise", "regle_complement", "type_rente_conjoint", "option_iad",
                                           "periodicite_prestation", "terme_prestation", "conjoint_vise",
                                           "versement_double_effet", "non_remariage", "prolongation_handicap",
                                           "maintien_double_effet", "clause_type_beneficiaire"))
# dictionnaire 1.6 (P6) : maintien_deces lit code_garantie et contrats.nature_contrat (strate 1) ;
# taux_technique_tarif lit en plus maintien_deces et contrats.nature_contrat (strate 2) : quatre
# arêtes et un nœud de plus qu'à a5e8970 (39 arêtes, 49 nœuds)
verifier_egal("B8 (i) : graphe de la règle B acyclique (tri topologique complet) : 43 arêtes, 50 nœuds ; strates 1 à 3 du § 2.2, B.3 (maintien_deces en strate 1, taux_technique_tarif en strate 2, dictionnaire 1.6) ; puits 4",
              list(sum(lengths(lec$colonne)), length(st), strate_de(1L), strate_de(2L), strate_de(3L), ns$.STRATE_PUITS),
              list(43L, 50L,
                   sort(c("affiliations.date_designation", "affiliations.date_saisie_fin", "affiliations.motif_fin",
                          "assures.date_situation_familiale", "contrats.date_saisie_fin", "contrats.date_terme",
                          "contrats.jour_echeance", "contrats.motif_fin", "cotisations.montant", "evenements.type_evenement",
                          "famille.situation", site8, "garanties_souscrites.college", "garanties_souscrites.maintien_deces",
                          "prestations.debut_periode", "prestations.fin_periode", "prestations.montant", "victimes.date_deces"),
                        method = "radix"),
                   sort(c("evenements.categorie_invalidite", "evenements.montant", "evenements.motif",
                          "evenements.source_information", "famille.date_naissance", "garanties_souscrites.taux_technique_tarif"),
                        method = "radix"),
                   "evenements.date_effet", 4L))
cycle <- tryCatch({ ns$.strates_regle_b(list(a = "b", b = "c", c = "a")); "aucune erreur" }, error = function(e) conditionMessage(e))
verifier("B8 (i) : un cycle est une erreur interne de provie (aucun point fixe)",
         startsWith(cycle, "erreur interne de provie : graphe de la ") && grepl("gle B cyclique (b, c, a)", cycle, fixed = TRUE))
# B8 (ii) : couverture de la constante, recoupée avec les appels de .regle() de la règle B du
# registre (.regles_b() : base squelette, toutes tables et colonnes du dictionnaire ; #56,
# point 4), sur le modèle du recensement (B.2) : pour chaque appel enregistré, les colonnes non
# clés refusables pour leur valeur de `lit` (colonnes contrôlées par une règle R de portée
# colonne), hors la colonne contrôlée, sont exactement celles de la constante, par portée et
# colonne contrôlée
appels_b <- ns$.regles_b(d)
portee_b <- vapply(appels_b, function(k) ns$.portee_effective(d, k$code, k$table, k$colonne), "")
# depuis #72, un refus de valeur a la portée effective ligne : dans la règle B, elle se lit
# comme la portée colonne (spécification `donnees` v1.9, § 9.2 : règles B et V inchangées)
portee_b[portee_b == "ligne"] <- "colonne"
soi_b <- vapply(appels_b, function(k) paste(k$table, k$colonne, sep = "."), "")
refusables <- unique(soi_b[portee_b == "colonne" & vapply(appels_b, `[[`, "", "traitement") == "R"])
lus_b <- lapply(seq_along(appels_b), function(i) setdiff(intersect(appels_b[[i]]$lit, refusables), soi_b[i]))
concernee <- lengths(lus_b) > 0L
recensees <- function(p) {
  s <- unique(soi_b[concernee & portee_b == p])
  x <- lapply(s, function(tc) sort(unique(unlist(lus_b[concernee & portee_b == p & soi_b == tc])), method = "radix"))
  stats::setNames(x, s)[sort(s, method = "radix")]
}
constante <- function(p) lapply(lec[[p]], sort, method = "radix")[sort(names(lec[[p]]), method = "radix")]
verifier_egal("B8 (ii) : couverture : colonnes refusables lues par chaque règle concernée = constante .LECTURES_REGLE_B (portée colonne et portée table) ; 436 appels de .regle() enregistrés en règle B, 109 colonnes refusables, 85 règles concernées (60 de portée colonne, 25 de portée table), toutes R (B.2) ; dictionnaire 1.6 : deux règles de maintien_deces (manquant_obligatoire, hors_domaine) ; 60b : sept règles manquant_obligatoire retirées (colonnes de D03i, et de D03g sur dossiers, catastrophes, victimes), une règle hors_domaine du domaine du collège ajoutée (M656)",
              list(recensees("colonne"), recensees("table"), length(appels_b), length(refusables), sum(concernee),
                   sum(concernee & portee_b == "colonne"), sum(concernee & portee_b == "table"),
                   unique(vapply(appels_b[concernee], `[[`, "", "traitement"))),
              list(constante("colonne"), constante("table"), 436L, 109L, 85L, 60L, 25L, "R"))
# B8 (ii), recoupement du registre avec les appels réellement exécutés (#56, reprise, m2) :
# trace de .regle() pendant controler_base(), hors relevé du registre (contexte squelette, arrêté
# NA) ; un appel est exécuté s'il est en règle B et retenu par `ctx$passe` (passes du domaine)
# ou hors passe (clés). Sur la base de référence (toutes tables et colonnes), l'ensemble des
# clés (code, table, colonne, lit, traitement) exécutées est égal au registre, en multiensemble
# (436 appels, 431 clés distinctes : cinq règles génériques et propres de même clé) ; sur v1-modeste-06 à 2025-12-31 (cinq tables facultatives absentes), il y est inclus.
cle_appel <- function(k) paste(k$code, k$table, k$colonne, paste(k$lit, collapse = ","), k$traitement, sep = "|")
executes_b <- function(b, arrete) {
  .GlobalEnv$.appels_b <- list()
  suppressMessages(trace(".regle", where = ns, print = FALSE, tracer = quote(
    if (is.null(ctx$refus_pv) && !is.na(ctx$arrete) && (is.null(ctx$passe) || ctx$passe(code, table, colonne, lit, traitement)))
      .GlobalEnv$.appels_b[[length(.GlobalEnv$.appels_b) + 1L]] <- list(code = code, table = table, colonne = colonne,
                                                                        lit = lit, traitement = traitement))))
  on.exit({ suppressMessages(untrace(".regle", where = ns)); rm(".appels_b", envir = .GlobalEnv) })
  invisible(provie::controler_base(b, arrete))
  vapply(.GlobalEnv$.appels_b, cle_appel, "")
}
registre_b <- vapply(appels_b, cle_appel, "")
exec_ref <- executes_b(base_ref, A)
exec_j3 <- executes_b(lire_jeu(file.path(racine, "inst", "extdata", "jeux", "v1-modeste-06"))$base, D("2025-12-31"))
verifier_egal("B8 (ii), registre et exécution (#56, m2) : base de référence, clés exécutées = registre (436 appels, 431 clés distinctes) ; v1-modeste-06 à 2025-12-31 : 364 clés exécutées, toutes dans le registre (dictionnaire 1.6 : deux règles de maintien_deces de plus ; 60b : manquant_obligatoire retiré des colonnes de D03i et de D03g sur dossiers, hors_domaine du collège ajouté)",
              list(sort(exec_ref, method = "radix"), length(registre_b), length(unique(registre_b)), length(exec_j3),
                   all(exec_j3 %in% registre_b)),
              list(sort(registre_b, method = "radix"), 436L, 431L, 364L, TRUE))
cles_b <- unique(paste(vapply(appels_b[concernee], `[[`, "", "code"), soi_b[concernee], sep = "|"))
lignes_b <- function(r) {
  x <- r$controles_non_executes
  x <- x[paste(x$code, paste(x$table, x$colonne, sep = "."), sep = "|") %in% cles_b, c("code", "table", "colonne", "cause")]
  rownames(x) <- NULL
  x
}
# lignes partielles de la règle B attendues (critères B1 à B7) : (code, table, colonne, cause)
partielles <- function(...) {
  x <- do.call(rbind, lapply(list(...), function(k) data.frame(code = k[1L], table = k[2L], colonne = k[3L], cause = k[4L],
                                                               stringsAsFactors = FALSE)))
  x <- ns$.trier(x, d)
  rownames(x) <- NULL
  x
}
r42 <- lapply(cas42, cb, arrete = A)
r42_a0 <- lapply(cas42, cb, arrete = A0)
b1_lignes <- partielles(c("D02c", "evenements", "date_effet", hd), c(hd, "evenements", "id_dossier", hd),
                        c(hd, "evenements", "id_rente", hd), c(hd, "evenements", "motif", hd),
                        c("manquant_obligatoire", "evenements", "montant", hd),
                        c("manquant_obligatoire", "evenements", "source_information", hd))
verifier_egal("B1 : EV6 de type zzz, à A0 et à A : plus de D02c induit, seul hors_domaine sur type_evenement ; six lignes partielles de la règle B, cause hors_domaine",
              list(refus_de_b(r42$B1), refus_de_b(r42_a0$B1), lignes_b(r42$B1), lignes_b(r42_a0$B1)),
              list("evenements type_evenement hors_domaine ligne EV6", "evenements type_evenement hors_domaine ligne EV6",
                   b1_lignes, b1_lignes))
x <- r42_a0$B1$vue$visibilite_non_determinee
# #105, lot V, G1 : D02a sur evenements s'exécute en logique de Kleene ; EV6, non déterminée, est
# hors de sa population (avant G1 : règle bloquée, cause hors_domaine)
verifier_egal("B1 : à A0, une seule rangée non déterminée (hors_domaine, origine evenements.type_evenement) ; D02a exécutée sans ligne non exécutée (#105, G1) ; cause de D02b (règle P partielle) : hors_domaine",
              list(paste(x$table, x$motif, x$origine, x$identifiants),
                   ligne(r42_a0$B1$controles_non_executes, "D02a", "evenements", "date_effet")$cause,
                   ligne(r42_a0$B1$controles_non_executes, "D02b", "evenements", "date_saisie")$cause),
              list("evenements hors_domaine evenements.type_evenement EV6", character(0), hd))
verifier_egal("B2 : EV5 de type fixation_capital (incompatible avec la rente d'éducation) : le type reste refusé (auto-lecture), plus de refus de id_rente ni de portée table de evenements ; cinq lignes partielles, cause hors_domaine",
              list(refus_de_b(r42$B2), lignes_b(r42$B2)),
              list("evenements type_evenement hors_domaine ligne EV5",
                   partielles(c(hd, "evenements", "id_dossier", hd), c(hd, "evenements", "id_rente", hd),
                              c(hd, "evenements", "montant", hd), c("manquant_obligatoire", "evenements", "motif", hd),
                              c("manquant_obligatoire", "evenements", "source_information", hd))))
x <- lignes_b(r42$B3)
attendues_b3 <- partielles(c("chevauchement", "garanties_souscrites", NA, hd), c("D10a", "dossiers", "id_garantie_souscrite", hd),
                           c("D10a", "prestations", "type_prestation", hd), c(hd, "parametres", "parametre", hd),
                           c(hd, "evenements", "type_evenement", hd), c("manquant_obligatoire", "evenements", "id_rente", hd),
                           c(hd, "garanties_souscrites", "type_franchise", hd), c(hd, "garanties_souscrites", "regle_complement", hd),
                           c(hd, "garanties_souscrites", "periodicite_prestation", hd),
                           c(hd, "garanties_souscrites", "terme_prestation", hd))
manquants_b3 <- x$colonne[x$code == "manquant_obligatoire" & x$table == "garanties_souscrites"]
verifier_egal("B3 : GS2 de code zzz : une seule rangée de refus (code_garantie), sans refus induit ; lignes partielles, cause hors_domaine, dont D10a (dossiers, prestations), chevauchement, parametres.parametre, les quatre colonnes conditionnelles présentes de GS2, type_evenement et id_rente de evenements, et neuf manquant_obligatoire (huit du site 8 ; maintien_deces, requise si GS2 est un décès de son contrat collectif, dictionnaire 1.6)",
              list(refus_de_b(r42$B3), all(x$cause == hd), do.call(paste, attendues_b3) %in% do.call(paste, x),
                   sort(manquants_b3, method = "radix")),
              list("garanties_souscrites code_garantie hors_domaine ligne GS2", TRUE, rep(TRUE, nrow(attendues_b3)),
                   sort(c("type_rente_conjoint", "option_iad", "conjoint_vise", "versement_double_effet", "non_remariage",
                          "prolongation_handicap", "maintien_double_effet", "clause_type_beneficiaire", "maintien_deces"),
                        method = "radix")))
verifier_egal("B4 : CT2 de nature zzz : une seule rangée (nature_contrat) ; lignes partielles manquant_obligatoire sur id_adherent, hors_domaine sur id_assure et date_terme, manquant_obligatoire sur maintien_deces (GS4, décès de CT2 : requise si CT2 est collectif, dictionnaire 1.6), cause hors_domaine",
              list(refus_de_b(r42$B4), lignes_b(r42$B4)),
              list("contrats nature_contrat hors_domaine ligne CT2",
                   partielles(c("manquant_obligatoire", "contrats", "id_adherent", hd), c(hd, "contrats", "id_assure", hd),
                              c(hd, "contrats", "date_terme", hd), c("manquant_obligatoire", "garanties_souscrites", "maintien_deces", hd))))
verifier_egal("B5 : EV3 de type sortie (non programmable), effet 2027-03-01 après l'extraction : D02c sur date_effet, inchangé ; aucune ligne partielle de la règle B",
              list(refus_de_b(r42$B5), nrow(lignes_b(r42$B5))), list("evenements date_effet D02c ligne EV3", 0L))
verifier_egal("B6 : EV6 de motif zzz (chaîne jusqu'à la strate 3) : hors_domaine sur motif seul ; ligne partielle (D02c, evenements, date_effet), cause hors_domaine",
              list(refus_de_b(r42$B6), lignes_b(r42$B6)),
              list("evenements motif hors_domaine ligne EV6", partielles(c("D02c", "evenements", "date_effet", hd))))
verifier_egal("B7 : BE1 de qualité zzz, à A0 : qualite seule refusée (plus de refus de portée table sur id_membre) ; ligne partielle (hors_domaine, beneficiaires, id_membre), cause hors_domaine",
              list(refus_de_b(r42_a0$B7), lignes_b(r42_a0$B7)),
              list("beneficiaires qualite hors_domaine ligne BE1", partielles(c(hd, "beneficiaires", "id_membre", hd))))
# critère 1 (v1.5) : les lignes de controles_non_executes nées de la règle B sont invariantes en A
verifier("critère 1 (v1.5) : lignes partielles de la règle B identiques à A0 et à A (B1 à B7)",
         all(vapply(names(cas42), function(n) identical(lignes_b(r42[[n]]), lignes_b(r42_a0[[n]])), NA)))
# auto-lecture retirée de la cause (spécification, § 2.2, B.1 et B.5 : la colonne contrôlée n'est
# ni une colonne à valeur inconnue ni une cause ; branche `admet` de .regle(), audit final de #42) :
# EV3 de type vide (chaine_vide) et de source_information zzz (hors_domaine), à A ; la ligne
# partielle (hors_domaine, evenements, source_information) a pour cause chaine_vide, non
# hors_domaine, plus petit code, qui serait retenu si la colonne contrôlée était une cause
# (#59). Avant #123, la configuration inverse (type zzz, source_information vide) ; une chaîne
# vide n'étant plus une valeur présente pour la condition de sa colonne, la règle n'y laisse
# plus de ligne partielle (#123, ci-dessous)
r <- cb(avec(function(b) { b$evenements$type_evenement[3L] <- ""; b$evenements$source_information[3L] <- "zzz"; b }), A)
x <- lignes_b(r)
verifier_egal("#42, auto-lecture : EV3 de type \"\" et de source_information zzz : deux refus de valeur ; ligne partielle (hors_domaine, evenements, source_information), cause chaine_vide (non hors_domaine, la colonne contrôlée n'est pas une cause)",
              list(refus_de_b(r), x$cause[x$code == hd & x$table == "evenements" & x$colonne == "source_information"]),
              list(c("evenements type_evenement chaine_vide ligne EV3", "evenements source_information hors_domaine ligne EV3"), "chaine_vide"))
# garde de .regle() en règle B : un verdict inconnu sans refus de valeur qui l'explique est
# une erreur interne (spécification, § 2.2, B.5)
ctx <- ns$.contexte(base_ref, d, list(date_extraction = A), A)
garde_b <- tryCatch({
  ns$.regle(ctx, "essai", "dossiers", "date_ouverture", character(0), "R", "exacte", function() c(FALSE, NA, FALSE),
            partiel = TRUE)
  "aucune erreur"
}, error = function(e) conditionMessage(e))
verifier("#42, garde de la règle B à trois valeurs : verdict inconnu sans refus de valeur qui l'explique : erreur interne de provie",
         startsWith(garde_b, "erreur interne de provie : ") && grepl("gle B : ligne", garde_b, fixed = TRUE) &&
           grepl("sans refus de valeur", garde_b, fixed = TRUE))

# Critère 6 (a) (vérification, non preuve) : pour chaque règle qui lit une valeur refusée, la
# valeur est remplacée par chaque valeur du domaine de sa colonne (et l'absence pour une colonne
# non obligatoire ; pour une date ou un nombre, des valeurs contrastées autour des bornes lues),
# les autres valeurs gardant leur état de la base (refus de valeur de la règle B) : la ligne est
# écartée si et seulement si le verdict varie, sinon elle a le verdict commun. Les règles de
# portée colonne de la colonne substituée sont exclues (auto-lecture). Règle B seule, sur une
# copie de l'espace de noms dont .regle() consigne les verdicts et dont .refus_valeur_de() rend,
# pour les essais, l'état de la base hors la cellule substituée, lue comme connue (copie_ns(),
# définie en tête du fichier).
verdicts_b <- function(b, etat = NULL, cellule = NULL) {
  env <- copie_ns()
  journal <- new.env()
  journal$l <- list()
  regle0 <- env$.regle
  env$.regle <- function(ctx, code, table, colonne, lit, traitement, detection, f, ...) {
    regle0(ctx, code, table, colonne, lit, traitement, detection, function() {
      r <- f()
      journal$l[[length(journal$l) + 1L]] <- list(cle = paste(code, table, colonne, sep = "|"), soi = paste(table, colonne, sep = "."),
                                                  lit = lit, portee = ns$.portee_effective(d, code, table, colonne),
                                                  r = as.logical(r))
      r
    }, ...)
  }
  if (!is.null(etat)) {
    rvd0 <- env$.refus_valeur_de
    env$.refus_valeur_de <- function(ctx, table, colonne) {
      if (!is.null(ctx$refus_pv)) return(rvd0(ctx, table, colonne))
      r <- etat[[table]][[colonne]]
      if (table == cellule$table && colonne == cellule$colonne) {
        r <- Filter(function(x) length(x$lignes) > 0L, lapply(r, function(x) { x$lignes <- setdiff(x$lignes, cellule$ligne); x }))
      }
      if (length(r)) r else NULL
    }
  }
  ctx <- env$.contexte(b, d, list(date_extraction = A), A)
  env$.regle_forme(ctx)
  env$.regle_domaine(ctx)
  env$.regle_cles(ctx)
  list(journal = journal$l, etat = ctx$refus_valeur)
}
# un cas : base, cellule refusée (table, colonne, ligne), domaine substitué (NULL : .domaine3())
substitution <- function(b, table, colonne, ligne, domaine = NULL) {
  tc <- paste(table, colonne, sep = ".")
  if (is.null(domaine)) domaine <- ns$.domaine3(list(dico = d), table, colonne)
  base <- verdicts_b(b)
  essais <- lapply(seq_along(domaine), function(k) {
    bk <- b
    bk[[table]][[colonne]][ligne] <- domaine[k]
    verdicts_b(bk, base$etat, list(table = table, colonne = colonne, ligne = ligne))$journal
  })
  lit_cellule <- vapply(base$journal, function(j) tc %in% c(j$soi, j$lit) && !(j$portee != "table" && j$soi == tc), NA)
  alignes <- all(vapply(essais, function(e) identical(vapply(e, `[[`, "", "cle"), vapply(base$journal, `[[`, "", "cle")), NA))
  ecarts <- character(0)
  ecartees <- 0L
  for (i in which(lit_cellule)) {
    m <- do.call(cbind, lapply(essais, function(e) e[[i]]$r))
    attendu <- ifelse(apply(is.na(m), 1L, any), NA, ifelse(apply(m, 1L, all), TRUE, ifelse(apply(!m, 1L, all), FALSE, NA)))
    if (!identical(base$journal[[i]]$r, attendu)) ecarts <- c(ecarts, base$journal[[i]]$cle)
    ecartees <- ecartees + sum(is.na(base$journal[[i]]$r))
  }
  list(colonne = tc, alignes = alignes, regles = sum(lit_cellule), ecarts = ecarts, ecartees = ecartees, base = base$journal)
}
dates <- function(...) as.Date(c(...))
gs5 <- function(b) {   # version décès close de CT1, antérieure à GS1
  x <- b$garanties_souscrites[1L, ]
  x$id_garantie_souscrite <- "GS5"; x$date_effet <- D("2010-01-01"); x$date_fin <- D("2014-12-31")
  b$garanties_souscrites <- rbind(b$garanties_souscrites, x)
  b
}
site4_na <- avec(function(b) {
  b$contrats$id_contrat[2L] <- NA; b$garanties_souscrites$id_contrat[4L] <- NA; b$garanties_souscrites$code_garantie[4L] <- "zzz"
  b
})
six_codes <- avec(function(b) {
  b$garanties_souscrites$date_effet[3L] <- D("2025-06-01"); b$garanties_souscrites$code_garantie[3L] <- "zzz"
  for (k in 1:4) {
    x <- b$garanties_souscrites[1L, ]
    x$id_garantie_souscrite <- paste0("GSX", k)
    x$code_garantie <- c("rente_conjoint", "rente_education", "double_effet", "invalidite")[k]
    x$maintien_deces <- NA   # hors du décès : manquante (dictionnaire 1.6, P6)
    b$garanties_souscrites <- rbind(b$garanties_souscrites, x)
  }
  b
})
corpus <- list(
  list(cas42$B1, "evenements", "type_evenement", 6L),                                         # strate 1, puis 2 et 3
  list(cas42$B2, "evenements", "type_evenement", 5L),                                         # refus relationnel (site 31)
  list(cas42$B6, "evenements", "motif", 6L),                                                  # chaîne jusqu'à la strate 3
  list(cas42$B3, "garanties_souscrites", "code_garantie", 2L),                                # strate 0 lue en strate 1
  list(avec(function(b) { b$contrats$nature_contrat[2L] <- "zzz"; b$garanties_souscrites$college[4L] <- "C1"; b }),
       "contrats", "nature_contrat", 2L),                                                     # jointure (garanties_souscrites.college)
  list(avec(function(b) { b$contrats$date_fin[1L] <- D("1900-01-01"); b }), "contrats", "date_fin", 1L,
       dates(NA, "1901-01-01", "2020-01-01", "2026-12-31", "2030-01-01")),
  list(avec(function(b) { b$contrats$mois_echeance[1L] <- 13L; b$contrats$jour_echeance[1L] <- 31L; b }),
       "contrats", "mois_echeance", 1L, 1:12),
  list(avec(function(b) { b$assures$situation_familiale[2L] <- "zzz"; b }), "assures", "situation_familiale", 2L),
  list(avec(function(b) { b$assures$nombre_enfants_charge[2L] <- 25L; b }), "assures", "nombre_enfants_charge", 2L, c(NA, 0:20)),
  list(avec(function(b) { b$affiliations$date_fin[1L] <- D("1900-01-01"); b }), "affiliations", "date_fin", 1L,
       dates(NA, "1901-01-01", "2020-01-01", "2026-12-31", "2030-01-01")),
  list(avec(function(b) { b$affiliations$designation[1L] <- "zzz"; b }), "affiliations", "designation", 1L),
  list(avec(function(b) { b$famille$situation[1L] <- "zzz"; b }), "famille", "situation", 1L),
  list(avec(function(b) { b$famille$lien[1L] <- "zzz"; b }), "famille", "lien", 1L),
  list(avec(function(b) { b$sinistres$nature_sinistre[2L] <- "zzz"; b }), "sinistres", "nature_sinistre", 2L),
  list(avec(function(b) { b$prestations$type_prestation[1L] <- "zzz"; b }), "prestations", "type_prestation", 1L),
  list(avec(function(b) { b$prestations$nature_mouvement[1L] <- "zzz"; b$prestations$montant[1L] <- -10; b }),
       "prestations", "nature_mouvement", 1L),
  list(avec(function(b) { b$cotisations$nature_mouvement[1L] <- "zzz"; b }), "cotisations", "nature_mouvement", 1L),
  list(cas42$B7, "beneficiaires", "qualite", 1L),
  list(avec(function(b) { b$victimes$statut_victime[1L] <- "zzz"; b }), "victimes", "statut_victime", 1L),
  list(avec(function(b) { b$garanties_souscrites$college[2L] <- ""; b$affiliations$college[1L] <- "C2"; b }),
       "garanties_souscrites", "college", 2L, c("ensemble", "C2", "C3")),
  # maintien_deces (dictionnaire 1.6, P6) : refusé sur le décès collectif GS1 (manquant), taux présent :
  # le hors_domaine du taux en dépend (FALSE : hors condition)
  list(avec(function(b) { b$garanties_souscrites$maintien_deces[1L] <- NA; b$garanties_souscrites$taux_technique_tarif[1L] <- 0.01; b }),
       "garanties_souscrites", "maintien_deces", 1L),
  list(avec(function(b) { b <- gs5(b); b$garanties_souscrites$date_effet[1L] <- D("1900-01-01"); b }),
       "garanties_souscrites", "date_effet", 1L, dates("1901-01-01", "2014-12-31", "2015-01-01", "2026-12-31")),
  list(avec(function(b) { b <- gs5(b); b$garanties_souscrites$date_fin[5L] <- D("9999-12-31"); b }),
       "garanties_souscrites", "date_fin", 5L, dates(NA, "1901-01-01", "2009-12-31", "2014-12-31", "2015-01-01", "9999-12-30")),
  list(avec(function(b) { b$parametres$age_max[4L] <- 130L; b }), "parametres", "age_max", 4L, c(NA, 0L, 17L, 18L, 25L, 120L)),
  # site 4 : seule garantie (GS4) d'un contrat individuel (CT2) de code refusé ; puis clés NA
  # (une clé manquante ne s'apparie à aucune ligne, .existe_kleene() ; #56, point 6)
  list(avec(function(b) { b$garanties_souscrites$code_garantie[4L] <- "zzz"; b$contrats$date_terme[2L] <- D(NA); b }),
       "garanties_souscrites", "code_garantie", 4L),
  list(site4_na, "garanties_souscrites", "code_garantie", 4L),
  # chevauchement, lecture exacte (réserve R1 d'actuary) : GS3 de code refusé, ouverte au
  # 2025-06-01, face aux six codes ouverts sur CT1 et le même collège : vraie pour toute valeur
  list(six_codes, "garanties_souscrites", "code_garantie", 3L))
battue <- lapply(corpus, function(k) substitution(k[[1L]], k[[2L]], k[[3L]], k[[4L]], if (length(k) > 4L) k[[5L]]))
colonnes_lues <- unique(unlist(lapply(c(lec$colonne, lec$table), identity)))
verifier_egal("critère 6 (a) : corpus de substitution couvrant les 23 colonnes lues du tableau du § 2.2 (maintien_deces ajoutée par le dictionnaire 1.6) ; essais alignés sur la base (mêmes règles, même ordre) ; chaque cas compare au moins une règle et écarte au moins une ligne",
              list(sort(unique(vapply(battue, `[[`, "", "colonne")), method = "radix"), sort(colonnes_lues, method = "radix"),
                   all(vapply(battue, `[[`, NA, "alignes")), vapply(battue, `[[`, 0L, "regles") > 0L,
                   vapply(battue, `[[`, 0L, "ecartees") > 0L),
              list(sort(colonnes_lues, method = "radix"), sort(colonnes_lues, method = "radix"), TRUE, rep(TRUE, length(corpus)),
                   rep(TRUE, length(corpus))))
verifier_egal("critère 6 (a) : sur chaque règle qui lit la valeur refusée, verdict de la règle B à trois valeurs = verdict de substitution (écartée ssi le verdict varie, sinon verdict commun)",
              lapply(battue, `[[`, "ecarts"), rep(list(character(0)), length(corpus)))
chev <- Filter(function(j) j$cle == "chevauchement|garanties_souscrites|NA", battue[[4L]]$base)[[1L]]$r
verifier_egal("B3 : chevauchement de garanties_souscrites : GS1, GS2, GS3 écartées (GS2 peut appartenir au groupe de GS1 ou de GS3), GS4 non détectée",
              chev, c(NA, NA, NA, FALSE))
r <- tryCatch(cb(site4_na), error = function(e) conditionMessage(e))
verifier_egal("site 4, clés NA (contrats.id_contrat de CT2 et garanties_souscrites.id_contrat de GS4, code de GS4 refusé) : pas d'erreur interne ; la clé manquante de GS4 ne s'apparie pas à celle de CT2 (#56, v1.6) : CT2 sans garantie décès jointe, date_terme interdite et présente, hors_domaine détecté (avant #56 : écartée, cause hors_domaine)",
              if (is.character(r)) r else list(refus(r, hd, "contrats", "date_terme")$identifiants,
                                               nrow(ligne(r$controles_non_executes, hd, "contrats", "date_terme"))),
              list("\\N", 0L))
r <- cb(six_codes)
verifier_egal("chevauchement, lecture exacte (pour toute affectation, il existe une ligne qui recouvre) : GS3 de code refusé, recouverte quel que soit son code par une version ouverte de CT1 et du même collège : détectée (refus de portée table) ; les autres versions de CT1 écartées",
              list(refus(r, "chevauchement", "garanties_souscrites")$identifiants,
                   ligne(r$controles_non_executes, "chevauchement", "garanties_souscrites", NA)$cause),
              list("GS3", hd))
# .chevauchements3() : ligne inconnue face à deux lignes connues qui couvrent tout le domaine
# (vraie) ; clé NA : ligne hors du contrôle (#121 ; avant : groupée comme par .chevauchements())
g3 <- function(v, u, dom) list(list(valeurs = v, inconnu = u, domaine = dom),
                               list(valeurs = rep("ensemble", length(v)), inconnu = rep(FALSE, length(v)), domaine = NULL))
verifier_egal(".chevauchements3() : A et B connues [2000, 2010], ligne de code inconnu (domaine A, B) [2005, 2006] : NA NA TRUE ; deux lignes de clé NA (connue deces, inconnue de domaine deces, incapacite) : hors du contrôle, FALSE FALSE (#121 ; avant : NA NA)",
              list(as.vector(ns$.chevauchements3(rep("CT1", 3), g3(c("A", "B", "zzz"), c(FALSE, FALSE, TRUE), c("A", "B")),
                                                  c(2000, 2000, 2005), c(2000, 2000, 2005), c(2010, 2010, 2006), c(2010, 2010, 2006),
                                                  rep(FALSE, 3), c(FALSE, FALSE, TRUE))),
                   as.vector(ns$.chevauchements3(c(NA, NA), g3(c("deces", "zzz"), c(FALSE, TRUE), c("deces", "incapacite")),
                                                  c(2000, 2005), c(2000, 2005), c(2010, 2006), c(2010, 2006), rep(FALSE, 2),
                                                  c(FALSE, TRUE)))),
              list(c(NA, NA, TRUE), c(FALSE, FALSE)))
verifier_egal(".chevauchements3() (#121) : domaine à modalité en double (A, B, A) : A et B connues [2000, 2010], ligne de code inconnu [2005, 2006] recouverte pour toute valeur : NA NA TRUE, comme sous le domaine (A, B)",
              as.vector(ns$.chevauchements3(rep(1L, 3), g3(c("A", "B", "zzz"), c(FALSE, FALSE, TRUE), c("A", "B", "A")),
                                             c(2000, 2000, 2005), c(2000, 2000, 2005), c(2010, 2010, 2006), c(2010, 2010, 2006),
                                             rep(FALSE, 3), c(FALSE, FALSE, TRUE))),
              c(NA, NA, TRUE))

section("donnees : vue_a_date(), parties de ligne illisibles (#51, #54), etats_a_date() (spécification de B2, § 4.2 et § 4.3, #66)")

# (3.2) vue_a_date()$bilan identique à controler_base() : controler_base() en est la lecture
# (par construction) ; vérifié sur la base de référence aux deux arrêtés, sur les bases de #33
# et de D12 à A0 et sur les deux jeux versionnés aux deux arrêtés
vue_bilan <- function(b, arrete, declarations = NULL, conventions = NULL) {
  identical(ns$vue_a_date(b, arrete, declarations, conventions)$bilan,
            provie::controler_base(b, arrete, declarations, conventions))
}
jeux_b2 <- lapply(c("v1-modeste-04", "v1-modeste-07"), function(n) lire_jeu(file.path(racine, "inst", "extdata", "jeux", n)))
verifier("(3.2) vue_a_date()$bilan identique à controler_base() (base de référence à A et A0, bases de #33 et de D12 à A0, deux jeux aux deux arrêtés)",
         vue_bilan(base_ref, A) && vue_bilan(base_ref, A0) && all(vapply(v33, vue_bilan, NA, arrete = A0)) &&
           all(vapply(d12, vue_bilan, NA, arrete = A0)) &&
           all(vapply(jeux_b2, function(j) vue_bilan(j$base, as.Date("2025-12-31"), j$declarations$declarations,
                                                     j$declarations$conventions) &&
                        vue_bilan(j$base, as.Date("2024-12-31"), j$declarations$declarations, j$declarations$conventions), NA)))
verifier("vue_a_date() : classe vue_provie, éléments bilan, retenu, parties, exclu, hypotheses, ctx ; exclu par famille de calcul",
         { v <- ns$vue_a_date(base_ref, A0, NULL, NULL)
           inherits(v, "vue_provie") && identical(names(v), c("bilan", "retenu", "parties", "exclu", "hypotheses", "ctx")) &&
             identical(names(v$exclu), ns$FAMILLES_CALCUL) && identical(v$parties$sinistres, c(TRUE, FALSE)) })
verifier_egal("vue_a_date() sans arrêté : plan_incomplet", motif_de(ns$vue_a_date(base_ref, declarations = NULL, conventions = NULL)),
              "plan_incomplet")

# (3.3) #51 : base m1 (SI1 : date d'instruction « 2025/02/01 », illisible par sa forme ; SI2 :
# absente) ; à A0 la partie de SI1 est inconnue (NA), celle de SI2 masquée (FALSE) ; à
# l'extraction, inconnue et connue (TRUE) ; témoin : base de référence TRUE FALSE
m1 <- avec(function(b) { b$sinistres$date_instruction <- c("2025/02/01", NA); b })
verifier_egal("(3.3) #51 : partie illisible par sa forme verrouillée à NA ; base m1 : NA FALSE à A0, NA TRUE à l'extraction ; témoin (base de référence) : TRUE FALSE à A0",
              list(ns$vue_a_date(m1, A0, NULL, NULL)$parties$sinistres, ns$vue_a_date(m1, A, NULL, NULL)$parties$sinistres,
                   ns$vue_a_date(base_ref, A0, NULL, NULL)$parties$sinistres),
              list(c(NA, FALSE), c(NA, TRUE), c(TRUE, FALSE)))
verifier_egal("(3.3) #51 : refus de portée colonne de la partie illisible inchangé (bilan m1 à A0)",
              paste(refus(cb(m1, A0), "type_incompatible", "sinistres")$colonne, refus(cb(m1, A0), "type_incompatible", "sinistres")$portee),
              "date_instruction colonne")
# (3.4) #54 : .valeurs_vue() lit le masque de .visibilite_a() sans convertir une date illisible
# (options(warn = 2) de la batterie : un avertissement ferait échouer la vérification)
verifier_egal("(3.4) #54 : .valeurs_vue(sinistres, date_instruction) sur la base m1 à A0 : aucun avertissement, NA NA (hors de la vue)",
              { v <- ns$vue_a_date(m1, A0, NULL, NULL); ns$.valeurs_vue(v$ctx, "sinistres", "date_instruction") },
              c(NA_character_, NA_character_))
verifier_egal("valeurs_vue() : lecture de la vue (partie masquée, ligne non retenue) ; NA = hors de la vue",
              { v <- ns$vue_a_date(base_ref, A0, NULL, NULL)
                list(ns$valeurs_vue(v, "sinistres", "date_instruction"), ns$valeurs_vue(v, "cotisations", "montant")) },
              list(D(c("2025-02-01", NA)), c(NA_real_, NA_real_)))

# (3.5) etats_a_date() : automate du dossier deces (événements de la vue de niveau dossier,
# d'effet au plus l'arrêté, ordre du § 4)
ev_dos <- function(b, types, effets, montants = NA, motifs = NA) {
  n <- length(types)
  b$evenements <- rbind(b$evenements[b$evenements$id_dossier %in% c(NA, "DO2", "DO3"), ],
                        tab("evenements", id_evenement = paste0("EX", seq_len(n)), id_sinistre = "SI1", id_dossier = "DO1",
                            type_evenement = types, date_effet = D(effets), date_saisie = D(effets) + 1,
                            montant = rep_len(montants, n), motif = rep_len(motifs, n)))
  b
}
etat_do1 <- function(b, arrete = A) {
  e <- ns$etats_a_date(ns$vue_a_date(b, arrete, NULL, NULL), "deces", "engagement")
  e <- e[e$id_dossier == "DO1", ]
  paste(e$etat_dossier, format(e$date_etat_dossier), e$montant_en_vigueur, e$motif_cloture, e$instruit)
}
b_fix <- ev_dos(base_ref, "fixation_capital", "2025-02-01", 60000)
b_clo <- ev_dos(base_ref, c("fixation_capital", "cloture_dossier"), c("2025-02-01", "2025-04-01"), c(60000, NA), c(NA, "regle"))
b_reo <- ev_dos(base_ref, c("fixation_capital", "cloture_dossier", "reouverture_dossier"),
                c("2025-02-01", "2025-04-01", "2025-05-01"), c(60000, NA, NA), c(NA, "regle", NA))
b_reo_ouvert <- ev_dos(base_ref, c("cloture_dossier", "reouverture_dossier"), c("2025-04-01", "2025-05-01"),
                       motifs = c("sans_suite", NA))
b_cdc <- ev_dos(base_ref, c("fixation_capital", "cloture_dossier"), c("2025-02-01", "2025-04-01"), c(60000, NA),
                c(NA, "depot_cdc"))
verifier_egal("(3.5) etats_a_date() : fixation (ouvert -> capital_du), clôture (-> clos, motif), réouverture vers capital_du, réouverture vers ouvert, clôture depot_cdc ; sans événement : ouvert à la date d'ouverture",
              list(etat_do1(b_fix), etat_do1(b_clo), etat_do1(b_reo), etat_do1(b_reo_ouvert), etat_do1(b_cdc),
                   etat_do1(ev_dos(base_ref, character(0), character(0)))),
              list("capital_du 2025-02-01 60000 NA TRUE", "clos 2025-04-01 60000 regle TRUE",
                   "capital_du 2025-05-01 60000 NA TRUE", "ouvert 2025-05-01 NA NA TRUE", "clos 2025-04-01 60000 depot_cdc TRUE",
                   "ouvert 2025-01-22 NA NA TRUE"))
verifier_egal("(3.5) etats_a_date() : fixation sur un dossier clos (montant mis à jour, état inchangé) ; événement d'effet postérieur à l'arrêté sans effet",
              list(etat_do1(ev_dos(base_ref, c("cloture_dossier", "fixation_capital"), c("2025-02-01", "2025-03-01"), c(NA, 70000),
                                   c("regle", NA))),
                   etat_do1(ev_dos(base_ref, c("fixation_capital", "cloture_dossier"), c("2025-02-01", "2026-04-01"), c(60000, NA),
                                   c(NA, "regle")), A0)),
              list("clos 2025-02-01 70000 regle TRUE", "capital_du 2025-02-01 60000 NA TRUE"))
verifier_egal("(3.5) etats_a_date() : instruit à trois valeurs (TRUE instruit ; FALSE sans instruction, ou instruction postérieure à A0 ; NA illisible, base m1)",
              list(etat_do1(b_fix, A0), etat_do1(avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b })),
                   etat_do1(avec(function(b) { b$sinistres$date_instruction[1L] <- D("2025-09-01"); b }), A0),
                   ns$etats_a_date(ns$vue_a_date(m1, A0, NULL, NULL), "deces", "engagement")$instruit),
              list("capital_du 2025-02-01 60000 NA TRUE", "capital_du 2025-02-01 60000 NA FALSE",
                   "capital_du 2025-02-01 60000 NA FALSE", NA))
verifier_egal("etats_a_date() : colonnes du § 4.2, une ligne par dossier deces retenu ; état iad pour un sinistre iad",
              { e <- ns$etats_a_date(ns$vue_a_date(avec(function(b) { b$sinistres$nature_sinistre[1L] <- "iad"; b }), A, NULL, NULL), "deces", "engagement")
                list(names(e), e$id_dossier, e$etat, e$categorie_invalidite, class(e$date_entree_etat)) },
              list(c("id_sinistre", "id_dossier", "etat", "date_entree_etat", "categorie_invalidite", "montant_en_vigueur",
                     "etat_dossier", "date_etat_dossier", "motif_cloture", "instruit"), "DO1", "iad", NA_character_, "Date"))
verifier_egal("etats_a_date() : une autre garantie que deces est une erreur de programmation",
              tryCatch({ ns$etats_a_date(ns$vue_a_date(base_ref, A, NULL, NULL), "rente_education", "engagement"); "aucune" },
                       error = function(e) grepl("erreur interne", conditionMessage(e))), TRUE)
verifier_egal("(3.5) jeux versionnés : quatre dossiers deces, tous clos (motif regle) au 2024-12-31 et au 2025-12-31 (mesure m4)",
              lapply(jeux_b2, function(j) lapply(c("2024-12-31", "2025-12-31"), function(a) {
                e <- ns$etats_a_date(ns$vue_a_date(j$base, as.Date(a), j$declarations$declarations, j$declarations$conventions), "deces", "engagement")
                c(nrow(e), unique(e$etat_dossier), unique(e$motif_cloture))
              })),
              rep(list(rep(list(c("4", "clos", "regle")), 2L)), 2L))
# erratum v1.0.5 (§ 4.2) : réouverture vers capital_du si un montant est en vigueur (Q-a) ;
# ordre des types du § 4 au même jour ; famille exigée et exclusions de la famille (Q-b)
b_qa <- ev_dos(base_ref, c("cloture_dossier", "fixation_capital", "reouverture_dossier"), c("2025-02-01", "2025-03-01", "2025-05-01"),
               c(NA, 70000, NA), c("sans_suite", NA, NA))
b_ordre <- ev_dos(base_ref, c("fixation_capital", "cloture_dossier", "reouverture_dossier"), c("2025-01-10", "2025-02-01", "2025-02-01"),
                  c(60000, NA, NA), c(NA, "regle", NA))
b_ordre$evenements$date_saisie[b_ordre$evenements$id_evenement == "EX3"] <- D("2025-02-02")   # réouverture saisie avant
b_ordre$evenements$date_saisie[b_ordre$evenements$id_evenement == "EX2"] <- D("2025-02-03")   # la clôture
verifier_egal("Q-a : ouvert -> clos -> fixation -> réouverture : capital_du au montant fixé, à la date de la réouverture ; même jour, clôture puis réouverture dans l'ordre des types du § 4 (16 avant 17), quel que soit l'ordre de saisie : capital_du",
              list(etat_do1(b_qa), etat_do1(b_ordre)),
              list("capital_du 2025-05-01 70000 NA TRUE", "capital_du 2025-02-01 60000 NA TRUE"))
verifier("Q-b : etats_a_date() sans famille, famille hors de FAMILLES_CALCUL, de longueur 2 ou NA : erreur de programmation",
         all(vapply(list(quote(ns$etats_a_date(v0, "deces")), quote(ns$etats_a_date(v0, "deces", "autre")),
                         quote(ns$etats_a_date(v0, "deces", c("engagement", "triangle"))),
                         quote(ns$etats_a_date(v0, "deces", NA_character_))),
                    function(appel) tryCatch({ eval(appel, list(v0 = ns$vue_a_date(base_ref, A, NULL, NULL), ns = ns)); FALSE },
                                             error = function(e) grepl("erreur interne", conditionMessage(e))), NA)))
etat_exclu <- function(b, famille, id) {
  v <- ns$vue_a_date(b, A, NULL, NULL)
  v$exclu[[famille]]$evenements[b$evenements$id_evenement %in% id] <- TRUE
  e <- ns$etats_a_date(v, "deces", "engagement")
  e <- e[e$id_dossier == "DO1", ]
  paste(e$etat_dossier, format(e$date_etat_dossier), e$montant_en_vigueur, e$motif_cloture)
}
verifier_egal("Q-b : exclusion pour engagement d'un seul fixation_capital (montant_en_vigueur NA), puis d'un seul cloture_dossier (etat_dossier capital_du) ; les mêmes exclusions pour triangle : sans effet",
              list(etat_exclu(b_clo, "engagement", "EX1"), etat_exclu(b_clo, "engagement", "EX2"),
                   etat_exclu(b_clo, "triangle", "EX1"), etat_exclu(b_clo, "triangle", "EX2")),
              list("clos 2025-04-01 NA regle", "capital_du 2025-02-01 60000 NA", "clos 2025-04-01 60000 regle",
                   "clos 2025-04-01 60000 regle"))
# exclusions par famille, avec la cascade du dictionnaire (§ 1.10) : SI1 exclu (D02a déclaré
# exclure pour engagement) exclut ses dossiers, événements, prestations, bénéficiaires et rentes
v_ex <- ns$vue_a_date(avec(function(b) { b$sinistres$date_declaration[1L] <- D("2025-01-05"); b }), A,
                      list(exclusions = lapply(ns$FAMILLES_CALCUL, function(f) list(motif = "D02a", famille = f,
                                                                                   action = if (f == "engagement") "exclure" else "conserver"))),
                      NULL)
verifier_egal("vue_a_date()$exclu : exclusion déclarée (D02a, exclure pour engagement) de SI1 et sa cascade (dossiers DO1 et DO2, bénéficiaire, rente, événements et prestations de ces dossiers) ; aucune pour risque_en_cours (conserver)",
              list(which(v_ex$exclu$engagement$sinistres), which(v_ex$exclu$engagement$dossiers), which(v_ex$exclu$engagement$rentes),
                   which(v_ex$exclu$engagement$evenements), which(v_ex$exclu$engagement$prestations),
                   which(v_ex$exclu$engagement$beneficiaires), any(unlist(v_ex$exclu$risque_en_cours))),
              list(1L, 1:2, 1L, 4:6, 2:3, 1L, FALSE))

# (3.8) postes_a_arreter(), règle (iii) : dossiers.date_ouverture de DO1 refusée à A0 (critère
# 1 de #33 ; D02c depuis le dictionnaire 1.6, la date manquante relevant de D03g) : P1, P2
# et, lecteur de dossiers depuis #423 (issue du sinistre iad), P3 arrêtés (D02c), postes_arretes sur
# la ligne dossiers date_ouverture D02c. Avant #423 : P3 non arrêté
postes_b2 <- list(deces = list(capitaux_non_reclames = list(), provision_mathematique_temporaire_deces = list(),
                               sinistres_declares_non_regles = list()))
pa33 <- ns$postes_a_arreter(catalogue_garanties(), r33$date_ouverture, postes_b2, ns$parties_ligne())
verifier_egal("(3.8) postes_a_arreter(), règle (iii) (#33, critère 1) : P1, P2 et P3 (#423) arrêtés (D02c ; manquant_obligatoire avant le dictionnaire 1.6) ; postes_arretes porté par la ligne dossiers date_ouverture D02c",
              list(pa33$postes$motif_arret, pa33$refus_tables$postes_arretes[pa33$refus_tables$table == "dossiers"]),
              list(rep("D02c", 3L),
                   "deces/capitaux_non_reclames;deces/provision_mathematique_temporaire_deces;deces/sinistres_declares_non_regles"))

# (3.8) postes_a_arreter(), règle (iii) étendue à D03i (spécification `donnees`, § 6, règle 3,
# annotée v1.9 ; § 9.6 ; S-3 (a), M686) : contrats.date_effet de CT1 manquante à A0, ligne non
# déterminée de motif D03i ; les postes qui lisent contrats ou une table descendante sont arrêtés
# (motif D03i), hors des postes des familles qui déclarent l'exclusion de D03i (P1 et P2 :
# engagement ; P3 : risque_en_cours)
pa_d03i <- function(actions) {
  r <- cb(b_c2, A0, declarations = list(exclusions = excl_d03i(actions)))
  ns$postes_a_arreter(catalogue_garanties(), r, postes_b2, ns$parties_ligne())$postes$motif_arret
}
verifier_egal("(3.8) postes_a_arreter(), règle (iii), D03i : sous conserver pour toute famille, P1, P2 et P3 arrêtés (D03i) ; sous exclure, aucun ; engagement exclu, les autres conservées : P3 seul ; engagement conservée, les autres exclues : P1 et P2",
              list(pa_d03i(rep("conserver", 4L)), pa_d03i(rep("exclure", 4L)), pa_d03i(c("exclure", "conserver", "conserver", "conserver")),
                   pa_d03i(c("conserver", "exclure", "exclure", "exclure"))),
              list(rep("D03i", 3L), rep(NA_character_, 3L), c(NA, "D03i", NA), c("D03i", NA, "D03i")))
# M704 (Q3) : à tout arrêté, un constat D03i sur (T, c) arrête les postes des familles qui le
# conservent et lisent (T, c) (lectures.csv) ; à l'extraction, aucune ligne non déterminée :
# contrats.date_effet (lue par P3), prestations.date_reglement (P1, P2),
# garanties_souscrites.date_effet (P1, P2, P3), cotisations.date_mouvement (P3)
# M703 : sans déclaration de D03i, la ligne reste dans chaque famille : à A0, règle 3 (P1, P2,
# P3 sur contrats.date_effet de CT1) ; à l'extraction, règle (iv) (P3, seul lecteur de la colonne)
pa_sans <- function(arrete) ns$postes_a_arreter(catalogue_garanties(), cb(b_c2, arrete), postes_b2, ns$parties_ligne())$postes$motif_arret
verifier_egal("(3.8) postes_a_arreter(), M703, D03i sans déclaration : à A0, P1, P2 et P3 arrêtés (D03i) ; à l'extraction, P3 seul",
              list(pa_sans(A0), pa_sans(A)), list(rep("D03i", 3L), c(NA, "D03i", NA)))
pa_m704 <- function(table, colonne, i, actions) {
  b <- base_ref; b[[table]][[colonne]][i] <- NA
  r <- cb(b, A, declarations = list(exclusions = excl_d03i(actions)))
  ns$postes_a_arreter(catalogue_garanties(), r, postes_b2, ns$parties_ligne())$postes$motif_arret
}
verifier_egal("(3.8) postes_a_arreter(), M704, à l'extraction, sous conserver : contrats.date_effet -> P3 ; prestations.date_reglement -> P1 et P2 ; garanties_souscrites.date_effet -> P1, P2, P3 ; cotisations.date_mouvement -> P3 ; sous exclure : aucun ; mixte (engagement exclu) sur garanties_souscrites.date_effet : P3 seul",
              list(pa_m704("contrats", "date_effet", 1L, rep("conserver", 4L)), pa_m704("prestations", "date_reglement", 2L, rep("conserver", 4L)),
                   pa_m704("garanties_souscrites", "date_effet", 1L, rep("conserver", 4L)), pa_m704("cotisations", "date_mouvement", 1L, rep("conserver", 4L)),
                   pa_m704("garanties_souscrites", "date_effet", 1L, rep("exclure", 4L)),
                   pa_m704("garanties_souscrites", "date_effet", 1L, c("exclure", "conserver", "conserver", "conserver"))),
              list(c(NA, "D03i", NA), c("D03i", NA, "D03i"), rep("D03i", 3L), c(NA, "D03i", NA), rep(NA_character_, 3L),
                   c(NA, "D03i", NA)))

# .garantie_en_vigueur3() : appariement des versions non déterminées par clé (P7 de la revue
# finale de Bdr-b1, #34). Oracle : ancienne forme, une boucle sur les éléments avec un which()
# sur toutes les versions non déterminées (coût éléments x versions non déterminées) ; la sortie
# doit lui être identique, sur un banc aléatoire (graine fixée : clés multiples, versions non
# déterminées multiples par clé, dates manquantes, éléments hors `lignes`, éléments déjà vrais).
# Depuis #153 (M613), la clé de .garantie_en_vigueur3() est une liste (contrat, collège) sans
# paste() ; l'oracle garde la clé composite de l'ancienne forme, égale sur le banc, où aucun
# collège ni aucun contrat de version n'est manquant (le traitement des composantes manquantes
# a ses tests propres, #153).
cle_ancienne <- function(cle, college) if (college) paste(cle$contrat, cle$college, sep = "\r") else as.character(cle$contrat)
gev3_ancien <- function(ctx, code, cle, survenance, lignes = rep(TRUE, length(survenance)), college = TRUE) {
  cle <- cle_ancienne(cle, college)
  v <- function(c1) ns$.valeurs(ctx, "garanties_souscrites", c1)
  cle_de <- function(k) if (college) paste(v("id_contrat")[k], v("college")[k], sep = "\r") else as.character(v("id_contrat")[k])
  versions <- which(ns$.valeurs_vue(ctx, "garanties_souscrites", "code_garantie") %in% code)
  cle_v <- cle_de(versions)
  effet <- as.numeric(v("date_effet"))[versions]
  fin <- as.numeric(v("date_fin"))[versions]
  par_cle <- split(seq_along(cle_v), factor(cle_v, levels = unique(cle_v)))
  trouvees <- lapply(seq_along(cle), function(i) {
    j <- if (is.na(cle[i])) NULL else par_cle[[cle[i]]]
    if (is.na(survenance[i]) || length(j) == 0L) return(integer(0))
    versions[j[!is.na(effet[j]) & effet[j] <= survenance[i] & (is.na(fin[j]) | fin[j] >= survenance[i])]]
  })
  valeurs <- lengths(trouvees) > 0L
  nd <- ns$.nd_vue(ctx, "garanties_souscrites")
  index <- vector("list", length(cle))
  trouvees_nd <- vector("list", length(cle))
  if (any(nd)) {
    versions_nd <- which(nd & v("code_garantie") %in% code)
    cle_nd <- cle_de(versions_nd)
    effet_nd <- as.numeric(v("date_effet"))[versions_nd]
    fin_nd <- as.numeric(v("date_fin"))[versions_nd]
    for (i in which(lignes & !is.na(survenance))) {
      j <- which(cle_nd == cle[i] & !is.na(effet_nd) & effet_nd <= survenance[i] & (is.na(fin_nd) | fin_nd >= survenance[i]))
      if (length(j) > 0L) {
        trouvees_nd[[i]] <- versions_nd[j]
        if (!valeurs[i]) index[[i]] <- versions_nd[j]
      }
    }
  }
  list(tc = "garanties_souscrites", valeurs = valeurs, inconnu = lengths(index) > 0L, index = index, domaine = c(TRUE, FALSE),
       versions = trouvees, versions_nd = trouvees_nd)
}
# contexte minimal : vue à un arrêté antérieur à l'extraction (visibilité déposée, `statut` NA :
# version non déterminée), `n_v` versions de garanties_souscrites, `n_c` contrats, 3 collèges
gev3_ctx <- function(n_v, n_c, n_e) {
  gs <- data.frame(id_contrat = sprintf("K%03d", sample.int(n_c, n_v, TRUE)),
                   college = sample(c("C1", "C2", "C3"), n_v, TRUE),
                   code_garantie = sample(c("deces", "invalidite"), n_v, TRUE, c(0.7, 0.3)),
                   date_effet = as.Date("2020-01-01") + sample(c(0:2000, NA), n_v, TRUE),
                   date_fin = as.Date("2020-01-01") + sample(c(0:3000, NA, NA), n_v, TRUE), stringsAsFactors = FALSE)
  ctx <- new.env()
  ctx$base <- list(garanties_souscrites = gs)
  ctx$retenu <- list(garanties_souscrites = sample(c(TRUE, FALSE), n_v, TRUE, c(0.6, 0.4)))
  ctx$date_extraction <- D("2026-12-31"); ctx$arrete <- D("2025-12-31")
  ctx$visibilite_vue <- list(statut = list(garanties_souscrites = ifelse(ctx$retenu$garanties_souscrites, TRUE,
                                                                          sample(c(NA, FALSE), n_v, TRUE, c(0.7, 0.3)))))
  ctx
}
set.seed(34)
ecarts_gev3 <- vapply(seq_len(200L), function(k) {
  n_c <- sample(c(1L, 3L, 12L), 1L)
  ctx <- gev3_ctx(sample(1:60, 1L), n_c, 0L)
  n_e <- sample(1:40, 1L)
  college <- sample(c(TRUE, FALSE), 1L)
  gs <- ctx$base$garanties_souscrites
  cle <- list(contrat = sprintf("K%03d", sample.int(n_c + 1L, n_e, TRUE)), college = sample(c("C1", "C2", "C3", NA), n_e, TRUE))
  cle$contrat[sample.int(n_e, 1L)] <- NA
  surv <- as.numeric(as.Date("2020-01-01") + sample(c(-200:3200, NA), n_e, TRUE))
  lignes <- sample(c(TRUE, FALSE), n_e, TRUE, c(0.8, 0.2))
  code <- sample(list("deces", "invalidite", c("deces", "invalidite")), 1L)[[1L]]
  !identical(ns$.garantie_en_vigueur3(ctx, code, cle, surv, lignes, college), gev3_ancien(ctx, code, cle, surv, lignes, college))
}, TRUE)
verifier("garantie_en_vigueur3 : sortie identique à l'ancienne forme (boucle par élément) sur 200 tirages (clés multiples, versions non déterminées multiples par clé, dates manquantes, éléments hors lignes)",
         !any(ecarts_gev3))
verifier("garantie_en_vigueur3 : le banc contient des versions non déterminées appariées (au moins un élément inconnu et un élément vrai portant des versions_nd)",
         {
           set.seed(35)
           ctx <- gev3_ctx(60L, 3L, 0L)
           cle <- list(contrat = sprintf("K%03d", sample.int(3L, 40L, TRUE)), college = sample(c("C1", "C2", "C3"), 40L, TRUE))
           r <- ns$.garantie_en_vigueur3(ctx, "deces", cle, as.numeric(as.Date("2020-01-01")) + sample(0:3000, 40L, TRUE))
           any(r$inconnu) && any(r$valeurs & lengths(r$versions_nd) > 0L)
         })
# travail de .garantie_en_vigueur3 : travail_de() de tests/harnais.R ; ops = which et opérations
# vectorielles que l'ancienne forme applique à toutes les versions non déterminées pour chaque
# élément (`[` exclu : l'extraction d'un élément `x[i]` est faite en temps constant) ; `.paires`
# (sous) est la fonction d'appariement de la nouvelle forme
OPS_GEV3 <- c("which", "==", "<=", ">=", "&", "|", "!", "is.na", "match", "unique", "order", "rep", "c")
travail_gev3 <- function(f, n, sous = character(0)) {
  set.seed(36)
  ctx <- gev3_ctx(n, n, 0L)
  ctx$retenu$garanties_souscrites[] <- FALSE; ctx$visibilite_vue$statut$garanties_souscrites[] <- NA
  ctx$base$garanties_souscrites$code_garantie <- "deces"
  cle <- list(contrat = sprintf("K%03d", sample.int(n, n, TRUE)), college = sample(c("C1", "C2", "C3"), n, TRUE))
  travail_de(f, ctx, "deces", cle, as.numeric(as.Date("2020-01-01")) + sample(0:3000, n, TRUE), ops = OPS_GEV3, sous = sous)
}
travail_gev3_nouveau <- vapply(c(500L, 2000L), function(n) travail_gev3(ns$.garantie_en_vigueur3, n, sous = ".paires"), 0)
travail_gev3_ancien <- vapply(c(500L, 2000L), function(n) travail_gev3(gev3_ancien, n), 0)
verifier("performance : travail de .garantie_en_vigueur3 de 500 à 2 000 éléments et versions non déterminées multiplié par moins de 6 (linéaire : 4 ; boucle par élément : 16 ; P7, #34)",
         travail_gev3_nouveau[2L] / travail_gev3_nouveau[1L] < 6)
verifier("performance : la mesure détecte l'ancienne forme (travail de la boucle par élément multiplié par plus de 10 sur les mêmes tailles)",
         travail_gev3_ancien[2L] / travail_gev3_ancien[1L] > 10)

# #153 (spécification `donnees` v1.8, M613 ; critères C153-1 à C153-5) : clés composites sans
# paste(). Une composante manquante ou vide ne s'apparie à rien, ni à une autre composante
# manquante, ni au « NA » littéral. Cas latents (aucune base ne les amène aux sites, M169) :
# appels internes de .garantie_en_vigueur3() et de .composantes_dossiers().
# Contexte minimal de .garantie_en_vigueur3() : versions de garanties_souscrites données, `retenu`
# (TRUE : retenue ; FALSE : de visibilité non déterminée, à un arrêté antérieur à l'extraction)
gev3_ctx_gs <- function(contrat, college, retenu = rep(TRUE, length(contrat))) {
  n <- length(contrat)
  ctx <- new.env()
  ctx$base <- list(garanties_souscrites = data.frame(id_contrat = contrat, college = college, code_garantie = "deces",
                                                     date_effet = D("2020-01-01"), date_fin = D(NA), stringsAsFactors = FALSE))
  ctx$retenu <- list(garanties_souscrites = retenu)
  ctx$date_extraction <- D("2026-12-31"); ctx$arrete <- D("2025-12-31")
  ctx$visibilite_vue <- list(statut = list(garanties_souscrites = ifelse(retenu, TRUE, NA)))
  ctx
}
surv153 <- as.numeric(D("2024-06-01"))
gev153 <- function(ctx, contrat, college = rep("C1", length(contrat)), ...)
  ns$.garantie_en_vigueur3(ctx, "deces", list(contrat = contrat, college = college), rep(surv153, length(contrat)), ...)
# C153-1 : contrat manquant ou vide des deux côtés (versions retenues, puis non déterminées)
for (retenu in c(TRUE, FALSE)) {
  r <- gev153(gev3_ctx_gs(c(NA, "", "K1"), "C1", rep(retenu, 3L)), c(NA, "", "K1", "K2"))
  verifier_egal(paste0("#153, C153-1 : contrat manquant ou vide des deux côtés (versions ", if (retenu) "retenues" else "non déterminées",
                       ") : aucune version appariée ; K1 apparié ; K2 sans version (avant #153 : NA et \"\" appariés à eux-mêmes par paste())"),
                list(r$valeurs, r$inconnu, lengths(r$versions), lengths(r$versions_nd)),
                if (retenu) list(c(FALSE, FALSE, TRUE, FALSE), c(FALSE, FALSE, FALSE, FALSE), c(0L, 0L, 1L, 0L), c(0L, 0L, 0L, 0L))
                else list(c(FALSE, FALSE, FALSE, FALSE), c(FALSE, FALSE, TRUE, FALSE), c(0L, 0L, 0L, 0L), c(0L, 0L, 1L, 0L)))
}
# C153-4 : témoin, collège « NA » littéral des deux côtés apparié, et lui seul ; collège manquant
# d'un élément (affiliation d'un contrat individuel, colonne `college` NA) apparié à rien
for (retenu in c(TRUE, FALSE)) {
  r <- gev153(gev3_ctx_gs(c("K1", "K1"), c("NA", "C2"), rep(retenu, 2L)), rep("K1", 5L), c("NA", NA, "", "C2", "C3"))
  verifier_egal(paste0("#153, C153-4 : collège « NA » littéral apparié au « NA » littéral seul (versions ", if (retenu) "retenues" else "non déterminées",
                       ") ; collège manquant ou vide de l'élément : aucun appariement ; autre collège : le sien (avant #153 : NA apparié au « NA » littéral)"),
                if (retenu) r$valeurs else r$inconnu, c(TRUE, FALSE, FALSE, TRUE, FALSE))
}
# C153-2 : collège refusé de garanties_souscrites lu : erreur interne, aucun verdict (Q-B3 (ii)) ;
# contexte réel, après les règles B et P (le refus est lu par .cause_lecture(), comme par .regle_vue())
gev153_refus <- function(college_refuse) {
  b <- base_ref
  b$garanties_souscrites$college[1L] <- college_refuse
  ctx <- ns$.contexte(b, d, list(date_extraction = A), A)
  ctx$declarations <- ns$lire_declarations(NULL, d)
  ctx$conventions <- ns$.lire_conventions(NULL)
  ns$.regle_forme(ctx); ns$.regle_domaine(ctx); ns$.regle_cles(ctx); ns$.refus_induits(ctx); ns$.refus_regle_b(ctx)
  ns$.regle_p(ctx); ns$.construire_vue(ctx)
  ctx
}
message153 <- function(expr) tryCatch({ expr; "aucune erreur" }, error = function(e) conditionMessage(e))
for (refuse in list(NA_character_, "")) {
  ctx <- gev153_refus(refuse)
  for (college_el in c("NA", "ensemble", NA)) {
    verifier(paste0("#153, C153-2 : garanties_souscrites.college ", if (is.na(refuse)) "manquant" else "vide", " lu face au collège ",
                    if (is.na(college_el)) "manquant" else paste0("« ", college_el, " »"), " : erreur interne, aucun verdict"),
             grepl("^erreur interne de provie : \\.garantie_en_vigueur3\\(\\) lit garanties_souscrites\\.college", message153(gev153(ctx, "CT1", college_el))))
  }
  verifier(paste0("#153, C153-2 : la même lecture sans le collège (college = FALSE) ne lit pas la colonne refusée : aucune erreur, contrat CT1 en vigueur"),
           identical(ns$.garantie_en_vigueur3(ctx, "deces", list(contrat = "CT1"), surv153, college = FALSE)$valeurs, TRUE))
}
verifier("#153, C153-2 : témoin, collège renseigné partout : aucune erreur, garantie decès de CT1, collège « ensemble », en vigueur",
         identical(gev153(gev153_refus("ensemble"), "CT1", "ensemble")$valeurs, TRUE))
# Clé mal formée : aucun recyclage silencieux de la clé (composante absente ou de longueur différente de survenance)
ctx153_cle <- gev3_ctx_gs("K1", "C1")
for (cas in list(list(nom = "collège absent", cle = list(contrat = c("K1", "K1")), college = TRUE),
                 list(nom = "collège plus court", cle = list(contrat = c("K1", "K1"), college = "C1"), college = TRUE),
                 list(nom = "contrat plus court", cle = list(contrat = "K1", college = c("C1", "C1")), college = TRUE),
                 list(nom = "contrat absent (college = FALSE)", cle = list(), college = FALSE))) {
  verifier(paste0("#153 : clé de .garantie_en_vigueur3() mal formée (", cas$nom, ") : erreur interne, aucun recyclage"),
           grepl("^erreur interne de provie : \\.garantie_en_vigueur3\\(\\) : cl", message153(
             ns$.garantie_en_vigueur3(ctx153_cle, "deces", cas$cle, rep(surv153, 2L), college = cas$college))))
}
verifier("#153 : clé de longueur égale à celle de survenance : aucune erreur",
         identical(ns$.garantie_en_vigueur3(ctx153_cle, "deces", list(contrat = c("K1", "K1"), college = c("C1", "C1")), rep(surv153, 2L))$valeurs, c(TRUE, TRUE)))
# C153-3 : distinctes() de .composantes_dossiers(), paiements cumulés par dossier, un identifiant
# (clé primaire) compté une fois par dossier ; ids de prestations altérés après la construction
# de la vue (un identifiant manquant ou vide refuse la table, aucune base n'amène à ce site)
paie153 <- function(id, montant = c(100, 10, 1)[seq_along(id)]) {
  ctx <- ns$.contexte(base_ref, d, list(date_extraction = A), A)
  ns$.refus_regle_b(ctx); ns$.initialiser_visibilite(ctx); ns$.regle_prealable(ctx); ns$.construire_vue(ctx)
  ctx$base$prestations$id_prestation <- c(id, rep("PRZ", 3L - length(id)))
  ctx$base$prestations$id_dossier <- "DO1"
  ctx$base$prestations$montant <- c(montant, rep(0, 3L - length(montant)))
  ns$.composantes_dossiers(ctx)$valeurs$paiements_cumules[1L]
}
verifier_egal("#153, C153-3 : distinctes() : identifiants NA puis « NA » littéral d'un même dossier, les deux ordres : les deux lignes comptées (100 + 10) ; deux « NA » littéraux identiques : une fois ; deux manquants : deux fois ; deux vides : deux fois ; deux « PR » identiques : une fois (avant #153 : « NA » littéral et \"\" regroupés par paste())",
              list(paie153(c(NA, "NA")), paie153(c("NA", NA)), paie153(c("NA", "NA")), paie153(c(NA, NA)), paie153(c("", "")), paie153(c("PR", "PR")),
                   paie153(c("PR", NA, "NA"))),
              list(110, 110, 100, 110, 110, 100, 111))

verifier_causes("donnees_regles_et_valeurs.R")
