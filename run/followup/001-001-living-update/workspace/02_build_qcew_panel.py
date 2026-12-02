#!/usr/bin/env python3 -I
"""
Build QCEW county×NAICS-722 annual panel 1990-2025.
1990-2019: singlefiles (canonical)
2020-2025: API slices by_industry_722/ (agglvl_code=75, own_code=5, qtr=A)
Overlap check: 2014-2019 singlefiles vs API slices for annual_avg_emplvl
CT rule: 2024+ uses planning regions (09110-09190); exclude from pair samples.
"""
import sys, os, io, zipfile, csv
import pandas as pd
import numpy as np

WS = "/workspace/eval/followup/001-001-living-update"
OUT = f"{WS}/results"
QCEW_SF_DIR = "/workspace/eval/followup_staging/shared-data/data/qcew"
QCEW_API_DIR = "/workspace/eval/followup_staging/shared-data/data/qcew/by_industry_722"

os.makedirs(OUT, exist_ok=True)

print("=== Step 1b: Build QCEW county×NAICS-722 panel 1990-2025 ===")

# --- Part A: Load 1990-2019 from singlefiles ---
print("\nLoading QCEW singlefiles 1990-2019...")
sf_rows = []
for yr in range(1990, 2020):
    zippath = f"{QCEW_SF_DIR}/{yr}_annual_singlefile.zip"
    if not os.path.exists(zippath):
        print(f"  WARNING: {zippath} not found, skipping")
        continue
    with zipfile.ZipFile(zippath) as z:
        fname = z.namelist()[0]
        with z.open(fname) as f:
            # Read only needed columns to save memory
            df = pd.read_csv(f, dtype=str, low_memory=False,
                           usecols=lambda c: c in ['area_fips','own_code','industry_code',
                                                    'agglvl_code','size_code','year','qtr',
                                                    'disclosure_code','annual_avg_emplvl',
                                                    'annual_avg_estabs','total_annual_wages'])
            # Filter: county (agglvl_code=75), private (own_code=5), annual average (qtr=A), NAICS 722
            df = df[
                (df['agglvl_code'] == '75') &
                (df['own_code'] == '5') &
                (df['qtr'] == 'A') &
                (df['industry_code'] == '722')
            ].copy()
            df['year'] = yr
            df['annual_avg_emplvl'] = pd.to_numeric(df['annual_avg_emplvl'], errors='coerce')
            df['annual_avg_estabs'] = pd.to_numeric(df['annual_avg_estabs'], errors='coerce')
            df['total_annual_wages'] = pd.to_numeric(df['total_annual_wages'], errors='coerce')
            # area_fips as int
            df['area_fips'] = pd.to_numeric(df['area_fips'], errors='coerce').astype('Int64')
            df['source'] = 'singlefile'
            sf_rows.append(df[['year','area_fips','annual_avg_emplvl','annual_avg_estabs',
                               'total_annual_wages','disclosure_code','source']])
    if yr % 5 == 0:
        print(f"  Loaded through {yr}")

sf = pd.concat(sf_rows, ignore_index=True)
print(f"  Singlefile rows (1990-2019): {len(sf)}")
print(f"  Counties: {sf.area_fips.nunique()}")

# --- Part B: Load 2014-2025 from API slices ---
print("\nLoading QCEW API slices 2014-2025...")
api_rows = []
for yr in range(2014, 2026):
    fpath = f"{QCEW_API_DIR}/{yr}_annual_722.csv"
    if not os.path.exists(fpath):
        print(f"  WARNING: {fpath} not found, skipping")
        continue
    df = pd.read_csv(fpath, dtype=str, low_memory=False)
    # Filter: county (agglvl_code=75), private (own_code=5), annual average (qtr=A)
    df = df[
        (df['agglvl_code'] == '75') &
        (df['own_code'] == '5') &
        (df['qtr'] == 'A')
    ].copy()
    df['year'] = yr
    df['annual_avg_emplvl'] = pd.to_numeric(df['annual_avg_emplvl'], errors='coerce')
    df['annual_avg_estabs'] = pd.to_numeric(df['annual_avg_estabs'], errors='coerce')
    df['area_fips'] = pd.to_numeric(df['area_fips'], errors='coerce').astype('Int64')
    df['source'] = 'api_slice'
    api_rows.append(df[['year','area_fips','annual_avg_emplvl','annual_avg_estabs',
                        'disclosure_code','source']])
    print(f"  {yr}: {len(df)} rows")

api = pd.concat(api_rows, ignore_index=True)
print(f"\nAPI slice rows (2014-2025): {len(api)}")

# --- Part C: Overlap assertion 2014-2019 ---
print("\n=== OVERLAP ASSERTION: 2014-2019 singlefile vs API slices ===")
overlap_mismatch_count = 0
overlap_max_diff = 0
mismatch_details = []

for yr in range(2014, 2020):
    sf_yr = sf[sf.year == yr][['area_fips','annual_avg_emplvl','disclosure_code']].copy()
    api_yr = api[api.year == yr][['area_fips','annual_avg_emplvl','disclosure_code']].copy()

    # Both should have non-suppressed cells
    sf_yr_ns = sf_yr[sf_yr.disclosure_code.isna() | (sf_yr.disclosure_code == '')].copy()
    api_yr_ns = api_yr[api_yr.disclosure_code.isna() | (api_yr.disclosure_code == '')].copy()

    # Common cells (non-suppressed in both)
    merged = sf_yr_ns.merge(api_yr_ns, on='area_fips', suffixes=('_sf','_api'))
    if len(merged) == 0:
        print(f"  {yr}: No common non-suppressed cells to compare")
        continue

    # Check exact equality
    merged['diff'] = (merged.annual_avg_emplvl_sf - merged.annual_avg_emplvl_api).abs()
    mismatches = merged[merged['diff'] > 0]
    max_diff = merged['diff'].max()

    if len(mismatches) > 0:
        print(f"  {yr}: {len(mismatches)} mismatches / {len(merged)} common cells, max |diff|={max_diff:.1f}")
        overlap_mismatch_count += len(mismatches)
        overlap_max_diff = max(overlap_max_diff, max_diff)
        mismatch_details.append({'year': yr, 'n_mismatches': len(mismatches),
                                 'n_common': len(merged), 'max_diff': max_diff})
    else:
        print(f"  {yr}: EXACT MATCH on all {len(merged)} common non-suppressed cells")

if overlap_mismatch_count > 0:
    print(f"\n  OVERLAP MISMATCH: {overlap_mismatch_count} total cells differ, max |diff|={overlap_max_diff:.1f}")
    print("  PROCEEDING ON SINGLEFILES for 1990-2019 as instructed")
else:
    print(f"\n  Overlap assertion PASSED: singlefiles and API slices agree on all 2014-2019 non-suppressed cells")

# Save mismatch report
pd.DataFrame(mismatch_details).to_csv(f"{OUT}/qcew_overlap_assertion.csv", index=False)

# --- Part D: Build full panel ---
# 1990-2019: singlefiles canonical
# 2020-2025: API slices
qcew_1990_2019 = sf.copy()
qcew_1990_2019['regime'] = 'singlefile'

qcew_2020_2025 = api[api.year >= 2020].copy()
qcew_2020_2025['regime'] = 'api_slice'
# Align columns
for col in ['total_annual_wages']:
    if col not in qcew_2020_2025.columns:
        qcew_2020_2025[col] = np.nan

qcew_2020_2025 = qcew_2020_2025.reindex(columns=['year','area_fips','annual_avg_emplvl',
                                                    'annual_avg_estabs','total_annual_wages',
                                                    'disclosure_code','source','regime'])

qcew_panel = pd.concat([qcew_1990_2019, qcew_2020_2025], ignore_index=True)
qcew_panel = qcew_panel.sort_values(['area_fips','year']).reset_index(drop=True)
print(f"\nFull QCEW panel 1990-2025: {len(qcew_panel)} rows")
print(f"  Counties/areas: {qcew_panel.area_fips.nunique()}")
print(f"  Year range: {qcew_panel.year.min()} - {qcew_panel.year.max()}")

# --- CT check ---
# QCEW switches to planning regions in 2024 data
ct_old_qcew = qcew_panel[qcew_panel.year <= 2023][
    qcew_panel[qcew_panel.year <= 2023].area_fips.between(9001, 9015)]
ct_new_qcew = qcew_panel[qcew_panel.year >= 2024][
    qcew_panel[qcew_panel.year >= 2024].area_fips.between(9110, 9190)]
print(f"\nCT check in QCEW:")
print(f"  CT county rows (09001-09015) in ≤2023: {len(ct_old_qcew)}")
print(f"  CT planning region rows (09110-09190) in 2024+: {len(ct_new_qcew)}")

# SPLICE MEMO: year counts
print("\n=== QCEW SPLICE MEMO ===")
yrc = qcew_panel.groupby(['year','regime'])['area_fips'].count()
print(yrc.to_string())

# Save
qcew_panel.to_csv(f"{WS}/workspace/data/qcew_county_722_1990_2025.csv", index=False)
print(f"\nSaved: qcew_county_722_1990_2025.csv ({len(qcew_panel)} rows)")

print("\nStep 1b COMPLETE")
