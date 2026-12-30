# Tests unitaires du module `donnees` (R/donnees.R), part 2 sur 6 : règles à trois valeurs, causes, enjeu, D07, D08, D10 à D14.
# Exécuté par tests/test_unitaires.R, dans son propre processus : le package est installé et chargé, le
# harnais est sourcé, `racine` est défini. Définitions communes aux parts : tests/aides_donnees.R.
source(file.path(racine, "tests", "aides_donnees.R"), local = TRUE)

section("donnees : robustesse des règles B et V à trois valeurs (#56 ; spécification v1.6, § 2.2, B.4, « Clé manquante »)")
# point 6 : noyau unique du motif existentiel de Kleene (.existe_kleene()), lu par .existe3()
# (règle B), .existe_vue3() (règle V) et le site 39 (.orphelines()) : une clé manquante ne
# s'apparie à aucune ligne, d'un côté comme de l'autre ; valeurs « a » (ligne vraie), « b » et
# « c » (lignes possibles), NA (lignes vraie et possible de clé NA), « d » (ligne ni l'un ni l'autre)
k56 <- ns$.existe_kleene(c("a", "b", NA, "c", "d", "b"), c("a", NA, "b", "c", NA, "d", "b"),
                         vrai = c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE),
                         possible = c(FALSE, FALSE, TRUE, TRUE, TRUE, FALSE, TRUE))
verifier_egal("#56, point 6 : .existe_kleene() : « a » vrai ; « b » inconnu (lignes possibles 3 et 7) ; NA faux et connu (une clé manquante ne s'apparie ni à la ligne vraie ni à la ligne possible de clé NA) ; « c » inconnu (ligne 4) ; « d » faux",
              k56, list(valeurs = c(TRUE, FALSE, FALSE, FALSE, FALSE, FALSE), inconnu = c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE),
                        index = list(NULL, c(3L, 7L), NULL, 4L, NULL, c(3L, 7L))))
# point 6, règle B (.existe3(), site 4 ; cas atteignable de na56.R, spécification v1.6, § 2.2,
# B.4) : v1-modeste-06 à 2025-12-31, premier contrat individuel à date_terme (CI001) privé de
# date_terme, sa garantie décès (GI001) ; avant #56, avec les deux clés manquantes, l'entrée
# « décès souscrit » appariait NA à NA : manquant_obligatoire sur contrats.date_terme
b56 <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", "v1-modeste-06"))$base
i56 <- which(grepl("^individuel", b56$contrats$nature_contrat) & !is.na(b56$contrats$date_terme))[1L]
j56 <- which(b56$garanties_souscrites$id_contrat == b56$contrats$id_contrat[i56] &
               b56$garanties_souscrites$code_garantie == "deces")[1L]
id56 <- b56$contrats$id_contrat[i56]
b56$contrats$date_terme[i56] <- D(NA)
refus56 <- function(b) {
  x <- controler_base(b, D("2025-12-31"))$refus_tables
  x <- x[x$table %in% c("contrats", "garanties_souscrites"), ]
  paste(x$table, x$colonne, x$motif, x$portee, x$nombre)
}
temoin56 <- refus56(b56)
b56$contrats$id_contrat[i56] <- NA
b56$garanties_souscrites$id_contrat[j56] <- NA
deux56 <- refus56(b56)
b56$garanties_souscrites$id_contrat[j56] <- id56
un56 <- refus56(b56)
verifier_egal("#56, point 6, règle B (cas de na56.R, CI001 sans date_terme, garantie décès GI001) : témoin, manquant_obligatoire sur contrats.date_terme ; clés manquantes des deux côtés : plus de manquant_obligatoire sur date_terme (avant #56 : présent, NA apparié à NA) ; clé du contrat seule manquante : absent, comme avant",
              list(id56, b56$garanties_souscrites$id_garantie_souscrite[j56], temoin56, deux56, un56),
              list("CI001", "GI001", "contrats date_terme manquant_obligatoire ligne 1",
                   c("contrats id_contrat manquant_obligatoire table 1", "garanties_souscrites NA refus_induit table 218",
                     "garanties_souscrites id_contrat manquant_obligatoire table 1"),
                   c("contrats id_contrat manquant_obligatoire table 1", "garanties_souscrites NA refus_induit table 218",
                     "garanties_souscrites id_contrat D04b table 1")))
# point 6, règle V (.existe_vue3(), inchangée) : clé NA de part et d'autre, lignes retenues et
# non déterminées données par une copie de l'espace de noms (.nd_vue())
env56 <- copie_ns()
env56$.nd_vue <- function(ctx, table) c(FALSE, FALSE, TRUE, TRUE)
ctx56 <- new.env()
ctx56$retenu <- list(prestations = c(TRUE, TRUE, FALSE, FALSE))
v56 <- env56$.existe_vue3(ctx56, "prestations", c("DO1", NA, "DO2", "DO3"), c("DO1", NA, "DO2", NA), rep(TRUE, 4L))
verifier_egal("#56, point 6, règle V : .existe_vue3() : DO1 vrai (retenue) ; NA faux (ni la retenue ni la non déterminée de clé NA ne s'apparient) ; DO2 inconnu (non déterminée, ligne 3) ; DO3 faux",
              v56[c("tc", "valeurs", "inconnu", "index")],
              list(tc = "prestations", valeurs = c(TRUE, FALSE, FALSE, FALSE), inconnu = c(FALSE, FALSE, TRUE, FALSE),
                   index = list(NULL, NULL, 3L, NULL)))
# point 6, site 39 (.orphelines(), référence composite de affiliations.college) : une clé
# composite dont une partie manque ne s'apparie à aucune ligne : AF1 de contrat « NA » (chaîne)
# face à GS1 de id_contrat manquant, même collège ; avant #56, le collage des clés rendait
# « NA » égal à la valeur manquante (AF1 non orpheline)
r <- cb(avec(function(b) { b$affiliations$id_contrat <- "NA"; b$garanties_souscrites$id_contrat[1L] <- NA; b }))
verifier_egal("#56, point 6, site 39 : AF1 (id_contrat « NA », collège ensemble) face à GS1 (id_contrat manquant, collège ensemble) : D04b sur affiliations.college (la clé manquante de GS1 ne s'apparie pas)",
              refus(r, "D04b", "affiliations", "college")$identifiants, "AF1")
# #130 : règles B hors_domaine de designations.id_affiliation et de
# ayants_droit_sante.id_affiliation (la désignation exige une affiliation de désignation
# nominative, l'ayant droit une affiliation à la santé de l'organisme) : une clé manquante ne
# s'apparie à aucune ligne, y compris quand elle manque des deux côtés (avant #130 : `%in%`
# appariait NA à NA, ligne « hors_domaine » de trop sur une table déjà refusée)
motifs130 <- function(b, t) {
  x <- cb(b)$refus_tables
  x <- x[x$table %in% c("affiliations", t), , drop = FALSE]
  paste(x$table, x$colonne, x$motif, x$portee, x$nombre)
}
cles130 <- function(t, cote) avec(function(b) {
  if (cote %in% c("table", "deux")) b[[t]]$id_affiliation <- NA_character_
  if (cote %in% c("affiliations", "deux")) b$affiliations$id_affiliation <- NA_character_
  b })
for (t in c("designations", "ayants_droit_sante")) {
  verifier_egal(paste0("#130, règle B hors_domaine de ", t, ".id_affiliation : clé de la table seule manquante, clé de affiliations seule manquante, clés des deux côtés manquantes : aucun hors_domaine (avant #130, deux côtés : présent, NA apparié à NA)"),
                list(motifs130(cles130(t, "table"), t), motifs130(cles130(t, "affiliations"), t), motifs130(cles130(t, "deux"), t)),
                list(paste(t, "id_affiliation manquant_obligatoire table 1"),
                     c("affiliations id_affiliation manquant_obligatoire table 1", paste(t, "NA refus_induit table 1")),
                     c("affiliations id_affiliation manquant_obligatoire table 1", paste(t, "NA refus_induit table 1"),
                       paste(t, "id_affiliation manquant_obligatoire table 1"))))
}
# #130, règle B manquant_obligatoire de evenements.motif (« payé » : le sinistre de
# l'événement porte une prestation, D05) : sinistres_payes porte NA dès qu'une prestation n'est
# rattachée à aucun sinistre (id_dossier orphelin ou manquant, dossier sans id_sinistre) ; avant
# #130, l'id_sinistre manquant de EV3 (sortie, motif manquant) s'y appariait (`%in%`) : EV3
# était tenu pour payé et la colonne motif refusée en plus
ev130 <- function(f, sinistre = NA_character_) avec(function(b) {
  b$evenements$motif[3L] <- NA_character_
  b$evenements$id_sinistre[3L] <- sinistre
  f(b) })
evt130 <- function(b) {
  x <- cb(b)$refus_tables
  x <- x[x$table == "evenements", , drop = FALSE]
  paste(x$table, x$colonne, x$motif, x$portee, x$nombre)
}
verifier_egal("#130, evenements.motif : EV3 (sortie) sans motif ni id_sinistre, prestation PR1 d'id_dossier orphelin (DOX), manquant, ou dossier DO3 sans id_sinistre : aucun refus de la colonne motif (seul id_sinistre, table ; DO3 : refus induit en plus) ; avant #130 : manquant_obligatoire sur motif, EV3 tenu pour payé (NA apparié à NA)",
              list(evt130(ev130(function(b) { b$prestations$id_dossier[1L] <- "DOX"; b })),
                   evt130(ev130(function(b) { b$prestations$id_dossier[1L] <- NA_character_; b })),
                   evt130(ev130(function(b) { b$dossiers$id_sinistre[3L] <- NA_character_; b }))),
              list("evenements id_sinistre manquant_obligatoire table 1",
                   "evenements id_sinistre manquant_obligatoire table 1",
                   c("evenements NA refus_induit table 6", "evenements id_sinistre manquant_obligatoire table 1")))
rb130 <- ev130(function(b) { b$prestations$id_dossier[1L] <- "DOX"; b }, sinistre = "SIX")
verifier_egal("#130, evenements.motif, témoins : prestation orpheline mais id_sinistre de EV3 présent (SIX, sans prestation) : aucun refus sur evenements, D05 détecté sur EV3 (inchangé) ; sans prestation altérée, id_sinistre manquant seul : seul id_sinistre refusé",
              list(evt130(rb130), ligne(cb(rb130)$controles, "D05", "evenements")$identifiants,
                   evt130(ev130(function(b) b))),
              list(character(0), "EV3", "evenements id_sinistre manquant_obligatoire table 1"))
# témoins : la règle détecte toujours l'affiliation trouvée hors du domaine (désignation non
# nominative ; affiliation hors santé de l'organisme) et laisse l'orpheline à D04b
verifier_egal("#130, témoins : désignation d'une affiliation sans désignation nominative, ayant droit d'une affiliation hors santé de l'organisme : hors_domaine sur id_affiliation ; affiliation conforme : aucun ; référence inconnue (AFX) : D04b seul, pas de hors_domaine",
              list(refus(cb(avec(function(b) { b$affiliations$designation <- "aucune"; b$affiliations$date_designation <- D(NA); b })),
                         "hors_domaine", "designations", "id_affiliation")$identifiants,
                   refus(cb(avec(function(b) { b$affiliations$sante_organisme <- FALSE; b$affiliations$structure_cotisation_sante <- NA_character_; b })),
                         "hors_domaine", "ayants_droit_sante", "id_affiliation")$identifiants,
                   nrow(refus(cb(base_ref), "hors_domaine", "designations", "id_affiliation")) +
                     nrow(refus(cb(base_ref), "hors_domaine", "ayants_droit_sante", "id_affiliation")),
                   nrow(refus(cb(avec(function(b) { b$designations$id_affiliation <- "AFX"; b$ayants_droit_sante$id_affiliation <- "AFX"; b })),
                              "hors_domaine", "designations", "id_affiliation")) +
                     nrow(refus(cb(avec(function(b) { b$designations$id_affiliation <- "AFX"; b$ayants_droit_sante$id_affiliation <- "AFX"; b })),
                                "hors_domaine", "ayants_droit_sante", "id_affiliation"))),
              list("DS1", "AY1", 0L, 0L))
# point 1 : site 39, toutes les colonnes cibles d'une ligne cible inconnues (`k` vide) : copie de
# l'espace de noms dont .refus_valeur_de() refuse id_contrat et college de GS1 ; AF1 de collège
# C9 (orpheline des lignes connues) peut porter la clé de GS1 : écartée, cause hors_domaine
# (avant #56 : erreur interne « ligne écartée sans refus de valeur qui l'explique ») ; `lu` : les
# deux colonnes qui portent la cause, en tri radix (#59 ; avant : la première lue)
env56 <- copie_ns()
rvd56 <- env56$.refus_valeur_de
env56$.refus_valeur_de <- function(ctx, table, colonne) {
  if (table == "garanties_souscrites" && colonne %in% c("id_contrat", "college")) list(list(code = hd, lignes = 1L))
  else rvd56(ctx, table, colonne)
}
ctx56 <- env56$.contexte(avec(function(b) { b$affiliations$college <- "C9"; b }), d, list(date_extraction = A), A)
e56 <- tryCatch({ env56$.orphelines(ctx56); "aucune erreur" }, error = function(e) conditionMessage(e))
verifier_egal("#56, point 1 : site 39, id_contrat et college de GS1 inconnus (clé des colonnes connues vide) : pas d'erreur interne ; AF1 (collège C9) écartée : ligne (D04b, affiliations, college), cause hors_domaine, aucun constat sur affiliations",
              list(e56, Filter(function(k) k$table == "affiliations", ctx56$non_executes),
                   length(Filter(function(k) k$table == "affiliations", ctx56$constats))),
              list("aucune erreur", list(list(code = "D04b", table = "affiliations", colonne = "college", cause = hd,
                                              lu = c("garanties_souscrites.college", "garanties_souscrites.id_contrat"))), 0L))
# point 2 : D01b, copies() sur une copie de l'espace de noms (.regle_vue() rend le verdict de
# f() pour sinistres, traitement S ; .nd_vue() un masque donné) : SI1 et sa copie de même
# identifiant (même contenu, saisie après), toutes deux retenues, SI2 non déterminée de contenu
# différent ; témoin : en plus, SI3 non déterminée de même contenu, saisie avant
copies56 <- function(b, retenu, nd) {
  env <- copie_ns()
  verdicts <- list()
  env$.regle_vue <- function(ctx, code, table, colonne, lit, traitement, detection, f, ...) {
    if (table == "sinistres" && traitement == "S") verdicts[[length(verdicts) + 1L]] <<- f()
    invisible(NULL)
  }
  env$.nd_vue <- function(ctx, table) if (table == "sinistres") nd else rep(FALSE, NROW(ctx$base[[table]]))
  ctx <- env$.contexte(b, d, list(date_extraction = A), A)
  ctx$retenu <- lapply(b, function(t) rep(TRUE, NROW(t)))
  ctx$retenu$sinistres <- retenu
  env$.regle_v_doublons(ctx)
  verdicts[[1L]]
}
copie_si1 <- function(b, id, saisie) { x <- b$sinistres[1L, ]; x$id_sinistre <- id; x$date_saisie <- D(saisie); x }
r1 <- copies56(avec(function(b) { b$sinistres <- rbind(b$sinistres, copie_si1(b, "SI1", "2025-01-25")); b }),
               c(TRUE, FALSE, TRUE), c(FALSE, TRUE, FALSE))
r2 <- copies56(avec(function(b) {
  b$sinistres <- rbind(b$sinistres, copie_si1(b, "SI1", "2025-01-25"), copie_si1(b, "SI3", "2025-01-01")); b
}), c(TRUE, FALSE, TRUE, FALSE), c(FALSE, TRUE, FALSE, TRUE))
verifier_egal("#56, point 2 : D01b, copie retenue de même identifiant que la ligne retenue qui la précède, sans ligne non déterminée de même contenu : non détectée, sans index (avant #56 : NA d'index vide) ; témoin : SI3 non déterminée de même contenu, saisie avant : SI1 et sa copie écartées, index SI3 (ligne 4)",
              # attr(, exact = TRUE) : depuis #105 (G1), le verdict porte aussi index_pertinent, que
              # attr(r, "index") rendrait par appariement partiel en l'absence d'index
              list(as.vector(r1), attr(r1, "index", exact = TRUE), as.vector(r2), attr(r2, "index", exact = TRUE)),
              list(c(FALSE, FALSE, FALSE), NULL, c(NA, FALSE, NA, FALSE), list(sinistres = list(4L, NULL, 4L, NULL))))
# point 3 : .verdict_vue() sur famille, copie de l'espace de noms dont .visibilite_a() rend trois
# versions (1 : candidate visible de ME1 ; 2 : candidate non déterminée de ME1 ; 3 : autre
# membre) ; f() rend des verdicts différents pour 1 et 2 et un index sous la clé « famille »
env56 <- copie_ns()
env56$.visibilite_a <- function(ctx, mode) list(candidate = c(TRUE, TRUE, FALSE), statut = list(famille = c(TRUE, NA, TRUE)),
                                               membre = c("ME1", "ME1", "ME2"))
ctx56 <- env56$.contexte(avec(function(b) { b$famille <- b$famille[c(1L, 1L, 1L), ]; b }), d, list(date_extraction = A), A0)
ctx56$retenu <- list(famille = c(FALSE, FALSE, TRUE))
r <- env56$.verdict_vue(ctx56, "famille", function() {
  structure(c(TRUE, FALSE, FALSE), index = list(famille = list(3L, NULL, NULL), evenements = list(5L, 6L, NULL)))
})
verifier_egal("#56, point 3 : .verdict_vue(), index de f() sous la clé « famille » : réuni à la candidate de verdict différent (2), non écrasé (avant #56 : 3 seul) ; autres clés réunies sur les candidates ; population : la version visible et l'autre membre",
              list(as.vector(r), attr(r, "index"), attr(r, "population")),
              list(c(NA, FALSE, FALSE), list(famille = list(c(2L, 3L), NULL, NULL), evenements = list(c(5L, 6L), NULL, NULL)),
                   c(TRUE, FALSE, TRUE)))
# reprise, m1 : .verdict_vue(), élément d'index NULL pour la version visible et sa candidate
# (sous « famille », puis sous une autre clé) : l'élément est gardé, les lignes suivantes ne
# glissent pas (avant la reprise : liste raccourcie, l'index de la ligne 4 passait en ligne 3)
ctx_m1 <- function() {
  ctx <- env56$.contexte(avec(function(b) { b$famille <- b$famille[c(1L, 1L, 1L, 1L), ]; b }), d, list(date_extraction = A), A0)
  ctx$retenu <- list(famille = c(FALSE, FALSE, TRUE, TRUE))
  ctx
}
env56$.visibilite_a <- function(ctx, mode) list(candidate = c(TRUE, TRUE, FALSE, FALSE),
                                               statut = list(famille = c(TRUE, NA, TRUE, TRUE)), membre = c("ME1", "ME1", "ME2", "ME3"))
m1a <- env56$.verdict_vue(ctx_m1(), "famille", function() structure(c(TRUE, FALSE, FALSE, NA), index = list(famille = list(NULL, NULL, NULL, 4L))))
m1b <- env56$.verdict_vue(ctx_m1(), "famille", function() structure(c(TRUE, FALSE, FALSE, NA), index = list(evenements = list(NULL, NULL, NULL, 9L))))
verifier_egal("#56, reprise m1 : .verdict_vue(), index NULL pour la version visible et sa candidate : listes de longueur 4, l'index de la ligne 4 reste en ligne 4 (famille : 2 pour la ligne 1, 4 pour la ligne 4 ; evenements : 9 pour la ligne 4)",
              list(attr(m1a, "index"), attr(m1b, "index")),
              list(list(famille = list(2L, NULL, NULL, 4L)),
                   list(evenements = list(NULL, NULL, NULL, 9L), famille = list(2L, NULL, NULL, NULL))))
# point 4 : graphe des lectures dérivé des règles enregistrées (.lectures_regle_b(), registre
# .regles_b()) = constante .LECTURES_REGLE_B, strates comprises ; l'exécution lit le graphe
# dérivé : une copie de l'espace de noms dont la constante est vidée rend le même bilan (cas B6 :
# chaîne jusqu'à la strate 3)
lec56 <- ns$.lectures_regle_b(d)
st56 <- ns$.strates_regle_b(lec56$colonne)
trie56 <- function(x) lapply(x, sort, method = "radix")[sort(names(x), method = "radix")]
verifier_egal("#56, point 4 : graphe dérivé = .LECTURES_REGLE_B (portées colonne et table) ; strates dérivées = .STRATES_REGLE_B ; puits dérivé = .STRATE_PUITS (4)",
              list(trie56(lec56$colonne), trie56(lec56$table), st56[sort(names(st56), method = "radix")], max(st56) + 1L),
              list(trie56(lec$colonne), trie56(lec$table), st[sort(names(st), method = "radix")], ns$.STRATE_PUITS))
env56 <- copie_ns()
env56$.LECTURES_REGLE_B <- list(colonne = list(), table = list())
env56$.STRATES_REGLE_B <- integer(0)
env56$.STRATE_PUITS <- 1L
verifier("#56, point 4 : l'exécution lit le graphe dérivé, non la constante : constante vidée, même bilan (B6, à A0 et à A)",
         identical(env56$controler_base(cas42$B6, A0), provie::controler_base(cas42$B6, A0)) &&
           identical(env56$controler_base(cas42$B6, A), provie::controler_base(cas42$B6, A)))
# point 5 : le répartiteur (.regle_domaine()) choisit les règles de chaque passe par
# `ctx$passe` : une règle qu'il écarte n'est ni exécutée ni bloquée (FALSE, ni constat ni ligne
# de controles_non_executes) ; hors de ses passes, `ctx$passe` est NULL (règles P et V), de
# même que `ctx$passe_colonne` (colonnes parcourues par les règles génériques, #55)
ctx56 <- ns$.contexte(base_ref, d, list(date_extraction = A), A)
ctx56$passe <- function(code, table, colonne, lit, traitement) FALSE
e56 <- ns$.regle(ctx56, "essai", "dossiers", "date_ouverture", character(0), "R", "exacte", function() stop("exécutée"))
ctx56b <- ns$.contexte(base_ref, d, list(date_extraction = A), A)
ns$.regle_domaine(ctx56b)
verifier_egal("#56, point 5 : règle écartée par le répartiteur : FALSE, non exécutée, ni constat ni ligne de controles_non_executes ; après .regle_domaine(), ctx$passe et ctx$passe_colonne (#55) sont NULL",
              list(e56, length(ctx56$constats), length(ctx56$non_executes), is.null(ctx56b$passe), is.null(ctx56b$passe_colonne)),
              list(FALSE, 0L, 0L, TRUE, TRUE))

section("donnees : visibilité à trois valeurs, évaluée une seule fois pour la vue et les comptes (#43, M216, M222 ; spécification v1.5, § 2.2 (c), § 3.2, § 4.2 ; § 2.5, critères V1 à V14)")
# bases des critères V1 à V12 (sorties « après » de la v1.5, § 2.5)
mf43 <- "resiliation_adherent"
v43 <- list(
  V1 = avec(function(b) { b$prestations$date_saisie[1L] <- NA; b$prestations$date_reglement[1L] <- D("2026-12-01"); b }),
  V2 = avec(function(b) { b$prestations$date_saisie[1L] <- NA; b$prestations$date_reglement[1L] <- D("2025-01-15"); b }),
  V3 = avec(function(b) { b$rentes$date_saisie[1L] <- NA; b }),
  V4 = avec(function(b) { b$evenements$date_saisie[3L] <- D("2026-01-01"); b$evenements$date_effet[3L] <- D("2026-02-01"); b }),
  V5 = avec(function(b) { b$evenements$date_saisie[3L] <- NA; b$evenements$date_effet[3L] <- D("2025-09-01"); b }),
  V6 = avec(function(b) { b$sinistres$date_saisie[2L] <- NA; b$sinistres$date_declaration[2L] <- D("2025-09-01"); b }),
  V7 = avec(function(b) { b$sinistres$date_saisie[2L] <- NA; b }),
  V8 = avec(function(b) { b$contrats$date_fin[2L] <- D("2026-06-30"); b$contrats$motif_fin[2L] <- mf43; b }),
  V9 = avec(function(b) { b$contrats$date_fin[2L] <- D("2025-03-01"); b$contrats$motif_fin[2L] <- mf43; b }),
  V10 = avec(function(b) { b$contrats$date_effet[2L] <- D("2025-12-01"); b$contrats$date_debut_gestion[2L] <- D("2025-12-01")
                           b$contrats$date_fin[2L] <- D("2026-06-30"); b$contrats$motif_fin[2L] <- mf43
                           b$garanties_souscrites$date_effet[4L] <- D("2025-12-01"); b }),
  V11 = avec(function(b) { f <- rbind(b$famille, b$famille); f$date_naissance[1L] <- NA; f$date_saisie[2L] <- NA
                           b$famille <- f; b }),
  V12 = avec(function(b) { f <- rbind(b$famille, b$famille); f$date_saisie[2L] <- D("2025-03-01"); f$sexe[1L] <- "zzz"
                           b$famille <- f; b }))
a43 <- c(V3 = "2024-12-31")
arrete43 <- function(nom) if (nom %in% names(a43)) D(a43[[nom]]) else A0
r43 <- lapply(stats::setNames(names(v43), names(v43)), function(nom) cb(v43[[nom]], arrete43(nom)))
requises43 <- function(r) with(r$declarations_requises, paste(rubrique, motif, cle, traitements_admis, nombre_lignes))
attendu_d03g <- function(table) c(paste("exclusions D03g", ns$FAMILLES_CALCUL, "H;X 1"), paste("hypotheses D03g", ns$REFERENTIELS, "H;X 1"),
                                  paste0("seuils D03g d03g_delai_jours$", table, " NA 1"))
r <- r43$V1
verifier_egal("V1 (#43) : PR1 sans date de saisie, réglée le 2026-12-01 > A0, sans déclaration : invisible de façon déterminée, non inscrite, vue non provisoire ; D03g détecté, sept déclarations requises (nombre_lignes 1) ; .connus() FALSE",
              list(nd_de(r), r$vue$provisoire, ligne(r$controles, "D03g")$identifiants, requises43(r),
                   ns$.connus(ctx_complet(v43$V1, A0), "prestations")[1L]),
              list(character(0), FALSE, "PR1", attendu_d03g("prestations"), FALSE))
verifier_egal("V2 (#43) : même base, réglée le 2025-01-15 au plus A0 : non déterminée sous D03g, inchangé",
              list(nd_de(r43$V2), r43$V2$vue$provisoire), list("prestations NA D03g NA 1 PR1", TRUE))
verifier_egal("V3 (#43) : RE1 sans date de saisie au 2024-12-31, parente DO2 ouverte le 2025-02-02 (invisible) : invisible, non inscrite ; exigences inchangées",
              list(nd_de(r43$V3), r43$V3$vue$provisoire, requises43(r43$V3)), list(character(0), FALSE, attendu_d03g("rentes")))
# V4 et V5 : la sortie EV3 de SI2 invisible à A0, le dossier incapacite DO3 y est en service et
# son assuré AS1 est décédé (SI1) : D07 (a) le détecte (spécification `donnees` v1.6, § 8.1),
# hypothèse ou signalement attendu par référentiel (H;S)
d07a_43 <- paste("hypotheses D07a", ns$REFERENTIELS, "H;S 1")
verifier_egal("V4 (#43) : EV3 saisi le 2026-01-01 > A0, effet 2026-02-01, D02b sans hypothèse : invisible, non inscrit ; controles (D02b, EV3) et deux hypothèses H requises (nombre_lignes 1) inchangés ; D07 (a) sur DO3",
              list(nd_de(r43$V4), r43$V4$vue$provisoire, paste(ligne(r43$V4$controles, "D02b")$table, ligne(r43$V4$controles, "D02b")$identifiants),
                   requises43(r43$V4), paste(ligne(r43$V4$controles, "D07a")$table, ligne(r43$V4$controles, "D07a")$identifiants)),
              list(character(0), FALSE, "evenements EV3", c(paste("hypotheses D02b", ns$REFERENTIELS, "H 1"), d07a_43), "dossiers DO3"))
verifier_egal("V5 (#43, point P1) : EV3 sans date de saisie, effet 2025-09-01 > A0, sans déclaration : invisible (date d'effet de l'hypothèse de D03g), non inscrit ; exigences inchangées ; D07 (a) sur DO3",
              list(nd_de(r43$V5), r43$V5$vue$provisoire, requises43(r43$V5), paste(ligne(r43$V5$controles, "D07a")$table, ligne(r43$V5$controles, "D07a")$identifiants)),
              list(character(0), FALSE, append(attendu_d03g("evenements"), d07a_43, after = 6L), "dossiers DO3"))
verifier_egal("V6 (#43, M167 rouverte) : SI2 sans date de saisie, déclaré le 2025-09-01 > A0 : aucune rangée (filles d'une parente invisible non inscrites), vue non provisoire ; exigences inchangées",
              list(nd_de(r43$V6), r43$V6$vue$provisoire, requises43(r43$V6)), list(character(0), FALSE, attendu_d03g("sinistres")))
verifier_egal("V7 (#43) : SI2 sans date de saisie, déclaré le 2024-03-05 au plus A0 : cinq rangées (SI2 sous D03g, ses filles sous parente_non_determinee), inchangé",
              nd_de(r43$V7), c("sinistres NA D03g NA 1 SI2", "dossiers NA parente_non_determinee NA 1 DO3",
                               "evenements NA parente_non_determinee NA 3 EV1;EV2;EV3", "prestations NA parente_non_determinee NA 1 PR1",
                               "evaluations_gestion NA parente_non_determinee NA 1 EG1"))
attendu_partie <- c(paste("hypotheses D03g", ns$REFERENTIELS, "H 1"), "seuils D03g d03g_delai_jours$contrats NA 1")
verifier_egal("V8 (#43) : fin de CT2 le 2026-06-30 > A0, date_saisie_fin manquante : partie masquée de façon déterminée, non inscrite, vue non provisoire ; deux hypothèses H et un seuil inchangés ; partie masquée dans la vue",
              list(nd_de(r43$V8), r43$V8$vue$provisoire, requises43(r43$V8),
                   ns$.valeurs_vue(ctx_complet(v43$V8, A0), "contrats", "date_fin")[2L]),
              list(character(0), FALSE, attendu_partie, D(NA)))
verifier_egal("V9 (#43) : même partie, fin le 2025-03-01 au plus A0 : rangée (contrats, date_saisie_fin, D03g) inchangée",
              list(nd_de(r43$V9), requises43(r43$V9)), list("contrats date_saisie_fin D03g NA 1 CT2", attendu_partie))
verifier_egal("V10 (#43) : CT2 d'effet 2025-12-01 > A0, même partie : ligne invisible, partie non inscrite",
              list(nd_de(r43$V10), r43$V10$vue$provisoire, ctx_complet(v43$V10, A0)$retenu$contrats), list(character(0), FALSE, c(TRUE, FALSE)))
ctx11 <- ctx_complet(v43$V11, A0)
verifier_egal("V11 (#43) : ME1 en deux versions (v1 saisie le 2025-02-01, v2 sans date de saisie, D03g) : version valable non déterminée, aucune version désignée dans la vue ; .connus() NA pour les candidates ; v2 inscrite sous D03g, v1 non inscrite ; filles du membre visible (règle 1 : « le membre est visible »)",
              list(ctx11$retenu$famille, ns$.connus(ctx11, "famille"), nd_de(r43$V11), ns$.connus(ctx11, "rentes"),
                   ns$.connus(ctx11, "beneficiaires"), ctx11$retenu$rentes),
              list(c(FALSE, FALSE), c(NA, NA), "famille NA D03g NA 1 ME1|NA", TRUE, TRUE, TRUE))
verifier_egal("V12 (#43, point P5) : refus du sexe d'une version remplacée de ME1 : nombre_visibles 0 à l'extraction comme à A0 ; .connus() de la version remplacée FALSE à l'extraction",
              list(refus(cb(v43$V12, A), "hors_domaine", "famille", "sexe")$nombre_visibles, refus(r43$V12, "hors_domaine", "famille", "sexe")$nombre_visibles,
                   ns$.connus(ctx_complet(v43$V12, A), "famille")),
              list(0L, 0L, c(FALSE, TRUE)))
# W3 (#40) : candidates d'un membre à version valable non déterminée (V11) : verdict de D03a
# sur chaque candidate (v1 sans naissance, v2 avec), inconnu ; aucun constat, ligne de
# controles_non_executes de cause declaration_absente (v2 non déterminée sous D03g)
verifier_egal("W3 (#40) : base V11 à A0 : aucun constat D03a ; D03a sur famille.date_naissance non exécuté, cause declaration_absente (verdict inconnu sur les candidates)",
              list(nrow(ligne(r43$V11$controles, "D03a", "famille")),
                   ligne(r43$V11$controles_non_executes, "D03a", "famille", "date_naissance")$cause),
              list(0L, "declaration_absente"))
# v1.5.1 (#43, Q1) : ligne de D03g sans déclaration dont la date d'effet de l'hypothèse est
# refusée (D02c, postérieure à l'extraction) : non déterminée sous D03g et sous le refus
q1e <- avec(function(b) { b$evenements$date_saisie[3L] <- NA; b$evenements$date_effet[3L] <- D("2027-03-01"); b })
q1s <- avec(function(b) { b$sinistres$date_saisie[2L] <- NA; b$sinistres$date_declaration[2L] <- NA; b })
verifier_egal("Q1 (#43, v1.5.1) : D03g sans déclaration, date d'effet refusée (evenements.date_effet D02c ; sinistres.date_declaration manquante) : inscrite sous D03g et sous le refus, nombre_visibles NA, exigences et vue provisoire inchangées",
              list(nd_de(cb(q1e, A0))[grepl("EV3", nd_de(cb(q1e, A0)))], refus(cb(q1e, A0), "D02c", "evenements", "date_effet")$nombre_visibles,
                   nd_de(cb(q1s, A0))[startsWith(nd_de(cb(q1s, A0)), "sinistres")],
                   requises43(cb(q1s, A0)), cb(q1s, A0)$vue$provisoire),
              list(c("evenements NA D02c evenements.date_effet 1 EV3", "evenements NA D03g NA 1 EV3"), NA_integer_,
                   c("sinistres NA D03g NA 1 SI2", "sinistres NA manquant_obligatoire sinistres.date_declaration 1 SI2"),
                   attendu_d03g("sinistres"), TRUE))
# V13 : concordance ligne à ligne de la vue et des comptes, sur toute table non refusée en
# portée table (aucune exclusion de D03g déclarée dans le corpus) : ligne retenue ⟺ statut
# visible ; statut non déterminé ⟺ ligne inscrite, ou version candidate de famille, ou ligne
# d'adherents ou d'assures citée seulement par des lignes non déterminées ; partie masquée
# d'une ligne retenue ⟺ partie non connue à A ou non déterminée ; partie non déterminée ⟺
# partie inscrite
concordance43 <- function(b, arrete, declarations = NULL) {
  ctx <- ctx_complet(b, arrete, declarations)
  ev <- ns$.visibilite_a(ctx, "vue")
  inscrites <- function(t, colonne) {
    l <- integer(0)
    for (k in ctx$lignes_nd) if (k$table == t && identical(k$colonne, colonne)) l <- c(l, k$lignes)
    seq_along(ctx$retenu[[t]]) %in% l
  }
  all(vapply(setdiff(ctx$tables, "extraction"), function(t) {
    if (!is.null(ctx$refus_pv$tables[[t]])) return(TRUE)
    con <- ns$.connus(ctx, t)
    nd <- inscrites(t, NA_character_)
    autre <- if (t == "famille") ev$statut$famille %in% TRUE & is.na(ev$valable) else
      if (t %in% c("adherents", "assures")) is.na(con) else rep(FALSE, length(con))
    ok <- identical(ctx$retenu[[t]], con %in% TRUE) && identical(is.na(con), nd | autre) && !any(nd & autre)
    for (p in ns$.PARTIES_LIGNE) {
      if (p$table != t) next
      brut <- !is.na(ns$.valeurs(ctx, t, p$colonnes[1L]))
      masque <- is.na(ns$.valeurs_vue(ctx, t, p$colonnes[1L])) & brut & ctx$retenu[[t]]
      vus <- ctx$retenu[[t]] & brut
      ok <- ok && identical(masque[vus], !(ev$parties[[t]][vus] %in% TRUE)) &&
        identical(is.na(ev$parties[[t]])[ctx$retenu[[t]]], inscrites(t, p$date)[ctx$retenu[[t]]])
    }
    ok
  }, NA))
}
corpus43 <- c(lapply(names(v43), function(nom) list(v43[[nom]], arrete43(nom))),
              list(list(pb, A0), list(pb, D("2024-05-15")), list(pb, A0, list(hypotheses = hyp2("D02b"))), list(b8, A0),
                   list(c9b, A0), list(q2, A0, list(hypotheses = hyp2("D03g"), seuils = list(d03g_delai_jours = list(famille = 0, beneficiaires = 0)))),
                   list(o5, A0, dec5), list(m6, A0), list(m6, A0, list(hypotheses = hyp2("D02b"))), list(multi, A0)),
              lapply(v33, function(b) list(b, A0)), lapply(d12, function(b) list(b, A0)))
verifier("V13 (#43) : concordance ligne à ligne de la vue et des comptes (statut visible, non déterminé, partie masquée ou non déterminée), sur les bases des critères V1 à V12, de la règle P, de #33 et de D12",
         all(vapply(corpus43, function(k) concordance43(k[[1L]], k[[2L]], if (length(k) > 2L) k[[3L]]), NA)))
# V14 : batterie (b) du critère 6 : chaque ligne (ou partie) de D02b ou de D03g détectée sans
# déclaration est rejouée sous chaque traitement admis (hypothèse de D02b, avec l'hypothèse
# de D03g à délai nul, l'hypothèse de D03g à délai qui dépasse A − date d'effet, ou
# l'exclusion de D03g et l'hypothèse à délai nul pour les parties de ligne) ; elle est
# invisible de façon déterminée si et seulement si elle n'est visible sous aucun d'eux, non
# déterminée sinon
tables_d03g43 <- c("affiliations", "famille", "sinistres", "beneficiaires", "rentes", "evenements", "prestations", "designations",
                   "ayants_droit_sante", "contrats")
delais43 <- function(x) list(d03g_delai_jours = stats::setNames(as.list(rep(x, length(tables_d03g43))), tables_d03g43))
plans43 <- list(h0 = list(hypotheses = c(hyp2("D02b"), hyp2("D03g")), seuils = delais43(0)),
                hmax = list(hypotheses = c(hyp2("D02b"), hyp2("D03g")), seuils = delais43(100000)),
                x = list(hypotheses = c(hyp2("D02b"), hyp2("D03g")), exclusions = excl4("D03g"), seuils = delais43(0)))
statut43 <- function(ctx, t, i, partie) {
  inscrite <- any(vapply(ctx$lignes_nd, function(k) k$table == t && identical(k$colonne, partie) && i %in% k$lignes, NA))
  if (inscrite) return("nd")
  if (is.na(partie)) return(if (ctx$retenu[[t]][i]) "visible" else "invisible")
  if (isTRUE(ns$.visibilite_a(ctx, "vue")$parties[[t]][i])) "visible" else "invisible"
}
batterie_b43 <- function(b, arrete) {
  ctx0 <- ctx_complet(b, arrete)
  ctxs <- lapply(plans43, function(p) ctx_complet(b, arrete, p))
  k <- Filter(function(k) k$code %in% c("D02b", "D03g"), ctx0$constats)
  all(unlist(lapply(k, function(k) vapply(k$lignes, function(i) {
    partie <- if (identical(k$colonne, "date_saisie_fin")) "date_saisie_fin" else NA_character_
    s0 <- statut43(ctx0, k$table, i, partie)
    s <- vapply(ctxs, statut43, "", k$table, i, partie)
    !any(s == "nd") && s0 == (if (any(s == "visible")) "nd" else "invisible")
  }, NA))))
}
verifier("V14 (#43, critère 6 (b)) : batterie de substitution de la visibilité : invisible de façon déterminée si et seulement si visible sous aucun traitement admis, non déterminée sinon (bases V1 à V10, règle P à A0 et au 2024-05-15, sinistre saisi après A0)",
         all(vapply(list(list(v43$V1, A0), list(v43$V2, A0), list(v43$V3, D("2024-12-31")), list(v43$V4, A0), list(v43$V5, A0),
                         list(v43$V6, A0), list(v43$V7, A0), list(v43$V8, A0), list(v43$V9, A0), list(v43$V10, A0), list(pb, A0),
                         list(pb, D("2024-05-15")), list(b8, A0)), function(k) batterie_b43(k[[1L]], k[[2L]]), NA)))

section("donnees : règles V à trois valeurs, cause (γ) (#40, M218, spécification v1.5, § 2.2 (d) et § 3.1)")
# Une règle V dont le verdict lit une ligne non déterminée, une partie non déterminée ou une
# candidate de famille écarte la ligne au verdict inconnu (compte minorant) et garde une ligne
# dans controles_non_executes, de cause (γ) : motif du refus, declaration_absente pour D02b ou
# D03g, cause de l'ascendante pour parente_non_determinee. Une ligne non déterminée est hors de
# la population (précision P2).
ne40 <- function(r, code, table) with(ligne(r$controles_non_executes, code, table), paste(colonne, cause))
co40 <- function(r, code, table = NULL) with(ligne(r$controles, code, table), paste(table, colonne, identifiants))
w40 <- list(
  W1 = d12$dossiers,                                                                                      # DO1 ouverture refusée
  W2 = function(saisie) avec(function(b) { x <- rbind(b$beneficiaires, b$beneficiaires); x$id_beneficiaire[2L] <- "BE2"
                                           x$part <- 0.5; x$date_saisie[2L] <- saisie; b$beneficiaires <- x; b }),
  ev7 = function(b) { e <- b$evenements[4L, ]; e$id_evenement <- "EV7"; e$type_evenement <- "cloture_dossier"; e$montant <- NA
                      e$date_effet <- D("2025-03-15"); e$date_saisie <- D("2025-03-16"); e$motif <- "regle"
                      b$evenements <- rbind(b$evenements, e); b },
  fs = function(saisie, avec_ev7 = TRUE) avec(function(b) {
    if (avec_ev7) { e <- b$evenements[6L, ]; e$id_evenement <- "EV7"; e$date_effet <- D("2025-03-01"); e$date_saisie <- saisie
                    e$motif <- "age_limite"; b$evenements <- rbind(b$evenements, e) }
    b$famille$date_naissance <- D("1995-01-01"); b$famille$situation <- NA_character_; b }))
r <- cb(w40$W1, A0)
verifier_egal("W1 (#40, M209) : DO1 de date d'ouverture refusée (D02c ; manquante avant le dictionnaire 1.6, devenue D03g à 60b), A0 : D10c non détecté sur DO2 ; ligne (D10c, dossiers, NA), cause D02c (motif de DO1) ; à l'extraction, D10c absent et sans ligne",
              list(co40(r, "D10c"), ne40(r, "D10c", "dossiers"), co40(cb(w40$W1, A), "D10c"),
                   ne40(cb(w40$W1, A), "D10c", "dossiers")),
              list(character(0), "NA D02c", character(0), character(0)))
verifier_egal("W2 (#40) : BE2 copie de BE1 (parts 0,5), sans date de saisie, A0 : somme_parts non détecté, cause declaration_absente ; témoins : BE2 saisi le 2025-03-01, aucun somme_parts ; saisi le 2025-09-01 (invisible), somme_parts sur BE1",
              list(co40(cb(w40$W2(D(NA)), A0), "somme_parts"), ne40(cb(w40$W2(D(NA)), A0), "somme_parts", "beneficiaires"),
                   co40(cb(w40$W2(D("2025-03-01")), A0), "somme_parts"), co40(cb(w40$W2(D("2025-09-01")), A0), "somme_parts"),
                   ne40(cb(w40$W2(D("2025-09-01")), A0), "somme_parts", "beneficiaires")),
              list(character(0), "part declaration_absente", character(0), "beneficiaires part BE1", character(0)))
r <- cb(avec(function(b) { b <- w40$ev7(b); b$prestations$date_saisie[2L] <- NA; b }), A0)
verifier_egal("W4 (#40) : EV7 clôture « regle » de DO1, PR2 sans date de saisie, A0 : D06 non détecté, cause declaration_absente ; témoin (PR2 saisi) : aucun D06",
              list(co40(r, "D06"), ne40(r, "D06", "evenements"), co40(cb(avec(w40$ev7), A0), "D06"),
                   ne40(cb(avec(w40$ev7), A0), "D06", "evenements")),
              list(character(0), "justificatif declaration_absente", character(0), character(0)))
r <- cb(avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b$prestations$date_saisie[2L] <- NA; b }), A0)
r_t <- cb(avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b }), A0)
verifier_egal("W5 (#40) : SI1 sans instruction, PR2 (capital de DO1 deces) sans date de saisie, A0 : ligne (D13, sinistres, date_instruction), cause declaration_absente ; témoin (PR2 saisi) : D13 sur SI1",
              list(co40(r, "D13"), ne40(r, "D13", "sinistres"), co40(r_t, "D13"), ne40(r_t, "D13", "sinistres")),
              list(character(0), "date_instruction declaration_absente", "sinistres date_instruction SI1", character(0)))
cv40 <- list(age = "revolu", limite_age = list(regle = "atteinte", age = "revolu"))
# seuil de D07 (b) (spécification `donnees` v1.6, § 8.2) : fourni, D07 (b) s'exécute sans détecter
# (aucune ligne declaration_absente de son fait)
s40 <- list(seuils = list(d07b_mois = 1000L))
r <- cb(w40$fs(D(NA)), A0, s40, conventions = cv40)
verifier_egal("W6 (#40) : D07 (c), ME1 né le 1995-01-01, EV7 fin_service de RE1 (effet 2025-03-01) sans date de saisie, A0 : D07c non détecté, cause declaration_absente ; témoins : EV7 saisi le 2025-03-02, aucun D07c ; sans EV7, D07c sur RE1",
              list(co40(r, "D07c"), ne40(r, "D07c", "rentes"), co40(cb(w40$fs(D("2025-03-02")), A0, s40, conventions = cv40), "D07c"),
                   co40(cb(w40$fs(D(NA), FALSE), A0, s40, conventions = cv40), "D07c"),
                   ne40(cb(w40$fs(D(NA), FALSE), A0, s40, conventions = cv40), "D07c", "rentes")),
              list(character(0), "NA declaration_absente", character(0), "rentes NA RE1", character(0)))
# autres formes exposées : partie de ligne non déterminée (D02a), copie dont l'original peut
# être une ligne non déterminée (D01b, ordre connu et ordre inconnu), version de garantie
# décès non déterminée (D10c), référence non déterminée d'un assuré (D02c), parente non
# déterminée (cause de l'ascendante)
x40 <- list(
  part = avec(function(b) { b$contrats$date_fin[2L] <- D("2015-06-01"); b$contrats$motif_fin[2L] <- "resiliation_adherent"; b }),
  d01b_connu = avec(function(b) { s <- b$sinistres[2L, ]; s$id_sinistre <- "SI3"; s$date_saisie <- D("2024-03-04")
                                  b$sinistres <- rbind(b$sinistres, s); b }),
  d01b_inconnu = avec(function(b) { e <- b$evenements[2L, ]; e$id_evenement <- "EV7"; e$date_saisie <- NA
                                    b$evenements <- rbind(b$evenements, e); b }),
  gs = avec(function(b) { b$dossiers <- b$dossiers[-1L, ]; b$beneficiaires <- b$beneficiaires[0L, ]
                          b$evenements <- b$evenements[-4L, ]; b$prestations <- b$prestations[-2L, ]
                          b$garanties_souscrites$date_effet[1L] <- D("2026-01-01"); b }),
  d02c = avec(function(b) { s <- b$sinistres[2L, ]; s$id_sinistre <- "SI3"; s$date_survenance <- D("2025-06-01")
                            s$date_declaration <- D("2025-06-02"); s$date_saisie <- NA; b$sinistres <- rbind(b$sinistres, s); b }))
seuils40 <- function(mini, maxi) {
  e <- names(ns$.EMPLOIS_D02C)
  list(d02c_age_min = as.list(stats::setNames(rep(mini, length(e)), e)), d02c_age_max = as.list(stats::setNames(rep(maxi, length(e)), e)))
}
r_d02c <- cb(x40$d02c, A0, declarations = list(seuils = seuils40(0, 54)), conventions = cv40)
verifier_egal("#40, formes : partie de CT2 non déterminée (fin 2015-06-01 avant l'effet, saisie de la fin manquante) : D02a écarté, cause declaration_absente ; D01b : SI3 copie de SI2 saisie avant (D02b, ordre connu), EV7 copie de EV2 sans date de saisie (D03g, ordre inconnu) : écartés, cause declaration_absente ; D02c : SI3 (non déterminé) donne 55 ans à AS1 (bornes 0-54) : AS1 écarté, AS2 détecté",
              list(co40(cb(x40$part, A0), "D02a", "contrats"), ne40(cb(x40$part, A0), "D02a", "contrats"),
                   co40(cb(x40$d01b_connu, A0), "D01b"), ne40(cb(x40$d01b_connu, A0), "D01b", "sinistres"),
                   co40(cb(x40$d01b_inconnu, A0), "D01b"), ne40(cb(x40$d01b_inconnu, A0), "D01b", "evenements"),
                   co40(r_d02c, "D02c", "assures"), ne40(r_d02c, "D02c", "assures")),
              list(character(0), "date_fin declaration_absente", character(0), "NA declaration_absente",
                   character(0), "NA declaration_absente", c("assures date_naissance AS2", "assures date_naissance AS2"),
                   "NA declaration_absente"))
# GS1 (décès) d'effet 2026-01-01 > A0 : invisible de façon déterminée, DO2 hors du constat D10c ;
# date d'effet refusée (D02c ; manquante avant le dictionnaire 1.6, devenue D03i à 60b) : non
# déterminée, DO2 écarté sous le refus
r_gs <- cb(x40$gs, A0)
r_gs2 <- cb(within(x40$gs, garanties_souscrites$date_effet[1L] <- D("1900-01-01")), A0)
verifier_egal("#40, D10c : version décès invisible de façon déterminée, aucun constat ni ligne ; non déterminée (date d'effet refusée, D02c), DO2 écarté, cause D02c",
              list(co40(r_gs, "D10c"), ne40(r_gs, "D10c", "dossiers"), co40(r_gs2, "D10c"), ne40(r_gs2, "D10c", "dossiers")),
              list(character(0), character(0), character(0), "NA D02c"))
# M701 (Q2, lecture (b)) : pour toute règle autre que la détection de D03i, la date manquante
# d'une colonne de D03i est une valeur inconnue, par le mécanisme d'une valeur refusée, cause
# D03i (rang 3), sans ligne de refus_tables : GS1 sans date d'effet, à A0 et à A, D02a, D10b,
# D10c et D10d rendent leurs lignes de a72a40e (avant : cause manquant_obligatoire) ; deux
# versions de GS1 (GS5 sans date d'effet) : chevauchement détecté (refus R) ; CT2 sans date
# d'effet à A : trois lignes D02a non exécutées. #105, lot V, G1 : D02a s'exécute en logique de
# Kleene, la cellule de D03i étant inconnue dans la plage de sa colonne : GS1 (date de fin absente)
# et CT2 (terme 2035-12-31, fin absente) déterminés, plus de ligne ; CT2, début de gestion
# 2016-01-01, inconnu, cause D03i (avant G1 : quatre et trois lignes). #105, lot V, G2b : D10d en
# logique de Kleene ne lit plus la date d'effet de GS1 faute de passage_invalidite (avant : bloquée,
# cause D03i) ; D10c écarte DO2 (date d'effet de GS1 inconnue dans la plage), cause D03i
x40_gs_na <- within(x40$gs, garanties_souscrites$date_effet[1L] <- D(NA))
ne_m701 <- function(r) {
  x <- r$controles_non_executes[r$controles_non_executes$code %in% c("D02a", "D10b", "D10c", "D10d"), ]
  sort(paste(x$code, x$table, x$colonne, x$cause), method = "radix")
}
r_m701 <- lapply(list(A0, A), function(a) cb(x40_gs_na, a))
b_gs5 <- avec(function(b) { g <- b$garanties_souscrites[1L, ]; g$id_garantie_souscrite <- "GS5"; g$date_effet <- D(NA)
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g); b })
r_ct2 <- cb(avec(function(b) { b$contrats$date_effet[2L] <- D(NA); b }), A)
verifier_egal("M701 : GS1 sans date d'effet, à A0 et à A : D10c non exécuté, cause D03i (D10d exécutée, sans passage_invalidite : rien ; #105, G2b), D02a (garanties_souscrites.date_fin) exécutée, déterminée (#105, G1), D10b exécutée, déterminée (aucun dossier de la vue sur GS1 ; #105, G2a), aucun refus ; GS5 sans date d'effet : chevauchement GS1;GS5 à A0 et à A ; CT2 sans date d'effet à A : D02a sur date_debut_gestion non exécutée, cause D03i, sur date_terme et date_fin déterminée (#105, G1) ; détection de D03i inchangée",
              list(lapply(r_m701, ne_m701), vapply(r_m701, function(r) nrow(r$refus_tables), 0L),
                   vapply(list(A0, A), function(a) ligne(cb(b_gs5, a)$controles, "chevauchement", "garanties_souscrites")$identifiants, ""),
                   ne_m701(r_ct2), lapply(r_m701, function(r) ligne(r$controles, "D03i")$identifiants)),
              list(rep(list("D10c dossiers NA D03i"), 2L),
                   c(0L, 0L), c("GS1;GS5", "GS1;GS5"),
                   "D02a contrats date_debut_gestion D03i",
                   list("GS1", "GS1")))
# M701, recensement mécanique (comme B8) : tous les appels de .regle() dont la lecture (colonne
# contrôlée et `lit`) contient une colonne de D03i, hors la détection de D03i, sur base_ref
# privée d'une date de D03i (CT1, CT2, GS1, PR2, CO1), à A0 et à A, sous les déclarations qui
# exécutent D02c (âge), D07b, D07c et D14 : aucune erreur interne, et chaque règle (code, table)
# soit garde un verdict indépendant de la date (constats identiques avec la date d'origine et
# avec le 2026-11-30), soit porte une ligne de controles_non_executes de cause D03i
cols_d03i <- paste(names(ns$.COLONNES_D03I), ns$.COLONNES_D03I, sep = ".")
emplois_r <- names(ns$.EMPLOIS_D02C)
decl_r <- list(seuils = list(d07b_mois = 6, d02c_age_min = as.list(stats::setNames(rep(0, length(emplois_r)), emplois_r)),
                             d02c_age_max = as.list(stats::setNames(rep(120, length(emplois_r)), emplois_r))))
conv_r <- list(age = "revolu", limite_age = list(regle = "depassement", age = "revolu"))
lecteurs_d03i <- function(b, arrete) {
  .GlobalEnv$.lus_d03i <- character(0)
  .GlobalEnv$.cols_d03i <- cols_d03i
  suppressMessages(trace(".regle", where = ns, print = FALSE, tracer = quote({
    l <- c(if (!is.na(colonne)) paste(table, colonne, sep = "."), lit)
    if (code != "D03i" && any(l %in% .GlobalEnv$.cols_d03i)) .GlobalEnv$.lus_d03i <- c(.GlobalEnv$.lus_d03i, paste(code, table))
  })))
  on.exit({ suppressMessages(untrace(".regle", where = ns)); rm(".lus_d03i", ".cols_d03i", envir = .GlobalEnv) })
  r <- tryCatch(provie::controler_base(b, arrete, decl_r, conv_r), error = function(e) conditionMessage(e))
  list(r = r, cles = unique(.GlobalEnv$.lus_d03i))
}
recensement_d03i <- unlist(lapply(list(c("contrats", "date_effet", 1L), c("contrats", "date_effet", 2L),
                                       c("garanties_souscrites", "date_effet", 1L), c("prestations", "date_reglement", 2L),
                                       c("cotisations", "date_mouvement", 1L)), function(x) {
  i <- as.integer(x[3L])
  avec_date <- function(v) { b <- base_ref; b[[x[1L]]][[x[2L]]][i] <- v; b }
  unlist(lapply(list(A0, A), function(a) {
    l <- lecteurs_d03i(avec_date(D(NA)), a)
    if (is.character(l$r)) return(paste("erreur", x[1L], x[3L], l$r))
    r1 <- controler_base(avec_date(base_ref[[x[1L]]][[x[2L]]][i]), a, decl_r, conv_r)
    r2 <- controler_base(avec_date(D("2026-11-30")), a, decl_r, conv_r)
    co <- function(r, z) with(ligne(r$controles, z[1L], z[2L]), paste(colonne, identifiants))
    vapply(l$cles, function(k) {
      z <- strsplit(k, " ", fixed = TRUE)[[1L]]
      if ("D03i" %in% ligne(l$r$controles_non_executes, z[1L], z[2L])$cause) return("ecarte_D03i")
      if (identical(co(l$r, z), co(r1, z)) && identical(co(l$r, z), co(r2, z))) "determine" else paste("ECHEC", x[1L], x[3L], k)
    }, "", USE.NAMES = FALSE)
  }))
}))
verifier("M701, recensement : appels de .regle() qui lisent une colonne de D03i (D01b, D02a, D02b, D02c dont l'âge, D07b, D10b, D10c, D10d, D11a, D14, chevauchement) : aucune erreur interne ; verdict indépendant de la date ou ligne écartée, cause D03i ; au moins un cas de chaque sorte",
         length(recensement_d03i) > 0L && all(recensement_d03i %in% c("determine", "ecarte_D03i")) &&
           all(c("determine", "ecarte_D03i") %in% recensement_d03i))
# cause de l'ascendante (parente_non_determinee) : PR2, capital de DO1, est inscrite sous
# parente_non_determinee (DO1 de date d'ouverture refusée, D02c ; manquante avant le dictionnaire
# 1.6, devenue D03g à 60b) ; D13 sur SI1 (sans instruction) prend la cause de DO1, D02c. BE2 (DO1,
# part 0,5) membre de ME2, version unique sans date de saisie (D03g) : BE2 sous
# parente_non_determinee, somme_parts sur BE1 écarté, cause declaration_absente (celle de ME2)
r <- cb(avec(function(b) { b$dossiers$date_ouverture[1L] <- D("1900-01-01"); b$sinistres$date_instruction[1L] <- NA; b }), A0)
r2 <- cb(avec(function(b) { x <- rbind(b$beneficiaires, b$beneficiaires); x$id_beneficiaire[2L] <- "BE2"; x$part <- 0.5
                            x$id_membre[2L] <- "ME2"; b$beneficiaires <- x
                            f <- rbind(b$famille, b$famille); f$id_membre[2L] <- "ME2"; f$date_saisie[2L] <- NA; b$famille <- f; b }), A0)
verifier_egal("#40, cause de l'ascendante : D13 sur SI1 écarté par PR2 (parente DO1 non déterminée sous D02c), cause D02c ; somme_parts écarté par BE2 (parente ME2 non déterminée sous D03g), cause declaration_absente",
              list(nd_de(r)[grepl("prestations", nd_de(r))], co40(r, "D13"), ne40(r, "D13", "sinistres"),
                   nd_de(r2)[grepl("beneficiaires", nd_de(r2))], co40(r2, "somme_parts"), ne40(r2, "somme_parts", "beneficiaires")),
              list("prestations NA parente_non_determinee NA 1 PR2", character(0), "date_instruction D02c",
                   "beneficiaires NA parente_non_determinee NA 1 BE2", character(0), "part declaration_absente"))

# priorité des causes (γ) entre éléments (spécification v1.5, § 3.1) : BE2 non déterminé sous
# D03g (declaration_absente, rang 6) et BE3 sous D02c (cause directe, rang 3), même dossier :
# cause D02c (audit léger de #40, mutant « rang le plus élevé »)
r <- cb(avec(function(b) { be <- b$beneficiaires; be$part <- 0.5
                           x2 <- be; x2$id_beneficiaire <- "BE2"; x2$date_saisie <- D(NA)
                           x3 <- be; x3$id_beneficiaire <- "BE3"; x3$part <- 0.25; x3$date_saisie <- D("1800-01-01")
                           b$beneficiaires <- rbind(be, x2, x3); b }), A0)
verifier_egal("#40, priorité des causes (γ) : somme_parts écarté par BE2 (D03g, rang 6) et BE3 (D02c, rang 3) : cause D02c",
              ne40(r, "somme_parts", "beneficiaires"), "part D02c")
# départage à rang égal (spécification `donnees` v1.6, § 3.1, #59, critère C59-4 ; avant #59,
# l'ordre de vue$visibilite_non_determinee départageait, test df56f1b) : EV7 clôture « regle » de
# DO1 ; PR2 saisi le 9999-12-31 (D02c) et PR4 sans date de règlement, deux causes directes de
# rang 3 : D06 prend la plus petite dans l'ordre des codes du dictionnaire, quel que soit le rang
# de leurs rangées dans la vue ; cas miroir (PR2 sans date de règlement, PR4 saisi le
# 9999-12-31) : même cause ; les deux éléments sous le même code (PR2 et PR4 saisis le
# 9999-12-31) : D02c. Dictionnaire 1.6 (60b) : la date de règlement manquante relève de D03i
# (P18 (b), cause (γ) D03i, rang 3), non plus de manquant_obligatoire ; D02c précède D03i dans
# defauts.csv (avant 60b : manquant_obligatoire, de controles.csv, précédait D02c). Les deux
# causes arrivent à .cause_retenue() dans l'ordre de vue$visibilite_non_determinee interne :
# D02c (date_saisie) puis D03i (date_reglement) dans les trois premiers cas ; cas inverses (PR2
# réglé le 9999-12-31, D02c, et PR4 sans date de règlement, D03i, sur la même colonne) : D03i
# (rangée la première, M701) puis D02c. Un départage par le premier ou par le dernier candidat
# est donc vu (mutants de .cause_retenue() dans une copie de l'espace de noms, m1 de l'audit)
r40d <- function(saisie2, reglement2, saisie4, reglement4) cb(avec(function(b) {
  b <- w40$ev7(b)
  b$prestations$date_saisie[2L] <- saisie2; b$prestations$date_reglement[2L] <- reglement2
  p <- b$prestations[2L, ]; p$id_prestation <- "PR4"; p$date_reglement <- reglement4; p$date_saisie <- saisie4
  b$prestations <- rbind(b$prestations, p); b }), A0)
nd_r40d <- function(r) with(r$vue$visibilite_non_determinee, paste(table, motif, identifiants))
r <- r40d(D("9999-12-31"), D("2025-03-01"), D("2025-03-02"), D(NA))
r_miroir <- r40d(D("2025-03-01"), D(NA), D("9999-12-31"), D("2025-03-01"))
r_meme <- r40d(D("9999-12-31"), D("2025-03-01"), D("9999-12-31"), D("2025-03-01"))
r_inverse <- r40d(D("2025-03-01"), D("9999-12-31"), D("2025-03-01"), D(NA))
r_inverse_miroir <- r40d(D("2025-03-01"), D(NA), D("2025-03-01"), D("9999-12-31"))
verifier_egal("#59, C59-4 (réécrit de df56f1b ; 60b : D03i au lieu de manquant_obligatoire) : D06 écarté par PR2 (D02c) et PR4 (D03i), deux causes de rang 3 : cause D02c (ordre du dictionnaire) ; miroir (PR2 D03i, PR4 D02c) : D02c ; PR2 et PR4 sous D02c : D02c ; cas inverses (D02c et D03i sur date_reglement) : D02c",
              list(nd_r40d(r), ne40(r, "D06", "evenements"), nd_r40d(r_miroir), ne40(r_miroir, "D06", "evenements"),
                   nd_r40d(r_meme), ne40(r_meme, "D06", "evenements"), ne40(r_inverse, "D06", "evenements"),
                   ne40(r_inverse_miroir, "D06", "evenements")),
              list(c("prestations D02c PR2", "prestations D03i PR4"), "justificatif D02c",
                   c("prestations D02c PR4", "prestations D03i PR2"), "justificatif D02c",
                   "prestations D02c PR2;PR4", "justificatif D02c", "justificatif D02c", "justificatif D02c"))
c59_4_mutant <- function(choix) {
  env <- copie_ns()
  env$.cause_retenue <- function(causes, dico, ordre = NULL) {
    causes <- unique(causes[!is.na(causes)])
    if (length(causes) == 0L) NA_character_ else causes[if (choix == "premier") 1L else length(causes)]
  }
  vapply(list(c("9999-12-31", "2025-03-01", "2025-03-02", NA), c("2025-03-01", NA, "9999-12-31", "2025-03-01"),
              c("2025-03-01", "9999-12-31", "2025-03-01", NA), c("2025-03-01", NA, "2025-03-01", "9999-12-31")), function(x) {
    b <- w40$ev7(base_ref)
    b$prestations$date_saisie[2L] <- D(x[1L]); b$prestations$date_reglement[2L] <- D(x[2L])
    p <- b$prestations[2L, ]; p$id_prestation <- "PR4"; p$date_reglement <- D(x[4L]); p$date_saisie <- D(x[3L])
    b$prestations <- rbind(b$prestations, p)
    ne40(env$controler_base(b, A0), "D06", "evenements")
  }, "")
}
verifier_egal("#59, C59-4, mutants de .cause_retenue() (m1 de l'audit) : premier candidat : D03i sur les cas inverses ; dernier candidat : D03i sur le cas direct et son miroir ; chaque mutant est vu",
              list(c59_4_mutant("premier"), c59_4_mutant("dernier")),
              list(paste("justificatif", c("D02c", "D02c", "D03i", "D03i")), paste("justificatif", c("D03i", "D03i", "D02c", "D02c"))))
# somme_parts, raccourcis exacts et borne de l'énumération (avis d'`actuary`, .MAX_PARTS_ND) :
# BE1 visible de part `v`, bénéficiaires non déterminés (D03g) de parts `p` sur DO1 ; verdict
# de BE1 : "detecte", "ecarte" ou "non"
sp40 <- function(v, p, visibles = v) {
  r <- cb(avec(function(b) {
    be <- b$beneficiaires[rep(1L, length(visibles) + length(p)), ]
    be$id_beneficiaire <- sprintf("BX%03d", seq_len(nrow(be)))
    be$part <- c(visibles, p)
    be$date_saisie[length(visibles) + seq_along(p)] <- D(NA)
    b$beneficiaires <- be; b }), A0)
  if (nrow(ligne(r$controles_non_executes, "somme_parts", "beneficiaires")) > 0L) "ecarte"
  else if (nrow(ligne(r$controles, "somme_parts", "beneficiaires")) > 0L) "detecte" else "non"
}
# énumération brute : verdict de chaque sous-ensemble des parts non déterminées
brut40 <- function(v, p) {
  tol <- sqrt(.Machine$double.eps)
  x <- vapply(0:(2^length(p) - 1), function(m) abs(v + sum(p[bitwAnd(m, 2^(seq_along(p) - 1)) > 0]) - 1) > tol, NA)
  if (all(x)) "detecte" else if (!any(x)) "non" else "ecarte"
}
cas_brut <- list(list(0.5, c(0.3, 0.3, 0.3)), list(0.5, c(0.25, 0.25, 0.375)), list(0.125, c(0.5, 0.5, 0.25, 0.25)),
                 list(0.25, c(0.5, 0.5, 0.5, 0.125)), list(0.375, c(0.75, 0.75, 0.125, 0.125, 0.5)))
verifier_egal("#40, somme_parts : (i) cas résiduel à 21 bénéficiaires non déterminés (> .MAX_PARTS_ND = 20) : écarté ; (ii) 100 non déterminés sous les raccourcis (visibles 0,6 + 0,6 > 1 ; 0,5 + 100 × 0,001 < 1) : détecté, sans ligne ; (iii) cas résiduels sous le seuil : verdict de l'énumération brute",
              list(ns$.MAX_PARTS_ND, sp40(0.5, rep(0.3, 21L)), sp40(0.6, rep(0.01, 100L), visibles = c(0.6, 0.6)),
                   sp40(0.5, rep(0.001, 100L)),
                   vapply(cas_brut, function(k) sp40(k[[1L]], k[[2L]]), ""), vapply(cas_brut, function(k) brut40(k[[1L]], k[[2L]]), "")),
              list(20L, "ecarte", "detecte", "detecte",
                   vapply(cas_brut, function(k) brut40(k[[1L]], k[[2L]]), ""), c("detecte", "ecarte", "detecte", "detecte", "ecarte")))
# complexité de D01b avec lignes non déterminées (audit léger de #40) : n paires de prestations
# de même contenu, la copie sans date de saisie (D03g) précédant la ligne visible, à A0 ;
# travail de controler_base (travail_de(), sans horloge) de 500 à 2 000 paires multiplié par
# moins de 6 (linéaire : environ 4 ; parcours de tous les prédécesseurs : quadratique, 16)
perf01b <- function(n) avec(function(b) {
  x <- b$prestations[rep(1L, 2L * n), ]
  x$id_prestation <- sprintf("PZ%06d", seq_len(2L * n)); x$montant <- 100 + rep(seq_len(n), each = 2L)
  x$date_saisie <- rep(D(c(NA, "2024-06-01")), n); x$date_reglement <- D("2024-05-01")
  b$prestations <- x; b })
travail01b <- function(n) travail_de(ns$controler_base, perf01b(n), A0, ops = OPS_CB, sous = fonctions_de(ns))
verifier("#40, performance : D01b avec lignes non déterminées, travail de controler_base de 500 à 2 000 paires multiplié par moins de 6",
         travail01b(2000L) / travail01b(500L) < 6)
# W9 : batterie (c) du critère 6 (vérification, non preuve) : chaque élément non déterminé (ligne
# entière, partie de ligne, candidate de famille) est forcé dans la vue puis hors de la vue, ou
# chaque candidate tour à tour version valable, sur le contexte après la vue ; les règles V sont
# rejouées dans chaque état. Une ligne de la population est détectée si et seulement si elle
# l'est dans tous les états ; une règle (code, table) garde une ligne de controles_non_executes
# née de la règle V à trois valeurs si et seulement si une ligne y varie (colonne de la ligne non
# exécutée : colonne_ne, NA pour l'âge de D02c). Invariant : une cause declaration_absente
# ainsi née a ses déclarations dans declarations_requises (D02b ou D03g).
ctx40 <- function(b, arrete, declarations = NULL, conventions = NULL) {
  ctx <- ns$.contexte(b, d, list(date_extraction = A), arrete)
  ctx$declarations <- ns$lire_declarations(declarations, d)
  ctx$conventions <- ns$.lire_conventions(conventions)
  for (f in c(".regle_forme", ".regle_domaine", ".regle_cles", ".refus_induits", ".refus_regle_b", ".regle_p",
              ".construire_vue")) ns[[f]](ctx)
  ctx
}
copie40 <- function(ctx) list2env(as.list(ctx, all.names = TRUE), new.env(parent = emptyenv()))
# Appariement des règles non exécutées (#156) : une règle non exécutée est identifiée par (code,
# table, colonne), la colonne de sa ligne de controles_non_executes (colonne_ne : NA pour l'âge
# de D02c) ; sans la colonne, deux non-exécutions d'une même règle sur deux colonnes d'une table
# se confondaient. La clé est un code entier commun à toutes les listes comparées, calculé par
# .code_groupe() (sans paste(), #153) : une colonne NA n'égale que NA, jamais « NA » littéral.
# `impl` : non-exécutions de l'implémentation ; `etats` : liste de celles de chaque état forcé ;
# `varie` : règles dont une détection varie d'un état à l'autre (code, table, colonne) ; toutes
# en data.frame (code, table, colonne, cause ; `varie` sans cause). Rend les causes des
# non-exécutions propres à l'implémentation (absentes de tout état) et si ces règles sont
# exactement celles qui varient.
ne_df40 <- function(k) data.frame(code = vapply(k, `[[`, "", "code"), table = vapply(k, `[[`, "", "table"),
                                  colonne = vapply(k, function(x) x$colonne, NA_character_),
                                  cause = vapply(k, `[[`, "", "cause"), stringsAsFactors = FALSE)
ne_apparie40 <- function(impl, etats, varie) {
  listes <- c(list(impl, varie), etats)
  tout <- do.call(rbind, lapply(listes, `[`, c("code", "table", "colonne")))
  k <- split(ns$.code_groupe(unname(as.list(tout))),
             factor(rep(seq_along(listes), vapply(listes, nrow, 1L)), levels = seq_along(listes)))
  propres <- !(k[[1L]] %in% unlist(k[-(1:2)]))
  list(causes = impl$cause[propres], egal = setequal(k[[2L]], k[[1L]][propres]))
}
batterie_c40 <- function(b, arrete, declarations = NULL, conventions = NULL) {
  ctx0 <- ctx40(b, arrete, declarations, conventions)
  ev <- ns$.visibilite_a(ctx0, "vue")
  n0 <- length(ctx0$constats)
  ne0 <- length(ctx0$non_executes)
  tables <- setdiff(ctx0$tables, c("extraction", "adherents", "assures"))
  lignes <- list()
  for (t in tables) {
    if (!is.null(ctx0$refus_pv$tables[[t]])) next
    l <- which(is.na(ev$statut[[t]]))
    if (t == "famille" && !is.null(ev$candidate)) l <- setdiff(l, which(ev$candidate))
    for (i in l) lignes[[length(lignes) + 1L]] <- c(t, i)
  }
  parties <- list()
  for (t in c("contrats", "affiliations")) for (i in which(ctx0$partie_nd[[t]] & ctx0$retenu[[t]])) parties[[length(parties) + 1L]] <- c(t, i)
  membres <- if (is.null(ev$candidate)) list() else split(which(ev$candidate), ev$membre[ev$candidate])
  unite <- function(t, i) if (t == "famille") paste0("m:", ev$membre[i]) else as.character(i)
  pop <- lapply(stats::setNames(ctx0$tables, ctx0$tables), function(t) {
    x <- ctx0$retenu[[t]]
    if (t == "famille" && !is.null(ev$candidate)) x <- x | (ev$candidate & ev$statut$famille %in% TRUE)
    x
  })
  # colonne de la ligne non exécutée de la règle d'une détection : colonne_ne, NA pour l'âge de
  # D02c (détecté sous S ou X ; sa règle de domaine sous R garde la colonne)
  meta <- new.env()
  detections <- function(ctx) {
    k <- if (length(ctx$constats) > n0) ctx$constats[(n0 + 1L):length(ctx$constats)] else list()
    res <- list()
    for (x in k) {
      u <- vapply(x$lignes[pop[[x$table]][x$lignes]], function(i) unite(x$table, i), "")
      cle <- paste(x$code, x$table, x$colonne, x$traitement, sep = "|")
      meta[[cle]] <- c(x$code, x$table, if (x$code == "D02c" && x$traitement %in% c("S", "X")) NA_character_ else x$colonne)
      res[[cle]] <- sort(unique(c(res[[cle]], u)))
    }
    res
  }
  cles_ne <- function(ctx) {
    k <- if (length(ctx$non_executes) > ne0) ctx$non_executes[(ne0 + 1L):length(ctx$non_executes)] else list()
    ne_df40(k)
  }
  ci <- copie40(ctx0)
  ns$.regle_v(ci)
  d_impl <- detections(ci)
  ne_impl <- ne_df40(ci$non_executes[if (length(ci$non_executes) > ne0) (ne0 + 1L):length(ci$non_executes) else integer(0)])
  grille <- expand.grid(c(rep(list(c(FALSE, TRUE)), length(lignes) + length(parties)), lapply(membres, seq_along)))
  etats <- lapply(seq_len(max(1L, nrow(grille))), function(g) {
    ctx <- copie40(ctx0)
    ev2 <- ev
    for (t in names(ev2$statut)) if (t %in% tables) { x <- ev2$statut[[t]]; x[is.na(x)] <- FALSE; ev2$statut[[t]] <- x }
    retenu <- ctx0$retenu
    for (k in seq_along(lignes)) if (isTRUE(grille[g, k])) {
      t <- lignes[[k]][1L]; i <- as.integer(lignes[[k]][2L]); retenu[[t]][i] <- TRUE; ev2$statut[[t]][i] <- TRUE
    }
    for (k in seq_along(parties)) {
      t <- parties[[k]][1L]; i <- as.integer(parties[[k]][2L])
      ctx$partie_nd[[t]][i] <- FALSE
      if (is.null(ctx$partie_h[[t]])) ctx$partie_h[[t]] <- rep(NA_real_, nrow(ctx$base[[t]]))
      ctx$partie_h[[t]][i] <- as.numeric(arrete) + if (isTRUE(grille[g, length(lignes) + k])) 0 else 1
    }
    for (k in seq_along(membres)) {
      choisie <- membres[[k]][grille[g, length(lignes) + length(parties) + k]]
      retenu$famille[choisie] <- TRUE
      ev2$statut$famille[setdiff(membres[[k]], choisie)] <- FALSE
      ev2$statut$famille[choisie] <- TRUE
    }
    if (!is.null(ev2$candidate)) ev2$candidate[] <- FALSE
    # parties de ligne forcées : .valeurs_vue() lit `parties` de l'évaluation unique (#54) ; une
    # ligne retenue a la partie connue à sa date (fin forcée par partie_h), hors partie non déterminée
    for (p in ns$.PARTIES_LIGNE) {
      t <- p$table
      if (is.null(ev2$parties[[t]])) next
      dp <- as.numeric(ns$.valeurs(ctx, t, p$date))
      dh <- ctx$partie_h[[t]]
      if (!is.null(dh) && p$date == "date_saisie_fin") dp <- ifelse(is.na(dh), dp, dh)
      ev2$parties[[t]] <- ifelse(retenu[[t]], !(is.na(dp) | dp > as.numeric(arrete) | ctx$partie_nd[[t]]), ev2$parties[[t]])
    }
    ctx$retenu <- retenu
    ctx$visibilite_vue <- ev2
    ctx$lignes_nd <- list()
    ns$.regle_v(ctx)
    list(d = detections(ctx), ne = cles_ne(ctx))
  })
  cles <- unique(c(names(d_impl), unlist(lapply(etats, function(e) names(e$d)))))
  varie <- list()
  ok <- TRUE
  for (cle in cles) {
    u <- unique(c(d_impl[[cle]], unlist(lapply(etats, function(e) e$d[[cle]]))))
    toujours <- u[vapply(u, function(x) all(vapply(etats, function(e) x %in% e$d[[cle]], NA)), NA)]
    ok <- ok && setequal(toujours, d_impl[[cle]])
    if (!setequal(toujours, unique(unlist(lapply(etats, function(e) e$d[[cle]]))))) varie[[length(varie) + 1L]] <- meta[[cle]]
  }
  varie <- data.frame(code = vapply(varie, `[`, "", 1L), table = vapply(varie, `[`, "", 2L),
                      colonne = vapply(varie, `[`, NA_character_, 3L), stringsAsFactors = FALSE)
  ne <- ne_apparie40(ne_impl, lapply(etats, `[[`, "ne"), varie)
  requises <- vapply(ctx0$nd_p, function(k) k$motif, "")
  causes <- ne$causes
  ok && ne$egal &&
    (!any(causes == "declaration_absente") || any(c(requises, unlist(lapply(ctx0$lignes_nd, `[[`, "motif"))) %in% c("D02b", "D03g")))
}
w9 <- list(list(w40$W1, A0), list(w40$W2(D(NA)), A0), list(w40$W2(D("2025-03-01")), A0), list(v43$V11, A0),
           list(avec(function(b) { b <- w40$ev7(b); b$prestations$date_saisie[2L] <- NA; b }), A0),
           list(avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b$prestations$date_saisie[2L] <- NA; b }), A0),
           list(w40$fs(D(NA)), A0, s40, cv40), list(x40$part, A0), list(x40$d01b_connu, A0), list(r_gs2_b <- within(x40$gs, garanties_souscrites$date_effet[1L] <- D(NA)), A0),
           list(x40$d02c, A0, list(seuils = seuils40(0, 54)), cv40),
           list(avec(function(b) { b$dossiers$date_ouverture[1L] <- NA; b$sinistres$date_instruction[1L] <- NA; b }), A0),
           list(w40$W1, A))
verifier("W9 (#40, critère 6 (c)) : batterie de substitution des règles V (éléments non déterminés forcés dans la vue puis hors de la vue, candidates de famille tour à tour valables) : détection ssi dans tous les états, ligne de controles_non_executes ssi le verdict varie ; cause declaration_absente avec ses déclarations requises (bases W1 à W6, formes, extraction)",
         all(vapply(w9, function(k) batterie_c40(k[[1L]], k[[2L]], if (length(k) > 2L) k[[3L]], if (length(k) > 3L) k[[4L]]), NA)))
# #156, témoins de l'appariement des règles non exécutées : la clé comprend la colonne. Une même
# règle X1 non exécutée sur deux colonnes (a, b) d'une table t, la non-exécution sur a figurant
# aussi dans un état forcé, celle sur b propre à l'implémentation (cause c2) : (i) la règle varie
# sur b : l'appariement est exact (ancienne clé (code, table) : propres vides, verdict faux) ;
# (ii) rien ne varie : la non-exécution propre sur b est un défaut de l'implémentation (ancienne
# clé : propres vides = varie vide, verdict vrai à tort) ; (iii) colonne NA (âge de D02c) et
# colonne littérale « NA » : deux règles distinctes
ne_ancienne40 <- function(impl, etats, varie) {
  cle <- function(x) paste(x$code, x$table, sep = "|")
  propres <- setdiff(cle(impl), unlist(lapply(etats, cle)))
  list(causes = impl$cause[cle(impl) %in% propres], egal = setequal(unique(cle(varie)), propres))
}
ne_t40 <- function(code, table, colonne, cause = NA_character_)
  data.frame(code = code, table = table, colonne = colonne, cause = cause, stringsAsFactors = FALSE)
ne_impl40 <- ne_t40("X1", "t", c("a", "b"), c("c1", "c2"))
ne_etat40 <- list(ne_t40("X1", "t", "a", "c1"), ne_t40("X1", "t", "a")[0L, ])
ne_varie_b40 <- ne_t40("X1", "t", "b")
ne_varie_0 <- ne_t40("X1", "t", "a")[0L, ]
ne_na_impl40 <- ne_t40("D02c", "t", NA_character_, "c3")
ne_na_etat40 <- list(ne_t40("D02c", "t", "NA", "c3"))
verifier_egal("#156 : appariement des règles non exécutées par (code, table, colonne) : (i) règle sur a et b, b propre et variable : exact, cause c2 (ancienne clé : propres vides, verdict faux) ; (ii) rien ne varie : défaut (ancienne clé : vrai à tort) ; (iii) colonne NA contre « NA » littéral : propre",
              list(ne_apparie40(ne_impl40, ne_etat40, ne_varie_b40), ne_ancienne40(ne_impl40, ne_etat40, ne_varie_b40),
                   ne_apparie40(ne_impl40, ne_etat40, ne_varie_0)$egal, ne_ancienne40(ne_impl40, ne_etat40, ne_varie_0)$egal,
                   ne_apparie40(ne_na_impl40, ne_na_etat40, ne_t40("D02c", "t", NA_character_)),
                   ne_apparie40(ne_na_impl40, list(ne_t40("D02c", "t", NA_character_, "c3")), ne_t40("D02c", "t", "a")[0L, ])),
              list(list(causes = "c2", egal = TRUE), list(causes = character(0), egal = FALSE),
                   FALSE, TRUE,
                   list(causes = "c3", egal = TRUE),
                   list(causes = character(0), egal = TRUE)))

section("donnees : départage à rang égal des causes, indépendant de l'ordre d'exécution (#59 ; spécification `donnees` v1.6, § 3.1 et § 2.2, B.5 et (b) ; critères C59-1 à C59-6)")

# ordre déclaré (spécification `donnees` v1.6, § 3.1, « position ») : codes de controles.csv puis
# de defauts.csv dans l'ordre des fichiers ; liste écrite à 82b02c8 dans la spécification
# (ordre59, 42 codes, sous-cas lettrés de D10 après leur parent), étendue par le dictionnaire 1.6
# (spécification `donnees` v1.9, § 9.1 et § 9.6 : vue_empechee après refus_induit,
# parente_posterieure après somme_parts, D03i après D03h, D07a à D07c après D07, D11a à D11c après
# D11, sous-cas lettrés devenus lignes de defauts.csv) ; critère : ordre relatif des 42 codes
# existants inchangé. Dérivé des fichiers : un dictionnaire aux lignes de controles.csv et de
# defauts.csv inversées donne l'ordre inversé de chaque fichier.
ordre59 <- c("colonne_absente", "colonne_inconnue", "type_incompatible", "manquant_obligatoire", "hors_domaine", "chaine_vide",
             "chevauchement", "table_conditionnelle_absente", "refus_induit", "somme_parts", "D01a", "D01b", "D02a", "D02b",
             "D02c", "D03a", "D03b", "D03c", "D03d", "D03e", "D03f", "D03g", "D03h", "D04a", "D04b", "D05", "D06", "D07", "D08",
             "D09", "D10", "D10a", "D10b", "D10c", "D10d", "D10e", "D10f", "D10h", "D11", "D12", "D13", "D14")
ordre16 <- c("colonne_absente", "colonne_inconnue", "type_incompatible", "manquant_obligatoire", "hors_domaine", "chaine_vide",
             "chevauchement", "table_conditionnelle_absente", "refus_induit", "vue_empechee", "somme_parts", "parente_posterieure",
             "D01a", "D01b", "D02a", "D02b", "D02c", "D03a", "D03b", "D03c", "D03d", "D03e", "D03f", "D03g", "D03h", "D03i", "D04a",
             "D04b", "D05", "D06", "D07", "D07a", "D07b", "D07c", "D08", "D09", "D10", "D10a", "D10b", "D10c", "D10d", "D10e",
             "D10f", "D10h", "D11", "D11a", "D11b", "D11c", "D12", "D13", "D14")
d59 <- d
d59$controles <- d59$controles[rev(seq_len(nrow(d59$controles))), , drop = FALSE]
d59$defauts <- d59$defauts[rev(seq_len(nrow(d59$defauts))), , drop = FALSE]
verifier_egal("#59 : ordre des codes du dictionnaire (.ordre_codes()) = liste de la spécification v1.6 étendue par le dictionnaire 1.6 (51 codes ; ordre relatif des 42 codes de la v1.6 inchangé) ; dérivé des fichiers (lignes inversées : ordre inversé de chaque fichier)",
              list(ns$.ordre_codes(d), ns$.ordre_codes(d)[ns$.ordre_codes(d) %in% ordre59], ns$.ordre_codes(d59)),
              list(ordre16, ordre59, c(rev(ordre16[1:12]), rev(ordre16[-(1:12)]))))

# C59-1 (exact) : .dedoublonner_non_executes() rend un résultat identical() sous toute
# permutation de ses lignes ; jeu de 5 lignes d'une clé (rangs 3 et 7 ; au rang 3 un défaut de
# forme, un refus de portée table, deux refus de valeur) : les 120 permutations ; jeu de 12
# lignes sur trois clés : 200 permutations tirées sous une graine locale explicite
# (Mersenne-Twister, Inversion, Rejection ; état du générateur rétabli ensuite)
permutations59 <- function(n) {
  if (n == 1L) return(list(1L))
  do.call(c, lapply(permutations59(n - 1L), function(p) lapply(0:(n - 1L), function(i) append(p, n, after = i))))
}
ne59 <- function(code, table, colonne, causes) data.frame(code = code, table = table, colonne = colonne, cause = causes,
                                                          stringsAsFactors = FALSE)
jeu59a <- ne59("D02c", "assures", NA_character_, c("refus_induit", "D01a", "hors_domaine", "type_incompatible", "D02c"))
jeu59b <- rbind(ne59("D02c", "assures", NA_character_,
                     c("declaration_absente", "D02c", "manquant_obligatoire", "D01a", "refus_induit", "D10a")),
                ne59("D02a", "contrats", "date_fin", c("age_non_defini", "D10h", "D10", "D09")),
                ne59("D06", "evenements", "justificatif", c("non_lisible", "type_incompatible")))
tirages59 <- local({
  ancien <- if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) get(".Random.seed", envir = globalenv())
  on.exit(if (is.null(ancien)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", ancien, envir = globalenv()))
  set.seed(59L, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  lapply(1:200, function(k) sample.int(nrow(jeu59b)))
})
invariant59 <- function(jeu, perms) {
  ref <- ns$.dedoublonner_non_executes(jeu, d)
  list(ref = ref, invariant = all(vapply(perms, function(p) identical(ns$.dedoublonner_non_executes(jeu[p, , drop = FALSE], d), ref), NA)),
       nombre = length(unique(perms)))
}
c59a <- invariant59(jeu59a, permutations59(5L))
c59b <- invariant59(jeu59b, tirages59)
verifier_egal("#59, C59-1 : .dedoublonner_non_executes() identical() sous les 120 permutations du jeu de 5 lignes (cause type_incompatible, défaut de forme) et sous 200 permutations tirées (graine 59) du jeu de 12 lignes (D09 avant D10 et D10h ; manquant_obligatoire avant D01a, D02c et D10a ; non_lisible, rang 2) ; une ligne par clé, dans l'ordre du bilan",
              list(c59a$invariant, c59a$nombre, c59a$ref, c59b$invariant, c59b$nombre, c59b$ref),
              list(TRUE, 120L, ne59("D02c", "assures", NA_character_, "type_incompatible"), TRUE, 200L,
                   rbind(ne59("D02a", "contrats", "date_fin", "D09"), ne59("D02c", "assures", NA_character_, "manquant_obligatoire"),
                         ne59("D06", "evenements", "justificatif", "non_lisible"))))

# C59-2 : règle B exécutée en partie, site 1 (evenements.date_effet, qui lit type_evenement et
# motif) : EV3 d'effet 2027-03-01 (après l'extraction), type et motif refusés pour leur valeur,
# à A ; type zzz (hors_domaine) et motif vide (chaine_vide seul depuis #123 ; avant : chaine_vide
# et hors_domaine), puis les refus échangés (type vide : chaine_vide ; motif zzz : hors_domaine) :
# cause hors_domaine dans les deux cas, plus petit code des refus de valeur des colonnes lues
# (avant #59 : le refus de la première colonne lue, type_evenement, soit chaine_vide dans le
# second cas)
c59_2 <- function(type, motif) {
  r <- cb(avec(function(b) { b$evenements$type_evenement[3L] <- type; b$evenements$motif[3L] <- motif
                             b$evenements$date_effet[3L] <- D("2027-03-01"); b }), A)
  list(paste(r$refus_tables$colonne, r$refus_tables$motif, r$refus_tables$identifiants),
       ligne(r$controles_non_executes, "D02c", "evenements", "date_effet")$cause)
}
verifier_egal("#59, C59-2 : site 1, EV3 écartée par deux refus de valeur de codes différents sur type_evenement et motif : cause hors_domaine (plus petit code), refus échangés compris (avant #59 : chaine_vide, refus de la première colonne lue)",
              list(c59_2("zzz", ""), c59_2("", "zzz")),
              list(list(c("type_evenement hors_domaine EV3", "motif chaine_vide EV3"), hd),
                   list(c("type_evenement chaine_vide EV3", "motif hors_domaine EV3"), hd)))

# #123 : une chaîne vide ne reçoit que chaine_vide ; pour les autres règles de domaine de sa
# propre colonne (auto-lecture), elle n'est ni une valeur présente ni un manquant
# (spécification `donnees` v1.7, § 2.2, B.4, « Chaîne vide » ; avant #123 : hors_domaine en plus)
cons123 <- function(f, table, colonne) {
  x <- cb(avec(f))$controles
  x <- x[x$table == table & x$colonne %in% colonne, , drop = FALSE]
  paste(x$code, x$identifiants)
}
# C123-1 : motif vide, sous chacun des six types de la base (liste fermée des motifs du type)
verifier_egal("#123, C123-1 : evenements.motif \"\" sous chacun des six types d'événements : chaine_vide seul (avant #123 : hors_domaine en plus, liste des motifs du type)",
              lapply(1:6, function(i) cons123(function(b) { b$evenements$motif[i] <- ""; b }, "evenements", "motif")),
              as.list(paste0("chaine_vide EV", 1:6)))
# C123-3 : collège vide d'une garantie d'un contrat individuel (GS4, CT2) ; situation vide d'un
# membre conjoint ; colonne C hors de sa condition (contrats.motif_fin sans date_fin) ;
# C123-4 : la même colonne sous sa condition (date_fin renseignée) : chaine_vide seul, sans
# manquant_obligatoire (inchangé)
verifier_egal("#123, C123-3 et C123-4 : \"\" dans garanties_souscrites.college d'un contrat individuel, dans famille.situation d'un conjoint, dans contrats.motif_fin hors de sa condition puis sous sa condition : chaine_vide seul (avant #123 : hors_domaine en plus dans les trois premiers cas)",
              list(cons123(function(b) { b$garanties_souscrites$college[4L] <- ""; b }, "garanties_souscrites", "college"),
                   cons123(function(b) { b$famille$lien <- "conjoint"; b$famille$situation <- ""; b }, "famille", "situation"),
                   cons123(function(b) { b$contrats$motif_fin[1L] <- ""; b }, "contrats", "motif_fin"),
                   cons123(function(b) { b$contrats$motif_fin[1L] <- ""; b$contrats$date_fin[1L] <- D("2026-06-30"); b },
                           "contrats", "motif_fin")),
              list("chaine_vide GS4", "chaine_vide ME1|2025-02-01", "chaine_vide CT1", "chaine_vide CT1"))
# colonne C sous une condition inconnue : EV3 de type zzz (hors_domaine) et de
# source_information vide, à A ; une chaîne vide n'étant ni présente ni manquante, la règle
# hors_domaine de la colonne conditionnelle rend un verdict faux déterminé : aucune ligne
# partielle (avant #123 : ligne (hors_domaine, evenements, source_information), cause hors_domaine)
r <- cb(avec(function(b) { b$evenements$type_evenement[3L] <- "zzz"; b$evenements$source_information[3L] <- ""; b }), A)
x <- r$controles_non_executes
verifier_egal("#123 : EV3 de type zzz et de source_information \"\", condition inconnue : deux refus de valeur, aucune ligne partielle (hors_domaine, evenements, source_information) (avant #123 : cause hors_domaine)",
              list(refus_de_b(r), nrow(x[x$code == hd & x$table == "evenements" & x$colonne %in% "source_information", , drop = FALSE])),
              list(c("evenements type_evenement hors_domaine ligne EV3", "evenements source_information chaine_vide ligne EV3"), 0L))
# clé étrangère "" face à une clé primaire "" (copie d'une ligne de la table visée sous
# l'identifiant "") : une chaîne vide ne s'apparie à aucune ligne, comme une clé manquante
# (.index_jointure() ; spécification `donnees` v1.7, § 2.2, B.4, « Chaîne vide » et « Clé
# manquante ») ; la cellule ne reçoit que chaine_vide (avant : hors_domaine, D10h ou D10a en
# plus, lus sur la ligne d'identifiant "")
cle_vide_123 <- list(
  list(function(b) { b$evenements$id_dossier[4L] <- ""; b$dossiers <- rbind(b$dossiers, transform(b$dossiers[3L, ], id_dossier = "")); b },
       "evenements", "id_dossier"),
  list(function(b) { b$famille$id_sinistre <- ""; b$sinistres <- rbind(b$sinistres, transform(b$sinistres[2L, ], id_sinistre = "", id_assure = "AS2")); b },
       "famille", "id_sinistre"),
  list(function(b) { b$evenements$id_rente[6L] <- ""; b$rentes <- rbind(b$rentes, transform(b$rentes[1L, ], id_rente = "", id_dossier = "DO1")); b },
       "evenements", "id_rente"),
  list(function(b) { b$prestations$id_rente[3L] <- ""; b$rentes <- rbind(b$rentes, transform(b$rentes[1L, ], id_rente = "", id_dossier = "DO1")); b },
       "prestations", "id_rente"),
  list(function(b) { b$victimes$id_sinistre <- ""; b$victimes$id_assure <- "AS1"
                     b$sinistres <- rbind(b$sinistres, transform(b$sinistres[2L, ], id_sinistre = "", id_assure = "AS2")); b },
       "victimes", "id_sinistre"),
  list(function(b) { b$rentes$id_dossier <- ""; b$dossiers <- rbind(b$dossiers, transform(b$dossiers[1L, ], id_dossier = "")); b },
       "rentes", "id_dossier"),
  list(function(b) { b$prestations$id_dossier[3L] <- ""; b$dossiers <- rbind(b$dossiers, transform(b$dossiers[1L, ], id_dossier = "")); b },
       "prestations", c("id_dossier", "type_prestation")),
  # clé primaire "" en double aux lignes divergentes (copies de DO1 et de DO3 sous "" ; audit M-1) :
  # aucune occurrence lue, pas plus que la première (avant : D10a, garantie lue sur les occurrences)
  list(function(b) { b$rentes$id_dossier <- ""
                     b$dossiers <- rbind(b$dossiers, transform(b$dossiers[1L, ], id_dossier = ""), transform(b$dossiers[3L, ], id_dossier = ""))
                     b },
       "rentes", "id_dossier"))
verifier_egal("#123, clé étrangère \"\" face à une clé primaire \"\" : chaine_vide seul sur evenements.id_dossier, famille.id_sinistre, evenements.id_rente, prestations.id_rente, victimes.id_sinistre, rentes.id_dossier (clé primaire \"\" unique, puis en double aux lignes divergentes), et aucun D10a de prestations.type_prestation (avant : hors_domaine, D10h ou D10a en plus)",
              lapply(cle_vide_123, function(k) cons123(k[[1L]], k[[2L]], k[[3L]])),
              list("chaine_vide EV4", "chaine_vide ME1|2025-02-01", "chaine_vide EV6", "chaine_vide PR3", "chaine_vide VI1",
                   "chaine_vide RE1", "chaine_vide PR3", "chaine_vide RE1"))
# Une clé "" suit la règle de la clé manquante, primaire ou étrangère (spécification `donnees`
# v1.7, § 2.2, B.4, « Chaîne vide », erratum du 15 novembre 2026, décision du mainteneur ;
# .cle_manquante()) : aucun appariement, et une règle qui lit par cette clé y lit une valeur
# absente et connue, sans écarter la ligne. Constats d'une table (code, colonne, identifiants)
# et ses lignes de refus (motif, colonne, nombre, nombre_visibles, identifiants, nombre_dossiers).
constats_123 <- function(f, table, arrete = A) {
  x <- cb(avec(f), arrete)$controles
  x <- x[x$table == table, , drop = FALSE]
  paste(x$code, x$colonne, x$identifiants)
}
refus_123 <- function(f, table, arrete = A) {
  x <- cb(avec(f), arrete)$refus_tables
  x <- x[x$table == table, , drop = FALSE]
  paste(x$motif, x$colonne, x$nombre, x$nombre_visibles, x$identifiants, x$nombre_dossiers)
}
# ligne PR3 entière (réserve R3 d'`actuary`) : tous les constats de prestations et leurs lignes de
# refus, sous prestations.id_dossier "" de PR3 face au dossier "" (copie de DO1)
verifier_egal("#123, R3 : PR3 d'id_dossier \"\" face au dossier \"\" : constats de prestations (chaine_vide seul sur PR3, et le refus induit des trois prestations par le dossier \"\") et lignes de refus (PR3 rattachée à aucun dossier ; refus induit : deux dossiers) (avant : hors_domaine sur prestations.id_rente, nombre_dossiers 1 et 3)",
              list(constats_123(cle_vide_123[[7L]][[1L]], "prestations"), refus_123(cle_vide_123[[7L]][[1L]], "prestations")),
              list(c("refus_induit NA PR1;PR2;PR3", "chaine_vide id_dossier PR3"),
                   c("refus_induit NA 3 3 PR1;PR2;PR3 2", "chaine_vide id_dossier 1 1 PR3 0")))
# R1 (a), entrée existentielle (.existe_kleene(), .existe3() : garantie décès du contrat) : CT2
# d'identifiant "" et sans date_terme, GS4 d'id_contrat "" ; témoin CTX (clé renseignée :
# manquant_obligatoire sur date_terme)
r1a_123 <- function(id) constats_123(function(b) { b$contrats$id_contrat[2L] <- id; b$contrats$date_terme[2L] <- NA
                                                   b$garanties_souscrites$id_contrat[4L] <- id; b }, "contrats")
verifier_egal("#123, R1 (a) : contrat \"\" sans date_terme, garantie souscrite GS4 de contrat \"\" : chaine_vide seul, la garantie décès n'est pas appariée (avant : manquant_obligatoire sur date_terme) ; témoin CTX inchangé",
              list(r1a_123(""), r1a_123("CTX")), list("chaine_vide id_contrat ", "manquant_obligatoire date_terme CTX"))
# R1 (b), rattachement de l'enjeu (.paires()) : un bénéficiaire d'id_dossier "" face au dossier ""
# n'est rattaché à aucun dossier (avant : nombre_dossiers 1)
verifier_egal("#123, R1 (b) : BE1 d'id_dossier \"\" face au dossier \"\" (copie de DO1) : nombre_dossiers 0 (avant : 1)",
              refus_123(function(b) { b$beneficiaires$id_dossier[1L] <- ""
                                      b$dossiers <- rbind(b$dossiers, transform(b$dossiers[1L, ], id_dossier = "")); b }, "beneficiaires"),
              c("refus_induit NA 1 1 BE1 0", "chaine_vide id_dossier 1 1 BE1 0"))
# R1 (c), règles B qui comparent deux clés (.cle3()) : une clé "" vaut clé manquante, lue telle
# quelle (colonne locale) ou jointe (valeur de la ligne visée) ; la règle ne détecte rien
r1c_123 <- list(
  list(function(b) { b$prestations$id_dossier[3L] <- ""; b }, "prestations"),       # hors_domaine prestations.id_rente, locale
  list(function(b) { b$rentes$id_dossier[1L] <- ""; b }, "prestations"),            # id. jointe ; refus induit de RE1
  list(function(b) { b$evenements$id_dossier[6L] <- ""; b }, "evenements"),         # hors_domaine evenements.id_rente, locale
  list(function(b) { b$rentes$id_dossier[1L] <- ""; b }, "evenements"),             # id. jointe
  list(function(b) { b$evenements$id_sinistre[4L] <- ""; b }, "evenements"),        # hors_domaine evenements.id_dossier, locale
  list(function(b) { b$dossiers$id_sinistre[1L] <- ""; b }, "evenements"),          # id. jointe
  list(function(b) { b$famille$id_assure[1L] <- ""; b }, "famille"),                # hors_domaine famille.id_sinistre, locale
  list(function(b) { b$sinistres$id_assure[1L] <- ""; b }, "famille"),              # id. jointe
  list(function(b) { b$victimes$id_sinistre <- "SI1"; b$victimes$id_assure <- ""; b }, "victimes"),   # D10h victimes, locale
  list(function(b) { b$victimes$id_sinistre <- "SI1"; b$victimes$id_assure <- "AS1"; b$sinistres$id_assure[1L] <- ""; b },
       "victimes"))                                                                   # id. jointe
verifier_egal("#123, R1 (c) : clé \"\" comparée par hors_domaine (prestations.id_rente, evenements.id_rente, evenements.id_dossier, famille.id_sinistre) et D10h (victimes.id_sinistre), lue sur la ligne ou jointe : aucune détection (avant : hors_domaine ou D10h sur la ligne)",
              lapply(r1c_123, function(k) constats_123(k[[1L]], k[[2L]])),
              list("chaine_vide id_dossier PR3", "refus_induit NA PR1;PR2;PR3", "chaine_vide id_dossier EV6",
                   "refus_induit NA EV1;EV2;EV3;EV4;EV5;EV6", "chaine_vide id_sinistre EV4", "refus_induit NA EV1;EV2;EV3;EV4;EV5;EV6",
                   "chaine_vide id_assure ME1|2025-02-01", "refus_induit NA ME1|2025-02-01", "chaine_vide id_assure VI1",
                   "refus_induit NA VI1"))
# Date de la parente (.date_parente()) et fille saisie avant sa parente (.avant_parente3(),
# D02b) : une clé "" n'a pas de parente, pas même une parente de clé "" (réserve R-d
# d'`actuary`) ; fille saisie le 2019-06-01, parentes "" (2020-01-01) et A (2021-01-01) ; dans le
# second cas, la date de la parente "" est inconnue
verifier_egal("#123, .date_parente() : clés \"\", A et NA face aux parentes \"\" et A : NA, date de A, NA (avant : la date de la parente \"\")",
              ns$.date_parente(c("", "A", NA), c("", "A"), D(c("2020-01-01", "2021-01-01"))), c(NA, 18628, NA))
verifier_egal("#123, .avant_parente3() : fille de clé \"\" saisie avant la parente \"\" : faux, connue ou non la date de la parente (avant : vrai, puis inconnu) ; fille de clé A : vrai",
              list(ns$.avant_parente3(as.numeric(D(rep("2019-06-01", 3L))), rep(FALSE, 3L), c("", "A", NA), c("", "A"),
                                      D(c("2020-01-01", "2021-01-01")), c(FALSE, FALSE)),
                   ns$.avant_parente3(as.numeric(D(rep("2019-06-01", 2L))), c(FALSE, FALSE), c("", "A"), c("", "A"),
                                      D(c(NA, "2021-01-01")), c(TRUE, FALSE))),
              list(c(FALSE, TRUE, FALSE), c(FALSE, TRUE)))
# Recensement (même règle, sites de la visibilité et de l'enjeu ; témoin : la clé manquante) :
# - adhérent et assuré visibles s'ils sont référencés par une ligne visible : une référence ""
#   ne vise pas l'adhérent ou l'assuré "" (à A0 ; avant : nombre_visibles 1, et 3 et 1 dossiers) ;
# - règle 1 : EV4 de dossier "" ne suit pas le dossier "" ouvert après A0 (orpheline : sa propre
#   visibilité ; avant : invisible, nombre_visibles 0 et 5 du refus induit) ;
# - version valable de famille : deux versions d'identifiant "" sont deux membres (avant : un
#   membre, la version la plus ancienne non valable : nombre_visibles 1) ;
# - rattachement d'un événement sans dossier par son sinistre : EV2 d'id_dossier "" est
#   rattaché par SI2 (avant : aucun dossier) ;
# - rattachement d'une affiliation : contrat "" de AF1 face au contrat "" de GS1 (DO1) : aucun
#   dossier (avant : 1)
rec_123 <- list(
  refus_123(function(b) { b$contrats$id_adherent[1L] <- ""; b$adherents <- rbind(b$adherents, transform(b$adherents[1L, ], id_adherent = "")); b },
            "adherents", A0),
  refus_123(function(b) { b$sinistres$id_assure[2L] <- ""; b$assures <- rbind(b$assures, transform(b$assures[1L, ], id_assure = "")); b },
            "assures", A0),
  refus_123(function(b) { b$evenements$id_dossier[4L] <- ""
                          b$dossiers <- rbind(b$dossiers, transform(b$dossiers[1L, ], id_dossier = "", date_ouverture = D("2025-12-01"))); b },
            "evenements", A0),
  refus_123(function(b) { b$famille <- rbind(b$famille, b$famille); b$famille$id_membre <- ""; b$famille$date_saisie[2L] <- D("2025-03-01"); b },
            "famille"),
  refus_123(function(b) { b$evenements$id_dossier[2L] <- ""; b }, "evenements"),
  refus_123(function(b) { b$affiliations$id_contrat <- ""; b$garanties_souscrites$id_contrat[1L] <- ""; b }, "affiliations"))
verifier_egal("#123, recensement : référence \"\" d'un adhérent ou d'un assuré, règle 1 de la visibilité, version valable de famille, rattachement par le sinistre et rattachement d'une affiliation : une clé \"\" ne s'apparie à rien (avant : adhérent et assuré visibles et rattachés, EV4 invisible, une version valable sur deux, EV2 et AF1 non rattachés ou rattachés à tort)",
              rec_123,
              list("chaine_vide id_adherent 1 0  0", "chaine_vide id_assure 1 0  0",
                   c("refus_induit NA 6 6 EV1;EV2;EV3;EV4;EV5;EV6 3", "chaine_vide id_dossier 1 1 EV4 2"),
                   "chaine_vide id_membre 2 2 |2025-02-01;|2025-03-01 2", "chaine_vide id_dossier 1 1 EV2 1",
                   c("refus_induit NA 1 1 AF1 0", "chaine_vide id_contrat 1 1 AF1 0")))
# Sinistre payé (règle B manquant_obligatoire de evenements.motif) : EV3, sortie sans motif, et
# DO3 (seul dossier de SI2, payé par PR1) de sinistre "" : EV3 n'est pas « payé » par
# l'appariement de "" à "", aucun manquant_obligatoire (avant : 1 ligne) ; témoin : NA
paye_123 <- function(z) {
  r <- cb(avec(function(b) { b$evenements$motif[3L] <- NA; b$evenements$id_sinistre[3L] <- z; b$dossiers$id_sinistre[3L] <- z; b }))
  nrow(refus(r, "manquant_obligatoire", "evenements", "motif"))
}
verifier_egal("#123, sinistre payé (règle B, manquant_obligatoire de evenements.motif) : sortie sans motif de sinistre \"\" face au dossier payé de sinistre \"\" : aucun refus, comme avec NA (avant : manquant_obligatoire)",
              list(paye_123(""), paye_123(NA_character_)), list(0L, 0L))
# D05 (règle V) : site non atteint par une base (une clé "" de evenements.id_sinistre ou de
# dossiers.id_sinistre refuse sa table en portée table ; D05, qui les lit, est bloquée) : appel
# interne de .regle_v_clotures() sur le contexte de la vue de la base de référence à A, motif de
# EV3 (sortie) ôté, sinistre de EV3 et de DO3 (payé) remplacés : D05 détecte EV3 avec "" comme
# avec NA (avant : EV3 « payé » par l'appariement de "" à "", aucune détection) ; SI2 : payé
d05_123 <- function(z) {
  ctx <- copie40(ns$vue_a_date(base_ref, A, NULL, NULL)$ctx)
  ctx$base$evenements$motif[3L] <- NA
  ctx$base$evenements$id_sinistre[3L] <- z
  ctx$base$dossiers$id_sinistre[3L] <- z
  n0 <- length(ctx$constats)
  ns$.regle_v_clotures(ctx)
  k <- ctx$constats[seq_len(length(ctx$constats) - n0) + n0]
  as.integer(unlist(lapply(k, function(x) if (x$code == "D05") x$lignes)))
}
verifier_egal("#123, D05 (appel interne) : sortie sans motif de sinistre \"\" face au dossier payé de sinistre \"\" : détectée, comme avec NA (avant : non détectée) ; sinistre SI2 apparié : non détectée",
              list(d05_123(""), d05_123(NA_character_), d05_123("SI2")), list(3L, 3L, integer(0)))
# etats_a_date() et segments_vue() (lecteurs de la vue, B2) : à l'arrêté égal à l'extraction, la
# vue retient aussi les lignes d'une table refusée en portée table (vue totale) ; une clé "" n'y
# s'apparie à rien, comme NA (témoin). Garantie souscrite "" de DO1 et de GS1 : DO1 sans code de
# garantie, hors des états et des unités (avant : DO1 décès) ; sinistre "" de DO1, DO2 et SI1 :
# DO1 sans état ni année de survenance (avant : deces, 2025) ; contrat "" de GS1 et de CT1 : aucune
# unité contrat "" (avant : une), DO1 sans nature de contrat (avant : collectif_obligatoire)
vue_123 <- function(f, z) {
  v <- ns$vue_a_date(avec(function(b) f(b, z)), A, NULL, NULL)
  list(etats = ns$etats_a_date(v, "deces", "engagement"),
       segments = ns$segments_vue(v, list(c = list(regle = "contrat"), n = list(regle = "nature_contrat"),
                                          a = list(regle = "annee_survenance")),
                                 data.frame(garantie = "deces", famille = c("engagement", "risque_en_cours"),
                                            unite = c("dossiers", "contrats"), stringsAsFactors = FALSE)))
}
seg_123 <- function(s, regle, dossier) s$segment[s$segmentation == regle & s$id_dossier %in% dossier]
v_gs <- lapply(list("", NA_character_), function(z) vue_123(function(b, z) {
  b$dossiers$id_garantie_souscrite[1L] <- z; b$garanties_souscrites$id_garantie_souscrite[1L] <- z; b }, z))
v_si <- lapply(list("", NA_character_), function(z) vue_123(function(b, z) {
  b$dossiers$id_sinistre[1:2] <- z; b$sinistres$id_sinistre[1L] <- z; b }, z))
v_ct <- lapply(list("", NA_character_), function(z) vue_123(function(b, z) {
  b$garanties_souscrites$id_contrat[1L] <- z; b$contrats$id_contrat[1L] <- z; b }, z))
verifier_egal("#123, etats_a_date(), garantie souscrite \"\" du dossier face à la garantie souscrite \"\" : aucun état, comme avec NA (avant : DO1 décès)",
              lapply(v_gs, function(x) x$etats$id_dossier), list(character(0), character(0)))
verifier_egal("#123, segments_vue(), garantie souscrite \"\" du dossier face à la garantie souscrite \"\" : DO1 n'est pas une unité, comme avec NA (avant : une unité par segmentation)",
              lapply(v_gs, function(x) sum(x$segments$id_dossier %in% "DO1")), list(0L, 0L))
verifier_egal("#123, etats_a_date(), sinistre \"\" du dossier face au sinistre \"\" : DO1 sans état, comme avec NA (avant : deces)",
              lapply(v_si, function(x) x$etats$etat[x$etats$id_dossier == "DO1"]), list(NA_character_, NA_character_))
verifier_egal("#123, segments_vue(), annee_survenance, sinistre \"\" du dossier face au sinistre \"\" : DO1 sans année, comme avec NA (avant : 2025)",
              lapply(v_si, function(x) seg_123(x$segments, "a", "DO1")), list(NA_character_, NA_character_))
verifier_egal("#123, segments_vue(), unités contrat : contrat \"\" de garantie souscrite face au contrat \"\" : une seule unité contrat (CT2), comme avec NA (avant : CT2 et \"\")",
              lapply(v_ct, function(x) x$segments$id_contrat[x$segments$segmentation == "c" & is.na(x$segments$id_dossier)]),
              list("CT2", "CT2"))
verifier_egal("#123, segments_vue(), nature_contrat, contrat \"\" du dossier face au contrat \"\" : DO1 sans nature, comme avec NA (avant : collectif_obligatoire)",
              lapply(v_ct, function(x) seg_123(x$segments, "n", "DO1")), list(NA_character_, NA_character_))

# C59-3 : règle bloquée par deux défauts de forme sur deux colonnes lues (D02b sur
# evenements.date_saisie, qui lit date_effet, type_evenement et motif), à A0 : colonne_absente
# sur l'une et type_incompatible sur l'autre, dans les deux affectations : cause colonne_absente.
# colonne_absente étant de portée table (la table evenements est refusée, la règle P n'induit
# aucun refus), l'origine du refus d'une règle P empêchée (vue_empechee depuis le dictionnaire
# 1.6, P12 ; C-VE3) se lit sur deux colonnes de type_incompatible (portée colonne) : elle porte
# les deux, en tri radix (avant #59 : la seule première de `lit`)
c59_3 <- function(f) {
  r <- cb(avec(f), A0)
  x <- r$refus_tables[r$refus_tables$motif == "vue_empechee" & r$refus_tables$table == "evenements", ]
  list(ligne(r$controles_non_executes, "D02b", "evenements", "date_saisie")$cause, x$origine)
}
n_ev <- nrow(base_ref$evenements)
verifier_egal("#59, C59-3, C-VE3 : D02b sur evenements bloquée par colonne_absente et type_incompatible (motif absent et date_effet en texte ; date_effet absente et motif numérique) : cause colonne_absente, sans vue_empechee (table refusée) ; deux colonnes de type_incompatible (date_effet et motif ; type_evenement et motif) : cause type_incompatible, origine de vue_empechee = les deux colonnes",
              list(c59_3(function(b) { b$evenements$motif <- NULL; b$evenements$date_effet <- as.character(b$evenements$date_effet); b }),
                   c59_3(function(b) { b$evenements$date_effet <- NULL; b$evenements$motif <- seq_len(n_ev); b }),
                   c59_3(function(b) { b$evenements$date_effet <- as.character(b$evenements$date_effet); b$evenements$motif <- seq_len(n_ev); b }),
                   c59_3(function(b) { b$evenements$type_evenement <- seq_len(n_ev); b$evenements$motif <- seq_len(n_ev); b })),
              list(list("colonne_absente", character(0)), list("colonne_absente", character(0)),
                   list("type_incompatible", "evenements.date_effet;evenements.motif"),
                   list("type_incompatible", "evenements.motif;evenements.type_evenement")))

# C59-5 : règle P exécutée en partie, D02b fille (evenements.date_saisie face à
# dossiers.date_ouverture), à A0 : EV4 saisi le 9999-12-31 (D02c, colonne propre) et DO1, son
# dossier, de date d'ouverture refusée (D02c, 1900-01-01, colonne de la parente). Émissions de la
# clé (D02b, evenements, date_saisie), consignées par une copie de l'espace de noms : la règle
# propre et la fille de sinistres, D02c ; la fille de dossiers, D02c porté par les deux colonnes ;
# cause publiée D02c. Dictionnaire 1.6 (60b) : une date manquante de dossiers ou d'evenements
# relève de D03g, non plus de manquant_obligatoire ; ces colonnes de date n'ont plus d'autre
# refus de valeur que D02c, et le départage entre deux codes de la table et de la parente
# (avant 60b : manquant_obligatoire de DO1, plus petit code, avant D02c ; avant #59 : D02c, la
# table d'abord) n'a plus de cas sur ce couple de colonnes
env59 <- copie_ns()
emissions59 <- character(0)
ane59 <- env59$.ajouter_non_execute
env59$.ajouter_non_execute <- function(ctx, code, table, colonne, cause, lu = NA_character_) {
  if (code == "D02b" && table == "evenements") emissions59 <<- c(emissions59, paste(cause, paste(lu, collapse = "+")))
  ane59(ctx, code, table, colonne, cause, lu)
}
r <- env59$controler_base(avec(function(b) { b$evenements$date_saisie[4L] <- D("9999-12-31"); b$dossiers$date_ouverture[1L] <- D("1900-01-01"); b }), A0)
verifier_egal("#59, C59-5 (affaibli à 60b : un seul code de refus de valeur sur ces colonnes de date, le départage entre un code de la table et un code de la parente n'y est plus éprouvé ; cas à reconstruire sur d'autres colonnes, issue proposée) : D02b fille de dossiers, refus de valeur D02c (evenements.date_saisie de EV4) et D02c (dossiers.date_ouverture de DO1) : émission de la fille de dossiers sous D02c, porté par les deux colonnes ; cause publiée D02c",
              list(emissions59, ligne(r$controles_non_executes, "D02b", "evenements", "date_saisie")$cause),
              list(c("D02c evenements.date_saisie", "D02c evenements.date_saisie", "D02c dossiers.date_ouverture+evenements.date_saisie"),
                   "D02c"))

# C59-6 : règle bloquée, table refusée en portée table (dossiers : DO1 en double, D01a) et
# colonne lue de cette table de type_incompatible (dossiers.date_ouverture en texte), à A0 : le
# refus de portée table et la cause propre de la colonne sont en concurrence ; cause
# type_incompatible (avant #59 : D01a, la table d'abord), pour la règle de la colonne (D02b sur
# dossiers.date_ouverture) comme pour une fille qui la lit (D02b sur beneficiaires.date_saisie,
# table refusée par refus induit). Composante de l'enjeu (#122, spécification `donnees` v1.7,
# § 3.1, « Cause d'une composante de l'enjeu ») : capital_fixe lit dossiers.id_dossier (D01a,
# refus de portée table de sa table) et dossiers.date_ouverture (type_incompatible et D01a) ;
# cause type_incompatible, colonne date_ouverture, pour l'écart type_incompatible comme pour
# l'écart D01a, et dans la rangée motif = ensemble (avant #122 : ligne (capital_fixe, dossiers,
# id_dossier) de cause D01a, première colonne lue, et cause D01a dans l'enjeu de l'écart
# type_incompatible et dans la rangée ensemble)
r <- cb(avec(function(b) { b$dossiers <- rbind(b$dossiers, b$dossiers[1L, ])
                           b$dossiers$date_ouverture <- as.character(b$dossiers$date_ouverture); b }), A0)
x <- r$enjeu[r$enjeu$composante == "capital_fixe" & r$enjeu$garantie == "ensemble", ]
verifier_egal("#59, C59-6 et #122 : dossiers refusée D01a et dossiers.date_ouverture de type_incompatible : D02b sur dossiers.date_ouverture et sur beneficiaires.date_saisie bloquées, cause type_incompatible ; capital_fixe : une seule ligne, (dossiers, date_ouverture), cause type_incompatible (avant #122 : aussi (dossiers, id_dossier), D01a) ; enjeu : type_incompatible pour les écarts D01a et type_incompatible et la rangée ensemble",
              list(paste(r$refus_tables$table, r$refus_tables$colonne, r$refus_tables$motif)[1:2],
                   ligne(r$controles_non_executes, "D02b", "dossiers", "date_ouverture")$cause,
                   ligne(r$controles_non_executes, "D02b", "beneficiaires", "date_saisie")$cause,
                   with(ligne(r$controles_non_executes, "capital_fixe"), paste(table, colonne, cause)),
                   paste(x$motif, x$cause)),
              list(c("dossiers id_dossier D01a", "dossiers date_ouverture type_incompatible"), "type_incompatible",
                   "type_incompatible", "dossiers date_ouverture type_incompatible",
                   c("D01a type_incompatible", "type_incompatible type_incompatible", "ensemble type_incompatible")))

# site 39 (.orphelines(), validation d'`actuary` sur #56, question 4) : masque d'appariement pris
# sur le verdict d'avant la boucle des motifs, index cumulé sur tous les motifs. Copie de
# l'espace de noms dont .refus_valeur_de() rend inconnues id_contrat d'une ligne de
# garanties_souscrites et college d'une autre (deux motifs) ; GS1 et GS2 (CT1) de collège C9, AF1
# (CT1, collège C9) orpheline des lignes connues, possible sous les deux motifs : écartée, cause
# = le plus petit des deux refus (manquant_obligatoire), quelle que soit la ligne qui porte
# chacun (avant #59 : index du premier motif seul, cause hors_domaine dans les deux premiers cas) ;
# aucun constat sur affiliations
s39_59 <- function(refus) {
  env <- copie_ns()
  rvd <- env$.refus_valeur_de
  env$.refus_valeur_de <- function(ctx, table, colonne) {
    if (table == "garanties_souscrites" && !is.null(refus[[colonne]])) refus[[colonne]] else rvd(ctx, table, colonne)
  }
  ctx <- env$.contexte(avec(function(b) { b$affiliations$college <- "C9"; b$garanties_souscrites$college[1:2] <- "C9"; b }),
                       d, list(date_extraction = A), A)
  env$.orphelines(ctx)
  ne <- Filter(function(k) k$table == "affiliations", ctx$non_executes)
  list(vapply(ne, function(k) paste(k$code, k$colonne, k$cause), ""), length(Filter(function(k) k$table == "affiliations", ctx$constats)))
}
mo <- "manquant_obligatoire"
verifier_egal("#59, site 39 : AF1 possible sous deux motifs (id_contrat de GS1 inconnu, college de GS2 inconnu, et l'inverse ; codes échangés) : une ligne (D04b, affiliations, college), cause manquant_obligatoire, aucun constat",
              list(s39_59(list(id_contrat = list(list(code = hd, lignes = 1L)), college = list(list(code = mo, lignes = 2L)))),
                   s39_59(list(id_contrat = list(list(code = mo, lignes = 2L)), college = list(list(code = hd, lignes = 1L)))),
                   s39_59(list(id_contrat = list(list(code = mo, lignes = 1L)), college = list(list(code = hd, lignes = 2L))))),
              rep(list(list("D04b college manquant_obligatoire", 0L)), 3L))

section("donnees : cause d'une composante de l'enjeu empêchée, indépendante de l'ordre des lectures (#122 ; spécification `donnees` v1.7, § 3.1, « Cause d'une composante de l'enjeu » ; critères C122-1 à C122-5)")

comp122 <- ns$COMPOSANTES_ENJEU$composante
ne122 <- function(r, table = NULL) {
  x <- r$controles_non_executes
  x <- x[x$code %in% comp122 & (is.null(table) | x$table %in% table), , drop = FALSE]
  paste(x$code, x$table, x$colonne, x$cause)
}
# C122-1 (exact) : départage d'une composante (.causes_enjeu(), causes éligibles d'une colonne
# lue ; .cause_colonnes(), plus petite cause dans l'ordre (rang, position), puis première
# colonne qui la porte dans l'ordre du dictionnaire) identical() sous toute permutation de
# `lus`. Jeu, à A : cotisations.montant refusée D09 (CO1) et hors_domaine (CO2), deux refus d'une
# colonne ; prestations refusée en portée table, D10a (type_prestation) et hors_domaine
# (id_rente), avec un refus induit (dossiers, rentes) ; evenements.motif numérique,
# type_incompatible (défaut de forme). Sans écart (lecture d'une composante hors de l'écart) :
# les 120 permutations de deux jeux de 5 colonnes (avec et sans le défaut de forme), 200
# permutations distinctes tirées sous graine locale explicite (Mersenne-Twister, Inversion,
# Rejection ; état du générateur rétabli ensuite) de jeux de 8 et 7 colonnes
b122 <- avec(function(b) { b$cotisations$montant[1L] <- -1000; b$cotisations$montant[2L] <- 0
  b$dossiers$id_garantie_souscrite[3L] <- "GS1"; b$rentes$id_dossier <- "DO1"
  b$prestations$type_prestation[2L] <- "arrerage"; b$prestations$id_rente[2L] <- "RE1"
  b$evenements$motif <- seq_len(nrow(b$evenements)); b })
ctx122 <- ctx_complet(b122, A)
causes122 <- function(lus, ecart = NULL) lapply(lus, function(tc) {
  m <- strsplit(tc, ".", fixed = TRUE)[[1L]]
  ns$.causes_enjeu(ctx122, m[1L], m[2L], ecart)
})
depart122 <- function(lus) ns$.cause_colonnes(ctx122, lus, causes122(lus))
lus122 <- c("cotisations.montant", "cotisations.nature_mouvement", "prestations.montant", "prestations.id_dossier",
            "evenements.motif", "evenements.montant", "dossiers.date_ouverture", "garanties_souscrites.code_garantie")
tirages122 <- local({
  ancien <- if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) get(".Random.seed", envir = globalenv())
  on.exit(if (is.null(ancien)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", ancien, envir = globalenv()))
  set.seed(122L, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  distinctes <- function(n) unique(lapply(1:300, function(k) sample.int(n)))[1:200]
  list(huit = distinctes(8L), sept = distinctes(7L))
})
invariant122 <- function(lus, perms) {
  ref <- depart122(lus)
  list(ref = ref, invariant = all(vapply(perms, function(p) identical(depart122(lus[p]), ref), NA)),
       nombre = length(unique(perms)))
}
cinq_forme <- lus122[c(1L, 3L, 4L, 5L, 7L)]
cinq_sans <- lus122[c(1L, 2L, 3L, 4L, 7L)]
sept_sans <- lus122[-5L]
# #72 : les refus de cotisations.montant (D09, hors_domaine) sont de portée ligne : ils ne rendent
# plus éligible aucune cause de la composante entière (avant #72 : D09 et hors_domaine), seul le
# porteur qui lit la ligne refusée est sans valeur (.refus_ligne_porteurs())
verifier_egal("#122, C122-1 : causes éligibles du jeu (cotisations.montant : aucune, refus de portée ligne, #72 ; prestations : D10a, hors_domaine et refus_induit ; evenements.motif : type_incompatible, hors_domaine et refus_induit ; dossiers.date_ouverture : D10a ; aucune pour nature_mouvement et code_garantie)",
              causes122(lus122),
              list(character(0), character(0), c("D10a", hd, "refus_induit"), c("D10a", hd, "refus_induit"),
                   c("type_incompatible", hd, "refus_induit"), c(hd, "refus_induit"), "D10a", character(0)))
c122 <- list(invariant122(cinq_forme, permutations59(5L)), invariant122(cinq_sans, permutations59(5L)),
             invariant122(lus122, tirages122$huit), invariant122(sept_sans, tirages122$sept))
verifier_egal("#122, C122-1 : départage identical() sous les 120 permutations de deux jeux de 5 colonnes et sous 200 permutations tirées (graine 122) de jeux de 8 et 7 colonnes ; défaut de forme : type_incompatible (evenements.motif) ; sans lui : hors_domaine, porté par quatre colonnes, publié sur la première dans l'ordre du dictionnaire (prestations.id_dossier sur 5 colonnes, evenements.montant sur 7)",
              lapply(c122, function(x) list(x$invariant, x$nombre, x$ref)),
              list(list(TRUE, 120L, c(table = "evenements", colonne = "motif", cause = "type_incompatible")),
                   list(TRUE, 120L, c(table = "prestations", colonne = "id_dossier", cause = hd)),
                   list(TRUE, 200L, c(table = "evenements", colonne = "motif", cause = "type_incompatible")),
                   list(TRUE, 200L, c(table = "evenements", colonne = "montant", cause = hd))))

# C122-2 : appel 51 (ex-183 de #59 ; base de la section « signe contraire au domaine ») :
# cotisations.montant refusée D09 (CO1) et hors_domaine (CO2) ; composantes 6 et 7 de cause
# hors_domaine, comme les règles de la colonne (avant #122 : D09, premier refus dans l'ordre des
# constats). Appel 57 (ex-189 ; base de D10 (a)) : prestations refusée D10a et hors_domaine en
# portée table ; (paiements_cumules, prestations, id_dossier) de cause hors_domaine, comme les
# règles de la table (avant #122 : D10a)
r51 <- cb(avec(function(b) { b$prestations$montant[1L] <- -5; b$cotisations$montant[1L] <- -1000; b$cotisations$montant[2L] <- 0
                             b$affiliations$salaire_reference <- -1; b$parametres$valeur[1L] <- -2; b$evenements$montant[2L] <- -40; b }))
r57 <- cb(avec(function(b) { b$dossiers$id_garantie_souscrite[3L] <- "GS1"; b$rentes$id_dossier <- "DO1"
                             b$prestations$type_prestation[2L] <- "arrerage"; b$prestations$id_rente[2L] <- "RE1"; b }))
# #72 : refus de portée ligne de cotisations.montant : chaque cotisation porte le motif de sa
# ligne, CO1 (émission, D09) pour cotisations_emises_nettes, CO2 (encaissement, montant nul,
# hors_domaine) pour cotisations_encaissees (avant #72 : hors_domaine pour les deux)
verifier_egal("#122, C122-2 : appel 51, composantes cotisations_* de cause le motif de la ligne lue (D09 pour CO1, émission ; hors_domaine pour CO2, encaissement ; #72) ; appel 57, (paiements_cumules, prestations, id_dossier) de cause hors_domaine (cause des règles de prestations) ; avant #122 : D09 et D10a",
              list(ne122(r51, "cotisations"), unique(ligne(r51$controles_non_executes, c("D01b", "D03f"), "cotisations")$cause),
                   grep("^paiements_cumules", ne122(r57, "prestations"), value = TRUE),
                   unique(ligne(r57$controles_non_executes, c("D01b", "D03f"), "prestations")$cause),
                   unique(r57$enjeu$cause[r57$enjeu$composante == "paiements_cumules" & r57$enjeu$motif %in% c("D10a", "ensemble") &
                                            r57$enjeu$table %in% c("prestations", NA)])),
              # #105, lot V, G1 : D01b et D03f sur cotisations s'exécutent en logique de Kleene (CO1 et
              # CO2 de natures différentes, jamais égales) : plus de ligne non exécutée (avant G1 : hors_domaine)
              list(c("cotisations_emises_nettes cotisations montant D09", "cotisations_encaissees cotisations montant hors_domaine"),
                   character(0), "paiements_cumules prestations id_dossier hors_domaine", hd, hd))

# C122-3 : même code sur deux colonnes lues : CO1 de montant nul et CO2 de nature zzz
# (hors_domaine sur cotisations.montant et cotisations.nature_mouvement) ; colonne publiée des
# composantes 6 et 7 : nature_mouvement, la première dans l'ordre du dictionnaire (avant #122 :
# montant, la première de .LUS_LIGNE_ENJEU) ; la même avec .LUS_LIGNE_ENJEU lues à rebours (copie
# de l'espace de noms)
b122_3 <- avec(function(b) { b$cotisations$montant[1L] <- 0; b$cotisations$nature_mouvement[2L] <- "zzz"; b })
env122 <- copie_ns()
env122$.LUS_LIGNE_ENJEU <- lapply(ns$.LUS_LIGNE_ENJEU, rev)
r122_3 <- list(cb(b122_3), sans_requises_hors_constat(env122$controler_base(b122_3, A)))
# #72 : chaque cotisation lit sa ligne : CO2 (nature refusée, composante inconnue) est publiée
# sur nature_mouvement pour les composantes 6 et 7, CO1 (émission de montant nul) sur montant
# pour la composante 6 (avant #72 : composantes 6 et 7 publiées sur nature_mouvement seule)
verifier_egal("#122, C122-3 : hors_domaine sur cotisations.montant (CO1) et cotisations.nature_mouvement (CO2) : composantes 6 et 7 publiées sur nature_mouvement (CO2), composante 6 aussi sur montant (CO1, #72) ; bilan identical() sous .LUS_LIGNE_ENJEU à rebours",
              list(ne122(r122_3[[1L]]), identical(r122_3[[1L]], r122_3[[2L]])),
              list(c("cotisations_emises_nettes cotisations nature_mouvement hors_domaine",
                     "cotisations_encaissees cotisations nature_mouvement hors_domaine",
                     "cotisations_emises_nettes cotisations montant hors_domaine"), TRUE))

# C122-4 : rangée motif = ensemble, éléments de deux écarts empêchés par D09 et hors_domaine
# (même dossier, même composante) : cause hors_domaine dans les deux ordres des écarts (avant
# #122 : la cause du premier écart)
el122 <- function(cause) data.frame(porteur = "dossiers", indice = NA_integer_, garantie = "non_rattache", connu = NA,
                                    composante = "paiements_cumules", unite = "euro", valeur = NA_real_, cause = cause,
                                    cause_table = "prestations", cause_colonne = "montant", stringsAsFactors = FALSE)
do122 <- data.frame(dossier = 1L, garantie = "deces", connu = TRUE, famille = "dossier", stringsAsFactors = FALSE)
rg122 <- function(i) {
  x <- ns$.rangees_enjeu(rbind(el122("D09"), el122(hd))[i, ], rbind(do122, do122)[i, ], character(0), "dossier", d)
  x <- x[x$composante == "paiements_cumules", ]
  paste(x$garantie, x$montant, x$cause)
}
verifier_egal("#122, C122-4 : .rangees_enjeu(), éléments de cause D09 et hors_domaine dans les deux ordres : cause hors_domaine (plus petite dans l'ordre (rang, position))",
              list(rg122(1:2), rg122(2:1)), list(c("deces NA hors_domaine", "ensemble NA hors_domaine"),
                                                c("deces NA hors_domaine", "ensemble NA hors_domaine")))

# C122-5 : éligibilité inchangée. Réserve Q-b : un écart de refus de portée table chiffre sa
# cascade (sinistres en double, D01a seul : le refus induit de dossiers ne l'empêche pas ; il
# empêche hors de l'écart). Réserve Q4 : la clé étrangère refusée de l'écart se lit (D04b sur
# dossiers.id_sinistre de DO3). Le refus qui constitue l'écart n'empêche que sa propre colonne
# (D10a de prestations.type_prestation, jeu de C122-1 : éligible pour type_prestation, non
# pour montant)
b122_qb <- avec(function(b) { b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b })
b122_q4 <- avec(function(b) { b$dossiers$id_sinistre[3L] <- "SIX"; b$evenements$id_sinistre[2L] <- "SIX"; b })
ctx_qb <- ctx_complet(b122_qb, A)
ctx_q4 <- ctx_complet(b122_q4, A)
ecart122 <- function(motif, table, colonne) list(action = "refus", motif = motif, table = table, colonne = colonne)
e_qb <- ecart122("D01a", "sinistres", "id_sinistre")
e_q4 <- ecart122("D04b", "dossiers", "id_sinistre")
e_10a <- ecart122("D10a", "prestations", "type_prestation")
r_qb <- cb(b122_qb)
r_q4 <- cb(b122_q4)
x_qb <- r_qb$enjeu[r_qb$enjeu$motif == "D01a" & r_qb$enjeu$garantie == "ensemble", ]
x_q4 <- r_q4$enjeu[r_q4$enjeu$motif == "D04b" & r_q4$enjeu$table %in% "dossiers" & r_q4$enjeu$garantie == "ensemble", ]
verifier_egal("#122, C122-5 : éligibilité gardée : cascade d'un écart D01a chiffrée (Q-b ; refus_induit hors de l'écart), clé étrangère de l'écart D04b lue (Q4 ; D04b hors de l'écart), refus de l'écart D10a éligible pour sa seule colonne ; enjeu des deux écarts sans cause, ij_en_vigueur de DO3 chiffré",
              list(ns$.causes_enjeu(ctx_qb, "dossiers", "id_dossier", e_qb), ns$.causes_enjeu(ctx_qb, "sinistres", "id_sinistre", e_qb),
                   ns$.causes_enjeu(ctx_qb, "dossiers", "id_dossier", NULL),
                   ns$.causes_enjeu(ctx_q4, "dossiers", "id_sinistre", e_q4), ns$.causes_enjeu(ctx_q4, "dossiers", "id_sinistre", NULL),
                   "D10a" %in% ns$.causes_enjeu(ctx122, "prestations", "type_prestation", e_10a),
                   "D10a" %in% ns$.causes_enjeu(ctx122, "prestations", "montant", e_10a),
                   unique(x_qb$cause), paste(x_q4$composante, x_q4$montant, x_q4$cause)),
              list(character(0), character(0), "refus_induit", character(0), "D04b", TRUE, FALSE, NA_character_,
                   c("paiements_cumules 1240 NA", "capital_fixe 0 NA", "rente_annuelle_en_vigueur 0 NA", "ij_en_vigueur 40 NA")))

# Point (3) du constat de #122 : rattachement illisible par sa forme (.rattacher(), lu par les
# composantes 1 à 4 d'un écart de evenements) : evenements.id_sinistre et dossiers.id_sinistre
# numériques (type_incompatible sur deux colonnes des chemins) ; colonne publiée
# dossiers.id_sinistre, la première dans l'ordre du dictionnaire (avant #122 :
# evenements.id_sinistre, la première colonne des chemins) ; bilan identical() sous les chemins
# de evenements pris à rebours (copie de l'espace de noms ; le rattachement illisible, aucune
# paire n'est calculée, l'ordre des chemins n'y joue pas)
b122_r <- avec(function(b) { b$evenements$id_sinistre <- seq_len(nrow(b$evenements))
                             b$dossiers$id_sinistre <- seq_len(nrow(b$dossiers)); b })
env122r <- copie_ns()
env122r$.CHEMINS_RATTACHEMENT <- ns$.CHEMINS_RATTACHEMENT
env122r$.CHEMINS_RATTACHEMENT$evenements <- rev(ns$.CHEMINS_RATTACHEMENT$evenements)
verifier_egal("#122, point (3) : rattachement de evenements illisible par type_incompatible sur evenements.id_sinistre et dossiers.id_sinistre : colonne publiée dossiers.id_sinistre (ordre du dictionnaire ; avant #122 : evenements.id_sinistre) ; composantes 1 à 4 empêchées publiées sur elle ; bilan identical() sous les chemins à rebours",
              list(ns$.rattacher(ctx_complet(b122_r, A), "evenements")$cause, grep("^[a-z_]+ dossiers id_sinistre", ne122(cb(b122_r)), value = TRUE),
                   identical(cb(b122_r), sans_requises_hors_constat(env122r$controler_base(b122_r, A)))),
              list(c(table = "dossiers", colonne = "id_sinistre", cause = "type_incompatible"),
                   paste(c("capital_fixe", "ij_en_vigueur", "paiements_cumules", "rente_annuelle_en_vigueur"), "dossiers id_sinistre type_incompatible"),
                   TRUE))

# Point (5) du constat de #122 : colonne d'un élément de cause D01a (dossier touché par un
# identifiant de l'écart D01a dont les doubles divergent) : EV4 (DO1, fixation_capital, 60000)
# en double, la copie sur DO2 au montant 999 (divergence sur evenements.id_dossier et
# evenements.montant) ; capital_fixe et ij_en_vigueur, qui lisent les deux colonnes, publiés sur
# id_dossier, la première divergente dans l'ordre du dictionnaire (avant #122 : montant, la
# première de `lus`) ; rente_annuelle_en_vigueur, qui ne lit pas evenements.id_dossier, sur
# montant
r122_5 <- cb(avec(function(b) { e <- b$evenements[4L, ]; e$id_dossier <- "DO2"; e$montant <- 999
                                b$evenements <- rbind(b$evenements, e); b }))
verifier_egal("#122, point (5) : EV4 en double, divergent sur id_dossier et montant : lignes D01a de capital_fixe et ij_en_vigueur publiées sur evenements.id_dossier (ordre du dictionnaire ; avant #122 : montant), de rente_annuelle_en_vigueur sur montant",
              grep("D01a$", ne122(r122_5, "evenements"), value = TRUE),
              c("capital_fixe evenements id_dossier D01a", "ij_en_vigueur evenements id_dossier D01a",
                "montant_evenement evenements montant D01a", "rente_annuelle_en_vigueur evenements montant D01a"))

# Point (5), élément sans porteur (reprise 1 de #122, demandée par `actuary`) : EV2 (DO3,
# ouverture_service, 40) en double, la copie de type modification_montant au montant 41, D01a
# seul refus ; les deux colonnes qui classent montant_evenement divergent (type_evenement et
# montant) : un seul élément sans porteur, publié sur type_evenement, la première dans l'ordre
# du dictionnaire (avant la reprise : une ligne par colonne divergente, alternative A2 écartée) ;
# bilan identical() sous .LUS_LIGNE_ENJEU à rebours
b122_5b <- avec(function(b) { e <- b$evenements[2L, ]; e$type_evenement <- "modification_montant"; e$montant <- 41
                              b$evenements <- rbind(b$evenements, e); b })
r122_5b <- cb(b122_5b)
verifier_egal("#122, point (5), élément sans porteur : EV2 en double divergent sur type_evenement et montant (D01a seul refus) : montant_evenement, une seule ligne (evenements, type_evenement, D01a) (avant la reprise : aussi (evenements, montant, D01a)) ; bilan identical() sous .LUS_LIGNE_ENJEU à rebours",
              list(unique(r122_5b$refus_tables$motif), grep("^montant_evenement", ne122(r122_5b), value = TRUE),
                   identical(r122_5b, sans_requises_hors_constat(env122$controler_base(b122_5b, A)))),
              list("D01a", "montant_evenement evenements type_evenement D01a", TRUE))

section("donnees : règle B par strates, chaque règle exécutée à sa seule passe, calculs hors passe une fois par appel (#55)")
# trace(), pendant controler_base() : appels de .regles_b (relevé du registre), .strate_regle,
# .ordre_codes ; pour chaque appel de .regle() retenu par le répartiteur (`ctx$passe`, passes du
# domaine, hors relevé du registre : arrêté NA), clé (code, table, colonne), passe courante
# (variable `strate` du répartiteur) ; strate de la règle (.strate_regle() sur le graphe dérivé)
# calculée après la trace
strates55 <- ns$.strates_regle_b(ns$.lectures_regle_b(d)$colonne)
appels55 <- function(b, arrete) {
  noms <- c(".regles_b", ".strate_regle", ".ordre_codes")
  .GlobalEnv$.n55 <- stats::setNames(integer(length(noms)), noms)
  .GlobalEnv$.passes55 <- list()
  for (n in noms) suppressMessages(trace(n, where = ns, print = FALSE,
                                         tracer = bquote(.GlobalEnv$.n55[[.(n)]] <- .GlobalEnv$.n55[[.(n)]] + 1L)))
  suppressMessages(trace(".regle", where = ns, print = FALSE, tracer = quote(
    if (!is.null(ctx$passe) && !is.na(ctx$arrete) && ctx$passe(code, table, colonne, lit, traitement))
      .GlobalEnv$.passes55[[length(.GlobalEnv$.passes55) + 1L]] <- list(
        code = code, table = table, colonne = colonne, passe = environment(ctx$passe)$strate))))
  on.exit({
    for (n in c(noms, ".regle")) suppressMessages(untrace(n, where = ns))
    rm(".n55", ".passes55", envir = .GlobalEnv)
  })
  invisible(provie::controler_base(b, arrete))
  list(n = .GlobalEnv$.n55, passes = .GlobalEnv$.passes55)
}
registre55 <- ns$.regles_b(d)
cles_registre55 <- table(vapply(registre55, function(k) paste(k$code, k$table, k$colonne, sep = "|"), ""))
a55 <- appels55(base_ref, A)
cles_passes55 <- table(vapply(a55$passes, function(k) paste(k$code, k$table, k$colonne, sep = "|"), ""))
verifier_egal("#55 : base de référence, chaque règle retenue par le répartiteur l'est à la passe de sa strate, au plus autant de fois que sa clé figure au registre ; registre relevé une fois, strate calculée une fois par règle du registre (440, non à chaque passe), ordre des codes calculé au plus une fois par appel",
              list(all(vapply(a55$passes, function(k) identical(k$passe, ns$.strate_regle(d, k$code, k$table, k$colonne, strates55)), NA)),
                   all(cles_passes55 <= cles_registre55[names(cles_passes55)]),
                   unname(a55$n[".regles_b"]), unname(a55$n[".strate_regle"]), unname(a55$n[".ordre_codes"]) <= 1L),
              list(TRUE, TRUE, 1L, length(registre55), TRUE))
# ordre des codes sur une base où plusieurs causes sont candidates pour une même règle
# (garanties_souscrites : date_effet de type incompatible, code_garantie absente ; avant #55,
# .ordre_codes() recalculé à chaque départage : 11 appels, mesuré sur 1f94eae)
b55 <- avec(function(b) {
  b$garanties_souscrites$date_effet <- as.character(b$garanties_souscrites$date_effet)
  b$garanties_souscrites$code_garantie <- NULL
  b
})
a55b <- appels55(b55, A)
verifier_egal("#55 : plusieurs causes candidates (type_incompatible et colonne_absente sur garanties_souscrites) : ordre des codes calculé au plus une fois par appel",
              unname(a55b$n[".ordre_codes"]) <= 1L, TRUE)
# colonnes parcourues par passe (`ctx$passe_colonne`) : le saut des colonnes sans règle de la
# passe n'écarte aucune règle retenue ; sans lui (copie de l'espace de noms dont
# .regles_generiques() ignore `ctx$passe_colonne`), même suite (code, table, colonne, passe) des
# règles retenues par le répartiteur et même bilan (base de référence, v1-modeste-06)
retenues55 <- function(env, b, arrete) {
  regle <- env$.regle
  suite <- character(0)
  env$.regle <- function(ctx, code, table, colonne, lit, traitement, ...) {
    if (!is.null(ctx$passe) && !is.na(ctx$arrete) && ctx$passe(code, table, colonne, lit, traitement))
      suite <<- c(suite, paste(code, table, colonne, environment(ctx$passe)$strate, sep = "|"))
    regle(ctx, code, table, colonne, lit, traitement, ...)
  }
  bilan <- env$controler_base(b, arrete)
  list(suite = suite, bilan = bilan)
}
sans_saut55 <- function() {
  env <- copie_ns()
  rg <- env$.regles_generiques
  env$.regles_generiques <- function(ctx) { ctx$passe_colonne <- NULL; rg(ctx) }
  env
}
j3_55 <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", "v1-modeste-06"))$base
verifier("#55 : colonnes parcourues par passe : avec ou sans saut des colonnes, même suite des règles retenues par le répartiteur et même bilan (base de référence à A, v1-modeste-06 à 2025-12-31)",
         identical(retenues55(copie_ns(), base_ref, A), retenues55(sans_saut55(), base_ref, A)) &&
           identical(retenues55(copie_ns(), j3_55, D("2025-12-31")), retenues55(sans_saut55(), j3_55, D("2025-12-31"))) &&
           length(retenues55(copie_ns(), base_ref, A)$suite) > 0L)

section("donnees : nombre_dossiers et composantes 1 à 4 sur le rattachement à l'arrêté, lecture (ii) (#44, M219 ; spécification v1.5, § 4.4 ; § 4.6, critères E1 à E10)")
# statut de rattachement d'un dossier à l'arrêté : s(d) = statut(d) ET (OU, sur les lignes de
# l'écart rattachées à d, de leur statut), en logique de Kleene (.statut_rattachement()) ; un
# dossier non rattaché n'entre pas dans l'écart, un dossier de rattachement non déterminé
# rend nombre_dossiers NA et ses composantes 1 à 4 sans valeur (visibilite_non_determinee)
enjeu44 <- function(r, motif, table = NULL) {
  e <- r$enjeu[r$enjeu$motif == motif & (if (is.null(table)) TRUE else r$enjeu$table %in% table), , drop = FALSE]
  paste(e$garantie, e$composante, e$unite, e$montant, e$nombre_dossiers, e$nombre_valeurs, e$cause)
}
b44 <- list(
  E1 = avec(function(b) { b$prestations$montant[2L] <- -60000; b$prestations$date_saisie[2L] <- D("2026-06-01"); b }),
  E2 = avec(function(b) { b$evenements$montant[5L] <- -3000; b$evenements$date_saisie[5L] <- D("2026-01-01"); b }),
  E3 = avec(function(b) { b$prestations$montant[2L] <- -60000; b$prestations$date_reglement[2L] <- D("2027-03-01"); b }),
  E4 = avec(function(b) { b$beneficiaires$qualite[1L] <- "zzz"; b$beneficiaires$date_saisie[1L] <- D("2026-01-01"); b }),
  E5 = avec(function(b) { b$dossiers$date_ouverture[1L] <- D("1900-01-01"); b }),
  E6 = avec(function(b) { b$cotisations$montant[1L] <- -1000; b }),
  E7 = v43$V1,
  E8 = v43$V12,
  E9 = avec(function(b) { b$beneficiaires$date_saisie[1L] <- D("2027-03-01"); b$sinistres$canal_declaration[1L] <- "zzz"; b }))
r44 <- lapply(b44, cb, A0)
r <- r44$E1
# #72 : la ligne refusée PR2 (E1), EV5 (E2), invisible à A0, n'est lue par aucun porteur : les
# rangées sont chiffrées à 0 (avant #72 : sans valeur, cause D09, la colonne refusée empêchant la
# composante)
verifier_egal("E1 (#44) : PR2 au montant négatif (D09), saisie le 2026-06-01, à A0 : nombre_dossiers 0 ; plus de rangée deces ; rangée ensemble à 0 (PR2 invisible, lue par aucun porteur, #72), nombre_dossiers 0 ; à A : 1, inchangé",
              list(refus(r, "D09", "prestations")$nombre_dossiers, enjeu44(r, "D09"), enjeu44(r, "ensemble"),
                   refus(cb(b44$E1), "D09", "prestations")$nombre_dossiers),
              list(0L, "ensemble prestations_ecartees euro 0 0 0 NA", "ensemble prestations_ecartees euro 0 0 0 NA", 1L))
r <- r44$E2
d09 <- paste("ensemble", ns$COMPOSANTES_ENJEU$composante[c(2:4, 8:10)], ns$COMPOSANTES_ENJEU$unite[c(2:4, 8:10)], "0 0 0 NA")
verifier_egal("E2 (#44) : EV5 au montant négatif (D09), saisi le 2026-01-01, à A0 : nombre_dossiers 0 ; plus de rangée rente_education ; paiements_cumules 0, nombre_valeurs 0 ; composantes 2 à 4 et montant_evenement à 0 (EV5 invisible, lue par aucun porteur, #72)",
              list(refus(r, "D09", "evenements")$nombre_dossiers, enjeu44(r, "D09"), enjeu44(r, "ensemble")),
              list(0L, c("ensemble paiements_cumules euro 0 0 0 NA", d09[1:3], d09[4:6]),
                   c("ensemble paiements_cumules euro 0 0 0 NA", d09[1:3], d09[4:6])))
r <- r44$E3
verifier_egal("E3 (#44) : PR2 au montant négatif et à date de règlement refusée (D02c), à A0 : PR2 non déterminée, DO1 de rattachement non déterminé : nombre_dossiers NA sur les deux rangées de refus_tables et dans enjeu",
              list(refus(r, c("D02c", "D09"), "prestations")$nombre_dossiers, unique(r$enjeu$nombre_dossiers)),
              list(c(NA_integer_, NA_integer_), NA_integer_))
r <- r44$E4
z4 <- paste("ensemble", ns$COMPOSANTES_ENJEU$composante[1:4], ns$COMPOSANTES_ENJEU$unite[1:4], "0 0 0 NA")
verifier_egal("E4 (#44) : BE1 de qualité zzz, saisi le 2026-01-01, à A0 : nombre_dossiers 0 ; plus de rangée deces ; paiements_cumules et capital_fixe 0, nombre_valeurs 0",
              list(refus(r, "hors_domaine", "beneficiaires")$nombre_dossiers, enjeu44(r, "hors_domaine"), enjeu44(r, "ensemble")),
              list(0L, z4, z4))
verifier_egal("E5, E6 (#44) : DO1 de date d'ouverture refusée (D02c ; manquante avant le dictionnaire 1.6, devenue D03g à 60b), à A0 : NA, inchangé ; CO1 au montant négatif (table sans dossier rattaché) : 0, inchangé",
              list(refus(r44$E5, "D02c", "dossiers")$nombre_dossiers, unique(r44$E5$enjeu$nombre_dossiers),
                   refus(r44$E6, "D09", "cotisations")$nombre_dossiers, unique(r44$E6$enjeu$nombre_dossiers)),
              list(NA_integer_, NA_integer_, 0L, 0L))
r <- cb(b44$E7, A0, declarations = list(exclusions = excl4("D03g")))
verifier_egal("E7 (#44) : exclusion X de D03g de PR1 (date de règlement 2026-12-01), à A0 : nombre_dossiers 0 dans exclusions et dans enjeu, montant 0, rangée ensemble seule ; même effet sous non_declaree (sans déclaration)",
              list(r$exclusions$nombre_dossiers, unique(enjeu44(r, "D03g")), unique(enjeu44(r, "ensemble")),
                   unique(enjeu44(r44$E7, "D03g")), unique(r44$E7$enjeu$garantie)),
              list(rep(0L, 4L), "ensemble prestations_ecartees euro 0 0 0 NA", "ensemble prestations_ecartees euro 0 0 0 NA",
                   "ensemble prestations_ecartees euro 0 0 0 NA", "ensemble"))
verifier_egal("E8 (#44) : refus du sexe d'une version remplacée de ME1 : nombre_dossiers 0 à A0 (avant : 2) et à l'extraction ; composantes 1 à 4 à 0",
              list(refus(r44$E8, "hors_domaine", "famille", "sexe")$nombre_dossiers,
                   refus(cb(b44$E8), "hors_domaine", "famille", "sexe")$nombre_dossiers, enjeu44(r44$E8, "ensemble")),
              list(0L, 0L, z4))
r <- r44$E9
verifier_egal("E9 (#44) : DO1 de rattachement non déterminé par BE1 (date de saisie refusée, D02c) et rattaché par SI1 (canal hors domaine), à A0 : rangée ensemble par disjonction, DO1 et DO2 rattachés, composantes chiffrées ; écart de BE1 : NA",
              list(c(refus(r, "hors_domaine", "sinistres")$nombre_dossiers, refus(r, "D02c", "beneficiaires")$nombre_dossiers),
                   enjeu44(r, "ensemble")[grepl("^ensemble", enjeu44(r, "ensemble"))],
                   unique(r$enjeu$nombre_dossiers[r$enjeu$table %in% "beneficiaires"])),
              list(c(2L, NA_integer_),
                   paste("ensemble", ns$COMPOSANTES_ENJEU$composante[1:4], ns$COMPOSANTES_ENJEU$unite[1:4], c(60750, 60000, 3000, 0),
                         2L, c(2L, 1L, 1L, 0L), NA),
                   NA_integer_))
# E9, indépendance de l'ordre des écarts : un même dossier non déterminé dans un écart et rattaché
# dans l'autre, dans les deux ordres (avant : la première occurrence l'emportait)
el9 <- function(connu, cause) data.frame(porteur = "dossiers", indice = 1L, garantie = "deces", connu = connu,
                                         composante = "paiements_cumules", unite = "euro", valeur = 60000, cause = cause,
                                         cause_table = if (is.na(cause)) NA_character_ else "dossiers", cause_colonne = NA_character_,
                                         stringsAsFactors = FALSE)
do9 <- function(connu) data.frame(dossier = 1L, garantie = "deces", connu = connu, famille = "dossier", stringsAsFactors = FALSE)
rg9 <- function(i) {
  x <- ns$.rangees_enjeu(rbind(el9(NA, "visibilite_non_determinee"), el9(TRUE, NA))[i, ], rbind(do9(NA), do9(TRUE))[i, ],
                         character(0), "dossier", d)
  x <- x[x$composante == "paiements_cumules", ]
  paste(x$garantie, x$montant, x$nombre_dossiers, x$nombre_valeurs, x$cause)
}
rg9_nd <- ns$.rangees_enjeu(el9(NA, "visibilite_non_determinee"), do9(NA), character(0), "dossier", d)
verifier_egal("E9 (#44) : .rangees_enjeu() : disjonction de Kleene des statuts d'un dossier, indépendante de l'ordre des écarts (NA puis TRUE, TRUE puis NA : rattaché) ; NA seul : non déterminé",
              list(rg9(1:2), rg9(2:1), unique(rg9_nd$nombre_dossiers), rg9_nd$cause[rg9_nd$composante == "paiements_cumules"]),
              list(c("deces 60000 1 1 NA", "ensemble 60000 1 1 NA"), c("deces 60000 1 1 NA", "ensemble 60000 1 1 NA"), NA_integer_,
                   rep("visibilite_non_determinee", 2L)))
# OU sur les lignes d'un même écart (reprise de l'audit léger de #44) : (a) DO1 rattaché, dans
# un même écart D09, par PR2 visible et par sa copie PR4 saisie le 2026-06-01 (invisible à
# A0) : rattaché (VRAI OU FAUX) ; (b) PR2 invisible (saisie le 2026-06-01) et PR4 non
# déterminée (date de règlement refusée, D02c) : rattachement non déterminé (FAUX OU NA)
ou44 <- function(f) avec(function(b) { p <- b$prestations; p <- rbind(p, p[2L, ]); p$id_prestation[4L] <- "PR4"
  p$montant[c(2L, 4L)] <- -1; b$prestations <- f(p); b })
r_a <- cb(ou44(function(p) { p$date_saisie[4L] <- D("2026-06-01"); p }), A0)
r_b <- cb(ou44(function(p) { p$date_saisie[2L] <- D("2026-06-01"); p$date_reglement[4L] <- D("2027-03-01"); p }), A0)
verifier_egal("#44, OU sur les lignes d'un écart : (a) DO1 rattaché par PR2 visible et par PR4 invisible (D09, à A0) : nombre_dossiers 1, rangée deces présente ; (b) PR2 invisible et PR4 non déterminée : NA dans refus_tables et dans enjeu",
              list(refus(r_a, "D09", "prestations")$nombre_dossiers, unique(r_a$enjeu$garantie[r_a$enjeu$motif == "D09"]),
                   unique(r_a$enjeu$nombre_dossiers[r_a$enjeu$motif == "D09"]),
                   refus(r_b, "D09", "prestations")$nombre_dossiers, unique(r_b$enjeu$nombre_dossiers[r_b$enjeu$motif == "D09"])),
              list(1L, c("deces", "ensemble"), 1L, NA_integer_, NA_integer_))
# variante d03g contre mode « comptes » (reprise de l'audit léger de #44) : PR1 sans date de
# saisie (D03g), réglée le 2025-01-15, au montant négatif (D09), à A0 : non déterminée pour
# les comptes (D09 : NA), visible sous la variante d03g, délai nul (D03g : 1)
b_s3 <- avec(function(b) { b$prestations$date_saisie[1L] <- NA; b$prestations$date_reglement[1L] <- D("2025-01-15")
  b$prestations$montant[1L] <- -1240; b })
r <- cb(b_s3, A0)
verifier_egal("#44, variante d03g : PR1 sans date de saisie, réglée le 2025-01-15, montant -1240, à A0 : rangées D03g de enjeu à nombre_dossiers 1 (variante d03g), refus D09 à NA (comptes)",
              list(unique(r$enjeu$nombre_dossiers[r$enjeu$motif == "D03g"]), refus(r, "D09", "prestations")$nombre_dossiers),
              list(1L, NA_integer_))
# filtre de .rangees_enjeu() restreint à la cause de visibilité (reprise de l'audit léger) :
# un élément D01a de connu NA d'un dossier rattaché par un autre écart demeure
el6 <- function(connu, cause) data.frame(porteur = "dossiers", indice = 1L, garantie = "deces", connu = connu,
                                         composante = "capital_fixe", unite = "euro", valeur = if (is.na(cause)) 60000 else NA_real_,
                                         cause = cause, cause_table = NA_character_, cause_colonne = NA_character_, stringsAsFactors = FALSE)
x <- ns$.rangees_enjeu(rbind(el6(NA, "D01a"), el6(TRUE, NA)), rbind(do9(NA), do9(TRUE)), character(0), "dossier", d)
x <- x[x$composante == "capital_fixe", ]
verifier_egal("#44, .rangees_enjeu() : élément D01a de connu NA d'un dossier rattaché par un autre écart conservé (montant NA, cause D01a) ; seuls tombent les éléments de cause visibilite_non_determinee",
              paste(x$garantie, x$montant, x$nombre_dossiers, x$cause), c("deces NA 1 D01a", "ensemble NA 1 D01a"))
# C190-10 (#190, M848 ; spécification, § 4.5, erratum 1.9.7, E-19) : deux dossiers rattachés de
# paiements cumulés 1e308 chacun, valeurs finies dont la somme ne l'est pas : composante non
# chiffrée, montant et nombre de valeurs NA, cause montant_non_fini (nombre de dossiers gardé) ;
# témoin : 1e308 et 1 : chiffrée, 1e308, deux valeurs. « Avant » mesuré à 50c170d : montant Inf,
# nombre de valeurs 2, cause NA
el190 <- function(v) data.frame(porteur = "dossiers", indice = 1:2, garantie = "deces", connu = TRUE,
                                composante = "paiements_cumules", unite = "euro", valeur = v, cause = NA_character_,
                                cause_table = NA_character_, cause_colonne = NA_character_, stringsAsFactors = FALSE)
do190 <- data.frame(dossier = 1:2, garantie = "deces", connu = TRUE, famille = "dossier", stringsAsFactors = FALSE)
rg190 <- function(v) {
  x <- ns$.rangees_enjeu(el190(v), do190, character(0), "dossier", d)
  x <- x[x$composante == "paiements_cumules", ]
  paste(x$garantie, x$montant, x$nombre_dossiers, x$nombre_valeurs, x$cause)
}
verifier_egal("C190-10 : .rangees_enjeu(), paiements cumulés 1e308 + 1e308 (somme non finie) : montant NA, nombre de valeurs NA, cause montant_non_fini, deux dossiers ; témoin 1e308 + 1 : 1e308, deux valeurs, cause NA (avant, 50c170d : Inf, deux valeurs, cause NA)",
              list(rg190(c(1e308, 1e308)), rg190(c(1e308, 1))),
              list(c("deces NA 2 NA montant_non_fini", "ensemble NA 2 NA montant_non_fini"),
                   c("deces 1e+308 2 2 NA", "ensemble 1e+308 2 2 NA")))
# E10 : batterie (d) du critère 6 du § 2.5 : vérification de cohérence à trois valeurs, non
# preuve. Chaque statut non déterminé dont dépend le rattachement (dossier, ligne de l'écart
# rattachée, version de famille) est forcé à vrai puis à faux, indépendamment des autres et
# dans toutes les combinaisons, dans l'évaluation de la visibilité du contexte (mode comptes,
# ou variante d03g) : c'est un sur-ensemble des états admissibles (un statut lié par la règle 1
# à celui de sa parente est forcé à part). Les candidates d'un membre de famille ne sont pas
# rendues tour à tour version valable (une seule à la fois) : chacune est forcée librement,
# ce qui n'est pas la substitution exacte pour famille (issue #49).
# .statut_rattachement() et .nombre_dossiers_union() sont rejoués dans chaque état : un
# dossier est de rattachement non déterminé, et le compte NA, si et seulement si le résultat
# varie ; sinon, ils ont la valeur commune.
batterie_d44 <- function(b, arrete, parts, d03g = FALSE) {
  ctx0 <- ctx_complet(b, arrete)
  ev <- ns$.visibilite_a(ctx0, if (d03g) "d03g" else "comptes")
  statut_de <- function(t, e) if (t == "famille") e$valable else e$statut[[t]]
  inconnus <- list()
  for (x in parts) {
    p <- ns$.rattacher(ctx0, x$table)$paires
    p <- p[p$ligne %in% x$lignes, , drop = FALSE]
    for (i in unique(p$ligne[is.na(statut_de(x$table, ev)[p$ligne])])) inconnus[[length(inconnus) + 1L]] <- list(x$table, i)
    for (j in unique(p$dossier[is.na(ev$statut$dossiers[p$dossier])])) inconnus[[length(inconnus) + 1L]] <- list("dossiers", j)
  }
  inconnus <- unique(inconnus)
  k <- length(inconnus)
  stopifnot(k <= 10L)
  parts <- lapply(parts, function(x) c(x, list(d03g = d03g)))
  etats <- lapply(seq_len(2^k) - 1L, function(m) {
    e <- ev
    for (u in seq_len(k)) {
      t <- inconnus[[u]][[1L]]; i <- inconnus[[u]][[2L]]; val <- bitwAnd(m, 2L^(u - 1L)) > 0L
      if (t == "famille") e$valable[i] <- val else e$statut[[t]][i] <- val
    }
    ctx <- copie40(ctx0)
    for (nom in c("visibilite_vue", "visibilite_comptes", "visibilite_d03g")) assign(nom, e, envir = ctx)
    list(n = ns$.nombre_dossiers_union(ctx, parts),
         s = lapply(parts, function(x) ns$.statut_rattachement(ctx, x$table, x$lignes, d03g)))
  })
  commun <- function(z) if (length(unique(z)) == 1L) z[[1L]] else NA
  n_att <- commun(vapply(etats, `[[`, 0L, "n"))
  s_att <- lapply(seq_along(parts), function(i) {
    m <- vapply(etats, function(e) e$s[[i]]$statut, logical(nrow(etats[[1L]]$s[[i]])))
    if (is.null(dim(m))) m <- matrix(m, nrow = nrow(etats[[1L]]$s[[i]]))
    apply(m, 1L, commun)
  })
  s_k <- lapply(parts, function(x) ns$.statut_rattachement(ctx0, x$table, x$lignes, d03g)$statut)
  list(k = k, egal = identical(ns$.nombre_dossiers_union(ctx0, parts), as.integer(n_att)) &&
         identical(lapply(s_k, as.logical), lapply(s_att, as.logical)))
}
p44 <- function(table, lignes) list(table = table, lignes = lignes)
d44 <- list(
  list(b44$E3, A0, list(p44("prestations", 2L))),                                            # ligne NA, dossier vrai
  list(b44$E5, A0, list(p44("dossiers", 1L))),                                               # dossier NA (ligne = dossier)
  list(b44$E5, A0, list(p44("sinistres", 1L))),                                              # dossier NA, ligne vraie
  list(within(b44$E5, prestations$date_saisie[2L] <- D("2026-06-01")), A0, list(p44("prestations", 2L))),   # dossier NA, ligne fausse
  list(b44$E9, A0, list(p44("beneficiaires", 1L), p44("sinistres", 1L))),                    # union : disjonction
  list(b44$E9, A0, list(p44("beneficiaires", 1L))),
  list(v43$V11, A0, list(p44("famille", 1:2))),                                              # candidates de famille (forçage libre, #49)
  list(within(b44$E3, dossiers$date_ouverture[1L] <- NA), A0, list(p44("prestations", 2L), p44("evenements", 4L))),
  list(b44$E1, A0, list(p44("prestations", 2L))),                                            # aucun inconnu
  list(ou44(function(p) { p$date_saisie[2L] <- D("2026-06-01"); p$date_reglement[4L] <- D("2027-03-01"); p }), A0,
       list(p44("prestations", c(2L, 4L)))),                                                 # OU : ligne fausse, ligne NA
  list(b_s3, A0, list(p44("prestations", 1L)), TRUE),                                        # variante d03g, aucun inconnu
  list(avec(function(b) { b$prestations$date_saisie[1L] <- NA; b$prestations$date_reglement[1L] <- D("2027-01-05"); b }), A0,
       list(p44("prestations", 1L)), TRUE))                                                  # variante d03g, ligne NA (D02c)
res_d44 <- lapply(d44, function(k) batterie_d44(k[[1L]], k[[2L]], k[[3L]], length(k) > 3L && isTRUE(k[[4L]])))
verifier("E10 (#44, critère 6 (d)) : batterie de substitution du statut de rattachement, statuts forcés à vrai puis à faux indépendamment (sur-ensemble des états admissibles, vérification de cohérence à trois valeurs ; candidates de famille non rendues tour à tour valables, #49), en mode comptes et sous la variante d03g : rattachement non déterminé et nombre_dossiers NA si et seulement si le résultat varie, valeur commune sinon (12 cas, dont 10 à statuts inconnus)",
         all(vapply(res_d44, `[[`, NA, "egal")) && sum(vapply(res_d44, `[[`, 0L, "k") > 0L) == 10L)
# complexité (#45) avec lignes non déterminées rattachées : n dossiers d'un même sinistre de
# canal hors domaine (écart visible qui les rattache tous), chacun avec un événement sans date
# de saisie (D03g, non déterminé à A0) au montant négatif (D09) : statut de rattachement et
# disjonction de la rangée ensemble sur chaque dossier ; travail de controler_base
# (travail_de(), sans horloge) de 500 à 2 000 dossiers multiplié par moins de 6 (linéaire)
perf44 <- function(nd) {
  b <- base_ref
  dz <- b$dossiers[rep(1L, nd), ]; dz$id_dossier <- sprintf("DX%06d", seq_len(nd)); b$dossiers <- rbind(b$dossiers, dz)
  ez <- b$evenements[rep(4L, nd), ]; ez$id_evenement <- sprintf("EX%06d", seq_len(nd)); ez$id_dossier <- dz$id_dossier
  ez$montant <- -1; ez$date_saisie <- D(NA)
  b$evenements <- rbind(b$evenements, ez)
  b$sinistres$canal_declaration[1L] <- "zzz"
  b
}
travail44 <- function(n) travail_de(ns$controler_base, perf44(n), A0, ops = OPS_CB, sous = fonctions_de(ns))
verifier("#44, performance : rattachement à l'arrêté avec lignes non déterminées rattachées, travail de controler_base de 500 à 2 000 dossiers multiplié par moins de 6",
         travail44(2000L) / travail44(500L) < 6)

section("donnees : D02c (âge), D07 (c), causes directes (D12), enjeu sous lien de garantie non résolu")
emplois <- names(ns$.EMPLOIS_D02C)
seuils_age <- function(mini, maxi, sauf = character(0)) {
  e <- setdiff(emplois, sauf)
  list(d02c_age_min = as.list(stats::setNames(rep(mini, length(e)), e)), d02c_age_max = as.list(stats::setNames(rep(maxi, length(e)), e)))
}
conv_age <- list(age = "revolu", limite_age = list(regle = "atteinte", age = "revolu"))
requises_hc <- function(r) {
  x <- r$declarations_requises[is.na(r$declarations_requises$nombre_lignes), , drop = FALSE]
  paste(x$rubrique, x$motif, x$cle, x$traitements_admis)
}
r <- controler_base(base_ref, A)
verifier_egal("sans déclaration : seuils de D02c attendus par emploi (cle <seuil>$<emploi>, traitements_admis et nombre_lignes NA), seuil d07b_mois de D07 (b) (RE1 en service), conventions age et limite_age attendues",
              requises_hc(r), c(paste("seuils D02c", sort(c(paste0("d02c_age_max$", emplois), paste0("d02c_age_min$", emplois)),
                                                          method = "radix"), "NA"), "seuils D07b d07b_mois NA",
                                "conventions D02c age revolu;millesime;plus_proche;naissance_31_decembre",
                                "conventions D07c limite_age$age revolu;millesime", "conventions D07c limite_age$regle atteinte;depassement"))
# une ligne seuils existe si et seulement si le contrôle qui la lit est écrit, sa table présente
# (D02c) ou une ligne candidate existe (D07 (b) : une unité en service), et le seuil absent
# (M172 ; spécification `donnees` v1.6, § 8.11)
b_sans <- base_ref; b_sans$designations <- NULL
s_d07b <- list(d07b_mois = 6L)
eteinte_c <- avec(function(b) { b$evenements$date_effet[6L] <- D("2026-01-01"); b })   # RE1 éteinte à A
verifier_egal("D02c, D07 (b) : une ligne seuils existe ssi le seuil est absent (table présente, ou unité en service) ; aucune avec tous les seuils ; aucune pour une table absente ; d07b_mois absent avec RE1 en service : ligne ; sans unité en service : aucune",
              list(requises_hc(controler_base(base_ref, A, declarations = list(seuils = c(seuils_age(0, 120), s_d07b)), conventions = conv_age)),
                   requises_hc(controler_base(base_ref, A, declarations = list(seuils = c(seuils_age(0, 120, "famille"), s_d07b)), conventions = conv_age)),
                   grep("designations", requises_hc(controler_base(b_sans, A)), value = TRUE),
                   requises_hc(controler_base(base_ref, A, declarations = list(seuils = seuils_age(0, 120)), conventions = conv_age)),
                   requises_hc(controler_base(eteinte_c, A, declarations = list(seuils = seuils_age(0, 120)), conventions = conv_age))),
              list(character(0), c("seuils D02c d02c_age_max$famille NA", "seuils D02c d02c_age_min$famille NA"), character(0),
                   "seuils D07b d07b_mois NA", character(0)))
r <- controler_base(base_ref, A, declarations = list(seuils = seuils_age(0, 120, "famille")), conventions = conv_age)
verifier_egal("D02c : emploi sans seuil non exécuté (colonne NA, declaration_absente), les autres exécutés",
              as.list(ligne(r$controles_non_executes, "D02c", NULL)[, c("table", "colonne", "cause")]),
              list(table = "famille", colonne = NA_character_, cause = "declaration_absente"))
r <- controler_base(base_ref, A, declarations = list(seuils = seuils_age(18, 60)), conventions = conv_age)
verifier_egal("D02c : âge hors bornes (18-60) en S + X sur date_naissance : ME1 (14 ans à la survenance de SI1), DS1, AY1 (à la saisie) ; AS1 (54 ans) non",
              list(paste(ligne(r$controles, "D02c")$table, ligne(r$controles, "D02c")$identifiants),
                   ligne(r$signalements, "D02c")$table, unique(ligne(r$controles, "D02c")$colonne),
                   r$declarations_requises$cle[r$declarations_requises$motif == "D02c"]),
              list(rep(c("famille ME1|2025-02-01", "designations DS1", "ayants_droit_sante AY1"), each = 2L),
                   c("famille", "designations", "ayants_droit_sante"), "date_naissance", ns$FAMILLES_CALCUL))
verifier_egal("D02c : la convention d'âge est lue (borne max 54 ; AS1 né le 1970-05-10, sinistre SI1 du 2025-01-10 : 54 ans revolu, 55 millesime ; AS2, contrat individuel CT2 : 56 ans)",
              list(ligne(controler_base(base_ref, A, declarations = list(seuils = seuils_age(18, 54)),
                                        conventions = list(age = "revolu"))$controles, "D02c", "assures")$identifiants,
                   ligne(controler_base(base_ref, A, declarations = list(seuils = seuils_age(18, 54)),
                                        conventions = list(age = "millesime"))$controles, "D02c", "assures")$identifiants),
              list(c("AS2", "AS2"), c("AS1;AS2", "AS1;AS2")))
b <- avec(function(b) { b$designations$date_saisie <- D("2009-01-01"); b })
r <- controler_base(b, A, declarations = list(seuils = seuils_age(0, 120)), conventions = conv_age)
verifier_egal("D02c : date de référence antérieure à la naissance (DS1 saisie avant sa naissance) : âge non défini, non exécuté (age_non_defini)",
              ligne(r$controles_non_executes, "D02c", "designations")$cause, "age_non_defini")
for (cas in list(list("seuil négatif", list(d02c_age_min = list(famille = -1))),
                 list("seuil non entier", list(d02c_age_max = list(famille = 60.5))),
                 list("emploi inconnu", list(d02c_age_min = list(assures = 18))),
                 list("min > max", list(d02c_age_min = list(famille = 70), d02c_age_max = list(famille = 60))))) {
  verifier_egal(paste("D02c : seuils mal formés :", cas[[1L]], ": plan_invalide"),
                motif_de(controler_base(base_ref, A, declarations = list(seuils = cas[[2L]]))), "plan_invalide")
}
# D07 (c)
d07 <- function(r) { x <- ligne(r$controles, "D07c"); paste(x$table, x$identifiants) }
verifier_egal("D07 (c) : rente d'éducation RE1 (age_limite 26, arrêté 2026-12-31) : atteinte (26 ans révolus) détectée, dépassement non ; 25 ans : rien",
              list(d07(cb(nais("2000-03-01"), conventions = cv("atteinte"))), d07(cb(nais("2000-03-01"), conventions = cv("depassement"))),
                   d07(cb(nais("2001-01-01"), conventions = cv("atteinte", "millesime"))), d07(cb(nais("2000-12-31"), conventions = cv("atteinte", "millesime"))),
                   d07(cb(nais("1999-03-01"), conventions = cv("depassement")))),
              list("rentes RE1", character(0), character(0), "rentes RE1", "rentes RE1"))
r <- cb(de("1999-03-01"), conventions = cv("atteinte"))
verifier_egal("D07 (c) : double effet DO4 non clos, enfant à charge de 27 ans : détecté (dossiers, colonne NA), hypothèse attendue par référentiel (H;S) ; base sans refus",
              list(d07(r), unique(ligne(r$controles, "D07c")$colonne), nrow(r$refus_tables),
                   r$declarations_requises$traitements_admis[r$declarations_requises$motif == "D07c"]),
              list(c("dossiers DO4", "rentes RE1"), NA_character_, 0L, c("H;S", "H;S")))
verifier_egal("D07 (c) : non détecté si l'enfant est jeune, si le dossier est clos, ou handicapé sous prolongation_handicap ; détecté handicapé sans prolongation",
              list(d07(cb(de("2010-03-01"), conventions = cv("atteinte"))), d07(cb(de("1999-03-01", clos = TRUE), conventions = cv("atteinte"))),
                   d07(cb(de("1999-03-01", TRUE, "handicape"), conventions = cv("atteinte"))),
                   d07(cb(de("1999-03-01", FALSE, "handicape"), conventions = cv("atteinte")))),
              list(character(0), "rentes RE1", "rentes RE1", c("dossiers DO4", "rentes RE1")))
hy_d07 <- list(hypotheses = list(list(motif = "D07c", referentiel = "comptes_sociaux", poste = "tous", valeur = "regle"),
                                 list(motif = "D07c", referentiel = "solvabilite_2", poste = "tous", valeur = "signalement")))
r <- cb(de("1999-03-01"), conventions = cv("atteinte"), declarations = hy_d07)
verifier_egal("D07 (c) : hypothèse (comptes sociaux) et signalement (Solvabilité II) déclarés : placés, aucune attente",
              list(r$hypotheses_defaut$nombre[r$hypotheses_defaut$motif == "D07c"], ligne(r$signalements, "D07c")$table,
                   sum(r$declarations_requises$motif == "D07c")),
              list(2L, c("dossiers", "rentes"), 0L))
# avis d'actuary, Q3 (b) : le droit au capital se fixe au second décès
verifier_egal("D07 (c) : double effet DO4 dont le second décès (effet 2026-01-01) est retenu à l'arrêté : non détecté ; à un arrêté antérieur (2025-06-30, 26 ans révolus) : détecté",
              list(d07(cb(de("1999-03-01", second = "2026-01-01"), conventions = cv("atteinte"))),
                   "dossiers DO4" %in% d07(cb(de("1999-03-01", second = "2026-01-01"), A0, conventions = cv("atteinte")))),
              list("rentes RE1", TRUE))
# décision du mainteneur : la prolongation pour études vaut pour un enfant scolarise ou
# apprenti (jugement d'expert)
verifier_egal("D07 (c) : enfant de 27 ans scolarise ou apprenti, age_limite_etudes 28 : non éteint (DO4 non détecté) ; situation autre : éteint à age_limite 26",
              list(d07(cb(de("1999-03-01", sit = "scolarise", limites = etudes), conventions = cv("atteinte"))),
                   d07(cb(de("1999-03-01", sit = "apprenti", limites = etudes), conventions = cv("atteinte"))),
                   d07(cb(de("1999-03-01", sit = "autre", limites = etudes), conventions = cv("atteinte")))),
              list("rentes RE1", "rentes RE1", c("dossiers DO4", "rentes RE1")))
# avis d'actuary, Q3 (a) : limite non déterminable pour une ligne candidate (seuil de D07 (b) fourni,
# s07 : clé partagée)
nd_d07 <- function(r) { x <- ligne(r$controles_non_executes, "D07c", NULL); paste(x$table, x$colonne, x$cause)[x$table != "evenements"] }
deux_limites_re1 <- avec(function(b) {
  b$parametres <- rbind(b$parametres[!(b$parametres$parametre %in% "age_limite"), ],
                        tab("parametres", id_garantie_souscrite = "GS3", parametre = "age_limite", age_min = c(0L, 18L),
                            age_max = c(17L, 120L), valeur = c(25, 26)))
  b })
verifier_egal("D07 (c) : age_limite absent (RE1), à deux valeurs par palier (RE1), absent (DO4), age_limite_etudes à deux valeurs pour un apprenti (DO4) : non exécuté (colonne NA, parametre_non_defini), aucune détection sur la ligne",
              list(nd_d07(cb(nais("1990-03-01"), A, s07, conventions = cv("atteinte"))),
                   nd_d07(cb(sans_limite_re1, A, s07, conventions = cv("atteinte"))), d07(cb(sans_limite_re1, A, s07, conventions = cv("atteinte"))),
                   nd_d07(cb(deux_limites_re1, A, s07, conventions = cv("atteinte"))),
                   nd_d07(cb(de("1999-03-01", limites = c(age_limite_conjoint = 65)), A, s07, conventions = cv("atteinte"))),
                   nd_d07(cb(deux_etudes_do4, A, s07, conventions = cv("atteinte")))),
              list(character(0), "rentes NA parametre_non_defini", character(0), "rentes NA parametre_non_defini",
                   "dossiers NA parametre_non_defini", "dossiers NA parametre_non_defini"))
# avis d'actuary après l'audit de (iii) : sur un dossier double_effet à plusieurs enfants, la
# limite non déterminable n'est notée que si elle peut décider de la détection. DO4 : ME1
# (situation autre, age_limite 26 déterminée) et ME2 (apprenti de 27 ans, age_limite_etudes à
# deux valeurs) ; ME1 de 16 ans, non éteint de façon déterminée, écarte le dossier quel que soit
# ME2 ; ME1 de 27 ans, éteint, laisse la détection suspendue à ME2
r_jeune <- cb(deux_enfants_do4("2010-03-01"), A, s07, conventions = cv("atteinte"))
r_eteint <- cb(deux_enfants_do4("1999-03-01"), A, s07, conventions = cv("atteinte"))
verifier_egal("D07 (c) : DO4 à deux enfants, ME1 jeune (limite déterminée non atteinte) et ME2 au paramètre ambigu : aucune ligne parametre_non_defini, aucune détection ; ME1 éteint et ME2 ambigu : ligne maintenue (dossiers, colonne NA), aucune détection de DO4",
              list(nd_d07(r_jeune), d07(r_jeune), nd_d07(r_eteint), d07(r_eteint)),
              list(character(0), character(0), "dossiers NA parametre_non_defini", "rentes RE1"))
# avis d'actuary (réserve m1 de l'audit) : un enfant jamais éteint (handicapé sous
# prolongation_handicap, ou de naissance manquante, D03a) écarte lui aussi le dossier quel que
# soit l'enfant ambigu ; témoin : ME1 handicapé sans prolongation, éteint à 27 ans
b1 <- deux_enfants_do4("1999-03-01"); b1$famille$situation[b1$famille$id_membre != "ME2"] <- "handicape"
b1$garanties_souscrites$prolongation_handicap[b1$garanties_souscrites$id_garantie_souscrite == "GS5"] <- TRUE
b1b <- b1; b1b$garanties_souscrites$prolongation_handicap[b1b$garanties_souscrites$id_garantie_souscrite == "GS5"] <- FALSE
b2 <- deux_enfants_do4("1999-03-01"); b2$famille$date_naissance[b2$famille$id_membre != "ME2"] <- NA
r_b2 <- cb(b2, A, s07, conventions = cv("atteinte"))
verifier_egal("D07 (c) : DO4, ME1 handicapé sous prolongation_handicap et ME2 ambigu : aucune ligne parametre_non_defini ; sans prolongation (témoin) : ligne maintenue ; ME1 de naissance manquante (D03a émis) et ME2 ambigu : aucune ligne",
              list(nd_d07(cb(b1, A, s07, conventions = cv("atteinte"))), nd_d07(cb(b1b, A, s07, conventions = cv("atteinte"))), nd_d07(r_b2),
                   unique(paste(ligne(r_b2$controles, "D03a")$table, ligne(r_b2$controles, "D03a")$colonne,
                                ligne(r_b2$controles, "D03a")$identifiants))),
              list(character(0), "dossiers NA parametre_non_defini", character(0), "famille date_naissance ME1|2025-02-01"))
# constat M2 de l'audit : aucune conversion d'une colonne refusée avant le contrôle des causes
# (la batterie tourne sous options(warn = 2))
op <- options(warn = 2)
m2 <- lapply(list(avec(function(b) { b$famille$date_deces <- rep("abc", nrow(b$famille)); b }),
                  avec(function(b) { b$evenements$date_effet <- rep("abc", nrow(b$evenements)); b })), function(b)
  tryCatch(nd_d07(cb(b, conventions = cv("atteinte"))), error = function(e) conditionMessage(e)))
options(op)
verifier_egal("D07 (c) sous options(warn = 2), famille.date_deces ou evenements.date_effet en chaîne : sans avertissement, non exécuté (type_incompatible) sur dossiers et rentes",
              m2, rep(list(c("dossiers NA type_incompatible", "rentes NA type_incompatible")), 2L))
# constat m1 de l'audit : croissance avec D02c et D07 (c) exécutés (seuils et conventions
# déclarés) : n dossiers double effet non clos de l'assuré de ME1 (n paires enfant, dossier)
# et n conjoints en famille (D02c) ; travail de controler_base à 4 000 et 1 000 dossiers (même
# mesure et même borne que le test de croissance précédent ; environ 3,7 si linéaire, 8,6 si
# calculer_age accumule ses résultats élément par élément ; mesuré). Les garanties y sont peu
# nombreuses : la croissance en nombre de garanties portant un paramètre (constat M3) est
# testée à la section règle B (#35 ; .chevauchements, hors de D07 (c), y était quadratique).
perf_decl <- function(n) {
  b <- de("1999-03-01")
  dz <- b$dossiers[rep(nrow(b$dossiers), n), ]; dz$id_dossier <- sprintf("DX%06d", seq_len(n)); b$dossiers <- rbind(b$dossiers, dz)
  fz <- b$famille[rep(1L, n), ]; fz$id_membre <- sprintf("MX%06d", seq_len(n)); fz$lien <- "conjoint"; fz$situation <- NA
  b$famille <- rbind(b$famille, fz)
  b
}
travail_decl <- function(n) {
  travail_cb(perf_decl(n), declarations = list(seuils = seuils_age(0, 120)), conventions = conv_age)
}
r <- cb(perf_decl(20L), declarations = list(seuils = seuils_age(0, 120)), conventions = conv_age)
verifier("performance : D02c et D07 (c) exécutés (aucun non exécuté ; seule ligne de D07 : D07b sur rentes, seuil d07b_mois absent) ; travail de 1 000 à 4 000 dossiers double effet et conjoints multiplié par moins de 6",
         nrow(ligne(r$controles_non_executes, c("D02c", "D07c"), NULL)) == 0L &&
           identical(paste(ligne(r$controles_non_executes, D07S, NULL)[, c("code", "table", "cause")], collapse = " "),
                     "D07b rentes declaration_absente") && ligne(r$controles, "D07c", "dossiers")$nombre == 21L &&
           travail_decl(4000L) / travail_decl(1000L) < 6)
verifier("D07 (c) : convention de limite d'âge hors liste : plan_invalide (M164)",
         all(c(motif_de(cb(base_ref, conventions = cv("atteinte", "plus_proche"))),
               motif_de(cb(base_ref, conventions = cv("atteinte", "naissance_31_decembre"))),
               motif_de(cb(base_ref, conventions = cv("au_terme")))) == "plan_invalide"))
# point 4 d'actuary : cause directe prioritaire sur le refus induit d'une règle P empêchée (D12)
r <- cb(multi, A0)
verifier_egal("D12 : une règle V empêchée par une cause directe (contrats.date_effet type_incompatible) et par le refus D12 de sa table garde la cause directe ; D03g (rejouée) garde vue_empechee (refus de la table d'origine, rang 7, dictionnaire 1.6, P12)",
              list(ligne(r$controles_non_executes, "D02a", "contrats", "date_terme")$cause,
                   ligne(r$controles_non_executes, "D03f", "cotisations", NA)$cause,
                   ligne(r$controles_non_executes, "D03g", "contrats", "date_saisie_fin")$cause,
                   refus(r, "vue_empechee", "contrats")$origine),
              list("type_incompatible", "type_incompatible", "vue_empechee", "contrats.date_effet"))
# M185 : la cause directe prime sur tout refus induit, celui de la règle B compris
# (clé étrangère visant une table refusée) ; ordre : non_implemente, cause directe, refus_induit
r <- cb(avec(function(b) { b$adherents$autre <- 1; b$contrats$date_terme <- as.character(b$contrats$date_terme); b }))
verifier_egal("M185, règle B : contrats refusée par refus_induit (adherents refusée) et contrats.date_terme refusée pour son type : D02a garde la cause directe ; D02a sur date_fin (refus induit seul) garde refus_induit",
              list(refus(r, "refus_induit", "contrats")$origine,
                   ligne(r$controles_non_executes, "D02a", "contrats", "date_terme")$cause,
                   ligne(r$controles_non_executes, "D02a", "contrats", "date_fin")$cause),
              list("adherents", "type_incompatible", "refus_induit"))
r <- cb(avec(function(b) { b$sinistres$autre <- 1; b }))
verifier_egal("M185, règle B, deux règles de même clé : D02b sur evenements.date_saisie, empêchée par le refus induit de evenements (date d'effet) et par le refus direct de sinistres (lien de la fille), garde la cause directe",
              list(refus(r, "refus_induit", "evenements")$origine,
                   ligne(r$controles_non_executes, "D02b", "evenements", "date_saisie")$cause),
              list("sinistres;dossiers;rentes", "colonne_inconnue"))
r <- cb(avec(function(b) { b$adherents$autre <- 1; b$evenements$date_saisie <- as.character(b$evenements$date_saisie); b }))
x <- r$enjeu[r$enjeu$composante == "montant_evenement", ]
verifier_egal("M185, enjeu : montant_evenement lit evenements.montant (refus induit) puis evenements.date_saisie (type incompatible) : la composante porte la cause directe",
              list(unique(x$cause), with(ligne(r$controles_non_executes, "montant_evenement", "evenements"), paste(colonne, cause))),
              list("type_incompatible", "date_saisie type_incompatible"))
# #38 : un refus induit de portée table né d'une règle P empêchée (D12, M178) se combine à
# d'autres refus. Défaut de forme : sinistres.date_declaration en texte (type_incompatible),
# lue par la règle P de la vue à A0 (2025-06-30, antérieur à l'extraction) ; les tables qui
# en dépendent portent un refus_induit d'origine sinistres.date_declaration, puis de proche
# en proche. D02c sur assures lit sinistres (emploi assures_sinistre : des lignes refus_induit
# d'abord) puis affiliations (emploi assures_affiliation : une autre cause pour la même clé
# (D02c, assures, NA)). (a) cette autre cause est declaration_absente (seuil
# assures_affiliation absent) ; (b) elle est age_non_defini (AS1 née après le début de son
# affiliation, seuils complets). Ordre des causes décidé en M194 et M195 (age_non_defini au
# rang 4, declaration_absente au rang 6, refus_induit au rang 7) : la cause visée est celle
# de l'autre emploi, rendue à A0 comme à l'extraction (#36 ; avant #36, la première cause
# émise, refus_induit). Le refus_induit naît d'un défaut de forme, non d'une valeur
# manquante : le cas reste valable après #33.
form_d12 <- avec(function(b) { b$sinistres$date_declaration <- as.character(b$sinistres$date_declaration); b })
form_d12_age <- avec(function(b) { b$sinistres$date_declaration <- as.character(b$sinistres$date_declaration)
                                   b$assures$date_naissance[1L] <- D("2016-06-01"); b })
seuils_sans_affiliation <- seuils_age(0, 120)
seuils_sans_affiliation$d02c_age_max$assures_affiliation <- NULL
# refus de portée table nés d'une règle P empêchée : vue_empechee sur la table d'origine
# (dictionnaire 1.6, P12, marquée « (vue_empechee) »), refus_induit sur ses filles
refus_induits_d12 <- function(r) {
  x <- r$refus_tables[r$refus_tables$motif %in% c("refus_induit", "vue_empechee"), ]
  paste0(x$table, ifelse(x$motif == "vue_empechee", " (vue_empechee)", ""), "<-", x$origine)
}
induits_attendus <- c("famille<-sinistres", "sinistres (vue_empechee)<-sinistres.date_declaration", "dossiers<-sinistres",
                      "beneficiaires<-famille;dossiers", "rentes<-famille;dossiers", "evenements<-sinistres;dossiers;rentes",
                      "prestations<-dossiers;rentes", "victimes<-sinistres", "evaluations_gestion<-dossiers")
r_a <- cb(form_d12, A0, declarations = list(seuils = seuils_sans_affiliation), conventions = conv_age)
verifier_egal("#38 (a) : refus induit D12 (sinistres.date_declaration en texte, A0) croisé avec D02c sur assures, seuil assures_affiliation absent : sinistres.date_declaration type_incompatible, refus induits de proche en proche ; à l'extraction, la ligne (D02c, assures, NA) porte declaration_absente",
              list(ligne(r_a$controles_non_executes, "D02c", "sinistres", "date_declaration")$cause,
                   refus_induits_d12(r_a),
                   ligne(cb(form_d12, A, declarations = list(seuils = seuils_sans_affiliation), conventions = conv_age)$controles_non_executes,
                         "D02c", "assures", NA)$cause),
              list("type_incompatible", induits_attendus, "declaration_absente"))
verifier_egal("#36, X1 (#38 (a)) : à A0, une seule ligne (D02c, assures, NA), qui porte declaration_absente (rang 6) et non refus_induit (rang 7, M195)",
              ligne(r_a$controles_non_executes, "D02c", "assures", NA)$cause, "declaration_absente")
r_b <- cb(form_d12_age, A0, declarations = list(seuils = seuils_age(0, 120)), conventions = conv_age)
verifier_egal("#38 (b) : refus induit D12 (sinistres.date_declaration en texte, A0) croisé avec age_non_defini (AS1 née le 2016-06-01, après le début de son affiliation, seuils complets) : sinistres.date_declaration type_incompatible, refus induits de proche en proche ; à l'extraction, la ligne (D02c, assures, NA) porte age_non_defini",
              list(ligne(r_b$controles_non_executes, "D02c", "sinistres", "date_declaration")$cause,
                   refus_induits_d12(r_b),
                   ligne(cb(form_d12_age, A, declarations = list(seuils = seuils_age(0, 120)), conventions = conv_age)$controles_non_executes,
                         "D02c", "assures", NA)$cause),
              list("type_incompatible", induits_attendus, "age_non_defini"))
verifier_egal("#36, X2 (#38 (b)) : à A0, une seule ligne (D02c, assures, NA), qui porte age_non_defini (rang 4) et non refus_induit (rang 7, M195)",
              ligne(r_b$controles_non_executes, "D02c", "assures", NA)$cause, "age_non_defini")
# v1.5.2 (#43, constat 2 de l'audit) : défaut de forme d'une colonne de visibilité qu'aucune
# règle P ne lit (garanties_souscrites.date_effet, cotisations.date_mouvement) : à A0, refus
# induit de portée table d'origine « table.colonne », propagé aux filles (M178) ; aucune ligne
# inscrite dans vue$visibilite_non_determinee, vue provisoire ; rien à l'extraction. Témoin :
# evenements.date_saisie, lue par une règle P, inchangé.
en_texte <- function(t, c1) avec(function(b) { b[[t]][[c1]] <- as.character(b[[t]][[c1]]); b })
f152 <- list(gs = en_texte("garanties_souscrites", "date_effet"), co = en_texte("cotisations", "date_mouvement"),
             ev = en_texte("evenements", "date_saisie"))
r152 <- lapply(f152, cb, arrete = A0)
verifier_egal("v1.5.2 (#43) : garanties_souscrites.date_effet en texte, A0 : refus induit de portée table d'origine garanties_souscrites.date_effet, propagé aux tables filles ; aucune ligne non déterminée ; vue provisoire",
              list(refus_induits_d12(r152$gs), unique(refus(r152$gs, "vue_empechee", "garanties_souscrites")$portee),
                   nrow(r152$gs$vue$visibilite_non_determinee), r152$gs$vue$provisoire),
              list(c("garanties_souscrites (vue_empechee)<-garanties_souscrites.date_effet", "parametres<-garanties_souscrites",
                     "affiliations<-garanties_souscrites", "dossiers<-garanties_souscrites", "beneficiaires<-dossiers",
                     "rentes<-dossiers", "evenements<-dossiers;rentes", "prestations<-dossiers;rentes",
                     "cotisations<-garanties_souscrites", "evaluations_gestion<-dossiers", "designations<-affiliations",
                     "ayants_droit_sante<-affiliations"), "table", 0L, TRUE))
verifier_egal("v1.5.2 (#43) : cotisations.date_mouvement en texte, A0 : refus induit de portée table de cotisations seule, d'origine cotisations.date_mouvement ; aucune ligne non déterminée ; vue provisoire ; témoin evenements.date_saisie (règle P) : même refus induit",
              list(refus_induits_d12(r152$co), nrow(r152$co$vue$visibilite_non_determinee), r152$co$vue$provisoire,
                   refus_induits_d12(r152$ev)[1L], r152$ev$vue$provisoire),
              list("cotisations (vue_empechee)<-cotisations.date_mouvement", 0L, TRUE, "evenements (vue_empechee)<-evenements.date_saisie", TRUE))
verifier("v1.5.2 (#43) : à l'extraction, aucun refus induit ni vue provisoire (vue totale) ; invariant de M178 sur ces bases à A0 (provisoire ⇒ ligne non déterminée, ou refus de portée table justifié)",
         all(vapply(f152, function(b) { r <- cb(b, A); !any(r$refus_tables$motif %in% c("refus_induit", "vue_empechee")) && !r$vue$provisoire }, NA)) &&
           all(vapply(r152, invariant_vue, NA)))
# date d'une partie de ligne illisible par sa forme (sinistres.date_instruction en texte) : non
# convertie (aucun avertissement), partie masquée ; aucun refus induit (v1.5.2 : colonne de
# visibilité de la ligne seulement)
r <- cb(en_texte("sinistres", "date_instruction"), A0)
verifier_egal("v1.5.2 (#43) : sinistres.date_instruction en texte, A0 : bilan rendu sans conversion de la colonne, aucun refus induit",
              list(refus(r, "type_incompatible", "sinistres")$colonne, any(r$refus_tables$motif == "refus_induit")),
              list("date_instruction", FALSE))
# #36, X3 : une cause directe (affiliations.date_debut manquante, manquant_obligatoire, lue par
# l'emploi assures_affiliation) prime sur declaration_absente (seuil d02c_age_max de l'emploi
# assures_sinistre absent), émise avant elle pour la même clé (D02c, assures, NA) ; avant #36,
# la première émise, declaration_absente (mesuré)
seuils_sans_sinistre <- seuils_age(0, 120)
seuils_sans_sinistre$d02c_age_max$assures_sinistre <- NULL
r <- cb(avec(function(b) { b$affiliations$date_debut[1L] <- NA; b }), A,
        declarations = list(seuils = seuils_sans_sinistre), conventions = conv_age)
verifier_egal("#36, X3 : affiliations.date_debut manquante (manquant_obligatoire, rang 3) et seuil assures_sinistre absent (declaration_absente, rang 6) : une seule ligne (D02c, assures, NA), qui porte manquant_obligatoire",
              list(refus(r, "manquant_obligatoire", "affiliations")$colonne,
                   ligne(r$controles_non_executes, "D02c", "assures", NA)$cause),
              list("date_debut", "manquant_obligatoire"))
# #36 : ordre des sept rangs (M195) sur .dedoublonner_non_executes(), une clé émise deux fois
# (spécification, § 3.1). Un représentant par rang (rang 3 : type_incompatible, cause directe) ;
# pour chacune des 21 paires de rangs, dans les deux ordres d'émission, la cause de plus petit
# rang est retenue.
causes_rangs <- c("non_implemente", "non_lisible", "type_incompatible", "age_non_defini",
                  "parametre_non_defini", "declaration_absente", "refus_induit")
ne_de <- function(causes) data.frame(code = "D02c", table = "assures", colonne = NA_character_, cause = causes,
                                     stringsAsFactors = FALSE)
dedoublonner <- function(causes) ns$.dedoublonner_non_executes(ne_de(causes), d)
paires <- utils::combn(7L, 2L)
retenues <- unlist(lapply(seq_len(ncol(paires)), function(k) {
  i <- paires[1L, k]; j <- paires[2L, k]
  c(dedoublonner(causes_rangs[c(i, j)])$cause, dedoublonner(causes_rangs[c(j, i)])$cause)
}))
verifier_egal("#36 : 21 paires des sept rangs, dans les deux ordres d'émission (42 cas) : une ligne, la cause de plus petit rang",
              retenues, causes_rangs[rep(paires[1L, ], each = 2L)])
# deux causes directes : la plus petite dans l'ordre des codes du dictionnaire, quel que soit
# l'ordre d'émission (spécification `donnees` v1.6, § 3.1, #59 ; avant #59 : la première émise)
verifier_egal("#36, #59 : deux causes directes (rang 3), la plus petite dans l'ordre du dictionnaire l'emporte, dans les deux ordres (type_incompatible avant manquant_obligatoire, controles.csv avant defauts.csv) ; sous-cas lettré (D10a) direct",
              list(dedoublonner(c("type_incompatible", "manquant_obligatoire"))$cause,
                   dedoublonner(c("manquant_obligatoire", "type_incompatible"))$cause,
                   dedoublonner(c("D10a", "type_incompatible"))$cause,
                   dedoublonner(c("declaration_absente", "D10a"))$cause),
              list("type_incompatible", "type_incompatible", "type_incompatible", "D10a"))
x <- ns$.dedoublonner_non_executes(rbind(ne_de("refus_induit"),
                                         data.frame(code = "D02a", table = "contrats", colonne = "date_fin",
                                                    cause = c("declaration_absente", "refus_induit"), stringsAsFactors = FALSE)), d)
verifier_egal("#36, #59 : refus_induit seul sur sa clé retenu ; deux clés, une ligne chacune, dans l'ordre du bilan (contrats avant assures ; avant #59 : ordre de première émission)",
              list(dedoublonner("refus_induit")$cause, paste(x$code, x$colonne, x$cause), rownames(x)),
              list("refus_induit", c("D02a date_fin declaration_absente", "D02c NA refus_induit"), c("1", "2")))
verifier_egal("#36 : une cause ni rangée ni motif de refus (inconnue, visibilite_non_determinee, lettre sur un code lettré D01ab ou D03hz, sous-cas non déclaré D05z) est une erreur interne ; D10a accepté",
              vapply(list(c("refus_induit", "cause_inconnue"), "visibilite_non_determinee", "D01ab", "D03hz", "D05z", "D10a"),
                     function(cz) tryCatch({ dedoublonner(cz); "aucune" }, error = function(e)
                       if (startsWith(conditionMessage(e), "erreur interne de provie : ")) "erreur interne" else "autre"), ""),
              c(rep("erreur interne", 5L), "aucune"))
# point 5 d'actuary : D10 (a) sur dossiers.id_garantie_souscrite, garantie non rattachée
q5 <- avec(function(b) { b$evenements <- b$evenements[-c(1L, 3L), ]; b$sinistres$nature_sinistre[2L] <- "deces"; b })
r <- cb(q5)
x <- r$enjeu[r$enjeu$motif == "D10a" & r$enjeu$composante == "ij_en_vigueur", ]
verifier_egal("D10 (a) sur dossiers.id_garantie_souscrite d'un dossier incapacite en service (DO3, 40 par jour) : ij_en_vigueur chiffré, rangée non_rattache, sans cause",
              list(x$garantie, x$montant, x$nombre_valeurs, x$cause),
              list(c("non_rattache", "ensemble"), c(40, 40), c(1L, 1L), rep(NA_character_, 2L)))
x <- r$enjeu[r$enjeu$motif == "D10a" & r$enjeu$garantie == "non_rattache", ]
verifier_egal("D10 (a), garantie non rattachée : capital et rente sans événement du type, aucune valeur et sans cause ; paiements inchangés",
              list(x$composante, x$montant, x$cause),
              list(ns$COMPOSANTES_ENJEU$composante[1:4], c(1240, 0, 0, 40), rep(NA_character_, 4L)))
# constat M1 de l'audit : un défaut de forme de evenements.id_rente (lu par la seule valeur
# brute de l'indemnité journalière) laisse la valeur rattachée chiffrée
r <- cb(avec(function(b) { b$evenements <- b$evenements[-3L, ]; b$evenements$id_rente <- rep(1, nrow(b$evenements)); b }))
x <- r$enjeu[r$enjeu$motif == "type_incompatible" & r$enjeu$composante == "ij_en_vigueur" & r$enjeu$famille == "ensemble", ]
verifier_egal("enjeu : evenements.id_rente de type incompatible (refus de colonne) : ij_en_vigueur rattaché (DO3, 40 par jour) chiffré, sans cause",
              list(refus(r, "type_incompatible", "evenements")$colonne, x$garantie, x$montant, x$nombre_valeurs, x$cause),
              list("id_rente", c("incapacite", "ensemble"), c(40, 40), c(1L, 1L), rep(NA_character_, 2L)))
# disjonction (ADR 0010, neuvième série, (c)) : les noms des composantes d'enjeu, codes des
# lignes de composantes dans controles_non_executes, ne recoupent aucun code de contrôle ni de défaut
verifier_egal("disjonction : composantes d'enjeu et codes de controles.csv et defauts.csv",
              intersect(unique(ns$COMPOSANTES_ENJEU$composante), c(d$controles$code, d$defauts$code)), character(0))
# M185, #36 : toute cause de controles_non_executes rangée (.RANGS_CAUSES) ou motif de refus
# (cause directe : code de controles.csv ou de defauts.csv, sous-cas lettrés compris depuis le
# dictionnaire 1.6), le rang cherché d'abord (refus_induit et vue_empechee sont aussi des codes
# de controles.csv), sur l'ensemble des appels de controler_base() du fichier, qui couvrent les
# six causes non directes émises par le moteur ; les rangs sont ceux de M195 (refus_induit au
# rang 7, cause directe au rang 3) ; vue_empechee partage le rang 7 (M684, C-VE5)
# non_lisible n'a plus de producteur depuis le commit de #81 (spécification `donnees` v1.9, § 9.5 :
# le sous-cas du maintien de D11a lit maintien_deces ; T10 levé) : la cause reste dans la liste
# fermée et à son rang (jugement d'expert, erratum du projet de dictionnaire 1.6, § 11.3 (a)),
# aucun appel ne l'émet ; seules la définition de la constante et sa place dans .RANGS_CAUSES la
# nomment dans le code du package
verifier_egal("#81 : CAUSE_NON_LISIBLE sans producteur : deux lignes de code de R/ la nomment (définition, .RANGS_CAUSES)",
              { src <- unlist(lapply(list.files(file.path(racine, "R"), "\\.R$", full.names = TRUE), readLines, encoding = "UTF-8"))
                code <- sub("#.*$", "", src)
                trimws(code[grepl("CAUSE_NON_LISIBLE", code)]) },
              c("CAUSE_NON_LISIBLE <- \"non_lisible\"",
                ".RANGS_CAUSES <- c(stats::setNames(1:2, c(CAUSE_NON_IMPLEMENTE, CAUSE_NON_LISIBLE)),"))
rangee <- causes_vues %in% names(ns$.RANGS_CAUSES)
motif_refus <- !rangee & causes_vues %in% c(d$controles$code, d$defauts$code)
verifier_egal("M185, #36, C-VE5 : causes de controles_non_executes toutes rangées ou motifs de refus (appels du fichier, six causes non directes émises couvertes, vue_empechee et population_non_transmise comprises ; non_lisible sans producteur depuis #81, jamais émise) ; rangs 1 à 7 de M195, vue_empechee au rang 7 (M684), population_non_transmise au rang 8 (M1136)",
              list(causes_vues[!rangee & !motif_refus],
                   setdiff(c("non_implemente", "declaration_absente", "age_non_defini", "parametre_non_defini",
                             "vue_empechee", "population_non_transmise"), causes_vues), intersect("non_lisible", causes_vues),
                   ns$.RANGS_CAUSES, ns$.RANG_CAUSE_DIRECTE),
              list(character(0), character(0), character(0),
                   c(non_implemente = 1L, non_lisible = 2L, age_non_defini = 4L, parametre_non_defini = 5L,
                     declaration_absente = 6L, refus_induit = 7L, vue_empechee = 7L, population_non_transmise = 8L), 3L))
# M684 (S-1 (a)) : rang 7 à deux valeurs, départagées par .ordre_codes() (refus_induit d'abord) ;
# toute cause d'un autre rang l'emporte (déclaration absente au rang 6)
verifier_egal("M684 : départage du rang 7 : refus_induit avant vue_empechee, dans les deux ordres ; declaration_absente (rang 6) avant les deux ; cause directe (rang 3) avant tout",
              list(ns$.cause_retenue(c("vue_empechee", "refus_induit"), d), ns$.cause_retenue(c("refus_induit", "vue_empechee"), d),
                   ns$.cause_retenue(c("vue_empechee", "declaration_absente"), d), ns$.cause_retenue(c("vue_empechee", "D03g"), d)),
              list("refus_induit", "refus_induit", "declaration_absente", "D03g"))
verifier("#36 : visibilite_non_determinee jamais cause de controles_non_executes (appels du fichier)",
         !("visibilite_non_determinee" %in% causes_vues))

section("donnees : contrôles écrits à la fermeture partielle de #34, premier lot : D07 (a) et (b), D08, D10 (d) (spécification `donnees` v1.6, §§ 8.0 bis à 8.4)")

# Les bases sont celles de la base de référence, une altération par cas ; conventions de
# limite d'âge fournies (D07 (c) exécuté, sans détection : ME1 né en 2010) ; seuil de D07 (b)
# grand (1000 mois) hors des cas de D07 (b), pour isoler le contrôle étudié.
ex34 <- function(code, f = ns$FAMILLES_CALCUL) lapply(f, function(x) list(motif = code, famille = x, action = "exclure"))
hy34 <- function(code, valeur) lapply(ns$REFERENTIELS, function(x) list(motif = code, referentiel = x, poste = "tous", valeur = valeur))
requises_sx <- c(paste("exclusions", ns$FAMILLES_CALCUL, "X;S 1"), paste("hypotheses", ns$REFERENTIELS, "X;S 1"))
requises_hs <- paste("hypotheses", ns$REFERENTIELS, "H;S 1")

# --- seuil d07b_mois (§ 8.2 ; plan, rubrique seuils)
verifier_egal("d07b_mois : seuil connu du plan, canonisé en entier ; refusé s'il n'est pas un entier au moins égal à 1 ou s'il est une liste (plan_invalide)",
              list(ns$SEUIL_MOIS_D07B, motif_de(controler_base(base_ref, A, s34(0))), motif_de(controler_base(base_ref, A, s34(2.5))),
                   motif_de(controler_base(base_ref, A, s34(c(6, 7)))), motif_de(controler_base(base_ref, A, s34(list(rentes = 6)))),
                   motif_de(controler_base(base_ref, A, s34(6)))),
              list("d07b_mois", "plan_invalide", "plan_invalide", "plan_invalide", "plan_invalide", "aucun"))
verifier_egal("d07b_mois : plafond technique .MOIS_D07B_MAX (débordement d'entier de ajouter_mois() pour une date de l'année 9999) ; au-delà (plafond + 1, .Machine$integer.max, 1e10) : plan_invalide ; au plafond : admis, D07 (b) sans détection",
              list(motif_de(controler_base(base_ref, A, s34(ns$.MOIS_D07B_MAX + 1))), motif_de(controler_base(base_ref, A, s34(.Machine$integer.max))),
                   motif_de(controler_base(base_ref, A, s34(1e10))), co34(controler_base(base_ref, A, s34(ns$.MOIS_D07B_MAX), cv34), "D07b"),
                   ns$ajouter_mois(as.Date("9999-12-31"), ns$.MOIS_D07B_MAX) > 0,
                   tryCatch(ns$ajouter_mois(as.Date("9999-12-31"), ns$.MOIS_D07B_MAX + 1), warning = function(w) "débordement")),
              list("plan_invalide", "plan_invalide", "plan_invalide", character(0), TRUE, "débordement"))

# --- D07 (b) : extinction présumée (§ 8.2 ; critères C07b-1 à C07b-5)
# RE1 en service à A (fin_service EV6 d'effet 2036), dernier paiement PR3 le 2025-04-01
r <- controler_base(base_ref, A, s34(6), cv34)
verifier_egal("D07 (b) : RE1 en service, dernier paiement le 2025-04-01, d07b_mois 6, A = extraction : détecté (rentes, colonne NA, présomptive) ; S ou X : exclusion par famille et signalement par référentiel attendus (traitements X;S, ordre de defauts.csv)",
              list(co34(r, "D07b"), ligne(r$controles, "D07b")$colonne, rq34(r, "D07b")),
              list("rentes presomptive RE1", NA_character_, requises_sx))
verifier_egal("D07 (b) : 20 mois (2026-12-01 < A) détecté ; 21 mois (2027-01-01) non",
              list(co34(controler_base(base_ref, A, s34(20), cv34), "D07b"), co34(controler_base(base_ref, A, s34(21), cv34), "D07b")),
              list("rentes presomptive RE1", character(0)))
borne34 <- avec(function(b) { b$prestations$date_reglement[3L] <- D("2025-03-30"); b$prestations$date_saisie[3L] <- D("2025-03-30"); b })
verifier_egal("D07 (b), C07b-1 : PR3 réglé le 2025-03-30, arrêté 2025-06-30 : depuis exactement 3 mois, non détecté (« plus de », strict) ; d07b_mois 2 (plus de 2 mois) : détecté",
              list(co34(controler_base(borne34, A0, s34(3), cv34), "D07b"), co34(controler_base(borne34, A0, s34(2), cv34), "D07b")),
              list(character(0), "rentes presomptive RE1"))
susp34 <- ev34(borne34, id_evenement = "EV7", id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE1", type_evenement = "suspension",
               date_effet = D("2025-05-01"), date_saisie = D("2025-05-02"))
sansp34 <- avec(function(b) { b$prestations <- b$prestations[-3L, ]; b })
verifier_egal("D07 (b), C07b-2 et C07b-3 : RE1 suspendue (EV7 suspension) non détectée ; sans prestation, référence = ouverture EV5 (2025-02-01) : 4 mois détecté, 5 mois non",
              list(co34(controler_base(susp34, A0, s34(2), cv34), "D07b"), co34(controler_base(sansp34, A0, s34(4), cv34), "D07b"),
                   co34(controler_base(sansp34, A0, s34(5), cv34), "D07b")),
              list(character(0), "rentes presomptive RE1", character(0)))
r <- controler_base(base_ref, A, conventions = cv34)
r_e <- controler_base(eteinte34, A, conventions = cv34)
verifier_egal("D07 (b), C07b-4 : sans d07b_mois, RE1 en service : non exécuté (rentes, colonne NA, declaration_absente), ligne seuils d07b_mois (nombre_lignes NA) ; RE1 éteinte (fin_service d'effet 2026-01-01) : ni ligne, ni exigence",
              list(ne34(r, "D07b"), rq34(r, "D07b"), ne34(r_e, "D07b"), rq34(r_e, "D07b")),
              list("rentes NA declaration_absente", "seuils d07b_mois NA NA", character(0), character(0)))
verifier_egal("D07 (b), C07b-4 : unité de visibilité non déterminée (RE1 sans date de saisie, A0) : exigence (prudent) ; dossier incapacite en service (DO3 sans sortie) : exigence sur dossiers",
              list(ne34(controler_base(avec(function(b) { b$rentes$date_saisie <- D(NA); b }), A0, conventions = cv34), "D07b"),
                   ne34(controler_base(avec(function(b) { b$evenements <- b$evenements[-3L, ]; b$evenements$date_effet[5L] <- D("2026-01-01"); b }),
                                       A, conventions = cv34), "D07b")),
              list("rentes NA declaration_absente", "dossiers NA declaration_absente"))
verifier_egal("D07 (b), C07b-5 : PR4 (paiement de RE1 réglé le 2025-06-01) sans date de saisie, A0, d07b_mois 2 : peut être le dernier paiement, RE1 écartée, cause (γ) declaration_absente (D03g) ; témoin PR4 saisi : non détecté",
              list(co34(controler_base(pr_nd34, A0, s34(2), cv34), "D07b"), ne34(controler_base(pr_nd34, A0, s34(2), cv34), "D07b"),
                   co34(controler_base(within(pr_nd34, prestations$date_saisie[4L] <- D("2025-06-01")), A0, s34(2), cv34), "D07b")),
              list(character(0), "rentes NA declaration_absente", character(0)))
r_x <- controler_base(base_ref, A, c(s34(6), list(exclusions = ex34("D07b"))), cv34)
r_s <- controler_base(base_ref, A, c(s34(6), list(hypotheses = hy34("D07b", "signalement"))), cv34)
r_h <- controler_base(base_ref, A, c(s34(6), list(hypotheses = hy34("D07a", "regle"))), cv34)
verifier_egal("D07 (b), traitement X;S : exclusion déclarée pour chaque famille, placée ; signalement déclaré, placé ; hypothèse (H) déclarée pour D07a : ne couvre pas D07b, exclusion par famille et signalement par référentiel toujours attendus ; hypothèse déclarée pour D07b (sans H) : plan_invalide",
              list(paste(r_x$exclusions$famille, r_x$exclusions$action, r_x$exclusions$nombre_lignes), rq34(r_x, "D07b"),
                   paste(ligne(r_s$signalements, "D07b")$detection, ligne(r_s$signalements, "D07b")$identifiants), rq34(r_s, "D07b"),
                   rq34(r_h, "D07b"), motif_de(controler_base(base_ref, A, c(s34(6), list(hypotheses = hy34("D07b", "extinction"))), cv34))),
              list(paste(ns$FAMILLES_CALCUL, "exclure 1"), character(0), "presomptive RE1", character(0), requises_sx, "plan_invalide"))
r <- controler_base(inc34, A, s34(6), cv34)
verifier_egal("D07 (a) et (b) : DO3 en service, dernier paiement PR1 le 2024-07-01, assuré décédé (SI1) : deux constats sur dossiers, D07a (exacte H;S) et D07b (présomptive X;S), une clé par sous-cas (M660)",
              list(co34(r, D07S), sort(unique(rq34(r, D07S))), ligne(r$controles, D07S, "dossiers")$code),
              list(c("dossiers exacte DO3", "dossiers presomptive DO3", "rentes presomptive RE1"),
                   sort(c(paste("exclusions", ns$FAMILLES_CALCUL, "X;S 2"), paste("hypotheses", ns$REFERENTIELS, "H;S 1"),
                          paste("hypotheses", ns$REFERENTIELS, "X;S 2"))), c("D07a", "D07b")))

# --- D07 (a) : extinction non enregistrée, décès connu ailleurs (§ 8.1 ; critères C07a-1 à C07a-7)
inc_s34 <- ev34(inc34, id_evenement = "EV7", id_sinistre = "SI2", id_dossier = "DO3", type_evenement = "suspension",
                date_effet = D("2024-08-01"), date_saisie = D("2024-08-02"))
r <- controler_base(inc34, A, s34(1000), cv34)
verifier_egal("D07 (a), C07a-1 (i) : DO3 incapacite en service, décès de l'assuré AS1 (SI1, 2025-01-10) : détecté (dossiers, exacte), hypothèse ou signalement attendu par référentiel ; avant la saisie de SI1 (arrêté 2024-12-31) : non ; DO3 éteint (base de référence, sortie EV3) : non ; C07a-4 : DO3 suspendu : détecté",
              list(co34(r, "D07a"), rq34(r, "D07a"), co34(controler_base(inc34, D("2024-12-31"), s34(1000), cv34), "D07a"),
                   co34(controler_base(base_ref, A, s34(1000), cv34), "D07a"), co34(controler_base(inc_s34, A, s34(1000), cv34), "D07a")),
              list("dossiers exacte DO3", requises_hs, character(0), character(0), "dossiers exacte DO3"))
verifier_egal("D07 (a), C07a-1 (i) : rente d'invalidité RE2 en service, assuré du sinistre (AS1) décédé : détectée ; RE1 (rente d'éducation) dont le membre ME1 est l'assuré AS2 (famille.id_assure_membre), décédé le 2026-03-01 (SI3) : détectée à A, non à A0",
              list(co34(controler_base(inv34, A, s34(1000), cv34), "D07a"), co34(controler_base(membre34, A, s34(1000), cv34), "D07a"),
                   co34(controler_base(membre34, A0, s34(1000), cv34), "D07a")),
              list("rentes exacte RE2", "rentes exacte RE1", character(0)))
# GS6 (double_effet) et GS7 (rente_conjoint) portent conjoint_vise : absente sur GS7, la colonne est
# refusée (manquant_obligatoire) et D14 bloqué (réserve R3 d'`actuary`)
verifier_egal("D07 (a), C07a-2 (ii) et C07a-5 : second_deces du dossier double_effet DO5 (SI1), conjoint ME2 rattaché à SI1 : sa rente RE3 sur le dossier rente_education DO2 détectée ; rente de conjoint RE3 du même sinistre (configuration de D10 (f)) : non détectée par D07 (M335)",
              list(co34(controler_base(de34("DO2"), A, s34(1000), cv34), "D07a"), co34(controler_base(de34("DO6"), A, s34(1000), cv34), "D07a")),
              list("rentes exacte RE3", character(0)))
# rente de conjoint RE3 sur DO6, dont le dossier porte un autre sinistre SI3 (même décès déclaré
# deux fois) : hors configuration de D10 (f), le second_deces de DO5 (SI1, ME2 rattaché) la
# détecte, que RE1 (rente d'éducation de SI1) soit présente ou non (appariement terme à terme
# du sinistre, constat M1 de l'audit léger de #34)
autre34 <- function(avec_re1) {
  b <- de34("DO6")
  b$sinistres <- rbind(b$sinistres, tab("sinistres", id_sinistre = "SI3", id_assure = "AS1", nature_sinistre = "deces",
    date_survenance = D("2025-01-10"), date_declaration = D("2025-01-20"), canal_declaration = "beneficiaire", gestionnaire = "interne",
    date_saisie = D("2025-01-21")))
  b$dossiers$id_sinistre[b$dossiers$id_dossier == "DO6"] <- "SI3"
  b$evenements$id_sinistre[b$evenements$id_dossier %in% "DO6"] <- "SI3"
  if (!avec_re1) {
    b$rentes <- b$rentes[b$rentes$id_rente != "RE1", ]
    b$evenements <- b$evenements[!(b$evenements$id_rente %in% "RE1"), ]
    b$prestations <- b$prestations[!(b$prestations$id_rente %in% "RE1"), ]
  }
  b
}
verifier_egal("D07 (a), C07a-5 : rente de conjoint RE3 sur DO6 d'un autre sinistre (SI3) que le dossier double_effet DO5 (SI1) : détectée, avec et sans RE1 ; témoin, même sinistre (configuration de D10 (f)) : non détectée",
              lapply(list(autre34(TRUE), autre34(FALSE), de34("DO6")), function(b) co34(controler_base(b, A, s34(1000), list(age = "revolu")), "D07a")),
              list("rentes exacte RE3", "rentes exacte RE3", character(0)))
verifier_egal("D07 (a), C07a-3 (iii) : RE4, autre rente du membre ME1, éteinte par fin_service deces_beneficiaire (2026-01-01) : RE1 détectée ; à l'arrêté 2025-12-31 (avant l'effet) : non",
              list(co34(controler_base(iii34, A, s34(1000), cv34), "D07a"), co34(controler_base(iii34, D("2025-12-31"), s34(1000), cv34), "D07a")),
              list("rentes exacte RE1", character(0)))
membre_nd34 <- within(membre34, {
  sinistres$date_survenance[3L] <- D("2025-03-01"); sinistres$date_declaration[3L] <- D("2025-03-05"); sinistres$date_saisie[3L] <- D(NA)
})
verifier_egal("D07 (a), C07a-6 : décès de AS2 porté par SI3 sans date de saisie (A0) : RE1 écartée, cause (γ) declaration_absente (D03g) ; témoin SI3 saisi le 2025-03-06 : détectée",
              list(co34(controler_base(membre_nd34, A0, s34(1000), cv34), "D07a"), ne34(controler_base(membre_nd34, A0, s34(1000), cv34), "D07a"),
                   co34(controler_base(within(membre_nd34, sinistres$date_saisie[3L] <- D("2025-03-06")), A0, s34(1000), cv34), "D07a")),
              list(character(0), "rentes NA declaration_absente", "rentes exacte RE1"))
r <- controler_base(inc34, A, c(s34(1000), list(hypotheses = hy34("D07a", "regle"))), cv34)
verifier_egal("D07 (a) : hypothèse déclarée par référentiel : placée (hypotheses_defaut), aucune attente",
              list(paste(ligne(r$hypotheses_defaut, "D07a", champ = "motif")$referentiel, ligne(r$hypotheses_defaut, "D07a", champ = "motif")$nombre),
                   rq34(r, "D07a")),
              list(paste(ns$REFERENTIELS, 1L), character(0)))

# --- D08 : rechute enregistrée comme nouveau sinistre (§ 8.3 ; critères C08-1 à C08-5)
# SI3, arrêt de travail de AS1 survenu le 2024-10-15, 44 jours après la sortie EV3
# (reprise_travail, 2024-09-01) de SI2 ; délai de rechute de GS2 (dossier DO3 de SI2)
r <- controler_base(d08_34(), A, s34(1000), cv34)
verifier_egal("D08 : SI3 survenu 44 jours après la sortie reprise_travail de SI2 (délai 60) : détecté (sinistres, colonne NA, présomptive), hypothèse ou signalement attendu par référentiel",
              list(co34(r, "D08"), ligne(r$controles, "D08")$colonne, rq34(r, "D08")),
              list("sinistres presomptive SI3", NA_character_, requises_hs))
verifier_egal("D08, C08-1 à C08-3 : délai 45 (écart délai - 1) détecté ; délai 44 (écart égal) non ; sortie fin_droits non ; écart négatif (SI3 survenu le 2024-08-15) non",
              list(co34(controler_base(d08_34(delai = 45), A, s34(1000), cv34), "D08"),
                   co34(controler_base(d08_34(delai = 44), A, s34(1000), cv34), "D08"),
                   co34(controler_base(d08_34(motif = "fin_droits"), A, s34(1000), cv34), "D08"),
                   co34(controler_base(d08_34("2024-08-15"), A, s34(1000), cv34), "D08")),
              list("sinistres presomptive SI3", character(0), character(0), character(0)))
r <- controler_base(d08_34(delai = NA), A, s34(1000), cv34)
r_d <- controler_base(within(d08_34(), evenements$date_saisie[3L] <- D(NA)), A0, s34(1000), cv34)
verifier_egal("D08, C08-4 : delai_rechute_jours absent pour une paire candidate : non exécuté (sinistres, colonne NA, parametre_non_defini), aucune détection ; C08-5 : sortie EV3 sans date de saisie (A0) : SI3 écarté, cause (γ) declaration_absente (D03g)",
              list(co34(r, "D08"), ne34(r, "D08"), co34(r_d, "D08"), ne34(r_d, "D08")),
              list(character(0), "sinistres NA parametre_non_defini", character(0), "sinistres NA declaration_absente"))
verifier_egal("D08 : nouveau sinistre SI3 sans date de saisie (non déterminé à A0), délai absent : hors de la population, aucune ligne parametre_non_defini ; témoin SI3 saisi : parametre_non_defini",
              list(ne34(controler_base(within(d08_34(delai = NA), sinistres$date_saisie[3L] <- D(NA)), A0, s34(1000), cv34), "D08"),
                   ne34(controler_base(d08_34(delai = NA), A0, s34(1000), cv34), "D08")),
              list(character(0), "sinistres NA parametre_non_defini"))
r <- controler_base(d08_34(), A, c(s34(1000), list(hypotheses = hy34("D08", "signalement"))), cv34)
verifier_egal("D08 : signalement déclaré par référentiel : placé, aucune attente",
              list(paste(ligne(r$signalements, "D08")$table, ligne(r$signalements, "D08")$identifiants), rq34(r, "D08")),
              list("sinistres SI3", character(0)))

# --- D10 (d) : passage en invalidité sans garantie invalidité (§ 8.4 ; critères C10d-1 à C10d-3)
pass34 <- function(b) ev34(b, id_evenement = "EV7", id_sinistre = "SI2", type_evenement = "passage_invalidite", date_effet = D("2024-08-01"),
                           date_saisie = D("2024-08-02"), categorie_invalidite = "cat2")
gs5_34 <- function(b, college = "ensemble", effet = "2015-01-01") {
  b$garanties_souscrites <- rbind(b$garanties_souscrites, tab("garanties_souscrites", id_garantie_souscrite = "GS5", id_contrat = "CT1",
    code_garantie = "invalidite", college = college, date_effet = D(effet), type_assiette = "salaire_reference",
    regle_complement = "forfaitaire", periodicite_prestation = "mensuelle", terme_prestation = "echu", periodicite_cotisation = "mensuelle"))
  b
}
r <- controler_base(pass34(base_ref), A, s34(1000), cv34)
verifier_egal("D10 (d), C10d-1 : passage_invalidite EV7 de SI2, dont le dossier DO3 (CT1, ensemble) n'a aucune version invalidite : détecté (evenements, colonne NA, exacte), signalement (S), aucune déclaration ; GS5 invalidite (CT1, ensemble) en vigueur : non ; C10d-2 : GS5 d'effet 2025-01-01, après la survenance : détecté",
              list(co34(r, "D10d"), ligne(r$controles, "D10d")$colonne, paste(ligne(r$signalements, "D10d")$identifiants), rq34(r, "D10d"),
                   co34(controler_base(gs5_34(pass34(base_ref)), A, s34(1000), cv34), "D10d"),
                   co34(controler_base(gs5_34(pass34(base_ref), effet = "2025-01-01"), A, s34(1000), cv34), "D10d")),
              list("evenements exacte EV7", NA_character_, "EV7", character(0), character(0), "evenements exacte EV7"))
nd_do34 <- function(b) {
  b <- gs5_34(b, college = "cadres")
  b$dossiers <- rbind(b$dossiers, tab("dossiers", id_dossier = "DO4", id_sinistre = "SI2", id_garantie_souscrite = "GS5", date_ouverture = D(NA)))
  b
}
verifier_egal("D10 (d), C10d-3 : DO4 de SI2 (GS5 invalidite, collège cadres) sans date d'ouverture, A0 : EV7 écarté, cause (γ) declaration_absente (DO4 non déterminé sous D03g, dictionnaire 1.6, P18 (a) ; avant 60b : manquant_obligatoire) ; témoin DO4 ouvert : non détecté",
              list(co34(controler_base(nd_do34(pass34(base_ref)), A0, s34(1000), cv34), "D10d"),
                   ne34(controler_base(nd_do34(pass34(base_ref)), A0, s34(1000), cv34), "D10d"),
                   co34(controler_base(within(nd_do34(pass34(base_ref)), dossiers$date_ouverture[4L] <- D("2024-09-02")), A0, s34(1000), cv34), "D10d")),
              list(character(0), "evenements NA declaration_absente", character(0)))
sans_do34 <- function(b, survenance = "2025-05-01") {
  b$sinistres <- rbind(b$sinistres, tab("sinistres", id_sinistre = "SI3", id_assure = "AS1", nature_sinistre = "arret_travail",
    date_survenance = D(survenance), date_declaration = D(survenance) + 1, canal_declaration = "assure", gestionnaire = "interne",
    date_saisie = D(survenance) + 2))
  ev34(b, id_evenement = "EV7", id_sinistre = "SI3", type_evenement = "passage_invalidite", date_effet = D(survenance) + 30,
       date_saisie = D(survenance) + 31, categorie_invalidite = "cat2")
}
fin34 <- function(b, saisie) within(b, {
  affiliations$date_fin <- D("2025-03-31"); affiliations$motif_fin <- "depart_entreprise"; affiliations$date_saisie_fin <- D(saisie)
})
verifier_egal("D10 (d), sinistre SI3 sans dossier (§ 8.0 bis, point 5) : AF1 (collège ensemble) couvre la survenance au contrat CT1 sans invalidite : détecté ; CT1 avec une version invalidite d'un autre collège (cadres) : détecté (clé (id_contrat, affiliations.college), réserve R1) ; témoin, version invalidite du collège de AF1 (ensemble) : non ; affiliation finie le 2025-03-31 avant la survenance (fin saisie le 2025-04-02) : détecté ; fin saisie après A0 (inconnue à A0, couverture ouverte), survenance 2025-04-15 : non ; assuré AS2 (contrat individuel CT2 sans invalidite) : détecté",
              list(co34(controler_base(sans_do34(base_ref), A, s34(1000), cv34), "D10d"),
                   co34(controler_base(gs5_34(sans_do34(base_ref), "cadres"), A, s34(1000), cv34), "D10d"),
                   co34(controler_base(gs5_34(sans_do34(base_ref)), A, s34(1000), cv34), "D10d"),
                   co34(controler_base(fin34(gs5_34(sans_do34(base_ref)), "2025-04-02"), A, s34(1000), cv34), "D10d"),
                   co34(controler_base(fin34(gs5_34(sans_do34(base_ref, "2025-04-15")), "2025-09-01"), A0, s34(1000), cv34), "D10d"),
                   co34(controler_base(within(sans_do34(base_ref), sinistres$id_assure[3L] <- "AS2"), A, s34(1000), cv34), "D10d")),
              list("evenements exacte EV7", "evenements exacte EV7", character(0), "evenements exacte EV7", character(0),
                   "evenements exacte EV7"))

# --- statut de service commun (§ 8.0 bis, point 3) : D07 (c) le lit (rente suspendue non éteinte)
r <- controler_base(within(susp34, famille$date_naissance <- D("1995-01-01")), A0, s34(1000), cv34)
verifier_egal("statut de service commun : RE1 suspendue (EV7), ME1 de 30 ans à A0 : D07 (c) la détecte (non éteinte), D07 (b) non (pas en service)",
              list(co34(r, "D07c"), co34(r, c("D07a", "D07b"))), list("rentes exacte RE1", character(0)))

# --- fausses alarmes de D07 (b) et D08 sur les bases propres (C07b-6, C08-6 ; constat partiel, la
# puissance est renvoyée à #117) : aucune détection aux arrêtés des dix couples, sous les plans de
# référence (d07b_mois = 6 pour J2, J4, V1, V2)
source(file.path(racine, "tests", "references.R"), local = TRUE)
fa34 <- vapply(match(COUPLES_DECES, COUPLES_REFERENCE$couple), function(i) {
  e <- entrees_couple(i)
  r <- controler_base(e$base, as.Date(COUPLES_REFERENCE$arrete[i]), e$plan$donnees, e$plan$conventions)
  nrow(ligne(r$controles, c(D07S, "D08", "D10d")))
}, 0L)
verifier_egal("C07b-6, C08-6 (constat partiel) : D07, D08 et D10 (d) ne détectent rien sur les bases des dix couples, à leurs arrêtés et sous leurs plans de référence",
              fa34, rep(0L, length(COUPLES_DECES)))

# --- batterie de substitution (W9, #40, critère 6 (c)) sur des bases du lot à éléments non
# déterminés : détection ssi dans tous les états, ligne de controles_non_executes ssi le verdict varie
w9_34 <- list(list(pr_nd34, A0, s34(2), cv34), list(membre_nd34, A0, s34(1000), cv34),
              list(within(d08_34(), evenements$date_saisie[3L] <- D(NA)), A0, s34(1000), cv34),
              list(within(d08_34(), evenements$date_saisie[3L] <- D(NA)), A0, s34(1), cv34),
              list(nd_do34(pass34(base_ref)), A0, s34(1000), cv34),
              list(within(sans_do34(base_ref, "2025-04-15"), affiliations$date_saisie <- D(NA)), A0, s34(1000), cv34),
              list(avec(function(b) { b$rentes$date_saisie <- D(NA); b }), A0, s34(1), cv34))
verifier("W9 (#34) : batterie de substitution des règles V sur les bases à éléments non déterminés de D07 (a), D07 (b), D08 et D10 (d) (prestation, sinistre, sortie, dossier, affiliation, rente)",
         all(vapply(w9_34, function(k) batterie_c40(k[[1L]], k[[2L]], k[[3L]], k[[4L]]), NA)))

section("donnees : contrôles écrits à la fermeture partielle de #34, second lot : clôture du dossier dans le statut de service, D10 (e), D10 (f), D11, D12, D14 (spécification `donnees` v1.6.2, §§ 8.0 bis et 8.5 à 8.9)")

# Bases de la base de référence et du premier lot (cv34, s34, ev34, co34, ne34, rq34, de34, inc34,
# inv34, autre34), une altération par cas.

# --- statut de service : cloture_dossier d'un dossier incapacite parmi les extinctions,
# reouverture_dossier sans classe (§ 8.0 bis, point 3, v1.6.2)
clot34 <- function(b) ev34(b, id_evenement = "EV7", id_sinistre = "SI2", id_dossier = "DO3", type_evenement = "cloture_dossier",
                           date_effet = D("2024-08-01"), date_saisie = D("2024-08-02"), motif = "regle")
reouv34 <- function(b) ev34(b, id_evenement = "EV8", id_sinistre = "SI2", id_dossier = "DO3", type_evenement = "reouverture_dossier",
                            date_effet = D("2024-09-01"), date_saisie = D("2024-09-02"))
reserv34 <- function(b) ev34(b, id_evenement = "EV9", id_sinistre = "SI2", id_dossier = "DO3", type_evenement = "ouverture_service",
                             date_effet = D("2024-10-01"), date_saisie = D("2024-10-02"), montant = 40)
verifier_egal("statut de service (v1.6.2) : DO3 incapacite en service (sans sortie), assuré décédé : D07 (a) et (b) ; cloture_dossier EV7 du 2024-08-01 : éteint, ni D07 (a) ni (b), ni exigence de d07b_mois ; reouverture_dossier EV8 seule : toujours éteint ; ouverture_service EV9 après la réouverture : en service, D07 (a) et (b)",
              list(co34(controler_base(inc34, A, s34(6), cv34), D07S), co34(controler_base(clot34(inc34), A, s34(6), cv34), D07S),
                   rq34(controler_base(clot34(inc34), A, conventions = cv34), D07S),
                   co34(controler_base(reouv34(clot34(inc34)), A, s34(6), cv34), D07S),
                   co34(controler_base(reserv34(reouv34(clot34(inc34))), A, s34(6), cv34), D07S)),
              list(c("dossiers exacte DO3", "dossiers presomptive DO3", "rentes presomptive RE1"), "rentes presomptive RE1",
                   "seuils d07b_mois NA NA", "rentes presomptive RE1",
                   c("dossiers exacte DO3", "dossiers presomptive DO3", "rentes presomptive RE1")))

# --- D10 (e) : qualité du bénéficiaire incompatible avec la garantie (§ 8.5 ; C10e-1 à C10e-3)
# BE2, seul bénéficiaire d'un dossier de chaque garantie (id_membre renseigné pour les qualités
# conjoint_survivant et enfant_a_charge seulement, condition du dictionnaire) ; pour deces, BE1 de DO1
be34 <- function(b, dossier, qualite) {
  b$beneficiaires <- rbind(b$beneficiaires, tab("beneficiaires", id_beneficiaire = "BE2", id_dossier = dossier,
    id_membre = if (qualite %in% c("conjoint_survivant", "enfant_a_charge")) "ME1" else NA_character_, qualite = qualite, part = 1,
    date_saisie = D("2025-02-03")))
  b
}
qualites34 <- c("conjoint_survivant", "enfant_a_charge", "designe", "heritiers", "non_identifie")
grille34 <- list(deces = function(q) within(base_ref, { beneficiaires$qualite <- q
                   beneficiaires$id_membre <- if (q %in% c("conjoint_survivant", "enfant_a_charge")) "ME1" else NA_character_ }),
                 double_effet = function(q) be34(de34("DO2"), "DO5", q), rente_conjoint = function(q) be34(de34("DO2"), "DO6", q),
                 rente_education = function(q) be34(base_ref, "DO2", q), incapacite = function(q) be34(base_ref, "DO3", q),
                 invalidite = function(q) be34(inv34, "DO4", q))
m34 <- sapply(names(grille34), function(g) vapply(qualites34, function(q) {
  x <- co34(controler_base(grille34[[g]](q), A, s34(1000), cv34), "D10e")
  if (length(x) == 0L) "" else paste(x, collapse = ",")
}, ""))
attendu34 <- sapply(names(grille34), function(g) {
  ifelse(qualites34 %in% ns$.QUALITES_COMPATIBLES[[g]], "", paste("beneficiaires exacte", if (g == "deces") "BE1" else "BE2"))
})
dimnames(attendu34) <- dimnames(m34)
verifier_egal("D10 (e), C10e-1 : une case par garantie et par qualité (matrice de compatibilité du § 8.5) : compatible, non détecté ; incompatible, détecté (beneficiaires, exacte)",
              m34, attendu34)
verifier_egal("D10 (e) : matrice de compatibilité du § 8.5 (jugement d'expert visé le 13 novembre 2026)",
              ns$.QUALITES_COMPATIBLES,
              list(deces = c("conjoint_survivant", "enfant_a_charge", "designe", "heritiers", "non_identifie"),
                   double_effet = c("enfant_a_charge", "non_identifie"), rente_conjoint = "conjoint_survivant",
                   rente_education = "enfant_a_charge", incapacite = character(0), invalidite = character(0)))
r <- controler_base(be34(base_ref, "DO3", "heritiers"), A, s34(1000), cv34)
r_x <- controler_base(be34(base_ref, "DO3", "heritiers"), A, c(s34(1000), list(exclusions = ex34("D10e"))), cv34)
verifier_egal("D10 (e), C10e-2 : héritiers sur le dossier incapacite DO3 : constat sur beneficiaires, colonne qualite ; X : exclusion attendue par famille (quatre), aucun signalement ; exclusion déclarée pour chaque famille : placée",
              list(co34(r, "D10e"), ligne(r$controles, "D10e")$colonne, rq34(r, "D10e"), nrow(ligne(r$signalements, "D10e")),
                   paste(ligne(r_x$exclusions, "D10e", champ = "motif")$famille, ligne(r_x$exclusions, "D10e", champ = "motif")$nombre_lignes)),
              list("beneficiaires exacte BE2", "qualite", paste("exclusions", ns$FAMILLES_CALCUL, "X 1"), 0L,
                   paste(ns$FAMILLES_CALCUL, 1L)))
r <- controler_base(within(be34(base_ref, "DO3", "heritiers"), beneficiaires$qualite[2L] <- "ami"), A, s34(1000), cv34)
# #105, lot V, G1 : D10e en logique de Kleene ; aucune qualité n'est compatible avec incapacite : la
# qualité refusée de BE2 (colonne obligatoire, présente) est incompatible quelle que soit sa valeur,
# BE2 détecté (avant G1 : règle bloquée, cause hors_domaine, M169, aucune détection)
verifier_egal("D10 (e), C10e-3 : qualite hors domaine (« ami ») sur le dossier incapacite DO3 : vrai déterminé, BE2 détecté, aucune ligne non exécutée (#105, G1)",
              list(ne34(r, "D10e"), co34(r, "D10e")), list(character(0), "beneficiaires exacte BE2"))

# --- D10 (f) : décès du conjoint saisi sur un dossier et pas sur l'autre (§ 8.6 ; C10f-1 à C10f-4)
# de34("DO6") : rente de conjoint RE3 (DO6, SI1, ouverte le 2025-02-03) et dossier double_effet DO5
# (SI1) dont le second_deces EV9 est du 2026-02-01 (saisi le 2026-02-05)
r <- controler_base(de34("DO6"), A, s34(1000), cv34)
verifier_egal("D10 (f), C10f-1 et C10f-3 : second_deces EV9 de DO5 et rente de conjoint RE3 du même sinistre non éteinte : détecté (evenements, exacte, EV9), hypothèse ou signalement attendu par référentiel ; D07 (a) ne détecte pas RE3 (M335) ; à A0 (EV9 saisi après) : non",
              list(co34(r, "D10f"), ligne(r$controles, "D10f")$colonne, rq34(r, "D10f"), co34(r, "D07a"),
                   co34(controler_base(de34("DO6"), A0, s34(1000), cv34), "D10f")),
              list("evenements exacte EV9", NA_character_, requises_hs, character(0), character(0)))
verifier_egal("D10 (f), C10f-1 et C10f-2 : fin_service deces_beneficiaire EV10 de RE3 sans second_deces : détecté (EV10) ; les deux saisis (EV9 et EV10) : non ; sans dossier double_effet (GS6 en deces) : non",
              list(co34(controler_base(fs34(sans_sd34(de34("DO6"))), A, s34(1000), cv34), "D10f"),
                   co34(controler_base(fs34(de34("DO6")), A, s34(1000), cv34), "D10f"),
                   co34(controler_base(within(fs34(sans_sd34(de34("DO6"))), garanties_souscrites$code_garantie[5L] <- "deces"),
                                       A, s34(1000), cv34), "D10f")),
              list("evenements exacte EV10", character(0), character(0)))
verifier_egal("D10 (f) : rente de conjoint RE3 sur DO6 d'un autre sinistre (SI3) que DO5 (SI1) : hors configuration (égalité terme à terme du sinistre), non détecté par D10 (f), détecté par D07 (a)",
              list(co34(controler_base(autre34(TRUE), A, s34(1000), list(age = "revolu")), "D10f"),
                   co34(controler_base(autre34(TRUE), A, s34(1000), list(age = "revolu")), "D07a")),
              list(character(0), "rentes exacte RE3"))
clot_rc34 <- ev34(de34("DO6"), id_evenement = "EV11", id_sinistre = "SI1", id_dossier = "DO6", type_evenement = "cloture_dossier",
                  date_effet = D("2025-06-01"), date_saisie = D("2025-06-02"), motif = "autre")
verifier_egal("statut de service (v1.6.2) et D10 (f) : le dossier DO6 de la rente de conjoint clos (cloture_dossier EV11) sans fin_service : RE3 garde la classe de ses propres événements (non éteinte), D10 (f) détecte EV9",
              co34(controler_base(clot_rc34, A, s34(1000), cv34), "D10f"), "evenements exacte EV9")
nd10f34 <- within(fs34(de34("DO6"), "2025-04-01", "2025-04-02"), {
  evenements$date_effet[evenements$id_evenement == "EV9"] <- D("2025-03-01")
  evenements$date_saisie[evenements$id_evenement == "EV9"] <- D(NA)
})
r <- controler_base(nd10f34, A0, s34(1000), cv34)
verifier_egal("D10 (f), C10f-4 : fin_service EV10 de RE3 (2025-04-01), second_deces EV9 sans date de saisie (A0) : EV10 écarté, cause (γ) declaration_absente (D03g) ; témoin EV9 saisi : cohérent, non détecté",
              list(co34(r, "D10f"), ne34(r, "D10f"),
                   co34(controler_base(within(nd10f34, evenements$date_saisie[evenements$id_evenement == "EV9"] <- D("2025-03-02")),
                                       A0, s34(1000), cv34), "D10f")),
              list(character(0), "evenements NA declaration_absente", character(0)))
r <- controler_base(de34("DO6"), A, c(s34(1000), list(hypotheses = hy34("D10f", "signalement"))), cv34)
verifier_egal("D10 (f) : signalement déclaré par référentiel : placé, aucune attente",
              list(paste(ligne(r$signalements, "D10f")$table, ligne(r$signalements, "D10f")$identifiants), rq34(r, "D10f")),
              list("evenements EV9", character(0)))

# --- Clé manquante ou vide : apparier_cles() partout (#158, sites 7 et 8a, 8c ; spécification v1.8, § 2.2, B.4, « Clé vide », M396)
# Appels internes sur une copie du contexte de la vue, mutée après sa construction : une clé "" ou
# NA refuse sa table en portée table, aucun de ces sites n'est atteint par une base (sonde de #158).
# Chaque état pour "" et pour le témoin NA, contre un témoin à clés renseignées.
ctx158 <- function(b, arrete, decl, conv, mut = NULL) {
  ctx <- copie40(ns$vue_a_date(b, arrete, decl, conv)$ctx)
  if (!is.null(mut)) mut(ctx)
  ctx
}
constats158 <- function(ctx, regle, code) {
  n0 <- length(ctx$constats)
  regle(ctx)
  k <- ctx$constats[seq_len(length(ctx$constats) - n0) + n0]
  as.integer(unlist(lapply(k, function(x) if (x$code == code) x$lignes)))
}
# 8a, D07 (c) : rente d'éducation RE1 (enfant ME1, 26 ans révolus à A, limite atteinte), détectée
# (ligne 1 de rentes) ; id_membre de RE1 et de ME1 de clé "" : non appariés, non détectée (avant :
# "" apparié à "", détectée) ; clé NA : non détectée, avant et après
d07_158 <- function(z) {
  ctx <- ctx158(nais("2000-03-01"), A, NULL, cv("atteinte"), function(ctx) {
    if (!is.null(z)) { ctx$base$rentes$id_membre[1L] <- z; ctx$base$famille$id_membre[1L] <- z }
  })
  constats158(ctx, ns$.regle_v_limite_age, "D07c")
}
verifier_egal("#158 (8a) D07 (c) (appel interne) : id_membre de RE1 et de ME1 \"\" : non apparié, RE1 non détectée (avant : détectée) ; NA : non détectée ; témoin renseigné : RE1 (ligne 1) détectée",
              list(d07_158(""), d07_158(NA_character_), d07_158(NULL)), list(integer(0), integer(0), 1L))
# 8a, D10 (f) : fin_service EV10 (ligne 8 de evenements) de la rente de conjoint RE3, sans second_deces,
# détecté ; id_rente de EV10 et de RE3 de clé "" : non appariés, non détecté (avant : détecté)
d10f_158 <- function(z) {
  ctx <- ctx158(fs34(sans_sd34(de34("DO6"))), A, s34(1000), cv34, function(ctx) {
    if (!is.null(z)) {
      ctx$base$evenements$id_rente[ctx$base$evenements$id_evenement == "EV10"] <- z
      ctx$base$rentes$id_rente[ctx$base$rentes$id_rente == "RE3"] <- z
    }
  })
  constats158(ctx, ns$.regle_v_deces_conjoint, "D10f")
}
verifier_egal("#158 (8a) D10 (f) (appel interne) : id_rente de EV10 et de RE3 \"\" : non apparié, EV10 non détecté (avant : détecté) ; NA : non détecté ; témoin renseigné : EV10 (ligne 8) détecté",
              list(d10f_158(""), d10f_158(NA_character_), d10f_158(NULL)), list(integer(0), integer(0), 8L))
# 8c, .index_jointure() : "" et NA ne s'apparient à rien, des deux côtés, y compris parmi des clés
# primaires "" en double (`doubles` exclut "" et NA ; les lignes i et j passent par apparier_cles())
ij158 <- function(mut = NULL) {
  r <- ns$.index_jointure(ctx158(base_ref, A, NULL, NULL, mut), "dossiers", "id_dossier", c("DO1", "", NA, "DO2"))
  list(as.integer(r), is.null(attr(r, "occurrences")))
}
verifier_egal("#158 (8c) .index_jointure() : témoin DO1, DO2 aux lignes 1 et 2 ; dossiers 2 et 3 de clé \"\" ou NA : DO2 non apparié, \"\" et NA jamais (avant et après) ; DO1 en double : lignes 1, 2 et 3 en occurrences",
              list(ij158(), ij158(function(ctx) ctx$base$dossiers$id_dossier[2:3] <- ""),
                   ij158(function(ctx) ctx$base$dossiers$id_dossier[2:3] <- NA_character_),
                   ij158(function(ctx) ctx$base$dossiers$id_dossier[2:3] <- "DO1")),
              list(list(c(1L, NA, NA, 2L), TRUE), list(c(1L, NA, NA, NA), TRUE), list(c(1L, NA, NA, NA), TRUE),
                   list(c(1L, NA, NA, NA), FALSE)))
# site 7, .existe_kleene() et .date_parente() : clés "" et NA appariées à rien (apparier_cles()) ;
# témoin A (vrai : ligne `vrai` de clé A ; inconnu : ligne `possible` de clé B)
verifier_egal("#158 (7) .existe_kleene() : clés A, \"\", NA face à des lignes de clés A, \"\", NA : vrai pour A seule ; B face à une ligne `possible` : inconnu",
              ns$.existe_kleene(c("A", "", NA, "B"), c("A", "", NA, "B"), c(TRUE, TRUE, TRUE, FALSE), c(FALSE, FALSE, FALSE, TRUE))[c("valeurs", "inconnu")],
              list(valeurs = c(TRUE, FALSE, FALSE, FALSE), inconnu = c(FALSE, FALSE, FALSE, TRUE)))
# Site 8d (#158) : appariements bruts de clés des règles V et des lectures de paramètres, passés à
# apparier_cles(). Appels internes ; les règles sont lues dans un environnement qui masque une
# fonction de lecture (`env158`) quand le site n'a pas d'effet visible autrement.
env158 <- function(fn, ...) { e <- list2env(list(...), parent = environment(fn)); environment(fn) <- e; list(fn = fn, env = e) }
# D13 (.regle_v_clotures) : SI1 décès sans instruction, dossier décès à prestation capital ; sinistre
# SI1 de clé "" aux sinistres et aux dossiers : non apparié, SI1 non détecté (avant : détecté) ; NA :
# non détecté (avant et après, le filtre [!is.na(.)] écartait déjà NA)
ib158 <- avec(function(b) { b$sinistres$date_instruction[1L] <- NA; b })
d13_158 <- function(z) {
  ctx <- ctx158(ib158, A, NULL, NULL, function(ctx) {
    if (!is.null(z)) {
      ctx$base$sinistres$id_sinistre[1L] <- z
      ctx$base$dossiers$id_sinistre[ctx$base$dossiers$id_sinistre == "SI1"] <- z
    }
  })
  constats158(ctx, ns$.regle_v_clotures, "D13")
}
verifier_egal("#158 (8d) D13 (appel interne) : id_sinistre de SI1 \"\" aux sinistres et aux dossiers : non apparié, SI1 non détecté (avant : détecté) ; NA : non détecté ; témoin renseigné : SI1 (ligne 1) détecté",
              list(d13_158(""), d13_158(NA_character_), d13_158(NULL)), list(integer(0), integer(0), 1L))
# D10 (d) (.regle_v_garanties) : un passage en invalidité dont le sinistre n'a aucun dossier fait lire
# les colonnes de couverture (contrats.id_contrat) ; `.cause_lecture()` masquée (le type
# passage_invalidite est hors du domaine de la base : la lecture serait toujours refusée) ; id_sinistre de
# l'événement et des dossiers de clé "" ou NA : aucun dossier apparié, colonnes de couverture lues (avant
# : "" et NA appariés, colonnes non lues) ; témoin renseigné : dossier trouvé, colonnes non lues
b10d158 <- avec(function(b) {
  b$evenements <- rbind(b$evenements, tab("evenements", id_evenement = "EV90", id_sinistre = "SI1", id_dossier = "DO1",
                                          type_evenement = "passage_invalidite", date_effet = D("2025-03-01"), date_saisie = D("2025-03-02")))
  b })
d10d_158 <- function(z) {
  ctx <- ctx158(b10d158, A, NULL, NULL, function(ctx) {
    if (!is.null(z)) {
      ctx$base$evenements$id_sinistre[ctx$base$evenements$id_evenement == "EV90"] <- z
      ctx$base$dossiers$id_sinistre[] <- z
    }
  })
  e <- env158(ns$.regle_v_garanties, .cause_lecture = function(...) NULL)
  e$env$.regle_vue <- local({ cible <- e$env; function(ctx, code, table, colonne, lit, ...) if (code == "D10d") assign("lit", lit, envir = cible) })
  e$fn(ctx)
  "contrats.id_contrat" %in% e$env$lit
}
verifier_egal("#158 (8d) D10 (d) (appel interne) : id_sinistre du passage et des dossiers \"\" ou NA : aucun dossier apparié, colonnes de couverture lues (avant : non lues) ; témoin renseigné : non lues",
              list(d10d_158(""), d10d_158(NA_character_), d10d_158(NULL)), list(TRUE, TRUE, FALSE))
# D07 (c), double effet (.regle_v_limite_age) : DO4 non candidat s'il est clos ; DO4 clos par EV9 ; id_dossier
# de DO4 et de EV9 de clé "" ou NA : non apparié, DO4 non clos donc candidat, détecté (avant : clos,
# non détecté) ; témoin renseigné : clos, seule la rente RE1 est détectée
cl158 <- function(z) {
  ctx <- ctx158(de("1999-03-01", clos = TRUE), A, s34(1000), cv34, function(ctx) {
    if (!is.null(z)) {
      ctx$base$dossiers$id_dossier[ctx$base$dossiers$id_dossier == "DO4"] <- z
      ctx$base$evenements$id_dossier[ctx$base$evenements$id_evenement == "EV9"] <- z
    }
  })
  n0 <- length(ctx$constats)
  ns$.regle_v_limite_age(ctx)
  k <- ctx$constats[seq_len(length(ctx$constats) - n0) + n0]
  unlist(lapply(k, function(x) if (x$code == "D07c") paste(x$table, paste(x$lignes, collapse = ","))))
}
verifier_egal("#158 (8d) D07 (c) double effet (appel interne) : id_dossier de DO4 et de sa clôture \"\" ou NA : non apparié, DO4 détecté (avant : clos, non détecté) ; témoin renseigné : DO4 clos, RE1 seule",
              list(cl158(""), cl158(NA_character_), cl158(NULL)),
              list(c("rentes 1", "dossiers 4"), c("rentes 1", "dossiers 4"), "rentes 1"))
# D07 (c), sans_m : rente d'éducation RE1 d'id_membre `z` et version de famille de clé `z` candidate.
# `.visibilite_a()` est masquée : candidate pour la ligne 1, `membre` lu dans la base mutée et normalisé
# par `.cle_manquante()` (le "" devient NA), comme à la construction de la vue, avant le marquage
# « \r<ligne> » que `.visibilite_a()` donne à un membre manquant (ce marquage rend la conversion
# sans effet sur la vue réelle : la conversion est une garde) ; la mémoire de la vue est vidée après la
# mutation. `.verdict3()` est masqué pour lire `enfant`. "" : ne s'apparie pas, ni avant (le "" de la
# rente ne vaut pas le NA du membre normalisé) ni après : enfant FALSE, RE1 non détectée. NA des deux
# côtés : seul cas où la conversion change le résultat (avant : NA %in% NA, RE1 dans sans_m, enfant NA,
# inconnu ; après : enfant FALSE). Témoin ME1, ligne de famille hors de la vue : passe par sans_m
# (enfant de la candidate), RE1 détectée. Depuis G3c (#105, lot V), la branche sans_m est dans la lecture
# brute de D07c (.verdict_d07c_brut(), déplacée telle quelle, chemin rapide de la règle en mode
# kleene) : le test l'appelle (verdict de la ligne 1 au lieu du constat de .regle_vue())
sm158 <- function(z, hors_vue = FALSE) {
  ctx <- ctx158(nais("2000-03-01"), A, NULL, cv("atteinte"), function(ctx) {
    ctx$base$rentes$id_membre[1L] <- z
    ctx$base$famille$id_membre[1L] <- z
    if (hors_vue) ctx$retenu$famille[1L] <- FALSE
    ctx$visibilite_vue <- NULL
  })
  e <- env158(ns$.verdict_d07c_brut,
              .visibilite_a = function(ctx, mode = "vue") {
                v <- ns$.visibilite_a(ctx, mode)
                v$candidate <- rep(FALSE, nrow(ctx$base$famille)); v$candidate[1L] <- TRUE
                v$membre <- ns$.cle_manquante(as.character(ctx$base$famille$id_membre))
                v
              })
  e$env$.verdict3 <- local({ cible <- e$env; function(entrees, g, ...) { assign("enfant", entrees$e$valeurs[1L], envir = cible); ns$.verdict3(entrees, g, ...) } })
  r <- e$fn(ctx, "rentes", ctx$conventions$limite_age)
  list(which(as.vector(r) %in% TRUE), e$env$enfant)
}
verifier_egal("#158 (8d) D07 (c) sans_m (appel interne) : id_membre de RE1 \"\" et de la candidate (normalisée NA) : non apparié, enfant FALSE, RE1 non détectée (déjà avant) ; NA des deux côtés : enfant FALSE, RE1 non détectée (avant, sous la vue masquée : NA apparié à NA, enfant NA ; sans effet sur la vue réelle) ; témoin ME1, ligne hors vue : enfant TRUE, RE1 détectée",
              list(sm158(""), sm158(NA_character_), sm158("ME1", TRUE)),
              list(list(integer(0), FALSE), list(integer(0), FALSE), list(1L, TRUE)))
# .parametre_garantie() : paramètres d'id "GS1" et z, valeurs 1 et 2, garanties "GS1", "" et NA
pg158 <- function(z) {
  ctx <- ctx158(base_ref, A, NULL, NULL, function(ctx) {
    ctx$base$parametres <- tab("parametres", id_garantie_souscrite = c("GS1", z), parametre = "age_limite", valeur = c(1, 2))
    ctx$retenu$parametres <- c(TRUE, TRUE)
  })
  r <- ns$.parametre_garantie(ctx, "age_limite", c("GS1", "", NA))
  r$valeur
}
verifier_egal("#158 (8d) .parametre_garantie() : paramètre de clé \"\" non apparié à la garantie \"\" (valeurs 1, NA, NA ; avant : 1, 2, NA) ; NA : 1, NA, NA ; témoin renseigné GS2 : 1, NA, NA",
              list(pg158(""), pg158(NA_character_), pg158("GS2")), list(c(1, NA, NA), c(1, NA, NA), c(1, NA, NA)))
# .cause_nd() : ligne d'evenements inscrite sous parente_non_determinee (ligne 1), parente d'un dossier non
# déterminé (ligne 1) ; clé de lien "" des deux côtés : la parente "" n'est pas rattachée, aucun élément qui explique
# l'écart, erreur interne (avant : cause hors_domaine de la parente "") ; NA : erreur interne ; témoin
# renseigné DO1 : cause hors_domaine (`.visibilite_a()` masquée : statut non déterminé pour toutes les lignes)
cnd158 <- function(z) {
  ctx <- ctx158(base_ref, A, NULL, NULL, function(ctx) {
    ctx$base$evenements$id_dossier[1L] <- z
    ctx$base$dossiers$id_dossier[1L] <- z
    ctx$lignes_nd <- list(list(table = "evenements", colonne = NA_character_, motif = "parente_non_determinee", lignes = 1L,
                               origine = NA_character_),
                          list(table = "dossiers", colonne = NA_character_, motif = "hors_domaine", lignes = 1L, origine = NA_character_))
  })
  e <- env158(ns$.cause_nd, .visibilite_a = function(ctx, mode = "vue") list(statut = lapply(ctx$base, function(x) rep(NA, NROW(x)))))
  tryCatch(e$fn(ctx, list(evenements = list(1L)), 1L, "X", "evenements"),
           error = function(err) if (grepl("^erreur interne de provie", conditionMessage(err))) "erreur interne" else conditionMessage(err))
}
verifier_egal("#158 (8d) .cause_nd() (appel interne) : clé de lien \"\" de l'événement et du dossier : parente non rattachée, erreur interne (avant : cause hors_domaine) ; NA : erreur interne ; témoin DO1 : hors_domaine",
              list(cnd158(""), cnd158(NA_character_), cnd158("DO1")), list("erreur interne", "erreur interne", "hors_domaine"))
# apparier_cles() et cle_renseignee() : seule implémentation de la règle, définie une fois dans R/donnees.R
verifier_egal("#158 apparier_cles() : \"a\", \"\", NA, \"b\" face à \"\", \"b\", NA, \"a\" : 4, NA, NA, 2 (première occurrence, \"\" et NA jamais appariés) ; cle_renseignee() : vrai, faux, faux",
              list(ns$apparier_cles(c("a", "", NA, "b"), c("", "b", NA, "a")), ns$cle_renseignee(c("a", "", NA))),
              list(c(4L, NA, NA, 2L), c(TRUE, FALSE, FALSE)))
verifier("#158 apparier_cles() et cle_renseignee() : définies une fois, dans R/donnees.R ; une seule ligne de R/ écrit match() sur des clés passées par .cle_manquante() (la définition d'apparier_cles() : aucune écriture locale de la règle)",
         { src <- unlist(lapply(list.files(file.path(racine, "R"), "\\.R$", full.names = TRUE), readLines, encoding = "UTF-8"))
           code <- sub("#.*$", "", src)
           sum(grepl("^apparier_cles <- function", src)) == 1L && sum(grepl("^cle_renseignee <- function", src)) == 1L &&
             any(grepl("^apparier_cles <- function", readLines(file.path(racine, "R", "donnees.R"), encoding = "UTF-8"))) &&
             sum(grepl("match\\(.*\\.cle_manquante\\(", code)) == 1L &&
             grepl("match\\(.*\\.cle_manquante\\(", code[which(grepl("^apparier_cles <- function", src)) + 1L]) })

# --- D11 : sinistre hors période de couverture (§ 8.7 ; C11-1 à C11-8)
verifier_egal("D11, C11-1 : AF1 débutant le 2025-02-01, après la survenance de SI1 (2025-01-10) et de SI2 : détectés ; débutant le jour de la survenance de SI1 : SI1 couvert (borne incluse), SI2 détecté ; AF1 finie le 2025-01-09 : SI1 détecté ; finie le 2025-01-10 : couvert",
              list(co34(controler_base(aff34(base_ref, date_debut = D("2025-02-01")), A, s34(1000), cv34), "D11a"),
                   co34(controler_base(aff34(base_ref, date_debut = D("2025-01-10")), A, s34(1000), cv34), "D11a"),
                   co34(controler_base(fin_aff34(base_ref, "2025-01-09", "2025-01-15"), A, s34(1000), cv34), "D11a"),
                   co34(controler_base(fin_aff34(base_ref, "2025-01-10", "2025-01-15"), A, s34(1000), cv34), "D11a")),
              list(rep("sinistres exacte SI1;SI2", 2L), rep("sinistres exacte SI2", 2L), rep("sinistres exacte SI1", 2L), character(0)))
fin_tard34 <- fin_aff34(base_ref, "2024-12-31", "2025-09-01")
r <- controler_base(fin_tard34, A, s34(1000), cv34)
verifier_egal("D11, C11-2 : AF1 finie le 2024-12-31, fin saisie le 2025-09-01 : à A0 (fin inconnue, couverture ouverte) SI1 couvert ; à A, détecté ; S + X : deux constats (date_survenance), signalement écrit, exclusion attendue par famille",
              list(co34(controler_base(fin_tard34, A0, s34(1000), cv34), "D11a"), co34(r, "D11a"), unique(ligne(r$controles, "D11a")$colonne),
                   ligne(r$signalements, "D11a")$identifiants, rq34(r, "D11a")),
              list(character(0), rep("sinistres exacte SI1", 2L), "date_survenance", "SI1", paste("exclusions", ns$FAMILLES_CALCUL, "X 1")))
ind34 <- within(base_ref, {
  contrats$date_terme[2L] <- D("2025-12-31")
  sinistres <- rbind(sinistres, tab("sinistres", id_sinistre = "SI3", id_assure = "AS2", nature_sinistre = "deces",
    date_survenance = D("2026-03-01"), date_declaration = D("2026-03-05"), canal_declaration = "beneficiaire", gestionnaire = "interne",
    date_saisie = D("2026-03-06")))
  dossiers <- rbind(dossiers, tab("dossiers", id_dossier = "DO4", id_sinistre = "SI3", id_garantie_souscrite = "GS4",
                                  date_ouverture = D("2026-03-07")))
})
sd11_34 <- function(b, survenance = "2025-05-01") within(b, sinistres <- rbind(sinistres, tab("sinistres", id_sinistre = "SI3",
  id_assure = "AS1", nature_sinistre = "arret_travail", date_survenance = D(survenance), date_declaration = D(survenance) + 1,
  canal_declaration = "assure", gestionnaire = "interne", date_saisie = D(survenance) + 2)))
verifier_egal("D11, C11-3 et C11-4 : contrat individuel CT2 de terme 2025-12-31, décès SI3 de AS2 le 2026-03-01 (dossier DO4 de GS4) : détecté ; terme le jour du décès : couvert ; SI3 arrêt de travail de AS1 sans dossier, AF1 le couvre : non ; AF1 finie le 2025-03-31 : détecté",
              list(co34(controler_base(ind34, A, s34(1000), cv34), "D11a"),
                   co34(controler_base(within(ind34, contrats$date_terme[2L] <- D("2026-03-01")), A, s34(1000), cv34), "D11a"),
                   co34(controler_base(sd11_34(base_ref), A, s34(1000), cv34), "D11a"),
                   co34(controler_base(fin_aff34(sd11_34(base_ref), "2025-03-31", "2025-04-02"), A, s34(1000), cv34), "D11a")),
              list(rep("sinistres exacte SI3", 2L), character(0), character(0), rep("sinistres exacte SI3", 2L)))
porta34 <- within(fin_aff34(base_ref, "2024-12-31", "2025-01-05", "rupture_contrat_travail"), {
  affiliations <- rbind(affiliations, transform(affiliations, id_affiliation = "AF2", type_affiliation = "portabilite",
    date_debut = D("2025-01-01"), date_fin = D("2025-12-31"), motif_fin = "fin_portabilite", date_saisie = D("2025-01-05"),
    date_saisie_fin = D("2025-01-05")))
})
verifier_egal("D11, C11-5 : AF1 finie le 2024-12-31, affiliation de portabilité AF2 du 2025-01-01 au 2025-12-31 : SI1 couvert ; sans AF2 : détecté",
              list(co34(controler_base(porta34, A, s34(1000), cv34), "D11a"),
                   co34(controler_base(within(porta34, affiliations <- affiliations[1L, ]), A, s34(1000), cv34), "D11a")),
              list(character(0), rep("sinistres exacte SI1", 2L)))
# C81-1 (spécification `donnees` v1.9, § 9.5 ; M657 ; remplace C11-6, sous-cas non_lisible de la
# v1.6.3) : sous-cas du maintien lu avec maintien_deces. TRUE, SI2 en cours à la fin de AF1 et au
# décès : SI1 non détecté, aucune ligne (T10 levé, C81-6 ; avant #81 : non détecté, ligne
# non_lisible) ; FALSE : hors sous-cas, détecté (avant #81 : non détecté, non_lisible) ;
# maintien_deces manquant (refusé manquant_obligatoire, colonne lue par le sous-cas) : SI1 écarté,
# (D11a, sinistres, NA) de cause directe (depuis la conversion G2c, #105, M811, E-13 (a) : refus
# de valeur lu ligne par ligne, SI1 écarté par le mécanisme commun, (D11a, sinistres,
# date_survenance) de cause le motif du refus) ; contrat individuel CT2 (décès SI3 de AS2 après le terme,
# arrêt de travail SI4 de AS2 survenu pendant le contrat, en cours) : hors sous-cas, détecté
# (avant #81 : non détecté, non_lisible)
r_c81 <- lapply(list(vrai = maint34(maintien = TRUE), faux = maint34(), refuse = maint34(maintien = NA)),
                function(b) controler_base(b, A, s34(1000), cv34))
ind_m34 <- within(ind34, sinistres <- rbind(sinistres, tab("sinistres", id_sinistre = "SI4", id_assure = "AS2",
  nature_sinistre = "arret_travail", date_survenance = D("2025-06-01"), date_declaration = D("2025-06-02"), canal_declaration = "assure",
  gestionnaire = "interne", date_saisie = D("2025-06-03"))))
r_ind_m <- controler_base(ind_m34, A, s34(1000), cv34)
verifier_egal("D11a, C81-1 : maintien_deces TRUE (GS1), SI2 en cours à la fin de AF1 et au décès : SI1 non détecté, aucune ligne ; FALSE : détecté ; manquant (refusé) : écarté, (D11a, sinistres, date_survenance) manquant_obligatoire (G2c, E-13) ; contrat individuel CT2, arrêt SI4 en cours : SI3 détecté, aucune ligne",
              list(co34(r_c81$vrai, "D11a"), ne34(r_c81$vrai, "D11a"), co34(r_c81$faux, "D11a"), ne34(r_c81$faux, "D11a"),
                   co34(r_c81$refuse, "D11a"), ne34(r_c81$refuse, "D11a"), co34(r_ind_m, "D11a"), ne34(r_ind_m, "D11a")),
              list(character(0), character(0), rep("sinistres exacte SI1", 2L), character(0),
                   character(0), "sinistres date_survenance manquant_obligatoire", rep("sinistres exacte SI3", 2L), character(0)))
verifier("D11a, C81-1 : aucune ligne non_lisible dans les quatre bilans (la cause n'a plus de producteur, § 9.5)",
         !any(vapply(c(r_c81, list(r_ind_m)), function(r) "non_lisible" %in% r$controles_non_executes$cause, NA)))
# C81-2 (M658, #128, point 1) : arrêt en cours à la fin de la couverture et au décès ; maintien_deces
# TRUE. Sortie EV3 (2024-09-01) puis rechute EV7 (2024-10-01), avant la fin de AF1 : sous-cas vrai,
# SI1 non détecté (avant #81 : détecté, la sortie close l'arrêt) ; témoin sans rechute : détecté ;
# sortie EV3 du 2025-01-05, entre la fin de AF1 et le décès : hors sous-cas, détecté (avant #81 :
# non détecté, non_lisible) ; passage_invalidite EV7 (2024-10-01) sans sortie : la période n'est
# pas rompue (M669), non détecté
rechute34 <- ev34(maint34("2024-09-01", maintien = TRUE), id_evenement = "EV7", id_sinistre = "SI2", type_evenement = "rechute",
                  date_effet = D("2024-10-01"), date_saisie = D("2024-10-02"))
passage34 <- ev34(maint34(maintien = TRUE), id_evenement = "EV7", id_sinistre = "SI2", type_evenement = "passage_invalidite",
                  date_effet = D("2024-10-01"), date_saisie = D("2024-10-02"), categorie_invalidite = "cat2")
verifier_egal("D11a, C81-2 : sortie puis rechute avant la fin de AF1 : SI1 non détecté ; sortie seule avant la fin : détecté ; sortie entre la fin de AF1 et le décès : détecté ; passage_invalidite seul : non détecté",
              lapply(list(rechute34, maint34("2024-09-01", maintien = TRUE), maint34("2025-01-05", maintien = TRUE), passage34),
                     function(b) { r <- controler_base(b, A, s34(1000), cv34); c(co34(r, "D11a"), ne34(r, "D11a")) }),
              list(character(0), rep("sinistres exacte SI1", 2L), rep("sinistres exacte SI1", 2L), character(0)))
# C81-2, arrêt en cours au décès (décision du mainteneur du 19/11/2026, R1, option (a)) : seuls
# les événements d'effet strictement antérieur au décès sont lus ; sortie EV3 de SI2, motif deces,
# datée du décès SI1 (2025-01-10) : l'arrêt est en cours au décès, SI1 non détecté (avant R1 :
# détecté) ; témoin, sortie la veille du décès (2025-01-09) : détecté
sortie_dc34 <- function(effet) within(maint34(effet, maintien = TRUE), {
  evenements$motif[3L] <- "deces"; evenements$date_saisie[3L] <- D("2025-01-13")
})
verifier_egal("D11a, C81-2 (R1) : sortie motif deces de SI2 datée du décès SI1 : SI1 non détecté ; sortie la veille du décès : détecté",
              lapply(c("2025-01-10", "2025-01-09"), function(x) co34(controler_base(sortie_dc34(x), A, s34(1000), cv34), "D11a")),
              list(character(0), rep("sinistres exacte SI1", 2L)))
# C81-2, borne « au plus t » à la fin de la couverture (M658 ; audit de la reprise de #81) : sortie
# EV3 de SI2 (2024-09-01) avant la fin de AF1 (2024-12-31), puis rechute EV7 datée du jour de la
# fin : l'événement de la fin est lu, l'arrêt est en cours à la fin et au décès, SI1 non détecté
# (une borne stricte à la fin le rendrait détecté) ; témoin, rechute le lendemain de la fin
# (2025-01-01) : l'arrêt est fini à la fin, détecté
rech_fin34 <- function(effet) ev34(maint34("2024-09-01", maintien = TRUE), id_evenement = "EV7", id_sinistre = "SI2",
                                   type_evenement = "rechute", date_effet = D(effet), date_saisie = D("2025-01-02"))
verifier_egal("D11a, C81-2 : sortie avant la fin de AF1, rechute datée du jour de la fin : SI1 non détecté ; rechute le lendemain de la fin : détecté",
              lapply(c("2024-12-31", "2025-01-01"), function(x) {
                r <- controler_base(rech_fin34(x), A, s34(1000), cv34); c(co34(r, "D11a"), ne34(r, "D11a"))
              }),
              list(character(0), rep("sinistres exacte SI1", 2L)))
# T10 (spécification `donnees` v1.9, § 9.8) levé au commit de #81 (C81-6) : l'échec attendu est
# devenu le premier cas de C81-1 ci-dessus
maint_nd34 <- within(maint34("2024-11-01", maintien = TRUE), evenements$date_saisie[3L] <- D(NA))
verifier_egal("D11, sous-cas du maintien à trois valeurs (maintien_deces TRUE) : sortie EV3 de SI2 (2024-11-01) sans date de saisie (A0), qui peut finir SI2 avant la fin de AF1 : SI1 écarté, cause (γ) declaration_absente (D03g), aucune ligne non_lisible ; témoin EV3 saisi : SI1 détecté",
              list(co34(controler_base(maint_nd34, A0, s34(1000), cv34), "D11a"), ne34(controler_base(maint_nd34, A0, s34(1000), cv34), "D11a"),
                   co34(controler_base(within(maint_nd34, evenements$date_saisie[3L] <- D("2024-11-02")), A0, s34(1000), cv34), "D11a")),
              list(character(0), "sinistres date_survenance declaration_absente", rep("sinistres exacte SI1", 2L)))
maint_gnd34 <- within(maint34(maintien = TRUE), {
  garanties_souscrites <- rbind(garanties_souscrites, transform(garanties_souscrites[1L, ], id_garantie_souscrite = "GS5",
                                                                 date_effet = D("2024-01-01"), maintien_deces = TRUE))
  garanties_souscrites$date_fin[1L] <- D("2023-12-31")
  parametres <- rbind(parametres, transform(parametres[parametres$id_garantie_souscrite == "GS1", ], id_garantie_souscrite = "GS5"))
  garanties_souscrites$maintien_deces[1L] <- FALSE
  garanties_souscrites$taux_technique_tarif[1L] <- NA
})
verifier_egal("D11, version de garantie en vigueur à la survenance de l'arrêt (§ 8.0 bis, point 4) : GS1 (maintien FALSE) finie le 2023-12-31, GS5 (maintien TRUE) en vigueur à la survenance de SI2 (2024-03-01) : SI1 non détecté ; GS5 à maintien FALSE : détecté",
              list(co34(controler_base(maint_gnd34, A, s34(1000), cv34), "D11a"),
                   co34(controler_base(within(maint_gnd34, garanties_souscrites$maintien_deces[5L] <- FALSE), A, s34(1000), cv34), "D11a")),
              list(character(0), rep("sinistres exacte SI1", 2L)))
# #152, clés du sous-cas du maintien (.maintien_d11()) : une clé manquante ou vide ne s'apparie à
# rien (spécification `donnees` v1.7, § 2.2, B.4 ; M396). Cas latent : une clé appariée manquante
# ou vide est refusée en portée table (l'appariement ne la voit pas), aucune base ne l'amène
# au sous-cas ; appel interne de .verdict_d11() sur un contexte dont les clés sont altérées après
# la construction de la vue. Verdict rendu sur SI1, sur maint34(maintien = TRUE) (SI1 décès non
# couvert, SI2 arrêt de travail survenu pendant AF1 finie avant le décès, en cours, garantie deces
# à maintien_deces TRUE : sous-cas vrai, SI1 non détecté). Depuis #81, plus d'attribut non_lisible.
d11_ctx34 <- function(b, alterer = function(ctx) NULL, verdict = ns$.verdict_d11, tout = FALSE) {
  ctx <- ns$.contexte(b, d, list(date_extraction = A), A)
  ns$.refus_regle_b(ctx); ns$.initialiser_visibilite(ctx); ns$.regle_prealable(ctx); ns$.construire_vue(ctx)
  alterer(ctx)
  r <- verdict(ctx)
  if (tout) r else c(detecte = r[1L])
}
verifier_egal("#152, témoins : clés renseignées, SI2 en cours : SI1 non détecté (sous-cas vrai) ; SI2 fini le 2024-09-01 : SI1 détecté",
              list(d11_ctx34(mm34()), d11_ctx34(mm34("2024-09-01"))),
              list(c(detecte = FALSE), c(detecte = TRUE)))
for (vide in list(NA_character_, "")) {
  etiq <- if (is.na(vide)) "manquante" else "vide"
  verifier_egal(paste0("#152, id_assure ", etiq, " à SI1, SI2 et AF1 : la clé ne s'apparie à rien, la couverture de AF1 n'est pas celle de l'assuré de SI1, SI2 n'est pas son arrêt de travail : SI1 détecté"),
                d11_ctx34(mm34(), function(ctx) { ctx$base$sinistres$id_assure <- vide; ctx$base$affiliations$id_assure <- vide }),
                c(detecte = TRUE))
}
# id_contrat vide ou manquant (M396, « Clé vide » : "" se lit comme NA) : même verdict, par
# l'identité des deux sorties ; valeur commune (SI1 détecté) : le contrat manquant ne s'apparie à
# aucune couverture, l'atome « le contrat ne couvre pas la survenance » vaut vrai (#157, M628), et
# il n'ouvre pas le sous-cas
cle_d11_vide <- d11_ctx34(mm34(), function(ctx) { ctx$base$affiliations$id_contrat <- ""; ctx$base$garanties_souscrites$id_contrat <- "" })
cle_d11_na <- d11_ctx34(mm34(), function(ctx) { ctx$base$affiliations$id_contrat <- NA_character_; ctx$base$garanties_souscrites$id_contrat <- NA_character_ })
verifier("#152, id_contrat \"\" à AF1 et aux garanties GS1 et GS3 (contrat des dossiers de SI1) : même sortie que id_contrat manquant, identical()",
         identical(cle_d11_vide, cle_d11_na))
verifier_egal("#157, id_contrat vide ou manquant : valeur commune, SI1 détecté (aucun appariement)",
              list(cle_d11_vide, cle_d11_na), rep(list(c(detecte = TRUE)), 2L))
# Clé « NA » littéral et clé manquante (revue finale de #149) : l'appariement (sinistre, contrat) de
# .verdict_d11() ne passe pas par paste() ; sur base_ref (SI1 décès couvert par AF1, contrat des
# dossiers de SI1 à GS1 et GS3), un contrat « NA » littéral aux garanties ne s'apparie pas à la
# couverture de contrat manquant ; témoins : « NA » littéral des deux côtés (couvert), manquant des
# deux côtés (atome nc vrai, SI1 détecté : #157), contrat CT1 des deux côtés (couvert).
cas_d11_na <- function(aff, gs) d11_ctx34(base_ref, function(ctx) {
  ctx$base$affiliations$id_contrat <- aff; ctx$base$garanties_souscrites$id_contrat <- gs
})
verifier_egal("#152, id_contrat \"NA\" littéral aux garanties, manquant à AF1 : SI1 détecté (aucun appariement) ; \"NA\" des deux côtés, CT1 des deux côtés : SI1 non détecté ; manquant des deux côtés : SI1 détecté",
              list(cas_d11_na(NA_character_, "NA"), cas_d11_na("NA", "NA"), cas_d11_na(NA_character_, NA_character_),
                   cas_d11_na("CT1", "CT1")),
              list(c(detecte = TRUE), c(detecte = FALSE), c(detecte = TRUE), c(detecte = FALSE)))
# #157, contrat du dossier manquant ou vide à une seule garantie (GS3, garantie du dossier de SI1) :
# aucun appariement, SI1 détecté, NA et "" au même verdict (identical()) ; sur mm34(), la
# couverture AF1 est celle de CT1 et le sous-cas du maintien reste lu par les contrats renseignés
# (non détecté : un contrat manquant n'ouvre pas le sous-cas, CT1 de GS1 l'ouvre).
gs3_d11 <- function(b, val) d11_ctx34(b, function(ctx) {
  ctx$base$garanties_souscrites$id_contrat[ctx$base$garanties_souscrites$id_garantie_souscrite %in% "GS3"] <- val
})
gs3_na <- gs3_d11(base_ref, NA_character_)
gs3_vide <- gs3_d11(base_ref, "")
verifier_egal("#157, base_ref, id_contrat de GS3 seule manquante ou vide : SI1 détecté",
              list(gs3_na, gs3_vide), rep(list(c(detecte = TRUE)), 2L))
verifier("#157, base_ref, id_contrat de GS3 seule : manquant et \"\" donnent la même sortie, identical()",
         identical(gs3_na, gs3_vide))
verifier_egal("#157, mm34(), id_contrat de GS3 seule manquante (AF1 à CT1) : SI1 non détecté (le sous-cas est lu par le contrat CT1 de GS1)",
              list(gs3_d11(mm34(), NA_character_)), list(c(detecte = FALSE)))
for (vide in list(NA_character_, "")) {
  etiq <- if (is.na(vide)) "manquant" else "vide"
  verifier_egal(paste0("#152, id_sinistre ", etiq, " à SI2 et à la sortie EV3 (effet 2024-09-01, avant la fin de AF1) : la sortie ne finit pas SI2, SI1 non détecté"),
                d11_ctx34(mm34("2024-09-01"), function(ctx) { ctx$base$sinistres$id_sinistre[2L] <- vide; ctx$base$evenements$id_sinistre[3L] <- vide }),
                c(detecte = FALSE))
}
# C81-3 (C-5 de #164 ; M650, M663) : contrat de la garantie du dossier lu sur toutes les occurrences
# de sa clé (.jointe3(), .cle3()). Cas latent (une clé de garanties_souscrites en double est un refus
# D01a de portée table, qui bloque D11a) : appel interne, GS2 renommée GS1 après la vue (DO1, dossier
# de SI1, a deux occurrences ; SI1 couvert par AF1 à CT1). (NA, CT1) : contrat inconnu, de domaine
# {NA, CT1}, verdicts différents (vrai, faux) : SI1 inconnu, index sur les deux occurrences de
# garanties_souscrites (cause candidate D01a ; cause de la ligne écartée dans le chemin V : #169) ;
# (CT1, CT1) : connu, couvert ; (NA, NA) : concordant, manquant, vrai (#157).
c5_34 <- function(contrats) d11_ctx34(base_ref, function(ctx) {
  ctx$base$garanties_souscrites$id_garantie_souscrite[2L] <- "GS1"
  ctx$base$garanties_souscrites$id_contrat[1:2] <- contrats
}, tout = TRUE)
c5 <- lapply(list(c(NA, "CT1"), c("CT1", "CT1"), c(NA, NA)), c5_34)
verifier_egal("D11a, C81-3 : GS1 en double (NA, CT1) : SI1 inconnu, index garanties_souscrites 1 et 2 ; (CT1, CT1) : SI1 non détecté ; (NA, NA) : SI1 détecté",
              list(c5[[1L]][1L], attr(c5[[1L]], "index")$garanties_souscrites[[1L]], c5[[2L]][1L], c5[[3L]][1L]),
              list(NA, 1:2, FALSE, TRUE))
# C81-4 : D11b (constat sur dossiers, colonne id_garantie_souscrite) et D11c (constat sur
# affiliations, colonne college). GS5 : garantie deces de CT1 au collège cadres (copie de GS1, ses
# paramètres compris) ; DO1 (dossier deces de SI1) posé sur GS5 ; AF1 (collège ensemble) couvre
# SI1 : D11b sur DO1, pas de D11a (CT1 couvre) ; affiliation AF2 de AS1 à CT1 au collège cadres qui
# couvre SI1 : D11b non détecté (et D11c, AF1 et AF2 se chevauchent) ; AF1 débutant après SI1 : ni
# couverture dans cadres ni dans un autre collège, D11a sur SI1, pas de D11b (disjoints) ; AF2
# saisie après A0 (non déterminée) : D11b écarté, cause (γ) declaration_absente (D03g).
d11b <- list(positif = cadres34(base_ref), negatif = af2_34(cadres34(base_ref)),
             disjoint = aff34(cadres34(base_ref), date_debut = D("2025-02-01")))
r11b <- lapply(d11b, function(b) controler_base(b, A, s34(1000), cv34))
r11b_nd <- controler_base(af2_34(cadres34(base_ref), saisie = NA), A0, s34(1000), cv34)
verifier_egal("D11b, C81-4 : DO1 sur GS5 (CT1, cadres), AF1 (ensemble) couvre : D11b sur DO1 (S + X, colonne id_garantie_souscrite), pas de D11a ; AF2 (cadres) couvre : non ; AF1 débutant après SI1 : D11a sur SI1, pas de D11b ; AF2 non déterminée à A0 : écarté, cause (γ)",
              list(co34(r11b$positif, "D11b"), unique(ligne(r11b$positif$controles, "D11b")$colonne), co34(r11b$positif, "D11a"),
                   rq34(r11b$positif, "D11b"), co34(r11b$negatif, "D11b"), co34(r11b$disjoint, "D11b"), co34(r11b$disjoint, "D11a"),
                   co34(r11b_nd, "D11b"), ne34(r11b_nd, "D11b")),
              list(rep("dossiers exacte DO1", 2L), "id_garantie_souscrite", character(0),
                   paste("exclusions", ns$FAMILLES_CALCUL, "X 1"), character(0), character(0), rep("sinistres exacte SI1;SI2", 2L),
                   character(0), "dossiers id_garantie_souscrite declaration_absente"))
# D11b et sous-cas du maintien restreint au collège du dossier : DO1 sur GS5 (cadres, maintien TRUE),
# AF2 (cadres) finie le 2024-12-31, AF1 (ensemble) du 2025-01-01 couvre SI1, SI2 (arrêt survenu
# pendant AF2) en cours : sous-cas vrai, D11b non détecté sur DO1 ; maintien FALSE à GS5 : détecté ;
# DO3 (incapacite, collège ensemble, SI2 survenu pendant AF2 seule) : D11b dans les deux cas
verifier_egal("D11b, sous-cas du maintien restreint au collège cadres de DO1 : maintien TRUE à GS5, SI2 en cours : DO1 non détecté ; FALSE : détecté ; DO3 détecté dans les deux cas",
              lapply(list(TRUE, FALSE), function(m) co34(controler_base(cadres_m34(m), A, s34(1000), cv34), "D11b")),
              list(rep("dossiers exacte DO3", 2L), rep("dossiers exacte DO1;DO3", 2L)))
# restriction au collège du dossier : DO1 sur GS5 (cadres) ; AF1 (ensemble) finie le 2024-12-31,
# pendant laquelle SI2 est survenu, en cours, GS1 (ensemble) à maintien_deces TRUE ; AF3 (ensemble)
# du 2025-01-01 couvre SI1 : le sous-cas du maintien vrai par AF1 est hors du collège cadres, D11b
# détecté sur DO1 (sans la restriction : non détecté)
cadres_r34 <- within(cadres34(maint34(maintien = TRUE)), {
  affiliations <- rbind(affiliations, transform(affiliations, id_affiliation = "AF3", date_debut = D("2025-01-01"),
    date_saisie = D("2025-01-05"), date_fin = D(NA), motif_fin = NA_character_, date_saisie_fin = D(NA)))
})
verifier_egal("D11b, sous-cas restreint au collège du dossier : sous-cas vrai par AF1 (ensemble, GS1 à maintien TRUE), DO1 sur GS5 (cadres), AF3 (ensemble) couvre SI1 : D11b détecté sur DO1",
              co34(controler_base(cadres_r34, A, s34(1000), cv34), "D11b"), rep("dossiers exacte DO1", 2L))
# D11b, lecture grossière du sous-cas du maintien (décision du mainteneur du 19/11/2026, R2, comme
# D11a) : evenements.date_effet illisible (type_incompatible) ; GS5 à maintien_deces FALSE :
# evenements n'est pas lu, D11b exécuté, DO1 détecté, aucune ligne D11b (avant R2 : D11b non
# exécuté, type_incompatible) ; cadres_m34(TRUE) (sous-cas vrai si evenements se lisait) : DO1
# écarté, (D11b, dossiers, NA) type_incompatible ; DO3 (sinistre arret_travail) reste détecté ;
# cadres_m34(FALSE) (AF2 cadres finie avant le décès, GS5 à FALSE) : portée réduite, DO1 et DO3
# détectés, aucune ligne
illis_b34 <- function(b) within(b, evenements$date_effet <- as.character(evenements$date_effet))
r_g11b <- controler_base(illis_b34(cadres34(base_ref)), A, s34(1000), cv34)
r_g11b_m <- controler_base(illis_b34(cadres_m34(TRUE)), A, s34(1000), cv34)
r_g11b_f <- controler_base(illis_b34(cadres_m34(FALSE)), A, s34(1000), cv34)
verifier_egal("D11b, lecture grossière : evenements.date_effet illisible, GS5 à maintien FALSE : DO1 détecté, aucune ligne ; maintien TRUE : DO1 écarté, (D11b, dossiers, NA) type_incompatible, DO3 détecté ; AF2 finie avant le décès, GS5 à FALSE : DO1 et DO3 détectés, aucune ligne",
              list(co34(r_g11b, "D11b"), ne34(r_g11b, "D11b"), co34(r_g11b_m, "D11b"), ne34(r_g11b_m, "D11b"),
                   co34(r_g11b_f, "D11b"), ne34(r_g11b_f, "D11b")),
              list(rep("dossiers exacte DO1", 2L), character(0), rep("dossiers exacte DO3", 2L), "dossiers NA type_incompatible",
                   rep("dossiers exacte DO1;DO3", 2L), character(0)))
# .arret_en_cours3(), événement retenu de date d'effet inconnue (R4 ; refus de valeur de portée
# ligne) : appel interne, refus de valeur posé sur EV3 (sortie de SI2, 2024-09-01) après la vue ;
# à la fin de AF1 (2024-12-31), l'arrêt de SI2 est inconnu, index EV3 sous
# « evenements.date_effet » (audit de la reprise de #81 : avant, sous « evenements », sans
# inscription de vue$visibilite_non_determinee, .cause_nd() s'arrêtait en erreur interne) ;
# .cause_nd() rend le motif du refus (hors_domaine) ; témoin sans refus : fini (faux)
aec34 <- function(alterer) {
  ctx <- ns$.contexte(mm34("2024-09-01"), d, list(date_extraction = A), A)
  ns$.refus_regle_b(ctx); ns$.initialiser_visibilite(ctx); ns$.regle_prealable(ctx); ns$.construire_vue(ctx)
  alterer(ctx)
  r <- ns$.arret_en_cours3(ctx, 2L, as.numeric(D("2024-12-31")))
  list(r$v, r$index[["evenements.date_effet"]][[1L]], r$index[["evenements"]][[1L]],
       if (is.na(r$v)) tryCatch(ns$.cause_nd(ctx, r$index, 1L, "D11a", "sinistres"), error = conditionMessage))
}
verifier_egal(".arret_en_cours3() (R4) : sortie EV3 retenue de date d'effet refusée (portée ligne) : inconnu, index EV3 sous evenements.date_effet, rien sous evenements ; .cause_nd() : hors_domaine ; sans refus : faux",
              list(aec34(function(ctx) ctx$refus_valeur$evenements$date_effet <- list(list(code = "hors_domaine", lignes = 3L))),
                   aec34(function(ctx) NULL)),
              list(list(NA, 3L, NULL, "hors_domaine"), list(FALSE, NULL, NULL, NULL)))
# R4 de bout en bout (controler_base()) : date d'effet de la sortie EV3 de SI2 hors bornes (D02c,
# refus de portée ligne, #72), maintien_deces TRUE : la colonne evenements.date_effet, lue par le
# sous-cas du maintien, est refusée : lecture grossière (Q-22, M659), le sous-cas n'est pas lu,
# SI1 écarté, (D11a, sinistres, NA) de cause directe D02c ; .arret_en_cours3() n'est pas
# atteint par controler_base() (le chemin de .cause_nd() reste celui de l'appel interne
# ci-dessus) ; aucune erreur interne. Depuis la conversion G2c (#105, M811, E-13 (a) et (c)) : le
# refus de valeur ne déclenche plus la lecture grossière, la sortie EV3 de date inconnue est
# facultative (.arret_feuille3()), SI1 écarté par le mécanisme commun, (D11a, sinistres,
# date_survenance) de cause le motif D02c
r_r4 <- controler_base(within(mm34("2024-09-01"), evenements$date_effet[3L] <- D("2027-06-01")), A, s34(1000), cv34)
verifier_egal("R4 de bout en bout : date d'effet de EV3 hors bornes (D02c, portée ligne) : SI1 écarté, (D11a, sinistres, date_survenance) D02c (G2c, E-13), aucune détection ; refus de portée ligne dans refus_tables",
              list(co34(r_r4, "D11a"), ne34(r_r4, "D11a"), refus(r_r4, "D02c", "evenements", "date_effet")$portee),
              list(character(0), "sinistres date_survenance D02c", "ligne"))
# D11b, contrat individuel lu sur la vue (R5, § 8.0 bis, point 1) : appel interne à A0 sur
# cadres34(base_ref) (DO1 sur GS5, CT1 au collège cadres, AF1 ensemble : DO1 détecté) ; CT1 rendu
# de nature individuel après la vue : retenu, hors champ (faux) ; non déterminé : inconnu, index
# contrats (CT1) ; non retenu de façon déterminée : la vue ne le voit pas, détecté
d11b_ctx34 <- function(nature, statut) {
  ctx <- ns$.contexte(cadres34(base_ref), d, list(date_extraction = A), A0)
  ns$.refus_regle_b(ctx); ns$.initialiser_visibilite(ctx); ns$.regle_prealable(ctx); ns$.construire_vue(ctx)
  ctx$base$contrats$nature_contrat[1L] <- nature
  if (!is.null(statut)) {
    ctx$visibilite_vue$statut$contrats[1L] <- statut
    ctx$retenu$contrats[1L] <- statut %in% TRUE
  }
  r <- ns$.verdict_d11b(ctx)
  list(r[1L], attr(r, "index")$contrats[[1L]])
}
verifier_egal("D11b (R5) : CT1 collectif : DO1 détecté ; individuel retenu : faux ; individuel non déterminé : inconnu, index contrats 1 ; individuel non retenu : détecté",
              list(d11b_ctx34("collectif_obligatoire", NULL), d11b_ctx34("individuel", NULL), d11b_ctx34("individuel", NA),
                   d11b_ctx34("individuel", FALSE)),
              list(list(TRUE, NULL), list(FALSE, NULL), list(NA, 1L), list(TRUE, NULL)))
# D11c : AF2 de AS1 à CT1 au collège cadres ; AF1 finie le 2024-12-31 ; AF2 débutant le 2024-12-31 :
# chevauchement (borne incluse), AF1 et AF2 détectées ; débutant le 2025-01-01 : non ; même collège
# (ensemble) : non (forme de chevauchement de versions, hors D11c) ; AF2 non déterminée à A0 : AF1
# écartée, cause (γ)
c11 <- function(debut, college = "cadres", saisie = debut, a = A, saisie_fin = "2025-01-05") {
  b <- af2_34(cadres34(fin_aff34(base_ref, "2024-12-31", saisie_fin)), debut, saisie)
  b$affiliations$college[2L] <- college
  b$affiliations$date_fin[2L] <- D(NA); b$affiliations$motif_fin[2L] <- NA; b$affiliations$date_saisie_fin[2L] <- D(NA)
  controler_base(b, a, s34(1000), cv34)
}
r11c <- c11("2024-12-31")
r11c_nd <- c11("2024-12-31", saisie = NA, a = A0)
verifier_egal("D11c, C81-4 : AF2 (cadres) débutant le jour de la fin de AF1 (ensemble) : AF1 et AF2 détectées (S + X, colonne college), exclusion attendue par famille ; le lendemain : non ; même collège : non ; AF2 non déterminée à A0 : écarté, cause (γ)",
              list(co34(r11c, "D11c"), unique(ligne(r11c$controles, "D11c")$colonne), rq34(r11c, "D11c"),
                   co34(c11("2025-01-01"), "D11c"), co34(c11("2024-12-31", "ensemble"), "D11c"),
                   co34(r11c_nd, "D11c"), ne34(r11c_nd, "D11c")),
              list(rep("affiliations exacte AF1;AF2", 2L), "college", paste("exclusions", ns$FAMILLES_CALCUL, "X 2"),
                   character(0), character(0), character(0), "affiliations college declaration_absente"))
# fin connue à l'arrêté : AF1 finie le 2024-12-31, fin saisie le 2025-09-01 ; AF2 (cadres) du
# 2025-01-01 : à A0, la fin de AF1 n'est pas connue (couverture ouverte), AF1 et AF2 détectées ; à
# A, fin connue, aucune
verifier_egal("D11c : fin de AF1 saisie après A0 : à A0 (fin inconnue à l'arrêté, ouverte), AF1 et AF2 détectées ; à A, aucune",
              list(co34(c11("2025-01-01", a = A0, saisie_fin = "2025-09-01"), "D11c"),
                   co34(c11("2025-01-01", saisie_fin = "2025-09-01"), "D11c")),
              list(rep("affiliations exacte AF1;AF2", 2L), character(0)))
# D11c, composante de clé manquante ou vide (#121, M396) : cas latent (assuré, contrat et collège
# manquants ou vides sont refusés en portée table) ; appel interne de .verdict_d11c() sur le
# contexte altéré après la vue : collège "" ou NA à AF2, id_assure "" à AF2 : aucune ligne
# détectée ; témoin : AF1 et AF2 détectées
c11_ctx <- function(alterer) {
  b <- af2_34(cadres34(fin_aff34(base_ref, "2024-12-31", "2025-01-05")), "2024-12-31")
  as.vector(d11_ctx34(b, alterer, verdict = ns$.verdict_d11c, tout = TRUE))
}
verifier_egal("D11c, composante de clé manquante ou vide : collège \"\", collège NA, id_assure \"\" à AF2 : aucune ligne ; témoin : AF1 et AF2",
              list(c11_ctx(function(ctx) ctx$base$affiliations$college[2L] <- ""),
                   c11_ctx(function(ctx) ctx$base$affiliations$college[2L] <- NA_character_),
                   c11_ctx(function(ctx) ctx$base$affiliations$id_assure[2L] <- ""), c11_ctx(function(ctx) NULL)),
              list(c(FALSE, FALSE), c(FALSE, FALSE), c(FALSE, FALSE), c(TRUE, TRUE)))
nd11_34 <- aff34(sd11_34(base_ref), date_saisie = D(NA))
verifier_egal("D11, C11-7 : AF1 sans date de saisie (A0), seule couverture possible de SI1, SI2, SI3 : écartés, cause (γ) declaration_absente (D03g)",
              list(co34(controler_base(nd11_34, A0, s34(1000), cv34), "D11a"), ne34(controler_base(nd11_34, A0, s34(1000), cv34), "D11a")),
              list(character(0), "sinistres date_survenance declaration_absente"))
retro34 <- aff34(base_ref, date_saisie = D("2025-09-01"))
verifier_egal("D11, C11-8 : affiliation rétroactive AF1 saisie le 2025-09-01 : à A0, SI1 et SI2 détectés ; à A (extraction), couverts",
              list(co34(controler_base(retro34, A0, s34(1000), cv34), "D11a"), co34(controler_base(retro34, A, s34(1000), cv34), "D11a")),
              list(rep("sinistres exacte SI1;SI2", 2L), character(0)))
# le cœur de D11 ne lit pas evenements (constat m2 de l'audit léger) : evenements.date_effet en
# texte (type_incompatible) ne bloque que la partie « arrêt en cours » du sous-cas du maintien ; le
# reste du sous-cas se lit (décision du mainteneur du 13/11/2026 ; lecture grossière gardée, Q-22,
# M659). C81-5 (spécification `donnees` v1.9, § 9.5), C11-9 rejoué : maint34(maintien = TRUE) : SI1
# (décès non couvert, SI2 arrêt de travail survenu pendant AF1 finie avant le décès, GS1 à
# maintien_deces TRUE) a un sous-cas inconnu : écarté, (D11a, sinistres, NA) de cause directe
# type_incompatible (evenements.date_effet), aucune non_lisible (inchangé) ; maint34() (maintien_deces
# FALSE) : evenements n'est pas lu, SI1 détecté, aucune ligne (portée réduite ; avant #81 : écarté,
# type_incompatible) ; témoin, AF1 débutant le 2025-02-01 (aucune couverture de fin connue avant le
# décès) : SI1 et SI2 détectés, exclusion attendue par famille, aucune ligne ;
# sinistres.nature_sinistre illisible : tout sinistre non couvert écarté (SI1 et SI2), cause
# type_incompatible (nature_sinistre)
illis11_34 <- function(b) within(b, evenements$date_effet <- as.character(evenements$date_effet))
r <- controler_base(illis11_34(aff34(base_ref, date_debut = D("2025-02-01"))), A, s34(1000), cv34)
r_m <- controler_base(illis11_34(maint34(maintien = TRUE)), A, s34(1000), cv34)
r_f <- controler_base(illis11_34(maint34()), A, s34(1000), cv34)
r_n <- controler_base(within(aff34(base_ref, date_debut = D("2025-02-01")), sinistres$nature_sinistre <- 1L), A, s34(1000), cv34)
verifier_egal("D11a, C81-5 : evenements.date_effet illisible (type_incompatible) : maintien_deces TRUE : SI1 (sous-cas inconnu) écarté, (D11a, sinistres, NA) type_incompatible ; FALSE : SI1 détecté, aucune ligne ; témoin AF1 débutant le 2025-02-01 : SI1, SI2 détectés, exclusion attendue par famille, aucune ligne ; nature_sinistre illisible : SI1, SI2 écartés, type_incompatible",
              list(co34(r_m, "D11a"), ne34(r_m, "D11a"), co34(r_f, "D11a"), ne34(r_f, "D11a"), co34(r, "D11a"), rq34(r, "D11a"),
                   ne34(r, "D11a"), co34(r_n, "D11a"), ne34(r_n, "D11a")),
              list(character(0), "sinistres NA type_incompatible", rep("sinistres exacte SI1", 2L), character(0),
                   rep("sinistres exacte SI1;SI2", 2L), paste("exclusions", ns$FAMILLES_CALCUL, "X 2"), character(0), character(0),
                   "sinistres NA type_incompatible"))
# question Q2 d'`actuary` : maint34() et AF1 sans date de saisie (A0) : la seule couverture
# possible de SI1 et de SI2 est non déterminée, SI1 écarté, cause (γ) ; aucune détection
af_nd11_34 <- aff34(maint34(), date_saisie = D(NA))
verifier_egal("D11 (Q2 d'`actuary`) : maint34(), AF1 sans date de saisie à A0 : aucune détection, (D11a, sinistres, date_survenance) declaration_absente (D03g)",
              list(co34(controler_base(af_nd11_34, A0, s34(1000), cv34), "D11a"), ne34(controler_base(af_nd11_34, A0, s34(1000), cv34), "D11a")),
              list(character(0), "sinistres date_survenance declaration_absente"))

# --- D12 : suite d'états impossible (§ 8.8 ; C12-1 à C12-7) ; SI2 : entree_incapacite EV1
# (2024-03-01), sortie EV3 reprise_travail (2024-09-01)
etat34 <- function(b, ...) ev34(b, id_sinistre = "SI2", ...)
un34 <- function(b, type, effet, ...) etat34(b, id_evenement = "EV7", type_evenement = type, date_effet = D(effet), date_saisie = D(effet) + 1, ...)
cas12_34 <- list(
  depart_passage = within(un34(base_ref, "passage_invalidite", "2024-03-01", categorie_invalidite = "cat2"), evenements <- evenements[-1L, ]),
  depart_sortie = within(base_ref, evenements <- evenements[-1L, ]),
  incapacite_changement = un34(base_ref, "changement_categorie", "2024-05-01", categorie_invalidite = "cat2"),
  incapacite_rechute = un34(base_ref, "rechute", "2024-05-01"),
  invalidite_passage = etat34(base_ref, id_evenement = c("EV7", "EV8"), type_evenement = "passage_invalidite",
                              date_effet = D(c("2024-04-01", "2024-05-01")), date_saisie = D(c("2024-04-02", "2024-05-02")),
                              categorie_invalidite = "cat2"),
  invalidite_rechute = etat34(base_ref, id_evenement = c("EV7", "EV8"), type_evenement = c("passage_invalidite", "rechute"),
                              date_effet = D(c("2024-04-01", "2024-05-01")), date_saisie = D(c("2024-04-02", "2024-05-02")),
                              categorie_invalidite = c("cat2", NA)),
  clos_passage = un34(base_ref, "passage_invalidite", "2024-10-01", categorie_invalidite = "cat2"),
  eteint_rechute = within(un34(base_ref, "rechute", "2024-10-01"), { evenements$motif[3L] <- "deces"; evenements$justificatif[3L] <- "acte_deces" }),
  deux_entrees = etat34(base_ref, id_evenement = "EV7", type_evenement = "entree_invalidite", date_effet = D("2024-03-01"),
                        date_saisie = D("2024-03-06"), categorie_invalidite = "cat2"),
  sans_suite_rechute = within(un34(base_ref, "rechute", "2024-10-01"), evenements$motif[3L] <- "sans_suite"),
  reprise_rechute = un34(base_ref, "rechute", "2024-10-01"),
  rechute_sortie = etat34(base_ref, id_evenement = c("EV7", "EV8"), type_evenement = c("rechute", "sortie"),
                          date_effet = D(c("2024-10-01", "2024-11-01")), date_saisie = D(c("2024-10-02", "2024-11-02")),
                          motif = c(NA, "fin_droits")),
  changements = etat34(base_ref, id_evenement = c("EV7", "EV8", "EV9"),
                       type_evenement = c("passage_invalidite", "changement_categorie", "changement_categorie"),
                       date_effet = D(c("2024-04-01", "2024-05-01", "2024-06-01")), date_saisie = D(c("2024-04-02", "2024-05-02", "2024-06-02")),
                       categorie_invalidite = c("cat2", "cat3", "cat2")))
d12_34 <- vapply(cas12_34, function(b) {
  x <- unique(co34(controler_base(b, A, s34(1000), cv34), "D12"))
  if (length(x) == 0L) "" else paste(x, collapse = ",")
}, "")
verifier_egal("D12, C12-1 à C12-4 : premier événement de l'échec de l'automate, un par sinistre : départ par passage_invalidite ou par sortie ; changement_categorie ou rechute depuis l'incapacité ; passage_invalidite ou rechute depuis l'invalidité ; passage_invalidite depuis clos ; rechute depuis éteint ; deux entrées (la seconde dans l'ordre du § 4) ; rechute après une sortie sans_suite : détectés ; rechute après reprise_travail, puis nouvelle sortie ; changement_categorie répété : non",
              d12_34, c(depart_passage = "evenements exacte EV7", depart_sortie = "evenements exacte EV3",
                        incapacite_changement = "evenements exacte EV7", incapacite_rechute = "evenements exacte EV7",
                        invalidite_passage = "evenements exacte EV8", invalidite_rechute = "evenements exacte EV8",
                        clos_passage = "evenements exacte EV7", eteint_rechute = "evenements exacte EV7",
                        deux_entrees = "evenements exacte EV7", sans_suite_rechute = "evenements exacte EV7",
                        reprise_rechute = "", rechute_sortie = "", changements = ""))
r <- controler_base(cas12_34$clos_passage, A, s34(1000), cv34)
verifier_egal("D12 : constat sur evenements, colonne type_evenement, deux constats (S et X) ; signalement écrit (triangle, risque_en_cours, regle_comptable) ; exclusion attendue pour engagement seulement (X par sinistre)",
              list(unique(ligne(r$controles, "D12")$colonne), nrow(ligne(r$controles, "D12")), ligne(r$signalements, "D12")$identifiants,
                   rq34(r, "D12")),
              list("type_evenement", 2L, "EV7", "exclusions engagement X 1"))
si0181_34 <- within(base_ref, evenements$date_saisie[1L] <- D("2025-01-03"))
verifier_egal("D12, C12-5 (cas SI0181) : entree_incapacite EV1 saisie le 2025-01-03, après la sortie EV3 : au 2024-12-31, la suite visible commence par la sortie, EV3 détecté ; à l'extraction, non",
              list(unique(co34(controler_base(si0181_34, D("2024-12-31"), s34(1000), cv34), "D12")),
                   co34(controler_base(si0181_34, A, s34(1000), cv34), "D12")),
              list("evenements exacte EV3", character(0)))
v12_34 <- ns$vue_a_date(cas12_34$clos_passage, A, ns$lire_declarations(c(s34(1000), list(exclusions = list(list(motif = "D12",
                        famille = "engagement", action = "exclure")))), d), ns$.lire_conventions(cv34))
verifier_egal("D12, C12-6 : exclusion déclarée pour engagement : portée par le sinistre SI2 de EV7, cascade (dossier DO3, événements EV1, EV2, EV3, EV7) ; triangle non exclu ; exclusions : une ligne, un dossier ; aucune attente",
              list(v12_34$exclu$engagement$sinistres, v12_34$exclu$engagement$dossiers, which(v12_34$exclu$engagement$evenements),
                   any(unlist(v12_34$exclu$triangle)),
                   paste(v12_34$bilan$exclusions$motif, v12_34$bilan$exclusions$famille, v12_34$bilan$exclusions$action,
                         v12_34$bilan$exclusions$nombre_lignes, v12_34$bilan$exclusions$nombre_dossiers),
                   rq34(v12_34$bilan, "D12")),
              list(c(FALSE, TRUE), c(FALSE, FALSE, TRUE), c(1L, 2L, 3L, 7L), FALSE, "D12 engagement exclure 1 1", character(0)))
verifier_egal("D12 : exclusion déclarée pour triangle, risque_en_cours ou regle_comptable (traités S, .exceptions_famille()) : plan_invalide",
              vapply(c("triangle", "risque_en_cours", "regle_comptable"), function(f) {
                motif_de(controler_base(base_ref, A, list(exclusions = list(list(motif = "D12", famille = f, action = "conserver")))))
              }, ""),
              c(triangle = "plan_invalide", risque_en_cours = "plan_invalide", regle_comptable = "plan_invalide"))
nd12_34 <- etat34(base_ref, id_evenement = "EV7", type_evenement = "sortie", date_effet = D("2024-06-01"), date_saisie = D(NA),
                  motif = "fin_droits")
verifier_egal("D12, C12-7 : sortie EV7 (fin_droits, 2024-06-01) sans date de saisie (A0) : la sortie EV3 peut suivre une sortie, EV3 écarté, cause (γ) declaration_absente (D03g) ; témoin EV7 saisi : EV3 détecté",
              list(co34(controler_base(nd12_34, A0, s34(1000), cv34), "D12"), ne34(controler_base(nd12_34, A0, s34(1000), cv34), "D12"),
                   unique(co34(controler_base(within(nd12_34, evenements$date_saisie[7L] <- D("2024-06-02")), A0, s34(1000), cv34), "D12"))),
              list(character(0), "evenements type_evenement declaration_absente", "evenements exacte EV3"))
# deux entrées retenues (EV1 entree_incapacite et EV7 entree_invalidite du 2024-03-01 : échec en
# EV7 quel que soit le reste), et n changement_categorie sans date de saisie (A0) : placés avant
# la sortie EV3 (2024-04-02 et suivants), ils sont facultatifs ; placés après le dernier retenu
# (2024-10-02 à 2024-10-12), ils sont élagués (sans effet) : EV7 détecté, exclusion attendue
# (constat m1 de l'audit léger)
plaf12_34 <- function(n, debut) {
  b <- etat34(base_ref, id_evenement = "EV7", type_evenement = "entree_invalidite", date_effet = D("2024-03-01"),
              date_saisie = D("2024-03-06"), categorie_invalidite = "cat2")
  etat34(b, id_evenement = paste0("EX", seq_len(n)), type_evenement = "changement_categorie", date_effet = D(debut) + seq_len(n),
         date_saisie = D(NA), categorie_invalidite = "cat2")
}
# #129 (verdict exact sans plafond ; erratum `1.9.7`, E-5 ; M813) : au commit 8847597, l'énumération
# était plafonnée à 10 événements non déterminés (.MAX_EVENEMENTS_ND_D12) ; à 11, chaque événement
# retenu de SI2 était inconnu : aucune détection, (D12, evenements, type_evenement)
# declaration_absente (D03g). Mesure « avant » sur 8847597 : list("evenements exacte EV7",
# character(0), character(0), "evenements type_evenement declaration_absente", TRUE)
verifier_egal("D12, #129 : verdict exact sans plafond : 10 et 11 événements non déterminés avant le dernier retenu : EV7 détecté, aucune ligne non exécutée ; .MAX_EVENEMENTS_ND_D12 retiré",
              list(unique(co34(controler_base(plaf12_34(10L, "2024-04-01"), A0, s34(1000), cv34), "D12")),
                   ne34(controler_base(plaf12_34(10L, "2024-04-01"), A0, s34(1000), cv34), "D12"),
                   unique(co34(controler_base(plaf12_34(11L, "2024-04-01"), A0, s34(1000), cv34), "D12")),
                   ne34(controler_base(plaf12_34(11L, "2024-04-01"), A0, s34(1000), cv34), "D12"),
                   exists(".MAX_EVENEMENTS_ND_D12", envir = ns, inherits = FALSE)),
              list("evenements exacte EV7", character(0), "evenements exacte EV7", character(0), FALSE))
r <- controler_base(plaf12_34(11L, "2024-10-01"), A0, s34(1000), cv34)
verifier_egal("D12, élagage exact (constat m1 de l'audit léger) : 11 événements non déterminés tous placés après le dernier retenu (EV3) : sans effet, EV7 détecté (deux constats), aucune ligne non exécutée, exclusion attendue pour engagement",
              list(co34(r, "D12"), ne34(r, "D12"), rq34(r, "D12")),
              list(rep("evenements exacte EV7", 2L), character(0), "exclusions engagement X 1"))

# #129, C129-1 : la propagation des configurations (.verdict_d12(), .propager_d12()) rend les
# verdicts et l'index de l'énumération des 2^k sous-ensembles d'événements non déterminés, pour
# k ≤ 10. Oracle : code de .verdict_d12() et de .echec_d12() au commit 8847597, sans le plafond,
# gardé ici seulement (une méthode, une implémentation dans R/). Ce test passe aussi sur 8847597
# (l'oracle y est l'algorithme du moteur, k ≤ 10) : test de non-régression du noyau.
echec_oracle_d12 <- function(te, types, motifs) {
  etat <- "depart"
  ante <- NA_character_
  for (k in seq_along(types)) {
    i <- match(types[k], te$type_evenement)
    if (!(etat %in% ns$eclater_champ(te$etat_depuis[i]))) return(k)
    vers <- te$etat_vers[i]
    if (vers == "anterieur") {
      etat <- ante
    } else if (grepl(":", vers, fixed = TRUE)) {
      ante <- etat
      etat <- "inconnu"
      for (bloc in ns$eclater_champ(vers)) {
        cible <- sub(":.*$", "", bloc)
        if (!is.na(motifs[k]) && motifs[k] %in% strsplit(sub("^[^:]*:", "", bloc), ",", fixed = TRUE)[[1L]]) {
          etat <- paste0(cible, ":", motifs[k])
        }
      }
    } else {
      etat <- vers
    }
  }
  NA_integer_
}
oracle_d12 <- local({
  function(ctx) {
    v <- function(t, c1) ns$.valeurs(ctx, t, c1)
    te <- ctx$dico$types_evenements
    n <- nrow(ctx$base$evenements)
    type <- v("evenements", "type_evenement")
    sin <- ns$.cle_manquante(as.character(v("evenements", "id_sinistre")))
    k <- ns$apparier_cles(sin, v("sinistres", "id_sinistre"))
    arret <- !is.na(k) & v("sinistres", "nature_sinistre")[ifelse(is.na(k), 1L, k)] %in% "arret_travail"
    etat <- arret & type %in% te$type_evenement[!is.na(te$etat_depuis) & nzchar(te$etat_depuis)]
    ret <- which(ctx$retenu$evenements & etat)
    nd <- which(ns$.nd_vue(ctx, "evenements") & etat)
    effet <- as.numeric(v("evenements", "date_effet"))
    rang_type <- te$ordre[match(type, te$type_evenement)]
    id <- as.character(v("evenements", "id_evenement"))
    motif <- v("evenements", "motif")
    echec <- function(l) {
      l <- l[order(effet[l], rang_type[l], id[l], method = "radix")]
      l[echec_oracle_d12(te, type[l], motif[l])]
    }
    r <- rep(FALSE, n)
    index <- vector("list", n)
    groupes_n <- split(nd, sin[nd])
    for (lr in split(ret, sin[ret])) {
      ln <- groupes_n[[sin[lr[1L]]]]
      if (length(ln) > 0L) {
        tous <- c(lr, ln)
        rang <- match(tous, tous[order(effet[tous], rang_type[tous], id[tous], method = "radix")])
        ln <- ln[rang[-seq_along(lr)] < max(rang[seq_along(lr)])]
      }
      if (length(ln) == 0L) {
        e <- echec(lr)
        if (!is.na(e)) r[e] <- TRUE
        next
      }
      vrai <- integer(length(lr))
      nb <- 2L^length(ln)
      for (m in seq_len(nb) - 1L) {
        sous <- ln[bitwAnd(m, 2L^(seq_along(ln) - 1L)) > 0L]
        e <- echec(c(lr, sous))
        vrai <- vrai + (lr %in% e)
      }
      r[lr] <- ifelse(vrai == nb, TRUE, ifelse(vrai == 0L, FALSE, NA))
      index[lr[is.na(r[lr])]] <- list(ln)
    }
    if (anyNA(r)) attr(r, "index") <- list(evenements = index)
    r
  }
})
# base tirée : `m` sinistres arret_travail (SA0001…) de 1 à 4 événements de l'automate retenus
# (saisis le 2024-06-01), de 0 à 10 non déterminés (sans date de saisie, A0) et de 0 à 1
# invisibles (saisis après A0) ; types tirés parmi les six de l'automate, motif de sortie tiré
# (absent compris), dates d'effet sur 21 jours (ex aequo : ordre du type, puis de l'identifiant),
# identifiants tirés. Graine locale, générateur fixé ; l'état du générateur est rendu.
tirer_d12 <- function(m, graine) {
  graine_avant <- if (exists(".Random.seed", envir = globalenv())) get(".Random.seed", envir = globalenv())
  on.exit(if (is.null(graine_avant)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", graine_avant, envir = globalenv()))
  set.seed(graine, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  types <- c("entree_incapacite", "entree_invalidite", "passage_invalidite", "changement_categorie", "sortie", "rechute")
  motifs <- c("reprise_travail", "fin_droits", "sans_suite", "deces", "retraite", NA)
  ids <- sprintf("SA%04d", seq_len(m))
  b <- base_ref
  b$sinistres <- rbind(b$sinistres, tab("sinistres", id_sinistre = ids, id_assure = "AS1", nature_sinistre = "arret_travail",
                                        date_survenance = D("2024-03-01"), date_declaration = D("2024-03-05"),
                                        canal_declaration = "assure", gestionnaire = "interne", date_saisie = D("2024-03-06")))
  kr <- sample.int(4L, m, replace = TRUE)
  kn <- sample(0:10, m, replace = TRUE)
  ki <- sample(0:1, m, replace = TRUE)
  nb <- kr + kn + ki
  tot <- sum(nb)
  ty <- sample(types, tot, replace = TRUE, prob = c(3, 2, 2, 2, 3, 2))
  mo <- ifelse(ty == "sortie", sample(motifs, tot, replace = TRUE, prob = c(3, 1, 1, 1, 1, 1)), NA_character_)
  vis <- unlist(lapply(seq_len(m), function(i) c(rep("r", kr[i]), rep("n", kn[i]), rep("i", ki[i]))))
  saisie <- ifelse(vis == "r", as.numeric(D("2024-06-01")), ifelse(vis == "i", as.numeric(D("2025-12-01")), NA_real_))
  b$evenements <- rbind(b$evenements, tab("evenements", id_evenement = sprintf("EZ%05d", sample.int(99999L, tot)),
                                          id_sinistre = rep(ids, nb), type_evenement = ty,
                                          date_effet = D("2024-03-01") + sample(0:20, tot, replace = TRUE),
                                          date_saisie = structure(saisie, class = "Date"), motif = mo))
  b
}
ctx129 <- ctx_vue(tirer_d12(3000L, 20261125L), A0)
v129 <- oracle_d12(ctx129)
# (depuis G3a, #105, lot V : attributs index_pertinent, le même que index, et lues en plus)
x129 <- ns$.verdict_d12(ctx129)
verifier_egal("D12, #129, C129-1 : 3 000 sinistres tirés (graine 20261125), k ≤ 10 : verdicts et index identical() à l'énumération (index_pertinent identique à index) ; diversité : événements non déterminés, verdicts vrais, verdicts inconnus",
              list(identical(structure(x129, index_pertinent = NULL, lues = NULL), v129),
                   identical(attr(x129, "index_pertinent"), attr(x129, "index", exact = TRUE)),
                   sum(ns$.nd_vue(ctx129, "evenements")), sum(v129 %in% TRUE), sum(is.na(v129))),
              list(TRUE, TRUE, 15107L, 985L, 2410L))

# #129, C129-2 : k = 30. (a) EV1 entree_incapacite et EV7 passage_invalidite (2024-03-15) retenus,
# 30 changement_categorie non déterminés (2024-04-02 et suivants), EV8 entree_invalidite retenu
# (2024-08-01) : échec certain en EV8, détecté. Mesure « avant » sur 8847597 : plafond, aucune
# détection, (D12, evenements, type_evenement) declaration_absente.
k30_34 <- function(n) {
  b <- etat34(base_ref, id_evenement = c("EV7", "EV8"), type_evenement = c("passage_invalidite", "entree_invalidite"),
              date_effet = D(c("2024-03-15", "2024-08-01")), date_saisie = D(c("2024-03-16", "2024-08-02")), categorie_invalidite = "cat2")
  etat34(b, id_evenement = paste0("EX", seq_len(n)), type_evenement = "changement_categorie", date_effet = D("2024-04-01") + seq_len(n),
         date_saisie = D(NA), categorie_invalidite = "cat2")
}
r <- controler_base(k30_34(30L), A0, s34(1000), cv34)
verifier_egal("D12, #129, C129-2 (a) : k = 30, échec certain en EV8 : détecté, aucune ligne non exécutée",
              list(unique(co34(r, "D12")), ne34(r, "D12")), list("evenements exacte EV8", character(0)))
# (b) alternance de n sortie reprise_travail et rechute non déterminées (2024-04-02 et suivants)
# entre EV1 (entree_incapacite) et EV3 (sortie reprise_travail), EV8 passage_invalidite retenu
# (2024-10-01) : configurations multiples ; EV1 faux, EV3 inconnu (une sortie non déterminée peut
# le précéder sans rechute), EV8 inconnu (échec si tout est sauté, non si EV3 échoue), index :
# les n événements non déterminés. Mesure « avant » sur 8847597, n = 30 : EV1, EV3 et EV8 inconnus
# (plafond). Travail sans horloge (#35, #45) : appels de .pas_d12() de .verdict_d12(), linéaires en
# n (30 : 92 ; 60 : 182 ; énumération : 2^n suites).
alt30_34 <- function(n) {
  b <- etat34(base_ref, id_evenement = "EV8", type_evenement = "passage_invalidite", date_effet = D("2024-10-01"),
              date_saisie = D("2024-10-02"), categorie_invalidite = "cat2")
  etat34(b, id_evenement = sprintf("EX%02d", seq_len(n)), type_evenement = rep(c("sortie", "rechute"), length.out = n),
         date_effet = D("2024-04-01") + seq_len(n), date_saisie = D(NA),
         motif = rep(c("reprise_travail", NA), length.out = n))
}
appels_pas_d12 <- function(ctx) {
  nb <- 0L
  env <- new.env(parent = ns)
  env$.pas_d12 <- function(...) { nb <<- nb + 1L; ns$.pas_d12(...) }
  for (g in c(".propager_d12", ".propager_groupe_d12")) {
    h <- get(g, envir = ns)
    environment(h) <- env
    assign(g, h, envir = env)
  }
  f <- ns$.verdict_d12
  environment(f) <- env
  f(ctx)
  nb
}
ctx <- ctx_vue(alt30_34(30L), A0)
duree <- system.time(v <- ns$.verdict_d12(ctx))[["elapsed"]]
informer("D12, #129, C129-2 (b) : durée de .verdict_d12() pour k = 30 (mesure, hors décompte)", sprintf("%.3f s", duree))
verifier_egal("D12, #129, C129-2 (b) : k = 30, alternance sortie et rechute non déterminées : EV1 faux, EV3 et EV8 inconnus, index : les 30 non déterminés ; appels de .pas_d12() pour k = 30 et 60",
              list(as.vector(v)[c(1L, 3L, 7L)], attr(v, "index")$evenements[c(3L, 7L)], names(attr(v, "index")),
                   appels_pas_d12(ctx), appels_pas_d12(ctx_vue(alt30_34(60L), A0))),
              list(c(FALSE, NA, NA), rep(list(8:37), 2L), "evenements", 92L, 182L))

# #129, C129-5 et M813 : date d'effet refusée (D02c, 1850-01-01) d'un événement retenu EV7 de SI2 :
# jamais clé de tri, facultatif à chaque intervalle (approximation sûre). rechute : avant la
# première entrée ou entre EV1 et EV3, échec ; après la reprise_travail EV3, possible : inconnu ;
# passage_invalidite : avant EV1 ou après EV3, échec ; entre les deux, possible : inconnu. Index
# « evenements.date_effet », cause du refus (.cause_nd()) : D02c. Mesure « avant » sur 8847597 :
# EV7 trié en tête par sa date refusée, échec certain (TRUE) dans les deux cas, sans index. Bilan
# : depuis G3a (#105, lot V, mode kleene), D12 s'exécute et EV7 est écartée, cause D02c (avant :
# D12 bloquée, M169, même ligne de controles_non_executes, aucun constat de D12 dans les deux cas).
d12_date <- function(type, ...) {
  b <- un34(base_ref, type, "1850-01-01", ...)
  vue <- ns$vue_a_date(b, A, ns$lire_declarations(s34(1000), d), ns$.lire_conventions(cv34))
  v <- ns$.verdict_d12(vue$ctx)
  list(as.vector(v), attr(v, "index")$evenements.date_effet[[7L]],
       ns$.cause_nd(vue$ctx, attr(v, "index"), 7L, "D12", "evenements"), ne34(vue$bilan, "D12"))
}
verifier_egal("D12, #129, C129-5 (M813) : date d'effet refusée d'un événement retenu (rechute, puis passage_invalidite) : EV7 inconnu, les autres faux, index evenements.date_effet (EV7), cause D02c ; bilan : EV7 écartée, D02c (mode kleene, G3a)",
              list(d12_date("rechute"), d12_date("passage_invalidite", categorie_invalidite = "cat2")),
              rep(list(list(c(rep(FALSE, 6L), NA), 7L, "D02c", "evenements type_evenement D02c")), 2L))

# #129, reprise (m1 de l'audit léger) : date d'effet absente sans refus de valeur (contexte de la
# vue seule, aucun refus inscrit) : une clé, triée en dernier, comme au commit 8847597 (même
# mesure : rechute après la reprise_travail EV3, aucun échec ; passage_invalidite, échec certain
# en EV7) ; aucune erreur interne, aucun index (avant la reprise : verdict inconnu, index
# evenements.date_effet sans refus, erreur interne de .cause_nd()).
d12_absente <- function(type, ...) {
  v <- ns$.verdict_d12(ctx_vue(un34(base_ref, type, NA, ...), A))
  # (exact : depuis G3a, l'attribut index_pertinent, liste vide, existe toujours)
  list(as.vector(v), attr(v, "index", exact = TRUE))
}
verifier_egal("D12, #129 (m1) : date d'effet absente non refusée : clé triée en dernier, verdict de 8847597 (rechute : aucun échec ; passage_invalidite : EV7 détecté), sans index",
              list(d12_absente("rechute"), d12_absente("passage_invalidite", categorie_invalidite = "cat2")),
              list(list(rep(FALSE, 7L), NULL), list(c(rep(FALSE, 6L), TRUE), NULL)))

# #129, R3 (décision du mainteneur du 25/11/2026 ; E-5) : type ou motif refusés pour leur valeur
# (.inconnu(), jamais la valeur brute) : transitions multiples. Appel direct de .verdict_d12() sur
# la vue ; bilan : depuis G3a (#105, lot V, mode kleene), la ligne au verdict inconnu est écartée,
# cause hors_domaine (avant : D12 bloquée, M169, même ligne de controles_non_executes).
# (a) cas de l'audit : motif « xyz » de la sortie EV3, rechute EV7 (2024-10-01) : la rechute
# suit une reprise_travail possible : EV7 inconnu, index evenements.motif (EV3), cause
# hors_domaine. Mesure « avant » sur 8847597 : EV7 vrai (la sortie de motif brut « xyz » mène
# à un état qu'aucun type n'admet), sans index. (b) type « xyz » de EV7 (2024-10-01, après EV3) :
# rechute ou hors automate possibles, autre type : échec : EV7 inconnu. Avant : EV7 hors de la
# population, faux. (c) type « xyz » de EV1 : une entrée ou hors automate : EV1 et EV3
# inconnus, index evenements.type_evenement (EV1). Avant : EV3 vrai (suite commencée par la
# sortie).
d12_refus <- function(b) {
  vue <- ns$vue_a_date(b, A, ns$lire_declarations(s34(1000), d), ns$.lire_conventions(cv34))
  v <- ns$.verdict_d12(vue$ctx)
  i <- attr(v, "index")
  list(as.vector(v), lapply(i[names(i) != "evenements"], function(x) unlist(x)),
       ns$.cause_nd(vue$ctx, i, which(is.na(v)), "D12", "evenements"), ne34(vue$bilan, "D12"))
}
verifier_egal("D12, #129, R3 : motif refusé de la sortie EV3 (cas de l'audit), type refusé de EV7, type refusé de EV1 : verdicts inconnus, index par colonne, cause hors_domaine ; bilan : lignes écartées, hors_domaine (mode kleene, G3a)",
              list(d12_refus(within(un34(base_ref, "rechute", "2024-10-01"), evenements$motif[3L] <- "xyz")),
                   d12_refus(un34(base_ref, "xyz", "2024-10-01")),
                   d12_refus(within(base_ref, evenements$type_evenement[1L] <- "xyz"))),
              list(list(c(rep(FALSE, 6L), NA), list(evenements.motif = 3L), "hors_domaine", "evenements type_evenement hors_domaine"),
                   list(c(rep(FALSE, 6L), NA), list(evenements.type_evenement = 7L), "hors_domaine", "evenements type_evenement hors_domaine"),
                   list(c(NA, FALSE, NA, FALSE, FALSE, FALSE), list(evenements.type_evenement = c(1L, 1L)), "hors_domaine",
                        "evenements type_evenement hors_domaine")))

# #129 (R3, décision du mainteneur du 25/11/2026 ; E-5) : force brute contre l'énumération des
# valeurs du domaine. Base tirée de `m` sinistres arret_travail (SB0001…), de 1 à 4 événements
# retenus et de 0 à 2 non déterminés, dates d'effet sur 6 jours (ex aequo fréquents) ; refus de
# valeur inscrits dans le contexte (comme la règle B les inscrit) : type (valeur brute « xyz »,
# probabilité 0,15), motif (« xyz », 0,15), et, sur un sinistre sur trois, date d'effet d'un
# événement (1850-01-01). Vérité : toutes les valeurs du domaine de chaque inconnue (type : les
# six de l'automate et « hors automate » ; motif : le domaine de son type ; date : toute place
# dans la suite), tous les sous-ensembles des non déterminés, verdict de l'automate
# (echec_oracle_d12()) sur chaque suite. Attendu : identique hors date d'effet inconnue (exact),
# aucune contradiction sous une date inconnue (approximation sûre, M813).
force_d12 <- function(m, graine) {
  graine_avant <- if (exists(".Random.seed", envir = globalenv())) get(".Random.seed", envir = globalenv())
  on.exit(if (is.null(graine_avant)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", graine_avant, envir = globalenv()))
  set.seed(graine, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  te <- d$types_evenements
  auto <- te$type_evenement[!is.na(te$etat_depuis) & nzchar(te$etat_depuis)]
  motifs <- c("reprise_travail", "fin_droits", "sans_suite", "refus", "deces", "retraite")
  ids <- sprintf("SB%04d", seq_len(m))
  b <- base_ref
  b$sinistres <- rbind(b$sinistres, tab("sinistres", id_sinistre = ids, id_assure = "AS1", nature_sinistre = "arret_travail",
                                        date_survenance = D("2024-03-01"), date_declaration = D("2024-03-05"),
                                        canal_declaration = "assure", gestionnaire = "interne", date_saisie = D("2024-03-06")))
  kr <- sample.int(4L, m, replace = TRUE)
  kn <- sample(0:2, m, replace = TRUE)
  nb <- kr + kn
  tot <- sum(nb)
  ty <- sample(auto, tot, replace = TRUE, prob = c(3, 2, 2, 2, 3, 2))
  mo <- ifelse(ty == "sortie", sample(motifs, tot, replace = TRUE, prob = c(4, 1, 1, 1, 1, 1)), NA_character_)
  vis <- unlist(lapply(seq_len(m), function(i) c(rep(TRUE, kr[i]), rep(FALSE, kn[i]))))
  t_inc <- runif(tot) < 0.15
  m_inc <- runif(tot) < 0.15
  premier <- cumsum(nb) - nb + 1L
  d_inc <- seq_len(tot) %in% (premier + vapply(nb, function(x) sample.int(x, 1L), 1L) - 1L)[runif(m) < 1 / 3]
  n0 <- nrow(b$evenements)
  b$evenements <- rbind(b$evenements, tab("evenements", id_evenement = sprintf("EY%05d", sample.int(99999L, tot)),
                                          id_sinistre = rep(ids, nb), type_evenement = ifelse(t_inc, "xyz", ty),
                                          date_effet = ifelse(d_inc, D("1850-01-01"), D("2024-03-01") + sample(0:5, tot, replace = TRUE)),
                                          date_saisie = ifelse(vis, D("2024-06-01"), D(NA)), motif = ifelse(m_inc, "xyz", mo)))
  b$evenements$date_effet <- as.Date(b$evenements$date_effet, origin = "1970-01-01")
  b$evenements$date_saisie <- as.Date(b$evenements$date_saisie, origin = "1970-01-01")
  ctx <- ctx_vue(b, A0)
  ctx$refus_valeur$evenements <- list(type_evenement = list(list(code = "hors_domaine", lignes = n0 + which(t_inc))),
                                      motif = list(list(code = "hors_domaine", lignes = n0 + which(m_inc))),
                                      date_effet = list(list(code = "D02c", lignes = n0 + which(d_inc))))
  v <- as.vector(ns$.verdict_d12(ctx))
  ev <- b$evenements
  nd <- ns$.nd_vue(ctx, "evenements")
  ti <- c(rep(FALSE, n0), t_inc)
  mi <- c(rep(FALSE, n0), m_inc)
  di <- c(rep(FALSE, n0), d_inc)
  exact <- 0L
  sur <- 0L
  contradictions <- 0L
  determines <- 0L
  for (s in ids) {
    l <- which(ev$id_sinistre == s)
    options <- lapply(l, function(x) {
      types <- if (ti[x]) c(auto, NA) else ev$type_evenement[x]
      o <- list()
      for (t in types) {
        dom <- if (is.na(t)) NA_character_
               else if (mi[x]) { z <- ns$eclater_champ(te$motifs[match(t, te$type_evenement)]); if (length(z)) z else NA_character_ }
               else ev$motif[x]
        for (mm in dom) o[[length(o) + 1L]] <- c(t, mm)
      }
      if (nd[x]) o[[length(o) + 1L]] <- c(NA_character_, NA_character_)
      o
    })
    issues <- integer(0)
    combi <- as.matrix(expand.grid(lapply(options, seq_along)))
    dinc <- l[di[l]]
    for (a in seq_len(nrow(combi))) {
      choix <- lapply(seq_along(l), function(z) options[[z]][[combi[a, z]]])
      t_a <- vapply(choix, `[`, "", 1L)
      m_a <- vapply(choix, `[`, "", 2L)
      pres <- !is.na(t_a)
      connus <- which(pres & !(l %in% dinc))
      connus <- connus[order(as.numeric(ev$date_effet[l[connus]]), te$ordre[match(t_a[connus], te$type_evenement)],
                             ev$id_evenement[l[connus]], method = "radix")]
      inc <- which(pres & l %in% dinc)
      suites <- if (length(inc) == 0L) list(connus) else lapply(0:length(connus), function(p) append(connus, inc, after = p))
      for (q in suites) {
        e <- echec_oracle_d12(te, t_a[q], m_a[q])
        issues <- union(issues, if (is.na(e)) 0L else l[q[e]])
      }
    }
    for (x in l[!nd[l]]) {
      vt <- if (!(x %in% issues)) FALSE else if (all(issues == x)) TRUE else NA
      if (length(dinc) == 0L) {
        exact <- exact + identical(v[x], vt)
      } else {
        sur <- sur + 1L
        if (!is.na(v[x])) {
          determines <- determines + 1L
          contradictions <- contradictions + !identical(v[x], vt)
        }
      }
    }
  }
  list(retenus_exacts = exact, retenus_sous_date = sur, determines_sous_date = determines, contradictions = contradictions,
       retenus = sum(!nd[(n0 + 1L):nrow(ev)]), types_inconnus = sum(t_inc), motifs_inconnus = sum(m_inc), dates_inconnues = sum(d_inc),
       inconnus = sum(is.na(v)))
}
# #129, groupe des ex aequo de type refusé (décision du mainteneur du 25/11/2026, option (a) ; M1 de
# l'audit) : j = 10 événements de type et de motif refusés (EJ01 à EJ10) le même jour (2024-04-01)
# que EK1 passage_invalidite et EK2 changement_categorie, entre EV1 et EV3 de SI2, et une sortie
# EL1 de date refusée : parcours type par type avec l'ensemble des événements placés (2^10
# masques), au lieu de 7^10 suites. Appels de .pas_d12() (mis en cache par état) : 90 ; verdicts
# inconnus : 14 (EV3, EJ01 à EJ10, EK1, EK2, EL1). Mesures : 0,085 s à j = 10, 0,021 s à j = 8,
# 0,010 s à j = 6 ; version à 7^j suites (arbre de travail avant cette reprise) : 13,1 s à j = 6
# (sans date refusée). Avant (8847597) : .propager_groupe_d12() n'existe pas.
j10_34 <- function(j) {
  b <- etat34(base_ref, id_evenement = c(sprintf("EJ%02d", seq_len(j)), "EK1", "EK2"),
              type_evenement = c(rep("xyz", j), "passage_invalidite", "changement_categorie"), date_effet = D("2024-04-01"),
              date_saisie = D("2024-04-02"), categorie_invalidite = "cat2", motif = c(rep("xyz", j), NA, NA))
  b <- etat34(b, id_evenement = "EL1", type_evenement = "sortie", date_effet = D("1850-01-01"), date_saisie = D("2024-04-02"),
              motif = "reprise_travail")
  ctx <- ctx_vue(b, A)
  ctx$refus_valeur$evenements <- list(type_evenement = list(list(code = "hors_domaine", lignes = 6L + seq_len(j))),
                                      motif = list(list(code = "hors_domaine", lignes = 6L + seq_len(j))),
                                      date_effet = list(list(code = "D02c", lignes = 9L + j)))
  ctx
}
ctx <- j10_34(10L)
duree <- system.time(v <- ns$.verdict_d12(ctx))[["elapsed"]]
informer("D12, #129 : durée de .verdict_d12() pour j = 10 types refusés de même date (mesure, hors décompte)", sprintf("%.3f s", duree))
verifier_egal("D12, #129 : groupe des ex aequo de type refusé, j = 10 : verdicts inconnus (EV3, EJ01 à EJ10, EK1, EK2, EL1), EV1 faux ; appels de .pas_d12()",
              list(which(is.na(v)), v[1L], appels_pas_d12(ctx)), list(c(3L, 7:19), FALSE, 90L))

# Mesure « avant » sur 8847597 (valeurs brutes lues) : 2 046 retenus exacts sur 2 484, 738
# contradictions sur 1 131 verdicts déterminés sous une date inconnue.
verifier_egal("D12, #129, R3 : force brute (1 500 sinistres, graine 20261125) : exact hors date d'effet inconnue (2 484 retenus sur 2 484), aucune contradiction sous une date inconnue (326 verdicts déterminés sur 1 273) ; inconnues tirées",
              force_d12(1500L, 20261125L),
              list(retenus_exacts = 2484L, retenus_sous_date = 1273L, determines_sous_date = 326L, contradictions = 0L,
                   retenus = 3757L, types_inconnus = 777L, motifs_inconnus = 852L, dates_inconnues = 507L, inconnus = 1638L))

# #105, lot V, G3a (erratum E-15 (g), C-G3-2, C-G3-7) : D12 en mode Kleene. Nature du sinistre
# refusée pour sa valeur : les événements du sinistre sont propagés comme pour un arrêt de travail
# ; verdict « nature arret_travail » ET « premier échec » ; cellule de nature pertinente quand le
# second terme n'est pas faux. Oracle par énumération exhaustive (constat de simulation, graine
# locale 20261126 sous le générateur de outils::avec_graine(), état global rétabli) : `m`
# sinistres SB, nature refusée (« xyz », probabilité 0,4), arret_travail (0,45) ou deces (0,15) ;
# de 1 à 3 événements retenus et de 0 à 1 non déterminé ; type et motif refusés (« xyz », 0,15
# chacun ; aucun sur un sinistre dont l'énumération dépasserait 4 000 mondes) ; `dates` : date
# d'effet refusée (1850-01-01) d'un événement d'un sinistre sur trois. Mondes : nature (arret_travail
# ou autre) x présence de chaque non déterminé x (type, motif) de chaque événement (domaines de
# force_d12()) x place de chaque date inconnue. Attendu, hors date inconnue : verdict identique,
# pertinence de la nature identique (exacte), cellules d'automate pertinentes de l'oracle comprises
# dans index_pertinent (sur-ensemble, D-G3-3 ; événement non déterminé, présence, type ou motif :
# « evenements », l'événement entier, comme E-13 (c) ; événement retenu, type ou motif :
# « evenements.type_evenement » ou « evenements.motif ») ; sous une date inconnue : aucun verdict déterminé
# contraire, pertinence de la nature sur-ensemble ; tout verdict inconnu à pertinence non vide.
force_d12_nature <- function(m, dates) ns$avec_graine(20261126L, {
  te <- d$types_evenements
  auto <- te$type_evenement[!is.na(te$etat_depuis) & nzchar(te$etat_depuis)]
  motifs <- c("reprise_travail", "fin_droits", "sans_suite", "refus", "deces", "retraite")
  ids <- sprintf("SB%04d", seq_len(m))
  nat <- sample(c("xyz", "arret_travail", "deces"), m, replace = TRUE, prob = c(0.4, 0.45, 0.15))
  b <- base_ref
  n_s0 <- nrow(b$sinistres)
  b$sinistres <- rbind(b$sinistres, tab("sinistres", id_sinistre = ids, id_assure = "AS1", nature_sinistre = nat,
                                        date_survenance = D("2024-03-01"), date_declaration = D("2024-03-05"),
                                        canal_declaration = "assure", gestionnaire = "interne", date_saisie = D("2024-03-06")))
  kr <- sample.int(3L, m, replace = TRUE)
  kn <- sample(0:1, m, replace = TRUE)
  nb <- kr + kn
  tot <- sum(nb)
  sin <- rep(ids, nb)
  ty <- sample(auto, tot, replace = TRUE, prob = c(3, 2, 2, 2, 3, 2))
  mo <- ifelse(ty == "sortie", sample(motifs, tot, replace = TRUE, prob = c(4, 1, 1, 1, 1, 1)), NA_character_)
  vis <- unlist(lapply(seq_len(m), function(i) c(rep(TRUE, kr[i]), rep(FALSE, kn[i]))))
  t_inc <- runif(tot) < 0.15
  m_inc <- runif(tot) < 0.15
  premier <- cumsum(nb) - nb + 1L
  d_inc <- dates & seq_len(tot) %in% (premier + vapply(nb, function(x) sample.int(x, 1L), 1L) - 1L)[runif(m) < 1 / 3]
  effet <- D("2024-03-01") + sample(0:3, tot, replace = TRUE)
  # nombre de valeurs (type, motif) d'un événement, borne de l'énumération
  nval <- function(x) {
    types <- if (t_inc[x]) c(auto, NA) else ty[x]
    sum(vapply(types, function(t) if (!is.na(t) && m_inc[x]) max(1L, length(ns$eclater_champ(te$motifs[match(t, te$type_evenement)]))) else 1L, 1L))
  }
  for (s in ids) {
    l <- which(sin == s)
    if (prod(vapply(l, nval, 1L) * (1L + !vis[l])) * (1L + sum(d_inc[l]) * length(l)) > 4000) {
      t_inc[l] <- FALSE
      m_inc[l] <- FALSE
    }
  }
  n0 <- nrow(b$evenements)
  b$evenements <- rbind(b$evenements, tab("evenements", id_evenement = sprintf("EN%05d", seq_len(tot)), id_sinistre = sin,
                                          type_evenement = ifelse(t_inc, "xyz", ty), date_effet = ifelse(d_inc, D("1850-01-01"), effet),
                                          date_saisie = ifelse(vis, D("2024-06-01"), D(NA)), motif = ifelse(m_inc, "xyz", mo)))
  b$evenements$date_effet <- as.Date(b$evenements$date_effet, origin = "1970-01-01")
  b$evenements$date_saisie <- as.Date(b$evenements$date_saisie, origin = "1970-01-01")
  ctx <- ctx_vue(b, A0)
  ctx$refus_valeur$evenements <- list(type_evenement = list(list(code = "hors_domaine", lignes = n0 + which(t_inc))),
                                      motif = list(list(code = "hors_domaine", lignes = n0 + which(m_inc))),
                                      date_effet = list(list(code = "D02c", lignes = n0 + which(d_inc))))
  ctx$refus_valeur$sinistres <- list(nature_sinistre = list(list(code = "hors_domaine", lignes = n_s0 + which(nat == "xyz"))))
  v0 <- ns$.verdict_d12(ctx)
  v <- as.vector(v0)
  ip <- attr(v0, "index_pertinent")
  dans <- function(cle, x) unlist(ip[[cle]][x])
  ev <- b$evenements
  nd <- ns$.nd_vue(ctx, "evenements")
  ti <- c(rep(FALSE, n0), t_inc)
  mi <- c(rep(FALSE, n0), m_inc)
  di <- c(rep(FALSE, n0), d_inc)
  cpt <- c(retenus_deces = 0L, retenus_exacts = 0L, nature_exacte = 0L, sur_ensemble = 0L, retenus_sous_date = 0L, determines_sous_date = 0L,
           contraires = 0L, nature_sur_ensemble = 0L, inconnus = 0L, inconnus_sans_pertinence = 0L)
  for (i in seq_len(m)) {
    s <- ids[i]
    l <- which(ev$id_sinistre == s)
    ks <- n_s0 + i
    if (nat[i] == "deces") {
      cpt[["retenus_exacts"]] <- cpt[["retenus_exacts"]] + sum(v[l[!nd[l]]] %in% FALSE)
      cpt[["retenus_deces"]] <- cpt[["retenus_deces"]] + sum(!nd[l])
      next
    }
    vals <- lapply(l, function(x) {
      types <- if (ti[x]) c(auto, NA) else ev$type_evenement[x]
      o <- list()
      for (t in types) {
        dom <- if (is.na(t)) NA_character_
               else if (mi[x]) { z <- ns$eclater_champ(te$motifs[match(t, te$type_evenement)]); if (length(z)) z else NA_character_ }
               else ev$motif[x]
        for (mm in dom) o[[length(o) + 1L]] <- c(t, mm)
      }
      o
    })
    # colonnes : présence (1 : présent) puis valeur, par événement
    grille <- c(lapply(l, function(x) if (nd[x]) 1:2 else 1L), lapply(vals, seq_along))
    combi <- as.matrix(expand.grid(grille, KEEP.OUT.ATTRS = FALSE))
    k <- length(l)
    dinc <- which(di[l])
    issue <- lapply(seq_len(nrow(combi)), function(a) {
      pres <- combi[a, seq_len(k)] == 1L
      ch <- lapply(seq_len(k), function(z) vals[[z]][[combi[a, k + z]]])
      t_a <- vapply(ch, `[`, "", 1L)
      m_a <- vapply(ch, `[`, "", 2L)
      pres <- pres & !is.na(t_a)
      connus <- which(pres & !(seq_len(k) %in% dinc))
      connus <- connus[order(as.numeric(ev$date_effet[l[connus]]), te$ordre[match(t_a[connus], te$type_evenement)],
                             ev$id_evenement[l[connus]], method = "radix")]
      inc <- which(pres & seq_len(k) %in% dinc)
      suites <- if (length(inc) == 0L) list(connus) else lapply(0:length(connus), function(p) append(connus, inc, after = p))
      vapply(suites, function(q) { e <- echec_oracle_d12(te, t_a[q], m_a[q]); if (is.na(e)) 0L else l[q[e]] }, 0L)
    })
    for (x in l[!nd[l]]) {
      sous_arret <- unique(unlist(lapply(issue, function(z) z == x)))
      vt <- if (nat[i] == "xyz") c(sous_arret, FALSE) else sous_arret
      vt <- if (all(vt)) TRUE else if (!any(vt)) FALSE else NA
      nature_p <- nat[i] == "xyz" && any(sous_arret)
      cpt[["inconnus"]] <- cpt[["inconnus"]] + is.na(v[x])
      cpt[["inconnus_sans_pertinence"]] <- cpt[["inconnus_sans_pertinence"]] + (is.na(v[x]) && length(unlist(lapply(ip, `[[`, x))) == 0L)
      if (length(dinc) > 0L) {
        cpt[["nature_sur_ensemble"]] <- cpt[["nature_sur_ensemble"]] + (!nature_p || ks %in% dans("sinistres.nature_sinistre", x))
        cpt[["retenus_sous_date"]] <- cpt[["retenus_sous_date"]] + 1L
        if (!is.na(v[x])) {
          cpt[["determines_sous_date"]] <- cpt[["determines_sous_date"]] + 1L
          cpt[["contraires"]] <- cpt[["contraires"]] + !identical(v[x], vt)
        }
        next
      }
      cpt[["retenus_exacts"]] <- cpt[["retenus_exacts"]] + identical(v[x], vt)
      cpt[["nature_exacte"]] <- cpt[["nature_exacte"]] + identical(nature_p, ks %in% dans("sinistres.nature_sinistre", x))
      # cellules d'automate pertinentes de l'oracle (sous la nature arret_travail)
      f <- vapply(issue, function(z) z[1L] == x, NA)
      pertinente <- function(j) {
        autres <- if (ncol(combi) > 1L) do.call(paste, as.data.frame(combi[, -j, drop = FALSE])) else rep("", nrow(combi))
        any(tapply(f, autres, function(u) length(unique(u)) > 1L))
      }
      ok <- TRUE
      for (z in seq_len(k)) {
        if (nd[l[z]]) {
          if (pertinente(z) || ((ti[l[z]] || mi[l[z]]) && pertinente(k + z))) ok <- ok && l[z] %in% dans("evenements", x)
        } else if ((ti[l[z]] || mi[l[z]]) && pertinente(k + z)) {
          ok <- ok && l[z] %in% c(dans("evenements.type_evenement", x), dans("evenements.motif", x))
        }
      }
      cpt[["sur_ensemble"]] <- cpt[["sur_ensemble"]] + ok
    }
  }
  c(cpt, retenus = sum(!nd[(n0 + 1L):nrow(ev)]), natures_inconnues = sum(nat == "xyz"), types_inconnus = sum(t_inc),
    motifs_inconnus = sum(m_inc), dates_inconnues = sum(d_inc))
})
# Mesure « avant » sur d25887a (nature lue brute, sans index_pertinent) : 1 579 verdicts exacts sur
# 2 024 sans date refusée ; 216 verdicts contraires sur 350 déterminés sous une date inconnue.
x_nat <- force_d12_nature(1000L, FALSE)
x_nat_d <- force_d12_nature(1000L, TRUE)
verifier_egal("D12, #105, G3a, C-G3-2 (E-15 (g)) : oracle par énumération, 1 000 sinistres (graine 20261126), sans date refusée : 2 024 retenus, verdict exact (2 024), pertinence de la nature exacte et cellules d'automate de l'oracle comprises (1 669 hors deces) ; avec dates refusées : aucun verdict contraire (121 déterminés sur 593 sous une date inconnue), nature sur-ensemble ; aucun verdict inconnu à pertinence vide",
              list(x_nat, x_nat_d),
              list(c(retenus_deces = 355L, retenus_exacts = 2024L, nature_exacte = 1669L, sur_ensemble = 1669L, retenus_sous_date = 0L,
                     determines_sous_date = 0L, contraires = 0L, nature_sur_ensemble = 0L, inconnus = 647L, inconnus_sans_pertinence = 0L,
                     retenus = 2024L, natures_inconnues = 423L, types_inconnus = 365L, motifs_inconnus = 365L, dates_inconnues = 0L),
                   c(retenus_deces = 355L, retenus_exacts = 1431L, nature_exacte = 1076L, sur_ensemble = 1076L, retenus_sous_date = 593L,
                     determines_sous_date = 121L, contraires = 0L, nature_sur_ensemble = 593L, inconnus = 888L, inconnus_sans_pertinence = 0L,
                     retenus = 2024L, natures_inconnues = 423L, types_inconnus = 365L, motifs_inconnus = 365L, dates_inconnues = 343L)))
# (C-G3-7) défaut corrigé : nature de SI2 refusée pour sa valeur (« xyz », hors_domaine ; absente,
# manquant_obligatoire), rechute EV7 (2024-05-01) avant la reprise : verdict « nature
# arret_travail » ET « premier échec » inconnu (EV7 premier échec certain sous un arrêt de travail),
# seule la nature pertinente (cellule de SI2), cause = motif du refus ; D12 s'exécute (mode
# kleene), EV7 écartée. Mesure « avant » sur d25887a : nature lue brute, SI2 hors de la
# population, EV7 faux, sans index (appel direct) ; bilan : D12 bloquée, même ligne de
# controles_non_executes, aucun constat. Sans échec possible (base_ref), la nature refusée ne
# change rien : aucune ligne écartée
d12_nature <- function(b) {
  vue <- ns$vue_a_date(b, A, ns$lire_declarations(s34(1000), d), ns$.lire_conventions(cv34))
  v <- ns$.verdict_d12(vue$ctx)
  ip <- attr(v, "index_pertinent")
  list(as.vector(v), lapply(ip, function(x) unlist(x)), if (anyNA(v)) ns$.cause_nd(vue$ctx, ip, which(is.na(v)), "D12", "evenements"),
       ne34(vue$bilan, "D12"), co34(vue$bilan, "D12"))
}
b_nat <- un34(base_ref, "rechute", "2024-05-01")
verifier_egal("D12, #105, G3a, C-G3-7 : nature de SI2 refusée (xyz ; absente) sous une rechute EV7 premier échec : EV7 inconnu, index_pertinent sinistres.nature_sinistre (SI2) seul, cause hors_domaine ; manquant_obligatoire ; D12 exécutée, EV7 écartée ; sans échec possible, rien",
              list(d12_nature(within(b_nat, sinistres$nature_sinistre[2L] <- "xyz")),
                   d12_nature(within(b_nat, sinistres$nature_sinistre[2L] <- NA))[c(1L, 3L, 4L)],
                   d12_nature(within(base_ref, sinistres$nature_sinistre[2L] <- "xyz"))[c(1L, 2L, 4L, 5L)]),
              list(list(c(rep(FALSE, 6L), NA), list(evenements = NULL, sinistres.nature_sinistre = 2L), "hors_domaine",
                        "evenements type_evenement hors_domaine", character(0)),
                   list(c(rep(FALSE, 6L), NA), "manquant_obligatoire", "evenements type_evenement manquant_obligatoire"),
                   list(rep(FALSE, 6L), list(), character(0), character(0))))
# démasquage : SI3 arret_travail (nature connue), rechute EV8 premier échec certain, à côté de SI2
# de nature refusée : EV8 détectée, EV7 écartée (hors_domaine) ; avant (d25887a) : D12 bloquée,
# EV8 non détectée ; à A0 et à A
b_nat3 <- within(b_nat, sinistres$nature_sinistre[2L] <- "xyz")
b_nat3$sinistres <- rbind(b_nat3$sinistres, transform(b_nat3$sinistres[2L, ], id_sinistre = "SI3", nature_sinistre = "arret_travail"))
b_nat3 <- ev34(b_nat3, id_evenement = "EV8", id_sinistre = "SI3", type_evenement = "rechute", date_effet = D("2024-05-01"),
               date_saisie = D("2024-05-02"))
verifier_egal("D12, #105, G3a : démasquage : SI3 arret_travail, rechute EV8 premier échec, à côté de SI2 de nature refusée : EV8 détectée (S et X), EV7 écartée (hors_domaine), à A0 et à A",
              lapply(list(A0, A), function(a) { r <- controler_base(b_nat3, a, s34(1000), cv34); list(ne34(r, "D12"), co34(r, "D12")) }),
              rep(list(list("evenements type_evenement hors_domaine", rep("evenements exacte EV8", 2L))), 2L))
# (C-G3-5) invariance à l'ordre des lignes : base du démasquage, avec un type refusé (EV1) et une
# date d'effet refusée (EV3) en plus ; bilan identique après inversion des lignes de chaque table et
# après une permutation tirée (graine 131), à A0 et à A
b_nat4 <- within(b_nat3, { evenements$type_evenement[1L] <- "xyz"; evenements$date_effet[3L] <- D("1850-01-01") })
verifier_egal("D12, #105, G3a, C-G3-5 : nature, type et date refusés : bilan identique après inversion et après une permutation tirée (graine 131), à A0 et à A",
              lapply(list(A0, A), function(a) {
                f <- function(x) controler_base(x, a, s34(1000), cv34)
                r <- f(b_nat4)
                c(inversion = identical(f(inverser_lignes(b_nat4)), r), permutation = identical(f(melanger_lignes(b_nat4, 131L)), r))
              }),
              rep(list(c(inversion = TRUE, permutation = TRUE)), 2L))
# (C-G3-6) invariance à la valeur brute, colonnes lues par D12 sur la base du démasquage : nature de
# SI2, type de EV7 (zz1, zz2), motif de la sortie EV3 (zz1, zz2), date d'effet de EV7 (1850-01-01,
# 2090-01-01) : constats, lignes non exécutées, déclarations requises, visibilité non déterminée et
# refus identiques sous les deux valeurs, à A0 et à A (à A0, la date refusée rend aussi EV7 de
# visibilité non déterminée, D02c)
inv_d12 <- function(modifier, valeurs) vapply(list(A0, A), function(a) {
  rs <- lapply(valeurs, function(x) cb(modifier(b_nat3, x), a, s34(1000), cv34))
  extraire <- function(r) list(r$controles, r$controles_non_executes, r$declarations_requises, r$vue$visibilite_non_determinee, r$refus_tables)
  identical(extraire(rs[[1L]]), extraire(rs[[2L]]))
}, NA)
verifier_egal("D12, #105, G3a, C-G3-6 : invariance à la valeur brute (nature de SI2, type de EV7, motif de EV3, date d'effet de EV7), à A0 et à A",
              list(inv_d12(function(b, x) { b$sinistres$nature_sinistre[2L] <- x; b }, list("zz1", "zz2")),
                   inv_d12(function(b, x) { b$evenements$type_evenement[7L] <- x; b }, list("zz1", "zz2")),
                   inv_d12(function(b, x) { b$evenements$motif[3L] <- x; b }, list("zz1", "zz2")),
                   inv_d12(function(b, x) { b$evenements$date_effet[7L] <- x; b }, list(D("1850-01-01"), D("2090-01-01")))),
              rep(list(c(TRUE, TRUE)), 4L))
# (C-G3-6, cas discriminant ; réserve M-2 de l'audit de G3a, levée en G3b) : les valeurs zz1 et zz2
# ci-dessus ne distinguent pas une lecture brute de la nature (toutes deux hors de arret_travail). Refus
# injecté dans ctx$refus_valeur (nature de SI2, hors_domaine) sous les valeurs brutes arret_travail et
# deces (base b_nat, rechute EV7 premier échec sous un arrêt de travail), à A : verdict et
# index_pertinent de .verdict_d12() identiques (EV7 inconnu) ; témoin, une copie de .verdict_d12() qui
# lit la nature brute (mutant « nature lue brute », .inconnu() aveugle sur la nature) : verdicts
# différents (EV7 vrai sous arret_travail, faux sous deces), le mutant est détecté
d12_brut_g3b <- function(f, nature) {
  vue <- ns$vue_a_date(within(b_nat, sinistres$nature_sinistre[2L] <- nature), A, ns$lire_declarations(s34(1000), d),
                       ns$.lire_conventions(cv34))
  ctx <- vue$ctx
  ctx$refus_valeur$sinistres$nature_sinistre <- list(list(code = "hors_domaine", lignes = 2L))
  v <- f(ctx)
  list(as.vector(v), attr(v, "index_pertinent"))
}
mutant_d12_g3b <- local({
  env <- new.env(parent = ns)
  env$.inconnu <- function(ctx, table, colonne) {
    if (table == "sinistres" && colonne == "nature_sinistre") rep(FALSE, NROW(ctx$base$sinistres)) else ns$.inconnu(ctx, table, colonne)
  }
  f <- ns$.verdict_d12
  environment(f) <- env
  f
})
verifier_egal("D12, #105, G3a, C-G3-6, cas discriminant (M-2) : nature de SI2 refusée par injection sous les valeurs brutes arret_travail et deces : verdict et index_pertinent identiques (EV7 inconnu) ; mutant « nature lue brute » : différents (EV7 vrai, puis faux)",
              list(identical(d12_brut_g3b(ns$.verdict_d12, "arret_travail"), d12_brut_g3b(ns$.verdict_d12, "deces")),
                   d12_brut_g3b(ns$.verdict_d12, "deces")[[1L]][7L],
                   vapply(c("arret_travail", "deces"), function(x) d12_brut_g3b(mutant_d12_g3b, x)[[1L]][7L], NA, USE.NAMES = FALSE)),
              list(TRUE, NA, c(TRUE, FALSE)))

# --- D14 : dossier double effet non ouvert (§ 8.9 ; C14-1 à C14-5) ; GS6 double_effet (CT1,
# ensemble), conjoint ME2 rattaché à SI1, enfant ME1 (né le 2010-03-01, 14 ans à la survenance)
r <- controler_base(d14_34(), A, s34(1000), cv34)
verifier_egal("D14, C14-1 : SI1 instruit, GS6 double_effet en vigueur pour le (contrat, collège) de DO1, conjoint ME2 (marie), enfant ME1 sous sa limite (18 ans), aucun dossier double_effet : détecté (sinistres, colonne NA, exacte), hypothèse ou signalement attendu par référentiel",
              list(co34(r, "D14"), ligne(r$controles, "D14")$colonne, rq34(r, "D14")),
              list("sinistres exacte SI1", NA_character_, requises_hs))
verifier_egal("D14, C14-2 : enfant ME1 de 34 ans ; conjoint concubin hors conjoint_vise marie ; GS6 d'effet postérieur à la survenance ; dossier double_effet DO5 ouvert ; conjoint décédé avant la survenance : non ; concubin sous marie_pacs_concubin ; enfant à naître ME3 (ME1 de 34 ans) : détectés",
              list(co34(controler_base(within(d14_34(), famille$date_naissance[1L] <- D("1990-01-01")), A, s34(1000), cv34), "D14"),
                   co34(controler_base(d14_34(lien = "concubin"), A, s34(1000), cv34), "D14"),
                   co34(controler_base(d14_34(effet = "2025-06-01"), A, s34(1000), cv34), "D14"),
                   co34(controler_base(within(d14_34(), dossiers <- rbind(dossiers, tab("dossiers", id_dossier = "DO5", id_sinistre = "SI1",
                     id_garantie_souscrite = "GS6", date_ouverture = D("2025-02-02")))), A, s34(1000), cv34), "D14"),
                   co34(controler_base(within(d14_34(), famille$date_deces[2L] <- D("2024-12-01")), A, s34(1000), cv34), "D14"),
                   co34(controler_base(d14_34("marie_pacs_concubin", "concubin"), A, s34(1000), cv34), "D14"),
                   co34(controler_base(within(d14_34(), { famille$date_naissance[1L] <- D("1990-01-01")
                     famille <- rbind(famille, tab("famille", id_membre = "ME3", id_assure = "AS1", lien = "enfant", sexe = "F", id_sinistre = "SI1",
                                                   situation = "a_naitre", date_saisie = D("2025-02-01"))) }), A, s34(1000), cv34), "D14")),
              list(character(0), character(0), character(0), character(0), character(0), "sinistres exacte SI1", "sinistres exacte SI1"))
verifier_egal("D14, C14-3 : arrêté du 2025-01-31, SI1 saisi mais non instruit (instruction du 2025-02-01) : non",
              co34(controler_base(d14_34(), D("2025-01-31"), s34(1000), cv34), "D14"), character(0))
sans_la34 <- list(age = "revolu")
r <- controler_base(d14_34(), A, s34(1000), sans_la34)
verifier_egal("D14, C14-4 : sans conventions$limite_age, ligne candidate (SI1) : non exécuté (sinistres, colonne NA, declaration_absente), conventions limite_age$regle et limite_age$age requises (motif D14) ; sans candidat (base de référence sans double_effet ; conjoint concubin hors conjoint_vise) : ni ligne, ni exigence",
              list(ne34(r, "D14"), rq34(r, "D14"), ne34(controler_base(base_ref, A, s34(1000), sans_la34), "D14"),
                   rq34(controler_base(base_ref, A, s34(1000), sans_la34), "D14"),
                   ne34(controler_base(d14_34(lien = "concubin"), A, s34(1000), sans_la34), "D14")),
              list("sinistres NA declaration_absente", c("conventions limite_age$age revolu;millesime NA",
                                                         "conventions limite_age$regle atteinte;depassement NA"),
                   character(0), character(0), character(0)))
r <- controler_base(within(d14_34(), sinistres$date_survenance <- as.character(sinistres$date_survenance)), A, s34(1000), sans_la34)
verifier_egal("D14, C14-4 : sans conventions$limite_age, colonne lue illisible (sinistres.date_survenance en texte) : candidate (prudent), exigence ; la cause directe type_incompatible l'emporte sur declaration_absente (§ 3.1)",
              list(ne34(r, "D14"), length(rq34(r, "D14"))), list("sinistres NA type_incompatible", 2L))
r <- controler_base(d14_34(age_limite = NA), A, s34(1000), cv34)
verifier_egal("D14 : age_limite de GS6 absent, la limite de ME1 décide : non exécuté (sinistres, colonne NA, parametre_non_defini), aucune détection ; enfant à naître présent (la limite ne décide pas) : détecté, aucune ligne",
              list(ne34(r, "D14"), co34(r, "D14"),
                   ne34(controler_base(within(d14_34(age_limite = NA), famille <- rbind(famille, tab("famille", id_membre = "ME3", id_assure = "AS1",
                     lien = "enfant", sexe = "F", id_sinistre = "SI1", situation = "a_naitre", date_saisie = D("2025-02-01")))), A, s34(1000), cv34), "D14")),
              list("sinistres NA parametre_non_defini", character(0), character(0)))
nd14_34 <- within(d14_34(), famille$date_saisie[2L] <- D(NA))
verifier_egal("D14, C14-5 : conjoint ME2 sans date de saisie (A0) : SI1 écarté, cause (γ) declaration_absente (D03g) ; témoin ME2 saisi : détecté",
              list(co34(controler_base(nd14_34, A0, s34(1000), cv34), "D14"), ne34(controler_base(nd14_34, A0, s34(1000), cv34), "D14"),
                   co34(controler_base(within(nd14_34, famille$date_saisie[2L] <- D("2025-02-01")), A0, s34(1000), cv34), "D14")),
              list(character(0), "sinistres NA declaration_absente", "sinistres exacte SI1"))
# sans conventions$limite_age, ligne candidate seulement si le verdict diffère selon que chaque
# enfant né compte comme sous sa limite ou qu'aucun ne compte (réserve R1 d'`actuary`) : ME1 de
# 34 ans et enfant à naître ME3 : le verdict ne dépend pas de la limite, D14 s'exécute (enfants à
# naître seuls) : détecté, sans exigence ni declaration_absente ; C14-4 inchangé (ci-dessus)
an14_34 <- within(d14_34(), { famille$date_naissance[1L] <- D("1990-01-01")
  famille <- rbind(famille, tab("famille", id_membre = "ME3", id_assure = "AS1", lien = "enfant", sexe = "F", id_sinistre = "SI1",
                                situation = "a_naitre", date_saisie = D("2025-02-01"))) })
r <- controler_base(an14_34, A, s34(1000), sans_la34)
verifier_egal("D14 (réserve R1 d'`actuary`) : sans conventions$limite_age, enfant à naître ME3 seul décisif (ME1 de 34 ans) : aucune ligne candidate, D14 exécuté sans convention : détecté (sinistres exacte SI1), aucune exigence de conventions, aucune ligne declaration_absente",
              list(co34(r, "D14"), rq34(r, "D14")[grepl("^conventions", rq34(r, "D14"))], ne34(r, "D14")),
              list("sinistres exacte SI1", character(0), character(0)))
# enfant né sans date de naissance (D03a) : compté possible ; s'il décide, SI1 écarté de D14 et
# (D14, sinistres, NA) age_non_defini (décision du mainteneur du 13 novembre 2026) ; témoins :
# enfant à naître ME3 présent (l'âge ne décide pas) : détecté ; conjoint hors conjoint_vise : ni
# détection, ni ligne
sd14_34 <- within(d14_34(), famille$date_naissance[1L] <- D(NA))
r <- controler_base(sd14_34, A, s34(1000), cv34)
verifier_egal("D14 : enfant né ME1 sans date de naissance (D03a), seul enfant : SI1 écarté, (D14, sinistres, NA) age_non_defini, aucune détection ; avec un enfant à naître : détecté, aucune ligne ; conjoint concubin hors conjoint_vise : ni détection ni ligne",
              list(co34(r, "D14"), ne34(r, "D14"),
                   co34(controler_base(within(an14_34, famille$date_naissance[1L] <- D(NA)), A, s34(1000), cv34), "D14"),
                   ne34(controler_base(within(an14_34, famille$date_naissance[1L] <- D(NA)), A, s34(1000), cv34), "D14"),
                   co34(controler_base(within(d14_34(lien = "concubin"), famille$date_naissance[1L] <- D(NA)), A, s34(1000), cv34), "D14"),
                   ne34(controler_base(within(d14_34(lien = "concubin"), famille$date_naissance[1L] <- D(NA)), A, s34(1000), cv34), "D14")),
              list(character(0), "sinistres NA age_non_defini", "sinistres exacte SI1", character(0), character(0), character(0)))
# enfant posthume (né après la survenance) : à naître à la survenance, quelle que soit sa situation,
# sans borne de délai (décision du mainteneur du 13/11/2026) ; témoin, enfant né le jour de la
# survenance : règle d'âge habituelle (âge 0, sous sa limite : détecté ; sans conventions$limite_age,
# enfant né : ligne candidate, declaration_absente)
post14_34 <- function(naissance) within(d14_34(), { famille$date_naissance[1L] <- D(naissance); famille$situation[1L] <- "autre" })
verifier_egal("D14 : enfant ME1 né le lendemain de la survenance (situation autre), conjoint visé : détecté, sous la convention et sans elle ; témoin né le jour de la survenance : détecté (âge 0) sous la convention, ligne candidate sans elle (declaration_absente)",
              list(co34(controler_base(post14_34("2025-01-11"), A, s34(1000), cv34), "D14"),
                   co34(controler_base(post14_34("2025-01-11"), A, s34(1000), sans_la34), "D14"),
                   ne34(controler_base(post14_34("2025-01-11"), A, s34(1000), sans_la34), "D14"),
                   co34(controler_base(post14_34("2025-01-10"), A, s34(1000), cv34), "D14"),
                   co34(controler_base(post14_34("2025-01-10"), A, s34(1000), sans_la34), "D14"),
                   ne34(controler_base(post14_34("2025-01-10"), A, s34(1000), sans_la34), "D14")),
              list("sinistres exacte SI1", "sinistres exacte SI1", character(0), "sinistres exacte SI1", character(0),
                   "sinistres NA declaration_absente"))
r <- controler_base(d14_34(), A, c(s34(1000), list(hypotheses = hy34("D14", "regle"))), cv34)
verifier_egal("D14 : hypothèse déclarée par référentiel : placée (hypotheses_defaut, constat sur sinistres), aucune attente",
              list(paste(ligne(r$hypotheses_defaut, "D14", champ = "motif")$referentiel, ligne(r$hypotheses_defaut, "D14", champ = "motif")$nombre),
                   rq34(r, "D14")),
              list(paste(ns$REFERENTIELS, 1L), character(0)))

# --- fausses alarmes sur les bases propres (constat partiel, comme C07b-6 ; la puissance est
# renvoyée à #117) : détections de D10 (e), D10 (f), D11, D12 et D14 aux arrêtés des dix couples,
# sous leurs plans de référence ; seule V2 détecte D12 (SI0181, EV00429 ; artefact de la vue
# assumé, § 8.8), deux constats (S et X)
fa34b <- vapply(match(COUPLES_DECES, COUPLES_REFERENCE$couple), function(i) {
  e <- entrees_couple(i)
  r <- controler_base(e$base, as.Date(COUPLES_REFERENCE$arrete[i]), e$plan$donnees, e$plan$conventions)
  x <- ligne(r$controles, c("D10e", "D10f", "D11a", "D12", "D14"))
  if (nrow(x) == 0L) "" else paste(unique(paste(x$code, x$identifiants)), nrow(x))
}, "")
verifier_egal("fausses alarmes (constat partiel) : D10 (e), D10 (f), D11, D12, D14 ne détectent rien sur les bases des dix couples, à leurs arrêtés et sous leurs plans de référence, hors D12 sur V2 (EV00429)",
              fa34b, c(rep("", 9L), "D12 EV00429 2"))

# --- batterie de substitution (W9) sur les bases du lot à éléments non déterminés, dont la base du
# sous-cas du maintien (maint_nd34, sortie non déterminée ; depuis #81, plus de ligne non_lisible)
w9_34b <- list(list(nd10f34, A0, s34(1000), cv34), list(nd11_34, A0, s34(1000), cv34), list(nd12_34, A0, s34(1000), cv34),
               list(nd14_34, A0, s34(1000), cv34), list(maint_nd34, A0, s34(1000), cv34))
verifier("W9 (#34, second lot) : batterie de substitution des règles V sur les bases à éléments non déterminés de D10 (f), D11, D12 et D14 (second décès, affiliation, sortie, membre)",
         all(vapply(w9_34b, function(k) batterie_c40(k[[1L]], k[[2L]], k[[3L]], k[[4L]]), NA)))

verifier_causes("donnees_trois_valeurs.R")
