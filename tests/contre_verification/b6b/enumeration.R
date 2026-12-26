# Énumération des états d'un contrat après une IAD (spécification de B6b, § 5.6) : règle écrite en 0.1.8 (`lettre`), règle générale
# proposée (`generale`, Q-324 et Q-325), décisions M1448 à M1468 (`decisions`) et contrôles de sens. R de base, sans donnée ni montant.
# Un état : reconnaissance ; effet ; décès postérieur couvert ou non ; par événement, dossier double effet, ce que la famille dit du
# conjoint, situation d'un événement sans dossier ; D13 et D14 au plan.
#   dossier   : aucun ; ouvert ; nul (ouvert, sans droit ou hors garantie) ; du (capital dû) ; clos (sans capital) ; verse
#   famille   : inconnu ; avant (conjoint mort avant l'assuré, après l'IAD) ; jour (le même jour) ; apres
#   situation : pendante ; d13 ; d14 (instruit, dossier non ouvert) ; sans_droit (instruit, hors population)
dos <- c("aucun", "ouvert", "nul", "du", "clos", "verse"); sit <- c("pendante", "d13", "d14", "sans_droit")
evenement <- function(fam) { x <- expand.grid(d = dos, f = fam, s = sit, stringsAsFactors = FALSE); x[x$d == "aucun" | x$s == "pendante", ] } # la situation ne sert que sans dossier
i <- evenement(c("inconnu", "avant", "apres")); i <- i[!(i$d == "nul" & i$f != "inconnu"), ]
d <- evenement(c("inconnu", "avant", "jour", "apres")); d <- d[!(d$d == "du" & d$f == "avant") & !(d$d == "nul" & d$f == "apres"), ]  # `du` et `avant` : arrêt (B6, § 3.5)
paires <- rbind(cbind(expand.grid(ki = seq_len(nrow(i)), kd = seq_len(nrow(d))), x = TRUE), data.frame(ki = seq_len(nrow(i)), kd = NA, x = FALSE))
g <- merge(paires, expand.grid(rec = c("reconnue", "en_cours", "sans_dossier", "non_reconnue"), effet = c("ouvre", "n_ouvre_pas"), p13 = c("regle", "signalement"),
                               p14 = c("regle", "signalement"), stringsAsFactors = FALSE))
g <- cbind(g, setNames(i[g$ki, ], c("di", "fi", "si")), setNames(d[g$kd, ], c("dd", "fd", "sd"))); rownames(g) <- NULL
g$dd[!g$x] <- "aucun"; g$fd[!g$x] <- "inconnu"; g$sd[!g$x] <- "sans_droit"

# Élément de chaque événement : O ouvert ; Z ouvert à 0 ; D capital dû ; C ; V ; U unité ; UD unité à second décès connu ; UZ unité à 0 ;
# N aucune unité. `compte` : unité que le plan compte sans la valoriser (§ 1.3).
compte <- function(s, p13, p14) (s == "d13" & p13 == "signalement") | (s == "d14" & p14 == "signalement")
ei <- with(g, ifelse(di == "verse", "V", ifelse(di == "clos", "C", ifelse(di == "du" | (di == "ouvert" & fi != "inconnu"), "D", ifelse(di == "nul", "Z", ifelse(di == "ouvert", "O",
      ifelse(rec == "non_reconnue" | si == "sans_droit", "N", ifelse(fi != "inconnu", "UD", "U"))))))))
ed <- with(g, ifelse(dd == "verse", "V", ifelse(dd == "clos", "C", ifelse(dd == "du" | (dd == "ouvert" & fd == "apres"), "D", ifelse(dd == "nul" | (dd == "ouvert" & fd %in% c("avant", "jour")), "Z",
      ifelse(dd == "ouvert", "O", ifelse(sd == "sans_droit" | (sd == "d14" & fd == "avant"), "N", ifelse(fd == "apres", "UD", ifelse(fd == "jour", "UZ", "U")))))))))
ci <- compte(g$si, g$p13, g$p14) & ei %in% c("U", "UD"); cd <- compte(g$sd, g$p13, g$p14) & ed %in% c("U", "UD", "UZ")
nc <- function(e) e %in% c("O", "Z", "D")
r1 <- with(g, ifelse(x | rec %in% c("reconnue", "non_reconnue"), "1", "p"))
# résultat : porteur (I ou M pour le décès), forme (O, D : capital entier, U), poids ; "0" ; "compte"
res <- function(ev, e, c0, r) ifelse(e %in% c("Z", "UZ", "N", "C", "V"), "0", ifelse(c0, "compte", paste(ev, ifelse(e == "UD", "D", e), r)))
RI <- res("I", ei, ci, r1); RD <- res("M", ed, cd, "1"); verse <- ei == "V" | ed == "V"; ouvre <- g$effet == "ouvre"; rec <- g$rec == "reconnue"
choix <- function(test, a, b) ifelse(test, a, b)

# Règle écrite, 0.1.8
ordinaire <- choix(rec, choix(nc(ei), RI, choix(nc(ed), RD, RI)), choix(nc(ed), RD, choix(nc(ei), RI, RD)))
un_du <- nc(ei) & nc(ed) & xor(ei == "D", ed == "D")
lettre <- choix(verse, "0", choix(!ouvre, choix(g$x, RD, "0"), choix(!g$x, RI, choix(un_du, choix(ei == "D", RI, RD), choix(nc(ei) & ei != "D" & ed == "UD", RD, ordinaire)))))

# Règle générale. A (Q-324) : le second décès est un fait du conjoint ; connu sur un événement, il porte le capital entier ; si cet événement ne peut
# rien porter, il vaut pour l'autre, si le conjoint lui a survécu. B (Q-325) : un dossier ouvert ne cède pas à un élément à 0 ou seulement compté.
peut <- function(e, c0) e %in% c("O", "D", "U", "UD") & !c0
regle <- function(A, B, C = A) {
  pi <- peut(ei, ci) & ouvre; pd <- peut(ed, cd) & g$x
  si <- pi & ei %in% c("D", "UD"); sd <- pd & ed %in% c("D", "UD"); aucun <- !si & !sd
  xi <- C & aucun & pi & g$fd != "inconnu" & g$x; xd <- C & aucun & pd & g$fi == "apres" & g$fd == "inconnu"
  si <- si | xi; sd <- sd | xd
  fait <- choix(si & sd, ordinaire, choix(si, paste("I D", r1), choix(sd, "M D 1", NA)))
  if (!A) fait <- choix(un_du & ouvre | (nc(ei) & ei != "D" & ed == "UD" & !cd & ouvre), choix(ei == "D", RI, RD), NA)
  ord <- choix(!ouvre, choix(g$x, RD, "0"), choix(!g$x, RI, ordinaire))
  if (B) { perdu <- ouvre & g$x & ord %in% c("0", "compte"); ord <- choix(perdu & ei == "O", RI, choix(perdu & ed == "O", RD, ord)) }
  choix(verse, "0", choix(!is.na(fait), fait, ord))
}
# Rien n'est provisionné, mais une unité est comptée sous D13 ou D14 : même trace pour les deux règles
trace <- function(r) choix(r == "0" & !verse & ((ci & ouvre) | cd), "compte", r)
generale <- trace(regle(TRUE, TRUE)); lettre <- trace(lettre)

# Décisions, transcrites une à une ; NA : aucune ne vise l'état. `connu` : la famille ou le dossier de l'événement donne le second décès
decisions <- rep(NA_character_, nrow(g)); source_d <- decisions
poser <- function(test, valeur, nom) { k <- test & is.na(decisions); decisions[k] <<- (if (length(valeur) == 1L) rep(valeur, length(k)) else valeur)[k]; source_d[k] <<- nom }
ki <- ei %in% c("D", "UD") | g$fi != "inconnu"; kd <- g$fd != "inconnu" | ed %in% c("D", "UD")
poser(verse, "0", "M1462, M1465, M1467")
poser(!ouvre & !g$x, "0", "M1448")
poser(!ouvre & !(g$fi == "apres" & !kd), trace(RD), "M1448")                                        # le décès seul, comme tout décès
poser(!g$x, trace(RI), "M1448, § 5.2")
poser(ouvre & un_du, choix(ei == "D", RI, RD), "M1466")
poser(ouvre & ei == "O" & ed == "UD" & !cd, "M D 1", "M1468")
poser(ouvre & ei == "O" & g$dd == "aucun" & !kd & g$rec != "reconnue", "I O 1", "M1458, M1461")
poser(ouvre & ei == "O" & ed == "UD" & cd & g$rec != "reconnue", "I O 1", "M1458, M1461")            # point (19) : l'échange de M1468 n'a pas lieu
poser(ouvre & !ki & !kd & ei != "Z" & ed != "Z", trace(ordinaire), "M1448, § 5.2 et § 5.6")                 # second décès inconnu partout
poser(ouvre & ki & kd & !(g$fd %in% c("avant", "jour")) & peut(ei, ci) & peut(ed, cd), ordinaire, "M1466, § 5.6")   # connu des deux côtés

# Contrôles de sens, écrits sur l'état et non sur la règle
vaut <- function(r) !(r %in% c("0", "compte")); entier <- function(r) grepl(" D ", r)
dossier_i <- ei %in% c("O", "D") & ouvre; dossier_d <- ed %in% c("O", "D")
peut_i <- peut(ei, ci) & ouvre; peut_d <- peut(ed, cd) & g$x
fait_i <- peut_i & (ki | (g$x & g$fd != "inconnu")); fait_d <- peut_d & ((g$fi == "apres" & g$fd == "inconnu") | ed %in% c("D", "UD"))
cle <- function(...) do.call(paste, c(list(...), sep = "\r"))
baisse <- function(r, j) sum(!is.na(j) & ((entier(r) & !entier(r[j])) | (vaut(r) & !vaut(r[j]))))
controles <- function(r) {
  k <- with(g, cle(rec, effet, p13, p14, x, di, fi, si, dd, fd, sd))
  jumeau <- function(col, de, vers, s) { h <- g; q <- h[[col]] == de & h[[s]] %in% c("pendante"); h[[col]][q] <- vers; j <- match(with(h, cle(rec, effet, p13, p14, x, di, fi, si, dd, fd, sd)), k); list(q = q & !is.na(j), j = j) }
  ouvrir_d <- jumeau("dd", "aucun", "ouvert", "sd"); ouvrir_i <- jumeau("di", "aucun", "ouvert", "si")
  apprendre_d <- { h <- g; h$fd <- ifelse(h$fd == "inconnu", "apres", h$fd); match(with(h, cle(rec, effet, p13, p14, x, di, fi, si, dd, fd, sd)), k) }
  apprendre_i <- { h <- g; h$fi <- ifelse(h$fi == "inconnu", "apres", h$fi); match(with(h, cle(rec, effet, p13, p14, x, di, fi, si, dd, fd, sd)), k) }
  c("capital versé : 0 (M1462, M1465, M1467)" = sum(verse & r != "0"),
    "sans effet : jamais l'IAD (M1448)" = sum(!ouvre & grepl("^I", r)),
    "dossier ouvert non nul : provision non nulle, hors capital versé (M1458, M1461)" = sum(!verse & (dossier_i | (dossier_d & g$x)) & !vaut(r)),
    "second décès connu : capital entier (M1466, M1468)" = sum(!verse & (fait_i | fait_d) & !entier(r)),
    "second décès connu : capital entier, dossier ouvert ou non (M1468)" = sum(!verse & g$fd == "apres" & ouvrir_d$q & peut_d & entier(r) != entier(r[ouvrir_d$j]), na.rm = TRUE) +
      sum(!verse & g$fi != "inconnu" & ouvrir_i$q & peut_i & g$rec != "non_reconnue" & entier(r) != entier(r[ouvrir_i$j]), na.rm = TRUE),
    "apprendre un second décès postérieur ne baisse rien" = baisse(r, apprendre_d) + baisse(r, apprendre_i))
}
cat("états :", nrow(g), "\n\nétats qui manquent à chaque contrôle : règle écrite ; générale ; A seule ; B seule\n")
m <- cbind(controles(lettre), controles(generale), controles(regle(TRUE, FALSE)), controles(regle(FALSE, TRUE)))
for (k in seq_len(nrow(m))) cat(sprintf("%6d %6d %6d %6d  %s\n", m[k, 1], m[k, 2], m[k, 3], m[k, 4], rownames(m)[k]))
dit <- !is.na(decisions)
p19 <- ouvre & ei == "O" & ed == "UD" & cd & !verse   # point (19) : dossier de l'IAD ouvert, unité du décès à second décès connu, comptée
cat("\nétats visés par une décision :", sum(dit), "; règle écrite contraire :", sum(dit & lettre != decisions), "; règle générale contraire :", sum(dit & generale != decisions), "\n")
if (any(dit & generale != decisions)) print(table(source_d[dit & generale != decisions], paste(decisions, "->", generale)[dit & generale != decisions]))
cat("états sans décision :", sum(!dit), "; où la règle générale change la règle écrite :", sum(!dit & generale != lettre), "\n")

# Écarts entre la règle écrite et la règle générale, par principe
A <- trace(regle(TRUE, FALSE, FALSE)); sans_a <- trace(regle(FALSE, TRUE))
principe <- ifelse(generale == lettre, NA, ifelse(p19, "(19) unité du décès seulement comptée", ifelse(!entier(generale), "B. dossier ouvert contre élément à 0",
  ifelse(!ouvre, "A3. sans effet : second décès lu dans la famille ou le dossier de l'IAD",
  ifelse(A == generale & grepl("^I", generale), "A1. miroir : second décès connu sur l'IAD sans dossier", ifelse(A == generale, "A2. second décès connu sur le décès sans dossier, IAD sans dossier ouvert",
  "A4. second décès connu du seul événement qui ne peut rien porter"))))))
t <- aggregate(list(etats = rep(1L, nrow(g))), list(principe = principe, ecrite = lettre, generale = generale), sum); t <- t[order(t$principe, -t$etats), ]
cat("\n"); for (k in seq_len(nrow(t))) cat(sprintf("%5d  %-7s -> %-7s %s\n", t$etats[k], t$ecrite[k], t$generale[k], t$principe[k]))
cat("(19), si A est écartée :", unique(sans_a[p19]), "\nétats où seuls des dossiers existants comptent (rang 3) :", sum(!is.na(principe) & !(ei %in% c("U", "UD") & ouvre) & !(ed %in% c("U", "UD", "UZ"))), "; états qui changent :", sum(!is.na(principe)), "\n")
# Il ne reste rien : aucun contrôle en défaut, aucune décision contredite sous la règle générale ; (19) seul dépend de la réponse à Q-324
stopifnot(controles(generale) == 0, all(generale[dit & !p19] == decisions[dit & !p19]), all(sans_a[p19 & dit] == decisions[p19 & dit]))
