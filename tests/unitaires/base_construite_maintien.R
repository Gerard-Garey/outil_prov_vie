# Tests de l'état de l'arrêt de travail lu au grain du sinistre (spécification de B5c,
# docs/specifications/b5c-maintien-garantie-deces-v1.md, § 3, critères 1 à 3 ; #166) sur la base
# construite `construite-maintien-01` (§ 11.1 et § 11.2, tests/b5c_bases.R). Exécuté par
# tests/test_unitaires.R : le package est installé et chargé, le harnais est sourcé, `racine` est
# défini. États et dates d'entrée en dur : tableau du § 11.2.

source(file.path(racine, "tests", "b5c_bases.R"))
source(file.path(racine, "tests", "b5_bases.R"))
ns <- asNamespace("provie")
bk <- b5c_base_construite_maintien_01()
Ak <- D("2025-12-31")
convk <- list(age = "revolu")
declk <- list(hypotheses = data.frame(motif = "D03h", referentiel = ns$REFERENTIELS, poste = "tous", valeur = "0",
                                      stringsAsFactors = FALSE))
vuek <- function(b, a = Ak) ns$vue_a_date(b, a, declk, convk)
etatsk <- function(v, ids) ns$etats_sinistres_arret_vue(v, "engagement", ids)
lignek <- function(e) paste(e$id_sinistre, e$etat, format(e$date_entree_etat), e$cause)
# retrait des dossiers, ou de toutes les lignes, des sinistres `ids`
sans_dossierk <- function(b, ids) { b$dossiers <- b$dossiers[!(b$dossiers$id_sinistre %in% ids), ]; b }
sans_evenementk <- function(b, ids) { b$evenements <- b$evenements[!(b$evenements$id_sinistre %in% ids), ]; b }
sans_sinistrek <- function(b, ids) {
  b <- sans_evenementk(sans_dossierk(b, ids), ids)
  b$sinistres <- b$sinistres[!(b$sinistres$id_sinistre %in% ids), ]
  b
}

section("état de l'arrêt au grain du sinistre : construite-maintien-01 (spécification de B5c, § 3 et § 11.2 ; #166)")
ck <- controler_base(bk, Ak, declk, convk)
verifier_egal("construite-maintien-01 : seule détection D03h (GD3), aucune table refusée (§ 11.1)",
              list(ck$controles$code, ck$controles$identifiants, nrow(ck$refus_tables)), list("D03h", "GD3", 0L))
idk <- c("SK1", "SK2", "SK3", "SK4", "SK5A", "SK5B", "SK6", "SK7", "SK8", "SK9", "SK10", "SK11")
vk <- vuek(bk)
ek <- etatsk(vk, idk)
verifier_egal("critère 2 : états et dates d'entrée du § 11.2, une ligne par sinistre dans l'ordre reçu ; SK4 (sans dossier) incapacite ; SK10 deces ; aucune cause ; aucune rechute",
              list(names(ek), ek$id_sinistre, ek$etat, ek$date_entree_etat, ek$cause,
                   nrow(attr(ek, "rechutes_hors_delai")), nrow(attr(ek, "rechutes_delai_non_determine"))),
              list(c("id_sinistre", "etat", "date_entree_etat", "cause"), idk,
                   c("incapacite", "invalidite", "incapacite", "incapacite", "invalidite", "incapacite", "incapacite", "incapacite",
                     "invalidite", "invalidite", "deces", "incapacite"),
                   D(c("2025-05-16", "2023-09-01", "2025-01-20", "2025-04-01", "2022-02-01", "2025-09-10", "2025-10-20", "2025-08-01",
                       "2022-06-01", "2024-01-01", "2025-11-20", "2025-09-01")),
                   rep(NA_character_, 12L), 0L, 0L))
verifier_egal("ordre reçu, clé répétée et sinistre non apparié (ZZ) : lignes SK9, ZZ (NA, sans_entree), SK1, SK9 ; aucune clé : data.frame à 0 ligne, colonnes typées",
              list(lignek(etatsk(vk, c("SK9", "ZZ", "SK1", "SK9"))), vapply(etatsk(vk, character(0)), class, ""),
                   nrow(etatsk(vk, character(0)))),
              list(c("SK9 invalidite 2024-01-01 NA", "ZZ NA NA sans_entree", "SK1 incapacite 2025-05-16 NA", "SK9 invalidite 2024-01-01 NA"),
                   c(id_sinistre = "character", etat = "character", date_entree_etat = "Date", cause = "character"), 0L))
verifier_egal("etat_sinistre_arret_vue() = colonne etat ; character(0) sans clé",
              list(ns$etat_sinistre_arret_vue(vk, "engagement", c("ZZ", idk)), ns$etat_sinistre_arret_vue(vk, "engagement", character(0))),
              list(c(NA, ek$etat), character(0)))
messagek <- function(v, famille) tryCatch(ns$etats_sinistres_arret_vue(v, famille, "SK1"), error = conditionMessage)
verifier_egal("arguments : `vue` qui n'est pas une vue_provie, famille hors de FAMILLES_CALCUL : messages d'erreur",
              list(messagek(bk, "engagement"), messagek(vk, "zzz")),
              list("etats_sinistres_arret_vue() : `vue` doit être un objet vue_provie",
                   paste0("erreur interne de provie : etats_sinistres_arret_vue() : `famille` doit être un code de FAMILLES_CALCUL (",
                          paste(ns$FAMILLES_CALCUL, collapse = ", "), ")")))

section("état de l'arrêt au grain du sinistre : avec ou sans dossier (spécification de B5c, § 3, critère 3)")
verifier_egal("critère 3 : tous les dossiers d'arrêt retirés : même objet que sur la base entière",
              etatsk(vuek(sans_dossierk(bk, idk)), idk), ek)
# construite-arret-01 (tests/b5_bases.R) : sorties, rechutes, état sans entrée ; D02a conservé, D12
# exclu pour engagement ; lignes comparées à celles de etats_a_date(), qui rend les dossiers
decl5k <- list(exclusions = data.frame(motif = c(rep("D02a", length(ns$FAMILLES_CALCUL)), "D12"),
                                       famille = c(ns$FAMILLES_CALCUL, "engagement"),
                                       action = c(rep("conserver", length(ns$FAMILLES_CALCUL)), "exclure"), stringsAsFactors = FALSE))
b5k <- b5_base_construite_arret_01()
v5k <- ns$vue_a_date(b5k, Ak, decl5k, convk)
d5k <- ns$etats_a_date(v5k, ns$GARANTIES_ETATS_ARRET, "engagement")
e5k <- etatsk(v5k, d5k$id_sinistre)
s5k <- etatsk(ns$vue_a_date(sans_dossierk(b5k, d5k$id_sinistre), Ak, decl5k, convk), d5k$id_sinistre)
verifier_egal("critère 3, construite-arret-01 : état et date d'entrée égaux à ceux des dossiers (etats_a_date()) ; quatre colonnes identiques sans aucun dossier d'arrêt",
              list(e5k$etat, e5k$date_entree_etat, lapply(s5k, identity)), list(d5k$etat, d5k$date_entree_etat, lapply(e5k, identity)))
verifier_egal("attributs de construite-arret-01 : causes (SI14 sans_entree), rechute hors délai de SI15 (80 jours, délai 60), comme etats_a_date() ; `ligne` : rang de SI15 dans les clés reçues",
              list(e5k$cause[is.na(e5k$etat)], e5k$id_sinistre[is.na(e5k$etat)],
                   attr(e5k, "rechutes_hors_delai")[c("id_sinistre", "id_evenement", "ecart_jours", "delai_rechute_jours")],
                   attr(e5k, "rechutes_hors_delai")$ligne, nrow(attr(e5k, "rechutes_delai_non_determine"))),
              list("sans_entree", "SI14",
                   attr(d5k, "rechutes_hors_delai")[c("id_sinistre", "id_evenement", "ecart_jours", "delai_rechute_jours")],
                   which(d5k$id_sinistre == "SI15"), 0L))
verifier_egal("attributs sans aucun dossier d'arrêt : le délai de rechute, lu sur les garanties des dossiers, n'est plus connu : aucune rechute hors délai, rechutes de SI6 et de SI15 au délai non déterminé (delai_absent_ou_multiple)",
              list(nrow(attr(s5k, "rechutes_hors_delai")), attr(s5k, "rechutes_delai_non_determine")$id_sinistre,
                   attr(s5k, "rechutes_delai_non_determine")$ligne,
                   attr(s5k, "rechutes_delai_non_determine")$cause),
              list(0L, c("SI6", "SI15"), match(c("SI6", "SI15"), d5k$id_sinistre), rep("delai_absent_ou_multiple", 2L)))
# sorties de construite-arret-01 privées de motif : SI6 (sortie puis rechute) ; D12, exclu pour
# engagement seulement, écarte SI6 sans dossier
m5k <- b5k
m5k$evenements$motif[m5k$evenements$type_evenement == "sortie"] <- NA_character_
fam5k <- function(b) {
  v <- ns$vue_a_date(b, Ak, decl5k, convk)
  vapply(c("engagement", "triangle"), function(f) lignek(ns$etats_sinistres_arret_vue(v, f, "SI6")), "")
}
verifier_egal("famille : SI6 à sortie sans motif puis rechute : avec dossier, rechute_apres_sortie_sans_motif dans les deux familles ; sans dossier, sans_entree pour engagement (D12 exclu), rechute_apres_sortie_sans_motif pour triangle",
              list(fam5k(m5k), fam5k(sans_dossierk(m5k, "SI6"))),
              list(c(engagement = "SI6 NA NA rechute_apres_sortie_sans_motif", triangle = "SI6 NA NA rechute_apres_sortie_sans_motif"),
                   c(engagement = "SI6 NA NA sans_entree", triangle = "SI6 NA NA rechute_apres_sortie_sans_motif")))

section("D11a et maintien : quatre cas de l'arrêt (spécification de B5c, § 3, critère 1 ; plan 0a, P0.3 ; #166)")
# Décès SK3D de AK3 le 2025-11-20 (choix de construction), après la fin de son affiliation (AF3,
# 2025-06-30, résiliation de CT2) : hors couverture, sauf maintien par l'arrêt SK3 (clause TRUE)
dk <- bk
sk3d <- dk$sinistres[dk$sinistres$id_sinistre == "SK10D", ]
sk3d$id_sinistre <- "SK3D"
sk3d$id_assure <- "AK3"
dk$sinistres <- rbind(dk$sinistres, sk3d)
cask <- list(avec_dossier = dk, sans_dossier = sans_dossierk(dk, "SK3"),
             sans_dossier_ni_evenement = sans_evenementk(sans_dossierk(dk, "SK3"), "SK3"), sans_sinistre = sans_sinistrek(dk, "SK3"))
rk <- lapply(cask, controler_base, arrete = Ak, declarations = declk, conventions = convk)
verifier_egal("critère 1 : D11a non détecté avec dossier, sans dossier et avec événement, sans dossier ni événement ; détecté (SK3D) sans sinistre arret_travail ; aucun refus, D11a jamais écarté",
              list(lapply(rk, function(r) unique(r$controles$identifiants[r$controles$code == "D11a"])),
                   vapply(rk, function(r) nrow(r$refus_tables), 0L), vapply(rk, function(r) sum(r$controles_non_executes$code %in% "D11a"), 0L)),
              list(list(avec_dossier = character(0), sans_dossier = character(0), sans_dossier_ni_evenement = character(0),
                        sans_sinistre = "SK3D"),
                   vapply(cask, function(b) 0L, 0L), vapply(cask, function(b) 0L, 0L)))
verifier_egal("critères 1 et 3 : SK3, même ligne avec et sans dossier ; sans événement d'entrée : état et date NA, cause sans_entree",
              vapply(cask[1:3], function(b) lignek(etatsk(vuek(b), "SK3")), ""),
              c(avec_dossier = "SK3 incapacite 2025-01-20 NA", sans_dossier = "SK3 incapacite 2025-01-20 NA",
                sans_dossier_ni_evenement = "SK3 NA NA sans_entree"))
