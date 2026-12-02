#!/usr/bin/env python3 -I
"""
Build CBP county×restaurant-industry panel 1990-2023.
Base: deposit-jnr-2024-4UNYO5 cbp_county_1990_2016.dta (SIC 5812)
Extension: CBP 2017-2023 raw zips, NAICS 7225//
Splice at 2016/2017; keep G/H/J flags post-2016.
CT rule: 2022+ uses planning regions (110-190); exclude from pair samples.
"""
import sys, os, io, zipfile, csv
import pandas as pd
import numpy as np

WS = "/workspace/eval/followup/001-001-living-update"
OUT = f"{WS}/results"
CBP_ZIP_DIR = "/workspace/eval/followup_staging/shared-data/data/cbp"
DEPOSIT_CBP = ("/workspace/eval/followup_staging/shared-data/data/"
               "deposit-jnr-2024-4UNYO5/JNR_replication_files/data/cbp/"
               "cbp_county_1990_2016.dta")

os.makedirs(OUT, exist_ok=True)
os.makedirs(f"{WS}/workspace/data", exist_ok=True)

print("=== Step 1a: Build CBP county×restaurant panel 1990-2023 ===")

# --- Part A: Load 1990-2016 base (SIC 5812 = Eating Places = NAICS 7225 equiv) ---
print("Loading deposit CBP 1990-2016...")
dep = pd.read_stata(DEPOSIT_CBP)
# Keep only SIC 5812 (restaurant industry)
rest90 = dep[dep.sic87dd == 5812].copy()
rest90 = rest90.rename(columns={'cty_fips': 'county_fips'})
rest90['county_fips'] = rest90['county_fips'].astype(int)
rest90['year'] = rest90['year'].astype(int)
# Rename for consistency
rest90 = rest90.rename(columns={'emp': 'emp75', 'est': 'est75', 'ap': 'ap75', 'qp1': 'qp1_75'})
rest90['noise_flag'] = 'imputed_aadhp'  # pre-2017 is AADHP imputed
rest90['regime'] = 'aadhp'
print(f"  Base 1990-2016: {len(rest90)} rows, {rest90.county_fips.nunique()} counties")
print(f"  Year range: {rest90.year.min()} - {rest90.year.max()}")

# --- Part B: Load CBP 2017-2023 (NAICS 7225//) ---
print("\nLoading CBP 2017-2023 (NAICS 7225//)...")
rows_new = []
flag_counts = {}

for yr in range(2017, 2024):
    zippath = f"{CBP_ZIP_DIR}/cbp{yr-2000:02d}co.zip"
    with zipfile.ZipFile(zippath) as z:
        fname = [f for f in z.namelist() if f.endswith('.txt')][0]
        with z.open(fname) as f:
            # Read the CSV
            if yr <= 2021:
                # Has empflag column: fipstate,fipscty,naics,empflag,emp_nf,emp,...
                df = pd.read_csv(f, dtype=str, low_memory=False)
                df.columns = [c.strip().strip('"') for c in df.columns]
                # Filter NAICS 7225//
                df = df[df['naics'] == '7225//'].copy()
                # county FIPS = fipstate + fipscty
                df['county_fips'] = (df['fipstate'].str.zfill(2) + df['fipscty'].str.zfill(3)).astype(int)
                # Employment: emp (noise-infused)
                df['emp75'] = pd.to_numeric(df['emp'], errors='coerce')
                # Noise flag: emp_nf (G/H/J/N/S)
                df['noise_flag'] = df['emp_nf'].str.strip().fillna('S')
                # Also keep empflag (the old D-flag)
                df['empflag'] = df.get('empflag', pd.Series([''] * len(df))).str.strip()
                df['est75'] = pd.to_numeric(df['est'], errors='coerce')
                df['ap75'] = pd.to_numeric(df['ap'], errors='coerce')
            else:
                # 2022+: no empflag, different columns: fipstate,fipscty,naics,emp_nf,emp,...
                df = pd.read_csv(f, dtype=str, low_memory=False)
                df.columns = [c.strip().strip('"') for c in df.columns]
                df = df[df['naics'] == '7225//'].copy()
                df['county_fips'] = (df['fipstate'].str.zfill(2) + df['fipscty'].str.zfill(3)).astype(int)
                df['emp75'] = pd.to_numeric(df['emp'], errors='coerce')
                df['noise_flag'] = df['emp_nf'].str.strip().fillna('S')
                df['empflag'] = ''
                df['est75'] = pd.to_numeric(df['est'], errors='coerce')
                df['ap75'] = pd.to_numeric(df['ap'], errors='coerce')

            df['year'] = yr
            df['regime'] = 'noise_infused'
            df = df[['year','county_fips','emp75','est75','ap75','noise_flag','empflag','regime']]

            # Count flags
            fc = df['noise_flag'].value_counts().to_dict()
            flag_counts[yr] = fc

            rows_new.append(df)
            print(f"  {yr}: {len(df)} NAICS 7225// county rows, flags={fc}")

ext = pd.concat(rows_new, ignore_index=True)
print(f"\nExtension 2017-2023: {len(ext)} rows")

# --- CT rule check ---
# 2022-2023: CT appears as planning regions (09110-09190), not old counties (09001-09015)
ct_old = ext[ext.year <= 2021][ext[ext.year <= 2021].county_fips.between(9001, 9015)]
ct_new = ext[ext.year >= 2022][ext[ext.year >= 2022].county_fips.between(9110, 9190)]
print(f"\nCT check: {len(ct_old)} CT county rows in 2017-2021")
print(f"CT planning regions in 2022-2023: {len(ct_new)} rows, fips={sorted(ct_new.county_fips.unique().tolist())}")

# --- Splice memo data ---
# Counts and flag shares by year for restaurant industry
splice_rows = []
for yr in range(2017, 2024):
    ydf = ext[ext.year == yr]
    total = len(ydf)
    for flag in ['G', 'H', 'J', 'S', 'N']:
        cnt = (ydf.noise_flag == flag).sum()
        splice_rows.append({'year': yr, 'flag': flag, 'count': int(cnt),
                           'share': cnt/total if total > 0 else 0, 'total_cells': int(total)})

splice_df = pd.DataFrame(splice_rows)

# --- Align columns and stack ---
# Base columns: year, county_fips, emp75, est75, ap75, noise_flag, empflag, regime
# For base 1990-2016, add missing columns
rest90['noise_flag'] = 'imputed_aadhp'
rest90['empflag'] = ''
rest90['county_fips'] = rest90['county_fips'].astype(int)

# Keep only needed columns
base_cols = ['year', 'county_fips', 'emp75', 'est75', 'ap75', 'noise_flag', 'empflag', 'regime']
rest90_out = rest90[base_cols].copy()
ext_out = ext[base_cols].copy()

# Full panel
cbp_panel = pd.concat([rest90_out, ext_out], ignore_index=True)
cbp_panel = cbp_panel.sort_values(['county_fips', 'year']).reset_index(drop=True)
print(f"\nFull CBP panel 1990-2023: {len(cbp_panel)} rows")
print(f"  Counties: {cbp_panel.county_fips.nunique()}")
print(f"  Years: {cbp_panel.year.min()} - {cbp_panel.year.max()}")

# CT planning region rows (keep in raw panel, exclude from pair samples)
ct_planning = cbp_panel[cbp_panel.county_fips.between(9110, 9190)].copy()
print(f"\nCT planning region rows in CBP panel (keep in raw, exclude from pairs): {len(ct_planning)}")

# Save
cbp_panel.to_csv(f"{WS}/workspace/data/cbp_county_restaurant_1990_2023.csv", index=False)
splice_df.to_csv(f"{WS}/results/cbp_splice_flag_counts.csv", index=False)
print(f"\nSaved: cbp_county_restaurant_1990_2023.csv ({len(cbp_panel)} rows)")
print(f"Saved: cbp_splice_flag_counts.csv")

# --- Print splice summary ---
print("\n=== SPLICE MEMO (CBP) ===")
print(f"Base (1990-2016, AADHP imputed): {len(rest90_out)} rows, {rest90_out.county_fips.nunique()} counties")
print(f"Extension (2017-2023, noise-infused): {len(ext_out)} rows")
print(f"Splice year: 2016->2017 (AADHP imputed -> published noise-infused employment)")
print("\nNoise flag counts by year for NAICS 7225//:")
print(splice_df.pivot(index='year', columns='flag', values=['count','share']).to_string())
print("\nCT planning regions: FIPS 09110-09190 in 2022-2023 CBP")
print(f"  These will be EXCLUDED from all BCP/MSCZ pair samples (instruction item 1d)")
print(f"  CT old counties (09001-09015) present in 2017-2021: {len(ct_old)} rows")

print("\nStep 1a COMPLETE")
