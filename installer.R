paquets <- c("ggplot2", "plm", "FactoMineR", "quantreg", "ggrepel")
manquants <- setdiff(paquets, rownames(installed.packages()))
if (length(manquants)) install.packages(manquants, repos = "https://cloud.r-project.org")
