# Handoff — claude/incapacite-en-cours (12 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré à la tête `483dc3e`, dernier commit avant ce handoff, avec les rangs 0 à 4b faits.
>
> **CI**
> - `8c822e2` (rang 3) : quatre jobs verts. Tests : 4 583 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité : 188 OK, 1 ATTENDU ; concordance : 45 OK ; invariance du bilan `--complet` : 6 OK.
> - `dc1f813` (rang 4a) : quatre jobs verts. Tests : 4 595 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité : 188 OK, 1 ATTENDU ; concordance : 45 OK.
> - `89f4381` (code du rang 4b, `f8ae1bc`) : Tests **en échec** (4 655 OK, 1 ECHEC, 5 ATTENDU). L'échec vient du point 2 du § 5.10 : l'empreinte écrite en dur était mesurée sur le poste en `serialize()` de version 3. Corrigé par `483dc3e` (`tests:`, version 2).
> - **`483dc3e`** : quatre jobs verts. Tests : **4 656 OK, 0 ECHEC, 5 ATTENDU** ; reproductibilité : **198 OK, 4 ATTENDU** (I1 à I3 `a_produire`, #262) ; concordance : 45 OK ; invariance du bilan verte (job 150705376605).
>
> **Batteries du rang 4b**, mesurées sur l'arbre final par la session et les agents, fichier par fichier ; la batterie unitaire complète dépasse les limites du conteneur.
> - Harnais :
>   - `base_construite_arret` : 75 OK ;
>   - `engagement` : 270 OK, 1 ATTENDU ;
>   - `plan` : 490 OK ;
>   - `garanties` : 85 OK ;
>   - `calculer_provisions` : 343 OK, 1 ATTENDU ;
>   - `donnees` : 999 OK, 2 ATTENDU ;
>   - `controles` : 449 OK ;
>   - `references` : 16 OK.
> - Reproductibilité : 198 OK, 0 ECHEC, 4 ATTENDU (I1 à I3 `a_produire`, et #262).
> - Concordance `--strict` : 45 OK.
> - Les treize `tests/controles/*.R` sont au statut 0.
> - Les quinze couples existants sont `identical()` hors empreinte du code, `dc1f813` contre l'arbre final, mesuré par la session.

## 1. Suite prévue

1. **Lire la CI du commit de ce handoff.** Attendu, comme sur `483dc3e` : unitaires 4 656 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 198 OK, 4 ATTENDU. Un écart est un point de décision.
2. **Rang 4c** (plan, P1 ; ADR 0011, points 18 (a) et 25) : régénérer les références des couples I1, I2 et I3 **sur la CI seule**, par le workflow de régénération, en enfant direct. Le visa est donné (M1227). La session principale de cette branche, porteuse des références, commite alors `tests:`. La plateforme est consignée dans le message. Les couples passent de `a_produire` à `produit` (`tests/references.R:42`).
3. **Fin de branche** (plan, P4) :
   - revue finale complète (`audit` en `effort: "high"`, et `/code-review`) ;
   - passage unique de `docwriter` : un commit `docs:` par issue, #348, #350, #351, #345, puis #352 ;
   - reports listés au plan, P4, point 4 (d) à (n), ajoutés par `89f4381` ;
   - validation par `actuary-approfondi`, et par `regulatory` pour 143-12, le rattachement et la date du droit ;
   - version `0.30.0` ;
   - contrôle des mots-clés de fermeture (P4.5) ;
   - handoff de fin de branche.

## 2. En cours, et pourquoi

Rien n'est en cours dans l'arbre : il est propre à `483dc3e`. Ce qui suit n'est écrit nulle part ailleurs.

- **Durée des batteries.** Les règles du handoff `e2168dc`, § 2, valent toujours.
  - La batterie unitaire complète et `invariance_bilan --complet` reviennent à la CI.
  - En local : installer par `R CMD INSTALL -l <lib> .`, puis sourcer un fichier de `tests/unitaires/` à la fois.
  - Chaque push annule les jobs R en cours : pousser groupé.
- **Couples existants.** Leur liste est filtrée sur `COUPLES_REFERENCE$etat == "produit"`. Les couples I1 à I3 n'existent pas sur une tête antérieure à `f8ae1bc`. Installer la tête par `git archive` contre l'arbre de travail, sourcer les `tests/` de chacun, puis comparer par `identical()` après retrait de `fiche$empreintes$code`.
- **Corrections faites par la session après épuisement de la reprise.** Ce sont de petits correctifs, revus par l'audit qui les a signalés :
  - au rang 4a, zéros exacts à tolérance nulle (#110) ;
  - au rang 4b, commentaire de `entree_u` et test de la contrepartie du constat A.
  
  Ils sont notés dans les messages de commit. La revue finale doit les relire comme le reste du diff.
- **Retouche du noyau du rang 4a, portée par `f8ae1bc`.** `.horloge_rente()` rend `fin()`, et `.arrerages_rente()` calcule `k_fin <- max(k0, h$fin(...))`. Sans cette retouche, I1, I2 et I3 sont arrêtés `hors_axes`. Elle est neutre sous l'horloge des âges : `audit` a rejoué 723 appels de `vap_rente()` et obtenu `identical()`. `docwriter` doit la décrire au point 4 du noyau.
- **Empreintes écrites en dur.** Une empreinte de `serialize()` de version 3 n'est pas portable entre le poste et la CI, même en R 4.3.3 : l'en-tête porte l'encodage natif (cause *supposée*, confirmée seulement par le passage au vert de `483dc3e` en version 2). Une empreinte nouvelle s'écrit en version 2, ou se mesure sur la CI.
- **`regulatory` incomplet.** Légifrance répondait 403 le 12/12, et l'extraction LEGI n'a pas abouti. R343-7 et L310-1 ne sont donc pas relus, et le rattachement à la PSAP n'est établi que par 143-9 et 143-10 du recueil ANC 2025. À reprendre au passage de `regulatory` en fin de branche.

## 3. En attente du mainteneur

- **Issues proposées, non créées** (`docs/feuille-de-route.md`, § 3, lignes ajoutées par `89f4381`) :
  - (i) constat C d'`actuary` : un arrêt sorti au plus tard à l'arrêté, sans service ouvert, n'est pas valorisé ; destination proposée B5d ;
  - (ii) factorisation de l'appariement de D08, partagé par `.verdict_d08_brut()` et `survenance_rattachement_d08_vue()` (audit R2) ;
  - (iii) question d'`audit` : un montant d'ouverture de 0 en S4 doit-il être couvert par D09 ?
- **E-3** (`inst/extdata/dictionnaire/colonnes.csv:89`, définition de `sinistres.date_survenance`) : la corriger dans B5a, alors que ce fichier est hors du périmètre attendu, ou ouvrir une issue.
- **Repris du handoff `e2168dc`, toujours non créés** :
  - l'issue `indet_ev` d'`actuary` ;
  - l'utilitaire `.cibles_ij()` d'`audit` ;
  - le script `controle_mots_fermeture.sh` d'`architect`.

## 4. Renvois

- **PR #353** : périmètre ; commits ; journal des escalades et des circuits des rangs 3, 4a et 4b, dont la relance ciblée de `regulatory` (limite de 60 tours).
- **Fiche** : `docs/feuille-de-route.md`, § 1.33.
  - Décisions jusqu'à **M1229** : M1227 (visa du rang 4b), M1228 (Q7 (a)), M1229 (E-1). **Prochain numéro : M1230**.
  - Compteur Fable : 0/3.
- **Commits de cette session** :
  - `e0dbb18`, `8c822e2` : rang 3 (#351) ;
  - `dc1f813` : rang 4a (noyau, #345) ;
  - `f8ae1bc`, `524ca96` : rang 4b (poste, #345 ; tableau avant / après dans le message de `f8ae1bc`) ;
  - `89f4381` : consignation de M1227 à M1229 ;
  - `483dc3e` : empreinte de C1 en `serialize(version = 2)`, qui corrige la CI de `89f4381`.
- **Issues créées** :
  - #355 : loi de 600-3 publiée, non croissante aux âges 62 à 66 ;
  - #356 : règle D03a de l'assuré, au plan de B5b.
- **Spécification** : `docs/specifications/b5-arret-de-travail-v1.md`, § 5 et § 5.10. Les points de fin de branche sont au plan, P4, point 4.

## 5. Skills, agents et workflows suggérés

- **Rang 4c** : workflow `.github/workflows/regenerer-references.yml`, lancé par la session principale. Aucun agent.
- **Fin de branche** :
  - `audit` (`effort: "high"`) et `/code-review` sur `git diff main...HEAD` ;
  - puis `docwriter` une seule fois ;
  - puis `actuary-approfondi` et `regulatory` (relance sur R343-7 et L310-1).
- **Avec les agents** : briefs resserrés. `regulatory` a atteint sa limite de 60 tours au rang 4b : lui fixer d'emblée les sources à lire et le format du rendu.
