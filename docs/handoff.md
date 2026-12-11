# Handoff — claude/arret-de-travail (11 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `f7a5d47`, dernier commit avant ce handoff.
>
> **CI**
> - `a761d33` : quatre jobs verts. C'est le dernier code avant la fin de branche, rangs 1 à 3 compris.
> - Commits suivants : jobs R annulés à chaque push suivant. « Documents LaTeX » et « Contrôles du dépôt » sont verts sur `9e6d277` (handoff précédent), dont les jobs R étaient en cours au moment où les commits de M1210 et M1211 ont été poussés.
> - **Le run du commit de ce handoff fait foi** : même code que `9e6d277`, `f7a5d47` ne touchant que `docs/` et `CONTEXT.md`. Le code a changé trois fois depuis `a761d33` : `0ba5614` et `c2e8983` (commentaires seuls), `f9716ee` (champ `colonne` des refus d'âge).
>
> **Batteries**, lancées fichier par fichier, la batterie unitaire complète dépassant 90 minutes sur ce conteneur :
> - à `c2e8983` : `tables.R` 210 OK ; à `f9716ee` : `base_construite_arret.R` 25 OK (remesuré par la session) ;
> - à `a761d33`, par l'audit final : `engagement.R` 258 OK, 1 ATTENDU (#189) ; `donnees.R` arrêté par la limite de temps à 921 OK, 0 ECHEC ;
> - à `374e298`, après le relèvement de version : reproductibilité 188 OK, 1 ATTENDU (#262) ;
> - à `47e0250` : concordance `--strict` 45 OK ; pdfLaTeX trois passes sans erreur (`docwriter`).

## 1. Suite prévue

B5 est terminée. Son périmètre a été réduit le 11/12/2026 par la décision M1206 : **#345 retirée et reportée**.

1. **Lire la CI du commit de ce handoff.** Si elle est verte, la PR #337 sort du brouillon et la main revient au mainteneur pour la fusion. Si « Tests (R 4.3.3) » échoue, corriger d'abord, puis faire revoir le diff et réécrire ce handoff (`docs/agents/handoff.md`, « Sortir du brouillon »).
2. **Après la fusion** :
   - vérifier que #342, #343, #344 et #170 sont fermées et que #345 reste ouverte ;
   - le point d'étape d'`architect` est le premier commit de la branche suivante. Le mainteneur y désigne la branche d'accueil de #345 : tête de B5b ou branche propre.

La branche d'accueil de #345 reprend la liste du § 2 de `docs/feuille-de-route.md` (annotations des dixième et onzième suites, points 1 à 11). La spécification visée est `docs/specifications/b5-arret-de-travail-v1.md` 1.0.9 : § 5 et annotations 1.0.8. Cette branche se termine par le visa des provisions totales nouvelles d'`incapacite`.

Le plan de B5b porte aussi la confirmation de M1210 par `actuary` (ligne B5b du § 2).

## 2. En cours, et pourquoi

Rien n'est en cours. Voici ce qui n'est écrit nulle part ailleurs.

- **Trois constats importants de `/code-review` sont reportés, pas corrigés** : `R/engagement.R:1151`, `R/donnees.R:738` et `R/donnees.R:341`. `actuary` les a classés « à reporter avec #345 » : le code est sans lecteur, puisque `inst/extdata/garanties/garanties.csv` ne contient aucune garantie de l'arrêt de travail.
  - Ce sont les points 9 à 11 de la liste de reprise. Le point 9 (montant refusé lu brut par `.ij_en_vigueur()`) est un **critère bloquant du rang 4b**.
  - Ne pas les corriger hors de #345 : `.delai_rechute()` est partagée avec D08, règle active.
- **Le branchement de `parametres_retenus$plafonds`** (point 2 de la liste) est à refaire de zéro : le diff de la session du rang 2 est perdu. Le piège de sérialisation du `data.frame` vide est décrit dans la liste.
- **Décisions du mainteneur du 11/12, toutes portées** (`docs/feuille-de-route.md`, § 4.11) :

  | Décision | Objet |
  |---|---|
  | M1207 | Citation « art. 143-12 (éléments du calcul, 2.) » |
  | M1208 | Sens strict de « négatif », code inchangé |
  | M1209 | ADR 0009 et E2.8 : désignation non exclusive, loi de maintien certifiée admise |
  | M1210 | La loi de passage certifiée est admise aussi (lecture (a) de `regulatory`), à confirmer par `actuary` au plan de B5b |
  | M1211 | Citation « art. 143-12 (provisions, 1.) » pour la première liste |

  Les formes de citation sont alignées dans :
  - la spécification (1.0.9) ;
  - les commentaires de `R/tables.R` ;
  - la documentation de fond, qui ne contient aucun renvoi au 1. ;
  - les ADR 0009 et 0010, par annotation ;
  - `CONTEXT.md` ;
  - le recensement, par une annotation de forme.

  `regulatory` a contrôlé M1207 à M1209, avec une correction (`2b775db`). M1210 et M1211 portent sa propre lecture et n'ont pas été recontrôlés.
- **C5 de `regulatory`** : la rédaction de 143-12 issue du règlement ANC 2020-11 n'a pas été vérifiée. Légifrance répond 403 et le PDF de 2020-11 est introuvable sur le site de l'ANC. Le règlement 2023-04, intégré au recueil, n'a pas été lu isolément. La documentation le dit (« version publiée au JO non lue »). À rouvrir quand la source sera accessible.

## 3. En attente du mainteneur

- **Fusion de la PR #337** (après la CI verte et la sortie du brouillon).
- **Issues proposées, non créées** :
  - par `docwriter` : « `\datedroit` et `\datedoc` du bloc adaptable à mettre à jour » (le document cite des textes qui font foi, `\datedoc` est resté au 9 novembre 2026) ;
  - l'issue proposée sur le τ du taux de rente par palier est **sans objet** : il est noté ρ depuis `d7e7dc2`.
- **Repris des handoffs précédents, toujours ouverts** (`git show a761d33:docs/handoff.md`, § 3) :
  - lettre au webmestre de l'ANC sur la licence du recueil (#9) ;
  - issue sur la naissance imputée du conjoint ;
  - issues A, B et C, et poursuite d'études future d'un jeune enfant connu.

## 4. Renvois

- **PR #337** : périmètre (`Closes` #342, #343, #344, #170), commits, journal des escalades, relances et reprises.
- **Fiche** : `docs/feuille-de-route.md`, § 1.32, case « Fin de branche ».
  - Décisions jusqu'à M1211 ; **prochain numéro : M1212**.
  - Compteur Fable de B5 : 1/3.
- **Fin de branche (cette session)** :
  - `257b447` : M1206 ;
  - revue finale (`audit` en `high`, conforme avec réserves ; `/code-review`) ; correctifs `0ba5614` (C1, C2) et `f9716ee` (m3), audit léger conforme ;
  - `9d61f69` : liste de reprise, points 9 à 11 ;
  - `docwriter` : `b6efed8` (#343), `aa16868` (#344), `fcd3a00` (#170), `6e73985` (ω_g, M1175), `f4f02c2` (#346), puis `d7e7dc2` (corrections de validation) ;
  - `374e298` : version 0.29.0 ;
  - `897e4cc` : rapport de recherche, l. 92 ;
  - `85b1655` : spécification 1.0.8 ;
  - `bfa7866` : `CONTEXT.md`, fiche ;
  - M1207 à M1209 : `baee650` (spécification 1.0.9), `c2e8983` (commentaires de `R/tables.R`), `47e0250` (documentation de fond), `3bbd302` (consignation, ADR, `CONTEXT.md`, E2.8), `2b775db` (ADR 0009 corrigé par `regulatory`) ;
  - M1210 et M1211 : `3c82579` (consignation, ADR 0009 et 0010, `CONTEXT.md`), `f7a5d47` (annotation du recensement) ;
  - `22d3269` et `9e6d277` : handoffs précédents, périmés.
- **Validations** : `actuary-approfondi` valide `d7e7dc2` sans réserve ; `regulatory` juge conformes les corrections C1, C2 et C4, la l. 92, `CONTEXT.md:120`, puis les citations de M1207 et E2.8.
- **Issues** :
  - #349 créée (format ANC 600-2 et appel du contrôle passage ≤ maintien, reportés de #343, B5b) ;
  - commentaires de clôture : #170 (issuecomment-7612752372), #343 (-7612752625), #345 (-7612752890).
- **Données de test** : `tests/b5_lois.R` (lois fictives, M1181) et `tests/b5_bases.R` (`construite-arret-01`, à compléter par la branche d'accueil de #345).

## 5. Skills, agents et workflows suggérés

- `architect-approfondi` pour le point d'étape qui suit la fusion, avec la désignation de la branche d'accueil de #345.
- Pour la branche d'accueil de #345 : circuit 1, `coder-approfondi` d'office, puis `audit` léger, avec une seule reprise. Faire intervenir `actuary` sur les points 9 à 11 avant le code, et `regulatory` sur le rattachement des postes à 143-12 et ses exclusions.
- Au plan de B5b : `actuary` confirme M1210 (loi de passage certifiée).
- La batterie unitaire complète dépasse 90 minutes : lancer les fichiers touchés seuls avec le harnais, et s'en remettre à la CI pour le bloc entier. Pousser groupé, pour que les jobs R ne soient pas annulés à chaque commit.
