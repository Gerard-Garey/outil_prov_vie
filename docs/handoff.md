# Handoff — claude/double-effet-reliquats (31 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `26f5125`, version `0.36.0`. **Rangs 1 (#436), 2 (#447) et 2r faits** ; restent les rangs 3 à 5 et la fin de branche. CI de `26f5125` **verte, 12 contrôles, 17 min** (run 52978013311) : unitaires 5 894 OK et 5 ATTENDU (somme des quatre parts), reproductibilité 281 OK et 1 ATTENDU, concordance 45 OK, invariance 2 326 appels, 0 ECHEC. CI de ce handoff non lue.

## 1. Suite prévue

Terminer B6r. Plan : `docs/feuille-de-route.md`, § 1.40. Règles, valeurs attendues et tests : `docs/specifications/b6r-reliquats-v1.md` `0.1.2`, **visée** ; aucun nouveau visa 0d n'est attendu.

1. **Rang 3, #434** (première action) : § 3 de la spécification. `coder-approfondi`, `audit` léger, validation `actuary`. Aucune référence ne doit changer.
2. **Rang 4, #440** : § 4. Mêmes agents, puis `regulatory` en aval. Aucun montant ne change ; des lignes d'indicateur nouvelles dans C3, C4 et E2.
3. **Rang 4r** : régénération par la CI, visa d'`actuary` (ADR 0011, point 10), même procédure que `af51b26`.
4. **Rang 5, #438** : § 5. Aucun écart attendu sur les 26 couples.
5. **Fin de branche** : `docwriter` (un commit par issue), validation d'`actuary` et de `regulatory`, annotation de l'ADR 0011, version `0.37.0`, revue finale complète (règle 10), handoff, sortie du brouillon.

## 2. En cours, et pourquoi

Rien d'engagé ; arbre propre, tout est poussé. À savoir :

- **Commit de référence** : il suit directement le commit calculé. Entre le lancement du run et ce commit, garder toute autre modification hors commit, même si un hook de fin de tour demande de la commiter.
- **Un push annule la CI en cours** : « Invariance du bilan » ou « Tests » ressort alors en échec sur l'ancien commit. Vérifier que le run est `cancelled` avant de chercher une cause.
- **Décompte unitaire** : le conteneur en donne 13 de plus que la CI (5 907 contre 5 894) : témoins de la voie git, joués dans « Contrôles du dépôt ».
- **Rang 3** : `tests/unitaires/base_construite_maintien.R:963` déclare 0,7 pour un seul des deux postes ; ce test est à reprendre.
- **Scripts de mesure de la spécification** non versés dans `tests/contre_verification/` : ils dépendaient d'un prototype hors dépôt, perdu avec le conteneur. Les valeurs attendues des rangs 1 et 2 sont en dur dans les tests ; celles des rangs 3 à 5 sont dans la spécification.
- **Pour `docwriter`** : surface d'impact dans les messages de `573d5ab` et de `0bf81b2`. D07 (a), la description de `.cas_d07a()` ne dit pas encore que le lien vers l'assuré lui-même est écarté.

## 3. En attente du mainteneur

Rien de bloquant : aucun visa du mainteneur n'est prévu avant la fusion, sauf changement d'un total. La sortie du brouillon et la fusion viendront en fin de branche.

## 4. Renvois

- **PR #457** (brouillon) : tableaux avant / après, visas, Fable 0/3 ; commentaire de visa du rang 2 : issuecomment-8254630808.
- **Rang 1** : `573d5ab`, `55ad622`, `4194c40`. **Rang 2** : `0bf81b2`, `917a230`. **Rang 2r** : `af51b26`, run 52968845804.
- **Décisions** : M1490 à M1502, § 4.13 et § 4.14 ; prochains numéros **M1503** et **Q-334**.
- **Après B6r** : lot **B4bs** (M1493), puis B6c. #452 et #455 rangées (M1498) ; #397 commentée (M1497).
- **Handoff précédent** : `23e7d6f` (B6b).

## 5. Skills, agents et workflows suggérés

- `coder-approfondi`, d'office (circuit 1), puis `audit` et `actuary` ; `regulatory` au rang 4.
- `architect` : consignation après chaque rang ; annotation de l'ADR 0011 en fin de branche.
- `docwriter`, puis `audit` en effort `high` et `/code-review` pour la revue finale.

**Conteneur** : `export LC_ALL=C.UTF-8` avant R. Batterie unitaire complète : environ 40 min ; reproductibilité : plus de 10 min, à lancer en arrière-plan.
