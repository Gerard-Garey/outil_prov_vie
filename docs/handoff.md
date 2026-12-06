# Handoff — claude/point-etape-75 (6 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `1da1ede`, égale à `origin/claude/point-etape-75` ; batteries : concordance `--strict` 45 OK, 0 ECHEC (session, sur `1da1ede`) ; unitaires et reproductibilité non lancées en session (aucun code modifié, confiées à la CI) ; CI de `1da1ede` à la rédaction : « Contrôles du dépôt » et « Documents LaTeX » `success`, « Tests (R 4.3.3) » et « Invariance du bilan » en cours.

## 1. Suite prévue

Branche documentaire terminée : point d'étape de la soixante-quinzième série (`6c354bc`), consignation des réponses à Q-185 à Q-188 en M1120 à M1123 (`b2be365`), numéro de l'issue du 29 février (`1da1ede`). La PR #312 sort du brouillon une fois la CI verte sur le commit du présent handoff.

Prochaine session, après la fusion de la PR #312 (commit de fusion) : ouvrir **B4b** `claude/rentes-a-constituer` sur `main` (M1120), puis `architect-approfondi` rédige la fiche du § 1.30 et le plan 0a (#116, #100, #299, T-k et T-l à rédiger par `actuary-approfondi`, circuit 1). PR brouillon après le premier commit.

## 2. En cours, et pourquoi

Rien n'est engagé sans être commité. Ce qui n'est écrit nulle part ailleurs :

- **#313** : `actuary` a mesuré (script hors dépôt) que `v1-modeste-08` ne contient **aucune** naissance un 29 février ; le filtre `!= "02-29"` de `tests/unitaires/engagement.R:2576` n'exclut rien. Le test doit construire ses naissances et fixer en dur la convention, `date_atteinte_age()` étant commune au noyau et au simulateur. Le retrait du filtre est recommandé dans l'issue ; décision à prendre à l'implémentation (lot Btm).
- **M1123** : la mesure du modèle servi se fait **au premier appel de `coder` ou d'`app-review`** (`bash .claude/outils/bilan_journal.sh`), donc probablement dans B4b. Si la fenêtre est inférieure à 1M : correctif rapide `claude:` sur `coder.md` et `app-review.md`, puis annotation de M1114 ; sinon, annotation seule.

## 3. En attente du mainteneur

1. **Fusion de la PR #312** (commit de fusion).

## 4. Renvois

- PR #312 : contenu, questions et journal.
- Décisions : M1120 à M1123 (`docs/feuille-de-route.md`, § 4.10) ; prochain numéro **M1124** ; Q-185 à Q-188 soldées (§ 4.4).
- Rangement : `docs/feuille-de-route.md`, § 3, bloc de la soixante-quinzième série (#308, #310 → Bp ; #309 → Btb ; #311 → Bdr-f ; #313 → Btm).
- Issue créée : #313.
- Archive : fiche § 1.29 de B4r et § 4.8 dans `docs/feuille-de-route-archive.md`.

## 5. Skills, agents et workflows suggérés

- `architect-approfondi` (Opus, effort de la fiche) pour la fiche § 1.30 et le plan 0a de B4b (jugement : matrice § 3 de `docs/agents/routage.md`).
- `actuary-approfondi` pour la spécification et la rédaction de T-k et T-l ; `coder-approfondi` d'office (circuit 1).
