# Spécification de la branche B5c — maintien de la garantie décès pendant l'arrêt de travail (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 22 décembre 2026, à l'étape 0b de la branche B5c `claude/maintien-garantie-deces` (PR #412, tête `2d4b54b`). Périmètre fermé M1376 : #166, #413, #106, #414. Mesures : R 4.3.3 ; `provie` installé par `R CMD INSTALL --no-docs --no-multiarch` depuis `git archive 2d4b54b`, dans une bibliothèque hors dépôt ; scripts hors dépôt (§ 15).*
>
> *Statut : **`0.1.0`, visée (0d) par le mainteneur le 22/12/2026** : lettre de `6393eee`, option (a) de QB5c-1 à QB5c-10 (**M1379 à M1388**, § 14). **`0.1.1`** à **`0.1.4`** : précisions de texte après la validation des rangs 1 et 3a (historique), sans changement de fond. **`0.1.5`** : exécution de **M1389** (contrôle passage ≤ maintien, § 5.2 et § 9.3), aucun montant changé. **`0.1.6`** : précisions du § 9.4 (#106), sans changement de fond. **`0.1.7`** : précisions de texte au rang 3c (#414), sans changement de fond. **`0.1.8`** : limite déclarée sur les tables de 142-3 (§ 13), sans changement de fond. **`0.1.9`** : § 4.3 corrigé en revue finale (dossier IAD clos sans versement), avec effet sur le calcul hors des couples de référence. Le visa ne vaut pas pour les totaux de G1 et G2 (§ 12), à soumettre de nouveau, mesurés, au rang 3c (M1387).*
>
> *Renvois : feuille de route, § 1.37 (plan 0a, P0 à P8) ; lectures 0r (`docs/recherche/2026-12-22-lectures-regulatory-b5c-0r.md`, R-1 à R-4) ; R-AT3 (`docs/recherche/2026-12-10-lectures-regulatory-b5-r-at.md`) ; recensement de l'arrêt de travail, § 6, § 7, § 10 à § 13 ; ADR 0005, 0007, 0009, 0010, 0011, 0014 ; spécifications de B2 (§ 5.3, § 5.8, § 5.9), B5 (§ 4), B5b (§ 5.2) et B5e (§ 5). Ce document ne réécrit aucun de ces textes.*
>
> *Résultats modifiés : aucun (document). Prévu : aucune provision totale changée sur les vingt-deux couples ; deux couples nouveaux, à viser au rang 3c (§ 12).*
>
> **Aucune valeur des articles 600-2 à 600-4 n'est citée ni employée (M1181).** Les lois des exemples sont les lois fictives des tests. Les coefficients de surmortalité des exemples (2 et 4) sont des valeurs de test, sans source.

## 0. Objet, conclusions, arrêts de P8

**Objet**, dans l'ordre des rangs : 1 (#166), état de l'arrêt lu au grain du sinistre ; 2 (#413), part déclarée du décès au plan et au catalogue ; 3a (#414), les deux méthodes ; 3b (#106), indicateur de présomption ; 3c (#414), poste, plans, base et couples.

**Hors périmètre** : rentes de conjoint et d'éducation et double effet ouverts en maintien (M1190, B6) ; risque futur de la portabilité (M1188, B6 et B7) ; meilleure estimation (B7) ; aléa du poste (#404) ; #408, #409, #411 (lot B5lr, M1374) ; colonne `arret_gere_ailleurs` (#415, M1377).

**Choix principaux**

| Sujet | Choix | § | Statut |
|---|---|---|---|
| Calcul | flux `capital_unique` datés, remis à `valeur_actuelle_probable()` ; `vap_rente()` ni appelé ni amendé | 5 | *vérifié* : prototype sur les fonctions du package (M2) |
| Mortalité | toutes causes ; table × coefficient par état ; plafonnée par les sorties de la loi hors passage | 5.2 | jugement d'expert, déclaré au plan |
| Horizon | premier de `age_fin_garantie` et du terme de l'arrêt, **pour les deux méthodes** | 5.6 | QB5c-1 |
| Recouvrement avec P3 | option (A) : maintien dès l'arrêté, P3 inchangé, majorant restitué | 8 | QB5c-2 |
| Deux arrêts d'un assuré | un seul capital : l'arrêt de plus grande valeur | 4.4 | QB5c-8 |
| Unité | clé composite (sinistre, version de la garantie `deces`), type `dossiers` | 4.5 | *vérifié* pour les segments (M6) |

**Arrêts de P8 : aucun atteint.**
1. Aucune loi n'est composée dans `vap_rente()`, dont l'interface est inchangée.
2. L'unité ne demande ni type, ni champ, ni colonne nouveaux : `segments_vue()` range déjà une unité sans dossier par sa clé (argument `sans_dossier`, `R/donnees.R:1447`), *mesuré* sur `SK4|GD3` et `SK3|GD2` (M6).
3. Total `deces` des dix couples : inchangé attendu. *Vérifié* : aucune clause à `TRUE` dans leurs bases (M4, M6) et aucun arrêt du poste nouveau par le bilan (M5). *Hypothèse* jusqu'au rang 3c pour le reste. L'option (C) du recouvrement atteindrait cet arrêt : elle est seulement **proposée** (QB5c-2).
4. 0r ne contredit ni M82, ni M1187, ni M1190 (conclusion de `regulatory`).

## 1. Conventions et notations

- Statuts (E2.25) : exact, asymptotique, approximation numérique, constat de simulation, jugement d'expert. *Vérifié* : mesuré (§ 15) ou lu à l'emplacement cité. *Hypothèse* : à constater au rang indiqué.
- Dates en fin de journée. A : arrêté. E : date d'entrée dans l'état (automate). F : date de fin, exclue ; dernier instant couvert **f = F − 1**. La survie se lit sur (A, f].
- Grille mensuelle d'ancienneté : t_j = `ajouter_mois(E, j)` − 1. Grille annuelle de la loi d'invalidité : g_n = `ajouter_mois(E, 12 n)` − 1. Ce sont les grilles de `passage_pondere` et de `vap_rente()`.
- x : âge à l'entrée en incapacité ; y : âge à l'entrée en invalidité, sous `conventions$age`.
- L(x, t) : survie dans l'incapacité (600-3) ; V(y, t) : survie dans l'invalidité (600-2) ; φ(x, m) : passage du mois m (600-4), rapporté à l'effectif d'origine ; T = 36 : terme lu sur la loi de passage.
- Lecture entre deux pas : `survie_effet()` et `survie_conditionnelle()`, seules règles de la fraction de pas (`R/engagement.R:218`, `:262`), sous `conventions$repartition_annee`.
- Durées : années, `duree_annees()`. Montants : euros. Taux et coefficients : sans unité.

## 2. Ce que les textes imposent (résumé de 0r)

| Point | Conséquence ici |
|---|---|
| Loi n° 89-1009, art. 7-1 ; M1187 | tous les arrêts en cours, contrat en vigueur ou résilié ; « à tout moment » : provision dès l'arrêté |
| Terme : « période d'incapacité ou d'invalidité telle que définie dans le contrat […] couvrant le risque décès » | horizon borné par le terme de l'arrêt (§ 5.6) |
| Cass. 2e civ., 11 déc. 2014, n° 13-25.777 | mortalité **toutes causes** ; un arrêt non déclaré ouvre aussi le maintien : limite (§ 13) |
| R343-3, 1° | provision mathématique : engagement de l'organisme moins engagement des assurés (§ 7.3) ; un même capital ne se compte qu'une fois (§ 8) |
| ANC 142-3 ; 143-12 | taux au plus égal à celui du tarif (référence) ; 143-12 **par analogie** (option PSAP) |
| R343-3, 1°, 2e phrase ; ANC 143-11 | frais : chargement **du tarif** (référence), évaluation suffisante pour liquider (option) |

## 3. Rang 1 — #166 : état de l'arrêt au grain du sinistre

**Constat** (*vérifié*, `R/donnees.R:933-946`) : `etat_sinistre_arret_vue()` ne rend que l'état. `.automate_arret()` (`:767`), seul automate, calcule aussi la date d'entrée, les causes de non-détermination et les rechutes.

**Règle**
- Fonction interne nouvelle `etats_sinistres_arret_vue(vue, famille, id_sinistre)` de `donnees` : une ligne par sinistre, dans l'ordre reçu, colonnes `id_sinistre`, `etat`, `date_entree_etat` (Date), `cause` ; attributs `rechutes_hors_delai` et `rechutes_delai_non_determine`, tirés de l'automate. Aucun second automate.
- `etat_sinistre_arret_vue()` rend l'élément `etat` de cette fonction ; ses lecteurs sont inchangés.
- D11a est inchangé : il ne lit pas les dossiers (plan 0a, P0.3). Un arrêt assuré ailleurs s'enregistre comme sinistre `arret_travail` **avec ses événements d'état**, sans dossier (M1377).
- Sans événement d'entrée, l'automate rend `sans_entree` : D11a tient l'arrêt pour en cours, mais le poste ne peut pas dater l'entrée et s'arrête (§ 9.1).

**Critères (rang 1)**
1. Quatre cas de P0.3 testés : avec dossier, D11a non détecté ; sans dossier et avec événements, non détecté ; sans dossier ni événement, non détecté ; sans sinistre `arret_travail`, détecté.
2. Sur `construite-maintien-01` (§ 11), états et dates d'entrée égaux au tableau du § 11.2 (*mesurés* sur `.automate_arret()`, M4).
3. Un sinistre sans dossier rend la même ligne (`etat`, `date_entree_etat`, `cause`) qu'avec dossier, à exclusions égales. Réserve : une `sortie` sans motif suivie d'une `rechute`, D12 étant déclaré `exclure` pour `engagement`. Si une prestation existe sur un dossier du sinistre, le motif est refusé (`manquant_obligatoire`), D12 n'est pas déterminé, le sinistre est retenu avec la cause `rechute_apres_sortie_sans_motif` et le poste s'arrête (§ 9.1). Sans prestation, avec ou sans dossier, D05 et D12 sont détectés et le sinistre est exclu. Les attributs de rechute dépendent toujours des dossiers (délai lu sur leurs garanties `incapacite`, #408).
4. Vingt-deux couples `identical()` hors empreinte du code.

## 4. Population et unité

### 4.1 Règle

Une unité par couple (sinistre d'arrêt, version de la garantie `deces`) tel que :
1. sinistre `arret_travail` retenu, non exclu pour `engagement`, d'état `incapacite` ou `invalidite` à l'arrêté (rang 1), **avec ou sans dossier** ;
2. une affiliation de l'assuré, retenue et non exclue, couvre la survenance ; elle donne le contrat et le collège. `type_affiliation` n'est pas lu : la **portabilité** est donc incluse (M1188) ;
3. contrat **collectif**, en vigueur ou résilié (M1187) ;
4. version de `deces` du même contrat et du même collège, en vigueur **à la survenance**, qui porte `maintien_deces` = `TRUE` ; garantie de couverture exclue : hors population (`garanties_couverture_exclue()`) ;
5. assuré non décédé et capital non déjà fixé (§ 4.3).

L'arrêt en franchise est inclus : son état est `incapacite`. Une clause à `FALSE` met l'unité hors population, sans lecture de ses autres lignes.

La version se cherche sur la clé (contrat, collège, date), sans dossier : `garantie_en_vigueur_dossiers()` (`R/donnees.R:1279`) part d'un dossier. Son corps est extrait dans `garantie_en_vigueur_cles(vue, code, contrat, college, survenance)`, que l'ancienne fonction appelle : **une seule règle**. Verdict inconnu ou plusieurs versions : `parametre_non_determine`.

### 4.2 Deux contrats

Deux contrats collectifs qui portent chacun la clause ouvrent deux capitaux distincts : deux unités, sans regroupement.

### 4.3 Frontière avec P1, P2 et P4

- Sinistre `deces` de l'assuré, retenu, survenu au plus tard à A : hors population, pour tous ses contrats, **quelle que soit la déclaration de D07a**, et même si ce sinistre est exclu pour `engagement` : l'exclusion retire une ligne du calcul, elle n'établit pas que l'assuré est vivant. Le capital relève de P1 ou de P2, qui ne lisent que les dossiers `deces` (limite, § 13).
- État `deces` par une `sortie` sans sinistre `deces` : hors population par l'état ; le capital relève des tardifs (P4).
- Sinistre `iad` avec un dossier `deces` du même contrat. Un même capital se compte une fois et une seule : la couverture décès n'est éteinte (`etats.csv`, état `iad`) que si le capital est encore dû, P1 ou P2 le portant, ou s'il a été versé.
  - (i) Dossier non clos à capital fixé (`montant_en_vigueur` renseigné), ou dossier clos de motif `regle` ou `depot_cdc`, capital fixé ou non : hors population.
  - (ii) Dossier ouvert sans capital fixé : probabilités de l'unité multipliées par (1 − `probabilite_reconnaissance_iad`) de P1 ; ligne `iad_en_cours`.
  - (iii) Dossier clos d'un autre motif (`refus`, `sans_suite`, `prescription`, `autre`, `extinction`) ou de motif manquant sous D05 (S ou H), capital fixé ou non : sans effet, rien n'étant versé (jugement d'expert prudent pour `prescription`, `autre` et `extinction`).
  - Plusieurs dossiers `iad` du même contrat : un dossier non déterminé arrête l'unité ; à défaut, un seul dossier du cas (i) la retire ; à défaut, un seul facteur (ii), quel que soit le nombre de dossiers ouverts.
  - Le poste ne lit pas les prestations : un capital payé puis un dossier clos par `refus` laisse l'unité dans la population (prudent) ; une clôture `regle` sans prestation la retire, D06 la signalant au bilan.
- Un décès postérieur à A relève du maintien.

### 4.4 Deux arrêts en cours d'un même assuré

Les unités de même (assuré, contrat) forment un groupe : un décès n'ouvre **qu'un** capital. Le poste valorise chacune, retient la plus grande valeur (à égalité, le plus petit `id_sinistre`) et met les autres hors population. Ligne `arrets_multiples` : identifiants, valeur retenue, somme des valeurs écartées.

*Statut* : jugement d'expert. À mortalité égale, la valeur exacte (décès tant qu'un arrêt **au moins** est en cours) est comprise entre le maximum et la somme. *Mesuré* sur K5 (M3) : maximum 36 568,46 ; réunion sous indépendance des sorties, environ 38 249 (approximation, +4,6 %) ; somme 43 566,75 (+19,1 %). Le maximum est donc **légèrement non prudent** : QB5c-8. Aucun cas dans les jeux (plan 0a, P2, (vi)).

### 4.5 Unité restituée

- `id_dossier` = `.identifiant_composite(id_sinistre, id_garantie_souscrite)`, par exemple `SK4|GD3`. L'élément `unites_sans_dossier` (`cle`, `id_sinistre`, `id_garantie_souscrite`) est rendu pour **toutes** les unités.
- `etat` et `date_entree_etat` : ceux de l'automate. `nombre_dossiers` : nombre d'unités retenues, valeur nulle comprise.
- Trois mesures demandées par l'ADR 0010 : segment, *vérifié* (M6) ; `nombre_dossiers` du total, *établi par lecture* (identifiants distincts, `.agreger()`) et à constater au rang 3c ; lisibilité, bonne (deux identifiants séparés par « | »).

## 5. Rang 3a — formules

### 5.1 Expression commune

    PM = Σ_u C(u) × Σ_j R(A, d_j) × p_j × (1 + i)^(−duree_annees(A, d_j)) × (1 + g)

- C(u) : capital (§ 6) ; R : revalorisation contractuelle (§ 6.3) ; i : taux (§ 7) ; g : chargement (§ 7.4).
- p_j : probabilité, vue de A, de mourir en arrêt pendant le pas j ; d_j : date du décès dans le pas.
- Deux lignes d'échéancier par pas, à la même date et à la même probabilité : `capital_unique` (C × R) et `frais` (C × R × g). État `deces`. Les types existent déjà (`TYPES_FLUX_ECHEANCIER`, `R/engagement.R:37`).
- `valeur_actuelle_probable()` refuse un flux daté au plus de A (`:329`) : toutes les dates sont postérieures (§ 5.3).

### 5.2 Mortalité déclarée et plafond

Pour l'état e, de coefficient κ_e, et l'âge a : q'(a) = min(1, κ_e × q(a)). Sur un pas (u, v] : **q_e(u, v) = 1 − S_e(v) / S_e(u)**, où S_e est la survie de `survie_effet()` sur la grille des veilles des dates d'atteinte des âges (celle de `vap_rente()`). La conversion annuel → mensuel est donc celle du moteur : ni division par 12, ni seconde règle. Si S_e(u) = 0, forme directe de `survie_conditionnelle()`.

- **Toutes causes** : la table et le coefficient décrivent la mortalité des assurés en arrêt, quelle que soit la cause.
- **Plafond** : les décès d'un pas ne dépassent pas les sorties que donne la loi de maintien, déduction faite des passages. S'il joue, la ligne `part_deces_plafonnee` donne le nombre de pas ; rien n'est corrigé en silence. Si les passages du mois dépassent les sorties, le plafond est négatif : le décès du pas est nul, le pas est compté, le passage reste lu tel que publié, sauf après l'épuisement de la loi de maintien (§ 5.4, f)), et les autres sorties sont négatives. L'identité du § 5.4, e) tient alors algébriquement, sans être une loi de probabilité. Le contrôle passage ≤ maintien nomme ce dépassement, avant comme après l'épuisement (§ 9.3, M1389) ; `part_deces_plafonnee` ne le remplace pas : elle peut jouer sous des lois cohérentes, et ne dit rien d'un passage publié après l'épuisement.
- **Statut** : jugement d'expert (ADR 0014, point 19, troisième cas). La table et les deux coefficients sont déclarés, sans valeur par défaut.

### 5.3 Pas et date du décès

- Pas : mois d'ancienneté. Bornes : A, les t_j strictement compris entre A et f, puis f.
- `paiement_capital` (nom et liste de P3) : `fin_pas`, d = v ; `milieu_pas`, d = u + ⌊(v − u)/2⌋, ou v si cette date vaut u. La règle de P3 (`R/risque_en_cours.R:317-319`) est extraite dans `date_capital_pas()` d'`engagement`, lue par les deux familles, P3 restant `identical()`.
- Aucun délai de règlement : le capital est daté du décès. Prudent si i ≥ 0.

### 5.4 `maintien_deces_decompose` (recommandée)

**a) Unité en incapacité.** k : ancienneté en mois à A. Pour chaque pas (u, v] du mois m, k ≤ m ≤ T − 1 :
- I(u) = L(x, u) / L(x, A) ; sorties s = I(u) − I(v) ;
- part du passage dans les sorties du mois : π_m = φ(x, m) / (L(x, t_m) − L(x, t_{m+1})), 0 si le mois n'a aucune sortie ;
- **p = min( I(u) × q_inc(u, v) ; (1 − π_m) × s )**.

**b) Passage.** Poids w_m et dates δ_m : `.poids_passage()`, `.part_apres_arrete()` et `.dates_passage()` (`R/engagement.R:5205-5236`), réemployées telles quelles, sous `date_passage_mois`. Au terme T : poids `part_passage_terme` × L(x, T) / L(x, A), date t_T. Une chaîne d'invalidité naît en δ_m si δ_m < f, avec E = δ_m et y = âge en δ_m ; ses probabilités sont multipliées par w_m. Aucun décès n'est compté à l'instant du terme. Une chaîne de poids nul (`part_passage_terme` = 0, ou φ(x, m) = 0) est construite et lue comme les autres : elle peut arrêter l'unité, exiger `entree_hors_domaine` et compter dans `entree_hors_domaine_maintien`, sans effet sur le montant (règle de `passage_pondere`, M1321, #401).

**c) Invalidité** (en cours : E de l'automate, origine o = A ; après passage : E = o = δ_m). Pour chaque pas (u, v] :
- J(u) = V(y, u) / V(y, o), par `survie_conditionnelle()` ;
- **p = min( J(u) × q_inv(u, v) ; J(u) − J(v) )**.

**d) Entrée hors du domaine de 600-2** (61 ans, précédent M1296). Si la cellule d'entrée p(y, 0) est seule hors domaine, paramètre `entree_hors_domaine`, exigé seulement si une chaîne est concernée : `arret` (poste arrêté, `hors_domaine`) ou **`mortalite_seule`** (jusqu'à F, pour toute la chaîne, l'assuré ne sort que par décès : J(v) = J(u)(1 − q_inv), sans plafond). Le nom `survie_certaine` de B5e est écarté : la survie n'est pas certaine quand on paie un décès. La règle vaut pour les unités en invalidité comme pour les passages. Un épuisement postérieur à une cellule d'entrée non publiée n'est pas lu sous `mortalite_seule` (cas exclu par les contraintes du format `anc_600_2`).

**e) Conservation** : à chaque pas, occupations + décès + autres sorties = 1, à 1e-12 près (contrôlé dans la voie 1).

**f) Loi épuisée.** Un effectif nul publié (probabilité de rester nulle) épuise la loi : la survie est nulle au-delà (*résultat exact*), les anciennetés suivantes ne sont pas lues et ne donnent aucun motif d'arrêt (règle du noyau). Les pas s'arrêtent à la première de F − 1 et de la date d'épuisement, soit la fin de l'ancienneté dont la probabilité de rester est nulle. En incapacité, aucun passage postérieur n'est lu et aucune chaîne du terme n'est construite, même si l'épuisement tombe au terme T. Épuisement au plus tard à l'origine (A, ou naissance de la chaîne) : `hors_domaine`. `entree_hors_domaine` n'est pas concerné : il vise une cellule d'entrée non publiée. Sous `force_constante`, une loi d'incapacité épuisée dans le mois en cours à A donne L(x, A) = 0 dès l'intérieur du mois : l'unité est arrêtée `hors_domaine` (règle de `passage_pondere`), alors que `uniforme` la calcule. En invalidité, la forme directe de `survie_conditionnelle()` calcule sous les deux conventions : la survie est nulle dès l'instant qui suit l'origine.

**Approximations** (statut : approximation numérique)
- Le taux de décès s'applique à l'occupation de **début** de pas. *Mesuré* : l'exposition moyenne du pas donnerait 0,5 à 0,6 % de moins sur K2, K5A et K9. Sens prudent.
- Recouvrement d'exposition du mois de passage, entre δ_m et la fin du mois : I(u) × q_inc couvre déjà ce mois. Sens prudent.
- `milieu_pas` contre `fin_pas` : −0,03 % sur le poste (116 098,65 contre 116 059,81).

### 5.5 `temporaire_deces_arret` (alternative, point prudent)

Aucune sortie autre que le décès. Coefficient κ* : κ_inv pour une unité en invalidité, **max(κ_inc, κ_inv)** pour une unité en incapacité. Avec D(A) = 1 : p = D(u) × q*(u, v) et D(v) = D(u) × (1 − q*(u, v)), sur les bornes du § 5.3, **jusqu'à la même date F**. Aucune loi de maintien ni de passage n'est lue, ni exigée au plan.

**Majorant.** Conditions : (i) facteur R × (1 + i)^(−t) non croissant (un palier du 1er janvier peut le faire croître localement) ; (ii) κ* au moins égal à chaque coefficient appliqué ; (iii) aucune probabilité de rester supérieure à 1 ; (iv) passages de chaque mois au plus égaux aux sorties ; (v) mêmes bornes de pas et aucune exposition comptée deux fois.
- Unité en **invalidité** : (v) est satisfaite. Sous (i) à (iii), si a_j est la probabilité de ne pas être mort en arrêt, a_{j+1} ≥ a_j (1 − q*_j) et la valeur est majorée (*résultat exact*, sommation d'Abel).
- Unité en **incapacité** : (v) ne l'est pas, une chaîne née en δ_m étant exposée dans un mois déjà couvert par I(u) × q_inc. La majoration est une *approximation*, *constatée* sur chaque unité du § 11, avec revalorisation nulle comme aux paramètres de G1 (M2). Contre-exemple mesuré sur des lois cohérentes presque sans autre sortie que décès et passage : +0,77 % sous `milieu_mois`, +2,35 % sous `debut_mois`.
- (iii) est assurée en amont : 600-2 refuse une hausse à l'import ; 600-3 la lit hors domaine et l'unité est arrêtée `hors_domaine`. (iv) n'est pas assurée à l'import (§ 13).

### 5.6 Date de fin (QB5c-1)

    F = .date_fin_service(naissance, min(age_fin_garantie, âge de terme de l'arrêt))

**Âge de terme de l'arrêt**, dans cet ordre :
1. `age_fin_service` de la version `invalidite` du **contrat qui couvre le décès**, même collège, en vigueur à la survenance ;
2. à défaut, celui de sa version `incapacite` ;
3. à défaut (arrêt assuré ailleurs), paramètre **`age_fin_arret`** du plan (entier, 50 à 70), exigé seulement si une unité est concernée ; ligne `terme_arret_declare`.

« À défaut » s'entend de l'absence de toute version retenue de la garantie en vigueur à la survenance. Une version trouvée dont `age_fin_service` n'est pas déterminé (absent, refusé, ambigu, exclu), un verdict inconnu ou plusieurs versions arrêtent l'unité (`parametre_non_determine`), sans lecture du rang suivant.

Un `age_fin_garantie` inférieur au terme de l'arrêt limite la provision (lecture (a) de R-1) et lève la ligne `fin_garantie_avant_terme`. Si F ≤ A + 1, l'unité vaut 0 et reste restituée.

**Borne de la temporaire.** Le recensement (§ 6.1) la menait à `age_fin_garantie`. Elle provisionnerait alors cinq années (62 à 67 ans) pendant lesquelles l'assuré n'est plus en arrêt, au-delà de ce qu'exige l'article 7-1 (0r, R-1, § 5). *Mesuré*, base construite, paramètres de G1 : 300 091,53 avec la borne commune, **468 512,08** jusqu'à `age_fin_garantie` ; K8, qui a passé 62 ans, passerait de 0 à 35 519,34. **Écart au recensement visé**, soumis au mainteneur.

**Au-delà de 62 ans.** 600-2 ne donne rien après 62 ans. Une loi lue au-delà de sa borne arrête le poste (`hors_domaine`, règle de B5b). La ligne `borne_loi_maintien` compare la borne à l'`age_fin_service` de chaque version lue. Son dépassement n'arrête rien si `age_fin_garantie` termine l'horizon avant la borne. Un terme déclaré par `age_fin_arret` n'a pas de version : l'arrêt survient alors sans cette ligne. Les pensions servies plus tard (CSS, L341-16 et L341-17) ne sont pas modélisées : limite.

### 5.7 Complément au recensement (E2.16)

La forme décomposée est une pratique attestée : un mémoire d'actuaire diffusé par l'Institut des actuaires (mortalité des invalides de Malakoff Humanis, § 3.3, p. 21 et 22 ; auteur et année non lus dans le PDF, vraisemblablement la source [S1] de #14) écrit la même somme (incapacité en cours, invalidité en attente, invalides), arrêtée à 62 ans et actualisée au milieu du pas. Il emploie un taux de mortalité, sans plafond. Son annexe A.2 (p. 82 et 83) décrit deux méthodes absentes du recensement :

| Méthode | Statut proposé | Motif |
|---|---|---|
| Coefficient de barème × capital sous risque | **écartée** | barème construit à taux et lois fixes, non versé au dépôt ; les « tables BCAC » ne sont pas une source |
| Provision de la prime exonérée | **écartée** | demande un taux de prime par tête, absent de la base, et un portefeuille large |

Références : Dickson, Hardy et Waters, 3e éd., 2020, chap. 8 (cadre multi-états ; *vérifiée au recensement*, non relue ce jour) ; mémoire ci-dessus (*lu ce jour*, SHA-256 `d13c4a2e…`), source secondaire, sans valeur réglementaire.

## 6. Capital

### 6.1 Règle de P1 réemployée

- `.voie_capital()` choisit la voie sur la version `deces` : `capital_forfaitaire`, sinon reconstitution.
- Reconstitution : assiette × (`taux_capital` + `majoration_conjoint` × `taux_conjoint` + `majoration_enfant` × `nombre_enfants`), structure familiale **du plan** (la famille au jour d'un décès futur n'est pas connue).
- Assiette : `.assiette_affiliation()` à la survenance de l'arrêt (salaire non revalorisé entre l'arrêt et A : limite).
- La formule de la branche « non instruit » de `.reconstituer_capital()` est extraite dans `.capital_structure_familiale()`, appelée par P1, P2, les tardifs et le poste : **une implémentation**, sorties existantes `identical()`.
- `structure_familiale` du poste doit égaler celle de P1 (règle Q9, `R/plan.R:747-765`), sinon `plan_invalide`.

### 6.2 Données manquantes

| Défaut | Traitement |
|---|---|
| D03a, naissance de l'assuré | exclue (X) : unité hors population ; `regle` : `age_entree_d03a` du poste, exigé si une unité en a besoin ; sinon `parametre_non_determine` |
| D03c, salaire | hypothèse du poste ou de `tous` ; refus R2 et R1 différés, comme P1 |
| D03h, taux du tarif | hypothèse déclarée (0 % : M86) ; code D03h si `taux_tarif` est le taux retenu |
| D08 sous `regle` | unité en incapacité : ancienneté depuis la survenance du sinistre initial (règle de B5e) ; unité en invalidité : sans effet ni code, l'ancienneté de 600-2 courant depuis l'entrée en invalidité |

### 6.3 Revalorisation avant le décès

Nœud `revalorisation$maintien_garantie_deces`, de la forme de `revalorisation$rentes` : `regle` = `palier_1er_janvier`, `contrat_en_cours$taux_futur`, `contrat_resilie$taux_futur`. Le second taux s'applique aux 1ers janvier postérieurs à `contrats.date_fin`. Calcul par `facteur_revalorisation()`. L'article 7-1 est muet sur ce point : hypothèse déclarée. La revalorisation **après** le décès relève de P1 : limite.

## 7. Rattachement, taux, frais, engagement des assurés

### 7.1 Option `rattachement` (M82)

Paramètre du poste, sans défaut : `provision_mathematique_vie` ou `psap_arret_travail`. Il fixe la colonne `provision` de la cellule (`postes.csv` porte la référence ; le plan prime, lu en un seul lieu par `.postes_plan()` et par la famille), le contrôle du taux et le chargement lu. **Aucune probabilité ni aucun capital n'en dépend.**

### 7.2 Taux

| `rattachement` | `taux$deces$maintien_garantie_deces$comptes_sociaux` | Lignes d'indicateur |
|---|---|---|
| `provision_mathematique_vie` | réel, ou `taux_tarif` (taux de la version de chaque unité, D03h compris) | `tarif_vie` (contrôle contre le taux du tarif, 142-3) ; `A132_1` à la date d'effet et à l'arrêté (indicateur) : une ligne par version valorisée |
| `psap_arret_travail` | réel ; `taux_tarif` refusé (`plan_invalide`) | `ANC_143_12`, une ligne par poste, même arrêté ou vide ; détail complété de **`;par_analogie`** (QB5c-5) |

- L'exigence de `tables$serie_tme$fin_fenetre_143_12` naît de la **valeur** `psap_arret_travail`, non d'une méthode : condition ajoutée dans `.v_tables()`, `METHODES_ANC_143_12` et `FAMILLES_ANC_143_12` inchangées.
- Un dépassement est signalé, jamais refusé (M62).
- La lecture « taux du tarif ou D03h » existe deux fois (`R/engagement.R:3475-3485`, `R/risque_en_cours.R:542` et suivantes). Elle est extraite dans une fonction d'`engagement` lue par les trois postes, sans changement de résultat.
- Mutuelles : `A132_1` reçoit la mention `;mutuelle_par_interpretation` (QB5c-4). Aucun des vingt-deux couples n'a ce type d'organisme (M6).

### 7.3 Engagement des assurés et reprise

La provision retranche en principe les cotisations futures. Elles sont posées à zéro : exonération pendant l'arrêt, ou contrat résilié. La base ne porte ni l'exonération ni la reprise par un nouvel organisme. Deux entrées exigées, à une seule valeur en v1, rendent ces hypothèses visibles dans la fiche : `engagement_assures` = `nul` et `reprise_nouvel_organisme` = `aucune` (QB5c-7).

### 7.4 Frais

| `rattachement` | Entrée exigée | Sens |
|---|---|---|
| `provision_mathematique_vie` | `taux_chargement_gestion` | chargement de gestion **du tarif** (R343-3, 1°), sur toute la période de maintien : lecture par assuré exonéré |
| `psap_arret_travail` | `taux_chargement_psap` | évaluation suffisante pour liquider (143-11, par analogie), hors frais de l'arrêt lui-même |

Chemin : `frais$deces$maintien_garantie_deces$comptes_sociaux`. L'entrée de l'autre rattachement est refusée (`plan_invalide`) : les deux ne se cumulent jamais.

## 8. Recouvrement avec P3 collectif (QB5c-2)

P3 (`provisions_collectives()`, `R/risque_en_cours.R:730`) porte la part non échue des cotisations décès de tout le contrat, assurés en arrêt compris.

| Option | Effet | Avis |
|---|---|---|
| **(A)** maintien dès l'arrêté, P3 inchangé | double compte partiel, **au plus** égal à la part de P3 des assurés en arrêt | **recommandée** : seule à satisfaire « à tout moment » sans toucher P3 ; prudente ; bornée et restituée |
| (B) maintien à la fin de la période cotisée | aucun double compte, mais une cotisation moyenne tient lieu du risque d'un assuré en arrêt | écartée : sous-provisionne |
| (C) maintien dès l'arrêté, P3 réduit | conforme sous les deux lectures de 0r | **change P3, donc une provision totale existante** (P8, (3)) ; demande une cotisation par assuré, que la base ne porte pas ; à traiter dans une issue propre (§ 16) |

**Mesures** (M3, M6)

| Base, arrêté 2025-12-31 | P3 collectif | Part des assurés en arrêt, au prorata des salaires : borne du double compte sous (A) | Retrait sous (B) |
|---|---|---|---|
| `construite-maintien-01`, CT1 | 5 653,15 | 4 889,50 (base chargée en arrêts à dessein) | 7 505,84 |
| `v1-modeste-08`, clause forcée à `TRUE` en mémoire, paramètres de G1 sauf la structure familiale du jeu (0,55 et 0) et un taux de 0,01 | 72 361,65 (brut de chargement) | **725,66**, soit 1,0 % de P3 et 1,2 % du maintien (58 528,02) | environ 6 528 (capital × décès, avant actualisation) |

- Part des neuf arrêts en cours (huit incapacités, une invalidité), aux salaires des affiliés à l'effet de chaque période de cotisation, assiette de la cotisation émise par le simulateur : 725,66, exact pour ce jeu, brut de chargement. À l'arrêté, le prorata donne 714,75 (chiffre de la version `0.1.0`). Les 783 € et dix arrêts de 0r comptent à tort SI0160, entré et sorti le 12/12/2023.
- Sous (B), le montant retiré est environ neuf fois la part de P3 censée le couvrir sur `-08`.

**Restitution sous (A)** : ligne `recouvrement_prorata`, une par poste non vide ; `valeur_retenue` = valeur du poste due aux décès des douze mois qui suivent A, majorant du double compte pour des cotisations annuelles ou plus courtes. La table `cotisations` n'est **pas** lue : une cotisation refusée ne doit pas arrêter ce poste. G1 : 25 038,64.

## 9. Arrêts, refus, statut, indicateurs

### 9.1 Ordre

1. Arrêts du bilan (`postes_a_arreter()`) ; garantie invisible (tout dossier rendu par `dossiers_garantie_invisible()`, quelle que soit sa garantie, comme P1 et P2) ; lignes refusées lues par une unité.
2. Par unité, plus petite clé (§ 4.5) dans l'ordre des octets (`SK11|GD1` précède `SK1|GD1`), puis premier motif : `parametre_non_determine` (état de cause `date_inconnue`, `sans_entree` ou `rechute_apres_sortie_sans_motif` ; état `incapacite` ou `invalidite` de survenance inconnue (absente, refusée de portée ligne, tenue pour inconnue par D02a sous H) ou postérieure à A, ou de `date_entree_etat` `NA`, `cause` valant alors `NA` ; clause, version, `age_fin_garantie` ou voie du capital non déterminés ; naissance), `affiliation_non_determinee`, `assiette_non_determinee`, `hors_domaine`, `hors_axes`.
3. Poste non arrêté, refus de lecture différés : D03c (R2, R1), D03h (R2), puis R1 `plan_incomplet` d'`age_entree_d03a`, `age_fin_arret`, `entree_hors_domaine`.

- Les lois d'une unité se lisent dans l'ordre : mortalité ; ancienneté au-delà du terme T (`hors_axes`) ; maintien d'incapacité et passage ; maintien d'invalidité. L'unité s'arrête à la première lecture qui échoue ; `hors_domaine` précède `hors_axes` au sein d'une même lecture. Une ancienneté postérieure à l'épuisement d'une loi n'est pas lue (§ 5.4, f)).
- L'appel du calcul suppose naissance et date d'entrée retenues (après D03a et D08) et connues, cette dernière au plus A ; à défaut, erreur interne : l'adaptateur a arrêté le poste avant, y compris pour une unité au terme atteint.
- Une survenance absente ou refusée arrête le poste au point 1, sous le motif de la ligne (`manquant_obligatoire`, `D02c`), comme en B5. Les autres cas donnent `parametre_non_determine`.
- Quand l'état ou la survenance n'est pas déterminé, l'appartenance se lit à trois valeurs : le poste s'arrête si une version `deces` collective, retenue et de couverture non exclue, d'un (contrat, collège) auquel l'assuré est ou a été affilié porte `maintien_deces` `TRUE` ou non déterminé, sans condition de date ; si toutes portent `FALSE`, l'unité est hors population et n'arrête rien.
- Les sinistres exclus pour `engagement` sont écartés avant toute lecture de `cause`.
- `sortie_sans_motif` : hors population (D05), comme B5.
- Incapacité dont l'ancienneté dépasse le terme T : `hors_axes`, comme B5e ; A = t_T : chaîne du terme seule.
- Une unité hors population (clause `FALSE`) n'arrête jamais le poste.

### 9.2 Statut

`jugement_expert` pour toute unité, valeur nulle comprise. Codes de `hypotheses_defaut` : D03a, D03c, D03h, D08 et ceux de la vue. Poste sans unité : montant 0, `exact`, comme P2 aujourd'hui (*mesuré*, M7).

### 9.3 Indicateurs, dans cet ordre

| Code | Grain | Contenu |
|---|---|---|
| `coherence_passage_maintien` | (âge, mois) fautif de la loi de passage | existant (spécification de B5, § 2.5 ; B5e, § 3.2) : `valeur_regle`, sortie du mois rapportée à l'effectif d'origine, 0 après l'épuisement ; `valeur_retenue`, passage publié ; `depassement` TRUE |
| `coherence_passage_maintien_non_comparee` | cause de points non comparés | existant : `valeur_retenue`, nombre de points ; `valeur_regle` et `depassement` NA |
| `ANC_143_12`, ou `tarif_vie` et `A132_1` | § 7.2 | taux |
| `borne_loi_maintien` | version | existant (B5b) |
| **`maintien_deces_presume`** | version | #106, § 9.4 |
| `maintien_capital_seul` | version valorisée | contrat qui porte `rente_conjoint`, `rente_education` ou `double_effet` : prestations ouvertes en maintien non provisionnées (M1190) |
| `fin_garantie_avant_terme` | unité | `valeur_regle` : âge de terme de l'arrêt ; `valeur_retenue` : `age_fin_garantie` |
| `terme_arret_declare` | unité | `age_fin_arret` du plan employé |
| `arrets_multiples` | (assuré, contrat) | § 4.4 |
| `iad_en_cours` | unité | § 4.3 |
| `rechute_hors_delai`, `rechute_delai_non_determine` | unité | #408 : **signal**, jamais un arrêt |
| `entree_hors_domaine_maintien` | unité | nombre de chaînes sous `mortalite_seule` |
| `part_deces_plafonnee` | unité | `valeur_retenue` : nombre de pas plafonnés |
| `recouvrement_prorata` | poste | § 8 |
| `maintien_limites` | poste | détail fixe : `arrets_non_declares;rechute_apres_resiliation;exoneration_supposee;reprise_non_connue` |
| `hors_axes_derniere_valeur` | unité | existant |

Un poste sans unité n'émet que les lignes du contrôle passage ≤ maintien (sous `maintien_deces_decompose`), `ANC_143_12` (sous l'option) et `maintien_deces_presume`. Cette dernière ne dépend d'aucune unité : un poste arrêté l'émet aussi, sauf refus des données qu'elle lit (§ 9.4). Un poste arrêté émet aussi `ANC_143_12` (sous l'option) et `borne_loi_maintien` (sous `maintien_deces_decompose`), celle-ci sauf si un arrêt du bilan rend la population illisible : aucune version n'est alors établie. `depassement` vaut TRUE pour `fin_garantie_avant_terme` et `part_deces_plafonnee`, NA pour `maintien_capital_seul`, `terme_arret_declare`, `arrets_multiples`, `iad_en_cours`, `entree_hors_domaine_maintien`, `recouvrement_prorata` et `maintien_limites`. La somme écartée d'`arrets_multiples` est dans `detail` (`somme_ecartee=…`, arrondie au centime : le texte se compare exactement).

**Contrôle passage ≤ maintien (M1389)**
- **Lieu.** Orchestration, juste après `resoudre_tables()`, au seul lieu d'appel existant (`.indicateurs_passage_maintien()` ; B5e, § 4.4). La fonction de contrôle est inchangée. Ses lignes précèdent les indicateurs du poste et suivent `hausse_loi_maintien`, ligne existante dont la règle de poste ne change pas.
- **Condition.** La méthode déclarée du poste lit la loi de passage : `maintien_deces_decompose`. Le couple de lois est celui de la transition qui porte l'usage de part, chez les garanties liées par `maintien_garantie_deces` : `maintien_incapacite` et `passage_invalidite`. Sous `temporaire_deces_arret`, aucun appel pour ce poste, même si le plan déclare ces tables.
- **Grain.** Une fois par couple de lois, jamais par unité ni par référentiel, sous le poste `maintien_garantie_deces` et la garantie `deces`.
- **Plusieurs garanties lisent les mêmes lois.** Chaque garantie lectrice porte le signalement une fois, sous son premier poste lecteur dans l'ordre de `postes.csv` : `maintien_garantie_deces` pour `deces`, `invalidite_en_attente` pour `incapacite`. Les lignes ne diffèrent alors que par `poste` et `garantie` ; elles décrivent le même défaut et ne s'additionnent pas. Les lignes d'une garantie ne dépendent donc pas des autres garanties du plan.
- **Indépendance des unités.** Le contrôle porte sur les lois du plan, à tous les âges et mois publiés, non sur les seules cellules lues. Il est émis pour un poste sans unité, pour un poste dont toutes les unités sont en invalidité (aucune ne lit alors la loi de passage) et pour un poste arrêté.
- **Effet.** Signalement seul : ni refus, ni arrêt, ni montant, ni statut changé.

### 9.4 #106 : `maintien_deces_presume` (rang 3b)

- Garantie `deces` d'un contrat collectif, retenue, en vigueur à l'arrêté, `maintien_deces` = `FALSE`, dont le même contrat **et** le même collège portent `incapacite` et `invalidite` en vigueur à l'arrêté. Condition suffisante seulement (I1 (a)) ; `depassement` TRUE, valeurs NA, détail `id_contrat=…;id_garantie_souscrite=…`.
- Signalement seul : ni montant, ni arrêt, ni défaut du dictionnaire.
- **Condition non établie : aucune ligne.** Cas : clause manquante ; nature ou collège refusé ; garantie `deces` ou garantie d'arrêt dont une date est inconnue ou refusée ; `contrats` ou `garanties_souscrites` refusée en portée table, ou refus de portée colonne d'une colonne lue. Aucune valeur refusée n'est lue. Le bilan de la base nomme déjà la donnée : pas de second signalement. L'absence de ligne ne vaut pas conformité de la clause.
- **Exclusions pour `engagement`.** Garantie `deces` de couverture exclue : aucune ligne (§ 4.1, point 4). Garantie `incapacite` ou `invalidite` exclue : elle compte comme portée, l'exclusion retirant une ligne du calcul, non du régime (I1 (a)). Sans portée par les déclarations de la version `1.6` : une version exclue sous D02a ou D03i n'est jamais en vigueur.
- **« En vigueur à l'arrêté »** se lit sur les dates de la version de la garantie, bornes incluses ; `contrats.date_fin` n'est pas lue. Un contrat résilié dont les garanties n'ont pas de `date_fin` donne donc une ligne : la résiliation est sans effet sur le maintien (art. 7-1 ; M1187). Si les garanties sont closes à la résiliation, aucune ligne (§ 13).
- **Émission** : une ligne par garantie souscrite, une fois par poste, jamais par référentiel ni par unité ; établie avant les arrêts du poste, donc émise aussi par un poste arrêté.
- *Mesuré* (M4 ; remesuré au rang 3b, avec recompte indépendant sur les jeux), aux deux arrêtés : `-04` 5, `-06` 6, `-07` 5, `-08` 6 ; `construite-deces-02` 0. À son seul arrêté, `construite-maintien-01` 1 (GD4). Aucune des précisions ci-dessus ne change ces décomptes.

## 10. Rangs 2 et 3c — catalogue et plan

### 10.1 Rang 2 (#413) : catalogue

```csv
# usages_tables.csv
deces,mortalite_arret_travail,mortalite,age|age;generation,FALSE
# liens.csv
deces,incapacite,maintien_garantie_deces
deces,invalidite,maintien_garantie_deces
```

- `flux.csv` et `transitions.csv` **inchangés**. Ajouter `incapacite` ou `invalidite` aux états payeurs de `deces` ferait exiger leurs lois par `lois_garantie()` dans tous les plans du décès.
- `garanties_liees_maintien(catalogue, garantie)` de `garanties`, seule lecture du lien ; `.usages_exiges()` cherche la ligne d'usage d'une loi liée chez ces garanties (précédent : `garantie_liee_passage()`).
- Plan dont le périmètre porte `deces` **et** `incapacite` ou `invalidite` : `.v_liens()` exige alors `liens$deces$<liée>$maintien_garantie_deces` = `list()` (*lu*, `R/plan.R`, `.v_liens()`). Même règle que `passage`. Aucun couple n'est dans ce cas.

### 10.2 Rang 2 : part déclarée du décès (QB5c-6)

```r
tables$mortalite_arret_travail <- list(
  identifiant = , empreinte = , statut = , hors_axes = ,
  surmortalite = list(incapacite = <réel >= 0>, invalidite = <réel >= 0>))
```

- **Une déclaration, par état**, lue par tout poste qui en dépend. Chaque état a une seule loi non décomposée (`transitions.csv`) : l'état désigne la loi, comme le veut le point 19 de l'ADR 0014.
- **Écart au chemin *proposé* au plan 0a** (sous l'entrée de chaque loi) : la temporaire ne lit aucune loi de maintien. Ce chemin l'obligerait à déclarer deux tables qu'elle ne lit pas, défaut que le plan 0a reproche lui-même à `usage_part`.
- Coefficient 0 admis (aucun décès dans l'état), jamais supposé. Une seule table, sans distinction de sexe en v1 : `list(F, M)` est refusée. Pas annuel exigé.
- Exigée, avec `surmortalite`, quand une méthode déclarée est dans **`METHODES_MAINTIEN_DECES`** (liste unique de `garanties` : les deux méthodes). Hors de ce cas, admise et canonisée. Absente ou partielle alors qu'elle est lue : `plan_incomplet` ; hors bornes : `plan_invalide`.

**Critères (rang 2)**
1. Les vingt-deux plans sans l'entrée restent admis ; couples `identical()` hors empreinte du code.
2. Entrée complète admise et canonisée ; un coefficient absent, `plan_incomplet` ; négatif ou non fini, `plan_invalide` ; `surmortalite` sur un autre usage, `plan_invalide`.
3. Exigence testée par appel direct du validateur avec une méthode de `METHODES_MAINTIEN_DECES`.
4. `usage_part`, `METHODES_PART` et `passage_pondere` inchangés.
5. Lien inconnu ou garantie liée absente du catalogue : refus existants.

### 10.3 Rang 3c : poste et lectures

```csv
deces,maintien_garantie_deces,engagement,dossiers,,,provision_mathematique_vie,TRUE,maintien_deces_decompose;temporaire_deces_arret,
```

`lectures.csv` : les quarante-huit colonnes de `lectures_poste.csv` (§ 15), toutes au dictionnaire `1.6` (*vérifié*, M5) : `extraction` (type d'organisme), `contrats`, `garanties_souscrites` (dont `maintien_deces`, `taux_technique_tarif`), `parametres`, `assures`, `affiliations`, `sinistres`, `evenements`, `dossiers`. Ni `cotisations`, ni `prestations`, ni `famille`.

### 10.4 Paramètres du poste

| Paramètre | Domaine | Décomposée | Temporaire |
|---|---|---|---|
| `rattachement` | § 7.1 | exigé | exigé |
| `structure_familiale` | égale à P1 | exigé | exigé |
| `paiement_capital` | `fin_pas`, `milieu_pas` | exigé | exigé |
| `engagement_assures` | `nul` | exigé | exigé |
| `reprise_nouvel_organisme` | `aucune` | exigé | exigé |
| `date_passage_mois` | liste de B5e | exigé | inconnu |
| `part_passage_terme` | [0 ; 1] | exigé | inconnu |
| `entree_hors_domaine` | `arret`, `mortalite_seule` | si concerné | inconnu |
| `age_fin_arret` | entier, 50 à 70 | si concerné | si concerné |
| `age_entree_d03a` | entier, 16 à 70 | si concerné | si concerné |

- « Inconnu » : `plan_invalide`. « Si concerné » : refus de lecture R1.
- Si le plan déclare aussi `passage_pondere`, `date_passage_mois` et `part_passage_terme` doivent y être égaux, sinon `plan_invalide` (précédent de QB5f-8).
- Tables exigées par la décomposée : `maintien_incapacite`, `passage_invalidite` (avec `convention_cohorte`), `maintien_invalidite`, `mortalite_arret_travail`, `serie_tme`. Par la temporaire : les deux dernières.
- Taux, frais et revalorisation : § 6.3, § 7.2, § 7.4, exigés avec le poste.

### 10.5 Plans des dix couples du décès (QB5c-9)

| Couples | Méthode | Tables ajoutées |
|---|---|---|
| J1 à J4, C1, C2, V1, V2 (`recommandees`) | `maintien_deces_decompose` | `maintien_fictif_b5`, `passage_fictif_b5e`, `maintien_invalidite_fictif_b5b`, `mortalite_fictive_v1_03` |
| C3, C4 (`alternatives`) | `temporaire_deces_arret` | `mortalite_fictive_v1_03` |

Autres valeurs, communes : celles de G1 (§ 11.3), structure familiale de P1 de chaque plan, `rattachement` `provision_mathematique_vie`, revalorisation 0 et 0. Ni `age_fin_arret`, ni `entree_hors_domaine`, ni `age_entree_d03a` : aucune unité ne les lit. Les lois sont résolues et contrôlées sans qu'aucune unité les lise ; `maintien_fictif_b5` n'a aucune transition croissante (*mesuré*, M6). `hors_axes` = `refus`.

## 11. Base `construite-maintien-01` (M1378)

### 11.1 Contrats (fonction de `tests/`, arrêté 2025-12-31, extraction 2026-01-31, institution de prévoyance)

| Contrat | Garantie `deces` | Autres garanties | Rôle |
|---|---|---|---|
| CT1 | GD1 : clause `TRUE`, tarif 0,01, taux 2 ; 0,5 ; 0,25, fin 67 | GI1, GV1 (fin 62) | référence ; cotisation 12 000 du 2025-07-01 au 2026-06-30 |
| CT2 | GD2 : comme GD1 | GI2, GV2, GC2 (`rente_conjoint`) | **résilié** le 2025-06-30 |
| CT3 | GD3 : clause `TRUE`, **tarif manquant** (D03h = 0), forfait 80 000, fin 65 | aucune | **arrêt assuré ailleurs** |
| CT4 | GD4 : clause **`FALSE`** | GI4, GV4 | #106 |
| CT5 | GD5 : comme GD1, fin **60** | GI5, GV5 (fin 62) | R-1 |

La base est acceptée par le package à la tête : seul D03h est détecté, aucun refus (*mesuré*, M7).

### 11.2 Cas

| Cas | Naissance | Sinistre, survenance | État à A, entrée | Salaire | Objet |
|---|---|---|---|---|---|
| K1 | 1980-03-12 | SK1, 2025-05-16 | incapacité, 2025-05-16 | 36 500 | chemin complet |
| K2 | 1972-08-05 | SK2, 2022-03-10 | invalidité, 2023-09-01 | 42 000 | invalidité en cours |
| K3 | 1967-03-10 | SK3, 2025-01-20 | incapacité, 2025-01-20 | 30 000 | contrat résilié |
| K4 | 1975-10-20 | SK4, 2025-04-01, **sans dossier** | incapacité, 2025-04-01 | (forfait) | arrêt ailleurs, `age_fin_arret` |
| K5 | 1978-10-25 | SK5A, 2020-02-01 ; SK5B, 2025-09-10 | invalidité, 2022-02-01 ; incapacité, 2025-09-10 | 38 000 | deux arrêts, un capital |
| K6 | 1990-06-15 | SK6, 2025-10-20 | incapacité, 2025-10-20 | 24 000 | **portabilité** |
| K7 | 1983-04-18 | SK7, 2025-08-01 | incapacité, 2025-08-01 | 33 000 | clause `FALSE` : hors population |
| K8 | 1963-06-30 | SK8, 2021-01-10 | invalidité, 2022-06-01 | 40 000 | terme atteint : 0 |
| K9 | 1968-04-12 | SK9, 2022-01-10 | invalidité, 2024-01-01 | 45 000 | `age_fin_garantie` avant le terme |
| K10 | 1970-01-15 | SK10, 2025-03-01 ; SK10D, décès 2025-11-20 | décès | 36 000 | frontière avec P1 |
| K11 | 1966-02-10 | SK11, 2025-09-01 | incapacité, 2025-09-01 | 50 000 | passages à 61 ans |

La lettre complète de la base est `base.R` (§ 15) ; `coder-approfondi` la transcrit dans `tests/b5c_bases.R`.

### 11.3 Plans et couples

| | **G1**, `maintien_construite` | **G2**, `maintien_construite_alternative` |
|---|---|---|
| Méthode | `maintien_deces_decompose` | `temporaire_deces_arret` |
| `rattachement` | `provision_mathematique_vie` | `psap_arret_travail` |
| Taux | `taux_tarif` | 0,015 ; `fin_fenetre_143_12` = `mois_clos_arrete` (sans effet sur le montant ; plafond 0,0225 sous les deux valeurs admises) |
| Frais | `taux_chargement_gestion` 0,005 | `taux_chargement_psap` 0,01 |
| Passage | `milieu_mois` ; terme 0,5 ; `mortalite_seule` | — |

Communs : `surmortalite` 2 (incapacité) et 4 (invalidité) ; `milieu_pas` ; `age_fin_arret` 62 ; revalorisation 0,01 (en cours) et 0 (résilié) ; structure familiale 0,6 et 1,2, d'où un capital de 2,6 × salaire ; conventions des plans de B2 ; tables du § 10.5, la mortalité servant aussi à `mortalite_tarif`. Autres postes : ceux de `b2_plan()`, avec `taux_chargement_psap` 0,01 (P1), `taux_chargement_cotisation` 0,05 (P3), revalorisation légale 0,02 en 2025 ; D03h = 0 pour les deux référentiels ; `d07b_mois` 6. Échéanciers restitués : liste courte K2, K3, K9 (volume). État : `a_produire` au rang 3c.

Contrôle passage ≤ maintien (§ 9.3) : G1, un appel, **aucune ligne** (`maintien_fictif_b5` et `passage_fictif_b5e`, *mesuré* par appel direct) ; G2, aucun appel. À constater dans le résultat au rang 3c.

### 11.4 Valeurs attendues (euros)

| Unité | Capital | G1 | G2 | Temporaire aux paramètres de G1 |
|---|---|---|---|---|
| `SK1\|GD1` | 94 900 | 7 396,3506336570 | 54 275,3749956796 | 56 207,6927127478 |
| `SK2\|GD1` | 109 200 | 36 173,4893650960 | 46 930,4307715651 | 47 675,0748841847 |
| `SK3\|GD2` | 78 000 | 4 336,8159114112 | 16 371,5033279768 | 16 416,5424078807 |
| `SK4\|GD3` | 80 000 | 6 884,8549545261 | 40 443,2050350336 | 43 901,0672759122 |
| `SK5A\|GD1` | 98 800 | 36 568,4630825205 | 54 823,2983959162 | 56 567,6003956251 |
| *SK5B, écarté* | 98 800 | *6 998,2892323758* | *54 810,5621869152* | *56 554,4521557337* |
| `SK6\|GD1` | 62 400 | 2 899,3779562315 | 39 603,4630380521 | 42 310,2457359745 |
| `SK8\|GD1` | 104 000 | 0 | 0 | 0 |
| `SK9\|GD5` | 117 000 | 16 070,7283674754 | 17 310,6664685689 | 17 321,2667249870 |
| `SK11\|GD1` | 130 000 | 5 768,5739288012 | 19 688,3071741627 | 19 692,0416793801 |
| **Poste** (9 unités) | | **116 098,6541997188** | **289 446,2492069551** | 300 091,5318166921 |

**Deux voies**
- **Voie 1**, `v1_markov.R` : chaîne de Markov à états élargis en R base, **sans charger `provie`** (contrôlé) : matrices de transition par pas, dates, survies et actualisation réécrites, lois lues sur les effectifs bruts. Elle fournit les valeurs en dur.
- **Voie 2**, `v2_noyau.R` : prototype de l'adaptateur sur les fonctions du package, somme par `valeur_actuelle_probable()`.
- Écart relatif maximal entre les deux voies : 3,8 × 10⁻¹⁵ sur G1, 1,3 × 10⁻¹⁵ sur G2 et sur la temporaire aux paramètres de G1.

Les deux voies partagent les **choix de modèle** du § 5 : leur accord valide le calcul, non les hypothèses.

**Tolérance** : |x − r| ≤ 1e-10 × max(1, |r|), celle des références (`EPS_REFERENCE`).

### 11.5 Variantes en mémoire (appels directs, paramètres de G1 sauf mention)

| Variante | Total du poste | Objet |
|---|---|---|
| κ_inv = 10 | 229 031,560677 | **plafond actif** : 103 pas sur 104 pour K2, 28 sur 28 pour K9 |
| κ_inv = 5 | 143 025,461524 | sensibilité : +23,2 % |
| κ_inc = 3 | 122 291,632360 | sensibilité : +5,3 % |
| `fin_pas` | 116 059,809198 | −0,03 % |
| `part_passage_terme` 1 ; 0 | 123 156,946962 ; 109 040,361437 | ±6,1 % |
| revalorisation 0 | 110 760,321670 | majorant : 280 042,883581 |
| taux 0 ; 0,0271 | 121 016,318665 ; 107 878,808520 | +4,2 % ; −7,1 % |
| décomposée sous l'option PSAP (0,015 ; 0,01) | 113 922,619603 | effet du rattachement |

Le **coefficient de surmortalité en invalidité** est l'hypothèse dominante : il est à documenter par l'utilisateur (motif, alternative écartée, effet).

### 11.6 Cas par appel direct, hors couples

IAD ouverte et fixée ; assuré décédé sans `sortie` de l'arrêt ; `sans_entree` (arrêt) ; `age_fin_arret` absent (R1) ; `entree_hors_domaine` absent (R1) et `arret` ; A = t_36 et A > t_36 ; D03a et D03c sous leurs traitements ; D08 sous `regle` ; rechute sans délai (signal) ; deux versions de clause différente ; deux contrats à clause pour un assuré (deux unités) ; assuré de K6 passé en `cotisant` : valeur `identical()`.

## 12. Tableau avant / après **prévisionnel** (à remesurer au rang 3c)

Total `deces` *mesuré* à la tête (M5) :

| Couple | Total `deces` avant | Après | Cellule nouvelle | Lignes `maintien_deces_presume` |
|---|---|---|---|---|
| J1 | 0 | inchangé | 0 ; 0 unité | 5 |
| J2 | 183 296,82 | inchangé | 0 ; 0 | 5 |
| J3 | 0 | inchangé | 0 ; 0 | 5 |
| J4 | 183 296,82 | inchangé | 0 ; 0 | 5 |
| C1 | 445 437,945152 | inchangé | 0 ; 0 | 0 |
| C2 | arrêté | arrêté, même motif | 0 ; 0 | 0 |
| C3 | 469 931,439569 | inchangé | 0 ; 0 | 0 |
| C4 | arrêté | arrêté, même motif | 0 ; 0 | 0 |
| V1 | 1 697 128,540913 | inchangé | 0 ; 0 | 6 |
| V2 | 1 253 441,800202 | inchangé | 0 ; 0 | 6 |

*Explication* : clause à `FALSE` partout, donc aucune unité ; seuls la cellule du poste, ces lignes et la fiche changent. Contrôle passage ≤ maintien (M1389) : un appel pour chacun des huit couples sous la décomposée, aucun pour C3 et C4 ; aucune ligne sur les dix (lois *mesurées* par appel direct ; résultat complet, *hypothèse* jusqu'au rang 3c). Statut du total inchangé, un poste sans unité étant `exact`. Les douze autres couples n'ont pas `deces` au périmètre : `identical()`.

| Couple nouveau | P1 | P2 | P3 | P4 | Maintien | Total `deces` |
|---|---|---|---|---|---|---|
| **G1** | 94 748,3822 | 0 | 5 653,1507 | 0 | 116 098,6542 | **216 500,1871** |
| **G2** | 94 748,3822 | 0 | 5 653,1507 | 0 | 289 446,2492 | **389 847,7821** |

P1 à P4 : *mesurés* sur la base par le package à la tête (M7) ; P1 est le capital de K10, 93 600 × (1 + 0,02 × 41/365) × 1,01. Ces deux totaux relèvent du **visa du mainteneur**.

## 13. Limites

| Limite | Sens | Forme |
|---|---|---|
| Arrêts survenus et **non déclarés** à l'arrêté | non prudent | `maintien_limites` ; tardifs de l'arrêt de travail en B5d |
| Rentes de conjoint et d'éducation, double effet ouverts en maintien (M1190) | non prudent | `maintien_capital_seul` ; B6 |
| **#411** : D06 `regle` sans effet ; un arrêt clos sans justificatif quitte la population, sous S comme sous H | non prudent | documentation ; hérité, corrigé en B5lr dans l'automate |
| Arrêt exclu par déclaration (D12, D02a) : hors population ; l'enjeu restitué ne porte pas son capital décès | non prudent | documentation ; `exclusions` du bilan |
| Décès déclaré sans dossier `deces`, ou sinistre `deces` exclu pour `engagement` : unité hors population, capital dans aucun poste (*mesuré* sur AK2 : total 180 326,70, contre 290 800,00 avec dossier non exclu) | non prudent | documentation ; hérité de P1, qui ne lit que les dossiers |
| `maintien_deces` refusée en portée colonne : poste et total `deces` arrêtés, même sans clause active (M1393) | sans montant | motif du bilan |
| **#408** : délai de rechute jamais lisible sans dossier `incapacite` | neutre (valeur indépendante du délai) | signal, jamais un arrêt |
| Rechute après résiliation (événement `rechute`) : arrêt **inclus** ; nouveau sinistre après la fin de l'affiliation : exclu | non tranché par les arrêts lus | `maintien_limites` |
| Reprise par un nouvel organisme, exonération | prudent ; neutre | entrées du plan, § 7.3 |
| Deux arrêts d'un assuré : maximum | légèrement non prudent | `arrets_multiples` |
| Temporaire : majorant non garanti pour une unité en incapacité, ni si le passage dépasse les sorties (§ 5.5) | indéterminé | documentation |
| Chaîne de poids nul construite et lue (§ 5.4, b) ; #401) : peut arrêter l'unité | neutre | documentation |
| Passage supérieur aux sorties : calcul sur les lois telles que publiées (§ 5.2). SK1, passage du mois 10 à 45 ans porté de 18,5 à 189,9 pour 10 000 : 8 872,36 au lieu de 7 396,35 (*mesuré*) | indéterminé | `coherence_passage_maintien` |
| Loi d'incapacité épuisée dans le mois en cours à A, sous `force_constante` : poste arrêté | sans montant | `hors_domaine` |
| Recouvrement avec P3 | prudent | `recouvrement_prorata` |
| Pension servie après 62 ans (L341-16, L341-17) | non prudent | documentation, `borne_loi_maintien` |
| Terme lu au contrat décès par `age_fin_service`, faute de donnée propre | indéterminé | documentation |
| Salaire non revalorisé entre l'arrêt et A ; revalorisation après le décès | non prudent | documentation |
| Mortalité sans distinction de sexe ; hypothèses non calibrées | erreur de modèle | documentation |
| Règle des **tables** de l'ANC 142-3 non instruite pour les assurés en arrêt de travail, sous les deux rattachements : table et coefficients `surmortalite` sont un jugement d'expert déclaré ; ni contrôle ni indicateur (`tarif_vie` ne porte que sur le taux). Coefficients de test 2 et 4 ramenés à 1 et 1 : 31 478,22 au lieu de 116 098,65 aux paramètres de G1, 90 208,59 au lieu de 289 446,25 à ceux de G2 (*mesuré*, voie 1 ; sensibilité à l'hypothèse, non écart au texte) | indéterminé | documentation |
| Plancher de revalorisation des bases de calcul du risque décès en cas de changement d'organisme (CSS, L912-3, al. 2 : au moins celle du contrat résilié) : les deux taux de `revalorisation$maintien_garantie_deces` sont des hypothèses déclarées, sans contrôle de ce plancher | non prudent si le taux déclaré lui est inférieur et que l'organisme supporte la revalorisation ; nul sinon | documentation |
| Arrêt survenu avant l'affiliation au contrat, dont le maintien a été repris d'un autre organisme (mécanisme de reprise : loi n° 89-1009, art. 30, III, et 31, II) : hors population, aucune affiliation ne couvrant la survenance. SK4, affiliation au 01/06/2025 : 109 213,80 au lieu de 116 098,65 (*mesuré*) | non prudent | D11a au bilan (`exclure` ou `conserver`, même montant) ; documentation |
| #106 : garanties closes à l'arrêté (contrat résilié dont les garanties portent une `date_fin`) ou condition non établie : aucune ligne `maintien_deces_presume` | sans effet sur un montant ; présomption non émise | documentation ; bilan de la base |

**#409** : sans objet. L'unité n'est pas le dossier.

## 14. Questions au mainteneur (visa 0d)

*Réponses du 22/12/2026 (visa 0d, en session) : **option (a) de chaque question**, QB5c-1 à QB5c-10, dans l'ordre **M1379 à M1388** (feuille de route, § 4.12). M1379 amende le recensement (§ 6.1, borne de la temporaire) ; M1384 amende le plan 0a (P2, (iii)). QB5c-2 (c) n'étant pas retenue, l'issue proposée au § 16 n'est pas créée (M1380). Le texte des questions est inchangé, sauf le chiffre de QB5c-2 (`0.1.1`).*

Tranché ici, comme technique : § 3, § 4.1 à § 4.3, § 4.5, § 5.2 à § 5.5, § 6, § 9, § 10.1, § 10.3, § 10.4.

| N° | Question | Options (recommandée en premier) | Motif et effet |
|---|---|---|---|
| **QB5c-1** (0r, question 1 ; R-1) | Jusqu'à quelle date provisionner ? | **(a)** premier de `age_fin_garantie` et du terme de l'arrêt, pour les deux méthodes, avec signalement si `age_fin_garantie` est le plus précoce ; (b) terme de l'arrêt seul, un `age_fin_garantie` plus précoce étant ignoré ; (c) comme (a), mais temporaire menée à `age_fin_garantie`, lettre du recensement | (a) lecture (a) de `regulatory`, et la temporaire reste un majorant du même engagement. K9 : 16 070,73 sous (a), 27 681,14 sous (b). Temporaire aux paramètres de G1 : 300 091,53 sous (a), 468 512,08 sous (c). Sans effet sur les jeux. **(a) s'écarte du recensement visé** pour la temporaire |
| **QB5c-2** (0r, question 2 ; R-2) | Recouvrement avec le prorata de P3 | **(a)** option (A) : maintien dès l'arrêté, P3 inchangé, majorant restitué ; (b) option (B) : maintien à la fin de la période cotisée ; (c) option (A) en B5c, **et** issue pour réduire P3 (option (C)) | § 8. Double compte d'au plus 725,66 (714,75 dans la version `0.1.0`, lue au visa) sur `-08` à clause forcée, soit 1,2 % du maintien ; (B) y retirerait environ 6 528. (C) change P3, donc une provision totale existante (arrêt P8, (3)) : elle n'est pas supposée ici |
| **QB5c-3** | Terme de l'arrêt : où le lire ? | **(a)** `age_fin_service` des garanties d'arrêt du contrat décès, sinon `age_fin_arret` du plan, exigé si concerné ; (b) `age_fin_arret` toujours, une valeur pour toute la base | 7-1 renvoie au contrat décès, dont la base ne porte pas le terme : (a) emploie la donnée quand elle existe. K4 : 6 884,85 à 62 ans, 6 178,39 à 60 ans |
| **QB5c-4** (0r, question 3 ; R-3) | Mutuelles : l'exclusion de la « prévoyance collective » vise-t-elle le décès collectif ? | **(a)** non, la retraite seule (lecture (b) de `regulatory`) : indicateur `A132_1` restitué avec la mention « par interprétation » ; (b) oui : aucun plafond du tarif, pas de ligne | avis de `regulatory` ; cohérence avec A132-1 et A932-3-1. Aucun effet sur une provision ni sur les vingt-deux couples |
| **QB5c-5** (0r, question 4 ; R-3) | Mention « par analogie » sur la ligne `ANC_143_12` de l'option PSAP | **(a)** oui, pour ce poste seulement ; (b) non | 143-12 vise les prestations d'incapacité et d'invalidité, non un capital décès. Aucun montant changé |
| **QB5c-6** | Où déclarer la part du décès ? | **(a)** un nœud `surmortalite`, par état, sous `tables$mortalite_arret_travail` ; (b) sous l'entrée de chaque loi de maintien, chemin proposé au plan 0a | § 10.2 : (b) obligerait la temporaire à déclarer deux lois qu'elle ne lit pas. Aucun effet chiffré |
| **QB5c-7** (R-2, R-4) | Cotisations futures, frais et reprise | **(a)** cotisations de l'assuré nulles, chargement sur toute la période (lecture par assuré), aucune reprise, par deux entrées exigées à valeur unique ; (b) mêmes règles, en documentation seule ; (c) frais lus par contrat : nuls tant que le contrat est en vigueur | (a) rend l'hypothèse visible dans la fiche (E2.20). Sous (c), G1 perdrait les frais des contrats en vigueur, soit 556,03 |
| **QB5c-8** | Deux arrêts en cours d'un assuré, un seul capital | **(a)** arrêt de plus grande valeur, écart restitué ; (b) réunion des deux arrêts sous indépendance des sorties ; (c) somme, prudente mais contraire à l'unicité du capital | K5 : 36 568,46 ; environ 38 249 (+4,6 %) ; 43 566,75 (+19,1 %). (b) ajoute une hypothèse et du code pour un cas absent des jeux |
| **QB5c-9** | Plans des dix couples, base et couples nouveaux | **(a)** § 10.5 et § 11 : décomposée pour les huit plans `recommandees`, temporaire pour les deux `alternatives` ; G1 sous la référence, G2 sous l'option PSAP ; (b) temporaire pour les dix plans (une seule table ajoutée au lieu de quatre) | (a) garde le sens du nom des plans et fait passer le contrat complet dans les références. Totaux nouveaux : 216 500,19 (G1) et 389 847,78 (G2) ; aucun total existant changé |
| **QB5c-10** | Lettre de la présente version | **(a)** visée : noms du poste, des méthodes, des paramètres, des codes d'indicateur, de la base, des couples et des plans ; (b) à amender | précédent de QB5f-0 |

## 15. Mesures et scripts

Dossier hors dépôt : `/tmp/claude-0/s/924406966487/scratchpad/b5c-0b/` (`scripts/`, `sorties/`).

| N° | Script | Sortie | Objet |
|---|---|---|---|
| M1 | `v1_markov.R`, `v1_run.R` | `v1.txt`, `v1.rds` | voie 1, valeurs en dur, variantes |
| M2 | `v2_noyau.R`, `v2_run.R`, `v2_variantes.R`, `compare.R` | `v2.txt`, `v2_variantes.txt`, `compare.txt` | voie 2, variantes, majorant, comparaison |
| M3 | `m_effets.R`, `m_q.R` | `m_effets.txt`, `m_q.txt` | recouvrement, exposition, deux arrêts, ordre de grandeur sur `-08`, K9 |
| M4 | `m_pop.R` | `m_pop.txt` | états, population, présomption de #106 |
| M5 | `m_arrets10.R`, `lectures_poste.csv` | `m_arrets10.txt` | dix couples : totaux, arrêt du poste nouveau par le bilan |
| M6 | `m_p3.R` | `m_p3.txt` | clause, P3 collectif, type d'organisme, clé composite dans `segments_vue()` |
| M7 | `base.R`, `p0_base.R` | `p0_base.txt` | acceptation de la base, P1 à P4 |

Temps de la voie 2 : 1,3 s pour dix unités, non vectorisée ; jusqu'à 10 569 pas par unité (K6). Le volume est à mesurer au rang 3a, face à `passage_pondere`, avant toute optimisation (R pur).

## 16. Critères par rang, points à transmettre, issue proposée

Rang 1 : § 3. Rang 2 : § 10.2.

**Rang 3a**
1. Valeurs du § 11.4 et variantes du § 11.5 à la tolérance dite ; script de la voie 1 versé dans `tests/contre_verification/`, hors CI, avec version de R.
2. Majorant vérifié par unité (§ 5.5) ; conservation à 1e-12.
3. `vap_rente()` : corps inchangé, non appelé ; somme par `valeur_actuelle_probable()` seule.
4. Extractions (`date_capital_pas()`, `.capital_structure_familiale()`, taux du tarif, `garantie_en_vigueur_cles()`) : une implémentation chacune ; P1 à P4 et rentes `identical()`.
5. Cas du § 11.6 qui ne demandent pas le poste. Aucune ligne de `postes.csv`. Vingt-deux couples `identical()`.

**Rang 3b** : décomptes du § 9.4 par appel direct ; ni montant, ni arrêt ; aucun couple changé. Aucune ligne pour une donnée refusée, de portée ligne, colonne ou table, à un arrêté antérieur ou égal à l'extraction ; garantie d'arrêt exclue comptée ; contrat résilié, garanties sans fin (une ligne) ou closes (aucune).

**Rang 3c**
1. Dix couples : tableau du § 12, total `identical()`. Un total changé, ou un des douze autres couples non `identical()` : arrêt P8, (3).
2. G1 et G2 : cellules, unités et indicateurs des § 9 et § 11 ; une seule régénération, sur la CI.
3. `rattachement` change la colonne `provision`, les contrôles et le chargement, jamais une probabilité ; `taux_tarif` sous PSAP refusé ; chargement de l'autre rattachement refusé.
4. Portabilité : K6 inclus.
5. Unités non valorisées : K5B, K7 et K10 absents de `dossiers`, K8 présent à 0.
6. Reste du § 11.6 ; couverture des deux méthodes (ADR 0011, point 15).
7. Contrôle passage ≤ maintien (M1389, § 9.3), lois fictives, paramètres de G1 :
   - a) *Appels* (`trace()`) : décès seul sous la décomposée, un appel (`deces`, `maintien_incapacite`, `passage_invalidite`, `maintien_garantie_deces`), y compris sous deux référentiels ; sous la temporaire, aucun, même si les deux tables sont au plan.
   - b) *Dépassement* : passage (45 ans, mois 10) à 189,9 pour 10 000. Une ligne, `valeur_regle` 0,01849, `valeur_retenue` 0,01899, avant `tarif_vie` ; `SK1|GD1` 8 872,3570070592, un pas plafonné ; autres unités inchangées ; poste 117 574,6605731210. `provisions` et `dossiers` `identical()` quand la fonction de contrôle est neutralisée.
   - c) *Loi épuisée* : effectif nul à 45 ans dès le mois 21, passages publiés au-delà. Quinze lignes (mois 21 à 35), `valeur_regle` 0 ; `SK1|GD1` 3 142,5836200932, comme avec des passages nuls ; aucun pas plafonné pour cette unité.
   - d) *Points non comparés et poste arrêté* : loi de maintien arrêtée à 50 ans. Une ligne `coherence_passage_maintien_non_comparee`, 396 points, `ages=51-61` ; poste arrêté (`hors_axes`, `SK11|GD1`, plus petite clé ; `SK3|GD2` est aussi hors des axes) et ligne émise.
   - e) *Aucune unité ne lit la loi de passage* : sous la loi de b), une ligne pour un poste sans unité (montant 0, `exact`) et pour une base réduite aux unités en invalidité.
   - f) *Deux garanties* (appel direct de l'orchestration) : `deces` sous la décomposée et `incapacite` sous `passage_pondere`, loi de b) : deux appels, une ligne sous chaque poste, `detail` identique ; ligne d'`incapacite` `identical()` à celle du plan sans `deces`. Sous la temporaire : un appel, ligne d'`incapacite` seule.
   - g) Un seul lieu d'appel hors du module `tables` ; aucune ligne nouvelle sur les vingt-deux couples existants, ni sur G1 et G2.
8. `maintien_deces_presume` (§ 9.4), sur `construite-maintien-01` : ligne GD4 émise une fois sous les deux méthodes et sous deux référentiels, pour un poste calculé, sans unité, ou arrêté par une unité d'un autre contrat (survenance de SK1 manquante) ; aucune ligne pour un poste arrêté par le refus de `contrats` ou de `garanties_souscrites`. Montants, statuts et `dossiers` `identical()` quand la fonction est neutralisée.

**Pour `architect`** (annotations de rang 0) : ADR 0014 (capital hors du noyau ; point 18 non atteint ; lettre de la part déclarée), ADR 0010 (unité ; provision lue au plan), ADR 0007 (entrées du § 10). **Pour `regulatory`** (rang 3c) : § 7.2 à § 7.4. **Pour `docwriter`** : § 5 et § 13, et les corrections proposées par 0r.

**Issue proposée, non créée** (si QB5c-2 (c)) : « risque en cours : prorata collectif du décès, retrait de la part des assurés en maintien » ; `enhancement`, `needs-triage`.
> *Rédigé par l'agent actuary (IA).*
>
> P3 collectif (`prorata_cotisation`) porte la part non échue des cotisations de tout le contrat, assurés en arrêt compris ; le poste `maintien_garantie_deces` provisionne ces mêmes assurés dès l'arrêté. Double compte partiel, prudent, borné par la part de P3 de ces assurés (725,66 sur 72 361,65 pour `v1-modeste-08` à clause forcée, au prorata des salaires). Le retirer change une provision totale existante et demande une assiette par assuré.
>
> Critères : règle de partage déclarée au plan ; tableau avant / après ; visa du mainteneur.

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 22/12/2026 | première version, proposée au visa 0d |
| `0.1.0` | 22/12/2026 | visée (0d), M1379 à M1388 : statut, § 14 et historique seuls modifiés (`architect`) ; aucun changement de fond |
| `0.1.1` | 22/12/2026 | texte seul, validation du rang 1 par `actuary-approfondi` : § 3 (réserve du critère 3), § 8, § 14 et § 16 (725,66 au lieu de 714,75), § 9.1 (survenance ou date d'entrée inconnue, appartenance à trois valeurs), § 13 (arrêt exclu par déclaration) ; aucun changement de fond, M1380 non affectée |
| `0.1.2` | 22/12/2026 | texte seul, validation du rang 3a par `actuary-approfondi` : § 5.2 (plafond négatif), § 5.4 (chaîne de poids nul, recouvrement du mois de passage), § 5.5 (conditions du majorant ; « résultat exact » retiré pour une unité en incapacité), § 5.6 (« à défaut »), § 9.1 (ordre de lecture, préconditions), § 13 ; aucune valeur du § 11 changée |
| `0.1.3` | 22/12/2026 | texte seul, question de l'audit du rang 3a : § 5.4, f) et § 9.1 (loi de maintien épuisée avant F : calcul jusqu'à l'épuisement, règle du noyau) ; aucune valeur du § 11 changée |
| `0.1.4` | 22/12/2026 | texte seul : § 5.4, d) et f), § 13 (deux cas limites de la loi épuisée) ; code et valeurs inchangés |
| `0.1.5` | 23/12/2026 | exécution de **M1389** (Q-276 (a)) : § 5.2 (exception après l'épuisement, dépassement nommé), § 9.3 (deux lignes d'indicateur existantes, règle d'émission), § 11.3 et § 12 (aucune ligne attendue), § 13, § 16 (rang 3c, critère 7) ; aucun montant ni aucune valeur du § 11 changés |
| `0.1.6` | 23/12/2026 | texte seul, validation du rang 3b par `actuary` (#106) : § 9.4 (condition non établie, exclusions, contrat résilié, émission), § 9.3 (poste arrêté), § 13, § 16 (rang 3b ; rang 3c, critère 8) ; aucun montant, aucun décompte ni aucune valeur du § 11 changés |
| `0.1.7` | 23/12/2026 | texte seul, validation du rang 3c par `actuary` (#414) : § 4.3 (sinistre `deces` exclu), § 5.6 (borne de la loi), § 6.2 (D08 en invalidité), § 9.1 (garantie invisible, ordre des clés), § 9.3 (poste arrêté, `depassement`), § 11.3 (`fin_fenetre_143_12` de G2), § 13 (deux limites), § 16 (critère 7 d) ; aucun montant ni aucune valeur du § 11 changés |
| `0.1.8` | 23/12/2026 | texte seul : § 13 (règle des tables de 142-3 non instruite, limite déclarée) ; aucun montant ni aucune valeur du § 11 changés |
| `0.1.9` | 23/12/2026 | revue finale (#414) : § 4.3 (IAD, dossier clos sans versement ; clos après règlement sans fixation ; plusieurs dossiers), § 8 (paramètres de la mesure de `v1-modeste-08`), § 13 (deux limites) ; code et tests ; aucune valeur du § 11 ni aucun total de couple changés |
