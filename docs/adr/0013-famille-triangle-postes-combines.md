---
status: proposed
date: 2026-11-30
---

# Poste combiné et famille `triangle` : chaque composante est calculée par sa famille, l'orchestration applique la règle de combinaison (nombre × coût moyen) ; unité `survenances`, lectures par composante, restitution des triangles

*Rédigé par `architect-approfondi` sur Fable le 30 novembre 2026 (consultation 1/3 de la branche `claude/tardifs-capital-deces`, B3b, PR brouillon #257, tête `1f8afc9` sur `main` `0037ffd` ; `docs/agents/routage.md`, § 4.1.3 ; décision du mainteneur M941). ADR d'architecture, à l'étape 0a-2 du plan de branche (`docs/feuille-de-route.md`, § 1.26, plan, P3). Il consigne sans les rediscuter les décisions M875, M878, M891, M894, M899 à M905, M909 et M940 à M942, et il s'appuie sur le recensement des méthodes visé (révision 5, § 3.4 bis et § 8.5), sur la spécification de B3 (`1.1.7`) et sur les ADR 0005 (annotation (c) du 7 novembre 2026 et annotation du 30 novembre 2026), 0010 (points 1, 3, 4, 6, 8, 13, 16, 17 et 22) et 0011 (points 4, 6, 7, 15, 18 et 22). **Proposé : rien de ce qui suit ne s'applique avant l'acceptation du mainteneur**, attendue avant le rang 3 (M941).*

*Mesures citées : R 4.3.3, `provie` 0.22.0 installé depuis `git archive 1f8afc9` dans le scratchpad de la consultation ; scripts A1 à A4, non versés au dépôt, sorties citées au fil du texte. Les renvois `fichier:ligne` sont lus à `1f8afc9`.*

*Amendé le 30 novembre 2026 par `architect` (fiche de base, routine), sur la branche à `e80a5b6`, d'après les réponses du mainteneur aux cinq questions de l'ADR (Q-A1 à Q-A5), données en session et consignées en **M945 à M949** (`docs/feuille-de-route.md`, § 4.8) : nouvelle sous-section « Questions au mainteneur » ; points 2, 4, 6, 7, 15 et 24 ; constat 4 et options écartées (trois ajouts) ; conséquences (« Ce que l'ADR ne règle pas », écarts, vocabulaire). Le texte de Q-A3 suit l'avis d'`actuary-approfondi` sur Fable (consultation 2/3 de B3b), demandé par le mainteneur. Les autres points sont inchangés. **Statut inchangé : proposé** ; les cinq questions sont tranchées, l'acceptation de l'ADR reste à donner par le mainteneur.*

## Contexte

B3 a livré le socle de la famille `triangle` sans appelant : `reconstituer_triangles()`, `chain_ladder()` et `diagnostiquer_triangle()` ne sont appelées que par les tests (`grep` de ces trois noms dans `R/` hors de `R/triangle.R` : aucune ligne), `calculer_provisions()` ne boucle que sur `engagement` et `risque_en_cours` (`R/calculer_provisions.R:100` à `107`) et rend `triangles = NULL` (`:138` ; *mesuré*, A1, couple V2).

B3b écrit le premier poste qui lit un triangle, et c'est aussi le premier **poste combiné** : les tardifs du capital décès, nombre par triangle × coût moyen de la famille `engagement` (recensement, § 3.4 bis (ii)). Le principe est décidé : un poste peut combiner deux familles (ADR 0005, annotation (c), M61), la combinaison est une étape de l'orchestration, et une famille n'en appelle jamais une autre (ADR 0010, point 3). La forme ne l'est pas. Huit constats, mesurés, la rendent nécessaire maintenant :

1. **Le catalogue refuse la ligne visée par le recensement** (§ 8.5, complément de la révision 5). *Mesuré* (A2, copie du catalogue avec cette ligne) : refus `catalogue_invalide`, « unité manquante ou hors liste (dossiers, contrats) » ; puis, l'unité remplacée par `dossiers` pour la mesure, « champ inconnu (nombre, cout_moyen) ». Le préfixe d'une entrée de `methodes` désigne aujourd'hui un champ (`CHAMPS_POSTE`, `R/garanties.R:35` et `:215`) ; le recensement lui donne un second sens, la composante.
2. **`combinaison` est une valeur du catalogue, pas une famille de calcul.** Elle figure dans `.FAMILLES_POSTE` (`R/garanties.R:45`), non dans `FAMILLES_CALCUL` (`R/donnees.R:36`). *Mesuré* (A2, A3) : `etats_a_date(vue, "deces", "combinaison")` et `garanties_couverture_exclue(vue, "combinaison")` sont des erreurs internes. Or trois lecteurs prennent la colonne `famille` du poste pour la famille de ses exclusions : `segments_vue()` (`R/calculer_provisions.R:111`), l'enjeu par poste (`:617`) et l'arrêt sous un motif traité X (`R/garanties.R:338` à `344`).
3. **`segments_vue()` ne connaît que les unités de la vue.** *Mesuré* (A3, couple C1) : le type `survenances` y est une erreur interne (`R/donnees.R:759`). Une unité `survenances` n'est pas une ligne de la base : sa clé est (segment de la maille, période de survenance) (M875, M904), et le champ `segments` du bilan n'a pas de colonne pour elle.
4. **Le coût moyen lit la population du triangle, et aucune arête ne relie `engagement` et `triangle`** (`tests/controles/graphe_modules.R:138` et `139` ; le script rend « graphe respecte (491 reference(s) entre modules) » et refuse le témoin `triangle -> engagement`). *Mesuré* (A2) : les identifiants de `unites` de l'objet `triangle_reconstitue`, passés à `capital_deces_dossier()`, rendent sur les trois dernières survenances les coûts moyens du recensement (des capitaux moyens c̄ au sens du point 4, *amendement du 30 novembre 2026*), à savoir J2 89 400 (1 dossier), C1 92 100 (5 dossiers, dont 2 capitaux reconstitués), V1 98 092,3076923077 (13 dossiers), V2 87 797,7272727273 (11 dossiers). Le passage par l'orchestration suffit donc, sans seconde règle de comptage.
5. **La lecture du capital est câblée sur la famille `engagement`** : `parametre_vue(vue, …, "engagement")` (`R/engagement.R:727` à `730`), `vue$exclu$engagement$affiliations` (`:832`) et `vue$exclu$engagement$famille` (`:922`). Sur J2, C1, V1 et V2, les états rendus sous la famille `triangle` et sous la famille `engagement` donnent des capitaux `identical()`, et aucun dossier de la population n'est exclu pour `engagement` (A2). Ailleurs, les deux peuvent différer.
6. **La clé de méthode de l'objet n'est pas le code du catalogue** : `methodes$chain_ladder` (A1), `chain_ladder_nombres` au recensement.
7. **Le plan refuse le poste et la restitution** (A3) : `postes$deces$tardifs` est une « entrée inconnue du schéma », et `restitution$triangles` n'admet que `aucun`, sous un message périmé (`R/plan.R:277`).
8. **Un objet `triangle_reconstitue` ne s'écrit pas dans la représentation du résultat.** *Mesuré* (A1) : `ecrire_liste(representation_resultat())` d'un résultat qui porte l'objet tel quel est refusé (« seuls les vecteurs atomiques simples […] s'écrivent », `R/outils.R:159`), à cause des matrices `cumule`, `increments`, `facteurs_individuels` et `residus` (attributs `dim` et `dimnames`). Comme `calculer_provisions()` calcule l'empreinte du résultat (`R/calculer_provisions.R:144`), elle refuserait tout plan qui restitue un triangle.

## Décision

Proposée au mainteneur le 30 novembre 2026 (statut `proposed` ; l'acceptation vaut décision M, sous le prochain numéro libre de `docs/feuille-de-route.md`, § 4.8 : **M955** à la date de l'amendement, M945 à M954 ayant été pris le 30 novembre 2026). Les points qui s'écartent de la lettre du plan de branche, d'une issue ou d'un ADR accepté sont marqués **[écart]** et repris en « Conséquences ».

### Questions au mainteneur (Q-A1 à Q-A5), tranchées le 30 novembre 2026

Les cinq questions portaient sur les écarts de l'ADR. Le mainteneur y a répondu en session ; ses réponses sont reprises dans les points cités.

| Question | Point | Objet | Réponse | Décision |
|---|---|---|---|---|
| Q-A1 | 15 | champ `survenances` de l'objet retourné | (a) : champ ajouté, après `dossiers` | M945 |
| Q-A2 | 21 | colonne `composante` de `lectures.csv` | (a) : colonne ajoutée, après `poste` | M946 |
| Q-A3 | 4 | ce que vaut la `valeur` de la composante `cout_moyen` | (a), **précisée** après l'avis d'`actuary-approfondi` sur Fable (consultation 2/3 de B3b, demandée par le mainteneur) : coût d'un tardif, quatre facteurs en colonnes du détail, produit dans l'ordre de P1 ; l'orchestration fait N̂_i × coût | M947 |
| Q-A4 | 27 | forme du champ `triangles` | (a) : `list(triangles, motifs)` | M948 |
| Q-A5 | 29 | nom de la représentation | (a) : `provie-resultat-2`, relevé une fois, au rang 4b | M949 |

### A. Poste combiné, composantes, orchestration

1. **Deux termes.** Un **poste combiné** est un poste dont la colonne `famille` du catalogue vaut `combinaison`. Ses **composantes** sont les facteurs ou les termes que déclare sa colonne `composantes` (`nom:famille`, joints par « ; ») ; chacune est calculée par une famille de calcul, sous une méthode déclarée au plan. `combinaison` n'est pas une famille de calcul (ADR 0005, point 1) : aucun module ne porte ce nom, et aucun service de `donnees` ne reçoit ce code.
2. **Chaque famille calcule ses composantes, par un point d'appel de composante.** C'est une fonction sans point de son module, non exportée, qui reçoit la vue, le plan canonique, le catalogue, la garantie, le poste et le nom de la composante. Elle lit dans le plan la déclaration de sa seule composante, et les sections que sa famille lit déjà pour tout poste (pour `engagement` : `frais` du poste et du référentiel, `revalorisation`, `conventions`, `tables`). Elle ne lit la déclaration d'aucune autre composante (*amendement du 30 novembre 2026*, M947). Pour `triangle`, elle enchaîne la reconstitution, les diagnostics et la méthode déclarée (point 25) ; pour `engagement`, c'est la fonction de #258. **Aucune famille n'en appelle une autre** : le graphe des modules est inchangé (contrainte G5), et ce qu'une composante doit à une autre lui est passé par l'orchestration, en argument (point 24).
3. **Sortie d'une composante : une valeur par unité.** Elle rend une liste de forme commune :
   - `unites` : une ligne par unité demandée, avec sa clé (segment de la maille, période de survenance), `valeur` (réel), `statut_resultat`, les deux parts de variance de la valeur quand elles sont définies (aléa de processus et erreur d'estimation, E2.25), et les colonnes de détail propres à la composante ;
   - `arret` : motif et identifiant en cause quand la composante ne peut pas être calculée, `NA` sinon ;
   - `refus_ligne` et `indicateurs`, aux formes existantes ;
   - les éléments propres à la famille : pour `triangle`, la population, les triangles et les motifs (points 24 et 27) ; pour `engagement`, les diagnostics du coût moyen.
4. **Ce que vaut `valeur`** (*amendé le 30 novembre 2026*, Q-A3, M947).
   - Pour `nombre` : le nombre de tardifs N̂_i que rend la méthode du triangle, dossiers sans suite compris (règle S1).
   - Pour `cout_moyen` : le **coût d'un tardif** de l'unité, dans le référentiel du calcul. En comptes sociaux, il vaut c̄_i × F_i × (1 − `taux_sans_suite`) × (1 + `taux_chargement_psap`), multiplié dans cet ordre, qui est celui de P1.
   - Chaque facteur est une colonne du détail (champ `survenances`, point 15), et `valeur` est `identical()` à leur produit dans cet ordre.
   - `taux_sans_suite` est un paramètre de la composante (M903). `taux_chargement_psap` est un paramètre du poste (section `frais` du plan, spécification de B2, Q10), qu'`engagement` applique à l'unité comme pour P1.
   - Ni l'orchestration ni `triangle` n'appliquent un facteur de coût. Les trois facteurs qui suivent c̄_i sont déjà calculés par `engagement`, ce qui évite une seconde implémentation (G1) : facteur d'issue, `R/engagement.R:982` ; frais, `:1138` ; `facteur_revalorisation()`, `:126`, lus à `1f8afc9`.
   - Les parts de variance rendues sont celles de `valeur`, facteurs compris.

   **[écart]** au plan (P2, T2) et à #259, qui faisaient multiplier ces facteurs par l'orchestration.
5. **L'orchestration applique la règle de combinaison, et rien d'autre.** La règle est la colonne `regle_combinaison` du catalogue, liste fermée du module `garanties` (en B3b : `produit`), mise en œuvre dans `R/calculer_provisions.R` par un `switch()` à branches explicites (ADR 0010, point 16 : dispatch statique). Sous `produit`, le montant d'une unité est le produit des `valeur` de ses composantes, dans l'ordre de la colonne `composantes` : une multiplication par unité pour deux composantes. Le total du poste est la somme commune `somme_montants()` de ses unités. L'orchestration ne lit aucun paramètre du plan propre à un poste, ne connaît ni table ni date, et n'écrit le nom d'aucune garantie : retirer la garantie retire des lignes de CSV (ADR 0005, point 2).
6. **Ordre des appels et zéro exact.** Les composantes sont calculées dans l'ordre de la colonne `composantes`. Une unité dont une valeur vaut exactement 0 a un montant exactement 0, au statut de la valeur nulle, et n'est pas demandée aux composantes suivantes. Ce statut est `exact` pour N̂_i = 0. Un coût nul tiré de `taux_sans_suite = 1` garde le statut de jugement d'expert de la composante (*amendement du 30 novembre 2026*, M947). Pour une unité où N̂_i = 0, ni c̄_i ni aucun facteur du coût ne sont lus (recensement, § 3.4 bis (ii)). Si aucune unité ne reste à demander, la composante suivante n'est pas appelée.
7. **Incertitude du produit.** L'écart-type d'une unité se calcule dans la branche `produit`, à partir des seules valeurs et parts de variance rendues par les composantes (point 3). La formule, son statut et ses motifs de non-détermination sont fixés par la spécification de B3b, jamais déduits par le code (contrainte F6 de B3). Un écart-type non déterminé n'arrête pas le poste (M905). Sous `produit`, la première composante est un nombre et la seconde un coût par unité comptée : la formule n'est pas symétrique (*amendement du 30 novembre 2026*, M947).
8. **Arrêt d'un poste combiné : par poste, un seul motif.** Trois sources, dans cet ordre :
   - (i) le bilan : `postes_a_arreter()`, seule implémentation, sur les lectures du poste, réunion de celles de ses composantes (point 21) ;
   - (ii) une composante, dans l'ordre de leur déclaration : son motif et son identifiant deviennent ceux de la cellule, et les composantes suivantes ne sont pas calculées. Pour `nombre`, ce sont les causes de la reconstitution (spécification de B3, § A.7) puis les motifs 1 à 6 du § B.5 ;
   - (iii) en dernier, `montant_non_fini`, quand un produit d'unité ou la somme du poste n'est pas fini (ADR 0010, annotation du 28 novembre 2026, (e)).

   La cellule arrêtée a la forme de B2 (montant `NA`, aucune unité).
9. **Sortie assemblée et table des étapes.** L'orchestration assemble pour le poste une sortie de même forme que celle d'une famille (`cellules`, `dossiers` et `echeanciers` vides, `indicateurs`, et l'élément `survenances` du point 10). `.arreter_segments_non_finis()`, `.agreger()`, `.postes_arretes_ligne()` et `.parametres_retenus()` la lisent comme les autres ; la garde de #244 reste. `ETAPES` reçoit, après `risque_en_cours` et avant `segments`, une ligne par appel de composante et une ligne pour la combinaison, de condition « chaque poste combiné au périmètre » ; la séquence d'appels reste explicite (ADR 0010, point 4). La cellule porte `famille = "combinaison"`, et la ligne du poste dans `fiche$parametres_retenus$postes` restitue, dans son texte `parametres`, la règle de combinaison et les composantes avec leur famille (E2.10) : la composante catastrophe absente de la ligne de B3b s'y lit (M902).

### B. Unité `survenances`

10. **Type d'unité et élément de sortie.** `.UNITES_POSTE` devient `dossiers`, `contrats`, `survenances` (M843, M875). L'élément `survenances` de la sortie d'un poste a une ligne par unité du poste, lignes vides comprises (règle U1, M904) : segment de la maille, période de survenance, valeur de chaque composante, montant, écart-type, statut du résultat.
11. **Troisième branche de `.unites()`.** `.unites()` (`R/calculer_provisions.R:306`) reçoit une branche explicite `survenances`. La clé d'une telle unité (segment de la maille, période de survenance) s'ajoute à la clé commune des unités ; le contrôle « aucune unité en double » et l'identité « somme commune des unités = cellule `ensemble` » de `.agreger()` portent sur elle sans changement de règle.
12. **Segment d'une unité `survenances` : la règle U2 a une implémentation, dans `triangle`.** Le segment se déduit de la clé de l'unité et du plan : segment de la maille pour la segmentation qui est la maille, année civile pour une règle `annee_survenance`, libellé `segment_non_determine` pour toute autre (M904). Une fonction sans point du module `triangle` le rend pour chaque segmentation déclarée ; `.segment_unites()` le lit, sans écrire de règle. **`segments_vue()` ne reçoit que les postes dont l'unité est une ligne de la vue** (`dossiers`, `contrats`) : sa population et le champ `segments` du bilan (cinq colonnes, contrainte F1 de Bdr-r) sont inchangés.
13. **Maille et libellé au plan.** La maille d'un poste est `ensemble` ou le **nom** d'une segmentation de `perimetre$segmentations`, dont la règle n'est pas `annee_survenance` (M889) : une segmentation se déclare une fois. `valider_plan()` exige `segment_non_determine` pour toute segmentation qui n'est ni la maille d'un poste d'unité `survenances` du périmètre ni de règle `annee_survenance` (M904, extension de M849). Le refus de collision garde son unique implémentation, dans `segments_vue()`, étendue à toute segmentation qui porte un libellé : c'est la seule modification de `R/donnees.R` qu'admet le présent ADR.
14. **`nombre_dossiers`.** La valeur d'une cellule de tardifs est fixée par la spécification de B3b (`NA` recommandé par le recensement). Contrainte de forme : la règle de la cellule `total` est écrite avec elle. Aujourd'hui `as.integer(sum(c1$nombre_dossiers))` (`R/calculer_provisions.R:536`) rendrait `NA` pour tout total d'une garantie qui porte des tardifs, et la cellule de segment d'un poste compte ses dossiers par `sum(!is.na(us$id_dossier))` (`:512`), soit 0 pour des unités `survenances`.
15. **Champ `survenances` de l'objet retourné. [écart]** L'objet `resultat_provie` reçoit un champ `survenances`, placé après `dossiers` : un `data.frame`, une ligne par unité × référentiel × poste, trié par ses clés (`garantie`, `referentiel`, `poste`, `segmentation`, `segment`, `survenance`), avec la valeur de chaque composante, le détail du coût d'un tardif (capital moyen c̄_i et ses trois facteurs, une colonne chacun, point 4), le montant, l'écart-type, la méthode et le statut. Il est rendu quel que soit `restitution$triangles`, comme `dossiers` (Q-A1 (a), M945). Invariants testés :
   - le montant d'une unité est `identical()` au produit de ses valeurs ;
   - la valeur de `cout_moyen` est `identical()` au produit de ses colonnes de détail (capital moyen, facteur de revalorisation, facteur d'issue, facteur de frais), dans l'ordre de la spécification (*amendement du 30 novembre 2026*, M947) ;
   - la somme commune des montants d'un poste est `identical()` à sa cellule `ensemble`.

   Le champ `dossiers` ne reçoit aucune ligne d'un poste d'unité `survenances`. Les quatre facteurs du coût sont des colonnes de détail (point 4) ; leurs noms et les autres colonnes de détail sont fixés par la spécification de B3b et annotés à l'ADR 0010, point 6, en fin de branche. Motif : sans ce champ, c̄_i et les facteurs du coût ne paraîtraient nulle part dans l'objet, et un montant de tardifs ne se referait pas à partir du résultat.

### C. Préfixe de composante et préfixe de champ

16. **Une syntaxe, deux espaces de noms, jamais mêlés.** Une entrée de `methodes` ou de `temoins` s'écrit `prefixe:methode`. La famille du poste dit ce qu'est le préfixe : pour un poste combiné, le nom d'une de ses composantes ; pour tout autre poste, un champ de `CHAMPS_POSTE`, ou aucun préfixe. Un **champ** partage les unités d'un poste (une unité relève d'un seul champ) ; une **composante** vaut pour chaque unité. Un poste combiné à champs n'est pas admis en v1 : `catalogue_invalide`. `methodes_poste()` reste le seul analyseur des deux colonnes ; les préfixes admis lui viennent de la ligne du poste.
17. **Validation du catalogue**, dans `garanties` :
    - `composantes` est une suite de `nom:famille`, aux noms bien formés, distincts et hors de `CHAMPS_POSTE` ; la famille est prise dans une liste fermée qu'étend la branche qui l'implémente (en B3b : `triangle`, `engagement`) ;
    - `regle_combinaison` est dans sa liste fermée ; un poste qui n'est pas combiné laisse les deux colonnes vides (la réciproque de `R/garanties.R:176`) ;
    - chaque composante a au moins une méthode, et toute entrée d'un poste combiné est préfixée par une composante déclarée ;
    - `METHODES_CATALOGUE` reçoit `chain_ladder_nombres`, `cout_moyen_capital` et `cout_moyen_capital_reglement`, chacune avec le commit qui l'implémente.

    La première méthode d'une composante est la recommandée, les suivantes des alternatives, comme pour un champ (`R/engagement.R:1074`).
18. **Plan et cellule.** Le plan déclare `postes$<garantie>$<poste>$<composante> = list(methode, parametres)`, forme déjà employée pour un champ (`R/plan.R:342` à `364`) ; chaque composante du catalogue est exigée, sans valeur par défaut (contrainte G3). Les paramètres d'un triangle (période, maille, queue, `tete_sans_unite`) se déclarent une fois, dans la composante de la famille `triangle` (contrainte G2) ; **la composante `cout_moyen` ne les lit pas** : elle reçoit ses unités de l'orchestration (point 24), ce qui garantit la même unité sans lecture croisée. La cellule porte `methode = "nombre:…;cout_moyen:…"`, dans l'ordre des composantes, et `statut_methode = "recommandee"` si chaque composante l'est, `alternative` sinon (règle des champs, `R/calculer_provisions.R:505`).

### D. Arrêts, exclusions, enjeu, lectures

19. **`FAMILLES_CALCUL` est inchangée.** Tout service de `donnees` appelé pour une composante reçoit le code de la famille de cette composante : `triangle` pour `nombre`, `engagement` pour `cout_moyen`.
20. **Les exclusions vont par composante, les hypothèses par poste.** Une exclusion déclarée (`motif`, `famille`, `action`) retire la ligne des lectures des composantes de cette famille, et d'elles seules ; la forme de `plan$donnees$exclusions` ne change pas. Une hypothèse par défaut se déclare pour le poste (`tardifs`, ou `tous`), comme en B2.
21. **Les lectures vont par composante. [écart]** `lectures.csv` reçoit une colonne `composante`, placée après `poste`, vide pour un poste qui n'est pas combiné, validée contre la colonne `composantes` du poste (Q-A2 (a), M946). Trois règles en découlent :
    - `colonnes_lues()` garde sa signature et son sens : ce que le poste lit, réunion de ses composantes. L'arrêt par le bilan et le contrôle du poste d'une hypothèse la lisent sans changement ;
    - une seconde dérivation, dans `garanties`, rend la famille qui lit chaque colonne : celle du poste, ou celle de la composante. Les lecteurs qui dépendent de la famille la lisent au lieu de `postes$famille` : l'arrêt sous un motif traité X (`R/garanties.R:338` à `344`), l'enjeu par poste (`R/calculer_provisions.R:617`) et le grain de lecture d'une composante dans sa famille ;
    - les lignes de la composante `nombre` sont celles de `LECTURES_TRIANGLE` (`R/triangle.R:19`), ce qu'un test d'égalité garde ; celles de `cout_moyen` sont les lectures du capital de P1, recensées par la spécification de B3b.
22. **Les clés de maille restent hors de `lectures.csv`.** Elles dépendent du plan, et le catalogue est statique : elles restent dans `LECTURES_SEGMENTATION` (M849, contrainte F2 de Bdr-r). Pour une maille de règle sans libellé, leur refus est lu par la famille `triangle`, qui arrête la maille (spécification de B3, § A.6, erratum `1.1.7`), donc le poste, par la voie (ii) du point 8.
23. **Enjeu : par poste.** Une rangée de l'enjeu d'une famille est copiée sous le poste combiné si une composante de cette famille lit la table (et la colonne, selon l'action), par la dérivation du point 21. Aucune colonne n'est ajoutée à l'enjeu.

### E. De la population du triangle au coût moyen

24. **La population passe par l'orchestration, en données.** La composante `nombre` rend, avec ses unités :
    - la **population** : `segment`, `survenance`, `id_dossier`, `id_sinistre`, réunion des `unites` des triangles de la maille. La règle de comptage S1 reste dans `triangle` seul (contrainte G1) ;
    - pour chaque unité, les **bornes de sa période** en dates. L'arithmétique des périodes civiles a son unique implémentation dans `triangle` (`R/triangle.R:360` à `377`) ; `engagement` ne lit aucun libellé de période.

    L'orchestration passe à la composante `cout_moyen` les unités à valoriser (point 6) et la population, qu'elle ne lit pas. La fonction de #258 cache la fenêtre des k dernières périodes, la lecture du capital, la date de décès conventionnelle et la revalorisation, ainsi que le facteur d'issue et le facteur de frais du coût d'un tardif (point 4, *amendement du 30 novembre 2026*, M947) ; elle lit le capital par `capital_deces_dossier()` seule, sous la famille `engagement` (constat 5) : **le capital d'un dossier ne dépend pas du poste qui le lit**. Le sort d'un dossier de la population qu'une exclusion retire à la famille `engagement` est une règle de fond, à fixer par la spécification (0b-2) ; contrainte de forme : il est décompté et restitué, jamais retiré en silence.

### F. Clé de l'objet et code du catalogue

25. **Une table de correspondance, dans `triangle`.** Une constante du module associe à chaque code de méthode du catalogue calculé par la famille un estimateur et une grandeur : `chain_ladder_nombres` → (`chain_ladder`, `nombres`). L'estimateur est le nom de la fonction et la clé de `methodes` dans l'objet `triangle_reconstitue`, qui reste **`methodes$chain_ladder`** (ADR 0010, point 8) : une fonction ne porte ni grandeur ni garantie (ADR 0005, point 3), et la grandeur est déjà un champ de l'objet. Le catalogue, le plan, la cellule, le champ `survenances` et la fiche portent le code du catalogue. Le point d'appel choisit l'estimateur par un `switch()` à branches explicites et vérifie que la grandeur du triangle est celle du code. Un test garde l'égalité entre les codes de la table et les méthodes que le catalogue déclare pour une composante de la famille `triangle`.

### G. Restitution des triangles

26. **`plan$restitution$triangles` : une chaîne d'une liste fermée.** En B3b, deux valeurs : `aucun`, et une valeur qui rend les **triangles de méthode**, c'est-à-dire ceux qu'a lus un poste du plan. Son nom est fixé par la spécification de B3b ; `tous` est écarté, parce que les triangles de diagnostic (M68) et les témoins en changeraient le sens. Une liste de clés, à la façon de `restitution$echeanciers`, est écartée : les clés dépendent des segments présents dans les données.
27. **Forme du champ `triangles`. [écart]** (Q-A4 (a), M948.) Sous `aucun`, `NULL`. Sinon, une liste de deux éléments, la valeur que rend la reconstitution, réunie sur les postes du plan :
    - `triangles` : liste nommée des objets `triangle_reconstitue`, sous la clé `<garantie>/<segmentation>/<segment>/<grandeur>` (ADR 0010, point 6), en tri radix. Ce sont les objets mêmes que le poste a lus, avec leurs diagnostics et leur méthode (`identical()`) ;
    - `motifs` : les causes de non-détermination de la reconstitution (spécification de B3, § A.7), précédées de `garantie`, `segmentation` et `grandeur`.

    Les triangles d'un poste **arrêté** sont rendus dès qu'ils ont été reconstitués : un triangle porte son statut et ses motifs, jamais un montant de provision, et c'est la pièce qui explique l'arrêt. *Mesuré* (A4) : le triangle de C2 est `reconstitue`, `arrete_fin_de_periode` y vaut `FALSE`, et sa méthode porte le motif `diagonale_partielle`.
28. **Aucun calcul ne dépend de la restitution.** La composante `nombre` reconstitue, diagnostique et applique la méthode dans tous les cas ; la restitution choisit ce qui est rendu, sans rien recalculer (contrainte G2). Deux plans qui ne diffèrent que par `restitution$triangles` rendent des champs `provisions` et `survenances` `identical()`.
29. **Représentation du résultat.** `.representer()` (`R/rapport.R:40`), seule fonction de parcours (ADR 0011, point 4), reçoit une règle : une matrice y est la liste nommée de ses colonnes, dans leur ordre, comme un `data.frame`. *Mesuré* (A4, prototype hors dépôt, V2, C2 et C1) : avec cette seule règle le champ s'écrit, l'aller-retour `lire_liste()` est `identical()`, et un triangle annuel de maille `ensemble` occupe 109 à 132 lignes de texte. La représentation change (champ `survenances`, règle des matrices) : son nom est relevé à `provie-resultat-2`. Les deux changements entrent par le commit du poste (rang 4b), pour que le nom ne soit relevé qu'une fois (Q-A5 (a), M949).

## Options écartées

- **Le produit dans une famille** (`triangle` appelle `engagement`, ou l'inverse) : c'est l'arête témoin que le script du graphe refuse (ADR 0006, point 3 ; ADR 0010, point 3).
- **Le produit dans `triangle`, le coût passé en argument** : aucune arête, mais la famille `triangle` porterait la revalorisation, la part sans suite et les frais, qui sont des calculs d'`engagement` ; et la composante catastrophe de B3c (somme, non produit) n'y aurait pas sa place.
- **Un seizième module `combinaison`** : le graphe change (ADR 0010, point 1) pour une étape que le point 3 du même ADR donne à l'orchestration.
- **L'orchestration multiplie cinq facteurs en lisant `taux_sans_suite` et `taux_chargement_psap` au plan** (lettre du plan, P2) : elle connaîtrait les paramètres d'un poste d'une garantie, et le test de suppression de l'ADR 0005 échouerait.
- **Le facteur (1 − `taux_sans_suite`) dans la composante `nombre`** (*ajout du 30 novembre 2026*, Q-A3, M947). Ce choix contredit la règle S1 (spécification de B3, § A.8 ; l. 193 à `1f8afc9`), M903 et le recensement visé (§ 3.4 bis (iv), part sans suite au coût moyen), et il aurait trois effets :
  - `triangle` lirait un paramètre d'`engagement` ;
  - le N̂_i restitué ne serait plus la différence entre l'ultime et la diagonale ;
  - l'amincissement binomial changerait les parts de variance de Mack.
- **Le chargement (1 + `taux_chargement_psap`) appliqué au total du poste** (*ajout du 30 novembre 2026*, M947) : l'identité « cellule `ensemble` = somme commune des unités » (point 15) tombe.
- **Le chargement appliqué par unité dans l'orchestration** (*ajout du 30 novembre 2026*, M947) : l'orchestration lirait `plan$frais`, contre le point 5.
- **`engagement` recompte la population par `etats_a_date()`** : deux implémentations de la règle S1 (ADR 0005, point 3 ; plan, P0.3).
- **`combinaison` dans `FAMILLES_CALCUL`, exclusions déclarées pour le poste** : une cinquième famille d'exclusion sans calcul, un dictionnaire (§ 1.10) et des plans à étendre, et deux capitaux possibles pour un même dossier selon le poste qui le lit.
- **Lectures par poste, sans colonne `composante`** : une exclusion déclarée pour `triangle` sur une table que seul le coût moyen lit serait portée à l'enjeu du poste, et un motif traité X arrêterait le poste pour une lecture qu'aucune composante de la famille concernée ne fait. C'est un enjeu faux et un arrêt de trop, sans erreur visible (*lu* dans `.enjeu_par_poste()` et `postes_a_arreter()` ; non mesurable avant le code).
- **Clés de maille dans `lectures.csv`** (lettre de la spécification de B3, § A.10) : un refus de `contrats.nature_contrat` arrêterait le poste sous la maille `ensemble`. C'est le défaut mesuré en Bdr-r pour `contrats.gestionnaire` (ADR 0010, annotation du 28 novembre 2026, (g)).
- **Une composante en ligne du catalogue** (`tardifs_nombre`, `tardifs_cout_moyen`) : le poste est l'unité de la restitution (`CONTEXT.md`, « Poste ») ; deux lignes rendraient deux cellules dont aucune n'est une provision.
- **Une seconde syntaxe pour les composantes** (colonne propre, ou séparateur distinct) : un second analyseur et un second schéma du plan pour la même forme `list(methode, parametres)`.
- **Renommer la clé de l'objet en `chain_ladder_nombres`** : la même fonction écrirait sous deux clés selon la grandeur (`…_paiements` en B3c), et la clé redirait le champ `grandeur`. **Renommer le code du catalogue en `chain_ladder`** : le recensement visé donne un statut par couple (estimateur, grandeur), recommandée pour les nombres, témoin pour les paiements.
- **Les unités `survenances` dans `segments_vue()` et dans `segments`** : une unité qui n'est pas une ligne de la vue demanderait des colonnes de clé nouvelles (F1) et ferait dépendre `donnees` d'un résultat de `triangle`.
- **Le détail par unité dans le champ `triangles`** : il disparaîtrait sous `aucun`, alors que `dossiers` est toujours rendu. **Aucun détail par unité** (précédent des unités `contrats`) : c̄_i et les facteurs du coût ne seraient pas restitués.
- **Champ `triangles` en liste plate, motifs non restitués** : un arrêt de portée maille ne laisse aucun triangle, et ses causes ne paraîtraient que par un motif et un identifiant. **Motifs sous une clé réservée de la liste plate** : une liste hétérogène, que tout parcours devrait filtrer.
- **Triangle restitué sous une autre forme** (table longue, objet aplati dans la famille) : deux formes à tenir égales, et le critère `identical()` de #260 perdu.
- **Triangles calculés à la restitution**, ou diagnostics calculés seulement s'ils sont restitués : le résultat dépendrait d'une option de restitution (contrainte G2).
- **Bornes de période recalculées dans `engagement`** à partir des libellés : une seconde arithmétique des périodes.

## Conséquences

- **Fichiers** (rangs du plan, P1) :
  - `R/engagement.R` : point d'appel de la composante `cout_moyen` (#258, rang 3) ;
  - `R/triangle.R` : `tete_sans_unite` et table de correspondance (rang 4a) ; point d'appel de composante, population, bornes de période, segments des unités (rang 4b) ;
  - `R/garanties.R` : listes fermées, validation, seconde dérivation des lectures ; `inst/extdata/garanties/postes.csv` et `lectures.csv` (colonne `composante`) ;
  - `R/plan.R` : schéma du poste, maille par nom, extension de M849, `restitution$triangles` ;
  - `R/calculer_provisions.R` : étapes, règle `produit`, `.unites()`, `.segment_unites()`, champs `survenances` et `triangles` ;
  - `R/rapport.R` (`CHAMPS_RESULTAT`, règle des matrices) et `R/outils.R` (nom de la représentation) ;
  - `R/donnees.R` : le seul refus de collision du point 13. La question laissée ouverte par la fiche du § 1.26 est tranchée : ni `FAMILLES_CALCUL` ni la population de `segments_vue()` ne changent ;
  - `tests/` : clés d'alignement du champ `survenances` dans le comparateur (`tests/references.R:38`).
- **Contrats partagés touchés** (`docs/agents/routage.md`, § 4.2), tous par #259 sauf mention :
  - catalogue des garanties : sens des préfixes, listes fermées, colonne `composante` de `lectures.csv` ;
  - format du plan et de la fiche : poste à composantes, maille par nom, `restitution$triangles` (#260) ;
  - objet retourné : champ `survenances` ; forme du champ `triangles` (#260) ; représentation `provie-resultat-2` ;
  - critère de non-régression : inchangé dans sa règle. Deux régénérations (M942 ; ADR 0011, point 18 (a)) : après le rang 4b (cellules et unités des tardifs, fiche, nom de la représentation ; visa du mainteneur, M900) et après le rang 5a (champ `triangles` des dix couples ; visa d'`actuary`), chacune d'un seul run sur un seul commit (point 22). La couverture du point 15 de l'ADR 0011 se lit par composante : une méthode est couverte quand une cellule `calcule` non nulle du poste la porte dans son préfixe.
- **ADR existants : ce que le présent ADR modifie ou précise.** Il ne contredit aucun point de décision de l'ADR 0005. Il **modifie** la lettre de cinq points acceptés, à annoter en fin de branche (plan, P5, point 6) :
  - ADR 0010, point 6 : « champs fixes […] aucun autre » (champ `survenances` ajouté) ; forme du champ `triangles` (liste à deux éléments, et non liste plate) ; la parenthèse « et des combinaisons qui en dérivent » du champ `dossiers` ne vaut pas pour une unité `survenances` ;
  - ADR 0010, point 16 : colonnes de `lectures.csv`, sens du préfixe, listes fermées des composantes et des règles ;
  - ADR 0010, point 22, et ADR 0011, point 4 : règle des matrices, nom `provie-resultat-2` ;
  - ADR 0010, point 4 : lignes de `ETAPES`.

  Il **précise** : ADR 0010, point 1 (« aucun calcul de poste » dans l'orchestration se lit avec le point 3 : la règle de combinaison y est le seul calcul, sur des valeurs rendues par les familles) ; point 8 (la clé de `methodes` est l'estimateur) ; point 17 (schéma d'un poste combiné) ; ADR 0005, annotation (c) (forme de la déclaration et de la restitution d'un poste combiné).
- **Écarts à d'autres textes, à lever par leurs auteurs** :
  - spécification de B3, § A.10, dernière phrase (« les lignes de `lectures.csv` de B3b comprennent donc les colonnes de clé de la maille déclarée ») : contredite par le point 22 ; erratum à proposer par `actuary-approfondi` en 0b-3 ;
  - recensement, § 3.4 bis (v), règle U3 (« la composante `cout_moyen` les lit ») : même effet par le point 18, sans lecture croisée ; à relire en 0b-2 ;
  - recensement, § 3.4 bis (iv), mesure faite sur `etats_a_date(vue, "deces", "triangle")` : le point 24 retient la famille `engagement` ; les deux coïncident sur J2, C1, V1 et V2 (A2) ; à confirmer en 0b-2 ;
  - recensement, § 3.4 bis (ii), formule d'incertitude du produit : elle est à compléter pour un coût qui porte ses facteurs (point 4), selon les constats de l'avis sur Q-A3, en 0b-2 et 0b-3 (*ajout du 30 novembre 2026* ; liste des constats : `docs/feuille-de-route.md`, § 1.26, plan, P3) ;
  - #259 (produit à cinq facteurs dans l'orchestration) et #260 (« postes calculés ») : corps à amender par la session après l'acceptation.
- **Effet sur les résultats** : aucun (aucun code). Les changements annoncés pour B3b restent ceux du plan (P1, rangs 4b et 5a), sous leurs visas.
- **Tests qui protègent la forme** :
  - graphe des modules inchangé, témoin `triangle -> engagement` refusé ;
  - aucun nom de famille, de garantie ni de composante dans `.unites()`, `.segment_unites()`, `.agreger()` ni `segments_vue()` (`grep`, test de suppression de l'ADR 0005) ;
  - identités des points 6, 15 et 28 ; égalités des points 21 et 25 ;
  - catalogue refusé pour un préfixe hors de son espace et pour un poste combiné à champs ; plan refusé `plan_incomplet` sans une composante ou sans un paramètre du triangle ;
  - aller-retour de la représentation avec un triangle.
- **Ce que l'ADR ne règle pas** :
  - le fond, qui revient à `actuary-approfondi` (0b-2, 0b-3) et au visa 0d-2 : formule et statut du produit et de son écart-type ; statut du coût d'un tardif (G4 du plan ; l'avis sur Q-A3 recommande la règle de P1) ; valeur de `nombre_dossiers` ; noms des colonnes de détail et colonnes autres que les quatre facteurs du coût ; nom de la valeur de restitution ; sort d'un dossier de la population exclu pour `engagement` ; motif publié quand plusieurs causes de reconstitution se cumulent. L'ordre des opérations du coût d'un tardif n'est plus ouvert : c'est celui de P1, fixé au point 4 (*amendement du 30 novembre 2026*, M947) ;
  - l'exposition aux refus de portée ligne (#175) d'une composante qui n'est pas calculée parce qu'une composante antérieure a arrêté le poste : limite à écrire ou règle à fixer en 0b-3 ;
  - une mesure d'incertitude au niveau du poste : aucune colonne n'est ajoutée à `provisions` ; si la spécification en retient une, sa place est un point de décision ;
  - deux postes d'une même garantie qui liraient un triangle de même grandeur et de même maille sous des paramètres différents (collision de clé) : aucun en B3b ; la branche qui en crée un fixe la règle ;
  - B3c : composante catastrophe et grammaire de `somme(produit(…);…)`, méthode composée, grandeur `paiements`, a priori de Bornhuetter-Ferguson par une table de mortalité (arête `triangle` → `tables`, ou a priori passé par l'orchestration comme la population du point 24) ;
  - la table `.USAGES_POSTES` de l'orchestration (`R/calculer_provisions.R:53`), qui nomme des postes : antérieure au présent ADR. Si le poste des tardifs lit un usage de table, sa ligne s'y ajoute comme celles de B2 ; porter cette table au catalogue reste à instruire.
- **Vocabulaire** (`CONTEXT.md`, textes proposés au rapport de la consultation, à verser en fin de branche) : « Poste combiné », « Composante » (sens restreint au poste combiné, distinct de l'emploi que proscrit l'entrée « Poste »), « Coût d'un tardif », « Triangle de méthode » ; entrées « Unité de calcul » et « Maille de calcul » à compléter. *Ajout du 30 novembre 2026* (M947) : c̄_i est un **capital moyen** ; la `valeur` de la composante `cout_moyen` est le **coût d'un tardif**. Les deux grandeurs ont des noms de colonnes distincts dans le détail, et l'entrée « Coût d'un tardif » les distingue.

Issues : #258, #259, #260 (forme) ; #251, #256 (préalables du poste) ; PR #257. Décisions : M61, M843, M849, M875, M878, M889, M891, M894, M899 à M905, M909, M940 à M942 ; questions Q-A1 à Q-A5 tranchées : M945 à M949 ; acceptation : à venir.
