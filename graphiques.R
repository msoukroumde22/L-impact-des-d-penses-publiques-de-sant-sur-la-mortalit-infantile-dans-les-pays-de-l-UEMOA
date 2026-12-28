library(ggplot2)
library(ggrepel)
library(FactoMineR)

fr <- c(Benin = "Bénin", "Burkina Faso" = "Burkina Faso", "Cote d'Ivoire" = "Côte d'Ivoire", "Guinea-Bissau" = "Guinée-Bissau", Mali = "Mali", Niger = "Niger", Senegal = "Sénégal", Togo = "Togo")
d <- read.csv("data/panel_uemoa.csv")
d$p <- fr[d$countryname]
v <- c("pol3", "measles", "BCG", "DPT")
z <- as.data.frame(scale(sapply(d[v], function(x) qnorm((rank(x) - 3 / 8) / (length(x) + 1 / 4)))))
acp <- PCA(z, scale.unit = FALSE, graph = FALSE)
sg <- sign(acp$var$cor["DPT", 1])
s2 <- sign(acp$var$cor["BCG", 2])
va <- data.frame(n = c("Polio", "Rougeole / Measles", "BCG", "DTP"), x = acp$var$cor[, 1] * sg, y = acp$var$cor[, 2] * s2)
d$x <- acp$ind$coord[, 1] * sg
d$y <- acp$ind$coord[, 2] * s2
ba <- aggregate(cbind(x, y) ~ p, d, mean)
C <- list(bg = "white", gr = "#e6e6e6", ink = "#222222", mu = "#666666", a = "#1f7a5c", b = "#d9722e", c = "#1f5a94", z = "#b5b5b5", lo = "#f8e6d2", hi = "#a33d14")
th <- theme_minimal(base_size = 17) + theme(
  plot.background = element_rect(fill = C$bg, colour = NA), panel.grid.major = element_line(colour = C$gr, linewidth = .4), panel.grid.minor = element_blank(), text = element_text(colour = C$ink), axis.text = element_text(colour = C$mu),
  strip.text = element_text(colour = C$ink, hjust = 0), legend.position = "top", legend.justification = "left", legend.title = element_blank(), plot.margin = margin(16, 22, 12, 16)
)
enregistrer <- function(p, n, h = 5) ggsave(paste0("resultats/", n, ".png"), p, width = 9, height = h, dpi = 130, bg = "white")

ce <- data.frame(x = cos(seq(0, 2 * pi, length = 300)), y = sin(seq(0, 2 * pi, length = 300)))
enregistrer(ggplot() +
  geom_hline(yintercept = 0, colour = C$z) +
  geom_vline(xintercept = 0, colour = C$z) +
  geom_path(data = ce, aes(x, y), colour = C$mu) +
  geom_segment(data = va, aes(x = 0, y = 0, xend = x, yend = y), colour = C$a, linewidth = 1.3, arrow = arrow(length = unit(.3, "cm"), type = "closed")) +
  geom_text(data = va, aes(1.1, c(.07, -.38, .47, -.1), label = n), colour = C$ink, size = 5.6, hjust = 0) +
  coord_equal(xlim = c(-1.05, 1.9), ylim = c(-1.05, 1.05)) +
  labs(x = "Axe 1 (84,3 %)", y = "Axe 2 (8,9 %)") +
  th, "cercle")
enregistrer(ggplot(d, aes(x, y)) +
  geom_hline(yintercept = 0, colour = C$z) +
  geom_vline(xintercept = 0, colour = C$z) +
  geom_point(colour = C$z, size = 1.6, alpha = .7) +
  geom_point(data = ba, colour = C$b, size = 5) +
  geom_text_repel(data = ba, aes(label = p), colour = C$ink, size = 5.6, box.padding = .7, seed = 2) +
  labs(x = "Axe 1 (84,3 %)", y = "Axe 2 (8,9 %)") +
  th, "plan")
enregistrer(ggplot(d, aes(year, indice_immunite)) +
  geom_line(data = transform(d[c("year", "indice_immunite", "countryname")]), aes(group = countryname), colour = C$gr, linewidth = .6) +
  geom_line(colour = C$a, linewidth = 1.4) +
  facet_wrap(~p, ncol = 4) +
  scale_x_continuous(breaks = c(2000, 2010, 2020)) +
  labs(x = NULL, y = NULL) +
  th +
  theme(panel.spacing = unit(1.1, "lines")), "indice")
