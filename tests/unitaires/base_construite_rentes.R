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
plan_r3 <- function(decl = b4_declarations_rentes(), echeanciers = "tous") b4_plan_rentes(A4, tb4, decl, echeanciers)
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
verifier_egal("§ B.14 (critère 2 de #281) : futurs de RC1 à RC7 (DC1 à DC6, DC8 pour RC7), valeurs en dur",
              dos4(r3, "rentes_en_service"),
              c(DC1 = 246120.1411495622, DC2 = 21434.3123555805, DC3 = 241688.9780371205, DC4 = 435199.5098729621,
                DC5 = 227245.2792017463, DC6 = 124262.5909829879, DC8 = 0), tolerance = TOL4)
verifier_egal("§ B.14 : termes échus de RC1, RC3 à RC7 (RC2, à échoir payé au 2025-12-31, n'est pas une unité ; RC7 sous D07a : unité à 0)",
              dos4(r3, "arrerages_echus"),
              c(DC1 = 2121, DC3 = 2272.5, DC4 = 2651.25, DC5 = 1855.875, DC6 = 10605, DC8 = 0), tolerance = TOL4)
verifier_egal("§ B.14 : statuts (futurs : RC2, RC4 à RC7 jugement_expert ; échus : RC6 et RC7 jugement_expert, les autres exact)",
              list(statut4(r3, "rentes_en_service"), statut4(r3, "arrerages_echus")),
              list(c(DC1 = "exact", DC2 = "jugement_expert", DC3 = "exact", DC4 = "jugement_expert", DC5 = "jugement_expert",
                     DC6 = "jugement_expert", DC8 = "jugement_expert"),
                   c(DC1 = "exact", DC3 = "exact", DC4 = "exact", DC5 = "exact", DC6 = "jugement_expert", DC8 = "jugement_expert")))
verifier_egal("§ B.14 : codes des hypothèses par défaut des dossiers (D03h, D03b, D03a, D06, D07a ; D03a et D03b hors des échus)",
              list(r3$dossiers$hypotheses_defaut[r3$dossiers$poste == "rentes_en_service"],
                   r3$dossiers$hypotheses_defaut[r3$dossiers$poste == "arrerages_echus"]),
              list(c("", "D03h", "", "D03b", "D03a", "D06", "D07a"), c("", "", "", "", "D06", "D07a")))
verifier_egal("§ B.14 et § B.15 (§ B.22, M1072) : cellules rentes_en_service 1 295 950,8115999594 (7 unités), arrerages_echus 19 505,625 (6 unités), total 1 315 456,4365999594, jugement_expert",
              list(cel4(r3, "rentes_en_service"), cel4(r3, "arrerages_echus"), cel4(r3, "total")),
              list(list(montant = 1295950.8115999594, nombre = 7L, statut = "jugement_expert", calcul = "calcule"),
                   list(montant = 19505.625, nombre = 6L, statut = "jugement_expert", calcul = "calcule"),
                   list(montant = 1315456.4365999594, nombre = 7L, statut = "jugement_expert", calcul = "calcule")), tolerance = TOL4)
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
              list(c(2121, 0.999696383446149, 0.996941599342191), c(3318.96359487617, 0.00998293064063092, 0.570024186237578),
                   c(500, 0.999593222682546, 1), c(500, 0.980986216726531, 1)), tolerance = 1e-13)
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
verifier_egal("§ B.8 (mesure I) : tarif_vie de GS2 (0,0125) et GS4 (D03h, 0) ; A132_1 de GS2 : valeur_regle 0,012, valeur_retenue 0,0125, dépassement NA ; de GS4 : FALSE, aux deux dates ; aucune ligne hors axes ni palier_non_enregistre",
              list(r3$indicateurs$regle, r3$indicateurs$valeur_regle, r3$indicateurs$valeur_retenue, r3$indicateurs$depassement,
                   r3$indicateurs$detail[1:2]),
              list(c("tarif_vie", "tarif_vie", "A132_1", "A132_1", "A132_1", "A132_1"), c(0.0125, 0, 0.012, 0.012, 0.012, 0.012),
                   c(0.0125, 0, 0.0125, 0, 0.0125, 0), c(FALSE, FALSE, NA, FALSE, NA, FALSE),
                   c("id_contrat=CT1;id_garantie_souscrite=GS2", "id_contrat=CT2;id_garantie_souscrite=GS4;hypothese_D03h")), tolerance = 1e-15)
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
verifier_egal("§ B.14, variante D06 S et D07a S (§ B.22) : rentes_en_service 1 482 168,7971118628 (6 unités) ; arrerages_echus 11 127,675 (5 unités) ; DC6 hors des deux postes",
              list(cel4(r3_ss, "rentes_en_service")[c("montant", "nombre")], cel4(r3_ss, "arrerages_echus")[c("montant", "nombre")],
                   "DC6" %in% r3_ss$dossiers$id_dossier),
              list(list(montant = 1482168.7971118628, nombre = 6L), list(montant = 11127.675, nombre = 5L), FALSE), tolerance = TOL4)

# effet de D03a (§ B.9, § B.22) : RC5 sous un écart d'âge de +3 (plan du § B.14), 0 et -3
dc5_ecart <- function(ecart) {
  p <- plan_r3()
  p$postes$rente_conjoint$rentes_en_service$parametres$ecart_age_conjoint <- ecart
  dos4(calc_r3(plan = p), "rentes_en_service")[["DC5"]]
}
verifier_egal("§ B.9 (§ B.22) : effet de D03a sur RC5 : 227 245,2792017463 sous +3, 206 481,4208931228 sous 0, 186 176,8968611809 sous -3",
              c(dos4(r3, "rentes_en_service")[["DC5"]], dc5_ecart(0L), dc5_ecart(-3L)),
              c(227245.2792017463, 206481.4208931228, 186176.8968611809), tolerance = TOL4)

# critère (ii) de la règle nombre_dossiers (M1062) sur le couple R3 de la base versionnée : 7 et non 13
source(file.path(racine, "tests", "references.R"), local = TRUE)
r3v <- calculer_couple(entrees_couple(match("R3", COUPLES_REFERENCE$couple)))
verifier_egal("règle nombre_dossiers (Q-A2 (b), M1020, M1062), critère (ii) : couple R3, rente_conjoint, total 7 dossiers et non 13 (7 + 6)",
              r3v$provisions$nombre_dossiers[r3v$provisions$poste == "total"], 7L)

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
r_10f <- tryCatch(calc_r3(base = b_10f, plan = plan_r3(d_10f)), error = function(e) conditionMessage(e))
verifier_egal("§ B.16, critère 5 : D10f sous H (second_deces de DD1 au 2025-11-10) : RC1 éteinte, futurs 0, échus 1 414 (octobre et novembre 2025), codes D10f",
              if (is.character(r_10f)) r_10f else
                list(dos4(r_10f, "rentes_en_service")[["DC1"]], dos4(r_10f, "arrerages_echus")[["DC1"]],
                     r_10f$dossiers$hypotheses_defaut[r_10f$dossiers$id_dossier == "DC1"]),
              list(0, 1414, c("D10f", "D10f")), tolerance = 1e-12)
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
              list(dos4(r_07a, "rentes_en_service")[["DC8"]], dos4(r_07a, "arrerages_echus")[["DC8"]],
                   r_fp$echeanciers$flux[r_fp$echeanciers$cle == "DC1" & r_fp$echeanciers$poste == "rentes_en_service" &
                                           r_fp$echeanciers$type_flux == "rente_periodique"]),
              list(0, 1484.7, 1414), tolerance = 1e-12)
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
verifier_egal("§ B.22, M1077 : refus D04b sur famille.id_assure_membre (ME11) : rentes_en_service et arrerages_echus arrêtés (D04b) ; la ligne de refus arrête les deux postes",
              list(r_iam$provisions$motif_arret[r_iam$provisions$poste %in% c("rentes_en_service", "arrerages_echus")],
                   rt_iam$postes_arretes[rt_iam$table == "famille" & rt_iam$colonne %in% "id_assure_membre"]),
              list(c("D04b", "D04b"), "rente_conjoint/arrerages_echus;rente_conjoint/rentes_en_service"))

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
