# Spécification de la branche B6r — reliquats du double effet (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 30 décembre 2026, à l'étape 0b de la branche B6r `claude/double-effet-reliquats` (PR #457 ; lu sur `9121a8f`, code de `9b52f35`). Périmètre : #436, #447, #434, #440, #438. Mesures : R 4.3.3, `LC_ALL=C.UTF-8`, `provie` 0.36.0 installé hors dépôt.*
>
> *Statut : **`0.1.0`, visée (0d) par le mainteneur le 30/12/2026** (lettre de `3a76f15` ; **M1495** pour la famille partielle du § 2, **M1496** pour le reste). Décisions antérieures, même jour : plan 0a approuvé (M1494) ; Q-332 (a), M1491 ; Q-333 (a), M1492. À viser de nouveau sur le code final : la règle de #436 et les totaux de C1 et de C3.*
>
> *Résultats modifiés : aucun (document). Prévus : § 6.*
>
> *Renvois : feuille de route, § 1.40 ; spécifications de B2 (§ 3.5, § 5.3, § 5.4), de B4b (§ 4), de B6 (§ 3.4, § 4) et de B6b (§ 1.3, § 3) ; module `donnees`, § 8.1.*

**Preuve** : **[V]** vérifié (mesuré, ou lu à l'emplacement cité) ; **[C]** contre-vérifié par un calcul sans le moteur ; **[P]** obtenu d'un prototype des cinq règles, copie du package hors dépôt ; **[H]** jugement d'expert. Montants en comptes sociaux.

**Contrat partagé** : aucun changement de `lectures.csv`, du dictionnaire ni du format du plan. Toute colonne citée est déjà lue par les postes en cause **[V]**.

## 1. #436 — membre de la famille désigné comme l'assuré lui-même

- **Règle.** `famille.id_assure_membre` égal à l'`id_assure` du **sinistre du dossier** de la rente ne désigne personne : D07a, cas (i), ne lit pas ce lien. Le reste de la ligne est lu. Les cas (ii) et (iii), et `famille.date_deces`, restent des preuves de décès.
- **Lieux.** `.cas_d07a()`, qui reçoit déjà l'assuré du sinistre : `rentes_a_date()` et la lecture brute suivent. Même égalité dans l'arbre à trois valeurs, `.verdict_d07a()`. Rente d'invalidité : rien ne change.
- **Trois valeurs.** L'égalité porte sur deux clés : elle n'ajoute aucun cas inconnu. Une clé manquante n'est égale à rien. Un identifiant orphelin arrête déjà le poste : `D04b` pour le membre, `refus_induit` pour l'assuré du sinistre **[V]**.
- **Champ.** Conjoint et enfant ; `rentes_en_service`, `arrerages_echus` et **`rentes_a_constituer`** des deux rentes. Le plan 0a disait ce dernier non touché : il l'est pour une rente non ouverte **[V]**. Tardifs des rentes : aucun décès lu, rien ne change. Double effet : le lien est déjà écarté du calcul ; *`0.1.6`* : il l'est aussi des **lignes lues par unité** (`.lectures_second_deces()`, `.lectures_porteur()`). Avant, une valeur refusée d'un autre sinistre `deces` de l'assuré arrêtait le dossier par ce seul lien. E1, MN1C lié à AN1, second sinistre `deces` de AN1 au 1800-01-01, sans dossier : engagements en cours et seconds décès non connus, `D02c` → 125 409,0567 et 3 850,9418, valeurs de la base sans le lien ; le total reste arrêté par les dossiers à ouvrir, qui lisent ce sinistre **[V]**. Un autre sinistre `iad` arrête toujours le dossier (règle du porteur). Application de M1491 et de M1499. **Un total peut devenir calculé** si aucune unité sans dossier ne lit ce sinistre (assuré sans affiliation retenue, capital fixé ou forfaitaire) : E2, AN8 sans affiliation, D11a `conserver`, arrêté → 706 562,6416 ; E1 à capital forfaitaire de GD1 (10 000, sans le dossier DD19 : base `forfait_445` des tests), AN1 sans affiliation, arrêté → 235 987,0555 ; valeurs de la base sans le lien **[V]**, **visées** (**M1503**).
- **Signalement.** Ligne d'indicateur `membre_assure_lui_meme` : `valeur_regle` et `valeur_retenue` à `NA`, `depassement` TRUE, `detail` = `id_dossier=<clé>;id_membre=<membre>`.
  - Une ligne par poste calculé, unité du poste et membre, montant nul compris ; tri par dossier puis membre (octets) ; après les lignes existantes du poste.
  - Membre visé : bénéficiaire de la rente ; au double effet, conjoint retenu, dans les trois postes des dossiers et les deux postes des dossiers à ouvrir.
  - *`0.1.1`* : *unité du poste* : dossier que le poste restitue. Un dossier sans rente ouverte (S2a) a sa ligne, sans effet sur le montant : D07a n'y est pas lu. Un dossier sans terme échu n'en a pas aux arrérages échus, ni un dossier double effet clos que le poste ne restitue pas.
  - Aucune ligne pour un poste arrêté, ni pour les tardifs.
- **Statut.** Inchangé, aucun code d'hypothèse : une donnée fausse est écartée, rien n'est supposé.
- **Limite [H].** Si le membre est un autre assuré, réellement décédé et mal identifié, sa rente est provisionnée. Sens prudent ; la ligne invite à vérifier.

**Valeurs attendues** : celles de la base sans le lien fautif, donc les références de R3 et de R4.

| Base, une fiche fausse | Total | Avant **[V]** | Après **[P]** |
|---|---|---|---|
| R3, ME1 (conjoint) | `rente_conjoint` | 1 067 139,3854 | 1 315 360,9078 |
| R3, ME8 (enfant) | `rente_education` | 157 238,2878 | 870 293,2785 |
| R4, ME1 (rente non ouverte) | `rente_conjoint` | 1 371 673,8314 | 1 682 542,9927 |
| R4, ME2 (rente non ouverte) | `rente_education` | 668 713,8059 | 759 836,8310 |
| E1, MN1C | `double_effet` | 679 193,4147 | inchangé, une ligne par poste de DE1 |

**Tests** : les cinq cas ; lecture brute égale à l'arbre forcé (R3 : RC7 seule sous D07a) ; témoin, ME1 lié à un **autre** assuré décédé : rente éteinte comme avant ; second décès ou `fin_service` du membre au lien fautif : toujours lu ; rente d'invalidité identique ; aucune ligne dans les 26 couples (aucun lien fautif dans R3, R4, R5 **[V]**).

## 2. #447 — famille connue avant l'instruction

- **Constat.** `.reconstituer_capital()` ne lit la famille que d'un sinistre instruit. Avant, il prend la famille moyenne du plan (`structure_familiale`).
- **Principe.** Avant l'instruction, **une présence est probante, une absence ne l'est pas**. C'est la règle visée de B6b (§ 1.3), appliquée à chacune des deux majorations.

| Majoration | Connue si | Alors | Sinon |
|---|---|---|---|
| conjoint | une ligne de lien de conjoint, vivant après S | 1 si son lien est dans `liens_conjoint_majoration`, 0 sinon | `taux_conjoint` |
| enfants | au moins un enfant **certain**, compté selon la règle d'un sinistre instruit | nombre d'enfants comptés, plus la part D03a `regle` des enfants sans naissance | `nombre_enfants` |

- **Famille complète** (conjoint et enfant) : c'est la famille réelle, capital du même dossier instruit. Un conjoint seul ne dit pas qu'il n'y a pas d'enfant : la moyenne reste pour les enfants.
- **Non probants** : conjoint mort au plus tard à S, enfant trop âgé seul, lien `autre`, ligne exclue, enfant sans naissance seul. La moyenne reste, sans arrêt.
- *`0.1.2`* : **enfant sans naissance à côté d'un enfant compté.** Sans D03a `regle` appliquée au poste, il est ignoré jusqu'à l'instruction : seuls les enfants comptés entrent. Le plan est refusé si D03a n'est pas déclaré ; le cas suppose donc `exclure`, `conserver`, ou une hypothèse d'un autre poste. Le montant peut être inférieur à la moyenne (82 500 au lieu de 84 000) **[V]**. Écartés : l'arrêt ; le plus grand des enfants comptés et de la moyenne ; compter cet enfant pour 1 (90 000).
- *`0.1.2`* : **D03a `regle` sans enfant compté.** Rien n'est imputé : la moyenne reste, sans code `D03a`, car l'hypothèse n'entre pas dans le montant. Conjoint et un enfant sans naissance, P = 0,4 : 84 000, 78 000 une fois instruit ; deux enfants sans naissance, P = 1 : 84 000, 90 000 une fois instruit **[V]**.
- *`0.1.2`* : **double effet.** Sans conjoint retenu ou sans ligne d'enfant, un dossier ouvert arrête toujours ses postes (`famille_non_determinee` ; B6, § 3.4 et § 5.1), instruit ou non. *`0.1.6`* : lire « sans aucune ligne de conjoint, avec plusieurs conjoints possibles ou sans ligne d'enfant » ; un conjoint non visé, ou mort avant l'assuré, donne 0 **[V]**. La famille partielle n'y sert que si un conjoint est retenu et si une ligne d'enfant existe sans enfant compté. E1, SN19, enfant sans naissance sous D03a `regle` : 5 135,8763563961 → 5 530,9437684265 **[V]**.
- **Après l'instruction** : rien ne change ; une absence vaut 0.
- **Cohérence avec B6b.** La condition de D14 (conjoint visé vivant et enfant compté) rend les deux majorations connues : dossier ouvert et unité sans dossier ont le **même capital**. *Limite* : si l'âge limite de D14 dépasse `age_limite_enfant_majoration`, un enfant entre les deux compte 0 pour l'unité et la moyenne pour le dossier. *`0.1.6`* : SN19, limite de majoration à 8 ans : unité 3 049,0212 et 56,3055 ; dossier 3 414,9038 et 63,0622 ; dossier instruit 3 050,9368 et 8,5863 **[V]**. Le dossier est prudent si la liste des enfants est close ; s'il manque un enfant plus jeune, l'unité ne l'est pas.
- **Hors de la règle** : famille **supposée** des unités sans dossier (`famille_ouverture`, B6b, § 3.3 et § 3.4) et maintien de la garantie décès (assuré vivant).
- **Champ.** Une seule fonction : sinistres déclarés, capitaux non réclamés et coût des tardifs du capital décès ; postes des dossiers et coût des tardifs du double effet. Natures `deces` et `iad`.
- **Lignes lues.** La famille d'un dossier à reconstituer est lue même non instruit (`.lectures_dossiers()`). Conséquences : ses hypothèses de la vue entrent dans `hypotheses_defaut` ; **une valeur refusée y arrête le poste**, comme après l'instruction. Base aujourd'hui calculée, alors arrêtée : naissance d'enfant à 1800-01-01, `D02c` **[P]**.
- **Statut [H]** : `jugement_expert` pour tout dossier non instruit, même à famille complète, car rien n'établit que la liste est close. Alternative écartée : statut du calcul, qui dirait `exact` une famille non vérifiée. Aucun code nouveau.
- *`0.1.6`* : **Limite, statut de l'unité sans dossier.** À même famille complète, non instruite, et à montant égal, l'unité peut être `exact` (B6b, § 3.5) et le dossier est `jugement_expert`. SN19, surmortalité 1 : 2 249,1261 dans les deux cas **[V]**. Le motif ci-dessus vaut pour les deux. Aucun montant ; aucune ligne `exact` à ce poste dans E1 ni E2 **[V]**. Issue #459.
- *`0.1.6`* : **Limite, membre sans `id_sinistre`** (« connu hors instruction d'un sinistre », dictionnaire, T8). Il n'est pas lu, ni avant ni après l'instruction. Avant, la moyenne du plan reste (DOR5B de C1 : 81 880,7808 au lieu de 86 604,6720). Après, il compte 0 au capital décès, sans signalement (62 985,2160, `exact`) **[V]** : non prudent. Antérieur à #447 ; issue #460.

**Valeurs attendues.** Capital de DO1 (salaire 30 000, taux 2, majorations 0,5 et 0,25, moyenne 0,6 et 1,2 ; non instruit ; 78 000 partout avant). Calcul à la main : 30 000 × (2 + 0,5 c + 0,25 e).

| Famille en base | c ; e | Après **[C]** | Instruit |
|---|---|---|---|
| conjoint, un enfant compté, un trop âgé | 1 ; 1 | 82 500 | 82 500 |
| conjoint seul, ou avec un enfant trop âgé | 1 ; 1,2 | 84 000 | 75 000 |
| conjoint et enfant sans naissance, sans D03a | 1 ; 1,2 | 84 000 | arrêt |
| *`0.1.2`* : conjoint, un enfant compté, un enfant sans naissance non imputé | 1 ; 1 | 82 500 | arrêt |
| un enfant compté seul | 0,6 ; 1 | **76 500** | 67 500 |
| deux enfants comptés, sans conjoint | 0,6 ; 2 | 84 000 | 75 000 |
| aucun, conjoint mort avant S, enfant trop âgé seul | 0,6 ; 1,2 | 78 000 | 60 000 |

Dossier DOR5B de C1 à C4 (conjoint, deux enfants dont un compté), capital 78 000 → 82 500, revalorisation et frais recalculés en R de base **[C]**, égaux au prototype :

| | C1 | C2 | C3 | C4 |
|---|---|---|---|---|
| Avant | 81 880,7808000000 | 79 966,9577556164 | 82 042,2990525370 | 80 124,7007955727 |
| Après | 86 604,6720000000 | 84 580,4360876712 | 86 775,5086132603 | 84 747,2796876250 |

Double effet, E1, SN19 (conjoint né le 1980-04-24, enfant né le 2015-01-01), dossier ouvert : 3 170,9820963367 et 58,5577371232 → **3 353,9233711253** et **61,9360681110**, valeurs de l'unité sans dossier (B6b, § 3.1).

**Baisses possibles**, deux causes, avec les paramètres du tableau :
1. moins d'enfants **comptés** (*`0.1.2`*) que la moyenne du plan, sans conjoint qui compense : au plus assiette × `majoration_enfant` × (`nombre_enfants` − 1), ici 1 500 € (−1,9 %) ;
2. conjoint vivant de lien non admis à la majoration : assiette × `majoration_conjoint` × `taux_conjoint`, ici 9 000 € (−11,5 %). La famille réelle ne donne pas droit à cette majoration.

**Tests** : les deux tableaux ; SN19 ; IAD non instruite et capital non réclamé (82 500) ; ligne d'enfant exclue (84 000) ; conjoint de lien non admis ; D03a `regle` avec, puis sans, un enfant certain ; valeur refusée ; E1 et E2 `identical()`.
**Tests existants à reprendre**, par le prototype sur huit fichiers (tous les échecs viennent de cette règle, sauf ceux des § 3 et § 4) **[P]** :
- `engagement.R` : R5 (b) ; famille connue (8) ; (3.15) (g) ; C.15, 1, 5, 7 et 9 ;
- `base_construite_double_effet.R` : dossier non instruit (104 000 → 120 000) ; coût des tardifs de E1 où SN8 n'est pas instruit (5 935,8659 → 5 956,1117, valeur de E1, sinistre instruit) ;
- valeurs de C1 à C4 : `calculer_provisions_population.R`, `calculer_provisions_periodes.R`, `calculer_provisions_arrets.R`, `base_construite_maintien.R`.

Le coût moyen des tardifs de C1, en appel direct, passe de 92 100 à **93 000**, et sa valeur de 94 140,3102 à **95 060,2481** (grandeurs citées par M1432 et M1433). Le poste des tardifs de C1 reste à 0.

## 3. #434 — une seule probabilité de reconnaissance

- **Règle** (M1419) : `probabilite_reconnaissance_iad` égale dans `sinistres_declares_non_regles` et `capitaux_non_reclames` ; sinon `plan_invalide`.
- **Place** : dernière entrée de la table `egaux` de `.v_loi_age_enfant_postes()`. Le contrôle vient donc après ceux de `donnees` et des autres égalités, avant `restitution`, `liens` et `graine`. Le contrôle propre au double effet (`.v_reconnaissance_iad()`) reste, à sa place.
- **Message** **[P]**, postes dans l'ordre canonique : `plan : postes$deces$sinistres_declares_non_regles$parametres$probabilite_reconnaissance_iad : valeur différente de celle de postes$deces$capitaux_non_reclames$parametres$probabilite_reconnaissance_iad (Q-294)`.
- **Effet** : aucun sur les 26 couples : 12 plans, ceux de périmètre `deces`, déclarent les deux paramètres, à 1 ; *`0.1.3`* : les 14 autres n'en déclarent aucun **[V]**.
- **Tests** : (0,4 ; 0,9) et (0,9 ; 0,4) refusés ; (0,4 ; 0,4) accepté ; plan qui porte aussi un écart de `loi_age_enfant` : ce refus-là passe avant.
- **Test existant à reprendre** : `base_construite_maintien.R:963` déclare 0,7 pour le premier poste seul. *`0.1.3`* : quatre tests repris, valeurs attendues inchangées : celui-ci, `engagement.R` (0,5) et `risque_en_cours.R` (`plan423`, `s2_423`).

## 4. #440 — ligne `R132_3_1` pour l'année N+1

N : année civile de l'arrêté A.

- **Règle.** Une ligne `R132_3_1` par année employée dont le taux est déclaré dans `taux_par_annee`, **et pour N+1 si elle est employée au `taux_futur`**. `valeur_retenue` = taux employé. Aucune ligne au-delà de N+1 au `taux_futur` : le minimum n'existe pas encore. Aucun montant ne change.
- **Date.** Le minimum de l'année y se calcule au 1er novembre de y − 1 (R132-3-1, 2°). Il est connu si **A ≥ 1er novembre de y − 1**. Sinon : `valeur_regle` et `depassement` à `NA`, `detail` terminé par `;minimum_inconnu_a_l_arrete` (à la place de `indicateur_negatif` ou `serie_incomplete`). La ligne reste : elle montre le taux employé. La même règle vaut pour une année déclarée ; sans elle, un arrêté ancien lirait des mois de la série postérieurs à lui.
- *`0.1.4`* : **ordre des mentions.** `;minimum_inconnu_a_l_arrete` est la dernière mention de l'indicateur. Au double effet, `;depart_second_deces_par_interpretation` la suit, comme elle suit déjà `serie_incomplete` : elle porte sur le départ de la revalorisation, non sur le minimum.
- **Lieux.** `.annees_employees()` et ses deux appels ; `.indicateurs_legale_second_deces()` ; coût moyen du capital décès, qui écrit la règle à part. Une seule écriture du taux par année complété de N+1, et une seule de la date.
- **Statut** : `exact` sous la série déclarée, comme les lignes existantes.

**Valeurs attendues**, minimum recalculé à la main sur les séries fictives (douze mois de novembre 2024 à octobre 2025) **[C]** :

| Couple | Poste | Minimum 2026 | Taux | Dépassement |
|---|---|---|---|---|
| C3 | sinistres déclarés ; capitaux non réclamés | min(2,95 % ; 2,40 %) = 2,40 % | 2,40 % | FALSE |
| C4 (A = 2025-01-01) | capitaux non réclamés | `NA`, inconnu | 2,40 % | `NA` |
| E2 | capitaux dus | min(3 % ; 3 %) = 3 % | 2,50 % | **TRUE** |

- **Tests** : ces lignes ; V1 sous `cout_moyen_capital_reglement` (30 jours, `taux_futur` 0,03) : ligne `tardifs` 2026, 3 % et 3 %, FALSE ; A au 31 octobre, puis au 1er novembre : `NA`, puis valeur ; 2026 déclarée ou au `taux_futur`, même taux : même ligne ; dépôt à dix ans : aucune ligne 2027 ; méthode « à l'arrêté » : aucune ligne N+1 ; second décès connu sans dossier sous une méthode « règlement ».
- **Tests existants à reprendre** : `engagement.R` (3.12), `capital_revalorise_reglement`, et indicateurs de la composante `cout_moyen` ; *`0.1.4`* : et `base_construite.R` (R.3), nombre de lignes de C3 (trois par poste) et de C4 (trois pour les capitaux non réclamés).
- **À annoter** : spécification de B2, § 3.5 et § 5.4 (« Indicateurs ») ; *`0.1.4`* : et § 7.8.3 (« Flux et indicateurs »).

## 5. #438 — hypothèse de la vue sur une ligne cachée

- **Constat.** Une ligne cachée à l'arrêté par une hypothèse (D02b, D03g) a ses valeurs masquées. Une lecture filtrée sur son type l'écarte, et l'unité perd le code.
- **Règle.** Une ligne hors de la vue a un type inconnu : elle est **admise**, comme en P3 (`.evenements_iad_admis()`). Elle ne compte que si une hypothèse la porte et si sa clé la rattache à l'unité. L'arrêt par ligne refusée n'est pas touché : il ne lit que les lignes de la vue.
- **Événement cité par le sinistre** : admis seulement si son `id_dossier` est vide dans la base (`cles_lignes_hypothese()`). Sinon, la clôture cachée du dossier `deces` marquerait le dossier double effet. *`0.1.5`* : même règle au maintien. Un événement de niveau sinistre qui porte un dossier est contraire au dictionnaire : `hors_domaine` arrête le poste, qu'il soit caché ou visible (`sortie` de SK1) **[V]**. Aucun montant n'est donc rendu sans son code.
- **Recensement** des lectures filtrées de `R/engagement.R` :

| Fonction | Filtre | Suite |
|---|---|---|
| `.lectures_maintien()` | nature du sinistre ; type d'événement (deux lectures) | corriger |
| `.lectures_second_deces()` | nature ; `fin_service` ; lien | corriger |
| `.evenements_suivi_lus()` | type, par dossier et par sinistre | corriger |
| `.lectures_ouverture()` | `mise_a_jour` sans dossier | corriger |
| `.lectures_porteur()` | nature ; type ; `fin_service` ; lien | corriger |
| `parametres`, `garanties_souscrites` (`s2 = FALSE`) ; nature du contrat | sans objet : ligne non lue pour les codes, ou nature jamais masquée | rien |

- **Effet** : code dans `hypotheses_defaut`, statut `jugement_expert` au lieu d'`exact` au besoin ; aucun montant. **Aucun écart sur les 26 couples**, J3 et J4 compris **[P]**. *`0.1.5`* : dans les cas comparés avant et après (SK1|GD1, DE3), le statut était déjà `jugement_expert` ; seul le code change **[V]**. Le passage depuis `exact` est lu dans le code, sans cas construit.
- **Limite [H]** : une ligne cachée d'un type sans effet (`demande_mise_a_jour`) marque aussi l'unité. Signalement de trop, jamais un montant. *`0.1.5`* : de même pour toute ligne cachée dont la nature, le type ou le lien est masqué : enfant là où seul le conjoint est lu, sinistre `arret_travail` de l'assuré au maintien (`SK1|GD1` : 7 396,3506, `D03g`) **[V]**.
- *`0.1.5`* : **Limite, dossier, rente ou sinistre `iad` caché au double effet.** Ses clés sont masquées : il n'entre pas dans les lignes lues, et l'unité n'a pas son code, alors que P3 rattache le dossier par le sinistre. E1, second dossier de SN1 portant un `second_deces` : caché, DE1 vaut 5 037,9969 et 410,7902 sans code ; visible, capital dû de 124 245,8324, `D03g` **[V]**. Le montant est celui que donne l'hypothèse ; sa dépendance n'est pas signalée. Hors du recensement ci-dessus ; issue #458. *`0.1.6`* : de même pour la rente du conjoint (E1, rente de MN1C, `fin_service` au 2025-12-01 : cachée, 5 037,9969 et 410,7902 sans code ; visible, 123 940,9762, `D03g`), et pour un sinistre `iad` caché, **seule IAD de l'assuré** : la règle du porteur n'est lue que si une IAD est dans la vue. E1, SNI du 2023-02-10, non instruit, conjoint mort le 2025-11-01 selon sa famille : caché, 5 037,9969 et 410,7902 sans code ; visible, 0 et 0 pour DE1 et 119 068,9227 pour `SNI|GE1`, `D03g` **[V]**. Comportement antérieur à la branche (*rapporté*, revue finale). Avec une autre IAD visible, le sinistre caché donne son code (testé).

**Tests** (événement du 2025-12-01 sans date de saisie, D03g `regle`) **[P]** :

| Cas | Délai 60 jours (caché) | Délai 0 (visible) |
|---|---|---|
| G1, IAD de l'assuré de SK1, clôture `refus` : unité `SK1\|GD1` | 0 ; `D03g` (avant : aucun code) | 7 396,3506 ; `D03g` |
| G1, `demande_mise_a_jour` du même dossier | 0 ; `D03g` (limite) | 0 ; aucun code |
| E1, clôture de DE1 | 5 037,9969 et 410,7902 ; `D03g` (avant : aucun) | 0 ; `D03g` |
| E1, clôture de DD1 (dossier `deces`) | montants identiques ; aucun code | *idem* |

## 6. Effets sur les 26 couples **[P]**

| Couple | Grandeur | Avant | Après | Issue |
|---|---|---|---|---|
| **C1** | total `deces` | 445 437,9452 | **450 161,8364** | #447 |
| C1 | sinistres déclarés | 337 225,9591 | 341 949,8503 | #447 |
| C2 | sinistres déclarés (total arrêté, inchangé) | 369 590,8753 | 374 204,3536 | #447 |
| **C3** | total `deces` | 469 931,4396 | **474 664,6491** | #447 |
| C3 | sinistres déclarés | 337 891,1720 | 342 624,3815 | #447 |
| C4 | sinistres déclarés (total arrêté, inchangé) | 370 319,9312 | 374 942,5101 | #447 |
| C3 | indicateurs | — | deux lignes 2026 | #440 |
| C4 | indicateurs | — | une ligne 2026, `NA` | #440 |
| E2 | indicateurs | — | une ligne 2026, dépassement | #440 |

- Aussi changés avec #447 : le segment `collectif_obligatoire`, et le dossier DOR5B avec son échéancier.
- Aucun statut, code d'hypothèse, montant du champ survenances ni motif d'arrêt ne change. Les 21 autres couples sont `identical()` (provisions, dossiers, échéanciers, survenances, indicateurs) ; E2 ne change que par sa ligne.
- À régénérer : C1 à C4 au rang 2 ; C3, C4 et E2 au rang 4. Visa du mainteneur : totaux de C1 et de C3 ; règle de #436, hors références.

## 7. Limites et points non vérifiés

- Prototype : mesure des règles, non une implémentation. La ligne de #436 n'y est pas codée : sa forme n'est pas mesurée.
- #438 : *`0.1.5`* : un test par fonction corrigée est écrit, `.lectures_ouverture()` et `.lectures_porteur()` comprises. Reste ouvert : le dossier, la rente ou le sinistre `iad` caché au double effet (§ 5) ; postes de rentes non examinés sur ce point.
- #447 : effet nul mesuré sur les jeux du dépôt, dont aucun dossier ouvert non instruit n'a de famille, C1 à C4 exceptés **[V]**. Aucune portée statistique.
- #440 : application de R132-3-1 aux institutions de prévoyance : mention d'incertitude existante, inchangée. `regulatory` contrôle le rang 4.
- Batteries : huit fichiers unitaires passés sur le prototype, non la batterie complète.
- Scripts de mesure hors dépôt, à verser dans `tests/contre_verification/b6r/` si la session le retient.

## 8. Révisions

| Version | Date | Objet |
|---|---|---|
| `0.1.0` | 30/12/2026 | première version, proposée au visa 0d |
| `0.1.1` | 30/12/2026 | validation du rang 1, texte d'`actuary-approfondi` : § 1, unité du poste précisée, un arrondi corrigé ; aucune règle ni valeur changée |
| `0.1.2` | 31/12/2026 | validation du rang 2, textes d'`actuary-approfondi` : § 2, enfant sans naissance à côté d'un enfant compté, D03a `regle` sans enfant compté, portée au double effet ; aucune règle ni valeur changée |
| `0.1.3` | 31/12/2026 | validation du rang 3, textes d'`actuary` : § 3, décompte des plans complété, tests repris ; aucune règle ni valeur changée |
| `0.1.4` | 31/12/2026 | validation du rang 4, textes d'`actuary` : § 4, ordre des mentions au double effet, tests repris, annotation de B2 complétée ; aucune règle ni valeur changée |
| `0.1.5` | 31/12/2026 | validation du rang 5, textes d'`actuary` : § 5, événement de niveau sinistre portant un dossier, statut, limite élargie, dossier ou rente caché au double effet ; § 7, tests écrits ; aucune règle ni valeur changée |
| `0.1.6` | 31/12/2026 | validation de fin de branche, textes d'`actuary` : § 1, lien écarté aussi des lignes lues par unité au double effet ; § 2, sens de la limite de D14, limites du statut de l'unité et du membre non rattaché ; § 5, sinistre `iad` et rente cachés ; aucune règle changée ; total devenu calculé sur une base à lien fautif, visé (M1503) |
