# Handoff — claude/double-effet-ouverture (30 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `28b95ec`, version `0.36.0`. **Périmètre fait** (#424, #439, #443, #445, #446). Batteries locales sur le code de cette tête, un processus par fichier : reproductibilité 281 OK, 1 ATTENDU ; concordance 45 OK ; unitaires `donnees` 1 000, `engagement` 309, `base_construite_double_effet` 347, `triangle` 365, et `calculer_provisions`, `base_construite_rentes`, `tables` au statut 0 ; **0 ECHEC**. Les autres fichiers unitaires, non finis à la rédaction, sont **laissés à la CI de ce handoff**, non lue. Dernière CI lue : `9b30e2d`, verte (5 810, 281 et 45 OK), sans la correction `aefa99c`.

## 1. Suite prévue

1. Si ce n'est pas fait : CI verte sur le commit de ce handoff, sortie du brouillon de la PR **#444**, second passage de CI vert, puis **fusion par le mainteneur** (commit de fusion).
2. Après la fusion : vérifier que #424, #439, #443, #445 et #446 sont fermées.
3. Branche suivante, à fixer avec le mainteneur (`docs/feuille-de-route.md`, § 2). Son premier commit est le point d'étape de la série, avec l'archivage de la fiche § 1.39.

## 2. En cours, et pourquoi

Rien d'engagé. La correction de revue finale en attente au handoff précédent est commitée (`aefa99c`) : les deux conditions du visa sont remplies.

## 3. En attente du mainteneur

- **Fusion de #444.**
- **Date du visa M1487 et de l'accord M1488** : écrite « 29 ou 30/12/2026 » au § 4.13, la réponse n'étant pas datée. À préciser au point d'étape, si le mainteneur le souhaite.
- **Place de #456** (rentes à constituer, contrat sans date d'effet : 0 au lieu d'un arrêt) : lot B4bs *proposé*, déjà à cinq issues.
- **Deux remarques d'`audit`, revue finale, sans réponse ni issue** (*rapportées*, non remesurées), à porter à `actuary` :
  - une rente sur contrat individuel, assise sur un salaire, s'arrête sous `affiliation_non_determinee` : est-ce voulu ?
  - `.cout_moyen_second_deces()` ne voit pas un `second_deces` propre dont la date est tenue pour inconnue ; aucun cas ne l'atteint aujourd'hui.
- **Dette laissée, sans issue** : premiers arrêts de `.cout_moyen_capital()` écrits à part, sans effet sur un montant.

## 4. Renvois

- **PR #444** : tableaux avant / après, visas, journal des escalades (Fable 0/3).
- **Commits de cette session** : `aefa99c` (moteur, #443), `e423c4a` (tests, #446), `409a46d` (documentation, spécification `0.1.26`), `78f9127` (consignation), `28b95ec` (version).
- **Fiche et décisions** : `docs/feuille-de-route.md`, § 1.39, § 3 et § 4.13 ; prochains numéros **M1489** et **Q-331**.
- **Spécification** : `docs/specifications/b6b-double-effet-ouverture-v1.md`, `0.1.26`.
- **Handoff précédent** : `9b30e2d`.

## 5. Skills, agents et workflows suggérés

- **`architect`** : point d'étape, archivage, place de #456.
- **`actuary`** : les deux remarques d'`audit` de la rubrique 3.
- La revue finale complète est faite ; la correction postérieure est revue sur son diff (`audit`, conforme). Un nouveau commit périme ce handoff : `docs/agents/handoff.md`, « Sortir du brouillon ».

**Conteneur** : `export LC_ALL=C.UTF-8` avant R. Un push annule la CI en cours ; son job de tests a duré 146 min sur `9b30e2d`.
