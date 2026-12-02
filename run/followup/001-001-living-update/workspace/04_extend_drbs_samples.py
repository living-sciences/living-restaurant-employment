#!/usr/bin/env python3 -I
"""
Extend DRBS CBP and QCEW sample panels to new year endpoints.
CBP: 1990-2016 → 1990-2023 (using NAICS 7225 employment)
QCEW: 1990-2019 → 1990-2025 (using NAICS 722 employment)
REWRITTEN: vectorized merges, correct pop path, CT rules.
"""
import sys, os
import pandas as pd
import numpy as np

WS = "/workspace/eval/followup/001-001-living-update"
OUT = f"{WS}/results"
DATA = f"{WS}/workspace/data"
DRBS_CBP = "/workspace/eval/replication/codebase/DRBS/data/clean/cbp"
DRBS_QCEW = "/workspace/eval/replication/codebase/DRBS/data/clean/qcew"
POP_FILE = ("/workspace/eval/followup_staging/shared-data/data/"
            "deposit-drbs-GTOOOC/data/clean/other/county_pop_15_64.dta")

os.makedirs(DATA, exist_ok=True)
os.makedirs(OUT, exist_ok=True)

print("=== Step 4: Extend DRBS sample panels ===")

# ----------------------------------------------------------------
# 0. Load shared inputs
# ----------------------------------------------------------------
print("\n--- Loading shared inputs ---")

# County population (SEER through 2022)
pop_df = pd.read_stata(POP_FILE)
pop_df = pop_df.dropna(subset=['countyfips', 'year', 'pop'])
pop_df['countyfips'] = pop_df['countyfips'].astype(int)
pop_df['year'] = pop_df['year'].astype(int)
pop_df = pop_df[['countyfips', 'year', 'pop']]
pop2022 = pop_df[pop_df.year == 2022].set_index('countyfips')['pop']
pop_wide = pop_df.set_index(['countyfips', 'year'])['pop']
print(f"  Pop data: {len(pop_df)} rows, 1990-{pop_df.year.max()}")

def get_pop_series(counties, years):
    yr_cap = np.minimum(years.astype(int), 2022)
    idx = pd.MultiIndex.from_arrays([counties.astype(int), yr_cap])
    return pop_wide.reindex(idx).values

# CBP extension panel 2017-2023
cbp_ext = pd.read_csv(f"{DATA}/cbp_county_restaurant_1990_2023.csv")
cbp_17_23 = cbp_ext[cbp_ext.year >= 2017][['year', 'county_fips', 'emp75', 'noise_flag']].copy()
cbp_17_23 = cbp_17_23.rename(columns={'county_fips': 'county'})
print(f"  CBP 2017-2023: {len(cbp_17_23)} rows")

# QCEW extension panel 2020-2025
qcew_ext = pd.read_csv(f"{DATA}/qcew_county_722_1990_2025.csv")
qcew_20_25 = qcew_ext[qcew_ext.year >= 2020][['year', 'area_fips', 'annual_avg_emplvl', 'disclosure_code']].copy()
qcew_20_25 = qcew_20_25.rename(columns={'area_fips': 'countyfips', 'annual_avg_emplvl': 'annual_avg_emplvl75',
                                         'disclosure_code': 'disclosure_code75'})
qcew_20_25['countyfips'] = pd.to_numeric(qcew_20_25['countyfips'], errors='coerce')
print(f"  QCEW 2020-2025: {len(qcew_20_25)} rows")

# CZ crosswalk
cz_xw = pd.read_stata('/tmp/czxw/cw_cty_czone.dta')
cz_xw['cty_fips'] = cz_xw['cty_fips'].astype(int)
cz_xw['czone'] = cz_xw['czone'].astype(float)
cz_xw['statefips'] = (cz_xw['cty_fips'] // 1000).astype(float)
print(f"  CZ crosswalk: {len(cz_xw)} rows")

# ----------------------------------------------------------------
# 1. CBP BCP extension (1990-2016 → 1990-2023)
# ----------------------------------------------------------------
print("\n--- CBP BCP extension ---")
cbp_bcp = pd.read_stata(f"{DRBS_CBP}/bcp_sample.dta")
cbp_bcp['county'] = cbp_bcp['county'].astype(float).astype(int)
cbp_bcp['year'] = cbp_bcp['year'].astype(float).astype(int)
print(f"  Base: {cbp_bcp.shape}, years {cbp_bcp.year.min()}-{cbp_bcp.year.max()}")

# Structural metadata (time-invariant per county)
struct_cols = [c for c in ['county', 'pair_id_num', 'pair_id_county', 'statefips',
               'countypair', 'czone_0', 'czone_1', 'multi_0', 'multi_1',
               'statea', 'stateb', 'pairtimes', 'st_min', 'st_max',
               'bordersegment', 'wagerank90'] if c in cbp_bcp.columns]
county_meta = (cbp_bcp[cbp_bcp.year == cbp_bcp.year.max()]
               [struct_cols].drop_duplicates('county').set_index('county'))

ct_counties_cbp = set(cbp_bcp[cbp_bcp.county.between(9001, 9015)]['county'].unique())

# Cross product: counties × new years, then merge employment
counties_in_bcp = cbp_bcp['county'].unique()
skeleton = pd.MultiIndex.from_product([range(2017, 2024), counties_in_bcp],
                                       names=['year', 'county'])
skeleton = pd.DataFrame(index=skeleton).reset_index()
skeleton = skeleton.merge(cbp_17_23, on=['year', 'county'], how='left')

# CT 2022+: geography break
ct_break_cbp = skeleton['county'].isin(ct_counties_cbp) & (skeleton['year'] >= 2022)
skeleton.loc[ct_break_cbp, 'emp75'] = np.nan
skeleton.loc[ct_break_cbp, 'noise_flag'] = 'CT_geography_break'

# Merge metadata
skeleton = skeleton.merge(county_meta.reset_index(), on='county', how='left')

# Population (vectorized)
skeleton['pop'] = get_pop_series(skeleton['county'].values, skeleton['year'].values)
skeleton['lemp75'] = np.log(skeleton['emp75'].replace(0, np.nan))
skeleton['lpop'] = np.log(skeleton['pop'].replace(0, np.nan))
skeleton['mw'] = np.nan
skeleton['fed_mw'] = 7.25
skeleton['lmw'] = np.nan

for c in cbp_bcp.columns:
    if c not in skeleton.columns:
        skeleton[c] = np.nan
skeleton = skeleton.reindex(columns=list(cbp_bcp.columns) + ['noise_flag'])

cbp_bcp_full = pd.concat([cbp_bcp, skeleton], ignore_index=True)
cbp_bcp_full = cbp_bcp_full.sort_values(['county', 'year']).reset_index(drop=True)
print(f"  Extended: {cbp_bcp_full.shape}, years {cbp_bcp_full.year.min()}-{cbp_bcp_full.year.max()}")

ct_pairs_cbp = cbp_bcp_full[cbp_bcp_full['county'].between(9001, 9015)]['pair_id_num'].dropna().unique()
ct_rows_22plus = cbp_bcp_full[(cbp_bcp_full['county'].between(9001, 9015)) & (cbp_bcp_full['year'] >= 2022)]
print(f"  CT-involved pair_id_num values: {len(ct_pairs_cbp)}")
print(f"  CT rows 2022-2023 (emp=NaN): {len(ct_rows_22plus)}")

cbp_bcp_full.to_csv(f"{DATA}/cbp_bcp_extended_1990_2023.csv", index=False)
print(f"  Saved cbp_bcp_extended_1990_2023.csv ({len(cbp_bcp_full)} rows)")


# ----------------------------------------------------------------
# 2. CBP MSCZ extension (1990-2016 → 1990-2023)
# ----------------------------------------------------------------
print("\n--- CBP MSCZ extension ---")
cbp_mscz = pd.read_stata(f"{DRBS_CBP}/mscz_sample.dta")
cbp_mscz['year'] = cbp_mscz['year'].astype(float).astype(int)
print(f"  Base: {cbp_mscz.shape}, years {cbp_mscz.year.min()}-{cbp_mscz.year.max()}")

# Aggregate CBP county to czone×state
cbp_17_23_cz = cbp_17_23.rename(columns={'county': 'cty_fips'}).merge(
    cz_xw[['cty_fips', 'czone', 'statefips']], on='cty_fips', how='left')
# Exclude CT planning regions
cbp_17_23_cz = cbp_17_23_cz[~cbp_17_23_cz['cty_fips'].between(9110, 9190)]
cbp_17_23_cz['emp75'] = pd.to_numeric(cbp_17_23_cz['emp75'], errors='coerce').fillna(0)

czstate_emp_cbp = (cbp_17_23_cz.dropna(subset=['czone', 'statefips'])
                   .groupby(['year', 'czone', 'statefips'])['emp75'].sum()
                   .reset_index())

# MSCZ metadata per czstate
mscz_struct = [c for c in ['pair_id_num', 'czone', 'statefips', 'pair_id_czstate',
                             'statea', 'stateb', 'st_min', 'st_max', 'czonestate',
                             'region', 'wagerank90', 'pairtimes', 'bordersegment'] if c in cbp_mscz.columns]
mscz_meta = cbp_mscz[cbp_mscz.year == cbp_mscz.year.max()][mscz_struct].drop_duplicates()

czstate_pairs = mscz_meta[['czone', 'statefips', 'pair_id_czstate']].drop_duplicates()
mscz_skel = pd.DataFrame(
    [(yr, row.czone, row.statefips, row.pair_id_czstate)
     for yr in range(2017, 2024)
     for _, row in czstate_pairs.iterrows()],
    columns=['year', 'czone', 'statefips', 'pair_id_czstate'])
mscz_skel['czone'] = mscz_skel['czone'].astype(float)
mscz_skel['statefips'] = mscz_skel['statefips'].astype(float)

mscz_skel = mscz_skel.merge(czstate_emp_cbp, on=['year', 'czone', 'statefips'], how='left')
mscz_skel = mscz_skel.merge(mscz_meta, on=['czone', 'statefips', 'pair_id_czstate'], how='left')

# CZstate population
czstate_pop_rows = []
for yr in range(2017, 2024):
    yr_cap = min(yr, 2022)
    p = pop_df[pop_df.year == yr_cap].rename(columns={'countyfips': 'cty_fips'})
    p_cz = p.merge(cz_xw[['cty_fips', 'czone', 'statefips']], on='cty_fips', how='left')
    agg = p_cz.dropna(subset=['czone', 'statefips']).groupby(['czone', 'statefips'])['pop'].sum().reset_index()
    agg['year'] = yr
    czstate_pop_rows.append(agg)
czstate_pop_cbp = pd.concat(czstate_pop_rows, ignore_index=True)

mscz_skel = mscz_skel.merge(czstate_pop_cbp, on=['year', 'czone', 'statefips'], how='left')
mscz_skel['lemp75'] = np.log(mscz_skel['emp75'].replace(0, np.nan))
mscz_skel['lpop'] = np.log(mscz_skel['pop'].replace(0, np.nan))
mscz_skel['mw'] = np.nan
mscz_skel['fed_mw'] = 7.25
mscz_skel['lmw'] = np.nan

for c in cbp_mscz.columns:
    if c not in mscz_skel.columns:
        mscz_skel[c] = np.nan
mscz_skel = mscz_skel.reindex(columns=list(cbp_mscz.columns))

cbp_mscz_full = pd.concat([cbp_mscz, mscz_skel], ignore_index=True)
cbp_mscz_full = cbp_mscz_full.sort_values(['pair_id_czstate', 'year']).reset_index(drop=True)
print(f"  Extended: {cbp_mscz_full.shape}, years {cbp_mscz_full.year.min()}-{cbp_mscz_full.year.max()}")

cbp_mscz_full.to_csv(f"{DATA}/cbp_mscz_extended_1990_2023.csv", index=False)
print(f"  Saved cbp_mscz_extended_1990_2023.csv ({len(cbp_mscz_full)} rows)")


# ----------------------------------------------------------------
# 3. QCEW BCP extension (1990-2019 → 1990-2025)
# ----------------------------------------------------------------
print("\n--- QCEW BCP extension ---")
qcew_bcp = pd.read_stata(f"{DRBS_QCEW}/bcp_sample.dta")
qcew_bcp['countyfips'] = qcew_bcp['countyfips'].astype(float).astype(int)
qcew_bcp['year'] = qcew_bcp['year'].astype(float).astype(int)
print(f"  Base: {qcew_bcp.shape}, years {qcew_bcp.year.min()}-{qcew_bcp.year.max()}")

ct_counties_qcew = set(qcew_bcp[qcew_bcp.countyfips.between(9001, 9015)]['countyfips'].unique())
ct_pairs_qcew = qcew_bcp[qcew_bcp.countyfips.between(9001, 9015)]['pair_id_num'].dropna().unique()
print(f"  CT counties in QCEW BCP: {sorted(ct_counties_qcew)}")
print(f"  CT-involved pairs: {len(ct_pairs_qcew)}")

qcew_struct = [c for c in ['countyfips', 'pair_id', 'pair_id_county', 'pair_id_num',
               'statefips', 'czone', 'statename', 'stateabb', 'area_title'] if c in qcew_bcp.columns]
q_meta = (qcew_bcp[qcew_bcp.year == qcew_bcp.year.max()]
          [qcew_struct].drop_duplicates('countyfips').set_index('countyfips'))

counties_qcew = qcew_bcp['countyfips'].unique()
q_skel = pd.DataFrame(
    [(yr, c) for yr in range(2020, 2026) for c in counties_qcew],
    columns=['year', 'countyfips'])

q_skel = q_skel.merge(qcew_20_25[['year', 'countyfips', 'annual_avg_emplvl75', 'disclosure_code75']],
                       on=['year', 'countyfips'], how='left')

# CT 2024+
ct_break_q = q_skel['countyfips'].isin(ct_counties_qcew) & (q_skel['year'] >= 2024)
q_skel.loc[ct_break_q, 'annual_avg_emplvl75'] = np.nan
q_skel.loc[ct_break_q, 'disclosure_code75'] = 'CT_geography_break'

q_skel = q_skel.merge(q_meta.reset_index(), on='countyfips', how='left')
q_skel['pop'] = get_pop_series(q_skel['countyfips'].values, q_skel['year'].values)
q_skel['lemp75'] = np.log(q_skel['annual_avg_emplvl75'].replace(0, np.nan))
q_skel['lpop'] = np.log(q_skel['pop'].replace(0, np.nan))
q_skel['mw'] = np.nan
q_skel['fed_mw'] = 7.25
q_skel['lmw'] = np.nan

for c in qcew_bcp.columns:
    if c not in q_skel.columns:
        q_skel[c] = np.nan
q_skel = q_skel.reindex(columns=list(qcew_bcp.columns))

qcew_bcp_full = pd.concat([qcew_bcp, q_skel], ignore_index=True)
qcew_bcp_full = qcew_bcp_full.sort_values(['countyfips', 'year']).reset_index(drop=True)
print(f"  Extended: {qcew_bcp_full.shape}, years {qcew_bcp_full.year.min()}-{qcew_bcp_full.year.max()}")

ct_rows_24plus = qcew_bcp_full[(qcew_bcp_full['countyfips'].between(9001, 9015)) & (qcew_bcp_full['year'] >= 2024)]
print(f"  CT rows 2024-2025 (emp=NaN): {len(ct_rows_24plus)}")

qcew_bcp_full.to_csv(f"{DATA}/qcew_bcp_extended_1990_2025.csv", index=False)
print(f"  Saved qcew_bcp_extended_1990_2025.csv ({len(qcew_bcp_full)} rows)")


# ----------------------------------------------------------------
# 4. QCEW MSCZ extension (1990-2019 → 1990-2025)
# ----------------------------------------------------------------
print("\n--- QCEW MSCZ extension ---")
qcew_mscz = pd.read_stata(f"{DRBS_QCEW}/mscz_sample.dta")
qcew_mscz['year'] = qcew_mscz['year'].astype(float).astype(int)
print(f"  Base: {qcew_mscz.shape}, years {qcew_mscz.year.min()}-{qcew_mscz.year.max()}")

qcew_20_25_cz = qcew_20_25.copy()
qcew_20_25_cz = qcew_20_25_cz[~qcew_20_25_cz['countyfips'].between(9110, 9190)]
qcew_20_25_cz = qcew_20_25_cz.rename(columns={'countyfips': 'cty_fips'}).merge(
    cz_xw[['cty_fips', 'czone', 'statefips']], on='cty_fips', how='left')
qcew_20_25_cz['annual_avg_emplvl75'] = pd.to_numeric(qcew_20_25_cz['annual_avg_emplvl75'], errors='coerce').fillna(0)

czstate_emp_q = (qcew_20_25_cz.dropna(subset=['czone', 'statefips'])
                 .groupby(['year', 'czone', 'statefips'])['annual_avg_emplvl75'].sum()
                 .reset_index())

qmscz_struct = [c for c in ['pair_id', 'czone', 'statefips', 'pair_id_czstate',
                              'czstate', 'statename', 'pair_id_num'] if c in qcew_mscz.columns]
qm_meta = qcew_mscz[qcew_mscz.year == qcew_mscz.year.max()][qmscz_struct].drop_duplicates()

czstate_pairs_q = qm_meta[['czone', 'statefips', 'pair_id_czstate']].drop_duplicates()
qmscz_skel = pd.DataFrame(
    [(yr, row.czone, row.statefips, row.pair_id_czstate)
     for yr in range(2020, 2026)
     for _, row in czstate_pairs_q.iterrows()],
    columns=['year', 'czone', 'statefips', 'pair_id_czstate'])
qmscz_skel['czone'] = qmscz_skel['czone'].astype(float)
qmscz_skel['statefips'] = qmscz_skel['statefips'].astype(float)

qmscz_skel = qmscz_skel.merge(czstate_emp_q, on=['year', 'czone', 'statefips'], how='left')
qmscz_skel = qmscz_skel.merge(qm_meta, on=['czone', 'statefips', 'pair_id_czstate'], how='left')

czstate_pop_q_rows = []
for yr in range(2020, 2026):
    yr_cap = min(yr, 2022)
    p = pop_df[pop_df.year == yr_cap].rename(columns={'countyfips': 'cty_fips'})
    p_cz = p.merge(cz_xw[['cty_fips', 'czone', 'statefips']], on='cty_fips', how='left')
    agg = p_cz.dropna(subset=['czone', 'statefips']).groupby(['czone', 'statefips'])['pop'].sum().reset_index()
    agg['year'] = yr
    czstate_pop_q_rows.append(agg)
czstate_pop_q = pd.concat(czstate_pop_q_rows, ignore_index=True)

qmscz_skel = qmscz_skel.merge(czstate_pop_q, on=['year', 'czone', 'statefips'], how='left')
qmscz_skel['lemp75'] = np.log(qmscz_skel['annual_avg_emplvl75'].replace(0, np.nan))
qmscz_skel['lpop'] = np.log(qmscz_skel['pop'].replace(0, np.nan))
qmscz_skel['mw'] = np.nan
qmscz_skel['fed_mw'] = 7.25
qmscz_skel['lmw'] = np.nan

for c in qcew_mscz.columns:
    if c not in qmscz_skel.columns:
        qmscz_skel[c] = np.nan
qmscz_skel = qmscz_skel.reindex(columns=list(qcew_mscz.columns))

qcew_mscz_full = pd.concat([qcew_mscz, qmscz_skel], ignore_index=True)
qcew_mscz_full = qcew_mscz_full.sort_values(['pair_id_czstate', 'year']).reset_index(drop=True)
print(f"  Extended: {qcew_mscz_full.shape}, years {qcew_mscz_full.year.min()}-{qcew_mscz_full.year.max()}")

qcew_mscz_full.to_csv(f"{DATA}/qcew_mscz_extended_1990_2025.csv", index=False)
print(f"  Saved qcew_mscz_extended_1990_2025.csv ({len(qcew_mscz_full)} rows)")


# ----------------------------------------------------------------
# CT dropping summary
# ----------------------------------------------------------------
print("\n=== CT DROPPING SUMMARY ===")
print(f"CBP: CT old counties lose CBP data from 2022 (geography break)")
print(f"  CT-involved pair_id_num: {len(ct_pairs_cbp)}")
print(f"  CT county-year rows 2022-2023 emp=NaN: {len(ct_rows_22plus)}")
print(f"\nQCEW: CT old counties lose QCEW data from 2024 (geography break)")
print(f"  CT-involved pair_id_num: {len(ct_pairs_qcew)}")
print(f"  CT county-year rows 2024-2025 emp=NaN: {len(ct_rows_24plus)}")

pd.DataFrame([{
    'cbp_ct_pairs': len(ct_pairs_cbp),
    'cbp_ct_rows_22_23': len(ct_rows_22plus),
    'cbp_ct_drop_from': 2022,
    'qcew_ct_pairs': len(ct_pairs_qcew),
    'qcew_ct_rows_24_25': len(ct_rows_24plus),
    'qcew_ct_drop_from': 2024,
}]).to_csv(f"{OUT}/ct_dropping_summary.csv", index=False)
print(f"\nSaved ct_dropping_summary.csv")
print("\nStep 4 COMPLETE")

# --- END OF SCRIPT (old version removed) ---
if False:
    os.makedirs(f"{WS}/workspace/data", exist_ok=True)
os.makedirs(OUT, exist_ok=True)

print("=== Step: Extend DRBS sample panels ===")

# --- Load county population data (SEER through 2022) ---
print("Loading county population data...")
pop_df = pd.read_stata(f"{DRBS_OTHER}/county_pop_15_64.dta")
pop_df = pop_df.dropna(subset=['countyfips','year','pop'])
pop_df['countyfips'] = pop_df['countyfips'].astype(int)
pop_df['year'] = pop_df['year'].astype(int)
pop_df = pop_df[['countyfips','year','pop']].rename(columns={'countyfips':'county_fips'})
# 2022 values for holding
pop_2022 = pop_df[pop_df.year == 2022].set_index('county_fips')['pop'].to_dict()
print(f"  Population data: {len(pop_df)} rows, counties {pop_df.county_fips.nunique()}, years {pop_df.year.min()}-{pop_df.year.max()}")

# --- Load CBP restaurant panel 2017-2023 ---
print("Loading CBP extension panel (2017-2023)...")
cbp_ext = pd.read_csv(f"{WS}/workspace/data/cbp_county_restaurant_1990_2023.csv")
cbp_ext_17_23 = cbp_ext[cbp_ext.year >= 2017].copy()
cbp_ext_17_23['county_fips'] = cbp_ext_17_23['county_fips'].astype(int)
print(f"  CBP 2017-2023: {len(cbp_ext_17_23)} rows")

# --- Load QCEW panel 2020-2025 ---
print("Loading QCEW extension panel (2020-2025)...")
qcew_ext = pd.read_csv(f"{WS}/workspace/data/qcew_county_722_1990_2025.csv")
qcew_ext_20_25 = qcew_ext[qcew_ext.year >= 2020].copy()
qcew_ext_20_25['area_fips'] = qcew_ext_20_25['area_fips'].astype('Int64')
print(f"  QCEW 2020-2025: {len(qcew_ext_20_25)} rows")

def extend_bcp_sample(base_dta, cbp_or_qcew, new_years, panel_df,
                       fips_col='county', emp_col_base='emp75',
                       ct_drop_from=None):
    """
    Extend a DRBS BCP sample to new years.
    base_dta: path to existing sample .dta
    cbp_or_qcew: 'cbp' or 'qcew'
    new_years: list of new years to add
    panel_df: the new employment data (county×year)
    fips_col: column name for county FIPS in base sample
    emp_col_base: employment variable name in base sample
    ct_drop_from: year from which CT planning regions should be excluded (None = no issue)
    """
    print(f"\nExtending {cbp_or_qcew} BCP sample...")
    base = pd.read_stata(base_dta)
    base[fips_col] = base[fips_col].astype(float).astype(int)
    base['year'] = base['year'].astype(float).astype(int)

    print(f"  Base: {len(base)} rows, years {base.year.min()}-{base.year.max()}")
    print(f"  Counties in base: {base[fips_col].nunique()}")

    # Get 2016 (CBP) or 2019 (QCEW) values for filling metadata
    last_year = base.year.max()
    last_yr_data = base[base.year == last_year].copy()

    # Build lookup for county metadata (doesn't change over time)
    meta_cols = [c for c in base.columns if c not in ['year', emp_col_base, 'mw', 'fed_mw',
                                                        'lemp75', 'lmw', 'lpop', 'pop',
                                                        'ap75', 'qp1', 'est', 'avg_earnings',
                                                        'real_earnings', 'learn75', 'lemp_other',
                                                        'avg_earnings_other', 'real_earnings_other',
                                                        'learn_other', 'totpop', 'totemp', 'totap',
                                                        'totqp1', 'totest', 'wageap', 'wageqp',
                                                        'totwageap', 'totwageqp', 'totwageapm',
                                                        'totwageqpm', 'annual_avg_emplvl70',
                                                        'annual_avg_emplvl75', 'total_annual_wages70',
                                                        'total_annual_wages75', 'annual_avg_estabs70',
                                                        'annual_avg_estabs75', 'disclosure_code70',
                                                        'disclosure_code75', 'lemp75', 'lmw',
                                                        'obs', 'missing70', 'suppressed70', 'mis_sup70',
                                                        'prop_mis_sup70', 'balanced_full_70',
                                                        'balanced_90_70', 'missing75', 'suppressed75',
                                                        'mis_sup75', 'prop_mis_sup75', 'balanced_full_75',
                                                        'balanced_90_75']]

    # Build county→metadata lookup from most recent year
    county_meta = last_yr_data.set_index(fips_col)[meta_cols].to_dict('index')

    # CT counties in base
    ct_counties = base[base[fips_col].between(9001, 9015)][fips_col].unique()
    print(f"  CT counties in base sample: {sorted(ct_counties)}")

    # Build new year rows
    new_rows = []
    for yr in new_years:
        # Get employment for this year
        if cbp_or_qcew == 'cbp':
            yr_emp = panel_df[panel_df['year'] == yr][['county_fips','emp75','noise_flag']].copy()
            yr_emp = yr_emp.rename(columns={'county_fips': fips_col})
        else:
            yr_emp = panel_df[panel_df['year'] == yr][['area_fips','annual_avg_emplvl']].copy()
            yr_emp['area_fips'] = yr_emp['area_fips'].astype('Int64').astype(int)
            yr_emp = yr_emp.rename(columns={'area_fips': fips_col, 'annual_avg_emplvl': emp_col_base})

        # For each county in the base sample
        counties_in_base = base[fips_col].unique()

        for county in counties_in_base:
            # CT rule:
            # For CBP 2022+: CT old counties don't appear in CBP (replaced by planning regions)
            # For QCEW 2024+: same thing
            if ct_drop_from is not None and yr >= ct_drop_from and county in [9001,9003,9005,9007,9009,9011,9013,9015]:
                # CT county won't have data - will get NA employment
                pass  # Will be handled as missing employment

            meta = county_meta.get(int(county), {})

            # Get employment
            emp_match = yr_emp[yr_emp[fips_col] == county]
            if len(emp_match) == 0:
                emp_val = np.nan
                noise_flag = 'missing'
            else:
                emp_val = float(emp_match[emp_col_base].values[0])
                if cbp_or_qcew == 'cbp':
                    noise_flag = str(emp_match['noise_flag'].values[0]) if 'noise_flag' in emp_match.columns else 'G'
                else:
                    noise_flag = 'qcew'

            # Get population
            if yr <= 2022:
                pop_val = pop_df[(pop_df.county_fips == county) & (pop_df.year == yr)]['pop'].values
                pop_val = float(pop_val[0]) if len(pop_val) > 0 else pop_2022.get(county, np.nan)
            else:
                pop_val = pop_2022.get(county, np.nan)  # Hold at 2022

            # Build row
            row = {'year': yr, fips_col: county, emp_col_base: emp_val, 'pop': pop_val}
            row['noise_flag'] = noise_flag
            # MW will be filled by the R event detection script
            row['mw'] = np.nan
            row['fed_mw'] = 7.25
            # Add metadata
            row.update(meta)

            new_rows.append(row)

        print(f"  Added {yr}: {len(new_rows) - (len(new_rows) - len(counties_in_base))} rows")

    # Combine base and extension
    new_df = pd.DataFrame(new_rows)

    # Keep only columns that exist in base + noise_flag
    keep_cols = list(base.columns) + ['noise_flag']
    # Align: add missing columns with NaN
    for c in base.columns:
        if c not in new_df.columns:
            new_df[c] = np.nan

    # Add lemp75 and lpop
    new_df['lemp75'] = np.log(new_df[emp_col_base].replace(0, np.nan))
    new_df['lpop'] = np.log(new_df['pop'].replace(0, np.nan))
    new_df['lmw'] = np.nan  # Will be set by event detection

    # Stack
    ext_full = pd.concat([base, new_df], ignore_index=True)
    ext_full = ext_full.sort_values([fips_col, 'year']).reset_index(drop=True)

    print(f"  Extended sample: {len(ext_full)} rows, years {ext_full.year.min()}-{ext_full.year.max()}")

    # CT dropping info
    if ct_drop_from is not None:
        ct_in_ext = ext_full[(ext_full[fips_col].between(9001,9015)) & (ext_full.year >= ct_drop_from)]
        print(f"  CT rows with no employment data (year>={ct_drop_from}): {len(ct_in_ext[ct_in_ext[emp_col_base].isna()])}")

    return ext_full


# =====================================================================
# 1. CBP BCP extension (1990-2016 → 1990-2023)
# =====================================================================
print("\n" + "="*60)
print("Extending CBP BCP sample to 2023...")

cbp_bcp_ext = extend_bcp_sample(
    base_dta=f"{DRBS_CBP}/bcp_sample.dta",
    cbp_or_qcew='cbp',
    new_years=list(range(2017, 2024)),
    panel_df=cbp_ext_17_23,
    fips_col='county',
    emp_col_base='emp75',
    ct_drop_from=2022  # CT planning regions in CBP from 2022
)

# CT rule: drop CT-involved pairs from event windows crossing 2022+
# (This is handled later in event detection by restricting max horizon)
# For now, mark CT pairs
ct_pairs_bcp = cbp_bcp_ext[cbp_bcp_ext['county'].between(9001, 9015)]['pair_id_num'].unique()
print(f"\nCT-involved pairs in CBP BCP sample: {len(ct_pairs_bcp)}")

# Save
cbp_bcp_path = f"{WS}/workspace/data/cbp_bcp_extended_1990_2023.csv"
cbp_bcp_ext.to_csv(cbp_bcp_path, index=False)
print(f"Saved: cbp_bcp_extended_1990_2023.csv ({len(cbp_bcp_ext)} rows)")


# =====================================================================
# 2. CBP MSCZ extension (1990-2016 → 1990-2023)
# =====================================================================
print("\n" + "="*60)
print("Extending CBP MSCZ sample to 2023...")

# MSCZ uses pair_id_czstate as unit
mscz_base = pd.read_stata(f"{DRBS_CBP}/mscz_sample.dta")
print(f"MSCZ base: {mscz_base.shape}, cols: {list(mscz_base.columns)[:15]}")

# MSCZ is czone×state level - need to aggregate CBP county data to czone×state
# Use CZ crosswalk
cz_xw = pd.read_stata('/tmp/czxw/cw_cty_czone.dta')
cz_xw['cty_fips'] = cz_xw['cty_fips'].astype(int)
cz_xw['czone'] = cz_xw['czone'].astype(float).astype(int)

# Check county→state mapping (extract state from county FIPS = first 2 digits)
mscz_base['county_fips'] = mscz_base['county'] = mscz_base['county'] if 'county' in mscz_base.columns else np.nan

# MSCZ base sample columns
print("MSCZ columns:", list(mscz_base.columns))

# The MSCZ sample is at czonestate level - for extension we need to aggregate
# For simplicity: load the stacked sample from JNR deposit which shows the county→czone structure
# Actually, the MSCZ BCP sample just has aggregated czone×state employment

# Build MSCZ extension
mscz_rows_ext = []

mscz_base['year'] = mscz_base['year'].astype(float).astype(int)
mscz_last = mscz_base[mscz_base.year == mscz_base.year.max()]

# Get county→czone mapping
# Need to aggregate county CBP employment to czone×state
# Then match to existing MSCZ pair structure

# Get county→state from existing CBP BCP sample
county_state_map = cbp_bcp_ext[['county','statefips']].drop_duplicates()
county_state_map = county_state_map.set_index('county')['statefips'].to_dict()

# Merge county→czone
cbp_ext_czone = cbp_ext_17_23.merge(
    cz_xw[['cty_fips','czone']].rename(columns={'cty_fips':'county_fips'}),
    on='county_fips', how='left'
)
cbp_ext_czone['statefips'] = cbp_ext_czone['county_fips'].map(county_state_map)

# Check how many counties got czone mapping
print(f"CBP ext counties with czone: {cbp_ext_czone.czone.notna().sum()}/{len(cbp_ext_czone)}")

# Aggregate to czone×state×year
def agg_to_czstate(df, yr):
    df_yr = df[df.year == yr]
    if len(df_yr) == 0:
        return pd.DataFrame()
    # Only non-CT planning regions
    df_yr = df_yr[~df_yr.county_fips.between(9110, 9190)]  # Exclude CT planning regions
    agg = df_yr.groupby(['czone','statefips']).agg(
        emp75=('emp75', 'sum')
    ).reset_index()
    agg['year'] = yr
    return agg

# Build czone×state employment for 2017-2023
czstate_emp = pd.concat([agg_to_czstate(cbp_ext_czone, yr) for yr in range(2017,2024)], ignore_index=True)
czstate_emp['czone'] = czstate_emp['czone'].astype(float)
czstate_emp['statefips'] = czstate_emp['statefips'].astype(float)
print(f"\nCZstate CBP 2017-2023: {len(czstate_emp)} rows")

# Match to MSCZ pair structure
mscz_pairs = mscz_last[['pair_id','czone','statefips','pair_id_czstate','czstate']].drop_duplicates()
print(f"MSCZ pair structure: {len(mscz_pairs)} unique czstate entries")

for yr in range(2017, 2024):
    yr_emp = czstate_emp[czstate_emp.year == yr]
    for _, prow in mscz_pairs.iterrows():
        czid = float(prow['czone'])
        stfips = float(prow['statefips'])

        match = yr_emp[(yr_emp.czone == czid) & (yr_emp.statefips == stfips)]
        if len(match) > 0:
            emp = float(match['emp75'].values[0])
        else:
            emp = np.nan

        # Population: aggregate county pops for this czone×state
        # Get counties in this czone×state
        czstate_counties = cz_xw[cz_xw.czone == czid]['cty_fips'].unique()
        state_counties = [c for c in czstate_counties if county_state_map.get(int(c)) == stfips]

        if yr <= 2022:
            pop_total = sum(pop_df[(pop_df.county_fips == int(c)) & (pop_df.year == yr)]['pop'].values[0]
                           for c in state_counties
                           if len(pop_df[(pop_df.county_fips == int(c)) & (pop_df.year == yr)]) > 0)
        else:
            pop_total = sum(pop_2022.get(int(c), 0) for c in state_counties)

        row = dict(prow)
        row['year'] = yr
        row['emp75'] = emp
        row['pop'] = pop_total if pop_total > 0 else np.nan
        row['mw'] = np.nan
        row['fed_mw'] = 7.25
        mscz_rows_ext.append(row)

mscz_ext_new = pd.DataFrame(mscz_rows_ext)
print(f"MSCZ extension rows: {len(mscz_ext_new)}")

# Combine with base
# Align columns
for c in mscz_base.columns:
    if c not in mscz_ext_new.columns:
        mscz_ext_new[c] = np.nan

mscz_ext_new['lemp75'] = np.log(mscz_ext_new['emp75'].replace(0, np.nan))
mscz_ext_new['lpop'] = np.log(mscz_ext_new['pop'].replace(0, np.nan))
mscz_ext_new['lmw'] = np.nan

mscz_full = pd.concat([mscz_base, mscz_ext_new], ignore_index=True)
mscz_full = mscz_full.sort_values(['pair_id_czstate','year']).reset_index(drop=True)
print(f"MSCZ extended: {len(mscz_full)} rows, years {mscz_full.year.min()}-{mscz_full.year.max()}")

mscz_bcp_path = f"{WS}/workspace/data/cbp_mscz_extended_1990_2023.csv"
mscz_full.to_csv(mscz_bcp_path, index=False)
print(f"Saved: cbp_mscz_extended_1990_2023.csv")


# =====================================================================
# 3. QCEW BCP extension (1990-2019 → 1990-2025)
# =====================================================================
print("\n" + "="*60)
print("Extending QCEW BCP sample to 2025...")

qcew_bcp = pd.read_stata(f"{DRBS_QCEW}/bcp_sample.dta")
qcew_bcp['countyfips'] = qcew_bcp['countyfips'].astype(float).astype(int)
qcew_bcp['year'] = qcew_bcp['year'].astype(float).astype(int)
print(f"QCEW BCP base: {qcew_bcp.shape}")
print(f"Columns: {list(qcew_bcp.columns)[:15]}")

# Map QCEW area_fips to county FIPS
# In QCEW, area_fips is 5-digit (state2 + county3), same as county FIPS
# QCEW has: countyfips column = county FIPS

# CT rule for QCEW: 2024+ uses planning regions
# CT counties in QCEW BCP sample
ct_counties_qcew = qcew_bcp[qcew_bcp.countyfips.between(9001,9015)]['countyfips'].unique()
print(f"CT counties in QCEW BCP: {sorted(ct_counties_qcew)}")
ct_pairs_qcew = qcew_bcp[qcew_bcp.countyfips.between(9001,9015)]['pair_id_num'].unique()
print(f"CT-involved pairs in QCEW BCP: {len(ct_pairs_qcew)}")

# Extend QCEW BCP
qcew_bcp_ext_rows = []
last_yr_qcew = qcew_bcp[qcew_bcp.year == qcew_bcp.year.max()]
county_meta_qcew = last_yr_qcew.set_index('countyfips').to_dict('index')

for yr in range(2020, 2026):
    yr_emp = qcew_ext_20_25[qcew_ext_20_25['year'] == yr].copy()
    yr_emp['area_fips'] = yr_emp['area_fips'].astype('Int64').astype(int)
    yr_emp_map = yr_emp.set_index('area_fips')['annual_avg_emplvl'].to_dict()
    yr_disc_map = yr_emp.set_index('area_fips')['disclosure_code'].to_dict()

    # For 2024+: CT planning regions appear instead of CT counties
    # We exclude CT planning regions from pair samples per instruction

    for county in qcew_bcp['countyfips'].unique():
        # CT 2024+: CT counties no longer exist in QCEW data
        if yr >= 2024 and county in ct_counties_qcew:
            emp_val = np.nan
            disc = 'CT_geography_break'
        else:
            emp_val = yr_emp_map.get(county, np.nan)
            disc = str(yr_disc_map.get(county, ''))

        # Population
        if yr <= 2022:
            pop_vals = pop_df[(pop_df.county_fips == county) & (pop_df.year == yr)]['pop'].values
            pop_val = float(pop_vals[0]) if len(pop_vals) > 0 else pop_2022.get(county, np.nan)
        else:
            pop_val = pop_2022.get(county, np.nan)

        meta = county_meta_qcew.get(county, {})
        row = dict(meta)
        row['year'] = yr
        row['countyfips'] = county
        row['annual_avg_emplvl75'] = emp_val
        row['pop'] = pop_val
        row['mw'] = np.nan
        row['fed_mw'] = 7.25
        row['disclosure_code75'] = disc
        row['noise_flag'] = disc  # for reference
        qcew_bcp_ext_rows.append(row)

qcew_bcp_ext = pd.DataFrame(qcew_bcp_ext_rows)
print(f"QCEW BCP extension: {len(qcew_bcp_ext)} rows")

# Add log variables
qcew_bcp_ext['lemp75'] = np.log(qcew_bcp_ext['annual_avg_emplvl75'].replace(0, np.nan))
qcew_bcp_ext['lpop'] = np.log(qcew_bcp_ext['pop'].replace(0, np.nan))

# Align columns
for c in qcew_bcp.columns:
    if c not in qcew_bcp_ext.columns:
        qcew_bcp_ext[c] = np.nan

qcew_bcp_full = pd.concat([qcew_bcp, qcew_bcp_ext], ignore_index=True)
qcew_bcp_full = qcew_bcp_full.sort_values(['countyfips','year']).reset_index(drop=True)
print(f"QCEW BCP full: {len(qcew_bcp_full)} rows, years {qcew_bcp_full.year.min()}-{qcew_bcp_full.year.max()}")

qcew_bcp_full.to_csv(f"{WS}/workspace/data/qcew_bcp_extended_1990_2025.csv", index=False)
print(f"Saved: qcew_bcp_extended_1990_2025.csv")


# =====================================================================
# 4. QCEW MSCZ extension (1990-2019 → 1990-2025)
# =====================================================================
print("\n" + "="*60)
print("Extending QCEW MSCZ sample to 2025...")

qcew_mscz = pd.read_stata(f"{DRBS_QCEW}/mscz_sample.dta")
qcew_mscz['year'] = qcew_mscz['year'].astype(float).astype(int)
print(f"QCEW MSCZ base: {qcew_mscz.shape}")

# MSCZ is czone×state - need to aggregate QCEW county to czone×state
# Load QCEW county data for 2020-2025
qcew_20_25 = qcew_ext_20_25.copy()
qcew_20_25['area_fips'] = qcew_20_25['area_fips'].astype('Int64').astype(int)

# Map county→czone
qcew_czone = qcew_20_25.merge(
    cz_xw[['cty_fips','czone']].rename(columns={'cty_fips':'area_fips'}),
    on='area_fips', how='left'
)
# Map county→state (first 2 digits of FIPS)
qcew_czone['statefips'] = qcew_czone['area_fips'].apply(lambda x: x // 1000 if pd.notna(x) else np.nan)

# Aggregate to czone×state×year
def agg_qcew_czstate(df, yr):
    df_yr = df[(df.year == yr)]
    # Exclude CT planning regions (09110-09190)
    df_yr = df_yr[~df_yr['area_fips'].between(9110, 9190)]
    agg = df_yr.dropna(subset=['czone','statefips']).groupby(['czone','statefips']).agg(
        annual_avg_emplvl75=('annual_avg_emplvl', 'sum')
    ).reset_index()
    agg['year'] = yr
    return agg

qcew_czstate = pd.concat([agg_qcew_czstate(qcew_czone, yr) for yr in range(2020, 2026)], ignore_index=True)
qcew_czstate['czone'] = qcew_czstate['czone'].astype(float)
qcew_czstate['statefips'] = qcew_czstate['statefips'].astype(float)

# Match to MSCZ pair structure
mscz_pairs_qcew = qcew_mscz[qcew_mscz.year == qcew_mscz.year.max()][
    ['pair_id','czone','statefips','pair_id_czstate']].drop_duplicates()

qcew_mscz_ext_rows = []
for yr in range(2020, 2026):
    yr_emp = qcew_czstate[qcew_czstate.year == yr]
    for _, prow in mscz_pairs_qcew.iterrows():
        czid = float(prow['czone'])
        stfips = float(prow['statefips'])

        match = yr_emp[(yr_emp.czone == czid) & (yr_emp.statefips == stfips)]
        emp = float(match['annual_avg_emplvl75'].values[0]) if len(match) > 0 else np.nan

        # Population
        czstate_counties = cz_xw[cz_xw.czone == czid]['cty_fips'].unique()
        state_counties = [c for c in czstate_counties if c//1000 == stfips]

        if yr <= 2022:
            pop_total = sum(pop_df[(pop_df.county_fips == int(c)) & (pop_df.year == yr)]['pop'].values[0]
                           for c in state_counties
                           if len(pop_df[(pop_df.county_fips == int(c)) & (pop_df.year == yr)]) > 0)
        else:
            pop_total = sum(pop_2022.get(int(c), 0) for c in state_counties)

        row = dict(prow)
        row['year'] = yr
        row['annual_avg_emplvl75'] = emp
        row['pop'] = pop_total if pop_total > 0 else np.nan
        row['mw'] = np.nan
        row['fed_mw'] = 7.25
        qcew_mscz_ext_rows.append(row)

qcew_mscz_ext = pd.DataFrame(qcew_mscz_ext_rows)

for c in qcew_mscz.columns:
    if c not in qcew_mscz_ext.columns:
        qcew_mscz_ext[c] = np.nan

qcew_mscz_ext['lemp75'] = np.log(qcew_mscz_ext['annual_avg_emplvl75'].replace(0, np.nan))
qcew_mscz_ext['lpop'] = np.log(qcew_mscz_ext['pop'].replace(0, np.nan))

qcew_mscz_full = pd.concat([qcew_mscz, qcew_mscz_ext], ignore_index=True)
qcew_mscz_full = qcew_mscz_full.sort_values(['pair_id_czstate','year']).reset_index(drop=True)
print(f"QCEW MSCZ full: {len(qcew_mscz_full)} rows, years {qcew_mscz_full.year.min()}-{qcew_mscz_full.year.max()}")

qcew_mscz_full.to_csv(f"{WS}/workspace/data/qcew_mscz_extended_1990_2025.csv", index=False)
print(f"Saved: qcew_mscz_extended_1990_2025.csv")


# =====================================================================
# CT dropping summary
# =====================================================================
print("\n=== CT DROPPING SUMMARY ===")
print(f"CBP: CT old counties (09001-09015) present in 2017-2021 but no data in 2022-2023")
print(f"  CT-involved pairs in CBP BCP: {len(ct_pairs_bcp)}")
cbp_ct_rows = cbp_bcp_ext[(cbp_bcp_ext['county'].between(9001,9015)) & (cbp_bcp_ext['year'] >= 2022)]
print(f"  CBP BCP rows with CT county in 2022-2023: {len(cbp_ct_rows)} (all have emp75=NaN)")
print(f"\nQCEW: CT old counties present through 2023, planning regions from 2024")
print(f"  CT-involved pairs in QCEW BCP: {len(ct_pairs_qcew)}")
qcew_ct_2024 = qcew_bcp_full[(qcew_bcp_full['countyfips'].between(9001,9015)) & (qcew_bcp_full['year'] >= 2024)]
print(f"  QCEW BCP rows with CT county in 2024-2025: {len(qcew_ct_2024)} (emp=NaN per geography break)")

print("\nStep 4 COMPLETE")
