*================================================
* File: 1_JNRR_path_master.do
* Paper: Jha, Neumark, and Rodriguez-Lopez (JPE Micro)
* Purpose: Set master filepaths for all JNR Rejoinder scripts
* Inputs: None
* Outputs: Stata globals for all paths
* Note: Modified from DRBS's 00_path_master.do
*================================================

clear all
pause on
cap log close
set more off
set maxvar 10000
graph set window fontface "Times New Roman"

***********************************************
* USER: Set this to the JNR_Rejoinder_replication_package root
*   (If running via 0_JNRR_run_all.do, set the path there instead.)
***********************************************

if "$package_root" == "" {
	*global package_root "/REPLACE/WITH/YOUR/PATH/JNR_Rejoinder_replication_package"
	global package_root "/Users/jantonio/Library/CloudStorage/GoogleDrive-jantonio@uci.edu/My Drive/Papers/Min Wage LLM/JNR_Rejoinder_replication_package"
}

* DRBS data (trimmed subset included in package)
global drbs "$package_root/DRBS"
global raw "$drbs/data/raw"
global clean "$drbs/data/clean"

* JNRRes paths
global jnrr "$package_root/JNRRes"
global out "$jnrr/out"
	global tables "$out/tables"
	global figures "$out/figures"
	global intermediate "$out/intermediate_results"
	global code "$jnrr/code"
