# Tests de la branche B5c (spécification docs/specifications/b5c-maintien-garantie-deces-v1.md) sur la
# base construite `construite-maintien-01` (§ 11.1 et § 11.2, tests/b5c_bases.R) : état de l'arrêt de
# travail lu au grain du sinistre (§ 3 ; #166), méthodes du maintien de la garantie décès (§ 5),
# indicateur de présomption (§ 9.4 ; #106), poste maintien_garantie_deces et couples G1 et G2 (#414). Exécuté par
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
# les lettres accentuées des messages d'erreur sont lues par « .{1,8} » : sous une locale C, stop()
# les rend en <U+00E9>
verifier("arguments : `vue` qui n'est pas une vue_provie, famille hors de FAMILLES_CALCUL : messages d'erreur",
         grepl("^etats_sinistres_arret_vue\\(\\) : `vue` doit .{1,8}tre un objet vue_provie$", messagek(bk, "engagement")) &&
           grepl(paste0("^erreur interne de provie : etats_sinistres_arret_vue\\(\\) : `famille` doit .{1,8}tre un code de ",
                        "FAMILLES_CALCUL \\(", paste(ns$FAMILLES_CALCUL, collapse = ", "), "\\)$"), messagek(vk, "zzz")))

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
messages_rang1k <- c(erreurk(decesk(avec(um[1L, ], date_entree_etat = D(NA)))), erreurk(decesk(avec(u8, date_entree_etat = D(NA)))),
                     erreurk(decesk(avec(um[1L, ], date_entree_etat = Ak + 1))), erreurk(decesk(avec(um[1L, ], date_naissance = D(NA)))),
                     erreurk(ns$.terme_arret_deces(vk, "CT1", "ensemble", D(NA), 62L)))
# la dernière lettre accentuée est lue par « (.|<U\+00E9>) » : « .{1,8} » en fin de motif admettrait
# jusqu'à 7 caractères de plus et affaiblirait l'ancre de fin
motif_entreek <- paste0("^erreur interne de provie : \\.deces_arret_unite\\(\\) : date d'entr.{1,8}e dans l'.{1,8}tat ",
                        "inconnue ou post.{1,8}rieure .{1,8} l'arr.{1,8}t(.|<U\\+00E9>)$")
motifs_rang1k <- c(rep(motif_entreek, 3L), "^erreur interne de provie : \\.deces_arret_unite\\(\\) : date de naissance inconnue$",
                   "^erreur interne de provie : \\.terme_arret_deces\\(\\) : survenance inconnue$")
verifier("date d'entrée dans l'état NA (terme atteint ou non) ou postérieure à l'arrêté, naissance NA : erreur interne ; survenance NA au terme de l'arrêt : erreur interne",
         length(messages_rang1k) == length(motifs_rang1k) && all(mapply(grepl, motifs_rang1k, messages_rang1k)))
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
              data.frame(age = c(62, 60, NA), origine = c("invalidite", "incapacite", NA), version = c("GV4", "GI4", "GV4"), arret = c(NA, NA, "parametre_non_determine"),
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
                rep(list(data.frame(age = NA_real_, origine = NA_character_, version = "GV4", arret = "parametre_non_determine", attente = FALSE,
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
                   grepl("^erreur interne de provie : date_capital_pas\\(\\) : r.{1,8}gle zzz sans branche$",
                         erreurk(ns$date_capital_pas(1, 2, "zzz")))),
              list(c(11, 41), c(11, 11, 11, 25), TRUE))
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
# Émission par le poste : dernières sections de ce fichier (§ 16, rang 3c, critère 8).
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

section("poste maintien_garantie_deces : couples G1 et G2 (spécification de B5c, § 9.3, § 11.4 et § 12 ; § 16, rang 3c, critères 2, 4 et 5 ; #414)")
source(file.path(racine, "tests", "references.R"))
POSTEM <- "maintien_garantie_deces"
catm <- catalogue_garanties()
rm12 <- lapply(c(G1 = "G1", G2 = "G2"), function(n) calculer_couple(entrees_couple(which(COUPLES_REFERENCE$couple == n))))
celm <- function(r, poste = POSTEM) r$provisions[r$provisions$poste == poste & r$provisions$segmentation == "ensemble", ]
unitesm <- c("SK11|GD1", "SK1|GD1", "SK2|GD1", "SK3|GD2", "SK4|GD3", "SK5A|GD1", "SK6|GD1", "SK8|GD1", "SK9|GD5")
# valeurs de la voie 1 (attenduk, ordre de `idm`), sans SK5B, SK8 à 0
valeursm <- lapply(attenduk[c("g1", "g2")], function(v) { v <- c(stats::setNames(v, idm), SK8 = 0); unname(v[sub("\\|.*$", "", unitesm)]) })
for (n in names(rm12)) {
  d <- rm12[[n]]$dossiers
  verifier_egal(paste0("critères 2, 4 et 5, ", n, " : neuf unités (clé composite), SK6 (portabilité) et SK8 (à 0) comprises ; SK5B (écarté), SK7 (clause FALSE) et SK10 (décès) absents ; valeurs du § 11.4 (voie 1)"),
                list(d$id_dossier[d$poste == POSTEM], d$montant[d$poste == POSTEM]), list(unitesm, valeursm[[tolower(n)]]), tolerance = TOLK)
  m766 <- vapply(c("sinistres_declares_non_regles", "capitaux_non_reclames", "provision_mathematique_temporaire_deces", "tardifs", POSTEM, "total"),
                 function(p) celm(rm12[[n]], p)$montant, 0, USE.NAMES = FALSE)
  verifier_egal(paste0("critère 2, ", n, " : cellules du § 12 (P1, P2, P3, P4, maintien, total), nombre de dossiers distincts du total"),
                list(m766[-c(2L, 4L)], celm(rm12[[n]])$nombre_dossiers, celm(rm12[[n]], "total")$nombre_dossiers),
                list(c(93600 * (1 + 0.02 * 41 / 365) * 1.01, 5653.15068493151, totauxk[[tolower(n)]],
                       93600 * (1 + 0.02 * 41 / 365) * 1.01 + 5653.15068493151 + totauxk[[tolower(n)]]), 9L, 10L), tolerance = TOLK)
  # zéros exacts par construction (capitaux_non_reclames : aucun dossier ; tardifs : nombre nul, montant affecté à 0)
  verifier_egal(paste0("critère 2, ", n, " : cellules capitaux_non_reclames et tardifs à 0 exact"), m766[c(2L, 4L)], c(0, 0))
}
verifier_egal("critères 2 et 3 : cellule du poste, provision lue au rattachement du plan, méthode et statuts",
              lapply(rm12, function(r) unlist(celm(r)[c("famille", "provision", "methode", "statut_methode", "statut_resultat", "statut_calcul")], use.names = FALSE)),
              list(G1 = c("engagement", "provision_mathematique_vie", "maintien_deces_decompose", "recommandee", "jugement_expert", "calcule"),
                   G2 = c("engagement", "psap_arret_travail", "temporaire_deces_arret", "alternative", "jugement_expert", "calcule")))
d1m <- rm12$G1$dossiers[rm12$G1$dossiers$poste == POSTEM, ]
verifier_egal("unités de G1 : état et date d'entrée de l'automate, jugement_expert pour toutes (SK8 comprise), D03h de SK4 seule ; G2 : aucun code (taux du tarif non lu)",
              list(d1m$etat, d1m$date_entree_etat, unique(d1m$statut_resultat), d1m$hypotheses_defaut,
                   unique(rm12$G2$dossiers$hypotheses_defaut[rm12$G2$dossiers$poste == POSTEM])),
              list(ifelse(sub("\\|.*$", "", unitesm) %in% c("SK2", "SK5A", "SK8", "SK9"), "invalidite", "incapacite"),
                   ek$date_entree_etat[match(sub("\\|.*$", "", unitesm), ek$id_sinistre)], "jugement_expert",
                   ifelse(unitesm == "SK4|GD3", "D03h", ""), ""))
indm <- function(r) { i <- r$indicateurs[r$indicateurs$poste == POSTEM, ]; rownames(i) <- NULL; i }
i1m <- indm(rm12$G1)
i2m <- indm(rm12$G2)
fin_communem <- c("maintien_deces_presume", "maintien_capital_seul", "fin_garantie_avant_terme", "terme_arret_declare", "arrets_multiples")
verifier_egal("§ 9.3 : indicateurs, dans l'ordre ; aucune ligne du contrôle passage <= maintien (critère 7 g)",
              list(i1m$regle, i2m$regle),
              list(c(rep("tarif_vie", 4L), rep("A132_1", 8L), rep("borne_loi_maintien", 3L), fin_communem, "entree_hors_domaine_maintien",
                     "recouvrement_prorata", "maintien_limites"),
                   c("ANC_143_12", fin_communem, "recouvrement_prorata", "maintien_limites")))
lignem <- function(i, regle) lapply(as.list(i[i$regle == regle, c("valeur_regle", "valeur_retenue", "depassement", "detail")]), unname)
verifier_egal("§ 9.3 : contenu des lignes du poste (G1)",
              lapply(c("maintien_deces_presume", "maintien_capital_seul", "fin_garantie_avant_terme", "terme_arret_declare", "arrets_multiples",
                       "entree_hors_domaine_maintien", "maintien_limites"), function(x) lignem(i1m, x)),
              list(list(valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = TRUE, detail = "id_contrat=CT4;id_garantie_souscrite=GD4"),
                   list(valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = NA, detail = "id_contrat=CT2;id_garantie_souscrite=GD2;garanties=rente_conjoint"),
                   list(valeur_regle = 62, valeur_retenue = 60, depassement = TRUE, detail = "id_dossier=SK9|GD5"),
                   list(valeur_regle = NA_real_, valeur_retenue = 62, depassement = NA, detail = "id_dossier=SK4|GD3"),
                   list(valeur_regle = NA_real_, valeur_retenue = 36568.4630825205, depassement = NA,
                        detail = "id_dossier=SK5A|GD1;id_assure=AK5;id_contrat=CT1;ecartes=SK5B|GD1;somme_ecartee=6998.29"),
                   list(valeur_regle = NA_real_, valeur_retenue = 12, depassement = NA, detail = "id_dossier=SK11|GD1;hypothese=mortalite_seule"),
                   list(valeur_regle = NA_real_, valeur_retenue = NA_real_, depassement = NA,
                        detail = "arrets_non_declares;rechute_apres_resiliation;exoneration_supposee;reprise_non_connue")), tolerance = TOLK)
verifier_egal("§ 8 : recouvrement_prorata de G1, 25 038,64 (décès des douze mois qui suivent l'arrêté)", round(lignem(i1m, "recouvrement_prorata")$valeur_retenue, 2), 25038.64)
verifier_egal("§ 7.2, option PSAP : ligne ANC_143_12 complétée de par_analogie, et plafond de la fiche ; aucune sous provision_mathematique_vie",
              list(grepl(";par_analogie$", lignem(i2m, "ANC_143_12")$detail), rm12$G2$fiche$parametres_retenus$plafonds$poste, nrow(rm12$G1$fiche$parametres_retenus$plafonds)),
              list(TRUE, POSTEM, 0L))
verifier_egal("§ 7.2, provision_mathematique_vie : tarif_vie et A132_1 des quatre versions valorisées, à l'effet puis à l'arrêté ; mention hypothese_D03h de GD3",
              list(i1m$detail[1:4], i1m$valeur_retenue[1:4], sub("^id_contrat=(CT.);.*;date=([0-9-]*);.*$", "\\1 \\2", i1m$detail[5:12])),
              list(paste0("id_contrat=CT", c(1:3, 5), ";id_garantie_souscrite=GD", c(1:3, 5), c("", "", ";hypothese_D03h", "")), c(0.01, 0.01, 0, 0.01),
                   paste0("CT", c(1:3, 5), rep(c(" 2015-01-01", " 2025-12-31"), each = 4L))))
em <- rm12$G1$echeanciers
verifier_egal("échéanciers de G1 restitués pour la liste courte (§ 11.3) ; somme par unité = montant de l'unité",
              list(sort(unique(em$cle)), vapply(ECHEANCIERS_MAINTIEN, function(k) sum(em$valeur_actuelle[em$cle == k]), 0, USE.NAMES = FALSE)),
              list(ECHEANCIERS_MAINTIEN, d1m$montant[match(ECHEANCIERS_MAINTIEN, d1m$id_dossier)]), tolerance = TOLK)

pseg <- entrees_couple(which(COUPLES_REFERENCE$couple == "G1"))
pseg$plan$perimetre$segmentations <- list(ct = list(regle = "contrat", segment_non_determine = "nd"))
seg1 <- calculer_couple(pseg)$provisions
seg1 <- seg1[seg1$poste == POSTEM & seg1$segmentation == "ct", ]
verifier_egal("segmentation par contrat (ADR 0010, point 6 : unité à clé composite rangée par sa version) : une cellule par contrat, SK4 (sans dossier) sous CT3",
              list(seg1$segment, seg1$nombre_dossiers, seg1$montant),
              list(paste0("CT", c(1:3, 5)), c(6L, 1L, 1L, 1L), c(sum(valeursm$g1[c(1:3, 6:8)]), valeursm$g1[c(4L, 5L, 9L)])), tolerance = TOLK)
# dossier de la base d'identifiant égal à la clé composite de l'unité du maintien de SK2 (#424 ;
# spécification de B6b, § 8.1) : unités et segments appariés sur (nature, identifiant)
peg <- entrees_couple(which(COUPLES_REFERENCE$couple == "G1"))
peg$plan$perimetre$segmentations <- list(an = list(regle = "annee_survenance"))
neg <- calculer_couple(peg)
peg$base$dossiers$id_dossier[peg$base$dossiers$id_dossier == "DDSK10D"] <- "SK2|GD1"
reg <- calculer_couple(peg)
totg <- reg$provisions[reg$provisions$poste == "total", ]
verifier_egal("#424 : G1, DDSK10D renommé SK2|GD1, segmentation annee_survenance : 10 unités au total (9 avant) ; segments 2022 et 2025 (16 070,72836748 et 158 207,84499630 avant)",
              list(totg$nombre_dossiers[totg$segment == "ensemble"], totg$montant[match(c("2022", "2025"), totg$segment)]),
              list(10L, c(52244.21773257, 122034.35563120)), tolerance = 1e-12)
sg <- reg$donnees$segments
verifier_egal("#424 : mêmes provisions que la base non renommée ; SK2 (36 173,49 €) au segment 2022, le dossier de SK10D au segment 2025 ; colonnes de donnees$segments et de dossiers inchangées",
              list(identical(reg$provisions, neg$provisions), round(reg$dossiers$montant[reg$dossiers$poste == POSTEM & reg$dossiers$id_dossier == "SK2|GD1"], 2),
                   sg$segment[sg$id_dossier %in% "SK2|GD1"][order(sg$id_sinistre[sg$id_dossier %in% "SK2|GD1"], method = "radix")],
                   names(sg), names(reg$dossiers)),
              list(TRUE, 36173.49, c("2025", "2022"), c("id_dossier", "id_sinistre", "id_contrat", "segmentation", "segment"), ns$COLONNES_DOSSIERS))

# Appel du poste seul (calculer_engagement()) : base, plan, tables par usage (b2_tables_v1_03(), ou
# tables modifiées de même usage).
tm0 <- b2_tables_v1_03()
planm <- list(G1 = b5c_plan_maintien("maintien_construite", Ak, tm0), G2 = b5c_plan_maintien("maintien_construite_alternative", Ak, tm0))
resoudrem <- function(cp, t) ns$resoudre_tables(ns$.tables_plan_eclatees(cp$tables), par_identifiant(t), ns$.usages_exiges(ns$.postes_plan(cp, catm), cp, catm))$tables
postem <- function(b, p = planm$G1, t = tm0, v = NULL) {
  cp <- canoniser_plan(p)
  if (is.null(v)) v <- ns$vue_a_date(b, cp$arrete, cp$donnees, cp$conventions)
  ns$.controler_declarations(v$bilan)
  ns$calculer_engagement(v, cp, resoudrem(cp, t), catm, "deces", POSTEM)
}
# arrêt (motif, unité), ou montant du poste et nombre d'unités ; refus : motif et chemin
issuem <- function(expr) {
  r <- tryCatch(expr, refus_provie = function(e) e)
  if (inherits(r, "refus_provie")) return(c("refus", r$motif, paste(c(if (!is.na(r$attendu)) r$attendu, r$identifiants), collapse = " ")))
  c1 <- r$cellules
  if (c1$statut_calcul == "arrete") return(c("arret", c1$motif_arret, attr(c1, "identifiant_arret")))
  c("calcule", sprintf("%.4f", c1$montant), as.character(c1$nombre_dossiers))
}
totalm <- c("calcule", "116098.6542", "9")
modm <- function(b, table, cle, ids, colonne, valeur) { b[[table]][[colonne]][b[[table]][[cle]] %in% ids] <- valeur; b }
ajoutm <- function(b, table, ...) { b[[table]] <- rbind(b[[table]], b2_tab(table, ...)); b }
hypm <- function(p, motif, valeur, poste = "tous") {
  p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(ns$REFERENTIELS, function(r) list(motif = motif, referentiel = r, poste = poste, valeur = valeur)))
  p
}
exclm <- function(p, motif, action, familles = ns$FAMILLES_CALCUL) {
  p$donnees$exclusions <- c(p$donnees$exclusions, lapply(familles, function(f) list(motif = motif, famille = f, action = action)))
  p
}
paramm <- function(p, nom, valeur) { p$postes$deces[[POSTEM]]$parametres[[nom]] <- valeur; p }
# `expr` calculé, la fonction `f` du package remplacée par `par` ; fonction rétablie ensuite
neutralisem <- function(f, par, expr) {
  sauvee <- ns[[f]]
  utils::assignInNamespace(f, par, "provie")
  on.exit(utils::assignInNamespace(f, sauvee, "provie"))
  expr
}
unitem <- function(r, k) r$dossiers$montant[r$dossiers$id_dossier == k]

section("poste maintien_garantie_deces : rattachement (spécification de B5c, § 7 ; § 16, rang 3c, critère 3)")
p_psap <- planm$G1
p_psap$postes$deces[[POSTEM]]$parametres$rattachement <- "psap_arret_travail"
p_psap$tables$serie_tme$fin_fenetre_143_12 <- "mois_clos_arrete"
p_psap$taux$deces[[POSTEM]]$comptes_sociaux <- 0.015
p_psap$frais$deces[[POSTEM]]$comptes_sociaux <- list(taux_chargement_psap = 0.01)
r_psap <- postem(bk, p_psap)
r_g1 <- postem(bk)
probam <- function(r) r$echeanciers[c("cle", "date", "etat", "type_flux", "probabilite")]
verifier_egal("critère 3 : décomposée sous psap_arret_travail (0,015 ; 0,01) : provision, contrôle de taux et chargement changés, valeurs du § 11.5 ; probabilités et capitaux identiques à ceux de G1",
              list(r_psap$cellules$provision, r_psap$cellules$montant, intersect(r_psap$indicateurs$regle, c("ANC_143_12", "tarif_vie", "A132_1")),
                   identical(probam(r_psap), probam(r_g1)),
                   identical(r_psap$echeanciers$flux[r_psap$echeanciers$type_flux == "capital_unique"], r_g1$echeanciers$flux[r_g1$echeanciers$type_flux == "capital_unique"])),
              list("psap_arret_travail", totauxk[["psap"]], "ANC_143_12", TRUE, TRUE), tolerance = TOLK)
bmut <- bk
bmut$extraction$type_organisme <- "mutuelle"
i_mut <- postem(bmut)$indicateurs
verifier_egal("mutuelle (QB5c-4 (a)) : mention mutuelle_par_interpretation à la fin des huit lignes A132_1, et d'elles seules",
              list(sum(grepl(";mutuelle_par_interpretation$", i_mut$detail)), all(i_mut$regle[grepl("mutuelle_par_interpretation", i_mut$detail)] == "A132_1")), list(8L, TRUE))

section("poste maintien_garantie_deces : population (spécification de B5c, § 4 et § 9.1 ; docs/handoff.md, rang 3c ; #414)")
# survenance non déterminée de SK1, SK2, SK4 (arrêt au motif de la ligne, ou parametre_non_determine) et
# de SK7 (clause FALSE : jamais un arrêt)
survm <- function(s, date, p = planm$G1) issuem(postem(modm(bk, "sinistres", "id_sinistre", s, "date_survenance", D(date)), p))
clesm <- c(SK1 = "SK1|GD1", SK2 = "SK2|GD1", SK4 = "SK4|GD3")
sansm <- function(s) sprintf("%.4f", totauxk[["g1"]] - valeursm$g1[match(clesm[[s]], unitesm)])
cas_surv <- list(absente = function(s) survm(s, NA), refusee = function(s) survm(s, "2027-06-01"),
                 posterieure_conserver = function(s) survm(s, "2026-01-15", exclm(planm$G1, "D02a", "conserver")),
                 inconnue_D02a = function(s) survm(s, "2026-01-15", hypm(planm$G1, "D02a", "regle")),
                 posterieure_exclure = function(s) survm(s, "2026-01-15", exclm(planm$G1, "D02a", "exclure")))
verifier_egal("survenance absente, refusée (D02c), postérieure à l'arrêté (conserver) ou inconnue (D02a sous H) : SK1, SK2 et SK4 arrêtent le poste ; sous `exclure`, sinistre hors population",
              lapply(cas_surv, function(f) lapply(stats::setNames(names(clesm), names(clesm)), f)),
              list(absente = lapply(clesm, function(k) c("arret", "manquant_obligatoire", k)), refusee = lapply(clesm, function(k) c("arret", "D02c", k)),
                   posterieure_conserver = lapply(clesm, function(k) c("arret", "parametre_non_determine", k)),
                   inconnue_D02a = lapply(clesm, function(k) c("arret", "parametre_non_determine", k)),
                   posterieure_exclure = lapply(stats::setNames(names(clesm), names(clesm)), function(s) c("calcule", sansm(s), "8"))))
verifier_egal("SK7 (clause FALSE) : aucun de ces cas n'arrête le poste", lapply(cas_surv, function(f) f("SK7")), lapply(cas_surv, function(f) totalm))
verifier_egal("sans événement d'entrée (sans_entree) : SK1 et SK4 arrêtent le poste, SK7 non",
              lapply(c("SK1", "SK4", "SK7"), function(s) issuem(postem(sans_evenementk(bk, s)))),
              list(c("arret", "parametre_non_determine", "SK1|GD1"), c("arret", "parametre_non_determine", "SK4|GD3"), totalm))
# sinistre exclu écarté avant toute lecture de sa cause : SK1 sans événement d'entrée ni survenance sûre
verifier_egal("sinistre exclu pour engagement (D02a `exclure`), sans événement d'entrée : écarté avant la lecture de sa cause, aucun arrêt",
              issuem(postem(modm(sans_evenementk(bk, "SK1"), "sinistres", "id_sinistre", "SK1", "date_survenance", D("2026-01-15")),
                            exclm(planm$G1, "D02a", "exclure"))), c("calcule", sansm("SK1"), "8"))
sortiem <- function(b, s, sortie, rechute = NULL, motif = "reprise_travail") {
  t <- c("sortie", if (!is.null(rechute)) "rechute")
  ajoutm(b, "evenements", id_evenement = paste0("EVR", s, seq_along(t)), id_sinistre = s, type_evenement = t, date_effet = D(c(sortie, rechute)),
         date_saisie = D(c(sortie, rechute)) + 3, motif = c(motif, if (!is.null(rechute)) NA))
}
verifier_egal("sortie sans motif : hors population (D05) ; suivie d'une rechute : arrêt ; motif de sortie refusé : arrêt au motif du refus, jamais un retrait silencieux",
              list(issuem(postem(sortiem(bk, "SK1", "2025-06-01", motif = NA), hypm(planm$G1, "D05", "signalement"))),
                   issuem(postem(sortiem(bk, "SK1", "2025-06-01", "2025-06-20", motif = NA),
                                 exclm(hypm(planm$G1, "D05", "signalement"), "D12", "conserver", "engagement"))),
                   issuem(postem(sortiem(bk, "SK1", "2025-06-01", motif = "zz")))),
              list(c("calcule", sansm("SK1"), "8"), c("arret", "parametre_non_determine", "SK1|GD1"), c("arret", "hors_domaine", "SK1|GD1")))
# décès et IAD de AK1 (§ 4.3)
sinm <- function(b, id, nature, surv, as = "AK1") {
  ajoutm(b, "sinistres", id_sinistre = id, id_assure = as, nature_sinistre = nature, date_survenance = D(surv), date_declaration = D(surv) + 3,
         canal_declaration = "assure", cause = "maladie", gestionnaire = "interne", date_saisie = D(surv) + 4)
}
verifier_egal("décès de l'assuré sans sortie de l'arrêt : avant l'arrêté, hors population ; après, maintien inchangé ; survenance du décès absente : arrêt",
              list(issuem(postem(sinm(bk, "SD1", "deces", "2025-12-20"))), issuem(postem(sinm(bk, "SD1", "deces", "2026-01-05"))),
                   issuem(postem(modm(sinm(bk, "SD1", "deces", "2025-12-20"), "sinistres", "id_sinistre", "SD1", "date_survenance", D(NA))))),
              list(c("calcule", sansm("SK1"), "8"), totalm, c("arret", "manquant_obligatoire", "SK1|GD1")))
# AK1 affilié aussi à CT3 (clause TRUE, forfait) : deux unités de SK1
b2cm <- ajoutm(bk, "affiliations", id_affiliation = "AF1B", id_assure = "AK1", id_contrat = "CT3", college = "ensemble", type_affiliation = "cotisant",
               date_debut = D("2015-01-01"), date_saisie = D("2015-01-05"), salaire_reference = 36500)
iadm <- function(gs = "GD1", capital = NULL, cloture = FALSE, b = bk) {
  b <- ajoutm(sinm(b, "SIAD", "iad", "2025-11-01"), "dossiers", id_dossier = "DIAD", id_sinistre = "SIAD", id_garantie_souscrite = gs, date_ouverture = D("2025-11-12"))
  b$garanties_souscrites$option_iad[b$garanties_souscrites$id_garantie_souscrite %in% gs] <- TRUE
  if (!is.null(capital)) b <- ajoutm(b, "evenements", id_evenement = "EVIADF", id_dossier = "DIAD", id_sinistre = "SIAD", type_evenement = "fixation_capital",
                                     date_effet = D("2025-12-01"), date_saisie = D("2025-12-02"), montant = capital)
  if (cloture) b <- ajoutm(b, "evenements", id_evenement = "EVIADC", id_dossier = "DIAD", id_sinistre = "SIAD", type_evenement = "cloture_dossier",
                           date_effet = D("2025-12-05"), date_saisie = D("2025-12-06"), motif = "refus")
  b
}
p_iad <- planm$G1
# même valeur aux deux postes (#434)
for (po in c("sinistres_declares_non_regles", "capitaux_non_reclames")) p_iad$postes$deces[[po]]$parametres$probabilite_reconnaissance_iad <- 0.7
r_iad <- postem(iadm(), p_iad)
verifier_egal("IAD ouverte sans capital fixé, même contrat : probabilités de SK1 x (1 - 0,7), ligne iad_en_cours ; autres unités inchangées",
              list(unitem(r_iad, "SK1|GD1"), r_iad$cellules$montant, lignem(r_iad$indicateurs, "iad_en_cours")),
              list(0.3 * valeursm$g1[2L], totauxk[["g1"]] - 0.7 * valeursm$g1[2L],
                   list(valeur_regle = NA_real_, valeur_retenue = 0.7, depassement = NA, detail = "id_dossier=SK1|GD1;dossier_iad=DIAD")), tolerance = TOLK)
verifier_egal("IAD : capital fixé, unité hors population ; dossier clos sans capital, sans effet ; capital fixé au contrat CT3, unité SK1|GD3 seule retirée ; capital refusé (D09), arrêt",
              list(issuem(postem(iadm(capital = 94900), p_iad)), issuem(postem(iadm(cloture = TRUE), p_iad)), issuem(postem(iadm("GD3", 80000, b = b2cm), p_iad)),
                   issuem(postem(iadm(capital = -5), p_iad))),
              list(c("calcule", sansm("SK1"), "8"), totalm, totalm, c("arret", "D09", "SK1|GD1")))
# dossier d'IAD clos (§ 4.3, 0.1.9) : retrait si le capital est versé (regle, depot_cdc) ou encore dû
# (fixé, dossier non clos), sans effet sinon ; fixation de 94 900 le 01/12/2025, clôture le 05/12/2025
evtm <- function(b, id, type, date, motif = NA_character_, montant = NA_real_, dossier = "DIAD", sinistre = "SIAD") {
  ajoutm(b, "evenements", id_evenement = id, id_dossier = dossier, id_sinistre = sinistre, type_evenement = type, date_effet = D(date),
         date_saisie = D(date) + 1, motif = motif, montant = montant)
}
closm <- function(motif, capital = 94900, paye = FALSE) {
  b <- evtm(iadm(capital = capital), "EVIADC", "cloture_dossier", "2025-12-05", motif)
  if (paye) b <- ajoutm(b, "prestations", id_prestation = "PRIAD", id_dossier = "DIAD", type_prestation = "capital", nature_mouvement = "paiement",
                        montant = 94900, date_reglement = D("2025-12-04"), date_saisie = D("2025-12-04"))
  b
}
# montant, nombre d'unités et nombre de lignes iad_en_cours du poste
iadcm <- function(b, p = p_iad) {
  r <- postem(b, p)
  list(r$cellules$montant, r$cellules$nombre_dossiers, sum(r$indicateurs$regle == "iad_en_cours"))
}
gardeem <- list(116098.6541997188, 9L, 0L)
retireem <- list(108702.303566062, 8L, 0L)
for (motif in c("refus", "sans_suite", "prescription", "autre")) {
  verifier_egal(paste0("IAD : capital fixé puis dossier clos de motif ", motif, " : sans effet, SK1 garde son maintien"),
                iadcm(closm(motif)), gardeem, tolerance = TOLK)
}
verifier_egal("IAD : capital fixé puis dossier clos de motif manquant, D05 S puis H : sans effet",
              lapply(c("signalement", "motif=sans_suite;decompte=compte"), function(h) iadcm(closm(NA_character_), hypm(p_iad, "D05", h))),
              list(gardeem, gardeem), tolerance = TOLK)
for (motif in c("regle", "depot_cdc")) {
  verifier_egal(paste0("IAD : capital fixé et payé, dossier clos de motif ", motif, " : unité hors population"),
                iadcm(closm(motif, paye = TRUE)), retireem, tolerance = TOLK)
}
verifier_egal("IAD : capital payé sans fixation, dossier clos de motif regle : unité hors population",
              iadcm(closm("regle", capital = NULL, paye = TRUE)), retireem, tolerance = TOLK)
verifier_egal("IAD : dossier clos par refus puis rouvert, capital fixé de nouveau dû : unité hors population",
              iadcm(evtm(closm("refus"), "EVIADR", "reouverture_dossier", "2025-12-10")), retireem, tolerance = TOLK)
b_2iad <- ajoutm(sinm(closm("refus"), "SIAE", "iad", "2025-11-20"), "dossiers", id_dossier = "DIAE", id_sinistre = "SIAE",
                 id_garantie_souscrite = "GD1", date_ouverture = D("2025-11-28"))
verifier_egal("IAD : dossier fixé clos par refus et second dossier ouvert : un seul facteur (1 - 0,7), une ligne iad_en_cours",
              iadcm(b_2iad), list(116098.6541997188 - 0.7 * 7396.35063365699, 9L, 1L), tolerance = TOLK)
verifier_egal("IAD : dossier fixé clos par refus et second dossier fixé non clos : unité hors population",
              iadcm(evtm(b_2iad, "EVIAEF", "fixation_capital", "2025-12-10", montant = 94900, dossier = "DIAE", sinistre = "SIAE")),
              retireem, tolerance = TOLK)
verifier_egal("IAD : capital fixé puis dossier clos par refus, calculer_provisions() : total de la garantie deces",
              { x <- totaux_resultat(calculer_provisions(closm("refus"), p_iad, par_identifiant(tm0)))
                x$montant[x$garantie == "deces" & x$referentiel == "comptes_sociaux"] },
              216500.187131226, tolerance = TOLK)
# affiliation, clause, versions, contrats
verifier_egal("clause manquante : GD1 et GD4 arrêtent (manquant_obligatoire) ; affiliation de date refusée : AF1 arrête, AF7 (clause FALSE) non",
              list(issuem(postem(modm(bk, "garanties_souscrites", "id_garantie_souscrite", "GD1", "maintien_deces", NA))),
                   issuem(postem(modm(bk, "garanties_souscrites", "id_garantie_souscrite", "GD4", "maintien_deces", NA))),
                   issuem(postem(modm(bk, "affiliations", "id_affiliation", "AF1", "date_debut", D("2027-05-15")))),
                   issuem(postem(modm(bk, "affiliations", "id_affiliation", "AF7", "date_debut", D("2027-05-15"))))),
              list(c("arret", "manquant_obligatoire", "SK11|GD1"), c("arret", "manquant_obligatoire", "SK7|GD4"), c("arret", "D02c", "SK1|GD1"), totalm))
r_2c <- postem(b2cm)
verifier_egal("§ 4.2 : deux contrats à clause pour un assuré : deux unités, sans regroupement (aucune ligne arrets_multiples pour AK1)",
              list(r_2c$dossiers$id_dossier[r_2c$dossiers$id_sinistre == "SK1"], unitem(r_2c, "SK1|GD1"), r_2c$cellules$nombre_dossiers,
                   sum(grepl("id_assure=AK1;", r_2c$indicateurs$detail, fixed = TRUE)), r_2c$unites_sans_dossier[2:3, ]),
              list(c("SK1|GD1", "SK1|GD3"), valeursm$g1[2L], 10L, 0L,
                   data.frame(cle = c("SK1|GD1", "SK1|GD3"), id_sinistre = "SK1", id_garantie_souscrite = c("GD1", "GD3"), row.names = 2:3, stringsAsFactors = FALSE)),
              tolerance = TOLK)
b2vm <- b2v
pv <- bk$parametres[bk$parametres$id_garantie_souscrite == "GD1", ]
pv$id_garantie_souscrite <- "GD1B"
b2vm$parametres <- rbind(b2vm$parametres, pv)
b2vm$dossiers$id_garantie_souscrite[b2vm$dossiers$id_dossier == "DDSK10D"] <- "GD1B"
r_2v <- postem(b2vm)
r_2t <- postem(modm(b2vm, "garanties_souscrites", "id_garantie_souscrite", "GD1B", "maintien_deces", TRUE))
verifier_egal("deux versions de clause différente : celle de la survenance (SK5B, SK6 et SK11 hors population sous GD1B FALSE) ; GD1B à TRUE : total inchangé, un seul capital pour K5, clés SK6|GD1B et SK11|GD1B",
              list(r_2v$dossiers$id_dossier, sum(r_2v$indicateurs$regle == "arrets_multiples"), r_2t$cellules$montant,
                   setdiff(r_2t$dossiers$id_dossier, unitesm), sum(r_2t$indicateurs$regle == "tarif_vie")),
              list(setdiff(unitesm, c("SK6|GD1", "SK11|GD1")), 0L, totauxk[["g1"]], c("SK11|GD1B", "SK6|GD1B"), 5L), tolerance = TOLK)
verifier_egal("critère 4 : K6 passé en cotisant, même montant au bit près (portabilité)",
              unitem(postem(modm(bk, "affiliations", "id_affiliation", "AF6B", "type_affiliation", "cotisant")), "SK6|GD1"), unitem(r_g1, "SK6|GD1"))
# #166 sur CT3 : arrêt assuré ailleurs, décès SK4D après la fin de l'affiliation AF4
b166 <- modm(bk, "affiliations", "id_affiliation", "AF4", "date_fin", D("2025-06-30"))
b166 <- modm(b166, "affiliations", "id_affiliation", "AF4", "motif_fin", "rupture_contrat_travail")
b166 <- modm(b166, "affiliations", "id_affiliation", "AF4", "date_saisie_fin", D("2025-07-05"))
v166 <- postem(b166)
b166d <- sinm(b166, "SK4D", "deces", "2025-11-20", "AK4")
verifier_egal("#166, CT3 : arrêt assuré ailleurs, affiliation close après la survenance : SK4 garde sa valeur ; décès de l'assuré après cette fin : couvert par le maintien (D11a non détecté), unité hors population",
              list(unitem(v166, "SK4|GD3"), any(controler_base(b166d, Ak, declk, convk)$controles$code == "D11a"),
                   any(controler_base(sans_sinistrek(b166d, "SK4"), Ak, declk, convk)$controles$code == "D11a"), "SK4|GD3" %in% postem(b166d)$dossiers$id_dossier),
              list(valeursm$g1[5L], FALSE, TRUE, FALSE), tolerance = TOLK)
# décès déclaré le 2025-12-10 (survenance postérieure : D02a), visible à l'arrêté
decesm <- function(as, surv) {
  b <- modm(sinm(bk, "SD2", "deces", surv, as), "sinistres", "id_sinistre", "SD2", "date_declaration", D("2025-12-10"))
  modm(b, "sinistres", "id_sinistre", "SD2", "date_saisie", D("2025-12-11"))
}
verifier_egal("décès visible à l'arrêté, D02a : du 2026-01-15, `conserver`, postérieur à l'arrêté, maintien inchangé ; `regle`, survenance inconnue, arrêt ; AK2 du 2025-12-20, `exclure` puis `conserver` : hors population dans les deux cas (§ 4.3)",
              list(issuem(postem(decesm("AK1", "2026-01-15"), exclm(planm$G1, "D02a", "conserver"))),
                   issuem(postem(decesm("AK1", "2025-12-20"), hypm(planm$G1, "D02a", "regle"))),
                   issuem(postem(decesm("AK2", "2025-12-20"), exclm(planm$G1, "D02a", "exclure"))),
                   issuem(postem(decesm("AK2", "2025-12-20"), exclm(planm$G1, "D02a", "conserver")))),
              list(totalm, c("arret", "parametre_non_determine", "SK1|GD1"), c("calcule", "79925.1648", "8"), c("calcule", "79925.1648", "8")))
verifier_egal("nature de SK1 refusée : arrêt au motif du refus ; SK4 sans événement d'entrée, GD3 close avant la survenance : appartenance lue sans condition de date, arrêt",
              list(issuem(postem(modm(bk, "sinistres", "id_sinistre", "SK1", "nature_sinistre", "zz"))),
                   issuem(postem(modm(sans_evenementk(bk, "SK4"), "garanties_souscrites", "id_garantie_souscrite", "GD3", "date_fin", D("2025-03-31"))))),
              list(c("arret", "hors_domaine", "SK1|GD1"), c("arret", "parametre_non_determine", "SK4|GD3")))
bcat <- modm(bk, "evenements", "id_evenement", "EVSK2B", "categorie_invalidite", "zz")
verifier_egal("catégorie d'invalidité de SK2 refusée (colonne que le poste ne lit pas) : montant inchangé sous G1 et G2 ; le prédicat des postes de l'arrêt la compte toujours",
              c(lapply(planm, function(p) issuem(postem(bcat, p))),
                list(vapply(list(ns$.COLONNES_AUTOMATE_EVENEMENTS_ARRET, ns$.COLONNES_EVENEMENTS_MAINTIEN),
                            function(x) sum(ns$.evenements_arret_nd(vuek(bcat), x)), 0L),
                     all(ns$.COLONNES_EVENEMENTS_MAINTIEN %in% ns$colonnes_lues(catm, "deces", POSTEM, "evenements", ns$parties_ligne())))),
              list(G1 = totalm, G2 = c("calcule", "289446.2492", "9"), c(1L, 0L), TRUE))
gd3m <- modm(bk, "garanties_souscrites", "id_garantie_souscrite", "GD3", "date_fin", D("2010-01-01"))
af4m <- modm(modm(bk, "affiliations", "id_affiliation", "AF4", "date_fin", D("2010-01-01")), "affiliations", "id_affiliation", "AF4", "motif_fin", "rupture_contrat_travail")
af4m <- modm(af4m, "affiliations", "id_affiliation", "AF4", "date_saisie_fin", D("2025-07-05"))
verifier_egal("dates tenues pour inconnues (D02a sous H) : version GD3, parametre_non_determine ; affiliation AF4, affiliation_non_determinee (forfait : assiette non lue) ; collège de GI1 refusé (version candidate du terme), arrêt",
              list(issuem(postem(gd3m, hypm(planm$G1, "D02a", "regle"))),
                   issuem(postem(af4m, exclm(hypm(planm$G1, "D02a", "regle"), "D11a", "conserver"))),
                   issuem(postem(modm(bk, "garanties_souscrites", "id_garantie_souscrite", "GI1", "college", "zz zz")))),
              list(c("arret", "parametre_non_determine", "SK4|GD3"), c("arret", "affiliation_non_determinee", "SK4|GD3"), c("arret", "hors_domaine", "SK11|GD1")))
verifier_egal("exclusions pour engagement : dossier d'IAD (sans effet), contrat CT3 (couverture exclue), affiliation AF1 : unités hors population",
              list(issuem(postem(modm(iadm(), "sinistres", "id_sinistre", "SIAD", "date_declaration", D("2025-10-20")), exclm(p_iad, "D02a", "exclure"))),
                   issuem(postem(modm(bk, "contrats", "id_contrat", "CT3", "date_debut_gestion", D("2010-01-01")), exclm(planm$G1, "D02a", "exclure"))),
                   issuem(postem(modm(bk, "affiliations", "id_affiliation", "AF1", "salaire_reference", NA_real_), exclm(planm$G1, "D03c", "exclure")))),
              list(totalm, c("calcule", sansm("SK4"), "8"), c("calcule", sansm("SK1"), "8")))
p_f0 <- planm$G1
p_f0$frais$deces[[POSTEM]]$comptes_sociaux$taux_chargement_gestion <- 0
verifier_egal("garantie d'un dossier invisible à l'arrêté (GI4, D10b `conserver`) : arrêt, plus petit dossier ; capital non fini sous un chargement nul (flux non défini) : montant_non_fini, avant la valorisation",
              list(issuem(postem(modm(bk, "garanties_souscrites", "id_garantie_souscrite", "GI4", "date_effet", D("2026-01-15")), exclm(planm$G1, "D10b", "conserver"))),
                   issuem(postem(modm(bk, "affiliations", "id_affiliation", "AF1", "salaire_reference", 1e308), p_f0))),
              list(c("arret", "parametre_non_determine", "DISK7"), c("arret", "montant_non_fini", NA)))
invisiblem <- function(g, b = bk) modm(b, "garanties_souscrites", "id_garantie_souscrite", g, "date_effet", D("2026-01-15"))
verifier_egal("garanties de deux dossiers invisibles (GI4 et GI5) : arrêt au plus petit dossier, DISK7 ; GI4 invisible et salaire de AF1 refusé (D09) : arrêt de la garantie invisible, avant celui de l'unité SK1|GD1",
              lapply(list(invisiblem(c("GI4", "GI5")), invisiblem("GI4", modm(bk, "affiliations", "id_affiliation", "AF1", "salaire_reference", -1))),
                     function(b) issuem(postem(b, exclm(planm$G1, "D10b", "conserver")))),
              rep(list(c("arret", "parametre_non_determine", "DISK7")), 2L))
# population seule, vue altérée : CT1 individuel ; AK6 à deux affiliations couvrantes, l'une de collège inconnu
v_ind <- vuek(bk)
v_ind$ctx$base$contrats$nature_contrat[bk$contrats$id_contrat == "CT1"] <- "individuel"
v_col <- vuek(bk)
k6a <- bk$affiliations$id_affiliation == "AF6A"
v_col$ctx$base$affiliations$date_fin[k6a] <- D(NA)
v_col$ctx$base$affiliations$college[k6a] <- NA_character_
u_col <- ns$.population_maintien(v_col, "deces")
verifier_egal("population : contrat individuel hors population ; une unité par (sinistre, version), un arrêt primant sur une unité déterminée",
              list(ns$.population_maintien(v_ind, "deces")$cle, nrow(u_col), u_col[u_col$id_sinistre == "SK6", c("cle", "arret")]),
              list(c("SK3|GD2", "SK4|GD3", "SK9|GD5"), 10L, data.frame(cle = "SK6|GD1", arret = "affiliation_non_determinee", row.names = 8L, stringsAsFactors = FALSE)))
# date d'entrée inconnue sous un état et une survenance connus : l'automate n'en rend pas ; garde testée sur
# un automate altéré
etats_ns <- ns$etats_sinistres_arret_vue
u_na <- neutralisem("etats_sinistres_arret_vue", function(...) { x <- etats_ns(...); x$date_entree_etat[x$id_sinistre %in% "SK1"] <- D(NA); x },
                    ns$.population_maintien(vk, "deces"))
verifier_egal("date d'entrée dans l'état inconnue : unité non déterminée", u_na[!is.na(u_na$arret), c("cle", "arret")],
              data.frame(cle = "SK1|GD1", arret = "parametre_non_determine", row.names = 2L, stringsAsFactors = FALSE))
# deux arrêts de même valeur : SK1 et son double (D01b conservé), SK1B ou SK0 ; l'ordre des sinistres n'est
# pas celui des clés pour SK1B (« B » précède « | »)
doublem <- function(id) {
  b <- ajoutm(sinm(bk, id, "arret_travail", "2025-05-16"), "evenements", id_evenement = "EVDOUBLE", id_sinistre = id, type_evenement = "entree_incapacite",
              date_effet = D("2025-05-16"), date_saisie = D("2025-05-22"))
  r <- postem(modm(b, "sinistres", "id_sinistre", id, "date_instruction", D("2025-05-21")), exclm(planm$G1, "D01b", "conserver"))
  list(r$cellules$montant, r$indicateurs$detail[r$indicateurs$regle == "arrets_multiples" & grepl("id_assure=AK1;", r$indicateurs$detail, fixed = TRUE)])
}
verifier_egal("§ 4.4 : à égalité de valeur, le plus petit sinistre ; somme écartée au centime",
              lapply(c("SK1B", "SK0"), doublem),
              lapply(c("id_dossier=SK1|GD1;id_assure=AK1;id_contrat=CT1;ecartes=SK1B|GD1", "id_dossier=SK0|GD1;id_assure=AK1;id_contrat=CT1;ecartes=SK1|GD1"),
                     function(x) list(totauxk[["g1"]], paste0(x, ";somme_ecartee=7396.35"))), tolerance = TOLK)
b0m <- modm(bk, "garanties_souscrites", "code_garantie", "deces", "maintien_deces", FALSE)
b0t <- b0m
b0t$garanties_souscrites$maintien_deces <- "zz"
r_0t <- calculer_provisions(b0t, planm$G1, par_identifiant(tm0))
verifier_egal("colonne maintien_deces refusée (type incompatible), sans clause active : total arrêté par le seul maintien (§ 13)",
              list(celm(r_0t)$motif_arret, celm(r_0t, "total")$motif_arret), list("type_incompatible", "poste_arrete:maintien_garantie_deces"))
sans_unitem <- lapply(planm, function(p) postem(b0m, p))
verifier_egal("poste sans unité (clause FALSE partout) : 0, exact, aucune unité ; seuls ANC_143_12 (option PSAP) et maintien_deces_presume (CT1, CT2, CT4 et CT5, qui portent les deux garanties d'arrêt)",
              lapply(sans_unitem, function(r) list(r$cellules$montant, r$cellules$nombre_dossiers, r$cellules$statut_resultat, r$indicateurs$regle)),
              list(G1 = list(0, 0L, "exact", rep("maintien_deces_presume", 4L)), G2 = list(0, 0L, "exact", c("ANC_143_12", rep("maintien_deces_presume", 4L)))))

section("poste maintien_garantie_deces : données manquantes et refus de lecture (spécification de B5c, § 6.2, § 9.1 et § 11.6 ; #414)")
bnm <- modm(bk, "assures", "id_assure", "AK1", "date_naissance", D(NA))
r_45 <- postem(bnm, paramm(hypm(planm$G1, "D03a", "regle", POSTEM), "age_entree_d03a", 45L))
u45 <- avec(um[1L, ], date_naissance = structure(ns$naissance_imputee_d03a(D("2025-05-16"), 45L), class = "Date"))
verifier_egal("D03a : `conserver`, arrêt ; `exclure`, hors population ; `regle` sans âge, refus R1, y compris pour K8 (terme atteint : la naissance décide de la fin) ; `regle` et 45 ans, naissance imputée à l'entrée, code D03a",
              list(issuem(postem(bnm, exclm(planm$G1, "D03a", "conserver", setdiff(ns$FAMILLES_CALCUL, "triangle")))), issuem(postem(bnm, exclm(planm$G1, "D03a", "exclure", setdiff(ns$FAMILLES_CALCUL, "triangle")))),
                   issuem(postem(bnm, hypm(planm$G1, "D03a", "regle", POSTEM)))[1:2],
                   issuem(postem(modm(bk, "assures", "id_assure", "AK8", "date_naissance", D(NA)), hypm(planm$G1, "D03a", "regle", POSTEM)))[1:2],
                   unitem(r_45, "SK1|GD1"), r_45$dossiers$hypotheses_defaut[r_45$dossiers$id_dossier == "SK1|GD1"]),
              list(c("arret", "parametre_non_determine", "SK1|GD1"), c("calcule", sansm("SK1"), "8"), c("refus", "plan_incomplet"), c("refus", "plan_incomplet"),
                   valeursk(u45, decesk(u45))[[1L]], "D03a"), tolerance = TOLK)
r_30 <- postem(bs, hypm(planm$G1, "D03c", "ensemble=30000"))
verifier_egal("D03c : salaire déclaré, capital 78 000 et code D03c ; autre poste seulement, R2 ; collège absent, R1 ; `conserver`, arrêt assiette_non_determinee",
              list(unitem(r_30, "SK1|GD1") / valeursm$g1[2L], r_30$dossiers$hypotheses_defaut[r_30$dossiers$id_dossier == "SK1|GD1"],
                   issuem(postem(bs, hypm(planm$G1, "D03c", "ensemble=30000", "sinistres_declares_non_regles")))[1:2],
                   issuem(postem(bs, hypm(planm$G1, "D03c", "cadres=30000")))[1:2], issuem(postem(bs, exclm(planm$G1, "D03c", "conserver")))),
              list(78000 / 94900, "D03c", c("refus", "declaration_manquante"), c("refus", "plan_incomplet"), c("arret", "assiette_non_determinee", "SK1|GD1")),
              tolerance = TOLK)
autre_d03h <- function(p) { p$donnees$hypotheses <- NULL; hypm(p, "D03h", "0", "provision_mathematique_temporaire_deces") }
verifier_egal("D03h d'un autre poste seulement : R2 sous provision_mathematique_vie ; taux du tarif non lu sous psap_arret_travail",
              list(issuem(postem(bk, autre_d03h(planm$G1))), issuem(postem(bk, autre_d03h(planm$G2)))),
              list(c("refus", "declaration_manquante", "GD3"), c("calcule", "289446.2492", "9")))
verifier_egal("refus R1 des paramètres exigés à la lecture : age_fin_arret (SK4), entree_hors_domaine (SK11) ; entree_hors_domaine `arret` : poste arrêté",
              list(issuem(postem(bk, paramm(planm$G1, "age_fin_arret", NULL))), issuem(postem(bk, paramm(planm$G1, "entree_hors_domaine", NULL))),
                   issuem(postem(bk, paramm(planm$G1, "entree_hors_domaine", "arret")))),
              list(c("refus", "plan_incomplet", "postes$deces$maintien_garantie_deces$parametres$age_fin_arret SK4|GD3"),
                   c("refus", "plan_incomplet", "postes$deces$maintien_garantie_deces$parametres$entree_hors_domaine SK11|GD1"),
                   c("arret", "hors_domaine", "SK11|GD1")))
verifier_egal("ordre des arrêts et des refus : un arrêt (SK1 sans entrée) précède les refus R2 et R1 ; D03c R2 précède D03h R2, qui précède les R1",
              list(issuem(postem(sans_evenementk(bs, "SK1"), paramm(hypm(autre_d03h(planm$G1), "D03c", "ensemble=30000", "sinistres_declares_non_regles"),
                                                                    "age_fin_arret", NULL)))[2L],
                   issuem(postem(bs, paramm(hypm(autre_d03h(planm$G1), "D03c", "ensemble=30000", "sinistres_declares_non_regles"), "age_fin_arret", NULL)))[3L],
                   issuem(postem(bk, paramm(autre_d03h(planm$G1), "age_fin_arret", NULL)))[3L]),
              list("parametre_non_determine", "AF1", "GD3"))
entreem <- function(date) modm(modm(bk, "sinistres", "id_sinistre", "SK1", "date_survenance", D(date)), "evenements", "id_evenement", "EVSK1A", "date_effet", D(date))
verifier_egal("A = t_36 : chaîne du terme seule, calculée ; A > t_36 : hors_axes",
              list(unitem(postem(entreem("2023-01-01")), "SK1|GD1"), issuem(postem(entreem("2022-12-31")))),
              list(valeursk(avec(um[1L, ], date_entree_etat = D("2023-01-01")), list(d36))[[1L]], c("arret", "hors_axes", "SK1|GD1")), tolerance = TOLK)
# D08 : SK1 rechute, déclarée nouveau sinistre, de l'arrêt SK0 du 2025-02-01, sorti le 2025-04-30
b08 <- ajoutm(sinm(bk, "SK0", "arret_travail", "2025-02-01"), "evenements", id_evenement = c("EV0A", "EV0S"), id_sinistre = "SK0",
              type_evenement = c("entree_incapacite", "sortie"), date_effet = D(c("2025-02-01", "2025-04-30")), date_saisie = D(c("2025-02-07", "2025-05-02")),
              motif = c(NA, "reprise_travail"))
b08 <- modm(ajoutm(b08, "dossiers", id_dossier = "DI0", id_sinistre = "SK0", id_garantie_souscrite = "GI1", date_ouverture = D("2025-02-07")),
            "sinistres", "id_sinistre", "SK0", "date_instruction", D("2025-02-06"))
r_08 <- lapply(c(signalement = "signalement", regle = "regle"), function(v) postem(b08, hypm(hypm(planm$G1, "D06", "signalement"), "D08", v))$dossiers[2L, c("id_dossier", "date_entree_etat", "montant", "hypotheses_defaut")])
verifier_egal("D08 : `signalement`, sans effet ; `regle`, ancienneté depuis la survenance du sinistre initial, code D08, date d'entrée restituée celle de l'automate",
              list(r_08$signalement$montant, r_08$regle$montant, r_08$regle$hypotheses_defaut, r_08$regle$date_entree_etat),
              list(valeursm$g1[2L], { u <- avec(um[1L, ], date_entree_etat = D("2025-02-01")); valeursk(u, decesk(u))[[1L]] }, "D08", D("2025-05-16")), tolerance = TOLK)
# SK9 en invalidité, rechute (moins de 60 jours) de l'arrêt SK90, sorti le 2021-12-15
b90 <- ajoutm(sortiem(sinm(bk, "SK90", "arret_travail", "2021-10-01", "AK9"), "SK90", "2021-12-15"), "evenements", id_evenement = "EVSK90A",
              id_sinistre = "SK90", type_evenement = "entree_incapacite", date_effet = D("2021-10-01"), date_saisie = D("2021-10-07"))
b90 <- modm(ajoutm(b90, "dossiers", id_dossier = "DI90", id_sinistre = "SK90", id_garantie_souscrite = "GI5", date_ouverture = D("2021-10-07")),
            "sinistres", "id_sinistre", "SK90", "date_instruction", D("2021-10-06"))
v90 <- vuek(b90)
verifier_egal("D08 sur une unité en invalidité (SK9 rattaché à SK90) : `regle` comme `signalement`, valeur inchangée, aucun code D08 (§ 6.2)",
              list(ns$survenance_rattachement_d08_vue(v90, "engagement", "SK9"), lapply(c("regle", "signalement"), function(v) {
                d <- postem(b90, hypm(hypm(planm$G1, "D06", "signalement"), "D08", v))$dossiers
                unname(as.list(d[d$id_dossier == "SK9|GD5", c("montant", "hypotheses_defaut")])) })),
              list(as.numeric(D("2021-10-01")), rep(list(list(valeursm$g1[9L], "")), 2L)), tolerance = TOLK)
i_re <- lapply(list(postem(sortiem(bk, "SK4", "2025-06-01", "2025-06-20"), hypm(planm$G1, "D06", "signalement")),
                    postem(sortiem(bk, "SK1", "2025-06-01", "2025-09-20"), hypm(planm$G1, "D06", "signalement"))), function(r) {
  list(r$cellules$montant, r$indicateurs[startsWith(r$indicateurs$regle, "rechute"), c("regle", "valeur_regle", "valeur_retenue", "depassement", "detail")]) })
verifier_egal("rechute (#408) : signal, jamais un arrêt : délai inconnu sans dossier (SK4) ; hors délai (SK1, 111 jours pour 60) ; valeurs inchangées",
              lapply(i_re, function(x) list(x[[1L]], unname(as.list(x[[2L]])))),
              list(list(totauxk[["g1"]], list("rechute_delai_non_determine", NA_real_, 19, NA, "id_dossier=SK4|GD3;id_sinistre=SK4;id_evenement=EVRSK42;cause=delai_absent_ou_multiple")),
                   list(totauxk[["g1"]], list("rechute_hors_delai", 60, 111, TRUE, "id_dossier=SK1|GD1;id_sinistre=SK1;id_evenement=EVRSK12"))), tolerance = TOLK)
# SK1 à deux unités (CT1 et CT3) : une ligne par (unité, rechute) (§ 9.3) ; délai lu, puis inconnu sans dossier
i_re2 <- lapply(list(b2cm, sans_dossierk(b2cm, "SK1")), function(b) {
  x <- postem(sortiem(b, "SK1", "2025-06-01", "2025-11-20"), hypm(planm$G1, "D06", "signalement"))$indicateurs
  unname(as.list(x[startsWith(x$regle, "rechute"), c("regle", "valeur_regle", "valeur_retenue", "depassement", "detail")])) })
verifier_egal("rechute d'un sinistre à deux unités (SK1|GD1, SK1|GD3) : une ligne par unité, hors délai (172 jours pour 60) et délai non déterminé",
              i_re2,
              list(list(rep("rechute_hors_delai", 2L), c(60, 60), c(172, 172), c(TRUE, TRUE),
                        paste0("id_dossier=SK1|", c("GD1", "GD3"), ";id_sinistre=SK1;id_evenement=EVRSK12")),
                   list(rep("rechute_delai_non_determine", 2L), rep(NA_real_, 2L), c(172, 172), c(NA, NA),
                        paste0("id_dossier=SK1|", c("GD1", "GD3"), ";id_sinistre=SK1;id_evenement=EVRSK12;cause=delai_absent_ou_multiple"))))
# lignes lues par l'arrêt par unité : versions candidates des garanties d'arrêt (une date refusée est
# acceptée par .terme_arret_deces())
um1 <- ns$.population_maintien(vk, "deces")
lum <- ns$.lectures_maintien(vk, um1, ns$garanties_liees_maintien(catm, "deces"), rep(NA_character_, nrow(um1)), function(t) NULL)
candm <- Filter(function(l) l$table == "garanties_souscrites" && !identical(l$cles, um1$version), lum)
verifier_egal("lignes GI et GV candidates de chaque unité dans les lectures de l'arrêt par unité ; aucune pour SK4 (arrêt assuré ailleurs)",
              list(length(candm), split(candm[[1L]]$cles, um1$cle[candm[[1L]]$unite])[c("SK1|GD1", "SK3|GD2", "SK9|GD5")], "SK4|GD3" %in% um1$cle[candm[[1L]]$unite]),
              list(1L, list(`SK1|GD1` = c("GI1", "GV1"), `SK3|GD2` = c("GI2", "GV2"), `SK9|GD5` = c("GI5", "GV5")), FALSE))
colonnem <- function(table, colonne) { b <- bk; b[[table]][[colonne]] <- rep("zz", nrow(b[[table]])); b }
p_lim <- planm$G1
p_lim$conventions$limite_age <- list(regle = "atteinte", age = "revolu")
bilanm <- function(b) { v <- ns$vue_a_date(b, Ak, canoniser_plan(p_lim)$donnees, p_lim$conventions); v$bilan$declarations_requises <- v$bilan$declarations_requises[0L, ]; v }
verifier_egal("colonne de type incompatible : arrêt du bilan avant toute lecture des unités, sans erreur (dates, valeur des paramètres)",
              lapply(list(c("sinistres", "date_survenance"), c("affiliations", "date_debut"), c("garanties_souscrites", "date_fin"), c("parametres", "valeur")),
                     function(x) issuem(postem(NULL, p_lim, v = bilanm(colonnem(x[1L], x[2L]))))),
              rep(list(c("arret", "type_incompatible", NA)), 4L))

# exposition aux lignes refusées de portée ligne (#175) : indépendante d'un arrêt du bilan qui ne touche pas
# la population (parametres refusée en portée table, D04b)
b175 <- modm(bk, "affiliations", "id_affiliation", "AF1", "salaire_reference", -1)
b175p <- ajoutm(b175, "parametres", id_garantie_souscrite = "GSX", parametre = "capital_forfaitaire", valeur = 1)
b175f <- modm(bk, "affiliations", "id_affiliation", "AF7", "salaire_reference", -1)
expom <- lapply(list(b175, b175p, b175f), function(b) {
  v <- bilanm(b)
  c1 <- postem(NULL, p_lim, v = v)$cellules
  list(c1$motif_arret, v$bilan$refus_tables$colonne[attr(c1, "refus_ligne")])
})
verifier_egal("salaire de AF1 refusé (D09) : poste arrêté et exposé, avec ou sans table parametres refusée ; salaire de AF7 (clause FALSE) refusé : ni arrêt, ni exposition",
              expom, list(list("D09", "salaire_reference"), list("D04b", "salaire_reference"), list(NA_character_, character(0))))

section("poste maintien_garantie_deces : décompte des pas plafonnés (spécification de B5c, § 5.2 ; #414)")
# tolérance : loi d'invalidité de même q que la mortalité, horloges confondues (assuré né le jour de
# l'entrée) : décès bruts et sorties égaux à l'arrondi près, aucun pas réputé plafonné
vq <- b5b_maintien_invalidite_fictif()
j51 <- which(vq$age_min == 51)
vq$effectif[j51] <- cumprod(c(100000, 1 - as.vector(ns$probabilite(tm0$mortalite_tarif, age = 51 + seq_len(length(j51) - 1L) - 1L, hors_axes = "refus"))))
lq <- loisk
lq$invalidite$table <- ns$construire_table(vq, "anc_600_2", "invalidite_mortalite", "fictive", PROVENANCE_LOIS_B5B)
uq <- avec(um[2L, ], date_naissance = D("1972-09-01"))
dq <- decesk(uq, modifk(surmortalite = list(invalidite = 1)), lq)[[1L]]
verifier("tolérance de 1e-12 : décès = sorties à l'arrondi près (autres sorties nulles à 1e-12), aucun pas compté",
         nrow(dq$pas) > 50L && max(abs(dq$pas$autres)) <= 1e-12 && dq$plafonnes == 0L)
# passage supérieur aux sorties (loi b) du critère 7) : plafond négatif ; sous un coefficient nul, aucun
# décès n'est réduit : aucun pas compté (pmax(0, plafond))
dpb <- b5_passage_fictif_b5e()
dpb$m10[dpb$age == 45] <- 189.9
passageb <- ns$construire_table(dpb, "anc_600_4", "passage_fautif_b5c", "fictive", PROVENANCE_LOIS_B5)
lb <- loisk
lb$passage$table <- passageb
verifier_egal("plafond négatif : un pas compté sous le coefficient 2, aucun sous un coefficient nul",
              vapply(c(2, 0), function(k) decesk(um[1L, ], modifk(surmortalite = list(incapacite = k)), lb)[[1L]]$plafonnes, 0L), c(1L, 0L))

section("poste maintien_garantie_deces : contrôle passage <= maintien (M1389 ; spécification de B5c, § 9.3 ; § 16, rang 3c, critère 7)")
appelsm <- function(expr) {
  assign(".appels_414", character(0), envir = .GlobalEnv)
  suppressMessages(trace("controle_passage_maintien", where = ns, print = FALSE, tracer = quote(
    assign(".appels_414", c(get(".appels_414", envir = .GlobalEnv), paste(garantie, usage_maintien, usage_passage, poste, sep = "/")), envir = .GlobalEnv))))
  on.exit({ suppressMessages(untrace("controle_passage_maintien", where = ns)); rm(".appels_414", envir = .GlobalEnv) })
  valeur <- expr
  list(appels = get(".appels_414", envir = .GlobalEnv), valeur = valeur)
}
APPELM <- "deces/maintien_incapacite/passage_invalidite/maintien_garantie_deces"
# plan `p` et tables où la table de l'usage `usage` est remplacée
avec_table <- function(p, t, usage, table) {
  p$tables[[usage]][c("identifiant", "empreinte")] <- list(table$identifiant, table$origine$empreinte)
  t[[usage]] <- table
  list(p = p, t = t)
}
calculm <- function(x, b = bk) calculer_provisions(b, x$p, par_identifiant(x$t))
orchestrationm <- function(cp, t) ns$.indicateurs_passage_maintien(resoudrem(cp, t), ns$.postes_plan(cp, catm), cp, catm)
cp1 <- canoniser_plan(planm$G1)
cp1_2 <- cp1
cp1_2$perimetre$referentiels <- ns$REFERENTIELS
p2t <- planm$G2
p2t$tables[c("maintien_incapacite", "passage_invalidite", "maintien_invalidite")] <- planm$G1$tables[c("maintien_incapacite", "passage_invalidite", "maintien_invalidite")]
verifier_egal("critère 7, a) et g) : lois fictives, aucune ligne sous les deux méthodes",
              lapply(list(orchestrationm(cp1, tm0), orchestrationm(cp1_2, tm0), orchestrationm(canoniser_plan(planm$G2), tm0), orchestrationm(canoniser_plan(p2t), tm0)),
                     function(x) all(vapply(x, is.null, NA))), rep(list(TRUE), 4L))
verifier_egal("critère 7, a) : appels (trace()) : décès seul sous la décomposée, un appel, y compris sous deux référentiels ; sous la temporaire, aucun, même si les tables sont au plan",
              lapply(list(function() orchestrationm(cp1, tm0), function() orchestrationm(cp1_2, tm0), function() orchestrationm(canoniser_plan(p2t), tm0),
                          function() calculm(list(p = planm$G1, t = tm0))), function(f) appelsm(f())$appels),
              list(APPELM, APPELM, character(0), APPELM))
xb <- avec_table(planm$G1, tm0, "passage_invalidite", passageb)
rb <- calculm(xb)
ib <- indm(rb)
verifier_egal("critère 7, b) dépassement (45 ans, mois 10, 189,9 pour 10 000) : une ligne, avant tarif_vie ; SK1 8 872,3570070592 (voie 1 au plancher du § 5.2), un pas plafonné ; autres unités inchangées ; poste 117 574,6605731210",
              list(ib$regle[1:2], unlist(ib[1L, c("valeur_regle", "valeur_retenue")], use.names = FALSE), ib$depassement[1L], sub("^.*;(age=.*)$", "\\1", ib$detail[1L]),
                   lignem(ib, "part_deces_plafonnee"), rb$dossiers$montant[rb$dossiers$poste == POSTEM], celm(rb)$montant),
              list(c("coherence_passage_maintien", "tarif_vie"), c(0.01849, 0.01899), TRUE, "age=45;mois=10",
                   list(valeur_regle = NA_real_, valeur_retenue = 1, depassement = TRUE, detail = "id_dossier=SK1|GD1"),
                   replace(valeursm$g1, 2L, 8872.3570070592), 117574.6605731210), tolerance = TOLK)
rb0 <- neutralisem("controle_passage_maintien", function(...) ns$.indicateurs_vides_cp(), calculm(xb))
verifier_egal("critère 7, b) : provisions et dossiers identiques quand la fonction de contrôle est neutralisée ; une ligne d'indicateur en moins",
              list(identical(rb0$provisions, rb$provisions), identical(rb0$dossiers, rb$dossiers), nrow(rb$indicateurs) - nrow(rb0$indicateurs)), list(TRUE, TRUE, 1L))
dmc <- b5_maintien_fictif()
dmc[dmc$age == 45, paste0("m", 21:36)] <- 0
rc <- calculm(avec_table(planm$G1, tm0, "maintien_incapacite", ns$construire_table(dmc, "anc_600_3", "maintien_epuise_b5c", "fictive", PROVENANCE_LOIS_B5)))
ic <- indm(rc)
kc <- ic$regle == "coherence_passage_maintien"
verifier_egal("critère 7, c) loi épuisée à 45 ans dès le mois 21, passages publiés au-delà : quinze lignes (mois 21 à 35), valeur_regle 0 ; SK1 3 142,5836200932 ; aucun pas plafonné",
              list(sub("^.*;mois=", "", ic$detail[kc]), rc$dossiers$montant[rc$dossiers$id_dossier == "SK1|GD1"], any(ic$regle == "part_deces_plafonnee")),
              list(as.character(21:35), 3142.5836200932, FALSE), tolerance = TOLK)
# zéro exact par construction (sortie[epuise] <- 0 : loi épuisée)
verifier_egal("critère 7, c) loi épuisée : valeur_regle 0 exacte aux quinze lignes", unique(ic$valeur_regle[kc]), 0)
t50 <- ns$construire_table(b5_maintien_fictif(), "anc_600_3", "maintien_50", "fictive", PROVENANCE_LOIS_B5)
k50 <- t50$axes$age <= 50
t50$axes$age <- t50$axes$age[k50]
t50$valeurs <- t50$valeurs[k50, , drop = FALSE]
xd <- avec_table(planm$G1, tm0, "maintien_incapacite", t50)
rd <- calculm(xd)
id <- indm(rd)
verifier_egal("critère 7, d) loi de maintien arrêtée à 50 ans : une ligne coherence_passage_maintien_non_comparee (396 points, ages=51-61), émise par un poste arrêté (hors_axes ; plus petite clé en ordre des octets, SK11, avant SK3)",
              list(celm(rd)$motif_arret, id$regle[1:2], id$valeur_retenue[1L], sub("^.*;(ages=.*)$", "\\1", id$detail[1L]),
                   issuem(postem(bk, xd$p, xd$t))),
              list("hors_axes", c("coherence_passage_maintien_non_comparee", "borne_loi_maintien"), 396, "ages=51-61", c("arret", "hors_axes", "SK11|GD1")))
binv <- sans_sinistrek(bk, c("SK1", "SK3", "SK4", "SK5B", "SK6", "SK7", "SK11"))
re_ <- lapply(list(b0m, binv), function(b) { r <- calculm(xb, b); list(celm(r)$montant, celm(r)$statut_resultat, sum(indm(r)$regle == "coherence_passage_maintien"),
                                                                       unique(r$dossiers$etat[r$dossiers$poste == POSTEM])) })
verifier_egal("critère 7, e) aucune unité ne lit la loi de passage : une ligne pour un poste sans unité (0, exact) et pour une base réduite aux unités en invalidité",
              re_[-1L], list(list(sum(valeursm$g1[c(3L, 6L, 9L)]), "jugement_expert", 1L, "invalidite")), tolerance = TOLK)
# zéro exact par construction (poste sans unité : somme vide)
verifier_egal("critère 7, e) poste sans unité : une ligne, montant 0 exact", re_[[1L]], list(0, "exact", 1L, character(0)))
# deux garanties : appel direct de l'orchestration sur un plan canonique réduit
cpf <- function(...) list(perimetre = list(garanties = names(list(...)), referentiels = "comptes_sociaux"), postes = list(...))
decesf <- function(m) list(maintien_garantie_deces = list(methode = m, parametres = list(rattachement = "provision_mathematique_vie")))
incapf <- list(invalidite_en_attente = list(methode = "passage_pondere"))
tablesf <- list(maintien_incapacite = tm0$maintien_incapacite, passage_invalidite = passageb)
passagef <- function(cp) { a <- appelsm(ns$.indicateurs_passage_maintien(tablesf, ns$.postes_plan(cp, catm), cp, catm)); list(a$appels, do.call(rbind, a$valeur)) }
f2 <- passagef(cpf(deces = decesf("maintien_deces_decompose"), incapacite = incapf))
f1 <- passagef(cpf(incapacite = incapf))
ft <- passagef(cpf(deces = decesf("temporaire_deces_arret"), incapacite = incapf))
APPELI <- "incapacite/maintien_incapacite/passage_invalidite/invalidite_en_attente"
verifier_egal("critère 7, f) deces sous la décomposée et incapacite sous passage_pondere : deux appels, une ligne sous chaque poste, même détail ; ligne d'incapacite identique à celle du plan sans deces ; sous la temporaire, un appel, ligne d'incapacite seule",
              list(f2[[1L]], paste(f2[[2L]]$garantie, f2[[2L]]$poste), f2[[2L]]$detail[1L] == f2[[2L]]$detail[2L], `rownames<-`(f2[[2L]][2L, ], NULL), ft),
              list(c(APPELM, APPELI), c("deces maintien_garantie_deces", "incapacite invalidite_en_attente"), TRUE, `rownames<-`(f1[[2L]], NULL), f1))

section("maintien_deces_presume émis par le poste (#106 ; spécification de B5c, § 9.4 ; § 16, rang 3c, critère 8)")
presumem <- function(r) { i <- if (is.null(r$fiche)) r$indicateurs else indm(r); i$detail[i$regle == "maintien_deces_presume"] }
b1a <- modm(bk, "sinistres", "id_sinistre", "SK1", "date_survenance", D(NA))
GD4M <- "id_contrat=CT4;id_garantie_souscrite=GD4"
bsans <- sans_sinistrek(bk, setdiff(idk, "SK10"))
verifier_egal("critère 8 : ligne GD4 émise une fois sous les deux méthodes, pour un poste calculé, sans unité ou arrêté par une unité d'un autre contrat (survenance de SK1 manquante)",
              lapply(planm, function(p) lapply(list(bk, bsans, b1a), function(b) { r <- postem(b, p); list(r$cellules$statut_calcul, r$cellules$nombre_dossiers, presumem(r)) })),
              lapply(planm, function(p) list(list("calcule", 9L, GD4M), list("calcule", 0L, GD4M), list("arrete", NA_integer_, GD4M))))
pp2 <- ns$.postes_plan(cp1_2, catm)
s2m <- rep(list(list(indicateurs = r_g1$indicateurs)), nrow(pp2))
vides2 <- which(pp2$poste != POSTEM)
s2m[vides2] <- rep(list(list(indicateurs = ns$.indicateurs_vides_cp())), length(vides2))
i2r <- ns$.indicateurs_restitues(pp2, s2m, vector("list", nrow(pp2)))
verifier_egal("critère 8 : deux référentiels (assemblage de l'orchestration, le plan refusant solvabilite_2) : ligne GD4 une fois, les autres règles une fois par référentiel",
              list(sum(pp2$poste == POSTEM), sum(i2r$regle == "maintien_deces_presume"), nrow(i2r)), list(2L, 1L, 2L * nrow(r_g1$indicateurs) - 1L))
verifier_egal("critère 8 : aucune ligne pour un poste arrêté par le refus de contrats ou de garanties_souscrites",
              lapply(list(c("contrats", "nature_contrat"), c("garanties_souscrites", "college")), function(x) {
                b <- bk; b[[x[1L]]][[x[2L]]] <- NULL
                r <- postem(NULL, p_lim, v = bilanm(b)); list(r$cellules$statut_calcul, presumem(r)) }),
              rep(list(list("arrete", character(0))), 2L))
rn <- neutralisem(".indicateurs_maintien_presume", function(...) ns$.indicateurs_vides(), calculm(list(p = planm$G1, t = tm0)))
verifier_egal("critère 8 : montants, statuts et dossiers identiques quand la fonction est neutralisée ; une ligne en moins",
              list(identical(rn$provisions, rm12$G1$provisions), identical(rn$dossiers, rm12$G1$dossiers), nrow(rm12$G1$indicateurs) - nrow(rn$indicateurs)), list(TRUE, TRUE, 1L))

section("maintien de la garantie décès : dix couples du décès (spécification de B5c, § 12 ; § 16, rang 3c, critère 1 ; #414)")
couplesm <- lapply(stats::setNames(COUPLES_DECES, COUPLES_DECES), function(n) calculer_couple(entrees_couple(which(COUPLES_REFERENCE$couple == n))))
verifier_egal("critère 1 : cellule du poste à 0, sans unité, exact ; lignes maintien_deces_presume du § 12, aucune ligne du contrôle passage <= maintien ; provision_mathematique_vie",
              list(vapply(couplesm, function(r) paste(celm(r)$montant, celm(r)$nombre_dossiers, celm(r)$statut_resultat, celm(r)$provision), ""),
                   vapply(couplesm, function(r) sum(indm(r)$regle == "maintien_deces_presume"), 0L), vapply(couplesm, function(r) nrow(indm(r)), 0L)),
              { n <- c(J1 = 5L, J2 = 5L, J3 = 5L, J4 = 5L, C1 = 0L, C2 = 0L, C3 = 0L, C4 = 0L, V1 = 6L, V2 = 6L)
                list(vapply(couplesm, function(r) "0 0 exact provision_mathematique_vie", ""), n, n) })
t1362 <- vapply(couplesm, function(r) celm(r, "total")$montant, 0)
verifier_egal("critère 1 : totaux deces du § 12 (mesurés avant le poste) ; C2 et C4 arrêtés sous le même motif",
              list(t1362[!(names(t1362) %in% c("J1", "J3"))], vapply(couplesm[c("C2", "C4")], function(r) celm(r, "total")$motif_arret, "")),
              list(c(J2 = 183296.82, J4 = 183296.82, C1 = 450161.836351857, C2 = NA, C3 = 474664.649130191, C4 = NA, V1 = 1697128.54091297,
                     V2 = 1253441.80020236), c(C2 = "poste_arrete:tardifs", C4 = "poste_arrete:tardifs")), tolerance = TOLK)
# zéros exacts par construction (tous les postes de J1 et J3 sans dossier ni tardif)
verifier_egal("critère 1 : totaux deces de J1 et J3 à 0 exact", t1362[c("J1", "J3")], c(J1 = 0, J3 = 0))

section("maintien de la garantie décès : ligne cachée par une hypothèse de la vue (#438 ; spécification de B6r, § 5)")
# dernière ligne de `table` sans date de saisie, D03g `regle` : cachée au délai de 60 jours, visible au délai nul ;
# montant et codes de l'unité SK1|GD1 de G1
ligne_438 <- function(b, delai, table = "evenements") {
  b[[table]]$date_saisie[nrow(b[[table]])] <- D(NA)
  p <- hypm(planm$G1, "D03g", "regle")
  p$donnees$seuils$d03g_delai_jours <- stats::setNames(list(delai), table)
  d <- postem(b, p)$dossiers
  d <- d[d$id_dossier == "SK1|GD1", ]
  list(d$montant, d$hypotheses_defaut)
}
delais_438 <- function(b) lapply(c(60, 0), function(d) ligne_438(b, d))
sk1_438 <- valeursm$g1[2L]
verifier_egal("IAD de l'assuré de SK1, clôture `refus` : cachée, 0 et D03g ; visible, 7 396,3506 et D03g",
              list(delais_438(evtm(iadm(), "EV438", "cloture_dossier", "2025-12-01", "refus")), round(sk1_438, 4)),
              list(list(list(0, "D03g"), list(sk1_438, "D03g")), 7396.3506), tolerance = TOLK)
verifier_egal("même dossier, `demande_mise_a_jour` : cachée, type inconnu, D03g (limite) ; visible, d'un type sans effet, aucun code",
              delais_438(evtm(iadm(), "EV438", "demande_mise_a_jour", "2025-12-01")), list(list(0, "D03g"), list(0, "")), tolerance = TOLK)
di_438 <- bk$dossiers$id_dossier[bk$dossiers$id_sinistre == "SK1"][1L]
verifier_egal("cachés à l'arrêté : sortie de l'arrêt SK1, sans dossier, D03g ; clôture du dossier d'arrêt de SK1, qui cite un dossier, aucun code ; décès de l'assuré, D03g",
              list(ligne_438(evtm(bk, "EV438", "sortie", "2025-12-01", "reprise_travail", dossier = NA_character_, sinistre = "SK1"), 60),
                   ligne_438(evtm(bk, "EV438", "cloture_dossier", "2025-12-01", "refus", dossier = di_438, sinistre = "SK1"), 60),
                   ligne_438(sinm(bk, "SD1", "deces", "2025-12-20"), 60, "sinistres")),
              list(list(sk1_438, "D03g"), list(sk1_438, ""), list(sk1_438, "D03g")), tolerance = TOLK)
