*================================================
* File: figureA4.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Combined unweighted + weighted event-study plot — CBP 2000-2016
* Inputs: $intermediate/JNRR_cbp_msczes_00.dta, $intermediate/JNRR_cbp_bcpes_00.dta
* Outputs: $figures/figureA4.pdf
* Prerequisites: Run 1_JNRR_path_master.do and 4_JNRR_create_events_cbp.do
* NOTE: MSCZ 2000-2016 sample only has horizons up to h=4 (dif1..dif8)
*================================================
clear all


foreach db in "cbp" {

************************************************
* Load data
************************************************

frame create `db'_msczes_00
frame change `db'_msczes_00
use "$intermediate/JNRR_`db'_msczes_00.dta", clear
keep if control_total==1

frame create `db'_bcpes_00
frame change `db'_bcpes_00
use "$intermediate/JNRR_`db'_bcpes_00.dta", clear
keep if control_total==1


************************************************
* Regressions: BCP sample (dif1..dif9)
************************************************

foreach frame in `db'_bcpes_00 {
	frame change `frame'

	local a = "pair_id_num##year"
	foreach var in lmw lepop75 learn75 {

		* Unweighted
		forvalues i = 1/9 {
			reghdfe `var'_dif`i' event_combined if (event_combined == 1 | clean_control == 1) ///
			, a(`a') cluster(statefips)

			if `i' == 1 {
				matrix `frame'_`var'_uw = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
			}
			else {
				matrix tmp = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
				matrix `frame'_`var'_uw = (`frame'_`var'_uw \ tmp)
			}
		}

		* Weighted
		forvalues i = 1/9 {
			reghdfe `var'_dif`i' event_combined if (event_combined == 1 | clean_control == 1) [aw=pop] ///
			, a(`a') cluster(statefips)

			if `i' == 1 {
				matrix `frame'_`var'_w = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
			}
			else {
				matrix tmp = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
				matrix `frame'_`var'_w = (`frame'_`var'_w \ tmp)
			}
		}

		* Store results in combined frame
		frame create `frame'_`var'
		frame change `frame'_`var'
		svmat `frame'_`var'_uw, names(uw)
		svmat `frame'_`var'_w, names(w)

		foreach v in uw2 uw3 w2 w3 {
			replace `v' = 0 if mi(`v')
		}

		gen eventtime = _n - 4
		gen eventtime_uw = eventtime - 0.1
		gen eventtime_w  = eventtime + 0.1

		frame change `frame'
	}
}


************************************************
* Regressions: MSCZ sample (dif1..dif8 only)
************************************************

foreach frame in `db'_msczes_00 {
	frame change `frame'

	local a = "pair_id_num##year"
	foreach var in lmw lepop75 learn75 {

		* Unweighted
		forvalues i = 1/8 {
			reghdfe `var'_dif`i' event_combined if (event_combined == 1 | clean_control == 1) ///
			, a(`a') cluster(statefips)

			if `i' == 1 {
				matrix `frame'_`var'_uw = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
			}
			else {
				matrix tmp = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
				matrix `frame'_`var'_uw = (`frame'_`var'_uw \ tmp)
			}
		}

		* Weighted
		forvalues i = 1/8 {
			reghdfe `var'_dif`i' event_combined if (event_combined == 1 | clean_control == 1) [aw=pop] ///
			, a(`a') cluster(statefips)

			if `i' == 1 {
				matrix `frame'_`var'_w = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
			}
			else {
				matrix tmp = (r(table)[1,1], r(table)[5,1], r(table)[6,1])
				matrix `frame'_`var'_w = (`frame'_`var'_w \ tmp)
			}
		}

		* Store results in combined frame
		frame create `frame'_`var'
		frame change `frame'_`var'
		svmat `frame'_`var'_uw, names(uw)
		svmat `frame'_`var'_w, names(w)

		foreach v in uw2 uw3 w2 w3 {
			replace `v' = 0 if mi(`v')
		}

		gen eventtime = _n - 4
		gen eventtime_uw = eventtime - 0.1
		gen eventtime_w  = eventtime + 0.1

		frame change `frame'
	}
}


************************************************
* Figures
************************************************

frame `db'_msczes_00_lmw: twoway ///
(connected uw1 eventtime_uw, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap uw2 uw3 eventtime_uw, lcolor(blue*0.5)) ///
(connected w1 eventtime_w, lcolor(cranberry) mcolor(cranberry) msymbol(D) msize(small) lpattern(solid)) ///
(rcap w2 w3 eventtime_w, lcolor(cranberry*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(A. Log Minimum Wage (MSCZ pairs sample), size(small)) ///
name(`db'_mw_mscz, replace)

frame `db'_bcpes_00_lmw: twoway ///
(connected uw1 eventtime_uw, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap uw2 uw3 eventtime_uw, lcolor(blue*0.5)) ///
(connected w1 eventtime_w, lcolor(cranberry) mcolor(cranberry) msymbol(D) msize(small) lpattern(solid)) ///
(rcap w2 w3 eventtime_w, lcolor(cranberry*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(B. Log Minimum Wage (BC pairs sample), size(small)) ///
name(`db'_mw_bcp, replace)

frame `db'_msczes_00_learn75: twoway ///
(connected uw1 eventtime_uw, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap uw2 uw3 eventtime_uw, lcolor(blue*0.5)) ///
(connected w1 eventtime_w, lcolor(cranberry) mcolor(cranberry) msymbol(D) msize(small) lpattern(solid)) ///
(rcap w2 w3 eventtime_w, lcolor(cranberry*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log earnings", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.1(0.05)0.15, labsize(vsmall)) title(C. Log Earnings (MSCZ pairs sample), size(small)) ///
name(`db'_earn_mscz, replace)

frame `db'_bcpes_00_learn75: twoway ///
(connected uw1 eventtime_uw, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap uw2 uw3 eventtime_uw, lcolor(blue*0.5)) ///
(connected w1 eventtime_w, lcolor(cranberry) mcolor(cranberry) msymbol(D) msize(small) lpattern(solid)) ///
(rcap w2 w3 eventtime_w, lcolor(cranberry*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log earnings", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.1(0.05)0.15, labsize(vsmall)) title(D. Log Earnings (BC pairs sample), size(small)) ///
name(`db'_earn_bcp, replace)

frame `db'_msczes_00_lepop75: twoway ///
(connected uw1 eventtime_uw, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap uw2 uw3 eventtime_uw, lcolor(blue*0.5)) ///
(connected w1 eventtime_w, lcolor(cranberry) mcolor(cranberry) msymbol(D) msize(small) lpattern(solid)) ///
(rcap w2 w3 eventtime_w, lcolor(cranberry*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.4(0.1)0.1, labsize(vsmall)) title(E. Log Employment Rate (MSCZ pairs sample), size(small)) ///
name(`db'_emp_mscz, replace)

frame `db'_bcpes_00_lepop75: twoway ///
(connected uw1 eventtime_uw, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
(rcap uw2 uw3 eventtime_uw, lcolor(blue*0.5)) ///
(connected w1 eventtime_w, lcolor(cranberry) mcolor(cranberry) msymbol(D) msize(small) lpattern(solid)) ///
(rcap w2 w3 eventtime_w, lcolor(cranberry*0.5)), ///
xtitle(Years around MW increase event, size(small)) xlabel(-3(1)5, labsize(vsmall)) ///
ytitle("Change in" "log employment rate", size(small)) legend(off) ///
yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.4(0.1)0.1, labsize(vsmall)) title(F. Log Employment Rate (BC pairs sample), size(small)) ///
name(`db'_emp_bcp, replace)

graph combine `db'_mw_mscz `db'_mw_bcp `db'_earn_mscz `db'_earn_bcp `db'_emp_mscz `db'_emp_bcp, ///
rows(3) ysize(8) xsize(7)

graph export "$figures/figureA4.pdf", replace


}
