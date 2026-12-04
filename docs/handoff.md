# Handoff

> *Rédigé par la session principale (IA).* Fichier unique, réécrit à chaque passation (M1097, M1102 ; règle dans `CLAUDE.md`, « Handoff dans `docs/handoff.md` »). Les handoffs précédents sont dans l'historique Git de ce fichier ; ceux d'avant le 4 décembre 2026 sont en commentaires de PR (le dernier : PR #278, commentaire 7406151330).

## Fin de la branche documentaire `claude/point-etape-74` (PR #300), 4 décembre 2026

### État

- **Branche terminée.** Elle part de `main` à `24e339f` (fusion de B4, PR #278, version 0.25.0). Aucun code, aucun résultat changé, aucune issue fermée par la PR.
- **Commits**, dans l'ordre :
  - `c2b10e5` (`claude:`) : handoff dans `docs/handoff.md` (M1097) ;
  - `7a0d6db` (`docs:`) : point d'étape de la soixante-quatorzième série ;
  - `6343b9a` (`claude:`) : handoff exigé aussi sur une branche documentaire (Q-179, M1102) ;
  - `ef5a43f` (`docs:`) : consignation de M1098 à M1102, ouverture du § 4.10, annotation de l'ADR 0012 ;
  - le présent commit de handoff, le dernier de la branche.
- **Contrôles** sur `ef5a43f` : caractères de contrôle OK (279 fichiers) ; concordance `--strict` : 45 OK. Les batteries unitaires et de reproductibilité n'ont pas été lancées : aucun fichier sous `R/`, `tests/` ni `inst/` n'est touché.
- **CI** : à vérifier sur la tête après ce commit.
- **PR #300** : en brouillon. Elle sort du brouillon sur accord du mainteneur, une fois la CI verte. La fusion se fait **en commit de fusion**.

### Ce qui a été fait

1. **Nouvelle règle des handoffs** (M1097 ; `CLAUDE.md`, `CONTEXT.md` « Handoff », ADR 0012 annoté) :
   - le handoff est ce fichier, commité en dernier sur la branche ;
   - aucune PR, de travail ou documentaire, ne sort du brouillon sans ce commit ;
   - une session cloud lit ce fichier à la tête de sa branche.
2. **Point d'étape d'`architect`** après la fusion de B4 :
   - fiche § 1.28 archivée avec son plan ;
   - Q-163 à Q-175 archivées ;
   - le § 4.8 reste en place : il partira au prochain point d'étape, maintenant que le § 4.10 est ouvert.
3. **Décisions du mainteneur** (§ 4.9 et § 4.10) :
   - **M1098** : prochaine branche de code **B4r** `claude/reliquats-rentes` (#294, #291, #293, #288, #292), avant B4b ;
   - **M1099** : rangement tel que proposé. Lots sans rang :
     - **Btb**, tables des rentes : #283, #284, #285 ;
     - **Bcr**, conformité des rentes : #297, #298, #301, #302 ;
     - **Btm**, témoins et mutants : #290, #287, #303 ;
     - Bdr-f reçoit #289 et #304 ; Bdr-g reçoit #286 ;
     - #299 va en B4b ; #295 ira avec la prochaine version du simulateur ; #296 reste en B7 ;
   - **M1100** : issues #301 à #304 ; commentaires 7409244104 (#297), 7409244450 (#298), 7409244764 (#292) et 7409245108 (#283) ;
   - **M1101** : `docs/handoff.md` ajouté aux recouvrements maîtrisés (ADR 0012, point 6) ; issue **#305** ;
   - **M1102** : handoff exigé aussi sur une branche documentaire.
   - Prochain numéro : **M1103**.

### Issues créées pendant cette session (toutes en `needs-triage`, `enhancement`)

- #301 : `mortalite_handicape` en comptes sociaux (Q2 de M1093).
- #302 : taux de revalorisation négatif après résiliation (C9 de M1093).
- #303 : test du conjoint de naissance postérieure à l'arrêté sous D02a `conserver`.
- #304 : liaison entre `famille.id_sinistre` et le sinistre du dossier de la rente.
- #305 : `docs/handoff.md` dans `RECOUVREMENTS_MAITRISES` de `tests/controles/couloir.sh`.

### Suite

1. **Fusion de #300** par le mainteneur.
2. **Correctif rapide #305** (`tests:` seul), avant toute paire de branches parallèles. Il n'est pas urgent tant qu'une seule branche est ouverte : seule une branche à couloir déclaré dans sa fiche est contrôlée (`tests/controles/couloir.sh`, en-tête).
3. **Ouverture de B4r** `claude/reliquats-rentes` sur `main`, avec sa PR brouillon. Ensuite :
   - fiche et plan 0a par `architect-approfondi` ;
   - **point de décision du plan** : #294 (la colonne `axes` de `usages_tables.csv` devient-elle normative ? amendement de l'ADR 0014, point 15) ;
   - #291 sous son option (b) changerait P3 et les treize couples de référence (visa du mainteneur) ;
   - #293 change la structure de l'objet retourné et les références.

### Escalades et compteurs

- Une relance ciblée d'`architect`, pour limite de tours au point d'étape (40 tours sans écriture), notée dans la PR. Aucune escalade.
- Compteur Fable de cette branche : 0/3.
