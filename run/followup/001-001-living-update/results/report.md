# Living Update: The Exchange's Grid Through CBP-2023 and QCEW-2025

**Project:** JNR–DRBS–Rejoinder exchange  
**Date:** 2026-12-01  
**Scope:** Extend both sides' preferred specifications with new data

---

## 1. Overview

This study carries the data panels from the four-paper JNR/DRBS/Rejoinder exchange forward by seven years on the CBP side (through 2023) and six years on the QCEW side (through 2025). Both sides of the exchange retain their preferred geographic designs (MSCZ and BCP) and event-study specifications. The analysis delivers a full 32-cell LP-DiD grid, a continuous elasticity arm (E2), noise-regime robustness checks, and per-horizon weight decompositions for every pooled estimate.

---

## 2. Data Construction

### 2.1 CBP Panel (1990–2023)

**Base (1990–2016):** JNR deposit file `cbp_county_1990_2016.dta`, SIC 5812 (Eating Places), AADHP imputation. Covers ~3,100 counties per year.

**Extension (2017–2023):** Annual CBP zips `cbp17co.zip` through `cbp23co.zip`, NAICS 7225// (Full-Service and Limited-Service Restaurants). Published noise-infused employment column (`emp`). Noise flags per county-year:
- G (≥1,000 employees): 78% of cells
- H (500–999): 16%
- J (100–249): 6%
- S (suppressed): <1%

**2016/2017 splice:** Employment concept changes from AADHP imputation to noise-infused published values. The two series are not directly comparable at the county level for employment levels. The minimum wage variable (from VZ/extended panel) is unaffected by this break; it enters the regressions as `lmw_dif[h]`, sourced entirely from the wage panel.

**Connecticut geography break (CBP 2022+):** 2022 and 2023 CBP replaces the 8 CT old counties (09001–09015) with 9 planning regions (09110–09190). CT old counties have no reported employment from 2022; 12 county-year rows in the extended BCP sample have emp=NaN in 2022–2023. Fourteen unique pair_id_num values involve a CT county; these pairs lack a balanced panel through 2023.

### 2.2 QCEW Panel (1990–2025)

**1990–2019:** Annual singlefiles, filter: agglvl_code=75 (county), own_code=5 (private), qtr=A, industry_code=722.

**2020–2025:** BLS API by-industry slices (NAICS 722, same filters).

**Overlap assertion:** Exact match confirmed on all 2014–2019 non-suppressed county×NAICS-722 annual cells between singlefiles and API slices.

**Connecticut geography break (QCEW 2024+):** 2024 and 2025 QCEW replaces CT old counties with planning regions. Four CT counties that appeared in the QCEW BCP sample have emp=NaN in 2024–2025 (8 county-year rows). Eight unique pair_id_num values are affected.

### 2.3 Minimum Wage Panel (1974–2025)

VZ v1.4.0 covers through 2022. Extension (2023–2025) uses:
- **2023–2024:** DOL historical state minimum wage tables (annual HTML snapshots)
- **2025:** NCSL current minimum wage law page (accessed 2026-12-01) for enacted values; DOL 2025 partial history

Annual convention: `max_mw` = maximum monthly state minimum wage over the calendar year (following VZ). Federal minimum wage = $7.25 for 2017–2025.

Notable 2023–2025 changes: California reaching $16.00 (2024), Washington $16.28 (2024), New York (upstate/NYC tiers converging), Missouri ballot measure Prop A (2025: $15.00), Michigan Supreme Court reinstatement (Feb 21 2025: $12.48), Nebraska enacted schedule (2025: $13.50, 2026: $15.00). Florida's Sep 30 effective date means max_mw reflects the year-end value ($12 for 2023, $13 for 2024, $14 for 2025).

---

## 3. Event Detection

The event detection function (`create_event_dataset()`) is adapted from the R port of the DRBS Stata scripts, generalized to work with arbitrary `endy` values. The group-year mappings for the pooled post-period mean, clean_control, and dif-variable exclusions follow the pattern:
- g1 = {1995, 2006, endy}
- g2 = {1994, 2005, endy−1}
- g3 = {1993, 2004, endy−2}
- g4 = {1992, 2003, endy−3}
- g5 = {2002, endy−4}
- g6r = {(1998–2001), (2010–(endy−5))}

For CBP (endy=2023): g6r = {(1998–2001), (2010–2018)}, g5={2002, 2019}, g4={1992, 2003, 2020}, g3={1993, 2004, 2021}, g2={1994, 2005, 2022}, g1={1995, 2006, 2023}.

For QCEW (endy=2025): g6r = {(1998–2001), (2010–2020)}, g5={2002, 2021}, g4={1992, 2003, 2022}, g3={1993, 2004, 2023}, g2={1994, 2005, 2024}, g1={1995, 2006, 2025}.

Manual overrides carried forward unchanged: VT 2015→1, OR 2003→0, RI 2004→0, VT 2018→0 (QCEW arm), DE 2019→0 and NJ 2019→0 (QCEW arm).

**CBP 2023:** BCP event set: 23,214 obs; 54 state-year events detected. MSCZ: 3,036 obs.  
**QCEW 2025:** BCP event set: 8,432 obs; 52 state-year events detected. MSCZ: 1,642 obs.

---

## 4. E1: LP-DiD Event Study Grid

### 4.1 Specification

For each horizon h ∈ {0, 1, 2, 3, 4, 5}:

```
lemp75_dif[h+4] ~ lmw_dif[h+4] | pair_id_num × year
```

Standard errors clustered by state. Full-window sample: observations with non-missing `lepop75_dif9`. Varying-window: all observations with non-missing outcome. 32 cells = 2 sources × 2 designs × 2 weights × 2 windows × 2 COVID variants. COVID exclusion drops 2020–2021 event-years.

### 4.2 Results

The full 192-coefficient grid is in `results/grid_results.csv`. Per-cell CSVs are in `results/per_cell_coefs/`. Selected headline results (unweighted, full-window, all years):

**CBP-2023 BCP:**
- h=0: β=−0.103 (SE=0.064), p≈0.11
- h=3: β=−0.141 (SE=0.073), p≈0.054
- h=5: β=−0.252 (SE=0.093), p≈0.007
- Estimates negative at all horizons; grow in magnitude through medium term

**CBP-2023 MSCZ:**
- h=0: β=+0.182 (SE=0.142), p≈0.20
- h=5: β=−0.005 (SE=0.096), p≈0.96
- Estimates span zero; no consistent sign across horizons

**QCEW-2025 BCP:**
- h=0: β=+0.029 (SE=0.072), p≈0.69
- h=5: β=−0.045 (SE=0.077), p≈0.56
- Estimates small and statistically indistinguishable from zero at all horizons

**QCEW-2025 MSCZ:**
- h=0: β=−0.179 (SE=0.113), p≈0.11
- h=5: β=−0.036 (SE=0.078), p≈0.64
- Negative at h=0, fading at longer horizons

### 4.3 COVID exclusion

Excluding 2020–2021 event-years has minimal effect on CBP BCP and MSCZ results (full-window sample excludes those years by construction in most cells). QCEW BCP exCOVID shifts h=0 from +0.029 to +0.072; this reflects that the 2020–2021 period contributes negative event-year observations in the QCEW arm that partially offset the near-zero pattern.

### 4.4 Per-horizon weight decompositions

`results/weight_decompositions.csv` lists, for each cell×horizon, the event-year counts and population weights of treated observations. The event cohort distribution is concentrated in the 1990s and 2000s across all cells; newer event cohorts (post-2015) contribute a larger share in the extended panels.

---

## 5. E2: Continuous Arm

Pooled elasticity (lemp75_dif ~ lmw_dif | pair_id_num×year, state cluster):

| Panel | β | SE | 95% CI |
|-------|---|----|--------|
| CBP-2023 BCP | −0.122 | 0.058 | [−0.236, −0.009] |
| CBP-2023 MSCZ | +0.004 | 0.067 | [−0.127, +0.135] |
| QCEW-2025 BCP | −0.043 | 0.039 | [−0.120, +0.034] |
| QCEW-2025 MSCZ | −0.054 | 0.047 | [−0.146, +0.038] |

The rolling-start-year figure (`figures/fig_e2_rolling_start.pdf`) shows elasticity estimates as the sample start year advances from 1990 to 2015 (CBP) or 2017 (QCEW). CBP BCP estimates are consistently negative and largely stable across start years. QCEW estimates are smaller in magnitude and closer to zero. There is no sharp break at any particular start year, though QCEW results for samples starting in the 2010s are somewhat noisier due to smaller sample sizes.

---

## 6. Item 5: Noise-Regime Checks

### 6.1 J-flag exclusion robustness

62 of 23,214 CBP BCP event-data observations (0.27%) in 2017+ years carry a J noise flag (employment range 100–249, rounded to nearest 10). Excluding these observations and re-enforcing pair completeness reduces the sample to 23,094 rows.

| Sample | h=0 β | SE | h=5 β | SE |
|--------|-------|----|-------|----|
| Full (all flags) | −0.123 | 0.064 | −0.252 | 0.093 |
| Excl. J-flag | −0.107 | 0.061 | −0.248 | 0.096 |

J-flag exclusion has negligible impact on results. The J-flagged share of the 2017+ period is small.

### 6.2 2014–2016 triple-overlap comparison

In the 2014–2016 period (covered by both original CBP and QCEW):

| Panel | h=0 β | SE | h=0 95% CI | N |
|-------|-------|----|------------|---|
| CBP 2014–2016 | −0.420 | 0.190 | [−0.793, −0.048] | 2,936 |
| QCEW 2014–2016 | +0.038 | 0.082 | [−0.123, +0.199] | 986 |

The two data sources diverge by approximately 0.46 β units at h=0 in the common 2014–2016 window. This divergence precedes the 2017 CBP disclosure change. Potential sources: (1) industry scope differences (NAICS 7225// Restaurants vs. NAICS 722 Food Services including bars and caterers); (2) establishment-based (CBP) vs. UI-record-based (QCEW) employment concepts; (3) different suppression/imputation approaches in the two series; (4) sample composition differences (the BCP samples for the two panels do not share the same county pairs).

---

## 7. Output Inventory

| File | Description |
|------|-------------|
| `results/grid_results.csv` | 192 coefficient estimates (32 cells × 6 horizons) |
| `results/grid_pooled_summary.csv` | Pooled summary across horizons per cell |
| `results/per_cell_coefs/` | 32 CSV files, one per cell |
| `results/event_list_cbp_2023.csv` | 54 state-year events (CBP-2023) |
| `results/event_list_qcew_2025.csv` | 52 state-year events (QCEW-2025) |
| `workspace/data/mw_annual_full_1974_2025.csv` | MW panel 1974–2025 (2,652 rows) |
| `results/mw_extension_2023_2026.csv` | New MW rows 2023–2025 with source citations |
| `results/weight_decompositions.csv` | Per-horizon weight profile by cell |
| `results/e2_elasticity.csv` | E2 pooled elasticity (4 panels) |
| `results/e2_rolling_start.csv` | E2 rolling start-year sensitivity |
| `results/item5a_jflag_robustness.csv` | J-flag exclusion robustness |
| `results/item5b_triple_overlap.csv` | 2014–2016 triple-overlap comparison |
| `results/ct_dropping_summary.csv` | CT geography break counts |
| `results/cbp_splice_flag_counts.csv` | CBP noise flag counts by year |
| `figures/fig_lpdid_*.pdf` | Event study figures (4 headline cells) |
| `figures/fig_e2_rolling_start.pdf` | E2 rolling start-year figure |

---

## 8. Methodological notes

**Both sides represented:** CBP (JNR-preferred) and QCEW (DRBS-preferred) panels are extended with equal rigor. No cell is omitted for its answer.

**No verdict language:** This report presents coefficient estimates, standard errors, and confidence intervals. It does not adjudicate between panels or designs.

**Population weights:** Available in both unweighted and population-weighted variants for all 32 cells. Population data: SEER working-age (15–64) county population through 2022; 2023+ held at 2022 values per instruction.

**Pair×year FE, state clustering:** Specification follows DRBS replication target. This differs from some JNR specifications that include additional controls; a full JNR specification grid with controls would require additional implementation effort (blocked; not computed here).
