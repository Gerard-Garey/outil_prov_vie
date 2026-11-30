# Spécification de la branche B3 — socle de la famille `triangle` (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 29 novembre 2026 (étape 0b-1 de la branche `claude/triangles-tardifs`, PR #245, mesures sur le code de `ca75bcd`, identique à `7e661c8`).*
>
> *Statut de la partie A : **visée par le mainteneur le 29/11/2026 (visa 0d-1, M881 à M889)**, option (a) aux neuf points Q-T1 à Q-T9 ; versée par la session au rang 0 (M878), avant le code de #246. Issue de Q-T6 (a) créée : #249. Parties suivantes (0b-2 : #247 ; 0b-3 : #248) à venir.*
>
> *Statut de la partie B : **visée par le mainteneur le 29/11/2026 (visa 0d-2, M890 à M898)**, option (a) aux neuf points Q-T10 à Q-T18 ; texte d'actuary-approfondi (consultation 0b-2, sur `7e661c8`), versé par la session avant le code de #247.*
>
> *Version `1.1.10` (errata de la partie A, 29/11/2026 : `1.1.1`, avis d'actuary-approfondi sur les questions de fond de #246, décisions M909 à M911 ; `1.1.2`, questions C1 et C5 de l'audit de #246 ; `1.1.3`, décision M912 ; `1.1.4`, doutes de `coder-approfondi` sur #247, décisions M915 à M925 ; `1.1.5`, M926 à M928 ; `1.1.6`, réserves d'actuary-approfondi sur la documentation de fin de branche, M931 ; `1.1.7`, revue finale de B3, M933 à M935 ; `1.1.8`, consultation 0b-1 de B3b, #251 et #256, visa 0d-1, M950 à M953 ; `1.1.9`, erratum de forme, avis d'`actuary` sur les questions de `coder-approfondi` (#251) ; `1.1.10`, consultation 0b-3 de B3b, visa 0d-2, M981 ; voir l'historique).*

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
- Un objet `non_determine` a `cumule`, `increments`, `unites` et `hors_fenetre` à `NULL` (*erratum 1.1.1* : `hors_fenetre` se tire des mêmes unités ; le compter quand une survenance peut être inconnue serait faux).
- **Méthodes `print` et `format`** (ADR 0010, point 13 ; M911) : décomptes seulement (garantie, segmentation et segment, grandeur, période, arrêté, fin de période, statut, nombre de survenances, nombre d'unités, `hors_fenetre$nombre`), aucune somme ; #247 y ajoute, par méthode exécutée, le décompte de ses grandeurs déterminées (*erratum 1.1.4*, lecture de M911, M924) : survenances à provision déterminée et à écart-type déterminé (sur n), provision totale et écart-type total (« déterminé » ou « non déterminé »), nombre de lignes de `motifs` ; les statuts épistémiques, fixés par § B.8 (F6), sont constants et ne sont pas décomptés.

**Valeur rendue.** `list(triangles = <liste nommée, clé "<garantie>/<segmentation>/<segment>/<grandeur>", segments en tri radix>, motifs = <data.frame (motif, table, colonne, segment, nombre, identifiants)>)`. Un `segment` à `NA` dans `motifs` signifie que toute la maille est touchée ; `triangles` est alors vide.

Une maille segmentée sans unité possible rend `triangles` vide (liste nommée de longueur 0) et `motifs` vide : aucun segment n'est présent, ce n'est pas une non-détermination. Un `triangles` vide avec un motif de `segment` NA signifie l'arrêt de toute la maille. La maille `ensemble` a toujours son triangle, éventuellement à 0 unité, comme la cellule `ensemble` d'un poste (spécification de B2, § 6.1) (*erratum 1.1.2*).

Le résultat ne dépend pas de l'ordre des lignes de la base (tri radix partout).

### A.6 Population : services lus (F5, aucune arête nouvelle)

Ordre de lecture :

1. `table_refusee_vue()` pour `sinistres`, `dossiers`, `garanties_souscrites` et `contrats` ; refus de portée `colonne` sur une colonne de la constante (`vue$bilan$refus_tables`). Dans l'un de ces cas, le triangle n'est pas reconstitué : motif du refus, origine « table.colonne », toute la maille. *Erratum 1.1.7* (revue finale de B3, constat M1, M933) : pour une maille segmentée de règle sans libellé (`contrat`, `nature_contrat`, `ligne_activite`), les colonnes de clé de la règle (lignes de `LECTURES_SEGMENTATION` de cette règle, unité `dossiers`) sont lues au même titre que celles de la constante ; un refus de portée colonne sur l'une d'elles arrête toute la maille (motif du refus, origine « table.colonne »). En B2, ces colonnes sont lues par chaque poste, dont le refus arrête le poste en amont de `segments_vue()`, qui rend la clé brute ; la famille `triangle` ne les lit pas autrement et doit donc lire leurs refus elle-même. Une maille `ensemble`, ou une maille de règle à libellé (M849), ne les lit pas à ce titre.
2. Unités : `etats_a_date(vue, garantie, "triangle")`, moins `vue$exclu$triangle$dossiers`, moins les dossiers dont la garantie souscrite figure dans `garanties_couverture_exclue(vue, "triangle")`.
3. **Obligatoire** : `dossiers_garantie_invisible(vue, "triangle")`. `etats_a_date()` choisit les dossiers par `code %in% garanties`, sur un code lu par `valeurs_vue()`, qui masque une garantie souscrite non retenue (`R/donnees.R:500-501`). Un tel dossier disparaîtrait donc en silence. S'il en existe un, motif `garantie_non_determinee`, toute la maille. *Erratum 1.1.8* (#251 ; visa 0d-1, M950) : un dossier hors nature (A.7, « Nature hors unité ») rendu par ce service n'est pas compté. Le filtre s'applique dans le module `triangle`, sur la sortie du service. Le service n'est pas modifié, car il est partagé avec `engagement`.
4. `lignes_refus_ligne_vue()` sur les colonnes de la constante, `lignes_visibilite_nd_vue()` sur `sinistres` et `dossiers`, et `dates_inconnues_vue()` (A.7).
5. Clés de maille : `segments_vue(vue, <maille>, data.frame(garantie, famille = "triangle", unite = "dossiers"))`, qui est l'implémentation unique du segment d'une unité. *Mesuré* : la population de `segments_vue()` égale celle des unités (K : 8, 9 et 10 dossiers ; V1 : 27 + 3).

**Précondition.** `vue$bilan$declarations_requises` n'a aucune ligne, puisque l'orchestration refuse `declaration_manquante` avant toute famille (`R/calculer_provisions.R:94`). Sa violation est une erreur interne.

**Lectures cachées.** `etats_a_date()` lit aussi `evenements` et `sinistres.date_instruction` (automate des états). La reconstitution n'utilise pas ces sorties, et elles ne figurent pas dans la constante.

### A.7 Non-détermination (F4, F5 : aucun repli)

Toutes les causes sont rassemblées dans `motifs`, chacune avec son nombre et les dix premiers identifiants en tri radix. Aucune cellule d'un triangle touché n'est rendue.

*Erratum 1.1.1.* Les causes se cumulent : une unité peut figurer sous plusieurs motifs, et `nombre` compte des unités par motif ; les `nombre` ne s'additionnent jamais d'un motif à l'autre. Une valeur refusée reste lisible dans la vue « pour arrêter », sans plus (F5) : aucune autre cause ne se calcule à partir d'elle (voir `developpement_negatif`).

| Motif | Cause | Portée |
|---|---|---|
| motif du refus (`D10a`, `refus_induit`, `vue_empechee`, `type_incompatible`, …) | Refus de portée table ou colonne (A.6, point 1) | maille |
| `garantie_non_determinee` | Dossier dont la garantie souscrite n'est pas retenue (A.6, point 3) ; garantie souscrite dont `code_garantie` est refusé en portée ligne et qu'un dossier retenu, non exclu pour la famille `triangle` (cascade comprise), vise : seules les unités possibles comptent (*erratum 1.1.3*, M912). *Erratum 1.1.8* (#251, M950 ; la limite connue de l'erratum 1.1.7, M935, est levée) : un dossier hors nature (ci-dessous) n'est compté dans aucune des deux sources du motif. Il n'est une unité pour aucune valeur possible de la garantie souscrite masquée ou du code refusé | maille |
| `visibilite_non_determinee` | Ligne de `sinistres` ou de `dossiers` dont la visibilité à l'arrêté est non déterminée : la vue ne permet pas de savoir s'il s'agit d'une unité (lecture existentielle de Kleene). *Erratum 1.1.1* : toute ligne, quelle que soit sa garantie ou son exclusion pour la famille par un autre défaut ; la vue masque la garantie et la nature d'une ligne non retenue (`valeurs_vue()`), et la règle (iii) de `postes_a_arreter()` arrête de toute façon le poste qui lit `sinistres` | maille |
| motif du refus de portée ligne | Valeur refusée sur une colonne lue d'une unité (`nature_sinistre`, `date_survenance`, `date_declaration`, `date_saisie`, `date_ouverture`) | segment de l'unité |
| `survenance_non_determinee` | `date_survenance` à `NA` dans la vue (D02a sous `H`, relations R8 et R9) | segment de l'unité |
| `developpement_non_determine` | L'une des trois dates à `NA` (D03g ; D02a sous `H`, relations R9 et R10) | segment de l'unité |
| `developpement_negatif` | index(survenance) > index(`date_dev`), y compris une survenance postérieure à l'arrêté (D02a sous `conserver`). *Erratum 1.1.1* : calculé seulement pour une unité sans refus de portée ligne sur `date_survenance`, `date_declaration`, `date_saisie` ou `date_ouverture` | segment de l'unité |
| `segment_inconnu` | Segment `NA`, vide ou blanc pour une règle sans libellé (`contrat`, `nature_contrat`, `ligne_activite`), d'une unité dont aucune colonne de clé n'est refusée ; aucune cause ne se calcule sur une valeur refusée (*erratum 1.1.1* ; *erratum 1.1.7*). *Erratum 1.1.8* (#256 ; visa 0d-1, M952 et M953) : un libellé de correspondance blanc est refusé au plan (`plan_invalide`). Aucun plan valide ne mène plus à ce motif par la règle `ligne_activite`. Une clé `nature_contrat` manquante ou blanche est refusée par la vue (motif du refus, portée maille ; *mesuré*). Le motif est gardé comme garde, sans repli, et testé par un appel direct de la fonction de reconstitution | maille |
| motif du refus de portée ligne sur une clé de maille | Valeur de clé refusée en portée ligne, pour une règle sans libellé, sur la ligne de clé d'une unité possible (contrat de l'unité, ou garantie souscrite de son dossier ; en v1, `contrats.nature_contrat`) ; `garanties_souscrites.code_garantie` relève de `garantie_non_determinee` (*erratum 1.1.7*, M933) | maille |
| `fenetre_vide` | A.4 | maille |

Une unité de segment `NA` rend toute la maille non déterminée : son segment est inconnu. *Erratum 1.1.7* (M933) : une valeur de clé refusée ne sert jamais d'étiquette de segment ; le segment de l'unité est inconnu et la maille est arrêtée sous le motif du refus (F5). *Mesuré* à la revue finale (base K, 2025-12-31, maille `nature_contrat`) : avant la correction, `deces/n/Xyz/nombres` (`hors_domaine`), `deces/n//nombres` (`chaine_vide`) et un triangle rendu sous `type_incompatible`, sans aucun motif ; pour le même refus, B2 arrête les trois postes `deces`.

**Unité hors fenêtre** (*erratum 1.1.1*, M910). Une unité dont la survenance est lue, non refusée et antérieure à la première période (A.4) est hors fenêtre : aucune cause de développement (`developpement_non_determine`, `developpement_negatif`, refus de portée ligne sur `date_declaration`, `date_saisie` ou `date_ouverture`) ne lui est appliquée, et elle reste comptée dans `hors_fenetre`. Les causes qui portent sur sa survenance (refus, `NA`) continuent d'arrêter, puisqu'elles empêchent de savoir qu'elle est hors fenêtre.

**Nature hors unité** (*erratum 1.1.8*, #251 ; visa 0d-1, M950 et M951). Un dossier est *hors nature* si la nature du sinistre qu'il vise (`dossiers.id_sinistre`) remplit quatre conditions :

- (i) elle est lue dans la vue : la ligne de `sinistres` est retenue et appariée par `apparier_cles()` ;
- (ii) elle n'est refusée en portée ligne sous aucun motif (`lignes_refus_ligne_vue(vue, "sinistres", "nature_sinistre")`) ;
- (iii) elle est renseignée (`cle_renseignee()`) ;
- (iv) elle n'appartient pas à `.NATURES_TRIANGLE` (`deces`, `iad`).

- **Règle.** Un dossier hors nature n'est compté dans aucune des deux sources du motif `garantie_non_determinee` : ni parmi les dossiers de `dossiers_garantie_invisible(vue, "triangle")` (A.6, point 3), ni dans le décompte des dossiers qui visent une garantie souscrite dont le code est refusé en portée ligne (*erratum 1.1.3*). Tout autre dossier de ces deux sources reste compté : nature `deces` ou `iad` ; nature refusée en portée ligne (la valeur refusée ne dit pas que le dossier n'est pas une unité : lecture existentielle de Kleene ; aucune cause ne se calcule sur une valeur refusée, *erratum 1.1.1*) ; sinistre hors de la vue.
- **Statut : résultat exact, dans la vue (F5).** A.1 exige une nature `deces` ou `iad`. Une nature lue et non refusée ne dépend ni de la garantie souscrite masquée, ni de la valeur vraie du code refusé : pour toute valeur de celles-ci, un dossier hors nature n'est donc pas une unité. Le compter arrêtait toute la maille sans qu'aucune unité possible soit en cause (*mesuré* ci-dessous). Les refus sont ceux de la vue : D10a (garantie incompatible avec la nature) ne se calcule ni sur un code refusé, ni sur une garantie souscrite non retenue, et la règle ne présume pas ce refus.
- **Nature manquante ou blanche.** La colonne est obligatoire (dictionnaire 1.6). La vue refuse en portée ligne une nature `NA` (`manquant_obligatoire`) et une nature vide ou blanche (`chaine_vide`) (*mesuré* sur SIK1 et sur SIK9). Ces dossiers relèvent donc du cas « nature refusée » et restent comptés. La condition (iii) est une garde, sans effet sur une vue conforme au dictionnaire.
- **Une seule implémentation.** Le prédicat est le complément de celui des unités possibles de A.6, point 2 (nature `deces` ou `iad`, ou nature refusée). Il est écrit une fois dans le module `triangle` et lu aux deux étapes. `dossiers_garantie_invisible()` (`donnees`) n'est pas modifiée : la nature n'est pas une condition d'unité des postes de B2 qui lisent ce service (`R/engagement.R:1167-1177`, `:1241`). Sur une même base, un poste de B2 peut donc rester arrêté quand le triangle est reconstitué (*mesuré* sur C1 plus DOK9 : `sinistres_declares_non_regles` et `provision_mathematique_temporaire_deces` arrêtés sous `hors_domaine`, total `arrete` ; triangle `ensemble` reconstitué à 5 unités). Ce n'est pas une divergence de règle : les unités diffèrent (A.1).
- **Aucune ligne de motif de plus** (M951). La nature refusée d'un dossier compté sous `garantie_non_determinee` n'ajoute pas de ligne : ce dossier n'est pas dans la population d'`etats_a_date()` (code lu autre que `deces`, ou garantie masquée) ; la cause de son refus figure au bilan de la vue (`refus_tables`) ; la maille est déjà arrêtée, en portée maille. Un dossier de code lu `deces` mais refusé appartient à `etats_a_date()` : les causes d'unité s'appliquent à lui comme à toute unité possible. *Mesuré* : avant comme après le filtre, une seule ligne.
- **Mesures** (consultation 0b-1 de B3b, R 4.3.3, `provie` installé depuis `git archive 1f8afc9`, filtre appliqué à une copie de la fonction, hors du dépôt). Base K au 2025-12-31, période `an`, maille `ensemble`. DOK9 : sinistre SIK9, copie de SIK1 déclarée le 2024-02-01, saisie le 2024-02-02, dossier ouvert le 2024-02-03, sur GSK9 (copie de GSC1, CTC1).

| Cas | Avant | Après |
|---|---|---|
| témoin : code de GSK9 `incapacite`, nature `arret_travail` | 10 unités, aucun motif | identique |
| code de GSK9 « ArretTravail » (`hors_domaine`), nature `arret_travail` | aucun triangle ; `garantie_non_determinee` (`garanties_souscrites`, `code_garantie`, segment NA, 1, DOK9) | 10 unités, aucun motif ; résultat `identical()` à celui de K, aux trois périodes |
| même code refusé, nature refusée (`hors_domaine`, `manquant_obligatoire`, `chaine_vide`) | `garantie_non_determinee` 1 (DOK9) | identique |
| même code refusé, nature `deces` (survenance 2024-01-20) ou `iad` | `garantie_non_determinee` 1 (DOK9) | identique |
| DOK9 et DOK10 (nature `deces`) sur GSK9 de code refusé | `garantie_non_determinee` 2 (DOK10;DOK9) | `garantie_non_determinee` 1 (DOK10) |
| GSK9 `incapacite`, d'effet au 2026-01-01 (invisible), D10b et D11b `conserver`, nature `arret_travail` | `garantie_non_determinee` (`dossiers`, `id_garantie_souscrite`, 1, DOK9) | 10 unités, aucun motif |
| même garantie invisible, nature refusée ; ou GSK9 `deces` (collège `cadres`), invisible, nature `deces` (survenance 2024-01-20, hors du doublon D01b de SIK1 ; *erratum 1.1.9*) | `garantie_non_determinee` 1 (DOK9) | identique |
| maille `nature_contrat`, code refusé, nature `arret_travail` | `garantie_non_determinee`, aucun triangle | `collectif_obligatoire` reconstitué, 10 unités |

Dix couples : résultats `identical()` avant et après, aux trois périodes, sous les mailles `ensemble`, `nature_contrat`, `contrat` et `ligne_activite` (libellé `prev`) ; aucun motif avant. Base K aux arrêtés 2023-12-31, 2024-12-31, 2025-01-01, 2025-06-30 et 2025-12-31 : `identical()`.

### A.8 Sort des défauts pour la famille `triangle` (Q-T4 (a), M884 ; Q-T5 (a), M885 ; Q-T6 (a), M886)

| Défaut | Lu par la reconstitution ? | Traitement déclaré et effet | Recommandation pour la famille `triangle` |
|---|---|---|---|
| **D01b** (`sinistres` : assuré, nature, survenance ; `dossiers` : sinistre, garantie souscrite) | oui, par la vue | `S` + `X` par famille. Sous `exclure`, seule la copie (ligne saisie après l'original, `R/donnees.R:5482`) est retirée, avec sa cascade. Sous `conserver`, la copie est comptée à ses propres dates : double compte, signalement cumulatif. *Mesuré* sur K + SIK6 : sous `exclure`, cellule (2023, 1) = 3 ; sous `conserver`, = 4. | `exclure` : le double compte place la copie en développement tardif et gonfle les facteurs. C'est le choix de J3 et J4. |
| **D02a** | oui | `X` par famille ou `H` (traitement unique). Sous `exclure`, l'unité n'est pas comptée. Sous `conserver`, elle est comptée à ses dates brutes, `developpement_negatif` si la survenance tombe après `date_dev` (*mesuré*, SIK7 : survenance 2024-04-02, `date_dev` 2024-03-30). Sous `H` : R8 et R9 donnent `survenance_non_determinee` ; R9 et R10 donnent `developpement_non_determine` ; R9 masque les deux dates (*mesuré*, `dates_inconnues_vue()` TRUE TRUE pour SIK7, deux motifs ; *erratum 1.1.1* : la version 1.0.0 rattachait cette mesure à R10) ; les autres relations ne touchent pas les colonnes lues. | `exclure`, que le dictionnaire propose lui-même pour cette famille. |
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
- **Un triangle par segment présent parmi les unités possibles** (A.6, A.7 : unités retenues, hors fenêtre comprises, et unités qui portent une cause). Un segment présent seulement par des unités hors fenêtre a un triangle `reconstitue` à cellules nulles, qui porte leur `hors_fenetre` ; un segment présent seulement par des unités arrêtées a un triangle `non_determine` ; la somme des `hors_fenetre$nombre` des segments égale celle du triangle `ensemble` quand tout segment est déterminé (*erratum 1.1.2* : la version 1.1.1 écrivait « unités comptées » ; l'emploi est inchangé). Les unités dont la clé n'est pas déterminée, pour les règles à libellé (`adherent`, `college`, `gestionnaire`, `secteur_activite`), forment le triangle du segment `segment_non_determine` du plan (M849) : jamais réparties, jamais exclues.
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

Les clés de maille sont dans `LECTURES_SEGMENTATION`, hors de cette constante (M849) ; leurs refus sont lus pour une règle sans libellé (A.6, point 1 ; A.7 ; *erratum 1.1.7*), ~~et les lignes de `lectures.csv` de B3b comprennent donc les colonnes de clé de la maille déclarée~~. *Erratum 1.1.10* (consultation 0b-3 de B3b ; ADR 0013, point 22, accepté M955 ; visa 0d-2, M981) : les clés de maille ne figurent pas dans `lectures.csv` : le catalogue est statique, et la maille se déclare au plan. Les lignes de la composante `nombre` du poste `tardifs` sont exactement celles de `LECTURES_TRIANGLE` (14 lignes, égalité gardée par un test). Le refus d'une colonne de clé d'une maille de règle sans libellé est lu par la famille `triangle`, qui arrête la maille (§ A.6, point 1, erratum 1.1.7), donc le poste par sa composante `nombre` (ADR 0013, point 8 (ii)), et non par le bilan. La lettre précédente aurait fait arrêter par le bilan un poste de maille `ensemble` sur un refus de `contrats.nature_contrat` (défaut mesuré en Bdr-r pour `contrats.gestionnaire`, ADR 0010, annotation (g) du 28 novembre 2026). Ne sont pas lus : `evenements`, `prestations`, `victimes`, `catastrophes`, `affiliations`, `assures`.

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

## B. Chain Ladder, écart-type de Mack et diagnostics (#247 ; M873, M878 ; contraintes F3, F4, F6)

### B.0 Objet, entrées et sources

Les fonctions sont pures, sans point, non exportées. Elles prennent un objet `triangle_reconstitue` de statut `reconstitue` (partie A, A.5). Elles ne lisent pas la vue, et leur nom ne porte ni grandeur ni garantie (ADR 0005, point 3). Deux fonctions :

- **`chain_ladder(triangle, queue)`**
  - Remplit `methodes$chain_ladder` : facteurs retenus, σ², ultimes, provisions, écarts-types de Mack, motifs et statuts.
  - `queue` est un argument obligatoire, sans valeur par défaut (B.3).
- **`diagnostiquer_triangle(triangle)`**
  - Remplit `facteurs_individuels` et `diagnostics` : résidus, test de corrélation, test calendaire.
  - Ne dépend pas de la queue.
  - Lit les facteurs et les σ² par le même calcul interne que `chain_ladder()`, une seule implémentation.

**Conventions** (celles de A.5). Les indices partent de 0. `n` est le nombre de périodes de survenance. `C[i, d]` est observée si i + d ≤ n − 1.

**Domaine du cumulé** (*erratum 1.1.4*, M922) : matrice numérique, NA exactement au-delà de la diagonale, cellules observées finies et ≥ 0 (entières pour `nombres`, A.5 ; réelles admises pour la future grandeur `paiements`). Tout autre cumulé est une erreur interne dans #247, la reconstitution des nombres ne pouvant le produire. Pour `paiements` (B3b), un cumulé négatif (recours, annulations) est un état des données : B3b lui donne un traitement déclaré (motif nommé ou défaut de données), jamais une erreur interne ni une correction ; un incrément négatif à cumulé positif reste admis (RAA, B.7). *Erratum 1.1.7* (constat m2, M934) : sur un cumulé de `nombres`, S_d, f_d et σ²_d sont toujours finis (borne : C ≤ 2³¹ − 1, base ≥ 1 sur les lignes positives ; résultat exact) ; sur un cumulé réel, admis par ce domaine pour la future grandeur `paiements`, un S_d, un f_d ou un σ²_d non fini est une erreur interne dans #247 (*mesuré* : cumulés égaux à 1e308, ou dispersés autour de 1e200) ; son traitement déclaré relève de B3b (#254).

Le facteur `f_d` relie le développement d à d + 1, pour d = 0 … n − 2. Il s'estime sur les lignes de base `B_d = {i : 0 ≤ i ≤ n − 2 − d}`. Ses libellés sont `"0-1"`, `"1-2"`, …

**Sources relues dans la consultation 0b-2** (PDF lus page par page, obtenus sur `casact.org`) :

| Référence | Soutient | Statut |
|---|---|---|
| Mack, T., « Distribution-free Calculation of the Standard Error of Chain Ladder Reserve Estimates », *ASTIN Bulletin* 23(2), 1993, p. 213-225 | (1) p. 214 ; f̂ p. 214 ; (2) p. 215 ; (3), σ̂² et σ̂²_{I−1} p. 217 ; th. 3 p. 217 ; décomposition processus / estimation p. 217 ; corollaire p. 220-221 ; tables 1 à 6 p. 221-224 ; limite à l'erreur de spécification p. 224 | **relu le 29/11/2026** (SHA-256 `fdeff441…a1f6faefa6`) |
| Mack, T., « The Standard Error of Chain Ladder Reserve Estimates: Recursive Calculation and Inclusion of a Tail Factor », *ASTIN Bulletin* 29(2), 1999, p. 361-366 | omission des termes où `C_ik` vaut 0 (p. 362) ; récursion (p. 363-364) ; queue (p. 364) ; tables 1 et 2 (p. 365-366) ; récursion du total (p. 366) | **relu le 29/11/2026** (SHA-256 `14c1fd9a…2f6810297`) |
| Mack, T., « Measuring the Variability of Chain Ladder Reserve Estimates », *CAS Forum*, printemps 1994, p. 101-182 | triangle RAA (p. 126) ; résidus (p. 125) ; σ², provisions et écarts-types (p. 130) ; annexe G, corrélation (p. 155-161) ; annexe H, effet calendaire (p. 162-168) | **relu le 29/11/2026** (SHA-256 `f20a3d7f…18b918b9823e6908829f9ae8f889f636e1a9da5`) |
| England et Verrall (2001, 2002) ; Dahms (2021, th. 5.3) : Chain Ladder reproduit par le Poisson surdispersé | — | **non relus**. Le recoupement B.7 est une **mesure**, pas une citation. |

**Coquilles constatées dans les sources** (*mesuré*) :
- Mack (1993), p. 221 : σ̂²₉/1000 est imprimé « 0.477 ». La formule de la p. 217 donne 0,446616550105353 (soit min(1,15²/0,447 ; 0,447)). La table 3 (80 % pour i = 2) n'est cohérente qu'avec 0,447 : on obtient 79,8 %, contre 82,5 % avec 0,477.
- Mack (1999), table 2 : Ĉ₂,₉ et Ĉ₄,₉ sont imprimés 4219 et 7698. Le calcul donne 4209,117 et 7688,163 (en milliers). La ligne Ĉ_i,ult de la même table (4420 et 8073 = 1,05 × 4209 et 1,05 × 7688) confirme le calcul.
- Mack (1999), p. 366 : ΣĈ_i,ult est imprimé « 48906 ». Le calcul donne 48 905,31 (arrondi 48905) ; la somme des arrondis de la ligne Ĉ_i,ult de la table 2 donne 48907. Le nombre imprimé est compatible avec 1,05 × Σ des Ĉ_i9 arrondis au millier, une fois corrigées les deux coquilles précédentes (1,05 × 46 577 = 48 905,85), ce que la source ne dit pas : écart d'arrondi de la source, non de la saisie (*erratum 1.1.4*, relu sur le PDF, M921).

### B.1 Estimateurs

**Facteurs (Mack 1993, p. 214 ; estimateur E1 ; Q-T10 (a), M890).** Avec `S_d = Σ_{i∈B_d} C[i,d]` :

```
f_d = Σ_{i∈B_d} C[i,d+1] / S_d        si S_d > 0
```

Si S_d = 0, f_d n'est pas défini (motif `somme_colonne_nulle`).

Toutes les lignes de base entrent dans la somme, y compris celles où `C[i,d] = 0`. La base de chaque facteur est rendue :
- `S_d` ;
- `m_d = #{i ∈ B_d : C[i,d] > 0}` ;
- `c_d = #{i ∈ B_d : C[i,d] = 0 < C[i,d+1]}`.

**Variances (Mack 1993, p. 217).** Pour d ≤ n − 3, si c_d = 0 et m_d ≥ 2 :

```
σ²_d = 1/(m_d − 1) · Σ_{i∈B_d, C[i,d]>0} (C[i,d+1] − f_d·C[i,d])² / C[i,d]
```

- **Statut : résultat exact (non-biais).** Le diviseur m_d − 1 remplace le n − d − 2 de la source (n − k − 1 en notation de la source, Mack 1999, p. 363, k = d + 1), soit |B_d| − 1, dès qu'une ligne de base est nulle (*erratum 1.1.6*, M931). Démonstration, sous (1) à (3) : conditionnellement aux colonnes 0 … d, une ligne nulle vérifie `C[i,d+1] = 0` presque sûrement par (1) et (3), et n'apporte aucun terme. On a donc E[Σ C_i(F_i − f̂)²] = m·σ² − σ² = (m − 1)·σ². Sans ligne nulle, la formule est celle de la source.
- Si m_d ≤ 1 et d ≤ n − 3 : σ²_d n'est pas défini (motif `variance_non_definie`).

**Dernier terme, d = n − 2 (une seule ligne de base ; Q-T13 (a), M893).** Règle de Mack (1993, p. 217) :

```
σ²_{n−2} = min(σ⁴_{n−3}/σ²_{n−4} ; σ²_{n−4} ; σ²_{n−3})
```

- Convention : σ²_{n−2} = 0 si σ²_{n−4} = 0. Le minimum d'un réel positif ou nul (ou de +∞) et de 0 vaut 0. Sans cette convention, 0/0 rendrait NaN.
- La règle exige n ≥ 4 et σ²_{n−3}, σ²_{n−4} estimés ; sinon motif `extrapolation_impossible`.
- Seul ce terme est extrapolé. Une colonne intérieure sans variance reste non définie.

**Ultimes et provisions.**
- Récursion de la source (Mack 1999, p. 361) : `Ĉ[i, n−1−i] = C[i, n−1−i]` puis `Ĉ[i,d+1] = Ĉ[i,d]·f_d`, de gauche à droite (l'ordre fixe les bits). Ensuite `Ĉ_i^ult = Ĉ[i,n−1]·f_ult` et `R_i = Ĉ_i^ult − C[i, n−1−i]`.
- **Diagonale nulle** (`C[i, n−1−i] = 0`) : Ĉ_i^ult = 0 et R_i = 0, **quels que soient les facteurs**, même non définis. C'est un résultat exact sous la structure multiplicative : f_d > 0 fini (Mack 1993, p. 214). Aucun facteur n'est lu. Signalement non bloquant `diagonale_nulle` : la méthode ne prévoit, par construction, aucun tardif pour cette survenance (recensement, § 3.4 : Bornhuetter-Ferguson pour les survenances récentes).
- **Total** : `somme_montants(R_0 … R_{n−1})$montant` (F3), seulement si toutes les R_i sont déterminées ; sinon motif `provision_non_determinee`. Le prédicat `non_fini` rend le motif `montant_non_fini` (M844).

**Erreur de prédiction.** Mack (1993), th. 3 et corollaire, calculée par la récursion de Mack (1999, p. 363-364 et 366). Celle-ci ne divise jamais par Ĉ[i,d], qui peut être nul (le terme Ĉ²·σ²/Ĉ s'écrit Ĉ·σ²).

Par survenance, en partant de P = E = 0 sur la diagonale, pour d = n−1−i … n−2 :

```
P_{d+1} = Ĉ[i,d]·σ²_d + P_d·f_d²
E_{d+1} = Ĉ[i,d]²·σ²_d / S_d + E_d·f_d²
```

puis, pour la queue :

```
P_ult = Ĉ[i,n−1]·σ²_ult + P_{n−1}·f_ult²
E_ult = Ĉ[i,n−1]²·s²_ult + E_{n−1}·f_ult²
```

- `ecart_type_i = √(P_ult + E_ult)`. La partie processus vaut √P_ult, la partie estimation √E_ult (Mack 1993, p. 217 : mse = Var(C|D) + (E(C|D) − Ĉ)², E2.25).
- Un terme dont Ĉ[i,d] = 0 est nul et ne lit pas σ²_d.

Pour le total (covariances comprises, Mack 1999, p. 366, prolongée à la queue), avec `A_d = {i ≥ n−1−d}` et T_0 = 0 :

```
T_{d+1} = T_d·f_d² + σ²_d·Σ_{A_d} Ĉ[i,d] + (σ²_d/S_d)·(Σ_{A_d} Ĉ[i,d])²
T_ult   = T_{n−1}·f_ult² + σ²_ult·Σ_i Ĉ[i,n−1] + s²_ult·(Σ_i Ĉ[i,n−1])²
```

- Parties totales par deux récursions séparées (*erratum 1.1.4*, M925) : TP_{d+1} = TP_d·f_d² + σ²_d·Σ_{A_d} Ĉ[i,d] ; TE_{d+1} = TE_d·f_d² + (σ²_d/S_d)·(Σ_{A_d} Ĉ[i,d])² ; TP_ult = TP_{n−1}·f_ult² + σ²_ult·Σ_i Ĉ[i,n−1] ; TE_ult = TE_{n−1}·f_ult² + s²_ult·(Σ_i Ĉ[i,n−1])². T = TP + TE et TP = Σ_i P_i sont des identités exactes ; `ecart_type_total = √(TP_ult + TE_ult)`, parts √TP_ult et √TE_ult. La différence T_ult − Σ P_i, qu'un arrondi peut rendre négative (NaN), n'est pas calculée. *Mesuré* sur RAA : 3,8e-16 et 7,2e-16 ; les parts diffèrent de √(Σ P_i) et √(T_ult − Σ P_i) au dernier chiffre (24 919,962231291793 contre …796).

Identités *mesurées* :
- Sans queue, la récursion égale le corollaire de Mack (1993, p. 220-221) : sur Taylor-Ashe, 2 447 094,86083466 contre 2 447 094,86083467, écart relatif 1,9e-16.
- La décomposition égale `Mack.ProcessRisk`, `Mack.ParameterRisk`, `Total.ProcessRisk` et `Total.ParameterRisk` de `ChainLadder` à 2,3e-14 près (Taylor-Ashe et RAA).

**Ce que l'écart-type mesure (E2.25).** L'erreur d'estimation plus l'aléa de processus, sous le modèle de Mack. Il ne mesure ni l'erreur de modèle (Mack 1993, p. 224 : « not the specification error ») ni une erreur de simulation (il n'y a pas de simulation).

### B.2 Cellule nulle suivie d'une cellule positive (Q-T10 (a), M890)

Une cellule `C[i,d] = 0 < C[i,d+1]` est un événement de probabilité nulle sous le modèle de Mack. Par (1), E(C[i,d+1] | C[i,d] = 0) = 0 ; par (3), sa variance est σ²·0 = 0. C'est un **résultat exact** : le modèle est contredit par les données.

Le terme correspondant de σ²_d vaut (C[i,d+1] − 0)²/0 = +∞.

Règle :
- (i) Le facteur reste l'estimateur E1 de Mack (1993, p. 214). Il est reproduit par le Poisson surdispersé (B.7), modèle que cette cellule ne contredit pas.
- (ii) **L'écart-type de Mack de toutes les survenances et le total sont non déterminés** (motif `hypothese_mack_contredite`, cellules listées).
- (iii) Les cellules sont rendues comme diagnostic (B.6).

**Deux lectures de la source, tranchées par le mainteneur (M890).**
- Mack (1993, p. 214) écrit f̂ = Σ C_{j,k+1}/Σ C_{jk}, sans exception (E1, retenue).
- Mack (1999, p. 362) dit, pour α quelconque : « in case C_ik^α = 0, the corresponding two summands should be omitted » (E2 : la ligne sort du numérateur et du dénominateur ; écartée).

Effet mesuré :

| Triangle | E1 | E2 |
|---|---|---|
| J2 (tronqué en tête) | f₀ = 3, provision 2 | f₀ = 1, provision 0 |
| Cas construit T3 (ci-dessous) | f₀ = 2, provision 3 | f₀ = 1,5, provision 1,5 |

T3 :
```
0 2 2
4 6
3
```

E1 seule égale `glm` (B.7, écart de 1,5e-16 sur T3).

### B.3 Facteur de queue (Q-T12 (a), M892)

**Argument.** `queue = list(facteur, ecart_type_estimation, sigma)`, notés f_ult, s_ult et σ_ult (Mack 1999, p. 364).
- Les trois éléments sont obligatoires, sans valeur par défaut.
- Contraintes : f_ult fini > 0 ; s_ult ≥ 0 ; σ_ult ≥ 0, finis.
- Toute autre valeur est une erreur interne : la validation du plan relève de B3b, qui pourra restreindre f_ult ≥ 1 pour `nombres`.
- σ_ult est déclaré directement. Mack le déduit de s.e.(F_{3,ult})·√Ĉ_{3,n} = 71,0 (p. 365).

**Effet sur les ultimes.**
- Ĉ_i^ult = Ĉ[i,n−1]·f_ult pour toute survenance, y compris entièrement développée : son ultime vaut sa dernière diagonale × f_ult (critère 5 de #247).
- *Mesuré* sur V1 tronqué avec la queue (1,02 ; 0,01 ; 0,2) : survenance 2017, ultime 1,02, provision 0,02.

**Effet sur l'erreur.** Termes de queue de B.1.
- Déclarer s_ult = σ_ult = 0 est l'**exclusion déclarée** de l'incertitude de la queue : l'écart-type est celui de Mack (1993) multiplié par f_ult.
- Avec f_ult = 1 et des écarts nuls, on retrouve exactement Mack (1993) : *mesuré* identique.
- **Statut de la queue et de ses deux écarts-types : jugement d'expert** (Mack 1999, p. 362 : « the final tail factor is the result of the personal assessment »). Recensement, Q11.

### B.4 Diagonale partielle (Q-T14 (a), M894)

Si `arrete_fin_de_periode = FALSE`, la dernière diagonale est observée à un âge plus court que les autres cellules de sa colonne. Elle biaise le dernier facteur de chaque colonne et la projection.

Règle :
- Chain Ladder, l'écart-type, les résidus et les deux tests rendent le motif **`diagonale_partielle`**, sans calcul.
- `facteurs_individuels` est rendu ; les cellules dont le numérateur est sur la dernière diagonale (i + d + 1 = n − 1) portent la cause `diagonale_partielle` ; leur valeur reste celle de la définition (C[i,d+1]/C[i,d], NA si C[i,d] = 0), seule la cause change : ce sont des observations exactes à un âge plus court, rendues sans correction (*erratum 1.1.4*, M919).
- Le triangle reconstitué reste rendu (A.3, exact).

Cas : C2, C4, et K à 2025-01-01.

### B.5 Liste fermée des cas dégénérés et motifs (Q-T11 (a), M891)

Chaque grandeur non déterminée vaut `NA_real_` et porte **exactement un** motif. Jamais `NaN`, jamais `Inf`, jamais un facteur de 1 d'office (F4).

**Priorité des motifs** (*erratum 1.1.4*, M916, M917). Un élément de grandeur (un facteur, un σ², une survenance, un total) porte un seul motif, le premier applicable :
- f_d : 3 ;
- σ²_d : 3 > 7 > 8 (d ≤ n − 3) ; 3 > 9 (d = n − 2). Le motif de σ²_d est porté même si aucune survenance ne le lit (grandeur `sigma2`, portée `colonne`) ; la condition « lu par une survenance avec Ĉ > 0 » des motifs 8 et 9 ne vaut que pour l'écart-type ;
- ultime et provision de la survenance : 4 > 6 ;
- écart-type de la survenance et ses parts : 7 > 4 > 8 > 9 > 6 (le motif 4 reste lisible sur les lignes `ultimes` et `provision`) ;
- provision totale : 5 > 6 ;
- écart-type total : 7 > 10 > 6. Les motifs 4, 8 et 9 ne touchent le total qu'à travers le motif 10 (survenances listées) : le total ne lit σ²_d que si une survenance de A_d a Ĉ[i,d] > 0.

**Portée des motifs des totaux** (*erratum 1.1.5*, M927). Les motifs 5 et 10 ont la portée `survenance` (survenances en cause listées). Le motif 6 de la provision totale a la portée `survenance` quand une ou plusieurs provisions de survenance ne sont pas finies (ces survenances, elles-mêmes en motif 6, sont listées), et la portée `triangle` quand toutes sont finies et que seule leur somme commune ne l'est pas (`somme_montants()$non_fini`). Le motif 6 de l'écart-type total a la portée `triangle` : TP_ult ou TE_ult n'est pas fini alors que tout écart-type de survenance est déterminé (sinon motif 10). Une survenance en motif 6 rend la provision totale en motif 6, non en motif 5 : ce dernier est réservé aux survenances en motif 4.

`motifs` est un `data.frame` (`motif`, `grandeur`, `portee` ∈ {`triangle`, `colonne`, `survenance`, `cellule`}, `elements` : libellés en tri radix). Les signalements sont à part et ne bloquent rien.

| # | Motif | Condition | Grandeurs touchées |
|---|---|---|---|
| 1 | `triangle_non_determine` | statut `non_determine` (A.7) | tout |
| 2 | `diagonale_partielle` | B.4 | méthode, résidus, tests |
| 3 | `somme_colonne_nulle` | S_d = 0 | f_d, σ²_d |
| 4 | `facteur_non_defini` | survenance à diagonale > 0 dont la projection lit un f_d non défini | ultime, provision, écart-type de la survenance |
| 5 | `provision_non_determinee` | une survenance en 4 | provision totale |
| 6 | `montant_non_fini` | valeur non finie en double précision : `somme_montants()$non_fini`, ou débordement dans la projection (Ĉ[i,d] non fini pour d ≤ n − 1, ou Ĉ_i^ult = Ĉ[i,n−1]·f_ult non fini, survenance entièrement développée comprise ; la provision d'un ultime fini est finie) ou dans l'erreur (P, E, TP ou TE non fini) (*erratum 1.1.4*, M923 ; *erratum 1.1.5*, M926) | ultime, provision et écart-type de la survenance ; provision totale ; écart-type total |
| 7 | `hypothese_mack_contredite` | une cellule (B.2) | tous les écarts-types et le total |
| 8 | `variance_non_definie` | m_d ≤ 1 pour d ≤ n − 3, lu par une survenance avec Ĉ[i,d] > 0 | écart-type de la survenance, total |
| 9 | `extrapolation_impossible` | σ²_{n−2} non extrapolable (n < 4, ou σ²_{n−3} ou σ²_{n−4} non estimé), lu par une survenance avec Ĉ > 0 | idem |
| 10 | `ecart_type_non_determine` | un écart-type de survenance non déterminé | écart-type total |
| 11 | `diagnostic_triangle_trop_court` | n < 4 (corrélation), n < 3 (calendaire) | test |
| 12 | `aucune_paire_informative` | aucun T_d défini (B.6) | test de corrélation |
| 13 | `aucune_diagonale_informative` | aucune diagonale avec L + S ≥ 2, ou variance totale nulle | test calendaire |

Sur le domaine des nombres (A.5), un débordement n'est jamais une erreur interne : un triangle de nombres valide l'atteint (*mesuré* par le package et par un calcul indépendant, sur le triangle dont la ligne i, comptée à partir de 1, vaut 1 jusqu'à la colonne n − i puis 10⁵ sur la diagonale, queue (1, 0, 0) : n = 60, ultimes finis, écart-type en motif 6 pour 21 survenances, dont 20 où un Ĉ[i,d]² n'est pas fini et une (s040) où seule l'accumulation E·f_d² déborde au dernier pas ; n = 120, Ĉ non fini pour 32 survenances (ultime, provision et écart-type en motif 6), écart-type en motif 6 pour 81 ; plus petits n : 41 pour l'écart-type, 90 pour l'ultime) (*erratum 1.1.4*, M923 ; *erratum 1.1.5*, M928). Pour un cumulé réel, voir B.0 (*erratum 1.1.7*, M934).

Motifs 1 et 2 (*erratum 1.1.4*, M918) : dans `methodes$chain_ladder`, une ligne, grandeur `tout`, portée `triangle`, toutes les grandeurs à NA, base des facteurs (S_d, m_d, c_d) comprise (« sans calcul ») ; dans `diagnostics`, motif 1 : une ligne `tout` (valeurs et causes des facteurs individuels à `NULL`) ; motif 2 : une ligne par grandeur refusée (`residus`, `correlation`, `calendaire`), les facteurs individuels étant rendus (§ B.4).

Signalements :
- `diagonale_nulle` (B.1) ;
- `facteur_sur_une_survenance` (m_d = 1 : le facteur est un seul rapport observé, sa variance n'est pas estimable).

Il n'y a **pas de seuil de volume** : « Aucun seuil de volume : la puissance se mesure » (recensement, § 3.4 ; E2.3). Le volume de chaque facteur est rendu par (S_d, m_d, c_d).

Triangle à une survenance (n = 1) : défini. L'ultime vaut C × f_ult ; l'erreur ne comprend que les termes de queue.

**Effet de la règle de lecture.** Une survenance à diagonale nulle, ou entièrement développée, ne lit aucun f_d ni σ²_d. *Mesuré* sur C1 tronqué (2 × 2) : écarts-types 0 bien que `extrapolation_impossible` s'applique à σ²₀.

**Survenances de tête sans unité (M891).** Le motif est strict dans #247 : aucune troncature automatique ; le remède du poste est renvoyé à B3b.

**Motifs mesurés sur les triangles de la partie A** (annuels, maille `ensemble`, queue (1, 0, 0) ; même résultat sous E1 et E2 pour les facteurs non définis). Les numéros de motifs sont ceux du tableau ci-dessus.

| Triangle | Facteurs non définis (3) | Survenances en 4 | `diagonale_nulle` | Cellules B.2 (7) | Autres |
|---|---|---|---|---|---|
| J1 = J3 | `5-6`, `6-7` (base : 2018, 2019 nulles) | 2020, 2021, 2024 | 2018, 2019, 2022, 2023, 2025 | (2020, `0-1`) | f₀ = 2 (S₀ = 2, m₀ = 2) ; `4-5` : m = 1, motif 8 |
| J2 = J4 | `4-5`, `5-6` | 2020, 2021, 2024 | 2018, 2019, 2022, 2023 | (2020, `0-1`) | f₀ = 3 (S₀ = 1, m₀ = 1) : `facteur_sur_une_survenance` |
| C1 = C3 | `1-2` à `7-8` | 2024 | 8 lignes | aucune | f₀ = 1 (m₀ = 1) |
| C2 = C4 | — | — | — | — | motif 2 seul |
| V1 | `8-9` (base : 2016 seule, nulle) | 2017 à 2025 (9) | 2016 | aucune | σ²₀ = 0,0942028985507247 ; σ²₁ à σ²₆ = 0 ; `7-8` : m = 1, motif 8 |
| V2 | `7-8` | 2017 à 2024 (8) | 2016 | aucune | σ²₀ = 0,101851851851852 ; `6-7` : motif 8 |
| K (2025-12-31) | `2-3` à `7-8` | 2023, 2024 | 7 lignes | (2023, `0-1`) | f₀ = 2, f₁ = 1 (E1) ; f₀ = 1,4 sous E2 |
| K (2024-12-31) | `0-1` à `6-7` | 2023, 2024 | 6 lignes | (2023, `0-1`) | — |
| K (2025-01-01) | — | — | — | — | motif 2 seul |

En trimestriel et en mensuel (V1, depuis le placement de A.12.2), *mesuré* :

| | n | Têtes vides | Facteurs non définis | Cellules B.2 | Variances intérieures non définies | Survenances en 4 | `diagonale_nulle` |
|---|---|---|---|---|---|---|---|
| Trimestriel | 40 | 4 | 4 (d = 35 à 38) | 5 (colonne `0-1`) | 5 (d = 30 à 34) | 23 | 17 |
| Mensuel | 120 | 12 | 12 (d = 107 à 118) | 19 (colonnes d = 0, 1, 5) | 15 | 26 | 94 |

**Constat** : sur les dix couples, aux trois périodes, chaque facteur non défini vient des survenances de tête sans unité. Une fois ces lignes retirées, aucun facteur n'est non défini (*mesuré*), sauf K à 2024-12-31 : la ligne 2023 vaut `0 3`, donc S₀ = 0.

### B.6 Diagnostics (définitions et statuts ; Q-T15 (a), M895 ; Q-T17 (a), M897)

| Diagnostic | Définition | Loi de référence | Statut |
|---|---|---|---|
| **Facteurs individuels** | `F[i,d] = C[i,d+1]/C[i,d]` si C[i,d] > 0 ; causes par cellule : `observe`, `non_observe`, `base_nulle` (0 → 0), `base_nulle_puis_positive` (0 → > 0), `diagonale_partielle` | aucune | résultat exact |
| **Résidus** | `r[i,d] = (C[i,d+1] − f_d·C[i,d]) / √C[i,d]` (Mack 1994, p. 125, « Plot 1 ») ; résidu standardisé r/σ_d si σ²_d est estimé (origine `estime`) et > 0, jamais avec le σ²_{n−2} extrapolé : sa colonne n'a qu'une ligne de base, dont le résidu vaut 0 en arithmétique exacte (f_{n−2} = C[0,n−1]/C[0,n−2]) ; le quotient d'un bruit d'arrondi (jusqu'à 4,9e-13, *mesuré*) par un σ jugé (§ B.8) n'aurait ni sens ni le statut exact. Causes : celles de F, plus `facteur_non_defini`, `variance_extrapolee` (prioritaire sur `variance_nulle`), `variance_nulle`, `variance_non_definie` (*erratum 1.1.4*, M915) | aucune : diagnostic graphique, pas un test | résultat exact |
| **Corrélation des facteurs successifs** (Mack 1994, annexe G, p. 155-161) | Pour d = 1 … n − 3 (k = d + 1 de la source) : paires i ≤ n − 2 − d où F[i,d−1] et F[i,d] sont définis (m paires), rangs moyens, T_d = corrélation de Pearson des rangs (égale à (G4) sans ex aequo). T_d est défini si m ≥ 2 et si aucun des deux vecteurs de rangs n'est constant. Poids m − 1. `T = Σ(m−1)T_d / Σ(m−1)`, `Var(T) = 1/Σ(m−1)` (égal à (G5) et (G6) sans ex aequo). Rendus : T, Var(T), u = T/√Var(T), bornes ±z₀,₇₅·√Var(T) au niveau nominal de 50 % de la source | sous H₀ (indépendance par permutation), E(T_d) = 0 et Var(T_d) = 1/(m − 1) exactement pour la corrélation de Pearson de deux vecteurs fixés dont l'un est permuté, avec ou sans ex aequo ; T supposé normal (p. 159) | **asymptotique**. La source parle de test « approximatif », d'indépendance plutôt que de non-corrélation, et de normalité de T_k pour I − k ≥ 10. Fausse alarme nominale 50 % (choix de Mack). Mack arrondit z₀,₇₅ à 0,67 ; l'outil prend le quantile exact. |
| **Effet calendaire** (Mack 1994, annexe H, p. 162-168) | Colonnes d = 0 … n − 3 (la colonne n − 2, à un élément, est éliminée comme chez Mack) : facteurs définis, médiane ; L = strictement au-dessus, S = strictement au-dessous, égaux à la médiane éliminés (généralise l'élimination de l'élément médian d'un effectif impair). Diagonale t = i + d + 1 (j de la source) retenue si L_t + S_t ≥ 2. Z_t = min(L_t, S_t), Z = ΣZ_t, E et Var par sommation exacte de la loi binomiale (N_t, ½) (égales à (H1) et (H2)). Rendus : Z, E(Z), Var(Z), u = (Z − E)/√Var, bornes E ± z₀,₉₇₅·√Var | binomiale (½) par diagonale, normalité de Z (p. 165-166) | **asymptotique**. Approximation de la loi nulle : les étiquettes d'une colonne sont exactement moitié-moitié, d'où « (almost) uncorrelated » (p. 165). Cette approximation est dégradée par les ex aequo. Fausse alarme nominale 5 % ; Mack arrondit z₀,₉₇₅ à 2 ; l'outil prend le quantile exact. |

**Tables rendues** (*erratum 1.1.4*, M920) : `correlation$paires` liste, dès que n ≥ 4, toutes les paires de colonnes d = 1 … n − 3 (m et T_d, NA si non défini) ; `calendaire$diagonales` liste les seules diagonales retenues (L_t + S_t ≥ 2 : L, S, N, Z, E, Var), une diagonale écartée apportant Z = E = Var = 0 ; elle vaut `NULL` sous le motif 13.

L'outil rend les statistiques et leurs bornes. Il ne rend **aucun verdict** de suffisance.

**Changement de gestion** (M897) : non retenu dans #247.
- Il lirait `contrats.gestionnaire` et `contrats.date_debut_gestion` (dictionnaire, § 8, ligne des tardifs). Ces colonnes ne sont ni dans `LECTURES_TRIANGLE` (A.10) ni dans l'objet : #247 ne lit que l'objet.
- Le test calendaire en est le diagnostic générique (Mack 1994, p. 162 : « major changes in claims handling »). La segmentation par `gestionnaire` existe déjà (A.9).
- Renvoyé à 0b-3, point (vi), et à B3b.

**Diagnostics mesurés** :

| Triangle | Corrélation | Calendaire |
|---|---|---|
| V1, V2, K, J1, C1 (annuels) | `aucune_paire_informative` | `aucune_diagonale_informative` |
| V1 trimestriel | T = 0,53748384988657, Var = 1/15 (une paire de colonnes, 16 paires) | `aucune_diagonale_informative` |
| V1 mensuel | T = −0,0454545454545455, Var = 1/22 | `aucune_diagonale_informative` |
| Taylor-Ashe | T = −0,163605442176871, Var = 1/28 | Z = 12, E = 12,5, Var = 3,345703125 |
| RAA | voir B.10 | voir B.10 |

Sur les triangles de nombres, les deux tests sont presque toujours non informatifs. C'est un résultat, pas un défaut.

### B.7 Recoupement en CI par `stats::glm(family = quasipoisson)` (Q-T18 (a), M898)

**Ce qui est recoupé.** Les provisions par survenance et la provision totale de Chain Ladder E1 (donc les ultimes), avec la queue (1, 0, 0). Il ne recoupe ni les σ² ni l'écart-type de Mack : le paramètre de dispersion du Poisson surdispersé n'est pas σ².

**Montage.**
- Incréments observés.
- **Lignes et colonnes de total observé nul retirées** de l'ajustement, leurs incréments futurs valant 0. C'est un résultat exact : le maximum de vraisemblance du paramètre de ligne ou de colonne est à la frontière (0), où les cellules nulles n'apportent rien. Chain Ladder E1 donne alors un facteur exactement 1 (colonne sans incrément), ou un ultime 0 (ligne nulle).
- Formule `y ~ factor(i) + factor(j)`, avec `glm.control(epsilon = 1e-12, maxit = 100)`.
- Applicable seulement si Chain Ladder est déterminé pour toute survenance et si aucun incrément n'est négatif. Le Poisson surdispersé refuse un incrément négatif : « negative values not allowed for the 'quasiPoisson' family », *mesuré* ; RAA en a un en (2, 7).

**Tolérance.** Mixte, ε = 1e-10 : celle de l'ADR 0011, point 8. Aucun autre seuil n'est demandé, donc pas d'annotation de l'ADR.
- **Statut : seuil déclaré, jugement d'expert.**
- *Mesuré* : écart mixte maximal par survenance de 1,07e-14 (Mortgage) avec ε_glm = 1e-12. Avec l'ε par défaut (1e-8), l'écart atteint 5,02e-9 (Mortgage) et 1,5e-10 (Taylor-Ashe) : le seuil serait franchi. L'`epsilon` fait donc partie de la déclaration du test.
- Itérations : 4 à 8 ; convergence atteinte ; aucun avertissement sous `options(warn = 2)`.

**Triangles du recoupement** (tous *mesurés*) :

| Triangle | Écart mixte maximal |
|---|---|
| Taylor-Ashe | 3,8e-15 |
| V1 tronqué | 5,6e-17 |
| J2 tronqué (provision 2) | 0 |
| T3 (cellule B.2) | 1,5e-16 |

E2 ne passerait pas sur J2 et T3.

### B.8 Statut de chaque grandeur (F6 : fixé ici, jamais déduit par le code ; Q-T16 (a), M896)

Codes de `STATUTS_RESULTAT_B2`, étendus à la liste d'E2.25.

| Grandeur | Statut |
|---|---|
| `facteurs_retenus`, base (S_d, m_d, c_d) | `exact` |
| σ²_d estimés | `exact` (valeur de l'estimateur sans biais) |
| σ²_{n−2} extrapolé | `jugement_expert` (règle d'extrapolation, Mack 1993, p. 217 : « for instance ») |
| `ultimes`, `provision` par survenance, `provision_totale` | `exact` (calcul de l'estimateur sous la queue déclarée ; recensement, § 3.4 : « Montant exact (estimateur) ») |
| `queue` (f_ult, s_ult, σ_ult) | `jugement_expert` |
| `ecart_type` (survenance, total, parts processus et estimation) | `approximation_numerique`, qualifiée « approximation sous le modèle de Mack » (E2.15 ; Mack 1993, p. 219 : S_k² remplacé par E(S_k²∣B_k)) |
| facteurs individuels, résidus | `exact` |
| tests de corrélation et calendaire (statistique, moments, bornes) | `asymptotique` |

### B.9 Contre-vérification hors CI : `tests/contre_verification/b3_chainladder.R` (M898)

**Triangles publiés retenus.** Valeurs lues sur la source ; leur saisie est `identical()` aux jeux de `ChainLadder` 0.2.21, *mesuré*.

1. **RAA**, Mack (1994), p. 126 : triangle principal. Tout est publié : facteurs, σ² (p. 130), provisions et écarts-types (p. 130), tests G et H (p. 160-161, 167).
2. **Taylor-Ashe**, Mack (1993), table 1, p. 221 ; résultats publiés tables 2 et 3.
3. **Mortgage** (Sanders 1990), Mack (1993), table 4, p. 223, tables 5 et 6 ; **queue** de Mack (1999), tables 1 et 2 : f_ult = 1,05, s_ult = 0,02, σ_ult = 71,0.

**Plan du script** (même forme que `b2_lifecontingencies.R`) :
- Lancé à la main, sur ordre du mainteneur. Imprime la version de R, la version de `ChainLadder` et la date. Refuse de tourner sans le package.
- `MackChainLadder(T, est.sigma = "Mack")`, avec `alpha = 1`, poids 1, sans queue : le défaut de `ChainLadder` est `"log-linear"`, qu'il faut écarter.
- Imprime à 15 chiffres : f, σ², ultimes, IBNR, `Mack.S.E`, `Mack.ProcessRisk`, `Mack.ParameterRisk` (dernière colonne), `Total.Mack.S.E`, et dernières valeurs de `Total.ProcessRisk` et `Total.ParameterRisk`.
- Mortgage avec `tail = 1.05, tail.se = 0.02, tail.sigma = 71`.
- `dfCorTest()` et `cyEffTest()` sur RAA et Taylor-Ashe. Comparer T, Var, Z, E et Var, **pas** `Range` : `cyEffTest` prend 1,96 (8,97 ; 16,78), là où Mack prend 2 (8,886 ; 16,864).
- Imprime les valeurs publiées arrondies et vérifie l'arrondi. Les coquilles de B.0 sont signalées dans l'en-tête.
- Les valeurs imprimées sont écrites en dur dans `tests/unitaires/triangle.R`, avec versions et date, et comparées à 1e-10 mixte.

**Installation constatée sous R 4.3.3.**
- `ChainLadder` 0.2.21 exige `Deriv` pris dans l'archive CRAN (4.1.6) : la version courante exige R ≥ 4.5. Il faut aussi `gfortran`, une BLAS et les paquets recommandés (`Matrix` 1.6.5, `MASS` 7.3-60.0.1).
- 91 dépendances récursives, **dont aucune n'est `rJava`** (*mesuré*).
- `ChainLadder` échoue sur un triangle à cellule nulle (« NA/NaN/Inf in 'x' » sur V1, K, J1). Sur V1 tronqué, il rend des σ² de 1e-31 au lieu de 0. Avec une queue, il échoue (`tail_SE`, « NA/NaN/Inf in 'y' »). `cyEffTest` rend Z = 0, intervalle (0 ; 0) et « FALSE » sur T3, ce qui est un repli. Il ne sert donc qu'aux triangles publiés.

**Accord mesuré entre l'implémentation indépendante de la consultation et `ChainLadder`** (écarts relatifs maximaux) :

| | f | σ² | provisions | écarts-types | total |
|---|---|---|---|---|---|
| Taylor-Ashe | 5,6e-16 | 2,1e-14 | 3,4e-15 | 1,0e-14 | 0 |
| RAA | 3,3e-16 | 4,7e-14 | 5,9e-15 | 2,3e-14 | 7,8e-16 |
| Mortgage | 2,2e-16 | 2,2e-14 | 1,0e-14 | 1,1e-14 | 7,8e-16 |
| Mortgage avec queue | — | — | ultimes 7,8e-16 | 2,3e-15 | identique : 4 053 667,66802943 |

### B.10 Cas à valeurs en dur (R 4.3.3, implémentation indépendante, à 1e-10 mixte)

**P1 — RAA** (Mack 1994, p. 130 ; publié entre parenthèses).
- f = 2,99935865133538 ; 1,62352275375345 ; 1,27088811503565 ; 1,17167463308837 ; 1,11338488620646 ; 1,04193463791101 ; 1,03326355378938 ; 1,01693648100756 ; 1,00921658986175.
- σ² = 27883,4793940436 (27883) ; 1108,52628613301 (1109) ; 691,442784577115 ; 61,2299953904417 ; 119,439053990895 ; 40,8198626850883 ; 1,34342546562452 ; 7,88320371458798 ; extrapolé 1,34342546562452 (1,34).
- Provisions = 0 ; 153,953917050691 (154) ; 617,37092381492 ; 1636,1421634209 ; 2746,73634342221 ; 3649,10318399638 ; 5435,30259029518 ; 10907,1925095074 ; 10649,9841007021 ; 16339,4425290004 ; total 52135,2282612102 (52135).
- Écarts-types = 0 ; 206,220059401115 (206) ; 623,376672631966 ; 747,175225081493 ; 1469,45714958943 ; 2001,85693093185 ; 2209,24209364208 ; 5357,86929769708 ; 6333,16586573636 ; 24566,2879109896 (24566) ; total 26909,0111556437 (26909).
- Parts totales : processus 24919,9622312918 ; estimation 10153,3424922803.
- Corrélation : T_d = 4/21, −9/28, 3/7, −1/5, 2/5, −1/2, 1 (p. 161) ; T = 0,0695578231292517 (0,070) ; Var = 1/28 ; borne à 50 % : 0,127466 (0,127).
- Calendaire : table de la p. 167 reproduite ligne à ligne ; Z = 14, E = 12,875, Var = 3,978515625.

**P2 — Taylor-Ashe** (Mack 1993, tables 2 et 3).
- Total 18 680 855,6119243 (18681 en milliers) ; écart-type total 2 447 094,86083466 (13 %) ; ligne 2 : 94 633,81 (95), 79,8 % (80 %).
- σ² : 160280,327480487 … dernier terme 446,616550105353 (coquille de la source, B.0).

**P3 — Mortgage**, sans queue (tables 5 et 6) puis avec queue (Mack 1999, table 2).
- Sans queue : total 14 546 730,1444695 (14547) ; écart-type total 3 728 870,2412578 (26 %).
- Avec queue (1,05 ; 0,02 ; 71) :
  - ultimes 2 047 610,25 (2048) … 1 742 908,45530805 (1743), somme 48 905 312,55 (imprimé 48906 : écart d'arrondi de la source, B.0) ;
  - écarts-types 106 544,089978797 (107) ; 179 976,576653969 ; 249 707,56670618 ; 417 857,027862768 ; 670 156,028528584 ; 1 127 984,06052938 ; 1 377 496,23367859 ; 1 901 740,29102647 ; 2 293 436,80863921 (2293) ;
  - total 4 053 667,66802943 (4054).
- Ligne 1 entièrement développée : ultime = 1 950 105 × 1,05.

**P4 — V1** (A.12.1, 2025-12-31, queue (1, 0, 0)) : motifs de B.5. Ligne 2016 : ultime 0, signalement `diagonale_nulle`. Lignes 2017 à 2025 : `facteur_non_defini` (`8-9`). Total : `provision_non_determinee`. Tests : B.6.

**P5 — V1 sans sa ligne 2016** (objet construit à partir d'une matrice).
- Queue (1, 0, 0) : f₀ = 25/23 = 1,08695652173913, f₁ à f₇ = 1 ; σ²₀ = 0,0942028985507247, σ²₁ à σ²₆ = 0, σ²₇ extrapolé 0 (convention B.1) ; provision 2025 = 0,434782608695652, autres 0 ; total `identical()` à la somme commune ; écart-type 2025 = total = 0,757237708847138.
- Queue (1,02 ; 0,01 ; 0,2) :
  - ultimes 1,02 ; 1,02 ; 4,08 ; 3,06 ; 5,1 ; 3,06 ; 3,06 ; 5,1 ; 5,54347826086957 ;
  - provision totale 1,04347826086956 ;
  - écarts-types 0,200249843945008 ; 0,200249843945008 ; 0,401995024844836 ; 0,347706773014274 ; 0,45 ; 0,347706773014274 ; 0,347706773014274 ; 0,45 ; 0,903836080124792 ;
  - écart-type total 1,380794544014.
- V2 sans 2016 : provision 0,555555555555555, écart-type 0,806672278319426.

**P6 — K** (A.12.3).
- À 2025-12-31 : f₀ = 2, f₁ = 1 (E1 ; E2 donnerait 1,4) ; facteurs `2-3` à `7-8` en `somme_colonne_nulle` ; 2023 et 2024 en `facteur_non_defini` ; cellule (2023, `0-1`) en `hypothese_mack_contredite`.
- À 2024-12-31 : tous les facteurs non définis.
- À 2025-01-01 : `diagonale_partielle`.
- Tronqué en tête (3 × 3) : provisions 0, 0, 0 ; écart-type `hypothese_mack_contredite`.

**P7 — J2 tronqué** (2020-2024).
- E1 : f₀ = 3, provision 2024 = 2, total 2, écart-type `hypothese_mack_contredite`, signalement `facteur_sur_une_survenance` (S₀ = 1).
- E2 témoin : 0.

**P8 — T3** : provisions 0, 0, 3 (E1) ; `glm` identique.

**P9 — Effet nul sur l'objet retourné** : les dix couples restent `identical()` hors `fiche$empreintes$code` (F1). Aucune régénération.

### B.11 Textes

Aucun texte qui fait foi ne prescrit l'estimateur, l'erreur ni les diagnostics. `regulatory` est sans objet pour #247.

### B.12 Renvois et écarts

- **0b-3 et #248**
  - Survenances de tête sans unité (M891) : remède du poste à décider en B3b. Effet mesuré de la troncature : V1 0,4348, V2 0,5556, J2 2, autres 0, K à 2024-12-31 toujours non déterminé.
  - Les cellules B.2 sont structurelles dans les triangles de nombres : l'erreur analytique du Poisson surdispersé (England et Verrall, non relus) serait à recenser.
  - Le changement de gestion est au point (vi).
- **ADR 0010, point 8 (P5)** : champs ajoutés, à annoter en fin de branche. Dans `methodes$chain_ladder` : `base_facteurs`, `sigma2` et leur origine, `queue`, parts processus et estimation, `provision_totale`, `ecart_type_total`, `motifs`, `signalements`, `statuts`, `qualification_ecart_type` (qualification du § B.8 ; *erratum 1.1.6*, M931). Clé `chain_ladder` : la correspondance avec `chain_ladder_nombres` du catalogue relève de B3b.
- **Constat 9 du plan** (`docs/feuille-de-route.md`, § 1.25), à amender : ses ordres de grandeur supposent la troncature ou un facteur de 1 d'office (B.5).

## Historique

| Version | Date | Objet |
|---|---|---|
| `1.0.0` | 29/11/2026 | Partie A (reconstitution du triangle des nombres, #246), consultation 0b-1 d'`actuary-approfondi` ; visa 0d-1 du mainteneur (M881 à M889) ; versée par la session. |
| `1.1.0` | 29/11/2026 | Partie B (Chain Ladder, écart-type de Mack et diagnostics, #247), consultation 0b-2 d'`actuary-approfondi` ; visa 0d-2 du mainteneur (M890 à M898) ; versée par la session. |
| `1.1.1` | 29/11/2026 | Erratum de la partie A, avis d'`actuary-approfondi` sur les neuf questions de fond de `coder` (#246) et décisions M909 à M911 : § A.5 (`hors_fenetre` à `NULL` pour un objet `non_determine` ; `print` et `format`, M911) ; § A.7 (causes cumulées ; aucune cause tirée d'une valeur refusée, dont `developpement_negatif` ; portée de `visibilite_non_determinee` ; unité hors fenêtre, M910) ; § A.8, D02a (R9, non R10, masque les deux dates de SIK7) ; versé par la session. |
| `1.1.2` | 29/11/2026 | Erratum de la partie A, questions C1 et C5 de l'audit de #246, avis d'`actuary-approfondi` : § A.5 (maille segmentée sans unité possible) ; § A.9 (segments présents parmi les unités possibles) ; aucun changement de comportement visé ; versé par la session. |
| `1.1.3` | 29/11/2026 | Erratum de la partie A, doute de `coder` sur la reprise de #246, avis d'`actuary`, décision M912 : § A.7, ligne `garantie_non_determinee` (un dossier exclu pour la famille `triangle` ne compte pas : « dossier retenu » se lisait de deux façons) ; aucun effet sur un statut, une provision ni un verdict ; versé par la session. |
| `1.1.4` | 29/11/2026 | Errata des parties A et B, avis d'`actuary-approfondi` sur les onze doutes de `coder-approfondi` (#247) et audit léger de #247, décisions M915 à M925 (visa a priori, M914) : § A.5 (décompte de `print`, M911) ; § B.0 (coquille de Mack 1999, p. 366 ; domaine du cumulé) ; § B.1 (parts totales) ; § B.4 (valeur des facteurs individuels) ; § B.5 (priorité des motifs ; motifs 1 et 2 ; motif 6 étendu au débordement) ; § B.6 (résidus standardisés ; tables) ; § B.10 (P3) ; aucun effet sur une provision totale ni un verdict ; versé par la session. |
| `1.1.5` | 29/11/2026 | Erratum de la partie B, doutes (a) à (c) de `coder-approfondi` sur la reprise de #247, validation d'`actuary-approfondi`, décisions M926 à M928 (visa a priori, M914) : § B.5 (motif 6 étendu à l'ultime Ĉ[i,n−1]·f_ult ; portée des motifs des totaux ; décomptes du débordement à n = 60) ; aucun effet sur un résultat, une provision totale ni un verdict ; versé par la session. |
| `1.1.6` | 30/11/2026 | Erratum de la partie B, réserves M1 et m7 d'`actuary-approfondi` sur la documentation de fin de branche, décision M931 (visa a priori, M914) : § B.1 (diviseur de la source : n − d − 2 en notation à partir de 0, soit le nombre de lignes de base moins un, et non n − d − 1) ; § B.12 (`qualification_ecart_type` ajouté à la liste des champs de `methodes$chain_ladder`) ; aucun effet sur le code, un résultat, une provision totale ni un verdict ; versé par la session. |
| `1.1.7` | 30/11/2026 | Errata des parties A et B, revue finale d'`audit` de B3 et arbitrage d'`actuary-approfondi`, décisions M933 à M935 (visa a priori, M914) : § A.6, A.7, A.10 (refus des clés de maille d'une règle sans libellé, constat M1) ; § A.7 (limite connue, #251) ; § B.0 et B.5 (débordement : affirmation restreinte au domaine des nombres, constat m2, #254) ; aucun effet sur un résultat des dix couples, une provision totale ni un verdict ; versé par la session. |
| `1.1.8` | 30/11/2026 | Erratum de la partie A, consultation 0b-1 de B3b (`actuary-approfondi`, #251 et #256), visa 0d-1 du mainteneur (M950 à M953) : § A.6, point 3, et § A.7 (nature hors unité : filtre de nature dans les deux sources du motif `garantie_non_determinee` ; limite connue de l'erratum 1.1.7 levée) ; § A.7, ligne `segment_inconnu` (libellé de correspondance blanc refusé au plan ; motif gardé comme garde) ; aucun effet sur un résultat des dix couples, une provision totale ni un verdict ; versé par la session. |
| `1.1.9` | 30/11/2026 | Erratum de forme de la partie A, avis d'`actuary` sur les questions de `coder-approfondi` (#251) : § A.7, tableau des mesures de « Nature hors unité », survenance 2024-01-20 précisée pour le cas de la garantie invisible de code `deces` (avec la survenance de SIK1, SIK9 est un doublon D01b et la vue exige une déclaration) ; aucun effet sur une règle, un résultat des dix couples, une provision totale ni un verdict ; versé par la session. |
| `1.1.10` | 30/11/2026 | Erratum de la partie A, consultation 0b-3 de B3b (`actuary-approfondi`), visa 0d-2 (M981) : § A.10, clés de maille hors de `lectures.csv` (ADR 0013, point 22) ; aucun effet sur un résultat, une provision totale ni un verdict ; versé par la session. |
