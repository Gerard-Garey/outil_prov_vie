# Handoff — claude/rentes-a-constituer (6 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `51f6275`, égale à `origin/claude/rentes-a-constituer` ; batteries sur la CI de `51f6275` (job 146208819400) : unitaires 4259 OK, 0 ECHEC, 5 ATTENDU (13 témoins de la voie git sautés faute de git, rejoués par « Contrôles du dépôt » ; 4272 OK en local) ; reproductibilité 166 OK, 0 ECHEC, 1 ATTENDU ; concordance `--strict` 45 OK ; CI : « Tests (R 4.3.3) », « Invariance du bilan », « Documents LaTeX » et « Contrôles du dépôt » `success`.

## 1. Suite prévue

B4b (PR brouillon #314) : plan décidé, spécification visée (`docs/specifications/b4b-rentes-a-constituer-v1.md`, v 1.0.1), **rang 1 (#315) terminé** (code, documentation minimale, références). Suite dans l'ordre M1128 : **rang 2, #100** (âge par défaut d'un enfant, D03a ; spécification § 2), puis rang 3 #116 (D03d, avec Q-196 décidée : M1136), rang 4 #316 (poste `rentes_a_constituer`, base `construite-rentes-02` et couple R4), rang 5 #299.

Première action : `coder-approfondi` (d'office, circuit 1) sur #100, avec la spécification § 2.1 et § 2.2. Attendu : R1 `rente_education` passe d'arrêté à calculé (≈ 618 324 prévisionnel, loi uniforme sur 0:17 censurée ; **visa du mainteneur** sur la valeur exacte) ; fiches de J3, J4, R1 à R3 changées (loi exigée dans les plans sous D03a `regle`, QB4b-5 (a)) ; dix couples du décès inchangés en montant. Puis `audit` léger, visa, régénération sur la CI par la session (commit `tests:` enfant direct du commit calculé).

## 2. En cours, et pourquoi

Rien n'est engagé sans être commité. Ce qui n'est écrit nulle part ailleurs :

- **Ordre des commits autour d'une régénération** : le commit de référence doit être l'enfant direct du commit calculé et ne toucher que `tests/reference/`. Tout correctif (même `docs:`) découvert après le lancement du workflow oblige à annuler le run, commiter, relancer. Vérifier le job « Documents LaTeX » (il refuse tout Overfull) **avant** de lancer la régénération.
- **Les rapports d'agent ne sont pas toujours à jour sur la CI** : « Tests (R 4.3.3) » échoue tant que les références ne sont pas régénérées (attendu, 4 ECHEC sur R1 et R2 au rang 1) ; ne pas lancer la régénération avant le visa.
- **Limite de tours** : `architect` et `actuary` (fiches de base, 40 tours) l'ont atteinte deux fois dans la session sans rapport ; briefs courts et ciblés, relance ciblée unique notée dans la PR.
- **Batterie unitaire locale** : plus de 30 minutes ; `coder-approfondi` l'a lancée en arrière-plan avec succès ; ne pas la lancer en même temps qu'un autre agent qui la lance.
- **M1123** (mesure du modèle servi et de la fenêtre des fiches Sonnet) : pas encore faite, aucun appel de `coder` ni d'`app-review` (Sonnet) dans la session ; à faire au premier appel.
- **Passage de `docwriter` en fin de branche** : partir des surfaces d'impact des messages de commit (`1c44b98` notamment : D14, bilan, décomptes 52 → 53 clés du registre des règles V, `.garantie_en_vigueur3()`, `.limite_enfant3()`) ; les rangées minimales de `71acb89` sont à compléter.

## 3. En attente du mainteneur

Rien de bloquant. Visa à venir : valeur exacte de R1 `rente_education` au rang 2 (#100).

## 4. Renvois

- PR #314 : journal des commits, escalades, relances et reprises, visa d'`actuary` de #315 (commentaire 7463092904).
- Fiche et plan : `docs/feuille-de-route.md`, § 1.30 ; décisions M1120 à M1137 (§ 4.10) ; prochain numéro **M1138**.
- Spécifications : `docs/specifications/b4b-rentes-a-constituer-v1.md` (1.0.1) ; `docs/specifications/module-donnees-v1.md` (erratum 1.9.9, D14).
- Issues : #315 (fait), #100, #116, #316, #299 (à faire) ; #317 (lot Bdr-f, sept éléments signalés), #318 (avec #295, étendue à SI0171), #313 (lot Btm).
- ADR 0014 (point 31), ADR 0010 (point 17, Q-196), ADR 0015 (M1124) annotés.
- Règle nouvelle : point d'étape = premier commit de la branche de travail suivante (`b77a1c3`, M1124, Q-195 (a) M1129).
- Décomptes de départ de B4b (0c, CI de `057bfe4`) : 4240 / 166 / 45.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` (circuit 1, d'office) pour #100, #116, #316, #299 ; `audit` léger après chaque commit de code.
- `actuary` pour les questions de fond et les visas de structure ; le mainteneur pour les provisions totales (rang 2 : R1 `rente_education` ; rang 4 : R2 `rente_education` ≈ +244 569 et couple R4).
- Workflow `regenerer-references.yml` (lancé par la session, `gh api …/dispatches`), puis `bash tests/controles/commit_reference.sh HEAD~1..HEAD`.
- En fin de branche : `docwriter` (passage unique), `regulatory` en aval (conformité des renvois de P6), revue finale complète (`audit`, effort `high`, et `/code-review`), puis handoff et sortie du brouillon.
