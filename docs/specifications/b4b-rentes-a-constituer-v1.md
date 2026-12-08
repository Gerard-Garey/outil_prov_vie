# Spécification de la branche B4b — rentes à constituer (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 6 décembre 2026 (consultation 0b de la branche `claude/rentes-a-constituer`, PR #314 ; périmètre M1120 : T-l #315, #100, #116, T-k #316, #299). Mesures sur `623f217`, R 4.3.3, `provie` 0.26.0 installé depuis `git archive`.*
>
> *Décisions appliquées (mainteneur, 06/12/2026) : Q-189 (a), Q-190 (a), Q-191 (a), Q-193 (a) (M1125 à M1128). Statut : *Version `1.0.9` (errata des rangs 1 à 5, #315, #100, #116, #316, #299 ; validation de fin de branche ; corrections de la revue finale).* **visée par le mainteneur le 06/12/2026 (visa 0d : Q-192 (a), Q-194 (b), option recommandée aux questions QB4b-3 à QB4b-9, tableau prévisionnel validé ; § 10)** ; versée par la session au rang 0, avant le code. Consignation des décisions : `docs/feuille-de-route.md`, § 4.10, à partir de M1131.*
>
> *Renvois : feuille de route, § 1.30 et son plan 0a ; recensement, § 3.5 à § 3.7, § 8.5, § 8.6, § 14 (D1) ; spécification de B4 (`b4-rentes-en-service-v1.md`, v `1.2.1`), dont ce document ne réécrit rien ; ADR 0014, points 4, 10, 19, 21 à 23, 27, 28, 31 et 32 ; dictionnaire `1.6`, § 8 (l. 720) et § 9 (D03a, D03c, D03d, D13, D14). Un renvoi s'écrit « spécification de B4b, § n ».*

## 0. Objet, sources, mesures

**Objet.** Le poste `rentes_a_constituer` (P6) des garanties `rente_conjoint` et `rente_education`, en comptes sociaux seuls, rattaché à la PSAP vie (D1, M121). Il repose sur deux adaptateurs du noyau `vap_rente()` (ADR 0014, point 31) : `vap_rente_reconstituee` (famille connue) et `ouverture_ponderee` (famille inconnue). Il lit aussi :
- les hypothèses familiales par défaut qu'il emploie, chacune en une implémentation (#100, #116) ;
- le cas de l'enfant posthume (#299) ;
- le contrôle du dossier de rente non ouvert (T-l, #315).

**Mesures** (scripts de la consultation 0b, hors dépôt ; sorties citées au § 11).

| Mesure | Script | Objet |
|---|---|---|
| M1 | `m1_situations.R` | situations 1 à 3 et D14 transposé dans R1 à R3 |
| M2 à M4 | `m2_detail.R`, `m3_detail.R`, `m4_nonreclame.R` | détail des cas |
| M5 | `m5_couples.R` | treize couples : totaux et cellules arrêtées |
| M7 | `m7_age.R`, `m7b_age.R` | #100 : R1, `rente_education`, selon l'âge imputé de MR0008 |
| M8 | `m8_d03d.R` | ancienneté de l'information de famille (#116) |
| M9 | `m9_p6.R` | ordre de grandeur de P6 dans R1 et R2 |
| M10 | `m10_gar.R` | garanties, enfants à naître, naissances récentes des six bases |
| M11 | `m11_tau.R` | taux d'ouverture empiriques de `-08` |

## 1. T-l (#315) — contrôle du dossier de rente non ouvert

### 1.1 Qualification

| Population | Prédicat sur la vue à A | Nature | Motif |
|---|---|---|---|
| S1 — rente non ouverte | rente retenue de classe `non_ouvert` (`rentes_a_date()`, `.statut_service()`), dossier non clos | phénomène | délai normal entre instruction, création de la rente et début du service (R2 : rentes créées entre le 13 et le 26/12/2024 pour des décès du 4 et du 14/12/2024, service au 1er janvier 2025 : M2) |
| S2a — dossier sans rente | dossier retenu de garantie `rente_conjoint` ou `rente_education`, non clos, sans rente retenue | phénomène | même délai, entre l'ouverture du dossier et la création des rentes |
| S3a — instruction pendante | sinistre `deces` ~~(ou `iad`)~~ *(erratum 1.0.6)* visible à A, `date_instruction` inconnue à A, sans prestation `capital` réglée, garantie de rente en vigueur à la survenance | phénomène | le dictionnaire le qualifie ainsi (`date_instruction`, l. 444) |
| S3b — instruction absente | D13 | défaut existant | dictionnaire, l. 787 |
| **S2b — dossier de rente non ouvert** | sinistre instruit à A ; version de la garantie en vigueur à la survenance ; famille du sinistre valable à A qui compte, pour `rente_conjoint`, un membre de lien couvert par `conjoint_vise` (`.LIENS_CONJOINT_VISE`) vivant à la survenance et, pour une rente temporaire, sous `age_terme` (règle de `conventions$limite_age`, comme P5 ; sans convention, verdict comparé sous les deux valeurs, candidat s'ils diffèrent ; `type_rente_conjoint` refusé : cause du refus) *(erratum 1.0.1)* ; pour `rente_education`, un enfant à naître ou sous sa limite à la survenance (`.enfant_eteint()`, règle de D07 (c) et D14) ; aucun dossier de cette garantie pour le sinistre dans la vue | **défaut de données** | transposition exacte de D14 (l. 788), qui qualifie déjà de défaut le même manque pour le double effet |

T-l porte sur S2b. S1, S2a et S3a ne sont pas des défauts : le poste les restitue par situation (§ 4.8), et aucun contrôle de `donnees` ne les signale.

### 1.2 Forme (Q-194 (b), visa 0d)

- **Retenu en B4b : contrôle de signalement de `donnees`.**
  - Prédicat S2b : une fonction sans point de `donnees`, qui rend un verdict à trois valeurs par (sinistre, garantie). Le contrôle (disjonction par sinistre) et le poste la lisent tous les deux ; c'est le prédicat unique du critère P3.3.
  - Le contrôle construit sur les fonctions de D14 (`.garantie_en_vigueur3()`, `.LIENS_CONJOINT_VISE`, `.enfant_eteint()`, `.famille_en_jeu()`), **sans seconde implémentation**.
  - Recherche de la version : (id_contrat, college) d'un dossier `deces` du sinistre comme pour D14, à défaut l'affiliation de l'assuré qui couvre la survenance (même recherche que l'assiette de P1). Ce repli est ajouté à la fonction partagée ; aucun couple ne change (aucune garantie `double_effet`).
  - Traitement **fixé à signalement** : le poste ne valorise pas un dossier absent. Le signalement est restitué au bilan (table `signalements` ; sa clé hors dictionnaire est fixée par `architect`, QB4b-11). Aucune déclaration n'est requise. Dictionnaire inchangé.
  - **Limite déclarée, non prudente en comptes sociaux** : ces rentes probables ne sont pas provisionnées. Effet mesuré au § 11 (M9) : environ 623 571 € (R1, `rente_conjoint` ; `rente_education` de SI0171 non mesurable tant que le poste est arrêté, avant #100) et ~~344 907 €~~ 393 619 € (R2 : 344 907 + 48 712 pour SI0171, artifice de M9, approximation) *(erratum 1.0.1)*.
  - Le repli de la recherche de version s'applique aussi à D14 (une seule fonction) ; spécification `donnees`, erratum `1.9.9` *(erratum 1.0.1, visé par le mainteneur le 6 décembre 2026)*. L'extension de D14, avec son traitement `H` « dossier reconstitué et valorisé depuis le sinistre », va à la prochaine version du dictionnaire (#317, lot Bdr-f, avec #304 et #311).
- **Écarté : extension de D14 avec un dictionnaire `1.7`.** C'est la forme juste sur le fond, mais elle coûte le refus de toutes les bases `1.6` (`R/dictionnaire.R:689-702`), donc la réécriture des jeux et des bases construites et la régénération des treize couples : hors de proportion en B4b.
- **Écarté : indicateur du poste seul**, qui ne signale rien quand la garantie est hors du périmètre.

### 1.3 Mesure (M1, M2, M3, M4)

| Couple | S1 | S2a | S3a | S3b (D13) | S2b (D14 transposé) |
|---|---|---|---|---|---|
| R1 (`-08`, 2025-12-31) | 0 | 0 | 0 | 0 | ~~2 (SI0164, SI0209)~~ 3 (SI0164, SI0209 : `rente_conjoint` ; SI0171 : `rente_education`) *(erratum 1.0.1)* |
| R2 (`-08`, 2024-12-31) | 3 (RR0016 à RR0018, éducation) | 0 | 0 | 0 | ~~1 (SI0164)~~ 2 (SI0164 : `rente_conjoint` ; SI0171 : `rente_education`) *(erratum 1.0.1)* |
| R3 (`construite-rentes-01`) | 0 | 0 | 0 | 0 | 0 |

SI0164 et SI0209 sont deux décès dont le capital n'est pas réclamé : règlement vrai en 2034 et 2035 (`verite$flux_futurs`, M4). Le simulateur n'y ouvre aucune rente (`R/simulation.R:1975`, `actif = !x$non_reclame` ; jugement d'expert déclaré, spécification de B4, § A.25, amendement 1 : « bénéficiaires inconnus de l'organisme »). Pourtant la famille contient le conjoint (ME0814, saisi le 2024-03-21 ; ME1471, saisi le 2025-12-08 ; assurés `marie`, `conjoint_vise` `marie_pacs_concubin`). Pour la base, c'est un D14 transposé ; pour la loi vraie, la provision vaut 0. L'écart est voulu par la construction (#318, documentaire).

*Erratum 1.0.1 (#315, avis de l'agent actuary (IA), 6 décembre 2026)* : **SI0171** : enfants MR0009 (`scolarise`, 24 ans) et MR0011 (`apprenti`, 21 ans) sous `age_limite_etudes` 26 à la survenance du 2024-06-08, sans dossier GR08 (`rente_education`) ; un dossier `rente_conjoint` (DR0011) existe. Le simulateur tire la situation à l'instruction indépendamment de la durée vraie des études (`R/simulation.R`, `.enfants_de()`) ; la rente n'est pas ouverte, et la provision vraie vaut 0 : écart de construction rattaché à #318 (étendue à SI0171). La mesure M1 de 0b testait l'absence de tout dossier de rente **par sinistre**, et non par (sinistre, garantie) : elle ne voyait pas ce cas (§ 11).

### 1.4 Critères

1. Un seul prédicat S2b, lu par le contrôle et par le poste (test d'identité ; recherche des appelants citée).
2. Détections : ~~R1 2, R2 1~~ R1 3, R2 2, R3 0 *(erratum 1.0.1)* au rang 1 ; base R4 : le cas K9 (§ 6.2), au rang 4.
3. Un mutant qui retire le contrôle est tué ; l'invariance du bilan `--complet` est verte.
4. Aucune provision totale ne change au rang 1. Bilan de R1 et R2 changé (une ligne de signalement chacun) : régénération de structure, visa d'`actuary`.

## 2. #100 — âge par défaut d'un enfant (D03a)

### 2.1 Règle (une implémentation, lue par P1, P2, la composante `cout_moyen`, `rentes_en_service` et `rentes_a_constituer`) (QB4b-4 (a))

- **Loi** : `loi_age_enfant = list(age = <entiers distincts dans [0 ; 30]>, probabilite = <réels ≥ 0, somme égale à 1 à 1e-12 près>)`. C'est la loi de l'âge révolu du plus jeune enfant à la survenance (dictionnaire, l. 755) ; une loi dégénérée est admise. Statut : `jugement_expert`.
- **Borne** : quand d'autres enfants du sinistre ont une naissance valide, l'âge imputé est borné **par censure**, min(a, âge du plus jeune enfant connu à la survenance). C'est la lecture littérale de « borné ». *Erratum 1.0.2 (#100, avis de l'agent actuary (IA)) :* l'enfant connu qui borne est un enfant du sinistre (lien `enfant`), non exclu pour `engagement`, de naissance renseignée, né au plus tard à la survenance et **vivant à la survenance** (un enfant décédé avant ne contraint pas l'âge de l'enfant inconnu) ; la borne est un âge révolu, quelle que soit `conventions$age`, et le critère P_π(âge < `age_limite_enfant_majoration`) de P1, P2 et `cout_moyen` suit `conventions$age`, comme pour un enfant connu.
- *Erratum 1.0.9 (#100, constat CR5 de la revue finale, avis de l'agent actuary (IA)) :* « vivant à la survenance » se lit, pour l'enfant connu qui borne, comme dans S2a (§ 4.2, erratum 1.0.6) et D14 : `date_deces` manquante, ou postérieure ou égale à la survenance. Un enfant mort le jour de la survenance borne donc l'âge imputé. Le code lisait une inégalité stricte (`ecb8b47`). Mesure (montage de R4, ME11B mort le 2019-03-10, jour de la survenance de SI11) : DE11 `rentes_en_service` 151 253,7803650702 → 160 306,2991401958 (+9 052,5187751256) et `arrerages_echus` 2 970,381944444444 → 2 948,779166666666 (−21,6027777778), soit les valeurs de R4 sans ce décès. Aucun couple de référence n'a de décès le jour de la survenance : ils sont inchangés. Convention de lecture d'un décès le jour de la survenance, qu'aucune source lue ne fixe : jugement d'expert d'harmonisation. La même convention dans `.reconstituer_capital()` (majoration du capital décès, antérieure à la branche, inégalité stricte) relève de #319.
- **Naissance imputée** : survenance − a ans (`ajouter_mois(survenance, −12 a)`), c'est-à-dire le plus jeune âge exact compatible avec a révolu. Convention prudente en comptes sociaux. *Erratum 1.0.3 (#100, avis de l'agent actuary (IA)) :* la naissance imputée est la date la plus tardive dont l'âge révolu à la survenance vaut a, c'est-à-dire le plus jeune âge exact compatible avec a révolu : `ajouter_mois(survenance, −12 a)`, sauf quand la survenance est un 29 février et l'année survenance − a commune, où elle est le 28 février de cette année (le report au 1er mars de `composer_date()` donnerait a − 1 révolu ; survenance 2024-02-29, a = 1 : 2023-03-01, 0 an révolu). Une seule écriture, lue par P1, P2, `cout_moyen` et la rente d'éducation. Aucun couple de référence n'a de survenance un 29 février : résultats inchangés. La naissance imputée du conjoint (naissance de l'assuré + `ecart_age_conjoint` ans) garde le report au 1er mars : c'est un écart de dates de naissance, et le 1er mars est, sous `revolu`, l'anniversaire de l'assuré né un 29 février les années communes.
- **P1, P2, `cout_moyen`** : majoration de l'enfant = `majoration_enfant` × assiette × P_π(âge à `date_entree_etat` < `age_limite_enfant_majoration`). Seule la branche aujourd'hui arrêtée change (`R/engagement.R:1481-1488`, `compte` NA).
- **Rente d'éducation (P5 et P6)** : mélange exact Σ_a π(a) · VAP(rente | naissance imputée a). Chaque âge du support donne ses tranches. L'adaptateur appelle le noyau, puis multiplie `probabilite` et `valeur_actuelle` des lignes par π(a), par une aide commune avec `ouverture_ponderee` (§ 4.6).
  - Statut de la rente : `jugement_expert` (S1).
  - La branche `famille_non_determinee` de l'enfant sous D03a `regle` (`R/engagement.R:2427-2432`) est remplacée. Les arrêts « ligne exclue », « D03a sans `H` » et « naissance de l'assuré inconnue » restent.
- **Exigence au plan (QB4b-5 (a))** : `loi_age_enfant` est exigée dans les paramètres de chaque poste qui lit l'âge d'un enfant (P1, P2, `cout_moyen`, `rentes_en_service` de `rente_education`) dès qu'une hypothèse D03a `regle` s'applique au poste. Dans `rentes_a_constituer`, elle est toujours exigée (§ 4.3). La valeur doit être égale d'un poste à l'autre, sinon `plan_invalide` (précédent `.PARAMETRES_RECONSTITUTION`, `R/plan.R:87`, `:523`). `ecart_age_conjoint` suit la même règle d'égalité.
- **Valeur des plans de référence** : uniforme sur 0:17, censure au plus jeune connu (jugement d'expert : âges à charge sous l'`age_limite` de 18 ans du jeu).

### 2.2 Mesure (M5, M7)

- **Dix couples du décès** : aucune cellule arrêtée `famille_non_determinee` (M5 ; seuls C2 et C4 sont arrêtés, `diagonale_partielle` des tardifs). Totaux attendus inchangés. **Mais J3 et J4 voient leur plan changer**, puisque `v1-modeste-07` déclare D03a `regle` pour `tous` : leur fiche est régénérée (structure, visa d'`actuary`).
- **R1, `rente_education`** : poste aujourd'hui arrêté (`famille_non_determinee` ; DR0010, RR0012, MR0008 apprenti sans naissance ; enfant connu le plus jeune MR0007, né le 2014-03-17, 10 ans à la survenance du 2025-03-14). Il deviendrait calculé.
- **R2, R3** : inchangés en montant (RR0012 n'est pas dans la vue au 2024-12-31 ; R3 n'a pas d'enfant D03a). Leurs plans changent si D03a `regle` s'applique à leurs postes de rente (R1 à R3 : oui).

| R1, `rente_education`, total des comptes sociaux | Valeur | Statut |
|---|---|---|
| avant | arrêté (NA) | référence |
| loi uniforme sur 0:17, censure à 10 | **618 324,2232533173** | résultat du package par âge sur base modifiée, mélange exact par linéarité ; loi illustrative (jugement d'expert) |
| loi uniforme sur 0:17, sans borne | 597 806,5243246192 | idem |
| troncature sur 0:10, renormalisée | 627 111,9707955132 | idem |
| loi dégénérée à 10 | 604 514,9056870096 | idem |
| naissance vraie (2008-02-26) | 531 534,4771404369 | repère de la loi vraie, non atteignable par le plan |
| étendue sur les âges 0 à 17 | 531 930,92 à 649 542,06 | — |

La valeur visée sera remesurée au rang 2 avec la loi retenue pour les plans de référence (uniforme sur 0:17, censure). Les paliers de RR0012 font sauter la valeur entre 11 et 12 ans (−44 475) : le montant enregistré (4 710 = 0,15 × 31 400) révèle un palier 12-17 que la loi ignore. C'est une limite déclarée (§ 8).

## 3. #116 — D03d (situation de famille absente ou périmée)

- **Population** : l'assuré décédé de chaque sinistre que lit le champ `famille_inconnue` de P6 (S3a, S3b sous `H`, S2a sans famille) pour une garantie de rente du périmètre. Elle est passée par l'orchestration (`R/calculer_provisions.R`). Aucune arête `donnees` → `garanties` (`tests/controles/graphe_modules.R`). Sans population (appel autonome de `controler_base()`), D03d n'est pas exécuté, avec une cause déclarée dans `controles_non_executes` ~~(cause fixée par `architect`, QB4b-11)~~ (cause `population_non_transmise`, rang 8 de `.RANGS_CAUSES`, non déclarable ; argument `lecteurs_famille` de `vue_a_date()` et de `controler_base()`, `NULL` = non transmis, vecteur vide = transmis et exécuté à vide ; M1136) *(erratum 1.0.4)*. Il sort de `CONTROLES_NON_IMPLEMENTES` (`R/donnees.R:137`), ce qui est le critère de l'issue.
- **Défaut** : `situation_familiale` manquante, ou `date_situation_familiale` antérieure à la survenance de plus de `d03d_mois` mois (comparaison stricte).
- **Règle de calcul** *(erratum 1.0.4)* : le défaut se lit par assuré à la plus tardive survenance des sinistres de la population de cet assuré. C'est une équivalence exacte : le défaut croît avec la survenance. Une survenance refusée rend le verdict inconnu (logique à trois valeurs). ~~Un sinistre de la population dont `id_assure` est refusé pour sa valeur ne se rattache à aucun assuré : D03d est exécuté pour les autres assurés et garde une ligne dans `controles_non_executes`, avec pour cause le motif de ce refus.~~ *Erratum 1.0.5 (#116, mesure de l'audit léger) :* un refus de `sinistres.id_assure` (`manquant_obligatoire`, `chaine_vide`, D04b) est une cause de colonne lue : D03d n'est pas exécuté du tout (règle bloquée avant le verdict, y compris pour les autres assurés) et garde une ligne dans `controles_non_executes`, avec pour cause le motif de ce refus ; un assuré refusé lu par le verdict est une erreur interne. Rien n'est corrigé en silence (avis d'`actuary` du rang 3, question 5, dont le motif est inchangé). Une situation renseignée sans `date_situation_familiale` est refusée en amont (colonne conditionnelle) : verdict inconnu, cause `manquant_obligatoire`.
- **Seuil (QB4b-9)** : `donnees$seuils$d03d_mois`, entier ≥ 0, requis par le bilan quand la population n'est pas vide (précédent `d07b_mois`). Valeur des plans de référence : **24** (jugement d'expert sans calibration ; alternatives 12 et 60 ; aucun effet sur R1 à R3, population vide ; effet sur R4 non mesuré).
- **Traitement `H`** (`regle`, déjà admis, `R/donnees.R:1212`) : structure familiale par défaut (§ 4.5).
- **Situation récente** (lecture par `ouverture_ponderee`) :
  - poids de la rente de conjoint : 1 si la situation se lit en un lien couvert par `conjoint_vise` (`marie` → `conjoint`, `pacse` → `partenaire_pacs`, `concubin` → `concubin`), 0 sinon ;
  - poids de la rente d'éducation : `nombre_enfants_charge` s'il est renseigné, sinon τ_education ;
  - statut `jugement_expert`.
- *Erratum 1.0.9 (#116, #316 ; constat C1 de la revue finale ; décision du mainteneur du 8 décembre 2026, M1149) :* la situation récente n'est lue que si une hypothèse D03d de comptes sociaux s'applique à l'assuré pour `rentes_a_constituer` ou pour `tous`. Une hypothèse D03d déclarée pour un autre poste seulement ne vaut pas déclaration pour ce poste. Elle donne un refus de lecture R2 `declaration_manquante` (`assures.situation_familiale`, plus petit assuré en cause), différé après les arrêts du poste, comme D03c et D03f. Le code appliquait auparavant en silence le poids de la situation récente. La décision étend à D03d et D13 (§ 4.2) la liste fermée des refus R2 de la spécification de B2, § 6.2 (D03c, D03f, D03h). Rang des refus : § 4.7, erratum 1.0.9. Mesure (montage de R4, D03d déclarée pour `rentes_en_service` seulement) : total 1 776 015,1618505178 → refus `declaration_manquante` AS4. Aucun couple de référence n'emprunte ce chemin. Limite : population prise avant les exclusions d'engagement (§ 8, #321).
- **Mesure (M8)** : dans `-08`, aucune situation n'est manquante (0/1 745). L'ancienneté de l'information au décès a pour médiane 80 mois, et 90,8 % des cas dépassent 24 mois (`date_situation_familiale` égale au début d'affiliation pour 73 des 76 décès). Constat de simulation, sans portée statistique.
- **Effet** : ~~treize couples `identical()` attendus (population vide, M1)~~ aucune provision ni aucun dossier ne change (population vide, M1). En revanche, le bilan des treize couples change : D03d est exécuté à vide sur la population vide que transmet l'orchestration, et `donnees/controles_non_executes` perd la ligne (`D03d`, `assures`, `situation_familiale`, `non_implemente`) (6 → 5 lignes ; J3 et J4 : 7 → 6). Les empreintes changent, les fiches sont identiques hors empreintes, les plans sont inchangés (`d03d_mois` non exigé). Régénération de structure, visa d'`actuary` (feuille de route, § 1.30, « Prémisses corrigées », point 4). Un appel autonome de `controler_base()` sans `lecteurs_famille` porte la ligne (`D03d`, `assures`, `situation_familiale`, `population_non_transmise`). *(erratum 1.0.4)*

## 4. T-k (#316) — poste `rentes_a_constituer`

### 4.1 Catalogue

```csv
# postes.csv
rente_conjoint,rentes_a_constituer,engagement,dossiers,,,psap_vie,TRUE,famille_connue:vap_rente_reconstituee;famille_inconnue:ouverture_ponderee,
rente_education,rentes_a_constituer,engagement,dossiers,,,psap_vie,TRUE,famille_connue:vap_rente_reconstituee;famille_inconnue:ouverture_ponderee,
# liens.csv
rente_conjoint,deces,ouverture_rente
rente_education,deces,ouverture_rente
```

- Poste à champs, comme P3 : `CHAMPS_POSTE` (`R/garanties.R:43`) s'étend à `famille_connue` et `famille_inconnue` (format du catalogue, contrat partagé). Les deux méthodes ne sont pas des variantes : elles se partagent la population.
- Témoins : aucun (un témoin n'entre qu'avec son implémentation).
- `lectures.csv` : celles des postes de P5 plus `sinistres.date_declaration`, `sinistres.date_instruction`, `affiliations` (`id_affiliation`, `id_assure`, `id_contrat`, `college`, `date_debut`, `date_fin`, `salaire_reference`), `assures` (`date_naissance`, `sexe`, `situation_familiale`, `nombre_enfants_charge`, `date_situation_familiale`), `beneficiaires` (`id_dossier`, `id_membre`, `qualite`), `garanties_souscrites.conjoint_vise`, `prestations` (`type_prestation` `capital`, pour D13). C'est la ligne du dictionnaire, § 8, l. 720.

### 4.2 Populations et champs (une unité appartient à une seule situation)

| Situation | Champ | Bénéficiaires |
|---|---|---|
| S1 | `famille_connue` | membre de la rente (`rentes.id_membre`) |
| S2a avec famille | `famille_connue` | membres `beneficiaires` du dossier (qualité `conjoint_survivant` ou `enfant_a_charge`), à défaut membres de la famille du sinistre vivants à la survenance et de lien couvert (`conjoint_vise` de la version pour `rente_conjoint`, lien `enfant` pour `rente_education`) *(erratum 1.0.6)* |
| S2a sans famille *(erratum 1.0.6)* : aucun bénéficiaire de la qualité de la garantie et aucun membre de la famille du sinistre d'un lien de la garantie (`conjoint`, `partenaire_pacs`, `concubin` ; `enfant`) | `famille_inconnue` | ouverture certaine (poids 1 pour la rente de conjoint, max(1, τ_education) pour la rente d'éducation : jugement d'expert) |
| S3a | `famille_inconnue` | structure par défaut, ou situation récente (§ 3) |
| S3b (D13) | `famille_inconnue` sous `H` ; hors population sous `S` | valeur de S3a × p_D13 (QB4b-6 (a)) |
| S2b | aucun en B4b (signalement, § 1.2) | — |

Frontières :
- avec P5 : la classe `non_ouvert` va à P6, la classe `service` ou `suspension` à P5 ; une classe non déterminée arrête les deux postes (`parametre_non_determine`) ;
- avec P7 : un décès non visible à A (saisie postérieure) relève de P7 ;
- avec le double effet (B6) : dossiers distincts d'un même sinistre, même structure par défaut.

- *Erratum 1.0.6 (#316, avis de l'agent actuary (IA)) :*
  - **Unité de montant nul.** La limite d'âge (enfant au-delà de sa limite, conjoint d'une rente temporaire au-delà de `age_terme`) n'est pas un critère de liste des bénéficiaires d'une unité S2a. Elle est appliquée par le calcul (`.enfant_eteint()`, règle de D07 (c) et D14 ; `age_terme` sous `conventions$limite_age`), une seule fois, avec la situation de l'enfant (études, handicap). Un membre du lien au-delà de sa limite reste donc listé, sa rente n'a aucun terme et l'unité vaut 0. Il en va de même d'un membre du lien sans droit (lien non couvert par `conjoint_vise`, décès antérieur à la survenance) : l'unité reste « avec famille » (`famille_connue`), de montant nul, restituée, et n'est pas basculée en `famille_inconnue`. Le prédicat du § 1.1 reste celui du signalement S2b (§ 1.2).
  - **Instruction inconnue.** Un sinistre `deces` sans dossier de la garantie, dont `sinistres.date_instruction` manque, est S3a (S3b sous D13), conformément au dictionnaire (« manquant = non instruit »). Si la colonne facultative est absente de la base, tous ces sinistres sont S3a ou S3b, y compris ceux qui seraient S2b, et le contrôle `dossier_rente_non_ouvert` ne détecte rien. Mesure de l'audit léger sur R4 sans la colonne : 9 unités au lieu de 6 (`rente_conjoint`), 8 au lieu de 4 (`rente_education`). Le sens est prudent en comptes sociaux (S3a valorisé à τ, S2b non provisionné). L'absence de la colonne n'est pas restituée au bilan : limite (§ 8).
  - **S3 sur `deces` seul.** Le catalogue ne déclenche aucune rente de conjoint ni d'éducation sur une `iad` (`option_iad` requise pour `deces` seul, `colonnes.csv`, l. 35). Un sinistre dont l'instruction est datée après A et dont le dossier `deces` porte un capital réglé à A n'est d'aucune situation : limite (§ 8) ; aucun cas dans `v1-modeste-08` aux deux arrêtés.
- *Erratum 1.0.9 (#316, constat Q2 de la revue finale ; décision du mainteneur du 8 décembre 2026, M1149) :* **S3b sans hypothèse D13 du poste.** Cas visé : un sinistre S3b sans hypothèse D13 de comptes sociaux appliquée pour `rentes_a_constituer` ou `tous`, mais avec une hypothèse D13 de comptes sociaux appliquée pour un autre poste. Il donne un refus de lecture R2 `declaration_manquante` (`sinistres.date_instruction`, plus petit sinistre en cause), différé après les arrêts du poste ; l'unité est gardée et vaut 0 jusque-là. Le code sortait auparavant ce sinistre du poste sans signal, comme sous `S`. Sous `S` (aucune hypothèse D13 placée), le sinistre reste hors population, sans refus : inchangé. Même extension de la liste fermée des R2 de la spécification de B2, § 6.2, que pour D03d (§ 3, erratum 1.0.9). Mesure (montage de R4, D13 déclarée pour `rentes_en_service` seulement) : total du poste 1 387 250,4147612583 (SI7 sorti sans signal) → refus `declaration_manquante` SI7 ; témoin sous `S` : 1 387 250,4147612583, inchangé.

### 4.3 Plan (exigences tirées de la méthode, ADR 0014, point 28 ; forme fixée par `architect` et `coder`)

| Chemin | Domaine | Exigence |
|---|---|---|
| `postes$<g>$rentes_a_constituer$famille_connue` | `list(methode = "vap_rente_reconstituee", parametres)` | toujours |
| `postes$<g>$rentes_a_constituer$famille_inconnue` | `list(methode = "ouverture_ponderee", parametres)` | toujours |
| `...$parametres$origine_survie` | `"arrete"` | toujours |
| `...$parametres$debut_service` | `"mois_suivant_survenance"` (liste fermée) | toujours ~~; un `ouverture_service` programmé et visible l'emporte~~ *(erratum 1.0.6)* |
| `...$parametres$poursuite_etudes` | `"certaine"` | `rente_education` |
| `...$famille_connue$parametres$ecart_age_conjoint`, `loi_age_enfant` | § 2.1 | sous D03a `regle` |
| `...$famille_inconnue$parametres$structure_familiale` | `list(ecart_age_conjoint, sexe_conjoint ∈ {oppose_assure, identique_assure, F, M}, loi_age_enfant, situation_enfant ∈ {autre, scolarise})` | toujours ; `sexe_conjoint` lu seulement si la loi du conjoint est déclarée par sexe ; `situation_enfant` = `scolarise` dans les plans de référence (QB4b-8 (a)) |
| `taux$<g>$rentes_a_constituer$comptes_sociaux` | réel dans [−0,05 ; 0,20], ou `"taux_tarif"` | toujours |
| `frais$<g>$rentes_a_constituer$comptes_sociaux$taux_chargement_gestion` et `$taux_chargement_psap` | réel ≥ 0 (lignes futures et échues) | toujours |
| `liens` : `rente_conjoint → deces`, `ouverture_rente`, `taux_ouverture$comptes_sociaux` | réel dans [0 ; 1] | **dès que `rente_conjoint` est au périmètre**, même sans `deces` |
| idem `rente_education` | réel ≥ 0 (nombre moyen de rentes) | idem |
| `donnees$seuils$d03d_mois` | § 3 | requis par le bilan |

- *Erratum 1.0.6 (#316) :* `structure_familiale$ecart_age_conjoint` et `structure_familiale$loi_age_enfant` entrent dans le contrôle d'égalité de QB4b-5 avec les mêmes paramètres des autres nœuds du plan (`famille_connue`, `rentes_en_service`, P1, P2, `cout_moyen`) ; une valeur différente est refusée en `plan_invalide`. Une seule structure familiale par défaut par plan (§ 2.1 ; § 4.2) ; alternative écartée : une structure du champ `famille_inconnue` indépendante de la loi de D03a ; la sensibilité se mesure par des plans variantes (E2.24). Effet nul sur les couples de référence.
- *Erratum 1.0.6 (#316, M1140) :* taux d'ouverture des plans de référence (R1 à R4) : 0,6 pour `rente_conjoint`, 1,2 pour `rente_education`, ceux de `structure_familiale` du P1 des plans de référence du capital décès. Jugement d'expert sans calibration, au-dessus du constat de `-08` (0,444 et 0,407, § 8 ; alternative écartée, biaisée : effet sur R4 −36 350,2880 et −176 898,2041 sur le poste).

Les tables, la revalorisation (`revalorisation$rentes$<g>`) et les conventions sont celles de P5. Il n'y a aucune ligne `A132_1` : la PSAP vie n'a pas de règle de taux (D1) ; l'alignement du taux est une hypothèse déclarée. `solvabilite_2` est refusé (G3).

### 4.4 `vap_rente_reconstituee`

- **Montant** :
  - ~~celui d'un `ouverture_service` programmé et visible ; sinon~~ *(erratum 1.0.6)* `taux_rente` × `salaire_reference` de l'affiliation qui couvre la survenance (même recherche et mêmes motifs que l'assiette de P1, `affiliation_non_determinee` et `assiette_non_determinee` ; D03c lu comme dans P1) ;
  - pour `rente_education`, le taux est celui du palier de l'âge au mois (par enfant : `parametres.csv`, l. 10).
- *Erratum 1.0.6 (#316) :* sous le dictionnaire 1.6, aucun `ouverture_service` d'effet postérieur à A n'est visible à A : le type n'est pas programmable (`types_evenements.csv`, l. 10) ; saisi avant son effet, il est D02b, que l'hypothèse rend visible à sa date d'effet seulement ; à un arrêté égal à l'extraction, sa date d'effet postérieure est refusée (D02c, traitement R) et le poste est arrêté (mesure du rang 4, test de la variante). Une rente `non_ouvert` est toujours valorisée au montant reconstitué ; une rente `non_ouvert` à date d'ouverture visible est une erreur interne, vérifiée après les arrêts. La règle de l'événement programmé reviendra avec un dictionnaire qui rendrait le type programmable.
- **Début** : premier jour du mois qui suit la survenance (`debut_service`).
- **Termes** : les termes de date ≤ A sont échus (probabilité 1, sans actualisation, frais `taux_chargement_psap`) et restent dans P6 (PSAP vie, D1).
- **Revalorisation** : ancre = max(A, début) ; les revalorisations passées entre le début contractuel et A ne sont pas reconstituées (limite, comme sous D06 `H` de B4, § B.17).
- *Erratum 1.0.7 (#299, avis de l'agent actuary (IA)) :* le « début » de l'ancre est le début contractuel du service (`debut_service`, premier jour du mois qui suit la survenance), date d'effet du montant reconstitué, et non le premier mois dû. Pour un enfant posthume (§ 5), dont le premier mois dû suit la naissance, l'ancre reste max(A, début contractuel) : les revalorisations postérieures à A s'appliquent dès le premier mois dû, comme pour les autres unités du poste. Motifs : le droit à la rente naît du décès ; la règle ne crée aucun saut de valeur entre une naissance à A et une naissance le lendemain ; elle donne la valeur d'une rente en service de même échéancier (mesure du rang 5 : rente en service d'un enfant né le 2025-12-10, ouverture d'effet 2025-12-10, 101 683,9251402010, égale à DE8). Jugement d'expert ; alternative écartée : montant d'effet à la naissance, DE8 100 677,1536041594 (−1 006,7715360416), DE12 109 066,9164045060 (−1 090,6691640451).
- **Statut** : `exact` sous les hypothèses du plan ; abaissé à `jugement_expert` par les cas S1 à S3 de la spécification de B4, § B.10 (hypothèse `H` entrée dans le poste, ligne sous hypothèse de la vue, point lu hors des axes), et non par les situations S1 à S3 du § 1.1 : une unité `famille_connue` sans aucun de ces cas est `exact` *(erratum 1.0.6)*.
- *Erratum 1.0.7 (#299) :* quatrième cas d'abaissement, propre au poste : **S4**, naissance d'un enfant tenue au lendemain de l'arrêté (§ 5). La valeur repose sur une date substituée à un fait non constaté à l'arrêté, jugement d'expert non déclaré dans le plan, comme l'âge imputé de D03a (§ 2.1). L'unité est `jugement_expert` ; aucun code dans `hypotheses_defaut` (la situation `a_naitre` n'est pas un défaut de données) ; aucun montant ne change. Une naissance constatée à l'arrêté (enregistrée, antérieure ou égale à A) n'entre pas dans S4.
- *Erratum 1.0.9 (#316, constat CR1 de la revue finale et son complément ; décisions du mainteneur du 8 décembre 2026, M1146 et M1147) :* **décès connu d'un bénéficiaire.**
  - **Date retenue.** Pour une unité S1 ou S2a avec famille (§ 4.2), le décès du bénéficiaire est daté par la plus ancienne des sources renseignées : `famille.date_deces` du membre et, en S1 seulement, la date de décès connue lue par P5 (`date_deces_connu`) et la date du second décès (`date_second_deces`, lue sous la garde du § 4.7, erratum 1.0.9). Cette date est lue comme un fait si elle tombe au plus tard à A, avant comme après la survenance ; postérieure à A, elle n'est pas lue. Un enfant fictif n'a pas de décès.
  - **Extinction.** Les mois sont dus jusqu'au mois du décès inclus (convention de D07a), aucun terme ensuite. Statut `exact`, aucun code dans `hypotheses_defaut` : c'est un fait de la base, non un défaut de données.
  - **Décès au plus tard à la survenance.** Il ne laisse aucun mois dû, puisque le service commence le mois qui suit (« Début ») : valeur 0, unité gardée et restituée. Un membre mort le jour de la survenance reste vivant à la survenance (§ 4.2, erratum 1.0.6) : il est éligible en S2a, sans aucun mois dû.
  - **Mesures** (montages de R4, `rente_conjoint` ; avant : DC3 350 144,9446024489, DC1 310 869,1612544446) :
    - DC3, ME3 mort le 2025-11-20 : 757,50 (novembre seul, 9 000 / 12 × 1,01) ;
    - DC3, ME3 mort le 2025-12-31 (= A) : 1 515 (novembre et décembre) ;
    - DC3, ME3 mort le jour de la survenance : 0 ;
    - DC3, ME3 mort avant la survenance, bénéficiaire désigné par BE9 : 0 ;
    - DC1, ME1 mort le 2025-12-20 (après la survenance, avant le début du service) ou le 2025-11-01 (avant la survenance), ou décès lu par `date_deces_connu` ou par un second décès unique : 0 ;
    - un même décès (2025-11-20) donne 757,50 par chacune des trois sources ;
    - tous ces résultats sont `exact`, sans code ; aucun couple de référence n'emprunte ce chemin.
  - **Limites (§ 8)** : aucun signalement par le bilan (#323) ; aucun report sur un autre membre quand un bénéficiaire désigné est mort.

### 4.5 `ouverture_ponderee`

- **Bénéficiaires fictifs** : produits par une fonction unique d'`engagement` (Q-190 (a)), à partir du plan et de l'assuré décédé.
  - Conjoint : né à la naissance de l'assuré + `ecart_age_conjoint` ans, sexe selon `sexe_conjoint`.
  - Enfant : âge selon `loi_age_enfant`, sans borne faute d'enfant connu, situation `situation_enfant`, aucun handicap.
  - Montant au salaire du décédé, début selon `debut_service`.
- **Poids** :
  - τ_g (taux d'ouverture du lien = **nombre moyen de rentes de g ouvertes par décès couvert** ; probabilité pour g = `rente_conjoint`) (QB4b-3 (a)), ou le poids de la situation récente (§ 3) ;
  - × π(a) pour l'enfant ;
  - × p_D13 sous D13 `H` (QB4b-6 (a) : p multiplie la valeur pondérée ; p = 1 en comptes sociaux).
- *Erratum 1.0.6 (#316) :* les τ (ou n) enfants fictifs suivent tous la loi de l'âge du plus jeune enfant (§ 2.1) : biais prudent en comptes sociaux, limite (§ 8). L'enfant fictif n'a pas de sexe (la structure ne porte aucun `sexe_enfant`) : sous une loi de survie de l'enfant déclarée par sexe, le poste est arrêté `famille_non_determinee` (motif existant, § 4.7) ; remède dans le plan (loi unisexe pour l'enfant) ; alternative écartée : un sexe imputé sans paramètre déclaré. ~~Constat de lecture du code, non encore mesuré par un test.~~ Limite (§ 8). *Erratum 1.0.7 :* mesuré au rang 5 sur un catalogue modifié (transitions depuis `enfant_a_charge` et `enfant_etudes` sous un usage déclaré par sexe) : arrêt `famille_non_determinee` (`SI5|rente_education`) ; avec une loi unisexe, poste calculé à 596 025,8068853003. Limite latente : inatteignable avec le catalogue livré, qui ne déclare de loi de sortie que pour `enfant_handicape` (`inst/extdata/garanties/transitions.csv`), état qu'un enfant fictif n'occupe jamais ; les enfants fictifs sont en service certain jusqu'à leur limite.
- **Statut** : `jugement_expert`.

### 4.6 Pondération (Q-189 (a))

L'adaptateur multiplie `probabilite` et `valeur_actuelle` des lignes rendues par le poids. Une aide unique d'`engagement` sert à `ouverture_ponderee` et au mélange de #100 : deux appelants, tous deux dans `engagement`, le noyau `vap_rente()` restant inchangé.

Tests :
- `git diff` de `vap_rente()` vide ;
- Σ `valeur_actuelle` = poste ;
- `valeur_actuelle` = `flux` × `probabilite` × `actualisation` à 1e-12 près.

Les lignes échues portent alors une probabilité < 1 : ce n'est pas un invariant de P6.

### 4.7 Arrêts et statuts

Motifs existants seuls : ceux de l'adaptateur de B4 et ceux de l'assiette de P1, puis ceux du noyau. Aucun motif nouveau. Le dossier prend le statut le plus faible de ses rentes.

- *Erratum 1.0.9 (#316, revue finale ; décisions du mainteneur du 8 décembre 2026, M1148 et M1149) :*
  - **Second décès.** Un événement `second_deces` ne s'attache pas à un membre. Sa date n'est lue (§ 4.4, erratum 1.0.9) que si le sinistre a une seule rente de conjoint non éteinte, toutes classes comprises (`non_ouvert`, `service`, `suspension`). Une rente de classe non déterminée n'est pas comptée ; une clé de sinistre vide ne compte rien (M396). Sinon, un second décès présent arrête la rente `famille_non_determinee` (motif existant), avant D10f, comme D10f en P5 : le conjoint visé n'est pas déterminé. Mesure : deux rentes de conjoint dans DC1 (RC1 `non_ouvert`, RC9 `service`) ; avant, poste `rentes_a_constituer` de `rente_conjoint` 1 371 673,8314078283 ; après, poste arrêté `famille_non_determinee`. Avec une seule rente non éteinte : DC1 0, `exact`, sans code.
  - **Rang des refus de lecture.** Ils sont levés après tous les arrêts du poste, tous les R2 (`declaration_manquante`) avant tout R1 (`plan_incomplet`), comme le prescrit la spécification de B2, § 6.2 (« on lève `declaration_manquante`, puis `plan_incomplet` »).
    - R2, dans l'ordre : D03c (assiette) ; D03d et D13 déclarées pour un autre poste seulement (§ 3 et § 4.2, erratum 1.0.9) ; D03b et D03h du calcul par rente.
    - R1, dans l'ordre : D03c (collège absent) ; D03b du calcul par rente (clé du membre absente).
    - L'ordre entre motifs d'un même rang est un jugement d'expert de rang : aucun texte ni aucune spécification ne le fixe, et il ne change que le motif publié, jamais un montant.
    - Le code levait auparavant le R1 de D03c avant les R2 du calcul par rente.
    - Mesures : R1 de D03c seul, `plan_incomplet` AF3 ; R1 de D03c et R2 de D03d, `declaration_manquante` AS4 ; R1 de D03c et R2 de D13, SI7 ; R1 de D03c et R2 du calcul par rente (sexe manquant, D03b pour `rentes_en_service` seulement), ME1 (avant : `plan_incomplet` AF3).
  - **Flux de la garantie (CR4).** Un catalogue qui n'a pas exactement un flux `rente_periodique` pour la garantie donne une erreur interne de `.rentes_constituer_calcul()`, comme `.rentes_calcul()` (`flux.csv`). C'est un invariant du catalogue, non un motif d'arrêt. Mesure : deux flux donnent l'erreur interne ; le catalogue livré n'en a qu'un.

### 4.8 Restitution

- `dossiers` : une ligne par unité. `etat` vaut le code de situation (`rente_non_ouverte`, `dossier_sans_rente`, `instruction_pendante`, `instruction_absente`). `date_entree_etat` vaut `rentes.date_saisie`, `dossiers.date_ouverture` ou `sinistres.date_declaration`. `hypotheses_defaut` porte D03a, D03c, D03d, D13.
- **Clé d'une unité sans dossier de rente (S3)** : identifiant composite (`id_sinistre`, garantie), écrit par `.identifiant_composite()` (feuille de route, § 1.30, « Forme retenue pour QB4b-11 », point 1), identité d'un dossier selon G19 *(erratum 1.0.6)*.
- *Erratum 1.0.6 (#316, avis de l'agent actuary (IA)) :* une unité S3 est rangée par `segments_vue()` comme le dossier qu'elle désigne (G19) : sinistre de l'unité pour `annee_survenance` et `gestionnaire` ; garantie souscrite de sa version pour `college` ; contrat de sa version pour `nature_contrat`, `contrat`, `adherent` et `secteur_activite`. Elle n'est jamais rangée comme une ligne de contrat (`hors_survenance`) : c'est un dossier à ouvrir, provisionné au titre de ce sinistre. Une unité S3 dont la garantie souscrite est hors de la population est une erreur interne.
- *Erratum 1.0.6 (#316) :* méthode de la cellule : « champ:méthode » des champs présents parmi ses unités, joints par « ; » (les deux champs pour une cellule sans unité), comme les cellules de segment de P3 ; la méthode de chaque unité est dans `dossiers$methode`.
- Aucune colonne nouvelle (ADR 0014, point 27).
- *Erratum 1.0.3 (#100, avis de l'agent actuary (IA)) :* sous le mélange de `loi_age_enfant` (§ 2.1) et sous `ouverture_ponderee` (§ 4.6), l'échéancier garde une ligne par âge du support censuré et par terme, sans colonne d'âge (ADR 0014, point 27 ; M1022) : `probabilite` et `valeur_actuelle` portent le poids π(a), `flux` le montant de l'âge a (les paliers le font varier d'un âge à l'autre). La clé (cle, poste, date, type_flux) n'est pas unique ; à clé égale, les lignes suivent l'ordre de production, âges croissants (tri stable, § B.12 de B4). Mesure (R1, `echeanciers = "tous"`) : DR0010, 1 918 lignes pour 204 clés, au plus 12 lignes par clé (âges 0 à 10 et l'enfant connu MR0007), 130 clés à flux hétérogène ; Σ `valeur_actuelle` = poste ; `valeur_actuelle` = `flux` × `probabilite` × `actualisation` à 2,3e-13 près.

### 4.9 Incertitude

- `vap_rente_reconstituee` : aléa de processus selon la formule de la spécification de B4, § B.10 (résultat exact), non restitué (B4c).
- `ouverture_ponderee` : l'aléa de processus n'est pas défini, parce que seule l'espérance du nombre de rentes est déclarée (limite pour le produit de P7 en B4c). L'erreur de modèle passe par des plans variantes (E2.24).

### 4.10 Tableau prévisionnel (rang 4 ; comptes sociaux ; validé au visa 0d)

| Couple | Garantie | Variation du total | Statut |
|---|---|---|---|
| R1 | `rente_conjoint` | 0 (Q-194 (b)) | M9 |
| R1 | `rente_education` | 0 (aucune situation) | M1 |
| R2 | `rente_education` | **+244 568,6829078157** (S1, 3 rentes ; visée, M1140) *(erratum 1.0.6)* | M9, approximation (ouverture rendue effective à A, montant / 1,01 pour neutraliser la revalorisation de janvier ; écart attendu nul sous la règle du § 4.4) |
| R2 | `rente_conjoint` | 0 (Q-194 (b)) | M9 |
| R3 | les deux | 0 (poste calculé à 0, aucune unité) | M1 |
| dix couples du décès | `deces` | inchangés | aucun plan ne réunit `deces` et une rente (P0.2) |
| R4 | les deux | couple nouveau (taux d'ouverture 0,6 et 1,2) : `rente_conjoint` 1 682 542,9926622724, `rente_education` 759 836,8309695657 (mesure du rang 4) | provisions totales visées (M1140) ; valeurs de référence produites par la régénération sur la CI *(erratum 1.0.6)* |
| R5 | les deux | couple nouveau sur `construite-rentes-03` (M1142) : `rente_conjoint` 1 682 542,992662272 (égal à R4) ; `rente_education` 1 175 071,944428448, dont `rentes_a_constituer` 914 357,4314704817, `rentes_en_service` 257 378,5671246333, `arrerages_echus` 3 335,945833333333 (mesure du rang 5) | provisions totales visées le 7 décembre 2026 (M1145) ; valeurs de référence produites par la régénération sur la CI *(erratum 1.0.7)* |

Les plans de R1 à R3 changent (poste exigé, liens, frais, paramètres) : régénération certaine, visa du mainteneur sur les valeurs exactes.

### 4.11 Critères (T-k)

1. Deux lignes de catalogue et deux liens ; deux branches du `switch()` (ADR 0014, point 10) ; aucune seconde implémentation de la valeur actuelle probable d'une rente (recherche citée).
2. Tests du § 4.6.
3. Chaque situation restituée à part.
4. Valeurs en dur de la base R4 calculées par deux chemins (package ; R de base sans `provie`) à 1e-10.
5. Couverture : chaque jeton `champ:méthode` × garantie est porté par au moins un couple (R2 pour `famille_connue` de l'éducation, R4 pour les autres). *Erratum 1.0.6 :* les deux champs partagent la cellule ; un jeton est couvert par un couple dont une cellule `calcul` calculée le contient et qui a un dossier du poste de cette méthode, de montant non nul (ADR 0011, point 15, annoté le 7 décembre 2026).
6. Tableau avant / après, visa, références régénérées sur la CI.
7. *Erratum 1.0.9 (revue finale) :* valeurs en dur des montages de `construite-rentes-02` et `-03` (`tests/unitaires/base_construite_rentes.R`) :
   - DC3 : 757,50, 1 515 et 0 (ME3 mort le 2025-11-20, à A, le jour de la survenance), `exact`, sans code ;
   - DC1 : 0, `exact` ;
   - invariance des trois sources du décès (757,50) ;
   - second décès ambigu : arrêt `famille_non_determinee` ;
   - refus R2 de D03d (AS4) et de D13 (SI7), avec le témoin sous `S` inchangé ;
   - rang des refus (§ 4.7) ;
   - erreur interne de CR4 ;
   - C3 : ME12 né à A (2025-12-31), DE12 110 157,5855685511, `exact`, sans code. C'est la même valeur que pour une naissance substituée au lendemain de A (S4), seul le statut les distingue ;
   - CR5 : DE11 160 306,2991401958 et 2 948,779166666666 (§ 2.1) ;
   - couples J1 à J4, C1 à C4, V1, V2, R1 à R5 inchangés.

## 5. #299 — enfant posthume ou né après l'arrêté (QB4b-7 (a))

- **Population** : enfant dont la ligne valable à A est `a_naitre`, ou dont la naissance enregistrée est postérieure à A, bénéficiaire d'une rente non ouverte (S1) ou éligible dans un dossier sans rente (S2a).
- **Traitement** : engagement futur, poste `rentes_a_constituer`, champ `famille_connue`.
  - Naissance tenue au **lendemain de l'arrêté**. Prudent quand le taux est au moins égal à la revalorisation ; jugement d'expert ; alternative écartée : survenance + 9 mois.
  - Naissance vivante tenue pour certaine (comptes sociaux, service certain, E2.15).
  - Les mois antérieurs à la naissance ne sont pas dus. Un événement de montant antérieur fixe le montant du premier mois dû au palier de la naissance.
- **Rente de classe `service` ou `suspension` avec une naissance postérieure à A** : la base se contredit ; l'arrêt `famille_non_determinee` de la spécification de B4, § B.24, est maintenu.
- **Mesure (M10)** : aucune ligne `a_naitre` et aucune naissance postérieure au 2024-12-31 dans les six bases. Treize couples `identical()` attendus.
- *Erratum 1.0.7 (#299, avis de l'agent actuary (IA) sur les questions de coder ; décisions du mainteneur du 7 décembre 2026, M1142 à M1144) :*
  - **Population étendue (G1, G2 ; M1144).** Est **posthume** tout enfant (lien `enfant`) dont la ligne valable à A est `a_naitre` ou dont la naissance enregistrée est postérieure à la survenance du sinistre du dossier (définition du module `donnees`, § 8.9, et R11, M662). Pour tout enfant posthume, le premier mois dû et le palier suivent les puces ci-dessous. La règle vaut en P6 et en P5 ; en P5, l'arrêt d'une naissance postérieure à A est maintenu (§ B.24 de B4).
  - **Naissance retenue.** La naissance enregistrée si elle est antérieure ou égale à A (naissance constatée ; origine de survie A) ; sinon — ligne `a_naitre`, ou naissance enregistrée postérieure à A, même saisie avant A — le lendemain de l'arrêté (naissance substituée ; origine de survie à la naissance ; cas S4, § 4.4). Une date future est une date prévue ou une erreur, non un fait constaté, et la règle ne dépend pas de la saisie d'une date prévisionnelle. Jugement d'expert ; alternative écartée : la date enregistrée (K12 : DE12 110 134,7968600626 au lieu de 110 157,5855685511, −22,7887084885 ; la règle retenue est prudente quand le taux dépasse la revalorisation, 1,25 % contre 1 %).
  - **Premier mois dû.** début = max(`debut_service`, naissance retenue) ; un mois p est dû si début ≤ p (règle du mois dû, spécification de B4, § B.4, point 1). Les mois commencés avant la naissance ne sont pas dus. Sous un arrêté de fin de mois, la naissance au lendemain de A tombe un premier du mois, et ce mois est dû.
  - **Montant.** Montant reconstitué (§ 4.4), ou montant enregistré en P5, d'effet au début contractuel, au palier de l'âge à la naissance ; le palier de la date d'effet se lit à max(date d'effet, naissance), et les mois suivants suivent les paliers par le rapport des taux (§ B.6 de B4). C'est la lecture de « Un événement de montant antérieur fixe le montant du premier mois dû au palier de la naissance ».
  - **Revalorisation** : § 4.4, erratum 1.0.7.
  - **Origine de survie** : la naissance retenue si elle est substituée (naissance vivante certaine), A sinon ; sans loi de sortie de l'état payeur, service certain (catalogue livré).
  - **Fin de charge (M1143, option (a)).** La situation `a_naitre` se lit par `etat_fin_charge()` sans études ni handicap, comme pour tout enfant connu dont la situation à l'arrêté n'est ni `scolarise`, ni `apprenti`, ni `handicape` : charge jusqu'à `age_limite`. Cette règle est moins prudente que l'enfant fictif `scolarise` des plans de référence (QB4b-8 (a)). Jugement d'expert ; limite (§ 8). Alternative écartée par le mainteneur : lire `structure_familiale$situation_enfant` (R5 sans K13 : DE8 176 860,9993304146, DE12 191 599,4159412824, `rentes_a_constituer` +156 618,9045629449).
  - **Statut** : S4 pour une naissance substituée (§ 4.4, erratum 1.0.7).
  - **Critère (G1, G2)** : ME8 né le 2025-12-10, en P6 comme en P5 avec une ouverture d'effet 2025-12-01, vaut 101 683,9251402010 (second chemin en R de base de l'agent actuary). Les jeux `-04`, `-06`, `-07` et `-08` ne portent aucun enfant né après la survenance ni aucune ligne `a_naitre` : ~~treize~~ quatorze couples (J1 à R4) inchangés attendus, mesurés `identical()` hors `fiche$empreintes$code`.
  - **Sinistre de référence.** La survenance comparée à la naissance est celle du sinistre du dossier de l'unité, non celle de `famille.id_sinistre` ; ~~toute incohérence entre les deux est refusée en amont (`hors_domaine`), sauf un `id_sinistre` manquant, qui suit le dossier~~ *(erratum 1.0.8, avis de l'agent actuary (IA))* un `famille.id_sinistre` qui désigne un sinistre d'un autre assuré est refusé en amont (`hors_domaine`, `famille.id_sinistre`, `R/donnees.R`, contrôle de domaine de la famille) ; un `id_sinistre` manquant, ou qui désigne un autre sinistre du même assuré, n'est ni refusé ni signalé : le calcul suit le sinistre du dossier (mesure : ME13 rattaché à un sinistre `arret_travail` de 2023 de AS13, DE13 inchangé ; ME13 né le 2023-06-01, 94 053,62 sous les deux rattachements ; limite, § 8). Mesure : ME13 sans `id_sinistre`, DE13 105 934,1680990263 (inchangé) ; ME13 né le 2025-08-01, 104 722,7636844302 dans les deux variantes.
  - **Ligne `a_naitre` portant une naissance.** Refusée en amont (`hors_domaine`, `famille.date_naissance`), mesuré sur ME13 (ligne du 2025-11-20) et ME8 (ligne du 2025-12-01) : ni naissance enregistrée, ni cas S4. Une garde d'erreur interne dans le moteur est examinée à la revue finale.
  - **Premier mois d'une naissance substituée.** Probabilité 1 (convention du noyau, § B.25 de B4).

## 6. Données (Q-192 (a), visa 0d)

### 6.1 Base construite `construite-rentes-02` et couple **R4** (`recommandees`, A = 2025-12-31, `restitution$echeanciers = "tous"`)

Le couple est déclaré `a_produire` au rang 4 et produit par la régénération. Simulateur et jeux sont inchangés ; #295 reste hors périmètre.

Motifs :
- `-08` ne porte ni S2, ni S3, ni D13, ni D03d, ni #299 (M1, M8, M10) ;
- `ouverture_ponderee` resterait sans couple, alors que la batterie exige la couverture des méthodes (`tests/test_reproductibilite.R:300-312`, ADR 0011, point 15) ;
- un recoupement contre la loi vraie n'apporte rien : P6 réemploie le noyau déjà recoupé (spécification de B4, § B.26 (b)), la reconstitution est une règle déterministe testable en dur, et `ouverture_ponderee` est un jugement d'expert dont l'écart à la loi vraie est un écart de modèle par construction.

R3 n'est pas étendue : ses valeurs visées restent intactes.

### 6.2 Cas de `construite-rentes-02`

Cadre : `institution_prevoyance`, ~~extraction et A le 2025-12-31~~ extraction le 2026-01-31, A le 2025-12-31 (K10 exige une saisie postérieure à A) *(erratum 1.0.6)*, début de l'historique le 2016-01-01. CT1 est un collectif obligatoire (effet 2010-01-01) qui porte trois garanties :
- GS1 `deces` ;
- GS2 `rente_conjoint` viagère 0,20, `marie_pacs`, `non_remariage` FALSE, trimestrielle échue ;
- GS3 `rente_education` (paliers 0-11 : 0,10 ; 12-17 : 0,15 ; 18 et plus : 0,20 ; `age_limite` 18, `age_limite_etudes` 26, `prolongation_handicap` TRUE).

Le taux du tarif vaut 0,0125. Dates et salaires sont à arrêter par `coder-approfondi` dans les bornes ci-dessous.

| Cas | Situation | Contenu |
|---|---|---|
| K1 | S1, ouverture d'effet postérieur à l'arrêté, saisie après A *(erratum 1.0.6)* | décès le 2025-12-05, instruit ; conjoint ; dossier et rente ; `ouverture_service` d'effet 2026-01-01 ~~saisi avant A~~ saisi le 2026-01-03, 10 000 = 0,20 × 50 000, hors de la vue : montant reconstitué, égal à celui de l'événement |
| K2 | S1, sans événement | décès le 2025-12-08 ; enfant né en 2012, `scolarise` ; montant reconstitué (palier 12-17) |
| K3 | S2a avec famille | décès en octobre 2025, instruit ; conjoint `partenaire_pacs` ; dossier sans rente ; termes échus de novembre et décembre |
| K4 | S2a sans famille | dossier `rente_conjoint` sans famille |
| K5 | S3a, situation récente | assuré `marie` (déclaration de moins de 24 mois), `nombre_enfants_charge` 2, non instruit |
| K6 | S3a, situation périmée | D03d `H`, structure par défaut |
| K7 | S3b | capital réglé sans instruction (D13 `H`, p = 1) |
| ~~K8~~ | ~~#299~~ | ~~enfant `a_naitre` d'un sinistre instruit, rente non ouverte~~ retiré de `construite-rentes-02` (il arrêterait la rente d'éducation avant le traitement du rang 5) ; porté par `construite-rentes-03` (= `-02` + K8) au rang 5, couple éventuel décidé à ce rang (M1139, option (a)) *(erratum 1.0.6)* |
| K9 | S2b | conjoint connu, aucun dossier de rente : signalement seul |
| K10 | frontière P7 | décès du 2025-12-20, saisi en 2026 : hors population |
| K11 | #100 dans P5 | enfant en service sans naissance, un enfant connu plus âgé (borne) |

- *Erratum 1.0.6 (#316, A2 retenu) :* les sinistres à dossier de rente (SI1 à SI4, SI11) portent un dossier `deces` sans prestation (DD1 à DD4, DD11) ; DD7 (K7, capital réglé, D13) est inchangé. Sans ces dossiers, la garantie décès souscrite rendait D10c ; avec eux, D10c n'est plus détecté, aucune autre détection n'apparaît et P6 est identique. SI5, SI6 et SI9 restent sans dossier (repli de la recherche de version, S3 et S2b). La base ne change jamais en place : une base modifiée prend le numéro suivant.

- *Erratum 1.0.7 (#299, M1142) : base `construite-rentes-03`* = `construite-rentes-02` + trois cas ; les assurés de K8 et K12 sont célibataires, sans conjoint.

| Cas | Situation | Contenu |
|---|---|---|
| K8 | S1, `a_naitre` | SI8 / AS8, décès le 2025-11-20, instruit ; DE8 (rente RE8 non ouverte), DD8 ; ME8 ligne `a_naitre` saisie le 2025-12-01 ; correction (née le 2026-01-14) saisie le 2026-01-20, hors de la vue à A : naissance substituée (S4) |
| K12 | S2a avec famille | SI12 / AS12, décès le 2025-10-25 ; DE12 sans rente, DD12 ; ME12 né le 2026-01-15, ligne saisie le 2025-11-12 : naissance enregistrée postérieure à A, substituée (S4) |
| K13 | P6, naissance constatée | AS13 né le 1988-02-20, AF13 (salaire de référence 50 000) ; SI13 : survenance 2025-10-08, déclaration 2025-10-15, instruction 2025-10-27, saisie 2025-10-16 ; DE13 (GS3) et DD13 (GS1) ouverts le 2025-10-29 ; RE13 non ouverte, saisie le 2025-11-24 ; BE6 saisi le 2025-11-21 ; ME13 (F) née le 2025-11-15, ligne saisie le 2025-11-20 ; DE13 105 934,1680990263, `exact`, 73 termes dont celui du 2025-12-31 (416,6667) déjà échu |
| K13, partie P5 | P5, enfant posthume en service | AS14 né le 1983-06-05, AF14 (salaire 46 000) ; SI14 : survenance 2025-09-10, déclaration 2025-09-18, instruction 2025-09-29 ; DE14 et DD14 ouverts le 2025-09-30 ; RE14 saisie le 2025-11-28 ; EV6 `ouverture_service` d'effet 2025-10-01, saisi le 2025-12-01, 4 600 ; BE7 saisi le 2025-11-26 ; ME14 (M) né le 2025-11-20, ligne saisie le 2025-11-25 ; DE14 : `rentes_en_service` 97 072,26798443755, `arrerages_echus` 387,1666666666666 |

Valeurs en dur : ~~**non mesurées** ; elles seront calculées au rang 4 par deux chemins~~ calculées au rang 4 par deux chemins (package ; R de base sans `provie`), concordants à 1e-10 *(erratum 1.0.6)*.

## 7. Textes

Aucune lecture amont n'est requise : Q-193 (a) est confirmée. `regulatory` intervient en aval, en contrôle de conformité des renvois du recensement (§ 3.6 et D1 : R343-7, 4°, par analogie ; ANC 223-1 ; ANC 142-3 et 142-4 pour l'alignement ; R343-3, 1°, pour les frais). Aucun texte nouveau n'est cité.

*Erratum 1.0.8 (contrôle de conformité de l'agent regulatory (IA), 7 décembre 2026) :* aucun renvoi n'est littéral pour P6 ; le rattachement reste un jugement (D1, M121). Qualification : R343-7, 4° (autres opérations d'assurance ; version en vigueur depuis le 10 juin 2024), par analogie ; ANC 2015-11, art. 223-1, 2e alinéa (contrats en unités de compte, montants liquidés en euros ; recueil ANC « Assurance » en vigueur au 1er janvier 2025, consolidation), par analogie ; ANC 142-3 et 142-4, par alignement (textes de la provision mathématique) ; R343-3, 1° (version en vigueur depuis le 1er janvier 2020), par alignement, pour les frais. Aucun texte lu ne fixe de règle de taux pour la PSAP vie : R343-3 ne la range pas parmi ses catégories, et le chapitre II du titre IV du règlement ANC 2015-11 n'a pas de section PSAP. La date de naissance conventionnelle de l'enfant à naître (§ 5) est un jugement d'expert, non une lecture d'un texte de filiation.

## 8. Limites déclarées

- S2b non provisionné en B4b (§ 1.2 ; #317) : environ 623 571 € (R1) et 393 619 € (R2) *(erratum 1.0.1)*.
- Revalorisations passées non reconstituées (§ 4.4).
- La loi d'âge ne tient compte ni de la situation de l'enfant ni du palier révélé par le montant enregistré (§ 2.2).
- Aucun handicap chez les enfants fictifs.
- Aléa de processus d'`ouverture_ponderee` non défini (§ 4.9).
- Taux d'ouverture déclaré seul, sans diagnostic. Constat empirique de `-08`, 27 décès : 0,444 (conjoint) et 0,407 rente d'éducation par décès (M11), biaisé par l'exclusion des capitaux non réclamés.
- Colonne facultative `sinistres.date_instruction` absente : tout décès sans dossier de la garantie est classé S3a ou S3b, le signalement S2b ne détecte rien, et l'absence de la colonne n'est pas restituée au bilan (§ 4.2 ; issue proposée) *(erratum 1.0.6)*.
- Enfant fictif sans sexe : arrêt `famille_non_determinee` sous une loi de l'enfant par sexe (§ 4.5) *(erratum 1.0.6)* (limite latente : inatteignable avec le catalogue livré ; § 4.5, erratum 1.0.7).
- Enfants fictifs tous à la loi de l'âge du plus jeune enfant (§ 4.5) *(erratum 1.0.6)*.
- Sinistre instruit après A dont le capital est réglé à A : hors population (§ 4.2) *(erratum 1.0.6)*.
- Enfant posthume sans poursuite d'études (situation `a_naitre` lue sans études), à la différence de l'enfant fictif `scolarise` (§ 5 ; M1143) *(erratum 1.0.7)*.
- Rattachement de `famille.id_sinistre` à un autre sinistre du même assuré : ni refusé ni signalé ; le calcul suit le sinistre du dossier (§ 5) *(erratum 1.0.8)*.
- Enfant posthume sous une loi par génération : génération de l'année du lendemain de A ; une table dont l'axe s'arrête avant cette année est lue hors des axes (arrêt `hors_axes`, ou S3 sous `derniere_valeur`). Limite latente : inatteignable avec le catalogue livré *(erratum 1.0.7)*.
- Population de D03d prise avant les exclusions pour `engagement` : un sinistre exclu, que le poste ne lit pas, peut faire détecter D03d et exiger une déclaration D03d et `d03d_mois` sans objet (§ 3 ; #321) *(erratum 1.0.9)*.
- Unité S3 de poids d'ouverture nul : un paramètre manquant de sa seule valeur (affiliation, assiette, naissance du conjoint fictif) arrête tout le poste, conformément au § 4.7 (#320) *(erratum 1.0.9)*.
- Arrérage payé sur une rente non ouverte : ni détecté ni déduit, le terme est compté deux fois (mesure : un paiement de RE13 sur décembre 2025 laisse DE13 à 105 934,1680990263 ; #322) *(erratum 1.0.9)*.
- Décès d'un bénéficiaire antérieur à la survenance (`famille.date_deces`, ou `second_deces` rattaché) : valorisé à 0 comme un fait (§ 4.4, erratum 1.0.9), mais signalé par aucun défaut du bilan (#323) ; aucun report sur un autre membre quand un bénéficiaire désigné est mort *(erratum 1.0.9)*.
- Lecture de « vivant à la survenance » : `>=` partout dans le poste et dans la borne de D03a (§ 2.1, erratum 1.0.9), stricte dans `.reconstituer_capital()` (majoration du capital décès) jusqu'à #319 *(erratum 1.0.9)*.

## 9. Écarts à annoter

- **ADR 0014** : point 31 (deux adaptateurs, pondération dans l'adaptateur, aide commune avec #100) ; point 32 (seam réel).
- **ADR 0010** : point 17 (section `liens`, exigée dès qu'une garantie de rente est au périmètre).
- **Catalogue** : `CHAMPS_POSTE`.
- **Dictionnaire** : rien en B4b (Q-194 (b)).
- **`CONTEXT.md`** : « structure familiale par défaut », « taux d'ouverture », « dossier de rente non ouvert ».

## 10. Décisions du visa 0d (mainteneur, 6 décembre 2026, en session)

| Question | Décision | Section |
|---|---|---|
| QB4b-1 (= Q-192) | (a) base construite `construite-rentes-02` et couple R4 ; simulateur et jeux inchangés ; #295 hors périmètre | § 6 |
| QB4b-2 (= Q-194) | (b) contrôle de signalement de `donnees`, dictionnaire inchangé ; extension de D14 en #317 | § 1.2 |
| QB4b-3 | (a) taux d'ouverture = nombre moyen de rentes ouvertes par décès couvert | § 4.5 |
| QB4b-4 | (a) loi discrète bornée par censure, naissance = survenance − a ans, mélange exact ; uniforme sur 0:17 dans les plans de référence | § 2.1 |
| QB4b-5 | (a) loi exigée partout où D03a `regle` s'applique à un poste qui lit l'âge d'un enfant | § 2.1 |
| QB4b-6 | (a) p de D13 multiplie la valeur pondérée (p = 1 en comptes sociaux) | § 4.2, § 4.5 |
| QB4b-7 | (a) #299 en P6, naissance au lendemain de l'arrêté, naissance vivante certaine, arrêt maintenu pour une rente en service | § 5 |
| QB4b-8 | (a) situation de l'enfant fictif déclarée, `scolarise` dans les plans de référence | § 4.3 |
| QB4b-9 | `d03d_mois` requis par le bilan, 24 dans les plans de référence | § 3 |
| QB4b-10 | sans objet (QB4b-2 (b)) | — |
| QB4b-11 | forme à fixer par `architect` : clé d'une unité sans dossier de rente ; entrée `liens` exigée dès qu'une garantie de rente est au périmètre ; clé du signalement hors dictionnaire ; cause de D03d sans population | § 1.2, § 3, § 4.3, § 4.8 |
| Tableau prévisionnel | validé (§ 2.2 et § 4.10) ; valeurs exactes visées à chaque commit qui change une provision totale | § 2.2, § 4.10 |
| Issues | T-l #315, T-k #316, #317 (D14 étendu, lot Bdr-f), #318 (documentation de SI0164 et SI0209) créées | — |

## 11. Mesures (commandes et sorties)

Toutes les mesures ont été lancées par `Rscript <script>` dans le répertoire des scripts de la consultation, sur le package installé par `git archive HEAD | tar -x` puis `R CMD INSTALL --no-test-load`, à `623f217`, `provie` 0.26.0, R 4.3.3. Les scripts sont hors dépôt.

- **M1** (`m1_situations.R`) *(erratum 1.0.1 : le filtre testait l'absence de tout dossier de rente par sinistre ; SI0171, dossier `rente_conjoint` présent mais aucun dossier `rente_education`, n'y apparaît pas : voir § 1.3)* :
  - R1 : `rentes retenues : 108 ; extinction 44, service 64` ; situations 1, 2 et 3 à 0 ; « décès instruit, rente souscrite, sans dossier de rente : 11 », dont les familles portent un conjoint pour SI0164 et SI0209.
  - R2 : `non_ouvert 3` (RR0016, RR0017, RR0018 ; DR0014, DR0015) ; 10 décès sans dossier de rente.
  - R3 : 0 partout ; SI7 sans famille.
- **M2 et M3** : `ouverture_service` d'effet 2025-01-01, saisis du 2025-01-02 au 2025-01-22. Montants 11 820 = 0,20 × 59 100 et 5 745 = 0,15 × 38 300. SI0164 (`marie`, ME0814) et SI0209 (`marie`, ME1471) sur CT04 et CT06, garanties GR07 et GR11 ; SI0084 : enfant de 21 ans, `autre`, non éligible.
- **M4** : `flux_futurs` : SI0164 capital 126 675 réglé le 2034-03-04 ; SI0209 capital 60 975 réglé le 2035-11-08.
- **M5** (`m5_couples.R`) :
  - dix couples du décès : seuls C2 et C4 sont arrêtés (`diagonale_partielle`) ;
  - R1 `rente_education` arrêté `famille_non_determinee` ; `rente_conjoint` 9 944 659,660798086 ;
  - R2 : 9 119 317,3828626201 et 246 934,8291844829 ;
  - R3 : 1 315 360,9077524482 et 870 293,2784785992.
- **M7** (`m7_age.R`, convention de mi-année) : âge 0 → 647 317,0546899925 ; âge 25 → 478 136,1568888989 ; naissance vraie → 531 534,4771404369.
- **M7b** (`m7b_age.R`, convention prudente) : âge 0 → 649 542,0637082446 ; âge 10 → 604 514,9056870096 ; âge 17 → 531 930,9171294593 ; mélanges du § 2.2.
- **M8** : décès 76, situation manquante 0, date manquante 0 ; médiane 80,3 mois ; part au-delà de 24 mois 0,908 ; de 36 mois 0,829 ; de 60 mois 0,618.
- **M9** (`m9_p6.R`) : R1, D14 transposé (2 conjoints) +623 571,0015398711 ; R2, D14 transposé (1) +344 906,7285675537 ; R2, situation 1 +244 568,6829078157 (`rente_education`).
- **M10** : six bases, `a_naitre` 0, naissances postérieures au 2024-12-31 : 0 ; seule `v1-modeste-08` (et `construite-rentes-01`) porte des garanties de rente.
- **M11** : 27 décès de la fenêtre couverts ; `rente_conjoint` 12 rentes (0,4444 par décès) ; `rente_education` 11 rentes (0,4074 par décès), sur 8 sinistres.
- **Rang 5 (#299, erratum 1.0.7)** : mesures de `coder-approfondi`, remesurées par `audit` sur `e14ef0a` (package installé depuis l'arbre de travail, R 4.3.3) : `tests/unitaires/base_construite_rentes.R` 133 OK ; batterie unitaire complète 4342 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 180 OK, 2 ATTENDU (R5 `a_produire`, #262) ; concordance `--strict` 45 OK ; quatorze couples J1 à R4 `identical()` hors `fiche$empreintes$code` ; R5 : totaux du § 4.10 ; second chemin en R de base concordant à 1e-10. Naissance à A (ME12 né le 2025-12-31) : DE12 110 157,5855685511, `exact`, égal à la valeur substituée (aucun saut à la frontière).
- **Revue finale (erratum 1.0.9)** : corrections `5cd6ce4` (#316), `ecb8b47` (#100) et `9f9d5e3` (#299). Mesures remesurées par l'agent actuary (IA) à `d69c251` : package installé par `git archive HEAD` puis `R CMD INSTALL --no-test-load` dans une bibliothèque hors dépôt, R 4.3.3, `provie` 0.26.0 ; `tests/unitaires/base_construite_rentes.R` exécuté seul, sous `options(warn = 2)`, sans `[ECHEC]` ni `[ATTENDU]` ; section « corrections de la revue finale de B4b » : C1, Q2, CR1 et son complément, CR1 par `date_deces_connu`, CR5, second décès (deux cas), invariance, C3, CR4, rang des refus (deux cas), tous `[OK]`, aux valeurs des § 2.1, § 4.2, § 4.4, § 4.7 et § 4.11. Batteries de l'arbre final rapportées par `5cd6ce4` (non remesurées ici) : reproductibilité 184 OK, 1 ATTENDU (#262) ; concordance `--strict` 45 OK.
- **Non mesuré** : valeurs en dur de R4 ; effet du seuil D03d sur R4 ; valeur exacte de P6 sur R2 sous l'implémentation (M9 est une approximation) ; effet du repli de recherche de la version de D14 sur une base sans dossier `deces`.

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 06/12/2026 | Projet de la consultation 0b (`actuary-approfondi`), non visé. |
| `1.0.0` | 06/12/2026 | Visa 0d du mainteneur (§ 10) ; versée par la session au rang 0 ; numéros d'issue reportés (#315, #316, #317, #318). |
| `1.0.1` | 06/12/2026 | Erratum du rang 1 (#315), d'après l'avis de l'agent actuary (IA) : SI0171 (§ 1.3, § 1.4, § 1.2, § 8, § 11) ; lecture de la limite du conjoint (§ 1.1) ; repli appliqué aussi à D14, visé par le mainteneur (§ 1.2). Aucune provision changée. |
| `1.0.2` | 06/12/2026 | Erratum du rang 2 (#100), d'après l'avis de l'agent actuary (IA) sur les questions de coder : enfant connu qui borne l'âge imputé (vivant à la survenance), unité de la borne (§ 2.1). Renvoi au § B.27 de la spécification de B4 (forme de `palier_non_enregistre` sous le mélange). Aucune provision changée par l'erratum. |
| `1.0.3` | 06/12/2026 | Erratum du rang 2 (#100), d'après l'avis de l'agent actuary (IA) sur les questions de l'audit léger : naissance imputée d'un enfant quand la survenance est un 29 février (§ 2.1) ; forme de l'échéancier sous le mélange (§ 4.8). Aucune provision changée. |
| `1.0.4` | 07/12/2026 | Erratum du rang 3 (#116), d'après l'avis de l'agent actuary (IA) : effet sur le bilan des treize couples (ligne D03d `non_implemente` retirée ; aucune provision), cause `population_non_transmise` et argument `lecteurs_famille` (M1136), règle de la plus tardive survenance et refus de l'assuré (§ 3). Aucune provision changée. |
| `1.0.5` | 07/12/2026 | Erratum du rang 3 (#116), d'après la mesure de l'audit léger : un refus de `sinistres.id_assure` bloque D03d entier (cause de colonne), au lieu de l'exécution partielle écrite en 1.0.4 ; situation sans date refusée en amont (§ 3). Aucune provision changée. |
| `1.0.6` | 07/12/2026 | Erratum du rang 4 (#316), d'après les avis de l'agent actuary (IA) (actuary-approfondi au rang 4, actuary sur la reprise) et les questions de coder et de l'audit léger : S3 sur `deces` seul (§ 1.1, § 4.2) ; S2a sans famille lu par garantie, limite d'âge appliquée par le calcul, unité de montant nul (§ 4.2) ; instruction inconnue et colonne `date_instruction` absente (§ 4.2, § 8) ; ouverture programmée inatteignable sous le dictionnaire 1.6 (§ 4.3, § 4.4) ; statut (§ 4.4) ; structure par défaut dans le contrôle d'égalité de QB4b-5, taux d'ouverture 0,6 et 1,2 (§ 4.3, M1140) ; enfants fictifs à la loi du plus jeune et sans sexe (§ 4.5, § 8) ; clé composite, segment d'une unité S3, méthode de la cellule (§ 4.8) ; couverture (§ 4.11, ADR 0011 point 15) ; cadre, K1, K8 (M1139) et dossiers `deces` de `construite-rentes-02` (§ 6.2) ; valeurs de R2 et R4 (§ 4.10). Aucune provision changée par l'erratum. |
| `1.0.7` | 07/12/2026 | Erratum du rang 5 (#299), d'après l'avis de l'agent actuary (IA) sur les questions de coder et les décisions du mainteneur (M1142 à M1144) : population étendue à l'enfant né après la survenance, en P6 et P5 ; naissance retenue, premier mois dû, montant, revalorisation, origine de survie, fin de charge de l'enfant posthume (§ 5, § 4.4) ; statut S4 (§ 4.4) ; limites latentes de l'enfant fictif et de la génération (§ 4.5, § 8) ; `construite-rentes-03` (§ 6.2) ; R5 (§ 4.10). Aucune provision d'un couple existant changée. Compléments de la reprise : cas K8, K12, K13 (§ 6.2), ligne R5 visée (M1145, § 4.10), sinistre de référence et ligne `a_naitre` datée (§ 5), mesures du rang 5 (§ 11). |
| `1.0.8` | 07/12/2026 | Erratum de la validation de fin de branche, d'après l'avis de l'agent actuary (IA) : le rattachement de `famille.id_sinistre` à un autre sinistre du même assuré n'est ni refusé ni signalé (§ 5, § 8) ; d'après le contrôle de conformité de l'agent regulatory (IA), qualification des renvois de P6 et absence de règle de taux de la PSAP vie (§ 7). Aucune provision changée. |
| `1.0.9` | 08/12/2026 | Erratum de la revue finale (règle 10 ; `5cd6ce4`, `ecb8b47`, `9f9d5e3`), d'après l'avis de l'agent actuary (IA) et les décisions du mainteneur du 8 décembre 2026 (M1146 à M1149) : refus R2 `declaration_manquante` pour D03d et D13 déclarées pour un autre poste seulement, extension de la liste fermée de B2 § 6.2, traitement S de D13 inchangé (§ 3, § 4.2) ; rang des refus, tous les R2 avant tout R1 (§ 4.7) ; décès connu d'un bénéficiaire S1 ou S2a lu comme un fait, extinction au mois du décès, statut exact sans code (§ 4.4) ; garde du second décès (§ 4.7) ; erreur interne du flux `rente_periodique` (§ 4.7) ; enfant qui borne D03a vivant à la survenance au sens de `>=` (§ 2.1) ; critères (§ 4.11) ; limites #319 à #323 (§ 8) ; mesures (§ 11). Aucune provision totale de référence changée. |
