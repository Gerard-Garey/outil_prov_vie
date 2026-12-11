# Handoff — claude/arret-de-travail (11 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `f412f08`, dernier commit avant ce handoff.
>
> **CI**
> - `b2d6525` : quatre jobs verts, dont « Tests (R 4.3.3) » et « Invariance du bilan ». Ce commit porte le code des rangs 1 et 2.
> - Tous les commits suivants, jusqu'à `abbca74`, ont vu leurs jobs R annulés par le push suivant.
> - `f412f08` : jobs en cours au moment de la rédaction. Le run du commit de ce handoff (même arbre, plus `docs/handoff.md`) fera foi. Le rang 3 (`343a461`) **n'a donc pas encore de CI R verte vérifiée** : c'est la première chose à regarder.
>
> **Batteries du rang 3**, passées sur l'arbre de travail ensuite commité tel quel :
> - par `coder-approfondi` et recoupées par l'audit de la reprise : `base_construite_arret.R` 25 OK ; `engagement.R` 258 OK, 1 ATTENDU (#189) ; reproductibilité 188 OK, 1 ATTENDU (#262), quinze couples sans écart ; concordance `--strict` 45 OK ; contrôles rapides OK ;
> - par `coder-approfondi` seul : `donnees.R` 1 120 OK, 0 ECHEC.
>
> La batterie unitaire complète n'a pas tourné d'un bloc dans la session : elle dépasse 90 minutes sur ce conteneur, et c'est la CI qui la passe.

## 1. Suite prévue

Les rangs 1 (#343), 2 (#344) et 3 (#170) sont faits. La suite est le plan du § 1.32 de `docs/feuille-de-route.md`, d'après la spécification `docs/specifications/b5-arret-de-travail-v1.md` (version 1.0.7), en circuit 1 : `coder-approfondi` d'office, puis `audit`, avec une seule reprise.

1. Lire la CI de la tête. Si « Tests (R 4.3.3) » échoue, corriger d'abord.
2. **Rangs 4a et 4b, #345** : indemnités journalières en cours (spécification, § 5). Le rang 4b doit reprendre :
   - les critères ajoutés au § 5.9, du (i) au (x), annotations 1.0.5 à 1.0.7 ;
   - le branchement de `parametres_retenus$plafonds` (`.plafonds_retenus()`, ADR 0007, voir rubrique 2) ;
   - la ligne d'indicateur `ANC_143_12` par poste, en respectant les exclusions du dernier alinéa de 143-12 (annotation 1.0.4 du § 3) ;
   - le passage de `rechutes_hors_delai` en ligne d'indicateur ;
   - les traitements de `etats_non_determines` ;
   - `lit_par` de `.lectures_dossiers()` pour l'arrêt de travail.

   Il se termine par le **tableau avant / après des provisions totales nouvelles de `incapacite`, soumis au visa du mainteneur**.
3. **Rang 4c** : couples nouveaux, références régénérées sur la CI seule, après visa, par la session principale.

En fin de branche viennent ensuite, dans l'ordre :
- la revue finale complète (règle 10 : `audit` en `high`, `/code-review`) ;
- le passage unique de `docwriter`, avec un commit `docs:` par issue ;
- la validation d'`actuary` et de `regulatory` ;
- le handoff de fin de branche.

## 2. En cours, et pourquoi

Rien n'est en cours ni non commité. Voici ce qui n'est écrit nulle part ailleurs.

- **Branchement de la ligne de plafonds, retiré du rang 2 et à refaire au rang 4b.**
  - Dans `R/calculer_provisions.R` :
    - une constante `.REGLES_PLAFONDS <- "ANC_143_12"` ;
    - une aide `.plafonds_retenus(sorties)`, qui rend une ligne (`regle`, `garantie`, `poste`, `valeur` = `valeur_regle`) par ligne d'indicateur `ANC_143_12` des sorties ;
    - un appel depuis `.parametres_retenus()`.
  - **Piège mesuré** : sans aucune ligne, l'aide doit reconstruire le `data.frame` vide **exactement comme le code de B2**. Un `data.frame()` vide range ses attributs dans un autre ordre, ce qui change les octets sérialisés et donc les empreintes. Il faut un test qui compare `serialize()`.
  - Le diff complet n'existe que dans le répertoire temporaire de cette session : il est perdu avec le conteneur.
- **Questions de `coder-approfondi` renvoyées à `actuary`**, au rang 4b ou en fin de branche : points (viii) à (x) du § 5.9 de la spécification, sans effet sur les couples.
- **Commentaire de `indicateur_anc_143_12()`** : à aligner sur la justification de M1205 (111-1 établi ; le renvoi au 2° de L310-1 est lu comme désignant la nature du risque).
- **Correctif du commentaire du 27/11 sur #170**, proposé par `actuary` et non posté (aucun accord demandé). Texte : D02a ne rejette sur `evenements` que les dates d'`entree_incapacite`, d'`entree_invalidite` et de `mise_a_jour`, qui ne sont pas des types porteurs. `.service_k3()` lit les dates brutes. Le critère est donc fermé par deux tests de garde, sans erratum d'E-15 (b).
- **`docwriter` en fin de branche**, en plus des surfaces d'impact des messages de `327bc5a`, `5a35ba2` et `343a461` :
  - notation ω_g de τ (M1175) ;
  - paragraphe « Formats admis », qui annonce encore trois formats, et prose de `sec:tables` ;
  - `docs/recherche/2026-11-07-cadre-provisionnement-vie.md:92` ;
  - ligne `etats_a_date()` (vers la l. 1701) et section « Vue à l'arrêté et états des dossiers » ;
  - approximation A4 (série TME unique) et réserve « version JO non lue » pour 143-12.
- **Écarts de lettre de la spécification** (§ 9, dont l'écart `eteint` / `deces`) : à annoter en fin de branche.
- **Version JO de la rédaction 2020-11 de 143-12 non lue** : Légifrance a répondu 403. Elle est à établir par `regulatory` avant toute citation « publiée au JO ».

## 3. En attente du mainteneur

- **Visa du rang 4b** : provisions totales nouvelles de `incapacite`.
- **Lettre au webmestre de l'ANC** sur la licence du recueil (#9) : le brouillon a été donné le 10/12, rien n'a été envoyé.
- **Correctif du commentaire de #170** (rubrique 2) : à poster sur accord.
- **Repris des handoffs précédents, toujours ouverts** (`git show 47e180c:docs/handoff.md`, § 3) :
  - issue sur la naissance imputée du conjoint, écrite deux fois ;
  - issues A, B et C, et poursuite d'études future d'un jeune enfant connu ;
  - suppression des branches distantes `ccr-372b49e9-wypyvr` et `ccr-a51a966b-9gcpbb` (*supposé* encore présentes, non revérifié).

## 4. Renvois

- **PR brouillon #337** : périmètre (`Closes` #342, #343, #344, #170, #345), liste des commits, journal des escalades, relances et reprises (mis à jour jusqu'à `f412f08`).
- **Fiche** : `docs/feuille-de-route.md`, § 1.32.
  - Décisions M1169 à M1205 (§ 4.10 et § 4.11) ; **prochain numéro : M1206**.
  - **Compteur Fable de B5 : 1/3**.
- **Rang 1 (#343)** : `327bc5a`, `b07dc24` ; spécification 1.0.1 et 1.0.2 ; M1200 et M1201.
- **Rang 2 (#344)** : `5a35ba2`, `e6ee39d` ; spécification 1.0.3 (`dfd7dc9`) et 1.0.4 (`073b4ba`) ; M1203 à M1205.
- **Rang 3 (#170)** : `343a461`, `f412f08` ; spécification 1.0.5 à 1.0.7 (`32dd2a3`, `6f0cde4`, `abbca74`).
- **Issues créées dans la session** :
  - #347 (contrôle passage ≤ maintien, ligne B5b, M1202) ;
  - #348 (fin de la fenêtre de 143-12, ligne B5b, M1204).
- **Réglage** : `5495d43` (`idleCompaction` à `false`, demande du mainteneur).
- **Données de test** : `tests/b5_lois.R` (lois fictives, M1181) et `tests/b5_bases.R` (`construite-arret-01`, sans couple, à compléter en place au rang 4b).

## 5. Skills, agents et workflows suggérés

- Pour chaque rang : `coder-approfondi`, puis `audit` (léger, sur le diff), avec une seule reprise.
- `actuary` pour les questions de fond du rang 4b et les points (viii) à (x) ; `regulatory` pour le contrôle de conformité des postes (rattachement de 143-12, exclusions).
- `architect` (fiche de base) pour consigner les décisions données en session.
- La batterie unitaire complète dépasse 90 minutes : lancer les fichiers touchés seuls avec le harnais, et s'en remettre à la CI pour le bloc entier. Pousser groupé, pour que les jobs R ne soient pas annulés à chaque commit.
