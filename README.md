# Dépenses publiques de santé et mortalité infantile dans l'UEMOA

Panel de 8 pays, 2000-2022 (Banque mondiale, WDI). Dossier de M1 au CERDI, avec Batababom Abdou Sidiki Lougoutiogui, Pacifique Irankunda et Samira Nadine Ouedraogo.

**Résultat du dossier.** Une hausse de 1 % des dépenses publiques va avec 0,064 décès de moins pour 1 000 naissances (effets fixes, Driscoll-Kraay, p = 0,001).

**[Voir tous les résultats : tableaux, tests et interprétation](RESULTATS.md)**

![Coefficients](resultats/coefficients.png)

**Robustesse.** Ce résultat dépend de l'inférence. L'effet n'est plus significatif avec des erreurs groupées par pays (p = 0,14), avec des effets d'année (p = 0,20), avec des erreurs AR(1) ou sans la Guinée-Bissau. Avec 8 pays, il faut le lire comme une association, pas comme un effet causal établi.

`original/` contient les scripts R et Stata remis avec le dossier.

## Lancer

```
Rscript installer.R
Rscript analyse.R
Rscript graphiques.R
```

`resultats/controles.csv` compare chaque valeur recalculée à celle du rapport.
