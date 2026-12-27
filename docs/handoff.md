# Handoff — claude/double-effet-ouverture (27 décembre 2026, cours de branche)

> *Rédigé par la session principale (IA).* État mesuré : tête `75c189c`, version `0.35.0`. **Rangs 1, 2 et 3 faits**, commités et poussés. Dernière CI complète verte : `918b9ce` (étape 3a comprise). **La batterie unitaire complète n'a pas encore jugé l'étape 3b** (`9ab1f44`) : CI relancée par le push de ce handoff, à lire dans la PR #444. En local sur 3b : fichiers unitaires touchés sans échec, reproductibilité 276 OK et 1 ATTENDU, concordance 45 OK, 26 couples `identical()` hors empreinte du code. `main` (`8d37ca1`) est fusionnée dans la branche.

## 1. Suite prévue

Branche **B6b**, PR brouillon **#444**. Dans l'ordre :

1. **Lire la CI de la tête** : bilans, et durée du job « Tests (R 4.3.3) ». Attendu : 0 ECHEC. **Au-delà de 160 min, arrêt et question** (plan, P8). Rouge : corriger avant tout nouveau rang.
2. **Rang 4a (#445)**, unité sans dossier : `coder-approfondi`, puis `audit` léger. Critères : plan P1 et spécification, § 10.2.
3. **Alléger les tests du § 10.1** avant le rang 4b (rubrique 2).
4. **Rang 4b (#445)**, le poste : brief au § 1.39 de la feuille de route, à donner tel quel. Visa des totaux de E1 et E2, puis première régénération des références (4c, CI seule).
5. Rangs 5a à 5c (#446), puis fin de branche.

## 2. En cours, et pourquoi

- **Rien n'est en suspens dans l'arbre** ; tout est commité.
- **Allègement des tests** : `base_construite_double_effet.R` est passé de 504 à 1 118 s en local, et le rang 4b ajoute des cas. Piste mesurée par `audit` : réunir les cas dans une seule base, un assuré par cas, et comparer les montants par dossier (45 cas en 10,8 s sous E1) ; garder deux ou trois totaux complets par plan ; sous `n_ouvre_pas`, ne faire varier p qu'une fois.
- **Durée de la CI**, avant les tests de 3b : 94, 113, 147, 114, 123, 127 et 129 min selon les passages ; de 94 à 147, ni le package ni les batteries n'avaient changé. Cause non établie.
- **Spécification** (`0.1.16`) : le § 5.6 (règle du porteur) a été réécrit en règle unique après huit questions successives ; l'énumération (`tests/contre_verification/b6b/enumeration.R`) sert de garde. Elle s'est trompée une fois (48 états, corrigés) : ses deux écritures peuvent partager une même omission. Elle n'inclut ni plusieurs IAD, ni plusieurs décès d'un même assuré.
- **Jugement d'expert porté au mainteneur**, sans décision de sa part : si l'identité du conjoint n'est pas vérifiable d'un sinistre à l'autre, le second décès est lu et signalé.
- **M1469 modifie M1458 et M1461** dans un cas étroit (second décès connu d'une unité seulement comptée, D13 ou D14 `signalement`) : dit au mainteneur, sans objection à ce jour ; se code au rang 4b.

**Conteneur** : `export LC_ALL=C.UTF-8` avant toute commande R, y compris dans les consignes aux agents. Batterie unitaire complète : plus de deux heures, laissée à la CI. Un push annule le run en cours : grouper les commits, et vérifier l'heure de début du run avant de pousser. Sortir une PR du brouillon relance aussi la CI. Les scripts de comparaison des 26 couples étaient dans le dossier temporaire de la session, non versés : deux installations du package, `calculer_couple(entrees_couple(i))` pour chaque couple, puis `identical()` après retrait de `fiche$empreintes$code`.

## 3. En attente du mainteneur

- **Lots des issues créées** (*proposés*, au prochain point d'étape) : #450 (non prudente) et #451 dans un lot nouveau **B4bs** ; #452 dans **Bdr-h**.
- **Visas à venir** : rangs 4b et 5b, totaux de E1 et E2 (attendus finals : 679 193,41 et 706 562,64).
- **Locale des batteries** (réserve d'`audit` sur #433) : `CLAUDE.md`, `README.md` et `BATTERIES` de `circuit-technique.js` donnent la commande sans `LC_ALL=C.UTF-8`. Préfixer la commande, ou fixer la locale dans l'environnement des sessions. Aucune issue créée.
- **Poste du mainteneur** : si R n'y est pas en UTF-8 (`Rscript -e "l10n_info()"`), la batterie unitaire s'y arrêtera ; comportement sous Windows non vérifié.

## 4. Renvois

- **Fiche, plan, brief du rang 4b et journal** : `docs/feuille-de-route.md`, § 1.39 ; décisions **M1463 à M1476** (§ 4.13) ; Q-320 à Q-327 soldées ; prochains numéros **M1477** et **Q-328**.
- **Spécification** : `docs/specifications/b6b-double-effet-ouverture-v1.md`, `0.1.16` : § 5.6 (règle), § 10 (critères par rang), § 12 (limites).
- **Commits** : rang 1 `f7fef07` (#424) ; rang 2 `7287657` (#439, visa M1473) ; rang 3 `ede6beb` et `9ab1f44` (#443, visa M1475), concordance `206b0b1`. Tableaux avant / après dans leurs messages et dans la PR.
- **Point non bloquant** : (24) du § 1.39, affiliation exclue seule sur un contrat non exclu.
- **Reports en B6c** : affiliation finie puis décès sans dossier `deces` (non prudent si p < 1) ; promesse restante sous `n_ouvre_pas`.
- **Fin de branche, `docwriter`** : surface d'impact des rangs 1 à 3 au § 1.39 et dans les messages des commits `moteur:`.
- **Correctif #432** : PR #449, fusion `8d37ca1`.
- **Escalades et relances** : corps de #444 ; Fable 0/3.
- **Handoff précédent** : `f371a87`.

## 5. Skills, agents et workflows suggérés

- **Rangs 4a à 5b** : `coder-approfondi` d'office (circuit 1), `audit` léger, puis `actuary` ; `regulatory` en aval aux rangs 4 et 5. Lancer `audit`, `actuary` et `regulatory` en parallèle sur l'arbre non commité a bien fonctionné.
- **Concordance** : une fonction ou constante nouvelle fait échouer `concordance_doc_moteur.R --strict` ; `docwriter` fait un commit `docs:` minimal aussitôt après le commit `moteur:` (exception de la règle 9).
- **Consignation** : `architect`, routine, une fois par rang.
