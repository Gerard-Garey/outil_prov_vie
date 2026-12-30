# Définitions communes aux parts des tests du module `donnees`, tests/unitaires/donnees_*.R (#372) :
# base de référence, assistants et cas construits que plusieurs parts emploient. Sourcé en tête de
# chaque part (source(..., local = TRUE)) ; le package est installé et chargé, le harnais est sourcé,
# `racine` est défini. Ni vérification ni appel de controler_base() ici : il serait refait par chaque
# part (et rejoué autant de fois par tests/controles/invariance_bilan.R).
# Bases construites à la main : une base de référence valide (aucun constat), puis une
# altération par cas, qui déclenche un code de contrôle ou un défaut.

ns <- asNamespace("provie")
# Causes de controles_non_executes rendues par tous les appels de controler_base() de la part,
# relues par verifier_causes() (dernière ligne de chaque part) et par le test d'exhaustivité de
# .RANGS_CAUSES (M185, #36 ; donnees_trois_valeurs.R).
causes_vues <- character(0)
controler_base <- function(...) {
  r <- provie::controler_base(...)
  causes_vues <<- union(causes_vues, r$controles_non_executes$cause)
  r
}
refus_de <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) e)
motif_de <- function(expr) tryCatch({ expr; "aucun" }, refus_provie = function(e) e$motif,
                                    error = function(e) "autre")
# M185, #36 sur les appels d'une part (#372 : les parts tournent dans des processus distincts) :
# toute cause rendue est rangée (.RANGS_CAUSES) ou motif de refus, et les deux causes jamais émises
# ne le sont pas. La couverture des six causes non directes reste vérifiée dans donnees_trois_valeurs.R.
verifier_causes <- function(part) {
  rangee <- causes_vues %in% names(ns$.RANGS_CAUSES)
  motif <- !rangee & causes_vues %in% c(d$controles$code, d$defauts$code)
  verifier_egal(sprintf("M185, #36 (%s) : causes de controles_non_executes de la part toutes rangées ou motifs de refus ; ni non_lisible ni visibilite_non_determinee", part),
                list(causes_vues[!rangee & !motif], intersect(c("non_lisible", "visibilite_non_determinee"), causes_vues)),
                list(character(0), character(0)))
}

# --- Base de référence ------------------------------------------------------------------

d <- dictionnaire()
# Sous-cas lettrés de D07 (dictionnaire 1.6, M660 ; une clé de bilan par sous-cas)
D07S <- c("D07a", "D07b", "D07c")
D <- function(x) as.Date(x)
na_de <- function(type, n) switch(type, character = rep(NA_character_, n), integer = rep(NA_integer_, n),
  numeric = rep(NA_real_, n), logical = rep(NA, n), Date = as.Date(rep(NA_character_, n)))
# Table `table` de n lignes : colonnes du dictionnaire dans leur ordre, valeurs données, NA sinon.
tab <- function(table, ...) {
  v <- list(...)
  col <- d$colonnes[d$colonnes$table == table, , drop = FALSE]
  n <- if (length(v)) max(lengths(v)) else 0L
  df <- as.data.frame(lapply(seq_len(nrow(col)), function(i) {
    x <- v[[col$colonne[i]]]
    if (is.null(x)) na_de(col$type[i], n) else rep_len(x, n)
  }), stringsAsFactors = FALSE)
  names(df) <- col$colonne
  stopifnot(all(names(v) %in% col$colonne))
  df
}
base_ref <- list(
  extraction = tab("extraction", date_extraction = D("2026-12-31"), debut_historique = D("2017-01-01"),
                   type_organisme = "mutuelle", version_dictionnaire = "1.6", devise = "EUR"),
  adherents = tab("adherents", id_adherent = "AD1", secteur_activite = "S1", sante_couplee = TRUE),
  contrats = tab("contrats", id_contrat = c("CT1", "CT2"), nature_contrat = c("collectif_obligatoire", "individuel"),
                 id_adherent = c("AD1", NA), id_assure = c(NA, "AS2"), date_effet = D(c("2015-01-01", "2016-01-01")),
                 date_terme = D(c(NA, "2035-12-31")), mois_echeance = 1L, jour_echeance = 1L, preavis_mois = 2L,
                 tacite_reconduction = TRUE, gestionnaire = "interne", date_debut_gestion = D(c("2015-01-01", "2016-01-01"))),
  garanties_souscrites = tab("garanties_souscrites", id_garantie_souscrite = c("GS1", "GS2", "GS3", "GS4"),
                 id_contrat = c("CT1", "CT1", "CT1", "CT2"), code_garantie = c("deces", "incapacite", "rente_education", "deces"),
                 college = "ensemble", date_effet = D(c("2015-01-01", "2015-01-01", "2015-01-01", "2016-01-01")),
                 type_assiette = c("salaire_reference", "salaire_reference", "salaire_reference", "forfait"),
                 type_franchise = c(NA, "continue", NA, NA), regle_complement = c(NA, "forfaitaire", NA, NA),
                 option_iad = c(FALSE, NA, NA, FALSE),
                 periodicite_prestation = c(NA, "mensuelle", "trimestrielle", NA), terme_prestation = c(NA, "echu", "echu", NA),
                 periodicite_cotisation = "mensuelle", taux_technique_tarif = c(NA, NA, 0.01, 0.02),
                 prolongation_handicap = c(NA, NA, FALSE, NA),
                 clause_type_beneficiaire = c("conjoint_enfants_heritiers", NA, NA, "conjoint_enfants_heritiers"),
                 maintien_deces = c(FALSE, NA, NA, NA)),
  parametres = tab("parametres", id_garantie_souscrite = c("GS1", "GS1", "GS2", "GS3", "GS3", "GS3", "GS4", "GS4"),
                 parametre = c("taux_capital", "age_fin_garantie", "franchise_jours", "taux_rente", "taux_rente",
                               "age_limite", "capital_forfaitaire", "age_fin_garantie"),
                 age_min = c(NA, NA, NA, 0L, 18L, NA, NA, NA), age_max = c(NA, NA, NA, 17L, 25L, NA, NA, NA),
                 valeur = c(2, 67, 90, 0.1, 0.15, 26, 50000, 70)),
  assures = tab("assures", id_assure = c("AS1", "AS2"), sexe = c("F", "M"), date_naissance = D(c("1970-05-10", "1960-01-01")),
                situation_familiale = c("marie", NA), date_situation_familiale = D(c("2015-01-05", NA))),
  affiliations = tab("affiliations", id_affiliation = "AF1", id_assure = "AS1", id_contrat = "CT1", college = "ensemble",
                     type_affiliation = "cotisant", date_debut = D("2015-01-01"), date_saisie = D("2015-01-05"),
                     salaire_reference = 30000, annee_salaire = 2024L, designation = "nominative",
                     date_designation = D("2016-01-01"), sante_organisme = TRUE, structure_cotisation_sante = "famille"),
  famille = tab("famille", id_membre = "ME1", id_assure = "AS1", lien = "enfant", sexe = "M",
                date_naissance = D("2010-03-01"), id_sinistre = "SI1", situation = "scolarise", date_saisie = D("2025-02-01")),
  sinistres = tab("sinistres", id_sinistre = c("SI1", "SI2"), id_assure = "AS1", nature_sinistre = c("deces", "arret_travail"),
                  date_survenance = D(c("2025-01-10", "2024-03-01")), date_declaration = D(c("2025-01-20", "2024-03-05")),
                  date_instruction = D(c("2025-02-01", NA)), canal_declaration = c("beneficiaire", "assure"),
                  gestionnaire = "interne", date_saisie = D(c("2025-01-21", "2024-03-06"))),
  dossiers = tab("dossiers", id_dossier = c("DO1", "DO2", "DO3"), id_sinistre = c("SI1", "SI1", "SI2"),
                 id_garantie_souscrite = c("GS1", "GS3", "GS2"), date_ouverture = D(c("2025-01-22", "2025-02-02", "2024-03-07"))),
  beneficiaires = tab("beneficiaires", id_beneficiaire = "BE1", id_dossier = "DO1", id_membre = "ME1",
                      qualite = "enfant_a_charge", part = 1, date_saisie = D("2025-02-02")),
  rentes = tab("rentes", id_rente = "RE1", id_dossier = "DO2", id_membre = "ME1", date_saisie = D("2025-02-02")),
  evenements = tab("evenements", id_evenement = paste0("EV", 1:6), id_sinistre = c("SI2", "SI2", "SI2", "SI1", "SI1", "SI1"),
                   id_dossier = c(NA, "DO3", NA, "DO1", "DO2", "DO2"), id_rente = c(NA, NA, NA, NA, "RE1", "RE1"),
                   type_evenement = c("entree_incapacite", "ouverture_service", "sortie", "fixation_capital",
                                      "ouverture_service", "fin_service"),
                   date_effet = D(c("2024-03-01", "2024-05-30", "2024-09-01", "2025-02-01", "2025-02-01", "2036-03-01")),
                   date_saisie = D(c("2024-03-06", "2024-06-01", "2024-09-03", "2025-02-02", "2025-02-03", "2025-02-03")),
                   montant = c(NA, 40, NA, 60000, 3000, NA), motif = c(NA, NA, "reprise_travail", NA, NA, "age_limite"),
                   justificatif = c(NA, NA, "certificat_medical", NA, NA, NA)),
  prestations = tab("prestations", id_prestation = c("PR1", "PR2", "PR3"), id_dossier = c("DO3", "DO1", "DO2"),
                    id_rente = c(NA, NA, "RE1"), type_prestation = c("indemnite_journaliere", "capital", "arrerage"),
                    nature_mouvement = "paiement", date_reglement = D(c("2024-07-01", "2025-03-01", "2025-04-01")),
                    debut_periode = D(c("2024-05-30", NA, "2025-01-01")), fin_periode = D(c("2024-06-30", NA, "2025-03-31")),
                    montant = c(1240, 60000, 750), date_saisie = D(c("2024-07-01", "2025-03-01", "2025-04-01"))),
  cotisations = tab("cotisations", id_cotisation = c("CO1", "CO2"), id_garantie_souscrite = "GS1",
                    nature_mouvement = c("emission", "encaissement"), debut_periode = D("2026-01-01"),
                    fin_periode = D("2026-12-31"), date_mouvement = D(c("2026-01-05", "2026-02-01")), montant = 1000),
  catastrophes = tab("catastrophes", id_catastrophe = "CA1", nature_catastrophe = "accident_collectif",
                     date_evenement = D("2026-06-01"), date_saisie = D("2026-06-02")),
  victimes = tab("victimes", id_victime = "VI1", id_catastrophe = "CA1", statut_victime = "blessee", date_saisie = D("2026-06-03")),
  evaluations_gestion = tab("evaluations_gestion", id_evaluation = "EG1", id_dossier = "DO3", montant_restant = 0,
                            date_effet = D("2024-09-01"), date_saisie = D("2024-09-05")),
  designations = tab("designations", id_designation = "DS1", id_affiliation = "AF1", rang = 1L, lien = "enfant",
                     date_naissance = D("2010-03-01"), quote_part = 1, date_saisie = D("2016-01-01")),
  ayants_droit_sante = tab("ayants_droit_sante", id_ayant_droit = "AY1", id_affiliation = "AF1", type = "enfant",
                           sexe = "M", date_naissance = D("2010-03-01"), debut_couverture = D("2015-01-01"),
                           date_saisie = D("2015-01-05"))
)
A <- as.Date("2026-12-31")
A0 <- as.Date("2025-06-30")
# cb() : bilan sans les déclarations attendues hors constat (rubrique conventions, seuils qui
# conditionnent D02c : nombre_lignes NA), présentes dans tout bilan qui n'a pas ces
# déclarations ; elles sont testées à part, sur controler_base() (section D02c et D07 (c)).
sans_requises_hors_constat <- function(r) {
  dr <- r$declarations_requises[!is.na(r$declarations_requises$nombre_lignes), , drop = FALSE]
  rownames(dr) <- NULL
  r$declarations_requises <- dr
  r
}
cb <- function(b, arrete = A, ...) sans_requises_hors_constat(controler_base(b, arrete, ...))
avec <- function(f) { b <- base_ref; f(b) }
# Lignes du bilan pour un code (et une table, une colonne) donnés.
ligne <- function(df, code, table = NULL, colonne = NULL, champ = "code") {
  i <- df[[champ]] %in% code
  if (!is.null(table)) i <- i & df$table == table
  if (!is.null(colonne)) i <- i & (if (is.na(colonne)) is.na(df$colonne) else df$colonne %in% colonne)
  df[i, , drop = FALSE]
}
refus <- function(r, code, table, colonne = NULL) ligne(r$refus_tables, code, table, colonne, "motif")
# Partition (ADR 0010, sixième série, (b) 3) : chaque ligne de controles est dans exactement
# un élément de traitement, ou dans declarations_requises.
# Une même clé (code, table, colonne) peut porter deux lignes de controles sous deux
# traitements (réserve m3) : chaque élément de traitement la porte alors une fois au plus, et
# le nombre de lignes de controles d'une clé égale le nombre de lignes de traitement.
# exclusions, hypotheses_defaut et declarations_requises n'ont ni table ni colonne : une
# ligne de controles qui n'est ni dans refus_tables ni dans signalements doit voir son code
# (motif) dans l'un d'eux ; une clé portée deux fois dans controles (deux traitements) l'est
# au plus une fois par élément (réserve M2 de l'audit).
partition <- function(r) {
  cle <- function(code, table, colonne) paste(code, table, colonne, sep = "|")
  c0 <- cle(r$controles$code, r$controles$table, r$controles$colonne)
  dans <- list(cle(r$refus_tables$motif, r$refus_tables$table, r$refus_tables$colonne),
               cle(r$signalements$code, r$signalements$table, r$signalements$colonne))
  places <- unlist(dans)
  motifs_attente <- unique(c(r$exclusions$motif, r$hypotheses_defaut$motif, r$declarations_requises$motif))
  n_c0 <- table(c0)
  n_pl <- table(factor(places, levels = names(n_c0)))
  code <- sub("\\|.*$", "", names(n_c0))
  reste <- as.vector(n_c0) - as.vector(n_pl)
  !any(vapply(dans, anyDuplicated, 0L) > 0L) && all(places %in% c0) &&
    all(reste == 0L | (reste == 1L & code %in% motifs_attente))
}
# Copie de l'espace de noms dont les fonctions ont la copie pour environnement : un auxiliaire
# remplacé dans la copie est lu par toutes ses fonctions (mutants, points d'accroche).
copie_ns <- function() {
  env <- new.env(parent = ns)
  for (nom in fonctions_de(ns)) {
    g <- get(nom, envir = ns)
    environment(g) <- env
    assign(nom, g, envir = env)
  }
  env
}
ni_present <- function(b) {
  ni <- ns$CONTROLES_NON_IMPLEMENTES
  ni[ni$table %in% names(b), , drop = FALSE]
}

# --- définitions de donnees_regles_et_valeurs.R -------------------------------
sans_candidat <- avec(function(b) { b$garanties_souscrites$code_garantie[3L] <- "rente_conjoint"; b })   # RE1 rente_conjoint
s07 <- list(seuils = list(d07b_mois = 1000L))
multi <- avec(function(b) {
  b$sinistres <- rbind(b$sinistres, b$sinistres[1L, ]); b$assures$sexe[2L] <- ""; b$prestations$montant[1L] <- -5
  b$contrats$date_effet <- as.character(b$contrats$date_effet); b$affiliations$college <- "autre"
  b$parametres$age_min[5L] <- 17L; b$evenements$date_effet[1L] <- as.Date("2027-05-01"); b$victimes <- NULL; b })
pb <- avec(function(b) {
  b$evenements$date_saisie[2L] <- D("2024-05-01")      # saisie avant la date d'effet (ouverture_service)
  b$sinistres$date_saisie[2L] <- D("2024-03-04")       # saisie avant la déclaration
  b$beneficiaires$date_saisie <- D("2025-01-15")       # fille saisie avant son dossier (DO1 : 2025-01-22)
  b$catastrophes$date_saisie <- D("2026-05-31")        # saisie avant l'événement
  b$contrats$date_fin[2L] <- D("2026-12-31"); b$contrats$motif_fin[2L] <- "resiliation_adherent"
  b$contrats$date_saisie_fin[2L] <- D("2015-12-01")    # fin saisie avant l'effet du contrat
  b$prestations$date_saisie[1L] <- NA                  # D03g
  b$affiliations$date_fin <- D("2026-06-30"); b$affiliations$motif_fin <- "depart_entreprise"   # D03g de la fin
  b })
ctx_vue <- function(b, arrete) {
  ctx <- ns$.contexte(b, d, list(date_extraction = A), arrete)
  ns$.initialiser_visibilite(ctx); ns$.regle_prealable(ctx); ns$.construire_vue(ctx)
  ctx
}
excl4 <- function(motif, action = "exclure") {
  data.frame(motif = motif, famille = ns$FAMILLES_CALCUL, action = action, stringsAsFactors = FALSE)
}
valeur_admise <- function(motif) {
  switch(motif, D03b = "assure=M", D03c = "ensemble=30000", D03e = "cat1", D03h = "0", D05 = "motif=refus;decompte=compte",
         D13 = "0.5", "regle")
}
hyp2 <- function(motif, referentiels = ns$REFERENTIELS, valeur = valeur_admise(motif)) {
  lapply(referentiels, function(r) list(motif = motif, referentiel = r, poste = "tous", valeur = valeur))
}
b8 <- avec(function(b) { b$sinistres$date_saisie[1L] <- D("2025-07-15"); b$beneficiaires <- rbind(b$beneficiaires, b$beneficiaires); b })
c9b <- avec(function(b) { b$contrats$date_fin[1L] <- D("2025-03-01"); b$contrats$motif_fin[1L] <- "resiliation_adherent"; b })
o5 <- avec(function(b) { b$prestations$id_dossier[1L] <- "DOX"; b$prestations$date_saisie[1:2] <- NA; b })
dec5 <- list(hypotheses = hyp2("D03g"), exclusions = excl4("D04a", "conserver"), seuils = list(d03g_delai_jours = list(prestations = 0)))
q2 <- avec(function(b) { b$famille$id_sinistre <- NA_character_; b$famille$date_saisie <- as.Date(NA)
                         b$beneficiaires$date_saisie <- as.Date(NA); b })
d12 <- list(evenements = avec(function(b) { b$evenements$date_effet <- as.character(b$evenements$date_effet); b }),
            sinistres = avec(function(b) { b$sinistres$date_declaration <- as.character(b$sinistres$date_declaration); b }),
            dossiers = avec(function(b) { b$dossiers$date_ouverture[1L] <- D("1900-01-01"); b }))
liens_vue <- ns$.liens_visibilite(d)
invariant_vue <- function(r) {
  nd <- r$vue$visibilite_non_determinee
  rt <- r$refus_tables
  p_forme <- rt$motif == "vue_empechee" & grepl(".", rt$origine, fixed = TRUE)
  if (any(rt$motif == "refus_induit" & grepl(".", rt$origine, fixed = TRUE))) return(FALSE)
  justifiee <- vapply(seq_len(nrow(nd)), function(i) {
    m <- nd$motif[i]
    if (m %in% c("D02b", "D03g")) return(is.na(nd$origine[i]) && any(r$declarations_requises$motif == m))
    if (m == "parente_non_determinee") {
      return(is.na(nd$origine[i]) && any(liens_vue$table_cible[liens_vue$table == nd$table[i]] %in% nd$table))
    }
    o <- strsplit(nd$origine[i], ".", fixed = TRUE)[[1L]]
    !is.na(nd$origine[i]) && o[1L] == nd$table[i] && nrow(ligne(rt, m, o[1L], o[2L], "motif")) == 1L
  }, NA)
  identical(r$vue$provisoire, nrow(nd) > 0L || any(p_forme)) && all(rt$portee[p_forme] == "table") && all(justifiee)
}
v33 <- list(
  date_ouverture = d12$dossiers,                                                                        # DO1
  gs_effet = avec(function(b) { b$garanties_souscrites$date_effet[1L] <- D("1900-01-01"); b }),         # GS1
  ev_type = avec(function(b) { b$evenements$type_evenement[1L] <- "zzz"                                 # EV1
                               b$evenements$date_saisie[2L] <- D("2024-05-01"); b }),                   # D02b sur EV2
  ev_motif = avec(function(b) { b$evenements$motif[3L] <- ""; b }),                                     # EV3, chaine_vide
  si_saisie = avec(function(b) { b$sinistres$date_saisie[2L] <- D("2027-01-05"); b }),                  # SI2, D02c
  ct_fin = avec(function(b) { b$contrats$date_fin[1L] <- D("9999-12-31")                                # CT1, partie
                              b$contrats$motif_fin[1L] <- "resiliation_adherent"; b }),
  pr_reglement = avec(function(b) { b$prestations$date_reglement[2L] <- D("1900-01-01"); b }),          # PR2
  co_mouvement = avec(function(b) { b$cotisations$date_mouvement[1L] <- D("1900-01-01"); b }),          # CO1
  si_instruction = avec(function(b) { b$sinistres$date_instruction[1L] <- D("2027-03-01"); b }))        # SI1, partie
nd_de <- function(r) with(r$vue$visibilite_non_determinee, paste(table, colonne, motif, origine, nombre, identifiants))
ctx_complet <- function(b, arrete, declarations = NULL) {
  ctx <- ns$.contexte(b, d, list(date_extraction = A), arrete)
  ctx$declarations <- ns$lire_declarations(declarations, d)
  ctx$conventions <- ns$.lire_conventions(NULL)
  for (f in c(".regle_forme", ".regle_domaine", ".regle_cles", ".refus_induits", ".refus_regle_b", ".regle_p",
              ".construire_vue")) ns[[f]](ctx)
  ctx
}
m6 <- avec(function(b) { b$evenements$motif[2L] <- "zzz"; b$evenements$date_saisie[2L] <- D("2024-05-01")
                         b$evenements$date_effet[2L] <- D("2025-09-01"); b })
inverser_lignes <- function(b) permuter_lignes(b, function(n) rev(seq_len(n)))
permuter_lignes <- function(b, ordre) lapply(b, function(t) {
  if (!is.data.frame(t) || nrow(t) < 2L) return(t)
  x <- t[ordre(nrow(t)), , drop = FALSE]
  rownames(x) <- NULL
  x
})
melanger_lignes <- function(b, graine) {
  etat <- if (exists(".Random.seed", globalenv())) get(".Random.seed", globalenv())
  ancien <- RNGkind()
  on.exit({
    RNGkind(ancien[1L], ancien[2L], ancien[3L])
    if (is.null(etat)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", etat, globalenv())
  })
  set.seed(graine, kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  permuter_lignes(b, function(n) sample.int(n))
}
OPS_CB <- c("which", "match", "unique", "order", "rep", "c", "rbind", "==", "!=", "<=", ">=", "<", ">", "&", "|", "!",
            "is.na", "[[")
travail_cb <- function(b, ...) travail_de(ns$controler_base, b, A, ..., ops = OPS_CB, sous = fonctions_de(ns))
lec <- ns$.LECTURES_REGLE_B
st <- ns$.STRATES_REGLE_B
refus_de_b <- function(r) paste(r$refus_tables$table, r$refus_tables$colonne, r$refus_tables$motif, r$refus_tables$portee,
                                r$refus_tables$identifiants)
cas42 <- list(
  B1 = avec(function(b) { b$evenements$type_evenement[6L] <- "zzz"; b }),
  B2 = avec(function(b) { b$evenements$type_evenement[5L] <- "fixation_capital"; b }),
  B3 = avec(function(b) { b$garanties_souscrites$code_garantie[2L] <- "zzz"; b }),
  B4 = avec(function(b) { b$contrats$nature_contrat[2L] <- "zzz"; b }),
  B5 = avec(function(b) { b$evenements$date_effet[3L] <- D("2027-03-01"); b }),
  B6 = avec(function(b) { b$evenements$motif[6L] <- "zzz"; b }),
  B7 = avec(function(b) { b$beneficiaires$qualite[1L] <- "zzz"; b }))
hd <- "hors_domaine"

# --- définitions de donnees_trois_valeurs.R -------------------------------
cv <- function(regle, age = "revolu") list(limite_age = list(regle = regle, age = age))
nais <- function(dn) avec(function(b) { b$famille$date_naissance <- D(dn); b })
de <- function(dn, ph = FALSE, sit = "scolarise", clos = FALSE, limites = c(age_limite = 26), second = NULL) avec(function(b) {
  b$famille$date_naissance <- D(dn); b$famille$situation <- sit
  g <- b$garanties_souscrites[1L, ]; g$id_garantie_souscrite <- "GS5"; g$code_garantie <- "double_effet"; g$option_iad <- NA
  g$clause_type_beneficiaire <- NA; g$conjoint_vise <- "marie"; g$versement_double_effet <- "global"; g$non_remariage <- FALSE
  g$maintien_double_effet <- FALSE; g$prolongation_handicap <- ph; g$maintien_deces <- NA   # hors du décès (P6)
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  b$parametres <- rbind(b$parametres, tab("parametres", id_garantie_souscrite = "GS5",
                                          parametre = c("taux_capital", names(limites), "taux_revalorisation"),
                                          valeur = c(1, unname(limites), 0)))
  b$dossiers <- rbind(b$dossiers, tab("dossiers", id_dossier = "DO4", id_sinistre = "SI1", id_garantie_souscrite = "GS5",
                                      date_ouverture = D("2025-02-02")))
  if (clos) b$evenements <- rbind(b$evenements, transform(b$evenements[4L, ], id_evenement = "EV9", id_dossier = "DO4",
                                                          type_evenement = "cloture_dossier", montant = NA, motif = "regle"))
  # second décès du conjoint (date d'effet `second`, saisi quatre jours après)
  if (!is.null(second)) b$evenements <- rbind(b$evenements, transform(b$evenements[4L, ], id_evenement = "EV8", id_dossier = "DO4",
                                                                      type_evenement = "second_deces", montant = NA,
                                                                      date_effet = D(second), date_saisie = D(second) + 4,
                                                                      source_information = "courrier"))
  b })
etudes <- c(age_limite = 26, age_limite_etudes = 28)
sans_limite_re1 <- avec(function(b) { b$parametres <- b$parametres[!(b$parametres$parametre %in% "age_limite"), ]; b })
deux_etudes_do4 <- local({
  b <- de("1999-03-01", sit = "apprenti", limites = etudes)
  b$parametres <- rbind(b$parametres[!(b$parametres$parametre %in% "age_limite_etudes"), ],
                        tab("parametres", id_garantie_souscrite = "GS5", parametre = "age_limite_etudes", age_min = c(0L, 18L),
                            age_max = c(17L, 120L), valeur = c(28, 30)))
  b })
deux_enfants_do4 <- function(dn1) {
  b <- deux_etudes_do4
  b$famille <- rbind(transform(b$famille, date_naissance = D(dn1), situation = "autre"),
                     transform(b$famille, id_membre = "ME2", date_naissance = D("1999-03-01"), situation = "apprenti"))
  b
}
cv34 <- list(age = "revolu", limite_age = list(regle = "atteinte", age = "revolu"))
s34 <- function(n) list(seuils = list(d07b_mois = n))
ev34 <- function(b, ...) { b$evenements <- rbind(b$evenements, tab("evenements", ...)); b }
co34 <- function(r, code) { x <- ligne(r$controles, code); paste(x$table, x$detection, x$identifiants) }
ne34 <- function(r, code) { x <- ligne(r$controles_non_executes, code); paste(x$table, x$colonne, x$cause) }
rq34 <- function(r, code) {
  x <- r$declarations_requises[r$declarations_requises$motif %in% code, , drop = FALSE]
  paste(x$rubrique, x$cle, x$traitements_admis, x$nombre_lignes)
}
eteinte34 <- avec(function(b) { b$evenements$date_effet[6L] <- D("2026-01-01"); b })
pr_nd34 <- avec(function(b) {
  b$prestations <- rbind(b$prestations, tab("prestations", id_prestation = "PR4", id_dossier = "DO2", id_rente = "RE1", type_prestation = "arrerage",
                                            nature_mouvement = "paiement", date_reglement = D("2025-06-01"), debut_periode = D("2025-04-01"),
                                            fin_periode = D("2025-06-30"), montant = 750, date_saisie = D(NA)))
  b })
inc34 <- avec(function(b) { b$evenements <- b$evenements[-3L, ]; b })   # DO3 incapacite en service (sans sortie)
inv34 <- avec(function(b) {
  b$garanties_souscrites <- rbind(b$garanties_souscrites, tab("garanties_souscrites", id_garantie_souscrite = "GS5", id_contrat = "CT1",
    code_garantie = "invalidite", college = "ensemble", date_effet = D("2015-01-01"), type_assiette = "salaire_reference",
    regle_complement = "forfaitaire", periodicite_prestation = "mensuelle", terme_prestation = "echu", periodicite_cotisation = "mensuelle"))
  b$dossiers <- rbind(b$dossiers, tab("dossiers", id_dossier = "DO4", id_sinistre = "SI2", id_garantie_souscrite = "GS5",
                                      date_ouverture = D("2024-09-02")))
  b$rentes <- rbind(b$rentes, tab("rentes", id_rente = "RE2", id_dossier = "DO4", date_saisie = D("2024-09-02")))
  ev34(b, id_evenement = "EV8", id_sinistre = "SI2", id_dossier = "DO4", id_rente = "RE2", type_evenement = "ouverture_service",
       date_effet = D("2024-09-02"), date_saisie = D("2024-09-03"), montant = 5000)
})
membre34 <- avec(function(b) {
  b$famille$id_assure_membre <- "AS2"
  b$sinistres <- rbind(b$sinistres, tab("sinistres", id_sinistre = "SI3", id_assure = "AS2", nature_sinistre = "deces",
    date_survenance = D("2026-03-01"), date_declaration = D("2026-03-05"), canal_declaration = "beneficiaire", gestionnaire = "interne",
    date_saisie = D("2026-03-06")))
  b
})
de34 <- function(dossier_rente) avec(function(b) {
  b$garanties_souscrites <- rbind(b$garanties_souscrites, tab("garanties_souscrites", id_garantie_souscrite = c("GS6", "GS7"), id_contrat = "CT1",
    code_garantie = c("double_effet", "rente_conjoint"), college = "ensemble", date_effet = D("2015-01-01"),
    type_assiette = "salaire_reference", periodicite_prestation = c(NA, "trimestrielle"), terme_prestation = c(NA, "echu"),
    periodicite_cotisation = "mensuelle", versement_double_effet = c("global", NA), non_remariage = FALSE,
    prolongation_handicap = c(FALSE, NA), maintien_double_effet = c(TRUE, NA), type_rente_conjoint = c(NA, "viagere"),
    conjoint_vise = "marie"))
  b$dossiers <- rbind(b$dossiers, tab("dossiers", id_dossier = c("DO5", "DO6"), id_sinistre = "SI1", id_garantie_souscrite = c("GS6", "GS7"),
                                      date_ouverture = D("2025-02-02")))
  b$famille <- rbind(b$famille, tab("famille", id_membre = "ME2", id_assure = "AS1", lien = "conjoint", sexe = "M",
                                    date_naissance = D("1968-01-01"), id_sinistre = "SI1", date_saisie = D("2025-02-01")))
  b$rentes <- rbind(b$rentes, tab("rentes", id_rente = "RE3", id_dossier = dossier_rente, id_membre = "ME2", date_saisie = D("2025-02-03")))
  ev34(b, id_evenement = c("EV8", "EV9"), id_sinistre = "SI1", id_dossier = c(dossier_rente, "DO5"), id_rente = c("RE3", NA),
       type_evenement = c("ouverture_service", "second_deces"), date_effet = D(c("2025-02-03", "2026-02-01")),
       date_saisie = D(c("2025-02-04", "2026-02-05")), montant = c(2000, NA), source_information = c(NA, "courrier"))
})
iii34 <- avec(function(b) {
  b$rentes <- rbind(b$rentes, tab("rentes", id_rente = "RE4", id_dossier = "DO2", id_membre = "ME1", date_saisie = D("2025-02-02")))
  ev34(b, id_evenement = c("EV8", "EV9"), id_sinistre = "SI1", id_dossier = "DO2", id_rente = "RE4",
       type_evenement = c("ouverture_service", "fin_service"), date_effet = D(c("2025-02-01", "2026-01-01")),
       date_saisie = D(c("2025-02-03", "2026-01-05")), montant = c(3000, NA), motif = c(NA, "deces_beneficiaire"),
       justificatif = c(NA, "acte_deces"))
})
d08_34 <- function(survenance = "2024-10-15", delai = 60, motif = "reprise_travail") avec(function(b) {
  b$evenements$motif[3L] <- motif
  b$sinistres <- rbind(b$sinistres, tab("sinistres", id_sinistre = "SI3", id_assure = "AS1", nature_sinistre = "arret_travail",
    date_survenance = D(survenance), date_declaration = D(survenance) + 1, canal_declaration = "assure", gestionnaire = "interne",
    date_saisie = D(survenance) + 2))
  if (!is.na(delai)) {
    b$parametres <- rbind(b$parametres, tab("parametres", id_garantie_souscrite = "GS2", parametre = "delai_rechute_jours", valeur = delai))
  }
  b
})
fs34 <- function(b, effet = "2026-02-01", saisie = "2026-02-05") {
  ev34(b, id_evenement = "EV10", id_sinistre = "SI1", id_dossier = "DO6", id_rente = "RE3", type_evenement = "fin_service",
       date_effet = D(effet), date_saisie = D(saisie), motif = "deces_beneficiaire", justificatif = "acte_deces")
}
sans_sd34 <- function(b) { b$evenements <- b$evenements[b$evenements$id_evenement != "EV9", ]; b }
aff34 <- function(b, ...) { x <- list(...); for (n in names(x)) b$affiliations[[n]] <- x[[n]]; b }
fin_aff34 <- function(b, fin, saisie, motif = "depart_entreprise") aff34(b, date_fin = D(fin), motif_fin = motif, date_saisie_fin = D(saisie))
# maintien de la garantie décès : AF1 finie le 2024-12-31 ; SI2 (arrêt de travail de AS1 survenu le
# 2024-03-01, pendant AF1) en cours ou non à cette fin ; `maintien` : maintien_deces de GS1 (garantie
# deces de CT1, collège ensemble ; FALSE dans base_ref ; TRUE : taux du tarif requis, 0,01)
maint34 <- function(sortie = NULL, maintien = FALSE) {
  b <- fin_aff34(base_ref, "2024-12-31", "2025-01-05")
  if (is.null(sortie)) b$evenements <- b$evenements[b$evenements$id_evenement != "EV3", ] else b$evenements$date_effet[3L] <- D(sortie)
  if (isTRUE(maintien)) b$garanties_souscrites$taux_technique_tarif[1L] <- 0.01
  b$garanties_souscrites$maintien_deces[1L] <- maintien
  b
}
mm34 <- function(sortie = NULL) maint34(sortie, maintien = TRUE)
cadres34 <- function(b) within(b, {
  garanties_souscrites <- rbind(garanties_souscrites, transform(garanties_souscrites[1L, ], id_garantie_souscrite = "GS5",
                                                                 college = "cadres"))
  parametres <- rbind(parametres, transform(parametres[parametres$id_garantie_souscrite == "GS1", ], id_garantie_souscrite = "GS5"))
  dossiers$id_garantie_souscrite[1L] <- "GS5"
})
af2_34 <- function(b, debut = "2020-01-01", saisie = debut) within(b, affiliations <- rbind(affiliations,
  transform(affiliations, id_affiliation = "AF2", college = "cadres", date_debut = D(debut), date_saisie = D(saisie))))
cadres_m34 <- function(maintien) within(af2_34(cadres34(base_ref)), {
  affiliations$date_fin[2L] <- D("2024-12-31"); affiliations$motif_fin[2L] <- "depart_entreprise"
  affiliations$date_saisie_fin[2L] <- D("2025-01-05")
  affiliations$date_debut[1L] <- D("2025-01-01")
  evenements <- evenements[evenements$id_evenement != "EV3", ]
  garanties_souscrites$maintien_deces[5L] <- maintien
  garanties_souscrites$taux_technique_tarif[5L] <- if (maintien) 0.01 else NA
})
d14_34 <- function(conjoint_vise = "marie", lien = "conjoint", effet = "2015-01-01", age_limite = 18) avec(function(b) {
  b$garanties_souscrites <- rbind(b$garanties_souscrites, tab("garanties_souscrites", id_garantie_souscrite = "GS6", id_contrat = "CT1",
    code_garantie = "double_effet", college = "ensemble", date_effet = D(effet), type_assiette = "salaire_reference",
    periodicite_cotisation = "mensuelle", versement_double_effet = "global", non_remariage = FALSE, prolongation_handicap = FALSE,
    maintien_double_effet = TRUE, conjoint_vise = conjoint_vise))
  if (!is.na(age_limite)) {
    b$parametres <- rbind(b$parametres, tab("parametres", id_garantie_souscrite = "GS6", parametre = "age_limite", valeur = age_limite))
  }
  b$famille <- rbind(b$famille, tab("famille", id_membre = "ME2", id_assure = "AS1", lien = lien, sexe = "M",
                                    date_naissance = D("1968-01-01"), id_sinistre = "SI1", date_saisie = D("2025-02-01")))
  b
})

# --- définitions de donnees_vue_et_kleene_g1.R -------------------------------
ctx_v105 <- function(b, arrete) {
  ctx <- ns$.contexte(b, d, list(date_extraction = A), arrete)
  ctx$declarations <- ns$lire_declarations(NULL, d)
  ctx$conventions <- ns$.lire_conventions(NULL)
  for (f in c(".regle_forme", ".regle_domaine", ".regle_cles", ".refus_induits", ".refus_regle_b", ".regle_p",
              ".construire_vue")) ns[[f]](ctx)
  ctx
}
sites_v105 <- list()
parcourir_v105 <- function(x) {
  if (!is.call(x)) return(invisible(NULL))
  if (identical(x[[1L]], as.name(".regle_vue"))) sites_v105[[length(sites_v105) + 1L]] <<- match.call(ns$.regle_vue, x)
  for (i in seq_along(x)[-1L]) if (is.call(x[[i]])) parcourir_v105(x[[i]])
}
for (x in parse(file.path(racine, "R", "donnees.R"), keep.source = FALSE)) parcourir_v105(x)
litteral_v105 <- function(x) if (is.character(x)) x else if (identical(x, quote(NA_character_))) NA_character_ else NULL
ecarte_v105 <- function(cause, det = character(0)) list(det = det, ne = cause)
detecte_v105 <- function(det) list(det = det, ne = character(0))
# (15) oracles par simulation (constat de simulation : nombre de cas tiré, graine locale
# 20261125 sous le générateur de outils::avec_graine(), état global rétabli) : verdict du noyau
# (.verdict3() sur les domaines représentatifs, ou règle exécutée) contre une énumération du
# domaine entier (dense : chaque valeur ; pour deux dates inconnues de D02c, grille de 61 jours,
# où l'oracle ne peut qu'ignorer une région étroite : le noyau doit alors contenir son verdict).
avec_graine_v105 <- function(expr) ns$avec_graine(20261125L, expr)
verdict_v105 <- function(v) if (all(v)) TRUE else if (!any(v)) FALSE else NA
d11c_v105 <- function(debut2, fin2 = NA) avec(function(b) {
  g5 <- b$garanties_souscrites[1L, ]; g5$id_garantie_souscrite <- "GS5"; g5$college <- "cadres"
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g5)
  x <- b$affiliations[rep(1L, 4L), ]
  x$id_affiliation <- paste0("AF", 1:4); x$id_assure <- c("AS1", "AS1", "AS2", "AS2")
  x$college <- c("ensemble", "cadres", "ensemble", "cadres")
  x$date_debut <- D(c("2015-01-01", debut2, "2015-01-01", "2016-01-01"))
  x$date_fin <- D(c("2016-12-31", fin2, NA, NA))
  x$date_saisie_fin <- D(c("2017-01-05", if (is.na(fin2)) NA else "2017-01-05", NA, NA))
  x$motif_fin <- c("autre", if (is.na(fin2)) NA else "autre", NA, NA)
  b$affiliations <- x
  b
})

# --- définitions de donnees_kleene_g2b_et_fin.R -------------------------------
ev7 <- function(b, sinistre = "SI2") {
  x <- b$evenements[1L, ]; x$id_evenement <- "EV7"; x$id_sinistre <- sinistre; x$type_evenement <- "passage_invalidite"
  x$date_effet <- D("2024-06-01"); x$date_saisie <- D("2024-06-02"); x$categorie_invalidite <- 1L
  b$evenements <- rbind(b$evenements, x)
  b
}
sd_v105 <- function(f = identity, assure = "AS1") avec(function(b) {
  s3 <- b$sinistres[2L, ]; s3$id_sinistre <- "SI3"; s3$id_assure <- assure; b$sinistres <- rbind(b$sinistres, s3)
  b <- ev7(b, "SI3")
  g5 <- b$garanties_souscrites[2L, ]; g5$id_garantie_souscrite <- "GS5"; g5$code_garantie <- "invalidite"; g5$type_franchise <- NA
  g5$regle_complement <- NA
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g5)
  f(b)
})
# (6) oracles par simulation (constat de simulation ; graine 20261125 sous outils::avec_graine()) :
# noyaux d'une copie de l'espace de noms sur un contexte simulé (valeurs, cellules inconnues,
# lignes non déterminées, parties de fin données ; plages de dates réduites à 15 jours), contre
# l'énumération exhaustive de chaque cellule inconnue (dates : chaque jour de la plage, et
# l'absence d'une colonne facultative ; codes : le domaine ; collège opaque : a, b et deux valeurs
# neuves ; présence et partie : vrai, faux ; limite d'âge : 0 à 30) : verdict et cellules
# pertinentes (une cellule est pertinente si, les autres fixées, le verdict varie avec elle seule)
# égaux, une seule cellule variant, y compris quand la cellule comparée est elle-même inconnue.
env_g2b <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_g2b
  assign(nom, g0, envir = env_g2b)
}
jours_g2b <- function(debut) as.numeric(D(debut)) + 0:14
plages_g2b <- list("famille.date_naissance" = range(jours_g2b("2007-01-01")))
env_g2b$.plage_date3 <- function(ctx, table, colonne) {
  p <- plages_g2b[[paste(table, colonne, sep = ".")]]
  if (is.null(p)) range(jours_g2b("2025-01-01")) else p
}
env_g2b$.valeurs <- function(ctx, table, colonne) ctx$base[[table]][[colonne]]
env_g2b$.lignes_refusees <- function(ctx, table, colonne) ctx$inc[[paste(table, colonne, sep = ".")]]
env_g2b$.inconnu <- function(ctx, table, colonne) seq_len(NROW(ctx$base[[table]])) %in% ctx$inc[[paste(table, colonne, sep = ".")]]
env_g2b$.nd_vue <- function(ctx, table) if (is.null(ctx$nd[[table]])) rep(FALSE, NROW(ctx$base[[table]])) else ctx$nd[[table]]
env_g2b$.vue_totale <- function(ctx) length(ctx$parties) == 0L
env_g2b$.visibilite_a <- function(ctx, mode = "vue") list(parties = ctx$parties)
env_g2b$.famille_en_jeu <- function(ctx) env_g2b$.nd_vue(ctx, "famille")
ctx_g2b <- function(base, inc = list(), nd = list(), parties = list(), arrete = A) {
  ctx <- new.env()
  ctx$base <- base; ctx$dico <- d; ctx$arrete <- arrete; ctx$date_extraction <- A; ctx$inc <- inc; ctx$nd <- nd
  ctx$parties <- parties; ctx$lignes_nd <- list(); ctx$inutilisable <- list(); ctx$ordre_codes <- ns$.ordre_codes(d)
  ctx$refus_pv <- list(tables = list(), colonnes = list())
  ctx$retenu <- lapply(base, function(x) rep(TRUE, nrow(x)))
  for (t in names(nd)) ctx$retenu[[t]] <- !nd[[t]]
  ctx
}
# énumération : `cel` (identifiant .arbre3() -> domaine), `verdict(g)` vectoriel sur la grille
enum_g2b <- function(cel, verdict) {
  g <- if (length(cel) > 0L) expand.grid(cel, stringsAsFactors = FALSE, KEEP.OUT.ATTRS = FALSE) else data.frame(x = 1)
  v <- rep_len(verdict(g) %in% TRUE, nrow(g))
  o <- verdict_v105(v)
  if (!is.na(o)) return(list(v = o, pert = character(0)))
  pert <- names(cel)[vapply(names(cel), function(nm) {
    autres <- setdiff(names(cel), nm)
    if (length(autres) == 0L) return(length(unique(v)) > 1L)
    k <- do.call(paste, c(lapply(g[autres], as.character), sep = "\r"))
    any(tapply(v, k, function(z) length(unique(z)) > 1L))
  }, NA)]
  list(v = o, pert = sort(pert))
}
# valeur d'une cellule dans la grille (connue : `x`)
val_g2b <- function(g, id, x) if (id %in% names(g)) g[[id]] else rep_len(x, nrow(g))
egal_g2b <- function(x, y) identical(list(x$v, sort(as.character(x$pert))), list(y$v, sort(as.character(y$pert))))
J <- jours_g2b("2025-01-01")
dom_code_g2b <- ns$.domaine3(list(dico = d), "garanties_souscrites", "code_garantie")
# tirage de 0 à `max` cellules parmi `cand`
tirer_g2b <- function(cand, max) cand[sample.int(length(cand))][seq_len(sample(0:max, 1L))]
# cellules pertinentes d'une ligne `l` d'un verdict (index_pertinent), en identifiants .arbre3()
pert_ip <- function(ip, l) sort(unlist(lapply(names(ip), function(k) if (length(ip[[k]][[l]]) > 0L) paste0(k, "\r", ip[[k]][[l]]))))
# (6c) D10c (.verdict_d10c()) : DO2 (rente_education, GS3) et, une fois sur deux, DO1 (GS1) de SI1 ;
# GS1 décès (effet, fin) et GS3 (effet borne basse) du contrat C1 ; cellules tirées parmi la
# survenance, les codes de GS1 et GS3 (cellule partagée par « vise » et « décès souscrit »),
# l'effet et la fin de GS1, l'effet de GS3, la présence de DO1 (trois au plus)
rentes_g2b <- c("rente_conjoint", "rente_education", "double_effet")
sim_d10c <- function(nb) avec_graine_v105(vapply(seq_len(nb), function(k) {
  avec_do1 <- runif(1L) < 0.5
  e1 <- sample(J, 1L)
  gs <- data.frame(id_garantie_souscrite = c("G1", "G3"), id_contrat = "C1", code_garantie = c("deces", "rente_education"),
                   college = "a", date_effet = c(e1, min(J)), date_fin = c(if (runif(1L) < 0.5) NA else min(e1 + sample(0:8, 1L), max(J)), NA),
                   stringsAsFactors = FALSE)
  dos <- data.frame(id_dossier = c("DO1", "DO2"), id_sinistre = "SI1", id_garantie_souscrite = c("G1", "G3"), stringsAsFactors = FALSE)
  if (!avec_do1) dos <- dos[2L, ]
  l <- nrow(dos)
  s0 <- sample(J, 1L)
  base <- list(sinistres = data.frame(id_sinistre = "SI1", date_survenance = s0, stringsAsFactors = FALSE), dossiers = dos,
               garanties_souscrites = gs)
  cel <- tirer_g2b(c("s", "code1", "code3", "effet1", "fin1", "effet3", if (avec_do1) "p"), 3L)
  inc <- list(); nd <- list(dossiers = rep(FALSE, l)); doms <- list()
  ajouter <- function(tc, j, dom) { inc[[tc]] <<- c(inc[[tc]], j); doms[[paste0(tc, "\r", j)]] <<- dom }
  for (z in cel) switch(z, s = ajouter("sinistres.date_survenance", 1L, J), code1 = ajouter("garanties_souscrites.code_garantie", 1L, dom_code_g2b),
                        code3 = ajouter("garanties_souscrites.code_garantie", 2L, dom_code_g2b), effet1 = ajouter("garanties_souscrites.date_effet", 1L, J),
                        fin1 = ajouter("garanties_souscrites.date_fin", 1L, c(J, NA)), effet3 = ajouter("garanties_souscrites.date_effet", 2L, J),
                        p = { nd$dossiers[1L] <- TRUE; doms[["dossiers\r1"]] <- c(TRUE, FALSE) })
  ctx <- ctx_g2b(base, inc, nd)
  r <- env_g2b$.verdict_d10c(ctx, character(0))
  noyau <- list(v = as.vector(r)[l], pert = pert_ip(attr(r, "index_pertinent"), l))
  o <- enum_g2b(doms, function(g) {
    s <- val_g2b(g, "sinistres.date_survenance\r1", s0)
    code <- function(j) val_g2b(g, paste0("garanties_souscrites.code_garantie\r", j), gs$code_garantie[j])
    ver <- function(j) {
      ef <- val_g2b(g, paste0("garanties_souscrites.date_effet\r", j), gs$date_effet[j])
      fi <- val_g2b(g, paste0("garanties_souscrites.date_fin\r", j), gs$date_fin[j])
      code(j) == "deces" & ef <= s & (is.na(fi) | fi >= s)
    }
    deces <- code(2L) == "deces" | (if (avec_do1) val_g2b(g, "dossiers\r1", TRUE) & code(1L) == "deces" else FALSE)
    code(2L) %in% rentes_g2b & (ver(1L) | ver(2L)) & !deces
  })
  egal_g2b(noyau, o)
}, NA))
# (6d) D10d (.verdict_d10d()) : passage EV1 de SI1 (AS1) ; DO1 (GS2) retenu, non déterminé ou
# absent ; GS2 (C1, invalidite, effet, fin) ; AF1 (AS1, C1, a, début, fin) ; cellules tirées parmi
# le type de EV1, la survenance, le code, l'effet et la fin de GS2, le début, la fin et la présence
# de AF1 (trois au plus)
dom_type_g2b <- ns$.domaine3(list(dico = d), "evenements", "type_evenement")
sim_d10d <- function(nb) avec_graine_v105(vapply(seq_len(nb), function(k) {
  etat_do1 <- sample(c("retenu", "nd", "absent"), 1L)
  e2 <- sample(J, 1L); da <- sample(J, 1L)
  gs <- data.frame(id_garantie_souscrite = "G2", id_contrat = "C1", code_garantie = sample(c("invalidite", "incapacite"), 1L, prob = c(0.8, 0.2)),
                   college = "a", date_effet = e2, date_fin = if (runif(1L) < 0.5) NA else min(e2 + sample(0:8, 1L), max(J)),
                   stringsAsFactors = FALSE)
  af <- data.frame(id_affiliation = "AF1", id_assure = "AS1", id_contrat = "C1", college = "a", date_debut = da,
                   date_fin = if (runif(1L) < 0.5) NA else min(da + sample(0:8, 1L), max(J)), stringsAsFactors = FALSE)
  dos <- data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G2", stringsAsFactors = FALSE)[etat_do1 != "absent", , drop = FALSE]
  s0 <- sample(J, 1L)
  base <- list(evenements = data.frame(id_evenement = "EV1", id_sinistre = "SI1", type_evenement = "passage_invalidite", stringsAsFactors = FALSE),
               sinistres = data.frame(id_sinistre = "SI1", id_assure = "AS1", date_survenance = s0, stringsAsFactors = FALSE),
               dossiers = dos, garanties_souscrites = gs, affiliations = af)
  cel <- tirer_g2b(c("type", "s", "code2", "effet2", "fin2", "debut", "fina", "pa"), 3L)
  inc <- list(); nd <- list(dossiers = rep(etat_do1 == "nd", nrow(dos)), affiliations = FALSE); doms <- list()
  if (etat_do1 == "nd") doms[["dossiers\r1"]] <- c(TRUE, FALSE)
  ajouter <- function(tc, j, dom) { inc[[tc]] <<- c(inc[[tc]], j); doms[[paste0(tc, "\r", j)]] <<- dom }
  for (z in cel) switch(z, type = ajouter("evenements.type_evenement", 1L, dom_type_g2b), s = ajouter("sinistres.date_survenance", 1L, J),
                        code2 = ajouter("garanties_souscrites.code_garantie", 1L, dom_code_g2b), effet2 = ajouter("garanties_souscrites.date_effet", 1L, J),
                        fin2 = ajouter("garanties_souscrites.date_fin", 1L, c(J, NA)), debut = ajouter("affiliations.date_debut", 1L, J),
                        fina = ajouter("affiliations.date_fin", 1L, c(J, NA)),
                        pa = { nd$affiliations <- TRUE; doms[["affiliations\r1"]] <- c(TRUE, FALSE) })
  ctx <- ctx_g2b(base, inc, nd)
  r <- env_g2b$.verdict_d10d(ctx, character(0))
  noyau <- list(v = as.vector(r)[1L], pert = pert_ip(attr(r, "index_pertinent"), 1L))
  o <- enum_g2b(doms, function(g) {
    s <- val_g2b(g, "sinistres.date_survenance\r1", s0)
    v <- function(tc, x) val_g2b(g, paste0(tc, "\r1"), x)
    fi <- v("garanties_souscrites.date_fin", gs$date_fin)
    inv <- v("garanties_souscrites.code_garantie", gs$code_garantie) == "invalidite" & v("garanties_souscrites.date_effet", e2) <= s &
      (is.na(fi) | fi >= s)
    fa <- v("affiliations.date_fin", af$date_fin)
    cov <- val_g2b(g, "affiliations\r1", TRUE) & v("affiliations.date_debut", da) <= s & (is.na(fa) | s <= fa)
    couvert <- switch(etat_do1, retenu = inv, absent = cov & inv, nd = (val_g2b(g, "dossiers\r1", TRUE) & inv) |
                        (!val_g2b(g, "dossiers\r1", TRUE) & cov & inv))
    v("evenements.type_evenement", "passage_invalidite") == "passage_invalidite" & !couvert
  })
  egal_g2b(noyau, o)
}, NA))
la_g2b <- list(regle = "atteinte", age = "revolu")
J_n <- jours_g2b("2007-01-01")
sim_d14 <- function(nb) avec_graine_v105(vapply(seq_len(nb), function(k) {
  s0 <- sample(J, 1L); b0 <- sample(J_n, 1L); e6 <- sample(J, 1L)
  dd0 <- if (runif(1L) < 0.6) NA else sample(J, 1L)
  cv0 <- sample(c("marie", "marie_pacs", "marie_pacs_concubin"), 1L)
  lien0 <- sample(c("conjoint", "concubin"), 1L, prob = c(0.75, 0.25))
  base <- list(sinistres = data.frame(id_sinistre = "SI1", nature_sinistre = "deces", date_survenance = s0, date_instruction = as.numeric(D("2025-02-01")),
                                      stringsAsFactors = FALSE),
               dossiers = data.frame(id_dossier = "DO1", id_sinistre = "SI1", id_garantie_souscrite = "G1", stringsAsFactors = FALSE),
               garanties_souscrites = data.frame(id_garantie_souscrite = c("G1", "G6"), id_contrat = "C1", code_garantie = c("deces", "double_effet"),
                                                 college = "a", date_effet = c(min(J), e6), date_fin = NA, conjoint_vise = c(NA, cv0),
                                                 prolongation_handicap = c(NA, FALSE), stringsAsFactors = FALSE),
               parametres = data.frame(id_garantie_souscrite = "G6", parametre = "age_limite", valeur = 18, stringsAsFactors = FALSE),
               famille = data.frame(id_membre = c("ME1", "ME2"), id_sinistre = "SI1", lien = c("enfant", lien0), date_naissance = c(b0, as.numeric(D("1968-01-01"))),
                                    situation = c("scolarise", NA), date_deces = c(NA, dd0), stringsAsFactors = FALSE))
  cel <- tirer_g2b(c("s", "b", "sit", "dd", "lien", "p", "cv", "effet6", "valeur", "code1"), 3L)
  inc <- list(); nd <- list(famille = c(FALSE, FALSE)); doms <- list()
  ajouter <- function(tc, j, dom) { inc[[tc]] <<- c(inc[[tc]], j); doms[[paste0(tc, "\r", j)]] <<- dom }
  for (z in cel) switch(z, s = ajouter("sinistres.date_survenance", 1L, J), b = ajouter("famille.date_naissance", 1L, J_n),
                        sit = ajouter("famille.situation", 1L, ns$.domaine3(list(dico = d), "famille", "situation")),
                        dd = ajouter("famille.date_deces", 2L, c(J, NA)), lien = ajouter("famille.lien", 2L, ns$.domaine3(list(dico = d), "famille", "lien")),
                        p = { nd$famille[2L] <- TRUE; doms[["famille\r2"]] <- c(TRUE, FALSE) },
                        cv = ajouter("garanties_souscrites.conjoint_vise", 2L, ns$.domaine3(list(dico = d), "garanties_souscrites", "conjoint_vise")),
                        effet6 = ajouter("garanties_souscrites.date_effet", 2L, J), valeur = ajouter("parametres.valeur", 1L, 0:30),
                        code1 = ajouter("garanties_souscrites.code_garantie", 1L, dom_code_g2b))
  ctx <- ctx_g2b(base, inc, nd)
  x <- env_g2b$.verdict_d14_3(ctx, la_g2b, FALSE)
  noyau <- list(v = x$v[1L], pert = sort(x$pert[[1L]]))
  vise <- ns$.LIENS_CONJOINT_VISE
  o <- enum_g2b(doms, function(g) {
    v <- function(id, x) val_g2b(g, id, x)
    s <- v("sinistres.date_survenance\r1", s0); b <- v("famille.date_naissance\r1", b0); st <- v("famille.situation\r1", "scolarise")
    dd <- v("famille.date_deces\r2", dd0); li <- v("famille.lien\r2", lien0); cv <- v("garanties_souscrites.conjoint_vise\r2", cv0)
    code1 <- v("garanties_souscrites.code_garantie\r1", "deces"); L <- v("parametres.valeur\r1", 18)
    conj <- v("famille\r2", TRUE) & (is.na(dd) | dd >= s) & vapply(seq_len(nrow(g)), function(i) li[i] %in% vise[[cv[i]]], NA)
    age <- ns$calculer_age(structure(b, class = "Date"), structure(s, class = "Date"), "revolu")
    enf <- st %in% "a_naitre" | b > s | (!is.na(age) & age < L)
    ver6 <- v("garanties_souscrites.date_effet\r2", e6) <= s
    code1 == "deces" & ver6 & conj & enf & !(code1 == "double_effet")
  })
  egal_g2b(noyau, o)
}, NA))

# --- définitions de donnees_kleene_g2c_g3b.R -------------------------------
# --- Reprise de G2c : budget du conditionnement de .arbre3() (erratum E-14, C-E14-1 à C-E14-6) ;
# réserves R1 à R3 d'`actuary` ; constats m1 à m3 de l'audit ; Q1 (a) en échec attendu (#173) ---
B_e14 <- ns$.BUDGET_ARBRE3
journal_e14 <- new.env()
# copie de .arbre3() de budget `budget` (et `lineaire`) qui note les arbres évalués, les arbres
# approchés (C sans toutes les cellules partagées, ou feuille au-delà du budget), le plus grand
# décompte W, le plus grand décompte W avec toutes les cellules partagées (champ interne `w_inf`)
# et ceux des arbres approchés ; avec_budget_e14() l'installe dans `env` le temps d'évaluer `expr`
arbre3_budget_e14 <- function(budget, lineaire = TRUE) {
  f <- ns$.arbre3
  function(arbre, ordre = "sinistres.date_survenance") {
    x <- f(arbre, ordre, budget = budget, lineaire = lineaire)
    journal_e14$n <- journal_e14$n + 1L
    approche <- !x$exact || any(x$grilles > budget)
    journal_e14$approche <- journal_e14$approche + approche
    journal_e14$w <- max(journal_e14$w, x$w)
    journal_e14$w_inf <- max(journal_e14$w_inf, x$w_inf)
    if (approche) journal_e14$w_inf_approches <- c(journal_e14$w_inf_approches, x$w_inf)
    x
  }
}
avec_budget_e14 <- function(budget, expr, lineaire = TRUE, env = env_g2b) {
  journal_e14$n <- 0L
  journal_e14$approche <- 0L
  journal_e14$w <- 0
  journal_e14$w_inf <- 0
  journal_e14$w_inf_approches <- numeric(0)
  ancien <- get(".arbre3", envir = env)
  assign(".arbre3", arbre3_budget_e14(budget, lineaire), envir = env)
  on.exit(assign(".arbre3", ancien, envir = env))
  expr
}
etat_e14 <- function() c(n = journal_e14$n, approche = journal_e14$approche)
env_e14 <- new.env(parent = ns)
for (nom in ls(ns, all.names = TRUE)) {
  g0 <- get(nom, envir = ns)
  if (is.function(g0) && identical(environment(g0), ns)) environment(g0) <- env_e14
  assign(nom, g0, envir = env_e14)
}
env_g3b <- new.env(parent = ns)
for (nom in ls(env_g2b, all.names = TRUE)) {
  g0 <- get(nom, envir = env_g2b)
  if (is.function(g0) && identical(environment(g0), env_g2b)) environment(g0) <- env_g3b
  assign(nom, g0, envir = env_g3b)
}
plage_g3b <- as.numeric(D(c("2025-01-01", "2025-02-28")))
env_g3b$.plage_date3 <- function(ctx, table, colonne) plage_g3b
a_g3b <- as.numeric(D("2025-02-10"))
jours_g3b <- plage_g3b[1L] + c(0, 4, 8, 9, 10, 20, 38, 39, 40, 41, 50)
te_g3b <- d$types_evenements
classe_g3b <- function(ty) ifelse(ty %in% c("ouverture_service", "modification_montant", "reprise_service"), "service",
                                  ifelse(ty %in% "suspension", "suspension",
                                         ifelse(ty %in% c("fin_service", "sortie", "cloture_dossier"), "extinction", NA_character_)))
# accès aux valeurs d'un monde (grille g) : cellule « table.colonne\rl » ou présence « table\rl »
monde_g3b <- function(g, base, nd) list(
  V = function(t, c1, l) val_g2b(g, paste0(t, ".", c1, "\r", l), base[[t]][[c1]][l]),
  P = function(t, l) if (isTRUE(nd[[t]][l])) val_g2b(g, paste0(t, "\r", l), TRUE) else rep(TRUE, nrow(g)),
  n = nrow(g))
classe_monde_g3b <- function(W, evs, porteurs, sortie, a) {
  meilleur <- rep(-Inf, W$n)
  cl <- rep("non_ouvert", W$n)
  for (q in seq_along(evs)) {
    k <- evs[q]
    ty <- W$V("evenements", "type_evenement", k)
    da <- as.numeric(W$V("evenements", "date_effet", k))
    ok <- W$P("evenements", k) & (ty %in% porteurs | (sortie[q] & ty %in% "sortie")) & !is.na(da) & da <= a
    cle <- da * 1e4 + te_g3b$ordre[match(ty, te_g3b$type_evenement)] * 100 + q
    maj <- ok & cle > meilleur
    meilleur[maj] <- cle[maj]
    cl[maj] <- classe_g3b(ty[maj])
  }
  cl
}
porteurs_rente_g3b <- c("ouverture_service", "modification_montant", "reprise_service", "suspension", "fin_service")
# comparaison d'un verdict (chemin forcé) et de l'oracle sur la ligne `l` ; `service` : ligne sous (c)
# ; `carte` : identifiants de l'oracle -> index_pertinent (cellule de choix de version)
cmp_g3b <- function(r, l, oracle, service, carte = function(x) x) {
  noyau <- list(v = as.vector(r)[l], pert = pert_ip(attr(r, "index_pertinent"), l))
  po <- sort(unique(unlist(lapply(oracle$pert, carte))))
  couvert <- vapply(po, function(x) x %in% noyau$pert || sub("^evenements\\.[a-z_]+\r", "evenements\r", x) %in% noyau$pert, NA)
  c(service = service, egal = !service && identical(list(noyau$v, sort(noyau$pert)), list(oracle$v, po)),
    contraire = !is.na(noyau$v) && !identical(noyau$v, oracle$v), sur = all(couvert), vide = is.na(noyau$v) && length(noyau$pert) == 0L,
    inconnu = is.na(noyau$v))
}
bilan_g3b <- function(x) {
  x <- do.call(rbind, x)
  c(cas = nrow(x), hors_c = sum(!x[, "service"]), egaux = sum(x[, "egal"]), sous_c = sum(x[, "service"]),
    contraires = sum(x[, "contraire"]), sur_ensemble = sum(x[, "service"] & x[, "sur"]), vides = sum(x[, "vide"]), inconnus = sum(x[, "inconnu"]))
}
evs_g3b <- function(ne, ...) {
  v <- list(...)
  data.frame(id_evenement = sprintf("E%02d", seq_len(ne)), id_sinistre = rep_len(v$id_sinistre, ne), id_dossier = rep_len(v$id_dossier, ne),
             id_rente = rep_len(if (is.null(v$id_rente)) NA_character_ else v$id_rente, ne), type_evenement = rep_len(v$type, ne),
             date_effet = rep_len(v$date, ne), date_saisie = plage_g3b[2L] + seq_len(ne),
             motif = rep_len(if (is.null(v$motif)) NA_character_ else v$motif, ne), stringsAsFactors = FALSE)
}
types_service_g3b <- c("ouverture_service", "suspension", "fin_service", "reprise_service", "modification_montant", "cloture_dossier",
                       "sortie", "rechute")
cand_ev_g3b <- function(ks, cols = c("type_evenement", "date_effet"), nd = TRUE) {
  x <- list()
  for (k in ks) {
    for (c1 in cols) x[[paste0(c1, k)]] <- list(tc = paste0("evenements.", c1), l = k)
    if (nd) x[[paste0("nde", k)]] <- list(type = "nd", t = "evenements", l = k)
  }
  x
}
ev_g3b <- function(b, type, effet, rente = "RE1", dossier = "DO2", sinistre = "SI1", motif = NA, saisie = "2026-02-01", id = "EV11")
  ev34(b, id_evenement = id, id_sinistre = sinistre, id_dossier = dossier, id_rente = rente, type_evenement = type, date_effet = D(effet),
       date_saisie = D(saisie), motif = motif)
vue_g3b <- function(b, s = s34(1000), a = A) ns$vue_a_date(b, a, ns$lire_declarations(s, d), ns$.lire_conventions(cv34))
