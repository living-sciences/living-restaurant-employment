#!/usr/bin/env python3 -I
"""
Prepare fixed panel data for R-1 (MO-2025 fix) and fix R-3c (data_regime_gap_summary).
Writes all fixed files to workspace/data/.
"""
import pandas as pd
import numpy as np
import os, sys

WS = "/workspace/eval/followup/007-002b-residuals/workspace"
DATA = f"{WS}/data"
SRC = "/workspace/eval/followup/001-001-living-update/workspace/data"
RES006 = "/workspace/eval/followup/006-002-gate-conformance/results"
OUT = "/workspace/eval/followup/007-002b-residuals/results"

os.makedirs(DATA, exist_ok=True)
os.makedirs(OUT, exist_ok=True)

# ================================================================
# R-1: Fix MO 2025 MW in annual panel and extended QCEW panels
# ================================================================
print("=== R-1: MO-2025 fix ===")

# 1a. Fix mw_annual_full_1974_2025.csv
mw = pd.read_csv(f"{SRC}/mw_annual_full_1974_2025.csv")
mo_2025_before = mw.loc[(mw['statefips'] == 29) & (mw['year'] == 2025), 'max_mw'].values
print(f"mw_annual_full: MO 2025 max_mw before = {mo_2025_before}")

mw_fixed = mw.copy()
mask = (mw_fixed['statefips'] == 29) & (mw_fixed['year'] == 2025)
mw_fixed.loc[mask, 'max_mw'] = 12.30
mo_2025_after = mw_fixed.loc[(mw_fixed['statefips'] == 29) & (mw_fixed['year'] == 2025), 'max_mw'].values
print(f"mw_annual_full: MO 2025 max_mw after  = {mo_2025_after}")
mw_fixed.to_csv(f"{DATA}/mw_annual_full_1974_2025.csv", index=False)
print(f"  Saved: {DATA}/mw_annual_full_1974_2025.csv")

# 1b. Fix mw_annual_ext_2023_2025.csv
mw_ext = pd.read_csv(f"{SRC}/mw_annual_ext_2023_2025.csv")
mask_ext = (mw_ext['statefips'] == 29) & (mw_ext['year'] == 2025)
before_ext = mw_ext.loc[mask_ext, 'max_mw'].values
mw_ext_fixed = mw_ext.copy()
mw_ext_fixed.loc[mask_ext, 'max_mw'] = 12.30
after_ext = mw_ext_fixed.loc[mask_ext, 'max_mw'].values
print(f"mw_annual_ext: MO 2025 max_mw before={before_ext}, after={after_ext}")
mw_ext_fixed.to_csv(f"{DATA}/mw_annual_ext_2023_2025.csv", index=False)

# 1c. Fix QCEW BCP extended panel: set MO 2025 mw, lmw to NA
print("Loading QCEW BCP extended panel...")
qbcp = pd.read_csv(f"{SRC}/qcew_bcp_extended_1990_2025.csv")
print(f"  QCEW BCP rows: {len(qbcp)}")

# Check MO 2025 values before fix
mo_mask = (qbcp['statefips'] == 29) & (qbcp['year'] == 2025)
n_mo_rows = mo_mask.sum()
print(f"  MO 2025 rows in QCEW BCP: {n_mo_rows}")
if n_mo_rows > 0:
    mw_vals = qbcp.loc[mo_mask, 'mw'].unique()
    lmw_vals = qbcp.loc[mo_mask, 'lmw'].unique()
    print(f"  MO 2025 mw before: {mw_vals}")
    print(f"  MO 2025 lmw before: {lmw_vals}")

# Set to NA so the event detection script uses mw_ext (corrected to 12.30)
qbcp_fixed = qbcp.copy()
qbcp_fixed.loc[mo_mask, 'mw'] = np.nan
qbcp_fixed.loc[mo_mask, 'lmw'] = np.nan
print(f"  Set MO 2025 mw, lmw to NA")
qbcp_fixed.to_csv(f"{DATA}/qcew_bcp_extended_1990_2025.csv", index=False)
print(f"  Saved QCEW BCP fixed panel")

# 1d. Fix QCEW MSCZ extended panel
print("Loading QCEW MSCZ extended panel...")
qmscz = pd.read_csv(f"{SRC}/qcew_mscz_extended_1990_2025.csv")
print(f"  QCEW MSCZ rows: {len(qmscz)}")

mo_mask_mscz = (qmscz['statefips'] == 29) & (qmscz['year'] == 2025)
n_mo_mscz = mo_mask_mscz.sum()
print(f"  MO 2025 rows in QCEW MSCZ: {n_mo_mscz}")
if n_mo_mscz > 0:
    mw_vals_m = qmscz.loc[mo_mask_mscz, 'mw'].unique()
    print(f"  MO 2025 mw before: {mw_vals_m}")

qmscz_fixed = qmscz.copy()
qmscz_fixed.loc[mo_mask_mscz, 'mw'] = np.nan
qmscz_fixed.loc[mo_mask_mscz, 'lmw'] = np.nan
qmscz_fixed.to_csv(f"{DATA}/qcew_mscz_extended_1990_2025.csv", index=False)
print(f"  Saved QCEW MSCZ fixed panel")

# Also copy CBP panels unchanged (for the R script to find them)
import shutil
for f in ['cbp_bcp_extended_1990_2023.csv', 'cbp_mscz_extended_1990_2023.csv']:
    shutil.copy(f"{SRC}/{f}", f"{DATA}/{f}")
    print(f"  Copied {f} (unchanged)")

# ================================================================
# R-3c: Recompute data_regime_gap_summary.csv noise-flag counts
# ================================================================
print("\n=== R-3c: Recompute noise-flag counts ===")

matched = pd.read_csv(f"{RES006}/triple_overlap_matched.csv")
print(f"  matched rows: {len(matched)}")
print(f"  noise_flag column: {matched['noise_flag'].value_counts(dropna=False).to_dict()}")
print(f"  noise_flag_pub: {matched['noise_flag_pub'].value_counts(dropna=False).to_dict()}")

# The noise_flag_pub column holds published CBP noise flags
# Count by flag type (obs-level counts; rename to pairs since each row is a pair-year)
flag_counts = matched['noise_flag_pub'].value_counts(dropna=True)
print(f"  noise_flag_pub counts (obs): {flag_counts.to_dict()}")

# Build corrected summary
# correlation and log diff are already computed; get them from existing file
summary_old = pd.read_csv(f"{RES006}/data_regime_gap_summary.csv")
print(f"\n  Existing summary:")
print(summary_old.to_string())

# Build new summary with correct counts
new_summary = {
    'metric': ['correlation_log_emp', 'mean_log_diff_aadhp_minus_pub',
                'n_G_flag_obs', 'n_H_flag_obs', 'n_J_flag_obs',
                'n_D_suppressed_obs', 'n_S_missing_obs',
                'n_total_matched_obs'],
    'value': [
        float(summary_old.loc[summary_old['metric'] == 'correlation_log_emp', 'value'].iloc[0]),
        float(summary_old.loc[summary_old['metric'] == 'mean_log_diff_aadhp_minus_pub', 'value'].iloc[0]),
        int(flag_counts.get('G', 0)),
        int(flag_counts.get('H', 0)),
        int(flag_counts.get('J', 0)),
        int(flag_counts.get('D', 0)),
        int(flag_counts.get('S', 0)),
        int(len(matched[matched['noise_flag_pub'].notna()]))
    ],
    'source': [
        'triple_overlap_matched.csv log-emp correlation (unchanged from 006)',
        'triple_overlap_matched.csv mean log(AADHP/pub) (unchanged from 006)',
        'triple_overlap_matched.csv noise_flag_pub == G count (corrected; was 0 in 006)',
        'triple_overlap_matched.csv noise_flag_pub == H count (corrected; was 0 in 006)',
        'triple_overlap_matched.csv noise_flag_pub == J count (corrected; was 0 in 006)',
        'triple_overlap_matched.csv noise_flag_pub == D (disclosure-suppressed) count (corrected; was 0 in 006)',
        'triple_overlap_matched.csv noise_flag_pub == S (builder fillna) count (corrected; was 0 in 006)',
        'triple_overlap_matched.csv total obs with non-NA noise_flag_pub'
    ]
}
df_summary = pd.DataFrame(new_summary)
df_summary.to_csv(f"{OUT}/data_regime_gap_summary_corrected.csv", index=False)
print(f"\n  Corrected summary written to: {OUT}/data_regime_gap_summary_corrected.csv")
print(df_summary.to_string())

print("\n=== Panel prep complete ===")
