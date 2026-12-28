source("outils.R")
suppressPackageStartupMessages({library(plm); library(FactoMineR); library(quantreg)})
d <- read.csv("data/panel_uemoa.csv")

# Indice d'immunisation : score normal de Blom, puis première composante de l'ACP
vaccins <- c("pol3", "measles", "BCG", "DPT")
blom <- function(x) qnorm((rank(x) - 3/8) / (length(x) + 1/4))
z <- as.data.frame(scale(sapply(d[vaccins], blom)))
acp <- PCA(z, scale.unit = FALSE, graph = FALSE)
s <- acp$ind$coord[, 1]
if (cor(s, z$DPT) < 0) s <- -s
indice <- 100 * (s - min(s)) / (max(s) - min(s))
controle("Variance de l'axe 1 (%)", 84.330, acp$eig[1, 2], .01)
controle("cos2 DPT", 0.912, acp$var$cos2["DPT", 1], .001)
controle("Ecart max indice recalculé / indice d'origine", 0, max(abs(indice - d$indice_immunite)), .01)

d <- transform(d, l_pub = log(depense_publique), l_imm = log(indice_immunite + 1), l_urb = log(urbanisation),
               l_vih = log(vih), l_priv = log(depenses_prive_sante), l_pib = log(pib_hab))
x <- c("l_pub", "l_imm", "l_urb", "l_vih", "l_priv")
f <- reformulate(x, "mort_inf")
p <- pdata.frame(d, index = c("country", "year"))
N <- nrow(d); G <- 8; T <- 23; K <- length(x) + 1

mco <- lm(f, d)
fe <- plm(f, p, model = "within")
re <- plm(f, p, model = "random")
# Corrections de petit échantillon de Stata (xtscc et vce(cluster))
corr_dk <- (N - 1) / (N - K) * T / (T - 1)
corr_cl <- (N - 1) / (N - K) * G / (G - 1)
se <- function(v) sqrt(diag(v))
se_dk <- se(vcovSCC(fe, type = "HC0", maxlag = 2) * corr_dk)
se_cl <- se(vcovHC(fe, cluster = "group", type = "HC0") * corr_cl)

rap <- list(MCO = c(-4.699, -10.407, -25.331, 8.318, -8.784), FE = c(-6.362, -4.471, -79.896, 10.541, -8.553),
            RE = c(-6.850, -4.147, -45.986, 14.742, -4.884))
est <- list(MCO = coef(mco)[-1], FE = coef(fe), RE = coef(re)[-1])
for (m in names(rap)) for (i in 1:5) controle(paste(m, x[i]), rap[[m]][i], est[[m]][i], .001)
for (i in 1:5) controle(paste("Err. type Driscoll-Kraay", x[i]), c(1.594, 1.302, 6.743, 2.072, 2.567)[i], se_dk[i], .001)
for (i in 1:5) controle(paste("Err. type cluster", x[i]), c(3.777, 1.860, 12.943, 5.638, 8.459)[i], se_cl[i], .001)

pool <- plm(f, p, model = "pooling")
controle("R2 within", 0.888, summary(fe)$r.squared[1], .001)
controle("F effets fixes", 81.88, pFtest(fe, pool)$statistic, .01)
controle("Breusch-Pagan", 306.81, plmtest(pool, type = "bp")$statistic, .01)
# Hausman avec variance commune (option sigmamore)
s2_fe <- sum(resid(fe)^2) / fe$df.residual
quasi <- plm(f, p, model = "random")
s2_re <- sum(resid(quasi)^2) / quasi$df.residual
b <- coef(fe) - coef(re)[-1]
h <- drop(b %*% solve(vcov(fe) * s2_re / s2_fe - vcov(re)[-1, -1] * s2_re / (sum(resid(re)^2) / re$df.residual)) %*% b)
controle("Hausman", 69.08, h, .1)
# Hétéroscédasticité par groupe (Wald modifié)
e <- as.numeric(resid(fe)); g <- d$country
s2i <- tapply(e^2, g, mean)
vi <- sapply(split(e^2, g), function(u) sum((u - mean(u))^2) / (T * (T - 1)))
s2 <- sum(e^2) / N
controle("Wald modifié", 2066.86, sum((s2i - s2)^2 / vi), 1)
vif <- sapply(x, function(v) 1 / (1 - summary(lm(reformulate(setdiff(x, v), v), d))$r.squared))
controle("VIF moyen", 1.87, mean(vif), .01)

# Résidus décalés : test utilisé dans le do-file
lag1 <- ave(e, g, FUN = function(u) c(NA, head(u, -1)))
a <- lm(e ~ 0 + lag1); fa <- ((coef(a) + .5) / summary(a)$coef[1, 2])^2
controle("Autocorrélation, F", 1911.10, fa, 1)

# FE avec erreurs AR(1) : le rho de xtregar n'est pas donné, on le retrouve par les cinq coefficients du rapport
rap_ar <- c(-.404, -.694, 42.556, -.028, -.161)
fe_ar <- function(rho) {
  q <- d[c("country", "year", "mort_inf", x)]
  for (v in c("mort_inf", x)) q[[v]] <- ave(q[[v]], g, FUN = function(u) c(NA, u[-1] - rho * head(u, -1)))
  plm(f, pdata.frame(na.omit(q), index = c("country", "year")), model = "within")
}
rho <- optimize(function(r) sum(((coef(fe_ar(r)) - rap_ar) / pmax(abs(rap_ar), .1))^2), c(.96, .98))$minimum
ar <- fe_ar(rho)
cat(sprintf("rho AR(1) = %.4f\n", rho))
for (i in 1:5) controle(paste("FE-AR(1)", x[i]), rap_ar[i], coef(ar)[i], c(.002, .002, .05, .002, .002)[i])

gnb <- plm(f, subset(p, country != "GNB"), model = "within")
for (i in 1:5) controle(paste("FE sans GNB", x[i]), c(-2.926, -4.577, -70.850, 13.306, -1.104)[i], coef(gnb)[i], .001)
med <- suppressWarnings(rq(f, .5, d))
for (i in 1:5) controle(paste("Médiane", x[i]), c(-5.425, -9.597, -23.970, 8.560, -3.982)[i], coef(med)[i + 1], .01)

# Compléments au rapport : effets de temps
deux <- plm(f, p, model = "within", effect = "twoways")
se2 <- se(vcovHC(deux, cluster = "group", type = "HC1"))
pv <- function(b, s, ddl) 2 * pt(-abs(b / s), ddl)
tab <- data.frame(variable = x,
  FE = coef(fe), DK = se_dk, p_DK = pv(coef(fe), se_dk, T - 1), cluster = se_cl, p_cluster = pv(coef(fe), se_cl, G - 1),
  FE_AR1 = coef(ar), se_AR1 = se(vcov(ar)), FE_temps = coef(deux), se_temps = se2, p_temps = pv(coef(deux), se2, G - 1))
tab[-1] <- round(tab[-1], 3)
write.csv(tab, "resultats/coefficients.csv", row.names = FALSE)
print(tab, row.names = FALSE)

g1 <- rbind(data.frame(v = x, b = coef(fe), s = se_dk * qt(.975, T - 1), m = "FE, Driscoll-Kraay (retenu)"),
            data.frame(v = x, b = coef(fe), s = se_cl * qt(.975, G - 1), m = "FE, cluster pays"),
            data.frame(v = x, b = coef(deux), s = se2 * qt(.975, G - 1), m = "FE pays et années, cluster"))
g1 <- subset(g1, v != "l_urb")
noms <- c(l_pub = "Dépenses publiques", l_imm = "Immunisation", l_vih = "VIH", l_priv = "Dépenses privées")
figure(ggplot(g1, aes(b, noms[v], colour = m)) + geom_vline(xintercept = 0, colour = GRIS) +
  geom_pointrange(aes(xmin = b - s, xmax = b + s), position = position_dodge(.6)) +
  scale_colour_manual(values = c(GRIS, BLEU, ORANGE), name = NULL) + theme(legend.position = "bottom") +
  labs(title = "Effet sur la mortalité infantile selon l'inférence retenue", x = "Coefficient (variables en log) et IC à 95 %", y = NULL), "coefficients.png")
figure(ggplot(d, aes(year, mort_inf, colour = countryname)) + geom_line(linewidth = .9) + scale_colour_brewer(palette = "Dark2", name = NULL) +
  labs(title = "Mortalité infantile dans l'UEMOA, 2000-2022", x = NULL, y = "Décès pour 1 000 naissances"), "mortalite.png")
# Tableaux détaillés
ecrire <- function(t, nom) write.csv(t, file.path("resultats", nom), row.names = FALSE)
v <- c("mort_inf", "depense_publique", "depenses_prive_sante", "vih", "urbanisation", "indice_immunite", vaccins)
ecrire(data.frame(variable = v, t(sapply(d[v], function(u) c(moyenne = mean(u), ecart_type = sd(u), min = min(u), mediane = median(u), max = max(u))))), "descriptives.csv")
ecrire(data.frame(axe = 1:4, valeur_propre = acp$eig[, 1], variance = acp$eig[, 2], cumul = acp$eig[, 3]), "acp_axes.csv")
ecrire(data.frame(variable = vaccins, correlation_axe1 = abs(acp$var$cor[, 1]), contribution = acp$var$contrib[, 1], cos2 = acp$var$cos2[, 1]), "acp_variables.csv")
pays <- aggregate(cbind(indice_immunite, mort_inf) ~ countryname, d, mean)
pays$mort_2000 <- d$mort_inf[d$year == 2000][match(pays$countryname, d$countryname[d$year == 2000])]
pays$mort_2022 <- d$mort_inf[d$year == 2022][match(pays$countryname, d$countryname[d$year == 2022])]
ecrire(pays[order(-pays$indice_immunite), ], "pays.csv")
ligne <- function(m, b, s, ddl) data.frame(modele = m, variable = x, coef = b, erreur_type = s, p = pv(b, s, ddl))
se_gnb <- se(vcovHC(gnb, cluster = "group", type = "HC0") * (160 / 155) * (7 / 6))
ecrire(rbind(ligne("MCO", coef(mco)[-1], se(vcov(mco))[-1], N - K), ligne("FE", coef(fe), se(vcov(fe)), fe$df.residual),
  ligne("RE", coef(re)[-1], se(vcov(re))[-1], Inf), ligne("FE Driscoll-Kraay", coef(fe), se_dk, T - 1), ligne("FE cluster", coef(fe), se_cl, G - 1),
  ligne("FE-AR(1)", coef(ar), se(vcov(ar)), ar$df.residual), ligne("FE pays et années", coef(deux), se2, G - 1), ligne("FE sans Guinée-Bissau", coef(gnb), se_gnb, 6)), "modeles.csv")
ecrire(data.frame(variable = names(vif), vif = vif), "vif.csv")
ecrire(data.frame(modele = c("MCO (R2 ajusté)", "FE (R2 within)", "FE pays et années (R2 within)"), r2 = c(summary(mco)$adj.r.squared, summary(fe)$r.squared[1], summary(deux)$r.squared[1])), "r2.csv")
figure(ggplot(pays, aes(indice_immunite, reorder(countryname, indice_immunite))) + geom_col(fill = BLEU, width = .65) + labs(title = "Indice d'immunisation moyen, 2000-2022", x = "Indice (0 à 100)", y = NULL), "indice_pays.png", 7, 4)
finir()
