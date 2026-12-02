*================================================
* File: tab1.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: CBP event-study estimates — Table 1
* Inputs: $intermediate/JNRR_cbp_*.dta
* Outputs: $tables/tab1.tex
* Prerequisites: Run 1_JNRR_path_master.do and 4_JNRR_create_events_cbp.do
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

foreach db in "cbp" {
	

* 2. MSCZ

frame create `db'_msczes
frame change `db'_msczes

use "$intermediate/JNRR_`db'_msczes.dta", clear
keep if control_total==1

frame create `db'_msczes_00
frame change `db'_msczes_00

use "$intermediate/JNRR_`db'_msczes_00.dta", clear
keep if control_total==1

* 3. BCP

frame create `db'_bcpes
frame change `db'_bcpes

use "$intermediate/JNRR_`db'_bcpes.dta", clear
keep if control_total==1


frame create `db'_bcpes_00
frame change `db'_bcpes_00

use "$intermediate/JNRR_`db'_bcpes_00.dta", clear
keep if control_total==1


*** FULL POST-TREATMENT WINDOWS ***

* 4. MSCZ

frame create `db'_msczfull
frame change `db'_msczfull

use "$intermediate/JNRR_`db'_msczfull.dta", clear
keep if control_total==1


* 5. BCP

frame create `db'_bcpfull
frame change `db'_bcpfull

use "$intermediate/JNRR_`db'_bcpfull.dta", clear
keep if control_total==1


local f = 1 
foreach frame in `db'_msczes `db'_msczes_00 `db'_msczfull  `db'_bcpes `db'_bcpes_00 `db'_bcpfull {
	
	
	frame `frame' {
		

		local a = "pair_id_num##year "
		
		eststo `frame'_earn_uw: reghdfe learn75_dif event_combined if ///
		(event_combined == 1 | clean_control == 1), a(`a') cluster(statefips)
		eststo `frame'_emp_uw: reghdfe lepop75_dif event_combined if ///
		(event_combined == 1 | clean_control == 1), a(`a') cluster(statefips)
		eststo `frame'_mwe_uw: ivreghdfe lepop75_dif (max_lmw_dif = event_combined) ///
		if (event_combined == 1 | clean_control == 1), a(`a') cluster(statefips)
		eststo `frame'_owe_uw: ivreghdfe lepop75_dif (learn75_dif = event_combined) ///
		if (event_combined == 1 | clean_control == 1), a(`a') cluster(statefips)
		
		eststo `frame'_earn_w: reghdfe learn75_dif event_combined if ///
		(event_combined == 1 | clean_control == 1) [aw=pop], a(`a') cluster(statefips)
		eststo `frame'_emp_w: reghdfe lepop75_dif event_combined if ///
		(event_combined == 1 | clean_control == 1) [aw=pop], a(`a') cluster(statefips)
		eststo `frame'_mwe_w: ivreghdfe lepop75_dif (max_lmw_dif = event_combined) ///
		if (event_combined == 1 | clean_control == 1) [aw=pop], a(`a') cluster(statefips)
		eststo `frame'_owe_w: ivreghdfe lepop75_dif (learn75_dif = event_combined) ///
		if (event_combined == 1 | clean_control == 1) [aw=pop], a(`a') cluster(statefips)		
		
		
		
		preserve
			gen flag = e(sample)
			keep if flag == 1
			keep if event_total == 1 & control_total == 1
			duplicates drop statefips year, force
			count if event_combined == 1
			local events = r(N)
		restore
		estadd local num_events `events'
		
		preserve
			keep if control_total == 1
			collapse (first) control_total, by(pair_id_num year)
			gen x=1
			count if x == 1
			local tpairs = r(N)
		restore
		estadd local num_tpairs `tpairs'
		
		preserve
			keep if control_total == 1
			collapse (first) control_total, by(pair_id_num)
			gen x=1
			count if x == 1
			local dpairs = r(N)
		restore
		estadd local num_dpairs `dpairs'
	
		
		if `f'<=3{
			estadd local fe " "
			estadd local czp_fe "Y"
			estadd local bcp_fe " "
			estadd local gap " "
			estadd local samples " "
			estadd local state_sample " "
			estadd local mscz_sample "Y"
			estadd local bcp_sample " "
		}
		
		if `f'>=4 {
			estadd local fe " "
			estadd local czp_fe " "
			estadd local bcp_fe "Y"
			estadd local gap " "
			estadd local samples " "
			estadd local state_sample " "
			estadd local mscz_sample " "
			estadd local bcp_sample "Y"
		}
		
		
	}
	local ++f
}


* output es table

esttab `db'_msczes_earn_uw `db'_bcpes_earn_uw `db'_msczes_00_earn_uw `db'_bcpes_00_earn_uw `db'_msczfull_earn_uw `db'_bcpfull_earn_uw ///
using "$tables/tab1.tex", replace booktabs b(3) se(3) nomtitles keep(event_combined) ///
varlabels(event_combined "Log earnings") nonote noobs star(* 0.1 ** 0.05 *** 0.01) width(\hsize) ///
mgroups("1990-2016" "2000-2016" "1990-2016 (FP)", pattern(1 0 1 0 1 0) span ///
prefix(\multicolumn{@span}{c}{) suffix(}) erepeat(\cmidrule(lr){@span})) ///
title(Event-study pooled estimates, `db' data) ///
postfoot( ) ///
posthead(\midrule \\ ///
\multicolumn{5}{l}{\textbf{A. Unweighted}} \\ & & & \\)

esttab `db'_msczes_emp_uw `db'_bcpes_emp_uw `db'_msczes_00_emp_uw `db'_bcpes_00_emp_uw `db'_msczfull_emp_uw `db'_bcpfull_emp_uw ///
using "$tables/tab1.tex", append booktabs b(3) se(3) nomtitles keep(event_combined) ///
varlabels(event_combined "Log employment rate") nonote noobs nonum star(* 0.1 ** 0.05 *** 0.01) ///
width(\hsize) prehead( ) posthead( ) postfoot( )

esttab `db'_msczes_mwe_uw `db'_bcpes_mwe_uw `db'_msczes_00_mwe_uw `db'_bcpes_00_mwe_uw `db'_msczfull_mwe_uw `db'_bcpfull_mwe_uw ///
using "$tables/tab1.tex", append booktabs b(3) se(3) nomtitles keep(max_lmw_dif) ///
varlabels(max_lmw_dif "MWE") nonote noobs nonum star(* 0.1 ** 0.05 *** 0.01) ///
width(\hsize) prehead( ) posthead( ) postfoot( )

esttab `db'_msczes_owe_uw `db'_bcpes_owe_uw `db'_msczes_00_owe_uw `db'_bcpes_00_owe_uw `db'_msczfull_owe_uw `db'_bcpfull_owe_uw ///
using "$tables/tab1.tex", append booktabs b(3) se(3) nomtitles keep(learn75_dif) ///
varlabels(learn75_dif "OWE") nonote noobs nonum star(* 0.1 ** 0.05 *** 0.01) ///
width(\hsize) prehead( ) posthead( ) postfoot( )

esttab `db'_msczes_earn_w `db'_bcpes_earn_w `db'_msczes_00_earn_w `db'_bcpes_00_earn_w `db'_msczfull_earn_w `db'_bcpfull_earn_w ///
using "$tables/tab1.tex", append booktabs b(3) se(3) nomtitles keep(event_combined) ///
varlabels(event_combined "Log earnings") nonote noobs nonum star(* 0.1 ** 0.05 *** 0.01) width(\hsize) ///
prehead(\multicolumn{5}{l}{\textbf{B. Weighted by population}} ///
\\ & & & \\) postfoot( ) posthead( )

esttab `db'_msczes_emp_w `db'_bcpes_emp_w `db'_msczes_00_emp_w `db'_bcpes_00_emp_w `db'_msczfull_emp_w `db'_bcpfull_emp_w ///
using "$tables/tab1.tex", append booktabs b(3) se(3) nomtitles keep(event_combined) ///
varlabels(event_combined "Log employment rate") nonote noobs nonum star(* 0.1 ** 0.05 *** 0.01) ///
width(\hsize) prehead( ) posthead( ) postfoot( )

esttab `db'_msczes_mwe_w `db'_bcpes_mwe_w `db'_msczes_00_mwe_w `db'_bcpes_00_mwe_w `db'_msczfull_mwe_w `db'_bcpfull_mwe_w ///
using "$tables/tab1.tex", append booktabs b(3) se(3) nomtitles keep(max_lmw_dif) ///
varlabels(max_lmw_dif "MWE") nonote noobs nonum star(* 0.1 ** 0.05 *** 0.01) ///
width(\hsize) prehead( ) posthead( ) postfoot( )

esttab `db'_msczes_owe_w `db'_bcpes_owe_w `db'_msczes_00_owe_w `db'_bcpes_00_owe_w `db'_msczfull_owe_w `db'_bcpfull_owe_w ///
using "$tables/tab1.tex", append booktabs b(3) se(3) nomtitles keep(learn75_dif) ///
varlabels(learn75_dif "OWE") nonote noobs nonum star(* 0.1 ** 0.05 *** 0.01) width(\hsize) ///
stats(fe czp_fe bcp_fe mscz_sample bcp_sample num_events N num_tpairs num_dpairs, ///
labels("Fixed effects" "MSCZ pair-year" "BC pair-year" ///
 "MSCZ sample" "BCP sample" "Events evaluated" "Observations" "Total treated pairs" "Distinct treated pairs") ///
fmt(%9.0fc)) /// 
prehead( ) posthead( ) ///
postfoot( ///
\hline\hline ///
\end{tabular*} ///
\end{table} ///
)



}
