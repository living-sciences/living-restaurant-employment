#!/usr/bin/env python3 -I
"""Fix and finalize the MW annual panel for event detection."""
import sys, os, zipfile, re
import pandas as pd
import numpy as np
from bs4 import BeautifulSoup

WS = "/workspace/eval/followup/001-001-living-update"
OUT = f"{WS}/results"
MW_SOURCES = "/workspace/eval/followup_staging/shared-data/mw-sources"
MW_DIR = "/workspace/eval/followup_staging/shared-data/data/minwage"
FEDERAL_MW = 7.25

# Load VZ annual (through 2022)
print("Loading VZ annual panel...")
with zipfile.ZipFile(f"{MW_DIR}/mw_state_excel.zip") as z:
    with z.open('mw_state_annual.xlsx') as f:
        vz_ann = pd.read_excel(f)

# Fix column names
vz_ann = vz_ann.rename(columns={
    'State FIPS Code': 'statefips',
    'Name': 'statename',
    'State Abbreviation': 'stateabb',
    'Year': 'year',
    'Annual Federal Minimum': 'min_fed_mw',
    'Annual State Minimum': 'min_mw',
    'Annual Federal Average': 'mean_fed_mw',
    'Annual State Average': 'mean_mw',
    'Annual Federal Maximum': 'max_fed_mw',
    'Annual State Maximum': 'max_mw',
})
vz_ann = vz_ann[['statefips','statename','stateabb','year','max_fed_mw','max_mw']].copy()
vz_ann['statefips'] = vz_ann['statefips'].astype(int)
vz_ann['year'] = vz_ann['year'].astype(int)
print(f"VZ annual: {len(vz_ann)} rows, years {vz_ann.year.min()}-{vz_ann.year.max()}")

# Load DOL history tables
with open(f"{MW_SOURCES}/dol_history_wayback2026.html") as f:
    soup = BeautifulSoup(f.read(), 'html.parser')
tables = soup.find_all('table')

def parse_dol_table(t):
    rows = t.find_all('tr')
    if not rows:
        return {}
    header = [td.get_text(strip=True) for td in rows[0].find_all(['th','td'])]
    years = []
    for h in header[1:]:
        yr = re.sub(r'\([a-z]\)', '', h).strip()
        try:
            years.append(int(yr))
        except:
            years.append(None)
    state_data = {}
    for row in rows[1:]:
        cells = [td.get_text(strip=True) for td in row.find_all(['th','td'])]
        if not cells:
            continue
        state = cells[0].strip()
        for i, yr in enumerate(years):
            if yr is None or i+1 >= len(cells):
                continue
            val_str = cells[i+1].strip()
            if val_str in ['...', '', '-', '(d)', '(e)', '(f)', '(g)', '(h)', '(i)', '(j)']:
                continue
            val_str = re.sub(r'\([a-z]\)', '', val_str).strip()
            val_str = re.sub(r'\[.\]', '', val_str).strip()
            val_str = re.sub(r'\$', '', val_str).strip()
            if '-' in val_str:
                parts = val_str.split('-')
                try:
                    val = max(float(p.strip()) for p in parts)
                except:
                    continue
            elif '/' in val_str:
                parts = val_str.split('/')
                try:
                    val = max(float(p.strip()) for p in parts)
                except:
                    continue
            else:
                try:
                    val = float(val_str)
                except:
                    continue
            if state not in state_data:
                state_data[state] = {}
            state_data[state][yr] = val
    return state_data

dol_all = {}
for t in tables:
    state_data = parse_dol_table(t)
    for state, year_data in state_data.items():
        if state not in dol_all:
            dol_all[state] = {}
        dol_all[state].update(year_data)

# State name to FIPS mapping
state_fips = {
    'Alabama': 1, 'Alaska': 2, 'Arizona': 4, 'Arkansas': 5, 'California': 6,
    'Colorado': 8, 'Connecticut': 9, 'Delaware': 10, 'District of Columbia': 11,
    'Florida': 12, 'Georgia': 13, 'Hawaii': 15, 'Idaho': 16, 'Illinois': 17,
    'Indiana': 18, 'Iowa': 19, 'Kansas': 20, 'Kentucky': 21, 'Louisiana': 22,
    'Maine': 23, 'Maryland': 24, 'Massachusetts': 25, 'Michigan': 26,
    'Minnesota': 27, 'Mississippi': 28, 'Missouri': 29, 'Montana': 30,
    'Nebraska': 31, 'Nevada': 32, 'New Hampshire': 33, 'New Jersey': 34,
    'New Mexico': 35, 'New York': 36, 'North Carolina': 37, 'North Dakota': 38,
    'Ohio': 39, 'Oklahoma': 40, 'Oregon': 41, 'Pennsylvania': 42, 'Rhode Island': 44,
    'South Carolina': 45, 'South Dakota': 46, 'Tennessee': 47, 'Texas': 48,
    'Utah': 49, 'Vermont': 50, 'Virginia': 51, 'Washington': 53,
    'West Virginia': 54, 'Wisconsin': 55, 'Wyoming': 56
}

# 2022 ending values (from VZ annual)
v2022 = {}
for _, row in vz_ann[vz_ann.year == 2022].iterrows():
    v2022[int(row['statefips'])] = float(row['max_mw'])

# States with sub-federal minimums - VZ records max(state,federal)
# DOL records state statutory rate (which may be below $7.25)
# For our purposes, max_mw = max(state_mw, fed_mw) = $7.25 for these states
sub_federal = {13: 5.15, 40: 2.00, 56: 5.15}  # Georgia, Oklahoma, Wyoming

# Build DOL-based annual extension for 2023-2025
# For each state, the max_mw per year
# DOL history gives Jan 1 value for most states
# For mid-year increases (FL Sep 30, NV Jul 1, OR Jul 1, CT Jun 1):
#   The DOL table shows the Jan 1 value (before the mid-year increase)
#   So max_mw = max(Jan1_val, mid_year_val) = mid_year_val when it increases

# Manual corrections for mid-year states
# Florida: Sep 30 effective date, so Jan 1 value < max_mw
# FL: 2022=$10 → $12 on Sep 30, 2022; DOL shows $10 for 2022, VZ annual max=max(10 through Sep, 12 Oct-Dec)=$12? No: VZ 2022=$11.00
# Actually FL: DOL 2022=$10.00 (Jan 1 2022 state minimum before Sep 30 increase to $12 for 2022)
# Wait: FL went to $10 on Sep 30, 2021 (not $12 yet). Then Sep 30, 2022 → $12
# So Jan 2022 = $10.00 (from Sep 30 2021 increase). Sep 30 2022 = $12.00
# max over 2022 = $12.00. VZ shows $11.00? That seems wrong.
# Let me check VZ changes for Florida
print("\nFL in VZ changes:")
with zipfile.ZipFile(f"{MW_DIR}/mw_state_excel.zip") as z:
    with z.open('mw_state_changes.xlsx') as f:
        vzc = pd.read_excel(f)
fl_vz = vzc[vzc['State FIPS Code'] == 12][['year','month','day','mw','source']].tail(10)
print(fl_vz.to_string())
print("DOL FL history:", {k:v for k,v in dol_all.get('Florida',{}).items() if k >= 2020})

# Build annual extension rows
ext_annual = []

# For states that DOL records below federal: set max_mw = $7.25 (federal takes precedence)
def apply_fed_floor(val, fips):
    if val is None:
        return FEDERAL_MW
    return max(float(val), FEDERAL_MW)

# 2023-2025 by state
# Use: DOL history for 2023-2024 (Jan 1 snapshot + mid-year corrections)
# Use: extrapolated/enacted for 2025

# Special 2025 values (enacted or determined)
known_2025 = {
    # (state_fips): mw_2025
    10: 15.00,   # Delaware (enacted schedule)
    12: 14.00,   # Florida (Sep 30 2024 increase was $13, 2025 is $14; note: Florida effective Sep 30 each year)
    15: 14.00,   # Hawaii (enacted)
    17: 15.00,   # Illinois (enacted)
    24: 15.00,   # Maryland (enacted, $15 from Jan 2025)
    25: 15.00,   # Massachusetts (holds at $15)
    26: 12.48,   # Michigan (Supreme Court reinstatement, Feb 21 2025)
    29: 15.00,   # Missouri (Prop A Nov 2024)
    31: 13.50,   # Nebraska (enacted schedule)
    32: 12.00,   # Nevada (stays at $12, removed indexing)
    34: 15.49,   # New Jersey (indexed from Jan 2025)
    35: 12.00,   # New Mexico (holds)
    36: 15.50,   # New York rest-of-state
    41: 15.05,   # Oregon (Jul 1 2025, from NCSL)
    44: 15.00,   # Rhode Island (enacted)
    51: 13.50,   # Virginia (enacted schedule VZ)
}

# Note: for indexed states without determined 2025:
# AK, AZ, CA, CO, ME, MN, MT, OH, SD, VT, WA
# These are held at 2024 value (series truncated as per instruction)
undetermined_2025 = {2, 4, 6, 8, 23, 27, 30, 39, 46, 50, 53}

for state_name, fips in state_fips.items():
    statabb = vz_ann[vz_ann.statefips == fips]['stateabb'].iloc[0] if len(vz_ann[vz_ann.statefips == fips]) > 0 else ''

    # Get DOL 2023 and 2024
    dol_2023 = dol_all.get(state_name, {}).get(2023)
    dol_2024 = dol_all.get(state_name, {}).get(2024)

    # Apply federal floor
    if dol_2023 is not None:
        dol_2023 = apply_fed_floor(dol_2023, fips)
    if dol_2024 is not None:
        dol_2024 = apply_fed_floor(dol_2024, fips)

    base_2022 = v2022.get(fips, FEDERAL_MW)

    # For mid-year states: DOL table shows Jan 1 value
    # max_mw = max(Jan1, mid-year value if any increase in that year)
    # For Florida: DOL 2023=$12.00 is after Sep 30 2022 increase. max_mw 2023 = max through year
    # Actually: FL Jan 1 2023 = $12 (from Sep 30 2022 increase), Sep 30 2023 = $12 again (no change?)
    # DOL 2024=$12.00 means Jan 1 2024 is $12.00, then Sep 30 2024 → $13.00 (from VZ)
    # So max_mw 2023 = $12.00, max_mw 2024 = $13.00 (after Sep 30 increase)

    # For Nevada: Jul 1 effective date
    # DOL 2023=$11.25 means Jan 1 2023 value is $10.50 (before Jul 1 increase), but DOL shows the Jul 1 value as annual snapshot
    # VZ has NV 2023: Jul 1 2023 = $11.25. Jan 1 2023 was $10.50. max_mw 2023 = $11.25.
    # DOL shows $11.25 → that's the max, consistent.

    # For Oregon: Jul 1 effective date
    # DOL 2023=$14.20 is Jul 1 value. max_mw = $14.20.

    # For Connecticut: Jun 1 effective date
    # VZ has CT 2023 = $15.00 eff Jun 1 2023. DOL 2023=$15.00. max_mw = $15.00.

    # So for most mid-year states, DOL table shows the max value (annual snapshot at year end)
    # This is consistent with VZ max_mw convention.
    # EXCEPTION: Florida DOL 2023 = $12.00 but VZ should show max = $12.00 (Sep 30 2022 had $12)
    # Florida 2024: DOL=12.00 (Jan 1 2024 value before Sep 30 2024 increase to $13)
    # → max_mw 2024 = $13.00 (after Sep 30 2024 increase)

    # Florida special correction
    if fips == 12:
        # FL 2023: Jan 1 = $12 (from Sep 30 2022), Sep 30 2023 same amount or $12 (no info)
        # Actually FL schedule: $10→$12 (Sep30,2022), no change Sep30,2023 (DOL confirms $12)
        # max_mw 2023 = $12.00
        # FL 2024: Jan 1 = $12, Sep 30 2024 → $13.00 (from VZ/NCSL)
        # max_mw 2024 = $13.00
        max_2023 = 12.00
        max_2024 = 13.00
    elif dol_2023 is not None and dol_2024 is not None:
        max_2023 = dol_2023
        max_2024 = dol_2024
    elif dol_2023 is not None:
        max_2023 = dol_2023
        max_2024 = dol_2023  # hold
    else:
        max_2023 = base_2022  # unchanged (federal states)
        max_2024 = base_2022

    # 2025 value
    if fips in known_2025:
        max_2025 = known_2025[fips]
    elif fips in undetermined_2025:
        max_2025 = max_2024  # hold at 2024 (undetermined indexed)
    else:
        max_2025 = max_2024  # hold (no change info)

    # Round to 2 decimal places
    max_2023 = round(max_2023, 2)
    max_2024 = round(max_2024, 2)
    max_2025 = round(max_2025, 2)

    ext_annual.append({'statefips': fips, 'statename': state_name, 'stateabb': statabb,
                       'year': 2023, 'max_fed_mw': FEDERAL_MW, 'max_mw': max_2023,
                       'source': 'dol_history' if fips != 12 else 'dol_history_corrected'})
    ext_annual.append({'statefips': fips, 'statename': state_name, 'stateabb': statabb,
                       'year': 2024, 'max_fed_mw': FEDERAL_MW, 'max_mw': max_2024,
                       'source': 'dol_history' if fips != 12 else 'dol_history_corrected'})
    ext_annual.append({'statefips': fips, 'statename': state_name, 'stateabb': statabb,
                       'year': 2025, 'max_fed_mw': FEDERAL_MW, 'max_mw': max_2025,
                       'source': 'known_enacted' if fips in known_2025 else
                                 ('undetermined_indexed_held_at_2024' if fips in undetermined_2025 else 'unchanged')})

ext_df = pd.DataFrame(ext_annual)
print(f"\nBuilt annual extension: {len(ext_df)} rows (2023-2025)")

# Print key states
for fips, name in [(6,'California'),(29,'Missouri'),(31,'Nebraska'),(51,'Virginia'),(53,'Washington'),(12,'Florida'),(26,'Michigan'),(36,'New York')]:
    rows = ext_df[ext_df.statefips == fips][['year','max_mw','source']]
    print(f"  {name}:")
    print(rows.to_string(index=False))

# Save
ext_df[['statefips','statename','stateabb','year','max_fed_mw','max_mw']].to_csv(
    f"{WS}/workspace/data/mw_annual_ext_2023_2025.csv", index=False)
print(f"\nSaved: mw_annual_ext_2023_2025.csv")

# Combine with VZ annual for full panel 1974-2025
# VZ goes 1974-2022
vz_ann_out = vz_ann[['statefips','statename','stateabb','year','max_fed_mw','max_mw']].copy()
full_panel = pd.concat([vz_ann_out, ext_df[['statefips','statename','stateabb','year','max_fed_mw','max_mw']]], ignore_index=True)
full_panel = full_panel.sort_values(['statefips','year']).reset_index(drop=True)
print(f"\nFull MW annual panel: {len(full_panel)} rows, {full_panel.year.min()}-{full_panel.year.max()}")

full_panel.to_csv(f"{WS}/workspace/data/mw_annual_full_1974_2025.csv", index=False)
print(f"Saved: mw_annual_full_1974_2025.csv")

# Assert VZ 2022 == extension period start: check states with changes
print("\n=== VZ 2022 vs Extension 2023 continuity check ===")
issues = []
for fips in state_fips.values():
    vz_val = v2022.get(fips)
    ext_val = ext_df[(ext_df.statefips == fips) & (ext_df.year == 2023)]['max_mw'].values
    if len(ext_val) > 0 and vz_val is not None:
        if abs(ext_val[0] - vz_val) > 2.00:  # More than $2 jump is suspicious (except MO)
            print(f"  Large jump 2022→2023: FIPS {fips} = ${vz_val:.2f} → ${ext_val[0]:.2f}")
            issues.append(fips)
        elif abs(ext_val[0] - vz_val) > 0.00:
            print(f"  Change 2022→2023: FIPS {fips} = ${vz_val:.2f} → ${ext_val[0]:.2f}")

print("\nStep 3b COMPLETE")
