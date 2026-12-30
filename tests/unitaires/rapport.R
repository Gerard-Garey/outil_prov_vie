# Tests unitaires du module `rapport` (R/rapport.R) : représentation du résultat, empreinte du
# résultat et empreinte du code (ADR 0010, point 22, annoté ; ADR 0011, points 3 et 4 ;
# spécification de B2, § 2.8 ; #67).
# Exécuté par tests/test_unitaires.R : le package est installé et chargé, le harnais est
# sourcé, `racine` est défini.

source(file.path(racine, "tests", "references.R"))
ns <- asNamespace("provie")
tb <- b2_tables()
r <- calculer_provisions(b2_base_construite_deces_02(), b2_plan_reference("recommandees", D("2025-12-31"), tb), par_identifiant(tb))

section("rapport : representation_resultat()")
rep <- ns$representation_resultat(r)
verifier_egal("champs hors fiche, dans l'ordre de l'ADR 0010, point 6 (survenances après dossiers, ADR 0013, point 15) ; champ absent NULL (passage) ; triangles restitués (plan de référence : postes, #260)",
              list(names(rep), names(rep$triangles), is.null(rep$passage), "passage" %in% names(rep)),
              list(c("provisions", "dossiers", "survenances", "echeanciers", "triangles", "passage", "indicateurs", "donnees"),
                   c("triangles", "motifs"), TRUE, TRUE))
verifier_egal("un data.frame y est la liste nommée de ses colonnes, sans classe ni noms de lignes",
              rep$provisions, stats::setNames(lapply(names(r$provisions), function(n) r$provisions[[n]]), names(r$provisions)))
verifier("bilan : data.frame imbriqués réduits à leurs colonnes (vue$visibilite_non_determinee), vecteurs sans noms",
         is.null(attributes(rep$donnees$vue$visibilite_non_determinee)$class) && is.list(rep$donnees$vue$visibilite_non_determinee) &&
           identical(names(rep$donnees$segments), names(r$donnees$segments)))
verifier("aller-retour ecrire_liste() / lire_liste() de la représentation : identique",
         identical(ns$lire_liste(ns$ecrire_liste(rep)), rep))
verifier("data.frame sans colonne : liste vide ; NULL : NULL ; vecteur nommé : noms retirés",
         identical(ns$.representer(data.frame()), list()) && is.null(ns$.representer(NULL)) &&
           identical(ns$.representer(c(a = 1, b = 2)), c(1, 2)))
# règle des matrices (ADR 0013, point 29 ; M949 ; spécification de B3b, § D.11) : à d19492a, une
# matrice était parcourue comme un vecteur (attributs dim et dimnames gardés), refusée par
# ecrire_liste() ; valeurs en dur
m <- matrix(c(1L, 2L, NA, 4L), 2L, 2L, dimnames = list(survenance = c("2024", "2025"), developpement = c("0", "1")))
verifier_egal("matrice : liste nommée de ses colonnes, dans leur ordre (noms = colnames), sans noms de lignes ; sans noms de colonnes : liste sans noms ; sans colonne : liste vide",
              list(ns$.representer(m), ns$.representer(matrix(c(TRUE, FALSE), 1L, 2L)), ns$.representer(matrix(numeric(0), 2L, 0L))),
              list(list(`0` = c(1L, 2L), `1` = c(NA, 4L)), list(TRUE, FALSE), list()))
r_m <- r
r_m$triangles <- list(t = list(cumule = m, libelles = c("2024", "2025")))
verifier("aller-retour ecrire_liste() / lire_liste() d'une représentation qui porte une matrice : identique ; nom de la représentation provie-resultat-2",
         identical(ns$lire_liste(ns$ecrire_liste(ns$representation_resultat(r_m))), ns$representation_resultat(r_m)) &&
           identical(ns$REPRESENTATION_CANONIQUE, "provie-resultat-2") && identical(r$fiche$empreintes$representation, "provie-resultat-2"))
verifier("objet qui n'est pas un resultat_provie : erreur de programmation (stop), non un refus classé",
         identical(tryCatch(ns$representation_resultat(list()), refus_provie = function(e) "refus", error = function(e) "stop"), "stop"))

section("rapport : empreintes du résultat et du code")
verifier("empreinte_resultat() = MD5 des octets de ecrire_liste(representation_resultat()) = fiche$empreintes$resultat",
         identical(ns$empreinte_resultat(r), ns$empreinte(ns$ecrire_liste(rep))) &&
           identical(ns$empreinte_resultat(r), r$fiche$empreintes$resultat))
r2 <- r
r2$provisions$montant[1L] <- r2$provisions$montant[1L] + 1e-9
verifier("empreinte du résultat : un montant changé de 1e-9 change l'empreinte ; la fiche n'y entre pas",
         !identical(ns$empreinte_resultat(r2), ns$empreinte_resultat(r)) &&
           identical(ns$empreinte_resultat(within(unclass(r), fiche$graine$valeur <- 2L) |> structure(class = "resultat_provie")),
                     ns$empreinte_resultat(r)))
verifier("empreinte_code() : 32 hexadécimaux, stable d'un appel à l'autre, égale à fiche$empreintes$code",
         grepl("^[0-9a-f]{32}$", ns$empreinte_code()) && identical(ns$empreinte_code(), ns$empreinte_code()) &&
           identical(ns$empreinte_code(), r$fiche$empreintes$code))

# #372 : évaluer on.exit() marque les cellules de l'appel évalué, marques que serialize() écrit (R 4.3.3,
# mesuré) : .sans_source() recopie donc chaque appel, même sans référence de source à retirer, sinon
# l'empreinte du code dépendrait de ce qui a été exécuté. Témoin : les octets bruts, eux, changent.
octets_372 <- function(x) serialize(x, NULL, version = 2L)
expr_372 <- as.call(list(as.name("local"), as.call(list(as.name("on.exit"), NULL))))
bruts_372 <- octets_372(expr_372)
nets_372 <- octets_372(ns$.sans_source(expr_372))
invisible(eval(expr_372))
verifier("#372 : .sans_source() : mêmes octets avant et après l'évaluation de l'expression, dont les octets bruts changent (témoin)",
         !identical(octets_372(expr_372), bruts_372) && identical(octets_372(ns$.sans_source(expr_372)), nets_372))
