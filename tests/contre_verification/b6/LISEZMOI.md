# Contre-vérification de B6, double effet (hors CI)

Scripts d'`actuary-approfondi` (24 décembre 2026, étape 0b), sources des valeurs en dur de `docs/specifications/b6-double-effet-v1.md`, § 8 et § 9. Déposés **en l'état**, aux empreintes du § 12, pour ne pas les perdre : leurs chemins sont ceux de la session d'origine. Mise en forme et chemins au rang 4a (#430), avec l'audit de ce rang.

- `env.R` : environnement ; `base.R` : base construite à la main ;
- `v1.R` : voie 1, R de base sans `provie` ; `v2.R` : voie 2, prototype sur les fonctions du package ;
- `h.R` : cas H1 à H4 ; `lc.R` : `lifecontingencies` 1.6.0.

`lc.R` diffère de l'empreinte du § 12 sur une ligne d'information : il affiche les packages chargés au lieu de chercher un package Java par son nom, que `tests/controles/absence_java.R` interdit d'écrire. Calculs inchangés.
