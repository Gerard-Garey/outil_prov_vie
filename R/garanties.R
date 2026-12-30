# Module `garanties` (ADR 0010, points 1 et 16 ; spécification de B2,
# docs/specifications/b2-capital-deces-v1.md, § 4.1) : lecture et validation du catalogue
# des configurations de garanties (inst/extdata/garanties/). Une configuration est une
# donnée, jamais une fonction : aucun nom de fonction n'est lu dans un CSV.
# N'appelle que les modules `dictionnaire` et `outils` (graphe du point 1). Ne parle pas
# (point 12). Code ASCII hors commentaires (M112).
# Convention de ce fichier : une fonction dont le nom commence par un point est un
# auxiliaire du module ; la concordance documentation <-> code ne recense que les autres.

# --- Constantes ------------------------------------------------------------------

# Fichiers du catalogue et leurs colonnes, dans cet ordre (ADR 0010, point 16 ;
# lectures.csv : spécification de B2, § 4.1, annotation du point 16).
COLONNES_CATALOGUE <- list(
  garanties.csv = c("code_garantie", "famille_garanties", "jalon"),
  etats.csv = c("etat", "individu", "absorbant", "description"),
  transitions.csv = c("depuis", "vers", "usage", "pas", "axes", "decomposition", "usage_part"),
  flux.csv = c("code_garantie", "flux", "type_flux", "etat_payeur", "parametres"),
  usages_tables.csv = c("code_garantie", "usage", "nature", "axes", "absence_admise"),
  postes.csv = c("code_garantie", "poste", "famille", "unite", "composantes", "regle_combinaison",
                 "provision_comptes_sociaux", "meilleure_estimation", "methodes", "temoins"),
  liens.csv = c("garantie", "garantie_liee", "lien"),
  lectures.csv = c("code_garantie", "poste", "composante", "table", "colonne")
)

# Listes fermées du catalogue. Types de flux de B2 (A2 du recensement ; spécification de B2,
# § 4.1) : la liste s'étend avec la branche qui implémente un nouveau type ; rente_periodique :
# arrérage d'une rente (ADR 0014, point 12 ; spécification de B4, § B.1).
TYPES_FLUX <- c("capital_unique", "prime_periodique", "frais", "rente_periodique")
# Méthodes et témoins implémentés ou implémentés dans la branche (une ligne de méthode non
# implémentée n'est jamais au catalogue, spécification de B2, § 4.1) ; champs d'un poste à
# champs (préfixe `champ:` de `methodes` et `temoins`, A1 du recensement). Méthodes des
# composantes du poste des tardifs (ADR 0013, point 17 ; spécification de B3b, § D.2) :
# chain_ladder_nombres (`triangle`), cout_moyen_capital et cout_moyen_capital_reglement
# (`engagement`). Méthodes des postes de rente en service (ADR 0014, points 2 et 22 ;
# spécification de B4, § B.1) : vap_rente (rentes_en_service) et termes_echus_non_payes
# (arrerages_echus). Méthodes du poste des rentes à constituer (ADR 0014, point 31 ;
# spécification de B4b, § 4.1) : vap_rente_reconstituee (champ famille_connue) et
# ouverture_ponderee (champ famille_inconnue), deux adaptateurs du noyau vap_rente(). Méthodes des
# composantes du poste des tardifs des rentes (spécification de B4c, § 5.1 ; #328) et du capital dû au
# second décès (spécification de B6b, § 7 et § 8.3 ; #446) :
# deces_tardifs_taux_ouverture (`triangle`) et vap_moyenne_ouverture (`engagement`). Méthode du
# poste des indemnités journalières en cours (spécification de B5, § 5.5 ; #345) :
# vap_indemnites_journalieres, adaptateur du noyau vap_rente(). Méthode du poste de la provision
# d'invalidité en attente (spécification de B5e, § 5.2 et § 5.3 ; QB5e-4 (a), M1294 ; #391) :
# passage_pondere, adaptateur du noyau vap_rente() (rentes fictives pondérées par la loi de passage).
# Méthodes du poste du maintien de la garantie décès pendant l'arrêt de travail (spécification de B5c,
# § 5 et § 10.3 ; #414) : maintien_deces_decompose et temporaire_deces_arret. Méthodes des postes du
# capital dû au second décès (spécification de B6, § 6.1 ; #430) : METHODES_DECES_CONJOINT ; de ses dossiers à
# ouvrir (spécification de B6b, § 8.3 ; #445) : METHODES_OUVERTURE_CONJOINT.
METHODES_CATALOGUE <- c("capital_dossier", "capital_dossier_reglement", "capital_revalorise",
                        "capital_revalorise_reglement", "prospective_prime_pure",
                        "prospective_prime_declaree", "prorata_cotisation", "retrospective",
                        "chain_ladder_nombres", "cout_moyen_capital", "cout_moyen_capital_reglement",
                        "vap_rente", "termes_echus_non_payes", "vap_rente_reconstituee", "ouverture_ponderee",
                        "deces_tardifs_taux_ouverture", "vap_moyenne_ouverture", "vap_indemnites_journalieres",
                        "passage_pondere", "maintien_deces_decompose", "temporaire_deces_arret",
                        "temporaire_deces_conjoint", "deces_conjoint_non_connus",
                        "temporaire_deces_conjoint_a_ouvrir", "ouverture_ponderee_conjoint", "seconds_deces_a_ouvrir")
# Méthodes dont les postes restituent la ligne d'indicateur ANC_143_12 (spécification de B5,
# § 3.1, QB5a-3 (a) ; #348 ; nom et module : décision du mainteneur du 11 décembre 2026) :
# liste unique, lue par `plan` ; sous comptes_sociaux, une méthode déclarée de la liste exige
# tables$serie_tme et son entrée fin_fenetre_143_12 ; lue aussi par `engagement` (restitution de
# la ligne, ADR 0007, complément du 11 décembre 2026). vap_indemnites_journalieres seule en B5a ;
# passage_pondere (spécification de B5e, § 5.3 et § 5.10 : 143-12, éléments du calcul, 2., vise le
# taux des provisions de 143-12, rentes en attente comprises ; #391).
METHODES_ANC_143_12 <- c("vap_indemnites_journalieres", "passage_pondere")
# Méthodes qui lisent la part d'une cause donnée par un usage (colonne `usage_part` de
# transitions.csv ; spécification de B5e, § 4.3 ; QB5e-3 (a), M1293 ; ADR 0014, point 19, annotation
# du 10 décembre 2026) : liste unique, lue par `plan` (exigence de la table de l'usage de part et de
# son entrée convention_cohorte) et par l'orchestration (usages exigés, appel du contrôle passage <=
# maintien et poste de restitution de ses lignes). passage_pondere : méthode de #391 (rang 4a), lue
# aussi par `engagement`. maintien_deces_decompose (spécification de B5c, § 9.3 ; M1389 ; #414) : seule
# des deux méthodes de METHODES_MAINTIEN_DECES qui lise les lois de l'arrêt et la part de passage ; les
# parts d'un poste se lisent par parts_lues(), non par la garantie du poste seule.
METHODES_PART <- c("passage_pondere", "maintien_deces_decompose")
# Méthodes du maintien de la garantie décès pendant l'arrêt de travail (spécification de B5c, § 10.1
# et § 10.2 ; QB5c-6 (a), M1384 ; ADR 0014, points 13 et 19, annotation du 22 décembre 2026 ; #413) :
# liste unique, lue par `plan` (exigence de tables$mortalite_arret_travail et de son nœud
# surmortalite) et par l'orchestration (usage lu, garanties liées par le lien
# maintien_garantie_deces), par `engagement` (branche) et par provision_poste().
METHODES_MAINTIEN_DECES <- c("maintien_deces_decompose", "temporaire_deces_arret")
# Méthodes du capital dû au décès du conjoint survivant (spécification de B6, § 5 et § 6 ; ADR 0014,
# points 13 et 31, annotation du 24 décembre 2026 ; #430) : liste unique, dans cet ordre, engagement en
# cours (poste qui porte les paramètres, les hypothèses et le taux des deux) puis seconds décès non connus.
# Lue par `plan` (exigences, écart d'âge propre à la garantie), par l'orchestration (usages lus) et par
# `engagement` (branche).
METHODES_DECES_CONJOINT <- c("temporaire_deces_conjoint", "deces_conjoint_non_connus")
# Méthodes des dossiers à ouvrir de la même garantie (spécification de B6b, § 8.3 ; M1447, M1449 ; #445) : premier
# poste, une par champ (famille connue, famille inconnue), puis poste des seconds décès. Codes propres, un seul poste
# par méthode (.poste_methode()) : ils désignent la population et le poids, la formule étant celle de
# METHODES_DECES_CONJOINT, dont le premier poste porte les autres paramètres, les hypothèses et le taux. Lue par
# `plan`, par l'orchestration (usages lus) et par `engagement` (branche).
METHODES_OUVERTURE_CONJOINT <- c(famille_connue = "temporaire_deces_conjoint_a_ouvrir", famille_inconnue = "ouverture_ponderee_conjoint",
                                 seconds_deces = "seconds_deces_a_ouvrir")
# Rattachement du poste de ces méthodes (paramètre `rattachement` du plan, sans défaut ; spécification
# de B5c, § 7.1 ; M82) : provision comptable restituée (provision_poste()), règle de taux
# (maintien_sous_anc_143_12()) et chargement lu ; aucune probabilité ni aucun capital n'en dépend.
# RATTACHEMENT_ANC_143_12 : celui qui relève, par analogie, de l'art. 143-12.
RATTACHEMENTS_MAINTIEN <- c("provision_mathematique_vie", "psap_arret_travail")
RATTACHEMENT_ANC_143_12 <- "psap_arret_travail"
# Usage de la mortalité déclarée des assurés en arrêt de travail, et son pas (spécification de B5c,
# § 5.2 et § 10.2 : pas annuel exigé). Usage de la mortalité du conjoint survivant dont le décès ouvre un
# capital (spécification de B6, § 5.5 ; #430) : propre à ce capital, la prudence d'une table de rente
# viagère jouant en sens inverse. Sans point ; non exportées.
USAGE_MORTALITE_ARRET <- "mortalite_arret_travail"
USAGE_MORTALITE_CONJOINT <- "mortalite_conjoint_capital"
# Pas des usages qu'aucune transition de transitions.csv ne porte (ADR 0014, point 13, annotations des 22
# et 24 décembre 2026) : le pas, que les autres usages lisent sur leurs transitions, est déclaré ici, une
# seule liste (nom : usage), transmis par l'orchestration à resoudre_tables(), seul contrôle d'admission
# par le pas. Sans point ; non exportée.
PAS_USAGES_SANS_TRANSITION <- c(mortalite_arret_travail = "an", mortalite_conjoint_capital = "an")
# Familles de garanties (garanties.csv, colonne famille_garanties) dont les rentes en service
# relèvent de la règle de taux de l'art. 143-12 du règlement ANC 2015-11 (spécification de B5b,
# § 5.2, point 5, QB5b-10 ; #377) : liste unique, lue par `plan` (exigence de tables$serie_tme et
# de son entrée fin_fenetre_143_12, taux_tarif refusé pour le poste vap_rente) et par
# `engagement` (ligne ANC_143_12 à la place des lignes tarif_vie et A132_1 du poste vap_rente,
# taux du tarif non lu). Limite déclarée : les deux exclusions du dernier alinéa de 143-12 (« Ces
# dispositions ne s'appliquent pas aux prestations issues de contrats d'assurance de groupe
# souscrits par un établissement de crédit, ayant pour objet la garantie du remboursement d'un
# emprunt, ni à celles issues de contrats d'assurance couvrant des risques visés au 3° du premier
# alinéa de l'article L.310-1 du code des assurances. » ; JO n° 302 du 30/12/2015, texte 139, lu à
# l'image le 17/12/2026, lettre non modifiée depuis et identique au recueil ANC « Secteur de
# l'assurance » 2025, consolidation, lu le 15/12/2026 ; #385, #395) ne sont pas des règles du code
# (erratum 0.1.1, M1259).
FAMILLES_ANC_143_12 <- "arret_travail"
# Champs d'un poste à champs : individuel et collectif (P3), famille_connue et famille_inconnue
# (rentes à constituer, spécification de B4b, § 4.1 : les deux méthodes se partagent la population).
CHAMPS_POSTE <- c("individuel", "collectif", "famille_connue", "famille_inconnue")
# Usage commun du plan, connu de `plan` et de `tables` sans ligne de catalogue (recensement,
# § 8.4) : réservé, il ne peut pas être un usage du catalogue.
USAGE_SERIE_TME <- "serie_tme"
.JALONS <- c("v1", "v2", "v3")
.INDIVIDUS <- c("assure", "beneficiaire")
.PAS <- c("an", "mois")
.AXES_TRANSITION <- c("age", "age_anciennete", "generation")
.NATURES_TABLE <- c("mortalite", "maintien", "passage", "incidence", "taux")
# Natures admises d'un usage de part (colonne `usage_part` de transitions.csv ; spécification de
# B5e, § 4.2, contrôle 2) : liste fermée.
.NATURES_PART <- "passage"
.AXES_TABLE <- c("age", "anciennete", "generation", "date", "maturite")
.FAMILLES_POSTE <- c("engagement", "triangle", "risque_en_cours", "projection", "regle_comptable",
                     "combinaison")
# Types d'unités de calcul qu'un poste valorise et restitue par segment (colonne `unite` de
# postes.csv ; spécification de B2, § 4.1, erratum v1.0.26 ; M843) : liste fermée, étendue par
# la branche qui valorise un type nouveau ; chaque type est l'élément de même nom de la sortie
# d'une famille.
.UNITES_POSTE <- c("dossiers", "contrats", "survenances")
# Poste combiné (ADR 0013, points 1, 5, 16 et 17 ; spécification de B3b, § D.2) : familles de
# calcul qu'une composante peut déclarer (colonne `composantes`, « nom:famille ») et règles de
# combinaison (colonne `regle_combinaison`) ; listes fermées, étendues par la branche qui
# implémente une famille de composante ou une règle. .FORMES_COMBINAISON : forme de chaque règle
# (familles des composantes, dans l'ordre), lieu unique, d'où se tire la liste des règles (#276,
# remarque m-b d'actuary au rang 1 de B4c) ; règle `produit` : un nombre (triangle) puis un coût
# (engagement).
.FAMILLES_COMPOSANTE <- c("triangle", "engagement")
.FORMES_COMBINAISON <- list(produit = c("triangle", "engagement"))
.REGLES_COMBINAISON <- names(.FORMES_COMBINAISON)
# Liens entre garanties (liens.csv) : ouverture_rente, nombre moyen de rentes ouvertes par décès
# couvert, déclaré au plan (section `liens`, spécification de B4b, § 4.3 ; Q-191 (a), M1127).
# LIEN_OUVERTURE_RENTE : seule constante du lien des taux d'ouverture (spécification de B4c,
# § 3.4 ; Q-201 (a), M1156), lue par lien_ouverture() et par la validation de la section
# `liens` du plan (.v_liens()). Sans point ; non exportée.
LIEN_OUVERTURE_RENTE <- "ouverture_rente"
# Paramètre de fin de charge d'une rente à plusieurs bénéficiaires (spécification de B4, § B.6 :
# âge limite de l'enfant) : seule constante, lue par garantie_plusieurs_beneficiaires() et, pour
# la valeur du paramètre, par l'adaptateur des rentes en service de `engagement`. Sans point ; non
# exportée.
PARAMETRE_FIN_CHARGE <- "age_limite"
# LIEN_PASSAGE : lien de la garantie dont un état payeur porte une part de passage vers la garantie
# qui sert la rente de l'état d'arrivée (liens.csv ; spécification de B5e, § 5.3 et § 5.5 ; QB5e-4
# (a), M1294) : seule constante du lien, lue par garantie_liee_passage() et par `engagement` (détail
# de la ligne garantie_liee_absente). Sans point ; non exportée.
LIEN_PASSAGE <- "passage"
# LIEN_MAINTIEN_DECES : lien de la garantie décès vers les garanties de l'arrêt de travail dont les
# états ouvrent son maintien (liens.csv ; spécification de B5c, § 10.1 ; ADR 0010, point 16,
# annotation du 22 décembre 2026) : seule constante du lien, lue par garanties_liees_maintien().
# Sans point ; non exportée.
LIEN_MAINTIEN_DECES <- "maintien_garantie_deces"
# LIEN_DOUBLE_EFFET : lien de la garantie dont le capital est dû au second décès vers celle dont le
# capital est repris (liens.csv ; spécification de B6, § 4 et § 6.1) : seule constante du lien, lue par
# garantie_capital_conjoint(), lien_ouverture(), effet_iad_conjoint(), chemin_iad_conjoint() et par la
# validation du plan. Sans point ; non exportée.
LIEN_DOUBLE_EFFET <- "double_effet"
.LIENS <- c(LIEN_MAINTIEN_DECES, LIEN_PASSAGE, LIEN_DOUBLE_EFFET, LIEN_OUVERTURE_RENTE)

# --- Lecture du catalogue ----------------------------------------------------------

# Rend le catalogue des garanties, lu et validé à chaque appel depuis
# inst/extdata/garanties/ du package installé : liste nommée `garanties`, `etats`,
# `transitions`, `flux`, `usages_tables`, `postes`, `liens`, `lectures` (un data.frame par
# CSV, colonnes de texte, sauf `etats$absorbant`, `usages_tables$absence_admise` (absence de loi
# admise au plan, ADR 0014, point 14 ; M1021) et `postes$meilleure_estimation`, logiques).
# Refus `catalogue_invalide` si la forme lue n'est pas celle attendue (colonnes, listes
# fermées, codes et colonnes du dictionnaire, références internes).
catalogue_garanties <- function() {
  .lire_catalogue(system.file("extdata", "garanties", package = "provie"), dictionnaire())
}

.refus_catalogue <- function(message, ...) {
  refuser(paste0("catalogue des garanties : ", message), "catalogue_invalide", module = "garanties", ...)
}

.eclater_catalogue <- function(x) if (identical(x, "")) character(0) else strsplit(x, ";", fixed = TRUE)[[1L]]

# Grammaire de la colonne `axes` de usages_tables.csv (formes admises d'un usage ; ADR 0014,
# point 15, annotation du rang 0 de B4r ; spécification de B4, § B.25) : formes séparées par
# « | », axes d'une forme séparés par « ; » ; chaque axe dans .AXES_TABLE, sans doublon, dans
# l'ordre de .AXES_TABLE ; au moins une forme ; formes distinctes. Rend "" si `x` est conforme,
# sinon la première règle enfreinte.
.raison_formes_axes <- function(x) {
  if (!nzchar(x)) return("aucune forme")
  if (grepl("^[|;]|[|;]$|[|;][|;]", x)) return("forme ou axe vide")
  formes <- strsplit(x, "|", fixed = TRUE)[[1L]]
  for (f in formes) {
    a <- strsplit(f, ";", fixed = TRUE)[[1L]]
    if (!all(a %in% .AXES_TABLE)) return(paste0("axe hors liste (", paste(.AXES_TABLE, collapse = ", "), ")"))
    if (anyDuplicated(a)) return("axe en double dans une forme")
    if (is.unsorted(match(a, .AXES_TABLE))) {
      return(paste0("axes d'une forme hors de l'ordre de la liste (", paste(.AXES_TABLE, collapse = ", "), ")"))
    }
  }
  if (anyDuplicated(formes)) return("forme en double")
  ""
}

# Lit et valide le catalogue du dossier donné (catalogue_garanties() lui passe celui du
# package ; les tests lui passent une copie altérée).
.lire_catalogue <- function(dossier, dico) {
  if (!is.character(dossier) || length(dossier) != 1L || is.na(dossier) || !nzchar(dossier) ||
      !dir.exists(dossier)) {
    .refus_catalogue("dossier inst/extdata/garanties introuvable")
  }
  lus <- lapply(names(COLONNES_CATALOGUE), function(f) .lire_csv_catalogue(file.path(dossier, f), f))
  names(lus) <- sub("\\.csv$", "", names(COLONNES_CATALOGUE))
  lus$etats$absorbant <- .logique_catalogue(lus$etats$absorbant, "etats.csv", "absorbant")
  lus$usages_tables$absence_admise <- .logique_catalogue(lus$usages_tables$absence_admise, "usages_tables.csv",
                                                         "absence_admise")
  lus$postes$meilleure_estimation <- .logique_catalogue(lus$postes$meilleure_estimation, "postes.csv",
                                                        "meilleure_estimation")
  .valider_catalogue(lus, dico)
  lus
}

.lire_csv_catalogue <- function(chemin, fichier) {
  if (!file.exists(chemin)) .refus_catalogue(paste0(fichier, " absent"))
  octets <- readBin(chemin, "raw", n = file.info(chemin)$size)
  texte <- rawToChar(octets)
  Encoding(texte) <- "UTF-8"
  if (!validUTF8(texte)) .refus_catalogue(paste0(fichier, " n'est pas en UTF-8"))
  df <- tryCatch(
    utils::read.csv(text = texte, colClasses = "character", na.strings = character(0),
                    encoding = "UTF-8", check.names = FALSE, stringsAsFactors = FALSE),
    error = function(e) .refus_catalogue(paste0(fichier, " illisible (", conditionMessage(e), ")")))
  if (!identical(names(df), COLONNES_CATALOGUE[[fichier]])) {
    .refus_catalogue(paste0("colonnes de ", fichier, " diff\u00e9rentes de celles attendues (",
                            paste(COLONNES_CATALOGUE[[fichier]], collapse = ", "), ")"))
  }
  df
}

.logique_catalogue <- function(x, fichier, colonne) {
  if (!all(x %in% c("TRUE", "FALSE"))) {
    .refus_catalogue(paste0(fichier, ", ", colonne, " : TRUE ou FALSE attendu"), colonne = colonne)
  }
  x == "TRUE"
}

# Validation du catalogue lu : listes fermées, codes du dictionnaire, références internes.
.valider_catalogue <- function(catalogue, dico) {
  jeton <- function(x) grepl("^[a-z][a-z0-9_]*$", x)
  exiger <- function(condition, message, ...) if (!all(condition)) .refus_catalogue(message, ...)
  codes_dico <- .eclater_catalogue(dico$colonnes$modalites[dico$colonnes$table == "garanties_souscrites" &
                                                             dico$colonnes$colonne == "code_garantie"])

  g <- catalogue$garanties
  exiger(g$code_garantie %in% codes_dico,
         paste0("garanties.csv : code de garantie inconnu du dictionnaire (",
                paste(setdiff(g$code_garantie, codes_dico), collapse = ", "), ")"), colonne = "code_garantie")
  exiger(!anyDuplicated(g$code_garantie), "garanties.csv : code de garantie en double")
  exiger(jeton(g$famille_garanties), "garanties.csv : famille_garanties mal form\u00e9e")
  exiger(g$jalon %in% .JALONS, "garanties.csv : jalon hors liste (v1, v2, v3)")
  garanties <- g$code_garantie

  e <- catalogue$etats
  exiger(jeton(e$etat) & !duplicated(e$etat), "etats.csv : \u00e9tat mal form\u00e9 ou en double")
  exiger(e$individu %in% .INDIVIDUS, "etats.csv : individu hors liste (assure, beneficiaire)")
  exiger(nzchar(e$description), "etats.csv : description vide")

  u <- catalogue$usages_tables
  exiger(u$code_garantie %in% garanties, "usages_tables.csv : garantie absente de garanties.csv")
  exiger(jeton(u$usage) & u$usage != USAGE_SERIE_TME,
         paste0("usages_tables.csv : usage mal form\u00e9 ou r\u00e9serv\u00e9 (", USAGE_SERIE_TME, ")"))
  exiger(!anyDuplicated(u[, c("code_garantie", "usage")]), "usages_tables.csv : usage en double")
  exiger(u$nature %in% .NATURES_TABLE,
         paste0("usages_tables.csv : nature hors liste (", paste(.NATURES_TABLE, collapse = ", "), ")"))
  # formes d'axes admises par usage (ADR 0014, point 15, annotation du rang 0 de B4r ; spécification
  # de B4, § B.25 ; M1103) : grammaire contrôlée ici, admission contrôlée par resoudre_tables()
  for (i in seq_len(nrow(u))) {
    raison <- .raison_formes_axes(u$axes[i])
    exiger(!nzchar(raison), paste0("usages_tables.csv : axes de l'usage ", u$usage[i], " (", u$axes[i], ") : ", raison),
           colonne = "axes")
  }

  tr <- catalogue$transitions
  exiger(tr$depuis %in% e$etat & tr$vers %in% e$etat, "transitions.csv : \u00e9tat absent de etats.csv")
  exiger(tr$usage %in% u$usage, "transitions.csv : usage absent de usages_tables.csv")
  exiger(tr$pas %in% .PAS, "transitions.csv : pas hors liste (an, mois)")
  exiger(tr$axes %in% .AXES_TRANSITION,
         paste0("transitions.csv : axes hors liste (", paste(.AXES_TRANSITION, collapse = ", "), ")"))
  exiger(!anyDuplicated(tr[, c("depuis", "vers")]), "transitions.csv : transition en double")
  # colonne usage_part (spécification de B5e, § 4.2 ; ADR 0014, point 19, annotation du 10 décembre
  # 2026) : vide, ou (1) un usage de usages_tables.csv, (2) dont toute ligne est d'une nature de
  # .NATURES_PART, (3) porté par une transition dont l'usage est porté par au moins deux transitions
  # depuis le même état (loi non décomposée), (4) qui n'est l'usage d'aucune transition, (5) porté par
  # une seule transition du catalogue (une loi de passage ne se rapporte qu'à une cohorte de
  # maintien ; Q-251 (a), décision du mainteneur du 17 décembre 2026)
  avec_part <- nzchar(tr$usage_part)
  part <- tr$usage_part[avec_part]
  exiger(part %in% u$usage, "transitions.csv : usage_part absent de usages_tables.csv", colonne = "usage_part")
  exiger(vapply(part, function(x) all(u$nature[u$usage == x] %in% .NATURES_PART), NA, USE.NAMES = FALSE),
         paste0("transitions.csv : nature de l'usage_part hors liste (", paste(.NATURES_PART, collapse = ", "), ")"),
         colonne = "usage_part")
  exiger(vapply(which(avec_part), function(i) sum(tr$depuis == tr$depuis[i] & tr$usage == tr$usage[i]) >= 2L, NA),
         paste0("transitions.csv : usage_part sur une transition dont l'usage n'est pas port\u00e9 par au moins deux ",
                "transitions depuis le m\u00eame \u00e9tat (loi non d\u00e9compos\u00e9e)"), colonne = "usage_part")
  exiger(!(part %in% tr$usage), "transitions.csv : usage_part aussi usage d'une transition", colonne = "usage_part")
  exiger(!anyDuplicated(part),
         paste0("transitions.csv : usage_part port\u00e9 par plusieurs transitions (",
                paste(unique(part[duplicated(part)]), collapse = ", "), ")"), colonne = "usage_part")

  f <- catalogue$flux
  exiger(f$code_garantie %in% garanties, "flux.csv : garantie absente de garanties.csv")
  exiger(jeton(f$flux) & !duplicated(f[, c("code_garantie", "flux")]), "flux.csv : flux mal form\u00e9 ou en double")
  exiger(f$type_flux %in% TYPES_FLUX,
         paste0("flux.csv : type de flux hors liste (", paste(TYPES_FLUX, collapse = ", "), ")"),
         colonne = "type_flux")
  # états payeurs d'un flux : un ou plusieurs états joints par « ; » (ADR 0014, point 12), chacun
  # dans etats.csv, sans élément vide ni en double
  exiger(vapply(f$etat_payeur, function(x) {
    ep <- .eclater_catalogue(x)
    length(ep) > 0L && !grepl("^;|;;|;$", x) && all(ep %in% e$etat) && !anyDuplicated(ep)
  }, NA, USE.NAMES = FALSE), "flux.csv : \u00e9tat payeur absent de etats.csv")
  for (i in seq_len(nrow(f))) {
    admis <- dico$parametres$parametre[dico$parametres$code_garantie %in% c(f$code_garantie[i], "toutes")]
    inconnus <- setdiff(.eclater_catalogue(f$parametres[i]), admis)
    exiger(length(inconnus) == 0L,
           paste0("flux.csv : param\u00e8tre(s) inconnu(s) du dictionnaire pour ", f$code_garantie[i], " (",
                  paste(inconnus, collapse = ", "), ")"), colonne = "parametres")
  }

  p <- catalogue$postes
  exiger(p$code_garantie %in% garanties, "postes.csv : garantie absente de garanties.csv")
  exiger(jeton(p$poste) & !duplicated(p[, c("code_garantie", "poste")]), "postes.csv : poste mal form\u00e9 ou en double")
  exiger(p$famille %in% .FAMILLES_POSTE,
         paste0("postes.csv : famille hors liste (", paste(.FAMILLES_POSTE, collapse = ", "), ")"))
  exiger(p$unite %in% .UNITES_POSTE,
         paste0("postes.csv : unit\u00e9 manquante ou hors liste (", paste(.UNITES_POSTE, collapse = ", "), ")"),
         colonne = "unite")
  exiger(jeton(p$provision_comptes_sociaux), "postes.csv : provision_comptes_sociaux mal form\u00e9e")
  exiger(p$famille != "combinaison" | (nzchar(p$composantes) & nzchar(p$regle_combinaison)),
         "postes.csv : un poste de la famille combinaison porte composantes et regle_combinaison")
  # poste combiné (ADR 0013, points 16 et 17) : un poste qui n'est pas combiné laisse les deux
  # colonnes vides ; règle dans sa liste fermée ; composantes « nom:famille » bien formées
  exiger(p$famille == "combinaison" | (!nzchar(p$composantes) & !nzchar(p$regle_combinaison)),
         "postes.csv : un poste qui n'est pas de la famille combinaison laisse composantes et regle_combinaison vides")
  exiger(p$famille != "combinaison" | p$regle_combinaison %in% .REGLES_COMBINAISON,
         paste0("postes.csv : regle_combinaison hors liste (", paste(.REGLES_COMBINAISON, collapse = ", "), ")"),
         colonne = "regle_combinaison")
  # composantes découpées une fois par poste, relues par le contrôle des lignes de lectures.csv
  noms_composantes <- vector("list", nrow(p))
  for (i in seq_len(nrow(p))) {
    noms <- composantes_catalogue(p$composantes[i], p$poste[i])$nom
    noms_composantes[[i]] <- noms
    methodes <- .entrees_methodes(p$methodes[i], p$poste[i], "methodes", noms)
    temoins <- .entrees_methodes(p$temoins[i], p$poste[i], "temoins", noms)
    exiger(length(methodes$methode) > 0L, paste0("postes.csv : poste ", p$poste[i], " sans m\u00e9thode"))
    if (length(noms) > 0L) {
      exiger(noms %in% methodes$champ,
             paste0("postes.csv : poste ", p$poste[i], " : composante sans m\u00e9thode (",
                    paste(setdiff(noms, methodes$champ), collapse = ", "), ")"))
    }
    exiger(!any(paste(temoins$champ, temoins$methode) %in% paste(methodes$champ, methodes$methode)),
           paste0("postes.csv : poste ", p$poste[i], " : une m\u00e9thode est \u00e0 la fois option et t\u00e9moin"))
    champs <- unique(c(methodes$champ, temoins$champ))
    exiger(all(champs == "") || all(champs != ""),
           paste0("postes.csv : poste ", p$poste[i], " : m\u00e9thodes avec et sans champ m\u00eal\u00e9es"))
  }
  .valider_postes_combines(p)

  l <- catalogue$liens
  exiger(l$garantie %in% garanties & l$garantie_liee %in% garanties, "liens.csv : garantie absente de garanties.csv")
  exiger(l$lien %in% .LIENS, paste0("liens.csv : lien hors liste (", paste(.LIENS, collapse = ", "), ")"))

  r <- catalogue$lectures
  exiger(paste(r$code_garantie, r$poste) %in% paste(p$code_garantie, p$poste),
         "lectures.csv : poste absent de postes.csv")
  cles <- paste(dico$colonnes$table, dico$colonnes$colonne, sep = ".")
  inconnues <- setdiff(paste(r$table, r$colonne, sep = "."), cles)
  exiger(length(inconnues) == 0L,
         paste0("lectures.csv : colonne(s) absente(s) du dictionnaire (", paste(inconnues, collapse = ", "), ")"),
         colonne = "colonne", identifiants = inconnues)
  exiger(!anyDuplicated(r), "lectures.csv : ligne en double")
  # composante d'une ligne (ADR 0013, point 21 ; M946) : vide pour un poste qui n'est pas
  # combiné, une composante déclarée du poste sinon
  poste_r <- match(paste(r$code_garantie, r$poste), paste(p$code_garantie, p$poste))
  admise <- vapply(seq_len(nrow(r)), function(j) {
    noms <- noms_composantes[[poste_r[j]]]
    if (length(noms) == 0L) identical(r$composante[j], "") else r$composante[j] %in% noms
  }, NA)
  exiger(admise, "lectures.csv : composante inconnue du poste (vide pour un poste qui n'est pas combin\u00e9)",
         colonne = "composante")
  exiger(paste(p$code_garantie, p$poste) %in% paste(r$code_garantie, r$poste),
         "lectures.csv : un poste de postes.csv n'a aucune colonne lue")
  invisible(NULL)
}

# Composantes d'un poste combiné (colonne `composantes` de postes.csv, « nom:famille » joints
# par « ; » ; ADR 0013, points 1 et 17) : data.frame (nom, famille), aucune ligne pour une
# colonne vide ; refus catalogue_invalide si un élément est mal formé, si un nom est en double ou
# est un champ de CHAMPS_POSTE, ou si une famille est hors de .FAMILLES_COMPOSANTE (ordre et
# nombre des composantes selon la règle : .valider_postes_combines(), #276). Seule
# implémentation du découpage de la colonne. Sans point : appelée aussi par
# `plan` et `calculer_provisions` ; non exportée.
composantes_catalogue <- function(x, poste) {
  el <- .eclater_catalogue(x)
  ok <- grepl("^[a-z][a-z0-9_]*:[a-z][a-z0-9_]*$", el)
  nom <- sub(":.*$", "", el)
  famille <- sub("^[^:]*:", "", el)
  if (!all(ok) || anyDuplicated(nom) || any(nom %in% CHAMPS_POSTE) || !all(famille %in% .FAMILLES_COMPOSANTE)) {
    .refus_catalogue(paste0("postes.csv, composantes du poste ", poste, " : nom:famille attendu, noms distincts hors des ",
                            "champs (", paste(CHAMPS_POSTE, collapse = ", "), "), famille parmi ",
                            paste(.FAMILLES_COMPOSANTE, collapse = ", ")), colonne = "composantes")
  }
  .table_colonnes(list(nom = nom, famille = famille))
}

# data.frame des colonnes `colonnes` (liste nommée de vecteurs sans noms, de même longueur) : le
# même objet que celui de data.frame(), sans ses conversions ni ses contrôles, qui dominaient le
# temps de validation du catalogue.
.table_colonnes <- function(colonnes) {
  class(colonnes) <- "data.frame"
  attr(colonnes, "row.names") <- .set_row_names(length(colonnes[[1L]]))
  colonnes
}

# Règles des postes combinés au catalogue (ADR 0013, points 1, 17 et 27 ; spécification de B4c, § 1
# et § 2) : lieu unique des contrôles qui portent sur la forme d'un poste combiné au-delà du
# découpage de composantes_catalogue(), appelé par .valider_catalogue() une fois les composantes, la
# règle et les méthodes de chaque poste validées. (1) Forme de la règle (#276) : composantes de
# familles .FORMES_COMBINAISON[[règle]], dans cet ordre (règle `produit` : exactement deux, triangle
# puis engagement ; l'orchestration lit le nombre en première position et le coût en seconde) ;
# sinon refus catalogue_invalide (colonne `composantes`) qui nomme le poste et la forme attendue.
# (2) Unicité (#266 ; M1155, M1168) : au plus un poste combiné par garantie, la clé des triangles
# restitués étant <garantie du poste lecteur>/<segmentation>/<segment>/<grandeur> (.triangles_lus()
# de `calculer_provisions`) ; la v1 n'a qu'une grandeur de triangle, et la règle « par garantie »
# vaut alors celle « par garantie et par grandeur » de M1155 (verrou : test de `garanties`, sur
# METHODES_TRIANGLE ; la grandeur n'est pas lue ici, `garanties` n'appelant pas `triangle`) ;
# sinon un seul refus catalogue_invalide (colonne `composantes`) qui nomme toutes les garanties en
# cause (dans l'ordre de leur deuxième occurrence dans postes.csv), chacune avec ses postes combinés
# (ordre de postes.csv) ; attendu "1" (postes combinés
# par garantie), reçu « garantie:nombre » par garantie en cause, joints par « ; ». `p` : postes.csv lu.
.valider_postes_combines <- function(p) {
  for (i in which(p$famille == "combinaison")) {
    comp <- composantes_catalogue(p$composantes[i], p$poste[i])
    attendu <- .FORMES_COMBINAISON[[p$regle_combinaison[i]]]
    if (is.null(attendu)) {
      stop("erreur interne de provie : r\u00e8gle de combinaison ", p$regle_combinaison[i], " sans forme",
           call. = FALSE)
    }
    if (!identical(comp$famille, attendu)) {
      .refus_catalogue(paste0("postes.csv, composantes du poste ", p$poste[i], " de la garantie ", p$code_garantie[i],
                              " : r\u00e8gle ", p$regle_combinaison[i], " : exactement ", length(attendu),
                              " composantes, de familles ", paste(attendu, collapse = " puis "),
                              " dans cet ordre (", paste0("<nom>:", attendu, collapse = ";"), ") ; lu : ",
                              p$composantes[i]),
                       colonne = "composantes", attendu = paste(attendu, collapse = ";"),
                       recu = paste(comp$famille, collapse = ";"))
    }
  }
  combines <- p[p$famille == "combinaison", , drop = FALSE]
  doublons <- unique(combines$code_garantie[duplicated(combines$code_garantie)])
  if (length(doublons) > 0L) {
    en_cause <- lapply(doublons, function(g) combines$poste[combines$code_garantie == g])
    .refus_catalogue(paste0("postes.csv, composantes de postes combin\u00e9s d'une m\u00eame garantie : ",
                            paste0("garantie ", doublons, " (", vapply(en_cause, paste, "", collapse = ", "), ")",
                                   collapse = " ; "),
                            " ; au plus un poste combin\u00e9 par garantie : ",
                            "la cl\u00e9 des triangles restitu\u00e9s est <garantie>/<segmentation>/<segment>/<grandeur> ",
                            "et la v1 n'a qu'une grandeur (ADR 0013, point 27 ; M1155 ; M1168)"),
                     colonne = "composantes", attendu = "1",
                     recu = paste0(doublons, ":", lengths(en_cause), collapse = ";"))
  }
  invisible(NULL)
}

# Méthodes ou témoins d'un poste (`methodes` ou `temoins` de postes.csv) : data.frame
# (champ, methode), champ "" sans préfixe ; refus si un préfixe ou une méthode est inconnu.
# `composantes` : colonne `composantes` du poste (ADR 0013, point 16) ; vide, le préfixe est un
# champ de CHAMPS_POSTE ou absent ; renseignée (poste combiné), toute entrée est préfixée par
# une composante déclarée, et la colonne `champ` rendue porte la composante (un poste combiné à
# champs n'est pas admis). Sans point : appelée aussi par `plan` (ADR 0010, quatrième série,
# (c)), non exportée.
methodes_poste <- function(x, poste, colonne, composantes) {
  .table_colonnes(.entrees_methodes(x, poste, colonne, composantes_catalogue(composantes, poste)$nom))
}

# Découpage et contrôles de methodes_poste(), les composantes du poste déjà découpées (`noms`,
# leurs noms) : list(champ, methode). Seule implémentation, aussi lue par .valider_catalogue().
.entrees_methodes <- function(x, poste, colonne, noms) {
  entrees <- .eclater_catalogue(x)
  champ <- sub(":.*$", "", entrees)
  champ[!grepl(":", entrees, fixed = TRUE)] <- ""
  methode <- sub("^[^:]*:", "", entrees)
  admis <- if (length(noms) > 0L) noms else c("", CHAMPS_POSTE)
  if (!all(champ %in% admis)) {
    .refus_catalogue(paste0("postes.csv, ", colonne, " du poste ", poste,
                            if (length(noms) > 0L) " : pr\u00e9fixe hors des composantes du poste (" else " : champ inconnu (",
                            paste(setdiff(champ, admis), collapse = ", "), ")"), colonne = colonne)
  }
  if (!all(methode %in% METHODES_CATALOGUE)) {
    .refus_catalogue(paste0("postes.csv, ", colonne, " du poste ", poste, " : m\u00e9thode inconnue (",
                            paste(setdiff(methode, METHODES_CATALOGUE), collapse = ", "), ")"), colonne = colonne)
  }
  if (anyDuplicated(entrees)) {
    .refus_catalogue(paste0("postes.csv, ", colonne, " du poste ", poste, " : m\u00e9thode en double"), colonne = colonne)
  }
  list(champ = champ, methode = methode)
}

# --- Taux d'ouverture (spécification de B4c, § 3.4 ; Q-201 (a), M1156) ---------------------

# Lien d'ouverture de la garantie `garantie` : seule lecture de ce qu'un décès couvert ouvre, commune aux rentes
# (spécification de B4b, § 4.3 ; M1127) et au capital dû au second décès (spécification de B6b, § 4 et § 7.1 ;
# M1450 ; #446). Part du lien du catalogue (liens.csv) : le seul lien de la garantie qui soit dans
# .ENTREES_OUVERTURE, dont la valeur nomme l'entrée lue au plan canonique `plan`, pour le référentiel `referentiel`
# (plan$liens[[garantie]][[garantie_liee]][[lien]][[entrée]][[referentiel]]). Rend une liste :
#   garantie_liee ;
#   l'entrée, sous son nom : taux_ouverture (nombre moyen de rentes de la garantie ouvertes par décès couvert), ou
#     probabilite_ouverture (list(age_min, F, M), que probabilite_ouverture_conjoint() de `donnees` lit à l'âge et au
#     sexe de l'assuré décédé) ;
#   un_beneficiaire : vrai si un décès ouvre une unité au plus (loi de Bernoulli, spécification de B4c, § 3.5) ;
#     probabilité : toujours ; rente : négation de garantie_plusieurs_beneficiaires() (même règle que le domaine du
#     taux, [0 ; 1], de .v_liens() ; plusieurs bénéficiaires : seule l'espérance est déclarée).
# Un lien absent ou multiple au catalogue, une entrée absente d'un plan validé sont des erreurs internes (la
# validation du plan exige le lien, lien_non_declare). Sans point : lue par `engagement` (rentes à constituer,
# dossiers à ouvrir, coût des tardifs) et par la composante nombre de `triangle` ; non exportée.
.ENTREES_OUVERTURE <- stats::setNames(c("taux_ouverture", "probabilite_ouverture"), c(LIEN_OUVERTURE_RENTE, LIEN_DOUBLE_EFFET))
lien_ouverture <- function(catalogue, plan, garantie, referentiel) {
  interne <- function(...) stop("erreur interne de provie : lien_ouverture() : ", ..., call. = FALSE)
  l <- catalogue$liens[catalogue$liens$garantie == garantie & catalogue$liens$lien %in% names(.ENTREES_OUVERTURE), , drop = FALSE]
  if (nrow(l) != 1L) interne("un lien d'ouverture attendu au catalogue (", garantie, ")")
  entree <- .ENTREES_OUVERTURE[[l$lien]]
  x <- plan$liens[[garantie]][[l$garantie_liee]][[l$lien]][[entree]][[referentiel]]
  if (is.null(x)) interne("entr\u00e9e ", entree, " absente (plan valid\u00e9)")
  un <- l$lien != LIEN_OUVERTURE_RENTE || !garantie_plusieurs_beneficiaires(catalogue, garantie)
  stats::setNames(list(l$garantie_liee, x, un), c("garantie_liee", entree, "un_beneficiaire"))
}

# Garantie liée par le lien `passage` à la garantie `garantie` (liens.csv ; spécification de B5e,
# § 5.3 et § 5.5 ; QB5e-4 (a), M1294) : garantie qui sert la rente de l'état d'arrivée d'une
# transition portant une part de passage (provision d'invalidité en attente : garantie
# `incapacite` -> garantie `invalidite`), lue au catalogue, jamais nommée dans le code (ADR 0014,
# point 10). Rend son code ; un lien absent ou multiple est une erreur interne (le catalogue porte
# le lien de toute garantie dont un poste admet une méthode qui le lit). Sans point : seule lecture
# du lien, lue par `plan` (lois, revalorisation de la garantie liée), par l'orchestration (usages
# exigés) et par `engagement` (adaptateur passage_pondere) ; non exportée.
garantie_liee_passage <- function(catalogue, garantie) {
  l <- catalogue$liens
  liee <- l$garantie_liee[l$garantie == garantie & l$lien == LIEN_PASSAGE]
  if (length(liee) != 1L) {
    stop("erreur interne de provie : garantie_liee_passage() : un lien ", LIEN_PASSAGE, " attendu au catalogue (", garantie,
         ")", call. = FALSE)
  }
  liee
}

# Garanties liées par le lien `maintien_garantie_deces` à la garantie `garantie` (liens.csv ;
# spécification de B5c, § 10.1 ; #413) : garanties de l'arrêt de travail dont le poste du maintien
# de la garantie décès lit les états et les lois, lues au catalogue, jamais nommées dans le code.
# Rend leurs codes, dans l'ordre du catalogue ; aucun lien est une erreur interne (même garde que
# garantie_liee_passage()). Sans point : seule lecture du lien, lue par l'orchestration (garantie qui
# porte l'usage d'une loi liée), par parts_lues(), usages_maintien_deces() et `engagement` ; non
# exportée.
garanties_liees_maintien <- function(catalogue, garantie) {
  l <- catalogue$liens
  liees <- l$garantie_liee[l$garantie == garantie & l$lien == LIEN_MAINTIEN_DECES]
  if (length(liees) == 0L) {
    stop("erreur interne de provie : garanties_liees_maintien() : un lien ", LIEN_MAINTIEN_DECES, " attendu au catalogue (",
         garantie, ")", call. = FALSE)
  }
  liees
}

# Garantie dont le capital est repris au second décès par la garantie `garantie` (liens.csv, lien
# LIEN_DOUBLE_EFFET ; spécification de B6, § 4 et § 6.1 ; #430), lue au catalogue, jamais nommée dans le
# code. Rend son code ; un lien absent ou multiple est une erreur interne. La probabilité d'ouverture que
# porte le même lien se lit par lien_ouverture(). Sans point : lue par `engagement` et par les fonctions de
# l'entrée `iad` ci-dessous ; non exportée.
garantie_capital_conjoint <- function(catalogue, garantie) {
  l <- catalogue$liens
  liee <- l$garantie_liee[l$garantie == garantie & l$lien == LIEN_DOUBLE_EFFET]
  if (length(liee) != 1L) {
    stop("erreur interne de provie : garantie_capital_conjoint() : un lien ", LIEN_DOUBLE_EFFET, " attendu au catalogue (",
         garantie, ")", call. = FALSE)
  }
  liee
}

# Effet d'une invalidité absolue et définitive (IAD) sur la garantie `garantie` dont le capital est dû au
# second décès (spécification de B6b, § 5.2 ; M1448 ; #443) : entrée `iad` du lien LIEN_DOUBLE_EFFET du plan
# canonique `plan`. Rend list(effet (un code de EFFETS_IAD), probabilite : de reconnaissance pour le référentiel
# `referentiel`, NA si elle n'est pas déclarée), ou NULL si l'entrée est absente (exigée par ses lecteurs
# quand la vue porte une IAD couverte, evenements_iad_conjoint() de `donnees`). Sans
# point : seule lecture de l'entrée, lue par `engagement`, par `triangle` et par `plan` ; non exportée.
EFFETS_IAD <- c("ouvre", "n_ouvre_pas")
effet_iad_conjoint <- function(catalogue, plan, garantie, referentiel) {
  x <- plan$liens[[garantie]][[garantie_capital_conjoint(catalogue, garantie)]][[LIEN_DOUBLE_EFFET]]$iad
  if (is.null(x)) return(NULL)
  p <- x$probabilite_reconnaissance[[referentiel]]
  list(effet = x$effet, probabilite = if (is.null(p)) NA_real_ else p)
}
# Chemin de cette entrée dans le plan.
chemin_iad_conjoint <- function(catalogue, garantie) {
  paste("liens", garantie, garantie_capital_conjoint(catalogue, garantie), LIEN_DOUBLE_EFFET, "iad", sep = "$")
}

# Garantie de rente `g` à plusieurs bénéficiaires (seule règle ; spécification de B4, § B.6 ;
# spécification de B4c, § 3.5) : vrai si les paramètres de son flux rente_periodique (flux.csv,
# colonne `parametres`, champs joints par « ; », valeur vide ou NA : aucun) comprennent
# PARAMETRE_FIN_CHARGE, faux sinon. Un nombre de flux rente_periodique de la garantie autre que un
# est une erreur interne (le flux configure l'arrérage unique de la rente). Sans point : lue par
# `plan` (domaine du taux d'ouverture, loi de l'âge de l'enfant), par `engagement` (rentes en
# service et à constituer) et par lien_ouverture() ; non exportée.
garantie_plusieurs_beneficiaires <- function(catalogue, g) {
  params <- catalogue$flux$parametres[catalogue$flux$code_garantie == g & catalogue$flux$type_flux == "rente_periodique"]
  if (length(params) != 1L) {
    stop("erreur interne de provie : garantie_plusieurs_beneficiaires() : ", length(params), " flux rente_periodique pour ", g,
         " (un seul attendu)", call. = FALSE)
  }
  champs <- if (is.na(params) || identical(params, "")) character(0) else .eclater_catalogue(params)
  any(champs == PARAMETRE_FIN_CHARGE)
}

# --- Lois de sortie des états payeurs (ADR 0014, point 13) ---------------------------------

# États payeurs des flux de la garantie `garantie` (colonne `etat_payeur` de flux.csv, un ou
# plusieurs états joints par « ; » ; ADR 0014, point 12), réduits aux flux de type `type_flux`
# (NULL : tous les flux), uniques, dans l'ordre de première apparition dans flux.csv. Sans
# point : lue par lois_garantie() et par la branche des rentes de `engagement` ; non exportée.
etats_payeurs <- function(catalogue, garantie, type_flux = NULL) {
  f <- catalogue$flux[catalogue$flux$code_garantie == garantie, , drop = FALSE]
  if (!is.null(type_flux)) f <- f[f$type_flux == type_flux, , drop = FALSE]
  unique(unlist(lapply(f$etat_payeur, .eclater_catalogue), use.names = FALSE))
}

# Lois de sortie des états payeurs de la garantie `garantie` (ADR 0014, point 13 : seule
# dérivation, par le chemin flux -> états payeurs -> transitions -> usages ; lue par `plan`,
# par l'orchestration et par la branche des rentes de `engagement`) : une ligne par état payeur
# (etats_payeurs(), tous les flux) et par transition de transitions.csv qui en part, dans l'ordre
# des états puis du fichier : etat, usage, pas, nature et absence_admise (ligne de
# usages_tables.csv de la garantie et de l'usage ; ADR 0014, point 14), causes_multiples (vrai si
# l'usage porte au moins deux transitions depuis le même état : loi qui ne décompose pas ses
# sorties par cause, lue sur la structure du catalogue, jamais dans le texte de `decomposition`
# ; ADR 0014, point 19, précision 2). Un usage sans ligne de usages_tables.csv pour la garantie
# est une erreur interne (le catalogue validé relie chaque transition à un usage, non à une
# garantie). Aucun suffixe d'usage n'est lu (point 13). Sans point ; non exportée.
lois_garantie <- function(catalogue, garantie) {
  tr <- catalogue$transitions
  u <- catalogue$usages_tables[catalogue$usages_tables$code_garantie == garantie, , drop = FALSE]
  lignes <- lapply(etats_payeurs(catalogue, garantie), function(e) {
    t <- tr[tr$depuis == e, , drop = FALSE]
    if (nrow(t) == 0L) return(NULL)
    j <- match(t$usage, u$usage)
    if (anyNA(j)) {
      stop("erreur interne de provie : lois_garantie() : usage ", t$usage[is.na(j)][1L], " sans ligne de usages_tables.csv pour ",
           garantie, call. = FALSE)
    }
    multiples <- vapply(t$usage, function(x) sum(t$usage == x) >= 2L, NA, USE.NAMES = FALSE)
    data.frame(etat = e, usage = t$usage, pas = t$pas, nature = u$nature[j], absence_admise = u$absence_admise[j],
               causes_multiples = multiples, stringsAsFactors = FALSE)
  })
  res <- do.call(rbind, c(list(data.frame(etat = character(0), usage = character(0), pas = character(0),
                                          nature = character(0), absence_admise = logical(0),
                                          causes_multiples = logical(0), stringsAsFactors = FALSE)), lignes))
  rownames(res) <- NULL
  res
}

# Parts données par un usage pour la garantie `garantie` (spécification de B5e, § 4.3 ; ADR 0014,
# points 13 et 19, annotation du 10 décembre 2026 ; QB5e-3 (a), M1293) : seule lecture de la colonne
# `usage_part` de transitions.csv. Une ligne par transition qui part d'un état payeur de la garantie
# (etats_payeurs(), tous les flux) et porte une usage_part, dans l'ordre des états puis du fichier :
# etat, vers, usage (loi non décomposée), usage_part, pas (celui de la transition, pas de l'usage de
# part). Un usage de part sans ligne de usages_tables.csv pour la garantie est une erreur interne
# (même garde que lois_garantie()). lois_garantie() n'en rend rien. Sans point : lue par `plan`, par
# l'orchestration et, à partir de #391, par `engagement` ; non exportée.
parts_garantie <- function(catalogue, garantie) {
  tr <- catalogue$transitions
  u <- catalogue$usages_tables[catalogue$usages_tables$code_garantie == garantie, , drop = FALSE]
  lignes <- lapply(etats_payeurs(catalogue, garantie), function(e) {
    t <- tr[tr$depuis == e & nzchar(tr$usage_part), , drop = FALSE]
    if (nrow(t) == 0L) return(NULL)
    if (!all(t$usage_part %in% u$usage)) {
      stop("erreur interne de provie : parts_garantie() : usage_part ", setdiff(t$usage_part, u$usage)[1L],
           " sans ligne de usages_tables.csv pour ", garantie, call. = FALSE)
    }
    data.frame(etat = e, vers = t$vers, usage = t$usage, usage_part = t$usage_part, pas = t$pas, stringsAsFactors = FALSE)
  })
  res <- do.call(rbind, c(list(data.frame(etat = character(0), vers = character(0), usage = character(0),
                                          usage_part = character(0), pas = character(0), stringsAsFactors = FALSE)), lignes))
  rownames(res) <- NULL
  res
}

# Parts de passage que lit un poste de la garantie `garantie` sous la méthode `methode` (spécification
# de B5e, § 4.3 ; spécification de B5c, § 9.3 ; M1389 ; #414) : aucune ligne hors de METHODES_PART ;
# celles de la garantie (parts_garantie()), ou, pour une méthode de METHODES_MAINTIEN_DECES, celles de
# ses garanties liées par le lien maintien_garantie_deces, dont le poste lit les lois (la garantie
# décès n'en porte aucune). Colonnes de parts_garantie(). Sans point : seule lecture des parts d'un
# poste, lue par `plan` (exigence), par l'orchestration (usages exigés, contrôle passage <= maintien)
# et par `engagement` (maintien de la garantie décès) ; non exportée.
parts_lues <- function(catalogue, garantie, methode) {
  if (!(methode %in% METHODES_PART)) return(parts_garantie(catalogue, garantie)[0L, , drop = FALSE])
  g <- if (methode %in% METHODES_MAINTIEN_DECES) garanties_liees_maintien(catalogue, garantie) else garantie
  res <- do.call(rbind, lapply(g, function(x) parts_garantie(catalogue, x)))
  rownames(res) <- NULL
  res
}

# Usages des tables que lit le poste du maintien de la garantie décès sous la méthode `methode` de
# METHODES_MAINTIEN_DECES (spécification de B5c, § 10.4 ; #414), hors série TME, triés (radix) : la
# mortalité des assurés en arrêt de travail ; pour une méthode de METHODES_PART
# (maintien_deces_decompose), les lois de sortie des garanties liées (lois_garantie()) et leurs parts
# de passage (parts_lues()). Sans point : seule liste, lue par `plan` et par l'orchestration ; non
# exportée.
usages_maintien_deces <- function(catalogue, garantie, methode) {
  lois <- if (methode %in% METHODES_PART) {
    c(unlist(lapply(garanties_liees_maintien(catalogue, garantie), function(g) lois_garantie(catalogue, g)$usage)),
      parts_lues(catalogue, garantie, methode)$usage_part)
  }
  sort(unique(c(lois, USAGE_MORTALITE_ARRET)), method = "radix")
}

# Provision comptable (comptes sociaux) du poste `poste` de la garantie `garantie` (spécification de
# B5c, § 7.1 ; ADR 0010, point 6, annotation du 22 décembre 2026 ; M82 ; #414) : colonne
# provision_comptes_sociaux de postes.csv, ou, pour une méthode de METHODES_MAINTIEN_DECES, le
# paramètre `rattachement` de la déclaration du poste au plan, `declaration` (le plan prime). Sans
# point : lue par .postes_plan() de l'orchestration et par la cellule du poste (`engagement`), qui n'ont
# pas d'autre lecture du rattachement ; non exportée.
provision_poste <- function(catalogue, garantie, poste, declaration) {
  if (isTRUE(declaration[["methode"]] %in% METHODES_MAINTIEN_DECES)) return(declaration$parametres$rattachement)
  p <- catalogue$postes
  p$provision_comptes_sociaux[p$code_garantie == garantie & p$poste == poste]
}

# Le poste de déclaration `declaration` (plan) relève de la règle de taux de l'art. 143-12 par son
# rattachement (spécification de B5c, § 7.2 ; ADR 0007, annotation du 22 décembre 2026 ; #414) :
# méthode de METHODES_MAINTIEN_DECES sous RATTACHEMENT_ANC_143_12. Condition tirée d'une valeur du
# plan, distincte de METHODES_ANC_143_12 et de FAMILLES_ANC_143_12. Sans point : seule écriture, lue par
# `plan` (exigence de fin_fenetre_143_12, taux du tarif refusé, chargement) et par `engagement` (taux,
# chargement et ligne ANC_143_12) ; non exportée.
maintien_sous_anc_143_12 <- function(declaration) {
  isTRUE(declaration[["methode"]] %in% METHODES_MAINTIEN_DECES) &&
    identical(declaration$parametres$rattachement, RATTACHEMENT_ANC_143_12)
}

# --- Arrêt de poste -------------------------------------------------------------------

# Motifs de vue$visibilite_non_determinee qui ne sont pas des motifs de refus (spécification de
# B2, § 6.2 : ils n'arrêtent rien) ; sous-cas de D10 traités R (dictionnaire, § 9).
.MOTIFS_ND_SANS_ARRET <- c("D02b", "D03g", "parente_non_determinee")
.SOUS_CAS_D10_R <- c("D10a", "D10h")
# Motifs traités X qui arrêtent les postes des familles qui ne les excluent pas (bilan$exclusions :
# action autre que `exclure`, ou aucune déclaration, M703 ; sous `exclure`, la ligne sort de la
# famille) : D03i, date d'effet de
# visibilité manquante. (a) Avant l'extraction, ligne de vue$visibilite_non_determinee de ce
# motif : règle 3 du § 6 (spécification `donnees`, § 6, annotée v1.9 ; § 9.6 ; S-3 (a), M686) ;
# (b) à tout arrêté, constat du motif sur (T, c) : postes qui lisent (T, c) (M704 : la date
# manquante, inconnue, n'est jamais lue par une famille).
.MOTIFS_ND_ARRET_X <- "D03i"

# Colonnes que le poste `poste` de la garantie `garantie` lit dans la table `table` (spécification
# de B2, § 5.8, erratum v1.0.24, « Colonnes lues », #112 point 2 ; V6 (b)) : colonnes de
# lectures.csv (`catalogue` : catalogue_garanties()) pour (garantie, poste, table), dans l'ordre du
# catalogue, puis les colonnes de toute partie de ligne de la table dont le poste lit une colonne
# (`parties` : donnees::parties_ligne(), passée en argument, aucune arête garanties -> donnees ;
# une colonne d'une partie vaut pour toute la partie, erratum v1.0.5). character(0) si le poste ne
# lit pas la table. Seule dérivation de « ce qu'un poste lit dans une table », lue par la condition
# (1) de l'arrêt (postes_a_arreter()), par la détection S2 des familles (argument `lues` des
# éléments de lecture_unites() : même grain, colonne au poste, ligne à l'unité) et par
# l'enjeu par poste de `calculer_provisions` ; non exportée.
colonnes_lues <- function(catalogue, garantie, poste, table, parties) {
  lec <- catalogue$lectures
  res <- unique(lec$colonne[lec$code_garantie == garantie & lec$poste == poste & lec$table == table])
  for (q in parties) if (identical(q$table, table) && any(res %in% q$colonnes)) res <- union(res, q$colonnes)
  res
}

# Famille de calcul qui lit chaque ligne de lectures.csv (ADR 0013, point 21, seconde
# dérivation ; M946) : celle du poste (colonne `famille` de postes.csv) pour une ligne sans
# composante, celle de la composante (colonne `composantes` du poste) sinon. Vecteur aligné sur
# catalogue$lectures.
.familles_lectures <- function(catalogue) {
  lec <- catalogue$lectures
  p <- catalogue$postes
  j <- match(paste(lec$code_garantie, lec$poste, sep = "/"), paste(p$code_garantie, p$poste, sep = "/"))
  res <- p$famille[j]
  avec <- nzchar(lec$composante)
  for (jp in unique(j[avec])) {
    k <- which(avec & j == jp)
    comp <- composantes_catalogue(p$composantes[jp], p$poste[jp])
    res[k] <- comp$famille[match(lec$composante[k], comp$nom)]
  }
  res
}

# Colonnes que les lecteurs de la famille `famille` du poste `poste` de la garantie `garantie`
# lisent dans la table `table` (ADR 0013, point 21, seconde dérivation) : lignes de
# lectures.csv du poste dont la famille lectrice (.familles_lectures()) est `famille`, dans
# l'ordre du catalogue, puis les colonnes de toute partie de ligne de la table dont une colonne
# est lue (`parties`, règle de colonnes_lues()). Pour un poste qui n'est pas combiné, rend
# colonnes_lues() si `famille` est la sienne, character(0) sinon ; pour un poste combiné, ce que
# lisent ses composantes de cette famille. Lue par l'arrêt sous un motif traité X
# (postes_a_arreter()), l'enjeu par poste (`calculer_provisions`) et le grain de lecture d'une
# composante dans sa famille (composante `cout_moyen`, `engagement`) ; non exportée.
colonnes_lues_famille <- function(catalogue, garantie, poste, famille, table, parties) {
  lec <- catalogue$lectures
  f <- .familles_lectures(catalogue)
  res <- unique(lec$colonne[lec$code_garantie == garantie & lec$poste == poste & lec$table == table & f %in% famille])
  for (q in parties) if (identical(q$table, table) && any(res %in% q$colonnes)) res <- union(res, q$colonnes)
  res
}

# Postes arrêtés par le bilan (M239 ; ADR 0010, point 11 (b), annoté ; spécification de B2,
# § 6.2). `catalogue` : catalogue_garanties() (lectures.csv : colonnes lues par poste) ;
# `bilan` : bilan de controler_base() (refus_tables, vue$visibilite_non_determinee), passé en
# argument (aucune arête garanties -> donnees) ; `postes` : section `postes` du plan (garantie
# -> poste -> ...) ; `parties` : parties de ligne, liste de list(table, colonnes)
# (donnees::parties_ligne(), passée en argument pour la même raison). Une colonne d'une partie
# de ligne vaut pour toute la partie (erratum v1.0.5). Règles, dans cet ordre :
#   (i) ligne de refus_tables de portée table (refus induit compris) sur T : postes qui lisent
#       une colonne de T ;
#   (ii) ligne de refus_tables de portée colonne sur (T, c) : postes qui lisent (T, c) ; si c
#       est une colonne d'une partie de ligne de T, postes qui lisent une colonne de la partie ;
#       ligne de portée ligne (refus de valeur identifié par ligne, spécification `donnees`
#       v1.9, § 9.2 ; erratum du projet de dictionnaire 1.6, § 11.5, #72) : aucun arrêt ici ;
#       les postes qui lisent (T, c) (partie de ligne comprise, condition (1)) en sont les
#       candidats (`candidats`), arrêtés par leur famille si une ligne refusée est lue pour une
#       de leurs unités (condition (2), arret_refus_ligne()) ;
#   (iii) ligne de vue$visibilite_non_determinee de motif de refus (motif R : code de
#       controles.csv de portée autre que ligne, ligne_table compris, défaut traité R, sous-cas
#       D10a ou D10h ; ni D02b, ni D03g, ni parente_non_determinee) sur T : ligne entière (colonne NA), postes
#       qui lisent T ou une table descendante de T (clés étrangères simples de colonnes.csv) ;
#       partie de ligne (colonne renseignée), postes qui lisent une colonne de la partie de T
#       qui contient `colonne` (§ 4.3 : une partie inconnue n'arrête que ses lecteurs ; la
#       ligne et ses descendantes restent visibles). La ligne de refus_tables qui porte
#       postes_arretes est celle de même table, de colonne celle de l'origine et de même motif.
#       Même règle pour une ligne de motif .MOTIFS_ND_ARRET_X (D03i), pour les seuls postes
#       des familles qui n'excluent pas le motif (bilan$exclusions, action autre que `exclure`) ;
#   (iv) constat de motif .MOTIFS_ND_ARRET_X sur (T, c) (bilan$controles), à tout arrêté :
#       postes des familles qui n'excluent pas le motif et lisent (T, c) (M704, M703).
# Rend list(postes : data.frame (garantie, poste, motif_arret), une ligne par poste du plan,
# motif_arret = motif de la première ligne qui l'arrête dans l'ordre du bilan (refus_tables,
# puis visibilite_non_determinee), NA si le poste n'est pas arrêté ; refus_tables :
# refus_tables du bilan, `postes_arretes` rempli : « garantie/poste » joints par « ; », triés,
# NA si la ligne n'arrête aucun poste du plan (pour une ligne de portée ligne, les seuls postes
# arrêtés par la règle (iii) ; ceux qu'arrête leur famille sont ajoutés par
# calculer_provisions()) ; candidats : liste alignée sur refus_tables, « garantie/poste » des
# postes du plan candidats d'une ligne de portée ligne, NULL pour toute autre ligne).
postes_a_arreter <- function(catalogue, bilan, postes, parties) {
  dico <- dictionnaire()
  g <- rep(names(postes), lengths(postes))
  p <- unlist(lapply(postes, names), use.names = FALSE)
  if (is.null(p)) p <- character(0)
  cles <- paste(g, p, sep = "/")
  lec <- catalogue$lectures
  lec_cle <- paste(lec$code_garantie, lec$poste, sep = "/")
  # postes du catalogue (« garantie/poste », ordre du catalogue) qui lisent la table `t` (c1 NA) ou,
  # dans `t`, la colonne `c1`, partie de ligne comprise : colonnes_lues(), seule dérivation (#112)
  un <- which(!duplicated(lec_cle))
  lisent <- function(t, c1 = NA_character_) {
    lu <- vapply(un, function(j) {
      cl <- colonnes_lues(catalogue, lec$code_garantie[j], lec$poste[j], t, parties)
      if (is.na(c1)) length(cl) > 0L else c1 %in% cl
    }, NA)
    lec_cle[un][lu]
  }
  lit_table <- function(tables) unique(unlist(lapply(tables, lisent), use.names = FALSE))
  lit_colonne <- function(t, c1) lisent(t, c1)
  # tables descendantes : clés étrangères simples (fille -> parente), jusqu'au point fixe
  col <- dico$colonnes
  ref <- col[nzchar(col$reference) & !grepl(";", col$reference, fixed = TRUE), , drop = FALSE]
  ref_parente <- sub("\\..*$", "", ref$reference)
  descendance <- function(t) {
    res <- t
    repeat {
      nouvelles <- setdiff(unique(ref$table[ref_parente %in% res]), res)
      if (length(nouvelles) == 0L) return(res)
      res <- c(res, nouvelles)
    }
  }
  motif_r <- function(m) {
    !(m %in% .MOTIFS_ND_SANS_ARRET) &&
      (m %in% dico$controles$code[dico$controles$portee != "ligne"] || m %in% .SOUS_CAS_D10_R ||
         (m %in% dico$defauts$code && "R" %in% .eclater_catalogue(dico$defauts$traitements[dico$defauts$code == m])))
  }
  rt <- bilan$refus_tables
  nd <- bilan$vue$visibilite_non_determinee
  # postes (parmi `touches`) dont une famille lectrice de la colonne `c1` de l'une des tables
  # `tables` (de la table seule, c1 NA) n'exclut pas un motif traité X (D03i ; sans déclaration,
  # la ligne reste dans la famille, M703) : famille du poste, ou de chacune de ses composantes qui
  # lit (T, c) pour un poste combiné (seconde dérivation, colonnes_lues_famille() ; ADR 0013,
  # point 21)
  ex <- bilan$exclusions
  familles_lec <- unique(.familles_lectures(catalogue))
  hors_exclusion <- function(touches, m, tables, c1) {
    f <- if (is.null(ex)) character(0) else ex$famille[ex$motif == m & ex$action == "exclure"]
    touches[vapply(touches, function(k) {
      gp <- strsplit(k, "/", fixed = TRUE)[[1L]]
      lectrices <- Filter(function(fam) {
        any(vapply(tables, function(t) {
          cl <- colonnes_lues_famille(catalogue, gp[1L], gp[2L], fam, t, parties)
          if (is.na(c1)) length(cl) > 0L else c1 %in% cl
        }, NA))
      }, familles_lec)
      any(!(lectrices %in% f))
    }, NA, USE.NAMES = FALSE)]
  }
  motif <- stats::setNames(rep(NA_character_, length(cles)), cles)
  porte <- vector("list", nrow(rt))
  arreter <- function(touches, m, ligne_rt) {
    touches <- intersect(touches, cles)
    nouveaux <- touches[is.na(motif[touches])]
    motif[nouveaux] <<- m
    if (!is.na(ligne_rt)) porte[[ligne_rt]] <<- c(porte[[ligne_rt]], touches)
  }
  candidats <- vector("list", nrow(rt))
  for (i in seq_len(nrow(rt))) {
    touches <- if (rt$portee[i] == "table" || is.na(rt$colonne[i])) lit_table(rt$table[i]) else
      lit_colonne(rt$table[i], rt$colonne[i])
    if (identical(rt$portee[i], "ligne")) {
      candidats[i] <- list(intersect(touches, cles))
    } else {
      arreter(touches, rt$motif[i], i)
    }
  }
  for (i in seq_len(nrow(nd))) {
    arret_x <- nd$motif[i] %in% .MOTIFS_ND_ARRET_X
    if (!motif_r(nd$motif[i]) && !arret_x) next
    t <- nd$table[i]
    tables_lues <- if (is.na(nd$colonne[i])) descendance(t) else t
    touches <- if (is.na(nd$colonne[i])) lit_table(tables_lues) else lit_colonne(t, nd$colonne[i])
    if (arret_x) touches <- hors_exclusion(touches, nd$motif[i], tables_lues, nd$colonne[i])
    colonne_origine <- if (is.na(nd$origine[i])) NA_character_ else sub("^[^.]*\\.", "", nd$origine[i])
    j <- which(rt$table == t & rt$colonne %in% colonne_origine & rt$motif == nd$motif[i])[1L]
    arreter(touches, nd$motif[i], j)
  }
  co <- bilan$controles
  for (i in which(co$code %in% .MOTIFS_ND_ARRET_X)) {
    arreter(hors_exclusion(lit_colonne(co$table[i], co$colonne[i]), co$code[i], co$table[i], co$colonne[i]), co$code[i],
            NA_integer_)
  }
  rt$postes_arretes <- vapply(porte, function(x) {
    if (length(x) == 0L) NA_character_ else paste(sort(unique(x), method = "radix"), collapse = ";")
  }, "")
  list(postes = data.frame(garantie = g, poste = p, motif_arret = unname(motif), stringsAsFactors = FALSE),
       refus_tables = rt, candidats = candidats)
}
