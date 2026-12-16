> *Rédigé par l'agent regulatory (IA), le 10 décembre 2026 (branche `claude/arret-de-travail`, PR #337). Réponse aux points R-AT1 à R-AT5 du recensement de l'arrêt de travail (`docs/specifications/recensement-methodes-v1-arret-travail.md`, § 16). Statut : **complet**, avec les réserves de version indiquées.* Texte versé par la session tel que rendu, sans les chemins du répertoire temporaire de l'agent. Aucune valeur de loi n'est recopiée (M1181) ; les tableaux ont été lus sur le rendu graphique (`pdftoppm`, 110 puis 220 dpi), jamais par extraction de texte.

> *Erratum du 16 décembre 2026 (#378, M1255, M1256, M1276 ; rédigé par l'agent regulatory (IA))* : la lecture R-AT2 a été faite sur le recueil ANC 2025, qui est une consolidation, sans le texte modificatif. Le texte en vigueur de l'article 600-2 est l'**article 61 du règlement ANC n° 2016-12** du 12 décembre 2016 (« L'article 600-2 est ainsi rédigé : »), homologué par l'arrêté du 26 décembre 2016 (NOR ECFT1637076A), JORF n° 0301 du 28/12/2016, texte n° 31, en vigueur le 29/12/2016 (*vérifié* par renvoi au registre de `docu_actu`, M1255 ; ADR 0009, annotation complémentaire du 13/12/2026). Le recueil reproduit cette table (*rapporté* : « identique à l'octet », #378, issuecomment-7679508739). Les constats de forme de R-AT2 **restent exacts pour le texte en vigueur** et sont des propriétés de ce texte, non de la consolidation : deux blocs, « 30 ans ou moins » au seul premier bloc, lignes 20 à 41 au second, raccord, borne 62, ligne 61 réduite à l'année 0, ligne « 20 » en tête du second bloc. L'annexe 1.1 de l'arrêté du 24 décembre 2010 (JO n° 302 du 30/12/2010, texte 55, lue au fac-similé le 13/12/2026, #378) et le rectificatif du JO n° 2 du 3/1/2016, texte 39, sont l'histoire du texte (M1256). L'intitulé et la phrase sur l'axe des lignes ne figurent pas dans l'art. 61 : ils se citent dans la version du 3/1/2016 ou dans le recueil, cité comme consolidation (M1255). Le millésime de 600-2 est établi. Les irrégularités (i) et (ii) sont tranchées au visa 0d de B5b : hors domaine (M1258, QB5b-4 et QB5b-5 ; aucun point hors des axes pour `anc_600_2`, M1264). Corrections marquées aux lignes concernées ; texte d'origine non réécrit.

# Sources lues le 10/12/2026

- **Recueil ANC « Secteur de l'assurance »**, version en vigueur au 1er janvier 2025 (consolidation), retéléchargé depuis `https://www.anc.gouv.fr/files/anc/files/1_Normes_fran%C3%A7aises/recueil/Assurance-Recueil-2025.pdf`, SHA-256 `0d7fb3c86e6293e57c4141bf859f926056ba6617bed4794830c83839e9319766` (identique aux lectures précédentes). Pages du PDF lues : 154 à 167 (tableaux), 25 et 26 (art. 143-12).
- **DILA, base LEGI** (Légifrance répond 403) : archive globale du 08/11/2026, extraction complète, SHA-256 de l'archive `90c9dc4a…` ; incréments du 08/11 au 09/12/2026 parcourus : aucune version nouvelle des articles cités.
- **DILA, base CASS** : `JURITEXT000048104711` (déjà versé en 0r).
- **CELLAR** (EUR-Lex répond 202 sans contenu), en français : règlement délégué (UE) 2015/35, texte d'origine (JO L 12 du 17.1.2015, SHA-256 `3ee43535…`) et consolidations `02015R0035-20241114` (SHA `111bbd6d…`) et `02015R0035-20270130` (SHA `09ed8907…`) ; règlement délégué (UE) 2017/669 (JO L 97 du 8.4.2017, p. 3, SHA `8bb48872…`).

## R-AT1 — Le terme de 36 mois (600-3 et 600-4)

**Statut : établi pour la structure ; le sens du mois 35 relève de l'interprétation.**

**Art. 600-3** (PDF p. 162 et 163, mois 19 à 36) : la colonne du mois 36 est **remplie et non nulle pour toutes les lignes**, de « 23 ans ou moins » à 66 : **l(x, 36) > 0 pour tout x**. Pour chaque ligne, la baisse entre les mois 35 et 36 est nettement plus forte que les baisses mensuelles qui la précèdent : la sortie se concentre sur le dernier mois.

**Art. 600-4** (PDF p. 166 et 167, mois 18 à 35) : la colonne du mois 35 est remplie pour toutes les lignes, de « 20 ans ou moins » à 61, et nettement plus forte que les mois 18 à 34 : **le flux de passage se concentre au mois 35**. Sur huit lignes contrôlées (« 20 ans ou moins », 23, 30, 40, 50, 55, 60, 61), f(x, 35) est du même ordre que l(x, 35) − l(x, 36), mais **strictement inférieur** : une partie de la sortie du dernier mois n'est pas comptée comme passage, et l(x, 36) reste positif. 600-3 couvre les âges 62 à 66 ; 600-4 n'a pas de ligne pour ces âges.

**Textes** : l'en-tête de 600-3 ne décrit que les axes ; celui de 600-4 dit « le nombre d'incapables reconnus invalides par la sécurité sociale au cours d'un mois fixé, ce nombre étant rapporté à un effectif originel de 10 000 » ; l'art. 143-12 ne fixe aucun terme ; « 36 mois », « trente-six » et « trois ans » sont absents de la partie rédigée du recueil (p. 1 à 153). **Aucun article ne parle d'un terme de 36 mois, d'une reconnaissance au terme, ni du sort des personnes encore présentes à 36 mois.**

**Interprétation** (choix du mainteneur après `actuary`) : lire le mois 35 de 600-4 comme la reconnaissance au terme est cohérent avec la forme du tableau, mais le texte ne le dit pas. La masse résiduelle l(x, 36) n'a aucun sort prescrit : hypothèse déclarée du plan (recensement, § 4.3, pour B5b).

**Contexte sécurité sociale** (pour `actuary`, sans valeur proposée) : CSS R323-1, version en vigueur depuis le 19/09/2026 (décret n° 2026-866 du 16 septembre 2026, art. 1), `LEGIARTI000054856818`, SHA `c76d572b…` : durée maximale de service de « trois ans » si la participation de l'assuré est limitée ou supprimée en application des 3° et 4° de L160-14, « un an » sinon, pour les affections de L324-1 ; pour les autres affections, maximum de « 360 » indemnités journalières par période de trois ans. Le rapprochement avec les 36 mois de 600-3 est une interprétation ; les tables sont antérieures au décret de 2026, non lu au JO.

## R-AT2 — Jonction des deux blocs de 600-2

**Statut : établi** (PDF p. 154 à 157 ; second bloc relu à 220 dpi). *(erratum du 16/12/2026, #378 : lu sur le recueil, consolidation ; texte en vigueur : art. 61 du règlement ANC 2016-12, M1255, dont le recueil reproduit la table : voir l'en-tête)*

- **Axe des lignes** : l'article n'a qu'une phrase pour tout le tableau (« l'âge de l'assuré à l'entrée en invalidité ») ; dans le second bloc, les lignes 20 à 41 sont aussi des **âges à l'entrée** et prolongent les lignes de même âge du premier bloc. *(erratum du 16/12/2026, #378 : lire « phrase du recueil, consolidation, ou de la version du 3/1/2016 ; absente de l'art. 61 de 2016-12 (M1255) » au lieu de « l'article n'a qu'une phrase pour tout le tableau »)*
- **Raccord** : les lignes 31 à 41 du second bloc prolongent celles du premier (cellule de l'année 21 inférieure à celle de l'année 20 : décroissance respectée). La ligne « 30 ans ou moins » du premier bloc devient onze lignes (20 à 30) dans le second, avec une **valeur commune** dans toute cellule d'âge atteint au plus 60 (année 21 comprise) ; les **deux cellules d'âge atteint 61 et 62 sont propres à chaque ligne**. La cellule commune de l'année 21 est inférieure à celle de l'année 20 de « 30 ans ou moins » : raccord univoque. Les lignes 42 à 61 n'ont pas de ligne dans le second bloc (dernière cellule avant l'année 21). *(constat inchangé pour le texte en vigueur, art. 61 de 2016-12, par l'identité rapportée du recueil : voir l'en-tête)*
- **Borne** : la dernière cellule remplie vérifie **y + n = 62 exactement**, dans les deux blocs (ligne 42 jusqu'à l'année 20 ; ligne 60 jusqu'à 2 ; ligne 20 jusqu'à 42 ; ligne 41 à l'année 21) ; cellules d'âge atteint supérieur à 62 vides. *(constat inchangé pour le texte en vigueur : chaque ligne finit à 62, sauf la ligne 61, spécification de B5b, § 2.1)*
- **Irrégularités** : (i) la **ligne 61 ne porte que l'année 0**, alors que la règle donnerait les années 0 et 1 ; (ii) la première ligne du second bloc est libellée « 20 », non « 20 ans ou moins » : une entrée avant 20 ans n'a de ligne au-delà de l'année 20 que par interprétation (point hors axes à déclarer, `hors_axes`, #107). *(erratum du 16/12/2026, #378 : (i) et (ii) sont des propriétés du texte en vigueur ; la cellule (61, 1) ne figurait qu'à l'annexe 1.1 de 2010, version antérieure ; (i) tranchée hors domaine, QB5b-4, M1258 ; en (ii), lire « hors domaine, arrêt (QB5b-5, M1258 ; aucun point hors des axes, M1264) » au lieu de « point hors axes à déclarer, `hors_axes`, #107 »)*

## R-AT3 — Loi n° 89-1009, art. 7-1 : portée du maintien

**Statut : texte établi ; portée = interprétation (deux lectures).** Source : LEGI `LEGIARTI000006756630`, en vigueur depuis le 18/07/2001 (loi n° 2001-624, art. 34), SHA `73892e8e…`, inchangé jusqu'au 09/12/2026.

> « la couverture du risque décès doit inclure une clause de maintien de la garantie décès en cas d'incapacité de travail ou d'invalidité. La résiliation ou le non-renouvellement du ou des contrats, conventions ou bulletins d'adhésion à un règlement sont sans effet sur les prestations à naître au titre du maintien de garantie en cas de survenance du décès avant le terme de la période d'incapacité de travail ou d'invalidité telle que définie dans le contrat, la convention ou le bulletin d'adhésion couvrant le risque décès. »

Le texte ne définit pas « garantie décès » et ne nomme ni capital, ni rente de conjoint, ni rente d'éducation, ni double effet. L'arrêt Cass. 2e civ., 21 sept. 2023, n° 21-22.197 ne tranche pas ce point (espèce sur des « capitaux décès » ; titrages « Capital-décès »). L'art. 7 (`LEGIARTI000006756606`, SHA `d688bc38…`) vise les prestations « immédiates ou différées, acquises ou nées durant son exécution » : rentes déjà ouvertes, non le maintien.

- **(a)** Le maintien porte sur toutes les prestations que la couverture du risque décès stipule en cas de décès de l'assuré : capital, rentes de conjoint et d'éducation, double effet si la garantie décès le prévoit.
- **(b)** Le maintien porte sur la seule « garantie décès » au sens strict (capital).

**Avis motivé : (a)** (« la couverture du risque décès » ; « les prestations » au pluriel ; rentes et double effet dues au décès de l'assuré). **Conséquence pour D-AT8 (M1190)** : renvoyer les rentes et le double effet à B6 est un **découpage de périmètre**, compatible avec le texte si la limite est restituée ; il ne se justifie pas par une portée de 7-1 restreinte au capital.

## R-AT4 — Lignes d'activité Solvabilité II

**Statut : texte établi (art. 55 et annexe I) ; rattachement de chaque poste = interprétation.** Version en vigueur à l'arrêté : consolidation `02015R0035-20241114` ; annexe I et art. 55 identiques mot pour mot dans la consolidation du 30/01/2027 (comparaison par script) : le règlement délégué (UE) 2026/269 ne les touche pas.

- **Ligne 2** « Assurance de protection du revenu » : « dans les cas où l'activité sous-jacente n'est pas exercée sur une base technique similaire à celle de l'assurance vie, autres que les engagements visés à la ligne d'activité 3 ».
- **Ligne 29** « Assurance santé » : « dans les cas où l'activité sous-jacente est exercée sur une base technique similaire à celle de l'assurance vie, autres que les engagements visés à la ligne d'activité 33 ». Texte remplacé par le **règlement délégué (UE) 2017/669, art. 1er, 2), JO L 97 du 8.4.2017, p. 3** (considérant 2 : « une erreur supplémentaire » de la version française) ; le texte d'origine ne se cite pas. La référence JO laissée « à relever » le 07/11 est relevée.
- **Ligne 32** « Autre assurance vie ». **Ligne 33** « Rentes découlant des contrats d'assurance non-vie et liées aux engagements d'assurance santé » (intitulé seul).
- **Art. 55** : § 2 « reflète la nature des risques » ; § 3 : engagements santé sur base technique vie aux lignes vie, sur base non-vie aux lignes non-vie ; § 5 à § 7 : scission des parties vie et non-vie, et par ligne.

| Poste | Ligne selon la base technique | Avis |
|---|---|---|
| Incapacité (indemnités journalières) | 2 (non-vie) ou 29 (vie), art. 55 § 3 | 2, base non-vie habituelle, à déclarer |
| Invalidité, rentes en service issues d'un contrat non-vie | 33 ; 29 si le contrat est traité sur une base vie | 33 |
| Invalidité en attente (avant ouverture de la rente) | 2 avec la provision de l'incapacité, ou 33 | **ouvert** : le texte ne dit pas à quel moment une rente « découle » du contrat ; choix à déclarer |
| Maintien de la garantie décès | engagement vie (risque décès), scindé de la partie santé (§ 5) : 32, ou 30 avec participation aux bénéfices | 32 |

Cohérent avec la lecture du 07/11 (`docs/recherche/2026-11-07-lecture-regulatory-20.md`, l. 283 à 287). Orientations EIOPA sur la segmentation : **non lues**.

## R-AT5 — Part de la sécurité sociale dans les indemnités journalières

**Statut : établi** (régime général, maladie ; LEGI, versions en vigueur au 10/12/2026). Il n'existe **pas** de valeur réglementaire de la « part de la sécurité sociale » rapportée aux prestations d'un contrat ; le CSS fixe le **mode de calcul** de l'indemnité journalière :
- **L323-4** (`LEGIARTI000041399041`, depuis le 01/07/2020, SHA `0f4199ed…`) : « une fraction des revenus d'activité antérieurs soumis à cotisations […] retenus dans la limite d'un plafond et ramenés à une valeur journalière » ; fraction et plafond renvoyés à un décret en Conseil d'État ;
- **R323-5** (`LEGIARTI000043356746`, depuis le 14/04/2021, décret n° 2021-428) : la fraction ;
- **R323-4** (`LEGIARTI000051226486`, depuis le 22/02/2025, décret n° 2025-160) : revenu de référence journalier et plafond ;
- **R323-1** (version du 19/09/2026) : point de départ au « quatrième jour de l'incapacité de travail » et durées maximales (R-AT1) ;
- **L321-1** (`LEGIARTI000053283616`, depuis le 31/12/2025) : droit aux indemnités journalières.

Aucune valeur proposée. **Non lus** : accidents du travail et maladies professionnelles (L433-1 et suivants), régimes spéciaux et travailleurs indépendants, complément employeur (Code du travail, L1226-1) ; décrets de 2021, 2025 et 2026 au JO.

# Décisions non résolues (mainteneur, après `actuary`)

Sort de la masse l(x, 36) (B5b) ; rattachement d'une entrée en invalidité avant 20 ans au-delà de l'année 20 (`hors_axes`) ; traitement de la ligne 61 de 600-2 ; portée de 7-1, lecture (a) ou (b) (D-AT8) ; ligne de l'invalidité en attente (2 ou 33, B7). À reporter au prochain passage documentaire : statut « incertain » de `docs/recherche/2026-11-07-cadre-provisionnement-vie.md:92` (rectification de la ligne 29 par le règlement délégué 2017/669). *(erratum du 16/12/2026, #378 : entrée avant 20 ans et ligne 61 tranchées au visa 0d de B5b, M1258 (QB5b-5 pour QR-2, QB5b-4 pour QR-1) : hors domaine ; lire « hors domaine » au lieu de « (`hors_axes`) »)*

# Manques

Millésime des lois de l'ANC (arrêté du 24/12/2010 non lu) ; fac-similés JO des décrets n° 2021-428, 2025-160 et 2026-866 ; orientations EIOPA sur la segmentation ; licence du recueil (#9, inchangée). *(erratum du 16/12/2026, #378 : pour 600-2, millésime établi, art. 61 du règlement ANC 2016-12, M1255 ; annexe 1.1 de l'arrêté du 24/12/2010 lue le 13/12/2026, JO n° 302 du 30/12/2010, texte 55, version antérieure ; millésime de 600-3 et 600-4 non établi dans le dépôt)*
