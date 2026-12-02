# Residuals: 001b — the long-horizon margin (h=6–8) and the two declared blockers

Study 001-001-living-update completed all 32 grid cells at h=0–5 and declared three
blockers in its findings (§Item 6). This study closes exactly those. Reuse 001's panels,
event lists and code verbatim (`followup/001-001-living-update/workspace/`); recompute
nothing already delivered.

Framing rules (binding): same as spec-001 (symmetric treatment, weight profiles beside
every pooled number, numbers not verdict language, `remaining` truthful).

## Items

1. **h=6–8 where supported**: re-run event detection with n_leads=8 (001's blocker:
   only 5 lead indicators constructed), re-check the endy-based exclusion rules, and
   compute h=6–8 for every grid cell whose event-list max-supported-horizon permits;
   output grid_results_h68.csv (same schema as 001's grid_results.csv, one row per
   cell×horizon actually supported, plus a row per unsupported cell×horizon with the
   blocker) and refreshed pooled rows (grid_pooled_summary_h08.csv, 32 rows, pooled over
   the full supported range, weight profiles included). Update the four headline-cell
   figures to the extended horizon (explicit y-limits).
2. **MSCZ J-flag rule**: implement a defensible aggregation (a czone-state cell is
   J-contaminated if any member county-cell is J-flagged; report share of cells dropped)
   OR document precisely why no defensible rule exists; either way one CSV and three
   sentences, not silence.
3. **MSCZ weight decomposition**: state the method actually used for MSCZ rows in 001's
   weight_decompositions.csv inside the CSV header or a companion note, so no consumer
   mistakes county-level weights for czone-level ones.
4. `remaining` truthful; every 001 deliverable untouched.

## Deliverables

results/: grid_results_h68.csv; grid_pooled_summary_h08.csv; the J-flag CSV + note;
the weight-method note; updated headline figures; findings.md; report.md;
result_card.json (001 stays authoritative for h=0–5; this card covers the residuals).

## Rules

Foreground only; NO fetches (everything in 001's workspace and shared-data);
`--timeout 14400`. Continuation: 001b-horizons-cont.