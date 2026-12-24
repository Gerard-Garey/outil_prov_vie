# Handoff — claude/double-effet (24 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `b283270`. **CI de cette tête non lue** (poussée avec ce handoff ; un passage dure environ 1 h 45). Dernière CI verte complète : `14f9943` (rang 4a), unitaires **5 365 OK**, 0 ECHEC, 5 ATTENDU ; reproductibilité **258 OK**, 1 ATTENDU ; concordance **45 OK**. Rang 4b (`8d30cd0`) vérifié en local seulement : les six fichiers unitaires touchés par la reprise à 0 ECHEC (2 134 OK), les autres verts avant elle ; 24 couples `identical()` hors empreinte du code ; contrôles verts ; concordance 45 OK sur `b283270`. Reproductibilité (266 OK, 3 ATTENDU) mesurée avant la reprise.

**Conteneur** : `export LC_ALL=C.UTF-8` avant toute batterie, y compris dans les consignes aux agents. Un push annule le run de CI en cours. **Batterie unitaire en 42 min au lieu de plus de 2 h** : installer le package une fois, puis un processus `Rscript` par fichier de `tests/unitaires/` (sourcer `harnais.R`, `library(provie)`, `source()` du fichier), trois ou quatre à la fois, `donnees.R` en premier (environ 40 min à lui seul). Découper un fichier en tranches ne gagne rien : le coût est hors des vérifications.

## 1. Suite prévue

Branche **B6** (double effet), PR brouillon **#427**. Faits : rangs 1, 2, 3, 4a et 4b.

1. Lire la CI de la tête.
2. **`audit` du diff de la reprise du rang 4b**, commité sans cette relecture pour ne pas le perdre. À vérifier dans `8d30cd0` : gardes sur les dossiers clos de `.lectures_second_deces()` (constat majeur : une ligne de famille refusée d'un dossier clos arrêtait les deux postes), `.debut_lecture()`, `.situations_rente()` (`R/donnees.R`), cause `dossier_non_ouvert_indetermine`, `depassement` à `NA`.
3. **Consignation par `architect`** (rien n'est à jour depuis `69b44d0`) : fiche § 1.38 (rangs 3, 4a et 4b), questions Q-296 à Q-298, annotations de la spécification listées en rubrique 2.
4. **Rang 5, #431** (capitaux dus ; spécification, § 8), par `coder-approfondi`, puis `audit`, `actuary-approfondi`, `regulatory`, et **visa du mainteneur** sur les totaux mesurés de E1 et E2 (prévus : 665 278,30 et 697 201,81 €).
5. Régénération des références sur la CI, puis fin de branche.

## 2. En cours, et pourquoi

Rien d'engagé hors des commits.

**Pour le rang 5** :
- `partage_dossiers_conjoint()` : dans `capitaux_dus`, un motif non `NA` veut dire que la date du second décès n'est pas connue ; DE3 doit être arrêté. Les garanties invisibles et les codes refusés n'y figurent pas : garder les arrêts du bilan.
- E1 et E2 sont déclarés `a_produire` avec des plans sans `capitaux_dus` : les étendre.

**Avis d'`actuary-approfondi` déjà codés, à porter à la spécification** (aucun ne change une valeur du § 8.3) :
- § 2.1 : la temporaire décès publie le plus petit **dossier** d'une version de garantie invisible (question ouverte, soldée ; `5e54b66`).
- § 3.4 : source « autre dossier » rapprochée sur la **personne** ; si elle est indéterminée, état non déterminé en dernier recours. Une source de date inconnue rend l'état non déterminé. Source « sinistre » écartée si le conjoint porte l'identifiant de l'assuré. Plusieurs `second_deces` : la date la plus ancienne.
- § 3.5 : décès le jour S lu sur un autre dossier : simultané, sauf `second_deces` ou capital fixé au dossier même. Un décès antérieur à S lu ailleurs : non déterminé.
- § 3.7 : D02a ne vise pas `second_deces`, `fixation_capital` ni la clôture ; écrire « date refusée ou absente ».
- § 5.2 : `loi_age_enfant` est la loi du plus jeune enfant ; sous `par_enfant`, exact pour une seule naissance manquante, majorant au-delà.
- § 5.3 : q' = 1 si q = 1, sinon min(1, κ q). **À signaler au mainteneur** : sans cela, tout κ < 1 arrêtait la garantie dès un enfant handicapé.
- § 5.4 : `jugement_expert` aussi pour un décès simultané, une loi lue hors de ses axes, la structure familiale du plan.
- § 6.3 : D03h exigée même sous un taux déclaré. § 7.2 : dossier clos restitué à 0 dans DE1 seul, sans échéancier.
- § 7.3 : deux ajouts à la liste visée, `sans_enfant_a_charge` et `dossier_non_ouvert_indetermine`, **à porter au mainteneur avec le visa du rang 5** ; `mortalite_corrigee` : `NA` si la table n'est pas homologuée ; `remariage_ignore` compte les dossiers échus.
- § 10, limites : enfant non rattaché devenu majeur entre la dernière information et l'arrêté ; dates différentes de `second_deces` non signalées ; enfant né après S (Q-297).

**Pour `docwriter`, en fin de branche** : surfaces d'impact dans les messages de `ce5a185`, `40fadbe`, `5e54b66`, `33e4d4f`, `14f9943` et `8d30cd0`. En plus : « seule imputation d'une naissance sous D03a » à préciser (« à partir d'un âge ») ; `PAS_USAGES_SANS_TRANSITION` à rattacher aussi à `mortalite_conjoint_capital` aux deux passages où le nom a seulement été remplacé ; limites relevées par `regulatory` : table homologuée de rente ou non prudente non signalée à κ = 1, contrat individuel fini après le premier décès sans ligne `contrat_resilie` ; `depassement` ajoute un an à `age_limite_conjoint`.

**Une fonction ou constante nouvelle de `R/` sans point fait échouer la concordance** tant qu'elle n'est pas au tableau du `.tex` ; compiler ensuite, la CI refusant tout `Overfull`. Un `\allowbreak` dans une valeur ou un nom de constante casse la concordance : reformuler la phrase.

## 3. En attente du mainteneur

Les trois premières questions ont été posées en session, sans réponse ; leurs numéros ne sont pas encore consignés.

1. **Q-296, dates de décès du conjoint discordantes** (une source au jour S, une autre après). (a) *recommandé* : simultané seulement si toutes les dates valent S, sinon capital dû (environ 130 000 € sur N1) ; (b) règle actuelle : 0, signalé, non prudent ; (c) arrêt. (a) modifie la lecture de M1415. **À trancher avant le visa du rang 5.** Le code suit (b).
2. **Q-297, enfant né après le premier décès et enregistré né** : `.reconstituer_capital()` arrête le poste (`famille_non_determinee`), en capital décès comme en double effet, alors que M343, M662 et M1144 le comptent à naître. Issue à créer ; *recommandé* : la traiter dans B6 (un total `deces` peut passer d'arrêté à calculé, donc visa). Règle : compté si `date_naissance` > survenance.
3. **Q-298, issue à créer** : « Membre de la famille égal à l'assuré lui-même (`id_assure_membre`) : aucun contrôle, décès du conjoint lu à tort » ; touche `rentes_a_date()` et D07a. Le double effet s'en protège.
4. **Issue proposée, non encore soumise** : `garanties_souscrites.maintien_deces` refusée de type : hypothèse D03h déclarée non appliquée, puis refus trompeur « sans hypothèse D03h déclarée » (rapporté par `audit`, aussi sur R3 ; antérieur à B6).
5. **Issue proposée au handoff précédent** : « maintien de la garantie décès : hypothèse D03g d'un événement d'IAD caché non signalée » (cause : `.lectures_maintien()` ; mineur).
6. **Rangement de #432, #433 et #434** (feuille de route, § 3), au prochain point d'étape.

Mineur, hors périmètre : libellé `ip_renvoi_L932-23_incertain`, devenu une interprétation depuis les lectures 0r, commun à d'autres postes ; en-tête de `dossiers_garantie_invisible()` (`R/donnees.R`), qui la dit appelée par la seule famille `engagement`.

## 4. Renvois

- **Fiche et plan** : `docs/feuille-de-route.md`, § 1.38 ; décisions M1405 à M1420 (§ 4.13) ; prochain numéro **M1421**, première question libre **Q-296** (employée ci-dessus).
- **Spécification** : `docs/specifications/b6-double-effet-v1.md`, `0.1.2`. **Contre-vérification** : `tests/contre_verification/b6/LISEZMOI.md` (scripts lancés depuis la racine).
- **Commits de la session** : #423 `5e54b66` ; #429 `33e4d4f`, `8482f09` ; #430 `14f9943` (4a), `8d30cd0` et `b283270` (4b).
- **Escalades et reprises** : corps de #427 ; Fable 0/3.
- **Handoff précédent** : `90d5ab1`.

## 5. Skills, agents et workflows suggérés

`audit` (reprise du 4b), `architect` (consignation), `coder-approfondi` (rang 5), puis `audit`, `actuary-approfondi` et `regulatory`. En fin de branche : `docwriter`, puis revue finale complète et `/code-review`.
