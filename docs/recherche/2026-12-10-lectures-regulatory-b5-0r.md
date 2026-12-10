> *Rédigé par l'agent regulatory-approfondi (IA), le 10 décembre 2026 (étape 0r de B5, branche `claude/arret-de-travail`, PR #337 ; M1180).* Lecture des textes de l'arrêt de travail, livrables (i) à (vii) du plan, P2 (`docs/feuille-de-route.md`, § 1.32). Statut : **partiel** (arrêt à la limite de tours, une relance ciblée ; trois téléchargements DILA inachevés). Ce qui n'a pas été lu est marqué « **non lu** ». Texte versé tel que rendu par l'agent, sans les chemins de son répertoire temporaire.

# Sources lues le 10/12/2026

- **Recueil ANC « Secteur de l'assurance »**, « Version en vigueur au 1er janvier 2025 ».
  - C'est une consolidation, citée comme telle. Retéléchargé, SHA-256 `0d7fb3c86e6293e57c4141bf859f926056ba6617bed4794830c83839e9319766` (identique aux lectures du 07/11 et du 10/12). Il n'existe pas d'édition 2026 sur la page « Recueils » de l'ANC.
  - La couleur (noir : règlement ; bleu : doctrine) a été contrôlée sur le rendu graphique pour les PDF p. 22, 25 et 26, et pour les tableaux des p. 154 à 167.
- **Règlement ANC n° 2026-05 du 19/11/2026**, PDF du site ANC, SHA-256 `4427ce97…`. Mention : « En cours d'homologation ». Il insère les art. 256-1 et 423-44 et modifie les art. 322-1 et 336-2. Il ne touche **aucun** des articles lus ici.
- **DILA, consolidation LEGI** (archive globale du 08/11/2026 et incréments jusqu'au 09/12/2026) et **DILA CASS** (archive globale du 08/11/2026, SHA-256 `313d5d9e…`). Légifrance répond 403.
- **CELLAR** (EUR-Lex répond 202 sans contenu) : texte d'origine du règlement (UE) 2016/679, JO L 119 du 4.5.2016, SHA-256 `27a2248c…`. Le rectificatif de 2018 n'a pas été relu.
- **Site de l'ANC** : accueil (SHA `311883ef…`) et mentions légales (SHA `8102faf0…`).

## (i) Lois des articles 600-2 à 600-4 du recueil

**Statut : établi** pour les intitulés, les axes, les unités, les bornes des axes et la forme. Tout a été lu sur le rendu graphique ; **aucune valeur n'est recopiée**.

**Art. 600-2** (PDF p. 154 à 156)
- Intitulé et texte : « Lois de maintien en invalidité (définition sécurité sociale) » ; « Sur la première colonne figure l'âge de l'assuré à l'entrée en invalidité et sur la première ligne, le nombre d'années écoulées depuis l'entrée en invalidité. »
- Deux blocs : années 0 à 20, lignes « 30 ans ou moins » puis 31 à 61 ; années 21 à 42, lignes 20 à 41.
- Le tableau est triangulaire : les cellules sont vides au-delà d'un âge atteint voisin de 62 ans. La borne exacte est à relever à la transcription ; la dernière ligne semble irrégulière.
- Colonne 0 = 10 000 sur le rendu. L'effectif n'est **pas énoncé** dans le texte de l'article.

**Art. 600-3** (p. 157 à 163)
- Intitulé et texte : « Lois de maintien en incapacité temporaire (définition sécurité sociale) » ; « Sur la première colonne figure l'âge à l'arrêt de travail et sur la première ligne, le nombre de mois écoulés depuis l'arrêt de travail. »
- Lignes « 23 ans ou moins » puis 24 à 66 ; mois 0 à 36 ; tableau rectangulaire.
- Colonne 0 = 10 000 sur le rendu ; effectif non énoncé dans le texte.

**Art. 600-4** (p. 163 à 167)
- Intitulé : « Probabilités de passage d'incapacité temporaire en invalidité (définition sécurité sociale) ».
- Texte : « Chaque ligne donne, pour un âge à l'arrêt de travail donné, le nombre d'incapables reconnus invalides par la sécurité sociale au cours d'un mois fixé, ce nombre étant rapporté à un effectif originel de 10 000. »
- Lignes « 20 ans ou moins » puis 21 à 61 ; mois 0 à 35. C'est un **flux mensuel**, pas une probabilité cumulée.

**Décomposition des causes de sortie**
- *Établi* : 600-2 et 600-3 donnent un seul effectif de maintien. Décès, reprise (et, pour 600-3, passage) **ne sont pas distingués**.
- Le passage est publié à part (600-4). *Interprétation* : le texte ne dit pas que l'effectif originel de 600-4 est la cohorte de 600-3.
- Cela répond au « à vérifier » de `CONTEXT.md`, « Loi », et au commentaire de #13 du 07/11.

**Mise en forme du recueil** : des chiffres sont coupés dans les cellules de 600-2 ; gras (600-3, ligne 43), italique (600-3, ligne 47), changements de corps de police (600-4, lignes 20 à 22, 60 et 61, une cellule de la ligne 48). `pdftotext` brouille ces cellules : seule une transcription sur rendu graphique est recevable.

**Millésime : incertain.**
- Le recueil ne l'indique pas (relu le 10/12).
- L'arrêté du 24 décembre 2010 (NOR ETSS1033039A) est **établi** par le XML JORF de la DILA (`texte/struct`) : JORF n° 0302 du 30/12/2010, texte n° 55, p. 23249 à 23255. Il compte trois articles et une section « Annexe ».
- Ses articles et son annexe sont **non lus**. Rien n'établit encore que les tableaux des art. 600-2 à 600-4 sont ceux de son annexe.

**Écart constaté.** L'art. 143-12 ne renvoie **qu'**aux art. 600-2, 600-3 et 600-4. L'art. 600-5 (TD 88-90) n'est cité que par l'art. 143-2 : « une loi de survie en invalidité définie par la table de mortalité mentionnée à l'article 600-5 » (`grep` du recueil : deux renvois seulement). Sont donc concernés : ADR 0009, point 4 : **écart** ; `CONTEXT.md:120` : **écart** ; E2.8 (`docs/exigences.md:30`) : **ambigu**. Conséquence pour B5 : aucune table de mortalité n'est prescrite par 143-12 pour les rentes d'invalidité ; la loi 600-2 porte le maintien.

## (ii) Matrice poste → règle de taux

**Texte exact de 143-12, 2.** (règlement, en noir, p. 26, rendu contrôlé) :

> « un taux d'actualisation qui ne peut excéder un plafond égal à 75% du taux moyen au cours des vingt-quatre derniers mois des emprunts de l'Etat français, sans que ce plafond ne puisse être supérieur à 4,5%. Dans le cas où le taux moyen au cours des vingt-quatre derniers mois des emprunts de l'Etat français est négatif, l'entreprise d'assurance retient, en fonction de la situation considérée, un taux d'actualisation inférieur ou égal à zéro. L'entreprise d'assurance donne une information sur les modalités de détermination du taux retenu ; »

Suite de l'article : 3. : inflation de 2 % pour les rentes d'accidents survenus à compter du 1er janvier 2013, revalorisées en application des lois n° 51-695 et n° 74-1118 ; dernier alinéa : exclusion de l'assurance emprunteur et des risques du « 3° du premier alinéa de l'article L.310-1 ».

**Verdict sur la formule de la feuille de route** (« 75 % du TME moyen sur 24 mois, plafond 4,5 % ») : **conforme en substance, mais incomplète.** (1) « TME » paraphrase « taux moyen […] des emprunts de l'Etat français » ; l'égalité avec la série Webstat n'est pas dans le texte (question déjà ouverte dans l'ADR 0009). (2) La clause du taux moyen négatif, l'obligation d'information et l'inflation de 2 % manquent.

**Exemple IR4 sous 143-12** : en bleu, donc doctrine. Sa formule est « ]−100% ; max (0% ; 10bps + moy24mois(TME))] » : la forme de 143-2 (10 pb), sans le facteur 75 %. Incohérence **confirmée sur le rendu graphique** (point IR4 de #13). Le règlement prime.

**Article 143-2** (rendu p. 22) : 60 % + 10 pb, plafond 3,5 %, pour les rentes issues de contrats couvrant des risques du **3°** de L310-1. **Aucun poste de B5 n'en relève**, sous l'hypothèse que la prévoyance arrêt de travail relève du 2°. Le libellé de L310-1 est **non lu** ce jour ; il était déjà incertain dans le projet de dictionnaire 1.6, § 435.

**Article A132-1** : il ne concerne que le maintien de la garantie décès sous le rattachement de référence (provision mathématique vie, art. 142-3, taux au plus égal au taux du tarif ; M82). Équivalent pour les institutions de prévoyance : CSS A932-3-1 (lecture `regulatory` du 10/11, non relu ce jour). Code de la mutualité : aucun équivalent trouvé (lecture du 10/11).

**Mutuelles et institutions de prévoyance**
- *Établi* : ANC 111-1 rend le règlement applicable aux institutions de prévoyance (titre III du livre IX du CSS ; Code rural, L727-2, II) et aux mutuelles du livre II du Code de la mutualité ; ANC 112-3 fixe le vocabulaire, dont « prestations à payer » pour « sinistres à payer ».
- *Interprétation* : 143-12 ne vise que le « 2° de l'article L.310-1 ». Pour les mutuelles et les institutions de prévoyance, le passage se lit par analogie avec ANC 330-4 : CSS L931-1, b et/ou c ; Code de la mutualité L111-1, I, 1°, a, c, d, e. Avis : 143-12 s'applique aux trois types d'organismes (111-1 et 330-4).
- Listes propres de provisions du CSS et du Code de la mutualité, et état des anciens A931-10-9 (CSS) et A212-9 (Code de la mutualité) : **non lus**.

## (iii) Rattachement comptable et chargement

**Établi** (rendu p. 25 et 26, texte noir) : 143-12 est placé au chapitre III, « Section 4 - Provision pour sinistres à payer », « Sous-section 2 Dispositions relatives aux prestations d'incapacité et d'invalidité issues de contrats d'assurance couvrant des risques visés au 2° de l'article L.310-1 ». Le texte vise :
- 1. « des provisions correspondant aux prestations d'incapacité de travail à verser après le 31 décembre de l'exercice au titre des sinistres en cours à cette date majorées des provisions dites pour rentes en attente relatives aux rentes d'invalidité susceptibles d'intervenir ultérieurement au titre des sinistres d'incapacité en cours au 31 décembre de l'exercice » ;
- 2. « des provisions correspondant aux prestations d'invalidité à verser après le 31 décembre de l'exercice au titre des sinistres d'invalidité en cours à cette date ».

La lecture du 07/11 est **confirmée** : indemnités journalières en cours et provision d'invalidité en attente sont des composantes de la PSAP (provision pour prestations à payer pour les mutuelles et les institutions de prévoyance, 112-3).

R343-7, 4° n'a **pas** été relu ce jour : le fichier LEGI de la version lue le 07/11 (`LEGIARTI000049684158`) n'est réapparu dans aucun incrément du 08/11 au 09/12. Statut : *vérifié le 07/11 sur la consolidation ; non relu*.

**143-11, texte exact** (noir, p. 25) : « La provision pour sinistres à payer calculée conformément à l'article 143-10 du présent règlement est complétée, à titre de chargement, par une évaluation des charges de gestion qui, compte tenu des éléments déjà inclus dans les provisions, est suffisante pour liquider tous les sinistres. » Il s'applique aux postes de 143-12, qui sont dans la même section.

## (iv) #14, point 4 ; arrêt de 2023 ; loi Évin et L911-8

**Arrêt Cass. 2e civ., 21 sept. 2023, n° 21-22.197** : **lecture directe établie**.
- Source : XML DILA CASS, `JURITEXT000048104711`, SHA-256 du fichier `192e9cee…`. Rejet ; « Arrêt n° 863 FS-B » ; publié au Bulletin ; ECLI:FR:CCASS:2023:C200863.
- § 7 : « Il en résulte, d'une part, que la garantie décès ne peut être suspendue en cas d'incapacité de travail ou d'invalidité du salarié, d'autre part, que la résiliation du contrat collectif de prévoyance est sans effet sur le maintien de cette garantie lorsque le décès survient alors que le salarié se trouvait en incapacité de travail ou en invalidité. »
- § 8 : « Le maintien de la garantie décès, qui présente un caractère autonome, s'impose à l'assureur, y compris lorsque les garanties incapacité de travail et invalidité ont été souscrites par l'employeur auprès d'un autre assureur. »
- Les paraphrases de #166, de `colonnes.csv:47`, de `dictionnaire-base-v1.md:353` et de `doc_outil_prov_vie.tex:1810-1822` sont **conformes**. La réserve « lecture indirecte » peut être levée, et les guillemets sont désormais possibles (règle M672).

**Loi n° 89-1009** (consolidation LEGI) :
- **art. 7-1**, `LEGIARTI000006756630`, en vigueur depuis le 18/07/2001, SHA `73892e8e…` (identique au 18/11). Alinéa 2 : « Cet engagement doit être couvert à tout moment par des provisions représentées par des actifs équivalents. » Le NOTA signale une coquille du JO papier : « sont en effet sur… ». L'arrêt cite lui-même « sont sans effet ». Le fac-similé du JO n° 164 est **non lu** ;
- **art. 7**, `LEGIARTI000006756606`, SHA `d688bc38…` (orthographe de la consolidation : « réprésentées ») ;
- **art. 2**, `LEGIARTI000027563152`, en vigueur depuis le 17/06/2013, SHA `041d5d46…` (identique au 18/11, tirée cette fois de l'archive complète ; la réserve « archive tronquée » est levée). Dernier alinéa : « Le présent article est également applicable au titre des anciens salariés garantis en application de l'article L. 911-8 du code de la sécurité sociale. »

**CSS L911-8**, `LEGIARTI000027549338`, en vigueur depuis le 17/06/2013, version de l'incrément du 09/12/2026, SHA `2781025d…` : « bénéficient du maintien à titre gratuit de cette couverture » ; 1° : durée « sans pouvoir excéder douze mois » ; 3° : « Les garanties maintenues au bénéfice de l'ancien salarié sont celles en vigueur dans l'entreprise ». NOTA : 1er juin 2015 pour le décès, l'incapacité et l'invalidité.

**Les trois interprétations (choix du mainteneur, après avis d'`actuary`)**

- **I1 : la conjonction « et ».** Texte : « comportant la couverture des risques décès, incapacité de travail et invalidité ». Lecture (a) : les trois risques sont couverts par le régime collectif dans son ensemble, quels que soient les contrats et les assureurs ; lecture (b) : chez le même assureur. L'arrêt (§ 8) écarte (b) ; il ne tranche pas le cas d'un régime sans aucune couverture incapacité ou invalidité. Avis : (a), cumulatif au niveau du régime.
- **I2 : la portabilité.** Lecture (a) : le renvoi de 7-1 à « l'article 2 » comprend son dernier alinéa ; les anciens salariés en portabilité sont donc visés. Lecture (b) : les « conditions » de l'article 2 sont les trois modes de garantie collective de son alinéa 1er. Avis : même effet pratique (L911-8, 3° maintient « celles [les garanties] en vigueur dans l'entreprise », donc la clause si la garantie décès la comporte) ; lecture (b) plus littérale, sans portée sur le calcul.
- **I3 : portée de « Cet engagement ».** Lecture (a) : tout le maintien, provisionné pour tous les arrêts en cours ; lecture (b) : le seul engagement postérieur à la résiliation. Avis motivé : (a) (« à tout moment » ; parallèle avec l'art. 7, al. 2 ; l'arrêt, § 7, lit l'alinéa 1er comme portant deux effets, dont la non-suspension pendant le contrat). `CONTEXT.md:37` (« après la résiliation ou le non-renouvellement ») retient implicitement (b) : **interprétation non tranchée**, à reformuler après décision.

## (v) I-6 : sous-compte des tardifs de l'incapacité

**Établi** :
- ANC 333-4 (lecture du 10/12, PDF p. 107, texte noir ; commentaire sur #298) : les tardifs se portent en sous-comptes distincts des comptes 320, 321, 324, **332**, 333 et 335.
- Liste des comptes (p. 82, colonnes Entreprises / Mutuelles / Institutions de prévoyance) : 332 « Affaires directes » existe pour les **trois** types d'organismes.
- ANC 330-4 (p. 104, texte extrait, couleur **non contrôlée**) : comptes Non-vie pour les opérations « mentionnées au 2° ou au 3° de l'article L. 310-1 », pour celles « au b et/ou c de l'article L.931-1 du code la sécurité sociale », et pour celles « aux a, c, d et/ou e du 1° du I de l'article L.111-1 du code de la mutualité ».

**Conclusion** : entreprises : tardifs de l'incapacité au sous-compte des tardifs du compte 332 (*établi*, sous l'hypothèse L310-1, 2°, libellé non relu). Mutuelles et institutions de prévoyance : **incertain** (contenu de CSS L931-1 b/c et de Mutualité L111-1, I, 1°, a **non lu**). Comme pour P4 et P7, aucun texte de calcul : 143-10 pose seulement que la PSAP « est augmentée d'une estimation du coût des sinistres survenus mais non déclarés ».

## (vi) #23 : cadre RGPD

**Établi** (CELLAR, texte d'origine) : art. 2, § 1 (champ : traitement de « données à caractère personnel ») ; art. 4, 1) (« toute information se rapportant à une personne physique identifiée ou identifiable ») ; art. 4, 15) (données concernant la santé) ; art. 9, § 1 et § 2, a) à j) ; considérant 26 : le règlement « ne s'applique, par conséquent, pas au traitement de telles informations anonymes ».

**Conclusion : non bloquant pour B5.** La base est fictive, tirée par le simulateur ; elle ne concerne aucune personne identifiable. #23 reste ouverte pour la documentation d'usage sur données réelles. Le fondement (art. 9, § 2, b) ou h), selon le cas) et la loi n° 78-17 sont **non lus**.

## (vii) Licence du recueil de l'ANC (#9)

**Statut : incertain. Fait nouveau : les sources se contredisent.**
- Pied de page du site de l'ANC, présent aussi sur la page des mentions légales : « Sauf mention explicite de propriété intellectuelle détenue par des tiers, les contenus de ce site sont proposés sous licence etalab-2.0 ».
- Mentions légales : reproduction « autorisée, sous réserve » de la mention de la source et de « l'intégrité des données » ; mais : « Pour toute demande de reproduction à des fins qui dépassent l'utilisation strictement personnelle du contenu du site, des documents qu'il contient ou de ceux auxquels il donne accès, vous êtes invité à vous adresser au webmestre de l'Autorité des normes comptables. »
- Le recueil ne porte aucune mention de licence (`grep`). Le règlement 2026-05 porte « ©Autorité des normes comptables, Novembre 2026 ».

Pas de licence établie pour embarquer les lois : **Q-214 (a) (M1181 : lois fictives, aucune valeur de l'ANC dans le dépôt) reste fondée.** Action possible : demande écrite du mainteneur au webmestre de l'ANC (adresse publiée sur les mentions légales), citant le pied de page etalab-2.0.

Piste **non lue** : le JO du 30/12/2010 (annexe de l'arrêté de 2010) et le JO de l'arrêté d'homologation du règlement n° 2015-11 (selon une source secondaire seulement, arrêté du 28/12/2015 publié au JO du 30/12/2015 ; numéro et date *incertains*). Ces publications relèveraient d'etalab-2.0 via Légifrance si elles reproduisent les tableaux.

# Matrice récapitulative (comptes sociaux)

| Poste | Texte | Rattachement | Loi | Règle de taux | Chargement | Statut |
|---|---|---|---|---|---|---|
| Indemnités journalières en cours | ANC 143-12, 1. | PSAP (R343-7, 4°) ; prestations à payer (112-3) | 600-3 ou loi certifiée | 143-12, 2. | 143-11 | établi (ANC) ; R343-7 vérifié le 07/11 ; mutuelles et IP par interprétation (111-1, 330-4) |
| Provision d'invalidité en attente (passage) | 143-12, 1. (« dites pour rentes en attente ») | PSAP | 600-4 (flux) et 600-2 | 143-12, 2. | 143-11 | établi |
| Tardifs de l'incapacité | 143-10 (« sinistres survenus mais non déclarés ») ; 333-4, compte 332 | PSAP, sous-compte des tardifs | — | **interprétation** : 143-12, 2. si l'on tient les sinistres survenus non déclarés pour « en cours », sinon aucun taux prescrit | 143-11 | rattachement établi pour les entreprises ; incertain pour mutuelles et IP |
| Rentes d'invalidité en service | 143-12, 1., 2e point | PSAP (décision interprétation 3 du 07/11) | 600-2 ; **aucune table de mortalité prescrite par 143-12** | 143-12, 2. ; inflation 2 % seulement dans le cas du 3. | 143-11 | établi |
| Rentes d'invalidité à constituer | 143-12, 1., 2e point ; R343-7, 4° (« capitaux constitutifs des rentes non encore mises à la charge ») | PSAP | 600-2 | 143-12, 2. | 143-11 | établi (R343-7 lu le 07/11) |
| Maintien de la garantie décès | Évin 7-1, al. 2 (aucune catégorie désignée) | provision mathématique vie de référence (R343-3, 1°) ou PSAP par l'option du plan (M82) | — (relève d'`actuary`) | référence : 142-3 (taux au plus égal au tarif ; A132-1 ; CSS A932-3-1) ; option : 143-12, 2. | option : 143-11 | texte établi ; portée I1 à I3 **interprétation** |
| Portabilité | CSS L911-8 (maintien gratuit, douze mois au plus) | **non sourcé** : aucun texte de provision propre ; sinistres survenus en portabilité → règle de leur poste ; risque futur gratuit → interprétation (PREC, R343-7, 3°, et 143-7 en non-vie, sans actualisation) | — | selon le poste | selon le poste | interprétation (`actuary`) |
| (143-2) | rentes des risques du 3° de L310-1 | provision mathématique des rentes | 600-5 | 60 % + 10 pb, plafond 3,5 % | — | aucun poste de B5 (L310-1 non relu) |

# Questions

**Pour `actuary`** (étape 0b-1)
1. Tardifs de l'incapacité : le plafond de 143-12 s'applique-t-il à la valorisation actualisée du coût des sinistres survenus non déclarés ?
2. Portabilité : quel poste et quelle famille pour le risque futur couvert gratuitement ?
3. Rentes d'invalidité : 143-12 ne prescrit aucune table de mortalité. La loi 600-2 suffit-elle (maintien global), et une décomposition par cause est-elle nécessaire, avec 600-4 publiée à part ?
4. Lien entre la cohorte de 600-3 et celle de 600-4 : convention à déclarer en 0b-2.

**Pour le mainteneur**
5. Trancher I1, I2 et I3 (avis : (a), sans portée, (a)), au visa 0d-1.
6. Demande écrite de licence au webmestre de l'ANC (#9).
7. Création de l'issue proposée et dépôt des commentaires proposés ci-dessous.

# Propositions (non faites)

**Issue proposée** : « ADR 0009, CONTEXT.md, E2.8 : la TD 88-90 (ANC 600-5) relève de 143-2, non de 143-12 ; règle de 143-12 incomplète » (`documentation`, `needs-triage`). Corps : 143-12 ne renvoie qu'aux art. 600-2, 600-3 et 600-4 ; 600-5 n'est cité que par 143-2. À corriger : ADR 0009, point 4 (annotation) ; `CONTEXT.md:120` ; E2.8 (`docs/exigences.md:30`, parenthèse ambiguë). La règle de 143-12, 2. citée (ADR 0009, point 6 ; `CONTEXT.md:135` ; feuille de route, P0.8) omet la clause du taux moyen négatif ; l'inflation de 2 % (3.) et les exclusions (emprunteur, 3° de L310-1) ne sont citées nulle part. L'exemple IR4 sous 143-12 (doctrine) écrit la forme de 143-2 : le règlement prime. Effet sur une provision : nul.

**Commentaires proposés** : #13 (arrêt de 2023 lu directement ; IR4 confirmée ; causes de sortie non décomposées dans 600-2 et 600-3, passage publié à part dans 600-4) ; #14, point 4 (I1 à I3 avec les extraits) ; #166 (paraphrase conforme, réserve levée) ; #9 (contradiction des mentions de l'ANC) ; #23 (non bloquant pour B5).

# Manques (non lus)

L310-1 et R343-7 (relecture) ; CSS L931-1, R931-10-x et A931-10-9 ; Mutualité L111-1, R212-x et A212-9 ; articles et annexe de l'arrêté du 24/12/2010 (millésime) ; JO de l'homologation du règlement n° 2015-11 ; fac-similé du JO du 18/07/2001 ; loi n° 78-17 ; empreintes des archives LEGI et JORF (téléchargements inachevés).
