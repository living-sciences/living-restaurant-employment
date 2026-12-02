*================================================
* File: figureA10.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: QCEW stacked DID robustness — Figure A15
* Inputs: $intermediate/JNRR_qcew19_msczes.dta, $intermediate/JNRR_qcew19_bcpes.dta
* Outputs: $figures/figureA10.pdf
* Prerequisites: Run 1_JNRR_path_master.do and 2_JNRR_create_events_qcew19.do
* ADAPTED FROM DRBS'S 06_EVENT_STUDY_QCEW.DO
*================================================
clear all


**************************************************************************
* Part 1: Create different frames for analysis
**************************************************************************


/* This is a large do file, so if you want to just replicate particular 
exhibits, you should run Part 1 of the code, so that you have all frames
saved, and then in Part 2, you can just jump to the relevant portion and run
that */

************************************************
* Loading different samples
************************************************

foreach db in "qcew"  {


* 1. MSCZ
frame create `db'_msczes
frame change `db'_msczes

use "$intermediate/JNRR_`db'19_msczes.dta", clear
keep if control_total==1



* 2. BCP

frame create `db'_bcpes
frame change `db'_bcpes

use "$intermediate/JNRR_`db'19_bcpes.dta", clear
keep if control_total==1

	
* 3. MSCZ-NO MICHIGAN

frame create `db'_mscznm
frame change `db'_mscznm

use "$intermediate/JNRR_`db'19_msczes.dta", clear
keep if control_total==1
gen event_state=event_combined*statefips
bys pair_id year: egen event_state2=total(event_state)
drop if (event_state2==26 )  & year==2014


* 4. BCP-NO MICHIGAN

frame create `db'_bcpnm
frame change `db'_bcpnm

use "$intermediate/JNRR_`db'19_bcpes.dta", clear
keep if control_total==1
gen event_state=event_combined*statefips
bys pair_id year: egen event_state2=total(event_state)
drop if (event_state2==26 )  & year==2014


***************************************************
* Event study figures
***************************************************

set level 95

* Standard figures

* Regressions

local f = 1
foreach frame in  `db'_mscznm `db'_bcpnm `db'_msczes `db'_bcpes {
	frame change `frame'

	local a = "pair_id_num##year"
	foreach var in lepop75 lemp75 {
		forvalues i = 1/9 {
			reghdfe `var'_dif`i' event_combined if (event_combined == 1 | clean_control == 1) [aw=pop] ///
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
		
		gen eventtime = _n - 4
		frame change `frame'
	}
local ++f
}



* figures


frame `db'_mscznm_lepop75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.06(0.02)0.02, labsize(vsmall)) title(A. Log Emp. Rate (MSCZ - No Michigan Event), size(small)) ///
name(`db'_nm_emp_mscz, replace)

frame `db'_bcpnm_lepop75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.06(0.02)0.02, labsize(vsmall)) title(B. Log Emp. Rate (BC - No Michigan Event), size(small)) ///
name(`db'_nm_emp_bcp, replace)

frame `db'_mscznm_lemp75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.08(0.02)0.02, labsize(vsmall)) title(C. Log Emp. (MSCZ - No Michigan Event), size(small)) ///
name(`db'_nm_lemp_mscz, replace)

frame `db'_bcpnm_lemp75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.08(0.02)0.02, labsize(vsmall)) title(D. Log Emp. (BC - No Michigan Event), size(small)) ///
name(`db'_nm_lemp_bcp, replace)

frame `db'_msczes_lemp75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.08(0.02)0.02, labsize(vsmall)) title(E. Log Employment (MSCZ pairs sample), size(small)) ///
name(`db'_es_lemp_mscz, replace)

frame `db'_bcpes_lemp75: twoway (connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.08(0.02)0.02, labsize(vsmall)) title(F. Log Employment (BC pairs sample), size(small)) ///
name(`db'_es_lemp_bcp, replace)


graph combine   `db'_nm_emp_mscz `db'_nm_emp_bcp `db'_nm_lemp_mscz `db'_nm_lemp_bcp `db'_es_lemp_mscz `db'_es_lemp_bcp , rows(3) ysize(8) xsize(7)

graph export "$figures/figureA10.pdf", replace



}
