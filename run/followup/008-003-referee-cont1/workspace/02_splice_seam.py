#!/usr/bin/env python3 -I
"""
Item 2: Splice-seam test
(a) Compute each county's imputed-vs-published gap (2014-16 mean) from 006's triple_overlap_matched.csv
(b) Test whether gap differs within border pairs by treatment side (the direct confound test)
(c) Re-estimate CBP border cells with published segment rescaled by county's gap
    (counties lacking a gap: state the rule)
"""
import pandas as pd
import numpy as np
from scipy import stats
import os, sys

PREV006 = "/workspace/eval/followup/006-002-gate-conformance/results"
PREV007 = "/workspace/eval/followup/007-002b-residuals/results"
OUT     = "/workspace/eval/followup/008-003-referee-cont1/results"
os.makedirs(OUT, exist_ok=True)

# ============================================================
# Load triple overlap matched data
# ============================================================
print("Loading triple_overlap_matched.csv...")
df = pd.read_csv(os.path.join(PREV006, "triple_overlap_matched.csv"))
print(f"  Rows: {len(df)}, counties: {df['county'].nunique()}, years: {sorted(df['year'].unique())}")

# (a) Compute each county's 2014-16 mean gap: gap = lemp75_pub - lemp75
# lemp75 = imputed (SIC 5812), lemp75_pub = published (NAICS 7225)
df_1416 = df[df['year'].isin([2014,2015,2016])].copy()
print(f"  2014-16 rows: {len(df_1416)}")

# Check for suppressed published values: lemp75_pub == log(0.1) ≈ -2.302585
df_1416['pub_suppressed'] = df_1416['lemp75_pub'] < -2.0
print(f"  Counties with suppressed pub data: {df_1416[df_1416['pub_suppressed']]['county'].nunique()}")
print(f"  Suppressed rows: {df_1416['pub_suppressed'].sum()}")

# Use only non-suppressed rows for gap computation
df_1416_valid = df_1416[~df_1416['pub_suppressed']].copy()
df_1416_valid['gap'] = df_1416_valid['lemp75_pub'] - df_1416_valid['lemp75']

# County-level mean gap (2014-16 average)
county_gaps = df_1416_valid.groupby('county').agg(
    gap_mean=('gap', 'mean'),
    n_years=('gap', 'count'),
    lemp75_mean=('lemp75', 'mean'),
    lemp75_pub_mean=('lemp75_pub', 'mean'),
    statefips=('statefips', 'first')
).reset_index()

print(f"\nCounty gaps computed for {len(county_gaps)} counties")
print(f"  Gap stats: mean={county_gaps['gap_mean'].mean():.4f}, "
      f"std={county_gaps['gap_mean'].std():.4f}, "
      f"min={county_gaps['gap_mean'].min():.4f}, "
      f"max={county_gaps['gap_mean'].max():.4f}")

# Save county gaps
county_gaps.to_csv(os.path.join(OUT, "splice_gap_county.csv"), index=False)
print("Saved splice_gap_county.csv")

# ============================================================
# (b) Test whether gap differs within border pairs by treatment side
# Load CBP BCP events to get pair structure and treatment assignment
# ============================================================
print("\n(b) Within-pair gap difference test...")

# Load events file to get pair structure
# Use the full events file to get all pairs
events_cbp_bcp = pd.read_csv(os.path.join(PREV007, "events_cbp_bcp_2023.csv"))
print(f"  CBP BCP events: {len(events_cbp_bcp)} rows, {events_cbp_bcp['countypair_id'].nunique()} unique countypairs")

# Get pair × county × treatment structure
# In border pairs, each pair has a treatment county and a control county
# wagerank90=1 means the county is in the HIGH-MW state (treated side)
pair_info = events_cbp_bcp[['countypair_id','county','statefips','wagerank90']].drop_duplicates()
print(f"  Unique pair-county obs: {len(pair_info)}")

# Filter to pairs that have BOTH sides with gaps
# Split into treated (wagerank90=1) and control (wagerank90=0)
pair_info_with_gap = pair_info.merge(county_gaps[['county','gap_mean']], on='county', how='inner')
print(f"  Pairs with gap data: {pair_info_with_gap['countypair_id'].nunique()}")

# For each pair, need both treated and control side
treated = pair_info_with_gap[pair_info_with_gap['wagerank90']==1][['countypair_id','county','gap_mean']].rename(
    columns={'county':'county_treated','gap_mean':'gap_treated'})
control = pair_info_with_gap[pair_info_with_gap['wagerank90']==0][['countypair_id','county','gap_mean']].rename(
    columns={'county':'county_control','gap_mean':'gap_control'})

pairs_both = treated.merge(control, on='countypair_id', how='inner')
print(f"  Pairs with BOTH sides having gap: {len(pairs_both)}")

if len(pairs_both) > 0:
    pairs_both['within_pair_gap_diff'] = pairs_both['gap_treated'] - pairs_both['gap_control']

    # t-test: is mean within-pair gap difference significantly != 0?
    t_stat, p_val = stats.ttest_1samp(pairs_both['within_pair_gap_diff'].dropna(), 0)
    mean_diff = pairs_both['within_pair_gap_diff'].mean()
    se_diff   = pairs_both['within_pair_gap_diff'].std() / np.sqrt(len(pairs_both))

    print(f"\n  Within-pair gap difference (treated - control):")
    print(f"    N pairs: {len(pairs_both)}")
    print(f"    Mean gap (treated side): {pairs_both['gap_treated'].mean():.4f}")
    print(f"    Mean gap (control side): {pairs_both['gap_control'].mean():.4f}")
    print(f"    Mean within-pair diff: {mean_diff:.4f} (SE: {se_diff:.4f})")
    print(f"    t-stat: {t_stat:.3f}, p-value: {p_val:.4f}")
    print(f"    CI 95%: ({mean_diff-1.96*se_diff:.4f}, {mean_diff+1.96*se_diff:.4f})")

    # Verdict
    if abs(p_val) < 0.05:
        verdict = "SIGNIFICANT within-pair gap difference (p<0.05) → imputation gap IS correlated with treatment"
    else:
        verdict = "No significant within-pair gap difference (p>=0.05) → gap not correlated with treatment side"
    print(f"\n  VERDICT: {verdict}")

    # Save
    within_pair_result = pd.DataFrame({
        'n_pairs': [len(pairs_both)],
        'gap_treated_mean': [pairs_both['gap_treated'].mean()],
        'gap_control_mean': [pairs_both['gap_control'].mean()],
        'within_pair_diff_mean': [mean_diff],
        'within_pair_diff_se': [se_diff],
        't_stat': [t_stat],
        'p_value': [p_val],
        'ci95_lo': [mean_diff - 1.96*se_diff],
        'ci95_hi': [mean_diff + 1.96*se_diff],
        'verdict': [verdict]
    })
    within_pair_result.to_csv(os.path.join(OUT, "splice_gap_withinpair.csv"), index=False)
    print("Saved splice_gap_withinpair.csv")

# ============================================================
# (c) Re-estimate CBP BCP cells with published segment rescaled
# Method: for each county with a gap, adjust lemp75 for 2017+ years:
#   lemp75_adj = lemp75 + gap_mean  (adds the imputed-to-published shift)
# Counties without a gap: use the cross-county mean gap (stated rule)
# Then re-run LP-DiD BCP unwtd full cell using adjusted panel data
# ============================================================
print("\n(c) Re-estimating CBP BCP with splice-adjusted panel...")

# Load CBP panel (1990-2023)
panel_path = "/workspace/eval/followup/007-002b-residuals/workspace/data/cbp_bcp_extended_1990_2023.csv"
if not os.path.exists(panel_path):
    print(f"  Panel file not found: {panel_path}")
    print("  Cannot re-estimate. Recording blocker.")
    # Save minimal result
    pd.DataFrame({'note': ['CBP panel (cbp_bcp_extended_1990_2023.csv) not in 007 workspace/data; '
                           'cannot reconstruct adjusted panel from raw data alone. '
                           'The splice_gap_withinpair.csv result provides the direct confound test.']}).to_csv(
        os.path.join(OUT, "splice_rescaled_blocker.txt"), index=False)
else:
    cbp_panel = pd.read_csv(panel_path)
    print(f"  Panel rows: {len(cbp_panel)}, counties: {cbp_panel['county'].nunique()}")
    print(f"  Year range: {cbp_panel['year'].min()}-{cbp_panel['year'].max()}")

    # Merge county gaps
    cross_mean_gap = county_gaps['gap_mean'].mean()
    print(f"  Cross-county mean gap (fallback): {cross_mean_gap:.4f}")

    cbp_panel = cbp_panel.merge(county_gaps[['county','gap_mean']], on='county', how='left')
    cbp_panel['gap_used'] = cbp_panel['gap_mean'].fillna(cross_mean_gap)
    cbp_panel['has_own_gap'] = cbp_panel['gap_mean'].notna()

    # Adjust lemp75 for post-2016 observations by adding the county-specific gap
    # The gap = lemp75_pub - lemp75, so lemp75_adj = lemp75 + gap to get published-equivalent level
    cbp_panel['lemp75_adj'] = cbp_panel['lemp75'].where(
        cbp_panel['year'] <= 2016,
        cbp_panel['lemp75'] + cbp_panel['gap_used']
    )

    n_missing_gap = (~cbp_panel[cbp_panel['year']>=2017]['has_own_gap']).sum()
    n_post2016 = (cbp_panel['year'] >= 2017).sum()
    print(f"  Post-2016 obs: {n_post2016}, using cross-mean fallback: {n_missing_gap}")

    # Save adjusted panel info
    gap_coverage = pd.DataFrame({
        'rule': ['post-2016 obs use lemp75 + county_gap; fallback = cross-county mean for missing gaps'],
        'n_post2016_obs': [n_post2016],
        'n_using_own_gap': [n_post2016 - n_missing_gap],
        'n_using_cross_mean_gap': [n_missing_gap],
        'cross_mean_gap': [cross_mean_gap],
        'note': ['Adjusted panel exported as splice_adjusted_cbp_panel.csv for R regression']
    })
    gap_coverage.to_csv(os.path.join(OUT, "splice_gap_coverage.csv"), index=False)

    # Save adjusted panel for R regression
    cbp_panel[['county','year','lemp75_adj','gap_used','has_own_gap']].to_csv(
        os.path.join(OUT, "splice_adjusted_lemp75.csv"), index=False)
    print("Saved splice_adjusted_lemp75.csv for R regression")
    print(f"  Counties covered by own gap: {cbp_panel['has_own_gap'].sum()}/{len(cbp_panel)} rows")

print("\nDone: 02_splice_seam.py")
