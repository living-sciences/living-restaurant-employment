# Data-Regime Splice Memo (C8 Corrected)

**Corrections from original (`004/results/splice_memo.md`):**
- Flag legend was incorrect; corrected below (C8)
- CT planning-region row counts added (C8)
- NAICS-2017/2022 stability note added (spec item 1a)
- "S" label clarified: not a CBP suppression code but a builder fill for missing emp_nf

**Source files:** `cbp_splice_flag_counts.csv`, `ct_dropping_summary.csv`, `qcew_overlap_assertion.csv`

---

## 1. CBP 2016/2017 Splice

| Aspect | Value |
|--------|-------|
| Pre-2017 employment concept | AADHP imputation (SIC 5812), from JNR deposit `cbp_county_1990_2016.dta` |
| Post-2016 employment concept | Noise-infused published values (NAICS 7225//) |
| Splice year | 2016 → 2017 |
| Comparability note | The two series are NOT directly comparable at the county level for employment levels; minimum-wage variable is unaffected |
| NAICS stability (C8 addition) | NAICS-2017 and NAICS-2022 reclassifications do not affect 7225 (Full-Service Restaurants 7225//) which remained stable; no break introduced by NAICS revisions |

### Noise flag distribution, 2017–2023 restaurant industry (NAICS 7225//)

| Year | G | H | J | S | Total cells |
|------|---|---|---|---|-------------|
| 2017 | 2316 (76.7%) | 517 (17.1%) | 173 (5.7%) | 14 (0.5%) | 3020 |
| 2018 | 2320 (77.1%) | 525 (17.4%) | 165 (5.5%) | 0 (0.0%) | 3010 |
| 2019 | 2348 (78.1%) | 496 (16.5%) | 161 (5.4%) | 0 (0.0%) | 3005 |
| 2020 | 2330 (77.5%) | 496 (16.5%) | 179 (6.0%) | 0 (0.0%) | 3005 |
| 2021 | 2332 (77.4%) | 498 (16.5%) | 182 (6.0%) | 0 (0.0%) | 3012 |
| 2022 | 2368 (78.5%) | 479 (15.9%) | 171 (5.7%) | 0 (0.0%) | 3018 |
| 2023 | 2357 (78.0%) | 499 (16.5%) | 166 (5.5%) | 0 (0.0%) | 3022 |
| **2017–2023 pooled** | 16371 (77.6%) | 3510 (16.6%) | 1197 (5.7%) | 14 (0.1%) | 21092 |

**C8 Corrected flag codes (CBP noise levels, NOT rounding thresholds):**
- **G** = low noise (< 2% noise infusion); employment ≥ ~1,000
- **H** = moderate noise (2–5% noise infusion); employment ~500–999
- **J** = high noise (≥ 5% noise infusion); employment ~100–249
- **"S"** = NOT a CBP suppression code; this is `01_build_cbp_panel.py`'s `fillna('S')` for a missing `emp_nf` field. These rows have the original emp_nf absent (14 rows in 2017, zero thereafter). Genuine CBP suppression is coded "D" (disclosed = zero/withheld) in the raw data.

The original splice_memo.md incorrectly described G/H/J as rounding thresholds and "S" as "< 3 establishments". The J-flag robustness check tests the impact of removing high-noise observations, not suppressed ones.

---

## 2. Connecticut Geography Break

| Data source | Drop-from year | CT planning-region rows in raw panel | CT-involved BCP pairs dropped | CT county-year event rows with emp=NaN |
|-------------|---------------|--------------------------------------|-------------------------------|----------------------------------------|
| CBP | 2022 | **18 rows** (fipscty 110–190, years 2022–2023) | 14 | 12 |
| QCEW | 2024 | **18 rows** (area_fips 09110–09190, years 2024–2025) | 8 | 8 |

**C8 Addition:** Raw panel row counts for CT planning regions are **18 CBP rows and 18 QCEW rows** (verified in panel headers by this audit). The original memo reported "12/8 rows" under an ambiguous label that actually counted event-rows-with-NaN, not planning-region rows.

**Rule:** CT planning-region rows (CBP fipscty 110–190; QCEW area_fips 09110–09190) are kept in the raw panels but excluded from every pair/zone sample. Any event window crossing the geography break is dropped.

---

## 3. QCEW 2014–2019 Singlefile/API Overlap Assertion

| Check | Result |
|-------|--------|
| Years checked | 2014-2019 |
| Mismatch count | 0 |
| Max |diff| | 0.0 |
| Conclusion | EXACT_MATCH: singlefiles and API slices agree on all 2014-2019 non-suppressed cells |

Canonical source for 2014–2019: singlefiles. API slices used only for 2020–2025.

---

## 4. SEER Population Denominator Note

SEER population is staged only through 2022 (`us.1969_2022.19ages.adjusted.txt`). Employment-rate denominators and population weights for 2023–2025 hold each county at its 2022 value. This is disclosed in every employment-rate cell.

---

## 5. Data-Regime Gap: AADHP-CBP vs Published CBP 2014–2016

From `data_regime_gap_summary.csv` (C5c analysis):
- Correlation (log employment): 0.894
- Mean log(AADHP) − log(published CBP): 0.302 (AADHP values ~35% higher overall)
- For G-flag obs (77%): mean log diff 0.065 (~6.5% higher)
- For D/S suppressed obs: very large discrepancy (AADHP imputes positive values where CBP reports zero)
- Published CBP 2014-2016 covers 3 years only; full three-way LP-DiD regression has pre-period mismatch (see `item5c_threeway_comparison.csv`)
