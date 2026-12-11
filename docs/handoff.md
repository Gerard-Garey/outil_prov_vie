# Handoff — claude/incapacite-en-cours (11 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré à la tête `9e7f6db`, dernier commit avant ce handoff, avec les rangs 0, 1 et 2 faits.
>
> **CI**
> - **`6a394f7`** : quatre jobs verts. Son code est celui du rang 1 (`d5b9f5b`). Décomptes lus dans le job « Tests (R 4.3.3) » de `d5b9f5b` (150090615733) :
>   - unitaires : 4 568 OK, 0 ECHEC, 5 ATTENDU ;
>   - reproductibilité : 188 OK, 1 ATTENDU ;
>   - concordance : 45 OK.
> - **Code du rang 2 (`12dbff6`)** : aucune CI complète n'est encore lue. Les jobs R de `3d578d0` étaient en cours au push de `9e7f6db`, qui les a probablement annulés (supposé). **Le run du commit de ce handoff fait foi** : son code est celui de `12dbff6`, puisque `3d578d0` et `9e7f6db` ne touchent que `docs/`.
>
> **Batteries du rang 2**, mesurées par les agents fichier par fichier : la batterie unitaire complète dépasse les limites de temps du conteneur.
> - Harnais :
>   - `base_construite_arret` : 34 OK ;
>   - `controles` : 450 OK ;
>   - `engagement` : 258 OK, 1 ATTENDU ;
>   - `donnees` : 1000 OK, 2 ATTENDU.
> - Reproductibilité : 188 OK, 1 ATTENDU.
> - Concordance `--strict` : 45 OK, remesurée par la session après `3d578d0`.
> - `invariance_bilan --complet` : 6 OK.
> - Quinze couples `identical()` hors empreinte du code.

## 1. Suite prévue

1. **Lire la CI du commit de ce handoff.**
   - Unitaires attendus : 0 ECHEC, 5 ATTENDU. Le nombre d'OK doit être supérieur à 4 568, puisque le rang 2 ajoute environ neuf tests à `base_construite_arret`.
   - Un ECHEC est à corriger avant tout autre travail. Un SUCCES INATTENDU ou un nombre d'ATTENDU différent est un point de décision.
2. **Rang 3 : #351** (`delai_rechute_jours` refusé, logique de Kleene), en circuit 1, `coder-approfondi` d'office.
   - La lettre visée est l'annotation `1.1.0` du § 4.5 de `docs/specifications/b5-arret-de-travail-v1.md`, avec M1221 (QB5a-7 (a), QB5a-8 (a)).
   - D08 est inchangée par construction : `.delai_rechute()` garde ses valeurs et reçoit un attribut `inconnu`.
   - Un attribut nouveau, `rechutes_delai_non_determine`, est ajouté.
   - `adm_par` n'est étendu que pour les unités dont la trajectoire porte une rechute.
   - Ensuite : `audit` léger, une reprise au plus, puis `audit` de la reprise. `actuary` répond aux questions de fond.
3. **Puis les rangs 4a, 4b et 4c : #345.**
   - Plan : fiche du § 1.33, P1, P3.6, P3 bis.
   - Spécification : § 5.10, liste de reprise, points 1 à 8.
   - Le rang 4b demande le **visa du mainteneur** sur les provisions totales nouvelles d'`incapacite`.
   - Au rang 4b, la liste `METHODES_ANC_143_12` doit être lue par l'appelant d'`indicateur_anc_143_12()`, dans `engagement` ou `calculer_provisions`, jamais dans `tables` (ADR 0007, complément du 11 décembre 2026).
4. **Puis la fin de branche** (plan, P4) :
   - revue finale complète ;
   - passage unique de `docwriter`, qui comprend #352 ;
   - version `0.30.0` ;
   - handoff.

## 2. En cours, et pourquoi

Rien n'est en cours dans l'arbre, qui est propre à `9e7f6db`. Voici ce qui n'est écrit nulle part ailleurs.

- **Durée des batteries.**
  - La batterie unitaire complète et `invariance_bilan --complet` (79 à 93 min) dépassent les limites des tâches de fond des agents (30 à 60 min). Le harnais `/tmp/claude-0/s/659355635653/scratchpad/run1.R` lance un fichier de `tests/unitaires/` à la fois, mais le répertoire temporaire disparaît avec le conteneur.
  - Il faut s'en remettre à la CI pour le bloc entier, et pousser groupé : chaque push annule les jobs R en cours.
- **Couples de référence.** La méthode éprouvée pour vérifier les quinze couples consiste à installer, avec `R CMD INSTALL -l`, deux versions du package : la tête tirée par `git archive HEAD`, et l'arbre de travail. On compare ensuite les objets de `entrees_couple()` et `calculer_couple()` par `identical()`, après retrait de `fiche$empreintes$code`, qui change à toute modification de `R/`.
- **Graphe des modules.** `tests/controles/graphe_modules.R`, règle 6, interdit d'employer un identifiant dont le nom commence par un point hors de son fichier. Deux fois dans cette branche, une lettre visée qui nommait un tel identifiant a dû être corrigée par une décision du mainteneur (M1223, M1224). Aux rangs 3 et 4, un nom lu par un autre module se nomme d'emblée sans point, et l'écart se signale comme question.
- **Commits.** Un message de commit n'écrit jamais « close », « fix » ni « resolve » suivi d'un numéro d'issue, même pour dire qu'il ne faut pas fermer l'issue : c'est ainsi que la fusion de B5 a fermé #345. Il écrit « l'issue N ». Le contrôle est prévu au plan, P4.5.

## 3. En attente du mainteneur

- **Issues proposées, non créées** :
  - (i) par `actuary` : « Enjeu du bilan : un événement de type refusé de portée ligne et de visibilité non déterminée n'est pas apparié (chemin `indet_ev` de `.composantes_dossiers()`) », libellé `needs-triage`.
    - Défaut antérieur à B5a, mesuré : l'enjeu du constat D09 vaut 50 sans cause au lieu de NA.
    - Aucune provision ni aucun verdict n'est touché.
    - Texte complet : rapport d'`actuary` du 11/12/2026, à rédemander si besoin. Le cas se reproduit par l'ajout d'un EVX `zzz` dont la `date_saisie` vaut 1800-01-01 sur DI1/SI1, plus un EVY `modification_montant` de -5 qui déclenche D09, sur `b5_base_construite_arret_01()` au 31/12/2025.
  - (ii) par `audit`, constat mineur : la règle d'appariement de Q3 est écrite à deux endroits, `R/donnees.R:869-871` et `:13402-13406`. Correction suggérée : un utilitaire unique `.cibles_ij()`, ou un test d'unicité. C'est une issue ou un ajout au périmètre, sur accord.
- **Proposée par `architect`, non consignée** : une règle d'écriture et un script `.claude/outils/controle_mots_fermeture.sh` contre les mots-clés de fermeture involontaires. Le texte est dans le rapport du point d'étape ; l'essentiel est au § 2 ci-dessus.

## 4. Renvois

- **PR #353** :
  - périmètre (#348, #350, #351, #345, #352, une ligne de fermeture par issue) ;
  - liste des commits ;
  - journal des escalades : une relance ciblée d'`architect-approfondi` à la limite de tours, puis les circuits des rangs 1 et 2.
- **Fiche** : `docs/feuille-de-route.md`, § 1.33, avec son plan 0a.
  - Décisions jusqu'à M1226 (§ 4.11) ; **prochain numéro : M1227**.
  - Compteur Fable : 0/3.
- **Commits de cette session** :
  - `705b785` : point d'étape ;
  - `37579e0`, `ea964e6` : fiche, plan, M1212 à M1217 ;
  - `4a45110` : ADR 0009 et 0010 ;
  - `e3827af`, `866af9b` : spécification `1.1.0` versée, puis visée ;
  - `5cbf896` : M1218 à M1222, ADR 0007 ;
  - `99e4931`, `d5b9f5b` : rang 1 ;
  - `6a394f7` : M1223 ;
  - `12dbff6`, `3d578d0` : rang 2 ;
  - `9e7f6db` : M1224 à M1226.
- **Issues** :
  - #345 rouverte (commentaire 7617111435) ;
  - #350, #351 et #352 créées (M1213, M1215) ;
  - #346 fermée (M1214) ;
  - #354 créée hors périmètre (M1226).
- **À porter en fin de branche** (plan, P4.4) : dans la spécification, la précision de #354 (le « sans effet » vaut pour la règle, pas encore pour l'enjeu publié), le critère de Q2 au rang 4b et l'annotation `1.1.1` sur `METHODES_ANC_143_12`.

## 5. Skills, agents et workflows suggérés

- Rangs 3 et 4 : `coder-approfondi` d'office (circuit 1), `audit` léger, `actuary` pour les questions de fond. Au rang 4b, `regulatory` en aval pour le rattachement et les exclusions de 143-12.
- Un agent dispose de 60 à 80 tours au plus. Pour les tâches longues, un brief resserré qui part de l'arbre existant évite la limite de tours.
- Fin de branche : `audit` (`effort: "high"`) et `/code-review`, puis `docwriter` une fois, puis `actuary-approfondi` et `regulatory` pour valider la documentation.
