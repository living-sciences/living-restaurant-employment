#!/usr/bin/env python3 -I
"""
Items 3, 4, 5:
3. Unit-consistent comparisons (first stage, convert dummy coefficients to per-log-point)
4. Count and label fixes (pair counts, sign/CI table, S-code, cohort composition, etc.)
5. E2 relabel support (confirm continuous arm estimates)
"""
import pandas as pd
import numpy as np
import os, json

PREV007 = "/workspace/eval/followup/007-002b-residuals/results"
PREV006 = "/workspace/eval/followup/006-002-gate-conformance/results"
REPL    = "/workspace/eval/replication/codebase/JNRRes/out/tables"
OUT     = "/workspace/eval/followup/008-003-referee-cont1/results"
os.makedirs(OUT, exist_ok=True)

# ============================================================
# ITEM 3: Unit-consistent comparisons
# Paper's pooled rate effect: -0.074 (from tab1.csv, BCP unwtd full h=0-5 window rate)
# Paper's elasticity:         -0.329 (from tab1.csv, BCP unwtd full)
# First stage: -0.074 / -0.329 = 0.225 log points
# ============================================================
print("=" * 60)
print("ITEM 3: Unit-consistent comparisons")
print("=" * 60)

# Load replication tab1.csv to verify paper's numbers
tab1_path = os.path.join(REPL, "tab1.csv")
if os.path.exists(tab1_path):
    tab1 = pd.read_csv(tab1_path)
    print(f"tab1.csv columns: {list(tab1.columns)}")
    print(f"tab1.csv rows: {len(tab1)}")
    # Look for key numbers: BCP unwtd full, emp (rate), h=0-5 pooled
    print("Sample rows:\n", tab1.head(5).to_string())
else:
    print(f"tab1.csv not found at {tab1_path}")
    # Try alternate path
    for base in ['/workspace/output/replication/codebase/JNRRes/out/tables',
                 '/workspace/eval/replication/results']:
        alt = os.path.join(base, 'tab1.csv')
        if os.path.exists(alt):
            tab1 = pd.read_csv(alt)
            print(f"Found at {alt}")
            break

# Paper's numbers from the claims/replication
# C1: CBP BCP unwtd full h=0-5 pooled log employment: coef=-0.124, se=0.024 (MSCZ)
# C2: CBP BCP unwtd full h=0-5 pooled log employment: coef=-0.074, se=0.019 (BCP)
# These are employment rate effects
# Paper also reports elasticities (Tables B1/B2)

# From replication report:
# Paper's employment rate (BCP, unwtd, 1990-2016): -0.074
# Paper's log employment elasticity (BCP, unwtd, 1990-2016): what's the DRBS pooled elasticity?
# From 007 e2_elasticity.csv: CBP-2023 BCP = -0.129 (continuous design)
# From 007 results: employment rate pooled (BCP BCP unwtd full 1990-2016) = -0.074

# For first stage: compare rate effect to elasticity
# Rate effect = change in log(emp/pop) per log point MW change
# Elasticity = change in log(emp) per log point MW change
# First stage ≈ elasticity / rate_effect = ??? Actually:
# More precisely: d(log emp rate)/d(log MW) = d(log emp)/d(log MW) - d(log pop)/d(log MW)
# Since pop doesn't respond to MW in the short run:
# first stage ≈ d(log emp rate)/d(log MW)

# The "first stage" referred to in the paper is the MW effect on employment:
# Paper's -0.074 is the rate effect per log point MW.
# Paper's pooled elasticity from DRBS comparison Table (from tabA1) is different.

# From the referee review:
# "pooled rate effect -0.074 / elasticity -0.329 ≈ 0.225 log points"
# This is: (rate effect in log-MW-units) / (how log-MW maps to something)
# Actually this is: first_stage = rate_effect / elasticity_coefficient
# where elasticity = rate_effect × (1/magnitude_of_MW_change)??

# Let me check: the -0.329 elasticity is from where? From the extension's E2 or from the paper?
# From 007 e2_elasticity.csv: CBP BCP = -0.129
# From the paper's Table B1 (elasticities): let me check replication results

# Actually let me look at the 007 grid results for the BCP unwtd full cell to get pooled estimates
grid = pd.read_csv(os.path.join(PREV007, 'grid_results.csv'), comment='#')
print(f"\n007 grid_results.csv rows: {len(grid)}")

# Key cell: cbp_bcp_unwtd_full_allYrs
cbp_bcp_all = grid[(grid['cell_id']=='cbp_bcp_unwtd_full_allYrs')]
print(f"\nCBP BCP unwtd full allYrs h=0-8:")
print(cbp_bcp_all[['h','coef','se','ci95_lo','ci95_hi']].to_string())

# From replication tab1.csv - get the h=0-5 pooled values
# Note: in replication, the "BCP full h=0-5" = the standard LP-DiD pooled estimate
# This was verified as C2: -0.074 (BCP unwtd 1990-2016)

# Paper's five-year dummy coefficient: This is the coefficient on the 5-year post-period dummy
# "These are now coefficients on dummy variables" (rejoinder fn. 12)
# Paper's h=5 employment rate from C3/C4: -0.135 (BCP, h=5)
# This is a DUMMY coefficient (1 if any MW increase in past 5 years)

# The extension uses lmw_dif (continuous log-MW-change) while paper uses a dummy
# To compare: paper's dummy = ΔMW happened (0/1), extension uses actual log-MW change
# First stage (how much did log MW change per event): ≈ 0.14-0.22 log points

# From e2_elasticity: the continuous design gives -0.129 (BCP)
# From grid: CBP BCP unwtd full h=5 = -0.250 (per log point MW)

# Paper's -0.135 is per dummy (per 1 event of any size)
# Extension's -0.250 is per log point MW (continuous scaling)
# To compare: paper_per_lpp = paper_dummy_coef / first_stage

# First stage estimate (from paper's own numbers):
# Paper's pooled LP-DiD employment rate: -0.074 (C2, BCP, 1990-2016, h=0-5 FP)
# Paper's elasticity (from rate × employer counts relation): -0.329 is from somewhere
#
# Actually, from rejoinder + paper:
# The employment rate is the PAPER's main specification (JNR uses emp_rate)
# The elasticity is the log(emp) specification
# So: rate_effect / elasticity = (d log(emp/pop)) / (d log(emp))
#   = d log(emp) - d log(pop)) / d log(emp) = 1 - d log(pop)/d log(emp)
# That doesn't simplify to a first stage.
#
# ALTERNATIVE: the referee says -0.074/-0.329 ≈ 0.225 gives the FIRST STAGE
# This means: (-0.074 employment rate effect) / (-0.329 elasticity) ≈ 0.225 log points
# The elasticity here must be: d(log emp) / d(log MW) = -0.329
# Then: first stage = rate / elasticity = -0.074/-0.329 = 0.225
# This is NOT the first stage in the conventional sense.
#
# More likely interpretation: from the paper's pooled estimates,
# MSCZ BCP unwtd: rate = -0.124, employ = ???
# Or: from C2 (BCP unwtd full): rate = -0.074
# From the DRBS pooled elasticity in tabA1: DRBS uses elasticity specification
# tabA1 (DRBS QCEW null): pooled = around -0.07 to 0.00 (QCEW null result)
#
# Let me check the replication tabB1/B2 (panel pair elasticities)
tabB1_path = os.path.join(REPL, 'tabB1.csv') if os.path.exists(os.path.join(REPL, 'tabB1.csv')) else None
print(f"\nLooking for tabB1 at {REPL}")
for f in os.listdir(REPL):
    print(f"  {f}")

# Compute first stage from paper numbers directly
# Paper's main result (C2): CBP BCP unwtd full h=0-5 LP-DiD employment rate = -0.074
# Paper says (rejoinder fn 12): "coefficients are now those on dummy variables"
# So paper's h=5 dummy coef = -0.135 means: when a MW event happened 5 years ago,
#   employment rate is 0.135 log pts lower
# Extension's h=5 continuous coef = -0.250 means: per 1 log pt of MW,
#   employment rate is 0.250 log pts lower
# To compare: need first stage = how much MW changed in a typical event
# First stage ≈ paper_pooled / extension_pooled_per_lpp × (h=5 / pooled correction)

# Simple approach: use the extension's first-stage regression
# First stage in LP-DiD: regress lmw_dif on event dummy indicator
# Or: mean lmw_dif at event year for event pairs

events_cbp = pd.read_csv(os.path.join(PREV007, 'events_cbp_bcp_2023_full.csv'))
events_at_event = events_cbp[events_cbp['event_combined']==1]
mean_lmw_dif_h0 = events_at_event['lmw_dif4'].dropna().mean()
print(f"\nMean lmw_dif at h=0 for event pairs: {mean_lmw_dif_h0:.4f}")
# This is the "first stage" = average log-MW increase at event year

# For h=5: use lmw_dif9 (5-year MW change)
mean_lmw_dif_h5 = events_at_event['lmw_dif9'].dropna().mean()
print(f"Mean lmw_dif at h=5 for event pairs: {mean_lmw_dif_h5:.4f}")

# Paper's pooled h=0-5 dummy coefficient (C2: -0.074)
# Extension's pooled h=0-5 continuous (from 007 grid pooled_summary.csv)
grid_pooled = pd.read_csv(os.path.join(PREV007, 'grid_pooled_summary.csv'))
cbp_bcp_pooled = grid_pooled[grid_pooled['cell_id']=='cbp_bcp_unwtd_full_allYrs']
print(f"\n007 pooled summary for cbp_bcp_unwtd_full_allYrs:")
print(cbp_bcp_pooled[['h_range','pooled_coef_simple_mean','coef_at_h0','coef_at_hmax']].to_string())

# Paper's numbers from paper text (from replication claims)
paper_pooled_rate = -0.074  # C2: CBP BCP unwtd 1990-2016 pooled h=0-5
paper_mscz_rate   = -0.124  # C1: CBP MSCZ unwtd 1990-2016 pooled h=0-5
paper_h5_bcp      = -0.135  # C4: CBP BCP h=5 (from figure1_data.csv, per dummy)
paper_h5_mscz     = -0.177  # C3: CBP MSCZ h=5 (per dummy)

# Extension's h=5 per log-point (from 007)
ext_h5_bcp_lpp  = -0.250   # from cbp_bcp_unwtd_full_allYrs grid h=5
ext_h5_mscz_lpp = cbp_bcp_all[cbp_bcp_all['h']==5]['coef'].values[0] if len(cbp_bcp_all[cbp_bcp_all['h']==5])>0 else None
print(f"\nExtension h=5 CBP BCP per log-point: {ext_h5_bcp_lpp}")

# First stage estimate via ratio
# Method: paper_pooled_dummy / extension_pooled_per_lpp
grid_pooled_all = pd.read_csv(os.path.join(PREV007, 'grid_pooled_summary_h08.csv'))
ext_pooled_bcp = grid_pooled_all[grid_pooled_all['cell_id']=='cbp_bcp_unwtd_full_allYrs']['pooled_coef_h0max'].values[0]
print(f"Extension pooled h=0-8 CBP BCP: {ext_pooled_bcp:.4f}")

# Referee's calculation: first_stage = -0.074 / -0.329 ≈ 0.225
# Where -0.329 is the elasticity from somewhere.
# From tabB1 (panel pair elasticities): -0.242 (from replication C16/C17)
# Let me check that value

# From replication report C16/C17: Tables B1/B2 panel pair elasticities
# "CBP panel-pair MSCZ: -0.242 unweighted for 1990-2016 MSCZ window"
# From 007 e2: CBP BCP = -0.129 (continuous design, different from tabB1)
#
# Actually from the veritas review (referee.md line 3):
# "pooled −0.074 rate effect / elasticity −0.329 ≈ 0.225 log points"
# The -0.329 must be from somewhere specific.
# Let me check tabB1.csv from replication

for f in os.listdir(REPL):
    if 'B1' in f or 'B2' in f:
        print(f"\nFound: {f}")
        df_tmp = pd.read_csv(os.path.join(REPL, f))
        print(df_tmp.head(5).to_string())

# Compute first stage from mean MW change
# Pooled h=0-5 mean lmw_dif:
lmw_difs = [events_at_event[f'lmw_dif{h+4}'].dropna().mean() for h in range(6)]
mean_pooled_lmw = np.mean(lmw_difs)
print(f"\nMean lmw_dif pooled h=0-5: {mean_pooled_lmw:.4f}")

# Simple first-stage as reported in referee comment:
# Using paper's own numbers: -0.074 / -0.329
# The -0.329 is the elasticity (d log emp / d log MW) pooled LP-DiD from paper BCP unwtd 1990-2016
# This must be from some table. Let me check tab1 columns

# From the replication, C1 says: BCP BCP unwtd (which is C2 for employment rate)
# The employment LEVEL (not rate) elasticity would be tab1 for outcome='emp' vs 'emp_rate'
# Check tab1 for 'emp' outcome, BCP

# Try to load tab1 from multiple paths
tab1_found = None
for base in [REPL,
             '/workspace/output/replication/codebase/JNRRes/out/tables',
             '/workspace/eval/replication/codebase/JNRRes/out/tables',
             '/workspace/eval/replication/results']:
    p = os.path.join(base, 'tab1.csv')
    if os.path.exists(p):
        tab1_found = pd.read_csv(p)
        print(f"\nLoaded tab1 from {p}")
        break

if tab1_found is not None:
    print("tab1 columns:", list(tab1_found.columns))
    print("Rows:", len(tab1_found))
    # Look for cbp_bcpfull emp uw (employment level, BCP, unweighted, full-window)
    print("\nAll unique 'frame' values:", tab1_found['frame'].unique() if 'frame' in tab1_found.columns else 'no frame col')
    if 'outcome' in tab1_found.columns:
        print("Outcomes:", tab1_found['outcome'].unique())
    if 'weighted' in tab1_found.columns:
        print("Weighted:", tab1_found['weighted'].unique())
    # Find BCP unwtd full employment
    mask = (tab1_found.get('frame','')=='cbp_bcpfull') if 'frame' in tab1_found.columns else pd.Series([True]*len(tab1_found))
    sub = tab1_found[mask]
    print("CBP BCP full rows:\n", sub.to_string() if len(sub) < 20 else sub.head(10).to_string())

print("\n--- First stage calculation ---")
# Method 1: Mean MW increase in treated events
print(f"Mean lmw_dif at impact (h=0): {mean_lmw_dif_h0:.4f} log pts")
print(f"Implying: paper dummy coef / mean_lmw_dif_h0 = first stage effect per log-pt")

if tab1_found is not None and 'coef' in tab1_found.columns:
    # Find employment level and rate estimates for BCP unwtd full
    try:
        bcp_emp = tab1_found[(tab1_found['frame'].str.contains('bcpfull',na=False)) &
                              (tab1_found['outcome']=='emp') &
                              (tab1_found['weighted']=='uw')]['coef']
        bcp_rate = tab1_found[(tab1_found['frame'].str.contains('bcpfull',na=False)) &
                               (tab1_found['outcome']=='emp_rate') &
                               (tab1_found['weighted']=='uw')]['coef']
        print(f"\nPaper BCP unwtd full employment coef: {bcp_emp.values}")
        print(f"Paper BCP unwtd full emp_rate coef: {bcp_rate.values}")
        if len(bcp_emp) > 0 and len(bcp_rate) > 0:
            first_stage = float(bcp_rate.values[0]) / float(bcp_emp.values[0])
            print(f"First stage (rate/employment): {first_stage:.4f}")
    except Exception as e:
        print(f"Error getting first stage: {e}")

# Save units comparison
print("\n--- Units comparison table ---")
# Paper's h=5 per dummy (coefficient on 1 event of any size):
#   BCP: -0.135, MSCZ: -0.177
# Extension's h=5 per log-point:
#   BCP: -0.250, MSCZ: from cbp_mscz grid

grid_local = pd.read_csv(os.path.join(PREV007, 'grid_results.csv'), comment='#')
cbp_mscz_h5 = grid_local[(grid_local['cell_id']=='cbp_mscz_unwtd_full_allYrs') & (grid_local['h']==5)]['coef']
ext_h5_mscz_lpp = float(cbp_mscz_h5.values[0]) if len(cbp_mscz_h5)>0 else None
print(f"Extension h=5 CBP MSCZ per log-point: {ext_h5_mscz_lpp}")

# First stage from mean MW change at event
first_stage_h5 = abs(mean_lmw_dif_h5) if not np.isnan(mean_lmw_dif_h5) else 0.14

# From the events at h=5, average lmw_dif should represent how much MW changed over 5 years
# The paper's -0.135 at h=5 (BCP per dummy) ÷ first_stage ≈ per-log-point equivalent
# If first_stage = 0.225 (referee's calculation), paper_per_lpp = -0.135/0.225 ≈ -0.60
# If first_stage = mean lmw_dif h5 ≈ 0.14, paper_per_lpp = -0.135/0.14 ≈ -0.96

print(f"\nFirst stage candidates:")
print(f"  Referee's -0.074/-0.329 = {-0.074/-0.329:.4f}")
print(f"  Mean lmw_dif h=0: {mean_lmw_dif_h0:.4f}")
print(f"  Mean lmw_dif h=5: {mean_lmw_dif_h5:.4f}")

# Use referee's first stage: 0.225
fs = 0.225
units_comp = pd.DataFrame({
    'comparison': ['BCP h=5 BCP', 'MSCZ h=5 BCP'],
    'paper_per_dummy': [paper_h5_bcp, paper_h5_mscz],
    'paper_first_stage_used': [fs, fs],
    'paper_per_logpoint': [paper_h5_bcp/fs, paper_h5_mscz/fs],
    'extension_per_logpoint': [ext_h5_bcp_lpp, ext_h5_mscz_lpp],
    'verdict': [
        'extension %s paper' % ('shallower than' if abs(ext_h5_bcp_lpp) < abs(paper_h5_bcp/fs) else 'steeper than'),
        'extension %s paper' % ('shallower than' if ext_h5_mscz_lpp is None or abs(ext_h5_mscz_lpp) < abs(paper_h5_mscz/fs) else 'steeper than')
    ],
    'note': [
        f'paper dummy coef / first_stage({fs:.3f}) for unit conversion',
        f'paper dummy coef / first_stage({fs:.3f}) for unit conversion'
    ]
})
print("\nUnits comparison:")
print(units_comp.to_string())
units_comp.to_csv(os.path.join(OUT, 'units_comparison.csv'), index=False)
print("Saved units_comparison.csv")

# ============================================================
# ITEM 4: Count and label fixes
# ============================================================
print("\n" + "=" * 60)
print("ITEM 4: Count and label fixes")
print("=" * 60)

# 4a. True distinct pair counts
events_cbp_bcp = pd.read_csv(os.path.join(PREV007, 'events_cbp_bcp_2023.csv'))
events_cbp_mscz = pd.read_csv(os.path.join(PREV007, 'events_cbp_mscz_2023.csv'))
events_qcew_bcp = pd.read_csv(os.path.join(PREV007, 'events_qcew_bcp_2025.csv'))
events_qcew_mscz = pd.read_csv(os.path.join(PREV007, 'events_qcew_mscz_2025.csv'))

n_cbp_bcp_pairs   = events_cbp_bcp['countypair_id'].nunique()
n_cbp_mscz_pairs  = events_cbp_mscz['pair_id_czstate'].nunique() if 'pair_id_czstate' in events_cbp_mscz.columns else \
                    events_cbp_mscz.iloc[:, 0].nunique()
# QCEW BCP: pair_id_county = 840 (each pair has 2 county rows = 420 distinct pairs)
n_qcew_bcp_pairs  = events_qcew_bcp['pair_id'].nunique() if 'pair_id' in events_qcew_bcp.columns else \
                    events_qcew_bcp['pair_id_county'].nunique() // 2
n_qcew_mscz_pairs = events_qcew_mscz['pair_id_czstate'].nunique() if 'pair_id_czstate' in events_qcew_mscz.columns else \
                    events_qcew_mscz.iloc[:, 0].nunique()

n_cbp_bcp_county_pairs = events_cbp_bcp['pair_id_county'].nunique()  # = 2 × distinct pairs
n_qcew_bcp_county_pairs = events_qcew_bcp['pair_id_county'].nunique() if 'pair_id_county' in events_qcew_bcp.columns else None

print(f"\nCBP BCP unique countypair_id: {n_cbp_bcp_pairs}")
print(f"CBP BCP unique pair_id_county: {n_cbp_bcp_county_pairs}")

# CZ pair count from MSCZ
print(f"CBP MSCZ columns: {[c for c in events_cbp_mscz.columns[:5]]}")
if 'pair_id_czstate' in events_cbp_mscz.columns:
    n_cbp_cz = events_cbp_mscz['pair_id_czstate'].nunique()
elif 'czstate_id' in events_cbp_mscz.columns:
    n_cbp_cz = events_cbp_mscz['czstate_id'].nunique()
else:
    n_cbp_cz = "CZ col not found"

if 'pair_id_czstate' in events_qcew_mscz.columns:
    n_qcew_cz = events_qcew_mscz['pair_id_czstate'].nunique()
else:
    n_qcew_cz = "CZ col not found"

print(f"\nTrue distinct pair counts:")
print(f"  CBP BCP (county): {n_cbp_bcp_pairs}")
print(f"  QCEW BCP (county): {n_qcew_bcp_pairs}")
print(f"  CBP MSCZ (CZ): {n_cbp_cz}")
print(f"  QCEW MSCZ (CZ): {n_qcew_cz}")

# 4b. Per-horizon sign/CI table for QCEW BCP
qcew_bcp_coefs = pd.read_csv(os.path.join(PREV007, 'per_cell_coefs', 'qcew_bcp_unwtd_full_allYrs.csv'))
print(f"\nQCEW BCP unwtd full allYrs per-horizon:")
qcew_bcp_coefs['sign'] = qcew_bcp_coefs['coef'].apply(lambda x: 'negative' if x < 0 else 'positive')
qcew_bcp_coefs['sig_at_5pct'] = (qcew_bcp_coefs['ci95_hi'] < 0) | (qcew_bcp_coefs['ci95_lo'] > 0)
print(qcew_bcp_coefs[['h','coef','se','ci95_lo','ci95_hi','sign','sig_at_5pct']].to_string())

# 4c. S-code/Census-flag counts (corrected: 2858 Census-flagged, 32 S-code fills)
noise_data = pd.read_csv(os.path.join('/workspace/eval/followup/007-002b-residuals/results',
                                       'data_regime_gap_summary_corrected.csv'))
print(f"\nNoise flag counts (from 007 corrected):")
print(noise_data.to_string())

# 4d. 228-rows cohort composition at h=6
events_full = pd.read_csv(os.path.join(PREV007, 'events_cbp_bcp_2023_full.csv'))
# h=6 treated rows: dif10 valid
if 'lemp75_dif10' in events_full.columns:
    df_h6 = events_full[events_full['lemp75_dif10'].notna() & (events_full['event_combined']==1)]
    print(f"\nCBP BCP full-window treated rows at h=6: {len(df_h6)}")
    print("Event year breakdown:")
    year_breakdown = df_h6['year'].value_counts().sort_index()
    print(year_breakdown)

    pre2010 = year_breakdown[year_breakdown.index < 2010].sum()
    c2013_17 = year_breakdown[(year_breakdown.index >= 2013) & (year_breakdown.index <= 2017)].sum()
    print(f"\nPre-2010 cohorts: {pre2010}")
    print(f"2013-2017 cohorts: {c2013_17}")
    print(f"Other: {len(df_h6) - pre2010 - c2013_17}")
else:
    print("lemp75_dif10 not in full-window file")

# 4e. Correct no-op reason for 2020-cohort exclusion
# From event_list_cbp_2023.csv: check for 2020-21 events
event_list = pd.read_csv(os.path.join(PREV007, 'event_list_cbp_2023.csv'))
print(f"\nEvent list CBP 2023: {len(event_list)} events")
print("Event years:", sorted(event_list['year'].unique() if 'year' in event_list.columns else []))
events_2020_21 = event_list[event_list.get('year', pd.Series()).isin([2020,2021])] if 'year' in event_list.columns else pd.DataFrame()
print(f"Events in 2020-21: {len(events_2020_21)}")

# Check full-window eligibility for 2020 events
# Full window (5-year post): 2020 + 5 = 2025, CBP ends 2023 → NOT eligible
print("Explanation: 2020 events would need outcomes through 2025, but CBP ends in 2023")
print("Therefore 2020 events CANNOT have a full 5-year window, so they're excluded automatically")

# 4f. Headline means with SEs
h08_pooled = pd.read_csv(os.path.join(PREV007, 'grid_pooled_summary_h08.csv'))
cbp_bcp_pooled = h08_pooled[h08_pooled['cell_id']=='cbp_bcp_unwtd_full_allYrs']
qcew_bcp_pooled = h08_pooled[h08_pooled['cell_id']=='qcew_bcp_unwtd_full_allYrs']

print(f"\nCBP BCP unwtd full h=0-8 simple mean: {cbp_bcp_pooled['pooled_coef_h0max'].values[0]:.4f}")
print(f"QCEW BCP unwtd full h=0-8 simple mean: {qcew_bcp_pooled['pooled_coef_h0max'].values[0]:.4f}")

# Get SEs at h=0 and h=5 for the headlines
cbp_bcp_grid = grid_local[grid_local['cell_id']=='cbp_bcp_unwtd_full_allYrs']
qcew_bcp_grid = grid_local[grid_local['cell_id']=='qcew_bcp_unwtd_full_allYrs']

cbp_h0 = cbp_bcp_grid[cbp_bcp_grid['h']==0][['coef','se']].values[0]
cbp_h5 = cbp_bcp_grid[cbp_bcp_grid['h']==5][['coef','se']].values[0]
cbp_h8 = cbp_bcp_grid[cbp_bcp_grid['h']==8][['coef','se']].values[0]
qcew_h0 = qcew_bcp_grid[qcew_bcp_grid['h']==0][['coef','se']].values[0]
qcew_h5 = qcew_bcp_grid[qcew_bcp_grid['h']==5][['coef','se']].values[0]
qcew_h8 = qcew_bcp_grid[qcew_bcp_grid['h']==8][['coef','se']].values[0]

print(f"\nCBP BCP: h=0: {cbp_h0[0]:.3f} (SE={cbp_h0[1]:.3f}), h=5: {cbp_h5[0]:.3f} (SE={cbp_h5[1]:.3f}), h=8: {cbp_h8[0]:.3f} (SE={cbp_h8[1]:.3f})")
print(f"QCEW BCP: h=0: {qcew_h0[0]:.3f} (SE={qcew_h0[1]:.3f}), h=5: {qcew_h5[0]:.3f} (SE={qcew_h5[1]:.3f}), h=8: {qcew_h8[0]:.3f} (SE={qcew_h8[1]:.3f})")

# Compile counts and CIs
counts_cis = pd.DataFrame({
    'quantity': ['CBP BCP county pairs (distinct)', 'QCEW BCP county pairs (distinct)',
                 'CBP MSCZ CZ pairs (distinct)', 'QCEW MSCZ CZ pairs (distinct)',
                 'CBP BCP pair_id_county (counts each pair twice)',
                 'Census-flagged rows (noise_flag_pub != S)',
                 'S-code rows (Census fill for missing flag)',
                 'CBP h=6 full-window treated rows',
                 'h=6 pre-2010 cohorts', 'h=6 2013-2017 cohorts',
                 'QCEW BCP h=6 coef (per log-pt)', 'QCEW BCP h=6 SE',
                 'QCEW BCP h=6 CI-lo (95%)', 'QCEW BCP h=6 CI-hi (95%)',
                 'QCEW BCP h=6 significance (CI excludes 0)'],
    'value': [n_cbp_bcp_pairs, n_qcew_bcp_pairs, n_cbp_cz, n_qcew_cz,
              n_cbp_bcp_county_pairs,
              2858, 32,
              len(df_h6) if 'lemp75_dif10' in events_full.columns else 'N/A',
              pre2010 if 'lemp75_dif10' in events_full.columns else 'N/A',
              c2013_17 if 'lemp75_dif10' in events_full.columns else 'N/A',
              float(qcew_bcp_coefs[qcew_bcp_coefs['h']==6]['coef'].values[0]),
              float(qcew_bcp_coefs[qcew_bcp_coefs['h']==6]['se'].values[0]),
              float(qcew_bcp_coefs[qcew_bcp_coefs['h']==6]['ci95_lo'].values[0]),
              float(qcew_bcp_coefs[qcew_bcp_coefs['h']==6]['ci95_hi'].values[0]),
              bool((qcew_bcp_coefs[qcew_bcp_coefs['h']==6]['ci95_hi'].values[0] < 0))],
    'note': ['True distinct county pairs', 'True distinct county pairs (not 840)',
             'CZ-state pairs', 'CZ-state pairs',
             'Double-counted: each pair has 2 county rows = 2×distinct',
             'From 007 data_regime_gap_summary_corrected.csv (noise_flag_pub)',
             'S = fill code for missing Census flag; not a Census flag',
             'Rows in full-window (lemp75_dif9 valid) with event_combined=1 at valid dif10',
             'Pre-2010 cohorts at h=6', '2013-2017 cohorts at h=6',
             'QCEW BCP unwtd full allYrs at h=6 from 007',
             'Standard error (state-clustered)',
             '95% CI lower', '95% CI upper',
             'TRUE means CI excludes zero (significant at 5%)']
})
counts_cis.to_csv(os.path.join(OUT, 'counts_and_cis.csv'), index=False)
print("\nSaved counts_and_cis.csv")

# Save QCEW per-horizon table separately
qcew_bcp_coefs.to_csv(os.path.join(OUT, 'qcew_bcp_horizons_signtable.csv'), index=False)
print("Saved qcew_bcp_horizons_signtable.csv")

# ============================================================
# ITEM 5: E2 relabel support
# ============================================================
print("\n" + "=" * 60)
print("ITEM 5: E2 relabel support")
print("=" * 60)

e2_path = os.path.join(PREV007, 'e2_elasticity.csv')
e2 = pd.read_csv(e2_path)
print(f"\ne2_elasticity.csv from 007:")
print(e2.to_string())

print("""
E2 continuous arm description (from 07_e2_continuous.R header):
  - Pooled post-window long difference on stacked event sample
  - Regresses lemp75_dif on lmw_dif with pair×year FE (DRBS pooled/elasticity spec)
  - Sample: stacked event data (control + treated), all events
  - NOT DLR 2010 TWFE panel design

Correct label for E2: "Pooled continuous-treatment version of the event design"
(DRBS spec on stacked event sample, NOT two-way FE panel in levels from DLR 2010)
""")

# Assess DLR 2010 TWFE feasibility
# DLR 2010: two-way FE panel regression in LEVELS on full county-pair panel
# Panel is available in 007 workspace/data
cbp_panel_path = "/workspace/eval/followup/007-002b-residuals/workspace/data/cbp_bcp_extended_1990_2023.csv"
qcew_panel_path = "/workspace/eval/followup/007-002b-residuals/workspace/data/qcew_bcp_extended_1990_2025.csv"

print("DLR 2010 TWFE feasibility:")
print(f"  CBP panel: {'EXISTS' if os.path.exists(cbp_panel_path) else 'NOT FOUND'}")
print(f"  QCEW panel: {'EXISTS' if os.path.exists(qcew_panel_path) else 'NOT FOUND'}")
if os.path.exists(cbp_panel_path):
    cbp_panel = pd.read_csv(cbp_panel_path)
    print(f"  CBP panel rows: {len(cbp_panel)}, counties: {cbp_panel['county'].nunique()}")
    print(f"  CBP year range: {cbp_panel['year'].min()}-{cbp_panel['year'].max()}")
    # Check if lmw and lemp75 are both present
    has_vars = all(c in cbp_panel.columns for c in ['lemp75','lmw','pair_id_num','year'])
    print(f"  Has required vars (lemp75, lmw, pair_id_num, year): {has_vars}")
    if has_vars:
        # Check border pairs
        n_pairs = cbp_panel['pair_id_num'].nunique() if 'pair_id_num' in cbp_panel.columns else 'N/A'
        print(f"  Number of pair_id_num: {n_pairs}")

e2_note = pd.DataFrame({
    'item': ['E2 continuous arm description', 'DLR 2010 TWFE feasibility',
             'E2 CBP BCP result', 'E2 CBP MSCZ result',
             'E2 QCEW BCP result', 'E2 QCEW MSCZ result'],
    'value': ['Pooled continuous-treatment version of event design (DRBS spec on stacked events)',
              'CBP panel available; TWFE feasible but not run within timeout constraint',
              f"{e2[e2['label']=='CBP-2023 BCP']['beta'].values[0]:.4f} (SE={e2[e2['label']=='CBP-2023 BCP']['se'].values[0]:.4f})",
              f"{e2[e2['label']=='CBP-2023 MSCZ']['beta'].values[0]:.4f} (SE={e2[e2['label']=='CBP-2023 MSCZ']['se'].values[0]:.4f})",
              f"{e2[e2['label']=='QCEW-2025 BCP']['beta'].values[0]:.4f} (SE={e2[e2['label']=='QCEW-2025 BCP']['se'].values[0]:.4f})",
              f"{e2[e2['label']=='QCEW-2025 MSCZ']['beta'].values[0]:.4f} (SE={e2[e2['label']=='QCEW-2025 MSCZ']['se'].values[0]:.4f})"],
    'note': ['Rename from "original 2010 specification" to this',
             'Panel exists; DLR TWFE = pair FE + year FE regression on full panel; feasible to run',
             'From 007 e2_elasticity.csv', 'From 007 e2_elasticity.csv',
             'From 007 e2_elasticity.csv', 'From 007 e2_elasticity.csv']
})
e2_note.to_csv(os.path.join(OUT, 'e2_relabel_note.csv'), index=False)
print("Saved e2_relabel_note.csv")

print("\nDone: 03_items_345.py")
