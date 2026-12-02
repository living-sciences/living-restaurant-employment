#!/usr/bin/env python3 -I
"""
Item 2b: Within-pair gap test (corrected)
Test whether imputed-vs-published gap differs within border pairs by treatment side.
Treatment side = state with MW increase (identified via min wage differential).
"""
import pandas as pd
import numpy as np
from scipy import stats
import os

PREV006 = "/workspace/eval/followup/006-002-gate-conformance/results"
PREV007 = "/workspace/eval/followup/007-002b-residuals/results"
OUT     = "/workspace/eval/followup/008-003-referee-cont1/results"

# Load county gaps
county_gaps = pd.read_csv(os.path.join(OUT, "splice_gap_county.csv"))
county_gaps_map = dict(zip(county_gaps['county'], county_gaps['gap_mean']))

# Load CBP BCP events
events = pd.read_csv(os.path.join(PREV007, "events_cbp_bcp_2023.csv"))

# Get unique pairs with their two counties (from countypair_id format "COUNTY1-COUNTY2")
pair_counties = events[['countypair_id','county','statefips']].drop_duplicates(subset=['countypair_id','county'])
print(f"Unique pair-county rows: {len(pair_counties)}")

# Parse countypair_id to get side A and side B counties
def parse_pair(cid):
    parts = str(cid).split('-')
    if len(parts) == 2:
        return int(parts[0]), int(parts[1])
    return None, None

# Build pair structure: each pair has one "side A" county (left in string) and one "side B" (right)
unique_pairs = events['countypair_id'].unique()
pair_df = pd.DataFrame({'countypair_id': unique_pairs})
pair_df['county_a'] = pair_df['countypair_id'].apply(lambda x: parse_pair(x)[0])
pair_df['county_b'] = pair_df['countypair_id'].apply(lambda x: parse_pair(x)[1])

# Map gaps
pair_df['gap_a'] = pair_df['county_a'].map(county_gaps_map)
pair_df['gap_b'] = pair_df['county_b'].map(county_gaps_map)

# Pairs where both have gap
both_gap = pair_df.dropna(subset=['gap_a','gap_b'])
print(f"\nPairs where BOTH counties have gap data: {len(both_gap)} of {len(pair_df)}")

if len(both_gap) > 0:
    both_gap = both_gap.copy()
    both_gap['within_pair_diff'] = both_gap['gap_a'] - both_gap['gap_b']

    t_stat, p_val = stats.ttest_1samp(both_gap['within_pair_diff'], 0)
    mean_diff = both_gap['within_pair_diff'].mean()
    se_diff   = both_gap['within_pair_diff'].std() / np.sqrt(len(both_gap))

    print(f"\nWithin-pair gap difference (side A - side B):")
    print(f"  N pairs: {len(both_gap)}")
    print(f"  Mean gap (side A): {both_gap['gap_a'].mean():.4f}")
    print(f"  Mean gap (side B): {both_gap['gap_b'].mean():.4f}")
    print(f"  Mean within-pair diff: {mean_diff:.4f} (SE: {se_diff:.4f})")
    print(f"  t-stat: {t_stat:.3f}, p-value: {p_val:.4f}")

    # Now: identify treatment side using events
    # For each pair, the treatment side = the county in the state that raised MW
    # At each event, one state has mw_inc=1 (the event state)
    # The treated COUNTY is the one in that state
    # statea and stateb in the events file; statefips per row identifies county's state

    # Identify which SIDE of the pair is treated per event
    events_e = events[events['event_combined']==1].copy()
    events_e = events_e[['countypair_id','year','county','statefips','statea','stateb','mw','lmw']].drop_duplicates()

    # For each event, the treated side is the county whose STATE has the higher MW
    # = the county with the event (the state that just raised MW above neighbor)
    # We know event_combined=1 marks the year of MW increase per pair
    # The events file has one row per EVENT pair per EVENT year
    # In this stacked dataset, the "treated" county is the one in the state that raised MW
    # We can identify it by: statea = treated state, stateb = control state
    # OR: for the pair "COUNTY_A - COUNTY_B", county A is in statea, county B in stateb

    # From the data: statea and stateb. The treated side is determined by which state has
    # a higher MW at the event year. Let's use statea vs stateb:
    # If county is in statea => side A
    # county A = int(countypair_id.split('-')[0]) is in statea typically

    # Check: for the first few events, verify statea matches county_a
    sample_check = events_e.head(5)
    for _, r in sample_check.iterrows():
        ca = parse_pair(r['countypair_id'])[0]
        cb = parse_pair(r['countypair_id'])[1]
        print(f"\nEvent pair {r['countypair_id']}, year={r['year']}: county={r['county']}, "
              f"statea={r['statea']}, stateb={r['stateb']}, statefips={r['statefips']}")
        print(f"  Parsed: county_a={ca}, county_b={cb}")

    # Determine which county is in higher-MW state per event
    # For each event-pair, find both counties' state fips
    pair_states = pair_counties.groupby('countypair_id').apply(
        lambda g: pd.Series({'counties': g['county'].tolist(), 'states': g['statefips'].tolist()})
    ).reset_index()

    # Merge event data with pair states to get treatment side
    # For each event (event_combined=1), the event county's state has the MW increase
    event_pairs = events[events['event_combined']==1][['countypair_id','year','county','statefips']].drop_duplicates(
        subset=['countypair_id','year'])

    print(f"\nTotal events (unique pair-years): {len(event_pairs)}")

    # For each event pair, identify which side (A or B) is treated
    event_pairs = event_pairs.copy()
    event_pairs['county_a'] = event_pairs['countypair_id'].apply(lambda x: parse_pair(x)[0])
    event_pairs['county_b'] = event_pairs['countypair_id'].apply(lambda x: parse_pair(x)[1])

    # The event county is the treated county (it's the one in the state raising MW)
    # Actually event_combined=1 marks the event year for the treated pair
    # but doesn't distinguish which side is treated within the pair
    #
    # Let's identify treatment from: in border pairs, statea is typically the first state (lower FIPS)
    # and the treatment is based on which state's MW is higher at the event
    # We can check the MW differential from the events data

    # For each pair × year where event=1, find the row with the HIGHER MW side
    events_full_yr = events[events['event_combined']==1][
        ['countypair_id','year','county','statefips','mw','lmw','statea','stateb']
    ].copy()

    # In the BCP event data, every countypair_id has the same event in both rows
    # (one row per county per event year), so we need both sides at the same event year
    # Let's get both sides for each event:
    event_pair_sides = events_full_yr.groupby(['countypair_id','year']).apply(
        lambda g: pd.Series({
            'county_hi': g.loc[g['mw'].idxmax()]['county'] if g['mw'].nunique() > 1 else g.iloc[0]['county'],
            'county_lo': g.loc[g['mw'].idxmin()]['county'] if g['mw'].nunique() > 1 else g.iloc[1]['county'] if len(g)>1 else None,
            'mw_hi': g['mw'].max(),
            'mw_lo': g['mw'].min(),
            'mw_diff': g['mw'].max() - g['mw'].min()
        })
    ).reset_index()

    print(f"\nEvent pairs with both sides: {len(event_pair_sides)}")
    print(f"  Pairs with MW differential >0: {(event_pair_sides['mw_diff']>0).sum()}")
    print(f"  Pairs with MW differential =0: {(event_pair_sides['mw_diff']==0).sum()}")

    # For pairs where MW differs between sides:
    has_diff = event_pair_sides[event_pair_sides['mw_diff'] > 0].copy()
    has_diff['gap_hi'] = has_diff['county_hi'].map(county_gaps_map)
    has_diff['gap_lo'] = has_diff['county_lo'].map(county_gaps_map)
    has_diff_valid = has_diff.dropna(subset=['gap_hi','gap_lo'])

    print(f"\n  Events with MW diff AND both counties having gap: {len(has_diff_valid)}")

    if len(has_diff_valid) > 0:
        has_diff_valid = has_diff_valid.copy()
        has_diff_valid['gap_diff_hi_minus_lo'] = has_diff_valid['gap_hi'] - has_diff_valid['gap_lo']

        t2, p2 = stats.ttest_1samp(has_diff_valid['gap_diff_hi_minus_lo'], 0)
        m2 = has_diff_valid['gap_diff_hi_minus_lo'].mean()
        se2 = has_diff_valid['gap_diff_hi_minus_lo'].std() / np.sqrt(len(has_diff_valid))

        print(f"\n  Within-pair gap: HIGH-MW side vs LOW-MW side:")
        print(f"    Mean gap (high-MW side): {has_diff_valid['gap_hi'].mean():.4f}")
        print(f"    Mean gap (low-MW side):  {has_diff_valid['gap_lo'].mean():.4f}")
        print(f"    Mean diff (hi - lo): {m2:.4f} (SE: {se2:.4f})")
        print(f"    t={t2:.3f}, p={p2:.4f}")
        if p2 < 0.05:
            verdict2 = "SIGNIFICANT: gap is larger on the high-MW side — splice confound present"
        else:
            verdict2 = "Not significant: gap not systematically different by MW side"
        print(f"    VERDICT: {verdict2}")

        # Save final result
        result = pd.DataFrame({
            'n_pairs_tested': [len(has_diff_valid)],
            'gap_treated_highMW_mean': [has_diff_valid['gap_hi'].mean()],
            'gap_control_lowMW_mean': [has_diff_valid['gap_lo'].mean()],
            'within_pair_diff_mean': [m2],
            'within_pair_diff_se': [se2],
            't_stat': [t2],
            'p_value': [p2],
            'ci95_lo': [m2 - 1.96*se2],
            'ci95_hi': [m2 + 1.96*se2],
            'verdict': [verdict2],
            'note': ['gap = lemp75_pub - lemp75 (published minus imputed); positive gap means pub > imputed']
        })
        result.to_csv(os.path.join(OUT, "splice_gap_withinpair.csv"), index=False, mode='w')
        print("Saved splice_gap_withinpair.csv (overwritten)")
    else:
        # Save structural result
        both_gap['within_pair_diff'] = both_gap['gap_a'] - both_gap['gap_b']
        t0, p0 = stats.ttest_1samp(both_gap['within_pair_diff'], 0)
        m0 = both_gap['within_pair_diff'].mean()
        se0 = both_gap['within_pair_diff'].std() / np.sqrt(len(both_gap))
        result = pd.DataFrame({
            'n_pairs_tested': [len(both_gap)],
            'within_pair_diff_mean': [m0],
            'within_pair_diff_se': [se0],
            't_stat': [t0],
            'p_value': [p0],
            'verdict': [f"{'SIGNIFICANT' if p0<0.05 else 'Not significant'}: side-A vs side-B gap difference (undirected)"],
            'note': ['Could not distinguish treatment vs control side; pairs with MW=0 diff excluded; using side-A vs side-B structure']
        })
        result.to_csv(os.path.join(OUT, "splice_gap_withinpair.csv"), index=False, mode='w')
        print(f"Within-pair diff (undirected): {m0:.4f}, SE={se0:.4f}, t={t0:.3f}, p={p0:.4f}")

print("\nDone: 02b_splice_withinpair.py")
