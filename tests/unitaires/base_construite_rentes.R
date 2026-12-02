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
