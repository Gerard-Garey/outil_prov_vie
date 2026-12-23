# Handoff

Le handoff est la passation d'une session à la suivante : le fichier unique `docs/handoff.md` de la branche de travail. Il est réécrit en entier à chaque passation, les précédents se lisant dans l'historique git (`git log -p -- docs/handoff.md`) ; il n'est jamais supprimé et arrive dans `main` à la fusion. La règle est dans `CLAUDE.md`, « Git et GitHub » ; la décision, dans l'ADR 0015 (alignée sur l'ADR 0004 du dépôt modèle `Gerard-Garey/Modele_vibe_code`). Ce document donne les étapes et la trame.

Une **branche documentaire** suit les mêmes règles qu'une branche de travail (ADR 0015, point 14). Un point d'étape n'a pas de branche à lui : il est le premier commit de la branche de travail suivante (M1124 ; ADR 0015, annotation du 6 décembre 2026). Les handoffs antérieurs au 4 décembre 2026 sont en commentaires de PR et se citent par leur numéro de commentaire.

## Quand

| Situation | Conduite |
|---|---|
| Le mainteneur dit « rédige le handoff », sur la branche de travail | « Écrire », une fois terminées les tâches qu'il a autorisées |
| La branche de travail est terminée | « Sortir du brouillon », dont le handoff d'office est l'étape 2 |
| La PR de la branche de travail est sortie du brouillon, pas encore fusionnée | La branche reste la branche de travail pour le handoff : il se lit à sa tête et s'y réécrit après tout nouveau commit |
| Le mainteneur dit « lis le handoff » | « Lire ». Le handoff se lit sur demande, pas à chaque démarrage de session |
| Correctif rapide | Pas de handoff : le corps de la PR du correctif en tient lieu. Si le mainteneur en demande un, lui demander où le déposer |
| Aucune branche de travail ouverte | Lecture : le handoff de `main` fait foi. Écriture : demander au mainteneur où le déposer, sans rien écrire |
| Branches parallèles (ADR 0012) | Chaque branche a son handoff ; la branche qui fusionne `main` reprend le fichier de l'autre dans son propre handoff (`docs/handoff.md` est un recouvrement maîtrisé) |

La commande `/handoff` du plugin `mattpocock-skills` écrit dans le répertoire temporaire. Dans ce dépôt, elle vaut « rédige le handoff » : la destination est `docs/handoff.md`, et le contenu suit la trame ci-dessous, qui reprend les principes de ce skill.

## Écrire

1. **Terminer les tâches autorisées.** Si l'une bute sur un point de décision (visa, question de fond, batterie en échec que la session ne sait pas corriger), s'arrêter là : le handoff dira ce qui reste et pourquoi.
2. **Commiter et pousser ce qui peut l'être.** Le handoff décrit des commits faits ; un travail qui ne peut pas être commité (en attente de visa) est décrit en rubrique 2, avec ce qu'il faut pour le refaire : en session cloud, il disparaît avec le conteneur.
3. **Mesurer l'état** : la tête (`git rev-parse --short HEAD`, le dernier commit avant celui du handoff), les batteries de `CLAUDE.md`, « Commandes », sur cette tête (ou la raison pour laquelle elles ne sont pas lancées), et la CI de cette tête.
4. **Réécrire `docs/handoff.md` en entier**, selon la trame et les règles de rédaction.
5. **Commiter ce fichier seul**, domaine `docs:`, sans issue, ni tableau avant / après, ni visa, et pousser. C'est le dernier commit de la session.
6. **Donner dans la réponse** le chemin du fichier et le SHA de son commit.

## Sortir du brouillon

En fin de branche de travail, dans cet ordre :

1. revue finale complète et ses corrections (règle 10) ;
2. handoff de fin de branche (« Écrire ») ;
3. `git fetch origin <branche>`, puis `bash .claude/outils/controle_handoff.sh origin/<branche>` au statut 0 : le dernier commit poussé, tête de la PR, ne modifie que `docs/handoff.md`. Cocher la case « Handoff à jour » de la PR et y citer la sortie du script ;
4. CI verte sur ce commit ;
5. sortie du brouillon par la session, ce qui relance la CI : une fois ce second passage vert, elle rend la main au mainteneur pour la fusion.

Tout commit postérieur au handoff le périme, avant la sortie du brouillon comme après : une correction est d'abord revue sur son diff (règle 10), puis les étapes 2 à 4 sont reprises ; une fusion de `main` après un correctif rapide reprend directement aux étapes 2 à 4. La session ne rend la main au mainteneur qu'une fois le handoff redevenu le dernier commit.

## Lire

1. Se placer sur la branche de travail (`CLAUDE.md`, « Session cloud »), ou sur la branche de la PR sortie du brouillon et pas encore fusionnée ; sans l'une ni l'autre, sur `main`.
2. Lire `docs/handoff.md`. S'il n'existe pas, aucun handoff n'a encore été écrit : le dire au mainteneur.
3. Lister les commits qui l'ont suivi et les signaler au mainteneur, le handoff ne les décrivant pas :

   ```bash
   h="$(git log -1 --format=%H -- :/docs/handoff.md)"
   [ -n "$h" ] && git log --oneline "$h..HEAD"
   ```

   Si `h` est vide, aucun commit de la branche ne porte de handoff : le dire au mainteneur. Dans un clone superficiel (`git rev-parse --is-shallow-repository` répond `true`), la liste serait tronquée : compléter d'abord l'historique (`git fetch --unshallow`).

4. Vérifier avant de s'y fier toute affirmation marquée « supposé », et remesurer tout chiffre ou état repris dans un compte rendu (`CLAUDE.md`, « Rigueur »).

## Trame

```markdown
# Handoff — <branche> (<date>, cours de branche | fin de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `<SHA>` ; batteries <résultat, ou « non lancées » avec la raison> ; CI <état>.

## 1. Suite prévue

Objet de la prochaine session et première action.

## 2. En cours, et pourquoi

Ce qui est engagé et non terminé ; les raisons et les pistes écartées qui ne sont écrites nulle part ailleurs.

## 3. En attente du mainteneur

Décisions, visas, issues proposées non créées.

## 4. Renvois

PR, issues, ADR, commits, feuille de route, décisions M : chemin, numéro ou SHA.

## 5. Skills, agents et workflows suggérés

Ce que la prochaine session devrait appeler, et pour quoi.
```

Une rubrique sans objet garde son titre et porte « Rien ».

## Règles de rédaction

- **Renvoyer plutôt que recopier** : ce qui est déjà écrit dans la PR (escalades, relances et arrêts compris), un ADR, une issue, un message de commit ou la feuille de route se cite par chemin, numéro ou SHA. Le handoff porte ce qui n'existe nulle part ailleurs.
- **Mesuré ou supposé** : une affirmation sur l'état du dépôt s'adosse à une mesure (commande et sortie, SHA) ; ce qui n'a pas été vérifié est marqué « supposé ». La session suivante part de ce texte : une supposition écrite comme un fait devient sa prémisse.
- **Orienté vers la suite** : si le mainteneur a dit à quoi servira la prochaine session, le handoff garde ce qui sert cet objet.
- **Lisible à froid** : quelqu'un qui n'a pas suivi la session sait quoi faire ensuite. Court : une fraction de la conversation.
- **Aucun secret ni donnée personnelle** : le dépôt est public.
