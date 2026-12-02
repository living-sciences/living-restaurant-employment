*================================================
* File: 6_JNRR_create_commonpairs_samples.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Create common-pairs samples across QCEW and CBP datasets
* Inputs: $intermediate/JNRR_qcew16_*.dta, $intermediate/JNRR_cbp_*.dta
* Outputs: $intermediate/JNRR_qcewss_*.dta, $intermediate/JNRR_cbpss_*.dta
* Prerequisites: Run scripts 2-4 first
*================================================
clear all

************************************************
* Loading different samples
************************************************

foreach db in "qcew"  {
	

* 2. MSCZ

use "$intermediate/JNRR_`db'16_msczes.dta", clear

gen qcewsample=1
drop pair_id_num
ren pair_id pair_id_num
gen czonestate=czone*100+statefips

save "$intermediate/JNRR_`db'ss_msczes.dta", replace

use "$intermediate/JNRR_`db'16_msczes_00.dta", clear

gen qcewsample=1
drop pair_id_num
ren pair_id pair_id_num
gen czonestate=czone*100+statefips

save "$intermediate/JNRR_`db'ss_msczes_00.dta", replace


use "$intermediate/JNRR_`db'16_bcpes.dta", clear

gen qcewsample=1
ren pair_id countypair_id
ren countyfips county

save "$intermediate/JNRR_`db'ss_bcpes.dta", replace


use "$intermediate/JNRR_`db'16_bcpes_00.dta", clear

gen qcewsample=1
ren pair_id countypair_id
ren countyfips county

save "$intermediate/JNRR_`db'ss_bcpes_00.dta", replace


use "$intermediate/JNRR_`db'16_msczfull.dta", clear

gen qcewsample=1
drop pair_id_num
ren pair_id pair_id_num
gen czonestate=czone*100+statefips

save "$intermediate/JNRR_`db'ss_msczfull.dta", replace


use "$intermediate/JNRR_`db'16_bcpfull.dta", clear

gen qcewsample=1
ren pair_id countypair_id
ren countyfips county

save "$intermediate/JNRR_`db'ss_bcpfull.dta", replace

}


foreach db in "cbp"  {
	

use "$intermediate/JNRR_`db'_msczes.dta", clear

merge 1:1 year pair_id_num czonestate using "$intermediate/JNRR_qcewss_msczes.dta", keepusing(qcewsample)
keep if _merge==3
drop _merge
keep if qcewsample==1
ren qcewsample commonsample

save "$intermediate/JNRR_`db'ss_msczes.dta", replace

use "$intermediate/JNRR_`db'_msczes_00.dta", clear

merge 1:1 year pair_id_num czonestate using "$intermediate/JNRR_qcewss_msczes_00.dta", keepusing(qcewsample)
keep if _merge==3
drop _merge
keep if qcewsample==1
ren qcewsample commonsample

save "$intermediate/JNRR_`db'ss_msczes_00.dta", replace


use "$intermediate/JNRR_`db'_bcpes.dta", clear

merge 1:1 year countypair_id county using "$intermediate/JNRR_qcewss_bcpes.dta", keepusing(qcewsample)
keep if _merge==3
drop _merge
keep if qcewsample==1
ren qcewsample commonsample

save "$intermediate/JNRR_`db'ss_bcpes.dta", replace


use "$intermediate/JNRR_`db'_bcpes_00.dta", clear

merge 1:1 year countypair_id county using "$intermediate/JNRR_qcewss_bcpes_00.dta", keepusing(qcewsample)
keep if _merge==3
drop _merge
keep if qcewsample==1
ren qcewsample commonsample

save "$intermediate/JNRR_`db'ss_bcpes_00.dta", replace


use "$intermediate/JNRR_`db'_msczfull.dta", clear

merge 1:1 year pair_id_num czonestate using "$intermediate/JNRR_qcewss_msczfull.dta", keepusing(qcewsample)
keep if _merge==3
drop _merge
keep if qcewsample==1
ren qcewsample commonsample

save "$intermediate/JNRR_`db'ss_msczfull.dta", replace


use "$intermediate/JNRR_`db'_bcpfull.dta", clear

merge 1:1 year countypair_id county using "$intermediate/JNRR_qcewss_bcpfull.dta", keepusing(qcewsample)
keep if _merge==3
drop _merge
keep if qcewsample==1
ren qcewsample commonsample


save "$intermediate/JNRR_`db'ss_bcpfull.dta", replace

}


foreach db in "qcewss"  {
	

use "$intermediate/JNRR_`db'_msczes.dta", clear

merge 1:1 year pair_id_num czonestate using "$intermediate/JNRR_cbpss_msczes.dta", keepusing(commonsample)
keep if _merge==3
drop _merge
keep if commonsample==1

save, replace

use "$intermediate/JNRR_`db'_msczes_00.dta", clear

merge 1:1 year pair_id_num czonestate using "$intermediate/JNRR_cbpss_msczes_00.dta", keepusing(commonsample)
keep if _merge==3
drop _merge
keep if commonsample==1

save, replace


use "$intermediate/JNRR_`db'_bcpes.dta", clear

merge 1:1 year countypair_id county using "$intermediate/JNRR_cbpss_bcpes.dta", keepusing(commonsample)
keep if _merge==3
drop _merge
keep if commonsample==1

save, replace


use "$intermediate/JNRR_`db'_bcpes_00.dta", clear

merge 1:1 year countypair_id county using "$intermediate/JNRR_cbpss_bcpes_00.dta", keepusing(commonsample)
keep if _merge==3
drop _merge
keep if commonsample==1

save, replace


use "$intermediate/JNRR_`db'_msczfull.dta", clear

merge 1:1 year pair_id_num czonestate using "$intermediate/JNRR_cbpss_msczfull.dta", keepusing(commonsample)
keep if _merge==3
drop _merge
keep if commonsample==1

save, replace


use "$intermediate/JNRR_`db'_bcpfull.dta", clear

merge 1:1 year countypair_id county using "$intermediate/JNRR_cbpss_bcpfull.dta", keepusing(commonsample)
keep if _merge==3
drop _merge
keep if commonsample==1


save, replace

}

