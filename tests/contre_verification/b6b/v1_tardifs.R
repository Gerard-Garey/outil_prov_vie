# Compléments `0.1.22` de la spécification de B6b (§ 10.2, rang 5b) : tardifs de E1, voie 1 (v1.R), sans `provie`.
# Lancé depuis la racine du dépôt.
source(file.path(Sys.getenv("B6B_SCRIPTS", "tests/contre_verification/b6b"), "v1.R"))
pr <- function(...) cat(sprintf(...), "\n")
base <- transpose
# Codes propres à ce script : 80, DE8 non instruit. DE11 et DE12 transposés comme si le conjoint vivait encore après S
transpose <- function(k) {
  if (k == 80) {   # DE8 non instruit : majorations de structure_familiale (0,6 conjoint ; 1,2 enfant), famille réelle ailleurs
    z <- base(8)
    z$mj <- c(0.6, 1.2)
    return(z)
  }
  if (!(k %in% c(11, 12))) return(base(k))
  z <- switch(as.character(k), "11" = list(c = "1981-01-05", nai = "2015-05-15"), "12" = list(c = "1984-08-20", nai = "2016-01-10"))
  dec <- as.numeric(tu - D_("2024-09-14"))
  list(g = "CE1", S = as.character(tu), D = as.character(tu), c = as.character(D_(z$c) + dec), sal = 38000, mj = c(1, 1),
       e = list(un(plus_ans(D_(z$nai) + dec, 18) - 1)))
}
poste <- function(lib, ks, d = dc) {
  co <- cout(ks, E1); n <- nombre_tardifs(d)[["deces"]]; w <- omega(d, PI1)
  pr("%-34s n = %d ; N = %.10f ; omega = %.10f ; cout = %.10f ; poste = %.10f", lib, length(ks), n, w, co$valeur, n * w * co$valeur)
}
sans <- function(k) dc[dc$k != k, ]
poste("E1", FENETRE)
poste("DE12, second décès à S + 1", sort(c(FENETRE, 12)))
poste("DE11, second décès à S + 1", sort(c(FENETRE, 11)))
poste("DE4 exclu pour engagement", setdiff(FENETRE, 4))
poste("DE2 seul", 2)
poste("DE4B sur CE8, sans DD4B", sort(c(FENETRE, 4)))
poste("DE4B et DD4B sur CE8", sort(c(FENETRE, 4)), rbind(dc, dc[dc$k == 4, ]))
poste("DD1B sur CE8", FENETRE, rbind(dc, dc[dc$k == 1, ]))
poste("SN1 en iad, n_ouvre_pas", FENETRE, sans(1))
# sexe inconnu : le décès sort de omega seul, non de N
w <- omega(sans(5), PI1); n <- nombre_tardifs(dc)[["deces"]]
pr("AN5 de sexe inconnu : omega = %.10f ; poste = %.10f", w, n * w * cout(FENETRE, E1)$valeur)
poste("DE8 non instruit", c(2, 4, 14, 17, 80))
# Maille nature_contrat : N, omega et coût par segment. CE1 et CE2 : collectif_obligatoire ; CE3 (SN14) : individuel
cat("maille nature_contrat, base inchangée\n")
poste("collectif_obligatoire", c(2, 4, 8, 17), sans(14))
d <- dc[dc$k == 14, ]
pr("individuel : N = %.10f ; omega = %.10f ; coût non demandé", nombre_tardifs(d)[["deces"]], omega(d, PI1))
cat("la même, avec CE8 (copie de CE1, collectif_facultatif) : DD1B, DD4B, DD19B et DE4B\n")
poste("collectif_facultatif", c(4, 4), dc[dc$k %in% c(1, 4, 19), ])
poste("collectif_obligatoire", c(2, 4, 4, 8, 17), sans(14))
