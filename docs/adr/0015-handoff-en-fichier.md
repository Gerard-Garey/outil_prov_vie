---
status: accepted
date: 2026-12-05
---

# Handoff dans le fichier unique `docs/handoff.md`, dernier commit de la branche de travail ou documentaire, exigé à jour avant la sortie du brouillon, aligné sur le dépôt modèle

*Rédigé par `architect` le 5 décembre 2026 (fiche de base, routine : consignation d'une décision donnée en session), sur la branche de travail `claude/reliquats-rentes` (B4r, PR brouillon #307). Il reprend, au plus près de son texte et de sa structure, l'ADR 0004 du dépôt modèle public `Gerard-Garey/Modele_vibe_code` (« Handoff dans le fichier unique `docs/handoff.md`, dernier commit de la branche de travail, exigé à jour avant la sortie du brouillon », accepté le 5 décembre 2026 ; lu dans une copie en lecture du modèle dont la tête est `f77ba92`, commit de fusion de sa PR #10, branche `claude/handoff-fichier`), adapté au présent dépôt.*

## Contexte

Depuis la décision **M1097** du 4 décembre 2026 (`docs/feuille-de-route.md`, § 4.9 ; `CLAUDE.md` amendé par la session en `c2b10e5`, branche documentaire `claude/point-etape-74`, PR #300), le handoff n'est plus un commentaire de PR mais le fichier unique et suivi `docs/handoff.md`. La règle a été précisée le même jour par **M1101** (`docs/handoff.md` parmi les recouvrements maîtrisés de l'ADR 0012, point 6 ; exception du point 11 sans objet ; issue #305) et **M1102** (commit du handoff exigé aussi sur une branche documentaire, `CLAUDE.md` amendé en `6343b9a`) : annotation du 4 décembre 2026 de l'ADR 0012. Cette règle n'avait pas d'ADR propre. Elle prévoyait :

- un handoff rédigé seulement sur demande du mainteneur (« rédige le handoff »), la session arrêtant alors les travaux ;
- un commit du handoff « en dernier » sur la branche de travail, **sur celle du correctif rapide** ou sur une branche documentaire (M1097, M1102) ;
- une lecture de `docs/handoff.md` par toute session cloud, à chaque démarrage, à la tête de sa branche de travail (M1097 ; puce « Session cloud » de `CLAUDE.md`) ;
- un contenu en compte rendu (état, fait, issues créées, points ouverts, escalades et compteurs) ;
- aucun contrôle mécanique de « en dernier ».

Le dépôt modèle `Gerard-Garey/Modele_vibe_code`, dont le présent dépôt est issu (`README.md`), a arrêté le 5 décembre 2026 sa propre règle (son ADR 0004). Le mainteneur décide d'**uniformiser le handoff de tous ses dépôts** sur celle du modèle. Motif qu'il a exprimé : l'uniformité entre ses dépôts. Aucune mesure n'appuie la décision.

Le skill `handoff` du plugin `mattpocock-skills` écrit son document dans le répertoire temporaire du système, et non dans l'espace de travail : sans règle du dépôt, `/handoff` et « rédige le handoff » auraient deux destinations (point 13).

## Décision

Arrêtée par le mainteneur le 5 décembre 2026, en session (questionnaire de la session : douze corrections proposées, toutes validées ; précision sur les branches documentaires ; forme de la trace). Elle **remplace la règle de M1097, M1101 (pour sa part relative au handoff) et M1102** telle que `CLAUDE.md` la portait depuis `c2b10e5` et `6343b9a` ; elle est consignée en **M1113** (`docs/feuille-de-route.md`, § 4.10). Les points 1 à 13 reprennent ceux de l'ADR 0004 du modèle ; les points 14 à 16 sont propres au dépôt.

1. **Fichier** : le handoff est le fichier unique `docs/handoff.md`, réécrit en entier à chaque passation. Les précédents se lisent dans l'historique git. Il n'est jamais supprimé et arrive donc dans `main` à la fusion.
2. **« Rédige le handoff »** : la session termine les tâches que le mainteneur a autorisées, puis rédige. Si une tâche bute sur un point de décision (visa, question de fond, batterie en échec qu'elle ne sait pas corriger), elle s'arrête là sans forcer et rédige quand même le handoff, qui dit ce qui reste et pourquoi.
3. **Commit** : un commit de domaine `docs:` qui ne contient que `docs/handoff.md`, le dernier de la session, poussé (ni issue, ni tableau avant / après, ni visa). La réponse de la session donne le chemin et le SHA.
4. **Fin de branche de travail** : la session rédige un handoff d'office, même sans demande du mainteneur. En cours de branche, seulement sur demande.
5. **Verrou** : la PR de la branche de travail ne sort pas du brouillon tant que le handoff n'est pas à jour, c'est-à-dire tant que le dernier commit de la branche n'est pas celui du handoff. Tout commit postérieur (correction après revue, fusion de `main` après un correctif rapide) oblige à le réécrire avant la sortie du brouillon, ou avant de rendre la main pour la fusion si la PR est déjà sortie.
6. **Contrôle du verrou** : le script `.claude/outils/controle_handoff.sh` (copié du modèle) vérifie que le dernier commit ne modifie que `docs/handoff.md` ; la session le lance avant la sortie du brouillon et cite sa sortie. Le modèle de PR (`.github/pull_request_template.md`) gagne une case « Handoff à jour ». Pas de job de CI.
7. **Sortie du brouillon** : par la session, une fois la CI verte constatée sur le commit du handoff ; elle rend ensuite la main au mainteneur pour la fusion.
8. **Correctifs rapides** : aucun `docs/handoff.md` sur une branche de correctif rapide, ni d'office ni sur demande ; le corps de la PR du correctif en tient lieu. Si le mainteneur demande un handoff à ce moment-là, la session demande où le déposer.
9. **Sans branche de travail ouverte** : en lecture, le handoff de `main` fait foi ; en écriture, la session demande où le déposer et n'écrit rien (aucun push direct sur `main`).
10. **Lecture** : seulement quand le mainteneur le demande (« lis le handoff »), pas à chaque démarrage. La session lit `docs/handoff.md` à la tête de la branche de travail et signale les commits faits après lui.
11. **Contenu** : la trame du skill `handoff`, adaptée au dépôt.
    - En-tête : branche, date, nature (cours ou fin de branche), mention « Rédigé par la session principale (IA) », état mesuré (tête, batteries, CI).
    - Cinq rubriques : (1) Suite prévue ; (2) En cours, et pourquoi ; (3) En attente du mainteneur (décisions, visas, issues proposées non créées) ; (4) Renvois (PR, issues, ADR, commits, feuille de route : chemin, numéro, SHA, jamais recopiés) ; (5) Skills, agents et workflows suggérés.
    - Règles : ne rien recopier de ce qui est écrit ailleurs ; marquer chaque affirmation « mesuré » ou « supposé » ; aucun secret ni donnée personnelle ; court, lisible à froid.
12. **Où vit la trame** : `CLAUDE.md` porte la règle en quelques lignes et renvoie à `docs/agents/handoff.md` (nouveau, adapté du modèle : trame, écriture, lecture, sortie du brouillon).
13. **Skill `/handoff` du plugin** : dans ce dépôt, la règle prime. Tout handoff, y compris demandé par `/handoff`, s'écrit dans `docs/handoff.md` ; les principes de contenu du skill restent. `/handoff` vaut « rédige le handoff ».
14. **Branche documentaire** (point d'étape, par exemple) : traitée comme une branche de travail pour le handoff. Handoff d'office en fin de branche, en dernier commit, contrôlé par le script avant la sortie du brouillon (points 4 à 7). C'est **M1102 maintenu sous cette forme** ; précision locale, qui ne contredit pas le modèle (le modèle ne connaît pas de branche documentaire).
15. **Branches parallèles** (ADR 0012) : chaque branche a son handoff ; quand une branche est fusionnée, l'autre, qui fusionne `main` (ADR 0012, point 19), **reprend le fichier dans son propre handoff** (le conflit éventuel se résout par réécriture, jamais par juxtaposition). `docs/handoff.md` reste un **recouvrement maîtrisé** (ADR 0012, point 6, annotation du 4 décembre 2026 ; `RECOUVREMENTS_MAITRISES` de `tests/controles/couloir.sh`, alignée par #305). La fusion de `main` étant un commit postérieur au handoff, elle oblige à le réécrire (point 5).
16. **Handoffs antérieurs** : ceux d'avant le 4 décembre 2026 restent en commentaires de PR et se citent par leur numéro de commentaire ; ceux du 4 décembre 2026, écrits sous M1097, restent dans l'historique de `docs/handoff.md`.

## Options écartées

Les raisons sont celles retenues pendant l'entretien du modèle, que le mainteneur reprend en uniformisant ; « sans raison consignée » quand aucune n'a été notée.

- **Garder la règle de M1097, M1101 et M1102** (sans verrou contrôlé, handoff sur le correctif rapide, lecture à chaque démarrage) : écartée pour le motif donné en contexte, l'uniformité entre les dépôts du mainteneur.
- **Commentaire de PR** (règle d'avant M1097) : déjà remplacé par M1097, non rouvert.
- **Un fichier par branche, ou un fichier daté par handoff** : la session devrait chercher le bon ; un chemin fixe se lit sans recherche.
- **Handoff joint au dernier commit de tâche** : il serait écrit avant que l'état final existe, ne pourrait citer ni le SHA ni les batteries mesurées dessus, et se mêlerait à un commit qui peut porter un tableau avant / après.
- **« À jour » = un handoff de fin de branche existe**, sans exiger qu'il soit le dernier commit : le handoff pourrait être en retard sur la tête reçue par `main`.
- **Handoff sur une branche de correctif rapide, même sur demande** (prévu par M1097) : conflit possible sur le fichier quand `main` est fusionnée dans la branche de travail, et exception à « un seul domaine de commit ».
- **Branche documentaire hors de la règle** (option (a) de Q-179, déjà écartée par M1102) : non rouverte ; la branche documentaire est traitée comme une branche de travail (point 14).
- **Branche dédiée au handoff quand aucune branche de travail n'est ouverte** : sans raison consignée.
- **Lecture à chaque démarrage de session** (prévue par M1097) : le handoff serait lu même quand il ne sert pas.
- **Contenu en rubriques de compte rendu** (état, fait, reste à faire, points ouverts, escalades ; forme de M1097) : « fait » et « escalades » doublent les commits et la PR.
- **Trame du skill telle quelle** : elle n'a pas de rubrique « En attente du mainteneur ». **Contenu libre** : sans raison consignée.
- **Job de CI pour le verrou** : la CI ne distingue pas une branche de travail d'un correctif rapide (aucune convention de nom) et échouerait à chaque commit de cours de branche.
- **Case de PR seule, sans script** : contraire au principe 7 des workflows (`CLAUDE.md` : « tout contrôle mécanique est un script »).
- **Trame entière dans `CLAUDE.md`** : elle serait chargée à chaque session.
- **Skill de projet** : un mécanisme de plus, et un nom en collision avec `/handoff` du plugin.
- **Deux usages distincts** (`docs/handoff.md` pour « rédige le handoff », répertoire temporaire pour `/handoff`) : risque de confusion.
- **Sortie du brouillon par le mainteneur** : sans raison consignée dans le modèle ; écartée par l'uniformisation, choix confirmé par le mainteneur le 5 décembre 2026, en session.

## Conséquences

- Fichiers, dans un seul commit `claude:` de la session (exception à « un domaine par commit », décidée par le mainteneur et notée dans le message du commit) :
  - `CLAUDE.md` : puce « Handoff dans `docs/handoff.md` » réécrite ; lecture du handoff retirée de la puce « Session cloud » ; verrou rappelé à la règle 10 ;
  - `docs/agents/handoff.md` (nouveau) : trame, écriture, lecture, sortie du brouillon ;
  - `.claude/outils/controle_handoff.sh` (nouveau, copié du modèle) ;
  - `README.md` : fichiers et règles ;
  - `.github/pull_request_template.md` : case « Handoff à jour » ;
  - `CONTEXT.md` : entrée « Handoff » ;
  - `docs/adr/0012-branches-paralleles.md` : annotation du 5 décembre 2026 (portée du handoff) ;
  - `docs/feuille-de-route.md` : décision **M1113** (§ 4.10).
- Aucune fiche d'agent ni aucun job de CI modifié.
- Effet sur les résultats : aucun (organisation du travail seulement ; références inchangées).
- Relevé par `architect`, à la rédaction :
  - la tête citée dans l'en-tête (point 11) est le parent du commit du handoff, un fichier ne pouvant pas contenir le SHA du commit qui le porte ; le SHA du commit du handoff est celui que donne la réponse de la session (point 3) ;
  - `docs/handoff.md` est écrit par la session principale et n'est pas de la documentation de fond : la règle 9 (passage unique de `docwriter`) est inchangée ;
  - une branche de travail dont la PR est sortie du brouillon sans être fusionnée reste, pour le handoff, la branche de travail : le handoff se lit à sa tête (point 10) et s'y réécrit après tout nouveau commit (point 5) ; le point 9 ne vise que le cas où aucune PR de branche de travail n'est ouverte, en brouillon ou non (précision reprise de l'annotation du 5 décembre 2026 de l'ADR 0004 du modèle) ;
  - les mentions de la feuille de route antérieures au 5 décembre 2026 (fiches de branche, plans : « handoff sur ordre du mainteneur ; sortie du brouillon par le mainteneur ») se lisent désormais par les points 4 et 7.
- Ce que l'ADR ne règle pas :
  - **verrou non imposé par la machine** : ni la CI ni le ruleset de `main` ne l'imposent (point 6) ; il repose sur la session, par le script et la case du modèle de PR ;
  - **contrôle de forme seulement** : le script établit que le dernier commit ne touche que `docs/handoff.md` ; il ne dit ni si ce handoff est de fin de branche, ni si son contenu est exact ;
  - **évolutions ultérieures du modèle** : la règle suit l'ADR 0004 du modèle tel qu'il est lu le 5 décembre 2026 ; une évolution du modèle ne s'applique ici que par un nouvel ADR ou une annotation.

Décisions : M1097, M1101, M1102 (remplacées pour le handoff), **M1113**. ADR : 0012 (annoté le 5 décembre 2026). Issues : aucune (#305 pour le recouvrement maîtrisé).

## Annotation du 6 décembre 2026 — le point d'étape n'a plus de branche à lui (point 14 ; M1124)

Décision du mainteneur du 6 décembre 2026, en session, après la fusion de la PR #312 (**M1124**, `docs/feuille-de-route.md`, § 4.10) : « il ne faut pas avoir des branches qui portent exclusivement un point d'étape ; le point d'étape est le premier commit d'une branche de travail, jamais l'unique commit ». `CLAUDE.md` (« Revues périodiques » ; puce « Handoff », qui ne nomme plus la branche documentaire de point d'étape) et la fiche d'`architect` ont été amendés par la session en `b77a1c3` (`claude:`, branche `claude/rentes-a-constituer`). Le texte de la décision ci-dessus reste tel quel ; il se lit avec les précisions suivantes.

- **Point 14** : l'exemple « point d'étape » ne vaut plus. Un point d'étape n'ouvre plus de branche documentaire : il est le premier commit (`docs:`) de la branche de travail suivante, et son handoff est celui de cette branche (points 4 à 7). La règle du point 14 reste pour toute autre branche documentaire que le mainteneur ouvrirait (étape de documents seuls, par exemple) : traitée comme une branche de travail pour le handoff. La PR #312 (`claude/point-etape-75`, commit de fusion `65b15ac`) est la dernière branche de point d'étape.
- **Option écartée « Branche documentaire hors de la règle »** : inchangée et non rouverte ; elle perd son principal cas d'application, la branche de point d'étape n'existant plus.
- **M1102** (handoff exigé sur une branche documentaire de point d'étape), déjà remplacée par M1113 et maintenue sous la forme du point 14, est **sans objet pour le point d'étape** ; M1113 est amendée dans la même mesure.
- **Contexte, deuxième puce** (« un commit du handoff … sur une branche documentaire ») : historique, inchangé.

**Effet sur les résultats** : aucun (organisation du travail ; références inchangées). Autres textes à aligner, relevés par `architect` le 6 décembre 2026 (`grep -rn "branche documentaire" docs/ CONTEXT.md`) : `CONTEXT.md`, « Handoff » (aligné le même jour) ; `docs/agents/handoff.md`, ligne 5 (par la session, domaine `claude:` ou `docs:`) ; l'ADR 0012, annotations des 4 et 5 décembre 2026 (puces « Portée du handoff »), se lisent par la présente annotation, sans annotation propre ; `.github/pull_request_template.md`, ligne 23 (« branche de travail ou documentaire »), reste exacte. Décision **M1124** ; commit `b77a1c3` ; PR #312 et #314.

**Annotation du 2026-12-22** (ADR 0016, revue de version) : le point 7 est complété. L'événement `ready_for_review` ajouté à la CI la relance à la sortie du brouillon ; la session attend ce second passage vert avant de rendre la main, pour toute branche de travail (`docs/agents/handoff.md`, « Sortir du brouillon », étape 5).
