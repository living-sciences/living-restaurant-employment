#!/usr/bin/env python3 -I
"""
Common-pairs restriction: identify border county pairs that appear in BOTH
CBP-2023 and QCEW-2025 BCP event datasets. Report statistics and save
filtered event datasets for the common-pairs LP-DiD variant.
Also does the same for MSCZ (czstate pairs common to both datasets).
"""
import pandas as pd
import numpy as np
import os

PREV   = "/workspace/eval/followup/001-001-living-update/results"
OUT    = "/workspace/eval/followup/003-001-living-update-cont2/results"
DATA   = "/workspace/eval/followup/003-001-living-update-cont2/workspace/data"
os.makedirs(DATA, exist_ok=True)

# ---- BCP: common pair_id_county ----
cbp_bcp  = pd.read_csv(os.path.join(PREV, "events_cbp_bcp_2023.csv"), low_memory=False)
qcew_bcp = pd.read_csv(os.path.join(PREV, "events_qcew_bcp_2025.csv"), low_memory=False)

cbp_pairs  = set(cbp_bcp['pair_id_county'].dropna().astype(int))
qcew_pairs = set(qcew_bcp['pair_id_county'].dropna().astype(int))
common_bcp = cbp_pairs & qcew_pairs

print("=== BCP Common Pairs ===")
print(f"CBP BCP unique pairs: {len(cbp_pairs)}")
print(f"QCEW BCP unique pairs: {len(qcew_pairs)}")
print(f"Common pairs: {len(common_bcp)}")
print(f"CBP-only pairs: {len(cbp_pairs - qcew_pairs)}")
print(f"QCEW-only pairs: {len(qcew_pairs - cbp_pairs)}")

# Save common pairs list
pd.DataFrame({'pair_id_county': sorted(common_bcp)}).to_csv(
    os.path.join(OUT, "common_pairs_bcp.csv"), index=False)

# Save filtered event datasets for common-pairs variant
cbp_bcp_common  = cbp_bcp[cbp_bcp['pair_id_county'].astype(int).isin(common_bcp)]
qcew_bcp_common = qcew_bcp[qcew_bcp['pair_id_county'].astype(int).isin(common_bcp)]

cbp_bcp_common.to_csv(os.path.join(DATA, "events_cbp_bcp_2023_common.csv"), index=False)
qcew_bcp_common.to_csv(os.path.join(DATA, "events_qcew_bcp_2025_common.csv"), index=False)

print(f"CBP BCP rows (common pairs): {len(cbp_bcp_common)}")
print(f"QCEW BCP rows (common pairs): {len(qcew_bcp_common)}")

# ---- MSCZ: common pair_id_czstate ----
cbp_mscz  = pd.read_csv(os.path.join(PREV, "events_cbp_mscz_2023.csv"), low_memory=False)
qcew_mscz = pd.read_csv(os.path.join(PREV, "events_qcew_mscz_2025.csv"), low_memory=False)

cbp_mscz_pairs  = set(cbp_mscz['pair_id_czstate'].dropna().astype(float))
qcew_mscz_pairs = set(qcew_mscz['pair_id_czstate'].dropna().astype(float))
common_mscz     = cbp_mscz_pairs & qcew_mscz_pairs

print("\n=== MSCZ Common Pairs ===")
print(f"CBP MSCZ unique pairs: {len(cbp_mscz_pairs)}")
print(f"QCEW MSCZ unique pairs: {len(qcew_mscz_pairs)}")
print(f"Common pairs: {len(common_mscz)}")

cbp_mscz_common  = cbp_mscz[cbp_mscz['pair_id_czstate'].astype(float).isin(common_mscz)]
qcew_mscz_common = qcew_mscz[qcew_mscz['pair_id_czstate'].astype(float).isin(common_mscz)]

cbp_mscz_common.to_csv(os.path.join(DATA, "events_cbp_mscz_2023_common.csv"), index=False)
qcew_mscz_common.to_csv(os.path.join(DATA, "events_qcew_mscz_2025_common.csv"), index=False)

print(f"CBP MSCZ rows (common pairs): {len(cbp_mscz_common)}")
print(f"QCEW MSCZ rows (common pairs): {len(qcew_mscz_common)}")

# ---- Summary CSV ----
summary = pd.DataFrame([
    {'arm': 'BCP', 'cbp_pairs': len(cbp_pairs), 'qcew_pairs': len(qcew_pairs),
     'common_pairs': len(common_bcp), 'cbp_only': len(cbp_pairs - qcew_pairs),
     'qcew_only': len(qcew_pairs - cbp_pairs)},
    {'arm': 'MSCZ', 'cbp_pairs': len(cbp_mscz_pairs), 'qcew_pairs': len(qcew_mscz_pairs),
     'common_pairs': len(common_mscz),
     'cbp_only': len(cbp_mscz_pairs - qcew_mscz_pairs),
     'qcew_only': len(qcew_mscz_pairs - cbp_mscz_pairs)},
])
summary.to_csv(os.path.join(OUT, "common_pairs_summary.csv"), index=False)
print("\nSaved common_pairs_summary.csv")
print(summary.to_string(index=False))
