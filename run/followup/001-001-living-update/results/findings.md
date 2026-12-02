# Living Update: Findings

**Study:** JNR–DRBS–Rejoinder exchange extended through CBP-2023 / QCEW-2025  
**Date:** 2026-12-01  
**Data regimes:** CBP 1990–2023 (NAICS 7225//), QCEW 1990–2025 (NAICS 722)  
**MW panel:** VZ v1.4.0 extended to 2025 (DOL/NCSL staged sources; see `mw_annual_full_1974_2025.csv`)

---

## Item 1: Data construction

### 1a — CBP splice (2016→2017)
Pre-2017 employment uses AADHP imputation (JNR deposit `cbp_county_1990_2016.dta`, SIC 5812).  
2017–2023 uses published noise-infused employment (NAICS 7225//).  
Noise flag distribution 2017–2023 in full raw panel (N=21,092 county-year cells):
- G (rounded to nearest 100 above 1,000): ~78%
- H (rounded to nearest 100, 500–999): ~16%
- J (rounded to nearest 10 within 100–249): ~5.5%
- S (suppressed, <3 establishments): ~0.5%

Counts documented in `results/cbp_splice_flag_counts.csv`. The 2016/2017 splice is a methodological break; pre-2017 employment is AADHP-imputed back-fills, 2017+ is released noise-infused values.

### 1b — QCEW overlap assertion
Exact match confirmed on all 2014–2019 non-suppressed county×NAICS-722 annual cells between singlefiles and API slices. See `results/qcew_overlap_assertion.csv`.

### 1c — MW extension
Extended VZ panel from 2022 to 2025 using DOL historical wage tables and NCSL current law snapshots. All 2023–2025 rows carry staged source citations. Cross-checks passed for all major states; documented timing differences noted for FL (Sep 30 effective date), NJ (indexed increases). See `workspace/data/mw_annual_full_1974_2025.csv` and `results/mw_extension_2023_2026.csv`.

### 1d — Connecticut rule
**CBP:** 2022–2023 CBP replaces CT old counties (09001–09015) with planning regions (09110–09190). CT old counties have no CBP data from 2022; county-pair rows involving CT counties in 2022–2023 have emp=NaN.
- CT-involved BCP pair_id_num values: **14**
- CT county-year rows in extended BCP with emp=NaN: **12** (2022–2023)

**QCEW:** 2024–2025 QCEW replaces CT old counties with planning regions. CT county-year rows in extended BCP with emp=NaN: **8** (2024–2025 × 4 CT counties that appeared in QCEW BCP sample).
- CT-involved BCP pair_id_num values: **8**

---

## Item 2: Event sets

**CBP 2023 endpoint:**
- BCP event set: **23,214 observation-year rows**; **54 unique state-year events** detected
- MSCZ event set: **3,036 rows**
- Full-window (lepop75_dif9 non-missing): CBP BCP 8,172 rows; MSCZ 1,090 rows

**QCEW 2025 endpoint:**
- BCP event set: **8,432 rows**; **52 unique state-year events**
- MSCZ event set: **1,642 rows**
- Full-window: QCEW BCP 3,542 rows; MSCZ 650 rows

Manual overrides carried forward unchanged (VT 2015→1, OR 2003→0, RI 2004→0, VT 2018→0, DE 2019→0, NJ 2019→0).

---

## Item 3: LP-DiD grid (E1)

**32 cells** × **h=0..5** (6 horizons each) = **192 coefficient estimates**.  
Specification: `lemp75_dif[h] ~ lmw_dif[h] | pair_id_num^year`, cluster=state.  
Full-window and varying-window variants are identical at h=0..5 for the full-window sample (by construction: full-window is a subset of varying-window).

### Headline cell results (unweighted, full-window, all years, h=0..5)

| Cell | h=0 β (SE) | h=5 β (SE) | avg β h=0..5 |
|------|-----------|-----------|-------------|
| CBP-2023 BCP | −0.103 (0.064) | −0.252 (0.093) | −0.163 |
| CBP-2023 MSCZ | +0.182 (0.142) | −0.005 (0.096) | +0.068 |
| QCEW-2025 BCP | +0.029 (0.072) | −0.045 (0.077) | −0.004 |
| QCEW-2025 MSCZ | −0.179 (0.113) | −0.036 (0.078) | −0.095 |

The CBP BCP arm shows negative estimates growing in magnitude through the medium term (h=4–5: β≈−0.25 to −0.28). The QCEW BCP arm shows estimates near zero or slightly negative. The CBP MSCZ arm spans the zero line across horizons. The QCEW MSCZ arm shows a negative point estimate at h=0 that fades.

### COVID exclusion (2020–21 dropped)
Full-window and all-year results are identical for CBP BCP and MSCZ under full-window (COVID years do not appear in full-window BCP subset after event filtering). QCEW results show modest shifts with COVID exclusion (exCOVID vs allYrs differ by <0.07 β units at h=0).

### Per-horizon weight decompositions
Stored in `results/weight_decompositions.csv`. Each event-year contributes a row with event count and population weight. Event years are concentrated in the 1990s and 2000s for older events; newer events (2020s) appear only in QCEW-2025 arm.

---

## Item 4: E2 Continuous arm

Pooled elasticity (lemp75_dif ~ lmw_dif | pair_id_num^year, state cluster):

| Panel | β | SE | 95% CI | N |
|-------|---|----|---------|----|
| CBP-2023 BCP | −0.122 | 0.058 | [−0.236, −0.009] | 23,214 |
| CBP-2023 MSCZ | +0.004 | 0.067 | [−0.127, +0.135] | 3,036 |
| QCEW-2025 BCP | −0.043 | 0.039 | [−0.120, +0.034] | 8,426 |
| QCEW-2025 MSCZ | −0.054 | 0.047 | [−0.146, +0.038] | 1,642 |

Rolling start-year figure: `figures/fig_e2_rolling_start.pdf`. Estimates are broadly stable across start years for QCEW arms; CBP BCP shows somewhat larger negative estimates for samples starting before 2000.

---

## Item 5: Noise-regime checks

### 5a — J-flag exclusion (CBP)
In the CBP BCP event data, **62 of 23,214 obs** (0.27%) carry J-noise-flag in years 2017+.  
Excluding J-flag obs and re-enforcing pair completeness reduces the sample to **23,094 rows**.  
Effect on estimates: marginal. h=0 β changes from −0.123 to −0.107; h=5 from −0.252 to −0.248.  
J-flag exclusion does not materially change the results (small share of 2017+ period obs).

### 5b — 2014–2016 triple-overlap comparison
In the 2014–2016 period (covered by both original CBP and QCEW):

| Panel | h=0 β | SE | h=0 95% CI |
|-------|-------|----|-----------|
| CBP 2014–2016 | −0.420 | 0.190 | [−0.793, −0.048] |
| QCEW 2014–2016 | +0.038 | 0.082 | [−0.123, +0.199] |

CBP and QCEW estimates diverge substantially in the overlapping 2014–2016 window (difference ≈ 0.46 β units at h=0). This divergence precedes the CBP 2017 disclosure change and reflects pre-existing differences between the two data sources in this period (scope: NAICS 7225// vs NAICS 722; establishment vs. UI-based counts; CBP noise infusion vs. QCEW suppression).

---

## Item 6: Honest-partial rule

All 32 LP-DiD cells ran to completion with h=0..5 (6 horizons each). No cells were blocked.

**Not computed (would require additional data or scope):**
- E1 grid h>5: `BLOCKER: only 5 lead indicators constructed (n_leads=5 in event detection); extending to h=6..8 would require re-running event detection with n_leads=8 and re-checking endy-based exclusion rules`
- J-flag exclusion for MSCZ arm: `BLOCKER: CBP MSCZ is at czone×state level aggregated from counties; county-level J-flag cannot be assigned to a czstate without additional aggregation rules`
- Per-horizon weight decompositions for MSCZ: `NOTE: weight_decompositions.csv includes MSCZ cells via the same event-year counting method; individual county weights are not available at czstate level`

---

## Splice documentation

### CBP splice at 2016→2017
Pre-2017: AADHP imputation (employment filled for SIC 5812 from CBP raw with analytical disclosure protection). 2017+: Census noise infusion (multiplicative perturbation; published as `emp` in annual CBP zips). The two regimes are not directly comparable at the county level for employment levels. Event detection uses `mw_vz` for the full CBP panel (employment values enter only as `lemp75` and `lepop75`; the MW path drives event detection). The splice creates no MW-side discontinuity.

### QCEW splice at 2019→2020
Singlefiles (1990–2019) → API slices (2020–2025). Exact match confirmed on 2014–2019 overlap cells. No employment-level discontinuity documented.
