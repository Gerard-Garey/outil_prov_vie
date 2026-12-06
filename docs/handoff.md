# Handoff — claude/reliquats-rentes (5 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `8f8a1b8`, égale à `origin/claude/reliquats-rentes` ; batteries sur la CI de `8f8a1b8` (run 47571002644, job 145833556778) : unitaires 4240 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 166 OK, 0 ECHEC, 1 ATTENDU ; concordance `--strict` 45 OK ; CI : « Tests (R 4.3.3) », « Invariance du bilan », « Contrôles du dépôt » et « Documents LaTeX » `success`.

## 1. Suite prévue

La branche est terminée : périmètre (#294, #292, #288, #293, #291) commité, documenté, validé ; fin de branche faite (annotations d'`architect` `c8f97f2`, version 0.26.0 `21125e9`, revue finale complète et ses corrections `e892f02`, `3a75754`, `8f8a1b8`). La PR #307 sort du brouillon une fois la CI verte sur le commit du présent handoff.

Prochaine session : après la fusion de la PR #307 par le mainteneur (commit de fusion), vérifier que #294, #292, #288, #293 et #291 sont fermées, puis point d'étape par `architect` (archivage de la fiche du § 1.29, rangement de #308 à #311 au § 3, M1118, prochaine branche).

## 2. En cours, et pourquoi

Rien n'est engagé sans être commité. Ce qui n'est écrit nulle part ailleurs :

- **Écart de 13 tests entre la CI et le poste** (mesuré, levé) : unitaires 4253 OK en local contre 4240 sur la CI de `8f8a1b8` ; le journal du job porte `[INFO] SAUTE : 13 témoin(s) de la voie git -- git absent du PATH ; rejoués par tests/temoins_voie_git.R dans le job « Contrôles du dépôt »`. Citer un décompte en disant d'où il vient.
- **#311 sans échec attendu**, volontairement : l'issue demande une mesure de fréquence (#117) et une décision d'`actuary` sur l'extension du cas (ii) de D07 (a) aux rentes d'invalidité ; un `attendu_echec` fixerait une décision non prise.
- **#310** : l'échec attendu (`tests/unitaires/risque_en_cours.R`, fin du fichier) est neutre entre les traitements (ni Inf ni NaN) ; une garde ordinaire vérifie le calcul sans erreur. Si la correction rend un NA logique plutôt que `NA_real_`, la garde `is.numeric` échouera : rendre `NA_real_`.
- **Batterie unitaire locale** : plus de 30 minutes ; lancée en arrière-plan avec la limite par défaut, elle est tuée. Donner une limite longue, et ne pas la lancer en même temps qu'un agent qui la lance aussi.

## 3. En attente du mainteneur

1. **Issue proposée par `actuary`, non créée** : « tests : recoupement B4 — vérifier l'accord noyau / simulateur pour une naissance un 29 février et retirer la réserve » (`ready-for-agent`). Accord mesuré à 4,4e-16 près sur cinq naissances un 29 février (script hors dépôt) ; réserve du § B.25 / § B.26 (b) sans objet, non bloquante. Corps complet : journal de la PR #307, « Escalades, relances, reprises » (résumé) ; à rédiger de nouveau par `actuary` si l'accord est donné.
2. **Mineur de `/code-review` non traité** : les fiches Sonnet (`coder`, `app-review`) portent `autoCompactWindow: 1000000` (M1114), alors que `docs/agents/routage.md` dit que la valeur ne peut dépasser la fenêtre du modèle. À vérifier sur le modèle servi (`bash .claude/outils/bilan_journal.sh`) ; décision du mainteneur, hors périmètre de B4r.
3. **Fusion de la PR #307** (commit de fusion).

## 4. Renvois

- PR #307 : journal des commits, escalades, relances et reprises, contrôles.
- Décisions du 5 décembre 2026 : M1115 à M1119 (`docs/feuille-de-route.md`, § 4.10, `c8f97f2`) ; prochain numéro **M1120**.
- Fiche : `docs/feuille-de-route.md`, § 1.29 ; ADR 0014 et ADR 0010 annotés (`c8f97f2`) ; ADR 0015 (handoff).
- Références : `833d45f` (#293), `cc79a23` (#291).
- Issues ouvertes nées de la branche : #308, #309, #310, #311.

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) pour le point d'étape après la fusion.
- `actuary` pour rédiger l'issue du 29 février si le mainteneur l'accepte, et pour trancher #310 et #311 le moment venu.
