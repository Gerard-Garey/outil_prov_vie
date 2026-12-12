# Handoff — claude/incapacite-en-cours (12 décembre 2026, cours de branche, fin de branche engagée)

> *Rédigé par la session principale (IA).* État mesuré à la tête `88b27fc`, dernier commit avant ce handoff.
>
> **CI.** Aucun run R complet n'a abouti depuis les corrections de la revue finale. Les jobs « Tests » et « Invariance du bilan » de `9f283d7` et de `b284384` ont été annulés par les pushes suivants ; les jobs « Contrôles du dépôt » et « Documents LaTeX » sont verts sur ces deux commits. Le dernier run R vert date d'avant les corrections : `18f5568`, avec Tests 4 656 OK, 0 ECHEC, 5 ATTENDU.
>
> Le run de régénération 49015711419, sur `78f1214`, est vert : batterie unitaire 4 656 OK, 0 ECHEC, 5 ATTENDU.
>
> **La CI qui fait foi est celle du commit de ce handoff.** Attendu :
> - batterie unitaire : 0 ECHEC, et 4 656 OK plus les tests ajoutés par `b2d878f`, `1e46e43` et `9f283d7` dans `base_construite_arret.R` (décompte exact non mesuré sur la CI ; localement 81 ou 82 OK selon le lanceur) ;
> - reproductibilité : 210 OK, 1 ATTENDU ;
> - concordance : 45 OK.
>
> **Batteries mesurées par les agents sur le code final `9f283d7`**, fichier par fichier, dans des bibliothèques du scratchpad (la batterie complète dépasse le conteneur) :
> - `base_construite_arret` : 82 OK (coder, audit) ;
> - `engagement` : 271 OK, 1 ATTENDU ;
> - `calculer_provisions` : 344 OK, 1 ATTENDU ;
> - `donnees` : 1000 OK, 2 ATTENDU (coder) ;
> - `test_reproductibilite.R` : 210 OK, 0 ECHEC, 1 ATTENDU (audit, actuary-approfondi) ;
> - concordance `--strict` : 45 OK ;
> - dix-huit couples `identical()` hors empreinte du code (coder, actuary-approfondi).

## 1. Suite prévue

Il reste les étapes P4 de la fiche (`docs/feuille-de-route.md`, § 1.33), dans cet ordre :

1. **Lire la CI du commit de ce handoff.** Un écart aux attendus ci-dessus est un point de décision.
2. **Valider le diff documentaire, une fois** (règle 9).
   - Faire valider le diff des commits `573e152`, `578d371`, `1c44f0e`, `2b51d79` et `88b27fc` par `actuary-approfondi`.
   - Faire relire par `regulatory` la formulation de I-1, I-2, I-3, O-1 et de la réserve R343-7 / L310-1 dans la section `sec:engagement-ij`. Lui soumettre aussi la citation de la loi 89-1009, art. 7, que `docwriter` a donnée comme interprétation, `\datedroit` et les apostrophes.
   - Toute correction passe par un commit `docs:`, revu sur son diff.
3. **Relèvement de version `0.30.0`** : commit `repo:` (`DESCRIPTION`), par la session.
4. **Contrôle des mots-clés de fermeture** (P4, point 5). Avec `git log --format=%B main..HEAD | grep -i -E '\b(close[sd]?|fix(e[sd])?|resolve[sd]?)\b:?\s+#[0-9]+'`, rien d'autre ne doit sortir que #348, #350, #351, #345 et #352.
5. **Handoff de fin de branche** en dernier commit, puis `bash .claude/outils/controle_handoff.sh origin/claude/incapacite-en-cours` au statut 0. Cocher les cases de la PR #353, attendre la CI verte, et sortir du brouillon.

## 2. En cours, et pourquoi

Rien n'est en cours dans l'arbre : il est propre à `88b27fc`. Ce qui suit n'est écrit nulle part ailleurs.

- **Revue finale faite sur `18f5568`, corrections revues sur leur diff** (règle 10).
  - L'audit en effort `high` a conclu « non conforme » (constat M1).
  - Les corrections sont dans `b2d878f`, `1e46e43` et `9f283d7`. Chacune a eu son audit léger, conforme avec réserves.
  - `actuary-approfondi` a validé la branche au fond, avec réserves. Ces réserves sont portées par #367 et par le § 11 de la spécification `1.1.1`.
  - Il n'y a pas eu de seconde revue complète sur la tête : le diff des corrections a été audité, conformément à la règle 10.
- **Deux reprises de `coder-approfondi` en revue finale**, au-delà de la règle « au plus une reprise » d'un rang (P3 bis, point 7).
  - Seconde reprise : la survenance postérieure à l'arrêté, que l'avis d'`actuary` place dans B5a.
  - Elle est notée dans la PR. Le mainteneur ne l'a pas commentée.
- **Références.**
  - `ada0a4e` est l'enfant direct de `78f1214`, le commit calculé par le run 49015711419.
  - Les corrections postérieures ne changent aucun des dix-huit couples. La reproductibilité à 210 OK sur `9f283d7` le mesure.
- **Durée des jobs.** La batterie unitaire dure de 66 à 88 minutes sur la CI. Chaque push annule les jobs R en cours : pousser groupé.
- **Retenu par `docwriter`, sans issue ni correction.**
  - Le commentaire de `survie_effet()` (`R/engagement.R:206`) dit encore « grille annuelle ». La documentation est corrigée.
  - « Une base construite ne change jamais en place » : `construite-arret-01` a été complétée en place avant sa première référence. Préciser la règle (« une fois référencée ») est une question pour `actuary` ou `architect`.
- **Texte perdu.**
  - I-1 à I-3 et O-1 (`regulatory`, rang 4b) ont été reconstitués le 12/12 (M1234).
  - Q3, Q4 et Q5 du rang 4b ont été rédigés d'après le code (« lecture du code », spécification `1.1.1`, § 5.2 et § 6).

## 3. En attente du mainteneur

- **D08 sous H n'est pas prudent par construction** (avis d'`actuary-approfondi`, C.1). L'effet est −1 100,40 sur I3 et +2 100 sur une variante en S2. `actuary-approfondi` recommande de garder H tel que visé, de le documenter comme non signé (c'est fait au § 6 de la spécification `1.1.1`) et de restituer la sensibilité H / S. Ce point est pour information, aucune décision n'est demandée.
- **R343-7 et L310-1 restent non relus** : Légifrance répondait 403, et `regulatory` n'a pas pu contourner le refus. La réserve sur le rattachement reste écrite (M1234). Pour la lever, il faut une copie LEGI fournie par le mainteneur, ou une relance quand le site répond.
- **Issues proposées par `docwriter`, non créées** : alignement du commentaire de `survie_effet()` ; règle « base construite ».

## 4. Renvois

- **PR #353** : corps mis à jour (commits, résultats, journal du rang 4c et de la revue finale).
- **Fiche** : `docs/feuille-de-route.md`, § 1.33.
  - Décisions **M1230 à M1235** (`b284384`). Prochain numéro : **M1236**.
  - `78f1214` est **validé par le mainteneur le 12/12/2026, en session**. Ce n'est pas encore consigné : à noter avec M1236 par `architect`.
  - Compteur Fable : 0/3.
- **Commits de cette session** :
  - `78f1214` : délai du workflow de régénération ;
  - `ada0a4e`, `c75c392` : rang 4c ;
  - `b2d878f`, `1e46e43`, `9f283d7` : corrections de la revue finale ;
  - `b284384` : consignation et annotations d'`architect` ;
  - `4953a7d` : spécification de B5 `1.1.1` ;
  - `573e152`, `578d371`, `1c44f0e`, `2b51d79`, `88b27fc` : passage de `docwriter`, un commit par issue.
- **Issues créées** :
  - #357 à #363 ;
  - #364 : E-3 ;
  - #365 : `rentes_a_date()` ;
  - #366 : survenance postérieure, autres postes ;
  - #367 : chaîne de D08 (m-4, ex-æquo, motif).
  
  Commentaires de mesure sur #365 et #366.

## 5. Skills, agents et workflows suggérés

- `actuary-approfondi` pour la validation du diff documentaire, et `regulatory` pour les textes. Brief resserré : citer les cinq SHA `docs:`, les sources et le format du rendu. `regulatory` a une limite de 50 à 60 tours.
- `architect`, en routine, pour consigner la validation de `78f1214` (M1236) et cocher la fin de branche dans la fiche.
- Pas de workflow. Pas de `coder`, sauf si la validation documentaire relève un écart dans le code.
