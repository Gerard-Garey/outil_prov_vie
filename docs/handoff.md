# Handoff — claude/double-effet-ouverture (30 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `d66b7a3`, version `0.36.0`. **Périmètre fait** : #424, #439, #443, #445, #446, et **#372** (durée de la CI, M1489). CI de `530263c` **verte en 18 min 32** : unitaires 5 856 OK et 5 ATTENDU (somme des quatre parts), reproductibilité 281 OK et 1 ATTENDU, concordance 45 OK, invariance 2 326 appels, 0 ECHEC. Depuis : une étape du job « Contrôles du dépôt » (essayée en local) et de la documentation. CI de ce handoff non lue.

## 1. Suite prévue

1. CI verte sur le commit de ce handoff.
2. **Sortie du brouillon de #444 sur ordre du mainteneur** : il l'y a remise lui-même le 30/12/2026, pour le travail sur la CI. Elle relance la CI ; puis **fusion par le mainteneur** (commit de fusion).
3. Après la fusion : vérifier que #372, #424, #439, #443, #445 et #446 sont fermées.
4. Branche suivante, à fixer avec le mainteneur (`docs/feuille-de-route.md`, § 2). Son premier commit est le point d'étape, avec l'archivage de la fiche § 1.39.

## 2. En cours, et pourquoi

Rien d'engagé. Durée de la CI : le plancher est `donnees_regles_et_valeurs.R` dans l'invariance (560 s de collecte, puis deux passes de 250 s) ; descendre plus bas demande de scinder ce fichier ou de lancer ses deux passes en parallèle.

## 3. En attente du mainteneur

- **Sortie du brouillon, puis fusion de #444.**
- **Date du visa M1487 et de l'accord M1488** : écrite « 29 ou 30/12/2026 » au § 4.13, la réponse n'étant pas datée.
- **Place de #456** (rentes à constituer, contrat sans date d'effet : 0 au lieu d'un arrêt) : lot B4bs *proposé*, déjà à cinq issues.
- **Deux remarques d'`audit`, revue finale, sans réponse ni issue** (*rapportées*, non remesurées), à porter à `actuary` :
  - une rente sur contrat individuel, assise sur un salaire, s'arrête sous `affiliation_non_determinee` : est-ce voulu ?
  - `.cout_moyen_second_deces()` ne voit pas un `second_deces` propre dont la date est tenue pour inconnue ; aucun cas ne l'atteint aujourd'hui.
- **Dette laissée, sans issue** : premiers arrêts de `.cout_moyen_capital()` écrits à part, sans effet sur un montant.

## 4. Renvois

- **PR #444** : tableaux avant / après, visas, journal des escalades (Fable 0/3).
- **#372** : `4247d61` (moteur), `e1b3b15` (tests), `530263c` et `e89b729` (CI), `6a1ddf5` et `d66b7a3` (documentation) ; ADR 0010 et 0011, annotations du 30/12/2026. **#277** reste ouverte.
- **Correction de revue finale (#443)** : `aefa99c` ; spécification `docs/specifications/b6b-double-effet-ouverture-v1.md`, `0.1.26`.
- **Fiche et décisions** : `docs/feuille-de-route.md`, § 1.39, § 3 et § 4.13 ; prochains numéros **M1490** et **Q-331**.
- **Handoff précédent** : `2023b4f`.

## 5. Skills, agents et workflows suggérés

- **`architect`** : point d'étape, archivage, place de #456.
- **`actuary`** : les deux remarques d'`audit` de la rubrique 3.
- Revue finale complète faite ; les commits postérieurs sont relus sur leur diff (`audit`). Un nouveau commit périme ce handoff.

**Conteneur** : `export LC_ALL=C.UTF-8` avant R. Batterie unitaire complète : `Rscript tests/test_unitaires.R`, 35 min sur quatre cœurs ; `--part=k/n` pour une part. Un push annule la CI en cours.
