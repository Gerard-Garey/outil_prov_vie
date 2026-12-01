# Spécification de la branche B4 — rentes de conjoint et d'éducation en service (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 1er décembre 2026 (consultation 0b-1 de la branche `claude/rentes-conjoint-education`, PR #278, issues #107, #279 et #280). Mesures sur `32beccf` avec R 4.3.3 et `provie` 0.24.0, installé depuis `git archive`.*
>
> *Statut de la partie A : **visée par le mainteneur le 01/12/2026** (visa 0d-1, option recommandée de chacune des questions QA1 à QA16 ; numéros M à venir, à partir de M1025, consignés par `architect`). QA9 (a) amende M1014 : les couples sont déclarés au rang 4b. QA16 : la table unique de 2024 est une variante déclarée. La partie A est versée par la session au rang 0, avant le code de #107. La partie B (#281, #282, révision 8 du recensement) suivra en 0b-2, après l'acceptation de l'ADR 0014.*
>
> *Renvois : feuille de route, § 1.28 et son plan (P0 à P8), M1010 à M1024 (§ 4.9) ; ADR 0014 (proposé), où la base construite est le second adaptateur du seam (point 32) ; lecture 0r de `regulatory-approfondi` (01/12/2026) ; erratum `1.0.33` du § 5.8 de la spécification de B2 (#107), versé avec la présente partie.*
>
> *Les parties A et B de ce document ne se confondent pas avec celles de la spécification de B3 : un renvoi s'écrit « spécification de B4, § A.n ».*
>
> *Version `1.0.0` (partie A ; voir l'historique).*

## A. Partie A : préalables (#107, #279, #280 ; visa 0d-1)

*Décisions du visa 0d-1 (option recommandée de chacune ; numéros à partir de M1025) : QA1, ligne #107 (§ A.1) ; QA2, domaine (§ A.3) ; QA3, hors domaine (§ A.6) ; QA4, format (§ A.2) ; QA5, sexe (§ A.8) ; QA6, mortalité vraie (§ A.12) ; QA7, remariage (§ A.12) ; QA8, base de `-08` (§ A.13) ; QA9, couples au rang 4b (§ A.19) ; QA10, grain de la vérité (§ A.16) ; QA11, conditionnement (§ A.16) ; QA12, D07a et D10f (§ A.15) ; QA13, couples (§ A.19) ; QA14, stock (§ A.13) ; QA15, enfants et capital décès (§ A.13) ; QA16, interprétation 2 (§ A.24).*

### A.0 Objet, sources, mesures

**Objet.** La partie A fixe trois choses :
- la forme de la ligne `hors_axes_derniere_valeur` à plusieurs axes (erratum du § 5.8 de B2, #107) ;
- le format de table par génération (#279) ;
- la loi vraie des rentes, le jeu `v1-modeste-08`, la vérité de P5, la base construite des rentes et les trois couples (#280).

**Sources lues.**
- Feuille de route : § 1.28 et son plan (P0 à P8), § 4.9 (M1010 à M1024).
- ADR 0014 (proposé ; points 4 à 9, 15 à 21, 29 à 32).
- Synthèse 0r.
- Issues #107, #279 (avec le commentaire 7322428914), #280.
- Spécification de B2 : § 5.8 en version `1.0.32`, § 7.8.
- Recensement, révision 7 : § 3.5, § 6, § 8.
- `docs/exigences.md` : E2.3, E2.11, E2.15, E2.20, E2.23, E4.9.
- Dictionnaire `1.6` : `colonnes.csv`, `types_evenements.csv`, `parametres.csv`, `defauts.csv`, et `dictionnaire-base-v1.md` § 1.9 et T8.
- Code lu à `32beccf` :
  - `R/tables.R:58-72` (formats), `:100-150` (construction), `:220-225` (`convertir_lx_qx`), `:244-278` (`probabilite`), `:613-640` (`indicateur_hors_axes`) ;
  - `R/simulation.R:59-75` (règle de `VERSION_SIMULATEUR`), `:84-128` (`DEFAUTS_SIMULES`), `:141-151` (`SCHEMA_VERITE`), `:199-296` (`simuler_base`), `:334-345` (graines), `:635-641` (familles) ;
  - `R/outils.R:25-30` (`MOTIFS_REFUS`) ;
  - `tests/references.R`, `tests/b2_bases.R`, `tests/jeux_v1.R`, `tests/test_reproductibilite.R:221-243`.

**Mesures.** Les scripts n'ont pas été versés au dépôt ; ils sont dans le scratchpad de la consultation. Les sorties sont citées ci-dessous.

| Mesure | Script | Sortie citée |
|---|---|---|
| M1 : formats, versions | `m1.R` | `formats_tables()` : `lx_age`, `serie_tme_mensuelle` ; `VERSION_SIMULATEUR 2`, `VERSION_LOI_VRAIE 2` ; 12 défauts simulés |
| M2 : `probabilite()` sur une table à deux axes faite à la main, avec une cellule NA | `m1.R` | `[1] 0.01 NA 0.04 0.05 0.01`, `attr(,"hors_axes") [1] 4 5`. Le point (72, 1950), dont la cellule est NA, rend **NA sans aucun signal**. Sans `hors_axes` déclaré, la même cellule rend `NA` avec `hors_axes integer(0)`, sans erreur. Le point (69, 1950) est ramené à l'âge 70 et lu 0,01 |
| M3 : `indicateur_hors_axes()` sur deux axes | `m1.R` | erreur « table à un axe attendue (forme de la ligne pour plusieurs axes non fixée) » |
| M4 : ligne B2 à un axe ; axe date | `m1.R` | `usage=mortalite_tarif;identifiant=mortalite_fictive_b2;id_contrat=C1;axe=age;valeurs=39,43,44`, `valeur_retenue` 4 ; sur l'axe date, `valeurs=24287,24300` (des rangs, pas des mois) |
| M5 : jeux existants | `m5.R` | `-04` et `-07` : 4 décès, 2 conjoints, aucun enfant. `-06` : 30 décès (27 en collectif, dont 12 avec un conjoint bénéficiaire), 16 conjoints, aucun enfant. Les seules rentes sont d'invalidité. Simulation de `-06` : 1,07 s, base `identical()` au jeu versionné. Tailles : 160 417, 758 871 et 172 415 octets |
| M6 : table fictive par génération | `m6.R` | § A.9 |
| M7 : ordre de grandeur du stock | `m8.R` | prototype hors package, 200 répétitions (§ A.17) |
| M8 : base construite des rentes | `base_rentes.R`, `m9.R`, `m11.R` | § A.18 |
| M9 : plan décès seul sur la base des rentes | `m10.R` | `calculer_provisions()` refuse avec `declaration_manquante` (« 15 ligne(s) de declarations_requises ; première : … D03a … ») |

### A.1 #107 : erratum du § 5.8 de la spécification de B2 (version `1.0.33` ; QA1 (a))

La puce **S3** du § 5.8 est remplacée par le texte suivant. Rien d'autre ne change. Les consignes de versement, citation de la puce actuelle comprise, accompagnent la présente partie.

> - S3 : une ligne d'`indicateurs` par **unité, usage, table et axe sorti**. Ses colonnes :
>   - `regle = "hors_axes_derniere_valeur"`, `poste`, `garantie`, `valeur_regle = NA` ;
>   - `valeur_retenue` : nombre de points de l'unité lus hors de **cet axe**, répétitions comprises (double). Un point hors de deux axes compte dans les deux lignes : la somme des lignes d'une unité peut donc dépasser le nombre de points lus hors des axes. Un point **hors domaine** (§ A.6) ne compte dans aucune ligne, puisqu'il n'est jamais extrapolé ;
>   - `depassement = TRUE` ;
>   - `detail = "usage=<usage>;identifiant=<identifiant de la table>;<clé>=<identifiant de l'unité>;axe=<axe>;valeurs=<valeurs de cet axe hors de ses bornes, distinctes, croissantes, jointes par ,>"`.
>
>   La **clé** est `id_contrat` pour une unité contrat (P3) et `id_dossier` pour une unité dossier (P1, P2, rentes). Quand un dossier porte plusieurs rentes, ses points sont réunis sous la clé du dossier, dans l'ordre des rentes (tri radix de `id_rente`) : on n'écrit aucune ligne par rente (M1022).
>
>   Les **valeurs** d'un axe `date` s'écrivent `AAAA-MM`, rang r → `sprintf("%04d-%02d", r %/% 12, r %% 12 + 1)`. Celles des autres axes s'écrivent comme aujourd'hui.
>
>   **Ordre des lignes** : après les lignes `A132_1`, par unité dans l'ordre des unités, puis par usage dans l'ordre d'appel, puis par axe dans l'ordre de `names(table$axes)`.
>
>   Pour une table à un axe et une unité contrat, la ligne est inchangée, octet pour octet.
>
>   **Une seule implémentation** : `indicateur_hors_axes(table, points, valeurs, usage, cle, id_unite, poste, garantie)`, où `cle` vaut `id_contrat` ou `id_dossier`, et rien d'autre. La forme à un argument `id_contrat` disparaît, et `provisions_individuelles()` passe `cle = "id_contrat"`. Une famille ne construit jamais la ligne elle-même.

**Effet.** Aucun résultat ne change, pour deux raisons :
1. Les dix couples ne lisent que des tables à un axe, sous une clé contrat.
2. L'axe date n'est joignable par aucun plan : `serie_tme` n'admet que `refus` (`R/plan.R:568`). La nouvelle écriture `AAAA-MM` ne s'exerce donc que par appel direct. Sur M4, elle rend `valeurs=2023-12,2025-01`.

### A.2 #279 : format `lx_generation` (QA4 (a))

| Champ | Valeur |
|---|---|
| `format` | `lx_generation` |
| `nature` | `mortalite` |
| `colonnes` | `generation;age;lx`, dans cet ordre |
| `types` | `integer;integer;numeric` |
| `description` | « Table de mortalité par génération en effectifs de survivants : générations entières consécutives croissantes ; par génération, âges entiers consécutifs croissants à partir d'un premier âge propre à la génération, au moins deux ; lx fini, positif ou nul, non croissant, le premier strictement positif » |
| `conversion` | `convertir_lx_qx_generation` |

**Choix de la disposition.** Le format est long : une ligne par couple (génération, âge), lignes triées par génération puis par âge.

**Disposition native.** Elle n'a pas été relevée : 0r n'a pas lu le fac-similé. L'indication tirée des versions électroniques (âges en lignes, générations en colonnes, par blocs de onze) n'est pas reprise : un format long n'exige aucune règle de blocs. La transcription depuis la forme native se fait hors du moteur : `lecture::lire_table()`, `outil_tables` ou #284.

**Cellules « - ».** Une cellule « - » de la table unique s'écrit par l'**absence de la ligne** correspondante.

**Statuts admis.** Ceux de `STATUTS_TABLE`. Les tests et les plans de référence n'emploient que `fictive` (M1015).

**Empreinte.** La règle de `construire_table()` ne change pas : nom puis valeurs de chaque colonne, dans l'ordre du format.

### A.3 Forme du domaine : premier âge propre à chaque génération (QA2 (a))

**Règle.** Chaque génération a son premier âge et son dernier âge. Ses âges sont consécutifs entre les deux, sans trou. Le **domaine** de la table est l'ensemble des cellules (âge, génération) où q est défini.

**Pourquoi (a) plutôt que (b).** Une table rectangulaire avec troncature déclarée ne peut garder une table unique de A132-18-1 qu'en perdant des cellules utiles. D'après la structure relevée par 0r (cellules présentes si génération + âge ≥ 1996), un rectangle plein qui va jusqu'à la génération 1930 doit commencer à l'âge 66 ou après. La génération 1990 perdrait alors ses âges 34 à 65, alors que tout arrêté postérieur à 2024 les lit (année civile ≥ 2024 > 1996). La forme (a) garde toutes les cellules présentes, et le rectangle (TGH05, TGF05) en est un cas particulier.

*Statut* : jugement d'expert sur une structure relevée par script, sans aucune valeur de table lue.

### A.4 Contrôles à la construction (refus `format_table_inconnu`)

Le message suit la forme « table <id> (format lx_generation) : <contrainte>, ligne <k> ». On contrôle dans l'ordre suivant, et on refuse à la première ligne en défaut :

1. au moins deux lignes ;
2. génération manquante ;
3. âge manquant ;
4. générations non triées ou non consécutives : l'écart entre deux lignes successives doit être 0 ou 1 (« générations entières consécutives croissantes attendues ») ;
5. génération de moins de deux âges (« au moins deux âges par génération ») ;
6. âge négatif ;
7. âges non consécutifs dans une génération (« âges entiers consécutifs croissants attendus (par génération) ») ;
8. `lx` manquant ou non fini ;
9. `lx` négatif ;
10. premier `lx` d'une génération nul (« premier lx de la génération nul ; strictement positif attendu ») ;
11. `lx` croissant dans une génération.

Les refus `liste_invalide` (arguments) et `type_incompatible` (colonne d'un autre type, sans conversion) sont inchangés.

### A.5 Conversion et représentation `table_provie`

**Conversion.** `convertir_lx_qx_generation(generation, age, lx)` appelle **`convertir_lx_qx()` génération par génération** : la règle q = 1 − l(x+1)/l(x) n'a qu'une implémentation (G1). Un `l` nul rend hors domaine son âge et les âges suivants de sa génération.

**Représentation.**
- `axes = list(age = <du plus petit au plus grand âge défini>, generation = <première:dernière>)`, dans cet ordre ;
- `pas = "an"` ;
- `valeurs` : matrice (âge × génération). **Une cellule NA est hors domaine.**

**Invariant.** Une table à un axe n'a jamais de NA, et ses objets restent `identical()` à ceux d'aujourd'hui.

*Statut* : résultat exact.

### A.6 `probabilite()` à deux axes : hors axes et hors domaine (QA3 (a))

**Classement de chaque point.**
1. Pour chaque axe, on calcule le rang du point, on le ramène dans les bornes de l'axe et on note si le point en sortait (code actuel).
2. On lit la cellule ainsi ramenée :
   - si elle est **NA**, le point est **hors domaine** ;
   - sinon, s'il sortait d'au moins un axe, il est **hors axes** ;
   - sinon, il est dans le domaine.

**Valeur rendue.**

| Point | `refus` | `derniere_valeur` | `hors_axes` non déclaré |
|---|---|---|---|
| dans le domaine | valeur | valeur | valeur |
| hors axes | NA | valeur de la cellule ramenée | erreur (inchangée) |
| hors domaine | NA | **NA** | **NA, sans erreur** |

**Attributs.**
- `hors_axes` : indices des points hors axes.
- `hors_domaine` : indices des points hors domaine. Il n'est posé **que pour une table à plusieurs axes**, pour que les rendus à un axe restent `identical()`.

Un point hors domaine n'est **jamais extrapolé**, quelle que soit la déclaration.

**Traitement par l'appelant.** L'appelant arrête l'unité, la rente dans `vap_rente()` (ADR 0014, point 9), sous le **motif d'arrêt nommé `hors_domaine`**. L'ordre de ce motif face à `hors_axes` sera fixé en 0b-2.

**Option écartée : un refus d'appel** (`refuser()`, nouveau motif de `MOTIFS_REFUS`). Il interromprait tout le calcul (`R/outils.R`, « interrompt l'appel sans rendre d'objet ») pour un point qui dépend des données. Cela contredit l'arrêt par unité ou par poste de l'ADR 0010, point 11.

**Pourquoi une règle explicite.** M2 montre qu'à défaut, une cellule NA serait **rendue en silence**, et que la valeur ramenée par `derniere_valeur` sous le premier âge d'une génération serait une extrapolation dans le passé.

### A.7 Hors axes à deux axes

Les lignes d'indicateur sont celles du § A.1, construites par `indicateur_hors_axes()` à partir de l'attribut `hors_axes`. La garde de `R/tables.R:621` (« table à un axe attendue ») disparaît.

### A.8 Sexe (QA5 (a))

Le format ne porte pas le sexe. Les tables homologuées des rentes sont **une par sexe** (TGH05, TGF05) ; la table unique est mixte. C'est le plan qui déclarera, pour un usage, soit une table, soit une table par sexe (forme fixée en 0b-2). Une colonne `sexe` ferait une table à trois axes qui ne correspond à aucune table native.

### A.9 Valeurs en dur (table `generation_fictive_b4`, statut `fictive`, provenance « table fictive, sans source (tests B4) »)

**Données.**

| generation | age : lx |
|---|---|
| 1950 | 72 : 100000 ; 73 : 97000 ; 74 : 93120 ; 75 : 88464 ; 76 : 82272 |
| 1951 | 71 : 100000 ; 72 : 97500 ; 73 : 94575 ; 74 : 91077 ; 75 : 86978 ; 76 : 82281 |
| 1952 | 70 : 100000 ; 71 : 98000 ; 72 : 95550 ; 73 : 92683 ; 74 : 0 ; 75 : 0 ; 76 : 0 |

**Résultats mesurés** (M6, `%.15g`).
- Types des colonnes : `integer integer double`.
- **Empreinte** : `2c6e715fe06881fcef7668563250af76`.
- Axes : `age = 70:75`, `generation = 1950:1952`.

Matrice q :

| âge | 1950 | 1951 | 1952 |
|---|---|---|---|
| 70 | NA | NA | 0.02 |
| 71 | NA | 0.025 | 0.025 |
| 72 | 0.03 | 0.03 | 0.0300052328623758 |
| 73 | 0.04 | 0.0369865186360032 | 1 |
| 74 | 0.05 | 0.0450058741504441 | NA |
| 75 | 0.0699945740640261 | 0.0540021614661179 | NA |

Contrôle croisé : la survie de la génération 1951 depuis l'âge 71, produit des (1 − q), rend `0.975 0.94575 0.91077 0.86978 0.82281`. C'est exactement l/l(71).

**Cas de `probabilite()`**, avec les points `age = c(77, 72, 77, 76, 74)` et `generation = c(1950, 1949, 1950, 1953, 1952)` :

| Déclaration | Valeurs rendues | `hors_axes` | `hors_domaine` |
|---|---|---|---|
| `derniere_valeur` | `0.0699945740640261, 0.03, 0.0699945740640261, NA, NA` | `1 2 3` | `4 5` |
| `refus` | cinq NA | `1 2 3` | `4 5` |
| non déclaré | erreur actuelle (points hors des axes) | — | — |

Sur le point seul (74, 1952) **sans déclaration** : valeur `NA`, `hors_axes integer(0)`, `hors_domaine 1L`, aucune erreur.

**Lignes d'indicateur** sous `derniere_valeur`, pour la clé `id_dossier = DC1`, l'usage `mortalite_conjoint_cs`, le poste `rentes_en_service` et la garantie `rente_conjoint`, dans cet ordre :

| `valeur_retenue` | `detail` |
|---|---|
| 2 | `usage=mortalite_conjoint_cs;identifiant=generation_fictive_b4;id_dossier=DC1;axe=age;valeurs=77` |
| 1 | `usage=mortalite_conjoint_cs;identifiant=generation_fictive_b4;id_dossier=DC1;axe=generation;valeurs=1949` |

**Axe date.** Ligne attendue par appel direct sur une série mensuelle de 2024 sous `derniere_valeur`, aux rangs 24287 et 24300 : `…;axe=date;valeurs=2023-12,2025-01`.

**Refus à tester** (§ A.4), un par contrainte, sur des variantes de la table ci-dessus. Par exemple :
- génération 1951 absente → contrainte 4, ligne 6 ;
- âge 74 de 1950 retiré → contrainte 7 ;
- `lx` de 1951 à l'âge 72 porté à 100001 → contrainte 11.

*Statut* : résultat exact (arithmétique double, écrite `%.15g`).

### A.10 Critères d'acceptation (#107, #279)

1. Les valeurs du § A.9 et le texte du § A.1, mesurés dans le package.
2. Un test par refus du § A.4, avec mutant tué.
3. Les tables à un axe et les rendus de `probabilite()` sur une table à un axe sont `identical()` à leur état sur la tête parente.
4. La ligne B2 de M4 est inchangée.
5. Le test de la branche « plusieurs axes » de `indicateur_hors_axes()` et celui de l'axe date (`2023-12,2025-01`) sont présents.
6. `lire_table()` lit `lx_generation` sans aucun code propre au format (lecture générique de `formats_tables()` : à vérifier par `coder`).
7. Les dix couples sont `identical()`, et le graphe des modules est inchangé.

### A.11 #280 : loi vraie version 3 et compatibilité

**Version de la loi.** `VERSION_LOI_VRAIE` passe à **3**. Une loi de version 3 porte toutes les clés de la version 2, plus les sections `rentes/*`, `stock/*`, `garanties/rente_conjoint/*` et `garanties/rente_education/*` (§ A.12 et § A.13). Toutes ces clés sont obligatoires en version 3 et refusées en versions 1 et 2 (clé inconnue). **`VERSION_SIMULATEUR` reste à 2** (M1013).

**Ce qui dépend de la version de la loi**, pour que les entrées admises aujourd'hui gardent leur sortie au bit près :
- `SCHEMA_VERITE`, et donc `manifeste$colonnes_verite` : les tables de vérité de la version 3 (§ A.16) ne sont ajoutées que pour une loi de version 3 ;
- le catalogue des défauts : les rangs 13 à 17 (§ A.15) n'existent qu'en version 3. Le contrôle `setequal(names(defauts), …)` et la borne des graines (`integer.max − nrow(catalogue)`, `R/simulation.R:340`) se lisent sur le catalogue **de la version** de la loi. Sans cela, des graines admises aujourd'hui deviendraient refusées, ce qui est un changement de sortie au sens de la règle de `:59-75` ;
- les graines : `GRAINES_SIMULATION_V3 = c(population, famille, sinistres, information, individuels, suites_deces, enfants, stock_rentes, rentes, defauts)`.

**Trois flux nouveaux**, tirés après `suites_deces` et avant les défauts, chacun en un seul appel de `avec_graine()`, par matrices d'uniformes de **taille fixe par unité** :
- `enfants` : par assuré collectif ;
- `stock_rentes` : par décédé du stock ;
- `rentes` : par bénéficiaire potentiel, conjoint ou enfant de rang 1 à K.

Le tirage d'une unité ne dépend ainsi d'aucune autre unité (point 19 de l'ADR 0010).

**Critère d'identité (G4).** Les jeux `-04`, `-06` et `-07` régénérés sont `identical()`, manifeste compris.

### A.12 Loi vraie des rentes (QA6 (a), QA7 (a) ; chaque valeur est un jugement d'expert déclaré, sans calibration)

| Clé | Valeur pour `-08` | Sémantique, domaine |
|---|---|---|
| `rentes/mortalite/age` | `0:110` | âges consécutifs |
| `rentes/mortalite/qx_ref_femmes`, `qx_ref_hommes` | Makeham 1 − exp(−(a + b·1,1^x)), a = 2e-4, b = 1e-5 (F) ou 2e-5 (H), **forcé à 1 à 110** | q de la génération de référence. Contrôle : dernière valeur égale à 1 |
| `rentes/mortalite/generation_reference` | `1950L` | — |
| `rentes/mortalite/amelioration` | `0.01` | q(x, g) = min(1, q_ref(x)·(1 − 0,01)^(g − 1950)) ; q(110, g) = 1 |
| `rentes/mortalite/surmortalite_handicap` | `3` | q_h = min(1, 3·q) |
| `rentes/mortalite/repartition_annee` | `"uniforme"` | liste fermée (`uniforme` seule en B4) ; décès uniformes dans l'année d'âge |
| `rentes/remariage/taux_annuel` | `0` | **seule valeur admise en B4** (M1024 ; refus sinon) |
| `rentes/enfants/nombre_probabilites` | `c(0.4, 0.25, 0.25, 0.1)` | P(0) à P(K), somme 1 ; K = 3 |
| `rentes/enfants/age_parent_min`, `age_parent_max` | `22`, `40` | naissance = naissance de l'assuré + U(22, 40) ans ; un enfant né après le décès n'est pas simulé |
| `rentes/enfants/part_femmes` | `0.49` | — |
| `rentes/etudes/part_scolarise_16_25`, `part_apprenti_16_25` | `0.6`, `0.15` | situation à l'instruction à partir de 16 ans (le reste : `autre`) ; avant 16 ans : `scolarise` |
| `rentes/etudes/part_etudes_age_limite` | `0.7` | situation scolarisé ou apprenti à l'anniversaire de l'âge limite, pour un enfant de moins de 16 ans à l'instruction |
| `rentes/etudes/maintien_annuel` | `0.75` | N années au-delà de l'âge limite, P(N ≥ n) = 0,75^n, borné par `age_limite_etudes` ; N = 0 pour `autre` |
| `rentes/handicap/part` | `0.03` | handicap permanent, situation `handicape` |
| `rentes/revalorisation/annee`, `taux` | 1996 à 2025 : 0,01 par an, sauf 2022 : 0,03 ; 2023 : 0,04 ; 2024 : 0,02 ; 2025 : 0,015 | au 1er janvier, rentes ouvertes avant cette date ; **aucune revalorisation après la fin d'un contrat résilié** (D6, M126) |
| `rentes/revalorisation/taux_futur` | `0.01` | après l'extraction (simulation et vérité), contrats en cours |
| `rentes/service/debut`, `fin_deces` | `"mois_suivant_deces"`, `"fin_mois_deces"` | listes fermées |
| `rentes/suspension/taux_annuel_conjoint`, `taux_annuel_etudes`, `duree_moyenne_jours` | `0.02`, `0.15`, `60` | suspensions en processus de Poisson, au plus trois par rente (taille fixe) ; à la reprise, rappel des périodes suspendues |
| `rentes/cadences/declaration_deces_beneficiaire`, `mise_a_jour` | `45`, `15` | jours, lois exponentielles. Les autres cadences sont celles de la version 2 |

**Valeurs de contrôle de la mortalité vraie** (calcul direct, `%.15g`) :
- q_F(70, 1950) = 0.00806477337295963 ;
- q_H(70, 1960) = 0.0143504629067953 ;
- q_F(0, 2015) = 0.000109260037051148 ;
- q_H(109, 1940) = 0.52853281002518 ;
- q(110, ·) = 1 ;
- surmortalité de handicap, F, âge 25, génération 2000 : 0.000559569250024619.

**Fins déterministes.** Elles tombent à l'**anniversaire** : âge limite, `age_limite_etudes`, `age_terme`. Les déclarations du jeu portent donc `conventions$limite_age = list(regle = "atteinte", age = "revolu")`.

**Motifs de `fin_service`.**
- `deces_beneficiaire`, avec le justificatif `acte_deces` ;
- `age_limite` (âge limite et `age_terme`) ;
- `fin_etudes`.

**Paiements.**
- Les périodes sont calées sur le calendrier.
- Montant d'une période = montant annuel × mois dus / 12. Un mois est dû si le bénéficiaire est vivant à son début et dans un état payeur ; le prorata est exact au mois.
- Règlement : `fin_periode` + délai (cadence `reglement_prestation`) pour un terme échu, `debut_periode` + même délai pour un terme à échoir.
- Au décès, les paiements s'arrêtent à la fin du mois du décès. `fin_service` est saisi au décès + délai : un décès encore inconnu à l'arrêté laisse des termes échus non payés, ce qui fait l'enjeu de D07. **Aucune régularisation d'indu n'est simulée.**

### A.13 Portefeuille de `v1-modeste-08` (QA8 (a), QA14 (a), QA15 (a))

**Base.** `LOI_VRAIE_V1_03`, la loi de `-06`, avec les mêmes sept graines de la version 2 (190301 à 190306, défauts 190400) et la même date d'extraction (2025-12-31). On y ajoute :
- les garanties de rente sur les **six contrats collectifs de la fenêtre** ;
- **deux contrats de stock** ;
- trois graines : `enfants` 190307, `stock_rentes` 190308, `rentes` 190309.

**Propriété de surensemble (critère).** Pour chaque table de la base et chaque table de vérité de la version 2, les lignes de `-06` sont, **dans le même ordre, les premières lignes** de la table de `-08`. Le registre des défauts de `-08` ne porte que des lignes des rangs 13 à 17.

Conséquence : les lignes de la version 3 sont assemblées à part et ajoutées en fin de table, avec des préfixes d'identifiant absents de la version 2. Une correction de `famille` sur un conjoint de la version 2 (son décès) est une ligne ajoutée en fin de table.

**Garanties de rente** (`taux_technique_tarif` 0,0125 partout) :

| Contrats | `rente_conjoint` | `rente_education` | Prestation |
|---|---|---|---|
| 6 collectifs de la fenêtre | viagère, `taux_rente` 0,20, `conjoint_vise` `marie_pacs_concubin`, `non_remariage` FALSE | paliers 0 à 11 : 0,10 ; 12 à 17 : 0,15 ; 18 à 120 : 0,20 ; `age_limite` 18 ; `age_limite_etudes` 26 ; `prolongation_handicap` TRUE | trimestrielle, échue |
| CS1 (stock, en cours, effet 1995-01-01) | viagère, 0,20, `marie_pacs`, `non_remariage` TRUE | idem | trimestrielle, échue |
| CS2 (stock, **résilié** au 2021-12-31, motif `resiliation_adherent`, effet 1995-01-01) | **temporaire**, `age_terme` 65, 0,15, `marie`, FALSE | paliers idem ; `age_limite` 18 ; **sans** `age_limite_etudes` ; `prolongation_handicap` FALSE | **mensuelle, à échoir** |

**Ce qui n'est pas simulé sur les garanties de rente**, en limites déclarées :
- aucune cotisation ;
- les enfants simulés ne changent ni la clause ni le capital du décès de la version 2 (QA15 (a)).

**Stock** (`stock/*`) : 70 décès de 1996-01-01 à 2015-12-31, uniformes ; âge au décès U(30, 62) ; 25 % de femmes parmi les assurés ; conjoint pour 70 % ; salaire log-normal de médiane 30 000 (écart log 0,4, arrondi à 100) ; une moitié à CS1, l'autre à CS2.

**Extraction du stock** (dictionnaire, § 1.9, 3). Un sinistre est extrait s'il a un dossier non clos au 2016-01-01. Il vient alors avec :
- **tous ses événements depuis la survenance** (revalorisations antérieures comprises) ;
- l'assuré et son affiliation en cours à la survenance ;
- les prestations de la fenêtre seulement.

### A.14 Lignes produites (colonnes lues par P5 : dictionnaire, ligne « Rentes de conjoint et d'éducation en service »)

| Table | Lignes |
|---|---|
| `famille` | conjoint (`lien` `conjoint`, `sexe`, `date_naissance`) et tous les enfants de moins de 26 ans au sinistre (`situation`) ; corrections de même `id_membre` à chaque décès (`date_deces`) ou changement de situation |
| `dossiers`, `beneficiaires` | un dossier `rente_conjoint` (`conjoint_survivant`, part 1) ; un dossier `rente_education` par sinistre ayant au moins un enfant éligible (`enfant_a_charge`, parts égales) |
| `rentes` | une ligne par bénéficiaire (`id_membre`) |
| `evenements` | `ouverture_service` ; `modification_montant` (1er janvier, paliers) ; `suspension` et `reprise_service` ; `mise_a_jour` (attestation de scolarité au 1er septembre au-delà de l'âge limite, `source_information` `courrier`, `justificatif` `certificat_scolarite`) ; `fin_service` ; `cloture_dossier` (`regle`) après la dernière rente |
| `prestations` | `arrerage`, `paiement`, avec `debut_periode` et `fin_periode` ; un rappel par période suspendue |
| `garanties_souscrites`, `parametres` | les colonnes du § A.13 |

**Couverture.** Toutes les colonnes que P5 lit sont produites. Pour la base construite, voir le § A.18.

### A.15 Défauts : catalogue de la version 3 et défauts lus par P5 (QA12 (a))

**Rangs 1 à 12 inchangés** : intensités nulles dans `-08`, comme dans `-06`.

**Rangs ajoutés en version 3** (graine 190400 + rang). Les lignes éligibles sont des lignes de la version 3 seulement.

| Rang | Code | Paramètre | Lignes éligibles et effet | Intensité dans `-08` |
|---|---|---|---|---|
| 13 | D03a | `manquant_date_naissance_famille` | membres bénéficiaires d'une rente : `date_naissance` effacée sur toutes leurs lignes | 0,05 |
| 14 | D03b | `manquant_sexe_famille` | idem, `sexe` effacé | 0,05 |
| 15 | D03h | `manquant_taux_tarif` | garanties souscrites de rente (16 lignes) : `taux_technique_tarif` effacé | 0,10 |
| 16 | D06 | `fin_service_sans_justificatif` | `fin_service` `deces_beneficiaire` : justificatif effacé | 0,20 |
| 17 | D07c | `fin_charge_non_enregistree` | `fin_service` `age_limite` ou `fin_etudes` d'une rente d'éducation **supprimé**, ainsi que le `cloture_dossier` qui le suit si c'était la dernière rente du dossier ; registre : colonne NA, valeur propre = identifiant de la ligne retirée, valeur injectée NA | 0,20 |

Les graines sont **déclarées sans sélection** (précédent du 11/11/2026, option (d)). Un défaut qui n'est injecté sur aucune ligne est consigné tel quel.

**Défauts lus par P5** (D03a, D03b, D03h, D06, D07a, D07c, D10f) :

| Défaut | Jeu `-08` | Base construite |
|---|---|---|
| D03a, D03b, D03h, D06, D07c | injectés | oui |
| D07b | survient de lui-même (décès connu tard) | artefact à 2024-12-31 seulement (§ A.18) |
| D07a | **non simulé** (il faudrait des couples d'assurés) | oui |
| D10f | **non simulable** (il faudrait une garantie `double_effet`, absente du catalogue de B4) | non |

D10f reste une limite déclarée, renvoyée au lot Bdr-f (#128, point 2) et à P6.

### A.16 Vérité (E2.23 ; QA10 (a), QA11 (a))

**Trois tables de vérité, ajoutées pour la version 3 seulement.**

`rentes_vraies` : une ligne par rente simulée, ouverte ou non.

| Colonne | Contenu |
|---|---|
| `id_rente`, `id_dossier`, `id_membre` | NA si la ligne est inconnue à l'extraction |
| `id_sinistre`, `code_garantie`, `lien` | — |
| `sexe`, `date_naissance` | valeurs vraies |
| `handicape` | — |
| `date_debut_service`, `date_fin_service` | fin vraie, définie : simulation jusqu'à extinction |
| `motif_fin` | — |
| `etat_vrai_extraction` | code du § 8.1 du recensement, ou `non_ouverte` |
| `montant_annuel_extraction` | — |
| `en_service_connu` | `ouverture_service` saisi et aucun `fin_service` saisi au plus tard à l'extraction |
| `stock` | survenance avant le début de l'historique |

`flux_futurs_rentes` : `id_rente`, `id_dossier`, `code_garantie`, `debut_periode`, `fin_periode`, `date_reglement`, `montant`, `nature_mouvement`. Ce sont les paiements simulés réglés après l'extraction, sur **une trajectoire**, jusqu'à extinction.

`flux_esperes_rentes` : `id_rente`, `debut_periode`, `fin_periode`, `date_echeance` (`fin_periode` pour un terme échu, `debut_periode` pour un terme à échoir, sans délai), `probabilite`, `flux_espere`.
- Une ligne par période future de chaque rente vraiment en service à l'extraction.
- `probabilite` = moyenne, sur les mois de la période, de P(vivant au début du mois et dans un état payeur).
- `flux_espere` est nominal, revalorisé à `taux_futur` (à 0 pour CS2).

**Provision vraie de P5 à un taux déclaré i.** VAP_vraie = Σ `flux_espere` × v_i(`date_echeance`).
- *Statut* : **résultat exact** sous la loi vraie (linéarité de l'espérance, actualisation déterministe), au calcul en double près.
- **Approximation déclarée** : les suspensions futures (rappel à la reprise) sont datées à l'échéance contractuelle.
- La vérité ne comprend ni frais ni chargements, qui sont des hypothèses du plan.

**Vérité du poste `arrerages_echus`.** Ce sont les lignes de `flux_futurs_rentes` dont `fin_periode` ≤ extraction. Pour un bénéficiaire décédé à l'insu de l'organisme, les termes postérieurs au mois du décès ne sont pas dus : la vérité vaut 0 pour eux, alors que la base montre des termes échus non payés.

**Conditionnement.** On conditionne par l'**état vrai** à l'extraction, comme au § 6 du recensement, plutôt que par l'information de l'organisme (E2.23). Si 𝓕 ⊂ 𝓖, E[E[X | 𝓖] | 𝓕] = E[X | 𝓕] : la vérité au grain fin est un estimateur sans biais de la provision vraie d'E2.23 dans un test de biais sur plusieurs jeux, au prix d'une variance plus grande. *Statut* : résultat exact (propriété de l'espérance conditionnelle).

**Portée des constats.** Avec une vérité exacte par jeu, le **biais** de `vap_rente` sous le même modèle se mesure sans erreur de simulation : c'est un recoupement si le plan est égal à la loi vraie, et un écart de modèle sinon. Seuls les tests de **couverture** (`flux_futurs_rentes`) portent une erreur de simulation. Ils demandent des jeux tirés à la demande (B10 (3)), pas `-08`.

**Taille estimée de `flux_esperes_rentes`.** De l'ordre de 10 000 lignes (*hypothèse*, sur environ 45 rentes de conjoint et une échéance trimestrielle jusqu'à 110 ans). À mesurer au rang 3.

### A.17 Jeu `v1-modeste-08`

| Élément | Valeur |
|---|---|
| Nom | `v1-modeste-08` (M1013) |
| Version du dictionnaire | `1.6` |
| Version du simulateur | `2` (inchangée) |
| Version de la loi | `3` |
| Graines | `population` 190301, `famille` 190302, `sinistres` 190303, `information` 190304, `individuels` 190305, `suites_deces` 190306, `enfants` 190307, `stock_rentes` 190308, `rentes` 190309, `defauts` 190400 |
| Extraction | 2025-12-31 ; début de l'historique 2016-01-01 |
| Arrêtés des couples | 2025-12-31 et 2024-12-31 |
| Déclarations (`declarations.txt`) | celles de `-06`, plus : D03a `regle` ; D03b `assure=M;autre=F;conjoint=oppose_assure;enfant=F` ; D03h `0` en comptes sociaux (prudent : plafond de taux nul), `0.0125` en Solvabilité II (mode) ; D06 et D07c en signalement. Conventions : `age = "revolu"`, `limite_age = list(regle = "atteinte", age = "revolu")` ; seuils `d07b_mois` 6 et `d03g_delai_jours` des rentes |
| Description | « Jeu à rentes de conjoint et d'éducation (#280) : part décès identique à v1-modeste-06 (lignes en tête de table) ; deux contrats de stock (survenances 1996 à 2015, dont un résilié en 2021) ; enfants simulés ; cinq défauts de rentes (rangs 13 à 17). Usage : tests fonctionnels et références, sans portée statistique. Limites : remariage absent (M1024) ; aucune régularisation d'indu ; enfants hors clause du capital décès ; aucune cotisation sur les garanties de rente ; D07a et D10f non simulés. » |
| Date de visa | à porter au visa des données (M188) |

Les couples peuvent ajouter ou remplacer des déclarations dans `tests/references.R`, comme pour D07b et D12 : un changement de forme des traitements en 0b-2 ne demande donc pas de nouveau jeu.

**Volume (ordre de grandeur, M7).** *Constat de simulation* d'un prototype hors package (200 répétitions, graine 1), non du simulateur. Le stock donne en moyenne :

| | Conjoints | Éducation (hors poursuite d'études) |
|---|---|---|
| au 2016-01-01 | 42,4 (32 à 53) | 15,9 |
| au 2025-12-31 | 33,8 (20 à 46) | 2,6 |

La fenêtre en ajoute environ 10 à 12 conjoints (12 conjoints bénéficiaires sur 27 décès collectifs dans `-06`) et de l'ordre de 10 à 15 enfants. Volumétries exactes : mesurées au rang 3 et consignées au manifeste.

### A.18 Base construite `construite-rentes-01` (couple R3)

**Cadre.**
- Extraction 2025-12-31 ; début de l'historique 2016-01-01 ; `institution_prevoyance`.
- CT1 : collectif obligatoire, effet 2010-01-01, en cours ; GS2 `rente_conjoint` viagère (`taux_rente` 0,20, `marie_pacs`, `non_remariage` TRUE, trimestrielle échue) ; GS3 `rente_education` (paliers du § A.13, `age_limite` 18, `age_limite_etudes` 26, `prolongation_handicap` TRUE, trimestrielle échue).
- CT2 : résilié au 2021-12-31 (`resiliation_adherent`, saisi le 2022-01-10) ; GS4 `rente_conjoint` temporaire (`age_terme` 65, `taux_rente` 0,15, mensuelle à échoir), avec **`taux_technique_tarif` manquant**.
- `taux_technique_tarif` vaut 0,0125 sur GS2 et GS3.
- Ni décès souscrit, ni cotisation.
- Services ouverts au premier jour du mois qui suit le décès ; revalorisation au 2025-01-01, sauf sur CT2.
- Prestations : **les deux derniers termes de chaque rente seulement** (base non exhaustive, limite déclarée).

| Rente | Situation | Montant 2025 | Dernier terme payé | Cas |
|---|---|---|---|---|
| RC1 | conjoint F 1960-03-15 (assuré AS1, H 1958-02-01, décès 2020-05-10, salaire 40 000), CT1, ouverture 2020-06-01 à 8 000 | 8 400 | 2025-09-30 | terme T4 échu non payé |
| RC2 | conjoint H 1964-07-01 (AS2, décès 2019-03-03), CT2, ouverture 2019-04-01 | 6 000, figé | 2025-12-31 (à échoir) | temporaire, résilié, D03h |
| RC3 | conjoint F 1957-08-08 (AS3, décès **2014-11-20** : stock), ouverture 2014-12-01 à 8 000 | 9 000 | 2025-09-30 | **suspendue** le 2025-10-15 (`justificatif_manquant`) |
| RC4 | conjoint né 1972-12-01 (AS4, décès 2021-01-15, salaire 50 000), **sexe manquant** | 10 500 | 2025-09-30 | D03b |
| RC5 | conjoint H (AS5, décès 2017-07-07), **date de naissance manquante** | 7 350 | 2025-09-30 | D03a |
| RC6 | conjoint F 1950-09-09 (AS6, décès 2016-06-06), décédée le 2024-03-31 ; `fin_service` saisi le 2024-05-02 **sans justificatif** ; correction de `famille` avec `date_deces` | — | 2024-03-31 | éteinte, D06 |
| RC7 | conjoint F 1966-06-06 (AS8, décès 2022-02-02), elle-même assurée (`id_assure_membre` AS7, affiliée à CT1), **décédée le 2025-06-01** (sinistre SI7, sans dossier), service continué | 8 820 | 2025-09-30 | D07a |
| RE1 | enfant F 2012-04-20 (AS1), scolarisé | 6 300 | 2025-09-30 | dossier à deux rentes (DE1, avec RE2 ; parts 0,5) |
| RE2 | enfant H 2006-09-01 (AS1), en études (`mise_a_jour` 2025-09-15, `certificat_scolarite`) | 8 400 | 2025-09-30 | poursuite d'études |
| RE3 | enfant H 2006-11-30 (AS4), `autre`, sans `fin_service` | 10 500 | 2025-11-30 | D07c |
| RE4 | enfant F 2000-02-10 (AS4), handicapée | 10 500 | 2025-09-30 | viagère, `mortalite_handicape` |

**Valeurs en dur mesurées** (M8, `controler_base()` à A = 2025-12-31). Résultat **identique** sous les règles `atteinte` et `depassement`, âge revolu, seuil `d07b_mois` 6 ; bornes D02c : famille de 0 à 110 ans, assurés au sinistre de 16 à 80 ans.

| Code | Table | Colonne | Identifiant |
|---|---|---|---|
| D03h | `garanties_souscrites` | `taux_technique_tarif` | GS4 |
| D03b | `famille` | `sexe` | ME6\|2021-03-06 |
| D03a | `famille` | `date_naissance` | ME9\|2017-08-26 (deux lignes de `controles`, et un signalement) |
| D07a | `rentes` | — | RC7 |
| D07c | `rentes` | — | RE3 |
| D06 | `evenements` | `justificatif` | EV20 |

Compléments mesurés :
- Enjeu de D03a, composante `rente_annuelle_en_vigueur` : 7 350.
- `declarations_requises` : 13 lignes (D03a, D03b, D03h, D06, D07c), mesurées avant l'ajout de RC7.
- **Aucun D07b à 2025-12-31.**
- À **2024-12-31** : D07b sur 10 rentes. C'est un artefact des prestations non exhaustives : R3 n'a donc qu'un arrêté.
- *Observé, non expliqué* : D03a apparaît deux fois dans `controles` pour la même ligne. Ce n'est pas un constat (point à porter à `audit` si utile).

**Forme du dépôt.** `coder` reprend la base dans un fichier `tests/b4_bases.R`, sur le modèle de `tests/b2_bases.R`. Les identifiants et les dates ci-dessus font foi.

**Ce que la partie B ajoutera.** Les valeurs de provision (`vap_rente`, `arrerages_echus`) attendent 0b-2 (dates des termes, coupure, conventions). Seuls les montants, les dates et les détections ci-dessus sont fixés ici.

### A.19 Couples ajoutés (M1014, amendé par QA9 (a) ; QA13 (a))

| Couple | Données | Plan | Arrêté | `restitution$echeanciers` (à confirmer par la mesure du rang 4a, ADR 0014) |
|---|---|---|---|---|
| R1 | `v1-modeste-08` | `recommandees` | 2025-12-31 | `aucun` |
| R2 | `v1-modeste-08` | `recommandees` | 2024-12-31 | `aucun` |
| R3 | `construite-rentes-01` | `recommandees` | 2025-12-31 | `tous` |

**Plans.**
- Périmètre **rentes seules** : `rente_conjoint` en 4c, plus `rente_education` en 5b ; comptes sociaux.
- Tables fictives `lx_generation` de la loi vraie avec q × 0,8 par sexe (prudent : l'écart à la vérité est un écart de modèle par construction), plus une table `mortalite_handicape` fictive.
- Seuil `d07b_mois` 6 pour R1 et R2.
- Contenu complet en 0b-2. Issue `#280`.

**Rang de déclaration : 4b** (QA9 (a), qui amende M1014). `test_reproductibilite.R:221-224` appelle `calculer_couple()` **hors de `verifier()`** pour tout couple, y compris `a_produire`. Or un plan de rentes n'existe qu'à partir du rang 4b, et M9 montre qu'un plan décès seul sur la base des rentes est refusé (`declaration_manquante`). Les couples sont donc déclarés `a_produire` au rang 4b, produits en 4c et étendus en 5b.

### A.20 Critères d'acceptation (#280)

1. `-04`, `-06` et `-07` sont `identical()`, manifeste compris.
2. `-08` se régénère à l'identique à graines fixées.
3. Propriété de surensemble du § A.13.
4. Une loi de version 1 ou 2 portant une clé de la version 3 est refusée, et inversement.
5. Une loi de version 3 avec `remariage/taux_annuel` ≠ 0 est refusée.
6. Les tables de vérité de la version 3 sont conformes au schéma de la version 3 ; `flux_esperes_rentes` est recalculé dans un test pour une rente par une implémentation indépendante (témoin), à 1e-10.
7. Registre : une ligne par injection des rangs 13 à 17.
8. Le `controler_base()` de `-08` détecte chaque code injecté.
9. Base construite : détections du § A.18.
10. Les dix couples sont `identical()`, et le graphe est inchangé.

### A.21 Limites déclarées

- Remariage absent (M1024, #283).
- Aucune régularisation d'indu.
- Enfants hors clause du capital décès ; aucun enfant à naître.
- Aucune cotisation sur les garanties de rente.
- D07a non simulé (base construite seule) ; D10f non exercé en B4.
- Vérité conditionnée par l'état vrai ; suspensions datées à l'échéance dans `flux_esperes_rentes`.
- Prestations non exhaustives dans la base construite.
- Format natif des tables non relevé (0r, point 4).

### A.22 Écarts à annoter

- **#279 et § 3.5 du recensement.** La formule « en vigueur à chaque inventaire » n'est pas le texte de l'article 142-4 : c'est la faculté du 2e alinéa de 142-3 (0r ; commentaire 7322428914). À corriger en révision 8 (0b-2) et dans la documentation.
- **Fiche de B4.** « Art. 29 VII » se lit « art. 29, V ».
- **M1014.** Couples déclarés au rang 4b et non au rang 3 (QA9 (a)).
- **ADR 0009.** Il faut annoter : NA = hors domaine ; attribut `hors_domaine` ; format `lx_generation`.
- **ADR 0008.** Il faut annoter : version 3 de la loi ; catalogue des défauts et schéma de la vérité par version.
- **ADR 0011.** Il faut annoter : couples R1 à R3.
- **`CONTEXT.md`.** Ajouter « Table par génération », « Hors domaine », « Vérité au grain fin ».

### A.23 Questions au visa 0d-1

La recommandation est en gras. La colonne « Visa » porte la décision du mainteneur du 01/12/2026 ; les numéros M seront consignés par `architect`, à partir de M1025.

| Q | Objet | Options | Recommandation | Visa |
|---|---|---|---|---|
| QA1 | Ligne #107 | (a) une ligne par unité, usage, table et axe, sous la clé du dossier (points des rentes réunis) ; (b) une ligne par unité et usage, axes joints ; (c) clé par rente | **(a)** | (a), 01/12/2026 |
| QA2 | Domaine | (a) premier âge propre à chaque génération ; (b) rectangle avec troncature déclarée | **(a)** (§ A.3) | (a), 01/12/2026 |
| QA3 | Point hors domaine | (a) NA et attribut `hors_domaine`, jamais extrapolé, arrêt nommé `hors_domaine` ; (b) confondu avec `hors_axes` ; (c) refus d'appel | **(a)** | (a), 01/12/2026 |
| QA4 | Nom et colonnes | (a) `lx_generation` (`generation;age;lx`, long) ; (b) format large par blocs | **(a)** | (a), 01/12/2026 |
| QA5 | Sexe | (a) format sans sexe, table par sexe déclarée au plan (0b-2) ; (b) colonne `sexe` | **(a)** | (a), 01/12/2026 |
| QA6 | Mortalité vraie | (a) q_ref par sexe × (1 − 0,01)^(g − 1950), par valeurs ; (b) matrice complète par valeurs (environ 25 000 nombres) | **(a)** | (a), 01/12/2026 |
| QA7 | Remariage vrai | (a) taux nul déclaré, seul admis en B4 ; (b) intensité positive | **(a)** (M1024 ; (b) attend #283) | (a), 01/12/2026 |
| QA8 | Base de `-08` | (a) loi et graines de `-06`, plus la version 3, avec surensemble testé ; (b) portefeuille et graines neufs | **(a)** | (a), 01/12/2026 |
| QA9 | Déclaration des couples | (a) au rang 4b (amende M1014) ; (b) au rang 3 avec un plan décès transitoire et ses déclarations (non mesuré) | **(a)** | (a), 01/12/2026 ; amende M1014 |
| QA10 | Grain de la vérité | (a) flux espérés par échéance ; (b) VAP sur une grille de taux ; (c) par année civile | **(a)**, taille mesurée au rang 3 | (a), 01/12/2026 |
| QA11 | Conditionnement de la vérité | (a) état vrai (grain fin, sans biais par la propriété de l'espérance conditionnelle) ; (b) information de l'organisme | **(a)** | (a), 01/12/2026 |
| QA12 | D07a, D10f | (a) D07a par la base construite, D10f en limite (Bdr-f, P6) ; (b) couples d'assurés simulés | **(a)** | (a), 01/12/2026 |
| QA13 | Couples | (a) rentes seules ; R1 et R2 à 2025-12-31 et 2024-12-31 ; R3 à 2025-12-31 ; (b) décès et rentes | **(a)** | (a), 01/12/2026 |
| QA14 | Stock | (a) deux contrats (CS1 en cours viagère ; CS2 résilié, temporaire, mensuel à échoir), 70 décès de 1996 à 2015 ; (b) un seul contrat | **(a)** | (a), 01/12/2026 |
| QA15 | Enfants et capital décès | (a) hors clause (surensemble gardé), limite déclarée ; (b) clause appliquée (casse le surensemble) | **(a)** | (a), 01/12/2026 |
| QA16 | Interprétation 2 de 0r | (a) table unique en variante déclarée et comparée, TGH05 et TGF05 en référence ; (b) table unique admise en provision pour les contrats de L911-1 | **(a)** (§ A.24) | (a), 01/12/2026 : variante déclarée |

### A.24 Avis sur l'interprétation 2 de 0r (table unique de 2024 ; QA16 (a))

**Ce qui est établi** (lecture de 0r).
- L'article 142-4 renvoie aux « tables de mortalité appropriées **mentionnées aux articles A.132-18** […] applicables aux contrats de rente viagère ». La table unique est à l'article **A132-18-1** et à son annexe, comme **faculté de tarif** pour les contrats de L911-1. Les textes jumeaux (A223-8-1, A932-3-12) ne disent rien des provisions.
- L'avis ANC n° 2024-05, qui n'est pas un texte qui fait foi, dit que les provisions restent calculées sur les TGH et TGF.

**Éclairage actuariel.**
1. Une table mixte appliquée à des conjoints survivants surtout féminins (75 % de femmes dans le stock du § A.13) porte une mortalité intermédiaire. Pour une rente viagère, elle donnerait vraisemblablement une provision **inférieure** à celle de la TGF pour les veuves. *Jugement d'expert non chiffré* : aucune valeur de la table unique n'est lue, et sa normalisation par génération empêche tout ordre de grandeur sans fac-similé.
2. L'outil compare des variantes : la table unique déclarée pour les deux sexes est un plan comme un autre. Le format `lx_generation` la lit dans sa forme native (domaine en escalier).

**Décision (visa 0d-1, QA16 (a)), alignée sur l'avis de `regulatory`.**
- Le plan `recommandees` des comptes sociaux prend **TGH05 et TGF05 par sexe** comme référence de 142-4.
- La table unique est une **variante déclarée et comparée**, jamais la référence, sauf si une lecture de `regulatory` montre qu'elle est « mentionnée » à A132-18.
- Effet en B4 : aucun (aucune table embarquée, M1015 ; tables fictives).

## Historique

| Version | Date | Objet |
|---|---|---|
| `1.0.0` | 01/12/2026 | Partie A (#107, #279, #280), consultation 0b-1 d'`actuary-approfondi` (mesures sur `32beccf`) ; visa 0d-1 du mainteneur du 01/12/2026, option recommandée de chacune des questions QA1 à QA16 (numéros M à partir de M1025, consignés par `architect`) ; QA9 (a) amende M1014 ; versée par la session au rang 0, avec l'erratum `1.0.33` de la spécification de B2. |
