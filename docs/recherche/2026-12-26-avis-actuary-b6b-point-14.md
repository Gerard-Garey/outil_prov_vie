# Point (14) : capital déjà versé sur l'IAD, puis dossier double effet ouvert sur le décès

> *Rédigé par l'agent actuary-approfondi (IA) le 26 décembre 2026, sur la spécification de B6b `0.1.4` (`e6128cb`) ; texte enregistré tel quel par la session principale. **Avis, non décision** : Q-320 est à poser au mainteneur avant le rang 3 de B6b.*

## Avis : 0, avec une ligne de signalement

**Motifs**
- **Le capital n'est dû qu'une fois.** Q-319 demandait : « provisionne-t-on un nouveau capital ? ». La réponse est non, et δ en serait un.
- **Le conjoint est mort avant l'assuré.** Un capital double effet n'est versé qu'au second décès : il n'y a plus de conjoint survivant au décès de l'assuré.
- **Précédent dans la même table.** Un dossier ouvert sur le décès vaut déjà 0 quand l'IAD est reconnue et porte le droit.
- **La ligne est nécessaire**, car la base se contredit et un dossier ouvert disparaît du total. Code proposé : `double_effet_deja_verse`, une ligne par dossier. `valeur_retenue` donne le montant écarté, `depassement` vaut vrai, et le détail donne les deux dossiers et le motif de clôture.
- Si la clôture était une erreur, sa réouverture enregistrée (`reouverture_dossier`) lève la règle : le dossier n'est plus clos.

**Effet chiffré (E1, SN1 puis SN21)** : 5 047,39 € → **0 €**. *Mesuré* : le moteur donne aujourd'hui δ = 5 047,3855802623 dans ce cas. E1 et E2 ne changent pas.

**Règle sous chaque effet**

| | `ouvre` | `n_ouvre_pas` |
|---|---|---|
| Capital versé sur l'IAD, dossier ouvert sur le décès | 0 et la ligne, que l'IAD soit reconnue, en cours ou refusée | 0 et la ligne : le paiement est un fait, même s'il contredit l'effet déclaré |
| **Cas inverse** : dossier ouvert sur l'IAD, capital versé sur le décès | 0 et la ligne ; sans cette règle, α = 5 448,79 € | 0, déjà acquis |

**À confirmer par le mainteneur.** M1462 est consignée pour les seules **unités** ; l'étendre à un dossier **ouvert** baisse encore une provision. Je propose donc une question.

**Q-320. Le capital double effet a déjà été payé sur ce contrat, mais un autre dossier double effet y est encore ouvert. Le provisionne-t-on ?**
- (a) **Non** : 0, avec un signalement qui donne le montant écarté.
- (b) Oui : le dossier ouvert garde sa valeur (5 047,39 € dans l'exemple), avec un signalement.
- **Recommandé : (a).**

## Textes à remplacer au § 5.6

**Sous (a)**

1. Règle du porteur. Remplacer « Tout le reste vaut 0. Sous `ouvre`, dans cet ordre : » par :
> Tout le reste vaut 0. **Capital déjà versé** : si un dossier double effet de l'un des deux événements est clos `regle` ou `depot_cdc` sur ce contrat, il n'y a **aucun porteur**, quel que soit l'effet déclaré ; un dossier encore ouvert vaut 0, avec la ligne `double_effet_deja_verse`. Sinon, sous `ouvre`, dans cet ordre :

2. Première précision. Remplacer « empêche toute **unité** sur ce contrat, quel que soit l'effet déclaré. » par :
> empêche toute **unité** sur ce contrat et met à 0 tout **dossier** double effet qui y reste ouvert, quel que soit l'effet déclaré. La ligne `double_effet_deja_verse` donne le montant écarté.

3. Tableau des deux dossiers. Remplacer la ligne « aucun, ou clos » et ajouter une ligne :
> | aucun, ou clos **sans capital versé** | δ | δ | δ |
> | clos, **capital versé** | 0, ligne `double_effet_deja_verse` | 0, même ligne | 0, même ligne |

4. Phrase sous ce tableau. Remplacer « Le dossier écarté porte la ligne `iad_suivie_deces`. » par :
> Entre deux dossiers ouverts, le dossier écarté porte la ligne `iad_suivie_deces`. *Cas inverse* : dossier ouvert sur l'IAD et capital versé sur le décès, 0 aussi, avec la ligne `double_effet_deja_verse`.

**Sous (b)**

1. Règle du porteur : inchangée.
2. Remplacer « Le capital n'est dû qu'une fois par (assuré, contrat) : un seul élément, le *porteur*, le provisionne. » par :
> Le capital est provisionné une fois au plus par (assuré, contrat) : un seul élément, le *porteur*, le porte. Un capital déjà versé empêche une **unité**, non un **dossier** encore ouvert.
3. Tableau des deux dossiers : même ligne « aucun, ou clos sans capital versé », et :
> | clos, **capital versé** | δ, ligne `double_effet_deja_verse` | δ, même ligne | δ, même ligne |
4. Phrase sous ce tableau :
> Entre deux dossiers ouverts, le dossier écarté porte la ligne `iad_suivie_deces`. *Cas inverse* : le dossier ouvert sur l'IAD garde α sous `ouvre`, avec la ligne `double_effet_deja_verse`, et vaut 0 sous `n_ouvre_pas`.

**Dans les deux cas** : ajouter le code au tableau des indicateurs du § 8.5.

## Autres cases face à M1462

- **Tableau par contrat** : aucune contradiction. La colonne « clos, capital versé » vaut 0 partout.
- **Tableau des deux dossiers** : seule la ligne « aucun, ou clos » contredit M1462, dans ses trois colonnes. La ligne « ouvert » est juste, mais le cas inverse n'y figure pas (textes ci-dessus).
- **Totaux à deux contrats** : justes, le second contrat gardant son unité. « clos » y signifie toutefois « sans capital versé », ce qui n'est pas écrit. Phrase à ajouter sous le titre de ce tableau :
> « clos » : sans capital versé ; capital versé, la part de c1 vaut 0.

## Suite sous (a)

`tests/contre_verification/b6b/table_cas.R` donne aujourd'hui δ, et α pour le cas inverse sous `ouvre` : son algorithme est à corriger, et son empreinte au § 11 de la spécification à mettre à jour. Sous (b), le script reste juste.
