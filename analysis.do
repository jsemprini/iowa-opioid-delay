clear all 

cd "C:\Users\jsemprini\OneDrive - Des Moines University\4-DMU-Research\g-IA-opioid\git"

import delimited "cdc-wonder.csv"


rename rate ue

bysort fips: gen obs_count = _N
tab obs_count  // Should show all groups have 26

gen treated=0
replace treated=1 if (fips==19 | fips==22 | fips==28) & year>=2022
gen iowa=0
replace iowa=1 if fips==19
xtset fips year


sum adj_rate if state=="Iowa" & year==2023

gen l_adj=L.adj_rate
gen l_other=L.otheradjusted
gen l_ue=L.ue

reghdfe adj_rate i.treated c.otheradjusted c.l_adj c.l_other c.ue c.l_ue c.year##i.iowa [fw=pop] if fips!=22 & fips!=28 , vce(cluster fips) absorb(year fips)

permute treated _b[treated], reps(1000): ///
    areg adj_rate treated c.otheradjusted c.l_adj c.l_other c.ue c.l_ue ///
         c.year##i.iowa i.year [fw=pop] , absorb(fips) vce(cluster fips)
		 
		 
		 
****sens****
***multiple treatment period indicators****
reghdfe adj_rate 1.iowa#(2022.year 2023.year 2024.year) c.otheradjusted c.l_adj c.l_other c.ue c.l_ue c.year#i.iowa [fw=pop] if fips!=22 & fips!=28 , vce(cluster fips) absorb(year fips)

****test did imputation*****
gen c_yi=year*iowa

didregress (adj_rate c.otheradjusted c.l_adj c.l_other c.ue c.l_ue c.c_yi) (treated) [fw=pop], group(fips) time(year)

reghdfe adj_rate i.treated c.otheradjusted c.l_adj c.l_other c.ue c.l_ue c.year##i.iowa [fw=pop] , vce(cluster fips) absorb(year fips)

bysort fips (year): egen gvar_bjs = min(cond(treated == 1, year, .))

tab gvar_bjs, missing

did_imputation adj_rate fips year gvar_bjs [aw=pop] ///
    if fips != 22 & fips != 28, ///
    controls(otheradjusted l_adj l_other ue l_ue) ///
    cluster(fips) ///
    autosample minn(0) tol(100)

xtset fips year

reg adj_rate c.otheradjusted c.l_adj c.l_other c.ue c.l_ue c.year##i.iowa i.fips i.year [fw=pop] , vce(cluster fips) 

*created weighted rate outcome for sdid
predict r_adj , resid 

sdid r_adj fips year treated if year!=2000 , vce(placebo) reps(999) covariates(otheradjusted l_adj l_other ue l_ue c_yi)



*****set up triple difference****

* ============================================================
* CREATE STACKED / LONG DATASET
* ============================================================

preserve

* Each state-year will now have 2 observations
expand 2, gen(_outcome_copy)

* Indicator:
* 1 = overdose mortality
* 0 = other/non-overdose mortality
gen overdose_outcome = (_outcome_copy == 0)

label define outcome_lbl ///
    0 "Other mortality" ///
    1 "Overdose mortality"

label values overdose_outcome outcome_lbl

* Combined outcome
gen outcome = .
replace outcome = adj_rate       if overdose_outcome == 1
replace outcome = otheradjusted  if overdose_outcome == 0

* Corresponding lagged outcome
gen lag_outcome = .
replace lag_outcome = l_adj      if overdose_outcome == 1
replace lag_outcome = l_other    if overdose_outcome == 0

drop _outcome_copy

order fips year overdose_outcome outcome lag_outcome

sort fips year overdose_outcome

save "iowa_overdose_other_long.dta", replace

clear all

use "iowa_overdose_other_long.dta"

gen post = year >= 2022
gen ddd=iowa*post*overdose_outcome

didregress (outcome c.lag_outcome ue l_ue i.iowa#c.year i.iowa#i.overdose_outcome#c.year i.overdose_outcome#c.year) (ddd) [fweight = pop] if fips != 22 & fips != 28 & year!=2000, group(fips overdose_outcome) time(year) 

bysort iowa year: egen mean_nontarget = ///
    mean(cond(overdose_outcome==0, outcome, .))

* Transformed outcome
gen diff = outcome - mean_nontarget


didregress (diff c.lag_outcome ue l_ue i.iowa#c.year) (ddd) [fweight = pop] if fips != 22 & fips != 28 & year!=2000 & overdose_outcome==1, group(fips) time(year) 

reg diff c.otheradjusted c.l_adj c.ue c.l_ue c.year##i.iowa i.fips i.year [fw=pop] if fips != 22 & fips != 28 & year!=2000 & overdose_outcome==1, vce(cluster fips) 

*created weighted rate outcome for sdid

predict r_diff, resid


sdid r_diff fips year ddd if fips != 22 & fips != 28 & year!=2000 & overdose_outcome==1, ///
    vce(placebo) seed(12345) covariates(otheradjusted l_adj l_other ue l_ue c_yi) reps(999)
