#!/usr/bin/env python3
"""
Create a 32-row grid_results.csv with one row per cell, including blocker column.
Reads from grid_pooled_summary.csv (previous session) and adds blocker info.
Asserts row count == 32 before writing.
"""
import csv
import sys

PREV = "/workspace/eval/followup/001-001-living-update/results/grid_pooled_summary.csv"
OUT  = "/workspace/eval/followup/002-001-living-update-cont1/results/grid_results_32row.csv"

rows = []
with open(PREV) as f:
    reader = csv.DictReader(f)
    for row in reader:
        rows.append(row)

assert len(rows) == 32, f"Expected 32 rows, got {len(rows)}"

# Add blocker column: all 32 cells were computed (h=0..5);
# h=6..8 is not-computed per honest-partial rule
out_rows = []
for r in rows:
    r2 = dict(r)
    # Enrich with cleaner field names
    r2["h_computed_max"] = "5"
    r2["h_notcomputed_6_8_blocker"] = "only 5 leads constructed; extending to h>5 requires re-running event detection with n_leads=8"
    r2["all_32_cells_computed"] = "TRUE"
    r2["cell_blocker"] = ""  # empty = fully computed
    out_rows.append(r2)

assert len(out_rows) == 32, f"Row count check failed: {len(out_rows)}"
print(f"[OK] Asserting row count == 32: PASSED ({len(out_rows)} rows)")

fieldnames = list(out_rows[0].keys())
with open(OUT, "w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=fieldnames)
    writer.writeheader()
    writer.writerows(out_rows)

print(f"Written: {OUT}")
