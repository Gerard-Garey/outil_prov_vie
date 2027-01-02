# Spécification de la branche B4bs — reliquats des rentes à constituer (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 1er janvier 2027, à l'étape 0b de la branche B4bs `claude/rentes-a-constituer-reliquats` (PR #461 ; code de `f718bd6`). Périmètre : #450, #453, #454, #456, #460. Mesures : R 4.3.3, `LC_ALL=C.UTF-8`, `provie` 0.37.0 installé hors dépôt.*
>
> *Statut : **`0.1.7`, règles visées par le mainteneur le 1er janvier 2027** (0d, `0.1.1`, les cinq points du § 7, option recommandée de chacun ; précisions des `0.1.2` et `0.1.3`, extension de la `0.1.4` décidée le même jour, précisée à la `0.1.5` ; rang 3 précisé à la `0.1.6`, rang 4 élargi à la `0.1.7` : § 9) ; chaque total changé reste à viser sur le code final, avant commit. Décisions antérieures : M1506 (périmètre), M1509 (plan 0a ; arrêt large de #456). Les points visés sont au § 7.*
>
> *Résultats modifiés : aucun (document). Prévus : § 6.*
>
> *Renvois : feuille de route, § 1.41 ; spécifications de B2 (§ 5.3), de B4b (§ 1, § 4.2, § 4.8), de B6b (§ 1.2) et de B6r (§ 2) ; ADR 0010, points 6 et 14 ; ADR 0014, point 27.*

**Preuve** : **[V]** mesuré sur le code actuel, ou lu à l'emplacement cité ; **[C]** contre-calcul sans le moteur ; **[P]** prototype, copie du package hors dépôt ; **[H]** jugement d'expert.

**Cadre des mesures** : sauf mention, base du couple R4 (`construite-rentes-02`), arrêté du 31/12/2025, comptes sociaux, poste `rentes_a_constituer`. « Conjoint » et « éducation » désignent les deux garanties de rente. CT9 est une copie du contrat CT1. Une **unité** est une ligne que le poste valorise.

**Contre-calcul** : script en R de base, sans `provie`, écrit pour cette spécification à partir de la formule de la table fictive et des paramètres du plan. Les valeurs du moteur ou du prototype, ci-dessous, y sont retrouvées à 1e-13 près en relatif.

| Unité | Conjoint **[C]** | Éducation **[C]** |
|---|---|---|
| SI3, non instruit (poids 0,6 ; 1,2) | 218 371,7865330895 | 152 783,9916961247 |
| SI5 (1 ; 2) | 319 031,3975140494 | 237 631,5400776698 |
| SI6 (0,6 ; 1,2) | 140 208,2537823684 | 128 587,4404097042 |
| SI7 (1 ; 1,2) | 295 292,5779010140 | 139 239,7471526196 |
| DC3, conjoint ME3 connu ; conjoint supposé | 350 144,9446024489 ; 363 952,9775551492 | — |
| DE2, un enfant ; deux enfants | — | 91 123,0250227096 ; 193 191,6153089491 |

Totaux de R4 : conjoint 1 682 542,9926622724 ; éducation 759 836,8309695657, dont 596 581,7526627033 à constituer. Les montants de poste des § 1 à § 3 s'en déduisent par addition ou soustraction d'unités.

**Contrats partagés** : `lectures.csv` (+4 lignes, § 4) et valeur des clés (§ 1). Dictionnaire, format du plan et colonnes de l'objet retourné inchangés.

**Lignes d'indicateur nouvelles** : trois, de même forme que `membre_assure_lui_meme` (B6r, § 1). `valeur_regle` et `valeur_retenue` à `NA`, `depassement` TRUE, tri par clé puis membre (octets), après les lignes existantes, dans l'ordre du tableau. Aucune pour un poste arrêté.

| `regle` | Dit que | `detail` | § |
|---|---|---|---|
| `contrat_sans_dossier_rente` | un décès instruit ouvre droit, ou peut ouvrir droit, à une rente sur un contrat sans dossier, et le bilan ne le signale pas | `id_dossier=<clé>` | 1 |
| `unite_couverture_exclue` | une unité a disparu parce que son affiliation, son contrat ou sa version de garantie est exclu | `id_dossier=<clé>` | 3 |
| `membre_non_rattache` | un membre de la famille, non rattaché au sinistre, aurait changé le montant | `id_dossier=<clé>;id_membre=<membre>` | 5 |

## 1. #450 — une rente par contrat

- **Constat.** Pour un décès non instruit, un dossier `deces` ou un dossier de rente sur un contrat cache les autres contrats de l'assuré.
- **Règle.** Une unité par (sinistre, **version** de garantie), comme au double effet (M1459). Les versions viennent des dossiers `deces` du sinistre **et** des contrats qui couvrent l'assuré avec certitude à la survenance ; une version trouvée deux fois compte une fois.
- **Clé** : (`id_sinistre`, `id_garantie_souscrite`), par exemple `SI5|GS2` au lieu de `SI5|rente_conjoint`. Écartée : garder l'ancienne clé quand il n'y a qu'une version ; la clé dépendrait alors d'un autre contrat.
- **Dossier de rente existant.** Il n'écarte que son contrat et son collège, même clos ou exclu. **Change une règle testée depuis #439** : un dossier de rente sur un contrat exclu ne cache plus l'autre contrat.
- **Cumul [H].** Chaque contrat paie sa rente entière. Le dictionnaire n'a aucune colonne de non-cumul **[V]** ; une telle clause serait une colonne de `garanties_souscrites`, dans une version future. Sens prudent si une clause existe.
- **Même contrat, deux collèges** (D11c `conserver`). L'arrêt actuel `parametre_non_determine` est gardé : sur un contrat, un sinistre n'a qu'une rente par garantie, et l'unité sans dossier s'arrête si le sinistre a déjà, sur ce contrat, une unité ou un dossier de rente d'un autre collège. Sans cette garde, SI6 serait compté deux fois (+140 208,25 ; +128 587,44) **[P]**. Un dossier clos ou exclu compte : l'exclure ne lève pas l'arrêt ; le collège se corrige dans la base. Le double effet garde sa règle (B6b, § 5.6, `0.1.14`).
- **Décès instruit, second contrat sans dossier de rente.** Montant inchangé ; ligne `contrat_sans_dossier_rente` si la condition de famille est remplie pour cette version (`verdict_dossier_rente_non_ouvert(unites = )`), ou si elle ne se détermine pas (naissance, type de rente ou limite d'âge inconnus ; `0.1.2`), et si le même prédicat, lu par sinistre, ne la dit pas déjà remplie. Aucune ligne si elle n'est pas remplie. Un sinistre à un seul contrat, sans dossier, a donc sa ligne quand le bilan n'a pas pu juger la famille. Une ligne par version : deux collèges d'un même contrat en donnent deux, pour une seule rente. Limité aux sinistres `deces` retenus, non exclus, de survenance connue et de code admis. Le contrôle du bilan et D14 ne changent pas. *`0.1.6`* Aucune ligne si l'affiliation ou le contrat qui ouvrirait ce droit est exclu pour `engagement` (§ 3, limite 4).
- **Ce qui ne change pas** : dossiers sans rente (S2a), rentes non ouvertes (S1), condition d'instruction, D13.
- **D03d** : la population suit les unités, avant les exclusions, comme aujourd'hui. Une unité de nature ou de code refusés n'y entre pas : elle s'arrête avant de lire la situation de famille. Un sinistre non instruit qui a un dossier de rente sur un contrat et une unité sur un autre entre dans la population : D03d devient exigée. R4, conjoint seul au périmètre, SI3, DC3 sur CT1, aussi sur CT9 : D03d non déclarée, 1 776 015,16 → calcul refusé (`declaration_manquante`) ; déclarée, 1 994 386,95 **[V]** (code du rang 1).

| Cas | Conjoint, avant **[V]** | Après **[P]** | Éducation, avant **[V]** | Après **[P]** |
|---|---|---|---|---|
| SI6 sur CT1 et CT9, sans dossier `deces` | arrêt `parametre_non_determine` | 1 822 751,2464446408 | arrêt | 725 169,1930724075 |
| *idem*, dossier `deces` sur CT1 | 1 682 542,99 | 1 822 751,2464446408 | 596 581,75 | 725 169,1930724075 |
| *idem*, CT1 exclu (D02a) | 0 | 140 208,2537823684 | 0 | 128 587,4404097042 |
| *idem*, CT9 exclu | 1 682 542,99 | inchangé | 596 581,75 | inchangé |
| SI3 non instruit, DC3 sur CT1, aussi sur CT9 | 1 682 542,99 | 1 900 914,7791953619 | 749 365,74 | 902 149,7360549527 |
| *idem*, CT1 exclu | 0 | 218 371,7865330895 | 0 | 152 783,9916961247 |
| *idem*, DC3 clos sans suite, CT1 non exclu | 1 332 398,05 | 1 550 769,83 | 749 365,74 | 902 149,74 |
| SI3 instruit, DC3 sur CT1, aussi sur CT9 | 1 682 542,99 | inchangé, ligne `SI3\|GS2_CT9` | 596 581,75 | inchangé, aucune ligne |
| SI9 instruit, sans dossier, CT1 et CT9 | 1 682 542,99 | inchangé, aucune ligne (le bilan cite SI9) | 596 581,75 | inchangé |

- **Limites.** (1) Décès instruit : la rente du second contrat est signalée, non provisionnée ; non prudent. Ordre de grandeur pour SI3 : 350 144,94 €, valeur de DC3 à salaire et garantie égaux. Le traitement déclaré relève de #317. (2) Famille rattachée avant l'instruction : toujours non lue par ce poste (§ 8).

## 2. #453 — une valeur refusée n'efface plus un décès

- **Règle.** Celle du double effet (M1479). Une valeur refusée ou inconnue qui décide d'une unité est tenue pour admise : l'unité existe et arrête le poste. Elle n'est jamais écartée en silence.

| Valeur | Recherche de la version | Motif d'arrêt |
|---|---|---|
| nature refusée ou manquante | inchangée | celui du refus (`hors_domaine`, `manquant_obligatoire`) |
| survenance refusée ou manquante | sans condition de date | celui du refus (`D02c`, `manquant_obligatoire`) |
| survenance tenue pour inconnue (D02a `regle`) | sans condition de date | `parametre_non_determine` |
| code de garantie refusé | la version peut être l'une ou l'autre rente : **les deux garanties s'arrêtent** | `hors_domaine` |
| ***visé à part*** (§ 7, point 3) : date d'affiliation refusée ou manquante | l'affiliation couvre si la borne connue le permet | celui du refus |
| ***rang 2 bis*** (`0.1.4`) : date de fin, date d'effet ou collège de la garantie, refusés ou manquants | chaque valeur connue doit permettre la couverture ; *`0.1.5`* aucune recherche si une version est trouvée avec certitude pour ce contrat et ce collège | celui du refus |
| ***rang 2 bis*** : nature ou date du contrat individuel, refusées ou manquantes | chaque borne connue doit permettre la couverture | celui du refus ; date d'effet, rentes : `affiliation_non_determinee` jusqu'au rang 4 |
| ***rang 2 bis*** : date d'instruction refusée | inchangée ; le décès est tenu pour non instruit | celui du refus |
| ***rang 2 bis*** (`0.1.5`) : collège de la garantie du dossier `deces`, manquant | sur le contrat seul, sauf si une version de ce contrat est déjà trouvée avec certitude pour ce sinistre | rentes : `affiliation_non_determinee` ; double effet : celui du refus |

- **Effet** : SI5 était perdu sans arrêt, de 1 682 542,99 à 1 363 511,60 (conjoint) et de 596 581,75 à 358 950,21 (éducation), dans les cas des trois premières lignes **[V]** ; code refusé : la garantie visée seule. Après : arrêt des deux garanties **[P]**.
- **Instruction absente, D13 (complète le plan).** Le prototype de l'étape 0a perd encore SI7 si sa nature ou sa survenance est refusée : D13 ne détecte pas ce sinistre, son hypothèse n'est donc pas posée, et le poste vaut 1 387 250,41 et 457 342,01 au lieu de s'arrêter **[V]**. Règle : une telle unité arrête le poste, sauf si D13 est déclaré `signalement` **au plan**, pour le poste ou `tous` : elle est alors hors du poste, sans arrêt. Mesuré **[V]** sous D13 = 1, `signalement`, non déclaré, et déclaré pour un autre poste (valeur ou `signalement`). Non déclaré : nature refusée, arrêt ; survenance refusée, calcul refusé, le bilan exigeant D13. `signalement` pour un autre poste seulement : arrêt, comme au double effet, alors que sans valeur refusée SI7 reste hors du poste ; aucun total mesuré n'en dépend, les tardifs l'arrêtant. Le total est déjà arrêté dans ces cas par les tardifs, qui lisent le dossier `deces`.
- **Dates d'affiliation (complète le plan ; touche le double effet).** AF5 sans `date_debut`, ou de `date_fin` refusée, fait perdre SI5 de la même façon, mêmes montants **[V]**. Le double effet a le même défaut : E1, SN19 sans dossier `deces`, `date_debut` d'AF19 manquante, total de 677 969,64 à 669 677,13 sans arrêt **[V]**. La recherche des versions est commune : la corriger arrête les deux **[P]**. Elle étend la règle visée de B6b, § 1.2. *`0.1.3`* Une borne connue qui exclut la survenance l'emporte : aucune unité. Deux contrats, une seule date manquante : rentes, arrêt (SI6, 1 682 542,99 et 596 581,75 auparavant) ; double effet, déjà arrêté. Décès **instruit** : aucun arrêt ; ligne `contrat_sans_dossier_rente` (§ 1), le bilan ne jugeant plus la couverture (SI9, AF9 sans date). D13 ou D14 `signalement` : l'unité du double effet est comptée, non arrêtée (E2, SN18). L'arrêt passe avant la demande de D03d et de D14 **[V]**.
- **Dossier `deces` sur une garantie de code refusé.** Aujourd'hui, GS1 de code refusé fait tomber **tout le calcul** sur une erreur interne (« dossier de code de garantie refusé non arrêté ») **[V]**. Règle : arrêt des deux postes sous le motif du refus. Fait dans les deux cas **[V]**. Même code, même arrêt (`hors_domaine`) pour la rente d'invalidité à constituer (I4, I5, I7), où l'erreur interne arrêtait tout le calcul.
- **Invalidité absolue et définitive (double effet ; `0.1.2`).** Sans dossier `deces`, elle fait une unité quand la borne connue de l'affiliation le permet, et arrête le poste sous le motif du refus, quel que soit l'effet déclaré. Couverte par cette seule affiliation, elle n'exige pas l'entrée `iad` du plan (précédent : B6b, § 5.2, `0.1.23`). E1, SN19 en invalidité : 669 677,13 → arrêt (672 994,13 à dates connues, `ouvre`, p = 0,4) **[V, P]**. Sous `n_ouvre_pas`, arrêt de trop, jamais un montant faux. Deux contrats dont un seul a une date refusée : arrêt si l'effet est déclaré ; entrée absente : `plan_incomplet`, l'autre contrat couvrant avec certitude **[V]**. Invalidité instruite sans droit : 673 493,17, sans arrêt ni entrée exigée, valeur commune aux deux effets **[V]**.
- **Version douteuse d'un contrat déjà couvert (*`0.1.5`*).** Une version de date ou de collège refusé est écartée si une version du même contrat et du même collège couvre la survenance avec certitude. Deux versions qui se chevauchent arrêtent toute la table (`chevauchement`) **[V]** : aucune valeur admissible ne rendrait donc la version douteuse applicable. Le test précède les exclusions. SI5 sur CT9, ancienne version de date de fin refusée, ou second collège manquant : 1 682 542,99 et 596 581,75, inchangés ; double effet, SN19 sur CE8 : 677 969,64 (E1) et 706 562,64 (E2), inchangés **[V]**. La version qui couvre doit avoir un code, un collège et des dates admis. Une ancienne version de fin saisie au 31/12/9999, valeur refusée (`hors_domaine`), est écartée de même : SI5 et SN19, arrêt → les mêmes montants ; seule, elle arrête toujours le poste **[V]**. Écartée : arrêter le poste ; un total juste serait perdu, et un décès instruit aurait deux lignes `contrat_sans_dossier_rente` pour un contrat. Limite : si la base porte deux erreurs (avenant au collège manquant et ancienne version non close), le montant suit l'ancienne version ; le bilan cite la ligne refusée.
- **Dossier `deces` sur une garantie de collège manquant (*`0.1.5`*).** Seule couverture du décès, il le perdait au poste sans arrêt : rentes, SI5, 1 363 511,60 et 358 950,21 ; double effet, SN19, capital forfaitaire, `dossiers_a_ouvrir` de 5 148,15 à 4 191,20 (E1) et de 1 080,81 à 0 (E2) **[V]**. Le total était déjà arrêté par les tardifs. Après : poste arrêté **[V]**. Aux rentes, l'arrêt est certain : une unité trouvée par le seul dossier n'a pas d'affiliation qui la couvre.
- **Invalidité absolue et définitive** : la règle de la `0.1.2` vaut pour les sept colonnes. Couverte par une seule valeur refusée, elle n'exige pas l'entrée `iad` **[V]**.
- **Cas sans arrêt** : sinistre instruit (SI9 `zzz` : 1 682 542,99) ; sinistre sans affiliation (SI5 `zzz`, D11a `conserver` : 1 363 511,60) ; D13 sous `signalement` **[P]**.
- **Limites.** (1) Un arrêt de travail de nature refusée, non instruit, d'un assuré couvert arrête les deux postes **[P]** : un arrêt de trop, jamais un montant faux. (2) Affiliation aux dates tenues pour inconnues par D02a : SI5 est écarté, mais D11a le détecte et exige une déclaration **[V]** ; *`0.1.5`* une fois D11a déclaré `conserver`, SI5 reste perdu sans arrêt, 1 363 511,60 et 358 950,21 **[V]**. (3) SI9 de nature refusée n'est plus cité par `dossier_rente_non_ouvert` ; le refus, lui, le cite **[V]**. (4) *`0.1.3`* Perdent encore un décès sans arrêt, rentes et double effet, si la valeur est refusée : `garanties_souscrites.date_fin` ; `garanties_souscrites.college` manquant ; `contrats.nature_contrat` et `date_terme` (contrat individuel). À un arrêté égal à l'extraction s'ajoutent `contrats.date_fin` (contrat individuel), `garanties_souscrites.date_effet` (double effet non mesuré) et `sinistres.date_instruction` **[V]**. Mêmes montants que SI5 et SN19 ci-dessus. *`0.1.5`* Corrigées au rang 2 bis, double effet compris ; aucun des 26 couples ne change **[V]**. `contrats.date_effet` manquante sous D03i `conserver` reste perdue jusqu'au rang 4 (§ 4). (5) *`0.1.5`* **Arrêts de trop, date d'instruction refusée** à un arrêté égal à l'extraction : un décès réellement instruit est tenu pour non instruit. SI9 et SI3 arrêtent les deux rentes, SI2 le conjoint, SI1 et SI4 l'éducation ; double effet, SN18 sous E2 (706 562,64 → arrêt ; D14 `signalement` ne s'applique plus) et SN20 **[V]**. Écarté : tenir le décès pour instruit dès qu'une date est saisie ; SI5 serait perdu (1 202 163,53 et 474 447,10). (6) *`0.1.5`* **Date de fin d'une garantie tenue pour inconnue par D02a `regle`** : le décès est encore perdu, total compris ; le bilan ne cite que D02a sur la version. SI5 : 1 363 511,60 et 358 950,21 ; SN19 : 669 677,13 (E1) et 697 201,81 (E2) **[V]**. Hors du rang 2 bis : ni refus ni valeur manquante. Contrat individuel dont le terme ou la fin est tenu pour inconnu de même : D11a détecte le sinistre et exige une déclaration ; une fois déclaré `conserver`, le décès est perdu sans arrêt, mêmes montants **[V]**. (7) *`0.1.5`* **Arrêt de trop, garantie du dossier `deces` de collège manquant** : si l'affiliation couvre à un collège sans version de la rente, et que le contrat en a une à un autre collège, le poste s'arrête (SI5 : 1 363 511,60 et 358 950,21 → arrêt ; double effet, `dossiers_a_ouvrir`, E1 : 4 191,20 → arrêt) ; le total était déjà arrêté par les tardifs **[V]**. Écarté : prendre le collège de l'affiliation, qui imputerait une valeur refusée. (8) *`0.1.5`* **Code de garantie refusé à côté d'une version lisible** de même contrat et de même collège : refusé seul, il arrête les deux rentes, arrêt de trop (règle du code refusé, inchangée) ; si la date ou le collège est refusé aussi, la version est écartée et le montant est juste (1 682 542,99 et 596 581,75). Double effet : arrêt quand le code est refusé, seul ou avec la date de fin **[V]**.

## 3. #454 — une affiliation exclue ne couvre plus

- **Règle.** Celle du double effet (M1481). Une affiliation exclue pour `engagement` ne couvre pas. Une autre affiliation, non exclue, couvre. La voie du dossier `deces` ne lit pas l'affiliation : inchangée.
- **Lecture de la perte.** `donnees$exclusions` ne donne que des nombres (« D03c, `engagement`, 1 ligne, 0 dossier ») **[V]** : le sinistre écarté ne s'y lit pas. D'où la ligne `unite_couverture_exclue` : unités trouvées sans tenir compte des exclusions, moins celles du poste. Elle vaut pour une affiliation **et** pour un contrat exclus, cas de #439 compris. Un sinistre lui-même exclu n'en a pas. *`0.1.5`* Elle vaut aussi pour une version elle-même exclue (`garanties_souscrites.date_effet` manquante, D03i `exclure` : SI5, 1 202 163,53 et 474 447,10 au 31/01/2026, sans ligne avant le rang 3 **[V]**).
- *`0.1.6`* **Unité** : toute ligne du poste, dossier de rente compris. CT1 exclu dans R4 : DC1, DC3, DC4, `SI5|GS2`, `SI6|GS2`, `SI7|GS2` ; DE2, `SI5|GS3`, `SI6|GS3`, `SI7|GS3` **[V]**. Une unité que D13 `signalement` aurait mise hors du poste n'a pas de ligne. **Une ligne n'est pas une rente** : deux collèges d'un même contrat donnent une ligne par collège exclu, même quand l'autre collège paie la rente ; une version de code refusé est citée par les deux garanties.
- *`0.1.6`* **Valeur refusée sur l'unité perdue** (nature, survenance, instruction, version) : le poste ne s'arrête plus. Le total n'en dépend pas, puisqu'aucune couverture non exclue n'existe ; le bilan cite toujours le refus. Si une autre couverture, non exclue, est possible, le poste reste arrêté (SI5 sur CT1 exclu et CT9, nature refusée : `hors_domaine`) **[V]**.
- **Statut** : inchangé ; l'exclusion est déclarée par l'utilisateur.

| Cas (salaire manquant, D03c `exclure`) | Avant, deux garanties **[V]** | Conjoint, après **[V]** | Éducation, après **[V]** |
|---|---|---|---|
| SI5, CT1 seul | arrêt `affiliation_non_determinee` | 1 363 511,5951482230, ligne `SI5\|GS2` | 358 950,2125850335, ligne `SI5\|GS3` |
| SI5, CT1 (exclue) et CT9 | arrêt `parametre_non_determine` ; `affiliation_non_determinee` après le rang 1 | 1 682 542,9926622724, ligne `SI5\|GS2` | 596 581,7526627033, ligne `SI5\|GS3` |
| SI7, dossier `deces` sur CT1 | arrêt `affiliation_non_determinee` | inchangé | inchangé |
| *`0.1.6`* SI6, CT1 seul | arrêt `affiliation_non_determinee` | 1 542 334,7388799040, ligne `SI6\|GS2` **[V, C]** | 467 994,3122529991, ligne `SI6\|GS3` **[V, C]** |
| *`0.1.6`* SI6, deux collèges de CT1, le second exclu (D03c ; D11c `conserver`) | arrêt `parametre_non_determine` | 1 682 542,9926622724, ligne `SI6\|GS2_C` **[V]** | 596 581,7526627033, ligne `SI6\|GS3_C` **[V]** |
| *`0.1.6`* SI6, deux collèges de CT1, D11c `exclure` : les deux affiliations exclues | arrêt `parametre_non_determine` | 1 542 334,7388799040, lignes `SI6\|GS2` et `SI6\|GS2_C` **[V]** | 467 994,3122529991, lignes `SI6\|GS3` et `SI6\|GS3_C` **[V]** |
| *`0.1.6`* SI7, affiliation à CT9 exclue | arrêt `affiliation_non_determinee` | 1 682 542,9926622724, ligne `SI7\|GS2_CT9` **[V]** | 596 581,7526627033, ligne `SI7\|GS3_CT9` **[V]** |

*`0.1.3`* Jusqu'au rang 3, une affiliation exclue dont une date est refusée arrête le poste : SI5, 1 363 511,60 → arrêt ; aussi sur CT9, 1 682 542,99 → arrêt. Le rang 3 rétablit ces totaux, avec la ligne `unite_couverture_exclue` **[V]**. *`0.1.6`* SI7, affiliation à CT9 exclue, D13 déclaré pour un autre poste seulement : l'arrêt devient un refus `declaration_manquante`, le même que sans exclusion ; l'unité de CT1 dépend de D13 **[V]**.

- **Limites.** (1) Premier cas : total sans SI5, soit 319 031,40 et 237 631,54 de moins ; non prudent, déclaré, lisible. (2) Le double effet n'a pas cette ligne (B6b, § 12) : inchangé. *`0.1.6`* (3) **D03i `exclure` à un arrêté antérieur à l'extraction** : le contrat ou la version sans date d'effet est hors de la vue, et ses unités sont perdues **sans ligne**. Au 31/12/2025, CT9 sans date : total 1 363 511,60 ; 522 205,29. CT1 sans date : total 0 ; 0, au lieu de 1 682 542,99 ; 759 836,83 **[V]**. Le bilan cite le contrat ou la version, jamais le décès. Antérieur au rang 3 ; à corriger au rang 4 (§ 4). (4) Décès **instruit**, second contrat d'affiliation exclue : montant inchangé, aucune ligne, comme pour un second contrat exclu ; le droit possible n'est plus signalé (SI3 sur CT9 : 350 144,94 € à salaire et garantie égaux) **[V]**. (5) Contrat exclu, rente dont l'état à l'arrêté n'est pas déterminé : aucune ligne, elle peut être en service ; aucun plan complet trouvé qui atteigne ce cas. (6) **Dates inversées, D02a `exclure`** : l'élément ne couvre pas, à cause de ses dates et non de l'exclusion ; aucune ligne. Affiliation ou contrat individuel : D11a cite le décès. Version de garantie : SI5 n'est cité nulle part, 1 363 511,60 ; 358 950,21 **[V]**. Même cause que le § 2, limite 6 ; #338. (7) La ligne ne porte que sur ce poste : les rentes en service d'un contrat exclu sortent sans ligne. (8) Ligne de trop, montant juste : décès réellement instruit, d'affiliation exclue et de date d'instruction refusée (SI9) **[V]**.

## 4. #456 — contrat sans date d'effet

- **Règle.** `contrats.date_effet` et `contrats.id_assure` sont déclarées pour `rentes_a_constituer`, aux deux garanties : elles sont déjà lues par la recherche de couverture. Le poste s'arrête donc sous le motif du refus.
- **Portée** : arrêt large (M1509). Un seul contrat sans date d'effet arrête le poste, même sans sinistre, comme au double effet et comme aux arrêtés antérieurs à l'extraction. D03i `exclure` rend le calcul possible.
- **Tardifs** : aucune ligne ajoutée. Le coût moyen des rentes ne lit pas ces deux colonnes **[V]**. Le test d'égalité des lectures retire donc cinq colonnes au lieu de trois (les trois d'`assures` et ces deux-là).

| Arrêté 31/01/2026, égal à l'extraction | Conjoint ; éducation, avant **[V]** | Après **[P]** |
|---|---|---|
| SI5 sur contrat individuel, date manquante, D03i `conserver` | 1 202 163,53 ; 474 447,10 (référence 1 518 418,27 ; 709 981,52) | arrêt `D03i` |
| *idem*, D03i `exclure` | 1 202 163,53 ; 474 447,10 | inchangé, arrêt non requis |
| *idem*, date de 1700 | arrêt `affiliation_non_determinee` | arrêt `D02c` |
| *idem*, date connue | arrêt `affiliation_non_determinee` (#397) | inchangé |
| contrat collectif CT8 sans date ni affilié, D03i `conserver` | 1 518 418,27 ; 709 981,52 | arrêt `D03i` |
| *idem*, garantie `deces` seule | 1 518 418,27 ; 709 981,52 | arrêt `D03i` |

- *`0.1.7`* **D03i `exclure`, tout arrêté** (élargissement décidé par le mainteneur, 02/01/2027) : chaque unité perdue par un contrat **ou une version** sans date d'effet a sa ligne `unite_couverture_exclue`, dossiers de rente compris ; montants inchangés. Critères, au 31/12/2025 : CT9 sans date, `SI5|GS2_CT9` et `SI5|GS3_CT9` ; CT1 sans date, les dix lignes du cas « CT1 exclu » (§ 3), DC1, DC3, DC4 et DE2 compris ; version finie en 2020, aucune ligne ; 26 couples inchangés. Cause : à un arrêté antérieur à l'extraction, la ligne exclue est hors de la vue ; un prototype d'`actuary-approfondi` nomme les décès sans dossier, mais omet encore DC1, DC3 et DC4 (*rapporté*).

## 5. #460 — membre de la famille non rattaché au sinistre

- **Constat.** Le calcul ne lit que les membres dont `id_sinistre` est celui du décès. Un membre sans numéro est admis par le dictionnaire (« connu hors instruction »). Il compte 0 sans signal, au statut `exact`. Le cas naît aussi d'une **correction** : la dernière ligne saisie d'un membre remplace la précédente ; si elle a perdu le numéro, le membre disparaît (DC3 : 350 144,94 → 363 952,98) **[V]**.

**Trois options comparées**

| Cas | Signaler (montant actuel) **[V]** | Compter **[C]** | Arrêter |
|---|---|---|---|
| DOR5B (C1), instruit, famille sans numéro | 62 985,2160 | 86 604,6720 | poste arrêté |
| *idem*, conjoint seul sans numéro | 70 858,3680 | 86 604,6720 | poste arrêté |
| DOR5B, non instruit | 81 880,7808 | 86 604,6720 | poste arrêté |
| DE2, second enfant sans numéro | 91 123,0250 | 193 191,6153 | poste arrêté |
| DC3, conjoint sans numéro | 363 952,9776 | 350 144,9446 | poste arrêté |
| DOR5B, famille enregistrée deux fois, dont une sans numéro | **86 604,6720 (juste)** | 94 477,8240 | poste arrêté |
| DE2, enfant enregistré deux fois | **91 123,0250 (juste)** | 182 246,0500 | poste arrêté |
| DC3, conjoint enregistré deux fois | **350 144,9446 (juste)** | 700 289,8892 | poste arrêté |
| 26 couples de référence | inchangés | inchangés (aucun membre en cause **[V]**) | inchangés |

- **Recommandé : signaler [H].** Le numéro manquant est une donnée normale, non un défaut. Le lien n'est pas daté : un conjoint connu avant un divorce resterait compté. L'instruction, elle, constate la famille. Compter doublerait la rente d'une personne enregistrée deux fois. Arrêter bloquerait le poste pour toute base qui tient la famille hors sinistre. **Le montant reste non prudent quand le numéro manque par erreur** ; la ligne nomme le membre, et le remède est de le rattacher dans la base. Un traitement déclaré (compter ou non, au plan) demanderait une version du dictionnaire : avec #304 et #317.
- **Membre visé** : ligne de `famille` de l'assuré, valable dans la vue, non exclue pour `engagement`, sans `id_sinistre` **ou d'un autre sinistre**. La règle `enfant_non_rattache` du double effet sélectionne déjà ainsi : **une seule écriture de cette sélection**. Ensuite, le critère est celui du calcul : le membre aurait été lu, et aurait compté, s'il était rattaché.

| Lecture | Ligne `membre_non_rattache` si | Aucune ligne |
|---|---|---|
| capital décès à reconstituer, **avant et après l'instruction** | conjoint vivant après la survenance, de lien admis, majoration non nulle, aucun conjoint admis rattaché ; enfant vivant, sous la limite de la majoration ou d'âge inconnu | capital forfaitaire ou fixé ; enfant trop âgé ; décès antérieur |
| dossier de rente sans rente ni bénéficiaire de la garantie | conjoint de lien visé, ou enfant sous sa limite à la survenance (règle de D14 ; âge ou limite inconnus : ligne) ; vivant à la survenance | bénéficiaire désigné : la famille n'est pas lue |
| décès instruit, contrat sans dossier de rente | le même, si l'unité n'est pas déjà signalée (bilan, ou § 1) ; couvre la perte du signalement `dossier_rente_non_ouvert` | — |
| décès non instruit, rentes | — | la famille, même rattachée, n'est pas lue (§ 8) |

- « Vivant » garde la lecture de chaque calcul (stricte au capital décès, large aux rentes : #319).
- **Statut.** Un dossier valorisé qui porte cette ligne passe d'`exact` à `jugement_expert` : tenir la liste pour close est un jugement d'expert, comme en B6r, § 2. Aucun code dans `hypotheses_defaut`, aucun montant.
- **Coût moyen des tardifs du capital décès.** Montant inchangé : il suit le capital du dossier. C1, appel direct, DOR5B instruit sans numéro : 95 060,2481 → 90 460,5587 **[V]**, soit 93 000 → 88 500 en capital moyen **[C]**. Même passage à `jugement_expert` (*non prototypé*). Aucune ligne : celle du dossier ouvert la porte. Limite : un dossier clos sans montant, relu par ce seul coût, n'a pas de ligne.
- **Double effet** : lignes, statut et montants inchangés.
- **Frontière avec #304.** #304 : un membre **désigné** par un dossier de rente, mais rattaché à un autre sinistre ; il est compté, le lien est douteux. #460 : un membre que **rien** ne désigne ; il n'est pas compté.

**Lignes attendues [P]** : DOR5B : MER5B1 et MER5B2, non MER5B3 (27 ans à la survenance, limite 26) ; DE2 : ME2B, aucune s'il a 30 ans ou s'il est mort en 2020 ; ME2B aussi quand il est rattaché à un arrêt de travail antérieur ; DC3 : ME3, aucune s'il est concubin (non visé) ; SI3 instruit sans DC3, ME3 sans numéro : `SI3|GS2` et ME3 ; DOR5B enregistré deux fois : MER5B2Z seul (un conjoint est déjà compté).

**Contre-calcul du capital [C]** : 30 000 × (2 + 0,5 c + 0,25 e) × 1,0497536, où 1,0497536 = (1 + 3 % × 183/366) × 1,024 × 1,01 (revalorisation de 2024 et 2025, frais).

## 6. Effets, tests à reprendre

**26 couples [P]** (prototype des cinq règles, dates d'affiliation comprises, tolérance 1e-10, champs de `resultat.txt`) : 24 identiques. R4 et R5 ne diffèrent que par la clé de six unités ; clés renommées, tout est égal. **Aucun total, statut ni indicateur ne change.** E1 et E2 identiques. Une régénération, au rang 1r.

**Arrêts du plan (P4)** : aucun n'est atteint.

**Tests existants dont l'attendu change [P]** (vingt fichiers unitaires lancés, sans l'extension aux dates d'affiliation) :

| Fichier | Échecs | Cause |
|---|---|---|
| `base_construite_rentes.R` | 13 | neuf par la clé ; quatre du bloc #439 : deux versions ne s'arrêtent plus ; décompte des versions ; dossier de rente sur un contrat exclu (`SI1\|GS2_CT9` existe) ; indicateurs, par la ligne du § 3 |
| `garanties.R` | 4 | décomptes de `lectures.csv` ; égalité avec les tardifs (§ 4) |
| `engagement.R` | 1 | liste fermée des appelants de `.voie_capital()` : tient à la forme du prototype |

**Tests à écrire** : les tableaux des § 1 à § 5, deux garanties chacun ; absence des trois lignes dans les 26 couples ; unités nouvelles contre le second chemin du test de #316, étendu à SI3.

**Ordre des commits** : celui du plan. Le code de garantie refusé change au rang 1 ; la ligne `unite_couverture_exclue` vient au rang 3.

**À annoter** : ADR 0010, points 6 et 14 ; ADR 0014, point 27 ; spécification de B4b, § 1.2, § 4.2 et § 4.8 ; spécification de B6b, § 1.1 (« les rentes gardent leur clé ») et § 1.2 (point 3 visé).

## 7. Points visés le 1er janvier 2027

1. **#450** : une rente par contrat, même si un dossier de rente existe sur un autre contrat, exclu ou non ; décès instruit : signalé, non provisionné (§ 1).
2. **#453** : arrêt du poste quand la nature, la survenance ou le code est refusé, D13 et code du dossier `deces` compris (§ 2).
3. **#453, extension** : même arrêt pour une date d'affiliation refusée, **double effet compris** (§ 2). Écartée : une issue à part.
4. **#454** : total sans le sinistre dont la seule affiliation est exclue, avec une ligne qui le nomme (§ 3).
5. **#460** : signaler sans changer le montant, et statut `jugement_expert` (§ 5).

## 8. Limites et points non vérifiés

- Prototype : mesure des règles, non une implémentation. Non prototypé : statut du coût moyen ; batterie complète non lancée.
- **Hors périmètre, #462** : avant l'instruction, les rentes ne lisent pas une famille pourtant rattachée, à la différence du capital décès (#447) et du double effet. SI6 avec conjoint et enfant rattachés : 140 208,25, comme sans famille, alors que le poids 1 donnerait 233 680,42 **[V, C]**.
- #451 (collision de clés) reste ouverte ; sa limite est à réécrire avec la clé nouvelle.
- Aucun jeu du dépôt ne porte ces défauts : aucune portée statistique.
- Pratique de place sur le cumul des rentes de plusieurs contrats : aucune source recherchée ; jugement d'expert.
- Scripts hors dépôt (contre-calcul, cas, prototype), à verser dans `tests/contre_verification/b4bs/` si la session le retient.

## 9. Révisions

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 01/01/2027 | première version, proposée au visa 0d |
| `0.1.1` | 01/01/2027 | visa du mainteneur, cinq points ; #462 créée ; aucune règle modifiée |
| `0.1.2` | 01/01/2027 | validation de fond du rang 1 (`actuary-approfondi`) : famille inconnue signalée (§ 1, mise en accord avec le § 5) ; conséquence sur D03d ; dossier clos ou exclu d'un autre collège ; invalidité au § 2 ; aucun montant visé modifié |
| `0.1.3` | 01/01/2027 | validation de fond du rang 2 (`actuary-approfondi`) : § 2 (D13, dates d'affiliation, code refusé, invalidité, limite 4), § 3 (arrêts temporaires), § 8 ; aucune règle ni montant visé modifié |
| `0.1.4` | 01/01/2027 | décision du mainteneur : la règle du § 2 étendue à sept autres colonnes, rentes et double effet, rang 2 bis ; totaux à viser sur le code final |
| `0.1.5` | 01/01/2027 | validation de fond du rang 2 bis (`actuary-approfondi`) : § 2 (version douteuse d'un contrat déjà couvert, collège du dossier `deces`, invalidité, limites 2 et 4 à 8), § 3 (version exclue) ; précisions de la règle visée, totaux à viser sur le code final |
| `0.1.6` | 02/01/2027 | validation de fond du rang 3 (`actuary-approfondi`) : § 1 et § 3 (sens de la ligne, valeur refusée sur une unité perdue, deux collèges, D13, limites 3 à 8) ; aucune règle modifiée, totaux à viser sur le code final |
| `0.1.7` | 02/01/2027 | § 4 : ligne `unite_couverture_exclue` due sous D03i `exclure` à tout arrêté, versions comprises (décision du mainteneur, texte d'`actuary-approfondi`) |
