# Handoff — claude/invalidite-attente (19 décembre 2026, fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `5504c26` (dernier commit avant ce handoff ; version 0.32.0). Batteries, conteneur, `LC_ALL=C.UTF-8` : reproductibilité **234 OK, 0 ECHEC, 1 ATTENDU** et concordance `--strict` **45 OK** sur `5504c26` (session) ; unitaires **4907 OK, 0 ECHEC, 5 ATTENDU** sur `4298af1` (revue finale d'`audit` ; le conteneur compte 13 de plus que la CI, écart constant antérieur à la branche), puis seul fichier touché depuis, `tests/unitaires/base_construite_arret.R`, **165 OK** sur `fea123c` (`coder-approfondi`, audit de la reprise). CI : dernière CI terminée sur la branche, `94636fc` (rouge attendu, ADR 0011 point 25 : 4894 OK, puis 6 ECHEC de reproductibilité sur I1 à I3 jusqu'au commit de référence) ; les runs suivants ont été annulés par les poussées successives ; **la CI qui fait foi est celle du commit de ce handoff** (attendu : unitaires 4894 + 3 tests de `fea123c`, reproductibilité 234 OK, concordance 45 OK).

## 1. Suite prévue

Branche de travail `claude/invalidite-attente` (B5e), PR **#389**, fiche `docs/feuille-de-route.md` § 1.35. **Tous les rangs sont faits** (1 à 4c), passage de `docwriter`, validations d'`actuary` et de `regulatory`, revue finale complète (`audit`, effort `high`) et `/code-review`, corrections et contrôles de ces corrections.

1. Vérifier la **CI du commit de ce handoff** (quatre jobs verts) ; puis `bash .claude/outils/controle_handoff.sh origin/claude/invalidite-attente` au statut 0, cocher les cases de la PR, **sortir la PR du brouillon** et rendre la main au mainteneur pour la fusion (commit de fusion).
2. Après la fusion : vérifier que #355, #347, #390, #391 et #371 sont fermées ; fermer **#378** par un commentaire qui cite `5e4d126` (corps de la PR) ; point d'étape d'`architect` en premier commit de la branche suivante (ligne B5f `claude/invalidite-a-constituer`, M1278).
3. Prochain numéro **M1322**, prochaine question **Q-258**.

## 2. En cours, et pourquoi

- **Écart de 13 tests unitaires entre le conteneur et la CI** : constant, antérieur à la branche, non localisé. La CI fait foi.
- **Points relevés, non traités sur la branche** (aucun résultat en jeu) :
  - `docs/adr/0009-tables-en-entree-formats-provenance.md:212` cite encore 143-12 au « texte 139, p. 672 » sans la correspondance avec la p. 47 de l'extrait (`regulatory`, hors du diff contrôlé) : à reprendre avec #395.
  - La documentation pourrait renvoyer, pour sa citation de l'art. 7 de la loi 89-1009 (`sec:engagement-attente`), au complément du 18/12/2026 de `docs/recherche/2026-12-16-lectures-regulatory-b5e-0r.md` (`e67400e`) (suggestion facultative de `regulatory`).
  - Nuance de rédaction facultative (`actuary`, contrôle de R3) : c'est le traitement hors des axes de la loi de passage, non la lecture de la loi de maintien au-delà de 61 ans, qui fait varier le motif d'arrêt (spécification de B5e § 2.2, annotation 0.1.5 ; documentation, paragraphe des transitions croissantes).
  - Question ouverte de `coder-approfondi` pour `actuary` : le poste `invalidite_en_attente` ne contrôle pas, avant D03a, la périodicité et le terme de la **propre** garantie du dossier, comme le fait le poste des indemnités (`R/engagement.R` ~4479) ; il lit ceux de la version liée. Antérieur à M1, non tranché.
  - L'annotation de fin de branche de l'ADR 0010 (`8508119`) ne mentionne pas le passage à **0.32.0** (`5504c26`) au point 24, comme l'avait fait celle de B5b : à reporter au point d'étape.
- **Constat de `/code-review`** (unité sans date de survenance retirée en silence) : **non atteignable** de bout en bout, mesuré par la session (`sinistres.date_survenance` obligatoire : les deux postes `incapacite` arrêtés `manquant_obligatoire`, couple I6 altéré) ; à noter dans la PR.
- Les rapports des agents de cette session (avis, matrices, scripts de mesure) sont hors dépôt et perdus avec le conteneur ; leurs conclusions sont dans les messages de commit, la feuille de route (M1312 à M1321) et les annotations 0.1.5.

## 3. En attente du mainteneur

- **Fusion de la PR #389** après CI verte (commit de fusion).
- **Issues créées sur accord, hors périmètre**, à ranger au prochain point d'étape (§ 3 de la feuille de route) : **#397** (contrats individuels : `passage_pondere` arrêté faute d'assiette), **#398** (tolérances de tests multipliées par la valeur attendue), **#399** (chiffres d'exécution dans la section des indemnités journalières), **#400** (part de la sécurité sociale par catégorie), **#401** (rentes fictives de poids nul ; statut `exact` d'une unité sans terme dû possible, M1321).
- Issue proposée au handoff précédent, **non créée** : `parametres.valeur` d'un type incompatible provoque une erreur non classée « values must be type 'double' » (reconfirmée par `coder-approfondi` à la reprise de M1) ; à rapprocher de #396.
- Libellé de type (`bug`, `enhancement`) des issues #397 à #401 : seulement `needs-triage`.

## 4. Renvois

- **PR #389** : journal, escalades et reprises (à compléter des lignes de cette session, voir le corps de la PR).
- **Commits de cette session** (`50edaa0..5504c26`) : reliquat du rang 4a `9352b3b` ; rang 4b `94636fc` (visa M1314) ; rang 4c `f5e2a68` (référence, run 50370177340) et `e0d2f3b` ; `docwriter` `d85c658`, `12a3cba`, `02f1388`, `6545441`, `964ccff`, `e395876` ; spécifications `5945dfc`, `fb8dda7`, `42ecc68`, `6999383`, `b53bd6a`, `439f325`, `709b61d` ; ADR et `CONTEXT.md` `8508119`, `5fab463`, `3fbf4ec` ; feuille de route `8cc13eb`, `c50286d`, `4298af1`, `5df48e8` ; corrections de validation `28f9f37`, `e465cc9`, `e67400e` ; revue finale `fea123c` (M1), `49f2c97` ; version `5504c26`.
- **Décisions** : M1312 à M1321 au § 4.12 de `docs/feuille-de-route.md`.
- **Spécification** : `docs/specifications/b5e-invalidite-attente-v1.md`, version 0.1.5 et compléments ; spécification de B5 1.1.4 (§ 2.5).
- **Recherche** : `docs/recherche/2026-12-16-lectures-regulatory-b5e-0r.md`, compléments du 17/12 (P6) et du 18/12 (art. 7 de la loi 89-1009, R343-7).
- **Handoff précédent** : `50edaa0`.

## 5. Skills, agents et workflows suggérés

- Session de fusion : aucun agent ; `gh api` pour la CI, le corps de la PR et la sortie du brouillon (`pulls/389/ccr/ready_for_review`).
- Branche suivante : `architect` (point d'étape, rangement de #397 à #401, report de la version 0.32.0 à l'ADR 0010) ; `actuary` pour la question sur la propre garantie du dossier (§ 2).
