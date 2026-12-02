*================================================
* File: 0_JNRR_run_all.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Master runner — executes all scripts in dependency order
* Inputs: All DRBS data files in DRBS/data/
* Outputs: All tables and figures in JNRRes/out/
* Instructions: Set your path in 1_JNRR_path_master.do, then run this file
*================================================

clear all
set more off

*-----------------------------------------------
* Step 0: Set paths
*   USER: Set package_root below, then run this file.
*-----------------------------------------------
global package_root "/your/path/to/dataverse_files"

do "$package_root/JNRRes/code/1_JNRR_path_master.do"

*-----------------------------------------------
* Step 1: Create event-study datasets
*   These scripts build the intermediate .dta
*   files from raw/clean DRBS data.
*-----------------------------------------------
do "$code/2_JNRR_create_events_qcew19.do"
do "$code/3_JNRR_create_events_qcew16.do"
do "$code/4_JNRR_create_events_cbp.do"
do "$code/5_JNRR_create_events_cbp_extpre.do"

*-----------------------------------------------
* Step 2: Create common-pairs samples
*   Depends on outputs from Step 1 (scripts 2-4).
*-----------------------------------------------
do "$code/6_JNRR_create_commonpairs_samples.do"

*-----------------------------------------------
* Step 3: Analysis — tables and figures
*   All scripts below depend on intermediate
*   datasets created in Steps 1-2.
*-----------------------------------------------

* Table 1 (CBP event-study pooled estimates)
do "$code/tab1.do"

* Table A1 (QCEW event-study pooled estimates)
do "$code/tabA1.do"

* Table A2 (summary statistics)
do "$code/tabA2.do"

* Table A3 (CBP common-pairs pooled estimates)
do "$code/tabA3.do"

* Table A4 (QCEW common-pairs pooled estimates)
do "$code/tabA4.do"

* Table A5 (QCEW robustness)
do "$code/tabA5.do"

* Figure 1 (CBP event study, unweighted)
do "$code/figure1.do"

* Figure A1 (ever-treated vs never-treated trends)
do "$code/figureA1.do"

* Figures A2 (QCEW event study, unweighted + weighted)
do "$code/figureA2.do"

* Figure A3 (CBP event study, unweighted + weighted)
do "$code/figureA3.do"

* Figures A4 (CBP 2000-2016, unweighted + weighted)
do "$code/figureA4.do"

* Figures A5 (CBP full post-treatment, unweighted + weighted)
do "$code/figureA5.do"

* Figure A6 (CBP 20-industry analysis)
do "$code/figureA6.do"

* Figure A7 (CBP extended pre-period)
do "$code/figureA7.do"

* Figures A8 (CBP common-pairs, unweighted + weighted)
do "$code/figureA8.do"

* Figures A9 (QCEW common-pairs, unweighted + weighted)
do "$code/figureA9.do"

* Figure A10 (QCEW stacked DID robustness)
do "$code/figureA10.do"

* Tables B1, B2 (CBP border-pair analysis)
do "$code/tabB1_tabB2.do"

* Figure D1 (Venn diagram counts)
do "$code/figureD1.do"
