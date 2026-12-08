# Handoff — claude/rentes-a-constituer (8 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `31d2c76` (dernier commit avant ce handoff).
>
> **Batteries** (sur l'arbre des corrections `9f9d5e3`, dont le code et les tests sont identiques à `31d2c76` ; depuis, seuls des documents et `DESCRIPTION` ont changé)
> - `Rscript tests/test_reproductibilite.R` : 184 OK, 0 ECHEC, 1 ATTENDU (#262), 0 SUCCES INATTENDU ; quinze couples sans écart à leur référence (mesure d'`audit`, dernier tour).
> - `Rscript tests/concordance_doc_moteur.R --strict` : 45 OK, 0 ECHEC (mesure d'`audit`, puis de `docwriter` après `bcf85a6`).
> - Les 13 scripts `tests/controles/*.R` : tous EXIT 0 ; `commit_reference.sh main..HEAD` : 46 commits conformes.
> - Unitaires en isolé : `base_construite_rentes.R` 144 OK (145 annoncé par `coder` sous `test_unitaires.R`, écart non mesuré, vraisemblablement la ligne d'exécution du fichier), `engagement.R` 258 OK, 1 ATTENDU (#189), `controles.R` 449 OK. La batterie unitaire complète (plus de 30 minutes) n'a pas été lancée localement : c'est le job « Tests (R 4.3.3) ».
> - Compilation pdfLaTeX en trois passes (après `bcf85a6`) : 0 erreur, 0 Overfull, 0 référence indéfinie.
>
> **CI**
> - `31d2c76` : « Contrôles du dépôt » et « Documents LaTeX » verts ; « Tests (R 4.3.3) » et « Invariance du bilan » en cours à la rédaction (le push de ce handoff les annule ; ils tournent sur ce commit, au code identique).
> - `bcf85a6`, `e73305e` : runs annulés par les commits suivants ; « Contrôles du dépôt » et « Documents LaTeX » verts sur `bcf85a6`.

## 1. Suite prévue

La branche est terminée. Il reste à la session ou au mainteneur :

1. **CI verte** sur le commit de ce handoff (les quatre jobs, dont « Tests (R 4.3.3) »).
2. `bash .claude/outils/controle_handoff.sh origin/claude/rentes-a-constituer` au statut 0 ; cases de la PR #314 cochées, sortie du script citée.
3. **Sortie du brouillon** de la PR #314, puis fusion par le mainteneur (commit de fusion).
4. Après la fusion : vérifier que #315, #100, #116, #316 et #299 sont fermées ; point d'étape d'`architect` en premier commit de la branche suivante (M1124). La prochaine branche n'est pas décidée : B4c `claude/tardifs-rentes` est candidate (feuille de route, § 1.30, puce « Suite »).

## 2. En cours, et pourquoi

Rien d'engagé. Points relevés et laissés hors de la branche, faute d'objet ou de décision :

- **Cas limite de D10f non mesuré** (réserve d'`actuary`, validation de `bcf85a6`) : une rente de conjoint de classe non déterminée n'est pas comptée dans `n_conj` ; si le verdict D10f du second décès est « inconnu », la ligne `R/engagement.R:2768` ajouterait le code D10f à la rente S1 seulement si une hypothèse D10f était posée sur cette ligne. Non vérifié ; un test pourrait le fixer (suivi de #316, ou d'une issue).
- **Mutation `cle` survivante** (audit, dernier tour) : `conj_ne & cle_renseignee(sin_conj)` (`R/engagement.R:3449`) n'est couvert par aucun test (rente de conjoint à `id_sinistre` vide). Le code est correct ; le cas est probablement arrêté plus tôt par les contrôles de la base (non mesuré).
- **Garde redondante** `sd_present & n_conj == 1L` : gardée et commentée (mutation équivalente).

## 3. En attente du mainteneur

- **Issue proposée par `architect`** (annotation de l'ADR 0014, `d69c251`) : « engagement : naissance imputée du conjoint écrite deux fois (D03a des rentes en service, conjoint fictif d'ouverture_ponderee) », `R/engagement.R:2678` et `:3426-3427` à `9f9d5e3` ; M1126 tenue pour l'enfant seulement ; aucun résultat faux ; circuit 3. Corps dans le rapport d'`architect` (à reprendre : titre, lieux, forme cible, critère d'acceptation aux bornes).
- **Issue proposée par `docwriter`** : compléter les catalogues `plan_incomplet` et `declaration_manquante` de la documentation (refus D03b et D03h des rentes en service, antérieurs à la branche). Mineure ; peut aussi entrer au prochain passage de `docwriter` sans issue.
- **Issues du handoff précédent, toujours non créées** (`0a16aac`, § 3) : poursuite d'études future d'un jeune enfant connu (`actuary`, rang 5) ; A (colonnes facultatives absentes dans le bilan), B (`sexe_enfant` de `structure_familiale`), C (en-tête de `tests/controles/invariance_bilan.R`).
- **Commentaire de #289** proposé par `actuary` (bénéficiaire S2a mort, connu seulement par les sources D07a) : non posté, non approuvé.
- **Branches distantes à supprimer** : `ccr-372b49e9-wypyvr` et `ccr-a51a966b-9gcpbb` (branche assignée de cette session, contenu déjà dans `main` ; suppression refusée à la session par les permissions).
- **Fichiers hors dépôt** `/repro.log` et `/conc.log`, écrits par erreur par un agent sur le conteneur ; suppression refusée par les permissions. Sans effet sur le dépôt ; disparaissent avec le conteneur.
- Issues créées le 8 décembre 2026, à ranger au prochain point d'étape (M1150) : #319, #320, #321, #322, #323.

## 4. Renvois

- PR #314 : journal des commits, résultats modifiés et escalades (complétés à la fin de branche).
- Revue finale (règle 10) : `audit` (effort `high`) et `/code-review` ; constats C1 à C3 et CR1 à CR5 ; arbitrage d'`actuary-approfondi` ; décisions du mainteneur du 8 décembre 2026 : **M1146** (décès connu d'un bénéficiaire), **M1147** (décès antérieur à la survenance), **M1148** (second décès), **M1149** (extension de R2 à D03d et D13), **M1150** (issues #319 à #323) ; `docs/feuille-de-route.md`, § 4.10 ; prochain numéro **M1151**.
- Corrections : `5cd6ce4` (#316), `ecb8b47` (#100), `9f9d5e3` (#299), avec leurs tableaux avant / après. Aucune provision totale de référence ni aucun verdict ne change.
- Documentation : `18b803b` (#100), `bcf85a6` (#316), validées par `actuary` ; spécification B4b v1.0.9 en `e73305e`.
- Feuille de route `281d139` ; ADR 0014 annoté en `d69c251` ; version `0.27.0` en `31d2c76`.
- Handoff précédent : `0a16aac`.

## 5. Skills, agents et workflows suggérés

- Fin de cette branche : aucun agent ; contrôle `bash .claude/outils/controle_handoff.sh origin/claude/rentes-a-constituer`, puis CI.
- Branche suivante : `architect` (point d'étape en premier commit) ; `regulatory` puis le mainteneur pour #319 (règle des comourants) avant tout code.
- Leçons de cette session :
  - les agents de réalisation ne lançaient que les fichiers de tests touchés ; deux contrôles du dépôt (`appariements_cles.R`, `graphe_modules.R`) ont échoué sans qu'ils le voient : demander d'office les 13 scripts `tests/controles/*.R` à `coder` ;
  - un redémarrage du conteneur peut perdre les rapports d'agents en cours et les bibliothèques du scratchpad ; sauvegarder le diff non commité avant chaque délégation longue.
