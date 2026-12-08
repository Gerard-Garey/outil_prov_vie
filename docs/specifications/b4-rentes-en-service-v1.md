# Spécification de la branche B4 — rentes de conjoint et d'éducation en service (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 1er décembre 2026 (consultation 0b-1 de la branche `claude/rentes-conjoint-education`, PR #278, issues #107, #279 et #280). Mesures sur `32beccf` avec R 4.3.3 et `provie` 0.24.0, installé depuis `git archive`.*
>
> *Statut de la partie A : **visée par le mainteneur le 01/12/2026** (visa 0d-1, option recommandée de chacune des questions QA1 à QA16 ; numéros M à venir, à partir de M1025, consignés par `architect`). QA9 (a) amende M1014 : les couples sont déclarés au rang 4b. QA16 : la table unique de 2024 est une variante déclarée. La partie A est versée par la session au rang 0, avant le code de #107. La partie B (#281, #282, révision 8 du recensement) suivra en 0b-2, après l'acceptation de l'ADR 0014.*
>
> *Renvois : feuille de route, § 1.28 et son plan (P0 à P8), M1010 à M1024 (§ 4.9) ; ADR 0014 (proposé), où la base construite est le second adaptateur du seam (point 32) ; lecture 0r de `regulatory-approfondi` (01/12/2026) ; erratum `1.0.33` du § 5.8 de la spécification de B2 (#107), versé avec la présente partie.*
>
> *Les parties A et B de ce document ne se confondent pas avec celles de la spécification de B3 : un renvoi s'écrit « spécification de B4, § A.n ».*
>
> *Statut de la partie B : **visée par le mainteneur le 02/12/2026** (visa 0d-2, option (a) de QB1 à QB14 ; Q-A4 (a) précisée ; ADR 0014 accepté). Annotations et amendements du rang 3 : § A.25 ; annotations du rang 4a : § B.21 ; du rang 4b : § B.22 ; du rang 5a : § B.23 ; de la revue finale : § B.24 ; errata de B4r : § B.25 ; annotations de fin de branche B4r : § B.26.*
>
> *Version `1.2.2` (parties A et B ; voir l'historique).*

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

*Annotation du 02/12/2026 : voir le § A.25.*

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

*Annotation (a) du 3 décembre 2026 (fin de branche ; validée par `actuary-approfondi`, sans visa du mainteneur, la règle n'étant pas changée).* Conséquence du classement : pour la génération dont le premier âge est celui de l'axe `age`, un point sous cet âge sort de l'axe et la cellule ramenée est définie. Il est donc hors des axes, non hors domaine : `NA` sous `refus` (arrêt `hors_axes`) ; valeur du premier âge de sa génération sous `derniere_valeur` (S3, ligne hors axes), comme pour une table à un axe. L'extrapolation vers le passé n'est empêchée que pour une génération dont le premier âge dépasse celui de l'axe ; le paragraphe précédent est trop large sur ce point. Mesure : table du § A.9, (69, 1952) → 0,02, `hors_axes` 1, `hors_domaine` vide. Sans effet sur R1 à R3 (tables rectangulaires depuis l'âge 0, § B.14).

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

*Annotation du 02/12/2026 : voir le § A.25.*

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

*Annotation du 02/12/2026 : voir le § A.25.*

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

*Annotation du 02/12/2026 : voir le § A.25.*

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

*Annotation du 02/12/2026 : voir le § A.25.*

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

*Annotation du 02/12/2026 : voir le § A.25.*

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

### A.25 Annotations et amendements du rang 3 (2 décembre 2026)

*Rang 3 (#280), après l'audit léger, la reprise unique de `coder-approfondi` et la validation d'`actuary` (statut : conforme avec réserves). Les annotations (a) décrivent le code tel qu'il calcule et ne changent aucune règle visée ; elles sont validées par `actuary`. Les amendements (b) changent une règle ou une limite déclarée ; ils sont **acceptés par le mainteneur le 02/12/2026** (numéros M consignés par `architect`, § 4.9 de la feuille de route). Le texte visé des § A.4 à A.21 n'est pas réécrit : il se lit avec le présent paragraphe.*

**(a) Annotations de clarification**

- **§ A.4 (contrôles de `lx_generation`)** : erratum `1.0.1`, voir le § B.19 (forme générale « …, ligne <k> » ; le contrôle 1 ne rend pas de ligne). Le code n'est pas modifié.
- **§ A.12, clé `rentes/etudes/part_etudes_age_limite`** : pour un enfant de 16 ans ou plus à l'instruction, la poursuite au-delà de l'âge limite est acquise si sa situation est scolarisé ou apprenti, exclue si elle est `autre` ; dans les deux branches, le nombre d'années N suit `maintien_annuel`, avec P(N ≥ n) = `maintien_annuel`^n.
- **§ A.12, clé `garanties/rente_education/<groupe>/poursuite_etudes`** (logique) : TRUE pour les contrats collectifs et CS1, FALSE pour CS2 ; `age_limite_etudes` est requise si et seulement si elle vaut TRUE ; `age_terme` existe si et seulement si le type de rente de conjoint est `temporaire`.
- **§ A.12, paiements** : un décès daté du 1er laisse ce mois dû ; une fin déterministe datée du 1er ne le laisse pas. Le palier d'âge s'applique à partir du premier mois commencé à l'anniversaire ou après (âge révolu au début du mois), avec une `modification_montant` datée de ce 1er. Le montant annuel vaut taux × salaire × facteur cumulé de revalorisation, arrondi au centime.
- **§ A.12, domaines** : `age_terme`, `age_limite` et `age_limite_etudes` entiers dans [0 ; 110] ; `amelioration` dans [0 ; 1[ ; `surmortalite_handicap` ≥ 1 ; refus `jeu_invalide` si la survie vraie d'un bénéficiaire est nulle ou non définie à la date de conditionnement du tirage de son décès.
- **§ A.15, D03a et D03b** : les membres éligibles sont les membres bénéficiaires d'une rente **sans ligne de la version 2** (surensemble, § A.13) ; les conjoints `ME` de la fenêtre en sont exclus.
- **§ A.15, D07c** : une injection est une seule ligne de registre, la clôture retirée avec la fin de service comprise.
- **§ A.15, D07b dans `-08`** : induit par D07c (11 rentes à 2025-12-31 et à 2024-12-31, toutes D07c ; mesure du rang 3). Aucun décès connu tard n'est présent à ces deux arrêtés : les deux décès de bénéficiaire antérieurs à l'extraction sont saisis avant chacun d'eux.
- **§ A.15, D06 dans `-08`** : 1 injection sur les lignes éligibles ; D06 est aussi détecté sur 13 clôtures `regle` du stock antérieures au 2016-01-01, sans prestation dans la fenêtre. C'est un artefact de l'extraction du § A.13 (prestations de la fenêtre seulement), traité en signalement, non une anomalie du simulateur.
- **§ A.16, `en_service_connu`** : calculé sur la base propre, avant injection des défauts ; l'effet des défauts se lit au registre.
- **§ A.16, `etat_vrai_extraction`** : une fin déterministe (`age_terme`, `age_limite`) n'est pas une transition (recensement, § 8.1, A2) ; un conjoint vivant après le terme reste `conjoint_survivant`, montant NA. Une rente est en service si et seulement si `date_debut_service` ≤ A < `date_fin_service`.
- **§ A.16, `probabilite`** : la poursuite d'études entre en loi, non par la trajectoire tirée. Avec L = `age_limite`, E = `age_limite_etudes`, m = `maintien_annuel` et j = âge révolu au début du mois − L, le facteur vaut 1 avant l'anniversaire de L, π·m^(j+1)/c pour 0 ≤ j < E − L, et 0 au-delà. Enfant à charge à l'extraction : c = 1, π = `part_etudes_age_limite` (moins de 16 ans à l'instruction) ou 1{situation ≠ `autre`} (16 ans ou plus). Enfant en études à l'extraction : π = 1, c = m^(k+1), k = âge révolu à l'extraction − L. Une période de probabilité nulle n'est pas écrite. La trajectoire tirée ne sert qu'à `flux_futurs_rentes` et à la fin vraie.
- **§ A.16, volumétrie** : mesurée au rang 3, 7 924 lignes de `flux_esperes_rentes` pour 51 rentes en service.

**(b) Amendements acceptés par le mainteneur (02/12/2026)**

- **Amendement 1, § A.17 et § A.21 (capital non réclamé)** : aucune rente n'est ouverte pour un décès collectif dont le capital est non réclamé (bénéficiaires inconnus de l'organisme ; 5 décès collectifs sur 27 dans `-08`), ni pour une survenance postérieure à l'extraction. Jugement d'expert, sans effet sur P5 (ces droits relèvent des sinistres non déclarés). La description du jeu porte la limite « aucune rente pour un capital non réclamé » (`274cf09`).
- **Amendement 2, § A.16 et § A.21 (extraction alignée)** : une loi de version 3 n'admet qu'une extraction alignée sur une fin de période de prestation de chaque périodicité des garanties de rente (lendemain de l'extraction = 1er d'un mois dont l'indice est multiple du nombre de mois de la période ; coupure par terme, ADR 0014, point 21) ; sinon `simuler_base()` refuse (`jeu_invalide`). Les jeux de version 3 sont donc extraits en fin de trimestre ; l'arrêté d'un couple reste libre. Ce refus pourra être levé quand la vérité des arrérages échus sera définie par `date_echeance` ≤ A, comme le § B.4, point 3 (à décider avec B7 ou une version ultérieure du simulateur).

**(c) Réserve reportée**

- Témoin indépendant de la branche « 16 ans ou plus à l'instruction » (RR0012, à 1e-10) : absent des tests du rang 3 (audit de la reprise, m1') ; à ajouter au rang 4a.

## B. Partie B : rentes de conjoint et d'éducation en service (#281, #282 ; visa 0d-2)

*Rédigée par `actuary-approfondi` (consultation 0b-2 du 2 décembre 2026, mesures sur `e737da6`). **Visée par le mainteneur le 02/12/2026** (visa 0d-2) : option (a) de chacune des questions QB1 à QB14, et Q-A4 de l'ADR 0014 (QB15) en option (a) avec les cinq précisions de la consultation ; ADR 0014 accepté le même jour ; numéros M consignés par `architect` (§ 4.9 de la feuille de route). QB8 amende le § A.17 pour les couples R1 à R3 (déclarations remplacées dans `tests/references.R` au rang 4b, sans nouveau jeu : § A.17).*

### B.0 Objet, sources, mesures

**Objet.** La partie B fixe la lettre de `vap_rente` (ADR 0014, *proposé*, amendé par M1019 à M1024) pour les postes `rentes_en_service` et `arrerages_echus` des garanties `rente_conjoint` (#281, rangs 4a et 4b) et `rente_education` (#282, rang 5a), en comptes sociaux seuls (M1016).

**Sources lues.**
- ADR 0014, en entier, et ADR 0005, points 1 à 4.
- Spécification de B2 : § 2.2 à § 2.7, § 5.5, § 5.6, § 5.8.
- Recensement, révision 7 : § 3.5 à § 3.7, § 5, § 6, § 8, § 10, § 11, § 14.
- Dictionnaire : `colonnes.csv`, `defauts.csv`, `parametres.csv`, `types_evenements.csv`, § 8 et § 9 de `dictionnaire-base-v1.md`.
- `docs/exigences.md` : E2.3, E2.11, E2.14, E2.15, E2.20, E2.23, E2.25.
- Feuille de route : § 1.28, plan, et M1007 à M1041.
- Commentaire 7322428914 sur #279 et handoff 7330324720 de la PR #278.
- Code à `e737da6` :
  - `R/engagement.R:129-231`, `:1190-1522` ;
  - `R/risque_en_cours.R:294-365`, `:560-640`, `:1005-1020` ;
  - `R/tables.R:59-354`, `:500-575`, `:693` ;
  - `R/plan.R:24-90`, `:170-177`, `:554-631` ;
  - `R/outils.R:554-722` ;
  - `R/donnees.R:7030-7050`, `:7106-7151`, `:7524-7565` ;
  - `R/garanties.R:20-60` ;
  - `inst/extdata/garanties/*.csv`.

**Mesures.**

| Mesure | Script | Sortie citée |
|---|---|---|
| N : noyau sur des tranches écrites à la main | `v5_noyau.R`, `v6_noyau_pkg.R` | § B.13 |
| R : rentes de `construite-rentes-01` | `v1_independant.R` (chemin 1) et `v2_package.R` (chemin 2) | § B.14 : les deux chemins concordent à 10 décimales sur les 11 rentes |
| E : effets des hypothèses par défaut | `v3_effets.R` | § B.9 |
| I : lignes `A132_1` | `v4_a132.R` | § B.8 |
| C : contrôles de #279 | `q4.R` | § B.19 |

### B.1 Catalogue (#281 au rang 4b, #282 au rang 5a)

Le catalogue de B4 ne porte que des lois lues en comptes sociaux (ADR 0014, point 13 ; G3). La poursuite d'études et la mortalité des enfants ordinaires n'y entrent pas : en comptes sociaux, le service est certain jusqu'à la fin déterministe (E2.15). Elles entreront avec B7.

```csv
# garanties.csv
rente_conjoint,deces,v1
rente_education,deces,v1
# etats.csv (individu beneficiaire)
conjoint_survivant,beneficiaire,FALSE,Conjoint survivant bénéficiaire d'une rente de conjoint
conjoint_decede,beneficiaire,TRUE,Conjoint survivant décédé
conjoint_remarie,beneficiaire,TRUE,Conjoint survivant remarié (si non_remariage)
enfant_a_charge,beneficiaire,FALSE,Enfant à charge avant la fin déterministe de la charge
enfant_etudes,beneficiaire,FALSE,Enfant scolarisé ou apprenti entre age_limite et age_limite_etudes
enfant_handicape,beneficiaire,FALSE,Enfant handicapé à charge sans limite d'âge (prolongation_handicap)
enfant_fin_charge,beneficiaire,TRUE,Fin de la charge (fin déterministe atteinte)
enfant_decede,beneficiaire,TRUE,Enfant décédé
# transitions.csv
conjoint_survivant,conjoint_decede,mortalite_conjoint_cs,an,generation,
conjoint_survivant,conjoint_remarie,remariage,an,age_anciennete,lue seulement si non_remariage ; absence déclarée seule en B4 (M1024)
enfant_handicape,enfant_decede,mortalite_handicape,an,age,
# flux.csv
rente_conjoint,arrerage,rente_periodique,conjoint_survivant,taux_rente;age_terme
rente_conjoint,frais,frais,conjoint_survivant,
rente_education,arrerage,rente_periodique,enfant_a_charge;enfant_etudes;enfant_handicape,taux_rente;age_limite;age_limite_etudes
rente_education,frais,frais,enfant_a_charge;enfant_etudes;enfant_handicape,
# usages_tables.csv (colonne d'absence admise, M1021 ; nom de la colonne fixé par coder)
rente_conjoint,mortalite_conjoint_cs,mortalite,generation,FALSE
rente_conjoint,remariage,incidence,age_anciennete,TRUE
rente_education,mortalite_handicape,mortalite,age,FALSE
# postes.csv
rente_conjoint,rentes_en_service,engagement,dossiers,,,provision_mathematique_vie,TRUE,vap_rente,
rente_conjoint,arrerages_echus,engagement,dossiers,,,psap_vie,TRUE,termes_echus_non_payes,
rente_education,rentes_en_service,engagement,dossiers,,,provision_mathematique_vie,TRUE,vap_rente,
rente_education,arrerages_echus,engagement,dossiers,,,psap_vie,TRUE,termes_echus_non_payes,
```

- **Méthode `<m>` du point 22 de l'ADR 0014 : `termes_echus_non_payes`.** Le nom ne porte ni garantie ni poste ni référentiel ; il entre dans `METHODES_CATALOGUE`.
- **Témoins** : colonne vide. Le témoin n'entre au catalogue qu'avec son implémentation (§ B.11).
- **Colonne `axes`** : informative ; le noyau lit les axes de la table (ADR 0014, point 15).
- **Colonne `decomposition`** : un texte pour le lecteur. Aucune règle n'en est tirée.
- **`lectures.csv`** : identique pour les deux postes et les deux garanties.
  - `extraction.type_organisme` ;
  - `contrats` : `id_contrat`, `date_terme`, `date_fin`, `motif_fin`, `date_saisie_fin` ;
  - `garanties_souscrites` : `id_garantie_souscrite`, `id_contrat`, `code_garantie`, `date_effet`, `type_rente_conjoint`, `periodicite_prestation`, `terme_prestation`, `periodicite_cotisation`, `taux_technique_tarif`, `non_remariage`, `prolongation_handicap` ;
  - `parametres` : `id_garantie_souscrite`, `parametre`, `age_min`, `age_max`, `valeur` ;
  - `assures` : `id_assure`, `sexe`, `date_naissance` (lues pour D03a et D03b seulement) ;
  - `famille` : `id_membre`, `id_assure`, `lien`, `sexe`, `date_naissance`, `situation`, `date_saisie` ;
  - `sinistres` : `id_sinistre`, `id_assure`, `nature_sinistre`, `date_survenance`, `date_saisie` ;
  - `dossiers` : `id_dossier`, `id_sinistre`, `id_garantie_souscrite`, `date_ouverture` ;
  - `rentes` : `id_rente`, `id_dossier`, `id_membre`, `date_saisie` ;
  - `evenements` : `id_evenement`, `id_sinistre`, `id_dossier`, `id_rente`, `type_evenement`, `date_effet`, `date_saisie`, `montant`, `motif`, `justificatif` ;
  - `prestations` : `id_prestation`, `id_dossier`, `id_rente`, `type_prestation`, `nature_mouvement`, `date_reglement`, `debut_periode`, `fin_periode`, `date_saisie`.

  P5 **ne lit pas `famille.date_deces`** (§ B.9, D07a) ni `prestations.montant` (§ B.17).
- **Rang 5a** : seules les lignes `rente_education` s'ajoutent, sans aucun code propre à la garantie (G1).

### B.2 Plan (exigences tirées de la méthode, ADR 0014, point 28)

Pour toute garantie g du périmètre dont un poste déclare `vap_rente`, en `comptes_sociaux`. Le chemin entre en `plan_incomplet` s'il manque et en `plan_invalide` s'il est mal formé.

| Chemin | Domaine | Exigence |
|---|---|---|
| `tables$<usage>` pour chaque usage de la dérivation flux → états payeurs → transitions | soit une entrée (`identifiant`, `empreinte`, `statut`, `hors_axes`) ; soit **`list(F = <entrée>, M = <entrée>)`** (table par sexe, QB6) ; soit la chaîne **`"aucun"`** si `usages_tables.csv` admet l'absence | toujours (`mortalite_handicape` comprise, QB7) |
| `tables$serie_tme` | entrée existante, `refus` seul | dès qu'une garantie de rente est au périmètre en comptes sociaux (indicateur `A132_1`) : `.GARANTIES_SERIE_TME` s'étend |
| `taux$<g>$rentes_en_service$comptes_sociaux` | double dans [−0,05 ; 0,20], ou `"taux_tarif"` | toujours |
| `frais$<g>$rentes_en_service$comptes_sociaux$taux_chargement_gestion` | double ≥ 0, fraction de chaque arrérage futur | toujours |
| `frais$<g>$arrerages_echus$comptes_sociaux$taux_chargement_psap` | double ≥ 0, fraction de chaque arrérage échu non payé | toujours |
| `revalorisation$rentes$<g>$regle` | `"palier_1er_janvier"` (liste fermée, QB4) | toujours |
| `revalorisation$rentes$<g>$contrat_en_cours$taux_futur`, `...$contrat_resilie$taux_futur` | double dans [−0,05 ; 0,20] | toujours (D6) |
| `conventions$limite_age` | liste existante (`regle`, `age`) | dès qu'une garantie de rente est au périmètre (fins déterministes, QB13) |
| `postes$<g>$rentes_en_service` | `list(methode = "vap_rente", parametres)` | toujours |
| `...$parametres$origine_survie` | `"arrete"` (seule valeur en B4, QB2) | toujours |
| `...$parametres$rente_suspendue` | `"reprise_certaine"` (seule valeur en B4) | toujours |
| `...$parametres$ecart_age_conjoint` | entier dans [−30 ; 30], en années, positif pour un conjoint plus jeune | `rente_conjoint`, si une hypothèse D03a `regle` est déclarée pour `rentes_en_service` ou `tous` en comptes sociaux |
| `...$parametres$poursuite_etudes` | `"certaine"` (seule valeur en B4 ; `loi` en B7) | `rente_education` |
| `postes$<g>$arrerages_echus` | `list(methode = "termes_echus_non_payes", parametres = list())` | toujours |

Quatre règles complètent le tableau :
- Les postes de rente lisent les hypothèses de `plan$donnees$hypotheses` déclarées pour le poste `rentes_en_service` ou pour `tous`. Une ligne déclarée pour `arrerages_echus` est refusée (`plan_invalide`, QB12).
- **Limite (B2, § 2.3, erratum v1.0.24)** : `hypotheses` ne porte pas de garantie. Une ligne `rentes_en_service` vaut donc pour les deux garanties. Les clés `conjoint` et `enfant` de D03b les distinguent.
- **Fiche.** Une table par sexe donne deux lignes de `parametres_retenus$tables`, d'usage `<usage>/F` et `<usage>/M`, sans colonne nouvelle. Une absence déclarée donne une ligne d'`identifiant` `aucun` et `NA` partout ailleurs. `COLONNES_TABLES_RETENUES` est inchangé.
- `solvabilite_2` reste refusé (G3).

### B.3 Adaptateur des rentes en service : ce que la base dit d'une rente

**Service de `donnees` (QB3).** Je propose une fonction sans point, `rentes_a_date(vue)` (nom à fixer par `coder`), qui rend une ligne par rente retenue. Elle s'appuie sur `.statut_service()` (`R/donnees.R:7119`), seule implémentation du statut de service, déjà lue par D07. Colonnes :
- `id_rente`, `id_dossier`, `id_membre`, `id_sinistre`, `id_garantie_souscrite` ;
- `classe` : `service`, `suspension`, `extinction` ou `non_ouvert` ; `NA` si le statut n'est pas déterminé (logique à trois valeurs) ;
- `date_ouverture` (`ouverture_service`) ;
- les événements de montant visibles à A : `date_effet`, `montant`, programmés compris ;
- `fin_payee` : plus grande `fin_periode` des lignes `arrerage` de nature `paiement` de la rente, visibles à A ;
- le dernier `fin_service`, avec `date_effet`, `motif` et `justificatif` ;
- un `fin_service` programmé (date d'effet postérieure à A, visible).

L'adaptateur, dans `engagement`, lit cette sortie, la vue et le plan, puis rend les tranches.

**Population.**
- Une rente est dans la population si elle remplit toutes les conditions suivantes :
  - garantie `rente_conjoint` ou `rente_education` au périmètre ;
  - rente retenue, non exclue pour `engagement` ;
  - couverture non exclue (`garanties_couverture_exclue()`) ;
  - `classe` vaut `service` ou `suspension`, ou `extinction` sous D06 `H` (§ B.9).
- `non_ouvert` relève de P6 (B4b) : c'est une limite (§ B.17).
- Une `classe` non déterminée arrête le poste : `parametre_non_determine`.
- **Unités** : les dossiers qui ont au moins une rente dans la population.

**Données d'une rente.**
- **Bénéficiaire** : ligne valable de `famille` à A, par `rentes.id_membre`. Elle donne `date_naissance`, `sexe` et `situation`.
- **Génération** : année civile de la date de naissance réelle, indépendante de `conventions$age`.
- **Garantie souscrite** : la version du dossier (`dossiers.id_garantie_souscrite`, en vigueur à la survenance). Elle donne la périodicité, le terme, `type_rente_conjoint`, `non_remariage`, `prolongation_handicap` et `taux_technique_tarif`.
- **Paramètres** :
  - `taux_rente` ; les paliers (`age_min`, `age_max`) pour `rente_education` ;
  - `age_terme` (temporaire), `age_limite`, `age_limite_etudes`.
  - Un paramètre lu absent, à plusieurs valeurs ou exclu arrête le poste : `parametre_non_determine` (B2, § 5.5).
- **Montant d'un mois m** : le montant du dernier événement de montant de date d'effet au plus p_m, où p_m est le premier jour du mois. Il est ensuite ajusté du palier (§ B.6) et revalorisé (§ B.4).
- **Contrat résilié** : `contrats.date_fin` connue et visible à A. Une partie de fin non déterminée arrête le poste (`parametre_non_determine`).
- **Fins déterministes** (QB13). Fin = `date_atteinte_age(naissance, L + (regle == "depassement"), conventions$limite_age$age)`, pour L = `age_terme`, `age_limite` ou `age_limite_etudes`. C'est l'arithmétique de D07c (`R/donnees.R:7042`), écrite une fois (G1). Je recommande une fonction sans point de `donnees`, partagée par D07c et par l'adaptateur. Un `fin_service` programmé visible à A borne la tranche s'il est antérieur à cette date.
- **Premier mois non payé** : le mois qui suit `fin_payee`. Sans aucun paiement visible, c'est le premier mois de p_m ≥ `date_ouverture`.

### B.4 Noyau `vap_rente()` : termes, coupure, survie, revalorisation, frais, actualisation

Ces règles ont une seule implémentation chacune (ADR 0014, point 6).

1. **Mois dû** (convention `fractionnement = "echeances_exactes"`, QB1).
   - Un mois m est dû dans une tranche [début, fin) si début ≤ p_m < fin.
   - Sa probabilité est la survie de l'origine à l'instant « début du mois », soit la fin de la journée p_m − 1 (`instant_date = "fin_journee"`) : S_m = S(A → p_m − 1). Un décès daté du 1er du mois laisse ce mois dû ; une fin déterministe datée du 1er ne le laisse pas. C'est la règle du § A.12 : « un mois est dû si le bénéficiaire est vivant à son début et dans un état payeur ; au décès, paiements jusqu'à la fin du mois ».
2. **Terme.**
   - Les périodes sont calendaires, de P mois (12, 6, 3, 1 ; même constante que `donnees`).
   - Une ligne d'échéancier par terme et par tranche qui y a au moins un mois dû :
     - `flux` = Σ des montants mensuels de la tranche dans la période ;
     - `probabilite` = moyenne des S_m de ces mois.
   - Date : dernier jour de la période pour un terme `echu`, premier jour pour un terme `a_echoir`.
   - *Statut* : résultat exact. flux × probabilité = Σ_m montant_m S_m est l'espérance de la somme versée, par linéarité.
3. **Coupure** (ADR 0014, point 21) : un terme de date ≤ A est **échu**, de probabilité 1, sans actualisation. Les autres sont futurs.
4. **Survie sous une loi.**
   - **Grille** : les dates d'atteinte des âges k0, k0 + 1, …, données par `date_atteinte_age(naissance, k, conventions$age)`, où k0 est l'âge à A (`calculer_age()`). C'est l'ancre des lois sur l'axe `age`. La génération reste fixe sur la trajectoire. Il n'y a donc pas de « deux axes mobiles » en B4 ; l'ancienneté entre avec B5.
   - **Formule** : L(t) = Π_{k0 ≤ j < k}(1 − q_j) · p(s), où s = durée(D_k, t) / durée(D_k, D_{k+1}) (`decompte_jours`) et p(s) suit `repartition_annee`. On a S(A → t) = L(t) / L(A).
   - **Implémentation** : `.survie_effet()`, déplacée (M1023), à laquelle j'ajoute un argument `grille`. P3 lui passe les anniversaires d'effet qu'elle calcule aujourd'hui, ses sorties restent `identical()`. C'est un écart de lettre (§ B.18).
   - **Lecture des q** : par `probabilite()` seule, sur les points (k, g) de la trajectoire.
5. **Composition** : le produit des survies des lois de l'état, dans l'ordre radix des usages (point 18).
6. **Horizon** (point 9).
   - Une loi borne la trajectoire si un q lu vaut 1 (ou si la valeur extrapolée sous `derniere_valeur` vaut 1). La survie est alors nulle à la fin de cet âge, et le noyau n'engendre aucun terme au-delà.
   - Une tranche sans fin dont aucune loi ne borne est arrêtée : `horizon_non_borne`.
   - Un point hors des axes sous `refus` arrête la rente : `hors_axes`.
   - Un point hors domaine arrête la rente quelle que soit la déclaration : `hors_domaine`.
7. **Revalorisation future** (QB4). Le montant mensuel est multiplié par Π (1 + r_y) sur les 1er janvier y de l'intervalle (ancre, p_m].
   - ancre = max(A, date d'effet du montant en vigueur pour le mois) ;
   - r_y = `taux_futur` du segment `contrat_resilie` si la date de fin du contrat est antérieure au 1er janvier y, celui de `contrat_en_cours` sinon.
   - Implémentation : nouvelle valeur `prorata = "palier_1er_janvier"` de `facteur_revalorisation()` (point 8). La fonction admet un `taux_par_annee` vide et reçoit le chemin du plan de son refus.
   - Un montant programmé au-delà de A n'est pas revalorisé une seconde fois à sa propre date (ancre).
8. **Frais** : une ligne `frais` par ligne d'arrérage, de même date et de même probabilité, de flux `taux` × flux. Le taux vient de `taux_chargement_gestion` pour une ligne future et de `taux_chargement_psap` pour une ligne échue.
   - **Écart** : le noyau reçoit deux taux par rente, non un seul (point 4).
9. **Actualisation** : par `valeur_actuelle_probable()` seule.
   - Lignes futures : type `taux`, origine A, taux de la rente (§ B.8), passé en scalaire rente par rente ou par groupe de taux. La fonction n'est pas modifiée, sauf l'ajout de `rente_periodique` à `TYPES_FLUX_ECHEANCIER`.
   - Lignes échues : type `aucune`.
10. **Tri** : par (`cle`, `id_rente`, `date`, rang de la tranche, `type_flux`), en tri radix. Le rang de la tranche est ajouté au point 5 de l'ADR : deux tranches peuvent donner deux lignes à la même date (cas N3, § B.13).

### B.5 Rente de conjoint (#281)

- **État payeur** : `conjoint_survivant`, une tranche.
- **Viagère** : tranche sans fin, sous `mortalite_conjoint_cs`, lue avec la table du sexe du conjoint si le plan la déclare par sexe.
- **Temporaire** : même tranche, finie à la date d'atteinte d'`age_terme`. Pour une temporaire, la mortalité avant le terme est la seule loi (D3, M123).
- **Remariage** (P6) : la loi n'est lue que si `non_remariage` vaut `TRUE`. En B4, elle ne peut être que déclarée absente (M1024). C'est le point prudent des comptes sociaux (recensement, § 5) et le seul admis faute de format `incidence` (#283).
- **Origine de la survie** (Q7, QB2). C'est la date à laquelle le bénéficiaire est tenu pour présent dans l'état payeur, celle qui conditionne la survie. En B4, seule `arrete` est admise : vivant à A, point prudent, cohérent avec la probabilité 1 des termes échus (point 21). `derniere_information` est la valeur centrale ; elle entre avec B7 et demandera d'amender le point 21.
- **Rente suspendue** : valorisée comme en service sous `reprise_certaine` (recensement, § 3.5). Les mois suspendus échus sont des arrérages échus non payés, car le rappel est dû à la reprise. La rente garde le statut `exact` : c'est une hypothèse déclarée du plan, non une hypothèse par défaut.
- **D10f à plusieurs rentes de conjoint** : limite déclarée (§ B.9).

### B.6 Rente d'éducation (#282), même `vap_rente` (aucune fonction propre à la garantie)

**Tranches**, `poursuite_etudes = "certaine"`, F1 et F2 étant les dates de fin d'`age_limite` et d'`age_limite_etudes` :
- situation `handicape` et `prolongation_handicap` vrai : une tranche `enfant_handicape`, sans fin, sous `mortalite_handicape`, avec survie depuis A. L'enfant est en état handicapé dès A, quel que soit son âge ;
- situation `scolarise` ou `apprenti` et `age_limite_etudes` présent : `enfant_a_charge` sur [début, F1), puis `enfant_etudes` sur [max(début, F1), F2), sans loi (service certain, E2.15) ;
- autre situation : `enfant_a_charge` sur [début, F1), sans loi ;
- situation `NA` pour un enfant dont la prolongation décide : arrêt `famille_non_determinee`, en lecture de Kleene, comme D07c (`non_defini`).

**Âge inconnu** : arrêt `famille_non_determinee` du poste (plus petit dossier), jusqu'à #100 (B4b). C'est la décision de la fiche (P2, T4). Conséquence à mesurer au rang 5a : un enfant bénéficiaire de `-08` sans date de naissance (D03a injecté à 0,05) arrête le poste `rente_education` de R1 et R2, et donc le total de la garantie.

**Paliers** (QB5). Le montant du mois m est m_ev × τ(palier(âge(p_m))) / τ(palier(âge(d_ev))), où m_ev et d_ev sont le montant et la date d'effet de l'événement en vigueur et l'âge suit `conventions$age`. Un palier s'applique donc à partir du premier mois commencé à son anniversaire ou après. Si palier(A) ≠ palier(d_ev), une ligne d'indicateur `palier_non_enregistre` est écrite (`id_rente`, palier de d_ev, palier de A), pour ne rien corriger en silence. Un âge que ne couvre aucun palier, sur un mois de probabilité positive, donne `parametre_non_determine`.

### B.7 Arrérages échus non payés (poste `arrerages_echus`, ADR 0014, points 21 à 24)

- **Montant** : la somme nominale des lignes échues de l'échéancier du noyau (arrérages et frais).
- **Identité testée** : pour chaque rente, la réunion des lignes retenues par les deux postes est `identical()` à l'échéancier du noyau.
- **Unités** : les dossiers qui ont au moins une ligne échue (le point 23 est confirmé), plus les dossiers restitués à 0 quand une hypothèse `H` du § B.9 décide qu'il n'y a pas de terme échu (règle de provenance de B2, § 5.8).
- **Arrêts** : une rente arrêtée arrête les deux postes, puisque les deux postes lisent un seul échéancier.
- **Hors de la règle** : les régularisations et les paiements partiels d'une période (limite, § B.17).

### B.8 Taux retenu, `tarif_vie`, `A132_1` (M85 ; D4, M124)

- **Taux de la rente** : la valeur déclarée, ou, sous `taux_tarif`, le `taux_technique_tarif` de la version du dossier. S'il manque, la valeur de D03h s'applique.
- **Indicateurs**, écrits par `rentes_en_service` seul, par version (garantie souscrite) des dossiers valorisés, triés par `id_garantie_souscrite`. Comme P3 : toutes les lignes `tarif_vie` (détail `id_contrat=…;id_garantie_souscrite=…[;hypothese_D03h]`), puis les lignes `A132_1` à la date d'effet de la version, puis celles à l'arrêté (`approximation_arrete`), puis les lignes hors axes et `palier_non_enregistre`.
- **`A132_1`** : par `indicateur_a132_1()` seule, avec :
  - `nature_primes` tirée de `periodicite_cotisation` ;
  - `date_terme` = `contrats.date_terme` (`terme_absent` pour un collectif) ;
  - le taux du tarif après D03h.
- **Mesure I.** Série `tme_fictive_b4` à 2,00 % de 2009-01 à 2025-12, 204 mois, empreinte `09918db9ef59ad2dbf86df4d32e73298`. GS2 et GS3 : `valeur_regle` 0.012, `valeur_retenue` 0.0125, `depassement NA` (bornes 0,01 et 0,0125), aux deux dates. GS4 (D03h, 0) : `depassement FALSE`.

### B.9 Défauts lus et traitements (dictionnaire, § 9 ; P6)

| Défaut | Traitement déclaré | Lecture par les deux postes de rente | Entre dans le statut de |
|---|---|---|---|
| D03a (naissance d'un bénéficiaire) | `X` (famille) : ligne exclue, date inconnue → arrêt `famille_non_determinee` ; `H` `regle` : conjoint, naissance = naissance de l'assuré + `ecart_age_conjoint` ans (`ajouter_mois(n, 12·e)`) ; naissance de l'assuré inconnue → arrêt `famille_non_determinee` ; enfant → arrêt `famille_non_determinee` (jusqu'à #100) | toujours | `rentes_en_service` ; `arrerages_echus` si la rente a une fin déterministe |
| D03b (sexe) | `H` seul : lu si une loi de la rente est déclarée par sexe ; clés `conjoint`, `enfant` ; `oppose_assure` et `identique_assure` lisent `assures.sexe`, à défaut la clé `assure` de la même ligne ; clé absente → `plan_incomplet` à la lecture ; aucune hypothèse appliquée → `declaration_manquante` après tous les arrêts (B2, § 6.2) | seulement si une table par sexe est lue | `rentes_en_service` |
| D03h (taux du tarif) | `H` décimal : taux du tarif = valeur ; sans hypothèse appliquée → `declaration_manquante` après tous les arrêts (comme P3) | si le taux vaut `taux_tarif`, et pour les indicateurs | `rentes_en_service`, si le taux vaut `taux_tarif` |
| D06 (`fin_service` `deces_beneficiaire` sans justificatif) | `S` : clôture retenue, rente hors population ; `H` `regle` : clôture non retenue, rente valorisée comme en service depuis son premier mois non payé, au dernier montant connu (point prudent du dictionnaire) | rente | les deux |
| D07a (décès connu ailleurs) | `H` `regle` : extinction à la date du décès connu (le plus ancien des cas (i) à (iii) de `.regle_v_extinctions()`) ; mois dus jusqu'au mois du décès inclus ; unité à 0 s'il ne reste rien ; `S` : rente valorisée en service | rente | les deux |
| D07c (fin de charge) | `H` `regle` : extinction à la date de fin reconstituée (§ B.3) ; `S` : même montant (la fin déterministe s'applique toujours), statut inchangé | rente | les deux, sous `H` |
| D10f (décès du conjoint partiel) | `H` `regle` : extinction de la rente de conjoint à la date du `second_deces` ; **plus d'une rente de conjoint non éteinte dans le sinistre : arrêt `famille_non_determinee`** (limite déclarée, #128, point 2, Bdr-f) ; `S` : rente lue telle quelle ; **non exercé en B4** (aucune garantie `double_effet`) : test unitaire sur une variante de la base (§ B.16) | rente | les deux |
| D03f (période d'un arrérage manquante) | `X` : paiement exclu ; `H` : période de la périodicité contractuelle qui finit à `date_reglement` ; `conserver` : `fin_payee` inconnue si le paiement peut être le dernier → `parametre_non_determine` | `fin_payee` | les deux |
| D07b, D02a, D02b, D03g, D09 sur `evenements.montant` | portés par la vue : `X` hors population avec enjeu, ou S2 (B2, § 5.8) | — | S2 |

**Ajouts au recensement.** D03f et le rôle de la vue pour D07b s'ajoutent à la liste du recensement (révision 8, § 3.5).

**D07a ne couvre pas `famille.date_deces`** : un décès saisi seulement dans `famille`, rente en service, n'est pas détecté. P5 ne lit pas la colonne, ce qui est prudent. L'issue I-1 est proposée au § B.20.

**Effets chiffrés des hypothèses par défaut** (mesure E ; chaque valeur est un jugement d'expert, prudent en comptes sociaux).

| Hypothèse | Valeur du plan R3 | Alternative écartée | Effet sur la rente |
|---|---|---|---|
| D03b, conjoint | `F` | `M` | RC4 : 435 199,5098729621 au lieu de 370 980,7663926722 (+64 218,74) |
| D03a, écart d'âge | `+3` | `0` ; `−3` | RC5 : 129 310,5802730025 au lieu de 112 173,1226125311 ; 96 178,7528951772 |
| D03h | `0` | `0.0125` | RC2 : 21 434,3123555805 au lieu de 20 987,1620728477 |
| D06 | `H` | `S` | DC6 : +124 262,5909829879 (futurs) et +10 605 (échus) au lieu de 0 |
| D07a | `H` | `S` | DC7 : 0 au lieu de 310 480,5764948913 et 2 227,05 |
| D6, contrat résilié | `taux_futur` 0 | 0,01 | RC2 : 21 434,3123555805 au lieu de 21 927,3123130998 |

### B.10 Statuts, arrêts, incertitude

**Statut d'une rente.**
- Le noyau rend le statut selon la règle de Q-A4 (ADR 0014, point 19, avec ses cinq précisions). En B4, toutes les rentes relèvent du premier cas : `exact`. C'est vérifié sur le catalogue du § B.1, qui porte au plus une loi par état payeur.
- L'adaptateur abaisse le statut à `jugement_expert` par `statut_le_plus_faible()` dans trois cas, selon la règle de provenance de B2, § 5.8 :
  - S1 : une hypothèse `H` du § B.9 entre dans le poste ;
  - S2 : une ligne lue est sous une hypothèse de la vue ;
  - S3 : un point est lu hors des axes sous `derniere_valeur`.
- Le dossier prend le statut le plus faible de ses rentes, la cellule celui de ses dossiers.

**Arrêts** (ADR 0010, point 11 ; B2, § 6.2).
- Ordre :
  1. arrêts du bilan ;
  2. garanties invisibles ;
  3. lignes refusées ;
  4. arrêts nés du calcul : plus petit dossier (tri radix), avec son motif ;
  5. refus nés à la lecture (`declaration_manquante`, `plan_incomplet` de D03b) ;
  6. `montant_non_fini`.
- Dans une rente, le premier motif selon l'ordre `parametre_non_determine`, `famille_non_determinee`, `hors_domaine`, `hors_axes`, `horizon_non_borne`. Cet ordre règle le rang de `hors_domaine` que laissait ouvert le § A.6.
- **Motif nouveau : `horizon_non_borne`.** Avec `hors_domaine` (M1027), c'est un motif d'arrêt publié nouveau, donc un point sensible (ADR 0010, point 11).

**Incertitude de P5** (QB10).
- **Aléa de processus d'une rente** : avec T l'instant de sortie des états payeurs et c_m le montant actualisé du mois m (frais compris), X = Σ_m c_m 1{T > τ_m}.
  - E[X] = Σ_m c_m S_m ;
  - Var[X] = Σ_m Σ_n c_m c_n (S_{max(m,n)} − S_m S_n) = Σ_m c_m² S_m(1 − S_m) + 2 Σ_{m<n} c_m c_n S_n(1 − S_m) ;
  - *statut* : résultat exact sous le modèle, puisque 1{T>τ_m}·1{T>τ_n} = 1{T>τ_{max}}.
- **Poste** : somme des variances, sous l'hypothèse déclarée d'indépendance des bénéficiaires.
- **Erreur de modèle** : sensibilités par plans variantes (E2.24).
- **Erreur d'estimation** : aucune propre, les tables étant des entrées.
- **Erreur de simulation** : sans objet.
- **Recommandation** : la formule est fixée ici. L'implémentation et la restitution vont en B4c, qui en a besoin pour le produit de P7 (recensement, § 3.7). En B4, rien n'est restitué : aucun champ ni colonne nouvelle, conformément à M1022.

### B.11 Témoin `vap_monte_carlo` (QB11)

Je recommande B10 (3), non B4.
- La justesse du noyau se recoupe en B4 par les valeurs en dur (deux chemins, § B.13 et § B.14) et par `flux_esperes_rentes` de `-08` : biais nul sans erreur de simulation quand le plan égale la loi vraie, au § A.16.
- Le témoin n'ajouterait qu'un constat de simulation sur un calcul exact.

### B.12 Restitution

- `dossiers` : une ligne par dossier et par poste.
  - `etat` est la classe de `.statut_service()` du dossier à A (`service`, `suspension`, `extinction` pour une unité à 0) ;
  - `date_entree_etat` est la date d'effet du dernier événement porteur ;
  - `hypotheses_defaut` porte les codes du § B.9.
- `echeanciers` : `cle` = `id_dossier`, `etat` = état payeur de la tranche, types `rente_periodique` et `frais`. `id_rente`, `echu` et le rang de la tranche restent internes (M1022).
- `nombre_dossiers` du total : chaque dossier compte une fois (M1020).
- Segmentation : comme P1 (unité dossier ; `annee_survenance` = année de survenance du sinistre).

### B.13 Valeurs en dur du noyau (tranches écrites à la main ; rang 4a)

**Hypothèses communes.** A = 2025-12-31 ; `revolu`, `uniforme`, `exact_exact` ; aucun terme échu ; aucun frais.

**Tables.**
- `age_fictive_b4_1` (`lx_age`, 70:73 = 100000, 90000, 72000, 0 ; q = 0,1, 0,2, 1), empreinte `46f63d684cda53dd0f4f3aaf4f4157bc`.
- `age_fictive_b4_2` (70:73 = 100000, 95000, 90250, 85737,5 ; q = 0,05), empreinte `4ce797b4dd2df4672e259b2701fcfec3`.
- `generation_fictive_b4` du § A.9, empreinte `2c6e715fe06881fcef7668563250af76`, recontrôlée.

| Cas | Rente | Valeur | Contrôles de lignes |
|---|---|---|---|
| N1, viagère, table par âge | née le 1955-01-01, 1 200 €/an, annuelle échue, i = 0, r = 0 | **1615.4252370349** | 3 termes : 2026-12-31 (12 mois, proba 0.9090180564008927) ; 2027-12-31 (0.4369875458346053) ; 2028-12-31 (1 mois, 100 €, 0.0021851435235079) ; survie nulle au 73e anniversaire (q72 = 1) |
| N2, temporaire | N1, fin 2027-01-01 | **1090.8216676811** | 1 terme |
| N3, deux tranches | service certain ; 1 200 jusqu'au 2026-05-15, 2 400 du 2026-05-15 au 2027-01-01 ; trimestrielle échue ; i = 0,02 | **1874.0439831857** | **deux lignes le 2026-06-30** : 200 (tranche 1, avril et mai) et 200 (tranche 2, juin) |
| N4, deux lois | N1 sous `age_fictive_b4_1` × `age_fictive_b4_2` | **1557.6992521604** | 2026-12-31 : proba 0.8891089177830382 |
| N5, table par génération, même usage que N1 | née le 1951-06-30, génération 1951, fin 2026-06-30, mensuelle échue | **594.3099039182** | probas 1 ; 0.9960888474825963 ; … ; 0.9809489022539368 |
| N5b | N5 viagère, `refus` | arrêt `hors_axes` | âge 76 hors des axes (`attr hors_axes` = 3) |
| N5c | N5 viagère, `derniere_valeur` | arrêt `horizon_non_borne` | q extrapolé 0.0540021614661179 < 1 |
| N6 | A = 2021-12-31, née le 1950-06-30 | arrêt `hors_domaine` | (71, 1950) : `NA`, `hors_domaine` = 1 |

*Statut* : résultat exact (arithmétique double ; tolérance relative 1e-10 recommandée). Les chemins 1 et 2 sont identiques à 10 décimales.

### B.14 Valeurs en dur sur `construite-rentes-01` (couple R3, A = 2025-12-31)

**Compléments au § A.18** (fixés ici ; ils ne contredisent rien du § A.18) :
- AS4 : M, né le 1970-10-10 ; AS5 : F, née le 1950-04-04.
- Ouvertures : RC4 2021-02-01 à 10 000 ; RC5 2017-08-01 à 7 000 ; RC6 2016-07-01 à 6 000, sans modification ; RE1 2020-06-01 à 4 000 ; RE2 2020-06-01 à 4 000 ; RE4 2021-02-01 à 10 000. Les montants 2025 sont ceux du § A.18, au 2025-01-01.
- RC3 à RC7 sur GS2 (CT1) ; RE1 et RE2 `scolarise` ; GS3 : paliers du § A.13.

**Tables du plan.**
- `rentes_fictive_b4_f` et `rentes_fictive_b4_m` (`lx_generation`, statut `fictive`, provenance « table fictive, sans source (tests B4) ») :
  - générations 1920:2025, âges 0:111 ;
  - l_0 = 100000 et l_{x+1} = l_x (1 − q_x), avec q_x = 0,8 · min(1, q_ref,s(x) · 0,99^(g − 1950)) pour x ≤ 109 et q_110 = 1 ;
  - q_ref du § A.12 ;
  - écrites par formule dans le fichier de test.
- Empreintes mesurées : `d7406477d43cd6ad391f8a4b7a649e2b` (F) et `e405a305fda04edf72e3c8467d2d87d5` (M). Elles valent sur la plateforme de mesure ; `exp()` peut différer d'un ulp ailleurs.
- Contrôles : q_F(65, 1960) = 0.00368315421925391 ; q_M(61, 1964) = 0.0047780014597375.

**Plan R3** (`recommandees`, comptes sociaux).
- `mortalite_conjoint_cs` et `mortalite_handicape` = `list(F = rentes_fictive_b4_f, M = rentes_fictive_b4_m)`, `refus` ; `remariage = "aucun"` ; `serie_tme` = `tme_fictive_b4` (`refus`, décalage 1).
- Taux `taux_tarif` ; frais : gestion 0,03, PSAP 0,01.
- Revalorisation : `palier_1er_janvier`, en cours 0,01, résilié 0.
- Conventions : `revolu`, `fin_journee`, `uniforme`, `echeances_exactes`, `exact_exact`, `limite_age = (atteinte, revolu)`.
- Postes :
  - conjoint : `origine_survie = "arrete"`, `rente_suspendue = "reprise_certaine"`, `ecart_age_conjoint = 3L` ;
  - éducation : les mêmes, plus `poursuite_etudes = "certaine"`, sans `ecart_age_conjoint` ;
  - `arrerages_echus` : `termes_echus_non_payes`.
- Hypothèses (poste `rentes_en_service`, `comptes_sociaux`) : D03a `regle` ; D03b `assure=M;autre=F;conjoint=F;enfant=F` ; D03h `0` ; D06 `regle` ; D07a `regle` ; D07c `regle`.
- Seuils : `d07b_mois` 6 ; D02c du § A.18.
- `restitution$echeanciers = "tous"`.

**Valeurs par rente** (« futurs » : poste `rentes_en_service` ; « échus » : poste `arrerages_echus`).

| Rente | Cas | Futurs | Échus | Termes futurs | Statut (futurs / échus) |
|---|---|---|---|---|---|
| RC1 | viagère, terme T4 échu non payé | 246120.1411495622 | 2121 | 181 (dernier 2071-03-31) | exact / exact |
| RC2 | temporaire, contrat résilié, D03h, mensuelle à échoir | 21434.3123555805 | — (pas une unité) | 42 (2026-01-01 à 2029-06-01) | JE / — |
| RC3 | suspendue | 241688.9780371205 | 2272.5 | 171 | exact / exact |
| RC4 | D03b → F | 435199.5098729621 | 2651.25 | 232 | JE / exact |
| RC5 | D03a, naissance imputée 1953-04-04 | 129310.5802730025 | 1855.875 | 154 | JE / exact |
| RC6 | D06 `H` | 124262.5909829879 | 10605 (7 termes) | 143 | JE / JE |
| RC7 | D07a `H` | 0 | 0 | — | JE / JE |
| RE1 | études (prolongation certaine), palier 0,20 au 2030-04-20 | 96112.5394921258 | 1590.75 | 51 lignes | exact / exact |
| RE1, variante « âge limite » (situation `autre`) | fin 2030-04-20 | 28072.3200636436 | 1590.75 | 18 | — |
| RE2 | en études jusqu'à 26 ans (2032-09-01) | 57413.9982647610 | 2121 | 27 | exact / exact |
| RE3 | D07c `H` | 0 | 0 | — | JE / JE |
| RE4 | handicap, viagère, `mortalite_handicape` | 710428.3589417583 | 2651.25 | 341 (dernier 2111-03-31) | exact / exact |

**Lignes de contrôle** (`%.15g` ; mesure `v7_lignes.R`).

| Rente | Date | Flux | Probabilité | Actualisation |
|---|---|---|---|---|
| RC1 | 2026-03-31 | 2121 | 0.999696383446149 | 0.996941599342191 |
| RC1 | 2071-03-31 | 3318.96359487617 | 0.00998293064063092 | 0.570024186237578 |
| RC2 | 2026-02-01 | 500 | 0.999593222682546 | 1 |
| RC2 | 2029-06-01 | 500 | 0.980986216726531 | 1 |
| RE1, tranche 1 | 2030-06-30 | 551.7802763025 (1 mois) | 1 | 0.945680704530498 |
| RE1, tranche 2 | 2030-06-30 | 1471.41407014 (2 mois) | 1 | 0.945680704530498 |
| RE4 | 2111-03-31 | 4117.90377459226 | 0.0132600026897516 | 0.346810316439212 |

Le palier de RE1 vaut 6300 × 0,20 / 0,15 = 8400.

**Dossiers et cellules.**
- `rente_conjoint` :
  - `rentes_en_service` : DC1 à DC7, 7 unités, cellule **1198016.1126712156**, JE ;
  - `arrerages_echus` : DC1, DC3, DC4, DC5, DC6, DC7, 6 unités, **19505.625**, JE ;
  - total de la garantie **1217521.7376712156**, `nombre_dossiers` 7.
- `rente_education` :
  - `rentes_en_service` : DE1 153526.5377568868 (exact) et DE4 710428.3589417583 (JE), cellule **863954.8966986451** ;
  - `arrerages_echus` : DE1 3711.75 (exact), DE4 2651.25 (JE), cellule **6363** ;
  - total **870317.8966986451**, `nombre_dossiers` 2.
- Sommes par `somme_montants()`.
- **Variante D06 `S` et D07a `S`** : `rentes_en_service` 1384234.0981831190 ; `arrerages_echus` 11127.675.
- Aucune ligne hors axes ni `palier_non_enregistre` ; lignes `A132_1` et `tarif_vie` au § B.8.

*Statut* : résultat exact sous le plan, par deux chemins indépendants (R base, et fonctions du package `construire_table`, `probabilite`, `.survie_effet`, `date_atteinte_age`, `valeur_actuelle_probable`), concordants à 10 décimales. Tolérance relative recommandée : 1e-9.

### B.15 Tableau prévisionnel des provisions totales nouvelles

| Couple | Rang | Garantie | Total en comptes sociaux | Statut | Provenance |
|---|---|---|---|---|---|
| R3 | 4b | `rente_conjoint` | 1 217 521,7376712156 | `jugement_expert` | appels directs aux fonctions du package (§ B.14) |
| R3 | 5a | `rente_education` | 870 317,8966986451 | `jugement_expert` | idem |
| R1, R2 | 4b, 5a | les deux | **non calculable à `e737da6`** : le jeu `v1-modeste-08` est en cours de production (rang 3) et aucun adaptateur n'existe | — | ordre de grandeur, *jugement d'expert non mesuré, à ne pas reporter* : quelques millions d'euros pour `rente_conjoint` (environ 45 conjoints × environ 7 500 €/an × ä ≈ 25), moins d'un million pour `rente_education` ; R1 et R2 peuvent être arrêtés pour `rente_education` (D03a enfant, § B.6) |
| dix couples existants | 4b, 5a | `deces` | inchangés | — | *hypothèse* P0.6, à mesurer |

Le tableau visé reste celui des rangs 4b et 5a, remesuré dans le package.

### B.16 Critères d'acceptation

**#281** (rangs 4a et 4b) :
1. N1 à N6 (rang 4a), y compris les deux lignes de N3 et les trois arrêts ;
2. valeurs du § B.14 pour RC1 à RC7, la variante (S, S) et les lignes de contrôle ;
3. identités des points 5, 23 et 27, et total = somme des unités (`identical()`) ;
4. `plan_incomplet` pour chaque entrée du § B.2 qui manque ; `plan_invalide` pour une absence déclarée sur `mortalite_conjoint_cs` et pour une hypothèse déclarée pour `arrerages_echus` ;
5. D10f `H` sur une variante de la base (dossier `double_effet` de SI1 avec `second_deces`) : RC1 éteinte à la date du `second_deces` ; avec une seconde rente de conjoint dans SI1, arrêt `famille_non_determinee` ;
6. P3 `identical()` après le déplacement de `.survie_effet()` ;
7. graphe inchangé ;
8. dix couples `identical()` ;
9. tableau avant / après.

**#282** (rang 5a) :
1. valeurs du § B.14 pour RE1 à RE4 et la variante « âge limite » ;
2. `grep` : aucune fonction propre à l'éducation ;
3. `rente_conjoint` et les dix couples `identical()`.

### B.17 Limites déclarées

- P6 (rentes non ouvertes) absent jusqu'à B4b ; remariage absent (#283) ; origine `arrete` seule.
- Le détail par rente n'est pas restitué (M1022) ; l'aléa de processus non plus (B4c).
- Une hypothèse de poste vaut pour les deux garanties (§ B.2).
- Régularisations et paiements partiels ignorés (`fin_payee` seule) ; `prestations.montant` non lu.
- Sous D06 `H`, les revalorisations passées non saisies ne sont pas reconstituées.
- D10f à plusieurs rentes de conjoint : arrêt (Bdr-f).
- D07a sans `famille.date_deces` (I-1).
- Enfant sans date de naissance : arrêt (jusqu'à #100).
- Terme à échoir non mensuel : convention du § B.4, point 2 ; aucun cas dans les données de B4.

### B.18 Écarts à annoter

**ADR 0014** (lettre seule, sans changement de point de décision) :
- point 4 : deux taux de frais par rente ;
- point 5 : rang de tranche dans le tri ;
- point 8 : `prorata = "palier_1er_janvier"` et `taux_par_annee` vide admis ;
- point 17 : argument `grille` de la survie déplacée ;
- point 22 : `<m>` = `termes_echus_non_payes` ;
- point 23 : unités à 0 sous `H` ;
- point 21 : à amender en B7 pour `derniere_information`.

**§ A.17** : déclarations des couples (D06 `H`, D03b `conjoint=F`, QB8) ; seuil `d07b_mois` également pour R3.

**Dictionnaire** : `age_terme` lu sous `conventions$limite_age` (QB13) ; la ligne P5 du § 8 cite `famille.date_deces`, que P5 ne lit pas.

**`docs/exigences.md`, E2.14** (annotation à proposer, ADR 0014, « Conséquences ») :
- « rentes de conjoint et d'éducation (rentes en service, **arrérages échus non payés, poste distinct en PSAP vie (D1, M121 ; ADR 0014, point 22)**, rentes à constituer, tardifs) ».
- La phrase « les frais des autres postes de sinistres, rentes en service comprises, attendent un texte établi : issue #14 » contredit le recensement, § 3.5 (R343-3, 1°, vérifié). C'est à `regulatory`.

**Simulateur (#280, en cours)** : les conventions des points 1, 2 et 7 du § B.4 et du § B.6 (fin déterministe au 1er du mois, palier au mois suivant l'anniversaire, revalorisation de janvier, `age_terme` à l'anniversaire) doivent être celles du simulateur. Sinon, le recoupement de `-08` montre un écart de modèle. Le § A.12 ne fixe pas la date d'application d'un palier : c'est un point à porter tout de suite à `coder-approfondi`.

### B.19 Erratum `1.0.1` du § A.4 (questions de `coder` sur #279 ; mesure C)

Texte proposé :

« Le message suit la forme “table <id> (format lx_generation) : <contrainte>, ligne <k>”, **sauf le contrôle 1, qui ne nomme aucune ligne**. Les contraintes sont, mot pour mot :
1. “au moins deux lignes attendues” ;
2. “génération manquante” ;
3. “âge manquant” ;
4. “générations entières consécutives croissantes attendues” ;
5. “au moins deux âges par génération” ;
6. “âge négatif” ;
7. “âges entiers consécutifs croissants attendus (par génération)” ;
8. “lx manquant ou non fini” ;
9. “lx négatif” ;
10. “premier lx de la génération nul ; strictement positif attendu” ;
11. “lx croissant ; non croissant attendu (par génération)”.

La ligne rendue est celle de la première ligne en défaut, `identifiants` compris. Pour le contrôle 5, c'est la ligne unique de la génération. Pour le contrôle 7, c'est la ligne dont l'âge rompt la suite, seconde de la paire. Pour le contrôle 11, c'est la ligne où lx croît. »

### B.20 Questions au visa 0d-2 (recommandation en gras)

| Q | Objet | Options | Recommandation |
|---|---|---|---|
| QB1 | Mois dû et terme | (a) convention de la loi vraie (§ B.4, points 1 et 2) ; (b) terme entier si vivant à sa date ; (c) prorata au jour | **(a)** : recoupement exact avec `flux_esperes_rentes` |
| QB2 | Origine de la survie | (a) `arrete` seule en B4, `derniere_information` en B7 ; (b) les deux en B4 | **(a)** |
| QB3 | Trajectoire d'une rente | (a) service sans point de `donnees` sur `.statut_service()` ; (b) extension d'`etats_a_date()` ; (c) lecture dans `engagement` | **(a)** : une seule implémentation du statut de service |
| QB4 | Revalorisation | (a) `palier_1er_janvier`, segments en cours et résilié, par garantie ; (b) taux unique | **(a)** (D6) |
| QB5 | Paliers | (a) rapport des taux de palier, mois suivant l'anniversaire, indicateur `palier_non_enregistre` ; (b) reconstitution taux × salaire (méthode de B4b) | **(a)** |
| QB6 | Table par sexe | (a) nœud `list(F, M)`, usage `<usage>/F` dans la fiche ; (b) colonne `sexe` dans la fiche | **(a)** : fiche inchangée |
| QB7 | `mortalite_handicape` | (a) toujours exigée, sans absence ; (b) absence admise, arrêt si elle est lue | **(a)** ; contenu admissible en comptes sociaux (142-4) : `regulatory` |
| QB8 | Déclarations des couples R1 à R3 | (a) D06 `H`, D03b `conjoint=F;enfant=F`, D07a et D07c `H` (amende le § A.17) ; (b) le § A.17 tel quel | **(a)** : prudent en comptes sociaux selon le dictionnaire |
| QB9 | Nom de la méthode des arrérages échus | (a) `termes_echus_non_payes` ; (b) autre | **(a)** |
| QB10 | Incertitude de P5 | (a) formule fixée, implémentation en B4c, rien restitué en B4 ; (b) calcul interne en B4 ; (c) champ nouveau | **(a)** |
| QB11 | Témoin | (a) B10 (3) ; (b) B4 | **(a)** |
| QB12 | Hypothèses des deux postes | (a) lues sous `rentes_en_service` ou `tous`, ligne `arrerages_echus` refusée ; (b) par poste | **(a)** : un échéancier |
| QB13 | `age_terme` | (a) sous `conventions$limite_age`, comme `age_limite` ; (b) sous `conventions$age` | **(a)** : une règle, conforme au § A.12 |
| QB14 | Situation d'enfant `NA` qui décide de la prolongation | (a) arrêt `famille_non_determinee` (Kleene) ; (b) prolongation et statut JE | **(a)** |
| QB15 | Q-A4 | voir l'ADR 0014, point 19 (option (a), cinq précisions) | **(a) précisée** |

### B.21 Annotations du rang 4a (2 décembre 2026)

*Annotations de type (a) (précisions sans changement de règle publiée), validées par `actuary` sur les mesures du rang 4a (commits `44ce1df`, `30640a0`, `69f717f`) ; décisions M1062 à M1071 (`docs/feuille-de-route.md`, § 4.9).*

(a) **§ B.4, point 4 : survie avant l'origine.** S(o → t) = 1 pour t ≤ o : le bénéficiaire est tenu pour présent à l'origine. Un terme échu après A dont des mois ont commencé avant A est certain pour ces mois et actualisé de A à sa date. Le cas se présente pour tout terme dont la période contient A sans finir en A, dès que la périodicité dépasse un mois (résultat exact).

(b) **§ B.4, point 4 : survie à l'origine nulle (M1067).** Quand L(o) = 0 (sous `force_constante`, q = 1 à l'âge de l'origine, origine à l'intérieur de l'année d'âge), la survie conditionnelle se calcule par la forme directe depuis l'année de l'origine, prolongement continu de L(t)/L(o) : elle vaut 1 en o et 0 au-delà. Aucun motif d'arrêt ni indicateur. Préconditions de `survie_conditionnelle()`, gardées par une erreur interne : origine dans [première date, dernière date) de la grille, dates dans [origine, dernière date].

(c) **§ B.4, points 4 et 6 : trajectoire (M1068, M1069).** Les points (k, g) de la trajectoire sont ceux des instants de survie postérieurs à l'origine. Sous une fin déterministe, aucune loi n'est lue quand aucun mois dû n'a d'instant p_m − 1 strictement postérieur à o : S_m = 1, aucun motif `hors_domaine`, `hors_axes` ni `horizon_non_borne`, aucun indicateur. Sinon, l'âge le plus haut lu est l'âge au dernier mois dû, toutes tranches confondues, et non à la fin de la dernière tranche.

(d) **§ B.4, point 2 : probabilité d'un terme (M1070).** La moyenne des S_m est exacte parce que les montants mensuels d'un groupe (tranche, période) sont égaux : la périodicité divise 12 et la revalorisation est au 1er janvier. Toute règle future qui fait varier le montant à l'intérieur d'une période apporte une moyenne pondérée ou un découpage de tranche (point de décision de la branche concernée). Côté adaptateur, un montant programmé crée une tranche (critère du rang 4b, M1071).

(e) **§ B.4, point 5 : états payeurs à lois différentes (M1070).** La composition ne porte que sur les lois d'un même état. Une rente dont les états payeurs portent des lois différentes est une erreur interne : aucun cas en B4. La règle sera fixée par la branche qui en aura besoin (pour un changement d'état déterministe à D : S_lois1(o → D) · S_lois2(D → t)).

(f) **§ B.4, point 7 : segment de revalorisation (M1064).** Le segment (taux en cours, puis taux résilié à partir du 1er janvier qui suit la fin du contrat) est résolu dans le noyau à partir de `date_fin_contrat` ; écart de lettre à l'ADR 0014, point 4, annoté sous M1064.

(g) **§ B.17, limite ajoutée.** Sous `force_constante`, une loi avec q = 1 à l'âge de l'origine donne une survie nulle dès l'origine, alors que `uniforme` la fait décroître linéairement jusqu'à l'anniversaire. L'écart entre les deux est une erreur de modèle, mesurable par un plan variante (E2.24).

### B.22 Annotations et amendements du rang 4b (2 décembre 2026)

Rendus par `actuary-approfondi` au rang 4b (#281) ; visa du mainteneur accordé a priori pour la session du 02/12/2026, à valider a posteriori à la session suivante (M1072 à M1082). Ce qui est visé n'est pas réécrit : les valeurs ci-dessous remplacent celles des paragraphes cités.

**(a) Amendements**

- **§ B.14, compléments (M1072).** La base versionnée `construite-rentes-01` (`44384ef`) fait foi : AS4 né le 1970-01-10, AS5 née le 1965-04-04, RE2 ouverte à 6 000 (0,15 × 40 000 à 13 ans, paliers du § A.13). Les compléments du § B.14 avaient été fixés sur une copie de travail antérieure à la base (mesures sur `e737da6`). AS4 et RE2 sont sans effet (mesuré pour AS4 ; règle du § B.3 pour RE2 : montant en vigueur au 2025-01-01). « DC7 » se lit « DC8 » (RC7).
- **§ B.14, RC5.** Naissance du conjoint imputée le 1968-04-04 ; futurs **227 245,2792017463** ; 214 termes futurs, dernier au 2079-06-30 ; échus 1 855,875 inchangés. Résultat exact, par deux chemins (R base sans `provie` ; package) concordants à 1e-10.
- **§ B.14, cellules `rente_conjoint` de R3.** `rentes_en_service` **1 295 950,8115999594** (7 unités) ; `arrerages_echus` 19 505,625 (6) ; total **1 315 456,4365999594**, `nombre_dossiers` 7. Variante D06 `S` et D07a `S` : 1 482 168,7971118628 et 11 127,675.
- **§ B.9, effet de D03a.** RC5 vaut 227 245,2792017463 sous un écart d'âge de `+3`, 206 481,4208931228 sous `0` et 186 176,8968611809 sous `−3`.
- **§ B.15.** `rente_conjoint` : R3 1 315 456,4365999594 ; R1 9 945 417,3483968657 ; R2 9 120 019,8852128498 (mesurés au rang 4b, comptes sociaux). `rente_education` de R3 : attendu inchangé (870 317,8966986451), à remesurer au rang 5a.
- **§ B.2 (M1078).** `ecart_age_conjoint` est exigé pour tout poste `vap_rente` dès qu'une hypothèse D03a `regle` s'applique au poste (une hypothèse ne porte pas de garantie). Au § B.14, le poste d'éducation de R3 porte `ecart_age_conjoint = 3L`, sans effet pour un enfant.
- **§ B.9, D03f `conserver` (M1079).** `fin_payee` est non déterminée dès qu'un paiement retenu de la rente n'a pas de `fin_periode` : le poste s'arrête (`parametre_non_determine`).

**(b) Annotations**

- **§ B.1 (M1077, M1080).** Lectures des deux postes complétées de `contrats.nature_contrat`, `famille.id_assure_membre` et `famille.id_sinistre`. Colonne d'absence de `usages_tables.csv` : `absence_admise`. Axes de `remariage` : `age;anciennete`.
- **§ B.3 (M1079, M1080).** Un événement exclu d'une rente donne `parametre_non_determine`. `taux_rente` est lu pour toute rente.
- **§ B.8 (M1080).** Le détail de l'indicateur `A132_1` commence par `id_contrat=<contrat>;id_garantie_souscrite=<version>`.
- **§ B.12 (M1076).** `etat` est la classe de `.statut_service()`. Une unité à 0 sous D07a ou D07c `H` garde la classe de la base (`service`) ; l'extinction supposée se lit dans `hypotheses_defaut`.
- **§ A.17 et § A.19, couples R1 et R2 (M1073 à M1075).** Plan du § B.14 ; D07b en signalement dans les deux référentiels (11 rentes d'éducation de `-08`, induites par D07c, § A.25) ; exclusion D12 de V2 pour R2. Les lignes `solvabilite_2` de R3 sont celles de `-08` (D03b `conjoint=oppose_assure`, D03h 0,0125, D06, D07a et D07c en signalement).
- **§ B.11 et § A.16, recoupement (M1082).** Le recoupement n'est pas exact : le noyau évalue S(A → p_m − 1), anniversaires lus en fin de journée ; la vérité du simulateur évalue l(p_m)/l(A + 1). Décalage d'un jour sur l'âge, mesuré sur R1 sous un plan égal à la loi vraie : de +1,7e-6 à +1,4e-4 par dossier, +522,86 sur environ 7,66 M€ (constat de mesure ; erreur de modèle de convention). Le « biais nul » annoncé est faux en l'état ; décision hors du rang 4b (issue dédiée).

### B.23 Amendements et annotations du rang 5a (3 décembre 2026)

Rendus par `actuary-approfondi` au rang 5a (#282), après l'audit léger, la reprise de `coder-approfondi` et sa validation ; décisions du mainteneur du 03/12/2026 : **Q1 (a)** (premier mois non payé borné par la fenêtre d'historique), **M2 (a)** (situation manquante lue `autre`, remplace QB14 (a)) et **visa des provisions totales `rente_education`** de R1 à R3 (M1085 ; numéros M consignés par `architect`, à partir de M1086). Ce qui est visé n'est pas réécrit : les règles ci-dessous remplacent celles des paragraphes cités.

**(a) Amendements**

- **§ B.3, premier mois non payé (Q1 (a), les deux garanties).** Sans paiement visible, le premier mois non payé est le premier mois de premier jour p_m ≥ max(`date_ouverture`, `extraction.debut_historique`) : les prestations ne sont extraites que dans la fenêtre (dictionnaire, § 1.9, point 4), et l'absence d'un paiement antérieur à `debut_historique` n'établit pas un impayé. Un début inconnu arrête la rente (`parametre_non_determine`) ; branche défensive, la colonne obligatoire étant refusée en amont. Rien ne change quand un paiement est visible. Effets mesurés : nul sur `rente_conjoint` (R1 à R3, `identical()`) ; R2, `arrerages_echus` de `rente_education` 4 862,3584125 au lieu de 149 996,2168916667 (six rentes ouvertes entre 1996 et 2010 sans paiement visible, dont la fin vraie est antérieure à 2016 : DR0024, DR0028, DR0030, DR0038, DR0046, DR0087).
- **§ B.3, paramètres.** `taux_rente` est à paliers si le dictionnaire donne au paramètre la dimension `age_min` pour la garantie (`parametres.csv`, à défaut `toutes`), sans nom de garantie dans le code ; des paliers sur un paramètre sans cette dimension restent ambigus et arrêtent. Un palier d'`age_max` ou de valeur inconnu arrête. `age_limite` est lu sauf pour un enfant en état handicapé ; `age_limite_etudes` n'est lu que pour un enfant en études : absent, pas de poursuite d'études (comme D07c) ; ambigu ou exclu, arrêt. `prolongation_handicap` inconnue n'arrête que pour la situation `handicape`.
- **§ B.6, tranches (M2 (a)).** L'état de fin de charge vient d'`etat_fin_charge()` du module `donnees`, seule règle, partagée avec D07c et D14. La puce « situation NA → `famille_non_determinee` » est remplacée par : « situation manquante lue `autre` (ligne D07c du dictionnaire) : charge jusqu'à `age_limite`, ni études ni handicap ». Une situation refusée reste arrêtée par le bilan (`hors_domaine`, `chaine_vide`).
- **§ B.6, âge inconnu.** Mesuré : R1 est arrêté (`famille_non_determinee` ; DR0010, rente RR0012, enfant MR0008 apprenti sans date de naissance, D03a), jusqu'à #100. R2 ne l'est pas : RR0012, ouverte le 2025-04-01 et saisie le 2025-06-30, est hors de la vue au 2024-12-31.
- **§ B.6, paliers.** Taux nul au palier de d_ev : un mois de ce palier prend m_ev (rapport 1) ; un mois d'un autre palier est traité comme un âge sans palier. Un âge sans palier à d_ev, ou un palier ambigu, arrête (`parametre_non_determine`). Les tranches sont coupées aux anniversaires `age_min` et `age_max` + 1 (coupe équivalente au premier jour du mois suivant par la règle du mois dû), et en F1. Âge sans palier : arrêt avant le noyau si la tranche contient un mois de probabilité 1 (p_m ≤ A, § B.21 (a), quelle que soit la date du terme qui le contient) ou si son état n'a aucune loi déclarée ; sinon flux nul, puis contrôle après le noyau : un mois de probabilité positive arrête, sauf si le noyau arrête déjà la rente (son motif est gardé) ; les lignes nulles sont retirées.
- **§ B.10, arrêts.** Décidé avant le noyau, l'arrêt d'une tranche à montant non déterminé est un arrêt de l'adaptateur (rang 4) : il précède les motifs du noyau de la même rente et les refus nés à la lecture (rang 5). Décidé après le noyau, il ne vaut que pour les rentes que le noyau n'arrête pas.
- **§ B.15, `rente_education` (visa du mainteneur, 03/12/2026).** R1 : arrêté `famille_non_determinee` (DR0010) jusqu'à #100. R2 : **246 934,8291844829** (`rentes_en_service` 242 072,4707719829 ; `arrerages_echus` 4 862,3584125), 13 dossiers, `jugement_expert`. R3 : **870 317,8966986451** (863 954,8966986451 + 6 363), 2 dossiers, `jugement_expert`, égal au § B.14. R2 et R3 : résultats exacts sous le plan, par deux chemins (package ; R base sans `provie`) concordants à 10 décimales.

**(b) Annotations**

- **§ B.1.** Lectures des postes de rente complétées d'`extraction.debut_historique` (68 lignes par poste).
- **§ B.2.** `poursuite_etudes` (liste fermée `certaine`) est admis pour tout poste `vap_rente` et exigé quand le flux `rente_periodique` de la garantie lit `age_limite_etudes` ; l'exigence est tirée du catalogue.
- **§ B.8.** Indicateur `palier_non_enregistre` : `valeur_regle` = τ(d_ev), `valeur_retenue` = τ(A), `depassement` = TRUE (signal), `detail` = `id_dossier=…;id_rente=…;palier_evenement=a-b;palier_arrete=a-b` ; lignes triées par (dossier, rente), après les lignes hors axes. `id_rente` dans `detail` déroge à M1022, comme l'exige le § B.6.
- **§ B.9, D03b.** Le sexe n'est lu que si une loi d'un état payeur des tranches de la rente est déclarée par sexe.
- **§ B.17, limites ajoutées.** (i) Q1 (a) : un arrérage réellement impayé avant `debut_historique` n'est pas détecté. (ii) M2 (a) : une situation manquante donne un service jusqu'à `age_limite`, point non prudent en comptes sociaux pour un enfant en études non renseigné ; sur la variante de R3 « ME2 sans situation », DE1 vaut 85 486,3183284045 au lieu de 153 526,5377568868 (−68 040,2194284823) ; aucune situation manquante dans `v1-modeste-08` (87 lignes de famille des rentes d'éducation). (iii) Le mois p_m = A + 1, de probabilité 1, n'est contrôlé qu'après le noyau. (iv) `mortalite_handicape` n'est exercée que par R3 (RE4) : aucun bénéficiaire handicapé dans `v1-modeste-08`. (v) L'arrêt sur `age_limite_etudes` ambigu ou exclu survient même quand F1 et F2 tombent avant le début de la tranche.
- **§ B.20, QB14.** Remplacée par M2 (a) du mainteneur (03/12/2026) : situation manquante lue `autre`, aucun arrêt de ce chef. La prémisse de QB14 (« comme D07c, `non_defini` ») était inexacte : le `non_defini` de D07c vise un paramètre absent ou ambigu, jamais une situation manquante.

### B.24 Annotation de la revue finale (3 décembre 2026)

Rendue par `actuary` sur la question Q1 de la revue finale complète d'`audit` (constat C1) ; **option (a) visée par le mainteneur le 03/12/2026** (numéro M consigné par `architect`, à partir de M1091). Aucune provision totale ni aucun verdict ne change.

- **§ B.9, D03a `regle` (borne).** Une naissance imputée postérieure à la date de survenance du sinistre de la rente est tenue pour inconnue, comme une date rejetée par D02a (dictionnaire, § 9) : arrêt `famille_non_determinee` de la rente (plus petit dossier au poste, § B.10). La comparaison est stricte : une naissance imputée égale à la survenance est admise. Le cas d'une naissance imputée postérieure à l'arrêté, qui faisait sortir une erreur R brute, est couvert d'office (arrêté ≥ survenance). Aucun couple de référence touché : les naissances imputées sont antérieures à la survenance (R3, RC5 ; `v1-modeste-08`, AT033 et AT050, écart de 3 ans).
- **§ B.9, D03a `regle` (survenance inconnue ; sinistre de référence).** La survenance comparée est celle du sinistre du dossier de la rente (`dossiers.id_sinistre`). Si elle est inconnue dans la vue (date rejetée par D02a sous `H`), la comparaison ne peut pas conclure et la naissance imputée est tenue pour inconnue : arrêt `famille_non_determinee`. L'arrêt de la rente s'étend à `arrerages_echus`, comme pour une naissance d'assuré inconnue (§ B.10). Une divergence entre `famille.id_sinistre` et le sinistre du dossier relève d'un contrôle de liaison qui n'existe pas encore. Aucun couple de référence touché (validation d'`actuary`, 03/12/2026).
- **§ B.9, naissance d'un bénéficiaire postérieure à l'arrêté (constat M1 de l'audit).** Une naissance postérieure à l'arrêté, enregistrée ou imputée, conjoint ou enfant, arrête la rente : `famille_non_determinee`, plus petit dossier au poste (§ B.10), `arrerages_echus` compris. Ce cas est admis par le domaine (`≤ extraction`) et, pour un enfant, par D02a. Une telle rente ne peut pas être en service à l'arrêté ; le traitement de l'enfant posthume reste à spécifier (#299). Pour un conjoint, le contrôle est redondant sous D02a `exclure` ou `H` (borne de la survenance) ; sous l'action `conserver`, il est le seul garde-fou (mesure de l'audit léger). Il remplace une valorisation silencieuse (3a481f3) ; la défense de `.controler_entrees_rente()` ne garde que les cas impossibles. Aucun couple de référence touché (validation d'`actuary`, 03/12/2026).
- **§ B.10, ordre des motifs dans une rente (audit de la reprise).** Le motif est celui du premier contrôle de l'adaptateur, puis du noyau, qui échoue ; `parametre_non_determine` et `famille_non_determinee` alternent dans cet ordre (D10f vient après D03f, le début et D07a), et l'énumération `parametre_non_determine`, `famille_non_determinee`, `hors_domaine`, `hors_axes`, `horizon_non_borne` n'est pas une priorité. Le bénéficiaire (ligne absente ou exclue, naissance inconnue, imputée après la survenance ou postérieure à l'arrêté) est contrôlé avant la fin payée (D03f), le début et le palier d'âge de `taux_rente` au mois, qui lit sa naissance. Une rente qui cumule ces défauts publie donc `famille_non_determinee`. Aucun résultat ne change (validation d'`actuary`, 04/12/2026).

### B.25 Errata de la branche B4r (rang 0, 4 décembre 2026)

Rédigés par `actuary-approfondi` à la consultation 0b de la branche `claude/reliquats-rentes` (PR #307 ; mesures sur `e30eb4e`, R 4.3.3, `provie` installé depuis la source) et versés par la session au rang 0. **Visa 0d du mainteneur du 04/12/2026** : Q-181 (b), noyau seul, avec les quatre provisions totales ci-dessous ; forme `age` de `remariage` (amende M1080) ; `decompte_jours = exact_365` pour le test du recoupement. Numéros M à partir de M1108, consignés par `architect`.

- **§ B.11, § A.16 et § B.4, point 4 : recoupement (erratum, Q-181 (b) ; remplace l'annotation M1082 du § B.22 (b) et du § B.23).** Le noyau lit l'atteinte de l'âge k au début du jour d'anniversaire D_k, soit, sous `instant_date = fin_journee`, à la fin de la journée D_k − 1 : la grille de survie du § B.4, point 4, est (D_k − 1)_{k0 ≤ k ≤ k_end + 1}. C'est la lecture que le noyau applique déjà aux fins déterministes et aux paliers (un mois est dû si p_m < D, § B.4, point 1), et celle du simulateur (anniversaires lus au début du jour). L'instant du mois reste la fin de la journée p_m − 1 et l'origine la fin de la journée A. La fonction de survie partagée avec P3 (`survie_effet()`, `.pas_fraction()`) n'est pas modifiée ; P3 garde sa grille des anniversaires d'effet (spécification de B2, § 2.6). La précision vaut pour les seuls anniversaires d'âge et ne change pas la convention `instant_date`.
  - *Recoupement.* Sous un plan égal à la loi vraie, `decompte_jours = exact_365` compris, la probabilité de chaque terme du noyau égale celle de `flux_esperes_rentes` de `v1-modeste-08` à l'arrondi près : écart maximal mesuré de 2,2e-16 sur 12 rentes de conjoint collectives (viagères, sans condition de remariage, hors naissance un 29 février). *Statut* : résultat exact. Sous `exact_exact`, la fraction s n'est pas un rapport de jours quand l'année d'âge coupe le 31 décembre d'une année bissextile ; il reste un écart de 2,8e-5 au plus en probabilité (+0,17 sur 4,11 M€ nominaux), qui relève de la convention de décompte déclarée. Le « biais nul » du § B.11 se lit donc : biais nul, sans erreur de simulation, quand le plan égale la loi vraie, convention de décompte comprise. Le test du recoupement déclare `decompte_jours = exact_365` et vérifie l'égalité à l'arrondi près.
  - *Effet* (comptes sociaux, visa du mainteneur du 04/12/2026) : R1 `rente_conjoint` −757,687598779798 ; R2 `rente_conjoint` −702,50235022977 ; R3 `rente_conjoint` −95,5288475111593 et `rente_education` −24,6182200459298. `rente_education` de R2 est inchangée ; celle de R1 reste arrêtée (#100). Les dix couples du décès sont inchangés (`identical()`). Les valeurs du § B.15 et du § B.22 (a) sont remplacées par les références régénérées au rang de #291.
  - *Détail pour le rang* : un mois qui commence le jour D_{kb+1} (fin de l'horizon) a une survie nulle ; une ligne de probabilité 0 peut apparaître dans l'échéancier, sans effet sur les montants. Garder ou retirer cette ligne se décide au rang.
- **§ B.12, `echeanciers` (erratum, Q-182 (a), M1105).** Colonnes, dans cet ordre : `cle`, `garantie`, `referentiel`, `poste`, `date`, `etat`, `type_flux`, `flux`, `probabilite`, `actualisation`, `valeur_actuelle`. `garantie` est le code de la garantie du poste qui produit la ligne ; elle n'est jamais déduite de `cle`, qui est un contrat pour P3. Tri : (référentiel, garantie, poste, clé, date, type de flux), radix, stable : à clé égale (deux tranches d'une rente à la même date, § B.4, point 10), l'ordre de production est gardé. Les montants sont inchangés ligne à ligne, à (garantie, référentiel, poste, clé, date, type de flux, rang d'apparition) : 58 lignes de R3 ont une clé complète en double. Couples touchés : C1 à C4 (colonne ajoutée, ordre inchangé) et R3 (colonne ajoutée, ordre changé) ; les huit autres couples ne restituent pas d'échéancier. Aucune provision totale ni aucun verdict ne change ; validation d'`actuary`.
- **Formes admises de la colonne `axes` de `usages_tables.csv` (Q-180 (a), M1103 ; #294).** Grammaire : formes séparées par `|`, axes d'une forme séparés par `;` ; chaque axe dans `.AXES_TABLE`, sans doublon, dans l'ordre de `.AXES_TABLE` ; au moins une forme, formes distinctes ; admission par égalité d'ensembles avec les axes de la table ; pour une loi déclarée par sexe, chaque table est contrôlée ; le refus `plan_invalide` nomme l'usage, l'identifiant, les axes et les formes admises. Valeurs : `deces` × `mortalite_tarif` : `age` (P3 ne lit pas la génération) ; `rente_conjoint` × `mortalite_conjoint_cs` : `age|age;generation` (la valeur `generation` refuserait R1 à R3) ; `rente_conjoint` × `remariage` : `age` (*jugement d'expert* ; forme lisible par le noyau, l'usage restant inaccessible tant que M1024 tient ; B5 ajoutera `age;anciennete` avec son lecteur ; amende l'annotation M1080 du § B.22 (b)) ; `rente_education` × `mortalite_handicape` : `age|age;generation` (la valeur `age` refuserait R1 à R3). La colonne `axes` de `transitions.csv` reste descriptive (ADR 0014, annotation du rang 0).

### B.26 Annotations de fin de branche B4r (5 décembre 2026)

Rédigées par `actuary` à la validation de fin de branche (règle 9 ; PR #307), sur `96b1085` (#291), `d100459` (#288) et `2674aa7` (#292), et versées par la session. Ce sont des annotations de type (a) : précisions et remplacements de valeurs, sans changement de règle publiée ni de provision totale. Les provisions totales restent celles que le mainteneur a visées le 04/12/2026 (§ B.25). Ce qui est visé n'est pas réécrit : les valeurs ci-dessous remplacent celles des paragraphes cités.

**(a) § B.13 : valeurs du noyau sur la grille des veilles (Q1 de la validation de #291).** Hypothèses communes du § B.13. Valeurs remplacées :

| Cas | Valeur | Contrôles de lignes |
|---|---|---|
| N1 | **588 600 / 365** (1612,6027397260) | deux termes de 12 mois : 2026-12-31, probabilité 331,7 / 365 (moyenne de 1 − 0,2 s) ; 2027-12-31, 158,8 / 365 (moyenne de 0,8 (1 − s)) ; s = d / 365, d = 0, 31, …, 334 jours de A ; janvier 2028 (p_m = D_73, survie nulle, q72 = 1) non dû : le terme du 2028-12-31 disparaît |
| N2 | **398 040 / 365** (1090,5205479452) | un terme |
| N4 | **1555,0812114843** = 1 200 × (moyenne de (1 − 0,2 s)(1 − 0,05 s) + moyenne de 0,76 (1 − s)(1 − 0,05 s)) | 2026-12-31 : probabilité 0,8888675048476887 |
| N5 | **594,3091859298** = 100 × Σ (1 − q74 d / 365) / (1 − q74 × 185 / 365), q74 = 1 − 86 978 / 91 077, d = 185, 216, 244, 275, 305, 336 (pas du 2025-06-29 au 2026-06-29) | probabilités 1 ; 0,9960883539650404 ; … ; 0,9809464983458412 |

N3, N5b, N5c et N6 sont inchangés. Cas des tests des rangs 4a et 4b, jusqu'ici absents de la spécification, sur la même grille :
- **S1** (née le 1953-06-30, q72 = 1, mensuelle, jusqu'au 73e anniversaire) : sous `uniforme`, **62 900 / 180** (349,4444444444), S = (365 − d) / 180 aux instants d = 185, …, 336 jours du 2025-06-29 ; sous `force_constante` (L(o) = 0), **100**, probabilités 1, 0, 0, 0, 0, 0, inchangé, sous une loi comme sous deux.
- **Trou** (née le 1953-03-15, table `nb_fictive_b4`, q72 = 0,125 ; tranche du 2026-01-01 au 2026-03-01, puis tranche sans mois dû) : `uniforme` 100 + 100 (1 − 0,125 × 323/365) / (1 − 0,125 × 292/365) = **198,82039573820396** ; `force_constante` 100 + 100 × 0,875^(31/365) = **198,87230445834018** (inchangé : seul l'écart des instants compte) ; résultat `identical()` avec et sans la tranche vide.
- **Troncature avant l'origine** (trimestrielle d'octobre 2025 à juin 2026, `age_fictive_b4_1`, L(d) = 1 − 0,1 d / 365 depuis le 2024-12-31) : A = 2025-11-15, probabilités (2 + L(334)/L(319)) / 3 = 0,9984989492644852 ; 0,9 (3 − 0,2 × 90/365) / (3 L(319)) = 0,9699789852897028 ; 0,9 (3 − 0,2 × 361/365) / (3 L(319)) = 0,9211648153707596 ; A = 2025-11-30, terme du 2025-12-31 futur, probabilité exactement 1.
- **M1071 (b)** (née le 1953-02-01, `nb_fictive_b4`, tranche du 2026-01-01 au 2026-02-02, `refus`) : `uniforme` 100 + 100 × 0,875 / (1 − 0,125 × 334/365) = **198,80123743232792** (198,80170081175106 sur la grille des D_k) ; `force_constante` **198,87230445834018** ; sans arrêt ; l'instant de février est la dernière date de la grille.

*Statut* : résultats exacts (formes fermées en arithmétique double, écrites en R de base sans le package dans `tests/unitaires/engagement.R`), recalculés par un chemin indépendant à la validation de fin de branche (égalité sur les 10 à 16 décimales imprimées) ; tolérance relative 1e-10 (§ B.13). La valeur de N1 sur la grille des D_k (1615,4252370349) reste dans le test comme mutant tué.

**(b) § B.11 et § B.25 : recoupement (Q2).** Sur les 12 rentes de conjoint de `v1-modeste-08` du test (viagères, sans remariage ni handicap, hors naissance un 29 février ; `decompte_jours = exact_365`), la comparaison se fait en deux parties. Sur les 2 559 termes complets, la probabilité de chaque terme du noyau égale celle de `flux_esperes_rentes` à 1e-14 près (écart mesuré 4,4e-16 ; il se lit au lieu des 2,2e-16 du § B.25). Les 5 derniers termes, coupés par l'horizon (D_111), comptent moins de mois dus que la période calendaire : le noyau moyenne la survie sur les mois dus, le simulateur sur les mois de la période. Pour eux, le recoupement porte sur la somme des survies mensuelles du terme (probabilité × nombre de mois), égale à 1e-14 près (écart 1,8e-15), et non sur la probabilité. Chaque période du simulateur a un terme du noyau à sa date, et réciproquement. *Statut* : résultat exact sous un plan égal à la loi vraie.

**(c) § B.14 : statut des valeurs (Q4).** Les valeurs du § B.14 calculées sous une loi (futurs de RC1 à RC7, cellules `rente_conjoint` de R3, RE4 et cellules `rente_education` de R3), ainsi que la valeur de RC5 de l'amendement du § B.22 (a), ne sont plus des résultats exacts par deux chemins. Ce sont des valeurs de non-régression mesurées par le noyau au rang de #291 (`96b1085`) ; la justesse de la grille est établie par (a) et (b). Les valeurs en service certain (RE1, RE2, termes échus) sont inchangées et gardent leur statut. Valeurs : `tests/unitaires/base_construite_rentes.R`, section « base construite construite-rentes-01 ».

**(d) § B.14, § B.15 et § B.22 (a) : valeurs remplacées.** Les valeurs de ces paragraphes, et les variantes de R3 qui en dépendent, sont remplacées par les références de non-régression régénérées par la CI au rang de #291 (commit `tests:` `cc79a23`). Effets visés sur les provisions totales : § B.25, *Effet*. Rien n'est recopié ici.

**(e) § B.4, point 6, et § B.25 : détail du rang, tranché.** Le mois qui commence le jour D_{kb+1} n'est pas dû : l'horizon est D_{kb+1} − 1, et un mois est dû si p_m < D_{kb+1}, comme sous une fin déterministe (§ B.4, point 1). Sa ligne, de probabilité 0, est retirée de l'échéancier (`96b1085`). Effets : dans R3, le terme de DC4 du 2083-12-31 passe de 3 à 2 mois, et sa valeur actuelle ne change que par l'effet de grille, le retrait étant sans effet sur le produit ; au recoupement, RR0008 et RR0019 n'ont plus de ligne sans période. *Portée* : seule cette ligne disparaît. Sous `force_constante`, une loi avec q = 1 à l'âge k_b donne une survie nulle dès l'intérieur de l'année d'âge, puisque (1 − q)^s = 0 pour s > 0. Les mois dus dont l'instant p_m − 1 suit D_{kb} − 1 gardent donc une ligne de probabilité 0 (§ B.21 (b), S1). Mesure de fin de branche : N1 en mensuel donne, sous `force_constante`, 24 lignes dont 11 de probabilité 0, et aucune sous `uniforme`. Ces lignes sont sans effet sur les montants.

**(f) § B.4, point 6 : cas limite de la fin de table (jugement d'expert).** Sous une loi bornée à k_b (q_{kb} = 1), si l'arrêté est la veille D_{kb+1} − 1 du premier âge de survie nulle de la table, le bénéficiaire, tenu pour présent à l'origine, a L(o) = 0 sous les deux répartitions et aucun mois futur dû : futurs 0, aucune ligne, ni arrêt ni indicateur, statut `exact` (mesure de fin de branche : née le 1955-01-01, `age_fictive_b4_1`, A = 2027-12-31). *Motif* : la table déclarée fixe la survie nulle à cet instant, et la lecture comme fin déterministe est celle des points 1 et 6, sans règle propre pour un cas d'un jour. *Alternatives écartées* : (i) un arrêt `hors_domaine` ou un indicateur, comme pour un âge que la table ne couvre pas, qui crée un motif pour ce seul cas ; (ii) prolonger la survie au-delà de la table, ce qui lirait des âges hors des axes. *Effet* : la rente vaut 0, au lieu d'un arrêt du poste sous (i). Aucun bénéficiaire des couples R1 à R3 n'atteint cet âge (110 ans révolus sous leurs tables, q_110 = 1) : effet sur les références *non mesuré*, attendu nul. *Limite* : sous une table d'expérience tronquée avant les âges du portefeuille, un bénéficiaire vivant à l'âge terminal n'est pas provisionné, sans signal ; c'est un point non prudent en comptes sociaux, et l'utilisateur doit déclarer une table qui couvre les âges de son portefeuille. Sous `force_constante`, L(o) = 0 dès que l'origine est à l'intérieur de l'année d'âge k_b (§ B.21 (b) et (g)).

**(g) Constats de la validation, sans effet sur les résultats.** La documentation de fond (« aucune ligne de probabilité nulle ») et le commentaire de `R/engagement.R:589-592` se corrigent selon (e). Le témoin rétrospectif de P3 n'est pas fini quand la survie à l'arrêté depuis l'effet est nulle (#288) : infini, ou indéterminé si la valeur accumulée est nulle ; il n'est jamais restitué (issue #310). La limite de la lecture du cas (ii) de D07 (a) pour une rente d'invalidité est déclarée dans la spécification `donnees` (erratum `1.9.8`, § 8.1 ; issue #311).

### B.27 Erratum de la branche B4b (#100, 6 décembre 2026)

D'après l'avis de l'agent actuary (IA) sur les questions de coder au rang 2 de B4b (PR #314 ; spécification de B4b, § 2.1, mélange exact sous `loi_age_enfant`).

- **§ B.8 et annotation (b) du § B.23, `palier_non_enregistre` sous le mélange.** Une rente d'éducation dont l'enfant n'a pas de naissance, sous D03a `regle`, est valorisée âge par âge du support de `loi_age_enfant` censuré. L'indicateur est alors produit par âge imputé concerné : `detail` = `id_dossier=…;id_rente=…;palier_evenement=a-b;palier_arrete=a-b;age_impute=<a>` ; la clé (dossier, rente) n'est plus unique ; tri par (dossier, rente, âge imputé croissant). Le palier dépend de l'âge de l'enfant : une ligne unique perdrait l'information. Aucun couple de référence n'en produit (R1 : aucune ligne).
- **§ B.9, D03a `regle` (enfant).** L'arrêt `famille_non_determinee` d'un enfant sans naissance est remplacé par le mélange (spécification de B4b, § 2.1) ; les arrêts « ligne exclue », « D03a sans `H` » et « naissance de l'assuré inconnue » restent. Le code D03a entre aussi dans les codes des échus de la rente d'éducation (la naissance imputée fixe la fin de charge).

## Historique

| Version | Date | Objet |
|---|---|---|
| `1.0.0` | 01/12/2026 | Partie A (#107, #279, #280), consultation 0b-1 d'`actuary-approfondi` (mesures sur `32beccf`) ; visa 0d-1 du mainteneur du 01/12/2026, option recommandée de chacune des questions QA1 à QA16 (numéros M à partir de M1025, consignés par `architect`) ; QA9 (a) amende M1014 ; versée par la session au rang 0, avec l'erratum `1.0.33` de la spécification de B2. |
| `1.1.0` | 02/12/2026 | Partie B (#281, #282), consultation 0b-2 d'`actuary-approfondi` (mesures sur `e737da6`) ; visa 0d-2 du mainteneur du 02/12/2026, option (a) de QB1 à QB14, Q-A4 (a) précisée (QB15) ; erratum `1.0.1` du § A.4 (§ B.19) ; § A.25 : annotations du rang 3 (validées par `actuary`) et amendements des § A.16, A.17 et A.21 (acceptés par le mainteneur le 02/12/2026). |
| `1.1.1` | 02/12/2026 | § B.21 : annotations du rang 4a (validées par `actuary` ; M1062 à M1071). |
| `1.1.2` | 02/12/2026 | § B.22 : amendements et annotations du rang 4b (`actuary-approfondi` ; visa du mainteneur accordé a priori, à valider a posteriori ; M1072 à M1082). |
| `1.1.3` | 03/12/2026 | § B.23 : amendements et annotations du rang 5a (#282 ; Q1 (a) et M2 (a) du mainteneur ; validation d'`actuary-approfondi` ; provisions totales `rente_education` sous visa du mainteneur, M1085). |
| `1.1.4` | 03/12/2026 | § A.6 : annotation (a) de fin de branche (génération dont le premier âge est celui de l'axe : point sous cet âge hors des axes ; validée par `actuary-approfondi`) ; en-tête de version corrigé (il portait encore `1.1.2`). |
| `1.1.5` | 03/12/2026 | § B.24 : annotation de la revue finale (borne de l'imputation D03a `regle` ; option (a) d'`actuary` visée par le mainteneur ; aucun résultat changé). |
| `1.1.6` | 04/12/2026 | § B.24 : annotations de la survenance inconnue et du sinistre de référence (extension de l'option (a)), de la naissance d'un bénéficiaire postérieure à l'arrêté (constat M1 de l'audit) et de l'ordre des motifs dans une rente (§ B.10) ; validées par `actuary` ; aucune provision totale changée. |
| `1.2.0` | 04/12/2026 | § B.25 : errata de la branche B4r (rang 0) : recoupement de #291 (§ B.11, § A.16, § B.4, point 4 ; Q-181 (b), quatre provisions totales visées par le mainteneur), colonne `garantie` des échéanciers (§ B.12, Q-182 (a)), formes admises de la colonne `axes` (Q-180 (a), `remariage` à `age`) ; consultation 0b d'`actuary-approfondi` ; visa 0d du mainteneur du 04/12/2026. |
| `1.2.1` | 05/12/2026 | § B.26 : annotations de fin de branche B4r (validation d'`actuary`, règle 9) : valeurs du § B.13 et des cas S1, trou, troncature et M1071 (b) sur la grille des veilles ; recoupement sur termes complets et sur termes coupés par la somme des survies ; statut de non-régression des valeurs du § B.14 sous une loi ; § B.14, § B.15 et § B.22 (a) renvoyés aux références régénérées ; détail du rang tranché (ligne du mois D_{kb+1} retirée, portée sous `force_constante`) ; cas limite de la fin de table en jugement d'expert. Aucune provision totale changée (document). |
| `1.2.2` | 06/12/2026 | § B.27 : erratum de la branche B4b (#100) : `palier_non_enregistre` sous le mélange de `loi_age_enfant` (§ B.8), mélange en lieu de l'arrêt de l'enfant sans naissance (§ B.9) ; avis de l'agent actuary (IA). |
