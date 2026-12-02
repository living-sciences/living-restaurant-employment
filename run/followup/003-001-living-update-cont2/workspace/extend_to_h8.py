#!/usr/bin/env python3 -I
"""
Extend CBP and QCEW event datasets to include h=6, 7, 8 (dif10, dif11, dif12).
Uses year-based lookup (not row-shift) to correctly handle gap years.
F6 for (pair, t) = lemp75 at (pair, t+6) in the same event dataset.
Reads existing event datasets (from session 001), adds extended difs, writes to workspace/data/.
"""
import pandas as pd
import numpy as np
import os

PREV   = "/workspace/eval/followup/001-001-living-update/results"
OUT    = "/workspace/eval/followup/003-001-living-update-cont2/workspace/data"
os.makedirs(OUT, exist_ok=True)

GAP_YEARS = {1990, 1991, 1996, 1997, 2007, 2008, 2009}

def extend_event_dataset(fname, unit_col, endy, out_fname):
    df = pd.read_csv(os.path.join(PREV, fname), low_memory=False)
    print(f"\n{fname}: {len(df)} rows, years {df['year'].min()}-{df['year'].max()}")

    # Build lookup tables for year-based joins
    # For each variable v and lead n, F_n for (unit, year) = v at (unit, year+n)
    for v in ['lemp75', 'lmw', 'lepop75']:
        if v not in df.columns:
            continue
        # Build a lookup: (unit, year) -> value
        lookup = df[[unit_col, 'year', v]].copy()
        for n in [6, 7, 8]:
            # Create join key: year_lookup = year + n
            df_join = lookup.rename(columns={v: f'{v}_F{n}', 'year': 'year_key'})
            df['year_key'] = df['year'] + n
            df = df.merge(df_join[[unit_col, 'year_key', f'{v}_F{n}']],
                          on=[unit_col, 'year_key'], how='left')
        df = df.drop(columns=['year_key'], errors='ignore')

    # Compute dif10, dif11, dif12 as F(k) - L1
    for v in ['lemp75', 'lmw', 'lepop75']:
        if f'{v}_L1' not in df.columns:
            continue
        if f'{v}_F6' in df.columns:
            df[f'{v}_dif10'] = df[f'{v}_F6'] - df[f'{v}_L1']
        if f'{v}_F7' in df.columns:
            df[f'{v}_dif11'] = df[f'{v}_F7'] - df[f'{v}_L1']
        if f'{v}_F8' in df.columns:
            df[f'{v}_dif12'] = df[f'{v}_F8'] - df[f'{v}_L1']

    # Apply NA masks based on epoch-boundary rules (following existing dif9 pattern):
    # dif9  NA: c(1992:1995, 2002:2006, seq(endy-4, endy))  [existing, for reference]
    # dif10 NA: c(1992:1995, 2001:2006, seq(endy-5, endy))
    # dif11 NA: c(1992:1995, 2000:2006, seq(endy-6, endy))
    # dif12 NA: c(1992:1995, 1999:2006, seq(endy-7, endy))
    # Also: gap years are always NA (lemp75 at gap years already NA in joined values)
    na_masks = {
        'dif10': (set(range(1992, 1996)) |
                  set(range(2001, 2007)) |
                  set(range(endy - 5, endy + 1))),
        'dif11': (set(range(1992, 1996)) |
                  set(range(2000, 2007)) |
                  set(range(endy - 6, endy + 1))),
        'dif12': (set(range(1992, 1996)) |
                  set(range(1999, 2007)) |
                  set(range(endy - 7, endy + 1))),
    }
    for suffix, na_set in na_masks.items():
        na_set_full = na_set | GAP_YEARS
        for v in ['lemp75', 'lmw', 'lepop75']:
            col = f'{v}_{suffix}'
            if col in df.columns:
                df.loc[df['year'].isin(na_set_full), col] = np.nan

    # Consistency: dif12 → dif11 → dif10 monotone availability
    for v in ['lemp75', 'lmw', 'lepop75']:
        if f'{v}_dif10' in df.columns and f'{v}_dif11' in df.columns:
            df.loc[df[f'{v}_dif10'].isna(), f'{v}_dif11'] = np.nan
        if f'{v}_dif11' in df.columns and f'{v}_dif12' in df.columns:
            df.loc[df[f'{v}_dif11'].isna(), f'{v}_dif12'] = np.nan

    # Count non-null extended difs
    for suffix in ['dif10', 'dif11', 'dif12']:
        col = f'lemp75_{suffix}'
        if col in df.columns:
            cnt = df[col].notna().sum()
            ev_cnt = df.loc[df['event_combined']==1, col].notna().sum() if 'event_combined' in df.columns else 'N/A'
            print(f"  lemp75_{suffix} non-null: {cnt} (in event rows: {ev_cnt})")

    out_path = os.path.join(OUT, out_fname)
    df.to_csv(out_path, index=False)
    print(f"  Saved: {out_path}")
    return df

# CBP BCP (endy=2023)
cbp_bcp = extend_event_dataset(
    "events_cbp_bcp_2023.csv", "pair_id_county", 2023,
    "events_cbp_bcp_2023_h8.csv"
)

# CBP MSCZ (endy=2023)
cbp_mscz = extend_event_dataset(
    "events_cbp_mscz_2023.csv", "pair_id_czstate", 2023,
    "events_cbp_mscz_2023_h8.csv"
)

# QCEW BCP (endy=2025)
qcew_bcp = extend_event_dataset(
    "events_qcew_bcp_2025.csv", "pair_id_county", 2025,
    "events_qcew_bcp_2025_h8.csv"
)

# QCEW MSCZ (endy=2025)
qcew_mscz = extend_event_dataset(
    "events_qcew_mscz_2025.csv", "pair_id_czstate", 2025,
    "events_qcew_mscz_2025_h8.csv"
)

# Update event lists with max_supported_horizon
print("\nUpdating event lists with max_supported_horizon...")

RES = "/workspace/eval/followup/003-001-living-update-cont2/results"

def add_max_horizon(ev_list_csv, event_df, out_csv):
    evlist = pd.read_csv(os.path.join(PREV, ev_list_csv))
    ev_rows = event_df[event_df['event_combined'] == 1].copy() if 'event_combined' in event_df.columns else event_df

    max_h = []
    for _, row in evlist.iterrows():
        mask = (ev_rows['year'] == int(row['year'])) & (ev_rows['statefips'] == int(row['statefips']))
        if not mask.any():
            max_h.append(5)
            continue
        h = 5
        for col_sfx, hval in [('lemp75_dif12', 8), ('lemp75_dif11', 7), ('lemp75_dif10', 6)]:
            if col_sfx in ev_rows.columns and ev_rows.loc[mask, col_sfx].notna().any():
                h = hval
                break
        max_h.append(h)

    evlist['max_supported_horizon'] = max_h
    out_path = os.path.join(RES, out_csv)
    evlist.to_csv(out_path, index=False)
    print(f"  Saved event list: {out_path}")
    dist = pd.Series(max_h).value_counts().sort_index().to_dict()
    print(f"  max_horizon distribution: {dist}")

add_max_horizon("event_list_cbp_2023.csv", cbp_bcp,  "event_list_cbp_2023.csv")
add_max_horizon("event_list_qcew_2025.csv", qcew_bcp, "event_list_qcew_2025.csv")

print("\nDone.")
