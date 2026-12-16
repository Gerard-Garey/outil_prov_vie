# Handoff — claude/invalidite-attente (16 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `a0ff578` (dernier commit avant ce handoff). Batteries : non lancées en local par la session (aucun code changé depuis `7aec6e5` : commits `docs:` seulement) ; concordance `--strict` mesurée en local sur `5e4d126` : 45 OK, 0 ECHEC. CI : run 49774783296 sur `346ce1a` **vert** (même code que la tête) ; run 49791654488 sur `a0ff578` en cours à la rédaction. **La CI qui fait foi est celle du commit de ce handoff.**

## 1. Suite prévue

Branche de travail : `claude/invalidite-attente` (ligne B5e), PR brouillon **#389** ; fiche `docs/feuille-de-route.md`, § 1.35 ; plan 0a **décidé** (M1282 à M1286).

1. **Consigner** par `architect` (fiche de base) les décisions du mainteneur du 16/12/2026 restées sans numéro (rubrique 3), à partir de **M1287**.
2. **0b** : spécification `docs/specifications/b5e-invalidite-attente-v1.md` par `actuary-approfondi`. Elle avait été lancée puis **arrêtée sur ordre du mainteneur** avant tout rendu (rien d'écrit, `git status` propre) : la relancer **seulement sur son ordre**. Le brief à reprendre couvrait : #355 (contrainte 8, options sans trancher), #347, #390, #391 (4a à 4c : poste `incapacite`, `passage_pondere`, confirmation de M1210 sur la consolidation, sort de la masse l(x, 36), base `construite-attente-01`, tableau avant / après prévisionnel de I1 à I3), questions QB5e pour 0d.
3. **0c** : relever les décomptes de la CI du handoff (attendus : unitaires 4797 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 226 OK, 1 ATTENDU ; concordance 45 OK), et les écrire dans la case 0c du § 1.35.
4. Avant **0d** : lecture de **P6 p. 672** (JO n° 0302 du 30/12/2015, texte 139 ; arrêté du 28/12/2015, NOR EINT1531578A ; lettre d'origine de 143-12) ; le mainteneur fournit la pièce.

## 2. En cours, et pourquoi

- **Lecture 0r** : faite et versée (`346ce1a`, complément `a0ff578`). Résultat clé : 600-3 et 600-4 sont **complétés** (art. 62 à 64 du règlement 2016-12), pas réécrits ; le texte en vigueur entre dans les formats `anc_600_3` et `anc_600_4`, **sauf la contrainte 8** (11 hausses de #355, propriétés du texte en vigueur) ; critère d'arrêt P3 bis, point 2, non déclenché. Réserves : P4 (2020-11, 6e alinéa de 143-12) et P6 non lus au fac-similé ; P5 (2023-04) reçu en texte extrait défectueux seulement.
- **Pièces du JO** fournies par le mainteneur (P1 `bb7258df…b308`, P2 `352d0142…1576`, P3 `8882b09e…302b`) : copiées dans le répertoire temporaire de la session, **perdues avec le conteneur** ; à refournir si une relecture est nécessaire.
- **Contrôle d'archivage du § 3** de la feuille de route non refait au point d'étape (`architect` à sa limite de tours ; noté dans l'en-tête, *non vérifié*).
- **Mesure de `regulatory-approfondi`** sur les formats : faite sur des lois fictives, par un script hors dépôt (perdu avec le conteneur) ; sorties citées dans la section Complément du rapport 0r.
- **#378** : corrections faites (`5e4d126`) ; reste à la **fermer par un commentaire de la session qui cite `5e4d126`, à la fusion** (M1276). Le rapport `docs/recherche/2026-12-10-lectures-regulatory-b5-0r.md` (l. 17 à 21, 41 à 43) porte encore une lecture dépassée de 600-2, hors liste de #378 (signalé par `regulatory`, non corrigé).

## 3. En attente du mainteneur

- Décisions du 16/12/2026 **non encore consignées** : (a) publication du commentaire de lecture sur #355 (fait : issuecomment-7770154444) ; (b) **P6 p. 672 lue avant 0d**, 0b pouvant confirmer M1210 sur la consolidation avec ce statut déclaré ; (c) lancement de 0b, **puis arrêt** de 0b et demande du handoff.
- Ordre de relancer 0b.
- Pièce P6 (au moins la p. 672).
- Visa 0d à venir, dont la contrainte 8 (#355) et la confirmation de M1210.

## 4. Renvois

- **PR #389** : journal, escalades (limites de tours d'`architect` au point d'étape et de `regulatory-approfondi` en 0r, une relance chacun).
- **Commits** : point d'étape `9008dab` ; #378 `5e4d126` ; consignation Q-240 à Q-243 `f55625a` ; E3.4 `a6b3495` ; plan 0a `18c324b`, `8ef03c8`, `2406e51` ; 0r `346ce1a`, `a0ff578`.
- **Décisions** : M1276 à M1286 (`docs/feuille-de-route.md`, § 4.11) ; prochain numéro **M1287** ; dernière question Q-248, prochaine **Q-249**.
- **Issues** : créées #390, #391, #392 (M1278) ; #360 fermée (issuecomment-7765614907, M1280) ; commentaires sur #391 (issuecomment-7766110442, M1284) et #355 (issuecomment-7770154444).
- **Lecture 0r** : `docs/recherche/2026-12-16-lectures-regulatory-b5e-0r.md`.
- **Handoff précédent** : `ec5bf77` (fin de B5b).

## 5. Skills, agents et workflows suggérés

- `architect` (fiche de base) : consignation de la rubrique 3 et case 0c.
- `actuary-approfondi` : 0b, sur ordre du mainteneur (circuit 1 ; #355 en circuit 2 après la lecture 0r).
- `regulatory` : lecture de P6 p. 672 quand la pièce est fournie.
- Aucun workflow.
