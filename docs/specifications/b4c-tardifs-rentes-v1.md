# Spécification de la branche B4c — tardifs des rentes (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 8 décembre 2026 (consultation 0b de la branche `claude/tardifs-rentes`, PR #324 ; périmètre M1151 et Q-199 (a) : #276, #266, T-q #326, T-r #327, T-s #328 ; Q-200 (a), Q-201 (a), Q-202 (a)). Mesures sur `04f31c9`, R 4.3.3, `provie` installé par `git archive HEAD` puis `R CMD INSTALL --no-test-load` dans une bibliothèque hors dépôt (§ 11).*
>
> *Statut : **version `1.0.0`, visée par le mainteneur le 08/12/2026** (visa 0d, en session : option recommandée aux questions QB4c-1 à QB4c-7, tableau prévisionnel du § 5.7 validé comme annonce et valeurs des plans du § 5.2 acceptées (QB4c-8), issue I-1 créée : #332). Versé par la session au rang 0 ; décisions consignées par `architect` à partir de M1159 (`docs/feuille-de-route.md`, § 4.10). Valeurs exactes du rang 5 soumises au visa du mainteneur.*
>
> *Renvois : feuille de route, § 1.31 et son plan 0a ; recensement, § 3.4, § 3.4 bis, § 3.6, § 3.7, § 8.5, § 8.6 ; spécification de B3b (`b3b-tardifs-capital-deces-v1.md`, parties C et D, modèle du premier poste combiné) ; spécification de B4b (`b4b-rentes-a-constituer-v1.md`, § 4 et § 10 : taux d'ouverture, adaptateur `vap_rente_reconstituee`) ; ADR 0013 (points 2 à 9, 15, 17, 18, 24, 25, 27), ADR 0014 (points 4 et 31, ligne B4c), ADR 0010 (point 6). Ce document ne réécrit rien des spécifications de B3b ni de B4b. Un renvoi s'écrit « spécification de B4c, § n ».*

## 0. Objet, sources, mesures

**Objet.** Le poste `tardifs` (P7) des garanties `rente_conjoint` et `rente_education`, en comptes sociaux seuls, rattaché à la PSAP vie (sous-compte des tardifs, ANC 333-4 : existence du compte, aucun texte de calcul ; recensement, § 3.7). Second poste combiné de la v1 : règle `produit` (ADR 0013, point 5) d'une composante `nombre` de la famille `triangle` (`deces_tardifs_taux_ouverture`, T-q) et d'une composante `cout_moyen` de la famille `engagement` (`vap_moyenne_ouverture`, T-r). Avec les deux reliquats de la famille `triangle` qu'appelle un second poste combiné : ordre et nombre des composantes au catalogue (#276) et clé de restitution des triangles (#266, Q-200 (a)).

**Hors périmètre** (fiche § 1.31) : les alternatives et le témoin de P7 (`vap_sinistre_type`, `bornhuetter_ferguson_nombres`, `chain_ladder_dossiers_rentes`), la meilleure estimation (B7), l'aléa viager des rentes (§ 4.7), la composante catastrophe.

**Mesures** (scripts de la consultation, hors dépôt ; commandes et sorties au § 11).

| Mesure | Script | Objet |
|---|---|---|
| M1 | `m1_totaux.R`, `m5_tot.R` | provisions totales de R1 à R5 à `04f31c9` ; contenu des bases |
| M2 | `m2_triangle.R` | triangle des décès de chaque base de R1 à R5, restreint et entier ; dossiers de rente avec ou sans dossier décès |
| M3 | `m3_cout.R` | rentes de la fenêtre de R1 et R2, ordre de grandeur du coût ; refus de portée table ou colonne |
| M4 | `m4_collision.R` | collision de clé des triangles (#266) sous la clé actuelle et sous Q-200 (a) |

## 1. #276 — ordre et nombre des composantes au catalogue

**Constat** (*vérifié*, lecture du code à `04f31c9`). `composantes_catalogue()` (`R/garanties.R:288-299`) refuse un élément mal formé, un nom en double, un nom de `CHAMPS_POSTE` et une famille hors de `.FAMILLES_COMPOSANTE`, mais ne contrôle ni l'ordre ni le nombre. La forme de la règle `produit` n'est gardée qu'au calcul, par une erreur interne de `.composantes_combinees()` (`R/calculer_provisions.R:813-822`).

**Règle** (lieu : validation des postes combinés à la lecture du catalogue, même lieu que la règle d'unicité du § 2 ; contrat partagé, ADR 0013, points 1 et 17) :
- règle `produit` : **exactement deux composantes**, de familles **`triangle` puis `engagement`**, dans cet ordre ; sinon refus `catalogue_invalide` (colonne `composantes`), message qui nomme le poste et la forme attendue ;
- les noms restent libres sous les règles existantes ; l'orchestration lit les composantes par position (`comp$nom[1L]`, `comp$nom[2L]`, `R/calculer_provisions.R:146-150`), ce que la règle rend sûr.

**Garde de `.composantes_combinees()`** : *recommandé*, la garder comme erreur interne inatteignable sur un catalogue lu (défense contre un catalogue construit hors de `catalogue_garanties()`), commentée comme telle ; sa suppression est admise si `coder` l'argumente au commit (critère P3.3 de la fiche).

**Effet** : aucun (catalogue embarqué conforme : une seule ligne combinée, `nombre:triangle;cout_moyen:engagement`, *vérifié*, `inst/extdata/garanties/postes.csv`).

**Critères** : catalogues du test de #265 (composantes inversées ; une seule composante ; trois composantes) refusés `catalogue_invalide` à la lecture ; mutant qui retire la règle tué ; quinze couples `identical()` ; batteries de la fiche, P3.2.

## 2. #266 — clé de restitution des triangles (Q-200 (a))

**Constat mesuré (M4).** Sous la clé actuelle, écrite par la reconstitution avec la garantie de l'objet (`R/triangle.R:362`), deux postes qui lisent le triangle des décès, l'un entier, l'autre restreint, rendent la même clé `deces/ensemble/ensemble/nombres` avec des objets différents : `.triangles_restitues()` s'arrête sur l'erreur interne « deces/ensemble/ensemble/nombres lu deux fois (postes ou référentiels) avec des objets différents » (*vérifié*, § 11, M4). Le cas se produit dès qu'un plan réunit `deces` et une garantie de rente sous `restitution$triangles = "postes"`, et aussi entre `rente_conjoint` et `rente_education`, dont les restrictions diffèrent en général. Les blocs de `motifs` sont déjà rangés par la garantie du poste (`l$garantie`, `.triangles_lus()`, `R/calculer_provisions.R:989-994`) : seule la clé des triangles porte la garantie de l'objet. Le constat P0.4 du plan, écrit en *hypothèse*, est **vérifié**.

**Forme retenue (Q-200 (a), décidée).**
- Clé = `<garantie du poste lecteur>/<segmentation>/<segment>/<grandeur>`, écrite en un seul lieu, `.triangles_lus()`, à partir de `pp$garantie` et des champs de l'objet ; forme inchangée. Mesure sous cette clé (M4) : `deces/ensemble/ensemble/nombres` et `rente_conjoint/ensemble/ensemble/nombres`, sans erreur.
- L'objet `triangle_reconstitue` garde sa garantie (`deces`) : la clé dit quel poste l'a lu, l'objet dit ce qui est compté.
- **Règle d'unicité** au catalogue : au plus un poste combiné par garantie dont une composante `triangle` a une grandeur donnée ; sinon `catalogue_invalide` à la lecture (même lieu que #276). La grandeur se lit par `METHODES_TRIANGLE` sur les méthodes `nombre:` du poste.
- Le référentiel reste sous la règle d'identité actuelle jusqu'à B7.
- **Dix couples du décès** : clé inchangée (garantie du poste = garantie de l'objet = `deces`) ; `identical()` attendu, *vérifié par construction* (la chaîne ne change que si les deux garanties diffèrent).

**Restriction portée par l'objet (QB4c-6).** *Recommandé* : **aucun champ nouveau** dans `triangle_reconstitue` ; la restriction se lit par la clé (garantie du poste ≠ garantie de l'objet ⇒ population restreinte aux versions de la garantie du poste, § 3.2), par les `unites` de l'objet (les seules unités comptées) et par la fiche du poste (méthode `deces_tardifs_taux_ouverture`). Un champ `restriction` toujours présent changerait la représentation des dix couples du décès, qui restituent leurs triangles (constat P0.5 du plan : 103 à 133 lignes `triangles/triangles/` par couple) : régénération de structure pour un gain de lecture. Un champ présent seulement quand la population est restreinte donnerait deux formes à une même classe : écarté.

**Critères** : un plan qui réunit `deces` et `rente_conjoint` (puis `rente_education`, puis les trois) sous `restitution$triangles = "postes"` rend chaque triangle sous sa clé, sans erreur interne (base construite, § 6) ; un catalogue à deux postes combinés de même garantie et de même grandeur est refusé `catalogue_invalide` ; quinze couples `identical()` au rang 2.

## 3. T-q (#326) — composante `nombre` `deces_tardifs_taux_ouverture` (famille `triangle`)

### 3.1 Définition

Par unité u = (segment de la maille, période de survenance i) :

```
N_rentes_u = N_deces_u(restreint) × τ_g
```

- N_deces_u : décès tardifs de la survenance, par Chain Ladder sur le **triangle des décès restreint** (§ 3.2), par les fonctions de P4 sans seconde implémentation (`reconstituer_triangles()`, `diagnostiquer_triangle()`, `chain_ladder()` avec `queue` et `tete_sans_unite`) ;
- τ_g : taux d'ouverture du lien `ouverture_rente` de la garantie g (M1127), **nombre moyen de rentes de g ouvertes par décès couvert** (QB4b-3 (a), spécification de B4b, § 4.5 ; probabilité pour `rente_conjoint`), lu une seule fois (§ 3.4).

Le « nombre » du poste est donc un **nombre de rentes**, et le coût du § 4 un **coût par rente** (§ 4.3) : c'est la condition de cohérence du produit pour `rente_education`, où τ peut dépasser 1.

### 3.2 Restriction de la population (QB4c-1)

**Lecture recommandée (A) : triangle restreint.** La population de la reconstitution est celle de P4 (`.population_triangle(vue, "deces")`, `R/triangle.R:372`, seule implémentation), restreinte par un argument `restriction` (code de la garantie de rente, `NULL` pour P4) aux unités (dossiers `deces`) dont le sinistre a, **à sa survenance, une version en vigueur de la garantie de rente de même (`id_contrat`, `college`) que la garantie souscrite du dossier `deces`**.
- Prédicat : `.gev_brut()` de `donnees` (`R/donnees.R:6299`), le même que la première recherche de S3 de `.situations_rente()` (`R/donnees.R:11334`) et que D14, exposé par une fonction **sans point** de `donnees` qui rend un verdict à trois valeurs par dossier (vrai, faux, inconnu si seule une version de visibilité non déterminée le satisfait). Aucune seconde écriture de la couverture d'une date.
- **#148 n'est pas un préalable** (*vérifié par construction*) : chaque unité du triangle a un dossier `deces`, dont la garantie souscrite donne le contrat et le collège ; le repli par l'affiliation (`.couverture3()`), qui touche #148, n'est jamais lu.
- Sans restriction, la population et la reconstitution sont inchangées : dix couples `identical()`.

**Traitements** (aucune valeur de repli, F4 de la spécification de B3) :
- verdict inconnu pour une unité possible : la maille est arrêtée, motif existant `garantie_non_determinee`, table `garanties_souscrites`, identifiants des dossiers `deces` en cause ;
- refus de portée table ou colonne sur une colonne lue par la restriction (`garanties_souscrites.date_effet`, `date_fin`, `college`, `code_garantie`, `id_contrat`) : étape 1 de la reconstitution (toute la maille) ;
- refus de portée ligne sur une version de la garantie de rente appariée à une unité possible : toute la maille, motif du refus (règle des clés de maille, § A.7 de la spécification de B3) ; ces lignes entrent dans l'exposition de la composante (`.exposition_triangle()`, même population restreinte).

**Lecture B (alternative, écartée) : triangle entier × part couverte.** N_deces_u(entier) × (part des décès déclarés de la survenance couverts par la rente). Elle garde le volume du triangle entier, mais suppose une même cadence de déclaration pour les deux sous-populations, hypothèse non vérifiable ici. Mesure (M2, arithmétique de la consultation sur les sorties du package) :

| Couple | N̂ entier | N̂ restreint (A) | Part couverte | N̂ entier × part (B) |
|---|---|---|---|---|
| R1 (`-08`, 2025-12-31) | 0,434782608696 | **0,380952380952** | 27/30 | 0,391304347826 |
| R2 (`-08`, 2024-12-31) | 0,555555555556 | **0,625000000000** | 23/25 | 0,511111111111 |

Les deux garanties de rente sont souscrites sur les mêmes contrats dans `-08` : le triangle restreint est le même pour `rente_conjoint` et `rente_education` (27 et 23 unités).

### 3.3 Paramètres, sortie, statut

- **Paramètres** : ceux de `chain_ladder_nombres` (spécification de B3b, § D.3) : `periode`, `maille`, `queue = list(facteur, ecart_type_estimation, sigma)`, `tete_sans_unite`, sans valeur par défaut, mêmes domaines et refus. Aucune contrainte d'égalité avec le poste `tardifs` du décès (populations différentes, clés différentes).
- **Table de correspondance** : `METHODES_TRIANGLE` reçoit la ligne `deces_tardifs_taux_ouverture`, estimateur `chain_ladder`, grandeur `nombres`, et une colonne qui dit que la méthode lit la garantie liée du lien `ouverture_rente`, restreinte, et multiplie par τ (forme fixée par `coder` ; la colonne vaut « non » pour `chain_ladder_nombres`).
- **Garantie reconstituée** : la garantie liée (`deces`), lue au catalogue par la fonction du § 3.4 ; `.GARANTIES_TRIANGLE` reste `"deces"`.
- **Sortie** : celle du § D.4 de la spécification de B3b, avec `valeur` = N_rentes_u, et deux colonnes de facteurs (QB4c-5) : `deces` (N̂ restreint, `identical()` à `ultime − diagonale`) et `taux_ouverture` (τ) ; identité testée : `valeur` est `identical()` à `deces * taux_ouverture`. `population` : unités restreintes (lue par la fenêtre du coût, § 4.2).
- **Zéro exact** : N_deces_u = 0 ⇒ `valeur` = 0 (τ fini), unité non demandée au coût (ADR 0013, point 6).
- **Statut** : N̂ = 0 : `exact`. Sinon **`jugement_expert`** : τ est une hypothèse déclarée sans diagnostic (spécification de B4b, § 8, « Taux d'ouverture déclaré seul ») ; le recensement écrit « comme P4 ; produit en approximation » (§ 3.7), ce qui vaut pour N̂ ; le facteur déclaré abaisse le statut, comme le facteur d'issue τ > 0 abaisse celui du coût de P4 (spécification de B3b, § C.10).
- **Arrêts** : ceux de P4 (§ D.7 (ii) de la spécification de B3b), plus ceux du § 3.2.

### 3.4 Taux d'ouverture : une lecture (Q-201 (a), décidée)

- Une fonction **sans point** de `garanties` (nom fixé par `coder`, par exemple `lien_ouverture_rente(catalogue, plan, garantie, referentiel)`) rend la garantie liée (catalogue, `liens.csv`) et τ déclaré (`plan$liens[[g]][[liee]][[lien]]$taux_ouverture[[referentiel]]`) ; un lien absent ou multiple, ou un τ absent d'un plan validé, sont des erreurs internes (comme `R/engagement.R:3217-3225`).
- **Une seule constante** du lien, prise dans `.LIENS` (`R/garanties.R:72`) ; `.LIEN_OUVERTURE` (`R/engagement.R:3171`) et `.LIEN_OUVERTURE_RENTE` (`R/plan.R:78`) disparaissent ; `.v_liens()` valide la section par cette constante.
- Lecteurs : `.rentes_constituer_calcul()` (lecture actuelle déplacée, résultats `identical()`) et la composante `nombre`. Aucune arête nouvelle (`triangle` → `garanties` est admise, `tests/controles/graphe_modules.R:138`).

### 3.5 Parts de variance du nombre (QB4c-4)

Modèle : nombre de rentes R = Σ_{j ≤ N} B_j, où N est le nombre de décès tardifs (modèle de Mack, parts P_u et E_u de la survenance) et B_j le nombre de rentes ouvertes par le décès j, indépendant de N, d'espérance τ.
- Variance totale d'une somme composée : Var(R) = E[N]·Var(B) + Var(N)·τ² (résultat exact sous ce modèle).
- **Recommandé** :
  - `variance_processus` = τ²·P_u + N̂_u·Var(B) ; `variance_estimation` = τ²·E_u (τ déclaré : aucune erreur d'estimation propre) ;
  - `rente_conjoint` : B de Bernoulli, Var(B) = τ(1 − τ) (τ ∈ [0 ; 1], domaine du plan, spécification de B4b, § 4.3) ;
  - `rente_education` : Var(B) **non définie** (seule l'espérance est déclarée ; spécification de B4b, § 4.9) : les deux parts sont `NA`, avec un motif nouveau de la liste du § D.6.3 de la spécification de B3b (`variance_ouverture_non_definie`, nom fixé par `coder`) ; l'écart-type de l'unité est non déterminé, le poste n'est **pas** arrêté (M905).
- Statut : approximation (code `approximation_numerique`) une fois N̂, P et E substitués, comme en P4. La formule du produit (§ D.6 de la spécification de B3b) s'applique sans changement, N̂ y étant lu comme le nombre de rentes.
- Ce qu'elle ne mesure pas : l'incertitude de τ, déclaré ; l'erreur de modèle de la restriction.

### 3.6 Critères (T-q)

1. Une seule population de triangle : appelants de `.population_triangle()` cités (`grep`) ; restriction par argument ; prédicat de `donnees` sans point, lu aussi par `.situations_rente()` si `coder` y ramène la première recherche de S3 (admis, sans effet mesuré attendu).
2. Un seul lecteur du taux d'ouverture et une seule constante du lien (`grep` cité).
3. Quinze couples `identical()`.
4. Valeurs en dur sur la base de test du § 6 : triangle restreint (cumulés), N̂ restreint, `valeur` = N̂ × τ, parts du § 3.5 pour les deux garanties ; mutant de la restriction (restriction ignorée) tué ; verdict inconnu (version de visibilité non déterminée) : arrêt `garantie_non_determinee`.

## 4. T-r (#327) — composante `cout_moyen` `vap_moyenne_ouverture` (famille `engagement`)

### 4.1 Définition (QB4c-3)

Coût d'une rente tardive de l'unité u :

```
v_u = (1 / n_u) × Σ_{r ∈ W_u} X_{r,u}
```

où X_{r,u} est la valeur, à l'arrêté A et sous le **plan courant**, de la rente r de la fenêtre **transposée à la date de décès conventionnelle t_u** de l'unité : même bénéficiaire (même âge exact au décès, même sexe, même lien, même situation), décès le t_u au lieu de la survenance s_r. X_{r,u} comprend les **arrérages courus** de début de service à A (termes échus, probabilité 1, frais `taux_chargement_psap`) et la valeur actuelle probable des termes futurs (frais `taux_chargement_gestion`), exactement comme une unité `famille_connue` de P6 (`vap_rente_reconstituee`, spécification de B4b, § 4.4) :
- **adaptateur** : une branche de `composante_engagement()` (`R/engagement.R:3635`) qui construit les tranches des rentes transposées et les passe au chemin de `vap_rente_reconstituee`, puis au noyau `vap_rente()` (`R/engagement.R:691`), **inchangé** (ADR 0014, point 31, ligne B4c) ;
- **transposition** : naissance du bénéficiaire décalée de (t_u − s_r) jours ; début de service le premier jour du mois qui suit t_u (`debut_service = "mois_suivant_survenance"`) ; ancre de revalorisation max(A, début) ; origine de survie `arrete` (spécification de B4b, § 4.3 et § 4.4) ;
- **montant** : reconstitué par la règle de P6, `taux_rente` × `salaire_reference` de l'affiliation qui couvre s_r (palier d'âge pour l'éducation, `parametres.csv`), × (1 + e)^durée(s_r → t_u), e = `taux_evolution_rentes` déclaré (0 admis ; jugement d'expert s'il est non nul ; même forme que `taux_evolution_capitaux` de P4, spécification de B3b, § C.5) ;
- **date de décès conventionnelle** t_u : la fonction de P4, seule implémentation (`date_deces = "milieu_periode"`, spécification de B3b, § C.6).

Motifs : c'est la lecture littérale de la ligne du recensement (« valeur actuelle probable moyenne à l'ouverture des dossiers récents, recalculée avec le plan courant, ramenée à l'arrêté, arrérages courus depuis le décès compris », § 3.7), et le seul chemin qui ne demande aucune seconde implémentation (montant, début, termes échus, frais, revalorisation : ceux de P6).

**Alternatives écartées.**
- (b) Montant observé de l'événement `ouverture_service` de la rente r. Plus fidèle au montant servi, mais il porte les revalorisations entre l'ouverture et sa saisie, et une rente `non_ouvert` (P6, S1) n'en a pas : deux règles de montant dans la fenêtre.
- (c) Valeur actuelle probable à l'ouverture de r, capitalisée de s_r à A au taux technique. Plus simple, mais elle ignore la survie entre l'ouverture et A et les termes échus : approximation sans gain.

### 4.2 Fenêtre et population

- **Fenêtre W_s** : les K dernières périodes de survenance du segment (K = `survenances_cout`, sans valeur par défaut), par la règle et le code de P4 (spécification de B3b, § C.3, point 1 ; `fenetre_cout_incomplete` si moins de K unités).
- **Rentes de la fenêtre** : les rentes retenues dans la vue à A (`rentes_a_date()`, famille `engagement`), de classe `service`, `suspension`, `extinction` ou `non_ouvert`, des dossiers de la garantie g dont le sinistre est une unité de la `population` du nombre (dossier `deces` restreint, § 3.2) de survenance dans W_s. La moyenne porte sur des **rentes** (une par bénéficiaire), non sur des dossiers (§ 3.1).
- **Exclusions pour `engagement`** : rente ou dossier exclu, ou garantie souscrite de couverture exclue : hors de la moyenne, décompté (`exclus_engagement_fenetre`) et restitué par une ligne d'indicateur `dossier_fenetre_exclu` (précédent de P4, spécification de B3b, § C.3, point 3, Q2).
- **Dossiers sans rente** de la fenêtre (P6, S2a) et sinistres S3 : hors de la moyenne, décomptés (diagnostic `dossiers_sans_rente_fenetre`) : limite déclarée (§ 8).
- **Volume nul** : n_u = 0 ⇒ arrêt `cout_moyen_non_determine` (motif existant, identifiant le segment). Seul remède en v1 : un plan à K plus grand ; `vap_sinistre_type` (faible volume) est hors périmètre.
- **Rentes de classe non déterminée** dans la fenêtre : arrêt `parametre_non_determine` (règle de P5 et P6).

Mesure (M3) : R1 (A = 2025-12-31, K = 3) : 5 dossiers et 5 rentes de `rente_conjoint`, 4 dossiers et 7 rentes de `rente_education` ; R2 (A = 2024-12-31) : 3 et 3, 3 et 4 (dont RR0016 à RR0018, `non_ouvert`).

### 4.3 Parts de variance du coût (révision 6 : « à définir en B4 ») (QB4c-4)

```
s2_u                  = Σ (X_{r,u} − v_u)² / (n_u − 1)        # n_u ≥ 2, sommes triées
variance_processus_u  = s2_u
variance_estimation_u = s2_u / n_u
```

- Sens : `variance_processus` est la variance du coût d'**une** rente tardive tirée dans la population de la fenêtre (hétérogénéité des bénéficiaires et des montants) ; `variance_estimation` est celle de la moyenne v_u. Frais compris dans X : aucun facteur φ séparé.
- **Limite** : l'aléa viager de chaque rente (variance de la valeur actualisée autour de son espérance, à caractéristiques données) n'est pas compris : il n'est restitué par aucun chemin du package (spécification de B4, § B.17 : « l'aléa de processus non plus (B4c) ») et demanderait un second moment au noyau, hors du tableau de l'ADR 0014, point 31. La part de processus est donc **sous-estimée** ; limite déclarée (§ 8), issue proposée (§ 10, I-1, #332).
- n_u < 2 : parts `NA`, motif nouveau `variance_rentes_non_definie` (le code `variance_capitaux_non_definie` de P4 désigne des capitaux : réemploi écarté) ; poste non arrêté (M905). Débordement : règle du § C.11, point 8, de la spécification de B3b.
- Statut : `approximation_numerique`.

### 4.4 Statut du coût

- **`jugement_expert`** si : une rente de la fenêtre est valorisée sous une hypothèse `H` (D03a, D03b, D03c, D03h, D06…) ou sous une source S1 à S4 du § B.10 de la spécification de B4 et du § 4.4 de la spécification de B4b ; e ≠ 0.
- **`approximation_numerique`** sinon : moyenne de fenêtre prise pour l'espérance du coût d'une rente tardive, date de décès conventionnelle, transposition à âge au décès constant.
- Jamais `exact`.
- Mesure (M3) : la fenêtre de `rente_education` de R1 contient RR0012 (âge imputé de D03a, `jugement_expert` en P5) : coût `jugement_expert` attendu sur R1 ; les autres fenêtres de R1 et R2 sont `exact` en P5 et P6 (*mesuré*, statuts des dossiers de la fenêtre) : coût `approximation_numerique` attendu.

### 4.5 Paramètres, arrêts, sortie

**Paramètres** (`postes$<g>$tardifs$cout_moyen = list(methode = "vap_moyenne_ouverture", parametres)`, sans valeur par défaut) : `survenances_cout` (entier ≥ 1), `date_deces` (`"milieu_periode"`), `taux_evolution_rentes` (réel fini > −1), `origine_survie` (`"arrete"`), `debut_service` (`"mois_suivant_survenance"`), `poursuite_etudes` (`"certaine"`, `rente_education`), et, sous D03a `regle`, `ecart_age_conjoint` et `loi_age_enfant` égaux aux autres nœuds du plan (QB4b-5). Autres sections : `taux$<g>$tardifs$comptes_sociaux` (réel dans [−0,05 ; 0,20] ou `"taux_tarif"`) ; `frais$<g>$tardifs$comptes_sociaux$taux_chargement_gestion` et `$taux_chargement_psap` (réels ≥ 0) ; `revalorisation$rentes$<g>`, `conventions`, tables de P5 (partagées).

**Arrêts**, dans l'ordre : fenêtre (`fenetre_cout_incomplete`, `cout_moyen_non_determine`) ; garantie invisible d'un dossier de fenêtre ; ligne refusée de portée ligne lue pour une rente de la fenêtre ; rente de classe non déterminée ; assiette (`affiliation_non_determinee`, `assiette_non_determinee`) ; arrêts du calcul par rente (ceux de P6) ; refus R2 puis R1 (règle de la spécification de B4b, § 4.7, erratum 1.0.9) ; en dernier `montant_non_fini`. Aucun motif d'arrêt nouveau.

**Sortie** : `list(unites, arret, refus_ligne, indicateurs)` (ADR 0013, point 3) ; par unité : `valeur` (v_u), `valeur_futurs` et `valeur_echus` (moyennes des deux parts, `valeur` est `identical()` à leur somme `somme_montants()` dans cet ordre, à défaut au plus 1 ulp : point de mesure de `coder`), `date_deces_conventionnelle`, `dossiers_fenetre`, `rentes_fenetre` (n_u), `variance_processus`, `variance_estimation`, `motif_variance`, `statut_resultat`, `hypotheses_defaut` ; diagnostics par segment : `cv_valeurs_fenetre`, `valeur_max_fenetre`, `exclus_engagement_fenetre`, `dossiers_sans_rente_fenetre`. Aucun échéancier (unité `survenances`, ADR 0013, point 9).

### 4.6 Critères (T-r)

1. Une branche de `composante_engagement()` ; corps de `vap_rente()` inchangé (`git diff` de la fonction vide) ; aucune seconde implémentation de la valeur actuelle probable d'une rente, du montant reconstitué, de la date conventionnelle ni de la fenêtre (recherches citées).
2. Valeurs en dur sur la base de test du § 6, par deux chemins (package ; R de base sans `provie`) à 1e-10 : une rente de conjoint et deux rentes d'éducation transposées (arrérages courus, actualisation à A, paliers), la moyenne, les parts de variance ; volume nul (arrêt) ; n_u = 1 (parts `NA`).
3. Égalité de contrôle : une rente de la fenêtre dont s_r = t_u donne X_{r,u} égal à la valeur de P6 d'une unité S1 de même bénéficiaire et de même montant (à 1e-10).
4. Quinze couples `identical()`.

### 4.7 Limites propres à la composante

- Aléa viager non compris dans la part de processus (§ 4.3).
- Revalorisations entre t_u et A non reconstituées (règle de P6, spécification de B4b, § 4.4) : biais faible, non prudent.
- La situation de l'enfant transposé est celle de l'enfant de la fenêtre à la dernière information (pas de reconstitution de la scolarité à un autre âge).

## 5. T-s (#328) — poste `tardifs` de `rente_conjoint` et `rente_education`

### 5.1 Catalogue

```csv
rente_conjoint,tardifs,combinaison,survenances,nombre:triangle;cout_moyen:engagement,produit,psap_vie,TRUE,nombre:deces_tardifs_taux_ouverture;cout_moyen:vap_moyenne_ouverture,
rente_education,tardifs,combinaison,survenances,nombre:triangle;cout_moyen:engagement,produit,psap_vie,TRUE,nombre:deces_tardifs_taux_ouverture;cout_moyen:vap_moyenne_ouverture,
```

- Format courant (dix colonnes, unité `survenances`) ; méthodes recommandées seules ; aucun témoin (un témoin n'entre qu'avec son implémentation).
- `METHODES_CATALOGUE` reçoit `deces_tardifs_taux_ouverture` et `vap_moyenne_ouverture`.
- `lectures.csv` (colonne `composante`) : `nombre` = `LECTURES_TRIANGLE` (14 lignes) + colonnes de la restriction (`garanties_souscrites` : `date_effet`, `date_fin`, `college` ; les autres y sont déjà) ; `cout_moyen` = lectures de `rentes_a_constituer` de la même garantie, champ `famille_connue` (spécification de B4b, § 4.1), plus `rentes` et `evenements` de P5 pour les classes. Tests d'égalité ensembliste contre `LECTURES_TRIANGLE` (∪ restriction) et contre les lectures de P6, comme en B3b (§ D.2, point 3).
- `.USAGES_POSTES` : tables de P5 pour la composante `cout_moyen`.
- #276 et la règle d'unicité du § 2 sont satisfaites (une ligne combinée par garantie).

### 5.2 Plan

| Chemin | Domaine | Exigence |
|---|---|---|
| `postes$<g>$tardifs$nombre` | `list(methode = "deces_tardifs_taux_ouverture", parametres = list(periode, maille, queue, tete_sans_unite))` | toujours (`.v_postes()`, `R/plan.R:430-433`) |
| `postes$<g>$tardifs$cout_moyen` | § 4.5 | toujours |
| `taux$<g>$tardifs$comptes_sociaux` | § 4.5 | toujours |
| `frais$<g>$tardifs$comptes_sociaux` | `taux_chargement_gestion`, `taux_chargement_psap` | toujours |
| `liens` (`ouverture_rente`) | inchangé (M1127) | déjà exigé dès qu'une rente est au périmètre |
| `perimetre$segmentations` | extension de M849 (spécification de B3b, § D.3) : la maille d'un poste `survenances` de rente compte | — |
| `restitution$triangles` | `aucun` ou `postes` | — |

- `.v_postes_combines()` (`R/plan.R:595`) lit aujourd'hui les chemins du décès en dur : à étendre aux postes de rente (égalité de `ecart_age_conjoint` et `loi_age_enfant`, QB4b-5).
- `solvabilite_2` refusé (G3), comme P5 et P6.
- **Valeurs des plans de référence** (QB4c-8) : `an`, `ensemble`, queue (1, 0, 0), `retirer`, K = 3, e = 0, `taux_tarif`, frais égaux à ceux de `rentes_a_constituer` (0,03 et 0,01, `tests/b4_bases.R:255-257`) ; τ inchangés (0,6 et 1,2, M1140).

### 5.3 Orchestration

- Séquence et combinaison de B3b (§ D.5) inchangées : `composante_triangle()` lit la garantie liée et la restriction par la méthode ; l'unité `survenances`, le zéro exact, le statut d'une unité (plancher `approximation_numerique`), l'écart-type par unité (§ D.6), l'agrégation non restituée (Q14), `nombre_dossiers` = 0 (Q16).
- Frontière avec P6 (spécification de B4b, § 4.2) : un décès visible à A relève de P6 (S1 à S3) ; P7 ne compte que les décès non visibles. Recouvrement résiduel : un sinistre visible à A dont le dossier `deces` s'ouvre après A est compté par P6 (S3) et, par la cadence, par le Chain Ladder de P7 (axe `max3`, la date d'ouverture du dossier entre dans le développement) : double compte prudent, limite déclarée (§ 8). Mesure : S3 vaut 0 dans R1 et R2 (spécification de B4b, § 1.3) ; aucun effet sur les références.

### 5.4 Contrats sans garantie décès (QB4c-2)

**Constat mesuré (M2).** R3 (`construite-rentes-01`) porte des garanties de rente sans garantie `deces` souscrite (CT1 : GS2, GS3 ; CT2 : GS4) : aucun dossier `deces`, triangle reconstitué vide, N̂ = 0, poste calculé à 0. Or des décès y ouvrent des rentes : 7 et 2 sinistres à dossier de rente (6 et 2 survenus depuis 2016), aucun avec dossier `deces`. P7 suppose que les décès qui ouvrent la rente sont comptés par le triangle des décès (lien `ouverture_rente`, recensement § 8.6) ; sans garantie décès, ses tardifs ne sont pas estimés : **0 non prudent**. Dans `-08`, les 12 et 8 sinistres à dossier de rente survenus depuis 2016 ont tous un dossier `deces` (*mesuré*).

**Recommandé (a)** : condition d'usage déclarée, poste calculé sur la population disponible, **signalement** par une ligne d'indicateur `rentes_sans_garantie_deces` (nombre de dossiers de rente de la garantie, survenus dans la fenêtre du triangle, dont le sinistre n'a aucun dossier `deces`, `depassement = TRUE` si > 0), limite déclarée (§ 8). R3 : poste 0, indicateur de l'ordre de 8 dossiers (6 et 2 survenus depuis 2016 ; à remesurer par `coder` sur la fenêtre exacte).
**(b)** arrêt du poste dès que l'indicateur est non nul : honnête, mais il arrête la provision totale des deux garanties de R3 (perte de deux références visées) pour une condition que l'actuaire peut lire.
**(c)** population étendue aux sinistres sans dossier `deces` : seconde population du triangle, contraire à « une méthode, une implémentation » ; c'est le témoin `chain_ladder_dossiers_rentes` du recensement, hors périmètre.

### 5.5 Champ `survenances` (QB4c-5)

**Constat mesuré.** Le champ `survenances` a des colonnes fixes (`COLONNES_SURVENANCES`, `R/calculer_provisions.R:76-86`), et sa représentation écrit chaque colonne, même à zéro ligne : 41 lignes `survenances/…` dans le `resultat.txt` de V1 et dans celui de R3 (*vérifié*, `grep -c`). Toute colonne nouvelle change donc la représentation **des quinze couples**, dont les dix du décès, sans changer aucune provision. Le plan 0a (P1, rang 5 : « dix couples du décès `identical()` ») ne l'a pas vu.

**Recommandé (a)** : sept colonnes nouvelles, `NA` pour le poste du décès : `nombre_deces`, `nombre_taux_ouverture`, `cout_moyen_valeur_futurs`, `cout_moyen_valeur_echus`, `cout_moyen_rentes_fenetre`, `cout_moyen_cv_valeurs_fenetre`, `cout_moyen_valeur_max_fenetre` (et `cout_moyen_dossiers_sans_rente_fenetre`, huitième, si QB4c-2 (a) le garde au niveau de l'unité) ; colonnes réemployées à sens égal : `cout_moyen_valeur`, `_date_deces_conventionnelle`, `_dossiers_fenetre`, `_variance_processus`, `_variance_estimation`, `_motif_variance`, `_statut_resultat`, `_hypotheses_defaut`, `_exclus_engagement_fenetre`. Effet : régénération **de structure** des dix couples du décès au rang 5 (même régénération sur la CI que R1 à R5), provisions, dossiers et fiches identiques hors représentation de `survenances` : visa d'`actuary` (aucune provision ni verdict). Facteurs restitués, identités testables (ADR 0013, points 4 et 15).
**(b)** aucune colonne nouvelle : `nombre_valeur` = N̂τ sans N̂ ni τ séparés (τ = `nombre_valeur` / (`nombre_ultime` − `nombre_diagonale`), à recalculer par le lecteur), valeurs futures et échues confondues, n_u dans `dossiers_fenetre` (sens changé) : dix couples `identical()`, mais facteurs non restitués et sens de colonne détourné.

### 5.6 Restitution des triangles

Clé du § 2. Dans les plans de référence : *recommandé*, `restitution$triangles = "postes"` pour **R1 et R2** (triangle restreint restitué sous `rente_conjoint/…` et `rente_education/…`, couverture de #266 dans les références, sans régénération de plus : R1 et R2 changent de toute façon au rang 5) ; `aucun` pour R3 à R5 (triangles vides ou à N̂ nul, aucune lecture utile).

### 5.7 Tableau prévisionnel (rang 5 ; comptes sociaux ; ordre de grandeur, QB4c-8)

**Méthode.** Nombre : *mesuré* (M2, N̂ restreint par les fonctions du package sur la population restreinte, × τ des plans de référence). Coût : **ordre de grandeur, non la valeur spécifiée** (M3) : moyenne, sur les rentes de la fenêtre, de leur valeur des termes futurs à A rendue par P5 (ou P6 pour une rente `non_ouvert`), plus les arrérages courus de cinq mois (août à décembre, début le mois qui suit t = 1er juillet) au montant moyen à l'ouverture, × 1,01. Elle ignore la transposition (âges plus jeunes de l'écart s_r → t_u, montants reconstitués) : écart attendu de l'ordre de 10 % sur le coût (jugement, non mesuré). Les valeurs exactes sont mesurées au rang 5 et soumises au visa du mainteneur.

| Couple | Garantie | Total avant (M1) | N̂ restreint | τ | Rentes tardives | Coût (ordre de grandeur) | Poste (ordre de grandeur) | Variation relative |
|---|---|---|---|---|---|---|---|---|
| R1 | `rente_conjoint` | 9 944 659,66079809 | 0,380952380952 | 0,6 | 0,228571428571 | ≈ 375 600 | ≈ +86 000 | ≈ +0,9 % |
| R1 | `rente_education` | 618 324,22325332 | 0,380952380952 | 1,2 | 0,457142857143 | ≈ 69 400 | ≈ +32 000 | ≈ +5,1 % |
| R2 | `rente_conjoint` | 9 119 317,38286262 | 0,625 | 0,6 | 0,375 | ≈ 299 200 | ≈ +112 000 | ≈ +1,2 % |
| R2 | `rente_education` | 491 503,51209230 | 0,625 | 1,2 | 0,75 | ≈ 86 000 | ≈ +65 000 | ≈ +13 % |
| R3 | les deux | 1 315 360,90775245 ; 870 293,27847860 | 0 (aucun dossier `deces`) | — | 0 | non demandé | **0, `exact`** | 0 (limite § 5.4) |
| R4 | les deux | 1 682 542,99266227 ; 759 836,83096957 | 0 | — | 0 | non demandé | **0, `exact`** | 0 |
| R5 | les deux | 1 682 542,99266227 ; 1 175 071,94442845 | 0 | — | 0 | non demandé | **0, `exact`** | 0 |
| dix couples du décès | `deces` | inchangés | — | — | — | — | — | 0 ; représentation de `survenances` changée sous QB4c-5 (a) |

- R4 et R5 : triangle des décès de 6 et 10 unités, dont 5 et 9 sur la dernière diagonale, et une seule survenance antérieure (2019) ; f₀ = 1, N̂ = 0 sur toutes les survenances ; motifs 3, 8, 9, 10 seulement, aucun arrêt (*mesuré*, M2).
- Les quatre totaux de R1 et R2 augmentent ; leur statut de total devient `approximation_numerique` au mieux, `jugement_expert` en fait (τ, § 3.3).
- *Hypothèse* : aucun arrêt par le bilan. Aucun refus de portée table ou colonne dans la vue de R1 ni de R2 (M3, 0 ligne) ; R3 à R5 non mesurés sur les lectures du coût (non lues : N̂ = 0), triangle reconstitué sans motif (M2).
- Écart-type : pour `rente_education`, non déterminé (§ 3.5) ; pour `rente_conjoint`, déterminé si P et E de la survenance le sont.

### 5.8 Critères (T-s)

1. Deux lignes de catalogue au format courant ; lectures par composante ; `.v_postes_combines()` étendue.
2. Poste restitué par unité `survenances` ; identités du § D.10 de la spécification de B3b et des § 3.3 et § 4.5.
3. Couverture (ADR 0011, point 15) : `nombre:deces_tardifs_taux_ouverture` et `cout_moyen:vap_moyenne_ouverture` portés par R1 et R2 (montant non nul attendu) ; aucun couple nouveau requis.
4. Tableau avant / après de chaque provision totale modifiée de R1 à R5, une ligne par grandeur, chacune expliquée ; visa du mainteneur ; sous QB4c-5 (a), tableau de structure des dix couples (visa d'`actuary`).
5. Références régénérées par la CI (enfant direct), plateforme au message.

## 6. Données (Q-202 (a) ; QB4c-7)

**Constat.** Les couples de référence ne suffisent pas aux tests par appel direct : R3 à R5 rendent N̂ = 0 (coût jamais appelé) ; R1 et R2 sont des jeux simulés dont la VAP demande le second chemin complet. Un couple nouveau n'est pas requis pour la couverture (§ 5.8, point 3).

**Recommandé (a)** : une base construite **de test**, `construite-rentes-04`, dans `tests/` (fonction de `tests/b4_bases.R`), **sans couple de référence** : contrat collectif CT1 portant `deces`, `rente_conjoint` (viagère, `marie_pacs`) et `rente_education` (paliers) ; contrat CT2 portant `deces` seul (unités à exclure par la restriction : mutant) ; contrat CT3 portant les rentes sans `deces` (indicateur du § 5.4) ; historique 2016-2025, annuel, une dizaine de décès à développements 0 et 1 pour un f₀ > 1 et N̂ ≠ 0 sur 2025 ; deux à trois rentes de fenêtre par garantie (dont une `non_ouvert`) ; une version de rente de visibilité non déterminée sur une variante (verdict inconnu) ; un plan qui réunit `deces`, `rente_conjoint` et `rente_education` sous `restitution$triangles = "postes"` (critère #266). Valeurs en dur par deux chemins. Simulateur et jeux inchangés ; #295 hors périmètre.
**(b)** (a) plus un couple R6 sur cette base : une référence de plus, régénérée et visée, pour un contenu déjà couvert par les tests.
**(c)** jeu simulé nouveau : écarté (#295, coût, aucun besoin mesuré).

Recoupement contre la loi vraie de `-08` (tardifs vrais des contrats à rente) : possible hors CI, non requis ; non mesuré.

## 7. Textes

Aucune lecture amont de `regulatory` n'est requise (Q-202 (a) confirmée). Rattachement fixé par le recensement : PSAP vie, sous-compte des tardifs du compte 32 (ANC 333-4, existence du compte ; aucun texte de calcul) ; analogies ANC 143-10 et 143-11 comme pour P4 (recensement, § 3.4 bis (ix), établi par `regulatory` le 7 novembre 2026) ; bases alignées sur P6 (spécification de B4b, § 7, erratum 1.0.8 : aucun texte ne fixe de règle de taux pour la PSAP vie). Aucun texte nouveau n'est cité. `regulatory` en aval : contrôle de conformité des renvois de P7 dans la documentation.

## 8. Limites déclarées

- Rentes souscrites sans garantie décès : tardifs non estimés (0 non prudent), signalés (§ 5.4).
- Recouvrement P6 (S3) / P7 pour un sinistre visible dont le dossier `deces` s'ouvre après A : double compte prudent (§ 5.3) ; 0 sur les références.
- Aléa viager absent de la part de processus du coût (§ 4.3) ; variance du nombre de rentes d'éducation non définie (§ 3.5).
- τ déclaré sans diagnostic (spécification de B4b, § 8) ; incertitude de τ non mesurée.
- Dossiers sans rente (S2a) et sinistres S3 hors de la moyenne de la fenêtre (§ 4.2).
- Revalorisations entre t_u et A non reconstituées ; situation de l'enfant transposé prise telle quelle (§ 4.7).
- Survenances antérieures à la fenêtre du triangle : aucun tardif (limite de P4, recensement § 3.4 bis (vi)).
- Écart-type agrégé du poste non restitué (Q14 de B3b) ; covariance entre `rente_conjoint` et `rente_education` (même N̂) non restituée.

## 9. Écarts à annoter (par `architect`, rang 0 et fin de branche)

- **ADR 0013** : point 17 (règle d'ordre et de nombre ; règle d'unicité par garantie et grandeur) ; point 27 et **ADR 0010**, point 6 (clé = garantie du poste lecteur ; objet inchangé) ; point 15 (colonnes nouvelles de `survenances`, sous QB4c-5 (a)) ; point 25 (colonne de `METHODES_TRIANGLE`).
- **ADR 0014**, point 31, ligne B4c : adaptateur réel (transposition sur le chemin de `vap_rente_reconstituee`), noyau inchangé.
- **ADR 0011**, point 22 ou annotation : régénération de structure des dix couples du décès sous QB4c-5 (a).
- **`CONTEXT.md`** : « taux d'ouverture » (second lecteur, unité : nombre de rentes) ; « triangle de méthode » (clé du lecteur).
- Plan 0a, P1 (rang 5) : « dix couples du décès `identical()` » à amender sous QB4c-5 (a).

## 10. Questions au mainteneur (visa 0d)

| Question | Options | Recommandée (décision du 08/12/2026 : option recommandée) |
|---|---|---|
| **QB4c-1** — lecture de « restreints aux contrats qui ont souscrit la rente » | (a) triangle des décès restreint aux unités dont la version de rente est en vigueur à la survenance, même (contrat, collège) que le dossier décès ; (b) triangle entier × part des décès déclarés couverts ; (c) triangle entier × part de l'effectif couvert (affiliations, #148) | **(a)** : population de P4 par argument, prédicat existant, sans #148 ; mesure § 3.2 |
| **QB4c-2** — rentes sans garantie décès (R3) | (a) poste calculé, indicateur `rentes_sans_garantie_deces`, limite ; (b) arrêt du poste ; (c) population étendue (seconde population) | **(a)** |
| **QB4c-3** — définition du coût | (a) transposition à t_u sur le chemin de `vap_rente_reconstituee`, montant reconstitué, moyenne par rente ; (b) montant observé à l'ouverture ; (c) VAP à l'ouverture capitalisée | **(a)** |
| **QB4c-4** — parts de variance | (a) nombre : τ²P + N̂τ(1−τ) (conjoint), `NA` motivé (éducation) ; coût : dispersion de la fenêtre, aléa viager exclu (limite, issue I-1, #332) ; (b) (a) avec, pour l'éducation, Var(B) = τ (Poisson) déclaré au plan ; (c) aucune part restituée | **(a)** |
| **QB4c-5** — colonnes de `survenances` | (a) colonnes nouvelles, régénération de structure des dix couples (visa `actuary`) ; (b) réemploi sans colonne nouvelle | **(a)** |
| **QB4c-6** — restriction dans l'objet triangle | (a) aucun champ (clé, unités, fiche) ; (b) champ toujours présent (régénération des dix couples) | **(a)** |
| **QB4c-7** — données de test (Q-202) | (a) base de test `construite-rentes-04` sans couple, R1 et R2 en `restitution$triangles = "postes"` ; (b) (a) + couple R6 ; (c) jeu simulé | **(a)** |
| **QB4c-8** — tableau prévisionnel et valeurs des plans de référence | validation du § 5.7 comme annonce (ordre de grandeur) et des valeurs du § 5.2 ; valeurs exactes visées au rang 5 | validation |

**Issue I-1** (créée sur accord du mainteneur le 08/12/2026 : **#332**) — titre : « engagement : aléa viager des rentes (second moment de la valeur actuelle probable) non restitué » ; libellés `enhancement`, `needs-triage` ; corps :

> *Rédigé par l'agent actuary (IA).*
>
> **Constat.** Le noyau `vap_rente()` (`R/engagement.R:691`) rend l'espérance de la valeur actualisée des arrérages, non sa variance à caractéristiques données (aléa viager). La spécification de B4 (§ B.17) renvoyait cet aléa à B4c ; la spécification de B4c (§ 4.3) ne l'inclut pas dans la part de processus du coût des tardifs des rentes, qui est donc sous-estimée. **À faire.** Spécifier le second moment (variance de la valeur actualisée sous le modèle multi-états, chaîne de Markov des états payeurs) comme sortie facultative du noyau (ADR 0014, point 31 à amender), puis l'employer en P5 (restitution de l'aléa de processus) et en P7. **Effet.** Aucun montant ; écarts-types de P7 augmentés. **Circuit** : 1, avec B7 ou B5 (invalidité, même noyau).

## 11. Mesures (commandes et sorties)

Environnement : `git archive HEAD | tar -x -C <src>` à `04f31c9`, `R CMD INSTALL --no-test-load -l <lib> <src>`, R 4.3.3 ; scripts sous le répertoire de la consultation, qui sourcent `tests/harnais.R`, `tests/jeux_v1.R`, `tests/b4_bases.R`, `tests/references.R` et emploient `entrees_couple()` et `calculer_couple()`. Les scripts sont hors dépôt.

- **M1** (`m5_tot.R`, `totaux_resultat()`) : R1 `rente_conjoint` 9944659.66079808585, `rente_education` 618324.22325331729 ; R2 9119317.3828626201, 491503.5120922986 ; R3 1315360.90775244823, 870293.27847859915 ; R4 1682542.99266227242, 759836.83096956566 ; R5 1682542.9926622724, 1175071.9444284483 ; tous `calcule`. Dossiers par code de la base entière (`m1_totaux.R`, toutes dates, avant la vue) : `-08`, `deces` 30, `rente_conjoint` 57, `rente_education` 37 (et 183 `incapacite`, 3 `invalidite`) ; R3 : 7 et 2 dossiers de rente, aucun `deces` ; R4 : 6 `deces`, 3 et 2 ; R5 : 10, 3 et 6.
- **M2** (`m2_triangle.R` : `vue_a_date()`, `reconstituer_triangles(vue, "deces", "nombres", "an", "ensemble")`, restriction appliquée aux `unites` de l'objet puis cumulés reconstruits par `.cellules_triangle()`, `chain_ladder(diagnostiquer_triangle(t), list(1, 0, 0), "retirer")`) :
  - R1 : clé `deces/ensemble/ensemble/nombres`, 30 unités, diagonale `0 1 1 4 3 5 3 3 5 5` ; N̂ entier 0.434782608696 (2025) ; restreint (`rente_conjoint` et `rente_education`) 27 unités, 0.380952380952 (2025) ; sinistres à dossier de rente 57 et 37, dont 12 et 8 avec dossier `deces`, survenus depuis 2016 : 12 et 8, tous avec dossier `deces` ;
  - R2 : 25 unités, N̂ 0.555555555556 (2024) ; restreint 23 unités, 0.625000000000 ;
  - R3 : 0 unité, N̂ 0 ; 7 et 2 sinistres à dossier de rente, aucun avec dossier `deces` (6 et 2 depuis 2016) ;
  - R4 : 6 unités, diagonale `0 0 0 1 0 0 0 0 0 5`, N̂ 0 ; motifs `somme_colonne_nulle, variance_non_definie, extrapolation_impossible, ecart_type_non_determine` ; R5 : 10 unités, diagonale `… 1 … 9`, N̂ 0, mêmes motifs ; restriction sans effet (toutes les unités couvertes) ; aucun motif de reconstitution sur les cinq bases.
- **M3** (`m3_cout.R`, R1 et R2 recalculés avec `echeanciers = "tous"`, valeurs par dossier de `rentes_en_service` et `arrerages_echus`, réparties par rente du dossier) : R1 : τ 0.6 et 1.2, frais psap 0.01, taux `taux_tarif` ; `rente_conjoint` 5 dossiers, 5 rentes (survenances 2023-02-12, 2023-11-03, 2024-06-08, 2025-02-28, 2025-09-09), moyenne des termes futurs à A 372139.63, montant moyen à l'ouverture 8120 ; `rente_education` 4 dossiers, 7 rentes, 66906.18, montant 5957.86, statuts P5 `exact, jugement_expert` ; R2 : 3 rentes, 296434.43, montant 6480 ; éducation 4 rentes (RR0016 à RR0018 `non_ouvert`, en P6 : 244568.68290781567 pour les trois, M1 de B4b), moyenne P5 22452.09 ; refus de portée table ou colonne : 0 (R1 et R2).
- **M4** (`m4_collision.R`) : deux éléments `lus` (triangle entier de R1, triangle privé de trois unités), même clé : `.triangles_restitues(lus, "postes")` → « erreur interne de provie : restitution des triangles : deces/ensemble/ensemble/nombres lu deux fois (postes ou référentiels) avec des objets différents » ; clé du second renommée `rente_conjoint/…` : deux triangles restitués, sans erreur.
- **Comptage de la représentation** : `grep -c "survenances" tests/reference/construite-rentes-01/recommandees/2025-12-31/resultat.txt` → 41 ; `grep -c "survenances/" tests/reference/v1-modeste-06/recommandees/2025-12-31/resultat.txt` → 41.
- **Non mesuré** : valeur exacte du coût sous la transposition (§ 5.7, ordre de grandeur) ; arrêt par le bilan sur les lectures du coût pour R3 à R5 ; indicateur exact du § 5.4 sur R3 ; temps de calcul.

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 08/12/2026 | Projet de la consultation 0b (`actuary-approfondi`), non visé. |
| `1.0.0` | 08/12/2026 | Visa 0d du mainteneur (option recommandée à QB4c-1 à QB4c-8) ; I-1 créée (#332) ; versée au rang 0 par la session. |
