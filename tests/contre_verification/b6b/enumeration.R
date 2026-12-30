# Énumération des états d'un contrat après une IAD (spécification de B6b 0.1.21, § 5.6) : règle du porteur (`porteur`, étapes du § 5.6),
# écrite une seconde fois par correction de la règle de 0.1.8 (`generale`, M1469 à M1472 ; `lettre` : règle de 0.1.8), décisions M1448 à
# M1472 (`decisions`) et contrôles de sens. R de base, sans donnée ni montant.
# Un état : reconnaissance ; effet ; décès postérieur couvert ou non ; par événement, dossier double effet, ce que la famille dit du
# conjoint, situation d'un événement sans dossier ; D13 et D14 au plan.
#   dossier   : aucun ; ouvert ; nul (ouvert, sans droit ou hors garantie) ; du (capital dû) ; clos (sans capital) ; verse
#   famille   : inconnu ; avant (conjoint mort avant l'assuré, après l'IAD) ; jour (le même jour) ; apres
#   Dossier `du` et famille `inconnu` : second décès connu du seul dossier (événement), après le décès de l'assuré ; `apres_i` le lit, comme la
#   famille (corrigé en 0.1.16 : la famille seule était lue). Un dossier `clos` qui porte cet événement est l'état `clos`, famille `apres`.
#   `muet_d` (0.1.21, M1482) : la famille du décès ne dit rien, ou dit le conjoint mort avant l'assuré, ce qui n'est pas probant avant
#   l'instruction ; l'unité lit alors le second décès enregistré sur l'IAD.
#   situation : pendante ; d13 ; d14 (instruit, dossier non ouvert) ; sans_droit (instruit, hors population)
dos <- c("aucun", "ouvert", "nul", "du", "clos", "verse"); sit <- c("pendante", "d13", "d14", "sans_droit")
evenement <- function(fam) { x <- expand.grid(d = dos, f = fam, s = sit, stringsAsFactors = FALSE); x[x$d == "aucun" | x$s == "pendante", ] } # la situation ne sert que sans dossier
i <- evenement(c("inconnu", "avant", "apres")); i <- i[!(i$d == "nul" & i$f != "inconnu"), ]
d <- evenement(c("inconnu", "avant", "jour", "apres")); d <- d[!(d$d == "du" & d$f == "avant") & !(d$d == "nul" & d$f == "apres"), ]  # `du` et `avant` : arrêt (B6, § 3.5)
paires <- rbind(cbind(expand.grid(ki = seq_len(nrow(i)), kd = seq_len(nrow(d))), x = TRUE), data.frame(ki = seq_len(nrow(i)), kd = NA, x = FALSE))
g <- merge(paires, expand.grid(rec = c("reconnue", "en_cours", "sans_dossier", "non_reconnue"), effet = c("ouvre", "n_ouvre_pas"), p13 = c("regle", "signalement"),
                               p14 = c("regle", "signalement"), stringsAsFactors = FALSE))
g <- cbind(g, setNames(i[g$ki, ], c("di", "fi", "si")), setNames(d[g$kd, ], c("dd", "fd", "sd"))); rownames(g) <- NULL
apres_i <- g$fi == "apres" | (g$di == "du" & g$fi == "inconnu")
muet_d <- g$fd == "inconnu" | (g$x & g$dd == "aucun" & g$sd %in% c("pendante", "d13") & g$fd == "avant")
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

# Règle de 0.1.8 corrigée. A (M1469) : le second décès est un fait du conjoint ; connu sur un événement, il porte le capital entier ; si cet événement ne peut
# rien porter, il vaut pour l'autre, si le conjoint lui a survécu. B (M1470) : un dossier ouvert ne cède pas à un élément à 0 ou seulement compté.
peut <- function(e, c0) e %in% c("O", "D", "U", "UD") & !c0
regle <- function(A, B, C = A) {
  pi <- peut(ei, ci) & ouvre; pd <- peut(ed, cd) & g$x
  si <- pi & ei %in% c("D", "UD"); sd <- pd & ed %in% c("D", "UD"); aucun <- !si & !sd
  xi <- C & aucun & pi & g$fd != "inconnu" & g$x; xd <- C & aucun & pd & apres_i & muet_d
  si <- si | xi; sd <- sd | xd
  fait <- choix(si & sd, ordinaire, choix(si, paste("I D", r1), choix(sd, "M D 1", NA)))
  if (!A) fait <- choix(un_du & ouvre | (nc(ei) & ei != "D" & ed == "UD" & !cd & ouvre), choix(ei == "D", RI, RD), NA)
  ord <- choix(!ouvre, choix(g$x, RD, "0"), choix(!g$x, RI, ordinaire))
  if (B) { perdu <- ouvre & g$x & ord %in% c("0", "compte"); ord <- choix(perdu & ei == "O", RI, choix(perdu & ed == "O", RD, ord))
    ord <- choix(perdu & rec & ed == "Z" & ei == "U" & !ci, RI, choix(perdu & !rec & ei == "Z" & ed == "U" & !cd, RD, ord))    # M1471
    ord <- choix(perdu & g$rec %in% c("en_cours", "sans_dossier") & ed %in% c("Z", "N", "C") & ei == "U" & !ci, "I U p", ord) }   # M1472
  choix(verse, "0", choix(!is.na(fait), fait, ord))
}
# Rien n'est provisionné, mais une unité est comptée sous D13 ou D14 : même trace pour les deux règles
trace <- function(r) choix(r == "0" & !verse & ((ci & ouvre) | cd), "compte", r)
generale <- trace(regle(TRUE, TRUE)); lettre <- trace(lettre)

# Règle du porteur, étapes du § 5.6
porteur <- function() {
  dossier <- cbind(I = ei %in% c("O", "D") & ouvre, M = ed %in% c("O", "D") & g$x)                                   # étape 2 : éléments qui peuvent porter
  unite <- cbind(I = ei %in% c("U", "UD") & !ci & ouvre, M = ed %in% c("U", "UD") & !cd & g$x)
  peut <- dossier | unite
  propre <- cbind(I = ei %in% c("D", "UD"), M = ed %in% c("D", "UD")) & peut                                         # étape 3 : fait propre, puis fait lu de l'autre
  lu <- cbind(I = g$fd != "inconnu", M = apres_i & muet_d) & peut & rowSums(propre) == 0
  fait <- propre | lu
  garde <- peut & (rowSums(fait) != 1 | fait)                                                                        # étape 4 : un seul fait, il porte
  ret <- ifelse((rec & ouvre) | !g$x, 1L, 2L); n <- seq_len(nrow(g)); autre <- 3L - ret                              # étape 5 : ordre
  repli <- ouvre & ret == 2L & ed %in% c("Z", "N", "C")                                                              # décès sans droit : unité de l'IAD x p
  choisi <- ifelse((dossier & garde)[cbind(n, ret)], ret, ifelse((dossier & garde)[cbind(n, autre)], autre,
            ifelse((unite & garde)[cbind(n, ret)], ret, ifelse((unite & garde)[cbind(n, autre)] & (fait[cbind(n, autre)] | repli), autre, NA))))
  k <- cbind(n, choisi)
  trace(ifelse(verse | is.na(choisi), "0", paste(c("I", "M")[choisi], ifelse(fait[k], "D", ifelse(dossier[k], "O", "U")), ifelse(repli & !fait[k] & unite[k], "p", r1))))   # étapes 1 et 6
}
decidee <- porteur()

# Décisions, transcrites une à une ; NA : aucune ne vise l'état. `connu` : la famille ou le dossier de l'événement donne le second décès
decisions <- rep(NA_character_, nrow(g)); source_d <- decisions
poser <- function(test, valeur, nom) { k <- test & is.na(decisions); decisions[k] <<- (if (length(valeur) == 1L) rep(valeur, length(k)) else valeur)[k]; source_d[k] <<- nom }
ki <- ei %in% c("D", "UD") | g$fi != "inconnu"; kd <- !muet_d | ed %in% c("D", "UD")
poser(verse, "0", "M1462, M1465, M1467")
poser(!ouvre & !g$x, "0", "M1448")
poser(!ouvre & !(apres_i & !kd), trace(RD), "M1448")                                        # le décès seul, comme tout décès
poser(!g$x, trace(RI), "M1448, § 5.2")
poser(ouvre & un_du, choix(ei == "D", RI, RD), "M1466")
poser(ouvre & ei == "O" & ed == "UD" & !cd, "M D 1", "M1468")
propre_i <- peut(ei, ci) & ouvre & ei %in% c("D", "UD"); propre_d <- peut(ed, cd) & g$x & ed %in% c("D", "UD")
poser(propre_i & propre_d, ordinaire, "M1466, § 5.6")                                       # connu des deux côtés
poser(propre_i & !propre_d, "I D 1", "M1469"); poser(propre_d & !propre_i, "M D 1", "M1469")
poser(peut(ei, ci) & ouvre & g$x & g$fd != "inconnu", "I D 1", "M1469"); poser(peut(ed, cd) & g$x & apres_i & muet_d, "M D 1", "M1469")
poser(ouvre & g$x & ei == "O" & ed == "Z", "I O 1", "M1470"); poser(ouvre & g$x & ei == "Z" & ed == "O", "M O 1", "M1470")
poser(ouvre & g$x & rec & ei == "U" & !ci & ed == "Z", "I U 1", "M1471"); poser(ouvre & g$x & !rec & ei == "Z" & ed == "U" & !cd, "M U 1", "M1471")
poser(ouvre & g$x & !rec & ei == "U" & !ci & ed %in% c("Z", "N", "C"), "I U p", "M1472"); poser(ouvre & g$x & rec & ei == "Z" & ed == "U" & !cd, "0", "M1472")
poser(!(peut(ei, ci) & ouvre) & !(peut(ed, cd) & g$x), trace(rep("0", nrow(g))), "aucun élément n'a de valeur")
poser(ouvre & g$x & ei == "O" & g$dd == "aucun" & !kd & g$rec != "reconnue", "I O 1", "M1458, M1461")
poser(ouvre & ei != "Z" & ed != "Z", trace(ordinaire), "M1448, § 5.2 et § 5.6")                 # second décès inconnu partout

# Contrôles de sens, écrits sur l'état et non sur la règle
vaut <- function(r) !(r %in% c("0", "compte")); entier <- function(r) grepl(" D ", r)
dossier_i <- ei %in% c("O", "D") & ouvre; dossier_d <- ed %in% c("O", "D")
peut_i <- peut(ei, ci) & ouvre; peut_d <- peut(ed, cd) & g$x
fait_i <- peut_i & (ki | (g$x & g$fd != "inconnu")); fait_d <- peut_d & ((apres_i & muet_d) | ed %in% c("D", "UD"))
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
    "unité de l'événement retenu face à un dossier sans droit : provision non nulle (M1471)" = sum(!verse & ouvre & ((!rec & ei == "Z" & peut_d) | (rec & ed == "Z" & peut_i)) & !vaut(r)),
    "IAD en cours sans dossier, décès sans droit : l'unité de l'IAD, à p (M1472)" = sum(!verse & ouvre & !rec & g$x & peut_i & !fait_i & ei == "U" & ed %in% c("Z", "N", "C") & r != "I U p"),
    "second décès connu : capital entier (M1466, M1468)" = sum(!verse & (fait_i | fait_d) & !entier(r)),
    "second décès connu : capital entier, dossier ouvert ou non (M1468)" = sum(!verse & g$fd == "apres" & ouvrir_d$q & peut_d & entier(r) != entier(r[ouvrir_d$j]), na.rm = TRUE) +
      sum(!verse & g$fi != "inconnu" & ouvrir_i$q & peut_i & g$rec != "non_reconnue" & entier(r) != entier(r[ouvrir_i$j]), na.rm = TRUE),
    "second décès connu du dossier de l'IAD ou de sa famille : même résultat (M1469)" = sum(g$di == "du" & g$fi == "inconnu" & r != r[apprendre_i], na.rm = TRUE),
    "apprendre un second décès postérieur ne baisse rien" = baisse(r, apprendre_d) + baisse(r, apprendre_i))
}
cat("états :", nrow(g), "\n\nétats en défaut à chaque contrôle : règle du porteur ; règle de 0.1.8\n")
m <- cbind(controles(decidee), controles(lettre)); for (k in seq_len(nrow(m))) cat(sprintf("%6d %6d  %s\n", m[k, 1], m[k, 2], rownames(m)[k]))
dit <- !is.na(decisions); v19 <- ouvre & g$x & ei == "O" & ed == "UD" & cd & !verse & g$rec != "reconnue"
cat("\nles deux écritures de la règle égales :", sum(decidee == generale), "\nétats fixés par une décision ou une règle visée :", sum(dit), "; contredits :", sum(dit & decidee != decisions), "; sans décision :", sum(!dit),
    "\nétats changés depuis 0.1.8 :", sum(decidee != lettre), "\nM1469 remplace M1458 et M1461 (second décès connu d'une unité seulement comptée) :", sum(v19), "\nM1471 :", sum(source_d %in% "M1471"), "; M1472 :", sum(source_d %in% "M1472"), "états, dont à p :", sum(source_d %in% "M1472" & decidee == "I U p"), "\n")

# Tout ce qui vaut quelque chose et n'est pas provisionné. Un élément « vaudrait un montant » s'il était seul sur son événement : dossier ouvert ou en
# capital dû ; unité, même seulement comptée, ou d'une IAD sans effet ou non reconnue ; dossier clos sans paiement à second décès connu. Premier motif.
unite_i <- g$di == "aucun" & !(g$si == "sans_droit"); unite_d <- g$x & g$dd == "aucun" & ed %in% c("U", "UD")
seul_i <- ei %in% c("O", "D") | unite_i | (ei == "C" & g$fi != "inconnu"); seul_d <- g$x & (ed %in% c("O", "D") | unite_d | (ed == "C" & g$fd == "apres"))
zero <- !vaut(decidee) & (seul_i | seul_d)
motifs <- list(
  "capital déjà versé (M1462, M1465, M1467)" = verse,
  "`n_ouvre_pas` : l'IAD n'ouvre rien, et le décès n'a pas de valeur à lui (M1448)" = !ouvre & !seul_d,
  "D13 ou D14 `signalement` : unité comptée, sans montant (§ 1.3)" = decidee == "compte",
  "IAD non reconnue, sans dossier double effet : aucune unité (§ 5.2)" = ouvre & g$rec == "non_reconnue" & unite_i & !seul_d,
  "IAD reconnue, qui n'ouvre aucun droit (dossier clos sans paiement ou sans droit, ou instruite sans droit) : le décès n'ouvre rien (M1448, M1472)" = ouvre & rec & peut_d,
  "dossier clos sans paiement, second décès connu, rien d'autre ne peut porter (B6, § 3.5)" = (ei == "C" & g$fi != "inconnu") | (ed == "C" & g$fd == "apres"))
nom <- rep(NA_character_, nrow(g)); for (z in names(motifs)) nom[zero & is.na(nom) & motifs[[z]]] <- z
cat("\ntotal nul alors qu'un élément, seul, vaudrait un montant :", sum(zero), "états\n"); for (z in names(motifs)) cat(sprintf("%6d  %s\n", sum(nom %in% z), z))
cat("  dont, sous `signalement`, l'autre événement ferait une unité valorisée :", sum(grepl("signalement", nom) & (peut_i | peut_d)), "\n")
stopifnot(decidee == generale, controles(decidee) == 0, decidee[dit] == decisions[dit], dit, !is.na(nom[zero]), v19 == (g$rec != "reconnue" & source_d %in% "M1469" & ed == "UD" & cd & ei == "O"))
