# Handoff — claude/arret-de-travail (10 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `b07dc24` (dernier commit avant ce handoff).
>
> **Batteries** : passées par `coder-approfondi` sur l'arbre de travail commité ensuite tel quel en `327bc5a` et `b07dc24`. Unitaires : 4 506 OK, 0 ECHEC, 5 ATTENDU (#210, #173 deux fois, #189, #310), 0 SUCCES INATTENDU. Reproductibilité : 188 OK, 0 ECHEC, 1 ATTENDU (#262). Concordance `--strict` : 45 OK, 0 ECHEC. L'audit de la reprise a retrouvé les chiffres de reproductibilité et de concordance, et `tests/unitaires/tables.R` seul (192 OK) ; il n'a pas relancé la batterie unitaire complète (plus de 30 minutes).
>
> **CI de `b07dc24`** : quatre jobs `in_progress` au moment de la rédaction, résultat **non vérifié**. Celle de `6379588` : « Contrôles du dépôt » et « Documents LaTeX » verts, les deux jobs R annulés par les pushs suivants. Première action de la prochaine session : lire la CI de la tête.

## 1. Suite prévue

Rang 1 (#343) fait. Suite du plan du § 1.32 de `docs/feuille-de-route.md`, spécification `docs/specifications/b5-arret-de-travail-v1.md` (version 1.0.2), circuit 1 (`coder-approfondi` d'office, puis `audit`) :

1. vérifier la CI de `b07dc24` (et de ce commit) ;
2. **rang 2, #344** : indicateur du plafond d'ANC 143-12 (spécification, § 3) ;
3. **rang 3, #170** : automate de l'arrêt de travail, avec son second critère `.service_k3()` (§ 4, M1196) ;
4. **rangs 4a et 4b, #345** : indemnités journalières en cours (§ 5) ; au rang 4b, tableau avant / après des provisions totales nouvelles de `incapacite`, **visa du mainteneur** ; puis 4c (couples nouveaux, références régénérées sur la CI après visa).

En fin de branche : revue finale complète (règle 10, `audit` en `high`, `/code-review`), passage unique de `docwriter` (un commit `docs:` par issue), validation d'`actuary` et de `regulatory`, handoff de fin de branche.

## 2. En cours, et pourquoi

Rien de non commité. Points laissés ouverts au rang 1, écrits nulle part ailleurs :

- **Constat C4 (mineur) de l'audit de la reprise**, `R/tables.R:979`, `controle_passage_maintien()` : la ligne `coherence_passage_maintien_non_comparee` ne compte que les âges au-delà du dernier âge de la loi de maintien. Une loi de maintien qui commencerait après l'âge 20, ou dont l'axe des anciennetés serait plus court que celui de la loi de passage, donnerait zéro ligne en silence (mesuré sur des tables bricolées). Impossible en B5 (`anc_600_3` seul format de nature `maintien`, axe d'âge depuis 0, 36 mois) ; possible en **B5b** (600-2, loi d'expérience). Piste : compter tout point hors des axes de la loi de maintien (attribut `hors_axes` de `probabilite()` sous refus). Question pour `actuary` à l'ouverture de B5b, ou issue à proposer.
- **Question de `coder-approfondi`** liée : l'ancienneté de la loi de passage au-delà de l'axe de la loi de maintien n'est pas comptée (même renvoi que C4).
- **`docwriter` en fin de branche**, outre la surface d'impact du message de `327bc5a` : notation ω_g de τ (M1175) ; paragraphe « Formats admis » qui dit encore trois formats et prose de `sec:tables` ; `docs/recherche/2026-11-07-cadre-provisionnement-vie.md:92` ; règle `coherence_passage_maintien_non_comparee` et contrainte 4 bis à décrire.
- **Écarts de lettre de la spécification** (§ 9) : à annoter en fin de branche.

## 3. En attente du mainteneur

- **Lettre au webmestre de l'ANC** sur la licence du recueil (#9) : brouillon donné en session le 10/12/2026, envoi par le mainteneur, rien n'a été envoyé.
- **Visa du rang 4b** (provisions totales nouvelles de `incapacite`), le moment venu.
- **Repris des handoffs précédents, toujours ouverts** (`git show 47e180c:docs/handoff.md`, § 3) : issue sur la naissance imputée du conjoint écrite deux fois ; issues A, B, C et poursuite d'études future d'un jeune enfant connu ; suppression des branches distantes `ccr-372b49e9-wypyvr` et `ccr-a51a966b-9gcpbb` (*supposé* encore présentes, non revérifié). I-2 à I-5 sont devenues #338 à #341, I-6 un commentaire sur #298.

## 4. Renvois

- **PR brouillon #337** : périmètre (`Closes` #342, #343, #344, #170, #345), liste des commits, journal des escalades, relances et reprises.
- **Fiche** : `docs/feuille-de-route.md`, § 1.32 ; décisions M1169 à M1201 (§ 4.10 et § 4.11) ; **prochain numéro M1202** ; **compteur Fable de B5 : 1/3** (rang 0, `efa8f75`).
- **Rang 1 (#343)** : spécification 1.0.1 `d0a9a85` (M1200), 1.0.2 `250ee2c` et `2dd6b7b` (Q-219, M1201), consignation `968d5ed`, code `327bc5a`, concordance `b07dc24`.
- **Lectures** : `docs/recherche/2026-12-10-lectures-regulatory-b5-0r.md`, `docs/recherche/2026-12-10-lectures-regulatory-b5-r-at.md` ; recensement visé `docs/specifications/recensement-methodes-v1-arret-travail.md`.
- **ADR** 0014, 0009, 0007, 0010 annotés (`efa8f75`) ; ADR 0001 annoté (`927eff6`).
- **Données de test** : `tests/b5_lois.R` (lois fictives, M1181 : aucune valeur de l'ANC dans le dépôt).

## 5. Skills, agents et workflows suggérés

- `coder-approfondi` puis `audit` (léger, sur le diff) pour chaque rang ; une seule reprise.
- `actuary` pour les questions de fond des rangs 2 à 4 et pour C4 ; `regulatory` pour le contrôle de conformité de 143-12 (rang 2).
- `architect` (fiche de base) pour consigner les décisions données en session.
- La batterie unitaire complète dure plus de 30 minutes : la lancer en arrière-plan.
