# Spécification de la branche B3b — tardifs du capital décès (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 30 novembre 2026 (consultation 0b-2 de la branche `claude/tardifs-capital-deces`, PR #257, issue #258 ; mesures sur `f5d54c5`, R 4.3.3, `provie` 0.22.0 installé depuis `git archive`).*
>
> *Statut de la partie C : **visée par le mainteneur le 30/11/2026 (visa 0d-2, option (a) aux onze questions Q1 à Q11, M956 à M966)** ; versée par la session au rang 0, avant le code de #258. Cadre : ADR 0013, accepté (M955) ; M945 à M949. Partie D (poste `tardifs`, produit, restitution des triangles : #259 et #260) : consultation 0b-3, à venir.*
>
> *Les lettres des parties font suite aux parties A et B de la spécification de B3 (`b3-famille-triangle-v1.md`) : un renvoi « § C.n » ou « § D.n » n'est jamais ambigu entre les deux documents.*
>
> *Version `1.0.0`.*

## C. Composante `cout_moyen` : coût d'un tardif (#258 ; M903, M947, M955 ; visa 0d-2)

*Décisions du visa 0d-2 (option (a) de chacune) : Q1 statut du coût, § C.10 (M956) ; Q2 dossier exclu pour `engagement`, § C.3 (M957) ; Q3 auxiliaire commun `.capital_dossiers()`, § C.4 (M958) ; Q4 IAD sous (1 − τ), § C.8 (M959) ; Q5 colonne du facteur de frais seule, § C.8 (M960) ; Q6 arrêts de fenêtre, § C.3 (M961) ; Q7 indicateurs, § C.12 (M962) ; Q8 arrêt `montant_non_fini` par la composante, § C.11 (M963) ; Q9 paramètres de reconstitution égaux à ceux de P1, § C.2 (M964) ; Q10 arrondi du milieu vers la date antérieure, § C.6 (M965) ; Q11 taux composé annuel, § C.5 (M966).*

### C.0 Objet et sources

La partie C fixe la composante `cout_moyen` du poste `tardifs` du capital décès : méthodes `cout_moyen_capital` (recommandée) et `cout_moyen_capital_reglement` (alternative, point prudent).

Sources :
- décisions : M903 ; M247 et M122 amendée (spécification de B2, § 1.1) ; M947 ; M945 ; M946 ; ADR 0013, accepté (M955), points 2, 3, 4, 6, 7, 15, 18, 20, 21 et 24 ;
- issue #258, corps et commentaire 7275029348 ;
- recensement, révision 6, § 3.4 bis (ii), (iv) et (v) ;
- code lu à `f5d54c5` :
  - `R/engagement.R` : `facteur_revalorisation()` `:126`, `duree_annees()` `:92`, `.reconstituer_capital()` `:782`, `capital_deces_dossier()` `:959`, `calculer_engagement()` `:1128` (frais `:1138`, valeur actuelle `:1421-1428`, statut `:1442`) ;
  - `R/outils.R`, `somme_montants()` `:740` ;
  - `R/plan.R` : `.v_parametres()` `:366`, `.v_frais()` `:451`, `.v_revalorisation()`.

### C.1 Interface

- **Point d'appel.** `composante_engagement(vue, plan, tables, catalogue, garantie, poste, composante, unites, population)`.
  - Fonction sans point, non exportée, du module `engagement`. C'est le seul point d'appel de composante de la famille (ADR 0013, point 2).
  - Elle lit la déclaration `plan$postes[[garantie]][[poste]][[composante]]`, et aucune autre déclaration de poste ni de composante.
  - Elle choisit la méthode par un `switch()` à branches explicites. `cout_moyen_capital` et `cout_moyen_capital_reglement` appellent un seul auxiliaire, `.cout_moyen_capital(…, horizon)`, avec l'horizon `arrete` ou `reglement` (précédent : `capital_deces_dossier()`). Toute autre méthode est une erreur interne.
- **`tables`**. Les tables importées servent au seul indicateur `R132_3_1` (§ C.12, Q7). C'est une précision du point 2 de l'ADR, qui n'énumère pas cet argument ; elle est à annoter en fin de branche.
- **`unites`** (passé par l'orchestration) : un `data.frame` d'une ligne par unité de la maille, lignes vides comprises. Colonnes :
  - `segment` (`character`) ;
  - `survenance` (`character`) : clé opaque, comparée par égalité seulement, jamais analysée ;
  - `debut` et `fin` (`Date`) : bornes de la période, rendues par la composante `nombre` (ADR 0013, point 24) ;
  - `a_valoriser` (`logical`) : N̂ ≠ 0 (point 6).

  Les unités non valorisées sont passées elles aussi, parce que la fenêtre (§ C.3) lit les bornes des K dernières périodes, y compris les périodes vides ou à N̂ = 0. C'est une précision du point 24 (« unités à valoriser et population »), à annoter en fin de branche.
- **`population`** : `segment`, `survenance`, `id_dossier`, `id_sinistre`, c'est-à-dire la réunion des `unites` des triangles de la maille (point 24).
- **Préconditions** (erreurs internes) :
  - clés (`segment`, `survenance`) uniques dans `unites` ;
  - toute clé de `population` présente dans `unites` ;
  - `debut` au plus `fin` ;
  - au moins une ligne `a_valoriser` : sinon la composante n'est pas appelée (point 6).
- **Sortie**, aux formes du point 3 : `list(unites, arret, refus_ligne, indicateurs)`.
  - `unites` : une ligne par unité `a_valoriser`, triée par `segment` (tri radix) puis par `debut` ; colonnes au § C.12.
  - `arret` : `list(motif, identifiant)`, ou `NA`.
  - Pour une composante arrêtée, `unites` n'a aucune ligne.

### C.2 Paramètres du plan, sans valeur par défaut

`postes$deces$tardifs$cout_moyen = list(methode, parametres)`. Paramètres :

| Paramètre | Type, domaine | Exigé |
|---|---|---|
| `taux_sans_suite` | `double` dans [0 ; 1] | oui (M903 ; 0 en comptes sociaux, Q6) |
| `structure_familiale` | `list(taux_conjoint` dans [0 ; 1], `nombre_enfants` ≥ 0`)` | oui |
| `age_limite_enfant_majoration` | `integer` dans [0 ; 30] | oui |
| `liens_conjoint_majoration` | sous-ensemble de `.LIENS_CONJOINT` | oui |
| `survenances_cout` (noté K) | `integer` ≥ 1 | oui |
| `date_deces` | `"milieu_periode"` (liste fermée en B3b) | oui |
| `taux_evolution_capitaux` (noté e) | `double` fini, > −1 | oui (0 admis) |
| `delai_reglement_jours` | `integer` ≥ 0 | avec `cout_moyen_capital_reglement` ; admis sinon (précédent de P1) |

Règles :
- `probabilite_reconnaissance_iad` n'est pas une entrée du schéma (Q4 (a)) : elle est refusée comme entrée inconnue.
- Les trois paramètres de reconstitution (`structure_familiale`, `age_limite_enfant_majoration`, `liens_conjoint_majoration`) doivent être égaux à ceux de P1. Sinon, refus `plan_invalide` par `valider_plan()` (Q9 (a)).

Autres sections lues :
- `frais$deces$tardifs$comptes_sociaux$taux_chargement_psap` (noté g), `double` ≥ 0, exigé ;
- `revalorisation$capital_deces` : `taux_par_annee` et `prorata` exigés ; `taux_futur` exigé avec `cout_moyen_capital_reglement` (règle des méthodes « règlement ») ;
- `conventions` ;
- `tables$serie_tme`.

La composante ne lit ni période, ni maille, ni queue (point 18).

Au rang 3, ces entrées arrivent par des plans construits dans les tests. Une entrée absente lors d'un appel direct est alors une erreur interne. Le refus `plan_incomplet` par `valider_plan()` entre au rang 4b (#259).

### C.3 Population et fenêtre

On ne traite que les segments qui ont au moins une unité `a_valoriser`.

1. **Fenêtre W_s.** Ce sont les K unités du segment de plus grand `debut`. S'il y a moins de K unités, le poste est arrêté sous `fenetre_cout_incomplete`, identifiant le segment (Q6 (a) : aucune troncature, F4).
2. **Dossiers de la fenêtre** : les lignes de `population` du segment dont la clé `survenance` est dans W_s.
3. **Exclusions pour `engagement`** (ADR 0013, points 20 et 24 ; Q2 (a)).
   - Un dossier sort du capital moyen si `vue$exclu$engagement$dossiers` est vrai pour lui, ou si sa garantie souscrite figure dans `garanties_couverture_exclue(vue, "engagement")`. Ce sont les deux filtres de P1 (`R/engagement.R:1190-1193`).
   - Ce dossier n'est jamais retiré en silence : il est décompté (`exclus_engagement_fenetre`) et restitué par une ligne d'indicateur `dossier_fenetre_exclu` (§ C.12).
4. **Nombre de dossiers retenus**, n_f. Si n_f = 0, le poste est arrêté sous `cout_moyen_non_determine`, identifiant le segment.
5. **Ligne d'état** de chaque dossier retenu : la ligne de `etats_a_date(vue, garantie, "engagement")` de même `id_dossier`, appariée par `apparier_cles()`. C'est une lecture, pas un second comptage : la règle S1 reste dans `triangle`. Un dossier absent est une erreur interne.

*Mesuré* (`c1.R`) : sur les dix couples, aucun dossier de fenêtre n'est exclu pour `engagement`, et les lignes d'état sous `engagement` et sous `triangle` sont `identical()`.

### C.4 Capital d'un dossier de la fenêtre (auxiliaire commun ; Q3 (a))

- **Auxiliaire extrait.** `.capital_dossiers(vue, etats, a_reconstituer, parametres, conventions, poste)` est extrait de `capital_deces_dossier()` (`:965-980`) ; il rend `capital`, `structure`, `d03c`, `reconstitue`, `arret` et les colonnes `refus`.
  - `capital_deces_dossier()` l'appelle avec `a_reconstituer = etat_dossier == "ouvert"`. P1 et P2 sont inchangés.
  - La composante l'appelle avec `a_reconstituer = etat_dossier == "ouvert" | (etat_dossier == "clos" & is.na(montant_en_vigueur))`.
- **Règle.**
  - Un dossier `capital_du`, ou `clos` avec un montant en vigueur, prend `montant_en_vigueur`.
  - Un dossier `ouvert`, ou `clos` sans montant, prend le capital reconstitué par `.reconstituer_capital()` : forfait, ou assiette avec famille réelle, ou structure familiale du plan.
  - Un `capital_du` de montant manquant est une erreur interne. *Mesuré* (`c8.R`) : avec un montant de fixation manquant, le bilan arrête P1 sous `manquant_obligatoire`. Or `evenements.montant` figure aux lectures de la composante (§ C.13).
- **Motif de la règle.** *Mesuré* (`c6.R`) :
  - `capital_deces_dossier()`, appelée sur DOR5A et DOR5B passés en `clos`, rend un capital `NA`, sans arrêt ni reconstitution ;
  - `.reconstituer_capital()` ne lit pas `etat_dossier` : sur les mêmes lignes elle rend 82 500 et 78 000, comme pour l'état `ouvert`.
- **Poste du calcul** : `"tardifs"`, pour les hypothèses D03c déclarées sous le poste `tardifs` ou `tous`.
- **Ce qui n'est pas lu** : ni le facteur d'issue du dossier, ni ses prestations, ni son solde. Le coût porte sur le capital entier, puisqu'aucun tardif n'est payé.

### C.5 Capital moyen c̄_u

Pour chaque unité u à valoriser, de date conventionnelle t_u (§ C.6) :

```
X_d,u = C_d * (1 + e)^duree_annees(date_entree_etat_d, t_u, conventions)
c_bar_u = somme_montants(X_.,u)$montant / n_f
s2_u   = sum(sort((X_.,u - c_bar_u)^2)) / (n_f - 1)      # n_f >= 2
```

- La durée est signée : négative quand le dossier est décédé après t_u. Pour e = 0, on a X = C exactement.
- Les sommes de valeurs triées rendent le résultat indépendant de l'ordre de la population.
- *Mesuré* (`c5.R`) : sur J2, J4, V1, V2 et C1, `somme_montants()/n` est `identical()` à `mean()`, et la somme triée de s² est `identical()` à la somme non triée.
- Statut : exact sous le taux e déclaré. Un e ≠ 0 est un jugement d'expert (§ C.10).

### C.6 Date de décès conventionnelle (arrondi ; Q10 (a))

- Formule : `t_u = min((debut_u - 1) + floor(L_u / 2), A)`, avec L_u = `fin_u − debut_u + 1` jours, dates en fin de journée. La période (debut − 1 ; fin] se coupe en ⌊L/2⌋ jours avant t_u et ⌈L/2⌉ jours après.
- L'arrondi vers la date antérieure est prudent : sa revalorisation court au plus un demi-jour de plus, soit un effet relatif d'au plus r/(2J), environ 4,1e-5 à 3 %.
- Exemples :
  - 2025 : 2025-07-01, soit A − t = 183 j au 31/12/2025 ;
  - 2024 : 2024-07-01, soit 183 j ;
  - quatrième trimestre 2025 : 2025-11-15, soit 46 j.
- La valeur de V1 (F = 1,015041095890411) suppose cette règle.
- La borne A n'est atteinte que si l'arrêté n'est pas une fin de période. Le poste est alors déjà arrêté par `diagonale_partielle` (M894) ; on le voit sur C2 et C4, où t = A pour 2025.

### C.7 Facteur de revalorisation F_u

- `cout_moyen_capital` : `F_u = facteur_revalorisation(t_u, A, taux_par_annee, prorata, conventions, A, taux_futur)`.
- `cout_moyen_capital_reglement` : `F_u = facteur_revalorisation(t_u, A, …) * facteur_revalorisation(A, A + delai_reglement_jours, …)`, dans cet ordre. C'est l'ordre de P1 : solde à l'arrêté (`:995`) multiplié par F(A, horizon) (`:1024`). Les deux formes diffèrent dès que A n'est pas un 31 décembre, sous `prorata = simple`.
- Une année absente de `taux_par_annee` (que `taux_futur` ne couvre pas) est un refus `plan_incomplet`, levé par `facteur_revalorisation()` et nommant l'année. Il n'est levé que pour une unité à valoriser. *Mesuré* : sur C1, une unité 2023 demandée donne le refus « ne couvre pas l'année 2023 » (`c1.R`).

### C.8 Coût d'un tardif

Calcul :

```
facteur_issue = 1 - taux_sans_suite
facteur_frais = 1 + taux_chargement_psap
valeur = c_bar_u * F_u * facteur_issue * facteur_frais      # gauche à droite
```

- `valeur` est `identical()` au produit des quatre colonnes de détail, dans cet ordre (ADR 0013, points 4 et 15).
- Ce produit n'est pas `identical()` en général au chemin de calcul de P1, qui calcule montant × issue + (g × montant) × issue. *Mesuré* (`c2.R`) : 17 055 écarts de 1 ulp sur 100 000 tirages. Le recoupement avec P1 est au § C.15, point 10.
- **IAD (Q4 (a)).** Le facteur d'issue (1 − τ) s'applique à tout tardif, IAD comprises. `probabilite_reconnaissance_iad` n'est pas lue. C'est une limite déclarée, sans effet en comptes sociaux (Q6 : τ = 0 et probabilité de reconnaissance 1), restituée par la colonne `dossiers_iad_fenetre`.
- **Frais (Q5 (a)).** Seule la colonne du facteur est rendue ; aucun flux de frais n'est séparé (pas d'échéancier pour une unité `survenances`, ADR 0013, point 9). La séparation entre principal et frais (frais de l'art. 31 du règlement délégué) relève de B6.

### C.9 Parts de variance du coût

```
phi_u = F_u * facteur_frais
variance_processus_u  = phi_u^2 * ((1 - tau) * s2_u + tau * (1 - tau) * c_bar_u^2)
variance_estimation_u = phi_u^2 * (1 - tau)^2 * s2_u / n_f
```

- **Sens.**
  - `variance_processus` est la variance du coût **d'un** tardif, φ·B·X, où B suit une loi de Bernoulli de paramètre 1 − τ (la suite) et X est le capital.
  - `variance_estimation` est la variance de v̂ = φ(1 − τ)ĉ, avec τ et φ déclarés.
  - Unités : euros².
- **Non-détermination.** Si n_f < 2, les deux parts valent `NA` et `motif_variance` vaut `variance_capitaux_non_definie`. Le poste n'est pas arrêté (M905). C'est le cas de J1 à J4 (n_f = 1).
- **Statut** : `approximation_numerique` (§ C.10). La formule du produit qui les emploie relève de 0b-3 (révision 6, § 3.4 bis (ii)).

### C.10 Statut du coût (G4 ; Q1 (a))

- **`jugement_expert`** si au moins une condition est vraie :
  - méthode `cout_moyen_capital_reglement` ;
  - un capital de la fenêtre est reconstitué sous `structure_familiale` ;
  - une source S1 (D03c) ou S2 (hypothèse de la vue) touche un dossier retenu de la fenêtre (règle de provenance, spécification de B2, § 5.8, par les mêmes fonctions que P1) ;
  - τ > 0 (facteur d'issue < 1) ;
  - e ≠ 0.
- **`approximation_numerique`** sinon. Motifs : date de décès conventionnelle, et moyenne de fenêtre prise pour l'espérance du capital d'un tardif (recensement, § 3.4 : « facteur de revalorisation : approximation »).
- Le coût n'est **jamais `exact`**. Le zéro exact ne vaut que pour N̂_u = 0, et cette unité n'est pas demandée (point 6). Un coût nul tiré de τ = 1 est `jugement_expert`.
- `hypotheses_defaut` : codes S1 et S2 des dossiers retenus, uniques, triés en tri radix, joints par « ; ».
- *Mesuré* (`c7.R`) : les plans de référence ne déclarent aucune hypothèse. Le coût vaut donc `approximation_numerique` sur J2, J4, V1 et V2, et `jugement_expert` sur C1 (DOR5B, structure familiale) en appel direct.

### C.11 Arrêts et refus, dans l'ordre

L'arrêt par le bilan est fait par l'orchestration, sur les lectures réunies (point 8 (i)). Les unités de lecture sont les dossiers retenus des fenêtres des segments à valoriser. Ordre :

1. `fenetre_cout_incomplete`, puis `cout_moyen_non_determine` (§ C.3), identifiant le segment.
2. Garantie invisible d'un dossier de fenêtre (`dossiers_garantie_invisible(vue, "engagement")`) : `parametre_non_determine`, plus petit dossier en tri radix. C'est une garde, puisque `nombre` arrête d'abord la maille par le même service ; elle est testée par appel direct (précédent M953).
3. Ligne refusée de portée ligne lue pour un dossier de fenêtre (`.lectures_dossiers()`, `arret_refus_ligne()`, tables hors `affiliations` et `famille`) : motif de la ligne de refus. L'attribut `refus_ligne` d'exposition est rendu comme pour P1 (#175).
4. Date de survenance tenue pour inconnue (D02a sous `H`) : `parametre_non_determine`.
5. Refus `plan_incomplet` des taux (§ C.7).
6. Capital ; puis refus de portée ligne de `affiliations` et `famille` ; puis arrêts nés du capital (`affiliation_non_determinee`, `parametre_non_determine`, `assiette_non_determinee`, `famille_non_determinee`), plus petit dossier en tri radix.
7. Refus R2, R1, puis R3 de D03c (`.refuser_lecture_d03c()`, `.refuser_debordement_d03c()`).
8. En dernier, `montant_non_fini`, sans identifiant (Q8 (a)), quand c̄_u ou `valeur` n'est pas fini.

C'est l'ordre de P1 (spécification de B2, § 6.2). Une valeur non finie ne sort jamais de la famille.

### C.12 Sortie et détail (colonnes du champ `survenances` propres à la composante)

**Colonnes par unité** : clés `segment` et `survenance`, puis :

| Colonne | Contenu |
|---|---|
| `valeur` | coût d'un tardif |
| `capital_moyen` | c̄_u |
| `facteur_revalorisation` | F_u |
| `facteur_issue` | 1 − τ |
| `facteur_frais` | 1 + g |
| `date_deces_conventionnelle` | `Date` |
| `dossiers_fenetre` | n_f, `integer` |
| `variance_processus` | § C.9 |
| `variance_estimation` | § C.9 |
| `motif_variance` | `NA` ou `variance_capitaux_non_definie` |
| `statut_resultat` | § C.10 |
| `hypotheses_defaut` | § C.10 |

**Colonnes de diagnostic**, par segment, répétées sur ses unités :

| Colonne | Contenu |
|---|---|
| `capitaux_reconstitues_fenetre` | nombre de capitaux reconstitués |
| `part_sans_suite_observee` | clos de motif `sans_suite` ou `refus` / clos de la fenêtre ; `NA` sans clos ; constat empirique, témoin |
| `cv_capitaux_fenetre` | √s²/c̄, sur X ; `NA` si n_f < 2 |
| `capital_max_fenetre` | maximum de la fenêtre |
| `exclus_engagement_fenetre` | nombre de dossiers exclus pour `engagement` |
| `dossiers_iad_fenetre` | nombre de dossiers IAD |

La place de ces colonnes dans le champ `survenances` (préfixe éventuel, colonnes génériques de l'orchestration) relève de 0b-3. Les noms des quatre facteurs ci-dessus sont ceux que fixe la présente partie (ADR 0013, point 15).

**Indicateurs** (Q7 (a)) :
- une ligne `R132_3_1` par année de `taux_par_annee` employée par les F_u, avec `poste = "tardifs"` (même fonction que P1) ;
- une ligne `dossier_fenetre_exclu` par dossier exclu : `depassement = TRUE`, `detail = "id_dossier=…;segment=…"` (précédent : `depot_cdc_echu`).

### C.13 Lectures de la composante (`lectures.csv`, `composante = cout_moyen` ; entrent au rang 4b)

Ce sont les 57 lignes de `sinistres_declares_non_regles`, moins les 4 lignes `beneficiaires` (partition P1 / P2), les 7 lignes `prestations` (solde) et `contrats.nature_contrat` (clé de maille, lue par `triangle`, ADR 0013, point 22). Il reste 45 lignes :
- `extraction.type_organisme` ;
- `contrats.id_contrat` ;
- `garanties_souscrites` : 6 lignes ;
- `parametres` : 3 lignes ;
- `affiliations` : 8 lignes ;
- `famille` : 7 lignes ;
- `sinistres` : 7 lignes ;
- `dossiers` : 4 lignes ;
- `evenements` : 8 lignes.

*Mesuré* : `grep` de `lectures.csv` à `f5d54c5`, 57 lignes puis 45. Une colonne lue en trop arrête le poste à tort ; une colonne manquante laisse lire une valeur refusée. Le principe retenu va donc du côté sûr.

### C.14 Valeurs en dur

Calcul indépendant, hors de toute fonction de coût moyen (`c5.R`, `c4.R`). Comparaison à la tolérance mixte 1e-10 ; `identical()` pour les identités. Paramètres des plans de référence : τ = 0, g = 0,01, K = 3, e = 0.

| Cas | Unité, t_u | n_f | c̄ | F | Coût | `variance_processus` | `variance_estimation` | Statut | Diagnostics |
|---|---|---|---|---|---|---|---|---|---|
| J2, J4 | 2024, 2024-07-01 | 1 | 89 400 | 1.0149999999999999 | 91648.409999999989 | NA | NA (`variance_capitaux_non_definie`) | `approximation_numerique` | sans suite 0 ; cv NA ; max 89 400 ; reconstitués 0 |
| V1 | 2025, 2025-07-01 | 13 | 98092.307692307688 | 1.015041095890411 | 100563.40073340359 | 1949852649.0194595 | 149988665.3091892 | `approximation_numerique` | sans suite 0 (5 clos) ; cv 0.43909748036335017 ; max 200 000 ; reconstitués 5 |
| V2 | 2024, 2024-07-01 | 11 | 87797.727272727279 | 1.0149999999999999 | 90005.840113636354 | 814589549.52613783 | 74053595.411467075 | `approximation_numerique` | sans suite 0 (4 clos) ; cv 0.31710181449752006 ; max 126 675 ; reconstitués 4 |
| C1, appel direct | 2025, 2025-07-01 | 5 | 92 100 | 1.0120328767123288 | 94140.310224657529 | 124905502.32766789 | 24981100.465533577 | `jugement_expert` (DOR5B) | sans suite NA ; cv 0.11871761413828572 ; max 100 000 ; reconstitués 2 |
| C1, unité 2023 demandée | — | — | — | — | refus `plan_incomplet`, année 2023 | | | | |
| V1, e = 0,02 | 2025 | 13 | 99538.579443613271 | idem V1 | 102046.10624943815 | | | `jugement_expert` | |
| V1, règlement (30 j, `taux_futur` 0,03) | 2025 | 13 | idem V1 | 1.015041095890411 × 1.0024657534246575 = 1.0175439369487709 | 100811.36528315718 | | | `jugement_expert` | |
| V1, τ = 0,2 | 2025 | 13 | idem V1 | idem V1 | 80450.720586722877 | 3177961729.9463067 | 95992745.797881112 | `jugement_expert` | |
| Recoupement C1, population {DOR1} | 2024, 2024-07-01 | 1 | 100 000 | 1.03936 | 104975.36 | | | | `identical()` au montant de DOR1 dans P1 (104 975,36, `calculer_provisions()`, `c4.R`) |

Pour J2 et J4, n_f = 1 : l'écart-type du produit sera non déterminé. C'est un effet à reporter dans le tableau prévisionnel de 0b-3.

### C.15 Critères d'acceptation (`coder-approfondi`, rang 3)

1. Toutes les valeurs du § C.14 sont remesurées dans `composante_engagement()`.
2. Pour chaque unité, `valeur` est `identical()` au produit des quatre colonnes, dans l'ordre du § C.8, sur les cas du § C.14.
3. `.capital_dossiers()` est extrait, et `capital_deces_dossier()` l'appelle. P1 et P2 restent `identical()` sur les dix couples, et les trois batteries sont inchangées.
4. Une seule lecture du capital (`.capital_dossiers()`) et une seule revalorisation (`facteur_revalorisation()`), vérifiées par `grep`. Aucun appel à `triangle` : graphe des modules inchangé, témoin `triangle -> engagement` refusé.
5. Cas construit d'un dossier `clos` (motif `sans_suite`) sans capital fixé dans la fenêtre : capital reconstitué, et `part_sans_suite_observee` correcte. Avec DOR5A de C1, l'attendu est 82 500 et le c̄ reste 92 100 (*hypothèse* tirée de `c6.R`, à remesurer).
6. Un test par motif d'arrêt et par refus du § C.11, dont `fenetre_cout_incomplete`, `cout_moyen_non_determine` (tous les dossiers exclus) et `montant_non_fini` (capital de l'ordre de `.Machine$double.xmax`).
7. Dossier de fenêtre exclu pour `engagement` (exclusion du dossier, puis couverture exclue) : retiré de c̄, décompté, une ligne `dossier_fenetre_exclu`.
8. Une permutation des lignes de `population` et de `unites` donne une sortie `identical()`.
9. Seules les unités `a_valoriser` sont lues et rendues. Une unité 2023 non demandée sur C1 ne provoque pas de refus.
10. Recoupement C1 / DOR1 `identical()` (§ C.14), et F_u `identical()` au facteur que P1 applique à un décès à t_u. Aucun critère `identical()` général avec P1 (§ C.8).
11. n_f < 2 donne des variances `NA` avec motif, sans arrêt. τ = 1 donne `valeur` 0 au statut `jugement_expert`.
12. Aucun paramètre par défaut. Au rang 3, un paramètre absent en appel direct est une erreur interne. `probabilite_reconnaissance_iad` est hors schéma ; son refus de plan entre au rang 4b avec #259.
13. Aucun avertissement (`options(warn = 2)`). Chaque test nouveau échoue sur le commit parent ou porte une valeur en dur (G6).
14. Effet sur les résultats : aucun. La composante n'est pas appelée par `calculer_provisions()` avant 4b ; dix couples `identical()`.

### C.16 Limites déclarées

- IAD sous (1 − τ) (Q4).
- Pas de séparation entre principal et frais (Q5).
- Aucun écrêtement des capitaux atypiques (recensement, (iv)).
- Indépendance du capital et du délai supposée (identité de Wald).
- Date conventionnelle prudente.
- Composante catastrophe absente (M902, restituée par 0b-3).

### C.17 Écarts

- ADR 0013, point 2 : argument `tables` (Q7). Point 24 : `unites` complète, avec drapeau `a_valoriser` (§ C.1). Les deux sont à annoter en fin de branche.
- #258, corps : « facteur de revalorisation et leurs statuts » est remplacé par le coût et son détail (commentaire 7275029348, M947).
- `METHODES_CATALOGUE` et `lectures.csv` entrent au rang 4b (#259), pas au rang 3.


## Historique

| Version | Date | Objet |
|---|---|---|
| `1.0.0` | 30/11/2026 | Partie C (composante `cout_moyen`, coût d'un tardif, #258), consultation 0b-2 d'`actuary-approfondi` ; visa 0d-2 du mainteneur (M956 à M966) ; versée par la session. |
