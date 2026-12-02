*================================================
* File: tabA2.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Summary statistics — Table A2
* Inputs: $intermediate/JNRR_qcew19_msczes.dta, $intermediate/JNRR_qcew19_bcpes.dta,
*         $intermediate/JNRR_cbp_msczes.dta, $intermediate/JNRR_cbp_bcpes.dta
* Outputs: $tables/tabA2.tex
* Prerequisites: Run 1_JNRR_path_master.do, scripts 2 and 4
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


* 2. MSCZ

frame create cbp_msczes
frame change cbp_msczes

use "$intermediate/JNRR_cbp_msczes.dta", clear
keep if control_total==1


* 3. BCP

frame create cbp_bcpes
frame change cbp_bcpes

use "$intermediate/JNRR_cbp_bcpes.dta", clear
keep if control_total==1
	

* 2. MSCZ

frame create qcew_msczes
frame change qcew_msczes

use "$intermediate/JNRR_qcew19_msczes.dta", clear
keep if control_total==1


* 3. BCP

frame create qcew_bcpes
frame change qcew_bcpes

use "$intermediate/JNRR_qcew19_bcpes.dta", clear
keep if control_total==1


****************************************************
* tabA2.tex: write decomposition table automatically
****************************************************

* --- SETTINGS ---
local Hs 4 5 6 7 8 9
local FE "pair_id_num##year"
local CL "statefips"

* --- Output file ---
tempname fh
file open `fh' using "$tables/tabA2.tex", write replace text

file write `fh' "\begin{tabular}{@{\extracolsep{0pt}}lcccc@{}}" _n
file write `fh' "\hline \hline" _n
file write `fh' "\centering" _n
file write `fh' "& \multicolumn{2}{c}{\textbf{Coefficient}} & \multicolumn{2}{c}{\textbf{Pooled-estimate weight}} \\" _n
file write `fh' "\vspace{-0.55cm}" _n
file write `fh' "& & &  \\" _n
file write `fh' "\cmidrule(l){2-3} \cmidrule(l){4-5}" _n
file write `fh' "Year	&	Log earnings	&	Log emp. rate	&	Weight	&	Cumulative	\\" _n
file write `fh' "\hline" _n
file write `fh' "\vspace{-0.3cm}" _n
file write `fh' "\\" _n

* --- Section metadata (writes only if frame exists) ---
local nsec = 4
local frame1 "qcew_msczes"
local title1 "A. DRBS's QCEW -- MSCZ pairs sample"
local frame2 "qcew_bcpes"
local title2 "B. DRBS's QCEW -- BC pairs sample"
local frame3 "cbp_msczes"
local title3 "C. JNR's CBP -- MSCZ pairs sample"
local frame4 "cbp_bcpes"
local title4 "D. JNR's CBP -- BC pairs sample"

forvalues s = 1/`nsec' {

	local fr = "`frame`s''"
	local tt = "`title`s''"

	* skip if frame doesn't exist
	capture frame change `fr'
	if (_rc != 0) continue

	* section header
	file write `fh' " \multicolumn{5}{@{\extracolsep{\fill}}l}{\textcolor{ChadRed}{\underline{\textbf{\emph{`tt'}}}}} \\" _n
	file write `fh' "\vspace{-0.35cm}							\\" _n

	preserve
		* match pooled sample used in your decomposition printout
		quietly keep if (event_combined == 1 | clean_control == 1)
		quietly keep if !missing(lepop75_dif)

		* m_i = number of available post horizons for each row
		capture drop m
		egen m = rownonmiss(lepop75_dif4 lepop75_dif5 lepop75_dif6 lepop75_dif7 lepop75_dif8 lepop75_dif9)

		* residualize D once on pooled sample: Dtilde and DEN = sum(Dtilde^2)
		capture drop Dtilde D2
		quietly reghdfe event_combined, absorb(`FE') resid nocons
		predict double Dtilde, resid
		gen double D2 = Dtilde^2
		quietly summarize D2, meanonly
		scalar DEN = r(sum)

		****************************************************
		* 1) Earnings: beta_h, omega_h, kappa_h
		****************************************************
		scalar SUM_wb_e = 0
		scalar SUM_k_e  = 0

		foreach h of local Hs {
			gen byte __obs = !missing(learn75_dif`h')

			quietly reghdfe learn75_dif`h' event_combined if __obs==1, ///
				absorb(`FE') cluster(`CL') resid
			scalar bE_`h' = _b[event_combined]
			quietly predict double __uh if e(sample), resid

			* residualize D in horizon sample to get Dtilde^(h)
			quietly reghdfe event_combined if __obs==1, absorb(`FE') resid nocons
			quietly predict double __Dtilde_h if e(sample), resid

			* omega_h = sum((1/m)*Dtilde*Dtilde_h) / DEN
			gen double __w    = (1/m) if __obs==1
			gen double __wnum = __w * Dtilde * __Dtilde_h
			quietly summarize __wnum, meanonly
			scalar om_`h' = r(sum)/DEN

			* kappa_h = sum((1/m)*Dtilde*u_h) / DEN
			gen double __knum = __w * Dtilde * __uh
			quietly summarize __knum, meanonly
			scalar kapE_`h' = r(sum)/DEN

			scalar SUM_wb_e = SUM_wb_e + om_`h' * bE_`h'
			scalar SUM_k_e  = SUM_k_e  + kapE_`h'

			drop __obs __uh __Dtilde_h __w __wnum __knum
		}

		****************************************************
		* 2) Employment rate: beta_h, kappa_h (reuse omega_h)
		****************************************************
		scalar SUM_wb_p = 0
		scalar SUM_k_p  = 0

		foreach h of local Hs {
			gen byte __obs = !missing(lepop75_dif`h')

			quietly reghdfe lepop75_dif`h' event_combined if __obs==1, ///
				absorb(`FE') cluster(`CL') resid
			scalar bP_`h' = _b[event_combined]
			quietly predict double __uh if e(sample), resid

			gen double __w    = (1/m) if __obs==1
			gen double __knum = __w * Dtilde * __uh
			quietly summarize __knum, meanonly
			scalar kapP_`h' = r(sum)/DEN

			scalar SUM_wb_p = SUM_wb_p + om_`h' * bP_`h'
			scalar SUM_k_p  = SUM_k_p  + kapP_`h'

			drop __obs __uh __w __knum
		}

		****************************************************
		* 3) Write the 0..5 rows (h=4..9) + summary lines
		****************************************************
		scalar CUM = 0
		forvalues i = 1/6 {
			local h : word `i' of `Hs'
			local yr = `i' - 1

			scalar CUM = CUM + om_`h'

			local be  : display %6.3f scalar(bE_`h')
			local bp  : display %6.3f scalar(bP_`h')
			local om  : display %6.3f scalar(om_`h')
			local cum : display %6.3f scalar(CUM)

			file write `fh' "`yr'	&	`be'		&	`bp'	&	`om'	&	`cum'	\\" _n
		}

		local wbe : display %6.3f SUM_wb_e
		local wbp : display %6.3f SUM_wb_p
		local ke  : display %6.3f SUM_k_e
		local kp  : display %6.3f SUM_k_p

		* leave last two columns blank explicitly (5-col table)
		file write `fh' "Weighted avg. & `wbe' & `wbp' &  &  \\" _n
		file write `fh' "Cov. term & `ke' & `kp' &  &  \\" _n
		file write `fh' "\vspace{-0.1cm}  \\" _n

	restore
}

file write `fh' " \hline\hline" _n
file write `fh' " \end{tabular}" _n
file close `fh'

