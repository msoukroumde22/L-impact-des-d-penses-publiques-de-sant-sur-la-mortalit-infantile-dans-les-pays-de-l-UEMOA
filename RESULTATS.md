# Résultats détaillés

184 observations : 8 pays de l'UEMOA, 2000 à 2022. Variable expliquée : décès avant un an pour 1 000 naissances.

## 1. Statistiques descriptives

| Variable | Moyenne | Écart-type | Min | Médiane | Max |
|---|---:|---:|---:|---:|---:|
| Mortalité infantile (pour 1 000) | 64,49 | 16,96 | 31,20 | 64,25 | 108,30 |
| Dépenses publiques de santé (USD par habitant) | 8,79 | 6,13 | 1,14 | 7,36 | 39,05 |
| Dépenses privées (% des dépenses courantes) | 58,96 | 12,01 | 34,16 | 58,75 | 87,95 |
| Prévalence du VIH (% des 15-49 ans) | 1,81 | 1,43 | 0,20 | 1,30 | 6,70 |
| Urbanisation (%) | 34,96 | 11,47 | 16,13 | 38,93 | 53,44 |
| Indice d'immunisation (0 à 100) | 55,02 | 20,37 | 0,00 | 53,05 | 100,00 |
| Vaccination polio (%) | 74,80 | 13,12 | 23,00 | 77,00 | 97,00 |
| Vaccination rougeole (%) | 71,18 | 11,72 | 37,00 | 71,00 | 94,00 |
| Vaccination BCG (%) | 87,08 | 11,22 | 34,00 | 90,00 | 99,00 |
| Vaccination DTP (%) | 75,84 | 12,55 | 34,00 | 77,00 | 94,00 |

La mortalité infantile baisse dans les huit pays, mais très inégalement. Au Niger, elle stagne depuis 2010.

| Pays | Mortalité 2000 | Mortalité 2022 | Baisse (%) | Indice d'immunisation moyen |
|---|---:|---:|---:|---:|
| Burkina Faso | 92,4 | 46,1 | 50 | 78,5 |
| Senegal | 74,0 | 31,2 | 58 | 70,5 |
| Togo | 70,8 | 37,0 | 48 | 58,6 |
| Guinea-Bissau | 100,7 | 44,7 | 56 | 52,6 |
| Benin | 79,7 | 47,8 | 40 | 50,0 |
| Cote d'Ivoire | 91,4 | 47,4 | 48 | 48,7 |
| Mali | 103,1 | 51,2 | 50 | 41,4 |
| Niger | 108,3 | 68,0 | 37 | 39,9 |

![Mortalité infantile par pays](resultats/mortalite.png)

## 2. Indice d'immunisation (ACP)

Les quatre taux de vaccination sont normalisés (scores de Blom), puis résumés par une analyse en composantes principales.

| Axe | Valeur propre | Variance (%) | Cumul (%) |
|---|---:|---:|---:|
| 1 | 3,355 | 84,33 | 84,33 |
| 2 | 0,355 | 8,91 | 93,24 |
| 3 | 0,159 | 4,00 | 97,24 |
| 4 | 0,110 | 2,76 | 100,00 |

| Vaccin | Corrélation avec l'axe 1 | Contribution (%) | cos2 |
|---|---:|---:|---:|
| polio | 0,949 | 26,7 | 0,900 |
| rougeole | 0,896 | 23,8 | 0,803 |
| BCG | 0,871 | 22,5 | 0,758 |
| DTP | 0,955 | 27,0 | 0,912 |

Le premier axe porte 84 % de l'information et les quatre vaccins y pèsent presque autant. Un seul indice suffit donc. Le Burkina Faso et le Sénégal sont en tête, le Mali et le Niger en bas.

![Indice d'immunisation par pays](resultats/indice_pays.png)

![Cercle des corrélations](resultats/cercle.png)

Cercle des corrélations de l'ACP. Les quatre vaccins pointent dans le même sens : là où l'un est bien diffusé, les autres le sont aussi.

![Plan factoriel des pays](resultats/plan.png)

Les pays sur les deux premiers axes de l'ACP. En orange, la moyenne 2000-2022 ; en gris, chaque année. Plus un pays est à droite, mieux il vaccine.

![Évolution de l'indice](resultats/indice.png)

Indice d'immunisation par pays, de 0 à 100. Le palier du Burkina Faso vient de la source : ses taux y sont identiques de 2014 à 2022.

## 3. Choix du modèle

| Test | Statistique | p | Conclusion |
|---|---|---:|---|
| Fisher, effets fixes | F(7, 171) = 81,88 | < 0,001 | Les pays diffèrent, le panel est justifié |
| Breusch-Pagan | 306,81 | < 0,001 | Effets aléatoires présents |
| Hausman | 69,08 | < 0,001 | Effets fixes retenus |
| Wald modifié | 2 066,86 | < 0,001 | Variance différente selon les pays |
| Autocorrélation | F = 1 911,10 | < 0,001 | Erreurs très liées dans le temps |
| VIF moyen | 1,87 |  | Pas de multicolinéarité gênante |

## 4. Estimations du dossier

|  | MCO | FE | RE | FE Driscoll-Kraay |
|---|---:|---:|---:|---:|
| Dépenses publiques (log) | -4,699*** | -6,362*** | -6,850*** | -6,362*** |
|  | (1,522) | (1,214) | (1,417) | (1,594) |
| Immunisation (log) | -10,407*** | -4,471*** | -4,147*** | -4,471*** |
|  | (1,587) | (0,963) | (1,107) | (1,302) |
| Urbanisation (log) | -25,331*** | -79,896*** | -45,986*** | -79,896*** |
|  | (2,658) | (6,736) | (3,760) | (6,743) |
| Prévalence du VIH (log) | 8,318*** | 10,541*** | 14,742*** | 10,541*** |
|  | (1,192) | (2,376) | (1,595) | (2,072) |
| Dépenses privées (log) | -8,784** | -8,553*** | -4,884 | -8,553*** |
|  | (4,181) | (3,015) | (3,566) | (2,567) |

Erreurs types entre parenthèses. \*\*\* p < 0,01, \*\* p < 0,05, \* p < 0,10. R² intra-pays du modèle à effets fixes : 0,888.

Lecture, dans le modèle retenu (dernière colonne), pour une hausse de 1 % :
- dépenses publiques : 0,064 décès de moins pour 1 000 naissances ;
- immunisation : 0,045 de moins ;
- dépenses privées : 0,086 de moins ;
- urbanisation : 0,80 de moins, l'effet le plus fort ;
- prévalence du VIH : 0,105 de plus.

## 5. Robustesse

|  | FE cluster | FE-AR(1) | FE pays et années | FE sans Guinée-Bissau |
|---|---:|---:|---:|---:|
| Dépenses publiques (log) | -6,362 | -0,404 | -4,827 | -2,926 |
|  | (3,777) | (0,284) | (3,366) | (2,256) |
| Immunisation (log) | -4,471** | -0,694*** | -1,275 | -4,577 |
|  | (1,860) | (0,224) | (1,160) | (2,409) |
| Urbanisation (log) | -79,896*** | 42,552*** | -14,535 | -70,850*** |
|  | (12,943) | (9,385) | (16,694) | (11,225) |
| Prévalence du VIH (log) | 10,541 | -0,028 | -7,523 | 13,306* |
|  | (5,638) | (0,902) | (8,399) | (5,763) |
| Dépenses privées (log) | -8,553 | -0,161 | -6,413 | -1,104 |
|  | (8,459) | (0,645) | (4,955) | (6,106) |

![Coefficients selon l'inférence](resultats/coefficients.png)

- **Erreurs groupées par pays.** Les coefficients ne changent pas, mais les dépenses publiques perdent leur significativité (p = 0,136). Avec 8 groupes, ces erreurs types sont elles-mêmes peu fiables.
- **Erreurs AR(1).** L'effet des dépenses publiques tombe à -0,40 (p = 0,157) et le signe de l'urbanisation s'inverse. Seule l'immunisation reste significative et négative.
- **Effets d'année.** Aucune variable n'est significative. La mortalité baisse partout en même temps que l'urbanisation et les dépenses montent : une bonne partie de l'effet mesuré vient de cette tendance commune.
- **Sans la Guinée-Bissau.** L'effet des dépenses publiques est divisé par deux et n'est plus significatif.

## 6. Ce qu'on peut conclure

Les pays qui dépensent davantage pour la santé voient leur mortalité infantile baisser, mais les données ne permettent pas d'isoler l'effet propre de ces dépenses. L'immunisation est la variable qui résiste le mieux, sauf aux effets d'année.
