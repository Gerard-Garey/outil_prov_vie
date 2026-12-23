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
verifier_egal("famille : SI6 à sortie sans motif puis rechute : avec prestation (dossiers de la base), rechute_apres_sortie_sans_motif dans les deux familles ; sans dossier ni prestation, sans_entree pour engagement (D12 exclu), rechute_apres_sortie_sans_motif pour triangle",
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

section("maintien de la garantie décès : données des unités (spécification de B5c, § 5.6, § 6 et § 11.2 ; #414)")
# Unités du § 11.4, lues sur la base par les fonctions du package (l'adaptateur du poste, population et
# regroupement, est du rang 3c : la liste des unités est donnée ici) ; contrat de l'affiliation qui
# couvre la survenance.
TOLK <- 1e-10
convm <- list(age = "revolu", instant_date = "fin_journee", repartition_annee = "uniforme", fractionnement = "echeances_exactes",
              decompte_jours = "exact_exact")
loisk <- b5c_lois_maintien()
g1k <- b5c_parametres_g1()
# K8 (terme atteint, valeur 0) est comparé à part, à tolérance nulle
idm <- c("SK1", "SK2", "SK3", "SK4", "SK5A", "SK5B", "SK6", "SK9", "SK11")
unitesk <- function(b, ids, v = vuek(b), g = g1k) {
  s <- b$sinistres[match(ids, b$sinistres$id_sinistre), ]
  af <- b$affiliations
  i <- vapply(seq_along(ids), function(j) which(af$id_assure == s$id_assure[j] & af$date_debut <= s$date_survenance[j] &
                                                  (is.na(af$date_fin) | af$date_fin >= s$date_survenance[j])), 0L)
  gv <- ns$garantie_en_vigueur_cles(v, "deces", af$id_contrat[i], af$college[i], s$date_survenance, versions = TRUE)
  gs <- vapply(attr(gv, "versions"), `[`, "", 1L)
  e <- ns$etats_sinistres_arret_vue(v, "engagement", ids)
  t <- ns$.terme_arret_deces(v, af$id_contrat[i], af$college[i], s$date_survenance, g$age_fin_arret)
  k <- ns$.capital_maintien_deces(v, gs, s$id_assure, s$date_survenance, g$structure_familiale, "maintien_garantie_deces")
  tv <- ns$taux_tarif_version(v, "comptes_sociaux", "maintien_garantie_deces", match(gs, b$garanties_souscrites$id_garantie_souscrite))
  data.frame(id = ids, gs = gs, etat = e$etat, date_entree_etat = e$date_entree_etat,
             date_naissance = b$assures$date_naissance[match(s$id_assure, b$assures$id_assure)],
             age_fin_garantie = ns$parametre_vue(v, "age_fin_garantie", gs, "engagement")$valeur, age_terme = t$age, origine = t$origine,
             attente = t$attente, capital = k$capital, tarif = tv$taux, d03h = tv$d03h,
             date_fin = b$contrats$date_fin[match(af$id_contrat[i], b$contrats$id_contrat)], stringsAsFactors = FALSE)
}
decesk <- function(u, g = g1k, lois = loisk, conv = convm, a = Ak) {
  lapply(seq_len(nrow(u)), function(j) ns$.deces_arret_unite(as.list(u[j, ]), g$methode, lois, g$surmortalite, g$parametres, conv, a))
}
valeursk <- function(u, d, g = g1k) {
  stats::setNames(vapply(seq_len(nrow(u)), function(j) {
    ns$.valoriser_deces_arret(paste(u$id[j], u$gs[j], sep = "|"), d[[j]]$pas, u$capital[j],
                              if (identical(g$taux, "taux_tarif")) u$tarif[j] else g$taux, g$chargement,
                              list(en_cours = g$reval[["en_cours"]], resilie = g$reval[["resilie"]], date_fin = u$date_fin[j],
                                   chemin = "revalorisation$maintien_garantie_deces"), convm, Ak)$valeur
  }, 0), u$id)
}
# total du poste : un seul capital pour K5, l'arrêt de plus grande valeur (§ 4.4)
totalk <- function(v) sum(v[setdiff(names(v), c("SK5A", "SK5B"))]) + max(v[c("SK5A", "SK5B")])
um <- unitesk(bk, idm)
u8 <- unitesk(bk, "SK8")
verifier_egal("version de la garantie décès, terme de l'arrêt et son origine (SK4, arrêt assuré ailleurs : plan), taux du tarif (GD3 : D03h, 0)",
              um[c("gs", "age_fin_garantie", "age_terme", "origine", "attente", "tarif", "d03h")],
              data.frame(gs = c("GD1", "GD1", "GD2", "GD3", "GD1", "GD1", "GD1", "GD5", "GD1"),
                         age_fin_garantie = c(67, 67, 67, 65, 67, 67, 67, 60, 67), age_terme = 62,
                         origine = c("invalidite", "invalidite", "invalidite", "plan", rep("invalidite", 5L)), attente = FALSE,
                         tarif = c(0.01, 0.01, 0.01, 0, 0.01, 0.01, 0.01, 0.01, 0.01), d03h = c(rep(FALSE, 3L), TRUE, rep(FALSE, 5L)),
                         stringsAsFactors = FALSE))
verifier_egal("capital du § 11.4 : 2,6 x salaire, forfait 80 000 pour SK4", c(um$capital, u8$capital),
              c(94900, 109200, 78000, 80000, 98800, 98800, 62400, 117000, 130000, 104000), tolerance = TOLK)

section("maintien de la garantie décès : valeurs attendues (spécification de B5c, § 11.4 et § 11.5 ; #414)")
# Valeurs en dur : voie 1 de tests/contre_verification/b5c (v1_markov.R, v1_run.R : chaîne de Markov à
# états élargis en R de base, sans provie, hors CI), relancée le 22/12/2026 sous R 4.3.3, 15 chiffres
# significatifs ; option PSAP décomposée : calc(taux = 0.015, g = 0.01) du même script. Unités dans
# l'ordre de `idm`.
attenduk <- list(
  g1 = c(7396.35063365699, 36173.48936509599, 4336.81591141115, 6884.85495452614, 36568.46308252050, 6998.28923237584,
         2899.37795623149, 16070.72836747538, 5768.57392880117),
  g2 = c(54275.3749956796, 46930.4307715651, 16371.5033279768, 40443.2050350336, 54823.2983959162, 54810.5621869152,
         39603.4630380521, 17310.6664685689, 19688.3071741627),
  temporaire = c(56207.6927127478, 47675.0748841847, 16416.5424078807, 43901.0672759122, 56567.6003956251, 56554.4521557337,
                 42310.2457359745, 17321.2667249870, 19692.0416793801),
  invalidite_10 = c(14259.25562844849, 74282.17206428487, 5760.71445711579, 12545.77136008673, 77818.55013510940,
                    12808.90717766947, 5793.38530602811, 31980.68428806536, 6591.02743822707),
  invalidite_5 = c(8825.91110396137, 45564.20954260344, 4742.87307981456, 8151.99659638247, 45995.08201072671, 8237.20199796434,
                   3501.20543995899, 20266.09604769418, 5978.08770330944),
  incapacite_3 = c(8332.26703233830, 36173.48936509599, 5765.06996950442, 7896.53595108357, 36568.46308252050, 8112.00233420488,
                   3170.08038475783, 16070.72836747538, 8314.99820713406),
  fin_pas = c(7396.65389690738, 36158.19984848890, 4335.01091149944, 6886.83620790544, 36553.00106933536, 6998.42062274049,
              2899.10088150231, 16063.97754312506, 5767.02883929860),
  terme_1 = c(10166.40757054968, 36173.48936509599, 4909.44244214939, 9358.10217569087, 36568.46308252050, 9235.20658223076,
              4141.74002983632, 16070.72836747538, 5768.57392880117),
  terme_0 = c(4626.29369676430, 36173.48936509599, 3764.18938067291, 4411.60773336141, 36568.46308252050, 4761.37188252091,
              1657.01588262666, 16070.72836747538, 5768.57392880117),
  revalorisation_0 = c(6938.05234202976, 34657.29159293484, 4336.81591141115, 6550.23303907466, 34172.62369927151,
                       6608.03012605938, 2607.27983682654, 15809.58742926239, 5688.43781895639),
  temporaire_revalorisation_0 = c(51648.3733104738, 45499.7074245921, 16416.5424078807, 41200.8519161118, 52338.3082065936,
                                  52338.3109295522, 36516.9150970483, 17035.0369587015, 19387.1455364049),
  taux_0 = c(7862.73331839359, 37584.06640812238, 4391.25343569935, 6884.85495452614, 39001.86859834312, 7386.87489097267,
             3225.74016059554, 16247.88791741546, 5817.91387199776),
  taux_0271 = c(6703.87014612536, 33958.08628091661, 4247.28619535831, 6121.17212955137, 32930.59101447066, 6414.81853608059,
                2453.37156085360, 15777.70964090268, 5686.72155154518),
  psap = c(7216.76985800343, 35677.67231454193, 4331.62624870371, 6473.94322928845, 35616.91473641664, 6851.66026620212,
           2769.49833712808, 16063.29906470041, 5772.89581419845))
# totaux du poste de la spécification (§ 11.4, § 11.5 : six décimales pour les variantes)
totauxk <- c(g1 = 116098.6541997188, g2 = 289446.2492069551, temporaire = 300091.5318166921, invalidite_10 = 229031.560677,
             invalidite_5 = 143025.461524, incapacite_3 = 122291.632360, fin_pas = 116059.809198, terme_1 = 123156.946962,
             terme_0 = 109040.361437, revalorisation_0 = 110760.321670, temporaire_revalorisation_0 = 280042.883581,
             taux_0 = 121016.318665, taux_0271 = 107878.808520, psap = 113922.619603)
modifk <- function(...) utils::modifyList(g1k, list(...))
rv0 <- c(en_cours = 0, resilie = 0)
variantesk <- list(
  g1 = g1k, g2 = modifk(methode = "temporaire_deces_arret", taux = 0.015, chargement = 0.01),
  temporaire = modifk(methode = "temporaire_deces_arret"),
  invalidite_10 = modifk(surmortalite = list(invalidite = 10)), invalidite_5 = modifk(surmortalite = list(invalidite = 5)),
  incapacite_3 = modifk(surmortalite = list(incapacite = 3)), fin_pas = modifk(parametres = list(paiement_capital = "fin_pas")),
  terme_1 = modifk(parametres = list(part_passage_terme = 1)), terme_0 = modifk(parametres = list(part_passage_terme = 0)),
  revalorisation_0 = modifk(reval = rv0), temporaire_revalorisation_0 = modifk(methode = "temporaire_deces_arret", reval = rv0),
  taux_0 = modifk(taux = 0), taux_0271 = modifk(taux = 0.0271), psap = modifk(taux = 0.015, chargement = 0.01))
# variantes de valorisation seule : probabilités de la même méthode aux paramètres de G1
probask <- lapply(variantesk[c("g1", "temporaire", "invalidite_10", "invalidite_5", "incapacite_3", "fin_pas", "terme_1", "terme_0")],
                  function(g) decesk(um, g))
source_probak <- c(g2 = "temporaire", revalorisation_0 = "g1", temporaire_revalorisation_0 = "temporaire", taux_0 = "g1", taux_0271 = "g1",
                   psap = "g1")
obtenusk <- list()
for (nm in names(variantesk)) {
  p <- if (nm %in% names(probask)) nm else source_probak[[nm]]
  obtenusk[[nm]] <- valeursk(um, probask[[p]], variantesk[[nm]])
  verifier_egal(paste0("§ 11.4 et § 11.5, ", nm, " : valeur de chaque unité (voie 1)"), unname(obtenusk[[nm]]), attenduk[[nm]],
                tolerance = TOLK)
  # tolérance des totaux publiés à six décimales : 5e-7 en valeur absolue, soit moins de 1e-11 en relatif
  verifier_egal(paste0("§ 11.4 et § 11.5, ", nm, " : total du poste, un seul capital pour K5"), totalk(obtenusk[[nm]]), totauxk[[nm]],
                tolerance = TOLK)
}
d8 <- lapply(c("maintien_deces_decompose", "temporaire_deces_arret"), function(m) decesk(u8, modifk(methode = m))[[1L]])
verifier_egal("K8, terme atteint (F <= A + 1) : aucun pas, aucune loi lue, valeur nulle pour les deux méthodes ; échéancier de zéro ligne",
              list(vapply(d8, function(d) nrow(d$pas), 0L), vapply(d8, function(d) length(d$lois_lues), 0L),
                   vapply(d8, function(d) valeursk(u8, list(d))[[1L]], 0), d8[[1L]]$fin,
                   nrow(ns$.valoriser_deces_arret("SK8|GD1", d8[[1L]]$pas, 104000, 0.01, 0.005,
                                                  list(en_cours = 0.01, resilie = 0, date_fin = D(NA), chemin = "x"), convm, Ak)$echeancier)),
              list(c(0L, 0L), c(0L, 0L), c(0, 0), D("2025-06-30"), 0L))
verifier_egal("volume : pas par unité (décomposée, temporaire)",
              list(vapply(probask$g1, function(d) nrow(d$pas), 0L), vapply(probask$temporaire, function(d) nrow(d$pas), 0L)),
              list(c(5444L, 104L, 714L, 3625L, 178L, 5557L, 10569L, 28L, 351L), c(195L, 104L, 39L, 142L, 178L, 179L, 318L, 28L, 26L)))
verifier_egal("plafond : aucun pas aux paramètres de G1 ; coefficient 10 en invalidité : 103 pas sur 104 pour K2, 28 sur 28 pour K9",
              list(vapply(probask$g1, `[[`, 0L, "plafonnes"), vapply(probask$invalidite_10, `[[`, 0L, "plafonnes")),
              list(rep(0L, 9L), c(3848L, 103L, 689L, 3144L, 138L, 4169L, 5837L, 28L, 247L)))
verifier_egal("K11 : douze chaînes à cellule d'entrée hors du domaine de 600-2 (passages à 61 ans), sous mortalite_seule ; aucune ailleurs",
              vapply(probask$g1, `[[`, 0L, "hors_domaine"), c(rep(0L, 8L), 12L))

section("maintien de la garantie décès : majorant et conservation (spécification de B5c, § 5.4, e), et § 5.5 ; #414)")
verifier_egal("majorant : temporaire au moins égale à la décomposée, par unité, aux paramètres de G1 et à revalorisation nulle",
              list(all(obtenusk$temporaire >= obtenusk$g1), all(obtenusk$temporaire_revalorisation_0 >= obtenusk$revalorisation_0)),
              list(TRUE, TRUE))
# décès cumulés à chaque borne des pas de la temporaire
cumulk <- function(p, t) vapply(t, function(x) sum(p$probabilite[p$fin <= x]), 0)
verifier("majorant (constat sur la base) : décès cumulés de la décomposée au plus ceux de la temporaire, à chaque borne de chaque unité, plafond inactif ou actif",
         all(vapply(seq_along(idm), function(j) {
           t <- probask$temporaire[[j]]$pas
           t10 <- decesk(um[j, ], modifk(methode = "temporaire_deces_arret", surmortalite = list(invalidite = 10)))[[1L]]$pas
           all(cumulk(probask$g1[[j]]$pas, t$fin) <= cumulk(t, t$fin) + 1e-14) &&
             all(cumulk(probask$invalidite_10[[j]]$pas, t10$fin) <= cumulk(t10, t10$fin) + 1e-14)
         }, NA)))
# conservation : dans chaque chaîne, occupation du début = 1, puis occupation + décès + passages +
# autres sorties cumulés = 1 à chaque borne
conservationk <- function(p) max(vapply(split(p, paste(p$chaine)), function(x) {
  n <- nrow(x)
  sorties <- cumsum(x$deces + x$passage + x$autres)
  max(abs(x$occupation[1L] - 1), if (n > 1L) abs(x$occupation[-1L] + sorties[-n] - 1) else 0, max(0, sorties[n] - 1))
}, 0))
verifier("conservation à 1e-12, à chaque pas de chaque chaîne, pour G1, le plafond actif et la temporaire",
         all(vapply(probask[c("g1", "invalidite_10", "temporaire")], function(l) max(vapply(l, function(d) conservationk(d$pas), 0)), 0) <= 1e-12))
verifier("composantes positives ou nulles (décès, passages, autres sorties)",
         all(vapply(probask$invalidite_10, function(d) all(d$pas$deces >= 0 & d$pas$passage >= 0 & d$pas$autres >= -1e-15), NA)))
# deux calculs du passage : sorties du pas x part du mois, et poids des chaînes ; incapacité menée au
# terme (SK1, SK4, SK5B, SK6), tous les mois étant entiers après l'arrêté
poidsk <- function(l) all(vapply(match(c("SK1", "SK4", "SK5B", "SK6"), idm), function(j) {
  p <- l[[j]]$pas
  i <- p[is.na(p$chaine), ]
  w <- p$poids[!is.na(p$chaine) & !duplicated(p$chaine)]
  m <- unique(p$chaine[!is.na(p$chaine)])
  fin <- i$occupation[nrow(i)] - i$deces[nrow(i)] - i$passage[nrow(i)] - i$autres[nrow(i)]
  abs(sum(i$passage) - sum(w[m < 36L])) <= 1e-12 && abs(w[m == 36L] - 0.5 * fin) <= 1e-12
}, NA))
fk <- utils::modifyList(convm, list(repartition_annee = "force_constante"))
forcek <- decesk(um, conv = fk)
verifier("poids des chaînes : somme des passages des pas de l'incapacité = somme des poids des mois ; poids du terme = 0,5 x occupation finale, à 1e-12, sous uniforme et force_constante",
         poidsk(probask$g1) && poidsk(forcek))
verifier("conservation à 1e-12 sous force_constante ; probabilités différentes de celles de uniforme",
         max(vapply(forcek, function(d) conservationk(d$pas), 0)) <= 1e-12 &&
           !isTRUE(all.equal(forcek[[1L]]$pas$probabilite, probask$g1[[1L]]$pas$probabilite, tolerance = 1e-10)))

section("maintien de la garantie décès : échéancier (spécification de B5c, § 5.1 et § 5.3 ; #414)")
x2 <- ns$.valoriser_deces_arret("SK2|GD1", probask$g1[[2L]]$pas, 109200, 0.01, 0.005,
                                list(en_cours = 0.01, resilie = 0, date_fin = D(NA), chemin = "x"), convm, Ak)$echeancier
c2 <- x2[x2$type_flux == "capital_unique", ]
f2 <- x2[x2$type_flux == "frais", ]
verifier_egal("K2 : deux lignes par pas (capital_unique, frais), mêmes dates et probabilités, état deces, clé composite ; frais = 0,005 x capital ; premier flux au milieu de ]2025-12-31, 2026-01-31], dernier au plus F - 1",
              list(nrow(x2), nrow(c2), identical(c2$date, f2$date), identical(c2$probabilite, f2$probabilite), unique(x2$etat), unique(x2$cle),
                   identical(f2$flux, c2$flux * 0.005), c2$date[1L], max(x2$date) <= probask$g1[[2L]]$fin - 1),
              list(208L, 104L, TRUE, TRUE, "deces", "SK2|GD1", TRUE, D("2026-01-15"), TRUE))
verifier_egal("revalorisation avant le décès : contrat en cours, 1,01 par 1er janvier ; résilié au 2027-01-01, 1,01 aux 1ers janvier 2026 et 2027 puis 0 ; résilié avant l'arrêté, 0",
              lapply(list(D(NA), D("2027-01-01"), D("2025-06-30")), function(f) {
                p <- data.frame(date = as.numeric(D(c("2026-06-01", "2027-06-01", "2028-06-01"))), probabilite = 0.1)
                x <- ns$.valoriser_deces_arret("u", p, 1, 0, 0, list(en_cours = 0.01, resilie = 0, date_fin = f, chemin = "x"), convm, Ak)
                x$echeancier$flux[1:3]
              }),
              list(1.01^(1:3), c(1.01, 1.01^2, 1.01^2), c(1, 1, 1)), tolerance = TOLK)
verifier_egal("règle « en cours / résilié » : une fonction, lue par les rentes et par le maintien",
              list(any(all.names(body(ns$.arrerages_rente)) == ".taux_revalorisation_contrat"),
                   any(all.names(body(ns$.valoriser_deces_arret)) == ".taux_revalorisation_contrat"), "taux_futur" %in% all.names(body(ns$.arrerages_rente))),
              list(TRUE, TRUE, FALSE))
corpsm <- unlist(lapply(c(".deces_arret_unite", ".pas_incapacite_maintien", ".chaines_invalidite", ".valoriser_deces_arret", ".deces_pas"),
                        function(f) deparse(ns[[f]])))
verifier_egal("vap_rente() et ses arrérages jamais appelés ; valeur_actuelle_probable() appelée une fois, seule somme",
              list(any(grepl("vap_rente\\(|\\.arrerages_rente\\(", corpsm)), sum(grepl("valeur_actuelle_probable(", corpsm, fixed = TRUE))),
              list(FALSE, 1L))

section("maintien de la garantie décès : cas aux bornes par appel direct (spécification de B5c, § 5.4 à § 5.6, § 9.1 et § 11.6 ; #414)")
# date d'entrée NA ou postérieure à l'arrêté : erreur interne, jamais une valeur nulle (validation du
# rang 1), même quand le terme est atteint
erreurk <- function(expr) tryCatch({ expr; "aucune erreur" }, error = conditionMessage)
avec <- function(u, ...) { l <- list(...); for (nm in names(l)) u[[nm]] <- l[[nm]]; u }
verifier_egal("date d'entrée dans l'état NA (terme atteint ou non) ou postérieure à l'arrêté, naissance NA : erreur interne ; survenance NA au terme de l'arrêt : erreur interne",
              list(erreurk(decesk(avec(um[1L, ], date_entree_etat = D(NA)))), erreurk(decesk(avec(u8, date_entree_etat = D(NA)))),
                   erreurk(decesk(avec(um[1L, ], date_entree_etat = Ak + 1))), erreurk(decesk(avec(um[1L, ], date_naissance = D(NA)))),
                   erreurk(ns$.terme_arret_deces(vk, "CT1", "ensemble", D(NA), 62L))),
              { m <- "erreur interne de provie : .deces_arret_unite() : date d'entrée dans l'état inconnue ou postérieure à l'arrêté"
                list(m, m, m, "erreur interne de provie : .deces_arret_unite() : date de naissance inconnue",
                     "erreur interne de provie : .terme_arret_deces() : survenance inconnue") })
verifier_egal("entrée le jour de l'arrêté : calculée", nrow(decesk(avec(um[1L, ], date_entree_etat = Ak))[[1L]]$pas) > 0L, TRUE)
# A = t_36 (entrée 2023-01-01) : chaîne du terme seule, soit une invalidité née à l'arrêté, de poids 0,5
d36 <- decesk(avec(um[1L, ], date_entree_etat = D("2023-01-01")))[[1L]]
i36 <- decesk(avec(um[1L, ], etat = "invalidite", date_entree_etat = Ak))[[1L]]
verifier_egal("A = t_36 : chaîne du terme seule, probabilités = 0,5 x celles d'une invalidité entrée à l'arrêté ; A > t_36 : hors_axes",
              list(unique(d36$pas$chaine), unique(d36$pas$poids), all.equal(d36$pas$probabilite, 0.5 * i36$pas$probabilite, tolerance = 1e-12),
                   decesk(avec(um[1L, ], date_entree_etat = D("2022-12-31")))[[1L]][c("arret", "attente_entree")],
                   nrow(decesk(avec(um[1L, ], date_entree_etat = D("2022-12-31")))[[1L]]$pas)),
              list(36L, 0.5, TRUE, list(arret = "hors_axes", attente_entree = FALSE), 0L))
# entree_hors_domaine : passages (SK11) et invalidité en cours entrée à 61 ans
gx <- function(x) { g <- g1k; g$parametres$entree_hors_domaine <- x; g }
i61 <- avec(um[1L, ], etat = "invalidite", date_naissance = D("1964-06-10"), date_entree_etat = D("2025-09-01"))
u61 <- rbind(um[9L, ], i61)
etat61 <- function(g) lapply(decesk(u61, g), function(d) list(d$arret, d$attente_entree, d$hors_domaine, nrow(d$pas) > 0L))
verifier_egal("entree_hors_domaine : absent, unité en attente (refus R1 à la charge de l'adaptateur), aucun pas ; arret, hors_domaine ; mortalite_seule, calculée",
              list(etat61(gx(NULL)), etat61(gx("arret")), etat61(g1k)),
              list(rep(list(list(NA_character_, TRUE, 0L, FALSE)), 2L), rep(list(list("hors_domaine", FALSE, 0L, FALSE)), 2L),
                   list(list(NA_character_, FALSE, 12L, TRUE), list(NA_character_, FALSE, 1L, TRUE))))
verifier_egal("mortalite_seule sur une invalidité en cours : probabilités de la temporaire (aucune sortie autre que le décès)",
              decesk(i61)[[1L]]$pas, decesk(i61, modifk(methode = "temporaire_deces_arret"))[[1L]]$pas)
verifier_egal("terme de l'arrêt au-delà de la borne de 600-2 (63 ans) : hors_domaine sous la décomposée, même sous mortalite_seule ; la temporaire n'en lit pas la loi",
              list(decesk(avec(um[2L, ], age_terme = 63))[[1L]]$arret, decesk(avec(um[2L, ], age_terme = 63),
                                                                              modifk(methode = "temporaire_deces_arret"))[[1L]]$arret),
              list("hors_domaine", NA_character_))
# mortalité lue hors de ses axes (l_x jusqu'à 50 ans : probabilités de décès jusqu'à 49 ans)
l50 <- loisk
l50$mortalite$table <- ns$construire_table(data.frame(age = 18:50, lx = 100000 * 0.998^(0:32)), "lx_age", "mortalite_50", "fictive",
                                           "table fictive, sans source (tests B5c)")
l50v <- l50
l50v$mortalite$hors_axes <- "derniere_valeur"
d50 <- decesk(um[1L, ], lois = l50v)[[1L]]
verifier_egal("mortalité hors des axes : refus, arrêt hors_axes ; derniere_valeur, calculée, lecture rendue pour l'indicateur (âges 50 à 61, douze points, une fois par unité)",
              list(decesk(um[1L, ], lois = l50)[[1L]]$arret, d50$arret, vapply(d50$lois_lues, `[[`, "", "usage"),
                   d50$lois_lues[[1L]]$points$age[attr(d50$lois_lues[[1L]]$valeurs, "hors_axes")]),
              list("hors_axes", NA_character_, c("mortalite_arret_travail", "maintien_incapacite", "passage_invalidite", "maintien_invalidite"),
                   as.numeric(50:61)))
# survie nulle avant la fin (q' = 1) : forme directe de survie_conditionnelle(), sous les deux conventions
gk <- modifk(methode = "temporaire_deces_arret", surmortalite = list(incapacite = 1e6, invalidite = 1e6))
verifier("mortalité certaine (q' = 1) : probabilités finies, décès certain dans l'année d'âge en cours, sous uniforme et force_constante",
         all(vapply(list(convm, fk), function(cv) {
           p <- decesk(um[2L, ], gk, conv = cv)[[1L]]$pas
           all(is.finite(p$probabilite)) && abs(sum(p$probabilite) - 1) <= 1e-12 && abs(sum(p$probabilite[1:8]) - 1) <= 1e-12
         }, NA)))
verifier_egal("coefficients nuls : aucun décès, valeur nulle, sans arrêt",
              valeursk(um[1:2, ], decesk(um[1:2, ], modifk(surmortalite = list(incapacite = 0, invalidite = 0)))), c(SK1 = 0, SK2 = 0))
verifier_egal("lois de l'arrêt non lues par la temporaire : même résultat sans elles",
              decesk(um[1L, ], modifk(methode = "temporaire_deces_arret"), lois = loisk["mortalite"])[[1L]], probask$temporaire[[1L]])

# bords de la date de fin : né le 1964-01-01, F = A + 1 ; né le 1964-01-02, F = A + 2 (un pas d'un jour)
bordk <- function(n, m) lapply(decesk(avec(um[1:2, ], date_naissance = D(n)), modifk(methode = m)),
                               function(d) list(as.numeric(d$fin - Ak), nrow(d$pas), d$arret, d$pas$date - as.numeric(Ak)))
verifier_egal("F = A + 1 : aucun pas ; F = A + 2 : un pas, décès daté de A + 1 ; incapacité et invalidité, deux méthodes",
              lapply(c("maintien_deces_decompose", "temporaire_deces_arret"), function(m) list(bordk("1964-01-01", m), bordk("1964-01-02", m))),
              rep(list(list(rep(list(list(1, 0L, NA_character_, numeric(0))), 2L), rep(list(list(2, 1L, NA_character_, 1)), 2L))), 2L))
# passage du mois 7 daté du dernier instant couvert (F - 1 = t_8 = 2026-01-15) : aucune chaîne ; daté du
# milieu du mois : une chaîne
u16 <- avec(um[1L, ], date_naissance = D("1964-01-16"))
verifier_egal("chaîne née au dernier instant couvert : non construite (fin_mois) ; construite sous milieu_mois",
              lapply(c("fin_mois", "milieu_mois"), function(r) unique(decesk(u16, modifk(parametres = list(date_passage_mois = r)))[[1L]]$pas$chaine)),
              list(NA_integer_, c(NA_integer_, 7L)))
# loi de maintien en invalidité lue hors de son axe des anciennetés (axe réduit à 0 à 2 ans)
lax <- loisk
lax$invalidite$table$axes$anciennete <- 0:2
lax$invalidite$table$valeurs <- lax$invalidite$table$valeurs[, 1:3]
verifier_egal("600-2 hors de l'axe des anciennetés sous refus : hors_axes", decesk(um[2L, ], lois = lax)[[1L]]$arret, "hors_axes")
# mois sans aucune sortie : SK1 (45 ans), effectif du mois 11 égal à celui du mois 10, sans passage au mois 10
df0 <- b5_maintien_fictif()
df0$m11[df0$age == 45] <- df0$m10[df0$age == 45]
dp0 <- b5_passage_fictif_b5e()
dp0$m10[dp0$age == 45] <- 0
l0 <- loisk
l0$incapacite$table <- ns$construire_table(df0, "anc_600_3", "maintien_m10", "fictive", PROVENANCE_LOIS_B5)
l0$passage$table <- ns$construire_table(dp0, "anc_600_4", "passage_m10", "fictive", PROVENANCE_LOIS_B5)
d0 <- decesk(um[1L, ], lois = l0)[[1L]]
p0 <- d0$pas[is.na(d0$pas$chaine) & d0$pas$debut == as.numeric(D("2026-03-15")), ]
verifier_egal("mois sans aucune sortie : décès, passage et autres sorties nuls, pas plafonné compté, sans valeur non finie",
              list(c(p0$deces, p0$passage, p0$autres), d0$plafonnes, all(is.finite(d0$pas$probabilite))), list(c(0, 0, 0), 1L, TRUE))

section("maintien de la garantie décès : loi de maintien épuisée avant la fin (spécification de B5c, § 5.4, f) ; #414)")
# Valeurs en dur : tests/contre_verification/b5c/v1_epuisement.R (voie 1, sans provie, R 4.3.3, 22/12/2026) ;
# effectif publié nul depuis k ans (600-2, âge 51) ou m mois (600-3, âge de l'entrée ; aucun passage après).
epuv <- function(k) {
  v <- b5b_maintien_invalidite_fictif()
  v$effectif[which(v$age_min == 51 & v$anciennete >= k)] <- 0
  l <- loisk
  l$invalidite$table <- ns$construire_table(v, "anc_600_2", "invalidite_epuisee", "fictive", PROVENANCE_LOIS_B5B)
  l
}
epui <- function(m, age = 45, passage_nul = TRUE) {
  z <- b5_maintien_fictif()
  z[z$age == age, paste0("m", m:36)] <- 0
  p <- b5_passage_fictif_b5e()
  if (passage_nul && m <= 35) p[p$age == age, paste0("m", m:35)] <- 0
  l <- loisk
  l$incapacite$table <- ns$construire_table(z, "anc_600_3", "incapacite_epuisee", "fictive", PROVENANCE_LOIS_B5)
  l$passage$table <- ns$construire_table(p, "anc_600_4", "passage_epuise", "fictive", PROVENANCE_LOIS_B5)
  l
}
u58 <- avec(um[1L, ], date_naissance = D("1967-05-14"))
arretk <- modifk(parametres = list(entree_hors_domaine = "arret"))
epuk <- list(decesk(um[2L, ], lois = epuv(5))[[1L]], decesk(um[1L, ], lois = epui(21))[[1L]], decesk(um[1L, ], lois = epui(8))[[1L]],
             decesk(um[1L, ], lois = epui(36))[[1L]], decesk(u58, arretk, epui(36, 58))[[1L]])
verifier_egal("loi épuisée : SK2, 600-2 à 5 ans ; SK1, 600-3 à 21, 8 et 36 mois ; SK1 né en 1967, à 36 mois sous `arret` (voie 1)",
              vapply(seq_along(epuk), function(j) valeursk(um[c(2L, 1L, 1L, 1L, 1L)[j], ], epuk[j])[[1L]], 0),
              c(11809.3256719086, 3142.5836200932, 265.0380430206, 4626.2936967643, 4900.7678424290), tolerance = TOLK)
verifier_egal("loi épuisée : aucun arrêt ; dernier pas à la date d'épuisement (SK2 : 2028-08-31, 32 pas ; SK1 : 2027-02-15, 2026-01-15, 2028-05-15) ; dernière ancienneté lue ; aucune chaîne après m* ni au terme",
              lapply(epuk[1:4], function(d) {
                e <- d$pas[is.na(d$pas$chaine), ]
                u <- vapply(d$lois_lues, `[[`, "", "usage")
                list(d$arret, max(e$fin), nrow(e), max(d$lois_lues[[2L]]$points$anciennete), max(c(-1L, d$pas$chaine), na.rm = TRUE),
                     if ("passage_invalidite" %in% u) max(d$lois_lues[[3L]]$points$anciennete))
              }),
              list(list(NA_character_, as.numeric(D("2028-08-31")), 32L, 4, -1L, NULL),
                   list(NA_character_, as.numeric(D("2027-02-15")), 14L, 20, 20L, 20L),
                   list(NA_character_, as.numeric(D("2026-01-15")), 1L, 7, 7L, 7L),
                   list(NA_character_, as.numeric(D("2028-05-15")), 29L, 35, 35L, 35L)))
verifier_egal("terme à 61 ans sous `arret` : hors_domaine quand la loi n'est pas épuisée (chaîne du terme lue), calculée quand elle l'est à 36 mois",
              list(decesk(u58, arretk)[[1L]]$arret, epuk[[5L]]$arret), list("hors_domaine", NA_character_))
verifier_egal("loi épuisée au plus tard à l'origine : SK1 à 7 mois, SK2 à 2 ans, hors_domaine ; passage publié après l'épuisement non lu",
              list(decesk(um[1L, ], lois = epui(7))[[1L]]$arret, decesk(um[2L, ], lois = epuv(2))[[1L]]$arret,
                   identical(decesk(um[1L, ], lois = epui(21, passage_nul = FALSE))[[1L]]$pas, epuk[[2L]]$pas)),
              list("hors_domaine", "hors_domaine", TRUE))
verifier_egal("épuisement au jour de l'origine : invalidité entrée le 2023-01-01, 600-2 épuisée à 3 ans (2025-12-31 = A), hors_domaine ; à 4 ans, calculée",
              vapply(c(3, 4), function(k) decesk(avec(um[2L, ], date_entree_etat = D("2023-01-01"), date_naissance = D("1971-08-05")),
                                                 lois = epuv(k))[[1L]]$arret, ""), c("hors_domaine", NA))
verifier_egal("L(x, A) nulle avant la date d'épuisement (mois en cours, force_constante) : hors_domaine",
              decesk(um[1L, ], lois = epui(8), conv = fk)[[1L]]$arret, "hors_domaine")
verifier_egal("entree_hors_domaine non lu par une loi épuisée : absent, valeur de SK2 inchangée",
              decesk(um[2L, ], gx(NULL), epuv(5))[[1L]]$pas, epuk[[1L]]$pas)

section("maintien de la garantie décès : données par appel direct (spécification de B5c, § 4.1, § 5.6, § 6 et § 11.6 ; #414)")
# portabilité : type_affiliation n'est pas lu
bc <- bk
bc$affiliations$type_affiliation[bc$affiliations$id_affiliation == "AF6B"] <- "cotisant"
uc <- unitesk(bc, "SK6")
verifier_egal("K6 passé en cotisant : valeur identique (portabilité incluse)", valeursk(uc, decesk(uc)), obtenusk$g1["SK6"])
# age_fin_arret absent : SK4 seul en attente, refus R1 par le lecteur existant des paramètres exigés si concernés
ua <- unitesk(bk, idm, g = modifk(age_fin_arret = NULL))
rf <- tryCatch(ns$.refuser_lecture_parametre("deces", "maintien_garantie_deces", "age_fin_arret", ua$attente, paste(ua$id, ua$gs, sep = "|"),
                                             "terme de l'arrêt inconnu"), refus_provie = function(e) e)
verifier_egal("age_fin_arret absent : SK4 seul en attente ; refus plan_incomplet qui nomme le chemin et l'unité",
              list(ua$id[ua$attente], rf$motif, rf$attendu, rf$identifiants),
              list("SK4", "plan_incomplet", "postes$deces$maintien_garantie_deces$parametres$age_fin_arret", "SK4|GD3"))
# terme de l'arrêt lu à défaut sur la garantie incapacite (CT4 sans garantie invalidite, fin à 60 ans) ;
# paramètre manquant de la version trouvée : non déterminé, sans repli
bt <- bk
bt$parametres$valeur[bt$parametres$id_garantie_souscrite == "GI4" & bt$parametres$parametre == "age_fin_service"] <- 60
bt2 <- bt
bt2$parametres <- bt2$parametres[!(bt2$parametres$id_garantie_souscrite == "GV4" & bt2$parametres$parametre == "age_fin_service"), ]
bt$garanties_souscrites <- bt$garanties_souscrites[bt$garanties_souscrites$id_garantie_souscrite != "GV4", ]
bt$parametres <- bt$parametres[bt$parametres$id_garantie_souscrite != "GV4", ]
termek <- function(b) ns$.terme_arret_deces(vuek(b), "CT4", "ensemble", D("2025-08-01"), 62L)
verifier_egal("terme de l'arrêt : version invalidite, sinon version incapacite ; version trouvée sans age_fin_service, parametre_non_determine",
              rbind(termek(bk), termek(bt), termek(bt2)),
              data.frame(age = c(62, 60, NA), origine = c("invalidite", "incapacite", NA), arret = c(NA, NA, "parametre_non_determine"),
                         attente = FALSE, stringsAsFactors = FALSE))
# age_fin_service ambigu (seconde valeur, vue altérée : une ligne de taux_rente de GV4 renommée ; la base
# refuserait le doublon), puis exclu pour engagement (vue altérée) : aucun repli
va <- vuek(bk)
kt <- which(bk$parametres$id_garantie_souscrite == "GV4" & bk$parametres$parametre == "taux_rente")[1L]
va$ctx$base$parametres$parametre[kt] <- "age_fin_service"
va$ctx$base$parametres$valeur[kt] <- 60
vx <- vuek(bk)
vx$exclu$engagement$parametres[bk$parametres$id_garantie_souscrite == "GV4" & bk$parametres$parametre == "age_fin_service"] <- TRUE
pvk <- function(v) ns$parametre_vue(v, "age_fin_service", "GV4", "engagement")[c("ambigu", "exclu")]
verifier_egal("terme de l'arrêt : age_fin_service ambigu ou exclu : parametre_non_determine, sans lecture de la garantie suivante ni du plan",
              list(pvk(va), pvk(vx), ns$.terme_arret_deces(va, "CT4", "ensemble", D("2025-08-01"), 62L), ns$.terme_arret_deces(vx, "CT4", "ensemble", D("2025-08-01"), 62L)),
              c(list(list(ambigu = TRUE, exclu = FALSE), list(ambigu = FALSE, exclu = TRUE)),
                rep(list(data.frame(age = NA_real_, origine = NA_character_, arret = "parametre_non_determine", attente = FALSE,
                                    stringsAsFactors = FALSE)), 2L)))
# deux versions de clause différente : celle en vigueur à la survenance
b2v <- bk
g1b <- b2v$garanties_souscrites[b2v$garanties_souscrites$id_garantie_souscrite == "GD1", ]
b2v$garanties_souscrites$date_fin[b2v$garanties_souscrites$id_garantie_souscrite == "GD1"] <- D("2025-06-30")
g1b$id_garantie_souscrite <- "GD1B"
g1b$date_effet <- D("2025-07-01")
g1b$maintien_deces <- FALSE
b2v$garanties_souscrites <- rbind(b2v$garanties_souscrites, g1b)
v2v <- vuek(b2v)
gc <- ns$garantie_en_vigueur_cles(v2v, "deces", rep("CT1", 6L), c(rep("ensemble", 4L), NA, "cadres"),
                                  D(c("2025-06-30", "2025-07-01", "2014-12-31", NA, "2025-05-16", "2025-05-16")), versions = TRUE)
verifier_egal("garantie_en_vigueur_cles() : version de la survenance (GD1 puis GD1B), aucune avant l'effet ; survenance NA, collège NA ou autre : FALSE, jamais NA ; clause lue sur la version",
              list(as.vector(gc), attr(gc, "versions"),
                   b2v$garanties_souscrites$maintien_deces[match(unlist(attr(gc, "versions")), b2v$garanties_souscrites$id_garantie_souscrite)]),
              list(c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE), list("GD1", "GD1B", character(0), character(0), character(0), character(0)),
                   c(TRUE, FALSE)))
verifier_egal("garantie_en_vigueur_cles() : sans l'argument versions, verdict seul ; aucune clé : logical(0) ; longueurs différentes : erreur interne",
              list(ns$garantie_en_vigueur_cles(v2v, "deces", "CT1", "ensemble", D("2025-07-01")),
                   ns$garantie_en_vigueur_cles(v2v, "deces", character(0), character(0), D(character(0))),
                   startsWith(erreurk(ns$garantie_en_vigueur_cles(v2v, "deces", "CT1", "ensemble", D(c("2025-07-01", NA)))), "erreur interne de provie")),
              list(TRUE, logical(0), TRUE))
idos <- seq_len(nrow(bk$dossiers))
gdk <- match(bk$dossiers$id_garantie_souscrite, bk$garanties_souscrites$id_garantie_souscrite)
svk <- bk$sinistres$date_survenance[match(bk$dossiers$id_sinistre, bk$sinistres$id_sinistre)]
verifier_egal("garantie_en_vigueur_dossiers() : verdict et versions de garantie_en_vigueur_cles() sur la clé de la garantie du dossier",
              ns$garantie_en_vigueur_dossiers(vk, "deces", idos, svk, versions = TRUE),
              ns$garantie_en_vigueur_cles(vk, "deces", bk$garanties_souscrites$id_contrat[gdk], bk$garanties_souscrites$college[gdk], svk,
                                          versions = TRUE))
# D03c : salaire de AF1 manquant, hypothèse pour `tous` (30 000), pour un autre poste seulement (R2)
bs <- bk
bs$affiliations$salaire_reference[bs$affiliations$id_affiliation == "AF1"] <- NA_real_
vs <- function(poste) {
  h <- expand.grid(motif = "D03c", referentiel = ns$REFERENTIELS, poste = poste, valeur = "ensemble=30000", stringsAsFactors = FALSE)
  ns$vue_a_date(bs, Ak, list(hypotheses = rbind(declk$hypotheses, h)), convk)
}
capk <- function(v) ns$.capital_maintien_deces(v, c("GD1", "GD3"), c("AK1", "AK4"), D(c("2025-05-16", "2025-04-01")), g1k$structure_familiale,
                                               "maintien_garantie_deces")
verifier_egal("D03c : salaire déclaré pour `tous` : capital 2,6 x 30 000, d03c ; hypothèse d'un autre poste seulement : refus R2 différé (declaration_manquante, AF1), capital NA ; forfait sans salaire lu",
              list(capk(vs("tous"))[c("capital", "d03c", "refus")],
                   capk(vs("sinistres_declares_non_regles"))[c("capital", "d03c", "refus", "refus_ligne")]),
              list(data.frame(capital = c(78000, 80000), d03c = c(TRUE, FALSE), refus = NA_character_, stringsAsFactors = FALSE),
                   data.frame(capital = c(NA, 80000), d03c = FALSE, refus = c("declaration_manquante", NA), refus_ligne = c("AF1", NA),
                              stringsAsFactors = FALSE)), tolerance = TOLK)

section("règles extraites, une implémentation chacune (spécification de B5c, § 5.3, § 6.1 et § 7.2 ; #414)")
verifier_egal("date_capital_pas() : fin_pas, milieu_pas (pas d'un jour : la fin ; de deux ou trois jours : le lendemain du début) ; règle inconnue : erreur interne",
              list(ns$date_capital_pas(c(10, 10), c(11, 41), "fin_pas"), ns$date_capital_pas(rep(10, 4L), c(11, 12, 13, 41), "milieu_pas"),
                   erreurk(ns$date_capital_pas(1, 2, "zzz"))),
              list(c(11, 41), c(11, 11, 11, 25), "erreur interne de provie : date_capital_pas() : règle zzz sans branche"))
verifier_egal(".capital_structure_familiale() : 2,6 x l'assiette, une majoration absente vaut 0",
              ns$.capital_structure_familiale(c(1000, 1000), c(2, 2), c(0.5, NA), c(0.25, NA), g1k$structure_familiale), c(2600, 2000),
              tolerance = TOLK)
appelsk <- function(f, g) any(all.names(body(ns[[f]])) == g)
verifier_egal("lecteurs des règles extraites : P3 et le maintien (date_capital_pas), P1 et le maintien (.capital_structure_familiale), P3 et les rentes (taux_tarif_version), dossiers et clés (garantie en vigueur) ; une définition chacune",
              list(appelsk(".echeancier_contrat", "date_capital_pas"), appelsk(".pas_maintien", "date_capital_pas"),
                   appelsk(".reconstituer_capital", ".capital_structure_familiale"), appelsk(".capital_maintien_deces", ".capital_structure_familiale"),
                   appelsk("provisions_individuelles", "taux_tarif_version"), appelsk(".rentes_calcul", "taux_tarif_version"),
                   appelsk("garantie_en_vigueur_dossiers", "garantie_en_vigueur_cles"), appelsk("garantie_en_vigueur_dossiers", ".gev_brut")),
              list(TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE, FALSE))
verifier_egal("garanties du terme de l'arrêt : celles du lien maintien_garantie_deces du catalogue",
              setequal(ns$.GARANTIES_TERME_ARRET, ns$garanties_liees_maintien(catalogue_garanties(), "deces")), TRUE)

section("maintien_deces_presume : fonction de l'indicateur, appel direct (spécification de B5c, § 9.4 ; #106)")
# Le poste, qui émettra ces lignes, n'existe pas encore : .indicateurs_maintien_presume() est appelée ici.
presumek <- function(v) ns$.indicateurs_maintien_presume(v, "deces", "maintien_garantie_deces")
lignep <- function(ct, gs) paste0("id_contrat=", ct, ";id_garantie_souscrite=", gs)
verifier_egal("construite-maintien-01 : une ligne, GD4 (clause FALSE, GI4 et GV4) ; GD1, GD2, GD3 et GD5 (clause TRUE) sans ligne",
              presumek(vk),
              data.frame(regle = "maintien_deces_presume", poste = "maintien_garantie_deces", garantie = "deces", valeur_regle = NA_real_,
                         valeur_retenue = NA_real_, depassement = TRUE, detail = lignep("CT4", "GD4"), stringsAsFactors = FALSE))
# base `b` dont les lignes `ids` de garanties_souscrites reçoivent `valeur` dans `colonne`
modifg <- function(ids, colonne, valeur, b = bk) {
  b$garanties_souscrites[[colonne]][b$garanties_souscrites$id_garantie_souscrite %in% ids] <- valeur
  b
}
retireg <- function(ids) {
  b <- bk
  b$garanties_souscrites <- b$garanties_souscrites[!(b$garanties_souscrites$id_garantie_souscrite %in% ids), ]
  b$parametres <- b$parametres[!(b$parametres$id_garantie_souscrite %in% ids), ]
  b$dossiers <- b$dossiers[!(b$dossiers$id_garantie_souscrite %in% ids), ]
  b
}
# CT4 en contrat individuel : assuré au contrat, ni adhérent ni affiliation ; la clause FALSE y est
# refusée (hors_domaine, portée ligne) et reste lisible
individuelk <- bk
i4k <- individuelk$contrats$id_contrat == "CT4"
individuelk$contrats[i4k, c("nature_contrat", "id_adherent", "id_assure")] <- list("individuel", NA_character_, "AK7")
individuelk$contrats$date_terme[i4k] <- D("2045-01-01")
individuelk$affiliations <- individuelk$affiliations[individuelk$affiliations$id_contrat != "CT4", ]
natrefk <- bk
natrefk$contrats$nature_contrat[natrefk$contrats$id_contrat == "CT4"] <- "zzz"
sans_ligne <- list(
  clause_TRUE = modifg("GD4", "maintien_deces", TRUE), clause_NA = modifg("GD4", "maintien_deces", NA),
  incapacite_seule = retireg("GV4"), invalidite_seule = retireg("GI4"),
  college_autre_invalidite = modifg("GV4", "college", "cadres"), college_autre_deces = modifg("GD4", "college", "cadres"),
  contrat_autre = modifg("GV4", "id_contrat", "CT3"), individuel = individuelk, nature_refusee = natrefk,
  college_refuse = modifg(c("GD4", "GI4", "GV4"), "college", "a;b"),
  deces_echu = modifg("GD4", "date_fin", D("2025-12-30")), incapacite_echue = modifg("GI4", "date_fin", D("2025-12-30")),
  deces_futur = modifg("GD4", "date_effet", D("2026-01-01")), invalidite_future = modifg("GV4", "date_effet", D("2026-01-01")))
verifier_egal("cas sans ligne : aucune table refusée en portée table (sinon la vue la masquerait et le cas ne prouverait rien)",
              names(Filter(function(b) any(vuek(b)$bilan$refus_tables$portee %in% "table"), sans_ligne)), character(0))
verifier_egal("aucune ligne : clause TRUE ou NA, une seule garantie d'arrêt, collège ou contrat différent, contrat individuel, nature ou collège refusé, garantie non en vigueur à l'arrêté",
              vapply(sans_ligne, function(b) nrow(presumek(vuek(b))), 0L), vapply(sans_ligne, function(b) 0L, 0L))
verifier_egal("aucune ligne : colonnes de .indicateurs_vides()", presumek(vuek(sans_ligne$clause_TRUE)), ns$.indicateurs_vides())
verifier_egal("bornes incluses : garanties de CT4 qui finissent, ou prennent effet, à l'arrêté : une ligne",
              list(presumek(vuek(modifg(c("GD4", "GI4", "GV4"), "date_fin", Ak)))$detail,
                   presumek(vuek(modifg(c("GD4", "GI4", "GV4"), "date_effet", Ak)))$detail),
              rep(list(lignep("CT4", "GD4")), 2L))
# deux versions de la garantie décès : seule la version en vigueur à l'arrêté compte
versionsk <- function(clause_1, clause_2) {
  b <- modifg("GD4", "date_fin", D("2025-06-30"), modifg("GD4", "maintien_deces", clause_1))
  g <- b$garanties_souscrites[b$garanties_souscrites$id_garantie_souscrite == "GD4", ]
  g$id_garantie_souscrite <- "GD4B"
  g$date_effet <- D("2025-07-01")
  g$date_fin <- D(NA)
  g$maintien_deces <- clause_2
  b$garanties_souscrites <- rbind(b$garanties_souscrites, g)
  presumek(vuek(b))$detail
}
verifier_egal("deux versions de GD4 : clause FALSE sur la seule version échue, aucune ligne ; sur les deux, une ligne pour la version en vigueur",
              list(versionsk(FALSE, TRUE), versionsk(TRUE, FALSE), versionsk(FALSE, FALSE)),
              list(character(0), lignep("CT4", "GD4B"), lignep("CT4", "GD4B")))
# vues altérées : couverture exclue pour engagement, exclusion d'une autre famille, garantie non
# retenue, date de fin de GI4 tenue pour inconnue (D02a sous H : verdict NA)
gsk <- function(id) bk$garanties_souscrites$id_garantie_souscrite == id
# (une vue neuve par cas : le contexte d'une vue est un environnement, partagé par ses copies)
alterek <- lapply(c(garantie_exclue = 1L, contrat_exclu = 2L, autre_famille = 3L, deces_non_retenue = 4L, incapacite_non_retenue = 5L,
                    date_inconnue = 6L, incapacite_exclue = 7L, arrets_exclus = 8L), function(i) vuek(bk))
alterek$garantie_exclue$exclu$engagement$garanties_souscrites[gsk("GD4")] <- TRUE
alterek$contrat_exclu$exclu$engagement$contrats[bk$contrats$id_contrat == "CT4"] <- TRUE
alterek$autre_famille$exclu$triangle$garanties_souscrites[gsk("GD4")] <- TRUE
alterek$deces_non_retenue$ctx$retenu$garanties_souscrites[gsk("GD4")] <- FALSE
alterek$incapacite_non_retenue$ctx$retenu$garanties_souscrites[gsk("GI4")] <- FALSE
alterek$incapacite_exclue$exclu$engagement$garanties_souscrites[gsk("GI4")] <- TRUE
alterek$arrets_exclus$exclu$engagement$garanties_souscrites[gsk("GI4") | gsk("GV4")] <- TRUE
alterek$date_inconnue$ctx$d02a$garanties_souscrites$date_fin <- list(masque = gsk("GI4"))
verifier_egal("vues altérées : garantie ou contrat exclu pour engagement, garantie non retenue, incapacite de verdict NA : aucune ligne ; exclusion pour triangle seulement, garanties d'arrêt exclues pour engagement (comptées comme portées) : une ligne",
              list(vapply(alterek, function(v) nrow(presumek(v)), 0L),
                   as.vector(ns$garantie_en_vigueur_cles(alterek$date_inconnue, "incapacite", "CT4", "ensemble", Ak))),
              list(c(garantie_exclue = 0L, contrat_exclu = 0L, autre_famille = 1L, deces_non_retenue = 0L, incapacite_non_retenue = 0L,
                     date_inconnue = 0L, incapacite_exclue = 1L, arrets_exclus = 1L), NA))
# données refusées : aucune valeur refusée n'est lue, en portée table, colonne ou ligne, à l'arrêté et à
# l'extraction (vue totale : une table refusée n'y est pas masquée) ; un avertissement serait une erreur
# (options(warn = 2))
doublek <- function(table, colonne, id) { b <- bk; x <- b[[table]]; b[[table]] <- rbind(x, x[x[[colonne]] == id, ]); b }
typek <- function(table, colonne, f, b = bk) { b[[table]][[colonne]] <- f(b[[table]][[colonne]]); b }
chevauchement <- bk
gi4b <- bk$garanties_souscrites[gsk("GI4"), ]
gi4b$id_garantie_souscrite <- "GI4B"
gi4b$date_effet <- D("2020-01-01")
chevauchement$garanties_souscrites <- rbind(bk$garanties_souscrites, gi4b)
refusesk <- list(
  GD4_double = doublek("garanties_souscrites", "id_garantie_souscrite", "GD4"), CT4_double = doublek("contrats", "id_contrat", "CT4"),
  chevauchement_GI4 = chevauchement, GD1_orpheline = modifg("GD1", "id_contrat", "ZZ"),
  id_contrat_facteur = typek("contrats", "id_contrat", factor), nature_facteur = typek("contrats", "nature_contrat", factor),
  nature_numerique = typek("contrats", "nature_contrat", function(x) as.numeric(factor(x))),
  college_entier = typek("garanties_souscrites", "college", function(x) as.integer(factor(x))),
  clause_caractere = typek("garanties_souscrites", "maintien_deces", as.character),
  date_fin_caractere = typek("garanties_souscrites", "date_fin", as.character, modifg("GD4", "date_fin", D("2025-06-30"))),
  date_effet_caractere = typek("garanties_souscrites", "date_effet", as.character))
for (g in c("GD4", "GI4", "GV4")) {
  refusesk[[paste0("effet_1800_", g)]] <- modifg(g, "date_effet", D("1800-01-01"))
  refusesk[[paste0("fin_9999_", g)]] <- modifg(g, "date_fin", D("9999-12-31"))
}
arretesk <- c(arrete = "2025-12-31", extraction = "2026-01-31")
detailsk <- function(bases) lapply(bases, function(b) lapply(arretesk, function(a) presumek(vuek(b, D(a)))$detail))
verifier_egal("données refusées, à l'arrêté et à l'extraction : aucune ligne, ni erreur, ni avertissement",
              detailsk(refusesk), lapply(refusesk, function(b) lapply(arretesk, function(a) character(0))))
# refus du bilan (« table.colonne portée ») sur les deux tables lues
refusk <- function(b, a) {
  x <- vuek(b, D(a))$bilan$refus_tables
  x <- x[x$table %in% c("contrats", "garanties_souscrites"), ]
  if (nrow(x) == 0L) return(character(0))
  sort(unique(paste0(x$table, ".", x$colonne, " ", x$portee)), method = "radix")
}
# portée sous laquelle le bilan nomme la donnée, aux deux arrêtés ; seule la date d'effet en caractère
# diffère (la visibilité de la table n'y est pas déterminable avant l'extraction)
bilank <- list(
  GD4_double = c("garanties_souscrites.NA table", "garanties_souscrites.id_garantie_souscrite table"),
  CT4_double = c("contrats.id_contrat table", "garanties_souscrites.NA table"), chevauchement_GI4 = "garanties_souscrites.NA table",
  GD1_orpheline = "garanties_souscrites.id_contrat table",
  id_contrat_facteur = c("contrats.id_contrat table", "garanties_souscrites.NA table"),
  nature_facteur = "contrats.nature_contrat colonne", nature_numerique = "contrats.nature_contrat colonne",
  college_entier = "garanties_souscrites.college colonne", clause_caractere = "garanties_souscrites.maintien_deces colonne",
  date_fin_caractere = "garanties_souscrites.date_fin colonne", date_effet_caractere = "garanties_souscrites.date_effet colonne")
for (g in c("GD4", "GI4", "GV4")) {
  bilank[[paste0("effet_1800_", g)]] <- "garanties_souscrites.date_effet ligne"
  bilank[[paste0("fin_9999_", g)]] <- "garanties_souscrites.date_fin ligne"
}
bilank <- lapply(bilank, function(x) list(arrete = x, extraction = x))
bilank$date_effet_caractere$arrete <- c("garanties_souscrites.NA table", "garanties_souscrites.date_effet colonne")
verifier_egal("données refusées : le bilan de la base nomme la donnée dans chaque cas, à l'arrêté et à l'extraction",
              lapply(refusesk, function(b) lapply(arretesk, function(a) refusk(b, a))), bilank)
# contre-témoins : le refus ne touche ni une version du contrat de GD4, ni une colonne lue
temoinsk <- list(effet_1800_GI1 = modifg("GI1", "date_effet", D("1800-01-01")), fin_9999_GI1 = modifg("GI1", "date_fin", D("9999-12-31")),
                 gestionnaire = typek("contrats", "gestionnaire", function(x) rep(1, length(x))))
verifier_egal("contre-témoins : date refusée de GI1 (CT1), colonne non lue refusée (contrats.gestionnaire) : ligne GD4 gardée, refus au bilan",
              list(detailsk(temoinsk), vapply(temoinsk, refusk, "", a = "2025-12-31")),
              list(lapply(temoinsk, function(b) lapply(arretesk, function(a) lignep("CT4", "GD4"))),
                   c(effet_1800_GI1 = "garanties_souscrites.date_effet ligne", fin_9999_GI1 = "garanties_souscrites.date_fin ligne",
                     gestionnaire = "contrats.gestionnaire colonne")))
# tri, collège réel, contrat résilié (contrats.date_fin non lue), clause sans tarif
inversee <- modifg(c("GD1", "GD5"), "taux_technique_tarif", NA_real_, modifg(c("GD1", "GD5"), "maintien_deces", FALSE))
inversee$garanties_souscrites <- inversee$garanties_souscrites[rev(seq_len(nrow(inversee$garanties_souscrites))), ]
cadresk <- modifg(c("GD4", "GI4", "GV4"), "college", "cadres")
cadresk$affiliations$college[cadresk$affiliations$id_contrat == "CT4"] <- "cadres"
resiliek <- bk
k4 <- resiliek$contrats$id_contrat == "CT4"
resiliek$contrats[k4, c("date_fin", "motif_fin", "date_saisie_fin")] <- resiliek$contrats[resiliek$contrats$id_contrat == "CT2",
                                                                                         c("date_fin", "motif_fin", "date_saisie_fin")]
a7k <- resiliek$affiliations$id_affiliation == "AF7"
resiliek$affiliations[a7k, c("date_fin", "motif_fin")] <- resiliek$affiliations[resiliek$affiliations$id_affiliation == "AF3",
                                                                              c("date_fin", "motif_fin")]
positifsk <- list(lignes_inversees = inversee, college_cadres = cadresk, resilie_sans_fin = resiliek,
                  resilie_garanties_closes = modifg(c("GD4", "GI4", "GV4"), "date_fin", D("2025-06-30"), resiliek),
                  GD2_sans_tarif = modifg("GD2", "taux_technique_tarif", NA_real_, modifg("GD2", "maintien_deces", FALSE)))
verifier_egal("lignes triées par garantie souscrite (table inversée) ; collège cadres ; CT4 résilié le 30/06/2025 : une ligne si ses garanties n'ont pas de fin, aucune si elles sont closes ; GD2 (CT2 résilié, clause FALSE, tarif manquant) et GD4 ; aucun refus sur les deux tables lues",
              list(lapply(positifsk, function(b) presumek(vuek(b))$detail), unlist(lapply(positifsk, refusk, a = "2025-12-31"), use.names = FALSE)),
              list(list(lignes_inversees = lignep(c("CT1", "CT4", "CT5"), c("GD1", "GD4", "GD5")), college_cadres = lignep("CT4", "GD4"),
                        resilie_sans_fin = lignep("CT4", "GD4"), resilie_garanties_closes = character(0),
                        GD2_sans_tarif = lignep(c("CT2", "CT4"), c("GD2", "GD4"))), character(0)))
# D02a exclue par déclaration : fin de GI4 avant son effet
v02a <- ns$vue_a_date(modifg("GI4", "date_fin", D("2010-01-01")), Ak,
                      c(declk, list(exclusions = data.frame(motif = "D02a", famille = ns$FAMILLES_CALCUL, action = "exclure",
                                                            stringsAsFactors = FALSE))), convk)
verifier_egal("D02a `exclure` déclaré, GI4 à date de fin antérieure à l'effet : GI4 exclue pour engagement, aucune ligne",
              list(bk$garanties_souscrites$id_garantie_souscrite[v02a$exclu$engagement$garanties_souscrites], nrow(presumek(v02a))),
              list("GI4", 0L))
# décomptes du § 9.4 aux deux arrêtés, sous les déclarations du jeu ; lignes dans l'ordre des identifiants
decomptep <- function(nom) {
  j <- lire_jeu(file.path(racine, "inst", "extdata", "jeux", nom))
  lapply(c("2025-12-31", "2024-12-31"), function(a) {
    presumek(ns$vue_a_date(j$base, D(a), b5_declarations_incapacite(j, D(a)), convk))$detail
  })
}
attendup <- function(n) lignep(sprintf("CT%02d", seq_len(n)), sprintf("GS%03d", 3L * seq_len(n) - 2L))
jeuxp <- c(`v1-modeste-04` = 5L, `v1-modeste-06` = 6L, `v1-modeste-07` = 5L, `v1-modeste-08` = 6L)
verifier_egal("§ 9.4 : v1-modeste-04 5, -06 6, -07 5, -08 6 lignes, les mêmes aux deux arrêtés",
              lapply(stats::setNames(names(jeuxp), names(jeuxp)), decomptep), lapply(jeuxp, function(n) rep(list(attendup(n)), 2L)))
verifier_egal("§ 9.4 : construite-deces-02, aucune ligne aux deux arrêtés",
              vapply(c("2025-12-31", "2024-12-31"), function(a) nrow(presumek(b2_vue(b2_base_construite_deces_02(), D(a)))), 0L, USE.NAMES = FALSE),
              c(0L, 0L))
verifier_egal("aucun lecteur dans le package avant la naissance du poste ; aucune ligne maintien_garantie_deces au catalogue",
              list(any(vapply(ls(ns, all.names = TRUE), function(f) is.function(ns[[f]]) && f != ".indicateurs_maintien_presume" &&
                                any(all.names(body(ns[[f]])) == ".indicateurs_maintien_presume"), NA)),
                   "maintien_garantie_deces" %in% catalogue_garanties()$postes$poste), list(FALSE, FALSE))
