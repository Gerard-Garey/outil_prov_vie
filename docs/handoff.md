# Handoff — claude/incapacite-en-cours (13 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `2e9fc99`, dernier commit avant ce handoff.
>
> **CI.** Le dernier run R complet est celui du handoff précédent `31b31fb` (run 49031028135), vert : unitaires 4 663 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 210 OK, 1 ATTENDU ; concordance 45 OK ; Invariance du bilan, Contrôles du dépôt, Documents LaTeX verts (journal du job lu le 13/12). L'écart de +7 OK sur les 4 656 du run de régénération correspond aux sept tests ajoutés dans `tests/unitaires/base_construite_arret.R` par `b2d878f`, `1e46e43` et `9f283d7` (75 → 82 appels, mesuré par `grep -c`).
>
> Les trois commits suivants ne touchent ni `R/` ni `tests/` : `507ce01` (documentation et spécification), `601b359` (`DESCRIPTION`), `2e9fc99` (feuille de route). Mesuré localement à `507ce01` : concordance `--strict` 45 OK ; préambule identique à la charte ; pdfLaTeX 3 passes, 0 erreur, 0 overfull, 0 référence indéfinie. La batterie unitaire n'a pas été relancée localement (durée supérieure à une heure) : **la CI qui fait foi est celle du commit de ce handoff**, attendue identique à celle de `31b31fb`.

## 1. Suite prévue

La branche est terminée : il ne reste que la fusion de la PR #353 par le mainteneur (commit de fusion), puis la vérification que #348, #350, #351, #345 et #352 sont fermées. La session suivante ouvre la branche de travail suivante, dont le premier commit est le point d'étape d'`architect` (M1124).

## 2. En cours, et pourquoi

Rien n'est en cours. Ce qui suit n'est écrit nulle part ailleurs.

- **Contrats individuels et loi Évin.** Le poste ne lit pas la couverture à l'arrêté. L'art. 7 de la loi n° 89-1009 ne le fonde que pour les contrats collectifs ; pour un contrat `individuel`, c'est désormais un jugement d'expert prudent déclaré comme limite (`507ce01`), sans entrée du plan ni abaissement du statut. Le code n'a pas été changé : aucune base simulée ni construite ne porte ce cas (le simulateur ne pose `incapacite` que sur des contrats collectifs, `R/simulation.R:1583` et 1591-1600, mesuré par `actuary-approfondi`), donc aucune référence n'est touchée.
- **Maillon postérieur de D08 en S2.** La limite écrite (`507ce01`) repose sur une lecture du code (`R/engagement.R:4055`, 4059, 4093), non sur une mesure : en S2 les termes partent de la survenance, sans nouvelle franchise, comme sous `regle`.
- **« Contrainte 7 » / « contrainte 8 ».** La documentation numérote 7 ce que la spécification (et M1229, #355) numérote 8 : pas d'écart de fond (avis d'`actuary-approfondi`), à aligner au point d'étape.

## 3. En attente du mainteneur

- **Fusion de la PR #353.**
- **Issues proposées, non créées** (texte dans la fiche, `docs/feuille-de-route.md`, § 1.33) :
  - (a) maintien des indemnités journalières après la fin d'un contrat individuel, hypothèse à déclarer au plan (corps rédigé par `actuary-approfondi`, repris ci-dessous) ;
  - (b) commentaire « grille annuelle » de `survie_effet()` (`R/engagement.R` vers l. 206) ;
  - (c) règle « une base construite ne change jamais en place » à préciser (« une fois référencée ») ;
  - (d) numérotation des contraintes du format `anc_600_3` ;
  - (e) complément à #367 : mesurer le maillon postérieur de D08 en S2.

  Corps proposé pour (a), titre « Indemnités journalières en cours : maintien après la fin d'un contrat individuel, hypothèse à déclarer au plan », libellé `needs-triage` :

  > *Rédigé par l'agent actuary (IA).*
  > Le poste `indemnites_journalieres_en_cours` ne lit pas la couverture à l'arrêté. Pour les contrats collectifs, la loi n° 89-1009, art. 7, le fonde. Pour un contrat `individuel` (admis par `contrats.nature_contrat`), c'est une hypothèse implicite : aucune entrée du plan, statut `exact`. À spécifier par `actuary` au plan de la branche d'accueil. Options : (a) paramètre de poste à valeur unique déclarée (sur le modèle de `service_suspendu`), avec unité abaissée à `jugement_expert` pour un contrat individuel résilié ; (b) indicateur de signalement par unité. Aucune base simulée ni construite n'est concernée (`R/simulation.R:1583`, l. 1591-1600) ; aucun résultat de référence ne change.

- **R343-7 et L310-1** restent non relus (Légifrance répondait 403 les 12 et 13 décembre). La réserve est écrite (M1234, `507ce01`). Pour la lever : une copie LEGI fournie par le mainteneur, ou une relance de `regulatory` quand le site répond.
- **D08 sous H non prudent par construction** : désormais documenté (`507ce01`) ; pour information.

## 4. Renvois

- **PR #353** : corps à jour (commits, journal du 13/12, cases cochées).
- **Fiche** : `docs/feuille-de-route.md`, § 1.33 ; décision **M1236** (validation de `78f1214`, `2e9fc99`). Prochain numéro : **M1237**. Compteur Fable : 0/3.
- **Commits de cette session** : `507ce01` (corrections de la validation documentaire, erratum `1.1.2` de la spécification de B5, § 5.2), `601b359` (version `0.30.0`), `2e9fc99` (consignation).
- **Handoff précédent** : `31b31fb`.

## 5. Skills, agents et workflows suggérés

- `architect` (routine) pour le point d'étape de la série, premier commit de la branche suivante : archivage de la fiche § 1.33, rangement des issues (a) à (e) une fois créées.
- Aucun workflow.
