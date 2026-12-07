# Handoff — claude/rentes-a-constituer (7 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `cb50a43`, égale à `origin/claude/rentes-a-constituer` ; batteries sur la CI de `cb50a43` (job 146779318395) : unitaires 4315 OK, 0 ECHEC, 5 ATTENDU (13 témoins de la voie git sautés faute de git, rejoués par « Contrôles du dépôt ») ; reproductibilité 177 OK, 0 ECHEC, 1 ATTENDU (#262) ; concordance `--strict` 45 OK ; « Invariance du bilan » 6 OK (2326 appels, job 146779317938) ; « Tests (R 4.3.3) », « Invariance du bilan », « Documents LaTeX » et « Contrôles du dépôt » `success`.

## 1. Suite prévue

B4b (PR brouillon #314) : rangs 1 à 4 faits (#315, #100, #116, #316), code et références commités ; consigne du mainteneur du 7 décembre 2026 exécutée (M1141 : #100, #116, #316, puis handoff). Reste, dans l'ordre :

1. **Rang 5, #299** (enfant posthume ou né après l'arrêté ; spécification de B4b, § 5, QB4b-7 (a)), sur une base nouvelle `construite-rentes-03` = `-02` + K8 (M1139 ; `-02` est figée, elle porte la référence de R4) ; couple éventuel à décider au rang 5 par le mainteneur. Première action : `coder-approfondi` (circuit 1) avec la spécification § 5 et § 6.2 (ligne K8, erratum 1.0.6).
2. **Passage unique de `docwriter`** (règle 9), un commit `docs:` par issue, en partant des surfaces d'impact des messages de commit : `1c44b98` et `71acb89` (#315), `15a17b5` (#100), `a6e7c77` (#116), `60308aa` (#316, dont `segments_vue()` et son argument `sans_dossier`, non couvert par la concordance). Puis validation d'`actuary` et contrôle de conformité de `regulatory` (renvois de P6, § 7 de la spécification).
3. **Revue finale complète** (règle 10 : `audit` à effort `high` sur `git diff main...HEAD`, et `/code-review`), handoff de fin de branche, sortie du brouillon.

## 2. En cours, et pourquoi

Rien n'est engagé sans être commité. Ce qui n'est écrit nulle part ailleurs :

- **Vérifier toute la CI, pas seulement « Documents LaTeX », sur chaque commit de code** : le job « Invariance du bilan » a échoué de `da6c719` à `be2f592` sans être vu (signature de `controler_base()` changée par #116), corrigé en `cb50a43`. Le job dure environ 25 minutes de collecte sur la CI (timeout 90 min).
- **Ordre autour d'une régénération** (inchangé) : commit de référence enfant direct du commit calculé, ne touchant que `tests/reference/` ; compiler la documentation (pdfLaTeX, trois passes, aucun `Overfull`) avant de lancer le workflow ; le workflow refait la batterie unitaire complète, ce qui sert de mesure quand une batterie locale a été perdue.
- **Conteneur redémarré une fois** pendant #316 : l'arbre de `/home/user` a survécu, les tâches d'arrière-plan et le scratchpad non. Une batterie unitaire locale dure plus de 30 minutes et dépasse la limite des tâches d'arrière-plan des agents : la lancer par groupes de fichiers, ou s'appuyer sur la CI.
- **Texte d'erratum perdu entre agents** : l'erratum 1.0.6 a été rapproché par la session de deux avis d'`actuary` (celui d'`actuary-approfondi` au rang 4 n'était plus dans le contexte de l'agent suivant). Demander aux agents de rendre un texte d'erratum complet dans leur rapport, et le verser aussitôt.
- **Branche assignée de la session** `ccr-372b49e9-wypyvr` (ancêtre de `main`, sans contenu propre) : sa suppression distante a été refusée par le classifieur de permissions ; à supprimer par le mainteneur.
- **En-tête périmé de `tests/controles/invariance_bilan.R`** (1262 appels, 104 refus…) : la collecte en compte 2326 ; à remesurer (issue C proposée ci-dessous). Mineur de l'audit : la liste des arguments enregistrés y est écrite en dur (`mget(noms_args)` possible).
- **Test manquant** : l'arrêt `famille_non_determinee` d'un enfant fictif sous une loi de l'enfant par sexe est constaté par lecture du code, non mesuré (erratum 1.0.6, § 4.5) ; à ajouter par `coder` (rang 5 ou revue finale).

## 3. En attente du mainteneur

- **Couple de référence sur `construite-rentes-03`** : à décider au rang 5 (M1139).
- **Issues proposées, non créées** (rédigées par les agents ; à créer sur accord) :
  - **A**, « donnees : restituer au bilan les colonnes facultatives absentes » (`actuary`) : sans `sinistres.date_instruction`, tous les décès sans dossier de rente passent en S3a et le signalement S2b devient muet, sans signal (erratum 1.0.6, § 4.2 et § 8) ; change la structure du bilan, donc les références ; lot du dictionnaire.
  - **B**, « engagement : sexe de l'enfant fictif de la structure familiale par défaut » (`actuary`) : paramètre `sexe_enfant` de `structure_familiale`, sur le modèle de `sexe_conjoint` ; touche la forme du plan (QB4b-8).
  - **C**, « tests : remesurer l'en-tête d'invariance_bilan.R » (session) : nombres d'appels, de refus et de tables de plus de 20 lignes ; durée (2326 appels, collecte 1468 s sur la CI).
- Suppression de la branche distante `ccr-372b49e9-wypyvr`.

## 4. Renvois

- PR #314 : journal des commits, résultats modifiés, escalades, relances et reprises (corps mis à jour le 7 décembre 2026) ; visas : #100 commentaire 7468873123, #116 commentaire 7474194535, #316 commentaire 7483379588.
- Décisions : M1138 (visa de R1, #100), M1139 (K8, base `-03`), M1140 (visa de R2 et R4, taux d'ouverture 0,6 et 1,2), M1141 (consigne) ; `docs/feuille-de-route.md`, § 1.30 (cases des rangs 0 à 5, forme de la question 9) et § 4.10 ; prochain numéro **M1142**.
- Spécifications : `docs/specifications/b4b-rentes-a-constituer-v1.md` v **1.0.6** (errata 1.0.2 à 1.0.6 : `1d7bdea`, `7516c38`, `e5c33f3`, `d9d5d37`, `00f510b`) ; `docs/specifications/b4-rentes-en-service-v1.md` v 1.2.2 (§ B.27).
- ADR 0011, point 15, annoté le 7 décembre 2026 (couverture d'un jeton `champ:méthode` d'un poste à unité dossier) ; ADR 0010 (Q-196, M1136).
- Code : `15a17b5` (#100), `a6e7c77` (#116), `60308aa` (#316), `cb50a43` (contrôles) ; références : `1be41ec`, `2add94c`, `be2f592` (14 couples, R4 compris).
- Issues : #315, #100, #116, #316 (faites, fermées à la fusion) ; #299 (à faire) ; #317, #318, #313 hors périmètre.
- M1123 mesurée : `coder` (fiche Sonnet) servi par `claude-sonnet-5-5`, contexte max 45 614 (`bash .claude/outils/bilan_journal.sh`).

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` (circuit 1, d'office) pour #299 ; `audit` léger après chaque commit de code ; `actuary` pour les questions de fond, `actuary-approfondi` si elles relèvent du jugement ; le mainteneur pour toute provision totale.
- Workflow `regenerer-references.yml` (dispatch par la session, `gh api …/dispatches`), puis `bash tests/controles/commit_reference.sh HEAD~1..HEAD`.
- En fin de branche : `docwriter` (passage unique), `actuary` puis `regulatory` en aval, revue finale complète (`audit`, effort `high`, et `/code-review`), handoff de fin de branche, `bash .claude/outils/controle_handoff.sh origin/claude/rentes-a-constituer`, sortie du brouillon.
