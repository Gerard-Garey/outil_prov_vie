# Handoff — claude/invalidite-attente (17 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `95bd997` (dernier commit avant ce handoff ; rang 4a, #391). Batteries sur l'état final du rang 4a, sous `LC_ALL=C.UTF-8` (*mesurées par `coder-approfondi`*, non relancées par la session) : unitaires 4886 OK, 0 ECHEC, 5 ATTENDU ; reproductibilité 226 OK, 1 ATTENDU, vingt couples identiques ; concordance `--strict` 45 OK. CI : non relevée sur `95bd997` ; dernière CI verte mesurée : `1bcfd63` (4844 OK, 0 ECHEC, 5 ATTENDU ; 226 OK ; 45 OK). **La CI qui fait foi est celle du commit de ce handoff** ; attendu : unitaires **4873** OK (4886 − 13, voir § 2).

## 1. Suite prévue

Branche de travail `claude/invalidite-attente` (B5e), PR brouillon **#389**, fiche `docs/feuille-de-route.md` § 1.35. Rangs 1 (#355, `4ff7b17`), 2 (#347, `feab4a2`), 3 (#390, `b447111` + `480efd5`) et **4a** (#391, `a219302` + `95bd997`) faits. Prochain numéro **M1312**, prochaine question **Q-258**.

1. **Vérifier la CI** du commit de ce handoff (attendu ci-dessus) ; un écart est un point de décision.
2. **Reliquat du rang 4a** (audit de la reprise, conforme avec réserves ; plafond de reprise atteint, d'où le report) :
   - **N1 (mineur)** : le test Q-A de `tests/unitaires/base_construite_arret.R` ne fixe pas la borne exacte `fin = A + 1` (mutant `fin <= an` survivant). Cas à ajouter : SI11 entré le 2022-12-31, né le 1964-01-01 → `calcule`, 0.
   - **Q-B (pour `actuary`)** : dans `.engagement_passage()` (`R/engagement.R`, vers l. 5159-5169), `.contrat_individuel_termine()` est appelée avant la sortie à 0 d'une unité sans terme dû (`fin <= an + 1`) ; une unité de contrat individuel terminé pourrait ainsi passer en refus R1 ou en `jugement_expert` alors qu'elle vaut 0 (effet établi sur la fonction seule, pas de bout en bout). Options : tester `fin <= an + 1` avant la lecture de l'hypothèse, ou passer `NA` comme le poste des indemnités (`:4631`).
   - Traiter N1 et Q-B en correction technique (`coder` puis `audit` léger), puis commit.
3. **Rang 4b** (#391) : ligne de `postes.csv` (`incapacite,invalidite_en_attente,…,passage_pondere,`) et `lectures.csv` (§ 5.3 de la spécification) ; base `construite-attente-01` et couple **I6** (§ 5.16, 5.16 bis : valeurs en dur) ; plans de I1 à I3 étendus (§ 5.12) ; **échéanciers en liste courte** (M1308) : listes proposées par `actuary`, à fixer — I3 : DI5, DI7, DI9, DI10, DI11, DI17B (≈ 1,14 Mo, ×8,1) ; I6 : DIA1, DIA3, DIA4, DIA5, DIA6, DIA7 (≈ 3,8 Mo). **Tableau avant / après et visa du mainteneur** : provisions totales `incapacite` de I1 à I3 changées, total nouveau de I6, verdicts `ANC_143_12` nouveaux, et échéanciers retirés de I3 pour le poste des indemnités existant (520 lignes sur 662 sous L1).
4. **Rang 4c** : références de I1, I2, I3 et I6 produites par la CI seule, après visa.
5. **Fin de branche** : annotations (spécification 0.1.5 : § 3.2, § 4.4, § 5.6, § 5.9 point 3, § 6 ; ADR 0014 pour M1305 ; ADR 0009 pour M1304 ; ADR 0010 pour les codes d'indicateur), passage de `docwriter` (#371, surfaces d'impact dans les messages de `feab4a2`, `b447111`, `a219302`), validation d'`actuary` (et `regulatory` pour 143-12 et #395), revue finale complète (règle 10) avec `/code-review`, handoff de fin de branche.

## 2. En cours, et pourquoi

- **Écart de 13 tests unitaires entre le conteneur et la CI** : constant (1571a1c : 4830 local / 4817 CI ; 1bcfd63 : 4857 / 4844). Antérieur à la branche, non localisé ; les décomptes par fichier touché concordent. La CI fait foi.
- **Mesures de volume du rang 4a** (*mesurées par `coder-approfondi`*, scripts hors dépôt, perdus avec le conteneur) : I3 avec le poste et `tous` : 21 933 038 octets contre 141 726 (×154,8), 129 592 lignes d'échéancier du poste ; durée de I3 1,9-2,3 s → 32,7 s ; I6 23,6 s, dont 57 % dans `facteur_revalorisation()` appelée jour par jour par le noyau sous `prorata_presence` (noyau inchangé, § 5.13). La base `construite-attente-01` n'existe pas encore dans `tests/` : `coder-approfondi` l'a construite hors dépôt d'après le § 5.16 bis, avec deux choix sans effet sur le poste (dates de saisie = date d'effet + 6, contre D02b ; exclusions D02c déclarées `conserver`, A8 ayant 9 ans au début de son affiliation) : à reprendre au rang 4b.
- **Lectures d'`actuary`** (non des décisions ; consignées au § 1.35) : rang 2 — test géométrique des axes au § 3.2 ; rang 3 — ordre des lignes sous un poste (hausse, contrôle, indicateurs), Q2 et Q4 ; rang 4a — Q3 plancher par catégorie, Q5 D08 sur toutes les unités, Q6 borne avant les arrêts, Q7 `mois=36`, Q8, Q-A unité sans terme dû à 0 (§ 5.9 point 1, à annoter : « avec un terme dû ; sinon point 1 »).
- **Pièce P6** (JO du 30/12/2015, texte 139, extrait de 145 p., SHA-256 `2704638e…9a27`) : fournie par le mainteneur via un lien Google Drive public ; `drive.google.com` et `drive.usercontent.google.com` ont été ajoutés à l'environnement « Assurances » sur son accord. Le mainteneur peut retirer le partage public.

## 3. En attente du mainteneur

- **Visa du rang 4b** (tableau avant / après, § 5.18 ; listes d'échéanciers de M1308).
- **Issue proposée, non créée** (constat de l'audit du rang 4a, antérieur à la branche, commun aux postes `vap_indemnites_journalieres` et `passage_pondere`) : `parametres.valeur` en caractères provoque une erreur non classée « values must be type 'double' » (reproduite sur la tête d'avant le rang 4a). À rapprocher de #396. Titre proposé : « donnees : `parametres.valeur` d'un type incompatible provoque une erreur non classée dans l'engagement ».

## 4. Renvois

- **PR #389** : journal, escalades et reprises.
- **Commits de cette session** : `f6f9c30` (P6 versée, M1302 à M1304, spécification 0.1.4) ; `feab4a2` (rang 2) ; `b221fa8` (M1305 à M1307) ; `b447111`, `480efd5` (rang 3) ; `1bcfd63` (M1308 à M1311) ; `a219302`, `95bd997` (rang 4a).
- **Décisions** : M1302 à M1311 au § 4.12 de `docs/feuille-de-route.md`.
- **Issues créées** : #395 (citations de 143-12 selon le JO, hors périmètre) ; #396 (table falsifiée admise par `resoudre_tables()`, hors périmètre).
- **Rapport de recherche** : `docs/recherche/2026-12-16-lectures-regulatory-b5e-0r.md`, complément du 17/12/2026 (P6).
- **Handoff précédent** : `1571a1c`.

## 5. Skills, agents et workflows suggérés

- `coder` puis `audit` (fiches de base) : N1 ; `actuary` : Q-B, puis la correction.
- `coder-approfondi` (d'office, circuit 1) : rang 4b ; `actuary` pour fixer les listes d'échéanciers et le tableau avant / après ; `audit` léger.
- `architect` (fiche de base) : consignations et annotations d'ADR de fin de branche.
- Workflow `circuit-technique` possible pour N1/Q-B, sur commande du mainteneur seulement.
