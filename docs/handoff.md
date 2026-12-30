# Handoff — claude/double-effet-ouverture (30 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `09ef6e8`, version `0.35.0`. **Rangs 5b et 5c faits**, documentation de fin de branche et revue finale faites. **Reste une correction de code (#443), écrite mais non commitée.** Dernière CI lue en entier : `6ff380c`, verte (unitaires 5 808 OK, reproductibilité 281, concordance 45, 0 ECHEC ; tests en 120 min). Depuis, `R/` et les références n'ont pas changé, seulement la spécification et des tests ; batteries non relancées sur la tête, **laissées à la CI de ce handoff**, non lue.

## 1. Suite prévue

Branche **B6b**, PR brouillon **#444**. Dans l'ordre :

1. **Reprendre le correctif** `b6b-corrections-revue-finale.patch` (rubrique 2), sur la tête de la branche.
2. **`audit` léger de la reprise**, interrompu avant tout résultat : conditions du visa, rubrique 3.
3. **Commits** : `moteur:` (`R/` et ses tests), `tests:` (rang 5b), `docs:` (LaTeX, complété d'abord : rubrique 2). Tableau avant / après dans le message et la PR, commentaire de visa.
4. **Consignation** par `architect` : feuille de route, § 1.39, § 3 et § 4.13 (rubrique 3).
5. **Version `0.36.0`** (`DESCRIPTION`, commit `repo:`, modèle `6426c59`), puis « Sortir du brouillon » de `docs/agents/handoff.md`. Aucune régénération de référence à prévoir.

## 2. En cours, et pourquoi

- **Défaut corrigé par le correctif, encore présent à la tête.** Invalidité puis décès d'un même assuré, capital du premier dossier fixé, `mise_a_jour` rattachée au sinistre sans dossier. Si sa date ou son type est refusé, la règle du porteur l'ignore et rend un total faux :

  | Base d'essai | Tête | Après correction | Si la ligne est lisible |
  |---|---|---|---|
  | E1 | 678 792,01 | arrêt (`D02c` ou `hors_domaine`) | 795 502,48 |
  | E2 | 706 157,27 | arrêt | 822 869,79 |

  Il porte aussi `D10f` quand la date vient de la rente du conjoint d'un autre sinistre, et `D02a`.
- **Le correctif** : 4 fichiers (`R/donnees.R`, `R/engagement.R`, `tests/unitaires/base_construite_double_effet.R`, LaTeX), sha256 `700b770a…`, remis au mainteneur en session. **Il n'est pas dans le dépôt** : visa conditionnel, condition non remplie. `git apply` sur `09ef6e8`. S'il manque, refaire d'après la spécification `0.1.25`, § 5.6 : `.lectures_porteur()`, `.regle_porteur()`, `.capitaux_second_deces()`, `second_deces_autre_sinistre()`, `dates_inconnues_vue()`.
- **Mesures de `coder-approfondi` sur ce code** (*rapportées*) : 26 couples `identical()` hors empreinte du code ; `base_construite_double_effet.R` 345 OK, `donnees.R` 1 000, `engagement.R` 309, 0 ECHEC.
- **LaTeX du correctif, à compléter** (`docwriter` interrompu) : type refusé ; exception du capital versé ; argument `substituees` de `dates_inconnues_vue()` ; version citée `0.1.25`. Concordance 45 OK en l'état.

**Conteneur** : `export LC_ALL=C.UTF-8` avant R. Un push annule la CI en cours. Batterie unitaire en 45 min environ, un processus par fichier, quatre à la fois.

## 3. En attente du mainteneur

- **Aucune question ouverte.**
- **Visa donné en session pour la correction**, à deux conditions : `audit` juge la correction finale conforme ; les 26 couples restent identiques. La première n'est pas remplie, la seconde est *rapportée*, à confirmer par `audit`.
- **À consigner** (prochains numéros **M1487** et **Q-331**) : ce visa ; création de **#456**, commentaires sur #451 et #443, sur accord ; revue finale et constats soldés (§ 1.39, « Points pour la revue finale ») ; spécification `0.1.24` et `0.1.25` ; rang 5c et fin de branche.
- **Points laissés, sans issue** : arrêts de `.cout_moyen_capital()` écrits à part (dette antérieure) ; deux mutants survivants de la correction, `meme_sinistre` et `exclu`.

## 4. Renvois

- **Commits** : rang 5b `b1acb4d` (visa M1485) ; références `2c8f2dc` (run 52581700841) ; documentation `257aa74` à `de30390`, `c8ebf75`, `6ff380c` ; spécification `46939be`, `46939be..09ef6e8` pour la suite.
- **Spécification** : `docs/specifications/b6b-double-effet-ouverture-v1.md`, `0.1.25`.
- **Fiche et journal** : `docs/feuille-de-route.md`, § 1.39, arrêtés au rang 5b. Escalades, visas et tableaux : corps de la PR #444 ; Fable 0/3.
- **Handoff précédent** : `40df7c0`.

## 5. Skills, agents et workflows suggérés

- **`audit`** sur le diff du correctif : cas (b) ci-dessus, date et type refusés, dossier, unité et contrat sans IAD couverte ; capital versé sur le même contrat (pas d'arrêt) ou un autre (arrêt) ; appelants de `dates_inconnues_vue()` ; 26 couples ; mutants. La reprise unique a eu lieu : un nouveau constat bloquant ou majeur est un arrêt et une question.
- **`docwriter`** : complément minimal ci-dessus. **`architect`** : consignation, une fois.
- La revue finale complète et `/code-review` sont faites sur `d01049c` : seul le diff postérieur est à revoir.
