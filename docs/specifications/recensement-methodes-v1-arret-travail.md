# Recensement des méthodes — arrêt de travail : incapacité, invalidité, passage, maintien de la garantie décès, portabilité (v1)

> *Rédigé par l'agent actuary-approfondi (IA) le 10 décembre 2026 (étape 0b-1 de la branche B5 `claude/arret-de-travail`, PR #337, issue #342 ; M1178, M1180). Les mesures portent sur `84ac782`, où `R/`, `inst/` et `tests/` sont identiques à `47e180c`.*
>
> *Statut : **visé par le mainteneur le 10 décembre 2026 (étape 0d-1)**, option (a) de chaque point : D-AT1, D-AT2, D-AT4, D-AT6 à D-AT10 (a) ; D-AT5 : I1 (a), I2 (b), I3 (a). Numéros de décision : `docs/feuille-de-route.md`, § 4.10. Statut initial : proposé, non visé. Il porte sur les méthodes, les statuts, le catalogue proposé, la répartition dans la découpe et les points D-AT1 à D-AT9 (§ 15), dont l'avis sur I1 à I3 (#14, point 4).*
>
> *Annotation du 11 décembre 2026 (forme de citation seule, décisions du mainteneur M1207 et M1211, `docs/feuille-de-route.md`, § 4.11 ; aucun changement de fond)* : l'article 143-12 du règlement ANC 2015-11 compte deux listes numérotées. Dans le présent document, « 143-12, 1. » (§ 1, synthèse, AT1, AT2 et AT4 ; § 5.1 à 5.3, rubriques « Rattachement ») vise la première liste et se lit « art. 143-12 (provisions, 1.) », « 143-12, 1., 2e point » se lisant « art. 143-12 (provisions, 1.), 2e point » ; « 143-12, 2. » (§ 1, AT1 ; § 5.1) vise la seconde et se lit « art. 143-12 (éléments du calcul, 2.) ».
>
> *Annotation du 16 décembre 2026 (errata de 600-2, #378 ; décisions du mainteneur M1255, M1256, M1257, M1276 ; corrections relevées au § 2.8 de `docs/specifications/b5b-invalidite-v1.md`, visé en 0d de B5b (M1258), erratum `0.1.2` compris ; versées par la session principale, aucun changement de méthode ni de résultat)* : le texte en vigueur de l'article 600-2 est l'**article 61 du règlement ANC n° 2016-12** (M1255) ; le format `anc_600_2` n'admet que sa disposition (M1256). (1) **§ 4.1, 600-2** : au lieu de « triangulaire (cellules vides au-delà d'un âge atteint voisin de 62 ans) », lire « borne lue dans le fichier (62 au texte en vigueur, art. 61 de 2016-12), ligne 61 réduite à l'année 0 ». (2) **§ 4.2, âge entier** : « les lignes … "30 ans ou moins" couvrent tous les âges inférieurs » n'est vrai qu'au premier bloc de 600-2 ; au second, la première ligne est la ligne fermée « 20 » (spécification de B5b, § 2.6, QR-2). (3) **§ 4.2, ancienneté hors de la table** : au-delà de la dernière cellule non vide de 600-2, lire « hors domaine » (QB5-4 (a), M1195, M1256) au lieu de « point hors axes, traité selon `hors_axes` » ; aucun point n'est hors des axes pour le format `anc_600_2` (spécification de B5b, § 2.4 amendé, M1264). (4) **§ 5.3, « Limite »** : au lieu de « points hors axes, traités selon `hors_axes` du plan », lire « hors domaine, arrêt, indicateur `borne_loi_maintien` », la borne étant celle de la loi déclarée, lue dans le fichier.*
>
> *Résultats modifiés : aucun (aucun code).*

## 0. Objet, périmètre, lecture

### 0.1 Objet

E2.16 demande l'inventaire des méthodes possibles avant l'implémentation d'un poste. Le document suit la forme du recensement du capital décès et des rentes (`docs/specifications/recensement-methodes-v1-deces-rentes.md`, ci-après « recensement décès-rentes »). Pour chaque méthode, il donne :
- son statut : recommandée, alternative, témoin, ou écartée avec son motif ;
- le statut épistémique du montant et celui de sa mesure d'incertitude (E2.25) ;
- ses conditions d'usage ;
- les données requises (colonnes du dictionnaire `1.6`, `inst/extdata/dictionnaire/colonnes.csv`) ;
- les tables et leurs usages ;
- les textes, d'après la lecture 0r de `regulatory-approfondi` du 10/12/2026 (`docs/recherche/2026-12-10-lectures-regulatory-b5-0r.md`, ci-après « 0r ») ;
- les références de méthode (§ 17) et les témoins (§ 10).

Il propose aussi le catalogue (§ 12) et la répartition dans la découpe B5 / B5b / B5c / B5d (§ 13). Il répond aux questions 1 à 4 de 0r (§ 14).

**Aucune valeur des lois des articles 600-2 à 600-4 n'est recopiée ni utilisée** (M1181). Les seuls chiffres de lois cités viennent de la loi vraie fictive du jeu `v1-modeste-08`.

### 0.2 Postes couverts

| N° | Poste | Garantie | Branche proposée |
|---|---|---|---|
| AT1 | Indemnités journalières en cours, échues non payées comprises | `incapacite` | **B5** |
| AT2 | Provision d'invalidité en attente | `incapacite` | B5b |
| AT3 | Rentes d'invalidité en service, arrérages échus non payés compris | `invalidite` | B5b |
| AT4 | Rentes d'invalidité à constituer (invalidités reconnues non encore liquidées) | `invalidite` | B5b |
| AT5 | Passage : loi, conversion, frontière entre postes (ce n'est pas un poste) | `incapacite` → `invalidite` | B5 (formats), B5b (emploi) |
| AT6 | Tardifs de l'arrêt de travail, passage futur compris | `incapacite` | B5d |
| AT7 | Maintien de la garantie décès | `deces` (lien vers `incapacite`, `invalidite`) | B5c |
| AT8 | Portabilité : aucun poste propre (E1.5) | toutes | B5c (vérification) ; B6 et B7 (risque en cours) |
| AT9 | Frais de gestion (chargement de 143-11, frais futurs de R343-3, 1°) | toutes | avec chaque poste |

Hors du présent document : la meilleure estimation, sauf renvois (§ 9, B7) ; le double effet maintenu (B6) ; la provision pour égalisation (R343-7, 6°, c) ; la PPNA et la PREC (règles comptables, #14, point 7).

### 0.3 Lecture

- **Statuts** (E2.25) : exact, asymptotique, approximation numérique, constat de simulation, jugement d'expert. « Exact sous les hypothèses » signifie : calcul exact sous des tables et des conventions déclarées.
- **Textes** : « établi (0r) » ou « interprétation (0r) » renvoie à la lecture du 10/12/2026 ; « (#14) » renvoie aux commentaires de l'issue #14. Aucun numéro d'article n'est cité sans lecture consignée.
- **Mesures** : commande et sortie au § 3. « Observation » désigne un fait d'un seul jeu, qui n'est pas un constat de simulation.
- **Codes** : minuscules sans accents. Les noms de méthodes, d'usages et de postes sont **proposés** ; ils se fixent en 0b-2 et à l'annotation du rang 0.

## 1. Synthèse

| Poste | Comptes sociaux : rattachement | Méthode recommandée | Alternatives | Témoins | Statut du montant | Incertitude (statut) |
|---|---|---|---|---|---|---|
| AT1 Indemnités journalières en cours | PSAP de l'arrêt de travail (143-12, 1., établi 0r) ; taux ≤ plafond de 143-12, 2. (indicateur #344) ; chargement de 143-11 | `vap_indemnites_journalieres` : noyau `vap_rente()`, loi de maintien de 600-3 (ou loi certifiée), prorata de présence | — (le choix de la loi est une hypothèse, pas une méthode) | `vap_monte_carlo` (facultatif) ; `chain_ladder_paiements` (B5d) | **exact** sous les hypothèses si le montant en vigueur est connu ; **jugement d'expert** s'il est reconstitué sous déduction de la sécurité sociale | aléa de processus **exact** (second moment, § 5.1) ; erreur de modèle par sensibilités (différences exactes) |
| AT2 Invalidité en attente | PSAP (143-12, 1., « provisions dites pour rentes en attente », établi 0r) | `passage_pondere` : une rente fictive par mois de passage, pondérée par 600-4 rapportée à 600-3 et valorisée sous 600-2 | — | `vap_monte_carlo` | **jugement d'expert** (lien des cohortes de 600-3 et de 600-4, règle Q-A4 (1) de l'ADR 0014 ; répartition par catégorie) | aléa **exact** (mélange fini) ; sensibilités |
| AT3 Rentes d'invalidité en service | PSAP (interprétation 3 du 07/11/2026, #14) ; 143-11 | `vap_rente` (même code et même noyau que P5), adaptateur de la rente de l'assuré ; loi de 600-2 seule | — | `vap_monte_carlo` | **exact** (ADR 0014, point 19, deuxième cas) | aléa exact ; sensibilités |
| AT4 Rentes d'invalidité à constituer | PSAP (143-12, 1., 2e point ; R343-7, 4°, lu le 07/11) | `vap_rente_reconstituee` (implémentation de B4b réemployée) | — | — | exact si le montant est connu ; jugement d'expert s'il est reconstitué (catégorie manquante D03e, déduction de la sécurité sociale) | sensibilités |
| AT5 Passage | — | contrôle de cohérence de 600-4 face à 600-3, à l'import | — | — | — | — |
| AT6 Tardifs | PSAP, sous-compte des tardifs du compte 332 (ANC 333-4 ; établi pour les entreprises, incertain pour les mutuelles et les institutions de prévoyance, 0r) | nombre : `chain_ladder_nombres` ou `bornhuetter_ferguson_nombres` (a priori par incidence) ; coût : `vap_moyenne_arret` | `cape_cod_nombres`, `benktander_nombres` ; `cout_arret_type` (coût) | `chain_ladder_paiements`, `bootstrap_poisson_surdisperse` | comme P4 : exact (estimateur) ; jugement d'expert (a priori, coût) | Mack (approximation) ; produit (approximation) |
| AT7 Maintien de la garantie décès | provision mathématique vie (M82) ; option `rattachement` = PSAP de l'arrêt de travail | `maintien_deces_decompose` (E2.15) | `temporaire_deces_arret` (sans reprise, point prudent) | `vap_monte_carlo` | **jugement d'expert** (part du décès dans les sorties, ADR 0014, point 19, troisième cas) | aléa exact ; sensibilité à la surmortalité |
| AT8 Portabilité | aucun poste (E1.5) | — | — | — | — | — |
| AT9 Frais | 143-11 (PSAP) ; R343-3, 1° (provision mathématique vie du maintien) | flux de frais proportionnel aux prestations futures, dans l'échéancier | coût par dossier et par période | — | jugement d'expert (taux déclaré) | sensibilités |

**Écartées sans témoin** :
- table de maintien construite ou lissée par l'outil (ADR 0009, point 1) ;
- composition de 600-2 ou de 600-3 avec une table de mortalité pour les flux payés tant que l'état dure : double compte du décès (§ 5.3) ;
- solveur multi-états général (ADR 0014, options écartées) : le mélange par mois de passage est exact (§ 5.2) ;
- passage concentré au terme ou à une date moyenne (§ 5.2) ;
- provision forfaitaire (nombre de mois d'indemnités) ;
- modèles linéaires généralisés à effets calendaires et modèles individuels de délais (même motif qu'au recensement décès-rentes) ;
- ratio de frais comptable : aucune donnée de frais dans la base.

## 2. Données d'entrée

**Décisions antérieures**, reprises telles quelles :
- #14, interprétation 2 (M82) : maintien de la garantie décès en provision mathématique vie de référence ; option `rattachement` du plan (`provision_mathematique_vie` ou `psap_arret_travail`), sans défaut.
- #14, interprétation 3 (07/11/2026) : rentes d'invalidité en service en **PSAP**, avec le chargement de 143-11.
- #14, T1 et M86 : `taux_technique_tarif` requis pour la garantie `deces` collective à `maintien_deces` = `TRUE` ; s'il manque, 0 % (D03h).
- E1.5 : la portabilité ne crée pas de poste propre.
- E2.11 ; E2.15 (formule du maintien) ; ADR 0005 (une méthode, une implémentation) ; ADR 0009 (tables en entrée, formats natifs) ; ADR 0014 (noyau `vap_rente()` ; points 15, 16, 19 et 31 ; Q-A4 et ses cinq précisions, M1042) ; M1125 (pondération dans l'adaptateur, `.ponderer_lignes()`) ; M1161 (coût transposé) ; M1177 à M1183 (découpe, périmètre, lois fictives).

**Lecture 0r (statut partiel)** : les intitulés, axes, unités et bornes de 600-2 à 600-4 sont établis. Aucune décomposition par cause dans 600-2 ni dans 600-3. 600-4 est un flux mensuel rapporté à un effectif originel de 10 000. 143-12 ne renvoie qu'à 600-2, 600-3 et 600-4. Le rattachement en PSAP des indemnités journalières et de l'invalidité en attente est établi. Le texte de 143-11 est lu. L'arrêt de 2023 est lu directement. I1 à I3 sont décrites.

## 3. Mesures exécutées

Toutes les commandes ont été lancées depuis la racine du dépôt à `84ac782` (jeu `inst/extdata/jeux/v1-modeste-08`, arrêté = extraction = 2025-12-31).

| N° | Commande (résumée) | Sortie | Portée |
|---|---|---|---|
| M1 | `Rscript` : `table()` sur `sinistres`, `evenements`, `dossiers`, `prestations`, `rentes`, `garanties_souscrites` | 183 `arret_travail`, 76 `deces` ; événements des arrêts : 183 `entree_incapacite`, 47 `ouverture_service`, 41 `fin_service`, 3 `passage_invalidite`, 174 `sortie`, **0 `rechute`**, 0 `entree_invalidite`, 0 `changement_categorie` ; motifs de sortie : 157 `reprise_travail`, 8 `sans_suite`, 4 `retraite`, 3 `deces`, 2 `fin_droits` ; catégories : 3 `cat2` ; dossiers : 183 `incapacite`, 3 `invalidite` ; 456 prestations `indemnite_journaliere` ; 3 rentes `invalidite` ; `maintien_deces` : 6 `FALSE` (`deces` collectives), `NA` ailleurs | P0.3 de la fiche confirmé |
| M2 | `Rscript` : arrêts sans `sortie` à l'arrêté, âge, ancienneté | **9 arrêts ouverts** : **8 en incapacité** (ancienneté de 1,05 à 33,54 mois ; âges à l'arrêt de 41,7 à 58,1 ans), dont **3 encore en franchise, sans `ouverture_service`** (SI0213, SI0210, SI0207) ; **1 en invalidité** (SI0054, âge à l'arrêt 41,8 ans, invalide depuis le 2022-07-31) ; les 3 passages ont eu lieu **au terme de 1 095 jours** | volume de AT1 à AT4 ; frontière D-AT1 |
| M3 | `sed -n 925,1075p R/simulation.R` (lu) | loi vraie : pas de 30 jours (`.PAS_JOURS <- 30`, `R/simulation.R:212`) ; sorties d'incapacité par cause et par mois depuis l'arrêt, franchise comprise (reprise, décès, passage), **indépendantes de l'âge** ; terme = survenance + `duree_max_jours` (`:1014`), passage au terme avec la probabilité `passage_au_terme` ; invalidité à taux mensuels constants ; fin à la retraite | loi vraie au format natif (§ 10) |
| M4 | `sed -n 1395,1470p R/simulation.R` (lu) | indemnité journalière = `round(taux_indemnite × salaire / 365, 2)` ; versée du lendemain de la franchise à la veille de la fin de l'incapacité, mensuellement à terme échu, **au jour près** ; rente d'invalidité = `taux_rente[cat] × salaire`, trimestrielle, au prorata des jours ; `regle_complement` non lue par le simulateur | convention du prorata (§ 5.1) |
| M5 | `Rscript` sur `verite/` | `sinistres_non_declares.csv` : **0 ligne** ; `flux_futurs.csv` : 63 indemnités, 111 arrérages d'invalidité, tous de sinistres connus | AT6 non testable sur `-08` |
| M6 | `Rscript` : calcul sous la loi vraie, SI0166 (20 mois d'ancienneté en pas de 30 jours, indemnité de 53,89 €/j), taux nul | indemnités futures espérées ≈ **18 864** (approximation : pas de 30 jours, présence au prorata uniforme) ; borne certaine jusqu'au terme 25 221 ; P(passage avant le terme) = **0,0511** ; P(passage au terme) = **0,3713** | illustration § 5.2 (observation, non constat) |
| M7 | `Rscript` : affiliations par type, quatre jeux | `cotisant` seul (500, 1 499, 500, 1 545) ; `grep -n portabilite R/*.R` : aucune occurrence | AT8 |
| M8 | `Rscript` : contrats collectifs et garanties de `-08` | CT01 à CT06 portent `deces`, `incapacite` et `invalidite`, aucun n'est terminé ; CS2 est terminé le 2021-12-31 sans garantie d'arrêt ; les 6 garanties `deces` à `FALSE` sont sur des contrats qui portent les trois risques | #106, I3 (§ 6) |
| M9 | `grep`, `sed` dans `R/` | `.GARANTIES_ETATS <- "deces"` (`R/donnees.R:496`) ; `.GARANTIES_TRIANGLE <- "deces"` (`R/triangle.R:29`) ; `switch()` de la nature fermé sur `mortalite` et `incidence` (`R/engagement.R:389`) ; axes `age` et `age,generation` seuls (`:404`) ; `formats_tables()` : `lx_age`, `serie_tme_mensuelle`, `lx_generation` (`R/tables.R:62`) ; `METHODES_CATALOGUE` sans méthode d'arrêt de travail (`R/garanties.R:42`) ; D08 détecté avec un délai strict « < » (`R/donnees.R:8984-8990`) ; #283 (format de nature `incidence`) ouverte | P0.4 à P0.7 confirmés |
| M10 | `grep` dans `colonnes.csv`, `types_evenements.csv`, `parametres.csv`, `defauts.csv` | voir § 4.4 ; `sinistres.date_survenance` (l. 89) : « un arrêt encore en franchise est un tardif de la garantie » ; `duree_max_jours` sans origine (`parametres.csv`) | D-AT1 ; convention de 0b-2 |

## 4. Lois de l'ANC : formats, conversions, conventions

### 4.1 Formats natifs (0r, établi ; matérialisation : #343)

- **600-3**, nature `maintien` : l(x, m) pour un âge à l'arrêt x (« 23 ans ou moins », puis 24 à 66) et m = 0 à 36 mois écoulés depuis l'arrêt ; tableau rectangulaire.
- **600-4**, nature `passage` : f(x, m), nombre d'incapables reconnus invalides au cours du mois m (0 à 35), pour un âge à l'arrêt x (« 20 ans ou moins », puis 21 à 61), rapporté à un effectif originel de 10 000 ; c'est un flux, non une probabilité cumulée.
- **600-2**, nature `maintien` : l(y, n) pour un âge à l'entrée en invalidité y et n = 0 à 42 années écoulées ; tableau en deux blocs (années 0 à 20, lignes « 30 ans ou moins » et 31 à 61 ; années 21 à 42, lignes 20 à 41) et triangulaire (cellules vides au-delà d'un âge atteint voisin de 62 ans). *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête)*

### 4.2 Conversions (exactes, sans valeur construite)

- **Maintien** : la probabilité de rester dans l'état de l'ancienneté m₀ à l'ancienneté m vaut l(x, m) / l(x, m₀), avec x l'**âge à l'entrée**, constant le long de la trajectoire (ADR 0014, point 31 : axe `age` lu à l'entrée).
- **Passage** : la probabilité de passer en invalidité au cours du mois m (m ≥ m₀), sachant l'assuré en incapacité à m₀, vaut f(x, m) / l(x, m₀). Cette conversion suppose le lien des cohortes (§ 4.3).
- **Âge entier** selon `conventions$age` : aucune interpolation entre lignes, qui construirait des valeurs (ADR 0009, point 1). Les lignes « 23 ans ou moins », « 20 ans ou moins » et « 30 ans ou moins » couvrent tous les âges inférieurs. *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête)*
- **Ancienneté hors de la table** (m > 36 en incapacité ; au-delà de la dernière cellule non vide de 600-2) : point hors axes, traité selon `hors_axes` du plan (#107). L'ancienneté n'est jamais extrapolée. *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête)*
- **Fraction de pas** : la règle unique `.survie_effet()` (ADR 0014, point 17) s'applique au pas de la table, `mois` pour 600-3 et 600-4, `an` pour 600-2, sous `conventions$repartition_annee` (`uniforme` ou `force_constante`). **600-2 se lit au pas annuel**, comme une table de mortalité : aucune valeur mensuelle n'est construite. Le risque r4 de la fiche est ainsi levé sans ADR (*avis* ; c'est l'architecte qui juge, § 16).
- **Jonction des deux blocs de 600-2** (n = 20 → 21 ; la ligne « 30 ans ou moins » d'un côté, les lignes par âge de l'autre) : continuité à confirmer sur le rendu par `regulatory`, sans recopier de valeur (§ 16, R-AT2).

### 4.3 Lien des cohortes de 600-3 et de 600-4 (question 4 de 0r)

0r établit que le texte ne dit pas que l'effectif originel de 600-4 est la cohorte de 600-3. Les deux tableaux portent pourtant le même effectif de 10 000 à l'arrêt, pour un âge à l'arrêt donné.

**Convention proposée pour 0b-2** : une entrée déclarée du plan, à valeur fermée unique en v1, « 600-4 rapporté à la cohorte originelle de 600-3 ». La fiche de calcul la restitue.

Elle s'accompagne d'un **contrôle de cohérence à l'import** : pour tout x et tout m de 0 à 35, f(x, m) ≤ l(x, m) − l(x, m + 1). Le passage d'un mois ne peut excéder les sorties de ce mois. C'est une condition **nécessaire** du lien, non suffisante. Une violation est un signalement, non un refus, avec une ligne d'indicateur par (x, m) fautif. Ce contrôle est un script, exécutable sur une loi importée sans qu'aucune valeur n'entre dans le dépôt.

**Masse résiduelle au terme** : si l(x, 36) > 0, quel est le sort des incapables encore présents à 36 mois, si 600-4 ne les compte pas au mois 35 ? Seul le recueil permet de le savoir (R-AT1). Le traitement, sous forme d'hypothèse déclarée de part reconnue invalide au terme, relève de la spécification de B5b, non de 0d-1.

### 4.4 Colonnes du dictionnaire lues (M10)

| Objet | Colonnes |
|---|---|
| Sinistre | `sinistres` : `id_sinistre`, `id_assure`, `nature_sinistre` (`arret_travail`), `date_survenance` (premier jour d'arrêt, avant franchise), `date_declaration`, `date_saisie` |
| États | `evenements` : `type_evenement` (`entree_incapacite`, `entree_invalidite`, `passage_invalidite`, `changement_categorie`, `sortie`, `rechute`), `date_effet`, `categorie_invalidite`, `motif`, `justificatif` ; `types_evenements.csv`, ordres 1 à 6 |
| Service | `evenements` : `ouverture_service`, `modification_montant`, `suspension`, `reprise_service`, `fin_service`, `montant` (€ par jour pour l'incapacité, € par an pour une rente), `montant_securite_sociale` (facultatif), `id_rente` |
| Garantie | `garanties_souscrites` : `code_garantie`, `type_franchise`, `regle_complement`, `periodicite_prestation`, `terme_prestation`, `date_effet`, `date_fin`, `maintien_deces`, `taux_technique_tarif` ; `parametres` : `franchise_jours`, `taux_indemnite`, `duree_max_jours`, `delai_rechute_jours`, `age_fin_service`, `taux_rente` par `categorie_invalidite` |
| Assiette, personne | `affiliations` : `salaire_reference`, `date_debut`, `date_fin`, `type_affiliation` ; `assures` : `date_naissance`, `sexe` |
| Paiements | `prestations` : `type_prestation` (`indemnite_journaliere`, `arrerage`), `debut_periode`, `fin_periode`, `montant`, `date_reglement` ; `rentes` : `id_rente`, `id_dossier` (`id_membre` manquant pour l'invalidité) ; `dossiers` |
| Défauts lus | D02a, D02b, D03a, D03c, **D03e** (catégorie manquante), D03f, D05, D06, D07b, **D08** (rechute en nouveau sinistre), D09, D10a, D10b, **D10d** (passage sans garantie invalidité), D11a, **D12** (suite d'états impossible) |

**Aucune version nouvelle du dictionnaire n'est nécessaire en B5**, B5b ni B5d (*vérifié* : toutes les colonnes ci-dessus existent en `1.6`). **B5c en demande une** si D-AT7 (a) est retenue (#166).

Une ambiguïté est relevée : l'origine de `duree_max_jours` (survenance ou fin de franchise) n'est pas dite par le dictionnaire, alors que le simulateur compte depuis la survenance (M3). C'est une convention du plan à fixer en 0b-2, sans changement du dictionnaire.

## 5. Recensement poste par poste

### 5.1 AT1 — Indemnités journalières en cours

**Rattachement.** Comptes sociaux : PSAP de l'arrêt de travail, composante de 143-12, 1. (établi 0r), au taux retenu, avec l'indicateur du plafond de 143-12, 2. (#344), un dépassement étant signalé ; chargement de 143-11. Mutuelles et institutions de prévoyance : par 111-1 et 330-4 (interprétation 0r). Solvabilité II : renvoi à B7 (§ 9).

**Population.** Les sinistres `arret_travail` en état `incapacite` à l'arrêté, selon l'automate étendu (#170), dont le dossier `incapacite` est couvert.

Deux situations sont restituées à part, dans un même poste :
- **(S1)** service ouvert : montant en vigueur lu dans `ouverture_service` et `modification_montant` ;
- **(S2)** service non ouvert : arrêt en franchise ou instruction pendante. Montant reconstitué : `taux_indemnite` × `salaire_reference` ramené au jour selon la convention du plan, diminué, sous `deduction_securite_sociale`, de `montant_securite_sociale` s'il est connu, sinon d'une part déclarée (jugement d'expert). En `-08`, **3 des 8 arrêts en incapacité** sont en S2 (M2).

La frontière avec les tardifs pour un arrêt **déclaré** en franchise fait l'objet de **D-AT1** : le dictionnaire le dit « tardif de la garantie ».

| Méthode | Statut | Ce qu'elle calcule | Conditions d'usage | Statut ; incertitude |
|---|---|---|---|---|
| `vap_indemnites_journalieres` | **recommandée** (deux référentiels) | Pour le sinistre i (âge à l'arrêt xᵢ, ancienneté mᵢ à l'arrêté A, indemnité jᵢ en vigueur) : somme, sur les termes de la périodicité de prestation compris entre max(A, fin de la dernière période payée, survenance + franchise) et Tᵢ = min(fin déterministe par `duree_max_jours`, date d'atteinte de `age_fin_service`), de jᵢ × (jours de présence espérés du terme) × facteur de revalorisation × actualisation, plus les frais (AT9). Les **jours de présence espérés** se calculent sous l(xᵢ, ·) / l(xᵢ, mᵢ) **au prorata des jours** : sous `uniforme`, un terme d'un mois de probabilité de sortie q vaut n × (1 − q/2), forme close exacte. Termes **échus non payés** : nominaux, dans le poste (même rattachement). Rechute : § 5.5. Noyau `vap_rente()` (branche `maintien`, pas `mois`), adaptateur propre aux indemnités. | Loi déclarée par usage (`maintien_incapacite`) : 600-3 ou loi certifiée, d'expérience en meilleure estimation. Revalorisation future déclarée. Taux déclaré. Conventions déclarées : origine de `duree_max_jours`, mois (calendaire ou 30,4375 jours), jours par an pour l'indemnité, `type_franchise`. | **Exact** sous les hypothèses (ADR 0014, point 19, deuxième cas : un flux payé tant que l'état dure ne dépend pas de la cause de sortie) ; S2 sous déduction de la sécurité sociale reconstituée : **jugement d'expert** (abaissement par l'adaptateur). Aléa de processus **exact** : un seul temps de sortie T, donc E[V²] = Σₖ cₖvₖSₖ(cₖvₖ + 2Σ_{j<k} cⱼvⱼ), avec Sₖ = P(T > tₖ). Erreur de modèle par sensibilités (loi, conventions). Aucune erreur d'estimation propre : la table est une entrée, son erreur d'estimation est amont et se porte par sa provenance. |
| `vap_monte_carlo` | **témoin** facultatif | Trajectoires simulées sous la loi déclarée. | Graine. | Constat de simulation ; l'écart est une erreur de simulation. |
| `chain_ladder_paiements` (arrêt de travail) | **témoin** (B5d, avec le triangle) | Charge ultime des paiements, comparée à AT1 + AT2 + AT3 + AT4 + AT6. | Volume ; cadences stables. | Écartée comme option : remplace des engagements connus par une moyenne ; queue longue (rentes jusqu'à la retraite) hors de dix ans d'historique. |
| Durée résiduelle moyenne × indemnité | **écartée** | — | — | Égale à la méthode recommandée à taux nul, au prorata près ; aucun gain. |
| Provision forfaitaire (n mois d'indemnités) | **écartée** | — | — | Sans fondement dans la loi déclarée. |

**Pourquoi le prorata de présence importe** (calcul exact sur la loi vraie de `-08`, mois 3 : q = 0,195 + 0,002 = 0,197 ; M3). Payer le terme seulement si l'assuré est présent à l'échéance donne 1 − q = 0,803. Le prorata donne 1 − q/2 = 0,9015, soit +12 %. La convention « arrérage dû si présent à l'échéance » sous-estime donc les indemnités, qui sont dues au jour.

Le noyau doit offrir le prorata de présence comme règle de flux, à fixer à l'**annotation du rang 0 de l'ADR 0014** (point 21, lettre du « prorata d'un terme »). Cette règle sert aussi aux arrérages d'invalidité si le contrat les proratise au décès.

**Exemple** (M6 ; observation, non constat). Pour SI0166, les indemnités futures espérées sous la loi vraie sont d'environ 18 864 € à taux nul. La réalisation de `verite/flux_futurs.csv` est de 26 837 €, dont environ un mois échu non payé : c'est un seul tirage, et l'écart relève de l'aléa de processus. Le cas montre aussi que les termes échus non payés appartiennent au poste.

**Code de méthode.** Je propose un code distinct de `vap_rente`, sur le précédent de `vap_rente_reconstituee` (B4b) : un adaptateur distinct appelle le même noyau. L'adaptateur des indemnités lit le dossier et ses événements, non une ligne de `rentes`. Le contrat « catalogue » est touché. Forme à arrêter par l'architecte à l'annotation du rang 0 (A-AT1).

### 5.2 AT2 — Provision d'invalidité en attente

**Rattachement.** PSAP, 143-12, 1. (« majorées des provisions dites pour rentes en attente », établi 0r) ; règle de taux et chargement comme AT1. Nom employé : `CONTEXT.md`, G17.

**Population.** Tout sinistre en incapacité à l'arrêté, S1 et S2, arrêts en franchise compris (sous D-AT1 (a)).

| Méthode | Statut | Ce qu'elle calcule | Conditions d'usage | Statut ; incertitude |
|---|---|---|---|---|
| `passage_pondere` | **recommandée** | Pour chaque mois de passage m ≥ mᵢ : une **rente d'invalidité fictive** qui commence à la date de passage du mois m (convention déclarée : début ou milieu du mois), d'âge à l'entrée yₘ et d'ancienneté nulle, au montant `taux_rente`[catégorie] × `salaire_reference` (catégorie selon une répartition déclarée), valorisée par le noyau sous 600-2 jusqu'à `age_fin_service`, puis **pondérée** par wₘ = f(xᵢ, m) / l(xᵢ, mᵢ) avec `.ponderer_lignes()` (M1125 : un poids scalaire par unité fictive). Somme sur m. | 600-3, 600-4 et 600-2 déclarées ; convention du lien des cohortes (§ 4.3) ; répartition par catégorie déclarée sans défaut ; date de passage dans le mois ; masse au terme (§ 4.3, en B5b). | **Jugement d'expert** : 600-3 couvre déjà la sortie par passage que porte 600-4 (ADR 0014, Q-A4, précision 1 : troisième cas) et le lien des cohortes n'est pas écrit dans le texte. Alternative : D-AT2 (b). Aléa de processus **exact** par mélange fini : E[V²] = Σₘ wₘ E[Vₘ²]. Sensibilités : catégorie, date dans le mois, convention de cohorte. |
| `vap_monte_carlo` | **témoin** facultatif | — | Graine. | Constat de simulation. |
| Passage concentré au terme | **écartée** | P(présent au terme) × valeur au terme | — | Ignore les passages antérieurs. |
| Probabilité globale × valeur à une date moyenne | **écartée** | — | — | Approximation, alors que la forme exacte est disponible. |
| Solveur semi-markovien général (Haberman et Pitacco, 1999) | **écartée** | — | — | Le mélange par mois de passage est exact pour une loi mensuelle et reste dans les tranches (ADR 0014, options écartées). |

**Interface.** Aucune pondération dépendante du temps n'entre dans le noyau : une unité fictive par mois de passage porte un poids scalaire. C'est la lecture « tranches ouvertes à des dates futures, pondérées par la loi de passage » de l'ADR 0014, point 31. **Aucun ADR nouveau** n'est nécessaire selon moi (critère P5 (ii) de la fiche non atteint). L'annotation de B4b (« seule une pondération dépendante du temps […] rouvrira ») se lit ainsi.

**Exemple** (M6, loi vraie, observation). Pour SI0166, P(passage avant le terme) = 0,051 et P(passage au terme) = 0,371. Sous cette loi, l'invalidité en attente est dominée par la masse au terme : une méthode qui l'oublierait serait gravement en défaut. D'où le point R-AT1 sur 600-4.

**Variance de la somme.** AT1 et AT2 sont corrélés négativement (le passage arrête les indemnités). La variance de leur somme n'est pas la somme de leurs variances. Une restitution par sinistre, AT1 + AT2 ensemble, est exacte par le même mélange. Forme à fixer avec #332 (§ 13).

### 5.3 AT3 — Rentes d'invalidité en service

**Rattachement.** PSAP (interprétation 3, décision du 07/11/2026) ; 143-12, 1., 2e point ; 143-11. **Aucune table de mortalité n'est prescrite par 143-12** (0r) : la loi 600-2 porte le maintien.

| Méthode | Statut | Ce qu'elle calcule | Conditions d'usage | Statut ; incertitude |
|---|---|---|---|---|
| `vap_rente` | **recommandée** (même code et même noyau que P5, ADR 0005, point 3) | Rente de l'assuré (ligne `rentes` sans `id_membre`) : montant en vigueur (`ouverture_service`, `modification_montant`, `changement_categorie`), à partir de la fin de la dernière période payée ; `date_entree_etat` = date de `passage_invalidite` ou d'`entree_invalidite` ; axe `age` à l'entrée ; fin déterministe à `age_fin_service` ; échus non payés dans le poste. | 600-2 (ou loi certifiée) ; revalorisation future déclarée ; aucun changement de catégorie futur (hypothèse déclarée, restituée). | **Exact** (point 19, deuxième cas). Aléa exact (second moment, #332). Sensibilités. |
| 600-2 composée avec une table de mortalité (TD 88-90 ou autre) | **écartée** | — | — | **Double compte** du décès, déjà dans 600-2 (Q-A4, précision 1). 600-5 ne relève que de 143-2 (0r). |
| `vap_monte_carlo` | témoin facultatif | — | — | — |

**Limite.** Un `age_fin_service` contractuel supérieur à la borne de la table (âge atteint voisin de 62 ans) produit des points hors axes, traités selon `hors_axes` du plan, jamais extrapolés. *(erratum du 16/12/2026, #378 : voir l'annotation d'en-tête)*

### 5.4 AT4 — Rentes d'invalidité à constituer

**Population.** Sinistre portant `passage_invalidite` ou `entree_invalidite` au plus tard à l'arrêté, sans `ouverture_service` d'invalidité, ou sans dossier ni ligne `rentes` (D10d si la garantie manque).

| Méthode | Statut | Ce qu'elle calcule | Conditions d'usage | Statut ; incertitude |
|---|---|---|---|---|
| `vap_rente_reconstituee` | **recommandée** (implémentation de B4b réemployée, **sans seconde écriture**) | Montant `taux_rente`[catégorie] × `salaire_reference` de l'affiliation qui couvre la survenance de l'arrêt ; début à la date de passage ; arrérages échus depuis compris (même rattachement) ; noyau sous 600-2. | Catégorie lue ; si elle manque (D03e), hypothèse déclarée (point prudent des comptes sociaux : catégorie au taux le plus élevé ; central en meilleure estimation). | Exact si la catégorie et l'assiette sont connues ; jugement d'expert sinon. |

**Duplication à surveiller.** La reconstitution de B4b lit un `taux_rente` à paliers d'âge ; l'invalidité le lit par catégorie (`parametres.categorie_invalidite`). Il faut paramétrer la même fonction, non en écrire une seconde (ADR 0005, point 3).

### 5.5 AT5 — Passage, rechute, franchise, complément de la sécurité sociale

- **Le passage n'est pas un poste.** C'est la transition `incapacite` → `invalidite`. À l'arrêté, un sinistre est en incapacité (AT1 + AT2) ou en invalidité (AT3 ou AT4), jamais dans les deux, ce qui est la garantie contre le double compte. Le contrôle de cohérence de 600-4 est décrit au § 4.3. Un passage après 36 mois ou au-delà du domaine de 600-4 est un point hors axes.
- **Rechute avant l'arrêté** (événement `rechute`) : l'automate rend l'état antérieur. **Ancienneté** : depuis la survenance d'origine, interruption comprise. C'est la lettre de 600-3, « mois écoulés depuis l'arrêt de travail » ; convention déclarée en 0b-2. Pas de nouvelle franchise dans le délai (convention ; `type_franchise` = `discontinue` : limite déclarée en v1, faute du cumul des jours dans la base).
- **Rechute après l'arrêté** d'un sinistre clos par `reprise_travail` : **D-AT9**. Recommandé : non provisionnée en v1, limite restituée, mesurée au réalisé / attendu (E2.22). Une probabilité de rechute rouvrirait un état quitté puis retrouvé, donc un ADR (fiche, P5). En `-08`, aucune rechute (M1) : le simulateur reprend l'activité 60 jours au moins après une reprise, avec `delai_rechute_jours` = 60 et un délai strict (M9). La rechute ne se teste donc que sur base construite (#170).
- **`regle_complement`** : sans effet quand le montant est lu dans la base ; sous `deduction_securite_sociale`, il n'agit que sur les montants reconstitués (AT1 S2, AT2, AT4, AT6), par une hypothèse déclarée sur la part de la sécurité sociale (jugement d'expert ; aucun texte de la sécurité sociale n'est cité ici, à établir par `regulatory` si une valeur de référence est proposée).

### 5.6 AT6 — Tardifs de l'arrêt de travail, passage futur compris

**Rattachement.** PSAP, sous-compte des tardifs du compte 332 (ANC 333-4, 0r ; entreprises établi, mutuelles et institutions de prévoyance incertain) ; 143-10 (« estimation du coût des sinistres survenus mais non déclarés ») ; règle de taux : D-AT4.

| Méthode | Statut | Ce qu'elle calcule | Conditions d'usage | Statut ; incertitude |
|---|---|---|---|---|
| `chain_ladder_nombres` (nombre) | **recommandée** (implémentation de P4, `.GARANTIES_TRIANGLE` étendu à `arret_travail`) | Arrêts non déclarés, par survenance × délai de déclaration. | Volume ; délais stables ; frontière de D-AT1 appliquée au triangle. | Exact (estimateur) ; Mack en approximation. |
| `bornhuetter_ferguson_nombres` (nombre) | **recommandée** pour les survenances récentes | A priori = exposition × incidence d'entrée en incapacité (table en entrée, E2.7). | Format de nature `incidence` requis (#283, ou issue sœur) ; exposition reconstituée des affiliations. | Jugement d'expert (a priori). |
| `cape_cod_nombres`, `benktander_nombres` | alternatives | Comme P4. | — | Comme P4. |
| `vap_moyenne_arret` (coût) | **recommandée** | Coût d'un arrêt survenu non déclaré, valorisé à l'arrêté : indemnités depuis la fin de la franchise (part échue nominale) + AT2, sous le plan courant, en moyenne sur les arrêts récents **transposés** à la date de survenance conventionnelle (précédent de M1161 ; une seule implémentation des services de fenêtre). | Volume ; segment homogène ; dépend d'AT2 (B5b). | Exact (moyenne) ; erreur d'estimation ; le produit est une approximation. |
| `cout_arret_type` (coût) | alternative | Arrêt type à l'âge moyen, sous les lois depuis m = 0. | Faible volume. | Jugement d'expert. |
| `chain_ladder_paiements`, `bootstrap_poisson_surdisperse` | témoins | — | — | Queue longue : témoin seulement. |

**Volume.** `-08` ne contient **aucun tardif vrai** (M5 : délai moyen de déclaration de 20 jours, arrêté = extraction). AT6 n'y est ni testable ni mesurable : il faut un jeu propre à B5d.

**Triangle des paiements (B3c (4)).** Il n'est retenu que comme témoin. **D-AT10** : retirer la dépendance conditionnelle de B5d envers B3c (4).

### 5.7 Meilleure estimation des postes AT1 à AT6

Mêmes méthodes, hypothèses réalistes : § 9.

## 6. AT7 — Maintien de la garantie décès ; #106, #166, #14 point 4

### 6.1 Méthodes

**Rattachement.** Provision mathématique vie de référence (R343-3, 1° ; taux ≤ taux du tarif, ANC 142-3 ; A132-1 ; CSS A932-3-1 pour les institutions de prévoyance) ; option `rattachement` = PSAP de l'arrêt de travail (règle de 143-12, chargement de 143-11) (M82). Frais : R343-3, 1° sous la référence, 143-11 sous l'option.

**Population.** Les assurés dont un sinistre `arret_travail` est en incapacité ou en invalidité à l'arrêté, et dont la garantie `deces` collective porte `maintien_deces` = `TRUE`. Portée selon I3 (§ 6.2) ; arrêts gérés ailleurs selon #166 (§ 6.4).

| Méthode | Statut | Ce qu'elle calcule | Conditions d'usage | Statut ; incertitude |
|---|---|---|---|---|
| `maintien_deces_decompose` | **recommandée** (E2.15) | Somme, jusqu'au premier de `age_fin_garantie` et de la fin des états d'arrêt, du capital × P(encore en arrêt au début du pas) × part du décès dans les sorties du pas × actualisation. Le chemin est complet : incapacité sous 600-3, passage sous 600-4, invalidité sous 600-2. La part du décès est une **décomposition déclarée** : table de mortalité × coefficient de surmortalité, par état, **plafonnée par les sorties de la loi de maintien** (signalement si le plafond joue). Capital reconstitué par la règle de P1 (une implémentation : `taux_capital` × `salaire_reference` de l'affiliation à la date de l'arrêt, majorations sous la structure familiale par défaut, E2.20). | Décomposition déclarée par usage et par cause, sans défaut, sinon `plan_incomplet` (ADR 0014, Q-A4, précision 3) ; table et surmortalité déclarées ; revalorisation du capital déclarée ; `taux_technique_tarif` (D03h). | **Jugement d'expert** (troisième cas). Aléa exact (variable de Bernoulli du décès, mélange fini). Sensibilité principale : coefficient de surmortalité. |
| `temporaire_deces_arret` | alternative (point prudent) | Valeur actuelle du capital sous table × surmortalité seule, jusqu'à `age_fin_garantie`, **sans reprise** : la personne est tenue en arrêt jusqu'au terme. *Amendé le 22/12/2026 (M1379) : jusqu'au premier de `age_fin_garantie` et du terme de l'arrêt.* | Faible information sur les lois de maintien. | Jugement d'expert ; majorant de la recommandée sous la même mortalité. |
| `vap_monte_carlo` | témoin facultatif | — | — | — |
| Provision au seul titre des contrats résiliés | **non une méthode** | filtre de population sous I3 (b) | — | Voir § 6.2. |

**Frontières.**
- Un décès survenu au plus tard à l'arrêté relève de P1 ou de P4 ; un décès postérieur relève du maintien.
- Sur la période en cours, recouvrement avec la provision au prorata de P3 collectif (`prorata_cotisation`) : un double compte partiel est possible. À traiter en 0b-2 de B5c, avec deux options : début du maintien à l'arrêté (recommandé) ou à la fin de la période couverte.
- Les rentes de conjoint et d'éducation et le double effet ouverts par un décès en maintien relèvent de **D-AT8**.

### 6.2 Avis sur I1, I2 et I3 (#14, point 4 ; `regulatory` décrit, `actuary` éclaire, le mainteneur tranche)

- **I1 (conjonction « et »)** : avis **(a)**, cumul au niveau du régime. Motifs : l'arrêt du 21/09/2023, § 8 (« y compris lorsque les garanties incapacité de travail et invalidité ont été souscrites […] auprès d'un autre assureur », lu directement en 0r) écarte (b) ; le moteur lit la clause par `maintien_deces`, qui reste la donnée opérante. **Effet sur le calcul : nul.** Effet sur #106 : le contrôle reste un signalement présomptif, condition suffisante seulement (§ 6.3).
- **I2 (portabilité)** : **sans portée** sur le calcul (avis conforme à 0r). Un assuré en portabilité en arrêt est dans la population dès que sa garantie `deces` porte la clause (L911-8, 3°). Lecture (b), plus littérale, acceptable.
- **I3 (« Cet engagement »)** : avis **(a)**, tous les arrêts en cours. Motifs actuariels, en plus des motifs de texte de 0r (« à tout moment » ; parallèle de l'art. 7, al. 2 ; arrêt, § 7) :
  1. l'engagement naît à l'arrêt et la résiliation ne peut l'éteindre. Le provisionner seulement après la résiliation ferait sauter la provision, à la date de résiliation, pour un risque inchangé ;
  2. la lecture (b) rend la provision dépendante d'un événement de gestion (la résiliation) qui ne change pas le flux attendu ;
  3. *mesure (M8)* : sous (b), la population de `-08` est **vide**, car aucun contrat qui porte l'arrêt de travail n'est résilié ; sous (a), elle compte les 9 arrêts en cours dès que la clause est à `TRUE`. L'effet de l'interprétation n'est donc pas marginal.

  `CONTEXT.md:37` est à reformuler après décision.

### 6.3 #106 — contrôle de cohérence de `maintien_deces`

- **Forme recommandée** : une **ligne d'indicateur du poste** `maintien_garantie_deces`, de code proposé `maintien_deces_presume`. Signalement seul. Aucun défaut nouveau : la liste D01 à D14 est fermée, et un défaut ou un contrôle nouveau du dictionnaire demanderait une version de celui-ci.
- **Portée** : garantie `deces` collective à `maintien_deces` = `FALSE` dont le contrat porte, dans la version en vigueur à l'arrêté, `incapacite` **et** `invalidite`. Sous I1 (a), c'est une présomption par condition suffisante ; la condition de l'art. 2 n'est pas lisible dans la base (0r ; #106).
- **Effet sur les couples** : aucun pour les quinze couples existants, dont aucun plan ne déclare ce poste (*hypothèse* à mesurer en B5c). *Mesure* : en `-08`, l'indicateur se lèverait pour les **6** garanties `deces` collectives (M8).
- **Base de test** : à `maintien_deces` = `TRUE`, avec `taux_technique_tarif` renseigné (Q14 du projet `1.6`, option (a)). Les quatre jeux portent `FALSE` ou `NA` (M1).
- **Branche du code** : B5c.

### 6.4 #166 — arrêt géré ailleurs (sous-cas du maintien de D11a)

L'arrêt de 2023 (§ 8, lu directement) confirme le besoin. **D-AT7** :
- **(a), recommandée** : l'arrêt est enregistré comme sinistre `arret_travail` avec ses événements d'état, sans dossier `incapacite` ni `invalidite`, et une colonne logique nouvelle de `sinistres` (nom proposé : `arret_gere_ailleurs`) le déclare. C'est une version du dictionnaire en B5c. Le sous-cas du maintien de D11a lit cette colonne. Elle absente, le comportement de `1.6` est inchangé, plus un signalement, conformément au critère de #166.
- **(b)** : aucune donnée ; une hypothèse déclarée du plan pour D11a (décès hors couverture sans arrêt connu sur un contrat à clause : `conserver` ou `exclure`). C'est plus pauvre : sans les états d'arrêt, la population du maintien reste inconnue.

**Branche du code** : B5c.

## 7. AT8 — Portabilité (question 2 de 0r)

- **Aucun poste propre**, conformément à E1.5 (décidé). Les sinistres survenus en portabilité entrent dans les postes de leur garantie : AT1 à AT7, P1 à P7.
- *Mesure (M7)* : la couverture lue par le moteur ne distingue pas `type_affiliation` (aucune occurrence de `portabilite` dans `R/`). L'inclusion vaut donc sans code. Aucun jeu ne contient d'affiliation en portabilité : un cas est à ajouter sur base construite (B5c).
- **Risque futur couvert gratuitement** :
  - en **meilleure estimation**, il relève de la famille **`risque_en_cours`**, dans les limites du contrat (règlement délégué, art. 18) : B6 (4) et B7 (3) ;
  - en **comptes sociaux**, aucun texte de provision propre (0r, « non sourcé »). Le coût se porte par les règles comptables existantes : PREC des garanties non vie (R343-7, 3° ; 143-7) et provision au prorata de P3 collectif pour le décès. *Interprétation*, aucune provision nouvelle.
- **Répartition** : D-AT6. Rien à coder en B5c au-delà d'un test d'inclusion ; le risque futur en B6 et B7.

## 8. AT9 — Frais de gestion

| Méthode | Statut | Calcul | Statut |
|---|---|---|---|
| flux de frais proportionnel aux prestations futures (`taux_chargement_psap` par poste) | **recommandée** | Lignes `frais` de l'échéancier du noyau, comme pour les arrérages échus de B4 (ADR 0014, point 24) | Jugement d'expert (taux déclaré) ; exact sous le taux |
| frais fixes par dossier et par période de gestion | alternative | Montant déclaré × durée probable de gestion | Jugement d'expert ; type de frais nouveau |
| ratio comptable de frais | écartée | — | Aucune donnée de frais dans la base |

**Maintien sous provision mathématique vie** : frais futurs de gestion au niveau des chargements de gestion tarifaires (R343-3, 1°, recensement décès-rentes, § 3.5).

**143-11** (texte lu en 0r) vaut pour les postes de la section 4 : AT1 à AT4 et AT6.

## 9. Meilleure estimation (renvoi à B7)

Mêmes méthodes, hypothèses réalistes, tableau de passage (E2.17). Lignes propres :
- **lois** : 600-x → lois d'expérience importées (certifiées ou non) ;
- **taux** : plafond de 143-12 → courbe EIOPA sans correction pour volatilité ;
- **décomposition du décès** (maintien) : prudente → centrale ;
- **catégorie, part de la sécurité sociale, date de passage** : points prudents → centraux ;
- **frais** : 143-11 → art. 31 du règlement délégué ;
- **rechute** : 0 → centrale (si un modèle est retenu en B7) ;
- **portabilité et limites du contrat** : risque en cours.

Lignes d'activité : à établir par `regulatory` en B7. Pistes à vérifier, non citées comme établies : protection du revenu pour les indemnités ; rentes découlant de contrats non vie liées à la santé pour l'invalidité ; ligne 32 pour le maintien.

## 10. Témoins et constats de simulation (E2.23)

| Poste | Provision vraie | Test | État des jeux |
|---|---|---|---|
| AT1 | E[indemnités futures \| état vrai à l'arrêté], sous la loi vraie (par cause, pas de 30 jours) | **Recoupement** sous une loi fictive égale à la loi vraie, écrite au format natif constant en âge (jugement de forme, P0.3), où les écarts viennent des conventions (pas de 30 jours ou mois ; jours par an ; terme de 1 095 jours, ou 36,5 pas de 30 jours, face à un format de 36 mois). **Constat** de biais sur N jeux retirés sous la même loi, et couverture des indemnités réalisées par ± z·σ exact. N se fixe en 0b-2 sur un pilote, avec région d'acceptation, fausse alarme et puissance comme au recensement décès-rentes, § 6. **Erreur de modèle** : loi du plan dépendante de l'âge face à la loi vraie. | `-08` : 8 sinistres en incapacité à l'arrêté (M2), trop peu pour un constat sur un jeu |
| AT2, AT3, AT4 | idem, avec le passage au terme | idem | `-08` : 1 invalide en cours, 3 passages en dix ans (M1, M2) : **jeu nouveau en B5b** (r1 confirmé) |
| AT6 | arrêts non déclarés × coût vrai | comme P4 | `-08` : **0 tardif** (M5) : jeu propre en B5d (délais de déclaration plus longs) |
| AT7 | capital × P(décès en arrêt) vraie | biais ; base à `maintien_deces` = `TRUE` | aucun jeu (M1) : B5c |

**Loi vraie au format natif** : la masse de passage au terme (jour 1 095) tombe hors du domaine des mois 0 à 35 de 600-4. Il faut une convention d'écriture en 0b-2 (rattacher cette masse au mois 35, ou au mois 36 sous une masse au terme, § 4.3).

## 11. Contre-vérification hors CI et recoupements

- **Chaîne de Markov à états élargis** (état × ancienneté en mois, âge à l'entrée fixé) en R base, script hors CI : probabilités d'occupation par produits de matrices, chemin indépendant du noyau pour AT1, AT2 et AT7 (lois fictives).
- `markovchain` ou `msm` en option, sans Java (dépendances à relire avant emploi ; non relues ce jour).
- `ChainLadder` pour AT6 (comme P4).
- **En CI** : égalité « somme des unités fictives de `passage_pondere` = calcul direct par la chaîne élargie » sur base construite ; identité AT1 + AT2 face à la même chaîne.

## 12. Catalogue proposé (formes des ADR 0005 et 0010 ; à arrêter par l'architecte)

`garanties.csv` :
```csv
code_garantie,famille_garanties,jalon
incapacite,arret_travail,v1
invalidite,arret_travail,v1
```

`etats.csv` (état `deces` existant réemployé ; la catégorie est un attribut du montant, non un état, puisque 600-2 ne la distingue pas) :
```csv
etat,individu,absorbant,description
incapacite,assure,FALSE,Arrêt de travail en incapacité temporaire, franchise comprise
invalidite,assure,FALSE,Invalidité reconnue (catégorie portée par le montant de la rente)
clos,assure,TRUE,Arrêt terminé sans décès (reprise, fin de droits, sans suite, refus) ; rechute après l'arrêté non modélisée en v1 (D-AT9)
retraite,assure,TRUE,Fin de l'arrêt à la retraite (fin déterministe à age_fin_service, hors transitions)
```

`transitions.csv` (une loi de maintien non décomposée portée par plusieurs transitions : ADR 0014, Q-A4, précision 2) :
```csv
depuis,vers,usage,pas,axes,decomposition
actif,incapacite,incidence_incapacite,an,age,facultative ; a priori de Bornhuetter-Ferguson (B5d), risque en cours (B6, B7)
incapacite,clos,maintien_incapacite,mois,age;anciennete,
incapacite,deces,maintien_incapacite,mois,age;anciennete,
incapacite,invalidite,maintien_incapacite,mois,age;anciennete,
invalidite,clos,maintien_invalidite,an,age;anciennete,
invalidite,deces,maintien_invalidite,an,age;anciennete,
```
**Point de forme (A-AT2)** : la part de la cause `invalidite` dans `maintien_incapacite` est donnée par une **table** (`passage_invalidite`, 600-4), non par une valeur déclarée. Il faut un lien structuré « part de cause donnée par un usage », non une règle dans le texte de `decomposition` (ADR 0014, options écartées). La part du décès (B5c) est, elle, déclarée.

`flux.csv` (type `rente_periodique` réemployé, sous réserve du prorata de présence, § 5.1) :
```csv
code_garantie,flux,type_flux,etat_payeur,parametres
incapacite,indemnite,rente_periodique,incapacite,franchise_jours;taux_indemnite;duree_max_jours;delai_rechute_jours;age_fin_service
invalidite,arrerage,rente_periodique,invalidite,taux_rente;age_fin_service
```

`usages_tables.csv` :
```csv
code_garantie,usage,nature,axes,absence_admise
incapacite,maintien_incapacite,maintien,age;anciennete,FALSE
incapacite,passage_invalidite,passage,age;anciennete,FALSE
incapacite,incidence_incapacite,incidence,age,TRUE
invalidite,maintien_invalidite,maintien,age;anciennete,FALSE
deces,mortalite_arret_travail,mortalite,age,FALSE
```
La dernière ligne sert à B5c : décomposition du décès, avec un coefficient de surmortalité déclaré au plan.

`postes.csv` (valeur nouvelle `psap_arret_travail`, nom de M82 ; une ligne de CSV, P0.11) :
```csv
code_garantie,poste,famille,unite,composantes,regle_combinaison,provision_comptes_sociaux,meilleure_estimation,methodes,temoins
incapacite,indemnites_journalieres_en_cours,engagement,dossiers,,,psap_arret_travail,TRUE,vap_indemnites_journalieres,
incapacite,invalidite_en_attente,engagement,dossiers,,,psap_arret_travail,TRUE,passage_pondere,
invalidite,rentes_en_service,engagement,dossiers,,,psap_arret_travail,TRUE,vap_rente,
invalidite,rentes_a_constituer,engagement,dossiers,,,psap_arret_travail,TRUE,vap_rente_reconstituee,
incapacite,tardifs,combinaison,survenances,nombre:triangle;cout_moyen:engagement,produit,psap_arret_travail,TRUE,nombre:chain_ladder_nombres;nombre:bornhuetter_ferguson_nombres;cout_moyen:vap_moyenne_arret;cout_moyen:cout_arret_type,
deces,maintien_garantie_deces,engagement,<unite>,,,provision_mathematique_vie,TRUE,maintien_deces_decompose;temporaire_deces_arret,
```
Précisions :
- **Pas de poste `arrerages_echus` pour l'invalidité** : même rattachement, donc les échus restent dans le poste (précédent de B4b).
- `<unite>` du maintien : un sinistre d'arrêt, unité nouvelle à fixer par l'architecte (A-AT3).
- Le rattachement du maintien varie avec l'option `rattachement` du plan (M82).
- Les tardifs à entrée directe en invalidité entrent dans le triangle des arrêts.

`liens.csv` :
```csv
garantie,garantie_liee,lien
invalidite,incapacite,passage
deces,incapacite,maintien_deces
deces,invalidite,maintien_deces
```

## 13. Découpe (P8) : confirmée, avec amendements

| Ligne | Contenu confirmé | Amendements proposés |
|---|---|---|
| **B5** | #342, #343, #344, #170, #345 (AT1) | (1) AT1 comprend les arrêts déclarés en franchise (D-AT1 (a)), la situation S2 et les échus non payés. (2) Le **prorata de présence** et la **forme du second moment** (#332, étendue au maintien : formule du § 5.1) sont écrits dans la même annotation de l'ADR 0014 au rang 0 (un seul amendement de l'interface). (3) #343 lit les trois formats ; le contrôle de cohérence 600-4 / 600-3 (§ 4.3) peut naître dans #343 (lecteur) ou en B5b (premier emploi) : préférence pour #343. (4) Frais (AT9) d'AT1 en B5. |
| **B5b** | AT2, AT3, AT4, code de #332, jeu nouveau | Masse au terme (R-AT1) ; paramétrage de `vap_rente_reconstituee` par catégorie, sans seconde implémentation. |
| **B5c** | AT7, #106 (indicateur), #166 (D-AT7), I1 à I3 appliquées | **Portabilité** : test d'inclusion seul ; risque futur gratuit **retiré vers B6 (4) et B7** (D-AT6). Version du dictionnaire si D-AT7 (a). Rentes et double effet maintenus : D-AT8. |
| **B5d** | AT6, sous-compte (I-6) | **Dépendance envers B3c (4) retirée** (D-AT10) ; **dépendance ajoutée** envers un format de nature `incidence` (#283 ou issue sœur) pour l'a priori de Bornhuetter-Ferguson ; jeu à tardifs. |

## 14. Réponses aux questions 1 à 4 de 0r

1. **Plafond de 143-12 pour les tardifs.** Oui, comme **indicateur** (D-AT4 (a)) : un arrêt survenu avant l'arrêté et en cours est économiquement « en cours » ; le coût d'un tardif se valorise sous le même plan que les sinistres connus ; deux taux pour un même flux selon que l'organisme le connaît ou non seraient incohérents. Cela reste une *interprétation* (0r) ; l'outil ne refuse rien (M62).
2. **Portabilité.** Aucun poste (E1.5). En meilleure estimation, famille `risque_en_cours`, B6 et B7. En comptes sociaux, aucune provision propre ; PREC et provision au prorata existantes (§ 7).
3. **Rentes d'invalidité.** 600-2 suffit : le flux est payé tant que l'état dure, le résultat est **exact** (point 19, deuxième cas). Aucune décomposition n'est nécessaire ; ajouter une table de mortalité **compterait deux fois** le décès. 600-4 ne concerne pas les invalides en service. Une décomposition n'est nécessaire que pour un flux qui dépend de la cause : maintien de la garantie décès (part déclarée, B5c), invalidité en attente (part donnée par 600-4) et réalisé / attendu loi par loi (E2.22, (iii)).
4. **Lien des cohortes.** Convention déclarée « 600-4 rapporté à la cohorte originelle de 600-3 », statut jugement d'expert (D-AT2), et contrôle f ≤ l(m) − l(m + 1) à l'import (§ 4.3).

## 15. Points de décision du mainteneur (0d-1)

| N° | Question | Options | Recommandation |
|---|---|---|---|
| **D-AT1** | Arrêt **déclaré** encore en franchise à l'arrêté | (a) AT1 et AT2, dossier par dossier (survie jusqu'à la fin de la franchise), ligne 89 de `colonnes.csv` annotée ; (b) tardifs, lettre du dictionnaire | **(a)** : sinistre connu, 143-12, 1. vise les « sinistres en cours » ; 3 des 8 arrêts en cours de `-08` (M2) |
| **D-AT2** | Statut de l'invalidité en attente | (a) `jugement_expert` (Q-A4, précision 1, M1042) ; (b) `exact` sous la convention de cohorte | **(a)** |
| **D-AT4** | Taux des tardifs (question 1) | (a) indicateur de 143-12 ; (b) aucun indicateur ; (c) tardifs non actualisés | **(a)** |
| **D-AT5** | #14, point 4 | I1 : (a) ou (b) ; I2 : (a) ou (b) ; I3 : (a) ou (b) | **I1 (a) ; I2 sans portée, (b) acceptable ; I3 (a)** (§ 6.2) |
| **D-AT6** | Portabilité | (a) aucun poste ni code en B5c hors test d'inclusion ; risque futur en B6 (4) et B7 ; (b) poste propre (contraire à E1.5) | **(a)** |
| **D-AT7** | Donnée de #166 | (a) colonne de `sinistres` (version du dictionnaire en B5c) ; (b) hypothèse du plan seule | **(a)** |
| **D-AT8** | Rentes de conjoint et d'éducation et double effet ouverts par un décès en maintien | (a) capital seul en B5c, limite restituée, double effet maintenu en B6 ; lecture de l'art. 7-1 demandée à `regulatory` ; (b) tout en B5c | **(a)** |
| **D-AT9** | Rechute après l'arrêté | (a) non provisionnée en v1, limite restituée, mesurée au réalisé / attendu ; (b) probabilité de rechute (ADR nouveau, Fable d'office) | **(a)** |
| **D-AT10** | Dépendance de B5d envers B3c (4) | (a) retirée (témoin seulement) ; (b) maintenue | **(a)** |

## 16. Points pour l'architecte et pour `regulatory`

**Architecte (annotation du rang 0 et suivantes).**
- **A-AT1** : code de méthode distinct pour l'adaptateur des indemnités (`vap_indemnites_journalieres`), branche du `switch()` du point 10 ; prorata de présence comme règle de flux du noyau ; forme du second moment (#332) ; lecture `age` à l'entrée, `anciennete`, pas `mois` ; 600-2 au pas `an`.
- **A-AT2** : lien structuré « part de cause donnée par un usage » (passage) face à la part déclarée (décès). Je pense que cela tient par annotation de l'ADR 0014, point 19 (entrée structurée du plan admettant une table) ; si l'architecte juge le contraire, c'est le cas P5 (iii) de la fiche (ADR, Fable d'office).
- **A-AT3** : unité du poste du maintien ; valeur `psap_arret_travail`.
- **A-AT4** : aide unique de pondération (`.ponderer_lignes()`) réemployée par `passage_pondere`, sans élargir le noyau.

**`regulatory`.**
- **R-AT1** : sur le rendu graphique, sans recopier de valeur : l(x, 36) est-il nul ? Le mois 35 de 600-4 porte-t-il la reconnaissance au terme ?
- **R-AT2** : jonction des deux blocs de 600-2.
- **R-AT3** : l'art. 7-1 couvre-t-il les rentes de conjoint et d'éducation et le double effet (D-AT8) ?
- **R-AT4** : lignes d'activité (B7).
- **R-AT5** : part de la sécurité sociale, si une valeur de référence est proposée.
- **Issue proposée par 0r** (600-5 relève de 143-2) : **appuyée**. Actuariellement, composer 600-2 avec la TD 88-90 serait un double compte.

## 17. Références de méthode

| Référence | Soutient | Statut |
|---|---|---|
| Dickson, D. C. M., Hardy, M. R., Waters, H. R., *Actuarial Mathematics for Life Contingent Risks*, 3e éd., 2020, chap. 8 | Modèle multi-états, valeur actuelle de flux conditionnés à l'état | vérifié (registre de `docu_actu`, table des matières) |
| Haberman, S., Pitacco, E., *Actuarial Models for Disability Insurance*, Chapman & Hall/CRC, 1999 | Modèles semi-markoviens de l'invalidité (référence de modèle) | existence établie ce jour (compte rendu du *British Actuarial Journal*, notice Cambridge) ; contenu **non relu** |
| Norberg, R., *Scandinavian Actuarial Journal* 1991(1), p. 3-24 | Provisions prospectives, flux conditionnés | notice |
| Mack, T., *ASTIN Bulletin* 23(2), 1993, p. 213-225 | AT6, nombre | vérifié (registre de `docu_actu`) |
| Bornhuetter, R. L., Ferguson, R. E., *PCAS* LIX, 1972, p. 181-195 | AT6, a priori | vérifié (registre de `docu_actu`) |
| England, P. D., Verrall, R. J., *British Actuarial Journal* 8(3), 2002 | Bootstrap (témoin) | notice |
| Règlement ANC 2015-11, art. 143-10 à 143-12, 600-2 à 600-4, 333-4 ; loi n° 89-1009, art. 2, 7, 7-1 ; CSS L911-8 ; Cass. 2e civ., 21 sept. 2023, n° 21-22.197 | Textes | lus par `regulatory` (0r, 10/12/2026) |

La formule de l'invalidité en attente (§ 5.2) et celle du second moment (§ 5.1) découlent des définitions (probabilité conditionnelle, linéarité de l'espérance) : ce sont des résultats exacts sous le modèle, sans source externe. **Aucune source de pratique de place n'a été relue ce jour** sur l'invalidité en attente : à vérifier si une référence de place est voulue dans la documentation.

## 18. Issue proposée (non créée)

**Titre** : « tables : contrôle de cohérence de la loi de passage (600-4) face à la loi de maintien en incapacité (600-3) à l'import »
**Libellés** : `enhancement`, `needs-triage`
**Corps** :
> *Rédigé par l'agent actuary (IA).*
> Recensement de l'arrêt de travail (#342), § 4.3 : pour tout âge x et tout mois m de 0 à 35, f(x, m) ≤ l(x, m) − l(x, m + 1), où f est le flux de passage de 600-4 et l la loi de maintien de 600-3. Une violation est signalée, une ligne d'indicateur par (x, m), sans refus. Script exécutable sur une loi importée, aucune valeur de l'ANC dans le dépôt (M1181). Effet sur les résultats : aucun (indicateur). Branche : B5 (#343) ou B5b, selon le visa 0d-1.

---
