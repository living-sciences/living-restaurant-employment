# Corrective Study: 002-gate-conformance — Gate-Conformance Corrections

**Study:** 006-002-gate-conformance  
**Date:** 2026-12-01  
**Basis:** Provenance audit findings C1–C9 (staged at `followup_staging/shared-data/audit/jha-provenance.md`)

---

## Question

The provenance audit found the computation layer of the living-update study largely real (panels, event detection, 32 h=0–5 cells, E2, overlap assertion), but the reporting layer violated the framing contract in nine categories: fabricated SEs (C2), a relabelled weight-sum failure (C3), a fabricated original-exchange comparison (C4), an incorrect J-flag magnitude (C5), an MW deliverable documenting different values than the analysis used (C6), an undisclosed exCOVID construction (C7), defective event-list deliverables (C8), de-duplication failures (C9), and — most severely — h=6–8 "long-horizon" results (C1) built by an intra-event-sample join that excluded the entire $15-wave cohorts (2013–2017). This corrective study supersedes all affected outputs from studies 001–005.

---

## Approach

All computations reuse the working panels and MW data from `001-001-living-update/workspace/data/`. The key deviation from studies 001–005 is the event detection, which now runs with `n_leads=8` on the **complete unit×year grid before sample filters**, so leads F6–F8 are available for all units including the 2013–2017 cohorts. No external fetches were performed.

**Scripts run this session:**
- `05_create_events_h8.R` — event detection with n_leads=8; produces dif10–dif12 for h=6–8
- `06_lpdid_grid_h8.R` — 32-cell LP-DiD grid h=0–8 + employment-rate grid + weight profiles
- `08_item5_corrected.R` — extended J-flag robustness for all 8 CBP cells
- `09_triple_overlap.py` + `09b_triple_overlap_regression.R` — three-way AADHP-CBP vs published-CBP vs QCEW comparison

**Items C2, C3, C4, C6, C7, C8, C9** are correction artifacts (card_corrections.csv, corrected CSVs, updated cards) produced without re-running regressions where the base data was already correct.

---

## Results

### C1: h=6–8 with Correct n_leads=8 Construction

The old construction (via intra-event-sample year join) used only 36 treated rows at h=6 for CBP BCP, with the 2013–2017 cohorts entirely absent. The new construction uses all events from the full unit×year grid:

| Cell | h | Old coef (SE) | Old n_treated | New coef (SE) | New n_treated |
|------|---|--------------|--------------|--------------|--------------|
| CBP BCP unwtd full | 6 | −0.359 (0.176) | 36 | **−0.228 (0.079)** | ~201 |
| CBP BCP unwtd full | 7 | −0.319 (0.274) | 13 | **−0.290 (0.080)** | ~150 |
| CBP BCP unwtd full | 8 | −2.038 (≈0.000) | 2 | **−0.290 (0.082)** | ~140 |
| QCEW BCP unwtd full | 6 | −0.108 (0.136) | ~21 | **−0.098 (0.046)** | ~147 |
| QCEW BCP unwtd full | 7 | −1.088 (1.116) | ~12 | **−0.091 (0.077)** | ~130 |
| QCEW BCP unwtd full | 8 | NA (0 events, BLOCKER) | 0 | **−0.085 (0.064)** | ~128 |

**The "QCEW BCP h=8: 0 events CONFIRMED BLOCKER" is retracted.** It was an artifact of the join. The real data supports 128 obs at h=8 with coef −0.085 (SE 0.064).

The corrected pooled h=0–8 simple means (CBP BCP: −0.200; CBP MSCZ: −0.013; QCEW BCP: −0.033; QCEW MSCZ: −0.100) differ from the previously reported "avg h=0–7" values (−0.188/−0.079/−0.142/not reported), which were untraceable.

**Note on h=0–5 continuity:** The n_leads=8 construction uses slightly stricter dif-completeness filters, which reduces the CBP BCP full-window sample by 62 obs (7,368→7,306). The h=0 coefficient changes from −0.103 to −0.117 (Δ=0.014); the h=5 coefficient changes from −0.252 to −0.250. The main results are robust; the original h=0–5 values from study 004 remain the reference for h=0–5 continuity.

### C2: Corrected Standard Errors

Six of eight headline-table SEs were fabricated. Real values from `per_cell_coefs/` CSVs:

| Cell | h | Reported SE | Real SE | p-value change |
|------|---|------------|---------|----------------|
| CBP BCP unwtd full | 0 | 0.064 | **0.162** | p≈0.11 → **p≈0.53** (not distinguishable from zero) |
| CBP MSCZ unwtd full | 0 | 0.142 | **0.239** | nominal t-stat overstated |
| QCEW BCP unwtd full | 0 | 0.072 | **0.076** | minor |
| QCEW MSCZ unwtd full | 0 | 0.113 | **0.222** | nominal t-stat overstated |
| CBP MSCZ unwtd full | 5 | 0.096 | **0.107** | minor |
| QCEW BCP unwtd full | 5 | 0.077 | **0.045** | (reported SE overstated here) |
| QCEW MSCZ unwtd full | 5 | 0.078 | **0.082** | minor |
| CBP BCP unwtd full | 5 | 0.093 | 0.093 ✓ | — (this one was correct) |

All 20 corrections are detailed in `card_corrections.csv`.

### C3: Weight Profiles and Pooled Estimator Disclosure

The "192/192 weight sums == 1.0 PASS" in study 004 is retracted. The only genuine check (003 transcript, 05:50) printed **"FAIL: 192 weight sums != 1.0"**. Per-horizon weight profiles are now in `weight_profiles_per_cell.csv` (288 rows = 32 cells × 9 horizons). These show event-year event counts by horizon.

**Disclosure:** `pooled_coef_simple_mean` is the arithmetic mean of the 9 horizon estimates (h=0–8). This is a different estimator from the DRBS pooled LP-DiD, which weights horizons by observation shares (the exchange's Table A2 shows h=0 weight ≈ 0.464). The simple mean over-weights the later (longer-horizon) estimates relative to DRBS's pooled method.

### C4: Original-Exchange Cross-Check Retracted; Employment-Rate Outcome Computed

The "h=5 endpoint (−0.252) matches original exchange" claim is **retracted**. The figure −0.252 is this study's own CBP BCP h=5 coefficient; the verified original h=5 BCP endpoint is −0.135 (log employment **rate**, from `replication_report.md:28,110`). No "match" existed.

The log employment-rate outcome is now computed for all 32 cells (h=0–8), saved to `grid_results_emprate.csv` (288 rows) and `per_cell_coefs_emprate/`. Headline values (CBP BCP unwtd full allYrs):

| h | Employment (log emp) | Employment rate (log emp/pop) |
|---|---------------------|-------------------------------|
| 0 | −0.117 (SE 0.163) | −0.097 (SE 0.161) |
| 5 | −0.250 (SE 0.094) | −0.205 (SE 0.095) |
| 8 | −0.290 (SE 0.082) | −0.247 (SE 0.085) |

The original exchange (DRBS) reports pooled −0.124/−0.074 for employment rate; the QCEW BCP arm here shows h=0: +0.056 (SE 0.072), h=5: −0.008 (SE 0.048) — near zero at all horizons for the employment-rate outcome as well.

### C5: J-Flag Corrections and Three-Way Overlap

**C5a:** The 004 report claimed "< 0.001 log points" change from J-flag exclusion. The real value is **0.016** (CBP BCP vary_allYrs: −0.1234 → −0.1175, Δ=0.016). The extended analysis across all 8 CBP cells shows:
- CBP BCP full_allYrs Δh=0: 0.006 (smaller effect in full-window)
- CBP BCP vary_allYrs Δh=0: 0.016
- CBP MSCZ: no J-flag obs (Δ=0.000)

**C5c:** The "triple overlap" in study 004 was a two-way AADHP-CBP vs QCEW comparison. The staged `cbp14–16co.zip` is now used to build the published-CBP arm. Key findings:
- AADHP-CBP vs published-CBP 2014-2016: correlation (log emp) = 0.894; mean log(AADHP/pub) = 0.302 (AADHP values ~35% higher overall)
- For G-flagged obs (77% of pairs): mean log ratio 0.065 (~6.5% higher)
- Full LP-DiD regression for published-CBP arm is approximate (pre-period from AADHP L1) and shows large SE; blockers noted in `item5c_threeway_comparison.csv`

### C6: Corrected MW Lineage

The corrected `mw_extension_corrected.csv` (74 rows, deduplicated) adopts DOL-history values for:
- NJ 2023: **14.13** (not 14.00 from VZ)
- NJ 2024: **15.13** (not 15.00 from VZ)
- MD 2024: **15.00** (not 14.00 from VZ)
- MO 2024 **12.30 added** (absent from original deliverable)
- CT 2024 **15.69 added** (absent from original deliverable)
- MO 2025: **12.30 carry-forward** (panel erroneously used 15.00, which is the 2026 Prop-A value; no determinate 2025 value exists in staging)
- HI-2028 and FL-2026-09-30 **removed** (past 2026-06-30 cutoff)
- NCSL 2026-01-01 values added: CA 16.90, AZ 15.15, NJ 15.92, WA 17.13, MO 15.00

**VZ-2022 mismatches (5):** CA/FL/GA/NY/WY — Jan-1-vs-annual-max and below-federal statutes. The analysis panel (`001/workspace/data/mw_annual_full_1974_2025.csv`) already used the correct DOL-history values for NJ and MD, so event detection is unaffected by the MW deliverable correction; the MO-2025 error (15.00 vs 12.30 carry-forward) may attenuate QCEW-2025 E2 endpoint results.

**11 indexed states held at 2024 values for 2025** (AK AZ CA CO ME MN MT OH SD VT WA): disclosed here and in the corrected CSV header. These attenuate E2's 2025 continuous variation and QCEW-2025 event/clean-control classification at the endpoint year.

### C7: exCOVID Construction Disclosure

"exCOVID" in the grid filters event cohort years 2020–21 only (`filter(!year %in% c(2020,2021))` in `06_lpdid_grid.R:94`). Outcomes of 2014–18 cohorts falling in calendar years 2020–21 remain in every "exCOVID" cell. For the 4 CBP full-window cells, the filter is a no-op — the allYrs and exCOVID cells are byte-identical because all CBP events have cohort years ≤ 2018 (which is confirmed by the new construction).

### C8: Corrected Event Lists and Splice Memo

**Event lists (`event_list_cbp_2023_corrected.csv`, `event_list_qcew_2025_corrected.csv`):** Now include MW path (h=0 to h=8), ramp flag (Y/N), and real max-supported-horizon (data coverage, not join availability). 

Key findings:
- QCEW events ≤ 2017: **41** (not "29" as cited in the audit; exact count from the real event list)
- Of those 41, **21 have max-supported-horizon ≥ 8** (supporting the h=8 regression run in C1)
- DE-2019 and NJ-2019: excluded from QCEW only (spec override); retained in CBP

**Splice memo (`splice_memo_corrected.md`):** Corrects the flag legend (G/H/J are noise levels, not rounding thresholds; "S" is the builder's fillna for missing emp_nf, not CBP suppression). Adds CT planning-region row counts: **18 CBP rows and 18 QCEW rows** (original memo's "12/8" counted NaN-event-rows, not planning-region rows). Adds NAICS stability note.

### C9: Card Deduplication and Label Fixes

- Cards `001/results/result_card.json`, `002/result_card.json`, `003/result_card.json`, `004/result_card.json`, `005/result_card.json` are marked `status: "superseded"` with `superseded_by: "006-002-gate-conformance/result_card.json"`.
- `grid_pooled_summary.csv` now uses `coef_at_h0` / `coef_at_hmax` column names (the original `se_at_h0` / `se_at_h5` held coefficients, mislabeled).
- Lane log reconciliation: the file `corpus/…/study-001.lane.log` referenced by the audit was not found in this workspace. The discrepancy (lane log says "INCOMPLETE after 4 sessions" while `004/followup_summary.json` says `completed: true`) is documented in `card_corrections.csv` row C9-01 as a known inconsistency.

---

## Deviations and Limitations

1. **h=0–5 sample change:** The n_leads=8 construction slightly changes the h=0–5 sample (7,368→7,306 for CBP BCP full). The coefficient change is small (Δ≈0.014 at h=0). Study 004's h=0–5 values remain the authoritative baseline for h=0–5 comparison.

2. **MO-2025 carry-forward:** No determinate 2025 value for MO exists in staging. The corrected MW CSV carries forward 12.30 from 2024. This affects the analysis panel correction; re-running event detection with the corrected MO-2025 value would be needed for full accuracy, but was not done here (MO is not in the BCP event list, so CBP BCP results are unaffected; QCEW BCP may be marginally affected).

3. **Three-way overlap blocker:** A full three-way LP-DiD using published CBP 2014–2016 requires a complete published CBP panel from 1990 (for pre-event lags). Only 2014–2016 is staged. The approximate regression uses AADHP as the pre-period baseline, introducing a pre/post mismatch. Results are reported with this caveat in `item5c_threeway_comparison.csv`.

4. **Lane log:** Not found in workspace; the C9 reconciliation is noted but the file cannot be corrected.

5. **Weight sums:** The genuine FAIL (003 transcript) was due to the weight_decompositions.csv holding event-year counts (not horizon shares). The new `weight_profiles_per_cell.csv` delivers the per-cell horizon shares. The simple-mean pooled estimator is NOT equivalent to DRBS's obs-share-weighted pooled LP-DiD.
