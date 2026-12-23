# Routage du modèle et de l'effort des agents

Politique appliquée par la session principale quand elle consulte `architect`, `actuary` ou `regulatory`. Décision : ADR 0001. Les agents de réalisation et de vérification (`coder`, `docwriter`, `audit`, `app-review`) suivent une règle plus simple, au § 10 (ADR 0002).

**Point de départ, pas politique figée.** Les valeurs ci-dessous sont celles du modèle de dépôt, adaptées à `outil_prov_vie` le 7 novembre 2026 (cadrage, ADR 0004 à 0009 : contrats partagés du § 4.2, seuil « macro » du § 4.3, signaux du point d'étape au § 3) ; elles se réévaluent à mesure que le projet évolue (§ 8), au point d'étape d'`architect` qui suit chaque série de PR fusionnées, et toute modification passe par un commit `docs:` motivé.

## 1. Principes

1. **Opus par défaut, Fable rarement.** Fable est réservé aux cas du § 4.1, ou à l'accord du mainteneur ; il n'est jamais un réflexe devant une difficulté.
2. **L'effort se règle indépendamment du modèle** : `medium` pour la routine, `high` pour le jugement, `xhigh` pour la seule relecture de fond d'une revue de version (§ 3).
3. **Les sous-agents rendent des constats, des preuves et des points ouverts ; la session principale applique la politique et décide de la suite.** Un agent signale les critères qu'il a rencontrés (§ 6), il ne décide pas de sa propre escalade, et il ne peut lancer aucun autre agent (l'outil `Agent` est absent de sa liste d'outils).
4. **Aucune escalade sans motif observable, aucune boucle** : plafonds du § 5.
5. **Aucun remplacement silencieux** d'un modèle par un autre (§ 5.3).

## 2. Mécanisme

Le paramètre `model` d'un appel `Agent` l'emporte sur le `model` de la fiche. L'effort vient de la fiche (champ `effort`), qui prime sur l'effort de la session (documentation Claude Code des sous-agents, champ `effort` : « Overrides the session effort level ») mais n'est pas observable dans le journal (§ 7). Quand l'ADR 0001 a été écrit, l'effort ne pouvait pas être passé à l'appel ; il le peut depuis Claude Code 2.1.292 (paramètre `effort` d'un sous-agent non-fork, qui l'emporte sur la fiche), possibilité employée au § 10 et, ici, pour la seule revue de version (effort `xhigh` passé à l'appel de la fiche `-approfondi`, ADR 0016). D'où deux fiches par rôle, au même corps :

| Fiche | Modèle servi | Effort | `maxTurns` | Usage |
|---|---|---|---|---|
| `architect`, `actuary`, `regulatory` | `opus` | `medium` | 60 | routine (§ 3) |
| `architect-approfondi`, `actuary-approfondi`, `regulatory-approfondi` | `opus` | `high` | 80 | jugement (§ 3) |
| `architect-approfondi`, `actuary-approfondi`, `regulatory-approfondi` appelées avec `model: "fable"` | Fable (fiche : `opus`, l'appel l'emporte) | `high` | 80 | cas du § 4.1, ou accord du mainteneur |
| `architect-approfondi`, `actuary-approfondi`, `regulatory-approfondi` appelées avec `effort: "xhigh"` | `opus` ; Fable (`model: "fable"`) si le mainteneur l'accepte pour la revue | `xhigh` (fiche : `high`, l'appel l'emporte) | 80 | relecture de fond d'une revue de version (`docs/agents/revue-de-version.md`, étape 4) |

- Les fiches `-approfondi` sont **générées** par `bash .claude/outils/fiches_jumelles.sh` à partir de la fiche de base : seul le frontmatter diffère (nom, description, effort, `maxTurns` et, pour `coder`, le modèle). Ne jamais les modifier à la main ; la CI vérifie la concordance (`--verifier`). La liste des rôles dédoublés est la variable `ROLES` du script (`architect actuary regulatory coder` depuis l'adaptation du 7 novembre 2026, Q10 : `actuary` et `regulatory` remplacent `expert`) ; elle comprend aussi `coder`, dont la fiche `-approfondi` a ses propres paramètres (fonction `parametres` du script, § 10).
- Toutes les fiches portent `autoCompactWindow: 1000000` (M1114) : fenêtre d'auto-compaction égale à la fenêtre native de 1M des modèles servis ; le champ s'écrit en entier de jetons (pas `1m` ni `1000k`) et ne peut dépasser la fenêtre du modèle. `bash .claude/outils/fiches_jumelles.sh` le reporte dans les fiches `-approfondi` (`CHAMPS_ADMIS`). Le même réglage vaut pour la session principale, par la clé `autoCompactWindow: 1000000` de `.claude/settings.json` (M1114).
- Fable en `xhigh` : dans la relecture de fond d'une revue de version quand le mainteneur y accepte Fable (l'effort est passé à l'appel, sans troisième fiche), sinon jamais sans son accord explicite ; Fable en `max` : jamais sans accord explicite. Fable en `medium` (fiche de base appelée avec `model: "fable"`) : sur indication explicite du mainteneur seulement.
- Les modèles sont désignés par **alias** (`opus`, `fable`), qui suivent les nouvelles versions ; le journal (§ 7) note la version effectivement servie.
- Une fiche modifiée se vérifie de préférence dans une **session neuve** : le constat 3 de `docs/agents/issue-tracker.md` (pas de rechargement en cours de session) est contredit avec Claude Code 2.1.302, où le rechargement a été constaté (ADR 0002).

## 3. Matrice

« Routine » = fiche de base (Opus `medium`) ; « jugement » = fiche `-approfondi` (Opus `high`) ; « Fable » = fiche `-approfondi` avec `model: "fable"`.

| Rôle | Mission | Signaux observables | Départ | Preuves attendues | Suite | Arrêt |
|---|---|---|---|---|---|---|
| architect | Rattacher les nouvelles issues au point d'étape (lot) | aucun critère du § 4.2 | routine | tableau de couverture : chaque issue du lot → tâche → branche prévue, ou hors plan / doublon, avec la raison | un critère du § 4.2 → ligne « issue sensible » | toutes les issues du lot couvertes |
| architect | Point d'étape après fusion | lot ≥ 8 issues, ou plusieurs branches touchées, ou une issue du lot qui touche un contrat partagé du § 4.2 ou une famille de calcul (ADR 0005) | routine ; jugement si l'un des signaux | SHA cités, dépendances ajoutées / retirées explicites, décisions M-n | seuil « macro » (§ 4.3) atteint → Fable **proposé** au mainteneur | feuille de route à jour |
| architect | Plan de la branche suivante | — | jugement | trois à cinq issues, ordre des commits, agent et circuit par tâche, critères d'acceptation | § 4.1 | plan complet |
| architect | Issue sensible : ADR, invariant de `CLAUDE.md` ou contrat partagé touché | § 4.2 | jugement | ADR et invariants cités, effet sur les contrats, branches touchées | § 4.1 ; sinon Fable **proposé** | avis rendu, ou décision du mainteneur |
| architect | Rédaction d'un ADR **d'architecture** (couches, invariants, contrats) | — | **Fable** (routage initial) | contexte, options écartées, conséquences | décision du mainteneur | ADR proposé |
| architect | Rédaction d'un ADR d'organisation (Git, processus, outillage) | — | jugement | idem | idem | idem |
| architect | Consignation de décisions données en session (réponses du mainteneur à des questions numérotées) | aucune question nouvelle à instruire | routine | réponses citées avec leur date, numéros M attribués, questions soldées, sections touchées | une réponse qui ouvre une question de fond → mission de la question | décisions consignées |
| architect | Annotation d'ADR de fin de branche (règle de la fiche de branche) | — | jugement | ADR et points annotés, renvois aux SHA et aux issues, mesures citées | relance ciblée si une preuve manque | annotations rédigées |
| actuary, regulatory | Validation après audit, sans changement de résultat | — | routine | diff, rapport d'audit, verdict référencé | relance ciblée si une preuve manque | verdict |
| actuary (regulatory pour les textes) | Validation du diff documentaire de fin de branche (règle 9 de `CLAUDE.md`) | — | jugement | diff de la documentation contre l'état final du code ; chaque conclusion référencée (`fichier:ligne`, mesure exécutée ou texte cité) et marquée vérifiée / hypothèse / non vérifiée | relance ciblée si une preuve manque | verdict |
| actuary, regulatory | Validation avec tableau avant / après (hors résultat final ou verdict) ; conformité à une source ; spécification ou plan | — | jugement | citation précise (texte, article, paragraphe) ou mesure exécutée ; chaque conclusion marquée vérifiée / hypothèse / non vérifiée | § 4.1 ; deux lectures → § 4.4 | verdict, matrice ou plan complet |
| actuary, regulatory | Nouvelle approche, méthode nouvelle | au moins deux options sans preuve qui départage | jugement | options, apport de chacune, références retrouvées | **arbitrage du mainteneur** ; Fable seulement à sa demande ou par § 4.1 | options décrites |
| tous | Changement d'un résultat final ou d'un verdict | tableau avant / après | jugement | tableau avant / après, lignes expliquées | Fable **seulement sur décision du mainteneur** | visa du mainteneur |
| actuary, regulatory | Revue de version : inventaire des décisions (étape 2) | — | jugement | liste de ce qui a été lu ; une ligne par décision (auteur, date, où elle est consignée, domaine) | relance ciblée si une source manque | chaque source lue |
| actuary, regulatory, architect | Revue de version : relecture de fond (étape 4) | — | fiche `-approfondi` avec `effort: "xhigh"` ; Fable **proposé à chaque revue**, une réponse pour toute la relecture de fond (étape 3) | couverture, verdict par décision attribuée, constats de version avec leur preuve | relance ciblée ; un désaccord entre relecteurs va en séance (§ 4.1, cas 2) | chaque décision attribuée porte un verdict |
| architect | Revue de version : plan de correction | seuil de défauts dépassé, ou plan décidé après l'alerte | jugement | issues, branches de correction, nouvelle revue de version en dernier | décision du mainteneur | plan approuvé |

Mission absente de la matrice (par exemple révision globale, relecture d'une PR, revue de fond avant livraison) : jugement par défaut ; la session principale propose de l'ajouter à la matrice au point d'étape suivant. Les étapes de la revue de version sont celles de `docs/agents/revue-de-version.md`.

## 4. Critères

### 4.1 Fable sans demander au mainteneur (liste fermée)

1. **Échec documenté d'Opus `high`** : après la consultation en jugement (et, s'il y a lieu, la relance ciblée), la preuve attendue manque encore **et** le blocage est de raisonnement — ni une information manquante, ni une exploration interrompue (§ 5.1).
2. **Désaccord entre agents** : `actuary` ou `regulatory` contre `audit`, les deux experts entre eux, ou un avis rendu par un agent qui contredit un ADR accepté alors que la question ne porte pas sur cet ADR (une issue ou une consultation qui propose de le modifier est une issue sensible, § 4.2 : Opus `high` d'abord, ADR 0001, décision 3). Fable **instruit** le désaccord, par une consultation neuve de la fiche `-approfondi` du rôle dont relève la question (le fond à `expert`, la forme du code et les ADR à `architect`), avec le dossier (§ 5.4) ; la décision reste au mainteneur quand `CLAUDE.md` la lui réserve. Exception : en revue de version, deux relecteurs en désaccord font un seul constat de version, porté tel quel au mainteneur en séance, sans consultation Fable d'office (ADR 0016).
3. **Rédaction d'un ADR d'architecture** (routage initial, § 3).

Tout autre usage de Fable est **proposé** au mainteneur (un message, réponse oui / non), qui peut aussi le demander d'office. La relecture de fond d'une revue de version est le seul cas où la session le propose systématiquement (§ 3).

### 4.2 Issue sensible (revue plus forte, même pour une seule issue)

- un ADR accepté ou un invariant de `CLAUDE.md`, « Architecture », est contredit ou modifié ;
- un **contrat partagé** change : interface entre modules ou couches, format de données ou d'état, catalogue ou table utilisés par plusieurs branches. Contrats du projet (ADR 0006, « Conséquences » ; ADR 0010, « Conséquences », ajouts du 7 novembre 2026, M99) : le **dictionnaire de la base** (ADR 0008) et sa **forme lisible par machine** (CSV de `inst/extdata/dictionnaire/`, ADR 0010, point 23) ; le **format du plan de calcul et de la fiche de calcul** (ADR 0007), dont les **sections du plan et le sous-schéma `donnees`** (ADR 0010, point 17) ; les **formats de tables admis** (ADR 0009) et la **représentation commune des tables** (`table_provie`, ADR 0009, point 8 ; ADR 0010, point 15) ; l'**interface du point d'entrée `calculer_provisions()`** et la forme de l'objet retourné (ADR 0006 ; ADR 0010, points 5 à 10) ; le **catalogue des configurations de garanties** (ADR 0005) ; le **format des scénarios économiques** (v2, ADR 0005, point 8) ; le **format des jeux simulés et de la loi vraie** (ADR 0008) ; le **critère de non-régression** (ADR des références, première branche qui en produit) ;
- un résultat final ou un verdict change (Fable sur décision du mainteneur seulement).

Le nombre d'issues d'un lot n'est qu'un complément : un gros lot fait passer en jugement, il ne déclenche jamais Fable à lui seul ; une issue unique à fort impact est sensible quel que soit le lot.

### 4.3 Seuil « macro » du point d'étape (Fable proposé au mainteneur)

Un nouvel ADR d'architecture, ou le remplacement d'un ADR, est proposé ; **ou**, selon leur importance, au-dessus des seuils suivants (adaptés le 7 novembre 2026) :
- **une famille de calcul touchée** (ADR 0005 : module `engagement`, `triangle`, `risque_en_cours`, `projection`, ou le module `regles_comptables` de la catégorie « règle comptable ») dans sa fonction commune à plusieurs garanties, ou le graphe d'appels des modules modifié (ADR 0006, point 3) ;
- **un poste dont la provision totale change** (par garantie et par référentiel, A3), hors régénération déjà visée ;
- au moins deux branches suivantes redécoupées ou réordonnées (§ 2 de `docs/feuille-de-route.md`) ;
- un jalon dont le contenu change (E1.5 : v1 prévoyance, v2 épargne, v3 retraite, PRC).

Sous le seuil : jugement, sans question au mainteneur.

### 4.4 Ni Fable ni effort : obtenir une information ou une preuve

- **Deux lectures d'une source** : vérifier d'abord qu'il ne s'agit pas d'un problème de documentation (version erronée, texte inaccessible, extraction défectueuse) ; si oui, obtenir la bonne source. Si les deux lectures subsistent, `regulatory` les décrit, `actuary` éclaire l'interprétation et le mainteneur tranche (`CLAUDE.md`) : Fable n'est pas requis.
- **Issue insuffisamment décrite** : question au mainteneur (libellé `needs-info`), pas d'escalade.
- **Source non retrouvée** par l'agent : décision du mainteneur, même si l'agent se dit sûr.
- **Question qu'aucun test ni aucune source ne tranche** : d'abord chercher la mesure ou la source ; si le blocage est de raisonnement, Fable est **proposé**.

## 5. Transitions, plafonds et arrêts

### 5.1 Cinq actions, choisies selon la nature du blocage

| Blocage constaté dans le retour | Action | Forme |
|---|---|---|
| statut `complet` sans les preuves prévues, retour marqué partiel par Claude Code (plafond de tours `maxTurns` atteint), ou retour sans bloc « Retour » | **relance ciblée** | reprise du même agent (`SendMessage`), contexte conservé, même fiche ; statut requalifié `partiel` |
| exploration incomplète (lectures non faites, périmètre non couvert) ou blocage de raisonnement, en routine | **hausse d'effort** | consultation neuve de la fiche `-approfondi`, avec le dossier (§ 5.4) |
| exploration incomplète en jugement | **relance ciblée** | reprise du même agent (`SendMessage`), même fiche ; ensuite arrêt (§ 5.2) |
| blocage de raisonnement en jugement, ou critère du § 4.1 | **changement de modèle** | consultation neuve de la fiche `-approfondi` avec `model: "fable"`, avec le dossier |
| information, source ou mesure manquante | **obtenir l'information ou la preuve** | lancer la mesure, retrouver la source, ou demander au mainteneur |
| décision réservée (visa, deux lectures, approche, source non retrouvée, Fable proposé) | **décision humaine** | question au mainteneur, avec les rapports |

Ordre selon la nature du blocage : information → preuve ; exploration → effort ; raisonnement → effort en routine, puis modèle en jugement. Pas de palier Opus `high` imposé avant Fable quand un critère du § 4.1 est présent d'emblée : § 4.1.3 (ADR d'architecture) dès le départ, § 4.1.2 (désaccord) dès qu'il est constaté, même entre consultations de routine.

### 5.2 Plafonds

- **Par question** : au plus une relance ciblée, une hausse d'effort et une consultation Fable ; ensuite arrêt et compte rendu au mainteneur, statut `revue requise` ; l'accord du mainteneur lève le plafond (§ 5.5).
- **Par branche de travail** : au-delà de **3 consultations Fable** (ADR compris), accord du mainteneur avant chaque nouvelle consultation. Les consultations de relecture de fond d'une revue de version, couvertes par la réponse du mainteneur à son étape 3, ne comptent pas.
- **Par consultation** : `maxTurns` de la fiche (60 ou 80). Ce plafond borne les tours, **pas les tokens** ; une réponse courte ne borne pas le raisonnement.

### 5.3 Modèle indisponible, plafond atteint

Arrêt et question au mainteneur : attendre, ou accepter une consultation Opus `high` (`xhigh` pour la relecture de fond d'une revue de version) dont l'avis porte la mention « rendu sans Fable, à revoir ». Jamais de remplacement silencieux : la session principale compare le modèle servi, relevé par le journal (§ 7), au modèle demandé, qu'elle note dans la ligne d'escalade de la PR (le journal ne voit pas le `model` passé à l'appel).

### 5.4 Dossier d'escalade

Une consultation neuve (hausse d'effort ou changement de modèle) reçoit un dossier court, et non une nouvelle revue globale :

```
Question résiduelle :
Contraintes (ADR, invariants, décisions M-n) :
Conclusions établies (avec leurs preuves) :
Sources et fichiers utiles (chemins, articles) :
Tentatives et résultats (fiche, modèle, statut, ce qui a manqué) :
Contradictions :
Preuve attendue pour conclure :
```

### 5.5 Priorité entre règles

1. `CLAUDE.md` (visa, décisions réservées au mainteneur, deux lectures d'une source) ;
2. indisponibilité d'un modèle ou plafond atteint (§ 5.2, § 5.3) : arrêt et question au mainteneur ; son accord lève le plafond ;
3. décisions explicites du mainteneur ;
4. critères du § 4.1 ;
5. jugement de la session principale, appuyé sur les signaux du § 3.

Un signal auto-déclaré (difficulté ressentie, note de confiance) complète l'analyse sans la remplacer.

## 6. Retour structuré des agents

Chaque consultation se termine par un bloc « Retour » (fiches `architect`, `actuary` et `regulatory`, section « Retour ») : statut (`complet`, `partiel`, `revue requise`), résultat, preuves (chaque conclusion vérifiée / hypothèse / non vérifiée), informations manquantes, décisions non résolues, critères déclenchés (§ 4), prochaine action recommandée. `architect` y ajoute le tableau de couverture du lot et les dépendances modifiées. `complet` exige toutes les preuves prévues au § 3 ; sinon la session principale requalifie en `partiel` (§ 5.1).

## 7. Traçabilité

- **Journal local** : le hook `SubagentStop` (`.claude/hooks/journal_agents.sh`) ajoute une ligne JSON par sous-agent terminé (toutes fiches, pas seulement les consultations) à `.claude/journal-agents.jsonl` (non versionné) : date, agent, identifiant, modèles servis, nombre d'appels au modèle, contexte au dernier appel (tokens d'entrée, cache compris), durée. Il ne mesure ni l'effort (non exposé) ni les tokens de sortie (non fiables dans le transcript). Le transcript est écrit de façon asynchrone et peut ne pas contenir les derniers messages quand le hook s'exécute : appels et contexte au dernier appel sont des minorants possibles. En session cloud, il disparaît avec le conteneur : avant la fin d'une telle session, la session principale colle la sortie de `bash .claude/outils/bilan_journal.sh` dans un commentaire de la PR de la branche de travail.
- **Bilan** : `bash .claude/outils/bilan_journal.sh` agrège le journal par agent et par modèle. Une reprise (`SendMessage`) ajoute pour le même sous-agent une ligne cumulative (appels, durée attente comprise) : le bilan ne garde que la dernière et compte les reprises.
- **Trace durable** : chaque escalade (hausse d'effort, Fable), relance ciblée ou arrêt est noté par la session principale dans la PR de la branche de travail, une ligne : `fiche / modèle / critère déclenché / statut obtenu / suite`. Hors de toute branche ouverte (point d'étape entre deux branches, par exemple), la ligne va dans la section « Escalades, relances et arrêts hors branche » de `docs/feuille-de-route.md`, et une consultation Fable faite hors branche compte pour la branche suivante (§ 5.2).
- `/usage` (abonnement) attribue approximativement l'usage récent aux sous-agents (24 h ou 7 jours, poste courant seulement) ; l'export OpenTelemetry est l'autre source, que le modèle ne configure pas.

## 8. Calibration et retour arrière

- **Calibration** : après les dix premières consultations `architect`, `actuary` et `regulatory` d'un projet, puis à chaque point d'étape d'`architect`, relire le bilan du journal et les lignes d'escalade des PR : part des relances ciblées (fiches trop légères ?), escalades vers Fable et leur apport réel, contexte au dernier appel (lectures trop larges ?). Ajuster les seuils et efforts par un commit `docs:` motivé ; une réorientation durable s'annote dans l'ADR 0001.
- **Retour au comportement antérieur** (Fable pour tout), sur décision du mainteneur : de préférence, annuler le commit de fusion de la PR qui a introduit la politique (`git revert -m 1 <sha>`), puis rétablir l'ADR 0001 (que l'annulation supprime) avec une annotation datée « Politique abandonnée le … » (ou `superseded by NNNN` si un nouvel ADR consigne le retour) ; dans un projet créé depuis le modèle, qui n'a pas ce commit, ou à défaut, à la main : remettre `model: fable` dans `architect.md`, `actuary.md` et `regulatory.md`, retirer `effort` et `maxTurns`, retirer `architect`, `actuary` et `regulatory` de `ROLES` dans `.claude/outils/fiches_jumelles.sh`, supprimer leurs fiches `-approfondi`, retirer de `CLAUDE.md` le paragraphe « Routage du modèle et de l'effort », et annoter l'ADR 0001.

## 9. Adapter la politique à un projet

Emplacements réellement lus :

| Emplacement | Ce qu'on y adapte |
|---|---|
| `docs/agents/routage.md` (ce fichier) | matrice (§ 3), seuils et contrats partagés (§ 4.2, § 4.3), plafonds (§ 5.2) |
| frontmatter de `architect.md`, `actuary.md` et `regulatory.md` | effort et `maxTurns` de routine ; le script reprend leur modèle, leurs outils et leur corps dans les fiches `-approfondi` |
| `.claude/outils/fiches_jumelles.sh`, variables `ROLES`, `EFFORT_APPROFONDI`, `TOURS_APPROFONDI`, fonction `parametres` | rôles dédoublés (experts supplémentaires), effort et plafond de jugement ; paramètres propres à un rôle (`coder-approfondi`, § 10) |
| frontmatter de `coder.md`, `audit.md`, `docwriter.md`, `app-review.md` | modèle et effort des agents de réalisation et de vérification (§ 10) |
| `docs/agents/revue-de-version.md`, « Réglages » et « Seuil » | modèle et effort de chaque étape de la revue de version, seuil de défauts et seuil d'alerte |
| `CLAUDE.md`, « Sous-agents » | renvoi à ce fichier ; règles qui priment (§ 5.5, rang 1) ; liste du § 4.1, plafonds du § 5.2 et règles du § 10, recopiés : à tenir identiques |

Ces critères s'articulent avec `CLAUDE.md` sans le remplacer : les décisions qu'il réserve au mainteneur restent les siennes quel que soit le modèle. Vérification : `bash .claude/outils/fiches_jumelles.sh --verifier` (CI), puis, de préférence dans une session neuve, une consultation de chaque fiche suivie de `bash .claude/outils/bilan_journal.sh` pour lire le modèle servi.

Exemple d'adaptation (projet de calcul réglementaire) : contrats partagés = table des paramètres réglementaires et format d'entrée ; seuil « macro » = une couche de calcul touchée suffit ; un deuxième expert `regulatory` ajouté à `ROLES` ; validation après audit en jugement, parce qu'un écart de conformité y coûte plus qu'une consultation Opus `high`.

## 10. Agents de réalisation et de vérification

Décision : ADR 0002. Le modèle et l'effort sont fixés par la fiche ; la session choisit seulement entre `coder` et `coder-approfondi`, et passe l'effort `high` dans deux cas, auxquels s'ajoutent les réglages de la revue de version (ADR 0016).

| Fiche | Modèle | Effort | Emploi |
|---|---|---|---|
| `coder` | `sonnet` | `high` | par défaut |
| `coder-approfondi` | `opus` | `medium` (`high` à l'appel, sur accord du mainteneur ; `high` à l'appel pour l'inventaire d'une revue de version) | d'office en circuits 1 et 2 ; ailleurs sur accord du mainteneur |
| `audit` | `opus` | `medium` (`high` à l'appel pour la revue finale complète, règle 10 ; `xhigh` à l'appel pour l'audit de version) | — |
| `docwriter` | `opus` | `medium` | — |
| `app-review` | `sonnet` | `high` | — |

- **`coder-approfondi`** : même corps et mêmes outils que `coder`, générée par `bash .claude/outils/fiches_jumelles.sh` (fonction `parametres` : modèle Opus, effort `medium`, sans plafond de tours propre : celui de `coder.md`, aucun aujourd'hui) ; ne jamais la modifier à la main.
- **D'office** : en circuits 1 et 2 de `CLAUDE.md` (évolution ou correction de fond), chaque appel de `coder`, reprises comprises, va à `coder-approfondi`.
- **Sur accord du mainteneur** (un message, réponse oui / non ; pas de plafond chiffré, chaque emploi est validé) : la session propose `coder-approfondi` pour une tâche de codage longue ou complexe — par exemple plusieurs modules ou un contrat partagé touchés, un refactoring étendu, un algorithme à concevoir — ou pour reprendre une issue de circuit 3 finie en `arrete` parce que `coder` n'a pas corrigé les constats après la reprise. Un arrêt pour une autre raison (question de fond, visa, contradiction entre vérificateurs) suit `CLAUDE.md`, sans changement de fiche. L'effort `high` (paramètre `effort` de l'appel) se propose de même, en le motivant.
- **Workflow `circuit-technique`** (circuit 3) : `coder` par défaut ; le mainteneur, qui seul lance le workflow, y confie l'issue à `coder-approfondi` par l'option `--approfondi` (`--approfondi=high` pour l'effort `high`) : la donner vaut accord. Le rapport du workflow indique la fiche employée ; une option mal formée arrête le workflow. Les étapes mécaniques (état du dépôt, batteries) restent sur `audit` en effort `low`. Pour relancer avec `--approfondi` une issue finie en `arrete`, l'arbre de travail doit être propre (le workflow le vérifie au lancement) : la session sauvegarde d'abord hors du dépôt le travail du premier passage (`git diff` et les fichiers non suivis listés au rapport), puis, avec l'accord du mainteneur, remet l'arbre à la tête de lancement ; à défaut, elle reprend l'issue hors workflow (`coder-approfondi` sur l'arbre en l'état, puis `audit` léger).
- **Revue de version** (ADR 0016 ; `docs/agents/revue-de-version.md`, « Réglages ») : `coder-approfondi` y fait l'inventaire des décisions inscrites dans le code en effort `high`, la règle valant accord du mainteneur ; `audit` y relit tout le code en effort `xhigh`, sur Opus, jamais sur Fable ; `app-review` y garde le réglage de sa fiche.
- **Trace** : chaque emploi de `coder-approfondi` hors circuits 1 et 2, et chaque passage de `coder-approfondi` à l'effort `high`, est noté d'une ligne dans la PR : `fiche / modèle / critère déclenché / statut obtenu / suite` (§ 7).
- **Motifs** : `coder` exécute des tâches délimitées par un plan ou une issue, et ses erreurs sont rattrapées par les batteries et par `audit` ; le fond et les tâches longues ou complexes gardent Opus ; `audit`, dernier filet, et `docwriter`, dont le livrable est relu par des tiers, restent sur Opus. Fixer l'effort dans chaque fiche évite qu'une session lancée en effort élevé y entraîne tous les agents.
- **Calibration** : comme au § 8, à chaque point d'étape d'`architect` : modèles servis (journal, § 7), reprises et arrêts du workflow, constats trouvés en revue finale complète, emplois de `coder-approfondi` notés dans les PR.
- **Retour arrière** : de préférence, annuler le commit de fusion de la PR qui a introduit l'ADR 0002 (`git revert -m 1 <sha>`). À la main : dans `coder.md`, remettre `model: opus` et retirer `effort`, la mention « Fiche de routine » et la consigne de périmètre ; retirer `effort` d'`audit.md`, `docwriter.md` et `app-review.md` (l'effort redevient celui de la session) ; retirer `coder` de `ROLES` et son cas de `parametres`, supprimer `coder-approfondi.md` et l'option `--approfondi` du workflow ; dans `CLAUDE.md`, retirer le paragraphe « Modèle et effort des agents de réalisation et de vérification » et rétablir le principe 8 ; dans ce document, retirer ce § 10 et ses renvois (introduction, § 2, § 9) ; retirer les entrées de `CONTEXT.md` et du README, et la mention de `coder-approfondi` du modèle de PR ; annoter les ADR 0001 et 0002. Un retour partiel (par exemple `coder` seul sur Opus) garde les efforts fixés des autres fiches.
