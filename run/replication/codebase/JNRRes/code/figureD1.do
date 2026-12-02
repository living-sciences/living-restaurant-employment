*================================================
* File: figureD1.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Venn diagram sample overlap counts — Figure D1, Table D1
* Inputs: $clean/qcew/bcp_sample.dta, $clean/cbp/bcp_sample.dta,
*         $clean/other/county_pop_15_64.dta
* Outputs: Console output (counts for Venn diagram)
* Prerequisites: Run 1_JNRR_path_master.do
*================================================
clear all

use "$clean/qcew/bcp_sample.dta", clear
keep if year==1990 | year==2000 | year==2016
keep year pair_id countyfips pop annual_avg_emplvl75
gen qcew=1
tempfile temp1
save `temp1', replace
clear

use "$clean/cbp/bcp_sample.dta", clear
keep if year==1990 | year==2000 | year==2016
keep year countypair_id county pop emp
ren pop popcbp
ren county countyfips
ren countypair_id pair_id
merge 1:1 year pair_id countyfips using `temp1'
collapse (max) qcew, by(pair_id countyfips)
replace qcew=0 if qcew==.

*MERGE 2002 POPULATION DATA
gen year=2002
merge m:1 countyfips year using "$clean/other/county_pop_15_64.dta"
keep if _merge==3
drop _merge

*ind=0 (non-qcew county)
*ind=1 (qcew county that pairs with non-qcew county(ies))
*ind=2 (qcew county that only pairs with qcew counties)
bys countyfips: egen minqcew=min(qcew)
bys countyfips: egen maxqcew=max(qcew)
gen ind= minqcew+ maxqcew


*PRINT SHARES AND COUNTY COUNTY COUNTS BY TYPE (A, B, C)
preserve
collapse (first) minqcew maxqcew ind pop, by(countyfips)
gen countycount=1
collapse (sum) pop countycount, by(ind)
egen totpop=total(pop)
gen ratio=pop/totpop
gen type="A"
replace type="B" if ind==1
replace type="C" if ind==2
list type countycount ratio
restore


*PAIR COUNTS AND TYPES (AA, AB, BB, BC, CC)
bys pair_id: egen pairtype=total(ind)
collapse (first) pairtype, by(pair_id)
gen paircount=1
collapse (sum) paircount, by(pairtype)
gen pairtypel="AA"
replace pairtypel="AB" if pairtype==1
replace pairtypel="BB" if pairtype==2
replace pairtypel="BC" if pairtype==3
replace pairtypel="CC" if pairtype==4
list pairtypel paircount
