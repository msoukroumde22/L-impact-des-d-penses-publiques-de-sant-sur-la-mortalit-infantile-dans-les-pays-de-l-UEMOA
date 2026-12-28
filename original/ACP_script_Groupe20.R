# ============================================================
#  ACP Panel - Taux d'immunité UEMOA (8 pays, 2000-2022)
#  Variables : pol3, measles, BCG, DPT
#  Version 3 : téléchargement automatique Banque mondiale
#              + sauvegarde + labellisation + indice Stata
# ============================================================

# ============================================================
# ---- 0. Packages ----
# ============================================================
# Installation automatique des packages manquants
packages_requis <- c(
  "WDI",          # API Banque mondiale
  "FactoMineR",   # ACP
  "factoextra",   # Visualisation ACP
  "ggplot2",      # Graphiques
  "dplyr",        # Manipulation données
  "tidyr",        # Pivot
  "gridExtra",    # Grilles de graphiques
  "corrplot",     # Matrice de corrélation
  "ggrepel",      # Labels non superposés
  "haven",        # Export Stata (.dta)
  "labelled",     # Labellisation variables
  "openxlsx",     # Export Excel
  "scales",       # Formatage axes
  "gt",           # Tableaux
  "gtExtras"      # Extensions gt
)

for (pkg in packages_requis) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    install.packages(pkg, quiet = TRUE)
  }
}

invisible(lapply(packages_requis, library, character.only = TRUE))
cat("=== Packages chargés avec succès ===\n\n")

# ============================================================
# PALETTE & THÈME GLOBAL
# ============================================================
COLOR_ACCENT <- "#E74C3C"
COLOR_PAYS   <- "#2E86C1"
COLOR_ANNEE  <- "#117A65"
COLOR_GRID   <- "#ECECEC"
COLOR_TEXT   <- "#2C3E50"
COLOR_VAR1   <- "#00AFBB"
COLOR_VAR2   <- "#E7B800"
COLOR_VAR3   <- "#FC4E07"

theme_uemoa <- function(base_size = 13) {
  theme_classic(base_size = base_size) +
    theme(
      plot.background    = element_rect(fill = "white", color = NA),
      panel.background   = element_rect(fill = "white", color = NA),
      panel.grid.major   = element_line(color = COLOR_GRID, linewidth = 0.4),
      panel.grid.minor   = element_blank(),
      plot.title         = element_text(face = "bold", size = base_size + 3,
                                        color = COLOR_TEXT, hjust = 0.5,
                                        margin = margin(b = 8)),
      plot.subtitle      = element_text(size = base_size - 1, color = "grey50",
                                        hjust = 0.5, margin = margin(b = 10)),
      plot.caption       = element_text(size = base_size - 3, color = "grey60",
                                        hjust = 1, margin = margin(t = 8)),
      axis.title         = element_text(size = base_size, color = COLOR_TEXT,
                                        face = "bold"),
      axis.text          = element_text(size = base_size - 1, color = "grey40"),
      axis.line          = element_line(color = "grey70"),
      legend.position    = "right",
      legend.title       = element_text(size = base_size - 1, face = "bold"),
      legend.text        = element_text(size = base_size - 2),
      plot.margin        = margin(20, 20, 15, 20)
    )
}

# Dossier de sortie graphiques
dir_graphs <- "/Users/soukroumdemarcel/Desktop/CODE_ACP/graphiques"
dir.create(dir_graphs, showWarnings = FALSE, recursive = TRUE)

# Dossier de sortie données
dir_data <- "/Users/soukroumdemarcel/Desktop/CODE_ACP"
dir.create(dir_data, showWarnings = FALSE, recursive = TRUE)

# ============================================================
# ---- 1. TÉLÉCHARGEMENT VIA L'API BANQUE MONDIALE ----
# ============================================================
cat("=== Téléchargement des données — Banque mondiale ===\n")

# Codes des 8 pays UEMOA
pays_uemoa <- c(
  "BEN",  # Bénin
  "BFA",  # Burkina Faso
  "CIV",  # Côte d'Ivoire
  "GNB",  # Guinée-Bissau
  "MLI",  # Mali
  "NER",  # Niger
  "SEN",  # Sénégal
  "TGO"   # Togo
)

noms_pays <- c(
  BEN = "Bénin",
  BFA = "Burkina Faso",
  CIV = "Côte d'Ivoire",
  GNB = "Guinée-Bissau",
  MLI = "Mali",
  NER = "Niger",
  SEN = "Sénégal",
  TGO = "Togo"
)

# Indicateurs Banque mondiale
# SH.IMM.IDPT  -> DPT (Diphtérie-Tétanos-Coqueluche)
# SH.IMM.MEAS  -> Rougeole (Measles)
# SH.IMM.BCG   -> BCG (Tuberculose)   ← code correct WDI
# SH.IMM.POL3  -> Polio (Pol3)
indicateurs_wb <- c(
  "SH.IMM.IDPT",   # DPT
  "SH.IMM.MEAS",   # Measles
  "SH.IMM.BCG",    # BCG  ← corrigé (était SH.IMM.BCSS)
  "SH.IMM.POL3"    # Polio
)

# Noms courts correspondants
noms_indicateurs <- c(
  "SH.IMM.IDPT" = "DPT",
  "SH.IMM.MEAS" = "measles",
  "SH.IMM.BCG"  = "BCG",
  "SH.IMM.POL3" = "pol3"
)

# Téléchargement via WDI
# ---- 1. WDI : les 4 indicateurs en un seul appel ----
# Codes WDI confirmés :
#   SH.IMM.IDPT    -> DPT
#   SH.IMM.MEAS    -> Measles
#   SH.IMM.POL3    -> Pol3
#   SH.IMM.IBCG  -> BCG
cat("Connexion à l'API World Bank (4 indicateurs)...\n")

indicateurs_wb <- c(
  "SH.IMM.IDPT",   # DPT
  "SH.IMM.MEAS",   # Measles
  "SH.IMM.POL3",   # Polio
  "SH.IMM.IBCG"  # BCG
)

wb_raw <- WDI(
  country   = pays_uemoa,
  indicator = indicateurs_wb,
  start     = 2000,
  end       = 2022,
  extra     = FALSE
)
cat(sprintf("WDI : %d lignes — colonnes : %s\n",
            nrow(wb_raw), paste(names(wb_raw), collapse = ", ")))

# ============================================================
# ---- 2. NETTOYAGE ET STRUCTURATION ----
# ============================================================
cat("\n=== Nettoyage et structuration ===\n")

data <- wb_raw %>%
  rename(
    DPT          = SH.IMM.IDPT,
    measles      = SH.IMM.MEAS,
    pol3         = SH.IMM.POL3,
    BCG          = SH.IMM.IBCG,
    YEAR         = year,
    COUNTRY_CODE = iso3c,
    COUNTRY_NAME = country
  ) %>%
  filter(COUNTRY_CODE %in% pays_uemoa) %>%
  select(YEAR, COUNTRY_CODE, COUNTRY_NAME, pol3, measles, BCG, DPT) %>%
  arrange(COUNTRY_CODE, YEAR)

cat(sprintf("Panel nettoyé : %d obs. x %d variables\n", nrow(data), ncol(data)))
cat("Valeurs manquantes :\n"); print(colSums(is.na(data[, c("pol3","measles","BCG","DPT")])))
cat("Aperçu :\n"); print(head(data, 6))

data$country <- data$COUNTRY_CODE
data$year    <- data$YEAR

var_quan <- c("pol3", "measles", "BCG", "DPT")

# Labels lisibles
var_labels <- c(
  pol3    = "Vaccination Polio (%)",
  measles = "Vaccination Rougeole (%)",
  BCG     = "Vaccination BCG (%)",
  DPT     = "Vaccination DPT (%)"
)

# ============================================================
# ---- 3. LABELLISATION DES VARIABLES (package labelled) ----
# ============================================================
cat("\n=== Labellisation des variables ===\n")

# Labels de variable (description)
var_label(data$YEAR)         <- "Année"
var_label(data$COUNTRY_CODE) <- "Code ISO3 du pays"
var_label(data$COUNTRY_NAME) <- "Nom du pays"
var_label(data$pol3)         <- "Taux de vaccination Polio 3 doses (% enfants 12-23 mois)"
var_label(data$measles)      <- "Taux de vaccination Rougeole (% enfants 12-23 mois)"
var_label(data$BCG)          <- "Taux de vaccination BCG - Tuberculose (% enfants 12-23 mois)"
var_label(data$DPT)          <- "Taux de vaccination DPT - Diphtérie-Tétanos-Coqueluche (% enfants 12-23 mois)"
var_label(data$country)      <- "Code pays (identifiant panel)"
var_label(data$year)         <- "Année (identifiant panel)"

# Labels de valeur pour le code pays
val_label(data$country, "BEN") <- "Bénin"
val_label(data$country, "BFA") <- "Burkina Faso"
val_label(data$country, "CIV") <- "Côte d'Ivoire"
val_label(data$country, "GNB") <- "Guinée-Bissau"
val_label(data$country, "MLI") <- "Mali"
val_label(data$country, "NER") <- "Niger"
val_label(data$country, "SEN") <- "Sénégal"
val_label(data$country, "TGO") <- "Togo"

cat("Labels assignés :\n")
print(var_label(data))

# ============================================================
# ---- 4. VÉRIFICATION ÉQUILIBRE DU PANEL ----
# ============================================================
cat("\n=== Équilibre du panel ===\n")
n_pays   <- length(unique(data$country))
n_annees <- length(unique(data$year))
n_obs    <- nrow(data)
n_attend <- n_pays * n_annees

cat(sprintf("Pays           : %d\n", n_pays))
cat(sprintf("Années         : %d (de %d à %d)\n",
            n_annees, min(data$year), max(data$year)))
cat(sprintf("Obs. réelles   : %d\n", n_obs))
cat(sprintf("Obs. attendues : %d\n", n_attend))
cat(sprintf("Panel équilibré : %s\n\n",
            ifelse(n_obs == n_attend, "OUI", "NON")))

cat("Observations par pays :\n")
print(table(data$country))

cat("\nValeurs manquantes par variable :\n")
print(colSums(is.na(data[, var_quan])))

# Signalement des NA éventuels
na_detail <- data %>%
  filter(if_any(all_of(var_quan), is.na)) %>%
  select(COUNTRY_NAME, YEAR, all_of(var_quan))

if (nrow(na_detail) > 0) {
  cat("\n⚠ Observations avec valeurs manquantes :\n")
  print(na_detail)
} else {
  cat("\n✓ Aucune valeur manquante — panel complet.\n")
}

# ============================================================
# ---- 5. STATISTIQUES DESCRIPTIVES ----
# ============================================================
cat("\n=== Statistiques descriptives des variables ===\n")

stats_desc <- do.call(rbind, lapply(var_quan, function(v) {
  x <- data[[v]]
  n <- sum(!is.na(x))
  data.frame(
    Variable  = var_labels[v],
    N         = n,
    Manquants = sum(is.na(x)),
    Minimum   = round(min(x,   na.rm = TRUE), 2),
    Q1        = round(quantile(x, 0.25, na.rm = TRUE), 2),
    Médiane   = round(median(x, na.rm = TRUE), 2),
    Moyenne   = round(mean(x,   na.rm = TRUE), 2),
    Q3        = round(quantile(x, 0.75, na.rm = TRUE), 2),
    Maximum   = round(max(x,   na.rm = TRUE), 2),
    Éc_type   = round(sd(x,    na.rm = TRUE), 2),
    CV_pct    = round(sd(x, na.rm = TRUE) / mean(x, na.rm = TRUE) * 100, 1),
    Skewness  = round((sum((x - mean(x, na.rm=TRUE))^3, na.rm=TRUE)/n) /
                        sd(x, na.rm=TRUE)^3, 3),
    Kurtosis  = round((sum((x - mean(x, na.rm=TRUE))^4, na.rm=TRUE)/n) /
                        sd(x, na.rm=TRUE)^4 - 3, 3),
    row.names = NULL
  )
}))

print(stats_desc, row.names = FALSE)

# Stats par pays
cat("\n=== Statistiques descriptives par pays ===\n")
stats_pays <- data %>%
  group_by(country) %>%
  summarise(across(all_of(var_quan),
                   list(moy = ~round(mean(.x, na.rm=TRUE), 1),
                        sd  = ~round(sd(.x,   na.rm=TRUE), 1)),
                   .names = "{.col}_{.fn}"),
            .groups = "drop")
print(stats_pays)

# Évolution annuelle
cat("\n=== Évolution annuelle — Moyennes UEMOA ===\n")
stats_annee <- data %>%
  group_by(year) %>%
  summarise(across(all_of(var_quan),
                   ~round(mean(.x, na.rm=TRUE), 1),
                   .names = "{.col}_moy"),
            .groups = "drop")
print(stats_annee)

# ============================================================
# ---- 6. GRAPHIQUES DESCRIPTIFS ----
# ============================================================

# 6a. Boxplots par variable
df_long <- pivot_longer(
  data[, c("country", "year", var_quan)],
  cols      = all_of(var_quan),
  names_to  = "variable",
  values_to = "valeur"
)
df_long$variable <- factor(df_long$variable,
                           levels = var_quan,
                           labels = unname(var_labels[var_quan]))

p_boxplot_var <- ggplot(df_long, aes(x = variable, y = valeur, fill = variable)) +
  geom_boxplot(alpha = 0.80, outlier.color = COLOR_ACCENT,
               outlier.size = 2.2, width = 0.55, show.legend = FALSE) +
  geom_jitter(width = 0.15, alpha = 0.18, color = "grey40", size = 1) +
  stat_summary(fun = mean, geom = "point",
               shape = 23, size = 3.5, fill = "white", color = COLOR_TEXT) +
  scale_fill_manual(values = c("#2E86C1","#117A65","#E74C3C","#8E44AD")) +
  scale_y_continuous(labels = label_number(suffix = "%")) +
  labs(title    = "Distribution des taux de vaccination — UEMOA 2000–2022",
       subtitle = "◆ = moyenne  |  trait central = médiane",
       x        = NULL,
       y        = "Taux de vaccination (%)",
       caption  = "Source : Banque mondiale — WDI, Panel UEMOA 2000–2022") +
  theme_uemoa()

print(p_boxplot_var)
ggsave(file.path(dir_graphs, "00a_boxplots_variables.png"),
       plot = p_boxplot_var, width = 10, height = 6, dpi = 300, bg = "white")

# 6b. Boxplots par pays (facettes)
p_boxplot_pays <- ggplot(df_long, aes(x = country, y = valeur, fill = country)) +
  geom_boxplot(alpha = 0.75, outlier.color = COLOR_ACCENT,
               outlier.size = 1.5, width = 0.6, show.legend = FALSE) +
  facet_wrap(~ variable, scales = "free_y", ncol = 2) +
  scale_fill_brewer(palette = "Set2") +
  scale_y_continuous(labels = label_number(suffix = "%")) +
  labs(title    = "Distribution par pays et par vaccin — UEMOA 2000–2022",
       subtitle = "Variation intra-pays sur la période 2000–2022",
       x        = NULL,
       y        = "Taux de vaccination (%)",
       caption  = "Source : Banque mondiale — WDI, Panel UEMOA 2000–2022") +
  theme_uemoa(11) +
  theme(axis.text.x      = element_text(angle = 35, hjust = 1, size = 9),
        strip.text       = element_text(face = "bold", size = 11),
        strip.background = element_rect(fill = "#EAF2F8", color = NA))

print(p_boxplot_pays)
ggsave(file.path(dir_graphs, "00b_boxplots_pays.png"),
       plot = p_boxplot_pays, width = 12, height = 8, dpi = 300, bg = "white")

# 6c. Séries temporelles
p_serie <- ggplot(
  stats_annee %>%
    pivot_longer(-year, names_to = "variable", values_to = "valeur") %>%
    mutate(variable = gsub("_moy","", variable),
           variable = factor(variable, levels = var_quan,
                             labels = unname(var_labels[var_quan]))),
  aes(x = year, y = valeur, color = variable)) +
  geom_line(linewidth = 1.1, alpha = 0.85) +
  geom_point(size = 2.2, alpha = 0.9) +
  scale_color_manual(values = c("#2E86C1","#117A65","#E74C3C","#8E44AD"),
                     name = "Vaccin") +
  scale_x_continuous(breaks = seq(2000, 2022, 2)) +
  scale_y_continuous(limits = c(40, 100),
                     labels = label_number(suffix = "%")) +
  labs(title    = "Évolution des taux de vaccination moyens — UEMOA",
       subtitle = "Moyenne des 8 pays membres, 2000–2022",
       x        = "Année",
       y        = "Taux moyen de vaccination (%)",
       caption  = "Source : Banque mondiale — WDI, Panel UEMOA 2000–2022") +
  theme_uemoa()

print(p_serie)
ggsave(file.path(dir_graphs, "00c_serie_temporelle.png"),
       plot = p_serie, width = 11, height = 6, dpi = 300, bg = "white")

cat("\n=== Graphiques descriptifs exportés (00a, 00b, 00c) ===\n")

# ============================================================
# ---- 7. HISTOGRAMMES DONNÉES BRUTES ----
# ============================================================
hist_list <- lapply(var_quan, function(v) {
  df_v <- data.frame(x = data[[v]])
  xseq <- seq(min(df_v$x, na.rm = TRUE), max(df_v$x, na.rm = TRUE),
              length.out = 300)
  norm_df <- data.frame(
    x = xseq,
    y = dnorm(xseq, mean(df_v$x, na.rm = TRUE), sd(df_v$x, na.rm = TRUE))
  )
  ggplot(df_v, aes(x = x)) +
    geom_histogram(aes(y = after_stat(density)), bins = 20,
                   fill = "#2E86C1", color = "white", alpha = 0.85) +
    geom_line(data = norm_df, aes(x = x, y = y),
              color = COLOR_ACCENT, linewidth = 1.2, linetype = "dashed") +
    labs(title = var_labels[v], x = "Valeur (%)", y = "Densité") +
    theme_uemoa(10)
})

p_hist_brut <- grid.arrange(
  grobs = hist_list, ncol = 2,
  top = grid::textGrob(
    "Distributions des variables (données brutes)",
    gp = grid::gpar(fontsize = 15, fontface = "bold", col = COLOR_TEXT)
  )
)
ggsave(file.path(dir_graphs, "01_histogrammes_bruts.png"),
       plot = p_hist_brut, width = 10, height = 7, dpi = 300, bg = "white")

# Tests Shapiro-Wilk bruts
cat("\n=== Tests de Shapiro-Wilk (données brutes) ===\n")
for (v in var_quan) {
  x    <- na.omit(data[[v]])
  sw   <- shapiro.test(x)
  skew <- (sum((x - mean(x))^3) / length(x)) / sd(x)^3
  cat(sprintf("%-10s : W = %.4f, p = %.4f, skewness = %+.3f  %s\n",
              v, sw$statistic, sw$p.value, skew,
              ifelse(sw$p.value < 0.05, "-> NON NORMALE", "-> normale")))
}

# ============================================================
# ---- 8. SCATTER PLOTS BIVARIÉS ----
# ============================================================
paires          <- combn(var_quan, 2, simplify = FALSE)
couleurs_droite <- c("#E74C3C","#2E86C1","#117A65","#8E44AD","#E67E22","#16A085")

scatter_list <- lapply(seq_along(paires), function(i) {
  vx  <- paires[[i]][1]; vy <- paires[[i]][2]
  r   <- round(cor(data[[vx]], data[[vy]], use = "complete.obs"), 3)
  col <- couleurs_droite[i]
  ggplot(data, aes(x = .data[[vx]], y = .data[[vy]])) +
    geom_point(color = "grey35", fill = "grey55", shape = 21,
               size = 2.2, alpha = 0.70, stroke = 0.25) +
    geom_smooth(method = "lm", se = TRUE, color = col, fill = "grey85",
                linewidth = 1.6, alpha = 0.20) +
    labs(title    = paste(vx, "vs", vy),
         subtitle = paste0("r = ", r),
         x = var_labels[vx], y = var_labels[vy]) +
    theme_classic(base_size = 11) +
    theme(plot.title       = element_text(face = "bold", size = 12,
                                          color = COLOR_TEXT, hjust = 0.5),
          plot.subtitle    = element_text(size = 10, color = "grey50", hjust = 0.5),
          axis.title       = element_text(size = 10, color = COLOR_TEXT, face = "bold"),
          axis.text        = element_text(size = 9, color = "grey40"),
          panel.grid.major = element_line(color = COLOR_GRID, linewidth = 0.35),
          panel.grid.minor = element_blank(),
          plot.background  = element_rect(fill = "white", color = NA),
          plot.margin      = margin(10, 12, 8, 12))
})

p_scatter_grid <- grid.arrange(
  grobs  = scatter_list, ncol = 3, nrow = 2,
  top    = grid::textGrob("Corrélations bivariées — Taux de vaccination UEMOA",
                          gp = grid::gpar(fontsize = 15, fontface = "bold",
                                          col = COLOR_TEXT)),
  bottom = grid::textGrob("Source : Banque mondiale WDI 2000–2022  |  OLS + IC 95%",
                          gp = grid::gpar(fontsize = 9, col = "grey60"))
)
ggsave(file.path(dir_graphs, "02_scatter_bivaries_complet.png"),
       plot = p_scatter_grid, width = 14, height = 9, dpi = 300, bg = "white")

for (i in seq_along(paires)) {
  ggsave(file.path(dir_graphs, paste0("02b_scatter_", paires[[i]][1],
                                      "_vs_", paires[[i]][2], ".png")),
         plot = scatter_list[[i]], width = 7, height = 5, dpi = 300, bg = "white")
}

# ============================================================
# ---- 9. TRANSFORMATION NORMAL SCORE (BLOM) ----
# ============================================================
normal_score_blom <- function(x) {
  rang <- rank(x, ties.method = "average")
  qnorm((rang - 3/8) / (length(x) + 1/4))
}

data_trans <- data
for (v in var_quan) data_trans[[v]] <- normal_score_blom(data[[v]])

# Histogrammes après transformation
hist_trans_list <- lapply(var_quan, function(v) {
  df_v <- data.frame(x = data_trans[[v]])
  xseq <- seq(min(df_v$x, na.rm = TRUE), max(df_v$x, na.rm = TRUE),
              length.out = 300)
  norm_df <- data.frame(
    x = xseq,
    y = dnorm(xseq, mean(df_v$x, na.rm = TRUE), sd(df_v$x, na.rm = TRUE))
  )
  ggplot(df_v, aes(x = x)) +
    geom_histogram(aes(y = after_stat(density)), bins = 20,
                   fill = "#1E8449", color = "white", alpha = 0.85) +
    geom_line(data = norm_df, aes(x = x, y = y),
              color = COLOR_ACCENT, linewidth = 1.2, linetype = "dashed") +
    labs(title = var_labels[v], x = "Score normal", y = "Densité") +
    theme_uemoa(10)
})

p_hist_trans <- grid.arrange(
  grobs = hist_trans_list, ncol = 2,
  top   = grid::textGrob("Distributions après Normal Score (Blom)",
                         gp = grid::gpar(fontsize = 15, fontface = "bold",
                                         col = COLOR_TEXT))
)
ggsave(file.path(dir_graphs, "03_histogrammes_blom.png"),
       plot = p_hist_trans, width = 10, height = 7, dpi = 300, bg = "white")

# QQ-plots
qq_list <- lapply(var_quan, function(v) {
  ggplot(data.frame(sample = data_trans[[v]]), aes(sample = sample)) +
    stat_qq(color = "#2E86C1", alpha = 0.7, size = 2) +
    stat_qq_line(color = COLOR_ACCENT, linewidth = 1.1, linetype = "dashed") +
    labs(title = var_labels[v],
         x = "Quantiles théoriques", y = "Quantiles observés") +
    theme_uemoa(10)
})
p_qq <- grid.arrange(grobs = qq_list, ncol = 2,
                     top = grid::textGrob("QQ-plots — Vérification de la normalité",
                                          gp = grid::gpar(fontsize = 15,
                                                          fontface = "bold",
                                                          col = COLOR_TEXT)))
ggsave(file.path(dir_graphs, "04_qqplots.png"),
       plot = p_qq, width = 10, height = 7, dpi = 300, bg = "white")

cat("\n=== Tests de Shapiro-Wilk (après Normal Score Blom) ===\n")
for (v in var_quan) {
  x    <- data_trans[[v]]
  sw   <- shapiro.test(x)
  skew <- (sum((x - mean(x))^3) / length(x)) / sd(x)^3
  cat(sprintf("%-10s : W = %.4f, p = %.4f, skewness = %+.3f  %s\n",
              v, sw$statistic, sw$p.value, skew,
              ifelse(sw$p.value < 0.05, "-> NON NORMALE", "-> normale")))
}

# ============================================================
# ---- 10. CENTRAGE-RÉDUCTION ----
# ============================================================
data_cr <- data_trans
cat("\n=== Vérification centrage-réduction ===\n")
for (v in var_quan) {
  data_cr[[v]] <- scale(data_trans[[v]], center = TRUE, scale = TRUE)[, 1]
  cat(sprintf("%-10s : moy = %.6f | sd = %.6f\n",
              v, mean(data_cr[[v]], na.rm = TRUE),
              sd(data_cr[[v]], na.rm = TRUE)))
}
cat("-> Toutes les variables : moyenne ≈ 0 et écart-type = 1\n")

# ============================================================
# ---- 11. MATRICE DE CORRÉLATION ----
# ============================================================
panel_data <- data_cr %>% select(country, year, all_of(var_quan))

cat("\n=== Matrice de corrélation (données transformées) ===\n")
mat_cor <- cor(panel_data[, var_quan], use = "complete.obs")
colnames(mat_cor) <- rownames(mat_cor) <- tolower(var_quan)
print(round(mat_cor, 3))

pal_cor   <- colorRampPalette(c("#FFFFFF","#AED6F1","#2E86C1","#1B3B6F"))(200)
ordre_vars <- c("pol3", "measles", "bcg", "dpt")
mat_cor_ord <- mat_cor[ordre_vars, ordre_vars]

png(file.path(dir_graphs, "05_matrice_correlation.png"),
    width = 900, height = 800, res = 150, bg = "white")
corrplot(mat_cor_ord, method = "color", type = "upper",
         addCoef.col = "black", tl.col = "black", tl.srt = 45, tl.cex = 1.2,
         number.cex = 1.1, cl.cex = 0.9, col = pal_cor,
         diag = TRUE, outline = FALSE, mar = c(0, 0, 2, 0))
dev.off()

# ============================================================
# ---- 12. ACP PANEL COMPLET ----
# ============================================================
res_acp_panel <- PCA(panel_data[, var_quan], scale.unit = FALSE, graph = FALSE)
pct1 <- round(res_acp_panel$eig[1, 2], 1)
pct2 <- round(res_acp_panel$eig[2, 2], 1)

cat("\n=== Valeurs propres et variance expliquée ===\n")
print(round(res_acp_panel$eig, 3))

# Test de sphéricité de Bartlett & KMO (via psych si disponible)
if (requireNamespace("psych", quietly = TRUE)) {
  library(psych)
  cat("\n=== Test KMO (adéquation de l'échantillon) ===\n")
  kmo_res <- KMO(panel_data[, var_quan])
  cat(sprintf("KMO global : %.3f\n", kmo_res$MSA))
  cat("KMO par variable :\n")
  print(round(kmo_res$MSAi, 3))
  cat("\n=== Test de sphéricité de Bartlett ===\n")
  bart_res <- cortest.bartlett(cor(panel_data[, var_quan]),
                               n = nrow(panel_data))
  cat(sprintf("Chi² = %.2f, df = %d, p = %.6f\n",
              bart_res$chisq, bart_res$df, bart_res$p.value))
}

# ---- Éboulis ----
p_eboulis <- fviz_eig(
  res_acp_panel, addlabels = TRUE, ylim = c(0, 100),
  barfill = "#2E86C1", barcolor = "white", linecolor = COLOR_ACCENT
) +
  labs(title    = "Éboulis des valeurs propres",
       subtitle = "% de variance expliquée par dimension",
       x = "Dimensions", y = "Pourcentage de variance (%)") +
  theme_classic(base_size = 13) +
  theme(plot.title       = element_text(face = "bold", hjust = 0.5,
                                        size = 15, color = COLOR_TEXT),
        plot.subtitle    = element_text(hjust = 0.5, color = "grey50"),
        axis.title       = element_text(face = "bold", color = COLOR_TEXT),
        axis.text        = element_text(color = "grey40"),
        panel.grid.major = element_line(color = COLOR_GRID, linewidth = 0.4),
        plot.background  = element_rect(fill = "white", color = NA),
        plot.margin      = margin(20, 20, 15, 20))
print(p_eboulis)
ggsave(file.path(dir_graphs, "06_eboulis.png"),
       plot = p_eboulis, width = 8, height = 6, dpi = 300, bg = "white")

# ---- Cercle des corrélations ----
coord_var       <- as.data.frame(res_acp_panel$var$cor)
coord_var$label <- rownames(coord_var)
coord_var$contrib <- res_acp_panel$var$contrib[, 1]
circle_df <- data.frame(
  x = cos(seq(0, 2 * pi, length.out = 500)),
  y = sin(seq(0, 2 * pi, length.out = 500))
)

p_cercle <- ggplot() +
  geom_path(data = circle_df, aes(x, y),
            color = "grey50", linewidth = 0.7) +
  geom_hline(yintercept = 0, color = "grey40", linewidth = 0.4, linetype = "dashed") +
  geom_vline(xintercept = 0, color = "grey40", linewidth = 0.4, linetype = "dashed") +
  geom_segment(data = coord_var,
               aes(x = 0, y = 0, xend = Dim.1, yend = Dim.2, color = contrib),
               arrow = arrow(length = unit(0.3, "cm"), type = "closed"),
               linewidth = 1.2) +
  scale_color_gradient(low = COLOR_VAR1, high = COLOR_VAR3,
                       name = "Contribution (%)") +
  geom_label_repel(data = coord_var,
                   aes(x = Dim.1, y = Dim.2, label = label),
                   fill = "white", fontface = "bold", size = 4.5,
                   box.padding = 0.5, segment.color = "grey60",
                   segment.size = 0.3) +
  scale_x_continuous(limits = c(-1.15, 1.15), breaks = c(-1, -0.5, 0, 0.5, 1)) +
  scale_y_continuous(limits = c(-1.15, 1.15), breaks = c(-1, -0.5, 0, 0.5, 1)) +
  coord_equal() +
  labs(title    = "Cercle des corrélations — Variables",
       subtitle = paste0("Dim 1 (", pct1, "%)  |  Dim 2 (", pct2, "%)"),
       x        = paste0("Dim 1 (", pct1, "%)"),
       y        = paste0("Dim 2 (", pct2, "%)"),
       caption  = "Couleur = contribution à la formation des axes") +
  theme_classic(base_size = 13) +
  theme(plot.title       = element_text(face = "bold", hjust = 0.5,
                                        size = 15, color = COLOR_TEXT),
        plot.subtitle    = element_text(hjust = 0.5, color = "grey50"),
        plot.caption     = element_text(color = "grey60", size = 9, hjust = 1),
        axis.title       = element_text(face = "bold", color = COLOR_TEXT),
        axis.text        = element_text(color = "grey40"),
        panel.grid.major = element_line(color = COLOR_GRID, linewidth = 0.4),
        panel.grid.minor = element_blank(),
        plot.background  = element_rect(fill = "white", color = NA),
        legend.position  = "right",
        plot.margin      = margin(20, 20, 15, 20))
print(p_cercle)
ggsave(file.path(dir_graphs, "07_cercle_correlations.png"),
       plot = p_cercle, width = 7, height = 7, dpi = 300, bg = "white")

# ---- Contributions variables Dim 1 & 2 ----
cat("\n=== Contributions des variables aux axes ===\n")
cat("Axe 1 :\n"); print(sort(round(res_acp_panel$var$contrib[, 1], 2), decreasing = TRUE))
cat("Axe 2 :\n"); print(sort(round(res_acp_panel$var$contrib[, 2], 2), decreasing = TRUE))

p_contrib_dim1 <- fviz_contrib(res_acp_panel, choice = "var", axes = 1,
                               fill = "#2E86C1", color = "white") +
  labs(title = "Contributions des variables — Dim 1",
       subtitle = paste0("Variance expliquée : ", pct1, "%"),
       x = NULL, y = "Contribution (%)") +
  theme_classic(base_size = 13) +
  theme(plot.title         = element_text(face = "bold", hjust = 0.5,
                                          size = 14, color = COLOR_TEXT),
        plot.subtitle      = element_text(hjust = 0.5, color = "grey50"),
        axis.text.x        = element_text(angle = 30, hjust = 1, color = "grey40"),
        axis.text.y        = element_text(color = "grey40"),
        panel.grid.major.y = element_line(color = COLOR_GRID, linewidth = 0.4),
        panel.grid.major.x = element_blank(),
        plot.background    = element_rect(fill = "white", color = NA),
        plot.margin        = margin(20, 20, 15, 20))
print(p_contrib_dim1)
ggsave(file.path(dir_graphs, "08_contrib_variables_dim1.png"),
       plot = p_contrib_dim1, width = 7, height = 5, dpi = 300, bg = "white")

p_contrib_dim2 <- fviz_contrib(res_acp_panel, choice = "var", axes = 2,
                               fill = "#117A65", color = "white") +
  labs(title = "Contributions des variables — Dim 2",
       subtitle = paste0("Variance expliquée : ", pct2, "%"),
       x = NULL, y = "Contribution (%)") +
  theme_classic(base_size = 13) +
  theme(plot.title         = element_text(face = "bold", hjust = 0.5,
                                          size = 14, color = COLOR_TEXT),
        plot.subtitle      = element_text(hjust = 0.5, color = "grey50"),
        axis.text.x        = element_text(angle = 30, hjust = 1, color = "grey40"),
        axis.text.y        = element_text(color = "grey40"),
        panel.grid.major.y = element_line(color = COLOR_GRID, linewidth = 0.4),
        panel.grid.major.x = element_blank(),
        plot.background    = element_rect(fill = "white", color = NA),
        plot.margin        = margin(20, 20, 15, 20))
print(p_contrib_dim2)
ggsave(file.path(dir_graphs, "09_contrib_variables_dim2.png"),
       plot = p_contrib_dim2, width = 7, height = 5, dpi = 300, bg = "white")

# ---- Qualité de représentation cos² ----
cat("\n=== Qualité de représentation cos² ===\n")
print(round(res_acp_panel$var$cos2, 3))

p_cos2 <- fviz_cos2(res_acp_panel, choice = "var", axes = 1:2,
                    fill = COLOR_ACCENT, color = "white") +
  labs(title = "Qualité de représentation (cos²) — Plan Dim1-Dim2",
       subtitle = "Sur le plan Dim 1 – Dim 2", x = NULL, y = "cos²") +
  theme_classic(base_size = 13) +
  theme(plot.title         = element_text(face = "bold", hjust = 0.5,
                                          size = 14, color = COLOR_TEXT),
        plot.subtitle      = element_text(hjust = 0.5, color = "grey50"),
        axis.text.x        = element_text(angle = 30, hjust = 1, color = "grey40"),
        axis.text.y        = element_text(color = "grey40"),
        panel.grid.major.y = element_line(color = COLOR_GRID, linewidth = 0.4),
        panel.grid.major.x = element_blank(),
        plot.background    = element_rect(fill = "white", color = NA),
        plot.margin        = margin(20, 20, 15, 20))
print(p_cos2)
ggsave(file.path(dir_graphs, "10_cos2_variables.png"),
       plot = p_cos2, width = 7, height = 5, dpi = 300, bg = "white")

# cos² par pays (barycentres)
cos2_ind_all <- as.data.frame(res_acp_panel$ind$cos2)
cos2_ind_all$country <- panel_data$country

cos2_pays_df <- cos2_ind_all %>%
  group_by(country) %>%
  summarise(cos2_dim1 = round(mean(Dim.1), 3),
            cos2_dim2 = round(mean(Dim.2), 3),
            cos2_12   = round(mean(Dim.1) + mean(Dim.2), 3),
            .groups = "drop") %>%
  arrange(desc(cos2_12))

cat("\ncos²_12 moyen par pays (plan Dim1-Dim2) :\n")
print(cos2_pays_df)

p_cos2_12 <- ggplot(cos2_pays_df,
                    aes(x = reorder(country, cos2_12), y = cos2_12)) +
  geom_col(aes(fill = cos2_12), width = 0.6, show.legend = FALSE) +
  geom_hline(yintercept = 0.5, linetype = "dashed",
             color = COLOR_ACCENT, linewidth = 0.9) +
  geom_text(aes(label = round(cos2_12, 2)), hjust = -0.2,
            size = 4, color = COLOR_TEXT, fontface = "bold") +
  scale_fill_gradient(low = "#AED6F1", high = "#1B4F72") +
  scale_y_continuous(limits = c(0, 1.2), expand = c(0, 0)) +
  coord_flip() +
  annotate("text", x = 0.65, y = 0.53,
           label = "seuil = 0.5", color = COLOR_ACCENT,
           size = 3.5, hjust = 0, fontface = "italic") +
  labs(title    = "Qualité de représentation sur le plan Dim1–Dim2 (cos²₁₂)",
       subtitle = "cos²₁₂ > 0.5 → pays bien représenté",
       x = NULL, y = "cos²₁₂ moyen",
       caption = "Source : Banque mondiale — WDI, Panel UEMOA 2000–2022") +
  theme_uemoa() +
  theme(panel.grid.major.y = element_blank())
print(p_cos2_12)
ggsave(file.path(dir_graphs, "10d_cos2_12_plan_factoriel.png"),
       plot = p_cos2_12, width = 8, height = 5, dpi = 300, bg = "white")

# ---- Biplot ----
p_biplot <- fviz_pca_biplot(
  res_acp_panel, repel = TRUE, col.var = COLOR_ACCENT,
  col.ind = "grey40", alpha.ind = 0.5, alpha.var = 0.9,
  label = "var", title = "Biplot — Individus et variables"
) +
  labs(subtitle = "Variables en rouge | Individus en gris",
       caption  = "Source : Banque mondiale WDI — Panel UEMOA 2000–2022") +
  theme_classic(base_size = 13) +
  theme(plot.title       = element_text(face = "bold", hjust = 0.5,
                                        size = 15, color = COLOR_TEXT),
        plot.subtitle    = element_text(hjust = 0.5, color = "grey50"),
        plot.caption     = element_text(color = "grey60", size = 9),
        axis.title       = element_text(face = "bold", color = COLOR_TEXT),
        axis.text        = element_text(color = "grey40"),
        panel.grid.major = element_line(color = COLOR_GRID, linewidth = 0.4),
        plot.background  = element_rect(fill = "white", color = NA),
        plot.margin      = margin(20, 20, 15, 20))
print(p_biplot)
ggsave(file.path(dir_graphs, "12_biplot_individus_variables.png"),
       plot = p_biplot, width = 9, height = 7, dpi = 300, bg = "white")

# ---- Barycentres pays ----
coord_panel         <- as.data.frame(res_acp_panel$ind$coord)
coord_panel$country <- panel_data$country
coord_panel$year    <- panel_data$year

coord_pays <- coord_panel %>%
  group_by(country) %>%
  summarise(Dim.1 = mean(Dim.1), Dim.2 = mean(Dim.2), .groups = "drop")

p_bary <- ggplot(coord_panel, aes(x = Dim.1, y = Dim.2)) +
  geom_point(alpha = 0.20, color = "grey70", size = 1.8) +
  geom_hline(yintercept = 0, linetype = "dashed",
             color = "grey60", linewidth = 0.5) +
  geom_vline(xintercept = 0, linetype = "dashed",
             color = "grey60", linewidth = 0.5) +
  geom_point(data = coord_pays, color = COLOR_PAYS, size = 4.5, shape = 18) +
  geom_label_repel(data = coord_pays, aes(label = country),
                   color = COLOR_PAYS, fill = "white", fontface = "bold",
                   size = 3.8, box.padding = 0.45,
                   segment.color = "grey60", segment.size = 0.4) +
  labs(title    = "Plan factoriel — Barycentres par pays",
       subtitle = "Points gris = observations  |  ◆ = moyennes pays",
       x        = paste0("Dim 1 (", pct1, "%)"),
       y        = paste0("Dim 2 (", pct2, "%)"),
       caption  = "Source : Banque mondiale WDI — Panel UEMOA 2000–2022") +
  theme_uemoa()
print(p_bary)
ggsave(file.path(dir_graphs, "13_barycentres_pays.png"),
       plot = p_bary, width = 8, height = 6, dpi = 300, bg = "white")

# ---- Trajectoire temporelle ----
coord_annee <- coord_panel %>%
  group_by(year) %>%
  summarise(Dim.1 = mean(Dim.1), Dim.2 = mean(Dim.2), .groups = "drop") %>%
  arrange(year)

p_traj <- ggplot(coord_panel, aes(x = Dim.1, y = Dim.2)) +
  geom_point(alpha = 0.18, color = "grey70", size = 1.5) +
  geom_hline(yintercept = 0, linetype = "dashed",
             color = "grey60", linewidth = 0.5) +
  geom_vline(xintercept = 0, linetype = "dashed",
             color = "grey60", linewidth = 0.5) +
  geom_path(data = coord_annee, color = COLOR_ANNEE,
            linewidth = 0.9, alpha = 0.6) +
  geom_point(data = coord_annee, aes(color = year), size = 3.5) +
  scale_color_gradient(low = "#A9DFBF", high = "#117A65", name = "Année") +
  geom_label_repel(data = coord_annee, aes(label = year),
                   color = COLOR_ANNEE, fill = "white", size = 3,
                   box.padding = 0.3,
                   segment.color = "grey70", segment.size = 0.3) +
  labs(title    = "Plan factoriel — Trajectoire temporelle (2000–2022)",
       subtitle = "Barycentres annuels reliés chronologiquement",
       x        = paste0("Dim 1 (", pct1, "%)"),
       y        = paste0("Dim 2 (", pct2, "%)"),
       caption  = "Source : Banque mondiale WDI — Panel UEMOA 2000–2022") +
  theme_uemoa()
print(p_traj)
ggsave(file.path(dir_graphs, "14_trajectoire_temporelle.png"),
       plot = p_traj, width = 8, height = 6, dpi = 300, bg = "white")

# ============================================================
# ---- 13. INDICE COMPOSITE D'IMMUNISATION ----
# ============================================================
cat("\n=== Construction de l'indice composite ===\n")

score_brut <- res_acp_panel$ind$coord[, 1]
indice     <- round((score_brut - min(score_brut)) /
                      (max(score_brut) - min(score_brut)) * 100, 4)
panel_data$indice_immunite <- indice

# Indice moyen par pays
indices_pays <- panel_data %>%
  group_by(country) %>%
  summarise(indice_moyen = round(mean(indice_immunite), 2),
            indice_min   = round(min(indice_immunite),  2),
            indice_max   = round(max(indice_immunite),  2),
            .groups = "drop") %>%
  arrange(desc(indice_moyen))

cat("\n=== Indice composite moyen par pays ===\n")
print(indices_pays)

# Évolution de l'indice dans le temps
indice_annuel <- panel_data %>%
  group_by(year) %>%
  summarise(indice_uemoa = round(mean(indice_immunite), 2), .groups = "drop")


p_indice <- ggplot(indices_pays,
                   aes(x = reorder(country, indice_moyen), y = indice_moyen)) +
  geom_col(aes(fill = indice_moyen), width = 0.65, show.legend = FALSE) +
  scale_fill_gradient(low = "#AED6F1", high = "#1B4F72") +
  scale_y_continuous(limits = c(0, 105), expand = c(0, 0),
                     breaks = seq(0, 100, 20)) +
  coord_flip() +
  labs(title    = "Indice composite d'immunisation par pays",
       subtitle = "Score moyen 2000-2022, normalise 0-100 (Dim 1 ACP)",
       x        = NULL,
       y        = "Indice (0-100)",
       caption  = "Source : Banque mondiale WDI - calcul ACP") +
  theme_uemoa() +
  theme(panel.grid.major.y = element_blank(),
        axis.text.y = element_text(size = 11, face = "bold", color = COLOR_TEXT))
print(p_indice)
ggsave(file.path(dir_graphs, "16_indice_composite.png"),
       plot = p_indice, width = 8, height = 6, dpi = 300, bg = "white")

# Évolution temporelle de l'indice par pays
p_indice_traj <- ggplot(panel_data,
                        aes(x = year, y = indice_immunite,
                            color = country, group = country)) +
  geom_line(linewidth = 1.0, alpha = 0.85) +
  geom_point(size = 1.8, alpha = 0.80) +
  scale_color_brewer(palette = "Set2", name = "Pays") +
  scale_x_continuous(breaks = seq(2000, 2022, 4)) +
  scale_y_continuous(limits = c(0, 100),
                     labels = label_number(suffix = " pts")) +
  labs(title    = "Évolution de l'indice d'immunisation par pays",
       subtitle = "Indice normalisé 0–100, basé sur la 1ère composante principale",
       x        = "Année",
       y        = "Indice composite d'immunisation",
       caption  = "Source : Banque mondiale WDI — Panel UEMOA 2000–2022") +
  theme_uemoa()
print(p_indice_traj)
ggsave(file.path(dir_graphs, "17_trajectoire_indice_pays.png"),
       plot = p_indice_traj, width = 11, height = 6, dpi = 300, bg = "white")

# ============================================================
# ---- 14. LABELLISATION DES FICHIERS DE SORTIE ----
# ============================================================

# Labellisation de panel_data (données transformées + indice)
var_label(panel_data$country)          <- "Code ISO3 du pays"
var_label(panel_data$year)             <- "Année"
var_label(panel_data$pol3)             <- "Score Blom centré-réduit — Polio"
var_label(panel_data$measles)          <- "Score Blom centré-réduit — Rougeole"
var_label(panel_data$BCG)              <- "Score Blom centré-réduit — BCG"
var_label(panel_data$DPT)              <- "Score Blom centré-réduit — DPT"
var_label(panel_data$indice_immunite)  <- "Indice composite d'immunisation (0-100, ACP Dim1)"

# Labellisation de indices_pays
var_label(indices_pays$country)       <- "Code ISO3 du pays"
var_label(indices_pays$indice_moyen)  <- "Indice composite moyen sur 2000-2022"
var_label(indices_pays$indice_min)    <- "Indice composite minimum sur la période"
var_label(indices_pays$indice_max)    <- "Indice composite maximum sur la période"

# ============================================================
# ---- 15. EXPORT STATA (.dta) ----
# ============================================================
cat("\n=== Export des fichiers Stata (.dta) ===\n")

# 1. Données brutes originales (téléchargées WB)
write_dta(data,
          file.path(dir_data, "taux_immunite_brut.dta"),
          version = 14)
cat("✓ taux_immunite_brut.dta\n")

# 2. Données transformées (Normal Score Blom + centrage-réduction)
data_cr_export <- data_cr %>% select(country, year, all_of(var_quan))
var_label(data_cr_export$country) <- "Code ISO3 du pays"
var_label(data_cr_export$year)    <- "Année"
for (v in var_quan) var_label(data_cr_export[[v]]) <- paste("Score Blom CR —", v)
write_dta(data_cr_export,
          file.path(dir_data, "taux_immunite_transforme.dta"),
          version = 14)
cat("✓ taux_immunite_transforme.dta\n")

# 3. Panel complet avec indice composite (FICHIER PRINCIPAL)
write_dta(panel_data,
          file.path(dir_data, "taux_immunite_panel_indice.dta"),
          version = 14)
cat("✓ taux_immunite_panel_indice.dta  [PANEL PRINCIPAL]\n")

# 4. Indice agrégé par pays
write_dta(indices_pays,
          file.path(dir_data, "indice_composite_pays.dta"),
          version = 14)
cat("✓ indice_composite_pays.dta\n")

# 5. Scores ACP complets (toutes les composantes)
scores_acp <- as.data.frame(res_acp_panel$ind$coord)
scores_acp$country <- panel_data$country
scores_acp$year    <- panel_data$year
scores_acp$indice_immunite <- panel_data$indice_immunite

# Renommer Dim.1 → dim1, etc. (le point "." est illégal dans les noms Stata)
names(scores_acp) <- gsub(".", "", tolower(names(scores_acp)), fixed = TRUE)
# Résultat : dim1, dim2, dim3, dim4, country, year, indice_immunite

# Labellisation (noms corrigés)
var_label(scores_acp$dim1) <- "Score ACP — 1ère composante principale"
var_label(scores_acp$dim2) <- "Score ACP — 2ème composante principale"
var_label(scores_acp$dim3) <- "Score ACP — 3ème composante principale"
var_label(scores_acp$dim4) <- "Score ACP — 4ème composante principale"
var_label(scores_acp$indice_immunite) <- "Indice composite normalisé 0-100 (Dim1)"

write_dta(scores_acp,
          file.path(dir_data, "scores_acp_complets.dta"),
          version = 14)
cat("✓ scores_acp_complets.dta\n")

# Export Excel synthétique (bonus)
wb_excel <- createWorkbook()

addWorksheet(wb_excel, "Données brutes")
writeData(wb_excel, "Données brutes", data %>%
            select(YEAR, COUNTRY_CODE, COUNTRY_NAME, pol3, measles, BCG, DPT))

addWorksheet(wb_excel, "Statistiques descriptives")
writeData(wb_excel, "Statistiques descriptives", stats_desc)

addWorksheet(wb_excel, "Indice par pays")
writeData(wb_excel, "Indice par pays", indices_pays)

addWorksheet(wb_excel, "Panel + indice")
writeData(wb_excel, "Panel + indice", panel_data)

addWorksheet(wb_excel, "Valeurs propres ACP")
writeData(wb_excel, "Valeurs propres ACP",
          as.data.frame(round(res_acp_panel$eig, 4)))

saveWorkbook(wb_excel,
             file.path(dir_data, "UEMOA_vaccination_ACP.xlsx"),
             overwrite = TRUE)
cat("✓ UEMOA_vaccination_ACP.xlsx\n")

# ============================================================
# ---- 16. RÉCAPITULATIF FINAL ----
# ============================================================
cat("\n")
cat("╔══════════════════════════════════════════════════════════╗\n")
cat("║       RÉCAPITULATIF — ACP UEMOA Vaccination             ║\n")
cat("╠══════════════════════════════════════════════════════════╣\n")
cat(sprintf("║  Panel : %d pays × %d années = %d observations          ║\n",
            n_pays, n_annees, n_obs))
cat(sprintf("║  Source : Banque mondiale — WDI (téléchargement auto)    ║\n"))
cat(sprintf("║  Dim 1 (axe vaccination globale) : %.1f%% de variance     ║\n", pct1))
cat(sprintf("║  Dim 2                           : %.1f%% de variance     ║\n", pct2))
cat(sprintf("║  Cumul Dim1+Dim2                 : %.1f%%                 ║\n",
            pct1 + pct2))
cat("╠══════════════════════════════════════════════════════════╣\n")
cat("║  Classement pays par indice composite (moyen) :         ║\n")
for (i in 1:nrow(indices_pays)) {
  cat(sprintf("║    %d. %-12s : %5.1f pts                          ║\n",
              i, indices_pays$country[i], indices_pays$indice_moyen[i]))
}
cat("╠══════════════════════════════════════════════════════════╣\n")
cat("║  Fichiers Stata exportés :                               ║\n")
cat("║    • taux_immunite_brut.dta                             ║\n")
cat("║    • taux_immunite_transforme.dta                       ║\n")
cat("║    • taux_immunite_panel_indice.dta  [PRINCIPAL]        ║\n")
cat("║    • indice_composite_pays.dta                          ║\n")
cat("║    • scores_acp_complets.dta                            ║\n")
cat("║    • UEMOA_vaccination_ACP.xlsx                         ║\n")
cat("╚══════════════════════════════════════════════════════════╝\n")
cat("\n=== Script terminé avec succès ===\n")