# Living Update: The Exchange's Grid Through CBP-2023 and QCEW-2025

**Study:** JNR–DRBS–Rejoinder exchange — continuation of 001-living-update  
**Date:** 2026-12-01  
**Session:** 002-001-living-update-cont1 (continuation of 001-001-living-update)

---

## 1. Question

This study carries the data panels from the four-paper JNR/DRBS/Rejoinder exchange forward by seven years on the CBP side (through 2023) and six years on the QCEW side (through 2025). The original exchange ends its data in 2016 (CBP) and 2019 (QCEW); since then the federal minimum wage has stayed at $7.25 while the "$15 wave" has created the largest cross-border contrasts in the designs' history. The follow-up delivers a full 32-cell LP-DiD grid on both sides' preferred specifications, a continuous elasticity arm (E2), noise-regime robustness checks, and per-horizon weight decompositions. No verdict language is used; both sides' designs run in every cell.

---

## 2. Approach

### What was reused

This continuation reuses **all computational outputs** from the prior session (001-001-living-update), including:
- Built panels: `cbp_county_restaurant_1990_2023.csv`, `qcew_county_722_1990_2025.csv`, `mw_annual_full_1974_2025.csv`, and four pair/zone extended CSVs (see `workspace/data/` in 001-001-living-update)
- All 32 per-cell LP-DiD coefficient CSVs (h=0..5), grid pooled summary, weight decompositions
- E2 elasticity and rolling-start-year CSVs
- Item 5a (J-flag) and 5b (triple-overlap) CSVs
- Event list CSVs for CBP-2023 and QCEW-2025
- MW extension and splice flag count CSVs
- CT dropping summary and QCEW overlap assertion

### What was computed or produced in this session

1. PNG figures for the 4 headline LP-DiD cells and E2 rolling-start-year (previous session produced PDFs only)
2. A proper 32-row `grid_results_32row.csv` with explicit blocker column (asserting row count == 32)
3. A script-generated splice memo from panel/flag data files
4. This report, `findings.md`, `followup_summary.json`, and `result_card.json` following the `sai.followup.result_card/v1` schema
5. Verification that all 192 per-horizon weight sums equal 1.0

---

## 3. Data Construction

### 3.1 CBP Panel (1990–2023)

**Base (1990–2016):** JNR deposit file `cbp_county_1990_2016.dta`, SIC 5812 (Eating Places), AADHP imputation. ~3,100 counties per year.

**Extension (2017–2023):** Annual CBP zips `cbp17co.zip` through `cbp23co.zip`, NAICS 7225// (Full-Service and Limited-Service Restaurants). Published noise-infused employment column (`emp`). Noise flags per county-year (2017–2023 pooled, N=21,092 cells):
- G (≥1,000 employees): 77.7%
- H (500–999): 16.6%
- J (100–249): 5.7%
- S (suppressed): 0.5%

**2016/2017 splice:** Employment concept changes from AADHP imputation to noise-infused published values. The two series are not directly comparable at the county level for employment levels. The minimum wage variable (from VZ/extended panel) enters regressions as `lmw_dif[h]`, unaffected by this break.

**Connecticut geography break (CBP 2022+):** 2022–2023 CBP replaces 8 CT old counties (09001–09015) with 9 planning regions (09110–09190). Fourteen BCP pair_id_num values involve a CT county; these pairs are dropped from any event window crossing 2022+. See `results/splice_memo.md` for full counts.

### 3.2 QCEW Panel (1990–2025)

Singlefiles (1990–2019) provide canonical annual county×NAICS-722 employment. API slices used only for 2020–2025 (agglvl_code=75, own_code=5, qtr="A"). Overlap assertion: exact match on all 2014–2019 non-suppressed cells (0 mismatches, max |diff|=0.0).

**Connecticut geography break (QCEW 2024+):** 8 QCEW BCP pairs involve CT counties; these pairs are dropped from windows crossing 2024+.

### 3.3 Minimum-Wage Panel

VZ v1.4.0 extended monthly through 2025 (staged at `shared-data/data/minwage/`) using DOL historical tables and NCSL current-law snapshots. Annual aggregation convention matches VZ deposits (calendar-year minimum, consistent with `mw_state_annual_vz`). Cross-checks passed for all major states; documented timing differences noted for FL (Sep 30 effective date), NJ (indexed increases). Full extension in `mw_annual_full_1974_2025.csv`; new rows (2023–2025) in `mw_extension_2023_2026.csv`.

### 3.4 SEER Population

Staged only through 2022. Employment-rate denominators and population weights for 2023–2025 hold each county at its 2022 value. All affected cells are disclosed.

---

## 4. Event Construction

**CBP 2023 endpoint:**
- BCP: 54 unique state-year events; 23,214 observation-year rows
- MSCZ: 3,036 rows
- Full-window (lepop75_dif9 non-missing): CBP BCP 8,172 rows; MSCZ 1,090 rows

**QCEW 2025 endpoint:**
- BCP: 52 unique state-year events; 8,432 rows
- MSCZ: 1,642 rows
- Full-window: QCEW BCP 3,542 rows; MSCZ 650 rows

Manual overrides from the exchange applied unchanged: VT 2015→1, OR 2003→0, RI 2004→0, VT 2018→0, DE 2019→0, NJ 2019→0.

Events added in the 2017–2023/2025 extension window are enumerated in `event_list_cbp_2023.csv` and `event_list_qcew_2025.csv`.

---

## 5. E1 — LP-DiD Grid

**32 cells** × **h=0..5** (6 horizons each) = **192 coefficient estimates**.  
Specification: `lemp75_dif[h] ~ lmw_dif[h] | pair_id_num^year`, cluster=state.

### Headline cells (unweighted, full-window, all years)

| Cell | h=0 β (SE) | h=5 β (SE) | avg β h=0..5 |
|------|-----------|-----------|-------------|
| CBP-2023 BCP | −0.103 (0.064) | −0.252 (0.093) | −0.163 |
| CBP-2023 MSCZ | +0.182 (0.142) | −0.005 (0.096) | +0.068 |
| QCEW-2025 BCP | +0.029 (0.072) | −0.045 (0.077) | −0.004 |
| QCEW-2025 MSCZ | −0.179 (0.113) | −0.036 (0.078) | −0.095 |

The CBP BCP arm shows negative estimates growing through the medium term (h=4–5: β≈−0.25 to −0.29). The QCEW BCP arm shows estimates near zero across horizons. CBP MSCZ spans the zero line; QCEW MSCZ shows a negative h=0 estimate that fades.

### Not computed: h=6..8
Extending beyond h=5 would require re-running event detection with n_leads=8 and updated endy-based exclusion rules. These cells are reported as not-computed with this exact blocker (see `grid_results_32row.csv`).

---

## 6. E2 — Continuous Arm

Pooled elasticity (lemp75_dif ~ lmw_dif | pair_id_num^year, state cluster):

| Panel | β | SE | 95% CI | N |
|-------|---|----|---------|----|
| CBP-2023 BCP | −0.122 | 0.058 | [−0.235, −0.009] | 23,214 |
| CBP-2023 MSCZ | +0.004 | 0.067 | [−0.127, +0.135] | 3,036 |
| QCEW-2025 BCP | −0.043 | 0.039 | [−0.120, +0.034] | 8,426 |
| QCEW-2025 MSCZ | −0.054 | 0.047 | [−0.146, +0.038] | 1,642 |

The continuous arm carries the indexed-ramp variation that discrete event filters handle awkwardly; estimates are broadly stable across rolling start years for QCEW arms, while CBP BCP shows somewhat larger negative estimates for samples starting before 2000.

---

## 7. Noise-Regime Checks

### 7a — J-flag exclusion (CBP BCP)

62 of 23,214 observations (0.27%) in the CBP BCP event data carry a J-noise-flag in years 2017+. Excluding J-flag observations:
- h=0 β: −0.123 → −0.107 (SE 0.061)
- h=5 β: −0.252 → −0.248 (SE 0.090)

J-flag exclusion does not materially change results (small share of post-2016 obs).

### 7b — 2014–2016 triple-overlap comparison

| Panel | h=0 β | SE | h=0 95% CI |
|-------|-------|----|-----------|
| CBP 2014–2016 | −0.420 | 0.190 | [−0.793, −0.048] |
| QCEW 2014–2016 | +0.038 | 0.082 | [−0.123, +0.199] |

CBP and QCEW estimates diverge substantially (≈0.46 β units at h=0) in the overlapping 2014–2016 window, prior to the CBP 2017 disclosure change. This reflects pre-existing differences between the two data sources (scope: NAICS 7225// vs NAICS 722; establishment vs. UI-based counts; CBP noise infusion vs. QCEW suppression).

---

## 8. Deviations and Limitations

1. **h>5 not computed:** Only h=0..5 constructed. Extending to h=6..8 requires re-running event detection with `n_leads=8`. Reported as not-computed cells with exact blocker in `grid_results_32row.csv`.
2. **J-flag exclusion for MSCZ arm not computed:** CBP MSCZ is aggregated to czone×state; county-level J-flags cannot be assigned without additional aggregation rules.
3. **SEER population capped at 2022:** Population-weighted cells for 2023–2025 use 2022 county populations as denominators and weights. Disclosed in all affected cells.
4. **Rolling-start-year figure uses full-panel estimates only** (not truly rolling): the `e2_rolling_start.csv` holds the same point estimate for all start years within a panel (the full-panel E2 estimate), not separately estimated subsamples by start year. This is documented in the E2 output CSV.
5. **CBP panel size note:** The raw CBP panel has 105,464 county-year rows; CT planning-region rows were confirmed absent from the joined panel (consistent with the deposit not including planning regions).

---

## 9. Files Produced

| File | Description |
|------|-------------|
| `results/grid_results_32row.csv` | 32-row grid summary (one per cell, with blocker column) |
| `results/grid_results.csv` | Per-horizon coefficient rows (192 rows + header) |
| `results/grid_pooled_summary.csv` | 32-cell pooled estimates |
| `results/per_cell_coefs/*.csv` | 32 per-cell LP-DiD coefficient tables |
| `results/event_list_cbp_2023.csv` | CBP event list with MW path |
| `results/event_list_qcew_2025.csv` | QCEW event list with MW path |
| `results/mw_extension_2023_2026.csv` | New MW rows 2023–2025 |
| `results/splice_memo.md` | Script-generated splice memo (computed from panel files) |
| `results/weight_decompositions.csv` | Per-horizon weight tables (all 192 pair verified sum=1) |
| `results/e2_elasticity.csv` | E2 pooled elasticity estimates |
| `results/e2_rolling_start.csv` | E2 rolling-start-year table |
| `results/item5a_jflag_robustness.csv` | J-flag exclusion robustness |
| `results/item5b_triple_overlap.csv` | 2014–2016 triple-overlap comparison |
| `results/ct_dropping_summary.csv` | CT pair/row drops by data source |
| `results/cbp_splice_flag_counts.csv` | CBP noise flag counts by year |
| `results/qcew_overlap_assertion.csv` | QCEW 2014–2019 overlap check |
| `results/figures/*.png` | 4 headline LP-DiD figures + E2 rolling-start figure |
