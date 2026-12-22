# VOIE 1, loi de maintien épuisée avant la fin (spécification de B5c, § 5.4, f)) : v1_markov.R inchangé, lois seules modifiées.
# L'effectif publié nul est remplacé par une queue de 1e-200, décroissante pour 600-3 (division 0/0 évitée) : ce qui
# survit à l'épuisement pèse au plus 1e-200 dans la valeur, sans effet sur les 15 chiffres. Passage nul après l'épuisement.
source("v1_markov.R")
cas0 <- cas; LI0 <- LI; LP0 <- LP; LV0 <- LV
queue <- function(m) 1e-200 * (38 - m)
unite <- function(titre, id, vm = NULL, im = NULL, naissance = NULL) {
  cas <<- cas0[cas0$id == id, ]; LI <<- LI0; LP <<- LP0; LV <<- LV0
  if (!is.null(naissance)) cas$n <<- naissance
  a <- age(jour(cas$n), jour(cas$E))
  if (!is.null(vm)) LV$effectif[which(LV$age_min == a & LV$anciennete >= vm)] <<- 1e-200
  if (!is.null(im)) {
    LI[LI$age == a, paste0("m", im:36)] <<- queue(im:36)
    if (im <= 35) LP[LP$age == a, paste0("m", im:35)] <<- 0
  }
  cat(sprintf("%-50s %.10f\n", titre, calc()$valeur))
}
unite("SK2, 600-2 épuisée à 5 ans", "K2", vm = 5)
unite("SK1, 600-3 épuisée à 21 mois", "K1", im = 21)
unite("SK1, 600-3 épuisée à 8 mois (mois en cours)", "K1", im = 8)
unite("SK1, 600-3 épuisée à 36 mois (terme)", "K1", im = 36)
unite("SK1 né le 1967-05-14, 600-3 épuisée à 36 mois", "K1", im = 36, naissance = "1967-05-14")
