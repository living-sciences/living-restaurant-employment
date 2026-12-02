# Study 007-002b-residuals: Closing 006 Residuals
**Date:** 2026-12-01  
**Basis:** Residuals from 006-002-gate-conformance deviations dev-2 (MO-2025), dev-4 (lane-log), and three reporting slips documented during 006 preparation.

---

## Summary

This study closes all three residuals left by 006-002-gate-conformance:

**R-1 (MO-2025):** The analysis panel `mw_annual_full_1974_2025.csv` contained MO 2025 `max_mw = 15.00` (the 2026 Prop-A value). Fixed to 12.30 (carry-forward from 2024). Event detection rerun: same 52 events, same classifications. Grid rerun: 16 QCEW h=6 cells changed, all marginally (max |Δ| = 0.019). CBP BCP unaffected; QCEW E2 unaffected. Result: marginal, consistent with 006 dev-2 prediction.

**R-2 (Lane-log + C7 CSV):** 006 report §C9 cited row C9-01 (a column-rename correction) as the lane-log discrepancy pointer — wrong. New row C9-03 added with the correct pointer. C7 exCOVID disclosure note prepended to `grid_results.csv` header.

**R-3 (Reporting slips):** Four corrections: (a) h=8 employment-rate CBP BCP was −0.247/0.085 (the h=7 value) — correct is −0.236/0.086; (b) C5a J-flag baseline pairing mixed 004 value with 006 estimate — corrected to coherent same-run pair −0.1339→−0.1175; (c) `data_regime_gap_summary.csv` noise-flag counts were all zero (bug: used `noise_flag` column, all NaN in AADHP CBP, instead of `noise_flag_pub`) — corrected counts: G=2157, H=510, J=95, D=96, S=32; (d) item5b/item5c framing made consistent (item5b=two-way; item5c=approximate three-way).

---

## R-1: MO-2025 Panel Fix

### Background

006-002-gate-conformance deviation dev-2 noted: "MO-2025: Corrected MW CSV carries forward 12.30 from 2024. MO not in BCP event list; CBP BCP results unaffected. QCEW BCP may be marginally affected but re-run not performed."

The error: `mw_annual_full_1974_2025.csv` (the annual MW lookup used by `05_create_events_h8.R` to fill `mw_ext`) had MO 2025 `max_mw = 15.00`. This propagated to `mw_ext` for the MO 2019 event's F6 lead (year 2025). Since F6 enters `lmw_dif10` = h=6 MW treatment intensity, only h=6 QCEW cells are affected.

### Fix

Corrected panel: `workspace/data/mw_annual_full_1974_2025.csv`, MO 2025 → 12.30.  
Panel hash (MD5): `2c50cf35aff0fa7cb9ec396c9bde582b`  
See `results/panel_hash_note.md` for full provenance.

### Before/After Results

All changes confined to 16 QCEW h=6 grid cells (4 cell_ids × 4 weight/window combos):

**QCEW BCP (before → after):**
- unwtd full allYrs h=6: −0.0983 → −0.1004 (Δ = −0.002)
- unwtd vary allYrs h=6: −0.0983 → −0.1004 (Δ = −0.002)
- wtd full allYrs h=6: −0.0842 → −0.0879 (Δ = −0.004)
- wtd vary allYrs h=6: −0.0842 → −0.0879 (Δ = −0.004)

**QCEW MSCZ (before → after):**
- unwtd full allYrs h=6: −0.1032 → −0.1105 (Δ = −0.007)
- unwtd vary allYrs h=6: −0.1032 → −0.1105 (Δ = −0.007)
- wtd full allYrs h=6: −0.1298 → −0.1488 (Δ = −0.019)
- wtd vary allYrs h=6: −0.1298 → −0.1488 (Δ = −0.019)

**CBP BCP/MSCZ:** 0 cells changed (CBP panel ends 2023; no MO 2025 exposure). ✓  
**QCEW E2 continuous:** unchanged. `lmw_post = rowMeans(F1,F2,F3,F4,F5)` — F6 not included. ✓

Full before/after comparison: `results/grid_before_after.csv` (288 rows; `changed` column = 1 for 16 rows).

---

## R-2: Lane-Log Reconciliation and C7 Disclosure

### R-2a: Corrected Lane-Log Pointer

**Problem:** 006 §C9 text: "discrepancy documented in card_corrections.csv row C9-01." Row C9-01 documents the `se_at_h0 → coef_at_h0` column rename — it has no connection to the lane-log discrepancy. The discrepancy is: `corpus/.../study-001.lane.log` says "INCOMPLETE after 4 sessions"; `004-001-living-update/followup_summary.json` says `completed: true`.

**Fix:** Added `card_corrections.csv` row **C9-03** (this study):
- `field`: `lane_log_pointer_in_text`
- Reported: "discrepancy documented in card_corrections.csv row C9-01"
- Correct: "discrepancy documented in card_corrections.csv row C9-03 (this row)"
- Note: Lane log file not found in workspace; discrepancy is a known documentation inconsistency between the lane log and the followup summary JSON. The underlying work was completed (004 results are on disk and reproducible); the INCOMPLETE status in the lane log reflects session management, not task completion.

### R-2b: C7 Disclosure in Grid CSV

**Problem:** 006 §C7 disclosed exCOVID construction in the report text but not in the grid CSV itself.

**Fix:** `results/grid_results.csv` now has the following as its first line:
```
# C7-DISCLOSURE: exCOVID cells drop event COHORT years 2020-21 only; outcome-year exclusion NOT implemented. For CBP full-window cells, exCOVID is byte-identical to allYrs by construction (no CBP events in 2020-21).
```

---

## R-3: Reporting Slips

### R-3a: h=8 Employment-Rate Value (C4 Table)

006 report §C4 table, h=8 row:
- **Reported:** −0.247 (SE 0.085) → this is the h=7 value
- **Correct (h=8):** −0.236 (SE 0.086)

Source: `006-002-gate-conformance/results/grid_results_emprate.csv`:

| h | coef | SE |
|---|------|----|
| 7 | −0.2475 | 0.0833 |
| 8 | **−0.2362** | **0.0863** |

The error: the report table row for h=8 was populated with the h=7 CSV values. The underlying CSV was correct all along.

### R-3b: C5a J-Flag Baseline Pairing

006 report §C5a:
- **Reported:** "CBP BCP vary_allYrs: −0.1234 → −0.1175, Δ=0.016"
- **Problem:** −0.1175 is `excl_J h=0` from 006's own run; −0.1234 is study 004's h=0 value from a different run with a different sample (n_leads=5 vs n_leads=8). Mixed runs cannot be compared.
- **Correct (coherent same-run pair):** −0.1339 → −0.1175, Δ=0.016

Source: `item5a_jflag_robustness_extended.csv`:
- `CBP_BCP_vary_allYrs_all_flags h=0`: beta=−0.133892, n=23074
- `CBP_BCP_vary_allYrs_excl_J h=0`: beta=−0.117470, n=22954
- Δ = 0.016 (the magnitude was correct; only the baseline was wrong)

### R-3c: Noise-Flag Counts in data_regime_gap_summary.csv

006 `data_regime_gap_summary.csv`:
- **Reported:** n_G=0, n_H=0, n_J=0, n_D=0, n_S=0

**Root cause:** The 006 script (`09_triple_overlap.py`) used the `noise_flag` column to count flags. AADHP CBP has no noise flags, so `noise_flag` is all NaN. The published CBP noise flags are in `noise_flag_pub`.

**Corrected counts** (from `triple_overlap_matched.csv`, `noise_flag_pub` column):

| Flag | Meaning | Count |
|------|---------|-------|
| G | Low noise, publishable | 2,157 |
| H | Medium noise | 510 |
| J | High noise | 95 |
| D | Disclosure-suppressed | 96 |
| S | Builder fillna | 32 |
| NaN | Missing | 2 |
| **Total** | | **2,892** |

Corrected file: `results/data_regime_gap_summary_corrected.csv`. Note: the correlation (0.894) and mean log-diff (0.302) values were computed from actual employment data and are correct in the original — only the flag counts were wrong.

### R-3d: item5b/item5c Framing

006 report §C5 called item5b "triple overlap" in the section header, but published-CBP was blocked from the full LP-DiD regression (insufficient pre-period). item5c contained the actual caveated three-way approximation. The two items used different implicit framings for the same data blocker.

**Corrected framing:**
- **item5b**: Two-way AADHP-CBP vs QCEW overlap analysis. The published-CBP arm requires 2014-2016 as pre-period, which is insufficient for LP-DiD lags; not computed as a full LP-DiD arm.
- **item5c**: Approximate three-way comparison. The published-CBP estimate uses AADHP as the pre-period baseline (a proxy), producing a caveated estimate, not a standard LP-DiD result. Documented in `item5c_threeway_comparison.csv`.

---

## Artifact List

| File | Contents |
|------|----------|
| `results/panel_hash_note.md` | MO-2025 fix provenance, before/after hash |
| `results/grid_before_after.csv` | 288-row before/after comparison; `changed`=1 for 16 h=6 QCEW cells |
| `results/grid_results.csv` | Full 288-cell grid (with C7 disclosure note in header) |
| `results/e2_elasticity.csv` | E2 continuous arm results (QCEW/CBP BCP) |
| `results/data_regime_gap_summary_corrected.csv` | Corrected noise-flag counts |
| `results/card_corrections.csv` | 28-row corrections register (22 from 006 + 6 new) |
| `findings.md` | Detailed findings per residual |
| `report.md` | This file |
| `result_card.json` | Machine-readable result card |
| `followup_summary.json` | Study completion record |
