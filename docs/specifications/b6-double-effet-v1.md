# Spécification de la branche B6 — double effet, dossiers ouverts et capitaux dus (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 24 décembre 2026, à l'étape 0b de la branche B6 `claude/double-effet` (PR #427 ; lu sur `2768828`). Périmètre : #325, #423, #429, #430, #431. Mesures : R 4.3.3, `LC_ALL=C.UTF-8`, `provie` installé hors dépôt depuis `git archive 2768828` ; scripts hors dépôt (§ 12).*
>
> *Statut : **`0.1.0`, visée (0d-2) par le mainteneur le 24/12/2026** : lettre de `9794d6c`, option (a) de Q-290 à Q-292 (**M1415 à M1417**). ~~Le visa ne vaut pas pour les totaux des couples E1 et E2, à soumettre de nouveau, mesurés, au rang 5.~~ Totaux de E1 et E2, mesurés au rang 5, **visés** le 25/12/2026 (**M1429**). **`0.1.1`** : annotations du rang 2 (#423 ; **M1418**), sans changement de règle : § 2.1 (garantie invisible), § 2.2 (arguments facultatifs), § 2.3 (totaux mesurés et visés), § 10 (une limite). **`0.1.2`** : annotations de fin du rang 2 (**M1420**), sans changement de règle : § 2.1 (identifiant publié, *ouvert*), § 2.3 (arrêt visé). **`0.1.3`** (25/12/2026) : deux décisions du mainteneur, dates de décès discordantes (**M1421**, § 3.4 et § 3.5) et enfant né après S (**M1422**, § 4), ~~**pas encore codées**~~ *codées depuis (`0.1.7`)* ; avis d'`actuary-approfondi` déjà codés aux rangs 2 à 4b (signalés `0.1.3` dans le texte). Aucune valeur du § 8.3 ne change. ~~**Non visés par le mainteneur**, à lui porter avec le visa du rang 5~~ **Visés** le 25/12/2026 (**M1430**) : q' = 1 si q = 1 (§ 5.3) et les indicateurs `sans_enfant_a_charge` et `dossier_non_ouvert_indetermine` (§ 7.3). **`0.1.4`** (25/12/2026) : date T2 aux dates discordantes (**M1425**, § 3.4 et § 3.5), majoration du conjoint mort le jour S (**M1426**, § 10), règles de #435 et cas en dur (§ 4). Aucune valeur du § 8.3 ne change. **`0.1.5`** (25/12/2026) : statut de DE1 et part sans pas (§ 5.4), limite de #439 (**M1428**, § 10) ; aucune règle visée ni valeur attendue changée. **`0.1.6`** (25/12/2026) : visas du rang 5 (**M1429**, **M1430**) ; règles précisées sur avis d'`actuary-approfondi`, codées en `54fc3d2` (§ 3.3, § 3.5, § 6.1, § 6.2, § 7.2, § 7.3) ; quatre limites (§ 10), dont `taux_futur` en N+1 (#440, **M1431**). Aucune valeur du § 8.3 ne change. **`0.1.7`** (25/12/2026) : #435 codée et **visée** (**M1432**, § 4, § 11.1) ; précisions d'`actuary-approfondi` (§ 3.3, § 3.5, § 7.2) ; trois limites (§ 10). Aucune valeur du § 8.3 ne change. **`0.1.8`** (25/12/2026) : complément de visa de #435, tardifs (**M1433**, § 11.1) ; trois limites relevées par l'audit (§ 10). Aucune règle ni valeur du § 8.3 ne change. **`0.1.9`** (25/12/2026) : corrections de fin de branche (`9f8a88d`, `fd89948`) ; exception à la règle de #435, **visée** (**M1434**, § 4, § 10) ; annotations d'`actuary` (§ 5.1, § 5.3, § 7.1). Aucune valeur du § 8.3 ne change.*
>
> *Résultats modifiés : aucun (document). Prévu : aucune provision totale changée sur les 24 couples ; deux couples nouveaux.*
>
> *Renvois : feuille de route, § 1.38 (P0 à P8) ; recensement du double effet, visé (M1409) ; M1410 à M1413 ; lectures 0r (`docs/recherche/2026-12-24-lectures-regulatory-b6-0r.md`) ; ADR 0005, 0007, 0010, 0011, 0014 ; spécifications de B2 (§ 5.3), B4b (§ 2.1, § 4.3), B5c (§ 4.3, § 5).*

**Preuve** : **[V]** vérifié (mesuré, ou lu à l'emplacement cité) ; **[H]** hypothèse ou jugement d'expert ; **[NV]** non vérifié.

**Confidentialité** : le guide de `docu_actu` est cité par nom de méthode et chapitre. Rien n'en est repris.

## 0. Objet, choix, arrêts P8

### 0.1 Postes

| Repère | Poste | Issue | Provision |
|---|---|---|---|
| **DE1** | `engagements_en_cours` | #430 | provision mathématique vie (M84, M1410) |
| **DE2** | `seconds_deces_non_connus` | #430 | PSAP vie (M1410) |
| **DE3** | `capitaux_dus` | #431 | PSAP vie (M1410) |

**Un dossier est soit dans DE1 et DE2, soit dans DE3**, jamais dans les deux groupes. Le total le compte une fois (M1020).

### 0.2 Choix principaux

| Sujet | Choix | § | Preuve |
|---|---|---|---|
| Valeur | flux datés `capital_unique` et `frais`, remis à `valeur_actuelle_probable()` ; `vap_rente()` ni appelé ni modifié | 5 | [V] deux voies |
| DE2 | même fonction, type d'actualisation `aucune` | 5.4 | [V] |
| Pas | mois, depuis l'origine de chaque partie | 5.3 | [H] |
| Versement par enfant | un seul échéancier ; le flux porte le nombre d'enfants à charge | 5.2 | [V] égal à la somme par enfant |
| Capital | capital décès du contrat, majorations comprises, × `taux_capital` | 4 | **Q-291** (a), *décidé*, **M1416** |
| Second décès connu par un autre dossier | lu comme un fait : capital dû | 3.4 | [H], précédent des rentes |
| Décès simultané non reconnu | signalé, à 0 | 3.5 | **Q-290** (a), *décidé*, **M1415** |
| Paramètres et hypothèses | déclarés une fois, dans DE1, lus par les trois postes | 6.2 | précédent QB12 |
| Écart d'âge | propre à la garantie | 6.3 | M1413 |

### 0.3 Écarts au recensement visé (forme seulement)
- § 9 du recensement annonçait un « propre chemin de somme » pour DE2. Il est inutile : le contrôle « flux postérieur à l'origine » ne joue que sous le type `taux` (`R/engagement.R:344`) **[V]**.
- Le statut de DE2 est toujours `jugement_expert`, car la méthode suppose qu'aucun second décès survenu n'a été appris (π = 1).

### 0.4 Arrêts P8 : aucun atteint

| Arrêt | Constat | Preuve |
|---|---|---|
| (1) composition de lois, `vap_rente()` | une seule loi ; noyau inchangé | [V] |
| (2) champ ou colonne nouveaux de l'objet | aucun ; l'unité est le dossier | [V] |
| (3) 24 couples | `resultat` `identical()` pour les dix couples du décès avec les lectures ajoutées à P3 (rang 2) ; les quatorze autres n'ont pas `deces` au périmètre, sauf G1 et G2 | [V] pour dix ; [H] pour quatorze, à constater à chaque rang |
| (4) 0r contre M84, M86, M1190 | aucune contradiction | [V] |
| (5) dictionnaire `1.6` | suffit ; base du § 8 acceptée sans refus | [V] |
| (6) contenu de `docu_actu` | aucun | [V] |

### 0.5 Conventions
- Dates en fin de journée. **A** : arrêté. **S** : premier décès (survenance). **D** : dernière information. **T2** : second décès. **f** : dernier jour où un second décès ouvre le capital.
- Durées : `duree_annees()`. Mois : `ajouter_mois()` ; un quantième absent donne le 1er du mois suivant.
- Âge et survie : `conventions$age`, `conventions$repartition_annee`. Limites d'âge : `conventions$limite_age`.

## 1. Rang 1 — #325 : naissance imputée du conjoint

**Fonction** d'`engagement`, sans point, voisine de `naissance_imputee_d03a()` :

    naissance_imputee_conjoint(naissance_assure, ecart, survenance)

- Vectorisée ; rend des jours : `ajouter_mois(naissance_assure, 12 × ecart)`.
- Rend `NA` si la naissance ou la survenance manque, ou si la date est **strictement postérieure** à la survenance. La borne reste `>` (#319 non traitée).
- L'écart est un **argument** : elle ne lit pas le plan.
- Elle remplace les deux écritures (`.rentes_calcul()`, branche D03a ; `.rentes_constituer_calcul()`, conjoint fictif). `NA` y donne `famille_non_determinee`, comme aujourd'hui.
- Signe : un écart négatif donne un conjoint plus âgé, prudent ici, non prudent pour une rente (M1413).

**Valeurs en dur [V]**

| Assuré | Écart | Survenance | Résultat |
|---|---|---|---|
| 2000-01-01 | 20 | 2020-01-01 | 2020-01-01 |
| 2000-01-01 | 20 | 2019-12-31 | `NA` |
| 1980-02-29 | 3 | 2024-05-05 | 1983-03-01 |
| 1980-02-29 | 4 | 2024-05-05 | 1984-02-29 |
| 1980-02-29 | −4 | 2024-05-05 | 1976-02-29 |
| 1980-02-29 | −3 | 2024-05-05 | 1977-03-01 |
| manquante | 3 | 2024-05-05 | `NA` |
| 1990-05-31 | 1 | manquante | `NA` |

**Critères** : une seule écriture de `12L * …ecart…` pour un conjoint dans `R/` (`grep` cité) ; valeurs ci-dessus ; 24 couples `identical()`.

## 2. Rang 2 — #423 : contrat individuel et sinistre `iad`

### 2.1 Règle (transposition du § 4.3 de B5c)

Pour un contrat individuel, un sinistre de l'assuré retenu, non exclu et survenu au plus à A :
- `deces` : le contrat sort du poste. Inchangé.
- `iad` : on lit les dossiers `deces` **du même contrat**, non exclus.

| Dossiers `iad` du contrat | Effet sur le contrat |
|---|---|
| un dossier d'état non déterminé | poste arrêté, `parametre_non_determine`, identifiant du contrat |
| *`0.1.1`* : un dossier d'une version de garantie invisible à A (`date_effet` > A) | poste arrêté, `parametre_non_determine` (dictionnaire `1.6`, § 6, règle 1) |
| (i) non clos à capital fixé, ou clos `regle` ou `depot_cdc` | sort du poste |
| (ii) ouvert sans capital fixé | reste ; probabilités × (1 − `probabilite_reconnaissance_iad` de P1) ; ligne `iad_en_cours` |
| (iii) clos pour un autre motif, ou motif manquant | reste, sans effet |
| (iv) aucun dossier sur ce contrat | reste, sans effet |

- **Plusieurs dossiers** : non déterminé, puis (i), puis (ii) avec un seul facteur, puis (iii).
- **Inchangé** : un sinistre exclu pour `risque_en_cours`, ou de survenance inconnue, arrête le poste.
- *Annotation du 24/12/2026 (`0.1.1`)* : le dossier d'une garantie souscrite invisible à A reste visible, mais la version n'est pas lue ; le contrat du dossier est donc inconnu. L'arrêt évite de lire ce cas comme (iv), « aucun dossier sur ce contrat ».
- *Annotation du 24/12/2026 (`0.1.2`)* : arrêt **visé** (Q-295 (a), **M1420** ; § 2.3). ~~***Ouvert***, à trancher par `actuary`~~ *soldé en `0.1.3`* : pour la version invisible, P3 publie l'identifiant du **contrat** (chemin commun de l'arrêt d'un état non déterminé), alors que `projet-dictionnaire-1.6.md` (l. 295) prévoit celui du **dossier**. Écart de forme relevé par `audit` (*rapporté*).
- *Annotation du 25/12/2026 (`0.1.3`)* : point soldé (avis d'`actuary-approfondi` ; `5e54b66`). P3 publie le **dossier** : le plus petit, en octets, des dossiers `iad` de l'assuré dont la version est invisible. Un état non déterminé sur une version visible publie toujours le contrat. Motif et montant inchangés.
- (iv) est nouveau : aujourd'hui un `iad` sans dossier, ou déclaré sur un autre contrat, retire le contrat sans qu'aucun poste porte le capital. Sens prudent.

### 2.2 Code
- **Une règle** : `issue_iad_contrats(vue, garantie, famille, assure, contrat)` d'`engagement`, extraite de `.population_maintien()`. Elle rend `issue` (`aucune`, `retrait`, `en_cours`, `non_determine`) et `dossier`. Le maintien l'appelle avec `engagement`, P3 avec `risque_en_cours`. `.evenements_deces_nd()` reçoit la famille en argument.
- *Annotation du 24/12/2026 (`0.1.1`)* : `issue_iad_contrats()` a de plus deux arguments **facultatifs**, `sinistres` et `dossiers` (`NULL` : toutes les lignes ; sinon un logique sur les lignes de la table). Ils filtrent les lignes lues et ne portent aucune règle. P3 s'en sert pour ne lire que les sinistres connus, puis pour établir qu'une sortie est observée sans hypothèse de la vue ; le maintien ne les fournit pas.
- **Lieux à aligner dans P3** : la sortie de `provisions_individuelles()` et celle de `.population_p3()`. Un `iad` n'est une sortie observée que sous l'issue `retrait`, sans hypothèse de la vue.
- **S2 et `sortis`** : une hypothèse décide de la sortie si elle porte sur le sinistre (`.LUES_SINISTRE_P3`), ou sur le dossier `iad` et ses événements.
- **`lectures.csv`** : P3 lit en plus `dossiers` (`id_dossier`, `id_sinistre`, `id_garantie_souscrite`, `date_ouverture`) et `evenements` (`id_evenement`, `id_dossier`, `type_evenement`, `date_effet`, `date_saisie`, `motif`, `montant`). `.TABLES_POPULATION_P3` et `.lectures_contrats()` les reçoivent.
- **Statut** : `jugement_expert` si 0 < probabilité de reconnaissance < 1.
- **Ligne `iad_en_cours`** : `valeur_retenue` = probabilité ; détail `id_contrat=…;dossier_iad=…`.

### 2.3 Tableau avant / après [V] pour « avant »

Base de C1, sinistre `iad` de ASI1 au 2025-03-01. Le contrat CTI1 vaut 3 046,4321195552.

| Cas | Poste avant | Poste après | Total `deces` avant | Total après |
|---|---|---|---|---|
| sans `iad` (C1) | 4 275,9860504871 | inchangé | 445 437,9451518568 | inchangé |
| clos `refus` | 1 229,5539309319 | **4 275,9860504871** | 442 391,5130323017 | **445 437,9451518568** |
| sans dossier | 1 229,5539309319 | **4 275,9860504871** | 442 391,5130323017 | **445 437,9451518568** |
| ouvert, probabilité 1 | 1 229,5539309319 | inchangé (CTI1 à 0) | 545 417,0472788770 | inchangé |
| ouvert, probabilité 0,4 | 1 229,5539309319 | **3 057,4132026650** | 483 601,7267309318 | **485 429,5860026649** |
| capital fixé 100 000 | 1 229,5539309319 | inchangé | 545 417,0472788770 | inchangé |
| capital fixé, clos `depot_cdc` | 1 229,5539309319 | inchangé | 442 391,5130323017 | inchangé |

*Annotation du 24/12/2026 (`0.1.1`)* : totaux que ce tableau ne chiffrait pas, mesurés par le code et **visés** par le mainteneur (Q-293 (a), **M1418**) ; mesures *rapportées* par la session. Même base, même sinistre.

| Dossiers `iad` | Total `deces` avant | Total après | Écart |
|---|---|---|---|
| ouvert, probabilité 0,4 | 483 601,7267309318 | 485 429,5860026649 | +1 827,86 |
| un refusé et un ouvert, probabilité 0,4 | 483 638,9169 | 485 466,7761 | +1 827,86 |
| deux ouverts, probabilité 0,4 | 524 849,1306 | 526 676,9898 | +1 827,86 |
| ouvert, probabilité 0 ; capital fixé puis refusé ; clos sans motif | 442 391,5130323017 | 445 437,9451518568 | +3 046,43 |

L'écart est la valeur du contrat CTI1, multipliée par 1 − 0,4 dans les trois premiers cas (un seul facteur, même avec deux dossiers ouverts), entière dans le dernier.

*Annotation du 24/12/2026 (`0.1.2`)* : dossier d'une version de garantie invisible à A, **arrêt visé** par le mainteneur (Q-295 (a), **M1420**) ; mesures *rapportées* par la session. Même base, même sinistre.

| D10b | Total `deces` avant | Total après |
|---|---|---|
| `conserver` pour `risque_en_cours`, `exclure` pour `engagement` et `triangle` | 442 391,51 | arrêté (`poste_arrete` ; P3 `parametre_non_determine`) |
| `exclure` partout | *non rapporté* | 445 437,95 |

**Critères** : ce tableau ; cas à deux dossiers et dossier non déterminé ; G1, G2 et leurs tests `identical()` après l'extraction ; 24 couples `identical()`.

## 3. Rang 3 — #429 : état, dates, second décès

### 3.1 Automate (`etats_a_date()`, seul automate de dossier)

`.GARANTIES_ETATS` reçoit `double_effet`. `TYPES_AUTOMATE` (décès) ne change pas. Une seconde liste, `TYPES_AUTOMATE_CONJOINT`, ajoute `second_deces`, dans l'ordre du dictionnaire. Même boucle, même tri, mêmes exclusions.

| État | `second_deces` | `fixation_capital` | `cloture_dossier` | `reouverture_dossier` |
|---|---|---|---|---|
| ouvert | capital dû | capital dû, montant | clos | sans effet |
| capital dû | sans effet sur l'état | montant mis à jour | clos | sans effet |
| clos | date gardée, reste clos | montant mis à jour, reste clos | clos | capital dû si un montant ou un second décès est retenu ; ouvert sinon |

- Un `second_deces` sur un dossier d'une autre garantie est sans effet.
- `montant_en_vigueur` : dernier montant fixé, sinon `NA`.
- **`etat`** réemploie les états du catalogue : `conjoint_survivant`, ou `conjoint_decede` si un second décès est retenu ou un capital fixé.
- **`date_entree_etat`** : S pour `conjoint_survivant` ; T2 pour `conjoint_decede`, `NA` si T2 n'est pas datée.
- Une ligne exclue, refusée, ou d'effet postérieur à A est traitée comme pour `deces`.

### 3.2 Suivi du conjoint

`suivi_conjoint_a_date(vue, famille)` de `donnees`, sans point : une ligne par dossier de la garantie, dans l'ordre d'`etats_a_date()`.

| Colonne | Contenu |
|---|---|
| `id_membre`, `cause_conjoint` | conjoint retenu (§ 3.3), ou la cause : `absent`, `plusieurs`, `non_vise`, `decede_avant`, `non_determine` |
| `date_second_deces`, `source_second_deces` | § 3.4 |
| `simultane` | conjoint décédé le jour S sans `second_deces` |
| `date_derniere_information`, `source_derniere_information` | § 3.6 |

### 3.3 Conjoint retenu
- Lignes de `famille` valables à A, non exclues, **rattachées au sinistre** (`id_sinistre`), de lien admis par `conjoint_vise` (`.LIENS_CONJOINT_VISE`), sans décès antérieur à S. C'est la règle de D14 et des rentes à constituer.

| Situation | Effet |
|---|---|
| une ligne | conjoint retenu |
| aucune ligne de conjoint, ou plusieurs éligibles | `famille_non_determinee` |
| lien non admis, ou décès avant S | dossier à 0 dans DE1, ligne `sans_conjoint_survivant` |
| `conjoint_vise` inconnu | `parametre_non_determine` |

- Un capital **fixé** ne lit pas le conjoint. Un `second_deces` sans capital fixé ne le lit que si `age_limite_conjoint` est renseigné.
- *Annotation du 25/12/2026 (`0.1.6`)*, capitaux dus, avis d'`actuary-approfondi`, codés (`54fc3d2`) :
  - **Capital non fixé, `age_limite_conjoint` renseigné, sans conjoint retenu** (absent, plusieurs, lien non admis, décès avant S) : `famille_non_determinee`. La fin de la garantie ne se calcule pas.
  - **Capital non fixé, sans âge limite** (*texte de la `0.1.7`*) : le conjoint n'est pas lu. Un `second_deces` du dossier ouvre le capital quel que soit le conjoint en base : absent, plusieurs, lien non admis, ou mort avant S selon la famille. Le droit est tenu pour reconnu. La majoration pour conjoint suit, elle, la famille : un conjoint mort avant S ne l'ouvre pas (limite, § 10).
  - **Capital fixé sans `second_deces` propre** : les lignes du conjoint ne sont lues que pour dater le décès (§ 3.4, § 6.1).

### 3.4 Second décès connu

Priorité au `second_deces` du dossier. S'il y en a plusieurs, la date la plus ancienne (*`0.1.3`*). À défaut, la plus ancienne des dates suivantes, au plus A, **pour la même personne** :
1. `famille.date_deces` du conjoint ;
2. `fin_service` de motif `deces_beneficiaire` d'une rente dont il est le membre (D10f) ;
3. sinistre `deces` de l'assuré `famille.id_assure_membre` (D07a) ;
4. `second_deces` d'un autre dossier de la garantie, sur le même sinistre.

- **Lu comme un fait** : le dossier passe dans DE3, statut `jugement_expert`, ligne `second_deces_connu_ailleurs`. Précédent : décès connu d'un bénéficiaire de rente (B4b, B5f). Le garder en cours vaudrait 3 232 € au lieu de 120 389 € sur le cas N13 **[V]**.
- La déclaration de D10f ajoute le code `D10f` sous `regle`. Elle ne change pas le montant.
- L'identité du membre écarte la fausse alarme de #128, point 2 (rente d'un ex-conjoint).
- D07a n'est pas détecté sur ces dossiers (`R/donnees.R:8671`) : le bilan ne change pas ; la ligne d'indicateur le remplace.
- *Annotation du 25/12/2026 (`0.1.3`)*, avis d'`actuary-approfondi`, codés (`33e4d4f`, `8d30cd0`) :
  - **Source 4, rapprochée sur la personne.** L'autre dossier retient le même conjoint, ou n'en retient aucun alors que celui-ci est le seul candidat du sinistre : sa date est lue. Il en retient un autre : il est ignoré. Il n'en retient aucun entre plusieurs candidats : la personne est indéterminée, et l'état est non déterminé, **en dernier recours** (aucune autre source, ni décès simultané, ni capital fixé).
  - **Source de date inconnue** (refusée, ou tenue pour inconnue par D02a) : décès connu, date inconnue. Le dossier ouvert est non déterminé, même si une autre source est datée.
  - **Source 3 écartée** si le conjoint porte l'identifiant de l'assuré décédé (`famille.id_assure_membre` erroné) : ce sinistre est le premier décès. Le contrôle général manque : #436, hors de B6 (**M1423**).
- *Annotation du 25/12/2026 (`0.1.3`)*, **dates discordantes** (Q-296 (a), **M1421**) : une source au jour S et une autre postérieure font un **capital dû**, non un décès simultané (§ 3.5).
- *Annotation du 25/12/2026 (`0.1.4`)*, **règle de T2** (**M1425** ; avis d'`actuary-approfondi`). Elle vaut sans `second_deces` ni capital fixé au dossier, et sans source de date inconnue. Si la plus ancienne date vaut S, on retire les dates égales à S :
  - il ne reste rien : décès simultané (§ 3.5) ;
  - sinon, T2 est la plus ancienne des dates restantes, et la source est celle qui la porte (à égalité, ordre actuel des sources).
  - Colonne logique nouvelle du suivi, `survenance_ecartee` : vraie si une date égale à S a été retirée au profit d'une date postérieure.
  - **Inchangés** : `second_deces` du dossier prioritaire, même daté de S ; capital fixé : la plus ancienne date, S comprise ; date antérieure à S ; source de date inconnue.

### 3.5 Cas particuliers

| Cas | Traitement |
|---|---|
| `second_deces` daté du jour S | droit reconnu : DE3 |
| conjoint mort le jour S, sans `second_deces` ni capital fixé au dossier ; *`0.1.3`* : **toutes** les dates connues valent S (**M1421**) | DE1 à 0, ligne `deces_simultane_non_reconnu` (Q-290 (a), *décidé*, **M1415**) |
| *`0.1.3`* : une source au jour S, une autre postérieure, sans `second_deces` au dossier | capital dû : DE3 (Q-296 (a), *décidé*, **M1421**) ; *`0.1.4`* : T2 = la plus ancienne date **postérieure à S** (**M1425**) ; T2 > f : 0, ligne `second_deces_hors_garantie` ; statut `jugement_expert` |
| *`0.1.3`* : décès antérieur à S lu ailleurs (sources 2 à 4 du § 3.4) | non déterminé : `parametre_non_determine` |
| `second_deces` antérieur à S | `parametre_non_determine` |
| T2 postérieure à f | DE3 à 0, ligne `second_deces_hors_garantie` |
| `fixation_capital` sans `second_deces` ni autre source | T2 = plus récente information **au plus égale à la première fixation** : revalorisation la plus longue, donc prudent. Ligne `date_second_deces_supposee` |
| dossier clos (sauf `regle`, `depot_cdc`, `refus`) et second décès connu, T2 ≤ f | hors population, ligne `second_deces_dossier_clos` |

*Annotations du 25/12/2026 (`0.1.3`)* :
- Le décès du jour S peut être lu sur n'importe quelle source, autre dossier compris : le traitement est le même.
- **M1421 précise M1415.** Le code de `35a7a2d` suit encore l'ancienne règle : `suivi_conjoint_a_date()` compare à S la **plus ancienne** date, et rend donc simultané un dossier aux dates discordantes. Correction jointe au rang 5 (#431) : *`0.1.7`* : faite (`54fc3d2`).
- ~~***Ouvert***~~ *soldé en `0.1.4`* : la décision ne dit pas quelle date prendre pour T2. Le § 3.4, lu à la lettre (la plus ancienne), donne S : revalorisation légale la plus longue, et capital à 0 seulement si aucun enfant n'était à charge en S. À confirmer par `actuary-approfondi` au rang 5.
- *Annotation du 25/12/2026 (`0.1.4`)* : point soldé par le mainteneur (**M1425**). T2 est la plus ancienne date **postérieure à S** (§ 3.4). Écartée : T2 = S (130 322 € sur N1 ; 109 649 € sur N3, qu'aucune version des faits ne soutient ; *rapporté*).
- `famille.date_deces` antérieure à S ne relève pas de la ligne « décès antérieur à S lu ailleurs » : le conjoint n'est pas retenu (§ 3.3, dossier à 0).
- *Annotation du 25/12/2026 (`0.1.6`)*, avis d'`actuary-approfondi`, codés (`54fc3d2`) :
  - **T2 postérieure à f** : la ligne du tableau vaut pour un capital **non fixé**. Un montant fixé est conservé : la fin de la garantie n'est pas lue (limite, § 10).
  - **Dossier clos** : la ligne `second_deces_dossier_clos` est émise si T2 ≤ f, ou si T2 et f ne se comparent pas ; T2 supposée comprise.
  - **« Second décès connu »** comprend le capital fixé sans second décès daté : la fixation établit le décès, la date est supposée (`source=supposee`).
- *Annotation du 25/12/2026 (`0.1.7`)*, avis d'`actuary-approfondi`, conformes au code :
  - **Date supposée** : seulement si aucune source du § 3.4 n'établit le décès. Une source datée donne sa date, S comprise. Une source de date inconnue, ou une source 2 à 4 antérieure à S, arrête le poste : la fixation ne la remplace pas. `famille.date_deces` antérieure à S n'est pas une source, car le conjoint n'est alors pas retenu (§ 3.3) : la date est supposée.
  - **Montant fixé et fin de la garantie** : f n'est pas lue pour un dossier non clos, dont le montant est conservé. Elle l'est pour un dossier clos, à la seule fin de décider de la ligne `second_deces_dossier_clos` ; aucun montant n'en dépend.

### 3.6 Dernière information
- D = la plus récente, au plus A, de : S ; `sinistres.date_instruction` ; `mise_a_jour` du dossier, ou du sinistre sans dossier.
- Un `mise_a_jour` sans justificatif compte : jugement d'expert, légèrement non prudent, limite (§ 10).
- Un `mise_a_jour` exclu, ou de date inconnue (D02a sous H), est ignoré : D recule, prudent. Une date d'instruction inconnue l'est aussi.
- `demande_mise_a_jour` est sans effet.

### 3.7 Défauts

| Défaut | Traitement en B6 |
|---|---|
| D07c, fin de charge passée | dossier **gardé** : DE1 vaut 0 par le calcul, DE2 est conservé. `regle` ajoute le code `D07c` ; le montant est le même sous `signalement` (règle des rentes d'éducation) |
| D07a, D10f | § 3.4 |
| D10c, dossier `deces` absent | sans effet : le capital vient du contrat |
| D05, D06 | clôture retenue, comme pour `deces`. D06 `regle` n'a pas de lecteur : limite **héritée de #411**, non prudente |
| ~~D02a~~ date d'effet refusée ou absente (*`0.1.3`*) | `second_deces`, `fixation_capital`, clôture ou réouverture de date ~~inconnue~~ refusée : `parametre_non_determine` ; de date absente : arrêts du bilan. D02a ne vise pas ces types d'événement, seulement les entrées en incapacité ou en invalidité et `mise_a_jour` (`.TYPES_D02A_EVENEMENTS`) |
| D03a, D03b, D03c, D03h | § 6.3 |
| D01b, D10b, D11, D12 | filtres d'exclusion et de couverture du capital décès |
| D13, D14 | comptés, non valorisés (§ 7.3), quelle que soit la déclaration |

### 3.8 Valeurs en dur

Base du § 8 à A = 2025-12-31 **[V]** pour ces lignes :

| Dossier | `etat_dossier` | T2 | D |
|---|---|---|---|
| DE1 ; DE2 ; DE3 | ouvert | — | 2025-02-15 ; 2024-08-01 ; 2024-01-10 |
| DE4 ; DE5 | ouvert | — | 2025-12-31 ; 2025-06-30 |
| DE6 ; DE7 | capital dû | 2025-03-20 ; 2025-02-01 | — |
| DE8 | capital dû | 2024-06-03 (supposée) | — |
| DE9 ; DE10 | clos | — ; 2024-02-05 | — |
| DE11 | capital dû | 2024-09-14 | — |
| DE12 | ouvert | aucune (simultané) | 2024-11-04 |
| DE13 | ouvert | 2025-08-11 (sinistre SN20) | 2023-10-02 |
| DE14 ; DE15 ; DE17 | ouvert | — | 2024-07-01 ; 2023-04-03 ; 2024-04-02 |
| DE16 | capital dû | 2025-07-01 | — |

Cas par appel direct (règle, à coder) :

| Événements | Résultat |
|---|---|
| fixation 2025-04-01, clôture `regle` 2025-05-01, réouverture 2025-06-01 | capital dû, 2025-06-01 |
| clôture `extinction` 2025-03-01, réouverture 2025-06-01 | ouvert, 2025-06-01 |
| `second_deces` d'effet 2024-10-01 saisi le 2025-07-01, clôture `extinction` d'effet 2025-03-01 | clos ; T2 = 2024-10-01 ; ligne `second_deces_dossier_clos` |
| `second_deces` d'effet 2026-01-10 | ignoré : ouvert |
| `second_deces` exclu pour `engagement` | ignoré : ouvert |
| `mise_a_jour` d'effet 2026-01-15 | D inchangée |

**Critères (rang 3)** : un seul automate ; valeurs ci-dessus ; résultats de `deces` et de l'arrêt de travail `identical()` ; chacune des quatre sources du § 3.4 testée ; 24 couples `identical()`.

## 4. Capital d'un dossier

    K0 = C0 × taux_capital(double effet)

- **C0**, capital décès du contrat : version `deces` de même contrat et même collège en vigueur à S (`garantie_en_vigueur_cles()`). Aucune, plusieurs ou verdict inconnu : `parametre_non_determine`.
- C0 = `capital_forfaitaire`, sinon assiette × (`taux_capital` + majorations), par `.reconstituer_capital()`, **seule implémentation**. Elle reçoit en arguments la version `deces` et la survenance lue au sinistre. P1, P2 et tardifs `identical()`.
- **Majorations comprises** (Q-291 (a), *décidé*, **M1416**). Dossier instruit : famille réelle ; non instruit : `structure_familiale` du plan.
- *Annotation du 31/12/2026 (#447, M1492, M1495)* : non instruit, présences de la famille en base, à défaut `structure_familiale` (spécification de B6r, § 2).
- *Annotation du 25/12/2026 (`0.1.3`)*, **enfant né après S** (Q-297 (a), **M1422** ; #435) : dans un dossier instruit, un enfant vivant de naissance postérieure à S, enregistré comme né, est compté pour la majoration comme **à naître à S**, sans borne de délai (M343, M662, M1144). ~~Aujourd'hui, `calculer_age()` rend `NA` et `.reconstituer_capital()` arrête le poste (`famille_non_determinee`), en capital décès comme en double effet. **Non codé à `35a7a2d`.**~~ *Soldé en `0.1.7`* : codé et **visé** (**M1432**). Un total `deces` peut passer d'arrêté à calculé : tableau avant / après et visa du mainteneur. La fin de charge (§ 5.1) lit déjà la naissance réelle.
- *Annotation du 25/12/2026 (`0.1.4`)*, règles de #435 (avis d'`actuary-approfondi`) :
  - l'enfant né après S compte sans borne de délai, **même décédé depuis** ; il est alors à charge jusqu'à la veille de son décès ;
  - il compte dans n et dans f **depuis S**, comme un enfant `a_naitre` ;
  - le statut du résultat ne change pas ;
  - inchangés : enfant handicapé, ligne sous D03a, survenance inconnue.

  Cas en dur (valeurs d'`actuary-approfondi`, *rapportées*) :

  | Cas | Modification | Résultat attendu |
  |---|---|---|
  | DO1 (capital décès), S = 2024-07-01 | ME2 né le 2024-08-01 | 85 747,20, `exact`, au lieu d'un arrêt |
  | N6 | MN62 né le 2023-01-15 | capital 154 545,15 ; DE3 159 759,7997489589 |
  | N2 | MN23 né le 2024-09-01, `second_deces` au 2025-10-01 | DE3 99 211,5390410959 |
  | N4 | MN41 né le 2024-05-20 | f = 2042-05-19 ; DE1 6 189,3928791993 |
- *Annotation du 25/12/2026 (`0.1.9`)*, avis d'`actuary` : exception à « même décédé depuis ». Si le décès enregistré **précède la naissance**, les dates sont incohérentes : l'enfant n'est pas compté comme à naître, son âge est inconnu, et le poste s'arrête (`famille_non_determinee`), comme avant `8f6cdbc`. Un décès le jour de la naissance ou après ne change rien : l'enfant est compté. Un enfant `handicape` ou `a_naitre` reste compté par sa situation. DO1, ME2 né le 2024-08-01, décédé le 2024-07-11 : 85 747,20 → arrêt.
- La version de la garantie est celle du dossier, en vigueur à S : lecture (a) de 0r, R-4, pour le taux comme pour les paramètres.
- **Revalorisation contractuelle** Rc(S, t) : `taux_revalorisation` de la version, à chaque 1er janvier de ]S ; t] (`palier_1er_janvier`), jusqu'au second décès inclus. Elle continue après une résiliation : prudent.
- **Revalorisation légale** Rl(t, A) : `revalorisation$capital_deces`, à partir du second décès (M1411). Les deux ne se cumulent jamais sur un même jour.
- Un capital **fixé** est réputé comprendre Rc, non Rl. **[H]**

## 5. Rangs 4a et 4b — #430 : formules

### 5.1 Fin de garantie

    f = min( max_e f_e ; f_durée ; f_âge ; f_table )

| Terme | Règle |
|---|---|
| f_e, dernier jour à charge de l'enfant e | veille de l'atteinte de `age_limite`, ou d'`age_limite_etudes` s'il est `scolarise` ou `apprenti` et si le paramètre existe |
| enfant `handicape` sous `prolongation_handicap` | aucune fin ; ligne `terme_non_borne` |
| enfant au décès connu | au plus la veille du décès |
| enfant `a_naitre`, ou né après A | naissance au lendemain de A (règle de #299), `jugement_expert` |
| f_durée | `ajouter_mois(S, duree_garantie_mois)`, **ce jour compris** |
| f_âge | veille de l'atteinte d'`age_limite_conjoint` |
| f_table | fin de l'âge où la probabilité de décès vaut 1 |

- L'état de fin de charge vient d'`etat_fin_charge()`. Le calcul de la date est extrait de `.rentes_calcul()` : **une écriture**.
- Enfants lus : lien `enfant`, rattachés au sinistre. Aucun : `famille_non_determinee`.
- Un enfant de l'assuré non rattaché et sous sa limite lève la ligne `enfant_non_rattache`.
- La fin du contrat **n'entre pas** dans f (M1412).
- *Annotation du 25/12/2026 (`0.1.9`)* : une limite d'âge (`age_limite`, `age_limite_etudes`, `age_limite_conjoint`) supérieure à 200 ans (`AGE_MAXIMUM`) une fois effective, c'est-à-dire plus un an sous `depassement`, arrête l'unité qui la lit (`parametre_non_determine`). « Sans limite » se déclare par l'absence du paramètre (dictionnaire), non par une valeur comme 999. Un enfant non rattaché sous une telle limite est signalé (`enfant_non_rattache`).

### 5.2 Nombre d'enfants

n(v) : nombre d'enfants à charge jusqu'à v compris.
- `par_enfant` : n(v) = Σ_e P(v ≤ f_e).
- `global` : n(v) = max_e P(v ≤ f_e).
- P vaut 0 ou 1. Sous D03a, elle vaut la somme des poids de `loi_age_enfant` (censurée au plus jeune connu) dont la fin dépasse v. ~~Pour un versement par enfant, l'espérance est linéaire : résultat exact sous la loi.~~
- *Annotation du 25/12/2026 (`0.1.3`)* : `loi_age_enfant` est la loi du **plus jeune** enfant. Sous `par_enfant`, le résultat est exact sous la loi pour **une seule** naissance manquante, un majorant (prudent) au-delà. Sous `global`, il est exact si les enfants ont la même limite d'âge, un majorant sinon.

### 5.3 Pas, date du décès, survie
- **Bornes** : l'origine o, les dates `ajouter_mois(o, j)`, les f_e et la fin. n est donc constant sur chaque pas ]u ; v] et se lit en v.
- **Date d** : `date_capital_pas()` selon `paiement_capital`, `fin_pas` ou `milieu_pas` (règle de P3 et du maintien).
- **Survie** L(t), vue de D : `survie_conditionnelle()` sur la grille des veilles des dates d'atteinte des âges, avec q' = min(1, κ q) ; *`0.1.3`* : **q' = 1 si q = 1**, quel que soit κ.
- *Annotation du 25/12/2026 (`0.1.9`)* : ~~Aucun délai de règlement : prudent si le taux est positif ou nul.~~ Aucun délai de règlement n'est compté : ni l'actualisation, ni la revalorisation légale de cette période. Prudent si le taux d'actualisation est au moins égal au taux de revalorisation légale, légèrement non prudent sinon. Ordre de grandeur : ((1+r)/(1+i))^δ − 1, soit environ 0,2 % pour 30 jours avec r = 3 % et i = 1 % (approximation, non mesurée par le moteur).
- *Annotation du 25/12/2026 (`0.1.3`)* : le dernier âge ferme la table. Sans cette règle, avec κ < 1, la survie ne s'éteint jamais et un dossier sans autre fin (enfant handicapé sous prolongation, ni durée ni âge limite) arrête la garantie (`horizon_non_borne`). Avis d'`actuary-approfondi`, codé (`14f9943`) ; ~~***non visé par le mainteneur***, à lui porter avec le visa du rang 5~~ **visé** le 25/12/2026 (**M1430**). Sans effet à κ ≥ 1, donc sur E1 et E2 (κ = 1,5).

### 5.4 Valeurs

    DE2 = (1 + g_psap) × Σ sur ]D ; min(A, f)]  K0 · Rc(S, d) · n(v) · [L(u) − L(v)] · Rl(d, A)
    DE1 = (1 + g_gestion) × Σ sur ]A ; f]      K0 · Rc(S, d) · n(v) · [L(u) − L(v)] · (1 + i)^(−duree_annees(A, d))

- DE1 = 0 si f ≤ A. DE2 = 0 si D ≥ min(A, f).
- DE1 : type `taux`, origine A. DE2 : type `aucune`, flux daté du décès, donc au plus A.
- Deux lignes d'échéancier par pas : `capital_unique` et `frais` ; état `conjoint_decede`.
- **Sans double compte** : à taux, frais et revalorisation nuls, DE1 + DE2 = K0 × [1 − L(f)] (cas H4).

**Statut**

| Poste | Statut |
|---|---|
| DE1 | `exact` si κ = 1, sans hypothèse par défaut ni naissance substituée ; `jugement_expert` sinon, *`0.1.3`* : donc aussi pour un décès simultané non reconnu, une loi lue hors de ses axes ou la structure familiale du plan |
| DE2 | `jugement_expert` |
| DE3 | `exact` si le capital est fixé, T2 connue et la méthode `capital_dossier` ; `jugement_expert` sinon |

*Annotation du 25/12/2026 (`0.1.5`)* : le statut de DE1 suit κ même quand la part postérieure à A est nulle (`jugement_expert` si κ ≠ 1 ; avis d'`actuary-approfondi`, code inchangé). Une part sans pas ne lit aucune loi (codé en `13273ca`) : elle ne porte ni lecture hors axes, ni le statut qui en découle.

### 5.5 Table du conjoint
- Usage **propre** : `mortalite_conjoint_capital`, nature `mortalite`, axes `age` ou `age;generation`, pas annuel, absence non admise. Il n'est porté par aucune transition ; son pas est une constante (précédent : `mortalite_arret_travail`).
- Une table unique, ou une par sexe `list(F, M)` ; le sexe lu est celui du conjoint.
- `surmortalite = list(conjoint_survivant = κ)`, réel ≥ 0, exigé avec chaque table, **sans valeur par défaut**. 1 signifie « comme la table » ; ce choix se motive.
- Ligne `mortalite_corrigee` si κ ≠ 1 ; `depassement` TRUE si la table est déclarée homologuée : corrigée, elle ne l'est plus à la lettre (0r, R-1). *`0.1.3`* : `NA` pour toute autre table.
- Table homologuée unique la plus prudente : TH 00-02, sur source secondaire ; à confirmer sur le fac-similé du JO **[NV]**.

### 5.6 Taux et frais

| Poste | Taux | Chargement |
|---|---|---|
| DE1 | réel, ou `taux_tarif` de la version (D03h à défaut, M86) ; lignes `tarif_vie` et `A132_1` | `taux_chargement_gestion` (tarif) |
| DE2, DE3 | aucun | `taux_chargement_psap` |

L'entrée de l'autre rattachement est refusée (`plan_invalide`).

## 6. Catalogue et plan

### 6.1 Lignes de catalogue (rang 4b ; DE3 au rang 5)

```csv
# garanties.csv
double_effet,deces,v1
# flux.csv
double_effet,capital,capital_unique,conjoint_decede,taux_capital;age_limite;age_limite_etudes;duree_garantie_mois;age_limite_conjoint;taux_revalorisation
double_effet,frais,frais,conjoint_decede,
# usages_tables.csv
double_effet,mortalite_conjoint_capital,mortalite,age|age;generation,FALSE
# liens.csv
double_effet,deces,double_effet
# postes.csv
double_effet,engagements_en_cours,engagement,dossiers,,,provision_mathematique_vie,TRUE,temporaire_deces_conjoint,
double_effet,seconds_deces_non_connus,engagement,dossiers,,,psap_vie,TRUE,deces_conjoint_non_connus,
double_effet,capitaux_dus,engagement,dossiers,,,psap_vie,TRUE,capital_dossier;capital_dossier_reglement,
```

- `transitions.csv` inchangé. L'état payeur est `conjoint_decede` : payer depuis `conjoint_survivant` ferait exiger les lois de la rente de conjoint. La description des deux états est élargie dans `etats.csv`.
- `METHODES_DECES_CONJOINT` de `garanties` : liste unique des deux méthodes, lue par `plan`, l'orchestration et `engagement`. Aucune méthode ne nomme la garantie.
- Les lignes s'ajoutent en fin de fichier.

**`lectures.csv`**, communes aux trois postes :

| Table | Colonnes |
|---|---|
| `extraction` | `type_organisme` |
| `contrats` | `id_contrat`, `nature_contrat`, `date_terme`, `date_fin`, `motif_fin`, `date_saisie_fin` |
| `garanties_souscrites` | `id_garantie_souscrite`, `id_contrat`, `code_garantie`, `college`, `date_effet`, `date_fin`, `type_assiette`, `periodicite_cotisation`, `taux_technique_tarif`, `conjoint_vise`, `versement_double_effet`, `non_remariage`, `prolongation_handicap` |
| `parametres` | `id_garantie_souscrite`, `parametre`, `valeur` |
| `assures` | `id_assure`, `sexe`, `date_naissance` |
| `affiliations` | `id_affiliation`, `id_assure`, `id_contrat`, `college`, `date_debut`, `date_fin`, `date_saisie`, `salaire_reference` |
| `famille` | `id_membre`, `id_assure`, `lien`, `sexe`, `date_naissance`, `id_sinistre`, `id_assure_membre`, `situation`, `date_deces`, `date_saisie` |
| `sinistres` | `id_sinistre`, `id_assure`, `nature_sinistre`, `date_survenance`, `date_instruction`, `date_saisie` |
| `dossiers` | `id_dossier`, `id_sinistre`, `id_garantie_souscrite`, `date_ouverture` |
| `rentes` | `id_rente`, `id_dossier`, `id_membre`, `date_saisie` |
| `evenements` | `id_evenement`, `id_sinistre`, `id_dossier`, `id_rente`, `type_evenement`, `date_effet`, `date_saisie`, `montant`, `motif` |
| `prestations` | `id_prestation`, `id_dossier`, `type_prestation`, `nature_mouvement`, `date_reglement`, `montant`, `date_saisie` |

*Annotation du 25/12/2026 (`0.1.6`)*, lignes de `famille` lues pour un capital **fixé** (avis d'`actuary-approfondi`, codé en `54fc3d2`) : sans `second_deces` propre, les seules lignes de lien de conjoint ou de lien refusé, qui datent le décès ; avec un `second_deces` propre, aucune.

### 6.2 Plan

```r
postes$double_effet <- list(
  engagements_en_cours = list(methode = "temporaire_deces_conjoint", parametres = list(
    paiement_capital = "fin_pas" | "milieu_pas",
    poursuite_etudes = "certaine", remariage = "ignore",
    revalorisation_contractuelle = "palier_1er_janvier",
    structure_familiale = list(taux_conjoint = , nombre_enfants = ),
    age_limite_enfant_majoration = <entier 0 à 30>, liens_conjoint_majoration = <liens>,
    ecart_age_conjoint = <entier −30 à 30>,          # sous D03a regle
    loi_age_enfant = list(age = , probabilite = ))),  # sous D03a regle
  seconds_deces_non_connus = list(methode = "deces_conjoint_non_connus", parametres = list()),
  capitaux_dus = list(methode = "capital_dossier", parametres = list()))
                                                      # délai exigé sous capital_dossier_reglement
tables$mortalite_conjoint_capital <- list(identifiant = , empreinte = , statut = , hors_axes = ,
  surmortalite = list(conjoint_survivant = <réel ≥ 0>))
taux$double_effet$engagements_en_cours$comptes_sociaux <- <réel> | "taux_tarif"
frais$double_effet$engagements_en_cours$comptes_sociaux$taux_chargement_gestion <- <réel ≥ 0>
frais$double_effet$seconds_deces_non_connus$comptes_sociaux$taux_chargement_psap <- <réel ≥ 0>
frais$double_effet$capitaux_dus$comptes_sociaux$taux_chargement_psap <- <réel ≥ 0>
```

- **Entrées à valeur unique** : `poursuite_etudes`, `remariage`, `revalorisation_contractuelle`. Elles rendent l'hypothèse visible dans la fiche.
- **Une déclaration pour trois postes** : DE2 et DE3 lisent les paramètres, le taux et les hypothèses de DE1. Une hypothèse déclarée pour DE2 ou DE3 est refusée (`plan_invalide`, précédent QB12).
- **Exigés avec la garantie** : `serie_tme`, `conventions$limite_age`, `revalorisation$capital_deces` (`taux_par_annee`, `prorata` ; `taux_futur` sous `capital_dossier_reglement`).
- *`0.1.6`* : `delai_reglement_jours` est exigé sous `capital_dossier_reglement`, admis sans effet sous `capital_dossier`, comme en P1.
- **Lien** : `liens$double_effet$deces$double_effet = list()`, exigé seulement si `deces` est aussi au périmètre.

### 6.3 Refus et données manquantes

| Situation | Motif |
|---|---|
| paramètre, taux, table, coefficient ou frais absent | `plan_incomplet` |
| valeur hors domaine, clé inconnue, chargement de l'autre rattachement | `plan_invalide` |
| D03a `regle` (poste DE1 ou `tous`) sans `ecart_age_conjoint` ou `loi_age_enfant` | `plan_incomplet` |
| `loi_age_enfant` différente de celle d'un autre poste | `plan_invalide` (QB4b-5) |
| `ecart_age_conjoint` différent de celui des **autres** garanties | **admis** (M1413) ; l'égalité reste exigée entre elles |
| `structure_familiale`, `age_limite_enfant_majoration` ou `liens_conjoint_majoration` différents de P1 | `plan_invalide` (Q9) |
| année absente de `taux_par_annee` entre la première date de décès possible et A | `plan_incomplet` [V] |

| Donnée manquante | Traitement |
|---|---|
| naissance du conjoint (D03a) | `naissance_imputee_conjoint()` ; `NA` ou absence d'hypothèse : `famille_non_determinee` |
| naissance d'un enfant (D03a) | mélange sous `loi_age_enfant` ; sans hypothèse : `famille_non_determinee` |
| sexe du conjoint (D03b) | lu seulement si la table est par sexe |
| salaire (D03c) | hypothèse par collège, refus différés R2 puis R1 |
| taux du tarif (D03h) | valeur déclarée ; lu par DE1 seul ; *`0.1.3`* : hypothèse exigée **même sous un taux de DE1 déclaré** en réel, car les lignes `tarif_vie` et `A132_1` lisent le tarif ; sinon refus `declaration_manquante` |

L'exclusion du nœud à écart propre se fait par `METHODES_DECES_CONJOINT`, sans nom de garantie.

## 7. Arrêts, restitution, limites

### 7.1 Ordre
1. Arrêts du bilan ; garantie invisible ; lignes refusées lues par une unité.
2. Par unité : plus petit dossier (octets), puis premier motif de `parametre_non_determine`, `famille_non_determinee`, `affiliation_non_determinee`, `assiette_non_determinee`, `hors_domaine`, `hors_axes`, `horizon_non_borne`.
3. Refus de lecture différés : D03c, D03b, D03h.
4. `montant_non_fini`.

Une unité ouverte arrête DE1 et DE2 ; une unité à capital dû arrête DE3 ; une unité d'état non déterminé arrête les trois.

*Annotation du 25/12/2026 (`0.1.9`)* :
- `horizon_non_borne` vaut aussi pour une table du conjoint qui n'atteint pas 1 et que le calcul lirait au-delà de 200 ans, même si la garantie a une fin.
- Par `id_sinistre`, seuls les événements sans dossier, ou de dossier refusé, sont lus. Un événement d'un dossier d'une autre garantie, ou d'un dossier absent de la base, n'arrête pas les postes et ne leur ajoute aucun code. Le second cas relève de D04b, dont l'exclusion est exigée au plan.
- Un dossier `capital_du` dont une date manque, ou dont le second décès précède le premier, arrête le **seul** poste des capitaux dus. Un dossier du groupe `non_determine` arrête les trois.

### 7.2 Unités
- DE1 : tous les dossiers ouverts sans second décès connu, à 0 compris.
- DE2 : ceux où D < min(A, f).
- DE3 : capitaux dus, à 0 compris (§ 3.5).
- Clos : hors population ; à 0 si une hypothèse de la vue décide de la clôture (règle de P1).
- *Annotation du 25/12/2026 (`0.1.3`)* : ce dossier clos est restitué à 0 dans **DE1 seul**, sans échéancier ; il n'a ni second décès connu ni capital fixé.
- *Annotation du 25/12/2026 (`0.1.6`)*, depuis DE3 (avis d'`actuary-approfondi`, codé en `54fc3d2`) : ce dossier clos est restitué à 0 dans **un seul poste** : DE3 si un second décès est connu ou un capital fixé, DE1 sinon.
- *Annotation du 25/12/2026 (`0.1.7`)*, **échéancier de ce dossier clos** : aucune ligne en DE1 ; en DE3, deux lignes de flux nul (`capital_unique`, `frais`) au lendemain de A, comme en P1 (même fonction). Écart de forme, sans effet sur les montants.

### 7.3 Indicateurs, dans cet ordre

| Code | Poste | Contenu |
|---|---|---|
| `tarif_vie`, `A132_1` | DE1 | une ligne par version valorisée ; mention « par interprétation » pour une mutuelle |
| `mortalite_corrigee` | DE1 | § 5.5 |
| `R132_3_1` | DE2, DE3 | années employées ; détail complété de `;depart_second_deces_par_interpretation` pour une institution de prévoyance ou une mutuelle (M1411) |
| `contrat_resilie` | les trois | dossier d'un contrat **collectif** fini entre S et A ; `valeur_retenue` = montant (M1412) ; *`0.1.6`* : en DE3, détail complété de `;date_second_deces` |
| `terme_non_borne` | DE1 | dossier sans autre fin que le décès du conjoint ; montant |
| `remariage_ignore` | DE1 | nombre de dossiers dont la clause cesse au remariage ; *`0.1.3`* : dossiers échus compris |
| `second_deces_connu_ailleurs`, `date_second_deces_supposee`, `second_deces_hors_garantie` | DE3 | § 3.4, § 3.5 ; source et date ; *`0.1.4`* : détail de `second_deces_connu_ailleurs` complété de `;survenance_ecartee` si une date égale à S a été écartée (**M1425**) ; aucun code nouveau ; *`0.1.6`* : détail de `second_deces_hors_garantie` : `id_dossier;date_second_deces;fin_garantie` |
| `deces_simultane_non_reconnu`, `sans_conjoint_survivant`, `enfant_non_rattache` | DE1 | § 3, § 5.1 |
| *`0.1.3`, ~~non visé~~ visé (**M1430**)* : `sans_enfant_a_charge` | DE1 | aucun enfant vivant au premier décès : dossier à 0 ; ligne placée après `sans_conjoint_survivant` |
| `second_deces_dossier_clos` | DE3 | § 3.5 ; *`0.1.6`* : `depassement` TRUE ; détail `id_dossier;source;date_second_deces;motif_cloture` |
| `dossiers_potentiels` | DE1 | une ligne par cause non nulle (`instruction_pendante`, `instruction_absente`, `dossier_non_ouvert` ; *`0.1.3`, ~~non visé~~ visé (**M1430**)* : `dossier_non_ouvert_indetermine`, verdict de D14 inconnu, compté à part) ; nombre ; `;non_valorises` ; `depassement` TRUE |
| `double_effet_limites` | DE1 | détail fixe : `premiers_deces_tardifs;maintien;victimes_non_declarees;deces_enfant_ignore;clause_simultane_absente;clause_resiliation_absente` |
| `hors_axes_derniere_valeur` | DE1, DE2 | existant |

- **Total incomplet tant que B6b manque** : `dossiers_potentiels` et `double_effet_limites` sont émises pour tout poste DE1 calculé, même sans unité. Sens : non prudent.
- Les trois causes viennent des fonctions existantes de D14 et des rentes à constituer. Leur liste de garanties admises est étendue ; pour cette garantie, seules les situations sans dossier sont rendues. **[V]** sur la base du § 8 : SN19 en instruction pendante, SN18 non ouvert.
- *Annotation du 25/12/2026 (`0.1.3`)* : `sans_enfant_a_charge` et la cause `dossier_non_ouvert_indetermine` sont **ajoutées** à la liste visée (avis d'`actuary-approfondi`, codés en `8d30cd0`). ~~***Non visées par le mainteneur***, à lui porter avec le visa du rang 5.~~ **Visées** le 25/12/2026 (**M1430**).

## 8. Rang 5 — #431 : capitaux dus

    Capital = montant fixé, sinon K0 × Rc(S, T2) × n(T2)
    Solde   = Capital × Rl(T2, A) − Σ paiements × Rl(règlement, A)
    DE3     = max(0, Solde) × [Rl(A, A + délai)] × (1 + g_psap)

Le facteur entre crochets ne joue que sous `capital_dossier_reglement`.

- **Critère de partage de #431**, à lire ainsi : « ou bien engagements en cours et décès non connus, ou bien capital dû ».
- **Une implémentation** : `capital_deces_dossier()` et la branche `.engagement_capital()`. Le test sur `deces` (`R/engagement.R:2288`) devient une configuration de la population : dossiers, date de départ T2, capitaux à reconstituer, version `deces`. Le corps du calcul ne change pas.
- Les facteurs d'issue de P1 (sans suite, IAD) ne s'appliquent pas : le droit est né.
- Il n'y a pas de poste séparé pour les capitaux non réclamés : ils sont dans DE3.
- Un montant fixé est un total : il n'est pas multiplié par le nombre d'enfants.

### 8.1 Base `construite-double-effet-01` (M1407)

Arrêté 2025-12-31, extraction 2026-01-31, historique depuis 2015-01-01, institution de prévoyance. Elle est acceptée sans refus ; défauts détectés : D03a (2), D03h (1), D07c (DE3), D10c (DE15), D14 (SN18) **[V]**.

| Contrat | Garantie `deces` | Garantie `double_effet` |
|---|---|---|
| **CE1** collectif, en cours | GD1 : taux 2 ; conjoint 0,5 ; enfant 0,25 | GE1 : taux 1, `global`, 18 ans, études 26 ans, revalorisation 0,01, tarif 0,01, `marie_pacs`, remariage exclu, handicap prolongé |
| **CE2** collectif, **résilié** le 2025-06-30 | GD2 : comme GD1 | GE2 : taux 0,5, `par_enfant`, 18 ans, 120 mois, conjoint 54 ans, revalorisation 0, **tarif manquant**, `marie` |
| **CE3** individuel de AN14 | GD3 : forfait 80 000 | GE3 : taux 1, `global`, 25 ans, revalorisation 0,02, tarif 0,005, `marie` |

Identifiants : sinistre SNk, dossier DEk, dossier décès DDk, assuré ANk, conjoint MNkC, enfants MNk1 à MNk3. Le sinistre et le dossier du cas k portent son numéro : ne pas confondre le dossier `DE1` et le poste DE1.

| Cas | Contrat | S | Instruction | Salaire | Conjoint, né le | Enfants, nés le | Événements du dossier | Objet |
|---|---|---|---|---|---|---|---|---|
| N1 | CE1 | 2023-03-10 | 2023-05-02 | 40 000 | 1982-05-20 | 2012-09-01 ; 2016-04-12 | mise à jour 2025-02-15 | chemin complet |
| N2 | CE2 | 2024-06-15 | 2024-08-01 | 30 000 | 1979-01-08 | 2007-08-30 ; 2010-03-03 ; 2015-11-20 | — | par enfant ; un enfant sort avant A ; résilié |
| N3 | CE1 | 2021-05-04 | 2021-07-01 | 36 000 | 1974-03-15 (PACS) | 2007-02-10 | mise à jour 2024-01-10 | **échu** : DE2 seul |
| N4 | CE1 | 2024-02-20 | 2024-04-10 | 28 000 | 1987-12-01 | 2014-06-06, scolarisé | mise à jour 2025-12-31 | D = A |
| N5 | CE1 | 2022-11-08 | 2023-01-05 | 32 000 | 1975-10-10 | 2009-01-20, handicapé | mise à jour 2025-06-30 | sans fin |
| N6 | CE1 | 2022-10-01 | 2022-12-01 | 50 000 | 1976-02-14 | 2011-07-07 ; 2013-09-09 | second décès 2025-03-20 | reconstitué |
| N7 | CE1 | 2023-01-16 | 2023-03-01 | 45 000 | 1980-06-01 | 2010-10-10 | second décès 2025-02-01 ; fixation 2025-04-01, 125 000 ; paiement 50 000 le 2025-10-01 | règlement partiel |
| N8 | CE1 | 2024-04-02 | 2024-06-03 | 30 000 | 1983-03-30 | 2012-02-29 | fixation 2025-09-01, 82 500 | second décès non daté |
| N9 | CE1 | 2021-03-01 | 2021-04-15 | 26 000 | 1970-08-18 | 2005-04-01 | clôture `extinction` 2023-04-01 | clos |
| N10 | CE1 | 2022-05-12 | 2022-07-01 | 35 000 | 1975-11-11 | 2008-12-24 | second décès 2024-02-05 ; fixation 2024-03-15, 98 000 ; paiement 98 560 et clôture `regle` 2024-05-20 | réglé |
| N11 | CE1 | 2024-09-14 | 2024-11-04 | 38 000 | 1981-01-05, mort le 2024-09-14 | 2015-05-15 | second décès 2024-09-14 | simultané reconnu |
| N12 | CE1 | 2024-09-14 | 2024-11-04 | 38 000 | 1984-08-20, mort le 2024-09-14 | 2016-01-10 | — | simultané non reconnu |
| N13 | CE1 | 2023-08-22 | 2023-10-02 | 42 000 | 1979-02-02, assuré AN20, décédé le 2025-08-11 (SN20) | 2011-11-11 | — | connu ailleurs |
| N14 | CE3 | 2024-05-05 | 2024-07-01 | — | manquant ; assuré né le 1980-02-29 | 2004-10-01 ; manquant | — | D03a, individuel |
| N15 | CE2 | 2023-02-01 | 2023-04-03 | 30 000 | 1977-07-17 | 2006-05-05 ; 2012-12-12 | — | sans dossier décès |
| N16 | CE1 | 2021-06-10 | 2021-08-02 | 24 000 | 1973-09-01 | 2006-01-31 | second décès 2025-07-01 | après la fin de charge |
| N17 | CE2 | 2024-02-10 | 2024-04-02 | 34 000 | 1981-10-04 | à naître | — | naissance substituée |
| N18 | CE1 | 2025-03-03 | 2025-05-05 | 30 000 | 1984-06-30 | 2018-08-08 | sans dossier double effet | D14 |
| N19 | CE1 | 2025-10-20 | — | 30 000 | — | — | sans dossier double effet | instruction pendante |

Les autres colonnes (assurés, dates de déclaration et de saisie, affiliations) sont dans `base.R` (§ 12), à transcrire dans `tests/b6_bases.R`. Référencée, la base ne change plus en place.

### 8.2 Plans et couples

| | **E1**, `double_effet_construit` | **E2**, `double_effet_construit_alternative` |
|---|---|---|
| Capitaux dus | `capital_dossier` | `capital_dossier_reglement`, 30 jours, `taux_futur` 0,025 |
| Date du décès | `milieu_pas` | `fin_pas` |
| Taux de DE1 | `taux_tarif` | 0 |

- **Communs** : périmètre `double_effet` ; κ = 1,5 ; gestion 0,02, PSAP 0,01 ; `ecart_age_conjoint` −4 ; `loi_age_enfant` uniforme de 0 à 17 ans ; limite d'âge (`atteinte`, `revolu`) ; majorations 26 ans et trois liens ; structure 0,6 et 1,2.
- **Revalorisation légale** : 2021 et 2022, 0,01 ; 2023, 0,0167 ; 2024 et 2025, 0,03 ; prorata `simple`.
- **Hypothèses** (`tous`, deux référentiels) : D03a `regle`, D03h 0, D07c `regle`, D14 `signalement`. Seuils : ceux de G1. Échéanciers restitués : N2, N3, N15 (dossiers DE2, DE3, DE15).
- **Table** `mortalite_conjoint_fictive_b6`, fictive, sans source : 18 à 110 ans, l_18 = 100 000. q par tranche d'âge :

| Âge | 18-39 | 40-49 | 50-59 | 60-69 | 70-79 | 80-89 | 90-99 | 100-109 | 110 |
|---|---|---|---|---|---|---|---|---|---|
| q | 0,001 | 0,0025 | 0,006 | 0,012 | 0,03 | 0,08 | 0,2 | 0,4 | 1 |

Empreinte mesurée : `70257dbd29b3da44e30c456fbe85a49d`. Série TME : `tme_fictive_v1_03`.

### 8.3 Valeurs attendues [V]

| Dossier | K0 | f | E1, poste DE1 | E1, poste DE2 | E2, poste DE1 | E2, poste DE2 |
|---|---|---|---|---|---|---|
| N1 | 120 000 | 2034-04-11 | 5 037,9969196015 | 410,7902336976 | 5 290,6058081945 | 410,2887820437 |
| N2 | 48 750 | 2033-01-07 | 2 696,2480069833 | 737,3400422189 | 2 696,2480069833 | 736,4238092192 |
| N3 | 99 000 | 2025-02-09 | 0 | 949,1645303591 | 0 | 948,7832676265 |
| N4 | 77 000 | 2040-06-05 | 4 880,2462340938 | absent | 5 332,3567730953 | absent |
| N5 | 88 000 | 2086-10-09 | 92 656,1067124880 | 284,2567630750 | 121 867,3908417966 | 283,9006289052 |
| N12 | — | — | 0 | absent | 0 | absent |
| N14 | 80 000 | 2049-05-04 | 16 517,1350138314 | 470,4264179152 | 17 426,5490167412 | 470,3636357550 |
| N15 | 45 000 | 2030-12-11 | 1 631,1017389354 | 682,0301193177 | 1 631,1017389354 | 681,3254984366 |
| N17 | 46 750 | 2034-02-10 | 1 990,2220316538 | 316,9336602058 | 1 990,2220316538 | 316,5359505709 |
| **Poste** | | | **125 409,0566575872** | **3 850,9417667893** | **156 234,4742174001** | **3 847,6215725571** |

| Dossier | Capital | T2 | E1, poste DE3 | E2, poste DE3 |
|---|---|---|---|---|
| N6 | 154 545,15 | 2025-03-20 | 159 759,7997489589 | 160 088,0733100869 |
| N7 | 125 000 | 2025-02-01 | 78 827,7328767123 | 78 989,7076702946 |
| N8 | 82 500 | 2024-06-03 | 87 309,0960860656 | 87 488,4983382972 |
| N11 | 85 500 | 2024-09-14 | 89 733,0377213115 | 89 917,4206755333 |
| N13 | 117 821,55 | 2025-08-11 | 120 388,6394754247 | 120 636,0133921550 |
| N16 | 0 | 2025-07-01 | 0 | 0 |
| **Poste** | | | **536 018,3059084730** | **537 119,7133863671** |

| Total `double_effet` | **E1** | **E2** |
|---|---|---|
| | **665 278,3043328495** | **697 201,8091763243** |

*Annotation du 25/12/2026 (`0.1.6`)* : totaux mesurés par le code (`54fc3d2`), égaux à ce tableau dans la tolérance, et **visés** par le mainteneur (**M1429**).

- Unités attendues : 9 (DE1), 7 (DE2), 6 (DE3) ; 15 dossiers distincts. DE9 et DE10 absents.
- Ligne `contrat_resilie`, N2, N15 et N17 : 6 317,57 dans DE1 ; 1 736,30 dans DE2.
- N5 dépasse son capital : le second décès est presque certain, la revalorisation égale le taux, et 2 % de frais s'ajoutent.
- **Tolérance** : |x − r| ≤ 1e-10 × max(1, |r|).

**Sensibilités** (plan E1 ; DE1 ; DE2) : κ = 1, 115 138,33 ; 2 567,94. κ = 2, 135 182,53 ; 5 133,31. `fin_pas`, 125 362,28 ; 3 847,62. Taux 0, 156 234,47 ; 3 850,94.

### 8.4 Cas recalculables à la main

Capital 100 000, table du § 8.2, frais et revalorisation nuls, `fin_pas`.

| Cas | Données | Calcul | Valeur |
|---|---|---|---|
| **H1** | né le 1976-01-01, D = A, f = 2026-12-31, κ = 1, taux 0 | 100 000 × 0,006 | **600** |
| **H2** | même conjoint, f = 2027-12-31 | 100 000 × (1 − 0,994²) | **1 196,40** |
| **H3** | né le 1982-01-01, D = A, f = 2037-12-31, κ = 1,5, taux 0 | 100 000 × (1 − 0,99625⁶ × 0,991⁶) | **7 391,2689680931** |
| **H4** | même conjoint, D = 2022-12-31, f = 2034-12-31, κ = 1,5, taux 0 | DE2 = 100 000 × (1 − 0,99625³) | DE2 **1 120,7865234375** ; DE1 **4 790,8373511745** ; somme **5 911,6238746120**, égale au calcul d'un bloc depuis D |

H4 avec la revalorisation légale du § 8.2 : DE2 = 1 168,2851646882.

## 9. Contre-vérification

- **Voie 1** (`v1.R`) : R de base, sans charger `provie` ; dates, âges, survies, revalorisations et actualisation réécrits. Elle fournit les valeurs en dur.
- **Voie 2** (`v2.R`) : prototype sur les fonctions du package, à partir de la base seule. Écart relatif maximal : **6,8 × 10⁻¹⁴** pour DE1 et DE2 ; DE3 égal à dix décimales **[V]**.
- Les deux voies partagent les choix de modèle : leur accord valide le calcul, non les hypothèses.
- **`lifecontingencies` 1.6.0** (archive CRAN, sans Java ; R 4.3.3), sur H3 **[V]** :

| Fonction | Valeur | Face au moteur |
|---|---|---|
| `Axn(x = 44, n = 12)`, taux 0 | 7 391,2689680931 | égal |
| `Axn(x = 44, n = 12, k = 12)`, taux 1 % | 6 883,1564650092 | moteur 6 883,1553617506 : −1,6 × 10⁻⁷ en relatif (mois en jours réels) |
| `Axn(x = 44, n = 12)`, taux 1 %, paiement annuel | 6 851,8087616804 | non comparable |

Les scripts vont dans `tests/contre_verification/b6/`, hors CI, avec les versions de R et du package. Les valeurs sont écrites en dur dans les tests.

## 10. Limites

| Limite | Sens | Forme |
|---|---|---|
| Dossiers potentiels, premiers décès tardifs (B6b) | non prudent | `dossiers_potentiels`, `double_effet_limites` |
| Maintien (B6c) ; victimes non déclarées (B3c) | non prudent | `double_effet_limites` |
| D06 `regle` sans lecteur (#411) ; `mise_a_jour` sans justificatif admis | non prudent | documentation |
| Enfant non rattaché au sinistre | non prudent | `enfant_non_rattache` |
| *`0.1.3`* : enfant non rattaché, devenu majeur entre la dernière information et A : non signalé, la limite d'âge étant lue à A, ni compté dans DE2 | non prudent | documentation |
| *`0.1.3`* : plusieurs `second_deces` de dates différentes au même dossier : la plus ancienne est retenue, sans signalement | selon le cas | documentation |
| Clauses sur le décès simultané et sur la résiliation absentes de la base | non prudent ; prudent | `double_effet_limites`, `contrat_resilie` |
| *`0.1.1`* : un refus de portée table ou colonne sur `dossiers` ou `evenements` arrête la temporaire décès, même sans sinistre `iad` (accepté par `actuary`, précédent M1393) | arrêt, aucun montant | `lectures.csv` ; documentation |
| Remariage (#283) et décès futur des enfants ignorés | prudent | indicateurs |
| Aucun second décès survenu n'est supposé appris (π = 1) | prudent | documentation |
| Surmortalité du veuvage : un coefficient constant | erreur de modèle | paramètre, sensibilités |
| Revalorisation contractuelle après le second décès non modélisée | non prudent si elle dépasse le taux légal déclaré | documentation |
| Conjoint mort le jour S : sa majoration n'est pas comptée (#319) ; *`0.1.4`* : y compris quand le capital est dû parce qu'une autre source donne une date postérieure, si la date S vient de `famille.date_deces` (N13 : 98 499,80 au lieu de 120 388,64, *rapporté*). Règle du capital décès, reprise telle quelle : limite documentée, **pas de correction dans B6** (**M1426**) | non prudent | documentation |
| *`0.1.4`* : enfant non né viable enregistré comme né après S : compté, aucune colonne ne le dit (#435) | prudent | documentation |
| *`0.1.5`* : assuré à plusieurs contrats dont toutes les versions sont exclues pour `engagement` : le sinistre reste compté en `instruction_pendante`, `dossiers_potentiels` trop élevé d'une unité (#439, hors de B6, **M1428**) | décompte seul, aucun montant | documentation |
| *`0.1.6`* : capital **fixé** pour un second décès postérieur à f : conservé, sans signalement ; statut possiblement `exact` | prudent | documentation |
| *`0.1.6`* : lectures déclarées communes aux trois postes (§ 6.1) : une valeur refusée d'une colonne inutile à `capitaux_dus` (sexe d'un membre) peut l'arrêter | arrêt, aucun montant | `lectures.csv` ; documentation |
| *`0.1.6`* : capital dû au-delà du délai de dépôt à la Caisse des dépôts, sans clôture `depot_cdc` : provisionné en entier, sans signalement, comme en P1 | exact ou prudent | documentation |
| *`0.1.6`* : `taux_futur` appliqué à l'année N+1 sans comparaison au minimum `R132_3_1`, sous une méthode « règlement » (E2 : −220,28 sur 537 339,99). Remède : déclarer N+1 dans `taux_par_annee`, ce qui rend la ligne d'indicateur. Commun au capital décès : #440, hors de B6 (**M1431**) ; *soldé le 31/12/2026 (#440, B6r) : la ligne de N+1 est émise* | non prudent si le taux est inférieur au minimum | documentation |
| *`0.1.7`* : enfant né après S compté sans borne de délai ni signalement (#435 ; même règle en D14 et R11, M343, M662). Une naissance saisie trop tard par erreur compte l'enfant pour la majoration et pour n, et prolonge f. Mesuré : N1, MN12 né le 2025-04-12 au lieu du 2016-04-12, engagements en cours 15 317,40 au lieu de 5 038,00 ; N2, MN21 né le 2025-11-30 au lieu du 2007-08-30, capital dû au 2025-10-01 148 817,31 au lieu de 99 211,54 | prudent | documentation |
| *`0.1.7`* : `second_deces` du dossier et conjoint mort avant S selon la famille, sans `age_limite_conjoint` : capital dû sans majoration du conjoint, contradiction non signalée (DE6 : 133 133,17 au lieu de 159 759,80) | prudent si la famille dit vrai (rien n'est dû) ; non prudent si sa date est fausse | documentation |
| *`0.1.7`* : dossier clos (hors `regle`, `depot_cdc`, `refus`) à capital fixé, second décès postérieur à f : aucune ligne `second_deces_dossier_clos`, alors que la fixation valait reconnaissance du droit | signalement manquant, aucun montant | documentation |
| *`0.1.8`* : capital **fixé** sans `second_deces` au dossier (DE8) : une date de naissance refusée du conjoint arrête le poste (D02c), alors que seule sa date de décès sert | arrêt, aucun montant | documentation |
| ~~*`0.1.8`* : enfant né après S dont le décès précède la naissance (saisie incohérente : décès le 2024-07-11, naissance le 2024-08-01) : compté, statut `exact`, sans signalement ; arrêtait le poste avant #435~~ *Levée en `0.1.9`* : le poste s'arrête (§ 4). Reste une limite sous un capital **forfaitaire**, où la famille n'est pas lue pour C₀ : l'enfant est à charge jusqu'à la veille de son décès enregistré, sans signalement (DE14, ce seul enfant : seconds décès non connus 7,79). Un enfant `handicape` ou `a_naitre` reste compté, sans signalement. | prudent | documentation |
| *`0.1.8`* : même enfant saisi sous deux `id_membre`, une ligne `a_naitre` et une ligne née après S : compté deux fois (DO1 : 93 542,40 au lieu de 85 747,20) ; la base ne le distingue pas de jumeaux | prudent | documentation |
| *`0.1.10`* : dossier `double_effet` d'un sinistre `iad` (admis par le dictionnaire, D10a) : l'IAD est lue comme le premier décès dans les trois postes, alors que l'assuré est vivant ; ni `probabilite_reconnaissance_iad` (sans effet à la valeur 1 des comptes sociaux, Q6 du recensement décès-rentes), ni signalement. SN1 passé en `iad` : DE1 garde 5 038,00 et 410,79. Une `iad` sans dossier n'est pas comptée dans `dossiers_potentiels` (D14 et instruction pendante : nature `deces` seule). La base ne dit pas si la clause assimile l'IAD au décès (#443, hors de B6) | exact si la clause assimile l'IAD reconnue au décès ; sinon prudent, sauf fin de garantie comptée depuis l'IAD (`duree_garantie_mois`) ; décompte : non prudent si la clause l'assimile | documentation |
| Aucun constat de biais (base écrite à la main) | — | M1407 |

*Annotation du 25/12/2026 (`0.1.3`)* : « enfant né après S et enregistré né », annoncé comme limite au handoff du 24/12/2026, **n'en est pas une** : cas corrigé dans B6 (Q-297 (a), **M1422** ; #435 ; § 4). ~~Jusqu'à cette correction, il arrête le poste.~~ *Soldé en `0.1.7`* : correction codée et visée (**M1432**).

## 11. Critères d'acceptation et documentation

### 11.1 Critères
- **#325** : § 1. **#423** : § 2.3. **#429** : § 3.8.
- **#430, rang 4a** (sans ligne de catalogue) : H1 à H4 et valeurs DE1, DE2 du § 8.3 par appel direct ; `valeur_actuelle_probable()` seule fonction de valeur ; corps de `vap_rente()` inchangé ; extraction de la fin de charge, rentes `identical()` ; aucun nom de garantie dans la méthode.
- **#430, rang 4b** :
  1. catalogue et plan du § 6 ; chaque refus du § 6.3 testé ;
  2. écarts d'âge différents admis pour cette garantie, toujours refusés entre les autres ;
  3. les deux parts font la valeur depuis D (H4) ;
  4. dossier échu : poste DE1 à 0, poste DE2 conservé, même montant sous D07c `regle` et `signalement` ;
  5. indicateurs du § 7.3 ; périmètre `deces` + `double_effet` : lien exigé, total `deces` `identical()` ;
  6. 24 couples `identical()` ; E1 et E2 déclarés `a_produire`.
- **#431** :
  1. valeurs DE3 du § 8.3 ; versement par enfant avec deux enfants à charge en T2 ; dépôt à la Caisse des dépôts (clos) ;
  2. aucun dossier commun à DE3 et aux deux autres postes ;
  3. P1, P2 et tardifs `identical()` (avant #435) ;
  4. `regulatory` contrôle § 5.6, § 7.3 et § 8 ; **visa du mainteneur** sur les totaux de E1 et E2 ; *`0.1.6`* : **donné** (**M1429**).
  5. *`0.1.3`* : dates discordantes (**M1421**) : S et date postérieure, capital dû ; toutes à S, simultané ; S et date inconnue, non déterminé ; ~~T2 retenue confirmée (§ 3.5)~~ *`0.1.4`* : T2 = la plus ancienne date postérieure à S, `survenance_ecartee` au suivi et au détail de l'indicateur, T2 > f à 0 ; cas inchangés du § 3.4 (**M1425**).
- **#435** (*`0.1.3`*, **M1422** ; commit à part) : enfant né après S compté comme à naître, en capital décès et en double effet ; valeurs du § 8.3 inchangées ; 24 couples comparés ; tableau avant / après sur un total `deces` arrêté puis calculé ; **visa du mainteneur** ; *`0.1.4`* : quatre cas en dur du § 4 ; 24 couples, E1 et E2 mesurés identiques par `actuary-approfondi` (*rapporté*) ; *`0.1.7`* : visa **donné** (**M1432**) ; *`0.1.8`* : codée en `8f6cdbc`, visa complété pour les tardifs, composante `cout_moyen` (**M1433**) ; *`0.1.9`* : décès antérieur à la naissance, arrêt rétabli (`fd89948`), **visé** (**M1434**).
- **Références** : une régénération, sur la CI seule, après le rang 5 ; couples nouveaux seuls. Entre 4b et 5, le total est incomplet : aucune référence n'est produite.

### 11.2 Surface d'impact documentaire (`docwriter`, un passage)

| Section de `doc_outil_prov_vie.tex` | Objet |
|---|---|
| Vue à l'arrêté et états des dossiers | automate, suivi du conjoint |
| Catalogue des configurations de garanties | garantie, postes, flux, usage, lien ; décomptes |
| Capital décès : sinistres déclarés non réglés… | version et survenance en arguments, branche ouverte |
| Rentes en service ; Rentes à constituer | naissance imputée, fin de charge partagée |
| Maintien de la garantie décès… | règle IAD partagée ; règle de 142-3 désormais instruite (0r) |
| Provision mathématique de la temporaire décès | règle IAD, lectures, `iad_en_cours` |
| **Section nouvelle** : double effet | § 3 à § 8, § 10 |
| Plan de calcul ; Table des étapes ; Batteries ; Références de non-régression | chemins, décomptes, E1 et E2 |

`CONTEXT.md` (`architect`) : engagement en cours, second décès non connu, capital dû, date de dernière information ; corrections proposées par 0r.

**ADR à annoter** (`architect`, rang 0 ; aucun ADR nouveau) : 0005 (point 2) ; 0007 (entrées du § 6.2) ; 0010 (points 14, 16 et 17) ; 0014 (points 13 et 31) ; 0011 en fin de branche.

## 12. Mesures et scripts

Dossier hors dépôt : `/tmp/claude-0/s/084129976018/scratchpad/b6-0b/` (`scripts/`, `sorties/`). Commande : `LC_ALL=C.UTF-8 Rscript scripts/<nom>` depuis ce dossier ; `V1_RUN=1` pour `v1.R`, `V2_RUN=1` pour `v2.R`, qui lit la sortie de `v1.R`.

| Script | Objet | SHA-256 |
|---|---|---|
| `env.R` | environnement | `3bd81386e87f8a556bdb11f3dd80361fce7f4bc02b9a4bea50d57001960c83c7` |
| `base.R` | base construite | `1100c0a865f6e0e8cbdfe8b8db8f044db6a6356f6f64f7f039f6bf3d8668454a` |
| `p0_base.R` | acceptation de la base | `9d25504e5273663799bb790f0f4357bf568f5612a7edafd9902cdb88e8c90c70` |
| `v1.R` | voie 1, valeurs en dur, sensibilités | `7b7b70adb6f416274426cfda8d34df337bb00684c0922b370731b378509e74c3` |
| `v2.R` | voie 2, comparaison | `884f2a62eff24836280c82a9c52cf05c9b59805bde9db2c54282c5088bab5900` |
| `h.R` | cas H1 à H4 | `4525dd5e58fd83c8bc357e803bbb8f3591aad167f9f57b839c03f1a83bc36dfe` |
| `lc.R` | `lifecontingencies` | `97850805ddfe052d0af2289c78f793a67df33566f5329f943b3647078652fef5` |
| `m325.R` | naissance imputée | `391b95aa7897556c12c1e25d79c69efbadee61f8c9fb98b8ae798511935e34c4` |
| `m423.R` | cas IAD sur C1 | `d58231da3bb176240f087994a743f85ddc410d0ef4a590fe3a1cee99105c11c1` |
| `couples.R`, `cmp.R` | dix couples, lectures de P3 étendues | `35cb519a75195a9d540e72c668e02e7d5f94e349d7ce2419e6929785a225e372`, `396852b5dcf8d6a936b8fc332cf2c465ef06a42aa5d9c9266e743af7d3177ed9` |
| `m_pot.R` | dossiers potentiels, empreinte, année manquante | `70b64f11a0bfbc03dc7846d9ff137b9e84c8eb7252b26648a9e4c42fb7d3c9d5` |
| `q291.R` | effets de Q-290 et Q-291 | `29b02b1d17d8b78e7c9a21177d448e54f59821de0d444c5e0f11727b524f8ff8` |

Archive `lifecontingencies_1.6.0.tar.gz` : `25feac23c23abf56f4b586571945f0675340013edff6f6b3276ca93f7597db08`.

**Références** : Dickson, Hardy et Waters, *Actuarial Mathematics for Life Contingent Risks*, 3e éd., 2020, chap. 8 (cadre multi-états ; table des matières vérifiée au recensement, chapitre non relu). Surmortalité du veuvage et tables : recensement, § 7 et § 11.

## Historique

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 24/12/2026 | première version, proposée au visa 0d-2 |
| `0.1.0` | 24/12/2026 | visée (0d-2), M1415 à M1417 : statut, mentions *décidé* (§ 0.2, § 3.5, § 4) et historique seuls modifiés (`architect`) ; aucun changement de fond |
| `0.1.1` | 24/12/2026 | annotations du rang 2 (#423), consignées par `architect` : § 2.1 (dossier d'une garantie invisible à A), § 2.2 (arguments facultatifs `sinistres` et `dossiers`), § 2.3 (totaux mesurés, visés, M1418), § 10 (limite des refus de portée table ou colonne) ; aucune règle visée ni valeur attendue changée |
| `0.1.2` | 24/12/2026 | annotations de fin du rang 2 (#423), consignées par `architect` : § 2.1 (arrêt visé ; identifiant publié par P3, *ouvert*), § 2.3 (version invisible, M1420) ; aucune règle visée ni valeur attendue changée |
| `0.1.3` | 25/12/2026 | annotations des rangs 2 à 4b et de deux décisions, consignées par `architect` : § 3.4, § 3.5 (dates discordantes, **M1421**), § 4 et § 10 (enfant né après S, **M1422**, #435) ; avis d'`actuary-approfondi` codés : § 2.1, § 3.4, § 3.5, § 3.7, § 5.2 à § 5.5, § 6.3, § 7.2, § 7.3, § 10 ; § 11.1 (critères de M1421 et de #435) ; non visés : q' = 1 si q = 1, `sans_enfant_a_charge`, `dossier_non_ouvert_indetermine` ; aucune valeur attendue du § 8.3 changée |
| `0.1.4` | 25/12/2026 | deux décisions du mainteneur et avis d'`actuary-approfondi`, consignés par `architect` : § 3.4, § 3.5 et § 7.3 (T2 aux dates discordantes, `survenance_ecartee`, **M1425**), § 4 (règles et cas en dur de #435), § 10 (majoration du conjoint mort le jour S, **M1426** ; enfant non né viable), § 11.1 ; aucune valeur attendue du § 8.3 changée |
| `0.1.5` | 25/12/2026 | avis d'`actuary-approfondi` et décision du mainteneur, consignés par `architect` : § 5.4 (statut de DE1 quand la part postérieure est nulle ; part sans pas), § 10 (versions toutes exclues, #439, **M1428**) ; aucune règle visée ni valeur attendue changée |
| `0.1.6` | 25/12/2026 | décisions du mainteneur et avis d'`actuary-approfondi`, consignés par `architect` : visas des totaux de E1 et E2 (**M1429** ; § 8.3, § 11.1) et des trois règles jusque-là non visées (**M1430** ; § 5.3, § 7.3) ; règles des capitaux dus précisées, codées en `54fc3d2` : § 3.3, § 3.5, § 6.1, § 6.2, § 7.2, § 7.3 ; § 10 (quatre limites, dont #440, **M1431**) ; aucune valeur attendue du § 8.3 changée |
| `0.1.7` | 25/12/2026 | visa de #435 et avis d'`actuary-approfondi`, consignés par `architect` : § 4, § 10 et § 11.1 (#435 codée et visée, **M1432**), § 3.3 (capital non fixé, sans âge limite), § 3.5 (date supposée ; montant fixé et fin de la garantie), § 7.2 (échéancier du dossier clos), § 10 (trois limites) ; aucune valeur attendue du § 8.3 changée |
| `0.1.8` | 25/12/2026 | décision du mainteneur et constats d'`audit`, consignés par `architect` : § 11.1 (#435 codée en `8f6cdbc`, complément de visa pour les tardifs, **M1433**), § 10 (trois limites) ; aucune règle ni valeur attendue du § 8.3 changée |
| `0.1.9` | 25/12/2026 | décision du mainteneur et avis d'`actuary`, consignés par `architect` : § 4, § 10 et § 11.1 (#435, décès antérieur à la naissance, `fd89948`, **M1434**), § 5.1 (limites d'âge au-delà de 200 ans), § 5.3 (délai de règlement, ordre de grandeur non mesuré), § 7.1 (`horizon_non_borne`, événements lus, portée des arrêts ; `9f8a88d`) ; aucune valeur attendue du § 8.3 changée |
| `0.1.10` | 25/12/2026 | § 10 : limite du dossier `double_effet` d'un sinistre `iad` (avis d'`actuary` sur la revue finale d'`audit` ; **M1437**, #443) ; visa de `9f8a88d` (**M1436**) ; aucune règle ni valeur attendue changée |
