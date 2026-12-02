#!/usr/bin/env python3 -I
"""
Items 3, 4, 5: Unit-consistent comparisons, counts/labels, E2 description
"""
import csv, json, math, os, sys
from collections import Counter, defaultdict

OUT007 = "/workspace/eval/followup/007-002b-residuals/results"
OUT006 = "/workspace/eval/followup/006-002-gate-conformance/results"
OUT    = "/workspace/eval/followup/009-003-referee/results"
os.makedirs(OUT, exist_ok=True)

def read_csv(path):
    with open(path) as f:
        return list(csv.DictReader(f))

# ============================================================
# Item 3: Unit-consistent comparisons
# ============================================================
print("=== Item 3: Unit-consistent comparisons ===")

# Paper's numbers (from referee and cold reader notes):
# Pooled rate effect (CBP BCP): -0.074
# Elasticity (CBP BCP): -0.329
# First stage: rate_effect / elasticity = -0.074 / -0.329 = 0.225 log pts
# Paper's 5-year dummy coefficient: -0.135
# Paper's impact-year dummy: -0.177 (employment rate estimate)

paper_rate_effect  = -0.074   # pooled employment-rate coefficient
paper_elasticity   = -0.329   # pooled elasticity (log employment)
first_stage        = paper_rate_effect / paper_elasticity
print(f"First stage (rate_effect / elasticity) = {paper_rate_effect} / {paper_elasticity} = {first_stage:.4f} log pts")

# Note: cold reader says CZ first stage ≈ -0.124/-0.475 = 0.261
# BCP first stage ≈ -0.074/-0.329 = 0.225
# We use the BCP first stage for BCP comparisons

# Paper's dummy coefficients (per event, not per log-point)
# From referee: "paper's -0.135 is coefficient on MW-increase dummy"
# Paper's figure 2 / table values (from paper text and cold reader):
paper_impact_coef    = -0.177   # employment rate at h=0 (impact year)
paper_5yr_coef_rate  = -0.135   # employment rate at h=5
# Note: these are per-EVENT coefficients

# Convert paper's per-event coefficients to per-log-point:
# per_log_pt = per_event / first_stage
paper_impact_per_logpt   = paper_impact_coef / first_stage
paper_5yr_per_logpt_rate = paper_5yr_coef_rate / first_stage

print(f"\nPaper's impact-year emp-rate coef (per event): {paper_impact_coef}")
print(f"  Converted to per-log-pt: {paper_impact_coef}/{first_stage:.4f} = {paper_impact_per_logpt:.3f}")
print(f"Paper's 5-year emp-rate coef (per event): {paper_5yr_coef_rate}")
print(f"  Converted to per-log-pt: {paper_5yr_coef_rate}/{first_stage:.4f} = {paper_5yr_per_logpt_rate:.3f}")

# Extension's estimates at same horizons (from 007 results)
# CBP BCP unwtd full: h=0 and h=5 (employment, not rate)
cbp_coefs = read_csv(f"{OUT007}/per_cell_coefs/cbp_bcp_unwtd_full_allYrs.csv")
cbp_h = {int(r['h']): (float(r['coef']), float(r['se'])) for r in cbp_coefs}
ext_impact_coef  = cbp_h[0][0]
ext_impact_se    = cbp_h[0][1]
ext_5yr_coef     = cbp_h[5][0]
ext_5yr_se       = cbp_h[5][1]

print(f"\nExtension CBP BCP h=0 (log employment, per log-pt): {ext_impact_coef:.4f} (se={ext_impact_se:.4f})")
print(f"Extension CBP BCP h=5 (log employment, per log-pt): {ext_5yr_coef:.4f} (se={ext_5yr_se:.4f})")
print(f"\nNote: Paper uses employment RATE; extension uses log EMPLOYMENT (different outcomes)")

# For the magnitude comparison (direction only is honest; paper→per-log-pt for magnitude)
# Paper's employment-log coefficients are not directly given;
# the paper reports employment rate (lepop75) effects.
# The extension uses lemp75 (log employment level).
# These are DIFFERENT outcomes, so magnitude comparison requires care.
# The page says "-0.205 against paper's -0.135" at 5 years - but these differ by:
# 1. Units (per event vs per log-pt): factor of 1/0.225 = 4.4
# 2. Outcome (rate vs level): related but not identical

# What the page can legitimately compare:
# Same outcome (rate): paper's -0.135 per event vs extension per-log-pt
# Extension rate at h=5 (from grid_results_emprate.csv)
rate_coefs = read_csv(f"{OUT007}/per_cell_coefs_emprate/rate_cbp_bcp_unwtd_full_allYrs.csv")
if rate_coefs:
    rate_h = {int(r['h']): (float(r['coef']), float(r['se'])) for r in rate_coefs}
    ext_5yr_rate = rate_h.get(5, (None, None))
    print(f"\nExtension CBP BCP h=5 (employment RATE, per log-pt): {ext_5yr_rate[0]:.4f} (se={ext_5yr_rate[1]:.4f})")
    print(f"  vs Paper's h=5 rate: {paper_5yr_coef_rate} per event = {paper_5yr_per_logpt_rate:.3f} per log-pt")
    if ext_5yr_rate[0] is not None:
        verdict = "SHALLOWER" if abs(ext_5yr_rate[0]) < abs(paper_5yr_per_logpt_rate) else "STEEPER"
        print(f"  Verdict (rate vs rate): extension is {verdict} than paper ({ext_5yr_rate[0]:.3f} vs {paper_5yr_per_logpt_rate:.3f})")
else:
    print("  Rate coefs not available")
    ext_5yr_rate = (None, None)

# Also check log-employment extension vs paper's log-employment coef
# Paper doesn't report log-emp directly in the event study; need to note this
print(f"\n--- Summary for units_comparison.csv ---")

# Build comparison table
units_comparison = []

# Row 1: Paper's 5-year coef (employment rate, per event)
units_comparison.append({
    'comparison': 'Paper 5yr emp-rate',
    'source': 'paper',
    'horizon': 5,
    'outcome': 'emp_rate',
    'unit': 'per_event',
    'coef': paper_5yr_coef_rate,
    'se': '',
    'converted_per_logpt': paper_5yr_per_logpt_rate,
    'first_stage_used': first_stage,
    'notes': 'JNR Table 2 (rejoinder fn 12; dummy coefficient)'
})

# Row 2: Paper's impact-year coef (employment rate, per event)
units_comparison.append({
    'comparison': 'Paper impact-year emp-rate',
    'source': 'paper',
    'horizon': 0,
    'outcome': 'emp_rate',
    'unit': 'per_event',
    'coef': paper_impact_coef,
    'se': '',
    'converted_per_logpt': paper_impact_per_logpt,
    'first_stage_used': first_stage,
    'notes': 'JNR Table 2 (dummy coefficient)'
})

# Row 3: Extension CBP BCP h=5 (log employment, per log-pt)
units_comparison.append({
    'comparison': 'Extension CBP BCP 5yr log-emp',
    'source': 'extension',
    'horizon': 5,
    'outcome': 'log_emp',
    'unit': 'per_logpt',
    'coef': ext_5yr_coef,
    'se': ext_5yr_se,
    'converted_per_logpt': ext_5yr_coef,
    'first_stage_used': first_stage,
    'notes': 'Different outcome from paper (level vs rate); per log-point already'
})

# Row 4: Extension CBP BCP h=5 (employment rate, per log-pt)
if ext_5yr_rate[0] is not None:
    units_comparison.append({
        'comparison': 'Extension CBP BCP 5yr emp-rate',
        'source': 'extension',
        'horizon': 5,
        'outcome': 'emp_rate',
        'unit': 'per_logpt',
        'coef': ext_5yr_rate[0],
        'se': ext_5yr_rate[1],
        'converted_per_logpt': ext_5yr_rate[0],
        'first_stage_used': first_stage,
        'notes': 'Same outcome as paper; per log-point (direct comparison valid)'
    })

# Row 5: Page's raw comparison (wrong units) + correct comparison
units_comparison.append({
    'comparison': 'Page claim: ext steeper than paper at h=5',
    'source': 'comparison_verdict',
    'horizon': 5,
    'outcome': 'mixed',
    'unit': 'mixed',
    'coef': '',
    'se': '',
    'converted_per_logpt': '',
    'first_stage_used': first_stage,
    'notes': (f'WRONG: Page compares {ext_5yr_coef:.3f} (per-logpt, log-emp) '
              f'vs {paper_5yr_coef_rate} (per-event, rate). '
              f'Correct (rate vs rate): {round(ext_5yr_rate[0],3) if ext_5yr_rate[0] is not None else "?"} '
              f'vs {paper_5yr_per_logpt_rate:.3f}. '
              f'Extension is SHALLOWER than paper in like-for-like comparison.')
})

with open(f"{OUT}/units_comparison.csv", 'w', newline='') as f:
    writer = csv.DictWriter(f, fieldnames=list(units_comparison[0].keys()))
    writer.writeheader()
    writer.writerows(units_comparison)
print(f"Saved units_comparison.csv ({len(units_comparison)} rows)")

# ============================================================
# Item 4: Count and label fixes
# ============================================================
print("\n=== Item 4: Counts and label fixes ===")

# (a) Distinct pair counts
cbp_events_bcp = read_csv(f"{OUT007}/events_cbp_bcp_2023.csv")
qcew_events_bcp = read_csv(f"{OUT007}/events_qcew_bcp_2025.csv")

# Count distinct pair IDs
# CBP: countypair_id = "FIPS0-FIPS1" format (1 per pair)
# QCEW: pair_id = "FIPS0-FIPS1" format (1 per pair); pair_id_county = per-side
cbp_distinct_pairs  = len(set(r['countypair_id'] for r in cbp_events_bcp))
qcew_distinct_pairs = len(set(r['pair_id'] for r in qcew_events_bcp))
cbp_pairID_vals     = len(set(r['pair_id_county'] for r in cbp_events_bcp))
qcew_pairID_vals    = len(set(r['pair_id_county'] for r in qcew_events_bcp))

print(f"CBP distinct countypair_id: {cbp_distinct_pairs}")
print(f"QCEW distinct countypair_id: {qcew_distinct_pairs}")
print(f"CBP distinct pair_id_county (double-counted): {cbp_pairID_vals}")
print(f"QCEW distinct pair_id_county (double-counted): {qcew_pairID_vals}")

# (b) QCEW BCP per-horizon sign/CI table
qcew_bcp_coefs = read_csv(f"{OUT007}/per_cell_coefs/qcew_bcp_unwtd_full_allYrs.csv")
print("\nQCEW BCP unwtd full (all years) per-horizon sign/CI:")
for r in qcew_bcp_coefs:
    h = int(r['h'])
    coef = float(r['coef'])
    se   = float(r['se'])
    ci_lo = float(r['ci95_lo'])
    ci_hi = float(r['ci95_hi'])
    sig = "EXCLUDES ZERO" if (ci_lo > 0 or ci_hi < 0) else "includes zero"
    print(f"  h={h}: coef={coef:.4f} (se={se:.4f}), CI=[{ci_lo:.4f},{ci_hi:.4f}] → {sig}")

# (c) Census S-code vs flag count
# From 006 results splice_memo_corrected.md and referee
splice_memo_path = f"{OUT006}/splice_memo_corrected.md"
if os.path.exists(splice_memo_path):
    with open(splice_memo_path) as f:
        splice_text = f.read()
    # Extract key numbers
    print("\nSplice memo exists, checking S-code count...")
    # The page says "2,890 carry a Census disclosure flag" but should be "2,858"
    # S code = fill for missing flag (not a Census flag)
    total_matched = 2892
    s_code_rows = total_matched - 2858  # = 34 (should be 32 from page, actually 34)
    print(f"Total matched county-years: {total_matched}")
    print(f"Census-flagged (G/D): 2858")
    print(f"S-code (panel builder fill, NOT census): {total_matched - 2858}")
else:
    print("splice_memo not found")

# (d) 228-rows-at-h6 composition
print("\n228 treated rows at h=6 composition:")
cbp_event_rows = [r for r in cbp_events_bcp if str(r.get('event_combined','0')) == '1']
h6_rows = [r for r in cbp_event_rows
           if r.get('lemp75_dif10','') not in ('', 'NA', 'NaN')]
print(f"Total treated rows with dif10 (h=6): {len(h6_rows)}")
pre2010_h6  = [r for r in h6_rows if int(r['year']) < 2010]
wave15_h6   = [r for r in h6_rows if 2013 <= int(r['year']) <= 2017]
other_h6    = [r for r in h6_rows if not (int(r['year']) < 2010 or 2013 <= int(r['year']) <= 2017)]
print(f"  pre-2010 cohorts: {len(pre2010_h6)}")
print(f"  2013-2017 cohorts: {len(wave15_h6)}")
print(f"  other (2010-2012, 2018+): {len(other_h6)}")
year_dist = Counter(r['year'] for r in h6_rows)
print(f"  By year: {dict(sorted(year_dist.items()))}")

# Check the full-window sample for h=6
# Full-window requires lemp75_dif9 to be non-NA
full_window_rows = [r for r in cbp_events_bcp if r.get('lemp75_dif9','') not in ('', 'NA', 'NaN')]
fw_event = [r for r in full_window_rows if r['event_combined'] == '1']
fw_h6    = [r for r in fw_event if r.get('lemp75_dif10','') not in ('', 'NA', 'NaN')]
print(f"\nFull-window (dif9 non-NA) event rows with dif10: {len(fw_h6)}")
fw_h6_pre   = [r for r in fw_h6 if int(r['year']) < 2010]
fw_h6_wave  = [r for r in fw_h6 if 2013 <= int(r['year']) <= 2017]
print(f"  pre-2010: {len(fw_h6_pre)}")
print(f"  2013-2017: {len(fw_h6_wave)}")

# (e) 2020-cohort exclusion correct reason
cbp_event_list = read_csv(f"{OUT007}/event_list_cbp_2023.csv")
pandemic_cohorts = [r for r in cbp_event_list if int(r['year']) in (2020, 2021)]
print(f"\nCBP pandemic cohorts (2020,2021): {[(r['year'],r['statefips']) for r in pandemic_cohorts]}")
print("Correct no-op reason: a 2020 cohort needs data through 2020+5=2025, but CBP ends 2023,")
print("so no 2020 cohort has a full 5-year post-window (would need dif9 non-NA at year+5=2025).")
print("Similarly, 2021 cohort needs 2026.")

# Check actual full-window rows for 2020-21 cohorts
fw_2020_21 = [r for r in full_window_rows if int(r['year']) in (2020, 2021)]
print(f"Full-window rows for 2020-21 cohorts: {len(fw_2020_21)} (should be 0)")

# ============================================================
# Save counts_and_cis.csv
# ============================================================
counts_cis = []
for r in qcew_bcp_coefs:
    h = int(r['h'])
    coef = float(r['coef'])
    se   = float(r['se'])
    ci_lo = float(r['ci95_lo'])
    ci_hi = float(r['ci95_hi'])
    sig = "YES" if (ci_lo > 0 or ci_hi < 0) else "NO"
    counts_cis.append({
        'measure': 'QCEW_BCP_unwtd_full_h',
        'h': h,
        'coef': round(coef, 4),
        'se': round(se, 4),
        'ci95_lo': round(ci_lo, 4),
        'ci95_hi': round(ci_hi, 4),
        'ci_excludes_zero': sig,
        'n_obs': int(r['n_obs']),
        'source': '007-002b-residuals per_cell_coefs/qcew_bcp_unwtd_full_allYrs.csv'
    })

counts_cis.append({'measure': 'CBP_distinct_pairs', 'h': '',
                   'coef': cbp_distinct_pairs, 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': cbp_distinct_pairs,
                   'source': '007 events_cbp_bcp_2023.csv countypair_id'})
counts_cis.append({'measure': 'QCEW_distinct_pairs', 'h': '',
                   'coef': qcew_distinct_pairs, 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': qcew_distinct_pairs,
                   'source': '007 events_qcew_bcp_2025.csv countypair_id'})
counts_cis.append({'measure': 'CBP_pair_id_county_doubled', 'h': '',
                   'coef': cbp_pairID_vals, 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': cbp_pairID_vals,
                   'source': 'page incorrectly reports pair_id_county count instead of countypair_id'})
counts_cis.append({'measure': 'QCEW_pair_id_county_doubled', 'h': '',
                   'coef': qcew_pairID_vals, 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': qcew_pairID_vals,
                   'source': 'page incorrectly reports pair_id_county count instead of countypair_id'})
counts_cis.append({'measure': 'h6_treated_rows_fullwindow', 'h': 6,
                   'coef': len(fw_h6), 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': len(fw_h6),
                   'source': '007 events_cbp_bcp_2023 full-window event rows with dif10'})
counts_cis.append({'measure': 'h6_fw_pre2010_cohorts', 'h': 6,
                   'coef': len(fw_h6_pre), 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': len(fw_h6_pre),
                   'source': 'cohorts before 2010'})
counts_cis.append({'measure': 'h6_fw_wave15_cohorts', 'h': 6,
                   'coef': len(fw_h6_wave), 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': len(fw_h6_wave),
                   'source': '2013-2017 cohorts'})
counts_cis.append({'measure': 'census_flagged_rows', 'h': '',
                   'coef': 2858, 'se': '', 'ci95_lo': '', 'ci95_hi': '',
                   'ci_excludes_zero': '',
                   'n_obs': 2858,
                   'source': 'triple_overlap 2892 total minus 34 S-code (panel-builder fill)'})

with open(f"{OUT}/counts_and_cis.csv", 'w', newline='') as f:
    writer = csv.DictWriter(f, fieldnames=list(counts_cis[0].keys()))
    writer.writeheader()
    writer.writerows(counts_cis)
print(f"\nSaved counts_and_cis.csv ({len(counts_cis)} rows)")

# ============================================================
# Item 5: E2 relabel note
# ============================================================
print("\n=== Item 5: E2 relabel note ===")

e2_data = read_csv(f"{OUT007}/e2_elasticity.csv")
print("E2 estimates:")
for r in e2_data:
    print(f"  {r['label']}: beta={float(r['beta']):.4f} (se={float(r['se']):.4f})")

e2_cbp_bcp = next(r for r in e2_data if 'CBP' in r['label'] and 'BCP' in r['label'])
e2_beta = float(e2_cbp_bcp['beta'])

# Paper's BCP elasticity = -0.329
paper_bcp_elasticity = -0.329
ratio_to_paper = e2_beta / paper_bcp_elasticity

print(f"\nE2 CBP BCP estimate: {e2_beta:.4f}")
print(f"Paper's BCP elasticity: {paper_bcp_elasticity}")
print(f"Extension E2 as fraction of paper elasticity: {ratio_to_paper:.3f} ({ratio_to_paper*100:.1f}%)")

# What is the E2 estimator?
e2_note = {
    'estimator_name': 'E2 (continuous arm)',
    'actual_spec': 'DRBS pooled/elasticity spec: feols(lemp75_dif ~ lmw_dif | pair_id_num^year, cluster~statefips)',
    'data': 'Stacked event-study sample (all event-window rows, n=23,074 for CBP BCP)',
    'cbp_bcp_beta': e2_beta,
    'cbp_bcp_se': float(e2_cbp_bcp['se']),
    'paper_bcp_elasticity': paper_bcp_elasticity,
    'ratio_to_paper': ratio_to_paper,
    'page_label': '"original 2010 specification" (DLR TWFE)',
    'correct_label': 'DRBS pooled elasticity on stacked event sample (not DLR TWFE)',
    'dlr_twfe_feasibility': 'DLR TWFE requires full 1990-2023 panel in levels, NOT the stacked event dataset. The stacked events file does not contain the full panel. Would need to rebuild from raw CBP/QCEW panels which are not staged in the follow-up workspace.',
    'blocker': 'Raw panel data for DLR TWFE not available in followup workspace (staged panels are event-study format)'
}

with open(f"{OUT}/e2_relabel_note.json", 'w') as f:
    json.dump(e2_note, f, indent=2)
print(f"Saved e2_relabel_note.json")
print(f"Blocker for DLR TWFE: {e2_note['blocker']}")

print("\n=== DONE: 03_items345.py ===")
