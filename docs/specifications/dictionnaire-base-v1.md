# Dictionnaire de la base brute fictive — v1 (décès, arrêt de travail, garanties liées)

> *Rédigé par l'agent actuary-approfondi (IA) le 7 novembre 2026 (issue #16, branche `claude/socle-donnees`). Révisé le 7 novembre 2026 par l'agent actuary (IA) sur les décisions du mainteneur du même jour relatives à l'avis P13 (filiation avec le dictionnaire double effet de `docu_actu`). Révisé le 8 novembre 2026 par l'agent actuary (IA) sur l'issue #30 et les décisions du mainteneur du même jour (version `1.4`). Révisé le 8 novembre 2026 par l'agent actuary (IA) sur l'issue #31 et les décisions du mainteneur du même jour relatives à la question 5d (version `1.5`). Révisé le 18 novembre 2026 par la session principale (IA) de la branche `claude/transcription-dictionnaire-1-6` (Bdr-b2, PR #165) : transcription du projet de dictionnaire `1.6` visé (`docs/specifications/projet-dictionnaire-1.6.md`, M516) et de son erratum visé (§ 11 du projet, M654 à M672), dans le plan de commits décidé (M673 à M683) et selon la spécification du module `donnees` v1.9 visée (M679, M684 à M689) (version `1.6`). Statut : version `1.6` **visée** par le mainteneur le 18 novembre 2026 (M694) ; version `1.5` **visée** par le mainteneur le 8 novembre 2026 (M146) ; version `1.4` **visée** par le mainteneur le 8 novembre 2026 (M139) ; versions `1.0` à `1.3` **visées** par le mainteneur le 7 novembre 2026 (E2.2, M17). Points visés le 7 novembre 2026 : recommandations de P1 à P4, P7, P11, P12, P15 et P16 ; P14 sous sa forme reformulée (§ 3, T6) ; P13 soldé par l'annexe A. Visa global : 7 novembre 2026.*
>
> *Historique des versions :*
> - *`1.0` : visée par le mainteneur le 7 novembre 2026 (visa global, #16) ;*
> - *`1.1` : visée par le mainteneur le 7 novembre 2026 ; amendement T1 (M86, #14 : `taux_technique_tarif` requis pour les garanties collectives liées, défaut D03h) et corrections d'attribution (rattachements des postes : interprétations 1 à 4 de #14, M81 à M84 ; indicateur A132-1 : M85 ; P10 soldé par la lecture de `regulatory`, point 7 de #14) ;*
> - *`1.2` : visée par le mainteneur le 7 novembre 2026 ; P18 soldé par la lecture de `regulatory` du 7 novembre 2026 (conditions d'emploi des données du contrat frais de santé couplé, § 3, T20, et § 11), sans changement de table, de colonne ni de défaut.*
> - *`1.3` : visée par le mainteneur le 7 novembre 2026 ; correction d'une incohérence relevée par `actuary-approfondi` au recensement de #20 : le domaine de `extraction.version_dictionnaire` (§ 3, T1) restait à `1.1` ; il vaut désormais la version de l'en-tête. Texte seul, sans changement de table, de colonne ni de défaut (M103).*
> - *`1.4` : visée par le mainteneur le 8 novembre 2026 (M139) ; corrections relevées à la transcription en CSV (#18), issue #30, et décisions du mainteneur du 8 novembre 2026 (points 2, 6 et 8 de #30) : domaine de `affiliations.date_saisie` (borne tronquée remplacée) ; `mise_a_jour` (§ 4) : seule `source_information` est requise, justificatif attendu ; tables de D03g (`designations`, `ayants_droit_sante`) et de D04b (`evaluations_gestion`, § 7.5) complétées ; annexe A.1, rangée T2 : cible `garanties_souscrites` ; `ayants_droit_sante.fin_couverture` : futur admis ; sous-paramètres de D02c et de D10 nommés, absence du sous-cas (g) de D10 justifiée sans renumérotation ; clé étrangère composite de `affiliations.college` écrite ; § 1.2 : table inconnue refusée, `Date` stockée en double (point 9 de #30), champ `""` d'un CSV refusé à la lecture (avis d'`actuary` sur le module `lecture`, visa du mainteneur du 8 novembre 2026). Sans changement de table, de colonne ni de défaut (M103).*
> - *`1.5` : visée par le mainteneur le 8 novembre 2026 (M146) ; T1 : un autre nombre de lignes est un refus d'appel (M143) ; issue #31, décisions du mainteneur du 8 novembre 2026 sur la question 5d (option B, lecture L2 de la couche de lecture, lecture (a) de D09) : § 1.10 : portée d'un refus `R` (colonne ou table, refus induit par les clés étrangères ; colonne `F` refusée sans hypothèse par défaut ; table facultative refusée sans variante « sans ») ; § 9, D09 : refus `R`, la ligne comptée et identifiée ; § 2.1 : `victimes` absente avec `catastrophes` présente, refus `R` de `catastrophes` ; § 7.5 : écarts de type et de forme de `evaluations_gestion`, refus de la table seule ; § 1.2 et § 1.6 : la lecture ne convertit pas, ce qu'elle rend passe par le contrôle des types, qui refuse ; champ `""` d'un CSV rendu tel quel, hors domaine (lecture (ii) de M144) ; § 1.10 et § 10 : codes des contrôles de structure et septième CSV `controles.csv` (proposition (e) de l'ADR 0010, cinquième série, retenue par le mainteneur le 8 novembre 2026). Sans changement de table, de colonne ni de défaut (M103).*
> - *`1.6` : visée par le mainteneur le 18 novembre 2026 ; transcription du projet de dictionnaire `1.6` visé (M516) et de son erratum du 18 novembre 2026 visé (M654 à M672) : code de contrôle `vue_empechee` (P12, M182) ; colonne `garanties_souscrites.maintien_deces` (P6, M502, M666, M667 (arrêt Cass. 2e civ., 21 septembre 2023, n° 21-22.197, lu indirectement, statut `revue requise`)) ; colonnes `signalement` de `defauts.csv` et `traitement` de `controles.csv`, lignes de sous-cas D07a à D07c, D10a à D10h et D11a à D11c (P7, P8, P17, M503, M508, M660) ; alignements du § 1.10 et du § 9 (P9 à P11, P13 à P16) ; D03g étendu et défaut D03i (P18, M506) ; portée ligne d'un refus de valeur (#72, M507) ; D10b à l'arrêté, code `parente_posterieure`, D02b étendu à `prestations` (#83, M509, M685) ; D02a sous `H`, annexe B (#90, M510, M662) ; D11 étendu au collège (#81, M508, M657, M658, M669, M670, M671) ; portée de l'art. 143-3 du règlement ANC 2015-11 (#32, M501, M681) ; formes des valeurs `H` (M511, M664) ; chaîne faite de blancs (M655) ; domaine du collège (M656) ; points 7, 8 et 11 (v1.6, M335), point 7 (v1.7) et point 8 (v1.8, M611) du § 7 de la spécification du module `donnees` (QE-2, M654) ; décisions de transcription M690 à M693 (signalement vide d'une ligne parente, seuil `d07b_mois` nommé, traitements de D01b, statut de l'arrêt de 2023). Une colonne nouvelle, un défaut nouveau, des sous-cas lettrés et deux codes de contrôle nouveaux (M103 : nouvelle version visée).*
> - *Erratum du 27 novembre 2026 à la version `1.6`, en texte seul (#191 ; M315, M757, M759), rédigé par l'agent actuary (IA) à l'étape 0b-2 de la branche `claude/regles-v-trois-valeurs` (Bdr-b5, PR #220) et versé par la session principale (IA) : § 9, règles communes et tableau « Forme de la valeur des hypothèses `H` ». (1) Ligne D03c : le montant a la forme stricte de M315 et M757, `[0-9]+(\.[0-9]+)?`, au lieu de « montant décimal ≥ 0 », dont le « décimal » admettait un signe et un exposant ; c'est la forme que contrôle `lire_declarations()` (`.FORME_MONTANT_D03C`) et qu'écrit la spécification de B2 (§ 2.3 et § 5.9, erratum v1.0.21). (2) Le contrôle de la forme est écrit au présent (fait depuis #99 par `lire_declarations()`). (3) Liste par clé : « sans espace » devient « sans blanc au sens du § 1.6 », classe du domaine de `college` (§ 3, T4) ; une autre espace (U+00A0, U+202F…) n'est pas un blanc (option (a) de la question des blancs Unicode, statu quo écrit). Aucun CSV, aucune table, colonne, domaine ni défaut, aucun comportement du moteur ne change ; version inchangée, par exception à M103 ; **décisions du mainteneur du 27 novembre 2026 (option (a) des blancs Unicode, erratum en place par exception à M103, M830)**.*
> - *Erratum du 29 décembre 2026 à la version `1.6`, en texte seul (#443 ; spécification de B6b, § 14, texte d'`actuary-approfondi`), versé par la session principale (IA) en fin de branche `claude/double-effet-ouverture` (B6b, PR #444) : § 8, table de couverture, ligne « Double effet » : `sinistres` cite aussi `iad`, `date_survenance` et `date_declaration` ; `assures` et les dossiers `deces` ajoutés. Aucune table, colonne, défaut ni version ne change.*

Version du dictionnaire : `1.6`. C'est la valeur attendue dans `extraction.version_dictionnaire`.

## 0. Objet, portée, statut

Ce dictionnaire spécifie la base brute fictive de la v1. Il couvre le décès (capital décès collectif et individuel, rentes de conjoint et d'éducation, double effet, capitaux non réclamés) et l'arrêt de travail (incapacité, invalidité, passage, invalidité en attente, maintien de la garantie décès, portabilité). Il fixe :

- les tables, les colonnes, leurs types R, leurs domaines, les clés et les conventions (E2.1, E2.2) ;
- les dates de saisie et la vue à une date (E2.6) ;
- la forme de l'évaluation de gestion par dossier (M68) ;
- la liste amendée des défauts de données, avec le traitement du moteur et le paramètre d'intensité du simulateur (E2.4, M69).

C'est un **contrat partagé** (`docs/agents/routage.md`, § 4.2). Le simulateur le produit, le module `donnees` le contrôle, les familles de calcul et les règles comptables le lisent. Toute modification passe par une nouvelle version visée.

**Ce qu'il ne fixe pas :**

- les méthodes (recensement des méthodes, E2.16) ;
- la loi vraie et le format des jeux simulés (issue « module `simulation` » de B1 et ADR de forme) ;
- les hypothèses du plan de calcul (E2.20) ;
- le rattachement des postes aux provisions et la règle de taux par poste (#14) ;
- les textes non établis (#13).

La base ne porte **aucune provision inscrite** (Q5 ; ADR 0008, point 8). Elle ne contient **aucun champ dérivé** : ni âge, ni ancienneté, ni état courant d'un sinistre ou d'un dossier, ni montant en vigueur, ni triangle (ADR 0008, options écartées).

**Sources.**
- Exigences : E1.5, E2.1 à E2.6, E2.14, E2.20, E4.4, E4.9.
- ADR 0005 et 0008 ; `CONTEXT.md`.
- Entretien de cadrage : Q5, Q6, Q17, Q18, Q22, Q30, A4, G5, G19.
- Décisions du mainteneur : M17, M33, M63, M68, M69, M71 ; décisions du 7 novembre 2026 sur l'avis P13 (intégration des corrections B1, B2, M1 à M10, m1 à m9 ; option (a) pour les désignations et les ayants droit santé) ; décisions du mainteneur du 7 novembre 2026 sur #14 : M81 à M84 (interprétations 1 à 4, rattachements des postes), M85 (indicateur A132-1 dès la v1), M86 (décision T1 : taux du tarif requis, défaut D03h) ; lecture de `regulatory`, point 7 de #14 (P10).
- Issue #14.
- Dictionnaire consolidé de la base brute fictive du guide double effet de `docu_actu` (`docs/specifications/dictionnaire-base-double-effet.md`, visé par son mainteneur le 1er novembre 2026, M135), source de la filiation (M17).

La filiation avec le dictionnaire double effet de `docu_actu` (douze tables, M17) est établie table à table en annexe A ; chaque colonne non reprise y a son motif.

## 1. Conventions

### 1.1 Noms

Les noms de tables et de colonnes sont en minuscules, sans accents, avec des mots séparés par `_` (E4.1, A5). La liste de `data.frame` passée à `calculer_provisions()` est nommée par les noms de tables du § 2 (E4.4). Il y a un fichier CSV par table, nommé `<table>.csv`.

### 1.2 Types, fichiers, colonnes

**Types.** Cinq types R : `character`, `integer`, `numeric`, `Date`, `logical`. La couche de lecture ne convertit pas ; ce qu'elle rend passe par le contrôle des types, qui refuse une colonne d'un autre type, sans conversion (E2.5, E4.4). Une `Date` est stockée en double ; une `Date` stockée en entier est refusée, sans conversion. Le module `donnees` contrôle les types une seconde fois, parce que le moteur peut recevoir des `data.frame` construits sans la couche de lecture.

**Format CSV :**
- UTF-8 sans marque d'ordre ;
- séparateur de champs : virgule ; séparateur décimal : point ;
- guillemets doubles pour les chaînes ;
- en-tête égal aux noms des colonnes ;
- `Date` au format `AAAA-MM-JJ` ; `logical` en `TRUE` / `FALSE`.

**Règles sur les tables et les colonnes :**
- Une table inconnue du dictionnaire (absente du § 2.1) est refusée.
- Une colonne obligatoire (`O`) ou conditionnelle (`C`) absente entraîne le refus de la table.
- Une colonne facultative (`F`) peut être absente ; c'est l'équivalent d'une colonne entièrement manquante.
- Une colonne inconnue du dictionnaire est refusée (proposition, § 11, P7).
- L'ordre des colonnes est libre. L'ordre des lignes ne porte aucune information et le moteur ne s'en sert pas.

### 1.3 Identifiants

- Les identifiants sont des `character` **opaques** : le moteur n'interprète ni leur forme ni leur ordre.
- Ils sont uniques dans leur table et jamais réutilisés, sauf dans `famille`, dont la clé est (`id_membre`, `date_saisie`) : une correction d'un membre est une nouvelle ligne de même `id_membre` (§ 3, T8).
- Le simulateur emploie des préfixes pour la lecture humaine, sans valeur de contrôle : `AD` adhérent, `CT` contrat, `GS` garantie souscrite, `AS` assuré, `AF` affiliation, `ME` membre de la famille, `SI` sinistre, `DO` dossier, `BE` bénéficiaire, `RE` rente, `EV` événement, `PR` prestation, `CO` cotisation, `CA` catastrophe, `VI` victime, `EG` évaluation de gestion, `DS` désignation, `AY` ayant droit santé.
- Une clé étrangère non manquante et non vide doit exister dans la table qu'elle référence ; sinon, c'est le défaut D04. Une clé vide garde son seul code `chaine_vide` (§ 1.6).
- Dans une clé composite, un manquant d'une composante dont l'absence est une valeur (colonne `C` hors condition, `F`, ou manquant traité par un défaut de la liste) compte comme une valeur ; une composante dont l'absence est refusée, ou vide (chaîne `""`, code `chaine_vide`, § 1.6), n'identifie aucune ligne et n'entre pas dans la détection D01a.

### 1.4 Dates

- Type `Date`, sans heure. L'instant d'une date dans l'année et le calcul des durées sont des **conventions du plan** (E2.20).
- Les périodes (`debut_*`, `fin_*`) ont leurs **bornes incluses** : du 1er janvier au 31 mars s'écrit `2026-01-01` / `2026-03-31`. Leur durée en jours vaut fin − début + 1.
- **Borne basse** de toute date : le `1901-01-01` inclus. Ce jugement d'expert écarte les sentinelles usuelles `1900-01-01` et `1899-12-30`.
- **Borne haute** : `extraction.date_extraction`, sauf pour les colonnes marquées **« futur admis »** : fins de période couverte, termes et fins contractuels, dates d'effet des événements programmables (§ 4).
- **Aucune date de saisie n'est postérieure à la date d'extraction** (`CONTEXT.md`, « Date d'extraction »).
- Le sens d'un manquant est fixé colonne par colonne :
  - **ouverte** : la fin n'est pas survenue ;
  - **non survenue** : par exemple un sinistre non encore instruit ;
  - **inconnue** : c'est alors un défaut de données.

  Une date sentinelle de fin ouverte (`9999-12-31`) est hors domaine.

### 1.5 Montants, taux, âges, durées

**Montants.**
- En euros (`numeric`), non arrondis par le moteur.
- Il s'agit du montant à la charge de l'organisme d'assurance, brut de réassurance (E1.6), avant les prélèvements sociaux et fiscaux retenus à la source.
- Ils sont positifs, sauf mention contraire (régularisations et annulations signées).

**Unités.**
- capital : € ;
- rente : € par an (montant annuel ; l'arrérage en est la part de la périodicité) ;
- indemnité journalière : € par jour calendaire ;
- salaire de référence : € par an.

**Taux.** En fraction décimale, jamais en pour cent : `1.5` vaut 150 % de l'assiette, `0.0175` vaut 1,75 %.

**Âges et durées des paramètres.**
- Ce sont des nombres entiers : en années pour les âges, en jours ou en mois selon le nom du paramètre.
- Leur lecture est une **convention du plan** (`conventions$age`, liste fermée de la spécification du module `donnees`, § 5.2), jamais une règle du dictionnaire. Exemple de convention possible pour les rentiers : la date de naissance reportée au 31 décembre le plus voisin. L'art. 143-3 du règlement ANC 2015-11 prescrit ce report pour le seul calcul de la provision mathématique des rentes mentionné à l'art. 143-2 (rentes d'incapacité et d'invalidité issues de contrats d'assurance couvrant des risques visés au 3° de l'art. L310-1 du code des assurances). Aucun poste de la v1 n'en relève : son emploi en v1 est une convention retenue par analogie (jugement d'expert, M151). Lecture de `regulatory` sur le recueil ANC « Secteur de l'assurance », version en vigueur au 1er janvier 2025, consolidation (SHA-256 `0d7fb3c8…e9319766`), rendu graphique, p. 21-22 imprimées, 18 novembre 2026.
- La base ne contient aucun âge ni aucune ancienneté : ils se calculent à partir des dates.

### 1.6 Manquants

- En R, un manquant est `NA`. En CSV, **le champ vide est le seul marqueur** de manquant. Un champ `""` (guillemets sans contenu) n'est pas un champ vide : c'est une chaîne vide, que la lecture rend telle quelle : hors domaine (refus `R` de portée ligne, code `chaine_vide`, § 1.10) ; dans une colonne déclarée d'un autre type que `character`, la colonne reste en texte et relève de `type_incompatible`. Une chaîne vide ne reçoit que le code `chaine_vide` ; elle n'est, pour les autres règles de sa colonne, ni une valeur présente ni un manquant.
- Une chaîne faite seulement de blancs (espace U+0020, tabulation U+0009, saut de ligne U+000A, tabulation verticale U+000B, saut de page U+000C, retour chariot U+000D) est une chaîne vide au sens du présent paragraphe : même code `chaine_vide`, même règle ; pour une clé, celle de la clé manquante (§ 1.3). Une valeur qui contient un autre caractère est lue telle quelle, blancs compris : le moteur ne retire aucun blanc et compare les identifiants caractère pour caractère.
- Aucune valeur sentinelle n'en tient lieu (`0`, `-`, `inconnu`, `NULL`) : une sentinelle est une valeur, contrôlée contre le domaine.
- Dans un `data.frame` reçu directement, la chaîne `""` n'est pas un manquant : elle est hors domaine.

### 1.7 Caractère obligatoire (colonne « Obl. »)

- **`O` (obligatoire)** : un manquant est un défaut de la liste si la colonne y figure (§ 9), un refus sinon.
- **`C` (conditionnelle)** : la colonne est obligatoire sous la condition écrite dans le domaine et doit être manquante hors de cette condition. Une valeur présente hors condition est hors domaine, donc refusée.
- **`F` (facultative)** : un manquant est sans effet sur les contrôles, et la colonne peut être absente.

Pour un paramètre facultatif du § 5, le sens de l'absence est écrit dans sa ligne.

### 1.8 Statut de saisie (colonne « Saisie », E2.6)

| Code | Signification | Effet en vue à une date A |
|---|---|---|
| `S` | Date de saisie : date à laquelle l'information entre dans la base. | Gouverne la visibilité de la ligne, ou de la partie de ligne qu'elle date. |
| `L` | Valeur figée à la saisie de la ligne ; jamais modifiée ensuite (une modification est une nouvelle ligne : événement, régularisation). | Connue dès que la ligne est visible. |
| `V` | Date qui vaut date de saisie de sa propre information (émission, mouvement, instruction). | Connue à A si et seulement si elle est ≤ A. |
| `E` | Valeur écrasée à l'extraction (attribut d'un contrat, d'un adhérent, d'un assuré, d'une affiliation). | La vue à une date retient la valeur extraite ; cette limite est restituée dans le rapport figé (E2.6). |
| `P(x)` | Valeur rattachée à la date de saisie `x` de la même ligne. | Connue à A si `x` ≤ A. |

### 1.9 Contenu de l'extraction

La **fenêtre d'historique** va de `extraction.debut_historique` à `extraction.date_extraction` ; elle couvre dix ans en v1 (E2.3). L'extraction contient :

1. les contrats en vigueur à un moment de la fenêtre, leurs adhérents, et leurs garanties souscrites et paramètres pour toutes les versions qui chevauchent la fenêtre ;
2. les affiliations en cours à un moment de la fenêtre, ainsi que, pour chaque sinistre extrait, l'affiliation en cours à sa survenance ; et les assurés de ces affiliations, des contrats individuels et des sinistres ;
3. tout sinistre déclaré dans la fenêtre, et tout sinistre déclaré avant dont un dossier n'est pas clos au début de la fenêtre (le **stock** : rentes en service, arrêts en cours, capitaux dus, survenances antérieures à la fenêtre comprises, E2.3). Chaque sinistre extrait vient **avec tous ses événements depuis la survenance**, parce que l'ancienneté dans l'état entre dans la loi de maintien. Il vient aussi avec ses dossiers, ses rentes, ses bénéficiaires et les membres de la famille connus ;
4. les prestations réglées dans la fenêtre, et seulement celles-là : les triangles de paiements ne couvrent donc que les années de survenance de la fenêtre ;
5. les mouvements de cotisations datés dans la fenêtre ;
6. les catastrophes survenues dans la fenêtre et leurs victimes (tables facultatives) ; les évaluations de gestion saisies dans la fenêtre (table facultative) ;
7. les désignations de bénéficiaires et les périodes de couverture des ayants droit santé des affiliations extraites (tables facultatives), avec leurs lignes antérieures à la fenêtre.

### 1.10 Traitements

Chaque contrôle et chaque défaut a un traitement unique, pris parmi quatre (E2.4, E2.5, E2.20, M71). **Aucune correction silencieuse** : le moteur ne modifie jamais une donnée.

| Code | Traitement | Déclaration du plan | Sans déclaration |
|---|---|---|---|
| `R` | **Refus strict** : l'extraction est à reprendre. | Aucune ne permet de poursuivre. | Arrêt des postes qui lisent la table ou la colonne (E2.5) ; pour un refus de portée ligne, des seuls postes dont une unité lit une ligne refusée (portée d'un refus `R`, ci-dessous) ; avec le motif, le nombre de lignes et les dix premiers identifiants. |
| `X` | **Exclusion déclarée** : lignes écartées, comptées, listées par motif. L'**enjeu** est restitué par motif et par poste : nombre de dossiers et derniers montants connus (E2.5). Aucune exclusion `X` d'une valeur illisible ou hors domaine n'est admise en v1 : ces valeurs relèvent de `R`. D03i et D03g portent sur des **manquants**. | Par motif **et par famille de calcul** (engagement, triangle, risque en cours, règle comptable) : `exclure` ou `conserver` (`conserver` vaut signalement). | Refus qui nomme la règle manquante. |
| `H` | **Hypothèse par défaut** : valeur ou règle appliquée dans le calcul seulement, données intactes, comptée par motif. C'est un jugement d'expert documenté dans la fiche de calcul (motif, alternative écartée, effet chiffré). | Par motif et **par référentiel** : prudente en comptes sociaux, centrale en meilleure estimation (E2.20, M71). | Refus qui nomme l'hypothèse manquante. |
| `S` | **Signalement** : compté et listé dans le résultat, sans effet sur le calcul. | Aucune, sauf pour un motif à signalement `alternatif` (§ 9), où le signalement se déclare par référentiel sous la valeur réservée `signalement` de `hypotheses`, seule ligne de son couple (motif, référentiel). | — |

**Exclusions en cascade.** Exclure un sinistre exclut, dans la même famille de calcul, ses dossiers, rentes, bénéficiaires, événements, prestations et évaluations. L'enjeu restitué couvre toute la cascade. Une anomalie qui n'a pas de traitement dans la liste du § 9 est un refus (ADR 0008, point 5).

**Portée d'un refus `R`** (décision du mainteneur du 8 novembre 2026, question 5d ; version `1.6` : #72, M507). Un refus `R` porte sur une ligne, une colonne ou une table ; la ligne en est l'unité de compte et d'identification (motif, nombre de lignes, dix premiers identifiants) :
- refus d'une valeur identifiée par ligne sur une colonne ordinaire (`manquant_obligatoire`, `hors_domaine`, `chaine_vide`, date hors bornes D02c, signe d'un montant D09, et tout refus `R` d'une colonne ordinaire dont le constat désigne des lignes) : portée **ligne**, pour le calcul comme pour la vue. La valeur refusée est inconnue sur sa seule ligne. Un poste est arrêté, avec le motif du refus et l'identifiant de l'unité, si et seulement s'il lit la colonne et qu'au moins une ligne refusée est lue pour une de ses unités (rattachée par des clés connues), ou que son rattachement à une unité n'est pas déterminé (lecture de Kleene : rattachement qui dépend d'une valeur inconnue) ; sinon il est calculé, et le refus reste au bilan. Une composante de l'enjeu n'est inconnue (cause : le motif du refus) que si elle lit une valeur refusée. Les règles B et V qui lisent la colonne restent non exécutées, de cause le motif du refus ;
- refus de forme sur une colonne ordinaire (`type_incompatible`), dont le constat ne désigne pas de lignes : portée **colonne** ; seuls les postes qui lisent la colonne sont arrêtés ;
- refus sur une colonne de clé primaire ou étrangère (dont D01a), colonne `O` ou `C` absente, colonne inconnue : portée **table** ;
- D10a et D10h : portée **table** de la table fille qui porte l'incompatibilité (`dossiers`, `rentes`, `prestations`, `victimes`) ;
- **vue empêchée** : à un arrêté antérieur à l'extraction, la table dont la vue ne se construit pas parce qu'une colonne lue par la vue est illisible par sa forme est refusée sous le code `vue_empechee`, de portée **table**, avec la colonne pour origine ; aucune déclaration ne le lève ;
- **refus induit** : le refus d'une table entraîne, de proche en proche, celui des tables dont une clé étrangère la vise ; il est enregistré avec son origine ;
- une colonne `F` refusée n'est pas une colonne absente (§ 1.2) : elle ne déclenche aucune hypothèse par défaut ;
- une table facultative refusée n'est pas une table absente : elle n'est pas remplacée par la variante « sans » de la méthode qui la lit.

**Codes des contrôles de structure** (liste fermée, distincte des défauts du § 9 et des motifs de refus d'appel ; forme lisible par machine : `controles.csv`, § 10). Chaque anomalie qui n'est pas un défaut du § 9 s'enregistre au bilan sous l'un de ces codes.

| Code | Objet | Détection | Portée | Motif de refus d'appel | Traitement |
|---|---|---|---|---|---|
| `colonne_absente` | Colonne `O` ou `C` du § 3 absente de sa table (§ 1.2) | exacte | table | `colonne_absente` | R |
| `colonne_inconnue` | Colonne absente du § 3 (§ 1.2, P7) | exacte | table | `colonne_inconnue` | R |
| `type_incompatible` | Colonne d'un autre type que son type déclaré, dont une colonne restée en texte parce qu'une valeur au moins ne se lit pas dans son type, et une `Date` stockée en entier (§ 1.2) | exacte | colonne, ou table pour une colonne de clé | `type_incompatible` | R |
| `manquant_obligatoire` | Manquant dans une colonne `O` qui n'a pas de défaut au § 9, ou dans une colonne `C` sous sa condition (§ 1.7) ; manquant dans une colonne `O` de clé primaire | exacte | ligne, ou table pour une colonne de clé | — | R |
| `hors_domaine` | Valeur hors du domaine de sa colonne (modalité, borne, sentinelle, valeur `C` présente hors condition : § 1.6, § 1.7), hors des cas qui ont un défaut au § 9 | exacte | ligne, ou table pour une colonne de clé | — | R |
| `chaine_vide` | Chaîne `""`, ou faite seulement de blancs (§ 1.6), dans une colonne `character`, lue d'un CSV ou reçue dans un `data.frame` : valeur hors domaine (§ 1.6) | exacte | ligne, ou table pour une colonne de clé | — | R |
| `chevauchement` | Versions d'une même garantie et d'un même collège qui se chevauchent (§ 3, T4) ; paliers d'un même paramètre qui se chevauchent (§ 3, T5) | exacte | table | — | R |
| `table_conditionnelle_absente` | `victimes` absente alors que `catastrophes` est présente (§ 2.1) : refus de `catastrophes` | exacte | table | — | R |
| `refus_induit` | Table dont une clé étrangère vise une table refusée ; l'origine est enregistrée | exacte | table | — | R |
| `vue_empechee` | À un arrêté antérieur à l'extraction, table dont la vue ne se construit pas parce qu'une colonne lue par la vue (colonne de visibilité de la ligne, § 6, ou colonne lue par une règle de la vue : D02b, D03g) est illisible par sa forme (`colonne_absente`, `colonne_inconnue`, `type_incompatible`) ; l'origine enregistrée est la colonne « table.colonne » ; jamais produit à l'arrêté égal à l'extraction ; les tables filles reçoivent `refus_induit`, d'origine la table refusée | exacte | table | — | R |
| `somme_parts` | Somme des parts des bénéficiaires d'un dossier différente de 1 (§ 3, T11) : signalement | exacte | ligne | — | S |
| `parente_posterieure` | Ligne de `affiliations`, `garanties_souscrites` ou `cotisations` visible par sa propre date de visibilité, masquée parce qu'une ascendante dont la visibilité est une date d'effet (`contrats.date_effet`, `garanties_souscrites.date_effet`) est postérieure à l'arrêté (§ 6, règle 1) : signalement, sans effet sur la vue | exacte | ligne | — | S |

Renvois au § 9, sans code de contrôle : doublon de clé primaire, D01a ; clé étrangère orpheline, D04a et D04b (clé composite de `affiliations.college` comprise) ; date hors bornes, D02c ; signe d'un montant contraire au domaine, D09 ; garantie incompatible ou victime d'un autre assuré, D10a et D10h. Ne sont pas des codes de contrôle mais des refus d'appel : une anomalie de la table `extraction`, une table inconnue, une table obligatoire absente. Une table facultative refusée porte le code de sa cause. Un contrôle qu'un refus empêche est un contrôle non exécuté, non une anomalie.

## 2. Vue d'ensemble

### 2.1 Tables

| N° | Table | Objet | Clé primaire | Clés étrangères | Table | Visibilité en vue à une date |
|---|---|---|---|---|---|---|
| T1 | `extraction` | Métadonnées de l'extraction (une ligne) | — | — | O | — |
| T2 | `adherents` | Adhérents des contrats collectifs | `id_adherent` | — | O | E |
| T3 | `contrats` | Contrats collectifs et individuels, et leur gestionnaire des sinistres | `id_contrat` | `id_adherent`, `id_assure` | O | E, fin en `S` |
| T4 | `garanties_souscrites` | Garanties d'un contrat, par collège et par version | `id_garantie_souscrite` | `id_contrat` | O | E |
| T5 | `parametres` | Paramètres numériques des garanties souscrites (format long) | (`id_garantie_souscrite`, `parametre`, `categorie_invalidite`, `age_min`) | `id_garantie_souscrite` | O | E |
| T6 | `assures` | Assurés | `id_assure` | — | O | E |
| T7 | `affiliations` | Liens datés d'un assuré à un contrat collectif | `id_affiliation` | `id_assure`, `id_contrat`, (`id_contrat`, `college`) | O | S |
| T8 | `famille` | Conjoints et enfants connus d'un assuré, constatés à l'instruction d'un sinistre, et leurs corrections | (`id_membre`, `date_saisie`) | `id_assure`, `id_sinistre`, `id_assure_membre` | O | S |
| T9 | `sinistres` | Une ligne par sinistre | `id_sinistre` | `id_assure` | O | S |
| T10 | `dossiers` | Un dossier par sinistre et par garantie déclenchée (G19) | `id_dossier` | `id_sinistre`, `id_garantie_souscrite` | O | S |
| T11 | `beneficiaires` | Bénéficiaires d'un dossier et leur part | `id_beneficiaire` | `id_dossier`, `id_membre` | O | S |
| T12 | `rentes` | Une ligne par rente (dossier × bénéficiaire) : en service, à constituer ou terminée | `id_rente` | `id_dossier`, `id_membre` | O | S |
| T13 | `evenements` | Journal daté des états des sinistres et des dossiers, et des montants de service | `id_evenement` | `id_sinistre`, `id_dossier`, `id_rente` | O | S |
| T14 | `prestations` | Paiements datés, avec leur période couverte | `id_prestation` | `id_dossier`, `id_rente` | O | S et V |
| T15 | `cotisations` | Mouvements de cotisations par garantie souscrite et période couverte | `id_cotisation` | `id_garantie_souscrite` | O | V |
| T16 | `catastrophes` | Événements à victimes multiples | `id_catastrophe` | — | F | S |
| T17 | `victimes` | Victimes recensées d'une catastrophe, déclarées ou non | `id_victime` | `id_catastrophe`, `id_assure`, `id_sinistre` | F (O si T16) | S |
| T18 | `evaluations_gestion` | Évaluations de gestion par dossier (M68) | `id_evaluation` | `id_dossier` | F | S |
| T19 | `designations` | Bénéficiaires nommés d'une désignation nominative d'une affiliation | `id_designation` | `id_affiliation` | F | S |
| T20 | `ayants_droit_sante` | Périodes de couverture des ayants droit du contrat frais de santé couplé | `id_ayant_droit` | `id_affiliation`, `id_assure_membre` | F | S |

`victimes` (T17) absente alors que `catastrophes` (T16) est présente : refus `R` de `catastrophes` (§ 1.10), et non refus d'appel.

**Liens entre tables :**
- `adherents` 1–n `contrats` 1–n `garanties_souscrites` 1–n `parametres` ;
- `contrats` 1–n `affiliations` n–1 `assures` ; un contrat individuel n–1 `assures` ;
- `assures` 1–n `famille` ; `sinistres` 1–n `famille` (membres constatés à l'instruction) ; `famille` n–1 `assures` par `id_assure_membre` (couple d'assurés) ;
- `assures` 1–n `sinistres` 1–n `dossiers` n–1 `garanties_souscrites` ;
- `dossiers` 1–n `beneficiaires` n–1 `famille` ; `dossiers` 1–n `rentes` n–1 `famille` ;
- `sinistres` 1–n `evenements`, chaque événement étant rattaché, selon son niveau, au dossier et à la rente ;
- `dossiers` 1–n `prestations` ; `garanties_souscrites` 1–n `cotisations` ;
- `catastrophes` 1–n `victimes` ; `dossiers` 1–n `evaluations_gestion` ;
- `affiliations` 1–n `designations` ; `affiliations` 1–n `ayants_droit_sante` n–1 `assures` par `id_assure_membre`.

### 2.2 Écarts à la liste d'E2.1 (visés le 7 novembre 2026 : 1 à 5, puis 6 et 7 au visa global)

1. **`extraction` est une table nouvelle.** La base porte elle-même sa date d'extraction, contre laquelle se contrôlent la date d'arrêté du plan et l'absence d'information postérieure.
2. **« Garanties souscrites et leurs paramètres » devient `garanties_souscrites` + `parametres`.** Les paramètres numériques passent en format long : paliers par âge de la rente d'éducation, taux par catégorie d'invalidité. Ce format s'étend aux jalons suivants sans ajouter de colonne, et garde le typage parce que toutes les valeurs y sont `numeric`.
3. **« Famille et bénéficiaires » devient `famille` (les personnes) + `beneficiaires` (le lien entre un dossier et une personne, avec sa part).** Un même enfant peut être bénéficiaire de plusieurs dossiers : rente d'éducation, double effet.
4. **« Rentes en service » devient `rentes`.** Une table d'état à l'extraction serait un champ dérivé, écrasé, et inutilisable en vue à une date. L'état « en service » à une date se reconstitue des événements : `ouverture_service`, `suspension`, `fin_service` (§ 4). Le montant en vigueur se reconstitue de `ouverture_service` et `modification_montant`. Une rente créée sans ouverture de service est une rente à constituer. Le stock à la date d'extraction (E2.3) s'y trouve, survenances antérieures à la fenêtre comprises.
5. **L'« évaluation de gestion par dossier, colonne facultative » devient une table facultative datée, `evaluations_gestion`** (§ 7). Une colonne non datée ne permettrait ni la vue à une date ni le triangle des évaluations de gestion (relecture d'`actuary` du 7 novembre 2026, R2).

6. **Deux tables facultatives reprises du double effet : `designations` et `ayants_droit_sante`** (décision du mainteneur du 7 novembre 2026, option (a) de l'avis P13). Elles portent l'information de famille des assurés vivants (désignation nominative, ayants droit du contrat frais de santé couplé) que lit l'approche par tête ; toute méthode qui les lit fonctionne sans elles. Les conditions d'usage des données santé sont établies au § 11, P18 (version 1.2).
7. **Conventions de filiation avec le double effet** (annexe A) :
   - un contrat de branche ou multi-employeurs s'écrit, en v1, comme un contrat par adhérent, chacun portant les mêmes garanties souscrites et paramètres ;
   - le sexe et la date de naissance du décédé n'ont qu'une source, `assures` ; le contrôle de cohérence entre la déclaration et l'affiliation, que permettait la seconde source du double effet, n'est pas repris ;
   - la modalité de sexe `H` du double effet devient `M` ;
   - les montants et les taux en pour cent du double effet deviennent des fractions (§ 1.5).

Les écarts 1 à 5 sont visés par le mainteneur le 7 novembre 2026 (§ 11, P1) ; E2.1, l'ADR 0008 (point 1) et l'entrée « Évaluation de gestion » de `CONTEXT.md` sont à mettre en accord. Les écarts 6 et 7 sont visés avec le dictionnaire (visa global du 7 novembre 2026).

### 2.3 Couverture des données exigées par E2.1

| Donnée exigée | Où |
|---|---|
| Contrats, nature du contrat (E1.6) | `contrats.nature_contrat` |
| Adhérents, assurés, affiliations | T2, T6, T7 |
| Garanties souscrites et paramètres | T4, T5 |
| Famille et bénéficiaires | T8, T11 |
| Cotisations émises et encaissées par garantie et par période (A4, M33) | T15 (`nature_mouvement`, période couverte) |
| Sinistres : survenance, déclaration, instruction | T9 |
| Événements avec leur date de saisie | T13 |
| Dossiers, un par sinistre et par garantie déclenchée | T10 |
| Prestations payées avec leur période couverte | T14 |
| Rentes en service (stock à l'extraction) | T12 et T13 |
| Catastrophes et victimes | T16, T17 |
| Évaluation de gestion (M68) | T18 |
| Assiette (salaire de référence) | `garanties_souscrites.type_assiette`, `affiliations.salaire_reference` |
| Franchise | `parametres.franchise_jours`, `garanties_souscrites.type_franchise` |
| Catégorie d'invalidité | `evenements.categorie_invalidite` |
| Prestations de la sécurité sociale ou règle de complément | `evenements.montant_securite_sociale`, `garanties_souscrites.regle_complement` |
| Âge de fin de service des rentes | `parametres.age_fin_service`, et `fin_service` programmable (motif `retraite`) |
| Taux du tarif par contrat (M63 ; étendu aux garanties collectives liées par M86, décision T1, #14) | `garanties_souscrites.taux_technique_tarif` |
| Portabilité (E1.5) | `affiliations.type_affiliation = "portabilite"` |
| Gestion déléguée (mode de gestion des sinistres) | `contrats.gestionnaire`, `contrats.date_debut_gestion`, `sinistres.gestionnaire` |
| Information de famille des assurés vivants | `assures` (`situation_familiale`, `nombre_enfants_charge`, `date_situation_familiale`), `affiliations` (`designation`, `date_designation`, `sante_organisme`, `structure_cotisation_sante`), `adherents.sante_couplee`, T19, T20 |
| Clause double effet | `garanties_souscrites` (`conjoint_vise`, `versement_double_effet`, `non_remariage`, `prolongation_handicap`, `maintien_double_effet`), `parametres` (`double_effet`) |

## 3. Tables

Lecture des colonnes : Obl. et Saisie, voir § 1.7 et § 1.8 ; « Défauts » renvoie aux codes du § 9.

### T1. `extraction`

Une ligne exactement ; tout autre nombre de lignes est un refus d'appel (M143).

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `date_extraction` | Date | Date d'extraction ; ≥ toute date de saisie de la base | O | — | — |
| `debut_historique` | Date | < `date_extraction` | O | — | — |
| `type_organisme` | character | `societe_assurance`, `mutuelle`, `institution_prevoyance` | O | — | — |
| `version_dictionnaire` | character | `1.6` (version d'un autre dictionnaire : refus) | O | — | — |
| `devise` | character | `EUR` | O | — | — |

### T2. `adherents`

L'adhérent est l'entreprise ou la personne morale adhérente à un contrat collectif.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_adherent` | character | Identifiant | O | L | D01a |
| `secteur_activite` | character | Code opaque de secteur, pour la segmentation | F | E | — |
| `sante_couplee` | logical | Le contrat frais de santé de l'adhérent est assuré par le même organisme d'assurance | F | E | — |

### T3. `contrats`

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_contrat` | character | Identifiant | O | L | D01a |
| `nature_contrat` | character | `collectif_obligatoire`, `collectif_facultatif`, `individuel` | O | E | — |
| `id_adherent` | character | → `adherents` ; requis si collectif, manquant si individuel | C | E | D04b |
| `id_assure` | character | → `assures` ; requis si individuel (en v1, le souscripteur est l'assuré : P11), manquant si collectif | C | E | D04b |
| `date_effet` | Date | Date d'effet du contrat | O | E | D02a, D02c, D03i |
| `date_terme` | Date | Terme contractuel ; requis pour la garantie `deces` d'un contrat individuel temporaire ; futur admis | C | E | D02a |
| `date_fin` | Date | Fin effective (résiliation, non-renouvellement, terme, décès) ; manquant = en cours ; futur admis (résiliation notifiée pour une échéance à venir) | F | P(`date_saisie_fin`) | D02a |
| `motif_fin` | character | `resiliation_adherent`, `resiliation_organisme`, `non_renouvellement`, `terme`, `deces_assure`, `autre` ; requis si `date_fin` | C | P(`date_saisie_fin`) | — |
| `date_saisie_fin` | Date | Date de saisie de la fin (notification) ; requise si `date_fin` | C | S | D02b, D03g |
| `mois_echeance` | integer | 1 à 12 ; mois de l'échéance principale | O | E | — |
| `jour_echeance` | integer | 1 à 31, valide avec `mois_echeance` | O | E | — |
| `preavis_mois` | integer | 0 à 24 ; préavis de résiliation avant l'échéance, en mois | O | E | — |
| `tacite_reconduction` | logical | — | O | E | — |
| `gestionnaire` | character | Code opaque du gestionnaire des sinistres du contrat (`interne` ou code du délégataire) | O | E | — |
| `date_debut_gestion` | Date | Début du gestionnaire actuel ; ≥ `date_effet` | O | E | D02a |

La résiliation et ses dates servent au maintien de la garantie décès (loi n° 89-1009, art. 7-1 ; sa portée est le point 4 de #14). L'échéance, le préavis et la tacite reconduction servent aux limites du contrat. Le gestionnaire et sa date de début servent à segmenter les triangles et à repérer un changement de gestion, qui est une condition d'usage des méthodes de cadence ; le gestionnaire antérieur n'est pas historisé (limite restituée, § 6).

### T4. `garanties_souscrites`

Une ligne par contrat, garantie, collège et version de paramètres ; les versions d'une même garantie et d'un même collège ne se chevauchent pas.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_garantie_souscrite` | character | Identifiant | O | L | D01a |
| `id_contrat` | character | → `contrats` | O | E | D04b |
| `code_garantie` | character | `deces`, `rente_conjoint`, `rente_education`, `double_effet`, `incapacite`, `invalidite` | O | E | D10a |
| `college` | character | Code opaque du collège de personnel, sans blanc (§ 1.6), ni « ; », ni « = » ; `ensemble` s'il n'y a pas de collège (toujours `ensemble` pour un contrat individuel) | O | E | D04b |
| `date_effet` | Date | Début de la version | O | E | D02a, D03i |
| `date_fin` | Date | Fin de la version ; manquant = en vigueur ; futur admis | F | E | D02a |
| `type_assiette` | character | `salaire_reference` (taux appliqués à `affiliations.salaire_reference`), `forfait`, `capital_deces` (double effet : capital décès contractuel reconstitué de `parametres` et `affiliations.salaire_reference`, non le capital réglé) | O | E | — |
| `type_franchise` | character | `continue`, `discontinue` ; requis pour `incapacite` | C | E | — |
| `regle_complement` | character | `deduction_securite_sociale`, `forfaitaire` ; requis pour `incapacite` et `invalidite` | C | E | — |
| `type_rente_conjoint` | character | `viagere`, `temporaire` ; requis pour `rente_conjoint` | C | E | — |
| `option_iad` | logical | Versement anticipé du capital en cas d'invalidité absolue et définitive ; requis pour `deces` (P5) | C | E | — |
| `periodicite_prestation` | character | `annuelle`, `semestrielle`, `trimestrielle`, `mensuelle` ; requis pour `incapacite`, `invalidite`, `rente_conjoint`, `rente_education` | C | E | — |
| `terme_prestation` | character | `echu`, `a_echoir` ; mêmes garanties | C | E | — |
| `periodicite_cotisation` | character | `unique`, `annuelle`, `semestrielle`, `trimestrielle`, `mensuelle` | O | E | — |
| `taux_technique_tarif` | numeric | Taux du tarif, en fraction ; bornes de contrôle [−0,05 ; 0,10] (jugement d'expert) ; requis pour la garantie `deces` d'un contrat individuel, pour la garantie `deces` d'un contrat collectif dont `maintien_deces` vaut `TRUE`, et pour `rente_conjoint`, `rente_education` et `double_effet` (M86, décision T1, #14) ; manquant là où il est requis : défaut D03h | C | E | D03h |
| `table_tarif` | character | Identifiant de la table du tarif ; informatif, lu par le signalement seulement | F | E | — |
| `conjoint_vise` | character | `marie`, `marie_pacs`, `marie_pacs_concubin` : qualités de conjoint couvertes par la clause ; requis pour `double_effet` et `rente_conjoint` | C | E | — |
| `versement_double_effet` | character | `global`, `par_enfant` ; requis pour `double_effet` | C | E | — |
| `non_remariage` | logical | La garantie cesse au remariage du conjoint survivant ; requis pour `double_effet` et `rente_conjoint` | C | E | — |
| `prolongation_handicap` | logical | Enfant handicapé à charge sans limite d'âge ; requis pour `double_effet` et `rente_education` | C | E | — |
| `maintien_double_effet` | logical | La garantie décès maintenue (maintien et portabilité) comprend le double effet ; requis pour `double_effet` | C | E | — |
| `clause_type_beneficiaire` | character | `conjoint_enfants_heritiers`, `autre` : clause appliquée à défaut de désignation ; requis pour `deces` | C | E | — |
| `maintien_deces` | logical | La garantie `deces` de ce contrat collectif comporte une clause de maintien de la garantie décès en cas d'incapacité de travail ou d'invalidité, imposée par la loi n° 89-1009, art. 7-1, al. 1 (assurés ou adhérents garantis collectivement dans les conditions de son art. 2, dans le cadre d'un ou de plusieurs contrats, conventions ou bulletins d'adhésion à un règlement comportant la couverture des risques décès, incapacité de travail et invalidité ; selon la jurisprudence, l'obligation vaut aussi quand l'employeur a souscrit les garanties incapacité de travail et invalidité auprès d'un autre organisme d'assurance que celui qui couvre le décès, le maintien ayant un caractère autonome : interprétation jurisprudentielle, Cass. 2e civ., 21 septembre 2023, n° 21-22.197, publié au Bulletin), ou stipulée par le contrat ; requise pour `deces` d'un contrat collectif, manquante ailleurs | C | E | — |

Le moteur contrôle que le taux retenu pour la provision mathématique vie ne dépasse pas `taux_technique_tarif` et le signale sans refuser (E2.9, M62, M63). L'indicateur A132-1 est restitué dès la v1 pour les rentes vie (M85, M63 rouverte, #14).

### T5. `parametres`

Paramètres numériques des garanties souscrites, en format long ; la liste fermée des paramètres est au § 5.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_garantie_souscrite` | character | → `garanties_souscrites` | O | E | D04b |
| `parametre` | character | Liste fermée du § 5, compatible avec `code_garantie` | O | E | — |
| `categorie_invalidite` | character | `cat1`, `cat2`, `cat3` ; requis pour les paramètres à dimension catégorie (§ 5), manquant sinon | C | E | — |
| `age_min` | integer | 0 à 120 ; borne basse incluse d'un palier d'âge du bénéficiaire ; manquant = sans palier | F | E | — |
| `age_max` | integer | 0 à 120, ≥ `age_min` ; borne haute incluse ; requis si `age_min` | C | E | — |
| `valeur` | numeric | Fini, ≥ 0 ; unité au § 5 ; entier pour les âges et les durées | O | E | D09 |

Les paliers d'un même paramètre ne se chevauchent pas. Une clé en double est le défaut D01a.

### T6. `assures`

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_assure` | character | Identifiant | O | L | D01a |
| `sexe` | character | `F`, `M` | O | E | D03b |
| `date_naissance` | Date | ≥ 1901-01-01, ≤ extraction | O | E | D02c, D03a |
| `situation_familiale` | character | `celibataire`, `marie`, `pacse`, `concubin`, `divorce`, `separe`, `veuf` ; dernière valeur déclarée ; pour un assuré décédé ou radié, dernière valeur déclarée avant la radiation (convention : le système ne met plus à jour un assuré radié, P14) ; manquant = non déclarée | F | E | D03d |
| `nombre_enfants_charge` | integer | 0 à 20 ; dernier nombre déclaré ; manquant = non déclaré | F | E | — |
| `date_situation_familiale` | Date | Date de la dernière déclaration de situation ou d'enfants ; requise si `situation_familiale` ou `nombre_enfants_charge` est renseigné | C | E | D02c |

La base ne porte pas de date de décès dans `assures` : le décès d'un assuré est un sinistre (G5).

L'information de famille déclarée est souvent absente ou ancienne : aucune obligation de déclarer un changement de famille en cours de contrat. Son absence ou sa péremption est un phénomène du portefeuille (§ 9), que `date_situation_familiale` permet de mesurer ; elle n'est un défaut (D03d) que pour un poste qui la requiert.

### T7. `affiliations`

Le lien daté d'un assuré à un contrat collectif ; un assuré peut avoir plusieurs affiliations successives. Un contrat individuel n'a pas d'affiliation : sa couverture va de `contrats.date_effet` au plus tôt de `date_fin` et `date_terme`.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_affiliation` | character | Identifiant | O | L | D01a |
| `id_assure` | character | → `assures` | O | L | D04b |
| `id_contrat` | character | → `contrats`, nature collective | O | L | D04b |
| `college` | character | (`id_contrat`, `college`) existe dans `garanties_souscrites` ; clé étrangère composite (`id_contrat`, `college`) → (`garanties_souscrites.id_contrat`, `garanties_souscrites.college`) | O | E | D04b, D11 |
| `type_affiliation` | character | `cotisant` ; `portabilite` (couverture gratuite, douze mois au plus, CSS L911-8) | O | L | — |
| `date_debut` | Date | Début de couverture | O | L | D02a |
| `date_fin` | Date | Fin de couverture ; manquant = en cours ; futur admis | F | P(`date_saisie_fin`) | D02a |
| `motif_fin` | character | `depart_entreprise`, `rupture_contrat_travail`, `retraite`, `deces`, `resiliation_contrat`, `fin_portabilite`, `renonciation`, `autre` ; requis si `date_fin` | C | P(`date_saisie_fin`) | — |
| `date_saisie` | Date | Saisie de l'affiliation ; ≤ extraction ; sans contrainte d'ordre avec `date_debut` (affiliation rétroactive admise) | O | S | D03g |
| `date_saisie_fin` | Date | Saisie de la fin ; requise si `date_fin` (une radiation peut être saisie après la fin : c'est un phénomène, pas un défaut) | C | S | D03g |
| `salaire_reference` | numeric | € par an, ≥ 0 ; assiette commune à toutes les garanties de l'affiliation en v1 (P4) | O | E | D03c, D09 |
| `annee_salaire` | integer | Année de référence du salaire | F | E | — |
| `designation` | character | Type de désignation du bénéficiaire du capital décès : `aucune` (clause type du contrat appliquée par défaut), `type` (clause type choisie, bulletin daté), `nominative` (bénéficiaires dans `designations`) | F | E | — |
| `date_designation` | Date | Réception de la désignation ; requise si `designation` vaut `type` ou `nominative`, manquante sinon | C | E | D02c |
| `sante_organisme` | logical | L'assuré est affilié au contrat frais de santé couplé du même organisme d'assurance (à l'extraction, ou à la fin de l'affiliation) | F | E | — |
| `structure_cotisation_sante` | character | `isole`, `duo`, `famille` ; requise si `sante_organisme` est `TRUE`, manquante sinon | C | E | — |

Une désignation nominative est un signal, non une preuve, de la situation actuelle : la qualité de conjoint s'apprécie à l'exigibilité.

### T8. `famille`

Conjoints et enfants d'un assuré connus de l'organisme d'assurance. En prévoyance collective, la famille d'un assuré vivant est en général inconnue ; elle est renseignée à l'instruction d'un sinistre décès. Les postes qui en ont besoin sans la trouver s'appuient sur la structure familiale par défaut, une hypothèse du plan (E2.20).

Un membre est constaté à l'instruction d'un sinistre et y est rattaché (`id_sinistre`) ; sa qualité (`lien`) est celle du jour du sinistre. Une correction (enfant à naître déclaré né, date corrigée, décès du membre appris ensuite) ajoute une ligne complète de même `id_membre`, avec sa `date_saisie` ; la ligne valable à la date A est la dernière saisie ≤ A. L'instruction recense tous les enfants de moins de 26 ans au sinistre et l'enfant à naître, pour que les variantes de limite d'âge se calculent sur la même base.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_membre` | character | Identifiant | O | L | D01a |
| `id_assure` | character | → `assures` | O | L | D04b |
| `lien` | character | `conjoint`, `partenaire_pacs`, `concubin`, `enfant`, `autre` | O | L | — |
| `sexe` | character | `F`, `M` | O | L | D03b |
| `date_naissance` | Date | ≥ 1901-01-01 ; ≤ extraction ; manquante si et seulement si `situation` = `a_naitre` (hors défaut D03a) | O | L | D02a, D02c, D03a |
| `id_sinistre` | character | → `sinistres` du même assuré ; manquant = membre connu hors instruction d'un sinistre | F | L | D04b |
| `id_assure_membre` | character | → `assures` : le membre est lui-même assuré (couple d'assurés) | F | L | D04b |
| `situation` | character | Enfant seulement : `scolarise`, `apprenti`, `handicape`, `a_naitre`, `autre` | F | L | — |
| `date_deces` | Date | Décès du membre connu de l'organisme d'assurance (antérieur, simultané ou postérieur au sinistre ; postérieur : par correction) ; ≤ extraction | F | L | D02c |
| `date_saisie` | Date | Saisie de la ligne (constat ou correction) | O | S | D02b, D03g |

Un assuré veuf avant son décès a une ligne `conjoint` dont `date_deces` est antérieure au sinistre. La prolongation pour handicap se lit sur `garanties_souscrites.prolongation_handicap` (clause) et `situation` = `handicape` (fait).

### T9. `sinistres`

Une ligne par sinistre. Un arrêt de travail est un seul sinistre ; le décès de l'assuré est un sinistre distinct (G5).

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_sinistre` | character | Identifiant | O | L | D01a |
| `id_assure` | character | → `assures` | O | L | D04b |
| `nature_sinistre` | character | `deces`, `arret_travail`, `iad` (invalidité absolue et définitive, à confirmer par le recensement du capital décès : P5) | O | L | D10a |
| `date_survenance` | Date | Fait générateur. Pour un arrêt de travail, c'est le premier jour d'arrêt, **avant franchise** : la garantie incapacité se déclenche à la fin de la franchise, et un arrêt encore en franchise est un tardif de la garantie. | O | E (une rectification écrase) | D02a, D02c, D11 |
| `date_declaration` | Date | Date à laquelle l'organisme d'assurance apprend le sinistre ; ≥ `date_survenance` | O | L | D02a, D02b |
| `date_instruction` | Date | Date à laquelle la situation est établie ; manquant = non instruit (instruction pendante : phénomène ; capital réglé sans instruction : D13) ; ≥ `date_declaration` | F | V | D02a, D13 |
| `canal_declaration` | character | `beneficiaire`, `adherent`, `assure`, `recherche_organisme` (décès identifié par l'organisme lui-même ; champ des capitaux non réclamés : #14, point 5), `autre` | O | L | — |
| `cause` | character | `maladie`, `accident`, `accident_travail`, `maladie_professionnelle` | F | E | — |
| `gestionnaire` | character | Gestionnaire qui a reçu la déclaration (même domaine que `contrats.gestionnaire`) | O | L | — |
| `date_saisie` | Date | Création de la ligne ; ≥ `date_declaration` | O | S | D02b, D03g |

Le rattachement d'un sinistre à une catastrophe se lit dans `victimes.id_sinistre`, qui en est la seule source.

### T10. `dossiers`

Un dossier par sinistre et par garantie déclenchée (G19) : la paire (`id_sinistre`, `id_garantie_souscrite`) est unique, faute de quoi c'est le défaut D01b. L'**état du dossier** (ouvert, capital dû, réglé, clos) se reconstitue des événements du § 4 ; il n'est pas une colonne.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_dossier` | character | Identifiant | O | L | D01a |
| `id_sinistre` | character | → `sinistres` | O | L | D04b |
| `id_garantie_souscrite` | character | → `garanties_souscrites`. Code garantie compatible avec la nature du sinistre : `deces`, `double_effet`, `rente_conjoint` et `rente_education` avec `deces` ou `iad` ; `incapacite` et `invalidite` avec `arret_travail`. Version en vigueur à la survenance. | O | L | D10a, D10b, D11 |
| `date_ouverture` | Date | Vaut date de saisie du dossier ; ≥ `sinistres.date_saisie` | O | S | D02b, D03g |

### T11. `beneficiaires`

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_beneficiaire` | character | Identifiant | O | L | D01a |
| `id_dossier` | character | → `dossiers` | O | L | D04b |
| `id_membre` | character | → `famille` ; requis si `qualite` vaut `conjoint_survivant` ou `enfant_a_charge` | C | L | D04b |
| `qualite` | character | `conjoint_survivant`, `enfant_a_charge`, `designe`, `heritiers`, `non_identifie` ; compatible avec la garantie du dossier (matrice : § 9, D10 (e)) | O | L | D10e |
| `part` | numeric | ]0 ; 1] ; la somme par dossier vaut 1 (contrôle : signalement) | O | L | — |
| `date_saisie` | Date | — | O | S | D02b, D03g |

### T12. `rentes`

Une ligne par rente : dossier `rente_conjoint`, `rente_education` ou `invalidite` × bénéficiaire. Le service et le montant viennent des événements (§ 4).

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_rente` | character | Identifiant | O | L | D01a |
| `id_dossier` | character | → `dossiers` dont la garantie est une rente | O | L | D04b, D10a |
| `id_membre` | character | → `famille` ; requis pour `rente_conjoint` et `rente_education` ; manquant pour `invalidite`, dont le bénéficiaire est l'assuré | C | L | D04b |
| `date_saisie` | Date | — | O | S | D02b, D03g |

### T13. `evenements`

Journal des faits datés qui changent l'état d'un sinistre ou d'un dossier, ou l'information de l'organisme d'assurance. Chaque événement porte sa date de saisie (E2.1, E2.6). La liste fermée des types est au § 4.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_evenement` | character | Identifiant | O | L | D01a |
| `id_sinistre` | character | → `sinistres` | O | L | D04b |
| `id_dossier` | character | → `dossiers` du même sinistre ; requis pour les types de niveau dossier ou rente, manquant pour le niveau sinistre (§ 4) | C | L | D04b |
| `id_rente` | character | → `rentes` du même dossier ; requis pour les types de niveau rente | C | L | D04b |
| `type_evenement` | character | Liste fermée du § 4 | O | L | D12 |
| `date_effet` | Date | Date du fait ; ≤ extraction sauf pour un type programmable (§ 4) | O | L | D02a, D02c |
| `date_saisie` | Date | ≥ `date_effet` sauf pour un type programmable ; ≤ extraction | O | S | D02b, D03g |
| `categorie_invalidite` | character | `cat1`, `cat2`, `cat3` (catégorie de la sécurité sociale) ; requise pour `entree_invalidite`, `passage_invalidite` et `changement_categorie` | C | L | D03e |
| `montant` | numeric | ≥ 0 ; requis pour `fixation_capital` (€), `ouverture_service` et `modification_montant` (€ par jour pour l'incapacité, € par an pour une rente) | C | L | D09 |
| `montant_securite_sociale` | numeric | ≥ 0, même unité que `montant` ; prestation de la sécurité sociale prise en compte | F | L | — |
| `motif` | character | Liste fermée par type (§ 4) ; requis pour `sortie`, `fin_service` et `cloture_dossier` | C | L | D05 |
| `justificatif` | character | `certificat_medical`, `notification_securite_sociale`, `acte_deces`, `certificat_scolarite`, `attestation_employeur`, `autre` ; manquant = sans justificatif | F | L | D06 |
| `source_information` | character | `courrier`, `rente_education`, `declaration_spontanee`, `sinistre_propre` (décès du conjoint connu par son propre sinistre d'assuré), `gestion`, `autre` ; requis pour `mise_a_jour` et `second_deces` | C | L | — |

### T14. `prestations`

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_prestation` | character | Identifiant | O | L | D01a |
| `id_dossier` | character | → `dossiers` | O | L | D04a |
| `id_rente` | character | → `rentes` du même dossier ; requis pour `arrerage` | C | L | D04a |
| `type_prestation` | character | `indemnite_journaliere` (dossier `incapacite`), `arrerage` (rente), `capital` (dossier `deces` ou `double_effet`) | O | L | D10a |
| `nature_mouvement` | character | `paiement`, `regularisation` (récupération d'indu ou complément) | O | L | — |
| `date_reglement` | Date | Date du paiement ; ≤ extraction | O | V | D02c, D03i |
| `debut_periode` | Date | Période couverte ; requise pour `indemnite_journaliere` et `arrerage`, manquante pour `capital` | C | L | D02a, D03f |
| `fin_periode` | Date | ≥ `debut_periode` ; futur admis (terme à échoir) ; mêmes conditions | C | L | D02a, D03f |
| `montant` | numeric | € ; > 0 pour un `paiement`, ≠ 0 pour une `regularisation` | O | L | D09 |
| `dont_revalorisation` | numeric | € ; part du montant au titre d'une revalorisation (capital non réclamé : revalorisation légale, dont le texte et le taux sont à établir, #14 point 5) | F | L | — |
| `date_saisie` | Date | ≤ extraction | O | S | D03g |

### T15. `cotisations`

Mouvements de cotisations par garantie souscrite et période couverte (A4). Une émission, une annulation, une régularisation ou un encaissement fait chacun une ligne : la table ne fait que s'allonger, aucune ligne n'est écrasée.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_cotisation` | character | Identifiant | O | L | D01a |
| `id_garantie_souscrite` | character | → `garanties_souscrites` (version en vigueur sur la période) | O | L | D04b |
| `nature_mouvement` | character | `emission`, `annulation`, `regularisation`, `encaissement` | O | L | — |
| `debut_periode` | Date | Période couverte | O | L | D02a, D03f |
| `fin_periode` | Date | ≥ `debut_periode` ; futur admis (base de la PPNA, ANC 143-5) | O | L | D02a, D03f |
| `date_mouvement` | Date | Date d'émission, d'annulation, de régularisation ou d'encaissement ; ≤ extraction | O | V | D02c, D03i |
| `montant` | numeric | € ; > 0 pour `emission`, < 0 pour `annulation`, ≠ 0 pour `regularisation` et `encaissement` | O | L | D09 |

### T16. `catastrophes` (facultative)

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_catastrophe` | character | Identifiant | O | L | D01a |
| `nature_catastrophe` | character | `accident_collectif`, `catastrophe_naturelle`, `attentat`, `epidemie`, `autre` | O | L | — |
| `date_evenement` | Date | ≤ extraction | O | L | D02c |
| `date_saisie` | Date | ≥ `date_evenement` | O | S | D02b, D03g |

### T17. `victimes` (facultative ; obligatoire si `catastrophes` est présente)

Victimes recensées d'une catastrophe, y compris celles dont le sinistre n'est pas encore déclaré : c'est la donnée du poste « événement catastrophe » du double effet.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_victime` | character | Identifiant | O | L | D01a |
| `id_catastrophe` | character | → `catastrophes` | O | L | D04b |
| `id_assure` | character | → `assures` ; manquant = victime non identifiée comme assuré | F | L | — |
| `statut_victime` | character | `decedee`, `blessee`, `disparue` | O | L | — |
| `date_deces` | Date | Décès selon la liste ; requis si `statut_victime` = `decedee` ; ≤ extraction | C | L | D02c |
| `id_sinistre` | character | → `sinistres` du même assuré ; manquant = non déclaré | F | L | D10h |
| `date_saisie` | Date | — | O | S | D02b, D03g |

### T18. `evaluations_gestion` (facultative)

Forme et règles : § 7.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_evaluation` | character | Identifiant | O | L | D01a |
| `id_dossier` | character | → `dossiers` | O | L | D04b |
| `montant_restant` | numeric | € ≥ 0 ; coût restant à payer estimé par le gestionnaire à `date_effet`, paiements déjà effectués exclus | O | L | — |
| `date_effet` | Date | Date à laquelle porte l'évaluation ; ≤ extraction | O | L | — |
| `date_saisie` | Date | ≥ `date_effet` | O | S | — |

### T19. `designations` (facultative)

Bénéficiaires nommés d'une désignation nominative (`affiliations.designation` = `nominative`). Qualité usuelle faible : lien souvent absent, désignation rarement mise à jour après une séparation. Lue par l'approche par tête seulement ; toute méthode qui la lit fonctionne sans elle.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_designation` | character | Identifiant | O | L | D01a |
| `id_affiliation` | character | → `affiliations` dont `designation` = `nominative` | O | L | D04b |
| `rang` | integer | ≥ 1 ; rang dans la clause (1 : premier appelé) | O | L | — |
| `lien` | character | `conjoint`, `partenaire_pacs`, `concubin`, `enfant`, `autre` ; manquant = non renseigné (phénomène) | F | L | — |
| `sexe` | character | `F`, `M` | F | L | — |
| `date_naissance` | Date | ≥ 1901-01-01 ; ≤ extraction ; manquant = non renseignée (phénomène) | F | L | D02c |
| `quote_part` | numeric | ]0 ; 1] ; part du bénéficiaire dans son rang | O | L | — |
| `date_saisie` | Date | Réception de la désignation | O | S | D03g |

### T20. `ayants_droit_sante` (facultative)

Une ligne par période de couverture d'un ayant droit du contrat frais de santé couplé (`affiliations.sante_organisme` = `TRUE`) ; un ayant droit qui quitte puis retrouve la couverture a deux périodes. Information à jour pour les personnes couvertes, mais couverture partielle (conjoint couvert par son employeur, enfant par l'autre parent) ; l'ayant droit `conjoint` couvre l'époux, le partenaire et le concubin selon le contrat santé, sans distinguer la qualité de conjoint de la clause (limite déclarée). Lue par l'approche par tête seulement ; toute méthode qui la lit fonctionne sans elle. **Condition d'emploi** (§ 11, P18) : sur une extraction réelle, T20 et les colonnes santé (`affiliations.sante_organisme`, `affiliations.structure_cotisation_sante`, `adherents.sante_couplee`) ne servent au provisionnement que si l'organisme d'assurance, avec son délégué à la protection des données, a établi les quatre conditions de P18 : même responsable du traitement pour le contrat frais de santé et la garantie décès ; finalité compatible (règlement (UE) 2016/679, art. 6, § 4) ; aucune donnée de santé (art. 9, § 1), la table ne portant que le lien, le sexe, la date de naissance et les dates de couverture, sans remboursement ni soin, toute autre colonne étant refusée (P7) ; base pseudonymisée, usage agrégé, conservation limitée et information des ayants droit (art. 5, § 1, c) et e), et art. 14). La base fictive suppose ces conditions réunies ; l'outil ne les vérifie pas.

| Colonne | Type | Domaine | Obl. | Saisie | Défauts |
|---|---|---|---|---|---|
| `id_ayant_droit` | character | Identifiant | O | L | D01a |
| `id_affiliation` | character | → `affiliations` ouvrant droit | O | L | D04b |
| `id_assure_membre` | character | → `assures` : la personne couverte est elle-même assurée | F | L | D04b |
| `type` | character | `conjoint`, `enfant` | O | L | — |
| `sexe` | character | `F`, `M` | O | L | — |
| `date_naissance` | Date | ≥ 1901-01-01 ; ≤ extraction | O | L | D02c |
| `debut_couverture` | Date | Début de la couverture | O | L | D02a |
| `fin_couverture` | Date | Fin de la couverture ; manquant = couvert à l'extraction ; futur admis (fin notifiée à une échéance à venir) | F | L | D02a |
| `date_saisie` | Date | Saisie de la période (la fin est connue à sa date) | O | S | D03g |

## 4. Types d'événements (liste fermée)

À date d'effet égale, les événements d'un même sinistre s'appliquent dans l'ordre de ce tableau. Un type **programmable** peut avoir une date d'effet postérieure à sa date de saisie et à la date d'extraction : c'est un fait prévu, dont la saisie est antérieure.

| Type | Niveau | Garanties ou nature | Effet | Colonnes requises | Programmable |
|---|---|---|---|---|---|
| `entree_incapacite` | sinistre | `arret_travail` | État initial « incapacité » ; `date_effet` = `date_survenance` | — | non |
| `entree_invalidite` | sinistre | `arret_travail` | État initial « invalidité » (entrée directe) ; `date_effet` = `date_survenance` | `categorie_invalidite` | non |
| `passage_invalidite` | sinistre | `arret_travail` | Incapacité → invalidité | `categorie_invalidite` | non |
| `changement_categorie` | sinistre | `arret_travail` | Invalidité → invalidité, nouvelle catégorie | `categorie_invalidite` | non |
| `sortie` | sinistre | `arret_travail` | Incapacité ou invalidité vers : « clos » (`reprise_travail`, `fin_droits`, `sans_suite`, `refus`), « éteint » (`deces`) ou « retraite » (`retraite`) ; justificatif attendu pour `reprise_travail` et `deces` | `motif` | oui pour `retraite` |
| `rechute` | sinistre | `arret_travail` | Clos (`reprise_travail`) → état antérieur à la sortie, catégorie comprise, dans le délai `delai_rechute_jours` | — | non |
| `fixation_capital` | dossier | `deces`, `double_effet` | Ouvert → capital dû ; `montant` = capital dû, revalorisation exclue | `montant` | non |
| `second_deces` | dossier | `double_effet` | Décès du conjoint survivant (fait générateur du capital double effet) | `source_information` | non |
| `ouverture_service` | dossier (`incapacite`) ou rente | `incapacite`, `invalidite`, `rente_conjoint`, `rente_education` | Début du service au montant indiqué | `montant` ; `id_rente` pour une rente | non |
| `modification_montant` | dossier (`incapacite`) ou rente | mêmes garanties | Montant en vigueur à compter de `date_effet` (revalorisation, recalcul, palier d'âge) | `montant` | oui |
| `suspension` | dossier (`incapacite`) ou rente | mêmes garanties | Service suspendu ; `motif` facultatif : `justificatif_manquant`, `autre` | — | non |
| `reprise_service` | dossier (`incapacite`) ou rente | mêmes garanties | Fin de la suspension | — | non |
| `fin_service` | dossier (`incapacite`) ou rente | mêmes garanties | Fin du service ; motifs : `deces_beneficiaire`, `age_limite`, `fin_etudes`, `retraite`, `passage_invalidite`, `reprise_travail`, `fin_droits`, `autre` ; justificatif attendu pour `deces_beneficiaire` | `motif` | oui pour `age_limite`, `fin_etudes`, `retraite` |
| `demande_mise_a_jour` | dossier | toutes | Demande d'information envoyée (réponse attendue) | — | non |
| `mise_a_jour` | sinistre ou dossier | toutes | Information reçue sans changement d'état (pièce, situation de famille) ; `date_effet` = date à laquelle l'information atteste la situation (conjoint vivant, enfant à charge) ; la date de dernière information d'un dossier se reconstitue de ces dates ; justificatif attendu (manquant = sans justificatif) | `source_information` | non |
| `cloture_dossier` | dossier | toutes | → clos ; motifs : `regle`, `sans_suite`, `refus`, `prescription`, `depot_cdc` (dépôt à la Caisse des dépôts et consignations, loi n° 2014-617, art. 13, rapport de recherche « vérifié » ; délai et effet sur la provision : #14, point 5 ; le montant déposé est une prestation `capital` du dossier, datée du dépôt), `extinction` (double effet : fin de charge sans second décès, plus jeune enfant au-delà de la limite ; `date_effet` = date de fin de charge), `autre` | `motif` | non |
| `reouverture_dossier` | dossier | toutes | Clos → ouvert | — | non |

**Automate du sinistre d'arrêt de travail.** Il sert à la détection de D12.

- **Départ** : `entree_incapacite` ou `entree_invalidite`, et un seul événement d'entrée.
- **Depuis l'incapacité** : `passage_invalidite` ou `sortie`.
- **Depuis l'invalidité** : `changement_categorie` ou `sortie`.
- **Depuis « clos » par `reprise_travail`** : `rechute`.
- **États absorbants** : « éteint » et « retraite ».
- Toute autre suite est une suite d'états impossible (D12).

Un sinistre décès ou IAD n'a pas d'événement de niveau sinistre ; ses états sont ceux de ses dossiers.

## 5. Paramètres des garanties (liste fermée)

| `code_garantie` | `parametre` | Unité | Dimension | Obl. |
|---|---|---|---|---|
| `deces` | `taux_capital` | fraction de l'assiette | — | C : obligatoire sauf si `capital_forfaitaire` |
| `deces` | `capital_forfaitaire` | € | — | C : contrat individuel ou garantie forfaitaire |
| `deces` | `majoration_conjoint` | fraction de l'assiette | — | F |
| `deces` | `majoration_enfant` | fraction de l'assiette par enfant à charge | — | F |
| `deces` | `age_fin_garantie` | années | — | O |
| `deces` | `prime_periodique` | € par échéance | — | C : contrat individuel à cotisation périodique |
| `rente_conjoint` | `taux_rente` | fraction de l'assiette, par an | — | O |
| `rente_conjoint` | `age_terme` | années (âge du conjoint survivant) | — | C : `type_rente_conjoint` = `temporaire` |
| `rente_education` | `taux_rente` | fraction de l'assiette, par an et par enfant | paliers `age_min`/`age_max` | O |
| `rente_education` | `age_limite` | années ; lecture : règle `conventions$limite_age` du plan | — | O |
| `rente_education` | `age_limite_etudes` | années | — | F |
| `double_effet` | `taux_capital` | fraction du capital décès | — | O |
| `double_effet` | `age_limite` | années (enfant à charge) ; lecture : règle `conventions$limite_age` du plan | — | O |
| `double_effet` | `age_limite_etudes` | années ; absent = aucune prolongation pour études | — | F |
| `double_effet` | `duree_garantie_mois` | mois après le premier décès ; absent = garantie non limitée | — | F |
| `double_effet` | `age_limite_conjoint` | années ; absent = aucune limite | — | F |
| `double_effet` | `taux_revalorisation` | fraction par an (revalorisation contractuelle du capital double effet) | — | O |
| `incapacite` | `franchise_jours` | jours | — | O |
| `incapacite` | `taux_indemnite` | fraction du salaire de référence, ramené au jour selon la convention du plan | — | O |
| `incapacite` | `duree_max_jours` | jours | — | O |
| `incapacite` | `delai_rechute_jours` | jours | — | O |
| `incapacite` | `age_fin_service` | années | — | O |
| `invalidite` | `taux_rente` | fraction de l'assiette, par an | `categorie_invalidite` | O, une ligne par catégorie couverte |
| `invalidite` | `age_fin_service` | années | — | O |
| toutes | `taux_cotisation` | fraction de l'assiette, par an | — | F |
| toutes | `cotisation_forfaitaire` | € par an et par assuré | — | F |

Les âges de fin de service sont des valeurs contractuelles. Quand la date réelle de fin est connue de la gestion (départ en retraite), elle figure comme `fin_service` ou `sortie` programmable, de motif `retraite`.

## 6. Vue à une date (E2.6)

La vue à l'arrêté A (A ≤ `date_extraction`) retient :

| Table | Ligne visible à A si… | Partie de ligne connue à A si… | Valeurs écrasées (limite restituée) |
|---|---|---|---|
| `extraction` | — | — | — |
| `adherents` | elle est référencée par un contrat visible | — | `secteur_activite`, `sante_couplee` |
| `contrats` | `date_effet` ≤ A | fin : `date_saisie_fin` ≤ A | tout sauf `date_fin` et `motif_fin` |
| `garanties_souscrites`, `parametres` | `date_effet` de la version ≤ A | — | toutes |
| `assures` | il est référencé par une ligne visible | — | toutes |
| `affiliations` | `date_saisie` ≤ A | fin : `date_saisie_fin` ≤ A | `college`, `salaire_reference`, `annee_salaire`, `designation`, `date_designation`, `sante_organisme`, `structure_cotisation_sante` |
| `famille` | `date_saisie` ≤ A ; seule la dernière saisie ≤ A de chaque `id_membre` est valable | — | aucune (corrections historisées) |
| `sinistres` | `date_saisie` ≤ A | instruction : `date_instruction` ≤ A | `date_survenance`, `cause` |
| `dossiers` | `date_ouverture` ≤ A | — | — |
| `beneficiaires`, `rentes` | `date_saisie` ≤ A | — | — |
| `evenements` | `date_saisie` ≤ A | — | — |
| `prestations` | `date_saisie` ≤ A et `date_reglement` ≤ A | — | — |
| `cotisations` | `date_mouvement` ≤ A | — | — |
| `catastrophes`, `victimes`, `evaluations_gestion` | `date_saisie` ≤ A | — | — |
| `designations`, `ayants_droit_sante` | `date_saisie` ≤ A et ligne parente visible | — | — |

**Règles :**

1. Une ligne fille n'est visible que si sa ligne parente l'est. Une fille saisie avant sa parente relève du défaut D02b, avec son traitement. **Exception** : une ligne de `dossiers` dont la visibilité propre (`date_ouverture` ≤ A, sinistre visible) tient à A n'est pas masquée par sa garantie souscrite invisible (`date_effet` > A) ; D10b est évalué sur cette ligne (§ 9) ; sous `conserver`, la garantie souscrite, invisible à A, n'est pas lue par les familles, et un poste qui lit ses colonnes est arrêté (`parametre_non_determine`), jamais calculé sur une version invisible à A. Les autres lignes visibles par elles-mêmes et masquées parce qu'une ascendante dont la visibilité est une date d'effet (`contrats.date_effet`, `garanties_souscrites.date_effet`) est postérieure à A (`affiliations`, `garanties_souscrites`, `cotisations`) restent masquées et sont signalées sous le code `parente_posterieure` (§ 1.10).
2. Un événement dont la date d'effet est ≤ A mais la date de saisie > A est **inconnu à A**. C'est ce qui produit les extinctions apprises après l'arrêté, les IBNER et le boni ou mali du réalisé / attendu (E2.22).
3. **Contrôle d'identité** : la vue à `date_extraction` est la base entière, sans aucune ligne écartée par la vue.
4. Le rapport figé restitue, pour toute vue antérieure à l'extraction, la liste des colonnes écrasées ci-dessus (E2.6).

## 7. Évaluation de gestion par dossier (M68)

1. **Forme.** Table facultative `evaluations_gestion` (T18). Une ligne par évaluation successive d'un dossier, avec trois éléments : le montant restant à payer, la date d'effet et la date de saisie (M68 : « si le dictionnaire la date »). Une colonne unique de `dossiers` serait écrasée : elle ne permettrait ni la vue à une date ni le triangle des évaluations de gestion.
2. **Lecteurs.** Les diagnostics seulement, jamais le calcul (M68) :
   - **(a) comparaison par dossier** : dernière évaluation saisie ≤ A face à la provision recalculée par l'outil à A ;
   - **(b) triangle des évaluations de gestion** : à la date de chaque cellule, paiements cumulés plus dernière évaluation saisie à cette date. Il est distinct du triangle de charges, qui porte les provisions recalculées par l'outil (E2.12, M65). Il est restitué comme diagnostic, jamais comme triangle d'une méthode.
3. **Critère d'acceptation** (test à écrire avec le module `donnees`) : toutes les provisions sont identiques au bit près avec ou sans la table ; seuls les diagnostics changent.
4. **Absence de la table** : les diagnostics (a) et (b) ne sont pas produits, et la fiche de calcul le signale. Ce n'est pas un refus.
5. **Pas de défaut injecté** dans cette table en v1 : elle n'entre pas dans le calcul. Ses écarts de type et de forme (colonne mal typée, absente ou inconnue) et ses incohérences (montant négatif, saisie antérieure à l'effet) sont des refus de la table seule ; ils n'arrêtent aucun poste.

## 8. Table de couverture (postes de la v1 → tables et colonnes lues)

La famille de calcul et le rattachement de chaque poste sont ceux d'E2.14 et E2.15. Le rattachement aux provisions est établi par #14 ; les rattachements tranchés par les interprétations 1 à 4 de #14 (M81 à M84, 7 novembre 2026) sont rappelés entre parenthèses, à titre de renvoi : la règle de calcul n'est pas l'objet du dictionnaire.

| Poste (E2.14) | Tables et colonnes lues |
|---|---|
| Capital décès : sinistres déclarés non réglés (PSAP vie, M81, #14) | `sinistres` (nature, survenance, déclaration, instruction) ; `dossiers` (`deces`) ; `evenements` (`fixation_capital`, `cloture_dossier`, `reouverture_dossier`) ; `prestations` (`capital`) ; `beneficiaires`. Si le capital n'est pas fixé : `parametres` (`taux_capital`, majorations, `capital_forfaitaire`), `affiliations.salaire_reference`, `assures.situation_familiale`, `assures.nombre_enfants_charge`, `famille` |
| Capital décès : tardifs | `sinistres` (survenance, déclaration, `date_saisie`, `gestionnaire` pour la segmentation), `contrats` (`gestionnaire`, `date_debut_gestion`), `dossiers`, `prestations` (`date_reglement`, `montant`) ; a priori de Bornhuetter-Ferguson par décès attendus : `affiliations` (dates, type), `assures` (`date_naissance`, `sexe`), `contrats` |
| Capitaux non réclamés | `dossiers`, `evenements` (`fixation_capital`, `cloture_dossier` motif `depot_cdc`), `beneficiaires` (`non_identifie`), `prestations.dont_revalorisation`, `sinistres` (`date_declaration`, `canal_declaration`) |
| Provision mathématique de la temporaire décès | `contrats` (individuel, `date_effet`, `date_terme`, `date_fin`), `garanties_souscrites` (`taux_technique_tarif`, `periodicite_cotisation`), `parametres` (`capital_forfaitaire`, `prime_periodique`, `age_fin_garantie`), `assures` (`date_naissance`, `sexe`), `cotisations` |
| Maintien de la garantie décès (provision mathématique vie, avec une option `rattachement` du plan, M82, #14 ; portée : P9 ; décès couverts par le maintien : sous-cas du maintien de D11a, § 9) | `sinistres` (`arret_travail`) et `evenements` (états), `contrats` (`date_fin`, `motif_fin`, `date_saisie_fin`), `garanties_souscrites.maintien_deces` (condition d'existence de l'engagement de maintien), `garanties_souscrites.taux_technique_tarif`, `parametres` (`deces` : `taux_capital`, majorations, `age_fin_garantie`), `affiliations.salaire_reference`, `assures` |
| Rentes de conjoint et d'éducation en service (lecture vie, M84, #14) | `rentes`, `evenements` (`ouverture_service`, `modification_montant`, `suspension`, `reprise_service`, `fin_service`), `famille` (ligne valable : `date_naissance`, `sexe`, `situation`, `date_deces`), `garanties_souscrites` (`type_rente_conjoint`, `periodicite_prestation`, `terme_prestation`, `conjoint_vise`, `non_remariage`, `prolongation_handicap`, `taux_technique_tarif`), `parametres` (`age_terme`, `age_limite`, `age_limite_etudes`, paliers), `prestations` (`fin_periode` : payé jusqu'au) |
| Rentes à constituer | `rentes` sans `ouverture_service`, `dossiers`, `sinistres`, `famille`, `beneficiaires`, `parametres.taux_rente`, `affiliations.salaire_reference` |
| Tardifs des rentes | Comme les tardifs du capital décès, sur les dossiers de rente ; coût moyen tiré de la famille « engagement » |
| Double effet (engagements en cours, dossiers potentiels, premiers décès tardifs, capitaux dus, événement catastrophe ; lecture vie, M84, #14) | `sinistres` (`deces` ; `iad` selon l'effet déclaré au plan, spécification de B6b, § 5 ; `date_survenance`, `date_declaration`, `date_instruction`, `gestionnaire`), `assures` (`date_naissance`, `sexe` : probabilité d'ouverture, conjoint supposé), `dossiers` (`deces`, `double_effet`), `evenements` (`second_deces`, `fixation_capital`, `mise_a_jour` et `demande_mise_a_jour` pour la dernière information, `source_information`, `cloture_dossier`), `famille` (ligne valable au sinistre et à A : `lien`, `sexe`, `date_naissance`, `situation`, `date_deces`, `id_assure_membre`), `garanties_souscrites` (`conjoint_vise`, `versement_double_effet`, `non_remariage`, `prolongation_handicap`, `maintien_double_effet`, `taux_technique_tarif`), `parametres` (`double_effet` : `taux_capital`, `age_limite`, `age_limite_etudes`, `duree_garantie_mois`, `age_limite_conjoint`, `taux_revalorisation` ; `deces` : capital contractuel), `affiliations.salaire_reference`, `prestations` (`capital`), `catastrophes`, `victimes` (`date_deces`) ; limites du contrat : `contrats`, `affiliations` |
| Approche par tête (si le recensement la retient ; probabilité d'ouverture propre au décédé, sinistres futurs) | `assures` (`situation_familiale`, `nombre_enfants_charge`, `date_situation_familiale`), `affiliations` (`designation`, `date_designation`, `sante_organisme`, `structure_cotisation_sante`), `adherents.sante_couplee`, `designations`, `ayants_droit_sante` (facultatives : variante sans elles) ; calibrage sur `famille` des sinistres instruits |
| Incapacité : indemnités journalières en cours | `sinistres`, `evenements` (`entree_incapacite`, `rechute`, `sortie`, `ouverture_service`, `modification_montant`, `fin_service`), `dossiers` (`incapacite`), `parametres` (`franchise_jours`, `duree_max_jours`, `age_fin_service`, `taux_indemnite`), `garanties_souscrites` (`type_franchise`, `regle_complement`), `assures.date_naissance`, `prestations.fin_periode` |
| Provision d'invalidité en attente | Comme la ligne précédente, plus `parametres` (`invalidite` : `taux_rente` par catégorie, `age_fin_service`) et `affiliations.salaire_reference` |
| Incapacité : tardifs (passage futur compris) | `sinistres` (`arret_travail`), `dossiers`, `prestations` ; coût moyen tiré de la famille « engagement » |
| Invalidité : rentes en cours (PSAP, M83, #14) | `evenements` (`entree_invalidite`, `passage_invalidite`, `changement_categorie`, `ouverture_service`, `modification_montant`, `fin_service`, `sortie`), `rentes`, `parametres.age_fin_service`, `assures` |
| Invalidité : rentes à constituer des invalidités reconnues | `evenements` (`passage_invalidite` ou `entree_invalidite` sans `ouverture_service` sur la rente), `parametres.taux_rente`, `affiliations.salaire_reference` |
| Chargement de gestion de la PSAP | Aucune donnée propre (frais : hypothèse du plan) ; assiette = postes de la PSAP |
| Risque en cours dans les limites du contrat | `contrats` (`mois_echeance`, `jour_echeance`, `preavis_mois`, `tacite_reconduction`, `date_fin`), `affiliations` (en cours, portabilité comprise), `assures`, `garanties_souscrites`, `parametres` (`taux_cotisation`, `cotisation_forfaitaire`), `cotisations` |
| Provision pour égalisation | `contrats` (nature collective), `garanties_souscrites`, `cotisations` (acquises par exercice), `prestations`, provisions recalculées par l'outil |
| PPNA | `cotisations` (`nature_mouvement`, `debut_periode`, `fin_periode`, `montant`), `garanties_souscrites` (rattachement à la provision mathématique ou non : #14, point 7) |
| PREC | `cotisations`, `prestations`, `sinistres` (exercice de survenance) |
| Diagnostics (hors calcul) | `evaluations_gestion` (§ 7) ; cadences : `sinistres`, `prestations` |

## 9. Défauts de données (liste amendée, E2.4, M69)

**Règles communes :**
- **Injection** : le simulateur injecte chaque défaut **après** le tirage du jeu propre, par un flux aléatoire distinct, sans changer les tirages du jeu propre (E4.9).
- **Intensité** : la probabilité d'injection par unité éligible, dans [0 ; 1], où 0 signifie défaut absent. Elle est déclarée sans valeur par défaut dans la loi vraie, sous `defauts$<parametre>`.
- **Registre** : le simulateur tient un registre des défauts injectés (code, table, identifiants, colonne, valeur propre, valeur injectée). Ce registre fait partie de la loi vraie et n'est lu que par les tests.
- **Détection exacte** : le test exige que le nombre de lignes détectées égale le nombre de lignes injectées.
- **Détection présomptive** : le test est un constat de simulation (taux de détection, fausses alarmes mesurées sur le jeu propre, nombre de jeux, niveau) (E2.23).
- **Seuils déclarés** (`plan$donnees$seuils`), sans valeur par défaut, communs aux deux référentiels : `d03g_delai_jours`, liste nommée par table de D03g (jours, entier ≥ 0) ; `d02c_age_min` et `d02c_age_max`, listes nommées par emploi : `assures_sinistre`, `assures_affiliation`, `famille`, `designations`, `ayants_droit_sante` (années, entiers) ; `d07b_mois`, nombre de mois de D07b (mois, entier ≥ 1). Les seuils de D09 se déclareront avec leurs contrôles (#115).
- **Forme de la valeur d'une hypothèse `H`** : la `valeur` d'une ligne de `hypotheses` a la forme écrite pour son motif (tableau « Forme de la valeur des hypothèses `H` », après le tableau des défauts) ; son contrôle, fait depuis #99 par `lire_declarations()`, et par elle par `controler_base()`, `vue_a_date()` et `valider_plan()`, refuse une autre forme (`plan_invalide`) pour toute ligne déclarée, lue ou non ; un contenu qui dépend des données, comme un collège absent de la liste de D03c, reste contrôlé à la lecture (`plan_incomplet`). Deux **valeurs réservées** : `signalement` (motif à signalement `alternatif`, colonne « Signalement ») et `regle` (la règle écrite au présent paragraphe s'applique ; ses paramètres, s'il en a, sont déclarés ailleurs dans le plan : `seuils`, paramètres du poste). **Liste par clé** : `<cle>=<valeur>` joints par « ; », au moins un élément, aucun élément vide (ni « ; » en tête, en fin ou doublé), sans blanc au sens du § 1.6 (une autre espace, U+00A0 ou U+202F par exemple, n'est pas un blanc et se lit comme un caractère de la clé ou de la valeur), clés distinctes (clé en double : `plan_invalide`), ordre libre ; la clé va jusqu'au premier « = ». **Décimal** : nombre décimal à point, de forme `^-?[0-9]+(\.[0-9]+)?([eE][-+]?[0-9]+)?$`.
- **Signalement** (colonne du tableau, version `1.6`) : nature du `S` de la ligne. `aucun` ; `alternatif` (`S` déclarable par référentiel, valeur réservée `signalement` de `hypotheses`, § 1.10) ; `cumulatif` (`S` automatique, en plus de `X` ou de `H`) ; `famille:<famille>` (`S` réservé à une famille de calcul qui ne lit pas la colonne, répétable) ; `extraction` (`S` à l'arrêté égal à l'extraction seulement). Un défaut parent (D07, D10, D11) n'en porte pas : la nature se lit sur ses sous-cas, lignes lettrées qui le suivent.

| Code | Défaut | Tables et colonnes | Détection | Traitement | Intensité (simulateur) | Signalement |
|---|---|---|---|---|---|---|
| **D01a** | Doublon d'identifiant | Clé primaire de toute table | exacte | **R** | `doublon_cle` : lignes de `sinistres`, `dossiers`, `evenements`, `prestations` dupliquées à l'identique | `aucun` |
| **D01b** | Doublon de contenu (identifiants distincts, mêmes valeurs) | `sinistres` (`id_assure`, `nature_sinistre`, `date_survenance`) ; `dossiers` (`id_sinistre`, `id_garantie_souscrite`) ; `evenements` (sinistre, dossier, rente, type, `date_effet`) ; `prestations` (dossier, rente, type, nature, `date_reglement`, période, montant) ; `cotisations` (garantie, nature, période, montant) | exacte sur ces colonnes | **S** + **X** par table et par famille : deux constats de même clé, le signalement dans tous les cas, l'exclusion déclarable | `doublon_contenu` : ligne recopiée sous un nouvel identifiant, saisie tirée après l'original | `cumulatif` |
| **D02a** | Ordre des dates violé | `date_naissance` > `date_survenance` ; `date_survenance` > `date_declaration` > `date_instruction` ; `debut_periode` > `fin_periode` ; `date_debut` > `date_fin` (affiliations, contrats, versions) ; date du premier état ≠ `date_survenance` ; `famille.date_naissance` > `date_survenance` du sinistre rattaché, hors enfant (un enfant né après la survenance n'est pas rejeté : annexe B, R11) ; `date_effet` d'une `mise_a_jour` hors de [`date_survenance`, extraction] | exacte | **X** par famille ; la documentation propose « exclure » pour la famille « triangle » et « conserver » pour « engagement » quand la date en cause n'y est pas lue ; ou **H** : dates rejetées tenues pour inconnues selon la relation, puis traitement qui s'enchaîne (annexe B) ; un `a_naitre` n'est jamais rejeté | `date_ordre` : deux dates d'une ligne permutées ; sous-paramètre `date_annee_erronee` (erreur de saisie sur l'année d'une naissance de la famille ou d'une date de mise à jour) | `aucun` |
| **D02b** | Date de saisie antérieure à l'événement | `evenements.date_saisie` < `date_effet` (types non programmables) ; `sinistres.date_saisie` < `date_declaration` ; ligne fille saisie avant sa parente, dont une ligne de `prestations` saisie ou réglée avant l'ouverture de son dossier ou la saisie de sa rente | exacte | **H** : en vue à une date, date de visibilité retenue = max(date de saisie, date d'effet, visibilité de la parente), déclarée au poste `tous`, avec la même valeur pour les deux référentiels. **S** à l'arrêté égal à l'extraction (sans effet), jamais déclarable. | `saisie_anterieure` : date de saisie tirée avant la date d'effet | `extraction` |
| **D02c** | Date hors bornes | Toute date : < 1901-01-01, ou > extraction hors futur admis ; âge hors des bornes de vraisemblance **déclarées dans le plan** (`seuils$d02c_age_min`, `seuils$d02c_age_max`, règles communes) | exacte | **R** pour une date hors domaine ; **S** + **X** par famille pour un âge invraisemblable | `date_hors_bornes` (sous-paramètres : `part_sentinelles`, part de sentinelles ; `part_ages_invraisemblables`, part d'âges invraisemblables) | `cumulatif` |
| **D03a** | Date de naissance manquante | `assures`, `famille` (hors `situation` = `a_naitre`) | exacte | **H** : âge par défaut à la survenance ou à l'affiliation, par segment ; pour un membre de la famille, écart d'âge par défaut à l'assuré (conjoint) ou loi de l'âge du plus jeune enfant (enfants), déclarés dans le plan ; quand d'autres enfants du sinistre ont une naissance valide, l'âge imputé du plus jeune est borné par celui du plus jeune connu ; ou **X** par famille ; **S** pour la famille « triangle », qui ne lit pas la colonne | `manquant_date_naissance` ; sous-paramètre `part_non_au_hasard` (manquant plus fréquent quand l'écart d'âge s'éloigne de la moyenne ou que le lien est `concubin`) | `famille:triangle` |
| **D03b** | Sexe manquant | `assures`, `famille` | exacte | **H** : sexe par défaut, **par poste** et par référentiel ; pour un conjoint, la règle peut se lire relativement au sexe de l'assuré (déclarée dans le plan). Le point prudent dépend du poste : la mortalité basse prolonge une rente et réduit un capital décès attendu. | `manquant_sexe` | `aucun` |
| **D03c** | Salaire manquant | `affiliations.salaire_reference` | exacte | **H** : salaire de référence par défaut, par collège, ou **X** par famille | `manquant_salaire` | `aucun` |
| **D03d** | Situation de famille absente ou périmée, requise par un poste | `assures.situation_familiale`, `assures.date_situation_familiale`, lues par un poste qui les requiert | exacte | **H** : structure familiale par défaut (taux de conjoint, écart d'âge, nombre d'enfants, E2.20) | `manquant_situation_familiale` : effacements ajoutés à l'absence structurelle, qui est un phénomène tiré par la loi vraie | `aucun` |
| **D03e** | Catégorie d'invalidité manquante | `evenements.categorie_invalidite` (types qui l'exigent) | exacte | **H** : catégorie par défaut | `manquant_categorie_invalidite` | `aucun` |
| **D03f** | Période couverte manquante | `prestations` (indemnités journalières, arrérages), `cotisations` | exacte | **H** : règle déclarée (prestation : période de la périodicité contractuelle qui finit à `date_reglement` ; cotisation : période de la périodicité qui commence au premier jour du mois du mouvement), ou **X** par famille | `manquant_periode_couverte` | `aucun` |
| **D03g** *(ajout)* | Date de saisie manquante | `evenements`, `prestations`, `sinistres`, `affiliations`, `famille`, `beneficiaires`, `rentes`, `contrats.date_saisie_fin`, `designations`, `ayants_droit_sante` ; dates qui valent date de saisie (version `1.6`) : `dossiers.date_ouverture`, `catastrophes.date_saisie`, `victimes.date_saisie` | exacte | **S** si l'arrêté égale l'extraction (tout est visible), jamais déclarable ; pour un arrêté antérieur : **H** (ligne entière et partie de ligne : visibilité = max(date d'effet + délai, visibilité de la parente), délai par table dans `seuils$d03g_delai_jours` ; date d'effet d'un dossier : visibilité de son sinistre ; d'une victime : visibilité de sa catastrophe ; d'une catastrophe : `date_evenement`), déclarée au poste `tous`, avec la même valeur pour les deux référentiels ; **X** (`exclure` seul, quatre familles) pour les seules lignes entières ; `X` et `H` déclarables ensemble (`X` pour les lignes entières, `H` pour les parties de ligne) ; une partie de ligne n'admet que `H` | `manquant_date_saisie` | `extraction` |
| **D03h** *(ajout)* | Taux du tarif manquant | `garanties_souscrites.taux_technique_tarif` là où il est requis (§ 3, T4 ; pour la garantie `deces` d'un contrat collectif : si `maintien_deces` vaut `TRUE`) | exacte | **H** : taux du tarif retenu égal à la valeur déclarée par référentiel, décimal dans [−0,05 ; 0,10] (forme des valeurs des hypothèses, après le tableau ; M511, M664 ; la version `1.5` retenait 0 %, M86 ; jugement d'expert documenté dans la fiche de calcul : motif, alternative écartée, effet chiffré) ; déclaré et signalé, avec la liste des garanties souscrites concernées | `manquant_taux_tarif` | `aucun` |
| **D03i** *(ajout, version `1.6`)* | Date d'effet de visibilité manquante | `contrats.date_effet`, `garanties_souscrites.date_effet`, `prestations.date_reglement`, `cotisations.date_mouvement` | exacte | **X** par famille (`exclure` ou `conserver`) à tout arrêté, la date étant aussi une valeur lue par les postes ; sous `conserver`, à un arrêté antérieur à l'extraction, la ligne est de visibilité non déterminée ; à l'arrêté égal à l'extraction, la ligne est visible et sa date inconnue des postes (lecture de Kleene). Les valeurs hors domaine de ces colonnes restent des refus `R` (§ 1.10) | `manquant_date_effet` | `aucun` |
| **D04a** | Prestation sans sinistre | `prestations.id_dossier` manquant ou visant un dossier absent | exacte | **X** par famille ; enjeu = montants | `prestation_orpheline` | `aucun` |
| **D04b** *(extension)* | Autre ligne orpheline | `evenements`, `beneficiaires`, `rentes`, `cotisations`, `victimes`, `designations`, `ayants_droit_sante` : **X** ; `dossiers`, `sinistres`, `affiliations`, `famille`, `garanties_souscrites`, `parametres`, `contrats` : **R** ; (`id_contrat`, `college`) sans garantie souscrite : **R** ; `evaluations_gestion` : **R** de la table seule (§ 7.5) | exacte | selon la table | `orpheline` (tables tirées : `evenements`, `rentes`, `cotisations`) | `aucun` |
| **D05** | Sinistre clos sans prestation ni motif | `sortie` ou `cloture_dossier` au `motif` manquant, sans prestation sur aucun dossier du sinistre | exacte | **H** : motif retenu déclaré (`sans_suite`) et règle de décompte déclarée (compté ou non dans le triangle des nombres) ; **S** | `clos_sans_motif` : motif effacé d'une clôture sans suite vraie | `alternatif` |
| **D06** | Clôture sans justificatif | `sortie` (`reprise_travail`, `deces`), `fin_service` (`deces_beneficiaire`) au `justificatif` manquant ; `cloture_dossier` de motif `regle` sans prestation du dossier, ou `depot_cdc` sans prestation `capital` | exacte pour l'absence ; le caractère erroné d'une clôture n'est pas observable | **S** (clôture retenue) ou **H** (clôture non retenue : dossier valorisé comme ouvert depuis sa dernière information, point prudent des comptes sociaux) | `cloture_sans_justificatif` (justificatif effacé d'une clôture vraie) ; `cloture_erronee` (clôture sans justificatif ajoutée à un dossier vraiment ouvert) ; `cloture_sans_prestation` (prestation justificative supprimée d'un dossier clos) | `alternatif` |
| **D07** | Extinction non enregistrée | Absence de `sortie`, de `fin_service` ou de `cloture_dossier` (`extinction`), sur `rentes` et `dossiers` ; sous-cas D07a à D07c (lignes suivantes) | exacte ; présomptive (D07b) | selon le sous-cas : **H** ou **S** (a, c) ; **S** ou **X** par famille (b) | `extinction_non_enregistree` (événement de sortie ou de clôture supprimé, prestations arrêtées à la date vraie) ; sous-paramètres `deces_connu_ailleurs` et `fin_de_charge` | — |
| **D07a** | Extinction non enregistrée, sous-cas (a) : décès connu ailleurs | Sinistre décès de l'assuré, ou `second_deces` ou `fin_service` (`deces_beneficiaire`) sur un autre dossier du même bénéficiaire, alors que le service continue (`rentes`, `dossiers`) | exacte | **H** (extinction retenue à la date du décès connu) ou **S** | `extinction_non_enregistree`, sous-paramètre `deces_connu_ailleurs` | `alternatif` |
| **D07b** | Extinction non enregistrée, sous-cas (b) : service sans prestation | Aucune prestation depuis plus de N mois, N déclaré (`seuils$d07b_mois`, règles communes) (`rentes`, `dossiers`) | présomptive | **S** ou **X** par famille | `extinction_non_enregistree` | `alternatif` |
| **D07c** | Extinction non enregistrée, sous-cas (c) : fin de charge | Rente d'éducation non éteinte (en service ou suspendue : statut de service, spécification du module `donnees`, § 8.0 bis, point 3), ou dossier `double_effet` ni clos ni de second décès retenu à A, dont **chaque** enfant à charge a atteint sa limite selon la règle déclarée `conventions$limite_age` (règle `atteinte` ou `depassement`, âge `revolu` ou `millesime`) appliquée à `age_limite`, ou à `age_limite_etudes` si `situation` ∈ {`scolarise`, `apprenti`} et si le paramètre existe, hors `prolongation_handicap` avec `situation` = `handicape` (`rentes`, `dossiers`) | exacte | **H** (extinction retenue à la date reconstituée ; naissance manquante : pas d'extinction, D03a) ou **S** | `extinction_non_enregistree`, sous-paramètre `fin_de_charge` | `alternatif` |
| **D08** | Rechute enregistrée comme nouveau sinistre | `sinistres`, `evenements`, `dossiers` | présomptive : nouveau sinistre `arret_travail` du même assuré dont la survenance suit une `sortie` (`reprise_travail`) de moins de `delai_rechute_jours` | **H** : rattachement déclaré (ancienneté depuis la survenance initiale, sinistre compté une fois) ; ou **S** (conservé distinct) | `rechute_nouveau_sinistre` | `alternatif` |
| **D09** | Montant aberrant | `prestations.montant`, `evenements.montant`, `cotisations.montant`, `affiliations.salaire_reference`, `parametres.valeur` | exacte pour un signe contraire au domaine : refus **R** (la ligne est comptée et identifiée ; les postes dont une unité lit la ligne sont arrêtés, § 1.10) ; présomptive pour un écart aux seuils **déclarés dans le plan** (rapport au plafond contractuel ou au salaire, multiple de la médiane du segment) | **S** ; **X** par famille ; jamais de correction (aucune division par 100). Capital fixé (`fixation_capital`) ou réglé différent du capital contractuel reconstitué : détection exacte quand aucune majoration familiale ne s'applique ; traitement **S** + **H** (capital contractuel retenu pour les garanties liées, alternative du capital réglé chiffrée) | `montant_aberrant` ; sous-paramètres `facteur` (ex. 100, centimes saisis en euros), `part_signe_inverse` et `capital_incoherent` (facteur 10 ou deux chiffres permutés) | `cumulatif` |
| **D10** | Incohérence entre garanties | `dossiers`, `garanties_souscrites`, `evenements`, `beneficiaires`, `victimes` ; sous-cas D10a à D10h (lignes suivantes) | exacte | selon le sous-cas : **R** (a, h) ; **S** + **X** (b) ; **S** (c, d) ; **X** (e) ; **H** ou **S** (f). La lettre (g) n'est attribuée à aucun sous-cas depuis la première version du texte ; les lettres ne sont pas renumérotées, pour garder le code D10h cité au § 3 (T17) et par le recensement des méthodes | `incoherence_garanties`, sous-paramètres par sous-cas : `garantie_incompatible` (a), `version_hors_vigueur` (b), `sans_dossier_deces` (c), `passage_sans_invalidite` (d), `qualite_incompatible` (e), `deces_conjoint_partiel` (f), `victime_autre_assure` (h) | — |
| **D10a** | Incohérence entre garanties, sous-cas (a) : garantie incompatible | Garantie ou type de prestation incompatible avec la nature du sinistre (`dossiers`, `rentes`, `prestations`) | exacte | **R** (portée table de la table fille, § 1.10) | `incoherence_garanties`, sous-paramètre `garantie_incompatible` | `aucun` |
| **D10b** | Incohérence entre garanties, sous-cas (b) : version hors vigueur | Version de garantie hors vigueur à la survenance (`dossiers`) ; évaluée aussi sur un dossier visible à A dont la garantie souscrite ne l'est pas (§ 6, règle 1) | exacte | **S** + **X** | `incoherence_garanties`, sous-paramètre `version_hors_vigueur` | `cumulatif` |
| **D10c** | Incohérence entre garanties, sous-cas (c) : dossier décès absent | Dossier de rente ou de double effet sans dossier `deces` du même sinistre alors que la garantie décès est souscrite (`dossiers`) | exacte | **S** | `incoherence_garanties`, sous-paramètre `sans_dossier_deces` | `aucun` |
| **D10d** | Incohérence entre garanties, sous-cas (d) : passage sans garantie invalidité | `passage_invalidite` sans garantie `invalidite` souscrite | exacte | **S** | `incoherence_garanties`, sous-paramètre `passage_sans_invalidite` | `aucun` |
| **D10e** | Incohérence entre garanties, sous-cas (e) : qualité incompatible | Qualité du bénéficiaire incompatible avec la garantie (`beneficiaires` ; matrice de compatibilité après le tableau) | exacte | **X** | `incoherence_garanties`, sous-paramètre `qualite_incompatible` | `aucun` |
| **D10f** | Incohérence entre garanties, sous-cas (f) : décès du conjoint partiel | Décès du conjoint saisi sur un dossier et pas sur l'autre (`second_deces` sans `fin_service` de la rente de conjoint, ou l'inverse) | exacte | **H** (extinction retenue) ou **S** | `incoherence_garanties`, sous-paramètre `deces_conjoint_partiel` | `alternatif` |
| **D10h** | Incohérence entre garanties, sous-cas (h) : victime d'un autre assuré | Victime dont le sinistre est d'un autre assuré (`victimes`) | exacte | **R** (portée table de `victimes`, § 1.10) | `incoherence_garanties`, sous-paramètre `victime_autre_assure` | `aucun` |
| **D11** *(ajout)* | Sinistre hors période de couverture | `sinistres.date_survenance` face aux affiliations de l'assuré et à `contrats` ; `dossiers.id_garantie_souscrite` ; `affiliations.college` ; sous-cas D11a à D11c (lignes suivantes) | exacte, hors portabilité et hors sous-cas du maintien de la garantie décès | selon le sous-cas : **S** + **X** par famille | `hors_couverture` ; sous-paramètres `college_errone` (D11b) et `affiliations_simultanees` (D11c) | — |
| **D11a** | Sinistre hors période de couverture, sous-cas (a) | `sinistres.date_survenance` hors de toute affiliation de l'assuré au contrat de la garantie du dossier, ou hors de la couverture d'un contrat individuel (`contrats`, `affiliations`) | exacte, hors portabilité et hors sous-cas du maintien de la garantie décès (décès pendant un arrêt de travail en cours, survenu pendant une affiliation dont la garantie `deces` porte `maintien_deces` = `TRUE` : « Sous-cas du maintien de D11a », après le tableau) | **S** + **X** par famille | `hors_couverture` | `cumulatif` |
| **D11b** | Sinistre hors période de couverture, sous-cas (b) : collège du dossier | `dossiers.id_garantie_souscrite` dont la garantie souscrite porte le couple (`id_contrat`, `college`) alors qu'aucune affiliation de l'assuré à ce contrat dans ce collège ne couvre la survenance, et qu'une affiliation au même contrat dans un autre collège la couvre | exacte, hors portabilité et hors sous-cas du maintien restreint aux affiliations du collège du dossier ; contrat individuel hors champ | **S** + **X** par famille | `hors_couverture`, sous-paramètre `college_errone` | `cumulatif` |
| **D11c** | Sinistre hors période de couverture, sous-cas (c) : affiliations simultanées | Deux lignes de `affiliations` d'un même assuré au même contrat, dans deux collèges distincts (`affiliations.college`), dont les périodes de couverture se chevauchent (bornes incluses, § 1.4 ; fin ouverte : infinie) | exacte ; une composante de clé manquante ou vide met la ligne hors du contrôle | **S** + **X** par famille | `hors_couverture`, sous-paramètre `affiliations_simultanees` | `cumulatif` |
| **D12** *(ajout)* | Suite d'états impossible | `evenements` (automate du § 4) | exacte | **X** par sinistre, pour la famille « engagement » ; **S** pour les familles « triangle », « risque en cours » et « règle comptable », qui ne lisent pas les états | `suite_impossible` : événement d'état permuté ou dupliqué | `famille:triangle` ; `famille:risque_en_cours` ; `famille:regle_comptable` |
| **D13** *(ajout)* | Instruction absente | `sinistres.date_instruction` manquante pour un sinistre `deces` dont le dossier `deces` a une prestation `capital` | exacte | **H** : dossier double effet (et rentes liées) potentiel, probabilité d'ouverture déclarée, prudente en comptes sociaux, centrale en meilleure estimation ; **S** | `instruction_absente` (famille du sinistre supprimée, dossiers liés supprimés) | `alternatif` |
| **D14** *(ajout)* | Dossier non ouvert | `famille` valable à l'instruction : conjoint vivant de qualité visée par `conjoint_vise` et enfant sous la limite (ou `a_naitre`), sans dossier `double_effet` du sinistre alors que la garantie est souscrite ; constat sur `sinistres` | exacte | **H** : dossier reconstitué et valorisé depuis le sinistre ; **S** | `dossier_non_ouvert` (dossier et événements supprimés) | `alternatif` |

**Écarts à la liste d'E2.4 (à viser) :**
- D03g ajoute la date de saisie manquante aux manquants : elle conditionne la vue à une date.
- D03h ajoute le taux du tarif manquant (M86, décision T1, #14).
- D03i ajoute la date d'effet de visibilité manquante (P18, version `1.6`), et D03g s'étend aux trois dates qui valent date de saisie.
- D04 étend « prestation sans sinistre » à toute ligne orpheline.
- D11 et D12 sont nouveaux ; D13 et D14 viennent du dictionnaire double effet de `docu_actu` (annexe A).
- D02a, D03a, D06, D07 et D09 sont étendus aux cas du double effet (annexe A).
- Aucun défaut d'E2.4 n'est retiré.
- La relecture de D01 et D02 en sous-cas ne change pas la liste ; l'écriture de D07, D10 et D11 en sous-cas lettrés (version `1.6`) non plus.

**Sous-cas du maintien de D11a** (version `1.6` ; décisions M657, M658, M669, M670, M671). Un sinistre `deces` non couvert relève du sous-cas, et n'est pas détecté, si l'assuré a un sinistre `arret_travail`, retenu ou non déterminé, survenu pendant une affiliation à un contrat collectif en cause, de fin connue et antérieure au décès, dont la garantie `deces`, au collège de cette affiliation et dans sa version en vigueur à la survenance de l'arrêt, porte `maintien_deces` = `TRUE`, et si l'arrêt est **en cours à la fin de la couverture et au décès** :
- un arrêt est en cours à la date t si le dernier événement `sortie` ou `rechute` de son sinistre, de date d'effet ≤ t, dans l'ordre du § 4, n'est pas une `sortie` ; sans tel événement, il est en cours ; le `passage_invalidite` ne rompt pas la période ; un événement non déterminé ou une date inconnue rend le verdict inconnu ;
- `maintien_deces` = `FALSE`, ou aucune garantie `deces` à ce collège : hors sous-cas ; valeur inconnue (refusée, version non déterminée) : sous-cas inconnu, sinistre écarté avec la cause directe ; un contrat individuel est hors sous-cas ;
- motif : la clause déclarée couvre le décès survenu avant le terme de la période d'incapacité ou d'invalidité (loi n° 89-1009, art. 7-1, al. 1, deuxième phrase, consolidation LEGI, `LEGIARTI000006756630`, version en vigueur depuis le 18 juillet 2001, lue le 18 novembre 2026, statut « vérifié sur la consolidation », citée sans guillemets jusqu'à la lecture du fac-similé du JO) ; la lecture de l'obligation de la clause (point I1 de #14, point 4) et celle de la portée de la provision de l'engagement (I3, point ouvert P9) ne décident pas si un décès donné est couvert, la valeur déclarée de `maintien_deces` étant prise telle quelle (sa cohérence avec l'obligation légale : #106) ;
- **lecture 1** (jugement d'expert, M669) : le terme de la période, défini par le contrat qui couvre le décès et absent de la base, est lu comme la fin de l'arrêt au sens ci-dessus ; écarts possibles : `sortie` de motif `fin_droits`, terme défini autrement par le contrat ; l'erreur va dans le sens d'un décès détecté D11a, signalé et exclu (S + X), visible au bilan, mais non prudent en comptes sociaux si le décès est couvert ; un paramètre déclaré des motifs de `sortie` qui mettent fin à la période est renvoyé au recensement du poste « maintien de la garantie décès » (#106, #14, point 4) ;
- **lecture 2** (lecture déclarée, non texte de l'art. 7-1, qui ne vise que la résiliation ou le non-renouvellement du contrat ; M670) : la fin d'une affiliation individuelle est assimilée à la résiliation ou au non-renouvellement du contrat ; la clause déclarée en décide ;
- **limite connue** (M671, issue #166) : un décès couvert par le maintien dont l'arrêt est assuré chez un autre organisme d'assurance (base sans sinistre `arret_travail`) est détecté D11a, signalé et exclu.

**Matrice de compatibilité de D10 (e)** (jugement d'expert, visé le 13 novembre 2026 ; point 7 du § 7 de la spécification du module `donnees`) :

| Garantie du dossier | Qualités compatibles |
|---|---|
| `deces` | `conjoint_survivant`, `enfant_a_charge`, `designe`, `heritiers`, `non_identifie` |
| `double_effet` | `enfant_a_charge`, `non_identifie` |
| `rente_conjoint` | `conjoint_survivant` |
| `rente_education` | `enfant_a_charge` |
| `incapacite`, `invalidite` | aucune (l'assuré est le bénéficiaire ; toute ligne de `beneficiaires` est incompatible) |

**Forme de la valeur des hypothèses `H`** (version `1.6` ; M511, M664 ; contrôle par `valider_plan()` avec #99) :

| Motif | Forme de `valeur` | Lue en v1 par |
|---|---|---|
| D02a | `regle` (annexe B) | la vue |
| D02b | `regle` (même valeur aux deux référentiels, poste `tous`) | la vue |
| D03a | `regle` ; les paramètres (âge par défaut par segment, écart d'âge du conjoint, loi de l'âge du plus jeune enfant) se déclarent dans les paramètres du poste | aucun poste du capital décès |
| D03b | liste par clé ; clés `assure`, `conjoint` (`lien` ∈ {`conjoint`, `partenaire_pacs`, `concubin`}), `enfant`, `autre` ; valeurs `F`, `M`, et pour `conjoint` aussi `oppose_assure` ou `identique_assure` | aucun poste du capital décès |
| D03c | liste par clé `<college>=<montant>` : collège du domaine de `college` (§ 3, T4), collèges distincts ; montant de forme `[0-9]+(\.[0-9]+)?` (chiffres, et au plus un point décimal entre deux chiffres ; ni signe, ni exposant, ni séparateur de milliers), donc ≥ 0, fini une fois lu en double, en euros par an | capital décès, P1 et P2 |
| D03d | `regle` (structure familiale par défaut : paramètres du poste) | aucun poste du capital décès |
| D03e | `cat1`, `cat2` ou `cat3` | aucun poste du capital décès |
| D03f | `regle` | capital décès, P3 collectif |
| D03g | `regle` (délai : `seuils$d03g_delai_jours`) | la vue |
| D03h | décimal, dans [−0,05 ; 0,10] (bornes de contrôle de la colonne, § 3, T4) | capital décès, P3 individuel |
| D05 | liste par clé : `motif` ∈ {`sans_suite`, `refus`} ; `decompte` ∈ {`compte`, `non_compte`} | aucun poste du capital décès |
| D06, D07a, D07c, D08, D09, D10f, D14 | `regle` | aucun poste du capital décès |
| D13 | décimal dans [0 ; 1] (probabilité d'ouverture) | aucun poste du capital décès |

**Phénomènes du portefeuille.** Ce ne sont pas des défauts. Ils sont tirés avec la loi vraie, ne reçoivent aucun traitement, et les diagnostics les signalent (M69) :
- déclarations tardives, y compris les décès identifiés par la recherche de l'organisme ;
- ruptures de cadence de déclaration, de saisie et de règlement ;
- radiations et affiliations saisies avec retard ;
- régularisations de prestations et de cotisations ;
- revalorisations ;
- suspensions de service ;
- rechutes correctement saisies ;
- sinistres sans suite motivés ;
- résiliations de contrats (maintien de la garantie décès) ;
- portabilité ;
- catastrophes avec victimes non encore déclarées ;
- information de famille déclarée absente ou périmée (situation, enfants, désignation) ;
- lien et naissance de bénéficiaires désignés non renseignés ; désignation non mise à jour ;
- instruction pendante à l'extraction ;
- couverture partielle des ayants droit santé.

## 10. Forme lisible par machine (ADR 0008, point 2, proposé)

Sous `inst/extdata/dictionnaire/` :
- `tables.csv` : table, objet, clé primaire, clés étrangères, caractère obligatoire ;
- `colonnes.csv` : table, colonne, type, valeurs admises ou bornes, unité, Obl., saisie, colonne de date de saisie de rattachement, futur admis, codes de défauts ;
- `types_evenements.csv` : le § 4, avec l'automate des transitions ;
- `parametres.csv` : le § 5 ;
- `defauts.csv` : le § 9, avec code, traitements admis, paramètre d'intensité et nature de la détection, une ligne par sous-cas lettré après son défaut parent (D07a à D07c, D10a à D10h, D11a à D11c), et deux colonnes (version `1.6`) : `signalement`, nature du `S` de la ligne (colonne « Signalement » du § 9 : `aucun`, `alternatif`, `cumulatif` et `extraction`, seules dans leur cellule, ou `famille:<famille>`, répétable, éléments joints par « ; » ; vide pour un défaut parent, dont la nature se lit sur ses sous-cas), et `parent`, code du défaut parent d'un sous-cas lettré (le code sans sa lettre, quand ce code est une ligne du § 9), vide sinon ;
- `filiation.csv` : l'annexe A, une ligne par colonne du dictionnaire double effet de `docu_actu` ;
- `controles.csv` : les codes des contrôles de structure du § 1.10, avec leur traitement (`R` ou `S`, colonne `traitement`, version `1.6`) ; la portée « ligne, ou table pour une colonne de clé » s'y écrit `ligne_table`.

Un test de concordance compare ces fichiers aux tableaux du présent texte, que le module `donnees` lit et que le simulateur respecte. Les tableaux de ce texte gardent donc une forme régulière.

## 11. Points ouverts (à trancher par le mainteneur)

| N° | Point | Recommandation | Qui |
|---|---|---|---|
| P1 | Écarts à la liste des tables d'E2.1 et de l'ADR 0008 (§ 2.2) ; « colonne facultative » devient « table facultative » (M68) | **Visé le 7 novembre 2026.** Mettre E2.1, l'ADR 0008 (annotation) et `CONTEXT.md` (« Évaluation de gestion ») en accord | `architect` pour l'ADR et `CONTEXT.md` |
| P2 | Dates de saisie des affiliations, des prestations, des bénéficiaires et des rentes (ADR 0008 laissait la question au dictionnaire) | **Visé le 7 novembre 2026.** Les porter, comme proposé : sans elles, la population couverte et les paiements à un arrêté antérieur ne se reconstituent pas | — |
| P3 | Montants de service portés par le journal des événements plutôt que par une table d'état | **Visé le 7 novembre 2026** (§ 2.2, point 4) | — |
| P4 | Une seule assiette par affiliation en v1 (`salaire_reference`), commune à toutes les garanties | **Visé le 7 novembre 2026** pour la v1 ; une assiette par garantie (tranches distinctes) se traitera par une nouvelle version | — |
| P5 | Nature de sinistre `iad` et `option_iad` | Conserver en attente du recensement des méthodes du capital décès (E1.5 ; B1, issue 5) | Recensement, puis mainteneur |
| P6 | Rentes d'accident du travail et de maladie professionnelle (taux d'incapacité permanente) | Hors v1 ; catégories `cat1` à `cat3` seulement | Mainteneur |
| P7 | Colonne inconnue du dictionnaire | **Visé le 7 novembre 2026** : refus (contrat strict) plutôt qu'une colonne ignorée avec signalement | — |
| P8 | Capitaux non réclamés : champ (décès non connus de l'organisme), délai et effet du dépôt à la Caisse des dépôts et consignations, taux de revalorisation légale | Le dictionnaire fournit `canal_declaration`, `depot_cdc` et `dont_revalorisation`, sans règle | `regulatory` (#14, point 5 ; #13) |
| P9 | Portée du maintien de la garantie décès (tous les arrêts, ou après résiliation seulement) | Les deux lectures se calculent sur ce dictionnaire. Le rattachement du maintien est tranché (provision mathématique vie, option `rattachement` du plan, M82, #14). L'existence de la clause est une donnée de la base (`garanties_souscrites.maintien_deces`, version `1.6`) ; sa portée reste ouverte | `regulatory` (#14, point 4) |
| P10 | Non-cumul de la PPNA et de la PREC avec la provision mathématique vie | **Soldé** par la lecture établie de `regulatory`, point 7 de #14 : pas de PPNA ni de PREC sur une garantie vie (R343-3) ; le dictionnaire fournit `code_garantie` et `nature_contrat` | — |
| P11 | Contrat individuel : souscripteur = assuré en v1 | **Visé le 7 novembre 2026** ; un souscripteur distinct, hors v1 | — |
| P12 | Bornes de contrôle (`taux_technique_tarif` dans [−0,05 ; 0,10], dates ≥ 1901-01-01) | **Visé le 7 novembre 2026** comme jugement d'expert ; les bornes d'âge restent déclarées dans le plan | — |
| P13 | Filiation avec les douze tables du dictionnaire double effet de `docu_actu` (M17) | **Soldé** par l'annexe A (avis d'`actuary` et décisions du mainteneur du 7 novembre 2026) | — |
| P14 | `situation_familiale` écrasée : dernière valeur déclarée, avant la radiation pour un assuré décédé ou radié, datée par `date_situation_familiale` | **Visé le 7 novembre 2026 sous cette forme reformulée** ; la limite est restituée dans le rapport figé | — |
| P15 | Historique antérieur à la fenêtre tronqué (événements du stock perdus à une migration) | **Visé le 7 novembre 2026** : pas de défaut en v1 ; l'extraction exige l'historique complet du stock (§ 1.9) ; un défaut « premier état manquant » pourra être ajouté par une nouvelle version | — |
| P16 | Exclusion déclarée par famille de calcul (et non globale) | **Visé le 7 novembre 2026** : une date de déclaration incohérente rend un triangle faux, sans toucher la valeur actuelle probable d'une rente en service | — |
| P17 | Base à plusieurs dates d'extraction pour le réalisé / attendu (ADR 0008, question non réglée) | Le dictionnaire suffit à une extraction unique vue à deux dates ; à trancher avec B10 | Mainteneur, B10 |
| P18 | Conditions d'usage des données du contrat frais de santé couplé (`ayants_droit_sante`, `affiliations.sante_organisme`, `affiliations.structure_cotisation_sante`, `adherents.sante_couplee`) pour provisionner les garanties décès, dont le double effet | **Soldé (version 1.2).** Lecture de `regulatory` du 7 novembre 2026, reprise de `docu_actu` (M132 (1)) et transposée aux trois types d'organismes d'assurance : emploi admis à quatre conditions cumulatives, que l'organisme d'assurance apprécie et documente avec son délégué à la protection des données ; l'outil ne les vérifie pas. (1) **Même responsable du traitement** : le contrat frais de santé et la garantie décès sont portés par la même personne morale, non par un autre organisme du même groupe. (2) **Finalité compatible** : traitement ultérieur apprécié selon le règlement (UE) 2016/679, art. 6, § 4, a) à e), le lien tenant à l'obligation légale de constituer les provisions (CA L351-2, applicable aux mutuelles par CMUT L212-1 et aux institutions de prévoyance par CSS L931-9), citée à l'appui de la compatibilité et non comme fondement distinct (décision du mainteneur, écart de formulation avec M132 (1) de `docu_actu`). (3) **Aucune donnée de santé** au sens de l'art. 4, 15), et de l'art. 9, § 1 (loi n° 78-17, art. 6) : seuls le lien, le sexe, la date de naissance et les dates de couverture sont extraits, sans remboursement, soin ni motif de dispense (lecture A de `regulatory`, retenue par le mainteneur). (4) **Minimisation, pseudonymisation et information** : base pseudonymisée, sans nom, adresse ni NIR, qui reste une donnée personnelle (considérant 26) ; usage agrégé ; conservation limitée (art. 5, § 1, c) et e)) ; information des ayants droit (art. 14, § 4). En revue externe, la remise de la base à un tiers suit le cadre fixé par l'organisme (art. 28 si le tiers est sous-traitant). À défaut, la méthode s'exécute sans T20 ni ces colonnes. Le cadre des données de sinistres d'arrêt de travail relève de l'issue #23. | Mainteneur (visa du 7 novembre 2026) ; pour une extraction réelle, l'organisme d'assurance et son DPO |

## Annexe A. Filiation avec le dictionnaire double effet de `docu_actu` (M17, P13)

Source : `docu_actu`, `docs/specifications/dictionnaire-base-double-effet.md` (« DE »), visé par son mainteneur le 1er novembre 2026 (M135), dont les colonnes sont exactement celles qu'écrit son générateur (`exemples/provisionnement/double-effet/generer_donnees.R`, fonction d'écriture de la base). Une ligne par table de DE ; « reprise » = même nom et même sens ; les colonnes de cohérence propres à la v1 (dates de saisie, clés techniques) ne sont pas listées.

### A.1 Tables et colonnes

| Table DE | Table(s) v1 | Colonnes reprises | Colonnes renommées (DE → v1) | Colonnes non reprises et motif |
|---|---|---|---|---|
| T1 `contrat.csv` | `contrats`, `garanties_souscrites`, `parametres` | `id_contrat`, `date_effet`, `conjoint_vise`, `non_remariage`, `prolongation_handicap`, `maintien_double_effet`, `versement_double_effet`, `clause_type_beneficiaire` (domaine étendu de `autre`) | `echeance` → `mois_echeance` + `jour_echeance` ; `preavis_resiliation_mois` → `preavis_mois` ; `date_resiliation` → `date_fin` (+ `motif_fin`, `date_saisie_fin`) ; `capital_deces_pct_salaire` → `parametres` (`deces`, `taux_capital`), en fraction ; `capital_double_effet_pct` → (`double_effet`, `taux_capital`) ; `limite_age_enfant` → (`double_effet`, `age_limite`) ; `limite_age_enfant_etudes` → (`double_effet`, `age_limite_etudes`) ; `delai_double_effet_mois` → (`double_effet`, `duree_garantie_mois`) ; `age_limite_conjoint` → (`double_effet`, `age_limite_conjoint`) ; `revalorisation_garantie_pct` → (`double_effet`, `taux_revalorisation`) ; `taux_technique_tarif_pct` → `taux_technique_tarif` | aucune |
| T2 `adherents.csv` | `adherents`, `contrats`, `garanties_souscrites` | `id_adherent`, `sante_couplee` | `date_adhesion` → `contrats.date_effet` ; `date_radiation` → `contrats.date_fin` (motif `resiliation_adherent`) ; `gestionnaire` → `contrats.gestionnaire` ; `date_debut_gestion` → `contrats.date_debut_gestion` ; `option_rente_education` → `garanties_souscrites` (`code_garantie` = `rente_education`) | aucune (contrat multi-employeurs : un contrat par adhérent, § 2.2, point 7) |
| T3 `assures.csv` (une ligne par affiliation) | `assures` (personne), `affiliations` | `designation`, `date_designation`, `sante_organisme`, `structure_cotisation_sante` (portées par `affiliations`) | `id_assure` → `id_affiliation` ; `id_personne` → `assures.id_assure` ; `id_adherent` → `affiliations.id_contrat` (lien par `contrats.id_adherent`) ; `sexe` (`F`, `H`) → `sexe` (`F`, `M`) ; `naissance` → `date_naissance` ; `date_affiliation` → `date_debut` ; `date_radiation` → `date_fin` ; `motif_radiation` → `motif_fin` (`depart` → `depart_entreprise`, `radiation_adherent` → `resiliation_contrat`) ; `date_fin_portabilite` → affiliation `type_affiliation` = `portabilite` ; `salaire_annuel` → `salaire_reference` ; `situation_famille` → `situation_familiale` ; `nb_enfants_charge` → `nombre_enfants_charge` ; `date_situation_famille` → `date_situation_familiale` | aucune |
| T4 `beneficiaires.csv` (désignations nominatives des vivants) | `designations` (T19 ; la table v1 `beneficiaires` est le bénéficiaire d'un dossier, autre entité) | `rang`, `lien` (`partenaire` → `partenaire_pacs`), `sexe` | `id_beneficiaire` → `id_designation` ; `id_assure` → `id_affiliation` ; `naissance` → `date_naissance` ; `quote_part_pct` → `quote_part` (fraction) | aucune |
| T5 `ayants-droit-sante.csv` | `ayants_droit_sante` (T20) | `id_ayant_droit`, `type`, `sexe` | `id_assure` → `id_affiliation` ; `id_personne` → `id_assure_membre` (renseigné seulement si la personne est assurée : la v1 n'a pas de référentiel de personnes hors des assurés) ; `naissance` → `date_naissance` ; `date_debut` → `debut_couverture` ; `date_fin` → `fin_couverture` | aucune |
| T6 `maintien.csv` | `sinistres` (`arret_travail`), `evenements` | `id_assure` (sens : personne) | `id_arret` → `id_sinistre` ; `date_arret` → `date_survenance` (premier jour d'arrêt, avant franchise, § 3, T9) ; `date_invalidite` → `passage_invalidite.date_effet` ; `date_fin` + `motif_fin` → événement `sortie` (`reprise` → `reprise_travail`, `retraite`, `deces`) | aucune (l'arrêt est un sinistre, G5) |
| T7 `premiers-deces.csv` | `sinistres` (`deces`), `dossiers` (`deces`), `prestations` (`capital`), `victimes` | `id_sinistre`, `date_declaration`, `date_instruction` | `id_personne` → `sinistres.id_assure` ; `date_deces` → `date_survenance` ; `canal` → `sinistres.gestionnaire` (`canal_declaration` est une colonne nouvelle : qui déclare) ; `capital_deces` → `prestations.montant` ; `date_reglement` → `prestations.date_reglement` ; `id_catastrophe` → `victimes.id_sinistre` (seule source, § 3, T9) ; `statut_instruction` → reconstitué : `instruite` = `date_instruction` renseignée, `en_cours` = manquante sans capital réglé, `non_instruite` = D13 | `id_assure` (affiliation) : déduit des dates de couverture (D11) ; `sexe`, `naissance` du décédé : une seule source, `assures` (§ 2.2, point 7) |
| T8 `famille-instruite.csv` | `famille` | `id_membre`, `id_sinistre`, `sexe`, `situation`, `date_deces`, `date_saisie` ; clé (`id_membre`, `date_saisie`) | `role` + `lien` → `lien` (`marie` → `conjoint`, `pacse` → `partenaire_pacs`, `concubin`, rôle `enfant` → `enfant`) ; `id_personne` → `id_assure_membre` ; `naissance` → `date_naissance` | aucune |
| T9 `dossiers.csv` | `dossiers` (`double_effet`) | `id_dossier`, `id_sinistre`, `date_ouverture` | `statut`, `date_statut` → état reconstitué des événements (aucun champ dérivé) : `en_cours` = sans clôture ; `capital_du` = `second_deces` ou `fixation_capital` sans prestation ; `clos_reglement` = `cloture_dossier` (`regle`) ; `clos_extinction` = `cloture_dossier` (`extinction`) ; `clos_cdc` = `cloture_dossier` (`depot_cdc`) | aucune |
| T10 `suivi-dossiers.csv` | `evenements`, `prestations` | `id_dossier`, `date_effet`, `date_saisie` ; types `demande_mise_a_jour`, `second_deces` | `id_suivi` → `id_evenement` ; `mise_a_jour_recue` → `mise_a_jour` ; `fin_de_charge` → `cloture_dossier` (`extinction`) ; `reglement` → prestation `capital` + `cloture_dossier` (`regle`) ; `depot_cdc` → `cloture_dossier` (`depot_cdc`) + prestation `capital` ; `source` → `source_information` (`propre_sinistre` → `sinistre_propre`, ajout de `autre`) ; `montant` → `prestations.montant` | aucune |
| T11 `catastrophes.csv` | `catastrophes` | `id_catastrophe` | `date` → `date_evenement` ; `nature` → `nature_catastrophe` (`accident` → `accident_collectif`, `epidemie` repris) | aucune |
| T12 `victimes.csv` | `victimes` | `id_catastrophe`, `id_assure` (sens : personne), `date_deces` | `date_liste` → `date_saisie` ; clé (`id_catastrophe`, `id_assure`) → `id_victime` | aucune |
| Fichiers `diagnostic-` | registre des défauts (§ 9) ; loi vraie (hors dictionnaire) | `diagnostic-defauts.csv` ↔ registre (valeur propre, valeur injectée) | — | `diagnostic-familles.csv`, `diagnostic-dossiers.csv`, `diagnostic-premiers-deces-tardifs.csv` : vérité du simulateur, à spécifier avec le module `simulation` (§ 0) |

### A.2 Défauts, options et paramètres structurels

| DE | v1 | Remarque |
|---|---|---|
| D4 `instruction_absente` | D13 | — |
| D16 `dossier_non_ouvert` | D14 | — |
| D1 `naissance_conjoint_absente` | D03a | traitement du membre de la famille précisé |
| D2 `sexe_conjoint_absent` | D03b | règle relative au sexe de l'assuré |
| D3 `naissance_enfants_absente` | D03a | borne par le plus jeune enfant connu |
| D7 `dates_incoherentes` | D02a (sous-paramètre `date_annee_erronee`) | traitement **H** « date rejetée » ajouté |
| D6 `extinction_non_enregistree` | D07 (c) (sous-paramètre `fin_de_charge`) | — |
| D11 `capital_incoherent` | D09 (sous-paramètre `capital_incoherent`) | capital contractuel retenu pour les garanties liées |
| D17 `cloture_sans_justificatif` | D06 (sous-paramètre `cloture_sans_prestation`) | — |
| option `declaration_en_double` | D01b | — |
| option `assure_non_rattache` | D11 | rapprochement par la personne |
| option `manquant_non_au_hasard` | D03a, sous-paramètre `part_non_au_hasard` | — |
| option `rupture_cadence` | phénomène (ruptures de cadence) | — |
| option `portabilite_absente` | aucun défaut en v1 | phénomène à tirer, s'il est retenu, par la loi vraie du module `simulation` |
| option `situation_ecrasee` | convention P14 | la v1 retient la dernière valeur déclarée avant la radiation, datée |
| paramètres structurels de l'information de famille (M132 (6) de `docu_actu`) | phénomènes du § 9 | loi vraie du module `simulation` |

### A.3 Cas fixés

Les cas fixés de DE (dossier témoin ; décès simultanés, instruit ou non ; capital dû non réclamé ; dépôt à la Caisse des dépôts et consignations ; enfant handicapé ; événement catastrophe avec un couple d'assurés ; enfant posthume) sont à reporter dans la spécification du module `simulation`. Chacun s'écrit dans le présent dictionnaire : `famille` (`date_deces`, `situation`, `id_assure_membre`, corrections datées), `cloture_dossier` (`depot_cdc`, `extinction`), `garanties_souscrites.prolongation_handicap`, `victimes.date_deces`, D13.

## Annexe B. D02a sous `H` : dates rejetées par relation (version `1.6`, #90)

*Décisions du mainteneur M510 (tableau du projet de dictionnaire `1.6`, § 5.2, R3 : les deux dates), M662 (R11 : enfant né après la survenance hors de la relation, quel que soit le délai, amende le § 5.3 du projet), M661 et M688.*

**Règle générale.** Sous `H`, chaque date rejetée est **tenue pour inconnue** dans la vue, et non pour « manquante » au sens de sa colonne : jamais pour une fin ouverte, un fait non survenu ou une instruction pendante (§ 1.4). Les autres valeurs de la ligne restent lues. Le traitement qui s'enchaîne est, dans l'ordre : (1) la règle écrite pour la relation (tableau ci-dessous) ; (2) sinon, le traitement **déclaré** du défaut de manquant de la colonne, s'il existe : D03a pour une date de naissance, D03f pour une période ; (3) sinon, la valeur reste inconnue : lecture de Kleene par les familles ; une condition connue décide si elle le peut, sinon le poste est arrêté (`parametre_non_determine`, ou motif propre à la famille). Pour une période de `cotisations` ou de `prestations`, les deux bornes sont tenues pour manquantes et D03f s'enchaîne (`H`, règle du dictionnaire aux deux bornes ; `conserver`, arrêt `parametre_non_determine` ; `X`, exclusion).

**Où.** Dans la vue, une seule implémentation pour toutes les garanties : la vue expose les dates rejetées comme inconnues ; les lignes rejetées sont des lignes d'hypothèse de la vue (motif D02a) ; aucune famille ne redétecte D02a ; **la visibilité n'est pas modifiée** et se calcule sur les dates brutes (jugement d'expert : D02a dit qu'une date est fausse, non que la ligne était inconnue à A).

**Déclaration exigée.** Une ligne dont une date est tenue pour inconnue sous D02a `H` exige la déclaration du défaut de manquant qui s'enchaîne (D03a, D03f), comme une ligne de ce défaut. Les comptes de détection de D03a et de D03f restent ceux de leurs manquants propres.

| N° | Relation de D02a | Colonne du constat | Dates tenues pour inconnues | Traitement qui s'enchaîne | Motif |
|---|---|---|---|---|---|
| R1 | `contrats` : `date_effet` > `date_fin` | `date_fin` | les deux | Kleene (aucun défaut de manquant) | règle générale |
| R2 | `contrats` : `date_effet` > `date_terme` | `date_terme` | les deux | Kleene | règle générale |
| R3 | `contrats` : `date_effet` > `date_debut_gestion` | `date_debut_gestion` | les deux | Kleene | règle générale |
| R4 | `garanties_souscrites` : `date_effet` > `date_fin` | `date_fin` | les deux | Kleene | règle générale |
| R5 | `affiliations` : `date_debut` > `date_fin` | `date_fin` | les deux | Kleene | règle générale |
| R6 | `ayants_droit_sante` : `debut_couverture` > `fin_couverture` | `fin_couverture` | les deux | Kleene | règle générale |
| R7 | `prestations`, `cotisations` : `debut_periode` > `fin_periode` (longueur ≤ 0) | `fin_periode` | les deux bornes | D03f | règle écrite (deux bornes) |
| R8 | `assures.date_naissance` > `sinistres.date_survenance` | `sinistres.date_survenance` | les deux ; la naissance de l'assuré est inconnue dans toutes ses lectures, car c'est un fait de la personne à source unique (§ 2.2, point 7) | D03a pour la naissance ; Kleene pour la survenance | règle générale |
| R9 | `sinistres` : `date_survenance` > `date_declaration` | `date_declaration` | les deux | Kleene | règle générale |
| R10 | `sinistres` : `date_declaration` > `date_instruction` | `date_instruction` | les deux ; l'instruction inconnue ne vaut pas « non instruit » | Kleene | règle générale |
| R11 | `famille.date_naissance` > survenance du sinistre rattaché, hors `lien` = `enfant` (un enfant né après la survenance, déclaré `a_naitre` puis né ou saisi directement comme né, n'est pas rejeté, quel que soit le délai : M662) | `famille.date_naissance` | la seule naissance du membre (**règle écrite**) | D03a | la survenance est la référence de l'instruction, partagée par tous les membres |
| R12 | `evenements` : premier état (`entree_incapacite`, `entree_invalidite`) daté autrement que la survenance | `evenements.date_effet` | la seule date de l'événement (**règle écrite**) | Kleene | T13 définit cette date comme égale à `date_survenance` (§ 4) : la survenance est la source de définition |
| R13 | `evenements` : `mise_a_jour` hors de [survenance, extraction] | `evenements.date_effet` | la seule date de l'événement (**règle écrite**) | dernière information valide précédente, à défaut instruction, à défaut survenance | règle du § 9 |

Un `a_naitre` n'est jamais rejeté.
