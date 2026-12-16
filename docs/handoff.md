# Handoff — claude/invalidite-passage (16 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `317265c` (dernier commit avant ce handoff). Batteries : CI de `307395c` verte (run 49668021214 : unitaires 4797 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 226 OK, 0 ECHEC, 1 ATTENDU ; concordance 45 OK) ; depuis, le code n'a changé que d'un commentaire (`4702c8f`) et de la version (`7e26765`) ; concordance `--strict` remesurée sur `317265c` : 45 OK, 0 ECHEC. Batterie unitaire complète locale sur le code final : non relancée par la session (deux passes interrompues par des redémarrages du conteneur) ; dernière passe locale complète : 4799 OK, 0 ECHEC, 5 ATTENDU sur `c08b267`. **La CI qui fait foi pour la fin de branche est celle du commit de ce handoff.**

## 1. Suite prévue

La branche est terminée : les cinq issues du périmètre (#376, #349, #356, #368, #377) sont traitées. Suite :

1. Relever la CI du commit de ce handoff (quatre jobs verts attendus ; décomptes ci-dessus). Un écart est un point d'arrêt.
2. Sortie du brouillon de la PR #373 (fait par la session si la CI est verte), puis fusion par le mainteneur (commit de fusion).
3. Après la fusion : vérifier que #376, #349, #356, #368 et #377 sont fermées ; fermer #378 par un commentaire qui cite les commits de correction (M1257) ; point d'étape d'`architect` en premier commit de la branche suivante (M1124).

## 2. En cours, et pourquoi

Rien d'engagé hors commits. Points écrits nulle part ailleurs :

- **Batterie unitaire locale** : la session ne l'a pas relancée sur `52773bd` et suivants ; la CI de `307395c` (même code au commentaire près) l'a passée. Si la CI du handoff échoue, partir de là.
- **Questions de fond restées sans suite, non bloquantes** (relevées par `audit` et `coder-approfondi`, laissées en l'état) : priorité de signalement de la classe ouverte face à une ligne fermée courte dans `.controler_anc_600_2()` (ordre « première ligne fautive » retenu) ; erreur interne « paliers d'âge et catégorie » placée dans `.rentes_calcul()` et non dans `.paliers_parametre()` ; rente à la fois hors population et arrêtée pour un autre motif : pas de ligne `borne_loi_maintien` (poste arrêté de toute façon).
- **Constat hors périmètre non transformé en issue** (choix du mainteneur, 16/12/2026) : `age_fin_service` > 200 fait échouer `calculer_provisions()` par une erreur R brute (`date_atteinte_age()`), déjà sur `main`, indemnités journalières comprises.
- **Corps de la PR** : la ligne du journal du 13/12 contient « (Closes #369) » ; #369 est déjà fermée, sans effet.
- **Fichiers parasites hors dépôt** : trois journaux de 76 octets à la racine du conteneur (`/c2_*.log`), écrits par erreur par un agent ; suppression refusée par le contrôle de sécurité ; ils disparaissent avec le conteneur.

## 3. En attente du mainteneur

- Fusion de la PR #373.
- Fermeture de #378 après la fusion (M1257).
- Triage des issues créées pendant la branche : #379 à #388 (#388 porte `ready-for-human` : portée de E3.4).

## 4. Renvois

- **PR #373** : journal, résultats modifiés, relances.
- **Décisions** : M1261 à M1275 (`docs/feuille-de-route.md`, § 4.11 ; visa des totaux M1271 ; M1268 annotée par M1274) ; prochain numéro **M1276**.
- **Spécification** : `docs/specifications/b5b-invalidite-v1.md`, version **0.1.7**.
- **Commits** : rang 4a `4b0744b`, `6353eba` ; rang 4b `c08b267` (tableau avant / après visé) ; rang 4c `51b6142` (commit de référence, enfant de `c08b267`, run 49611067189), `02d72b3` ; revue finale `44fbdef`, `52773bd`, `4702c8f` ; documentation `e76c54d`, `f924c59`, `44b7e23`, `307395c`, `da499d7` ; version `7e26765` ; annotations `317265c`.
- **Totaux nouveaux** (comptes sociaux, `invalidite`) : I4 193 178,6201813833 ; I5 608 904,4016137632.
- **ADR annotés** : 0007, 0009, 0010, 0011, 0014 (16/12/2026).
- **Handoff précédent** : `57a56d8`.

## 5. Skills, agents et workflows suggérés

- Après la fusion : `architect` (fiche de base) pour le point d'étape et la branche suivante.
- Aucun workflow.
