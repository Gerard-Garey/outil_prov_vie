# Handoff — claude/rentes-a-constituer-reliquats (2 janvier 2027, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `0f18089`, version `0.37.0`, rangs 0, 1, 1r, 2, 2 bis et 3 de B4bs faits et visés. CI de `f1b1f05`, dernier commit de code (run 53297280164) : **verte, 12 contrôles** : unitaires 6 017 OK et 5 ATTENDU (somme des quatre parts), reproductibilité 281 OK et 1 ATTENDU, concordance 45 OK, invariance 2 326 appels, 0 ECHEC. `0f18089` ne change que `docs/` ; sa CI et celle de ce handoff ne sont pas lues à la rédaction.

## 1. Suite prévue

Branche de travail : B4bs, PR brouillon **#461**. Plan approuvé : `docs/feuille-de-route.md`, § 1.41 (P1, P4, P9).

1. **Rang 4 (#456)**, première action, `coder-approfondi` : déclarer `contrats.date_effet` et `contrats.id_assure` pour les deux rentes (un contrat sans date d'effet arrête le poste) ; *élargi* (**M1524**) à la ligne `unite_couverture_exclue` sous D03i `exclure`, à tout arrêté, versions de garantie comprises. Spécification de B4bs `0.1.7`, § 4 (règle, cas, critères) et § 3, limite 3.
2. **Rang 5 (#460)**, puis fin de branche : `docwriter`, version `0.38.0` proposée, revue finale complète.

**Visa du mainteneur avant commit** aux rangs 4 et 5 : l'exception de M1522 ne valait que pour les rangs 2 bis et 3.

## 2. En cours, et pourquoi

Aucun code en attente. Ce qui n'est écrit nulle part ailleurs :

- **Prototype de la ligne sous D03i** (`actuary-approfondi`, non relu). Cause : à un arrêté antérieur à l'extraction, la visibilité d'une ligne sans date d'effet est inconnue (`statut` NA), donc la ligne est hors de la vue. Inséré dans `situations_rentes_a_constituer()` (`R/donnees.R`), avant la lecture, au seul second passage (`exclusions = FALSE`) :

  ```r
  if (!exclusions && !.vue_totale(ctx)) {
    st <- .visibilite_a(ctx, "vue")$statut
    gs <- "garanties_souscrites"
    nd <- function(t) is.na(st[[t]]) & exclu[[t]] & is.na(.valeurs(ctx, t, "date_effet"))
    ct <- if (NROW(ctx$base$contrats)) nd("contrats") else logical(0)
    orph <- is.na(st[[gs]]) & !is.na(apparier_cles(.valeurs(ctx, gs, "id_contrat"), .valeurs(ctx, "contrats", "id_contrat")[ct]))
    ctx$retenu$contrats <- ctx$retenu$contrats | ct
    ctx$retenu[[gs]] <- ctx$retenu[[gs]] | nd(gs) | orph
    ctx$retenu$affiliations <- ctx$retenu$affiliations |
      (is.na(st$affiliations) & !is.na(apparier_cles(.valeurs(ctx, "affiliations", "id_contrat"), .valeurs(ctx, "contrats", "id_contrat")[ct])))
  }
  ```

  Il nomme les décès sans dossier sans changer un montant, mais **omet DC1, DC3, DC4 et sans doute DE2** (*rapporté* pour les trois premiers, *supposé* pour DE2) : les dossiers de rente d'un contrat hors de la vue sont à traiter de même.
- **Test à reprendre au rang 4** : « contrat individuel sans date d'effet, D03i `conserver` : aucune ligne » (`base_construite_rentes.R`) aura pour attendu un arrêt `D03i`.
- **#456** : l'issue n'est pas modifiée ; l'élargissement est noté dans la PR et dans M1524.
- **Durée d'un test** : `base_construite_rentes.R` a pris 1 051 s au rang 2 bis, contre 635 dans la table `DUREES` de `tests/test_unitaires.R` (*rapporté*), et le rang 3 y ajoute une section. La part 3/4 a pris environ 25 minutes en CI, la plus longue : mettre la table à jour rééquilibrerait les parts. Non fait, aucun effet sur les résultats.
- **Spécifications à annoter en fin de branche** (spécification de B4bs, « À annoter ») : B4b, § 1.2, § 4.2 et § 4.8 ; B6b, § 1.1. B6b, § 1.2, est fait.
- **Un push annule la CI en cours** : attendre sa fin avant de pousser.
- **Le conteneur compte 13 OK unitaires de plus que la CI** (constaté aux rangs 2, 2 bis et 3).

## 3. En attente du mainteneur

- Aucun visa ni issue en attente. Question posée en fin de session, sans réponse à la rédaction : rang 4 dans la même session ou dans une nouvelle.
- À venir : un visa à chacun des rangs 4 et 5.
- Au prochain point d'étape : rang du lot B6s (#451, #458, #459 et, *proposé*, #462), #462 faussant un montant ; sortie de **#338** du lot Bdr-h sans attendre #340 (*proposée* par `architect`).

## 4. Renvois

- **PR #461** : tableaux avant / après des rangs 1 à 3, escalades (Fable 0/3).
- **Commits** : rang 0 `cedd8a1` ; #450 `69cb1a3`, références `32bb71e` ; #453 `c441900` et `49e82e7` ; #454 `f1b1f05` ; feuille de route et spécification `b6b6e68`, `0f18089`.
- **Spécifications** : `docs/specifications/b4bs-reliquats-rentes-v1.md` `0.1.7` ; `b6b-double-effet-ouverture-v1.md` `0.1.30`.
- **ADR annotés** : 0010 (points 6 et 14), 0014 (point 27). Dus en fin de branche : plan, P5.
- **Décisions** : M1505 à M1525 ; prochains numéros **M1526** et **Q-336**.
- **Issues** : #462 créée ; #338 complétée (issuecomment-8306812504, titre élargi). **Handoff précédent** : `e7cde70`.

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` d'office (circuit 1), un rang à la fois ; lui demander un mutant par condition nouvelle.
- `audit` et `actuary-approfondi` en parallèle sur le diff, puis une seule reprise.
- `architect` : consignation après chaque visa.

**Conteneur** : `export LC_ALL=C.UTF-8` avant R ; batteries longues en arrière-plan, en quatre parts. Il a redémarré deux fois pendant ces rangs : travailler dans l'arbre du dépôt ou déposer un patch, et relire les journaux avant de relancer un agent.
