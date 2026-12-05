# Handoff — claude/reliquats-rentes (5 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `22f9ada`, égale à `origin/claude/reliquats-rentes` ; batteries sur la CI de `22f9ada` (run 47527318856) : unitaires 4239 OK, 0 ECHEC, 4 ATTENDU ; reproductibilité 166 OK, 0 ECHEC, 1 ATTENDU ; concordance `--strict` 45 OK ; CI : « Tests (R 4.3.3) », « Invariance du bilan », « Contrôles du dépôt » et « Documents LaTeX » `success`.

## 1. Suite prévue

Les cinq issues du périmètre (#294, #292, #288, #293, #291) sont commitées, documentées et validées, et les références sont régénérées. Il reste la fin de branche (`docs/feuille-de-route.md`, § 1.29, plan P4) :

1. `architect` : annotations de fin de branche (ADR 0014 et ADR 0010, SHA matérialisés), cases du § 1.29 (rangs 1 à 5, fin de branche, 0c), décisions M des choix du 5 décembre 2026 (voir rubrique 3). Prochain numéro : **M1115**.
2. Version `0.26.0` (`DESCRIPTION`), par la session.
3. Revue finale complète (règle 10) : `audit` en effort `high` sur `git diff main...HEAD`, plus `/code-review` ; toute correction revue sur son diff.
4. Handoff de fin de branche, `bash .claude/outils/controle_handoff.sh origin/claude/reliquats-rentes` au statut 0, case « Handoff à jour » de la PR, CI verte, puis sortie du brouillon de la PR #307 par la session (`docs/agents/handoff.md`, « Sortir du brouillon »).

Première action : lancer `architect` (point 1).

## 2. En cours, et pourquoi

Rien n'est engagé sans être commité. Ce qui n'est écrit nulle part ailleurs :

- **Écart de 13 tests entre la CI et le poste** (mesuré) : en local, la batterie unitaire donnait 4252 OK sur `96b1085` ; la CI en donne 4239 sur `22f9ada`. *Supposé* : ce sont les témoins de la voie git, que l'image du job « Tests (R 4.3.3) » saute faute de git (`tests/unitaires/voie_git.R`), et que le job « Contrôles du dépôt » fait tourner. À vérifier par les lignes `[INFO]` du journal de la CI avant de citer un décompte.
- **Case 0c (décomptes de départ)** (mesuré) : les deux exécutions de la CI du premier commit (`e30eb4e`, run 47344438601) ont été annulées par les poussées suivantes. Les décomptes de départ ne sont pas mesurés sur la CI ; l'état d'arrivée l'est (en-tête).
- **Leçon de procédure** (mesuré) : un commit poussé pendant une régénération des références rend le candidat inutilisable, le commit de référence devant être l'enfant direct du commit calculé. Le run 47521684073 a été annulé pour cette raison, et les commits `docs:` suivants ont été tenus en local puis replacés sur `cc79a23`. Ne rien pousser pendant une régénération.
- **Mineurs laissés sans correction** : cinq lignes de plus de 120 caractères ajoutées par #293 (`R/engagement.R`, `R/risque_en_cours.R` ; aucun contrôle de longueur n'existe) ; m3 d'un audit antérieur (`tests/unitaires/calculer_provisions.R:3640-3645`) et dates en dur de `R/tables.R` (l. 299, 471, 489), notés dans la PR.

## 3. En attente du mainteneur

1. **Validation a posteriori de l'exception de visas** accordée pour la session du 5 décembre 2026 (« tous les visas sont accordés a priori ») : provisions totales de #291 (R1 −757,69, R2 −702,50, R3 −95,53 et −24,62, égales aux valeurs visées le 4 décembre) et validations d'`actuary` faites sous ce régime (#293, #291, diff documentaire).
2. **Décisions du 5 décembre 2026 à consigner en M** par `architect` : lignes de probabilité nulle retirées (#291, avis d'`actuary`) ; lecture du code retenue pour la spécification `donnees`, § 8.1 (erratum 1.9.8) ; création des issues #308 à #311.
3. **Prédicat « rente de conjoint » de #292** gardé par code ; la proposition du commentaire 7409244764 n'est pas retenue (corps de la PR #307). À confirmer.
4. **Issues proposées, non créées** : aucune.

## 4. Renvois

- PR #307 : journal complet des commits, escalades, relances et reprises.
- Commits du périmètre : `git log --oneline main..HEAD`. Références : `833d45f` (#293), `cc79a23` (#291).
- Spécifications : `docs/specifications/b4-rentes-en-service-v1.md` § B.25 et § B.26 ; `module-donnees-v1.md` erratum 1.9.8 ; `b3b-tardifs-capital-deces-v1.md` erratum 1.1.5.
- Organisation ajoutée pendant la branche : ADR 0015 et M1113 (handoff, `4c0bcdb`) ; M1114 (fenêtre d'auto-compaction à 1M, `d1dffba`, `e27754b`).
- Issues créées : #308, #309, #310, #311.
- Feuille de route : `docs/feuille-de-route.md`, § 1.29 (fiche de B4r), § 4.10.

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) pour le point 1 de la rubrique 1.
- `audit` avec `effort: "high"` et le skill `code-review` pour la revue finale.
- `actuary` si la revue finale soulève une question de fond.
