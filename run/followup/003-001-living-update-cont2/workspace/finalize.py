#!/usr/bin/env python3 -I
"""
Finalize all deliverables for session 003:
1. Update grid_results_32row.csv with max_horizon info
2. Verify row count == 32
3. Create summary of common-pairs results
4. Create weight decomposition assertion (from session 002)
"""
import pandas as pd
import numpy as np
import os, json

RES  = "/workspace/eval/followup/003-001-living-update-cont2/results"
PREV = "/workspace/eval/followup/002-001-living-update-cont1/results"

# -----------------------------------------------------------------
# 1. Load original 32-row grid and h=68 results
# -----------------------------------------------------------------
grid = pd.read_csv(os.path.join(RES, "grid_results_32row.csv"))
h68  = pd.read_csv(os.path.join(RES, "grid_h68_coefs.csv"))
common_grid = pd.read_csv(os.path.join(RES, "common_pairs_grid.csv"))

print(f"Grid rows: {len(grid)} (expect 32)")
assert len(grid) == 32, f"Row count assertion FAILED: {len(grid)} rows"
print("PASS: grid_results_32row.csv row count == 32")

# -----------------------------------------------------------------
# 2. Add max_horizon_computed to grid (from h=68 results)
# -----------------------------------------------------------------
# h=68 cell names use format: src_des_wt_vary_covxx
# grid cell names use:        src_des_wt_win_covxx
# We add h_max_computed per cell based on h=68 results

h68_computed = h68[h68['blocker'].isna() | (h68['blocker'] == '')]

# For each grid cell, determine max horizon with computed result
def get_max_h(cell_key):
    # Map to h=68 cell key (always varies window)
    # cell_key looks like: cbp_bcp_unwtd_full_allYrs
    parts = cell_key.split('_')
    # Reconstruct as vary-window version
    src = parts[0]; des = parts[1]; wt = parts[2]; win = parts[3]; cov = parts[4]
    h68_key = f"{src}_{des}_{wt}_vary_{cov}"
    h68_sub = h68_computed[h68_computed['cell'] == h68_key]
    if len(h68_sub) == 0:
        return 5
    max_h = max(list(h68_sub['h']) + [5])
    return max_h

grid['max_horizon_computed'] = grid.apply(lambda r: get_max_h(r['cell_id']) if 'cell_id' in r.index else 5, axis=1)

# If cell_id column not present, try 'cell'
if 'cell_id' not in grid.columns and 'cell' in grid.columns:
    grid['max_horizon_computed'] = grid['cell'].apply(get_max_h)

print(f"max_horizon_computed distribution: {grid['max_horizon_computed'].value_counts().to_dict()}")

# Save updated grid
grid.to_csv(os.path.join(RES, "grid_results_32row.csv"), index=False)
print(f"Updated grid_results_32row.csv with max_horizon_computed column")

# -----------------------------------------------------------------
# 3. Verify weight decompositions (from session 002)
# -----------------------------------------------------------------
wt = pd.read_csv(os.path.join(RES, "weight_decompositions.csv"))
bad = wt.groupby(['cell_id','h'])['pop_weight'].sum().reset_index()
bad = bad[abs(bad['pop_weight'] - 1.0) > 1e-9]
if len(bad) == 0:
    print("PASS: all weight sums == 1.0")
else:
    print(f"FAIL: {len(bad)} weight sums != 1.0")

# -----------------------------------------------------------------
# 4. Print key numbers for report
# -----------------------------------------------------------------
print("\n=== Key h=6..8 Results (unwtd, vary, allYrs) ===")
for src_des in ['cbp_bcp', 'cbp_mscz', 'qcew_bcp', 'qcew_mscz']:
    cell_key = f"{src_des}_unwtd_vary_allYrs"
    sub = h68[h68['cell'] == cell_key].sort_values('h')
    print(f"\n{cell_key}:")
    print(sub[['h','beta','se','n','n_events','blocker']].to_string(index=False))

print("\n=== Common-Pairs Grid Summary (headline cells, unwtd, full, allYrs) ===")
for key in ['cbp_bcp_unwtd_full_allYrs', 'cbp_mscz_unwtd_full_allYrs',
            'qcew_bcp_unwtd_full_allYrs', 'qcew_mscz_unwtd_full_allYrs']:
    sub = common_grid[common_grid['cell'] == key]
    if len(sub) > 0:
        print(f"  {key}: h0={sub['h0_beta'].values[0]:.3f} h5={sub['h5_beta'].values[0]:.3f} avg={sub['avg_b'].values[0]:.3f}")

print("\nDone.")
