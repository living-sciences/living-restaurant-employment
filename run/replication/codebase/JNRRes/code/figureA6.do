*================================================
* File: figureA6.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: CBP 20-industry analysis — Figure A8
* Inputs: $clean/cbp/mscz_sample.dta, $clean/cbp/bcp_sample.dta,
*         $raw/other/mw_state_annual_vz.dta, $raw/other/indexed_mw.xlsx
* Outputs: $figures/figureA6.pdf
* Prerequisites: Run 1_JNRR_path_master.do
*================================================
clear all


************************************************
* Loading different samples
************************************************
* MSCZ

frame create msczes
frame change msczes

use "$clean/cbp/mscz_sample.dta", clear


* 3. BCP

frame create bcpes
frame change bcpes

use "$clean/cbp/bcp_sample.dta", clear



************************************************
* Constructing events, post-periods, clean controls
************************************************

* for event study, we use emp/pop as dependent variable instead of using emp 
* as dependent variable and adding pop as control

foreach f in msczes bcpes  {
	frame `f': gen lepop75 = ln(emp75/pop)
}

local f = 1 
foreach frame in msczes bcpes  {
	
	if `f' == 1 {
		local unit = "pair_id_czstate"
	}
	
	if `f' >= 2 {
		local unit = "pair_id_county"
	}
	
	frame change `frame'
	
forvalues i = 1985/1989 {
	insobs 1
	replace year = `i' if _n == _N
}

fillin `unit' year
drop if mi(`unit')
bysort `unit' (statefips): replace statefips = statefips[1] if mi(statefips)
bysort `unit' (pair_id_num): replace pair_id_num = pair_id_num[1] if mi(pair_id_num)
*bysort `unit' (czone): replace czone = czone[1] if mi(czone)

* Merge with minimum wage data (VZ)
* We use data from JNR's replication package for TWFE estimates from CBP for replicability,
* but for the event studies we directly use Vaghul and Zipperer data
merge m:1 statefips year using "$raw/other/mw_state_annual_vz", keep(3) keepusing(max_mw) nogen
replace mw = max_mw
replace lmw = log(mw)
drop max_mw
sort `unit' year


* Prepare MSCZ dataset 

* Create pre-and post-means and difference variables
foreach var in lemp75 learn75 lepop75 lmw lpop lemp_other learn_other {
	forvalues i = 1/5 {
		gen `var'_f`i' = F`i'.`var'
	}
	
	gen `var'_pre = L.`var'
	egen `var'_post = rowmean(`var' `var'_f1 `var'_f2 `var'_f3 `var'_f4 `var'_f5) ///
	if inrange(year, 1998, 2001) | inrange(year, 2010, 2011)
	egen `var'_postb = rowmean(`var' `var'_f1 `var'_f2 `var'_f3 `var'_f4) if ///
	inlist(year, 2002, 2012)
	egen `var'_postc = rowmean(`var' `var'_f1 `var'_f2 `var'_f3) if ///
	inlist(year, 1992, 2003, 2013)
	egen `var'_postd = rowmean(`var' `var'_f1 `var'_f2) if ///
	inlist(year, 1993, 2004, 2014)
	egen `var'_poste = rowmean(`var' `var'_f1) ///
	if inlist(year, 1994, 2005, 2015)
	gen `var'_postf = `var' ///
	if inlist(year, 1995, 2006, 2016)
	
	replace `var'_post = `var'_postb if inlist(year, 2002, 2012)
	replace `var'_post = `var'_postc if inlist(year, 1992, 2003,2013)
	replace `var'_post = `var'_postd if inlist(year, 1993, 2004, 2014)
	replace `var'_post = `var'_poste if inlist(year, 1994, 2005, 2015)
	replace `var'_post = `var'_postf if inlist(year, 1995, 2006, 2016)

	drop `var'_postb `var'_postc `var'_postd `var'_poste `var'_postf
	
	gen `var'_dif = `var'_post - `var'_pre
}

gen max_lmw_dif = .
replace max_lmw_dif = F5.lmw - L.lmw if inrange(year, 1998, 2001) | inrange(year, 2010, 2011)
replace max_lmw_dif = F4.lmw - L.lmw if inlist(year, 2002, 2012)
replace max_lmw_dif = F3.lmw - L.lmw if inlist(year, 1992, 2003, 2013)
replace max_lmw_dif = F2.lmw - L.lmw if inlist(year, 1993, 2004, 2014)
replace max_lmw_dif = F.lmw - L.lmw if inlist(year, 1994, 2005, 2015)
replace max_lmw_dif = lmw - L.lmw if inlist(year,  1995, 2006, 2016)

* Create events
gen initial_event = mw >= 1.05*L.mw & mw >= L.mw + 0.25 & mw > fed_mw

gen admissible_event = initial_event == 1 & ~inlist(year,1990,1991,1996,1997,2007,2008,2009)

gen event_combined = admissible_event == 1 & L.admissible_event == 0 & ///
L2.admissible_event == 0 & L3.admissible_event == 0

preserve
	import excel using "$raw/other/indexed_mw.xlsx", firstrow clear
	tempfile index
	save `index'
restore

merge m:1 statefip using `index', keep(1 3) nogen
gen indexed_mw = year >= index_start


sort `unit' year, stable

gen check1 = event_combined == 1 & L.mw > L2.mw & ///
~inlist(L.year,1990,1991,1996,1997,2007,2008,2009) & L.indexed_mw == 0

replace event_combined = 0 if check1 == 1
replace event_combined = 1 if F.check1 == 1
replace check1 = 1 if F.check1 == 1

gen check2 = event_combined == 1 & check1 == 1 & L.mw > L2.mw & ///
~inlist(L.year,1990,1991,1996,1997,2007,2008,2009) & L.indexed_mw == 0

replace event_combined = 0 if check2 == 1
replace event_combined = 1 if F.check2 == 1
replace check2 = 1 if F.check2 == 1

gen check3 = event_combined == 1 & check2 == 1 & L.mw > L2.mw & ///
~inlist(L.year,1990,1991,1996,1997,2007,2008,2009) & L.indexed_mw == 0

* no states left, so these are our final "provisional" events

* one change for vermont, as even though increase is in an "indexed" period, and small, we know it was a state legislated increase
replace event_combined = 1 if year == 2015 & statefips == 50

/*we manually remove some events that are overlapping with post periods of other
events. There are 2 such instances: Oregon 1998 and 2003; and Rhode Island 1999 and 2004. 
We have to decide whether to keep the latter year only in the former event, 
or let the latter year be a standalone event by itself. We choose the first option
(which amounts to removing the latter event) if the MW increase in the post-period
of the latter event is smaller than the MW increase in the post-period of the former
event. If this is not the case, we keep both events and reduce the post-period of 
the former event by one year (so that the latter event is no longer in the post-period
of the former.) In practice, we choose the first option for both cases 
- i.e their latter events get dropped and get evaluated 
as part of the earlier event. */

replace event_combined = 0 if (statefips == 41 & year == 2003) ///
| (statefips == 44 & year == 2004)

* Create clean controls	
gen mw_increase = mw > L.mw & mw > fed_mw

gen clean_control = 0

replace clean_control = 1 if inlist(year,1995,2006,2016) & ///
L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
& mw_increase == 0

replace clean_control = 1 if inlist(year,1994,2005,2015) & ///
L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
& mw_increase == 0 & F.mw_increase == 0

replace clean_control = 1 if inlist(year,1993,2004,2014) & ///
L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
& mw_increase == 0 & F.mw_increase == 0 & F2.mw_increase == 0

replace clean_control = 1 if inlist(year,1992,2003,2013) & ///
L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
& mw_increase == 0 & F.mw_increase == 0 & F2.mw_increase == 0 & ///
F3.mw_increase == 0

replace clean_control = 1 if inlist(year,2002,2012) & ///
L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
& mw_increase == 0 & F.mw_increase == 0 & F2.mw_increase == 0 & ///
F3.mw_increase == 0 & F4.mw_increase == 0 

replace clean_control = 1 if (inrange(year,1998,2001) ///
| inrange(year,2010,2011)) & L.mw_increase == 0 & L2.mw_increase == 0 & ///
L3.mw_increase == 0 & mw_increase == 0 & F.mw_increase == 0 & ///
F2.mw_increase == 0 & F3.mw_increase == 0 & F4.mw_increase == 0 & ///
F5.mw_increase == 0
		

local ++f
}


***********************************************
* next for longer event study figures (to see pre-trends)

frame copy msczes msczesfig2
frame copy bcpes bcpfig2


local f = 1
foreach frame in msczesfig2 bcpfig2  {
	
	
	if `f' == 1 {
		local unit = "pair_id_czstate"
	}
	
	if `f' >= 2 {
		local unit = "pair_id_county"
	}
	
	frame `frame' {
		foreach var in lepop75 lemp75 learn75 lmw lemp_other lpop {
			forvalues i = 1/3 {
				gen `var'pre`i' = L`i'.`var'
			}
			
			forvalues i = 1/5 {
				gen `var'post`i' = F`i'.`var'
			}
			
			local j = 1
			forvalues i = 3(-1)1 {
				gen _`var'_dif`j' = `var'pre`i' - `var'pre1
				local ++j
			}
			
			gen _`var'_dif4 = `var' - `var'pre1
			
			local j = 5
			forvalues i = 1/5 {
				gen _`var'_dif`j' = `var'post`i' - `var'pre1
				local ++j
			}
			
			forvalues i = 1/9 {
				replace _`var'_dif`i' = . if inlist(year,1990,1991,1996,1997,2007,2008,2009)
			}
			
			replace _`var'_dif9 = . if inrange(year,1992,1995) | inrange(year,2002,2006) | inrange(year,2012,2016)
			replace _`var'_dif8 = . if inrange(year,1992,1995) | inrange(year,2003,2006) | inrange(year,2013,2016)
			replace _`var'_dif7 = . if inrange(year,1993,1995) | inrange(year,2004,2006) | inrange(year,2014,2016)
			replace _`var'_dif6 = . if inrange(year,1994,1995) | inrange(year,2005,2006) | inrange(year,2015,2016)
			replace _`var'_dif5 = . if inlist(year,1995,2006,2016)
			
			forval j = 1990/1998 {
				
				gen _`var'_longpre`j' = `var' if year == `j'
				bys `unit' (year): egen `var'_longpre`j' = mean(_`var'_longpre)
				replace `var'_longpre`j' = . if inlist(year,1990,1991,1996,1997,2007,2008,2009)
			
				drop _`var'_longpre*
			}
			
			
			local j=1
			forvalues i=1990/1998 {
				g `var'_dif`j' = `var'_longpre`i' - `var'pre1
				g `var'_dif`j'_2 = `var'_longpre`i' - `var'pre3
				local ++j
			}
			
			
			forvalues i=1/9 {
				g `var'_dif`j' = _`var'_dif`i'
				local ++j
			}
			
			drop _`var'_dif*
			}
		keep if year >= 2000
	}
	
	local ++f
}



**************************************************
* Pre-trend analysis
**************************************************


*frame drop *learn75 *lemp75 *lepop75 *lmw

local f = 1
foreach frame in  bcpfig2 {
	frame change `frame'
	local a = "pair_id_num##year"
	
	bys pair_id_num year: egen control_total = total(clean_control)
		keep if control_total==1
		
	foreach var in lepop75 learn75 lmw {
		
		replace `var'_dif9 = . if year <= 2001
		replace `var'_dif8 = . if year <= 2000
		
		
		
		forvalues i = 1/18 {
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
		
		insobs 1, a(9)
		
		gen eventtime = _n - 14
		frame change `frame'
	}
local ++f
}

local f = 1
foreach frame in msczesfig2 {
	frame change `frame'
	
	bys pair_id_num year: egen control_total = total(clean_control)
		keep if control_total==1
		
	local a = "pair_id_num##year"
	foreach var in lepop75 learn75 lmw {
		
		replace `var'_dif9 = . if year <= 2001
		replace `var'_dif8 = . if year <= 2000
		
		
		forvalues i = 1/17 {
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
		
		insobs 1, a(9)
		
		gen eventtime = _n - 14
		frame change `frame'
	}
local ++f
}


frame msczesfig2_learn75 {

	local last_90s = est1[9]
	local first_event = est1[11]
		
	twoway (connected est1 eventtime if eventtime>=-3, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
	(connected est1 eventtime if eventtime<-3, lcolor(blue*0.5) mcolor(blue*0.5) msymbol(O) msize(small) lpattern(solid)) ///
	(rcap est2 est3 eventtime if eventtime>=-3, lcolor(blue*0.5)) ///
	(rcap est2 est3 eventtime if eventtime<-3, lcolor(blue*0.3)) ///
	(scatteri `last_90s' -5 `first_event' -3, recast(line) lcolor(blue*0.5) lpattern(shortdash)), ///
	text(-0.32 -9 "Years in 1990s", color(blue*0.5) size(small)) ///
	text(-0.36 -9 "(Extended pre-period)", color(blue*0.5) size(small)) ///
	text(-0.32 0.5 "Years around MW increase event", color(blue*0.9) size(small)) ///
	text(-0.36 0.5 "(Standard event window)", color(blue*0.9) size(small)) ///
	xtitle(" ") xlabel(-13 "1990" -11 "1992" -9 "1994" -7 "1996" -5 "1998" -3(1)5, labsize(vsmall))  ///
	ytitle("Change in" "log earnings", size(small)) legend(off) ///
	yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.2(0.05)0.15, labsize(vsmall)) title(C. Log Earnings (MSCZ pairs sample), size(small)) ///
	name(es_earn_mscz, replace)
}

frame msczesfig2_lepop75 {

	local last_90s = est1[9]
	local first_event = est1[11]
		
	twoway (connected est1 eventtime if eventtime>=-3, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
	(connected est1 eventtime if eventtime<-3, lcolor(blue*0.5) mcolor(blue*0.5) msymbol(O) msize(small) lpattern(solid)) ///
	(rcap est2 est3 eventtime if eventtime>=-3, lcolor(blue*0.5)) ///
	(rcap est2 est3 eventtime if eventtime<-3, lcolor(blue*0.3)) ///
	(scatteri `last_90s' -5 `first_event' -3, recast(line) lcolor(blue*0.5) lpattern(shortdash)), ///
	text(-0.6 -9 "Years in 1990s", color(blue*0.5) size(small)) ///
	text(-0.67 -9 "(Extended pre-period)", color(blue*0.5) size(small)) ///
	text(-0.6 0.5 "Years around MW increase event", color(blue*0.9) size(small)) ///
	text(-0.67 0.5 "(Standard event window)", color(blue*0.9) size(small)) ///
	xtitle(" ") xlabel(-13 "1990" -11 "1992" -9 "1994" -7 "1996" -5 "1998" -3(1)5, labsize(vsmall))  ///
	ytitle("Change in" "log employment rate", size(small)) legend(off) ///
	yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.4(0.1)0.2, labsize(vsmall)) title(E. Log Employment Rate (MSCZ pairs sample), size(small)) ///
	name(es_emp_mscz, replace)
}

frame bcpfig2_learn75 {

	local last_90s = est1[9]
	local first_event = est1[11]
		
	twoway (connected est1 eventtime if eventtime>=-3, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
	(connected est1 eventtime if eventtime<-3, lcolor(blue*0.5) mcolor(blue*0.5) msymbol(O) msize(small) lpattern(solid)) ///
	(rcap est2 est3 eventtime if eventtime>=-3, lcolor(blue*0.5)) ///
	(rcap est2 est3 eventtime if eventtime<-3, lcolor(blue*0.3)) ///
	(scatteri `last_90s' -5 `first_event' -3, recast(line) lcolor(blue*0.5) lpattern(shortdash)), ///
	text(-0.32 -9 "Years in 1990s", color(blue*0.5) size(small)) ///
	text(-0.36 -9 "(Extended pre-period)", color(blue*0.5) size(small)) ///
	text(-0.32 0.5 "Years around MW increase event", color(blue*0.9) size(small)) ///
	text(-0.36 0.5 "(Standard event window)", color(blue*0.9) size(small)) ///
	xtitle(" ") xlabel(-13 "1990" -11 "1992" -9 "1994" -7 "1996" -5 "1998" -3(1)5, labsize(vsmall))  ///
	ytitle("Change in" "log earnings", size(small)) legend(off) ///
	yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.2(0.05)0.15, labsize(vsmall)) title(D. Log Earnings (BC pairs sample), size(small)) ///
	name(es_earn_bcp, replace)
}

frame bcpfig2_lepop75 {

	local last_90s = est1[9]
	local first_event = est1[11]
		
	twoway (connected est1 eventtime if eventtime>=-3, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
	(connected est1 eventtime if eventtime<-3, lcolor(blue*0.5) mcolor(blue*0.5) msymbol(O) msize(small) lpattern(solid)) ///
	(rcap est2 est3 eventtime if eventtime>=-3, lcolor(blue*0.5)) ///
	(rcap est2 est3 eventtime if eventtime<-3, lcolor(blue*0.3)) ///
	(scatteri `last_90s' -5 `first_event' -3, recast(line) lcolor(blue*0.5) lpattern(shortdash)), ///
	text(-0.63 -9 "Years in 1990s", color(blue*0.5) size(small)) ///
	text(-0.7 -9 "(Extended pre-period)", color(blue*0.5) size(small)) ///
	text(-0.63 0.5 "Years around MW increase event", color(blue*0.9) size(small)) ///
	text(-0.7 0.5 "(Standard event window)", color(blue*0.9) size(small)) ///
	xtitle(" ") xlabel(-13 "1990" -11 "1992" -9 "1994" -7 "1996" -5 "1998" -3(1)5, labsize(vsmall))  ///
	ytitle("Change in" "log employment rate", size(small)) legend(off) ///
	yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.4(0.1)0.2, labsize(vsmall)) title(F. Log Employment Rate (BC pairs sample), size(small)) ///
	name(es_emp_bcp, replace)
}


frame msczesfig2_lmw {

	local last_90s = est1[9]
	local first_event = est1[11]
		
	twoway (connected est1 eventtime if eventtime>=-3, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
	(connected est1 eventtime if eventtime<-3, lcolor(blue*0.5) mcolor(blue*0.5) msymbol(O) msize(small) lpattern(solid)) ///
	(rcap est2 est3 eventtime if eventtime>=-3, lcolor(blue*0.5)) ///
	(rcap est2 est3 eventtime if eventtime<-3, lcolor(blue*0.3)) ///
	(scatteri `last_90s' -5 `first_event' -3, recast(line) lcolor(blue*0.5) lpattern(shortdash)), ///
	text(-0.18 -9 "Years in 1990s", color(blue*0.5) size(small)) ///
	text(-0.22 -9 "(Extended pre-period)", color(blue*0.5) size(small)) ///
	text(-0.18 0.5 "Years around MW increase event", color(blue*0.9) size(small)) ///
	text(-0.22 0.5 "(Standard event window)", color(blue*0.9) size(small)) ///
	xtitle(" ") xlabel(-13 "1990" -11 "1992" -9 "1994" -7 "1996" -5 "1998" -3(1)5, labsize(vsmall))  ///
	ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
	yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(A. Log Minimum Wage (MSCZ pairs sample), size(small)) ///
	name(es_mw_mscz, replace)
}

frame bcpfig2_lmw {

	local last_90s = est1[9]
	local first_event = est1[11]
		
	twoway (connected est1 eventtime if eventtime>=-3, lcolor(blue) mcolor(blue) msymbol(O) msize(small) lpattern(solid)) ///
	(connected est1 eventtime if eventtime<-3, lcolor(blue*0.5) mcolor(blue*0.5) msymbol(O) msize(small) lpattern(solid)) ///
	(rcap est2 est3 eventtime if eventtime>=-3, lcolor(blue*0.5)) ///
	(rcap est2 est3 eventtime if eventtime<-3, lcolor(blue*0.3)) ///
	(scatteri `last_90s' -5 `first_event' -3, recast(line) lcolor(blue*0.5) lpattern(shortdash)), ///
	text(-0.18 -9 "Years in 1990s", color(blue*0.5) size(small)) ///
	text(-0.22 -9 "(Extended pre-period)", color(blue*0.5) size(small)) ///
	text(-0.18 0.5 "Years around MW increase event", color(blue*0.9) size(small)) ///
	text(-0.22 0.5 "(Standard event window)", color(blue*0.9) size(small)) ///
	xtitle(" ") xlabel(-13 "1990" -11 "1992" -9 "1994" -7 "1996" -5 "1998" -3(1)5, labsize(vsmall))  ///
	ytitle("Change in" "log minimum wage", size(small)) legend(off) ///
	yline(0, lpattern(dash) lwidth(thin)) ylabel(-0.05(0.05)0.35, labsize(vsmall)) title(B. Log Minimum Wage (BC pairs sample), size(small)) ///
	name(es_mw_bcp, replace)
}


graph combine es_mw_mscz es_mw_bcp es_earn_mscz es_earn_bcp es_emp_mscz es_emp_bcp , rows(3) ysize(9) xsize(11)

graph export "$figures/figureA6.pdf", replace

