# Tests unitaires du module `donnees` (R/donnees.R), part 3 sur 6 : portée ligne, lignes de visibilité non déterminée, règles V sous refus de valeur (lot V, G1 et G2a).
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_donnees.R.
source(file.path(racine, "tests", "aides_donnees.R"), local = TRUE)
# bases des couples de référence (b2_base_construite_deces_02(), b2_vue(), b2_tab()...)
source(file.path(racine, "tests", "references.R"), local = TRUE)

section("donnees : #72, portée ligne d'un refus de valeur : enjeu par porteur (spécification v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6, § 2 et § 11.5)")

# Une composante de l'enjeu n'est NA (cause = motif du refus) que pour le porteur qui lit une
# valeur refusée de portée ligne (ligne refusée rattachée à lui), et non plus dès qu'elle lit la
# colonne (avant #72 : composante empêchée pour tout porteur, cause la plus petite des refus de
# la colonne). Rangées « garantie composante unité montant cause ».
en72 <- function(r, motif, composante = NULL, table = NULL) {
  e <- r$enjeu[r$enjeu$motif %in% motif & (if (is.null(composante)) TRUE else r$enjeu$composante %in% composante) &
                 (if (is.null(table)) TRUE else r$enjeu$table %in% table), , drop = FALSE]
  paste(e$garantie, e$composante, e$unite, e$montant, e$cause)
}
cne72 <- function(r, code) { x <- ligne(r$controles_non_executes, code); paste(x$table, x$colonne, x$cause) }
# (a) D09 sur PR1 (indemnité journalière de DO3) et montant nul sur PR2 (capital de DO1,
# hors_domaine) : chaque écart lit sa seule ligne refusée, de son propre motif (avant #72 :
# hors_domaine pour les deux, plus petit des refus de la colonne) ; rangée ensemble des deux
r72a <- cb(avec(function(b) { b$prestations$montant[1:2] <- c(-1240, 0); b }))
verifier_egal("#72, enjeu (a) : D09 (PR1) et hors_domaine (PR2) sur prestations.montant : rangées D09 de cause D09, rangées hors_domaine de cause hors_domaine ; rangées ensemble : incapacite D09, deces et ensemble hors_domaine",
              list(en72(r72a, "D09"), en72(r72a, "hors_domaine"), en72(r72a, "ensemble")),
              list(c("incapacite prestations_ecartees euro NA D09", "ensemble prestations_ecartees euro NA D09"),
                   c("deces prestations_ecartees euro NA hors_domaine", "ensemble prestations_ecartees euro NA hors_domaine"),
                   c("deces prestations_ecartees euro NA hors_domaine", "incapacite prestations_ecartees euro NA D09",
                     "ensemble prestations_ecartees euro NA hors_domaine")))
# (b) écart hors_domaine sur sinistres.canal_declaration de SI1 (dossiers DO1, DO2) et D09 sur PR1
# (dossier DO3, d'un autre sinistre) : paiements_cumules de DO1 (60 000) et DO2 (750) calculés
# (avant #72 : NA, cause D09, et ligne (paiements_cumules, prestations, montant) dans
# controles_non_executes) ; D09 sur PR2 (dossier DO1) : paiements_cumules de DO1 NA (D09), DO2
# calculé, capital_fixe de DO1 calculé (60 000)
r72b <- cb(avec(function(b) { b$sinistres$canal_declaration[1L] <- "pigeon"; b$prestations$montant[1L] <- -1240; b }))
r72b2 <- cb(avec(function(b) { b$sinistres$canal_declaration[1L] <- "pigeon"; b$prestations$montant[2L] <- -60000; b }))
verifier_egal("#72, enjeu (b) : écart sur SI1, D09 sur PR1 (DO3) : paiements_cumules de DO1 et DO2 calculés (60 000, 750, ensemble 60 750), aucune ligne paiements_cumules non exécutée ; D09 sur PR2 (DO1) : DO1 NA (D09), DO2 750, capital_fixe deces 60 000",
              list(en72(r72b, "hors_domaine", "paiements_cumules"), cne72(r72b, "paiements_cumules"),
                   en72(r72b2, "hors_domaine", c("paiements_cumules", "capital_fixe")), cne72(r72b2, "paiements_cumules")),
              list(c("deces paiements_cumules euro 60000 NA", "rente_education paiements_cumules euro 750 NA",
                     "ensemble paiements_cumules euro 60750 NA"), character(0),
                   c("deces paiements_cumules euro NA D09", "deces capital_fixe euro 60000 NA", "rente_education paiements_cumules euro 750 NA",
                     "ensemble paiements_cumules euro NA D09", "ensemble capital_fixe euro 60000 NA"),
                   "prestations montant D09"))
# (c) code_garantie de GS3 (garantie de DO2) hors domaine : la garantie de DO2 est inconnue,
# non_rattache, ses composantes 2 à 4 sont sans valeur (cause hors_domaine) ; DO1 garde sa
# garantie deces (avant #72 : tous les dossiers non_rattache, composantes 2 à 4 empêchées)
r72c <- cb(avec(function(b) { b$sinistres$canal_declaration[1L] <- "pigeon"; b$garanties_souscrites$code_garantie[3L] <- "autre"; b }))
verifier_egal("#72, enjeu (c) : code_garantie de GS3 refusé : écart sur SI1 : DO1 deces (paiements_cumules et capital_fixe 60 000), DO2 non_rattache (paiements_cumules 750) ; composantes 2 à 4 de l'ensemble NA (hors_domaine)",
              en72(r72c, "hors_domaine", table = "sinistres"),
              c("deces paiements_cumules euro 60000 NA", "deces capital_fixe euro 60000 NA", "non_rattache paiements_cumules euro 750 NA",
                "ensemble paiements_cumules euro 60750 NA", "ensemble capital_fixe euro NA hors_domaine",
                "ensemble rente_annuelle_en_vigueur euro_par_an NA hors_domaine", "ensemble ij_en_vigueur euro_par_jour NA hors_domaine"))
# (d) evenements : écart hors_domaine sur justificatif de EV2 (service de DO3, 40 par jour) et
# D09 sur le montant de EV5 (service de RE1, -3 000 par an) : montant_evenement de EV2 calculé
# (avant #72 : NA, D09) ; celui de EV5 NA (D09) ; type_evenement de EV2 hors domaine : unité
# inconnue, montant_evenement NA dans les trois unités ; nature_mouvement de CO1 hors domaine :
# composante inconnue, cotisations émises et encaissées NA
r72d <- cb(avec(function(b) { b$evenements$justificatif[2L] <- "zzz"; b$evenements$montant[5L] <- -3000; b }))
r72e <- cb(avec(function(b) { b$evenements$type_evenement[2L] <- "zzz"; b }))
r72f <- cb(avec(function(b) { b$cotisations$nature_mouvement[1L] <- "zzz"; b }))
verifier_egal("#72, enjeu (d) : montant_evenement de EV2 (justificatif refusé) calculé, de EV5 (D09) NA, rente de DO2 (lue par EV5, service de RE1) NA ; type de EV2 refusé : NA dans les trois unités ; nature de CO1 refusée : cotisations émises et encaissées NA",
              list(en72(r72d, "hors_domaine", "montant_evenement"), en72(r72d, "D09", c("montant_evenement", "rente_annuelle_en_vigueur")),
                   en72(r72e, "hors_domaine", "montant_evenement"), en72(r72f, "hors_domaine")),
              list(c("incapacite montant_evenement euro_par_jour 40 NA", "ensemble montant_evenement euro 0 NA",
                     "ensemble montant_evenement euro_par_an 0 NA", "ensemble montant_evenement euro_par_jour 40 NA"),
                   c("rente_education rente_annuelle_en_vigueur euro_par_an NA D09", "rente_education montant_evenement euro_par_an NA D09",
                     "ensemble rente_annuelle_en_vigueur euro_par_an NA D09", "ensemble montant_evenement euro 0 NA",
                     "ensemble montant_evenement euro_par_an NA D09", "ensemble montant_evenement euro_par_jour 0 NA"),
                   c(paste("incapacite montant_evenement", c("euro", "euro_par_an", "euro_par_jour"), "NA hors_domaine"),
                     paste("ensemble montant_evenement", c("euro", "euro_par_an", "euro_par_jour"), "NA hors_domaine")),
                   paste(rep(c("deces", "ensemble"), each = 2L), c("cotisations_emises_nettes", "cotisations_encaissees"), "euro NA hors_domaine")))
# (e) rattachement d'une ligne refusée à une composante 1 à 4 par le type de l'événement : EV7,
# clôture de DO1 (dossier deces) au montant présent hors condition (hors_domaine), n'entre pas
# dans capital_fixe de DO1 (fixation seule) : 60 000 chiffré ; (f) sortie EV3 de SI2 de montant
# refusé, rattachée par le sinistre au dossier incapacite DO3 : ij_en_vigueur de DO3 sans valeur
r72g <- cb(avec(function(b) {
  b$sinistres$canal_declaration[1L] <- "pigeon"
  b$evenements <- rbind(b$evenements, transform(b$evenements[4L, ], id_evenement = "EV7", type_evenement = "cloture_dossier",
                                                motif = "regle", date_effet = D("2026-06-01"), date_saisie = D("2026-06-02"),
                                                montant = 5))
  b }))
r72h <- cb(avec(function(b) { b$sinistres$canal_declaration[2L] <- "pigeon"; b$evenements$montant[3L] <- -5; b }))
verifier_egal("#72, enjeu (e) et (f) : montant de la clôture EV7 de DO1 refusé : capital_fixe de DO1 chiffré (60 000) ; sortie EV3 de SI2 de montant refusé : ij_en_vigueur de DO3 sans valeur",
              list(en72(r72g, "hors_domaine", "capital_fixe", "sinistres"), en72(r72h, "hors_domaine", "ij_en_vigueur", "sinistres")),
              list(c("deces capital_fixe euro 60000 NA", "ensemble capital_fixe euro 60000 NA"),
                   c("incapacite ij_en_vigueur euro_par_jour NA hors_domaine", "ensemble ij_en_vigueur euro_par_jour NA hors_domaine")))
# (g) garantie d'une ligne porteuse (prestation PR3 de DO2, garantie GS3) dont le code est refusé
# de portée ligne : non_rattache (la valeur refusée n'est pas lue pour la rangée par garantie) ;
# écart hors_domaine sur prestations.nature_mouvement de PR3 (colonne que prestations_ecartees ne
# lit pas) : montant chiffré (750)
r72i <- cb(avec(function(b) { b$prestations$nature_mouvement[3L] <- "zzz"; b$garanties_souscrites$code_garantie[3L] <- "autre"; b }))
verifier_egal("#72, enjeu (g) : code_garantie de GS3 refusé, écart sur la nature de PR3 : prestations_ecartees de PR3 rangé non_rattache, chiffré (750)",
              en72(r72i, "hors_domaine", "prestations_ecartees", "prestations"),
              c("non_rattache prestations_ecartees euro 750 NA", "ensemble prestations_ecartees euro 750 NA"))
# (h) ligne porteuse de visibilité non déterminée qui lit une valeur refusée : PR1 sans date de
# saisie (D03g, à A0, sans déclaration) au montant négatif (D09) : prestations_ecartees de PR1
# sans valeur, cause D09 (le refus prime sur la visibilité non déterminée), dans les rangées D09
# et D03g, et ligne (prestations_ecartees, prestations, montant) de cause D09
r72j <- cb(avec(function(b) { b$prestations$montant[1L] <- -1240; b$prestations$date_saisie[1L] <- NA; b }), A0)
verifier_egal("#72, enjeu (h) : PR1 de visibilité non déterminée (D03g) et de montant refusé (D09), à A0 : rangées D09 et D03g de prestations_ecartees sans valeur, cause D09 ; ligne non exécutée de cause D09",
              list(en72(r72j, "D09", "prestations_ecartees"), unique(r72j$enjeu$cause[r72j$enjeu$motif == "D03g" &
                                                                                   r72j$enjeu$composante == "prestations_ecartees"]),
                   cne72(r72j, "prestations_ecartees")),
              list(c("incapacite prestations_ecartees euro NA D09", "ensemble prestations_ecartees euro NA D09"), "D09",
                   "prestations montant D09"))

section("lignes_visibilite_nd_vue() : lignes de visibilité entière non déterminée (spécification donnees v1.9, § 9.2, erratum 1.9.6, (iii) ; #175)")
# Même source que vue$visibilite_non_determinee (ctx$lignes_nd, colonne NA), sans troncature :
# base construite, date d'effet de CTC1 manquante (D03i, conserver), A = 2025-12-31 ; témoin à
# cinq affiliations sous CTC1 (AFR1, AFR3, AFR4, AFR5A, AFR5B, parente_non_determinee) ; onze
# affiliations de plus (AFA01 à AFA11) : seize lignes, identifiants publiés tronqués à dix. Pour
# chaque table de colonne NA : mêmes identifiants (.identifiants()) que la publication quand les
# lignes sont dix au plus ; au-delà, nombre de TRUE égal au nombre de lignes inscrites. Vue
# totale (A = extraction) : tout FALSE ; objet qui n'est pas une vue : refus. Avant (a3219d4 et
# état de la reprise) : fonction absente.
b_nd175 <- b2_base_construite_deces_02()
b_nd175$contrats$date_effet[b_nd175$contrats$id_contrat == "CTC1"] <- NA
x_nd175 <- b_nd175$affiliations[b_nd175$affiliations$id_affiliation == "AFR5A", ]
b_nd175b <- b_nd175
b_nd175b$affiliations <- rbind(b_nd175b$affiliations, do.call(rbind, lapply(sprintf("AFA%02d", 1:11), function(i) transform(x_nd175, id_affiliation = i))))
d_nd175 <- list(exclusions = data.frame(motif = "D03i", famille = ns$FAMILLES_CALCUL, action = "conserver", stringsAsFactors = FALSE))
coherence_nd175 <- function(b) {
  v <- ns$vue_a_date(b, D("2025-12-31"), d_nd175, list(age = "revolu"))
  nd <- v$bilan$vue$visibilite_non_determinee
  nd <- nd[is.na(nd$colonne), , drop = FALSE]
  vapply(unique(nd$table), function(t) {
    x <- which(ns$lignes_visibilite_nd_vue(v, t))
    n <- sum(nd$nombre[nd$table == t])
    if (n <= 10L) identical(sort(unlist(lapply(nd$identifiants[nd$table == t], ns$eclater_champ)), method = "radix"),
                            ns$eclater_champ(ns$.identifiants(v$ctx, t, x))) else length(x) == n
  }, NA)
}
verifier_egal("#175 lignes_visibilite_nd_vue() : cohérence avec visibilite_non_determinee (cinq tables ; seize affiliations au-delà de dix) ; 16 lignes d'affiliations ; vue totale tout FALSE ; refus hors vue",
              list(coherence_nd175(b_nd175), coherence_nd175(b_nd175b),
                   sum(ns$lignes_visibilite_nd_vue(ns$vue_a_date(b_nd175b, D("2025-12-31"), d_nd175, list(age = "revolu")), "affiliations")),
                   any(ns$lignes_visibilite_nd_vue(ns$vue_a_date(b_nd175b, D("2026-03-31"), d_nd175, list(age = "revolu")), "affiliations")),
                   motif_de(ns$lignes_visibilite_nd_vue(list(), "affiliations"))),
              list(c(contrats = TRUE, garanties_souscrites = TRUE, parametres = TRUE, affiliations = TRUE, cotisations = TRUE),
                   c(contrats = TRUE, garanties_souscrites = TRUE, parametres = TRUE, affiliations = TRUE, cotisations = TRUE),
                   16L, FALSE, "autre"))

section("table_refusee_vue() : table refusée en portée table dans la vue (spécification donnees v1.9, erratum 1.9.4, (iii) (e) ; #175, constat M1 de la revue finale)")
# Même source que le masquage de la vue (ctx$refus_pv$tables) : TRUE si et seulement si
# vue$bilan$refus_tables porte une ligne de portée table pour la table, pour chaque table de la
# base, à A = 2025-12-31 et à la vue totale (A = extraction, 2026-03-31 : la table n'est pas
# masquée, mais reste refusée). Bases : R5 (a) intacte ; ligne de parametres au nom manquant
# (parametres seule) ; identifiant de GS1 manquant (garanties_souscrites et ses refus induits) ;
# parametres.valeur de type character (portée colonne : FALSE). Objet qui n'est pas une vue :
# refus. Avant (eeb6ce1) : fonction absente.
b_tr175 <- b2_base_capital(capital = NA)
tr175 <- function(b, a) {
  v <- b2_vue(b, D(a))
  rt <- v$bilan$refus_tables
  t <- names(v$ctx$base)
  acc <- vapply(t, function(x) ns$table_refusee_vue(v, x), NA)
  list(identical(unname(acc), t %in% rt$table[rt$portee == "table"]), t[acc])
}
verifier_egal("#175 table_refusee_vue() : vrai si et seulement si refus_tables porte une ligne de portée table pour la table, à A et à la vue totale ; refus hors vue",
              c(lapply(c("2025-12-31", "2026-03-31"), function(a) list(
                  tr175(b_tr175, a),
                  tr175(within(b_tr175, parametres <- rbind(parametres, b2_tab("parametres", id_garantie_souscrite = "GS1",
                                                                               parametre = NA_character_, valeur = 1))), a),
                  tr175(within(b_tr175, garanties_souscrites$id_garantie_souscrite[1L] <- NA), a),
                  tr175(within(b_tr175, parametres$valeur <- as.character(parametres$valeur)), a))),
                list(motif_de(ns$table_refusee_vue(list(), "parametres")))),
              c(rep(list(list(list(TRUE, character(0)), list(TRUE, "parametres"),
                              list(TRUE, c("garanties_souscrites", "parametres", "affiliations", "dossiers", "beneficiaires", "rentes",
                                           "evenements", "prestations", "cotisations")),
                              list(TRUE, character(0)))), 2L),
                list("autre")))

section("donnees : règles V, mode à trois valeurs sous un refus de valeur, mécanisme (#105, lot V ; spécification `donnees`, erratum `1.9.7`, E-1, E-3 et E-4, M808)")
# Noyau par appel direct de .regle_vue() sur un contexte complet jusqu'à la vue (règle factice
# V_factice sur assures, verdicts par .entree3(), .verdict3() et .existe_vue3()). Base : sexe
# de AS1 hors domaine (refus de valeur, portée ligne ; AS1 reste dans la vue), AS2 de sexe M né
# en 1960 (défaut planté). En mode "bloquee" (défaut, M169), la règle est bloquée ; en mode
# "kleene", elle s'exécute sur les lignes au verdict déterminé. Avant (d839e42) : argument
# `mode` absent : les cas (1) à (4) échouent (« unused argument (mode = "kleene") »), le cas (5)
# aussi (condition non vraie), comme (4 bis) et (6) à (9) ; mesure sur une bibliothèque installée
# depuis `git archive d839e42`.
b_v105 <- avec(function(b) { b$assures$sexe[1L] <- "X"; b })
# exécute la règle factice ; rend (lignes détectées, constats de la règle, causes de ses lignes
# de controles_non_executes)
v105 <- function(b, lit, g, mode = NULL, famille = FALSE) {
  ctx <- ctx_v105(b, A0)
  f <- function() {
    e <- list(s = ns$.entree3(ctx, "assures.sexe"), n = ns$.entree3(ctx, "assures.date_naissance"))
    if (famille) e$f <- ns$.existe_vue3(ctx, "famille", ns$.valeurs(ctx, "assures", "id_assure"),
                                        ns$.valeurs(ctx, "famille", "id_assure"), rep(TRUE, nrow(ctx$base$famille)))
    ns$.verdict3(e, g)
  }
  args <- list(ctx, "V_factice", "assures", "sexe", lit, "H", "exacte", f)
  if (!is.null(mode)) args$mode <- mode
  res <- do.call(ns$.regle_vue, args)
  co <- Filter(function(k) k$code == "V_factice", ctx$constats)
  ne <- Filter(function(k) k$code == "V_factice", ctx$non_executes)
  list(detectees = if (is.null(res)) "bloquee" else as.integer(res), constats = lapply(co, `[[`, "lignes"),
       causes = vapply(ne, `[[`, "", "cause"))
}
n1965 <- D("1965-01-01")
verifier_egal("#105, lot V, mécanisme (1) : valeur refusée lue par le verdict (sexe de AS1) et défaut planté sur AS2 : en mode Kleene, AS2 détectée, AS1 écartée, cause = motif du refus (hors_domaine, rang 3) ; en mode bloquee (défaut, M169), règle bloquée, cause hors_domaine, aucun constat",
              list(v105(b_v105, character(0), function(v) v$s == "M", mode = "kleene"),
                   v105(b_v105, character(0), function(v) v$s == "M")),
              list(list(detectees = 2L, constats = list(2L), causes = "hors_domaine"),
                   list(detectees = "bloquee", constats = list(), causes = "hors_domaine")))
verifier_egal("#105, lot V, mécanisme (2), contre-témoin : valeur refusée lue par la règle (sexe, colonne contrôlée) que le verdict ne lit pas (né avant 1965) : en mode Kleene, AS2 détectée, aucune ligne écartée, aucune ligne de controles_non_executes ; en mode bloquee, règle bloquée",
              list(v105(b_v105, character(0), function(v) v$n < n1965, mode = "kleene"),
                   v105(b_v105, character(0), function(v) v$n < n1965)),
              list(list(detectees = 2L, constats = list(2L), causes = character(0)),
                   list(detectees = "bloquee", constats = list(), causes = "hors_domaine")))
verifier_egal("#105, lot V, mécanisme (3), lecture existentielle : sexe M et né avant 1965 : AS1 (sexe refusé, née en 1970) fausse quel que soit son sexe, verdict déterminé : AS2 seule détectée, aucune ligne écartée",
              v105(b_v105, character(0), function(v) v$s == "M" & v$n < n1965, mode = "kleene"),
              list(detectees = 2L, constats = list(2L), causes = character(0)))
# Départage avec une cause (γ) de la même clé (§ 3.1, un seul calcul de cause, .cause_nd()) :
# ME1 (famille de AS1) sans date de saisie, de visibilité non déterminée (D03g, cause
# declaration_absente, rang 6) ; verdict « sexe M et un membre de famille dans la vue » : AS1
# écartée par les deux éléments, cause hors_domaine (rang 3) ; sans le refus du sexe, cause
# declaration_absente ; sans l'un ni l'autre, rien n'est écarté.
b_v105_f <- avec(function(b) { b$assures$sexe[1L] <- "X"; b$famille$date_saisie[1L] <- NA; b })
b_v105_g <- avec(function(b) { b$famille$date_saisie[1L] <- NA; b })
g_f <- function(v) v$s == "M" & v$f
verifier_egal("#105, lot V, mécanisme (4), départage : valeur refusée (hors_domaine, rang 3) et ligne de famille non déterminée (declaration_absente, rang 6) sur la même ligne écartée : cause hors_domaine ; famille seule : declaration_absente ; ni l'une ni l'autre : aucune ligne écartée",
              list(v105(b_v105_f, "famille.id_assure", g_f, mode = "kleene", famille = TRUE),
                   v105(b_v105_g, "famille.id_assure", function(v) v$s == "F" & v$f, mode = "kleene", famille = TRUE),
                   v105(base_ref, "famille.id_assure", g_f, mode = "kleene", famille = TRUE)),
              list(list(detectees = integer(0), constats = list(), causes = "hors_domaine"),
                   list(detectees = integer(0), constats = list(), causes = "declaration_absente"),
                   list(detectees = integer(0), constats = list(), causes = character(0))))
# Gardes : un mode inconnu, et un verdict sans attribut `index` en mode Kleene (règle non
# convertie au noyau à trois valeurs), sont des erreurs internes.
erreur_v105 <- function(expr) tryCatch({ expr; "aucune erreur" }, error = function(e) conditionMessage(e))
ctx <- ctx_v105(b_v105, A0)
# Un verdict qui porte `index` sans `index_pertinent` (noyau autre que .verdict3(), non encore
# converti) est aussi refusé en mode Kleene : pas de repli sur `index` (R4).
verifier("#105, lot V, mécanisme (5) : mode inconnu, verdict sans attribut index, et verdict avec index sans index_pertinent, en mode Kleene : erreurs internes de provie",
         startsWith(erreur_v105(ns$.regle_vue(ctx, "V_factice", "assures", "sexe", character(0), "H", "exacte",
                                              function() rep(FALSE, 2L), mode = "partiel")), "erreur interne de provie") &&
           startsWith(erreur_v105(ns$.regle_vue(ctx, "V_factice", "assures", "sexe", character(0), "H", "exacte",
                                                function() rep(FALSE, 2L), mode = "kleene")), "erreur interne de provie") &&
           grepl("^erreur interne de provie.*pertinence exacte",
                 erreur_v105(ns$.regle_vue(ctx_v105(b_v105, A0), "V_factice", "assures", "sexe", character(0), "H", "exacte",
                                           function() structure(c(NA, TRUE), index = list(assures.sexe = list(1L, NULL))),
                                           mode = "kleene"))))
# Pertinence exacte (§ 3.1, E-3 ; .verdict3(), attribut index_pertinent) : une valeur refusée
# que le verdict ne lit pas, ou dont il ne dépend pas, n'est pas un élément de la cause. Même base
# que le cas (4) (sexe de AS1 refusé, ME1 non déterminée) : verdict « un membre dans la vue »
# seul, puis « (M ou non M) et un membre dans la vue » : AS1 écartée par ME1 seule, cause
# declaration_absente (avant la reprise : hors_domaine, la ligne s'indexait elle-même pour sa
# valeur refusée).
verifier_egal("#105, lot V, mécanisme (4 bis), pertinence exacte : valeur refusée sans effet sur le verdict (non lue, ou tautologie) à côté d'une ligne de famille non déterminée : cause declaration_absente, non hors_domaine",
              list(v105(b_v105_f, "famille.id_assure", function(v) v$f, mode = "kleene", famille = TRUE),
                   v105(b_v105_f, "famille.id_assure", function(v) (v$s == "M" | v$s != "M") & v$f, mode = "kleene", famille = TRUE)),
              rep(list(list(detectees = integer(0), constats = list(), causes = "declaration_absente")), 2L))
# Garde (audit, constat majeur 1) : une colonne lue comme valeur et refusée pour sa valeur qui
# n'est pas une entrée du verdict (lue brute) est une erreur interne en mode Kleene, au lieu
# d'une détection sur une valeur refusée. Survenance de SI1 en 2090 (refus de valeur), règle
# factice sur assures qui la lit brute ; en mode bloquee, la règle est bloquée.
b_v105_s <- avec(function(b) { b$sinistres$date_survenance[1L] <- D("2090-01-01"); b })
brute_v105 <- function(ctx) function() {
  brut <- ns$.valeurs(ctx, "sinistres", "date_survenance")
  ns$.verdict3(list(n = ns$.entree3(ctx, "assures.date_naissance")), function(v) v$n < n1965 & any(brut > D("2080-01-01")))
}
ctx_s <- ctx_v105(b_v105_s, A0)
ctx_s2 <- ctx_v105(b_v105_s, A0)
verifier_egal("#105, lot V, mécanisme (6), garde : valeur refusée d'une colonne lue (sinistres.date_survenance) hors des entrées du verdict : erreur interne en mode Kleene ; règle bloquée en mode bloquee",
              list(ns$.lignes_refusees(ctx_s, "sinistres", "date_survenance"),
                   startsWith(erreur_v105(ns$.regle_vue(ctx_s, "V_factice", "assures", "sexe", "sinistres.date_survenance", "H",
                                                        "exacte", brute_v105(ctx_s), mode = "kleene")), "erreur interne de provie"),
                   is.null(ns$.regle_vue(ctx_s2, "V_factice", "assures", "sexe", "sinistres.date_survenance", "H", "exacte",
                                         brute_v105(ctx_s2)))),
              list(1L, TRUE, TRUE))
# D01a (cause candidate d'une clé jointe en double aux occurrences divergentes, E-3) : branchée
# dans .cause_nd() par l'argument `d01a` (attribut d01a_pertinent de .verdict3(), mode Kleene),
# constatée par appel direct ; le chemin par une règle V n'est pas atteint : GS1 en double
# (codes divergents) est un refus de portée table de garanties_souscrites, qui bloque la règle
# factice sur dossiers avant son verdict (aucun constat, une ligne de controles_non_executes).
b_v105_d <- avec(function(b) { g <- b$garanties_souscrites; g <- rbind(g, g[1L, ]); g$code_garantie[5L] <- "incapacite"
                               b$garanties_souscrites <- g; b })
ctx_d <- ctx_v105(b_v105_d, A0)
f_d <- function() {
  ix <- match(ns$.valeurs(ctx_d, "dossiers", "id_garantie_souscrite"), ns$.valeurs(ctx_d, "garanties_souscrites", "id_garantie_souscrite"))
  ns$.verdict3(list(c = ns$.entree3(ctx_d, "garanties_souscrites.code_garantie", index = ix)), function(v) v$c == "deces")
}
res_d <- ns$.regle_vue(ctx_d, "V_factice", "dossiers", NA_character_, "garanties_souscrites.code_garantie", "S", "exacte", f_d,
                       mode = "kleene")
ctx <- ctx_v105(base_ref, A0)
verifier_egal("#105, lot V, mécanisme (7), D01a : .cause_nd() retient D01a pour une ligne écartée dont l'entrée pertinente est une clé jointe divergente ; chemin non atteint par une règle V (GS1 en double : règle bloquée avant le verdict)",
              list(ns$.cause_nd(ctx, list(), 1L, "V_factice", "dossiers", list(garanties_souscrites.code_garantie = c(TRUE, FALSE, FALSE))),
                   is.null(res_d), length(Filter(function(k) k$code == "V_factice", ctx_d$constats)),
                   length(Filter(function(k) k$code == "V_factice", ctx_d$non_executes))),
              list("D01a", TRUE, 0L, 1L))
# Colonne de vue à l'arrêté égal à l'extraction (§ 2.2 (g), E-1 ; décision d'actuary, lecture
# (a)) : en mode Kleene, le refus de valeur d'une colonne lue pour la vue ne bloque pas la règle
# et n'est pas une entrée obligée du verdict (garde) ; en mode bloquee, la colonne est lue comme
# valeur et bloque (M169). Saisie de SI1 en 2030 (refus de valeur D02c), règle factice sur
# famille (sexe) qui lit sinistres.date_saisie pour la vue seulement, à A (extraction).
b_v105_v <- avec(function(b) { b$sinistres$date_saisie[1L] <- D("2030-01-01"); b })
vue_v105 <- function(mode) {
  ctx <- ctx_v105(b_v105_v, A)
  f <- function() ns$.verdict3(list(s = ns$.entree3(ctx, "famille.sexe")), function(v) v$s == "M")
  res <- ns$.regle_vue(ctx, "V_factice", "famille", "sexe", character(0), "H", "exacte", f, vue = "sinistres.date_saisie",
                       mode = mode)
  list(refus = ns$.lignes_refusees(ctx, "sinistres", "date_saisie"), detectees = if (is.null(res)) "bloquee" else as.integer(res),
       causes = vapply(Filter(function(k) k$code == "V_factice", ctx$non_executes), `[[`, "", "cause"))
}
verifier_egal("#105, lot V, mécanisme (8), colonne de vue refusée à l'extraction : mode Kleene, règle exécutée (ME1, sexe M, détectée), aucune ligne de controles_non_executes ; mode bloquee, règle bloquée, cause D02c",
              list(vue_v105("kleene"), vue_v105("bloquee")),
              list(list(refus = 1L, detectees = 1L, causes = character(0)), list(refus = 1L, detectees = "bloquee", causes = "D02c")))
# Propagation par .verdict_vue() des attributs du noyau (index_pertinent, d01a_pertinent, lues ;
# mineur m4 de l'audit) : copie de l'espace de noms dont .visibilite_a() rend quatre versions de
# famille (1 : candidate visible de ME1 ; 2 et 3 : candidates non déterminées de ME1 ; 4 : autre
# membre, retenu), à A0 ; f() rend les verdicts (TRUE, NA, FALSE, FALSE) et les attributs. La
# version 1 prend le verdict inconnu ; ses entrées pertinentes sont celles des candidates au
# verdict inconnu (2), non celles de 3 (verdict déterminé), réunies aux candidates non
# déterminées sous « famille » ; les candidates sont vidées ; `lues` est transmis.
env_v105 <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g <- get(nom, envir = ns)
  if (is.function(g) && identical(environment(g), ns)) environment(g) <- env_v105
  assign(nom, g, envir = env_v105)
}
env_v105$.visibilite_a <- function(ctx, mode) list(candidate = c(TRUE, TRUE, TRUE, FALSE),
                                                  statut = list(famille = c(TRUE, NA, NA, TRUE)),
                                                  membre = c("ME1", "ME1", "ME1", "ME2"))
ctx_vv <- env_v105$.contexte(avec(function(b) { b$famille <- b$famille[c(1L, 1L, 1L, 1L), ]; b }), d, list(date_extraction = A), A0)
ctx_vv$retenu <- list(famille = c(FALSE, FALSE, FALSE, TRUE))
r_vv <- env_v105$.verdict_vue(ctx_vv, "famille", function() {
  structure(c(TRUE, NA, FALSE, FALSE), index = list(),
            index_pertinent = list(famille.sexe = list(NULL, 2L, 3L, NULL)),
            d01a_pertinent = list(famille.lien = c(FALSE, TRUE, FALSE, FALSE), famille.situation = c(FALSE, FALSE, TRUE, FALSE)),
            lues = "famille.sexe")
})
verifier_egal("#105, lot V, mécanisme (9), .verdict_vue() : index_pertinent, d01a_pertinent et lues transmis ; version visible au verdict inconnu, entrées (index et D01a) de la seule candidate au verdict inconnu (2), non de 3, et candidates non déterminées (2, 3) sous « famille » ; candidates vidées",
              list(as.vector(r_vv), attr(r_vv, "index_pertinent"), attr(r_vv, "d01a_pertinent"), attr(r_vv, "lues"),
                   attr(r_vv, "population")),
              list(c(NA, FALSE, FALSE, FALSE),
                   list(famille.sexe = list(2L, NULL, NULL, NULL), famille = list(2:3, NULL, NULL, NULL)),
                   list(famille.lien = c(TRUE, FALSE, FALSE, FALSE), famille.situation = c(FALSE, FALSE, FALSE, FALSE)),
                   "famille.sexe", c(TRUE, FALSE, FALSE, TRUE)))
# Registre des règles V (#105, lot V ; pendant du critère B8) : chaque clé (code, table, colonne)
# d'une règle V qui lit comme valeur une colonne refusable pour sa valeur (colonne contrôlée par
# une règle R de portée colonne ou ligne, comme au critère B8 (ii), et colonnes de D03i, M701)
# figure au recensement ci-dessous avec son mode ("bloquee", M169, ou "kleene", M808), son
# groupe de conversion (G1 : propre à la ligne et copie, avec D01b ; G2 : jointure, existence,
# couverture ; G3 : automate et ordre ; feuille de route, § 1.23, M808) et ses colonnes
# refusables lues comme valeur à tout arrêté (colonne contrôlée et `lit`), puis, après « | »,
# celles lues comme valeur à l'arrêté égal à l'extraction seulement (colonnes lues pour la vue,
# argument `vue` et ctx$lit_vue de la table, hors les précédentes). Le
# recensement est ici, non dans R/ : le code ne lit que l'argument `mode` de chaque appel de
# .regle_vue(), seule source du comportement ; le registre est un contrôle, qui disparaît avec
# l'argument en fin de lot (plan de Bdr-b5, P2). Contrôle : (i) statique, chaque appel de
# .regle_vue() de R/donnees.R (46 sites depuis #315 ; G1 : le site de D02c est dédoublé, assures en
# mode bloquee, les trois autres emplois en mode kleene) a un code littéral et un mode absent ou littéral, et
# chaque site de table et de colonne littérales (38 clés depuis #315) a sa clé au registre ou dans la liste
# explicite des clés sans colonne refusable (`sans_refusable_v105`, vide aujourd'hui) ; (ii) trace de .regle_vue() pendant controler_base() sur la base de référence, à A0 et à A, sans
# et avec les déclarations qui exécutent D02c (âge), D07b, D07c et D14 : clés concernées =
# registre, mêmes colonnes (des deux champs), un seul mode par clé, celui du registre ; tout code d'un site est
# atteint. Une clé non classée, ou un site dont le mode diffère du registre, fait échouer le test.
registre_v105 <- c(
  "D01b cotisations NA kleene G1 cotisations.date_mouvement cotisations.debut_periode cotisations.fin_periode cotisations.montant cotisations.nature_mouvement | contrats.date_effet garanties_souscrites.date_effet",
  "D01b dossiers NA kleene G1 dossiers.date_ouverture | sinistres.date_saisie",
  "D01b evenements NA kleene G1 evenements.date_effet evenements.date_saisie evenements.type_evenement | dossiers.date_ouverture rentes.date_saisie sinistres.date_saisie",
  "D01b prestations NA kleene G1 prestations.date_reglement prestations.date_saisie prestations.debut_periode prestations.fin_periode prestations.montant prestations.nature_mouvement prestations.type_prestation | dossiers.date_ouverture rentes.date_saisie sinistres.date_saisie",
  "D01b sinistres NA kleene G1 sinistres.date_saisie sinistres.date_survenance sinistres.nature_sinistre |",
  "D02a affiliations date_fin kleene G1 affiliations.date_debut affiliations.date_fin | affiliations.date_saisie contrats.date_effet",
  "D02a ayants_droit_sante fin_couverture kleene G1 ayants_droit_sante.debut_couverture ayants_droit_sante.fin_couverture | affiliations.date_saisie ayants_droit_sante.date_saisie contrats.date_effet",
  "D02a contrats date_debut_gestion kleene G1 contrats.date_debut_gestion contrats.date_effet |",
  "D02a contrats date_fin kleene G1 contrats.date_effet contrats.date_fin |",
  "D02a contrats date_terme kleene G1 contrats.date_effet contrats.date_terme |",
  "D02a cotisations fin_periode kleene G1 cotisations.debut_periode cotisations.fin_periode | contrats.date_effet cotisations.date_mouvement garanties_souscrites.date_effet",
  "D02a evenements date_effet kleene G1 evenements.date_effet evenements.type_evenement sinistres.date_survenance | dossiers.date_ouverture evenements.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D02a famille date_naissance kleene G1 famille.date_naissance famille.lien famille.situation sinistres.date_survenance | sinistres.date_saisie",
  "D02a garanties_souscrites date_fin kleene G1 garanties_souscrites.date_effet garanties_souscrites.date_fin | contrats.date_effet",
  "D02a prestations fin_periode kleene G1 prestations.debut_periode prestations.fin_periode | dossiers.date_ouverture prestations.date_reglement prestations.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D02a sinistres date_declaration kleene G1 sinistres.date_declaration sinistres.date_survenance | sinistres.date_saisie",
  "D02a sinistres date_instruction kleene G1 sinistres.date_declaration sinistres.date_instruction | sinistres.date_saisie",
  "D02a sinistres date_survenance kleene G1 assures.date_naissance sinistres.date_survenance | sinistres.date_saisie",
  "D02c assures date_naissance kleene G2 affiliations.date_debut assures.date_naissance contrats.date_effet contrats.nature_contrat sinistres.date_survenance | affiliations.date_saisie sinistres.date_saisie",
  "D02c ayants_droit_sante date_naissance kleene G1 ayants_droit_sante.date_naissance ayants_droit_sante.date_saisie | affiliations.date_saisie contrats.date_effet",
  "D02c designations date_naissance kleene G1 designations.date_naissance designations.date_saisie | affiliations.date_saisie contrats.date_effet",
  "D02c famille date_naissance kleene G1 famille.date_naissance famille.situation sinistres.date_survenance | sinistres.date_saisie",
  "D03a assures date_naissance kleene G1 assures.date_naissance |",
  "D03a famille date_naissance kleene G1 famille.date_naissance famille.situation | sinistres.date_saisie",
  "D03b assures sexe kleene G1 assures.sexe |",
  "D03b famille sexe kleene G1 famille.sexe | sinistres.date_saisie",
  "D03c affiliations salaire_reference kleene G1 affiliations.salaire_reference | affiliations.date_saisie contrats.date_effet",
  "D03d assures situation_familiale kleene G2 assures.date_situation_familiale assures.situation_familiale sinistres.date_survenance | sinistres.date_saisie",
  "D03e evenements categorie_invalidite kleene G1 evenements.categorie_invalidite evenements.type_evenement | dossiers.date_ouverture evenements.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D03f cotisations NA kleene G1 cotisations.debut_periode cotisations.fin_periode | contrats.date_effet cotisations.date_mouvement garanties_souscrites.date_effet",
  "D03f prestations NA kleene G1 prestations.debut_periode prestations.fin_periode prestations.type_prestation | dossiers.date_ouverture prestations.date_reglement prestations.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D03h garanties_souscrites taux_technique_tarif kleene G1 contrats.nature_contrat garanties_souscrites.code_garantie garanties_souscrites.maintien_deces garanties_souscrites.taux_technique_tarif | contrats.date_effet garanties_souscrites.date_effet",
  "D05 evenements motif kleene G1 evenements.motif evenements.type_evenement | dossiers.date_ouverture evenements.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D06 evenements justificatif kleene G2 evenements.justificatif evenements.motif evenements.type_evenement prestations.type_prestation | dossiers.date_ouverture evenements.date_saisie prestations.date_reglement prestations.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D07a dossiers NA kleene G3 evenements.date_effet evenements.date_saisie evenements.type_evenement garanties_souscrites.code_garantie sinistres.date_survenance sinistres.nature_sinistre | dossiers.date_ouverture rentes.date_saisie sinistres.date_saisie",
  "D07a rentes NA kleene G3 evenements.date_effet evenements.date_saisie evenements.motif evenements.type_evenement famille.lien garanties_souscrites.code_garantie sinistres.date_survenance sinistres.nature_sinistre | dossiers.date_ouverture rentes.date_saisie sinistres.date_saisie",
  "D07b dossiers NA kleene G3 evenements.date_effet evenements.date_saisie evenements.type_evenement garanties_souscrites.code_garantie prestations.date_reglement prestations.nature_mouvement prestations.type_prestation | dossiers.date_ouverture prestations.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D07b rentes NA kleene G3 evenements.date_effet evenements.date_saisie evenements.type_evenement garanties_souscrites.code_garantie prestations.date_reglement prestations.nature_mouvement | dossiers.date_ouverture prestations.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D07c dossiers NA kleene G3 evenements.date_effet evenements.date_saisie evenements.type_evenement famille.date_deces famille.date_naissance famille.lien famille.situation garanties_souscrites.code_garantie garanties_souscrites.prolongation_handicap parametres.valeur | contrats.date_effet dossiers.date_ouverture garanties_souscrites.date_effet rentes.date_saisie sinistres.date_saisie",
  "D07c rentes NA kleene G3 evenements.date_effet evenements.date_saisie evenements.type_evenement famille.date_deces famille.date_naissance famille.lien famille.situation garanties_souscrites.code_garantie garanties_souscrites.prolongation_handicap parametres.valeur | contrats.date_effet dossiers.date_ouverture garanties_souscrites.date_effet rentes.date_saisie sinistres.date_saisie",
  "D08 sinistres NA kleene G3 evenements.date_effet evenements.motif evenements.type_evenement garanties_souscrites.code_garantie parametres.valeur sinistres.date_survenance sinistres.nature_sinistre | contrats.date_effet dossiers.date_ouverture evenements.date_saisie garanties_souscrites.date_effet rentes.date_saisie sinistres.date_saisie",
  "D10b dossiers id_garantie_souscrite kleene G2 garanties_souscrites.date_effet garanties_souscrites.date_fin sinistres.date_survenance | dossiers.date_ouverture sinistres.date_saisie",
  "D10c dossiers NA kleene G2 garanties_souscrites.code_garantie garanties_souscrites.college garanties_souscrites.date_effet garanties_souscrites.date_fin sinistres.date_survenance | contrats.date_effet dossiers.date_ouverture sinistres.date_saisie",
  "D10d evenements NA kleene G2 evenements.type_evenement garanties_souscrites.code_garantie garanties_souscrites.college garanties_souscrites.date_effet garanties_souscrites.date_fin sinistres.date_survenance | contrats.date_effet dossiers.date_ouverture evenements.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D10e beneficiaires qualite kleene G1 beneficiaires.qualite garanties_souscrites.code_garantie | beneficiaires.date_saisie dossiers.date_ouverture sinistres.date_saisie",
  "D10f evenements NA kleene G3 evenements.date_effet evenements.date_saisie evenements.motif evenements.type_evenement garanties_souscrites.code_garantie | dossiers.date_ouverture rentes.date_saisie sinistres.date_saisie",
  "D11a sinistres date_survenance kleene G2 affiliations.date_debut affiliations.date_fin contrats.date_effet contrats.date_fin contrats.date_terme contrats.nature_contrat sinistres.date_survenance | affiliations.date_saisie dossiers.date_ouverture sinistres.date_saisie",
  "D11b dossiers id_garantie_souscrite kleene G2 affiliations.date_debut affiliations.date_fin contrats.date_effet contrats.date_fin contrats.date_terme contrats.nature_contrat garanties_souscrites.college sinistres.date_survenance | affiliations.date_saisie dossiers.date_ouverture sinistres.date_saisie",
  "D11c affiliations college kleene G2 affiliations.date_debut affiliations.date_fin | affiliations.date_saisie contrats.date_effet",
  "D12 evenements type_evenement kleene G3 evenements.date_effet evenements.motif evenements.type_evenement sinistres.nature_sinistre | dossiers.date_ouverture evenements.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D13 sinistres date_instruction kleene G2 garanties_souscrites.code_garantie prestations.type_prestation sinistres.date_instruction sinistres.nature_sinistre | dossiers.date_ouverture prestations.date_reglement prestations.date_saisie rentes.date_saisie sinistres.date_saisie",
  "D14 sinistres NA kleene G2 famille.date_deces famille.date_naissance famille.lien famille.situation garanties_souscrites.code_garantie garanties_souscrites.college garanties_souscrites.conjoint_vise garanties_souscrites.date_effet garanties_souscrites.date_fin garanties_souscrites.prolongation_handicap parametres.valeur sinistres.date_instruction sinistres.date_survenance sinistres.nature_sinistre | contrats.date_effet dossiers.date_ouverture sinistres.date_saisie",
  "dossier_rente_non_ouvert sinistres NA kleene G2 famille.date_deces famille.date_naissance famille.lien famille.situation garanties_souscrites.code_garantie garanties_souscrites.college garanties_souscrites.conjoint_vise garanties_souscrites.date_effet garanties_souscrites.date_fin garanties_souscrites.prolongation_handicap garanties_souscrites.type_rente_conjoint parametres.valeur sinistres.date_instruction sinistres.date_survenance sinistres.nature_sinistre | contrats.date_effet dossiers.date_ouverture sinistres.date_saisie",
  "somme_parts beneficiaires part kleene G1 beneficiaires.part | beneficiaires.date_saisie dossiers.date_ouverture sinistres.date_saisie"
)
reg_v105 <- local({
  p <- strsplit(sub(" \\|.*$", "", registre_v105), " ", fixed = TRUE)
  data.frame(cle = vapply(p, function(z) paste(z[1:3], collapse = "|"), ""), mode = vapply(p, `[`, "", 4L),
             groupe = vapply(p, `[`, "", 5L), colonnes = vapply(p, function(z) paste(z[-(1:5)], collapse = " "), ""),
             vue = trimws(sub("^[^|]*\\|", "", registre_v105)), stringsAsFactors = FALSE)
})
# clés de sites littéraux sans colonne refusable lue (aucune aujourd'hui)
sans_refusable_v105 <- character(0)
# (i) sites de .regle_vue() dans le source
codes_sites_v105 <- vapply(sites_v105, function(m) if (is.character(m$code)) m$code else NA_character_, "")
modes_sites_v105 <- vapply(sites_v105, function(m) if (is.null(m$mode)) "bloquee" else if (is.character(m$mode)) m$mode else NA_character_, "")
# clé d'un site de table et de colonne littérales (colonne `NA_character_` comprise), NA sinon
cles_sites_v105 <- unique(unlist(lapply(sites_v105, function(m) {
  t <- litteral_v105(m$table)
  c1 <- if (is.null(m$colonne)) NULL else litteral_v105(m$colonne)
  if (is.null(t) || is.null(c1)) NULL else paste(m$code, t, c1, sep = "|")
})))
# (ii) appels exécutés : clé, mode, colonnes refusables lues comme valeur
dl_v105 <- local({
  ab <- ns$.regles_b(d)
  pb <- vapply(ab, function(k) ns$.portee_effective(d, k$code, k$table, k$colonne), "")
  sb <- vapply(ab, function(k) paste(k$table, k$colonne, sep = "."), "")
  union(unique(sb[pb %in% c("colonne", "ligne") & vapply(ab, `[[`, "", "traitement") == "R"]),
        paste(names(ns$.COLONNES_D03I), ns$.COLONNES_D03I, sep = "."))
})
emplois_v105 <- names(ns$.EMPLOIS_D02C)
decl_v105 <- list(seuils = list(d07b_mois = 6, d02c_age_min = as.list(stats::setNames(rep(0, length(emplois_v105)), emplois_v105)),
                                d02c_age_max = as.list(stats::setNames(rep(120, length(emplois_v105)), emplois_v105))))
conv_v105 <- list(age = "revolu", limite_age = list(regle = "depassement", age = "revolu"))
appels_v105 <- function(b, arrete, ...) {
  .GlobalEnv$.appels_v105 <- list()
  suppressMessages(trace(".regle_vue", where = ns, print = FALSE, tracer = quote(
    .GlobalEnv$.appels_v105[[length(.GlobalEnv$.appels_v105) + 1L]] <- list(
      code = code, table = table, colonne = colonne, mode = mode,
      valeur = unique(c(if (!is.na(colonne)) paste(table, colonne, sep = "."), lit)),
      vue = unique(c(vue, ctx$lit_vue[[table]]))))))
  on.exit({ suppressMessages(untrace(".regle_vue", where = ns)); rm(".appels_v105", envir = .GlobalEnv) })
  invisible(provie::controler_base(b, arrete, ...))
  .GlobalEnv$.appels_v105
}
# D03d (#116) : population vide tant que le poste rentes_a_constituer n'est pas écrit (#316) ;
# appels relevés dans une copie de l'espace de noms dont la population est SI1, avec et sans le
# seuil d03d_mois (sites avec et sans `f`)
appels_v105_d03d <- function(b, arrete, declarations) {
  env <- copie_ns()
  env$.population_d03d <- function(ctx) seq_len(NROW(ctx$base$sinistres)) == 1L
  journal <- new.env()
  journal$l <- list()
  regle_vue0 <- env$.regle_vue
  env$.regle_vue <- function(ctx, code, table, colonne, lit, traitement, detection, f, colonne_ne = colonne,
                             vue = character(0), mode = "bloquee") {
    if (code == "D03d") {
      journal$l[[length(journal$l) + 1L]] <- list(code = code, table = table, colonne = colonne, mode = mode,
                                                  valeur = unique(c(if (!is.na(colonne)) paste(table, colonne, sep = "."), lit)),
                                                  vue = unique(c(vue, ctx$lit_vue[[table]])))
    }
    regle_vue0(ctx, code, table, colonne, lit, traitement, detection, f, colonne_ne, vue, mode)
  }
  env$controler_base(b, arrete, declarations, lecteurs_famille = character(0))
  journal$l
}
executes_v105 <- c(appels_v105(base_ref, A0), appels_v105(base_ref, A), appels_v105(base_ref, A0, decl_v105, conv_v105),
                   appels_v105(base_ref, A, decl_v105, conv_v105),
                   appels_v105_d03d(base_ref, A0, NULL), appels_v105_d03d(base_ref, A, NULL),
                   appels_v105_d03d(base_ref, A0, list(seuils = list(d03d_mois = 24))),
                   appels_v105_d03d(base_ref, A, list(seuils = list(d03d_mois = 24))))
# écarts entre les appels exécutés et un registre : clés non classées, clés du registre non
# atteintes, colonnes différentes, mode différent (ou plusieurs modes pour une clé)
ecarts_v105 <- function(appels, reg) {
  cle <- vapply(appels, function(k) paste(k$code, k$table, k$colonne, sep = "|"), "")
  lues <- lapply(appels, function(k) intersect(k$valeur, dl_v105))
  concerne <- lengths(lues) > 0L
  cles <- unique(cle[concerne])
  colonnes <- vapply(cles, function(k) paste(sort(unique(unlist(lues[concerne & cle == k])), method = "radix"), collapse = " "), "")
  vues <- vapply(cles, function(k) {
    v <- intersect(unique(unlist(lapply(appels[cle == k], `[[`, "vue"))), dl_v105)
    paste(sort(setdiff(v, unique(unlist(lapply(appels[cle == k], `[[`, "valeur")))), method = "radix"), collapse = " ")
  }, "")
  modes <- vapply(cles, function(k) paste(sort(unique(vapply(appels[concerne & cle == k], `[[`, "", "mode")), method = "radix"),
                                          collapse = ","), "")
  i <- match(cles, reg$cle)
  list(non_classees = sort(cles[is.na(i)], method = "radix"),
       non_atteintes = sort(setdiff(reg$cle, cles), method = "radix"),
       colonnes = sort(cles[!is.na(i) & (colonnes != reg$colonnes[i] | vues != reg$vue[i])], method = "radix"),
       modes = sort(cles[!is.na(i) & modes != reg$mode[i]], method = "radix"))
}
aucun_v105 <- list(non_classees = character(0), non_atteintes = character(0), colonnes = character(0), modes = character(0))
# #315 : D14 et dossier_rente_non_ouvert partagent .regle_v_dossier_non_ouvert(), un site littéral
# chacun (D14 avait trois sites) : 46 sites, 28 codes, 38 clés littérales ; #116 : deux sites de D03d
# (avec et sans `f`), une clé : 48 sites, 29 codes, 39 clés littérales
verifier_egal("#105, lot V, registre des règles V (i) : 48 sites de .regle_vue() (G1 : site de D02c dédoublé ; #315 : un site pour D14, un pour dossier_rente_non_ouvert ; #116 : deux sites pour D03d) dans R/donnees.R, code littéral, mode absent ou littéral (bloquee ou kleene) ; 29 codes ; tout code d'un site atteint par la trace ; 39 clés de sites littéraux, toutes au registre ou dans sans_refusable_v105",
              list(length(sites_v105), sum(is.na(codes_sites_v105)), all(modes_sites_v105 %in% c("bloquee", "kleene")),
                   length(unique(codes_sites_v105)),
                   setdiff(codes_sites_v105, vapply(executes_v105, `[[`, "", "code")),
                   length(cles_sites_v105), setdiff(cles_sites_v105, c(reg_v105$cle, sans_refusable_v105))),
              list(48L, 0L, TRUE, 29L, character(0), 39L, character(0)))
verifier_egal("#105, lot V, registre des règles V (ii) : clés exécutées qui lisent comme valeur une colonne refusable = registre (54 clés), mêmes colonnes (à tout arrêté ; à l'extraction seulement), mode unique égal au registre ; état après la conversion G3c (C-G3-1) : 54 clés en mode kleene (G1 33, G2a 5 : D02c assures, D06, D13, D10b, D11c ; G2b 3 : D10c, D10d, D14 ; G2c 2 : D11a, D11b ; G3a 1 : D12 ; G3b 5 : D07a et D07b sur rentes et dossiers, D10f ; G3c 3 : D07c sur rentes et dossiers, D08 ; #315 : dossier_rente_non_ouvert, G2 ; #116 : D03d, G2), aucune en mode bloquee ; les sites de D07b et de D07c, dont ceux sans `f`, en mode kleene",
              list(ecarts_v105(executes_v105, reg_v105), nrow(reg_v105),
                   as.vector(table(factor(paste(reg_v105$groupe, reg_v105$mode),
                                          levels = c("G1 kleene", "G2 kleene", "G2 bloquee", "G3 kleene", "G3 bloquee")))),
                   sort(unique(modes_sites_v105[codes_sites_v105 == "D07b"])), sort(unique(modes_sites_v105[codes_sites_v105 == "D07c"])),
                   sort(unique(modes_sites_v105))),
              list(aucun_v105, 54L, c(33L, 12L, 0L, 9L, 0L), "kleene", "kleene", "kleene"))
# le contrôle échoue sur un site non classé (registre privé d'une clé) et sur un mode différent
reg_moins <- reg_v105[reg_v105$cle != "D01b|prestations|NA", , drop = FALSE]
reg_mode <- reg_v105
reg_mode$mode[reg_mode$cle == "D12|evenements|type_evenement"] <- "bloquee"
reg_vue <- reg_v105
reg_vue$vue[reg_vue$cle == "D03b|assures|sexe"] <- "assures.date_naissance"
verifier_egal("#105, lot V, registre des règles V (iii) : clé retirée du registre : non classée ; mode du registre différent de celui de l'appel : écart de mode ; colonne lue pour la vue ajoutée à tort : écart de colonnes",
              list(ecarts_v105(executes_v105, reg_moins)$non_classees, ecarts_v105(executes_v105, reg_mode)$modes,
                   ecarts_v105(executes_v105, reg_vue)$colonnes),
              list("D01b|prestations|NA", "D12|evenements|type_evenement", "D03b|assures|sexe"))

section("donnees : auto-lecture d'une colonne refusée dans le mécanisme (#147, M809 ; spécification donnees, erratum 1.9.7, E-2 et E-16)")
# Option (a) de M809 : statu quo du code. Une règle de portée table, ou une règle V, qui lit sa
# propre colonne la lit dans le mécanisme : une cellule refusée pour sa valeur (`""` comprise) y
# est une valeur inconnue dans le domaine de la colonne, seule la cause change (E-16, (a) et (b)).
# Les tests verrouillent le recensement (E-16, (c)) et ses conséquences (critères C147-1 à C147-5,
# E-16, (e)).
# C147-1 : sites B dérivés du registre .regles_b() : portée effective table, colonne non NA, et
# colonne propre refusable pour sa valeur (contrôlée par une règle R de portée autre que table,
# comme .lectures_regle_b()). Liste classée : D10a sur prestations.type_prestation (site 23).
sites_auto_table_147 <- function(reg, por = ns$.portees_registre(d, reg)) {
  soi <- vapply(reg, function(k) paste(k$table, k$colonne, sep = "."), "")
  tr <- vapply(reg, `[[`, "", "traitement")
  refusables <- unique(soi[por != "table" & tr == "R"])
  cle <- vapply(reg, function(k) paste(k$code, k$table, k$colonne, sep = "|"), "")
  sort(unique(cle[por == "table" & !vapply(reg, function(k) is.na(k$colonne), NA) & soi %in% refusables]), method = "radix")
}
classes_147 <- c("D10a|prestations|type_prestation")
ecarts_147 <- function(reg, ...) {
  s <- sites_auto_table_147(reg, ...)
  list(non_classes = setdiff(s, classes_147), non_atteints = setdiff(classes_147, s))
}
liste_147 <- function(x) if (length(x)) paste(x, collapse = ", ") else "aucun"
e_147 <- ecarts_147(ns$.regles_b(d))
verifier(sprintf("#147, C147-1 : sites B de portée table qui lisent leur propre colonne, refusable pour sa valeur = {D10a prestations.type_prestation} ; non classés : %s ; non atteints : %s",
                 liste_147(e_147$non_classes), liste_147(e_147$non_atteints)),
         !length(e_147$non_classes) && !length(e_147$non_atteints))
# C147-5 : le contrôle de C147-1 détecte un site ajouté au registre (règle R de portée table sur
# evenements.motif, colonne refusable pour sa valeur)
reg_m_147 <- c(ns$.regles_b(d), list(list(code = "D10a", table = "evenements", colonne = "motif", lit = character(0), traitement = "R")))
verifier_egal("#147, C147-5 : le contrôle de C147-1 échoue sur un site ajouté au registre (D10a evenements.motif, non classé)",
              ecarts_147(reg_m_147), list(non_classes = "D10a|evenements|motif", non_atteints = character(0)))
# C147-2 : PR2 (dossier DO1, garantie deces) de type "", "zz" puis NA : la cellule inconnue est
# énumérée sur le domaine, le verdict de D10a y prend deux valeurs, la ligne est écartée ; refus de
# portée ligne de la cellule, aucun constat D10a ni refus de la table ; seule la cause change.
lig_147 <- function(v) {
  b <- base_ref
  b$prestations$type_prestation[2] <- v
  r <- cb(b)
  x <- r$controles_non_executes
  list(ne = x$cause[x$code == "D10a" & x$table == "prestations" & x$colonne %in% "type_prestation"],
       refus = paste(r$refus_tables$table, r$refus_tables$colonne, r$refus_tables$motif, r$refus_tables$portee,
                     r$refus_tables$identifiants),
       d10a = sum(r$controles$code == "D10a"), sans_cause = within(x, cause <- NULL))
}
w_147 <- lapply(list("", "zz", NA_character_), lig_147)
verifier_egal("#147, C147-2 : PR2 de type \"\", \"zz\", NA : ligne (D10a, prestations, type_prestation) de cause chaine_vide, hors_domaine, manquant_obligatoire ; seul refus, de portée ligne sur PR2, de même motif ; aucun constat D10a",
              lapply(w_147, `[`, c("ne", "refus", "d10a")),
              lapply(c("chaine_vide", "hors_domaine", "manquant_obligatoire"), function(m)
                list(ne = m, refus = paste("prestations type_prestation", m, "ligne PR2"), d10a = 0L)))
verifier("#147, C147-2 : controles_non_executes identique hors cause sous \"\", \"zz\" et NA",
         identical(w_147[[1]]$sans_cause, w_147[[2]]$sans_cause) && identical(w_147[[1]]$sans_cause, w_147[[3]]$sans_cause))
r_147 <- cb(base_ref)
verifier("#147, C147-2 : témoin, base de référence intacte sans ligne D10a dans controles_non_executes ni constat D10a",
         !any(r_147$controles_non_executes$code == "D10a") && !any(r_147$controles$code == "D10a"))
# C147-3 : sites V dérivés de la trace de .regle_vue() du registre des règles V (executes_v105 :
# base de référence à A0 et à A, sans et avec les déclarations qui exécutent D02c (âge), D07b,
# D07c et D14) : clés dont la colonne propre est une colonne refusable (dl_v105) lue comme valeur.
# 32 clés, dont les quatre de D02c, atteintes seulement sous les déclarations, et celle de D03d
# (#116), atteinte seulement sous une population injectée (appels_v105_d03d()) ; toutes en mode
# kleene, à l'appel comme au registre ; 8 de type character.
cle_appel_147 <- vapply(executes_v105, function(k) paste(k$code, k$table, k$colonne, sep = "|"), "")
auto_147 <- vapply(executes_v105, function(k) !is.na(k$colonne) && paste(k$table, k$colonne, sep = ".") %in% intersect(k$valeur, dl_v105), NA)
auto_v_147 <- sort(unique(cle_appel_147[auto_147]), method = "radix")
type_147 <- function(cle) {
  z <- strsplit(cle, "|", fixed = TRUE)[[1]]
  d$colonnes$type[d$colonnes$table == z[2] & d$colonnes$colonne == z[3]]
}
car_v_147 <- Filter(function(k) type_147(k) == "character", auto_v_147)
verifier_egal("#147, C147-3 : sites V qui lisent leur propre colonne, refusable pour sa valeur, comme valeur : 32 clés figées (D03d depuis #116), aucune en mode bloquee (appels et registre) ; 8 de type character",
              list(auto_v_147, sort(unique(vapply(executes_v105[auto_147], `[[`, "", "mode")), method = "radix"),
                   unique(reg_v105$mode[match(auto_v_147, reg_v105$cle)]), car_v_147),
              list(c("D02a|affiliations|date_fin", "D02a|ayants_droit_sante|fin_couverture", "D02a|contrats|date_debut_gestion",
                     "D02a|contrats|date_fin", "D02a|contrats|date_terme", "D02a|cotisations|fin_periode",
                     "D02a|evenements|date_effet", "D02a|famille|date_naissance", "D02a|garanties_souscrites|date_fin",
                     "D02a|prestations|fin_periode", "D02a|sinistres|date_declaration", "D02a|sinistres|date_instruction",
                     "D02a|sinistres|date_survenance", "D02c|assures|date_naissance", "D02c|ayants_droit_sante|date_naissance",
                     "D02c|designations|date_naissance", "D02c|famille|date_naissance", "D03a|assures|date_naissance",
                     "D03a|famille|date_naissance", "D03b|assures|sexe", "D03b|famille|sexe",
                     "D03c|affiliations|salaire_reference", "D03d|assures|situation_familiale", "D03e|evenements|categorie_invalidite",
                     "D03h|garanties_souscrites|taux_technique_tarif", "D05|evenements|motif", "D06|evenements|justificatif",
                     "D10e|beneficiaires|qualite", "D11a|sinistres|date_survenance", "D12|evenements|type_evenement",
                     "D13|sinistres|date_instruction", "somme_parts|beneficiaires|part"),
                   "kleene", "kleene",
                   c("D03b|assures|sexe", "D03b|famille|sexe", "D03d|assures|situation_familiale", "D03e|evenements|categorie_invalidite", "D05|evenements|motif",
                     "D06|evenements|justificatif", "D10e|beneficiaires|qualite", "D12|evenements|type_evenement")))
# C147-4 : pour chaque cellule de la base de référence d'une colonne propre character d'une clé de
# C147-3, et de prestations.type_prestation : bilans sous "" et sous "zz" identiques, hors la cause
# (controles_non_executes ; cause d'une composante de l'enjeu empêchée, #122, seule cellule
# refusée de la base) et hors le refus de la cellule (ligne de controles et de refus_tables, motif
# des lignes d'enjeu de ce refus).
norm_147 <- function(r, t, c) {
  cel <- function(x, champ) x$table == t & x$colonne %in% c & x[[champ]] %in% c("chaine_vide", "hors_domaine")
  r$controles_non_executes$cause <- NULL
  r$controles <- r$controles[!cel(r$controles, "code"), , drop = FALSE]
  r$refus_tables <- r$refus_tables[!cel(r$refus_tables, "motif"), , drop = FALSE]
  rownames(r$controles) <- rownames(r$refus_tables) <- NULL
  r$enjeu$motif[cel(r$enjeu, "motif")] <- "refus_cellule"
  r$enjeu$cause[r$enjeu$cause %in% c("chaine_vide", "hors_domaine")] <- "cause_cellule"
  r
}
cols_147 <- unique(c(sub("^[^|]*\\|", "", car_v_147), "prestations|type_prestation"))
c4_147 <- local({
  n <- 0L
  ecarts <- character(0)
  for (tc in cols_147) {
    z <- strsplit(tc, "|", fixed = TRUE)[[1]]
    for (i in seq_len(nrow(base_ref[[z[1]]]))) {
      b1 <- base_ref
      b1[[z[1]]][[z[2]]][i] <- ""
      b2 <- base_ref
      b2[[z[1]]][[z[2]]][i] <- "zz"
      n <- n + 1L
      if (!identical(norm_147(cb(b1), z[1], z[2]), norm_147(cb(b2), z[1], z[2]))) ecarts <- c(ecarts, paste(tc, i))
    }
  }
  list(n, ecarts)
})
# (#116 : assures.situation_familiale, deux cellules ; D03d, sans population hors orchestration, n'y
# est pas exécuté : son invariance sous "" et "zz" est vérifiée par population injectée, section D03d)
verifier_egal("#147, C147-4 : 33 cellules (assures.sexe, assures.situation_familiale, famille.sexe, evenements.categorie_invalidite, motif, justificatif et type_evenement, beneficiaires.qualite, prestations.type_prestation) : bilans sous \"\" et \"zz\" identiques hors cause et hors refus de la cellule",
              c4_147, list(33L, character(0)))
# D03b (défaut « manquant ») sur un sexe "" : verdict faux déterminé, sans ligne écartée ni
# constat (E-16, (b) ; le domaine ne contient pas le manquant)
d03b_147 <- unlist(lapply(list(c("assures", "1"), c("assures", "2"), c("famille", "1")), function(z) {
  b <- base_ref
  b[[z[1]]]$sexe[as.integer(z[2])] <- ""
  r <- cb(b)
  c(sum(r$controles_non_executes$code == "D03b"), sum(r$controles$code == "D03b"))
}))
verifier_egal("#147, C147-4 : D03b sur un sexe \"\" (assures, deux lignes ; famille) : ni ligne écartée ni constat",
              d03b_147, rep(0L, 6L))

section("donnees : règles V de G1 en logique de Kleene sous un refus de valeur (#105, lot V, G1 ; spécification `donnees`, erratum `1.9.7`, E-1 ; M808)")
# Conversion G1 : 33 clés (registre_v105, groupe G1) en mode kleene. Chaque cas plante une
# valeur refusée (hors bornes D02c, hors domaine, D09, manquant obligatoire) et lit la clé
# convertie : identifiants de sa ligne de controles et causes de ses lignes de
# controles_non_executes (D02c, âge : la clé de controles est aussi celle du refus de la date,
# seule la ligne non exécutée, colonne NA, est lue). Avant (ce3b94d) : la règle est bloquée, une
# ligne de controles_non_executes de cause le motif du refus et aucune détection.
g1_v105 <- function(b, code, table, arrete = A0, ...) {
  r <- cb(b, arrete, ...)
  list(det = unique(ligne(r$controles, code, table)$identifiants), ne = ligne(r$controles_non_executes, code, table)$cause)
}
rien_v105 <- list(det = character(0), ne = character(0))
emplois_g1 <- names(ns$.EMPLOIS_D02C)
decl_g1 <- function(maxi) list(seuils = list(d02c_age_min = as.list(stats::setNames(rep(0, length(emplois_g1)), emplois_g1)),
                                             d02c_age_max = as.list(stats::setNames(rep(maxi, length(emplois_g1)), emplois_g1))))
conv_g1 <- list(age = "revolu")
af2_v105 <- function(b) { x <- rbind(b$affiliations, b$affiliations); x$id_affiliation[2L] <- "AF2"; x }
# (1) présence seule, colonne obligatoire : la valeur refusée non vide est présente, verdict
# déterminé (ni détectée, ni écartée) ; le défaut planté sur une autre ligne est détecté. D03b sur
# une chaîne vide : chaine_vide reste dans refus_tables (E-2), D03b ne détecte ni n'écarte rien.
r_cv <- cb(avec(function(b) { b$assures$sexe[1L] <- ""; b }), A0)
verifier_egal("#105, G1 (1) : D03a, D03b, D03c, D03f cotisations : valeur refusée non vide d'une colonne obligatoire, ni détectée ni écartée ; défaut planté détecté ; D03b sur sexe \"\" : chaine_vide dans refus_tables, rien pour D03b",
              list(g1_v105(avec(function(b) { b$assures$date_naissance <- D(c("1850-01-01", NA)); b }), "D03a", "assures"),
                   g1_v105(avec(function(b) { b$assures$sexe <- c("X", NA); b }), "D03b", "assures"),
                   g1_v105(avec(function(b) { b$affiliations <- af2_v105(b); b$affiliations$salaire_reference <- c(-5, NA); b }),
                           "D03c", "affiliations"),
                   g1_v105(avec(function(b) { b$cotisations$debut_periode[1L] <- D("1850-01-01"); b$cotisations$fin_periode[2L] <- NA; b }),
                           "D03f", "cotisations", A),
                   with(r_cv$refus_tables, paste(table, colonne, motif, identifiants)),
                   list(det = unique(ligne(r_cv$controles, "D03b", "assures")$identifiants),
                        ne = ligne(r_cv$controles_non_executes, "D03b", "assures")$cause)),
              list(detecte_v105("AS2"), detecte_v105("AS2"), detecte_v105("AF2"), detecte_v105("CO2"),
                   "assures sexe chaine_vide AS1", rien_v105))
# (2) colonne facultative (absence possible) ou modalité qui décide : ligne écartée, cause = motif ;
# le défaut planté sur une autre ligne est détecté (EV7 : entrée en invalidité sans catégorie ;
# PR3 : arrérage sans fin de période ; GS4 : décès d'un contrat individuel sans taux)
ev7_v105 <- function(b, type, effet, ligne = 4L) {
  x <- b$evenements[ligne, ]
  x$id_evenement <- "EV7"; x$type_evenement <- type; x$date_effet <- D(effet); x$montant <- NA
  x$motif <- NA_character_; x$justificatif <- NA_character_
  rbind(b$evenements, x)
}
verifier_egal("#105, G1 (2) : D03e (type d'événement hors domaine, catégorie absente), D03f prestations (début de période D02c), D03h (taux hors domaine d'une rente d'éducation) : ligne écartée, cause = motif du refus ; défaut planté détecté (EV7, PR3, GS4)",
              list(g1_v105(avec(function(b) { b$evenements <- ev7_v105(b, "entree_invalidite", "2024-08-01", 3L)
                                              b$evenements$type_evenement[1L] <- "zzz"; b }), "D03e", "evenements"),
                   g1_v105(avec(function(b) { b$prestations$debut_periode[1L] <- D("1850-01-01"); b$prestations$fin_periode[3L] <- NA; b }),
                           "D03f", "prestations"),
                   g1_v105(avec(function(b) { b$garanties_souscrites$taux_technique_tarif[3:4] <- c(-1, NA); b }), "D03h",
                           "garanties_souscrites")),
              list(ecarte_v105("hors_domaine", "EV7"), ecarte_v105("D02c", "PR3"), ecarte_v105("hors_domaine", "GS4")))
# (3) D05 : motif manquant (manquant_obligatoire) d'une sortie d'un sinistre payé : faux
# déterminé ; motif hors domaine d'une sortie d'un sinistre sans prestation : écartée
verifier_egal("#105, G1 (3) : D05, motif manquant_obligatoire sur un sinistre payé : faux déterminé ; motif hors_domaine sur une sortie non payée : écartée, cause hors_domaine",
              list(g1_v105(avec(function(b) { b$evenements$motif[3L] <- NA; b }), "D05", "evenements"),
                   g1_v105(avec(function(b) { b$prestations <- b$prestations[2:3, ]; b$evenements$motif[3L] <- "zzz"; b }), "D05",
                           "evenements")),
              list(rien_v105, ecarte_v105("hors_domaine")))
# (4) D02a monotone : début de période refusé (D02c) face à une fin connue : ordre possible,
# inconnu ; fin refusée face à un début au 1901-01-01 (borne basse de la plage) : jamais après,
# déterminé
verifier_egal("#105, G1 (4) : D02a prestations, début refusé face à une fin connue : écartée (D02c) ; fin refusée face au début 1901-01-01 : déterminé, rien",
              list(g1_v105(avec(function(b) { b$prestations$debut_periode[1L] <- D("1850-01-01"); b }), "D02a", "prestations"),
                   g1_v105(avec(function(b) { b$prestations$debut_periode[1L] <- D("1901-01-01"); b$prestations$fin_periode[1L] <- D("1850-01-01"); b }),
                           "D02a", "prestations")),
              list(ecarte_v105("D02c"), rien_v105))
# (5) D02a evenements, non monotone : survenance de SI2 refusée, EV1 (entrée en incapacité) :
# égalité possible, inconnu (non vrai) ; EV3 en mise à jour d'effet refusé (à l'extraction) :
# inconnu. Oracle : énumération dense (chaque jour de la plage) du verdict sur la date inconnue.
oracle_ev <- function(type, effet, surv, extraction) {
  premier <- type %in% c("entree_incapacite", "entree_invalidite") & effet != surv
  maj <- type %in% "mise_a_jour" & (effet < surv | effet > extraction)
  premier | maj
}
plage_dense <- function(fin) seq(as.numeric(D("1901-01-01")), as.numeric(fin))
o5a <- unique(oracle_ev("entree_incapacite", as.numeric(D("2024-03-01")), plage_dense(A), as.numeric(A)))
o5b <- unique(oracle_ev("mise_a_jour", plage_dense(A), as.numeric(D("2024-03-01")), as.numeric(A)))
verifier_egal("#105, G1 (5) : D02a evenements non monotone, survenance refusée (entrée en incapacité) et effet refusé (mise à jour) : écartée, cause D02c, comme l'oracle (verdict non constant sur la plage) ; EV7, mise à jour de SI1 avant sa survenance, détectée",
              list(g1_v105(avec(function(b) { b$evenements <- ev7_v105(b, "mise_a_jour", "2020-01-01")
                                              b$sinistres$date_survenance[2L] <- D("1850-01-01"); b }), "D02a", "evenements"),
                   g1_v105(avec(function(b) { b$evenements$type_evenement[3L] <- "mise_a_jour"; b$evenements$motif[3L] <- NA
                                              b$evenements$justificatif[3L] <- NA; b$evenements$date_effet[3L] <- D("1850-01-01"); b }),
                           "D02a", "evenements", A),
                   sort(o5a), sort(o5b)),
              list(ecarte_v105("D02c", "EV7"), ecarte_v105("D02c"), c(FALSE, TRUE), c(FALSE, TRUE)))
# (6) D02c (âge) famille, designations, ayants_droit_sante, borne haute 100 ans : naissance
# refusée, inconnu ; survenance de référence refusée (naissance 1920), inconnu ; borne haute
# 120 ans : âge au plus 115 ans, mais une naissance postérieure à la référence (2016-01-01) rend
# l'âge non défini, troisième issue (R-G1-2 d'`actuary`, option (a), appliquée à titre
# provisoire) : inconnu, cause D02c (avant l'option (a) : faux déterminé, rien). Issues
# comparées à l'oracle dense (vrai, faux, indéfini)
issue_age <- function(n, r, conv, mini, maxi) {
  a <- ns$calculer_age(structure(as.numeric(n), class = "Date"), structure(as.numeric(r), class = "Date"), conv)
  ifelse(!is.na(n) & !is.na(r) & is.na(a), "indefini", ifelse(!is.na(a) & (a < mini | a > maxi), "vrai", "faux"))
}
verdict_issues <- function(o) {
  u <- unique(o)
  if (identical(u, "vrai")) TRUE else if (all(u == "faux") || identical(u, "indefini")) FALSE else NA
}
oracle_age <- function(naissance, ref, maxi) sort(unique(issue_age(naissance, ref, "revolu", 0, maxi)))
# défaut planté sur une seconde ligne (née le 1905-01-01 : plus de 100 ans à la référence),
# détecté : la règle s'exécute (sur ce3b94d, bloquée, seule la ligne du refus de la date est dans
# controles)
deux_v105 <- function(t, id, cle) avec(function(b) {
  x <- b[[t]][c(1L, 1L), ]
  x[[cle]][2L] <- id
  x$date_naissance <- D(c("1850-01-01", "1905-01-01"))
  b[[t]] <- x
  b
})
verifier_egal("#105, G1 (6) : D02c famille, designations, ayants_droit_sante : naissance refusée, inconnu (cause D02c) sous la borne 100 ; survenance refusée, inconnu ; designations sous la borne 120 : âge non défini possible, inconnu (option (a)) ; oracles denses",
              list(g1_v105(deux_v105("famille", "ME2", "id_membre"), "D02c", "famille", A0, decl_g1(100), conv_g1),
                   g1_v105(deux_v105("designations", "DS2", "id_designation"), "D02c", "designations", A0, decl_g1(100), conv_g1),
                   g1_v105(deux_v105("ayants_droit_sante", "AY2", "id_ayant_droit"), "D02c", "ayants_droit_sante", A0, decl_g1(100),
                           conv_g1),
                   g1_v105(avec(function(b) { b$sinistres$date_survenance[1L] <- D("1850-01-01"); b$famille$date_naissance[1L] <- D("1920-01-01"); b }),
                           "D02c", "famille", A0, decl_g1(100), conv_g1)$ne,
                   g1_v105(avec(function(b) { b$designations$date_naissance[1L] <- D("1850-01-01"); b }), "D02c", "designations", A0,
                           decl_g1(120), conv_g1)$ne,
                   oracle_age(plage_dense(A), as.numeric(D("2016-01-01")), 100),
                   oracle_age(plage_dense(A), as.numeric(D("2016-01-01")), 120),
                   oracle_age(as.numeric(D("1920-01-01")), plage_dense(A), 100)),
              list(ecarte_v105("D02c", c("ME1|2025-02-01", "ME2|2025-02-01")), ecarte_v105("D02c", c("DS1", "DS2")),
                   ecarte_v105("D02c", c("AY1", "AY2")), "D02c", "D02c",
                   c("faux", "indefini", "vrai"), c("faux", "indefini"), c("faux", "indefini", "vrai")))
# (6 bis) issue indéfinie déterminée (Q-a d'`actuary`, à titre provisoire) : par appel direct de
# .verdict3_indefini(), naissance inconnue de domaine {10, 20} après une référence 5 : toute
# affectation indéfinie, verdict faux, indefini_certain vrai (chemin non atteint par une base :
# une date connue est dans sa plage) ; ligne connue d'âge non défini (ME1 née le 2025-06-01,
# survenance de SI1 au 2025-01-10), cas pendant : rangée age_non_defini, aucune détection, comme
# sur ce3b94d
e_qa <- list(n = list(tc = "t.n", valeurs = 0, inconnu = TRUE, index = NULL, domaine = c(10, 20)),
             r = list(tc = "t.r", valeurs = 5, inconnu = FALSE, index = NULL, domaine = NULL))
v_qa <- ns$.verdict3_indefini(e_qa, function(v) ifelse(v$n > v$r, "indefini", "faux"))
verifier_egal("#105, G1 (6 bis) : issue toujours indéfinie sur une ligne qui lit une inconnue : verdict faux, indefini_certain vrai ; ligne connue d'âge non défini : rangée age_non_defini, aucune détection",
              list(as.vector(v_qa), attr(v_qa, "indefini_certain"),
                   g1_v105(avec(function(b) { b$famille$date_naissance[1L] <- D("2025-06-01"); b }), "D02c", "famille", A, decl_g1(100),
                           conv_g1)),
              list(FALSE, TRUE, ecarte_v105(ns$.CAUSE_AGE_NON_DEFINI)))
# (7) D01b, cinq cas sur prestations (PR4, PR5 : copies du contenu de PR1, saisies après)
copie_pr1 <- function(b, id, saisie, montant = NULL) {
  x <- b$prestations[rep(1L, length(id)), ]
  x$id_prestation <- id
  x$date_saisie <- D(saisie)
  if (!is.null(montant)) x$montant <- montant
  rbind(b$prestations, x)
}
verifier_egal("#105, G1 (7) : D01b, (a) montant D09 de PR4, reste égal à PR1 antérieure : écartée, D09 ; (b) montant D09 de PR1 sans correspondance : déterminé (J3, J4) ; (c) date de saisie refusée entre deux contenus égaux (à l'extraction) : inconnu ; (d) montants refusés sur les deux lignes : inconnu ; (e) deux prédécesseurs possibles (PR1, PR4 copie détectée) de PR5 de montant refusé : PR4 détectée, PR5 écartée",
              list(g1_v105(avec(function(b) { b$prestations <- copie_pr1(b, "PR4", "2024-07-02", -1240); b }), "D01b", "prestations"),
                   g1_v105(avec(function(b) { b$prestations$montant[1L] <- -1240; b }), "D01b", "prestations"),
                   g1_v105(avec(function(b) { b$prestations <- copie_pr1(b, "PR4", "1850-01-01"); b }), "D01b", "prestations", A),
                   g1_v105(avec(function(b) { b$prestations <- copie_pr1(b, "PR4", "2024-07-02", -7); b$prestations$montant[1L] <- -5; b }),
                           "D01b", "prestations"),
                   g1_v105(avec(function(b) { b$prestations <- copie_pr1(b, c("PR4", "PR5"), c("2024-07-02", "2024-07-03"), c(1240, -1240)); b }),
                           "D01b", "prestations")),
              list(ecarte_v105("D09"), rien_v105, ecarte_v105("D02c"), ecarte_v105("D09"), ecarte_v105("D09", "PR4")))
# (8) somme_parts sur DO1 (BE1 à BE3, membre ME1) ; tolérance [a, b] autour de 1
be_v105 <- function(b, parts, saisie = NULL) {
  x <- b$beneficiaires[rep(1L, length(parts)), ]
  x$id_beneficiaire <- paste0("BE", seq_along(parts))
  x$part <- parts
  if (!is.null(saisie)) x$date_saisie <- saisie
  x
}
haut_v105 <- 1 + ns$.TOLERANCE_PARTS
verifier_egal("#105, G1 (8) : somme_parts, part 1,5 hors domaine et V = 1,5 ≥ b : détectée ; V = 0,5 < b : écartée ; V = b exactement : détectée ; part manquant_obligatoire, V = 1 : écartée ; part refusée et bénéficiaire non déterminé (D03g) : écartée, cause hors_domaine (rang 3 avant declaration_absente)",
              list(g1_v105(avec(function(b) { b$beneficiaires <- be_v105(b, c(1, 1.5, 0.5)); b }), "somme_parts", "beneficiaires"),
                   g1_v105(avec(function(b) { b$beneficiaires <- be_v105(b, c(0.5, 1.5)); b }), "somme_parts", "beneficiaires"),
                   0.5 + (0.5 + ns$.TOLERANCE_PARTS) == haut_v105,
                   g1_v105(avec(function(b) { b$beneficiaires <- be_v105(b, c(0.5, 0.5 + ns$.TOLERANCE_PARTS, 1.5)); b }), "somme_parts",
                           "beneficiaires"),
                   g1_v105(avec(function(b) { b$beneficiaires <- be_v105(b, c(1, NA)); b }), "somme_parts", "beneficiaires"),
                   g1_v105(avec(function(b) { b$beneficiaires <- be_v105(b, c(0.5, 1.5, 0.3), D(c("2025-02-02", "2025-02-02", NA))); b }),
                           "somme_parts", "beneficiaires")),
              list(detecte_v105("BE1;BE2;BE3"), ecarte_v105("hors_domaine"), TRUE, detecte_v105("BE1;BE2;BE3"),
                   ecarte_v105("manquant_obligatoire"), ecarte_v105("hors_domaine")))
# (9) D10e : qualité refusée sur un dossier incapacité (aucune qualité compatible) : vrai
# déterminé, détection nouvelle (X) ; sur un dossier de rente d'éducation (une seule qualité
# compatible) : inconnu ; sur un dossier décès : toute modalité du domaine est compatible, faux
# déterminé (le domaine de la qualité est la liste de .QUALITES_COMPATIBLES$deces)
qualite_v105 <- function(dossier) avec(function(b) {
  b$beneficiaires <- be_v105(b, c(1, 1))
  b$beneficiaires$id_dossier[2L] <- dossier
  b$beneficiaires$qualite[2L] <- "zzz"
  if (dossier == "DO1") b$beneficiaires$part <- c(0.5, 0.5)
  b
})
verifier_egal("#105, G1 (9) : D10e, qualité hors domaine sur un dossier incapacité (DO3) : détectée ; rente d'éducation (DO2) : écartée, hors_domaine ; décès (DO1) : faux déterminé",
              list(g1_v105(qualite_v105("DO3"), "D10e", "beneficiaires"), g1_v105(qualite_v105("DO2"), "D10e", "beneficiaires"),
                   g1_v105(qualite_v105("DO1"), "D10e", "beneficiaires"),
                   ns$.domaine3(ctx_v105(base_ref, A0), "beneficiaires", "qualite")),
              list(detecte_v105("BE2"), ecarte_v105("hors_domaine"), rien_v105, ns$.QUALITES_COMPATIBLES$deces))
# (10) D03h : nature du contrat joint refusée (CT1, hors domaine) pour GS1 (décès, maintien
# FALSE, taux absent) : individuel possible, inconnu ; clé de contrat en double aux natures
# divergentes : refus de portée table de contrats (D01a), la règle est bloquée avant son verdict
# (cause de portée table), comme avant (chemin D01a de l'entrée non atteint, #169)
r_d01a <- cb(avec(function(b) { x <- rbind(b$contrats, b$contrats[1L, ]); x$nature_contrat[3L] <- "individuel"; b$contrats <- x; b }), A0)
verifier_egal("#105, G1 (10) : D03h, nature refusée dans le contrat joint : écartée, hors_domaine ; GS4 (contrat individuel, taux absent) détectée ; contrat en double : D01a dans refus_tables, D03h bloquée (une ligne de controles_non_executes, aucune détection)",
              list(g1_v105(avec(function(b) { b$contrats$nature_contrat[1L] <- "zzz"; b$garanties_souscrites$taux_technique_tarif[4L] <- NA; b }),
                           "D03h", "garanties_souscrites"),
                   "contrats id_contrat D01a" %in% with(r_d01a$refus_tables, paste(table, colonne, motif)),
                   nrow(ligne(r_d01a$controles_non_executes, "D03h", "garanties_souscrites")),
                   nrow(ligne(r_d01a$controles, "D03h", "garanties_souscrites"))),
              list(ecarte_v105("hors_domaine", "GS4"), TRUE, 1L, 0L))
# (11) garde R4 : chaque règle de G1 exécutée en mode kleene rend index_pertinent (trace de
# .regle_vue() et du verdict de .verdict_vue(), base de référence à A0 et à A, avec les
# déclarations de D02c) ; aucune erreur interne
.GlobalEnv$.r4_v105 <- character(0)
suppressMessages(trace(".regle_vue", where = ns, print = FALSE, tracer = quote(
  if (identical(mode, "kleene") && !is.null(f)) {
    f0 <- f
    f <- function() {
      r <- f0()
      .GlobalEnv$.r4_v105 <- c(.GlobalEnv$.r4_v105, paste(code, table, colonne, !is.null(attr(r, "index_pertinent")), sep = "|"))
      r
    }
  })))
invisible(cb(base_ref, A0, decl_g1(120), conv_g1)); invisible(cb(base_ref, A, decl_g1(120), conv_g1))
suppressMessages(untrace(".regle_vue", where = ns))
cles_r4 <- unique(.GlobalEnv$.r4_v105)
rm(".r4_v105", envir = .GlobalEnv)
# (D14, sans version double_effet dans base_ref ni conventions$limite_age, n'est pas exécutée ici :
# sa garde R4 est exercée par la section G2b, où une règle en mode kleene sans index_pertinent est
# une erreur interne ; D07b, sans seuils$d07b_mois, et D07c, sans conventions$limite_age, ne passent
# ici que par leur site sans `f` : leurs branches déclarées sont exercées par les sections G3b et G3c ;
# D03d, sans population hors orchestration, n'est pas exécutée : sa garde R4 est exercée par la
# section D03d, population injectée)
verifier_egal("#105, G1 (11) : garde R4, les clés exécutées en mode kleene (54 depuis #116 ; D14, D03d et les branches déclarées de D07b et de D07c non exécutées sur base_ref) rendent index_pertinent",
              list(sort(unique(sub("\\|[^|]*$", "", cles_r4)), method = "radix"), all(endsWith(cles_r4, "|TRUE"))),
              list(sort(setdiff(reg_v105$cle[reg_v105$mode == "kleene"], c("D14|sinistres|NA", "D07b|rentes|NA", "D07b|dossiers|NA",
                                                                         "D07c|rentes|NA", "D07c|dossiers|NA",
                                                                         "D03d|assures|situation_familiale")),
                        method = "radix"), TRUE))
# (12) arrêté égal à l'extraction : date de saisie de SI1 refusée (date de visibilité de
# sinistres, lue comme valeur par D01b à tout arrêté) : D01b sur sinistres s'exécute, sans ligne
# de controles_non_executes (avant : bloquée, D02c) ; D02a sur sinistres ne la lit pas (aucune
# colonne de vue n'est lue comme valeur à l'extraction par les règles de G1, ctx$lit_vue n'étant
# rempli qu'à un arrêté antérieur) : inchangée, rien
verifier_egal("#105, G1 (12) : à l'extraction, date de saisie de SI1 refusée : D01b sinistres exécutée, rien d'écarté ; D02a sinistres, rien",
              list(g1_v105(avec(function(b) { b$sinistres$date_saisie[1L] <- D("1850-01-01"); b }), "D01b", "sinistres", A),
                   g1_v105(avec(function(b) { b$sinistres$date_saisie[1L] <- D("1850-01-01"); b }), "D02a", "sinistres", A)),
              list(rien_v105, rien_v105))
# (12 bis) partie de ligne non déterminée (constat majeur de l'audit de G1) : à A0, instruction de
# SI1 refusée (D02c, avant ou après la plage), partie non déterminée : D02a sur
# sinistres.date_instruction écarte SI1, cause D02c (le masque de la vue la rendait fausse
# déterminée) ; SI2, instruction connue avant sa déclaration, détectée (avant G1 : règle bloquée)
instruction_v105 <- function(x) avec(function(b) { b$sinistres$date_instruction <- D(c(x, "2024-03-04")); b })
verifier_egal("#105, G1 (12 bis) : à A0, instruction de SI1 refusée (1850-01-01, 2090-01-01), partie non déterminée : D02a sinistres écarte SI1 (D02c), détecte SI2",
              lapply(c("1850-01-01", "2090-01-01"), function(x) g1_v105(instruction_v105(x), "D02a", "sinistres")),
              rep(list(ecarte_v105("D02c", "SI2")), 2L))
# (13) famille : (i) deux versions de ME1 (sinistre SI2, lien conjoint), la seconde sans date de
# saisie (non déterminée, D03g) et de naissance refusée : la version visible prend le verdict
# inconnu de la candidate ; cause D02c (naissance refusée, rang 3, avant declaration_absente) ;
# (ii) cas couplé : deux lignes qui lisent la même cellule inconnue (même ligne jointe) et le
# même verdict : choix de version non pertinent (évaluation jointe) ; lignes jointes distinctes :
# pertinent
famille2_v105 <- avec(function(b) {
  f <- b$famille[c(1L, 1L), ]
  f$id_sinistre <- "SI2"
  f$lien <- "conjoint"
  f$situation <- NA_character_
  f$date_saisie <- D(c("2024-04-01", NA))
  f$date_naissance[2L] <- D("1850-01-01")
  b$famille <- f
  b
})
couple <- function(index_s) {
  e <- list(s = list(tc = "sinistres.date_survenance", valeurs = c(0, 0), inconnu = c(TRUE, TRUE), index = index_s,
                     domaine = c(5, 15)))
  ns$.choix_pertinent3(attr(ns$.verdict3(e, function(v) v$s > 10), "noyau3"), 1L, 2L)
}
verifier_egal("#105, G1 (13) : famille, (i) candidate non déterminée de naissance refusée : D02a écartée, cause D02c ; (ii) évaluation jointe : cellule partagée et même verdict, choix non pertinent ; cellules distinctes, NA (règle des lignes indépendantes)",
              list(g1_v105(famille2_v105, "D02a", "famille"), couple(c(1L, 1L)), couple(c(1L, 2L))),
              list(ecarte_v105("D02c"), FALSE, NA))
# (14) invariance à la valeur brute, pilotée par le registre : pour chaque colonne refusable lue
# comme valeur par une clé de G1 (ligne 1 de sa table), deux valeurs refusées différentes de
# même motif donnent les mêmes constats, lignes non exécutées, déclarations requises et lignes de
# visibilité non déterminée, à A0 et à A
valeurs_refusees <- function(table, colonne) {
  col <- d$colonnes[d$colonnes$table == table & d$colonnes$colonne == colonne, ]
  # dates de part et d'autre de la plage (1850, 2090) ; colonne à futur admis (plage jusqu'au
  # 9999-12-30) : deux dates avant la plage
  if (col$type == "Date") return(if (col$futur_admis == "TRUE") list(D("1850-01-01"), D("1870-06-15")) else list(D("1850-01-01"), D("2090-01-01")))
  if (col$type == "character" && nzchar(col$modalites)) return(list("zz1", "zz2"))
  if (colonne == "part") return(list(1.5, 2.5))
  if (col$type == "numeric") return(list(-1, -2))
  NULL
}
cols_g1 <- sort(unique(unlist(strsplit(reg_v105$colonnes[reg_v105$mode == "kleene"], " ", fixed = TRUE))), method = "radix")
inv_v105 <- unlist(lapply(cols_g1, function(tc) {
  m <- strsplit(tc, ".", fixed = TRUE)[[1L]]
  v <- valeurs_refusees(m[1L], m[2L])
  if (is.null(v) || NROW(base_ref[[m[1L]]]) == 0L) return(paste(tc, "non teste"))
  vapply(list(A0, A), function(a) {
    rs <- lapply(v, function(x) cb(avec(function(b) { b[[m[1L]]][[m[2L]]][1L] <- x; b }), a))
    refuse <- all(vapply(rs, function(r) any(r$refus_tables$table == m[1L] & r$refus_tables$colonne %in% m[2L]), NA))
    extraire <- function(r) list(r$controles, r$controles_non_executes, r$declarations_requises, r$vue$visibilite_non_determinee,
                                 r$refus_tables)
    same <- identical(extraire(rs[[1L]]), extraire(rs[[2L]]))
    paste(tc, if (!refuse) "non refusee" else if (same) "identique" else "DIFFERENT")
  }, "")
}))
# (colonne logique, maintien_deces et prolongation_handicap : deux valeurs refusées distinctes de
# même type n'existent pas ; collège de garanties_souscrites, code opaque sans modalités : non
# couvert par valeurs_refusees())
verifier_egal("#105, G1 (14) : invariance à la valeur brute : chaque colonne refusable des clés en mode kleene (G1, G2a, G2b, G2c et G3a, dossier_rente_non_ouvert depuis #315, D03d depuis #116, hors colonne logique et collège opaque) refusée sous les deux valeurs, bilan identique, à A0 et à A",
              # G2a : colonnes de D02c assures, D06, D13, D10b, D11c ajoutées par le registre (affiliations.date_debut) ;
              # G2b : D10c, D10d, D14 (famille.date_deces, garanties_souscrites.conjoint_vise, parametres.valeur) ;
              # G3a : D12, aucune colonne nouvelle (ses colonnes refusables sont déjà lues par G1 ; cas propres à
              # D12 : section D12, C-G3-6) ; #315 : dossier_rente_non_ouvert (G2),
              # garanties_souscrites.type_rente_conjoint, à A0 et à A ; #116 : D03d (G2), assures.situation_familiale
              # et assures.date_situation_familiale, à A0 et à A (D03d non exécuté hors orchestration : invariance
              # sous population injectée, section D03d)
              list(sum(endsWith(inv_v105, " identique")), inv_v105[!endsWith(inv_v105, " identique")]),
              list(112L,c("garanties_souscrites.college non teste", "garanties_souscrites.maintien_deces non teste",
                           "garanties_souscrites.prolongation_handicap non teste")))
# (a) fin_partie (D02a, x > y, partie de ligne) sur une plage abstraite de 1 à 40 jours
sim_a <- avec_graine_v105({
  vapply(seq_len(300L), function(k) {
    deb_u <- runif(1L) < 0.5; fin_u <- runif(1L) < 0.5; con_u <- runif(1L) < 0.3
    deb <- sample.int(40L, 1L); fin <- if (runif(1L) < 0.2) NA else sample.int(40L, 1L); con <- runif(1L) < 0.7
    e <- list(debut = list(tc = "t.debut", valeurs = deb, inconnu = deb_u, index = NULL, domaine = c(1, 40)),
              fin = list(tc = "t.date_fin", valeurs = fin, inconnu = fin_u, index = NULL, domaine = c(1, 40, NA)),
              connue = list(tc = "t.date_saisie_fin", valeurs = con, inconnu = con_u, index = NULL, domaine = c(TRUE, FALSE)))
    g <- function(v) !is.na(v$debut) & !is.na(ifelse(v$connue, v$fin, NA)) & v$debut > ifelse(v$connue, v$fin, NA)
    noyau <- as.vector(ns$.verdict3(e, g))
    grille <- expand.grid(debut = if (deb_u) 1:40 else deb, fin = if (fin_u) c(1:40, NA) else fin, connue = if (con_u) c(TRUE, FALSE) else con)
    o <- verdict_v105(g(as.list(grille)) %in% TRUE)
    identical(noyau, o)
  }, NA)
})
# (b) D02c : âge hors de [mini, maxi] sous une convention tirée, naissance ou référence inconnue,
# trois issues (vrai, faux, âge non défini ; option (a)). Une date inconnue : oracle quotidien,
# exact. Deux dates inconnues : oracle exact par l'argument du bord (l'issue est monotone en
# chaque date, l'âge non défini étant le demi-plan naissance > référence : les issues atteintes
# sur le rectangle des plages le sont sur ses quatre bords), énumération quotidienne des quatre
# bords ; inclusion dans la grille de 61 jours gardée. L'argument du bord est vérifié à part,
# en (b2), par énumération quotidienne complète d'un petit rectangle (constat).
plage_n <- as.numeric(D(c("1901-01-01", "2026-12-31")))
noyau_age <- function(conv, mini, maxi, pn_plage, pr_plage, n0, r0, nu, ru) {
  pn <- if (nu) ns$.points_age3(conv, mini, maxi, pn_plage, if (ru) pr_plage else r0)
  pr <- if (ru) ns$.points_age3(conv, mini, maxi, pr_plage, if (nu) pn_plage else n0, ref = TRUE)
  dom <- function(p, plage) unique(c(plage, p[p >= plage[1L] & p <= plage[2L]]))
  e <- list(n = list(tc = "t.n", valeurs = n0, inconnu = nu, index = NULL, domaine = pn_plage, domaines = if (nu) list(dom(pn, pn_plage))),
            r = list(tc = "t.r", valeurs = r0, inconnu = ru, index = NULL, domaine = pr_plage, domaines = if (ru) list(dom(pr, pr_plage))))
  as.vector(ns$.verdict3_indefini(e, function(v) issue_age(v$n, v$r, conv, mini, maxi)))
}
bords <- function(pn_plage, pr_plage) {
  jn <- pn_plage[1L]:pn_plage[2L]; jr <- pr_plage[1L]:pr_plage[2L]
  list(n = c(jn, jn, rep(pn_plage, each = length(jr))), r = c(rep(pr_plage, each = length(jn)), jr, jr))
}
sim_b <- avec_graine_v105({
  vapply(seq_len(60L), function(k) {
    conv <- sample(ns$CONVENTIONS_AGE, 1L); mini <- sample(0:30, 1L); maxi <- sample(60:120, 1L)
    cas <- sample(c("naissance", "ref", "deux"), 1L, prob = c(0.45, 0.45, 0.1))
    n0 <- sample(plage_n[1L]:plage_n[2L], 1L); r0 <- sample(plage_n[1L]:plage_n[2L], 1L)
    nu <- cas %in% c("naissance", "deux"); ru <- cas %in% c("ref", "deux")
    noyau <- noyau_age(conv, mini, maxi, plage_n, plage_n, n0, r0, nu, ru)
    if (cas == "deux") {
      b <- bords(plage_n, plage_n)
      o <- verdict_issues(issue_age(b$n, b$r, conv, mini, maxi))
      g61 <- expand.grid(n = seq(plage_n[1L], plage_n[2L], by = 61), r = seq(plage_n[1L], plage_n[2L], by = 61))
      o61 <- verdict_issues(issue_age(g61$n, g61$r, conv, mini, maxi))
      identical(noyau, o) && (is.na(noyau) || identical(noyau, o61))
    } else {
      o <- verdict_issues(issue_age(if (nu) plage_n[1L]:plage_n[2L] else n0, if (ru) plage_n[1L]:plage_n[2L] else r0, conv, mini, maxi))
      identical(noyau, o)
    }
  }, NA)
})
# (b2) argument du bord, constat : petit rectangle (naissance du 1999-06-01 au 2002-06-01,
# référence du 2000-01-01 au 2003-01-01 : un 29 février, âge non défini et seuils 1 et 2 ans
# atteints), chaque convention : issue sur l'énumération quotidienne complète = issue sur les
# quatre bords = noyau
pn_b2 <- as.numeric(D(c("1999-06-01", "2002-06-01"))); pr_b2 <- as.numeric(D(c("2000-01-01", "2003-01-01")))
sim_b2 <- vapply(ns$CONVENTIONS_AGE, function(conv) {
  g <- expand.grid(n = pn_b2[1L]:pn_b2[2L], r = pr_b2[1L]:pr_b2[2L])
  plein <- verdict_issues(issue_age(g$n, g$r, conv, 1, 2))
  b <- bords(pn_b2, pr_b2)
  bord <- verdict_issues(issue_age(b$n, b$r, conv, 1, 2))
  identical(plein, bord) && identical(plein, noyau_age(conv, 1, 2, pn_b2, pr_b2, NA, NA, TRUE, TRUE)) &&
    setequal(unique(issue_age(g$n, g$r, conv, 1, 2)), unique(issue_age(b$n, b$r, conv, 1, 2)))
}, NA)
# capture du verdict d'une règle de G1 (trace de .regle_vue()), par ligne
verdict_regle <- function(b, code, table, arrete = A0) {
  .GlobalEnv$.vr_v105 <- NULL
  .GlobalEnv$.vr_cle <- c(code, table)
  suppressMessages(trace(".regle_vue", where = ns, print = FALSE, tracer = quote(
    if (identical(c(code, table), .GlobalEnv$.vr_cle) && !is.null(f)) {
      f0 <- f
      f <- function() { r <- f0(); .GlobalEnv$.vr_v105 <- as.vector(r); r }
    })))
  on.exit({ suppressMessages(untrace(".regle_vue", where = ns)); rm(".vr_cle", envir = .GlobalEnv) })
  invisible(cb(b, arrete))
  .GlobalEnv$.vr_v105
}
# (c) somme_parts : parts connues (multiples de 0,05), parts refusées (hors domaine) et
# bénéficiaires non déterminés (sans date de saisie, D03g) d'un même dossier ; oracle : parts
# refusées sur la grille de 0,05 à 1 par 0,05 et une part infime (1e-12, sous la tolérance),
# présence des non déterminés
sim_c <- avec_graine_v105({
  vapply(seq_len(40L), function(k) {
    connues <- round(runif(sample(1:3, 1L), 0.05, 0.6) / 0.05) * 0.05
    m <- sample(0:2, 1L); nd <- round(runif(sample(0:2, 1L), 0.05, 0.6) / 0.05) * 0.05
    parts <- c(connues, rep(1.5, m), nd)
    saisie <- D(c(rep("2025-02-02", length(connues) + m), rep(NA, length(nd))))
    b <- avec(function(b) { b$beneficiaires <- be_v105(b, parts, saisie); b })
    noyau <- verdict_regle(b, "somme_parts", "beneficiaires")[1L]
    grille_p <- c(1e-12, seq(0.05, 1, by = 0.05))
    sommes <- sum(connues)
    for (j in seq_len(m)) sommes <- as.vector(outer(sommes, grille_p, `+`))
    for (x in nd) sommes <- c(sommes, sommes + x)
    o <- verdict_v105(abs(sommes - 1) > ns$.TOLERANCE_PARTS)
    identical(noyau, o)
  }, NA)
})
# (d) D01b : PR1 et deux copies de son contenu (PR4, PR5, saisies après, dans un ordre tiré),
# montants (D09) ou débuts de période (D02c) refusés tirés ; oracle : chaque cellule refusée
# prend chaque valeur connue de sa colonne, une valeur neuve propre à chaque cellule refusée
# (celle des autres cellules refusées comprise : égalité possible entre deux inconnues), et
# l'absence pour le début de période (facultatif) ; copie = une ligne antérieure (date de
# saisie, puis clé) de même contenu
sim_d <- avec_graine_v105({
  vapply(seq_len(40L), function(k) {
    saisies <- D("2024-07-01") + c(0, sample(1:3, 2L))
    b <- avec(function(b) { b$prestations <- copie_pr1(b, c("PR4", "PR5"), as.character(saisies[2:3])); b })
    lignes <- c(1L, 4L, 5L)
    ref_m <- sample(c(1240, 1240, 999), 3L, replace = TRUE)
    b$prestations$montant[lignes] <- ref_m
    ref_d <- b$prestations$debut_periode[lignes]
    refus_m <- runif(3L) < 0.35; refus_d <- runif(3L) < 0.2
    b$prestations$montant[lignes[refus_m]] <- -1
    b$prestations$debut_periode[lignes[refus_d]] <- D("1850-01-01")
    noyau <- verdict_regle(b, "D01b", "prestations")[lignes]
    # oracle
    vm <- lapply(1:3, function(i) if (refus_m[i]) c(unique(ref_m[!refus_m]), -1000 - which(refus_m)) else ref_m[i])
    vd <- lapply(1:3, function(i) if (refus_d[i]) c(unique(as.numeric(ref_d[!refus_d])), -1000 - which(refus_d), NA) else as.numeric(ref_d[i]))
    grille <- expand.grid(c(vm, vd))
    ordre <- order(as.numeric(saisies), c("PR1", "PR4", "PR5"))
    copie <- apply(grille, 1L, function(z) {
      cont <- paste(z[1:3], z[4:6])
      vapply(1:3, function(i) any(vapply(setdiff(1:3, i), function(p) match(p, ordre) < match(i, ordre) && cont[p] == cont[i], NA)), NA)
    })
    o <- apply(matrix(copie, nrow = 3L), 1L, verdict_v105)
    identical(noyau, o)
  }, NA)
})
verifier_egal("#105, G1 (15), constat de simulation (graine 20261125) : fin_partie 300 cas, D02c 60 cas (trois issues ; deux dates inconnues : oracle exact des quatre bords, et contenu dans la grille de 61 jours), argument du bord sur un petit rectangle pour chaque convention, somme_parts 40 cas, D01b 40 cas : verdict du noyau égal à l'oracle",
              list(sum(sim_a), sum(sim_b), sim_b2, sum(sim_c), sum(sim_d)),
              list(300L, 60L, stats::setNames(rep(TRUE, length(ns$CONVENTIONS_AGE)), ns$CONVENTIONS_AGE), 40L, 40L))

section("donnees : règles V de G2a en logique de Kleene sous un refus de valeur (#105, lot V, G2a ; D-G2-1, D-G2-2 à titre provisoire)")
# Conversion G2a : D02c assures, D06, D13, D10b, D11c en mode kleene ; noyaux exacts par
# conditionnement (D02c assures : naissance ; D11c : cellules de la ligne). Chaque cas plante, en
# plus de la valeur refusée, un défaut détecté sur une autre ligne : sur da40a3b, la règle est
# bloquée (aucune détection, une ligne non exécutée de cause le motif du refus).
g2_v105 <- function(b, code, table, arrete = A, ...) {
  r <- cb(b, arrete, ...)
  list(det = unique(ligne(r$controles, code, table)$identifiants), ne = ligne(r$controles_non_executes, code, table)$cause)
}
decl_g2 <- function(mini, maxi) list(seuils = list(d02c_age_min = as.list(stats::setNames(rep(mini, length(emplois_g1)), emplois_g1)),
                                                   d02c_age_max = as.list(stats::setNames(rep(maxi, length(emplois_g1)), emplois_g1))))
# D10b : survenance de SI1 refusée (D02c), à l'extraction ; DO3 (GS2 d'effet 2024-06-01, après la
# survenance de SI2) détecté. Versions de DO1 et DO2 d'effet 2015-01-01 : la survenance inconnue
# peut la précéder ou non, inconnu ; effet au 1901-01-01 (borne basse de la plage) : la survenance
# ne peut la précéder, faux déterminé. Oracle quotidien.
d10b_v105 <- function(effet) avec(function(b) {
  b$sinistres$date_survenance[1L] <- D("1850-01-01")
  b$garanties_souscrites$date_effet[c(1L, 3L)] <- D(effet)
  b$garanties_souscrites$date_effet[2L] <- D("2024-06-01")
  b
})
oracle_d10b <- function(effet) sort(unique(plage_dense(A) < as.numeric(D(effet))))
verifier_egal("#105, G2a, D10b : survenance refusée, versions d'effet 2015 : inconnu (D02c) ; d'effet 1901-01-01 : faux déterminé ; DO3 détecté ; oracle quotidien",
              list(g2_v105(d10b_v105("2015-01-01"), "D10b", "dossiers"), g2_v105(d10b_v105("1901-01-01"), "D10b", "dossiers"),
                   oracle_d10b("2015-01-01"), oracle_d10b("1901-01-01")),
              list(ecarte_v105("D02c", "DO3"), detecte_v105("DO3"), c(FALSE, TRUE), FALSE))
# D02c assures (emploi assures_sinistre) : AS1 n'a pas d'affiliation (AF1 rattachée à AS2) ;
# (a) naissance de AS1 refusée, bornes 40 et 50 ans, survenances 2000-01-01 (SI2) et 2026-12-31
# (SI1, à l'extraction : l'âge y est toujours défini) : pour toute naissance, l'une des deux
# références est hors bornes (ou l'âge non défini à SI2, inférieur à 40 ans à SI1) : vrai déterminé par conditionnement sur la naissance (Kleene
# naïf, référence par référence : inconnu) ; (b) survenance de SI2 refusée, bornes 0 et 50 : SI1
# donne 54 ans, vrai quelle que soit SI2 (non décisive, non pertinente) ; (c) naissance refusée,
# bornes 0 et 100 : âge hors bornes, dans les bornes ou non défini (trois issues), inconnu ;
# (d) contrat individuel CT2 de nature refusée (AS2, 56 ans à l'effet, borne 50) : référence
# possible, AS2 écarté (cause hors_domaine) ; AS1 (54 ans à SI1) détecté
d02c_v105 <- function(f) avec(function(b) { b$affiliations$id_assure <- "AS2"; f(b) })
ne_d02c <- function(r) ligne(r$controles_non_executes, "D02c", "assures")$cause
verifier_egal("#105, G2a, D02c assures : (a) conditionnement sur la naissance, deux survenances complémentaires : AS1 vrai, aucune ligne écartée ; (b) survenance non décisive : AS1 vrai ; (c) trois issues : inconnu ; (d) contrat individuel de nature refusée : inconnu (hors_domaine)",
              list(g2_v105(d02c_v105(function(b) { b$assures$date_naissance[1L] <- D("1850-01-01")
                                                   b$sinistres$date_survenance <- D(c("2026-12-31", "2000-01-01")); b }), "D02c", "assures", A,
                           decl_g2(40, 50), list(age = "revolu")),
                   g2_v105(d02c_v105(function(b) { b$sinistres$date_survenance[2L] <- D("1850-01-01"); b }), "D02c", "assures", A,
                           decl_g2(0, 50), list(age = "revolu")),
                   g2_v105(d02c_v105(function(b) { b$assures$date_naissance[1L] <- D("1850-01-01"); b }), "D02c", "assures", A,
                           decl_g2(0, 100), list(age = "revolu"))$ne,
                   g2_v105(avec(function(b) { b$contrats$nature_contrat[2L] <- "zzz"; b }), "D02c", "assures", A,
                           decl_g2(0, 50), list(age = "revolu"))),
              list(detecte_v105(c("AS1", "AS1;AS2")), detecte_v105("AS1;AS2"), "D02c", ecarte_v105("hors_domaine", "AS1")))
# D06 : EV3 (sortie de SI2, justificatif absent) ; EV7, sortie reprise_travail sans justificatif,
# détectée. Motif refusé, ou type refusé : inconnu (hors_domaine) ; clôture depot_cdc de DO1 (EV8)
# dont la seule prestation PR2 a un type refusé : capital possible, inconnu
ev_v105 <- function(b, ligne, id, type, motif, just = NA_character_) {
  x <- b$evenements[ligne, ]
  x$id_evenement <- id; x$type_evenement <- type; x$motif <- motif; x$justificatif <- just; x$montant <- NA
  rbind(b$evenements, x)
}
d06_v105 <- function(f) avec(function(b) { b$evenements <- ev_v105(b, 3L, "EV7", "sortie", "reprise_travail"); f(b) })
verifier_egal("#105, G2a, D06 : motif refusé, type refusé, type_prestation refusé de la seule prestation d'un dossier clos depot_cdc : inconnu (hors_domaine) ; EV7 détectée",
              list(g2_v105(d06_v105(function(b) { b$evenements$justificatif[3L] <- NA; b$evenements$motif[3L] <- "zzz"; b }), "D06", "evenements"),
                   g2_v105(d06_v105(function(b) { b$evenements$justificatif[3L] <- NA; b$evenements$type_evenement[3L] <- "zzz"; b }),
                           "D06", "evenements"),
                   g2_v105(d06_v105(function(b) { b$evenements <- ev_v105(b, 4L, "EV8", "cloture_dossier", "depot_cdc", "acte_deces")
                                                  b$prestations$type_prestation[2L] <- "zzz"; b }), "D06", "evenements")),
              rep(list(ecarte_v105("hors_domaine", "EV7")), 3L))
# D13 : SI3, décès sans instruction, avec DO4 (garantie GS4, décès) et PR4 (capital), détecté ;
# SI1 : instruction refusée (2090-01-01) : inconnu (D02c), à l'extraction et à A0 (partie non
# déterminée) ; nature refusée, ou code de la garantie du dossier du capital refusé, instruction
# absente : inconnu (hors_domaine)
d13_v105 <- function(f) avec(function(b) {
  s3 <- b$sinistres[1L, ]; s3$id_sinistre <- "SI3"; s3$id_assure <- "AS2"; s3$date_instruction <- NA
  d4 <- b$dossiers[1L, ]; d4$id_dossier <- "DO4"; d4$id_sinistre <- "SI3"; d4$id_garantie_souscrite <- "GS4"
  p4 <- b$prestations[2L, ]; p4$id_prestation <- "PR4"; p4$id_dossier <- "DO4"
  b$sinistres <- rbind(b$sinistres, s3); b$dossiers <- rbind(b$dossiers, d4); b$prestations <- rbind(b$prestations, p4)
  f(b)
})
verifier_egal("#105, G2a, D13 : instruction refusée (à l'extraction, à A0), nature refusée, code_garantie refusé : SI1 écarté ; SI3 détecté",
              list(g2_v105(d13_v105(function(b) { b$sinistres$date_instruction[1L] <- D("2090-01-01"); b }), "D13", "sinistres"),
                   g2_v105(d13_v105(function(b) { b$sinistres$date_instruction[1L] <- D("2090-01-01"); b }), "D13", "sinistres", A0),
                   g2_v105(d13_v105(function(b) { b$sinistres$date_instruction[1L] <- NA; b$sinistres$nature_sinistre[1L] <- "zzz"; b }),
                           "D13", "sinistres"),
                   g2_v105(d13_v105(function(b) { b$sinistres$date_instruction[1L] <- NA; b$garanties_souscrites$code_garantie[1L] <- "zzz"; b }),
                           "D13", "sinistres")),
              list(ecarte_v105("D02c", "SI3"), ecarte_v105("D02c", "SI3"), ecarte_v105("hors_domaine", "SI3"),
                   ecarte_v105("hors_domaine", "SI3")))
# D11c : CT1 a deux collèges (GS5 : cadres) ; AF1 (AS1, ensemble, 2015, fin 2016-12-31 connue) et
# AF2 (AS1, cadres) ; AF3 et AF4 (AS2, ensemble et cadres, ouvertes, 2015 et 2016) détectées.
# Début de AF2 refusé, AF2 ouverte : chevauchement possible ou non, inconnu (D02c) ; AF2 de fin
# 1902-01-01 : aucun chevauchement possible, faux déterminé. Le collège d'une affiliation n'est
# jamais refusé pour sa valeur (D04b, chaine_vide : portée table ; mesuré) : le chemin du collège
# inconnu de .d11c_ligne3() n'est pas atteint par une base, testé en (oracle) ci-dessous
verifier_egal("#105, G2a, D11c : début refusé, AF2 ouverte : inconnu (D02c) ; AF2 finie en 1902 : faux ; AF3 et AF4 détectées",
              list(g2_v105(d11c_v105("1850-01-01"), "D11c", "affiliations"), g2_v105(d11c_v105("1850-01-01", "1902-01-01"), "D11c", "affiliations")),
              list(ecarte_v105("D02c", "AF3;AF4"), detecte_v105("AF3;AF4")))
# Oracles par simulation (constat de simulation ; graine 20261125 sous outils::avec_graine()) :
# noyau contre énumération exhaustive sur des plages réduites.
# (a) D11c, .d11c_ligne3() en appel direct : ligne 1 et deux ou trois affiliations candidates,
# collèges a ou b (ou inconnus : a, b ou une valeur neuve), débuts et fins sur la plage réduite
# 0 à 20 (60 cas, fin au moins le début) et 0 à 5 (500 cas, fins libres, partie connue, non
# connue ou non déterminée ; audit de G2a) (fin : ou absente), partie de fin connue ou non déterminée, candidate retenue ou non
# déterminée ; grille de l'oracle bornée à 2e5 affectations (inconnues retirées au hasard
# au-delà) ; oracle : chaque valeur de chaque cellule inconnue, verdict « il existe j présent,
# de collège différent, qui chevauche »
ctx_d11c <- list2env(list(lignes_nd = list()))
# `haut` : borne haute de la plage réduite ; `libre` : fins tirées sans contrainte (fin avant le
# début possible, configuration de l'audit de G2a) et partie de fin aussi connue non connue
sim_d11c_de <- function(nb, haut, libre) avec_graine_v105({
  vapply(seq_len(nb), function(k) {
    m <- sample(2:3, 1L)
    col <- sample(c("a", "b"), m, replace = TRUE); deb <- sample(0:haut, m, replace = TRUE)
    fin <- ifelse(runif(m) < 0.3, NA, if (libre) sample(0:haut, m, replace = TRUE) else pmax(deb, sample(0:haut, m, replace = TRUE)))
    inc <- list(college = runif(m) < 0.25, debut = runif(m) < 0.35, fin = runif(m) < 0.35)
    partie <- if (libre) sample(c(TRUE, FALSE, NA), m, replace = TRUE, prob = c(0.6, 0.15, 0.25)) else ifelse(runif(m) < 0.2, NA, TRUE)
    retenu <- c(TRUE, runif(m - 1L) < 0.7); nd <- !retenu
    taille <- function() prod(ifelse(inc$college, 3, 1) * ifelse(inc$debut, haut + 1, 1) * ifelse(inc$fin, haut + 2, 1) *
                                ifelse(is.na(partie), 2, 1) * ifelse(nd, 2, 1))
    while (taille() > 2e5) {
      u <- which(inc$debut | inc$fin)
      y <- u[sample.int(length(u), 1L)]
      inc$debut[y] <- FALSE; inc$fin[y] <- FALSE
    }
    x <- ns$.d11c_ligne3(ctx_d11c, 1L, 2:m, col, deb, fin, partie, retenu, nd, inc, c(0, haut), c(0, haut))
    doms <- list()
    for (y in seq_len(m)) {
      doms[[paste0("c", y)]] <- if (inc$college[y]) c("a", "b", paste0("n", y)) else col[y]
      doms[[paste0("d", y)]] <- if (inc$debut[y]) 0:haut else deb[y]
      doms[[paste0("f", y)]] <- if (inc$fin[y]) c(0:haut, NA) else fin[y]
      doms[[paste0("p", y)]] <- if (is.na(partie[y])) c(TRUE, FALSE) else partie[y]
      doms[[paste0("e", y)]] <- if (nd[y]) c(TRUE, FALSE) else TRUE
    }
    g <- expand.grid(doms, stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE)
    fv <- function(y) ifelse(g[[paste0("p", y)]] & !is.na(g[[paste0("f", y)]]), g[[paste0("f", y)]], Inf)
    det <- Reduce(`|`, lapply(2:m, function(j) g[[paste0("e", j)]] & g[[paste0("c", j)]] != g$c1 &
                                g$d1 <= fv(j) & g[[paste0("d", j)]] <= fv(1L)), FALSE)
    o <- verdict_v105(det)
    if (!identical(x$v, o)) return(FALSE)
    if (!is.na(o)) return(TRUE)
    # pertinence (R-G2a-1) : une cellule inconnue est pertinente si, toutes les autres fixées, le
    # verdict varie avec elle seule ; clés du noyau
    cle_o <- c(c = "affiliations.college", d = "affiliations.date_debut", f = "affiliations.date_fin",
               p = "affiliations.date_saisie_fin", e = "affiliations")
    pert_o <- character(0)
    for (nm in names(doms)) {
      if (length(doms[[nm]]) < 2L) next
      autres <- setdiff(names(doms), nm)
      cle_g <- do.call(paste, c(lapply(g[autres], as.character), sep = "\r"))
      if (any(tapply(det, cle_g, function(z) length(unique(z)) > 1L))) pert_o <- c(pert_o, paste(cle_o[[substr(nm, 1L, 1L)]], substring(nm, 2L)))
    }
    pert_n <- vapply(x$pert, function(z) paste(z[1L], z[2L]), "")
    setequal(pert_o, pert_n)
  }, NA)
})
sim_d11c <- c(sim_d11c_de(60L, 20L, FALSE), sim_d11c_de(500L, 5L, TRUE))
# (b) D02c assures, emploi assures_sinistre, .age_assure3() d'une copie de l'espace de noms dont
# .plage_date3() rend la plage réduite 2000-01-01 à 2001-12-31 : naissance de AS1 et survenances
# de SI1 et SI2 tirées dans la plage, chacune refusée (1850-01-01) avec probabilité 0,4 (deux au
# plus : grille de l'oracle de 731² affectations au plus), bornes
# [mini, maxi] tirées dans 0 à 1 an ; oracle : chaque jour de la plage pour chaque cellule refusée,
# issues vraie, fausse, indéfinie (verdict_issues())
env_age <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_age
  assign(nom, g0, envir = env_age)
}
plage_red <- as.numeric(D(c("2000-01-01", "2001-12-31")))
env_age$.plage_date3 <- function(ctx, table, colonne) plage_red
sim_age <- avec_graine_v105({
  vapply(seq_len(15L), function(k) {
    vals <- sample(plage_red[1L]:plage_red[2L], 3L, replace = TRUE); ref <- runif(3L) < 0.4
    if (all(ref)) ref[3L] <- FALSE
    mini <- sample(0:1, 1L); maxi <- mini + sample(0:1, 1L); conv <- sample(ns$CONVENTIONS_AGE, 1L)
    b <- avec(function(b) {
      b$assures$date_naissance[1L] <- as.Date(if (ref[1L]) -43829 else vals[1L], origin = "1970-01-01")
      b$sinistres$date_survenance <- as.Date(ifelse(ref[2:3], -43829, vals[2:3]), origin = "1970-01-01")
      b$sinistres$date_declaration <- D("2026-01-01"); b$sinistres$date_saisie <- D("2026-01-02")
      b$sinistres$date_instruction <- D(c("2026-01-03", NA))
      b
    })
    ctx <- ctx_v105(b, A)
    rv <- env_age$.age_assure3(ctx, "assures_sinistre", conv, mini, maxi)()
    noyau <- as.vector(rv)[1L]
    jours <- plage_red[1L]:plage_red[2L]
    g <- expand.grid(n = if (ref[1L]) jours else vals[1L], s1 = if (ref[2L]) jours else vals[2L], s2 = if (ref[3L]) jours else vals[3L])
    o1 <- issue_age(g$n, g$s1, conv, mini, maxi); o2 <- issue_age(g$n, g$s2, conv, mini, maxi)
    o <- ifelse(o1 == "vrai" | o2 == "vrai", "vrai", ifelse(o1 == "indefini" | o2 == "indefini", "indefini", "faux"))
    if (!identical(noyau, verdict_issues(o))) return(FALSE)
    if (!is.na(noyau)) return(TRUE)
    # pertinence (R-G2a-1) : cellule pertinente si, les autres fixées, l'issue varie avec elle seule
    pert_o <- character(0)
    for (nm in c("n", "s1", "s2")[ref]) {
      autres <- setdiff(c("n", "s1", "s2"), nm)
      if (any(tapply(o, paste(g[[autres[1L]]], g[[autres[2L]]]), function(z) length(unique(z)) > 1L))) pert_o <- c(pert_o, nm)
    }
    ip <- attr(rv, "index_pertinent")
    pert_n <- c(if (1L %in% ip[["assures.date_naissance"]][[1L]]) "n",
                c("s1", "s2")[c(1L, 2L) %in% ip[["sinistres.date_survenance"]][[1L]]])
    setequal(pert_o, pert_n)
  }, NA)
})
verifier_egal("#105, G2a, constat de simulation (graine 20261125) : D11c 560 cas (collège opaque, débuts, fins, partie, ligne non déterminée ; plages 0 à 20 et 0 à 5), D02c assures 15 cas (naissance et deux survenances, plage réduite, quatre conventions) : verdict et, s'il est inconnu, cellules pertinentes (index_pertinent, R-G2a-1) du noyau égaux à l'énumération exhaustive",
              list(sum(sim_d11c), sum(sim_age)), list(560L, 15L))
# Garde de .regle_vue() et attribut `lues` statique de .age_assure3() (audit de G2a, majeur 1) :
# à A0, sinistres de AS1 saisis après l'arrêté (aucune référence retenue ni non déterminée) et
# survenance de SI1 refusée ; affiliation saisie après l'arrêté et début refusé : D02c assures
# s'exécute, sans erreur interne, sans ligne non exécutée (avant la correction : erreur interne,
# colonne lue hors du verdict ; sur da40a3b : règle bloquée, cause D02c)
essai_lues <- function(f) tryCatch({
  r <- cb(avec(f), A0, decl_g2(0, 100), list(age = "revolu"))
  ligne(r$controles_non_executes, "D02c", "assures")$cause
}, error = function(e) conditionMessage(e))
verifier_egal("#105, G2a, D02c assures : table de références sans ligne retenue ni non déterminée et valeur refusée (survenance, début d'affiliation), à A0 : exécutée, sans erreur ni ligne non exécutée",
              list(essai_lues(function(b) { b$sinistres$date_saisie <- D(c("2025-12-01", "2025-12-01"))
                                            b$sinistres$date_survenance[1L] <- D("1850-01-01"); b }),
                   essai_lues(function(b) { b$affiliations$date_saisie <- D("2025-12-01"); b$affiliations$date_debut <- D("1850-01-01"); b })),
              list(character(0), character(0)))
# Pertinence par propagation de paires (.pertinence_paires3(), R-G2a-1) : verdict c XOR d, c
# conditionnée (deux représentants), d privée : chaque verdict conditionnel est inconnu (d libre),
# mais c est pertinente (d fixé, c change le verdict) ; verdict c OU d sous d toujours vrai : non
# pertinente ; verdict c ET d, d toujours faux : non pertinente
xor_couples <- function(op, d_dom) function(c1, c2) list(unique(cbind(op(c1, d_dom), op(c2, d_dom))))
verifier_egal("#105, G2a, .pertinence_paires3() : XOR (verdicts conditionnels tous inconnus) : pertinente ; c OU d, d vrai : non pertinente ; c ET d, d faux : non pertinente",
              list(ns$.pertinence_paires3(list(TRUE, FALSE), xor_couples(xor, c(TRUE, FALSE)), `|`, FALSE),
                   ns$.pertinence_paires3(list(TRUE, FALSE), xor_couples(`|`, TRUE), `|`, FALSE),
                   ns$.pertinence_paires3(list(TRUE, FALSE), xor_couples(`&`, FALSE), `|`, FALSE)),
              list(TRUE, FALSE, FALSE))
# Représentants du début et de la fin de la ligne (audit de G2a, reprise ciblée) : ligne 1
# (collège B, début refusé, plage 0 à 5, fin 5, partie connue), j2 (A, début 4, fin 0, retenue),
# j3 (A, début 5, fin 4, non déterminée) : verdict « début 0, ou j3 présente et début au plus 4 »
# inconnu ; pour un début de 1 à 4, la présence de j3 décide : pertinente avec le début (avant :
# représentants du début réduits aux bornes 0 et 5, la présence de j3 n'était pas vue)
x_rep <- ns$.d11c_ligne3(list2env(list(lignes_nd = list())), 1L, 2:3, c("B", "A", "A"), c(5, 4, 5), c(5, 0, 4), c(TRUE, TRUE, TRUE),
                         c(TRUE, TRUE, FALSE), c(FALSE, FALSE, TRUE),
                         list(college = c(FALSE, FALSE, FALSE), debut = c(TRUE, FALSE, FALSE), fin = c(FALSE, FALSE, FALSE)), c(0, 5), c(0, 5))
verifier_egal("#105, G2a, D11c : début de la ligne inconnu entre les fins des candidates : verdict inconnu, pertinentes le début de la ligne et la présence de j3",
              list(x_rep$v, sort(vapply(x_rep$pert, paste, "", collapse = " "))),
              list(NA, c("affiliations 3", "affiliations.date_debut 1")))

verifier_causes("donnees_vue_et_kleene_g1.R")
