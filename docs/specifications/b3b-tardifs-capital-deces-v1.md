# Spécification de la branche B3b — tardifs du capital décès (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 30 novembre 2026 (consultation 0b-2 de la branche `claude/tardifs-capital-deces`, PR #257, issue #258 ; mesures sur `f5d54c5`, R 4.3.3, `provie` 0.22.0 installé depuis `git archive`).*
>
> *Statut de la partie C : **visée par le mainteneur le 30/11/2026 (visa 0d-2, option (a) aux onze questions Q1 à Q11, M956 à M966)** ; versée par la session au rang 0, avant le code de #258. Cadre : ADR 0013, accepté (M955) ; M945 à M949. Partie D (poste `tardifs`, produit, restitution des triangles : #259 et #260) : consultation 0b-3 d'actuary-approfondi (mesures sur `d01bf39`), **visée par le mainteneur le 30/11/2026 (fin du visa 0d-2, option (a) de Q12 à Q26, M967 à M981, dont le tableau prévisionnel des provisions totales, M980)** ; versée par la session au rang 0.*
>
> *Les lettres des parties font suite aux parties A et B de la spécification de B3 (`b3-famille-triangle-v1.md`) : un renvoi « § C.n » ou « § D.n » n'est jamais ambigu entre les deux documents.*
>
> *Version `1.1.6` (annotations du 31 décembre 2026, branche `claude/double-effet-reliquats`, PR #457, #447 ; voir l'historique).*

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
| `taux_sans_suite` | `double` dans [0 ; 1] | oui (M903 ; 0 en comptes sociaux : recensement, Q6 (décisions du 7 novembre 2026) *(erratum 1.1.2)*) |
| `structure_familiale` | `list(taux_conjoint` dans [0 ; 1], `nombre_enfants` ≥ 0`)` | oui |
| `age_limite_enfant_majoration` | `integer` dans [0 ; 30] | oui |
| `liens_conjoint_majoration` | sous-ensemble de `LIENS_CONJOINTS` *(erratum `1.1.5` : la constante `.LIENS_CONJOINT` de `R/plan.R`, supprimée en `c27a708` (#292), est remplacée par `LIENS_CONJOINTS` du module `donnees` ; même domaine : `conjoint`, `partenaire_pacs`, `concubin`)* | oui |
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
    *Annotation du 31/12/2026 (`1.1.6` ; #447, **M1492, M1495**)* : « famille réelle, ou structure familiale du plan » est **amendé**. Sinistre instruit : famille réelle. Non instruit : chaque majoration se lit sur la famille en base si une présence l'établit, sur la structure familiale du plan à défaut (spécification de B6r, § 2).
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
- **IAD (Q4 (a)).** Le facteur d'issue (1 − τ) s'applique à tout tardif, IAD comprises. `probabilite_reconnaissance_iad` n'est pas lue. C'est une limite déclarée, sans effet en comptes sociaux (recensement, Q6 (décisions du 7 novembre 2026) *(erratum 1.1.2)* : τ = 0 et probabilité de reconnaissance 1), restituée par la colonne `dossiers_iad_fenetre`.
- **Frais (Q5 (a)).** Seule la colonne du facteur est rendue ; aucun flux de frais n'est séparé (pas d'échéancier pour une unité `survenances`, ADR 0013, point 9). La séparation entre principal et frais (frais de l'art. 31 du règlement délégué) relève de B7 *(erratum 1.1.2 ; la version 1.1.1 écrivait B6)*.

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
- **Non-détermination.** Si n_f < 2, les deux parts sont posées à `NA_real_`, comme `cv_capitaux_fenetre`, et `motif_variance` vaut `variance_capitaux_non_definie`. *(erratum 1.1.1)* Elles ne sont jamais tirées de la propagation d'un `NA` ou d'un NaN : sous τ = 0, un c̄ dont le carré déborde donnerait 0 × Inf = NaN. Le poste n'est pas arrêté (M905). C'est le cas de J1 à J4 (n_f = 1). *(erratum 1.1.2)* Un débordement des parts quand n_f ≥ 2 suit le § C.11, point 8 : `NA` et motif `montant_non_fini`, sans arrêt. *(errata 1.1.3 et 1.1.4)* Limite déclarée : quand un facteur nul multiplie un s²_u ou un c̄_u² qui déborde, le produit IEEE 0 × Inf rend NaN et la règle ci-dessus pose les deux parts à `NA`, motif `montant_non_fini`, au lieu de la valeur finie du calcul exact. C'est le cas (i) sous τ = 1 (parts exactement nulles) ; (ii) sous φ_u² nul en double précision (dépassement inférieur de F_u : méthode « règlement », taux futur négatif, délai de règlement de plusieurs millénaires, que le domaine du plan n'exclut pas ; g ≥ 0 et les taux annuels dans [−5 % ; 20 %] excluent φ_u = 0 en exact) ; (iii) sous τ = 0 dès que c̄_u² déborde (c̄_u > 1,34·10¹⁵⁴ environ) : le terme τ(1 − τ)c̄_u² vaut 0 × Inf, alors que V^proc_u = φ_u² s²_u et que V^est_u est fini (*mesuré* : test « (C.15, 6) point 8, cv fini conservé », trois capitaux de 1,5·10¹⁵⁴). Aucun effet sur le coût ni sur le montant du produit. Le cas (i) est hors d'atteinte en comptes sociaux (τ = 0) et sur les dix couples (τ = 0) ; le cas (iii) demande des capitaux hors de toute échelle monétaire. *(erratum 1.1.4 : la version 1.1.3 rangeait φ_u = 0 parmi les cas hors d'atteinte et omettait le cas (iii).)*
- **Statut** : `approximation_numerique` (§ C.10). La formule du produit qui les emploie relève de 0b-3 (révision 6, § 3.4 bis (ii)).

### C.10 Statut du coût (G4 ; Q1 (a))

- **`jugement_expert`** si au moins une condition est vraie :
  - méthode `cout_moyen_capital_reglement` ;
  - un capital de la fenêtre est reconstitué sous `structure_familiale` ;
    *Annotation du 31/12/2026 (`1.1.6` ; #447)* : lire « un capital de la fenêtre est reconstitué pour un dossier **non instruit** », même si la structure familiale du plan n'entre pas dans le montant.
  - une source S1 (D03c) ou S2 (hypothèse de la vue) touche un dossier retenu de la fenêtre (règle de provenance, spécification de B2, § 5.8, par les mêmes fonctions que P1) ;
  - τ > 0 (facteur d'issue < 1) ;
  - e ≠ 0.
- **`approximation_numerique`** sinon. Motifs : date de décès conventionnelle, et moyenne de fenêtre prise pour l'espérance du capital d'un tardif (recensement, § 3.4 : « facteur de revalorisation : approximation »).
- Le coût n'est **jamais `exact`**. Le zéro exact ne vaut que pour N̂_u = 0, et cette unité n'est pas demandée (point 6). Un coût nul tiré de τ = 1 est `jugement_expert`.
- `hypotheses_defaut` : codes S1 et S2 des dossiers retenus, uniques, triés en tri radix, joints par « ; ».
- *Mesuré* (`c7.R`) : les plans de référence ne déclarent aucune hypothèse. Le coût vaut donc `approximation_numerique` sur J2, J4, V1 et V2, et `jugement_expert` sur C1 (DOR5B, structure familiale) en appel direct.
- *Annotation du 31/12/2026 (`1.1.6` ; #447)* : statut de C1 inchangé. Le motif devient : DOR5B, non instruit.

### C.11 Arrêts et refus, dans l'ordre

L'arrêt par le bilan est fait par l'orchestration, sur les lectures réunies (point 8 (i)). Les unités de lecture sont les dossiers retenus des fenêtres des segments à valoriser. Ordre :

1. `fenetre_cout_incomplete`, puis `cout_moyen_non_determine` (§ C.3), identifiant le segment.
2. Garantie invisible d'un dossier de fenêtre (`dossiers_garantie_invisible(vue, "engagement")`) : `parametre_non_determine`, plus petit dossier en tri radix. C'est une garde, puisque `nombre` arrête d'abord la maille par le même service ; elle est testée par appel direct (précédent M953).
3. Ligne refusée de portée ligne lue pour un dossier de fenêtre (`.lectures_dossiers()`, `arret_refus_ligne()`, tables hors `affiliations` et `famille`) : motif de la ligne de refus. L'attribut `refus_ligne` d'exposition est rendu comme pour P1 (#175).
4. Date de survenance tenue pour inconnue (D02a sous `H`) : `parametre_non_determine`.
5. Refus `plan_incomplet` des taux (§ C.7).
6. Capital ; puis refus de portée ligne de `affiliations` et `famille` ; puis arrêts nés du capital (`affiliation_non_determinee`, `parametre_non_determine`, `assiette_non_determinee`, `famille_non_determinee`), plus petit dossier en tri radix.
7. Refus R2, R1, puis R3 de D03c (`.refuser_lecture_d03c()`, `.refuser_debordement_d03c()`).
8. En dernier, `montant_non_fini`, sans identifiant (Q8 (a)), quand c̄_u (`capital_moyen`), `valeur`, `capital_max_fenetre` ou `part_sans_suite_observee` n'est pas fini, contrôlés par `fini(v, na_admis)`. *(erratum 1.1.2, M992, visa 0d de B3r, Q1 (a))* Les variances et le cv ne sont plus contrôlés par cet arrêt (la version 1.1.1 les y comprenait). Si `variance_processus` ou `variance_estimation` d'une unité n'est pas finie alors que c̄_u et `valeur` le sont, les deux parts de variance de l'unité sont posées à `NA_real_` et `motif_variance` vaut `montant_non_fini`, sans arrêt (M905) ; ce motif est repris sur l'écart-type du poste (§ D.6). Le cv n'est posé à `NA_real_` que s'il est lui-même non fini, sans arrêt. *(errata 1.1.3 et 1.1.4)* Sous la précondition du § C.16 (capitaux positifs ou nuls), cv ≤ √n_f, borne atteinte pour un seul capital non nul (résultat exact : Σ X² ≤ (Σ X)², d'où s² ≤ n_f c̄² ; la version 1.1.3 citait la majoration moins fine n_f/√(n_f − 1)) : un cv non fini n'apparaît qu'avec s² non fini, donc avec des parts à `NA` de motif `montant_non_fini`, qui vaut aussi pour lui. NaN n'est jamais rendu. `NA` n'est admis que là où une règle le pose : variances et cv si n_f < 2 (motif `variance_capitaux_non_definie`), variances sur débordement et cv non fini (ci-dessus), cv si c̄_u = 0, part sans suite sans dossier clos retenu (§ C.9, § C.12). Les facteurs ne sont pas contrôlés à part. Les facteurs d'issue et de frais sont finis par le domaine du plan (§ C.2 : réels finis). Le facteur de revalorisation est couvert par `valeur` : ce produit IEEE est non fini dès que F_u l'est (Inf × 0 = NaN, `NA` propagé), et la colonne `facteur_revalorisation` ne sort qu'avec lui (motif écrit au rang 4b, `27c61e4`). Les colonnes entières (n_f, décomptes) n'ont pas de contrôle de finitude.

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
| `motif_variance` | `NA`, `variance_capitaux_non_definie` (n_f < 2) ou `montant_non_fini` (n_f ≥ 2 et une part non finie, § C.11, point 8) *(erratum 1.1.3)* |
| `statut_resultat` | § C.10 |
| `hypotheses_defaut` | § C.10 |

**Colonnes de diagnostic**, par segment, répétées sur ses unités. *(erratum 1.1.1)* Elles sont calculées unité par unité, sur les dossiers retenus de la fenêtre du segment de l'unité (hors exclus pour `engagement`, § C.3, point 3) ; elles sont donc égales sur les unités d'un même segment. Le nombre de dossiers clos retenus est un champ interne par unité (`clos`), non restitué. Il sert à la règle du `NA` de `part_sans_suite_observee` et au contrôle `montant_non_fini` (§ C.11, point 8).

| Colonne | Contenu |
|---|---|
| `capitaux_reconstitues_fenetre` | nombre de capitaux reconstitués |
| `part_sans_suite_observee` | clos retenus de motif `sans_suite` ou `refus` (`.MOTIFS_SANS_SUITE`) / clos retenus de la fenêtre ; `NA` sans clos retenu ; constat empirique, témoin *(erratum 1.1.1)* |
| `cv_capitaux_fenetre` | √s²/c̄, sur X ; `NA` si n_f < 2 ou si c̄ = 0 *(erratum 1.1.1)* |
| `capital_max_fenetre` | maximum des capitaux C des dossiers retenus, non revalorisés (le cv porte sur X) *(erratum 1.1.1)* |
| `exclus_engagement_fenetre` | nombre de dossiers exclus pour `engagement` |
| `dossiers_iad_fenetre` | nombre de dossiers IAD |

La place de ces colonnes dans le champ `survenances` (préfixe éventuel, colonnes génériques de l'orchestration) relève de 0b-3. Les noms des quatre facteurs ci-dessus sont ceux que fixe la présente partie (ADR 0013, point 15).

**Indicateurs** (Q7 (a)) :
- une ligne `R132_3_1` par année de `taux_par_annee` employée par les F_u, avec `poste = "tardifs"` (même fonction que P1) *(#440, 31/12/2026 : et pour N+1 employée au `taux_futur`)* ;
- une ligne `dossier_fenetre_exclu` par dossier exclu : `depassement = TRUE`, `detail = "id_dossier=…;segment=…"` (précédent : `depot_cdc_echu`).
- *(erratum 1.1.1)* **Indicateur de plan mixte (M962, mis en œuvre au rang 4b sous M982).** La ligne `methode_revalorisation_mixte` de P1 (spécification de B2, § 5.4) est étendue à la composante. `.HORIZONS` reçoit `cout_moyen_capital = "arrete"` et `cout_moyen_capital_reglement = "reglement"`. Une seule ligne, de poste `ensemble`, est rendue dès que les méthodes déclarées parmi P1, P2 et `tardifs/cout_moyen` mêlent l'horizon `arrete` et un autre (« règlement » ou dépôt). Aucune ligne pour un plan homogène, ni sans P1 ou P2 déclaré. Détail : « poste=méthode » de P1 et de P2 joints par « ; », suivi de « ;tardifs=<méthode> » si la composante est déclarée ; sans elle, la chaîne à deux postes est inchangée. La ligne n'est pas rendue par `composante_engagement()` : elle reste dans les indicateurs de P1. Effet : aucun sur les dix couples (plans `recommandees` tous d'horizon `arrete`, plans `alternatives` sans horizon `arrete`).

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

*Annotation du 31/12/2026 (`1.1.6` ; #447, **M1500**)* : ligne « C1, appel direct ». DOR5B, non instruit, a une famille connue (conjoint, un enfant compté) : capital 82 500 au lieu de 78 000. Valeurs actuelles : c̄ **93 000** ; F inchangé ; coût **95 060,24810958904** ; `variance_processus` 95 990 740,496482536 ; `variance_estimation` 19 198 148,099296506 ; cv 0,10306607264882159 ; `jugement_expert`, maximum 100 000 et 2 reconstitués, inchangés. Les autres lignes ne changent pas. Le poste des tardifs de C1 reste à 0.

Pour J2 et J4, n_f = 1 : l'écart-type du produit sera non déterminé. C'est un effet à reporter dans le tableau prévisionnel de 0b-3.

### C.15 Critères d'acceptation (`coder-approfondi`, rang 3)

1. Toutes les valeurs du § C.14 sont remesurées dans `composante_engagement()`.
2. Pour chaque unité, `valeur` est `identical()` au produit des quatre colonnes, dans l'ordre du § C.8, sur les cas du § C.14.
3. `.capital_dossiers()` est extrait, et `capital_deces_dossier()` l'appelle. P1 et P2 restent `identical()` sur les dix couples, et les trois batteries sont inchangées.
4. Une seule lecture du capital (`.capital_dossiers()`) et une seule revalorisation (`facteur_revalorisation()`), vérifiées par `grep`. Aucun appel à `triangle` : graphe des modules inchangé, témoin `triangle -> engagement` refusé.
5. Cas construit d'un dossier `clos` (motif `sans_suite`) sans capital fixé dans la fenêtre : capital reconstitué, et `part_sans_suite_observee` correcte. Avec DOR5A de C1, l'attendu est 82 500 et le c̄ reste 92 100. *(erratum 1.1.1)* *Mesuré* dans le package : le cas comprend aussi DOR3, clos de motif `regle` avec capital fixé, et DOR4, clos de motif `refus` avec capital fixé. On obtient `capitaux_reconstitues_fenetre` = 2 et `part_sans_suite_observee` = 2/3, le motif `refus` comptant comme sans suite (`.MOTIFS_SANS_SUITE`). Témoin : `capital_deces_dossier()` (P1) rend `NA` pour DOR5A clos. Second cas : DO1 de B2 clos sans fixation donne c̄ 82 500 et une part 1 ; un paramètre refusé (D09) qui est lu pour ce capital reconstitué arrête la composante.
   *Annotation du 31/12/2026 (`1.1.6` ; #447)* : c̄ **93 000** au lieu de 92 100. DOR5A reste à 82 500, les reconstitués à 2 et la part observée à 2/3.
6. Un test par motif d'arrêt et par refus du § C.11, dont `fenetre_cout_incomplete`, `cout_moyen_non_determine` (tous les dossiers exclus) et `montant_non_fini` (capital de l'ordre de `.Machine$double.xmax`).
7. Dossier de fenêtre exclu pour `engagement` (exclusion du dossier, puis couverture exclue) : retiré de c̄, décompté, une ligne `dossier_fenetre_exclu`.
8. Une permutation des lignes de `population` et de `unites` donne une sortie `identical()`.
9. Seules les unités `a_valoriser` sont lues et rendues. Une unité 2023 non demandée sur C1 ne provoque pas de refus.
10. Recoupement C1 / DOR1 `identical()` (§ C.14), et F_u `identical()` au facteur que P1 applique à un décès à t_u. Aucun critère `identical()` général avec P1 (§ C.8). *(erratum 1.1.1)* Sous la méthode « règlement », le recoupement avec P1 (`capital_dossier_reglement`) se fait à tolérance. La composante calcule c̄ × (F₁ × F₂) × (1 − τ) × (1 + g), alors que P1 associe (C × F₁) × F₂. *Constat* (mesure hors batterie, `m3.R`) sur DOR1 de C1, pour neuf jeux de paramètres (délais de 30, 90 et 200 jours ; `taux_futur` 0,024, 0,03 et 0,0317) : 5 cas sur 9 ne sont pas `identical()`, avec un écart relatif d'au plus 1,38e-16, soit 1 ulp. La batterie vérifie que F_u est `identical()` à F₁ × F₂, dans cet ordre.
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
- *(erratum 1.1.1)* Capitaux de la fenêtre positifs ou nuls : la précondition est garantie en amont, sans garde propre à la composante. Un capital fixé négatif est refusé par D09 (`evenements.montant` ≥ 0, refus de portée ligne), ce qui arrête le poste (§ C.11, point 3). Un capital reconstitué est positif ou nul : `parametres.valeur` et `affiliations.salaire_reference` sont refusés par D09 s'ils sont négatifs, et le salaire D03c est positif ou nul, contrôlé au plan. Seul un appel direct sur une vue modifiée à la main, hors du bilan, peut produire c̄ = 0 avec s² > 0.

### C.17 Écarts

- ADR 0013, point 2 : argument `tables` (Q7). Point 24 : `unites` complète, avec drapeau `a_valoriser` (§ C.1). *(erratum 1.1.1)* Annotés en fin de branche par `architect` en `18c8d2f` (ADR 0013, annotation du 1er décembre 2026, (a) et (g)).
- #258, corps : « facteur de revalorisation et leurs statuts » est remplacé par le coût et son détail (commentaire 7275029348, M947).
- `METHODES_CATALOGUE` et `lectures.csv` entrent au rang 4b (#259), pas au rang 3.


## D. Poste `tardifs` du capital décès et restitution des triangles (#259, #260 ; M899 à M905, M945 à M949, M955 ; visa 0d-2)

*Décisions du visa 0d-2, fin (option (a) de chacune, 30/11/2026) : Q12 forme de `retirer` (M967) ; Q13 arrêt par grandeur (M968) ; Q14 écart-type par unité seul (M969) ; Q16 `nombre_dossiers` = 0 (M970) ; Q17 motif publié = première ligne de `motifs` (M971) ; Q18 limite déclarée, issue #261 (M972) ; Q19 `nombre` appelée sous l'arrêt du bilan (M973) ; Q20 échec attendu de couverture, issue #262, test d'orchestration sur V1 (M974) ; Q21 libellé `non_determine` des plans C (M975) ; Q22 valeur `postes` (M976) ; Q23 f_ult ≥ 1, clé `sigma` décrite avec son unité (M977) ; Q24 D05 `non_compte` refusé pour `tardifs` et `tous` (M978) ; Q-surv préfixe `<composante>_` partout (M979) ; **Q25 tableau prévisionnel des provisions totales du § D.14 visé par le mainteneur comme annonce du rang 4b (M980, M900)** ; Q26 erratum 1.1.10 de la spécification de B3 (M981). Issues proposées au § D.8 et au § D.15 : créées, #261 et #262.*


### D.0 Objet et sources

La partie D fixe trois choses :
- le commit préparatoire 4a ;
- le commit du poste 4b : catalogue, plan, composante `nombre`, règle `produit`, unités `survenances`, champ `survenances`, représentation ;
- la restitution 5a.

Sources :
- ADR 0013, accepté (M955), en entier ;
- M884, M891, M894, M899 à M905, M945 à M949 ;
- partie C, visée (M956 à M966) ;
- spécification de B3 (`1.1.9`), § A.5 à A.10, § B.1 à B.5 et § B.8 ;
- recensement, révision 6, § 3.4 bis (ii), (v) et (vi), et § 8.5 ;
- issues #259 (commentaire 7275029670), #260 (commentaire 7275030002), #253 (point 1) et #175 ;
- code lu à `d01bf39` :
  - `R/calculer_provisions.R` : `:20`, `:100-107`, `:306-340`, `:409-557`, `:536`, `:566-630` ;
  - `R/triangle.R` : `:435-613`, `:860-930` ;
  - `R/plan.R` : `:276-277`, `:300-332`, `:342-400`, `:451-483` ;
  - `R/garanties.R` : `:113-208`, `:210-238`, `:254-382` ;
  - `R/rapport.R:40` ; `R/outils.R:16` ;
  - `tests/references.R` : `:38-39`, `:198-218`.

### D.1 Rang 4a — `tete_sans_unite` et table de correspondance (aucun effet sur un résultat)

**1. Signature.** `chain_ladder(triangle, queue, tete_sans_unite)`.
- Le troisième argument est obligatoire, sans valeur par défaut (M899). Il vaut `"retirer"` ou `"arreter"` ; toute autre valeur est une erreur interne. La validation au plan entre au rang 4b.
- `diagnostiquer_triangle()` est inchangée (voir le point 5).

**2. `arreter`** : c'est le motif strict de M891. La sortie est `identical()` à celle de `chain_ladder(triangle, queue)` à `d01bf39`, **hors du champ `tete_sans_unite`, qui vaut `"arreter"`** *(erratum 1.1.1)*, sur tous les triangles des tests de B3 et sur les dix couples.

**3. `retirer`.**
- *Lignes retirées.* Soit h l'indice de la première ligne qui porte une unité (cumulé non nul sur une cellule observée). Les lignes 0 à h − 1 sont les survenances de tête sans unité. Si aucune ligne ne porte d'unité, h = 0 et rien n'est retiré : toute diagonale est nulle et la provision vaut 0 (§ B.1).
- *Calcul.* Les grandeurs se calculent par les fonctions internes existantes sur le sous-triangle : lignes h à n − 1, colonnes 0 à n′ − 1, avec n′ = n − h. C'est le triangle « tronqué » du § B.2 et du § B.7. La queue s'applique à l'âge n′ − 1, dernier âge observé d'une ligne non vide (révision 5, (vi)).
- *Replacement dans l'objet de n survenances*, sans changer sa forme :
  - (a) d ≤ n′ − 2 : `facteurs_retenus` et `base_facteurs` du sous-triangle. Ils sont `identical()` à ceux du triangle entier (mesuré, `d5.R`, sur J1, J2, C1, V1 et V2) : une ligne nulle n'entre dans aucun facteur défini d'E1. C'est un résultat exact.
  - (b) d ≥ n′ − 1 : facteur et σ² à `NA`, motif `somme_colonne_nulle`, base (0, 0, 0). Ce sont les valeurs du triangle entier (mesuré).
  - (c) σ²_d pour d ≤ n′ − 3 : identiques au triangle entier (mesuré).
  - (d) σ²_{n′−2} : c'est le dernier terme du sous-triangle, donc la règle de Mack (1993, p. 217, § B.1, M893), d'origine `extrapole`, au statut `jugement_expert` (§ B.8). Le triangle entier le rendrait `variance_non_definie` (m = 1). C'est la seule différence de facteur entre les deux modes. Mesuré : 0, d'origine `extrapole`, sur J1, J2, V1 et V2. *(erratum 1.1.1)* La règle de Mack ne s'applique que si n′ ≥ 4 et si σ²_{n′−3} et σ²_{n′−4} sont tous deux estimés. Sinon, σ²_{n′−2} vaut `NA`, avec le motif 9 `extrapolation_impossible` (grandeur `sigma2`, portée `colonne`). *Mesuré* (`m4.R`, `m5.R`, triangles reconstitués des cinq bases J1, J2, C1, V1 et V2 sous `retirer`) :
    - C1 annuel : n′ = 2 < 4 ;
    - tous les triangles trimestriels et mensuels avec retrait : n′ ≥ 4 (de 6 à 108), mais σ²_{n′−3} est non défini ;
    - aucun triangle annuel de J1, J2, V1 ni V2 n'est concerné.

    La mesure « 0, d'origine `extrapole` » ci-dessus porte sur les triangles annuels.
  - (e) Les lignes retirées reçoivent les grandeurs d'une diagonale nulle (§ B.1) : ultime 0, provision 0, et écart-type et ses parts à 0. Si une cellule contredit le modèle (§ B.2), tous les écarts-types valent `NA`, ceux des lignes retirées compris (« toutes les survenances »).
  - (f) Totaux : ceux du sous-triangle (les lignes retirées y apportent 0).
  - (g) Signalement nouveau `tete_retiree`, de portée `survenance`, dont les éléments sont les libellés retirés. *(erratum 1.1.1)* Le signalement `diagonale_nulle` s'étend aux lignes retirées, dont la diagonale est nulle : leurs libellés précèdent ceux du sous-triangle dans ses éléments. Les lignes de `signalements` se suivent dans cet ordre : `diagonale_nulle`, `facteur_sur_une_survenance` (s'il existe), `tete_retiree`. *Mesuré* (J2) : `diagonale_nulle` = `2018;2019;2022;2023`, `tete_retiree` = `2018;2019`.
  - (h) Champ `tete_sans_unite` ajouté à `methodes$chain_ladder`, après `queue`. *(erratum 1.1.1)* Il figure **sous les deux modes** (`"retirer"` et `"arreter"`) et porte la valeur déclarée, y compris sous un motif global (triangle non déterminé, diagonale partielle), où rien n'est calculé ni retiré (M983, Q-155 (a)).

**4. Table de correspondance (ADR 0013, point 25).**
- Constante sans point du module `triangle`, `METHODES_TRIANGLE <- data.frame(code = "chain_ladder_nombres", estimateur = "chain_ladder", grandeur = "nombres")`.
- La clé de l'objet reste `methodes$chain_ladder`.
- Au rang 4a, un test d'égalité contre le littéral du recensement. Au rang 4b, contre les méthodes du catalogue des composantes de la famille `triangle`.

**5. Diagnostics.** Ils décrivent le triangle reconstitué entier et ne dépendent ni de la queue ni de `tete_sans_unite`.
- Conséquence déclarée : sous `retirer`, la cause du résidu de la colonne n′ − 2 est `variance_non_definie` dans `diagnostics`, alors que `chain_ladder()` extrapole le σ².
- Aucun résidu n'est jamais standardisé par un σ² extrapolé (§ B.6). L'écart est donc sans effet numérique.

**6. Concordance.** Commit `docs:` minimal pour `METHODES_TRIANGLE` (règle 9, exception de concordance).

### D.2 Catalogue (rang 4b)

**1. `postes.csv`** : la ligne de la révision 5, § 8.5, telle quelle.
```csv
deces,tardifs,combinaison,survenances,nombre:triangle;cout_moyen:engagement,produit,psap_vie,TRUE,nombre:chain_ladder_nombres;cout_moyen:cout_moyen_capital;cout_moyen:cout_moyen_capital_reglement,
```

**2. Listes fermées** (`garanties`), ADR 0013, points 16 et 17 :
- `.UNITES_POSTE` = `dossiers`, `contrats`, `survenances` ;
- familles de composante : `triangle`, `engagement` ;
- règles de combinaison : `produit` ;
- `METHODES_CATALOGUE` reçoit `chain_ladder_nombres`, `cout_moyen_capital` et `cout_moyen_capital_reglement`.

**3. `lectures.csv`** reçoit une colonne `composante`, après `poste` (M946).
- Les 147 lignes existantes ont `""`.
- `tardifs` reçoit 59 lignes : 14 de `nombre` (égales à `LECTURES_TRIANGLE`, test d'égalité ensembliste) et 45 de `cout_moyen` (§ C.13).
- *Mesuré* (`d2.R`) : la réunion fait 46 colonnes, dont 13 communes. Seule `extraction.debut_historique` est lue par `nombre` sans l'être par `cout_moyen`. `colonnes_lues(tardifs)` rend donc 46 colonnes.
- Aucune clé de maille n'y figure (ADR 0013, point 22 ; erratum 1.1.10, partie (B)).

**4. Validation** : ADR 0013, point 17. Sont refusés `catalogue_invalide` :
- un préfixe hors de l'espace de la famille du poste ;
- un poste combiné à champs ;
- une composante nommée comme un champ ;
- une règle hors liste ;
- un poste non combiné qui porte des composantes ;
- une ligne de `lectures.csv` de composante inconnue du poste.

### D.3 Schéma du plan du poste (rang 4b ; aucune valeur par défaut, G3)

```
postes$deces$tardifs$nombre = list(methode = "chain_ladder_nombres", parametres = list(
    periode          = "an" | "trimestre" | "mois",
    maille           = "ensemble" | <nom d'une segmentation de perimetre$segmentations, règle ≠ annee_survenance>,
    queue            = list(facteur = f_ult, ecart_type_estimation = s_ult, sigma = σ_ult),
    tete_sans_unite  = "retirer" | "arreter"))
postes$deces$tardifs$cout_moyen = list(methode, parametres)          # § C.2
frais$deces$tardifs$comptes_sociaux$taux_chargement_psap             # réel ≥ 0, exigé
revalorisation$capital_deces$taux_futur                              # exigé avec cout_moyen_capital_reglement
```

**Domaine de la queue (Q23).**
- f_ult : réel fini ≥ 1. Motif : sous S1, le cumulé des nombres ne décroît pas, et f_ult < 1 donnerait des tardifs négatifs. C'est la restriction annoncée au § B.3.
- s_ult et σ_ult : réels finis ≥ 0.
- Description et messages de refus (#253, point 1) : « `sigma` : σ_ult, paramètre de processus de la queue au sens de Var(C_ult | C_{n−1}) = σ²_ult · C_{n−1} (Mack 1999, p. 364). σ²_ult a la dimension d'un nombre de dossiers comptés, comme les σ²_d. Ce n'est pas l'écart-type d'estimation du facteur (`ecart_type_estimation`, s_ult, sans dimension). »

**Refus.**
- `plan_incomplet` : une composante absente ; `periode`, `maille`, `queue` ou l'un de ses trois éléments absent ; `tete_sans_unite` absent ; un paramètre exigé de `cout_moyen` absent ; les frais du poste absents ; `taux_futur` absent avec la méthode « règlement ».
- `plan_invalide` :
  - hors domaine ;
  - maille absente de `perimetre$segmentations`, ou de règle `annee_survenance` (M889) ;
  - paramètres de reconstitution différents de ceux de P1 (Q9 de la partie C) ;
  - `probabilite_reconnaissance_iad` déclarée : entrée inconnue (Q4 de la partie C) ;
  - hypothèse D05 sous `H` de clé `decompte=non_compte` déclarée pour le poste `tardifs` ou `tous` (M884, Q24).

**Extension de M849 (M904 ; ADR 0013, point 13).**
- `segment_non_determine` est exigé pour toute segmentation qui n'est ni la maille d'un poste d'unité `survenances` du périmètre ni de règle `annee_survenance`.
- Pour une règle sans libellé désigné (`contrat`, `nature_contrat`, `ligne_activite`), il est **admis si et seulement s'il est exigé** ; sinon, entrée inconnue, comme aujourd'hui.
- Pour les règles à libellé (M849), il reste exigé.
- Le libellé n'est employé que pour les unités `survenances`. Les unités `dossiers` et `contrats` d'une règle sans libellé gardent leur clé brute : `segments_vue()` ne change que par l'extension du refus de collision à toute segmentation qui porte un libellé.

**Section `restitution`** : `triangles` reste `"aucun"` seul au rang 4b. La liste fermée entre au rang 5a.

### D.4 Composante `nombre` (famille `triangle`)

**1. Point d'appel.** `composante_triangle(vue, plan, tables, catalogue, garantie, poste, composante)`.
- Fonction sans point, non exportée. Elle lit la seule déclaration de sa composante (ADR 0013, point 2).
- Elle enchaîne :
  - `reconstituer_triangles(vue, garantie, grandeur, periode, maille)`, où la maille est rendue sous la forme canonique depuis son nom ;
  - pour chaque triangle reconstitué, `diagnostiquer_triangle()` puis la méthode ;
  - la méthode est choisie par un `switch()` sur l'estimateur de `METHODES_TRIANGLE`, avec contrôle de la grandeur (erreur interne si elle diffère).

**2. Sortie** : `list(unites, arret, refus_ligne, indicateurs, population, segments, triangles, motifs)`.
- `unites` : une ligne par période de survenance de chaque triangle de la maille, lignes vides comprises (U1), triée par segment (radix) puis par `debut`. Colonnes :
  - `segment` (segment de la maille), `survenance` (libellé), `debut` et `fin` (`Date`, bornes de la période, arithmétique unique de `triangle`) ;
  - `valeur` = N̂_i (provision de Chain Ladder) ;
  - `statut_resultat` = `exact` (§ B.8) ;
  - `variance_processus` = P_i, `variance_estimation` = E_i (carrés des parts de Mack) ;
  - `motif_variance` : motif de l'écart-type de la survenance (7, 8, 9 ou 6 du § B.5), ou `NA` ;
  - `diagonale` (`integer`), `ultime`, `retiree` (`logical`).
  - Identité testée : `valeur` est `identical()` à `ultime − diagonale`.
- `population` : `segment`, `survenance`, `id_dossier`, `id_sinistre` (réunion des `unites` des triangles, point 24).
- `segments` : pour chaque unité et chaque segmentation déclarée, le segment de l'unité (règle U2, seule implémentation, ADR 0013, point 12). Il est rendu par une fonction sans point `segments_survenances()` :
  - pour la maille, son segment ;
  - pour `annee_survenance`, l'année civile de `debut` en caractères (forme de `segments_vue()`) ;
  - sinon, le libellé `segment_non_determine` du plan, y compris pour une segmentation de même règle que la maille (aucun emboîtement en B3b, révision 5, (v)).
- `triangles` et `motifs` : la valeur de la reconstitution, objets complétés par leurs diagnostics et leur méthode. C'est la source de la restitution (§ D.16).
- `refus_ligne` : § D.8.
- `indicateurs` : aucun en B3b.

### D.5 Orchestration `produit`, zéro exact, statut d'une unité

**1. Séquence pour chaque poste combiné.**
- (1) Arrêt du bilan (§ D.7, (i)).
- (2) `composante_triangle()`, appelée même si le bilan arrête le poste (Q19).
- (3) Si le poste n'est pas arrêté et qu'une unité a N̂_i ≠ 0 : `composante_engagement(…, unites = unites[, c(segment, survenance, debut, fin)] + a_valoriser, population)` (§ C.1). Sinon, la composante n'est pas appelée (ADR 0013, point 6).
- (4) Combinaison.

**2. Montant d'une unité.**
- `montant_i = valeur_nombre_i * valeur_cout_i`, une multiplication, dans l'ordre des composantes.
- Une unité où N̂_i = 0 vaut exactement 0, sans lecture du coût (les colonnes `cout_moyen_*` valent `NA`).
- Total du poste : `somme_montants()` des unités.

**3. Statut d'une unité** (`statut_resultat`).
- N̂_i = 0 : `exact` (ADR 0013, point 6).
- Sinon : `statut_le_plus_faible(c(statut de N̂ [exact], statut du coût [§ C.10], "approximation_numerique"))`.
  - Le plancher `approximation_numerique` est le statut du produit (identité de Wald sous indépendance supposée, révision 5, (ii)).
  - Un coût nul (τ = 1) donne un montant 0 au statut `jugement_expert`.
- Cellule `ensemble` : le statut le plus faible des unités. Méthode `nombre:<m>;cout_moyen:<m>` ; statut de méthode `recommandee` si les deux le sont, `alternative` sinon (ADR 0013, point 18).

**4. Assemblage** (ADR 0013, point 9).
- Cellule `ensemble` : famille `combinaison`, niveau `calcul`, `nombre_dossiers` selon le § D.9, attributs `identifiant_arret` et `refus_ligne`.
- `dossiers` et `echeanciers` vides ; `indicateurs` = ceux de `cout_moyen` ; élément `survenances`. *(erratum 1.1.1)* La ligne `methode_revalorisation_mixte`, étendue à `tardifs` par M982 (§ C.12), ne figure pas parmi ces indicateurs : elle reste dans ceux de P1.
- `.unites()` reçoit une branche `survenances` : `id_dossier` et `id_contrat` à `NA`, `champ` `""`, `montant`, `statut_resultat`, et la clé (`segment_maille`, `survenance`) ajoutée à la clé commune du contrôle des doublons.
- `.segment_unites()` lit `segments` de la sortie de `nombre`, sans écrire de règle.

### D.6 Écart-type du produit

**1. Par unité, N̂_i ≠ 0** (révision 6, § 3.4 bis (ii)), avec v_i, s²_proc,i et s²_est,i rendus par `cout_moyen` (§ C.9) :
```
processus_i  = v_i^2 * P_i + N_i * s2_proc_i
estimation_i = v_i^2 * E_i + (N_i^2 + E_i) * s2_est_i
ecart_type_i = sqrt(v_i^2 * (P_i + E_i) + N_i * s2_proc_i + (N_i^2 + E_i) * s2_est_i)
```
- Les colonnes rendues sont `ecart_type_processus` = √processus et `ecart_type_estimation` = √estimation (E2.25).
- Statut : `approximation_numerique`, sous le modèle de Mack et celui du coût d'un tardif. Constant, il n'a pas de colonne (§ B.8).

**2. Par unité, N̂_i = 0.**
- P_i = E_i = 0 : écart-type 0. La formule vaut 0 quel que soit le coût.
- P_i + E_i > 0 (facteurs égaux à 1 avec un σ² extrapolé positif, ou une queue d'écarts-types positifs) : `NA`, motif `cout_non_demande`. Le coût n'est pas lu (point 6) ; le lire exposerait le poste à un refus `plan_incomplet` sur une année sans taux, que le point 6 écarte.

**3. Motif de non-détermination** (`motif_ecart_type`), le premier applicable :
1. motif de `nombre` (`motif_variance` : 7, 8, 9 ou 6) ;
2. motif de `cout_moyen` (`motif_variance` de l'unité de coût) : `variance_capitaux_non_definie` (n_f < 2) ou `montant_non_fini` (part de variance du coût non finie, § C.11, point 8) ; *(erratum 1.1.3)* la version 1.1.2 ne citait que le premier ;
3. `cout_non_demande` ;
4. `montant_non_fini` (somme de la msep non finie).

Un écart-type non déterminé n'arrête jamais le poste (M905).

**4. Agrégation sur le poste et le segment : non restituée en B3b (Q14).**
- Sous le modèle, msep(Σ N̂_i v̂_i) = Σ msep_i + 2 Σ_{i<k} [v_i v_k Ĉov(N̂_i, N̂_k) + N̂_i N̂_k Ĉov(v̂_i, v̂_k) + Ĉov(N̂_i, N̂_k) Ĉov(v̂_i, v̂_k)].
  - Ĉov(N̂_i, N̂_k) est la covariance d'estimation de Mack entre survenances (Mack 1993, corollaire, p. 220-221, plus le terme s²_ult de la queue). Les processus de deux survenances sont indépendants sous l'hypothèse (1) de Mack.
  - Ĉov(v̂_i, v̂_k) = φ_i φ_k (1 − τ)² s²/n_f pour deux unités d'un même segment (fenêtre commune, e = 0) ; 0 entre segments.
- Ni l'une ni l'autre covariance n'est une sortie des composantes (ADR 0013, point 7 : « seules valeurs et parts rendues »). La somme des variances des unités sous-estimerait la msep, car les covariances sont positives.
- B3b restitue donc l'écart-type par unité seulement. Aucune colonne n'est ajoutée à `provisions` (ADR 0013, « Ce que l'ADR ne règle pas »).
- *Constat* (`d1.R`) : sur V1 et V2, une seule unité a N̂_i ≠ 0, et toutes les autres ont P = E = 0. Les termes croisés y sont nuls, et la msep du poste égalerait celle de l'unité. Ce n'est pas vrai en général.

### D.7 Arrêts : sources, ordre, motif publié (un seul par poste)

**(i) Bilan.**
- `postes_a_arreter()` sur `colonnes_lues(tardifs)` (les 46 colonnes).
- Pour un motif traité X (D03i), le poste est arrêté si une composante d'une famille qui n'exclut pas le motif lit (T, c) (seconde dérivation, point 21).
- Limite : un refus de portée table ou colonne sur une colonne que seule `cout_moyen` lit arrête le poste même si aucune unité n'est à valoriser. L'arrêt du bilan ne connaît pas les unités ; c'est le précédent de B2. *(erratum 1.1.1)* L'arrêt de `tardifs` par D03i (traité X, visibilité non déterminée) sur un contrat relève de la règle générale ci-dessus, et non de cette limite. En effet, `contrats.id_contrat` est lu par `nombre`, dont la famille n'exclut pas D03i : la population des survenances est donc indéterminée. Cas W1 à W3 : CTC1 sans date d'effet, D03i sous `conserver`, `tardifs` arrêté D03i ; W4 sous `exclure` : calculé, 0.

**(ii) Composante `nombre`**, dans cet ordre.
- **a. Causes de la reconstitution** (§ A.7) : poste arrêté si `motifs` n'est pas vide.
  - Motif publié : celui de la première ligne de `motifs`, dans l'ordre des étapes de `reconstituer_triangles()`. Les causes de portée maille précèdent celles de portée segment.
  - Identifiant : le premier de ses `identifiants` s'il y en a ; sinon son `segment` s'il est renseigné ; sinon `NA` (Q17).
  - Les causes cumulées restent toutes lisibles dans `motifs`, et dans le champ `triangles` au rang 5a.
- **b. Méthode**, triangles en tri radix des segments. Le poste est arrêté si et seulement si une ligne de `methodes$chain_ladder$motifs` porte sur la grandeur `tout`, `ultimes`, `provision` ou `provision_totale` (motifs 1, 2, 4, 5, et 6 sur ces grandeurs).
  - Motif publié : le premier dans l'ordre de la liste fermée du § B.5.
  - Identifiant : `<segment>/<premier élément>`, ou `<segment>` pour une portée `triangle`.
  - Le motif 3 seul (S_d = 0 sur une colonne qu'aucune survenance ne lit) n'arrête pas : la provision est déterminée. Le motif 6 seul sur l'écart-type n'arrête pas (Q13).

**(ii′) Composante `cout_moyen`** : l'ordre du § C.11.

**(iii)** En dernier, `montant_non_fini`, sans identifiant : un produit d'unité ou la somme du poste n'est pas fini. Ensuite `.arreter_segments_non_finis()` s'applique sans changement.

**Forme de la cellule arrêtée** : celle de B2 (montant, nombre et statut `NA`, aucune unité, aucune ligne du champ `survenances`).

### D.8 Exposition aux refus de portée ligne (#175) et appel sous arrêt

**1. `refus_ligne` de `nombre`** : indices des lignes de portée ligne de `refus_tables` dont une ligne refusée est lue pour une unité possible de la maille, hors fenêtre comprise, **sauf les dates de développement d'une unité hors fenêtre, qui ne sont pas lues** (M910) *(erratum 1.1.1)*. La survenance et les clés de maille d'une telle unité restent lues (M933, erratum 1.1.7 de la spécification de B3).
- Colonnes concernées : celles de `LECTURES_TRIANGLE` et, pour une règle sans libellé, les clés de maille, par `lignes_refus_ligne_vue()` comme la reconstitution.
- Calcul fait que la maille soit arrêtée ou non, dès que la population d'`etats_a_date()` est lue (étape 2 de la reconstitution). Si la reconstitution s'arrête à l'étape 1 (refus de portée table ou colonne), l'exposition est vide.

**2. `refus_ligne` de `cout_moyen`** : celui du § C.11, point 3.

**3. Exposition du poste** : la réunion des expositions des composantes calculées.
- **Limite déclarée (Q18 (a))** : une composante non calculée parce qu'une source antérieure a arrêté le poste n'expose rien. Le poste peut alors manquer dans `postes_arretes` d'une ligne que ses dossiers de fenêtre liraient, et la copie d'enjeu `refus` manque.
- Effet : aucune provision. Sur les dix couples : aucune ligne de portée ligne candidate (*mesuré*, `d3.R`).
- Une composante non appelée faute d'unité à valoriser n'expose rien, à juste titre : aucune unité ne lit la ligne.

**4. `nombre` sous arrêt du bilan.** Elle est appelée (Q19 (a)), sans effet sur le motif publié. Son triangle est restitué au rang 5a (point 27), et son exposition est calculée. `cout_moyen` n'est pas appelée.

### D.9 `nombre_dossiers` et cellule `total` (Q16)

**Recommandé : 0 pour toute cellule calculée du poste** (`ensemble` et segments).
- C'est le précédent de P3, « P3 compte 0 » (spécification de B2, § 6.4, point 5), et la règle de segment existante `sum(!is.na(us$id_dossier))` (`R/calculer_provisions.R:512`) le rend déjà.
- La règle du total (`:536`) est inchangée.
- `NA` reste la marque d'une cellule arrêtée.
- Le nombre de tardifs n'est pas un nombre de dossiers : il se lit dans `nombre_valeur` du champ `survenances`.
- C'est un écart à la recommandation de la révision 5, (v) (« `NA` recommandé »), que le plan renvoyait à 0b-3.

### D.10 Champ `survenances` (M945 ; ADR 0013, point 15)

**Forme.** `data.frame` placé après `dossiers` dans `CHAMPS_RESULTAT`.
- Une ligne par unité × référentiel × poste combiné calculé, triée en radix par (`garantie`, `referentiel`, `poste`, `segmentation`, `segment`, `survenance`). Les libellés de période se trient chronologiquement.
- Colonnes fixes : constante `COLONNES_SURVENANCES`, étendue par la branche qui ajoute une composante. Zéro ligne, mêmes colonnes, sans poste combiné.

**Colonnes génériques** (orchestration) : `garantie`, `referentiel`, `poste`, `segmentation` (nom de la maille, ou `ensemble`), `segment`, `survenance`, `debut`, `fin`, `methode`, `montant`, `statut_resultat`, `ecart_type`, `ecart_type_processus`, `ecart_type_estimation`, `motif_ecart_type`.

**Colonnes de composante** : `<composante>_<nom>`, où `<nom>` est le nom fixé par la partie C ou par le § D.4 (Q-surv).
- `nombre_` : `valeur`, `statut_resultat`, `variance_processus`, `variance_estimation`, `motif_variance`, `diagonale`, `ultime`, `retiree`.
- `cout_moyen_` : les 12 colonnes par unité et les 6 colonnes de diagnostic du § C.12, dans leur ordre (`cout_moyen_valeur`, `cout_moyen_capital_moyen`, `cout_moyen_facteur_revalorisation`, `cout_moyen_facteur_issue`, `cout_moyen_facteur_frais`, …).
- Elles valent `NA` pour une unité non demandée.

**Invariants testés** :
- `montant` est `identical()` à `nombre_valeur * cout_moyen_valeur` si `nombre_valeur != 0`, sinon `montant == 0` ;
- `cout_moyen_valeur` est `identical()` au produit des quatre colonnes, dans l'ordre ;
- la somme commune par poste est `identical()` à la cellule `ensemble` ;
- aucune ligne d'un poste arrêté ;
- aucune ligne de `dossiers` pour `tardifs` ;
- invariance par permutation des lignes de la base.

### D.11 Représentation `provie-resultat-2` (M949)

- `.representer()` : avant la branche `data.frame`, **une matrice est la liste nommée de ses colonnes, dans leur ordre** (noms = `colnames`). Les `dimnames` de ligne ne sont pas écrits : les libellés sont dans `survenance` de l'objet.
- `REPRESENTATION_CANONIQUE <- "provie-resultat-2"`, relevé une seule fois, au rang 4b.
- *Mesuré* (`d2.R`, `d6.R`, prototype hors dépôt) :
  - à `d01bf39`, un résultat qui porte un triangle est refusé par `ecrire_valeurs()` ;
  - avec la règle, l'aller-retour `lire_liste()` est `identical()` sur les dix couples ;
  - le champ `triangles` occupe 112 à 142 lignes de texte.

### D.12 Fiche, étapes, usages, limite catastrophe

- **`ETAPES`** : trois lignes après `risque_en_cours`, de condition « chaque poste combiné au périmètre » :
  - `composante_triangle` (module `triangle`) ;
  - `composante_engagement` (module `engagement`) ;
  - `combinaison` (module `calculer_provisions`).
- **Ligne du poste dans `fiche$parametres_retenus$postes`** : `famille = "combinaison"` ; `parametres` = texte canonique de `list(declaration, identifiant_arret, regle_combinaison = "produit", composantes = "nombre:triangle;cout_moyen:engagement")`.
  - La composante catastrophe absente se lit dans `composantes` (M902). C'est le précédent de A2 de B2, où la fiche dit par la liste des postes ce qui manque.
  - Les lignes des postes non combinés sont inchangées.
- **`.USAGES_POSTES`** reçoit `deces, tardifs, "", "", serie_tme` (indicateur `R132_3_1`, § C.12).
- La limite A2 de B2 (« total sans tardifs ») est levée par B3b, hors composante catastrophe. C'est à dire en clair dans la documentation.

### D.13 Plans des tests et plans de référence

- **Les quinze littéraux** (*vérifié*, `grep -c`) : `b2_bases.R` 6, `references.R` 3, `unitaires/plan.R` 3, `donnees.R`, `engagement.R` et `garanties.R` 1 chacun.
  - Ils reçoivent la déclaration du poste et ses frais par un seul auxiliaire de `tests/b2_bases.R`, sans copie.
  - 22 littéraux de segmentation de règle sans libellé, dans 6 fichiers, sont à trier : seuls ceux qui passent par `valider_plan()` avec `deces` au périmètre reçoivent le libellé.
- **Plans de référence** (`plan_reference_jeu()`, `b2_plan_reference()`) :
  - `nombre` : `an`, `ensemble`, queue (1, 0, 0), `retirer` ;
  - `cout_moyen` : `cout_moyen_capital` (`recommandees`), ou `cout_moyen_capital_reglement` avec `delai_reglement_jours = 30L` (`alternatives`) ;
  - paramètres de reconstitution égaux à ceux de P1 du même plan, sans `probabilite_reconnaissance_iad` ;
  - `taux_sans_suite = 0`, `survenances_cout = 3L`, `date_deces = "milieu_periode"`, `taux_evolution_capitaux = 0` ;
  - frais du poste : 0,01 ;
  - plans C : `segment_non_determine = "non_determine"` pour `nature_contrat` (Q21 ; hors du domaine du dictionnaire, *vérifié* `colonnes.csv`).
- **Comparateur** : `CLES_SURVENANCES` = clés du § D.10, passées à `comparer_feuilles()`. `couverture_methodes()` reconnaît un jeton `composante:methode` présent dans la méthode de la cellule (ADR 0013, conséquences).

### D.14 Tableau prévisionnel avant / après (rang 4b ; *mesuré* par appels directs, `d1.R`, `d2.R`, `d3.R`)

**Provisions totales `deces`, `comptes_sociaux`, `ensemble` — visa du mainteneur.**

| Couple | Avant | Après | Écart | Explication |
|---|---|---|---|---|
| J1, J3 | 0 (`exact`) | 0 (`exact`) | 0 | N̂ = 0 partout : têtes 2018 et 2019 retirées, facteurs 1-2 à 4-5 égaux à 1, diagonales 2022, 2023 et 2025 nulles |
| J2, J4 | 0 (`exact`) | 183 296.81999999998 (`approximation_numerique`) | +183 296.81999999998 | N̂_2024 = 2 (f₀ = 3) × coût 91 648.409999999989 (c̄ 89 400, F 1.0149999999999999, g 0,01) |
| C1 | 445 437.94515185681 (`jugement_expert`) | inchangé | 0 | têtes 2017 à 2023 retirées ; f₀ = 1 ; N̂ = 0 partout |
| C2 | 479 136.1128749089 (`calcule`) | `NA`, `arrete`, `poste_arrete:tardifs` | — | `diagonale_partielle` (arrêté au 2025-01-01, M894, M900) |
| C3 | 469 931.43956946838 (`jugement_expert`) | inchangé | 0 | comme C1 ; `cout_moyen_capital_reglement` non appelée |
| C4 | 506 119.16159325209 (`calcule`) | `arrete`, `poste_arrete:tardifs` | — | comme C2 |
| V1 | 1 653 405.3232027949 (`approximation_numerique`) | 1 697 128.5409129704 (inchangé) | +43 723.217710175551 | N̂_2025 = 0.43478260869565233 (10/23) × 100 563.40073340359 = 43 723.217710175486 |
| V2 | 1 203 438.5556947836 (`approximation_numerique`) | 1 253 441.8002023592 (inchangé) | +50 003.24450757564 | N̂_2024 = 0.55555555555555536 (5/9) × 90 005.840113636354 = 50 003.244507575735 |

L'écart d'un total diffère de la cellule de tardifs au dernier chiffre : le total est la somme commune triée des quatre postes.

**Autres grandeurs — visa d'`actuary`.**

| Grandeur | Couples | Avant → après | Explication |
|---|---|---|---|
| cellule `tardifs`/`ensemble` | les dix | absente → 0 (J1, J3, C1, C3 ; `exact`), valeurs ci-dessus (J2, J4, V1, V2 ; `approximation_numerique`), `arrete` (C2, C4) | poste nouveau |
| `tardifs` et `total`, `nature_contrat`/`non_determine` | C1, C3 | absentes → 0, `exact`, `nombre_dossiers` 0 | U2 : unités sous le libellé (M904) |
| `tardifs`, `nature_contrat`/`collectif_obligatoire` et `individuel` | C2, C4 | absentes → `arrete` | poste arrêté, segments vus par les autres postes |
| `total`, `nature_contrat` (deux segments) | C2, C4 | `calcule` → `arrete` | règle du total arrêté |
| lignes de `provisions` | J, V : 4 → 5 ; C : 10 → 13 | — | ci-dessus |
| champ `survenances` (nouveau) | J1 8, J2 7, J3 8, J4 7, C1 9, C3 9, V1 10, V2 9, C2 et C4 0 lignes | — | U1 |
| écart-type d'unité | V1 2025 : 81 794.599863502619 (processus 74 907.479203238137, estimation 32 851.577226169036 *(erratum 1.1.1)*) ; V2 2024 : 75 877.525606922485 (67 661.548244597609 ; 34 341.138323782565) ; J2, J4 : `NA` (`hypothese_mack_contredite`, n_f = 1 aussi) ; J1, J3 : `NA` (motif 7) ; C1, C3 : 0 | — | § D.6 ; coefficients de variation 1,87 (V1) et 1,52 (V2). *(erratum 1.1.1)* L'estimation de V1 2025 est la valeur du package. Le prototype (`d1.R`) rendait …044, soit 1 ulp de plus : il lisait la variance de Mack avant la racine et le carré, alors que le package lit E_i = (`ecart_type_estimation`)² |
| `indicateurs` | J2, J4, V1, V2 | +1 ligne `R132_3_1`, poste `tardifs` | une année de taux employée par F_u (2024, 2024, 2025, 2024) ; *hypothèse* sur le décompte de la fonction de P1, à remesurer |
| `donnees$enjeu` | V2 | 0 copie *(erratum 1.1.1)* | Les 9 rangées D12 (`engagement`, `evenements.type_evenement`, `conserver`) sont de garantie `incapacite` (2) ou `ensemble` (7), hors de la garantie `deces` : aucune copie vers un poste de `deces` (règle de l'enjeu par poste : spécification de B2, § 6.4, point 7, qui renvoie à la spécification `donnees`, § 4.5, point 3) ; *mesuré*. La prévision « +9 copies » est infirmée |
| `fiche` | les dix | plan (poste, frais ; libellé pour C) ; ligne `tardifs` des paramètres retenus ; ligne `total` (« postes » + `tardifs`) ; `empreintes$representation` → `provie-resultat-2` | § D.12, D.11 |
| `dossiers`, `echeanciers`, `bilan$segments` | les dix | inchangés | aucune unité `dossiers` ou `contrats` |

L'annonce du recensement est confirmée : quatre totaux augmentent, deux passent à `arrete`, quatre sont inchangés. L'ADR 0011, point 22, est à amender en ce sens.

### D.15 Couverture (ADR 0011, point 15)

- `nombre:chain_ladder_nombres` et `cout_moyen:cout_moyen_capital` : couvertes par J2, J4, V1 et V2.
- `cout_moyen:cout_moyen_capital_reglement` : **non couverte**. C3 rend une cellule à 0 (aucune unité à valoriser) ; C4 est arrêté.
- Recommandé (Q20 (a)) : échec attendu, avec renvoi à une issue (proposée ci-dessous), et un test d'orchestration sur la base de V1 sous cette méthode. Valeur en dur : 0.43478260869565233 × 100 811.36528315718 = 43 831.0283839814 (*mesuré*, `d2.R`, à partir du § C.14).

### D.16 Rang 5a — restitution des triangles (M948, M942)

- **Liste fermée** `plan$restitution$triangles ∈ {"aucun", "postes"}` (Q22). Le message de `R/plan.R:277` est remplacé.
- **`"aucun"`** : `NULL`.
- **`"postes"`** : `list(triangles, motifs)`.
  - `triangles` : objets rendus par `composante_triangle()` (diagnostics et `methodes` compris, `identical()`), réunis sur les postes du plan, sous la clé `<garantie>/<segmentation>/<segment>/<grandeur>`, en tri radix.
  - Une même clé lue deux fois (deux postes combinés ou deux référentiels) doit porter des objets `identical()` ; sinon, erreur interne (aucun cas en v1). *(erratum 1.1.1)* Il en va de même pour un bloc de `motifs` (garantie, segmentation, grandeur) : il doit être `identical()`, il est rendu une fois, sinon erreur interne (aucun cas en v1).
  - `motifs` : `garantie`, `segmentation`, `grandeur`, puis les colonnes du § A.5. *(erratum 1.1.1)* Les blocs (garantie, segmentation, grandeur) suivent le tri radix ; l'ordre des lignes d'un bloc est conservé, et sa première ligne est le motif publié (§ D.7). Les colonnes du § A.5 et leurs types sont ceux de `COLONNES_MOTIFS_TRIANGLE` et de `motifs_vides_triangle()` (module `triangle`, seule définition) ; un `motifs` lu d'autres noms, d'un autre ordre ou d'autres types est une erreur interne. Sans motif, le champ a zéro ligne et ces neuf colonnes.
  - Les triangles d'un poste arrêté sont rendus, y compris sous l'arrêt du bilan (Q19).
- **Aucun recalcul** : deux plans qui ne diffèrent que par cette valeur rendent `provisions` et `survenances` `identical()`.
- **Plans de référence** : `restitution$triangles = "postes"`.
- **Feuilles nouvelles** (*mesuré*, `d6.R`, prototype) : un triangle `deces/ensemble/ensemble/nombres` et 0 ligne de `motifs` par couple. Lignes de texte : J1 et J3 128, J2 et J4 121, C1 et C3 135, C2 et C4 112 (méthode : `diagonale_partielle`), V1 142, V2 135. La fiche change aussi (plan). Visa d'`actuary` ; aucun total ne change.

### D.17 Critères d'acceptation (`coder-approfondi`)

**Rang 4a**
1. `arreter` : sortie `identical()` à celle de `d01bf39` **hors du champ `tete_sans_unite`, et champ = `"arreter"`** *(erratum 1.1.1)*. Les tests de B3 passent avec `"arreter"` sans changer un attendu.
2. `retirer` : J2 (provision 2024 = 2 ; f₀ = 3 ; σ²_{3-4} = 0 `extrapole` ; motif 7 seul ; `tete_retiree` = `2018;2019`). *(erratum 1.1.1)* « Motif 7 seul » se lit : seul motif de l'écart-type (`hypothese_mack_contredite`, cellule `2020/0-1`, sur `sigma2`, `ecart_type` et `ecart_type_total`). La ligne `somme_colonne_nulle` (motif 3, colonnes `4-5;5-6`) n'arrête pas (§ D.7, (ii) b).
3. `retirer` : V1 (total 0.43478260869565233 ; écart-type total 0.75723770884713815 ; TP_ult 0.47101449275362334 ; TE_ult 0.10239445494643984) et V2 (0.55555555555555536 ; 0.80667227831942589). J1 = 0 ; C1 = 0 avec écarts-types 0 ; C2 : `diagonale_partielle`. Tolérance 1e-10. *(erratum 1.1.1)* TP_ult et TE_ult sont des variances : les carrés de `ecart_type_total_processus` et de `ecart_type_total_estimation` (§ B.1).
4. Identités du § D.1, point 3 (a) à (c), (e) et (f) ; triangle sans unité (rien retiré) ; n′ = 1.
5. Valeur hors liste ou absente : erreur interne.
6. `METHODES_TRIANGLE` et son test.
7. Dix couples `identical()`, trois batteries vertes, `docs:` de concordance.

**Rang 4b**
1. Tableau du § D.14 remesuré dans le package, une ligne par grandeur. Toute ligne inexpliquée arrête le circuit. La régénération 4c rend ces écarts, ni plus ni moins.
2. Invariants du § D.10. Zéro exact : une unité à N̂ = 0 d'année absente de `taux_par_annee` ne cause aucun refus.
3. Refus du plan du § D.3, un test chacun, dont M884, M904 et Q9.
4. Arrêts du § D.7, un test chacun :
   - cause de reconstitution, dont le cumul de deux causes ;
   - motif 2 (C2) ;
   - motifs 4 et 5 (J2 sous `arreter`) ;
   - motif 6 ;
   - motif 3 seul non arrêtant (triangle construit 0 0 2 / 0 0 / 0) ;
   - arrêt par `cout_moyen` ;
   - `montant_non_fini` du produit ;
   - motifs 7 à 10 laissent l'écart-type `NA` sans arrêt.
5. Écarts-types du § D.14, à 1e-10 ; cas n_f = 1 avec Mack déterminé (`variance_capitaux_non_definie`) ; cas `cout_non_demande`.
6. `nombre_dossiers` selon Q16.
7. Fiche, `ETAPES`, `.USAGES_POSTES`.
8. Lectures : égalité avec `LECTURES_TRIANGLE` ; 45 lignes ; réunion de 46.
9. Refus du catalogue de l'ADR 0013, point 17.
10. Exposition de `nombre` (test) et limite du § D.8 (test qui la documente).
11. Graphe des modules inchangé ; aucun appel de service de `donnees` avec `"combinaison"` ; aucun nom de garantie ni de composante dans `.unites()`, `.segment_unites()`, `.agreger()` ni `segments_vue()` (`grep`).
12. Représentation : aller-retour avec matrice ; nom `provie-resultat-2`.
13. Couverture selon Q20.
14. Aucun avertissement (`options(warn = 2)`). Chaque test nouveau échoue sur le parent ou porte une valeur en dur.

**Rang 5a**
1. `aucun` rend `NULL`.
2. `postes` rend des objets `identical()` à ceux qu'a lus le poste, y compris pour C2 et sous l'arrêt du bilan.
3. `provisions` et `survenances` `identical()` entre les deux valeurs.
4. Fiche rejouable ; empreinte stable.
5. Tableau des feuilles du § D.16.

### D.18 Limites déclarées

- Composante catastrophe absente (M902).
- Écart-type du poste non restitué (§ D.6, point 4).
- Exposition d'une composante non calculée (§ D.8).
- Arrêt du bilan sur une colonne lue par `cout_moyen` seule (§ D.7, (i)).
- Diagnostics calculés sur le triangle entier sous `retirer` (§ D.1, point 5).
- J2 et J4 reposent sur f₀ = 3 *(erratum 1.1.2)* : f₀ = Σ C_{i,1} / Σ C_{i,0} = 3 / 1 sur le sous-triangle 2020 à 2023 (mode `retirer`). Le dénominateur est un seul décès, d'un seul dossier (DO0065, survenance 2021) ; le numérateur compte trois décès (deux de 2020, de base nulle au développement 0, et un de 2021). Une cellule contredit le modèle de Mack (§ B.2). La version 1.1.1 écrivait « estimé sur quatre décès » : c'est le nombre des unités du triangle (DO0060, DO0061, DO0064, DO0065), non la base du facteur. *Mesuré* (consultation 0b de B3r, `provie` à `0e71b05`) : `base_facteurs` 0-1, somme 1, positives 1, nulles puis positives 1 ; facteurs retenus 3, 1, 1, 1 ; provision 2024 = 2, identiques sur J2 et J4.
- *(erratum 1.1.1)* Cellule arrêtée d'un poste dans un segment que son type d'unité ne peut produire. Un poste arrêté reçoit une cellule `arrete` pour chaque segment où un autre poste de la garantie a une cellule (spécification de B2, § 6.4, point 2). C'est vrai aussi du segment `nature_contrat/non_determine`, que seules les unités `survenances` de `tardifs` produisent (M904). P3, d'unité `contrats`, ne peut jamais y tomber, mais son arrêt y arrête aussi la cellule `total`. Aucun effet sur un total `ensemble` ni sur les dix couples. Suivi : #263 (M986). *(erratum 1.1.2, visa 0d de B3r, Q2 (a))* Convention déclarée : la règle de la spécification de B2, § 6.4, point 2, est uniforme et ne dépend pas du type d'unité des postes. Le total d'un segment est arrêté dès qu'un poste de la garantie y a une cellule arrêtée. #263 est soldée par cette limite.
- *(erratum 1.1.1)* Restitution des triangles : clé sans période, poste, paramètres de méthode ni référentiel ; deux lectures différentes sous une même clé sont une erreur interne (inatteignable en v1 : un seul poste combiné, un seul référentiel).

### D.19 Écarts à annoter en fin de branche

*(erratum 1.1.1)* Écarts aux ADR **portés** par `architect` en `18c8d2f` (*vérifié* : `git show 18c8d2f --stat`, quatre fichiers sous `docs/adr/`, 57 lignes ajoutées et 2 supprimées) :

- ADR 0013 (annotation du 1er décembre 2026, « écarts de la spécification de B3b et du code des rangs 3 et 4b ») :
  - point 2 : appel de `nombre` sous l'arrêt du bilan — porté, (b) ;
  - point 3 : `segments` et colonnes de détail de `nombre` — porté, (c) ;
  - point 9 : trois lignes de `ETAPES` — porté, (d) ;
  - point 11 : clé `segment_maille` — porté, (e) ;
  - point 15 : préfixe des colonnes — porté, (f).
- ADR 0011, point 22 : annonce de l'effet sur les totaux — portée et confirmée par la mesure (annotation du 1er décembre 2026, (a)).
- Même commit : ADR 0010 (points 1, 4, 6, 8, 16, 17 et 22) et ADR 0007 (points 1 et 2), annotations du poste combiné, du champ `survenances` et de la représentation `provie-resultat-2`.
- Hors ADR, **restent à lever par leurs auteurs** (ADR 0013, même annotation, (i)) :
  - #259, critère 5 : grandeur, et non numéro de motif ;
  - révision 5 du recensement, (v) : `nombre_dossiers`.

## Historique

| Version | Date | Objet |
|---|---|---|
| `1.0.0` | 30/11/2026 | Partie C (composante `cout_moyen`, coût d'un tardif, #258), consultation 0b-2 d'`actuary-approfondi` ; visa 0d-2 du mainteneur (M956 à M966) ; versée par la session. |
| `1.1.0` | 30/11/2026 | Partie D (poste `tardifs` du capital décès #259, restitution des triangles #260), consultation 0b-3 d'`actuary-approfondi` ; fin du visa 0d-2 du mainteneur (M967 à M981, dont le tableau prévisionnel des provisions totales, M980) ; issues #261 et #262 créées ; versée par la session. |
| `1.1.1` | 01/12/2026 | Erratum de fin de branche, sans décision nouvelle, rédigé par `actuary-approfondi` et versé par la session sous le mandat M987 (visas a priori, validation a posteriori). Alignement sur M982 (indicateur de plan mixte à trois postes : § C.12, § D.5) et sur M983 (champ `tete_sans_unite` sous les deux modes : § D.1, point 2 et (h), § D.17, rang 4a, point 1). Réserves du rang 3 : § C.9, § C.11 point 8, § C.12, § C.15 points 5 et 10 ; précondition des capitaux, § C.16. Avis d'`actuary` des rangs 4a (§ D.1 (d) et (g), § D.17 points 2 et 3), 4b (§ D.7 (i), § D.8 point 1, § D.14, § D.18) et 5a (§ D.16, § D.18). Écarts portés en `18c8d2f` (§ C.17, § D.19). Code lu et mesuré à `edeee6c`. |
| `1.1.2` | 01/12/2026 | Erratum du rang 0 de B3r (PR #272), rédigé par `actuary` (consultation 0b) et versé par la session après le visa 0d de B3r : renvois « Q6 » précisés (recensement, Q6, décisions du 7 novembre 2026 ; § C.2, § C.8) ; frais de l'art. 31 relevant de B7 (§ C.8) ; débordement des variances du coût aligné sur M905 (M992, #269 ; § C.9, § C.11 point 8), motif `montant_non_fini`, cv à `NA` seulement s'il est non fini (visa 0d, Q1 (a)) ; base de f₀ de J2 et J4 (§ D.18, mesurée à `0e71b05`) ; convention de #263 déclarée (§ D.18, visa 0d, Q2 (a)). Aucun résultat modifié (document). |
| `1.1.3` | 01/12/2026 | Erratum du rang 1 de B3r (#269, `9b840c1`), rédigé par `actuary` (validation aval) et versé par la session : motif `montant_non_fini` des parts du coût au § C.14 et au § D.6 (point 3, rang 2) ; borne du cv (§ C.11, point 8) ; limite τ = 1 ou φ = 0 avec débordement (§ C.9). Aucun résultat modifié (document). |
| `1.1.4` | 01/12/2026 | Erratum de fin de branche de B3r (PR #272), rédigé par `actuary-approfondi` (validation de la documentation, R3) et versé par la session : limite déclarée du débordement des parts complétée (§ C.9 : φ_u² nul en double précision dans le domaine du plan ; cas τ = 0 avec c̄² débordant, mesuré) ; borne fine du cv √n_f (§ C.11, point 8). Aucun résultat modifié (document). |
| `1.1.5` | 05/12/2026 | Erratum de fin de branche de B4r (PR #307), rédigé par `actuary` et versé par la session : § C.2, schéma du plan, domaine de `liens_conjoint_majoration` renvoyé à `LIENS_CONJOINTS` (`c27a708`, #292). Aucun résultat modifié (document). |
| `1.1.6` | 31/12/2026 | Annotations de fin de branche de B6r (PR #457), rédigées par `actuary` et versées par la session : famille connue avant l'instruction (#447), § C.4, § C.10, § C.14 (ligne C1) et § C.15, point 5. Résultats modifiés : ceux de #447, visés (M1500). |
