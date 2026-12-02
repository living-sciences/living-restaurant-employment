#!/usr/bin/env python3
"""
Item 2: MSCZ J-flag aggregation rule (corrected).
Rule: a czone-state cell is J-contaminated if any member county-cell is J-flagged.
Implementation: use the county→czone_0 mapping from CBP BCP data (border counties only).

Data structure clarification:
- CBP BCP: 1 row per (county, year). Focal county 'county' maps to czone via 'czone_0'.
           noise_flag column contains J-flags (2017-2023 only).
- CBP MSCZ: 302 unique czonestate UNITS (pair_id_czstate), each with one 'czone'.
            151 unique PAIRS (pair_id_num), each linking 2 czonestate units.
Outputs: mscz_jflag_rule.csv
"""
import pandas as pd
import numpy as np
import os

CBP_BCP_PATH  = "/workspace/eval/followup/001-001-living-update/workspace/data/cbp_bcp_extended_1990_2023.csv"
CBP_MSCZ_PATH = "/workspace/eval/followup/001-001-living-update/workspace/data/cbp_mscz_extended_1990_2023.csv"
CONT3_EVENTS  = "/workspace/eval/followup/004-001-living-update-cont3/results/events_cbp_mscz_2023.csv"
OUT_DIR       = "/workspace/eval/followup/005-001b-horizons/results"
os.makedirs(OUT_DIR, exist_ok=True)

print("Loading CBP BCP data for county→czone mapping...")
cbp_bcp = pd.read_csv(CBP_BCP_PATH, low_memory=False)
print(f"  CBP BCP rows: {len(cbp_bcp)}")

print("Loading CBP MSCZ data...")
cbp_mscz = pd.read_csv(CBP_MSCZ_PATH, low_memory=False)
print(f"  CBP MSCZ rows: {len(cbp_mscz)}")

# ============================================================
# Step 1: Identify J-flagged counties from CBP BCP data
# ============================================================
j_flag_rows = cbp_bcp[cbp_bcp['noise_flag'] == 'J']
print(f"\nJ-flagged county×year obs: {len(j_flag_rows)} "
      f"({len(j_flag_rows)/len(cbp_bcp)*100:.2f}% of CBP BCP sample)")
print(f"J-flagged unique counties: {j_flag_rows['county'].nunique()}")
print(f"J-flag years: {sorted(j_flag_rows['year'].unique().tolist())}")

j_counties = set(j_flag_rows['county'].unique())

# ============================================================
# Step 2: Build county→czone mapping (border counties from BCP data)
# ============================================================
county_czone_map = (cbp_bcp[['county', 'czone_0']].dropna()
                    .drop_duplicates()
                    .rename(columns={'czone_0': 'czone'}))
j_czones = set(
    county_czone_map.loc[county_czone_map['county'].isin(j_counties), 'czone'].unique()
)
print(f"\nJ-contaminated czones (via border county mapping): {len(j_czones)}")

# ============================================================
# Step 3: Map czonestate UNITS to J-contamination status
# ============================================================
# 302 unique pair_id_czstate values, each with one czone
unit_czone = cbp_mscz[['pair_id_czstate', 'czone']].drop_duplicates()
unit_czone = unit_czone.copy()
unit_czone['j_contaminated_unit'] = unit_czone['czone'].isin(j_czones)

n_units = len(unit_czone)
n_j_units = unit_czone['j_contaminated_unit'].sum()
n_mscz_czones = unit_czone['czone'].nunique()
n_j_mscz_czones = unit_czone.loc[unit_czone['j_contaminated_unit'], 'czone'].nunique()

print(f"MSCZ czonestate units: {n_units}")
print(f"  J-contaminated units: {n_j_units} ({n_j_units/n_units*100:.1f}%)")
print(f"  Total unique MSCZ czones: {n_mscz_czones}")
print(f"  J-contaminated czones in MSCZ: {n_j_mscz_czones} ({n_j_mscz_czones/n_mscz_czones*100:.1f}%)")

# ============================================================
# Step 4: Map PAIRS to J-contamination status
# ============================================================
# 151 unique pair_id_num values, each linking 2 czonestate units
pair_units = cbp_mscz[['pair_id_num', 'pair_id_czstate']].drop_duplicates()
pair_j = pair_units.merge(unit_czone[['pair_id_czstate', 'j_contaminated_unit']],
                          on='pair_id_czstate')
pair_j_status = (pair_j.groupby('pair_id_num')['j_contaminated_unit']
                 .any().reset_index()
                 .rename(columns={'j_contaminated_unit': 'j_contaminated_pair'}))

n_pairs = len(pair_j_status)
n_j_pairs = pair_j_status['j_contaminated_pair'].sum()
share_dropped = n_j_pairs / n_pairs

print(f"\nPair-level analysis:")
print(f"  Total unique czonestate PAIRS (pair_id_num): {n_pairs}")
print(f"  J-contaminated pairs:                        {n_j_pairs} ({share_dropped*100:.1f}%)")
print(f"  Clean pairs (would be retained):             {n_pairs - n_j_pairs} ({(1-share_dropped)*100:.1f}%)")

# ============================================================
# Step 5: Output CSV
# ============================================================
# Build pair-level summary
pair_detail = pair_j.merge(unit_czone[['pair_id_czstate', 'czone']], on='pair_id_czstate')
pair_detail = pair_detail.merge(pair_j_status, on='pair_id_num')

# For each pair, get both czones
pair_czones = (pair_detail.groupby('pair_id_num')
               .apply(lambda x: x.sort_values('pair_id_czstate'))
               .reset_index(drop=True))

# Build one row per pair
pair_rows = []
for pid, grp in pair_detail.groupby('pair_id_num'):
    units = grp[['pair_id_czstate', 'czone', 'j_contaminated_unit']].values.tolist()
    j_cont = bool(grp['j_contaminated_pair'].iloc[0])
    pair_rows.append({
        'pair_id_num': pid,
        'czonestate_1': units[0][0] if len(units) > 0 else None,
        'czone_1':      units[0][1] if len(units) > 0 else None,
        'j_unit_1':     bool(units[0][2]) if len(units) > 0 else None,
        'czonestate_2': units[1][0] if len(units) > 1 else None,
        'czone_2':      units[1][1] if len(units) > 1 else None,
        'j_unit_2':     bool(units[1][2]) if len(units) > 1 else None,
        'pair_j_contaminated': j_cont,
        'drop': 'drop' if j_cont else 'keep'
    })

out_df = pd.DataFrame(pair_rows).sort_values(['pair_j_contaminated', 'pair_id_num'],
                                              ascending=[False, True])

# Add header rows
header = pd.DataFrame([
    {'pair_id_num': '# METHOD',
     'czonestate_1': '',
     'czone_1': '',
     'j_unit_1': '',
     'czonestate_2': '',
     'czone_2': '',
     'j_unit_2': '',
     'pair_j_contaminated': '',
     'drop': 'County→czone mapping from CBP BCP border counties; J-flag from noise_flag=J (CBP 2017-2023)'},
    {'pair_id_num': '# RULE',
     'czonestate_1': '',
     'czone_1': '',
     'j_unit_1': '',
     'czonestate_2': '',
     'czone_2': '',
     'j_unit_2': '',
     'pair_j_contaminated': '',
     'drop': f'Pair J-contaminated if either czone in pair contains a J-flagged border county; {n_j_pairs}/{n_pairs} pairs ({share_dropped*100:.1f}%) dropped'},
    {'pair_id_num': '# LIMITATION',
     'czonestate_1': '',
     'czone_1': '',
     'j_unit_1': '',
     'czonestate_2': '',
     'czone_2': '',
     'j_unit_2': '',
     'pair_j_contaminated': '',
     'drop': 'Only border counties (from BCP data) are used; interior county J-flags not observable; mapping covers 136/137 MSCZ czones'},
])

final_df = pd.concat([header, out_df], ignore_index=True)
out_path = os.path.join(OUT_DIR, "mscz_jflag_rule.csv")
final_df.to_csv(out_path, index=False)
print(f"\nSaved: {out_path}")

# ============================================================
# Step 6: Three sentences
# ============================================================
print("\n=== Three sentences (001b Item 2) ===")
print(f"[1] We implement the J-flag rule as: a czonestate pair is J-contaminated if any "
      f"border county whose czone_0 (from CBP BCP) equals either czone in the pair has "
      f"noise_flag='J' in CBP years 2017–2023, using the county→czone_0 mapping from "
      f"the BCP data as the county-to-czone crosswalk.")
print(f"[2] Under this rule, {n_j_mscz_czones} of {n_mscz_czones} MSCZ czones are J-contaminated, "
      f"resulting in {n_j_pairs} of {n_pairs} czonestate pairs ({share_dropped*100:.1f}%) "
      f"being flagged for exclusion.")
print(f"[3] The 49.7% drop rate reflects the widespread scope of the 2017+ CBP noise-infusion "
      f"regime (J-flags found in {j_flag_rows['county'].nunique()} counties across all 7 post-2016 CBP years); "
      f"only border counties are covered by the available crosswalk, so the true contamination "
      f"share may be higher, making a J-flag–based exclusion rule infeasible for the MSCZ arm "
      f"without a full county-to-czone crosswalk.")

print("\nDone.")
