# Handoff — claude/maintien-garantie-deces (22 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `90e2368` (dernier commit avant ce handoff ; dernier commit de `R/` : `0715ba8`). Batteries : non relancées sur `90e2368`, qui n'ajoute que des scripts hors CI et la fiche ; CI de **`29eadb4`** (job 157795834274) entièrement verte : unitaires **4 983 OK**, 0 ECHEC, 5 ATTENDU ; reproductibilité **242 OK**, 1 ATTENDU (#262) ; concordance `--strict` **45 OK**. La CI du commit de ce handoff fait foi.

**Conteneur** : locale `C` par défaut, qui fait échouer des tests (#407). Avant toute batterie ou tout workflow : `echo 'LC_ALL=${LC_ALL-C.UTF-8}' > ~/.Renviron` (hors dépôt ; un `LC_ALL=C` explicite reste possible, testé). La batterie unitaire complète y a pris près de deux heures, deux calculs tournant en parallèle : la lancer seule, car la tâche de fond du workflow est coupée à 2 h. Un push annule le run de CI en cours.

## 1. Suite prévue

Branche B5c, PR brouillon **#412**, périmètre fermé #166, #413, #106, #414. Rang 1 (#166) fait ; spécification `0.1.0` visée.

1. Si la PR **#416** (correctif de #398) est fusionnée : fusionner `main` dans la branche, puis relancer les batteries.
2. Faire valider le rang 1 par `actuary` (circuit 1, **non fait**), avec les questions de la rubrique 2.
3. **Rang 2, #413**, par `coder-approfondi` : spécification, § 10.1 et § 10.2.

Le correctif de **#407** est commandé (M1373) mais **non lancé** : branche temporaire partie de `main`, workflow `circuit-technique`, puis PR vers `main`. Le corps de l'issue et son commentaire citent quatre tests, dans deux fichiers, et « une trentaine » d'échecs sous `C` : les recenser d'abord.

## 2. En cours, et pourquoi

Aucun travail non commité.

**Écart au plan** : le rang 1 a été commité avant la fusion de #398 et #407 dans `main`, contrairement au plan 0a (P1), pour ne pas perdre le travail avec le conteneur. Fichiers disjoints de ceux de #416 (vérifié).

**Questions à `actuary`**, avant le rang 3c, issues de l'audit du rang 1 :
- Critère 3 de la spécification (§ 3), « même ligne avec ou sans dossier » : faux quand un motif de sortie manque et que D12 est exclu. Avec dossier, le poste s'arrêterait ; sans dossier, le sinistre est exclu. Réserve à écrire, ou règle à changer ?
- § 9.1, point 2 : la liste des arrêts ne nomme pas l'état déterminé dont la date d'entrée est inconnue (survenance absente ou refusée ; date et cause `NA`). Un lecteur qui ne teste que `cause` le laisserait passer.
- § 8 : part des assurés en arrêt dans P3 sur `v1-modeste-08`, 783 € et dix arrêts en 0r contre 714,75 € et neuf arrêts en 0b, cause inconnue. Le mainteneur a tranché QB5c-2 sur 714,75 ; l'écart lui a été signalé ensuite. À expliquer avant le visa des totaux.

**Points à tenir par `coder-approfondi`** (annotations de rang 0, 22/12/2026) :
- rang 2 : le « pas annuel exigé » de la table de mortalité n'est contrôlé par rien ; contrôle explicite, refus et test à écrire (ADR 0014) ;
- rang 3a : mesurer tôt le volume d'échéancier, jusqu'à 10 569 pas pour une unité (spécification, § 15) ;
- rang 3c : l'exigence de 143-12 et la colonne `provision` se lisent chacune par une seule fonction (ADR 0007 et 0010).

Prototypes et valeurs attendues : `tests/contre_verification/b5c/` (`LISEZMOI.md`). G1 et G2 y ont été rejoués par la session ; les variantes du § 11.5 ne l'ont pas toutes été.

## 3. En attente du mainteneur

- **Fusion de #416** (#398) une fois sa CI verte : jobs « Tests » et « Invariance du bilan » en cours à la rédaction.
- **Commentaire sur #297** (arrêté du 27 juillet 1988, mutuelles) : texte prêt à la fin de `docs/recherche/2026-12-22-lectures-regulatory-b5c-0r.md` ; accord demandé, sans réponse.
- **Commentaire sur #413** : dire que la part du décès se déclare par état, dans `surmortalite` sous `tables$mortalite_arret_travail` (M1384), et non « par loi et par état » ; accord demandé, sans réponse.
- **Issue proposée, non créée** : dans `tests/unitaires/base_construite_arret.R`, les vérifications « critère 1 (§ 8.3) » et « I3 : montants des unités » comparent des zéros attendus sous une tolérance non nulle ; les comparer à part (relevé par `coder`, #398).
- **Visa à venir, rang 3c** : totaux `deces` mesurés de G1 et G2 (attendus 216 500,19 et 389 847,78). Le visa 0d ne les couvre pas (M1387).

## 4. Renvois

- **Fiche et plan 0a** : `docs/feuille-de-route.md`, § 1.37 ; décisions **M1372 à M1388** (§ 4.12) ; prochain numéro **M1389**, prochaine question **Q-276**.
- **Spécification** : `docs/specifications/b5c-maintien-garantie-deces-v1.md` ; lectures 0r : `docs/recherche/2026-12-22-lectures-regulatory-b5c-0r.md`.
- **Commits** : `28abfbf` (point d'étape), `91b5b8e` et `b26ab93` (plan 0a), `2d4b54b` (0r), `6393eee` (0b) ; la suite par `git log e789de9..90e2368`.
- **Issues** : créées #413, #414, #415 ; fermées #395 et #406 (doublon de #386).
- **Handoff précédent** : `a2120d8`.

## 5. Skills, agents et workflows suggérés

- `actuary` (validation du rang 1, questions ci-dessus), puis `coder-approfondi` et `audit` léger à chaque rang.
- `circuit-technique` pour #407, déjà commandé (M1373), dans un clone distinct de l'arbre de B5c : le workflow travaille dans le répertoire courant de la session.
