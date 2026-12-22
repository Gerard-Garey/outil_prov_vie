# Spécification de la branche B5 — arrêt de travail : socle et indemnités journalières en cours (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 10 décembre 2026 (étape 0b-2 de la branche B5 `claude/arret-de-travail`, PR #337 ; périmètre M1178 : #343, #344, #170, #345 ; étape décidée par M1180). Mesures sur `6379588` (`R/`, `inst/` et `tests/` identiques à `47e180c`), R 4.3.3, fonctions de `R/` chargées par `sys.source()` dans un environnement, scripts hors dépôt (§ 13).*
>
> *Statut : **version `1.0.0`, visée par le mainteneur le 10 décembre 2026 (étape 0d-2)** : option (a) de QB5-1 à QB5-16 (QB5-8 : `origine_duree_max` sans défaut, `survenance` dans les plans des couples ; QB5-16 : tableau du § 8 validé comme annonce, valeurs exactes visées au rang 4b). Numéros de décision : `docs/feuille-de-route.md`, § 4.10. Statut initial : projet `0.1.0`, non visé.*
>
> *Renvois : feuille de route, § 1.32 (plan 0a, P1 à P8, alinéa « Rang 0 ») ; recensement visé (`docs/specifications/recensement-methodes-v1-arret-travail.md`, ci-après « recensement ») ; lectures 0r (`docs/recherche/2026-12-10-lectures-regulatory-b5-0r.md`) et R-AT1 à R-AT5 (`docs/recherche/2026-12-10-lectures-regulatory-b5-r-at.md`) ; annotations du 10 décembre 2026 des ADR 0014, 0009, 0007 et 0010 (`efa8f75`), qui fixent les formes et font foi pour elles ; spécification de B4 (§ B.3, B.4, B.10, B.25), de B4b (§ 4) et de B4c (forme). Ce document ne réécrit rien de ces textes. Un renvoi s'écrit « spécification de B5, § n ».*
>
> *Résultats modifiés : aucun (document). Prévu : provisions totales nouvelles de `incapacite` au rang 4b, visa du mainteneur.*
>
> *Annotation du 11 décembre 2026 (version `1.0.8`, validation de fin de branche par `actuary` ; M1206)* : **B5 close sans #345.** Les § 2 à 4 (#343, #344, #170) sont réalisés et validés en fin de branche. Le § 5 (rangs 4a à 4c), le § 7.3, le § 8 et la partie du § 7.2 propre au rang 4b sont **reportés** avec #345 (annotation du § 5). La provision totale nouvelle de `incapacite` annoncée ci-dessus n'est pas produite dans B5.
>
> *Annotation du 11 décembre 2026 (version `1.1.0`, étape 0b de la branche B5a `claude/incapacite-en-cours`, PR #353 ; périmètre M1212 : #348, #350, #351, #345, #352 ; Q-228 (a), M1216)* : **#345 est reprise par B5a**, aux rangs 4a à 4c. Trois corrections la précèdent : rang 1, #348 (fin de la fenêtre de 143-12, § 3.1) ; rang 2, #350 (points 9 et 11 de la liste de reprise, erratum `1.1.0` du § 4.2) ; rang 3, #351 (point 10 et point (ix), annotation `1.1.0` du § 4.5). Le § 5 visé reste la spécification de #345 ; la reprise de ses points 1 à 8 et des critères (i) à (vii) se lit au § 5.10. Le § 8 est remesuré à `a8e1701` (annotation `1.1.0` du § 8). Les points de décision du visa 0d de B5a sont au § 10 bis. Statut : ~~projet `1.1.0`, non visé~~ **version `1.1.0`, visée par le mainteneur le 11 décembre 2026 (étape 0d de B5a)** : option (a) de QB5a-1 à QB5a-11, lettre visée (QB5a-0) ; décisions consignées par `architect` (feuille de route, § 4.11). Mesures : R 4.3.3, package installé par `installer_provie()` (`tests/harnais.R`), appels directs (§ 13, M7 à M12). Résultats modifiés : aucun (document).
>
> *Annotation du 12 décembre 2026 (version `1.1.1`, annotations de fin de branche de B5a par `actuary-approfondi`, versées par la session ; feuille de route, § 1.33, P4, point 4 (a) à (n))* : la lettre `1.1.0` est complétée **sans règle nouvelle hors des décisions du mainteneur** qui la fondent : M1223 (nom `METHODES_ANC_143_12`, § 3.1), M1224 et M1225 (prédicat et appariement de la règle `ij_en_vigueur`, § 4.2), M1226 (#354, § 4.2), M1228 (D03a sous H, § 6 et § 11), M1229 (#355, § 11), M1230 (erratum du § 5.10 (ii)), M1231 (D08 écartée, #357, § 11), M1232 et M1235 (#358, #364 à #366). Elle écrit aussi la lettre du code de la revue finale (`b2d878f`, `1e46e43`, `9f283d7` : § 5.7, § 5.10, § 6), le complément S4 et la portée de `montant_securite_sociale` (§ 5.2, lecture du code), le sens non signé de D08 sous H (§ 6), la lecture de `.pas_fraction()` sous `exact_exact` (§ 5.1, aucun écart), le statut des points du § 9, les limites nouvelles (§ 11) et le jour au point de survie nulle (§ 12). Mesures M13 à M21, à `9f283d7` (§ 13). Résultats modifiés : aucun (document) ; dix-huit couples de référence inchangés à `9f283d7` (M13).
>
> *Annotation du 13 décembre 2026 (version `1.1.2`, validation documentaire de fin de branche de B5a)* : erratum du § 5.2 (« Couverture à l'arrêté ») — la loi n° 89-1009, art. 7, ne fonde la non-lecture de la couverture que pour les contrats collectifs ; pour un contrat `individuel`, jugement d'expert prudent déclaré comme limite. Résultats modifiés : aucun (document).
>
> *Annotation du 16 décembre 2026 (version `1.1.3`, errata de 600-2, #378 ; décisions du mainteneur M1255, M1256, M1257, M1276 ; corrections relevées au § 2.8 de `docs/specifications/b5b-invalidite-v1.md`, visé en 0d de B5b (M1258) ; versées par la session principale, aucun changement de méthode ni de résultat)* : (1) **§ 2.4, première phrase** : après « lecture R-AT2 », ajouter « ; texte en vigueur : art. 61 du règlement ANC n° 2016-12 (M1255) ; borne lue dans le fichier (M1256) ». (2) **§ 2.4, « Effet »** : au lieu de « une rente d'invalidité dont l'`age_fin_service` dépasse l'âge atteint 62 est arrêtée », lire « une rente d'invalidité dont l'`age_fin_service` dépasse la borne B de la loi déclarée est arrêtée », de même qu'une entrée en invalidité à 61 ans au-delà de l'année 0 (spécification de B5b, § 2.6, QR-1). (3) **§ 9, point 5** : au lieu de « ouvert », lire « soldé par le § 2.8 de la spécification de B5b et par la présente annotation » (la lettre « point hors axes » du recensement est corrigée par son annotation du 16 décembre 2026). (4) **§ 10, QB5-7** : la lettre « trois irrégularités de 600-2 (ligne 61, entrée avant 20 ans, jonction des blocs) » décrit le recueil ANC consolidé ; pour le texte en vigueur, lire « ligne 61 réduite à l'année 0, première ligne du second bloc fermée à 20 ans, jonction des blocs », tranchées en B5b (spécification de B5b, § 2.6, QR-1 à QR-3 ; M1258).*
>
> *Annotation du 18 décembre 2026 (version `1.1.4`, report au § 2.5 de l'amendement visé en 0d de B5e ; décision du mainteneur du 18/12/2026, **M1317** ; rédigée par `actuary`, versée par la session ; aucun changement de méthode ni de résultat par la présente annotation)* : le contrôle de cohérence de la loi de passage du § 2.5 est amendé par la spécification de B5e (`docs/specifications/b5e-invalidite-attente-v1.md`, § 3.2 et son annotation `0.1.5` ; QB5e-2 (a), M1292 ; M1301, M1303, M1304 ; #347, réalisé en `feab4a2`) : points hors des axes de la loi de maintien établis par test géométrique, loi épuisée comparée à une sortie nulle, une ligne de points non comparés par cause (cinq causes). La lettre visée du § 2.5 n'est pas réécrite : l'amendement se lit dans l'annotation `1.1.4` placée à la fin du § 2.5, que des renvois signalent dans le paragraphe.

## 0. Objet, sources, mesures

**Objet.** Quatre éléments, dans l'ordre des rangs (M1178) :
- **#343** (rang 1) : formats natifs des lois de l'ANC en import, natures `maintien` et `passage`, conversions, contrôle de cohérence de la loi de passage face à la loi de maintien (M1194) ;
- **#344** (rang 2) : indicateur du plafond d'ANC 143-12 ;
- **#170** (rang 3) : automate des états étendu à l'arrêt de travail, et état non déterminé sous une date tenue pour inconnue ;
- **#345** (rangs 4a à 4c) : noyau (branche `maintien`, axe `anciennete`, pas de la table, règle de présence), puis poste `indemnites_journalieres_en_cours` de la garantie `incapacite` (AT1 du recensement), en comptes sociaux seuls. — *reporté à une branche suivante non désignée (M1206 ; annotation 1.0.8 du § 5)* ; *repris par B5a `claude/incapacite-en-cours`, rangs 4a à 4c, après #348, #350 et #351 (M1212 ; annotation 1.1.0 du § 5).*

**Hors périmètre.** Invalidité en attente, rentes d'invalidité, passage (emploi) : B5b. Maintien de la garantie décès et portabilité : B5c. Tardifs : B5d. Code du second moment (#332) : B5b. Meilleure estimation : B7.

**Mesures** (§ 13 : commandes et sorties).

| N° | Script | Objet |
|---|---|---|
| M1 | `m1_population.R` | les 8 sinistres en incapacité vraie à 2025-12-31 de `v1-modeste-08` (dates, service, montant, dernière période payée, salaire, flux futurs vrais) |
| M2 | `m2_proto.R` | prototype de la valeur des indemnités sous les trois lectures de l'instant et sous deux grilles (mois civil, pas de 30 jours), taux nul |
| M3 | `m3_echus_clos.R` | arrêts sortis au plus tard à l'arrêté avec des indemnités échues non payées (`-08`, deux arrêtés) |
| M4 | `m4_mesures.R` | trois lectures de l'instant sur un pas de 30 jours ; énumération exacte de la règle du simulateur ; plafonds de 143-12 sur les séries fictives des tests |
| M5 | `m5_verite.R`, `m5b.R` | population à 2025-12-31 et 2024-12-31 ; valeur selon la spécification, valeur vraie (pas de 30 jours, sans suite), plan des couples, écart-type de processus |
| M6 | `m6_construite.R` | loi fictive `maintien_fictif_b5` ; valeurs d'ancrage K1 et K3 de la base construite ; valeur de test d'un terme égal à un pas |

> *Annotation du 11 décembre 2026 (version `1.1.0`)* : mesures de l'étape 0b de B5a, faites à `37579e0` (arbre de `a8e1701`) par appels directs aux fonctions du package installé (§ 13) :
>
> | N° | Script | Objet |
> |---|---|---|
> | M7 | `m_couples.R` | quinze couples : méthodes déclarées, entrée `tables$serie_tme` et son décalage, lignes `ANC_143_12`, présence de `serie_tme` dans `fiche$plan` |
> | M8 | `m_d08_anc.R` | plafond de 143-12 sous le décalage 1 et sous la fin « mois civils clos à l'arrêté », sur les trois séries fictives des tests ; refus du décalage 0 par `minimum_r132_3_1()` |
> | M9 | `m_d08b.R` | D08 sur les quinze couples sous la lecture corrigée de #351 (délai non déterminé sur une valeur refusée) |
> | M10 | `m_ij.R` | règle `ij_en_vigueur` sur les quinze couples sous la lecture corrigée de #350 (porteur non déterminé sur une valeur refusée d'un événement apparié) |
> | M11 | `m_s8.R`, `m_k.R` | remesure du § 8 (I1, I2, K1, K3) |
> | M12 | `m_refus.R` | refus du plan pour `decalage_publication_mois` = 0 et pour une entrée inconnue de `tables$serie_tme` |

## 1. Lecture et conventions de la spécification

- **Statuts** (E2.25) : exact, asymptotique, approximation numérique, constat de simulation, jugement d'expert.
- *Vérifié* : mesuré (§ 13) ou lu dans le code ou un texte cité. *Hypothèse* : non mesuré, à mesurer au rang indiqué.
- **Lettre des noms.** Les noms ci-dessous (formats, colonnes, paramètres, codes d'indicateur, valeurs) sont **proposés**. Ils deviennent la lettre au visa 0d-2.
- **Aucune valeur des articles 600-2 à 600-4** n'est citée ni employée (M1181). Les seuls chiffres de loi viennent de la loi vraie fictive de `-08` et des lois fictives du § 7.
- Dates en **fin de journée** (`instant_date = fin_journee`, seule valeur admise).

## 2. #343 — Formats natifs des lois de l'ANC, conversions, contrôle de cohérence (rang 1)

### 2.1 Principe

- Un format par article, **en import seulement** (ADR 0009, points 2 et 4).
- **Disposition publiée** : tableau à double entrée, une ligne par âge, une colonne par ancienneté.
- Lecture telle quelle : aucune conversion de type ; un refus nommé par contrainte violée, à la première ligne fautive (forme de `.controler_lx_age()`).
- Un format décrit une **disposition**, non des valeurs. Une loi d'expérience certifiée de même disposition s'y lit sous le statut `certifiee`, une loi de l'ANC sous `loi_anc`, une loi de test sous `fictive` (`STATUTS_TABLE`, inchangé).

### 2.2 Formats ajoutés à `formats_tables()`

| Format | Nature | Colonnes | Types | Conversion |
|---|---|---|---|---|
| `anc_600_3` | `maintien` | `age;m0;m1;…;m36` (38 colonnes) | `integer` ; 37 × `numeric` | `convertir_maintien` |
| `anc_600_4` | `passage` | `age;m0;m1;…;m35` (37 colonnes) | `integer` ; 36 × `numeric` | `convertir_passage` |
| `anc_600_2` | `maintien` | — | — | reporté : QB5-7 |

**Contraintes de `anc_600_3`** (une par refus, dans cet ordre) :
1. au moins deux lignes ;
2. âge renseigné ;
3. âge ≥ 0 ;
4. âges entiers consécutifs croissants ;
4 bis. première ligne égale à la borne du format (23) — *ajoutée le 10/12/2026, version 1.0.1* ;
5. effectifs finis : aucun vide, le tableau est rectangulaire ;
6. effectifs ≥ 0 ;
7. `m0` > 0 ;
8. effectifs non croissants le long d'une ligne.

L'effectif `m0` = 10 000 **n'est pas exigé** : l'article ne l'énonce pas (0r, (i)), et la conversion ne lit que des rapports.

**Contraintes de `anc_600_4`** :
1. à 4. comme `anc_600_3` ;
4 bis. première ligne égale à la borne du format (20) — *ajoutée le 10/12/2026, version 1.0.1* ;
5. flux finis ;
6. flux ≥ 0 ;
7. somme d'une ligne ≤ 10 000 : une cohorte ne peut produire plus de passages que son effectif originel.

L'effectif originel de **10 000** est une constante du format, lue dans le texte de 600-4 (« rapporté à un effectif originel de 10 000 », 0r, (i), *établi*).

> *Annotation du 10 décembre 2026 (version 1.0.1, décision du mainteneur en session, sur avis d'`actuary`)* : « le fichier porte la borne en première ligne » est une **exigence**, non une description : un fichier dont la première ligne n'est pas la borne du format est refusé (contrainte 4 bis, `format_table_inconnu`), sinon la ligne ouverte attribuerait aux âges manquants des valeurs construites. Une loi certifiée qui commence ailleurs relève d'un autre format ou d'une borne déclarée au plan, hors B5. Précisions de lecture du même avis, sans changement de règle : la somme d'une ligne de 600-4 se compare sans tolérance ; un point hors des axes de la loi de maintien n'est pas comparé par le contrôle du § 2.5 (condition nécessaire évaluée sur l'intersection des domaines) ; `valeur_regle` et le test du § 2.5 emploient une seule expression, L(x,m)·(1 − p(x,m)).

**Première ligne ouverte** (« 23 ans ou moins », « 20 ans ou moins ») : propriété du format. Le fichier porte la borne (23, 20) en première ligne ; la description du format dit qu'elle est ouverte vers le bas. Forme retenue, *règle de la conversion* (ADR 0009, annotation, précision 3, alternative laissée à 0b-2) : l'axe `age` de la représentation commence à **0**, et les âges 0 à borne − 1 portent les valeurs de la première ligne.
- Ce n'est pas une valeur construite : c'est la valeur publiée pour les âges que la ligne publiée couvre.
- `probabilite()` et la classe `table_provie` sont inchangées.
- Un âge inférieur à la borne n'est pas hors des axes : aucune ligne d'indicateur.
- Écart avec la disposition publiée, à dire dans la description du format : le libellé « ou moins » est porté par le format, non par le fichier.

### 2.3 Conversions (résultat exact)

- **`convertir_maintien`** (600-3, puis 600-2 en B5b) :
  - p(x, m) = l(x, m + 1) / l(x, m), m = 0 à 35 : probabilité de rester d'une ancienneté à la suivante ;
  - calculée par `convertir_lx_qx()` appelée ligne par ligne (seule implémentation de q = 1 − l₁/l₀, G1), puis p = 1 − q ;
  - un l(x, m) nul rend `NA` (hors domaine) cette ancienneté et les suivantes de la ligne ;
  - axes `age` (0 à dernier âge) puis `anciennete` (0 à 35), pas `mois`, valeurs en matrice [âge, ancienneté].
- **`convertir_passage`** (600-4) :
  - valeur f(x, m) / 10 000, flux rapporté à l'effectif originel, **non** probabilité conditionnelle par pas ;
  - le rapport à la présence en incapacité est fait par le lecteur (B5b), sous la convention de cohorte (ADR 0009, annotation, précision 2) ;
  - axes `age` (0 à 61), `anciennete` (0 à 35), pas `mois`.
- **`probabilite()`** lit `age;anciennete` comme elle lit `age;generation`, sans changement de code (*hypothèse*, test au rang 1). Points hors des axes : âge au-delà de la dernière ligne, ancienneté ≥ 36. Ils sont traités selon `hors_axes` (#107), jamais extrapolés.
- **`usages_tables.csv`** : forme d'axes `age;anciennete` (grammaire de M1103) ; `resoudre_tables()` reste le seul contrôle d'admission.

### 2.4 Cellule vide d'une table de maintien (QB5-4, recommandé (a))

Une cellule vide d'un tableau publié (600-2, triangulaire au-delà de l'âge atteint 62, lecture R-AT2) se représente par `NA`, soit **hors domaine** : arrêt de l'unité, motif `hors_domaine` (représentation commune, M1027, inchangée). La lettre « hors des axes » du recensement (§ 4.2, § 5.3) est à corriger. *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête, version `1.1.3`)*
- **Motif.** La cellule est vide parce que l'éditeur ne fournit pas la loi au-delà de son domaine de validité, non parce que le point sort d'un axe. Le traiter selon `hors_axes = derniere_valeur` reviendrait à extrapoler par déclaration du plan une cellule située *à l'intérieur* des bornes des axes. Cela demanderait aussi de changer `probabilite()`, accès unique (contrat partagé).
- **Effet** : aucun en B5 (600-2 sans lecteur). En B5b, une rente d'invalidité dont l'`age_fin_service` dépasse l'âge atteint 62 est arrêtée (`hors_domaine`), sauf loi certifiée couvrant ce domaine. `-08` porte `age_fin_service` = 62 : aucun cas. *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête, version `1.1.3`)*

### 2.5 Contrôle de cohérence de la loi de passage (M1194)

- **Fonction** de `tables`, nom proposé `controle_passage_maintien(maintien, passage, usage_maintien, usage_passage, garantie, poste)`. Elle reçoit deux `table_provie` et rend des lignes `COLONNES_INDICATEURS`.
- **Règle.** Pour chaque âge x de **20 à 61** (âges publiés de 600-4, à partir de sa borne ouverte, constante du format lue par `origine$format_natif`) et chaque mois m de 0 à 35, avec L(x, m) = Π_{k<m} p(x, k) (effectif relatif de 600-3 à l'âge x, première ligne ouverte comprise) :
  - violation si f(x, m)/10 000 > L(x, m) · (1 − p(x, m)) + 1e-12 (tolérance absolue sur des probabilités, approximation numérique) ;
  - une cellule hors domaine de l'une ou l'autre table n'est pas comparée ;
  - les âges 62 à 66 de 600-3 ne le sont pas non plus, 600-4 n'y ayant pas de ligne ;
  - c'est une condition **nécessaire** du lien des cohortes, non suffisante. *(amendé le 18/12/2026, spécification de B5e, § 3.2 : voir l'annotation `1.1.4` en fin de paragraphe)*
- **Ligne par (x, m) fautif** : `regle` = `coherence_passage_maintien`, `valeur_regle` = L(x, m) · (1 − p(x, m)) (sortie du mois rapportée à l'effectif originel ; même expression que le test, annotation 1.0.1 du § 2.2 — *coquille corrigée le 10/12/2026, version 1.0.2* : la puce écrivait L(x, m) − L(x, m + 1), égal en exactitude, non en arrondi), `valeur_retenue` = f(x, m)/10 000, `depassement` TRUE, `detail` « usage_maintien=…;identifiant=…;usage_passage=…;identifiant=…;age=x;mois=m ». Signalement, jamais un refus.
- **Ligne des points non comparés** (*ajoutée le 10/12/2026, version 1.0.2, décision du mainteneur en session, Q-219, sur avis d'`actuary`*) : si des âges de la loi de passage dépassent le dernier âge de la loi de maintien, une seule ligne `COLONNES_INDICATEURS`, après les lignes de violation : `regle` = `coherence_passage_maintien_non_comparee`, `valeur_regle` NA, `valeur_retenue` = nombre de points (x, m) non comparés, `depassement` NA, `detail` « usage_maintien=…;identifiant=…;usage_passage=…;identifiant=…;ages=a1-a2 ». Les cellules hors domaine à l'intérieur des axes (§ 2.4) restent non comparées et non signalées : c'est le domaine de validité publié de la loi, non une réduction du contrôle. Un contrôle qui rendrait zéro ligne sur un domaine réduit en silence se lirait comme l'absence de violation sur tout le domaine (`docs/exigences.md` § 2). *(amendé le 18/12/2026, spécification de B5e, § 3.2 : voir l'annotation `1.1.4` en fin de paragraphe)*
- **Lieu d'appel (QB5-6, recommandé (a))** : l'orchestration (`calculer_provisions`), juste après `resoudre_tables()`, pour chaque garantie dont le catalogue lie une transition à un usage de nature `passage`.
  - C'est le seul lieu où les deux tables d'un plan sont connues ; `tables` ne lit pas le catalogue (graphe, point 1).
  - L'appel naît en **B5b**, avec la colonne `usage_part` de `transitions.csv`, puisqu'aucun plan de B5 ne déclare la loi de passage. En B5, la fonction et ses tests seulement.
  - Restitution dans `indicateurs`, `poste` = poste qui lit la loi de passage (dérivation du catalogue).

> *Annotation du 18 décembre 2026 (version `1.1.4`, M1317)* : **amendement du § 2.5 par la spécification de B5e** (§ 3.2, visé le 16/12/2026, QB5e-2 (a), M1292 ; annotation `0.1.5` du 18/12/2026 : moyen du premier point, M1301, M1303, M1304). Réalisé au rang 2 de B5e (`feab4a2`, #347) ; lettre du code : en-tête et corps de `controle_passage_maintien()` (`R/tables.R:1235-1366` à `e395876`, `R/` identique à `5945dfc`). Le texte visé ci-dessus n'est pas réécrit ; là où il diffère, lire :
> - **Points hors des axes de la loi de maintien** (complète la puce « Règle » et étend la puce « Ligne des points non comparés », qui ne visait que les âges au-delà du dernier âge) : un point (x, m) de la grille du contrôle (âges de la borne ouverte du format de la loi de passage à son dernier âge, mois de son axe `anciennete`) est **hors des axes** si x est hors de [min, max] de l'axe `age` de la loi de maintien ou m hors de [min, max] de son axe `anciennete` (**test géométrique des axes**, lecture d'`actuary` du 17/12/2026, non une décision du mainteneur ; spécification de B5e, § 3.2, annotation `0.1.5`) ; il n'est **jamais comparé** et il est **compté**, quelle que soit la cause. Les valeurs restent lues par `probabilite()` sous `refus`, seul accès. Motif du moyen : `probabilite()` classe hors domaine, non hors des axes, un point hors des axes dont la cellule ramenée est NA. Inchangé : les âges de la loi de maintien au-delà du dernier âge de la loi de passage (62 à 66 sous 600-3 et 600-4) ne sont pas lus.
> - **Loi épuisée** (exception à « une cellule hors domaine de l'une ou l'autre table n'est pas comparée », pour la loi de maintien) : un point dans les axes où L(x, m) = 0, c'est-à-dire où un p(x, k), k < m, est nul (même après une transition lue hors domaine), est **comparé à une sortie nulle**, même si p(x, m) est hors domaine par la règle de l'effectif nul (§ 2.3) : violation si f(x, m)/10 000 > 0 + 1e-12, ligne `coherence_passage_maintien` de `valeur_regle` 0. C'est une conséquence exacte des valeurs publiées (une cohorte vide ne produit aucune sortie), non une valeur construite. La loi épuisée l'emporte dès le p nul (**M1303**, Q-249 (a)).
> - **Points non comparés** (au lieu d'« une seule ligne ») : après les lignes de violation, une ligne `coherence_passage_maintien_non_comparee` **par cause non vide**, dans cet ordre :
>   1. âges au-delà du dernier âge de la loi de maintien, `detail` « …;ages=a1-a2 » (ligne de la version `1.0.2`, Q-219, M1201, **inchangée**) ;
>   2. âges avant son premier âge, « …;ages_avant=a1-a2 » ;
>   3. anciennetés hors de son axe `anciennete`, **des deux côtés** de l'axe, « …;anciennetes=m1-m2 » ;
>   4. points (x, m') dans les axes, hors loi épuisée, postérieurs à une transition lue hors domaine (un p(x, k) NA en un point dans les axes, k < m'), soit les points entre la transition et un p nul éventuel, « …;apres_hors_domaine=a1-a2 » (**M1301** ; borne par la loi épuisée, M1303) ;
>   5. points (x, m') dans les axes, hors loi épuisée, dont L est indéterminé parce qu'une ancienneté antérieure (k < m') est hors de l'axe `anciennete`, « …;apres_hors_axes=a1-a2 » (**M1304**, Q-250 (b) ; inatteignable sous `anc_600_3`, dont l'axe couvre toujours 0 à 35).
>
>   `valeur_regle` NA, `depassement` NA, `valeur_retenue` = **nombre exact** de points (x, m) de la cause. Les lignes **ne sont pas additives** : un point hors de deux axes compte dans la ligne de son âge (1 ou 2) et dans la ligne 3 ; un point des causes 4 et 5 compte dans les deux. Les clés de `detail` ne donnent que les extrêmes (âges, ou mois pour la cause 3) : l'intervalle peut recouvrir des points qui n'en sont pas ; seul `valeur_retenue` est exact. Le NA d'un point hors des axes n'ouvre jamais la cause 4.
> - **Inchangé** : une cellule hors domaine **publiée** à l'intérieur des axes de la loi de maintien (cellule vide d'un tableau, § 2.4 ; transition croissante lue hors domaine, spécification de B5e, § 2.3, #355) reste **elle-même** non comparée et non signalée par ce contrôle, hors loi épuisée ; seuls les points qui la suivent sont comptés (cause 4) ; la hausse a sa propre ligne `hausse_loi_maintien` (spécification de B5e, § 2.3). Une cellule hors domaine de la loi de passage n'est ni comparée ni comptée (*lecture du code* : le décompte des causes ne lit pas f). Condition nécessaire du lien des cohortes, non suffisante ; signalement, jamais un refus ; zéro ligne si aucune.
> - **Critères** : le critère 4 du § 2.6 est complété par les critères du rang 2 de B5e (spécification de B5e, § 3.3 : un cas par cause, valeurs en dur, `tests/unitaires/tables.R`). *Constaté* le 18/12/2026 à `5945dfc` (`tests/unitaires/tables.R` seul, sous `tests/harnais.R`, 299 `[OK]`, aucun `[ECHEC]`), dont : axe des anciennetés tronqué à 0:19, `anciennetes=20-35`, 672 points ; loi de maintien commençant à 30, `ages_avant=20-29`, 360 points ; loi aux âges 30 à 50 et anciennetés 0:19, trois lignes dans l'ordre `ages`, `ages_avant`, `anciennetes` (396, 360, 672). Mesure directe d'`actuary` sur `maintien_fictif_b5` et `passage_fictif_b5` : 0 ligne ; hausse posée en (40, 10), une ligne `apres_hors_domaine=40-40` de 25 points (mois 11 à 35) ; la même loi épuisée à 40 dès le mois 30, six violations (40, 30) à (40, 35), `valeur_regle` 0, puis `apres_hors_domaine=40-40` de 19 points (mois 11 à 29, M1303).

### 2.6 Critères (#343)

1. Chaque contrainte de chaque format a son cas de refus, sur loi fictive.
2. Conversions à valeurs en dur sur `maintien_fictif_b5` et `passage_fictif_b5` (§ 7.1) : p(23, 0) = 0,8 ; p(40, 0) = 0,783 ; p(18, m) = p(23, m) (ligne ouverte) ; f(x, m)/10 000.
3. `probabilite()` à deux axes : un âge au-delà de 66 et une ancienneté 36 sont hors des axes, avec ligne `hors_axes_derniere_valeur` sous `derniere_valeur` et `NA` sous `refus`.
4. Contrôle de cohérence : 0 ligne sur `passage_fictif_b5` ; 1 ligne sur sa variante fautive (cellule (40, 10)), valeurs en dur ; une ligne `coherence_passage_maintien_non_comparee` (décompte et plage d'âges en dur) face à une loi de maintien fictive arrêtée avant 61 (*version 1.0.2*).
5. `grep` cité : aucune valeur de l'ANC ; toutes les lois de test au statut `fictive`.
6. Quinze couples `identical()`.

## 3. #344 — Indicateur du plafond d'ANC 143-12 (rang 2)

**Texte** (0r, (ii), rendu contrôlé ; cité par l'ADR 0009, annotation) : « un taux d'actualisation qui ne peut excéder un plafond égal à 75% du taux moyen au cours des vingt-quatre derniers mois des emprunts de l'Etat français, sans que ce plafond ne puisse être supérieur à 4,5%. Dans le cas où le taux moyen […] est négatif, l'entreprise d'assurance retient […] un taux d'actualisation inférieur ou égal à zéro. »

**Fonction** `plafond_anc_143_12(serie, date, decalage)`, à côté de `plafond_a132_1()`. Pour chaque date, M = moyenne arithmétique des **24 derniers mois disponibles** (dernier mois = mois de la date moins `decalage`, `tables$serie_tme$decalage_publication_mois`), par `.fenetre_serie()`, seule fenêtre.

| Cas | Plafond rendu | Branche |
|---|---|---|
| M ≥ 0 | min(4,5 % ; 75 % × M) | `positive` |
| M < 0 | 0 | `negative` |
| un mois manque | `NA` | — |

- La borne 0 de la branche négative est la lecture littérale de « inférieur ou égal à zéro ». **Elle est à confirmer par `regulatory`** au contrôle de conformité de #344 (ADR 0009, annotation).
- La série unique déclarée est assimilée au « taux moyen […] des emprunts de l'Etat français ». C'est une approximation déjà déclarée (A4), et la question reste ouverte à l'ADR 0009.

**Ligne d'indicateur** `ANC_143_12`, une par poste sous l'art. 143-12 (éléments du calcul, 2.) :
- `valeur_regle` = plafond à l'arrêté ;
- `valeur_retenue` = taux retenu du poste ;
- `depassement` = TRUE si le taux retenu dépasse le plafond de plus de 1e-12, FALSE sinon, `NA` si un mois manque ;
- `detail` « date=AAAA-MM-JJ;moyenne_24_mois=…;branche=positive|negative;plafond_4_5=TRUE|FALSE;type_organisme=… », puis « ;mutuelle_ip_par_interpretation » pour une mutuelle ou une institution de prévoyance (143-12 par 111-1 et 330-4, *interprétation* de 0r), « ;serie_incomplete ».

Aucun taux retenu n'est modifié ; un dépassement est signalé, non refusé (M62, E2.9).

> *Annotation du 10 décembre 2026 (version 1.0.3, précisions de lecture sur avis d'`actuary` au rang 2, sans changement de règle)* : `plafond_4_5` vaut TRUE si 75 % × M dépasse 4,5 % de plus de 1e-12 (`.TOLERANCE_INDICATEURS`, approximation numérique ; le plafond lui-même est un `min` sans tolérance) ; M = 0 relève de la branche `positive` (le texte vise un taux moyen « négatif », strictement), plafond 0 ; série incomplète : `detail` porte `branche=NA;plafond_4_5=NA` avant `;serie_incomplete`, et la ligne de `parametres_retenus$plafonds` est gardée avec `valeur` NA (aucune exclusion silencieuse). La ligne de `plafonds` se matérialise au rang 4b (#345), comme le dit l'ADR 0007 (annotation).

> *Annotation du 10 décembre 2026 (version 1.0.4, contrôle de conformité de `regulatory` en aval du rang 2, M1203 ; décisions du mainteneur en session, Q-222 et Q-223)* :
> - **Version du texte** : art. 143-12 (éléments du calcul, 2.) dans sa rédaction issue du règlement ANC 2020-11, art. 2 (exercices ouverts à compter du 1er janvier 2021), non modifiée par les règlements postérieurs lus (2023-05 à 2026-05) ; lue sur le recueil consolidé au 1er janvier 2025 et sur le PDF du règlement 2020-11 (site de l'ANC). Version publiée au JO du 31/12/2020 : **non lue**, à établir avant toute citation « publiée au JO ».
> - **Branche négative : borne 0 confirmée** (« un taux d'actualisation inférieur ou égal à zéro ») ; la lecture cumulative (≤ 75 % × M) est écartée (la seconde phrase serait sans effet ; « en fonction de la situation considérée »). M = 0 relève de la branche ordinaire (« négatif », strict). Dans cette branche, le texte ne parle plus de plafond : la valeur 0 est une borne supérieure du taux.
> - **Mutuelles et institutions de prévoyance (Q-223, appliquer avec la mention)** : l'art. 111-1 les range parmi les « entreprises d'assurance », sujet de l'art. 143-12 (éléments du calcul, 2.) (*établi*) ; le renvoi de la sous-section au 2° de L310-1 du Code des assurances est lu comme désignant la nature du risque, par analogie avec 330-4 (*interprétation* retenue par le mainteneur). La mention `mutuelle_ip_par_interpretation` reste. Le commentaire de `indicateur_anc_143_12()` est à aligner sur cette justification (rang 4b ou passage de fin de branche).
> - **Fin de la fenêtre des 24 mois (Q-222, issue #348 hors B5)** : le texte ne la fixe pas. **Hypothèse déclarée en B5** : la fenêtre finit au mois de l'arrêté moins `tables$serie_tme$decalage_publication_mois` (1 ou 2). L'autre lecture, « mois civils clos à l'arrêté » (décalage 0), n'est pas exprimable ; écart mesuré par `regulatory` sur un exemple fictif : 7,5 points de base sur le plafond, indicateur seul.
> - **Exclusions du dernier alinéa de 143-12, à respecter au rang 4b** : le rattachement de `ANC_143_12` aux postes exclut les contrats d'assurance de groupe souscrits par un établissement de crédit ayant pour objet la garantie du remboursement d'un emprunt, et les risques du 3° du premier alinéa de L310-1.

**Fiche** : une ligne de `parametres_retenus$plafonds` (`regle` `ANC_143_12`, `garantie`, `poste`, `valeur` = plafond), en plus de l'indicateur (ADR 0007, annotation, forme recommandée, confirmée). C'est la première ligne de ce `data.frame` vide depuis B2 ; aucun couple existant n'est touché.

**Valeurs de test mesurées (M4)**, décalage 1 :

| Série | Arrêté | M | Plafond |
|---|---|---|---|
| `tme_fictive_v1_03` | 2025-12-31 | 0,03 | 0,0225 |
| `tme_fictive_v1_03` | 2024-12-31 | 0,03 | 0,0225 |
| `tme_fictive_v1_03` | 2023-06-30 | 0,0191666666666667 | 0,014375 |
| `tme_fictive_b2` | 2025-12-31 | 0,0298333333333333 | 0,022375 |
| `tme_fictive_b2` | 2024-06-30 | `NA` (fenêtre incomplète) | `NA` |
| `tme_fictive_b4` | 2025-12-31 | 0,02 | 0,015 |
| série fictive à 7 % | 2025-12-31 | 0,07 | **0,045** (plafond de 4,5 % atteint) |
| série fictive à −0,4 % | 2025-12-31 | −0,004 | **0** (branche négative) |

**Critères (#344).** Valeurs ci-dessus en dur ; plafond de 4,5 % atteint ; branche négative ; mois manquant → `NA` ; règle de 0r citée ; aucun taux modifié ; quinze couples `identical()`.

### 3.1 Fin de la fenêtre des 24 mois : entrée propre à 143-12 (#348 ; B5a, rang 1 ; Q-228 (a), M1216)

*Ajouté le 11/12/2026, version `1.1.0` (étape 0b de B5a), visé le 11/12/2026 (0d).* Ce paragraphe complète l'annotation `1.0.4` (« Fin de la fenêtre des 24 mois ») sans la réécrire. L'hypothèse déclarée en B5 (décalage de publication) devient l'une des deux valeurs de l'entrée.

**Texte et deux lectures.** L'art. 143-12 (éléments du calcul, 2.) parle des « vingt-quatre derniers mois » sans en fixer la fin (lecture de `regulatory`, annotation `1.0.4`). Deux lectures sont admises : les mois civils clos à l'arrêté ; ou le dernier mois publié, celui de l'arrêté moins le décalage de publication déclaré. Le choix revient au plan, sans valeur par défaut (#348).

**Lettre de l'entrée** (QB5a-1, QB5a-2, QB5a-3) :
- **Nom et lieu** : `tables$serie_tme$fin_fenetre_143_12`, enfant du nœud de l'usage `serie_tme` (`R/plan.R:698`), à côté de `decalage_publication_mois`.
- **Valeurs** (liste fermée, chaîne) :
  - `mois_clos_arrete` : le dernier mois de la fenêtre est le dernier mois civil entièrement écoulé à la fin de la journée de l'arrêté. Si l'arrêté est le dernier jour de son mois, c'est le mois de l'arrêté (au 31/12/2025 : fenêtre de 2024-01 à 2025-12). Sinon, c'est le mois précédent (au 15/12/2025 : fenêtre de 2023-12 à 2025-11). Rang du dernier mois : `.rang_date(date + 1L) - 1L` (*exact*, la date valant la fin de sa journée, § 1).
  - `decalage_publication` : dernier mois = mois de l'arrêté moins `decalage_publication_mois` (1 ou 2). C'est la règle de B5, à l'identique.
- **Sans valeur par défaut**. L'arrêté peut être un jour quelconque : aucune contrainte de fin de mois n'existe dans `plan`, d'où la règle écrite pour un arrêté en cours de mois.
- **Obligation** : l'entrée est exigée quand `comptes_sociaux` est au référentiel **et** que le plan déclare au moins une méthode de la liste `.METHODES_ANC_143_12`. Ce sont les méthodes dont les postes restituent la ligne `ANC_143_12`. Au rang 1, la liste vaut `"vap_indemnites_journalieres"` ; B5b la complète.
  - La liste est **unique**. Elle est lue par le validateur de `tables` (exigence de l'entrée et de `tables$serie_tme` sous la méthode, § 5.4) et par la restitution de la ligne au rang 4b.
  - Précédent : `.METHODES_PROSPECTIVES`, qui exige `mortalite_tarif` (`R/plan.R:686-687`).
  - L'exigence ne dépend pas des données : les exclusions du dernier alinéa de 143-12 portent sur les contrats, non sur le plan (§ 5.10, point 3).
  - Absente sous l'obligation : refus `plan_incomplet` sur le chemin.
- **Hors de ce cas** (QB5a-2, recommandé (a)) : l'entrée est **admise et canonisée**, non lue. C'est la règle d'exigence de B2, § 2.3 (« connue du schéma mais non lue par le périmètre : admise et canonisée », en-tête de `R/plan.R`).
- **`decalage_publication_mois` garde son domaine (1 ou 2)** pour A132-1 et R132-3-1 : `.v_entier(1L, 2L)` au plan, `.controler_decalage()` dans `tables`. Un 0 y ferait entrer un mois non publié à la date d'un tarif ou au 1er novembre (#348). Il reste exigé dès que `serie_tme` est déclarée. Sous `mois_clos_arrete`, `plafond_anc_143_12()` le contrôle sans le lire.
  - *Mesuré* (M12) : le plan de C1 avec `decalage_publication_mois` = 0 est refusé : « plan : tables$serie_tme$decalage_publication_mois : entier hors du domaine [1 ; 2] ».
  - *Mesuré* (M8) : `minimum_r132_3_1(serie, 2025, 0)` est refusé.
- **Fonctions** :
  - `plafond_anc_143_12(serie, date, decalage, fin_fenetre)` et `indicateur_anc_143_12(serie, date, decalage, fin_fenetre, taux_retenu, poste, garantie, type_organisme)` reçoivent `fin_fenetre`, sans défaut, contrôlé dans la liste fermée.
  - `.fenetre_serie()` reste la seule fenêtre.
  - Le `detail` de la ligne `ANC_143_12` (lettre visée du § 3) **ne change pas**.
- **Consignation** : l'entrée fait partie du plan canonique, que la fiche de calcul porte (`fiche$plan`). *Mesuré* (M7) : `fiche$plan$tables$serie_tme` est présente dans la fiche des quinze couples. Aucune colonne ni aucun champ nouveau.
- **ADR 0007** : annotation d'`architect` après 0d (plan de B5a, P2, point 4).

**Effet attendu sur les quinze couples : `identical()`**, sous QB5a-2 (a) comme sous (b).
- *Mesuré* (M7) : aucun des quinze plans ne déclare `vap_indemnites_journalieres`. Leurs méthodes sont celles des garanties `deces`, `rente_conjoint` et `rente_education`, et la méthode est absente de `METHODES_CATALOGUE`.
- Tous déclarent `serie_tme` avec le décalage 1, et aucun ne restitue de ligne `ANC_143_12` (0 ligne chacun).
- *Mesuré* (M12) : aujourd'hui, l'entrée est inconnue du schéma (refus « entrée inconnue du schéma ») ; aucun plan de référence ne peut donc la porter.
- Le plan canonique de chaque couple est inchangé. *Hypothèse* fondée sur ces mesures ; le constat est fait au rang 1 par les batteries.

**Tableau avant / après de l'indicateur, sur cas de test** (M8 ; `decalage_publication` avec décalage 1, puis `mois_clos_arrete`) :

| Série | Arrêté | Plafond avant | Plafond après | Écart |
|---|---|---|---|---|
| `tme_fictive_v1_03` | 2025-12-31 | 0,0225 | 0,0225 | 0 |
| `tme_fictive_v1_03` | 2024-12-31 | 0,0225 | 0,0225 | 0 |
| `tme_fictive_v1_03` | 2023-06-30 | 0,014375 (M = 0,0191666666666667) | 0,015 (M = 0,02) | +6,25 pb |
| `tme_fictive_v1_03` | 2024-06-30 | 0,021875 | 0,0225 | +6,25 pb |
| `tme_fictive_v1_03` | 2025-12-15 | 0,0225 | 0,0225 | 0 (même dernier mois : novembre) |
| `tme_fictive_b2` | 2025-12-31 | 0,022375 | 0,022375 | 0 |
| `tme_fictive_b2` | 2024-12-31 | `NA` (`serie_incomplete`) | 0,0225625 | fenêtre devenue complète |
| `tme_fictive_b4` | 2025-12-31, 2024-12-31, 2023-06-30, 2024-06-30 | 0,015 | 0,015 | 0 |

- Chaque écart s'explique par le décalage d'un mois de la fenêtre.
- Aucun verdict d'un couple existant ne change (aucune ligne `ANC_143_12` dans les quinze couples, M7) : **visa d'`actuary`**, celui du mainteneur n'étant pas requis.
- Pour les couples nouveaux, le plafond est le même sous les deux valeurs : 0,0225 pour `tme_fictive_v1_03` (I1, I2) et 0,015 pour `tme_fictive_b4` (I3).

**Critères du rang 1 (#348)** :
1. Fenêtre `mois_clos_arrete` au 31/12/2025 : de 2024-01 à 2025-12. Le test emploie une série fictive à valeurs distinctes par mois, et la moyenne attendue est écrite en dur.
2. `decalage_publication` avec décalage 1 : valeurs du tableau du § 3, en dur, inchangées.
3. Arrêté en cours de mois (15/12/2025) sous `mois_clos_arrete` : dernier mois novembre 2025.
4. Refus du 0 pour A132-1 et R132-3-1 : plan refusé (`plan_invalide`, message de M12) ; `plafond_a132_1()` et `minimum_r132_3_1()` refusés pour un décalage 0.
5. **Obligation avant le rang 4b**, par appel direct au validateur de section `.v_tables(catalogue, garanties, referentiels, methodes)`, `methodes` nommant `vap_indemnites_journalieres` (la signature lit `methodes` tel quel) :
   - entrée absente : `plan_incomplet` sur `tables$serie_tme$fin_fenetre_143_12` ;
   - entrée présente : canonisée ;
   - sans la méthode : entrée absente admise ; entrée présente admise et canonisée (QB5a-2 (a)) ;
   - valeur hors liste : `plan_invalide`.
   Au rang 4b, un test vérifie que chaque élément de `.METHODES_ANC_143_12` est dans `METHODES_CATALOGUE`.
6. Fiche : l'entrée est relue identique par `lire_fiche(ecrire_fiche())`, et un rejeu donne le même objet.
7. Aucun taux retenu n'est modifié (E2.9) ; quinze couples `identical()` ; contrôle de conformité de `regulatory` en aval (fenêtre).

> *Annotation du 12 décembre 2026 (version `1.1.1`, M1223)* : la liste des méthodes de 143-12 s'appelle **`METHODES_ANC_143_12`**, sans point, et elle est définie dans `R/garanties.R` (l. 55 à `9f283d7`), à côté de `METHODES_CATALOGUE` ; la liste des valeurs de l'entrée est **`FINS_FENETRE_143_12`**, sans point (`R/tables.R:65`). Là où la lettre `1.1.0` écrit `.METHODES_ANC_143_12` (§ 3.1, puce « Obligation » et critère 5 ; § 5.10, point 3 ; § 10 bis, QB5a-3 ; § 12), lire `METHODES_ANC_143_12`. Motif : la règle 6 de `tests/controles/graphe_modules.R` refuse un identifiant à point lu hors de son fichier (lecteurs : `plan` au rang 1, la restitution de la ligne `ANC_143_12` par `engagement` au rang 4b). Le fond ne change pas : liste unique, même valeur (`"vap_indemnites_journalieres"`), mêmes lecteurs. Le test d'inclusion dans `METHODES_CATALOGUE` (critère 5) est fait au rang 4b (`f8ae1bc`, *rapporté* par son message).

## 4. #170 — Automate de l'arrêt de travail (rang 3)

### 4.1 Interface

`etats_a_date(vue, garanties, famille)` garde sa signature et ses colonnes `.COLONNES_ETATS` (ADR 0010, annotation, point 14).
- `.GARANTIES_ETATS` reçoit `incapacite` (et `invalidite`, même automate, sans lecteur avant B5b : *option de forme* laissée à `coder`, l'automate étant le même).
- Les types d'événement lus sont **une seule liste par famille de garanties**, lue par `etats_a_date()` et par le prédicat « état non déterminé » d'`engagement` (`.lectures_dossiers()`), sans seconde implémentation (commentaire du 24/11/2026 sur #170).
- Pour `deces`, la liste et le comportement sont inchangés (`TYPES_AUTOMATE`), ce qui protège les dix couples du décès.

### 4.2 Automate du sinistre d'arrêt de travail

Événements de **niveau sinistre** du sinistre du dossier : types 1 à 6 de `types_evenements.csv`, retenus, non exclus pour la famille, d'effet au plus l'arrêté. Ils sont triés selon `.dernier_evenement()` : date d'effet, ordre du type, date de saisie, identifiant.

| Événement | Depuis | Vers | `date_entree_etat` | `categorie_invalidite` |
|---|---|---|---|---|
| `entree_incapacite` | départ | `incapacite` | `sinistres.date_survenance` | NA |
| `entree_invalidite` | départ | `invalidite` | `date_survenance` | celle de l'événement |
| `passage_invalidite` | `incapacite` | `invalidite` | date d'effet | celle de l'événement |
| `changement_categorie` | `invalidite` | `invalidite` | inchangée (l'ancienneté continue) | nouvelle |
| `sortie` | `incapacite`, `invalidite` | `clos` (`reprise_travail`, `fin_droits`, `sans_suite`, `refus`), `deces` (`deces` ; état existant réemployé, recensement § 12), `retraite` (`retraite`) | date d'effet | NA |
| `rechute` | `clos` par `reprise_travail` | état antérieur à la sortie | celle de l'état antérieur (**survenance d'origine** pour l'incapacité, interruption comprise : QB5-12) | celle de l'état antérieur |

- **Rechute hors délai.** Une rechute dont l'écart à la sortie n'est pas **strictement inférieur** à `delai_rechute_jours` (même prédicat que D08, délai strict, une seule implémentation) rend quand même l'état antérieur : la gestion l'a qualifiée de rechute. Elle porte une ligne d'indicateur `rechute_hors_delai` sur le dossier.
- **Suite impossible.** L'événement est sans effet sur l'état. Le sinistre est exclu de la famille `engagement` par D12 (**X**), l'appelant filtre les exclus.
- **Montant en vigueur** (`montant_en_vigueur`) d'un dossier `incapacite` : la règle de la composante `ij_en_vigueur` de l'enjeu (`COMPOSANTES_ENJEU`, seule règle). Dernier `ouverture_service` ou `modification_montant` du dossier, si, parmi ses événements de service et d'extinction (`fin_service` du dossier, `sortie` du sinistre) d'effet au plus l'arrêté, le dernier est un service. Sans valeur sinon.
- **Colonnes de l'automate.** `.COLONNES_AUTOMATE_EVENEMENTS` reçoit `id_sinistre`, `categorie_invalidite`, `motif`. Le motif de la sortie décide de l'état d'arrivée et de la validité d'une rechute.

> *Erratum du 11 décembre 2026 (version `1.0.8`, revue finale et validation de fin de branche, sur avis d'`actuary` ; liste de reprise de #345, feuille de route, § 2, points 4 et 9)* :
> - **Rechute hors délai.** La puce « Elle porte une ligne d'indicateur `rechute_hors_delai` sur le dossier » se lit ainsi : `etats_a_date()` restitue l'attribut `rechutes_hors_delai` (`id_dossier`, `id_sinistre`, `id_evenement`, `ecart_jours`, `delai_rechute_jours`), et la ligne d'indicateur est construite par le lecteur au rang 4b. Un délai non déterminé ne donne aucune ligne (critère (ii) du § 5.9) ; un délai refusé rend l'indicateur non déterminé (point 10 de la liste).
> - **Montant en vigueur.** Les événements lus sont ceux de la vue, non exclus pour la famille, d'effet au plus l'arrêté (lettre du code). **Valeur refusée** (critère bloquant du rang 4b) : une valeur refusée de portée ligne d'une colonne lue par la règle `ij_en_vigueur`, sur un événement retenu par ses paires (`ouverture_service`, `modification_montant`, `fin_service` du dossier ; `sortie` du sinistre), le montant d'abord, rend le montant en vigueur non déterminé. Il n'est jamais lu brut. L'unité lectrice est non déterminée, puis arrêtée (`parametre_non_determine`), par un seul prédicat posé sur ces paires.
> - **Colonnes de l'automate (complète l'erratum 1.0.6).** `.COLONNES_AUTOMATE_EVENEMENTS_ARRET` se limite aux colonnes que lit l'automate du sinistre : `id_evenement`, `id_sinistre`, `type_evenement`, `date_effet`, `date_saisie`, `motif`, `categorie_invalidite`. `id_dossier` et `montant` en sortent ; le montant relève du prédicat ci-dessus. À `f4f02c2`, la constante porte encore ces deux colonnes (`R/engagement.R:1041`) : correction au rang 4b, sur du code sans lecteur.
>
> *Erratum du 11 décembre 2026 (version `1.1.0`, étape 0b de B5a ; #350, liste de reprise, points 9 et 11)* :
> - **Rang.** Les corrections annoncées « au rang 4b » par l'erratum `1.0.8` (valeur refusée de la règle `ij_en_vigueur`, colonnes de l'automate) se font au **rang 2 de B5a** (#350), avant le poste. Elles restent un critère bloquant du rang 4b.
> - **Code « sans lecteur » : inexact pour la règle `ij_en_vigueur`.** L'automate de l'arrêt de travail n'a pas de lecteur (aucune garantie de l'arrêt de travail au catalogue). En revanche, `.ij_en_vigueur()` est aussi appelée par `.composantes_dossiers()`, au calcul de la composante `ij_en_vigueur` de l'enjeu (`R/donnees.R:13327-13334`). *Mesuré* (M10) : 2 appels sur J3, J4, V2 et R2, aucun sur les onze autres couples.
> - **Événements appariés et colonnes lues par la règle** (lettre ; liste fermée, une constante unique) :
>   - les paires sont celles de `.paires_ij()` : `ouverture_service`, `modification_montant` et `fin_service` du dossier, rattachés par `id_dossier` ; `sortie` du sinistre, rattachée par `id_sinistre`. La `sortie` en fait partie : le point 9 de la liste de reprise l'omettait, l'erratum `1.0.8` la nommait, et c'est l'erratum qui fait foi ;
>   - colonnes lues sur tout événement apparié : `id_evenement`, `type_evenement`, `date_effet`, `date_saisie` (ordre de `.dernier_evenement()`), et sa clé de rattachement (`id_dossier`, ou `id_sinistre` pour `sortie`) ;
>   - **`montant`, sur `ouverture_service` et `modification_montant` seulement** : le montant d'un `fin_service` ou d'une `sortie` n'est pas lu, et sa valeur refusée est sans effet.
> - **Prédicat unique** (nom proposé `ij_non_determine_vue(vue, paires, n)`, fonction de `donnees`) : un porteur est non déterminé si un de ses événements appariés porte une valeur refusée de portée ligne (`lignes_refus_ligne_vue()`) sur une colonne lue. C'est une **approximation par excès** (QB5a-6) : un refus qui ne pourrait pas changer le dernier événement compte quand même. Précédent : D08, E-15 (e) (« approximation par excès admise, jamais par défaut »). Ce prédicat a trois lecteurs, sans seconde implémentation :
>   - `.ij_en_vigueur()` rend `NA` pour ce porteur et ne lit plus le montant brut (`.valeurs()`, `R/donnees.R:861`) ;
>   - le prédicat `nd[arret]` de `.lectures_dossiers()` (`R/engagement.R:1151`) le reçoit : l'unité est non déterminée, puis arrêtée au rang 4b (`parametre_non_determine`) ;
>   - `.composantes_dossiers()` porte le porteur en `indetermine$ij_en_vigueur`, et non en valeur `NA` (QB5a-5 (a)).
> - **Effet sur les quinze couples : `identical()`** (*mesuré*, M10) : la règle corrigée (montant masqué pour tout porteur dont un événement apparié porte une valeur refusée sur une colonne lue) rend un objet identique sur les quinze couples, l'empreinte du code exceptée. Aucun porteur n'a d'événement apparié refusé.
> - **Colonnes de l'automate** : `.COLONNES_AUTOMATE_EVENEMENTS_ARRET` = `id_evenement`, `id_sinistre`, `type_evenement`, `date_effet`, `date_saisie`, `motif`, `categorie_invalidite` (sept colonnes, constante écrite en extension). À `a8e1701`, elle vaut encore `.COLONNES_AUTOMATE_EVENEMENTS` plus deux colonnes (`R/engagement.R:1041`), donc neuf, dont `id_dossier` et `montant` (*lu*). Le prédicat `ev_nd_a` de `.lectures_dossiers()` ne change pas autrement.
> - **`date_entree_etat` NA sous un état déterminé (point 11).**
>   - La survenance lue par `.automate_arret()` (l. 748, reprise l. 782 et 786) est tenue pour **inconnue** si elle est absente, si elle porte une valeur refusée de portée ligne (`lignes_refus_ligne_vue(vue, "sinistres", "date_survenance")`), ou si la ligne du sinistre est hors de la vue. L'état reste celui que rend l'automate (entrée datée : l'état est connu), et `date_entree_etat` vaut `NA`.
>   - Le prédicat `nd[arret]` est étendu à `!is.na(etat) & is.na(date_entree_etat)` : ancienneté inconnue, unité non déterminée, arrêt `parametre_non_determine` au rang 4b. Sous un état `clos`, `deces` ou `retraite`, `date_entree_etat` est la date d'effet d'une sortie de date connue. Le cas ne touche donc que `incapacite` et une `invalidite` d'entrée directe.
>   - *Non mesuré* : à la lecture de `.valeurs_vue()` (`R/donnees.R:5018-5037`), seules les lignes non retenues et les dates D02a sous `H` sont masquées. Une survenance refusée d'une ligne retenue serait donc lue brute aujourd'hui. `coder` le mesure par le test de survenance refusée (critère 4 du § 4.5, annotation `1.1.0`).

> *Annotation du 12 décembre 2026 (version `1.1.1`, M1224 à M1226)* :
> - **Prédicat unique (M1224).** Le nom proposé `ij_non_determine_vue(vue, paires, n)` (erratum `1.1.0`, puce « Prédicat unique ») se lit ainsi :
>   - **`.ij_non_determine(ctx, paires, n)`** est la seule implémentation (`R/donnees.R:964` à `9f283d7`). Elle porte sur les paires de `.paires_ij()` (`:922`) et sur la liste fermée **`.COLONNES_REGLE_IJ`** (`:951`) ;
>   - l'enveloppe **`ij_non_determine_vue(vue, famille, id_dossier, id_sinistre)`**, sans point (`:982`), est lue par `engagement` : `.lectures_dossiers()` (`R/engagement.R:1315`) et `.engagement_indemnites()` (`:3958`) ;
>   - `.ij_en_vigueur()` (`R/donnees.R:1003`) et `.composantes_dossiers()` (`:13731`), qui n'ont pas de vue, appellent le prédicat directement.
>   Le fond ne change pas : un prédicat, trois lecteurs.
> - **Événement de type refusé (M1225) : extension de la lettre « paires de `.paires_ij()` ».** Un événement dont le `type_evenement` porte une valeur refusée de portée ligne est apparié **par les deux clés** : par `id_dossier` comme un événement de service, et par `id_sinistre` comme une `sortie`. C'est la lecture de Kleene : son type peut être l'un ou l'autre. Il vaut pour **toutes les colonnes lues** de `.COLONNES_REGLE_IJ`, montant compris. La règle d'appariement est écrite à deux endroits, `.paires_ij_vue()` (`R/donnees.R:936`) et le rattachement de l'enjeu (`:13710`) : #362.
> - **Précision de #354 (M1226).** Le « sans effet » du montant d'un `fin_service` ou d'une `sortie` (puce « Événements appariés et colonnes lues », troisième tiret) vaut pour la **règle** `ij_en_vigueur` : montant en vigueur, prédicat, unité lectrice. Il ne vaut **pas encore pour l'enjeu publié** du bilan. `.rattacher_composante()` rattache un refus à une composante par type d'événement, et non par paire (type, colonne) : la composante `ij_en_vigueur` de l'enjeu vaut `NA` sur un tel refus (sonde d'`audit` du rang 2, cas EV9m, *rapporté* par #354). Correction : #354, hors de B5a ; aucune provision ni aucun verdict n'en dépend.
> - **Survenance refusée** (puce « `date_entree_etat` NA », *non mesuré* en `1.1.0`). La session l'a mesuré au rang 2 : `.valeurs_vue()` ne masquait pas une survenance refusée d'une ligne retenue (feuille de route, § 1.33, case du rang 2, *rapporté*). `.automate_arret()` la masque depuis `12dbff6` (`lignes_refus_ligne_vue()`, *lu*). La même règle s'étend en `b2d878f` à la chaîne de D08 et au décès connu (§ 5.7, annotation `1.1.1`).

### 4.3 Date tenue pour inconnue (critère d'origine de #170)

Un événement d'état (types 1 à 6) **de date d'effet tenue pour inconnue** (`dates_inconnues_vue()`, D02a sous `H`) rend l'état **non déterminé** (`etat` NA), jamais un état calculé sans lui ni avec une date substituée.
- C'est vrai aussi de l'événement d'entrée daté autrement que la survenance (R12), lettre du critère de #170 (QB5-13, recommandé (a)).
- L'unité lectrice est arrêtée, motif `parametre_non_determine`.
- Sous `conserver` (contre-témoin), l'événement est lu à sa date et l'état est calculé.
- Les plans de référence déclarent D02a `conserver` pour la famille `engagement` (`tests/jeux_v1.R:185`, *vérifié* par `grep`) : aucun couple existant ne passe par `H` (*hypothèse* d'invariance, mesurée au rang 3).

### 4.4 Second critère de #170 (QB5-11, recommandé (a))

Le commentaire du 27/11/2026 ajoute un critère que le commentaire d'objet élargi du 10/12/2026 ne reprend pas. Un événement de service de date tenue pour inconnue sous `H` est traité comme **facultatif de date inconnue** dans `.service_k3()` (D07a, D07b, D07c rentes, D10f), avec l'erratum de la liste fermée d'E-15 (b), test sous `H` et contre-témoin sous `conserver`.
- (a) **Dans le rang 3** : #170 ne se ferme qu'avec tous ses critères. Effet attendu nul sur les quinze couples (D02a `conserver`) et sur le bilan `--complet` (*hypothèse*).
- (b) Une issue sœur, #170 se fermant sur les deux autres critères (création sur accord).

> *Annotation du 10 décembre 2026 (version 1.0.5, sur mesure de `coder-approfondi` et avis d'`actuary` au rang 3)* : **situation inatteignable, mesurée.** D02a ne rejette sur `evenements` que les dates de `entree_incapacite` et `entree_invalidite` (R12) et de `mise_a_jour` (R13), qui ne sont pas des types porteurs ; et `.service_k3()` est calculé par les règles V sur les dates brutes, avant `.appliquer_d02a()` (spécification `donnees` v1.9, § 9.4). La prémisse du commentaire du 27/11 (« l'événement y devient absent ») ne se réalise pas. Ni valeur « facultatif de date inconnue », ni erratum d'E-15 (b). Le critère est fermé par deux tests de garde : les types visés par le verdict D02a sur `evenements` sont lus dans une constante unique, que lisent le verdict et le test (aucun type porteur) ; `service3_dossiers` et `service3_rentes` sont identiques sous `H` et sous `conserver`. Aucun résultat ne change ; M1196 est ainsi exécutée.

### 4.5 Critères (#170)

1. Base construite (§ 7.2) : chacun des six types d'événement, rechute dans le délai (K6), rechute hors délai (K15), suite impossible (K14), entrée directe en invalidité (K13).
2. R12 sous `H` → état NA et unité arrêtée ; sous `conserver` → état calculé (K12).
3. Le critère `.service_k3()` si QB5-11 (a).
4. Le dossier `deces` : sortie d'`etats_a_date()` `identical()` à celle de `6379588` sur les bases de référence.
5. Quinze couples `identical()` ; invariance du bilan `--complet` au statut 0.

> *Annotation du 10 décembre 2026 (version 1.0.5)* : le critère 3 se lit selon l'annotation du § 4.4 (deux tests de garde). Le critère 2 est coupé en deux : au rang 3, état NA et unité non déterminée dans `.lectures_dossiers()` ; au rang 4b, arrêt `parametre_non_determine` de l'unité de K12 (§ 5.9). Ajouts au rang 3 :
> 6. **Une seule implémentation des transitions** : `.automate_arret()` prend l'état d'arrivée de `.pas_d12()` (ou d'une aide commune), par une table unique de correspondance entre la classe du dictionnaire (`types_evenements.csv`, `etat_vers`) et l'état du catalogue (`eteint` → `deces`, `clos:*` → `clos`, `retraite:*` → `retraite`), avec un test de concordance au dictionnaire ; il n'y ajoute que les dates, la catégorie et le délai.
> 7. **Une seule recherche du délai de rechute** : aide commune lue par D08 et par l'automate (la différence de lecture, vue ou brute, est supprimée ou documentée).
> 8. **Attribut `etats_non_determines`** d'`etats_a_date()` (`id_dossier`, `id_sinistre`, `cause`), `cause` ∈ {`sortie_sans_motif`, `rechute_apres_sortie_sans_motif`, `date_inconnue`, `sans_entree`}, construit comme `rechutes_hors_delai`. Traitements : `sortie_sans_motif` → hors population (D05, § 6) ; les trois autres → arrêt `parametre_non_determine` au rang 4b. **`sans_entree`** (dossier de l'arrêt de travail dont le sinistre n'a aucun événement d'entrée, cas non prévu jusqu'ici) : arrêt `parametre_non_determine`, signalé — *jugement d'expert* prudent, ni exclusion silencieuse ni état supposé ; option écartée : supposer `incapacite` à la survenance. Aucun couple existant n'est touché.
> Pour un dossier de l'arrêt de travail, `etat_dossier`, `date_etat_dossier` et `motif_cloture` valent NA au sens « sans objet », et l'en-tête d'`etats_a_date()` le dit.

> *Annotation du 11 décembre 2026 (version 1.0.6, audit léger du rang 3)* :
> - **Colonnes de l'automate (erratum du § 4.2)** : `id_sinistre`, `categorie_invalidite` et `motif` vont à une constante distincte, `.COLONNES_AUTOMATE_EVENEMENTS_ARRET`, et non à `.COLONNES_AUTOMATE_EVENEMENTS` : sinon un dossier décès dont un événement porte un `id_sinistre` refusé deviendrait non déterminé, contre l'invariance du décès (§ 4.1, critère 4). Le § 4.1 l'emporte.
> - **Rechute hors délai et état final inconnu** : aucune ligne `rechute_hors_delai` quand l'état final du dossier est NA (quelle qu'en soit la cause) ; l'unité est de toute façon arrêtée ou hors population (critère 8).
> - **Points renvoyés au rang 4b** (ajoutés aux critères du § 5.9) : (v) une survenance tenue pour inconnue sous `H` donne un état déterminé et `date_entree_etat` NA (même comportement que le décès en B2) : le lecteur arrête l'unité (`parametre_non_determine`, ancienneté inconnue) ; (vi) délai de rechute absent ou multiple : l'arrêt du critère (ii) en est la trace ; (vii) la nature du sinistre d'un dossier `incapacite` ou `invalidite` relève de D10a (garantie incompatible), règle existante, sans contrôle nouveau dans l'automate.
> - *Ajout du 11/12/2026 (version 1.0.7, reprise du rang 3)* — questions de `coder-approfondi` renvoyées à `actuary` au rang 4b ou en fin de branche, sans effet sur les couples : (viii) une rechute après une sortie sans motif conduit D12 à exclure le sinistre pour `engagement`, et le dossier porte alors la cause `sans_entree` (la cause `rechute_apres_sortie_sans_motif` n'apparaît que pour `triangle`) ; (ix) la recherche unique du délai de rechute (`.delai_rechute()`) reprend la lecture de D08 (code de la garantie souscrite lu brut) ; elle ne diffère de la lecture par la vue que si un dossier retenu porte une garantie souscrite non retenue (aucun cas dans les mesures) ; (x) un sinistre non apparié prend la cause `sans_entree`.
>
> *Annotation du 11 décembre 2026 (version `1.0.8`, validation de fin de branche par `actuary`)* :
> - **(viii) soldé.** Mesure à `f4f02c2` sur `construite-arret-01` (sortie EV24 de K15 sans motif) : pour `engagement`, sous D12 `X`, DI15 est exclu pour la famille et porte la cause `sans_entree`, ses événements étant exclus avec le sinistre ; pour `triangle`, il porte `rechute_apres_sortie_sans_motif`. Même constat sur `v1-modeste-08` au 31/12/2024 (DO0086, SI0181 : entrée saisie le 2025-01-03, après l'arrêté, sortie `sans_suite` visible ; exclu pour `engagement`). **Lecture retenue** : la cause se lit sur les seuls événements non exclus ; celle d'un dossier exclu n'est pas lue, l'appelant filtrant les exclus. Aucun effet sur une unité. Le lecteur du rang 4b ne traite `etats_non_determines` que pour les dossiers non exclus, et lit l'attribut avant tout filtre (critère (iii)).
> - **(x) soldé.** Un sinistre non apparié prend la cause `sans_entree`, écrite dans la documentation (états des dossiers) ; son traitement (arrêt `parametre_non_determine`) relève du rang 4b (critère 8).
> - **(ix) reporté** avec #345 (liste de reprise, point 10) : la lecture partagée de `.delai_rechute()` (D08, règle active) ne change pas, ou alors avec un tableau avant / après.
> - **Effet mesuré du jugement d'expert du critère 8** : aucun dossier non exclu pour `engagement` ne porte `sans_entree` sur `v1-modeste-08`, au 31/12/2025 comme au 31/12/2024. À remesurer au rang 4b sous les plans de I1 et I2.
> - Tests de `tests/unitaires/base_construite_arret.R` à `f9716ee` : 25 OK, 0 ECHEC (exécution isolée). La seconde moitié du critère 2 et les critères (i) à (vii) et (ix) suivent le § 5.
>
> *Annotation du 11 décembre 2026 (version `1.1.0`, étape 0b de B5a ; #350, #351)* :
> - **Critères du rang 2 (#350)** :
>   1. un test par colonne lue par la règle `ij_en_vigueur`, chacune en valeur refusée (le montant d'abord), sur un événement apparié : montant en vigueur `NA`, unité non déterminée dans `.lectures_dossiers()` ;
>   2. un montant refusé sur un `fin_service` ou une `sortie` est sans effet ;
>   3. `grep` cité : une seule implémentation du prédicat, lue par ses trois lecteurs ;
>   4. **survenance refusée** : état déterminé, `date_entree_etat` NA, unité non déterminée (points (v) et (x)) ;
>   5. `.COLONNES_AUTOMATE_EVENEMENTS_ARRET` à sept colonnes (test statique) ; un `id_dossier` ou un `montant` refusé sur un événement de l'automate ne rend plus l'état non déterminé ;
>   6. quinze couples `identical()` ; invariance du bilan `--complet` ; tests de `tests/unitaires/base_construite_arret.R` toujours verts.
> - **Point (ix) et point 10 (#351, rang 3) : lettre.**
>   - `.delai_rechute()` (`R/donnees.R:876`) **garde ses valeurs**, à l'identique, et reçoit un attribut `inconnu` (logique, un par sinistre). Il est vrai si une ligne candidate de `parametres` (`delai_rechute_jours`, ou nom de paramètre refusé, sur une garantie `incapacite` d'un dossier retenu du sinistre) porte une valeur refusée de portée ligne sur `parametre` ou `valeur`.
>   - **D08 ne lit pas l'attribut.** Sa règle V en mode Kleene traite déjà les cellules inconnues par son arbre (`.verdict_d08()` : « une valeur refusée n'est pas une valeur distincte »). Le chemin rapide `.verdict_d08_brut()` reçoit les mêmes valeurs. La lecture de D08 est donc **inchangée par construction** : *exact*, puisque les valeurs rendues sont identiques.
>   - **Automate** (`.automate_arret()`). Pour une rechute qui rend l'état antérieur, le délai prend trois états :
>     - délai connu : règle actuelle (ligne `rechute_hors_delai` si l'écart n'est pas dans le délai) ;
>     - délai absent ou à plusieurs valeurs : aucune ligne ; cause `delai_absent_ou_multiple` ;
>     - délai refusé (attribut `inconnu`) : l'indicateur `rechute_hors_delai` est **non déterminé** (logique de Kleene), aucune ligne `rechute_hors_delai` ; cause `delai_refuse`.
>   - Les deux derniers cas forment un attribut nouveau de la sortie d'`etats_a_date()`, `rechutes_delai_non_determine` : colonnes `id_dossier`, `id_sinistre`, `id_evenement`, `ecart_jours`, `cause` ; même construction que `rechutes_hors_delai` ; aucune ligne sous un état final NA (QB5a-7 (a)). Les colonnes de `rechutes_hors_delai` et la lettre de l'erratum `1.0.8` (« un délai non déterminé ne donne aucune ligne ») ne changent pas.
>   - **`adm_par`** de `.lectures_dossiers()` (`R/engagement.R:1131`) est étendu aux lignes `delai_rechute_jours` pour les unités de l'arrêt de travail **dont la trajectoire porte une rechute qui rend l'état antérieur**. Le délai n'est lu que dans ce cas (QB5a-8 (a)). La forme est une seconde lecture `lecture_unites("parametres", …)`, sous cette garde, `admises` limitées à ces lignes. La valeur refusée suit le mécanisme existant des valeurs refusées lues par unité, sans motif nouveau. `coder` cite le motif rendu ; s'il n'est pas `parametre_non_determine`, c'est une question pour `actuary` au rang 3.
>   - Au rang 4b, le lecteur arrête l'unité `parametre_non_determine` pour chaque ligne de `rechutes_delai_non_determine`. C'est le critère (ii) du § 5.9 étendu au délai refusé, par cohérence : un délai inconnu ne peut pas plus décider qu'un délai absent.
> - **Mesure de D08 sous la lecture corrigée** (M9). `.delai_rechute()` remplacée dans l'espace du package par une version qui rend `NA` pour tout sinistre dont une ligne candidate porte une valeur refusée (lecture la plus large ; elle change les valeurs lues par D08, ce que la lettre ci-dessus ne fait pas) : objet **identique** sur les quinze couples, l'empreinte du code exceptée. Ces couples portent de 0 à 6 lignes `delai_rechute_jours`, aucune valeur refusée, et 1 appel de la recherche chacun. **D08 : `identical()`, sans tableau avant / après.**
> - **Critères du rang 3 (#351)** :
>   1. table de vérité de l'automate sur la base construite et des variantes : délai connu dans le délai, hors délai, absent, multiple, refusé, chacun avec rechute et sans rechute ;
>   2. aucune ligne `rechute_hors_delai` sous un délai refusé ; ligne `delai_refuse` dans `rechutes_delai_non_determine` ;
>   3. une unité sans rechute dont le délai est refusé n'est pas non déterminée ;
>   4. les valeurs de `.delai_rechute()` sont `identical()` avec et sans valeur refusée sur des lignes non candidates ;
>   5. D08 : quinze couples `identical()` ; invariance du bilan `--complet` ;
>   6. `grep` : une seule recherche du délai (critère 7 ci-dessus).
> - **Point (ix) soldé** par cette lettre : la différence entre lecture brute et lecture par la vue du code de garantie demeure (aucun cas mesuré) et reste documentée.

## 5. #345 — Indemnités journalières en cours (rangs 4a et 4b)

> *Annotation du 11 décembre 2026 (version `1.0.8`, M1206)* : le § 5 (rangs 4a, 4b et 4c) est **reporté** avec #345, qui reste ouverte, à une branche suivante non désignée. Le report emporte aussi le § 7.3 (couples I1 à I3), le § 8 (tableau prévisionnel), la partie de la base construite propre au rang 4b (§ 7.2 : K3 à K5, K8, K10, K11, K17) et les points du § 12 qui en dépendent. Ce paragraphe reste la spécification visée de #345 (M1195 à M1199). Rien n'en est codé dans B5 : aucune garantie de l'arrêt de travail au catalogue (`grep -c "arret\|incapacite" inst/extdata/garanties/garanties.csv` → 0). La branche d'accueil reprend aussi la liste de reprise de la feuille de route (§ 2, annotation du 11 décembre 2026, points 1 à 11). Les valeurs du § 8 ont été mesurées à `6379588` : elle les remesure avant le visa du tableau avant / après.

> *Annotation du 11 décembre 2026 (version `1.1.0`, M1212)* : le § 5 est **repris par B5a** (rangs 4a, 4b, 4c), après #348 (rang 1), #350 (rang 2) et #351 (rang 3).
> - Sa lettre visée (M1195 à M1199) ne change pas.
> - La reprise des points 1 à 8 de la liste de reprise et des critères (i) à (vii) se lit au § 5.10 ; le point (ix) est soldé au § 4.5 (annotation `1.1.0`).
> - **ADR 0014** : l'annotation du rang 0 de B5 (10 décembre 2026, sur Fable) **suffit au noyau**.
>   - Elle fixe tout ce que demande le § 5.1 : branche `maintien`, axe `anciennete`, âge à l'entrée, pas de la table, colonne `regle_presence` et ses deux valeurs, constante de jours par an, tests de forme.
>   - Les rangs 1 à 3 de B5a ne touchent pas le noyau.
>   - Aucun des cas du plan de B5a, P3 bis, point 4, n'est atteint. L'état quitté puis retrouvé après l'arrêté reste hors modèle (M1191). L'ancienneté se lit dans la tranche (`date_entree_etat`), sans dépendance semi-markovienne hors d'elle. Aucune valeur de table n'est construite (600-3 au pas `mois`). La loi n'est pas décomposée (`causes_multiples`, deuxième cas du point 19).
>   - Restent à annoter en fin de branche, sans ADR nouveau : la valeur de test (§ 9, point 4) et les noms (§ 12).

### 5.1 Noyau (rang 4a, commit préparatoire sans lecteur)

Forme fixée par l'ADR 0014, annotation du rang 0 ; lettre fixée ici.
- **Branche `maintien`** du `switch()` de la nature (`.lire_loi_rente()`) : rend à la règle de survie la probabilité de sortie du pas, 1 − p.
- **Axe `anciennete`** du `switch()` des axes (`.probabilite_rente()`, branche `"age,anciennete"`) : nombre de pas entiers écoulés depuis `date_entree_etat`, dans le pas de la table.
- **Axe `age`** d'une table `maintien` : âge à `date_entree_etat` par `calculer_age(…, conventions$age)`, constant le long de la trajectoire. `date_entree_etat` est requise (non NA) pour une loi `maintien`.
- **Pas** lu sur `table$pas`.
- **Ancre de la grille (QB5-3, recommandé (a))** : l'ancienneté entière m est atteinte au début du jour `ajouter_mois(date_entree_etat, m)`.
  - Le point de grille est donc `ajouter_mois(date_entree_etat, m) − 1`, en fin de journée : la veille, comme les âges depuis #291.
  - Un quantième absent donne le 1er du mois suivant (`ajouter_mois()`).
  - Le jour d'entrée appartient au pas 0. `survie_effet()`, `.pas_fraction()` et `survie_conditionnelle()` sont réemployées sans changement ; `conventions$repartition_annee` se lit « dans le pas de la table ».
- **Règle de présence** : colonne des tranches `regle_presence` (constante par rente), liste fermée lue par un `switch()` :
  - `presence_debut_mois` : règle existante, à l'identique ; passée par les trois adaptateurs de B4 à B4c ;
  - `prorata_presence` : l'unité due est le **jour**. Flux d'un terme = somme, sur les jours de la tranche compris dans sa période, du montant journalier (revalorisé à la date du jour, palier du 1er janvier, même facteur). Probabilité du terme = moyenne, sur ces jours, de la survie conditionnelle à `origine_survie` **à la fin de la journée du jour dû** (QB5-1, recommandé (a)), lue par la règle unique de fraction de pas ; un jour au plus `origine_survie` compte à la survie 1.
- **Montant journalier** = `montant_annuel` / **365**. La constante est unique, partagée par l'adaptateur et le noyau, sans effet sur la valeur d'une indemnité : le flux d'un jour égale le montant journalier de la base, à 1 ulp près (QB5-2).
- **Coupure, actualisation, frais, composition** : inchangées (un terme daté au plus l'arrêté est échu, de probabilité 1, nominal).

**Critères du rang 4a :**
1. Corps des branches `mortalite` et `incidence` inchangé (`diff` des fonctions).
2. Sortie du noyau `identical()` avec la colonne `regle_presence` = `presence_debut_mois` ; quinze couples `identical()`.
3. Valeurs en dur sur tranches écrites à la main : pas de 30 jours, q = 0,197, terme égal au pas → **n − q(n + 1)/2 = 26,9465** sous `uniforme` (M6). Ce n'est pas n(1 − q/2) = 27,045, valeur de la lecture « milieu » écrite par l'annotation de l'ADR 0014 (§ 9).
4. Début et fin en cours de mois ; origine en cours de pas ; ancienneté 36 sous `refus` (arrêt `hors_axes`) et sous `derniere_valeur` (ligne d'indicateur) ; âge à l'entrée constant.
5. Identité « valeur d'une rente = somme de ses lignes » sous les deux règles.
6. `grep` : une seule `valeur_actuelle_probable()`, une seule règle de fraction de pas, aucun nom de garantie ni de poste dans la branche nouvelle.

> *Annotation du 12 décembre 2026 (version `1.1.1`, question d'`audit` du rang 4a ; avis d'`actuary-approfondi`)* — **fraction du pas sous `conventions$decompte_jours` = `exact_exact`**.
> - **Règle.** `.pas_fraction()` (`R/engagement.R:230`, réemployée sans changement : puce « Ancre de la grille ») mesure la fraction écoulée du pas par `duree_annees()` : s = durée, en années, du début du pas à la date, rapportée à la durée du pas.
> - **Effet de la convention.** Sous `exact_exact`, un jour compte 1/366 d'année dans une année bissextile et 1/365 sinon. Au pas `mois` qui enjambe un 31 décembre entre une année bissextile et une autre, s diffère donc du simple compte des jours. Sous `exact_365`, il lui est égal (*exact*, `duree_annees()`, `R/engagement.R:108`).
> - *Mesuré* (M19) :
>   - sur tous les pas mensuels de la grille des veilles de 2015 à 2035, |s(`exact_exact`) − s(jours)| ≤ 6,78 × 10⁻⁴. Le maximum est au pas du 2016-12-14 au 2017-01-14, à la date du 2016-12-31 : 0,547709418307 contre 0,548387096774194 ;
>   - effet sur la survie d'un pas sous `uniforme` : q × |Δs| ≤ 2,59 × 10⁻⁴ pour q = 0,382 (q₀ de la loi vraie de `-08`) ;
>   - l'exemple d'`audit` (0,5491 contre 0,5484, *rapporté*) est du même ordre.
> - **Avis : pas d'écart.**
>   - `uniforme` (comme `force_constante`) répartit la sortie du pas sur le temps que mesure la convention déclarée du plan, celle qui mesure aussi l'actualisation (`valeur_actuelle_probable()`, `R/engagement.R:331`). C'est une propriété de `exact_exact`, non une lecture fautive du § 5.1, et les valeurs du § 8 (I1, I2, K1, K3) sont calculées sous cette règle.
>   - Statut : convention de répartition dans le pas, déclarée (hypothèse de modèle, non approximation numérique). L'écart à la lecture « en jours » est une erreur de convention, bornée ci-dessus.
>   - Aucune issue. La documentation de fond le dit (partie « engagement », noyau, point 4 ; `docwriter`).

### 5.2 Population et situations (rang 4b)

**Population** : dossiers `incapacite` retenus, non exclus pour `engagement`, dont le sinistre est, à l'arrêté A :
- **en état `incapacite`** selon l'automate (§ 4), arrêts déclarés encore en franchise compris (M1184) ;
- **ou sorti** de l'incapacité (`sortie`, `passage_invalidite`) au plus tard à A, avec des indemnités échues non payées (situation S4, QB5-10, recommandé (a) : même rattachement, PSAP de 143-10).

Les arrêts non déclarés à A relèvent de B5d.

| Situation | Définition à A (classe de service du dossier, `.statut_service()`, seule implémentation) | Montant journalier | Début des termes dus |
|---|---|---|---|
| **S1** service ouvert | classe `service` | montant en vigueur (`montant_en_vigueur`, § 4.2) ; une tranche par montant (`ouverture_service`, `modification_montant`, programmés compris), `date_effet_montant` = date d'effet de l'événement | max(date d'effet de l'ouverture du service en cours, `fin_payee` + 1) |
| **S1s** service suspendu | classe `suspension` | comme S1 ; paramètre `service_suspendu` = `reprise_certaine` (précédent de B4, § B.17) | idem ; jours suspendus échus = échus non payés |
| **S2** service non ouvert (franchise, instruction pendante) | classe `non_ouvert` | reconstitué : (`taux_indemnite` − part) × `salaire_reference` / `jours_par_an`. Part = 0 sous `regle_complement` `forfaitaire` ; sous `deduction_securite_sociale`, `montant_securite_sociale` d'un événement s'il existe, sinon `part_securite_sociale` déclarée (fraction de l'assiette ; plancher 0). Assiette par `.assiette_affiliation()` (affiliation qui couvre la survenance, B4b, sans seconde implémentation). `date_effet_montant` = survenance + `franchise_jours`. Aucun arrondi au centime | max(survenance + `franchise_jours`, `fin_payee` + 1) ; après une rechute : la date de rechute, sans nouvelle franchise |
| **S3** service éteint, état encore `incapacite` | classe `extinction` | montant du dernier service | aucun terme futur ; échus de `fin_payee` + 1 à la veille de l'extinction |
| **S4** sorti au plus A | état ≠ `incapacite` | montant en vigueur à la sortie | échus de `fin_payee` + 1 à la veille de la sortie ; aucun terme futur |

- **`fin_payee`** = plus grande `fin_periode` des prestations `indemnite_journaliere` de nature `paiement` du dossier, visibles à A. Même définition que `rentes_a_date()$rentes$fin_payee` : la règle est **factorisée**, non réécrite (constat pour `audit`). Paiements sans période (D03f) : même traitement que les rentes en service (spécification de B4, § B.3).
- **`type_franchise` = `discontinue`** (S2 seulement) : franchise comptée comme continue, faute du cumul des jours dans la base. Paramètre `franchise_discontinue` = `comme_continue` (seule valeur en v1) ; unité abaissée à `jugement_expert` ; limite (§ 11).
- **Sinistre en incapacité sans dossier `incapacite`** (QB5-9, recommandé (a)) : non valorisé en B5. Ligne d'indicateur `incapacite_sans_dossier` (une par sinistre), limite (§ 11). `-08` : 0 cas (183 dossiers pour 183 arrêts, recensement M1).
- **Couverture à l'arrêté** : non lue. Les prestations nées pendant le contrat se poursuivent après sa résiliation (loi n° 89-1009, art. 7, « prestations immédiates ou différées, acquises ou nées durant son exécution », lu par `regulatory`, R-AT3 ; portée à confirmer par `regulatory` en aval du rattachement). #148 n'est donc pas un point de décision de B5.

> *Erratum du 13 décembre 2026 (version `1.1.2`, validation documentaire de fin de branche de B5a : constat de `regulatory`, avis d'`actuary-approfondi`)* : la portée est confirmée **pour les seuls contrats collectifs**. L'art. 7 de la loi n° 89-1009 vise les assurés « garantis collectivement » (lecture LEGI consignée, `docs/recherche/2026-11-07-lecture-regulatory-20.md:333`) ; le rangement de `collectif_facultatif` parmi eux et le moment où l'indemnité « naît » (la survenance est retenue) sont des interprétations. Pour un contrat `individuel` (admis par `contrats.nature_contrat`), l'article ne fonde rien : la non-lecture de la couverture à l'arrêté y est un **jugement d'expert prudent** en comptes sociaux (maintien des prestations en cours après la cessation de la garantie), sans entrée du plan ni abaissement du statut, déclaré comme limite (§ 11 et documentation, `sec:engagement-ij`). Aucune base simulée ni construite ne porte ce cas (`R/simulation.R:1583`, l. 1591-1600 : les contrats individuels ne portent que `deces` ; `v1-modeste-08` : 0 incapacité individuelle ; `construite-arret-01` : CT1 et CT2 en `collectif_obligatoire`, `tests/b5_bases.R:120` et `:171`, *mesuré par `actuary-approfondi`*). Déclarer l'hypothèse au plan relève d'une issue proposée au mainteneur. Résultats modifiés : aucun.

**Mesures sur `-08` (M1, M3, M5)** :
- à 2025-12-31 : 8 sinistres en incapacité, dont 5 en S1 (SI0202 ouvert le 2025-12-02 sans paiement) et **3 en S2 en franchise** (SI0207, SI0210, SI0213) ;
- à 2024-12-31 : 5 sinistres, dont 1 en S2 ;
- S4 : 0 cas aux deux arrêtés ; S1s, S3 : 0 cas (le simulateur ne suspend pas les indemnités).

> *Annotation du 12 décembre 2026 (version `1.1.1`, Q4 et Q5 du rang 4b ; **lecture du code** à `9f283d7`, `R/engagement.R:3940-4160`, le texte des deux questions n'ayant été retrouvé ni dans le dépôt ni dans la PR #353 ; mesures M18)* :
> - **Complément S4 (Q4).**
>   - *Candidature.* Il faut les trois conditions suivantes :
>     - un état de sortie `clos`, `deces`, `retraite` ou `invalidite` ;
>     - une sortie de l'incapacité connue : `sortie_incapacite` d'`indemnites_a_date()`, soit le premier `fin_service` du dossier, `sortie` ou `passage_invalidite` du sinistre, d'effet au plus A et au moins l'ouverture du service en cours ;
>     - un premier jour non payé, max(ouverture du service en cours, `fin_payee` + 1), strictement antérieur à la sortie, **ou** un paiement sans période (D03f, traité ensuite par la règle des rentes).
>   - *Le montant ne décide pas de la candidature* (constat A du rang 4b). Un montant absent ou refusé arrête le poste au titre du dossier (motif de la ligne lue, ou `parametre_non_determine`), jamais une exclusion. Un dossier sorti sans échus non payés n'est pas une unité, quel que soit son montant (test « constat A, contrepartie »).
>   - *Montant.* La lettre « montant en vigueur à la sortie » se lit **montant en vigueur à chaque jour dû** : le montant de l'événement en vigueur au premier jour non payé, puis une tranche par `modification_montant` d'effet dans la période (même règle qu'en S1 et S3). Les deux lectures donnent la même valeur à montant constant. Si le montant change pendant les jours échus, la lettre du code est celle de la prestation due.
>   - *Termes.* Du premier jour non payé à la veille de la sortie (fin exclusive), probabilité 1, nominaux (coupure du noyau). D07a sous H borne aussi les échus à la veille du décès connu. La durée maximale et `age_fin_service` ne les bornent pas (limite, § 11).
>   - *D08 en S4.* Aucun rattachement : ni ancienneté ni durée ne sont lues. La date d'entrée passée au noyau est la survenance du sinistre, sans survie lue.
>   - *Hors S4.* Un arrêt sorti sans service ouvert (aucune ouverture, premier jour non payé NA) n'est pas valorisé : limite (§ 11, #358).
>   - Valeurs en dur (test « I3 : S4 de K7 et de K9 ») : K7, 14 jours échus à 45 ; K9, 19 jours à 60.
> - **Portée de `montant_securite_sociale` (Q5).**
>   - Lu **en S2 seulement**, sous `regle_complement` = `deduction_securite_sociale`. En S1, S3 et S4, le montant de l'événement de service est lu tel quel.
>   - Événements lus : ceux **du dossier** (rattachés par `id_dossier`), de tout type, retenus, non exclus pour `engagement`, d'effet au plus A, de valeur renseignée. Un événement du sinistre sans `id_dossier` n'est pas lu.
>   - Unité : celle de `montant`, soit un montant journalier (`colonnes.csv:119`).
>   - Selon le nombre de valeurs distinctes :
>     - une seule : montant journalier = max(0, brut − valeur), statut `exact` (valeur lue, non supposée) ;
>     - plusieurs : arrêt `parametre_non_determine` ;
>     - aucune : `part_securite_sociale` déclarée, `jugement_expert`.
>   - La valeur est constante sur la trajectoire : ni datée, ni revalorisée à part. Le montant net est revalorisé comme un tout, par la règle de la tranche.
>   - Une valeur refusée est une ligne lue par l'unité : arrêt au motif du refus.
>   - *Mesuré* (M18, variante de K5 du test « montant_securite_sociale ») :
>     - valeur 10 : poste calculé, DI5 `exact` ;
>     - valeur −10 : arrêt `hors_domaine`, DI5 ;
>     - valeur 10 portée par un événement du sinistre sans `id_dossier` : non lue, DI5 `jugement_expert` (part déclarée).

### 5.3 Tranche d'un dossier

- `date_entree_etat` = survenance d'origine (après une rechute ou un rattachement D08 sous `H` : survenance initiale) ; `origine_survie` = A (paramètre `origine_survie` = `arrete`, liste existante) ; `etat` = `incapacite` ; `regle_presence` = `prorata_presence`, posée par l'adaptateur sans entrée du plan (ADR 0007, annotation) ; périodicité et terme : `periodicite_prestation`, `terme_prestation` de la garantie souscrite.
- `debut` : § 5.2.
- **`fin` (exclusive)** = min de :
  - début de la durée maximale + `duree_max_jours`, l'origine étant déclarée par `origine_duree_max` ∈ {`survenance`, `fin_franchise`}, sans défaut. Le dictionnaire ne la dit pas (recensement, § 4.4). Le simulateur compte depuis la survenance (`terme <- s + duree_max_jours`, `R/simulation.R`, *vérifié* M3 du recensement) ;
  - `date_atteinte_age(naissance, age_fin_service, conventions$age)` ;
  - un `fin_service` programmé d'effet postérieur à A ;
  - la date du décès connu (D07a sous `H`).

  Fins déterministes hors des transitions (ADR 0014, point 13). Si `fin` ≤ `debut`, l'unité est valorisée 0, `exact`.
- Sous `origine_duree_max = survenance` et une durée maximale de 1 095 jours, la dernière journée due tombe dans l'ancienneté 35 : aucune lecture hors des axes (36 mois civils comptent 1 095 ou 1 096 jours). Sous `fin_franchise`, les jours au-delà de 36 mois sont hors des axes.

### 5.4 Montant futur, revalorisation, frais, taux

- **Revalorisation** : nœud existant `revalorisation$rentes$<g>` étendu à `incapacite` : `regle` `palier_1er_janvier`, `contrat_en_cours$taux_futur`, `contrat_resilie$taux_futur` ; ancre max(A, `date_effet_montant`) ; contrat résilié selon `contrats`. La dérivation des validateurs aux méthodes qui appellent le noyau (ADR 0014, annotation, point 28) fait de `rentes` le nom du nœud des flux périodiques du noyau (QB5-15, recommandé (a) ; (b) : nœud `indemnites`). Le simulateur ne revalorise pas les indemnités : les plans de `-08` déclarent 0.
- **Frais (AT9 ; 143-11)** : `frais$incapacite$indemnites_journalieres_en_cours$comptes_sociaux$taux_chargement_gestion` (termes futurs) et `…$taux_chargement_psap` (termes échus non payés). Les deux sont exigés, doubles ≥ 0, précédent de B4b. Une ligne `frais` par terme, même date, même probabilité (noyau, point 8).
- **Taux** : `taux$incapacite$indemnites_journalieres_en_cours$comptes_sociaux`, double dans les bornes. La valeur réservée `taux_tarif` est **refusée** pour cette méthode : 143-12 ne connaît pas de taux du tarif.
- **Indicateur** `ANC_143_12` (§ 3) restitué pour le poste ; `tables$serie_tme` exigée sous la méthode (exigence tirée de la méthode, sans nom de garantie).

### 5.5 Catalogue (rang 4b)

- `garanties.csv` : `incapacite,arret_travail,v1`.
- `etats.csv` :
  - `incapacite,assure,FALSE,Arrêt de travail en incapacité temporaire, franchise comprise` ;
  - `invalidite,assure,FALSE,Invalidité reconnue (catégorie portée par le montant)` ;
  - `clos,assure,TRUE,Arrêt terminé sans décès ; rechute après l'arrêté non modélisée en v1 (M1191)` ;
  - `retraite,assure,TRUE,Fin de l'arrêt à la retraite (fin déterministe)`.
- `transitions.csv` : `incapacite,clos,maintien_incapacite,mois,age_anciennete,` ; idem vers `deces` et vers `invalidite` (trois transitions, même usage : loi non décomposée, `causes_multiples` TRUE, ADR 0014, point 19, précision 2).
- `flux.csv` : `incapacite,indemnite,rente_periodique,incapacite,franchise_jours;taux_indemnite;duree_max_jours;delai_rechute_jours;age_fin_service` et `incapacite,frais,frais,incapacite,`.
- `usages_tables.csv` : `incapacite,maintien_incapacite,maintien,age;anciennete,FALSE`.
- `postes.csv` : `incapacite,indemnites_journalieres_en_cours,engagement,dossiers,,,psap_arret_travail,TRUE,vap_indemnites_journalieres,`.
- `METHODES_CATALOGUE` : `vap_indemnites_journalieres`.
- `lectures.csv` : colonnes lues par le poste, arrêtées par `coder` et contrôlées par `audit` :
  - `sinistres` (`id_sinistre`, `id_assure`, `nature_sinistre`, `date_survenance`, `date_declaration`) ;
  - `evenements` (`id_evenement`, `id_sinistre`, `id_dossier`, `type_evenement`, `date_effet`, `date_saisie`, `montant`, `montant_securite_sociale`, `motif`, `categorie_invalidite`) ;
  - `dossiers` ;
  - `garanties_souscrites` (clés, `code_garantie`, versions, `type_franchise`, `regle_complement`, `periodicite_prestation`, `terme_prestation`) ;
  - `parametres` ;
  - `prestations` (`id_dossier`, `type_prestation`, `nature_mouvement`, `date_reglement`, `debut_periode`, `fin_periode`, `montant`) ;
  - `affiliations` (clés, période, `salaire_reference`) ;
  - `assures` (`id_assure`, `date_naissance`) ;
  - `contrats` (fin) ;
  - `extraction` (`type_organisme`).
- **Aucune ligne de `liens.csv` ni de la garantie `invalidite`** en B5 : une méthode non implémentée n'est jamais au catalogue (`R/garanties.R:30-31`).

### 5.6 Plan (méthode `vap_indemnites_journalieres`)

Les entrées sont exigées quand `incapacite` est au périmètre ; une entrée absente est un refus `plan_incomplet`.

| Chemin | Valeurs | Plans de `-08` (I1, I2) | Plan de la base construite (I3) |
|---|---|---|---|
| `postes$incapacite$indemnites_journalieres_en_cours$methode` | `vap_indemnites_journalieres` | idem | idem |
| `…$parametres$origine_duree_max` | `survenance`, `fin_franchise` | `survenance` | `survenance` |
| `…$parametres$jours_par_an` | 365, 360 (reconstitution S2) | 365 | 365 |
| `…$parametres$part_securite_sociale` | double [0 ; 1] (lu en S2 sous déduction) | 0 | 0,5 |
| `…$parametres$service_suspendu` | `reprise_certaine` | idem | idem |
| `…$parametres$origine_survie` | `arrete` | idem | idem |
| `…$parametres$anciennete_rechute` | `survenance_origine` | idem | idem |
| `…$parametres$franchise_discontinue` | `comme_continue` | idem | idem |
| `tables$maintien_incapacite` | identifiant, empreinte, statut, `hors_axes` | `maintien_vraie_v1_08`, `fictive`, `refus` | `maintien_fictif_b5`, `fictive`, `refus` |
| `tables$serie_tme` | existante | `tme_fictive_v1_03`, décalage 1 | `tme_fictive_b4`, décalage 1 |
| `taux$incapacite$…$comptes_sociaux` | double | 0,015 | 0,025 (au-dessus du plafond de 1,5 % : dépassement signalé) |
| `frais$incapacite$…` | gestion, psap | 0,01 ; 0,01 | 0,01 ; 0,01 |
| `revalorisation$rentes$incapacite` | règle, deux taux | `palier_1er_janvier`, 0, 0 | `palier_1er_janvier`, 0,01, 0,01 |
| `conventions` | existantes ; aucune entrée nouvelle | celles des références (`exact_exact`, `uniforme`, `revolu`) | idem |

- Une entrée `solvabilite_2` du poste est refusée (M1178).
- `VERSION_PLAN` est inchangée.
- Aucune fiche antérieure ne devient injouable : rien n'est exigé hors du périmètre `incapacite` (ADR 0007, annotation, point 6).

### 5.7 Statut, arrêts, restitution

- **Statut de l'unité** : `exact` (ADR 0014, point 19, deuxième cas). Il est abaissé par `statut_le_plus_faible()` à `jugement_expert` pour :
  - S2 sous `deduction_securite_sociale` avec `part_securite_sociale` ;
  - `franchise_discontinue` ;
  - une rechute dans la trajectoire (QB5-12) ;
  - une hypothèse `H` d'un défaut lu (§ 6).
- S2 sous `forfaitaire` reste `exact` : montant tiré du contrat et de l'assiette, sous la convention déclarée `jours_par_an`.
- **Arrêts d'unité** : `parametre_non_determine` (état non déterminé, montant non déterminé, paramètre absent ou ambigu, assiette inconnue), puis `hors_domaine`, `hors_axes` (noyau, ordre de B4, § B.10). `horizon_non_borne` est impossible (`duree_max_jours` obligatoire).
- **Restitution des situations sans colonne nouvelle (QB5-5, recommandé (a))** : une ligne d'indicateur par unité hors S1, `regle` = `situation_indemnites`, `valeur_regle` NA, `valeur_retenue` = montant journalier retenu, `depassement` NA (information, non signal), `detail` « id_dossier=…;situation=service_suspendu|service_non_ouvert|service_eteint|sorti_echus;origine_montant=lu|reconstitue;regle_complement=… ». La valeur de chaque unité est déjà dans `dossiers`. `hypotheses_defaut` ne porte que des codes de défauts du dictionnaire.
- **Objet retourné** : ni champ ni colonne nouveaux (ADR 0010, annotation, point 6, *hypothèse* mesurée au rang 4b). `provisions$provision` = `psap_arret_travail` ; `echeanciers` de type `rente_periodique` et `frais` ; codes nouveaux de `regle` : `ANC_143_12`, `situation_indemnites`, `rechute_hors_delai`, `incapacite_sans_dossier` (et `coherence_passage_maintien`, sans appel en B5).

> *Annotation du 12 décembre 2026 (version `1.1.1`, revue finale de B5a : `b2d878f`, `9f283d7` ; lettre du code)* — **arrêts `parametre_non_determine` ajoutés à la liste du § 5.7**. Ils précèdent le noyau et visent une unité de la population (S1 à S4) ou non déterminée.
> - **Survenance du sinistre du dossier postérieure à l'arrêté.**
>   - Le cas n'est possible que sous D02a `conserver` : un sinistre visible à A dont la survenance suit A porte un défaut D02a ou D02b.
>   - L'unité est non déterminée, en S1 à S3 comme en S4. Sous D08 H, la règle s'applique avant tout rattachement : aucune ancienneté négative, ni bornée à l'arrêté.
>   - Le bornage de `date_entree_etat` à l'arrêté est retiré. Une date d'entrée postérieure à l'arrêté qui atteint le noyau est une erreur interne (garde).
>   - *Jugement d'expert* (avis d'`actuary` du 12/12/2026, rapporté par `9f283d7`). Motif : la donnée est incohérente, et aucune date ne peut lui être substituée sans construire une ancienneté. Alternative écartée : borner l'ancienneté à 0, soit une valorisation sur une date construite. Effet (*rapporté*, base d'essai) : sous `derniere_valeur`, calculée 237 913,69, désormais arrêtée ; sous `refus`, l'arrêt `hors_axes` devient `parametre_non_determine` ; en S4, calculée 223 024,54, désormais arrêtée.
> - **Sous D08 H, survenance du sinistre initial non déterminée** (`survenance_rattachement_d08_vue()` rend NA) dans deux cas :
>   - un maillon a une survenance refusée de portée ligne ;
>   - une sortie candidate `reprise_travail` d'un autre S1 peut former une paire et primer sur la dernière sortie lue, alors que son type, son motif ou sa date d'effet portent une valeur refusée (date d'effet inconnue par D02a ou absente : garde sans cas atteignable), ou que le délai de son S1 est refusé.
>   La chaîne ne saute aucun maillon. Avant `b2d878f`, la survenance refusée (1800-01-01) était lue brute : DI17B à 0, poste calculé à 225 107,9 sur la base d'essai (*rapporté*).
> - **Sous D07a H, date du décès connu non déterminée.** `indemnites_a_date()` rend `date_deces_connu` NA si un sinistre `deces` de l'assuré porte une survenance refusée de portée ligne : c'est un décès de date inconnue, possiblement au plus A, jamais ignoré. Avant `b2d878f` : 1800-01-01 lue, DI1 à 0, poste à 222 570 sur la base d'essai (*rapporté*).
> - **Motif.** Une valeur refusée lue hors de l'unité (sinistre initial, sinistre `deces`) arrête au motif `parametre_non_determine`, non au motif du refus, et la cellule n'expose pas la ligne : limite (§ 11).
> - Aucun des dix-huit couples n'est touché (M13). Tableaux avant / après sur bases d'essai : messages de `b2d878f` et `9f283d7`, visa d'`actuary`.

### 5.8 Incertitude (à signaler au mainteneur)

- **Aléa de processus** : exact selon le recensement (§ 5.1 : un seul temps de sortie). Il **n'est pas restitué en B5** : il demande le second moment du noyau, dont le code va en B5b (M1179). **En B5, l'incertitude restituée du poste se réduit aux sensibilités** : seconds plans sur la loi (autre loi fictive ou certifiée), le taux, `jours_par_an`, `origine_duree_max`.
- *Constat de prototype, non restitué* (M5) : sous indépendance entre assurés, l'écart-type de processus vaut environ **61 851 €** sur I1 (environ 40 % du poste) et **23 006 €** sur I2. Le flux futur vrai de `verite/flux_futurs.csv` des 8 sinistres de I1 vaut 105 235,11 € face à une espérance de 153 945,21 € à taux nul (z ≈ −0,79) : un seul tirage, aléa de processus.
- **Erreur d'estimation** : sans objet propre (la table est une entrée ; son erreur est amont, portée par sa provenance).
- **Erreur de modèle et de convention** : mesurées au recoupement (§ 8.2).

### 5.9 Critères (rang 4b)

1. Cas à valeurs en dur de la base construite (§ 7.2), dont K1 et K3 (§ 8.3).

> *Annotation du 10 décembre 2026 (version 1.0.5, avis d'`actuary` au rang 3)* — critères ajoutés au rang 4b : (i) arrêt `parametre_non_determine` de l'unité de K12 (seconde moitié du critère 2 du § 4.5) ; (ii) arrêt `parametre_non_determine` quand `delai_rechute_jours` est absent ou multiple pour une rechute (aucune ligne `rechute_hors_delai` dans ce cas) ; (iii) le lecteur lit les attributs `rechutes_hors_delai` et `etats_non_determines` avant tout sous-ensemble du `data.frame` (*erratum du 11/12/2026, version 1.0.7* : une sélection de lignes `x[i, ]` garde les attributs, alors périmés, et une sélection de colonnes les perd ; mesuré par `coder-approfondi`) ; (iv) dans `.lectures_dossiers()`, `lit_par` des dossiers de l'arrêt de travail est posé sur la population du poste (S1 à S4), non sur `etat_dossier`.
2. Recoupement I1 face à la vérité, écarts décomposés en grille et en sans suite (§ 8.2).
3. Une seule valeur actuelle probable (`grep`) ; `fin_payee` et le montant en vigueur non réécrits.
4. Tableau avant / après des provisions totales nouvelles de `incapacite`, une ligne par grandeur, **visa du mainteneur** ; quinze couples existants `identical()`.
5. Couverture (ADR 0007, point 10) : la méthode est portée par au moins un couple de cellule calculée non nulle (I1, I3).
6. Surface d'impact documentaire listée par `coder`.

### 5.10 Reprise de B5a : liste de reprise, points 1 à 8, et critères (i) à (vii) (*ajouté le 11/12/2026, version `1.1.0`, visé le 11/12/2026, 0d*)

Chaque point est rangé dans la sous-section du § 5 qu'il complète. Rien de la lettre visée n'est remplacé.

**Point 1, critères (i) à (vii)** (§ 5.9 et § 4.5) :
- (i) Unité de K12 sous `H` : arrêt `parametre_non_determine`, cause `date_inconnue` (§ 5.7).
- (ii) Délai absent ou multiple pour une rechute : arrêt `parametre_non_determine`, aucune ligne `rechute_hors_delai`. Ce critère s'étend au délai refusé (§ 4.5, annotation `1.1.0`). Lecture : chaque ligne de `rechutes_delai_non_determine` d'un dossier non exclu (§ 5.7).
- (iii) Le lecteur lit les attributs `rechutes_hors_delai`, `etats_non_determines` et `rechutes_delai_non_determine` **avant tout sous-ensemble**. Une sélection de lignes garde des attributs périmés, une sélection de colonnes les perd (erratum `1.0.7`). Test : un sous-ensemble de lignes avant lecture ferait échouer le cas de K15.
- (iv) `lit_par` des dossiers de l'arrêt de travail = population du poste (S1 à S4, § 5.2), plus les unités non déterminées. Il n'est pas posé sur `etat_dossier`, qui vaut NA au sens « sans objet » (§ 5.2 ; point 6 ci-dessous).
- (v) Survenance inconnue, refusée ou hors vue sous un état déterminé : prédicat posé au rang 2 (§ 4.2, erratum `1.1.0`) ; arrêt `parametre_non_determine` par le lecteur.
- (vi) Délai absent ou multiple : la trace est l'arrêt du (ii).
- (vii) Nature du sinistre d'un dossier `incapacite` : D10a, règle existante, sans contrôle nouveau.

**Point 2, `parametres_retenus$plafonds`** (§ 5.7, objet retourné ; ADR 0007) :
- constante `.REGLES_PLAFONDS` = `"ANC_143_12"` ;
- une aide `.plafonds_retenus()` (`R/calculer_provisions.R`), appelée par `.parametres_retenus()`, rend une ligne (`regle`, `garantie`, `poste`, `valeur` = `valeur_regle`) par ligne d'indicateur `ANC_143_12` ; `valeur` NA si la série est incomplète, ligne gardée (annotation `1.0.3`) ;
- **sans aucune ligne**, le `data.frame` vide est reconstruit **exactement comme le code de B2** (piège du handoff `a761d33`, rubrique 2 : un `data.frame()` vide range ses attributs dans un autre ordre) ;
- test : `identical(serialize(x, NULL), serialize(<data.frame de B2>, NULL))` sur un plan sans poste de 143-12 ; les quinze couples restent `identical()` ;
- le diff du rang 2 de B5 est perdu : à refaire.

**Point 3, ligne `ANC_143_12` par poste, avec exclusions** (§ 5.4) :
- une ligne par poste dont la méthode est dans `.METHODES_ANC_143_12` (§ 3.1) ;
- `serie_tme`, `decalage_publication_mois` et **`fin_fenetre_143_12`** sont lus dans `tables$serie_tme` du plan ;
- taux retenu = `taux$incapacite$indemnites_journalieres_en_cours$comptes_sociaux` ; `type_organisme` lu dans `extraction` ;
- **exclusions du dernier alinéa de 143-12** (annotation `1.0.4`) :
  - *contrats de groupe souscrits par un établissement de crédit pour la garantie d'un emprunt* : le dictionnaire ne porte aucune colonne qui les identifie (*vérifié* : `grep -i "emprunt\|credit\|crédit\|souscripteur\|L310-1"` sur `inst/extdata/dictionnaire/*.csv` ne rend que la ligne `contrats.id_assure`) ; l'exclusion n'est pas lisible : limite déclarée (§ 11), ligne restituée pour tout le poste (QB5a-9 (a)) ;
  - *risques du 3° de L310-1* : l'incapacité relève des risques corporels, que la sous-section vise par son renvoi au 2° (annotation `1.0.4`, lecture retenue par le mainteneur, Q-223). L'exclusion n'atteint donc pas le poste, *interprétation* à confirmer par `regulatory` en aval du rang 4b.
- contrôle de conformité de `regulatory` en aval : rattachement, exclusions.

**Point 4, `rechutes_hors_delai` en ligne d'indicateur** (§ 5.7) : une ligne par ligne de l'attribut, d'un dossier non exclu et d'unité non arrêtée.
- `regle` = `rechute_hors_delai` ;
- `valeur_regle` = `delai_rechute_jours` ;
- `valeur_retenue` = `ecart_jours` ;
- `depassement` TRUE ;
- `detail` « id_dossier=…;id_sinistre=…;id_evenement=… » ;
- `poste`, `garantie` du poste.
Signalement, jamais un refus. La valeur de l'unité ne change pas (l'état antérieur est rendu, § 4.2).

**Point 5, traitements de `etats_non_determines`** (§ 5.7 ; critère 8 du § 4.5, visé) :
- `sortie_sans_motif` : hors population (D05) ;
- `date_inconnue`, `rechute_apres_sortie_sans_motif`, `sans_entree` : arrêt `parametre_non_determine` ;
- dossiers non exclus seulement, attribut lu avant tout filtre (lecture `1.0.8`, point (viii)) ;
- avec eux, **correction du commentaire de `R/donnees.R:562`** (« `[` les perd ») : une sélection de lignes garde les attributs (périmés), seule une sélection de colonnes les perd (erratum `1.0.7`).

**Point 6, `lit_par`** (§ 5.2) : critère (iv) ci-dessus.

**Point 7, couples nouveaux** (§ 7.3, inchangé) :
- I1, I2, I3 déclarés `a_produire`, références produites sur la CI seule au rang 4c (ADR 0011, point 25 ; ADR 0012) ;
- `construite-arret-01` complétée en place (`tests/b5_bases.R`) ; lois fictives de `tests/b5_lois.R` ;
- plans : § 5.6, plus l'entrée de #348 : I1 et I2 `fin_fenetre_143_12` = `decalage_publication`, I3 `mois_clos_arrete` (QB5a-4 (a)). Les deux valeurs sont ainsi portées par un couple ; le plafond est le même sous les deux (§ 3.1, M8).

**Point 8, visa** (§ 5.9, critère 4, inchangé) : tableau avant / après des provisions totales nouvelles de `incapacite`, une ligne par grandeur, remesuré dans le package au rang 4b ; **visa du mainteneur** ; quinze couples existants `identical()`.

**Colonne de `lectures.csv`** (§ 5.5, complément) : `parametres` lit `delai_rechute_jours` sous la garde du § 4.5 (annotation `1.1.0`).

**Point du § 9 porté avec #345** : `colonnes.csv:89` (point 6 du § 9), selon l'annotation `1.0.8` du § 9.

> *Erratum du 12 décembre 2026 (version `1.1.1`, décision du mainteneur Q1 (a) de la revue finale, **M1230** ; `1e46e43`)* :
> - **(ii), dernière phrase.** « Lecture : chaque ligne de `rechutes_delai_non_determine` d'un dossier non exclu (§ 5.7) » se lit : **« chaque ligne de `rechutes_delai_non_determine` d'un dossier non exclu dont l'unité est de la population du poste, soit en état `incapacite` (S1 à S3), soit sorti avec des échus non payés (S4) ; § 5.2 »**. Un délai de rechute absent, multiple ou refusé ne rend pas non déterminé un dossier hors de la population, par exemple clos sans échus non payés. Il n'arrête plus le poste, ni par `parametre_non_determine`, ni par D09 sur la ligne lue. C'est la même garde que pour le montant en vigueur (§ 4.2).
> - **La garde est exacte : la population ne dépend pas du délai.**
>   - Une rechute hors délai rend l'état antérieur (§ 4.2).
>   - Un délai refusé ne rend non déterminé que l'indicateur `rechute_hors_delai` (§ 4.5, annotation `1.1.0`).
>   - La candidature S4 ne lit pas le délai (§ 5.2, annotation `1.1.1`).
>   La garde n'écarte donc aucune unité dont la valeur dépendrait du délai (*exact*, lecture du code ; le témoin DI15, de la population, est toujours arrêté : test de `1e46e43`, M14).
> - *Rapporté* (message de `1e46e43`, base d'essai hors référence) : DI6 clos, délai de GS1 absent ou refusé (−60). Avant : poste arrêté, par `parametre_non_determine` puis par D09. Après : calculé, 188 898,59162472. Dix-huit couples identiques.
> - **(v), complément** (`9f283d7`) : « survenance inconnue, refusée ou hors vue sous un état déterminé » s'étend à la **survenance postérieure à l'arrêté** d'une unité de la population (§ 5.7, annotation `1.1.1`).

## 6. Défauts lus et traitements

| Défaut | Effet dans B5 | Traitement |
|---|---|---|
| D01a, D01b | doublons | selon le plan (règles existantes) |
| **D02a** | date d'événement d'état inconnue sous `H` (dont R12) | état non déterminé, unité arrêtée (§ 4.3) ; sous `conserver` : lu à sa date |
| D02b, D03g | dates de saisie | visibilité (règles existantes) |
| **D03a** | naissance de l'assuré manquante | âge à l'entrée et fin par âge non déterminés : `X` (unité hors population) ou `H` (règle déclarée ; `jugement_expert`, code D03a) |
| D03b | sexe | non lu (loi sans sexe) |
| **D03c** | salaire manquant (S2) | par `.assiette_affiliation()` : `X` → arrêt `parametre_non_determine` ; `H` → `jugement_expert` |
| D03e | catégorie manquante | non lu en B5 |
| **D03f** | période d'une indemnité payée manquante | `fin_payee` selon la règle des rentes (B4, § B.3) |
| D05 | sortie sans motif | état d'arrivée inconnu parmi `clos`, `deces`, `retraite` : hors population ; une rechute qui la suit rend l'état non déterminé |
| D06 | justificatif | signalement seul |
| **D07a** | décès de l'assuré connu ailleurs, service continu | `H` : fin à la date du décès (échus jusqu'à la veille), `jugement_expert`, code D07a ; `S` : signalement |
| D07b | aucune indemnité depuis plus de N mois | `X` (unité exclue) ou `S` |
| **D08** | rechute enregistrée comme nouveau sinistre | `H` : ancienneté et durée maximale depuis la survenance du sinistre initial (rattachement déclaré), `jugement_expert`, code D08 ; `S` : sinistres distincts, signalement |
| D09 | montant aberrant (`evenements.montant`, `salaire_reference`) | selon le plan (règles existantes) |
| D10a, D10b | garantie incompatible, version hors vigueur | règles existantes (`R`, `X`, `S`) |
| D10d | passage sans garantie invalidité | non lu en B5 |
| D11a | survenance hors couverture | règles existantes |
| **D12** | suite d'états impossible | `X` pour `engagement` : sinistre hors population |

Aucun défaut nouveau, aucune version du dictionnaire (recensement, § 4.4, *vérifié*). La ligne 89 de `colonnes.csv` (« un arrêt encore en franchise est un tardif de la garantie ») contredit M1184. Elle relève d'une **version du dictionnaire**, non de B5 (P0.2), ou d'une note de la documentation : à porter par `architect` en fin de branche (§ 9).

> *Annotation du 12 décembre 2026 (version `1.1.1`, lettre du code et décisions du mainteneur)* :
> - **D02a** (complément de la ligne). Sous `conserver`, la **survenance postérieure à l'arrêté** du sinistre d'une unité de la population n'est pas lue : unité non déterminée, arrêt `parametre_non_determine` (§ 5.7, annotation `1.1.1`). Le même cas sur un maillon de la chaîne de D08 reste une limite (§ 11). Sous `exclure` ou `H`, le défaut est traité en amont. La même règle est proposée pour les autres postes de la famille `engagement` : #366 (erreur sur le capital décès de C1, *mesuré*, M20).
> - **D03a sous H (M1228).** La « règle déclarée ; `jugement_expert`, code D03a » de la ligne n'existe pas pour l'âge d'un assuré. Sous H, l'unité est **arrêtée** `parametre_non_determine` ; sous X, elle est hors de la population (test « D03a : naissance de AS3 manquante »). Limite (§ 11) ; règle à spécifier au plan de B5b (#356).
> - **D07a sous H** (complément). Une survenance refusée de portée ligne d'un sinistre `deces` de l'assuré rend la date du décès connu non déterminée : arrêt `parametre_non_determine` (§ 5.7). Le lecteur des rentes en service (`rentes_a_date()`, B4) lit encore cette survenance brute : #365.
> - **D08 sous H : sens non signé (Q3 du rang 4b ; lecture du code et mesure).**
>   - *Trois voies.* Le rattachement n'agit qu'en S1, S1s et S2 ; en S3 et S4, aucune survie ni durée n'est lue :
>     - l'ancienneté de la loi de maintien est comptée depuis la survenance du sinistre initial (chaîne remontée, QB5-12) ;
>     - l'origine de la durée maximale aussi (`origine_duree_max`) ;
>     - en S2, le début des termes est la survenance du sinistre rattaché, sans nouvelle franchise (constat B).
>   - Les deux premières voies réduisent la durée restante et déplacent l'ancienneté lue. La troisième rend dus des jours de franchise. **Le sens de l'effet de H face à S n'est donc pas fixé** : il dépend de la situation, de la loi et des dates.
>   - *Mesuré* (M17, `construite-arret-01`, plan de I3) :
>     - sous D08 H : total 245 202,642872119 ; DI17B (S1) 20 094,784175, `jugement_expert`, code D08, entrée au 2025-01-05 ;
>     - sous D08 S : total 246 303,040129153 ; DI17B 21 195,181432, `exact`, entrée au 2025-05-20 ;
>     - H − S = −1 100,397257034.
>   - *En sens inverse* (test « constat B » : DI17B sans service ni paiement, en S2) : échus de 226 jours à 70 sous H, contre 196 jours sous S, soit +2 100.
>   - *Lecture.*
>     - H n'est pas une hypothèse prudente par construction : c'est la lecture contractuelle d'une rechute dans le délai (même arrêt, QB5-12, visée).
>     - Le plan choisit H ou S. L'écart se mesure en comparant deux plans (`docs/exigences.md`, E2.5) : c'est la sensibilité à restituer.
>     - Statut de l'unité sous H : `jugement_expert`, code D08 (inchangé).
>   - **D08 écartée** (verdict inconnu) : la ligne est lue comme un sinistre distinct, sans code ni trace par unité. Limite (§ 11, #357).

## 7. Données de test (M1181)

### 7.1 Lois fictives (aucune valeur de l'ANC)

- **`maintien_fictif_b5`** (format `anc_600_3`, statut `fictive`, provenance « loi fictive, sans source (tests B5) ») :
  - âges 23 (ligne ouverte) à 66, mois 0 à 36 ;
  - l(x, 0) = 10 000 et l(x, m + 1) = arrondi au dixième de l(x, m)(1 − q), avec q = 0,20 + 0,001(x − 23) pour m < 3 et 0,05 + 0,0005(x − 23) sinon ;
  - les valeurs sont écrites en littéraux, la table fait foi, non la formule ;
  - *mesuré* (M6) : l(23, 0:4) = 10000, 8000, 6400, 5120, 4864 ; l(40, 0:4) = 10000, 7830, 6130,9, 4800,5, 4519,7 ; l(66, 36) = 375.
- **`passage_fictif_b5`** (format `anc_600_4`) :
  - âges 20 (ligne ouverte) à 61, mois 0 à 35 ;
  - f(x, m) = arrondi au dixième de 0,10 × (l(x′, m) − l(x′, m + 1)), x′ = max(x, 23) ;
  - variante fautive : cellule (40, 10) portée à l(40, 10) − l(40, 11) + 5.
- **`maintien_vraie_v1_08`** (format `anc_600_3`, `fictive`) :
  - loi vraie de `-08` écrite au format natif, **constante en âge** (lignes 23 à 66 identiques) ;
  - l(m + 1) = l(m)(1 − q_m), avec q_m = reprise + décès + passage du mois m (`loi_vraie.txt`, lignes 175 à 177), m = 0 à 35, l(0) = 10 000, littéraux à 15 chiffres significatifs. q_36 n'est pas lu.
  - *Jugement de forme* : le mélange des arrêts sans suite (part 5 %, 15 à 60 jours) et le pas de 30 jours du simulateur ne sont pas représentables. Ce sont des écarts de convention et de modèle, mesurés au § 8.2.

### 7.2 Base construite `construite-arret-01` (fonction de `tests/`, arrêté 2025-12-31)

Contrats et garanties :
- **CT1** collectif : `incapacite` (franchise 30 j, `taux_indemnite` 0,7, `duree_max_jours` 1 095, `delai_rechute_jours` 60, `age_fin_service` 62, `continue`, `forfaitaire`, `mensuelle`, `echu`) et `invalidite` (pour K9 et K13) ;
- **CT2** : `incapacite` sous `deduction_securite_sociale` et `discontinue`.

| Cas | Contenu | Attendu |
|---|---|---|
| K1 | né 1985-06-15, survenance 2025-07-01 (âge 40), ouverture 2025-07-31 à 50,00 €/j, payé jusqu'au 2025-11-30 | S1 ; § 8.3 |
| K2 | comme K1 avec une `modification_montant` programmée au 2026-03-01 (52,00) | deux tranches |
| K3 | né 1990-03-10, survenance 2025-12-10 (âge 35), déclaré le 2025-12-15, sans service, salaire 36 500 | S2 en franchise, 70 €/j ; § 8.3 |
| K4 | S2 dont survenance + franchise ≤ A (instruction pendante) | échus nominaux de la fin de franchise à A |
| K5 | CT2, S2 | montant (0,7 − 0,5) × salaire / 365, `jugement_expert` (déduction, discontinue) |
| K6 | entrée 2025-03-01, sortie `reprise_travail` 2025-06-30, rechute 2025-07-20, nouvelle ouverture | ancienneté depuis le 2025-03-01, `jugement_expert` |
| K7 | sortie 2025-12-15, payé jusqu'au 2025-11-30 | S4 : 14 jours échus nominaux |
| K8 | `suspension` à A | S1s, `reprise_certaine` |
| K9 | `passage_invalidite` 2025-12-20, payé jusqu'au 2025-11-30 | S4 jusqu'au 2025-12-19 ; hors population future |
| K10 | 62 ans atteints le 2026-06-10 | fin par l'âge avant la durée maximale |
| K11 | âge à l'entrée 67 | hors des axes : arrêt sous `refus`, indicateur sous `derniere_valeur` (test unitaire) |
| K12 | entrée datée autrement que la survenance | R12 : NA sous `H`, calculé sous `conserver` |
| K13 | `entree_invalidite` puis `changement_categorie` | état `invalidite`, catégorie mise à jour |
| K14 | `passage_invalidite` sans entrée | D12, exclu |
| K15 | rechute 80 jours après la sortie | état antérieur, ligne `rechute_hors_delai` |
| K16 | sinistre en incapacité sans dossier | ligne `incapacite_sans_dossier`, non valorisé |
| K17 | D08 : nouveau sinistre 20 jours après une reprise | `H` : rattachement ; `S` : distinct |
| K18 | dossier `deces` du même assuré | sortie d'`etats_a_date()` pour `deces` inchangée |

### 7.3 Couples nouveaux (QB5-14, recommandé (a))

| Couple | Données | Plan | Arrêté | État au rang 4b |
|---|---|---|---|---|
| **I1** | `v1-modeste-08` | `incapacite` (périmètre `incapacite` seul, § 5.6 ; déclarations du jeu) | 2025-12-31 | `a_produire` |
| **I2** | `v1-modeste-08` | `incapacite` | 2024-12-31 | `a_produire` |
| **I3** | `construite-arret-01` | `incapacite_construite` (§ 5.6), échéanciers `tous` | 2025-12-31 | `a_produire` |

Produits par la CI au rang 4c (ADR 0011, point 25). (b) : I1 et I3 seuls, une référence de moins, sans second arrêté sur jeu simulé.

## 8. Tableau prévisionnel (rang 4b ; comptes sociaux)

### 8.1 Méthode

Le noyau ne porte pas encore `prorata_presence` : la valeur est calculée par un **prototype** qui n'appelle que des fonctions existantes du package :
- `survie_conditionnelle()`, `survie_effet()`, `ajouter_mois()`, `date_atteinte_age()`, `calculer_age()`, `duree_annees()`, `decomposer_date()`, `composer_date()` ;
- `.fenetre_serie()` et `construire_table()` pour les plafonds.

Il applique les règles des § 5.1 à 5.4 jour par jour : survie en fin de journée, grille des veilles des mois civils, termes mensuels échus, actualisation à la date du terme. La somme jour par jour est égale à la règle du noyau (flux du terme × moyenne des survies) quand le montant est constant dans le terme (*exact* par linéarité).

Limites du prototype :
- population reconstituée de la base brute (dates d'effet et de saisie au plus A, paiements réglés au plus A), non par la vue : *hypothèse* d'égalité, mesurée au rang 4b ;
- défauts et hypothèses du plan non appliqués.

### 8.2 Couples sur `-08` (M5, convention `exact_exact`)

| Grandeur | I1 (2025-12-31) | I2 (2024-12-31) |
|---|---|---|
| Sinistres en incapacité ; dont S2 | 8 ; 3 | 5 ; 1 |
| Échus non payés (nominal) | 9 293,13 | 6 914,24 |
| Valeur selon la spécification, taux 0, frais 0 | 153 945,21 | 78 431,07 |
| **Plan du couple** (taux 1,5 %, frais 1 % et 1 %, revalorisation 0) : **provision totale nouvelle de `incapacite`** | **≈ 153 388,39** | **≈ 78 428,57** |
| Plafond `ANC_143_12` ; dépassement | 0,0225 ; FALSE | 0,0225 ; FALSE |
| Vérité (loi vraie, pas de 30 jours, sans suite), taux 0 | 153 210,34 | 78 096,65 |
| Écart spécification / vérité | +0,480 % | +0,428 % |
| Écart-type de processus (constat, non restitué) | ≈ 61 851 | ≈ 23 006 |
| Statut attendu | `exact` (*hypothèse* : aucune hypothèse `H` lue) | idem |

Décomposition de l'écart de I1 :
- **grille** (mois civil face au pas de 30 jours) : −0,114 %, soit 153 945,22 face à 154 121,28 (M2, `exact_365`) ;
- **sans suite** (loi déclarée sans le mélange) : +0,59 %, soit 154 121,28 face à 153 210,37. Facteur π_ss de 0,049 et 0,0145 sur SI0213 et SI0210, seuls arrêts de moins de 60 jours.

Ce sont une erreur de convention et une erreur de modèle. Aucune erreur d'estimation (la loi du plan est la loi vraie).

Lectures de l'instant, sur I1 à taux 0 (M2) : début 154 266,89 ; milieu 154 106,06 ; **fin 153 945,22**. Sensibilités (M2) : taux 1,5 % sans frais : 151 869,46 ; `jours_par_an` = 360 : 154 556,76.

**Quinze couples existants** : `identical()` (*hypothèse*, précédent de B4 : catalogue augmenté hors du périmètre des plans).

### 8.3 Base construite (M6, `exact_exact`, loi `maintien_fictif_b5`)

| Cas | Âge à l'entrée | Termes futurs, taux 0 | Échus | Plan I3 (taux 2,5 %, frais 1 %) |
|---|---|---|---|---|
| K1 | 40 | 21 033,9550469249 | 1 550,00 | 20 763,0009527323 + 1 565,50 |
| K3 | 35 | 21 266,5601869279 | 0 | 20 939,9189590471 |

Ce sont des valeurs d'ancrage du prototype : `coder` les retrouve par un chemin indépendant, à tolérance. Les autres cas sont calculés au rang 4b et validés par `actuary`. Pour I3, avec `tme_fictive_b4`, le plafond vaut 0,015 ; taux retenu 0,025 → `depassement` TRUE. Le total de I3 est mesuré au rang 4b.

> *Annotation du 11 décembre 2026 (version `1.1.0`, remesure à `a8e1701` ; M11, § 13)* : prototype réécrit (les scripts de `6379588` étaient hors dépôt). Il n'appelle que `survie_conditionnelle()`, `ajouter_mois()`, `date_atteinte_age()`, `calculer_age()` et `duree_annees()` du package installé, ainsi que la loi `b5_maintien_fictif()` de `tests/b5_lois.R`. Règles des § 5.1 à 5.4, jour par jour, en fin de journée, termes mensuels échus datés du dernier jour du mois, `exact_exact`, `uniforme`.
>
> | Grandeur | 1.0.x (`6379588`) | 1.1.0 (`a8e1701`) | Écart |
> |---|---|---|---|
> | I1 : sinistres ; dont S2 | 8 ; 3 | 8 ; 3 | 0 |
> | I1 : échus non payés | 9 293,13 | 9 293,13 | 0 |
> | I1 : valeur, taux 0, frais 0 | 153 945,207678371 | 153 945,207678371 | 0 |
> | I1 : plan du couple (1,5 % ; 1 % ; 1 % ; revalorisation 0) | 153 388,387933797 | 153 388,387933797 | 0 |
> | I2 : sinistres ; dont S2 | 5 ; 1 | 5 ; 1 | 0 |
> | I2 : échus non payés | 6 914,24 | 6 914,24 | 0 |
> | I2 : valeur, taux 0, frais 0 | 78 431,068229618 | 78 431,068229618 | 0 |
> | I2 : plan du couple | 78 428,574464847 | 78 428,574464847 | 0 |
> | Plafond `ANC_143_12` de I1 et I2 (`tme_fictive_v1_03`) ; de I3 (`tme_fictive_b4`) | 0,0225 ; 0,015 | 0,0225 ; 0,015 sous les deux valeurs de `fin_fenetre_143_12` | 0 |
> | K1 : termes futurs taux 0 ; échus | 21 033,9550469249 ; 1 550,00 | 21 033,9550469249 ; 1 550,00 | 0 |
> | K3 : termes futurs taux 0 | 21 266,5601869279 | 21 266,5601869279 | 0 |
> | K1 : colonne « Plan I3 » du § 8.3 | 20 763,0009527323 + 1 565,50 | 20 763,0009527323 + 1 565,50 **sous revalorisation 0** | 0 |
> | K3 : colonne « Plan I3 » du § 8.3 | 20 939,9189590471 | 20 939,9189590471 **sous revalorisation 0** | 0 |
>
> - **Constat (QB5a-10)** : la colonne « Plan I3 » du § 8.3 est **sans revalorisation**, alors que le plan de I3 (§ 5.6, visé) déclare `revalorisation$rentes$incapacite` à 0,01 et 0,01. *Prototype* sous la lecture « montant du jour × 1,01^(année du jour − année de l'ancre), ancre max(A, `date_effet_montant`) » : K1 = **21 067,1066029627** (+ 1 565,50 d'échus, non revalorisés) ; K3 = **21 054,4952359825**. Ces deux valeurs ont le statut d'*approximation numérique du prototype sous une lecture de la règle `palier_1er_janvier`* : `coder` les retrouve par le noyau au rang 4b, ou explique l'écart. Les valeurs sans revalorisation restent des valeurs d'ancrage du noyau, à tester sous un plan à revalorisation nulle.
> - **Constat de population** : reconstituée de la base brute, la population égale celle de M1 (8 et 5) **seulement si** les événements d'un même jour sont départagés dans l'ordre de `.dernier_evenement()` (date d'effet, puis ordre du type, puis date de saisie). Sans ce départage, SI0065 et SI0208, dont l'entrée et la sortie `reprise_travail` tombent le même jour (EV00137 et EV00138 ; EV00471 et EV00472), sortent en incapacité, ce qui donne 10 et 6 sinistres. L'automate du package départage déjà dans cet ordre (*lu*, `R/donnees.R:757-758`). Cas à reprendre dans `construite-arret-01` (entrée et sortie le même jour).
> - **Non remesurés** : vérité (153 210,34 ; 78 096,65), écarts, décomposition grille / sans suite, écarts-types, sensibilités de M2. Leurs entrées sont inchangées (`git diff --stat 6379588 a8e1701 -- inst/extdata/jeux/v1-modeste-08` ne rend rien), mais aucun chiffre n'est recopié comme remesuré.
> - **Quinze couples existants** : `identical()` attendu au rang 4b (*hypothèse*, constat par les batteries).

## 9. Écarts de lettre et lectures proposées

0. *Ajout du 10/12/2026 (version 1.0.5)* : **classe `eteint` du dictionnaire** (`types_evenements.csv`, `etat_vers` = `eteint:deces`, lue par `.pas_d12()`) **et état `deces` du catalogue** (§ 4.2). *Lecture* : la classe du dictionnaire désigne la nature de la transition, l'état du catalogue la valeur restituée ; la correspondance est portée par une table unique (critère 6 du § 4.5). À annoter en fin de branche.
1. **`indemnite_journaliere`, type de flux de la liste indicative de l'ADR 0010, point 16 : non introduit.** *Lecture proposée* : la liste du point 16 est indicative ; le flux des indemnités est un `rente_periodique` que distingue la règle de présence. `indemnite_journaliere` reste une valeur de `prestations.type_prestation` du dictionnaire : aucune confusion dans la base. L'échéancier distingue les indemnités par `garantie` et `poste`. À annoter en fin de branche (retrait de la valeur indicative) ; à rouvrir seulement si un relecteur veut un type distinct dans l'échéancier.
2. **Lien `maintien_garantie_deces` (ADR 0010, point 16) face à `maintien_deces` (recensement, § 12).** *Lecture proposée* : le nom du **lien du catalogue** est `maintien_garantie_deces`, conforme à `CONTEXT.md` (« toujours en entier »). `maintien_deces` reste le nom de la **colonne du dictionnaire**. Le recensement est à corriger dans sa lettre au plan de B5c. Aucun effet en B5 (aucune ligne de `liens.csv`).
3. **`age_anciennete` dans `transitions.csv` face à `age;anciennete` au recensement.** *Lecture proposée* : deux fichiers, deux grammaires, déjà en usage (ligne du remariage). `transitions.csv` porte `age_anciennete` (colonne descriptive, liste fermée `.AXES_TRANSITION`, M1111) ; `usages_tables.csv` porte `age;anciennete` (contrôle d'admission, M1103). Le bloc `transitions.csv` du recensement (§ 12) est une erreur de lettre.
4. **Valeur de test de l'annotation de l'ADR 0014** (« la forme n × (1 − q/2) […] sert de valeur de test »). Elle n'est exacte que sous la lecture « milieu ». Sous la lecture recommandée (QB5-1 (a)), la valeur de test est n − q(n + 1)/2 (26,9465 pour n = 30, q = 0,197 ; M6). À annoter en fin de branche.
5. **Recensement, § 4.2 et § 5.3** : « cellule vide → hors des axes » à corriger en « hors domaine » sous QB5-4 (a).
6. **`colonnes.csv:89`** : la lettre « un arrêt encore en franchise est un tardif de la garantie » contredit M1184 (version du dictionnaire ou note documentaire, § 6).
7. **#343 et P3, critère 4** (« chaque format natif », 600-2 compris) face à l'annotation de l'ADR 0009 (forme de 600-2 au plan de B5b) : QB5-7.

> *Annotation du 11 décembre 2026 (version `1.0.8`, fin de branche)* :
> - **Point 0 soldé.** La lecture est retenue et implémentée : une seule table de correspondance, `.ETATS_CATALOGUE_ARRET` (`R/donnees.R:523-524`, `eteint` → `deces`), avec un test de concordance au dictionnaire. La documentation le dit (« Dossiers de l'arrêt de travail »). Ni version du dictionnaire ni ADR.
> - **Points 1, 3 et 4** : reportés avec #345 (aucun type de flux, aucune ligne de `transitions.csv`, aucune valeur de test du noyau dans B5). Les annotations d'ADR du § 12 viennent avec la branche d'accueil.
> - **Point 2** : inchangé (B5c).
> - **Point 5** : ouvert. Le recensement écrit encore « point hors axes » pour les cellules vides de 600-2 (§ 4.2, l. 113 ; § 5.3, l. 203), à lire « hors domaine » sous QB5-4 (a) (M1195) ; à annoter au plan de B5b (format de 600-2, #349, #347). *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête, version `1.1.3`)*
> - **Point 6** : ouvert (`colonnes.csv:89` inchangé) ; à porter avec #345, la population de M1184 étant celle du poste.
> - **Point 7** : soldé par QB5-7 (a) (M1195) ; format de 600-2 en B5b (#349).
>
> *Annotation du 11 décembre 2026 (version `1.1.0`)* : points 1, 3 et 4 à annoter en fin de B5a (plan de B5a, P4, point 4 : ADR 0010, 0014). Point 6 porté avec #345 (§ 5.10). Points 2 et 5 inchangés (B5c, B5b). **Point 8 ajouté** : point 9 de la liste de reprise de #345, lettre « fin_service » face à la règle. La sortie du sinistre est un événement apparié, et le montant d'un `fin_service` n'est pas lu. L'erratum `1.1.0` du § 4.2 fait foi.

> *Annotation du 12 décembre 2026 (version `1.1.1`, fin de B5a)* :
> - **Points 1, 3 et 4 soldés** par les annotations de fin de branche d'`architect` du 12 décembre 2026 (`b284384`) :
>   - point 1 : `TYPES_FLUX` inchangé, sans `indemnite_journaliere` (ADR 0010, point 16) ;
>   - point 3 : `age_anciennete` dans `transitions.csv` (l. 6 à 8), `age;anciennete` dans `usages_tables.csv` (l. 6), même annotation ;
>   - point 4 : valeur de test n − q(n + 1)/2 = 26,9465, à l'ADR 0014 ; critère 3 du rang 4a mesuré à 26,9465 (`dc1f813`, *rapporté*).
> - **Point 6** : issue **#364** (M1235 ; E-3 de `regulatory`). Le code applique déjà M1184 ; seule la définition du dictionnaire est en cause.
> - **Point 8** : inchangé. L'erratum `1.1.0` du § 4.2 fait foi ; la précision de #354 est au § 4.2 (annotation `1.1.1`).
> - Points 2 et 5 : inchangés (B5c, B5b).

## 10. Points de décision du mainteneur (visa 0d-2)

| N° | Question | Options (recommandée en premier) | Motif |
|---|---|---|---|
| **QB5-1** | Instant de la journée du prorata | **(a) fin de journée** ; (b) milieu ; (c) début | Seule cohérente avec `instant_date = fin_journee` (une date vaut la fin de sa journée) et avec le simulateur, qui verse jusqu'à la veille de la fin. L'énumération de sa règle rend 0,898216666666667, égal à la lecture (a) au bit près (M4). Écart (a)/(c) sur I1 : −0,21 % |
| **QB5-2** | Jours par an | **(a)** constante interne de 365 pour montant annuel ↔ jour (neutre sur les indemnités) et paramètre `jours_par_an` ∈ {365, 360} de la méthode, exigé sous elle seule, pour la reconstitution S2 ; (b) `conventions$decompte_jours` (sous `exact_exact`, 366 jours une année bissextile : montant journalier variable selon l'année, sans règle de contrat) ; (c) entrée nouvelle de `conventions` exigée de tout plan | (a) préserve le rejeu (ADR 0007, point 6). En B5b, la constante cesse d'être neutre pour une rente d'invalidité proratisée : à revoir à son plan |
| **QB5-3** | Ancre de la grille des anciennetés | **(a)** veille de `ajouter_mois(entrée, m)`, fin de journée ; (b) le jour lui-même | (a) : même règle que les âges (#291). Sous (b), le jour d'entrée tomberait avant la grille |
| **QB5-4** | Cellule vide de 600-2 | **(a) hors domaine** (M1027 ; recensement corrigé) ; (b) hors des axes, traitée selon `hors_axes` (`probabilite()` modifiée) | § 2.4 |
| **QB5-5** | Situations S1 et S2 | **(a)** une ligne `situation_indemnites` par unité hors S1 ; (b) une ligne de décompte par poste ; (c) colonne (régénération de structure) | (a) : traçable par dossier, sans changer l'objet |
| **QB5-6** | Lieu d'appel du contrôle de cohérence | **(a)** orchestration après `resoudre_tables()`, appel codé en B5b avec `usage_part` ; fonction et tests en B5 ; (b) dans `resoudre_tables()` (lirait le catalogue) ; (c) dans l'adaptateur de `passage_pondere` (une fois par poste lecteur) | § 2.5 |
| **QB5-7** | Format de 600-2 | **(a)** reporté à B5b, avec son premier lecteur ; #343 porte 600-3, 600-4, le contrôle et la règle des cellules vides (accord sur le périmètre de l'issue, commentaire sur #343) ; (b) dans #343 dès B5 | Trois irrégularités de 600-2 (ligne 61, entrée avant 20 ans, jonction des blocs) sont des décisions du mainteneur que `regulatory` renvoie à B5b (R-AT, « Décisions non résolues »), et l'annotation de l'ADR 0009 y place sa forme *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête, version `1.1.3`)* |
| **QB5-8** | Origine de `duree_max_jours` | paramètre `origine_duree_max` sans défaut ; plans des couples : **`survenance`** (simulateur) | dictionnaire muet (recensement, § 4.4) |
| **QB5-9** | Sinistre en incapacité sans dossier | **(a)** indicateur, non valorisé, limite ; (b) unité à clé composite valorisée en S2 (précédent de B4b) | 0 cas dans `-08` ; logique de population à reprendre en B5d |
| **QB5-10** | Échus non payés des arrêts sortis au plus A (S4) | **(a)** dans le poste ; (b) hors du poste, limite | PSAP de 143-10, même rattachement ; 0 cas dans `-08` (M3) |
| **QB5-11** | Second critère de #170 (`.service_k3()` sous `H`) | **(a)** au rang 3 ; (b) issue sœur | § 4.4 |
| **QB5-12** | Ancienneté et durée maximale après une rechute | **(a)** depuis la survenance d'origine, interruption comprise, une valeur en v1, unité `jugement_expert` ; (b) interruption exclue | (a) : lettre de 600-3 (« mois écoulés depuis l'arrêt ») et règle de D08 sous `H` |
| **QB5-13** | R12 sous `H` (entrée datée autrement que la survenance) | **(a)** état non déterminé, unité arrêtée (lettre de #170) ; (b) entrée lue à la survenance, `jugement_expert` | Le critère de #170 nomme ce cas |
| **QB5-14** | Couples nouveaux | **(a)** I1, I2, I3 ; (b) I1, I3 | § 7.3 |
| **QB5-15** | Nœud de revalorisation | **(a)** `revalorisation$rentes$incapacite` (validateur partagé) ; (b) nœud `indemnites` | lettre |
| **QB5-16** | Tableau prévisionnel et valeurs des plans | validation du § 8 comme annonce (ordre de grandeur) et des valeurs du § 5.6 ; valeurs exactes visées au rang 4b | précédent de QB4c-8 |

## 10 bis. Points de décision du mainteneur (visa 0d de B5a) (*ajouté le 11/12/2026, version `1.1.0`*)

QB5a-0 : visa de la lettre de la version `1.1.0` (noms, valeurs, critères des § 3.1, § 4.2, § 4.5, § 5.10), sous les options retenues ci-dessous.

| N° | Question | Options (recommandée en premier) | Motif |
|---|---|---|---|
| **QB5a-1** | Nom et valeurs de l'entrée de #348 | **(a)** `fin_fenetre_143_12` ∈ {`mois_clos_arrete`, `decalage_publication`}, chaîne ; (b) entier `decalage_143_12_mois` ∈ {0, 1, 2}, indépendant de `decalage_publication_mois` | (a) : les deux lectures de #348, la seconde liée au décalage déclaré (une seule source) ; `mois_clos_arrete` est défini pour un arrêté quelconque. (b) permettrait un décalage 2 pour 143-12 et 1 pour A132-1, sans lecture du texte qui le motive, et « 0 » serait faux en cours de mois |
| **QB5a-2** | Entrée déclarée hors d'un poste de 143-12 | **(a)** admise et canonisée, non lue ; (b) refus `plan_invalide` | (a) : règle d'exigence de B2, § 2.3, appliquée à tout le plan ; (b) en ferait une exception. Quinze couples `identical()` sous les deux |
| **QB5a-3** | Dérivation de l'obligation | **(a)** liste unique `.METHODES_ANC_143_12`, lue par le validateur et par la restitution ; (b) dérivée de la colonne `provision_comptes_sociaux` du catalogue | (a) : exigence tirée de la méthode (§ 5.4, ADR 0014, point 28) ; précédent de `.METHODES_PROSPECTIVES`. (b) lierait une règle de plan à un libellé comptable |
| **QB5a-4** | Valeur de l'entrée dans les plans des couples nouveaux | **(a)** I1, I2 `decalage_publication` ; I3 `mois_clos_arrete` ; (b) les trois sous `mois_clos_arrete` | (a) : chaque valeur portée par un couple (couverture) ; plafond identique sous les deux (M8) |
| **QB5a-5** | Portée du prédicat de #350 | **(a)** dans `.ij_en_vigueur()`, règle unique, avec `indetermine$ij_en_vigueur` dans `.composantes_dossiers()` ; (b) dans `etats_a_date()` seul, la composante de l'enjeu lisant toujours le montant brut (limite, issue) | (a) : une règle, une implémentation ; quinze couples `identical()` (M10). (b) garde deux lectures d'une même règle |
| **QB5a-6** | Finesse du prédicat de #350 | **(a)** approximation par excès : toute colonne lue de tout événement apparié ; (b) Kleene exact (événements qui peuvent être le dernier) | (a) : précédent de D08, E-15 (e), jamais par défaut ; (b) demande une énumération pour un gain sans cas mesuré |
| **QB5a-7** | Restitution du délai non déterminé (#351) | **(a)** attribut nouveau `rechutes_delai_non_determine` (cause `delai_absent_ou_multiple`, `delai_refuse`) ; (b) lignes de `rechutes_hors_delai` à délai NA | (a) laisse intacte la lettre de l'erratum `1.0.8` (« un délai non déterminé ne donne aucune ligne »). (b) la change (plan de B5a, P3 bis, point 5) |
| **QB5a-8** | Garde de l'extension d'`adm_par` (#351) | **(a)** unités de l'arrêt de travail dont la trajectoire porte une rechute qui rend l'état antérieur ; (b) toutes les unités de l'arrêt de travail (lettre du point 10 de la liste) | Le délai ne décide de rien sans rechute ; (b) arrêterait des unités dont la valeur ne dépend pas du délai. Écart de lettre avec la liste de reprise (texte d'`architect`, sans numéro M) |
| **QB5a-9** | Exclusions du dernier alinéa de 143-12, illisibles dans la base | **(a)** ligne restituée pour tout le poste, limite déclarée (§ 11) ; (b) mention `;exclusions_143_12_non_lues` dans `detail` (extension de la lettre visée du § 3 : P3 bis, point 5) ; (c) version du dictionnaire (hors B5a) | Indicateur seul, aucun taux modifié ; (c) relève d'une version du dictionnaire |
| **QB5a-10** | Colonne « Plan I3 » du § 8.3 | **(a)** relue « revalorisation 0 », valeurs d'ancrage du noyau ; valeurs revalorisées du prototype (21 067,11 ; 21 054,50) retrouvées au rang 4b ; (b) plan de I3 ramené à une revalorisation nulle | (b) changerait le § 5.6 visé (M1195 à M1199) |
| **QB5a-11** | Attribut `rechutes_delai_non_determine` et nouveaux codes | **(a)** matérialisés par `architect` en fin de branche (ADR 0010, point 14 ; point 6 : codes `rechute_hors_delai`, `situation_indemnites`, `incapacite_sans_dossier`) ; (b) dès le rang 3 | (a) : précédent des attributs du rang 3 de B5, annotés au rang 0 de B5a |

Aucun point visé en 0d-2 de B5 (M1195 à M1199) n'est changé au-delà de sa lettre, sauf si l'option (b) de QB5a-7, QB5a-9 ou QB5a-10 est retenue.

## 11. Limites déclarées

- *Ajout du 10/12/2026 (version 1.0.5)* : `cloture_dossier` (garanties « toutes ») n'est lu par aucune règle de l'arrêt de travail en v1 : un dossier clos alors que son sinistre est en incapacité serait valorisé. Limite déclarée, à rouvrir en B5b ou B5d. *Annotation du 22 décembre 2026* : inexact. `cloture_dossier` est lu par la classe de service du dossier (`.statut_service()`) : le dossier passe en S3, sans terme futur, ou arrête le poste si aucun service n'a été ouvert (mesuré sur la base de I3). Seul l'automate ne le lit pas.
- Aléa de processus non restitué en B5 (§ 5.8) : B5b.
- Rechute après l'arrêté non provisionnée (M1191), mesurable au réalisé / attendu.
- Franchise discontinue comptée comme continue (`jugement_expert`).
- Sinistre en incapacité sans dossier non valorisé (QB5-9 (a)) : 0 non prudent, signalé.
- Probabilité de refus d'un dossier en instruction pendante non modélisée (S2 valorisé comme accepté).
- Terme à échoir daté au plus A couvrant des jours postérieurs : échu, de probabilité 1 (coupure du noyau).
- Montant S2 reconstitué sans arrondi au centime (le simulateur arrondit : écart d'au plus 0,005 €/j, non mesuré).
- `colonnes.csv:89` contraire à M1184 jusqu'à une version du dictionnaire.
- Lois de l'ANC : aucune vérification en CI (licence, #9).
- *Ajouts du 11/12/2026 (version `1.1.0`)* :
  - Exclusions du dernier alinéa de 143-12 non lisibles (aucune colonne du dictionnaire) : ligne `ANC_143_12` restituée pour tout le poste (QB5a-9).
  - Prédicat de la règle `ij_en_vigueur` par excès : un refus qui ne pourrait pas changer le dernier événement rend quand même l'unité non déterminée (QB5a-6).
  - Délai de rechute lu sur le code de garantie brut (point (ix), aucun cas mesuré).
- *Ajouts du 12/12/2026 (version `1.1.1`, fin de B5a)* :
  - **D08 écartée (M1231).**
    - Le cas : la règle D08 sous `H` n'est pas tranchée, soit parce que son verdict est inconnu (délai de rechute refusé ou absent pour une paire candidate), soit parce qu'une valeur refusée lue par le verdict le rend non déterminé. D07a est dans le même cas.
    - L'effet : la ligne est lue telle quelle, le sinistre est valorisé comme distinct, et l'unité garde le statut `exact`, sans code.
    - La seule trace est une ligne agrégée de `controles_non_executes` au bilan (code, table, colonne, cause), sans identifiant.
    - Écart au témoin à délai lu : 1 100,40 sur DI17B (base d'essai, message de `1e46e43`, *rapporté*), égal à l'écart H − S mesuré au § 6 (M17). Trace par unité : #357.
  - **Arrêt de travail sorti sans service ouvert** (constat C du rang 4b, M1232). Sans ouverture ni période payée, le premier jour non payé est indéterminé : pas de situation S4. Les indemnités dues entre la fin de franchise et la sortie ne sont pas valorisées (0 non prudent, sans signalement propre). #358, destination proposée B5d.
  - **S3 et S4 : échus bornés par la gestion** (lecture du code ; § 5.2, annotation `1.1.1`). Les échus courent jusqu'à la veille de l'extinction ou de la sortie, sans borne par la durée maximale ni par `age_fin_service` (lettre du § 5.2). Une sortie saisie au-delà du terme contractuel compte les jours entre les deux : sens prudent, non mesuré, aucun cas dans les bases.
  - **D03a de l'assuré sous H** (M1228) : arrêt de l'unité, la règle déclarée du § 6 n'existant pas ; #356 (B5b).
  - **Loi de 600-3 publiée** (M1229). Dans le recueil ANC consolidé au 1er janvier 2025, elle n'est pas non croissante aux âges 62 à 66, et la contrainte 8 du format `anc_600_3` la refuse. Aucun calcul n'est possible sous la loi réglementaire telle que publiée dans le recueil ; format inchangé ; #355.
  - **Sens de D08 sous H non fixé** (§ 6, annotation `1.1.1`) : H n'est pas prudent par construction ; la sensibilité H / S se lit sur un second plan.
  - **Chaîne de D08 et décès connu : lectures hors de l'unité** (revue finale de B5a : constat m-4, questions Q-a et Q-b d'`audit` ; #367) :
    - *Maillon postérieur à l'arrêté.* Un maillon de la chaîne de D08 dont la survenance suit l'arrêté (D02a `conserver`) forme une paire, et sa survenance est rendue ; `min(entrée, initiale)` l'ignore. L'unité est alors valorisée depuis sa propre survenance, ce qui est la valeur sous D08 S, mais elle porte le code D08 et le statut `jugement_expert`. *Mesuré* (M15) : SI17 au 2026-01-10 ; DI17B à 21 195,18, `jugement_expert`, D08 ; total 246 303,04, égal au total sous D08 S.
    - *Ex-æquo.* Deux sorties candidates ex-æquo de S1 différents sont départagées par l'ordre des lignes de la table (tri stable) ; une sortie non déterminée ex-æquo ne prime que si elle la précède. Le résultat dépend donc de l'ordre des lignes de la base, contre le principe des arbres de D08 (`.ORDRE_D08`, « indépendant de l'ordre des lignes »). *Mesuré* par le test « M1 (m-1) » : 2025-01-05 ou NA selon la place de EV5Z.
    - *Motif.* Une valeur refusée lue hors de l'unité (survenance d'un maillon de la chaîne, survenance d'un sinistre `deces` sous D07a H) arrête le poste au motif `parametre_non_determine`, non au motif du refus, et la cellule n'expose pas la ligne (`refus_ligne`). *Mesuré* (M16) : survenance de SI17 refusée → `parametre_non_determine`, DI17B ; survenance de SI17B, sinistre de l'unité, refusée → `D02c`, DI17B. Aucune provision n'est calculée sur la valeur refusée ; seul le motif diffère.

## 12. Points pour l'architecte et pour `regulatory`

- **Architecte** (fin de branche) : § 9, points 1, 4 et 7 (ADR 0010, 0014, 0009) ; colonne `regle_presence` et constante 365 (ADR 0014) ; règle de la ligne ouverte par la conversion (ADR 0009, précision 3) ; codes d'indicateur nouveaux (ADR 0010, point 6) ; `CONTEXT.md` (« Règle de présence » : noms de code fixés ; « Arrêt de travail » : S1 à S4).
- **`regulatory`**, en aval de #344 : borne 0 de la branche négative. En aval de #345 : lecture de l'art. 7 de la loi n° 89-1009 pour la non-lecture de la couverture à l'arrêté (§ 5.2) ; rattachement de S4 en PSAP de 143-10.
- *Ajout du 11/12/2026 (version `1.1.0`, B5a)* :
  - **Architecte** : annotation de l'ADR 0007 après 0d (entrée `fin_fenetre_143_12`, liste `.METHODES_ANC_143_12`) ; en fin de B5a, ADR 0010 (attribut `rechutes_delai_non_determine`, codes d'indicateur, prédicat de la règle `ij_en_vigueur`), ADR 0014 (§ 9, point 4 ; aucun ADR nouveau, annotation `1.1.0` du § 5).
  - **`regulatory`** : en aval du rang 1, la fenêtre (deux lectures, choix déclaré au plan) ; en aval du rang 4b, le rattachement et les exclusions (§ 5.10, point 3, dont l'*interprétation* sur le 3° de L310-1) ; en fin de branche, la date du droit (#352).
- *Ajout du 12/12/2026 (version `1.1.1`)* :
  - **Jour au point de survie nulle** (rang 4a, `dc1f813` ; précision du § 5.1, règle de présence `prorata_presence` ; pour `architect` et `docwriter`, documentation, partie « engagement », noyau, point 4).
    - *Règle.* Un jour dû est un jour j de la tranche dont l'instant de survie (la fin de la journée j) précède strictement le point de survie nulle de la loi, c'est-à-dire la première date de la grille où la survie devient nulle (q = 1). Le jour dont la fin coïncide avec ce point n'est **pas dû** (`.jours_dus()`, `R/engagement.R:540` : j ≤ horizon − 1) ; le terme porte alors n − 1 jours. C'est la règle du mois de l'issue 291 (`.mois_dus()` : mois dû si son instant p − 1 précède le point), transposée au jour.
    - *Valeur.* Elle est inchangée à montant journalier constant sur le groupe (tranche, terme), puisque le jour exclu aurait une survie nulle : égalité mathématique, non nécessairement au bit près. Seuls le flux et la probabilité restitués dans l'échéancier changent de lettre. Le montant est constant par groupe par construction : termes calendaires alignés sur janvier, revalorisation au palier du 1er janvier, tranches coupées aux événements de montant.
    - Cas q = 1 testé au rang 4a (`uniforme` et `force_constante`, zéros exacts à tolérance nulle).
  - **`regulatory`** : la réserve sur R343-7 et L310-1 (non relus, Légifrance en 403) est maintenue (M1234).

## 13. Mesures (commandes et sorties)

Environnement : `Rscript`, R 4.3.3, à `6379588`. `charger.R` source chaque fichier de `R/` par `sys.source()` dans un environnement attaché, le package n'étant pas installé (`library(provie)` : « there is no package called 'provie' »). Scripts sous le répertoire temporaire de la consultation, hors dépôt.

- **M1** `m1_population.R` (lecture de `base/` et `verite/` de `-08`) : 8 sinistres en incapacité vraie à 2025-12-31.

  | Sinistre | Survenance | Ouverture du service | Montant (€/j) | `fin_payee` | Flux futurs vrais |
  |---|---|---|---|---|---|
  | SI0140 | 2023-03-16 | 2023-06-14 | 39,32 | 2025-11-30 | 4 089,28 |
  | SI0166 | 2024-04-13 | 2024-07-12 | 53,89 | 2025-11-30 | 26 837,22 |
  | SI0192 | 2025-05-03 | 2025-08-01 | 50,44 | 2025-11-30 | 2 824,64 |
  | SI0200 | 2025-08-12 | 2025-11-10 | 47,18 | 2025-11-30 | 1 604,12 |
  | SI0202 | 2025-09-03 | 2025-12-02 | 112,58 | NA | 10 132,20 |
  | SI0207 | 2025-10-20 | aucune | — | — | 0 |
  | SI0210 | 2025-11-08 | aucune | — | — | 59 747,25 |
  | SI0213 | 2025-11-29 | aucune | — | — | 0 |

- **M2** `m2_proto.R` : q_0..q_3 = 0,382 ; 0,304580274074992 ; 0,244285730899422 ; 0,197328293459355. Totaux à taux nul : `mois_fin` 153 945,22 ; `mois_milieu` 154 106,06 ; `mois_debut` 154 266,89 ; `j30_fin` 154 121,28 ; échus 9 293,13 ; écart relatif `mois_fin`/`j30_fin` − 1 = −0,00114. Taux 1,5 % : 151 869,46. `jours_par_an` 360 : 154 556,76. Bornes des tranches : SI0140 du 2025-12-01 au 2026-03-15 ; SI0213 du 2026-02-27 au 2028-11-28.
- **M3** `m3_echus_clos.R` : « 2025-12-31 : arrets sortis au plus A avec indemnites echues non payees : 0 ; montant nominal 0 » ; même sortie à 2024-12-31.
- **M4** `m4_mesures.R` : « debut 0.904783333333333 milieu 0.9015 fin 0.898216666666667 » ; « simulateur (enumeration exacte) : 0.898216666666667 » ; plafonds du tableau du § 3.
- **M5** `m5_verite.R` puis `m5b.R` (même script sous `exact_exact`) :
  - 2025-12-31 : 8 sinistres, 3 en S2 ; spécification 153 945,207678371 dont échus 9 293,13 ; vérité 153 210,343562931 ; écart 0,00479643931571427 ; plan des couples 153 388,387933797 ; écart-type 61 851,0663570389 ;
  - 2024-12-31 : 5 sinistres, 1 en S2 ; 78 431,068229618 dont échus 6 914,24 ; vérité 78 096,6509457763 ; écart 0,00428209506799337 ; plan 78 428,574464847 ; écart-type 23 005,8970604431 ;
  - `exact_365` : 153 945,223138081 ; 153 210,366681343 ; 153 388,156544921.
- **M6** `m6_construite.R` : « l(23, 0:4) = 10000 8000 6400 5120 4864 ; l(66, 36) = 375 ; l(40, 0:4) = 10000 7830 6130.9 4800.5 4519.7 » ; K1 : 40, 21033.9550469249, 1550 ; K1 au plan : 20763.0009527323, 1565.5 ; K3 : 35, 21266.5601869279, 0 ; K3 au plan : 20939.9189590471, 0 ; « terme = un pas : debut 27.1435 milieu 27.045 fin 26.9465 ».
- **Lectures de code** (à `6379588`) :
  - `formats_tables()` (`R/tables.R:62`), `construire_table()` (`:108`), `probabilite()` (`:321`), `resoudre_tables()` (`:381`), `.fenetre_serie()`, `plafond_a132_1()`, `indicateur_hors_axes()` ;
  - `etats_a_date()` (`R/donnees.R:532`), `TYPES_AUTOMATE` (`:498`), `.statut_service()`, `rentes_a_date()` (`:7391`), `COMPOSANTES_ENJEU` (`:89`, règle `ij_en_vigueur`) ;
  - `.lire_loi_rente()`, `.probabilite_rente()`, `.statut_lois_rente()`, `.mois_dus()`, `.arrerages_rente()`, `vap_rente()` (`R/engagement.R:388` à `:800`), `COLONNES_DOSSIERS` ;
  - `.v_taux_technique()` (admet `taux_tarif`), `.v_conventions()`, `DECOMPTES_JOURS` (`R/plan.R`) ;
  - `.AXES_TRANSITION`, `.NATURES_TABLE`, `.PAS` (`R/garanties.R:56-58`) ;
  - `R/simulation.R` : `.tirer_sinistres`, `.trajectoire_arret` (sortie au jour `floor(U × 30)` du pas, terme = survenance + `duree_max_jours`), versement des indemnités (`round(taux_indemnite × salaire / 365, 2)`, du jour de fin de franchise à la veille de la fin, mensuel échu) ;
  - `grep -n "D02a" tests/jeux_v1.R` : `engagement = "conserver"` (`:185`).
- **Issues** lues par l'API REST : #343 (et son commentaire du 10/12, M1194), #344, #345, #170 (trois commentaires, dont celui du 27/11 sur `.service_k3()`).
- **Non mesuré** : comportement du noyau sous `prorata_presence` (non codé) ; population par la vue ; statut exact des unités de `-08` sous les hypothèses du plan ; invariance des quinze couples et du bilan (*hypothèses*, rangs 1 à 4b) ; total de I3.
- *Mesures de la version `1.1.0`* (le 11/12/2026, à `37579e0`, arbre de `a8e1701` ; R 4.3.3 ; package installé par `installer_provie()` de `tests/harnais.R`, puis `source("tests/references.R")` ; scripts hors dépôt, sous le répertoire temporaire de la consultation) :
  - **M7** `m_couples.R` : pour chaque couple, `.methodes_declarees(plan$postes)`, `plan$tables$serie_tme`, `calculer_couple()`. Sortie :
    - J1 à V2 : « garanties=deces | methodes=capital_dossier,…,cout_moyen_capital | serie_tme=TRUE decalage=1 | ANC_143_12=0 | fiche_plan_serie=TRUE » (C3, C4 : méthodes `_reglement` et `prospective_prime_declaree`) ;
    - R1 à R5 : « garanties=rente_conjoint,rente_education | methodes=vap_rente,termes_echus_non_payes,vap_rente_reconstituee,ouverture_ponderee,deces_tardifs_taux_ouverture,vap_moyenne_ouverture | serie_tme=TRUE decalage=1 | ANC_143_12=0 | fiche_plan_serie=TRUE » ;
    - « vap_indemnites_journalieres au catalogue : FALSE » ; « noms de la fiche : plan,parametres_retenus,empreintes,versions,plateforme,graine ».
  - **M8** `m_d08_anc.R` : plafond par `plafond_anc_143_12(serie, date, 1)`, puis fenêtre `.fenetre_serie(serie, .rang_date(date + 1L) - 1L, 24L)` ; séries `tme_fictive_v1_03`, `tme_fictive_b2`, `tme_fictive_b4` (`b2_tables_v1_03()`, `b2_tables()`, `b4_tables_rentes()`). Sorties : tableau du § 3.1 ; par exemple « v1_03 2023-06-30 | decalage1: M=0.0191666666666667 plafond=0.014375 | mois_clos: M=0.02 plafond=0.015 | ecart_pb=6.25 » ; « b2 2024-12-31 | decalage1: M=NA plafond=NA | mois_clos: M=0.0300833333333333 plafond=0.0225625 » ; « decalage 0 refuse par plafond_a132_1/minimum_r132_3_1 : TRUE ».
  - **M9** `m_d08b.R` : `.delai_rechute` remplacée dans l'espace du package (`unlockBinding()`, `assign()`) par une version qui rend `NA` pour un sinistre dont une ligne candidate porte `.inconnu()` sur `parametres.valeur` ou `parametres.parametre` ; deux calculs par couple, comparés par `identical()` après retrait de `fiche$empreintes$code`. Un premier passage sans ce retrait rendait FALSE partout : l'empreinte du code change dès qu'une fonction est remplacée (diagnostic `m_diag.R` sur C1 : « fiche differe: empreintes », « Component "code": 1 string mismatch », avec un remplacement neutre). Sortie, par exemple : « J1 v1-modeste-04 lignes delai_rechute_jours=5 | refus valeur (appels)=0 | sinistres nd=0 | appels=1 | identical=TRUE » ; quinze lignes `identical=TRUE` ; lignes `delai_rechute_jours` : 5 (J1 à J4), 0 (C1 à C4, R3 à R5), 6 (V1, V2, R1, R2).
  - **M10** `m_ij.R` : `.ij_en_vigueur` remplacée par une version qui rend `NA` pour un porteur dont un événement apparié porte `.inconnu()` sur l'une des colonnes `id_evenement`, `id_dossier`, `id_sinistre`, `type_evenement`, `date_effet`, `date_saisie`, `montant`. Sortie, par exemple : « J3 v1-modeste-07 ev service/fin/sortie=73 | appels=2 | porteurs a evenement refuse=0 | montant dernier refuse=0 | identical=TRUE ». Appels : 2 sur J3, J4, V2, R2 ; 0 ailleurs. Quinze `identical=TRUE`.
  - **M11** `m_s8.R` : population lue dans `base/` de `v1-modeste-08` (événements d'effet et de saisie au plus A, départagés comme `.dernier_evenement()`), q_m = reprise + décès + passage de `loi_vraie.txt` (mois 0 à 35). Sortie : « A=2025-12-31 sinistres=8 dont S2=3 echus=9293.13 taux0=153945.207678371 plan=153388.387933797 » ; « A=2024-12-31 sinistres=5 dont S2=1 echus=6914.24 taux0=78431.068229618 plan=78428.574464847 ». Sans le départage : « sinistres=10 dont S2=5 » (SI0065, SI0208 en plus).
    `m_k.R` (loi `b5_maintien_fictif()`, taux 2,5 %, frais 1 %). Revalorisation 0 : « K1 age=40 futurs_taux0=21033.9550469249 echus=1550.00 plan_futurs=20763.0009527323 plan_echus=1565.50 » ; « K3 age=35 futurs_taux0=21266.5601869279 echus=0.00 plan_futurs=20939.9189590471 ». Revalorisation 1 % : « K1 … plan_futurs=21067.1066029627 » ; « K3 … plan_futurs=21054.4952359825 ».
  - **M12** `m_refus.R` : plan de C1 avec `decalage_publication_mois` = 0 : « refus_provie » ; « plan : tables$serie_tme$decalage_publication_mois : entier hors du domaine [1 ; 2] ». Avec `fin_fenetre_143_12` : « plan : tables$serie_tme$fin_fenetre_143_12 : entrée inconnue du schéma ».
  - **Lectures de code** (à `a8e1701`) : `R/plan.R:15-18` (règle d'exigence), `:60`, `:90`, `:686-687`, `:697-703` ; `R/tables.R:629-643`, `:755-772`, `:905-924` ; `R/donnees.R:555-566`, `:668-698`, `:733-841`, `:845-878`, `:5018-5037`, `:9268-9330`, `:9369` et suivantes, `:13130-13141`, `:13320-13340` ; `R/engagement.R:991`, `:1028-1041`, `:1131-1175` ; `docs/adr/0014-…md`, annotation du 10 décembre 2026. Issues #348, #350, #351 lues par l'API REST.
  - **Non mesuré** : comportement de `.valeurs_vue()` face à une survenance refusée d'une ligne retenue (§ 4.2, erratum `1.1.0`) ; motif rendu par le mécanisme des valeurs refusées lues par unité sous `adm_par` étendu (§ 4.5) ; invariance des quinze couples et du bilan aux rangs 1 à 4b (constat par les batteries) ; total de I3 ; valeurs revalorisées de K1 et K3 par le noyau.
- *Mesures de la version `1.1.1`* (le 12/12/2026, à `9f283d7` ; `b284384` ne touche ni `R/`, ni `tests/`, ni `inst/` : `git diff --stat 9f283d7 b284384 -- R tests inst` vide ; R 4.3.3 ; package installé par `R CMD INSTALL --no-docs --no-multiarch` dans une bibliothèque temporaire, comme `installer_provie()` ; scripts hors dépôt, sous le répertoire temporaire de la consultation) :
  - **M13** `Rscript tests/test_reproductibilite.R` (racine du dépôt) : « Bilan : 210 OK, 0 ECHEC, 1 ATTENDU, 0 SUCCES INATTENDU ». L'ATTENDU est `cout_moyen:cout_moyen_capital_reglement`, #262. Durée 5 min 49 s.
  - **M14** `un_bca.R` (`tests/unitaires/base_construite_arret.R` seul, harnais sourcé, `options(warn = 2)`) : « Bilan : 81 OK, 0 ECHEC, 0 ATTENDU, 0 SUCCES INATTENDU ».
  - **M15** `adv2.R` (script d'`audit`, constat m-4 ; plan de I3, survenance de SI17 au 2026-01-10) : « initiale SI17B : 2026-01-10 » ; poste calculé, 246 303. DI17B : entrée 2025-05-20, 21 195,18, `jugement_expert`, D08 ; sur la base d'origine : entrée 2025-01-05, 20 094,78.
  - **M16** `qa.R` : « survenance de SI17 refusée : arrete parametre_non_determine DI17B | contrôle : D02c » ; « survenance de SI17B refusée : arrete D02c DI17B | contrôle : D02c ».
  - **M17** `d08sens.R` : « D08 regle total 245202.642872119 | DI17B 20094.784175 jugement_expert D08 entree 2025-01-05 » ; « D08 signalement total 246303.040129153 | DI17B 21195.181432 exact entree 2025-05-20 » ; « I3 (couple) total 245202.642872119 ».
  - **M18** `mss.R` (variante K5 du test « montant_securite_sociale ») : « mss = 10 : calcule NA exact » ; « mss = -10 : arrete hors_domaine DI5 » ; « sans id_dossier : calcule NA jugement_expert ».
  - **M19** `pasfrac.R` : « ecart max |s_exact_exact - s_jours| sur les pas mensuels 2015-2035 : 0.0006776785 », au pas du 2016-12-14 au 2017-01-14, à la date du 2016-12-31 (0.547709418307 contre 0.548387096774194). Sous `exact_365` : 0.5483871, soit le compte des jours. « effet max sur la survie d'un pas (q = 0,382) : 0.0002588732 ».
  - **M20** `deces3.R` (C1, survenance de SIR1 portée à A + 20, D02a déclaré pour les quatre familles) :
    - sous `conserver` : « ERREUR facteur_revalorisation() : `fin` antérieure à `debut` », pile `calculer_engagement > .engagement_capital > capital_deces_dossier > facteur_revalorisation` ;
    - sous `exclure` : calculé, SIR1 hors population.
  - **M21** `rentes_d07a.R` (R3, `construite-rentes-01`, survenance du décès SI7 de la conjointe de RC7) :
    - 1800-01-01 (refus D02c de portée ligne) : `rentes_a_date()` rend `date_deces_connu` = 1800-01-01 ; `rente_conjoint` inchangée en comptes sociaux (`rentes_en_service` 1 295 855,28 ; `arrerages_echus` 19 505,62 ; DC8 à 0, D07a) ;
    - 2099-01-01 (refusée) : `date_deces_connu` NA ; postes de `rente_conjoint` arrêtés `parametre_non_determine` en comptes sociaux.

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 10/12/2026 | Projet de la consultation 0b-2 (`actuary-approfondi`), non visé. |
| `1.0.0` | 10/12/2026 | Visa 0d-2 du mainteneur, option (a) de QB5-1 à QB5-16 ; texte inchangé hors statut. |
| `1.0.1` | 10/12/2026 | Contrainte 4 bis (première ligne = borne du format) au § 2.2, décision du mainteneur ; précisions de lecture du § 2.2 et du § 2.5. |
| `1.0.2` | 10/12/2026 | Ligne `coherence_passage_maintien_non_comparee` au § 2.5 (points de la loi de passage au-delà du dernier âge de la loi de maintien), décision du mainteneur en session (Q-219), sur avis d'`actuary` ; critère 4 du § 2.6 complété ; coquille de la puce « Ligne par (x, m) fautif » corrigée (expression de `valeur_regle` alignée sur l'annotation 1.0.1). Aucune borne haute d'âge : la contrainte 4 bis, jointe à la contrainte 4, borne l'axe par la taille du fichier (avis d'`actuary` sur le constat C1 de l'audit). |
| `1.0.3` | 10/12/2026 | Précisions de lecture du § 3 (tolérance de `plafond_4_5`, M = 0, série incomplète, rang de la ligne de `plafonds`), sur avis d'`actuary` au rang 2 ; aucune règle changée. |
| `1.0.4` | 10/12/2026 | Contrôle de conformité de `regulatory` sur #344 (§ 3) : borne 0 confirmée, application aux mutuelles et IP par interprétation (Q-223), fin de fenêtre déclarée en hypothèse et renvoyée à #348 (Q-222), exclusions de 143-12 pour le rang 4b. Aucune règle changée. |
| `1.0.5` | 10/12/2026 | Rang 3 (#170), sur mesure de `coder-approfondi` et avis d'`actuary` : critère 3 (`.service_k3()` sous `H`) inatteignable, fermé par deux tests de garde ; critère 2 coupé entre les rangs 3 et 4b ; critères 6 à 8 (une seule implémentation des transitions et du délai, attribut `etats_non_determines`, traitement de `sans_entree`) ; critères (i) à (iv) du rang 4b ; écart de lettre `eteint` / `deces` ; limite `cloture_dossier`. Aucun résultat changé. |
| `1.0.6` | 11/12/2026 | Audit léger du rang 3 : erratum du § 4.2 (constante distincte des colonnes de l'automate de l'arrêt de travail), aucune ligne `rechute_hors_delai` sous un état final NA, points (v) à (vii) renvoyés au rang 4b. Aucun résultat changé. |
| `1.0.7` | 11/12/2026 | Reprise du rang 3 : erratum du critère (iii) du rang 4b (sélection de lignes et attributs) ; points (viii) à (x) renvoyés à `actuary`. Aucun résultat changé. |
| `1.0.8` | 11/12/2026 | Validation de fin de branche (`actuary`) : § 5 reporté avec #345 (M1206 ; § 7.3, § 8 et cas du rang 4b de la base construite compris) ; erratum du § 4.2 (attribut `rechutes_hors_delai`, valeur refusée de la règle `ij_en_vigueur`, colonnes de l'automate) ; points (viii) et (x) du § 4.5 soldés, (ix) reporté ; statut des points du § 9 (point 0 `eteint` / `deces` soldé). Aucun résultat changé. |
| `1.0.9` | 11/12/2026 | Forme de citation alignée sur M1207 : « art. 143-12 (éléments du calcul, 2.) » (l'article compte deux listes numérotées ; constat C3 de `regulatory`), trois occurrences. Aucun résultat changé. |
| `1.1.0` | 11/12/2026 | Étape 0b de B5a (`actuary-approfondi`), visée par le mainteneur le 11/12/2026 (0d ; option (a) de QB5a-0 à QB5a-11) : § 3.1 (entrée `fin_fenetre_143_12`, #348, Q-228 (a), M1216) ; erratum du § 4.2 (#350 : événements et colonnes de la règle `ij_en_vigueur`, prédicat unique, colonnes de l'automate, `date_entree_etat` NA, rang 2) ; annotation du § 4.5 (#351 : délai inconnu, attribut `rechutes_delai_non_determine`, `adm_par` sous garde ; D08 `identical()`, M9 ; point (ix) soldé) ; reprise du § 5 par B5a (ADR 0014 suffisant) et § 5.10 (points 1 à 8, critères (i) à (vii)) ; remesure du § 8 à `a8e1701` (valeurs identiques ; colonne « Plan I3 » du § 8.3 sans revalorisation) ; § 10 bis (QB5a-0 à QB5a-11) ; limites et mesures M7 à M12. Aucun résultat changé. |
| `1.1.1` | 12/12/2026 | Annotations de fin de branche de B5a (`actuary-approfondi`, feuille de route, § 1.33, P4, point 4) : nom `METHODES_ANC_143_12` (§ 3.1, M1223) ; prédicat et appariement de la règle `ij_en_vigueur`, précision de #354 (§ 4.2, M1224 à M1226) ; lecture de `.pas_fraction()` sous `exact_exact`, sans écart (§ 5.1) ; complément S4 et portée de `montant_securite_sociale` (§ 5.2, lecture du code) ; arrêts de la revue finale (§ 5.7 : survenance postérieure à l'arrêté, chaîne de D08 et décès connu non déterminés ; `b2d878f`, `9f283d7`) ; erratum du § 5.10 (ii) (M1230, `1e46e43`) ; § 6 (D02a ; D03a sous H, M1228 ; D07a ; sens non signé de D08 sous H) ; statut des points du § 9 (#364) ; limites du § 11 (#355 à #358, chaîne de D08, S3 et S4) ; jour au point de survie nulle (§ 12) ; mesures M13 à M21. Aucun résultat changé. |
| `1.1.3` | 16/12/2026 | Errata de 600-2 (#378 ; M1255, M1256, M1276) : § 2.4 (texte en vigueur, art. 61 de 2016-12 ; borne B de la loi déclarée), § 9, point 5 (soldé), § 10, QB5-7 (lettre du texte en vigueur) ; corrections relevées au § 2.8 de la spécification de B5b, versées par la session. Aucun résultat changé. |
| `1.1.4` | 18/12/2026 | Report au § 2.5 de l'amendement visé de la spécification de B5e (§ 3.2 et annotation `0.1.5` ; QB5e-2 (a), M1292 ; M1301, M1303, M1304), décision du mainteneur du 18/12/2026 (M1317) : test géométrique des axes, loi épuisée comparée à une sortie nulle, cinq causes de points non comparés ; annotation d'en-tête, renvois et annotation en fin de § 2.5 (`actuary`, versée par la session). Aucun résultat changé. |
