# Spécification de la branche B5b — loi de maintien en invalidité et rentes d'invalidité en service (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 13 décembre 2026 (étape 0b de la branche B5b `claude/invalidite-passage`, PR #373, tête `15e5a62` ; périmètre M1246 : #376 (rang 0, fait), #349 (point 1), #356, #368, #377 ; avis sur #360). Mesures : R 4.3.3, `provie` installé par `R CMD INSTALL --no-docs --no-multiarch` dans une bibliothèque hors dépôt, appels directs aux fonctions du package, scripts hors dépôt (§ 11).*
>
> *Statut : **`0.1.7`, visée** (`0.1.7` du 16/12/2026 : erratum (a) d'une citation du § 5.1 ; `0.1.6` du 15/12/2026 : errata (a) du rang 4b, dont l'erratum du § 2.5 accordé par le mainteneur ; `0.1.5` du 15/12/2026 : errata (a) des § 5.2 et 5.3 validés par `actuary` au rang 4a ; `0.1.4` du 14/12/2026 : erratum (a) du § 4 validé par `actuary` au rang 3 ; `0.1.3` du 14/12/2026 : errata (a) du § 3 validés par `actuary` au rang 2 ; `0.1.2` du 14/12/2026 : annotations et errata de type (a) validés par `actuary` au rang 1, amendement de type (b) des axes du § 2.4 décidé par le mainteneur, M1264). La lettre de la version `0.1.0` a été **visée par le mainteneur le 13/12/2026** (visa 0d : QB5b-0 à QB5b-13, **option (a) de chacune**) ; les noms (formats, colonnes, paramètres, codes d'indicateur) sont la lettre. La version `0.1.1` (seconde passe de l'étape 0b, même jour) porte des **errata datés** (marqués « *Erratum `0.1.1`* ») et les valeurs en dur de la loi fictive et des cas N1 à N11 (§ 2.7 bis, § 5.10 bis, § 11 bis), sans réécrire le texte visé. Historique en fin de document.*
>
> *Renvois : feuille de route, § 1.34 (plan 0a, P0 à P6 ; M1239 à M1257) ; ADR 0009 (annotations du 13 décembre 2026), 0011 (point 13), 0014 (points 13 à 19, 28 à 31) ; spécification de B5 (`b5-arret-de-travail-v1.md`, § 2.2 à 2.5, § 5.1 à 5.7, QB5-2, QB5-4) ; spécification de B4 (§ B.3, § B.8 à B.10) ; recensement de l'arrêt de travail (`recensement-methodes-v1-arret-travail.md`, § 4, § 5.3) ; registre de `docu_actu` (`sources/registre.csv`, commit `53ad3dd`, lignes ANC-600-2-TABLE-2016-12, TABLE-ANC-600-2, ARR-2010-12-24-MAINTIEN) ; #378 et le commentaire issuecomment-7679508739. Ce document ne réécrit rien de ces textes.*
>
> *Résultats modifiés : aucun (document). Prévu : provisions totales nouvelles de `invalidite` au rang 4b (comptes sociaux seuls, § 5.13 ; *erratum `0.1.1`* : lire « § 5.6 »), visa du mainteneur ; aucun des dix-huit couples existants ne change (§ 3.4, M4).*
>
> **Aucune valeur des articles 600-2 à 600-4 n'est citée ni employée (M1181).** Les seuls chiffres de loi viennent de la loi vraie fictive de `v1-modeste-08` et de lois fictives. Le contrôle M5 a été exécuté sur l'extrait du texte en vigueur tenu par `docu_actu`, hors dépôt, et n'imprime que des décomptes et des booléens.

## 0. Objet, sources, mesures

**Objet**, dans l'ordre des rangs (M1246) :
- rang 1, **#349, point 1** : format natif `anc_600_2` de la loi de maintien en invalidité, en import (§ 2) ;
- rang 2, **#356** : règle D03a (H) de la naissance manquante de l'assuré d'un arrêt de travail (§ 3) ;
- rang 3, **#368** : hypothèse déclarée du service des prestations après la fin d'un contrat individuel, une entrée du plan pour deux postes (§ 4) ;
- rangs 4a à 4c, **#377** : postes `rentes_en_service` et `arrerages_echus` de la garantie `invalidite` (§ 5) ;
- avis sur **#360** (§ 6).

**Hors périmètre** : appel du contrôle passage ≤ maintien et #347 (B5e, M1245) ; provision d'invalidité en attente, rentes d'invalidité à constituer, #332 (B5e) ; meilleure estimation (B7) ; tardifs (B5d).

| N° | Script (hors dépôt) | Objet |
|---|---|---|
| M1 | `m1_age.R` | dernière cellule l(x, k + 1) lue, cas du 15/09/1970 – 01/03/2018, par couple de conventions (axe, fin), sans le décalage de `.horloge_rente()$fin` (lecture brute, corrigée par M2) |
| M2 | `m2_noyau.R` | `vap_rente()` sous une loi fictive au pas `an` triangulaire à 62 : arrêt ou valeur selon les conventions de l'axe et de la fin ; énumération de 3 120 cas par convention |
| M3 | `m3_pop.R` | population d'invalidité de `v1-modeste-08` (dossiers, événements, prestations) |
| M4 | `m4_d03a.R` | portée de #356 sur les dix-huit couples |
| M5 | `m5_forme.R` | contrôles de forme proposés (§ 2.3) appliqués au texte en vigueur (extrait de `docu_actu`), sans valeur imprimée |
| M6, M6b | `m6_enum.R`, `m6b.R` | énumération exhaustive (naissances : chaque jour de 1960 à 1963 ; entrées : un jour sur trois de 2012 à 2016 ; 892 671 couples) de x + k_fin + 1, même convention pour l'axe et la fin, deux règles de présence ; cas à 63 décrits |
| M7 | `m7_proto.R` | prototype du poste sur `v1-modeste-08` (RE001, RE004) par `vap_rente()` seule, loi fictive égale à la loi vraie ; vérité sous la règle du simulateur |

## 1. Lecture et conventions

- **Statuts** (E2.25) : exact, asymptotique, approximation numérique, constat de simulation, jugement d'expert. *Vérifié* : mesuré (§ 11) ou lu dans le code ou un texte cité. *Hypothèse* : non mesuré, à mesurer au rang indiqué. *À établir* : point ouvert, sans mesure ni source à ce jour.
- Dates en fin de journée (`instant_date = fin_journee`). Âge à l'entrée : `calculer_age(naissance, date_entree_etat, conventions$age)`.
- Notation : l(x, k) effectif publié à l'âge à l'entrée x et à l'ancienneté entière k (années) ; p(x, k) = l(x, k + 1) / l(x, k) ; B la borne (âge à l'entrée + ancienneté de la dernière cellule remplie).

## 2. Rang 1 — #349, point 1 : format `anc_600_2`

### 2.1 Texte en vigueur et sa forme (aucune valeur)

- **Texte** : art. 61 du règlement ANC n° 2016-12 (« L'article 600-2 est ainsi rédigé : »), homologué par l'arrêté du 26/12/2016, JORF n° 0301 du 28/12/2016, texte n° 31, fac-similé p. 39 à 44 ; en vigueur le 29/12/2016 (*vérifié* par renvoi, M1255 ; registre de `docu_actu`, ligne ANC-600-2-TABLE-2016-12). **Une seule disposition** est lue : celle du texte en vigueur (M1256). Le JO de 2010 et le rectificatif du 3/1/2016 sont l'histoire du texte ; aucune de leurs cellules ne complète le texte en vigueur.
- **Forme** (registre, *vérifié* ; et M5, *mesuré* sur l'extrait) :
  - bloc 1 : années 0 à 20, lignes « 30 ans ou moins » puis 31 à 61 ;
  - bloc 2 : années 21 à 42, lignes 20 à 41 ;
  - 734 valeurs, effectifs entiers, 10 000 à l'année 0 de chaque ligne du bloc 1 ;
  - chaque ligne finit à âge + ancienneté = 62, **sauf la ligne 61, réduite à l'année 0** (M5 : « lignes qui finissent à B : 41 sur 42 ; lignes qui finissent avant : 61 (x + d = 61) ») ;
  - la classe « 30 ans ou moins » porte les années 0 à 20 ; les lignes 20 à 30 commencent à l'année 21 (M5) : aucune cellule n'est publiée deux fois.

### 2.2 Représentation du fichier (QR-3 ; QB5b-1)

**Recommandé : (a) fichier long, une ligne par cellule publiée.** Colonnes, dans cet ordre :

| Colonne | Type | Domaine |
|---|---|---|
| `age_min` | `integer` | NA pour la classe ouverte (« … ans ou moins ») ; sinon égal à `age_max` |
| `age_max` | `integer` | ≥ 0 |
| `anciennete` | `integer` | ≥ 0, années entières |
| `effectif` | `numeric` | fini, ≥ 0 |

- Motifs : chaque cellule publiée est une ligne, lue telle quelle ; la classe ouverte est portée **par le fichier** (`age_min` NA), non par le format ; les deux blocs et leur jonction n'exigent aucune duplication ; aucune cellule vide n'est écrite (le triangle est implicite). La forme correspond, colonne pour colonne, à l'extrait de `docu_actu` (`age_entree_min`, `age_entree_max`, `anciennete`, `lx_retenue`) : l'import se fait par sélection et renommage de colonnes, dans la couche de lecture, hors moteur.
- (b) fichier large fusionné (`age;a0;…;a42`, lignes 20 à 61, cellules vides en NA) : les lignes 20 à 30 recopieraient les valeurs de la classe aux années 0 à 20, soit des cellules écrites qui ne sont pas publiées comme telles ; écarté.
- (c) deux blocs empilés au format large : les lignes 31 à 41 apparaîtraient deux fois ; écarté.
- (d) deux fichiers, un par bloc : `construire_table()` reçoit une table ; écarté.

### 2.3 Contraintes (refus `format_table_inconnu`, première ligne fautive, champ `colonne` renseigné)

1. au moins deux lignes ;
2. `age_max` et `anciennete` renseignés, ≥ 0 ; `effectif` fini, ≥ 0 ;
3. `age_min` NA ou égal à `age_max` ; au plus une classe ouverte (`age_min` NA) ;
4. clé (`age_min`, `age_max`, `anciennete`) unique ;
5. ordre exigé : `age_max` croissant, classe ouverte avant la ligne fermée de même `age_max`, `anciennete` croissante (une même loi a ainsi une seule écriture, donc une seule empreinte) ;
6. âges fermés entiers consécutifs (de la plus petite à la plus grande ligne fermée), sans trou ;
7. pour chaque âge à l'entrée x couvert (lignes fermées et âges ≤ `age_max` de la classe ouverte, à partir de la plus petite ligne fermée) : aucune cellule (x, k) portée à la fois par la classe et par la ligne x ; anciennetés contiguës de 0 à d(x) ;
8. l(x, 0) > 0 ;
9. effectifs non croissants le long de chaque x, **jonction comprise** (classe à l'année 20, ligne x à l'année 21) : c'est la contrainte du raccord (QR-3) ;
10. **borne** : B = max(x + d(x)) ; toute ligne sauf la dernière (plus grand âge) finit à B ; la dernière finit à B ou avant (cas de la ligne 61 du texte en vigueur, lue telle quelle).

Effectifs entiers **non exigés** (QB5b-2 (a)) : l'article ne l'impose pas et la conversion ne lit que des rapports ; une loi certifiée ou une loi de test peut porter des décimales (précédent de `anc_600_3`, § 2.2 de la spécification de B5). L'effectif de 10 000 à l'année 0 n'est pas exigé.

*Mesuré* (M5) sur le texte en vigueur : contraintes 3 à 10 satisfaites (« cellules en double : 0 », « anciennetés contiguës : TRUE », « non croissant le long de chaque x (jonction comprise) : TRUE », « ordre déjà respecté : TRUE », B = 62). Le format accepte donc le texte en vigueur sans retouche.

> *Annotation `0.1.2` (14/12/2026, type (a), validée par `actuary` au rang 1 ; questions de `coder-approfondi` et de l'`audit` léger)* :
> - **Contrainte 1** : refus sans colonne ni ligne (fichier entier ; précédent des autres formats, `R/tables.R`, refus « au moins deux lignes »).
> - **Contrainte 6** : au moins une ligne fermée. La classe ouverte touche la plus petite ligne fermée f0 (`age_max` de la classe ≥ f0 − 1), sinon refus sur la première ligne de f0, colonne `age_max`.
> - **Contrainte 7** : la classe ouverte, prise seule, porte les anciennetés 0 à d_c sans trou (contrôle sans condition) ; chaque ligne fermée x ≤ `age_max` de la classe commence donc à d_c + 1 (jonction unique, contrainte 9). Au moins un âge à l'entrée a une trajectoire de deux anciennetés (refus sans ligne, colonne `anciennete`). Les âges inférieurs à f0 ont pour trajectoire la classe seule.
> - **Contrainte 10**, lettre précisée : B = max(x + d(x)) **sur tous les âges de l'axe**, âges couverts par la seule classe compris. Toute trajectoire d'un âge x ≥ f0 finit à B, sauf celle du dernier âge de l'axe, qui finit à B ou avant ; les âges inférieurs à f0 peuvent finir avant B (19 + 20 = 39 au texte en vigueur). Conséquence : `age_max` de la classe ≤ f1 + 1, f1 étant la plus grande ligne fermée.
> - **Présentation des refus** : clé en double, colonne `anciennete`, seconde occurrence ; cellule portée par la classe et par une ligne fermée, la cellule de la ligne fermée ; ligne finie avant B, sa dernière cellule, colonne `anciennete`.


### 2.4 Conversion (résultat exact)

- `convertir_maintien()` réemployée (seule implémentation de q = 1 − l₁/l₀ par `convertir_lx_qx()`, G1), sur la trajectoire de chaque âge x reconstituée par la règle de la contrainte 7, pas `an`.
- Axes : `age` de 0 au dernier âge (61), `anciennete` de 0 à B − (plus petite ligne fermée) − 1 (41 pour le texte en vigueur).
- Âges inférieurs à la plus petite ligne fermée (0 à 19) : valeurs de la classe ouverte aux anciennetés qu'elle publie (0 à 19 pour p, p(x, 19) = l(≤30, 20) / l(≤30, 19)) ; même principe que `.ligne_ouverte()` (valeur publiée pour les âges que la ligne couvre). Au-delà : NA (QR-2, § 2.6).
- p(x, k) NA dès que l(x, k + 1) n'est pas publiée : **hors domaine** (QB5-4 (a), M1195, M1256), arrêt de l'unité par `probabilite()` (attribut `hors_domaine`), jamais extrapolé.
- Aucune interpolation entre âges ni valeur mensuelle construite (ADR 0009, précision 1).

> *Amendement `0.1.2` (14/12/2026, type (b), **décision du mainteneur**, M1264)* : la lettre des axes ci-dessus contredisait, dans le même paragraphe, la règle « hors domaine, jamais extrapolé » (sur la ligne f0 = 20, le point (20, k ≥ 42) était hors des axes et rendait p(20, 41) sous `derniere_valeur` ; mesure d'`actuary` du 14/12/2026). Elle est remplacée par : « Axes : `age` de 0 au dernier âge + 1, `anciennete` de 0 à K = max d(x) (âges couverts par la seule classe compris). La dernière ligne et la dernière colonne sont entièrement NA. **Aucun point n'est hors des axes : tout point au-delà des cellules publiées est hors domaine** (QB5-4 (a), M1256). Texte en vigueur : `age` 0 à 62, `anciennete` 0 à 42. Sans classe ouverte, les âges inférieurs à f0 sont hors domaine (QB5b-5 (a)). » Les valeurs publiées, la borne et l'empreinte ne changent pas ; `convertir_maintien()` n'est pas modifiée (la ligne et la colonne NA sont ajoutées à la matrice des effectifs avant la conversion).


### 2.5 Borne : lue dans le fichier, restituée, indicateur (QB5b-3)

- B est **calculée à la construction** (contrainte 10), jamais fixée par le code ; portée par `origine$borne` de la `table_provie` (champ ajouté à `origine` pour ce seul format ; les autres formats sont inchangés).
- **Restitution recommandée (a)** : une ligne d'indicateur par poste lecteur et par valeur d'`age_fin_service` de sa population, `regle` = `borne_loi_maintien`, `valeur_regle` = B, `valeur_retenue` = `age_fin_service`, `depassement` = `age_fin_service` > B, `detail` « usage=…;identifiant=…;id_garantie_souscrite=… ». Toujours émise (information quand FALSE), **y compris quand le poste est arrêté** (c'est l'explication de l'arrêt `hors_domaine`). La borne atteint ainsi le rapport par `indicateurs`, sans colonne nouvelle ; la fiche est inchangée dans sa structure (la borne est déterminée par l'empreinte de la table).
- (b) colonne `borne` dans `fiche$parametres_retenus$tables` : change la structure de la fiche des dix-huit couples (régénération) ; non recommandé.

> *Erratum `0.1.6` (15/12/2026, type (a), accord du mainteneur du même jour ; rang 4b)* : restitution (a), lire « une ligne par poste lecteur et par **garantie souscrite** de sa population (garanties souscrites des dossiers qui ont au moins une rente dans la population du § 5.3, unités arrêtées comprises) dont `age_fin_service` est lu » au lieu de « par valeur d'`age_fin_service` » : le `detail` nomme une seule garantie souscrite. Mesuré au rang 4b : une ligne pour I4 (GS012), trois pour I5 (GS1, GS2, GS4).

### 2.6 Irrégularités (QR-1, QR-2 ; visa 0d)

**QR-1 — entrée en invalidité à 61 ans, et à 62 ans et plus** (QB5b-4).
- Ligne 61 : seule l(61, 0) est publiée ; p(61, 0) n'est pas défini. Précision sur la lettre de la fiche (« hors domaine dès l'année 1 ») : la survie est indéfinie **dès le premier instant postérieur à l'entrée** (la fraction de l'année 0 lit q(61, 0)). Une rente d'un entrant à 61 ans qui a un terme dû après l'arrêté arrête son unité, **donc le poste** (règle des arrêts de la branche des rentes, spécification de B4, § B.10).
- Entrée à 62 ans et plus : hors de l'axe `age`. Sous `hors_axes = refus` : arrêt `hors_axes` ; sous `derniere_valeur` : le point est ramené à la ligne 61, dont la cellule est NA, donc arrêt `hors_domaine`. Sans terme dû après l'arrêté (fin à 62 ans déjà atteinte), aucune loi n'est lue et l'unité vaut 0 (branche « sans loi » du noyau), sans arrêt.
- Options : **(a) recommandée** : hors domaine, lu tel quel (M1256 : aucune cellule complétée d'une autre version ; la cellule de 2010 n'est pas reprise) ; l'indicateur de borne et l'identifiant d'arrêt nomment le dossier ; (b) survie certaine sur la fin de service d'un entrant à 61 ans, entrée du plan sans défaut, `jugement_expert` prudent ; (c) rattachement déclaré à la ligne 60 pour l'année 0, `jugement_expert`. Motif de (a) : (b) et (c) construisent une probabilité que le texte ne publie pas ; l'enjeu par rente est de moins d'un an d'arrérages, mais l'arrêt bloque le poste entier : à rouvrir par une issue si un portefeuille réel en porte.

**QR-2 — entrée avant 20 ans** (QB5b-5).
- Années 0 à 20 : couvertes par la classe « 30 ans ou moins » (valeur publiée), sans indicateur.
- Au-delà : le bloc 2 commence à la ligne fermée « 20 » ; p(x, 20) (qui lit l(x, 21)) n'est pas publié pour x < 20.
- **La lecture « hors des axes » du plan 0a n'est pas représentable** sans changer `probabilite()` : le point (x < 20, k ≥ 20) est à l'intérieur des deux axes, sur une cellule NA ; `probabilite()` le classe hors domaine (contrat partagé, ADR 0010, point 15). Options :
  - **(a) recommandée** : hors domaine (même règle que les cellules vides, QB5-4 (a)), arrêt ;
  - (b) rattachement déclaré au plan : âge à l'entrée lu = max(x, plus petite ligne fermée, lue dans la table), `jugement_expert`, code de l'indicateur `rattachement_premiere_ligne` par unité. Exact aux années 0 à 20 (même classe), hypothèse au-delà ; un entrant à 18 ans atteint l'ancienneté 42 à 60 ans : les anciennetés 43 et 44 restent hors de l'axe (`hors_axes` du plan).
- Motif de (a) : même lecture que QR-1, aucune entrée de plan nouvelle ; un assuré entré en invalidité avant 20 ans et encore en service plus de 20 ans plus tard est un cas rare dont l'arrêt se voit.

> *Erratum `0.1.2` (14/12/2026, type (a))* : QR-1, entrée à 62 ans et plus : lire « hors domaine sous toute déclaration (ligne 62 entièrement NA, § 2.4 amendé ; le classement de B4 § A.6 donnait déjà ce résultat, la ligne 61 étant entièrement NA), arrêt `hors_domaine` » au lieu de « Sous `hors_axes = refus` : arrêt `hors_axes` ; sous `derniere_valeur` : … arrêt `hors_domaine` ». QR-2, option écartée (b) : lire « les anciennetés 43 et 44 seraient hors domaine » au lieu de « restent hors de l'axe ».


### 2.7 Critères et cas de test (loi fictive `maintien_invalidite_fictif_b5b`, statut `fictive`)

- Loi fictive au format (a), forme du texte en vigueur (classe « 30 ans ou moins », lignes 31 à 61 au bloc 1, lignes 20 à 41 au bloc 2, ligne 61 à l'année 0, B = 62), effectifs écrits en littéraux, provenance « loi fictive, sans source (tests B5b) ». Valeurs : **à établir** par `coder-approfondi` (formule de construction à écrire en commentaire, la table fait foi), sur le modèle de `maintien_fictif_b5`.
- Un cas de refus par contrainte 1 à 10, champ `colonne` renseigné.
- Conversion à valeurs en dur : p(25, 5) = p(30, 5) (classe) ; p(25, 20) = l(25, 21) / l(≤30, 20) (jonction) ; p(18, 20) NA (QR-2 (a)) ; p(61, 0) NA (QR-1 (a)) ; p(60, 1) défini, p(60, 2) NA ; `origine$borne` = 62 ; une loi fictive de borne 60 rend `origine$borne` = 60 (borne lue, non fixée).
- `probabilite()` : (61, 0) hors domaine ; (62, 0) hors des axes ; (40, 42) hors des axes ; (40, 22) hors domaine.
- `grep` cité : aucune valeur de l'ANC dans `R/`, `tests/`, `inst/` (M1181) ; dix-huit couples `identical()`.

> *Erratum `0.1.2` (14/12/2026, type (a))* : « champ `colonne` renseigné » se lit « quand la contrainte porte sur une colonne ; la contrainte 1 ne porte ni colonne ni ligne, et le volet 3 de la contrainte 7 porte la colonne `anciennete` sans ligne ». La ligne `probabilite()` se lit : « (18, 20), (61, 0), (60, 2), (40, 22), (62, 0), (63, 0), (40, 42), (20, 42) et (20, 43) hors domaine, attribut `hors_axes` vide, sous `refus` comme sous `derniere_valeur`, sans erreur sans déclaration ; axes `0:62` et `0:42` ; `origine$borne` = 62 » (§ 2.4 amendé).


> *Annotation `0.1.1`* : les valeurs « à établir » de la loi fictive sont fixées au § 2.7 bis ; la formule y est donnée, mais **la table écrite en littéraux fait foi**, contrôlée par les sommes de contrôle du § 2.7 bis.

### 2.7 bis Loi fictive `maintien_invalidite_fictif_b5b` : valeurs (version `0.1.1`, M8)

**Effectifs fictifs, sans source** (provenance « loi fictive, sans source (tests B5b) », statut `fictive`) : forme du texte en vigueur (§ 2.1), **aucune valeur de l'article 600-2** (M1181) ; la ressemblance s'arrête à la disposition des cellules. Construction (R, `round()` à l'unité ; à recopier en commentaire du fichier de test, les littéraux faisant foi) :

| Cellules | Années | Effectif |
|---|---|---|
| classe « 30 ans ou moins » (`age_min` NA, `age_max` 30) | 0 à 20 | l(≤30, k) = round(10 000 × 0,92^k) |
| lignes fermées x = 31 à 60 | 0 à 62 − x | l(x, k) = round(10 000 × (0,92 − 0,002 (x − 30))^k) |
| ligne fermée 61 | 0 seule | l(61, 0) = 10 000 |
| lignes fermées x = 20 à 30 (bloc 2) | 21 à 62 − x | l(x, k) = round(l(≤30, 20) × (0,93 − 0,001 (x − 20))^(k − 20)), avec l(≤30, 20) = 1 887 (valeur arrondie) |

Sommes de contrôle (*mesuré*, M8) : **734 lignes** ; **somme des effectifs 2 586 271** ; plus petit effectif 382 ; B = 62 ; 41 lignes fermées sur 42 finissent à 62 (la ligne 61 finit à 61) ; trajectoires non croissantes, jonction comprise : TRUE. Fichier canonique (en-tête `age_min;age_max;anciennete;effectif`, séparateur `;`, NA écrit vide, entiers sans décimale, fins de ligne LF, ordre de la contrainte 5) : **md5 `803eb3c7f408bcb0a7c4b80e7d72cebc`** (`tools::md5sum()`). L'empreinte de la `table_provie` est celle de l'algorithme du package, mesurée par `coder`.

Valeurs à retrouver en dur (*résultat exact* : rapports d'entiers lus dans la table) :

| Cellule ou rapport | Valeur |
|---|---|
| l(≤30, 5), l(≤30, 6), l(≤30, 19), l(≤30, 20) | 6 591 ; 6 064 ; 2 051 ; 1 887 |
| l(25, 21) ; l(45, 0), l(45, 1), l(45, 2) ; l(60, 1), l(60, 2) ; l(61, 0) | 1 745 ; 10 000, 8 900, 7 921 ; 8 600, 7 396 ; 10 000 |
| p(25, 5) = p(30, 5) = 6 064 / 6 591 (classe) | 0,92004248217266 |
| p(31, 5) (ligne fermée, distinct de la classe) | 0,918085595950299 |
| p(25, 20) = l(25, 21) / l(≤30, 20) = 1 745 / 1 887 (jonction) | 0,924748277689454 |
| p(60, 1) = 7 396 / 8 600 | 0,86 |
| p(18, 20) ; p(61, 0) ; p(60, 2) ; p(40, 22) | NA (hors domaine) |

Variante de **borne 60** (§ 2.7, « borne lue, non fixée ») : même construction, cellules des lignes fermées telles que x + k ≤ 60 et x ≤ 60 (classe inchangée) ; `origine$borne` = 60 ; valeurs non mesurées ici (seul `origine$borne` est attendu).


### 2.8 Écarts à corriger (#378, M1257 ; relevés ici, non corrigés)

| Lieu | Lettre actuelle | Correction proposée |
|---|---|---|
| `recensement-methodes-v1-arret-travail.md:108` | 600-2 « triangulaire (cellules vides au-delà d'un âge atteint voisin de 62 ans) » | « borne lue dans le fichier (62 au texte en vigueur, art. 61 de 2016-12), ligne 61 réduite à l'année 0 » |
| `recensement-methodes-v1-arret-travail.md:114` | « les lignes … "30 ans ou moins" couvrent tous les âges inférieurs » | vrai au bloc 1 seulement ; au bloc 2, ligne fermée « 20 » (§ 2.6, QR-2) |
| `recensement-methodes-v1-arret-travail.md:115` | « au-delà de la dernière cellule non vide de 600-2 : point hors axes » | « hors domaine » (QB5-4 (a), M1195, M1256) ; seules l'âge > 61 et l'ancienneté > 41 sont hors des axes |
| `recensement-methodes-v1-arret-travail.md:203` (§ 5.3, « Limite ») | « points hors axes, traités selon `hors_axes` » | « hors domaine, arrêt, indicateur `borne_loi_maintien` » |
| `b5-arret-de-travail-v1.md:122` | « triangulaire au-delà de l'âge atteint 62, lecture R-AT2 » | ajouter : « texte en vigueur : art. 61 de 2016-12 ; borne lue dans le fichier » |
| `b5-arret-de-travail-v1.md:124` | « une rente d'invalidité dont l'`age_fin_service` dépasse l'âge atteint 62 est arrêtée » | « dépasse la borne B de la loi déclarée » ; et entrant à 61 ans (QR-1) |
| `b5-arret-de-travail-v1.md:870` (§ 9, point 5) | point 5 « ouvert » | soldé par le § 2.8 de la présente spécification (annotation à porter par `architect` ou la session) |
| `b5-arret-de-travail-v1.md:895` (QB5-7) | « Trois irrégularités de 600-2 (ligne 61, entrée avant 20 ans, jonction des blocs) » | lettre exacte pour le texte en vigueur ; ajouter le renvoi à la présente spécification (QR-1 à QR-3) |

> *Erratum `0.1.2` (14/12/2026, type (a))* : dans la correction proposée pour `recensement-methodes-v1-arret-travail.md:115`, lire « aucun point n'est hors des axes pour le format `anc_600_2` (§ 2.4 amendé) » au lieu de « seules l'âge > 61 et l'ancienneté > 41 sont hors des axes ».

Les écarts de la recherche (`2026-12-10-lectures-regulatory-b5-r-at.md:33`, `2026-11-07-cadre-provisionnement-vie.md:132`) et de la documentation de fond vont au passage de `docwriter` (M1257).

> *Annotation du 16 décembre 2026 (#378, M1276)* : les corrections de ce tableau sont **versées** par la session principale, en annotations datées et sans réécriture du texte d'origine, dans l'en-tête de `recensement-methodes-v1-arret-travail.md` et dans celui de `b5-arret-de-travail-v1.md` (version `1.1.3`) ; celles des deux rapports de recherche, en errata d'en-tête rédigés par `regulatory` (#378). La documentation de fond est corrigée par `e76c54d` (passage de `docwriter` de B5b).

## 3. Rang 2 — #356 : règle D03a (H) de la naissance de l'assuré

### 3.1 Règle (QB5b-6)

- **Recommandé (a) : âge déclaré à l'entrée dans l'état.** Paramètre du poste `age_entree_d03a` (entier, 16 à 70), sans défaut, dans `postes$incapacite$indemnites_journalieres_en_cours$parametres` et `postes$invalidite$rentes_en_service$parametres` (un par poste : l'âge à l'arrêt et l'âge à l'entrée en invalidité n'ont pas la même distribution).
  - Naissance imputée = `ajouter_mois(date_entree_etat, −12 × age_entree_d03a)` ; âge à l'entrée lu ensuite par `calculer_age()` sous `conventions$age` (égal au paramètre sous `revolu` et `millesime` : *hypothèse*, test au rang 2 ; 29 février compris).
  - Une seule implémentation (fonction de `donnees` ou d'`engagement`, sans point), lue par les deux adaptateurs : axe `age` des lois de 600-3 et de 600-2, fin par `age_fin_service`.
  - Unité au statut `jugement_expert`, code D03a dans `hypotheses_defaut`.
- (b) loi d'âge déclarée, mélange exact (précédent de `loi_age_enfant`, #100) : central, mais une sous-rente par âge et un poids par sous-rente ; coût sans cas mesuré.
- **Sens de l'effet** : non monotone (âge plus élevé : maintien en incapacité plus long sous les lois usuelles, mais fin par `age_fin_service` plus tôt) ; aucune valeur déclarée n'est prudente par construction. C'est un jugement d'expert documenté par son motif ; la sensibilité se lit sur un second plan (E2.5).

> *Erratum `0.1.3` (14/12/2026, type (a), validé par `actuary` au rang 2 ; question de `coder-approfondi`)* : la puce « Naissance imputée… » se lit : « Naissance imputée = `naissance_imputee_d03a(date, age_entree_d03a)`, `date` étant la date d'entrée retenue par le calcul (§ 3.1 bis) : la date la plus tardive à laquelle l'âge révolu à `date` vaut `age_entree_d03a`, soit `ajouter_mois(date, −12 × age_entree_d03a)`. Exception : si `date` est un 29 février et que l'année `date` − âge est commune, la naissance imputée est le 28 février de cette année (règle de l'enfant, spécification de B4b, erratum 1.0.3, #100 ; une seule fonction, sans point, lue pour l'enfant et pour l'assuré). `age_entree_d03a` est un **âge révolu**. L'âge lu par `calculer_age()` est égal au paramètre sous `revolu`, `millesime` et `plus_proche` : *résultat exact*, confirmé par l'énumération de 622 765 cas (dates d'entrée du 01/01/2000 au 31/12/2030, âges 16 à 70). La lettre antérieure (`ajouter_mois()` seule) donnait âge − 1 sous `revolu` pour une entrée un 29 février d'une année dont l'année de naissance est commune (328 cas sur 622 765). » **Limite déclarée** : sous `conventions$age = naissance_31_decembre`, la naissance imputée est reportée au 31 décembre comme toute naissance lue ; l'âge lu vaut le paramètre si la date d'entrée tombe au plus tard le 1er juillet ou le 31 décembre, et le paramètre − 1 sinon (*résultat exact*, énumération : 622 765 / 622 765). Alternative écartée : une imputation dépendant de la convention (elle changerait la naissance sous `millesime`, donc la fin par `age_fin_service`, et séparerait l'imputation de l'enfant de celle de l'assuré). Aucun couple ne déclare `naissance_31_decembre`.
>
> *Erratum `0.1.3`, § 3.1 bis (nouveau, type (a))* : la date d'imputation est la date d'entrée retenue par le calcul (origine de l'ancienneté : survenance initiale sous D08 H, survenance du sinistre en S4). Si elle est inconnue, la survenance initiale non lue sous D08 H comprise, l'unité est arrêtée sous `parametre_non_determine`.

### 3.2 Obligation (QB5b-7)

- **Recommandé (a) : exigée seulement si une unité de la population porte une naissance manquante sous D03a `regle`** (refus `plan_incomplet` levé à la lecture, nommant le chemin ; précédents : `.requerir()` de D07c, refus `plan_incomplet` de `facteur_revalorisation()`). Un plan qui ne la déclare pas reste valide tant qu'aucune unité n'en a besoin : I1 et I2, qui déclarent D03a `regle` pour `tous`, gardent leur plan et leur fiche.
- (b) exigée par le validateur du plan dès que D03a `regle` est déclaré pour le poste : I1 et I2 deviendraient `plan_incomplet` ; leurs plans et fiches changeraient (régénération, visa d'`actuary`, provisions inchangées).

> *Erratum `0.1.3` (14/12/2026, type (a), validé par `actuary` au rang 2)* : « levé à la lecture » se lit au sens de la spécification de B2, § 6.2 (M756) et de la spécification de B4b, § 4.7 (M1149) : le refus `plan_incomplet` est un **refus de lecture de rang R1**. Il n'est levé que si le poste n'est arrêté par aucune autre source, après les R2 du poste et après le R1 de D03c ; l'unité en cause n'est pas calculée. Les précédents cités (`.requerir()`, `facteur_revalorisation()`) justifient la nature du refus, non son rang. *Complément (portée en S3 et S4, validé par `actuary` au rang 2, après l'audit léger)* : « une unité de la population » comprend les unités en S3 et S4. Aucune survie ni durée n'y est lue : la valeur ne dépend pas de la naissance imputée (constat sur la base construite : DI7, 636,30 avec et sans imputation ; le noyau ne lit pas la naissance d'une unité dont tous les termes sont échus). L'unité est pourtant classée `jugement_expert` avec le code D03a, et le paramètre reste exigé. **Limite déclarée** : classement prudent, sans effet sur la valeur. L'alternative (statut exact sans imputation) demande que le noyau `vap_rente()` admette une naissance manquante pour une unité sans terme futur (`.controler_tranches()` l'interdit), ce qui touche un contrat partagé (ADR 0010, point 15) ; elle est renvoyée à l'issue #381 (créée le 14/12/2026, M1267), avec l'arrêt `parametre_non_determine` des unités en S3 et S4 sans naissance hors D03a `regle` (M1228).

> *Erratum `0.1.6`, § 3.1 bis (15/12/2026, type (a) ; rang 4b)* : sinistre sorti de l'état payeur (§ 5.3), sortie sans motif comprise (M1269) : la date d'imputation est la date de sortie. Aucune loi n'est lue, et la fin par l'âge est postérieure à la sortie tant que `age_entree_d03a` < `age_fin_service` (résultat exact, par l'expression), donc la valeur ne dépend pas de l'imputation. Alternative écartée : la date de passage en invalidité, que l'automate ne rend pas pour un sinistre sorti et qui pourrait tronquer des échus observés. Âge déclaré incompatible avec les paiements observés : #384.

### 3.3 Sous X et sous S

Inchangés : sous X, l'unité est hors population (code existant) ; S n'est pas admis pour les familles qui lisent la colonne.

### 3.4 Effet sur les dix-huit couples (*mesuré*, M4)

| Couples | Garanties au plan | D03a déclaré | Assurés d'un arrêt de travail sans naissance |
|---|---|---|---|
| J1, J2, C1 à C4, V1, V2 | `deces` | non | 0 |
| J3, J4 (`v1-modeste-07`) | `deces` | `regle` (CS et S2, `tous`) | **1** (sur 54), sans lecteur : aucune garantie de l'arrêt de travail au plan |
| R1 à R5 | rentes de conjoint et d'éducation | `regle` | 0 |
| I1, I2 (`v1-modeste-08`) | `incapacite` | `regle` (CS et S2, `tous`) | 0 (0 dans toute la base) |
| I3 (`construite-arret-01`) | `incapacite` | non | 0 |

Conclusion : **aucun couple ne change** sous l'option (a) de QB5b-7 (*mesuré* pour la population ; l'invariance des sorties est une *hypothèse* à constater par les batteries au rang 2). Totaux recalculés à la tête (M4) : I1 153 388,387933796 ; I2 78 428,5744648469 ; I3 245 202,642872119, égaux aux valeurs du § 8 de la spécification de B5. Aucun tableau avant / après, aucun visa du mainteneur requis.

### 3.5 Critères (rang 2)

Tests X / H sur la base construite (§ 5.12, cas N1 ; *erratum `0.1.1`* : lire « § 5.10, cas N6 ») : sous X hors population ; sous H avec paramètre, valeur en dur, `jugement_expert`, code D03a ; sous H sans paramètre, `plan_incomplet` nommant le chemin ; même règle lue par le poste IJ (variante de K1 de `construite-arret-01`, base d'essai) ; `grep` : une seule fonction d'imputation ; dix-huit couples `identical()`, fiches comprises.

> *Erratum `0.1.3` (critères, validés par `actuary` au rang 2)* : la base construite des rentes d'invalidité vient au rang 4b ; au rang 2, les tests portent sur des variantes en mémoire de `construite-arret-01`, non modifiée. Valeurs en dur (montants à 1e-10, *approximation numérique* du noyau ; identités `identical()`) : DI17B (D08 H), naissance de AS17 manquante, H, âge 40 : 20 920,2424464682, `jugement_expert`, codes `D03a;D08`, `date_entree_etat` 2025-01-05 ; âge 60 : 14 003,9906504445 ; témoin (naissance réelle 1975-02-02) : 20 094,7841747359, code `D08` ; à chaque âge, échéanciers et montants identiques à ceux de la base où AS17 naît le 2025-01-05 moins l'âge ; DI7 (S4), H, âges 16 et 70 : 636,30, `jugement_expert`, code `D03a` ; DI7 sans paramètre : `plan_incomplet`. Rang du refus : DI1 non déterminée (sans EV1) sans naissance, H, sans paramètre : arrêt `parametre_non_determine`, sans refus ; R2 de D03c présent : `declaration_manquante` en premier.

## 4. Rang 3 — #368 : prestations après la fin d'un contrat individuel

### 4.1 Forme de l'entrée (QB5b-8 ; contrat partagé « format du plan »)

- **Recommandé (a) : une entrée de `conventions`**, `conventions$contrat_individuel_termine` ∈ {`maintien`, `fin_contrat`}, sans défaut, lue par les deux postes (`indemnites_journalieres_en_cours`, `rentes_en_service` de `invalidite`) et par `arrerages_echus` de `invalidite` au travers de l'échéancier commun. Précédent : `conventions$limite_age`, admise au schéma et exigée seulement quand une règle la lit.
  - `maintien` : les prestations nées pendant le contrat se poursuivent après sa fin (lecture actuelle, implicite) ;
  - `fin_contrat` : fin déterministe à `contrats.date_fin` (ajoutée aux fins de la tranche) ;
  - dans les deux cas, unité concernée abaissée à `jugement_expert` et une ligne d'indicateur par unité, `regle` = `contrat_individuel_termine`, `valeur_regle` NA, `valeur_retenue` NA, `depassement` NA, `detail` « id_dossier=…;id_contrat=…;date_fin=…;hypothese=maintien|fin_contrat » (les codes de `hypotheses_defaut` sont réservés aux défauts du dictionnaire).
- (b) un paramètre par poste, égalité contrôlée (précédent QB4b-5) : deux écritures de la même hypothèse, contre la lettre de #368.
- (c) section nouvelle du plan : `SECTIONS_PLAN` changerait, donc toutes les fiches.

### 4.2 Portée et obligation

- **Unité concernée** : contrat de `nature_contrat` = `individuel` dont la `date_fin` est visible à l'arrêté et antérieure à la fin de la dernière tranche de l'unité.
- **Obligation conditionnelle** (P2.1 (c)) : l'entrée n'est exigée que si une unité concernée existe (refus `plan_incomplet` à la lecture) ; elle est admise sinon et restituée dans la fiche. Aucun couple n'a d'arrêt de travail sur contrat individuel (corps de #368 ; *rapporté*, non remesuré ici) : dix-huit couples `identical()`, fiches comprises.
- **Lecture de texte** (pour `regulatory`, en aval) : pour un contrat individuel, aucun texte lu ne fonde le maintien (art. 7 de la loi n° 89-1009 vise les assurés « garantis collectivement », erratum `1.1.2` du § 5.2 de la spécification de B5).
- **Limite** : les rentes de conjoint et d'éducation sur contrat individuel ne lisent pas l'entrée (hors périmètre).

> *Erratum `0.1.4` (14/12/2026, type (a), validé par `actuary` au rang 3 ; aligné sur M1261)* : § 4.1, « fin déterministe à `contrats.date_fin` » se lit « fin déterministe au **lendemain** de `contrats.date_fin`, dernier jour couvert (M1261), fin exclusive de la tranche ». § 4.2, « date_fin … antérieure à la fin de la dernière tranche » se lit « `date_fin` + 1 antérieur à la fin exclusive de la dernière tranche sans l'hypothèse ; unité sans tranche non concernée ». Motif : lu à la lettre, le texte rendait concerné un contrat terminé la veille de la fin exclusive de la tranche, sans effet sur le montant. Rang du refus : refus de lecture R1, après les arrêts du poste, les R2 et les R1 de D03c puis de D03a (spécification de B4b, § 4.7, erratum 1.0.9 : ordre entre motifs d'un même rang, jugement d'expert sans effet sur un montant). `nature_contrat` NA : refus en amont (`manquant_obligatoire`), la branche n'est pas atteinte. Valeurs du rang 3 (variantes en mémoire de `construite-arret-01`, DI1 sur contrat individuel, plan de I3) : `fin_contrat`, `date_fin` 2026-06-30 : 9 250,5916291366 (retrouvé par la troncature de l'échéancier sous `maintien`) ; 2025-12-14 : 707 ; 2025-11-15 : 0, aucune tranche ; `maintien` : 22 632,6066029627, `jugement_expert`. Le critère du § 4.3 « valeur en dur sur un cas de la base construite (N7) » est reporté au rang 4b (N7 et N7b sont des cas de `rentes_en_service`, base `construite-invalidite-01`).

### 4.3 Critères (rang 3)

Obligation testée (présente, absente et exigée, absente et non exigée) ; `maintien` : valeur identique à la lecture actuelle, statut abaissé, ligne d'indicateur ; `fin_contrat` : valeur en dur sur un cas de la base construite (N7) ; une seule entrée lue par les deux postes (`grep` du chemin cité) ; dix-huit couples `identical()`, fiches comprises.

## 5. Rangs 4a à 4c — #377 : rentes d'invalidité en service

### 5.1 Catalogue (rang 4a ; QB5b-9 pour le rattachement)

- `garanties.csv` : `invalidite,arret_travail,v1`.
- `etats.csv` : inchangé (`invalidite`, individu `assure`, non absorbant ; `clos`, `deces`, `retraite` existent).
- `transitions.csv` : `invalidite,clos,maintien_invalidite,an,age_anciennete,` et `invalidite,deces,maintien_invalidite,an,age_anciennete,` (un usage, deux transitions : loi non décomposée, `causes_multiples` TRUE, ADR 0014, point 19, précision 2). La retraite est une fin déterministe (`age_fin_service`), hors des transitions (point 13).
- `usages_tables.csv` : `invalidite,maintien_invalidite,maintien,age;anciennete,FALSE`.
- `flux.csv` : `invalidite,arrerage,rente_periodique,invalidite,taux_rente;age_fin_service` et `invalidite,frais,frais,invalidite,`.
- `postes.csv` : `invalidite,rentes_en_service,engagement,dossiers,,,psap_arret_travail,TRUE,vap_rente,` et `invalidite,arrerages_echus,engagement,dossiers,,,psap_arret_travail,TRUE,termes_echus_non_payes,`.
- **`arrerages_echus` dans le périmètre** : la branche des rentes exige, pour toute garantie, un poste de chaque méthode (`.poste_methode()`, `R/engagement.R`, erreur interne sinon) ; les deux postes partagent l'échéancier (ADR 0014, point 23), sans code propre.
- `lectures.csv` : colonnes arrêtées par `coder`, contrôlées par `audit` (celles de B4 pour `rentes`, `evenements` (dont `categorie_invalidite`), `prestations`, `dossiers`, `garanties_souscrites`, `parametres`, `contrats` ; `assures.date_naissance` à la place de `famille`).
- **Rattachement** : `psap_arret_travail` pour les deux postes (*établi* : M83, interprétation 3 du 07/11/2026 ; matrice de 0r de B5, ligne « Rentes d'invalidité en service » : 143-12 (provisions, **2.** ; *erratum `0.1.1`* : la `0.1.0` écrivait « 1. », qui vise l'incapacité de travail et les rentes en attente), PSAP, chargement de 143-11). Aucune valeur nouvelle de la liste fermée. **Point pour `regulatory`** : `CONTEXT.md:60` (précisé par #376) range « en pratique les rentes en service » sous la provision mathématique des rentes (R343-7, 1°), alors que `CONTEXT.md:61` et M83 rangent les rentes d'invalidité en service en PSAP : les deux lignes se contredisent pour l'invalidité ; lecture à établir par `regulatory` (R343-7, 1° « rentes … mises à la charge » face à la section de l'ANC où figure 143-12), décision du mainteneur si M83 devait changer (QB5b-9).
  > *Erratum `0.1.1` (13/12/2026)* : point **établi** par la lecture de `regulatory` du 13/12/2026 (recueil ANC 2025, empreinte SHA `0d7fb3c8…9766` ; LEGI R343-7 `LEGIARTI000049684158`, L310-1 `LEGIARTI000034386700`). 143-12 figure à la section 4 « Provision pour sinistres à payer », sous-section 2 (risques du 2° de L310-1) ; son point 2 vise « les provisions correspondant aux prestations d'invalidité à verser après le 31 décembre de l'exercice au titre des sinistres d'invalidité en cours à cette date ». 143-2 et 143-3 (section 1, provision mathématique des rentes) ne visent que les risques du 3° de L310-1, que 143-12 exclut. Statut : **interprétation, appui fort** pour la PSAP ; seconde lecture possible, R343-7, 1° (« rentes … mis à sa charge », non défini), écartée par l'avis de `regulatory`. Le mainteneur a retenu QB5b-9 (a) au visa 0d : M83 inchangée. `CONTEXT.md:60-61` est corrigé par `architect` (avec #376, rang 0) ; la présente spécification ne le modifie pas.
  > *Erratum `0.1.7` (16/12/2026, type (a) ; contrôle de `regulatory` du passage de `docwriter`)* : dans l'erratum `0.1.1` ci-dessus, lire « son point 2 vise les « provisions correspondant aux prestations d'invalidité à verser après le 31 décembre de l'exercice au titre des sinistres d'invalidité en cours à cette date » » : le texte (recueil ANC 2025, art. 143-12, provisions, 2.) porte « des provisions », non « les provisions », et le mot ne doit pas figurer entre les guillemets.

### 5.2 Adaptateur : paramétrage de `.rentes_calcul()`, sans seconde implémentation

Ce qui change, lu sur le catalogue ou le dictionnaire, jamais sur un nom de garantie :

1. **Bénéficiaire** : quand l'état payeur a l'individu `assure` (`etats.csv`), la naissance est `assures.date_naissance` de l'assuré du sinistre ; aucune ligne de `famille` n'est lue (`rentes.id_membre` manquant pour `invalidite`, `colonnes.csv:108`). D03a de l'assuré : § 3.
2. **Date d'entrée dans l'état** : date d'entrée dans `invalidite` selon l'automate de l'arrêt de travail (`etats_a_date()`, B5, § 4 : `passage_invalidite` ou `entree_invalidite`) ; un `changement_categorie` ne la change pas (*hypothèse*, test sur K13 de `construite-arret-01` et N4). Lue seulement parce que la loi est de nature `maintien`.
3. **Fin par `age_fin_service`** : `date_atteinte_age(naissance, age_fin_service, conventions$age)` — **la convention de l'axe `age`**, comme l'adaptateur des indemnités, **non** `conventions$limite_age$age` (règle des enfants, B4, § B.3) ; une seule fonction partagée avec `.engagement_indemnites()` (G1). Motif mesuré (M2, § 5.4).
4. **`taux_rente` à dimension `categorie_invalidite`** (`parametres.csv:24`) : lu pour la catégorie en vigueur à l'arrêté (dernier événement d'état portant `categorie_invalidite`, visible à A), par la même règle de dimension que les paliers d'âge (`dimensions_parametre()`). Absent, ambigu ou exclu : `parametre_non_determine`. Catégorie manquante : D03e (H : catégorie déclarée, `jugement_expert` ; X : unité exclue). Le montant reste celui des événements de la rente ; aucun changement de catégorie futur (hypothèse déclarée dans la documentation, restituée par le statut `exact` de la règle : le rapport des taux vaut 1).
   > *Erratum `0.1.5` (15/12/2026, type (a) ; rang 4a, question d'`audit`)* : lire « Catégorie manquante sur l'événement qui l'a fixée : D03e, **traitement H seul** (`defauts.csv:11`) : catégorie déclarée, statut `jugement_expert`, code D03e ; sans déclaration, refus `declaration_manquante` du bilan ; un traitement X est refusé `plan_invalide` » au lieu de « D03e (H : catégorie déclarée, `jugement_expert` ; X : unité exclue) ». Sinistre sorti de l'invalidité au plus l'arrêté (§ 5.3) : aucune catégorie en vigueur, `taux_rente` n'est pas lu (il n'entre pas dans la valeur : rapport des taux 1, échus nominaux seuls) ; la règle « absent : `parametre_non_determine` » ne vaut que pour un sinistre dans l'état payeur.
5. **Règle de taux** (QB5b-10) : pour une garantie de la famille `arret_travail` (`garanties.csv`), la branche rend la ligne `ANC_143_12` (fonction existante `indicateur_anc_143_12()`), refuse la valeur `taux_tarif` et ne rend ni `tarif_vie` ni `A132_1` (règles de la vie, 142-3 et A132-1). Liste unique proposée : `FAMILLES_ANC_143_12 = "arret_travail"` dans `garanties`, lue par `plan` (exigence de `tables$serie_tme` et `fin_fenetre_143_12`) et par `engagement`.
   > *Erratum `0.1.1` (13/12/2026 ; lecture de `regulatory`, décision du mainteneur du même jour)* : le critère « famille `arret_travail` » **omet l'exclusion du dernier alinéa de 143-12** (prestations des contrats d'assurance emprunteur). **Limite déclarée**, sans règle de code : la base de la v1 ne porte pas de contrats emprunteur (décision du mainteneur du 13/12/2026) ; la limite est écrite ici et dans la documentation (passage de `docwriter`, § 8). La portée de 143-12 (éléments du calcul, 2.) pour les rentes en service est *établie* par la même lecture (75 % du TME sur 24 mois, plafond 4,5 %, taux au plus 0 si le TME est négatif). Réserve de `regulatory` maintenue : champ des mutuelles et des institutions de prévoyance, par le champ du règlement ANC, non relu (M1205).
   >
   > *Annotation du 22 décembre 2026 (#385)* : « prestations des contrats d'assurance emprunteur » est plus large que le texte, qui n'écarte pas un contrat emprunteur individuel. Lire, selon la lettre du dernier alinéa de 143-12 : « Ces dispositions ne s'appliquent pas aux prestations issues de contrats d'assurance de groupe souscrits par un établissement de crédit, ayant pour objet la garantie du remboursement d'un emprunt, ni à celles issues de contrats d'assurance couvrant des risques visés au 3° du premier alinéa de l'article L.310-1 du code des assurances. » (JO n° 302 du 30/12/2015, texte 139, lu à l'image par `regulatory` le 17/12/2026, `docs/recherche/2026-12-16-lectures-regulatory-b5e-0r.md`, al. 8). Aucune des deux exclusions n'est une règle du code ; la limite déclarée est inchangée (M1259).
6. **Règle de présence** (QB5b-11) : `prorata_presence` posée par l'adaptateur pour l'état payeur d'individu `assure`, avec la constante `.JOURS_PAR_AN` = 365 (M1197).
   > *Erratum `0.1.5` (15/12/2026, type (a) ; rang 4a, question de `coder-approfondi`)* : sous `prorata_presence`, le premier jour non payé est le **lendemain de `fin_payee`** (règle des indemnités journalières, et paiement au jour du simulateur, `R/simulation.R:1448-1456`), non le premier jour du mois suivant (règle de B4, propre à `presence_debut_mois`). Les valeurs du § 5.10 bis le supposent déjà (N1 : échu de décembre de 31 jours).
7. **Lois** : dérivation existante (`lois_garantie()`) ; pas de sexe (`lit_sexe` FALSE) ; horloge `anciennete an` (`.horloge_rente()`, M = 12 mois), ancre `ajouter_mois(entrée, 12k) − 1` (QB5-3 (a)), testée de bout en bout.
   > *Erratum `0.1.5` (15/12/2026, type (a))* : « pas de sexe » signifie que `tables$maintien_invalidite` est une **entrée simple**, comme `maintien_incapacite` ; une table par sexe (`F`, `M`) est refusée `plan_invalide` (le format `anc_600_2` n'a pas d'axe de sexe ; loi d'expérience par sexe : limite déclarée). Au rang 4b, `ecart_age_conjoint` n'est pas exigé pour un poste `vap_rente` d'une garantie dont l'état payeur a l'individu `assure` ; sous D03a `regle`, c'est `age_entree_d03a` qui l'est (§ 3).

Si l'un de ces points exigeait une seconde implémentation, un amendement de l'interface du noyau ou une composition de lois d'horloges différentes : arrêt (P3 bis, point 4).

### 5.3 Population et situations

- Rentes de dossiers `invalidite` retenus, non exclus pour `engagement`, de couverture non exclue, de classe `service` ou `suspension` (ou `extinction` sous D06 H), selon `rentes_a_date()` (règle de B4) ;
- état du sinistre à A selon l'automate : `invalidite` ; si l'état est `clos`, `deces` ou `retraite` d'effet au plus A alors que la rente est en service, la tranche finit à la sortie (échus seuls, comme S4 des indemnités) ; état non déterminé : `parametre_non_determine` ;
- sinistre en `invalidite` sans rente en service (`non_ouvert`, aucune ligne de `rentes`) : non valorisé (rentes à constituer, B5e), une ligne d'indicateur `invalidite_sans_rente_en_service` par sinistre ; limite.
- **`v1-modeste-08`** (*mesuré*, M3) : RE001 (DO0058, né le 17/02/1963, passage le 23/03/2023, cat2, 20 090 €/an, fin `retraite` le 17/02/2025) ; RE004 (DO0113, né le 17/10/1977, passage le 31/07/2022, cat2, 19 600 €/an, en service) ; RE005 (DO0136, fin `retraite` le 20/07/2024). Population : **RE004 seule à 2025-12-31 ; RE001 et RE004 à 2024-12-31**. Arrérages trimestriels à terme échu, au prorata des jours sur 365 (`R/simulation.R:1448-1456`).

> *Erratum `0.1.5` (15/12/2026, type (a) ; rang 4a, questions d'`audit`)* : (a) la date de sortie de l'invalidité (date d'entrée dans `clos`, `deces` ou `retraite` selon l'automate) est la **fin exclusive** de la tranche : le jour de sortie n'est pas dû, comme en S4 des indemnités journalières et dans le simulateur (`R/simulation.R:1453-1461`) ; (b) l'indicateur `invalidite_sans_rente_en_service` vise le seul sinistre dans l'état payeur dont aucune rente n'a de ligne de `rentes`, ou dont toutes les rentes sont de classe `non_ouvert` ; une rente exclue pour défaut garde son propre signalement, et une rente éteinte alors que l'automate rend `invalidite` (sortie non saisie) n'est pas une rente à constituer : limite déclarée (§ 8), à reprendre en B5e ; restriction codée au rang 4b ; (c) cause `sortie_sans_motif` : traitement à fixer par le mainteneur avant le rang 4b (§ 9) ; (d) précision du § 5.6 : sous un plan à deux référentiels, les hypothèses du poste sont lues sous `comptes_sociaux` (`.REFERENTIEL_RENTE`), seul référentiel calculé.

### 5.4 Convention d'âge et borne : la cellule « 63 » (point P2.1 (d))

- *Mesuré* (M2) : né le 15/09/1970, entré le 01/03/2018, B = 62, loi fictive au pas `an`, `presence_debut_mois` :
  - axe `millesime`, fin `millesime` : x = 48, fin 2032-01-01, dernière cellule l(48, 14) (48 + 14 = 62), valorisée ;
  - axe `millesime`, **fin `revolu`** : x = 48, fin 2032-09-15, dernière cellule 63, **arrêt `hors_domaine`** ;
  - même convention pour l'axe et la fin (`revolu`, `millesime`, `plus_proche`, `naissance_31_decembre`) : 3 120 cas chacune, maximum 62, aucun arrêt.
- La cellule 63 de la mesure rapportée du 13/12/2026 vient donc du **mélange des conventions** (axe sous `conventions$age`, fin sous une convention de naissance réelle), que le point 3 du § 5.2 exclut.
- *Mesuré* (M6, 892 671 couples) sous la même convention : maximum 62 pour `revolu`, `millesime`, `naissance_31_decembre` aux deux règles de présence, et pour `plus_proche` sous `presence_debut_mois` ; **`plus_proche` sous `prorata_presence` : 366 cas à 63** (M6b : né le 31/08/1960, entré le 01/03/2012, x = 52 par égalité de distance, fin le 02/03/2022, dernier jour dû le 01/03/2022, qui est le dixième anniversaire d'entrée : la survie de ce jour lit l(52, 11)). Artefact des années bissextiles dans `plus_proche` (le milieu entre deux anniversaires dépend du nombre de jours de l'année).
- *Remarque `0.1.1`* (lecture de `regulatory` du 13/12/2026) : la convention `naissance_31_decembre` (naissance au 31 décembre le plus voisin) vient de 143-3, qui ne vaut que pour 143-2 (risques du 3°) ; **elle n'est pas prescrite pour l'invalidité du 2°**. Elle figure ici comme valeur admise de `conventions$age`, mesurée parmi d'autres, non comme une règle du texte ; les plans I4 et I5 déclarent `revolu` (§ 5.7).
- Statut : pour `revolu`, `millesime` et `naissance_31_decembre`, **résultat exact** (au dernier instant de survie t < fin, l'anniversaire d'entrée de rang k_fin précède t, et l'âge à cet anniversaire est au moins x + k_fin, donc x + k_fin ≤ âge(t) ≤ 61), confirmé par énumération ; pour `plus_proche`, **constat d'énumération**.
- Traitement (QB5b-12) : **(a) recommandé**, aucune règle propre : hors domaine et indicateur de borne (M1256), limite déclarée avec l'incidence mesurée (366 sur 892 671, soit 0,041 % des couples naissance × entrée de la grille) ; (b) dernier jour dû lu dans la cellule précédente, `jugement_expert` : une valeur construite.
- **P2.1 (d), parts de la queue au-delà d'une borne 60** : sans objet depuis M1256 (une seule disposition, borne 62 du texte en vigueur) ; retirées.

### 5.5 Montant, revalorisation, termes, frais, taux

- Montant : dernier événement de montant de la rente (`ouverture_service`, `modification_montant`), annuel ; revalorisation `revalorisation$rentes$invalidite` (`palier_1er_janvier`, `contrat_en_cours$taux_futur`, `contrat_resilie$taux_futur`), validateur partagé (QB5-15) ; le simulateur ne revalorise pas : plans de `-08` à 0.
- Termes : `periodicite_prestation`, `terme_prestation` de la garantie souscrite ; coupure du noyau (échu au plus A : probabilité 1, nominal, poste `arrerages_echus`).
- **Constante de 365 jours** (M1197) : sous `prorata_presence`, flux d'un jour = montant annuel / 365. Elle **n'est plus neutre** : une année bissextile verse 366/365 du montant annuel (+0,27 %), un trimestre de 92 jours 92/365 et non 1/4. C'est la règle du simulateur (`round(rente × jours / 365, 2)`), donc aucune erreur de convention sur `-08` ; pour un contrat réel, convention à déclarer dans la documentation (jugement d'expert).
- Frais : `frais$invalidite$rentes_en_service$comptes_sociaux$taux_chargement_gestion` et `…$arrerages_echus$…$taux_chargement_psap` (143-11), doubles ≥ 0, exigés.
- Taux : `taux$invalidite$rentes_en_service$comptes_sociaux`, double ; `taux_tarif` refusé (§ 5.2, point 5).

### 5.6 Statut, arrêts, restitution

- Statut `exact` (ADR 0014, point 19, deuxième cas), abaissé par `statut_le_plus_faible()` : D03a (§ 3), D03e, contrat individuel terminé (§ 4), hypothèses H lues (D03f, D06, D07a), point lu hors des axes sous `derniere_valeur`.
- Arrêts : ordre de B4, § B.10 ; `hors_domaine` (borne, ligne 61, QR-2) ; `hors_axes` (âge à l'entrée > 61 sous `refus`) ; `horizon_non_borne` impossible (`age_fin_service` obligatoire, `parametres.csv:25`).
- Codes de `regle` nouveaux : `borne_loi_maintien`, `contrat_individuel_termine`, `invalidite_sans_rente_en_service` ; `ANC_143_12` restitué pour `rentes_en_service`.
- Référentiel : **comptes sociaux seuls** (`.REFERENTIEL_RENTE`, `R/engagement.R:2468` ; *vérifié*). La lettre de #377 (« dans les deux référentiels ») est à corriger : la meilleure estimation des rentes vient en B7.

> *Erratum `0.1.2` (14/12/2026, type (a))* : arrêts, lire « `hors_domaine` aussi pour un âge à l'entrée ≥ 62 ; `hors_axes` sans objet pour `maintien_invalidite` au format `anc_600_2` » au lieu de « `hors_axes` (âge à l'entrée > 61 sous `refus`) » ; dans les abaissements de statut, « point lu hors des axes sous `derniere_valeur` » est sans objet pour cette loi (§ 2.4 amendé). Le § 5.4 (cellule « 63 », hors domaine) devient exact pour tout âge à l'entrée, x = 20 compris. *Ajout au rang 4a (décision du mainteneur du 14/12/2026, M1266)* : `resoudre_tables()` refuse `plan_invalide` une table dont le pas diffère de celui de l'usage (colonne `pas` des usages, lue dans `transitions.csv` ; contrôle unique d'admission, ADR 0014, point 15) : `anc_600_2` sous `maintien_incapacite` et `anc_600_3` sous `maintien_invalidite` sont refusées ; dix-huit couples `identical()`.

> *Erratum `0.1.6` (15/12/2026, type (a) ; rang 4b, M1270)* : sortie sans motif (M1269) : dans la table `dossiers`, `etat` NA (état d'arrivée inconnu), `date_entree_etat` = date d'effet de la sortie ; une ligne `sortie_sans_motif` par sinistre au poste `rentes_en_service`, `valeur_regle`, `valeur_retenue` et `depassement` NA, `detail` `id_sinistre=…;date_sortie=…`. **Limite** : cas atteint seulement sous D05 (sinistre sans prestation) ; avec des prestations, la sortie sans motif est refusée `manquant_obligatoire` et les deux postes sont arrêtés (mesuré) : #382. Codes de `regle` nouveaux au rang 4b : `borne_loi_maintien`, `sortie_sans_motif`.


### 5.7 Plan (méthode `vap_rente`, garantie `invalidite`)

| Chemin | Valeurs | Couple sur `-08` (I4) | Base construite (I5) |
|---|---|---|---|
| `postes$invalidite$rentes_en_service$methode` | `vap_rente` | idem | idem |
| `…$parametres$origine_survie`, `rente_suspendue` | existants | `arrete`, `reprise_certaine` | idem |
| `…$parametres$age_entree_d03a` | entier (§ 3) | absent | 45 |
| `postes$invalidite$arrerages_echus$methode` | `termes_echus_non_payes` | idem | idem |
| `tables$maintien_invalidite` | identifiant, empreinte, `fictive`, `hors_axes` | `maintien_invalidite_vraie_v1_08`, `refus` | `maintien_invalidite_fictif_b5b`, `refus` |
| `tables$serie_tme` | existante, `fin_fenetre_143_12` | `tme_fictive_v1_03`, décalage 1, `decalage_publication` | `tme_fictive_b4`, `mois_clos_arrete` |
| `taux$invalidite$rentes_en_service$comptes_sociaux` | double | 0,015 | 0,025 (dépassement signalé) |
| `frais$invalidite$…` | gestion ; psap | 0,01 ; 0,01 | 0,01 ; 0,01 |
| `revalorisation$rentes$invalidite` | règle, deux taux | `palier_1er_janvier`, 0, 0 | `palier_1er_janvier`, 0,01, 0,01 |
| `conventions$contrat_individuel_termine` | § 4 | absente | `maintien` |
| `conventions` | existantes | celles des références (`exact_exact`, `uniforme`, `revolu`) | idem |

Valeurs des plans : proposées, visées au rang 4b (précédent de QB5-16).

### 5.8 Loi fictive égale à la loi vraie (`maintien_invalidite_vraie_v1_08`)

Format `anc_600_2`, forme du texte en vigueur, constante en âge : l(k) = 10 000 × (1 − 0,0035)^(365 k / 30), littéraux à 15 chiffres significatifs (taux mensuels de la loi vraie : reprise 0,002, décès 0,0015, pas de 30 jours, `loi_vraie.txt:179-180`). Écart de convention : la loi vraie est géométrique par pas de 30 jours, linéaire dans le pas ; la loi fictive est annuelle, `uniforme` dans l'année. Effectifs non entiers (QB5b-2 (a)).

### 5.9 Tableau prévisionnel (*prototype*, M7 ; comptes sociaux ; revalorisation 0, frais 0)

| Grandeur | 2025-12-31 (RE004) | 2024-12-31 (RE001, RE004) |
|---|---|---|
| Termes futurs, taux 0 | 204 445,967539 | 2 579,573919 + 215 087,542084 = 217 667,116003 |
| Échus non payés (nominal) | 4 940,27 | 5 063,78 + 4 940,27 = 10 004,05 |
| Termes futurs, taux 1,5 % | 186 325,686603 | 197 479,497379 |
| Vérité (règle du simulateur), taux 0 | 204 424,126859 (écart +0,0107 %) | 2 579,687623 (−0,0044 %) ; 215 073,844431 (+0,0064 %) |
| Statut | `exact` | `exact` |

- Statut des chiffres : approximation du prototype (tranches écrites à la main d'après la base, premier jour non payé lu sur `prestations`, `vap_rente()` du package, loi construite en mémoire) ; `coder` les retrouve par le poste au rang 4b ou explique l'écart. L'écart à la vérité est une **erreur de convention** (pas annuel uniforme face au pas de 30 jours), aucune erreur d'estimation (loi du plan = loi vraie).
- **Provision totale nouvelle attendue** au plan I4 (taux 1,5 %, frais 1 % sur les deux postes) : ≈ 186 325,69 × 1,01 + 4 940,27 × 1,01 ≈ 193 178 (2025-12-31) ; **à établir** au rang 4b, visa du mainteneur.
- **Incertitude** : une ou deux rentes ; l'aléa de processus domine (une sortie de RE004 en 2026 annule presque tout le poste) ; aucun verdict de validation n'est interprété ; second moment en B5e (#332).
- Choix du couple I4 (QB5b-13) : **(a) arrêté 2025-12-31** (RE004 seule, échu non payé présent) ; (b) 2024-12-31 (deux rentes, dont RE001 à fin proche) ; (c) les deux.

> *Erratum `0.1.6` (15/12/2026, type (a) ; rang 4b, visa du mainteneur du même jour)* : provision totale de I4 établie par le poste : **193 178,6201813833** (`rentes_en_service` 188 188,9434690546 ; `arrerages_echus` 4 989,6767123288 ; statut `exact`). Écart de +0,0040 à la prévision : échu non arrondi (19 600 × 92 / 365) au lieu du paiement arrondi 4 940,27 du simulateur ; le moteur ne fait pas l'arrondi au centime du paiement (convention de règlement).

### 5.10 Base construite `construite-invalidite-01` (fonction de `tests/`, arrêté 2025-12-31 ; M1247)

| Cas | Contenu | Attendu |
|---|---|---|
| N1 | entrée à 45 ans, en service, mensuel échu, payé au 2025-11-30 | valeur en dur ; échu de décembre |
| N2 | entrée à 25 ans (classe « 30 ans ou moins »), ancienneté de part et d'autre de 20 ans au cours de la projection | jonction lue |
| N3 | entrée à 18 ans, ancienneté 19 à l'arrêté | QR-2 : arrêt `hors_domaine` (a) ou rattachement (b), sur une base d'essai (un arrêt bloquerait le couple) |
| N4 | `entree_invalidite` puis `changement_categorie` | date d'entrée inchangée, `taux_rente` de la nouvelle catégorie lu |
| N5 | entrée à 61 ans | QR-1 : arrêt, base d'essai |
| N6 | naissance manquante sous H | § 3, `age_entree_d03a` = 45, `jugement_expert`, D03a |
| N7 | contrat individuel terminé avant l'arrêté | § 4, `maintien` (couple) et `fin_contrat` (base d'essai) |
| N8 | `modification_montant` programmée en 2026 et revalorisation 1 % | deux tranches, revalorisation |
| N9 | terme trimestriel en cours à l'arrêté | prorata des jours |
| N10 | `age_fin_service` = 65 > B | ligne `borne_loi_maintien` `depassement` TRUE ; arrêt, base d'essai |
| N11 | sinistre en invalidité sans rente | ligne `invalidite_sans_rente_en_service` |

Valeurs en dur : **à établir** (prototype de `coder-approfondi` validé par `actuary`, ou mesure d'`actuary` avant le rang 4b). Les cas qui arrêtent le poste vivent dans des bases d'essai dérivées, non dans le couple I5.

> *Annotation `0.1.1`* : valeurs établies par la mesure d'`actuary` (M8, chemin indépendant ; M9, recoupement par le noyau), § 5.10 bis.

### 5.10 bis Cas N1 à N11 : données et valeurs attendues (version `0.1.1`, M8, M9)

**Données communes** : arrêté A = 2025-12-31 ; garantie `invalidite`, `age_fin_service` = 62 (N10 : 65, garantie souscrite propre) ; contrats `collectif_obligatoire` (N7 : `individuel`) ; rentes à terme **échu**, mensuelles (N9 : trimestrielle) ; montant annuel choisi pour un flux journalier rond sous la constante de 365 jours (§ 5.5) ; dates de naissance et d'entrée au jour ≤ 28 (aucun effet de fin de mois). Dates d'entrée : événement `passage_invalidite` (N4 : `entree_invalidite`). Âges sous `revolu`.

| Cas | Naissance | Entrée (âge x) | Montant annuel (€/j) | Payé jusqu'au | Particularité |
|---|---|---|---|---|---|
| N1 | 1975-05-10 | 2020-06-15 (45) | 18 250 (50) | 2025-11-30 | échu de décembre |
| N2 | 1981-03-20 | 2006-09-01 (25) | 14 600 (40) | 2025-12-31 | ancienneté 19 à A : lit p(25, 19) (classe) puis p(25, 20) (jonction) |
| N3 | 1988-04-10 | 2006-07-01 (18) | 14 600 (40) | 2025-12-31 | ancienneté 19 à A ; base d'essai |
| N4 | 1970-01-15 | 2019-02-01 (49), cat1 | 12 000 à l'ouverture ; 21 900 (60) au 2023-04-01 | 2025-12-31 | `changement_categorie` cat1 → cat2 et `modification_montant` le 2023-04-01 |
| N5 | 1964-03-10 | 2025-06-01 (61) | 21 900 (60) | 2025-12-31 | fin à 62 ans le 2026-03-10 ; base d'essai |
| N6 | manquante (D03a, H) | 2021-10-01 ; naissance imputée 1976-10-01 (45) | 16 425 (45) | 2025-12-31 | entrée le jour de l'anniversaire imputé : le dernier jour dû (2038-09-30) est un point de grille |
| N7 | 1968-07-05 | 2022-03-01 (53) | 10 950 (30) | 2025-12-31 | contrat `individuel`, `date_fin` 2024-12-31 (saisie au plus A) |
| N8 | 1972-11-20 | 2023-05-01 (50) | 14 600 (40) ; 18 250 (50) au 2026-07-01 | 2025-12-31 | `modification_montant` d'effet 2026-07-01, saisie au plus A |
| N9 | 1966-08-15 | 2025-11-10 (59) | 21 900 (60) | rien payé | trimestrielle : premier terme de 52 jours, dernier de 45 jours (fin le 2028-08-15) |
| N10 | 1970-04-01 | 2020-09-01 (50) | 18 250 (50) | 2025-12-31 | `age_fin_service` = 65 > B ; base d'essai |
| N11 | 1980-02-02 | `passage_invalidite` 2025-10-01 | aucune ligne de `rentes` | — | ligne `invalidite_sans_rente_en_service` |

Valeurs attendues (*mesuré*, M8 ; recoupé par M9). Colonnes : « Taux 0 » sous taux 0, revalorisation 0, frais 0 (valeurs d'ancrage du noyau) ; « Plan I5 » sous le plan du § 5.7 (taux 2,5 %, revalorisation `palier_1er_janvier` 1 % et 1 %, frais de gestion 1 % sur les termes futurs, frais PSAP 1 % sur les échus) :

| Cas | k à A | Termes futurs, taux 0 | Échus, taux 0 | `rentes_en_service`, plan I5 | `arrerages_echus`, plan I5 | Statut de l'unité, arrêt |
|---|---|---|---|---|---|---|
| N1 | 5 | 114 896,048843868 | 1 550,00 | **109 222,091026930** | **1 565,50** | `exact` |
| N2 | 19 | 137 883,945770871 | 0 | **126 916,178772098** | 0 | `exact` |
| N3 | 19 | — | — | — | — | arrêt `hors_domaine` (p(18, 20) NA) |
| N4 | 6 | 92 789,9724290581 | 0 | **90 536,2024431891** | 0 | `exact` ; taux_rente de cat2 lu, sans effet sur le montant (§ 5.2, point 4) |
| N5 | 0 | — | — | — | — | arrêt `hors_domaine` (p(61, 0) NA) |
| N6 | 4 | 109 083,501377598 | 0 | **103 125,312251320** | 0 | `jugement_expert`, D03a |
| N7 (`maintien`) | 3 | 37 019,4615138837 | 0 | **36 450,3516677502** | 0 | `jugement_expert`, ligne `contrat_individuel_termine` ; contrat résilié : taux `contrat_resilie` (1 %) lu, égal au taux en cours, donc sans effet sur la valeur |
| N8 | 2 | 95 158,2095750813 | 0 | **90 626,4603880213** | 0 | `exact` |
| N9 | 0 | 47 583,8439430588 | 3 120,00 | **47 311,1050644555** | **3 151,20** | `exact` |
| N10 | 5 | — | — | — | — | arrêt `hors_domaine` (l(50, 15) non publiée) ; ligne `borne_loi_maintien`, `valeur_regle` 62, `valeur_retenue` 65, `depassement` TRUE |
| N11 | — | — | — | 0 | 0 | ligne `invalidite_sans_rente_en_service` |

**Couple I5** (cas N1, N2, N4, N6, N7, N8, N9, N11 ; N3, N5, N10 et la variante `fin_contrat` de N7 en bases d'essai) : `rentes_en_service` **604 187,701613764** ; `arrerages_echus` **4 716,70** ; **provision totale nouvelle de `invalidite` 608 904,401613764** (comptes sociaux). Statut du poste `rentes_en_service` : `jugement_expert` (N6, N7, par `statut_le_plus_faible()`). Ces totaux supposent que la base construite ne porte que ces cas sous `invalidite` ; tout autre dossier ajouté par `coder` les change et doit être documenté. Visa du mainteneur au rang 4b (§ 5.11, critère 5).

Variantes discriminantes (*mesuré*, M8) :
- **N4, entrée lue au `changement_categorie`** (erreur que le cas doit détecter : x = 53, entrée 2023-04-01) : 88 356,0653826344 au plan I5, soit − 2 180,14 ; la date d'entrée de l'automate doit rester le 2019-02-01.
- **N6** : sans la règle « un instant situé sur le point de grille k ne lit pas la loi en k » (`.horloge_rente()$fin`), la survie du dernier jour dû lirait p(45, 17), non publiée, et arrêterait le poste ; la valeur attendue suppose la règle du noyau.
- **N7 sous `fin_contrat`** (`date_fin` 2024-12-31, antérieure au premier jour non payé) : termes futurs 0, échus 0 ; l'adaptateur ne doit pas transmettre de tranche vide au noyau (erreur interne « tranches vides », `R/engagement.R`, `.arrerages_rente()`) : unité valorisée 0 sans tranche, ligne d'indicateur maintenue.
- **N7b** (base d'essai proposée, pour une valeur non nulle sous `fin_contrat`) : N7 avec `date_fin` 2027-06-30 (résiliation notifiée, saisie au plus A ; « futur admis », `colonnes.csv:16`). Plan I5 : **14 895,6411248472** si `date_fin` est le dernier jour couvert (fin de tranche exclusive au 2027-07-01 ; lecture recommandée, cohérente avec `instant_date = fin_journee`) ; 14 871,2677281147 si la tranche finit au 2027-06-30 exclus. **À trancher au rang 3** (lecture de `contrats.date_fin` par `fin_contrat`) ; sous `maintien` : 36 450,3516677502 (N7).

Statut des valeurs : **résultat exact** au sens d'une somme finie sous les conventions déclarées (aucune approximation de modèle : la loi du plan est la loi de la base construite), calculée en double précision ; écart entre M8 (R base, sans le package) et M9 (noyau `vap_rente()`) au plus 4 × 10⁻¹⁰ € (N1). Tolérance proposée : 1e-10 relative, comme les couples de B5. Elles ne disent rien de la loi vraie d'une population : aucune erreur d'estimation ni aléa de processus n'y est mesuré.

> *Erratum `0.1.6` (15/12/2026, type (a) ; rang 4b, visa du mainteneur du même jour)* : total de I5 mesuré par le poste : **608 904,4016137632** (`rentes_en_service` 604 187,7016137632 ; `arrerages_echus` 4 716,70), écart −8e-10 à M8. Statut du poste `arrerages_echus` : `jugement_expert` aussi (DN6 restituée à 0 avec le code D03a, classement prudent du § 3.2).

### 5.11 Critères (rangs 4a à 4c)

1. Une seule implémentation de la valeur actuelle probable, du noyau et de l'adaptateur (`grep` cité) ; test de suppression (ADR 0014, point 30).
2. Branches `mortalite`, `incidence` et `maintien` mensuelle inchangées (`diff` des fonctions) ; ancre au pas `an` testée de bout en bout.
3. Dix-huit couples `identical()` (rang 4a : ajout au catalogue sans effet sur les trois dossiers `invalidite` de `-08` dans les couples existants, P3 bis, point 2 ; *hypothèse*, à constater).
4. Cas N1 à N11 ; invariant « réunion des lignes des deux postes = échéancier du noyau ».
5. Tableau avant / après des provisions totales nouvelles de `invalidite` (I4, I5), une ligne par grandeur, visa du mainteneur ; références produites par la CI au rang 4c.
6. Contrôle de conformité de `regulatory` (rattachement, 143-12, contrat individuel).

## 6. Avis sur #360 (montant d'ouverture nul en situation S4)

- **Lecture** : D09 (montant aberrant) porte sur `evenements.montant` et `salaire_reference` selon les règles existantes ; un montant nul d'`ouverture_service` n'est pas couvert (lettre de la question d'`audit`). Comportement actuel **non mesuré** ici (*à établir* sur une variante de K7 ou K9 de `construite-arret-01`).
- **Avis** : (b) au fond, avec une réserve. Sous `regle_complement` = `deduction_securite_sociale`, un montant nul est licite (complément nul quand la part de la sécurité sociale atteint la garantie) : un refus serait une correction de données licites. Sous `forfaitaire` avec `taux_indemnite` > 0, il contredit le contrat : c'est un cas de D09, dont l'extension (traitement déclaré R/X/H/S) relève du lot B5ar (hors périmètre, M1241), sur issue. En B5b : aucun code ; limite déclarée (un S4 à montant nul vaut 0, `exact`).
- Effet sur les couples : aucun montant nul d'ouverture dans les couples I1 à I3 (*hypothèse*, à mesurer avec la base d'essai).

> *Annotation `0.1.1` (13/12/2026) : mesure M10* (couple I3, `construite-arret-01`, package et tests à `f68f44a` ; variantes en mémoire, rien d'écrit dans le dépôt). Aucun montant nul d'`ouverture_service` dans I3 (*mesuré* : 0). Le contrat de K7 et K9 porte `taux_indemnite` 0,7 (forfaitaire). Montant d'EV13 (ouverture de K7) porté à 0 : poste `calcule`, 244 566,342872119 contre 245 202,642872119, écart − 636,30 = 14 jours × 45 × 1,01 (S4 de K7 valorisé à 0) ; montant d'EV16 (K9) porté à 0 : 244 051,242872119, écart − 1 151,40 = 19 × 60 × 1,01. Dans les deux cas : aucune ligne de `hypotheses_defaut`, 11 lignes d'indicateurs comme la référence, aucun refus. **Constat** : un montant nul d'ouverture, contraire au contrat sous `forfaitaire` avec `taux_indemnite` > 0, est lu tel quel, **sans signalement** ; ce n'est pas une correction, mais un défaut de données non déclaré (exigence « chaque défaut a son traitement déclaré », `docs/exigences.md` § 2). L'avis (b) est maintenu pour B5b (aucun code, limite déclarée) ; l'extension de D09 (R/X/H/S, au moins un signalement sous `forfaitaire`) va au lot B5ar par une issue (proposée dans le compte rendu de la consultation, non créée). Le cas `deduction_securite_sociale` (montant nul licite) n'a pas été mesuré : aucun contrat de I3 ne le porte avec un montant nul.

## 7. Défauts lus (poste `invalidite`)

D03a (assuré, § 3) ; D03e (catégorie, H déclarée) ; D03f (période d'arrérage, règle de B4) ; D06, D07a (décès connu de l'assuré : `rentes_a_date()` avec `id_membre` manquant, *à établir* au rang 4b), D07b ; D10a, D10b, D10d (signalement) ; D12 (suite d'états impossible, `X` pour `engagement`). Aucun défaut nouveau, aucune version du dictionnaire.

## 8. Limites déclarées

- Entrée à 61 ans, avant 20 ans au-delà de l'année 20, `age_fin_service` > B : arrêt du poste (QB5b-4, QB5b-5, § 2.5).
- *Ajout `0.1.1`* : **exclusion emprunteur du dernier alinéa de 143-12 non codée** (la base de la v1 ne porte pas de contrats emprunteur ; décision du mainteneur du 13/12/2026 ; § 5.2, point 5). Champ des mutuelles et des institutions de prévoyance au regard du règlement ANC : réserve de `regulatory` (M1205). *Annotation du 22 décembre 2026 (#385)* : « exclusion emprunteur » se lit « exclusion des contrats d'assurance de groupe souscrits par un établissement de crédit, ayant pour objet la garantie du remboursement d'un emprunt », seule visée par M1259 ; la seconde exclusion du même alinéa (risques du 3° du premier alinéa de L.310-1) n'est pas non plus une règle du code (annotation du § 5.2, point 5).
- Cellule 63 sous `plus_proche` et `prorata_presence` (0,041 % des couples de la grille, M6).
- Aucun changement de catégorie futur ; invalidité sans rente en service non valorisée (B5e) ; meilleure estimation en B7 ; aléa de processus non restitué (B5e) ; `cloture_dossier` non lu (limite de B5, § 11) ; rentes de conjoint et d'éducation sur contrat individuel hors de l'entrée du § 4 ; lois de l'ANC jamais vérifiées en CI (licence, #9).
- *Ajout `0.1.6` (15/12/2026)* : sortie sans motif d'un sinistre payé : poste arrêté `manquant_obligatoire` (#382) ; `age_entree_d03a` incompatible avec les paiements observés : unité à 0 sans signalement (#384) ; ligne `assures` exclue à naissance renseignée : lue, comme les indemnités journalières (#383) ; paraphrase « emprunteur » plus large que le dernier alinéa de 143-12 (#385).

## 9. Questions au mainteneur (visa 0d)

QB5b-0 : visa de la lettre de la présente version (noms, valeurs, critères), sous les options retenues ci-dessous.

> *Visa 0d du mainteneur, 13/12/2026* : QB5b-0 et QB5b-1 à QB5b-13 visées, **option (a) de chacune** (la première de chaque ligne). Les recommandations du tableau sont donc la lettre. Les valeurs en dur ajoutées en `0.1.1` (§ 2.7 bis, § 5.10 bis) sont soumises à la validation d'`actuary` aux rangs concernés ; les provisions totales nouvelles de `invalidite` (I4, I5) restent au visa du mainteneur au rang 4b (§ 5.11, critère 5).

| N° | Question | Options (recommandée en premier) | Motif |
|---|---|---|---|
| **QB5b-1** (QR-3) | Représentation du fichier `anc_600_2` | **(a)** fichier long, une ligne par cellule publiée (`age_min` NA pour la classe ouverte, `age_max`, `anciennete`, `effectif`) ; (b) large fusionné, classe recopiée sur les lignes 20 à 30 ; (c) deux blocs empilés ; (d) deux fichiers | (a) lit les 734 cellules telles quelles, sans duplication ni cellule vide écrite ; accepte le texte en vigueur (M5) ; colonnes de l'extrait de `docu_actu` |
| **QB5b-2** | Effectifs entiers exigés | **(a)** non (finis, ≥ 0, l(x, 0) > 0) ; (b) oui | Le texte ne l'impose pas ; la conversion ne lit que des rapports ; une loi certifiée ou la loi fictive égale à la loi vraie a des décimales (précédent `anc_600_3`) |
| **QB5b-3** | Restitution de la borne | **(a)** `origine$borne` et ligne `borne_loi_maintien` par poste et par `age_fin_service`, émise aussi quand le poste est arrêté ; (b) colonne `borne` dans la fiche | (b) change la fiche des dix-huit couples ; la borne est déterminée par l'empreinte |
| **QB5b-4** (QR-1) | Entrée à 61 ans (ligne réduite à l'année 0) | **(a)** hors domaine dès le premier instant après l'entrée, arrêt du poste, lu tel quel ; (b) survie certaine déclarée, `jugement_expert` prudent ; (c) rattachement déclaré à la ligne 60 | M1256 : aucune cellule complétée ; (b) et (c) construisent une probabilité non publiée. Entrée à 62 ans et plus : hors des axes (`refus`) ou hors domaine (`derniere_valeur`), sans effet si aucun terme n'est dû |
| **QB5b-5** (QR-2) | Entrée avant 20 ans, ancienneté ≥ 20 | **(a)** hors domaine (cellule vide à l'intérieur des axes) ; (b) rattachement déclaré à la plus petite ligne fermée, `jugement_expert` | « Hors des axes » n'est pas représentable sans changer `probabilite()` ; (b) est exact aux années 0 à 20, hypothèse au-delà |
| **QB5b-6** (#356) | Forme de la règle D03a de l'assuré | **(a)** âge déclaré à l'entrée, `age_entree_d03a` par poste, naissance imputée, `jugement_expert` ; (b) loi d'âge, mélange exact | (a) simple, lisible, mesurable par second plan ; aucun sens prudent par construction |
| **QB5b-7** (#356) | Obligation de `age_entree_d03a` | **(a)** exigée seulement si une unité en a besoin (`plan_incomplet` à la lecture) ; (b) exigée dès D03a `regle` déclaré | (b) rend I1 et I2 `plan_incomplet` et change leurs fiches (régénération) ; (a) : dix-huit couples `identical()` (M4) |
| **QB5b-8** (#368) | Forme de l'entrée | **(a)** `conventions$contrat_individuel_termine` ∈ {`maintien`, `fin_contrat`}, une entrée, exigée seulement si une unité est concernée, statut abaissé et ligne d'indicateur par unité ; (b) un paramètre par poste, égalité contrôlée ; (c) section nouvelle | Lettre de #368 (une entrée) ; précédent `conventions$limite_age` ; la seconde valeur rend la sensibilité mesurable |
| **QB5b-9** (#377) | Rattachement | **(a)** `psap_arret_travail` pour les deux postes (M83), lecture de `regulatory` sur la contradiction de `CONTEXT.md:60` et `:61` avant le rang 4b ; (b) provision mathématique des rentes (R343-7, 1°), valeur nouvelle de la liste fermée (contrat partagé, rouvre M83) | M83 décidé ; matrice de 0r de B5 *établie* |
| **QB5b-10** (#377) | Règle de taux des rentes d'invalidité | **(a)** liste `FAMILLES_ANC_143_12` (`arret_travail`) : ligne `ANC_143_12`, `taux_tarif` refusé, ni `tarif_vie` ni `A132_1` ; (b) dérivée de `provision_comptes_sociaux` ; (c) colonne nouvelle du catalogue | 143-12 vise les prestations d'incapacité et d'invalidité : la famille de garanties est le critère du texte ; `vap_rente` sert aussi la vie, la méthode ne suffit plus (QB5a-3 (a) ne s'étend pas) ; (b) écarté en B5a ; (c) contrat partagé |
| **QB5b-11** (#377) | Règle de présence de la rente de l'assuré | **(a)** `prorata_presence`, 365 jours, posée par l'adaptateur pour l'état payeur d'individu `assure` ; (b) paramètre déclaré `regle_presence` du poste ; (c) `presence_debut_mois` (règle de B4) | (a) : règle du simulateur (M7 : écart à la vérité ≤ 0,011 %), fin à `age_fin_service` au jour près, précédent des indemnités ; (b) plus explicite pour un contrat réel ; (c) compte en entier le mois de la fin |
| **QB5b-12** (#377) | Cellule 63 (`plus_proche` et `prorata_presence`) | **(a)** aucune règle propre : hors domaine, indicateur, limite (0,041 %, M6) ; (b) lecture de la cellule précédente pour le dernier jour, `jugement_expert` | (a) suit M1256 ; le mélange de conventions qui produisait 63 ailleurs est exclu par le § 5.2, point 3 (M2) |
| **QB5b-13** (#377) | Arrêté du couple sur `-08` | **(a)** 2025-12-31 ; (b) 2024-12-31 ; (c) les deux | (a) : RE004 avec un échu non payé ; (c) allonge la CI (#372) pour un recoupement d'ordre de grandeur |

## 10. Points pour `architect` et `regulatory`

- **`architect`** : annotation de l'ADR 0009 (format `anc_600_2`, `origine$borne`, QR-1 à QR-3) ; ADR 0007 (`age_entree_d03a`, `conventions$contrat_individuel_termine`, obligations conditionnelles) ; ADR 0014 (paramétrage de l'adaptateur, § 5.2 ; ancre au pas `an`) ; ADR 0010 (codes `borne_loi_maintien`, `contrat_individuel_termine`, `invalidite_sans_rente_en_service`) ; fiche § 1.34 : retrait de l'effet chiffré de la borne 60 de P2.1 (d) (sans objet, M1256) ; lettre de #377 (« deux référentiels » → comptes sociaux seuls) ; spécification de B5, § 9, point 5, soldé.
- **`regulatory`** (avant le rang 4b) : contradiction de `CONTEXT.md:60` et `:61` pour les rentes d'invalidité en service (QB5b-9) ; portée de 143-12 (éléments du calcul, 2.) pour les rentes en service (QB5b-10) ; fondement, pour un contrat individuel, du maintien des prestations après la fin du contrat (§ 4).
  > *Annotation `0.1.1` (13/12/2026)* : QB5b-9 et QB5b-10 **soldées** par la lecture de `regulatory` du 13/12/2026 (§ 5.1, § 5.2, point 5). #368 : aucun texte trouvé dans le Code des assurances ; Code de la mutualité, code de la sécurité sociale et jurisprudence non consultés ; statut `jugement_expert` maintenu (§ 4.1).

## 11. Mesures (commandes et sorties)

Environnement : R 4.3.3 ; `R CMD INSTALL --no-docs --no-multiarch --library=<bibliothèque hors dépôt> .` à `15e5a62` ; scripts sous le répertoire temporaire de la consultation, hors dépôt.

- **M1** `m1_age.R` : « axe=millesime fin=revolu x=48 k=14 … x+k+1=63 » ; lecture brute qui ignore le décalage de `.horloge_rente()$fin` (« un instant situé sur le point de grille k ne lit pas la loi en k ») ; corrigée par M2 et M6.
- **M2** `m2_noyau.R` (`vap_rente()`, loi fictive pas `an`, p = 0,97 où défini) :
  - « axe=revolu fin=revolu x=47 fin=2032-09-15 k_fin=14 x+k_fin+1=62 arret=NA valeur=73315.2420063 » ;
  - « axe=millesime fin=millesime x=48 fin=2032-01-01 k_fin=13 x+k_fin+1=62 arret=NA valeur=65893.3504735 » ;
  - « axe=millesime fin=revolu x=48 fin=2032-09-15 k_fin=14 x+k_fin+1=63 arret=hors_domaine valeur=NA » ;
  - « revolu : 3120 cas, max(x+k_fin+1) = 62, arrets = 0 » (idem `millesime`, `plus_proche`, `naissance_31_decembre`).
- **M3** `m3_pop.R` : DO0058/SI0069/AS0440 né 1963-02-17, `passage_invalidite` 2023-03-23 cat2, `ouverture_service` RE001 20 090, `fin_service` et `sortie` `retraite` 2025-02-17 ; DO0113/SI0054/AS0831 né 1977-10-17, passage 2022-07-31 cat2, RE004 19 600, dernière `fin_periode` 2025-09-30 ; DO0136/SI0018/AS1048 né 1962-07-20, RE005 24 920, `retraite` 2024-07-20 ; trois contrats `collectif_obligatoire`.
- **M4** `m4_d03a.R` (`entrees_couple()`, `calculer_couple()` de `tests/references.R`) : tableau du § 3.4 ; « J3 … D03a=comptes_sociaux/tous=regle,solvabilite_2/tous=regle | dossiers AT=56 assures AT=54 sans naissance=1 (base: 11) | - » ; « I1 … sans naissance=0 (base: 0) | indemnites_journalieres_en_cours:calcule:153388.387933796 » ; « I2 … 78428.5744648469 » ; « I3 … D03a= | … 245202.642872119 ».
- **M5** `m5_forme.R` (extrait de `docu_actu`, aucune valeur imprimée) : « lignes : 734 » ; « classes ouvertes (age_min NA) : 21 cellules ; age_max de la classe : 30 » ; « cles uniques : TRUE » ; « effectifs entiers : TRUE » ; « ordre … deja respecte : TRUE » ; « ages lus : 20 a 61 » ; « cellules en double : 0 » ; « anciennetes contigues : TRUE » ; « l(x,0) > 0 : TRUE » ; « non croissant … (jonction comprise) : TRUE » ; « borne B = 62 ; lignes qui finissent a B : 41 sur 42 ; … 61 (x + d = 61) » ; « derniere annee de la classe ouverte : 20 ; premiere annee des lignes 20 a 30 : 21 ».
- **M6** `m6_enum.R` : « revolu presence_debut_mois : 892671 couples, max = 62, cas > 62 : 0 » (idem `prorata_presence`, `millesime`, `naissance_31_decembre`, `plus_proche` sous `presence_debut_mois`) ; « plus_proche prorata_presence : 892671 couples, max = 63, cas > 62 : 366 ». **M6b** `m6b.R` : « naissance 1960-08-31 entree 2012-03-01 : x = 52 (revolu 51) ; fin 2022-03-02 ; dernier jour du 2022-03-01 ; k_fin = 10 ; x + k_fin + 1 = 63 ; anniversaire d'entree 10 : 2022-03-01 ».
- **M7** `m7_proto.R` : « A=2025-12-31 RE004 : futurs taux 0 = 204445.967539 ; echus = 4940.27 ; futurs 1,5 % = 186325.686603 ; verite taux 0 = 204424.126859 ; ecart = +0.0107 % ; arret=NA statut=exact » ; « A=2024-12-31 RE001 : … 2579.573919 ; echus = 5063.78 ; … 2570.121240 ; verite 2579.687623 ; ecart = -0.0044 % » ; « RE004 : 215087.542084 ; 4940.27 ; 194909.376138 ; verite 215073.844431 ; +0.0064 % » ; « A=2024-12-31 total futurs 0 = 217667.116003 ; total futurs 1,5 % = 197479.497379 ; echus = 10004.05 ».
- **Lectures de code** (à `15e5a62`) : `R/tables.R:79-221`, `:302-344`, `:385-453`, `:480-519` ; `R/engagement.R:218-300`, `:404-433`, `:552-760`, `:820-880`, `:2468-2990`, `:3262-3295`, `:3330-3400`, `:4030-4060`, `:4125-4192` ; `R/outils.R:554-639` ; `R/garanties.R:49-55` ; `R/plan.R:495-556` ; `R/simulation.R:1036-1058`, `:1440-1462` ; catalogue `inst/extdata/garanties/*.csv` ; dictionnaire `colonnes.csv:27-120`, `parametres.csv:24-25`, `types_evenements.csv`, `defauts.csv`.
- **M8** `m8_valeurs.R` (R base seul, aucun appel au package ; conventions reproduites : jours dus de [début, fin), survie en fin de journée conditionnelle à A, `uniforme` sur la grille des veilles des anniversaires d'entrée, fraction en `exact_exact` par F(d) = année + jours écoulés / longueur de l'année, point de grille lu sans la loi du pas, flux journalier montant / 365, palier au 1er janvier depuis max(A, effet), termes calendaires échus, moyenne des survies du terme, actualisation (1 + i)^−(F(terme) − F(A))). Commande : `Rscript --vanilla m8_valeurs.R`. Sorties : « lignes = 734 ; somme des effectifs = 2586271 ; md5 du CSV canonique = 803eb3c7f408bcb0a7c4b80e7d72cebc » ; « non croissant le long de chaque x (jonction comprise) : TRUE ; min effectif = 382 ; B = 62 ; lignes fermées finissant à 62 : 41 sur 42 » ; « p(25,5)=0.92004248217266 p(30,5)=0.92004248217266 p(31,5)=0.918085595950299 p(25,20)=0.924748277689454 p(18,20)=NA p(61,0)=NA p(60,1)=0.86 p(60,2)=NA p(40,22)=NA » ; « N1 x=45 kA=5 | taux0 rv0 : futurs=114896.0488438681 echus=1550.00 | I5 … : futurs=109222.0910269300 echus=1565.5000 » ; « N2 … 137883.9457708709 … 126916.1787720981 » ; « N3 … arret=hors_domaine » ; « N4 … 92789.9724290581 … 90536.2024431891 » ; « N4_entree_au_changement x=53 kA=2 … 88356.0653826344 » ; « N5 … arret=hors_domaine » ; « N6 x=45 kA=4 … 109083.5013775980 … 103125.3122513198 » ; « N7_maintien … 37019.4615138837 … 36450.3516677502 » ; « N7b_fin_contrat_incluse … 14895.6411248472 » ; « N7b_fin_contrat_exclue … 14871.2677281147 » ; « N8 x=50 kA=2 … 95158.2095750813 … 90626.4603880213 » ; « N9 x=59 kA=0 … 47583.8439430588 echus=3120.00 … 47311.1050644555 echus=3151.2000 » ; « N10 … arret=hors_domaine » ; « I5 … rentes_en_service = 604187.7016137639 ; arrerages_echus = 4716.7000 ; total = 608904.4016137639 ». Première exécution : la survie au point de grille lisait la loi du pas (N6 arrêté à tort) ; corrigée avant la sortie citée.
- **M9** `m9_recoupement.R` (noyau `vap_rente()` du package installé à `15e5a62`, code identique à `f68f44a` : `git diff --stat 15e5a62 f68f44a -- R tests inst DESCRIPTION` vide ; loi construite en mémoire depuis le CSV de M8, mêmes tranches, `hors_axes` = `refus` ; chemin non indépendant, confirme la lecture des conventions par M8). Sorties : « N1 noyau I5 : futurs=109222.0910269296 echus=1565.5000 arret=NA statut=exact » ; « N2 … 126916.1787720981 » ; « N3 … arret=hors_domaine » ; « N4 … 90536.2024431890 » ; « N5 … arret=hors_domaine » ; « N6 … 103125.3122513197 » ; « N7 … 36450.3516677500 » ; « N8 … 90626.4603880214 » ; « N9 … 47311.1050644555 echus=3151.2000 » ; « N10 … arret=hors_domaine ».
- **M10** `m10_360.R` (`entrees_couple()`, `calculer_couple()` de `tests/references.R`, couple I3) : « EV13 : SI7 ouverture_service 20362 45 » ; « montants nuls d'ouverture_service dans I3 : 0 » ; « parametres … : taux_indemnite 0.7 » ; « reference I3 : indemnites_journalieres_en_cours:calcule:245202.642872119 » ; « EV13 = 0 : …:calcule:244566.342872119 … indicateurs (lignes) : 11 contre 11 » ; « EV16 = 0 : …:calcule:244051.242872119 … 11 contre 11 ».
- **Non mesuré** : comportement de `rentes_a_date()` pour une rente sans `id_membre` ; date d'entrée de l'automate après `changement_categorie` ; invariance des dix-huit couples sous les rangs 1 à 4a (batteries) ; montant d'ouverture nul en S4 (#360) ; valeurs en dur de N1 à N11 ; total exact de I4 et I5. *Annotation `0.1.1`* : valeurs de N1 à N11 et total de I5 mesurés (M8, M9 ; § 5.10 bis) ; #360 mesuré sous `forfaitaire` (M10) ; restent non mesurés : `rentes_a_date()` sans `id_membre`, date d'entrée de l'automate après `changement_categorie` (attendu de N4), invariance des dix-huit couples, total exact de I4, montant nul sous `deduction_securite_sociale`.

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 13/12/2026 | Projet de la consultation 0b (`actuary-approfondi`), non visé. |
| `0.1.1` | 13/12/2026 | Visa 0d du mainteneur (QB5b-0 à QB5b-13, option (a) de chacune). Seconde passe de 0b (`actuary`) : errata datés (§ 5.1 : 143-12 (provisions, **2.**), contradiction de `CONTEXT.md:60-61` établie par la lecture de `regulatory` du 13/12/2026 ; § 5.2, point 5 : exclusion emprunteur en limite déclarée *(annotation du 22 décembre 2026, #385 : lire « exclusion des contrats de groupe souscrits par un établissement de crédit, dernier alinéa de 143-12 »)* ; § 5.4 : remarque sur 143-3 ; renvois de § 3.5 et de l'en-tête) ; § 2.7 bis (valeurs de la loi fictive) ; § 5.10 bis (cas N1 à N11, valeurs attendues, couple I5) ; mesure de #360 (§ 6) ; mesures M8 à M10. Aucun résultat du dépôt changé. |
| `0.1.2` | 14/12/2026 | Rang 1 (#349) : annotation (a) du § 2.3 (contraintes 1, 6, 7, 10, présentation des refus ; questions de `coder-approfondi` et de l'`audit`, avis d'`actuary`) ; amendement (b) des axes du § 2.4 (décision du mainteneur, M1264 : aucun point hors des axes) ; errata (a) des § 2.6, 2.7, 2.8 et 5.6 qui en découlent ; contrôle du pas au rang 4a (M1266). Texte visé non réécrit. |
| `0.1.3` | 14/12/2026 | Rang 2 (#356) : errata (a) du § 3.1 (naissance imputée par `naissance_imputee_d03a()`, règle du 29 février de B4b, résultat exact ; limite déclarée sous `naissance_31_decembre`), § 3.1 bis (date d'imputation) et § 3.2 (refus de lecture de rang R1), validés par `actuary`. Texte visé non réécrit. |
| `0.1.4` | 14/12/2026 | Rang 3 (#368) : erratum (a) des § 4.1 et 4.2 (fin au lendemain de `date_fin`, M1261 ; unité concernée ; rang du refus ; valeurs du rang), validé par `actuary`. Texte visé non réécrit. |
| `0.1.5` | 15/12/2026 | Rang 4a (#377) : errata (a) du § 5.2, points 4 (D03e traitement H seul ; sinistre sorti, `taux_rente` non lu), 6 (premier jour non payé sous `prorata_presence`) et 7 (entrée simple, table par sexe refusée ; `ecart_age_conjoint` au rang 4b), et du § 5.3 (jour de sortie non dû ; périmètre de `invalidite_sans_rente_en_service` ; `sortie_sans_motif` au mainteneur ; hypothèses lues sous `comptes_sociaux`), validés par `actuary`. Texte visé non réécrit. |
| `0.1.6` | 15/12/2026 | Rang 4b (#377) : errata (a) du § 2.5 (une ligne `borne_loi_maintien` par garantie souscrite de la population, accord du mainteneur), § 3.1 bis (sinistre sorti), § 5.6 (M1270, sortie sans motif), § 5.9 et § 5.10 bis (totaux I4 et I5 visés par le mainteneur le 15/12/2026), § 8 (limites, #382 à #385). Texte visé non réécrit. |
| `0.1.7` | 16/12/2026 | Erratum (a) du § 5.1 : citation de 143-12 (provisions, 2.) rendue à la lettre (« des provisions » hors guillemets), contrôle de `regulatory`. Texte visé non réécrit. |
