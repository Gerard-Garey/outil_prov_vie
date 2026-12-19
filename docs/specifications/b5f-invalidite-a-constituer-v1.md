# Spécification de la branche B5f — rentes d'invalidité à constituer, aléa viager et naissance non lue (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 19 décembre 2026, à l'étape 0b de la branche B5f `claude/invalidite-a-constituer` (PR #402, tête `14b2543`). Périmètre M1278 et M1323 : #392, #332, #381, #385, #370. Plan 0a décidé : M1328 à M1332. Lectures 0r versées en `14b2543`. Mesures : R 4.3.3 ; `provie` installé par `R CMD INSTALL --no-docs --no-multiarch` depuis `git archive 14b2543`, dans une bibliothèque hors dépôt ; appels directs aux fonctions du package ; scripts hors dépôt (§ 10).*
>
> *Statut : **`0.1.3`, visée (0d)** (`0.1.2` : erratum du § 3.1, QB5f-12 (a) ; `0.1.3` : erratum du § 2.2, QB5f-13 (a)). La lettre de la version `0.1.0` (`524e97b`) a été **visée par le mainteneur le 19/12/2026** (visa 0d, **M1333 à M1347**) : QB5f-0 (lettre) et **l'option (a) de QB5f-1 à QB5f-11**, y compris les deux écarts au plan 0a (**M1345** : #381 restreinte aux indemnités journalières ; **M1346** : sinistre en invalidité sans dossier de la garantie hors population) ; les noms (valeur de liste fermée, argument, colonne, code d'indicateur, base, couple, plan) sont **la lettre**. La version `0.1.1` (seconde passe de 0b, `actuary-approfondi`, 19/12/2026, tête `524e97b`) porte les marques du visa (§ 8), les numéros des issues créées (I-1 : **#404** ; I-2 : **#405** ; § 11 et renvois) et les **valeurs en dur des termes futurs des cas F2 à F8** (§ 5.3, § 5.6 ; mesures M8 à M10, § 10), sans réécrire le texte visé : ajouts marqués « *Annotation `0.1.1`* » ou « *Visa 0d* ». L'écart à la lettre visée relevé par la seconde passe est posé en question (§ 8 bis, QB5f-12), non appliqué. Historique en fin de document.*
>
> *Renvois : feuille de route, § 1.36 (fiche, plan 0a, P0 à P5) et § 4.12 (M1322 à M1332) ; lectures 0r (`docs/recherche/2026-12-19-lectures-regulatory-b5f-0r.md`, R-1 et R-2) ; ADR 0014 (points 4, 5, 18, 19, 23, 25, 27, 31, 32 ; annotation du 10 décembre 2026, second moment, M1179) ; spécification de B4b (§ 4) ; spécification de B5b (§ 3.2, § 5.2 à § 5.6, § 5.10 bis, § 8) ; spécification de B5e (§ 5.4 à § 5.13) ; issues #392, #332, #381 (lues par `gh api`, aucun commentaire). Ce document ne réécrit aucun de ces textes.*
>
> *Résultats modifiés : aucun (document). Prévu : aucun changement aux rangs 1, 2a et 3a. Au rang 2b, les parts de variance de processus des tardifs des rentes changent sur R1 et R2, et aucun montant ne bouge (validation d'`actuary`). Au rang 3b, la provision totale `invalidite` de I5 change, celle de I7 est nouvelle, et I4 reçoit une cellule nouvelle à 0 avec un total inchangé (visa du mainteneur). Le tableau prévisionnel est au § 5.6.*
>
> **Aucune valeur des articles 600-2 à 600-4 n'est citée ni employée (M1181).** Les seuls chiffres de loi viennent de lois fictives des tests (`tests/b5b_lois.R`).

## 0. Objet, sources, mesures

**Objet**, dans l'ordre des rangs (M1328) :
- rang 1, **#381** : naissance manquante d'une unité dont aucune survie n'est lue. Options (a) et (b), avec une recommandation (§ 2).
- rangs 2a à 2c, **#332** (M1331) : second moment du noyau, sous la forme de M1179, et son lecteur P7. Le reste est renvoyé à une issue proposée (§ 3).
- rangs 3a à 3c, **#392** (M1330, M1332) : poste `invalidite,rentes_a_constituer`, seule écriture du montant reconstitué, base `construite-invalidite-02` et couple I7 (§ 4 et § 5).
- point (iii) du plan : la propre garantie du dossier au poste `invalidite_en_attente` (§ 4.15).

**Hors périmètre** : la restitution du second moment hors de P7 (issue I-1, **#404**, § 11) ; l'alignement de l'entrée à 61 ans (#393, lot B5br, M1330) ; la part de la sécurité sociale par catégorie (#400) et les contrats individuels (#397), au lot B5er, ces deux limites étant héritées et déclarées ici ; la meilleure estimation (B7) ; les points #385, #395 et #370 (rang 4 et passage de `docwriter`, aucune question de fond) ; tout jeu simulé nouveau (M1332).

| N° | Script (hors dépôt) | Objet |
|---|---|---|
| M1 | `m1_pop08.R` | `v1-modeste-08` aux deux arrêtés : passages en invalidité visibles, sorties, dossiers et rentes `invalidite`, saisie de l'ouverture |
| M2 | `m2_couples.R` | 21 couples : garanties du plan, assurés d'un sinistre `arret_travail`, naissances manquantes |
| M3 | `m3_p7.R` | R1 et R2 : échéanciers du noyau capturés dans la composante `cout_moyen` des tardifs (`trace()` de `vap_rente`), second moment approché par terme, effet sur les parts de variance |
| M4 | `m4_mix.R` | R1, `rente_education` : poids π(a) du mélange D03a (`trace()` de `.ponderer_lignes`), variance de mélange |
| M5 | `m5_n11_indep.R` | **chemin indépendant**, R base sans `provie` : DN11 sous la règle proposée, second moment jour par jour, contrôle par énumération des temps de sortie |
| M6 | `m6_n11_noyau.R` | même rente par `vap_rente()` (recoupement) ; entrée à 61 ans ; naissance manquante |
| M7 | `m7_i45.R` | I4 et I5 : provisions, statuts, indicateurs à la tête |
| M8 | `m8_f_indep.R` | *Annotation `0.1.1`* : **chemin indépendant** (M5 étendu), R base sans `provie` : cas F1 à F8 de `construite-invalidite-02`, termes futurs et échus ; formule de la loi fictive contrôlée contre les littéraux de `tests/b5b_lois.R` |
| M9 | `m9_f_noyau.R` | *Annotation `0.1.1`* : mêmes rentes par `vap_rente()` (recoupement), statut et `hors_axes_lu` du noyau |
| M10 | `m10_n1_i5.R` | *Annotation `0.1.1`* : I5, dossier DN1 (copie F9) par `calculer_couple()` ; somme prévue de la provision totale de I7 |

## 1. Lecture et conventions

- **Statuts** (E2.25) : exact, asymptotique, approximation numérique, constat de simulation, jugement d'expert. *Vérifié* : mesuré (§ 10) ou lu dans le code ou un texte cité. *Hypothèse* : non mesuré, à constater au rang indiqué. *À établir* : point ouvert.
- Dates en fin de journée (`instant_date = fin_journee`). Pour l'assuré bénéficiaire, présence au prorata des jours (`prorata_presence`, constante de 365 jours, M1197).
- **Notation du second moment.** Une rente a des unités de présence u : jours sous `prorata_presence`, mois sous `presence_debut_mois`. Chaque unité a un instant de survie t_u et appartient à une ligne (terme × tranche) du noyau. On note b_u = (1 + g) × v_k × m_u, où m_u est le montant revalorisé de l'unité, v_k le facteur d'actualisation du terme k de u et g le taux de chargement de gestion. On note S_u = P(T > t_u | présence à l'origine). V est la somme des b_u 1{T > t_u} sur les unités des termes futurs.

## 2. Rang 1 — #381 : naissance manquante d'une unité sans survie lue

### 2.1 Constat (*vérifié*)

- Le contrôle nommé par l'issue (`.controler_tranches()`) n'existe pas (P0.2). La naissance est exigée à **trois** endroits du noyau :
  - `.controler_entrees_rente()` : `date_naissance` est absente de `admis_na` (`R/engagement.R:454`, `:460`), et la comparaison `date_naissance > origine_survie` n'est pas protégée contre NA (`:465`) ;
  - `.horloge_rente()`, appelée sans condition (`:665`) : génération, âge à l'entrée, contrôle `e < nai` (`:599-618`) ;
  - `k0 <- h$index(o)` (`:666`), calculé **avant** le test `sans_loi` (`:671-675`).
- *Mesuré* (M6) : une tranche à naissance manquante dont tous les jours dus sont antérieurs à l'arrêté rend l'erreur interne « `tranches$date_naissance` manquant ».
- Lecteurs concernés :
  - le poste des indemnités journalières en S3 et S4 arrête l'unité hors D03a `regle` (`R/engagement.R:4491-4495`), sans lire l'âge en S3 et S4 (`:4614-4617` : fin par l'extinction ou la sortie seule) ;
  - les rentes d'invalidité dont le sinistre est sorti de l'état payeur **lisent** la naissance pour la fin par `age_fin_service`, même quand la sortie est connue (`:3270-3274`). Pour elles, la valeur dépend de la naissance dès que l'âge de fin de service précède la sortie enregistrée. Le constat de #381 (« aucune fin par l'âge ») ne vaut donc que pour les indemnités journalières.

### 2.2 Options (pour 0d, QB5f-1)

- **(a) recommandée, sous une forme restreinte** :
  - **Noyau** : `date_naissance` est admise NA **seulement pour une rente dont aucune survie n'est lue** (condition `sans_loi` du noyau : fin de la dernière tranche connue et aucune unité due d'instant postérieur à l'origine). `sans_loi` est évalué avant `.horloge_rente()`, ~~qui n'est construite que hors de ce cas~~ *(erratum `0.1.3`, QB5f-13 (a), visa du mainteneur du 19/12/2026)* : l'horloge (et `k0`) est construite **dès que la naissance est renseignée ou qu'une survie est lue** ; elle n'est omise que si la naissance manque **et** que `sans_loi` est vrai, cas où les contrôles qui ne lisent pas la naissance (lois d'horloges différentes ; date d'entrée manquante, non constante ou postérieure à l'origine sous une loi de maintien) sont gardés. Motif : le critère 2 du § 2.4 (noyau `identical()` sur toute entrée à naissance renseignée, erreurs internes comprises ; mesure d'`actuary` du 19/12/2026, trois entrées incohérentes qui levaient une erreur interne passaient sous la lecture littérale). Une naissance NA sur une rente dont une survie est lue est une **erreur interne** (garde du risque r4). La comparaison à l'origine est rendue sûre à NA (`%in% TRUE`). Le contrat du point 4 de l'ADR 0014 est relâché, sans rien ajouter à la sortie.
  - **Adaptateur des indemnités journalières** : en S3 et S4, une naissance manquante n'arrête plus l'unité et n'est plus imputée. Statut `exact`, sans code D03a, et `age_entree_d03a` n'est pas exigé pour elle. Sous X (ligne de l'assuré exclue), l'unité reste hors de la population : le traitement déclaré prime.
  - **Adaptateur des rentes** : **inchangé**. Il lit la naissance pour la fin par l'âge. Valoriser sans elle demanderait une hypothèse (« le service s'arrête à la sortie enregistrée »), qui ne ferait pas une valeur exacte. Option écartée sous le nom (a2) : renoncer à la fin par l'âge et rendre un statut `exact`.
  - Motif : la valeur en S3 et S4 est une fonction de faits qui ne comprennent pas la naissance (*résultat exact*). La classer `jugement_expert` sous D03a, ou arrêter le poste hors D03a, confond deux des cinq statuts. C'est aussi arrêter un poste pour une donnée que le calcul ne lit pas (principe de QB5e-9 (a)).
- **(b)** : garder l'état actuel, limite déclarée (spécification de B5b, § 3.2, complément de l'erratum 0.1.3). Aucun code. Le remède reste dans le plan : déclarer D03a `regle` avec `age_entree_d03a` donne une valeur identique, au statut `jugement_expert`.
- Coût de (a) : un amendement du contrat partagé (annotation de rang 0 de l'ADR 0014, P2.5) et trois changements locaux du noyau. Une même unité S3 reste lue par le poste `invalidite_en_attente`, qui lit la naissance pour ses rentes fictives futures : sous D03a `regle` sans `age_entree_d03a`, le refus R1 de ce poste demeure. C'est cohérent, puisque ce poste en a besoin.

### 2.3 Effet sur les 21 couples (*mesuré* pour la population, M2)

| Couples | Garantie de l'arrêt de travail au plan | Assurés d'un sinistre `arret_travail` sans naissance |
|---|---|---|
| J3, J4 | non | 1 (aucun lecteur) |
| I1 à I4, I6 | oui | 0 |
| I5 | oui | 1 (AN6, cas N6 : rente **en service** à termes futurs, chemin des rentes, inchangé sous (a)) |
| les quatorze autres | non | 0 |

Conclusion : sous (a) comme sous (b), **aucun couple ne change**. L'invariance des sorties est une *hypothèse* à constater au rang 1 : 21 couples `identical()` hors empreinte du code.

**Attentes de tests changées sous (a)**, dans les variantes en mémoire et non dans les références : `tests/unitaires/base_construite_arret.R:838-847`, où DI1 est en S3, sa naissance manquante, sous H. Avant : `jugement_expert`, code D03a, 700, et sans `age_entree_d03a` refus `plan_incomplet` (AS1). Après : `exact`, sans code, 700, et sans `age_entree_d03a` l'unité est calculée, sans refus. Toute autre attente touchée est listée par `coder-approfondi`, avec sa ligne et son motif.

### 2.4 Critères (rang 1, sous (a))

1. Un cas par branche : rente sans survie lue à naissance NA, valorisée, `exact` ; rente avec une survie lue à naissance NA, erreur interne du noyau ; unité IJ en S4 à naissance NA, hors D03a, valorisée `exact` ; unité IJ en S1 à naissance NA, toujours arrêtée ou imputée.
2. Noyau `identical()` sur toute entrée à naissance renseignée (58 sorties des tests de B4 et ceux de B5, comme à l'annotation du 10 décembre 2026).
3. 21 couples `identical()` hors empreinte du code ; batteries aux décomptes de 0c ; treize contrôles au statut 0.

## 3. Rangs 2a à 2c — #332 : second moment du noyau et part de processus de P7

### 3.1 Forme (M1179 ; ADR 0014, annotation du 10 décembre 2026) et ce qu'elle impose

- **Interface** : un argument logique `second_moment` de `vap_rente()` (nom proposé). Sans la demande, la sortie est `identical()` à celle d'aujourd'hui. Avec la demande, l'élément `rentes` reçoit une colonne de plus après `valeur_echus`, `moment2_futurs` (nom proposé) : E[V²] de la valeur actualisée des flux **futurs**, frais de gestion compris, sous les mêmes lois, conventions et règle de présence que l'espérance. Les lignes échues n'y entrent pas. Une rente arrêtée a NA.
- **Calcul exact**, au grain de l'unité de présence et non du terme :

  E[V²] = Σ_u b_u S_u (b_u + 2 Σ_{u' avant u} b_u')

  Les unités sont rangées par instant de survie. L'ordre entre ex aequo est indifférent, puisque S est égal pour eux.
  - Sous `presence_debut_mois` à terme mensuel, c'est la formule de M1179. À terme trimestriel ou plus long, la sommation porte sur les mois.
  - Sous `prorata_presence`, elle porte jour par jour (M1179 : « la même espérance de g(T)² se prend jour par jour »).
- **Cohérence avec l'espérance** (*vérifié* par lecture). Dans une ligne du noyau (terme × tranche), le montant des unités est constant. Les périodes sont calées sur l'année civile (`R/engagement.R:766-769`), le palier de revalorisation du 1er janvier ouvre donc toujours une période, et un changement de montant ouvre une tranche. Par suite, « flux × moyenne des survies » vaut Σ_u b_u S_u exactement, et E[V²] − E[V]² est la variance du même V.
- **Service certain** (sans loi) : S_u ≡ 1 et E[V²] = (Σ b_u)².
- *Mesuré* (M5, DN11 au jour près, ~~5 785~~ **5 876** jours futurs (*erratum `0.1.2`*, QB5f-12 (a), 19/12/2026 : 2026-01-01 au 2042-02-01 inclus)) : E[V²] = 23 305 380 589,505100 contre 23 305 380 589,505096 par l'énumération exacte des temps de sortie, soit un écart relatif de 2,2 × 10⁻¹⁶. **Statut : résultat exact** (somme finie, double précision).

### 3.2 Précision numérique (lecteur)

La variance d'une rente se lit comme E[V²] − E[V]², avec E[V] égal à `valeur_futurs`. Pour une rente en service certain, la vraie valeur est 0. La soustraction laisse un bruit d'arrondi, *mesuré* sur un prototype (M3, `rente_education` de R1 et R2) : 2,4 × 10⁻⁷ € pour E[V]² de l'ordre de 10¹⁰, soit 2 × 10⁻¹⁷ relatif.

Règle proposée (QB5f-2), une seule implémentation :
- si |E[V²] − E[V]²| ≤ τ × E[V²], avec **τ = 1e-12**, la variance vaut 0 ;
- en dessous de −τ × E[V²], c'est une erreur interne.

Statut : approximation numérique (jugement d'expert sur τ, 10⁴ fois au-dessus du bruit mesuré). Le maximum du bruit sur R1 à R5 est mesuré par `coder-approfondi` au rang 2b. Il confirme τ, ou bien il fait remonter un point de décision.

### 3.3 Passage de la demande (rang 2a)

- `.rentes_calcul()` reçoit la demande et la transmet au noyau. Elle rend la colonne dans `rentes` par rente, après repli des sous-rentes.
- **Mélange D03a des enfants** (#100) : E[V²] de la rente = Σ_a π(a) E[V_a²]. C'est un mélange fini d'alternatives exclusives (ADR 0014, annotation du 10 décembre 2026). Il est valide parce que les π(a) sont des probabilités : leur somme vaut 1, *mesuré* sur RR0012 de R1 (M4).
- **Garde** : une demande sur des lignes dont le poids n'est pas une loi de probabilité est une erreur interne. Cela vise `ouverture_ponderee`, dont le poids τ est un nombre moyen et non une probabilité, et le poids d'ouverture d'une unité de P6.
- Aucun appelant ne demande au rang 2a.

### 3.4 Lecteur P7 (rang 2b) : règle d'agrégation (QB5f-2)

Pour une unité (segment, survenance) de la composante `cout_moyen` des tardifs des rentes, de fenêtre à n_u rentes de valeurs X_r :

- **variance_processus = s2 + v̄**, où :
  - s2 est la variance empirique des X_r entre rentes (`R/engagement.R:6097`, inchangée) ;
  - v̄ = (1/n_u) Σ_r Var_r(V), avec Var_r = `moment2_futurs` − `valeur_futurs`² (règle du § 3.2). Une rente vide (sans terme) compte 0. Une rente à mélange D03a compte la variance du mélange, dispersion des âges imputés comprise.
- **Fondement** : loi de la variance totale, avec C le coût d'une rente tardive, tirée uniformément dans la fenêtre : Var(C) = E[Var(C|R)] + Var(E[C|R]). La décomposition est un *résultat exact*. s2 et v̄ estiment ses deux termes sur la fenêtre : erreur d'estimation (volume n_u), non restituée pour v̄, comme elle ne l'est pas pour s2.
- **Hypothèses déclarées** : indépendance du temps de sortie de la rente tardive et du tirage, et indépendance entre rentes tardives. La règle produit existante (`R/calculer_provisions.R:1106-1111`, v² P + N s2p) est la variance d'une somme composée à coûts indépendants et identiquement distribués : elle reste la lettre.
- **variance_estimation inchangée** (s2 / n_u). L'erreur d'estimation de la moyenne des X_r ne dépend que de leur dispersion.
- n_u < 2 : NA et motif `variance_rentes_non_definie`, **inchangés**, puisque s2 n'est pas défini.
- Restitution : colonnes **existantes** de `survenances` (`cout_moyen_variance_processus`, `ecart_type_processus`, `ecart_type`). L'objet retourné est inchangé (M1331). v̄ n'est pas restitué à part : limite déclarée.

### 3.5 Couples touchés et tableau prévisionnel du rang 2b (*mesuré* pour la liste ; approximation pour les valeurs)

- **Couples qui portent un coût de rente tardive calculé** (colonne `cout_moyen_rentes_fenetre` non NA dans les références à la tête) : **R1** (survenance 2025) et **R2** (survenance 2024), pour les deux garanties. R3 à R5 n'en ont aucun : `cout_moyen_valeur` est NA sur toutes les lignes. Ils restent `identical()`, comme les seize autres couples.
- **Aucun montant** ne change : `survenances$montant` ne lit pas la variance. **Aucun verdict** non plus : aucun lecteur de `ecart_type` hors de `R/triangle.R` et de `R/calculer_provisions.R` (*vérifié*, `grep`).

| Couple, garantie, survenance | Grandeur | Avant (référence) | Après (prévision) | Écart | Explication |
|---|---|---|---|---|---|
| R1, `rente_conjoint`, 2025 | `cout_moyen_variance_processus` | 38 199 140 948,72 | ≈ 48 875 000 000 | ≈ +27,9 % | v̄ (5 rentes, mortalité) |
| idem | `ecart_type_processus` | 201 704,266 | ≈ 207 665,1 | ≈ +2,96 % | idem |
| idem | `ecart_type` | 211 836,494 | ≈ 217 519,9 | ≈ +2,68 % | idem |
| R1, `rente_education`, 2025 | `cout_moyen_variance_processus` | 1 925 987 465,50 | ≈ 1 941 539 736 | ≈ +0,81 % | variance du mélange D03a de RR0012 (108 865 890), divisée par n_u = 7 ; service certain sinon |
| idem | `ecart_type_processus`, `ecart_type` | NA (`variance_ouverture_non_definie`) | NA | — | motif de B4c inchangé |
| R2, `rente_conjoint`, 2024 | `cout_moyen_variance_processus` | 20 486 367 330,97 | ≈ 26 722 400 000 | ≈ +30,4 % | v̄ (3 rentes) |
| idem | `ecart_type_processus` | 192 290,252 | ≈ 198 277,7 | ≈ +3,11 % | idem |
| idem | `ecart_type` | 207 938,513 | ≈ 213 487,6 | ≈ +2,67 % | idem |
| R2, `rente_education`, 2024 | toutes | — | `identical()` attendu | 0 | service certain, aucun mélange (sous-rentes : 0, M3) ; variance 0 par la règle du § 3.2 |

*Statut des prévisions* : **approximation du prototype** M3. Le second moment y est calculé terme par terme, sur les lignes du noyau, alors que les rentes de conjoint ont un terme trimestriel sous `presence_debut_mois` : chaque terme est traité comme une seule unité de survie moyenne. Les valeurs exactes sont établies par le package au rang 2b, dans un tableau qu'`actuary` valide. Un écart de signe, ou un ordre de grandeur différent, est à expliquer. La liste des couples touchés est, elle, *mesurée*.

### 3.6 Ce qui n'est pas restitué (M1331)

L'aléa viager des rentes en service (P5), des rentes d'invalidité, des indemnités journalières, de la provision d'invalidité en attente et des rentes à constituer **n'est pas restitué**. C'est une limite déclarée, renvoyée à l'**issue I-1, #404** (§ 11). La restituer demanderait une colonne nouvelle, donc de rouvrir l'ADR 0014, point 27 (Q-A5, M1022), et l'ADR 0010, point 6. Ce serait un ADR d'architecture, sur Fable d'office (routage § 4.1.3).

### 3.7 Critères (rangs 2a à 2c)

1. Rang 2a : sortie du noyau `identical()` sans la demande (invariant testé). Second moment égal à l'énumération exacte, à un écart relatif de l'ordre de 1e-15, sous les deux règles de présence, à terme mensuel et trimestriel. Service certain : variance 0 par la règle du § 3.2. Mélange D03a : Σ π E[V_a²]. Garde des poids. 21 couples `identical()`.
2. Rang 2b : seuls R1 et R2 changent, et seulement dans les colonnes du § 3.5. Aucun montant. Tableau avant / après, une ligne par grandeur, chaque ligne expliquée par v̄. Maximum du bruit du § 3.2 mesuré.
3. Rang 2c : références de R1 et R2 produites par la CI seule.

## 4. Rangs 3a à 3c — #392 : rentes d'invalidité à constituer

### 4.1 Rattachement, garantie, poste, méthode, référentiel

- **Garantie `invalidite`**, **poste `rentes_a_constituer`**, rattachement **`psap_arret_travail`**.
  - Lecture 0r, R-1 : R343-7, 4°, « y compris les capitaux constitutifs des rentes non encore mises à la charge » ; ANC 143-9 et 143-12, al. 3, *vérifié* au JO pour 143-12. Appui fort pour l'al. 3 face à l'al. 2.
  - Aucune valeur nouvelle de la liste fermée. Le critère d'arrêt P3 bis, point 2, n'est pas déclenché.
- Méthode **`vap_rente_reconstituee`**, déjà au catalogue (B4b), sans champ : un seul bénéficiaire, l'assuré.
  - Ligne de `postes.csv` proposée : `invalidite,rentes_a_constituer,engagement,dossiers,,,psap_arret_travail,TRUE,vap_rente_reconstituee,`.
- Référentiel : **comptes sociaux seuls** (`.REFERENTIEL_RENTE` ; M1262).

### 4.2 Population (143-12, al. 3 ; sans recouvrement avec `invalidite_en_attente`)

- **Unités** : dossiers de la garantie retenus, non exclus pour `engagement`, de couverture non exclue, **non clos** (règle S1 de B4b). Leur sinistre est, selon l'automate (`etats_a_date()`), dans l'**état payeur `invalidite` à l'arrêté**. Aucune rente du dossier n'est dans la population des rentes en service. Deux situations, codes de `.SITUATIONS_CONSTITUER` :
  - **S1, `rente_non_ouverte`** : le dossier a au moins une rente et toutes sont de classe `non_ouvert` ;
  - **S2a, `dossier_sans_rente`** : le dossier n'a aucune ligne de `rentes`.

  C'est exactement la population de l'indicateur `invalidite_sans_rente_en_service` (`R/engagement.R:2802-2807`). Une rente de classe non déterminée, ou d'événement exclu, arrête le poste (`parametre_non_determine`, règle de P5 et P6).
- **Partition avec l'al. 2** (point 1 de 0r). `invalidite_en_attente` ne retient que l'état `incapacite` à l'arrêté (S1, S1s, S2, S3 ; spécification de B5e, § 5.4). Les rentes à constituer ne retiennent que l'état `invalidite`. L'automate rend **un** état par sinistre à l'arrêté : les deux populations sont disjointes. *Hypothèse* : les deux appels à `etats_a_date()`, par garantie, rendent le même état pour un même sinistre. Elle est à constater au rang 3a par un test sur un sinistre qui porte un dossier de chaque garantie.
- **Disjonction avec les rentes en service** : par la classe des rentes (B4b, § 4.2, frontière avec P5). Une rente `non_ouvert` voisine d'une rente en service dans le même dossier n'est pas valorisée. C'est une limite (§ 7), sans cas mesuré.
- **Volume** (*mesuré*) :
  - I5 : une unité, DN11 (cas N11). M7 donne une ligne d'indicateur `id_sinistre=SN11`.
  - I4 (`v1-modeste-08` au 2025-12-31) : aucune unité.
  - `v1-modeste-08` au 2024-12-31 et au 2025-12-31 (M1) : trois passages, chacun avec dossier et rente ouverts dans les trois jours. Aucun sinistre n'est en invalidité sans rente en service.

### 4.3 Situations hors de la population (QB5f-6)

1. **Sinistre sorti de l'invalidité au plus tard à l'arrêté sans rente ouverte** (dossier S1 ou S2a non clos, état absorbant ou `sortie_sans_motif` à l'arrêté). Des arrérages sont dus de l'entrée à la sortie, et non payés : c'est une PSAP par R343-7, 4°, et 143-10 (lecture (b) de R-2, § 5). Les valoriser demande la date d'entrée en invalidité, que l'automate ne rend pas pour un sinistre sorti (spécification de B5b, erratum `0.1.6` du § 3.1 bis, *lu* ; `etats_a_date()` rend l'état à la date et sa date d'entrée, `R/donnees.R:563-586`). *Recommandé* : non valorisé ; **une ligne d'indicateur d'information par dossier** ; limite déclarée ; valorisation renvoyée à l'issue I-2 (**#405**).
2. **Rente éteinte alors que l'automate rend `invalidite`** (erratum `0.1.5` (b) de B5b). Ce n'est pas une rente à constituer : le service a été ouvert puis éteint, l'incohérence est entre `rentes` et l'automate. Aujourd'hui ni valorisée ni signalée (*vérifié* par lecture : ni `dans` ni `sans_u`, `R/engagement.R:2730`, `:2802-2805`). *Recommandé* : **même ligne d'indicateur** ; issue I-2 (**#405**).
3. **Sinistre en invalidité sans dossier de la garantie `invalidite`.** Le poste ne le voit pas, puisque son unité est un dossier de la garantie. Le détecter demanderait de lire les dossiers de la garantie liée `incapacite` (lien `passage`). Hors de #392, dont la population est celle de l'indicateur. *Recommandé* : limite déclarée ; issue I-2 (**#405**). Atteignable si la base porte un passage saisi avant l'ouverture du dossier d'invalidité (`R/simulation.R:1436-1442`). Aucun cas dans `-08` (M1).

Code proposé de la ligne d'information des points 1 et 2 : **`rente_invalidite_non_valorisee`**, poste `rentes_a_constituer`, `valeur_regle`, `valeur_retenue` et `depassement` à NA. `detail` : `id_dossier=…;id_sinistre=…;cause=sortie_sans_rente_ouverte|rente_eteinte_etat_payeur`.

### 4.4 Paramètres lus : la garantie souscrite **du dossier**

C'est la version du dossier (`ig` = `dossiers.id_garantie_souscrite`), comme pour les rentes en service (`R/engagement.R:2957-2959`). Paramètres lus :
- `taux_rente` de la catégorie retenue (§ 4.5), `age_fin_service`, `periodicite_prestation`, `terme_prestation`, `regle_complement` ;
- le contrat de la version (`date_fin`, `nature_contrat`) ;
- l'assiette de l'affiliation (assuré, contrat de la version, collège de la version) qui couvre la **survenance du sinistre**, par `.assiette_affiliation()`, seule recherche, D03c lu.

Une valeur absente, ambiguë ou exclue donne `parametre_non_determine`.

### 4.5 Montant reconstitué (rang 3a : seule écriture) ; catégorie ; déduction

- **Une seule écriture** : la voie des rentes à constituer de `.rentes_calcul()` calcule le montant par `.montant_rente_reconstitue(assiette, taux, parts, deduction)` (`R/engagement.R:4799-4801`) pour **toutes** les garanties, et non plus par `r$assiette * tx` (`:3290`).
  - Rentes de conjoint et d'éducation (P6, P7) : `parts = 1`, `deduction = 0`. L'identité au bit près avec l'écriture actuelle est un **résultat exact** pour tout tx ≥ 0 : 1 × max(0, tx − 0) = tx en arithmétique IEEE. P0, rang 3a, l'a *mesurée* sur 10⁵ tirages.
  - tx < 0 : `parametres.valeur` a le domaine « Fini, ≥ 0 » (`inst/extdata/dictionnaire/colonnes.csv:53`). *Hypothèse* : une valeur négative est refusée en amont, et l'écart est inatteignable. À constater par `coder-approfondi` (test), sinon point de décision.
  - R1 à R5 et les autres couples : `identical()` au rang 3a.
- **Catégorie** (QB5f-5, recommandé (a)) : **catégorie en vigueur à l'arrêté** (automate ; D03e sous H), taux unique pour toute la rente, échus compris. Aucun changement de catégorie futur (règle de B5b, § 5.2, point 4). Limite : un changement de catégorie entre l'entrée et l'arrêté est appliqué aux échus antérieurs. Témoin F3 (§ 5.3). L'option (b), une tranche par catégorie, demanderait l'historique des catégories de l'automate : une seconde lecture de la règle de l'automate, écartée.
- **Déduction** (`regle_complement` = `deduction_securite_sociale` de la version du dossier) : taux de la catégorie diminué de `part_securite_sociale_invalidite`, au plus bas 0 (règle de B5e, § 5.6). Paramètre du poste (QB5f-8), exigé à la lecture seulement si une unité en relève (refus R1 `plan_incomplet`). Statut `jugement_expert`. Limite héritée **#400**, déclarée : part unique pour toutes les catégories.

### 4.6 Date de départ des arrérages, ancienneté, origine de survie (QB5f-3)

- **Date de départ** : le texte ne la fixe pas ; elle relève du contrat (R-2, § 5, point 3 de 0r). *Recommandé* (a) : **date d'entrée dans l'état `invalidite`** rendue par l'automate, au jour près. C'est la règle du simulateur, `ouverture_service` d'effet au passage avec prorata dès ce jour (`R/simulation.R:1436-1447`), et celle des rentes ouvertes de `construite-invalidite-01`.
  - Elle est déclarée au plan par une **valeur nouvelle de la liste fermée `debut_service`** : **`entree_etat`** (`.DEBUTS_SERVICE`, `R/plan.R:73`). Elle est exigée sans défaut (validateur de `vap_rente_reconstituee`, `:614-618`).
  - Elle est admise pour une garantie dont l'état payeur a l'individu `assure` (lu sur le catalogue), et `mois_suivant_survenance` y est refusé (`plan_invalide`), et réciproquement.
  - Options écartées : (b) premier jour du mois qui suit l'entrée ; (c) date d'entrée écrite dans le code, qui est une hypothèse cachée.
- **Ancienneté depuis l'entrée en invalidité** (point 6 de 0r) : `date_entree_etat` de la tranche = date d'entrée de l'automate. `origine_survie` = arrêté. La loi de maintien est lue à l'ancienneté acquise à l'arrêté, conditionnellement à la présence (horloge des anciennetés du noyau, inchangée). Même règle que les rentes en service (spécification de B5b, § 5.2, points 2 et 7).

### 4.7 Fin

La fin retenue est la plus précoce de :
- l'âge de fin de service de la version (`.date_fin_service()`, convention de l'axe `age`) ;
- le décès connu sous D07a `regle` (§ 6) ;
- le contrat individuel terminé (`.contrat_individuel_termine()`), sans objet de bout en bout (limite **#397**, § 4.14).

Une rente sans unité due est valorisée 0 sans tranche (règle de B5b, N7 sous `fin_contrat`).

### 4.8 Termes échus (QB5f-4) et double compte

- *Recommandé* (a) : les **échus restent dans le poste**, comme pour P6 de B4b, PSAP vie D1 : probabilité 1, valeur nominale, chargement `taux_chargement_psap` du poste.
  - Motifs : une méthode, une implémentation (même méthode `vap_rente_reconstituee` pour trois garanties) ; R343-7, 4°, vise le capital constitutif entier ; sans effet sur le rattachement, le taux ou le chargement (R-2, § 5).
  - Option (b), échus au poste `arrerages_echus` : ce poste recevrait les unités de deux calculs. Elle romprait « deux postes, un échéancier » (ADR 0014, point 23) et créerait un chemin de double compte. Écartée.
- **Aucun double compte** :
  - `arrerages_echus` ne lit que l'échéancier des rentes en service, et les populations sont disjointes (§ 4.2) ;
  - les indemnités journalières S4 du même sinistre sont un autre flux ;
  - `invalidite_en_attente` exclut l'état `invalidite`.
- Limite héritée (#322, B4b) : un arrérage payé sur une rente `non_ouvert`, ou rattaché au dossier sans rente, n'est ni détecté ni déduit.

### 4.9 Frais (143-11 ; point 4 de 0r)

- `frais$invalidite$rentes_a_constituer$comptes_sociaux$taux_chargement_gestion` (lignes futures) et `$taux_chargement_psap` (lignes échues) : doubles ≥ 0, exigés (B4b).
- Le flux `frais` du catalogue (`invalidite,frais,frais,invalidite,`) **est** ce chargement : les lignes `frais` du noyau valent arrérage × taux. Aucun autre élément de frais n'est valorisé pour ces unités. La clause « compte tenu des éléments déjà inclus » est respectée, et il n'y a pas de double compte (*vérifié* par lecture, `R/engagement.R:3460-3463` et `:851`).
- Le couple de taux est une hypothèse déclarée compatible avec 143-11, non une prescription (0r, R-2, § 4).

### 4.10 Taux, 143-12, revalorisation (point 5 de 0r)

- **Taux** : `taux$invalidite$rentes_a_constituer$comptes_sociaux`, double. `taux_tarif` est refusé, ni `tarif_vie` ni `A132_1` ne sont rendus (règle de la famille `arret_travail`, `FAMILLES_ANC_143_12`, `R/garanties.R:75`). La garde `anc_143_12` de `.rentes_calcul()` vaut déjà sur la voie P6 (`:3298-3299`). Une **ligne `ANC_143_12` par poste**, rendue aussi par un poste arrêté, comme `rentes_en_service`. Les échus sont nominaux, et le plafond est sans objet pour eux (R-2, § 1).
- **Revalorisation** : nœud `revalorisation$rentes$invalidite` existant. Ancre max(A, date d'effet = date de départ), soit A. Les revalorisations entre l'entrée et l'arrêté ne sont pas reconstituées (limite de B4b, § 4.4). L'assiette n'est pas revalorisée entre la survenance et l'entrée (limite de B5e, § 7).
- **143-12, al. 7 : non applicable** (*interprétation*, confirmée). Il vise les rentes « allouées au titre des accidents » revalorisées « en application de » la loi n° 51-695 ou de la loi n° 74-1118 (lettre de la consolidation, 0r, R-2, § 2 ; corps des deux lois **non lu**). La rente d'invalidité de prévoyance est servie par le contrat et revalorisée par lui. Le dictionnaire v1 ne porte aucune colonne qui marque une rente revalorisée en application de ces lois, et aucune base du dépôt n'en a (*vérifié* : `colonnes.csv` ne nomme aucune des deux lois). C'est une limite déclarée : un tel contrat est hors du domaine de la v1.

### 4.11 Statut, arrêts, refus

- **Statut** : `exact` sous les hypothèses déclarées (noyau, deuxième cas du point 19 : une loi de maintien seule). Les hypothèses sont la loi déclarée, la catégorie à l'arrêté constante, la date de départ déclarée et le montant contractuel reconstitué ; c'est la règle de `famille_connue` de B4b. Statut abaissé par `statut_le_plus_faible()` seule pour : D03a, D03c, D03e, D07a, la déduction de la sécurité sociale et le contrat individuel terminé (sans objet, #397).
- **Arrêts**, dans l'ordre de P6 (B4b, § 4.7) : bilan ; garantie invisible ; ligne refusée lue ; rente de classe non déterminée ; assiette (`affiliation_non_determinee`, `assiette_non_determinee`) ; puis ceux du calcul par rente (`parametre_non_determine` : catégorie, taux, âge de fin de service, version), puis ceux du noyau.
- **Arrêt hérité (M1330 ; point (i))** : une entrée en invalidité à 61 ans, avec un terme futur, lit p(61, 0), non publiée sous la forme du texte en vigueur. Le noyau arrête la rente `hors_domaine` et le poste est arrêté, comme pour la rente en service (QB5b-4 (a)).
  - *Mesuré* (M6) : `arret = hors_domaine`.
  - Une telle entrée sans terme futur (fin au plus A + 1) n'est pas arrêtée, puisqu'aucune loi n'est lue.
  - Le cas est éprouvé par appel direct, jamais dans le couple. #393 aligne les deux postes de `.rentes_calcul()` plus tard.
- **`age_fin_service` > B** : ligne `borne_loi_maintien` (`depassement` TRUE) et arrêt `hors_domaine` (règle de B5b, N10).
- **Refus de lecture différés**, après les arrêts : R2 avant R1 (B2, § 6.2).
  - R2 : D03c.
  - R1, dans l'ordre : D03c (collège) ; `age_entree_d03a` (chemin du poste `rentes_en_service`, QB5f-9) ; `part_securite_sociale_invalidite` ; `conventions$contrat_individuel_termine`.

### 4.12 Restitution et indicateurs (QB5f-7, QB5f-11)

- **`dossiers`** : une ligne par unité, sémantique de B4b (QB5f-11 (a)) :
  - `etat` = code de situation (`rente_non_ouverte`, `dossier_sans_rente`) ;
  - `date_entree_etat` = `rentes.date_saisie` (S1) ou `dossiers.date_ouverture` (S2a) ;
  - `methode` = `vap_rente_reconstituee` ;
  - `hypotheses_defaut` : D03a, D03c, D03e, D07a et codes S2 ;
  - `montant` = somme commune des lignes futures et échues.
- **`echeanciers`** : lignes futures et échues sous la clé du dossier (ADR 0014, point 27).
- **`indicateurs`**, dans l'ordre : `ANC_143_12` du poste ; `borne_loi_maintien` (une par version des unités, rendue même poste arrêté, règle de B5b, § 2.5, qui ajoute une ligne GS1 à I5) ; `rente_invalidite_non_valorisee` (§ 4.3) ; `hors_axes_derniere_valeur` (noyau).
- **Indicateur `invalidite_sans_rente_en_service`** (*recommandé* (a)) : **retiré** du poste `rentes_en_service`. Sa population est désormais valorisée et restituée par la table `dossiers` du poste nouveau, et sa lettre (« non valorisé ») deviendrait fausse. Option (b), le garder pour information : un doublon.
- Cellule `total` : `nombre_dossiers` compte une fois un dossier présent dans plusieurs postes (ADR 0014, point 25). Pour I5 : 7 → 8 (DN11).

### 4.13 Plan (exigences tirées de la méthode, sans valeur par défaut ; ADR 0014, point 28)

| Chemin | Valeurs | I4 (`-08`) | I5 (`-invalidite-01`) | I7 (`-invalidite-02`) |
|---|---|---|---|---|
| `postes$invalidite$rentes_a_constituer$methode` | `vap_rente_reconstituee` | idem | idem | idem |
| `…$parametres$origine_survie` | `arrete` | `arrete` | `arrete` | `arrete` |
| `…$parametres$debut_service` | `entree_etat` (valeur nouvelle, § 4.6) | `entree_etat` | `entree_etat` | `entree_etat` |
| `…$parametres$part_securite_sociale_invalidite` | réel dans [0, 1] ; exigé si une unité relève de la déduction | absent | absent | 0,3 (F5) |
| `age_entree_d03a` | lu sur `postes$invalidite$rentes_en_service$parametres` (QB5f-9) | absent | 45 (existant) | 45 |
| `taux$invalidite$rentes_a_constituer$comptes_sociaux` | double ; `taux_tarif` refusé | 0,015 | 0,025 (dépassement signalé, comme `rentes_en_service`) | 0,025 |
| `frais$invalidite$rentes_a_constituer$comptes_sociaux` | `taux_chargement_gestion`, `taux_chargement_psap` | 0,01 ; 0,01 | 0,01 ; 0,01 | 0,01 ; 0,01 |
| revalorisation, tables, conventions | existantes | inchangées | inchangées | celles de I5 |

Les paramètres `ecart_age_conjoint`, `loi_age_enfant`, `poursuite_etudes` et `structure_familiale` sont sans objet pour un état payeur d'individu `assure`, et refusés `plan_invalide`. C'est à arrêter par `coder-approfondi`, et `audit` le contrôle. `lectures.csv` reçoit les lignes du poste : celles de `rentes_en_service`, plus `affiliations` (`id_affiliation`, `id_assure`, `id_contrat`, `college`, `date_debut`, `date_fin`, `salaire_reference`) et `garanties_souscrites.regle_complement`.

### 4.14 Une méthode, une implémentation ; limites héritées (M1323)

- Une seule implémentation de chacun de ces éléments :
  - noyau ; adaptateur (`.rentes_calcul()`, voie P6, paramétrée par l'individu de l'état payeur, jamais par un nom de garantie : ADR 0014, point 10) ;
  - montant reconstitué (`.montant_rente_reconstitue()`) ; assiette (`.assiette_affiliation()`) ; fin par l'âge (`.date_fin_service()`) ;
  - imputation D03a (`naissance_imputee_d03a()`) ; contrat individuel terminé ; population de l'indicateur (une seule définition de « sans rente en service »).

  Recherches citées et test de suppression : ADR 0014, point 30. La garde `assure_payeur && p6` (`R/engagement.R:2672-2675`) est levée pour la seule voie des rentes à constituer.
- **#397** (déclarée) : l'assiette n'est lue que par affiliation, et un contrat individuel arrête le poste au motif de l'assiette (motif exact à constater par appel direct, E2, § 5.4). La fin par le contrat individuel terminé est sans objet de bout en bout.
- **#400** (déclarée) : part unique de la sécurité sociale (§ 4.5).

### 4.15 Point (iii) : propre garantie du dossier, poste `invalidite_en_attente` (réponse ; aucune correction en B5f)

- *Constat* (*vérifié* par lecture) :
  - le poste lit la périodicité, le terme, la règle de complément, `age_fin_service` et `taux_rente` de la **version liée** (`R/engagement.R:5103-5116`), et le contrat de la garantie du dossier (`:5117-5121`) ;
  - il ne contrôle pas la périodicité et le terme de sa propre version (`incapacite`), que le poste des indemnités contrôle (`:4476-4481`).
- *Avis* : **conforme, aucune correction**.
  1. Les rentes fictives sont servies par la garantie liée. Ses périodicité et terme sont les seuls utiles (lettre visée, spécification de B5e, § 5.5). Ceux de la version d'incapacité n'entrent pas dans la valeur, et les lire pour arrêter irait contre QB5e-9 (a) (« lecture utile seulement »).
  2. La même unité est dans la population du poste des indemnités de la même garantie, qui l'arrête dans ce cas (`parametre_non_determine`). Tout poste de la garantie étant exigé au plan (`R/plan.R:489-494`), la provision totale `incapacite` est alors arrêtée (motif `poste_arrete:…`). Aucun total n'est publié avec une donnée non déterminée.
  3. Une valeur hors domaine, ou absente sous l'obligation conditionnelle (`colonnes.csv:36-37` : « requis pour `incapacite` »), est refusée par le bilan. `lectures.csv` nomme ces colonnes pour le poste (lignes 935-936), qui est donc arrêté au même titre.
- Une ligne de documentation suffit (passage de `docwriter` de B5f, ou lot B5er). Aucune issue.

### 4.16 Réponses aux six points d'interprétation de 0r

| Point de 0r | Réponse |
|---|---|
| 1. partition al. 2 / al. 3 | disjointes par l'état de l'automate à l'arrêté (§ 4.2) ; identité des deux appels *à constater* au rang 3a |
| 2. poste des échus | dans le poste (QB5f-4 (a), § 4.8) |
| 3. date de départ | entrée dans l'état, déclarée `entree_etat` (QB5f-3 (a), § 4.6) |
| 4. double compte des frais | aucun (§ 4.9) |
| 5. al. 7 | non applicable aux rentes de la base ; limite déclarée (§ 4.10) |
| 6. ancienneté | depuis l'entrée en invalidité, conditionnelle à la présence à l'arrêté (§ 4.6) ; *interprétation*, comme en B5b |

### 4.17 Critères (rangs 3a à 3c)

1. **Rang 3a** :
   - seule écriture du montant (`grep` cité : aucune autre multiplication taux × assiette dans `engagement`) ;
   - population de l'invalidité dans `.rentes_constituer_calcul()` sans ligne de `postes.csv`, tests sur une copie altérée du catalogue ;
   - DN11 par appel direct, égal à M5 à 1e-10 relatif ;
   - identité au bit près pour tx ≥ 0, test du domaine de tx ;
   - 21 couples `identical()`, R1 à R5 compris ;
   - test de partition du § 4.2.
2. **Rang 3b** :
   - lignes de catalogue et de plan ; I4, I5 et I7 au tableau du § 5.6, chaque ligne expliquée par le poste nouveau ou par l'indicateur retiré ;
   - postes existants de I4 et de I5 `identical()` ;
   - dix-huit autres couples `identical()` ; « Invariance du bilan » `--complet` ;
   - cas F1 à F10 et essais E1 à E12 ; visa du mainteneur.
3. **Rang 3c** : références de I4, I5 et I7 produites par la CI seule.
4. **Conformité de `regulatory`** en aval : rattachement, 143-12, 143-11, échus dans le poste.
5. **Aucun résultat** de `calculer_provisions()` dans la documentation de fond (M1281).

## 5. Données

### 5.1 Aucun jeu simulé nouveau (M1332)

`v1-modeste-08` ne porte aucune rente à constituer (M1). Un réalisé / attendu de ce poste demanderait un simulateur qui saisisse l'ouverture du service après l'arrêté. Avis : **pas d'issue**. Le poste réemploie le noyau, déjà recoupé sur la loi vraie (RE004, I4), et la reconstitution est une règle déterministe testable en dur. Un écart à la loi vraie n'éprouverait que le délai d'ouverture simulé, qui n'est pas une méthode.

### 5.2 Base construite `construite-invalidite-02` (fonction de `tests/` ; arrêté 2025-12-31 ; ADR 0011, point 13)

- **Socle** : extraction au 2026-01-31, début de l'historique au 2000-01-01, `institution_prevoyance`, un adhérent, affiliations collectives à `salaire_reference` 36 500 €, sexes M, âges sous `revolu`.
- **CT1**, collectif obligatoire, `invalidite` (GS1) :
  - `taux_rente` cat1 0,3, cat2 0,5, cat3 0,6, soit 30 €, 50 € et 60 € par jour sous 365 jours ;
  - `age_fin_service` 62 ; mensuelle, échu, `forfaitaire`.
- **CT2**, collectif obligatoire, `invalidite` (GS2) : paramètres de GS1, sous `deduction_securite_sociale`.
- **Événements** : `entree_incapacite` à la survenance, puis `passage_invalidite` (catégorie du cas) un an après ; dossier `invalidite` ouvert le lendemain du passage ; événements saisis le lendemain de l'ouverture.
- **Identifiants proposés** : sinistre SFk, assuré ASFk, affiliation AFFk, dossier DFk, rente RFk ; arrêtés par `coder-approfondi`.
- Les choix de construction non fixés ici sont documentés par `coder-approfondi` et jugés par `actuary`.

### 5.3 Cas du couple I7 (aucun n'arrête le poste)

Échus = jours de l'entrée à A, au montant journalier, × 1,01 (chargement PSAP), sans revalorisation (ancre A). Calculés à la main et *vérifiés* par `Rscript` (§ 10, M5 et la commande des jours).

| Cas | Contrat, catégorie | Naissance | Survenance → passage (âge x) | Situation | Échus attendus (à la main) | Rôle |
|---|---|---|---|---|---|---|
| F1 | CT1, cat2 | 1980-02-02 | 2024-10-01 → 2025-10-01 (45) | S2a | 92 j × 50 = 4 600 → **4 646,00** | copie de N11 : **valeur de l'unité 128 616,2590902102** (M5, M6 : futurs 123 970,2590902102 ; échus 4 646) sous le plan du § 4.13 |
| F2 | CT1, cat1 | 1975-05-10 | 2022-06-15 → 2023-06-15 (48) | S1 (rente saisie le 2023-06-16, aucun `ouverture_service`) | 931 j × 30 = 27 930 → **28 209,30** | ancienneté 2 à l'arrêté ; échus longs |
| F3 | CT1, cat1 au passage, `changement_categorie` cat3 le 2025-06-01 | 1970-09-12 | 2023-03-01 → 2024-03-01 (53) | S2a | 671 j × 60 = 40 260 → **40 662,60** (sous (b) de QB5f-5 : 26 815,50) | catégorie à l'arrêté pour toute la rente (témoin de la limite) |
| F4 | CT1, catégorie manquante (D03e H : cat2) | 1985-01-20 | 2024-11-15 → 2025-11-15 (40) | S2a | 47 j × 50 = 2 350 → **2 373,50** | D03e, `jugement_expert` |
| F5 | CT2, cat2, part 0,3 | 1978-07-01 | 2024-07-01 → 2025-07-01 (47) | S2a | 184 j × 20 = 3 680 → **3 716,80** | déduction, `jugement_expert` |
| F6 | CT1, cat2 | 1964-08-20 | 2023-09-01 → 2024-09-01 (60) | S2a | 487 j × 50 = 24 350 → **24 593,50** | fin par l'âge le 2026-08-20 ; lit p(60, 0) et p(60, 1) |
| F7 | CT1, cat2 | 1999-04-10 | 2024-03-01 → 2025-03-01 (25) | S2a | 306 j × 50 = 15 300 → **15 453,00** | classe « 30 ans ou moins », jonction lue à l'année 20 |
| F8 | CT1, cat2, naissance manquante (D03a H, 45) | — | 2024-12-01 → 2025-12-01 | S2a | 31 j × 50 = 1 550 → **1 565,50** | `age_entree_d03a` du poste `rentes_en_service` lu ; `jugement_expert`, D03a |
| F9 | CT1, cat2 | copie de N1 | copie de N1 | rente en service, payée au 2025-11-30 | — | poste existant à côté : `rentes_en_service` 109 222,091026930, `arrerages_echus` 1 565,50 (B5b, § 5.10 bis) ; disjonction des populations |
| F10 | CT1, cat2 | 1972-02-14 | 2024-03-01 → 2025-03-01, sortie `reprise_travail` le 2025-09-30 | dossier sans rente, non clos | — | sous QB5f-6 (a) : non valorisé, ligne `rente_invalidite_non_valorisee` (`cause=sortie_sans_rente_ouverte`) |

- **Termes futurs** de F2 à F8 : **à établir en `0.1.1`**, après le visa. On emploie un chemin indépendant (le script M5 étendu) et le noyau (M6), avec une tolérance de 1e-10 relative.

  > *Annotation `0.1.1` (19/12/2026)* : **termes futurs établis** par le chemin indépendant M8 (M5 étendu, R base sans `provie`), recoupés par le noyau `vap_rente()` (M9) ; plan du § 4.13 (taux 0,025, frais de gestion et de PSAP 0,01, revalorisation 0,01 au 1er janvier depuis A), lettre visée de QB5f-3 (a), QB5f-4 (a), QB5f-5 (a) et QB5f-9 (a). Termes futurs **frais de gestion compris** ; échus du tableau ci-dessus, inchangés et retrouvés par M8 et M9 ; fin exclusive au 62e anniversaire (`.date_fin_service()`) ; F8 : naissance imputée `naissance_imputee_d03a(2025-12-01, 45)` = 1980-12-01 (M9). Les valeurs en dur des tests sont celles de M8, à 1e-10 relatif.
  >
  > | Cas | x | Naissance lue | Fin (exclusive) | Ancienneté à A | Jours futurs | Termes futurs (M8) | Termes futurs (noyau, M9) | Écart relatif | Échus | **Valeur de l'unité (M8)** | Lignes du noyau (échues) |
  > |---|---|---|---|---|---|---|---|---|---|---|---|
  > | F1 | 45 | 1980-02-02 | 2042-02-02 | 0 | 5 876 | 123 970,2590902101 | 123 970,2590902102 | 2,2e-16 | 4 646,00 | **128 616,2590902101** | 394 (6) |
  > | F2 | 48 | 1975-05-10 | 2037-05-10 | 2 | 4 147 | 63 655,6836234175 | 63 655,6836234174 | −2,4e-15 | 28 209,30 | **91 864,9836234175** | 336 (62) |
  > | F3 | 53 | 1970-09-12 | 2032-09-12 | 1 | 2 446 | 94 066,0161879574 | 94 066,0161879568 | −6,8e-15 | 40 662,60 | **134 728,6161879574** | 206 (44) |
  > | F4 | 40 | 1985-01-20 | 2047-01-20 | 0 | 7 689 | 141 918,8199091574 | 141 918,8199091578 | 2,4e-15 | 2 373,50 | **144 292,3199091574** | 510 (4) |
  > | F5 | 47 | 1978-07-01 | 2040-07-01 | 0 | 5 295 | 46 901,9462725214 | 46 901,9462725215 | 6,7e-16 | 3 716,80 | **50 618,7462725214** | 360 (12) |
  > | F6 | 60 | 1964-08-20 | 2026-08-20 | 1 | 231 | 11 134,4796204789 | 11 134,4796204789 | −1,1e-15 | 24 593,50 | **35 727,9796204789** | 48 (32) |
  > | F7 | 25 | 1999-04-10 | 2061-04-10 | 0 | 12 883 | 183 572,3307548393 | 183 572,3307548387 | −3,7e-15 | 15 453,00 | **199 025,3307548393** | 868 (20) |
  > | F8 | 45 | 1980-12-01 (imputée, D03a H, 45) | 2042-12-01 | 0 | 6 178 | 125 817,0689787850 | 125 817,0689787850 | −3,3e-16 | 1 565,50 | **127 382,5689787850** | 408 (2) |
  > | **F1 à F8** | | | | | | 791 036,6044373672 | | | 121 220,20 | **912 256,8044373671** (noyau : 912 256,8044373660) | |
  >
  > - *Vérifié* (M8) : la formule de la loi fictive (en-tête de `tests/b5b_lois.R`) est identique aux littéraux pour les sept âges lus (45, 48, 53, 40, 47, 60, 25), jonction de F7 comprise (38 cellules : classe « 30 ans ou moins » aux années 0 à 20, ligne 25 aux années 21 à 37) ; F1 est égal à M5 au chiffre près.
  > - Écart maximal M8 / noyau : **6,8 × 10⁻¹⁵** relatif (F3), sous la tolérance de 1e-10. Le noyau rend `exact` sans `hors_axes_lu` pour les huit rentes (M9) ; le statut `jugement_expert` de F4 (D03e), F5 (déduction) et F8 (D03a) est posé par l'adaptateur (§ 4.11), non par le noyau.
  > - Les lignes du noyau sont celles de l'appel direct (M9) : F7 compte 868 lignes, ce que le § 5.5 estimait « de l'ordre de 870 ». Le nombre de lignes de l'échéancier du couple est à constater au rang 3b.
  > - Statut : **résultat exact** (somme finie jour par jour, double précision), sous les conventions et hypothèses déclarées ; sans erreur d'estimation, de simulation ni aléa de processus.
- **Statut des valeurs** : résultat exact au sens d'une somme finie, sous les conventions et hypothèses déclarées, en double précision. Aucune erreur d'estimation ni aléa de processus (loi du plan = loi de la base).
- Ces valeurs supposent que la base ne porte que ces dossiers sous `invalidite`.

### 5.4 Bases d'essai et appels directs (cas qui arrêtent, ou variantes)

| Essai | Contenu | Attendu |
|---|---|---|
| E1 | F1 avec une naissance donnant 61 ans à l'entrée (né le 1964-06-15) | arrêt `hors_domaine` (M1330 ; *mesuré* par le noyau, M6) |
| E2 | unité sur contrat individuel | arrêt au motif de l'assiette (#397 ; motif *à constater*) |
| E3 | aucune affiliation ne couvre la survenance | `affiliation_non_determinee` |
| E4 | version à `age_fin_service` 65 | `borne_loi_maintien` (62 / 65, TRUE) et arrêt `hors_domaine` |
| E5 | F5 sans `part_securite_sociale_invalidite` | refus `plan_incomplet` qui nomme `postes$invalidite$rentes_a_constituer$parametres$part_securite_sociale_invalidite` |
| E6 | F8 sans `age_entree_d03a` | refus `plan_incomplet` qui nomme le chemin du poste `rentes_en_service` |
| E7 | F4 sans déclaration D03e | refus du bilan (`declaration_manquante`), comme B5b |
| E8 | catégorie en vigueur sans ligne `taux_rente` dans la version | `parametre_non_determine` |
| E9 | passage le 2025-12-31 (= A) | un jour échu (décembre) ; termes futurs dès janvier 2026 |
| E10 | F2 avec un arrérage payé sur la rente `non_ouvert` | valeur inchangée (limite #322) |
| E11 | rente de F2 éteinte (`fin_service`) sans sortie du sinistre | hors population ; ligne `rente_invalidite_non_valorisee` (`cause=rente_eteinte_etat_payeur`) |
| E12 | D07a `regle`, décès connu de l'assuré de F1 au 2025-11-20 | fin au décès, échus jusqu'au 2025-11-20, `jugement_expert`, D07a ; date non déterminée : `parametre_non_determine` |

### 5.5 Couple I7, plans de I4 et I5

- **I7** :
  - `construite-invalidite-02`, plan **`invalidite_constituer_construite`** (nom de M1332, retenu : ses déclarations diffèrent de celles de I5, D03e et part de la sécurité sociale), arrêté 2025-12-31 ;
  - échéanciers `tous` (volume faible : la rente la plus longue, F7, a de l'ordre de 870 lignes, *estimation*) ;
  - déclaré `a_produire` au rang 3b, produit par la CI au rang 3c (ADR 0011, point 25).
  - Plan = plan de I5 étendu (§ 4.13), plus les déclarations D03a `regle` et D03e H (`cat2`), et `part_securite_sociale_invalidite` 0,3.
- **I4 et I5** : plans étendus du poste nouveau (tout poste exigé, `R/plan.R:489-494`), aux valeurs du § 4.13. `construite-invalidite-01` est **inchangée** (ADR 0011, point 13).

### 5.6 Tableau avant / après **prévisionnel** (à remesurer dans le package à chaque rang)

| Rang | Grandeur | Avant (*mesuré*, M7 ou références) | Après (prévision) | Écart | Explication |
|---|---|---|---|---|---|
| 1 | 21 couples | — | `identical()` | 0 | aucune unité concernée (§ 2.3) |
| 1 | attentes de `base_construite_arret.R:838-847` (variante en mémoire) | `jugement_expert`, D03a ; `plan_incomplet` | `exact`, sans code ; calculé | — | #381 (a) |
| 2a, 3a | 21 couples | — | `identical()` | 0 | aucun lecteur (2a) ; identité exacte du montant (3a) |
| 2b | R1 et R2 (variances) | § 3.5 | § 3.5 | § 3.5 | aléa viager (v̄) |
| 3b | **I5, provision totale `invalidite`** | 608 904,4016137632, `jugement_expert` | **737 520,6607039734**, `jugement_expert` | **+128 616,2590902102** | poste nouveau, DN11 (M5 : 128 616,2590902101 ; M6 : …2102) |
| 3b | I5, poste `rentes_a_constituer` | absent | 128 616,2590902102, `exact`, 1 dossier | — | DN11, S2a |
| 3b | I5, `rentes_en_service`, `arrerages_echus` | 604 187,7016137632 ; 4 716,70 | inchangés | 0 | population disjointe |
| 3b | I5, `nombre_dossiers` du total | 7 | 8 | +1 | DN11 |
| 3b | I5, indicateurs | 6 lignes (dont `invalidite_sans_rente_en_service`, SN11) | 7 : −1 (indicateur retiré), +1 `ANC_143_12` (poste nouveau, 0,025, dépassement), +1 `borne_loi_maintien` (GS1, poste nouveau) | +1 | QB5f-7 (a) ; § 4.12 |
| 3b | **I4, provision totale `invalidite`** | 193 178,620181383332, `exact` | **inchangée** (*hypothèse* : un poste vide ajoute 0 exactement à la somme) | 0 | aucune unité |
| 3b | I4, cellule `rentes_a_constituer` | absente | 0, aucun dossier | — | poste exigé |
| 3b | I4, indicateurs | 2 lignes | 3 (+ `ANC_143_12` du poste nouveau, 0,015) | +1 | § 4.10 |
| 3b | I4, I5 : fiche et bilan | — | plan étendu dans `parametres_retenus` ; `donnees$enjeu` et `declarations_requises` possiblement étendus (*à constater*, précédent de B5e) | — | plan |
| 3b | **I7** (couple nouveau) | absent | total nouveau : `rentes_en_service` et `arrerages_echus` de F9, plus `rentes_a_constituer` de F1 à F8 (F1 = 128 616,2590902102 ; le reste en `0.1.1`). *Annotation `0.1.1`* : `rentes_a_constituer` **912 256,8044373671** (M8 ; noyau, M9 : …3660), `jugement_expert` (F4, F5, F8), 8 dossiers ; `rentes_en_service` 109 222,0910269296 et `arrerages_echus` 1 565,50 (F9 = DN1 de I5, *mesuré*, M10), `exact` ; **provision totale `invalidite` ≈ 1 023 044,3954642955**, `jugement_expert` (`somme_montants()`, M10 ; dernières décimales selon l'ordre de sommation du package : écart d'arrondi attendu de l'ordre de 10⁻¹⁵ relatif) ; `nombre_dossiers` du total 9 (*hypothèse* : F10 n'est dans aucun poste ; à constater). F9 suppose que la copie de N1 sous le plan de I7 rend la valeur de DN1 sous le plan de I5 (*hypothèse*, à constater au rang 3b) | — | visa du mainteneur |
| 3b | dix-huit autres couples | — | `identical()` | 0 | — |

*Statut* : les montants de I5 et de F1 sont des **résultats exacts** du chemin indépendant, recoupés par le noyau à 8 × 10⁻¹⁶ relatif. Ils supposent le plan du § 4.13 et les options recommandées de QB5f-3, QB5f-4 et QB5f-5 : une autre option change F1 et I5. Le statut de la provision totale de I5 reste `jugement_expert` (N6, N7).

**Visa du mainteneur requis** au rang 3b : provision totale de I5 changée, provision totale de I7 nouvelle, ligne `ANC_143_12` nouvelle. Au rang 2b, le changement est validé par `actuary` seul : aucun montant ni verdict.

## 6. Défauts lus

| Défaut | Table, colonne | Traitement au poste `rentes_a_constituer` |
|---|---|---|
| D03a | `assures.date_naissance` | X : unité hors de la population. H `regle` : naissance imputée de `age_entree_d03a` du poste `rentes_en_service` à la date d'entrée en invalidité (`naissance_imputee_d03a()`), code D03a, `jugement_expert` ; paramètre absent : R1. Sans déclaration : refus du bilan |
| D03c | `affiliations.salaire_reference` | règle de l'assiette (B4b, § 4.7) : H, salaire déclaré, code D03c, `jugement_expert` ; refus R2 puis R1 |
| D03e | `evenements.categorie_invalidite` | H seul : catégorie déclarée, code D03e, `jugement_expert` (B5b, erratum `0.1.5` du § 5.2) |
| D07a | `rentes` (S1), `dossiers` (S2a) | H `regle` : fin au décès connu, échus jusqu'au décès, code D07a, `jugement_expert` ; date non déterminée : `parametre_non_determine` (règle de M1311). *Point pour `audit` au rang 3a* : la voie des rentes applique aujourd'hui « mois du décès inclus » (`R/engagement.R:3243-3245`) même sous `prorata_presence`. Pour l'assuré, la règle au jour (M1311, simulateur) est proposée ; l'écart des rentes en service est à mesurer, puis issue si confirmé |
| D02a, D02b, D02c, D10b, D12 | — | par la vue et les exclusions existantes |
| D10d | — | signalement du dictionnaire, inchangé |

**Aucun défaut nouveau, aucune version du dictionnaire.**

## 7. Limites déclarées

- Catégorie à l'arrêté appliquée aux échus antérieurs à un changement de catégorie (QB5f-5 ; F3).
- Revalorisations entre l'entrée et l'arrêté non reconstituées ; assiette non revalorisée entre la survenance et l'entrée.
- Sinistre sorti de l'invalidité sans rente ouverte, et rente éteinte sous l'état payeur : signalés, non valorisés. Sinistre en invalidité sans dossier de la garantie : ni signalé ni valorisé (issue I-2, **#405**).
- Rente `non_ouvert` voisine d'une rente en service dans un même dossier : non valorisée, non signalée.
- Arrérage payé sur une rente non ouverte, ou sur un dossier sans rente : ni détecté ni déduit (#322).
- Contrat individuel (#397) ; part unique de la sécurité sociale (#400).
- 143-12, al. 7 hors du domaine de la v1 ; exclusion emprunteur non codée (B5b, § 8 ; #385).
- Entrée à 61 ans : arrêt hérité (M1330 ; #393).
- Aléa viager non restitué hors de P7 ; v̄ non restitué à part (M1331 ; issue I-1, **#404**).
- #381 sous (a) : rentes d'invalidité dont le sinistre est sorti, à naissance manquante, inchangées (fin par l'âge lue).
- Meilleure estimation en B7. Lois de l'ANC jamais éprouvées en CI (#9).

## 8. Questions au mainteneur (visa 0d)

> *Visa 0d du mainteneur, 19/12/2026 (M1333 à M1347)* : **QB5f-0 visée** (lettre de la `0.1.0`) et **option (a) de QB5f-1 à QB5f-11** ; QB5f-*n* est consignée sous **M(1333 + *n*)** ; écarts au plan 0a acceptés (**M1345**, **M1346**) ; issues I-1 et I-2 créées (**M1347** : #404, #405). Les options retenues sont marquées « **retenue** », les options écartées sont barrées.

| N° | Question | Options (recommandée en premier) | Motif |
|---|---|---|---|
| **QB5f-0** | Lettre de la présente version | **(a) retenue** (M1333), visée : `second_moment`, `moment2_futurs`, `entree_etat`, poste `rentes_a_constituer` de `invalidite`, `rente_invalidite_non_valorisee`, `construite-invalidite-02`, I7, `invalidite_constituer_construite`, cas F1 à F10 et E1 à E12, plans du § 4.13 | précédent de QB5e-0 |
| **QB5f-1** (#381) | Naissance manquante d'une unité sans survie lue | **(a) retenue** (M1334, M1345) noyau admis sous `sans_loi`, erreur interne sinon, IJ en S3 et S4 `exact` sans code, rentes inchangées ; ~~(b) état actuel, limite~~ ; ~~(a2) rentes sorties sans fin par l'âge~~ | statut exact d'une valeur indépendante de la naissance ; aucun couple touché (§ 2.3) ; (a2) cacherait une hypothèse |
| **QB5f-2** (#332) | Agrégation de P7 ; précision | **(a) retenue** (M1335) s2 + v̄, mélange D03a compris, τ = 1e-12 ; ~~(b) mélange réduit à Σ π Var_a (dispersion des âges imputés exclue)~~ | loi de la variance totale ; mélange de l'ADR 0014 ; R1 éducation +0,81 % sous (a), 0 sous (b) |
| **QB5f-3** (#392) | Date de départ des arrérages | **(a) retenue** (M1336) `debut_service` = `entree_etat`, valeur nouvelle, exigée ; ~~(b) mois qui suit l'entrée~~ ; ~~(c) dans le code~~ | règle du simulateur et des rentes ouvertes ; hypothèse déclarée |
| **QB5f-4** | Échus | **(a) retenue** (M1337) dans le poste ; ~~(b) poste `arrerages_echus`~~ | une méthode, une implémentation ; B4b ; point 23 |
| **QB5f-5** | Catégorie | **(a) retenue** (M1338) catégorie à l'arrêté pour toute la rente ; ~~(b) tranches par catégorie~~ | (b) relirait la règle de l'automate (seconde implémentation) ; F3 : 40 662,60 sous (a), 26 815,50 sous (b) |
| **QB5f-6** | Situations hors population | **(a) retenue** (M1339, M1346) sortie sans rente ouverte et rente éteinte : ligne `rente_invalidite_non_valorisee`, limite, issue I-2 (**#405**) ; sans dossier : limite, issue I-2 (**#405**) ; ~~(b) valoriser la sortie en B5f (historique de l'automate)~~ ; ~~(c) ni ligne ni issue~~ | aucun défaut sans traitement déclaré (`docs/exigences.md` § 2) ; (b) hors du plafond |
| **QB5f-7** | Indicateur `invalidite_sans_rente_en_service` | **(a) retenue** (M1340) retiré ; ~~(b) gardé~~ | population désormais valorisée |
| **QB5f-8** | `part_securite_sociale_invalidite` | **(a) retenue** (M1341) paramètre du poste, R1 si besoin, contrôle d'égalité avec celui d'`invalidite_en_attente` quand les deux sont déclarés (précédent de QB4b-5) ; ~~(b) sans contrôle~~ | une même grandeur ne doit pas recevoir deux valeurs dans un plan |
| **QB5f-9** | `age_entree_d03a` | **(a) retenue** (M1342) lu sur le poste `rentes_en_service` (un âge à l'entrée en invalidité) ; ~~(b) paramètre propre~~ | précédent de B5e, § 5.4 |
| **QB5f-10** | Données | **(a) retenue** (M1343) § 5.2 à § 5.5 : base, cas, couple, plans, termes futurs en `0.1.1` (versés : § 5.3, annotation `0.1.1`) ; ~~(b) I5 seule, sans base nouvelle (contraire à M1332)~~ | M1332 |
| **QB5f-11** | Sémantique de `dossiers` | **(a) retenue** (M1344) celle de B4b (code de situation ; saisie ou ouverture) ; ~~(b) état et date de l'automate (M1270)~~ | même méthode, même restitution ; l'entrée se lit à l'échéancier |

## 8 bis. Questions nées de la `0.1.1` (écart à la lettre visée ; **non tranchée**)

| N° | Question | Options (recommandée en premier) | Motif |
|---|---|---|---|
| **QB5f-12** | Décompte des jours futurs de DN11 cité au § 3.1 (« 5 785 jours futurs ») | **(a)** erratum daté en `0.1.2` : **5 876 jours futurs** (2026-01-01 au 2042-02-01 inclus) ; (b) texte laissé en l'état | *mesuré* : `Rscript --vanilla -e 'as.numeric(as.Date("2042-02-01") - as.Date("2026-01-01")) + 1'` rend 5876, et M8 compte 5 876 jours futurs pour F1, copie de N11 ; chiffre descriptif de la mesure, sans effet sur E[V], E[V²], l'écart relatif cité ni aucune valeur en dur ; non appliqué en `0.1.1` (lettre visée) ; ***retenue : (a)***, visa du mainteneur du 19/12/2026 |

## 9. Points pour `architect` et `regulatory`

- **`architect`** :
  - annotation de rang 0 de l'ADR 0014 si 0d retient QB5f-1 (a) : point 4, précondition relâchée sous `sans_loi`, garde d'erreur interne ;
  - en fin de branche :
    - ADR 0014 : points 5 et 31 (colonne `moment2_futurs`, lecteur P7, règle du § 3.4 ; voie P6 de l'assuré ; seule écriture du montant) ;
    - ADR 0010 : poste, `rente_invalidite_non_valorisee`, retrait de `invalidite_sans_rente_en_service`, point 24 ;
    - ADR 0007 : valeur `entree_etat`, paramètres du poste, contrôle d'égalité ;
    - ADR 0011 : base et couple nouveaux, R1, R2, I4 et I5 régénérés.
  - La forme de M1179 n'est pas dépassée : aucun second moment d'unité pondérée ni covariance dans le noyau. Le critère P3 bis, point 6, n'est pas déclenché.
- **`regulatory`** (en aval) :
  - rattachement et 143-12 du poste ; 143-11 ; échus dans le poste (sans effet sur le rattachement, R-2, § 5) ;
  - al. 7 : la lecture du corps des lois n° 51-695 et n° 74-1118 confirmerait la non-applicabilité ; pièce non bloquante.

## 10. Mesures (commandes et sorties)

Environnement : R 4.3.3 ; `git archive 14b2543 | tar -x -C <src>` ; `R CMD INSTALL --no-docs --no-multiarch -l <lib> <src>` ; scripts hors dépôt (répertoire temporaire de la session, non conservé), qui chargent la bibliothèque et sourcent `<src>/tests/references.R`. Tous sont lancés depuis la racine du clone. md5 des scripts : `m1` bf06785b…, `m2` 2db22b16…, `m3` 7f31d03e…, `m4` 64e2db64…, `m5` 722ddc36…, `m6` f9e04874…, `m7` 5b2d31c8….

- **M1** : « A = 2025-12-31 passages (effet<=A): 3 dont saisis<=A: 3 ».
  - SI0018 : passage 2020-08-28, sortie 2024-07-20, DO0136 ouvert le 2020-08-29, RE005, ouverture saisie le 2020-09-06.
  - SI0054 : passage 2022-07-31, aucune sortie, DO0113, RE004, ouverture saisie le 2022-08-02.
  - SI0069 : passage 2023-03-23, sortie 2025-02-17, DO0058, RE001, ouverture saisie le 2023-03-26.
  - Au 2024-12-31 : mêmes lignes, sans sortie de SI0069.
- **M2** : tableau du § 2.3 (I5 : `assures_AT= 8 naissance_NA_AT=1` ; J3, J4 : 1 ; les autres : 0).
- **M3**, R1 :
  - `rente_conjoint` : rentes 5, sous-rentes 0, trimestrielle, `presence_debut_mois`. « s2p=3.81991e+10 mean_var_viager=1.06759e+10 ratio=0.2795 | etp 201704.2662 -> 207665.1378 (2.96%) | et 211836.4937 -> 217519.8808 (2.68%) » ;
  - `rente_education` : rentes 16, sous-rentes 11, « mean_var_viager=2.38419e-07 », motif `variance_ouverture_non_definie`.
- **M3**, R2 :
  - `rente_conjoint` : « s2p=2.04864e+10 mean_var_viager=6.23602e+09 ratio=0.3044 | etp 192290.2517 -> 198277.7098 (3.11%) | et 207938.5128 -> 213487.5510 (2.67%) » ;
  - `rente_education` : sous-rentes 0, « mean_var_viager=4.76837e-07 ».
- **M4** :
  - « poids trouves: 16 sur 16 » ; RR0012 : m = 93 420,657, var = 108 865 890, somme des poids 1 ; autres rentes : var 0 ;
  - prévision (n_u = 7) : + 15 552 270, soit 0,807 % (`Rscript`, M7).
- **M5** (`Rscript --vanilla`, aucun appel à `provie`) :
  - « x = 45 ; l(45, 0..3) = 10000 8900 7921 7050 » ;
  - « échus nominaux (92 jours) = 4600.0000000000 ; avec 1 % (PSAP) = 4646.0000000000 » ;
  - « termes futurs, frais de gestion 1 % compris = 123970.2590902101 » ;
  - « DN11 (poste) = 128616.2590902101 » ;
  - « E[V] = 123970.259090 (énumération 123970.259090) ; E[V^2] = 23305380589.505100 (énumération 23305380589.505096 ; écart relatif 2.22e-16) ; écart-type viager = 89088.469796 ».
- **M6** :
  - « futurs = 123970.2590902102 ; échus = 4646.0000000000 ; total = 128616.2590902102 ; lignes = 394 (échues 6) », statut `exact` ;
  - « entrée à 61 ans : arret = hors_domaine » ;
  - « naissance NA, tous termes échus : erreur interne de provie : vap_rente() : `tranches$date_naissance` manquant ».
- **M7** :
  - I4 : `arrerages_echus` 4989.676712328767, `rentes_en_service` 188188.943469054560, total 193178.620181383332, `exact` ; indicateurs « ANC_143_12/rentes_en_service, borne_loi_maintien/rentes_en_service ».
  - I5 : 4716.7000000000 / 604187.7016137632 / 608904.4016137632, `jugement_expert`, `nombre_dossiers` du total 7 ; 6 lignes d'indicateurs, dont `invalidite_sans_rente_en_service` ; « I5 total + DN11 prévu = 737520.6607039734 » (`somme_montants()`).
- **Jours des échus** (`Rscript --vanilla`) : F1 92, F2 931, F3 671 (sous (b) : 26 550 → 26 815,50), F4 47, F5 184, F6 487, F7 306, F8 31 ; âges à l'entrée F2 48, F3 53, F4 40, F5 47, F6 60, F7 25.
- **Lectures de code** (à `14b2543`) :
  - `R/engagement.R:372-910`, `:2600-3653`, `:3776-4210`, `:4460-4640`, `:4780-4930`, `:4985-5030`, `:5085-5290`, `:5870-6152` ;
  - `R/calculer_provisions.R:75-100`, `:1090-1150` ; `R/plan.R:55-80`, `:486-495`, `:595-640` ; `R/triangle.R:1320-1493` ; `R/donnees.R:557-586` ; `R/simulation.R:1425-1465` ;
  - `inst/extdata/garanties/*.csv` ; `inst/extdata/dictionnaire/colonnes.csv`, `parametres.csv`, `defauts.csv` ;
  - `tests/references.R:1-260` ; `tests/b5b_bases.R` ; `tests/b5b_lois.R:1-60`.
- *Annotation `0.1.1`* — **M8 à M10** (19/12/2026 ; même bibliothèque, installée depuis `14b2543` ; `git diff --stat 14b2543 524e97b` ne touche que la présente spécification, le code mesuré est celui de `524e97b` ; scripts hors dépôt (répertoire temporaire de la session, non conservé) ; md5 : `m8` f094c385…, `m9` 8d91c972…, `m10` f71093e2…) :
  - **M8** (`Rscript --vanilla`, aucun appel à `provie`) : « F1 nai=1980-02-02 x=45 fin=2042-02-02 anc(A)=0 jours echus=92 futurs=5876 | futurs=123970.2590902101 echus=4646.0000000000 total=128616.2590902101 » ; « F2 … x=48 … anc(A)=2 jours echus=931 futurs=4147 | futurs=63655.6836234175 echus=28209.3000000000 total=91864.9836234175 » ; « F3 … x=53 … anc(A)=1 … 671 … 2446 | futurs=94066.0161879574 echus=40662.6000000000 total=134728.6161879574 » ; « F4 … x=40 … 47 … 7689 | futurs=141918.8199091574 echus=2373.5000000000 total=144292.3199091574 » ; « F5 … x=47 … 184 … 5295 | futurs=46901.9462725214 echus=3716.8000000000 total=50618.7462725214 » ; « F6 … x=60 fin=2026-08-20 anc(A)=1 … 487 … 231 | futurs=11134.4796204789 echus=24593.5000000000 total=35727.9796204789 » ; « F7 … x=25 fin=2061-04-10 … 306 … 12883 | futurs=183572.3307548393 echus=15453.0000000000 total=199025.3307548393 » ; « F8 nai=1980-12-01 x=45 fin=2042-12-01 … 31 … 6178 | futurs=125817.0689787850 echus=1565.5000000000 total=127382.5689787850 » ; « somme F1..F8 : futurs=791036.6044373672 echus=121220.2000000000 total=912256.8044373671 » ; « loi x=… : formule = littéraux ? TRUE » pour x = 45, 48, 53, 40, 47, 60, 25. Première exécution : F5 et F8 rendaient NA, le dernier jour dû tombant sur un point de la grille où la formule lisait le pas suivant, hors table ; corrigée avant la sortie citée (point de grille lu sans la loi du pas, règle de M8 de B5b).
  - **M9** (noyau `vap_rente()`) : « F1 … futurs=123970.2590902102 … lignes=394 (echues 6) | ecart rel. futurs=2.22e-16 » ; « F2 … 63655.6836234174 … 336 (echues 62) … -2.44e-15 » ; « F3 … 94066.0161879568 … 206 (echues 44) … -6.77e-15 » ; « F4 … 141918.8199091578 … 510 (echues 4) … 2.44e-15 » ; « F5 … 46901.9462725215 … 360 (echues 12) … 6.66e-16 » ; « F6 … 11134.4796204789 … 48 (echues 32) … -1.11e-15 » ; « F7 … 183572.3307548387 … 868 (echues 20) … -3.66e-15 » ; « F8 nai=1980-12-01 … 125817.0689787850 … 408 (echues 2) … -3.33e-16 » ; « max |ecart rel.| futurs = 6.77e-15 ; somme noyau F1..F8 total = 912256.8044373660 » ; statut `exact` et `hors_axes_lu` FALSE pour les huit ; `arret` NA.
  - **M10** (`calculer_couple()`, I5) : « DN1 invalidite arrerages_echus montant=1565.5000000000 statut=exact » ; « DN1 invalidite rentes_en_service montant=109222.0910269296 statut=exact » ; « prévision I7 total invalidite (F9 noyau + F1..F8 noyau) = 1023044.3954642955 » (`somme_montants()`).
- **Non mesuré** : comportement du code amendé (rangs 1 à 3) ; ~~termes futurs de F2 à F8 (`0.1.1`)~~ (*mesurés en `0.1.1`*, M8 à M10 ; leur valeur dans le couple I7 reste à constater au rang 3b) ; valeurs exactes du rang 2b (prototype au terme) ; motif exact d'E2 ; bruit maximal du § 3.2 sur R1 à R5 ; `donnees$enjeu` de I4 et I5 ; règle D07a des rentes en service sous `prorata_presence`.

## 11. Issues proposées ~~(non créées ; création sur accord du mainteneur)~~ (*créées par la session sur accord du mainteneur, 19/12/2026, M1347* : I-1 = **#404**, I-2 = **#405**)

1. **I-1** (**#404**). **Titre** : « engagement : aléa viager (second moment) non restitué hors de la part de processus des tardifs des rentes ». **Libellés** : `enhancement`, `needs-triage`. **Corps** :
   > *Rédigé par l'agent actuary (IA).*
   > B5f (#332, M1331) code le second moment E[V²] dans le noyau `vap_rente()` (forme de M1179) et le lit dans la seule part de processus du coût moyen des tardifs des rentes (P7, colonnes existantes de `survenances`). L'aléa viager n'est pas restitué pour les rentes en service de conjoint et d'éducation (P5), les rentes d'invalidité en service et à constituer, les indemnités journalières et la provision d'invalidité en attente. La restitution demande une colonne ou un champ nouveau : elle rouvre l'ADR 0014, point 27 (Q-A5, M1022), et l'ADR 0010, point 6 ; c'est un ADR d'architecture (routage § 4.1.3).
   > Règles d'agrégation à spécifier :
   > - indépendance entre dossiers ;
   > - mélange fini pour `passage_pondere` (poids des mois de passage et du terme, complétés de la masse sans passage, de valeur 0) ;
   > - pas de second moment défini pour `ouverture_ponderee`, dont le poids τ est un nombre moyen et non une probabilité ;
   > - corrélation négative entre les indemnités et l'invalidité en attente d'un même sinistre.
   >
   > Effet attendu : aucun montant ; parts de variance nouvelles. Rangement proposé : avec B7 ou avec le jalon de restitution.
2. **I-2** (**#405**). **Titre** : « engagement : rentes d'invalidité non valorisées hors du poste des rentes à constituer (sinistre sorti sans rente ouverte, rente éteinte sous l'état payeur, invalidité sans dossier de la garantie, catégorie des échus) ». **Libellés** : `enhancement`, `needs-triage`. **Corps** :
   > *Rédigé par l'agent actuary (IA).*
   > Le poste `invalidite,rentes_a_constituer` (B5f, #392) valorise les dossiers de la garantie `invalidite` dont le sinistre est en invalidité à l'arrêté sans rente en service. Restent hors de lui :
   > 1. le sinistre sorti de l'invalidité au plus tard à l'arrêté sans rente ouverte : échus jamais payés, PSAP par R343-7, 4°, et 143-10 ; l'automate ne rend pas la date d'entrée en invalidité d'un sinistre sorti ; signalé par la ligne `rente_invalidite_non_valorisee` (sous QB5f-6 (a)) ;
   > 2. la rente éteinte alors que l'automate rend `invalidite` (erratum `0.1.5` (b) de B5b) : incohérence à qualifier (défaut, traitement) ; signalée par la même ligne ;
   > 3. le sinistre en invalidité sans dossier de la garantie `invalidite` : ni valorisé ni signalé ; détection par les dossiers de la garantie liée `incapacite` (lien `passage`) et la version en vigueur à la survenance (règle de D10d) ;
   > 4. les échus antérieurs à un changement de catégorie, valorisés au taux de la catégorie à l'arrêté (QB5f-5 (a)) : tranches par catégorie si l'automate expose l'historique des catégories.
   >
   > Aucun cas dans les couples de référence à l'ouverture (mesure de 0b de B5f). Rangement proposé : lot B5er ou B5br, après B5f ; tableau avant / après et visa si une provision change.

Pas d'issue pour un jeu simulé (§ 5.1), ni pour le point (iii) (§ 4.15).

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 19/12/2026 | Projet de la consultation 0b (`actuary-approfondi`), non visé : #381 (options (a) restreinte et (b)), #332 (forme, règle de P7, couples touchés, tableau prévisionnel), #392 (poste, population, paramètres, date de départ, échus, frais, taux, al. 7, arrêt hérité, restitution, plan), point (iii), base `construite-invalidite-02` et couple I7 (échus et F1 en dur), QB5f-0 à QB5f-11, issues I-1 et I-2. Mesures M1 à M7. Aucun résultat du dépôt changé. |
| `0.1.1` | 19/12/2026 | Visa 0d du mainteneur du 19/12/2026 (**M1333 à M1347**) : QB5f-0 et option (a) de QB5f-1 à QB5f-11, écarts au plan 0a acceptés (M1345, M1346) ; options marquées (§ 8) ; issues I-1 et I-2 créées, **#404** et **#405** (§ 11 ; renvois des § 0, 3.6, 4.3, 7 et 8). Seconde passe de 0b (`actuary-approfondi`), sans réécrire le texte visé : termes futurs des cas F2 à F8 en dur (annotation `0.1.1` du § 5.3 ; poste `rentes_a_constituer` de I7 912 256,8044373671 ; provision totale `invalidite` de I7 prévue ≈ 1 023 044,3954642955, annotation du § 5.6) ; § 8 bis (QB5f-12, décompte des jours futurs cité au § 3.1, **non tranchée**) ; mesures M8 à M10 (§ 0, § 10). Aucun résultat du dépôt changé. |
| `0.1.2` | 19/12/2026 | QB5f-12 (a), décision du mainteneur du 19/12/2026 : erratum du § 3.1, décompte des jours futurs de DN11 (5 785 → 5 876, mesuré) ; aucune valeur changée. Versée par la session. |
| `0.1.3` | 19/12/2026 | QB5f-13 (a), décision du mainteneur du 19/12/2026 : erratum du § 2.2, horloge du noyau construite dès que la naissance est renseignée (contrôles d'invariants gardés ; critère 2 du § 2.4) ; aucune valeur valide changée. Question soulevée par `coder-approfondi` au rang 1, avis d'`actuary`. Versée par la session. |
