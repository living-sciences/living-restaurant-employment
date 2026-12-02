*================================================
* File: figureA1.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Ever-treated vs never-treated state trends — Figure A1
* Inputs: $clean/qcew/qcew_annual_clean_state_fig_A1.dta,
*         $raw/jnr-cbp/cbp_czone_state_20ind_sample.dta
* Outputs: $figures/figureA1a_qcew.pdf, $figures/figureA1b_qcew.pdf,
*          $figures/figureA1a_cbp.pdf, $figures/figureA1b_cbp.pdf
* Prerequisites: Run 1_JNRR_path_master.do
*================================================
clear all

************************************************
* Loading sample and cleaning
************************************************

use "$clean/qcew/qcew_annual_clean_state_fig_A1.dta", clear

gen epop55 = annual_avg_emplvl55/pop
gen lmw = ln(mw)
gen lepop55 = ln(epop55)
gen lemp55=ln(annual_avg_emplvl55)
gen emp55=annual_avg_emplvl55

gen high_mw_tag = .
bys statefips (year): replace high_mw_tag = 1 if mw > mw[_n - 1] & mw > fed_mw
bys statefips (year): egen treat = max(high_mw_tag)
replace treat = 0 if mi(treat) & ~mi(mw)

frame copy default collapsed
frame change collapsed


collapse (sum) emp55 pop, by(treat year)
gen lemp=log(emp55)
gen lepop=log(emp55/pop)
drop emp55 pop
reshape wide lemp lepop, i(year) j(treat)

twoway (line lemp1 year, lc(blue) ) (line lemp0 year, lc(red) lpattern(shortdash)), ytitle("Log restaurant employment") xtitle("Year") xlabel(1990(5)2020) scheme(s1color) legend(off) title(QCEW)
gr export "$figures/figureA1a_qcew.pdf", replace

corr lemp0 lemp1
tsset year
gen dlemp0=lemp0-L.lemp0
gen dlemp1=lemp1-L.lemp1
corr dlemp0 dlemp1

gen dlepop0=lepop0-L.lepop0
gen dlepop1=lepop1-L.lepop1

gen lempdif=lemp1-lemp0
gen lepopdif=lepop1-lepop0

twoway (line lempdif year, yaxis(1) lc(blue) ytitle("Log restaurant employment difference")) (line lepopdif year, yaxis(2) lc(red) lpattern(shortdash) ytitle("Log restaurant employment rate difference", axis(2))), xtitle("Year") xlabel(1990(5)2020) scheme(s1color) legend(off) title(QCEW)
gr export "$figures/figureA1b_qcew.pdf", replace


************************************************
* CBP
************************************************


use "$raw/jnr-cbp/cbp_czone_state_20ind_sample.dta", clear

*Drop DC (Sample excludes DC, Hawaii, and Alaska -- keep rest of country)
drop if czone==11304 & state==11

*Keep restaurants
keep if wagerank90==1

*STATES THAT WERE ALWAYS BOUND BY FED MIN WAGE (FED=1)
gen fed=0
replace fed=1 if state==1 | state==13 | state==16 | state==18 | state==20 | state==21 | state==22 | state==28 | state==38 | state==40 | state==45 | state==47 | state==48 | state==49 | state==51 | state==56

 *Sample excludes DC, Hawaii, and Alaska -- keep rest of country

collapse (sum) emp workagepop, by(year fed)

gen emppop=emp/workagepop
tsset year fed

foreach k in "emp"  "emppop" {

gen l`k'=log(`k')
}

gen treat=1-fed
gen lepop=log(emppop)
keep year lemp lepop treat


reshape wide lemp lepop, i(year) j(treat)

twoway (line lemp1 year, lc(blue) ) (line lemp0 year, lc(red) lpattern(shortdash)), ytitle("Log restaurant employment") xtitle("Year") xlabel(1990(5)2015) scheme(s1color) legend(off) title(CBP)
gr export "$figures/figureA1a_cbp.pdf", replace


corr lemp0 lemp1
tsset year
gen dlemp0=lemp0-L.lemp0
gen dlemp1=lemp1-L.lemp1
corr dlemp0 dlemp1

gen lempdif=lemp1-lemp0
gen lepopdif=lepop1-lepop0

 twoway (line lempdif year, yaxis(1) lc(blue) ytitle("Log restaurant employment difference")) (line lepopdif year, yaxis(2) lc(red) lpattern(shortdash) ytitle("Log restaurant employment rate difference", axis(2)) ylabel(-0.06(.02)0.06, axis(2))), xtitle("Year") xlabel(1990(5)2015) scheme(s1color) legend(off) title(CBP)
gr export "$figures/figureA1b_cbp.pdf", replace
