# Findings — 007-002b-residuals (Follow-up: Close 006 Residuals)

This study closes three residuals documented in 006-002-gate-conformance deviations/notes.

---

## R-1: MO-2025 Analysis Panel Fix and Affected Rerun

**Root cause:** `mw_annual_full_1974_2025.csv` contained MO 2025 `max_mw = 15.00`, which is the 2026 Prop-A value. The correct carry-forward from 2024 is **12.30**. The error propagated to `mw_annual_ext_2023_2025.csv`. QCEW extended panels already had MO 2025 `mw = NaN`, so they correctly fell back to the lookup file on event detection — meaning the 006 results were computed with the wrong carry-forward (15.00 propagated through `mw_ext`).

**Fix applied:**
- `workspace/data/mw_annual_full_1974_2025.csv`: MO 2025 `max_mw` corrected 15.00 → 12.30 (MD5: 2c50cf35aff0fa7cb9ec396c9bde582b)
- `workspace/data/mw_annual_ext_2023_2025.csv`: same correction applied
- `workspace/05_create_events_h8.R` rerun on fixed panel → same 52 QCEW events, same event classifications; only `lmw_F6` and `lmw_dif10` changed for MO 2019 event rows
- `workspace/06_lpdid_grid_h8.R` rerun → 288 grid cells; only 16 QCEW h=6 cells changed
- `workspace/07_e2_continuous.R` rerun → QCEW BCP E2 unchanged (uses `lmw_post = rowMeans(F1-F5)`, not F6)

**Key results (before → after for changed cells):**

| Cell | h | coef_before | coef_after | Δ |
|------|---|-------------|------------|---|
| QCEW BCP unwtd full allYrs | 6 | −0.0983 | −0.1004 | −0.002 |
| QCEW BCP wtd full allYrs | 6 | −0.0842 | −0.0879 | −0.004 |
| QCEW MSCZ unwtd full allYrs | 6 | −0.1032 | −0.1105 | −0.007 |
| QCEW MSCZ wtd full allYrs | 6 | −0.1298 | −0.1488 | −0.019 |

CBP BCP: **unaffected** (CBP panel ends 2023; no MO 2025 exposure).  
QCEW BCP E2: **unaffected** (pooled `lmw_post` uses F1–F5, not F6).  
Event detection: **unaffected** (MO 2019 event at year=2019; F6=2025 is after all supported horizons for that event).

**Verdict:** Marginal, as expected by 006 dev-2.

---

## R-2: Lane-Log Reconciliation Pointer and C7 CSV Disclosure

### R-2a: Lane-log pointer fix

**Problem:** 006 report (§C9) stated "discrepancy documented in card_corrections.csv row C9-01." Row C9-01 is actually the `se_at_h0 → coef_at_h0` column rename — it has nothing to do with the lane-log discrepancy. The lane log says "INCOMPLETE after 4 sessions" while `004/followup_summary.json` has `completed: true`.

**Fix:** New `card_corrections.csv` row **C9-03** added with:
- `field`: `lane_log_pointer_in_text`
- `reported_value`: "discrepancy documented in card_corrections.csv row C9-01"
- `correct_value`: "discrepancy documented in card_corrections.csv row C9-03 (this row)"
- Note: Lane log file (`corpus/.../study-001.lane.log`) not found in workspace; the INCOMPLETE/completed discrepancy is known and documented. C9-01 was the wrong pointer.

### R-2b: C7 disclosure note in grid CSV

**Problem:** 006 report disclosed the exCOVID construction in text but no disclosure was added to the grid CSV itself.

**Fix:** Prepended to `results/grid_results.csv`:
```
# C7-DISCLOSURE: exCOVID cells drop event COHORT years 2020-21 only; outcome-year exclusion NOT implemented. For CBP full-window cells, exCOVID is byte-identical to allYrs by construction (no CBP events in 2020-21).
```
Also added `card_corrections.csv` row **C7-01** documenting this addition.

---

## R-3: Four Reporting Slips

### R-3a: C4 table h=8 employment-rate value (wrong number)

**Problem:** 006 report §C4 table listed h=8 employment-rate CBP BCP coefficient as −0.247 (SE 0.085). This is the h=7 value. The correct h=8 value from `grid_results_emprate.csv` is **−0.236 (SE 0.086)**.

**Evidence:** `grid_results_emprate.csv` rows:
- h=7 CBP BCP: coef=−0.247456, SE=0.083347
- h=8 CBP BCP: coef=−0.236224, SE=0.086314

**Fix:** Documented in `card_corrections.csv` row **R3a-01**. The correct values are: h=8 rate = −0.236 (SE 0.086).

### R-3b: C5a baseline/excluded pairing incoherent

**Problem:** 006 report §C5 stated "CBP BCP vary_allYrs: −0.1234 → −0.1175, Δ=0.016." The excluded value −0.1175 is from 006's own run (`item5a_jflag_robustness_extended.csv`, `excl_J h=0`), but the baseline −0.1234 is from study 004 (a different run with different sample). These cannot be compared as a "before/after" pair.

**Evidence:** `item5a_jflag_robustness_extended.csv`:
- `CBP_BCP_vary_allYrs_all_flags h=0`: beta=−0.133892 (this is the coherent baseline, same run)
- `CBP_BCP_vary_allYrs_excl_J h=0`: beta=−0.117470

**Fix:** Documented in `card_corrections.csv` row **R3b-01**. Correct coherent pair: **−0.1339 → −0.1175, Δ=0.016**. The magnitude (0.016) was correct; only the baseline number was wrong.

### R-3c: data_regime_gap_summary noise-flag counts (all zeros)

**Problem:** `data_regime_gap_summary.csv` showed n_G=0, n_H=0, n_J=0, n_D=0, n_S=0. The 006 script computed these from the `noise_flag` column of `triple_overlap_matched.csv`, which contains only NaN values (AADHP CBP has no noise flags). The correct column is `noise_flag_pub` (published CBP).

**Evidence:** `triple_overlap_matched.csv` `noise_flag_pub` value counts:
- G: 2,157 observations
- H: 510
- J: 95
- D: 96
- S: 32
- NaN: 2 (truly missing)
- Total with non-NaN pub flag: 2,890

**Fix:** Corrected file saved as `results/data_regime_gap_summary_corrected.csv`. Documented in `card_corrections.csv` row **R3c-01**.

### R-3d: item5b/item5c framing inconsistency

**Problem:** 006 report §C5 called item5b "triple overlap" in its header, but the published-CBP arm was blocked (pre-period mismatch), so item5b is actually only a two-way comparison (AADHP-CBP vs QCEW). item5c contains the approximate three-way with the published-CBP estimate computed as a caveat using AADHP as pre-period proxy. The two sections used different framing for the same underlying data.

**Fix:** Documented in `card_corrections.csv` row **R3d-01**. Consistent framing: item5b = two-way AADHP-CBP vs QCEW overlap analysis; item5c = approximate three-way (published-CBP estimate uses AADHP pre-period baseline, caveated).

---

## Summary

| Residual | Status | Key change |
|----------|--------|------------|
| R-1: MO-2025 panel fix + rerun | Closed | QCEW h=6 marginal: Δ≤0.019; CBP/E2 unaffected |
| R-2a: Lane-log pointer | Closed | C9-03 row added; C9-01 was wrong pointer |
| R-2b: C7 CSV disclosure | Closed | Note prepended to grid_results.csv; C7-01 row added |
| R-3a: h=8 rate value | Closed | −0.247→−0.236 (SE 0.085→0.086) for CBP BCP h=8 |
| R-3b: C5a baseline pairing | Closed | −0.1234→−0.1339 (coherent same-run baseline) |
| R-3c: noise-flag counts | Closed | 0,0,0,0,0 → 2157,510,95,96,32 |
| R-3d: item5b/5c framing | Closed | Consistent: item5b=two-way, item5c=approx three-way |
