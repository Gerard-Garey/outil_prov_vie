# Définition des jeux versionnés de la v1 (#19 ; ADR 0010, points 19 et 20 ; onzième série, (e)) :
# script de provenance -- loi vraie, graines, date d'extraction, nom, description, date de visa,
# déclarations et conventions de controler_base(). Sourcé par tests/test_reproductibilite.R et
# tests/unitaires/simulation.R.
# La session principale écrit les jeux versionnés après le visa du mainteneur (M188), sa date
# portée dans DATE_VISA_V1_6 ci-dessous, depuis la racine du dépôt, package provie installé (un
# seul jeu : remplacer names(JEUX_V1) par son nom) :
#   rm -rf inst/extdata/jeux/v1-modeste-04 inst/extdata/jeux/v1-modeste-06 inst/extdata/jeux/v1-modeste-07
#   Rscript -e 'library(provie); source("tests/jeux_v1.R"); for (j in names(JEUX_V1))
#     ecrire_jeu(simuler_jeu_v1(j), file.path("inst/extdata/jeux", j))'
# Un jeu versionné ne change jamais en place (ADR 0008) : modifier une définition ci-dessous fait
# échouer le test de reproductibilité ; un jeu d'une version antérieure est retiré par un commit
# donnees: et remplacé par un jeu <nn+1> (M189).
# Dictionnaire 1.6 (#60, commit 60a ; M674, M678) : v1-modeste-04, -05 et -06 remplacent
# v1-modeste-01, -02 et -03 (lisibles à a5e8970), dans cet ordre, mêmes loi vraie, graines, date
# d'extraction, descriptions et déclarations ; seuls changent le nom, la version du dictionnaire,
# celle du simulateur (2 : colonne maintien_deces) et la date de visa, et, dans la description,
# les noms des jeux cités, substitués selon M678 (01 -> 04, 02 -> 05, 03 -> 06 ; décision du
# mainteneur, Q1 option (b) restreinte). Égalité contrôlée par tests/controles/egalite_jeux.R
# (anciens jeux de git archive a5e8970 contre les nouveaux, description comparée après cette
# substitution).
# Valeurs des hypothèses H (#99 ; spécification de B2, erratum v1.0.21, § 7.10 ; M751, M755) :
# v1-modeste-07 remplace v1-modeste-05, retiré, dont les valeurs textuelles n'ont pas la forme
# du dictionnaire 1.6, § 9 ; même loi vraie, mêmes graines, même date d'extraction, mêmes
# exclusions et seuils ; seules changent les valeurs des hypothèses, la description et la date
# de visa. La description de v1-modeste-04, jeu inchangé, nomme encore v1-modeste-05.
#
# Loi vraie : chaque valeur est un jugement d'expert déclaré (statut rappelé en commentaire,
# avec sa justification courte), sans calibration sur une référence, choisie pour un
# portefeuille modeste et des tests fonctionnels rapides ; aucune n'est une valeur par défaut
# du simulateur. Validée par actuary le 9 novembre 2026 (avis sur #19), avec ses limites :
# pas de 30 jours et non mois civil (L1), tous les arrêts déclarés même sous la franchise (L2),
# délais exponentiels sans queue (L3), volume de test fonctionnel et non statistique (L4),
# âge de fin de garantie décès jamais atteint (L5).

# Phrase d'usage des deux jeux (limites L2 à L4 d'actuary), portée par leur description.
.USAGE_V1 <- paste(
  "Usage : tests fonctionnels, sans port\u00e9e statistique (quelques sinistres) ; tous les arr\u00eats",
  "sont d\u00e9clar\u00e9s, m\u00eame sous la franchise ; d\u00e9lais de d\u00e9claration exponentiels (IBNR d\u00e9c\u00e8s",
  "quasi nul).")

# Chaîne marquée UTF-8 : paste() de littéraux \u rend une chaîne d'encodage « unknown » sous
# une locale C (mesure du 9 novembre 2026, R 4.3.3), qu'ecrire_liste() refuserait.
.u8 <- function(s) { Encoding(s) <- "UTF-8"; s }

# Table de mortalité par valeurs (M160) : loi de Makeham, mu(x) = a + b c^x, qx = 1 - exp(-mu).
.qx_makeham <- function(age, a, b, c) 1 - exp(-(a + b * c^age))
.ages_mortalite <- 18:110
.ages_incidence <- 18:70
.mois_incapacite <- 0:36

LOI_VRAIE_V1 <- list(
  version = 1L,                                     # format de loi vraie lu par simuler_base()
  description = .u8(paste(
    "Portefeuille modeste de contrats collectifs obligatoires \u00e0 garanties li\u00e9es d\u00e9c\u00e8s, incapacit\u00e9",
    "et invalidit\u00e9 (#19) : cinq contrats de cent assur\u00e9s, huit ans d'historique.")),
  statut = .u8(paste(
    "Jugement d'expert d\u00e9clar\u00e9, sans calibration sur une r\u00e9f\u00e9rence ; valid\u00e9 par actuary le",
    "9 novembre 2026 (#19).")),
  portefeuille = list(
    # Statut de chaque valeur : jugement d'expert déclaré.
    type_organisme = "institution_prevoyance",      # organisme type des garanties collectives de prévoyance
    debut_historique = as.Date("2018-01-01"),       # huit ans d'historique avant l'extraction
    nombre_contrats = 5L,                           # volumétrie modeste (#19, critère 6)
    assures_par_contrat = 100L,                     # quelques centaines d'assurés au total
    decalage_effet_mois_max = 23L,                  # effets étalés sur deux ans après le début de l'historique
    part_affilies_effet = 0.7,                      # 70 % affiliés à l'effet, entrées ensuite uniformes
    age_entree_min = 20,                            # âge d'entrée uniforme de 20 à 58 ans
    age_entree_max = 58,
    part_femmes = 0.45,                             # population salariée mixte
    salaire_log_moyenne = log(32000),               # salaire médian de 32 000 euros
    salaire_log_ecart = 0.4,                        # dispersion log-normale modérée
    salaire_arrondi = 100,                          # salaire déclaré à 100 euros près
    taux_depart = 0.06,                             # départs de l'entreprise : 6 % par an
    age_retraite = 62L,                             # fin d'affiliation et de service à 62 ans
    part_conjoint = 0.55,                           # assurés ayant un conjoint
    ecart_age_conjoint_max = 5,                     # écart d'âge du conjoint uniforme de plus ou moins 5 ans
    delai_minimal_rearret_jours = 60L,              # pas de rechute modélisée : nouvel arrêt après 60 jours au moins
    arrets_max_par_assure = 4L),                    # borne de taille des tirages ; atteinte mesurée (aucun assuré)
  garanties = list(
    # Configuration des garanties liées (M160), jugement d'expert déclaré : garanties types.
    college = "ensemble",                           # un seul collège
    periodicite_cotisation = "annuelle",            # une émission et un encaissement par an
    deces = list(taux_capital = 2,                  # capital de 200 % du salaire, sans majoration familiale
                 age_fin_garantie = 67,             # jamais atteint (affiliation close à 62 ans, L5)
                 taux_cotisation = 0.004,           # 0,4 % du salaire
                 option_iad = FALSE,                # sans invalidité absolue et définitive
                 clause_type_beneficiaire = "conjoint_enfants_heritiers"),
    incapacite = list(franchise_jours = 90,         # franchise continue de 90 jours
                      taux_indemnite = 0.7,         # indemnité de 70 % du salaire, au jour sur 365
                      duree_max_jours = 1095,       # trois ans d'indemnisation au plus
                      delai_rechute_jours = 60,     # paramètre contractuel (rechute non simulée)
                      age_fin_service = 62,         # fin de service à la retraite
                      taux_cotisation = 0.006,      # 0,6 % du salaire
                      type_franchise = "continue", regle_complement = "forfaitaire",
                      periodicite_prestation = "mensuelle", terme_prestation = "echu"),
    invalidite = list(taux_rente = list(cat1 = 0.4, cat2 = 0.7, cat3 = 0.7),   # rente en % du salaire par catégorie
                      age_fin_service = 62,         # fin de service à la retraite
                      taux_cotisation = 0.008,      # 0,8 % du salaire
                      regle_complement = "forfaitaire",
                      periodicite_prestation = "trimestrielle", terme_prestation = "echu")),
  tables = list(
    # Tables de vérité par valeurs (M160), jugement d'expert déclaré, sans calibration.
    mortalite = list(age = .ages_mortalite,         # Makeham, pente ln 1,1 ; femmes b = 1e-5, hommes b = 2e-5
                     qx_femmes = .qx_makeham(.ages_mortalite, 0.0002, 0.00001, 1.1),
                     qx_hommes = .qx_makeham(.ages_mortalite, 0.0002, 0.00002, 1.1)),
    incidence_arret = list(age = .ages_incidence,   # incidence annuelle de 1,5 % à 18 ans, croissante avec l'âge
                           taux = 0.015 + 0.0003 * (.ages_incidence - 18)),
    maintien_incapacite = list(mois = .mois_incapacite,   # probabilités par pas de 30 jours d'ancienneté (L1)
                               reprise = 0.35 * exp(-.mois_incapacite / 4) + 0.03,   # reprises surtout précoces
                               deces = rep(0.002, length(.mois_incapacite)),         # mortalité en incapacité
                               passage = ifelse(.mois_incapacite >= 6L, 0.004, 0),   # passage après six mois
                               passage_au_terme = 0.7),     # au terme des trois ans : invalidité, sinon fin de droits
    invalidite = list(reprise_mensuelle = 0.002,    # par pas de 30 jours, sans effet de l'âge
                      deces_mensuel = 0.0015),
    categories = list(cat1 = 0.3, cat2 = 0.65, cat3 = 0.05),   # catégorie d'invalidité au passage
    sans_suite = list(part = 0.05,                  # 5 % des arrêts classés sans suite
                      duree_min_jours = 15, duree_max_jours = 60)),   # classement entre 15 et 60 jours
  cadences = list(
    # Délais moyens en jours (lois exponentielles discrétisées, sans queue lourde, L3), jugement
    # d'expert déclaré.
    declaration_deces = 40, declaration_arret = 20, saisie_sinistre = 5, instruction = 25, ouverture_dossier = 2,
    saisie_evenement = 7, saisie_famille = 3, reglement_capital = 15, reglement_prestation = 10,
    saisie_affiliation = 15, saisie_radiation = 30,
    emission_cotisation = 14,                       # émission au 14e jour de la période (délai fixe)
    encaissement_cotisation = 30),                  # encaissement 30 jours après l'émission (délai fixe)
  # Intensités des défauts (dictionnaire, § 9) : toutes déclarées, nulles ici ; chaque jeu
  # substitue les siennes (JEUX_V1).
  defauts = list(doublon_contenu = 0, date_ordre = 0, saisie_anterieure = 0, manquant_date_naissance = 0,
                 manquant_sexe = 0, manquant_salaire = 0, manquant_date_saisie = 0, orpheline = 0,
                 clos_sans_motif = 0, cloture_sans_justificatif = 0, montant_aberrant = 0,
                 instruction_absente = 0))

# Graines communes aux deux jeux : même jeu propre (E4.9), défauts seuls différents.
GRAINES_V1 <- list(population = 190101L, famille = 190102L, sinistres = 190103L, information = 190104L,
                   defauts = 190200L)
DATE_EXTRACTION_V1 <- as.Date("2025-12-31")
# Date du visa du mainteneur des jeux du dictionnaire 1.6 (M677, M188) : visa donné le 18/11/2026 ; NA tant que le visa n'est
# pas donné (date_visa du manifeste non renseignée, échec attendu de tests/test_reproductibilite.R,
# renvoi #60) ; la session la renseigne et réécrit les trois jeux (commande en tête de fichier).
DATE_VISA_V1_6 <- as.Date("2026-11-18")
# Date du visa du mainteneur des valeurs de v1-modeste-07 (M755, 21/11/2026 ; Q-92, M751).
DATE_VISA_V1_07 <- as.Date("2026-11-21")

# Déclarations communes, jugements de l'analyste pour le jeu (non de la loi vraie) : jeu de
# déclarations de controler_base() en Bd (réserve R3 d'actuary) ; un calcul sur ces jeux, en B2,
# fournira son propre plan.
.conventions_v1 <- list(age = "revolu",                                      # âge revolu (M154)
                        limite_age = list(regle = "depassement", age = "revolu"))   # requis par D07 (c) (M155)
.seuils_v1 <- list(
  # bornes de vraisemblance de l'âge (D02c) : larges, aucun âge du jeu propre ne les franchit
  d02c_age_min = list(assures_sinistre = 16, assures_affiliation = 16, famille = 0),
  d02c_age_max = list(assures_sinistre = 75, assures_affiliation = 70, famille = 110),
  # délais de D03g : moyennes des cadences de saisie de la loi vraie (déclaration de type oracle,
  # légitime pour un test de contrôle ; prestations : 0, la saisie est le règlement)
  d03g_delai_jours = list(contrats = 30, affiliations = 15, famille = 3, sinistres = 5, beneficiaires = 3,
                          rentes = 2, evenements = 7, prestations = 0))

# Déclarations de v1-modeste-07 (celles de v1-modeste-02 et v1-modeste-05, valeurs des
# hypothèses H alignées sur la forme du dictionnaire 1.6, § 9 ; spécification de B2, § 7.10) :
# une par motif injecté qui attend une exclusion ou une hypothèse (declarations_requises vide
# aux deux arrêtés du test) ; listes nommées de listes nommées (forme sérialisable par
# ecrire_liste(), admise par controler_base()). Jugements de l'analyste : doublons (D01b) et
# orphelines (D04b) exclus pour les quatre familles ; D02a exclu pour la famille triangle et
# conservé ailleurs (proposition du dictionnaire, § 9) ; D02b et D03g en hypothèse de
# visibilité (`regle`) ; D03a `regle` ; D03b par lien (assure M, prudent au décès et mode du
# portefeuille ; conjoint de sexe opposé, configuration majoritaire ; enfant et autre F, prudent
# en survie, sans observation) ; D03c, collège `ensemble` (seul collège du jeu) : 90e centile des
# salaires observés (53 180) en comptes sociaux, valeur prudente, moyenne (34 560,53) en
# Solvabilité II, valeur centrale (jugements d'expert, § 7.10) ; D05, D06 et D13 signalés.
.exclusion <- function(motif, familles, action) {
  stats::setNames(lapply(familles, function(f) list(motif = motif, famille = f, action = action[[f]])),
                  paste(motif, familles, sep = "_"))
}
.hypothese <- function(motif, valeur, valeur_s2 = valeur) {
  valeurs <- c(comptes_sociaux = valeur, solvabilite_2 = valeur_s2)
  stats::setNames(lapply(names(valeurs), function(r) {
    list(motif = motif, referentiel = r, poste = "tous", valeur = valeurs[[r]])
  }), paste(motif, names(valeurs), sep = "_"))
}
.familles <- c("engagement", "triangle", "risque_en_cours", "regle_comptable")
.tout <- function(action) stats::setNames(as.list(rep(action, 4L)), .familles)
.declarations_v1_07 <- list(
  exclusions = c(.exclusion("D01b", .familles, .tout("exclure")),
                 .exclusion("D02a", .familles, list(engagement = "conserver", triangle = "exclure",
                                                    risque_en_cours = "conserver", regle_comptable = "conserver")),
                 .exclusion("D04b", .familles, .tout("exclure"))),
  hypotheses = c(.hypothese("D02b", "regle"),
                 .hypothese("D03a", "regle"),
                 .hypothese("D03b", "assure=M;autre=F;conjoint=oppose_assure;enfant=F"),
                 .hypothese("D03c", "ensemble=53180", "ensemble=34560.53"),
                 .hypothese("D03g", "regle"),
                 .hypothese("D05", "signalement"),
                 .hypothese("D06", "signalement"),
                 .hypothese("D13", "signalement")),
  seuils = .seuils_v1)

JEUX_V1 <- list(
  `v1-modeste-04` = list(
    description = .u8(paste(
      "Jeu propre (aucun d\u00e9faut inject\u00e9) du portefeuille modeste \u00e0 garanties li\u00e9es d\u00e9c\u00e8s et arr\u00eat",
      "de travail ; m\u00eames graines que v1-modeste-05. declarations.txt : jeu de d\u00e9clarations de",
      "controler_base() en Bd (aucune d\u00e9claration requise \u00e0 l'extraction et au 31 d\u00e9cembre 2024).", .USAGE_V1)),
    defauts = list(),
    declarations = list(declarations = list(seuils = .seuils_v1), conventions = .conventions_v1)),
  `v1-modeste-07` = list(
    description = .u8(paste(
      "Jeu de contr\u00f4le, non de calcul : m\u00eame jeu propre que v1-modeste-04, avec douze d\u00e9fauts du",
      "dictionnaire, \u00a7 9 ; D09 refuse la colonne prestations.montant. Sous-cas simul\u00e9s (loi vraie,",
      "version 1) : doublon_contenu sur les encaissements de cotisations, date_ordre par permutation",
      "des p\u00e9riodes d'indemnit\u00e9s journali\u00e8res, saisie_anterieure sur evenements, manquants de date",
      "de naissance et de sexe sur assures, de salaire sur affiliations, de date de saisie sur",
      "prestations, orpheline sur les \u00e9missions de cotisations, clos_sans_motif sur les sorties sans",
      "suite, cloture_sans_justificatif sur les sorties, montant_aberrant par signe invers\u00e9 seul,",
      "instruction_absente par la date seule. declarations.txt : jeu de d\u00e9clarations de",
      "controler_base() en Bd ; hypoth\u00e8ses H de forme admise (dictionnaire 1.6, \u00a7 9), valeurs de la",
      "sp\u00e9cification de B2, \u00a7 7.10 (#99).", .USAGE_V1)),
    # Intensités (jugement d'expert) : relevées pour qu'au moins une ligne de chaque défaut soit
    # injectée sous ces graines ; clos_sans_motif à 1 (deux sorties sans suite éligibles).
    defauts = list(doublon_contenu = 0.05, date_ordre = 0.1, saisie_anterieure = 0.02,
                   manquant_date_naissance = 0.02, manquant_sexe = 0.02, manquant_salaire = 0.02,
                   manquant_date_saisie = 0.02, orpheline = 0.03, clos_sans_motif = 1,
                   cloture_sans_justificatif = 0.1, montant_aberrant = 0.05, instruction_absente = 0.5),
    declarations = list(declarations = .declarations_v1_07, conventions = .conventions_v1)))

# --- Jeu v1-modeste-03 (#69 ; spécification de B2, § 7.9 ; ADR 0011, point 14) ------------
# Jeu propre du capital décès : loi vraie au format version 2 (§ 7.9.2), base LOI_VRAIE_V1 avec
# les substitutions et ajouts du § 7.9.3, chacun jugement d'expert déclaré ; intensités de test
# et mortalité relevée (volume de test, non réaliste). Les définitions de v1-modeste-01 et
# v1-modeste-02 ci-dessus restent inchangées.
LOI_VRAIE_V1_03 <- local({
  lv <- LOI_VRAIE_V1
  lv$version <- 2L                                  # format version 2 (§ 7.9.2)
  lv$description <- .u8(paste(
    "Portefeuille modeste du capital d\u00e9c\u00e8s (#69) : six contrats collectifs obligatoires de deux cent",
    "cinquante assur\u00e9s \u00e0 garanties li\u00e9es d\u00e9c\u00e8s, incapacit\u00e9 et invalidit\u00e9, et deux cents temporaires",
    "d\u00e9c\u00e8s individuelles ; dix ans d'historique."))
  lv$statut <- .u8(paste(
    "Jugement d'expert d\u00e9clar\u00e9, sans calibration sur une r\u00e9f\u00e9rence (sp\u00e9cification de B2, \u00a7 7.9.3) ;",
    "intensit\u00e9s des suites des d\u00e9c\u00e8s et mortalit\u00e9 relev\u00e9e : volume de test, non r\u00e9aliste."))
  # Portefeuille collectif (statut : jugement d'expert déclaré).
  lv$portefeuille$type_organisme <- "societe_assurance"    # temporaires individuelles (A132-1) ; diversité avec 01 et 02
  lv$portefeuille$debut_historique <- as.Date("2016-01-01")   # dix ans : accumulation des capitaux non réclamés
  lv$portefeuille$nombre_contrats <- 6L             # volume de test (m14)
  lv$portefeuille$assures_par_contrat <- 250L
  lv$portefeuille$age_entree_min <- 30              # population plus âgée : décès en nombre suffisant
  lv$portefeuille$age_entree_max <- 58
  # Mortalité de Makeham, b doublé par rapport à la v1 : volume de test, non réaliste.
  lv$tables$mortalite$qx_femmes <- .qx_makeham(.ages_mortalite, 0.0002, 0.00002, 1.1)
  lv$tables$mortalite$qx_hommes <- .qx_makeham(.ages_mortalite, 0.0002, 0.00004, 1.1)
  lv$garanties$periode_cotisation <- "anniversaire" # périodes de cotisation non civiles (P3 collectif)
  lv$garanties$deces$majoration_conjoint <- 0.25    # majoration du conjoint sous calcul, familles simulées
  lv$individuels <- list(
    nombre_contrats = 200L,
    derniere_souscription = as.Date("2025-06-01"),  # effets au premier du mois, de debut_historique à cette date
    age_souscription_min = 25, age_souscription_max = 60,
    part_femmes = 0.45, part_conjoint = 0.55, ecart_age_conjoint_max = 5,   # mêmes valeurs que le collectif
    part_prime_unique = 0.4,
    duree_prime_unique_min = 5L, duree_prime_unique_max = 10L,              # années entières
    duree_periodique_min = 10L, duree_periodique_max = 20L,
    part_trimestrielle = 0.5,                       # primes périodiques trimestrielles, sinon annuelles
    capitaux = c(50000, 100000, 150000, 200000, 300000),   # équiprobables
    age_fin_garantie = 70,                          # des contrats prennent fin par l'âge avant leur terme
    taux_resiliation = 0.04,                        # annuel, primes périodiques
    taux_tarif = list(annee = c(2016L, 2020L, 2023L), taux = c(0.015, 0.005, 0.015)),   # trois valeurs d'A132_1
    tarif = list(q0 = 0.0005, q2 = 0.00001, age_ref = 18, chargement = 0.25))       # formule de mortalite_fictive_v1_03
  lv$suites_deces <- list(part_non_reclames = 0.20, # intensités de test
                          part_fixation_differee = 0.50,
                          delai_fixation_differee = 1095)   # jours, moyenne
  # defauts : tous nuls (jeu propre, ADR 0011, point 14), repris de LOI_VRAIE_V1
  lv[c("version", "description", "statut", "portefeuille", "garanties", "individuels", "suites_deces", "tables",
       "cadences", "defauts")]
})

# Graines (convention de GRAINES_V1), dans l'ordre des tirages de la version 2, déclarées sans
# sélection (décision du mainteneur du 11 novembre 2026, option (d), erratum v1.0.11) : aucune
# n'est choisie d'après le résultat d'un critère V ; la recherche de graine suites_deces de la
# règle D3 (onze essais en échec sous 190306 à 190316, puis 190317 retenue à tort : son seul
# dossier de P1 capital_du était déjà payé) est abandonnée et consignée dans la description du
# jeu (.ESSAIS_V1_03).
GRAINES_V1_03 <- list(population = 190301L, famille = 190302L, sinistres = 190303L, information = 190304L,
                      individuels = 190305L, suites_deces = 190306L, defauts = 190400L)

# Phrase d'usage et limites (spécification de B2, § 7.9.1 et § 7.9.5).
.USAGE_V1_03 <- paste(
  "Usage : tests fonctionnels et r\u00e9f\u00e9rences, sans port\u00e9e statistique ; revue sur mesure de I1 (#70).",
  "Limites : celles de v1-modeste-04 pour la part collective (pas de 30 jours, tous les arr\u00eats d\u00e9clar\u00e9s,",
  "d\u00e9lais exponentiels sans queue, volume de test, \u00e2ge de fin de garantie collectif jamais atteint) ;",
  "v\u00e9rit\u00e9 d'un capital non r\u00e9clam\u00e9 = d\u00e9p\u00f4t nominal, revalorisation l\u00e9gale non simul\u00e9e ;",
  "intensit\u00e9s des suites des d\u00e9c\u00e8s et mortalit\u00e9 relev\u00e9e, volume de test ; tarif individuel = formule",
  "d\u00e9clar\u00e9e sur la table fictive, non un tarif de march\u00e9 ; aucun d\u00e9faut inject\u00e9 ; aucun enfant ;",
  "capital pay\u00e9 au nominal par le simulateur, sans la revalorisation l\u00e9gale de la survenance au r\u00e8glement : un",
  "dossier pay\u00e9 de cl\u00f4ture non saisie \u00e0 l'arr\u00eat\u00e9 garde sous capital_dossier un solde \u00e9gal \u00e0 cette revalorisation,",
  "que la v\u00e9rit\u00e9 ne porte pas (\u00e9cart de mod\u00e8le, non une erreur du moteur).")

# Recherche de graine abandonnée (décision du mainteneur du 11 novembre 2026, option (d),
# erratum v1.0.11, qui remplace la règle D3 de l'erratum v1.0.8).
.ESSAIS_V1_03 <- paste(
  "Graines d\u00e9clar\u00e9es sans s\u00e9lection (d\u00e9cision du mainteneur du 11 novembre 2026, option (d), erratum",
  "v1.0.11), suites_deces 190306 comprise ; la recherche de graine de la r\u00e8gle D3 (onze essais en \u00e9chec du",
  "seul crit\u00e8re P1 capital_du, retir\u00e9 de V.3, sous 190306 \u00e0 190316, puis 190317 retenue \u00e0 tort : son",
  "seul dossier de P1 capital_du \u00e9tait d\u00e9j\u00e0 pay\u00e9) est abandonn\u00e9e.")

JEUX_V1$`v1-modeste-06` <- list(
  description = .u8(paste(
    "Jeu propre du capital d\u00e9c\u00e8s et des garanties li\u00e9es : six contrats collectifs (p\u00e9riodes de",
    "cotisation \u00e0 l'anniversaire, majoration du conjoint) et deux cents temporaires d\u00e9c\u00e8s individuelles",
    "\u00e0 prime unique ou p\u00e9riodique ; capitaux non r\u00e9clam\u00e9s et fixations diff\u00e9r\u00e9es, \u00e0 des intensit\u00e9s",
    "de test. declarations.txt : celles de v1-modeste-04.", .USAGE_V1_03, .ESSAIS_V1_03)),
  defauts = list(),
  declarations = list(declarations = list(seuils = .seuils_v1), conventions = .conventions_v1))

# Loi vraie, graines et date de visa d'un jeu : celles de la v1 (intensités de défauts du jeu
# substituées) ; celles de v1-modeste-03 pour v1-modeste-06, de v1-modeste-08 (définies plus bas)
# pour v1-modeste-08 ; date de visa du dictionnaire 1.6 (DATE_VISA_V1_07 pour v1-modeste-07,
# DATE_VISA_V1_08 pour v1-modeste-08).
loi_vraie_v1 <- function(nom) {
  lv <- switch(nom, `v1-modeste-06` = LOI_VRAIE_V1_03, `v1-modeste-08` = LOI_VRAIE_V1_08, LOI_VRAIE_V1)
  for (p in names(JEUX_V1[[nom]]$defauts)) lv$defauts[[p]] <- JEUX_V1[[nom]]$defauts[[p]]
  lv
}
graines_v1 <- function(nom) switch(nom, `v1-modeste-06` = GRAINES_V1_03, `v1-modeste-08` = GRAINES_V1_08, GRAINES_V1)
date_visa_v1 <- function(nom) switch(nom, `v1-modeste-07` = DATE_VISA_V1_07, `v1-modeste-08` = DATE_VISA_V1_08, DATE_VISA_V1_6)

simuler_jeu_v1 <- function(nom, date_visa = date_visa_v1(nom)) {
  j <- JEUX_V1[[nom]]
  provie::simuler_base(loi_vraie_v1(nom), graines_v1(nom), DATE_EXTRACTION_V1, nom = nom, description = j$description,
                       declarations = j$declarations, date_visa = date_visa)
}

# --- Jeu v1-modeste-08 (#280 ; spécification de B4, § A.11 à § A.17 ; M1013) ---------------
# Jeu à rentes de conjoint et d'éducation : loi vraie au format version 3 (§ A.11), base
# LOI_VRAIE_V1_03 (loi de v1-modeste-06, QA8 (a)) avec ses sept graines, plus les sections
# rentes/*, stock/*, garanties/rente_conjoint/* et garanties/rente_education/* et les
# intensités des défauts des rangs 13 à 17 ; chaque valeur ajoutée est un jugement d'expert
# déclaré, sans calibration (§ A.12, QA6 (a), QA7 (a)). Les lignes de v1-modeste-06 sont, dans le
# même ordre, les premières lignes de chaque table de -08 (surensemble, § A.13).
.ages_rentes <- 0:110
.qx_rentes <- function(b) { q <- .qx_makeham(.ages_rentes, 0.0002, b, 1.1); q[length(q)] <- 1; q }
.rente_conjoint_v1_08 <- function(type, taux, vise, non_remariage, periodicite, terme, age_terme = NULL) {
  c(list(type_rente_conjoint = type, taux_rente = taux, conjoint_vise = vise, non_remariage = non_remariage,
         periodicite_prestation = periodicite, terme_prestation = terme, taux_technique_tarif = 0.0125),
    if (!is.null(age_terme)) list(age_terme = age_terme))
}
.rente_education_v1_08 <- function(etudes, handicap, periodicite, terme) {
  c(list(palier_age_min = c(0L, 12L, 18L), palier_age_max = c(11L, 17L, 120L), palier_taux = c(0.10, 0.15, 0.20),
         age_limite = 18, poursuite_etudes = etudes),
    if (etudes) list(age_limite_etudes = 26),
    list(prolongation_handicap = handicap, periodicite_prestation = periodicite, terme_prestation = terme,
         taux_technique_tarif = 0.0125))
}
LOI_VRAIE_V1_08 <- local({
  lv <- LOI_VRAIE_V1_03
  lv$version <- 3L                                  # format version 3 (spécification de B4, § A.11)
  lv$description <- .u8(paste(
    "Portefeuille de v1-modeste-06 (#69), avec des garanties de rente de conjoint et d'éducation sur les six",
    "contrats collectifs et deux contrats de stock (décès de 1996 à 2015, rentes en service) (#280)."))
  lv$statut <- .u8(paste(
    "Jugement d'expert déclaré, sans calibration sur une référence (spécification de B2, § 7.9.3 ;",
    "spécification de B4, § A.12 et § A.13) ; volume de test, non réaliste."))
  # Garanties de rente (§ A.13), groupes : collectif (six contrats de la fenêtre), cs1, cs2.
  lv$garanties$rente_conjoint <- list(
    collectif = .rente_conjoint_v1_08("viagere", 0.20, "marie_pacs_concubin", FALSE, "trimestrielle", "echu"),
    cs1 = .rente_conjoint_v1_08("viagere", 0.20, "marie_pacs", TRUE, "trimestrielle", "echu"),
    cs2 = .rente_conjoint_v1_08("temporaire", 0.15, "marie", FALSE, "mensuelle", "a_echoir", age_terme = 65))
  lv$garanties$rente_education <- list(
    collectif = .rente_education_v1_08(TRUE, TRUE, "trimestrielle", "echu"),
    cs1 = .rente_education_v1_08(TRUE, TRUE, "trimestrielle", "echu"),
    cs2 = .rente_education_v1_08(FALSE, FALSE, "mensuelle", "a_echoir"))
  lv$rentes <- list(
    # Mortalité vraie des bénéficiaires (§ A.12, QA6 (a)) : Makeham de la génération 1950,
    # forcée à 1 à 110 ans, amélioration de 1 % par génération, surmortalité de handicap x 3.
    mortalite = list(age = .ages_rentes, qx_ref_femmes = .qx_rentes(0.00001), qx_ref_hommes = .qx_rentes(0.00002),
                     generation_reference = 1950L, amelioration = 0.01, surmortalite_handicap = 3,
                     repartition_annee = "uniforme"),
    remariage = list(taux_annuel = 0),              # seule valeur admise en B4 (M1024, QA7 (a))
    enfants = list(nombre_probabilites = c(0.4, 0.25, 0.25, 0.1), age_parent_min = 22, age_parent_max = 40,
                   part_femmes = 0.49),
    etudes = list(part_scolarise_16_25 = 0.6, part_apprenti_16_25 = 0.15, part_etudes_age_limite = 0.7,
                  maintien_annuel = 0.75),
    handicap = list(part = 0.03),
    revalorisation = list(annee = 1996:2025,
                          taux = c(rep(0.01, 26L), 0.03, 0.04, 0.02, 0.015),   # 1996 à 2021 : 1 % ; 2022 à 2025
                          taux_futur = 0.01),
    service = list(debut = "mois_suivant_deces", fin_deces = "fin_mois_deces"),
    suspension = list(taux_annuel_conjoint = 0.02, taux_annuel_etudes = 0.15, duree_moyenne_jours = 60),
    cadences = list(declaration_deces_beneficiaire = 45, mise_a_jour = 15))
  lv$stock <- list(
    # Stock (§ A.13, QA14 (a)) : 70 décès uniformes de 1996 à 2015, âge au décès U(30, 62), 25 %
    # de femmes, conjoint pour 70 %, salaire log-normal de médiane 30 000 ; une moitié à CS1,
    # l'autre à CS2 (tirage de probabilité 0,5). Écart d'âge du conjoint : celui du portefeuille
    # (plus ou moins 5 ans). CS2 résilié au 31 décembre 2021 (saisie le 10 janvier 2022).
    nombre_deces = 70L, debut_survenance = as.Date("1996-01-01"), fin_survenance = as.Date("2015-12-31"),
    age_deces_min = 30, age_deces_max = 62, part_femmes = 0.25, part_conjoint = 0.7, ecart_age_conjoint_max = 5,
    salaire_log_moyenne = log(30000), salaire_log_ecart = 0.4, salaire_arrondi = 100, part_premier_contrat = 0.5,
    date_effet = as.Date("1995-01-01"), date_fin_second = as.Date("2021-12-31"), motif_fin_second = "resiliation_adherent",
    date_saisie_fin_second = as.Date("2022-01-10"))
  # Défauts des rangs 13 à 17 (§ A.15) ; rangs 1 à 12 nuls, comme dans v1-modeste-06.
  lv$defauts <- c(lv$defauts, list(manquant_date_naissance_famille = 0.05, manquant_sexe_famille = 0.05,
                                   manquant_taux_tarif = 0.10, fin_service_sans_justificatif = 0.20,
                                   fin_charge_non_enregistree = 0.20))
  lv[c("version", "description", "statut", "portefeuille", "garanties", "individuels", "suites_deces", "rentes", "stock",
       "tables", "cadences", "defauts")]
})

# Graines (§ A.17) : celles de v1-modeste-06, plus enfants, stock_rentes et rentes, déclarées
# sans sélection (précédent du 11 novembre 2026, option (d)).
GRAINES_V1_08 <- list(population = 190301L, famille = 190302L, sinistres = 190303L, information = 190304L,
                      individuels = 190305L, suites_deces = 190306L, enfants = 190307L, stock_rentes = 190308L,
                      rentes = 190309L, defauts = 190400L)
# Date du visa des données de v1-modeste-08 (M188) : visa du mainteneur du 2 décembre 2026.
DATE_VISA_V1_08 <- as.Date("2026-12-02")

# Déclarations de v1-modeste-08 (§ A.17) : celles de v1-modeste-06 (seuils de la v1), plus le seuil
# d07b_mois 6 et les hypothèses des défauts des rentes ; conventions : âge revolu, limite d'âge
# `atteinte` (fins à l'anniversaire, § A.12).
.declarations_v1_08 <- list(
  hypotheses = c(.hypothese("D03a", "regle"),
                 .hypothese("D03b", "assure=M;autre=F;conjoint=oppose_assure;enfant=F"),
                 .hypothese("D03h", "0", "0.0125"),
                 .hypothese("D06", "signalement"),
                 .hypothese("D07c", "signalement")),
  seuils = c(.seuils_v1, list(d07b_mois = 6L)))

JEUX_V1$`v1-modeste-08` <- list(
  description = .u8(paste(
    "Jeu à rentes de conjoint et d'éducation (#280) : part décès identique à v1-modeste-06 (lignes en",
    "tête de table) ; deux contrats de stock (survenances 1996 à 2015, dont un résilié en 2021) ; enfants",
    "simulés ; cinq défauts de rentes (rangs 13 à 17). Usage : tests fonctionnels et références, sans",
    "portée statistique. Limites : remariage absent (M1024) ; aucune régularisation d'indu ; enfants hors",
    "clause du capital décès ; aucune cotisation sur les garanties de rente ; aucune rente pour un capital",
    "non réclamé ; D07a et D10f non simulés.")),
  defauts = list(),
  declarations = list(declarations = .declarations_v1_08,
                      conventions = list(age = "revolu", limite_age = list(regle = "atteinte", age = "revolu"))))
