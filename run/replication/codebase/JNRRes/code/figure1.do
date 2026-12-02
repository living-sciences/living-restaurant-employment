*================================================
* File: figure1.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Unweighted event-study plot — CBP 1990-2016
* Inputs: $intermediate/JNRR_cbp_msczes.dta, $intermediate/JNRR_cbp_bcpes.dta
* Outputs: $figures/figure1.pdf
* Prerequisites: Run 1_JNRR_path_master.do and 4_JNRR_create_events_cbp.do
*================================================
clear all


foreach db in "cbp" {

************************************************
* Load data
************************************************

frame create `db'_msczes
frame change `db'_msczes
use "$intermediate/JNRR_`db'_msczes.dta", clear
keep if control_total==1

frame create `db'_bcpes
frame change `db'_bcpes
use "$intermediate/JNRR_`db'_bcpes.dta", clear
keep if control_total==1


************************************************
* Regressions: unweighted
************************************************

foreach frame in `db'_msczes `db'_bcpes {
	frame change `frame'

	local a = "pair_id_num##year"
	foreach var in lmw lepop75 learn75 {

		forvalues i = 1/9 {
			reghdfe `var'_dif`i' event_combined if (event_combined == 1 | clean_control == 1) ///
			, a(`a') cluster(statefips)

			if `i' == 1 {
				matrix `frame'_`var' = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
			}
			else {
				matrix tmp = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
				matrix `frame'_`var' = (`frame'_`var' \ tmp)
			}
		}

		frame create `frame'_`var'
		frame change `frame'_`var'
		svmat `frame'_`var', names(est)

		foreach v in est2 est3 {
			replace `v' = 0 if mi(`v')
		}

		gen eventtime = _n - 4

		frame change `frame'
	}
}


************************************************
* Figures
************************************************

frame `db'_msczes_lmw: twoway ///
(connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(A. Log Minimum Wage (MSCZ pairs sample), size(small)) ///
name(`db'_mw_mscz, replace)

frame `db'_bcpes_lmw: twoway ///
(connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(B. Log Minimum Wage (BC pairs sample), size(small)) ///
name(`db'_mw_bcp, replace)

frame `db'_msczes_learn75: twoway ///
(connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log earnings", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.06(0.03)0.12, labsize(vsmall)) title(C. Log Earnings (MSCZ pairs sample), size(small)) ///
name(`db'_earn_mscz, replace)

frame `db'_bcpes_learn75: twoway ///
(connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log earnings", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.06(0.03)0.12, labsize(vsmall)) title(D. Log Earnings (BC pairs sample), size(small)) ///
name(`db'_earn_bcp, replace)

frame `db'_msczes_lepop75: twoway ///
(connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.3(0.05)0.05, labsize(vsmall)) title(E. Log Employment Rate (MSCZ pairs sample), size(small)) ///
name(`db'_emp_mscz, replace)

frame `db'_bcpes_lepop75: twoway ///
(connected est1 eventtime, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap est2 est3 eventtime, lcolor(blue*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.3(0.05)0.05, labsize(vsmall)) title(F. Log Employment Rate (BC pairs sample), size(small)) ///
name(`db'_emp_bcp, replace)

graph combine `db'_mw_mscz `db'_mw_bcp `db'_earn_mscz `db'_earn_bcp `db'_emp_mscz `db'_emp_bcp, ///
rows(3) ysize(8) xsize(7)

graph export "$figures/figure1.pdf", replace


}
