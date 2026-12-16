# Spécification de la branche B5e — contrôle passage ≤ maintien et provision d'invalidité en attente (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 16 décembre 2026 (étape 0b de la branche B5e `claude/invalidite-attente`, PR #389, tête `5e210f9` ; périmètre M1278 : #355, #347, #390, #391, #371 ; plan 0a décidé, M1282 à M1286 ; lecture 0r versée en `346ce1a` et `a0ff578`). Mesures : R 4.3.3, `provie` installé par `R CMD INSTALL --no-docs --no-multiarch` dans une bibliothèque hors dépôt, appels directs aux fonctions du package, scripts hors dépôt (§ 10).*
>
> *Statut : **`0.1.1`, visée (0d), sous réserve de P6***. La lettre de la version `0.1.0` (`9e1fabd`) a été **visée par le mainteneur le 16/12/2026** (visa 0d du 16/12/2026, M1291 et suivantes) : QB5e-0 (lettre) et **l'option recommandée de QB5e-1 à QB5e-12**, dont **QB5e-6 (b)** ; les noms (formats, colonnes, usages, méthodes, postes, paramètres, codes d'indicateur) sont **la lettre**. **Réserve** : la lettre d'origine de 143-12 (P6, p. 672) sera fournie par le mainteneur ; le visa vaut sous réserve de P6 ; **aucun code du rang 4 avant sa lecture par `regulatory`** ; M1210 (et QB5e-11) rouverte si sa lettre diffère (§ 5.1). La version `0.1.1` (étape 0b, seconde passe, `actuary`, 16/12/2026) porte les marques du visa (§ 8), les numéros des issues créées (§ 11) et les **valeurs en dur de `construite-attente-01`** (§ 5.16 bis ; mesures M10 à M12, § 10), sans réécrire le texte visé : ajouts marqués « *Annotation `0.1.1`* » ou « *Visa 0d* ». Historique en fin de document.*
>
> *Renvois : feuille de route, § 1.35 (plan 0a, P0 à P5 ; M1276 à M1286 ; M1195, M1202, M1210, M1245 à M1249) ; lecture 0r (`docs/recherche/2026-12-16-lectures-regulatory-b5e-0r.md`) ; ADR 0009, 0011 (point 13), 0014 (points 13 à 19, 28 à 32 et annotations des 10, 12 et 16 décembre 2026) ; recensement de l'arrêt de travail (§ 4.3, § 5.2, § 17) ; spécification de B5 (§ 2.2 à 2.5, § 5, § 7) ; spécification de B5b (§ 2.4 à 2.6, § 5) ; issues #355 (commentaires 7675206630, 7770154444), #347, #390, #391 (commentaire 7766110442), #371. Ce document ne réécrit aucun de ces textes.*
>
> *Résultats modifiés : aucun (document). Prévu : aucun résultat changé aux rangs 1 à 4a (vingt couples `identical()`, hors empreinte du code) ; au rang 4b, poste nouveau de la garantie `incapacite` (M1284) : provision totale `incapacite` de I1, I2 et I3 changée du seul montant du poste nouveau, provision totale nouvelle du couple nouveau, ligne `ANC_143_12` nouvelle par poste, visa du mainteneur (§ 5.18).*
>
> **Aucune valeur des articles 600-2 à 600-4 n'est citée ni employée (M1181).** Les seuls chiffres de loi viennent de la loi vraie fictive de `v1-modeste-08` (`inst/extdata/jeux/v1-modeste-08/loi_vraie.txt`) et des lois fictives des tests. Les constats sur le texte en vigueur sont ceux de la lecture 0r (positions et formes, aucune valeur).

## 0. Objet, sources, mesures

**Objet**, dans l'ordre des rangs (M1282) :
- rang 1, **#355** (circuit 2) : contrainte 8 du format `anc_600_3` face aux hausses d'effectif du texte en vigueur de l'art. 600-3 (§ 2) — options **décrites sans trancher**, décision du mainteneur en 0d ;
- rang 2, **#347** : points hors des axes de la loi de maintien dans `controle_passage_maintien()` ; amendement proposé du § 2.5 de la spécification de B5 (§ 3) ;
- rang 3, **#390** : colonne `usage_part` de `transitions.csv`, usage de nature `passage`, dérivation, appel du contrôle à l'orchestration, restitution (§ 4) ;
- rangs 4a à 4c, **#391** : méthode `passage_pondere`, poste de la provision d'invalidité en attente de la garantie `incapacite` (M1284), confirmation de M1210, masse au terme, base construite `construite-attente-01` (M1285), tableau prévisionnel (§ 5) ;
- **#371** : relevé de numérotation pour le passage de `docwriter` (§ 2.7).

**Hors périmètre** : rentes d'invalidité à constituer (I-c), #332 (second moment), #381, #385, #370 (B5f, M1278) ; meilleure estimation (B7) ; tardifs de l'arrêt de travail (B5d) ; jeu simulé nouveau (M1285).

| N° | Script (hors dépôt) | Objet |
|---|---|---|
| M1 | `m1_pop.R` | population des incapacités en cours de I1 et I2 par le poste `indemnites_journalieres_en_cours` calculé par le package (automate de B5) ; garanties souscrites et paramètres d'invalidité des contrats |
| M2 | `m2_lois.R` (première partie) | lecture de la loi d'invalidité de I4 (`maintien_invalidite_vraie_v1_08`) par `probabilite()` aux âges 59 à 62 |
| M3 | `m2_lois.R` (deuxième partie) | #355 : contrôle passage ≤ maintien face à des hausses posées aux onze positions du texte en vigueur (âges 62 à 66) et à une hausse fictive à l'âge 40 |
| M4 | `m2_lois.R` (troisième partie) | règle de survie et valeur actuelle probable sous une probabilité de rester supérieure à 1 ; refus à l'import |
| M5 | `m2_lois.R` (quatrième partie) | #347 : les trois mesures de l'issue reprises, plus une loi de maintien épuisée |
| M6 | `m3_i3.R` | population de I3 (`construite-arret-01`), garanties et paramètres |
| M7 | `m4_proto.R` | prototype hors package (R base ; tables lues par `probabilite()` seule) de la provision d'invalidité en attente sur I1, I2, I3 |
| M8 | `m5_noyau.R` | appel direct de `vap_rente()` sur une rente fictive qui commence après l'arrêté ; entrée à 61 ans |
| M9 | `m6_recoup.R` | recoupement du prototype M7 contre le noyau (M8) sur une même rente fictive |

## 1. Lecture et conventions

- **Statuts** (E2.25) : exact, asymptotique, approximation numérique, constat de simulation, jugement d'expert. *Vérifié* : mesuré (§ 10) ou lu dans le code ou un texte cité. *Hypothèse* : non mesuré, à mesurer au rang indiqué. *À établir* : point ouvert, sans mesure ni source.
- Dates en fin de journée (`instant_date = fin_journee`). Âge à l'arrêt x : `calculer_age(naissance, date_entree_etat, conventions$age)`, `date_entree_etat` étant la date d'entrée dans l'état `incapacite` rendue par l'automate (survenance d'origine, rechute comprise, QB5-12 (a)).
- **Notation** (tables converties ; aucune valeur construite) : p(x, m) probabilité de rester de l'ancienneté m à m + 1 (600-3 ou loi certifiée de même disposition, `convertir_maintien()`) ; L(x, m) = Π_{j<m} p(x, j), L(x, 0) = 1 ; φ(x, m) = f(x, m) / 10 000, flux de passage du mois m rapporté à l'effectif originel (`convertir_passage()`) ; t_m date d'atteinte de l'ancienneté m (veille de `ajouter_mois(date_entree_etat, m)`, fin de journée, QB5-3 (a)) ; à l'arrêté A, k l'ancienneté entière (t_k ≤ A < t_{k+1}) et s la fraction du pas écoulée (`.pas_fraction()`) ; L(x, A) la survie à A par la règle unique (`survie_effet()`, `conventions$repartition_annee`). T le **terme de la loi de passage** : dernier mois de l'axe `anciennete` de la table de passage + 1 (36 pour `anc_600_4`), lu sur la table, jamais fixé par le code.

## 2. Rang 1 — #355 : contrainte 8 du format `anc_600_3` (circuit 2)

### 2.1 Constat établi (lecture 0r, *vérifié* par `regulatory-approfondi` au fac-similé)

- Le texte en vigueur de l'art. 600-3 est le rectificatif du 3/1/2016 (lignes « 23 ans ou moins » à 64) **complété** par l'art. 62 du règlement ANC n° 2016-12 (lignes 65 et 66) ; il n'est pas réécrit (lecture 0r, R-1).
- L'effectif y **croît** d'un mois au suivant à **onze positions**, et à aucune autre : mois 32 → 33 aux âges 62 à 66 ; 19 → 20 aux âges 63 à 66 ; 26 → 27 aux âges 65 et 66 (lecture 0r, R-2 ; commentaire 7770154444 sur #355). Ce sont des propriétés du texte, non des coquilles de la consolidation.
- Hors contrainte 8, la forme du texte en vigueur entre dans le format `anc_600_3` ; le critère d'arrêt P3 bis, point 2, n'est pas déclenché (lecture 0r, « Conséquence pour les formats »).
- La contrainte 8 (« effectifs non croissants le long d'une ligne », `.controler_anc()`, `R/tables.R:364-365`) refuse la loi à l'import : *mesuré* (M4) sur une loi fictive portant une hausse (62, 32 → 33) : « effectifs croissants ; non croissants attendus le long d'une ligne (colonne m33), ligne 40 ». **Aucun calcul n'est donc possible aujourd'hui sous la loi de 600-3 en vigueur.**

### 2.2 Ce que la hausse fait aux trois lecteurs (mesuré)

Une hausse l(x, m + 1) > l(x, m) donne, après `convertir_maintien()` (`R/tables.R:619`), p(x, m) > 1, soit une probabilité de sortie 1 − p < 0.

| Lecteur | Effet si la cellule p > 1 était lue | Portée sous le texte en vigueur |
|---|---|---|
| (1) branche `maintien` du noyau (`.lire_loi_rente()`, `R/engagement.R:404-419`, rend 1 − p à la règle de survie) | `survie_conditionnelle()` rend une survie conditionnelle **supérieure à 1** (*mesuré*, M4 : q = (−0,02 ; 0,05), origine au 16/01 : 1,009585 ; 0,984968 ; 0,959712) ; `valeur_actuelle_probable()` arrête alors le calcul par une **erreur non classée** (« dates, flux, probabilités ou types de flux invalides », `R/engagement.R:310-312` ; *mesuré*, M4, probabilité 1,01) | **atteinte** : indemnités journalières en cours (AT1) d'un assuré arrêté entre 62 et 66 ans dont la projection traverse un mois de hausse |
| (2) contrôle passage ≤ maintien (`controle_passage_maintien()`, `sortie <- l_m * (1 - p)`, `R/tables.R:1262-1263`) | sortie négative, donc violation signalée à tort si un flux de passage y est positif (*mesuré*, M3 : hausse fictive à l'âge 40, mois 32 : une ligne, `valeur_regle` −0,0016714) | **aucune** : le contrôle ne compare que les âges de la loi de passage (20 à 61, `R/tables.R:1248`) ; *mesuré* (M3) : hausses posées aux onze positions des âges 62 à 66 : **0 ligne** |
| (3) poids de `passage_pondere` (#391, § 5.7 : L(x, A), L(x, T)) | L(x, ·) non monotone ; poids dont la somme peut dépasser la sortie | **aucune** : les poids ne sont lus que pour x ≤ 61, dernier âge de la loi de passage (§ 5.9) |

*Correction de lettre du plan 0a, P0.5* (sans changement de décision) : la hausse ne touche, sous le texte en vigueur, que le premier lecteur ; les deux autres ne seraient atteints que par une loi certifiée portant une hausse à un âge de 20 à 61 ans. Les dépendances #347 → #355 et #390 → #347 (M1282) restent justes au sens « contrôle complet, sur une loi admise ».

### 2.3 Options (~~à trancher par le mainteneur en 0d ; **aucune n'est tranchée ici**~~ ***tranché au visa 0d : (a)***, QB5e-1)

| Option | Ce qu'elle fait | Effet sur la représentation commune (`table_provie`) | Lecteur (1) noyau | Lecteur (2) contrôle | Lecteur (3) poids | Statut, valeur construite |
|---|---|---|---|---|---|---|
| **(a) Lecture hors domaine des transitions croissantes** | la contrainte 8 cesse d'être un refus ; le fichier est admis tel qu'il est publié (empreinte inchangée) ; `convertir_maintien()` rend **NA** (hors domaine) toute p(x, m) > 1, et la `table_provie` porte la liste des positions (`origine$transitions_croissantes`, champ présent seulement s'il n'est pas vide, précédent `origine$borne` de `anc_600_2`) ; une ligne d'indicateur `hausse_loi_maintien` par usage résolu qui en porte (`valeur_retenue` = nombre de positions, `detail` « usage=…;identifiant=…;positions=âge:mois,… », information) | NA, déjà « hors domaine » (ADR 0009, annotation du 3 décembre 2026, M1027 ; QB5-4 (a)) : aucune forme nouvelle de valeur ; un champ d'`origine` facultatif de plus | unité qui traverse une hausse : arrêt **`hors_domaine`** (chemin existant, `probabilite()` attribut `hors_domaine`), identifiant d'arrêt = dossier ; unité dont l'origine de survie est postérieure à la hausse : valorisée sans changement | cellule NA non comparée (âges 62 à 66 non lus de toute façon) ; la ligne `hausse_loi_maintien` tient le signalement | aucun (x ≤ 61) ; pour une loi certifiée à hausse sous 61 ans : unité arrêtée `hors_domaine` | **aucune valeur construite** ; noyau inchangé |
| (b) Refus maintenu (statu quo) | `format_table_inconnu` à l'import | — | — | — | — | la loi en vigueur reste inimportable : l'outil ne recalcule pas AT1 sous 600-3 |
| (c) Sortie nulle déclarée | entrée du plan par usage de nature `maintien` (`tables$<usage>$transition_croissante` ∈ {`hors_domaine`, `sortie_nulle`}, sans défaut, exigée seulement si la table porte une hausse) ; sous `sortie_nulle`, p lue = 1 aux positions croissantes | demande une table dérivée à la résolution (`resoudre_tables()` ou adaptateur), contrat partagé (ADR 0009, point 8 ; ADR 0010, point 15) | unité valorisée, statut `jugement_expert`, ligne d'indicateur | idem (a) | idem (a) | **valeur construite par déclaration** (p = 1 au lieu de la valeur publiée) ; effet : moins de présents après la hausse que le texte n'en publie |
| (d) Admission telle quelle (p > 1) | contrainte 8 supprimée, conversion inchangée | p > 1 dans la représentation : contrat partagé | erreur non classée (lecteur 1, M4) sauf **amendement du noyau** : relève du critère d'arrêt P3 bis, point 4 | violations à tort possibles (M3) | sommes de poids non bornées | **écartée** |
| (e) Correction des cellules (interpolation, report de la cellule voisine) | valeurs corrigées à l'import | — | — | — | — | **écartée** : construit des valeurs (ADR 0009, point 1 ; M1256 : aucune cellule complétée) |

**Recommandation (avis, à viser)** : **(a)**. *Visa 0d* : **(a) retenue** (QB5e-1) ; (b) à (e) écartées. Motifs : la loi en vigueur devient importable et lisible sur tout le domaine où elle est une loi de probabilité ; aucune cellule n'est construite ni corrigée (même règle que la cellule vide de 600-2, QB5-4 (a)) ; aucun amendement du noyau ni de `probabilite()` ; la hausse est signalée à chaque emploi de la table, et l'arrêt d'une unité qui la traverse est visible et nommé. Limite déclarée : un assuré arrêté à 62 ans ou plus dont la projection traverse un mois de hausse arrête le poste des indemnités journalières (arrêt d'unité = arrêt de poste, `R/engagement.R:4282-4288`) ; si un portefeuille réel le rencontre, (c) s'ajoute par une issue, sans rouvrir (a). (b) laisse l'outil sans calcul sous le texte qui fait foi ; (d) et (e) sont écartées pour les motifs du tableau.

### 2.4 Effet attendu sur les vingt couples

**Aucun, sous chaque option** : les lois des couples sont fictives et admises aujourd'hui par la contrainte 8, donc sans hausse ; la conversion d'une loi non croissante est inchangée sous (a) (aucune p > 1, aucun NA ajouté) et la table ne porte pas `origine$transitions_croissantes`. *Hypothèse*, constatée au rang 1 par les batteries : **20 couples `identical()`**, hors empreinte du code (`find tests/reference -mindepth 3 -maxdepth 3 -type d | wc -l` → `20`, *mesuré* le 16/12/2026).

### 2.5 Critères (rang 1, sous l'option retenue)

1. Sous (a) : une loi fictive à hausse aux onze positions du texte (âges 62 à 66) est admise ; les onze p(x, m) concernées sont NA, toutes les autres égales à celles de la même loi sans hausse (`identical()`) ; `origine$transitions_croissantes` porte les onze positions ; ligne `hausse_loi_maintien` à la résolution ; une unité d'indemnités journalières qui traverse une hausse est arrêtée `hors_domaine`, identifiant = dossier ; une unité dont l'origine de survie suit la hausse est valorisée à la même valeur que sous la loi sans hausse.
2. Égalités d'un mois au suivant admises (p = 1), comme aujourd'hui (contrainte stricte, lecture 0r, R-2).
3. `grep` cité : aucune valeur de l'ANC dans `R/`, `tests/`, `inst/` (M1181) ; vingt couples `identical()` ; conformité de `regulatory` au texte en vigueur (en aval, circuit 2).

### 2.6 Pour `architect` et `regulatory`

- `architect` (après 0d) : annotation de l'ADR 0009 (contrainte 8 du format `anc_600_3`, motif de NA nouveau, champ d'origine facultatif) et de l'ADR 0010 (code `hausse_loi_maintien`) ; fiche § 1.35, P0.5 (correction de lettre ci-dessus).
- `regulatory` (en aval) : la lecture « hors domaine des transitions croissantes » applique la loi publiée telle qu'elle est, sans la modifier : à confirmer comme conforme à 143-12 (éléments du calcul, 1.).

### 2.7 #371 (passage de `docwriter`)

La documentation de fond numérote 7 la contrainte que la spécification de B5 numérote 8 (`docs/latex/doc_outil_prov_vie.tex:5341`, renvois l. 5349 et 9466, selon #371). Sous (a), la contrainte « non croissants » cesse d'être un refus : `docwriter` aligne la numérotation et décrit la règle retenue au même endroit (même section que #355). Sans effet sur un résultat.

## 3. Rang 2 — #347 : points non comparés par le contrôle passage ≤ maintien

### 3.1 Constat (mesuré, M5)

Mesures de #347 reprises sur `maintien_fictif_b5` et `passage_fictif_b5` (§ 7.1 de la spécification de B5), flux de passage porté à 5 000 en (40, 25) : loi complète, **1** ligne ; axe des anciennetés de la loi de maintien tronqué à 0:19, **0** ligne et aucune ligne `coherence_passage_maintien_non_comparee` ; loi de maintien commençant à 30 ans, violation à 25 ans, **0** ligne. Le défaut de #347 est confirmé.

**Cas nouveau, relevé ici** : une loi de maintien **épuisée** (l(40, m) = 0 dès m = 30 ; admise par le format : effectifs ≥ 0, non croissants) rend p(40, 29) = 0 puis p(40, m) = NA pour m ≥ 30 (`convertir_maintien()` : « un l(x, m) nul rend hors domaine cette ancienneté et les suivantes ») ; les flux de passage positifs des mois 30 à 35 (5,5 à 4,1 pour 10 000) ne sont **ni comparés ni signalés** (*mesuré*, M5 : 0 ligne). Or la sortie d'une cohorte vide est nulle : c'est une violation de la condition nécessaire, non un point hors du domaine publié.

**Atteignabilité** : avec les formats actuels, l'axe `age` de `anc_600_3` part de 0 (ligne ouverte) et l'axe `anciennete` couvre toujours 0 à 35 (38 colonnes, `formats_tables()`) : les deux cas de #347 ne sont atteignables que par une `table_provie` construite autrement (format futur, loi d'expérience) ou à la main ; le cas des âges au-delà du dernier âge l'est (loi certifiée qui s'arrête avant 61 ans, M1201) ; le cas de la loi épuisée l'est dès aujourd'hui.

### 3.2 Amendement proposé du § 2.5 de la spécification de B5 (texte à verser par annotation datée, sans réécrire le texte visé)

> *Amendement (B5e, #347, visa 0d de B5e ; visé le 16/12/2026, QB5e-2 (a))* :
> - **Points comptés** : tout point (x, m) de la grille du contrôle (âges de la borne ouverte de la loi de passage à son dernier âge, mois de son axe `anciennete`) **hors des axes de la loi de maintien** est compté, par l'attribut `hors_axes` de `probabilite()` lue sous `refus` (seul accès), quelle que soit la cause.
> - **Restitution** : après les lignes de violation, une ligne `coherence_passage_maintien_non_comparee` **par cause non vide**, dans cet ordre : (1) âges au-delà du dernier âge de la loi de maintien — ligne de M1201 inchangée (`detail` « …;ages=a1-a2 ») ; (2) âges avant le premier âge de la loi de maintien (`detail` « …;ages_avant=a1-a2 ») ; (3) anciennetés au-delà de l'axe de la loi de maintien (`detail` « …;anciennetes=m1-m2 »). `valeur_regle` NA, `depassement` NA, `valeur_retenue` = nombre de points (x, m) de la cause ; un point hors de deux axes compte dans les deux lignes (règle d'`indicateur_hors_axes()`).
> - **Loi épuisée** : un point (x, m) où L(x, m) = 0 (une probabilité de rester nulle à une ancienneté antérieure) est **comparé à une sortie nulle** : violation si φ(x, m) > 1e-12 (même tolérance). C'est une conséquence exacte des valeurs publiées (une cohorte vide ne produit aucune sortie), non une valeur construite.
> - Inchangé : une cellule hors domaine **publiée** à l'intérieur des axes (cellule vide d'un tableau, NA d'une transition croissante sous l'option (a) de #355) reste non comparée et non signalée par ce contrôle (domaine de validité publié ; la hausse a sa propre ligne, § 2.3).

Options : **(a) recommandée** (*visa 0d : retenue*, QB5e-2 ; (b) et (c) écartées) : ci-dessus, extension sans changer la lettre de la ligne de M1201 ; (b) une seule ligne totalisée, toutes causes jointes (change la lettre de M1201 et ses tests) ; (c) causes (2) et (3) seulement, sans la loi épuisée (laisse un défaut connu en silence, contre `docs/exigences.md` § 2).

### 3.3 Critères et effet (rang 2)

1. Un cas par cause, valeurs en dur (tables construites à la main, comme l'audit de #347) : axe d'anciennetés tronqué 0:19 → une ligne (3), `valeur_retenue` 42 × 16 = 672 (âges 20 à 61, mois 20 à 35) ; loi de maintien commençant à 30 → une ligne (2), `valeur_retenue` 10 × 36 = 360 ; âges au-delà → ligne de M1201 inchangée ; loi épuisée de M5 → six lignes de violation (mois 30 à 35, `valeur_regle` 0). *Décomptes calculés par l'expression, non par une exécution du code amendé* : à constater au rang 2.
2. Aucune ligne de plus sur `passage_fictif_b5` face à `maintien_fictif_b5` (0 ligne, *mesuré*, M3).
3. Fonction sans appelant à ce rang : vingt couples `identical()`.

## 4. Rang 3 — #390 : colonne `usage_part`, usage de passage, appel du contrôle

### 4.1 Catalogue (contrat partagé, ADR 0014, annotation du 10 décembre 2026, point 19)

- `transitions.csv` : **colonne `usage_part`** ajoutée en dernière position (`COLONNES_CATALOGUE`, `R/garanties.R:17`) ; vide partout sauf : `incapacite,invalidite,maintien_incapacite,mois,age_anciennete,,passage_invalidite`.
- `usages_tables.csv` : `incapacite,passage_invalidite,passage,age;anciennete,FALSE` (nature `passage` déjà dans `.NATURES_TABLE`, `R/garanties.R:74` ; absence non admise : M1194, ADR 0009, point 7).
- Nom de l'usage : **`passage_invalidite`** (proposé par le plan 0a ; lettre au visa 0d, QB5e-3 (a)).

### 4.2 Contrôles au chargement (`.valider_catalogue()`, refus `catalogue_invalide`, colonne `usage_part`)

1. `usage_part` vide ou usage de `usages_tables.csv` ;
2. sa nature dans une liste fermée **`.NATURES_PART`** = `passage` ;
3. la transition porte un usage porté par **au moins deux transitions depuis le même état** (loi non décomposée, ADR 0014, point 19, précision 2) : une part n'a de sens que pour une loi qui ne décompose pas ses sorties ;
4. un usage de part n'est pas aussi un `usage` d'une transition (il ne donne pas une loi de sortie, mais la part d'une cause).

### 4.3 Dérivation (point 13 de l'ADR 0014)

- `lois_garantie()` (`R/garanties.R:479`) **inchangée** : elle rend les usages de la colonne `usage`, non `usage_part` ; un plan réduit aux indemnités journalières ne déclare donc pas la loi de passage (annotation du 10 décembre 2026, point 19).
- Fonction nouvelle, sans point, dans `garanties` : **`parts_garantie(catalogue, garantie)`**, seule lecture de la colonne : une ligne par transition partant d'un état payeur de la garantie et portant une `usage_part` (`etat`, `vers`, `usage`, `usage_part`, `pas` de la transition), lue par `plan`, par l'orchestration et par `engagement`.
- Liste unique **`METHODES_PART`** (sans point, `R/garanties.R`, à côté de `METHODES_ANC_143_12`) = `passage_pondere` : méthodes qui lisent la part ; `.v_tables()` (`R/plan.R:733`) et `.usages_poste()` (`R/calculer_provisions.R:338`) n'exigent l'usage de part que pour un poste dont la méthode est de cette liste.
- **Pas de l'usage de part** : celui de la transition qui le porte (ici `mois`) ; `.usages_exiges()` le transmet à `resoudre_tables()`, qui refuse `plan_invalide` une table de passage d'un autre pas (contrôle d'admission de M1266 étendu à l'usage de part ; aujourd'hui l'usage n'ayant pas de transition, son pas serait NA et non contrôlé).

### 4.4 Appel, classement, restitution

- **Lieu** : `calculer_provisions()`, juste après `resoudre_tables()` (`R/calculer_provisions.R:129`), lieu de QB5-6 (a) (M1195 amendée par M1245) ; `tables` ne lit pas le catalogue (graphe des modules).
- **Condition** : pour chaque garantie g du périmètre et chaque ligne de `parts_garantie(g)` dont l'`usage` et l'`usage_part` sont tous deux parmi les tables résolues (donc exigés par un poste du plan) : **un appel** `controle_passage_maintien(tables[[usage]], tables[[usage_part]], usage, usage_part, g, poste)`. Aucun plan existant n'exige l'usage de part avant le rang 4b : aucun appel.
- **Poste de restitution** : le premier poste de g, dans l'ordre de `postes.csv`, déclaré au plan sous une méthode de `METHODES_PART` (un seul en B5e) ; les lignes sont restituées une fois par couple (garantie, usage de part), avec les indicateurs de ce poste, avant les siennes.
- **Classement** : **signalement**, jamais un refus ni un arrêt (spécification de B5, § 2.5) ; le contrôle unique d'admission reste `resoudre_tables()` (ADR 0014, point 15) : le contrôle de cohérence n'est pas une condition d'admission, il éprouve l'hypothèse déclarée du lien des cohortes (§ 4.5). Une violation ne change pas le statut du poste lecteur, déjà `jugement_expert` (§ 5.11) ; elle est lisible dans `indicateurs`.
- Sous l'option (a) de #355, la ligne `hausse_loi_maintien` (§ 2.3) est restituée au même lieu, par la même règle de poste, pour toute table de nature `maintien` résolue qui en porte (poste : premier poste lecteur de l'usage dans l'ordre de `postes.csv`).

### 4.5 Plan : convention du lien des cohortes

Entrée de la table de l'usage de part : `tables$passage_invalidite` = (`identifiant`, `empreinte`, `statut`, `hors_axes`, **`convention_cohorte`**), `convention_cohorte` dans une liste fermée à une valeur en v1, **`cohorte_originelle_maintien`** (« le flux de passage est rapporté à la cohorte originelle de la loi de maintien de la transition qui le porte », recensement, § 4.3), **sans valeur par défaut**, exigée avec la table. C'est la « déclaration du plan » du troisième cas du point 19 (annotation du 10 décembre 2026) ; sans elle, refus `plan_incomplet`. La fiche la restitue.

### 4.6 Critères et effet (rang 3)

1. Refus classé de chaque contrôle du § 4.2 (copie altérée du catalogue, `.lire_catalogue()`).
2. Plan déclarant la loi de passage (copie du catalogue au poste de `METHODES_PART`, rang 4a, ou plan de test) : contrôle appelé **une fois** par couple (garantie, usage de part) (`trace()` du nombre d'appels), lignes restituées sous le poste lecteur ; plan sans usage de part : aucun appel.
3. Table de passage au pas `an` sous `passage_invalidite` : `plan_invalide`.
4. Vingt couples `identical()` hors empreinte du code (*hypothèse* : aucun plan n'exige l'usage ; à constater).

## 5. Rangs 4a à 4c — #391 : provision d'invalidité en attente

### 5.1 Confirmation de M1210 (loi de passage certifiée)

**Avis : M1210 est confirmée** (lecture (a) : l'admission par l'art. 143-12, éléments du calcul, 1., d'une loi de maintien établie par l'entreprise et certifiée par un actuaire indépendant agréé couvre la loi de passage de l'art. 600-4).

- *Texte* (lecture de `regulatory`, *vérifié sur la consolidation*, recueil ANC 2025, p. 26 ; lecture 0r, R-4) : le 1. des éléments du calcul nomme « lois de maintien en invalidité et en incapacité de travail » les trois articles 600-2, 600-3 et 600-4, et la dérogation reprend « une loi de maintien ». Aucun texte modificatif lu (2016-12, 2018-08 au JO ; 2019-07 en XML JORF ; 2020-11, 2023-04 en version ANC) ne touche ces passages (lecture 0r, R-4).
- *Motif actuariel* : la loi de passage est la décomposition, par la cause « passage », des sorties de la loi de maintien en incapacité ; les deux ne valent ensemble que sous le lien des cohortes (§ 4.5), dont le contrôle passage ≤ maintien éprouve une condition nécessaire. Sous la lecture (b), une entreprise dont la loi de maintien certifiée remplace 600-3 devrait garder 600-4 rapportée à une autre cohorte : le lien des cohortes, déjà non écrit par le texte, ne tiendrait plus que par hasard, et la provision d'invalidité en attente mêlerait deux expériences. La lecture (a) est la seule qui garde une décomposition cohérente ; (b) s'appuie sur l'intitulé de l'annexe (« Probabilités de passage »), non sur la lettre de 143-12.
- **Statut déclaré** : interprétation retenue par le mainteneur (M1210), confirmée par `actuary` sur le motif ci-dessus, **adossée à la consolidation pour la lettre de 143-12** : la lettre d'origine au JO (P6, p. 672, JO n° 0302 du 30/12/2015, texte n° 139) **n'est pas lue** à la date de la présente version ; elle le sera avant 0d (décision du mainteneur du 16/12/2026). Si P6 portait une lettre différente pour le 1. ou la dérogation, la confirmation serait rouverte avant tout code du rang 4.
  > *Visa 0d (16/12/2026)* : QB5e-11 (a) retenue ; P6 n'était pas lue au visa : le visa vaut **sous réserve de P6** (pièce fournie par le mainteneur) ; **aucun code du rang 4 avant sa lecture par `regulatory`** ; M1210 et QB5e-11 rouvertes si sa lettre diffère. Statut déclaré inchangé à la date de la `0.1.1` : P6 non lue.
- *Effet sur le code* : aucun refus d'une table de passage au statut `certifiee` (`STATUTS_TABLE`, inchangé) ; le statut de chaque table est restitué dans la fiche (existant).

### 5.2 Rattachement, garantie, nom

- **Garantie `incapacite`** (M1284 ; recensement, § 0.2, AT2) ; **rattachement `psap_arret_travail`** (lecture 0r, R-5 : art. 143-12, provisions, 1., « majorées des provisions dites pour rentes en attente » ; R343-7, 4°, *vérifié* sur LEGI) : aucune valeur nouvelle de la liste fermée.
- Nom du poste (lettre au visa 0d, QB5e-4 (a)) : **`invalidite_en_attente`** (`CONTEXT.md`, « Poste » et « Provision d'invalidité en attente » ; « rentes en attente » n'est employé qu'en citation). Méthode : **`passage_pondere`** (recensement, § 5.2 ; ADR 0014, point 31).
- **Référentiel** : comptes sociaux seuls, même règle que les postes d'indemnités et de rentes (`.REFERENTIEL_RENTE`, `R/engagement.R:2486`) ; meilleure estimation en B7 (précédent M1262).

### 5.3 Catalogue (rangs 4a et 4b)

- Rang 4a : `passage_pondere` ajoutée à `METHODES_CATALOGUE` (`R/garanties.R:44`), à `METHODES_PART` (§ 4.3) et à `METHODES_ANC_143_12` (`R/garanties.R:55` ; 143-12, éléments du calcul, 2., vise le taux des provisions de 143-12 (provisions, 1.), rentes en attente comprises) ; branche du `switch()` de `calculer_engagement()` (`R/engagement.R:2099-2106`) ; **`liens.csv`** : `incapacite,invalidite,passage` (valeur `passage` déjà dans `.LIENS`, `R/garanties.R:104` : aucune valeur nouvelle de liste fermée ; forme du lien au plan : `.v_vide()`, exigée seulement quand les deux garanties sont au périmètre, `R/plan.R:1291-1300` ; aucun plan des couples ne les porte ensemble, *hypothèse* par `grep`). **Aucune ligne de `postes.csv`** (P1, rang 4a) ; tests sur une copie altérée du catalogue.
- Rang 4b : `postes.csv` : `incapacite,invalidite_en_attente,engagement,dossiers,,,psap_arret_travail,TRUE,passage_pondere,` ; `lectures.csv` : colonnes du poste des indemnités plus celles de la garantie liée (`garanties_souscrites`, `parametres` dont `categorie_invalidite`, `affiliations.salaire_reference`), arrêtées par `coder`, contrôlées par `audit`.
- Le lien `passage` est le seul moyen par lequel l'adaptateur atteint la garantie `invalidite` : **aucun nom de garantie dans le code** (ADR 0014, point 10 ; risque r6 du plan).

### 5.4 Population

- Unités : dossiers de la garantie (`incapacite`) dont le sinistre est, selon l'automate (`etats_a_date()`), dans l'état **`incapacite`** à l'arrêté : situations S1, S1s, S2 (franchise comprise, D-AT1 (a), M1184), S3 de la spécification de B5 (§ 5.2). Exclus : S4 (sorti de l'incapacité avec échus) et tout sinistre dans un autre état (l'invalidité relève des rentes en service et à constituer : aucun double compte, recensement, § 5.5).
- **Même population, mêmes exclusions et mêmes arrêts que le poste des indemnités journalières** (dossiers exclus, couverture exclue, D05, unités non déterminées arrêtées `parametre_non_determine`), lus par **une seule implémentation** : la construction de la population et des données d'état de `.engagement_indemnites()` (`R/engagement.R:4289-4365`) est extraite dans une fonction de la famille appelée par les deux adaptateurs, **sans changer le poste des indemnités** (critère P3 bis, point 5 : AT1 de I1 à I3 `identical()`).
- Paramètres d'état lus sur le poste `vap_indemnites_journalieres` de la même garantie (par la méthode, `.poste_methode()`, `R/engagement.R:2557`), sans entrée nouvelle : `anciennete_rechute` (origine de l'ancienneté) et `age_entree_d03a` (D03a de l'assuré, #356) ; une seule déclaration, un seul âge à l'arrêt pour les deux postes.
- **Sinistre sans garantie liée** : contrat sans version de la garantie liée en vigueur à la survenance (§ 5.5) : **hors population** du poste, une ligne d'indicateur `garantie_liee_absente` par unité (`detail` « id_dossier=…;lien=passage », information) ; ce n'est pas un défaut de données (le contrat ne garantit pas l'invalidité). D10d reste le signalement du dictionnaire pour un passage observé sans garantie.

### 5.5 Lecture de la garantie liée

- Version de la garantie liée (lien `passage` de `liens.csv`) **en vigueur à la survenance, de même contrat et de même collège** que la garantie souscrite du dossier : **règle de D10d** (`.verdict_d10d()`, `R/donnees.R:6784`, « version invalidite en vigueur à la survenance de même (contrat, collège) que la garantie du dossier »), une seule implémentation partagée (forme à arrêter par `coder`, contrôlée par `audit`). Plusieurs versions ou version non déterminée : `parametre_non_determine`.
- Paramètres lus : `taux_rente` par `categorie_invalidite` (`parametres.csv:24`), `age_fin_service` (`:25`), `periodicite_prestation`, `terme_prestation`, `regle_complement` de la version liée.
- Lecture de texte pour `regulatory` (en aval) : que la rente d'une invalidité qui suit une incapacité survenue pendant le contrat soit due par la garantie en vigueur à la survenance de l'arrêt est une *hypothèse* d'`actuary` ; son fondement (loi n° 89-1009, art. 7, pour les garanties collectives) est à lire, non tranché ici.

### 5.6 Rentes fictives (adaptateur ; noyau inchangé)

Pour chaque unité, **une rente fictive par mois de passage** m = k, k + 1, …, T − 1 **et une au terme** (P0.1 du plan ; au plus T + 1 = 37 par unité) :
- état `invalidite` (état d'arrivée de la transition qui porte la part, lu sur `parts_garantie()`), lois de cet état par `lois_garantie()` de la garantie liée (`maintien_invalidite`, horloge `anciennete an`) : **une seule loi par rente**, la limite « même horloge » (point 18) n'est pas atteinte ;
- **date de passage** d_m (fin de journée) : mois m > k : selon `date_passage_mois` (QB5e-7) : `debut_mois` t_m, `milieu_mois` t_m + ⌊(t_{m+1} − t_m)/2⌋, `fin_mois` t_{m+1} ; mois en cours k : même règle sur l'intervalle restant [A, t_{k+1}] ; terme : t_T ;
- `date_entree_etat` = `origine_survie` = d_m ; `debut` = d_m + 1 (le jour du passage est le dernier jour d'incapacité ; M8 a été mesuré avec `debut` = d_m, la variante d_m + 1 est *à constater* au rang 4a) ; `fin` = date d'atteinte de `age_fin_service` (`.date_fin_service()`, `R/engagement.R:2551`, partagée), ou fin de contrat sous `conventions$contrat_individuel_termine` = `fin_contrat` (`.contrat_individuel_termine()`, `:4784`, un seul appel pour l'unité) ;
- **montant annuel** = `salaire_reference` × Σ_c π_c `taux_rente`[c], π la répartition déclarée (QB5e-8), assiette par `.assiette_affiliation()` (`:1609`, seule recherche ; D03c lu), sans revalorisation entre la survenance et le passage (limite déclarée ; règle du simulateur, recensement, M4) ; une seule rente par mois au montant moyen : **résultat exact** pour l'espérance (linéarité ; aucune autre grandeur ne dépend de la catégorie) ; π_c = 0 : `taux_rente`[c] n'est pas lu ; π_c > 0 sans paramètre : `parametre_non_determine` ;
- sous `regle_complement` = `deduction_securite_sociale` de la version liée : montant diminué de `part_securite_sociale_invalidite` × `salaire_reference` (part déclarée, § 5.12), unité `jugement_expert` ;
- `periodicite`, `terme` de la version liée ; `regle_presence` = `prorata_presence` (QB5b-11 (a) : état payeur d'individu `assure`) ;
- **aucun terme dû** (d_m + 1 ≥ `fin`) : rente non construite, son poids n'est pas lu (§ 5.9).

*Mesuré* (M8) : `vap_rente()` valorise sans erreur une rente fictive qui commence après l'arrêté (passage le 2027-06-16, `date_entree_etat` = `origine_survie` = `debut`, loi de I4) : `arret` NA, statut `exact`, 40 termes, aucun échu, première probabilité 0,9992002045. **Aucun amendement du noyau ni de son interface n'est requis** (critère d'arrêt P3 bis, point 4, non déclenché).

### 5.7 Poids (règle unique de la fraction de pas)

Pour l'unité d'âge à l'arrêt x, d'ancienneté (k, s) à l'arrêté :
- L(x, A) = `survie_effet()` sur la grille (t_0, …, t_T) des anciennetés de l'unité, probabilités de sortie 1 − p(x, ·) lues par `probabilite()` ;
- **mois m > k** : w_m = φ(x, m) / L(x, A) ;
- **mois en cours k** : w_k = φ(x, k) × ρ_k / L(x, A), avec ρ_k = (L(x, A)/L(x, k) − p(x, k)) / (1 − p(x, k)), part des sorties du mois k postérieures à A ; si p(x, k) = 1, ρ_k = 1 − s (prolongement continu, limite exacte sous les deux conventions), s lu par `.pas_fraction()` ; sous `uniforme`, ρ_k = 1 − s exactement ;
- **terme** : w_T = π_T × L(x, T) / L(x, A), π_T = `part_passage_terme` (QB5e-5) ;
- chaque rente fictive valorisée par le noyau, puis ses lignes multipliées par son poids par **`.ponderer_lignes()`** (`R/engagement.R:1584`), aide unique ; la valeur de l'unité est la somme ; frais de gestion sur les lignes futures (règle du noyau).

*Statut* : **résultat exact** sous les hypothèses déclarées (lien des cohortes, § 4.5 ; proportion constante des causes de sortie dans un mois, qui donne ρ_k ; date de passage dans le mois ; π_T ; indépendance de la loi d'invalidité vis-à-vis du passé en incapacité). Sous le lien des cohortes et un contrôle passage ≤ maintien sans violation, Σ_m w_m + w_T ≤ 1 (*résultat exact* : passages ≤ sorties, présents au terme ≤ L(x, T)). Le poids est un **scalaire constant par rente** : aucune pondération dépendante du temps n'entre dans le noyau (annotation du 6 décembre 2026 non déclenchée). Aucune seconde règle de fraction de pas : L(x, A) et s sont lus par `survie_effet()` et `.pas_fraction()` seules (point 17).

*Ordre de grandeur* (M7, loi vraie de `-08`) : P(passage avant le terme | présent à A) de 0,0097 (DO0092, ancienneté 33,5 mois) à 0,0599 (DO0030) ; P(présent au terme) × π_T de 0,0507 à 0,6388 (π_T = 0,7).

### 5.8 Sort de la masse l(x, T) au terme (R-AT1 ; décision 0d)

- **Aucun texte ne le fixe** : ni les en-têtes de 600-3 et 600-4 (P2), ni les art. 62 à 64 de 2016-12, ni 2018-08 (lecture 0r, R-3, *non trouvé*). Constat de forme de `regulatory`, sans texte qui l'explique : la colonne du mois 35 de 600-4 est nettement plus forte que ses voisines, et l(x, 36) de 600-3 chute nettement sans devenir nul. Lecture actuarielle (*hypothèse*, non vérifiable sans valeurs) : 600-4 compterait déjà au mois 35 une part des reconnaissances à trois ans ; sous le lien des cohortes, ces passages ne font pas partie de l(x, 36), et le sort des présents à 36 mois reste ouvert.
- **Effet mesuré** (M7, prototype, I1) : π_T = 0 : **38 756,91** ; π_T = 0,7 (loi vraie) : **176 984,43** ; π_T = 1 : **236 224,8** : la masse au terme fait l'ordre de grandeur du poste (risque r3 du plan).
- Options :
  - **(a) recommandée** (*visa 0d : retenue*, QB5e-5 ; (b), (c), (d) écartées) : **part déclarée** π_T ∈ [0, 1], paramètre `part_passage_terme` du poste, **sans valeur par défaut**, `jugement_expert`, restituée dans la fiche ; la date de passage au terme est t_T ; π_T = 0 et π_T = 1 sont les bornes de la sensibilité ;
  - (b) π_T = 1 dans le code (prudent) : hypothèse cachée dans le code, contraire à la règle « toute hypothèse est déclarée » ;
  - (c) π_T = 0 dans le code (« 600-4 est complète ») : idem, et non prudent si la lecture du constat de forme est fausse ;
  - (d) masse au terme écartée sans paramètre : déjà écartée par le recensement (§ 5.2 : « une méthode qui l'oublierait serait gravement en défaut »).
- *Mesure suggérée avant 0d* (hors dépôt, aucune valeur imprimée, sur l'extrait du texte en vigueur, comme M5 de B5b) : pour chaque âge, booléens et décomptes comparant f(x, 35) à l(x, 35) − l(x, 36) ; elle éclairerait le choix de π_T sous les lois de l'ANC, sans le trancher.

### 5.9 Bords : points hors des axes, hors domaine, horizon

1. **Lecture utile seulement** : les lois de passage et de maintien en incapacité ne sont lues que pour les mois de passage dont la rente fictive a au moins un terme dû (§ 5.6) ; une unité sans tel mois vaut 0 sans lecture ni arrêt (cas DI11 de I3 : 67 ans à l'arrêt, *mesuré*, M6, M7).
2. **Âge à l'arrêt au-delà du dernier âge de la loi de passage** (61 pour `anc_600_4`) ou de la loi de maintien, avec un terme dû : point hors des axes, traité selon `hors_axes` déclaré pour l'usage (#107) : `refus` → arrêt `hors_axes` ; `derniere_valeur` → ligne `hors_axes_derniere_valeur`, statut abaissé. Âge sous la borne ouverte : ligne ouverte (valeur publiée, `.ligne_ouverte()`).
3. **Ancienneté à l'arrêté au moins égale au terme** (k ≥ T) : hors des axes des deux tables : même traitement (arrêt sous `refus`) ; aucun cas dans les couples (ancienneté maximale 33,54 mois, *mesuré*, M1).
4. **L(x, A) = 0** : unité arrêtée `hors_domaine` (la loi ne donne aucune loi conditionnelle) ; impossible sous une loi sans effectif nul.
5. **Entrée de la rente fictive hors domaine de la loi d'invalidité** (QB5e-6) : sous la forme du texte en vigueur de 600-2, la ligne 61 n'a que l'année 0 (spécification de B5b, § 2.1) : une rente fictive d'entrée à 61 ans qui a un terme dû lit p(61, 0), non publiée. *Mesuré* : p(61, 0) = NA hors domaine sous la loi de I4 (M2) ; `vap_rente()` arrête la rente `hors_domaine` (M8, DO0030 au milieu du mois 35). Sous la lettre de QB5b-4 (a), l'arrêt de l'unité arrête le poste : **I1** (DO0030 : 58 ans à l'arrêt, 61 ans au mois 35 et au terme) et **I3** (DI10 : 61 ans à l'arrêt) seraient **arrêtés** ; I2 ne l'est pas (*mesuré*, M7). Options :
   - (a) arrêt, lettre de QB5b-4 (a) : cohérent avec les rentes en service, mais le poste est inutilisable pour tout portefeuille qui compte un arrêt de travail à partir de 58 ans environ ;
   - **(b) recommandée** (*visa 0d : retenue*, QB5e-6 ; (a) et (c) écartées) : entrée du poste `entree_hors_domaine` ∈ {`arret`, `survie_certaine`}, **sans défaut**, exigée seulement si une rente fictive est concernée (refus `plan_incomplet` de lecture, rang R1, précédent `age_entree_d03a`) ; sous `survie_certaine`, la rente est valorisée en **service certain** jusqu'à sa fin déterministe (le noyau l'admet sans amendement : `lois` vide, « service certain », documentation de `vap_rente()`), statut `jugement_expert`, une ligne `entree_hors_domaine_maintien` par rente concernée (`detail` « id_dossier=…;mois=m;age_entree=y;hypothese=… ») ; **prudent** en comptes sociaux (survie ≥ toute loi) ; enjeu : moins d'une année d'arrérages par rente (fin à 62 ans) ;
   - (c) valeur nulle : non prudent, écartée.
   Motif de (b) : la rente fictive n'est pas une rente observée ; la survie certaine sur moins d'un an ne construit pas une cellule de 600-2, elle déclare une hypothèse bornée ; l'écart à QB5b-4 (a) pour les rentes en service est signalé (issue proposée, § 11 ; *créée : #393*).
6. **Cellule hors domaine au-delà de l'entrée** (entrée avant 20 ans et ancienneté ≥ 20, QB5b-5 (a) ; cellule « 63 », QB5b-12 (a)) : arrêt `hors_domaine`, lettre de B5b, inchangée ; aucun cas dans les couples (âges à l'arrêt ≥ 35 ans hors DI11, *mesuré*, M1, M6).

### 5.10 Revalorisation, frais, taux, 143-12

- Revalorisation de la rente fictive : nœud **`revalorisation$rentes$invalidite`** de la garantie liée (QB5e-10 ; validateur partagé, M1197), exigé quand le plan déclare `passage_pondere`, même si la garantie liée n'est pas au périmètre ; ancre : date de passage (`date_effet_montant` = d_m).
- Frais : `frais$incapacite$invalidite_en_attente$comptes_sociaux$taux_chargement_gestion` (double ≥ 0, 143-11 ; seules des lignes futures) ; `taux_chargement_psap` non lu (aucun échu).
- Taux : `taux$incapacite$invalidite_en_attente$comptes_sociaux` (double ; `taux_tarif` refusé, comme les indemnités) ; ligne **`ANC_143_12`** pour le poste (`METHODES_ANC_143_12`), une ligne pour tout le poste, même arrêté.

### 5.11 Statut, arrêts, restitution

- Statut de chaque rente fictive : `exact` dans le noyau (deuxième cas du point 19, 600-2 seule), **abaissé à `jugement_expert`** par l'adaptateur (troisième cas porté par le poids, D-AT2 (a), M1185) par `statut_le_plus_faible()` seule ; abaissements de l'unité : D03a, D03c, contrat individuel terminé, `survie_certaine`, déduction de la sécurité sociale, point lu sous `derniere_valeur`. **Le statut du total `incapacite` de I1 et I2 passe d'`exact` à `jugement_expert`** (changement à porter au tableau avant / après).
- Arrêts, dans l'ordre : ceux de la population commune (§ 5.4), puis `parametre_non_determine` (garantie liée ambiguë, paramètre absent, assiette inconnue sans D03c), puis ceux du noyau (`hors_domaine`, `hors_axes`), puis les refus de lecture R1 différés (`age_entree_d03a`, `contrat_individuel_termine`, `entree_hors_domaine`, `part_securite_sociale_invalidite`).
- Table **`dossiers`** : une ligne par unité ; `etat` = `incapacite`, `date_entree_etat` = date d'entrée de l'automate (comme le poste des indemnités, M1270) ; `montant` = valeur de l'unité.
- **`echeanciers`** : les lignes pondérées de toutes les rentes fictives sous la clé du dossier (ADR 0014, point 27, lettre inchangée ; limite déclarée : rentes d'un dossier non distinguées).
- **`indicateurs`** : `ANC_143_12` ; `coherence_passage_maintien` et, sous (a) de #355, `hausse_loi_maintien` (orchestration, § 4.4) ; `garantie_liee_absente` ; `entree_hors_domaine_maintien` ; `contrat_individuel_termine` (#368) ; `hors_axes_derniere_valeur` (noyau). Codes nouveaux à matérialiser à l'ADR 0010 par `architect` en fin de branche.
- `nombre_dossiers` de la cellule `total` : un dossier présent dans les deux postes y compte une fois (ADR 0014, point 25, Q-A2 (b)) : **inchangé** pour I1 à I3 (*hypothèse* : la population du poste nouveau est incluse dans celle des indemnités ; à constater au rang 4b).

### 5.12 Plan (exigences tirées de la méthode, sans valeur par défaut ; ADR 0014, point 28)

| Chemin | Valeurs | I1, I2 (`v1-modeste-08`) | I3 (`construite-arret-01`) | Couple nouveau (`construite-attente-01`) |
|---|---|---|---|---|
| `postes$incapacite$invalidite_en_attente$methode` | `passage_pondere` | idem | idem | idem |
| `…$parametres$origine_survie` | `arrete` (`.ORIGINES_SURVIE`) | `arrete` | `arrete` | `arrete` |
| `…$parametres$date_passage_mois` | `debut_mois`, `milieu_mois`, `fin_mois` | `milieu_mois` | `milieu_mois` | `milieu_mois` |
| `…$parametres$part_passage_terme` | réel ∈ [0, 1] | 0,7 (loi vraie) | 0,5 | 0,5 |
| `…$parametres$repartition_categories` | liste nommée par `categorie_invalidite` du dictionnaire (`cat1`, `cat2`, `cat3`), réels ∈ [0, 1], somme 1 à 1e-12 près, canonisée | (0,3 ; 0,65 ; 0,05) (loi vraie, `loi_vraie.txt`, « categories ») | (0,3 ; 0,65 ; 0,05) | (0,4 ; 0,6 ; 0) |
| `…$parametres$entree_hors_domaine` | `arret`, `survie_certaine` ; exigée si une rente est concernée | `survie_certaine` | `survie_certaine` | `survie_certaine` (bases d'essai : `arret`) |
| `…$parametres$part_securite_sociale_invalidite` | réel ∈ [0, 1] ; exigée si une unité relève d'une version liée sous déduction | absent | absent | absent (base d'essai : 0,3) |
| `tables$passage_invalidite` | identifiant, empreinte, statut, `hors_axes`, `convention_cohorte` | `passage_vraie_v1_08`, `refus`, `cohorte_originelle_maintien` | `passage_fictif_b5`, `refus`, idem | `passage_fictif_b5e`, `refus`, idem |
| `tables$maintien_invalidite` | entrée existante | `maintien_invalidite_vraie_v1_08`, `refus` | `maintien_invalidite_fictif_b5b`, `refus` | idem I3 |
| `taux$incapacite$invalidite_en_attente$comptes_sociaux` | double | 0,015 | 0,025 (dépassement de 143-12 signalé, comme le poste des indemnités) | 0,015 |
| `frais$incapacite$invalidite_en_attente$comptes_sociaux$taux_chargement_gestion` | double ≥ 0 | 0,01 | 0,01 | 0,01 |
| `revalorisation$rentes$invalidite` | nœud existant | `palier_1er_janvier`, 0, 0 | `palier_1er_janvier`, 0,01, 0,01 | idem I3 |
| `tables$serie_tme$fin_fenetre_143_12` | existante | inchangée | inchangée | `mois_clos_arrete` |

Valeurs des plans : proposées, visées au rang 4b (précédent de QB5-16, M1199). Les entrées du poste des indemnités de I1 à I3 sont **inchangées** (P3 bis, point 5).

> *Annotation `0.1.1`* : QB5e-12 (a) a visé en 0d les valeurs de plans du présent tableau ; les provisions totales qui en résultent restent au visa du mainteneur au rang 4b (§ 5.18). La table `tables$maintien_incapacite` du couple I6, que le tableau ne cite pas (elle est exigée par le poste des indemnités du couple, § 5.16), est lue dans les mesures M10 et M11 comme celle de I3, **`maintien_fictif_b5`** (`refus`) : `passage_fictif_b5e` dérive de `passage_fictif_b5`, construite sur ses sorties (§ 5.15). Complément de lecture, sans changement de nom ni de valeur visés.

### 5.13 Une méthode, une implémentation (critère P3, point 6)

Une seule implémentation de : la valeur actuelle probable (`valeur_actuelle_probable()`), le noyau (`vap_rente()`), la pondération (`.ponderer_lignes()`), la règle de fraction de pas (`survie_effet()`, `.pas_fraction()`), la population de l'arrêt de travail (§ 5.4, extraction commune), la recherche de l'assiette (`.assiette_affiliation()`), la fin par l'âge (`.date_fin_service()`), la garantie liée en vigueur (règle de D10d), le contrat individuel terminé (`.contrat_individuel_termine()`), l'imputation D03a (`naissance_imputee_d03a()`). **Montant reconstitué** `taux_rente`[catégorie] × `salaire_reference` : écrit une fois, dans une fonction réemployable par les rentes à constituer de B5f (recensement, § 5.4, « duplication à surveiller »). Test de suppression (ADR 0014, point 30) ; `grep` cité ; noyau inchangé (corps déparsés identiques de la liste de l'annotation du 16 décembre 2026 de l'ADR 0014).

### 5.14 Volume et temps de calcul

Au plus T + 1 = 37 appels du noyau par unité ; I1 : 8 unités, I2 : 5, I3 : 11 unités valorisées (*mesuré*, M1, M6). Échéanciers restitués de I3 (`tous`) : de l'ordre de 6 × 10⁴ lignes de plus (*hypothèse* : estimation par la durée moyenne des rentes jusqu'à 62 ans, au pas mensuel de GS2, et ≈ 31 rentes fictives par unité) ; volume et durée du job « Tests (R 4.3.3) » (#372) **à mesurer au rang 4a** sur le prototype de `coder-approfondi`, avant le rang 4b ; un écart majeur (taille de la référence de I3 multipliée par plus de dix, ou durée du job au-delà du délai de 180 minutes) est un point de décision (QB5e-12).

### 5.15 Lois fictives (aucune valeur de l'ANC ; statut `fictive`)

- **`passage_vraie_v1_08`** (format `anc_600_4`) : loi vraie de `-08`, constante en âge (âges 20 à 61) : f(m) = l(m) × passage_m, l celle de `maintien_vraie_v1_08` (`tests/b5_lois.R:262-276`), passage_m = 0 pour m ≤ 5 et 0,004 pour m ≥ 6 (`loi_vraie.txt:177`), littéraux à 15 chiffres significatifs. *Mesuré* (M7) : somme des flux d'une ligne 105,4607 (≤ 10 000) ; contrôle passage ≤ maintien face à `maintien_vraie_v1_08` : 0 ligne. Le passage au terme de la loi vraie (0,7, `loi_vraie.txt:178`) n'y figure pas : il est porté par π_T = 0,7. Écart de convention déclaré : pas de 30 jours et terme à 1 095 jours dans le simulateur, mois calendaires et terme à 36 mois dans le format.
- **`passage_fictif_b5`** (existante, `tests/b5_lois.R:172`) pour I3 : f = 10 % des sorties de `maintien_fictif_b5` ; 0 ligne de violation (*mesuré*, M3).
- **`passage_fictif_b5e`** (nouvelle, couple nouveau) : `passage_fictif_b5` dont les mois 0 à 5 sont nuls (mois de passage nul), littéraux ; contrôle : 0 ligne (*hypothèse*, par construction).
  > *Annotation `0.1.1`* : contrôle *mesuré* (M11) : `controle_passage_maintien()` de `passage_fictif_b5e` face à `maintien_fictif_b5` : **0 ligne** ; somme des flux de la ligne 40 : 335 (sur 10 000).

### 5.16 Base construite `construite-attente-01` (fonction de `tests/`, arrêté 2025-12-31 ; M1285)

Contrats : **CT1** collectif : `incapacite` (franchise 30 j, `taux_indemnite` 0,7, `duree_max_jours` 1 095, `delai_rechute_jours` 60, `age_fin_service` 62, mensuelle, échu, forfaitaire) et `invalidite` (`taux_rente` cat1 0,3, cat2 0,5, **cat3 absent**, `age_fin_service` 62, mensuelle, échu, forfaitaire) ; **CT2** : `incapacite` seule ; **CT3** (bases d'essai) : `invalidite` à `age_fin_service` 65.

| Cas | Contenu | Attendu |
|---|---|---|
| A1 | CT1, S1, 45 ans, survenance 2025-05-16 (ancienneté fractionnaire, mois en cours) | valeur en dur ; ρ_k = 1 − s |
| A2 | CT1, S2 en franchise, 40 ans, survenance 2025-12-15 | mois de passage nuls (0 à 5), poids lus à partir du mois 6 |
| A3 | CT1, 50 ans, survenance 2023-01-20 (ancienneté ≈ 35,4 à A) | mois en cours 35 et terme au 2026-01-19 : masse au terme dominante |
| A4 | CT1, né 1967-03-10, survenance 2025-04-01 (58 ans ; 61 ans le 2028-03-10, terme le 2028-03-31) | entrée à 61 ans au mois 35 et au terme : `survie_certaine`, lignes `entree_hors_domaine_maintien` ; base d'essai sous `arret` : arrêt `hors_domaine` |
| A5 | CT1, né 1966-02-10, survenance 2025-09-01 (59 ans ; 61 ans le 2027-02-10 ; 62 ans le 2028-02-10) | rentes bornées par `age_fin_service` ; passages après 62 ans sans terme dû, poids non lus |
| A6 | CT2, S1 | hors population, ligne `garantie_liee_absente` |
| A7 | CT1, rechute (entrée 2025-03-01, sortie 2025-06-30, rechute 2025-07-20) | ancienneté depuis le 2025-03-01 (`anciennete_rechute` lu sur le poste des indemnités) |
| A8 | CT1, 21 ans à l'arrêt | ligne ouverte de 600-4 et de 600-3 lue ; rentes d'entrée ≥ 21 ans |
| A9 | répartition (0,4 ; 0,6 ; 0) | `taux_rente` cat3 non lu ; base d'essai à π_cat3 > 0 : `parametre_non_determine` |
| E1 (essai) | CT3, 63 ans à l'arrêt | âge hors des axes de 600-4 avec terme dû : arrêt `hors_axes` sous `refus` |
| E2 (essai) | CT1 sous `deduction_securite_sociale` | `part_securite_sociale_invalidite` exigée ; valeur en dur sous 0,3 ; `jugement_expert` |

Valeurs en dur : **à établir** en `0.1.1`, après le visa, par une mesure d'`actuary` (chemin indépendant, R base, comme M8 de B5b) recoupée par le noyau ; tolérance 1e-10 relative. Les cas qui arrêtent le poste vivent dans des bases d'essai dérivées, jamais dans le couple. Couple nouveau proposé : **I6**, `construite-attente-01`, plan `incapacite_attente_construite`, 2025-12-31, échéanciers `tous`, déclaré `a_produire` au rang 4b, produit par la CI au rang 4c (ADR 0011, point 25). Le couple porte aussi le poste des indemnités (tout poste du catalogue de la garantie est exigé, `R/plan.R:446-452`).

> *Annotation `0.1.1`* : valeurs établies par la mesure d'`actuary` (M10, chemin indépendant ; M11, recoupement par le noyau ; M12, lectures de bord), § 5.16 bis.

### 5.16 bis Cas de `construite-attente-01` : données et valeurs attendues (version `0.1.1`, M10 à M12)

**Données communes** (choix de construction de la `0.1.1`, dans la lettre du § 5.16) : arrêté A = 2025-12-31 ; extraction au 2026-01-31, début de l'historique au 2016-01-01 ; adhérent unique ; contrats `collectif_obligatoire`, effet 2015-01-01, en cours ; collège `ensemble` ; affiliations de 2015-01-01, sans fin, `salaire_reference` **36 500** pour chaque assuré ; sinistres `arret_travail`, cause `maladie`. Garanties : **CT1** : `incapacite` (paramètres du § 5.16 ; `type_franchise` `continue`, `regle_complement` `forfaitaire`) et `invalidite` (`taux_rente` cat1 0,3, cat2 0,5, **sans ligne cat3**, `age_fin_service` 62, mensuelle, échu, `forfaitaire`) ; **CT2** : `incapacite` seule (paramètres de CT1) ; **CT3** (bases d'essai) : `invalidite` de CT1 à `age_fin_service` 65 et, pour que le dossier d'E1 existe, `incapacite` de CT1 à `age_fin_service` 65 (choix de construction : la lettre ne nomme pour CT3 que la garantie `invalidite`). Montant annuel de chaque rente fictive sous la répartition du couple (0,4 ; 0,6 ; 0) : 36 500 × (0,4 × 0,3 + 0,6 × 0,5) = **15 330** (42,00 € par jour sous 365 jours) ; `taux_rente` cat3 non lu (A9). Âges sous `revolu`. Indemnités journalières (choix de construction, sans effet sur les valeurs du poste nouveau, qui ne lit que la population, `date_entree_etat`, la naissance, l'assiette et la garantie liée) : 70,00 € par jour (36 500 × 0,7 / 365), `ouverture_service` au lendemain de la franchise, un paiement couvrant jusqu'au 2025-11-30 pour chaque dossier en service à l'arrêté.

| Cas | Contrat | Naissance | Entrée dans l'état (x) | Situation à A | Données d'indemnités | Grille à A |
|---|---|---|---|---|---|---|
| A1 | CT1 | 1980-03-12 | 2025-05-16 (45) | S1 | service 2025-06-15 | k = 7, s = 16/31 (t_7 = 2025-12-15) |
| A2 | CT1 | 1985-09-20 | 2025-12-15 (40) | S2 en franchise (fin 2026-01-14) | sans service | k = 0, s = 17/31 |
| A3 | CT1 | 1972-08-05 | 2023-01-20 (50) | S1 | service 2023-02-19 | k = 35, s = 12/31 ; t_36 = 2026-01-19 |
| A4 | CT1 | 1967-03-10 | 2025-04-01 (58) | S1 | service 2025-05-01 | k = 9, s = 0 (A = t_9) |
| A5 | CT1 | 1966-02-10 | 2025-09-01 (59) | S1 | service 2025-10-01 | k = 4, s = 0 (A = t_4) |
| A6 | CT2 | 1983-04-18 | 2025-09-10 (42) | S1 | service 2025-10-10 | hors population |
| A7 | CT1 | 1978-10-25 | 2025-03-01 (46), sortie `reprise_travail` 2025-06-30, rechute 2025-07-20 | S1 | service 2025-03-31, `fin_service` 2025-06-30, nouvelle ouverture 2025-07-20 | k = 10, s = 0 (A = t_10) |
| A8 | CT1 | 2004-06-15 | 2025-10-20 (21) | S1 | service 2025-11-19 | k = 2, s = 12/31 |
| E1 | CT3 | 1962-05-20 | 2025-08-01 (63) | S1 | service 2025-08-31 | base d'essai |
| E2 | — | — | — | — | — | base d'essai : `regle_complement` de la garantie `invalidite` de CT1 porté à `deduction_securite_sociale`, `part_securite_sociale_invalidite` 0,3 |

**Valeurs attendues** (plan du couple, § 5.12 : taux 0,015, frais de gestion 0,01, revalorisation `palier_1er_janvier` 0,01 et 0,01, π_T = 0,5, `milieu_mois`, `survie_certaine` ; lois `maintien_fictif_b5`, `passage_fictif_b5e`, `maintien_invalidite_fictif_b5b`, `refus`). Colonnes : L(x, A) et L(x, T) survies d'incapacité (§ 5.7) ; Σ w_m poids des mois k à T − 1 dont la rente a un terme dû ; « mois » et « terme » : part de la valeur de l'unité ; M10 chemin indépendant ; M11 noyau ; écart = M11 − M10.

| Cas | L(x, A) | L(x, T) | Σ w_m (m < T) | w_T | Rentes construites (dont `survie_certaine`) | Mois | Terme | **Valeur de l'unité (M10)** | Noyau (M11) | Écart |
|---|---|---|---|---|---|---|---|---|---|---|
| A1 | 0,354574838710 | 0,05902 | 0,083421125892 | 0,083226435659 | 30 (0) | 8 755,3832161286 | 8 049,3451778326 | **16 804,7283939612** | 16 804,7283939614 | +2 × 10⁻¹⁰ |
| A2 | 0,881 | 0,06567 | 0,038024971623 | 0,037270147560 | 37 (0) | 4 610,4952090163 | 4 217,5012847244 | **8 827,9964937407** | 8 827,9964937391 | −1,6 × 10⁻⁹ |
| A3 | 0,055190322581 | 0,05299 | 0,003997895844 | 0,480066047110 | 2 (0) | 308,1870431669 | 36 939,6206602089 | **37 247,8077033758** | 37 247,8077033757 | −1 × 10⁻¹⁰ |
| A4 | 0,29435 | 0,04461 | 0,084966876168 | 0,075777136063 | 28 (2 : mois 35, terme) | 2 592,6643185884 | 1 060,2737948356 | **3 652,9381134240** | 3 652,9381134240 | 0 |
| A5 | 0,41563 | 0,04365 | 0,069653297404 | — (rente du terme sans terme dû : non construite) | 25 (12 : mois 17 à 28) | 1 192,7337682796 | 0 | **1 192,7337682796** | 1 192,7337682796 | 0 |
| A6 | — | — | — | — | — | — | — | hors population ; ligne `garantie_liee_absente` | — | — |
| A7 | 0,30082 | 0,05776 | 0,080812445981 | 0,096004255036 | 27 (0) | 8 094,9534930890 | 8 895,5689771848 | **16 990,5224702737** | 16 990,5224702736 | −1 × 10⁻¹⁰ |
| A8 | 0,590451612903 | 0,09422 | 0,058446787587 | 0,079786385490 | 35 (0) | 9 834,2054243755 | 13 059,1611156678 | **22 893,3665400432** | 22 893,3665400422 | −1,0 × 10⁻⁹ |
| A9 | — | — | — | — | — | — | — | propriété du plan du couple : `taux_rente` cat3 non lu (aucune ligne, aucun arrêt) ; base d'essai à π_cat3 > 0 (par exemple (0,4 ; 0,5 ; 0,1)) : arrêt `parametre_non_determine` | — | — |
| E1 | — | — | — | — | — | — | — | arrêt **`hors_axes`** (φ(63, ·) hors des axes de `passage_fictif_b5e`, âges 0 à 61) | arrêt `hors_axes` | — |
| E2 | — | — | — | — | — | — | — | **30 745,7409951709** (poste de la base d'essai, unités A1 à A5, A7, A8 ; montant annuel 15 330 − 0,3 × 36 500 = 4 380) | 30 745,7409951701 | −8 × 10⁻¹⁰ |

**Poste `invalidite_en_attente` du couple I6** (unités A1 à A5, A7, A8 ; A6 hors population) : **107 610,0934830982** (M10) ; noyau 107 610,0934830955 (M11 ; écart −2,7 × 10⁻⁹, soit 2,5 × 10⁻¹⁴ relatif) ; statut `jugement_expert` (§ 5.11) ; lignes d'indicateur : `garantie_liee_absente` (A6), **quatorze** lignes `entree_hors_domaine_maintien` (A4 : mois 35 et terme ; A5 : mois 17 à 28), `ANC_143_12` du poste ; `coherence_passage_maintien` : 0 ligne (M11). La **provision totale `incapacite` de I6** est la somme de ce montant et du poste des indemnités du couple, *non mesuré* ici (poste existant, inchangé par B5e, mesuré par le package au rang 4b) ; elle reste au visa du mainteneur au rang 4b.

Bases d'essai et variantes discriminantes :
- **A4 sous `entree_hors_domaine` = `arret`** : arrêt `hors_domaine` de l'unité, donc du poste (M10, M11) ; p(61, 0) de `maintien_invalidite_fictif_b5b` : NA, `hors_domaine` (M12).
- **E2, par unité** (M10 ; noyau M11, écarts au plus 4 × 10⁻¹⁰) : A1 4 801,3509697032 ; A2 2 522,2847124973 ; A3 10 642,2307723931 ; A4 1 043,6966038354 ; A5 340,7810766513 ; A7 4 854,4349915068 ; A8 6 540,9618685838 ; rapport au couple 4 380 / 15 330 = 0,285714285714286 (*résultat exact* : linéarité en montant ; mesuré à 15 chiffres). Statut `jugement_expert` ; refus `plan_incomplet` si `part_securite_sociale_invalidite` manque (non mesuré : comportement du code à venir).
- **E1 sous `age_fin_service` 62** (garantie liée de CT1) : aucune rente fictive n'a de terme dû (63 ans à l'arrêt) : unité valorisée 0 sans lecture de la loi de passage (§ 5.9, point 1 ; M10, M11). Le cas témoin que la lecture utile seulement évite l'arrêt.
- **Sensibilités** : π_T = 0 : poste 35 388,6224726443 (M10 ; noyau 35 388,6224726431) ; A1 sous π_T = 1 : 24 854,0735717938 (noyau 24 854,0735717943) ; A1 sous `debut_mois` : 16 817,3620969213 (M10 seul, non recoupé par le noyau). A8 à 20 ans à l'arrêt (né le 2005-06-15, même entrée) : 22 997,8513987675 (noyau 22 997,8513987664) : voir la question Q0.1.1-1 (§ 8 bis).
- **Volume** (M11) : lignes d'échéancier du poste (arrérages et frais, toutes rentes fictives, dont celles de poids nul de A2, mois 0 à 5) : 10 864 (A1), 18 050 (A2), 416 (A3), 1 428 (A4), 700 (A5), 8 910 (A7), 32 832 (A8), soit **73 200** pour I6 (*constat* sur le prototype de M11 ; l'adaptateur peut en restituer un autre nombre si sa construction diffère, à constater au rang 4b).

**Statut des valeurs** : **résultat exact** au sens d'une somme finie sous les conventions et hypothèses déclarées (lien des cohortes, ρ_k sous `uniforme`, date de passage `milieu_mois`, π_T, montant moyen par catégorie, survie certaine déclarée des entrées hors domaine), calculée en double précision ; aucune erreur d'estimation ni aléa de processus n'y est mesuré (la loi du plan est celle de la base construite, aucune loi vraie). Écart entre M10 (R base, sans le package) et M11 (noyau `vap_rente()` et règles de survie du package) au plus 1,6 × 10⁻⁹ € par unité (1,8 × 10⁻¹³ relatif, A2). Tolérance proposée : 1e-10 relative (§ 5.16). Les grandeurs intermédiaires (L(x, A), L(x, T), k, s) sont identiques à l'affichage (douze chiffres) sur les deux chemins. Ces valeurs supposent que la base construite ne porte, sous `incapacite`, que ces dossiers ; tout autre dossier ajouté par `coder` les change et doit être documenté.

### 5.17 Recoupement sur `v1-modeste-08` (I1 et I2 étendus ; M1285)

- Population **remesurée par l'automate** (M1) : **8** incapacités en cours à 2025-12-31, **5** à 2024-12-31 (P0.3 du plan, qui les posait en *hypothèse*, est confirmé) ; toutes sur des contrats qui portent une version `invalidite` de même collège en vigueur à la survenance (CT01 à CT06 ; `taux_rente` 0,4 ; 0,7 ; 0,7 ; `age_fin_service` 62 ; trimestrielle, échu, forfaitaire).
- Sous une loi de passage égale à la loi vraie (§ 5.15) et π_T = 0,7, le poste n'a **aucune erreur de modèle sur les lois** (aux écarts de convention près : pas de 30 jours, terme à 1 095 jours, mois du passage) ; avec 8 et 5 unités, **l'aléa de processus domine** toute comparaison au réalisé : aucun verdict n'est interprété (recoupement d'ordre de grandeur).
- Chemin indépendant : le prototype M7 (R base) ; recoupé contre le noyau sur une rente fictive (M9) : écart relatif **−0,048 %** (approximation du prototype : actualisation en années de 365,25 jours et premier jour dû), ordre de grandeur des écarts attendus au rang 4b.

### 5.18 Tableau avant / après **prévisionnel** (comptes sociaux ; rang 4b ; *à remesurer dans le package au rang 4b*)

| Grandeur | Avant (mesuré) | Après (prévision) | Écart | Explication |
|---|---|---|---|---|
| I1, poste `indemnites_journalieres_en_cours` | 153 388,387933796 (M1227 ; M1 : 153 388,4 à l'affichage) | inchangé | 0 | P3 bis, point 5 |
| I1, poste `invalidite_en_attente` | absent | ≈ 176 984 (M7 ; QB5e-6 (b)) ; **arrêté** sous QB5e-6 (a) | — | poste nouveau, 8 unités |
| I1, total `incapacite` | 153 388,387933796, `exact` | ≈ 330 373, `jugement_expert` ; sous (a) : total arrêté, motif `poste_arrete:invalidite_en_attente` (`R/calculer_provisions.R:771-772`) | ≈ +176 984 | seul poste nouveau |
| I2, poste `invalidite_en_attente` | absent | ≈ 124 771 (M7 ; même valeur sous (a) et (b)) | — | 5 unités, aucune entrée à 61 ans |
| I2, total `incapacite` | 78 428,5744648469 (M4 de B5b ; M1), `exact` | ≈ 203 199, `jugement_expert` | ≈ +124 771 | seul poste nouveau |
| I3, poste `invalidite_en_attente` | absent | ≈ 167 141 (M7 ; QB5e-6 (b)) ; **arrêté** sous (a) (DI10) | — | 11 unités valorisées, DI5 hors population (CT2), DI11 sans terme dû |
| I3, total `incapacite` | 245 202,642872119, `jugement_expert` | ≈ 412 344 ; sous (a) : total arrêté | ≈ +167 141 | seul poste nouveau |
| I1 à I3, indicateurs | — | + une ligne `ANC_143_12` du poste (I3 : dépassement, taux 0,025) ; + `entree_hors_domaine_maintien` (I1 : DO0030 ; I3 : DI10) ; + `garantie_liee_absente` (I3 : DI5) ; `coherence_passage_maintien` : 0 ligne (M3, M7) | — | poste nouveau, orchestration |
| I1 à I3, fiche | — | plan étendu (§ 5.12), tables `passage_invalidite` et `maintien_invalidite` dans `parametres_retenus$tables` | — | plan |
| I6 (couple nouveau), total `incapacite` | absent | **à établir** (§ 5.16) ; *annotation `0.1.1`* : poste `invalidite_en_attente` **107 610,0934830982** (§ 5.16 bis, M10, M11), plus le poste des indemnités du couple (non mesuré) | — | couple nouveau |
| Dix-sept autres couples | — | `identical()` | 0 | — |

*Statut des chiffres de prévision* : **approximation du prototype** (M7, M9 : ±0,05 % attendu), sous les valeurs de plan du § 5.12, l'option (b) de QB5e-6 et `milieu_mois` ; sensibilité de I1 (M7) : `debut_mois` 177 143,1 ; π_T = 0 : 38 756,91 ; π_T = 1 : 236 224,8. Ils ne disent rien de la loi vraie d'une population au-delà de `-08` ; aucune erreur d'estimation (loi du plan = loi vraie pour I1, I2) ; aléa de processus non restitué (#332, B5f). Les valeurs exactes sont établies par le poste au rang 4b, tableau au message du commit, **visa du mainteneur** (provisions totales changées et nouvelles ; verdict `ANC_143_12` nouveau).

### 5.19 Critères (rangs 4a à 4c)

1. Une seule implémentation (§ 5.13), `grep` cités ; test de suppression ; noyau inchangé (corps déparsés identiques) ; graphe des modules inchangé.
2. Rang 4a : vingt couples `identical()` ; tests par appel direct sur des unités écrites à la main : poids (mois en cours, mois suivants, terme ; ρ_k sous `uniforme` et sous `force_constante`, limite p = 1) ; Σ poids ≤ 1 sous une loi cohérente ; rente fictive sans terme dû non construite ; entrée hors domaine sous les deux valeurs ; garantie liée absente ; extraction de la population sans changement du poste des indemnités (`identical()` sur I1 à I3).
3. Rang 4b : cas A1 à A9 et E1, E2 à valeurs en dur ; tableau avant / après, une ligne par grandeur, chaque ligne expliquée par le seul poste nouveau ; aucun poste existant de I1 à I3 changé ; dix-sept couples `identical()` ; « Invariance du bilan » `--complet`.
4. Rang 4c : références de I1, I2, I3 et I6 produites par la CI seule, après visa.
5. Conformité de `regulatory` en aval : rattachement, 143-12 (taux, plafond), garantie liée en vigueur à la survenance, M1210 sur P6.
6. Aucun résultat de `calculer_provisions()` dans la documentation de fond (M1281).

## 6. Défauts lus

D02a (survenance postérieure, comme le poste des indemnités), D03a (assuré, `age_entree_d03a` du poste des indemnités), D03c (assiette, hypothèse du poste), D05, D08 (rattachement, ancienneté depuis la survenance d'origine), D10b, D10d (signalement du dictionnaire, inchangé), D12. **Aucun défaut nouveau, aucune version du dictionnaire.** D03e (catégorie manquante) n'est pas lu : la catégorie future vient de la répartition déclarée.

## 7. Limites déclarées

- Masse au terme : hypothèse déclarée π_T, aucun texte (§ 5.8).
- Lien des cohortes : convention déclarée, condition nécessaire seule contrôlée (§ 4.5).
- Proportion constante des causes de sortie dans le mois en cours (ρ_k) ; date de passage dans le mois (convention).
- Assiette non revalorisée entre la survenance et le passage ; aucun changement de catégorie après le passage ; montant moyen par catégorie (exact pour l'espérance seule).
- Entrée hors domaine de 600-2 sous `survie_certaine` : prudent, écart à QB5b-4 (a) des rentes en service (issue proposée, § 11 ; *créée : #393*).
- Sous (a) de #355 : arrêt d'un poste des indemnités dont une unité de 62 ans et plus traverse une hausse.
- Second moment et corrélation négative indemnités / invalidité en attente : non restitués (#332, B5f).
- Meilleure estimation en B7 ; lois de l'ANC jamais vérifiées en CI (licence, #9) ; aucun contrat emprunteur (M1259).

## 8. Questions au mainteneur (visa 0d)

> *Visa 0d du mainteneur, 16/12/2026 (visa 0d du 16/12/2026, M1291 et suivantes)* : **QB5e-0 visée** (lettre de la `0.1.0`) et **option recommandée de QB5e-1 à QB5e-12**, dont **QB5e-6 (b)** ; les options retenues sont marquées « **retenue** », les options écartées sont barrées. **Réserve** : visa sous réserve de P6 (p. 672, pièce fournie par le mainteneur) ; aucun code du rang 4 avant sa lecture par `regulatory` ; réouverture de M1210 (QB5e-11) si sa lettre diffère.

QB5e-0 : visa de la lettre de la présente version (noms, valeurs, critères), sous les options retenues ci-dessous. ***Visée le 16/12/2026***, sous réserve de P6.

| N° | Question | Options (recommandée en premier) | Motif |
|---|---|---|---|
| **QB5e-1** (#355) | Contrainte 8 face aux onze hausses du texte en vigueur | **(a) retenue** : admission à l'import, transitions croissantes lues hors domaine (NA), `origine$transitions_croissantes`, ligne `hausse_loi_maintien` ; ~~(b) refus maintenu~~ ; ~~(c) sortie nulle déclarée au plan~~ ; ~~(d) admission telle quelle (écartée : noyau)~~ ; ~~(e) correction des cellules (écartée)~~ | (a) rend la loi en vigueur importable sans construire de valeur ni amender le noyau ; seul le lecteur (1) est atteint sous le texte (M3, M4) ; vingt couples `identical()` sous toute option |
| **QB5e-2** (#347) | Points non comparés | **(a) retenue** : une ligne `…_non_comparee` par cause (âges au-delà, inchangée ; âges avant ; anciennetés au-delà) et loi épuisée comparée à une sortie nulle ; ~~(b) une ligne totalisée~~ ; ~~(c) sans la loi épuisée~~ | (a) garde la lettre de M1201 ; la loi épuisée est un défaut atteignable aujourd'hui, tu (M5) |
| **QB5e-3** (#390) | Catalogue et appel | **(a) retenue** : colonne `usage_part`, usage `passage_invalidite` (nature `passage`), `parts_garantie()`, `METHODES_PART`, pas de l'usage de part contrôlé, `convention_cohorte` dans `tables$passage_invalidite`, appel après `resoudre_tables()` si les deux usages sont résolus, restitution sous le premier poste lecteur, signalement seul ; ~~(b) contrôle dans `resoudre_tables()` (exige que `tables` lise le catalogue : écarté, graphe)~~ | lettre de l'annotation du 10 décembre 2026, point 19 ; QB5-6 (a) |
| **QB5e-4** (#391) | Poste, méthode, accès à la garantie `invalidite` | **(a) retenue** : poste `invalidite_en_attente` (`incapacite`, `psap_arret_travail`), méthode `passage_pondere`, ligne `incapacite,invalidite,passage` de `liens.csv` ; ~~(b) paramètre du plan nommant la garantie liée~~ ; ~~(c) code de garantie écrit dans l'adaptateur (écarté, ADR 0014, point 10)~~ | (a) : valeur `passage` déjà dans `.LIENS`, aucune valeur nouvelle de liste fermée ; aucun plan des couples ne porte les deux garanties |
| **QB5e-5** (#391) | Masse au terme (R-AT1) | **(a) retenue** : `part_passage_terme` ∈ [0, 1], sans défaut ; ~~(b) 1 dans le code~~ ; ~~(c) 0 dans le code~~ | aucun texte ; effet d'ordre de grandeur (M7 : de 38 757 à 236 225 sur I1) ; (b) et (c) cachent une hypothèse |
| **QB5e-6** (#391) | Rente fictive d'entrée hors domaine de la loi d'invalidité (61 ans au texte) | **(b) retenue** : `entree_hors_domaine` ∈ {`arret`, `survie_certaine`}, exigée si concernée ; ~~(a) arrêt, lettre de QB5b-4 (a)~~ ; ~~(c) valeur nulle~~ | sous (a), I1 et I3 sont arrêtés (M7, M8) et le poste est inutilisable dès 58 ans à l'arrêt ; (b) est prudent, borné à moins d'un an d'arrérages par rente |
| **QB5e-7** (#391) | Date de passage dans le mois | **(a) retenue** : `date_passage_mois` ∈ {`debut_mois`, `milieu_mois`, `fin_mois`}, sans défaut ; plans de référence `milieu_mois` ; ~~(b) `milieu_mois` dans le code~~ ; ~~(c) intégration journalière~~ | sous `uniforme`, le passage moyen d'un mois plein est son milieu (cohérent avec le poste des indemnités) ; (c) multiplie le volume par trente ; sensibilité mesurée : +0,09 % sur I1 sous `debut_mois` (M7) |
| **QB5e-8** (#391) | Répartition par catégorie | **(a) retenue** : `repartition_categories`, somme 1, sans défaut, rente au montant moyen ; ~~(b) catégorie au taux le plus élevé (prudent, dans le code)~~ ; ~~(c) répartition observée de la base~~ | (a) exact pour l'espérance ; (b) cache une hypothèse ; (c) mêle une estimation au plan (volume faible) |
| **QB5e-9** (#391) | Lectures hors des axes et horizon | **(a) retenue** : lois lues seulement pour les mois dont la rente a un terme dû ; au-delà, `hors_axes` déclaré (arrêt sous `refus`) ; ancienneté ≥ terme : arrêt sous `refus` ; ~~(b) lecture de tous les mois~~ ; ~~(c) passage nul déclaré au-delà du dernier âge de la loi de passage~~ | (a) évite des arrêts sans enjeu (DI11, M7) sans construire de valeur ; (c) demanderait une lecture de texte sur l'âge de la retraite |
| **QB5e-10** (#391) | Revalorisation de la rente fictive | **(a) retenue** : nœud `revalorisation$rentes$invalidite` de la garantie liée, exigé avec `passage_pondere` ; ~~(b) nœud de `incapacite`~~ | (a) : même règle que la rente une fois en service (rentes en service et à constituer) |
| **QB5e-11** (#391) | Confirmation de M1210 | **(a) retenue** : confirmée sous le statut déclaré du § 5.1 (consolidation ; P6 p. 672 lue avant 0d, réouverture si sa lettre diffère ; *visa 0d* : P6 non lue au visa, visa sous réserve de P6, aucun code du rang 4 avant sa lecture) ; ~~(b) confirmation différée après P6~~ | décision du mainteneur du 16/12/2026 : 0b peut confirmer sous ce statut |
| **QB5e-12** (données, volume) | Base, couple, lois, plans | **(a) retenue** : `construite-attente-01`, cas A1 à A9 et essais E1, E2, couple **I6** (plan `incapacite_attente_construite`), lois `passage_vraie_v1_08` et `passage_fictif_b5e`, valeurs de plans du § 5.12, valeurs en dur en `0.1.1` (*établies*, § 5.16 bis) ; échéanciers de I3 maintenus à `tous`, volume mesuré au rang 4a, point de décision s'il dépasse le seuil du § 5.14 ; ~~(b) I3 sans le poste (contraire à M1284)~~ | M1285 ; ADR 0011, point 13 |

## 8 bis. Questions nées de la `0.1.1` (écarts à la lettre visée ; **non tranchées**)

| N° | Constat (mesuré) | Options (recommandée en premier) | Effet |
|---|---|---|---|
| **Q0.1.1-1** (A8) | La lettre du cas A8 (« 21 ans à l'arrêt : ligne ouverte de 600-4 et de 600-3 lue ») n'est pas réalisable : la ligne ouverte du format `anc_600_4` couvre les âges 0 à 20 (`.BORNE_OUVERTE_ANC`, `R/tables.R:80` : `anc_600_4 = 20L`) ; à 21 ans, `passage_fictif_b5e` est lue à sa ligne fermée 21 (M12 : φ(21, 6) = φ(20, 6) = φ(19, 6) = 0,0022, valeurs égales par construction, `x' = max(x, 23)`), seule la ligne ouverte de 600-3 (0 à 23) l'est. | **(a)** A8 à **20 ans** à l'arrêt (né le 2005-06-15, même entrée) : les deux lignes ouvertes sont lues ; valeur 22 997,8513987675 (M10 ; noyau 22 997,8513987664) ; rentes d'entrée ≥ 20 ans, jonction p(20, 20) lue (M12 : 0,930047694754) ; (b) A8 à 21 ans (valeur du § 5.16 bis), « Attendu » lu « ligne ouverte de 600-3 lue, ligne 21 de 600-4 » | (a) change la valeur de A8 et le total du poste de I6 de +104,4848587243 (107 714,5783418225) ; (b) aucun changement de valeur. Aucun autre cas n'en dépend. |
| **Q0.1.1-2** (QB5e-6 (b), portée) | La lettre de QB5e-6 (b) applique `survie_certaine` à toute rente fictive dont l'entrée est « hors domaine de la loi d'invalidité » ; le motif et l'enjeu déclarés (« moins d'une année d'arrérages par rente (fin à 62 ans) ») supposent `age_fin_service` ≤ B = 62. Sous une garantie liée d'`age_fin_service` > B (CT3 : 65), une rente fictive d'entrée à 58 ans lit p(58, 4), non publiée (M12 : NA, `hors_domaine`) : le noyau l'arrête `hors_domaine`, et la lettre la valoriserait alors en **service certain sur toute sa durée** (jusqu'à 7 ans), sans la ligne `borne_loi_maintien` de B5b (QB5b-3, N10 : arrêt). Aucun cas du couple ne l'atteint (CT1 : 62) ; E1 est arrêté `hors_axes` par la loi de passage quel que soit ce point. | **(a)** `survie_certaine` limitée aux rentes dont la seule cellule non publiée lue est l'entrée p(y, 0) ; `age_fin_service` > B de la garantie liée : ligne `borne_loi_maintien` et arrêt `hors_domaine`, lettre de B5b ; (b) lettre telle quelle (service certain de toute rente hors domaine, quelle qu'en soit la cause) | aucun effet sur les valeurs du § 5.16 bis ni sur I1 à I3 (garanties liées à 62 ans, *mesuré* au § 10 de la `0.1.0`, M1, M6) ; (a) ajoute un critère et une base d'essai (CT3, entrée à 55 ans) au rang 4a |

## 9. Points pour `architect` et `regulatory`

- **`architect`** (après 0d) : ADR 0009 (contrainte 8, NA des transitions croissantes, `origine$transitions_croissantes` ; `convention_cohorte`) ; ADR 0014 (colonne `usage_part`, `parts_garantie()`, `METHODES_PART`, lien `passage`, rentes fictives et poids hors du noyau, service certain sous `survie_certaine`, limite « même horloge » non atteinte) ; ADR 0010 (codes `hausse_loi_maintien`, `garantie_liee_absente`, `entree_hors_domaine_maintien`, lignes `…_non_comparee` étendues) ; ADR 0007 (entrées du poste et de `tables$passage_invalidite`, obligations conditionnelles) ; ADR 0011 (base et couple nouveaux) ; `CONTEXT.md` (« Masse au terme » si le terme entre au glossaire ; « Lois de maintien de l'ANC » : confirmation de M1210) ; fiche § 1.35 (P0.3 confirmé : 8 et 5 ; P0.5 corrigé, § 2.2).
- **`regulatory`** : avant 0d, P6 p. 672 (M1210) (*visa 0d* : P6 non lue au visa ; lecture après 0d, **avant tout code du rang 4**, pièce fournie par le mainteneur) ; en aval, conformité de QB5e-1 retenue à 143-12, rattachement et taux du poste, garantie liée en vigueur à la survenance (loi n° 89-1009, art. 7, à lire, non tranché ici) ; mesure suggérée du § 5.8 sur l'extrait du texte en vigueur (booléens et décomptes seuls).

## 10. Mesures (commandes et sorties)

Environnement : R 4.3.3 ; `R CMD INSTALL --no-docs --no-multiarch --library=<bibliothèque hors dépôt> .` à `5e210f9` (`git status` propre) ; scripts sous le répertoire temporaire de la consultation, `source()` de `tests/references.R`, lancés par `Rscript` depuis la racine.

- **M1** `m1_pop.R` (`entrees_couple()`, `calculer_couple()` ; table `dossiers` du poste des indemnités) : « == I1 arrete 2025-12-31 unites: 8 » ; DO0014 (50 ans, ancienneté 20,60 mois), DO0020 (50 ; 1,05), DO0024 (44 ; 2,37), DO0030 (58,06 ; 7,95 ; 61 ans le 2028-04-10, 36 mois le 2028-05-03), DO0092 (57,33 ; 33,54), DO0102 (51,06 ; 3,91), DO0107 (41,66 ; 1,74), DO0125 (47,21 ; 4,63), toutes `incapacite` ; « == I2 arrete 2024-12-31 unites: 5 » : DO0014, DO0092, DO0129 (55,82 ; 33,51), DO0148 (57,42 ; 1,22), DO0179 (53,51 ; 21,36) ; versions `invalidite` GS003, GS006, GS009, GS012 (collège `ensemble`, en vigueur, trimestrielle, échu ; `taux_rente` 0,4 ; 0,7 ; 0,7 ; `age_fin_service` 62) ; totaux `incapacite` : 153388.4 (I1), 78428.57 (I2), statut `exact`.
- **M2** : « axes age: 0 62 anciennete: 0 42 pas: an borne: 62 » ; p(59, 2) = p(60, 0) = p(60, 1) = 0,958239 ; p(60, 2), p(61, 0), p(61, 1), p(62, 0) = NA ; « hors_domaine: 4 5 6 7 hors_axes: ».
- **M3** : « axes maintien age: 0 66 anc: 0 35 ; passage age: 0 61 anc: 0 35 » ; « contrôle sans hausse : lignes = 0 » ; « p > 1 posées : 11 » ; « contrôle avec hausses (âges 62-66) : lignes = 0 » ; « contrôle avec une hausse fictive à l'âge 40, mois 32 : lignes = 1 », `valeur_regle` −0,0016714, `valeur_retenue` 0,00049.
- **M4** : « survie_conditionnelle, q = (-0,02 ; 0,05), origine au 16/01 : 1.009585 0.984968 0.959712 » ; « valeur_actuelle_probable(probabilite = 1,01) : valeur_actuelle_probable() : dates, flux, probabilités ou types de flux invalides » ; « construire_table() d'une loi à hausse (62, 32 -> 33) : … effectifs croissants ; non croissants attendus le long d'une ligne (colonne m33), ligne 40 ».
- **M5** : « loi complète, flux 5000 en (40, 25) : lignes = 1 » ; « axe des anciennetés tronqué 0:19 : lignes = 0 » ; « loi de maintien commençant à 30, violation à 25 : lignes = 0 » ; « p(40, 28:31) = 0.9415139 0.0000000 NA NA » ; « loi épuisée en (40, >= 30), flux positifs … aux mois 30-35 : lignes = 0 » ; « flux de passage_fictif_b5 à 40 ans, mois 30-35 : 5.5 5.2 4.9 4.6 4.3 4.1 ».
- **M6** `m3_i3.R` : 14 unités du poste des indemnités de I3, dont 12 `incapacite` (DI1, DI2 : 40 ans ; DI3, DI12 : 35 ; DI4, DI6 : 45 ; DI5 : CT2 ; DI8 : 42 ; DI10 : 61 ; DI11 : 67 ; DI15 : 36 ; DI17B : 49), DI7 `clos`, DI9 `invalidite` ; GS2 (`invalidite`, CT1 : `taux_rente` 0,3 ; 0,5 ; 0,5 ; `age_fin_service` 62 ; mensuelle, échu, forfaitaire) ; CT2 sans `invalidite` ; total 245202.6, `jugement_expert` ; `regle_complement` de `-08` : `forfaitaire` pour `incapacite` et `invalidite`.
- **M7** `m4_proto.R` (prototype ; conventions du § 5.6 et 5.7 sous `uniforme`, `milieu_mois`, présence au jour, actualisation au jour de paiement en années de 365,25 jours ; point de grille sans lecture de la loi du pas ; première exécution corrigée de ce dernier point avant la sortie citée, qui arrêtait à tort DI1 et DI2) : « somme des flux = 105.4607 ; l(36) = 434.4772 » ; « controle passage <= maintien (loi vraie) : lignes = 0 » ; I1, `survie_certaine` : DO0014 49476.26, DO0020 12707.20, DO0024 20893.71, DO0030 4975.45 (2 rentes hors domaine), DO0092 12998.94, DO0102 35724.89, DO0107 17723.01, DO0125 22484.99, « total AT2 : 176984.43 » ; sous `arret` : DO0030 NA, « total AT2 : NA » ; I2 (deux options) : « total AT2 : 124770.60 » ; « I1, pi = 0 : 38756.91 » ; « I1, pi = 1 : 236224.8 » ; « I1, pi = 0,7, date debut : 177143.1 » ; I3, `survie_certaine` : « total AT2 : 167141.4 NA : 0 » (DI5 `sans_invalidite`, DI10 5 rentes hors domaine, DI11 0) ; sous `arret` : « NA : 1 » (DI10).
- **M8** `m5_noyau.R` : « rente fictive future (passage 2027-06-16, fin 2037-01-17) : arret = NA statut = exact valeur_futurs = 86472.678459 lignes = 40 premiere proba = 0.9992002045 echus = 0 » ; « entrée à 61 ans (DO0030, milieu du mois 35) : arret = hors_domaine ».
- **M9** `m6_recoup.R` : « prototype M4, même rente fictive : 86431.1782392 ; noyau (M5) : 86472.678459 ; écart relatif : -0.00048 ».
- **Lectures de code** (à `5e210f9`) : `R/tables.R:93-248`, `:325-371`, `:560-708`, `:732-816`, `:1155-1278` ; `R/engagement.R:200-344`, `:346-441`, `:760-830`, `:1575-1591`, `:2085-2107`, `:4200-4400` ; `R/garanties.R:1-130`, `:130-500` ; `R/plan.R:338-344`, `:444-560`, `:725-791`, `:1264-1319` ; `R/calculer_provisions.R:338-390`, `:771-787` ; `R/donnees.R:6580-6600`, `:6754-6860` ; catalogue `inst/extdata/garanties/*.csv` ; `tests/references.R:1-80`, `:175-245` ; `tests/b5_bases.R:230-330` ; `tests/b5_lois.R:1-35`, `:255-276` ; `tests/b5b_bases.R:196-247` ; `tests/b5b_lois.R:135-150` ; `loi_vraie.txt:165-185`.
- **Non mesuré** : comportement du code amendé (rangs 1 à 4) ; valeurs en dur de la base nouvelle ; taille des échéanciers et durée de calcul ; invariance des vingt couples sous les rangs 1 à 4a ; fiche et empreintes après extension des plans.

**Mesures de la `0.1.1`** (`actuary`, 16/12/2026). Environnement : R 4.3.3 ; sources extraites par `git archive 0285ca0` dans un répertoire hors dépôt (l'arbre de travail du clone portait alors des modifications non commitées de `R/` et `tests/unitaires/`, étrangères à la mesure : la bibliothèque n'en a pas été construite) ; `R CMD INSTALL --no-docs --no-multiarch -l <bibliothèque hors dépôt> <sources extraites>` ; code du package identique à la tête `bbe42c9` (`git diff --stat 0285ca0 bbe42c9 -- R tests inst DESCRIPTION` vide ; `bbe42c9` ne touche que `docs/feuille-de-route.md`). Scripts hors dépôt : `m0_cas.R` (données des cas, R base, partagées), `m1_indep.R` (M10), `m2_noyau.R` (M11), `m3_bords.R` (M12), lancés par `Rscript --vanilla` depuis la racine du clone.

- **M10** `m1_indep.R` : **chemin indépendant**, R base seul, **aucun appel au package** (contrôle en fin d'exécution : « fin de M1 ; provie chargé : FALSE ») ; lois lues comme littéraux des fonctions de tests (`b5_maintien_fictif()`, `b5_passage_fictif()` dont les mois 0 à 5 sont mis à 0, `.B5B_EFFECTIFS_MAINTIEN_INVALIDITE`), converties à la main (p = l(m + 1) / l(m) ; lignes ouvertes ≤ 23 et ≤ 20 ; classe « 30 ans ou moins », jonction et lignes fermées de 600-2) ; conventions réécrites : `ajouter_mois` (quantième absent : premier du mois suivant), âge `revolu`, fin de service au 62e anniversaire exclu, durée `exact_exact` par F(d) = année + (d − 31 décembre précédent) / longueur de l'année, grille des veilles, s par rapport de durées, survie `uniforme` conditionnelle à l'origine, jours dus [d_m + 1, fin), 42 € par jour, palier au 1er janvier depuis d_m, termes mensuels échus, moyenne des survies du terme, actualisation (1,015)^−(F(terme) − F(A)), frais 1 % ; poids du § 5.7 ; rentes sans terme dû non construites ; `survie_certaine` sur NA de 600-2. Sortie (md5 `a341cd2ec614a642173821c2dc012ff6`) : « montant annuel … = 15330 ; par jour = 42 » ; « A1 x=45 k=7 s=0.5161290323 L(A)=0.354574838710 L(T)=0.059020000000 sw_mois=0.083421125892 w_T=0.083226435659 rentes=30 hd=0 [] | mois=8755.3832161286 terme=8049.3451778326 valeur=16804.7283939612 » ; « A2 x=40 k=0 s=0.5483870968 L(A)=0.881000000000 L(T)=0.065670000000 sw_mois=0.038024971623 w_T=0.037270147560 rentes=37 hd=0 [] | mois=4610.4952090163 terme=4217.5012847244 valeur=8827.9964937407 » ; « A3 x=50 k=35 s=0.3870967742 L(A)=0.055190322581 L(T)=0.052990000000 sw_mois=0.003997895844 w_T=0.480066047110 rentes=2 hd=0 [] | mois=308.1870431669 terme=36939.6206602089 valeur=37247.8077033758 » ; « A4 x=58 k=9 s=0.0000000000 L(A)=0.294350000000 L(T)=0.044610000000 sw_mois=0.084966876168 w_T=0.075777136063 rentes=28 hd=2 [35,36] | mois=2592.6643185884 terme=1060.2737948356 valeur=3652.9381134240 » ; « A5 x=59 k=4 s=0.0000000000 L(A)=0.415630000000 L(T)=0.043650000000 sw_mois=0.069653297404 w_T=0.000000000000 rentes=25 hd=12 [17,…,28] | mois=1192.7337682796 terme=0.0000000000 valeur=1192.7337682796 » ; « A7 x=46 k=10 s=0.0000000000 L(A)=0.300820000000 L(T)=0.057760000000 sw_mois=0.080812445981 w_T=0.096004255036 rentes=27 hd=0 [] | mois=8094.9534930890 terme=8895.5689771848 valeur=16990.5224702737 » ; « A8 x=21 k=2 s=0.3870967742 L(A)=0.590451612903 L(T)=0.094220000000 sw_mois=0.058446787587 w_T=0.079786385490 rentes=35 hd=0 [] | mois=9834.2054243755 terme=13059.1611156678 valeur=22893.3665400432 » ; « TOTAL poste (A1-A5, A7, A8) = 107610.0934830982 ; sous pi_T = 0 : 35388.6224726443 » ; « A4 sous arret : hors_domaine » ; « E1 (afs 62, controle) : NA » (valorisée 0, aucune rente) ; « E1 (CT3, afs 65, 63 ans) : hors_axes x = 63 » ; « E2 montant annuel = 4380 ; par jour = 12 » ; « E2 A1 valeur=4801.3509697032 … A8 valeur=6540.9618685838 » ; « E2 TOTAL = 30745.7409951709 ; rapport au couple = 0.285714285714286 (attendu 0.285714285714286) » ; « A8 variante 20 ans (né 2005-06-15) : x=20 valeur=22997.8513987675 » ; « A1 sous debut_mois : 16817.3620969213 » ; « A1 sous pi_T = 1 : 24854.0735717938 ». Première exécution : la fraction d'année comptait le 1er janvier dans l'année précédente (F(d) = année + (d − 1er janvier) / longueur) ; écarts au noyau jusqu'à 3,7 × 10⁻⁸ relatif, localisés terme par terme sur les pas d'ancienneté qui chevauchent 2027-2028 (probabilités du terme décalées de 5 × 10⁻⁷) ; corrigée d'après `.parts_annuelles()` (`R/engagement.R:68-86`, années délimitées au 31 décembre en fin de journée) avant la sortie citée.
- **M11** `m2_noyau.R` : **recoupement par le noyau** (chemin non indépendant) : tables par `construire_table()` (fonctions des tests : `b5_tables_incapacite("construite-arret-01")`, `b5b_tables_invalidite("construite-invalidite-01")`, `passage_fictif_b5e` construite en mémoire) ; lectures par `probabilite()` ; k, s, L(x, A), L(x, T) par `.pas_fraction()` et `survie_effet()` ; dates par `ajouter_mois()`, `calculer_age()`, `.date_fin_service()` ; une rente fictive par mois de passage et une au terme, `vap_rente()` (`lois` = `maintien_invalidite`, `refus` ; rentes arrêtées `hors_domaine` revalorisées par `vap_rente()` en service certain, `lois` = `list(invalidite = list())`) ; poids par `.ponderer_lignes()` ; somme par `somme_montants()`. Sorties : « controle passage <= maintien (passage_fictif_b5e / maintien_fictif_b5) : lignes = 0 » ; « somme des flux de la ligne 40 : 335 » ; « A1 x=45 k=7 s=0.5161290323 L(A)=0.354574838710 L(T)=0.059020000000 rentes=30 hd=0 lignes=10864 valeur=16804.7283939614 » ; « A2 … rentes=37 hd=0 lignes=18050 valeur=8827.9964937391 » ; « A3 … rentes=2 hd=0 lignes=416 valeur=37247.8077033757 » ; « A4 … rentes=28 hd=2 lignes=1428 valeur=3652.9381134240 » ; « A5 … rentes=25 hd=12 lignes=700 valeur=1192.7337682796 » ; « A7 … rentes=27 hd=0 lignes=8910 valeur=16990.5224702736 » ; « A8 … rentes=35 hd=0 lignes=32832 valeur=22893.3665400422 » ; « TOTAL noyau = 107610.0934830955 » ; « A4 sous arret : hors_domaine » ; « E1 (afs 65, 63 ans) : hors_axes » ; « E1 sous afs 62 : 0 » ; « E2 A1 valeur=4801.3509697033 ; A2 2522.2847124969 ; A3 10642.2307723931 ; A4 1043.6966038354 ; A5 340.7810766513 ; A7 4854.4349915067 ; A8 6540.9618685835 » ; « E2 TOTAL noyau = 30745.7409951701 » ; « A8 variante 20 ans : 22997.8513987664 » ; « TOTAL noyau sous pi_T = 0 : 35388.6224726431 » ; « A1 noyau sous pi_T = 1 : 24854.0735717943 ». Les grandeurs x, k, s, L(x, A), L(x, T) sont identiques à celles de M10 à l'affichage.
- **M12** `m3_bords.R` (`probabilite()`, `refus`) : « 600-2 fictive p(63,0), p(61,0), p(60,1), p(21,20), p(20,20), p(58,3), p(58,4) : NA NA 0.860000000000 0.928987811341 0.930047694754 0.864031007752 NA | hors_axes: | hors_domaine: 1 2 7 » ; « passage b5e phi(63,10), phi(61,10), phi(21,6), phi(20,6), phi(19,6), phi(40,5), phi(40,6) : NA 0.00185 0.00220 0.00220 0.00220 0.00000 0.00234 | hors_axes: 1 | hors_domaine: » ; « maintien b5 p(21,0), p(23,0), p(24,0) : 0.800 0.800 0.799 » ; « axes passage : age 0 61 anciennete 0 35 ; maintien : age 0 66 anciennete 0 35 ».
- **Non mesuré en `0.1.1`** : poste des indemnités journalières et provision totale `incapacite` de I6 (la base n'existe pas ; poste existant, mesuré au rang 4b) ; comportement de l'adaptateur `passage_pondere` (rang 4a : les valeurs du § 5.16 bis sont celles que la lettre prescrit, recoupées par les fonctions du noyau qu'il appellera) ; refus `plan_incomplet` de E2 sans `part_securite_sociale_invalidite` et arrêt `parametre_non_determine` de A9 en base d'essai (règles à venir) ; A1 sous `debut_mois` par le noyau.

## 11. Issues ~~proposées (non créées)~~ ***créées sur accord du mainteneur*** (M1291 et suivantes) : **#393** (n° 1) et **#394** (n° 2)

1. **#393**. *Conditionnelle à QB5e-6 (b)* (condition remplie au visa 0d). **Titre** : « engagement : entrée en invalidité hors domaine de la loi de maintien (61 ans) : hypothèse déclarée de survie certaine pour les rentes en service » ; **libellés** : `enhancement`, `needs-triage` ; **corps** :
   > *Rédigé par l'agent actuary (IA).*
   > La spécification de B5e (QB5e-6) admet, pour les rentes fictives de la provision d'invalidité en attente, une entrée `entree_hors_domaine` ∈ {`arret`, `survie_certaine`}. Les rentes d'invalidité en service gardent la lettre de QB5b-4 (a) (arrêt du poste pour une entrée à 61 ans). Deux traitements de la même cellule non publiée de 600-2 coexistent. Proposer l'alignement (même entrée, lue par les deux adaptateurs, une implémentation), avec tableau avant / après (aucun couple ne porte d'entrée à 61 ans en service : I4, I5, *à vérifier*). Rangement proposé : lot B5br.
2. **#394**. **Titre** : « tables : mesure, hors dépôt, de la structure du mois 35 de 600-4 face aux sorties de 600-3 (masse au terme) » ; **libellés** : `needs-triage` ; **corps** :
   > *Rédigé par l'agent actuary (IA).*
   > Pour éclairer le choix de `part_passage_terme` (spécification de B5e, § 5.8) sous les lois de l'ANC : script hors dépôt sur l'extrait du texte en vigueur, n'imprimant que des booléens et des décomptes (M1181) : par âge, f(x, 35) comparé à l(x, 35) − l(x, 36), et part de l(x, 36) dans l(x, 35). Aucune valeur dans le dépôt ; effet sur les résultats : aucun. Par `regulatory` ou `actuary`, avant ou après 0d selon le mainteneur.

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 16/12/2026 | Projet de la consultation 0b (`actuary-approfondi`), non visé : #355 (options, sans trancher), #347 (amendement du § 2.5 de B5), #390, #391 (M1210 confirmée sous statut déclaré ; masse au terme ; entrée hors domaine ; base `construite-attente-01` ; tableau prévisionnel), QB5e-0 à QB5e-12. Mesures M1 à M9. Aucun résultat du dépôt changé. |
| `0.1.1` | 16/12/2026 | Visa 0d du mainteneur du 16/12/2026 (M1291 et suivantes) : QB5e-0 et option recommandée de QB5e-1 à QB5e-12, dont QB5e-6 (b), **sous réserve de P6** (aucun code du rang 4 avant sa lecture par `regulatory` ; réouverture de M1210 si sa lettre diffère) ; options marquées (§ 8 ; annotations aux § 2.3, 3.2, 4.1, 5.1, 5.2, 5.8, 5.9, 5.12) ; issues #393 et #394 créées (§ 11). Seconde passe de 0b (`actuary`) : § 5.16 bis (données des cas A1 à A9, E1, E2 ; valeurs en dur : poste `invalidite_en_attente` de I6 107 610,0934830982) ; annotations des § 5.15 (contrôle de `passage_fictif_b5e` mesuré) et 5.18 ; § 8 bis (questions Q0.1.1-1 sur A8 et Q0.1.1-2 sur la portée de `survie_certaine`, non tranchées) ; mesures M10 à M12. Aucun résultat du dépôt changé. |
