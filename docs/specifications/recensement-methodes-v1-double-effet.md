# Recensement des méthodes — double effet (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 24 décembre 2026 (étape 0b de la branche B6 `claude/double-effet`, PR #427 ; plan 0a, P3 ; M1405 à M1407). Lu sur `627df94`.*
>
> *Statut : ~~**proposé, non visé**~~ **visé le 24/12/2026** (0d-1, tel quel : **M1409**, Q-285 ; Q-286 à Q-289 **décidées**, option (a) de chacune : **M1410 à M1413**). Résultats modifiés : aucun (aucun code).*

## 0. Objet, périmètre, lecture

### 0.1 Objet

E2.16 demande l'inventaire des méthodes avant l'implémentation d'un poste. Ce document complète `recensement-methodes-v1-deces-rentes.md` (ci-après « recensement décès-rentes »), dont il suit la forme. Il couvre **tous** les postes du double effet d'E2.14, y compris ceux des branches B6b, B6c, B7 et B3c. La spécification de B6 (formules détaillées, lettre du plan, cas en dur) vient après le visa.

### 0.2 Source et confidentialité

- Les méthodes M1 à M9 sont celles du guide du double effet de `docu_actu` (`a88e5a3`), chapitre « Méthodes recommandées ». Ce dépôt est **privé** : le guide est cité par nom de méthode et par chapitre. Aucun passage, aucune valeur ni aucun script n'en est repris.
- Les formules sont écrites ici dans les notations du projet, à partir du modèle multi-états usuel (§ 11).
- Les chiffres du § 8 viennent de calculs propres, sur des paramètres choisis pour ce document.

### 0.3 Lecture

- **Statut d'une méthode** : *retenue* (option du plan), *alternative* (option du plan), *témoin* (mesure seulement), *écartée*, *reportée* (retenue, codée dans une autre branche).
- **Statut d'un résultat** (E2.25) : exact, asymptotique, approximation, constat de simulation, jugement d'expert.
- **Preuve** de chaque conclusion : **[V]** vérifiée (source lue, ou mesure exécutée) ; **[H]** hypothèse ou interprétation ; **[NV]** non vérifiée.
- **« 0r »** : lecture de `regulatory` du 24 décembre 2026 (`docs/recherche/2026-12-24-lectures-regulatory-b6-0r.md`).
- Comptes sociaux seuls : `solvabilite_2` est refusé jusqu'à B7.

### 0.4 Postes

| N° | Poste | Situation du dossier | Branche |
|---|---|---|---|
| DE1 | Engagements en cours | dossier ouvert, conjoint vivant à l'arrêté | **B6** (#430) |
| DE2 | Seconds décès survenus et non connus | dossier ouvert, décès possible du conjoint depuis la dernière information | **B6** (#430) |
| DE3 | Capitaux dus, non réclamés compris | second décès connu, capital non réglé | **B6** (#431) |
| DE4 | Dossiers potentiels | premier décès déclaré, aucun dossier double effet : instruction pendante ou absente (D13), dossier non ouvert (D14) | **B6b** |
| DE5 | Premiers décès tardifs | premier décès survenu, non déclaré | **B6b** |
| DE6 | Double effet ouvert par un décès en maintien | assuré en arrêt, vivant | **B6c** |
| DE7 | Limites du contrat, portabilité | assuré vivant ; meilleure estimation seule | **B7** |
| DE8 | Événement catastrophe | victime recensée, sinistre non déclaré | **B3c** (3) |

## 1. Synthèse : une ligne par méthode

| Guide | Nom `provie` proposé | Objet | Statut | Branche | Ligne qui la code |
|---|---|---|---|---|---|
| **M1** | `temporaire_deces_conjoint` | DE1 : valeur actuelle probable du capital payable au décès du conjoint avant le terme | **retenue** | **B6** | #430 |
| **M2**, données manquantes | pas de méthode au catalogue : hypothèses du plan (D03a, D03b, D03c, D03h) | complète un dossier **ouvert** | **retenue** | **B6** | #325 (naissance du conjoint), #430 |
| **M2**, dossiers potentiels | champ `famille_inconnue` : `ouverture_ponderee` ; champ `famille_connue` : `temporaire_deces_conjoint` | DE4 | **reportée** | **B6b** | issue à créer |
| **M3** | nombre : `deces_tardifs_taux_ouverture` ; coût : `vap_moyenne_ouverture` (codes existants) | DE5 | **reportée** | **B6b** | issue à créer |
| **M4** | nombre : `bornhuetter_ferguson_nombres` et la méthode composée du recensement décès-rentes, § 8.5 | DE5, survenances récentes ou faible volume | **reportée**, alternative | estimateur en **B3c** (1) ; ligne de catalogue du double effet dans la **dernière fusionnée** de B3c et B6b | B3c ; B6b |
| **M5** | `deces_conjoint_non_connus` | DE2 | **retenue** | **B6** | #430 |
| **M6** | `ouverture_deces_maintien` (à fixer en B6c) | DE6 | **reportée** | **B6c** | issue à créer |
| **M7**, limites du contrat | poste `limites_contrat` ; variantes `ouverture_globale`, `ouverture_par_case`, `approche_par_tete` | DE7 | **reportée** | **B7** | B7 |
| **M7**, probabilité par case | probabilité d'ouverture par sexe et tranche d'âge | hypothèse lue par DE4, DE6 et DE7 | **reportée** | **B6b**, premier lecteur | issue à créer |
| **M7**, approche par tête (M120) | `approche_par_tete` | DE4 ; rentes à constituer ; DE7 | **reportée**, alternative | **B6c**, réemployée en B7 | issue à créer |
| **M8**, dossier ouvert | `capital_dossier` ; alternative `capital_dossier_reglement` (codes existants) | DE3 | **retenue** | **B6** | #431 |
| **M8**, famille non instruite | capital × probabilité qu'un enfant soit à charge (1 en comptes sociaux) | second décès présumé, sans dossier | **reportée** ; signalement en B6 | **B6b** | issue à créer |
| **M9** | `victimes_recensees` (code recensé en Q12) | DE8 | **reportée** | **B3c** (3), après B6b pour cette part | B3c |

**La correspondance proposée au plan (P3) est confirmée, avec trois corrections** **[V]** (lecture du guide et du catalogue) :
1. **M8 se scinde.** Sa part « famille non instruite » vise un décès sans dossier double effet. L'unité de B6 est le dossier : cette part va en **B6b**, avec D13 et D14.
2. **M7 se scinde en trois.** La probabilité d'ouverture par case n'est pas propre aux limites du contrat : son premier lecteur est DE4, en **B6b**.
3. **M4 demande deux gestes.** L'estimateur se code une fois, en B3c. Le double effet ne reçoit qu'une ligne de catalogue. **B6b ne dépend donc pas de B3c.**

## 2. DE1 et DE2 — Dossier ouvert, second décès non connu (M1, M5)

**Rattachement.** DE1 : provision mathématique vie (R343-3, 1° ; M84 ; 0r, R-3) **[H]**, interprétation confirmée par 0r. DE2 : PSAP vie ~~recommandée, à décider~~ (Q-286, *décidé* le 24/12/2026, **M1410**).

**Modèle de référence** : modèle multi-états à trois états (en cours ; capital dû ; éteint). Seul le décès du conjoint est aléatoire ; les autres fins sont des dates (Dickson, Hardy et Waters 2020, chap. 8).

**Notations.** D : date de dernière information (conjoint vivant, enfant à charge). A : arrêté. T : terme. S(t) : probabilité que le conjoint, vivant en D, le soit en t. K(t) : capital d'un second décès en t. F(t, A) : revalorisation du décès à l'arrêté. v(A, t) : actualisation. g : chargement du rattachement.

- DE2 = Σ sur les pas de ]D ; min(A, T)] de K(t)·F(t, A)·[S(début) − S(fin)]·(1 + g_psap)
- DE1 = Σ sur les pas de ]A ; T] de K(t)·v(A, t)·[S(début) − S(fin)]·(1 + g_tarif) ; nul si T ≤ A

| Méthode | Statut | Conditions d'emploi | Montant ; incertitude |
|---|---|---|---|
| `temporaire_deces_conjoint` (M1) | **retenue** | Dossier ouvert ; dates de fin connues ou sous hypothèse ; table et taux déclarés. | **Exact** sous les hypothèses ; **jugement d'expert** dès qu'une hypothèse par défaut entre. Aléa de processus calculable exactement, non restitué (#404). Erreur de modèle (table, veuvage) par sensibilités. |
| `deces_conjoint_non_connus` (M5) | **retenue** | Tout dossier ouvert avec D < A, **même échu** (T ≤ A). Le conjoint était connu vivant en D. | Idem. Nombre **attendu**, jamais corrigé par un nombre découvert plus tard. |
| Valeur depuis A, conjoint supposé vivant | **écartée** | — | Ignore DE2. Sur l'exemple du § 8 : −17,6 %. |
| Délai de connaissance du second décès | **écartée** en v1, à rouvrir en B7 | Demanderait une loi du délai, qu'aucune donnée ne fixe. | Voir la propriété (2). |
| Capital entier pour tout dossier ouvert | **écartée** | — | Suppose le second décès certain. |
| Provision forfaitaire | **écartée** | — | Ne suit ni l'âge ni la durée restante. |
| Table d'expérience des conjoints construite par l'outil | **écartée** | — | Les tables sont des entrées (ADR 0009). |
| Copules entre conjoints (Frees, Carriere et Valdez 1996) | **écartée** | — | Le premier décès est connu : reste la mortalité du survivant, traitée par la table et par sensibilité. |
| Mortalité selon l'ancienneté du veuvage (Spreeuw et Owadally 2013) | **écartée** en v1 | Table à deux axes, absente (même manque que #283). | Remplacée par une sensibilité (§ 7, point 2). |
| Loi de remariage (`non_remariage`) | **reportée** (#283) | Aucune table. L'absence se déclare. | Ignorer le remariage majore la provision (flux positifs) : exact. |
| `vap_monte_carlo` | **témoin**, hors CI | Graine et nombre de réplications. | Constat de simulation. Aucun témoin au catalogue (précédent de B4). |

**Quatre propriétés à porter dans la spécification**
1. **Aucun double compte** **[V]** (algèbre, et mesure du § 8) : mourir avant A et vivre en A s'excluent et couvrent tous les cas. DE1 + DE2 est la valeur du dossier vue de D.
2. **DE1 + DE2 est un majorant** **[V]** (algèbre). Un décès ancien aurait souvent été appris. Soit π la probabilité qu'un décès survenu reste inconnu. La valeur est une moyenne pondérée de K et de la valeur en A ; elle croît avec π tant que le capital d'un décès survenu dépasse la valeur en A. La méthode prend π = 1 : point prudent.
3. **Versement par enfant** **[V]** (algèbre). Sous `par_enfant`, K(t) dépend du nombre d'enfants encore à charge en t. La valeur est la somme d'une temporaire **par enfant**, chacune à son terme. Multiplier par le nombre d'enfants la temporaire du plus jeune surestime : +51 % sur l'exemple du § 8.
4. **Enfant handicapé sans limite d'âge** **[V]** (dictionnaire, `prolongation_handicap`). Sans autre borne, l'engagement dure toute la vie du conjoint et vaut une grande part du capital. Le décès de l'enfant, ignoré ailleurs, n'est alors plus négligeable : limite à restituer.

## 3. DE3 — Capitaux dus (M8)

**Rattachement** : PSAP vie ~~recommandée, à décider~~ (Q-286, *décidé* le 24/12/2026, **M1410**).

| Méthode | Statut | Ce qu'elle calcule | Montant ; incertitude |
|---|---|---|---|
| `capital_dossier` | **retenue** | Capital fixé, sinon reconstitué ; moins les paiements ; plus la revalorisation acquise **depuis le second décès** (Q-287, *décidé* le 24/12/2026, **M1411** ; par interprétation pour les institutions de prévoyance et les mutuelles). | **Exact** si le capital est fixé, sous le taux déclaré ; **jugement d'expert** s'il est reconstitué. Sensibilités. |
| `capital_dossier_reglement` | **alternative** (point prudent) | Même calcul, revalorisation prolongée jusqu'au règlement attendu. | **Jugement d'expert**. |
| Capital × probabilité d'un enfant à charge | **écartée** en comptes sociaux | — | Le capital, s'il est dû, l'est en entier. |

- **Une méthode, une implémentation** : ce sont les codes du capital décès. La branche réservée à `deces` (`R/engagement.R:2288`) s'ouvre par configuration **[V]**.
- **Date de départ** : `.dossiers_capital` part de `date_entree_etat`, la survenance pour `deces`. Pour le double effet, c'est le second décès **[V]** (0r, R-3, § 4).
- **Critère de #431 à relire** : « un dossier est dans un poste et un seul » ne peut viser DE1 et DE2, qui se partagent un même dossier. Lire : **ou bien DE1 et DE2, ou bien DE3**. Le total compte ce dossier une fois (M1020).

## 4. DE4 et DE5 — Dossiers potentiels et premiers décès tardifs (B6b)

| Poste | Composante | Méthode | Statut | Conditions d'emploi | Montant ; incertitude |
|---|---|---|---|---|---|
| DE4 | famille connue, dossier non ouvert (D14 sous `H`) | `temporaire_deces_conjoint` et `deces_conjoint_non_connus`, depuis la date d'instruction | retenue | Famille valable à l'instruction. | Exact sous les hypothèses. |
| DE4 | famille inconnue (instruction pendante, ou D13) | `ouverture_ponderee` : probabilité d'ouverture × valeur du dossier complété, **depuis le premier décès** | retenue | Après une tentative d'instruction, jamais à sa place. | Jugement d'expert. Erreur d'estimation binomiale si la probabilité est mesurée. |
| DE5 | nombre | `deces_tardifs_taux_ouverture` | retenue | Cadence stable ; catastrophes retirées. | Approximation (Mack sur le nombre) ; jugement d'expert par le taux. |
| DE5 | nombre | `bornhuetter_ferguson_nombres`, méthode composée (M4) | alternative | Survenances récentes, faible volume ; effectifs fiables. | Jugement d'expert (a priori). |
| DE5 | coût | `vap_moyenne_ouverture` | retenue | Dossiers récents comparables. | Exact (moyenne) ; erreur d'estimation. |
| DE5 | coût | `vap_sinistre_type` | alternative | Faible volume. | Jugement d'expert. |
| DE5 | triangle des dossiers double effet | témoin | — | Mêle les délais de déclaration et d'instruction ; compte deux fois DE4. |
| DE5 | bootstrap, Merz-Wüthrich, modèles linéaires généralisés | écartées | — | Motifs du recensement décès-rentes, § 3.4. |

- **Taux d'ouverture** : ici une **probabilité**, dans [0 ; 1], car un décès ouvre au plus un dossier. Ce n'est pas le nombre moyen de rentes du lien `ouverture_rente`, qui peut dépasser 1. Le nom de lien `double_effet` est déjà réservé (`.LIENS`, `R/garanties.R`) **[V]**.
- **Mesure** : sur les décès **instruits** de survenances développées, que le dossier ait été ouvert ou non. Compter les dossiers ouverts reproduirait les oublis. Sa restitution face au taux déclaré rejoint #333.
- **Par case** : la probabilité dépend de l'âge au décès, donc un taux global suppose la même structure d'âge **[H]** (raisonnement de structure, à mesurer).
- **Le coût comprend DE2 depuis le premier décès**, sinon un second décès antérieur à l'arrêté est omis.
- **Décès simultanés parmi les tardifs** : le coût moyen à l'ouverture ne les contient pas. Composante ou limite : à trancher en B6b.
- **#420** : un décès sans dossier `deces` manque au triangle ; limite héritée jusqu'à B5lr.

## 5. DE6 à DE8, et approche par tête

**DE6 (M6, B6c).** Somme, sur les pas futurs du maintien, de la probabilité de mourir en arrêt (celle de B5c, sans seconde écriture) × probabilité d'ouverture × valeur à l'ouverture, actualisée.
- Une seule méthode pour les rentes et le double effet (P5).
- La clause `maintien_double_effet` existe au dictionnaire ; **aucune colonne équivalente n'existe pour les rentes** **[V]** : hypothèse à déclarer en B6c.
- Rattachement : celui du maintien (M82). Statut : jugement d'expert.

**DE7 (M7, B7).** Sinistres futurs × probabilité d'ouverture × valeur à l'ouverture, dans les limites du contrat. Trois variantes : globale, par case, par tête. La portabilité s'y ajoute (M1188). Aucune provision propre en comptes sociaux.

**DE8 (M9, B3c).** Victimes `decedee` sans `id_sinistre`, valorisées comme DE4 (famille inconnue) ou DE3 (conjoint mort dans l'événement). Un sinistre de catastrophe **déjà déclaré**, dossier ouvert, est valorisé dès B6.

**Approche par tête (M120), en B6c**
- **Objet** : lire la probabilité d'ouverture d'un assuré sur l'information de famille connue de son vivant, au lieu d'un taux par case.
- **Statut** : **alternative**, pour trois emplois : DE4, rentes à constituer sans famille connue (recensement décès-rentes, § 3.6), DE7.
- **Données** : `assures.situation_familiale` et sa date ; `affiliations.designation` ; `designations` (T19) ; `ayants_droit_sante` (T20), aux conditions de P18. Toute méthode qui les lit fonctionne sans elles.
- **Méthode** : classes d'information ; dans chaque classe, proportion d'ouvertures parmi les décès instruits de survenances développées.
- **Conditions** : information récente ; classes assez peuplées, sinon repli sur la case ; validation sur des survenances plus récentes que le calibrage.
- **Incertitude** : erreur d'estimation binomiale par classe ; jugement d'expert sur le découpage et le repli.
- **Référence** : aucune publication actuarielle retrouvée ; c'est une proportion par strate **[NV]**.
- **Dépend de B6b**, qui fournit la case de repli.

## 6. Données (dictionnaire `1.6`), défauts, limites

### 6.1 Colonnes lues, par méthode

| Méthode | Tables et colonnes |
|---|---|
| M1, M5 | `dossiers` ; `sinistres` (`date_survenance`, `date_instruction`) ; `evenements` (`mise_a_jour`, `second_deces`, `fixation_capital`, clôture, réouverture ; `date_effet`, `source_information`, `justificatif`) ; `famille` (`lien`, `sexe`, `date_naissance`, `situation`, `date_deces`, `id_assure_membre`) ; `garanties_souscrites` (`versement_double_effet`, `non_remariage`, `prolongation_handicap`, `taux_technique_tarif`) ; `parametres` `double_effet` (`taux_capital`, `age_limite`, `age_limite_etudes`, `duree_garantie_mois`, `age_limite_conjoint`, `taux_revalorisation`) et `deces` (capital) ; `affiliations.salaire_reference` |
| M2, dossier ouvert | `assures` (`date_naissance`, `sexe`) ; `famille` |
| M8 | celles de M1, plus `prestations` (`capital`), `beneficiaires`, `extraction.type_organisme` |
| M2, dossiers potentiels | celles de M1, plus `garanties_souscrites.conjoint_vise`, `assures` (situation déclarée et sa date) |
| M3 | `sinistres` (triangle : `date_declaration`, `date_saisie`, `gestionnaire`), `affiliations`, puis celles de M1 pour la fenêtre |
| M4 | celles de M3, plus l'effectif couvert (`affiliations`, `assures`) |
| M6 | celles du maintien (B5c), plus `maintien_double_effet` |
| M7 | `contrats`, `affiliations`, `assures` ; par tête : T19 et T20 |
| M9 | `catastrophes`, `victimes` |

**Le dictionnaire `1.6` suffit à B6** **[V]** (lecture des § 3 à § 5 et § 8). Trois faits contractuels n'y ont pas de colonne : clause sur le décès simultané, clause sur la résiliation, certification d'une table. Ce sont des limites (§ 6.3). L'arrêt P8 (5) n'est pas atteint.

### 6.2 Défauts concernés

| Défaut | Effet sur le double effet | Branche |
|---|---|---|
| D03a, naissance manquante | conjoint : probabilité de décès ; enfant : terme. **Le sens prudent s'inverse pour le conjoint** (§ 6.4). | B6 |
| D03b, sexe du conjoint | table lue, si elle est déclarée par sexe | B6 |
| D03c, D09 | capital reconstitué ; capital fixé ou réglé incohérent | B6 |
| D03h, taux du tarif | 0 % à défaut (M86) | B6 |
| D05, D06, D12 | état du dossier : clôture sans motif ou sans justificatif, suite impossible | B6 (#429) |
| D07a | décès du conjoint connu par un autre dossier | B6 |
| **D07c** | fin de charge passée. L'extinction annule DE1, **mais ne doit pas annuler DE2** : un second décès a pu survenir entre D et T sans être connu. Traitement à écrire en spécification. | B6 |
| D10c, D10f | dossier `deces` absent ; décès du conjoint saisi sur un seul dossier | B6 |
| D02a, D01b, D11 | date de `mise_a_jour` hors bornes ; doublon ; hors couverture | B6 |
| D13, D14, D03d | dossiers potentiels | B6b (comptés en B6, § 6.3) |
| D02b, D03g | tardifs | B6b |
| D10h | victimes | B3c |

### 6.3 Limites à restituer

**Tant que B6b manque**, chaque résultat du double effet dit que son total est **incomplet, dans un sens non prudent** :

| Limite | Sens | Restitution proposée |
|---|---|---|
| Dossiers potentiels (D13, D14, instruction pendante) | non prudent | nombre de décès couverts sans dossier double effet, par cause |
| Premiers décès tardifs | non prudent | mention fixe ; nombre non estimé en B6 |
| Double effet en maintien (jusqu'à B6c) | non prudent | mention fixe |
| Victimes non déclarées (jusqu'à B3c) | non prudent | mention fixe |

**Limites durables** :

| Limite | Sens |
|---|---|
| Clause « décès simultané » absente de la base | un `second_deces` saisi vaut droit reconnu ; sans lui, signalement |
| Clause sur la résiliation absente | prudent ~~si le dossier reste provisionné~~ : le dossier reste toujours provisionné, montant concerné restitué à part (Q-288, *décidé* le 24/12/2026, **M1412**) |
| Remariage ignoré (#283) ; décès des enfants ignoré | prudent |
| Surmortalité du veuvage non modélisée | non prudent, sauf coefficient ou table prudente |
| Aucun constat de biais en B6 : base construite à la main (M1407) | seuls des recoupements exacts sont possibles |

### 6.4 Constat : l'écart d'âge prudent n'a pas le même sens partout

- La valeur du double effet **croît** avec l'âge du conjoint ; celle d'une rente de conjoint **décroît** **[V]** (mesure, § 8). Le point prudent est donc un conjoint **plus âgé** pour l'un, **plus jeune** pour l'autre.
- Or le plan refuse deux valeurs différentes d'`ecart_age_conjoint` (`plan_invalide`, QB4b-5 ; `.v_loi_age_enfant_postes()`, `R/plan.R`) **[V]**. Étendue au double effet, cette règle rendrait l'une des deux provisions non prudente, contre E2.20.
- Pour l'âge du plus jeune enfant, les deux garanties vont dans le même sens (enfant plus jeune, durée plus longue) : `loi_age_enfant` reste commune.
- ~~**À décider** : Q-289.~~ ***Décidé*** le 24/12/2026 (Q-289 (a), **M1413**) : écart d'âge propre au double effet ; `loi_age_enfant` reste commune. #325 n'est pas touchée : la fonction commune reçoit l'écart en argument.

## 7. Position sur les cinq points renvoyés par `regulatory`

**1. Table homologuée la plus prudente pour un capital en cas de décès : TH 00-02.**
- Résultat **exact** : si les probabilités de décès d'une table sont partout au moins égales à celles d'une autre, et si le capital revalorisé puis actualisé ne croît pas avec le temps (revalorisation au plus égale au taux), la valeur est au moins égale.
- **[V] sur source secondaire** (§ 8) : TH dépasse TF à tous les âges, sauf 108 et 109 ans.
- **Réserve** : si la revalorisation contractuelle dépasse le taux technique, cas possible avec un taux de 0 % (D03h), l'ordre peut s'inverser à très long terme. Cela vise l'enfant handicapé sans limite d'âge. Aucune inversion sur la grille mesurée pour un conjoint d'au plus 60 ans et un terme d'au plus 75 ans.
- **Conjoint** : table par sexe, ou TH 00-02 pour tous. Le choix pèse lourd (rapport de 2,05 à 3,07 pour une conjointe) : **spécification, visa 0d-2**.
- **À confirmer sur le fac-similé du JO** avant toute transcription **[NV]**.

**2. Surmortalité.**
- *Assurés en arrêt* : des coefficients de 1 et 1 ne sont pas neutres. Ils supposent que ces assurés meurent comme la population de la table. Une cohorte française d'actifs va contre : le risque de décès y est plus élevé d'environ 60 % après au moins un arrêt de plus de sept jours en trois ans (Ferrie et al. 2009, résumé). Le **sens** est établi ; l'ampleur ne se transpose pas à des arrêts longs ni à des invalides.
- *Suffisance (141-1)* : elle **n'est pas établie** par une table sans correction, et rien ne permet à l'outil de fixer un coefficient. Elle se justifie par une table certifiée, ou par une comparaison réalisé / attendu des décès en arrêt. Aucun montant codé ne change (#425).
- *Conjoint survivant* : la surmortalité existe et s'atténue avec le temps (Moon et al. 2011 : risque relatif de 1,41 dans les six premiers mois, 1,14 ensuite ; Spreeuw et Owadally 2013). Position : hypothèse déclarée, avec sensibilité. Un coefficient de 1,5 relève la valeur de 38 % à 48 % sur les trois exemples du § 8. Forme du paramètre : **spécification, visa 0d-2**.

**3. Seconds décès survenus et non connus.** Position : § 2, DE2. Revalorisation depuis la date du décès, sans actualisation ; part en cours multipliée par la probabilité d'être vivant à l'arrêté ; aucun double compte (exact). Un dossier échu garde DE2. Le pas et la date du décès dans le pas relèvent de la **spécification**.

**4. Chargement.** Il suit le rattachement : chargement du **tarif** pour DE1 (R343-3, 1°, 2e phrase), chargement de **PSAP** pour DE2 et DE3 (143-11, par analogie). Deux taux déclarés, dans deux postes ; aucun taux mixte dans un poste. Déclarés égaux, ils rendent le partage neutre sur le total. Noms des paramètres : **spécification**.

**5. Limites à restituer.** Position : § 6.3. Les deux clauses absentes de la base sont des limites durables ; codes et libellés : **spécification**.

## 8. Mesures (hors dépôt)

R 4.3.3, `LC_ALL=C.UTF-8`. Table TH 00-02 et TF 00-02 du jeu `demoFrance` du package CRAN `lifecontingencies` 1.6.4 (archive, SHA-256 `a41671226d70…`) : **source secondaire, non le fac-similé**. Calcul annuel, paiement en fin d'année. Scripts `m1.R` (`00d78b741225…`) et `m2.R` (`d63b88a2fafd…`), hors dépôt.

| Mesure | Résultat |
|---|---|
| Âges où TH est sous TF | 108 et 109 ans seulement |
| Temporaires de 1 à 30 ans, 18 à 70 ans, taux 0 à 2 %, revalorisation 0 à 3 % (19 080 cas) | TH inférieure à TF dans 28 cas, tous à revalorisation supérieure au taux et terme d'au moins 96 ans |
| Rapport TH / TF, conjoint d'au plus 60 ans, terme d'au plus 75 ans (14 040 cas) | de 2,05 à 3,07 ; aucune inversion |
| Vie entière à 44 ans, taux 0 %, revalorisation 1 % (capital 1) | TH 1,418 ; TF 1,510 : ordre inversé |
| Coefficient 1,5 sur TH, taux 0 % : 36 ans sur 14 ans ; 48 sur 9 ; 55 sur 20 | +48,4 % ; +48,0 % ; +38,0 % |
| Exemple de partage : capital 100 000 €, 44 ans en D, information vieille de 3 ans, terme 12 ans après D, taux 1 %, TH | DE2 : 1 186,84 € ; DE1 : 5 206,95 € ; total 6 393,79 €. Conjoint supposé vivant en A : 5 269,49 € (−17,6 %) |
| Même exemple, π = 0 ; 0,5 ; 1 | 5 269,49 ; 5 835,00 ; 6 393,79 € |
| Deux enfants, 100 000 € chacun, termes 5 et 12 ans, 44 ans, taux 0 % | somme par enfant : 8 832,57 € ; deux fois le terme du plus jeune : 13 360,62 € |
| Valeur selon l'âge du conjoint, 20 à 65 ans, durées 1 à 26 ans (huit grilles de 1 196 cas) | croissante, sauf 4 à 6 cas par grille, de 20 à 22 ans ; rente temporaire décroissante dans 1 188 cas sur 1 196 |
| 100 000 €, 12 ans, taux 0 %, conjoint de 35, 40, 45 ans | 3 172 ; 4 927 ; 7 163 € |

Ce sont des calculs exacts sur la table citée ; les exemples n'ont pas valeur de référence de test.

## 9. Catalogue proposé pour B6 (forme à arrêter en spécification)

Sous Q-286 (a), *décidé* le 24/12/2026 (**M1410**) :

```csv
double_effet,engagements_en_cours,engagement,dossiers,,,provision_mathematique_vie,TRUE,temporaire_deces_conjoint,
double_effet,seconds_deces_non_connus,engagement,dossiers,,,psap_vie,TRUE,deces_conjoint_non_connus,
double_effet,capitaux_dus,engagement,dossiers,,,psap_vie,TRUE,capital_dossier;capital_dossier_reglement,
```

- Aucun nom de méthode ne porte la garantie (critère de #430).
- `valeur_actuelle_probable()` refuse un flux daté au plus de l'arrêté **[V]** : DE2, non actualisé, a son propre chemin de somme. `vap_rente()` n'est ni appelé ni modifié. Aucune loi n'est composée : l'arrêt P8 (1) n'est pas atteint.
- L'usage de table du conjoint est **propre au double effet** : `mortalite_conjoint_cs` désigne des tables de rente, prudentes en sens inverse (0r, R-4).

## 10. Contre-vérification et recoupements

- **Hors CI** : temporaire décès à une tête par `lifecontingencies` (sans Java), valeurs écrites en dur.
- **En CI** : DE1 + DE2 égal à la valeur calculée d'un bloc depuis D ; somme par enfant ; D = A (DE2 nul) ; T ≤ A (DE1 nul, DE2 conservé).
- **Constats de simulation** : pas avant la version suivante du simulateur (M1407).

## 11. Références

| Référence | Soutient | Statut |
|---|---|---|
| Dickson, Hardy et Waters, *Actuarial Mathematics for Life Contingent Risks*, 3e éd., 2020, chap. 8 | modèle multi-états | table des matières vérifiée (recensement décès-rentes, § 12) ; chapitre non relu |
| Mack 1993 ; Bornhuetter et Ferguson 1972 ; England et Verrall 2001 | DE5 | statuts du recensement décès-rentes, § 12 |
| Frees, Carriere et Valdez, « Annuity Valuation with Dependent Mortality », *Journal of Risk and Insurance*, 1996 | dépendance entre conjoints | notice retrouvée le 24/12/2026 ; texte non lu |
| Spreeuw et Owadally, « Investigating the Broken-Heart Effect », *Annals of Actuarial Science* 7(2), 2013, p. 236-257 | surmortalité qui s'atténue, plus forte chez les veufs | résumé retrouvé ; texte non lu |
| Moon et al., « Widowhood and Mortality: A Meta-Analysis », *PLoS ONE*, 2011 | 1,41 (IC 95 % : 1,26 à 1,57) avant six mois ; 1,14 (1,10 à 1,18) ensuite | résumé retrouvé ; texte non lu ; effet de l'âge non confirmé |
| Elwert et Christakis, *American Journal of Public Health* 98(11), 2008, p. 2092-2098 | effet variable selon les causes de décès ; couples âgés | résumé retrouvé ; texte non relu |
| Ferrie et al., « Diagnosis-specific sickness absence and all-cause mortality in the GAZEL study », *J. Epidemiol. Community Health* 63(1), 2009, p. 50-55 | mortalité après un arrêt de travail, France | résumé retrouvé ; texte non lu |

Aucune publication retrouvée ne donne la mortalité d'assurés français en arrêt long qui permettrait de fixer un coefficient.
