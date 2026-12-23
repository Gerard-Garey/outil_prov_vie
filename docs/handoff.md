# Handoff — claude/maintien-garantie-deces (23 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `ae35316` (dernier commit de `R/` : `96382d5`). Sur l'arbre de `96382d5` : `base_construite_maintien.R` **185 OK**, 0 ECHEC ; reproductibilité **258 OK**, 0 ECHEC, 1 ATTENDU (#262). Sur `ae35316` : concordance `--strict` **45 OK**. **Batterie unitaire complète non lancée sur cette tête** (près de deux heures) : la CI du commit de ce handoff la donnera ; dernière mesure complète, CI de `852d75a` : 5 230 OK, 0 ECHEC, 5 ATTENDU.

**Conteneur** : locale `C` par défaut ; avant toute batterie, `export LC_ALL=C.UTF-8`. Un push annule le run de CI en cours.

## 1. Suite prévue

Branche B5c terminée, PR **#412** ; il reste la fusion par le mainteneur (commit de fusion).

Après la fusion : vérifier que #166, #413, #106 et #414 sont fermées, puis ouvrir la branche suivante sur commande du mainteneur, avec le point d'étape d'`architect` en premier commit (issues à ranger : #419 à #422, et celles de la rubrique 3 si elles sont créées).

## 2. En cours, et pourquoi

Rien d'engagé hors des commits.

La revue finale a corrigé la **lettre d'une spécification visée** (`0.1.9`, § 4.3), jugée par `actuary` conforme à l'intention du visa, sans question au mainteneur : un dossier d'invalidité absolue et définitive (IAD) refusé après fixation du capital retirait l'assuré du poste sans qu'aucun autre poste le provisionne. Deux classements vont au-delà de ce constat : une clôture par `prescription`, `autre` ou `extinction` laisse l'assuré dans le poste (jugement d'expert prudent) ; une clôture `regle` sans fixation l'en retire (double compte supprimé). Aucun couple de référence n'a de sinistre `iad`.

Les limites non prudentes du poste sont au § 13 de la spécification. La règle des tables de l'article 142-3 pour des assurés en arrêt n'est pas instruite ; l'enjeu est grand (coefficients de surmortalité ramenés de 2 et 4 à 1 et 1 : G1 baisse de 73 %, sensibilité à l'hypothèse et non écart au texte).

## 3. En attente du mainteneur

1. **Fusion de #412.**
2. **Quatre issues proposées, non créées** :
   - `bug` — « risque en cours : contrat individuel retiré par un sinistre `iad` refusé » (`R/risque_en_cours.R`, vers la ligne 464) : même défaut que celui corrigé ici, dans un autre poste ; non prudent ; mesuré par `actuary` sur `construite-deces-02` (poste de 4 275,99 à 1 229,55 pour CTI1) ; aucun couple concerné.
   - `bug` — « donnees : un `id_dossier` égal à la clé composite d'une unité sans dossier fausse les segments et `nombre_dossiers` » : mesure à l'ADR 0010, annotation du 23 décembre 2026.
   - `enhancement` — « maintien de la garantie décès : règle des tables de l'article 142-3 pour les assurés en arrêt » : lecture à faire par `regulatory`.
   - suite du renvoi de **M669** vers #106 (paramètre des motifs de `sortie` qui mettent fin à la période de maintien) : non créé dans le code ; la fermeture de #106 laisserait ce renvoi sans suite.
3. **Seuil de dix** de `docs/agents/revue-de-version.md` (deux mentions « À ADAPTER ») : valeur à confirmer ou à changer avant la première revue de version.
4. **Commentaire proposé sur #297**, non déposé : pour une mutuelle, les lignes `A132_1` de P3 individuel et des rentes en service ne portent pas la réserve d'interprétation. **#401** : `actuary` propose d'y ajouter le nouveau poste.

## 4. Renvois

- **Fiche** : `docs/feuille-de-route.md`, § 1.37 ; décisions **M1372 à M1395** ; prochain numéro **M1396**, prochaine question **Q-277** ; versions, § 6.
- **Spécification** : `docs/specifications/b5c-maintien-garantie-deces-v1.md`, `0.1.9`.
- **Références** : `86715bf` (run 51351607578), marques levées en `45247ab` ; visa : commentaire 7998857686 de la PR.
- **Revue finale** : correction `96382d5` ; documentation `f73624a` à `8fda74f` ; ADR `0e01e0d` ; version `2835927`.
- **Tableaux avant / après, escalades** : corps de la PR #412.
- **Handoff précédent** : `852d75a`.

## 5. Skills, agents et workflows suggérés

Après la fusion : `architect-approfondi` (point d'étape, puis plan de la branche suivante).
