# Tests de la base construite `construite-rentes-01` (couple R3 ; spécification de B4,
# docs/specifications/b4-rentes-en-service-v1.md, § A.18 ; critère 9 du § A.20 ; #280).
# Exécuté par tests/test_unitaires.R : le package est installé et chargé, le harnais est
# sourcé, `racine` est défini. Base et déclarations de mesure : tests/b4_bases.R. Valeurs en
# dur : détections, enjeu et déclarations requises mesurés au § A.18 (mesure M8). Les plans et
# les valeurs de provision du couple R3 viennent au rang 4b (QA9 (a), M1033).

source(file.path(racine, "tests", "b4_bases.R"))
b4 <- b4_base_construite_rentes_01()
A4 <- D("2025-12-31")

section("base construite construite-rentes-01 : détections du § A.18 (critère 9 du § A.20)")
verifier("construite-rentes-01 : quinze tables du dictionnaire, types conformes (controler_types)",
         identical(names(b4), b2_dico$tables$table[b2_dico$tables$obligatoire == "O"]) && { controler_types(b4); TRUE })
detections <- function(cb) {
  ct <- cb$controles
  paste(ct$code, ct$table, ifelse(is.na(ct$colonne), "-", ct$colonne), ct$identifiants, sep = " ")
}
attendu_a18 <- c("D03h garanties_souscrites taux_technique_tarif GS4", "D03b famille sexe ME6|2021-03-06",
                 "D03a famille date_naissance ME9|2017-08-26", "D03a famille date_naissance ME9|2017-08-26",
                 "D07a rentes - RC7", "D07c rentes - RE3", "D06 evenements justificatif EV20")
for (regle in c("atteinte", "depassement")) {
  cb <- controler_base(b4, A4, b4_declarations_mesure(), b4_conventions_mesure(regle))
  verifier_egal(paste0("§ A.18 à 2025-12-31, règle ", regle, " : détections (D03h GS4, D03b ME6, D03a ME9 en deux lignes, D07a RC7, D07c RE3, D06 EV20), aucun D07b"),
                sort(detections(cb), method = "radix"), sort(attendu_a18, method = "radix"))
  verifier_egal(paste0("§ A.18 à 2025-12-31, règle ", regle, " : D03a signalé une fois ; aucune table refusée"),
                list(cb$signalements$code, cb$signalements$identifiants, nrow(cb$refus_tables)),
                list("D03a", "ME9|2017-08-26", 0L))
  verifier_egal(paste0("§ A.18 à 2025-12-31, règle ", regle, " : déclarations requises (13 lignes du § A.18, plus 2 pour D07a de RC7)"),
                as.vector(table(cb$declarations_requises$motif)[c("D03a", "D03b", "D03h", "D06", "D07a", "D07c")]),
                c(5L, 2L, 2L, 2L, 2L, 2L))
}
cb <- controler_base(b4, A4, b4_declarations_mesure(), b4_conventions_mesure())
e <- cb$enjeu
verifier_egal("§ A.18 : enjeu de D03a, composante rente_annuelle_en_vigueur de rente_conjoint : 7 350",
              e$montant[e$motif == "D03a" & e$famille == "engagement" & e$garantie == "rente_conjoint" &
                          e$composante == "rente_annuelle_en_vigueur"], 7350)
cb0 <- controler_base(b4, D("2024-12-31"), b4_declarations_mesure(), b4_conventions_mesure())
verifier_egal("§ A.18 à 2024-12-31 : D07b sur dix rentes (artefact des prestations non exhaustives : R3 n'a qu'un arrêté)",
              cb0$controles$identifiants[cb0$controles$code == "D07b"], "RC1;RC2;RC3;RC4;RC5;RC7;RE1;RE2;RE3;RE4")

section("base construite construite-rentes-01 : poste de la rente de conjoint en service (#281, rang 4b ; spécification de B4, § B.14, § B.16)")
# Valeurs en dur du § B.14 (mesure R, deux chemins concordants à 10 décimales ; tolérance relative
# 1e-9 recommandée), vérifiées sur la base versionnée construite-rentes-01, qui fait foi (§ B.22,
# M1072 : AS4 né le 1970-01-10, AS5 née le 1965-04-04) : RC5 (D03a, conjoint né à la naissance de
# l'assurée + 3 ans, le 1968-04-04), cellules et variante (S, S) remesurées au § B.22.
TOL4 <- 1e-9
tb4 <- b4_tables_rentes()
tid4 <- stats::setNames(unname(tb4), vapply(tb4, function(t) t$identifiant, ""))
verifier_egal("§ B.14 : empreintes de rentes_fictive_b4_f, rentes_fictive_b4_m et tme_fictive_b4 ; contrôles q_F(65, 1960) et q_M(61, 1964)",
              list(vapply(tb4, function(t) t$origine$empreinte, ""),
                   b2_ns$probabilite(tb4$mortalite_conjoint_cs_f, age = 65, generation = 1960, hors_axes = "refus")[1L],
                   b2_ns$probabilite(tb4$mortalite_conjoint_cs_m, age = 61, generation = 1964, hors_axes = "refus")[1L]),
              list(c(mortalite_conjoint_cs_f = "d7406477d43cd6ad391f8a4b7a649e2b", mortalite_conjoint_cs_m = "e405a305fda04edf72e3c8467d2d87d5",
                     serie_tme = "09918db9ef59ad2dbf86df4d32e73298"), 0.00368315421925391, 0.0047780014597375), tolerance = 1e-14)
# plan du § B.14 restreint à rente_conjoint (sections #281) ; les deux garanties : section #282
plan_r3 <- function(decl = b4_declarations_rentes(), echeanciers = "tous", garanties = "rente_conjoint") {
  b4_plan_rentes(A4, tb4, decl, echeanciers, garanties)
}
calc_r3 <- function(base = b4_base_construite_rentes_01(), plan = plan_r3()) calculer_provisions(base, plan, tid4)
r3 <- calc_r3()
cel4 <- function(r, poste) {
  p <- r$provisions[r$provisions$poste == poste & r$provisions$segmentation == "ensemble", , drop = FALSE]
  list(montant = p$montant, nombre = p$nombre_dossiers, statut = p$statut_resultat, calcul = p$statut_calcul)
}
dos4 <- function(r, poste) {
  d <- r$dossiers[r$dossiers$poste == poste, , drop = FALSE]
  stats::setNames(d$montant, d$id_dossier)
}
statut4 <- function(r, poste) {
  d <- r$dossiers[r$dossiers$poste == poste, , drop = FALSE]
  stats::setNames(d$statut_resultat, d$id_dossier)
}
# Valeurs sous une loi (rente de conjoint, RE4 handicapée) : valeurs de non-régression mesurées
# par le noyau au rang de #291, sur la grille de survie des veilles des anniversaires (§ B.25,
# Q-181 (b)), et non des résultats exacts établis par deux chemins ; la justesse de la grille est
# établie par les formes fermées et le recoupement avec le simulateur (tests/unitaires/
# engagement.R). Effet sur les totaux de R3 égal à celui que vise le mainteneur (rente_conjoint
# -95,5288475111593, rente_education -24,6182200459298) ; valeurs en service certain (RE1, RE2,
# échus) inchangées.
v81 <- dos4(r3, "rentes_en_service")
verifier_egal("§ B.14 (critère 2 de #281) : futurs de RC1 à RC7 (DC1 à DC6, DC8 pour RC7), valeurs en dur",
              v81[-7L],
              c(DC1 = 246100.52230285137, DC2 = 21434.264905832057, DC3 = 241668.45835698565, DC4 = 435174.08745906351,
                DC5 = 227227.99949717411, DC6 = 124249.95023054157), tolerance = TOL4)
# zéro exact par construction (somme vide : aucune ligne d'échéancier de DC8 sous D07a)
verifier_egal("§ B.14 : futurs de RC7 (DC8) nuls exacts", v81[7L], c(DC8 = 0))
v85 <- dos4(r3, "arrerages_echus")
verifier_egal("§ B.14 : termes échus de RC1, RC3 à RC7 (RC2, à échoir payé au 2025-12-31, n'est pas une unité ; RC7 sous D07a : unité à 0)",
              v85[-6L],
              c(DC1 = 2121, DC3 = 2272.5, DC4 = 2651.25, DC5 = 1855.875, DC6 = 10605), tolerance = TOL4)
# zéro exact par construction (somme vide)
verifier_egal("§ B.14 : termes échus de RC7 (DC8) nuls exacts", v85[6L], c(DC8 = 0))
verifier_egal("§ B.14 : statuts (futurs : RC2, RC4 à RC7 jugement_expert ; échus : RC6 et RC7 jugement_expert, les autres exact)",
              list(statut4(r3, "rentes_en_service"), statut4(r3, "arrerages_echus")),
              list(c(DC1 = "exact", DC2 = "jugement_expert", DC3 = "exact", DC4 = "jugement_expert", DC5 = "jugement_expert",
                     DC6 = "jugement_expert", DC8 = "jugement_expert"),
                   c(DC1 = "exact", DC3 = "exact", DC4 = "exact", DC5 = "exact", DC6 = "jugement_expert", DC8 = "jugement_expert")))
verifier_egal("§ B.14 : codes des hypothèses par défaut des dossiers (D03h, D03b, D03a, D06, D07a ; D03a et D03b hors des échus)",
              list(r3$dossiers$hypotheses_defaut[r3$dossiers$poste == "rentes_en_service"],
                   r3$dossiers$hypotheses_defaut[r3$dossiers$poste == "arrerages_echus"]),
              list(c("", "D03h", "", "D03b", "D03a", "D06", "D07a"), c("", "", "", "", "D06", "D07a")))
verifier_egal("§ B.14 et § B.15 (§ B.22, M1072) : cellules rentes_en_service 1 295 855,2827524482 (7 unités), arrerages_echus 19 505,625 (6 unités), total 1 315 360,9077524482, jugement_expert",
              list(cel4(r3, "rentes_en_service"), cel4(r3, "arrerages_echus"), cel4(r3, "total")),
              list(list(montant = 1295855.2827524482, nombre = 7L, statut = "jugement_expert", calcul = "calcule"),
                   list(montant = 19505.625, nombre = 6L, statut = "jugement_expert", calcul = "calcule"),
                   list(montant = 1315360.9077524482, nombre = 7L, statut = "jugement_expert", calcul = "calcule")), tolerance = TOL4)
e4 <- r3$echeanciers
ar4 <- function(cle, poste = "rentes_en_service") e4[e4$cle == cle & e4$poste == poste & e4$type_flux == "rente_periodique", , drop = FALSE]
verifier_egal("§ B.14 : nombre de termes futurs (RC1 181, dernier 2071-03-31 ; RC2 42, du 2026-01-01 au 2029-06-01 ; RC3 171 ; RC4 232 ; RC5 214, dernier 2079-06-30 (§ B.22) ; RC6 143) ; RC6 : 7 termes échus",
              list(vapply(c("DC1", "DC2", "DC3", "DC4", "DC5", "DC6"), function(d) nrow(ar4(d)), 0L), max(ar4("DC1")$date),
                   range(ar4("DC2")$date), max(ar4("DC5")$date), nrow(ar4("DC6", "arrerages_echus"))),
              list(c(DC1 = 181L, DC2 = 42L, DC3 = 171L, DC4 = 232L, DC5 = 214L, DC6 = 143L), D("2071-03-31"),
                   D(c("2026-01-01", "2029-06-01")), D("2079-06-30"), 7L))
ligne4 <- function(cle, date) {
  x <- ar4(cle)[ar4(cle)$date == D(date), , drop = FALSE]
  c(x$flux, x$probabilite, x$actualisation)
}
verifier_egal("§ B.14 : lignes de contrôle (flux, probabilité, actualisation) de RC1 au 2026-03-31 et au 2071-03-31, de RC2 au 2026-02-01 et au 2029-06-01",
              list(ligne4("DC1", "2026-03-31"), ligne4("DC1", "2071-03-31"), ligne4("DC2", "2026-02-01"), ligne4("DC2", "2029-06-01")),
              list(c(2121, 0.999696380373351, 0.996941599342191), c(3318.96359487617, 0.0097561445909105, 0.570024186237578),
                   c(500, 0.999593217344805, 1), c(500, 0.980982021049677, 1)), tolerance = 1e-13)
verifier("§ B.12 : échéanciers restitués de types rente_periodique et frais, état conjoint_survivant ; frais = 3 % des futurs, 1 % des échus (même date, même probabilité)",
         setequal(e4$type_flux, c("rente_periodique", "frais")) && all(e4$etat == "conjoint_survivant") && {
           f <- e4[e4$type_flux == "frais", ]; a <- e4[e4$type_flux == "rente_periodique", ]
           identical(f$date, a$date) && identical(f$probabilite, a$probabilite) &&
             isTRUE(all.equal(f$flux, a$flux * ifelse(a$poste == "rentes_en_service", 0.03, 0.01), tolerance = 1e-15))
         })
verifier("§ B.16, critère 3 : total de chaque poste égal à la somme commune de ses dossiers (identical()) ; total de la garantie égal à la somme de ses postes",
         identical(b2_ns$somme_montants(dos4(r3, "rentes_en_service"))$montant, cel4(r3, "rentes_en_service")$montant) &&
           identical(b2_ns$somme_montants(dos4(r3, "arrerages_echus"))$montant, cel4(r3, "arrerages_echus")$montant) &&
           identical(b2_ns$somme_montants(c(cel4(r3, "arrerages_echus")$montant, cel4(r3, "rentes_en_service")$montant))$montant,
                     cel4(r3, "total")$montant))
# identité du point 23 de l'ADR 0014 : la réunion des lignes des deux postes est l'échéancier du noyau
v4 <- b2_ns$vue_a_date(b4_base_construite_rentes_01(), A4, plan_r3()$donnees, plan_r3()$conventions)
cp4 <- canoniser_plan(plan_r3())
cat4 <- catalogue_garanties()
rt4 <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp4$tables), tid4, b2_ns$.usages_exiges(b2_ns$.postes_plan(cp4, cat4), cp4, cat4))
noyau4 <- b2_ns$.rentes_calcul(v4, cp4, rt4$tables, cat4, "rente_conjoint", "rentes_en_service", "rentes_en_service", "arrerages_echus")
# loi à plusieurs causes déclarée par deux transitions d'un même usage (ADR 0014, point 19,
# précision 2 ; #377, rang 4a de B5b) : catalogue altéré en mémoire, conjoint_survivant ->
# conjoint_remarie porté par mortalite_conjoint_cs (comme k_mult de tests/unitaires/garanties.R),
# remariage déclaré absent au plan ; la branche des rentes applique la loi une seule fois (une loi
# par état et par usage) : statut exact, rentes et échéancier identical() à ceux du catalogue
# embarqué (sans la déduplication, deux lois dont une à plusieurs causes : erreur interne)
k_mult4 <- cat4
k_mult4$transitions$usage[k_mult4$transitions$depuis == "conjoint_survivant" & k_mult4$transitions$vers == "conjoint_remarie"] <-
  "mortalite_conjoint_cs"
mult4 <- b2_ns$.rentes_calcul(v4, cp4, rt4$tables, k_mult4, "rente_conjoint", "rentes_en_service", "rentes_en_service", "arrerages_echus")
verifier_egal("ADR 0014, point 19, précision 2 (#377) : loi mortalite_conjoint_cs portée par deux transitions (causes_multiples) appliquée une fois par la branche des rentes : statut exact, rentes et échéancier égaux (identical) à ceux du catalogue embarqué",
              list(b2_ns$lois_garantie(k_mult4, "rente_conjoint")$causes_multiples, unique(mult4$rentes$statut),
                   identical(mult4$rentes, noyau4$rentes), identical(mult4$echeancier, noyau4$echeancier)),
              list(c(TRUE, TRUE), "exact", TRUE, TRUE))
reunion4 <- e4[order(e4$cle, as.numeric(e4$date), e4$type_flux, method = "radix"), c("cle", "date", "etat", "type_flux", "flux", "probabilite",
                                                                                    "actualisation", "valeur_actuelle")]
n4 <- noyau4$echeancier[order(noyau4$echeancier$cle, as.numeric(noyau4$echeancier$date), noyau4$echeancier$type_flux, method = "radix"),
                        names(reunion4)]
rownames(reunion4) <- NULL
rownames(n4) <- NULL
verifier("ADR 0014, point 23 (§ B.7) : la réunion des lignes retenues par les deux postes est identical() à l'échéancier du noyau, sans ligne commune ni perdue",
         identical(reunion4, n4) && !anyDuplicated(reunion4))
verifier("ADR 0014, point 27 : montant de chaque dossier identical() à la somme commune de ses rentes (futurs et échus)",
         all(vapply(names(dos4(r3, "rentes_en_service")), function(d)
           identical(b2_ns$somme_montants(noyau4$rentes$valeur_futurs[noyau4$rentes$cle == d])$montant, dos4(r3, "rentes_en_service")[[d]]), NA)) &&
           all(vapply(names(dos4(r3, "arrerages_echus")), function(d)
             identical(b2_ns$somme_montants(noyau4$rentes$valeur_echus[noyau4$rentes$cle == d])$montant, dos4(r3, "arrerages_echus")[[d]]), NA)))
# indicateurs des postes de rentes en service (l'indicateur rentes_sans_garantie_deces du poste
# tardifs, #328, est lu à part : section du rang 5 de B4c et références)
ind_b8 <- r3$indicateurs[r3$indicateurs$poste != "tardifs", , drop = FALSE]
verifier_egal("§ B.8 (mesure I) : tarif_vie de GS2 (0,0125) et GS4 (D03h, 0) ; A132_1 de GS2 : valeur_regle 0,012, valeur_retenue 0,0125, dépassement NA ; de GS4 : FALSE, aux deux dates ; aucune ligne hors axes ni palier_non_enregistre",
              list(ind_b8$regle, ind_b8$valeur_regle[-2L], ind_b8$valeur_retenue[-c(2L, 4L, 6L)], ind_b8$depassement, ind_b8$detail[1:2]),
              list(c("tarif_vie", "tarif_vie", "A132_1", "A132_1", "A132_1", "A132_1"), c(0.0125, 0.012, 0.012, 0.012, 0.012),
                   c(0.0125, 0.0125, 0.0125), c(FALSE, FALSE, NA, FALSE, NA, FALSE),
                   c("id_contrat=CT1;id_garantie_souscrite=GS2", "id_contrat=CT2;id_garantie_souscrite=GS4;hypothese_D03h")), tolerance = 1e-15)
# zéros exacts par construction (taux du tarif 0 de GS4 sous D03h, restitué tel quel)
verifier_egal("§ B.8 (mesure I) : tarif 0 de GS4 (D03h) : valeur_regle et valeurs retenues à 0 exact",
              c(ind_b8$valeur_regle[2L], ind_b8$valeur_retenue[c(2L, 4L, 6L)]), c(0, 0, 0, 0))
tf4 <- r3$fiche$parametres_retenus$tables
verifier_egal("§ B.2, « Fiche » : tables retenues mortalite_conjoint_cs/F et /M, remariage d'identifiant aucun (NA ailleurs), serie_tme",
              list(tf4$usage, tf4$identifiant, is.na(unlist(tf4[tf4$usage == "remariage", c("statut", "empreinte")]))),
              list(c("mortalite_conjoint_cs/F", "mortalite_conjoint_cs/M", "remariage", "serie_tme"),
                   c("rentes_fictive_b4_f", "rentes_fictive_b4_m", "aucun", "tme_fictive_b4"), c(statut = TRUE, empreinte = TRUE)))

# variante (S, S) du § B.14 : D06 et D07a en signalement (RC6 hors population, RC7 en service)
decl_ss <- b4_declarations_rentes()
for (k in seq_along(decl_ss$hypotheses)) {
  if (decl_ss$hypotheses[[k]]$motif %in% c("D06", "D07a") && decl_ss$hypotheses[[k]]$referentiel == "comptes_sociaux") {
    decl_ss$hypotheses[[k]] <- list(motif = decl_ss$hypotheses[[k]]$motif, referentiel = "comptes_sociaux", poste = "tous",
                                    valeur = "signalement")
  }
}
r3_ss <- calc_r3(plan = plan_r3(decl_ss))
verifier_egal("§ B.14, variante D06 S et D07a S (§ B.22) : rentes_en_service 1 482 064,7675864783 (6 unités) ; arrerages_echus 11 127,675 (5 unités) ; DC6 hors des deux postes",
              list(cel4(r3_ss, "rentes_en_service")[c("montant", "nombre")], cel4(r3_ss, "arrerages_echus")[c("montant", "nombre")],
                   "DC6" %in% r3_ss$dossiers$id_dossier),
              list(list(montant = 1482064.7675864783, nombre = 6L), list(montant = 11127.675, nombre = 5L), FALSE), tolerance = TOL4)

# effet de D03a (§ B.9, § B.22) : RC5 sous un écart d'âge de +3 (plan du § B.14), 0 et -3
dc5_ecart <- function(ecart) {
  p <- b4_ecart_age_conjoint(plan_r3(), ecart)
  dos4(calc_r3(plan = p), "rentes_en_service")[["DC5"]]
}
verifier_egal("§ B.9 (§ B.22) : effet de D03a sur RC5 : 227 227,9994971741 sous +3, 206 464,4628857153 sous 0, 186 160,3547174009 sous -3",
              c(dos4(r3, "rentes_en_service")[["DC5"]], dc5_ecart(0L), dc5_ecart(-3L)),
              c(227227.99949717411, 206464.46288571527, 186160.35471740086), tolerance = TOL4)

# critère (ii) de la règle nombre_dossiers (M1062) sur le couple R3 de la base versionnée : 7 et non 13
source(file.path(racine, "tests", "references.R"), local = TRUE)
r3v <- calculer_couple(entrees_couple(match("R3", COUPLES_REFERENCE$couple)))
verifier_egal("règle nombre_dossiers (Q-A2 (b), M1020, M1062), critère (ii) : couple R3, rente_conjoint, total 7 dossiers et non 13 (7 + 6)",
              r3v$provisions$nombre_dossiers[r3v$provisions$poste == "total" & r3v$provisions$garantie == "rente_conjoint"], 7L)

# M1071 (a) : une modification_montant programmée en cours de période donne deux lignes à la même
# date (comme N3). RC1 : 8 400 €/an, trimestrielle échue, payée au 2025-09-30 ; modification à
# 9 000 €/an d'effet 2026-02-15, saisie le 2025-12-20 (visible à A). Terme du 2026-03-31 : tranche 1
# (janvier, février ; revalorisation du 2026-01-01 à 1 %) 2 x 700 x 1,01 = 1 414 ; tranche 2 (mars,
# ancre 2026-02-15 : aucun 1er janvier) 750. Valeurs écrites à la main.
b_mod <- b4_base_construite_rentes_01()
ev_mod <- b_mod$evenements[b_mod$evenements$id_evenement == "EV2", ]
ev_mod$id_evenement <- "EV24"
ev_mod$date_effet <- D("2026-02-15")
ev_mod$date_saisie <- D("2025-12-20")
ev_mod$montant <- 9000
b_mod$evenements <- rbind(b_mod$evenements, ev_mod)
r_mod <- calc_r3(base = b_mod)
l_mod <- r_mod$echeanciers[r_mod$echeanciers$cle == "DC1" & r_mod$echeanciers$type_flux == "rente_periodique" &
                             r_mod$echeanciers$date == D("2026-03-31"), ]
verifier_egal("M1071 (a) : modification_montant programmée au 2026-02-15 : deux lignes le 2026-03-31, 1 414 (janvier, février) puis 750 (mars)",
              l_mod$flux, c(1414, 750), tolerance = 1e-12)

# refus de lecture (§ B.9, § B.10, rang 5) : D03b sans hypothèse appliquée (déclarée pour un autre
# poste seulement) : declaration_manquante ; clé conjoint absente de la valeur : plan_incomplet ;
# D03h sans hypothèse appliquée : declaration_manquante
motif4 <- function(expr) tryCatch({ expr; "aucun refus" }, refus_provie = function(e) e$motif)
avec_h <- function(motif, poste, valeur) {
  d <- b4_declarations_rentes()
  for (k in seq_along(d$hypotheses)) {
    if (d$hypotheses[[k]]$motif == motif && d$hypotheses[[k]]$referentiel == "comptes_sociaux") {
      d$hypotheses[[k]]$poste <- poste
      d$hypotheses[[k]]$valeur <- valeur
    }
  }
  plan_r3(d)
}
verifier_egal("§ B.9 : D03b sans hypothèse pour rentes_en_service ni tous : declaration_manquante ; clé conjoint absente : plan_incomplet ; D03h sans hypothèse pour rentes_en_service ni tous : declaration_manquante",
              list(motif4(calc_r3(plan = avec_h("D03b", "sinistres_declares_non_regles", "assure=M;autre=F;conjoint=F;enfant=F"))),
                   motif4(calc_r3(plan = avec_h("D03b", "rentes_en_service", "assure=M;autre=F;enfant=F"))),
                   motif4(calc_r3(plan = avec_h("D03h", "provision_mathematique_temporaire_deces", "0")))),
              list("declaration_manquante", "plan_incomplet", "declaration_manquante"))

# critère 5 de #281 (§ B.16) : D10f sous H sur une variante (dossier double_effet DD1 du sinistre
# SI1, second_deces le 2025-11-10, saisi le 2025-11-20) : RC1 éteinte au mois du second décès
# (octobre et novembre 2025 dus : terme du 2025-12-31 de 1 400 + 1 % = 1 414 ; aucun futur) ; avec
# une seconde rente de conjoint non éteinte dans SI1 : arrêt famille_non_determinee
b_10f <- b4_base_construite_rentes_01()
b_10f$garanties_souscrites <- rbind(b_10f$garanties_souscrites, b_10f$garanties_souscrites[1L, ])
n_gs <- nrow(b_10f$garanties_souscrites)
b_10f$garanties_souscrites$id_garantie_souscrite[n_gs] <- "GS5"
b_10f$garanties_souscrites$code_garantie[n_gs] <- "double_effet"
b_10f$garanties_souscrites[n_gs, c("type_rente_conjoint", "periodicite_prestation", "terme_prestation", "taux_technique_tarif")] <- NA
b_10f$garanties_souscrites$non_remariage[n_gs] <- FALSE
b_10f$garanties_souscrites$prolongation_handicap[n_gs] <- FALSE
b_10f$parametres <- rbind(b_10f$parametres,
                          b2_tab("parametres", id_garantie_souscrite = "GS5", parametre = c("taux_capital", "age_limite", "taux_revalorisation"),
                                 age_min = NA_integer_, age_max = NA_integer_, valeur = c(1, 18, 0)))
b_10f$dossiers <- rbind(b_10f$dossiers, b2_tab("dossiers", id_dossier = "DD1", id_sinistre = "SI1", id_garantie_souscrite = "GS5",
                                               date_ouverture = D("2020-06-05")))
b_10f$evenements <- rbind(b_10f$evenements,
                          b2_tab("evenements", id_evenement = "EV30", id_sinistre = "SI1", id_dossier = "DD1", type_evenement = "second_deces",
                                 date_effet = D("2025-11-10"), date_saisie = D("2025-11-20"), source_information = "courrier"))
d_10f <- b4_declarations_rentes()
d_10f$hypotheses <- c(d_10f$hypotheses, list(list(motif = "D10f", referentiel = "comptes_sociaux", poste = "rentes_en_service", valeur = "regle"),
                                             list(motif = "D10f", referentiel = "solvabilite_2", poste = "tous", valeur = "signalement")))
# D14 (#315, repli de la recherche de la version par l'affiliation qui couvre la survenance,
# spécification de B4b, § 1.2) : SI4, sans dossier deces dans la base, couvert par CT1 qui porte
# GS5 double_effet, conjoint ME6 et enfants, sans dossier double_effet : détecté ; déclaré en
# signalement pour les deux référentiels (sans effet sur les rentes de SI1 lues ci-dessous)
d_10f$hypotheses <- c(d_10f$hypotheses, list(list(motif = "D14", referentiel = "comptes_sociaux", poste = "tous", valeur = "signalement"),
                                             list(motif = "D14", referentiel = "solvabilite_2", poste = "tous", valeur = "signalement")))
r_10f <- tryCatch(calc_r3(base = b_10f, plan = plan_r3(d_10f)), error = function(e) conditionMessage(e))
verifier_egal("§ B.16, critère 5 : D10f sous H (second_deces de DD1 au 2025-11-10) : RC1 éteinte, futurs 0, échus 1 414 (octobre et novembre 2025), codes D10f",
              if (is.character(r_10f)) r_10f else
                list(dos4(r_10f, "arrerages_echus")[["DC1"]],
                     r_10f$dossiers$hypotheses_defaut[r_10f$dossiers$id_dossier == "DC1"]),
              list(1414, c("D10f", "D10f")), tolerance = 1e-12)
# zéro exact par construction (somme vide : rente éteinte, aucune ligne future)
verifier_egal("§ B.16, critère 5 : D10f sous H : futurs de RC1 nuls exacts",
              if (is.character(r_10f)) r_10f else dos4(r_10f, "rentes_en_service")[["DC1"]], 0)
b_10f2 <- b_10f
b_10f2$rentes <- rbind(b_10f2$rentes, b2_tab("rentes", id_rente = "RC8", id_dossier = "DC1", id_membre = "ME4", date_saisie = D("2020-06-05")))
ev8 <- b_10f2$evenements[b_10f2$evenements$id_evenement == "EV1", ]
ev8$id_evenement <- "EV31"
ev8$id_rente <- "RC8"
b_10f2$evenements <- rbind(b_10f2$evenements, ev8)
# RC8 (ME4, sans prestation depuis son ouverture) porte D07b : déclaré en signalement
d_10f2 <- d_10f
d_10f2$hypotheses <- c(d_10f2$hypotheses, list(list(motif = "D07b", referentiel = "comptes_sociaux", poste = "tous", valeur = "signalement"),
                                               list(motif = "D07b", referentiel = "solvabilite_2", poste = "tous", valeur = "signalement")))
r_10f2 <- tryCatch(calc_r3(base = b_10f2, plan = plan_r3(d_10f2)), error = function(e) conditionMessage(e))
verifier_egal("§ B.16, critère 5 : seconde rente de conjoint non éteinte dans SI1 : rentes_en_service et arrerages_echus arrêtés famille_non_determinee",
              if (is.character(r_10f2)) r_10f2 else
                r_10f2$provisions$motif_arret[r_10f2$provisions$poste %in% c("rentes_en_service", "arrerages_echus")],
              c("famille_non_determinee", "famille_non_determinee"))

# D07a sous H, mois du décès inclus (§ B.9) : variante où l'assurée AS7 (RC7, 8 820 €/an, payée au
# 2025-09-30) décède le 2025-11-15 (sinistre SI7 saisi le 2025-11-21) : octobre et novembre dus,
# terme du 2025-12-31 échu : 2 x 735 = 1 470, plus 1 % de chargement : 1 484,7 ; aucun futur.
# fin_service programmé (§ B.3) : RC1 avec un fin_service d'effet 2026-03-01, motif age_limite
# (type programmable sous ce motif, dictionnaire, § 4), saisi le 2025-12-20 (visible à A) : janvier et février 2026 dus, terme du 2026-03-31 de 2 x 700 x 1,01 = 1 414.
# Valeurs écrites à la main.
b_07a <- b4_base_construite_rentes_01()
k7 <- match("SI7", b_07a$sinistres$id_sinistre)
b_07a$sinistres[k7, c("date_survenance", "date_declaration", "date_instruction", "date_saisie")] <-
  list(D("2025-11-15"), D("2025-11-20"), D("2025-11-25"), D("2025-11-21"))
b_07a$affiliations[match("AF7", b_07a$affiliations$id_affiliation), c("date_fin", "date_saisie_fin")] <- list(D("2025-11-15"), D("2025-11-25"))
r_07a <- calc_r3(base = b_07a)
b_fp <- b4_base_construite_rentes_01()
ev_fp <- b_fp$evenements[b_fp$evenements$id_evenement == "EV20", ]
ev_fp[, c("id_evenement", "id_sinistre", "id_dossier", "id_rente", "date_effet", "date_saisie", "motif")] <-
  list("EV25", "SI1", "DC1", "RC1", D("2026-03-01"), D("2025-12-20"), "age_limite")
b_fp$evenements <- rbind(b_fp$evenements, ev_fp)
r_fp <- calc_r3(base = b_fp)
verifier_egal("§ B.9, D07a sous H : décès connu le 2025-11-15 : RC7 futurs 0, échus 1 484,7 (octobre et novembre) ; § B.3, fin_service programmé au 2026-03-01 : RC1, un terme futur de 1 414 (janvier, février)",
              list(dos4(r_07a, "arrerages_echus")[["DC8"]],
                   r_fp$echeanciers$flux[r_fp$echeanciers$cle == "DC1" & r_fp$echeanciers$poste == "rentes_en_service" &
                                           r_fp$echeanciers$type_flux == "rente_periodique"]),
              list(1484.7, 1414), tolerance = 1e-12)
# zéro exact par construction (somme vide : aucune ligne future)
verifier_egal("§ B.9, D07a sous H : futurs de RC7 nuls exacts", dos4(r_07a, "rentes_en_service")[["DC8"]], 0)
verifier_egal("§ B.9, D03b : clé du membre (F ou M), oppose_assure et identique_assure par le sexe de l'assuré, à défaut la clé assure ; clé absente : NA (refus plan_incomplet différé)",
              c(b2_ns$.sexe_d03b("conjoint=F;enfant=M", "enfant", NA), b2_ns$.sexe_d03b("conjoint=oppose_assure", "conjoint", "M"),
                b2_ns$.sexe_d03b("conjoint=identique_assure", "conjoint", "M"), b2_ns$.sexe_d03b("assure=F;conjoint=oppose_assure", "conjoint", NA),
                b2_ns$.sexe_d03b("enfant=F", "conjoint", "M"), b2_ns$.sexe_d03b("conjoint=oppose_assure", "conjoint", NA)),
              c("M", "F", "M", "M", NA, NA))

# lectures de famille (§ B.22, M1077) : famille.id_sinistre et famille.id_assure_membre, lues par
# rentes_a_date() pour D07 (a), sont lues par les deux postes ; un refus sur
# famille.id_assure_membre (D04b : ME11 rattaché à un assuré inconnu ; colonne de référence, refus
# de portée table) arrête les deux postes, motif D04b
verifier("§ B.22, M1077 : famille.id_sinistre et famille.id_assure_membre lues par rentes_en_service et arrerages_echus (colonnes_lues())",
         all(vapply(c("rentes_en_service", "arrerages_echus"), function(po)
           all(c("id_sinistre", "id_assure_membre") %in% b2_ns$colonnes_lues(cat4, "rente_conjoint", po, "famille", b2_ns$parties_ligne())), NA)))
b_iam <- b4_base_construite_rentes_01()
b_iam$famille$id_assure_membre[b_iam$famille$id_membre == "ME11"] <- "ASX"
r_iam <- calc_r3(base = b_iam)
rt_iam <- r_iam$donnees$refus_tables
verifier_egal("§ B.22, M1077 : refus D04b sur famille.id_assure_membre (ME11) : rentes_en_service et arrerages_echus arrêtés (D04b) ; la ligne de refus arrête les deux postes, et rentes_a_constituer et tardifs (composante cout_moyen), qui lisent les mêmes colonnes (#316, #328)",
              list(r_iam$provisions$motif_arret[r_iam$provisions$poste %in% c("rentes_en_service", "arrerages_echus", "rentes_a_constituer",
                                                                                "tardifs")],
                   rt_iam$postes_arretes[rt_iam$table == "famille" & rt_iam$colonne %in% "id_assure_membre"]),
              list(c("D04b", "D04b", "D04b", "D04b"),
                   "rente_conjoint/arrerages_echus;rente_conjoint/rentes_a_constituer;rente_conjoint/rentes_en_service;rente_conjoint/tardifs"))

# taux_rente lu pour toute rente (§ B.3 ; § B.22, M1080) : absent pour GS2 (RC1, RC3, RC4 à RC6) ;
# ambigu pour GS4 (RC2 ; deux paliers de taux distincts) : arrêt parametre_non_determine des deux postes
b_tr <- b4_base_construite_rentes_01()
b_tr$parametres <- b_tr$parametres[!(b_tr$parametres$parametre == "taux_rente" & b_tr$parametres$id_garantie_souscrite == "GS2"), ]
b_ta <- b4_base_construite_rentes_01()
k_ta <- which(b_ta$parametres$parametre == "taux_rente" & b_ta$parametres$id_garantie_souscrite == "GS4")
l_ta <- b_ta$parametres[c(k_ta, k_ta), ]
l_ta$age_min <- c(0L, 51L)
l_ta$age_max <- c(50L, 120L)
l_ta$valeur <- c(0.15, 0.2)
b_ta$parametres <- rbind(b_ta$parametres[-k_ta, ], l_ta)
arret_postes <- function(r) r$provisions$motif_arret[r$provisions$poste %in% c("rentes_en_service", "arrerages_echus")]
verifier_egal("§ B.3 (M1080) : taux_rente absent (GS2) ou ambigu (GS4, deux paliers) : rentes_en_service et arrerages_echus arrêtés parametre_non_determine",
              list(arret_postes(calc_r3(base = b_tr)), arret_postes(calc_r3(base = b_ta))),
              rep(list(rep("parametre_non_determine", 2L)), 2L))

# A2 (§ B.3, D07 (a)) : sur construite-rentes-01 (couple R3) et v1-modeste-08 (couples R1 et R2),
# les rentes de date de décès connu ailleurs de rentes_a_date() sont les détections D07a de
# controler_base() sur la table rentes (une seule implémentation de la lecture du décès connu)
deces_connu_d07a <- function(cc) {
  e <- entrees_couple(match(cc, COUPLES_REFERENCE$couple))
  a <- D(COUPLES_REFERENCE$arrete[match(cc, COUPLES_REFERENCE$couple)])
  ra <- b2_ns$rentes_a_date(b2_ns$vue_a_date(e$base, a, e$plan$donnees, e$plan$conventions), "engagement")$rentes
  ct <- controler_base(e$base, a, e$plan$donnees, e$plan$conventions)$controles
  det <- as.character(unlist(strsplit(ct$identifiants[ct$code == "D07a" & ct$table == "rentes"], ";", fixed = TRUE)))
  list(sort(ra$id_rente[!is.na(ra$date_deces_connu)], method = "radix"), sort(det, method = "radix"))
}
a2 <- lapply(c(R3 = "R3", R1 = "R1", R2 = "R2"), deces_connu_d07a)
verifier_egal("A2 : rentes de date_deces_connu (rentes_a_date()) = détections D07a de controler_base() : R3 RC7 ; R1 et R2 (v1-modeste-08) aucune",
              list(a2$R3[[1L]], a2$R3[[2L]], a2$R1[[1L]], a2$R1[[2L]], a2$R2[[1L]], a2$R2[[2L]]),
              list("RC7", "RC7", character(0), character(0), character(0), character(0)))

# A2, cas (i) et (ii) de D07 (a) (spécification `donnees` v1.6, § 8.1 ; #292) : rente d'invalidité
# (cas (i) par l'assuré du sinistre du dossier, jamais par le membre ; pas de cas (ii)) et cas (ii)
# hors de la configuration de D10 (f) ; les deux lectures (rentes_a_date() et controler_base())
# s'accordent sur les rentes et, pour rentes_a_date(), sur la date
d07a_deux_lectures <- function(base, arrete, declarations, conventions) {
  ra <- b2_ns$rentes_a_date(b2_ns$vue_a_date(base, arrete, declarations, conventions), "engagement")$rentes
  ct <- controler_base(base, arrete, declarations, conventions)$controles
  det <- as.character(unlist(strsplit(ct$identifiants[ct$code == "D07a" & ct$table == "rentes"], ";", fixed = TRUE)))
  k <- !is.na(ra$date_deces_connu)
  list(date = stats::setNames(format(ra$date_deces_connu[k]), ra$id_rente[k]), detections = sort(det, method = "radix"))
}
# (b) v1-modeste-08 (R1) au 2025-12-31, variante conforme : sinistre deces de l'assuré AS0831 de
# RE004 (rente invalidite, id_membre NA), survenu le 2025-06-15
e_inv <- entrees_couple(match("R1", COUPLES_REFERENCE$couple))
a_inv <- D(COUPLES_REFERENCE$arrete[match("R1", COUPLES_REFERENCE$couple)])
b_inv <- e_inv$base
k_inv <- match("RE004", b_inv$rentes$id_rente)
sin_inv <- b_inv$dossiers$id_sinistre[match(b_inv$rentes$id_dossier[k_inv], b_inv$dossiers$id_dossier)]
s_inv <- b_inv$sinistres[match(sin_inv, b_inv$sinistres$id_sinistre), ]
s_inv[, c("id_sinistre", "nature_sinistre", "date_survenance", "date_declaration", "date_instruction", "date_saisie")] <-
  list("SIX", "deces", D("2025-06-15"), D("2025-06-20"), D("2025-06-25"), D("2025-06-21"))
b_inv$sinistres <- rbind(b_inv$sinistres, s_inv)
verifier_egal("A2 (§ 8.1, cas (i)) : RE004, rente d'invalidité sans id_membre, assuré AS0831 mort le 2025-06-15 : date_deces_connu de rentes_a_date() au 2025-06-15 et détection D07a de RE004",
              list(b_inv$rentes$id_membre[k_inv], b_inv$sinistres$id_assure[match(sin_inv, b_inv$sinistres$id_sinistre)],
                   d07a_deux_lectures(b_inv, a_inv, e_inv$plan$donnees, e_inv$plan$conventions)),
              list(NA_character_, "AS0831", list(date = c(RE004 = "2025-06-15"), detections = "RE004")))
# (c) cas (ii) hors D10 (f) : second_deces (2025-11-10) d'un dossier double_effet DD1 d'un second
# sinistre SI9 de l'assuré AS1, autre que celui de la rente de conjoint RC1 (SI1) ; ME1, de lien
# conjoint, rattaché à SI9. SI9 survient un jour avant SI1 pour ne pas être un doublon de contenu
# de SI1 (D01b, clé id_assure, nature_sinistre, date_survenance). Dans le catalogue v1, le cas (ii)
# hors D10 (f) n'est pas réalisable sans un tel second sinistre (rente_conjoint seule garantie
# d'état payeur conjoint_survivant ; avis d'actuary, m2).
b_c2 <- b_10f
s_c2 <- b_c2$sinistres[b_c2$sinistres$id_sinistre == "SI1", ]
s_c2[, c("id_sinistre", "date_survenance")] <- list("SI9", D("2020-05-09"))
b_c2$sinistres <- rbind(b_c2$sinistres, s_c2)
b_c2$dossiers$id_sinistre[b_c2$dossiers$id_dossier == "DD1"] <- "SI9"
b_c2$evenements$id_sinistre[b_c2$evenements$id_evenement == "EV30"] <- "SI9"
b_c2$famille$id_sinistre[b_c2$famille$id_membre == "ME1"] <- "SI9"
verifier_egal("A2 (§ 8.1, cas (ii)) : RC1 (ME1, lien conjoint, rattaché à SI9) et second_deces d'un dossier double_effet de SI9 au 2025-11-10 : date_deces_connu de RC1 au 2025-11-10 (en plus de RC7, cas (i), au 2025-06-01), détection D07a de RC1 (en plus de RC7)",
              d07a_deux_lectures(b_c2, A4, b4_declarations_mesure(), b4_conventions_mesure()),
              list(date = c(RC1 = "2025-11-10", RC7 = "2025-06-01"), detections = c("RC1", "RC7")))
# (d) configuration de D10 (f) (b_10f : DD1 du sinistre SI1 de RC1, ME1 rattaché à SI1) : RC7 seule
verifier_egal("A2 (§ 8.1, cas (ii)) : configuration de D10 (f) (dossier double_effet du même sinistre que RC1) : RC1 sans date_deces_connu ni détection D07a (comptée sous D10 (f) seul) ; RC7 seule, cas (i)",
              d07a_deux_lectures(b_10f, A4, b4_declarations_mesure(), b4_conventions_mesure()),
              list(date = c(RC7 = "2025-06-01"), detections = "RC7"))
# (e) id_membre sur une rente invalidite : hors domaine (refus de portée table) ; D07a sur les rentes
# non exécuté, postes de rente arrêtés
b_e2 <- e_inv$base
cod_e2 <- b_e2$garanties_souscrites$code_garantie[match(b_e2$dossiers$id_garantie_souscrite[match(b_e2$rentes$id_dossier, b_e2$dossiers$id_dossier)],
                                                       b_e2$garanties_souscrites$id_garantie_souscrite)]
k_e2 <- which(cod_e2 == "invalidite")[1L]
id_e2 <- b_e2$rentes$id_rente[k_e2]
b_e2$rentes$id_membre[k_e2] <- b_e2$rentes$id_membre[which(cod_e2 == "rente_conjoint")[1L]]
r_e2 <- calculer_provisions(b_e2, e_inv$plan, e_inv$tables)
rt_e2 <- r_e2$donnees$refus_tables
cn_e2 <- r_e2$donnees$controles_non_executes
verifier_egal("A2 (§ 8.1) : id_membre sur une rente invalidite : refus hors_domaine de portée table (rentes.id_membre, la rente), D07a rentes non exécuté (hors_domaine), postes de rente arrêtés (hors_domaine)",
              list(as.list(rt_e2[rt_e2$table == "rentes" & rt_e2$colonne %in% "id_membre", c("motif", "portee", "identifiants")]),
                   cn_e2$cause[cn_e2$code == "D07a" & cn_e2$table == "rentes"],
                   unlist(r_e2$provisions[r_e2$provisions$poste %in% c("rentes_en_service", "arrerages_echus"), c("motif_arret", "statut_calcul")],
                          use.names = FALSE)),
              list(list(motif = "hors_domaine", portee = "table", identifiants = id_e2), "hors_domaine",
                   c(rep("hors_domaine", 4L), rep("arrete", 4L))))
# (f) garde du prédicat de .cas_d07a() : la seule garantie d'état payeur conjoint_survivant du
# catalogue est rente_conjoint, seule qualité compatible de rente_conjoint conjoint_survivant
flux_cat <- catalogue_garanties()$flux
verifier_egal("A2 : garanties d'état payeur conjoint_survivant du catalogue = rente_conjoint ; .QUALITES_COMPATIBLES$rente_conjoint = conjoint_survivant",
              list(unique(flux_cat$code_garantie[vapply(strsplit(flux_cat$etat_payeur, ";", fixed = TRUE), function(x) "conjoint_survivant" %in% x, NA)]),
                   b2_ns$.QUALITES_COMPATIBLES$rente_conjoint),
              list("rente_conjoint", "conjoint_survivant"))

section("base construite construite-rentes-01 : poste de la rente d'éducation en service (#282, rang 5a ; spécification de B4, § B.6, § B.14, § B.15, § B.16)")
# Même vap_rente que la rente de conjoint, autre configuration (ADR 0005, point 3) : états payeurs
# de la fin de charge (enfant_a_charge, enfant_etudes, enfant_handicape), paliers d'âge de
# taux_rente (dimension age_min du dictionnaire), mortalite_handicape par sexe. Valeurs en dur du
# § B.14 (mesure R, deux chemins concordants à 10 décimales ; RE2 ouverte à 6 000 sur la base
# versionnée, sans effet : montant en vigueur au 2025-01-01, § B.22, M1072) et total du § B.15.
GAR_RENTES <- c("rente_conjoint", "rente_education")
r3e <- calc_r3(plan = plan_r3(garanties = GAR_RENTES))
cel_g <- function(r, garantie, poste) {
  p <- r$provisions[r$provisions$garantie == garantie & r$provisions$poste == poste & r$provisions$segmentation == "ensemble", , drop = FALSE]
  list(montant = p$montant, nombre = p$nombre_dossiers, statut = p$statut_resultat, calcul = p$statut_calcul)
}
dos_g <- function(r, garantie, poste, champ = "montant") {
  d <- r$dossiers[r$dossiers$garantie == garantie & r$dossiers$poste == poste, , drop = FALSE]
  stats::setNames(d[[champ]], d$id_dossier)
}
verifier_egal("§ B.14 et § B.15 (critère 1 de #282) : rente_education, rentes_en_service 863 930,2784785992 (DE1, DE4), arrerages_echus 6 363, total 870 293,2784785992, nombre_dossiers 2, jugement_expert",
              list(cel_g(r3e, "rente_education", "rentes_en_service"), cel_g(r3e, "rente_education", "arrerages_echus"),
                   cel_g(r3e, "rente_education", "total")),
              list(list(montant = 863930.27847859915, nombre = 2L, statut = "jugement_expert", calcul = "calcule"),
                   list(montant = 6363, nombre = 2L, statut = "jugement_expert", calcul = "calcule"),
                   list(montant = 870293.27847859915, nombre = 2L, statut = "jugement_expert", calcul = "calcule")), tolerance = TOL4)
verifier_egal("§ B.14 : dossiers DE1 (RE1 + RE2 : futurs 153 526,5377568868, échus 3 711,75, exact) et DE4 (RE3 sous D07c H à 0, RE4 : futurs 710 403,7407217124, échus 2 651,25, jugement_expert, code D07c)",
              list(dos_g(r3e, "rente_education", "rentes_en_service"), dos_g(r3e, "rente_education", "arrerages_echus"),
                   dos_g(r3e, "rente_education", "rentes_en_service", "statut_resultat"),
                   dos_g(r3e, "rente_education", "arrerages_echus", "statut_resultat"),
                   dos_g(r3e, "rente_education", "rentes_en_service", "hypotheses_defaut")),
              list(c(DE1 = 153526.5377568868, DE4 = 710403.74072171235), c(DE1 = 3711.75, DE4 = 2651.25),
                   c(DE1 = "exact", DE4 = "jugement_expert"), c(DE1 = "exact", DE4 = "jugement_expert"), c(DE1 = "", DE4 = "D07c")),
              tolerance = TOL4)
# critère 3 de #282 : rente_conjoint inchangée par la présence de rente_education au périmètre
sel_g <- function(df, garantie, cles = NULL) {
  x <- if (is.null(cles)) df[df$garantie == garantie, , drop = FALSE] else df[df$cle %in% cles, , drop = FALSE]
  rownames(x) <- NULL
  x
}
dc <- unique(r3$dossiers$id_dossier)
verifier("§ B.16, critère 3 de #282 : rente_conjoint identical() avec ou sans rente_education au périmètre (provisions, dossiers, échéanciers, indicateurs)",
         identical(sel_g(r3$provisions, "rente_conjoint"), sel_g(r3e$provisions, "rente_conjoint")) &&
           identical(sel_g(r3$dossiers, "rente_conjoint"), sel_g(r3e$dossiers, "rente_conjoint")) &&
           identical(sel_g(r3$echeanciers, NULL, dc), sel_g(r3e$echeanciers, NULL, dc)) &&
           identical(sel_g(r3$indicateurs, "rente_conjoint"), sel_g(r3e$indicateurs, "rente_conjoint")))
# Colonne `garantie` des échéanciers (spécification de B4, § B.25, erratum du § B.12, M1105 ;
# #293) : deux garanties aux mêmes postes ; la garantie d'une ligne est celle du dossier de sa
# clé au même poste (cle = id_dossier, unique dans la base) ; lignes triées par référentiel,
# garantie, poste, clé, date, type de flux ; 58 lignes de clé complète en double (deux tranches
# d'une rente à la même date, § B.4, point 10 ; mesuré, 2 832 lignes). Le tri sans `garantie`
# (celui d'avant #293) ne rend pas l'ordre restitué.
e3 <- r3e$echeanciers
d3 <- r3e$dossiers[match(paste(e3$referentiel, e3$poste, e3$cle), paste(r3e$dossiers$referentiel, r3e$dossiers$poste,
                                                                       r3e$dossiers$id_dossier)), , drop = FALSE]
k3 <- paste(e3$garantie, e3$referentiel, e3$poste, e3$cle, as.numeric(e3$date), e3$type_flux)
verifier_egal("échéanciers de R3 (#293) : garantie après cle ; garantie de chaque ligne = garantie du dossier de sa clé au poste ; deux garanties ; tri (référentiel, garantie, poste, clé, date, type de flux) ; 58 clés complètes en double ; tri sans garantie différent",
              list(names(e3)[1:3], identical(e3$garantie, d3$garantie), sort(unique(e3$garantie), method = "radix"),
                   identical(order(e3$referentiel, e3$garantie, e3$poste, e3$cle, as.numeric(e3$date), e3$type_flux,
                                   method = "radix"), seq_len(nrow(e3))),
                   nrow(e3), sum(duplicated(k3)),
                   identical(order(e3$referentiel, e3$poste, e3$cle, as.numeric(e3$date), e3$type_flux, method = "radix"),
                             seq_len(nrow(e3)))),
              list(c("cle", "garantie", "referentiel"), TRUE, GAR_RENTES, TRUE, 2832L, 58L, FALSE))
# noyau par rente (§ B.14, lignes de contrôle `%.15g`) : RE1 (études, palier 0,20 au 2030-04-20 :
# 6 300 x 0,20 / 0,15 = 8 400), RE2 (études jusqu'au 2032-09-01), RE3 (D07c H), RE4 (handicap,
# viagère sous mortalite_handicape)
cp_e <- canoniser_plan(plan_r3(garanties = GAR_RENTES))
v_e <- b2_ns$vue_a_date(b4_base_construite_rentes_01(), A4, cp_e$donnees, cp_e$conventions)
rt_e <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp_e$tables), tid4, b2_ns$.usages_exiges(b2_ns$.postes_plan(cp_e, cat4), cp_e, cat4))
noyau_e <- function(v = v_e) b2_ns$.rentes_calcul(v, cp_e, rt_e$tables, cat4, "rente_education", "rentes_en_service", "rentes_en_service", "arrerages_echus")
ne <- noyau_e()
ar_e <- ne$echeancier[ne$echeancier$type_flux == "rente_periodique" & !ne$echeancier$echu, , drop = FALSE]
verifier_egal("§ B.14 : RE1 à RE4, futurs (96 112,5394921258 ; 57 413,9982647610 ; 0 ; 710 403,7407217124) et échus (1 590,75 ; 2 121 ; 0 ; 2 651,25), statut exact (abaissé au dossier) ; RE3 codes D07c",
              list(stats::setNames(ne$rentes$valeur_futurs, ne$rentes$id_rente)[-3L], stats::setNames(ne$rentes$valeur_echus, ne$rentes$id_rente)[-3L],
                   ne$rentes$statut, ne$rentes$codes_futurs),
              list(c(RE1 = 96112.5394921258, RE2 = 57413.9982647610, RE4 = 710403.74072171235),
                   c(RE1 = 1590.75, RE2 = 2121, RE4 = 2651.25), rep("exact", 4L), c("", "", "D07c", "")), tolerance = TOL4)
# zéros exacts par construction (somme vide : RE3 sans ligne d'échéancier sous D07c)
verifier_egal("§ B.14 : RE3 (D07c) : futurs et échus nuls exacts",
              list(stats::setNames(ne$rentes$valeur_futurs, ne$rentes$id_rente)[3L], stats::setNames(ne$rentes$valeur_echus, ne$rentes$id_rente)[3L]),
              list(c(RE3 = 0), c(RE3 = 0)))
le <- function(id, date) {
  x <- ar_e[ar_e$id_rente == id & ar_e$date == D(date), , drop = FALSE]
  list(x$etat, x$flux, x$probabilite, x$actualisation)
}
verifier_egal("§ B.14 : lignes futures (RE1 51 jusqu'au 2038-06-30, RE2 27 jusqu'au 2032-09-30, RE4 341 jusqu'au 2111-03-31) ; RE1 au 2030-06-30 : enfant_a_charge 551,7802763025 (avril) et enfant_etudes 1 471,41407014 (mai, juin) ; RE4 au 2111-03-31",
              list(c(table(ar_e$id_rente)), unname(as.character(as.Date(tapply(as.numeric(ar_e$date), ar_e$id_rente, max)))),
                   le("RE1", "2030-06-30"), le("RE4", "2111-03-31")),
              list(c(RE1 = 51L, RE2 = 27L, RE4 = 341L), c("2038-06-30", "2032-09-30", "2111-03-31"),
                   list(c("enfant_a_charge", "enfant_etudes"), c(551.7802763025, 1471.41407014), c(1, 1), rep(0.945680704530498, 2L)),
                   list("enfant_handicape", 4117.90377459226, 0.012740007793302, 0.346810316439212)), tolerance = 1e-12)
verifier_egal("§ B.6 : états payeurs des échéanciers restitués de rente_education (RE1 et RE2 : charge puis études ; RE4 : handicap)",
              sort(unique(r3e$echeanciers$etat[r3e$echeanciers$cle %in% c("DE1", "DE4")]), method = "radix"),
              c("enfant_a_charge", "enfant_etudes", "enfant_handicape"))
b_al <- b4_base_construite_rentes_01()
b_al$famille$situation[b_al$famille$id_membre == "ME2"] <- "autre"
v_al <- b2_ns$vue_a_date(b_al, A4, cp_e$donnees, cp_e$conventions)
ne_al <- noyau_e(v_al)
al <- ne_al$echeancier[ne_al$echeancier$id_rente == "RE1" & ne_al$echeancier$type_flux == "rente_periodique" & !ne_al$echeancier$echu, ]
verifier_egal("§ B.14 : RE1, variante « âge limite » (situation autre) : fin au 2030-04-20, futurs 28 072,3200636436, échus 1 590,75, 18 termes (dernier 2030-06-30)",
              list(ne_al$rentes$valeur_futurs[ne_al$rentes$id_rente == "RE1"], ne_al$rentes$valeur_echus[ne_al$rentes$id_rente == "RE1"],
                   nrow(al), max(al$date)),
              list(28072.3200636436, 1590.75, 18L, D("2030-06-30")), tolerance = TOL4)
verifier_egal("§ B.8 : indicateurs de rente_education : tarif_vie de GS3 (0,0125), A132_1 aux deux dates ; aucune ligne hors axes ni palier_non_enregistre",
              r3e$indicateurs$regle[r3e$indicateurs$garantie == "rente_education" & r3e$indicateurs$poste != "tardifs"],
              c("tarif_vie", "A132_1", "A132_1"))
verifier_egal("§ B.2 : tables retenues mortalite_handicape/F et /M de rente_education (rentes_fictive_b4_f, rentes_fictive_b4_m), en plus des tables de la rente de conjoint ; serie_tme par garantie",
              as.list(r3e$fiche$parametres_retenus$tables[, c("usage", "garantie", "identifiant")]),
              list(usage = c("mortalite_conjoint_cs/F", "mortalite_conjoint_cs/M", "mortalite_handicape/F", "mortalite_handicape/M", "remariage",
                             "serie_tme", "serie_tme"),
                   garantie = c(rep("rente_conjoint", 2L), rep("rente_education", 2L), "rente_conjoint", "rente_conjoint", "rente_education"),
                   identifiant = c(rep(c("rentes_fictive_b4_f", "rentes_fictive_b4_m"), 2L), "aucun", "tme_fictive_b4", "tme_fictive_b4")))

# § B.6, paliers (QB5) : un événement de montant d'effet antérieur au palier de l'arrêté (EV14 de
# RE1 au 2024-01-01, à 11 ans : palier 0-11 ; 13 ans à l'arrêté : palier 12-17) donne une ligne
# palier_non_enregistre (valeurs écrites à la main : taux 0,10 et 0,15)
b_pn <- b4_base_construite_rentes_01()
k_pn <- b_pn$evenements$id_evenement == "EV14"
b_pn$evenements[k_pn, c("date_effet", "date_saisie")] <- list(D("2024-01-01"), D("2024-01-01"))
r_pn <- calc_r3(base = b_pn, plan = plan_r3(garanties = GAR_RENTES))
verifier_egal("§ B.6 : palier_non_enregistre (EV14 de RE1 au 2024-01-01) : valeur_regle 0,10, valeur_retenue 0,15, signal, détail du dossier, de la rente et des deux paliers",
              as.list(r_pn$indicateurs[r_pn$indicateurs$regle == "palier_non_enregistre", c("poste", "garantie", "valeur_regle", "valeur_retenue", "depassement", "detail")]),
              list(poste = "rentes_en_service", garantie = "rente_education", valeur_regle = 0.1, valeur_retenue = 0.15, depassement = TRUE,
                   detail = "id_dossier=DE1;id_rente=RE1;palier_evenement=0-11;palier_arrete=12-17"))
# âge sans palier (§ B.6) : dernier palier de GS3 borné à 25 ans ; RE4 (handicap, viagère) a des
# mois de probabilité positive au-delà : parametre_non_determine ; RE4 en situation autre (vide), les
# mois dus de RE1 et RE2 finissent avant 26 ans : DE1 inchangé
pal25 <- function(b) {
  k <- b$parametres$id_garantie_souscrite == "GS3" & b$parametres$parametre == "taux_rente" & b$parametres$age_min %in% 18L
  b$parametres$age_max[k] <- 25L
  b
}
b_25 <- pal25(b4_base_construite_rentes_01())
b_25b <- b_25
b_25b$famille$situation[b_25b$famille$id_membre == "ME8"] <- "autre"
r_25 <- calc_r3(base = b_25, plan = plan_r3(garanties = GAR_RENTES))
r_25b <- calc_r3(base = b_25b, plan = plan_r3(garanties = GAR_RENTES))
arret_g <- function(r, garantie) {
  r$provisions$motif_arret[r$provisions$garantie == garantie & r$provisions$poste %in% c("rentes_en_service", "arrerages_echus")]
}
verifier_egal("§ B.6 : âge sans palier sur un mois de probabilité positive (RE4 au-delà de 25 ans) : les deux postes arrêtés parametre_non_determine ; sans RE4 handicapée, DE1 inchangé (153 526,5377568868 et 3 711,75)",
              list(arret_g(r_25, "rente_education"), dos_g(r_25b, "rente_education", "rentes_en_service")[["DE1"]],
                   dos_g(r_25b, "rente_education", "arrerages_echus")[["DE1"]]),
              list(rep("parametre_non_determine", 2L), 153526.5377568868, 3711.75), tolerance = TOL4)
verifier_egal("§ B.6 : .taux_palier() : palier couvrant, âge sans palier (NA), âge manquant (NA), paliers de valeurs distinctes (ambigu)",
              b2_ns$.taux_palier(data.frame(age_min = c(0, 12, 15), age_max = c(11, 17, 20), valeur = c(0.1, 0.15, 0.18)),
                                 c(5L, 13L, 16L, 30L, NA)),
              list(valeur = c(0.1, 0.15, NA, NA, NA), ambigu = c(FALSE, FALSE, TRUE, FALSE, FALSE),
                   palier = c("0-11", "12-17", NA, NA, NA)))
# âge d'enfant inconnu (D03a `regle`) : avant #100, famille_non_determinee des deux postes ;
# depuis #100 (spécification de B4b, § 2.1), mélange sous loi_age_enfant, section #100 plus bas ;
# sans hypothèse D03a `regle` du poste ou de `tous` (D03a de comptes_sociaux déclarée pour
# sinistres_declares_non_regles seulement), l'arrêt famille_non_determinee reste (rente_conjoint
# aussi arrêtée : RC5, conjoint ME9 sans date de naissance, lit la même hypothèse)
b_na <- b4_base_construite_rentes_01()
b_na$famille$date_naissance[b_na$famille$id_membre == "ME2"] <- NA
d_autre <- b4_declarations_rentes()
d_autre$hypotheses[[1L]]$poste <- "sinistres_declares_non_regles"
r_na <- calc_r3(base = b_na, plan = plan_r3(decl = d_autre, garanties = GAR_RENTES))
verifier_egal("§ B.6 (#100) : enfant sans date de naissance (ME2), D03a `regle` déclarée pour un autre poste seulement : rentes_en_service et arrerages_echus de rente_education arrêtés famille_non_determinee",
              arret_g(r_na, "rente_education"), rep("famille_non_determinee", 2L))
# plan (§ B.2) : poursuite_etudes exigé pour le poste vap_rente d'une garantie dont le flux lit
# age_limite_etudes (plan_incomplet), liste fermée (plan_invalide) ; mortalite_handicape exigée,
# sans absence admise (QB7) ; ecart_age_conjoint exigé sous D03a `regle` (M1078)
sans_pe <- plan_r3(garanties = GAR_RENTES)
sans_pe$postes$rente_education$rentes_en_service$parametres$poursuite_etudes <- NULL
pe_loi <- plan_r3(garanties = GAR_RENTES)
pe_loi$postes$rente_education$rentes_en_service$parametres$poursuite_etudes <- "loi"
sans_mh <- plan_r3(garanties = GAR_RENTES)
sans_mh$tables$mortalite_handicape <- NULL
mh_aucun <- plan_r3(garanties = GAR_RENTES)
mh_aucun$tables$mortalite_handicape <- "aucun"
sans_ec <- plan_r3(garanties = GAR_RENTES)
sans_ec$postes$rente_education$rentes_en_service$parametres$ecart_age_conjoint <- NULL
verifier_egal("§ B.2 : poursuite_etudes absent (plan_incomplet) ou hors liste (plan_invalide) ; mortalite_handicape absente (plan_incomplet) ou déclarée aucun (plan_invalide) ; ecart_age_conjoint absent sous D03a regle (plan_incomplet)",
              lapply(list(sans_pe, pe_loi, sans_mh, mh_aucun, sans_ec), function(p) motif4(canoniser_plan(p))),
              list("plan_incomplet", "plan_invalide", "plan_incomplet", "plan_invalide", "plan_incomplet"))

# réserve m1 de l'audit du rang 4b : ligne taux_rente de GS2 exclue pour engagement : les deux postes
# de rente_conjoint arrêtés parametre_non_determine, sur le plus petit dossier de GS2 (DC1)
v_m1 <- b2_ns$vue_a_date(b4_base_construite_rentes_01(), A4, plan_r3()$donnees, plan_r3()$conventions)
b_m1 <- b4_base_construite_rentes_01()
v_m1$exclu$engagement$parametres[which(v_m1$retenu$parametres & b_m1$parametres$parametre == "taux_rente" &
                                         b_m1$parametres$id_garantie_souscrite == "GS2")] <- TRUE
m1 <- lapply(c("rentes_en_service", "arrerages_echus"), function(po) {
  x <- b2_ns$calculer_engagement(v_m1, cp4, rt4$tables, cat4, "rente_conjoint", po)
  list(x$cellules$motif_arret, attr(x$cellules, "identifiant_arret"))
})
verifier_egal("§ B.3 (M1080), branche exclu de taux_rente : ligne de GS2 exclue pour engagement : rentes_en_service et arrerages_echus arrêtés parametre_non_determine (DC1)",
              m1, rep(list(list("parametre_non_determine", "DC1")), 2L))

section("rente d'éducation, reprise du rang 5a (#282 ; décisions Q1 (a) et M2 (a) du mainteneur du 3 décembre 2026 ; M1, m2 à m4 de l'audit)")
# Variantes de construite-rentes-01 lues par l'adaptateur (.rentes_calcul(), même plan que la
# section précédente, deux garanties) ; valeurs écrites à la main quand elles se calculent, sinon
# identical() entre variantes.
vue_b <- function(b, plan = cp_e) b2_ns$vue_a_date(b, A4, plan$donnees, plan$conventions)
noyau_b <- function(b, v = vue_b(b, plan), tables = rt_e$tables, plan = cp_e) {
  b2_ns$.rentes_calcul(v, plan, tables, cat4, "rente_education", "rentes_en_service", "rentes_en_service", "arrerages_echus")
}
# issue de .rentes_calcul() : arrêt (motif, dossier), refus de lecture différé (motif), ou valeurs par rente
issue_b <- function(x) {
  if (!is.na(x$arret)) return(c(x$arret, x$identifiant))
  if (!is.null(x$refus)) return(tryCatch(x$refus(), refus_provie = function(e) e$motif))
  x$rentes[, c("id_rente", "valeur_futurs", "valeur_echus", "codes_futurs")]
}
sans_paiement <- function(b, id) { b$prestations <- b$prestations[!(b$prestations$id_rente %in% id), , drop = FALSE]; b }
avec_dh <- function(b, d) { b$extraction$debut_historique <- D(d); b }
situ <- function(b, m, s) { b$famille$situation[b$famille$id_membre == m] <- s; b }
sans_dossier <- function(b, d) {
  for (t in c("dossiers", "rentes", "evenements", "prestations")) b[[t]] <- b[[t]][!(b[[t]]$id_dossier %in% d), , drop = FALSE]
  b
}
k_gs3 <- function(b, p, age_min = NULL) {
  which(b$parametres$id_garantie_souscrite == "GS3" & b$parametres$parametre == p & (is.null(age_min) | b$parametres$age_min %in% age_min))
}
b0 <- b4_base_construite_rentes_01()
ref_rentes <- issue_b(noyau_b(b0))

# Q1 (a) : sans paiement visible, premier mois non payé de p_m >= max(date_ouverture,
# debut_historique). RE2 (ouverte le 2020-06-01) sans paiement, historique ouvert le 2025-01-01 :
# quatre termes trimestriels de 2 100 (8 400 / 4, EV16 du 2025-01-01) + 1 % = 8 484 ; historique
# antérieur à l'ouverture (2016-01-01, 2020-01-01) : mêmes valeurs (type RR0020 de R1, inchangé)
q1_dh <- issue_b(noyau_b(avec_dh(sans_paiement(b0, "RE2"), "2025-01-01")))
q1_16 <- issue_b(noyau_b(sans_paiement(b0, "RE2")))
q1_20 <- issue_b(noyau_b(avec_dh(sans_paiement(b0, "RE2"), "2020-01-01")))
verifier_egal("Q1 (a) : RE2 ouverte avant debut_historique (2025-01-01), sans paiement, en service : échus depuis debut_historique, 8 484 ; futurs et autres rentes inchangés",
              list(q1_dh$valeur_echus[q1_dh$id_rente == "RE2"], q1_dh$valeur_futurs, q1_dh$valeur_echus[q1_dh$id_rente != "RE2"]),
              list(8484, ref_rentes$valeur_futurs, ref_rentes$valeur_echus[ref_rentes$id_rente != "RE2"]), tolerance = TOL4)
verifier("Q1 (a) : RE2 ouverte dans la fenêtre d'historique, sans paiement : identical() sous debut_historique 2016-01-01 et 2020-01-01, échus au-delà de ceux de debut_historique 2025-01-01",
         identical(q1_16, q1_20) && q1_16$valeur_echus[q1_16$id_rente == "RE2"] > 8484)
# RE3 (fin de charge au 2024-11-30) sans paiement, RE4 vide (ME8 en situation autre, 25 ans) :
# historique ouvert le 2025-01-01, après la fin de RE3 : unité DE4 à 0 dans les deux postes ;
# historique au 2016-01-01 : échus de RE3 depuis l'ouverture
ce_b <- function(b, po) {
  x <- b2_ns$calculer_engagement(vue_b(b), cp_e, rt_e$tables, cat4, "rente_education", po)
  stats::setNames(x$dossiers$montant, x$dossiers$id_dossier)
}
b_q1 <- situ(sans_paiement(b0, "RE3"), "ME8", "autre")
verifier_egal("Q1 (a) : RE3 finie avant debut_historique (2025-01-01), sans paiement : unité DE4 à 0 (arrerages_echus et rentes_en_service) ; sous debut_historique 2016-01-01, échus de DE4 positifs",
              list(ce_b(avec_dh(b_q1, "2025-01-01"), "arrerages_echus")[["DE4"]], ce_b(avec_dh(b_q1, "2025-01-01"), "rentes_en_service")[["DE4"]],
                   ce_b(b_q1, "arrerages_echus")[["DE4"]] > 0),
              list(0, 0, TRUE))
# debut_historique inconnu (colonne obligatoire, refusée par le bilan : branche atteinte par la
# vue seulement) : une rente sans paiement visible arrête (parametre_non_determine)
v_dh <- vue_b(sans_paiement(b0, "RE2"))
v_dh$ctx$base$extraction$debut_historique <- as.Date(NA)
verifier_egal("Q1 (a) : debut_historique inconnu, rente sans paiement visible (RE2) : parametre_non_determine (DE1) ; avec ses paiements, aucun arrêt",
              list(issue_b(noyau_b(NULL, v = v_dh)), {
                v_dh2 <- vue_b(b0)
                v_dh2$ctx$base$extraction$debut_historique <- as.Date(NA)
                identical(issue_b(noyau_b(NULL, v = v_dh2)), ref_rentes)
              }),
              list(c("parametre_non_determine", "DE1"), TRUE))
# couples R1 et R2 (§ B.15 ; Q1 (a) sur R2 : 13 dossiers, une ligne palier_non_enregistre)
r2v <- calculer_couple(entrees_couple(match("R2", COUPLES_REFERENCE$couple)))
p2 <- r2v$provisions[r2v$provisions$garantie == "rente_education" & r2v$provisions$segmentation == "ensemble", , drop = FALSE]
i2 <- r2v$indicateurs[r2v$indicateurs$garantie == "rente_education" & r2v$indicateurs$regle == "palier_non_enregistre", , drop = FALSE]
verifier_egal("§ B.15, Q1 (a) : couple R2, rente_education : arrerages_echus 4 862,3584125, total 246 934,8291844829 avant #316, 491 503,5120922986 depuis (rentes à constituer : 244 568,6829078157), 556 337,1379006626 depuis #328 (tardifs : 64 833,6258083641), 13 dossiers avant #316, 15 depuis (DR0014, DR0015 ; tardifs : 0) ; une ligne palier_non_enregistre (DR0092, RR0102)",
              list(p2$montant[p2$poste == "arrerages_echus"], p2$montant[p2$poste == "total"], p2$montant[p2$poste == "tardifs"],
                   p2$nombre_dossiers[p2$poste == "total"], i2$detail),
              list(4862.3584125, 556337.1379006626, 64833.6258083641, 15L,
                   "id_dossier=DR0092;id_rente=RR0102;palier_evenement=0-11;palier_arrete=12-17"),
              tolerance = 1e-10)
e1 <- entrees_couple(match("R1", COUPLES_REFERENCE$couple))
cp1 <- canoniser_plan(e1$plan)
rt1 <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp1$tables), e1$tables, b2_ns$.usages_exiges(b2_ns$.postes_plan(cp1, cat4), cp1, cat4))
x1 <- b2_ns$.rentes_calcul(b2_ns$vue_a_date(e1$base, cp1$arrete, cp1$donnees, cp1$conventions), cp1, rt1$tables, cat4, "rente_education",
                           "rentes_en_service", "rentes_en_service", "arrerages_echus")
# avant #100 : arrêt famille_non_determinee (DR0010, MR0008 sans date de naissance) ; depuis #100,
# calculée (section #100 plus bas)
verifier_egal("§ B.6, § B.15 (#100) : couple R1, rente_education calculée (DR0010, enfant sans date de naissance, D03a `regle`, mélange sous loi_age_enfant)",
              list(x1$arret, x1$identifiant), list(NA_character_, NA_character_))
# #332, rang 2a de B5f (spécification de B5f, § 3.3) : passage de la demande du second moment par
# .rentes_calcul() ; couple R1, rente_education : sans la demande, sortie identical() à celle de
# l'appel sans l'argument (x1) ; avec la demande, colonne moment2_futurs après valeur_echus, reste
# identical(). Mélange D03a de RR0012 (DR0010, enfant MR0008 sans date de naissance) : sous une loi
# à deux âges (3 : 0,25 ; 7 : 0,75 ; sans censure, borne 10), E[V²] = 0,25 E[V_3²] + 0,75 E[V_7²],
# chaque E[V_a²] lu sous la loi dégénérée en a ; chaque alternative est en service certain
# (variance 0, règle du § 3.2), la variance du mélange est la dispersion des âges imputés,
# 0,25 x 0,75 x (E[V_3] - E[V_7])²
avec_loi_m2 <- function(x, loi) {
  if (is.list(x)) for (nm in names(x)) x[[nm]] <- if (identical(nm, "loi_age_enfant")) loi else avec_loi_m2(x[[nm]], loi)
  x
}
rc_m2 <- function(plan, sm = TRUE) {
  cp <- canoniser_plan(plan)
  rt <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp$tables), e1$tables, b2_ns$.usages_exiges(b2_ns$.postes_plan(cp, cat4), cp, cat4))
  b2_ns$.rentes_calcul(b2_ns$vue_a_date(e1$base, cp$arrete, cp$donnees, cp$conventions), cp, rt$tables, cat4, "rente_education",
                       "rentes_en_service", "rentes_en_service", "arrerages_echus", second_moment = sm)
}
x1_m2 <- rc_m2(e1$plan)
verifier_egal("#332 (§ 3.3) : .rentes_calcul(), couple R1, rente_education : second_moment = FALSE identical() à l'appel sans l'argument ; sous la demande, colonne moment2_futurs après valeur_echus, rentes (hors colonne) et autres éléments identical()",
              list(identical(rc_m2(e1$plan, FALSE), x1),
                   names(x1_m2$rentes)[1:5],
                   identical(x1_m2$rentes[names(x1_m2$rentes) != "moment2_futurs"], x1$rentes),
                   identical(x1_m2[names(x1_m2) != "rentes"], x1[names(x1) != "rentes"])),
              list(TRUE, c("id_rente", "cle", "valeur_futurs", "valeur_echus", "moment2_futurs"), TRUE, TRUE))
m2_loi <- lapply(list(list(age = c(3L, 7L), probabilite = c(0.25, 0.75)), list(age = 3L, probabilite = 1), list(age = 7L, probabilite = 1)),
                 function(l) { x <- rc_m2(avec_loi_m2(e1$plan, l))$rentes; x[x$id_rente == "RR0012", c("valeur_futurs", "moment2_futurs")] })
verifier_egal("#332 (§ 3.3) : mélange D03a de RR0012 sous la loi (3 : 0,25 ; 7 : 0,75) : E[V²] = 0,25 E[V_3²] + 0,75 E[V_7²] (lois dégénérées), à 1e-14 relatif",
              m2_loi[[1L]]$moment2_futurs, 0.25 * m2_loi[[2L]]$moment2_futurs + 0.75 * m2_loi[[3L]]$moment2_futurs, tolerance = 1e-14)
verifier_egal("#332 (§ 3.2, § 3.3) : variance de chaque alternative 0 (service certain) ; variance du mélange 0,25 x 0,75 x (E[V_3] - E[V_7])² (dispersion des âges imputés)",
              b2_ns$.variance_rente(m2_loi[[1L]]$moment2_futurs, m2_loi[[1L]]$valeur_futurs),
              0.25 * 0.75 * (m2_loi[[2L]]$valeur_futurs - m2_loi[[3L]]$valeur_futurs)^2, tolerance = 1e-10)
# zéros exacts par construction (.variance_rente() affecte 0 sous son seuil relatif)
verifier_egal("#332 (§ 3.2) : variance de chaque alternative 0 exacte (service certain)",
              b2_ns$.variance_rente(c(m2_loi[[2L]]$moment2_futurs, m2_loi[[3L]]$moment2_futurs),
                                    c(m2_loi[[2L]]$valeur_futurs, m2_loi[[3L]]$valeur_futurs)), c(0, 0))
# Garde, P7 (tardifs des rentes, .cout_moyen_rentes() : poids = 1 écrit en dur dans les lignes
# transmises) : appels de .rentes_calcul() du couple R1 relevés par trace() (lignes portant la
# colonne `decalage`, propre à P7), rejoués avec la demande : admis, sortie hors colonne identical()
appels_p7 <- new.env()
appels_p7$l <- list()
# (environnement de relevé inséré dans le traceur par bquote() : le traceur s'évalue dans le cadre
# de .rentes_calcul() ; untrace() garanti par tryCatch(finally =))
suppressMessages(trace(".rentes_calcul", where = b2_ns, print = FALSE, tracer = bquote(
  if (!is.null(constituer) && "decalage" %in% names(constituer$rentes)) {
    assign("l", c(get("l", envir = .(appels_p7)), list(mget(c("vue", "plan", "tables", "catalogue", "garantie", "poste", "p_rente",
                                                              "p_echus", "constituer"), envir = environment()))), envir = .(appels_p7))
  })))
r1_p7 <- tryCatch(calculer_couple(e1), finally = suppressMessages(untrace(".rentes_calcul", where = b2_ns)))
p7_m2 <- vapply(appels_p7$l, function(x) {
  y1 <- do.call(b2_ns$.rentes_calcul, c(x, list(second_moment = TRUE)))
  y0 <- do.call(b2_ns$.rentes_calcul, x)
  all(x$constituer$rentes$poids == 1) && identical(y1$rentes[names(y1$rentes) != "moment2_futurs"], y0$rentes) &&
    !anyNA(y1$rentes$moment2_futurs)
}, NA)
verifier_egal("#332, garde : P7 du couple R1 (poids 1 écrits en dur) : appels relevés, demande admise, sortie hors colonne identical()",
              list(length(p7_m2) > 0L, all(p7_m2)), list(TRUE, TRUE))
# #332, rang 2b (spécification de B5f, § 3.4 ; recoupement M4 d'actuary, 19/12/2026 : E[V]
# 93 420,657185, variance 108 865 890,331390) : RR0012 de R1 transposée à t_u de l'unité 2025 de
# rente_education (P7), mélange D03a : E[V] et variance (.variance_rente()) ; les six autres rentes de
# la fenêtre en service certain : variance 0 exactement ; unité 2025 : cout_moyen_variance_processus
# - n_u x cout_moyen_variance_estimation (= v̄) = variance de RR0012 / 7
rr12_p7 <- local({
  x <- Filter(function(x) x$garantie == "rente_education" && "RR0012" %in% x$constituer$rentes$id_rente, appels_p7$l)
  y <- do.call(b2_ns$.rentes_calcul, c(x[[1L]], list(second_moment = TRUE)))$rentes
  list(n = length(x), id = y$id_rente, esperance = y$valeur_futurs[y$id_rente == "RR0012"],
       variance = b2_ns$.variance_rente(y$moment2_futurs, y$valeur_futurs))
})
sv_p7 <- r1_p7$survenances[r1_p7$survenances$garantie == "rente_education" & r1_p7$survenances$poste == "tardifs" &
                             r1_p7$survenances$survenance == "2025", ]
verifier_egal("#332, § 3.4 (M4) : R1, P7, rente_education 2025 : un appel ; RR0012 E[V] 93 420,65718532036 et variance 108 865 890,33139 (mélange D03a ; M4 d'actuary : 93 420,657185 et 108 865 890,331390), six autres rentes de variance 0 ; v̄ de l'unité (n_u = 7) = variance de RR0012 / 7 (1e-10)",
              list(rr12_p7$n, rr12_p7$esperance, rr12_p7$variance[rr12_p7$id == "RR0012"], all(rr12_p7$variance[rr12_p7$id != "RR0012"] == 0),
                   sum(rr12_p7$id != "RR0012"), sv_p7$cout_moyen_rentes_fenetre,
                   sv_p7$cout_moyen_variance_processus - sv_p7$cout_moyen_rentes_fenetre * sv_p7$cout_moyen_variance_estimation),
              list(1L, 93420.65718532036, 108865890.33139, TRUE, 6L, 7L, 108865890.33139 / 7), tolerance = 1e-10)
# Q2 (réponse d'actuary) : loi D03a dégénérée à la limite admise du plan (somme 1 ± 0,99e-12, sous
# .TOLERANCE_LOI_ENFANT = 1e-12), RR0012 (E[V] de l'ordre de 1e5) : variance p (1 - p) E[V_3]², au
# plus 0,99e-12 E[V²] en valeur absolue, mise à 0 par .variance_rente(), sans erreur
var_lim <- vapply(c(1 + 0.99e-12, 1 - 0.99e-12), function(p) {
  x <- rc_m2(avec_loi_m2(e1$plan, list(age = 3L, probabilite = p)))$rentes
  b2_ns$.variance_rente(x$moment2_futurs[x$id_rente == "RR0012"], x$valeur_futurs[x$id_rente == "RR0012"])
}, 0)
verifier_egal("#332 : loi D03a dégénérée de somme 1 + 0,99e-12 et 1 - 0,99e-12 (limite du plan) : variance de RR0012 mise à 0 par .variance_rente(), sans erreur",
              var_lim, c(0, 0), tolerance = 0)
verifier_egal("#332 : argument second_moment de .rentes_calcul() : NA : erreur interne qui nomme l'argument",
              tryCatch({ rc_m2(e1$plan, NA); "aucune erreur" }, error = function(e)
                startsWith(conditionMessage(e), "erreur interne de provie : .rentes_calcul() : `second_moment`")),
              TRUE)

# M2 (a) : situation manquante lue « autre » partout (dictionnaire, D07 (c)) ; ME2 (DE1) : mêmes
# provisions, dossiers, échéanciers et indicateurs qu'en situation autre (DE1 : 85 486,3183284045
# + 3 711,75)
sel_e <- function(df) { x <- df[df$garantie %in% "rente_education", , drop = FALSE]; rownames(x) <- NULL; x }
r_sn <- calc_r3(base = situ(b0, "ME2", NA), plan = plan_r3(garanties = GAR_RENTES))
r_sa <- calc_r3(base = situ(b0, "ME2", "autre"), plan = plan_r3(garanties = GAR_RENTES))
verifier("M2 (a) : ME2 de situation manquante : rente_education identical() à la variante en situation autre (provisions, dossiers, échéanciers de DE1, indicateurs)",
         identical(sel_e(r_sn$provisions), sel_e(r_sa$provisions)) && identical(sel_e(r_sn$dossiers), sel_e(r_sa$dossiers)) &&
           identical(r_sn$echeanciers[r_sn$echeanciers$cle == "DE1", ], r_sa$echeanciers[r_sa$echeanciers$cle == "DE1", ]) &&
           identical(sel_e(r_sn$indicateurs), sel_e(r_sa$indicateurs)))
verifier_egal("M2 (a) : DE1 en situation autre de ME2 (RE1 à age_limite) : futurs 85 486,3183284045, échus 3 711,75",
              list(dos_g(r_sa, "rente_education", "rentes_en_service")[["DE1"]], dos_g(r_sa, "rente_education", "arrerages_echus")[["DE1"]]),
              list(85486.3183284045, 3711.75), tolerance = TOL4)
# ME7 (RE3) de situation manquante sous prolongation_handicap vraie : D07 (c) détecte RE3 et
# l'adaptateur l'éteint à F1 (unité à 0, code D07c), comme en situation autre
b_7 <- situ(b0, "ME7", NA)
cb_7 <- controler_base(b_7, A4, cp_e$donnees, cp_e$conventions)
verifier_egal("M2 (a) : ME7 de situation manquante, prolongation_handicap vraie : D07c détecte RE3 ; rentes identical() à la base (RE3 à 0, code D07c)",
              list(cb_7$controles$identifiants[cb_7$controles$code == "D07c"], identical(issue_b(noyau_b(b_7)), ref_rentes),
                   ref_rentes$valeur_futurs[ref_rentes$id_rente == "RE3"], ref_rentes$codes_futurs[ref_rentes$id_rente == "RE3"]),
              list("RE3", TRUE, 0, "D07c"))
# prolongation_handicap manquante (obligatoire, refusée par le bilan : branche atteinte par la vue
# seulement) : arrêt pour un enfant handicapé (ME8, DE4) ; sans enfant handicapé, aucun arrêt
ph_na <- function(b) {
  v <- vue_b(b)
  v$ctx$base$garanties_souscrites$prolongation_handicap[v$ctx$base$garanties_souscrites$id_garantie_souscrite == "GS3"] <- NA
  issue_b(noyau_b(NULL, v = v))
}
r_ph <- ph_na(situ(b0, "ME8", "autre"))
verifier_egal("M2 (a) : prolongation_handicap manquante : parametre_non_determine (DE4) avec ME8 handicapé ; ME8 en situation autre : aucun arrêt, RE4 vide",
              list(ph_na(b0), r_ph$valeur_futurs[r_ph$id_rente == "RE4"], r_ph$valeur_futurs[r_ph$id_rente != "RE4"]),
              list(c("parametre_non_determine", "DE4"), 0, ref_rentes$valeur_futurs[ref_rentes$id_rente != "RE4"]))
# situation manquante (lue « autre ») sous prolongation_handicap manquante : la garde n'arrête que
# pour un enfant handicapé (ME8 de situation NA : aucun arrêt, identical() à ME8 en situation autre)
verifier("M2 (a) : prolongation_handicap manquante, ME8 de situation manquante : aucun arrêt, identical() à ME8 en situation autre",
         identical(ph_na(situ(b0, "ME8", NA)), r_ph))

# age_limite_etudes exclu pour engagement (ligne de GS3 exclue dans la vue ; un doublon est refusé
# par le bilan, chevauchement) : arrêt pour un enfant en études (ME2, ME3 : DE1) ; ME2 et ME3 en
# situation autre : aucun arrêt, rentes identical() à la même variante sans exclusion
etudes_exclu <- function(b) {
  v <- vue_b(b)
  v$exclu$engagement$parametres[which(v$retenu$parametres & b$parametres$parametre == "age_limite_etudes" &
                                        b$parametres$id_garantie_souscrite == "GS3")] <- TRUE
  issue_b(noyau_b(NULL, v = v))
}
b_aut <- situ(situ(b0, "ME2", "autre"), "ME3", "autre")
verifier_egal("M2 (a) : age_limite_etudes exclu : parametre_non_determine (DE1) pour des enfants en études ; enfants en situation autre : aucun arrêt, identical() sans exclusion",
              list(etudes_exclu(b0), identical(etudes_exclu(b_aut), issue_b(noyau_b(b_aut)))),
              list(c("parametre_non_determine", "DE1"), TRUE))

# M1 : taux de palier nul à la date d'effet. Palier 0-11 à 0, EV14 de RE1 au 2022-01-01 (9 ans),
# 13 ans à l'arrêté (palier 12-17, autre que celui de la date d'effet) : âge sans palier,
# parametre_non_determine ; ME2 née le 2016-04-20, situation autre, age_limite 12 (fin au
# 2028-04-20) : tous les mois dans le palier de la date d'effet (EV14, 2025-01-01, 8 ans), montant
# de l'événement (6 300 ; terme du 2025-12-31 : 1 575 + 1 % = 1 590,75), sans arrêt
b_m1a <- b0
b_m1a$parametres$valeur[k_gs3(b_m1a, "taux_rente", 0L)] <- 0
k14 <- b_m1a$evenements$id_evenement == "EV14"
b_m1a$evenements[k14, c("date_effet", "date_saisie")] <- list(D("2022-01-01"), D("2022-01-01"))
b_m1b <- situ(b0, "ME2", "autre")
b_m1b$parametres$valeur[k_gs3(b_m1b, "taux_rente", 0L)] <- 0
b_m1b$parametres$valeur[k_gs3(b_m1b, "age_limite")] <- 12
b_m1b$famille$date_naissance[b_m1b$famille$id_membre == "ME2"] <- D("2016-04-20")
x_m1b <- noyau_b(b_m1b)
e_m1b <- x_m1b$echeancier[x_m1b$echeancier$id_rente == "RE1" & x_m1b$echeancier$type_flux == "rente_periodique", , drop = FALSE]
verifier_egal("M1 : taux nul au palier de la date d'effet : mois d'un autre palier, parametre_non_determine (DE1) ; rente dans le palier de la date d'effet : montant de l'événement, échus de RE1 1 590,75, premier terme futur 1 590,75 (revalorisé de 1 %), dernier au 2028-06-30",
              list(issue_b(noyau_b(b_m1a)), x_m1b$arret, x_m1b$rentes$valeur_echus[x_m1b$rentes$id_rente == "RE1"],
                   e_m1b$flux[e_m1b$date == D("2026-03-31")], max(e_m1b$date)),
              list(c("parametre_non_determine", "DE1"), NA_character_, 1590.75, 1590.75, D("2028-06-30")), tolerance = 1e-12)

# m4 (§ B.10) : tranche à montant non déterminé (âge sans palier). Table mortalite_handicape/F sans
# la génération 2000 (ME8) : le noyau arrête RE4 hors_axes ; avec le dernier palier borné à 24
# ans, les mois échus de RE4 (25 ans) sont sans palier : parametre_non_determine avant le noyau
# (DE1 retiré : RE2 aurait des mois futurs sans palier, sans loi)
gens_f <- 1920:1999
lx_f <- unlist(lapply(gens_f, function(g) {
  q <- c(0.8 * pmin(1, (1 - exp(-(2e-4 + 1e-5 * 1.1^(0:109)))) * 0.99^(g - 1950)), 1)
  cumprod(c(100000, 1 - q))
}), use.names = FALSE)
t_ha <- rt_e$tables
t_ha[["mortalite_handicape/F"]] <- b2_ns$construire_table(data.frame(generation = rep(gens_f, each = 112L), age = rep(0:111, length(gens_f)), lx = lx_f),
                                                          "lx_generation", "rentes_fictive_b4_f", "fictive", B4_PROVENANCE)
b_m4 <- sans_dossier(b0, "DE1")
b_m4a <- b_m4
b_m4a$parametres$age_max[k_gs3(b_m4a, "taux_rente", 18L)] <- 24L
verifier_egal("m4 : noyau hors_axes sur RE4 (DE4) ; mois échus sans palier de RE4 sous la même table : parametre_non_determine (DE4), motif conservé avant le noyau",
              list(issue_b(noyau_b(b_m4, tables = t_ha)), issue_b(noyau_b(b_m4a, tables = t_ha))),
              list(c("hors_axes", "DE4"), c("parametre_non_determine", "DE4")))
# test de non-régression : tranche sans palier en état enfant_a_charge (RE3, ME7 en charge jusqu'à
# 26 ans, paliers 18-21 et 25-120 : 22 à 24 ans sans palier) sur la variante où le noyau arrêterait
# RE4 hors_axes : parametre_non_determine (DE4). Il ne discrimine pas les deux conditions d'arrêt
# avant le noyau (mois dû échu, état sans loi) : elles sont exercées par le premier test m4 (mois
# échus de RE4) et par le test du refus D03h ci-dessous (mois futurs en enfant_etudes)
b_m4b <- b_m4
k18 <- k_gs3(b_m4b, "taux_rente", 18L)
b_m4b$parametres$age_max[k18] <- 21L
l25 <- b_m4b$parametres[k18, ]
l25$age_min <- 25L
l25$age_max <- 120L
b_m4b$parametres <- rbind(b_m4b$parametres, l25)
b_m4b$parametres$valeur[k_gs3(b_m4b, "age_limite")] <- 26
verifier_egal("m4 : tranche sans palier en état enfant_a_charge (RE3), noyau hors_axes sur RE4 : parametre_non_determine (DE4)",
              issue_b(noyau_b(b_m4b, tables = t_ha)), c("parametre_non_determine", "DE4"))
# tranche future sans palier en état enfant_etudes (sans loi) d'une rente que le noyau ne valorise
# pas (taux du tarif de GS3 manquant, D03h déclarée pour un autre poste : refus de lecture différé)
# : l'arrêt parametre_non_determine (rang 4) précède le refus declaration_manquante (rang 5)
d_h <- b4_declarations_rentes()
for (j in seq_along(d_h$hypotheses)) {
  if (d_h$hypotheses[[j]]$motif == "D03h" && d_h$hypotheses[[j]]$referentiel == "comptes_sociaux") d_h$hypotheses[[j]]$poste <- "provision_mathematique_temporaire_deces"
}
cp_h <- canoniser_plan(plan_r3(d_h, garanties = GAR_RENTES))
b_m4c <- situ(b0, "ME8", "autre")
b_m4c$garanties_souscrites$taux_technique_tarif[b_m4c$garanties_souscrites$id_garantie_souscrite == "GS3"] <- NA
b_m4d <- b_m4c
b_m4d$parametres$age_max[k_gs3(b_m4d, "taux_rente", 18L)] <- 24L
verifier_egal("m4 : mois futurs sans palier en état enfant_etudes (RE1, RE2 à 25 ans), taux du tarif en attente de refus D03h : parametre_non_determine (DE1) ; paliers complets : declaration_manquante",
              list(issue_b(noyau_b(b_m4d, plan = cp_h)), issue_b(noyau_b(b_m4c, plan = cp_h))),
              list(c("parametre_non_determine", "DE1"), "declaration_manquante"))
# tranche sans palier sans début de mois (filtre des mois dus, m4) : RE1 seule (DE4 et RE2
# retirés), dernier palier borné à 24 ans, fin_service programmé au 2037-04-28 (motif age_limite,
# saisi le 2025-12-20) : la tranche du 2037-04-20 (25 ans de ME2) au 2037-04-28, en enfant_etudes
# (sans loi), future, ne contient aucun mois dû (premier début de mois 2037-05-01) : aucun arrêt,
# rentes identical() aux paliers complets (dernier terme au 2037-06-30, avril seul) ; sans le
# fin_service (tranche jusqu'au 2038-04-20, 26 ans) : parametre_non_determine (DE1)
sans_rente <- function(b, id) { for (t in c("rentes", "evenements", "prestations")) b[[t]] <- b[[t]][!(b[[t]]$id_rente %in% id), , drop = FALSE]; b }
b_du <- sans_rente(sans_dossier(b0, "DE4"), "RE2")
b_du24 <- b_du
b_du24$parametres$age_max[k_gs3(b_du24, "taux_rente", 18L)] <- 24L
ev_du <- b0$evenements[b0$evenements$id_evenement == "EV20", ]
ev_du[, c("id_evenement", "id_sinistre", "id_dossier", "id_rente", "date_effet", "date_saisie", "motif")] <-
  list("EV25", "SI1", "DE1", "RE1", D("2037-04-28"), D("2025-12-20"), "age_limite")
b_dufp <- b_du
b_dufp$evenements <- rbind(b_dufp$evenements, ev_du)
b_dufp24 <- b_du24
b_dufp24$evenements <- rbind(b_dufp24$evenements, ev_du)
x_du <- noyau_b(b_dufp24)
verifier_egal("m4 : tranche sans palier sans début de mois (RE1, 2037-04-20 au 2037-04-28, enfant_etudes, future) : aucun arrêt, identical() aux paliers complets ; sans fin_service : parametre_non_determine (DE1)",
              list(x_du$arret, identical(issue_b(x_du), issue_b(noyau_b(b_dufp))), sort(unique(x_du$echeancier$date), decreasing = TRUE)[1L], issue_b(noyau_b(b_du24))),
              list(NA_character_, TRUE, D("2037-06-30"), c("parametre_non_determine", "DE1")))
# borne exclusive de la tranche (d <= p_m < f, § B.4, point 1 ; m-C de l'audit) : même montage,
# palier 18-120 porté à 19-120, fin_service programmé au 2030-05-01 (motif fin_etudes) : la
# tranche sans palier du 2030-04-20 (18 ans de ME2) au 2030-05-01 a son premier début de mois
# égal à sa fin, aucun mois dû : aucun arrêt, rentes identical() aux paliers complets ; sans le
# fin_service (tranche jusqu'au 2031-04-20) : parametre_non_determine (DE1). Dernier mois dû
# avril 2030, comme la variante « âge limite » de RE1 du § B.14 (fin au 2030-04-20) : futurs
# 28 072,3200636436, échus 1 590,75
b_du19 <- b_du
b_du19$parametres$age_min[k_gs3(b_du19, "taux_rente", 18L)] <- 19L
ev_f <- ev_du
ev_f[, c("id_evenement", "date_effet", "date_saisie", "motif")] <- list("EV26", D("2030-05-01"), D("2025-12-01"), "fin_etudes")
b_dufe <- b_du
b_dufe$evenements <- rbind(b_dufe$evenements, ev_f)
b_dufe19 <- b_du19
b_dufe19$evenements <- rbind(b_dufe19$evenements, ev_f)
x_fe <- noyau_b(b_dufe19)
verifier_egal("m-C : tranche sans palier dont le premier début de mois est la fin (RE1, 2030-04-20 au 2030-05-01, fin exclusive) : aucun arrêt, identical() aux paliers complets, valeurs du § B.14 (variante « âge limite ») ; sans fin_service : parametre_non_determine (DE1)",
              list(x_fe$arret, identical(issue_b(x_fe), issue_b(noyau_b(b_dufe))), x_fe$rentes$valeur_futurs, x_fe$rentes$valeur_echus,
                   issue_b(noyau_b(b_du19))),
              list(NA_character_, TRUE, 28072.3200636436, 1590.75, c("parametre_non_determine", "DE1")), tolerance = TOL4)

# m2 de l'audit : garde de l'âge sans palier à la date d'effet (palier 0-11 retiré, EV14 de RE1 au
# 2024-01-01, 11 ans ; mois de 13 ans couverts) : parametre_non_determine
b_te <- b0
b_te$parametres <- b_te$parametres[-k_gs3(b_te, "taux_rente", 0L), , drop = FALSE]
k14 <- b_te$evenements$id_evenement == "EV14"
b_te$evenements[k14, c("date_effet", "date_saisie")] <- list(D("2024-01-01"), D("2024-01-01"))
verifier_egal("m2 : âge sans palier à la date d'effet de l'événement en vigueur (RE1) : parametre_non_determine (DE1)",
              issue_b(noyau_b(b_te)), c("parametre_non_determine", "DE1"))
# sexe lu si une loi d'un état payeur de la rente est déclarée par sexe (§ B.9) : D03b sans clé
# enfant ; ME2 (RE1, charge puis études, sans loi) sans sexe : aucun refus, valeurs du § B.14 ;
# ME8 (RE4, mortalite_handicape par sexe) sans sexe : plan_incomplet
d_b <- b4_declarations_rentes()
for (j in seq_along(d_b$hypotheses)) {
  if (d_b$hypotheses[[j]]$motif == "D03b" && d_b$hypotheses[[j]]$referentiel == "comptes_sociaux") d_b$hypotheses[[j]]$valeur <- "assure=M;autre=F;conjoint=F"
}
sans_sexe <- function(m) { b <- b4_base_construite_rentes_01(); b$famille$sexe[b$famille$id_membre == m] <- NA; b }
r_sx <- calc_r3(base = sans_sexe("ME2"), plan = plan_r3(d_b, garanties = GAR_RENTES))
verifier_egal("m2, § B.9 : D03b sans clé enfant : enfant sans sexe hors de toute loi par sexe (ME2) : rente_education calculée (870 293,2784785992) ; enfant handicapé sans sexe (ME8) : plan_incomplet",
              list(cel_g(r_sx, "rente_education", "total")$montant, motif4(calc_r3(base = sans_sexe("ME8"), plan = plan_r3(d_b, garanties = GAR_RENTES)))),
              list(870293.27847859915, "plan_incomplet"), tolerance = TOL4)
# dimensions_parametre() (dictionnaire de la vue) : paliers de taux_rente de rente_education ; sans
# dimension (rente_conjoint) ; paramètre non décrit ; repli sur la ligne `toutes` ; vue invalide
# (le contexte d'une vue est un environnement : la variante du dictionnaire est lue sur une vue à part)
v_b0 <- vue_b(b0)
v_rp <- vue_b(b0)
k_t <- v_rp$ctx$dico$parametres$code_garantie == "toutes" & v_rp$ctx$dico$parametres$parametre == "taux_cotisation"
v_rp$ctx$dico$parametres$dimension[k_t] <- "age_min;age_max"
verifier_egal("m2 : dimensions_parametre() : age_min et age_max (rente_education), character(0) sans dimension ou non décrit, repli sur `toutes`, vue invalide refusée",
              list(b2_ns$dimensions_parametre(v_b0, "rente_education", "taux_rente"), b2_ns$dimensions_parametre(v_b0, "rente_conjoint", "taux_rente"),
                   b2_ns$dimensions_parametre(v_b0, "rente_education", "inconnu"), b2_ns$dimensions_parametre(v_rp, "deces", "taux_cotisation"),
                   b2_ns$dimensions_parametre(v_b0, "deces", "taux_cotisation"),
                   tryCatch(b2_ns$dimensions_parametre(list(), "deces", "taux_rente"), error = function(e) "erreur")),
              list(c("age_min", "age_max"), character(0), character(0), c("age_min", "age_max"), character(0), "erreur"))
# .paliers_parametre() : paliers de GS3, attribut non_determine (age_max ou valeur inconnus) ;
# NULL pour un paramètre sans age_min
pal_b <- function(b) b2_ns$.paliers_parametre(vue_b(b), "taux_rente", "GS3")
b_am <- b0
b_am$parametres$age_max[k_gs3(b_am, "taux_rente", 12L)] <- NA
b_va <- b0
b_va$parametres$valeur[k_gs3(b_va, "taux_rente", 12L)] <- NA
p_b0 <- pal_b(b0)
verifier_egal(".paliers_parametre() : GS3 (0-11 0,10 ; 12-17 0,15 ; 18-120 0,20), non déterminé faux ; age_max ou valeur inconnus : non déterminé ; age_limite : NULL",
              list(list(p_b0$age_min, p_b0$age_max, p_b0$valeur), attr(p_b0, "non_determine"), attr(pal_b(b_am), "non_determine"), attr(pal_b(b_va), "non_determine"),
                   b2_ns$.paliers_parametre(v_b0, "age_limite", "GS3")),
              list(list(c(0, 12, 18), c(11, 17, 120), c(0.1, 0.15, 0.2)), FALSE, TRUE, TRUE, NULL))
# .lignes_palier() : tri radix par (cle, id_rente), colonnes de .indicateurs_vides() seules
lp <- function(cle, id) {
  data.frame(regle = "palier_non_enregistre", poste = "rentes_en_service", garantie = "rente_education", valeur_regle = 0.1,
             valeur_retenue = 0.15, depassement = TRUE, detail = paste0(cle, "/", id), cle = cle, id_rente = id, stringsAsFactors = FALSE)
}
l_p <- b2_ns$.lignes_palier(list(lp("DE4", "RE4"), lp("DE1", "RE2"), lp("DE1", "RE1"), lp("D10", "RE9")))
verifier_egal(".lignes_palier() : quatre lignes triées par (cle, id_rente) en radix, colonnes de .indicateurs_vides(), vide sans ligne",
              list(l_p$detail, names(l_p), nrow(b2_ns$.lignes_palier(list()))),
              list(c("D10/RE9", "DE1/RE1", "DE1/RE2", "DE4/RE4"), names(b2_ns$.indicateurs_vides()), 0L))

section("rente de conjoint, reprise de la revue finale de la PR #278 (#281 : naissance imputée par D03a postérieure à la survenance, C1 de l'audit, option (a) d'actuary ; flux rente_periodique unique, /code-review)")
# AS5 (assurée de SI5, survenance le 2017-07-07, rente RC5 de DC5, conjoint ME9 sans date de
# naissance, D03a `regle`) née le `nai`, ecart_age_conjoint `ecart` ; seuil D02c d'âge à
# l'affiliation abaissé à 0 (AS5 née en 1997 : 13 ans au 2010-01-01). Naissance imputée
# postérieure (stricte) à la survenance : tenue pour inconnue, arrêt famille_non_determinee de la
# rente, remonté au poste comme une naissance d'assuré inconnue (plus petit dossier, § B.10).
base_as5 <- function(nai) {
  b <- b4_base_construite_rentes_01()
  b$assures$date_naissance[b$assures$id_assure == "AS5"] <- D(nai)
  b
}
plan_as5 <- function(ecart) {
  d <- b4_declarations_rentes()
  d$seuils$d02c_age_min$assures_affiliation <- 0
  b4_ecart_age_conjoint(plan_r3(decl = d), as.integer(ecart))
}
issue_as5 <- function(nai, ecart) {
  cp <- canoniser_plan(plan_as5(ecart))
  tryCatch({
    x <- b2_ns$.rentes_calcul(b2_ns$vue_a_date(base_as5(nai), A4, cp$donnees, cp$conventions), cp, rt4$tables, cat4, "rente_conjoint",
                              "rentes_en_service", "rentes_en_service", "arrerages_echus")
    if (!is.na(x$arret)) c(x$arret, x$identifiant) else x$rentes$codes_futurs[x$rentes$id_rente == "RC5"]
  }, error = function(e) paste("erreur R :", conditionMessage(e)))
}
verifier_egal("C1 : naissance imputée le 2025-01-01 (écart 28, entre la survenance et l'arrêté) ou le 2027-01-01 (écart 30, après l'arrêté) : arrêt famille_non_determinee (DC5), comme une naissance d'assuré inconnue",
              list(issue_as5("1997-01-01", 28), issue_as5("1997-01-01", 30), issue_as5(NA, 28)),
              rep(list(c("famille_non_determinee", "DC5")), 3L))
r_as5 <- calc_r3(base = base_as5("1997-01-01"), plan = plan_as5(30))
verifier_egal("C1 : naissance imputée après l'arrêté : rentes_en_service et arrerages_echus de rente_conjoint arrêtés famille_non_determinee, sans erreur R",
              arret_g(r_as5, "rente_conjoint"), rep("famille_non_determinee", 2L))
verifier_egal("C1, cas limites (postérieure stricte) : naissance imputée le jour de la survenance (2017-07-07) ou la veille : rente valorisée (code D03a) ; le lendemain : arrêt (DC5)",
              list(issue_as5("1989-07-07", 28), issue_as5("1989-07-06", 28), issue_as5("1989-07-08", 28)),
              list("D03a", "D03a", c("famille_non_determinee", "DC5")))
# survenance inconnue dans la vue (date rejetée par D02a sous H : valeurs_vue() rend NA ; branche
# atteinte par la vue seulement) : la comparaison ne peut conclure, arrêt (DC5)
v_si5 <- b2_ns$vue_a_date(b4_base_construite_rentes_01(), A4, cp4$donnees, cp4$conventions)
v_si5$ctx$base$sinistres$date_survenance[v_si5$ctx$base$sinistres$id_sinistre == "SI5"] <- as.Date(NA)
x_si5 <- b2_ns$.rentes_calcul(v_si5, cp4, rt4$tables, cat4, "rente_conjoint", "rentes_en_service", "rentes_en_service", "arrerages_echus")
verifier_egal("C1 : survenance de SI5 inconnue dans la vue, naissance de ME9 imputée par D03a : arrêt famille_non_determinee (DC5)",
              c(x_si5$arret, x_si5$identifiant), c("famille_non_determinee", "DC5"))
# flux rente_periodique : un seul par garantie de rente (flux.csv) ; zéro ou deux : erreur interne
cat_flux <- function(n) {
  x <- cat4
  k <- which(x$flux$code_garantie == "rente_conjoint" & x$flux$type_flux == "rente_periodique")
  x$flux <- x$flux[c(setdiff(seq_len(nrow(x$flux)), k), rep(k, n)), , drop = FALSE]
  x
}
msg_flux <- function(n) {
  tryCatch({
    b2_ns$.rentes_calcul(v4, cp4, rt4$tables, cat_flux(n), "rente_conjoint", "rentes_en_service", "rentes_en_service", "arrerages_echus")
    "aucune erreur"
  }, error = function(e) conditionMessage(e))
}
verifier_egal(".rentes_calcul() : zéro ou deux flux rente_periodique pour la garantie : erreur interne qui les compte ; un flux : rentes de la base inchangées",
              list(msg_flux(0L), msg_flux(2L), identical(b2_ns$.rentes_calcul(v4, cp4, rt4$tables, cat_flux(1L), "rente_conjoint", "rentes_en_service",
                                                                              "rentes_en_service", "arrerages_echus")$rentes, noyau4$rentes)),
              list("erreur interne de provie : .rentes_calcul() : 0 flux rente_periodique pour rente_conjoint (un seul attendu)",
                   "erreur interne de provie : .rentes_calcul() : 2 flux rente_periodique pour rente_conjoint (un seul attendu)", TRUE))
# naissance enregistrée postérieure (stricte) à l'arrêté (M1 de l'audit léger de la reprise, décision
# d'actuary) : rente arrêtée famille_non_determinee. Scénario adverse : extraction au 2026-06-30, ME2
# (RE1, DE1) né le `nai`, palier de RE1 (modification_montant) au 2026-02-01, prestation de RE1
# réglée le 2025-12-20 pour 2025-10-01 à 2026-03-31 ; avant la correction, naissance au 2026-01-15 :
# valorisation silencieuse, puis erreur interne de vap_rente()
base_nai <- function(nai) {
  b <- b4_base_construite_rentes_01()
  b$famille$date_naissance[b$famille$id_membre == "ME2"] <- D(nai)
  b$extraction$date_extraction <- D("2026-06-30")
  ke <- which(b$evenements$id_rente == "RE1" & b$evenements$type_evenement == "modification_montant")
  b$evenements$date_effet[ke] <- D("2026-02-01")
  k <- which(b$prestations$id_rente == "RE1")
  nl <- b$prestations[k[length(k)], ]
  nl$id_prestation <- "PRX"
  nl$date_reglement <- D("2025-12-20")
  nl$date_saisie <- D("2025-12-20")
  nl$debut_periode <- D("2025-10-01")
  nl$fin_periode <- D("2026-03-31")
  b$prestations <- rbind(b$prestations, nl)
  b
}
issue_nai <- function(b) {
  tryCatch(list(arret_g(calc_r3(base = b, plan = plan_r3(garanties = GAR_RENTES)), "rente_education"), issue_b(noyau_b(b))),
           error = function(e) paste("erreur R :", conditionMessage(e)))
}
verifier_egal("reprise #281, M1 : ME2 né le 2026-01-15, après l'arrêté : rentes_en_service et arrerages_echus de rente_education arrêtés famille_non_determinee (DE1), sans erreur R",
              issue_nai(base_nai("2026-01-15")), list(rep("famille_non_determinee", 2L), c("famille_non_determinee", "DE1")))
r_nai <- calc_r3(base = base_nai("2012-04-20"), plan = plan_r3(garanties = GAR_RENTES))
verifier_egal("reprise #281, M1, témoin du scénario : ME2 né le 2012-04-20 : rente_education calculée, rentes_en_service 861 361,38066716399, arrerages_echus 4 772,25",
              list(cel_g(r_nai, "rente_education", "rentes_en_service")$montant, cel_g(r_nai, "rente_education", "arrerages_echus")$montant),
              list(861361.38066716399, 4772.25), tolerance = TOL4)
b_23 <- b4_base_construite_rentes_01()
b_23$famille$date_naissance[b_23$famille$id_membre == "ME2"] <- D("2023-06-01")
r_23 <- calc_r3(base = b_23, plan = plan_r3(garanties = GAR_RENTES))
verifier_egal("reprise #281, M1 : ME2 né le 2023-06-01, entre la survenance et l'arrêté : rente_education valorisée, rentes_en_service 984 566,60976007546, arrerages_echus 6 363",
              list(cel_g(r_23, "rente_education", "rentes_en_service")$montant, cel_g(r_23, "rente_education", "arrerages_echus")$montant),
              list(984566.60976007546, 6363), tolerance = TOL4)

section("#315 : dossier de rente non ouvert dans R1 à R3 (spécification de B4b, § 1.3 ; critère 2 du § 1.4)")
# Contrôle dossier_rente_non_ouvert (D14 transposé aux rentes, S2b) sur le bilan de la vue des couples
# R1 à R3 (plans de référence), et prédicat verdict_dossier_rente_non_ouvert() par garantie.
# Mesuré au rang 1 : R1 SI0164 et SI0209 (rente_conjoint : capitaux non réclamés, conjoint connu,
# aucune rente ouverte par le simulateur), SI0171 (rente_education : enfants MR0009 scolarisé, 24 ans,
# et MR0011 apprenti, 21 ans, sous age_limite_etudes 26 à la survenance du 2024-06-08, sans dossier
# rente_education) ; R2 SI0164 et SI0171 ; R3 aucun (spécification de B4b, erratum de la version
# 1.0.1, § 1.3 : R1 3, R2 2 ; SI0171 est un S2b, règle de D07 (c) gardée).
s2b_315 <- function(cc) {
  e <- entrees_couple(match(cc, COUPLES_REFERENCE$couple))
  vue <- asNamespace("provie")$vue_a_date(e$base, e$plan$arrete, e$plan$donnees, e$plan$conventions)
  co <- vue$bilan$controles[vue$bilan$controles$code == "dossier_rente_non_ouvert", , drop = FALSE]
  si <- vue$bilan$signalements[vue$bilan$signalements$code == "dossier_rente_non_ouvert", , drop = FALSE]
  ne <- vue$bilan$controles_non_executes[vue$bilan$controles_non_executes$code == "dossier_rente_non_ouvert", , drop = FALSE]
  pr <- vapply(c("rente_conjoint", "rente_education"), function(g) {
    p <- asNamespace("provie")$verdict_dossier_rente_non_ouvert(vue, g)
    paste(p$id_sinistre[p$verdict %in% TRUE], collapse = ";")
  }, "")
  list(controles = co$identifiants, signalements = si$identifiants, non_executes = nrow(ne), predicat = pr)
}
verifier_egal("#315, R1 à R3 : détections du contrôle (controles et signalements, une ligne), aucune ligne de controles_non_executes ; prédicat par garantie : R1 SI0164;SI0209 (rente_conjoint), SI0171 (rente_education) ; R2 SI0164, SI0171 ; R3 aucun",
              lapply(c(R1 = "R1", R2 = "R2", R3 = "R3"), s2b_315),
              list(R1 = list(controles = "SI0164;SI0171;SI0209", signalements = "SI0164;SI0171;SI0209", non_executes = 0L,
                             predicat = c(rente_conjoint = "SI0164;SI0209", rente_education = "SI0171")),
                   R2 = list(controles = "SI0164;SI0171", signalements = "SI0164;SI0171", non_executes = 0L,
                             predicat = c(rente_conjoint = "SI0164", rente_education = "SI0171")),
                   R3 = list(controles = character(0), signalements = character(0), non_executes = 0L,
                             predicat = c(rente_conjoint = "", rente_education = ""))))

section("#100 : âge par défaut d'un enfant sous D03a `regle` (spécification de B4b, § 2.1, § 2.2, § 4.6 ; QB4b-4 (a), QB4b-5 (a))")
# loi_age_enfant π (âges révolus du plus jeune enfant à la survenance), censurée au plus jeune
# enfant connu du sinistre, naissance imputée survenance - a ans ; rente d'éducation : mélange
# exact Σ π(a) VAP(rente | a), lignes du noyau pondérées par .ponderer_lignes(). Base R3 : ME2
# (RE1, DE1, SI1 survenu le 2020-05-10) sans date de naissance ; ME3, sœur connue, née le
# 2006-09-01 (13 ans révolus à la survenance) : censure à 13.
loi_100 <- function(age, p = 1) list(age = as.integer(age), probabilite = p)
# loi déclarée au poste rentes_en_service de rente_education ; une loi de forme admise l'est aussi
# dans les postes de rentes_a_constituer et la composante cout_moyen de tardifs qui la portent
# (valeurs égales d'un poste à l'autre, QB4b-5 ; #316, #328), une loi de forme refusée seulement au
# poste testé
plan_100 <- function(l) {
  p <- plan_r3(garanties = GAR_RENTES)
  p$postes$rente_education$rentes_en_service$parametres$loi_age_enfant <- l
  admise <- tryCatch({ b2_ns$.v_loi_age_enfant()(l, "loi"); TRUE }, refus_provie = function(e) FALSE)
  if (admise) {
    p$postes$rente_education$rentes_a_constituer$famille_connue$parametres$loi_age_enfant <- l
    for (g in GAR_RENTES) p$postes[[g]]$rentes_a_constituer$famille_inconnue$parametres$structure_familiale$loi_age_enfant <- l
    p$postes$rente_education$tardifs$cout_moyen$parametres$loi_age_enfant <- l
  }
  p
}
b_nai100 <- function(d) {
  b <- b4_base_construite_rentes_01()
  b$famille$date_naissance[b$famille$id_membre == "ME2"] <- D(d)
  b
}
de1_100 <- function(r) {
  vapply(c("rentes_en_service", "arrerages_echus"), function(po) dos_g(r, "rente_education", po)[["DE1"]], 0)
}
verifier_egal("#100 : .ages_enfant_d03a() : uniforme sur 0:17 censurée à 10 (âges 0 à 10, poids 1/18 et 8/18) ; sans borne : inchangée ; .borne_age_enfant() : plus jeune âge révolu (13), NA ignorés, aucun enfant né à la survenance : NA",
              list(b2_ns$.ages_enfant_d03a(LOI_AGE_ENFANT_REFERENCE, 10L),
                   b2_ns$.ages_enfant_d03a(list(age = c(5L, 2L), probabilite = c(0.75, 0.25)), NA_integer_),
                   b2_ns$.borne_age_enfant(D(c("2006-09-01", NA, "2000-01-01")), D("2020-05-10")),
                   b2_ns$.borne_age_enfant(D("2021-01-01"), D("2020-05-10"))),
              list(data.frame(age = 0:10, poids = c(rep(1 / 18, 10L), 8 / 18)), data.frame(age = c(2L, 5L), poids = c(0.25, 0.75)),
                   13L, NA_integer_), tolerance = 1e-15)
# naissance imputée (erratum 1.0.3 du § 2.1) : date la plus tardive d'âge révolu a à la
# survenance ; grille de survenances (29 février bissextile, 28 février, fins de mois), a = 0 à 30
s_100 <- D(c("2024-02-29", "2024-02-28", "2025-02-28", "2025-01-31", "2024-04-30", "2023-12-31", "2025-03-01", "2020-05-10"))
g_100 <- expand.grid(s = seq_along(s_100), a = 0:30)
n_100 <- structure(b2_ns$naissance_imputee_d03a(s_100[g_100$s], g_100$a), class = "Date")
verifier_egal("#100, erratum 1.0.3 : naissance_imputee_d03a() : âge révolu à la survenance = a (a de 0 à 30) ; lendemain : a - 1 (a >= 1) ; 2024-02-29, a = 1 : 2023-02-28 ; a = 4 : 2020-02-29",
              list(all(b2_ns$calculer_age(n_100, s_100[g_100$s], "revolu") == g_100$a),
                   all(b2_ns$calculer_age(n_100 + 1, s_100[g_100$s], "revolu")[g_100$a >= 1] == g_100$a[g_100$a >= 1] - 1L),
                   structure(b2_ns$naissance_imputee_d03a(D("2024-02-29"), c(1L, 4L)), class = "Date")),
              list(TRUE, TRUE, D(c("2023-02-28", "2020-02-29"))))
r_u100 <- calc_r3(base = b_na, plan = plan_r3(garanties = GAR_RENTES))
verifier_egal("#100 : ME2 sans date de naissance, loi uniforme sur 0:17 censurée à 13 : DE1 rentes_en_service 177 293,3360044260, arrerages_echus 3 903,2291666667, jugement_expert, codes D03a ; poste rentes_en_service 887 697,0767261384, total 894 251,5558928050",
              list(de1_100(r_u100), dos_g(r_u100, "rente_education", "rentes_en_service", "statut_resultat")[["DE1"]],
                   dos_g(r_u100, "rente_education", "rentes_en_service", "hypotheses_defaut")[["DE1"]],
                   dos_g(r_u100, "rente_education", "arrerages_echus", "hypotheses_defaut")[["DE1"]],
                   cel_g(r_u100, "rente_education", "rentes_en_service")$montant, cel_g(r_u100, "rente_education", "total")$montant),
              list(c(rentes_en_service = 177293.3360044260, arrerages_echus = 3903.2291666667), "jugement_expert", "D03a", "D03a",
                   887697.0767261384, 894251.5558928050), tolerance = 1e-10)
# loi dégénérée = imputation ponctuelle : même résultat que la naissance survenance - 8 ans
# (2012-05-10) déclarée ; censure : loi dégénérée à 15 = naissance à 13 ans (2007-05-10)
r_d8 <- calc_r3(base = b_na, plan = plan_100(loi_100(8L)))
r_n8 <- calc_r3(base = b_nai100("2012-05-10"), plan = plan_r3(garanties = GAR_RENTES))
ech_de1 <- function(r) { e <- r$echeanciers[r$echeanciers$cle == "DE1", , drop = FALSE]; rownames(e) <- NULL; e }
verifier("#100 : loi dégénérée à 8 ans : DE1 identical() à la naissance déclarée le 2012-05-10 (montants des deux postes, échéancier)",
         identical(de1_100(r_d8), de1_100(r_n8)) && identical(ech_de1(r_d8), ech_de1(r_n8)))
verifier("#100 : censure au plus jeune enfant connu (ME3, 13 ans) : loi dégénérée à 15 ans identical() à la naissance déclarée le 2007-05-10 (13 ans)",
         identical(de1_100(calc_r3(base = b_na, plan = plan_100(loi_100(15L)))),
                   de1_100(calc_r3(base = b_nai100("2007-05-10"), plan = plan_r3(garanties = GAR_RENTES)))))
# âge de poids nul retiré du support (constat 2 de l'audit léger) : loi (8, 3) de poids (1, 0)
# identical() à la loi dégénérée à 8 ans (montants, échéancier), aucune sous-rente de poids nul
verifier("#100 : âge de poids nul retiré : loi c(8, 3) de poids c(1, 0) identical() à la loi dégénérée à 8 ans (DE1, échéancier) ; .ages_enfant_d03a() rend le seul âge 8",
         identical(de1_100(calc_r3(base = b_na, plan = plan_100(list(age = c(8L, 3L), probabilite = c(1, 0))))), de1_100(r_d8)) &&
           identical(ech_de1(calc_r3(base = b_na, plan = plan_100(list(age = c(8L, 3L), probabilite = c(1, 0))))), ech_de1(r_d8)) &&
           identical(b2_ns$.ages_enfant_d03a(list(age = c(3L, 8L), probabilite = c(0, 1)), 13L), data.frame(age = 8L, poids = 1)))
# mélange par linéarité : Σ π'(a) DE1(a) des lois dégénérées a = 0 à 13 (π' censurée) égale DE1
# sous la loi uniforme, à 1e-12 près en relatif
v100 <- vapply(0:13, function(a) de1_100(calc_r3(base = b_na, plan = plan_100(loi_100(a)))), c(0, 0))
w100 <- c(rep(1 / 18, 13L), 5 / 18)
verifier_egal("#100 : mélange exact vérifié par linéarité contre la somme pondérée des calculs par âge (0 à 13, censure à 13)",
              de1_100(r_u100), c(rentes_en_service = sum(w100 * v100[1L, ]), arrerages_echus = sum(w100 * v100[2L, ])), tolerance = 1e-12)
# § 4.6 : lignes pondérées : valeur_actuelle = flux x probabilite x actualisation (1e-12) ; somme
# des valeur_actuelle = poste ; lignes échues de DE1 de probabilité < 1
e100 <- r_u100$echeanciers[r_u100$echeanciers$garantie == "rente_education", , drop = FALSE]
verifier_egal("#100, § 4.6 : valeur_actuelle = flux x probabilite x actualisation à 1e-12 près ; somme des valeur_actuelle = montant de chaque poste ; lignes échues de DE1 de probabilité < 1",
              list(max(abs(e100$valeur_actuelle - e100$flux * e100$probabilite * e100$actualisation) /
                         pmax(1, abs(e100$valeur_actuelle))) <= 1e-12,
                   any(e100$probabilite[e100$poste == "arrerages_echus" & e100$cle == "DE1"] < 1)),
              list(TRUE, TRUE))
# zero_compense : somme des valeur_actuelle moins le montant du poste, deux sommes flottantes des mêmes termes
verifier_egal("#100, § 4.6 : somme des valeur_actuelle = montant du poste rentes_en_service (zéro de compensation)",
              sum(e100$valeur_actuelle[e100$poste == "rentes_en_service"]) - cel_g(r_u100, "rente_education", "rentes_en_service")$montant,
              0, tolerance = 1e-8)
# zero_compense : somme des valeur_actuelle moins le montant du poste, deux sommes flottantes des mêmes termes
verifier_egal("#100, § 4.6 : somme des valeur_actuelle = montant du poste arrerages_echus (zéro de compensation)",
              sum(e100$valeur_actuelle[e100$poste == "arrerages_echus"]) - cel_g(r_u100, "rente_education", "arrerages_echus")$montant,
              0, tolerance = 1e-8)
verifier_egal("#100, § 4.6 : .ponderer_lignes() multiplie probabilite et valeur_actuelle, rien d'autre ; poids NA : erreur interne",
              list(b2_ns$.ponderer_lignes(data.frame(flux = c(10, 20), probabilite = c(1, 0.5), valeur_actuelle = c(10, 9)), c(0.25, 0.5)),
                   tryCatch(b2_ns$.ponderer_lignes(data.frame(probabilite = 1, valeur_actuelle = 1), NA_real_), error = function(e) "erreur")),
              list(data.frame(flux = c(10, 20), probabilite = c(0.25, 0.25), valeur_actuelle = c(2.5, 4.5)), "erreur"))
# couple R1 (§ 2.2) : rente_education calculée sous le plan de référence (uniforme sur 0:17,
# censure à 10 : MR0007, né le 2014-03-17, 10 ans à la survenance du 2025-03-14) ; rente_conjoint
# inchangée (9 944 659,660798086, M5) ; depuis #328, poste tardifs ajouté aux deux totaux
# (rente_education : 29 698,086061920931, total 648 022,30931523826 ; rente_conjoint : 86 391,914707298754,
# total 10 031 051,575505385)
r1_100 <- calculer_couple(entrees_couple(match("R1", COUPLES_REFERENCE$couple)))
p1_100 <- r1_100$provisions[r1_100$provisions$segmentation == "ensemble", , drop = FALSE]
verifier_egal("#100, § 2.2 : couple R1 : rente_education total 618 324,2232533173 avant #328 (arrerages_echus 9 025,7943, rentes_en_service 609 298,4289533173), 648 022,30931523826 depuis (tardifs 29 698,086061920931), DR0010 jugement_expert, D03a;D07c ; rente_conjoint total 9 944 659,660798086 avant #328, 10 031 051,575505385 depuis",
              list(p1_100$montant[p1_100$garantie == "rente_education"][-2L], p1_100$montant[p1_100$garantie == "rente_conjoint" & p1_100$poste == "total"],
                   r1_100$dossiers$hypotheses_defaut[r1_100$dossiers$id_dossier == "DR0010" & r1_100$dossiers$poste == "rentes_en_service"]),
              list(c(9025.7943, 609298.4289533173, 29698.086061920931, 648022.30931523826), 10031051.575505385, "D03a;D07c"),
              tolerance = 1e-10)
# zéro exact par construction (cellule sans dossier : somme vide)
verifier_egal("#100, § 2.2 : couple R1 : rentes_a_constituer de rente_education nul exact",
              p1_100$montant[p1_100$garantie == "rente_education"][2L], 0)
# plan (QB4b-5 (a)) : loi_age_enfant exigée au poste de rente_education sous D03a `regle`
# (plan_incomplet), non exigée de rente_conjoint (sans fin de charge) ; formes refusées
# (plan_invalide) ; égalité entre postes (loi_age_enfant, ecart_age_conjoint)
p_100 <- function(f) { p <- plan_r3(garanties = GAR_RENTES); f(p) }
refus_de <- function(expr) tryCatch({ expr; NULL }, refus_provie = function(e) e)
verifier_egal("#100, plan : loi absente sous D03a regle (plan_incomplet, chemin du poste de rente_education) ; somme 0,9, âge 31, âge -1, âges en double, âge non entier, probabilité négative, longueurs différentes, loi d'une autre forme : plan_invalide ; loi déclarée au poste de rente_conjoint, différente : plan_invalide ; ecart_age_conjoint différent d'une garantie à l'autre : plan_invalide",
              lapply(list(
                p_100(function(p) { p$postes$rente_education$rentes_en_service$parametres$loi_age_enfant <- NULL; p }),
                plan_100(list(age = 0:1, probabilite = c(0.5, 0.4))),
                plan_100(loi_100(31L)), plan_100(list(age = -1L, probabilite = 1)),
                plan_100(list(age = c(3L, 3L), probabilite = c(0.5, 0.5))), plan_100(list(age = 2.5, probabilite = 1)),
                plan_100(list(age = 1:2, probabilite = c(1.5, -0.5))), plan_100(list(age = 1:2, probabilite = 1)),
                plan_100(c(age = 1, probabilite = 1)),
                p_100(function(p) { p$postes$rente_conjoint$rentes_en_service$parametres$loi_age_enfant <- loi_100(5L); p }),
                p_100(function(p) { p$postes$rente_conjoint$rentes_en_service$parametres$ecart_age_conjoint <- 2L; p })),
                function(p) { r <- refus_de(valider_plan(p)); list(r$motif, r$attendu) }),
              list(list("plan_incomplet", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant$probabilite"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant$age"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant$age"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant$age"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant$age"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant$probabilite"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant$probabilite"),
                   list("plan_invalide", "postes$rente_education$rentes_en_service$parametres$loi_age_enfant"),
                   list("plan_invalide", "postes$rente_conjoint$rentes_en_service$parametres$loi_age_enfant"),
                   list("plan_invalide", "postes$rente_conjoint$rentes_en_service$parametres$ecart_age_conjoint")))
verifier_egal("#100, plan : loi canonisée triée par âge, âges en integer ; non exigée sans D03a regle ; loi dégénérée admise ; même loi déclarée à rente_conjoint : plan valide",
              list(canoniser_plan(plan_100(list(age = c(4, 1), probabilite = c(0.25, 0.75))))$postes$rente_education$rentes_en_service$parametres$loi_age_enfant,
                   inherits(valider_plan(local({
                     p <- plan_r3(decl = c(b4_declarations_mesure(), list(hypotheses = Filter(function(h) h$motif != "D03a", b4_declarations_rentes()$hypotheses))),
                                  garanties = GAR_RENTES)
                     p$postes$rente_education$rentes_en_service$parametres$loi_age_enfant <- NULL
                     p })), "plan_calcul"),
                   inherits(valider_plan(plan_100(loi_100(7L))), "plan_calcul"),
                   inherits(valider_plan(p_100(function(p) {
                     p$postes$rente_conjoint$rentes_en_service$parametres$loi_age_enfant <- LOI_AGE_ENFANT_REFERENCE; p })), "plan_calcul")),
              list(list(age = c(1L, 4L), probabilite = c(0.75, 0.25)), TRUE, TRUE, TRUE))

section("rentes à constituer : poste rentes_a_constituer (#316, rang 4 de B4b ; spécification de B4b, § 4 et § 6)")
# Base construite construite-rentes-02 et couple R4 (tests/b4_bases.R, § 6.2 ; plan
# b4_plan_rentes(), déclarations b4_declarations_rentes_02()). Valeurs en dur : mesurées par le
# package (R 4.3.3) et recalculées par un second chemin en R de base sans provie (§ 4.11,
# critère 4 : chemin2_316() ci-dessous, à 1e-10 relatif). Couple R2 : trois rentes non ouvertes
# de rente_education (S1 ; RR0016 à RR0018, DR0014 et DR0015).
i_r4 <- match("R4", COUPLES_REFERENCE$couple)
e_r4 <- entrees_couple(i_r4)
r_r4 <- calculer_couple(e_r4)
A316 <- D("2025-12-31")
p_r4 <- r_r4$provisions[r_r4$provisions$segmentation == "ensemble", , drop = FALSE]
d_r4 <- r_r4$dossiers[r_r4$dossiers$poste == "rentes_a_constituer", , drop = FALSE]
cb_r4 <- r_r4$donnees
sin_vue_r4 <- as.character(b2_ns$valeurs_vue(b2_ns$vue_a_date(e_r4$base, A316, e_r4$plan$donnees, e_r4$plan$conventions, GAR_RENTES),
                                             "sinistres", "id_sinistre"))
verifier_egal("#316, § 6.2 : construite-rentes-02 : détections D03d (AS4 sans situation, AS6 périmée), D03a (ME11A), dossier_rente_non_ouvert (SI9), D13 (SI7) ; aucun D10c (dossiers deces DD1 à DD4, DD11) ; SI10 (saisi en 2026) hors de la vue",
              list(sort(paste(cb_r4$controles$code, cb_r4$controles$identifiants), method = "radix"),
                   "SI10" %in% sin_vue_r4),
              list(sort(c("D03a ME11A|2019-03-27", "D03a ME11A|2019-03-27", "D03d AS4;AS6", "D13 SI7",
                          "dossier_rente_non_ouvert SI9"), method = "radix"), FALSE))
# condition d'actuary (#116) : population de D03d non vide sur construite-rentes-02 sous les deux
# lecteurs, vide sans lecteur (exécuté à vide), non exécuté sans population transmise
d03d_316 <- function(lecteurs) {
  cb <- if (identical(lecteurs, "nul")) controler_base(e_r4$base, A316, e_r4$plan$donnees, e_r4$plan$conventions) else
    controler_base(e_r4$base, A316, e_r4$plan$donnees, e_r4$plan$conventions, lecteurs)
  x <- cb$controles[cb$controles$code == "D03d", , drop = FALSE]
  list(paste(x$nombre, x$identifiants), cb$controles_non_executes$cause[cb$controles_non_executes$code == "D03d"])
}
verifier_egal("#316, § 3 (condition d'actuary, #116) : population de D03d non vide sur construite-rentes-02 (lecteurs rente_conjoint et rente_education : AS4, AS6 ; AS5 et AS7, situation récente, non détectés) ; rente_education seule : AS6 seul (AS4 lu par le dossier sans famille de rente_conjoint) ; lecteurs vides : aucune ligne ; NULL : population_non_transmise",
              list(d03d_316(GAR_RENTES), d03d_316("rente_education"), d03d_316(character(0)), d03d_316("nul")),
              list(list("2 AS4;AS6", character(0)), list("1 AS6", character(0)), list(character(0), character(0)),
                   list(character(0), "population_non_transmise")))
# population de D03d = réunion, sur les lecteurs, des situations S2a sans famille, S3a, S3b sous
# H de situations_rentes_a_constituer() (seule implémentation, lue par le poste et par D03d)
vue_r4 <- b2_ns$vue_a_date(e_r4$base, A316, e_r4$plan$donnees, e_r4$plan$conventions, GAR_RENTES)
# lignes lues par le poste : sans celles des décès instruits, lues par l'indicateur contrat_sans_dossier_rente (#450)
situations_poste <- function(...) { x <- b2_ns$situations_rentes_a_constituer(...); x <- x[x$situation != "instruit", ]; rownames(x) <- NULL; x }
st_r4 <- lapply(GAR_RENTES, function(g) situations_poste(vue_r4, g))
verifier_egal("#316, § 4.2 : situations_rentes_a_constituer() : rente_conjoint : DC3 (avec famille, membre ME3), DC4 (sans famille), SI5 et SI6 instruction_pendante, SI7 instruction_absente ; rente_education : SI5, SI6, SI7 ; clé composite (sinistre, garantie souscrite) ; versions GS2, GS3 ; situation récente lue (SI5 marie, deux enfants ; SI7 pacse)",
              lapply(st_r4, function(x) x[c("cle", "situation", "id_garantie_souscrite", "sans_famille", "membres", "conjoint_couvert", "enfants")]),
              list(data.frame(cle = c("DC3", "DC4", "SI5|GS2", "SI6|GS2", "SI7|GS2"),
                              situation = c("dossier_sans_rente", "dossier_sans_rente", "instruction_pendante", "instruction_pendante",
                                            "instruction_absente"),
                              id_garantie_souscrite = "GS2", sans_famille = c(FALSE, TRUE, NA, NA, NA), membres = c("ME3", "", "", "", ""),
                              conjoint_couvert = c(NA, NA, TRUE, TRUE, TRUE), enfants = c(NA, NA, 2, 1, NA), stringsAsFactors = FALSE),
                   data.frame(cle = c("SI5|GS3", "SI6|GS3", "SI7|GS3"),
                              situation = c("instruction_pendante", "instruction_pendante", "instruction_absente"),
                              id_garantie_souscrite = "GS3", sans_famille = NA, membres = "", conjoint_couvert = c(FALSE, FALSE, FALSE),
                              enfants = c(2, 1, NA), stringsAsFactors = FALSE)))
# #332, rang 2a de B5f (spécification de B5f, § 3.3) : garde des poids du second moment. Les
# arguments de .rentes_calcul() passés par .rentes_constituer_calcul() (R4, rentes à constituer des
# deux garanties) sont relus par une copie de .rentes_constituer_calcul() dont l'appel est
# enregistré, puis rejoués avec la demande : un poids d'ouverture autre que 1 (rente_conjoint :
# 0,6 ; rente_education : 2 et 1,2 ; nombre moyen τ d'ouverture_ponderee, poids D13) : erreur
# interne ; mêmes rentes, poids ramenés à 1 : demande admise, sortie hors colonne identical() à
# celle de l'appel sans la demande
appels_r4 <- list()
env_r4 <- new.env(parent = b2_ns)
env_r4$.rentes_calcul <- function(...) { appels_r4[[length(appels_r4) + 1L]] <<- list(...); b2_ns$.rentes_calcul(...) }
f_r4 <- b2_ns$.rentes_constituer_calcul
environment(f_r4) <- env_r4
cp_r4 <- canoniser_plan(e_r4$plan)
rt_r4 <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp_r4$tables), e_r4$tables,
                               b2_ns$.usages_exiges(b2_ns$.postes_plan(cp_r4, cat4), cp_r4, cat4))
for (g in GAR_RENTES) invisible(f_r4(vue_r4, cp_r4, rt_r4$tables, cat4, g, "rentes_a_constituer"))
garde_m2 <- lapply(appels_r4, function(x) {
  err <- tryCatch({ do.call(b2_ns$.rentes_calcul, c(x, list(second_moment = TRUE))); "aucune erreur" }, error = function(e)
    grepl("^erreur interne de provie : \\.rentes_calcul\\(\\) : second moment demand.{1,8} sous un poids d'ouverture", conditionMessage(e)))
  x$constituer$rentes$poids <- rep(1, nrow(x$constituer$rentes))
  y1 <- do.call(b2_ns$.rentes_calcul, c(x, list(second_moment = TRUE)))
  y0 <- do.call(b2_ns$.rentes_calcul, x)
  list(erreur = err,
       admis = identical(y1$rentes[names(y1$rentes) != "moment2_futurs"], y0$rentes) && all(y1$rentes$moment2_futurs >= 0))
})
verifier_egal("#332 (§ 3.3), garde : R4, rentes à constituer (rente_conjoint, rente_education) : un poids d'ouverture autre que 1 sous la demande du second moment : erreur interne ; poids ramenés à 1 : demande admise, sortie hors colonne identical()",
              list(length(appels_r4), lapply(appels_r4, function(x) any(x$constituer$rentes$poids != 1)),
                   lapply(garde_m2, function(x) x$erreur), lapply(garde_m2, function(x) x$admis)),
              list(2L, list(TRUE, TRUE), list(TRUE, TRUE), list(TRUE, TRUE)))
# Garde, cas un par un (réponse d'actuary, Q1) sur l'appel de rente_conjoint, poids ramenés à 1
# puis un seul poids altéré : τ = 1,2 (nombre moyen d'ouverture_ponderee) refusé ; poids nul
# (conjoint non couvert, conjoint_couvert FALSE) refusé : refus VOULU, limite visée de B4b
# (docs/specifications/b4b-rentes-a-constituer-v1.md, l. 259 : aléa de processus non défini sous
# ouverture_ponderee), et non un mélange de Bernoulli admis ; poids NA refusé (lecture %in% 1)
garde_un <- function(p) {
  x <- appels_r4[[1L]]
  x$constituer$rentes$poids <- rep(1, nrow(x$constituer$rentes))
  x$constituer$rentes$poids[1L] <- p
  tryCatch({ do.call(b2_ns$.rentes_calcul, c(x, list(second_moment = TRUE))); "aucune erreur" }, error = function(e)
    grepl("^erreur interne de provie : \\.rentes_calcul\\(\\) : second moment demand.{1,8} sous un poids d'ouverture", conditionMessage(e)))
}
verifier_egal("#332, garde : un seul poids d'ouverture altéré : τ = 1,2 refusé ; 0 (conjoint non couvert, refus voulu, B4b l. 259) refusé ; NA refusé ; 1 admis",
              list(garde_un(1.2), garde_un(0), garde_un(NA_real_), garde_un(1)), list(TRUE, TRUE, TRUE, "aucune erreur"))
pop_316 <- which(b2_ns$.population_d03d(vue_r4$ctx))
verifier_egal("#316, § 3 : .population_d03d() = sinistres de DC4 (S2a sans famille), SI5, SI6 (S3a) et SI7 (S3b, D13 sous H) : une seule implémentation des situations",
              as.character(b2_ns$valeurs_vue(vue_r4, "sinistres", "id_sinistre"))[pop_316], c("SI4", "SI5", "SI6", "SI7"))
# valeurs en dur (package, R 4.3.3), recalculées par chemin2_316() ; v_si3 : SI3 rendu non instruit, v_si7 : SI7 de
# construite-rentes-01 (rente_conjoint, rente_education), sur CT1 puis sur un contrat résilié (#450)
v_si7 <- c(`SI7|CT1|GS2` = 163911.2283394524, `SI7|CT1|GS3` = 142193.3780481503, `SI7|resilie|GS2` = 137819.8149351875,
           `SI7|resilie|GS3` = 128506.4497352477)
v_si3 <- c(`SI3|GS2` = 218371.7865330895, `SI3|GS3` = 152783.9916961247)
v_r4 <- c(DC1 = 310869.1612544446, DC3 = 350144.9446024489, DC4 = 266996.6576079470, `SI5|GS2` = 319031.3975140494,
          `SI6|GS2` = 140208.2537823684, `SI7|GS2` = 295292.5779010140, DE2 = 91123.0250227096,
          `SI5|GS3` = 237631.5400776698, `SI6|GS3` = 128587.4404097042,
          `SI7|GS3` = 139239.7471526196)
x1378 <- lapply(GAR_RENTES, function(g) { x <- p_r4[p_r4$garantie == g, , drop = FALSE]; list(x$poste, x$montant, x$nombre_dossiers) })
verifier_egal("#316, § 4.11, critère 4 : R4, totaux par garantie et par poste (rente_conjoint : rentes_a_constituer 1 682 542,9926622724, six unités ; rente_education : rentes_a_constituer 596 581,7526627033, rentes_en_service 160 306,2991401958, arrerages_echus 2 948,7791666667, total 759 836,8309695657) ; tardifs (#328) : 0, aucun dossier (N̂ = 0)",
              Map(function(z, k) { z[[2L]] <- z[[2L]][-k]; z }, x1378, list(c(1L, 3L, 4L), 4L)),
              list(list(c("arrerages_echus", "rentes_a_constituer", "rentes_en_service", "tardifs", "total"),
                        c(1682542.9926622724, 1682542.9926622724), c(0L, 6L, 0L, 0L, 6L)),
                   list(c("arrerages_echus", "rentes_a_constituer", "rentes_en_service", "tardifs", "total"),
                        c(2948.7791666667, 596581.7526627033, 160306.2991401958, 759836.8309695657), c(1L, 4L, 1L, 0L, 5L))),
              tolerance = 1e-10)
# zéros exacts par construction (cellules sans dossier : somme vide ; tardifs : nombre nul, montant affecté à 0)
verifier_egal("#316, § 4.11, critère 4 : R4 : arrerages_echus, rentes_en_service et tardifs de rente_conjoint, tardifs de rente_education à 0 exact",
              c(x1378[[1L]][[2L]][c(1L, 3L, 4L)], x1378[[2L]][[2L]][4L]), c(0, 0, 0, 0))
verifier_egal("#316, § 4.8 : R4, une ligne de dossiers par unité : situation (etat), date d'entrée (saisie de la rente, ouverture du dossier, déclaration du sinistre), méthode du champ, statut (exact sous famille connue, jugement_expert sous ouverture_ponderee), codes D03d et D13 ; montants en dur",
              list(d_r4$id_dossier, d_r4$etat, format(d_r4$date_entree_etat), d_r4$methode, d_r4$statut_resultat, d_r4$hypotheses_defaut,
                   d_r4$montant),
              list(names(v_r4),
                   c("rente_non_ouverte", "dossier_sans_rente", "dossier_sans_rente", "instruction_pendante", "instruction_pendante",
                     "instruction_absente", "rente_non_ouverte", "instruction_pendante", "instruction_pendante", "instruction_absente"),
                   c("2025-12-20", "2025-11-05", "2025-10-06", "2025-11-25", "2025-10-10", "2025-08-20", "2025-12-28", "2025-11-25",
                     "2025-10-10", "2025-08-20"),
                   rep(c("vap_rente_reconstituee", "vap_rente_reconstituee", "ouverture_ponderee", "ouverture_ponderee", "ouverture_ponderee",
                         "ouverture_ponderee", "vap_rente_reconstituee", "ouverture_ponderee", "ouverture_ponderee", "ouverture_ponderee")),
                   c("exact", "exact", rep("jugement_expert", 4L), "exact", rep("jugement_expert", 3L)),
                   c("", "", "D03d", "", "D03d", "D13", "", "", "D03d", "D13"),
                   unname(v_r4[d_r4$id_dossier])), tolerance = 1e-10)
# second chemin (R de base, sans provie) : rente mensuelle, termes trimestriels échus, survie
# L(t)/L(A) sur les veilles des anniversaires (répartition uniforme, durées exact_exact), q de la
# table fictive par génération (b4_tables_rentes(), par sa formule), revalorisation de 1 % au
# 1er janvier de (max(A, début), p], frais 3 % (futurs) et 1 % (échus, valeur nominale),
# actualisation au taux du tarif 1,25 % ; enfant : service certain, paliers 0,10 / 0,15 / 0,20,
# études jusqu'à 26 ans ; enfant fictif : mélange uniforme sur 0:17, naissance survenance - a ans
chemin2_316 <- local({
  an <- function(d) as.POSIXlt(d)$year + 1900L
  mo <- function(d) as.POSIXlt(d)$mon + 1L
  premier <- function(y, m) as.Date(sprintf("%04d-%02d-01", y + (m - 1L) %/% 12L, (m - 1L) %% 12L + 1L))
  anniv <- function(nai, k) { x <- as.POSIXlt(nai); as.Date(sprintf("%04d-%02d-%02d", x$year + 1900L + k, x$mon + 1L, x$mday)) }
  age_rev <- function(nai, d) { a <- an(d) - an(nai); if (format(d, "%m%d") < format(nai, "%m%d")) a - 1L else a }
  duree <- function(a, b) {
    s <- 0
    for (y in an(a):an(b)) {
      f <- as.numeric(as.Date(sprintf("%04d-12-31", y))); d0 <- as.numeric(as.Date(sprintf("%04d-12-31", y - 1L)))
      j <- min(as.numeric(b), f) - max(as.numeric(a), d0)
      if (j > 0) s <- s + j / (f - d0)
    }
    s
  }
  survie <- function(nai, sexe, t) {
    if (is.na(sexe)) return(rep(1, length(t)))
    b <- if (sexe == "F") 1e-5 else 2e-5
    k0 <- age_rev(nai, A316)
    q <- c(0.8 * pmin(1, (1 - exp(-(2e-4 + b * 1.1^(0:109)))) * 0.99^(an(nai) - 1950)), 1)[(k0:110) + 1L]
    grille <- vapply(k0:111, function(k) as.numeric(anniv(nai, k)) - 1, 0)
    L <- function(x) {
      k <- pmin(findInterval(x, grille, rightmost.closed = TRUE), length(q))
      s <- vapply(seq_along(x), function(i) duree(as.Date(grille[k[i]]), as.Date(x[i])) /
                    duree(as.Date(grille[k[i]]), as.Date(grille[k[i] + 1L])), 0)
      c(1, cumprod(1 - q))[k] * (1 - s * q[k])
    }
    L(t) / L(as.numeric(A316))
  }
  valeur <- function(tr, nai, sexe, effet, poids, rv) {
    horizon <- if (is.na(sexe)) Inf else as.numeric(anniv(nai, 111)) - 1
    lignes <- NULL
    for (r in seq_len(nrow(tr))) {
      p <- premier(an(tr$debut[r]), mo(tr$debut[r]))
      if (p < tr$debut[r]) p <- premier(an(p), mo(p) + 1L)
      while (as.numeric(p) < as.numeric(tr$fin[r]) && as.numeric(p) <= horizon) {
        lignes <- rbind(lignes, data.frame(rang = r, p = as.numeric(p)))
        p <- premier(an(p), mo(p) + 1L)
      }
    }
    ancre <- max(as.numeric(A316), as.numeric(effet))
    m <- tr$montant[lignes$rang] / 12 * vapply(lignes$p, function(x) rv^max(0, an(as.Date(x)) - an(as.Date(ancre))), 0)
    S <- survie(nai, sexe, pmax(lignes$p - 1, as.numeric(A316)))
    per <- (an(as.Date(lignes$p)) * 12L + mo(as.Date(lignes$p)) - 1L) %/% 3L
    cle <- paste(lignes$rang, per)
    tot <- 0
    for (k in unique(cle)) {
      j <- which(cle == k)
      date <- premier((per[j[1L]] * 3L) %/% 12L, (per[j[1L]] * 3L) %% 12L + 4L) - 1
      tot <- tot + if (date <= A316) sum(m[j]) * 1.01 else sum(m[j]) * 1.03 * mean(S[j]) * 1.0125^(-duree(A316, date))
    }
    poids * tot
  }
  conj <- function(nai, sexe, surv, salaire, poids, rv = 1.01) {
    d <- premier(an(surv), mo(surv) + 1L)
    valeur(data.frame(debut = d, fin = as.Date(Inf), montant = 0.20 * salaire), nai, sexe, d, poids, rv)
  }
  enfant <- function(nai, surv, salaire, poids, rv = 1.01) {
    d <- premier(an(surv), mo(surv) + 1L)
    fin <- anniv(nai, 26)
    b <- sort(unique(c(as.numeric(d), as.numeric(c(anniv(nai, 12), anniv(nai, 18))))))
    b <- b[b >= as.numeric(d) & b < as.numeric(fin)]
    tr <- data.frame(debut = as.Date(b), fin = as.Date(c(b[-1L], as.numeric(fin))))
    tr$montant <- vapply(tr$debut, function(x) { a <- age_rev(nai, as.Date(x)); salaire * if (a <= 11) 0.10 else if (a <= 17) 0.15 else 0.20 }, 0)
    valeur(tr, nai, NA, d, poids, rv)
  }
  fictif <- function(surv, salaire, poids, rv = 1.01) sum(vapply(0:17, function(a) enfant(anniv(surv, -a), surv, salaire, poids / 18, rv), 0))
  function() {
    c(DC1 = conj(D("1962-06-15"), "F", D("2025-12-05"), 50000, 1), DC3 = conj(D("1970-01-20"), "F", D("2025-10-12"), 45000, 1),
      DC4 = conj(D("1968-02-02"), "F", D("2025-09-20"), 36000, 1),
      `SI5|GS2` = conj(D("1975-07-07"), "M", D("2025-11-15"), 42000, 1),
      `SI6|GS2` = conj(D("1961-08-08"), "F", D("2025-10-01"), 38000, 0.6),
      `SI7|GS2` = conj(D("1973-03-15"), "M", D("2025-08-10"), 41000, 1),
      DE2 = enfant(D("2012-05-10"), D("2025-12-08"), 40000, 1),
      `SI5|GS3` = fictif(D("2025-11-15"), 42000, 2), `SI6|GS3` = fictif(D("2025-10-01"), 38000, 1.2),
      `SI7|GS3` = fictif(D("2025-08-10"), 41000, 1.2),
      `SI3|GS2` = conj(D("1971-09-09"), "F", D("2025-10-12"), 45000, 0.6), `SI3|GS3` = fictif(D("2025-10-12"), 45000, 1.2),
      # SI7 de construite-rentes-01, sur CT1 (revalorisation de 1 %) et sur un contrat résilié (aucune)
      `SI7|CT1|GS2` = conj(D("1969-06-06"), "M", D("2025-06-01"), 42000, 0.6), `SI7|CT1|GS3` = fictif(D("2025-06-01"), 42000, 1.2),
      `SI7|resilie|GS2` = conj(D("1969-06-06"), "M", D("2025-06-01"), 42000, 0.6, 1),
      `SI7|resilie|GS3` = fictif(D("2025-06-01"), 42000, 1.2, 1))
  }
})
verifier_egal("#316, § 4.11, critère 4 : second chemin en R de base, sans provie (conjoints de famille connue et fictifs aux poids 1 et 0,6 ; enfant reconstitué au palier ; enfants fictifs, mélange exact sous les poids 2, 1,2, 1,2 ; SI3 non instruit et SI7 de construite-rentes-01, #450) = valeurs en dur, à 1e-10 relatif",
              chemin2_316(), c(v_r4, v_si3, v_si7), tolerance = 1e-10)
# § 4.6 : Σ valeur_actuelle = poste ; valeur_actuelle = flux x probabilite x actualisation ; lignes
# échues pondérées (probabilité < 1 sous un poids < 1) ; échéancier à clé (cle, poste, date,
# type_flux) non unique sous le mélange
ech_r4 <- r_r4$echeanciers[r_r4$echeanciers$poste == "rentes_a_constituer", , drop = FALSE]
verifier_egal("#316, § 4.6 : R4 : somme des valeur_actuelle = montant du poste (deux garanties) ; valeur_actuelle = flux x probabilite x actualisation à 1e-12 ; ligne échue de SI6 (rente_conjoint) de probabilité 0,6 ; clé non unique sous le mélange (enfants fictifs)",
              list(max(abs(ech_r4$valeur_actuelle - ech_r4$flux * ech_r4$probabilite * ech_r4$actualisation) / pmax(1, abs(ech_r4$valeur_actuelle))) <= 1e-12,
                   unique(ech_r4$probabilite[ech_r4$cle == "SI6|GS2" & ech_r4$date <= A316]),
                   anyDuplicated(paste(ech_r4$cle, ech_r4$poste, ech_r4$date, ech_r4$type_flux)) > 0L),
              list(TRUE, 0.6, TRUE), tolerance = 1e-12)
for (g in GAR_RENTES) {
  # zero_compense : somme des valeur_actuelle sur montant du poste, moins 1, quotient de deux sommes flottantes
  verifier_egal(paste0("#316, § 4.6 : R4, ", g, " : somme des valeur_actuelle = montant du poste (écart relatif nul)"),
                sum(ech_r4$valeur_actuelle[ech_r4$garantie == g]) /
                  p_r4$montant[p_r4$garantie == g & p_r4$poste == "rentes_a_constituer"] - 1, 0, tolerance = 1e-12)
}
# pondération (mutants du poids) : D13 de valeur 0,5 divise SI7 par deux ; taux d'ouverture de
# rente_conjoint 0,3 divise SI6 (sous D03d) par deux, sans effet sur DC4 (S2a sans famille, poids
# 1) ni SI5 (situation récente) ; taux de rente_education 0,6 divise SI6 et SI7 (nombre d'enfants
# manquant) par deux, sans effet sur SI5 (deux enfants) ; D13 en signalement : SI7 hors population
var_316 <- function(f) {
  e <- entrees_couple(i_r4)
  e$plan <- f(e$plan)
  d <- calculer_couple(e)$dossiers
  d <- d[d$poste == "rentes_a_constituer", , drop = FALSE]
  stats::setNames(d$montant, d$id_dossier)
}
h13 <- function(p, v) {
  p$donnees$hypotheses <- lapply(p$donnees$hypotheses, function(h) { if (h$motif == "D13") h$valeur <- v; h })
  p
}
m_d13 <- var_316(function(p) h13(p, "0.5"))
m_tc <- var_316(function(p) { p$liens$rente_conjoint$deces$ouverture_rente$taux_ouverture$comptes_sociaux <- 0.3; p })
m_te <- var_316(function(p) { p$liens$rente_education$deces$ouverture_rente$taux_ouverture$comptes_sociaux <- 0.6; p })
m_s <- var_316(function(p) h13(p, "signalement"))
verifier_egal("#316, § 4.5 : poids d'ouverture : D13 0,5 (SI7 / 2) ; τ_conjoint 0,3 (SI6 / 2 ; DC4, SI5 inchangés) ; τ_education 0,6 (SI6, SI7 / 2 ; SI5 inchangé) ; D13 en signalement : SI7 hors population",
              list(m_d13[c("SI7|GS2", "SI7|GS3")] / v_r4[c("SI7|GS2", "SI7|GS3")],
                   m_tc[c("SI6|GS2", "DC4", "SI5|GS2")] / v_r4[c("SI6|GS2", "DC4", "SI5|GS2")],
                   m_te[c("SI6|GS3", "SI7|GS3", "SI5|GS3")] /
                     v_r4[c("SI6|GS3", "SI7|GS3", "SI5|GS3")],
                   any(grepl("^SI7", names(m_s)))),
              list(c(`SI7|GS2` = 0.5, `SI7|GS3` = 0.5), c(`SI6|GS2` = 0.5, DC4 = 1, `SI5|GS2` = 1),
                   c(`SI6|GS3` = 0.5, `SI7|GS3` = 0.5, `SI5|GS3` = 1), FALSE), tolerance = 1e-12)
# couple R2 (prévisionnel du § 4.10 : ≈ +244 568,6829, M9) : DR0014 et DR0015, rentes non ouvertes,
# montant reconstitué ; R1 et R3 : poste calculé à 0, aucune unité
r2_316 <- calculer_couple(entrees_couple(match("R2", COUPLES_REFERENCE$couple)))
p2_316 <- r2_316$provisions[r2_316$provisions$segmentation == "ensemble" & r2_316$provisions$poste %in% c("rentes_a_constituer", "total"), ]
d2_316 <- r2_316$dossiers[r2_316$dossiers$poste == "rentes_a_constituer", ]
verifier_egal("#316, § 4.10 : R2 : rentes_a_constituer de rente_education 244 568,6829078157 (DR0014 71 049,4103493225, DR0015 173 519,2725584932, rente_non_ouverte, méthode famille_connue:vap_rente_reconstituee), total 491 503,5120922986 avant #328, 556 337,13790066261 depuis (tardifs) ; rente_conjoint 0, total 9 119 317,3828626201 avant #328, 9 231 900,3391043395 depuis",
              list(p2_316$montant[-1L], p2_316$methode[p2_316$poste == "rentes_a_constituer"], d2_316$id_dossier, d2_316$montant, d2_316$etat),
              list(c(9231900.3391043395, 244568.68290781567, 556337.13790066261),
                   c("famille_connue:vap_rente_reconstituee;famille_inconnue:ouverture_ponderee", "famille_connue:vap_rente_reconstituee"),
                   c("DR0014", "DR0015"), c(71049.4103493225, 173519.2725584932), c("rente_non_ouverte", "rente_non_ouverte")),
              tolerance = 1e-10)
# zéro exact par construction (cellule sans dossier : somme vide)
verifier_egal("#316, § 4.10 : R2 : rentes_a_constituer de rente_conjoint nul exact", p2_316$montant[1L], 0)
# plan (§ 4.3) : poste exigé ; structure familiale par défaut exigée ; listes fermées ; liens
# exigés dès qu'une garantie de rente est au périmètre (lien_non_declare), domaine du taux tiré du
# catalogue (probabilité pour rente_conjoint, nombre >= 0 pour rente_education) ; frais des termes
# échus exigés ; loi de la structure égale à celle des postes
p316 <- function(f) { p <- b4_plan_rentes(A316, b4_tables_rentes(), b4_declarations_rentes_02(), "tous"); f(p) }
ref316 <- function(p) {
  r <- refus_de(valider_plan(p))
  if (is.null(r)) "valide" else list(r$motif, if (r$motif == "lien_non_declare") "lien" else r$attendu)
}
verifier_egal("#316, plan : poste absent (plan_incomplet) ; champ famille_inconnue absent ; structure_familiale absente ; sexe_conjoint et debut_service hors liste (plan_invalide) ; taux_chargement_psap absent ; liens absents (lien_non_declare) ; taux_ouverture 1,5 : refusé pour rente_conjoint, admis pour rente_education ; loi de la structure différente (plan_invalide) ; plan de R4 valide",
              lapply(list(
                p316(function(p) { p$postes$rente_conjoint$rentes_a_constituer <- NULL; p }),
                p316(function(p) { p$postes$rente_conjoint$rentes_a_constituer$famille_inconnue <- NULL; p }),
                p316(function(p) { p$postes$rente_conjoint$rentes_a_constituer$famille_inconnue$parametres$structure_familiale <- NULL; p }),
                p316(function(p) { p$postes$rente_conjoint$rentes_a_constituer$famille_inconnue$parametres$structure_familiale$sexe_conjoint <- "X"; p }),
                p316(function(p) { p$postes$rente_conjoint$rentes_a_constituer$famille_connue$parametres$debut_service <- "survenance"; p }),
                p316(function(p) { p$frais$rente_conjoint$rentes_a_constituer$comptes_sociaux$taux_chargement_psap <- NULL; p }),
                p316(function(p) { p$liens <- list(); p }),
                p316(function(p) { p$liens$rente_conjoint$deces$ouverture_rente$taux_ouverture$comptes_sociaux <- 1.5; p }),
                p316(function(p) { p$liens$rente_education$deces$ouverture_rente$taux_ouverture$comptes_sociaux <- 1.5; p }),
                p316(function(p) {
                  p$postes$rente_education$rentes_a_constituer$famille_inconnue$parametres$structure_familiale$loi_age_enfant <-
                    list(age = 0:9, probabilite = rep(0.1, 10L)); p }),
                p316(identity)), function(p) tryCatch(ref316(p), refus_provie = function(e) list(e$motif, e$attendu))),
              list(list("plan_incomplet", "postes$rente_conjoint$rentes_a_constituer"),
                   list("plan_incomplet", "postes$rente_conjoint$rentes_a_constituer$famille_inconnue"),
                   list("plan_incomplet", "postes$rente_conjoint$rentes_a_constituer$famille_inconnue$parametres$structure_familiale"),
                   list("plan_invalide", "postes$rente_conjoint$rentes_a_constituer$famille_inconnue$parametres$structure_familiale$sexe_conjoint"),
                   list("plan_invalide", "postes$rente_conjoint$rentes_a_constituer$famille_connue$parametres$debut_service"),
                   list("plan_incomplet", "frais$rente_conjoint$rentes_a_constituer$comptes_sociaux$taux_chargement_psap"),
                   list("lien_non_declare", "lien"),
                   list("plan_invalide", "liens$rente_conjoint$deces$ouverture_rente$taux_ouverture$comptes_sociaux"),
                   "valide",
                   list("plan_invalide", "postes$rente_education$rentes_a_constituer$famille_inconnue$parametres$structure_familiale$loi_age_enfant"),
                   "valide"))
# orchestration : lecteurs de assures.situation_familiale = garanties du champ famille_inconnue
# (domaine de vue_a_date(), .GARANTIES_DOSSIER_RENTE) ; un autre lecteur : erreur interne
k316 <- catalogue_garanties()
pp316 <- b2_ns$.postes_plan(canoniser_plan(e_r4$plan), k316)
k316_l <- k316
k316_l$lectures <- rbind(k316_l$lectures, data.frame(code_garantie = "rente_conjoint", poste = "rentes_en_service", composante = "",
                                                     table = "assures", colonne = "situation_familiale", stringsAsFactors = FALSE))
verifier_egal("#316 (constat C2 de l'audit de #116) : .lecteurs_famille() du plan de R4 : rente_conjoint, rente_education (= .GARANTIES_DOSSIER_RENTE, domaine de vue_a_date()) ; lecture ajoutée à rentes_en_service : erreur interne",
              list(b2_ns$.lecteurs_famille(pp316, k316), setequal(b2_ns$.lecteurs_famille(pp316, k316), b2_ns$.GARANTIES_DOSSIER_RENTE),
                   tryCatch(b2_ns$.lecteurs_famille(pp316, k316_l), error = function(e) startsWith(conditionMessage(e), "erreur interne"))),
              list(GAR_RENTES, TRUE, TRUE))
# reprise de #316 (avis d'actuary-approfondi, audit léger) : variantes de construite-rentes-02
var_base_316 <- function(f, plan = function(p) p) {
  e <- entrees_couple(i_r4)
  e$base <- f(e$base)
  e$plan <- plan(e$plan)
  calculer_couple(e)
}
mont_316 <- function(r) { d <- r$dossiers[r$dossiers$poste == "rentes_a_constituer", ]; stats::setNames(d$montant, d$id_dossier) }
# A1 : segmentation nature_contrat (forme des plans du capital décès) : les unités S3, sans dossier,
# rangées comme le dossier qu'elles désignent (contrat de la version) ; segment collectif_obligatoire
r_seg <- var_base_316(identity, function(p) {
  p$perimetre$segmentations <- list(nature_contrat = list(regle = "nature_contrat", segment_non_determine = "non_determine")); p })
c_seg <- r_seg$provisions[r_seg$provisions$poste == "rentes_a_constituer" & r_seg$provisions$segmentation == "nature_contrat", ]
s_seg <- r_seg$donnees$segments[grepl("|", r_seg$donnees$segments$id_dossier, fixed = TRUE), ]
verifier_egal("#316 (A1) : R4 sous la segmentation nature_contrat : cellules collectif_obligatoire égales aux postes (6 et 4 unités) ; segments des six unités S3 (contrat CT1)",
              list(c_seg$segment, c_seg$montant, c_seg$nombre_dossiers, sort(s_seg$id_dossier, method = "radix"), unique(s_seg$id_contrat)),
              list(rep("collectif_obligatoire", 2L), c(1682542.9926622724, 596581.7526627033), c(6L, 4L),
                   c("SI5|GS2", "SI5|GS3", "SI6|GS2", "SI6|GS3", "SI7|GS2",
                     "SI7|GS3"), "CT1"), tolerance = 1e-10)
# #424 : dossier d'une autre garantie d'identifiant égal à la clé composite d'une rente à constituer
an_424 <- function(p) { p$perimetre$segmentations <- list(an = list(regle = "annee_survenance")); p }
r_424 <- lapply(list(identity, function(b) {
  for (t in names(b)) if ("id_dossier" %in% names(b[[t]])) b[[t]]$id_dossier[b[[t]]$id_dossier %in% "DE11"] <- "SI5|GS2"
  b
}), var_base_316, an_424)
verifier_egal("#424 : R4, DE11 (rente_education) renommé SI5|GS2, segmentation annee_survenance : provisions de la base non renommée (avant : 319 031,40 € de SI5 passaient du segment 2025 au segment 2019)",
              r_424[[2L]]$provisions, r_424[[1L]]$provisions)
# ouverture programmée (avis d'actuary, Q1 ; audit C3) : ouverture_service n'est pas programmable ;
# variante extraction = arrêté = 2025-12-31, K10 retiré, EV1 saisi le 2025-12-20 (effet 2026-01-01) :
# date d'effet postérieure à l'extraction, D02c (ligne refusée) : postes de rente_conjoint arrêtés
r_ouv <- var_base_316(function(b) {
  b$extraction$date_extraction <- A316
  b$sinistres <- b$sinistres[b$sinistres$id_sinistre != "SI10", ]
  b$affiliations <- b$affiliations[b$affiliations$id_assure != "AS10", ]
  b$assures <- b$assures[b$assures$id_assure != "AS10", ]
  b$evenements$date_saisie[b$evenements$id_evenement == "EV1"] <- D("2025-12-20")
  b
})
p_ouv <- r_ouv$provisions[r_ouv$provisions$segmentation == "ensemble" & r_ouv$provisions$poste == "rentes_a_constituer", ]
verifier_egal("#316 (Q1, C3) : ouverture_service de RC1 d'effet postérieur à l'extraction (variante à l'extraction) : rentes_a_constituer de rente_conjoint arrêté (D02c, EV1) ; rente_education calculée, inchangée",
              list(p_ouv$statut_calcul, p_ouv$motif_arret, p_ouv$montant[2L]),
              list(c("arrete", "calcule"), c("D02c", NA), 596581.7526627033), tolerance = 1e-10)
# S2a « sans famille » par garantie (avis d'actuary, Q5) : un membre du lien de la garantie sans
# droit (concubin, non couvert par marie_pacs) laisse DC3 « avec famille », montant nul, restitué ;
# un enfant seul dans la famille de SI4 laisse DC4 « sans famille » pour rente_conjoint (poids 1)
r_q5 <- var_base_316(function(b) {
  b$famille$lien[b$famille$id_membre == "ME3"] <- "concubin"
  b$famille <- rbind(b$famille, within(b$famille[b$famille$id_membre == "ME2", ], {
    id_membre <- "ME4"; id_assure <- "AS4"; id_sinistre <- "SI4"; date_naissance <- D("2000-01-01"); date_saisie <- D("2025-10-02") }))
  b
})
d_q5 <- r_q5$dossiers[r_q5$dossiers$poste == "rentes_a_constituer" & r_q5$dossiers$id_dossier %in% c("DC3", "DC4"), ]
verifier_egal("#316 (Q5) : DC3 (concubin hors de conjoint_vise) : famille connue, montant 0, restitué ; DC4 (famille d'un seul enfant) : sans famille pour rente_conjoint, montant inchangé (266 996,6576079470)",
              list(d_q5$id_dossier, d_q5$methode, d_q5$montant[-1L]),
              list(c("DC3", "DC4"), c("vap_rente_reconstituee", "ouverture_ponderee"), 266996.6576079470), tolerance = 1e-10)
# zéro exact par construction (famille connue sans rente : aucune ligne d'échéancier)
verifier_egal("#316 (Q5) : DC3 (concubin hors de conjoint_vise) : montant 0 exact", d_q5$montant[1L], 0)
# mutants du poids (audit C2) : S3 de rente_conjoint de situation récente non couverte (AS5 en
# divorce) : montant 0, poste 1 363 511,5951482230 ; S2a sans famille de rente_education (dossier
# DE4 de SI4, sans famille) : poids max(1 ; τ = 1,2) = 1,2, max(1 ; 0,6) = 1 sous τ = 0,6
r_div <- var_base_316(function(b) { b$assures$situation_familiale[b$assures$id_assure == "AS5"] <- "divorce"; b })
de4 <- function(b) {
  b$dossiers <- rbind(b$dossiers, within(b$dossiers[b$dossiers$id_dossier == "DC4", ], { id_dossier <- "DE4"; id_garantie_souscrite <- "GS3" }))
  b
}
r_de4 <- var_base_316(de4)
r_de4b <- var_base_316(de4, function(p) { p$liens$rente_education$deces$ouverture_rente$taux_ouverture$comptes_sociaux <- 0.6; p })
verifier_egal("#316 (C2) : AS5 divorcé : SI5|GS2 0, poste de rente_conjoint 1 363 511,5951482230 ; DE4 (S2a sans famille, rente_education) : 122 243,8803881408 sous τ = 1,2 (second chemin en R de base : fictif(2025-09-20, 36 000, 1,2)) (poids 1,2), rapport 1 / 1,2 sous τ = 0,6 (poids 1)",
              list(r_div$provisions$montant[r_div$provisions$garantie == "rente_conjoint" & r_div$provisions$poste == "rentes_a_constituer" &
                                              r_div$provisions$segmentation == "ensemble"],
                   mont_316(r_de4)[["DE4"]], mont_316(r_de4b)[["DE4"]] / mont_316(r_de4)[["DE4"]]),
              list(1363511.5951482230, 122243.8803881408, 1 / 1.2), tolerance = 1e-10)
# zéro exact par construction (probabilité 0 sur toutes les lignes, poids d'ouverture nul : valeur actuelle = flux x 0)
verifier_egal("#316 (C2) : AS5 divorcé : SI5|GS2 à 0 exact", mont_316(r_div)[["SI5|GS2"]], 0)
# forme retenue par architect (question 9) : .POSTE_RENTES_A_CONSTITUER est un poste du catalogue
# qui porte famille_inconnue:ouverture_ponderee pour chaque garantie de .GARANTIES_DOSSIER_RENTE
verifier("#316 (question 9) : .POSTE_RENTES_A_CONSTITUER porte famille_inconnue:ouverture_ponderee au catalogue pour chaque garantie de .GARANTIES_DOSSIER_RENTE",
         all(vapply(b2_ns$.GARANTIES_DOSSIER_RENTE, function(g) {
           l <- k316$postes[k316$postes$code_garantie == g & k316$postes$poste == b2_ns$.POSTE_RENTES_A_CONSTITUER, , drop = FALSE]
           nrow(l) == 1L && {
             m <- b2_ns$methodes_poste(l$methodes, l$poste, "methodes", l$composantes)
             any(m$champ == "famille_inconnue" & m$methode == "ouverture_ponderee")
           }
         }, NA)))

section("rentes à constituer : décès non instruit sans dossier deces ni dossier de rente (audit de #430 ; défaut né de #316)")
# construite-rentes-01 n'a aucun dossier deces : la version n'est lue que par la couverture
non_instruit_01 <- function(id) {
  b <- b4_base_construite_rentes_01()
  b$sinistres$date_instruction[b$sinistres$id_sinistre == id] <- D(NA)
  d <- b$dossiers$id_dossier[b$dossiers$id_sinistre == id]
  r <- b$rentes$id_rente[b$rentes$id_dossier %in% d]
  for (t in c("dossiers", "rentes", "beneficiaires", "evenements", "prestations")) {
    x <- b[[t]]
    k <- x$id_dossier %in% d
    if ("id_rente" %in% names(x)) k <- k | x$id_rente %in% r
    b[[t]] <- x[!k, ]
  }
  b
}
situations_01 <- function(b) {
  v <- b2_ns$vue_a_date(b, A4, b4_declarations_mesure(), b4_conventions_mesure())
  lapply(GAR_RENTES, function(g) { x <- situations_poste(v, g); paste(x$cle, x$situation, x$id_garantie_souscrite) })
}
verifier_egal("SI7 (CT1), SI2 (CT2, sans rente d'éducation) et SI7 sans affiliation (aucune version) non instruits : situations, ou aucune, sans erreur",
              list(situations_01(non_instruit_01("SI7")), situations_01(non_instruit_01("SI2")),
                   situations_01({ b <- non_instruit_01("SI7"); b$affiliations <- b$affiliations[b$affiliations$id_assure != "AS7", ]; b })),
              list(list("SI7|GS2 instruction_pendante GS2", "SI7|GS3 instruction_pendante GS3"),
                   list("SI2|GS4 instruction_pendante GS4", character(0)), list(character(0), character(0))))
# plan de R3 et D03d déclaré (AS7 sans situation de famille) ; rentes à constituer recalculées par un second chemin
# (actuary, hors du dépôt), totaux visés par le mainteneur le 25 décembre 2026
plan_ni <- function(exclure = character(0)) plan_r3({
  d <- b4_declarations_rentes()
  d$seuils$d03d_mois <- 24L
  d$hypotheses <- c(d$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r) list(motif = "D03d", referentiel = r, poste = "tous", valeur = "regle")))
  # familles pour lesquelles D02a est déclaré `exclure` (aucune : D02a non déclaré)
  if (length(exclure)) d$exclusions <- lapply(b2_ns$FAMILLES_CALCUL, function(f) list(motif = "D02a", famille = f, action = if (f %in% exclure) "exclure" else "conserver"))
  d
}, garanties = GAR_RENTES)
r_ni <- calc_r3(non_instruit_01("SI7"), plan_ni())
verifier_egal("SI7 non instruit : rentes à constituer et totaux des deux garanties, une unité de plus chacune ; rentes en service de R3 inchangées",
              { p <- r_ni$provisions; p <- p[p$segmentation == "ensemble", ]
                f <- function(poste, c1 = "montant") p[[c1]][match(paste(GAR_RENTES, poste), paste(p$garantie, p$poste))]
                list(f("rentes_a_constituer"), f("rentes_en_service"), f("total"), f("rentes_a_constituer", "nombre_dossiers")) },
              list(c(163911.2283394524, 142193.3780481503), c(1295855.2827524482, 863930.2784785992), c(1479272.1360919008, 1012486.6565267495), c(1L, 1L)),
              tolerance = TOL4)

section("rentes à constituer : versions de couverture exclue écartées (#439 ; spécification de B6b, § 8.2), une unité par version restante (#450)")
# SI7 non instruit, AS7 affilié à plusieurs contrats, copies CT8 et CT9 de CT1 ; `fin` : copies à date de fin
# antérieure à l'effet (D02a, `exclure` déclaré : contrat, donc versions, de couverture exclue)
affilier_439 <- function(contrats, fin = character(0), assure = "AS7", b = non_instruit_01("SI7")) {
  for (ct in setdiff(contrats, "CT1")) {
    x <- b$contrats[b$contrats$id_contrat == "CT1", ]
    x$id_contrat <- ct
    if (ct %in% fin) x[, c("date_fin", "motif_fin", "date_saisie_fin")] <- list(D("2009-06-30"), "resiliation_adherent", D("2010-01-10"))
    b$contrats <- rbind(b$contrats, x)
    for (t in c("garanties_souscrites", "parametres")) {
      x <- b[[t]][b[[t]]$id_garantie_souscrite %in% c("GS2", "GS3"), ]
      x$id_garantie_souscrite <- paste(x$id_garantie_souscrite, ct, sep = "_")
      if (t == "garanties_souscrites") x$id_contrat <- ct
      b[[t]] <- rbind(b[[t]], x)
    }
  }
  k <- which(b$affiliations$id_assure == assure)
  x <- b$affiliations[rep(k, length(contrats)), ]
  x$id_contrat <- contrats
  x$id_affiliation <- paste(x$id_affiliation, contrats, sep = "_")
  b$affiliations <- rbind(b$affiliations[-k, ], x)
  b
}
b_439 <- list(deux = affilier_439(c("CT1", "CT9")), une = affilier_439(c("CT1", "CT9"), "CT9"), zero = affilier_439(c("CT8", "CT9"), c("CT8", "CT9")))
toutes_439 <- b2_ns$FAMILLES_CALCUL
r_439 <- list(deux = calc_r3(b_439$deux, plan_ni()), autre_famille = calc_r3(b_439$une, plan_ni("triangle")), une = calc_r3(b_439$une, plan_ni(toutes_439)),
              zero = calc_r3(b_439$zero, plan_ni(toutes_439)))
cel_439 <- function(r, c1) {
  p <- r$provisions[r$provisions$segmentation == "ensemble", ]
  p[[c1]][match(outer(GAR_RENTES, c("rentes_a_constituer", "total"), paste), paste(p$garantie, p$poste))]
}
# CT9 résilié (exclu pour `triangle` seulement) : sa rente n'est pas revalorisée (contrat_resilie : taux futur nul), 137 819,81 et
# 128 506,45 (v_si7, second chemin)
deux_439 <- function(montants) list(montants, rep(NA_character_, 4L), c(2L, 2L, 9L, 4L))
verifier_egal("#439 et #450 : deux versions restantes (aucune exclue, ou une exclue pour `triangle` seulement) : deux unités de SI7, une de plus que sous une version (arrêt parametre_non_determine avant #450)",
              lapply(r_439[c("deux", "autre_famille")], function(r) lapply(c("montant", "motif_arret", "nombre_dossiers"), cel_439, r = r)),
              list(deux = deux_439(c(327822.4566789048, 284386.7560963006, 1643183.3644313532, 1154680.0345748998)),
                   autre_famille = deux_439(c(301731.0432746399, 270699.8277833980, 1617091.9510270881, 1140993.1062619970))), tolerance = TOL4)
verifier_egal("#439 : une version restante, l'autre exclue pour `engagement` (D02a `exclure`) : SI7 valorisé, valeurs en dur (rente_conjoint 163 911,23, total 1 479 272,14 ; rente_education 142 193,38, total 1 012 486,66)",
              list(cel_439(r_439$une, "montant"), cel_439(r_439$une, "motif_arret"), cel_439(r_439$une, "nombre_dossiers")),
              list(c(163911.2283394524, 142193.3780481503, 1479272.1360919008, 1012486.6565267495), rep(NA_character_, 4L), c(1L, 1L, 8L, 3L)), tolerance = TOL4)
verifier_egal("#439 et #454 : une version restante : provisions, dossiers et échéanciers identical() à ceux de la base sans le contrat exclu ; indicateurs de même, plus une ligne unite_couverture_exclue par garantie, l'unité de CT9",
              { i <- r_439$une$indicateurs; k <- i$regle %in% "unite_couverture_exclue"; sans <- i[!k, ]; rownames(sans) <- NULL
                list(vapply(c("provisions", "dossiers", "echeanciers"), function(x) identical(r_439$une[[x]], r_ni[[x]]), NA, USE.NAMES = FALSE),
                     identical(sans, r_ni$indicateurs), paste(i$garantie, i$detail)[k]) },
              list(rep(TRUE, 3L), TRUE, c("rente_conjoint id_dossier=SI7|GS2_CT9", "rente_education id_dossier=SI7|GS3_CT9")))
verifier_egal("#439 : aucune version restante (deux exclues) : SI7 hors population, rentes à constituer à 0 (aucune unité), totaux en dur 1 315 360,91 et 870 293,28",
              list(cel_439(r_439$zero, "montant"), cel_439(r_439$zero, "motif_arret"), cel_439(r_439$zero, "nombre_dossiers")),
              list(c(0, 0, 1315360.9077524482, 870293.2784785992), rep(NA_character_, 4L), c(0L, 0L, 7L, 2L)), tolerance = TOL4)
# vue du plan, lecteurs de famille compris ; situations sans la famille (lecture de D03d) et pour `engagement`
vue_439 <- function(b, exclure) {
  p <- canoniser_plan(plan_ni(exclure))
  b2_ns$vue_a_date(b, A4, p$donnees, p$conventions, GAR_RENTES)
}
v_439 <- list(deux = vue_439(b_439$deux, character(0)), une = vue_439(b_439$une, toutes_439), zero = vue_439(b_439$zero, toutes_439))
versions_439 <- function(v, ...) {
  x <- situations_poste(v, "rente_conjoint", ...)
  paste(x$cle, x$versions, x$id_garantie_souscrite)
}
verifier_egal("#439 et #450 : versions de SI7, une ligne chacune : deux, une et aucune pour `engagement` ; deux sans famille ou pour une famille sans exclusion",
              list(lapply(v_439, versions_439, "engagement"), lapply(v_439, versions_439), versions_439(vue_439(b_439$une, "triangle"), "engagement")),
              { deux <- c("SI7|GS2 1 GS2", "SI7|GS2_CT9 1 GS2_CT9")
                list(list(deux = deux, une = "SI7|GS2 1 GS2", zero = character(0)),
                     list(deux = deux, une = deux, zero = c("SI7|GS2_CT8 1 GS2_CT8", "SI7|GS2_CT9 1 GS2_CT9")), deux) })
verifier_egal("#439 : population de D03d établie avant les exclusions : SI7 dans les trois cas, AS7 détecté au bilan de chaque calcul",
              list(lapply(v_439, function(v) as.character(b2_ns$valeurs_vue(v, "sinistres", "id_sinistre"))[b2_ns$.population_d03d(v$ctx)]),
                   lapply(r_439, function(r) r$donnees$controles$identifiants[r$donnees$controles$code == "D03d"])),
              list(list(deux = "SI7", une = "SI7", zero = "SI7"), list(deux = "AS7", autre_famille = "AS7", une = "AS7", zero = "AS7")))
# SI1, dossiers DC1 et DE1 sur CT1 : non instruit, CT1 exclu, AS1 affilié aussi à CT9, non exclu
b_439d <- affilier_439(c("CT1", "CT9"), assure = "AS1", b = b4_base_construite_rentes_01())
b_439d$sinistres$date_instruction[b_439d$sinistres$id_sinistre == "SI1"] <- D(NA)
v_439d <- vue_439(b_439d, character(0))
v_439d$exclu$engagement$contrats[b2_ns$valeurs_vue(v_439d, "contrats", "id_contrat") == "CT1"] <- TRUE
verifier_egal("#450 (M1510) : un dossier de la garantie sur une version exclue n'écarte que son contrat : SI1 a une unité pour CT9 (aucune sous #439)",
              list(b2_ns$garanties_couverture_exclue(v_439d, "engagement"), versions_439(v_439d, "engagement")), list(c("GS2", "GS3"), "SI1|GS2_CT9 1 GS2_CT9"))

section("rentes à constituer : une rente par contrat (#450 ; spécification de B4bs, § 1 ; M1510)")
# Variantes de construite-rentes-02 (couple R4) ; CT9, copie de CT1. Valeurs des unités : v_r4 et v_si3 (second chemin)
deces_si6 <- function(b) {
  x <- b$dossiers[b$dossiers$id_dossier == "DD7", ]
  x$id_dossier <- "DD6"
  x$id_sinistre <- "SI6"
  x$date_ouverture <- D("2025-10-15")
  b$dossiers <- rbind(b$dossiers, x)
  b
}
poser_450 <- function(b, table, cle, id, colonne, valeur) { b[[table]][[colonne]][b[[table]][[cle]] %in% id] <- valeur; b }
refuser_450 <- function(b, id) poser_450(b, "garanties_souscrites", "id_garantie_souscrite", id, "code_garantie", "zzz")
clore_450 <- function(b, contrat) {
  b$contrats[b$contrats$id_contrat == contrat, c("date_fin", "motif_fin", "date_saisie_fin")] <- list(D("2009-06-30"), "resiliation_adherent", D("2010-01-10"))
  b
}
non_instruit_si3 <- function(b) poser_450(b, "sinistres", "id_sinistre", "SI3", "date_instruction", D(NA))
exclure_450 <- function(motif, action = "exclure") function(p) {
  p$donnees$exclusions <- c(p$donnees$exclusions, lapply(b2_ns$FAMILLES_CALCUL, function(f) list(motif = motif, famille = f, action = action)))
  p
}
# dossier de rente `id` du sinistre `sinistre` sur GS2 ou sa copie, clos sans suite
dossier_clos <- function(b, id, sinistre, garantie = NULL) {
  if (!is.null(garantie)) {
    x <- b$dossiers[b$dossiers$id_dossier == "DC3", ]
    x[c("id_dossier", "id_sinistre", "id_garantie_souscrite")] <- list(id, sinistre, garantie)
    b$dossiers <- rbind(b$dossiers, x)
  }
  x <- b$evenements[1L, ]
  x[] <- lapply(x, function(z) { z[] <- NA; z })
  x[c("id_evenement", "id_dossier", "id_sinistre", "type_evenement", "motif")] <- list("EV450", id, sinistre, "cloture_dossier", "sans_suite")
  x$date_effet <- x$date_saisie <- D("2025-12-20")
  b$evenements <- rbind(b$evenements, x)
  b
}
deux_contrats <- function(assure) function(b) affilier_439(c("CT1", "CT9"), assure = assure, b = b)
# par garantie : montant, motif d'arrêt et nombre d'unités du poste (jamais le total) ; lignes d'indicateur de B4bs, garantie et
# détail, celles de unite_couverture_exclue (#454) précédées de « exclue »
poste_450 <- function(r) {
  p <- r$provisions[r$provisions$segmentation == "ensemble" & r$provisions$poste == "rentes_a_constituer", ]
  p <- p[match(GAR_RENTES, p$garantie), ]
  i <- r$indicateurs[r$indicateurs$regle %in% c("contrat_sans_dossier_rente", "unite_couverture_exclue"), ]
  list(p$montant, p$motif_arret, p$nombre_dossiers, paste0(ifelse(i$regle == "unite_couverture_exclue", "exclue ", ""), i$garantie, " ", i$detail, recycle0 = TRUE))
}
attendu_450 <- function(conjoint, education, n, lignes = character(0)) list(c(conjoint, education), rep(NA_character_, 2L), n, lignes)
# lignes unite_couverture_exclue (#454) attendues : clés de rente_conjoint, puis de rente_education
exclues_454 <- function(conjoint = "SI5|GS2", education = sub("GS2", "GS3", conjoint, fixed = TRUE))
  paste0("exclue ", rep(GAR_RENTES, c(length(conjoint), length(education))), " id_dossier=", c(conjoint, education))
# CT1 exclu dans R4 : toutes ses unités, dossiers de rente compris (S1 : DC1 ; S2a : DC3, DC4, DE2)
ct1_454 <- exclues_454(c("DC1", "DC3", "DC4", "SI5|GS2", "SI6|GS2", "SI7|GS2"), c("DE2", "SI5|GS3", "SI6|GS3", "SI7|GS3"))
avec_454 <- function(attendu, ...) { attendu[[4L]] <- exclues_454(...); attendu }
arret_450 <- function(motif) list(rep(NA_real_, 2L), rep(motif, 2L), rep(NA_integer_, 2L), character(0))
tous_450 <- attendu_450(1682542.9926622724, 596581.7526627033, c(6L, 4L))
r_450 <- list(reference = r_r4,
              sans_deces = var_base_316(deux_contrats("AS6")),
              deces_ct1 = var_base_316(function(b) deces_si6(deux_contrats("AS6")(b))),
              ct1_exclu = var_base_316(function(b) clore_450(deces_si6(deux_contrats("AS6")(b)), "CT1"), exclure_450("D02a")),
              ct9_exclu = var_base_316(function(b) clore_450(deces_si6(deux_contrats("AS6")(b)), "CT9"), exclure_450("D02a")))
verifier_egal("#450 : SI6 non instruit, CT1 et CT9 : une unité par contrat, avec ou sans dossier deces sur CT1 ; CT1 exclu (D02a) : l'unité de CT9 seule ; CT9 exclu : base de R4",
              lapply(r_450, poste_450),
              list(reference = tous_450, sans_deces = attendu_450(1822751.2464446408, 725169.1930724075, c(7L, 5L)),
                   deces_ct1 = attendu_450(1822751.2464446408, 725169.1930724075, c(7L, 5L)),
                   ct1_exclu = attendu_450(140208.2537823684, 128587.4404097042, c(1L, 1L), ct1_454), ct9_exclu = avec_454(tous_450, "SI6|GS2_CT9")), tolerance = 1e-10)
r_450b <- list(ct9 = var_base_316(function(b) non_instruit_si3(deux_contrats("AS3")(b))),
               ct1_exclu = var_base_316(function(b) clore_450(non_instruit_si3(deux_contrats("AS3")(b)), "CT1"), exclure_450("D02a")))
verifier_egal("#450 : SI3 non instruit, dossier de rente DC3 sur CT1 : il n'écarte que CT1, exclu ou non ; rente_conjoint : DC3 et SI3|GS2_CT9 ; rente_education, sans dossier : les deux contrats",
              c(lapply(r_450b, poste_450), list({ m <- mont_316(r_450b$ct9); m[c("DC3", grep("^SI3", names(m), value = TRUE))] })),
              list(ct9 = attendu_450(1900914.7791953619, 902149.7360549527, c(7L, 6L)),
                   ct1_exclu = attendu_450(218371.7865330895, 152783.9916961247, c(1L, 1L), append(ct1_454, "exclue rente_education id_dossier=SI3|GS3", 7L)),
                   c(DC3 = 350144.9446024489, `SI3|GS2_CT9` = 218371.7865330895, `SI3|GS3` = 152783.9916961247, `SI3|GS3_CT9` = 152783.9916961247)),
              tolerance = 1e-10)
r_450e <- list(si6_ct1 = var_base_316(function(b) dossier_clos(b, "DC6", "SI6", "GS2")),
               si6_deux = var_base_316(function(b) dossier_clos(deux_contrats("AS6")(b), "DC6", "SI6", "GS2")),
               si3_deux = var_base_316(function(b) dossier_clos(non_instruit_si3(deux_contrats("AS3")(b)), "DC3", "SI3")))
verifier_egal("#450 : dossier de rente clos sans suite sur CT1 : il écarte CT1, jamais CT9 : SI6 (DC6 clos) sur CT1 seul, puis sur CT1 et CT9 ; SI3 (DC3 clos) sur CT1 et CT9",
              lapply(r_450e, poste_450),
              list(si6_ct1 = attendu_450(1682542.9926622724 - 140208.2537823684, 596581.7526627033, c(5L, 4L)),
                   si6_deux = attendu_450(1682542.9926622724, 725169.1930724075, c(6L, 5L)),
                   si3_deux = attendu_450(1550769.8345929128, 902149.7360549527, c(6L, 6L))), tolerance = 1e-10)
# D03d : SI3, qui a un dossier de rente sur CT1 et une unité sur CT9, entre dans la population
conjoint_seul <- function(avec_d03d) function(p) {
  g <- "rente_conjoint"
  if (!avec_d03d) p$donnees$hypotheses <- Filter(function(x) x$motif != "D03d", p$donnees$hypotheses)
  p$perimetre$garanties <- g
  for (n in c("taux", "frais", "postes", "liens")) p[[n]] <- p[[n]][g]
  p$revalorisation$rentes <- p$revalorisation$rentes[g]
  p$tables$mortalite_handicape <- NULL
  p
}
recente_450 <- function(b) {
  k <- b$assures$id_assure %in% c("AS4", "AS6")
  b$assures$situation_familiale[k] <- "marie"
  b$assures$nombre_enfants_charge[k] <- 1L
  b$assures$date_situation_familiale[k] <- D("2025-01-01")
  b
}
base_d03d <- function(b) non_instruit_si3(deux_contrats("AS3")(recente_450(b)))
verifier_egal("#450 : rente_conjoint seule, AS4 et AS6 de situation récente, SI3 non instruit, DC3 sur CT1, aussi sur CT9 : D03d non déclarée, refus declaration_manquante (avant : 1 776 015,16) ; témoin sans CT9 : aucun refus ; déclarée : 1 994 386,95",
              list(tryCatch({ var_base_316(base_d03d, conjoint_seul(FALSE)); NA_character_ }, refus_provie = function(x) c(x$motif, grepl("motif = D03d", conditionMessage(x), fixed = TRUE))),
                   poste_450(var_base_316(function(b) non_instruit_si3(recente_450(b)), conjoint_seul(FALSE)))[[1L]][1L],
                   poste_450(var_base_316(base_d03d, conjoint_seul(TRUE)))[[1L]][1L]),
              list(c("declaration_manquante", "TRUE"), 1776015.1618505178, 1994386.9483836074), tolerance = 1e-10)
# décès instruit : rente du second contrat signalée, non valorisée
verifier_egal("#450 : décès instruit, second contrat sans dossier de rente : montants de R4 ; une ligne si la famille ouvre droit (SI3 : conjoint ; SI2 : enfant) ; aucune pour SI9, sans aucun dossier, que le bilan signale",
              lapply(c(SI3 = "AS3", SI2 = "AS2", SI9 = "AS9"), function(a) poste_450(var_base_316(deux_contrats(a)))),
              list(SI3 = attendu_450(1682542.9926622724, 596581.7526627033, c(6L, 4L), "rente_conjoint id_dossier=SI3|GS2_CT9"),
                   SI2 = attendu_450(1682542.9926622724, 596581.7526627033, c(6L, 4L), "rente_education id_dossier=SI2|GS3_CT9"),
                   SI9 = tous_450), tolerance = 1e-10)
r_450c <- var_base_316(deux_contrats("AS3"))$indicateurs
verifier_egal("#450 : ligne contrat_sans_dossier_rente : dernière du poste, sans valeur, dépassement ; second contrat exclu, ou dossier de rente clos sur ce contrat : aucune ligne",
              list({ x <- r_450c[r_450c$poste == "rentes_a_constituer", ]; unname(as.list(x[nrow(x), c("regle", "garantie", "valeur_regle", "valeur_retenue", "depassement")])) },
                   poste_450(var_base_316(function(b) clore_450(deux_contrats("AS3")(b), "CT9"), exclure_450("D02a")))[[4L]],
                   poste_450(var_base_316(function(b) dossier_clos(deux_contrats("AS3")(b), "DC3b", "SI3", "GS2_CT9")))[[4L]]),
              list(list("contrat_sans_dossier_rente", "rente_conjoint", NA_real_, NA_real_, TRUE), character(0), character(0)))
lignes_450 <- function(...) poste_450(var_base_316(...))[[4L]]
sans_naissance <- function(b, membre) poser_450(b, "famille", "id_membre", membre, "date_naissance", D(NA))
verifier_egal("#450 : condition de famille indéterminée : ligne ; SI2, enfant sans naissance, CT1 et CT9 ; SI9, un seul contrat, sans dossier, seul membre un enfant sans naissance (le bilan ne juge pas) ; SI3, rente temporaire sur CT9, conjoint sans naissance",
              list(lignes_450(function(b) sans_naissance(deux_contrats("AS2")(b), "ME2")),
                   lignes_450(function(b) {
                     x <- b$famille[b$famille$id_membre == "ME2", ]
                     x[c("id_membre", "id_assure", "id_sinistre")] <- list("ME9E", "AS9", "SI9")
                     x$date_naissance <- D(NA)
                     b$famille <- rbind(b$famille[!b$famille$id_sinistre %in% "SI9", ], x)
                     b
                   }),
                   lignes_450(function(b) {
                     b <- poser_450(sans_naissance(deux_contrats("AS3")(b), "ME3"), "garanties_souscrites", "id_garantie_souscrite", "GS2_CT9",
                                    "type_rente_conjoint", "temporaire")
                     x <- b$parametres[1L, ]
                     x[c("id_garantie_souscrite", "parametre", "valeur", "age_min", "age_max")] <- list("GS2_CT9", "age_terme", 65, NA, NA)
                     b$parametres <- rbind(b$parametres, x)
                     b
                   })),
              list("rente_education id_dossier=SI2|GS3_CT9", "rente_education id_dossier=SI9|GS3", "rente_conjoint id_dossier=SI3|GS2_CT9"))
verifier_egal("#450 : SI3 instruit, CT1 et CT9 : aucune ligne si SI3 est exclu (déclaré avant la survenance, D02a) ou si GS2_CT9 est de code refusé, le poste étant calculé ; CT9 et CT10 : deux lignes, triées par clé",
              list(poste_450(var_base_316(function(b) poser_450(deux_contrats("AS3")(b), "sinistres", "id_sinistre", "SI3", "date_declaration", D("2025-10-01")),
                                          exclure_450("D02a"))),
                   poste_450(var_base_316(function(b) refuser_450(deux_contrats("AS3")(b), "GS2_CT9"))),
                   lignes_450(function(b) affilier_439(c("CT1", "CT9", "CT10"), assure = "AS3", b = b))),
              list(attendu_450(1682542.9926622724 - 350144.9446024489, 596581.7526627033, c(5L, 4L)), tous_450,
                   paste0("rente_conjoint id_dossier=SI3|GS2_CT", c("10", "9"))), tolerance = 1e-10)
# même contrat, deux collèges : un contrat ne paie qu'une rente par garantie ; second collège, copie des garanties de CT1
college_450 <- function(b) {
  for (t in c("garanties_souscrites", "parametres")) {
    x <- b[[t]]
    x$id_garantie_souscrite <- paste0(x$id_garantie_souscrite, "_C")
    if (t == "garanties_souscrites") x$college <- "cadre"
    b[[t]] <- rbind(b[[t]], x)
  }
  b
}
# seconde affiliation de l'assuré, au collège cadre
second_college <- function(assure) function(b) {
  x <- b$affiliations[b$affiliations$id_assure == assure, ]
  x$id_affiliation <- paste0(x$id_affiliation, "C")
  x$college <- "cadre"
  b$affiliations <- rbind(b$affiliations, x)
  college_450(b)
}
cadre_450 <- function(b, assure) poser_450(b, "affiliations", "id_assure", assure, "college", "cadre")
r_450d <- list(affiliations = var_base_316(second_college("AS6"), exclure_450("D11c", "conserver")),
               dossier_deces = var_base_316(function(b) deces_si6(cadre_450(college_450(b), "AS6")), exclure_450("D11b", "conserver")))
verifier_egal("#450 : SI6 à deux versions d'un même contrat, par deux affiliations (D11c `conserver`) ou par l'affiliation et le dossier deces (D11b `conserver`) : arrêt parametre_non_determine, jamais deux rentes",
              lapply(r_450d, poste_450), list(affiliations = arret_450("parametre_non_determine"), dossier_deces = arret_450("parametre_non_determine")))
verifier_egal("#450 : DC6 de SI6 clos au collège ensemble de CT1, AS6 au collège cadre : rente_conjoint arrêtée, rente_education inchangée ; SI3 instruit, DC3 au collège ensemble, AS3 aux deux collèges : contrat déjà pourvu d'un dossier, aucune ligne",
              list(poste_450(var_base_316(function(b) cadre_450(college_450(dossier_clos(b, "DC6", "SI6", "GS2")), "AS6"), exclure_450("D11b", "conserver")))[1:2],
                   poste_450(var_base_316(second_college("AS3"), exclure_450("D11c", "conserver")))),
              list(list(c(NA, 596581.7526627033), c("parametre_non_determine", NA)), tous_450), tolerance = 1e-10)
vue_450 <- function(b) b2_ns$vue_a_date(b, A316, e_r4$plan$donnees, e_r4$plan$conventions, GAR_RENTES)
v_450 <- vue_450(non_instruit_si3(cadre_450(college_450(e_r4$base), "AS3")))
v_450x <- v_450
v_450x$exclu$engagement$dossiers[b2_ns$valeurs_vue(v_450, "dossiers", "id_dossier") %in% "DC3"] <- TRUE
verifier_egal("#450 : SI3 non instruit, DC3 au collège ensemble, AS3 au collège cadre du même contrat : deux versions au décompte, dossier exclu compris (le poste s'arrête) ; rente_education, sans dossier de rente : DD3 et l'affiliation, deux versions",
              lapply(list(v_450, v_450x), function(v) lapply(GAR_RENTES, function(g) {
                x <- situations_poste(v, g, "engagement"); x <- x[x$id_sinistre == "SI3" & is.na(x$id_dossier), ]; paste(x$cle, x$versions) })),
              rep(list(list("SI3|GS2_C 2", c("SI3|GS3 2", "SI3|GS3_C 2"))), 2L))
# code de garantie refusé : la version peut être l'une ou l'autre rente
ct9_seul <- function(b) refuser_450(affilier_439("CT9", assure = "AS5", b = b), "GS2_CT9")
verifier_egal("#450 et #453 : SI5 couvert par le seul CT9, GS2_CT9 de code refusé : les deux garanties arrêtées (avant : rente_conjoint sans SI5, 1 363 511,60, sans arrêt) ; garantie deces GS1 de code refusé : arrêt des deux (avant : erreur interne)",
              list(poste_450(var_base_316(ct9_seul)), poste_450(var_base_316(function(b) refuser_450(b, "GS1")))),
              rep(list(arret_450("hors_domaine")), 2L))
sans_gs3 <- function(b) { for (t in c("garanties_souscrites", "parametres")) b[[t]] <- b[[t]][b[[t]]$id_garantie_souscrite != "GS3_CT9", ]; b }
verifier_egal("#450 : population de D03d : SI5, seule version de code refusé, n'y entre pas ; les autres sinistres de R4 inchangés",
              { v <- vue_450(sans_gs3(ct9_seul(e_r4$base))); as.character(b2_ns$valeurs_vue(v, "sinistres", "id_sinistre"))[b2_ns$.population_d03d(v$ctx)] },
              c("SI4", "SI6", "SI7"))

section("rentes à constituer : une valeur refusée ou inconnue n'efface pas un décès (#453 ; spécification de B4bs, § 2 ; M1511, M1512)")
sin_453 <- function(id, colonne, valeur, b) poser_450(b, "sinistres", "id_sinistre", id, colonne, valeur)
af_453 <- function(id, colonne, valeur, b) poser_450(b, "affiliations", "id_affiliation", id, colonne, valeur)
d02a_453 <- function(p) {
  p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(b2_ns$REFERENTIELS, function(r) list(motif = "D02a", referentiel = r, poste = "tous", valeur = "regle")))
  p
}
# D13 du plan remplacé : `valeur` pour `poste` ; NULL : non déclaré
d13_453 <- function(valeur, poste = "tous") function(p) {
  p$donnees$hypotheses <- c(Filter(function(x) x$motif != "D13", p$donnees$hypotheses),
                            if (!is.null(valeur)) lapply(b2_ns$REFERENTIELS, function(r) list(motif = "D13", referentiel = r, poste = poste, valeur = valeur)))
  p
}
arrets_453 <- function(motifs) lapply(motifs, arret_450)
# R4 sans SI5, sans SI7 ; avant #453, c'était aussi la valeur des cas arrêtés ci-dessous
sans_si5 <- attendu_450(1363511.5951482230, 358950.2125850335, c(5L, 3L))
sans_si7 <- attendu_450(1387250.4147612583, 457342.0055100837, c(5L, 3L))
refusees_453 <- list(nature = list("nature_sinistre", "zzz"), nature_na = list("nature_sinistre", NA_character_), surv = list("date_survenance", D("1700-01-01")),
                     surv_na = list("date_survenance", D(NA)))
motifs_453 <- c(nature = "hors_domaine", nature_na = "manquant_obligatoire", surv = "D02c", surv_na = "manquant_obligatoire", surv_d02a = "parametre_non_determine")
valeurs_453 <- function(id) c(lapply(refusees_453, function(x) poste_450(var_base_316(function(b) sin_453(id, x[[1L]], x[[2L]], b)))),
                              list(surv_d02a = poste_450(var_base_316(function(b) sin_453(id, "date_declaration", D("2025-01-01"), b), d02a_453))))
verifier_egal("#453 : SI5 non instruit, nature ou survenance refusée, manquante, ou tenue pour inconnue (D02a `regle`) : les deux garanties arrêtées sous le motif du refus (avant : SI5 perdu, 1 363 511,60 et 358 950,21, sans arrêt)",
              valeurs_453("SI5"), arrets_453(motifs_453))
verifier_egal("#453 : SI7, instruction absente, D13 = 1 au plan : mêmes arrêts (avant : SI7 perdu, 1 387 250,41 et 457 342,01)", valeurs_453("SI7"), arrets_453(motifs_453))
identifiant_453 <- function(r, garantie) {
  x <- r$fiche$parametres_retenus$postes
  b2_ns$lire_liste(charToRaw(enc2utf8(x$parametres[x$garantie == garantie & x$poste == "rentes_a_constituer" & x$referentiel == "comptes_sociaux"])))$identifiant_arret
}
r_453 <- var_base_316(function(b) sin_453("SI5", "nature_sinistre", "zzz", b))
verifier_egal("#453 : arrêt lisible : identifiant, plus petite clé de l'unité ; postes arrêtés par le refus ; total arrêté",
              list(vapply(GAR_RENTES, function(g) identifiant_453(r_453, g), "", USE.NAMES = FALSE), r_453$donnees$refus_tables$postes_arretes,
                   r_453$provisions$motif_arret[r_453$provisions$segmentation == "ensemble" & r_453$provisions$poste == "total"]),
              list(c("SI5|GS2", "SI5|GS3"), "rente_conjoint/rentes_a_constituer;rente_education/rentes_a_constituer", rep("poste_arrete:rentes_a_constituer", 2L)))
si7_453 <- function(cas, ...) poste_450(var_base_316(function(b) sin_453("SI7", refusees_453[[cas]][[1L]], refusees_453[[cas]][[2L]], b), d13_453(...)))
verifier_egal("#453 : SI7 et D13 au plan : `signalement`, pour `tous` ou pour le poste : hors du poste, sans arrêt ; D13 non déclaré, ou déclaré pour un autre poste seulement (valeur ou `signalement` ; survenance inconnue comprise) : arrêt ; témoins sans refus sous `signalement`",
              list(si7_453("nature", "signalement"), si7_453("nature", "signalement", "rentes_a_constituer"), si7_453("surv", "signalement"), si7_453("nature", NULL),
                   si7_453("nature", "1", "tardifs"), si7_453("surv", "1", "tardifs"), si7_453("nature", "signalement", "tardifs"), si7_453("surv", "signalement", "tardifs"),
                   poste_450(var_base_316(function(b) sin_453("SI7", "date_declaration", D("2025-01-01"), b), function(p) d02a_453(d13_453("signalement", "tardifs")(p)))),
                   poste_450(var_base_316(identity, d13_453("signalement"))), poste_450(var_base_316(identity, d13_453("signalement", "tardifs")))),
              c(rep(list(sans_si7), 3L), arrets_453(c("hors_domaine", "hors_domaine", "D02c", "hors_domaine", "D02c", "parametre_non_determine")), list(sans_si7, sans_si7)), tolerance = 1e-10)
instruits_453 <- function(b) sin_453(c("SI5", "SI6", "SI7"), "date_instruction", D("2025-12-20"), b)
r_453g <- var_base_316(function(b) refuser_450(instruits_453(b), "GS1"))
verifier_egal("#453 : garantie deces GS1 de code refusé, SI5, SI6 et SI7 instruits : arrêt des deux postes sous le motif du refus et le plus petit dossier de GS1 (avant : erreur interne) ; témoin, GS1 lisible",
              list(poste_450(r_453g), vapply(GAR_RENTES, function(g) identifiant_453(r_453g, g), "", USE.NAMES = FALSE), poste_450(var_base_316(instruits_453))),
              list(arret_450("hors_domaine"), rep("DD1", 2L), attendu_450(928010.7634648405, 91123.0250227096, c(3L, 1L))), tolerance = 1e-10)
verifier_egal("#453 : même arrêt pour la rente d'invalidité à constituer (couple I7), dossiers d'une garantie de code refusé (avant : erreur interne)",
              { e <- entrees_couple(match("I7", COUPLES_REFERENCE$couple)); e$base <- refuser_450(e$base, "GS2"); p <- calculer_couple(e)$provisions
                unique(p$motif_arret[p$segmentation == "ensemble" & p$poste == "rentes_a_constituer"]) }, "hors_domaine")
# dates d'affiliation
jour_si5 <- e_r4$base$sinistres$date_survenance[e_r4$base$sinistres$id_sinistre == "SI5"]
c9_453 <- function(assure, b) af_453(paste0(sub("AS", "AF", assure), "_CT9"), "date_debut", D(NA), deux_contrats(assure)(b))
verifier_egal("#453 (M1512) : affiliation de AS5 : début manquant, fin refusée, les deux, début manquant et fin connue, le jour de la survenance, fin refusée et début ce même jour : arrêt sous le motif du refus (avant : SI5 perdu) ; SI6 sur CT1 et CT9, seule la date de CT9 manque : arrêt (avant : 1 682 542,99 et 596 581,75)",
              lapply(list(function(b) af_453("AF5", "date_debut", D(NA), b), function(b) af_453("AF5", "date_fin", D("1700-01-01"), b),
                          function(b) af_453("AF5", "date_fin", D("1700-01-01"), af_453("AF5", "date_debut", D(NA), b)),
                          function(b) af_453("AF5", "date_fin", jour_si5, af_453("AF5", "date_debut", D(NA), b)),
                          function(b) af_453("AF5", "date_debut", jour_si5, af_453("AF5", "date_fin", D("1700-01-01"), b)), function(b) c9_453("AS6", b)),
                     function(f) poste_450(var_base_316(f))),
              arrets_453(c("manquant_obligatoire", "D02c", "manquant_obligatoire", "manquant_obligatoire", "D02c", "manquant_obligatoire")))
verifier_egal("#453 : borne connue de l'affiliation de AS5 qui exclut la survenance (fin de 2020, début manquant ; début du 30/12/2025, fin refusée), D11a `conserver` : elle ne couvre pas ; SI7, D13 `signalement`, début de AF7 manquant : hors du poste",
              list(poste_450(var_base_316(function(b) af_453("AF5", "date_fin", D("2020-01-01"), af_453("AF5", "date_debut", D(NA), b)), exclure_450("D11a", "conserver"))),
                   poste_450(var_base_316(function(b) af_453("AF5", "date_debut", D("2025-12-30"), af_453("AF5", "date_fin", D("1700-01-01"), b)), exclure_450("D11a", "conserver"))),
                   poste_450(var_base_316(function(b) af_453("AF7", "date_debut", D(NA), b), d13_453("signalement")))), list(sans_si5, sans_si5, sans_si7), tolerance = 1e-10)
verifier_egal("#453 : décès instruit, affiliation de début manquant : aucun arrêt ; la rente qu'elle peut ouvrir est signalée : SI3 sur CT9 ; SI9, que le bilan ne signale plus",
              lapply(list(function(b) c9_453("AS3", b), function(b) af_453("AF9", "date_debut", D(NA), b)), function(f) poste_450(var_base_316(f))),
              lapply(c("SI3|GS2_CT9", "SI9|GS2"), function(k) attendu_450(1682542.9926622724, 596581.7526627033, c(6L, 4L), paste0("rente_conjoint id_dossier=", k))), tolerance = 1e-10)
verifier_egal("#453 : AF5 au collège cadre, début manquant : versions de ce collège, GS2_C et GS3_C, arrêt sous leurs clés",
              { r <- var_base_316(function(b) af_453("AF5", "date_debut", D(NA), cadre_450(college_450(b), "AS5")))
                list(poste_450(r), vapply(GAR_RENTES, function(g) identifiant_453(r, g), "", USE.NAMES = FALSE)) },
              list(arret_450("manquant_obligatoire"), c("SI5|GS2_C", "SI5|GS3_C")))
# cas sans arrêt
verifier_egal("#453, cas sans arrêt : SI9 instruit, de nature ou de survenance refusée (aucune ligne) ; SI5 de nature refusée, sans affiliation (D11a `conserver`), ou exclu (D02a `exclure`)",
              list(poste_450(var_base_316(function(b) sin_453("SI9", "nature_sinistre", "zzz", b))), poste_450(var_base_316(function(b) sin_453("SI9", "date_survenance", D("1700-01-01"), b))),
                   poste_450(var_base_316(function(b) { b$affiliations <- b$affiliations[b$affiliations$id_assure != "AS5", ]; sin_453("SI5", "nature_sinistre", "zzz", b) }, exclure_450("D11a", "conserver"))),
                   poste_450(var_base_316(function(b) sin_453("SI5", "date_declaration", D("2025-01-01"), sin_453("SI5", "nature_sinistre", "zzz", b)), exclure_450("D02a")))),
              list(tous_450, tous_450, sans_si5, sans_si5), tolerance = 1e-10)
verifier_egal("#453, cas sans arrêt : SI5 de survenance manquante, couvert par le seul CT9, contrat de fin antérieure à l'effet, exclu (D02a `exclure`) : version exclue, aucune unité, une ligne qui la nomme (#454)",
              poste_450(var_base_316(function(b) sin_453("SI5", "date_survenance", D(NA), affilier_439("CT9", "CT9", "AS5", b)), exclure_450("D02a"))), avec_454(sans_si5, "SI5|GS2_CT9"), tolerance = 1e-10)
verifier_egal("#453, limite : arrêt de travail de nature refusée, non instruit, d'un assuré couvert (AS1) : arrêt de trop, jamais un montant faux",
              poste_450(var_base_316(function(b) {
                x <- b$sinistres[b$sinistres$id_sinistre == "SI5", ]
                x[c("id_sinistre", "id_assure", "nature_sinistre")] <- list("SIA", "AS1", "zzz")
                b$sinistres <- rbind(b$sinistres, x)
                b
              })), arret_450("hors_domaine"))
pop_453 <- function(b) { v <- vue_450(b); as.character(b2_ns$valeurs_vue(v, "sinistres", "id_sinistre"))[b2_ns$.population_d03d(v$ctx)] }
verifier_egal("#453 : population de D03d : ni l'unité de nature refusée (S3 : SI5 ; S2a : SI4), ni celle que seule couvre une affiliation de date manquante (SI5) n'y entrent : elles arrêtent le poste avant la lecture de la famille",
              list(pop_453(e_r4$base), pop_453(sin_453("SI5", "nature_sinistre", "zzz", e_r4$base)), pop_453(sin_453("SI4", "nature_sinistre", "zzz", e_r4$base)),
                   pop_453(af_453("AF5", "date_debut", D(NA), e_r4$base))),
              list(c("SI4", "SI5", "SI6", "SI7"), c("SI4", "SI6", "SI7"), c("SI5", "SI6", "SI7"), c("SI4", "SI6", "SI7")))

section("rentes à constituer : autres colonnes refusées qui décident d'une unité (#453, rang 2 bis ; spécification de B4bs, § 2, limite 4 ; M1519)")
# SI5 couvert par le seul CT9, copie collective de CT1 ou contrat individuel de AS5 (avec garantie deces, de terme 2040)
composer_453 <- function(...) { fs <- list(...); function(b) { for (f in fs) b <- f(b); b } }
poser_453 <- function(table, cle, ids, ...) { v <- list(...); force(ids); function(b) { for (n in names(v)) b <- poser_450(b, table, cle, ids, n, v[[n]]); b } }
gs_453 <- function(..., ids = c("GS2_CT9", "GS3_CT9")) poser_453("garanties_souscrites", "id_garantie_souscrite", ids, ...)
ct_453 <- function(...) poser_453("contrats", "id_contrat", "CT9", ...)
si_453 <- function(id, ...) poser_453("sinistres", "id_sinistre", id, ...)
collectif_453 <- function(b) affilier_439("CT9", assure = "AS5", b = b)
deces_ct9 <- function(b) {
  for (t in c("garanties_souscrites", "parametres")) {
    x <- b[[t]][b[[t]]$id_garantie_souscrite == "GS1", ]
    x$id_garantie_souscrite <- "GS1_CT9"
    if (t == "garanties_souscrites") x[c("id_contrat", "taux_technique_tarif")] <- list("CT9", 0.01)
    b[[t]] <- rbind(b[[t]], x)
  }
  b
}
individuel_453 <- function(b) {
  b <- deces_ct9(collectif_453(b))
  b$affiliations <- b$affiliations[b$affiliations$id_assure != "AS5", ]
  ct_453(nature_contrat = "individuel", id_assure = "AS5", id_adherent = NA_character_, date_terme = D("2040-01-01"))(b)
}
refusee_453 <- D("1700-01-01")
lointaine_453 <- D("2100-01-01")
# refusée (hors_domaine), mais postérieure à toute survenance en lecture brute
sentinelle_453 <- D("9999-12-31")
fin_ct9 <- function(d) ct_453(date_fin = d, motif_fin = "resiliation_adherent", date_saisie_fin = D("2019-12-20"))
# arrêté égal à l'extraction, 31/01/2026 : les refus de contrats.date_fin, garanties_souscrites.date_effet et sinistres.date_instruction n'y arrêtent plus toute la table
a_extraction <- function(plan = identity) function(p) { p$arrete <- D("2026-01-31"); plan(p) }
sans_arret <- exclure_450("D11a", "conserver")
calcul_453 <- function(plan, ...) poste_450(var_base_316(composer_453(...), plan))
tous_ext <- attendu_450(1518418.2749878014, 709981.51938834391, c(6L, 5L))
sans_si5_ext <- attendu_450(1202163.5311392944, 474447.09727488534, c(5L, 4L))
sans_si7_ext <- attendu_450(1225668.8721284790, 571957.74102513422, c(5L, 4L))
verifier_egal("#453, témoins sans refus : SI5 sur CT9 collectif : montants de R4, aux deux arrêtés ; sur CT9 individuel : arrêt affiliation_non_determinee (#397)",
              list(calcul_453(identity, collectif_453), calcul_453(a_extraction(), identity), calcul_453(a_extraction(), collectif_453), calcul_453(identity, individuel_453)),
              list(tous_450, tous_ext, tous_ext, arret_450("affiliation_non_determinee")), tolerance = 1e-10)
verifier_egal("#453, garanties_souscrites : SI5, version de CT9 de date de fin refusée, de collège manquant ou, à l'extraction, de date d'effet refusée : les deux garanties arrêtées (avant : SI5 perdu sans arrêt, 1 363 511,60 et 358 950,21 ; à l'extraction, 1 202 163,53 et 474 447,10)",
              list(calcul_453(identity, collectif_453, gs_453(date_fin = refusee_453)), calcul_453(identity, collectif_453, gs_453(college = NA_character_)),
                   calcul_453(a_extraction(), collectif_453, gs_453(date_effet = lointaine_453)), calcul_453(identity, individuel_453, gs_453(date_fin = refusee_453))),
              arrets_453(c("D02c", "manquant_obligatoire", "D02c", "D02c")))
verifier_egal("#453 : version de rente_conjoint seule de date de fin refusée : rente_conjoint arrêtée, rente_education inchangée",
              calcul_453(identity, collectif_453, gs_453(date_fin = refusee_453, ids = "GS2_CT9"))[1:3], list(c(NA, 596581.7526627033), c("D02c", NA), c(NA, 4L)), tolerance = 1e-10)
verifier_egal("#453, contrat individuel de AS5 : nature refusée ou manquante, terme refusé, et, à l'extraction, fin refusée : arrêt (avant : SI5 perdu, mêmes montants) ; date d'effet refusée, non déclarée dans les lectures du poste (#456) : arrêt affiliation_non_determinee ; date d'effet manquante (D03i `conserver`) et nature refusée : arrêt",
              list(calcul_453(sans_arret, individuel_453, ct_453(nature_contrat = "zzz")), calcul_453(sans_arret, individuel_453, ct_453(nature_contrat = NA_character_)),
                   calcul_453(sans_arret, individuel_453, ct_453(date_terme = refusee_453)), calcul_453(a_extraction(sans_arret), individuel_453, fin_ct9(refusee_453)),
                   calcul_453(a_extraction(sans_arret), individuel_453, ct_453(date_effet = lointaine_453)),
                   calcul_453(a_extraction(function(p) exclure_450("D03i", "conserver")(sans_arret(p))), individuel_453, ct_453(nature_contrat = "zzz", date_effet = D(NA)))),
              arrets_453(c("hors_domaine", "manquant_obligatoire", "D02c", "D02c", "affiliation_non_determinee", "hors_domaine")))
verifier_egal("#453, sinistres.date_instruction refusée, à l'extraction : SI5 tenu pour non instruit : arrêt (avant : 1 202 163,53 et 474 447,10) ; nature refusée aussi : arrêt ; date connue : SI5 instruit, hors du poste, nature refusée ou non",
              list(calcul_453(a_extraction(), si_453("SI5", date_instruction = refusee_453)), calcul_453(a_extraction(), si_453("SI5", date_instruction = refusee_453, nature_sinistre = "zzz")),
                   calcul_453(a_extraction(), si_453("SI5", date_instruction = D("2025-12-20"))), calcul_453(a_extraction(), si_453("SI5", date_instruction = D("2025-12-20"), nature_sinistre = "zzz"))),
              list(arret_450("D02c"), arret_450("hors_domaine"), sans_si5_ext, sans_si5_ext), tolerance = 1e-10)
verifier_egal("#453 : SI7, capital versé, date_instruction refusée, antérieure ou postérieure à l'arrêté : arrêt, D13 = 1, non déclaré ou déclaré pour un autre poste (avant : SI7 perdu, 1 225 668,87 et 571 957,74) ; D13 `signalement` : hors du poste, sans arrêt",
              list(calcul_453(a_extraction(), si_453("SI7", date_instruction = refusee_453)), calcul_453(a_extraction(), si_453("SI7", date_instruction = lointaine_453)),
                   calcul_453(a_extraction(d13_453(NULL)), si_453("SI7", date_instruction = refusee_453)), calcul_453(a_extraction(d13_453("signalement", "tardifs")), si_453("SI7", date_instruction = refusee_453)),
                   calcul_453(a_extraction(d13_453("signalement")), si_453("SI7", date_instruction = refusee_453)),
                   calcul_453(a_extraction(d13_453("signalement", "rentes_a_constituer")), si_453("SI7", date_instruction = lointaine_453))),
              c(arrets_453(rep("D02c", 4L)), list(sans_si7_ext, sans_si7_ext)), tolerance = 1e-10)
verifier_egal("#453 : SI5 de survenance refusée : version de CT9 de collège manquant, ou contrat individuel de nature refusée : arrêt (avant : SI5 perdu)",
              list(calcul_453(identity, collectif_453, gs_453(college = NA_character_), si_453("SI5", date_survenance = refusee_453)),
                   calcul_453(sans_arret, individuel_453, ct_453(nature_contrat = "zzz"), si_453("SI5", date_survenance = refusee_453))),
              arrets_453(c("manquant_obligatoire", "hors_domaine")))
# CT9 : copie des versions de rente, d'identifiant suffixé _A, aux valeurs `...`
copie_453 <- function(...) { v <- list(...); function(b) {
  for (t in c("garanties_souscrites", "parametres")) {
    x <- b[[t]][b[[t]]$id_garantie_souscrite %in% c("GS2_CT9", "GS3_CT9"), ]
    x$id_garantie_souscrite <- paste0(x$id_garantie_souscrite, "_A")
    if (t == "garanties_souscrites") x[names(v)] <- v
    b[[t]] <- rbind(b[[t]], x)
  }
  b
} }
# cas sans arrêt : une borne connue qui exclut la survenance l'emporte
verifier_egal("#453, borne connue de la version qui exclut la survenance : fin refusée et effet du 30/12/2025 ; collège manquant et fin de 2020, ou effet du 30/12/2025 ; à l'extraction, effet refusé et fin de 2020 : aucune unité",
              list(calcul_453(identity, collectif_453, gs_453(date_fin = refusee_453, date_effet = D("2025-12-30"))),
                   calcul_453(identity, collectif_453, gs_453(college = NA_character_, date_fin = D("2020-01-01"))),
                   calcul_453(identity, collectif_453, gs_453(college = NA_character_, date_effet = D("2025-12-30"))),
                   calcul_453(a_extraction(), collectif_453, gs_453(date_effet = lointaine_453, date_fin = D("2020-01-01")))),
              list(sans_si5, sans_si5, sans_si5, sans_si5_ext), tolerance = 1e-10)
verifier_egal("#453, borne connue du contrat individuel qui exclut la survenance : nature refusée et terme, ou fin, de 2020, ou effet du 30/12/2025 ; terme refusé et fin de 2020 ; à l'extraction, fin refusée et terme de 2020 : aucune unité",
              list(calcul_453(sans_arret, individuel_453, ct_453(nature_contrat = "zzz", date_terme = D("2020-01-01"))), calcul_453(sans_arret, individuel_453, ct_453(nature_contrat = "zzz"), fin_ct9(D("2020-01-01"))),
                   calcul_453(function(p) exclure_450("D02a", "conserver")(sans_arret(p)), individuel_453, ct_453(nature_contrat = "zzz", date_effet = D("2025-12-30"))),
                   calcul_453(sans_arret, individuel_453, ct_453(date_terme = refusee_453), fin_ct9(D("2020-01-01"))),
                   calcul_453(a_extraction(sans_arret), individuel_453, fin_ct9(refusee_453), ct_453(date_terme = D("2020-01-01")))),
              list(sans_si5, sans_si5, sans_si5, sans_si5, sans_si5_ext), tolerance = 1e-10)
verifier_egal("#453, cas sans arrêt : version refusée d'un autre collège connu que celui de l'affiliation, de version lisible en vigueur ou finie en 2020 ; CT9, de version à fin refusée, exclu (D02a `exclure`) ; SI7 sur CT1 et CT9, version de CT9 à fin refusée, D13 `signalement`",
              list(calcul_453(identity, college_450, gs_453(date_fin = refusee_453, ids = c("GS2_C", "GS3_C"))),
                   calcul_453(identity, collectif_453, copie_453(date_fin = D("2020-01-01")), gs_453(college = "cadre", date_fin = refusee_453)),
                   calcul_453(exclure_450("D02a"), collectif_453, gs_453(date_fin = refusee_453), function(b) clore_450(b, "CT9")),
                   calcul_453(d13_453("signalement"), deux_contrats("AS7"), gs_453(date_fin = refusee_453))),
              list(tous_450, sans_si5, avec_454(sans_si5, "SI5|GS2_CT9"), sans_si7), tolerance = 1e-10)
lignes_453 <- function(cle) attendu_450(1682542.9926622724, 596581.7526627033, c(6L, 4L), paste0("rente_conjoint id_dossier=", cle))
verifier_egal("#453, décès instruit : aucun arrêt ; la rente du contrat de valeur refusée est signalée : SI3 sur CT1 et CT9 (fin refusée ; collège manquant), SI9 sur un contrat individuel de nature refusée (avant : aucune ligne)",
              list(calcul_453(identity, deux_contrats("AS3"), gs_453(date_fin = refusee_453)), calcul_453(identity, deux_contrats("AS3"), gs_453(college = NA_character_)),
                   calcul_453(identity, function(b) affilier_439("CT9", assure = "AS9", b = b), function(b) { b$affiliations <- b$affiliations[b$affiliations$id_assure != "AS9", ]; b },
                              ct_453(nature_contrat = "zzz", id_assure = "AS9", id_adherent = NA_character_))),
              list(lignes_453("SI3|GS2_CT9"), lignes_453("SI3|GS2_CT9"), lignes_453("SI9|GS2_CT9")), tolerance = 1e-10)
# versions successives : l'ancienne finit à `fin`, l'actuelle prend effet en 2021
successives_453 <- function(fin) composer_453(copie_453(date_fin = fin), gs_453(date_effet = D("2021-01-01")))
verifier_egal("#453 (C1) : SI5 sur CT9, versions successives, l'ancienne de date de fin refusée, de code refusé aussi ou non, ou second collège manquant : la version lisible de même contrat et de même collège suffit, montants de R4 sans arrêt ; témoin, fin connue",
              list(calcul_453(identity, collectif_453, successives_453(D("2020-12-31"))), calcul_453(identity, collectif_453, successives_453(refusee_453)),
                   calcul_453(identity, collectif_453, copie_453(code_garantie = "zzz", date_fin = refusee_453)), calcul_453(identity, collectif_453, copie_453(college = NA_character_))),
              rep(list(tous_450), 4L), tolerance = 1e-10)
verifier_egal("#453 (C1) : SI3 instruit, CT1 et CT9, versions successives de CT9, l'ancienne de date de fin refusée : une seule ligne",
              calcul_453(identity, deux_contrats("AS3"), successives_453(refusee_453)), lignes_453("SI3|GS2_CT9"), tolerance = 1e-10)
verifier_egal("#453 (C1) : versions successives de CT9, l'ancienne de date de fin refusée au 31/12/9999 : SI5, montants de R4 sans arrêt ; SI3 instruit, une seule ligne ; une version de code seul refusé, à côté de la version lisible, arrête toujours",
              list(calcul_453(identity, collectif_453, successives_453(sentinelle_453)), calcul_453(identity, deux_contrats("AS3"), successives_453(sentinelle_453)),
                   calcul_453(identity, collectif_453, copie_453(code_garantie = "zzz"))),
              list(tous_450, lignes_453("SI3|GS2_CT9"), arret_450("hors_domaine")), tolerance = 1e-10)
verifier_egal("#453 (C1) : version de CT9 de fin refusée au 31/12/9999, et sa copie de fin refusée au 01/01/1700 : aucune n'est lisible, deux unités, arrêt D02c",
              list({ x <- situations_poste(vue_450(composer_453(collectif_453, copie_453(date_fin = refusee_453), gs_453(date_fin = sentinelle_453))(e_r4$base)), "rente_conjoint", "engagement")
                     x$cle[x$id_sinistre == "SI5"] },
                   calcul_453(identity, collectif_453, copie_453(date_fin = refusee_453), gs_453(date_fin = sentinelle_453))),
              list(c("SI5|GS2_CT9", "SI5|GS2_CT9_A"), arret_450("D02c")))
verifier_egal("#453 (C1) : version lisible exclue pour `engagement`, l'autre de date de fin refusée ou de collège manquant : elle ne revient pas, aucune unité ; sans l'exclusion, l'unité de la version lisible ; sans famille, aucune exclusion",
              lapply(list(successives_453(refusee_453), copie_453(college = NA_character_)), function(f) {
                v <- vue_450(composer_453(collectif_453, f)(e_r4$base))
                v$exclu$engagement$garanties_souscrites[b2_ns$valeurs_vue(v, "garanties_souscrites", "id_garantie_souscrite") %in% c("GS2_CT9", "GS3_CT9")] <- TRUE
                unites <- function(...) { x <- do.call(rbind, lapply(GAR_RENTES, function(g) situations_poste(v, g, ...))); x$cle[x$id_sinistre == "SI5"] }
                list(unites("engagement"), unites())
              }), rep(list(list(character(0), c("SI5|GS2_CT9", "SI5|GS3_CT9"))), 2L))
verifier_egal("#453 (C1) : n'écartent pas la version de date de fin refusée : une version d'un autre collège que celui de l'affiliation (arrêt) ; une version de code refusé, de date d'effet refusée, ou de collège manquant d'un contrat individuel (les deux unités) ; version seule de date d'effet refusée, antérieure à la survenance, à l'extraction : arrêt",
              list(calcul_453(identity, collectif_453, copie_453(college = "cadre"), gs_453(date_fin = refusee_453)),
                   lapply(list(composer_453(collectif_453, copie_453(date_fin = refusee_453), gs_453(code_garantie = "zzz", ids = "GS2_CT9")),
                               composer_453(collectif_453, copie_453(date_fin = refusee_453), gs_453(date_effet = refusee_453)),
                               composer_453(individuel_453, copie_453(date_fin = refusee_453), gs_453(college = NA_character_))), function(f) {
                     x <- situations_poste(b2_ns$vue_a_date(f(e_r4$base), D("2026-01-31"), e_r4$plan$donnees, e_r4$plan$conventions, GAR_RENTES), "rente_conjoint", "engagement")
                     x$cle[x$id_sinistre == "SI5"] }),
                   calcul_453(a_extraction(), collectif_453, gs_453(date_effet = refusee_453))),
              list(arret_450("D02c"), rep(list(c("SI5|GS2_CT9", "SI5|GS2_CT9_A")), 3L), arret_450("D02c")))
verifier_egal("#453 : bornes incluses de la version : effet du jour de la survenance et fin refusée ; fin du jour de la survenance et collège manquant : arrêt",
              list(calcul_453(identity, collectif_453, gs_453(date_effet = jour_si5, date_fin = refusee_453)), calcul_453(identity, collectif_453, gs_453(date_fin = jour_si5, college = NA_character_))),
              arrets_453(c("D02c", "manquant_obligatoire")))
# voie du dossier deces : affiliation finie en 2024, dossier deces de SI5 sur GS1_CT9
maintien_453 <- composer_453(collectif_453, deces_ct9, deces_si6, poser_453("dossiers", "id_dossier", "DD6", id_sinistre = "SI5", id_garantie_souscrite = "GS1_CT9", date_ouverture = D("2025-12-30")),
                             poser_453("affiliations", "id_assure", "AS5", date_fin = D("2024-01-01"), date_saisie_fin = D("2023-12-20"), motif_fin = "depart_entreprise"))
verifier_egal("#453 : SI5 couvert par son seul dossier deces : version de CT9 de date de fin refusée : arrêt sous le motif du refus ; témoin sans refus : affiliation_non_determinee",
              list(calcul_453(sans_arret, maintien_453, gs_453(date_fin = refusee_453)), calcul_453(sans_arret, maintien_453)), arrets_453(c("D02c", "affiliation_non_determinee")))
sans_affiliation <- function(b) { b$affiliations <- b$affiliations[b$affiliations$id_assure != "AS5", ]; b }
deces_sans_college <- gs_453(college = NA_character_, ids = "GS1_CT9")
verifier_egal("#453 (C2) : garantie deces du dossier de SI5 de collège manquant : la version se cherche sur le contrat seul : arrêt affiliation_non_determinee (avant : SI5 perdu, 1 363 511,60 et 358 950,21) ; sans affiliation et de survenance refusée : arrêt D02c ; version de rente de date de fin refusée : arrêt D02c",
              list(calcul_453(sans_arret, maintien_453, deces_sans_college), calcul_453(sans_arret, maintien_453, deces_sans_college, sans_affiliation, si_453("SI5", date_survenance = refusee_453)),
                   calcul_453(sans_arret, maintien_453, deces_sans_college, gs_453(date_fin = refusee_453))),
              arrets_453(c("affiliation_non_determinee", "D02c", "D02c")))
couvert_453 <- composer_453(collectif_453, deces_ct9, copie_453(college = "cadre"), deces_si6, deces_sans_college,
                            poser_453("dossiers", "id_dossier", "DD6", id_sinistre = "SI5", id_garantie_souscrite = "GS1_CT9", date_ouverture = D("2025-12-30")))
verifier_egal("#453 (C2) : CT9 à deux collèges, dossier deces de collège manquant, affiliation de AS5 qui couvre : sa version seule, montants de R4",
              calcul_453(identity, couvert_453), tous_450, tolerance = 1e-10)
verifier_egal("#453 (C2) : même dossier, AS5 couvert par CT1, affiliation à CT9 finie en 2024 : la version de CT1 n'écarte pas celle de CT9 ; AS5 couvert par ce seul dossier, SI6 par CT9 : la version de SI6 n'écarte pas celle de SI5 : arrêt",
              list(calcul_453(sans_arret, deux_contrats("AS5"), deces_ct9, deces_si6, deces_sans_college,
                         poser_453("dossiers", "id_dossier", "DD6", id_sinistre = "SI5", id_garantie_souscrite = "GS1_CT9", date_ouverture = D("2025-12-30")),
                         poser_453("affiliations", "id_affiliation", "AF5_CT9", date_fin = D("2024-01-01"), date_saisie_fin = D("2023-12-20"), motif_fin = "depart_entreprise")),
                   calcul_453(sans_arret, maintien_453, deces_sans_college, poser_453("affiliations", "id_assure", "AS6", id_contrat = "CT9"))),
              arrets_453(rep("affiliation_non_determinee", 2L)))
verifier_egal("#453 : une unité née d'une valeur refusée n'entre pas dans la population de D03d : version de CT9 à fin refusée ; à l'extraction, date_instruction de SI5 refusée ; témoin",
              { pop <- function(b) { v <- b2_ns$vue_a_date(b, D("2026-01-31"), e_r4$plan$donnees, e_r4$plan$conventions, GAR_RENTES)
                  "SI5" %in% b2_ns$valeurs_vue(v, "sinistres", "id_sinistre")[b2_ns$.population_d03d(v$ctx)] }
                list(pop_453(gs_453(date_fin = refusee_453)(collectif_453(e_r4$base))), pop(si_453("SI5", date_instruction = refusee_453)(e_r4$base)), pop(e_r4$base)) },
              list(c("SI4", "SI6", "SI7"), FALSE, TRUE))
verifier_egal("#453, limites, arrêts de trop, jamais un montant faux : à l'extraction, SI3, réellement instruit, de date d'instruction refusée, arrête aussi rente_education (avant : 709 981,52) ; SI9, de même, arrête les deux",
              list(calcul_453(a_extraction(), si_453("SI3", date_instruction = refusee_453)), calcul_453(a_extraction(), si_453("SI9", date_instruction = refusee_453))),
              arrets_453(c("D02c", "D02c")))

section("rentes à constituer : une affiliation exclue ne couvre plus, unite_couverture_exclue (#454 ; spécification de B4bs, § 3 ; M1513)")
# salaire manquant et D03c `exclure` ; montants du poste rentes_a_constituer, sauf mention du total
sal_454 <- function(...) poser_453("affiliations", "id_affiliation", c(...), salaire_reference = NA_real_)
d03c_454 <- exclure_450("D03c")
d03i_454 <- a_extraction(exclure_450("D03i"))
c9_454 <- c("SI5|GS2_CT9", "SI5|GS3_CT9")
b_454 <- list(seul = sal_454("AF5"), deux = composer_453(deux_contrats("AS5"), sal_454("AF5_CT1")))
r_454 <- lapply(b_454, function(f) var_base_316(f, d03c_454))
total_454 <- function(r) cel_439(r, "montant")[3:4]
verifier_egal("#454 : SI5, affiliation à CT1 exclue : sur CT1 seul, poste sans SI5 ; aussi sur CT9 : l'unité de CT9, montants de R4 ; une ligne par unité perdue (avant : arrêt affiliation_non_determinee)",
              lapply(r_454, poste_450), list(seul = avec_454(sans_si5), deux = avec_454(tous_450)), tolerance = 1e-10)
verifier_egal("#454 : totaux des mêmes cas : rente_education ajoute 163 255,08 de rentes en service au poste",
              lapply(r_454, total_454), list(seul = c(1363511.5951482230, 522205.2908918959), deux = c(1682542.9926622724, 759836.8309695657)), tolerance = 1e-10)
verifier_egal("#454 : SI7, dossier deces sur CT1, affiliation exclue : la voie du dossier ne lit pas l'affiliation, arrêt inchangé, aucune ligne",
              calcul_453(d03c_454, sal_454("AF7")), arret_450("affiliation_non_determinee"))
verifier_egal("#454, arrêts temporaires levés (plan de B4bs, P9) : SI7 sur CT1 et CT9, affiliation à CT9 exclue ; SI5, affiliation exclue et de début manquant, ou de fin refusée ; idem, aussi sur CT9",
              list(calcul_453(d03c_454, deux_contrats("AS7"), sal_454("AF7_CT9")),
                   calcul_453(d03c_454, poser_453("affiliations", "id_affiliation", "AF5", salaire_reference = NA_real_, date_debut = D(NA))),
                   calcul_453(d03c_454, poser_453("affiliations", "id_affiliation", "AF5", salaire_reference = NA_real_, date_fin = refusee_453)),
                   calcul_453(d03c_454, deux_contrats("AS5"), poser_453("affiliations", "id_affiliation", "AF5_CT1", salaire_reference = NA_real_, date_debut = D(NA)))),
              list(avec_454(tous_450, "SI7|GS2_CT9"), avec_454(sans_si5), avec_454(sans_si5), avec_454(tous_450)), tolerance = 1e-10)
verifier_egal("#454, autre valeur refusée, qui arrêterait le poste sans l'exclusion : nature ou survenance de SI5 ; sur CT9, fin refusée ou collège manquant de la version ; code refusé de GS2_CT9, que les deux garanties citent ; à l'extraction, date d'instruction, puis date d'effet de la version de CT9",
              c(lapply(list(si_453("SI5", nature_sinistre = "zzz"), si_453("SI5", date_survenance = refusee_453)), function(f) calcul_453(d03c_454, sal_454("AF5"), f)),
                lapply(list(gs_453(date_fin = refusee_453), gs_453(college = NA_character_), gs_453(code_garantie = "zzz", ids = "GS2_CT9")),
                       function(f) calcul_453(d03c_454, collectif_453, sal_454("AF5_CT9"), f)),
                list(calcul_453(a_extraction(d03c_454), sal_454("AF5"), si_453("SI5", date_instruction = refusee_453)),
                     calcul_453(a_extraction(d03c_454), collectif_453, sal_454("AF5_CT9"), gs_453(date_effet = lointaine_453)))),
              c(rep(list(avec_454(sans_si5)), 2L), rep(list(avec_454(sans_si5, c9_454[1L])), 2L), list(avec_454(sans_si5, c9_454[1L], c9_454)), list(avec_454(sans_si5_ext), avec_454(sans_si5_ext, c9_454[1L]))),
              tolerance = 1e-10)
verifier_egal("#454, version ou contrat exclus : date d'effet manquante (D03i `exclure`), à l'extraction : version de CT9, SI5 sur CT9 seul, puis aussi sur CT1, puis de survenance refusée, puis par son seul dossier deces ; contrat CT9 collectif, puis individuel",
              list(calcul_453(d03i_454, collectif_453, gs_453(date_effet = D(NA))), calcul_453(d03i_454, deux_contrats("AS5"), gs_453(date_effet = D(NA))),
                   calcul_453(d03i_454, collectif_453, gs_453(date_effet = D(NA)), si_453("SI5", date_survenance = refusee_453)),
                   calcul_453(a_extraction(function(p) exclure_450("D03i")(sans_arret(p))), maintien_453, gs_453(date_effet = D(NA))),
                   calcul_453(d03i_454, collectif_453, ct_453(date_effet = D(NA))),
                   calcul_453(a_extraction(function(p) exclure_450("D03i")(sans_arret(p))), individuel_453, ct_453(date_effet = D(NA)))),
              lapply(list(sans_si5_ext, tous_ext, sans_si5_ext, sans_si5_ext, sans_si5_ext, sans_si5_ext), avec_454, c9_454[1L]), tolerance = 1e-10)
verifier_egal("#454 : date d'effet manquante, borne connue de 2020 qui exclut la survenance, version, puis contrat individuel : rien n'est perdu par l'exclusion, aucune ligne ; version de CT9 sous D03i `conserver` : arrêt",
              list(calcul_453(d03i_454, collectif_453, gs_453(date_effet = D(NA), date_fin = D("2020-01-01"))),
                   calcul_453(a_extraction(function(p) exclure_450("D03i")(sans_arret(p))), individuel_453, ct_453(date_effet = D(NA), date_terme = D("2020-01-01"))),
                   calcul_453(a_extraction(exclure_450("D03i", "conserver")), collectif_453, gs_453(date_effet = D(NA)))),
              list(sans_si5_ext, sans_si5_ext, arret_450("D03i")), tolerance = 1e-10)
# contrat exclu : toutes les unités de CT1 (ct1_454), ordre des octets
ct1_exclu_454 <- function(...) calcul_453(exclure_450("D02a"), ..., function(b) clore_450(b, "CT1"))
verifier_egal("#454 : CT1 exclu : poste à 0, une ligne par unité de R4 ; dossiers sans unité, aucune ligne : DC3 clos ; DC3 et SI3 exclus, D02a",
              list(ct1_exclu_454(), ct1_exclu_454(function(b) dossier_clos(b, "DC3", "SI3")), ct1_exclu_454(si_453("SI3", date_declaration = D("2025-10-01")))),
              { x <- attendu_450(0, 0, c(0L, 0L), ct1_454); y <- x; y[[4L]] <- setdiff(ct1_454, "exclue rente_conjoint id_dossier=DC3"); list(x, y, y) }, tolerance = 1e-10)
# DC1, une rente non ouverte, RC1 ; exclusions posées sur la vue : CT1, puis RC1 elle-même
cp_454 <- canoniser_plan(e_r4$plan)
tables_454 <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp_454$tables), e_r4$tables, b2_ns$.usages_exiges(b2_ns$.postes_plan(cp_454, cat4), cp_454, cat4))$tables
lignes_vue_454 <- function(rente_exclue) {
  v <- b2_ns$vue_a_date(e_r4$base, A316, cp_454$donnees, cp_454$conventions, GAR_RENTES)
  v$exclu$engagement$contrats[b2_ns$valeurs_vue(v, "contrats", "id_contrat") %in% "CT1"] <- TRUE
  v$exclu$engagement$rentes[b2_ns$valeurs_vue(v, "rentes", "id_rente") %in% "RC1"] <- rente_exclue
  i <- b2_ns$.engagement_rentes_a_constituer(v, cp_454, tables_454, cat4, "rente_conjoint", "rentes_a_constituer")$indicateurs
  sub("id_dossier=", "", i$detail[i$regle == "unite_couverture_exclue"], fixed = TRUE)
}
copie_dc1 <- function(b) { x <- b$rentes[b$rentes$id_dossier %in% "DC1", ]; x$id_rente <- paste0(x$id_rente, "b"); b$rentes <- rbind(b$rentes, x); b }
d02b_454 <- function(p) { p$donnees$hypotheses <- c(p$donnees$hypotheses, lapply(b2_ns$REFERENTIELS, function(r) list(motif = "D02b", referentiel = r, poste = "tous", valeur = "regle"))); p }
dc1_454 <- function(plan, ...) grep("DC1", calcul_453(function(p) plan(exclure_450("D02a")(p)), ..., function(b) clore_450(b, "CT1"))[[4L]], value = TRUE)
verifier_egal("#454 : CT1 exclu, DC1 : une ligne, même à deux rentes non ouvertes ; aucune s'il est clos ou ouvert après l'arrêté (D02b `regle`), ou si RC1 est elle-même exclue (les autres unités de R4 restent citées) ; GS2 de code refusé : cité par les deux garanties",
              list(dc1_454(identity), dc1_454(identity, copie_dc1), dc1_454(identity, function(b) dossier_clos(b, "DC1", "SI1")),
                   dc1_454(d02b_454, poser_453("dossiers", "id_dossier", "DC1", date_ouverture = D("2026-01-10"))),
                   lignes_vue_454(FALSE), lignes_vue_454(TRUE), dc1_454(identity, function(b) refuser_450(b, "GS2"))),
              { x <- paste0("exclue ", GAR_RENTES, " id_dossier=DC1"); y <- c("DC1", "DC3", "DC4", "SI5|GS2", "SI6|GS2", "SI7|GS2")
                list(x[1L], x[1L], character(0), character(0), y, y[-1L], x) })
verifier_egal("#454 : sans les exclusions, une version sans date d'effet (D03i `exclure`) n'est cherchée que si aucune version lisible de même contrat et de même collège n'est en vigueur ; seule, elle est trouvée ; avec les exclusions, jamais",
              lapply(list(composer_453(collectif_453, copie_453(date_effet = D(NA))), composer_453(collectif_453, gs_453(date_effet = D(NA)))), function(f) {
                p <- canoniser_plan(d03i_454(e_r4$plan))
                v <- b2_ns$vue_a_date(f(e_r4$base), D("2026-01-31"), p$donnees, p$conventions, GAR_RENTES)
                lapply(c(FALSE, TRUE), function(e) { x <- situations_poste(v, "rente_conjoint", "engagement", exclusions = e); x$cle[x$id_sinistre == "SI5"] })
              }), list(list("SI5|GS2_CT9", "SI5|GS2_CT9"), list("SI5|GS2_CT9", character(0))))
verifier_egal("#454 : version de CT9 sans date d'effet (D03i `exclure`) et sa copie de fin refusée, ou de collège manquant, affiliation exclue : la première n'est pas lisible et n'écarte pas l'autre, les deux sont citées",
              lapply(list(copie_453(date_fin = refusee_453), copie_453(college = NA_character_)), function(f)
                calcul_453(a_extraction(function(p) exclure_450("D03i")(d03c_454(p))), collectif_453, f, gs_453(date_effet = D(NA)), sal_454("AF5_CT9"))),
              rep(list(avec_454(sans_si5_ext, c("SI5|GS2_CT9", "SI5|GS2_CT9_A"))), 2L), tolerance = 1e-10)
verifier_egal("#454, fin refusée au 31/12/9999 : versions successives de CT9, affiliation de AS5 exclue : la version lisible seule est citée",
              calcul_453(d03c_454, collectif_453, successives_453(sentinelle_453), sal_454("AF5_CT9")), avec_454(sans_si5, c9_454[1L]), tolerance = 1e-10)
verifier_egal("#454 : CT1 exclu, D13 déclaré pour un autre poste seulement : SI7 est cité ; hors du poste, il n'exige pas la déclaration",
              calcul_453(function(p) exclure_450("D02a")(d13_453("1", "tardifs")(p)), function(b) clore_450(b, "CT1")), attendu_450(0, 0, c(0L, 0L), ct1_454))
verifier_egal("#454 : date d'effet connue qui exclut la survenance, version exclue (D02a, fin antérieure à l'effet) : aucune ligne ; contrat individuel sans date d'effet, non exclu (D03i `conserver` ; #456) : aucune ligne",
              list(calcul_453(exclure_450("D02a"), collectif_453, gs_453(date_effet = jour_si5 + 2, date_fin = jour_si5 + 1)),
                   calcul_453(a_extraction(function(p) exclure_450("D03i", "conserver")(sans_arret(p))), individuel_453, ct_453(date_effet = D(NA)))),
              list(sans_si5, sans_si5_ext), tolerance = 1e-10)
verifier_egal("#454 : rien n'est perdu, aucune ligne : R4 ; SI5 exclu lui-même, son affiliation aussi ; seconde affiliation de AS5 à CT1, non exclue (même version) ; décès instruits SI9, et SI3 sur CT1 et CT9 (la ligne contrat_sans_dossier_rente n'y est plus) ; SI7, D13 `signalement`",
              list(poste_450(r_r4), calcul_453(function(p) d03c_454(exclure_450("D02a")(p)), sal_454("AF5"), si_453("SI5", date_declaration = D("2025-01-01"))),
                   calcul_453(d03c_454, function(b) { x <- b$affiliations[b$affiliations$id_affiliation == "AF5", ]; x$id_affiliation <- "AF5_bis"; b$affiliations <- rbind(b$affiliations, x); b },
                              sal_454("AF5")),
                   calcul_453(d03c_454, sal_454("AF9")), calcul_453(d03c_454, deux_contrats("AS3"), sal_454("AF3_CT9")),
                   calcul_453(function(p) d03c_454(d13_453("signalement")(p)), deux_contrats("AS7"), sal_454("AF7_CT9"))),
              list(tous_450, sans_si5, tous_450, tous_450, tous_450, sans_si7), tolerance = 1e-10)
verifier_egal("#454 : exclusion pour `triangle` seule : l'affiliation couvre toujours, arrêt assiette_non_determinee",
              calcul_453(function(p) { p$donnees$exclusions <- c(p$donnees$exclusions, lapply(b2_ns$FAMILLES_CALCUL, function(f) list(motif = "D03c", famille = f, action = if (f == "triangle") "exclure" else "conserver"))); p },
                         sal_454("AF5")), arret_450("assiette_non_determinee"))
verifier_egal("#454 : deux collèges de CT1, seconde affiliation de AS6 exclue : une seule version, montants de R4 ; le second collège est cité (avant : arrêt parametre_non_determine)",
              calcul_453(function(p) d03c_454(exclure_450("D11c", "conserver")(p)), second_college("AS6"), sal_454("AF6C")), avec_454(tous_450, "SI6|GS2_C"), tolerance = 1e-10)
r_454c <- var_base_316(second_college("AS6"), exclure_450("D11c"))
verifier_egal("#454 : deux collèges de CT1, D11c `exclure`, les deux affiliations de AS6 exclues : poste sans SI6, une ligne par version (avant : arrêt parametre_non_determine) ; totaux, rentes en service comprises",
              list(poste_450(r_454c), total_454(r_454c)),
              list(attendu_450(1542334.7388799040, 467994.3122529991, c(5L, 3L), exclues_454(c("SI6|GS2", "SI6|GS2_C"))), c(1542334.7388799040, 631249.3905598614)), tolerance = 1e-10)
r_454o <- var_base_316(composer_453(function(b) affilier_439(c("CT9", "CT10"), assure = "AS6", b = b), function(b) {
  x <- b$affiliations[b$affiliations$id_affiliation == "AF3", ]
  x[c("id_affiliation", "id_contrat")] <- list("AF3_CT9", "CT9")
  b$affiliations <- rbind(b$affiliations, x)
  b
}, sal_454("AF5", "AF6_CT9", "AF6_CT10")), d03c_454)
verifier_egal("#454 : ordre des lignes : après contrat_sans_dossier_rente, dernières du poste de la garantie, triées par clé (octets) ; sans valeur, dépassement",
              { x <- r_454o$indicateurs; x <- x[x$poste == "rentes_a_constituer", ]; y <- x[x$regle %in% "unite_couverture_exclue", ]
                list(poste_450(r_454o)[[4L]], tail(x$regle[x$garantie == "rente_conjoint"], 4L), unique(unname(as.list(y[c("valeur_regle", "valeur_retenue", "depassement")])))) },
              list(c("rente_conjoint id_dossier=SI3|GS2_CT9", exclues_454(c("SI5|GS2", "SI6|GS2_CT10", "SI6|GS2_CT9"))),
                   c("contrat_sans_dossier_rente", rep("unite_couverture_exclue", 3L)), list(rep(NA_real_, 6L), rep(TRUE, 6L))))
verifier_egal("#454 : aucune ligne unite_couverture_exclue ni contrat_sans_dossier_rente dans les références des 26 couples, que la batterie de reproductibilité compare aux résultats",
              { f <- list.files(file.path(racine, "tests", "reference"), "^resultat\\.txt$", recursive = TRUE, full.names = TRUE)
                x <- vapply(f, function(z) { l <- readLines(z, encoding = "UTF-8"); l <- l[startsWith(l, "indicateurs/regle\t")]
                  c(length(l), sum(grepl("unite_couverture_exclue|contrat_sans_dossier_rente", l))) }, c(0, 0), USE.NAMES = FALSE)
                list(ncol(x), unique(x[1L, ]), sum(x[2L, ])) }, list(nrow(COUPLES_REFERENCE), 1, 0))

section("rentes à constituer : enfant posthume ou né après l'arrêté (#299, rang 5 de B4b ; spécification de B4b, § 5 (erratum 1.0.7) et § 6.2, lignes K8, K12 et K13)")
# Base construite construite-rentes-03 (= construite-rentes-02 + K8, K12 et K13, M1139, M1142 à
# M1144 ; tests/b4_bases.R) et couple R5 (plan et déclarations de R4, décision du mainteneur du 7
# décembre 2026, M1142). Valeurs en dur : mesurées par le package (R 4.3.3) et recalculées par un
# second chemin en R de base sans provie (chemin2_299() ci-dessous, à 1e-10 relatif).
i_r5 <- match("R5", COUPLES_REFERENCE$couple)
e_r5 <- entrees_couple(i_r5)
r_r5 <- calculer_couple(e_r5)
p_r5 <- r_r5$provisions[r_r5$provisions$segmentation == "ensemble", , drop = FALSE]
d_r5 <- r_r5$dossiers[r_r5$dossiers$poste == "rentes_a_constituer", , drop = FALSE]
b02 <- b4_base_construite_rentes_02()
tete <- function(x, n) { y <- x[seq_len(n), , drop = FALSE]; rownames(y) <- NULL; y }
ajoutees <- function(t, cle) {
  x <- e_r5$base[[t]]
  x[[cle]][-seq_len(nrow(b02[[t]]))]
}
verifier_egal("#299, § 6.2 (M1139, M1144) : construite-rentes-03 = construite-rentes-02 (lignes de tête de chaque table identical()) plus K8, K12 et K13 (dont l'événement EV6 de RE14) ; plan de R4",
              list(identical(names(e_r5$base), names(b02)),
                   all(vapply(names(b02), function(t) identical(tete(e_r5$base[[t]], nrow(b02[[t]])), tete(b02[[t]], nrow(b02[[t]]))), NA)),
                   ajoutees("assures", "id_assure"), ajoutees("affiliations", "id_affiliation"), ajoutees("sinistres", "id_sinistre"),
                   ajoutees("dossiers", "id_dossier"), ajoutees("famille", "id_membre"), ajoutees("beneficiaires", "id_beneficiaire"),
                   ajoutees("rentes", "id_rente"), ajoutees("evenements", "id_evenement"),
                   sum(vapply(c("extraction", "adherents", "contrats", "garanties_souscrites", "parametres", "prestations",
                                "cotisations"), function(t) nrow(e_r5$base[[t]]) - nrow(b02[[t]]), 0L)),
                   identical(e_r5$plan, e_r4$plan)),
              list(TRUE, TRUE, c("AS8", "AS12", "AS13", "AS14"), c("AF8", "AF12", "AF13", "AF14"), c("SI8", "SI12", "SI13", "SI14"),
                   c("DE8", "DD8", "DE12", "DD12", "DE13", "DD13", "DE14", "DD14"), c("ME8", "ME8", "ME12", "ME13", "ME14"),
                   c("BE5", "BE6", "BE7"), c("RE8", "RE13", "RE14"), "EV6", 0L, TRUE))
vue_r5 <- b2_ns$vue_a_date(e_r5$base, A316, e_r5$plan$donnees, e_r5$plan$conventions, GAR_RENTES)
f_r5 <- function(c1) b2_ns$valeurs_vue(vue_r5, "famille", c1)
k_me <- which(f_r5("id_membre") %in% c("ME8", "ME12", "ME13", "ME14"))
verifier_egal("#299, § 5 : lignes de famille valables à l'arrêté : ME8 `a_naitre` sans naissance (sa correction, née le 2026-01-14, saisie le 2026-01-20, hors de la vue) ; ME12 né le 2026-01-15 (naissance enregistrée postérieure à l'arrêté) ; ME13 et ME14 nés le 2025-11-15 et le 2025-11-20 (après la survenance, avant l'arrêté) ; bilan : détections de R4 seules (aucun D02a : enfants)",
              list(f_r5("id_membre")[k_me], f_r5("situation")[k_me], format(f_r5("date_naissance")[k_me]),
                   identical(sort(paste(r_r5$donnees$controles$code, r_r5$donnees$controles$identifiants), method = "radix"),
                             sort(paste(cb_r4$controles$code, cb_r4$controles$identifiants), method = "radix"))),
              list(c("ME8", "ME12", "ME13", "ME14"), c("a_naitre", "autre", "autre", "autre"), c(NA, "2026-01-15", "2025-11-15", "2025-11-20"),
                   TRUE))
st_r5 <- situations_poste(vue_r5, "rente_education")
verifier_egal("#299, § 4.2 : situations de rente_education : DE12 (S2a avec famille, membre ME12, éligible : enfant vivant à la survenance), puis SI5, SI6, SI7 de R4 ; DE8 et DE13 (rentes non ouvertes, S1) hors de situations_rentes_a_constituer()",
              st_r5[c("cle", "situation", "sans_famille", "membres")],
              data.frame(cle = c("DE12", "SI5|GS3", "SI6|GS3", "SI7|GS3"),
                         situation = c("dossier_sans_rente", "instruction_pendante", "instruction_pendante", "instruction_absente"),
                         sans_famille = c(FALSE, NA, NA, NA), membres = c("ME12", "", "", ""), stringsAsFactors = FALSE))
# valeurs en dur (package, R 4.3.3), recalculées par chemin2_299() ; K13 : DE13 (rentes à
# constituer, naissance constatée), DE14 (rente en service : rentes_en_service, arrerages_echus)
v_r5 <- c(DE12 = 110157.5855685511, DE13 = 105934.1680990263, DE8 = 101683.9251402010)
v_de14 <- c(rentes_en_service = 97072.2679844376, arrerages_echus = 387.1666666667)
x1739 <- lapply(GAR_RENTES, function(g) { x <- p_r5[p_r5$garantie == g, , drop = FALSE]; list(x$poste, x$montant, x$nombre_dossiers, x$statut_calcul) })
verifier_egal("#299, § 5 : R5, totaux (rente_conjoint : ceux de R4, 1 682 542,9926622724 ; rente_education : rentes_a_constituer 914 357,4314704817 = 596 581,7526627033 de R4 + DE8 + DE12 + DE13, sept unités ; rentes_en_service 257 378,5671246333 et arrerages_echus 3 335,9458333333 = R4 + DE14 ; total 1 175 071,9444284483) ; tardifs (#328) : 0, aucun dossier (N̂ = 0)",
              Map(function(z, k) { z[[2L]] <- z[[2L]][-k]; z }, x1739, list(c(1L, 3L, 4L), 4L)),
              list(list(c("arrerages_echus", "rentes_a_constituer", "rentes_en_service", "tardifs", "total"),
                        c(1682542.9926622724, 1682542.9926622724), c(0L, 6L, 0L, 0L, 6L), rep("calcule", 5L)),
                   list(c("arrerages_echus", "rentes_a_constituer", "rentes_en_service", "tardifs", "total"),
                        c(2948.7791666667 + 387.1666666667, 596581.7526627033 + sum(v_r5), 160306.2991401958 + 97072.2679844376,
                          1175071.9444284483),
                        c(2L, 7L, 2L, 0L, 9L), rep("calcule", 5L))),
              tolerance = 1e-10)
# zéros exacts par construction (cellules sans dossier : somme vide ; tardifs : nombre nul, montant affecté à 0)
verifier_egal("#299, § 5 : R5 : arrerages_echus, rentes_en_service et tardifs de rente_conjoint, tardifs de rente_education à 0 exact",
              c(x1739[[1L]][[2L]][c(1L, 3L, 4L)], x1739[[2L]][[2L]][4L]), c(0, 0, 0, 0))
k_new <- d_r5$id_dossier %in% names(v_r5)
verifier_egal("#299, § 4.4 et § 5 (erratum 1.0.7) : DE12 (dossier_sans_rente) et DE8 (rente_non_ouverte), naissance substituée : famille_connue, vap_rente_reconstituee, jugement_expert (S4), sans code ; DE13 (rente_non_ouverte, naissance constatée le 2025-11-15) : exact, sans code ; unités de R4 identical() (montants, situations, statuts, codes)",
              list(d_r5$id_dossier[k_new], d_r5$etat[k_new], format(d_r5$date_entree_etat[k_new]), d_r5$methode[k_new], d_r5$statut_resultat[k_new],
                   d_r5$hypotheses_defaut[k_new], d_r5$montant[k_new],
                   identical(tete(d_r5[!k_new, ], sum(!k_new)), tete(d_r4, nrow(d_r4)))),
              list(c("DE12", "DE13", "DE8"), c("dossier_sans_rente", "rente_non_ouverte", "rente_non_ouverte"), c("2025-11-14", "2025-11-24", "2025-12-10"),
                   rep("vap_rente_reconstituee", 3L), c("jugement_expert", "exact", "jugement_expert"), c("", "", ""), unname(v_r5), TRUE),
              tolerance = 1e-10)
d14 <- r_r5$dossiers[r_r5$dossiers$id_dossier == "DE14", , drop = FALSE]
verifier_egal("#299, § 5 (G2) : DE14, rente en service ouverte le 2025-10-01, avant la naissance de ME14 (2025-11-20) : rentes_en_service et arrerages_echus, vap_rente et termes_echus_non_payes, exact, sans code ; montants en dur",
              list(d14$poste, d14$etat, d14$methode, d14$statut_resultat, d14$hypotheses_defaut, d14$montant),
              list(c("arrerages_echus", "rentes_en_service"), c("service", "service"), c("termes_echus_non_payes", "vap_rente"), c("exact", "exact"),
                   c("", ""), unname(v_de14[c("arrerages_echus", "rentes_en_service")])), tolerance = 1e-10)
# second chemin (R de base, sans provie) : naissance retenue (enregistrée si elle est antérieure
# ou égale à l'arrêté ; sinon lendemain de l'arrêté, 2026-01-01) ; premier mois dû : premier jour
# de mois au moins égal à max(premier jour du mois qui suit la survenance, naissance) ; charge
# jusqu'à 18 ans (situation a_naitre ou autre : ni études ni handicap), service certain ; montant
# au palier de l'âge au mois (0,10 jusqu'à 11 ans, 0,15 de 12 à 17 ans), revalorisé de 1 % au
# 1er janvier de (A, p] ; termes trimestriels échus ; terme de date <= A : échu, probabilité 1,
# sans actualisation, chargement 1 % ; terme postérieur : frais 3 %, actualisation au taux du
# tarif 1,25 % (exact_exact). Rend c(echus, futurs).
chemin2_299 <- local({
  an <- function(d) as.POSIXlt(d)$year + 1900L
  mo <- function(d) as.POSIXlt(d)$mon + 1L
  premier <- function(y, m) as.Date(sprintf("%04d-%02d-01", y + (m - 1L) %/% 12L, (m - 1L) %% 12L + 1L))
  anniv <- function(nai, k) { x <- as.POSIXlt(nai); as.Date(sprintf("%04d-%02d-%02d", x$year + 1900L + k, x$mon + 1L, x$mday)) }
  age_rev <- function(nai, d) { a <- an(d) - an(nai); if (format(d, "%m%d") < format(nai, "%m%d")) a - 1L else a }
  duree <- function(a, b) {
    s <- 0
    for (y in an(a):an(b)) {
      f <- as.numeric(as.Date(sprintf("%04d-12-31", y))); d0 <- as.numeric(as.Date(sprintf("%04d-12-31", y - 1L)))
      j <- min(as.numeric(b), f) - max(as.numeric(a), d0)
      if (j > 0) s <- s + j / (f - d0)
    }
    s
  }
  function(naissance, surv, base_annuelle) {
    nai <- if (is.na(naissance) || naissance > A316) A316 + 1 else naissance
    debut <- max(premier(an(surv), mo(surv) + 1L), nai)
    p <- if (format(debut, "%d") == "01") debut else premier(an(debut), mo(debut) + 1L)
    fin <- anniv(nai, 18)
    flux <- list()
    while (p < fin) {
      a <- age_rev(nai, p)
      m <- base_annuelle * (if (a <= 11) 0.10 else if (a <= 17) 0.15 else 0.20) / 12 * 1.01^max(0L, an(p) - an(A316))
      q <- as.character((an(p) * 12L + mo(p) - 1L) %/% 3L)
      flux[[q]] <- c(flux[[q]], m)
      p <- premier(an(p), mo(p) + 1L)
    }
    tot <- c(echus = 0, futurs = 0)
    for (k in names(flux)) {
      q <- as.integer(k)
      date <- premier((q * 3L) %/% 12L, (q * 3L) %% 12L + 4L) - 1
      if (date <= A316) tot["echus"] <- tot["echus"] + sum(flux[[k]]) * 1.01
      else tot["futurs"] <- tot["futurs"] + sum(flux[[k]]) * 1.03 * 1.0125^(-duree(A316, date))
    }
    tot
  }
})
c2_de14 <- chemin2_299(D("2025-11-20"), D("2025-09-10"), 46000)
verifier_egal("#299, § 5 : second chemin en R de base, sans provie (naissance retenue, premier mois dû, palier de la naissance, service certain) = valeurs en dur, à 1e-10 relatif : DE12, DE13, DE8 ; DE14 (rentes_en_service, arrerages_echus)",
              list(c(DE12 = sum(chemin2_299(D("2026-01-15"), D("2025-10-25"), 52000)), DE13 = sum(chemin2_299(D("2025-11-15"), D("2025-10-08"), 50000)),
                     DE8 = sum(chemin2_299(NA, D("2025-11-20"), 48000))),
                   c(rentes_en_service = unname(c2_de14["futurs"]), arrerages_echus = unname(c2_de14["echus"]))),
              list(v_r5, v_de14), tolerance = 1e-10)
ech_r5 <- r_r5$echeanciers[r_r5$echeanciers$type_flux == "rente_periodique", , drop = FALSE]
ech_k <- function(k) {
  x <- ech_r5[ech_r5$cle == k & ech_r5$poste == "rentes_a_constituer", , drop = FALSE]
  list(nrow(x), format(range(x$date)), x$flux[1L], unique(x$probabilite), unique(x$etat), any(x$date <= A316))
}
verifier_egal("#299, § 5 : échéanciers de DE8 et DE12 : 72 termes du 2026-03-31 au 2043-12-31 (mois antérieurs à la naissance non dus : aucun terme échu ; charge jusqu'aux 18 ans, le 2044-01-01) ; premier terme 1 212 = 48 000 x 0,10 / 4 x 1,01 et 1 313 = 52 000 x 0,10 / 4 x 1,01 (palier de la naissance, revalorisé au 2026-01-01) ; probabilité 1 ; état enfant_a_charge",
              list(ech_k("DE8"), ech_k("DE12")),
              list(list(72L, c("2026-03-31", "2043-12-31"), 1212, 1, "enfant_a_charge", FALSE),
                   list(72L, c("2026-03-31", "2043-12-31"), 1313, 1, "enfant_a_charge", FALSE)), tolerance = 1e-12)
e13 <- ech_r5[ech_r5$cle == "DE13", , drop = FALSE]
e14 <- ech_r5[ech_r5$cle == "DE14", , drop = FALSE]
verifier_egal("#299, § 5 (G1, G2) : premier terme de DE13 (rentes à constituer) et de DE14 (arrerages_echus) au 2025-12-31, échu, d'un seul mois (décembre ; novembre, commencé avant la naissance, non dû) : 50 000 x 0,10 / 12 et 46 000 x 0,10 / 12, probabilité 1 ; DE13 : 74 lignes (73 termes, celui du 2037-12-31 en deux tranches de palier, 12 ans le 2037-11-15) jusqu'au 2043-12-31 (octobre et novembre 2043 dus, 18 ans le 2043-11-15) ; DE14 : 73 lignes futures en rentes_en_service",
              list(e13$poste[1L], format(e13$date[1L]), e13$flux[1L], e13$probabilite[1L], nrow(e13), format(max(e13$date)),
                   e14$poste[1L], format(e14$date[1L]), e14$flux[1L], sum(e14$poste == "rentes_en_service")),
              list("rentes_a_constituer", "2025-12-31", 50000 * 0.10 / 12, 1, 74L, "2043-12-31",
                   "arrerages_echus", "2025-12-31", 46000 * 0.10 / 12, 73L), tolerance = 1e-12)
# rente de classe service avec un bénéficiaire à naître : arrêt maintenu (spécification de B4,
# § B.24 ; spécification de B4b, § 5) ; RE8 hors des rentes à constituer
ev8 <- function(e) {
  e$base$evenements <- rbind(e$base$evenements,
                             b2_tab("evenements", id_evenement = "EV8", id_sinistre = "SI8", id_dossier = "DE8", id_rente = "RE8",
                                    type_evenement = "ouverture_service", date_effet = D("2025-12-01"), date_saisie = D("2025-12-12"),
                                    montant = 4800))
  e
}
e_srv <- ev8(e_r5)
r_srv <- calculer_couple(e_srv)
p_srv <- r_srv$provisions[r_srv$provisions$segmentation == "ensemble" & r_srv$provisions$garantie == "rente_education", , drop = FALSE]
verifier_egal("#299, § 5 : RE8 en service (ouverture_service d'effet 2025-12-01), ME8 à naître : rentes_en_service et arrerages_echus de rente_education arrêtés famille_non_determinee ; rentes_a_constituer sans DE8 (914 357,4314704817 - 101 683,9251402010)",
              list(p_srv$motif_arret[p_srv$poste %in% c("rentes_en_service", "arrerages_echus")], p_srv$montant[p_srv$poste == "rentes_a_constituer"],
                   "DE8" %in% r_srv$dossiers$id_dossier[r_srv$dossiers$poste == "rentes_a_constituer"]),
              list(rep("famille_non_determinee", 2L), 914357.4314704817 - 101683.9251402010, FALSE), tolerance = 1e-10)
# critère G1/G2 de l'erratum 1.0.7 (§ 5) : ME8 né le 2025-12-10 (ligne `a_naitre` remplacée par
# une naissance constatée, situation autre) : en rentes à constituer comme en service (ouverture
# d'effet 2025-12-01, antérieure à la naissance), 101 683,9251402010, la valeur de DE8 sous la
# naissance substituée ; naissance constatée : exact
ne_me8 <- function(e) {
  k <- which(e$base$famille$id_membre == "ME8" & is.na(e$base$famille$date_naissance))
  e$base$famille$date_naissance[k] <- D("2025-12-10")
  e$base$famille$situation[k] <- "autre"
  e
}
r_g1 <- calculer_couple(ne_me8(e_r5))
r_g2 <- calculer_couple(ev8(ne_me8(e_r5)))
de8 <- function(r, poste) { x <- r$dossiers[r$dossiers$id_dossier == "DE8" & r$dossiers$poste %in% poste, , drop = FALSE]; list(x$poste, x$statut_resultat, sum(x$montant)) }
verifier_egal("#299, § 5, critère G1/G2 : ME8 né le 2025-12-10 : DE8 en rentes à constituer (G1) et en service, ouverture d'effet 2025-12-01 (G2 : rentes_en_service seul, aucun mois échu), 101 683,9251402010, exact",
              list(de8(r_g1, "rentes_a_constituer"), de8(r_g2, c("rentes_en_service", "arrerages_echus"))),
              list(list("rentes_a_constituer", "exact", 101683.9251402010),
                   list("rentes_en_service", "exact", 101683.9251402010)), tolerance = 1e-10)
# naissance retenue et origine de survie sous une loi de survie de l'enfant (constat (2) de l'audit
# léger) : catalogue modifié (transitions depuis enfant_a_charge et enfant_etudes sous l'usage
# mortalite_handicape) et loi unisexe rentes_fictive_299_u, de formule celle de
# rentes_fictive_b4_f (b_F = 1e-5) étendue à la génération 2026 ; conventions de R4 (âge exact,
# `uniforme` : survie (1 - s_t q) / (1 - s_o q) dans le pas de l'âge 0, grille aux veilles des
# anniversaires, survie_conditionnelle()). Probabilité d'un terme trimestriel échu : moyenne, sur
# ses trois mois, de la survie de l'origine de survie à la veille du premier jour du mois, ramenée
# à l'origine (mesuré). DE8 (naissance substituée, 2026-01-01, génération 2026, origine de survie
# la naissance, s_o = 1 / 365 depuis la veille 2025-12-31) : premier terme
# (1 + [(1 - 31 q / 365) + (1 - 59 q / 365)] / (1 - q / 365)) / 3, q = q(2026, 0) ; DE13 (naissance
# constatée le 2025-11-15, génération 2025, origine de survie l'arrêté, s_o = 47 / 365 depuis la
# veille 2025-11-14) : second terme (le premier est échu), même forme, jours 47, 78 et 106,
# q = q(2025, 0). Une naissance tenue à A (génération 2025) donnerait au premier terme de DE8 la
# première forme sous q(2025, 0).
gen_299 <- 1920:2026
q_299 <- function(g, x) 0.8 * pmin(1, (1 - exp(-(2e-4 + 1e-5 * 1.1^x)))) * 0.99^(g - 1950)
t_299 <- b2_ns$construire_table(data.frame(generation = rep(gen_299, each = 112L), age = rep(0:111, length(gen_299)),
                                           lx = unlist(lapply(gen_299, function(g) cumprod(c(100000, 1 - c(q_299(g, 0:109), 1)))),
                                                       use.names = FALSE)),
                                "lx_generation", "rentes_fictive_299_u", "fictive", B4_PROVENANCE)
k_299 <- catalogue_garanties()
k_299$transitions <- rbind(k_299$transitions,
                           data.frame(depuis = c("enfant_a_charge", "enfant_etudes"), vers = "enfant_decede", usage = "mortalite_handicape",
                                      pas = "an", axes = "age", decomposition = "", usage_part = "", stringsAsFactors = FALSE))
cp_299 <- canoniser_plan(e_r5$plan)
cp_299$tables$mortalite_handicape <- list(identifiant = "rentes_fictive_299_u", empreinte = t_299$origine$empreinte, statut = "fictive",
                                          hors_axes = "refus")
rt_299 <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp_299$tables), c(e_r5$tables, list(rentes_fictive_299_u = t_299)),
                                b2_ns$.usages_exiges(b2_ns$.postes_plan(cp_299, k_299), cp_299, k_299))$tables
x_299 <- b2_ns$calculer_engagement(b2_ns$vue_a_date(e_r5$base, A316, cp_299$donnees, cp_299$conventions, GAR_RENTES), cp_299, rt_299,
                                   k_299, "rente_education", "rentes_a_constituer")
m_299 <- function(q, o, a, c) (1 + ((1 - a * q / 365) + (1 - c * q / 365)) / (1 - o * q / 365)) / 3
pr_299 <- function(k, j) x_299$echeanciers$probabilite[x_299$echeanciers$cle == k & x_299$echeanciers$type_flux == "rente_periodique"][j]
verifier_egal("#299, § 5 (erratum 1.0.7) : sous une loi unisexe de l'enfant couvrant la génération 2026 : poste calculé ; premier terme de DE8 (naissance au lendemain de l'arrêté, origine de survie la naissance) et second terme de DE13 (naissance constatée, origine l'arrêté) recalculés de la formule de la table, à 1e-14 ; distinct de la naissance tenue à A",
              list(x_299$cellules$motif_arret, pr_299("DE8", 1L), pr_299("DE13", 2L), abs(pr_299("DE8", 1L) - m_299(q_299(2025, 0), 1, 31, 59)) > 1e-9),
              list(NA_character_, m_299(q_299(2026, 0), 1, 31, 59), m_299(q_299(2025, 0), 47, 78, 106), TRUE), tolerance = 1e-14)
# témoin (constat (3) de l'audit léger) : un membre autre qu'un enfant né après la survenance
# n'est pas posthume ; sa naissance est hors du domaine de D02a (R11, M662), qui exige une
# déclaration : ME13 de lien autre, sans situation : calculer_provisions() refuse
# (declaration_manquante, D02a)
e_ne <- e_r5
k_ne <- e_ne$base$famille$id_membre == "ME13"
e_ne$base$famille$lien[k_ne] <- "autre"
e_ne$base$famille$situation[k_ne] <- NA
cb_ne <- controler_base(e_ne$base, A316, e_ne$plan$donnees, e_ne$plan$conventions)
verifier_egal("#299, § 5 (témoin) : ME13 de lien autre, né après la survenance : D02a (famille.date_naissance) détecté ; calculer_couple() refuse declaration_manquante (D02a)",
              list(any(cb_ne$controles$code == "D02a" & cb_ne$controles$table == "famille" & grepl("^ME13", cb_ne$controles$identifiants)),
                   tryCatch({ calculer_couple(e_ne); NA_character_ }, refus_provie = function(x) c(x$motif, x$identifiants))),
              list(TRUE, c("declaration_manquante", "D02a")))
# enfant fictif de la structure familiale par défaut, sans sexe (erratum 1.0.6, § 4.5 ; test
# manquant du handoff) : sous une loi de sortie de l'enfant à charge et en études déclarée par sexe
# (catalogue modifié : transitions depuis enfant_a_charge et enfant_etudes sous l'usage
# mortalite_handicape, déclaré par sexe dans le plan de R4), le poste est arrêté
# famille_non_determinee (plus petite clé : SI5|GS3) ; témoins : catalogue livré (aucune
# loi de l'enfant à charge, valeur de R4) ; loi unisexe de l'enfant (remède du § 4.5 : poste calculé)
cp_316 <- canoniser_plan(e_r4$plan)
v_316 <- b2_ns$vue_a_date(e_r4$base, A316, cp_316$donnees, cp_316$conventions, GAR_RENTES)
rt_316 <- function(cp) b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp$tables), e_r4$tables,
                                             b2_ns$.usages_exiges(b2_ns$.postes_plan(cp, k316), cp, k316))$tables
k316_sexe <- k316
k316_sexe$transitions <- rbind(k316_sexe$transitions,
                               data.frame(depuis = c("enfant_a_charge", "enfant_etudes"), vers = "enfant_decede", usage = "mortalite_handicape",
                                          pas = "an", axes = "age", decomposition = "", usage_part = "", stringsAsFactors = FALSE))
cp_uni <- cp_316
cp_uni$tables$mortalite_handicape <- cp_316$tables$mortalite_handicape$F
p6_sexe <- function(cp, k) {
  x <- b2_ns$calculer_engagement(v_316, cp, rt_316(cp), k, "rente_education", "rentes_a_constituer")
  list(x$cellules$motif_arret, attr(x$cellules, "identifiant_arret"), x$cellules$montant)
}
verifier_egal("#316, erratum 1.0.6, § 4.5 : enfant fictif sans sexe sous une loi de l'enfant déclarée par sexe : rentes_a_constituer de rente_education arrêté famille_non_determinee (SI5|GS3) ; témoins : catalogue livré, 596 581,7526627033 (R4) ; loi unisexe (rentes_fictive_b4_f), calculé, 596 025,8068853003",
              list(p6_sexe(cp_316, k316_sexe), p6_sexe(cp_316, k316), p6_sexe(cp_uni, k316_sexe)),
              list(list("famille_non_determinee", "SI5|GS3", NA_real_), list(NA_character_, NULL, 596581.7526627033),
                   list(NA_character_, NULL, 596025.80688530032)), tolerance = 1e-10)

section("rentes à constituer : corrections de la revue finale de B4b (règle 10 ; C1, Q2, CR1, CR4, CR5, C3)")
# Montages sur les couples R4 et R5 (valeurs mesurées par le package, R 4.3.3). Refus capturé :
# motif, identifiant, table et colonne.
refus_299 <- function(e) {
  tryCatch({ calculer_couple(e); NA_character_ },
           refus_provie = function(x) c(x$motif, x$identifiants, x$table, x$colonne))
}
poste_hyp <- function(e, motif, poste) {
  e$plan$donnees$hypotheses <- lapply(e$plan$donnees$hypotheses, function(x) { if (x$motif == motif) x$poste <- poste; x })
  e
}
# C1 : D03d déclarée pour rentes_en_service seulement (ni rentes_a_constituer, ni tous) : refus R2
# declaration_manquante, plus petit assuré en cause (AS4, DC4 ; AS6, SI6) ; avant : calcul sans
# code, SI6|GS2 233 680,4229706141
# Q2 : D13 déclarée pour rentes_en_service seulement : refus R2 declaration_manquante (SI7) ;
# avant : SI7 sorti du poste en silence. Témoin : D13 sous S (signalement), SI7 hors du poste,
# sans refus (rente_conjoint 1 387 250,4147612583 = R4 - SI7|GS2 ; rente_education
# 457 342,0055100836 = R4 - SI7|GS3)
e_d13s <- e_r4
e_d13s$plan$donnees$hypotheses <- c(Filter(function(x) x$motif != "D13", e_r4$plan$donnees$hypotheses),
                                    lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
                                      list(motif = "D13", referentiel = r, poste = "tous", valeur = "signalement")))
r_d13s <- calculer_couple(e_d13s)
p_d13s <- r_d13s$provisions[r_d13s$provisions$segmentation == "ensemble" & r_d13s$provisions$poste == "rentes_a_constituer", , drop = FALSE]
verifier_egal("C1, Q2 : D03d ou D13 déclarée pour un autre poste seulement : refus declaration_manquante (AS4, assures.situation_familiale ; SI7, sinistres.date_instruction) ; témoin D13 sous S : SI7 hors du poste, sans refus",
              list(refus_299(poste_hyp(e_r4, "D03d", "rentes_en_service")), refus_299(poste_hyp(e_r4, "D13", "rentes_en_service")),
                   p_d13s$montant, any(grepl("^SI7", r_d13s$dossiers$id_dossier[r_d13s$dossiers$poste == "rentes_a_constituer"]))),
              list(c("declaration_manquante", "AS4", "assures", "situation_familiale"),
                   c("declaration_manquante", "SI7", "sinistres", "date_instruction"),
                   c(1682542.9926622724 - 295292.5779010140, 596581.7526627033 - 139239.7471526196), FALSE),
              tolerance = 1e-10)
# CR1 et son complément (décisions du mainteneur du 8 décembre 2026) : décès connu du bénéficiaire
# au plus tard à l'arrêté, lu comme un fait, avant comme après la survenance. S2a avec famille :
# ME3 (DC3, survenance de SI3 le 2025-10-12) mort le 2025-11-20 : seul novembre est dû,
# 9 000 / 12 x 1,01 = 757,50, exact, sans code (avant : 350 144,9446024489) ; mort à l'arrêté
# (2025-12-31) : novembre et décembre, 1 515 (borne <= arrêté ; avant : 350 144,9446024489) ; mort
# le jour de la survenance : membre vivant à la survenance, éligible (spécification de B4b, § 4.2,
# erratum 1.0.6), aucun mois dû (CR1), 0 ; mort avant la survenance (2025-10-01) : hors de
# l'éligibilité S2a, 0 (inchangé). S1 : ME1 (DC1, survenance de SI1 le 2025-12-05, début du service
# le 2026-01-01) mort le 2025-12-20 : aucun mois dû, 0 (avant : 310 869,1612544446) ; mort avant
# la survenance (2025-11-01) : 0, exact, sans code (complément de CR1 ; avant : 310 869,1612544446)
deces_me <- function(e, membre, d) { e$base$famille$date_deces[e$base$famille$id_membre == membre] <- D(d); e }
unite_299 <- function(e, cle) {
  r <- calculer_couple(e)
  d <- r$dossiers[r$dossiers$poste == "rentes_a_constituer" & r$dossiers$id_dossier == cle, , drop = FALSE]
  p <- r$provisions[r$provisions$segmentation == "ensemble" & r$provisions$garantie == "rente_conjoint" &
                      r$provisions$poste == "rentes_a_constituer", , drop = FALSE]
  list(d$montant, d$statut_resultat, d$hypotheses_defaut, p$montant)
}
u1985 <- list(unite_299(deces_me(e_r4, "ME3", "2025-11-20"), "DC3"), unite_299(deces_me(e_r4, "ME3", "2025-12-31"), "DC3"),
              unite_299(deces_me(e_r4, "ME3", "2025-10-12"), "DC3"), unite_299(deces_me(e_r4, "ME3", "2025-10-01"), "DC3"),
              unite_299(deces_me(e_r4, "ME1", "2025-12-20"), "DC1"), unite_299(deces_me(e_r4, "ME1", "2025-11-01"), "DC1"))
verifier_egal("CR1 : décès connu du bénéficiaire : DC3 (ME3 mort le 2025-11-20) 757,50, exact, sans code ; ME3 mort à l'arrêté, 1 515 ; ME3 mort le jour de la survenance, 0 ; ME3 mort avant la survenance, 0 (éligibilité S2a) ; DC1 (S1, ME1 mort le 2025-12-20, avant le début du service ; mort le 2025-11-01, avant la survenance) 0, exact ; totaux de rente_conjoint",
              c(u1985[1:2], lapply(u1985[3:6], `[`, -1L)),
              list(list(9000 / 12 * 1.01, "exact", "", 1682542.9926622724 - 350144.9446024489 + 757.5),
                   list(2 * 9000 / 12 * 1.01, "exact", "", 1682542.9926622724 - 350144.9446024489 + 1515),
                   list("exact", "", 1682542.9926622724 - 350144.9446024489),
                   list("exact", "", 1682542.9926622724 - 350144.9446024489),
                   list("exact", "", 1682542.9926622724 - 310869.1612544446),
                   list("exact", "", 1682542.9926622724 - 310869.1612544446)), tolerance = 1e-10)
# zéros exacts par construction (somme vide : aucune ligne d'échéancier)
verifier_egal("CR1 : décès connu du bénéficiaire : quatre unités à 0 exact", lapply(u1985[3:6], `[[`, 1L), rep(list(0), 4L))
# complément de CR1, S2a par la table beneficiaires (BE9 : ME3 conjoint_survivant de DC3) : le
# bénéficiaire désigné n'est pas filtré par l'éligibilité ; mort avant la survenance (2025-10-01) :
# DC3 0, exact, sans code (avant : 350 144,9446024489) ; sans décès : 350 144,9446024489 (témoin)
e_be9 <- e_r4
e_be9$base$beneficiaires <- rbind(e_be9$base$beneficiaires, b2_tab("beneficiaires", id_beneficiaire = "BE9", id_dossier = "DC3",
                                                                   id_membre = "ME3", qualite = "conjoint_survivant", part = 1,
                                                                   date_saisie = D("2025-11-06")))
verifier_egal("complément de CR1 : S2a par beneficiaires, ME3 mort avant la survenance : DC3 0, exact, sans code ; témoin sans décès 350 144,9446024489",
              unite_299(e_be9, "DC3")[1:3], list(350144.9446024489, "exact", ""), tolerance = 1e-10)
# zéro exact par construction (somme vide : aucune ligne d'échéancier)
verifier_egal("complément de CR1 : ME3 mort avant la survenance : DC3 0 exact, sans code",
              unite_299(deces_me(e_be9, "ME3", "2025-10-01"), "DC3")[1:3], list(0, "exact", ""))
# 5 (b) : décès connu ailleurs (date_deces_connu, S1) : ME1 membre de l'assuré AS2 (id_assure_membre),
# mort le 2025-12-08 (survenance de SI2, cas (i) de D07a) : DC1 0, exact, sans code (avant :
# 310 869,1612544446) ; une hypothèse D07a regle déclarée est sans effet
e_d07 <- e_r4
e_d07$base$famille$id_assure_membre[e_d07$base$famille$id_membre == "ME1"] <- "AS2"
e_d07h <- e_d07
e_d07h$plan$donnees$hypotheses <- c(e_d07$plan$donnees$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
  list(motif = "D07a", referentiel = r, poste = "tous", valeur = "regle")))
u2013 <- list(unite_299(e_d07, "DC1"), unite_299(e_d07h, "DC1"))
verifier_egal("CR1, date_deces_connu (S1) : DC1 0, exact, sans code ; D07a regle sans effet",
              lapply(u2013, `[`, -1L), rep(list(list("exact", "", 1682542.9926622724 - 310869.1612544446)), 2L), tolerance = 1e-10)
# zéros exacts par construction (somme vide : aucune ligne d'échéancier)
verifier_egal("CR1, date_deces_connu (S1) : DC1 0 exact, D07a regle sans effet", lapply(u2013, `[[`, 1L), rep(list(0), 2L))
# CR5 : enfant mort le jour de la survenance (ME11B, SI11, 2019-03-10) : vivant à la survenance
# (erratum 1.0.2), il borne l'âge imputé de ME11A (D03a) comme sans décès : DE11 à ses valeurs de
# R4, en service 160 306,2991401958 (avant : 151 253,7803650702, -9 052,52) et arrérages échus
# 2 948,779166666666 (avant : 2 970,381944444444)
r_cr5 <- calculer_couple(deces_me(e_r4, "ME11B", "2019-03-10"))
verifier_egal("CR5 : ME11B mort le jour de la survenance : DE11 rentes_en_service 160 306,2991401958 et arrerages_echus 2 948,779166666666, valeurs de R4",
              vapply(c("rentes_en_service", "arrerages_echus"), function(p)
                r_cr5$dossiers$montant[r_cr5$dossiers$id_dossier == "DE11" & r_cr5$dossiers$poste == p], 0, USE.NAMES = FALSE),
              c(160306.2991401958, 2948.779166666666), tolerance = 1e-10)
# C3 : borne naissance = arrêté (R5, ME12 né le 2025-12-31) : naissance constatée, non substituée :
# DE12 110 157,5855685511 (même montant que la naissance substituée au lendemain de l'arrêté),
# exact, sans code ; le statut distingue les deux (jugement_expert sous la substitution)
e_c3 <- e_r5
e_c3$base$famille$date_naissance[e_c3$base$famille$id_membre == "ME12"] <- D("2025-12-31")
r_c3 <- calculer_couple(e_c3)
d_c3 <- r_c3$dossiers[r_c3$dossiers$id_dossier == "DE12", , drop = FALSE]
verifier_egal("C3 : ME12 né à l'arrêté (2025-12-31) : DE12 110 157,5855685511, exact, sans code",
              list(d_c3$montant, d_c3$statut_resultat, d_c3$hypotheses_defaut), list(110157.5855685511, "exact", ""),
              tolerance = 1e-10)
# CR4 : deux flux rente_periodique pour rente_conjoint au catalogue : erreur interne, avant tout
# calcul (depuis #326 : levée par garantie_plusieurs_beneficiaires(), règle unique lue par
# .rentes_constituer_calcul() à travers lien_ouverture())
k_cr4 <- k316
k_cr4$flux <- rbind(k_cr4$flux, k_cr4$flux[k_cr4$flux$code_garantie == "rente_conjoint" & k_cr4$flux$type_flux == "rente_periodique", ,
                                           drop = FALSE])
verifier("CR4 : deux flux rente_periodique : erreur interne de garantie_plusieurs_beneficiaires(), lue par .rentes_constituer_calcul()",
         tryCatch({ b2_ns$calculer_engagement(v_316, cp_316, rt_316(cp_316), k_cr4, "rente_conjoint", "rentes_a_constituer"); FALSE },
                  error = function(x) grepl("^erreur interne de provie : garantie_plusieurs_beneficiaires\\(\\) : 2 flux rente_periodique",
                                            conditionMessage(x))))
# rang des refus de lecture (spécification de B2, § 6.2) : tous les R2 (declaration_manquante)
# avant tout R1 (plan_incomplet). AF3 sans salaire et D03c cadres=40000 (collège ensemble absent) :
# R1 de D03c seul, plan_incomplet AF3 ; avec D03d (ou D13) déclarée pour rentes_en_service
# seulement (R2) : declaration_manquante AS4 (SI7) (avant : plan_incomplet AF3)
e_rang <- e_r4
e_rang$base$affiliations$salaire_reference[e_rang$base$affiliations$id_affiliation == "AF3"] <- NA
e_rang$plan$donnees$hypotheses <- c(e_rang$plan$donnees$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
  list(motif = "D03c", referentiel = r, poste = "tous", valeur = "cadres=40000")))
verifier_egal("rang des refus : R1 de D03c seul : plan_incomplet AF3 ; R1 de D03c et R2 de D03d : declaration_manquante AS4 ; R1 de D03c et R2 de D13 : declaration_manquante SI7",
              list(refus_299(e_rang), refus_299(poste_hyp(e_rang, "D03d", "rentes_en_service")),
                   refus_299(poste_hyp(e_rang, "D13", "rentes_en_service"))),
              list(c("plan_incomplet", "AF3", "affiliations", "salaire_reference"),
                   c("declaration_manquante", "AS4", "assures", "situation_familiale"),
                   c("declaration_manquante", "SI7", "sinistres", "date_instruction")))
# rang entre les R2 du calcul par rente et le R1 de D03c (montage de l'audit) : AF3 sans salaire et
# D03c cadres=40000 (R1 de D03c), ME1 et ME3 sans sexe, D03b déclarée pour rentes_en_service
# seulement (R2 du calcul par rente, sexe manquant) : declaration_manquante ME1 (avant :
# plan_incomplet AF3, le R1 de D03c levé avant les R2 du calcul par rente)
e_rang_b <- e_rang
e_rang_b$base$famille$sexe[e_rang_b$base$famille$id_membre %in% c("ME1", "ME3")] <- NA
e_rang_b$plan$donnees$hypotheses <- c(Filter(function(x) x$motif != "D03b", e_rang_b$plan$donnees$hypotheses),
                                      lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
                                        list(motif = "D03b", referentiel = r, poste = "rentes_en_service",
                                             valeur = "conjoint=F;enfant=F;autre=F")))
verifier_egal("rang des refus : R1 de D03c et R2 du calcul par rente (sexe manquant, D03b pour rentes_en_service seulement) : declaration_manquante ME1",
              refus_299(e_rang_b), c("declaration_manquante", "ME1", "famille", "sexe"))
# second décès (décision du mainteneur du 8 décembre 2026) : R4 + garantie souscrite double_effet
# GS5, dossier DD1X sur SI1 et second_deces EV99 au 2025-12-18 (montage de l'audit). Une seule
# rente de conjoint non éteinte sur SI1 (RC1, non_ouvert) : second décès lu comme un fait, DC1 0,
# exact, sans code (avant : 310 869,1612544446). Avec RC9 (rente de conjoint en service dans DC1,
# ouverture_service au 2025-12-01 ; D10f regle et D14 signalement déclarés pour P5) : deux rentes
# non éteintes, poste rentes_a_constituer de rente_conjoint arrêté famille_non_determinee (avant :
# 1 371 673,8314078283, DC1 0 sous D10f)
sd_base <- function(rc9 = FALSE) {
  e <- e_r4
  b <- e$base
  b3 <- b4_base_construite_rentes_01()
  b$garanties_souscrites <- rbind(b$garanties_souscrites, b3$garanties_souscrites[1L, ])
  n <- nrow(b$garanties_souscrites)
  b$garanties_souscrites$id_garantie_souscrite[n] <- "GS5"
  b$garanties_souscrites$code_garantie[n] <- "double_effet"
  b$garanties_souscrites[n, c("type_rente_conjoint", "periodicite_prestation", "terme_prestation")] <- NA
  b$garanties_souscrites$non_remariage[n] <- FALSE
  b$garanties_souscrites$taux_technique_tarif[n] <- 0.0125
  b$garanties_souscrites$versement_double_effet[n] <- "global"
  b$garanties_souscrites$maintien_double_effet[n] <- FALSE
  b$garanties_souscrites$prolongation_handicap[n] <- FALSE
  b$parametres <- rbind(b$parametres, b2_tab("parametres", id_garantie_souscrite = "GS5",
                                             parametre = c("taux_capital", "age_limite", "taux_revalorisation"),
                                             age_min = NA_integer_, age_max = NA_integer_, valeur = c(1, 18, 0)))
  b$dossiers <- rbind(b$dossiers, b2_tab("dossiers", id_dossier = "DD1X", id_sinistre = "SI1", id_garantie_souscrite = "GS5",
                                         date_ouverture = b$dossiers$date_ouverture[b$dossiers$id_dossier == "DC1"]))
  b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = "EV99", id_sinistre = "SI1", id_dossier = "DD1X",
                                             type_evenement = "second_deces", date_effet = D("2025-12-18"),
                                             date_saisie = D("2025-12-20"), source_information = "courrier"))
  if (rc9) {
    b$famille <- rbind(b$famille, transform(b$famille[b$famille$id_membre == "ME1", ], id_membre = "ME1B",
                                            date_saisie = D("2025-12-10")))
    b$rentes <- rbind(b$rentes, b2_tab("rentes", id_rente = "RC9", id_dossier = "DC1", id_membre = "ME1B", date_saisie = D("2025-12-16")))
    b$evenements <- rbind(b$evenements, b2_tab("evenements", id_evenement = "EV98", id_sinistre = "SI1", id_dossier = "DC1",
                                               id_rente = "RC9", type_evenement = "ouverture_service", date_effet = D("2025-12-01"),
                                               date_saisie = D("2025-12-16"), montant = 8000))
    e$plan$donnees$hypotheses <- c(e$plan$donnees$hypotheses, unlist(lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
      list(list(motif = "D10f", referentiel = r, poste = "tous", valeur = "regle"),
           list(motif = "D14", referentiel = r, poste = "tous", valeur = "signalement"))), recursive = FALSE))
  }
  e$base <- b
  e
}
r_sd9 <- calculer_couple(sd_base(TRUE))
p_sd9 <- r_sd9$provisions[r_sd9$provisions$segmentation == "ensemble" & r_sd9$provisions$garantie == "rente_conjoint" &
                            r_sd9$provisions$poste == "rentes_a_constituer", , drop = FALSE]
u2117 <- unite_299(sd_base(), "DC1")
verifier_egal("second décès : une seule rente de conjoint non éteinte : DC1 0, exact, sans code ; deux (RC1 non_ouvert, RC9 service) : rentes_a_constituer de rente_conjoint arrêté famille_non_determinee",
              list(u2117[-1L], list(p_sd9$statut_calcul, p_sd9$motif_arret)),
              list(list("exact", "", 1682542.9926622724 - 310869.1612544446), list("arrete", "famille_non_determinee")),
              tolerance = 1e-10)
# zéro exact par construction (somme vide : aucune ligne d'échéancier)
verifier_egal("second décès : une seule rente de conjoint non éteinte : DC1 0 exact", u2117[[1L]], 0)
# témoin D10f (avis d'actuary) : le même second décès sur une seule rente de conjoint non éteinte,
# D10f regle déclarée pour tous : lu comme un fait, DC1 0, exact, sans code D10f
sd_d10f <- sd_base()
sd_d10f$plan$donnees$hypotheses <- c(sd_d10f$plan$donnees$hypotheses, lapply(c("comptes_sociaux", "solvabilite_2"), function(r)
  list(motif = "D10f", referentiel = r, poste = "tous", valeur = "regle")))
verifier_egal("second décès, une seule rente de conjoint non éteinte, D10f regle pour tous : DC1 0, exact, sans code D10f",
              unite_299(sd_d10f, "DC1")[1:3], list(0, "exact", ""))
# invariance des trois sources du décès (avis d'actuary) : RC3, rente non ouverte de ME3 sur DC3
# (S1, survenance le 2025-10-12, début du service le 2025-11-01) ; base commune : GS5 et dossier
# DD3X (double_effet) sur SI3, SI5 survenu le 2025-11-20 (AF5 close à cette date). Décès de ME3 au
# 2025-11-20 par famille.date_deces, par date_deces_connu (id_assure_membre AS5, cas (i) de D07a)
# ou par date_second_deces (second_deces EV99 de DD3X) : un seul terme échu (novembre), 757,50,
# exact, sans code (avant : 350 144,9446024489, la valeur sans décès, pour les trois)
inv_base <- e_r4
b <- inv_base$base
b$rentes <- rbind(b$rentes, b2_tab("rentes", id_rente = "RC3", id_dossier = "DC3", id_membre = "ME3", date_saisie = D("2025-11-06")))
b$garanties_souscrites <- sd_base()$base$garanties_souscrites
b$parametres <- sd_base()$base$parametres
b$dossiers <- rbind(b$dossiers, b2_tab("dossiers", id_dossier = "DD3X", id_sinistre = "SI3", id_garantie_souscrite = "GS5",
                                       date_ouverture = D("2025-11-05")))
b$sinistres$date_survenance[b$sinistres$id_sinistre == "SI5"] <- D("2025-11-20")
b$affiliations$date_fin[b$affiliations$id_affiliation == "AF5"] <- D("2025-11-20")
inv_base$base <- b
inv_fd <- deces_me(inv_base, "ME3", "2025-11-20")
inv_dc <- inv_base
inv_dc$base$famille$id_assure_membre[inv_dc$base$famille$id_membre == "ME3"] <- "AS5"
inv_sd <- inv_base
inv_sd$base$evenements <- rbind(inv_sd$base$evenements, b2_tab("evenements", id_evenement = "EV99", id_sinistre = "SI3", id_dossier = "DD3X",
                                                               type_evenement = "second_deces", date_effet = D("2025-11-20"),
                                                               date_saisie = D("2025-11-22"), source_information = "courrier"))
verifier_egal("invariance : décès de ME3 au 2025-11-20 par famille.date_deces, date_deces_connu ou date_second_deces : DC3 (S1) 757,50, exact, sans code ; témoin sans décès 350 144,9446024489",
              lapply(list(inv_fd, inv_dc, inv_sd, inv_base), function(e) unite_299(e, "DC3")[1:3]),
              c(rep(list(list(9000 / 12 * 1.01, "exact", "")), 3L), list(list(350144.9446024489, "exact", ""))), tolerance = 1e-10)

section("tardifs des rentes : composante cout_moyen vap_moyenne_ouverture (#327, rang 4 de B4c ; spécification de B4c, § 4 et § 6)")
# Base de test construite-rentes-04 (tests/b4_bases.R, sans couple ; QB4c-7 (a), M1165), appels
# directs de composante_engagement() (aucune ligne de catalogue avant #328, rang 5) : unités
# annuelles 2016 à 2025 de maille ensemble, 2024 et 2025 à valoriser ; population : dossiers deces
# du triangle restreint (reconstituer_triangles(), restriction rente_conjoint ; CT1, douze
# dossiers) ; fenêtre K = 3 (2023 à 2025 : SI5 à SI9) ; plan : celui des couples de rentes
# (b4_plan_rentes()), plus les sections du poste tardifs (valeurs des plans de référence, § 5.2 :
# K = 3, e = 0, taux_tarif, frais 0,03 et 0,01). t_u = 2024-07-01 et 2025-07-01 (milieu de
# période). Valeurs en dur : mesurées par le package (R 4.3.3) et recalculées par un second chemin
# en R de base sans provie (chemin2_327() ci-dessous, à 1e-10 relatif) : naissance décalée de
# t_u - s_r jours, début le 1er du mois qui suit t_u, montant 0,20 x 40 000 (conjoint) ou palier
# 0,10 / 0,15 / 0,20 x 40 000 de l'âge au mois (enfant, études jusqu'à 26 ans si scolarisé,
# charge jusqu'à 18 ans sinon, service certain), x 1,02^durée(s_r, t_u) sous e = 0,02 ; termes
# trimestriels échus, échus (date <= A) à 1 %, futurs à 3 % sous la survie de la table fictive
# (conjoint) et l'actualisation à 1,25 %, revalorisation de 1 % au 1er janvier de (A, p].
b_327 <- b4_base_construite_rentes_04()
v_327 <- b2_ns$vue_a_date(b_327, A4, b4_declarations_mesure(), b4_conventions_mesure())
cat_327 <- catalogue_garanties()
cp_327 <- canoniser_plan(b4_plan_rentes(A4, tb4, b4_declarations_mesure(), "aucun"))
rt_327 <- b2_ns$resoudre_tables(b2_ns$.tables_plan_eclatees(cp_327$tables), tid4,
                                b2_ns$.usages_exiges(b2_ns$.postes_plan(cp_327, cat_327), cp_327, cat_327))
plan_327 <- function(g, ...) {
  p <- cp_327
  par <- list(survenances_cout = 3L, date_deces = "milieu_periode", taux_evolution_rentes = 0, origine_survie = "arrete",
              debut_service = "mois_suivant_survenance")
  par <- c(par, if (g == "rente_education") list(poursuite_etudes = "certaine", loi_age_enfant = LOI_AGE_ENFANT_REFERENCE) else
    list(ecart_age_conjoint = 3L))
  par[names(list(...))] <- list(...)
  p$postes[[g]]$tardifs <- list(cout_moyen = list(methode = "vap_moyenne_ouverture", parametres = par))
  p$taux[[g]]$tardifs <- list(comptes_sociaux = "taux_tarif")
  p$frais[[g]]$tardifs <- list(comptes_sociaux = list(taux_chargement_gestion = 0.03, taux_chargement_psap = 0.01))
  p
}
an_327 <- 2016:2025
u_327 <- data.frame(segment = "ensemble", survenance = as.character(an_327), debut = as.Date(sprintf("%d-01-01", an_327)),
                    fin = as.Date(sprintf("%d-12-31", an_327)), a_valoriser = an_327 >= 2024L, stringsAsFactors = FALSE)
tri_327 <- b2_ns$reconstituer_triangles(v_327, "deces", "nombres", "an", "ensemble", "rente_conjoint")$triangles[[1L]]
pop_327 <- data.frame(segment = "ensemble", survenance = tri_327$unites$survenance, id_dossier = tri_327$unites$id_dossier,
                      id_sinistre = tri_327$unites$id_sinistre, stringsAsFactors = FALSE)
comp_327 <- function(g, vue = v_327, plan = plan_327(g), unites = u_327, pop = pop_327) {
  b2_ns$composante_engagement(vue, plan, rt_327$tables, cat_327, g, "tardifs", "cout_moyen", unites, pop)
}
vue_327 <- function(b) b2_ns$vue_a_date(b, A4, b4_declarations_mesure(), b4_conventions_mesure())
sans_rentes_327 <- function(b, dossiers) {
  for (t in c("rentes", "evenements", "prestations", "beneficiaires")) b[[t]] <- b[[t]][!(b[[t]]$id_dossier %in% dossiers), , drop = FALSE]
  b
}
ra_327 <- b2_ns$rentes_a_date(v_327, "engagement")$rentes
verifier_egal("#327, base construite-rentes-04 complétée : aucune déclaration requise ; rentes de la fenêtre RC5 (service), RC8 (non_ouvert), RE7A, RE7B (service), RE9 (non_ouvert) ; population restreinte de douze dossiers deces",
              list(nrow(v_327$bilan$declarations_requises), ra_327$id_rente, ra_327$classe, nrow(pop_327)),
              list(0L, c("RC5", "RC8", "RE7A", "RE7B", "RE9"), c("service", "non_ouvert", "service", "service", "non_ouvert"), 12L))
# second chemin (R de base, sans provie ; méthode de chemin2_316(), transposition ajoutée)
chemin2_327 <- local({
  an <- function(d) as.POSIXlt(d)$year + 1900L
  mo <- function(d) as.POSIXlt(d)$mon + 1L
  premier <- function(y, m) as.Date(sprintf("%04d-%02d-01", y + (m - 1L) %/% 12L, (m - 1L) %% 12L + 1L))
  anniv <- function(nai, k) { x <- as.POSIXlt(nai); as.Date(sprintf("%04d-%02d-%02d", x$year + 1900L + k, x$mon + 1L, x$mday)) }
  age_rev <- function(nai, d) { a <- an(d) - an(nai); if (format(d, "%m%d") < format(nai, "%m%d")) a - 1L else a }
  duree <- function(a, b) {
    if (b < a) return(-duree(b, a))
    s <- 0
    for (y in an(a):an(b)) {
      f <- as.numeric(as.Date(sprintf("%04d-12-31", y))); d0 <- as.numeric(as.Date(sprintf("%04d-12-31", y - 1L)))
      j <- min(as.numeric(b), f) - max(as.numeric(a), d0)
      if (j > 0) s <- s + j / (f - d0)
    }
    s
  }
  survie <- function(nai, sexe, t) {
    if (is.na(sexe)) return(rep(1, length(t)))
    b <- if (sexe == "F") 1e-5 else 2e-5
    k0 <- age_rev(nai, A4)
    q <- c(0.8 * pmin(1, (1 - exp(-(2e-4 + b * 1.1^(0:109)))) * 0.99^(an(nai) - 1950)), 1)[(k0:110) + 1L]
    grille <- vapply(k0:111, function(k) as.numeric(anniv(nai, k)) - 1, 0)
    L <- function(x) {
      k <- pmin(findInterval(x, grille, rightmost.closed = TRUE), length(q))
      s <- vapply(seq_along(x), function(i) duree(as.Date(grille[k[i]]), as.Date(x[i])) /
                    duree(as.Date(grille[k[i]]), as.Date(grille[k[i] + 1L])), 0)
      c(1, cumprod(1 - q))[k] * (1 - s * q[k])
    }
    L(t) / L(as.numeric(A4))
  }
  # rente de tranches `tr` (debut, fin, montant annuel) : c(futurs, echus)
  valeur <- function(tr, nai, sexe, effet) {
    horizon <- if (is.na(sexe)) Inf else as.numeric(anniv(nai, 111)) - 1
    lignes <- NULL
    for (r in seq_len(nrow(tr))) {
      p <- premier(an(tr$debut[r]), mo(tr$debut[r]))
      if (p < tr$debut[r]) p <- premier(an(p), mo(p) + 1L)
      while (as.numeric(p) < as.numeric(tr$fin[r]) && as.numeric(p) <= horizon) {
        lignes <- rbind(lignes, data.frame(rang = r, p = as.numeric(p)))
        p <- premier(an(p), mo(p) + 1L)
      }
    }
    ancre <- max(as.numeric(A4), as.numeric(effet))
    m <- tr$montant[lignes$rang] / 12 * vapply(lignes$p, function(x) 1.01^max(0, an(as.Date(x)) - an(as.Date(ancre))), 0)
    S <- survie(nai, sexe, pmax(lignes$p - 1, as.numeric(A4)))
    per <- (an(as.Date(lignes$p)) * 12L + mo(as.Date(lignes$p)) - 1L) %/% 3L
    cle <- paste(lignes$rang, per)
    tot <- c(futurs = 0, echus = 0, m2 = 0)
    b <- numeric(0)
    Sb <- numeric(0)
    for (k in unique(cle)) {
      j <- which(cle == k)
      date <- premier((per[j[1L]] * 3L) %/% 12L, (per[j[1L]] * 3L) %% 12L + 4L) - 1
      if (date <= A4) tot["echus"] <- tot["echus"] + sum(m[j]) * 1.01 else {
        tot["futurs"] <- tot["futurs"] + sum(m[j]) * 1.03 * mean(S[j]) * 1.0125^(-duree(A4, date))
        b <- c(b, m[j] * 1.03 * 1.0125^(-duree(A4, date)))
        Sb <- c(Sb, S[j])
      }
    }
    # second moment des futurs (#332) par la double somme Σ_u Σ_u' b_u b_u' S_max(u, u') au mois
    # (présence décroissante : survie de la plus tardive = la plus petite), sans le cumul du package
    tot["m2"] <- sum(outer(b, b) * outer(Sb, Sb, pmin))
    tot
  }
  conj <- function(nai, sexe, s, t, e) {
    nai <- nai + as.numeric(t - s)
    d <- premier(an(t), mo(t) + 1L)
    valeur(data.frame(debut = d, fin = as.Date(Inf), montant = 0.20 * 40000 * (1 + e)^duree(s, t)), nai, sexe, d)
  }
  # naissance substituée (#299, à naître à A : A + 1, non décalée) ; naissance décalée postérieure à A
  # : A + 1 ; mois dus au plus tôt à la naissance (enfant posthume)
  enfant <- function(nai, s, t, limite, e, substituee = FALSE) {
    nai <- if (substituee) A4 + 1 else nai + as.numeric(t - s)
    if (nai > A4) nai <- A4 + 1
    effet <- premier(an(t), mo(t) + 1L)
    d <- max(effet, nai)
    fin <- anniv(nai, limite)
    b <- sort(unique(c(as.numeric(d), as.numeric(c(anniv(nai, 12), anniv(nai, 18))))))
    b <- b[b >= as.numeric(d) & b < as.numeric(fin)]
    tr <- data.frame(debut = as.Date(b), fin = as.Date(c(b[-1L], as.numeric(fin))))
    tr$montant <- vapply(tr$debut, function(x) {
      a <- age_rev(nai, as.Date(x)); 40000 * (1 + e)^duree(s, t) * if (a <= 11) 0.10 else if (a <= 17) 0.15 else 0.20 }, 0)
    # ancre de la revalorisation : max(A, début du service transposé), non la naissance
    valeur(tr, nai, NA, effet)
  }
  # rentes de la fenêtre transposées au t de chaque unité : matrice (rente, c(futurs, echus))
  rentes <- function(g, t, e, nai_re7b = D("2015-09-01"), re9_a_naitre = FALSE) {
    if (g == "rente_conjoint") {
      rbind(RC5 = conj(D("1966-03-10"), "M", D("2023-02-02"), t, e), RC8 = conj(D("1970-05-20"), "M", D("2025-03-03"), t, e))
    } else {
      rbind(RE7A = enfant(D("2010-02-14"), D("2023-12-15"), t, 26, e), RE7B = enfant(nai_re7b, D("2023-12-15"), t, 18, e),
            RE9 = if (re9_a_naitre) enfant(NA, D("2025-08-08"), t, 18, e, TRUE) else enfant(D("2008-03-03"), D("2025-08-08"), t, 26, e))
    }
  }
  # par unité : valeur, futurs, échus, parts de variance (s² + v̄, s²/n ; #332 : v̄ moyenne des
  # E[V²] - E[V]² des futurs par rente, service certain : 0 à l'arrondi près), cv (de s²), max
  function(g, e = 0, garder = NULL, ...) {
    t(vapply(D(c("2024-07-01", "2025-07-01")), function(t) {
      x <- rentes(g, t, e, ...)
      if (!is.null(garder)) x <- x[garder, , drop = FALSE]
      X <- x[, "futurs"] + x[, "echus"]; n <- length(X); v <- mean(X); s2 <- sum((X - v)^2) / (n - 1)
      v_bar <- mean(x[, "m2"] - x[, "futurs"]^2)
      c(valeur = v, futurs = mean(x[, "futurs"]), echus = mean(x[, "echus"]), vp = s2 + v_bar, ve = s2 / n, cv = sqrt(s2) / v,
        max = max(X), s2 = s2)
    }, numeric(8L)))
  }
})
# valeurs en dur (package, R 4.3.3), par unité 2024 puis 2025 ; vp = s² + v̄ depuis #332 (rang 2b de
# B5f, spécification de B5f, § 3.4 ; avant : s² seul, 128 049 676,90392093 et 129 654 846,98426464
# pour rente_conjoint), v̄ par le second chemin (double somme au mois, sans le cumul du package) ;
# rente_education en service certain : v̄ = 0, vp inchangée
v_rc_327 <- list(valeur = c(261525.55684084096, 261071.21964262528), futurs = c(250078.8901741743, 257704.55297595862),
                 echus = c(11446.666666666666, 3366.6666666666665), vp = c(7897923522.5825901, 8043749723.8034172),
                 ve = c(64024838.451960467, 64827423.492132321), cv = c(0.043268825626199214, 0.043614950148929833),
                 max = c(269527.10909349547, 269122.76753679645))
v_re_327 <- list(valeur = c(70123.929071615989, 70103.393688424534), futurs = c(61875.59573828266, 67858.949243980096),
                 echus = c(8248.3333333333339, 2244.4444444444443), vp = c(370805260.13578731, 369853530.20380044),
                 ve = c(123601753.37859577, 123284510.06793348), cv = c(0.27460390027558712, 0.27433160324904571),
                 max = c(90141.703316773375, 90074.071762599706))
c_rc_327 <- comp_327("rente_conjoint")
c_re_327 <- comp_327("rente_education")
sortie_327 <- function(r) {
  u <- r$unites
  list(valeur = u$valeur, futurs = u$valeur_futurs, echus = u$valeur_echus, vp = u$variance_processus, ve = u$variance_estimation,
       cv = u$cv_valeurs_fenetre, max = u$valeur_max_fenetre)
}
verifier_egal("#327, § 4.6, critère 2 : rente_conjoint (RC5 en service, RC8 non ouverte, transposées) et rente_education (RE7A, RE7B, RE9 ; paliers, études) : valeur, valeur_futurs (actualisées à A), valeur_echus (arrérages courus de août 2024 ou août 2025 à décembre 2025), parts de variance s² + v̄ (#332) et s²/n, cv, valeur_max_fenetre, en dur (1e-10)",
              list(sortie_327(c_rc_327), sortie_327(c_re_327)), list(v_rc_327, v_re_327), tolerance = 1e-10)
verifier_egal("#327, § 4.6, critère 2 : second chemin en R de base, sans provie (transposition, arrérages courus, actualisation à A, paliers ; #332 : vp = s² + v̄, v̄ par la double somme au mois) = valeurs en dur, à 1e-10 relatif",
              lapply(c("rente_conjoint", "rente_education"), function(g) {
                x <- chemin2_327(g)
                list(valeur = unname(x[, "valeur"]), futurs = unname(x[, "futurs"]), echus = unname(x[, "echus"]), vp = unname(x[, "vp"]),
                     ve = unname(x[, "ve"]), cv = unname(x[, "cv"]), max = unname(x[, "max"]))
              }), list(v_rc_327, v_re_327), tolerance = 1e-10)
# #332 (spécification de B5f, § 3.2 et § 3.4) : rente_education en service certain : variance de
# chaque rente mise à 0 par .variance_rente(), v̄ = 0 exactement : variance_processus identical() à
# s² seul (valeurs d'avant #332) ; rente_conjoint (mortalité) : v̄ = vp - n_u x ve > 0 ; ve inchangée
verifier_egal("#332, § 3.4 : service certain (rente_education) : variance_processus identical() à s² (370 805 260,13578731 et 369 853 530,20380044, valeurs d'avant #332) ; rente_conjoint : v̄ = vp - 2 ve > 0 aux deux unités",
              list(c_re_327$unites$variance_processus,
                   c_rc_327$unites$variance_processus - c_rc_327$unites$rentes_fenetre * c_rc_327$unites$variance_estimation > 0),
              list(c(370805260.13578731, 369853530.20380044), c(TRUE, TRUE)))
verifier_egal("#327, § 4.5 : colonnes de la sortie ; clés, t_u (milieu de période), dossiers_fenetre (2 et 2), rentes_fenetre (2 et 3), motif NA, statut approximation_numerique (jamais exact), aucun code ; diagnostics (exclus 0 ; dossiers sans rente : DC6 pour rente_conjoint ; sinistres de la fenêtre sans dossier de la garantie : SI7 et SI9 pour rente_conjoint, SI5, SI6 et SI8 pour rente_education) ; aucun arrêt, aucune exposition, aucun indicateur",
              lapply(list(c_rc_327, c_re_327), function(r) {
                u <- r$unites
                list(names(u), u$segment, u$survenance, format(u$date_deces_conventionnelle), u$dossiers_fenetre, u$rentes_fenetre,
                     u$motif_variance, u$statut_resultat, u$hypotheses_defaut, u$exclus_engagement_fenetre,
                     u$dossiers_sans_rente_fenetre, u$sinistres_sans_dossier_fenetre, r$arret, r$refus_ligne, nrow(r$indicateurs))
              }),
              lapply(list(c(2L, 0L, 1L, 2L), c(3L, 0L, 0L, 3L)), function(x) {
                list(c("segment", "survenance", "valeur", "valeur_futurs", "valeur_echus", "date_deces_conventionnelle", "dossiers_fenetre",
                       "rentes_fenetre", "variance_processus", "variance_estimation", "motif_variance", "statut_resultat",
                       "hypotheses_defaut", "cv_valeurs_fenetre", "valeur_max_fenetre", "exclus_engagement_fenetre",
                       "dossiers_sans_rente_fenetre", "sinistres_sans_dossier_fenetre"),
                     rep("ensemble", 2L), c("2024", "2025"), c("2024-07-01", "2025-07-01"), rep(2L, 2L), rep(x[1L], 2L),
                     rep(NA_character_, 2L), rep("approximation_numerique", 2L), rep("", 2L), rep(x[2L], 2L), rep(x[3L], 2L), rep(x[4L], 2L), NA,
                     integer(0), 0L)
              }))
verifier("#327, § 4.5 : valeur identical() à somme_montants(c(valeur_futurs, valeur_echus)) (point de mesure : identité exacte sur les quatre unités)",
         all(vapply(list(c_rc_327, c_re_327), function(r) {
           u <- r$unites
           identical(u$valeur, vapply(seq_len(nrow(u)), function(i) b2_ns$somme_montants(c(u$valeur_futurs[i], u$valeur_echus[i]))$montant, 0))
         }, NA)))
# critère 3 (égalité de contrôle) : SI9 survenu le 2025-07-01 (= t_u de 2025) et DE7 sans rente :
# fenêtre de rente_education réduite à RE9 (n_u = 1), X égal à la valeur de P6 de DE9 (S1, même
# bénéficiaire, même montant) ; parts NA, motif variance_rentes_non_definie (§ 4.3)
b3_327 <- sans_rentes_327(b_327, "DE7")
b3_327$sinistres$date_survenance[b3_327$sinistres$id_sinistre == "SI9"] <- D("2025-07-01")
v3_327 <- vue_327(b3_327)
c3_327 <- comp_327("rente_education", vue = v3_327, unites = transform(u_327, a_valoriser = survenance == "2025"))
p6_327 <- b2_ns$.engagement_rentes_a_constituer(v3_327, cp_327, rt_327$tables, cat_327, "rente_education", "rentes_a_constituer")$dossiers
verifier_egal("#327, § 4.6, critère 3 : s_r = t_u : X(RE9) identical() à la valeur de P6 de DE9 (rentes_a_constituer, S1, 69 538,35699434452) ; n_u = 1 : parts NA, motif variance_rentes_non_definie, cv NA, poste non arrêté ; DE7 sans rente décompté",
              list(c3_327$unites$valeur, p6_327$etat[p6_327$id_dossier == "DE9"], c3_327$unites$rentes_fenetre, c3_327$unites$variance_processus,
                   c3_327$unites$variance_estimation, c3_327$unites$motif_variance, c3_327$unites$cv_valeurs_fenetre, c3_327$arret,
                   c3_327$unites$dossiers_sans_rente_fenetre, nrow(v3_327$bilan$declarations_requises)),
              list(p6_327$montant[p6_327$id_dossier == "DE9"], "rente_non_ouverte", 1L, NA_real_, NA_real_, "variance_rentes_non_definie",
                   NA_real_, NA, 1L, 0L))
verifier_egal("#327, critère 3 : valeur de P6 de DE9 en dur (69 538,35699434452, 1e-10)", c3_327$unites$valeur, 69538.35699434452,
              tolerance = 1e-10)
# exclusions pour engagement (vue altérée, comme P4) : dossier DC8 exclu (RC5 seule : n_u = 1) ;
# rente RE7B exclue (RE7A et RE9) ; une ligne dossier_fenetre_exclu chacune
vx_327 <- v_327
vx_327$exclu$engagement$dossiers[match("DC8", b2_ns$valeurs_vue(vx_327, "dossiers", "id_dossier"))] <- TRUE
vx_327$exclu$engagement$rentes[match("RE7B", b2_ns$valeurs_vue(vx_327, "rentes", "id_rente"))] <- TRUE
cx_rc <- comp_327("rente_conjoint", vue = vx_327)
cx_re <- comp_327("rente_education", vue = vx_327)
verifier_egal("#327, § 4.2 : exclusions pour engagement : DC8 exclu (rente_conjoint : RC5 seule, n_u 1, motif variance_rentes_non_definie) ; RE7B exclue (rente_education : RE7A et RE9) ; décomptées (1), une ligne dossier_fenetre_exclu chacune ; valeurs = second chemin sur les rentes gardées (1e-10)",
              list(cx_rc$unites$valeur, cx_rc$unites$rentes_fenetre, cx_rc$unites$motif_variance, cx_rc$unites$exclus_engagement_fenetre,
                   cx_rc$indicateurs[c("regle", "poste", "garantie", "depassement", "detail")],
                   cx_re$unites$valeur, cx_re$unites$rentes_fenetre, cx_re$unites$exclus_engagement_fenetre, cx_re$indicateurs$detail),
              list(unname(chemin2_327("rente_conjoint", garder = "RC5")[, "valeur"]), c(1L, 1L), rep("variance_rentes_non_definie", 2L),
                   c(1L, 1L), data.frame(regle = "dossier_fenetre_exclu", poste = "tardifs", garantie = "rente_conjoint", depassement = TRUE,
                                         detail = "id_dossier=DC8;segment=ensemble", stringsAsFactors = FALSE),
                   unname(chemin2_327("rente_education", garder = c("RE7A", "RE9"))[, "valeur"]), c(2L, 2L), c(1L, 1L),
                   "id_dossier=DE7;id_rente=RE7B;segment=ensemble"), tolerance = 1e-10)
# taux d'évolution e = 0,02 (jugement d'expert, § 4.4) : montant x 1,02^durée(s_r, t_u), durée
# négative pour une rente survenue après t_u (RC8 et RE9 sous l'unité 2024, RE9 sous 2025)
verifier_egal("#327, § 4.1 et § 4.4 : taux_evolution_rentes 0,02 : valeurs en dur (263 337,94291024562 et 268 129,4408038382 ; 70 142,784419389136 et 71 522,191300098944) = second chemin (1e-10) ; statut jugement_expert",
              list(comp_327("rente_conjoint", plan = plan_327("rente_conjoint", taux_evolution_rentes = 0.02))$unites[c("valeur", "statut_resultat")],
                   comp_327("rente_education", plan = plan_327("rente_education", taux_evolution_rentes = 0.02))$unites[c("valeur", "statut_resultat")],
                   unname(chemin2_327("rente_conjoint", 0.02)[, "valeur"]), unname(chemin2_327("rente_education", 0.02)[, "valeur"])),
              list(data.frame(valeur = c(263337.94291024562, 268129.4408038382), statut_resultat = "jugement_expert", stringsAsFactors = FALSE),
                   data.frame(valeur = c(70142.784419389136, 71522.191300098944), statut_resultat = "jugement_expert", stringsAsFactors = FALSE),
                   c(263337.94291024562, 268129.4408038382), c(70142.784419389136, 71522.191300098944)), tolerance = 1e-10)
# arrêts (§ 4.5) : fenêtre incomplète (K = 11, dix unités) ; volume nul (rentes de DC5 et DC8
# retirées) ; assiette (AF5 d'un autre collège : aucune affiliation ne couvre SI5)
arret_327 <- function(r) list(r$arret, nrow(r$unites), r$refus_ligne)
b_af_327 <- b_327
b_af_327$affiliations$college[b_af_327$affiliations$id_assure == "AS5"] <- "cadres"
verifier_egal("#327, § 4.5, arrêts : fenetre_cout_incomplete (K = 11) et cout_moyen_non_determine (volume nul) identifiés par le segment ; affiliation_non_determinee (DC5) ; sortie vide, aucune exposition",
              list(arret_327(comp_327("rente_conjoint", plan = plan_327("rente_conjoint", survenances_cout = 11L))),
                   arret_327(comp_327("rente_conjoint", vue = vue_327(sans_rentes_327(b_327, c("DC5", "DC8"))))),
                   arret_327(comp_327("rente_conjoint", vue = vue_327(b_af_327)))),
              list(list(list(motif = "fenetre_cout_incomplete", identifiant = "ensemble"), 0L, integer(0)),
                   list(list(motif = "cout_moyen_non_determine", identifiant = "ensemble"), 0L, integer(0)),
                   list(list(motif = "affiliation_non_determinee", identifiant = "DC5"), 0L, integer(0))))
# arrêt de l'assiette (#327, revue finale) : motif pris d'abord dans l'ordre du § 4.5
# (affiliation_non_determinee, puis assiette_non_determinee), puis plus petit dossier en cause sur
# tous les segments. (i) Deux segments (unités et population réparties : SI8 en A, le reste en B),
# affiliations de AS5 et AS8 au collège cadres : DC8 (segment A) et DC5 (segment B) en cause :
# DC5 (avant : DC8, première ligne en tri par segment). (ii) Un segment : salaire de AS5 manquant
# (D03c conserver : assiette_non_determinee, DC5) et deux affiliations de AS8 (AF8 et sa copie
# AF8B : affiliation_non_determinee, DC8) : affiliation_non_determinee (DC8) (avant :
# assiette_non_determinee, DC5)
u2_327 <- rbind(transform(u_327, segment = "A"), transform(u_327, segment = "B"))
p2_327 <- transform(pop_327, segment = ifelse(id_sinistre == "SI8", "A", "B"))
b_seg_327 <- b_327
b_seg_327$affiliations$college[b_seg_327$affiliations$id_assure %in% c("AS5", "AS8")] <- "cadres"
b_mot_327 <- b_327
b_mot_327$affiliations$salaire_reference[b_mot_327$affiliations$id_assure == "AS5"] <- NA
b_mot_327$affiliations <- rbind(b_mot_327$affiliations, transform(b_mot_327$affiliations[b_mot_327$affiliations$id_assure == "AS8", ],
                                                                   id_affiliation = "AF8B"))
excl_d03c_327 <- lapply(b2_ns$FAMILLES_CALCUL, function(f) list(motif = "D03c", famille = f, action = "conserver"))
v_mot_327 <- b2_ns$vue_a_date(b_mot_327, A4, c(b4_declarations_mesure(), list(exclusions = excl_d03c_327)), b4_conventions_mesure())
verifier_egal("#327, § 4.5, arrêt de l'assiette : (i) deux segments, DC8 en A et DC5 en B (affiliation_non_determinee) : identifiant DC5, plus petit dossier tous segments ; (ii) DC5 assiette_non_determinee et DC8 affiliation_non_determinee : motif affiliation_non_determinee (ordre du § 4.5), identifiant DC8 ; aucune déclaration requise",
              list(arret_327(comp_327("rente_conjoint", vue = vue_327(b_seg_327), unites = u2_327, pop = p2_327)),
                   nrow(v_mot_327$bilan$declarations_requises), arret_327(comp_327("rente_conjoint", vue = v_mot_327))),
              list(list(list(motif = "affiliation_non_determinee", identifiant = "DC5"), 0L, integer(0)), 0L,
                   list(list(motif = "affiliation_non_determinee", identifiant = "DC8"), 0L, integer(0))))
# valeur moyenne NaN sur une unité d'au moins deux rentes (#327, revue finale) : arrêt
# montant_non_fini sans identifiant, sans erreur R (avant : `n >= 2L && v != 0` sur NaN, « valeur
# manquante là où TRUE / FALSE est requis »). État inatteignable par la base (montants positifs,
# vap_rente() refuse un montant non fini ; mesuré : salaires de 1e308 et 1,7e308 rendent Inf, non
# NaN) : NaN injecté sur la première rente valorisée par .rentes_calcul(), remplacée le temps de
# l'appel puis rétablie
nan_327 <- local({
  f0 <- get(".rentes_calcul", envir = b2_ns)
  f1 <- function(...) {
    r <- f0(...)
    if (!is.null(r$rentes) && nrow(r$rentes)) r$rentes$valeur_futurs[1L] <- NaN
    r
  }
  remplacer <- function(f) { unlockBinding(".rentes_calcul", b2_ns); assign(".rentes_calcul", f, envir = b2_ns); lockBinding(".rentes_calcul", b2_ns) }
  remplacer(f1)
  on.exit(remplacer(f0))
  tryCatch(arret_327(comp_327("rente_conjoint")), error = function(e) conditionMessage(e))
})
verifier_egal("#327, § 4.5 : valeur NaN d'une rente (unités de deux rentes, RC5 et RC8) : arrêt montant_non_fini, sans identifiant, sortie vide, sans erreur R ; .rentes_calcul() rétablie",
              list(nan_327, identical(comp_327("rente_conjoint"), c_rc_327)),
              list(list(list(motif = "montant_non_fini", identifiant = NA_character_), 0L, integer(0)), TRUE))
# second moment non fini d'une rente, valeur finie (constat d'audit du rang 2b de B5f, #332) :
# moment2_futurs de la première rente valorisée mis à Inf le temps de l'appel ; variance non finie,
# jamais remise à 0 : parts de variance NA, motif montant_non_fini, sans arrêt ; valeur inchangée
inf_332 <- local({
  f0 <- get(".rentes_calcul", envir = b2_ns)
  f1 <- function(...) {
    r <- f0(...)
    if (!is.null(r$rentes) && nrow(r$rentes) && "moment2_futurs" %in% names(r$rentes)) r$rentes$moment2_futurs[1L] <- Inf
    r
  }
  remplacer <- function(f) { unlockBinding(".rentes_calcul", b2_ns); assign(".rentes_calcul", f, envir = b2_ns); lockBinding(".rentes_calcul", b2_ns) }
  remplacer(f1)
  on.exit(remplacer(f0))
  tryCatch(comp_327("rente_conjoint"), error = function(e) conditionMessage(e))
})
verifier_egal("#332 : E[V²] = Inf d'une rente (valeur finie) : aucun arrêt ; variance_processus et variance_estimation NA, motif montant_non_fini, aux deux unités ; valeur identical() ; .rentes_calcul() rétablie",
              list(inf_332$arret, inf_332$unites$variance_processus, inf_332$unites$variance_estimation, inf_332$unites$motif_variance,
                   identical(inf_332$unites$valeur, c_rc_327$unites$valeur), identical(comp_327("rente_conjoint"), c_rc_327)),
              list(NA, rep(NA_real_, 2L), rep(NA_real_, 2L), rep("montant_non_fini", 2L), TRUE, TRUE))
# invariant des deux tolérances (#332 ; avis d'actuary, rang 2b de B5f) : la variance relative
# d'une loi D03a dégénérée admise à 1 ± .TOLERANCE_LOI_ENFANT près (au plus 9,9985e-13 mesuré, RR0012)
# doit tomber sous .TOLERANCE_VARIANCE_RENTE. Forme large (<=) : les deux valent 1e-12 ; la marge de
# 1e-14 recommandée ne tient pas sans changer l'une des deux (décision du mainteneur)
verifier("#332 : .TOLERANCE_LOI_ENFANT <= .TOLERANCE_VARIANCE_RENTE (R/plan.R, R/engagement.R)",
         b2_ns$.TOLERANCE_LOI_ENFANT <= b2_ns$.TOLERANCE_VARIANCE_RENTE)
interne_327 <- function(expr) tryCatch({ expr; FALSE }, error = function(e) startsWith(conditionMessage(e), "erreur interne de provie"))
verifier_egal("#327 : paramètre absent (chacun des cinq), origine_survie ou debut_service hors liste, frais du poste absents : erreurs internes ; ordre des lignes de `unites` et de `population` sans effet (identical())",
              list(vapply(c("survenances_cout", "date_deces", "taux_evolution_rentes", "origine_survie", "debut_service"), function(nm) {
                p <- plan_327("rente_conjoint"); p$postes$rente_conjoint$tardifs$cout_moyen$parametres[[nm]] <- NULL
                interne_327(comp_327("rente_conjoint", plan = p))
              }, NA, USE.NAMES = FALSE),
                   interne_327(comp_327("rente_conjoint", plan = plan_327("rente_conjoint", origine_survie = "naissance"))),
                   interne_327(comp_327("rente_conjoint", plan = plan_327("rente_conjoint", debut_service = "survenance"))),
                   interne_327(comp_327("rente_conjoint", plan = { p <- plan_327("rente_conjoint"); p$frais$rente_conjoint$tardifs <- NULL; p })),
                   identical(comp_327("rente_education", unites = u_327[rev(seq_len(nrow(u_327))), ], pop = pop_327[rev(seq_len(nrow(pop_327))), ]),
                             c_re_327)),
              list(rep(TRUE, 5L), TRUE, TRUE, TRUE, TRUE))
# une seule implémentation (§ 4.6, critère 1) : fenêtre et date conventionnelle lues par les deux
# composantes ; .cout_moyen_rentes() passe par .rentes_calcul() (chemin de P6, noyau vap_rente()) et
# .assiette_affiliation(), sans appel direct du noyau ni de valeur_actuelle_probable()
appelants_327 <- function(f) {
  Filter(function(n) is.function(b2_ns[[n]]) && f %in% all.names(body(b2_ns[[n]])), sort(ls(b2_ns, all.names = TRUE), method = "radix"))
}
verifier_egal("#327, § 4.6, critère 1 : .fenetres_cout() et .date_deces_conventionnelle() appelées par .cout_moyen_capital(), .cout_moyen_rentes() et .cout_moyen_second_deces() (#446) seules ; .cout_moyen_rentes() appelée par composante_engagement() seule, lit .rentes_calcul(), .assiette_affiliation(), .gabarit_rente_constituer(), ni vap_rente(), ni valeur_actuelle_probable() ; vap_rente() appelée par .rentes_calcul() seule parmi les rentes (et par l'adaptateur des indemnités journalières, .engagement_indemnites(), #345, et par celui de la provision d'invalidité en attente, .engagement_passage(), #391)",
              list(appelants_327(".fenetres_cout"), appelants_327(".date_deces_conventionnelle"), appelants_327(".cout_moyen_rentes"),
                   c(".rentes_calcul", ".assiette_affiliation", ".gabarit_rente_constituer", "vap_rente", "valeur_actuelle_probable") %in%
                     all.names(body(b2_ns$.cout_moyen_rentes)),
                   appelants_327("vap_rente")),
              list(c(".cout_moyen_capital", ".cout_moyen_rentes", ".cout_moyen_second_deces"), c(".cout_moyen_capital", ".cout_moyen_rentes", ".cout_moyen_second_deces"), "composante_engagement",
                   c(TRUE, TRUE, TRUE, FALSE, FALSE), c(".engagement_indemnites", ".engagement_passage", ".rentes_calcul")))
# services communs aux rentes et au capital au second décès (#446 ; spécification de B6b, § 7.2). À la main : x = 3, 5 et
# 10, moyenne 6, s2 = (9 + 1 + 16) / 2 = 13, moyenne des variances 2 : processus 15, estimation 13 / 3, cv = racine(13) / 6
elt_446 <- function(futurs, echus, variance) list(futurs = futurs, echus = echus, variance = variance)
verifier_egal("#446 : .moyenne_fenetre() à la main ; un seul élément : parts et cv NA, motif de l'appelant ; variance non finie : NA, montant_non_fini ; valeur non finie : NULL",
              list(as.list(b2_ns$.moyenne_fenetre(list(elt_446(c(2, 4, 9), c(1, 1, 1), c(1, 2, 3)), elt_446(7, 0, 4), elt_446(c(1, 3), c(0, 0), c(Inf, 0))), "motif_essai")),
                   b2_ns$.moyenne_fenetre(list(elt_446(c(Inf, 1), c(0, 0), c(0, 0))), "motif_essai")),
              list(list(valeur = c(6, 7, 2), futurs = c(5, 7, 2), echus = c(1, 0, 0), nombre = c(3L, 1L, 2L), variance_processus = c(15, NA, NA),
                        variance_estimation = c(13 / 3, NA, NA), motif_variance = c(NA, "motif_essai", "montant_non_fini"),
                        cv = c(sqrt(13) / 6, NA, sqrt(2) / 2), max = c(10, 7, 3)), NULL), tolerance = 1e-14)
verifier_egal("#446 : .indicateurs_fenetre_exclu() : tri par segment, dossier, précision ; aucune exclusion : zéro ligne, mêmes types",
              { x <- data.frame(segment = c("b", "a", "a"), id_dossier = c("D1", "D3", "D2"), precision = c("", ";id_rente=R1", ""), stringsAsFactors = FALSE)
                list(b2_ns$.indicateurs_fenetre_exclu(x, "tardifs", "g")$detail, b2_ns$.indicateurs_fenetre_exclu(x[0L, ], "tardifs", "g")) },
              list(c("id_dossier=D2;segment=a", "id_dossier=D3;id_rente=R1;segment=a", "id_dossier=D1;segment=b"), b2_ns$.indicateurs_vides()))
# enfant posthume transposé (#327, reprise, avis d'actuary) : (b) ME7B née le 2024-08-01, entre sa
# survenance (2023-12-15) et A : naissance décalée de 564 jours (unité 2025) postérieure à A, tenue
# au 2026-01-01 et substituée (statut jugement_expert de #299, sans code dans hypotheses_defaut,
# comme P6) ; unité 2024 (décalage 199 jours, 2025-02-16 <= A) : début au plus tôt à la naissance,
# non substituée ; (a) ME9 à naître (a_naitre, naissance manquante) : naissance substituée au
# 2026-01-01, non décalée, aux deux unités
b_po_327 <- b_327
b_po_327$famille$date_naissance[b_po_327$famille$id_membre == "ME7B"] <- D("2024-08-01")
b_an_327 <- b_327
b_an_327$famille$date_naissance[b_an_327$famille$id_membre == "ME9"] <- NA
b_an_327$famille$situation[b_an_327$famille$id_membre == "ME9"] <- "a_naitre"
v_po_327 <- vue_327(b_po_327)
v_an_327 <- vue_327(b_an_327)
c_po_327 <- comp_327("rente_education", vue = v_po_327)
c_an_327 <- comp_327("rente_education", vue = v_an_327)
verifier_egal("#327 (reprise), § 4.1 et § 4.4 : (b) naissance décalée postérieure à A (ME7B née le 2024-08-01) : aucune erreur, valeurs en dur 81 157,068336773853 et 81 112,998283950976, statut approximation_numerique (2024) et jugement_expert (2025, substituée), aucun code ; (a) ME9 à naître, non décalée : 75 536,840704109753 et 75 506,155514340688, jugement_expert ; aucune déclaration requise",
              list(c_po_327$arret, c_po_327$unites[c("valeur", "statut_resultat", "hypotheses_defaut")],
                   c_an_327$arret, c_an_327$unites[c("valeur", "statut_resultat", "hypotheses_defaut")],
                   nrow(v_po_327$bilan$declarations_requises), nrow(v_an_327$bilan$declarations_requises)),
              list(NA, data.frame(valeur = c(81157.068336773853, 81112.998283950976),
                                  statut_resultat = c("approximation_numerique", "jugement_expert"), hypotheses_defaut = "",
                                  stringsAsFactors = FALSE),
                   NA, data.frame(valeur = c(75536.840704109753, 75506.155514340688), statut_resultat = "jugement_expert",
                                  hypotheses_defaut = "", stringsAsFactors = FALSE), 0L, 0L), tolerance = 1e-10)
verifier_egal("#327 (reprise) : second chemin (naissance décalée tenue à A + 1 si postérieure à A ; naissance à naître A + 1 non décalée ; début au plus tôt à la naissance) = valeurs en dur, à 1e-10 relatif",
              list(unname(chemin2_327("rente_education", nai_re7b = D("2024-08-01"))[, "valeur"]),
                   unname(chemin2_327("rente_education", re9_a_naitre = TRUE)[, "valeur"])),
              list(c(81157.068336773853, 81112.998283950976), c(75536.840704109753, 75506.155514340688)), tolerance = 1e-10)

section("tardifs des rentes : poste tardifs (#328, rang 5 de B4c ; spécification de B4c, § 5)")
sans_noms_328 <- function(x) { rownames(x) <- NULL; x }
# Lignes de lectures.csv de la composante cout_moyen (#328) : exposition et arrêt par la famille
# (§ 4.5) et détection S2 sur les rentes de la fenêtre, par appel direct (comp_327()) : (a) sexe
# du conjoint ME5 (rente RC5, dossier DC5) hors domaine, refus de portée ligne d'une colonne lue ;
# (b) code_garantie de GS2 (garantie des dossiers DC1, DC5, DC6, DC8) hors domaine ; (c)
# ouverture_service EV1 de RC5 saisi avant son effet (D02b, hypothèse `regle` de la vue). Avant
# les lignes du catalogue (mesuré sur e359dfb) : (a) et (b) finissaient en erreur interne, (c)
# sans code ni jugement.
b_a_328 <- b_327
b_a_328$famille$sexe[b_a_328$famille$id_membre == "ME5"] <- "X"
v_a_328 <- vue_327(b_a_328)
b_b_328 <- b_327
b_b_328$garanties_souscrites$code_garantie[b_b_328$garanties_souscrites$id_garantie_souscrite == "GS2"] <- "rente_conjoin"
v_b_328 <- vue_327(b_b_328)
r_a_328 <- comp_327("rente_conjoint", vue = v_a_328)
r_b_328 <- comp_327("rente_conjoint", vue = v_b_328)
verifier_egal("#328, § 4.5 : (a) famille.sexe de ME5 hors domaine (portée ligne, colonne lue d'une rente de la fenêtre) : arrêt hors_domaine (DC5), ligne exposée (indice 1) ; (b) code_garantie de GS2 hors domaine (dossiers de la fenêtre) : arrêt hors_domaine (DC5), ligne exposée, sans erreur interne ; aucune unité",
              list(v_a_328$bilan$refus_tables[c("table", "colonne", "motif", "portee")], arret_327(r_a_328),
                   v_b_328$bilan$refus_tables[c("table", "colonne", "motif", "portee")], arret_327(r_b_328)),
              list(data.frame(table = "famille", colonne = "sexe", motif = "hors_domaine", portee = "ligne", stringsAsFactors = FALSE),
                   list(list(motif = "hors_domaine", identifiant = "DC5"), 0L, 1L),
                   data.frame(table = "garanties_souscrites", colonne = "code_garantie", motif = "hors_domaine", portee = "ligne",
                              stringsAsFactors = FALSE),
                   list(list(motif = "hors_domaine", identifiant = "DC5"), 0L, 1L)))
b_c_328 <- b_327
b_c_328$evenements$date_saisie[b_c_328$evenements$id_evenement == "EV1"] <- D("2023-02-20")
h_d02b_328 <- function(r) list(motif = "D02b", referentiel = r, poste = "tous", valeur = "regle")
v_c_328 <- b2_ns$vue_a_date(b_c_328, A4, c(b4_declarations_mesure(), list(hypotheses = list(h_d02b_328("comptes_sociaux"),
                                                                                             h_d02b_328("solvabilite_2")))),
                            b4_conventions_mesure())
r_c_328 <- comp_327("rente_conjoint", vue = v_c_328)
verifier_egal("#328, § 4.4 : (c) D02b `regle` sur l'ouverture_service de RC5 (hypothèse de la vue, détection S2) : statut jugement_expert, code D02b dans hypotheses_defaut, valeurs inchangées (1e-10), aucun arrêt",
              list(nrow(v_c_328$bilan$declarations_requises), r_c_328$arret, r_c_328$unites[c("valeur", "statut_resultat", "hypotheses_defaut")]),
              list(0L, NA, data.frame(valeur = v_rc_327$valeur, statut_resultat = "jugement_expert", hypotheses_defaut = "D02b",
                                      stringsAsFactors = FALSE)), tolerance = 1e-10)
# Assemblage de bout en bout (calculer_provisions()) sur construite-rentes-04, plan des couples de
# rentes (b4_plan_rentes(), poste tardifs des plans de référence, § 5.2), déclarations de R4
# (D03a `regle`, D03d, D13). Valeurs en dur : N̂ 2025 = 6/7 (triangle restreint, tests du rang 3),
# coût 2025 = v_rc_327 et v_re_327 (rang 4, deux chemins) ; montant = τ N̂ v ; écart-type (§ D.6 de la
# spécification de B3b) : v² (P + E) + N s²_proc + (N² + E) s²_est, N = τ N̂, P = τ² 17/35 + N̂ τ (1 - τ),
# E = τ² 34/245 (un bénéficiaire) ; rente_education : NA, variance_ouverture_non_definie.
p_328 <- b4_plan_rentes(A4, tb4, b4_declarations_rentes_02(), "aucun")
r_328 <- calculer_provisions(b_327, p_328, tid4)
sv_328 <- r_328$survenances
sv_rc <- sv_328[sv_328$garantie == "rente_conjoint", ]
sv_re <- sv_328[sv_328$garantie == "rente_education", ]
n_rc <- 0.6 * 6 / 7
P_rc <- 0.36 * 17 / 35 + 6 / 7 * 0.6 * 0.4
E_rc <- 0.36 * 34 / 245
et_rc <- sqrt(v_rc_327$valeur[2L]^2 * (P_rc + E_rc) + n_rc * v_rc_327$vp[2L] + (n_rc^2 + E_rc) * v_rc_327$ve[2L])
etp_rc <- sqrt(v_rc_327$valeur[2L]^2 * P_rc + n_rc * v_rc_327$vp[2L])
ete_rc <- sqrt(v_rc_327$valeur[2L]^2 * E_rc + (n_rc^2 + E_rc) * v_rc_327$ve[2L])
verifier_egal("#328, § 5.8, critère 2 : rente_conjoint, survenance 2025 : nombre de rentes 0,6 x 6/7, coût v_rc_327, montant τ N̂ v, écart-type et ses parts (§ D.6), statut jugement_expert ; survenances 2016 à 2024 : montant 0, exact, écart-type 0 ; rente_education 2025 : 1,2 x 6/7 x v_re_327, écart-type NA, variance_ouverture_non_definie (1e-10)",
              list(sv_rc$survenance, sv_rc$montant[10L], sv_rc$statut_resultat, sv_rc$ecart_type[10L], sv_rc$ecart_type_processus[10L],
                   sv_rc$ecart_type_estimation[10L], sv_rc$nombre_valeur[10L], sv_rc$cout_moyen_valeur[10L],
                   sv_re$montant[10L], sv_re$statut_resultat[10L], sv_re$ecart_type[10L], sv_re$motif_ecart_type[10L]),
              list(as.character(2016:2025), n_rc * v_rc_327$valeur[2L], c(rep("exact", 9L), "jugement_expert"),
                   et_rc, etp_rc, ete_rc, n_rc, v_rc_327$valeur[2L],
                   1.2 * 6 / 7 * v_re_327$valeur[2L], "jugement_expert", NA_real_, "variance_ouverture_non_definie"), tolerance = 1e-10)
# zéros exacts par construction (nombre nul : montant et écarts-types affectés à 0 par la règle produit)
verifier_egal("#328, § 5.8, critère 2 : rente_conjoint, survenances 2016 à 2024 : montant et écarts-types à 0 exact",
              list(sv_rc$montant[-10L], sv_rc$ecart_type[-10L], sv_rc$ecart_type_processus[-10L], sv_rc$ecart_type_estimation[-10L]),
              rep(list(rep(0, 9L)), 4L))
verifier("#328 : montant identical() à nombre_valeur * cout_moyen_valeur ; nombre_valeur identical() à nombre_deces * nombre_taux_ouverture ; cout_moyen_valeur identical() à somme_montants(c(cout_moyen_valeur_futurs, cout_moyen_valeur_echus)) (unité 2025 des deux garanties)",
         all(vapply(list(sv_rc[10L, ], sv_re[10L, ]), function(x) {
           identical(x$montant, x$nombre_valeur * x$cout_moyen_valeur) && identical(x$nombre_valeur, x$nombre_deces * x$nombre_taux_ouverture) &&
             identical(x$cout_moyen_valeur, b2_ns$somme_montants(c(x$cout_moyen_valeur_futurs, x$cout_moyen_valeur_echus))$montant)
         }, NA)))
verifier_egal("#328, § 5.5 : colonnes nouvelles de survenances (unité 2025) : deces, taux_ouverture, valeur_futurs, valeur_echus, rentes_fenetre, cv, max, dossiers sans rente, sinistres sans dossier = sortie des composantes ; colonnes du coût NA sur les unités non demandées (2016 à 2024) (1e-10)",
              list(sv_rc$nombre_deces[10L], sv_rc$nombre_taux_ouverture, sans_noms_328(sv_rc[10L, c("cout_moyen_valeur_futurs", "cout_moyen_valeur_echus",
                                                                                 "cout_moyen_cv_valeurs_fenetre", "cout_moyen_valeur_max_fenetre")]),
                   sans_noms_328(sv_rc[10L, c("cout_moyen_rentes_fenetre", "cout_moyen_dossiers_sans_rente_fenetre", "cout_moyen_sinistres_sans_dossier_fenetre")]),
                   sans_noms_328(sv_re[10L, c("cout_moyen_rentes_fenetre", "cout_moyen_dossiers_sans_rente_fenetre", "cout_moyen_sinistres_sans_dossier_fenetre")]),
                   all(is.na(sv_rc[1:9, grep("^cout_moyen_", names(sv_rc))]))),
              list(6 / 7, rep(0.6, 10L), data.frame(cout_moyen_valeur_futurs = v_rc_327$futurs[2L], cout_moyen_valeur_echus = v_rc_327$echus[2L],
                                                    cout_moyen_cv_valeurs_fenetre = v_rc_327$cv[2L],
                                                    cout_moyen_valeur_max_fenetre = v_rc_327$max[2L]),
                   data.frame(cout_moyen_rentes_fenetre = 2L, cout_moyen_dossiers_sans_rente_fenetre = 1L,
                              cout_moyen_sinistres_sans_dossier_fenetre = 2L),
                   data.frame(cout_moyen_rentes_fenetre = 3L, cout_moyen_dossiers_sans_rente_fenetre = 0L,
                              cout_moyen_sinistres_sans_dossier_fenetre = 3L), TRUE), tolerance = 1e-10)
pr_328 <- r_328$provisions
cel_328 <- function(r, g, p) sans_noms_328(r$provisions[r$provisions$garantie == g & r$provisions$poste == p & r$provisions$segmentation == "ensemble", ])
verifier_egal("#328 : cellule tardifs (calcul, ensemble) = montant de l'unité 2025, méthode des deux composantes, recommandee, nombre_dossiers 0 ; indicateur rentes_sans_garantie_deces de la composante nombre restitué (DC13, DE14)",
              list(cel_328(r_328, "rente_conjoint", "tardifs")[c("montant", "statut_resultat", "methode", "statut_methode", "nombre_dossiers")],
                   cel_328(r_328, "rente_education", "tardifs")$montant,
                   sans_noms_328(r_328$indicateurs[r_328$indicateurs$regle == "rentes_sans_garantie_deces", c("garantie", "valeur_retenue", "detail")])),
              list(data.frame(montant = sv_rc$montant[10L], statut_resultat = "jugement_expert",
                              methode = "nombre:deces_tardifs_taux_ouverture;cout_moyen:vap_moyenne_ouverture", statut_methode = "recommandee",
                              nombre_dossiers = 0L),
                   sv_re$montant[10L],
                   data.frame(garantie = c("rente_conjoint", "rente_education"), valeur_retenue = c(1, 1),
                              detail = c("id_dossier=DC13", "id_dossier=DE14"), stringsAsFactors = FALSE)))
# taux d'ouverture nul (réserve d'actuary au rang 3 ; ADR 0013, point 6, M947) : N̂ 2025 = 6/7 non nul,
# nombre de rentes 0 : coût non appelé, montant 0 au statut jugement_expert de la composante nombre
# (non exact) ; parts de variance τ² P = τ² E = 0 pour les deux garanties (rente_education
# comprise), écart-type 0
p0_328 <- p_328
for (g in c("rente_conjoint", "rente_education")) p0_328$liens[[g]]$deces$ouverture_rente$taux_ouverture$comptes_sociaux <- 0
r0_328 <- calculer_provisions(b_327, p0_328, tid4)
sv0_328 <- r0_328$survenances[r0_328$survenances$poste == "tardifs", ]
# zéros exacts par construction (taux d'ouverture nul : montants, variances et écarts-types affectés à 0) : tolérance nulle
verifier_egal("#328, τ = 0 : montant 0 partout ; unité 2025 (N̂ = 6/7) jugement_expert, autres exact ; parts du nombre 0 et motif NA (deux garanties) ; écart-type 0 ; coût non appelé (colonnes cout_moyen_ NA) ; cellule tardifs 0, jugement_expert, calculée",
              list(sv0_328$montant, sv0_328$statut_resultat, sv0_328$nombre_variance_processus,
                   sv0_328$nombre_variance_estimation, sv0_328$nombre_motif_variance, sv0_328$ecart_type,
                   all(is.na(sv0_328[grep("^cout_moyen_", names(sv0_328))])),
                   lapply(c("rente_conjoint", "rente_education"), function(g) cel_328(r0_328, g, "tardifs")[c("montant", "statut_resultat", "statut_calcul")])),
              list(rep(0, 20L), rep(c(rep("exact", 9L), "jugement_expert"), 2L), rep(0, 20L), rep(0, 20L),
                   rep(NA_character_, 20L), rep(0, 20L), TRUE,
                   list(data.frame(montant = 0, statut_resultat = "jugement_expert", statut_calcul = "calcule"),
                        data.frame(montant = 0, statut_resultat = "jugement_expert", statut_calcul = "calcule"))))
verifier_egal("#328, τ = 0 : N̂ = 6/7 en 2025 (deux garanties)", sv0_328$nombre_deces[c(10L, 20L)], rep(6 / 7, 2L), tolerance = 1e-12)
# #266 de bout en bout (feuille de route, § 1.31, P6.4) : plan qui réunit deces (plan de référence de
# la base construite du capital décès, b2_plan_reference(), ses tables hors série TME, loi de l'âge
# d'un enfant sous D03a, revalorisation des capitaux couvrant 2015 à 2025) et les deux rentes, sous
# restitution$triangles = "postes" : trois triangles, chacun sous la clé de la garantie du poste
# lecteur ; le triangle des décès entier (15 unités) pour deces, le triangle restreint (12 unités,
# garantie deces) pour chaque rente ; aucune erreur interne ; totaux des rentes égaux à ceux du plan
# sans deces
tb2_328 <- b2_tables()
pd_328 <- b2_plan_reference("recommandees", A4, tb2_328)
pt_328 <- b4_plan_rentes(A4, tb4, b4_declarations_rentes_02(), "aucun", triangles = "postes")
pt_328$perimetre$garanties <- c("deces", pt_328$perimetre$garanties)
usages_328 <- setdiff(names(pd_328$tables), "serie_tme")
pt_328$tables <- c(pd_328$tables[usages_328], pt_328$tables)
for (s in c("taux", "frais", "postes", "revalorisation")) pt_328[[s]] <- c(pd_328[[s]], pt_328[[s]])
pt_328$revalorisation$capital_deces$taux_par_annee <- stats::setNames(rep(0.02, 11L), as.character(2015:2025))
pt_328$donnees$seuils <- c(pt_328$donnees$seuils[setdiff(names(pt_328$donnees$seuils), names(pd_328$donnees$seuils))],
                           pd_328$donnees$seuils)
for (q in c("sinistres_declares_non_regles", "capitaux_non_reclames")) pt_328$postes$deces[[q]]$parametres$loi_age_enfant <- LOI_AGE_ENFANT_REFERENCE
pt_328$postes$deces$tardifs$cout_moyen$parametres$loi_age_enfant <- LOI_AGE_ENFANT_REFERENCE
rt_328 <- calculer_provisions(b_327, pt_328, c(tid4, stats::setNames(tb2_328[usages_328], vapply(tb2_328[usages_328], function(t) t$identifiant, ""))))
tri_328 <- rt_328$triangles$triangles
tot_328 <- function(r, g) r$provisions$montant[r$provisions$garantie == g & r$provisions$poste == "total" & r$provisions$segmentation == "ensemble"]
verifier_egal("#266 de bout en bout (P6.4) : deces, rente_conjoint et rente_education sous restitution$triangles = postes : clés deces/…, rente_conjoint/…, rente_education/… ; garantie deces des trois objets ; 15, 12 et 12 unités ; triangles des deux rentes identiques ; aucun motif ; totaux des rentes identiques à ceux du plan sans deces",
              list(names(tri_328), unname(vapply(tri_328, function(t) t$garantie, "")), unname(vapply(tri_328, function(t) nrow(t$unites), 0L)),
                   identical(tri_328[[2L]], tri_328[[3L]]), nrow(rt_328$triangles$motifs),
                   c(tot_328(rt_328, "rente_conjoint"), tot_328(rt_328, "rente_education")),
                   all(rt_328$provisions$statut_calcul == "calcule")),
              list(c("deces/ensemble/ensemble/nombres", "rente_conjoint/ensemble/ensemble/nombres", "rente_education/ensemble/ensemble/nombres"),
                   rep("deces", 3L), c(15L, 12L, 12L), TRUE, 0L, c(tot_328(r_328, "rente_conjoint"), tot_328(r_328, "rente_education")), TRUE))

section("rentes à constituer et tardifs de rente_conjoint et rente_education sous hors_axes = derniere_valeur (#392, constat C1 de l'audit, M1366 ; défaut né de #316)")
# Clé des lignes hors_axes_derniere_valeur du noyau (.rentes_calcul() > vap_rente()) : id_dossier
# pour toutes les unités (avant : "cle" pour les rentes à constituer, refusée par
# indicateur_hors_axes() dès la première loi lue sous derniere_valeur, erreur interne, même sans
# point hors des axes). Couples R1 (tardifs : .cout_moyen_rentes() > .rentes_calcul(), unité
# DR0002), R2 et R4 (rentes à constituer, unités S3 de clé composite) : les quatre lois de
# mortalité du plan (mortalite_conjoint_cs, mortalite_handicape, par sexe) sous derniere_valeur ;
# serie_tme n'admet que refus. Restitution des lignes par le poste : #410.
dv_r <- function(p) {
  for (u in c("mortalite_conjoint_cs", "mortalite_handicape")) for (s in names(p$tables[[u]])) p$tables[[u]][[s]]$hors_axes <- "derniere_valeur"
  p
}
dv_couple <- function(cp, r_refus) {
  e <- entrees_couple(match(cp, COUPLES_REFERENCE$couple))
  r <- calculer_provisions(e$base, dv_r(e$plan), e$tables)
  list(identical(r$provisions, r_refus$provisions), identical(r$dossiers, r_refus$dossiers), identical(r$indicateurs, r_refus$indicateurs),
       sum(r$indicateurs$regle == "hors_axes_derniere_valeur"))
}
verifier_egal("C1 : R1, R2 et R4 sous derniere_valeur (lois de mortalité), aucun point hors des axes : calcul sans erreur ; provisions, dossiers et indicateurs identical() à ceux sous refus ; aucune ligne hors_axes_derniere_valeur",
              list(R1 = dv_couple("R1", r1_100), R2 = dv_couple("R2", r2v), R4 = dv_couple("R4", r_r4)),
              list(R1 = list(TRUE, TRUE, TRUE, 0L), R2 = list(TRUE, TRUE, TRUE, 0L), R4 = list(TRUE, TRUE, TRUE, 0L)))

section("membre de la famille désigné comme l'assuré décédé lui-même (#436 ; spécification de B6r, § 1)")
# lien famille.id_assure_membre du membre `m` vers l'assuré `a` (défaut : celui de sa ligne, l'assuré du sinistre)
lien_436 <- function(b, m, a = b$famille$id_assure[match(m, b$famille$id_membre)]) {
  b$famille$id_assure_membre[b$famille$id_membre == m] <- a
  b
}
e_436 <- lapply(c(R3 = "R3", R4 = "R4"), function(cp) entrees_couple(match(cp, COUPLES_REFERENCE$couple)))
calc_436 <- function(cp, b) calculer_provisions(b, e_436[[cp]]$plan, e_436[[cp]]$tables)
tot_436 <- function(r, g) r$provisions$montant[r$provisions$garantie == g & r$provisions$poste == "total" & r$provisions$segmentation == "ensemble"]
REGLE_436 <- "membre_assure_lui_meme"
lignes_436 <- function(r) { i <- r$indicateurs[r$indicateurs$regle == REGLE_436, ]; paste(i$garantie, i$poste, i$valeur_regle, i$valeur_retenue, i$depassement, i$detail) }
hors_436 <- function(r) { i <- r$indicateurs[r$indicateurs$regle != REGLE_436, ]; rownames(i) <- NULL; list(r$provisions, r$dossiers, r$echeanciers, i) }
s_436 <- lapply(c(R3 = "R3", R4 = "R4"), function(cp) calc_436(cp, e_436[[cp]]$base))
cas_436 <- function(cp, m, g) {
  r <- calc_436(cp, lien_436(e_436[[cp]]$base, m))
  list(tot_436(r, g), identical(hors_436(r), hors_436(s_436[[cp]])), lignes_436(r))
}
verifier_egal("R3 : ME1 (conjoint), puis ME8 (enfant), liés à l'assuré du sinistre de leur rente : totaux de R3 (avant : 1 067 139,3854 et 157 238,2878), tout le reste identique, une ligne par poste calculé dont le dossier est une unité",
              list(cas_436("R3", "ME1", "rente_conjoint"), cas_436("R3", "ME8", "rente_education")),
              list(list(1315360.9077524499, TRUE, paste("rente_conjoint", c("rentes_en_service", "arrerages_echus"), "NA NA TRUE id_dossier=DC1;id_membre=ME1")),
                   list(870293.2784785990, TRUE, paste("rente_education", c("rentes_en_service", "arrerages_echus"), "NA NA TRUE id_dossier=DE4;id_membre=ME8"))),
              tolerance = TOL4)
verifier_egal("R4 : ME1, puis ME2, bénéficiaires d'une rente non ouverte : totaux de R4 (avant : 1 371 673,8314 et 668 713,8059), une ligne des rentes à constituer",
              list(cas_436("R4", "ME1", "rente_conjoint"), cas_436("R4", "ME2", "rente_education")),
              list(list(1682542.9926622699, TRUE, "rente_conjoint rentes_a_constituer NA NA TRUE id_dossier=DC1;id_membre=ME1"),
                   list(759836.8309695657, TRUE, "rente_education rentes_a_constituer NA NA TRUE id_dossier=DE2;id_membre=ME2")), tolerance = TOL4)
verifier_egal("R4 : ME3, membre d'un dossier sans rente (S2a) : le lien n'y est pas lu, montants inchangés, ligne émise",
              cas_436("R4", "ME3", "rente_conjoint"),
              list(1682542.9926622699, TRUE, "rente_conjoint rentes_a_constituer NA NA TRUE id_dossier=DC3;id_membre=ME3"), tolerance = TOL4)
verifier_egal("R3 et R4 sans lien fautif : aucune ligne", list(lignes_436(s_436$R3), lignes_436(s_436$R4)), list(character(0), character(0)))
verifier_egal("deux enfants d'un même dossier (ME7, ME8) et deux conjoints au lien fautif : lignes triées par dossier puis membre, après les autres lignes du poste",
              { b <- e_436$R3$base
                for (m in c("ME8", "ME7", "ME4", "ME1")) b <- lien_436(b, m)
                r <- calc_436("R3", b)
                i <- r$indicateurs[r$indicateurs$poste == "rentes_en_service", ]
                list(i$detail[i$regle == REGLE_436],
                     all(vapply(split(i$regle == REGLE_436, i$garantie), function(x) !is.unsorted(x) && !x[1L], NA))) },
              list(c("id_dossier=DC1;id_membre=ME1", "id_dossier=DC2;id_membre=ME4", "id_dossier=DE4;id_membre=ME7", "id_dossier=DE4;id_membre=ME8"), TRUE))
verifier_egal("témoin, ME1 lié à un autre assuré décédé (AS7, mort le 2025-06-01) : rente éteinte comme avant, sans ligne",
              { r <- calc_436("R3", lien_436(e_436$R3$base, "ME1", "AS7")); list(tot_436(r, "rente_conjoint"), lignes_436(r)) },
              list(1067139.3854496001, character(0)), tolerance = TOL4)
verifier_egal("poste arrêté (D04b, ME11 rattaché à un assuré inconnu) : aucune ligne pour ME1",
              { r <- calc_436("R3", lien_436(lien_436(e_436$R3$base, "ME1"), "ME11", "ASX")); list(arret_postes(r)[1:2], lignes_436(r)) },
              list(c("D04b", "D04b"), character(0)))
verifier_egal("famille.date_deces du membre au lien fautif (R4, ME1, 2025-11-30) : toujours lue",
              { b <- lien_436(e_436$R4$base, "ME1")
                b$famille$date_deces[b$famille$id_membre == "ME1"] <- D("2025-11-30")
                r <- calc_436("R4", b)
                list(tot_436(r, "rente_conjoint"), length(lignes_436(r))) },
              list(1371673.8314078299, 1L), tolerance = TOL4)
verifier_egal("D07a, R3, ME1 lié à AS1 : RC7 seule, par rentes_a_date(), controler_base(), la lecture brute et l'arbre à trois valeurs forcé",
              { b <- lien_436(e_436$R3$base, "ME1")
                ctx <- b2_ns$vue_a_date(b, A4, b4_declarations_mesure(), b4_conventions_mesure())$ctx
                id <- function(v) b$rentes$id_rente[as.vector(v) %in% TRUE]
                c(d07a_deux_lectures(b, A4, b4_declarations_mesure(), b4_conventions_mesure()),
                  list(id(b2_ns$.verdict_d07a_brut(ctx, "rentes")), id(b2_ns$.verdict_d07a(ctx, "rentes", character(0), forcer = TRUE)))) },
              list(date = c(RC7 = "2025-06-01"), detections = "RC7", "RC7", "RC7"))
verifier_egal("cas (ii) : second_deces du dossier double_effet du sinistre SI9 de ME1, au lien fautif : toujours lu (RC1 au 2025-11-10)",
              d07a_deux_lectures(lien_436(b_c2, "ME1", "AS1"), A4, b4_declarations_mesure(), b4_conventions_mesure()),
              list(date = c(RC1 = "2025-11-10", RC7 = "2025-06-01"), detections = c("RC1", "RC7")))
verifier_egal("clé manquante : égale à rien (NA et chaîne vide)",
              list(b2_ns$membre_est_assure(c("AS1", "AS1", NA, "", NA, "AS1"), c("AS1", "AS2", NA, "", "AS1", NA)),
                   b2_ns$.assure_autre_que(c("AS1", "AS1", NA), c("AS1", "AS2", NA))),
              list(c(TRUE, rep(FALSE, 5L)), c(NA, "AS1", NA)))
verifier("(statique) une seule écriture de la ligne d'indicateur, lue par les cinq fonctions des postes ; une seule de l'égalité",
         { lecteurs <- function(f) sort(Filter(function(n) is.function(b2_ns[[n]]) && f %in% all.names(body(b2_ns[[n]])), ls(b2_ns, all.names = TRUE)), method = "radix")
           identical(lecteurs(".REGLE_MEMBRE_ASSURE"), ".indicateurs_membre_assure") &&
             identical(lecteurs(".indicateurs_membre_assure"),
                       c(".engagement_a_ouvrir", ".engagement_capital", ".engagement_conjoint", ".engagement_rentes", ".engagement_rentes_a_constituer")) &&
             identical(lecteurs("membre_est_assure"), c(".assure_autre_que", ".indicateurs_membre_assure", ".lectures_porteur", ".lectures_second_deces")) })
