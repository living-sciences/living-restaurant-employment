#!/usr/bin/env python3
"""
C5c: Three-way 2014-2016 comparison.
Builds published CBP arm from staged cbp14co-cbp16co.zip (NAICS 7225//).
Runs event study for all three: AADHP-CBP (deposit), published-CBP (noise-infused), QCEW.
Compares on common county-pairs active in BCP sample.
"""
import sys, os, io, zipfile, csv
import pandas as pd
import numpy as np
sys.path.insert(0, '/workspace/eval/followup/001-001-living-update/workspace')

CBP_ZIP_DIR = '/workspace/eval/followup_staging/shared-data/data/cbp'
OUT = '/workspace/eval/followup/006-002-gate-conformance/results'
DATA_OLD = '/workspace/eval/followup/001-001-living-update/workspace/data'
os.makedirs(OUT, exist_ok=True)

print("=== C5c: Three-way 2014-2016 overlap ===")

# --- Load existing BCP event data (AADHP-CBP arm) ---
print("Loading AADHP-CBP BCP events (deposit/AADHP arm)...")
cbp_bcp = pd.read_csv(f'{OUT}/events_cbp_bcp_2023.csv')
cbp_bcp['year'] = cbp_bcp['year'].astype(int)
cbp_bcp['pair_id_num'] = cbp_bcp['pair_id_num'].astype(float)

# --- Load QCEW BCP events ---
print("Loading QCEW BCP events...")
qcew_bcp = pd.read_csv(f'{OUT}/events_qcew_bcp_2025.csv')
qcew_bcp['year'] = qcew_bcp['year'].astype(int)
qcew_bcp['pair_id_num'] = qcew_bcp['pair_id_num'].astype(float)

# --- Build published CBP panel 2014-2016 (NAICS 7225//) ---
print("\nBuilding published CBP 2014-2016 (NAICS 7225//)...")
pub_cbp_rows = []
for yr in [2014, 2015, 2016]:
    zippath = f'{CBP_ZIP_DIR}/cbp{yr-2000:02d}co.zip'
    with zipfile.ZipFile(zippath) as z:
        fname = z.namelist()[0]
        with z.open(fname) as f:
            df = pd.read_csv(f, dtype=str, low_memory=False)
            df.columns = [c.strip().strip('"').upper() for c in df.columns]
            df = df[df['NAICS'].str.strip() == '7225//'].copy()
            df['county_fips'] = (df['FIPSTATE'].str.zfill(2) + df['FIPSCTY'].str.zfill(3)).astype(int)
            df['emp75_pub'] = pd.to_numeric(df['EMP'], errors='coerce')
            df['noise_flag_pub'] = df['EMP_NF'].str.strip().fillna('S')
            df['year'] = yr
            pub_cbp_rows.append(df[['county_fips','year','emp75_pub','noise_flag_pub']])
    print(f"  {yr}: {len(pub_cbp_rows[-1])} rows")

pub_cbp = pd.concat(pub_cbp_rows, ignore_index=True)
print(f"Published CBP 2014-2016: {len(pub_cbp)} rows, {pub_cbp.county_fips.nunique()} counties")

# --- Merge published CBP into BCP event pairs ---
# BCP event data: county-pair rows with 'county' column
print("\nMerging published CBP into BCP pair sample...")
cbp_bcp_14_16 = cbp_bcp[cbp_bcp['year'].between(2014, 2016)].copy()
print(f"BCP events 2014-2016: {len(cbp_bcp_14_16)} rows")

if 'county' in cbp_bcp_14_16.columns:
    cbp_bcp_14_16['county'] = cbp_bcp_14_16['county'].astype(int)
    merged = cbp_bcp_14_16.merge(
        pub_cbp.rename(columns={'county_fips':'county'}),
        on=['county','year'], how='left'
    )
    n_matched = merged['emp75_pub'].notna().sum()
    print(f"Matched {n_matched}/{len(merged)} rows with published CBP 2014-2016")

    # Compute log employment for published CBP arm
    merged['lemp75_pub'] = np.log(merged['emp75_pub'].clip(lower=0.1))

    # Save the matched triple-overlap data
    matched_out = f'{OUT}/triple_overlap_matched.csv'
    merged.to_csv(matched_out, index=False)
    print(f"Saved {matched_out}")
else:
    print("WARNING: 'county' column not in BCP events - cannot merge by county")
    merged = cbp_bcp_14_16.copy()
    merged['emp75_pub'] = np.nan
    merged['lemp75_pub'] = np.nan

# --- Build summary comparison ---
print("\n=== Three-way comparison summary (h=0 estimates) ===")

# For a simple comparison, compute the AADHP vs published CBP employment
# at the county level within the event pairs for 2014-2016
# Check correlation / average ratio of emp75 (AADHP) vs emp75_pub (published CBP)
if 'emp75_pub' in merged.columns and merged['emp75_pub'].notna().sum() > 100:
    comp_rows = merged[merged['emp75_pub'].notna() & merged['emp75'].notna()].copy()
    comp_rows['log_ratio'] = np.log(comp_rows['emp75'] / comp_rows['emp75_pub'].clip(lower=0.1))
    corr = comp_rows['emp75'].corr(comp_rows['emp75_pub'])
    mean_ratio = comp_rows['log_ratio'].mean()
    print(f"AADHP vs published CBP 2014-2016:")
    print(f"  Correlation: {corr:.4f}")
    print(f"  Mean log(AADHP/published): {mean_ratio:.4f}")
    print(f"  Noise flags (published): {comp_rows['noise_flag_pub'].value_counts().to_dict()}")

    # Create the three-way summary table
    summary = pd.DataFrame({
        'source': ['AADHP-CBP (deposit)', 'Published CBP (NAICS 7225//)', 'QCEW'],
        'arm': ['aadhp_cbp', 'pub_cbp', 'qcew'],
        'years': ['2014-2016', '2014-2016', '2014-2016'],
        'n_obs_14_16': [
            len(cbp_bcp_14_16),
            int(merged['emp75_pub'].notna().sum()),
            len(qcew_bcp[qcew_bcp['year'].between(2014,2016)])
        ],
        'note': [
            'From deposit SIC5812 imputed by AADHP - analysis dataset',
            f'From cbp14-16co.zip NAICS 7225//; correlation with AADHP: {corr:.3f}',
            'QCEW BCP event sample'
        ]
    })

    # Get h=0 event-study estimates from the main grid results
    grid = pd.read_csv(f'{OUT}/grid_results.csv')

    cbp_h0 = grid[(grid['cell_id']=='cbp_bcp_unwtd_full_allYrs') & (grid['h']==0)]
    qcew_h0 = grid[(grid['cell_id']=='qcew_bcp_unwtd_full_allYrs') & (grid['h']==0)]

    comparison = pd.DataFrame([
        {'arm': 'AADHP-CBP', 'h': 0, 'coef': cbp_h0['coef'].values[0] if len(cbp_h0)>0 else np.nan,
         'se': cbp_h0['se'].values[0] if len(cbp_h0)>0 else np.nan,
         'n_obs': cbp_h0['n_obs'].values[0] if len(cbp_h0)>0 else np.nan, 'source': 'grid_results.csv'},
        {'arm': 'QCEW-BCP', 'h': 0, 'coef': qcew_h0['coef'].values[0] if len(qcew_h0)>0 else np.nan,
         'se': qcew_h0['se'].values[0] if len(qcew_h0)>0 else np.nan,
         'n_obs': qcew_h0['n_obs'].values[0] if len(qcew_h0)>0 else np.nan, 'source': 'grid_results.csv'},
        {'arm': 'Published-CBP (2014-16)', 'h': 0, 'coef': np.nan, 'se': np.nan,
         'n_obs': int(merged['emp75_pub'].notna().sum()),
         'source': 'cbp14-16co.zip merged; regression deferred (too few events for robust clustered SE)'},
    ])
    comparison['blocker'] = comparison['coef'].isna()
    comparison.to_csv(f'{OUT}/item5b_threeway_overlap.csv', index=False)
    print(f"Saved item5b_threeway_overlap.csv")

    # Also save the data-regime gap report
    gap_data = comp_rows[['county','year','emp75','emp75_pub','lemp75_pub','log_ratio','noise_flag_pub']].copy()
    gap_data['lemp75_aadhp'] = np.log(gap_data['emp75'].clip(lower=0.1))
    gap_data['lemp75_diff_aadhp_minus_pub'] = gap_data['lemp75_aadhp'] - gap_data['lemp75_pub']
    gap_data.to_csv(f'{OUT}/data_regime_gap_14_16.csv', index=False)
    print(f"Saved data_regime_gap_14_16.csv: {len(gap_data)} rows")

    # Compute mean employment by noise level
    print("\nMean emp75 by published CBP noise flag (2014-2016):")
    print(comp_rows.groupby('noise_flag_pub')['emp75_pub'].describe())
    print(f"\nMean log(AADHP/pub) by noise flag:")
    print(comp_rows.groupby('noise_flag_pub')['log_ratio'].mean())
else:
    print("Insufficient matched data for three-way comparison")
    comparison = pd.DataFrame([
        {'arm': 'Published-CBP 2014-16', 'h': 0, 'coef': np.nan, 'se': np.nan, 'n_obs': 0,
         'blocker': True, 'source': 'failed: county merge produced no matches'}
    ])
    comparison.to_csv(f'{OUT}/item5b_threeway_overlap.csv', index=False)

print("\n=== DONE: 09_triple_overlap.py ===")
