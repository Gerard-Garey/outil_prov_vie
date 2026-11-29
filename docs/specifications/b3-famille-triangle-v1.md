# Spécification de la branche B3 — socle de la famille `triangle` (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 29 novembre 2026 (étape 0b-1 de la branche `claude/triangles-tardifs`, PR #245, mesures sur le code de `ca75bcd`, identique à `7e661c8`).*
>
> *Statut de la partie A : **visée par le mainteneur le 29/11/2026 (visa 0d-1, M881 à M889)**, option (a) aux neuf points Q-T1 à Q-T9 ; versée par la session au rang 0 (M878), avant le code de #246. Issue de Q-T6 (a) créée : #249. Parties suivantes (0b-2 : #247 ; 0b-3 : #248) à venir.*
>
> *Version `1.0.0`.*

## A. Reconstitution du triangle des nombres (#246 ; M874, M875, M878 ; contraintes F1 à F6)

### A.0 Objet et sources

La fonction de reconstitution du module `triangle` est sans point et non exportée. Ses entrées : la vue à l'arrêté (`vue_a_date()`), une garantie, une grandeur, une période (`an`, `trimestre`, `mois`) et une maille de calcul (`ensemble` ou une segmentation déclarée).

Elle rend les objets `triangle_reconstitue` (ADR 0010, point 8), sans `methodes`, ainsi que les causes de non-détermination. Un triangle se définit une fois, par le quintuplet (garantie, grandeur, période, maille, arrêté) (F2). En v1, la garantie admise est `deces` et la grandeur admise est `nombres` ; toute autre valeur est une erreur interne (la validation du plan relève de B3b).

Sources lues :
- E2.4, E2.6, E2.12 ;
- dictionnaire `1.6` : § 1.9, § 1.10, § 3 (T9, T10), § 6, § 8 (ligne « Capital décès : tardifs »), § 9 et annexe B ;
- recensement visé (M131) : § 3.4 et § 4, point 3 ;
- `CONTEXT.md` : « Année de survenance », « Année de développement », « Tardifs », « Vue à une date » ;
- services de `R/donnees.R` et simulateur (`R/simulation.R`).

Aucune publication n'a été consultée pour ce point : les choix ci-dessous sont des conventions, marquées « jugement d'expert ». Leurs propriétés exactes sont démontrées à partir du dictionnaire et mesurées.

### A.1 Unité comptée (Q-T1 (a), M881)

**Règle.** L'unité est un dossier de la garantie `deces` (`garanties_souscrites.code_garantie = "deces"`), dont le sinistre est de nature `deces` ou `iad`. Le dossier doit être retenu dans la vue à l'arrêté, non exclu pour la famille `triangle` (cascade comprise), et sa garantie souscrite ne doit pas avoir une couverture exclue pour cette famille.

**Statut.**
- **IAD comprise** : décision antérieure (recensement visé, § 4, point 3 : « dans le triangle de P4 »).
- **Dossier plutôt que sinistre** : jugement d'expert, pour trois motifs :
  1. La population des dossiers `deces` retenus est celle du poste P1, `sinistres_declares_non_regles`, dont l'unité est `dossiers`. Un décès saisi dont le dossier n'est pas encore ouvert n'est valorisé par aucun poste si l'on compte des sinistres. Il devient un développement futur, donc un tardif, si l'on compte des dossiers.
  2. Le coût moyen recommandé, `cout_moyen_capital`, est un « capital moyen des dossiers déclarés » (recensement, § 3.4). Le produit nombre × coût moyen exige la même unité.
  3. Un dossier a un seul contrat, donc un seul segment de maille (`segments_vue()`, unités `dossiers`). Un sinistre couvert par deux contrats en aurait deux.
- **Alternative écartée** : le sinistre `deces`/`iad`, avec ou sans condition de dossier.
- **Effet chiffré sur les dix couples** : nul (*mesuré*). Chaque décès visible a exactement un dossier `deces` : 4 (J1 à J4), 5 (C1 à C4), 30 (V1), 25 (V2) sinistres pour autant de dossiers.

### A.2 Périodes, période 0 et axe de développement (Q-T2 (a), M882)

**Périodes civiles.** L'année est l'année civile, le trimestre le trimestre civil, le mois le mois civil. C'est une décision antérieure : `CONTEXT.md`, « Année de survenance : année civile », G16.

Index d'une date (résultat exact, par définition), a étant l'année et m le mois (lecture par `decomposer_date()` d'`outils`) :
- `an` : a ;
- `trimestre` : 4a + ⌊(m − 1)/3⌋ ;
- `mois` : 12a + m − 1.

Libellés des périodes de survenance : `"2024"`, `"2024-T3"`, `"2024-07"`.

**Période de développement d'une unité.** d = index(date de développement) − index(`date_survenance`). La période 0 est la période de survenance (E2.12) : c'est un résultat exact, par définition.

**Date de développement.** C'est la date de visibilité du dossier :

`date_dev = max(sinistres.date_declaration, sinistres.date_saisie, dossiers.date_ouverture)`

Les trois valeurs sont lues par `valeurs_vue()`.

**Statut.** Le choix de l'axe est un jugement d'expert. Il repose sur trois propriétés :

- **(P1) Égalité avec la visibilité de la vue — résultat exact sous conditions.** Pour une ligne dont les trois dates sont lues (sans D03g, sans date masquée par D02a sous `H`), `date_dev` est le plus petit arrêté t auquel le dossier est retenu par la vue :
  - un sinistre est visible si `date_saisie` ≤ t (§ 6) ;
  - sous l'hypothèse de D02b, sa visibilité est le max de la date de saisie et de `date_declaration` (§ 9, D02b) ;
  - en données propres, `date_saisie` ≥ `date_declaration` (T9) ;
  - le dossier n'est visible que si son sinistre l'est (§ 6, règle 1), et `date_ouverture` ≥ `sinistres.date_saisie` (T10).

  En données propres, `date_dev = date_ouverture`.

  *Mesuré* sur la base K (A.12.3) : à dix dates de bascule, l'ensemble des dossiers retenus par la vue est exactement celui des dossiers où `date_dev ≤ t`. Ce contrôle couvre les deux lignes D02b de K (SIK4 : saisie antérieure à la déclaration ; DOK5 : dossier ouvert avant la saisie de son sinistre).

- **(P2) Complémentarité avec la vue — résultat exact par construction.** La dernière diagonale compte exactement les dossiers `deces` retenus à l'arrêté. Un dossier survenu au plus tard à l'arrêté et non visible est hors du triangle : c'est un tardif. Il n'y a ni recouvrement avec la population de P1 ni lacune.

  Avec l'axe `date_declaration`, un dossier déclaré avant l'arrêté mais saisi après n'est compté ni par P1, ni par le triangle (dernière diagonale censurée par la saisie), ni par les tardifs.

- **(P3) Emboîtement.** Le triangle à A′ < A est la troncature, aux diagonales complètes au plus égales à index(A′), du triangle à A sur la même base.
  - C'est un résultat exact si (P1) vaut, si les exclusions pour la famille `triangle` sont les mêmes aux deux arrêtés, et si l'on lit la valeur extraite de `date_survenance` (colonne écrasée, E2.6).
  - *Mesuré* vrai pour les cinq paires de bases (J1→J2, J3→J4, C1→C2, C3→C4, V1→V2), aux trois périodes.
  - Sur K (de 2025-12-31 vers 2023-12-31, 2024-12-31, 2025-01-01 et 2025-06-30), seul `max3` est emboîté aux quatre dates. `date_declaration` échoue à trois dates sur quatre, `sinistres.date_saisie` à deux, `dossiers.date_ouverture` à une (2023-12-31, à cause de la ligne D02b DOK5).

**Lien avec E2.12 et le simulateur.** L'axe lit la date de déclaration nommée par E2.12. Le simulateur définit les « sinistres non déclarés » comme « survenus au plus tard à l'extraction, saisis après » (`R/simulation.R:139`, `:1242`). Il tire `saisie = déclaration + délai` (`:1012`), puis `ouverture = saisie + délai` (`:1057`), avec des cadences de 40, 5 et 2 jours (`loi_vraie.txt`, lignes 66, 68 et 70). La vérité du simulateur vérifie donc `max3 = date_ouverture`.

**Alternatives écartées** (effet mesuré en A.12) :
- `date_declaration` : diffère sur V1 et V2 en trimestriel (2 cellules) et en mensuel (5 et 4 cellules) ; non emboîté sur K ;
- `sinistres.date_saisie` : diffère sur K ; non emboîté ;
- `dossiers.date_ouverture` seule : diffère sous D02b ; non emboîté sur K à 2023-12-31.

### A.3 Arrêté qui n'est pas une fin de période (Q-T3 (a), M883)

**Règle.** Les périodes restent civiles. La dernière diagonale est la période civile qui contient l'arrêté, observée à l'arrêté. L'objet porte `arrete` (Date) et `arrete_fin_de_periode`, qui vaut FALSE si index(A + 1) = index(A). Aucune cellule n'est complétée, retirée ni extrapolée.

**Statut.** La reconstitution est exacte. Le traitement d'une diagonale partielle par une méthode est renvoyé à 0b-2 (motif nommé, F4), par exemple un refus de Chain Ladder sur une diagonale partielle.

**Cas mesurés** : C2 et C4, ainsi que K, à A = 2025-01-01. La dernière diagonale y est observée sur un jour, pour les trois périodes.

**Alternatives écartées** :
- refus de la reconstitution : rend C2 et C4 inexploitables, alors que la reconstitution est exacte ;
- périodes ancrées sur l'arrêté : contredisent « année de survenance = année civile » (`CONTEXT.md`).

### A.4 Fenêtre d'historique (Q-T8 (a), M888)

**Règle.** La première période de survenance est la première période de la périodicité dont le premier jour est postérieur ou égal à `extraction.debut_historique`. La dernière est index(A). Les lignes de survenance sans unité sont présentes, à zéro.

Les unités survenues avant la première période sont hors fenêtre : elles ne sont dans aucune cellule et sont rendues à part (`hors_fenetre` : nombre et dix premiers `id_dossier` en tri radix). Ce n'est pas un défaut, c'est le périmètre de l'extraction. Si la première période dépasse index(A), le triangle n'est pas reconstitué (motif `fenetre_vide`).

**Statut : résultat exact.** Tout sinistre survenu à partir de `debut_historique` est déclaré à partir de cette date (T9 : déclaration ≥ survenance). Il est donc extrait avec ses dossiers (§ 1.9, point 3). Une période de survenance qui commence avant `debut_historique` est tronquée à gauche (sinistres déclarés avant la fenêtre et clos absents) : l'inclure biaiserait sa ligne.

**Limite à instruire en 0b-3, points (vi) et (ix).** Aucun tardif n'est estimé pour les survenances antérieures à la fenêtre ; le facteur de queue ne vaut que pour les lignes du triangle.

**Mesures** : `hors_fenetre` vaut 0 pour les dix couples. Base K′ (K avec `debut_historique = 2023-12-01`), à 2025-12-31 :

| Période | Première période | Lignes | Hors fenêtre | Unités comptées |
|---|---|---|---|---|
| an | 2024 | 2 | 3 | 7 |
| trimestre | 2024-T1 | 8 | 3 | 7 |
| mois | 2023-12 | 25 | 1 (DOK4) | 9 |

### A.5 Cellules et objet (Q-T7 (a), M887)

**Cellules.** Soit n le nombre de périodes de survenance de la fenêtre.
- `cumule[i, d]` = nombre d'unités de la ligne i dont la période de développement est au plus d, pour i + d ≤ n − 1 (indices à partir de 0). Au-delà, la cellule vaut `NA`.
- `increments[i, 0] = cumule[i, 0]`, et `increments[i, d] = cumule[i, d] − cumule[i, d − 1]`.
- Les deux matrices sont de type `integer`, n × n, avec `dimnames = list(survenance = <libellés>, developpement = as.character(0:(n − 1)))`.

**Objet `triangle_reconstitue`.**
- Champs de l'ADR 0010, point 8, remplis par la reconstitution : `garantie`, `segmentation` (`"ensemble"` ou le nom de la segmentation), `segment` (`"ensemble"` ou la valeur), `grandeur`, `periode`, `survenance` (libellés), `developpement` (`0:(n − 1)`), `cumule`, `increments`.
- `facteurs_individuels` et `diagnostics` valent `NULL` (#247, 0b-2) ; `methodes` est absent.
- **Champs ajoutés** (à annoter à l'ADR 0010, point 8, en fin de branche, P5) :
  - `arrete` et `arrete_fin_de_periode` ;
  - `statut` (`"reconstitue"` ou `"non_determine"`) ;
  - `hors_fenetre` ;
  - `unites` : `data.frame` (`id_dossier`, `id_sinistre`, `survenance`, `developpement`), trié par `id_dossier` en tri radix. Il rend la provenance de chaque cellule.
- Un objet `non_determine` a `cumule`, `increments` et `unites` à `NULL`.

**Valeur rendue.** `list(triangles = <liste nommée, clé "<garantie>/<segmentation>/<segment>/<grandeur>", segments en tri radix>, motifs = <data.frame (motif, table, colonne, segment, nombre, identifiants)>)`. Un `segment` à `NA` dans `motifs` signifie que toute la maille est touchée ; `triangles` est alors vide.

Le résultat ne dépend pas de l'ordre des lignes de la base (tri radix partout).

### A.6 Population : services lus (F5, aucune arête nouvelle)

Ordre de lecture :

1. `table_refusee_vue()` pour `sinistres`, `dossiers`, `garanties_souscrites` et `contrats` ; refus de portée `colonne` sur une colonne de la constante (`vue$bilan$refus_tables`). Dans l'un de ces cas, le triangle n'est pas reconstitué : motif du refus, origine « table.colonne », toute la maille.
2. Unités : `etats_a_date(vue, garantie, "triangle")`, moins `vue$exclu$triangle$dossiers`, moins les dossiers dont la garantie souscrite figure dans `garanties_couverture_exclue(vue, "triangle")`.
3. **Obligatoire** : `dossiers_garantie_invisible(vue, "triangle")`. `etats_a_date()` choisit les dossiers par `code %in% garanties`, sur un code lu par `valeurs_vue()`, qui masque une garantie souscrite non retenue (`R/donnees.R:500-501`). Un tel dossier disparaîtrait donc en silence. S'il en existe un, motif `garantie_non_determinee`, toute la maille.
4. `lignes_refus_ligne_vue()` sur les colonnes de la constante, `lignes_visibilite_nd_vue()` sur `sinistres` et `dossiers`, et `dates_inconnues_vue()` (A.7).
5. Clés de maille : `segments_vue(vue, <maille>, data.frame(garantie, famille = "triangle", unite = "dossiers"))`, qui est l'implémentation unique du segment d'une unité. *Mesuré* : la population de `segments_vue()` égale celle des unités (K : 8, 9 et 10 dossiers ; V1 : 27 + 3).

**Précondition.** `vue$bilan$declarations_requises` n'a aucune ligne, puisque l'orchestration refuse `declaration_manquante` avant toute famille (`R/calculer_provisions.R:94`). Sa violation est une erreur interne.

**Lectures cachées.** `etats_a_date()` lit aussi `evenements` et `sinistres.date_instruction` (automate des états). La reconstitution n'utilise pas ces sorties, et elles ne figurent pas dans la constante.

### A.7 Non-détermination (F4, F5 : aucun repli)

Toutes les causes sont rassemblées dans `motifs`, chacune avec son nombre et les dix premiers identifiants en tri radix. Aucune cellule d'un triangle touché n'est rendue.

| Motif | Cause | Portée |
|---|---|---|
| motif du refus (`D10a`, `refus_induit`, `vue_empechee`, `type_incompatible`, …) | Refus de portée table ou colonne (A.6, point 1) | maille |
| `garantie_non_determinee` | Dossier dont la garantie souscrite n'est pas retenue (A.6, point 3) ; garantie souscrite dont `code_garantie` est refusé en portée ligne et qu'un dossier retenu vise | maille |
| `visibilite_non_determinee` | Ligne de `sinistres` ou de `dossiers` dont la visibilité à l'arrêté est non déterminée : la vue ne permet pas de savoir s'il s'agit d'une unité (lecture existentielle de Kleene) | maille |
| motif du refus de portée ligne | Valeur refusée sur une colonne lue d'une unité (`nature_sinistre`, `date_survenance`, `date_declaration`, `date_saisie`, `date_ouverture`) | segment de l'unité |
| `survenance_non_determinee` | `date_survenance` à `NA` dans la vue (D02a sous `H`, relations R8 et R9) | segment de l'unité |
| `developpement_non_determine` | L'une des trois dates à `NA` (D03g ; D02a sous `H`, relations R9 et R10) | segment de l'unité |
| `developpement_negatif` | index(survenance) > index(`date_dev`), y compris une survenance postérieure à l'arrêté (D02a sous `conserver`) | segment de l'unité |
| `segment_inconnu` | Segment `NA` pour une règle sans libellé (`contrat`, `nature_contrat`, `ligne_activite`) | maille |
| `fenetre_vide` | A.4 | maille |

Une unité de segment `NA` rend toute la maille non déterminée : son segment est inconnu.

### A.8 Sort des défauts pour la famille `triangle` (Q-T4 (a), M884 ; Q-T5 (a), M885 ; Q-T6 (a), M886)

| Défaut | Lu par la reconstitution ? | Traitement déclaré et effet | Recommandation pour la famille `triangle` |
|---|---|---|---|
| **D01b** (`sinistres` : assuré, nature, survenance ; `dossiers` : sinistre, garantie souscrite) | oui, par la vue | `S` + `X` par famille. Sous `exclure`, seule la copie (ligne saisie après l'original, `R/donnees.R:5482`) est retirée, avec sa cascade. Sous `conserver`, la copie est comptée à ses propres dates : double compte, signalement cumulatif. *Mesuré* sur K + SIK6 : sous `exclure`, cellule (2023, 1) = 3 ; sous `conserver`, = 4. | `exclure` : le double compte place la copie en développement tardif et gonfle les facteurs. C'est le choix de J3 et J4. |
| **D02a** | oui | `X` par famille ou `H` (traitement unique). Sous `exclure`, l'unité n'est pas comptée. Sous `conserver`, elle est comptée à ses dates brutes, `developpement_negatif` si la survenance tombe après `date_dev` (*mesuré*, SIK7 : survenance 2024-04-02, `date_dev` 2024-03-30). Sous `H` : R8 et R9 donnent `survenance_non_determinee` ; R10 donne `developpement_non_determine` (déclaration masquée, *mesuré*, `dates_inconnues_vue()` TRUE TRUE pour SIK7) ; les autres relations ne touchent pas les colonnes lues. | `exclure`, que le dictionnaire propose lui-même pour cette famille. |
| **D02b** | oui | `H` dans la vue (arrêté antérieur à l'extraction) : sélection par la vue, placement par `max3`, qui est la date de l'hypothèse (*mesuré*, A.2 (P1)). `S` à l'extraction (sans effet sur la vue) : placement par `max3`, définition de l'axe et non application de `H` (Q-T5 (a), M885). | — |
| **D03g** (`sinistres.date_saisie`, `dossiers.date_ouverture`) | oui | À l'extraction, `S` : ligne visible, date `NA`, `developpement_non_determine` (*mesuré*, DOK1). Avant l'extraction : sous `X` (`exclure`, lignes entières), ligne hors de la vue, non comptée ; sous `H`, ligne visible mais date substituée non exposée par `valeurs_vue()` (`R/donnees.R:4578`), donc `developpement_non_determine` (Q-T6 (a), M886 ; service de visibilité : #249) ; non résolu, `visibilite_non_determinee`. D03g sur les autres tables : sans effet. | Avant l'extraction : `exclure`. |
| **D05** | non (règle S1) | `H` ou `S` (alternatif) : sans effet sur la reconstitution, qui ne lit ni `evenements.motif` ni les clôtures. La clé `decompte=non_compte` de la forme `H` (§ 9) est incohérente avec S1 : elle sera refusée pour un poste de la famille `triangle` à la validation du plan en B3b, dans l'attente d'une révision du dictionnaire, qui relève du mainteneur (Q-T4 (a), M884). *Mesuré* : aucun dossier `deces` des dix couples n'est clos `sans_suite` ou `refus`, donc S1 = S2 sur les dix couples. | `S` |
| **D10h** | non (`victimes` non lue) | Refus `R` de portée table sur `victimes` : n'arrête pas ce qui ne lit pas la table (§ 1.10). Il deviendra une cause d'arrêt si B3c retient la neutralisation des sinistres de catastrophe (recensement, § 3.4 ; 0b-3, point (iii)). | — |
| **D11** (a, b, c) | oui, par la vue | `S` + `X` par famille. Sous `exclure`, l'unité est retirée (cascade) ; sous `conserver`, elle est comptée. | `conserver` (jugement d'expert). Cohérent avec S1 (une déclaration refusée reste une déclaration) et avec (P3) : la détection dépend des affiliations visibles à l'arrêté. |
| **D12** | non | `S` automatique (`famille:triangle`) ; l'exclusion de D12 pour `engagement` est sans effet sur le triangle (*mesuré*, V2 : `exclu$triangle` vaut 0). | — |
| Autres défauts lus | — | D01a, D04b sur `sinistres` ou `dossiers`, D10a : refus de portée table, triangle non reconstitué. D02c (date hors bornes) : refus de portée ligne. D10b : `S` + `X` (sous `conserver`, garantie invisible : `garantie_non_determinee`). D03i : sous `exclure`, couverture exclue ; sous `conserver`, garantie non déterminée. D13 : sans effet. | — |

**Règle S1 (Q-T4 (a), M884).** Tout dossier qui satisfait A.1 est compté, quel que soit son état à l'arrêté, sans suite compris. La part sans suite relève du coût moyen (0b-3, point (iv)).

### A.9 Maille de calcul (Q-T9, M889)

- **Maille admise** : `ensemble`, ou une segmentation déclarée dont la règle appartient à `REGLES_SEGMENTATION` privée de `annee_survenance`. Un triangle segmenté par année de survenance n'a qu'une ligne non vide ; demander cette règle est une erreur interne, et la validation du plan relève de B3b.
- **Un triangle par segment présent** parmi les unités comptées. Les unités dont la clé n'est pas déterminée, pour les règles à libellé (`adherent`, `college`, `gestionnaire`, `secteur_activite`), forment le triangle du segment `segment_non_determine` du plan (M849) : jamais réparties, jamais exclues.
- **Somme des segments.** Quand tout segment est déterminé, la somme cellule à cellule des triangles d'une maille égale le triangle `ensemble`. Résultat exact ; *mesuré* sur V1 et V2 par `nature_contrat`.
- **`gestionnaire` et `date_debut_gestion`.** `gestionnaire` se lit par `segments_vue()` (`sinistres.gestionnaire` pour une unité `dossiers`). `contrats.gestionnaire` et `date_debut_gestion` ne sont pas lus par la reconstitution : le diagnostic de changement de gestion (dictionnaire, T3) est renvoyé à 0b-2.
- **Segmentation `nature_sinistre`.** Celle que le recensement (§ 4, point 3) prévoit pour l'IAD n'est pas dans la liste fermée : renvoyé à 0b-3.

### A.10 Constante des colonnes lues (`LECTURES_TRIANGLE`, grandeur `nombres` ; source des lignes de `lectures.csv` de B3b)

```
extraction.debut_historique
sinistres.id_sinistre      sinistres.nature_sinistre   sinistres.date_survenance
sinistres.date_declaration sinistres.date_saisie
dossiers.id_dossier        dossiers.id_sinistre        dossiers.id_garantie_souscrite   dossiers.date_ouverture
garanties_souscrites.id_garantie_souscrite   garanties_souscrites.code_garantie   garanties_souscrites.id_contrat
contrats.id_contrat
```

Les clés de maille sont dans `LECTURES_SEGMENTATION`, hors de cette constante (M849). Ne sont pas lus : `evenements`, `prestations`, `victimes`, `catastrophes`, `affiliations`, `assures`.

### A.11 Invariants (critères d'acceptation de #246)

- **(I1)** `NA` exactement sous la diagonale.
- **(I2)** Cumul non décroissant le long d'une ligne.
- **(I3)** Somme de la dernière diagonale égale à `nrow(unites)`.
- **(I4)** Période 0 = période de survenance.
- **(I5)** Agrégation annuelle exacte depuis les trimestres : `C_an(y, d) = Σ_q C_tri(4y + q, min(4(y + d) + 3, index_tri(A)) − 4y − q)`, sur les trimestres de y au plus égaux à index_tri(A) et dans la fenêtre. *Mesuré* vrai pour les dix couples et pour K aux quatre arrêtés.
- **(I6)** Emboîtement (A.2, (P3)) sur les cinq paires et sur K.
- **(I7)** Invariance par permutation des lignes.
- **(I8)** Unité exclue non comptée, unité conservée comptée (D01b, D02a : A.8).
- **(I9)** Somme des segments (A.9).
- **(I10)** Les dix couples `identical()` hors `fiche$empreintes$code` (F1).

### A.12 Cas à valeurs en dur

Toutes les valeurs sont mesurées (scripts de la consultation 0b-1, hors dépôt).

**A.12.1 Triangles annuels cumulés (maille `ensemble`).** Les dix couples sont aussi des fins de période en trimestriel et en mensuel, sauf C2 et C4.

J1 et J3 (2025-12-31, `debut_historique` 2018-01-01) ; J2 et J4 = troncature à 2024 (7 × 7) :
```
      0  1  2  3  4  5  6  7
2018  0  0  0  0  0  0  0  0
2019  0  0  0  0  0  0  0 NA
2020  0  2  2  2  2  2 NA NA
2021  1  1  1  1  1 NA NA NA
2022  0  0  0  0 NA NA NA NA
2023  0  0  0 NA NA NA NA NA
2024  1  1 NA NA NA NA NA NA
2025  0 NA NA NA NA NA NA NA
```
J2 et J4 (2024-12-31) : lignes 2018 à 2024, ligne 2024 = `1`, ligne 2020 = `0 2 2 2 2`. Dernière diagonale : `0 0 2 1 0 0 1`, somme 4.

C1 à C4 (`debut_historique` 2017-01-01 ; 9 × 9) : toutes les lignes sont nulles sauf 2024 = `5 5`.
- Dernière diagonale : `0 0 0 0 0 0 0 5 0`, somme 5.
- C2 et C4 : `arrete_fin_de_periode` = FALSE pour les trois périodes.

V1 (2025-12-31, `debut_historique` 2016-01-01) ; V2 = troncature à 2024 (9 × 9), dernière diagonale `0 1 1 4 3 5 3 3 5`, somme 25 :
```
      0  1  2  3  4  5  6  7  8  9
2016  0  0  0  0  0  0  0  0  0  0
2017  1  1  1  1  1  1  1  1  1 NA
2018  1  1  1  1  1  1  1  1 NA NA
2019  3  4  4  4  4  4  4 NA NA NA
2020  3  3  3  3  3  3 NA NA NA NA
2021  5  5  5  5  5 NA NA NA NA NA
2022  2  3  3  3 NA NA NA NA NA NA
2023  3  3  3 NA NA NA NA NA NA NA
2024  5  5 NA NA NA NA NA NA NA NA
2025  5 NA NA NA NA NA NA NA NA NA
```
Dernière diagonale de V1 : `0 1 1 4 3 5 3 3 5 5`, somme 30.

Dimensions (an / trimestre / mois) :

| Couples | an | trimestre | mois |
|---|---|---|---|
| J1, J3 | 8 | 32 | 96 |
| J2, J4 | 7 | 28 | 84 |
| C1, C3 | 9 | 36 | 108 |
| C2, C4 | 9 | 33 | 97 |
| V1 | 10 | 40 | 120 |
| V2 | 9 | 36 | 108 |

**Maille `nature_contrat` sur V1** (règle appliquée par le test ; le plan de V1 ne déclare pas de segmentation) :
- `individuel` : DO0217, DO0218, DO0219. Lignes 2021 = `1 1 1 1 1`, 2023 = `1 1 1`, 2025 = `1` ; autres lignes nulles.
- `collectif_obligatoire` : les 27 autres dossiers. Lignes 2021 = `4 4 4 4 4`, 2023 = `2 2 2`, 2025 = `4` ; les autres lignes sont comme pour `ensemble`.
- Sur V2 : `individuel` = DO0218, DO0219.
- C1 à C4 : un seul segment, `collectif_obligatoire`, de 5 dossiers.

**A.12.2 Placement par unité** (« survenance / développement » sous `max3`). Ces données suffisent à reconstruire toute matrice trimestrielle ou mensuelle.

J (v1-modeste-04 et -07, 4 dossiers aux deux arrêtés) :

| Dossier | an | trimestre | mois |
|---|---|---|---|
| DO0060 | 2020 / 1 | 2020-T4 / 2 | 2020-10 / 6 |
| DO0061 | 2024 / 0 | 2024-T2 / 1 | 2024-06 / 1 |
| DO0064 | 2020 / 1 | 2020-T4 / 2 | 2020-12 / 4 |
| DO0065 | 2021 / 0 | 2021-T2 / 0 | 2021-05 / 0 |

C : DOR1, DOR3, DOR4, DOR5A, DOR5B, chacun en 2024 / 0, 2024-T3 / 0, 2024-07 / 2.

V1, 30 dossiers (V2 = les mêmes moins DO0189, DO0206, DO0213, DO0216, DO0217) :

| Dossier | trimestre | mois | Dossier | trimestre | mois |
|---|---|---|---|---|---|
| DO0189 | 2025-T1 / 2 | 2025-02 / 6 | DO0205 | 2022-T4 / 1 | 2022-12 / 2 |
| DO0190 | 2023-T4 / 0 | 2023-11 / 1 | DO0206 | 2025-T1 / 1 | 2025-03 / 2 |
| DO0191 | 2019-T3 / 1 | 2019-07 / 3 | DO0207 | 2024-T2 / 1 | 2024-06 / 1 |
| DO0192 | 2021-T1 / 1 | 2021-03 / 1 | DO0208 | 2024-T3 / 1 | 2024-09 / 1 |
| DO0193 | 2020-T3 / 0 | 2020-07 / 1 | DO0209 | 2017-T1 / 0 | 2017-01 / 1 |
| DO0194 | 2018-T2 / 0 | 2018-04 / 2 | DO0210 | 2024-T4 / 0 | 2024-12 / 0 |
| DO0195 | 2021-T3 / 0 | 2021-08 / 0 | DO0211 | 2024-T4 / 0 | 2024-12 / 0 |
| DO0196 | 2022-T3 / 0 | 2022-08 / 0 | DO0212 | 2019-T4 / 1 | 2019-12 / 1 |
| DO0197 | 2020-T2 / 0 | 2020-05 / 1 | DO0213 | 2025-T3 / 1 | 2025-09 / 1 |
| DO0198 | 2021-T1 / 0 | 2021-01 / 0 | DO0214 | 2021-T1 / 2 | 2021-03 / 4 |
| DO0199 | 2023-T1 / 0 | 2023-02 / 1 | DO0215 | 2019-T3 / 0 | 2019-07 / 0 |
| DO0200 | 2019-T4 / 0 | 2019-12 / 0 | DO0216 | 2025-T4 / 0 | 2025-10 / 1 |
| DO0201 | 2020-T4 / 0 | 2020-12 / 0 | DO0217 | 2025-T3 / 0 | 2025-07 / 1 |
| DO0202 | 2024-T1 / 0 | 2024-02 / 1 | DO0218 | 2021-T4 / 0 | 2021-11 / 1 |
| DO0204 | 2022-T1 / 1 | 2022-02 / 2 | DO0219 | 2023-T3 / 0 | 2023-08 / 1 |

En annuel : DO0205 est en 2022 / 1, DO0212 en 2019 / 1, toutes les autres unités en développement 0.

**Écart mesuré sous l'axe `date_declaration`** (*témoin* du pouvoir de départage des dix couples) :
- trimestre : DO0207 est en 1 sous `max3` contre 0 sous `date_declaration`, DO0214 en 2 contre 1 ; 2 cellules cumulées diffèrent (V1 et V2) ;
- mois : DO0189 (6 contre 5), DO0193 (1 contre 0), DO0199 (1 contre 0), DO0207 (1 contre 0), DO0214 (4 contre 3) ; 5 cellules diffèrent pour V1, 4 pour V2 ;
- `date_saisie` et `date_ouverture` donnent le même triangle que `max3` sur les dix couples, aux trois périodes.

**A.12.3 Cas construit K (départage des quatre axes ; arrêté hors fin de période ; D02b)**

Construction : `b2_base_construite_deces_02()` augmentée de :
- cinq assurés ASK1 à ASK5, copies de la ligne ASR1 ;
- cinq affiliations AFK1 à AFK5, copies de AFR1, `id_assure` = ASKk ;
- cinq sinistres SIK1 à SIK5, copies de SIR1, `id_assure` = ASKk, `date_instruction` à `NA` ;
- cinq dossiers DOK1 à DOK5, copies de DOR1 (garantie GSC1), `id_sinistre` = SIKk.

Déclarations : `donnees` du plan de C1, plus l'hypothèse `H` de D02b (`regle`, poste `tous`, les deux référentiels). Conventions du plan de C1.

| Ligne | Survenance | Déclaration | Saisie | Ouverture | `max3` |
|---|---|---|---|---|---|
| SIK1 / DOK1 | 2023-12-20 | 2023-12-28 | 2024-01-03 | 2024-01-04 | 2024-01-04 |
| SIK2 / DOK2 | 2024-07-01 | 2024-12-30 | 2024-12-31 | 2025-01-01 | 2025-01-01 |
| SIK3 / DOK3 | 2024-07-01 | 2024-12-30 | 2025-01-02 | 2025-01-02 | 2025-01-02 |
| SIK4 / DOK4 (D02b : saisie < déclaration) | 2023-11-10 | 2024-01-03 | 2023-12-28 | 2023-12-29 | 2024-01-03 |
| SIK5 / DOK5 (D02b : ouverture < saisie) | 2023-12-01 | 2023-12-15 | 2024-01-05 | 2023-12-20 | 2024-01-05 |

Bilan *mesuré* à 2025-12-31 : `hypotheses_defaut` D02b, 2 lignes par référentiel ; aucun refus, aucune exclusion.

Triangle annuel sous `max3` (`debut_historique` 2017-01-01 ; lignes 2017 à 2022 nulles) :

| Arrêté | Ligne 2023 | Ligne 2024 | Ligne 2025 | Unités | Fin de période |
|---|---|---|---|---|---|
| 2024-12-31 | `0 3` | `5` | — | 8 | oui |
| 2025-01-01 | `0 3 3` | `5 6` | `0` | 9 (DOK2 visible, DOK3 non) | non (an, trimestre, mois) |
| 2025-12-31 | `0 3 3` | `5 7` | `0` | 10 | oui |

Départage à 2025-12-31 (lignes 2023 et 2024, *mesuré*) :

| Axe | Ligne 2023 | Ligne 2024 |
|---|---|---|
| `max3` | `0 3 3` | `5 7` |
| `date_declaration` | `2 3 3` | `7 7` |
| `sinistres.date_saisie` | `1 3 3` | `6 7` |
| `dossiers.date_ouverture` | `2 3 3` | `5 7` |

Placement sous `max3` :

| Dossier | trimestre | mois |
|---|---|---|
| DOK1 | 2023-T4 / 1 | 2023-12 / 1 |
| DOK2 | 2024-T3 / 2 | 2024-07 / 6 |
| DOK3 | 2024-T3 / 2 | 2024-07 / 6 |
| DOK4 | 2023-T4 / 1 | 2023-11 / 2 |
| DOK5 | 2023-T4 / 1 | 2023-12 / 1 |
| DOR1, DOR3, DOR4, DOR5A, DOR5B | 2024-T3 / 0 | 2024-07 / 2 |

Dimensions de K : 8 / 32 / 96 à 2024-12-31 ; 9 / 33 / 97 à 2025-01-01 ; 9 / 36 / 108 à 2025-12-31.

Variantes de K pour les défauts (A.8) : K + SIK6 (D01b), K + SIK7 (D02a), K avec `date_ouverture` de DOK1 à `NA`, à l'extraction 2026-03-31 (D03g). Leurs valeurs sont en A.8.

### A.13 Textes

Aucun texte qui fait foi ne prescrit la reconstitution d'un triangle (unité, axe, fenêtre). Ce sont des conventions de méthode. Le rattachement des tardifs (PSAP vie, sous-compte des tardifs : recensement, § 3.4) relève du poste (0b-3, point (ix) ; B3b). `regulatory` est sans objet pour #246.

### A.14 Renvois

- **0b-2** : traitement d'une diagonale partielle ; facteurs individuels et diagnostics (dont le changement de gestion).
- **0b-3** : neutralisation des sinistres de catastrophe (point (iii)) ; sans suite et coût moyen (point (iv)) ; survenances antérieures à la fenêtre ; segmentations `nature_sinistre` et `canal_declaration` (`recherche_organisme`).
- **B3c, vérité d'un tardif dans le simulateur** : dossier `deces` dont le sinistre est survenu au plus tard à A et dont la date `max3` vraie est postérieure à A. Elle se reconstitue à partir de la base (`date_ouverture` > A), de `verite/sinistres_non_declares.csv` (un dossier `deces` par sinistre `deces`, `R/simulation.R:1053-1060`) et de `flux_futurs` (`sinistre_connu` à TRUE, dossier absent de la base).

### A.15 Écarts au plan de branche (`docs/feuille-de-route.md`, § 1.25)

- **Constat 8 (amendé).** Les dix couples départagent `date_declaration` et l'axe de saisie en trimestriel et en mensuel (V1, V2 : A.12.2). Ils ne départagent pas `max3`, `date_saisie` et `date_ouverture` entre eux. K départage les quatre.
- **Constat 13 (réserve).** `etats_a_date()` ne suffit pas seul : il faut lui joindre `dossiers_garantie_invisible()` (A.6, point 3).

## Historique

| Version | Date | Objet |
|---|---|---|
| `1.0.0` | 29/11/2026 | Partie A (reconstitution du triangle des nombres, #246), consultation 0b-1 d'`actuary-approfondi` ; visa 0d-1 du mainteneur (M881 à M889) ; versée par la session. |
