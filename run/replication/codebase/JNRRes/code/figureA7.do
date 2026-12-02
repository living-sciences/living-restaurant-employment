*================================================
* File: figureA7.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: CBP extended pre-period event study — Figure A9
* Inputs: $intermediate/JNRR_cbp_msczes_extpre.dta,
*         $intermediate/JNRR_cbp_bcpes_extpre.dta
* Outputs: $figures/figureA7.pdf
* Prerequisites: Run 1_JNRR_path_master.do and 5_JNRR_create_events_cbp_extpre.do
* ADAPTED FROM DRBS'S 06_EVENT_STUDY_QCEW.DO
*================================================
clear all

************************************************
* Loading different samples
************************************************

foreach db in  "cbp" {
	


frame create `db'_msczes
frame change `db'_msczes

use "$intermediate/JNRR_`db'_msczes_extpre.dta", clear
keep if control_total==1


frame create `db'_bcpes
frame change `db'_bcpes

use "$intermediate/JNRR_`db'_bcpes_extpre.dta", clear
keep if control_total==1



***************************************************
* Event study figures
***************************************************


* Standard figures

* Regressions

local f = 1
foreach frame in `db'_msczes `db'_bcpes {
	frame change `frame'
	
	local a = "pair_id_num##year"
	foreach var in lmw lepop75 learn75 {
		forvalues i = 1/14 {
			reghdfe `var'_dif`i' event_combined if (event_combined == 1 | clean_control == 1) ///
			, a(`a') cluster(statefips)
			
			if `i' == 1 {
				matrix `frame'_`var' = (r(table)[1,1], r(table)[5,1],r(table)[6,1])
			}
			
			else {
				matrix `frame'_`var'`i' = (r(table)[1,1], r(table)[5,1],r(table)[6,1])
				matrix `frame'_`var' = (`frame'_`var' \ `frame'_`var'`i')
			}
		}
		
		frame create `frame'_`var'
		frame change `frame'_`var'
		svmat `frame'_`var',names(est)
		
		foreach v in est2 est3 {
			replace `v' = 0 if mi(`v')
		}
		
		gen eventtime = _n - 9
		frame change `frame'
	}
local ++f
}



* figures
frame `db'_msczes_lmw: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-8(1)5, labsize(vsmall)) ///
ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
yline(0) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(A. Log Minimum Wage (MSCZ pairs sample), size(small)) ///
name(`db'_es_mw_mscz, replace)

frame `db'_bcpes_lmw: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-8(1)5, labsize(vsmall)) ///
ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
yline(0) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(B. Log Minimum Wage (BC pairs sample), size(small)) ///
name(`db'_es_mw_bcp, replace)

frame `db'_msczes_learn75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-8(1)5, labsize(vsmall)) ///
ytitle("Change in" "log earnings", size(small)) legend(off) ///
yline(0) ylabel(-0.15(0.05)0.15, labsize(vsmall)) title(C. Log Earnings (MSCZ pairs sample), size(small)) ///
name(`db'_es_earn_mscz, replace)

frame `db'_msczes_lepop75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-8(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0) ylabel(-0.3(0.05)0.05, labsize(vsmall)) title(E. Log Employment Rate (MSCZ pairs sample), size(small)) ///
name(`db'_es_emp_mscz, replace)

frame `db'_bcpes_learn75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-8(1)5, labsize(vsmall)) ///
ytitle("Change in" "log earnings", size(small)) legend(off) ///
yline(0) ylabel(-0.15(0.05)0.15, labsize(vsmall)) title(D. Log Earnings (BC pairs sample), size(small)) ///
name(`db'_es_earn_bcp, replace)

frame `db'_bcpes_lepop75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-8(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0) ylabel(-0.3(0.05)0.05, labsize(vsmall)) title(F. Log Employment Rate (BC pairs sample), size(small)) ///
name(`db'_es_emp_bcp, replace)

graph combine `db'_es_mw_mscz `db'_es_mw_bcp `db'_es_earn_mscz `db'_es_earn_bcp `db'_es_emp_mscz `db'_es_emp_bcp, rows(3) ysize(8) xsize(7)

graph export "$figures/figureA7.pdf", replace



}
