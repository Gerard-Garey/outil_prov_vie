# Handoff

> *Rédigé par la session principale (IA).* Fichier unique, réécrit à chaque passation (M1097, M1102 ; règle dans `CLAUDE.md`, « Handoff dans `docs/handoff.md` »). Les handoffs précédents sont dans l'historique Git de ce fichier ; ceux d'avant le 4 décembre 2026 sont en commentaires de PR (le dernier : PR #278, commentaire 7406151330).

## Fin du correctif rapide `claude/correctif-couloir-handoff` (#305), 4 décembre 2026

### État

- **Branche terminée.** Elle part de `main` à `8830e7c`, la fusion de la PR #300 (point d'étape de la soixante-quatorzième série).
- **Commits** :
  - `0abc56c` (`tests:`) : `docs/handoff.md` dans `RECOUVREMENTS_MAITRISES` de `tests/controles/couloir.sh`, avec un témoin positif étendu et un témoin négatif nouveau ;
  - `bb8ddb8` (`tests:`) : commentaires du script, reprise du mineur M3 de l'audit ;
  - le présent commit de handoff, le dernier de la branche.
- **Conditions du correctif rapide** :
  - un seul domaine de fond (`tests:`) ;
  - aucune documentation de fond modifiée ;
  - résultats strictement identiques : aucun fichier sous `R/`, `inst/` ni `tests/reference/`.
- **Mesures** :
  - `bash tests/controles/couloir.sh --temoins` : 75 cas conformes, statut 0 (74 cas avant) ;
  - un mutant privé de la ligne ajoutée fait échouer 1 cas sur 75 (statut 1) ;
  - caractères de contrôle : OK.
  - La batterie unitaire complète n'a pas été lancée en local (plus d'une heure). La condition du contrôle `tests/unitaires/controles.R:1569`, rejouée par l'audit, donne `TRUE`. La CI tranche.
- **Audit léger** (`audit`, fiche de base) : conforme avec réserves, aucun constat bloquant ni majeur.
  - Les modes couloir et intersection ont été mesurés dans un clone jetable : `docs/handoff.md` est admis dans les deux, et le mutant échoue.
  - Seul le chemin exact est admis.

### Points ouverts

- **Mineurs M1 et M2 de l'audit**, à confier à `architect` au plan de B4r ou au prochain point d'étape (domaine `docs:`, donc hors du correctif rapide) :
  - `CONTEXT.md`, entrée « Recouvrement maîtrisé » : la mention « à aligner par #305 » devient « alignée par #305 » ;
  - ADR 0012, annotation du 4 décembre 2026 : ajouter une annotation de suivi courte (« alignée par #305 », avec le SHA et la date).
- **Après la fusion** :
  - vérifier que #305 est fermée ;
  - ouvrir **B4r** `claude/reliquats-rentes` sur `main` (M1098 : #294, #291, #293, #288, #292), avec sa PR brouillon ;
  - faire rédiger la fiche et le plan 0a par `architect-approfondi`. Le premier point de décision est #294 (colonne `axes` de `usages_tables.csv` normative ? amendement de l'ADR 0014, point 15).

### Escalades et compteurs

- Aucune escalade ni relance. Une reprise sur constat mineur (M3).
