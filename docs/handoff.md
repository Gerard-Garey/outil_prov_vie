# Handoff — claude/double-effet-ouverture (28 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `3afa564`, version `0.35.0`. **Rangs 4c et 5a faits**, commités ; les rangs 5b et 5c ne sont pas commencés. En local, sur le code du rang 5a **avant** la reprise d'audit : reproductibilité 279 OK, 0 ECHEC, 1 ATTENDU. Sur le code final : fichiers unitaires touchés par la reprise sans échec, contrôles 13 sur 13, concordance 45 OK, R1, R4 et E1 `identical()` hors empreinte du code. Batterie unitaire complète : non lancée en local, **laissée à la CI de ce handoff**, non encore lue. Dernière CI lue en entier : `ed011e5`, unitaires 5 763 OK et 0 ECHEC, 4 ECHEC attendus en reproductibilité, que `8b76cb9` lève.

## 1. Suite prévue

Branche **B6b**, PR brouillon **#444**. Dans l'ordre :

1. **Lire la CI de la tête**. Attendu : tout vert, reproductibilité comprise. Relever la durée du job de tests : **au-delà de 160 min, arrêt et question** (plan, P8).
2. **Poser Q-329 au mainteneur** (rubrique 3) si elle n'est pas tranchée, puis faire porter par `actuary` ses quatre points (A, B, F, I) dans une révision de la spécification, **avant le code**.
3. **Rang 5b (#446)**, poste `tardifs` : « Brief du rang 5b », feuille de route, § 1.39. Attendus : E1 **679 193,41**, E2 **706 562,64** inchangé, 24 autres couples `identical()`. **Visa du mainteneur** avant le commit.
4. **Rang 5c**, seconde régénération : même déroulé qu'au 4c (rubrique 2).
5. Fin de branche : `docwriter`, validations, annotations d'ADR, version `0.36.0`, revue finale complète, handoff.

## 2. En cours, et pourquoi

- **Rien n'est en suspens dans l'arbre.** Le mainteneur a demandé l'arrêt après le rang 5a.
- **Risque principal du rang 5b** : des montants faux ou perdus sans erreur. Le brief en liste cinq (A à E), à donner aussi à `audit`. Le chemin des rentes ne se recopie pas tel quel (point E).
- **Régénération, déroulé qui a marché au 4c** : lancer `regenerer-references.yml` par `gh api …/dispatches` dès le push, en parallèle de la CI, le workflow étant en lecture seule (1 h 50) ; ne commiter qu'après lecture de la CI ; `git add tests/reference` seul, l'arbre pouvant porter d'autres travaux ; `commit_reference.sh` avant de pousser. HEAD ne doit pas avancer entre le lancement et le commit.
- **À voir en revue finale**, en plus de la feuille de route : `.sexe_d03b()` et `.sexe_conjoint_fictif()` écrivent la même règle ; `!is.null(declare)` de `.regle_porteur()` sans test ; `.cout_moyen_capital()` garde sa propre écriture des premiers arrêts et de s² (antérieure à la branche).

**Conteneur** : `export LC_ALL=C.UTF-8` avant toute commande R, consignes aux agents comprises. Un push annule la CI en cours : grouper les commits. Comparaison des 26 couples, script non versé : deux installations du package, `calculer_couple(entrees_couple(i))`, `identical()` après retrait de `fiche$empreintes$code`.

## 3. En attente du mainteneur

- **Q-329, avant le code du rang 5b** : dans la moyenne du coût des décès tardifs, que faire d'un dossier dont le conjoint est mort à une date inconnue ? (a) arrêter le poste, *recommandé* ; (b) garder le dossier, avec un signalement ; (c) l'écarter, avec un signalement. Texte complet : feuille de route, § 4.4.
- **Visa à venir** : rang 5b, total de E1.
- **Lots** (*proposés*, au prochain point d'étape) : **B4bs** = #450, #451, #453, #454, #321 ; #452 dans **Bdr-h**.
- **Locale des batteries** : `CLAUDE.md`, `README.md` et `BATTERIES` de `circuit-technique.js` donnent les commandes sans `LC_ALL=C.UTF-8`, que la batterie unitaire exige depuis #433. Aucune issue créée.
- **Poste du mainteneur** : si R n'y est pas en UTF-8 (`Rscript -e "l10n_info()"`), la batterie unitaire s'y arrête ; comportement sous Windows non vérifié.

## 4. Renvois

- **Fiche, plan, briefs et journal** : `docs/feuille-de-route.md`, § 1.39 ; prochains numéros **M1483** et **Q-330**.
- **Spécification** : `docs/specifications/b6b-double-effet-ouverture-v1.md`, `0.1.21` ; rang 5b : § 4.3, § 7, § 8.3 à § 8.5, § 9.3, § 10.2.
- **Commits** : références `8b76cb9` (run 52382903540) ; rang 5a `0f72045`, concordance `aec9ea0` ; consignation `3afa564`.
- **Tableaux avant / après, escalades et relances** : corps de la PR #444 ; Fable 0/3.
- **Fin de branche** : liste pour `docwriter`, ADR 0010 et 0013 à annoter, `CONTEXT.md:146` à corriger : § 1.39.
- **Handoff précédent** : `ed011e5`.

## 5. Skills, agents et workflows suggérés

- **Avant le code** : `actuary`, révision de la spécification ; `architect` pour la consigner.
- **Rang 5b** : `coder-approfondi` d'office (circuit 1), puis `audit` léger, `actuary-approfondi` et `regulatory` en parallèle sur l'arbre non commité. Demander à `audit` des valeurs refusées, des dates inconnues, des doublons, une IAD, et des mutants : au rang 5a, les mutants ont montré des filtres sans test.
- **Concordance** : `docwriter`, commit `docs:` minimal aussitôt après le commit `moteur:` (exception de la règle 9).
- **Consignation** : `architect`, routine, une fois par rang.
