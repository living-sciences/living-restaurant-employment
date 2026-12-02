*================================================
* File: 2_JNRR_create_events_qcew19.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Create event-study datasets from QCEW data (2019 sample)
* Inputs: $clean/qcew/mscz_sample.dta, $clean/qcew/bcp_sample.dta,
*         $raw/other/mw_state_annual_vz.dta, $raw/other/indexed_mw.xlsx
* Outputs: $intermediate/JNRR_qcew19_*.dta (6 files)
* Prerequisites: Run 1_JNRR_path_master.do
* ADAPTED FROM DRBS's 06_event_study_qcew.do
*================================================
clear all

**************************************************************************
* Part 1: Create different frames for analysis
**************************************************************************


************************************************
* Loading different samples
************************************************

* 2. MSCZ

frame create msczes
frame change msczes

use "$clean/qcew/mscz_sample.dta", clear


* 3. BCP

frame create bcpes
frame change bcpes

use "$clean/qcew/bcp_sample.dta", clear


************************************************
* Constructing events, post-periods, clean controls
************************************************

* for event study, we use emp/pop as dependent variable instead of using emp 
* as dependent variable and adding pop as control

foreach f in msczes bcpes  {
	frame `f': gen lepop75 = ln(annual_avg_emplvl75/pop)
}


local f = 1 
foreach frame in msczes bcpes {
	
	if `f' == 1 {
		local unit = "pair_id_czstate"
	}
	
	if `f' >= 2 {
		local unit = "pair_id_county"
	}
	
	frame change `frame'
	
	* get 1980s MW data
	preserve
		use "$raw/other/mw_state_annual_vz.dta", clear
		gen mw = max(max_mw, max_fed_mw)
		keep statefips year mw
		keep if inrange(year,1987,1989)
		
		tempfile mw
		save `mw'
	restore
	
	forvalues i = 1987/1989 {
		insobs 1
		replace year = `i' if _n == _N
	}

	fillin `unit' year
	drop if mi(`unit')
	if `f' >= 1 {
		bys `unit' (year): replace statefips = statefips[_N] if mi(statefips)
		assert ~mi(statefips)
	}
	

	merge m:1 statefips year using `mw', update
	drop if _merge == 2  //Alaska, Hawaii, DC
	drop _merge
	assert ~mi(mw)
	replace lmw = ln(mw) if mi(lmw)
	assert ~mi(lmw)  
	xtset `unit' year
	
	* create pre-and post-means and difference variables
	foreach var in lemp75 learn75 lepop75 lmw lpop lemp_other learn_other {
		forvalues i = 1/5 {
			gen `var'_f`i' = F`i'.`var'
		}
	
	* the years below are divided into different groups as per their maximum post-period length
			
			
			gen `var'_pre = L.`var'
			egen `var'_post = rowmean(`var' `var'_f1 `var'_f2 `var'_f3 `var'_f4 `var'_f5) ///
			if inrange(year,1998,2001) | inrange(year,2010,2014)
			egen `var'_postb = rowmean(`var' `var'_f1 `var'_f2 `var'_f3 `var'_f4) if ///
			inlist(year,2002,2015)
			egen `var'_postc = rowmean(`var' `var'_f1 `var'_f2 `var'_f3) if ///
			inlist(year,1992,2003,2016)
			egen `var'_postd = rowmean(`var' `var'_f1 `var'_f2) if ///
			inlist(year,1993,2004,2017)
			egen `var'_poste = rowmean(`var' `var'_f1) if inlist(year,1994,2005,2018)
			gen `var'_postf = `var' if inlist(year,1995,2006,2019)
			
			replace `var'_post = `var'_postb if inlist(year,2002,2015)
			replace `var'_post = `var'_postc if inlist(year,1992,2003,2016)
			replace `var'_post = `var'_postd if inlist(year,1993,2004,2017)
			replace `var'_post = `var'_poste if inlist(year,1994,2005,2018)
			replace `var'_post = `var'_postf if inlist(year,1995,2006,2019)

			drop `var'_postb `var'_postc `var'_postd `var'_poste `var'_postf
			
			gen `var'_dif = `var'_post - `var'_pre
			
			
		}
		
		gen max_lmw_dif = .
		replace max_lmw_dif = F5.lmw - L.lmw if inrange(year,1998,2001) | inrange(year,2010,2014)
		replace max_lmw_dif = F4.lmw - L.lmw if inlist(year,2002,2015)
		replace max_lmw_dif = F3.lmw - L.lmw if inlist(year,1992,2003,2016)
		replace max_lmw_dif = F2.lmw - L.lmw if inlist(year,1993,2004,2017)
		replace max_lmw_dif = F.lmw - L.lmw if inlist(year,1994,2005,2018)
		replace max_lmw_dif = lmw - L.lmw if inlist(year,1995,2006,2019)

		
		gen max_mw_dif = .
		replace max_mw_dif = F5.mw - L.mw if inrange(year,1998,2001) | inrange(year,2010,2014)
		replace max_mw_dif = F4.mw - L.mw if inlist(year,2002,2015)
		replace max_mw_dif = F3.mw - L.mw if inlist(year,1992,2003,2016)
		replace max_mw_dif = F2.mw - L.mw if inlist(year,1993,2004,2017)
		replace max_mw_dif = F.mw - L.mw if inlist(year,1994,2005,2018)
		replace max_mw_dif = mw - L.mw if inlist(year,1995,2006,2019)

	
			
		* create events

		gen initial_event = mw >= 1.05*L.mw & mw >= L.mw + 0.25 & mw > fed_mw & ~inlist(year,1988,1989)

		gen admissible_event = initial_event == 1 & ~inlist(year,1990,1991,1996,1997,2007,2008,2009)


		gen event_combined = admissible_event == 1 & L.admissible_event == 0 & ///
		L2.admissible_event == 0 & L3.admissible_event == 0

		preserve
			import excel using "$raw/other/indexed_mw.xlsx", firstrow clear
			tempfile index
			save `index'
		restore

		
		merge m:1 statefips using `index', keep(1 3) nogen
		gen indexed_mw = year >= index_start
		
		sort `unit' year, stable
		
		* "rolling back" - see Appendix for details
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

		replace event_combined = 1 if year == 2015 & statename == "Vermont"
		replace event_combined = 0 if year == 2018 & statename == "Vermont"

		/*we manually remove some events that are overlapping with post periods of other
		events. There are 4 such instances - Delaware 2014 and 2019; 
		New Jersey 2014 and 2019; Oregon 1998 and 2003; and Rhode Island 1999 and 2004. 
		We have to decide whether to keep the latter year only in the former event, 
		or let the latter year be a standalone event by itself. We choose the first option
		(which amounts to removing the latter event) if the MW increase in the post-period
		of the latter event is smaller than the MW increase in the post-period of the former
		event. If this is not the case, we keep both events and reduce the post-period of 
		the former event by one year (so that the latter event is no longer in the post-period
		of the former.) In practice, we choose the first option for all four cases 
		- i.e their latter events get dropped and get evaluated 
		as part of the earlier event. */

		replace event_combined = 0 if (statename == "Delaware" & year == 2019) | ///
		(statename == "New Jersey" & year == 2019) | (statename == "Oregon" & year == 2003) ///
		| (statename == "Rhode Island" & year == 2004)
		
		* create a new variable that only has events without any federal increases in the three-year 
		* pre-period as well
		
		gen event_combined_long = event_combined == 1 & ~inrange(year,1992,1994) ///
		& ~inrange(year,1998,2000) & ~inrange(year,2010,2012)

		* create clean controls
			
		gen mw_increase = mw > L.mw & mw > fed_mw

		gen clean_control = 0

		replace clean_control = 1 if inlist(year,1995,2006,2019) & ///
		L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
		& mw_increase == 0

		replace clean_control = 1 if inlist(year,1994,2005,2018) & ///
		L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
		& mw_increase == 0 & F.mw_increase == 0

		replace clean_control = 1 if inlist(year,1993,2004,2017) & ///
		L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
		& mw_increase == 0 & F.mw_increase == 0 & F2.mw_increase == 0

		replace clean_control = 1 if inlist(year,1992,2003,2016) & ///
		L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
		& mw_increase == 0 & F.mw_increase == 0 & F2.mw_increase == 0 & ///
		F3.mw_increase == 0

		replace clean_control = 1 if inlist(year,2002,2015) & ///
		L.mw_increase == 0 & L2.mw_increase == 0 & L3.mw_increase == 0 ///
		& mw_increase == 0 & F.mw_increase == 0 & F2.mw_increase == 0 & ///
		F3.mw_increase == 0 & F4.mw_increase == 0 

		replace clean_control = 1 if (inrange(year,1998,2001) ///
		| inrange(year,2010,2014)) & L.mw_increase == 0 & L2.mw_increase == 0 & ///
		L3.mw_increase == 0 & mw_increase == 0 & F.mw_increase == 0 & ///
		F2.mw_increase == 0 & F3.mw_increase == 0 & F4.mw_increase == 0 & ///
		F5.mw_increase == 0
		
************************************************
* Creating frames for trend analysis
************************************************

xtset `unit' year

local endy=2019

		foreach var in lepop75 learn75 lmw lemp75 {
			forvalues i = 1/3 {
				gen `var'pre`i' = L`i'.`var'
			}
			
			forvalues i = 1/5 {
				gen `var'post`i' = F`i'.`var'
			}
			
			local j = 1
			forvalues i = 3(-1)1 {
				gen `var'_dif`j' = `var'pre`i' - `var'pre1
				local ++j
			}
			
			gen `var'_dif4 = `var' - `var'pre1
			
			local j = 5
			forvalues i = 1/5 {
				gen `var'_dif`j' = `var'post`i' - `var'pre1
				local ++j
			}
			
			forvalues i = 1/9 {
				replace `var'_dif`i' = . if inlist(year,1990,1991,1996,1997,2007,2008,2009)
			}
			
			replace `var'_dif9 = . if inrange(year,1992,1995) | inrange(year,2002,2006) | inrange(year,`endy'-4,`endy')
			replace `var'_dif8 = . if inrange(year,1992,1995) | inrange(year,2003,2006) | inrange(year,`endy'-3,`endy')
			replace `var'_dif7 = . if inrange(year,1993,1995) | inrange(year,2004,2006) | inrange(year,`endy'-2,`endy')
			replace `var'_dif6 = . if inrange(year,1994,1995) | inrange(year,2005,2006) | inrange(year,`endy'-1,`endy')
			replace `var'_dif5 = . if inlist(year,1995,2006,`endy')
			}
	
			*KEEP ONLY EFFECTIVELY USED OBSERVATIONS
		keep if lepop75_dif!=.
		drop if lepop75_dif9!=. & (lepop75_dif8==. | lepop75_dif7==. | lepop75_dif6==. | lepop75_dif5==. | lepop75_dif4==.)
		drop if lepop75_dif8!=. &  (lepop75_dif7==. | lepop75_dif6==. | lepop75_dif5==. | lepop75_dif4==. )
		drop if lepop75_dif7!=. &  (lepop75_dif6==. | lepop75_dif5==. | lepop75_dif4==. )
		drop if lepop75_dif6!=. &  (lepop75_dif5==. | lepop75_dif4==. )
		drop if lepop75_dif5!=. &  lepop75_dif4==. 

		bys pair_id_num year: egen treatedn=total(event_combined)
		keep if treatedn<2
		drop if year==1993 | year==2001 | year==2003 | year==2011 | year==2012
		gen x=1
		bys pair_id_num year: egen comp=total(x)
		keep if comp==2
		drop treatedn x comp
		
		bys pair_id_num year: egen event_total = total(event_combined)
		bys pair_id_num year: egen control_total = total(clean_control)

		keep if control_total==2 | (event_total==1 & control_total==1)
		
		*Drop those years for which there are no treated pairs
		bys year: egen notreated=min(control_total)
		drop if notreated==2
		drop notreated
		
		frame copy `frame' `frame'_00
		frame `frame'_00: keep if year >= 2000
	
local ++f
}

frame msczes: save "$intermediate/JNRR_qcew19_msczes.dta", replace
frame bcpes: save "$intermediate/JNRR_qcew19_bcpes.dta", replace
frame msczes_00: save "$intermediate/JNRR_qcew19_msczes_00.dta", replace
frame bcpes_00: save "$intermediate/JNRR_qcew19_bcpes_00.dta", replace

foreach d in "mscz" "bcp" {
	
	use "$intermediate/JNRR_qcew19_`d'es.dta", clear
	keep if lepop75_dif9!=.
	save "$intermediate/JNRR_qcew19_`d'full.dta", replace
	
}
