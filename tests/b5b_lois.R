# Lois fictives des tests de la branche B5b (invalidité ; spécification de B5b,
# docs/specifications/b5b-invalidite-v1.md, § 2.7 et § 2.7 bis ; #349). Sourcé par les tests (le
# package est chargé ; `racine` est défini). AUCUNE VALEUR DES LOIS DE L'ANC (articles 600-2 à
# 600-4 du règlement ANC 2015-11 ; décision M1181, licence non établie, #9) : lois fictives, sans
# source, au statut `fictive`, qui ne se présentent jamais comme les lois de l'ANC ; seule la
# disposition des cellules est celle du texte en vigueur de l'article 600-2 (article 61 du
# règlement ANC 2016-12 ; § 2.1 de la spécification) : classe « 30 ans ou moins » aux années 0 à 20,
# lignes 31 à 61 au bloc 1, lignes 20 à 41 au bloc 2, ligne 61 réduite à l'année 0, borne 62.
#
#   - maintien_invalidite_fictif_b5b (format anc_600_2, fichier long, une ligne par cellule
#     publiée ; § 2.7 bis, version 0.1.1, M8) : construction (R, round() à l'unité) :
#       classe (age_min NA, age_max 30), années 0 à 20 : l(<=30, k) = round(10 000 x 0,92^k) ;
#       lignes fermées x = 31 à 60, années 0 à 62 - x : l(x, k) = round(10 000 x (0,92 - 0,002 (x - 30))^k) ;
#       ligne fermée 61, année 0 seule : l(61, 0) = 10 000 ;
#       lignes fermées x = 20 à 30 (bloc 2), années 21 à 62 - x :
#         l(x, k) = round(l(<=30, 20) x (0,93 - 0,001 (x - 20))^(k - 20)), l(<=30, 20) = 1 887 ;
#     les effectifs sont écrits ci-dessous en littéraux : la table fait foi, non la formule. Sommes
#     de contrôle du § 2.7 bis, vérifiées par le test : 734 lignes, somme des effectifs 2 586 271,
#     md5 du fichier canonique 803eb3c7f408bcb0a7c4b80e7d72cebc ;
#   - variante de borne 60 (borne = 60L ; § 2.7 bis) : mêmes cellules, lignes fermées x <= 60 et
#     x + k <= 60, classe inchangée ;
#   - maintien_invalidite_vraie_v1_08 (format anc_600_2 ; § 5.8, couple I4 ; #377) : loi vraie du
#     jeu simulé v1-modeste-08 écrite au format, constante en âge, sur les cellules de
#     maintien_invalidite_fictif_b5b (forme du texte en vigueur) : l(x, k) = l(k) =
#     10 000 x (1 - 0,0035)^(365 k / 30) (taux mensuels de la loi vraie : reprise 0,002, décès
#     0,0015, pas de 30 jours, loi_vraie.txt), en littéraux à 15 chiffres significatifs (%.15g) : la
#     table fait foi, non la formule. Effectifs non entiers (QB5b-2 (a)).

PROVENANCE_LOIS_B5B <- "loi fictive, sans source (tests B5b)"
# Provenance de maintien_invalidite_vraie_v1_08 (spécification de B5b, § 5.8) : loi vraie du jeu
# simulé v1-modeste-08 (loi_vraie.txt, invalidité : reprise et décès mensuels), au format natif
# anc_600_2, constante en âge ; fictive, aucune valeur de l'ANC.
PROVENANCE_MAINTIEN_INVALIDITE_VRAIE_V1_08 <-
  "loi vraie du jeu simul\u00e9 v1-modeste-08 au format anc_600_2, constante en \u00e2ge (tests B5b)"

# Effectifs de maintien_invalidite_fictif_b5b, dans l'ordre du fichier (contrainte 5 du § 2.3) :
# par ligne, list(première ancienneté, effectifs des anciennetés consécutives) ; la classe
# « 30 ans ou moins » est nommée `<=30`, les lignes fermées par leur âge.
.B5B_EFFECTIFS_MAINTIEN_INVALIDITE <- list(
    `20` = list(21L, c(1755, 1632, 1518, 1412, 1313, 1221, 1135, 1056, 982, 913, 849, 790, 735, 683, 635, 591, 550,
      511, 475, 442, 411, 382)),
    `21` = list(21L, c(1753, 1629, 1513, 1406, 1306, 1213, 1127, 1047, 973, 904, 839, 780, 724, 673, 625, 581, 540,
      501, 466, 433, 402)),
    `22` = list(21L, c(1751, 1625, 1508, 1399, 1299, 1205, 1118, 1038, 963, 894, 829, 770, 714, 663, 615, 571, 530,
      492, 456, 423)),
    `23` = list(21L, c(1749, 1622, 1503, 1393, 1292, 1197, 1110, 1029, 954, 884, 820, 760, 704, 653, 605, 561, 520,
      482, 447)),
    `24` = list(21L, c(1747, 1618, 1498, 1387, 1285, 1190, 1102, 1020, 945, 875, 810, 750, 695, 643, 596, 552, 511,
      473)),
    `25` = list(21L, c(1745, 1615, 1493, 1381, 1278, 1182, 1093, 1011, 936, 865, 800, 740, 685, 634, 586, 542, 501)),
    `26` = list(21L, c(1744, 1611, 1489, 1375, 1271, 1174, 1085, 1003, 926, 856, 791, 731, 675, 624, 577, 533)),
    `27` = list(21L, c(1742, 1608, 1484, 1370, 1264, 1167, 1077, 994, 917, 847, 782, 721, 666, 615, 567)),
    `28` = list(21L, c(1740, 1604, 1479, 1364, 1257, 1159, 1069, 985, 909, 838, 772, 712, 657, 605)),
    `29` = list(21L, c(1738, 1601, 1474, 1358, 1250, 1152, 1061, 977, 900, 829, 763, 703, 647)),
    `<=30` = list(0L, c(10000, 9200, 8464, 7787, 7164, 6591, 6064, 5578, 5132, 4722, 4344, 3996, 3677, 3383, 3112,
      2863, 2634, 2423, 2229, 2051, 1887)),
    `30` = list(21L, c(1736, 1597, 1469, 1352, 1244, 1144, 1053, 968, 891, 820, 754, 694)),
    `31` = list(0L, c(10000, 9180, 8427, 7736, 7102, 6519, 5985, 5494, 5044, 4630, 4250, 3902, 3582, 3288, 3019,
      2771, 2544, 2335, 2144, 1968, 1807, 1658, 1522, 1398, 1283, 1178, 1081, 993, 911, 836, 768, 705)),
    `32` = list(0L, c(10000, 9160, 8391, 7686, 7040, 6449, 5907, 5411, 4956, 4540, 4159, 3809, 3489, 3196, 2928,
      2682, 2457, 2250, 2061, 1888, 1729, 1584, 1451, 1329, 1218, 1115, 1022, 936, 857, 785, 719)),
    `33` = list(0L, c(10000, 9140, 8354, 7636, 6979, 6379, 5830, 5329, 4870, 4452, 4069, 3719, 3399, 3107, 2840,
      2595, 2372, 2168, 1982, 1811, 1655, 1513, 1383, 1264, 1155, 1056, 965, 882, 806, 737)),
    `34` = list(0L, c(10000, 9120, 8317, 7586, 6918, 6309, 5754, 5248, 4786, 4365, 3981, 3630, 3311, 3019, 2754,
      2511, 2290, 2089, 1905, 1737, 1585, 1445, 1318, 1202, 1096, 1000, 912, 831, 758)),
    `35` = list(0L, c(10000, 9100, 8281, 7536, 6857, 6240, 5679, 5168, 4703, 4279, 3894, 3544, 3225, 2935, 2670,
      2430, 2211, 2012, 1831, 1666, 1516, 1380, 1256, 1143, 1040, 946, 861, 784)),
    `36` = list(0L, c(10000, 9080, 8245, 7486, 6797, 6172, 5604, 5089, 4620, 4195, 3809, 3459, 3141, 2852, 2589,
      2351, 2135, 1938, 1760, 1598, 1451, 1318, 1196, 1086, 986, 896, 813)),
    `37` = list(0L, c(10000, 9060, 8208, 7437, 6738, 6104, 5531, 5011, 4540, 4113, 3726, 3376, 3059, 2771, 2511,
      2275, 2061, 1867, 1692, 1533, 1389, 1258, 1140, 1033, 936, 848)),
    `38` = list(0L, c(10000, 9040, 8172, 7388, 6678, 6037, 5458, 4934, 4460, 4032, 3645, 3295, 2979, 2693, 2434,
      2201, 1989, 1798, 1626, 1470, 1329, 1201, 1086, 981, 887)),
    `39` = list(0L, c(10000, 9020, 8136, 7339, 6620, 5971, 5386, 4858, 4382, 3952, 3565, 3216, 2901, 2616, 2360,
      2129, 1920, 1732, 1562, 1409, 1271, 1146, 1034, 933)),
    `40` = list(0L, c(10000, 9000, 8100, 7290, 6561, 5905, 5314, 4783, 4305, 3874, 3487, 3138, 2824, 2542, 2288,
      2059, 1853, 1668, 1501, 1351, 1216, 1094, 985)),
    `41` = list(0L, c(10000, 8980, 8064, 7242, 6503, 5840, 5244, 4709, 4229, 3797, 3410, 3062, 2750, 2469, 2218,
      1991, 1788, 1606, 1442, 1295, 1163, 1044)),
    `42` = list(0L, c(10000, 8960, 8028, 7193, 6445, 5775, 5174, 4636, 4154, 3722, 3335, 2988, 2677, 2399, 2149,
      1926, 1726, 1546, 1385, 1241, 1112)),
    `43` = list(0L, c(10000, 8940, 7992, 7145, 6388, 5711, 5105, 4564, 4080, 3648, 3261, 2915, 2606, 2330, 2083,
      1862, 1665, 1488, 1331, 1190)),
    `44` = list(0L, c(10000, 8920, 7957, 7097, 6331, 5647, 5037, 4493, 4008, 3575, 3189, 2845, 2537, 2263, 2019,
      1801, 1606, 1433, 1278)),
    `45` = list(0L, c(10000, 8900, 7921, 7050, 6274, 5584, 4970, 4423, 3937, 3504, 3118, 2775, 2470, 2198, 1956,
      1741, 1550, 1379)),
    `46` = list(0L, c(10000, 8880, 7885, 7002, 6218, 5522, 4903, 4354, 3866, 3433, 3049, 2707, 2404, 2135, 1896,
      1683, 1495)),
    `47` = list(0L, c(10000, 8860, 7850, 6955, 6162, 5460, 4837, 4286, 3797, 3364, 2981, 2641, 2340, 2073, 1837,
      1627)),
    `48` = list(0L, c(10000, 8840, 7815, 6908, 6107, 5398, 4772, 4219, 3729, 3297, 2914, 2576, 2277, 2013, 1780)),
    `49` = list(0L, c(10000, 8820, 7779, 6861, 6052, 5338, 4708, 4152, 3662, 3230, 2849, 2513, 2216, 1955)),
    `50` = list(0L, c(10000, 8800, 7744, 6815, 5997, 5277, 4644, 4087, 3596, 3165, 2785, 2451, 2157)),
    `51` = list(0L, c(10000, 8780, 7709, 6768, 5943, 5218, 4581, 4022, 3531, 3101, 2722, 2390)),
    `52` = list(0L, c(10000, 8760, 7674, 6722, 5889, 5158, 4519, 3958, 3468, 3038, 2661)),
    `53` = list(0L, c(10000, 8740, 7639, 6676, 5835, 5100, 4457, 3896, 3405, 2976)),
    `54` = list(0L, c(10000, 8720, 7604, 6631, 5782, 5042, 4396, 3834, 3343)),
    `55` = list(0L, c(10000, 8700, 7569, 6585, 5729, 4984, 4336, 3773)),
    `56` = list(0L, c(10000, 8680, 7534, 6540, 5676, 4927, 4277)),
    `57` = list(0L, c(10000, 8660, 7500, 6495, 5624, 4871)),
    `58` = list(0L, c(10000, 8640, 7465, 6450, 5573)),
    `59` = list(0L, c(10000, 8620, 7430, 6405)),
    `60` = list(0L, c(10000, 8600, 7396)),
    `61` = list(0L, c(10000))
)

# maintien_invalidite_fictif_b5b : data.frame age_min;age_max;anciennete;effectif (734 lignes ;
# age_min, age_max, anciennete entiers, effectif double), ordre de la contrainte 5 ; `borne` : 62
# (loi du § 2.7 bis) ou 60 (variante, cellules des lignes fermées x <= 60 et x + k <= 60).
b5b_maintien_invalidite_fictif <- function(borne = 62L) {
  lignes <- lapply(names(.B5B_EFFECTIFS_MAINTIEN_INVALIDITE), function(nom) {
    l <- .B5B_EFFECTIFS_MAINTIEN_INVALIDITE[[nom]]
    age <- if (nom == "<=30") 30L else as.integer(nom)
    data.frame(age_min = if (nom == "<=30") NA_integer_ else age, age_max = age,
               anciennete = l[[1L]] + seq_along(l[[2L]]) - 1L, effectif = l[[2L]])
  })
  df <- do.call(rbind, lignes)
  if (identical(borne, 60L)) {
    df <- df[is.na(df$age_min) | (df$age_max <= 60L & df$age_max + df$anciennete <= 60L), , drop = FALSE]
  } else if (!identical(borne, 62L)) {
    stop("b5b_maintien_invalidite_fictif() : `borne` vaut 62L ou 60L")
  }
  rownames(df) <- NULL
  df
}

# Fichier canonique du § 2.7 bis (en-tête age_min;age_max;anciennete;effectif, séparateur « ; »,
# NA écrit vide, entiers sans décimale, fins de ligne LF) : octets, pour la somme md5 de contrôle.
b5b_canonique <- function(df) {
  lignes <- c("age_min;age_max;anciennete;effectif",
              sprintf("%s;%d;%d;%.0f", ifelse(is.na(df$age_min), "", df$age_min), df$age_max, df$anciennete,
                      df$effectif))
  charToRaw(paste0(paste(lignes, collapse = "\n"), "\n"))
}

# maintien_invalidite_vraie_v1_08 : data.frame age_min;age_max;anciennete;effectif aux cellules de
# maintien_invalidite_fictif_b5b (734 lignes, ordre de la contrainte 5), effectif l(k) de
# l'ancienneté k (0 à 42), constant en âge (spécification de B5b, § 5.8).
b5b_maintien_invalidite_vraie_v1_08 <- function() {
  l <- c(10000, 9582.39024473514, 9182.22028023951, 8798.76180383763, 8431.31692748419, 8079.21690761947, 7741.8209280672,
         7418.51493375975, 7108.71051316814, 6811.84382740285, 6527.37458403643, 6254.78505378028, 5993.57912822593,
         5743.28141693603, 5503.43638224164, 5273.60751017127, 5053.37651600272, 4842.34258299181, 4640.12163289263,
         4446.34562694148, 4260.66189603248, 4082.73249886563, 3912.23360689932, 3748.8549149877, 3592.29907663055,
         3442.28116280756, 3298.52814341227, 3160.77839034181, 3028.7812013381, 2902.29634371394, 2781.09361713349,
         2664.95243465151, 2553.66142124878, 2447.01802913308, 2344.82816910558, 2246.90585732175, 2153.07287680381,
         2063.15845308887, 1976.99894342216, 1894.43753893002, 1815.32397923031, 1739.51427896103, 1666.87046572936)
  df <- b5b_maintien_invalidite_fictif()
  df$effectif <- l[df$anciennete + 1L]
  df
}
