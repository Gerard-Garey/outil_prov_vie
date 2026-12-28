# Handoff — claude/double-effet-ouverture (28 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `84a4b0d`, version `0.35.0`. **Rangs 4a et 4b faits**, commités ; le rang **4c** (références) ne l'est pas. Dernière CI verte lue en entier : `7d8acf1`, **avant** le code du rang 4b. **La batterie unitaire complète n'a pas encore jugé `e327f5a`.** En local sur ce code : fichiers unitaires touchés sans échec, contrôles 13 sur 13, concordance 45 OK, 24 couples sur 26 `identical()` hors empreinte du code ; reproductibilité 275 OK, 1 ATTENDU et **4 ECHEC attendus** (E1 et E2, références à régénérer). La CI de ce handoff sera donc **rouge** sur la reproductibilité, et sur elle seule.

## 1. Suite prévue

Branche **B6b**, PR brouillon **#444**. Dans l'ordre :

1. **Lire la CI de la tête** : batterie unitaire à 0 ECHEC, 4 ECHEC en reproductibilité (E1, E2) et aucun autre. Relever la durée du job : **au-delà de 160 min, arrêt et question** (plan, P8).
2. **Rang 4c**, session principale, **avant tout autre commit** : lancer `regenerer-references.yml` sur la branche, à sa tête ; placer l'artefact sous `tests/reference/` ; commit de référence, enfant direct du commit calculé (ADR 0011, points 18 à 20). Visa déjà donné : commentaire de la PR (rubrique 4). Attendu : **E1 677 969,6387346634, E2 706 562,6416469342**, 24 autres totaux inchangés. Tout autre écart arrête.
3. **Rang 5a (#446)**, puis **5b** (poste `tardifs`, **visa** des totaux ; attendus finals 679 193,41 et 706 562,64) et **5c** (seconde régénération). Spécification, § 7 et § 10.2 ; plan, P1.
4. Fin de branche.

## 2. En cours, et pourquoi

- **Rien n'est en suspens dans l'arbre.** Le mainteneur a demandé le handoff avant le rang 4c.
- **Durée de la CI**, job « Tests (R 4.3.3) » : 129, 146, 136 et 106 min sur `baa1f7a`, `fd70176`, `e0b0b97` et `7d8acf1` ; entre les deux derniers, ni le package ni les tests n'ont changé. Le rang 4b ajoute environ 4 min de tests en local (section #443 et suivantes : 1 min 50 à 5 min 45). Le workflow de régénération, limité à 180 min, rejoue la batterie unitaire. Restent à alléger, hors du § 10.1 : « capitaux dus » 168 s, « arrêts et refus » 94 s, « indicateurs » 78 s (local).
- **La règle du porteur (§ 5.6) a encore grossi** : cinq révisions de fond de la spécification dans la session, chacune née d'un cas que ni le texte ni l'énumération ne montraient (assuré à deux contrats, plusieurs décès, conjoint non retenu, valeur refusée). `enumeration.R` ne représente toujours qu'**un** contrat, sans doublon de sinistre.
- **À voir en revue finale** : `.sexe_d03b()` et `.sexe_conjoint_fictif()` écrivent la même règle (doublon antérieur) ; condition `!is.null(declare)` de `.regle_porteur()` sans test.

**Conteneur** : `export LC_ALL=C.UTF-8` avant toute commande R, consignes aux agents comprises. Batterie unitaire complète : laissée à la CI. Un push annule la CI en cours : grouper les commits. Le script de comparaison des 26 couples n'est pas versé : deux installations du package, `calculer_couple(entrees_couple(i))` pour chaque couple, `identical()` après retrait de `fiche$empreintes$code`.

## 3. En attente du mainteneur

- **Visa à venir** : rang 5b, totaux de E1 et E2.
- **Lots** (*proposés*, au prochain point d'étape) : **B4bs** = #450, #451, #453, #454, #321 ; #452 dans **Bdr-h**.
- **Locale des batteries** : `CLAUDE.md`, `README.md` et `BATTERIES` de `circuit-technique.js` donnent les commandes sans `LC_ALL=C.UTF-8`, que la batterie unitaire exige depuis #433. Aucune issue créée.
- **Poste du mainteneur** : si R n'y est pas en UTF-8 (`Rscript -e "l10n_info()"`), la batterie unitaire s'y arrête ; comportement sous Windows non vérifié.

## 4. Renvois

- **Fiche, plan, brief et journal** : `docs/feuille-de-route.md`, § 1.39 ; décisions **M1477 à M1482** (§ 4.13), Q-328 soldée ; prochains numéros **M1483** et **Q-329**.
- **Spécification** : `docs/specifications/b6b-double-effet-ouverture-v1.md`, `0.1.21`.
- **Commits** : rang 4a `3944cc2`, concordance `f53769a` ; allègement des tests `e0b0b97` ; rang 4b `e327f5a`, énumération `7e7bb51`, concordance `b8d1498` ; consignation `84a4b0d`.
- **Tableaux avant / après** : corps de la PR #444 et message de `e327f5a`. **Commentaire de visa du rang 4b**, à citer dans le commit de référence : https://github.com/Gerard-Garey/outil_prov_vie/pull/444#issuecomment-8162724658
- **Issues créées** : #453 et #454 (rentes à constituer, mêmes défauts que ceux corrigés ici).
- **Fin de branche, `docwriter`** : liste des passages devenus faux au § 1.39, que la concordance ne détecte pas ; deux constats de `regulatory` au même endroit.
- **Escalades et relances** : corps de #444 ; Fable 0/3.
- **Handoff précédent** : `baa1f7a`.

## 5. Skills, agents et workflows suggérés

- **Rangs 5a et 5b** : `coder-approfondi` d'office (circuit 1), puis `audit` léger, `actuary-approfondi` et `regulatory` en parallèle sur l'arbre non commité. Au rang 4b, `audit` et `actuary` ont trouvé des montants perdus en silence que les tests ne voyaient pas : leur demander d'essayer des valeurs refusées, des dates inconnues et des sinistres en double.
- **Concordance** : `docwriter`, commit `docs:` minimal aussitôt après chaque commit `moteur:` (exception de la règle 9).
- **Consignation** : `architect`, routine, une fois par rang.
