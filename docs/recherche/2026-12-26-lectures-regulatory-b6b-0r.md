> *Rédigé par l'agent regulatory (IA), le 26 décembre 2026 (étape 0r de B6b, branche `claude/double-effet-ouverture`).* Lectures R-5 et R-6 du plan 0a (`docs/feuille-de-route.md`, § 1.39, P4), préalables à la spécification. Comptes sociaux seuls. Statut : **complet**, textes lus sur consolidation (LEGI, recueil ANC, CELLAR), arrêts lus dans les bases CASS et INCA. **Aucun fac-similé du JO n'a été lu ce jour.** R-1 à R-4 de B6 (`2026-12-24-lectures-regulatory-b6-0r.md`) ne sont pas refaites. Les avis donnés ne tranchent rien : le choix revient au mainteneur.

# Conclusions

| Lecture | Conclusion | Statut |
|---|---|---|
| **R-5**, second décès survenu et connu, sans dossier | PSAP vie, comme les capitaux dus (M1410). La directive 91/674/CEE, art. 60, § 2, a), définit la provision vie pour sinistres comme « la somme due aux bénéficiaires ». | texte établi ; rattachement : interprétation, appui fort |
| **R-5**, premier décès connu, sans dossier, conjoint vivant ou au sort inconnu | Aucun texte lu ne fait dépendre la provision de l'ouverture d'un dossier. **Deux lectures** : (a) partage de M1410 ; (b) PSAP vie en entier, comme les rentes à constituer (M121). | silence établi ; rattachement : interprétation |
| **R-5**, premiers décès survenus et non déclarés | La directive (art. 60, § 2, a) et le plan de comptes (ANC 333-4) rangent les sinistres vie non déclarés dans la provision pour sinistres. Leur application à la part « conjoint vivant » admet **deux lectures**, la première mieux appuyée. | textes établis ; application au double effet : interprétation |
| **R-5**, frais et taux | Ils suivent le rattachement. Provision mathématique : chargement du tarif, taux au plus égal à celui du tarif. PSAP vie : frais de règlement, aucune règle de taux. | textes établis ; 143-11 : par analogie |
| **R-6**, assimilation | Aucun article en vigueur des trois codes, de la loi n° 89-1009 ni du règlement ANC n'assimile l'invalidité absolue et définitive (IAD) au décès. **La clause seule décide**, et des accords de branche étendus règlent le cas en sens opposés. | établi (recherche par motif) |
| **R-6**, revalorisation d'un capital versé pour IAD | Le minimum légal vise le « décès » de l'assuré : à la lettre, il n'atteint pas ce capital. Seconde lecture, faible : l'assimilation contractuelle l'étend. | texte établi ; portée : interprétation, appui fort |
| **R-6**, revalorisation du capital double effet qui suit | M1411 (départ au second décès) s'applique sans changement. | interprétation |

**Arrêt P8, (4) : non déclenché.** M84 et M1410 ne sont pas contredites. **M81 et M1410 sont renforcées** par un texte non lu jusqu'ici, l'article 60 de la directive 91/674/CEE.

**Trois faits nouveaux pour la spécification**
1. Des clauses assimilent l'IAD **du conjoint** au second décès (R-6, § 3). La base n'a aucune colonne pour ce cas.
2. Une clause peut aussi **éteindre** le double effet quand le capital IAD est versé (R-6, § 3).
3. Le code applique aujourd'hui la revalorisation légale à un dossier `iad` comme à un décès (*mesuré*, R-6, § 5). Le texte ne l'impose pas ; l'effet est prudent.

# Sources lues le 26/12/2026

- **DILA, base LEGI** (Légifrance répond 403) :
  - archive globale `Freemium_legi_global_20261108-140000.tar.gz`, SHA-256 `90c9dc4a0a362943eef055881f00a727ac5d5f08fb9b4ec472e9da6da572bda2` (identique aux lectures précédentes) ;
  - 51 incréments, de `LEGI_20261108-210452` à `LEGI_20261225-201430` (SHA-256 du dernier `7a958da677a43de6901f2001ea97eaf1f9fac4d01623cbf0ee59ce95ecb6dabb`), listes de suppression comprises.
- **Recueil ANC « Secteur de l'assurance »**, en vigueur au 1er janvier 2025 (consolidation), retéléchargé, SHA-256 `0d7fb3c86e6293e57c4141bf859f926056ba6617bed4794830c83839e9319766` (identique). Pages du PDF lues **à l'image** : 25 et 107. Le reste a été lu en extraction de texte.
- **Directive 91/674/CEE** du 19 décembre 1991 (JO L 374 du 31/12/1991, p. 7), version française, dépôt CELLAR (EUR-Lex n'a renvoyé aucun contenu) :
  - version d'origine, SHA-256 `7375d41a…` ; consolidation du 05/09/2006, SHA-256 `bb7ff291…` ; articles 27, 28 et 60 identiques dans les deux ;
  - déclarée en vigueur par les métadonnées du dépôt ;
  - transposition déclarée par la France : décrets n° 94-481 et n° 94-482 du 8 juin 1994 (JO du 11/06/1994, p. 8453 et 8456). *Titres lus, textes non lus.*
- **DILA, bases CASS et INCA** (arrêts publiés et inédits) : archives globales du 08/11/2026, SHA-256 `313d5d9e69a35f55d02eca7b521c4c8d2be0e194cb5121a492702bbad6409262` et `4ce5c69bf7b2adef448a4f4c0bdbdbb47b3b95a0e51e3e73acc9ed964c9fce75`, et les incréments en ligne jusqu'au 17/12/2026. Parcourues par motif (« double effet », IAD et ses variantes).
- **DILA, base KALI** (conventions collectives) : archive globale du 08/11/2026, SHA-256 `5c9f00b1a64d42b8b324e3ce9b5e80a918e90b4e4b4f22c21360e1fc049ae4c7`. Incréments non lus. Elle sert d'**exemple de clauses**, non de règle applicable à tous les contrats.

Versions en vigueur au 26/12/2026 (SHA-256 du XML, abrégé) :

| Texte | Identifiant | En vigueur depuis | SHA-256 |
|---|---|---|---|
| Code des assurances, L113-5 | `LEGIARTI000006792032` | 08/01/1981 | `e5d4e551…` |
| Code des assurances, L132-5 ; L132-23-1 | `LEGIARTI000029098941` ; `LEGIARTI000038611225` | 01/01/2016 ; 24/05/2019 | `16ca6f24…` ; `7962681e…` |
| Code des assurances, L132-27-2 | `LEGIARTI000038611080` | 24/05/2019 | `3113e30f…` |
| Code des assurances, R132-3-1 | `LEGIARTI000031116526` | 01/01/2016 | `c0adeb99…` |
| Code des assurances, L310-1 | `LEGIARTI000034386700` | 08/04/2017 | `e2e6b555…` |
| Code des assurances, R321-1 ; R321-5 | `LEGIARTI000027888550` ; `LEGIARTI000019749371` | 28/07/2013 ; 10/11/2008 | `453a8827…` ; `e1fef7ab…` |
| Code des assurances, R343-3 ; R343-7 | `LEGIARTI000039739686` ; `LEGIARTI000049684158` | 01/01/2020 ; 10/06/2024 | `4b02b526…` ; `95302caf…` |
| Code de la mutualité, L111-1 ; R212-11 | `LEGIARTI000038589881` ; `LEGIARTI000045386562` | 24/05/2019 ; 20/03/2022 | `80a80037…` ; `6bb644d6…` |
| Code de la mutualité, L223-19-1 ; R223-9 | `LEGIARTI000029098962` ; `LEGIARTI000031116592` | 01/01/2016 | `fd402e45…` ; `af17e2a7…` |
| Code de la mutualité, L223-22-1 ; L223-25-4 | `LEGIARTI000038611159` ; `LEGIARTI000038611073` | 24/05/2019 | `78b977f7…` ; `12c5d731…` |
| CSS, L911-2 ; L931-1 | `LEGIARTI000006745465` ; `LEGIARTI000038589859` | 24/06/2006 ; 24/05/2019 | `8a9f5360…` ; `e1d04b59…` |
| CSS, L932-23 ; R931-11-1 | `LEGIARTI000048252309` ; `LEGIARTI000036332488` | 24/10/2024 ; 31/12/2017 | `598b190c…` ; `f763d293…` |
| Code civil, 1190 ; 1192 ; 1231-6 | `LEGIARTI000032041260` ; `LEGIARTI000032041250` ; `LEGIARTI000032010133` | 01/10/2016 | `13127afc…` ; `fa92778c…` ; `6e970929…` |
| Code de la consommation, L211-1 ; annexe à R313-8 | `LEGIARTI000032227013` ; `LEGIARTI000032887085` | 01/07/2016 | `873c62b6…` ; `434b0cdf…` |
| Loi n° 89-1009, art. 2 ; 7 | `LEGIARTI000027563152` ; `LEGIARTI000006756606` | 17/06/2013 ; 10/08/1994 | `041d5d46…` ; `ced0d661…` |
| Arrêté du 10/07/2026 (NOR TRSS2619277A), régime invalidité-décès des agents généraux d'assurance, art. 11 du règlement | `LEGIARTI000054437695` | 18/07/2026 | `b219f4e6…` |

Arrêts lus :

| Arrêt | Identifiant | Objet |
|---|---|---|
| 1re civ., 11 janv. 1989, n° 87-11.797, Bull. I n° 7 | `JURITEXT000007021301` | capital décès anticipé pour IAD, départ du délai et des intérêts |
| 2e civ., 17 avr. 2008, n° 06-45.137, Bull. II n° 87 | `JURITEXT000018683389` | capital anticipé, prestation différée (déjà lu le 24/12) |
| 2e civ., 16 avr. 2015, n° 14-16.743, inédit | `JURITEXT000030499531` | rente éducation ouverte par une IAD « assimilée au décès » |

# R-5 — Premier décès sans dossier double effet

## 1. Lettre

- **R343-3** (opérations vie) : onze catégories, **aucune provision pour sinistres à payer**. 1° : « différence entre les valeurs actuelles des engagements respectivement pris par l'assureur et par les assurés ». Avant-dernier alinéa : « Un engagement ne peut être provisionné qu'au titre d'une seule des catégories mentionnées au présent article. »
- **R343-7, 4°** (autres opérations) : « tous les sinistres survenus et non payés, y compris les capitaux constitutifs des rentes non encore mises à la charge de l'entreprise ».
- **ANC 333-2 et 333-4** (PDF p. 107) : le compte 30 porte les provisions mathématiques. Pour les comptes 32 (vie) et 33, « les provisions pour frais de gestion des sinistres et des recours sont portées à des sous-comptes distincts » et « les provisions pour sinistres tardifs sont portées à des sous-comptes distincts des comptes 320 « Provisions pour sinistre à payer Vie – Affaires directes », 321 […], 324 […] ».
- **ANC 143-10** (PDF p. 25, autres opérations) : « l'évaluation des sinistres connus est effectuée dossier par dossier […] ; elle est augmentée d'une estimation du coût des sinistres survenus mais non déclarés ».
- **Directive 91/674/CEE** :
  - art. 27, provision d'assurance-vie (poste C 2) : « la valeur actuarielle estimée des engagements de l'entreprise d'assurance […] déduction faite de la valeur actuarielle des primes futures » ;
  - art. 28, provision pour sinistres (poste C 3) : « coût total estimé que représentera finalement pour l'entreprise d'assurance le règlement de tous les sinistres survenus jusqu'à la fin de l'exercice, déclarés ou non » ;
  - **art. 60, § 2, a), assurance-vie** : « Le montant de la provision pour sinistres est égal à la **somme due aux bénéficiaires**, augmentée des frais de règlement des sinistres. Il comprend la provision pour **sinistres survenus mais non déclarés**. » (gras ajouté) ;
  - art. 60, § 2, b) : « Les États membres peuvent prescrire l'inscription au poste C 2 du passif des montants visés au point a). »

**Force de la directive.** Elle s'adresse aux États membres et ne se cite qu'avec le droit français. Le modèle de bilan de l'ANC sépare les postes 3b « Provisions d'assurance vie » et 3c « Provisions pour sinistres à payer (vie) » (PDF p. 121). La faculté du point b) n'y apparaît donc pas employée (*interprétation*). La directive éclaire ainsi le contenu du compte 32, sur lequel R343-3 se tait.

## 2. Organismes : même réponse

| Organisme | Fondement |
|---|---|
| Société d'assurance | R343-3 ; opérations du 1° de L310-1 |
| Institution de prévoyance | CSS, R931-11-1 (titre IV du livre III du Code des assurances applicable, sauf chapitre IV) ; opérations du a de L931-1 ; « prestations à payer » pour « sinistres à payer » |
| Mutuelle | Code de la mutualité, R212-11 (même renvoi, même substitution) ; opérations du b du 1° du I de L111-1 |

ANC 330-4 range ces trois groupes d'opérations dans les comptes « Vie ». Aucun texte lu ne donne une règle propre à l'un d'eux pour la présente question.

## 3. Ce que la lettre établit

1. **Le dossier n'est pas un critère.** Aucun article lu ne relie la catégorie de provision à l'ouverture d'un dossier ou à la fin d'une instruction.
2. **Un décès connu n'est pas un tardif.** « Survenus mais non déclarés » exclut le décès déclaré dont l'instruction est pendante. Dossiers à ouvrir et tardifs se séparent donc par la **déclaration du premier décès** : c'est la garantie contre le double compte.
3. **« Une seule des catégories » ne tranche pas.** Le partage de M1410 respecte cette règle : les deux parts couvrent deux périodes disjointes. La PSAP vie n'est pas une « catégorie mentionnée au présent article ».

## 4. Second décès survenu et connu, sans dossier

- Le capital est **dû aux bénéficiaires**, qu'un dossier existe ou non. Toutes les conditions de la « somme due » sont remplies.
- **PSAP vie**, pour le capital entier. C'est l'application directe de M1410 (« seconds décès survenus, connus […] ou non connus »).
- Lecture contraire, déjà écartée par M1410 : provision mathématique jusqu'au règlement.

## 5. Premier décès connu, sans dossier, second décès non connu : deux lectures

| | **(a) Partage de M1410** | **(b) PSAP vie en entier** |
|---|---|---|
| Part « conjoint vivant à l'arrêté » | provision mathématique vie | PSAP vie |
| Part « second décès survenu, inconnu » | PSAP vie | PSAP vie |
| Appuis | La nature de l'engagement ne change pas à l'ouverture d'un dossier. Tant que le conjoint vit, **aucune somme n'est due** (directive, art. 60, § 2, a) : reste une valeur actuelle (art. 27 ; R343-3, 1°). L'exécution dépend de la vie du conjoint (L310-1, 1°). | Le premier décès est un sinistre survenu, et la provision en est le « coût total estimé » (art. 28). Évaluation des sinistres connus dossier par dossier (143-10, par analogie). Précédent : M121 place les rentes à constituer en PSAP vie, « dossiers potentiels compris ». |
| Faiblesses | Quand la famille est inconnue, l'existence même de l'engagement est estimée. | La formule des « capitaux constitutifs » n'existe que hors de la vie (R343-7, 4°) et vise des rentes. À l'ouverture du dossier, le même engagement changerait de poste sans que le risque ait changé. |

- **Différence avec les rentes à constituer (M121).** La rente est **due dès le premier décès** ; seule sa mise en service manque. Le capital double effet attend un second événement qui peut ne jamais venir. Le précédent n'est donc pas transposable d'office ; aucun texte n'interdit de le suivre.
- **Variante (c)** : (a) si la famille est connue, (b) si elle est inconnue. Aucun texte lu ne fait cette distinction.
- **Avis, non décisionnel : (a)**, famille connue ou non, par continuité avec M1410. L'information de l'organisme change l'estimation, non la nature de l'engagement.

## 6. Premiers décès survenus et non déclarés : deux lectures

- **(a) PSAP vie, sous-compte des tardifs, pour le montant entier.** Appuis : la provision vie pour sinistres « comprend la provision pour sinistres survenus mais non déclarés » (art. 60, § 2, a) ; 333-4 prévoit des sous-comptes de tardifs en vie, sans équivalent au compte 30. Précédents : tardifs du capital décès et des rentes, tous en PSAP vie au catalogue.
- **(b) Partage de M1410 à l'intérieur du coût moyen.** Appui : la même nature d'engagement qu'au § 5. Si le conjoint vit, aucune somme n'est due, même après la déclaration. La lecture demande deux coûts moyens et deux postes.
- **Avis, non décisionnel : (a).** À la différence du § 5, un texte nomme ici les sinistres non déclarés. Retenir (a) ici et le partage au § 5 est défendable : le montant change de poste quand le décès est déclaré.

## 7. Frais et taux selon le rattachement

| | Provision mathématique vie | PSAP vie |
|---|---|---|
| **Frais** | R343-3, 1°, 2e phrase : estimation « égale au montant des chargements de gestion prévus dans les conditions tarifaires », pour la période au-delà du paiement des primes (*interprétation*, B6, R-3, § 1). Paramètre `taux_chargement_gestion`. | Somme « augmentée des **frais de règlement des sinistres** » (directive, art. 60, § 2, a) ; sous-compte de frais (333-4) ; évaluation « suffisante pour liquider tous les sinistres » (143-11, **par analogie**). Paramètre `taux_chargement_psap`. |
| **Taux** | au plus celui du tarif (142-3) ; 0 % à défaut (M86) | **aucune règle lue pour la vie** |
| **Actualisation** | oui | ni prescrite ni interdite. L'interdiction de l'escompte implicite (art. 60, § 1, g) est au paragraphe « Assurance non vie ». |
| **Indicateurs** | `tarif_vie`, `A132_1` | aucune ligne `A132_1` |

- **Sous (b), part « conjoint vivant »** : le taux et le chargement sont des hypothèses à déclarer. Précédent des rentes à constituer : bases alignées sur la provision mathématique, termes futurs au `taux_chargement_gestion`, termes échus au `taux_chargement_psap` (M121 ; spécification de B4b, § 4.3 et § 4.4).
- **Part « second décès survenu »** : aucune actualisation ; revalorisation depuis le second décès (M1411).
- **Effet du choix sur le total** : nul si les deux chargements déclarés sont égaux et si le taux reste aligné. Sinon, il porte sur le chargement et l'actualisation de la seule part « conjoint vivant ».

## 8. Conséquences pour #445 et #446

1. **Le rang 4b annonce « un poste ».** Au catalogue, un poste porte **une seule** provision (`postes.csv`, `provision_comptes_sociaux`). La lecture (a) du § 5 demande donc deux postes, ou le versement des deux parts dans `engagements_en_cours` et `seconds_deces_non_connus`. La forme relève de la spécification et d'`architect`.
2. **#446** : un poste `tardifs` suffit sous la lecture (a) du § 6.
3. Le second décès connu sans dossier rejoint le rattachement de `capitaux_dus`.
4. La documentation dit du rattachement : « aucun texte lu ne fixe le poste » (`doc_outil_prov_vie.tex`, l. 12520). À préciser : le droit français se tait, mais la directive définit le contenu de la provision vie pour sinistres.

# R-6 — Invalidité absolue et définitive et double effet

## 1. Aucun texte n'assimile l'IAD au décès

**Recherche** : motifs « invalidité absolue » (et variantes totale, permanente), « perte totale et irréversible d'autonomie », « assimilé au décès », « double effet », sur tous les articles de LEGI en vigueur au 26/12/2026.

- **Code des assurances, Code de la mutualité, loi n° 89-1009 : aucun article.** Dans le CSS, les seules réponses visent des régimes obligatoires ou les annexes des articles A931-11-17 et A931-11-22, non la garantie décès. Le recueil ANC ne contient ni « double effet », ni IAD.
- **Les textes séparent les deux risques** :
  - CSS, L911-2 : « la couverture du risque décès, […] des risques d'incapacité de travail ou d'invalidité » ; même séparation à l'article 2 de la loi n° 89-1009 ;
  - R321-1 : les branches vie admettent des « assurances complémentaires au risque principal, notamment celles ayant pour objet des garanties en cas de décès accidentel ou d'invalidité » ;
  - Code de la consommation, annexe à R313-8 (assurance de prêt) : la garantie décès « intervient en cas de décès de la personne assurée » ; la garantie de perte totale et irréversible d'autonomie est une garantie **distincte**.
- **Un régime obligatoire**, à titre d'exemple : le règlement des agents généraux d'assurance (art. 11) prévoit un capital IAD propre, dont « le versement effectif […] met fin définitivement au bénéfice de la garantie décès ». Il ne s'applique pas aux contrats d'assurance.

**Conclusion** (*établi*, sous réserve d'une formulation que les motifs ne couvriraient pas) : la loi ne décide pas. M127 (l'IAD est une opération vie en paiement anticipé du capital décès) décrit un contrat, non une règle légale.

## 2. La clause décide

- **L113-5** : « Lors de la réalisation du risque […], l'assureur doit exécuter dans le délai convenu la prestation déterminée par le contrat et ne peut être tenu au-delà. »
- **2e civ., 16 avr. 2015, n° 14-16.743.** Au visa de l'ancien article 1134 du Code civil. La rente éducation était due « en cas de décès de l'assuré ou s'il est en état d'invalidité absolue et définitive **assimilée au décès** » (gras ajouté).
  - L'arrêt qui refusait le capital IAD et la rente est cassé : l'état, consolidé avant la fin du contrat, avait fait naître le droit « pendant la période de validité du contrat ».
  - Portée : une garantie liée au décès s'ouvre par une IAD **quand la clause le dit**. L'arrêt ne porte pas sur le double effet.
- **Clause obscure** : le contrat d'adhésion s'interprète, dans le doute, « contre celui qui l'a proposé » (C. civ., 1190) ; clauses proposées aux consommateurs, « dans le sens le plus favorable au consommateur » (C. conso., L211-1). Une clause claire ne s'interprète pas (C. civ., 1192). L'application de ces règles à l'adhérent d'un contrat collectif n'a pas été recherchée.
- **Aucun arrêt trouvé** ne dit si une IAD ouvre un capital double effet.

## 3. Les clauses vont dans des sens opposés

Exemples d'accords de branche **étendus et en vigueur** (KALI) :

| Clause | Extrait | Source |
|---|---|---|
| **Assimile** | « L'invalidité absolue et définitive est assimilée au décès pour l'attribution de la prestation « Double effet ». » | accord du 25/02/2013, art. 2.1 (`KALIARTI000027751097`) |
| **Exclut** | « Le versement de la prestation invalidité absolue et définitive 3e catégorie **libère l'organisme assureur des garanties décès et double effet** » (gras ajouté) | avenant n° 67 du 15/12/2004, art. 4 (`KALIARTI000023594619`) |
| **Assimile pour le capital décès, renvoie au seul décès pour le double effet** | l'invalidité de 3e catégorie « sera assimilée au décès » pour le capital ; double effet : « le décès simultané ou postérieur à celui du salarié, de son conjoint » | avenant n° 64 du 06/10/2008, art. 5 (`KALIARTI000020041507`) |
| **Assimile l'IAD du conjoint au second décès** | « En cas de décès ou d'invalidité absolue et définitive du conjoint de l'assuré […] » | avenant n° 3 du 05/12/2025, art. 4 (`KALIARTI000054040251`) ; même sens, avenant n° 79 du 02/07/2013, art. 3 (`KALIARTI000028134590`) |

- La première clause ne dit pas **de qui** est l'invalidité, assuré ou conjoint : elle admet elle-même deux lectures.
- La troisième montre que `option_iad` ne renseigne pas sur le double effet. Cette colonne n'est requise que pour `deces`.
- Ces exemples ne mesurent aucune fréquence : la répartition des clauses n'a pas été comptée.

## 4. Lectures ouvertes pour #443

| Lecture | Dossier `double_effet` d'une `iad` | IAD sans dossier | Tardifs |
|---|---|---|---|
| **(A)** L'IAD ouvre le droit (clause d'assimilation) | provisionné comme après un décès | à provisionner (#445) | IAD comptées (#446) |
| **(B)** Elle ne l'ouvre pas, et son versement éteint le double effet | 0 | 0 | IAD exclues |
| **(B')** Elle ne l'ouvre pas, mais le double effet subsiste jusqu'au décès de l'assuré | aucun premier décès : dossier sans objet à l'arrêté | aucun dossier à ouvrir ; un engagement futur subsiste, à deux têtes | IAD exclues |

- **Aucun texte ne permet d'en choisir une d'office.** Une hypothèse déclarée au plan est compatible avec les textes ; une valeur fixée dans le code ne l'est que si elle se présente comme une hypothèse.
- **(B') est à instruire en 0b.** Le catalogue tient la couverture décès pour éteinte par l'IAD (`etats.csv`, ligne `iad`). C'est l'effet usuel des clauses, non celui d'un texte.
- **En l'absence de clause connue**, l'obligation de suffisance (ANC 141-1) et les règles d'interprétation du § 2 penchent vers (A). *Avis, non décisionnel.*
- **Date à retenir sous (A)** : l'arrêt de 2015 se fonde sur la consolidation de l'état pendant le contrat, non sur la date de reconnaissance. En collectif, l'arrêt de 2008 va plus loin : invalidité reconnue après la résiliation mais issue d'une maladie antérieure, prestation différée (loi n° 89-1009, art. 7).
- **Rattachement sous (A)** : inchangé. L'engagement dépend de la vie du conjoint ; R-5 et M1410 s'appliquent.
- **IAD du conjoint** : aucune colonne de la base. Limite à restituer, **non prudente** si la clause existe.

## 5. Revalorisation légale d'un capital versé pour une IAD

**Lettre** :

| Texte | Déclencheur |
|---|---|
| L132-5, al. 3 | « en cas de **décès** […] à compter du décès de l'assuré » |
| L132-5, al. 4 | « capital garanti en cas de décès » |
| R132-3-1, 1° | « dès la date du décès de l'assuré » |
| Mutualité, L223-19-1 ; R223-9, 1° | « du décès du membre participant » ; « du décès de l'assuré » |
| CSS, L932-23 (institutions de prévoyance) | renvoi à L132-5, « assuré » devenant « participant » |

- **(a) Le minimum légal n'atteint pas ce capital.** L'assuré est vivant, et chaque texte prend le décès pour déclencheur et pour date de départ. Restent la clause, puis le droit commun : « l'intérêt au taux légal, à compter de la mise en demeure » (C. civ., 1231-6).
  - Appui : 1re civ., 11 janv. 1989, n° 87-11.797. Pour un capital décès anticipé, la date d'exigibilité, et avec elle le départ des intérêts, se lit dans la clause. Le délai court du jour où l'assureur a eu connaissance de l'invalidité. L'arrêt est antérieur au minimum légal.
- **(b) Il l'atteint par assimilation.** Le capital versé « par anticipation » est le « capital garanti en cas de décès », et la date de l'IAD remplace celle du décès. Aucun texte ne permet cette substitution de date.
- **Avis, non décisionnel : (a)**, pour les trois organismes.
- **Si l'assuré meurt avant le paiement**, un décès existe : le minimum légal peut jouer, mais seulement à partir de ce décès (*interprétation*).
- **Textes voisins, même limite** :
  - pénalités de retard (L132-23-1 ; mutualité, L223-22-1) : délai ouvert par l'« avis de décès » ou le « terme prévu pour le contrat » ;
  - dépôt à la Caisse des dépôts (L132-27-2 ; mutualité, L223-25-4) : dix ans après la connaissance du « décès de l'assuré » ou l'« échéance du contrat ».

**Comportement du code** (*mesuré*, package `0.35.0`, couple C1, nature d'un sinistre passée de `deces` à `iad`, probabilité de reconnaissance 1) :

| Dossier | `deces` | `iad` | `iad`, taux légaux à 0 |
|---|---|---|---|
| DOR1 | 104 975,3600 | 104 975,3600 | 101 000,0000 |
| DOR3 | 63 765,1463 | 63 765,1463 | 60 600,0000 |

- `capital_deces_dossier()` revalorise un dossier `iad` au taux légal, depuis la survenance, comme un décès. Sous (a), c'est un **supplément de prudence**, non une obligation : +3 975,36 € sur DOR1.
- Le taux déclaré sert aux deux natures : le plan ne permet pas de les séparer.
- Aucun des 26 couples ne porte d'`iad` (plan 0a, P0.5) : aucun total de référence n'est touché.

## 6. Revalorisation du capital double effet qui suit une IAD

- **M1411 s'applique sans changement** : départ au second décès, parce que la tête assurée est alors le conjoint.
- **Institutions de prévoyance et mutuelles.** Des deux suites de la lecture écartée par M1411, l'une (intérêt dès le premier décès) n'a plus d'objet : il n'y a pas de premier décès. L'autre (aucun minimum légal) garde le même appui littéral, le « participant » étant vivant. La mention « par interprétation » reste donc nécessaire.
- **Entre l'IAD et le second décès** : aucun minimum légal. La revalorisation contractuelle peut jouer.
- **Si le second événement est l'IAD du conjoint** : § 5, lecture (a).

# Questions à trancher

**Pour `actuary` (0b)**
1. R-5, § 5 : forme des postes si le partage est retenu, et aucune somme comptée deux fois avec `engagements_en_cours` et `seconds_deces_non_connus`.
2. R-5, § 7 : taux et chargement de la part « conjoint vivant » si elle va en PSAP vie.
3. R-5, § 6 : coût moyen unique, ou scindé.
4. R-6, § 4 : contenu de (B'), et valeur prudente par défaut des données si la clause est inconnue.
5. Limites à restituer : IAD du conjoint, clause sur l'IAD absente de la base.

**Pour le mainteneur (visa 0d)**
1. **Dossiers à ouvrir, conjoint vivant ou au sort inconnu** : (a) partage de M1410, (b) PSAP vie, ou (c) selon la famille. *Avis : (a).*
2. **Second décès connu sans dossier** : PSAP vie, capital entier. *Avis : oui, application de M1410.*
3. **Premiers décès tardifs** : (a) PSAP vie en entier, ou (b) partage. *Avis : (a).*
4. **#443** : hypothèse déclarée au plan, et ses valeurs admises ((A), (B), (B')). *Avis : hypothèse déclarée ; (A) si la clause est inconnue.*
5. **Revalorisation légale d'un capital IAD** : la garder comme marge déclarée, ou la réserver aux décès. *Avis : la garder, en la disant prudente et non légale ; aucun total de référence n'est touché.*

# Corrections documentaires proposées (non faites)

- `docs/latex/doc_outil_prov_vie.tex`, l. 12520 : ajouter l'article 60, § 2, a), de la directive 91/674/CEE à l'appui de M1410.
- `docs/specifications/b2-capital-deces-v1.md`, § 5.3 (l. 155) : la citation de l'article 60, § 2, a), et la place de l'interdiction de l'escompte (§ 1, g, non-vie) sont désormais **vérifiées**. ANC 336-4 n'a pas été relu.
- `CONTEXT.md:39` : préciser après décision qu'une IAD n'ouvre le double effet que si la clause le prévoit.

**Aucune issue nouvelle.** Trois commentaires proposés :

Sur **#443** :
> *Rédigé par l'agent regulatory (IA).*
>
> Lecture faite le 26/12/2026 (`docs/recherche/2026-12-26-lectures-regulatory-b6b-0r.md`, R-6). Aucun texte en vigueur n'assimile l'invalidité absolue et définitive au décès : la clause seule décide, et des accords de branche étendus règlent le cas en sens opposés (assimilation, exclusion expresse, silence). Cass. 2e civ., 16 avr. 2015, n° 14-16.743, applique une telle clause à une rente éducation. *[Rectifié par `regulatory` le 29/12/2026 : l'arrêt casse le refus de la rente parce que le droit était né avant la fin du contrat ; il ne se prononce pas sur l'assimilation elle-même.]* Une hypothèse déclarée au plan est compatible avec les textes. À noter : (1) certaines clauses ouvrent aussi le double effet sur l'IAD du conjoint, cas absent de la base ; (2) la revalorisation légale vise le décès de l'assuré, et le code l'applique aussi à un dossier `iad` : prudent, non imposé.

Sur **#445** :
> *Rédigé par l'agent regulatory (IA).*
>
> Lecture R-5 du 26/12/2026 (même fichier). Aucun texte ne relie la provision à l'ouverture d'un dossier. Second décès connu sans dossier : PSAP vie (directive 91/674/CEE, art. 60, § 2, a, « somme due aux bénéficiaires »). Conjoint vivant ou au sort inconnu : deux lectures, partage de M1410 ou PSAP vie comme les rentes à constituer (M121). Le partage demande deux rattachements, donc plus d'un poste. Décision au visa 0d.

Sur **#446** :
> *Rédigé par l'agent regulatory (IA).*
>
> Lecture R-5 du 26/12/2026 (même fichier). La provision vie pour sinistres « comprend la provision pour sinistres survenus mais non déclarés » (directive 91/674/CEE, art. 60, § 2, a), et ANC 333-4 prévoit des sous-comptes de tardifs en vie. PSAP vie pour le montant entier est la lecture la mieux appuyée ; un partage du coût moyen reste possible. Un premier décès déclaré, instruction pendante, n'est pas un tardif.

# Manques

- **JO non lu au fac-similé.** Décrets n° 94-481 et n° 94-482 du 8 juin 1994 : titres seuls ; utiles si la directive est citée dans la documentation.
- **Jurisprudence** : cours d'appel et Judilibre non cherchés ; bases CASS et INCA parcourues par motif, une formulation différente a pu échapper.
- **Doctrine de l'ACPR et de la Médiation de l'assurance** sur l'IAD et le double effet : non cherchée.
- **KALI** : incréments postérieurs au 08/11/2026 non lus ; accords non étendus non cités.
- **Données absentes de la base** : clause sur l'IAD et le double effet, IAD du conjoint, date de consolidation.
