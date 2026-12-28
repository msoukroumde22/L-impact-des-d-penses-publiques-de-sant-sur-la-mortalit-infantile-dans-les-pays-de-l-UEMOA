/*==============================================================================

   ANALYSE PANEL UEMOA - SCRIPT COMPLET
   Impact des depenses de sante sur la mortalite infantile

   Variable dependante  : mort_inf
   Variables d'interet  : depense_publique, depenses_prive_sante
   Variables de controle: pib_hab, urbanisation, vih, indice_immunite
   Specification        : niveau-log (mort_inf en niveau)

   Modele retenu : FE Driscoll-Kraay
   Variables du modele final :
     mort_inf = f(ln_depense_publique, ln_indice_immunite2,
                  ln_urb, ln_vih, ln_depenses_prive_sante)

   Pays    : BEN BFA CIV GNB MLI NER SEN TGO  (8 pays UEMOA)
   Periode : 2000 - 2022
   Obs     : 184 (8 pays x 23 annees)

   Source : Banque Mondiale (WDI)
     SP.DYN.IMRT.IN     = Mortalite infantile
     SH.XPD.GHED.PC.CD  = Depenses publiques de sante par habitant (USD courants)
     SH.XPD.PVTD.CH.ZS  = Depenses privees de sante (% depenses courantes sante)
     NY.GDP.PCAP.CD     = PIB par habitant (USD courants)
     SP.URB.TOTL.IN.ZS  = Taux d'urbanisation (% population totale)
     SH.DYN.AIDS.ZS     = Prevalence VIH (% population 15-49 ans)
   Source : ACP sous R
     indice_immunite    = Indice composite couverture vaccinale (BCG+DPT+measles)

==============================================================================*/

clear all
set more off
set maxvar 10000

* ── ADAPTER CE CHEMIN A VOTRE ORDINATEUR ────────────────────────────────────
* cd "C:/Users/VotreNom/Documents/MonDossier"

cap log close
log using "uemoa_complet.log", replace text

/*==============================================================================
   ETAPE 0 : INSTALLATION DES PACKAGES
==============================================================================*/

di "ETAPE 0 : Verification et installation des packages"

cap which wbopendata
if _rc != 0 {
    ssc install wbopendata, replace
    adoupdate wbopendata, update
}

foreach pkg in estout mdesc xttest3 xtscc xtcsd {
    cap which `pkg'
    if _rc != 0 ssc install `pkg', replace
}

cap which xtserial
if _rc != 0 {
    cap net install xtserial, from("https://raw.githubusercontent.com/vikjam/mostly-harmless-replication/master/ado") replace
    cap which xtserial
    if _rc != 0 cap ssc install xtserial, replace
}

cap which jb6
if _rc != 0 ssc install jb6, replace

local pays  "BEN BFA CIV GNB MLI NER SEN TGO"
local debut  2000
local fin    2022

di "Pays    : `pays'"
di "Periode : `debut' - `fin'"
di "Obs max : " 8*23 " observations"

/*==============================================================================
   ETAPE 1 : TELECHARGEMENT DES DONNEES BANQUE MONDIALE (WDI)
==============================================================================*/

di "ETAPE 1 : Telechargement Banque Mondiale"

/* ── Variable 1 : Mortalite infantile ─────────────────────────────────────── */
wbopendata, indicator(SP.DYN.IMRT.IN) long clear

keep if inlist(countrycode,"BEN","BFA","CIV","GNB","MLI","NER","SEN","TGO")
keep if year >= 2000 & year <= 2022
keep countrycode countryname year sp_dyn_imrt_in
rename countrycode country
rename sp_dyn_imrt_in mort_inf
label var mort_inf "Mortalite infantile (pour 1 000 naissances vivantes)"
duplicates drop country year, force
sort country year
save "v1_mort_inf.dta", replace
di "  >> mort_inf : " _N " obs (attendu : 184)"

/* ── Variable 2 : Depenses publiques de sante par habitant ────────────────── */
/* Indicateur : SH.XPD.GHED.PC.CD                                             */
/* Definition : Depenses publiques de sante par habitant (USD courants)       */
wbopendata, indicator(SH.XPD.GHED.PC.CD) long clear

keep if inlist(countrycode,"BEN","BFA","CIV","GNB","MLI","NER","SEN","TGO")
keep if year >= 2000 & year <= 2022
keep countrycode year sh_xpd_ghed_pc_cd
rename countrycode country
rename sh_xpd_ghed_pc_cd depense_publique
label var depense_publique "Depenses publiques de sante par habitant (USD courants)"
duplicates drop country year, force
sort country year
save "v2_dep_pub.dta", replace
di "  >> depense_publique : " _N " obs (attendu : 184)"

/* ── Variable 3 : Depenses privees de sante ───────────────────────────────── */
/* Indicateur : SH.XPD.PVTD.CH.ZS                                             */
/* Definition : Depenses privees de sante (% depenses courantes de sante)     */
wbopendata, indicator(SH.XPD.PVTD.CH.ZS) long clear

keep if inlist(countrycode,"BEN","BFA","CIV","GNB","MLI","NER","SEN","TGO")
keep if year >= 2000 & year <= 2022
keep countrycode year sh_xpd_pvtd_ch_zs
rename countrycode country
rename sh_xpd_pvtd_ch_zs depenses_prive_sante
label var depenses_prive_sante "Depenses privees de sante (% depenses courantes sante)"
duplicates drop country year, force
sort country year
save "v3_dep_priv.dta", replace
di "  >> depenses_prive_sante : " _N " obs (attendu : 184)"

/* ── Variable 4 : PIB par habitant ────────────────────────────────────────── */
wbopendata, indicator(NY.GDP.PCAP.CD) long clear

keep if inlist(countrycode,"BEN","BFA","CIV","GNB","MLI","NER","SEN","TGO")
keep if year >= 2000 & year <= 2022
keep countrycode year ny_gdp_pcap_cd
rename countrycode country
rename ny_gdp_pcap_cd pib_hab
label var pib_hab "PIB par habitant (USD courants)"
duplicates drop country year, force
sort country year
save "v4_pib.dta", replace
di "  >> pib_hab : " _N " obs (attendu : 184)"

/* ── Variable 5 : Taux d'urbanisation ─────────────────────────────────────── */
/* Indicateur : SP.URB.TOTL.IN.ZS                                             */
/* Definition : Taux d'urbanisation (% population totale)                     */
wbopendata, indicator(SP.URB.TOTL.IN.ZS) long clear

keep if inlist(countrycode,"BEN","BFA","CIV","GNB","MLI","NER","SEN","TGO")
keep if year >= 2000 & year <= 2022
keep countrycode year sp_urb_totl_in_zs
rename countrycode country
rename sp_urb_totl_in_zs urbanisation
label var urbanisation "Taux d'urbanisation (% population totale)"
duplicates drop country year, force
sort country year
save "v5_urbain.dta", replace
di "  >> urbanisation : " _N " obs (attendu : 184)"

/* ── Variable 6 : Prevalence VIH ──────────────────────────────────────────── */
/* Indicateur : SH.DYN.AIDS.ZS                                                */
/* Definition : Prevalence VIH (% population 15-49 ans)                      */
wbopendata, indicator(SH.DYN.AIDS.ZS) long clear

keep if inlist(countrycode,"BEN","BFA","CIV","GNB","MLI","NER","SEN","TGO")
keep if year >= 2000 & year <= 2022
keep countrycode year sh_dyn_aids_zs
rename countrycode country
rename sh_dyn_aids_zs vih
label var vih "Prevalence VIH (% population 15-49 ans)"
duplicates drop country year, force
sort country year
save "v6_vih.dta", replace
di "  >> vih : " _N " obs (attendu : 184)"

/*==============================================================================
   ETAPE 2 : FUSION DES DONNEES WDI EN UNE SEULE BASE PANEL
==============================================================================*/

di "ETAPE 2 : Fusion des 6 variables WDI"

use "v1_mort_inf.dta", clear
merge 1:1 country year using "v2_dep_pub.dta",   nogenerate
merge 1:1 country year using "v3_dep_priv.dta",  nogenerate
merge 1:1 country year using "v4_pib.dta",       nogenerate
merge 1:1 country year using "v5_urbain.dta",    nogenerate
merge 1:1 country year using "v6_vih.dta",       nogenerate

encode country, gen(id_pays)
gen id = id_pays
xtset id_pays year

sort id_pays year
di "Base WDI fusionnee : " _N " observations"
xtdescribe

save "uemoa_brut.dta", replace
di "  >> Sauvegarde : uemoa_brut.dta"

/*==============================================================================
   ETAPE 3 : LABELISATION DES VARIABLES
==============================================================================*/

di "ETAPE 3 : Labelisation"

label var id                   "Country Code"
label var id_pays              "Country Code"
label var country              "Country Code"
label var countryname          "Country Name"
label var year                 "Year"
label var mort_inf             "Mortalite infantile (pour 1 000 naissances vivantes)"
label var depense_publique     "Depenses publiques de sante par habitant (USD courants)"
label var depenses_prive_sante "Depenses privees de sante (% depenses courantes sante)"
label var pib_hab              "PIB par habitant (USD courants)"
label var urbanisation         "Taux d'urbanisation (% population totale)"
label var vih                  "Prevalence VIH (% population 15-49 ans)"

label define pays_lbl  ///
    1 "Benin"          ///
    2 "Burkina Faso"   ///
    3 "Cote d'Ivoire"  ///
    4 "Guinee-Bissau"  ///
    5 "Mali"           ///
    6 "Niger"          ///
    7 "Senegal"        ///
    8 "Togo"
label values id      pays_lbl
label values id_pays pays_lbl

di "  >> Labelisation terminee"

/*==============================================================================
   ETAPE 4 : CREATION DES NOUVELLES VARIABLES
==============================================================================*/

di "ETAPE 4 : Creation des nouvelles variables"

/* ln depenses publiques de sante par habitant */
gen ln_depense_publique = ln(depense_publique)
label var ln_depense_publique "Log depenses publiques de sante par habitant"

/* ln depenses privees de sante */
gen ln_depenses_prive_sante = ln(depenses_prive_sante)
label var ln_depenses_prive_sante "Log depenses privees de sante"

/* ln PIB par habitant */
gen ln_pib = ln(pib_hab)
label var ln_pib "Log PIB par habitant"

/* ln taux d'urbanisation */
gen ln_urb = ln(urbanisation)
label var ln_urb "Log taux d urbanisation"

/* ln prevalence VIH — garde-fou zero */
gen ln_vih = ln(vih) if vih > 0 & vih != .
label var ln_vih "Log prevalence VIH"

count if ln_vih == . & vih != .
if r(N) > 0 {
    di as error "  ATTENTION : " r(N) " obs avec vih <= 0 → ln_vih manquant"
    list country year vih if ln_vih == . & vih != .
}

/*----------------------------------------------------------------------
   Sauvegarde intermediaire avant fusion ACP
----------------------------------------------------------------------*/
order country countryname year id id_pays          ///
      mort_inf                                     ///
      depense_publique depenses_prive_sante         ///
      ln_depense_publique ln_depenses_prive_sante   ///
      pib_hab ln_pib                               ///
      urbanisation ln_urb                          ///
      vih ln_vih

sort id_pays year
save "uemoa_final.dta", replace
di "  >> Sauvegarde intermediaire : uemoa_final.dta (" _N " obs)"

/*==============================================================================
   ETAPE 5 : FUSION AVEC L'INDICE ACP (depuis R)
==============================================================================*/

di "ETAPE 5 : Fusion avec l'indice de couverture vaccinale (ACP)"

*----------------------------------------------------------
* 5.1  Preparer la base ACP
*----------------------------------------------------------
preserve
    use "/Users/soukroumdemarcel/Desktop/CODE_ACP/taux_immunite_panel_indice.dta", clear

    duplicates report country year
    duplicates drop country year, force
    keep country year indice_immunite

    di "Pays presents dans la base ACP :"
    tab country

    sort country year
    save "acp_immunite_temp.dta", replace
restore

*----------------------------------------------------------
* 5.2  Fusion 1:1 sur country + year
*----------------------------------------------------------
sort country year
merge 1:1 country year using "acp_immunite_temp.dta"

di ""
di "── Resultats de la fusion ────────────────────────────────────────────────"
tab _merge

di "── Observations non appariees ───────────────────────────────────────────"
list country year _merge if _merge != 3

keep if _merge == 3
drop _merge
di "Observations apres fusion : " _N " (attendu : 184)"

*----------------------------------------------------------
* 5.3  Transformation log de l'indice immunite
*      indice_immunite_1   = indice_immunite + 1
*      ln_indice_immunite2 = ln(indice_immunite + 1)
*----------------------------------------------------------
gen indice_immunite_1 = indice_immunite + 1
label var indice_immunite_1 "Indice immunite + 1"

gen ln_indice_immunite2 = ln(indice_immunite_1)
label var indice_immunite       "indice_immunite"
label var indice_immunite_1     "Indice immunite + 1"
label var ln_indice_immunite2   "Log indice immunite (ln(indice+1))"

count if ln_indice_immunite2 == .
if r(N) > 0 {
    di as error "  ATTENTION : " r(N) " obs avec ln_indice_immunite2 manquant"
    list country year indice_immunite if ln_indice_immunite2 == .
}

*----------------------------------------------------------
* 5.4  Ordre final des variables
*----------------------------------------------------------
order country countryname year id id_pays          ///
      mort_inf                                     ///
      depense_publique depenses_prive_sante         ///
      ln_depense_publique ln_depenses_prive_sante   ///
      pib_hab ln_pib                               ///
      urbanisation ln_urb                          ///
      vih ln_vih                                   ///
      indice_immunite indice_immunite_1            ///
      ln_indice_immunite2

*----------------------------------------------------------
* 5.5  Verification finale et sauvegarde
*----------------------------------------------------------
di ""
di "── Description de la base finale ────────────────────────────────────────"
describe

di ""
di "── Apercu des 5 premieres observations ──────────────────────────────────"
list country year mort_inf depense_publique        ///
     depenses_prive_sante indice_immunite          ///
     indice_immunite_1 ln_indice_immunite2 in 1/5

sort id_pays year
save "uemoa_final.dta", replace
di "  >> Sauvegarde : uemoa_final.dta (" _N " obs)"

/*==============================================================================
   ETAPE 6 : PREPARATION DE L'ANALYSE
==============================================================================*/

estimates clear

foreach f in "stats_descriptives.rtf" "matrice_correlation.rtf"     ///
             "mco_successif.rtf" "tableau_choix_estimateur.rtf"      ///
             "tableau_diagnostics.rtf" "tableau_corrections_fe.rtf"  ///
             "robustesse_outliers.rtf" "robustesse_effets_temps.rtf" ///
             "resultats_complets_uemoa.rtf" {
    capture erase "`f'"
}

capture drop d_yr_* resid_fe yhat_fe resid_mco5 yhat_mco5
capture drop resid_woold resid_woold_lag resid_xtregar resid_xtregar_lag
capture drop hat_val resid_stud cookd obs_id yhat2 yhat3 vhat_dep

capture confirm numeric variable id_pays
if _rc != 0 {
    encode country, gen(id_num)
    xtset id_num year
    local panelvar "id_num"
}
else {
    xtset id_pays year
    local panelvar "id_pays"
}
xtdescribe

/*==============================================================================
   ETAPE 7 : STATISTIQUES DESCRIPTIVES & CORRELATIONS
==============================================================================*/

di "ETAPE 7 : Statistiques descriptives et correlations"

estpost summarize mort_inf depense_publique depenses_prive_sante vih urbanisation indice_immunite_1
esttab using "stats_descriptives.rtf", ///
    cells("mean(fmt(3)) sd(fmt(3)) min(fmt(3)) max(fmt(3)) count(fmt(0))") ///
    title("Statistiques descriptives — Panel UEMOA 2000-2022") ///
    collabels("Moyenne" "Ecart-type" "Min" "Max" "Obs") ///
    label replace

xtsum mort_inf depense_publique depenses_prive_sante vih urbanisation indice_immunite_1

pwcorr mort_inf depense_publique depenses_prive_sante vih urbanisation indice_immunite_1, sig star(0.05) print(0.10)

estpost correlate mort_inf depense_publique depenses_prive_sante vih urbanisation indice_immunite_1, matrix listwise
esttab using "matrice_correlation.rtf", ///
    not unstack compress ///
    title("Matrice de correlation — Panel UEMOA 2000-2022") ///
    note("* p<0.10, ** p<0.05, *** p<0.01") ///
    label replace

graph matrix mort_inf depense_publique depenses_prive_sante vih urbanisation indice_immunite_1, half ///
             title("Nuages de points — Correlations bivariees")

/*==============================================================================
   ETAPE 8 : MCO DE REFERENCE (BENCHMARK)
==============================================================================*/

di "ETAPE 8 : Estimations MCO successives"

regress mort_inf ln_depense_publique
estimates store MCO1

regress mort_inf ln_depense_publique ln_indice_immunite2
estimates store MCO2

regress mort_inf ln_depense_publique ln_indice_immunite2 ln_urb
estimates store MCO3

regress mort_inf ln_depense_publique ln_indice_immunite2 ln_urb ln_vih
estimates store MCO4

regress mort_inf ln_depense_publique ln_indice_immunite2 ///
        ln_urb ln_vih ln_depenses_prive_sante
estimates store MCO5

regress mort_inf ln_depense_publique ln_indice_immunite2 ///
        ln_urb ln_vih ln_depenses_prive_sante ln_pib
estimates store MCO6

esttab MCO1 MCO2 MCO3 MCO4 MCO5 MCO6 using "mco_successif.rtf", ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2 r2_a, labels("Observations" "R2" "R2 ajuste")) ///
    title("MCO — Ajout successif des variables (Panel UEMOA 2000-2022)") ///
    mtitles("MCO 1" "MCO 2" "MCO 3" "MCO 4" "MCO 5" "MCO 6") ///
    note("Variable dependante : mort_inf." ///
         "* p<0.10, ** p<0.05, *** p<0.01") ///
    label replace

/*==============================================================================
   ETAPE 9 : TESTS DE TOUTES LES HYPOTHESES
==============================================================================*/

di "ETAPE 9 : Tests des hypotheses"

* ====================================================
* ETAPE A — CHOIX DE L'ESTIMATEUR PANEL
* ====================================================

* ---- T1 : Test des effets fixes ----
display _newline(2) "===== TEST 1 : EFFETS FIXES (F-test sur u_i) ====="
xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante, fe
estimates store FE_h
display "==> H0 : tous les u_i = 0 | Si p < 0.05 : effets fixes significatifs"

* ---- T2 : Test Breusch-Pagan LM ----
display _newline(2) "===== TEST 2 : EFFETS ALEATOIRES (Breusch-Pagan LM) ====="
quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, re
estimates store RE_h
xttest0
display "==> H0 : Var(u_i) = 0 | Si p < 0.05 : panel justifie"

* ---- T3 : Hausman (FE vs RE) ----
display _newline(2) "===== TEST 3 : HAUSMAN (FE vs RE) ====="
hausman FE_h RE_h, sigmamore
display "==> Si p < 0.05 : FE retenu | Si p > 0.05 : RE retenu"

* ====================================================
* ETAPE B — DIAGNOSTICS SUR LE MODELE FE RETENU
* ====================================================

* ---- T4 : VIF ----
display _newline(2) "===== TEST 4 : VIF (multicolinearite) ====="
quietly regress mort_inf ln_depense_publique ln_indice_immunite2 ///
               ln_urb ln_vih ln_depenses_prive_sante
vif
display "==> Regle : VIF > 10 : multicolinearite problematique"

* ---- T5 : RESET ----
display _newline(2) "===== TEST 5 : RESET (forme fonctionnelle) ====="
quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, fe
predict double yhat_fe, xb
predict double resid_fe, e
gen yhat2 = yhat_fe^2
gen yhat3 = yhat_fe^3
quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante yhat2 yhat3, fe vce(robust)
test yhat2 yhat3
display "==> Si p > 0.05 : specification log-lineaire validee"
drop yhat2 yhat3

* ---- T6 : Heteroscedasticite ----
display _newline(2) "===== TEST 6 : XTTEST3 (heteroscedasticite) ====="
quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, fe
xttest3
display "==> H0 : variance constante | Si p < 0.05 : CORRECTION NECESSAIRE"

* ---- T7 : Autocorrelation (Wooldridge) ----
display _newline(2) "===== TEST 7 : WOOLDRIDGE (autocorrelation) ====="
quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, fe
predict double resid_woold, e
sort `panelvar' year
gen resid_woold_lag = L.resid_woold
quietly regress resid_woold resid_woold_lag, nocons
display "==> Coef estime : " _b[resid_woold_lag] " (H0 : -0.5)"
test resid_woold_lag = -0.5
display "    Si p < 0.05 : autocorrelation presente (CORRECTION NECESSAIRE)"
drop resid_woold resid_woold_lag

* ---- T8 : Pesaran CD ----
display _newline(2) "===== TEST 8 : PESARAN CD (dep. cross-sectionnelle) ====="
quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, fe
capture xtcsd, pesaran abs
if _rc != 0 display "Note : xtcsd non installe. Executer : ssc install xtcsd"
display "==> Si p < 0.05 : dependance UEMOA (justifie Driscoll-Kraay)"

* ---- T9 : Endogeneite (Hausman-Wu) ----
display _newline(2) "===== TEST 9 : HAUSMAN-WU (endogeneite) ====="
regress ln_depense_publique L.ln_depense_publique ///
        ln_indice_immunite2 ln_urb ln_vih ln_depenses_prive_sante, vce(robust)
predict double vhat_dep, resid
regress mort_inf ln_depense_publique ln_indice_immunite2 ///
        ln_urb ln_vih ln_depenses_prive_sante vhat_dep, vce(robust)
test vhat_dep
display "==> Si p > 0.05 : exogeneite confirmee (PAS d'IV)"
drop vhat_dep

* ---- T10 : Normalite des residus ----
display _newline(2) "===== TEST 10 : NORMALITE DES RESIDUS ====="
sktest   resid_fe
swilk    resid_fe
sfrancia resid_fe

histogram resid_fe, normal kdensity title("Distribution residus FE")
qnorm    resid_fe, title("Q-Q Plot — FE")
scatter  resid_fe yhat_fe, yline(0) title("Residus vs valeurs ajustees")
xtline   resid_fe, overlay title("Residus dans le temps — par pays")

* ---- T11 : Outliers ----
display _newline(2) "===== TEST 11 : OUTLIERS ====="
quietly areg mort_inf ln_depense_publique ln_indice_immunite2 ///
            ln_urb ln_vih ln_depenses_prive_sante, absorb(`panelvar')
predict double hat_val,    hat
predict double resid_stud, rstudent
predict double cookd,      cooksd

scalar N_obs      = e(N)
scalar k_params   = e(df_m) + 1
scalar seuil_cook = 4 / N_obs
scalar seuil_hat  = 2 * k_params / N_obs
display "Seuil Cook : " seuil_cook " | Seuil hat : " seuil_hat

list country year mort_inf resid_stud cookd hat_val ///
    if abs(resid_stud) > 2 | cookd > seuil_cook, sep(0) noobs

gen obs_id = _n
scatter cookd obs_id, yline(`=seuil_cook', lp(dash) lc(red)) ///
    title("Distance de Cook") xtitle("Observation") ytitle("Cook's D") ///
    mlabel(country) mlabsize(tiny)
scatter resid_stud yhat_fe, yline(-2 0 2, lp(dash)) ///
    title("Residus studentises") mlabel(country) mlabsize(tiny)

drop hat_val resid_stud cookd obs_id resid_fe yhat_fe

* ---- Synthese ----
display _newline(2) "===== SYNTHESE DES TESTS ====="
display "T1  F-test FE     : effets fixes significatifs ?"
display "T2  Breusch-Pagan : effets aleatoires significatifs ?"
display "T3  Hausman       : FE vs RE → choix"
display "T4  VIF           : multicolinearite ?"
display "T5  RESET         : specification log-lineaire ?"
display "T6  xttest3       : heteroscedasticite ? → CORRIGER"
display "T7  Wooldridge    : autocorrelation ?    → CORRIGER"
display "T8  Pesaran CD    : dependance cross-sect ? → CORRIGER (DK)"
display "T9  Hausman-Wu    : exogeneite confirmee  → PAS de correction IV"
display "T10 Normalite     : residus normaux ?"
display "T11 Outliers      : observations influentes ?"

estimates store FE_brut_h

quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, fe
estimates store FE_brut

quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, re
estimates store RE_brut

esttab MCO5 FE_brut RE_brut using "tableau_choix_estimateur.rtf", ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2_a r2_w r2_b r2_o, ///
          labels("Observations" "R2 ajuste" "R2 Within" "R2 Between" "R2 Overall")) ///
    title("Choix de l'estimateur — Panel UEMOA 2000-2022") ///
    mtitles("MCO Pole" "FE Pays (brut)" "RE (brut)") ///
    keep(ln_depense_publique ln_indice_immunite2 ln_urb ///
         ln_vih ln_depenses_prive_sante) ///
    note("Breusch-Pagan : p<0.05 → panel justifie." ///
         "Hausman : p<0.05 → effets fixes retenus." ///
         "* p<0.10, ** p<0.05, *** p<0.01") ///
    label replace

estimates drop FE_h RE_h FE_brut_h

/*==============================================================================
   ETAPE 10 : CORRECTIONS EN FE
==============================================================================*/

di "ETAPE 10 : Corrections en FE"

* ---- C1 : FE + robust ----
display _newline(2) "===== CORRECTION 1 : FE + ROBUST ====="
xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante, fe vce(robust)
estimates store FE_robust

* ---- C2 : FE + cluster ----
display _newline(2) "===== CORRECTION 2 : FE + CLUSTER ====="
xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante, fe vce(cluster `panelvar')
estimates store FE_cluster

* ---- C3 : FE Driscoll-Kraay (MODELE RETENU) ----
display _newline(2) "===== CORRECTION 3 : FE DRISCOLL-KRAAY (MODELE RETENU) ====="
xtscc mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante, fe lag(2)
estimates store FE_DK

* ---- C4 : FE-AR(1) ----
display _newline(2) "===== CORRECTION 4 : FE-AR(1) (xtregar) ====="
xtregar mort_inf ln_depense_publique ln_indice_immunite2 ///
        ln_urb ln_vih ln_depenses_prive_sante, fe lbi
estimates store FE_xtregar

quietly xtregar mort_inf ln_depense_publique ln_indice_immunite2 ///
               ln_urb ln_vih ln_depenses_prive_sante, fe
predict double resid_xtregar, e
sort `panelvar' year
gen resid_xtregar_lag = L.resid_xtregar
regress resid_xtregar resid_xtregar_lag
display "==> Coef AR(1) residuel (doit etre proche de 0) : " _b[resid_xtregar_lag]
drop resid_xtregar resid_xtregar_lag

* ---- C5 : FGLS ----
display _newline(2) "===== CORRECTION 5 : FGLS HET + AR(1) ====="
xtgls mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante, ///
      panels(heteroskedastic) corr(ar1)
estimates store FGLS_ar1

* ---- C6 : Outliers ----
display _newline(2) "===== CORRECTION 6 : OUTLIERS ====="

rreg mort_inf ln_depense_publique ln_indice_immunite2 ///
     ln_urb ln_vih ln_depenses_prive_sante
estimates store RR_rreg

qreg mort_inf ln_depense_publique ln_indice_immunite2 ///
     ln_urb ln_vih ln_depenses_prive_sante, quantile(0.5)
estimates store QR_median

preserve
    drop if country == "GNB"
    xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
          ln_urb ln_vih ln_depenses_prive_sante, ///
          fe vce(cluster `panelvar')
    estimates store FE_sans_gnb
restore

* ---- C7 : FE Two-Way ----
display _newline(2) "===== CORRECTION 7 : FE TWO-WAY ====="
quietly tabulate year, gen(d_yr_)
quietly drop d_yr_1
xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante d_yr_*, ///
      fe vce(cluster `panelvar')
estimates store FE_twoway
testparm d_yr_*
display "==> Si p < 0.05 : effets temps significatifs"

xtscc mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante i.year, fe lag(2)
estimates store FE_DK_twoway
capture drop d_yr_*

* ---- Tableaux corrections ----
esttab FE_brut FE_robust FE_cluster FE_DK FE_xtregar ///
    using "tableau_corrections_fe.rtf", ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2_a, labels("Observations" "R2 ajuste")) ///
    title("Corrections appliquees en FE — Panel UEMOA 2000-2022") ///
    mtitles("FE brut" "FE Robust" "FE Cluster" "FE DK" "FE-AR(1)") ///
    keep(ln_depense_publique ln_indice_immunite2 ln_urb ///
         ln_vih ln_depenses_prive_sante) ///
    note("FE DK (Driscoll-Kraay) : MODELE RETENU." ///
         "Endogeneite : test Hausman-Wu non rejete → pas d'IV." ///
         "* p<0.10, ** p<0.05, *** p<0.01") ///
    label replace

esttab FE_DK RR_rreg QR_median FE_sans_gnb ///
    using "robustesse_outliers.rtf", ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N, labels("Observations")) ///
    title("Robustesse aux outliers — Panel UEMOA 2000-2022") ///
    mtitles("FE DK" "Robust Reg" "Quantile (p50)" "FE sans GNB") ///
    keep(ln_depense_publique ln_indice_immunite2 ln_urb ///
         ln_vih ln_depenses_prive_sante) ///
    note("* p<0.10, ** p<0.05, *** p<0.01") label replace

esttab FE_DK FE_DK_twoway ///
    using "robustesse_effets_temps.rtf", ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N, labels("Observations")) ///
    title("Robustesse aux effets temps — Panel UEMOA 2000-2022") ///
    mtitles("FE DK (sans temps)" "FE DK (avec i.year)") ///
    keep(ln_depense_publique ln_indice_immunite2 ln_urb ///
         ln_vih ln_depenses_prive_sante) ///
    note("Estimateur Driscoll-Kraay, lag=2." ///
         "* p<0.10, ** p<0.05, *** p<0.01") ///
    label replace

/*==============================================================================
   ETAPE 11 : TABLEAU FINAL PRINCIPAL
==============================================================================*/

di "ETAPE 11 : Tableau final"

quietly xtreg mort_inf ln_depense_publique ln_indice_immunite2 ///
             ln_urb ln_vih ln_depenses_prive_sante, fe
scalar r2w = e(r2_w)
scalar r2b = e(r2_b)
scalar r2o = e(r2_o)

xtscc mort_inf ln_depense_publique ln_indice_immunite2 ///
      ln_urb ln_vih ln_depenses_prive_sante, fe lag(2)
estadd scalar r2_w = r2w, replace
estadd scalar r2_b = r2b, replace
estadd scalar r2_o = r2o, replace
estimates store FE_DK

esttab MCO5 FE_brut RE_brut FE_DK ///
    using "resultats_complets_uemoa.rtf", ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2_a r2_w r2_b r2_o, ///
          labels("Observations" "R2 ajuste" "R2 Within" "R2 Between" "R2 Overall")) ///
    title("Determinants de la mortalite infantile — Panel UEMOA 2000-2022") ///
    mtitles("MCO Pole" "FE Pays" "RE" "FE Driscoll-Kraay") ///
    keep(ln_depense_publique ln_indice_immunite2 ln_urb ///
         ln_vih ln_depenses_prive_sante) ///
    note("Variable dependante : mortalite infantile (mort_inf)." ///
         "FE Driscoll-Kraay = MODELE RETENU (lag=2)." ///
         "  → Corrige heterosced. + autocorrelation + dep. cross-sect." ///
         "Test Breusch-Pagan : p<0.05 → panel justifie." ///
         "Test Hausman : p<0.05 → effets fixes retenus." ///
         "Test RESET : specification log-lineaire validee si p>0.05." ///
         "Test Hausman-Wu : exogeneite non rejetee → pas d'IV." ///
         "* p<0.10, ** p<0.05, *** p<0.01") ///
    label replace

/*==============================================================================
   SAUVEGARDE FINALE
==============================================================================*/

save "/Users/soukroumdemarcel/Desktop/panel_uemoa_sante_final.dta", replace
di "  >> Sauvegarde finale : panel_uemoa_sante_final.dta"

log close
