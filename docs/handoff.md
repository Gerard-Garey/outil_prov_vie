# Handoff — claude/invalidite-a-constituer (22 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `1c3901c` (dernier commit avant ce handoff ; dernier commit de `R/` : `3dfb370` ; version 0.33.0 en `b5d20cf`). Batteries (conteneur, `LC_ALL=C.UTF-8`, tête `1c3901c`) : reproductibilité **242 OK, 0 ECHEC, 1 ATTENDU** (#262) ; concordance `--strict` **45 OK**. Batterie unitaire complète : non lancée sur place (durée), seulement `plan.R` et les fichiers d'invalidité, d'attente et d'arrêt, sans échec (rapporté par `coder-approfondi` et `audit`) ; la CI du commit de ce handoff fait foi. Dernière CI entièrement verte avant lui : `f44b597` (run 50942850050).

**Attention, conteneur** : la locale par défaut est `C` ; lancer les batteries sous `LC_ALL=C.UTF-8` (#407). Le job « Tests » de la CI dure environ 1 h 30, et tout push sur la branche annule le run en cours (`cancel-in-progress`).

## 1. Suite prévue

La branche B5f est terminée ; la PR **#402** attend la fusion par le mainteneur (commit de fusion).

À la fusion, la session :

1. vérifie que #392, #332, #381, #385 et #370 sont fermées ;
2. ferme **#395** par un commentaire qui cite `2bbbb9a`, `37936ad`, `710c586` et `b9e04b2` (M1325) ;
3. demande au mainteneur la branche suivante, puis l'ouvre avec le **point d'étape en premier commit** (`architect`) : rangement de #406 à #411, archivage de la fiche § 1.36, archivage du § 3 non fait au point d'étape précédent. L'ordre des branches est dans la feuille de route, § 2 ; aucune n'est choisie.

## 2. En cours, et pourquoi

- **Aucun travail non commité.**
- **Contrôle de M1341 ajouté en toute fin de branche** (`3dfb370`) : décision du 19/12/2026 jamais codée, relevée par `architect-approfondi` en annotant l'ADR 0007. La session l'a exécutée sans reposer la question (Q-269, soldée) ; le mainteneur en est informé. Le contrôle ne lit que les garanties du périmètre du plan et compare sans tolérance (0,1 + 0,2 diffère de 0,3), comme QB4b-5.
- **Test facultatif non ajouté** (audit de `3dfb370`, mineur) : ordre inversé des postes, et deux valeurs différentes avec `incapacite` hors du périmètre ; comportements mesurés, conformes.
- **Remarques non reprises** (`regulatory-approfondi` et `docwriter`, sans correction demandée) : le commentaire de `FAMILLES_ANC_143_12` (`R/garanties.R`) dit la lettre « non modifiée depuis », ce qui repose sur la version de l'ANC pour 2020-11, dont le JO n'est pas lu ; `docs/specifications/b2-capital-deces-v1.md:981` garde « ne change jamais en place » (#370, texte historique).
- **Signalement inchangé** : `.TOLERANCE_LOI_ENFANT` et `.TOLERANCE_VARIANCE_RENTE` valent toutes deux 1e-12 ; aucune décision demandée.

## 3. En attente du mainteneur

- **Fusion de #402.**
- **Correctif rapide de #398** (M1326), et **#407** candidate : toujours en attente de la commande du workflow `circuit-technique`. La PR du correctif part de `main`.

## 4. Renvois

- **PR #402** : corps réécrit le 22/12/2026 (résultats modifiés, commits, contrôles).
- **Fiche et journal** : `docs/feuille-de-route.md` § 1.36 ; décisions M1322 à **M1371** au § 4.12 ; prochain numéro **M1372**, prochaine question **Q-271**.
- **Commits de cette session** : `3dfb370` (M1341) ; `eae2827`, `3ae2d82`, `3801845`, `2de5bee`, `37936ad`, `04bd693` (`docwriter`, un par issue) ; `4e06d3c` (corrections de la validation) ; `b9e04b2` (spécification 0.1.6) ; `6b3f502` (commentaires, #370) ; `710c586` (annotations) ; `b5d20cf` (version) ; `1c3901c` (M1371).
- **Issue créée** : **#411** (D06 sous H `regle` sans effet hors des fins de service, sens non prudent en comptes sociaux), sur accord du mainteneur (Q-270 (a), M1371) ; limite déclarée dans la documentation.
- **Handoff précédent** : `5377008`.

## 5. Skills, agents et workflows suggérés

- `architect` (point d'étape ; fiche `-approfondi` si un signal de `docs/agents/routage.md` § 3 est présent), puis `architect-approfondi` pour le plan 0a de la branche choisie.
- `circuit-technique` pour #398, seulement sur commande du mainteneur.
