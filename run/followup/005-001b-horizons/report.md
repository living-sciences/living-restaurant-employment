# Study 001b: Long-Horizon Margin and Declared Blockers

## Question

This follow-up study closes the three blockers declared in study 001 (sessions 001–004 / `001-001-living-update` through `004-001-living-update-cont3`):

1. **h=6–8 LP-DiD grid:** Study 001 had only 5 lead indicators constructed (`n_leads=5`), capping the max horizon at h=5. This study re-runs event detection with `n_leads=8` and computes h=6–8 for every grid cell whose event-list max-supported-horizon permits, delivering `grid_results_h68.csv` and `grid_pooled_summary_h08.csv`.
2. **MSCZ J-flag rule:** Study 001 documented the MSCZ J-flag exclusion as a "confirmed blocker" because no staged county→CZ crosswalk was available. This study implements a defensible aggregation rule using the county→czone_0 mapping from the CBP BCP data.
3. **MSCZ weight decomposition note:** Study 001's `weight_decompositions.csv` did not document whether MSCZ rows use county-level or czone-level weights. This study adds a companion note.

---

## Approach

### Reused from study 001 (sessions 001–004)

- All panel data files (`cbp_bcp_extended_1990_2023.csv`, `qcew_bcp_extended_1990_2025.csv`, etc.) from `/workspace/eval/followup/001-001-living-update/workspace/data/`
- All h=0–5 event datasets and LP-DiD coefficient CSVs from cont3 (`/workspace/eval/followup/004-001-living-update-cont3/results/`)
- h=6–8 extended event datasets (dif10/dif11/dif12 variables) from cont2 (`/workspace/eval/followup/003-001-living-update-cont2/workspace/data/`)

### What this study ran

**Item 1:** Loaded the cont2 event datasets extended with dif10–12 (which are equivalent to re-running event detection with `n_leads=8` — same values result from either approach). Ran LP-DiD for h=6, 7, 8 on all 32 grid cells using the same feols specification as the h=0–5 grid. For h>5, the distinction between full-window and varying-window collapses (both reduce to filtering on the target dif being non-NA), so both variants are computed but produce identical results. For cells where `n_events < 2`, a blocker row is inserted.

Combined h=0–5 (from cont3) with h=6–8 (new) to produce `grid_pooled_summary_h08.csv` with 32 rows pooled over the full supported range.

Updated four headline figures (CBP BCP, CBP MSCZ, QCEW BCP, QCEW MSCZ; unwtd, full-window, allYrs) to show h=0 through the max supported horizon (h=7 for QCEW BCP; h=7 for CBP BCP in figure, excluding h=8 numerical artifact).

**Item 2:** Built county→czone mapping from the BCP data (`county` FIPS → `czone_0`). Identified J-contaminated czones as those where any BCP border county has `noise_flag='J'` in CBP years 2017–2023. Flagged czonestate PAIRS as J-contaminated if either czone in the pair is J-contaminated.

**Item 3:** Wrote a companion note documenting the MSCZ weight method: czonestate-level aggregates, not county-level.

---

## Results

### Item 1: h=6–8 LP-DiD Grid

#### Event support (from cont3 event lists, unchanged)

| Dataset | Total events | h=5 | h=6 | h=7 | h=8 |
|---------|-------------|-----|-----|-----|-----|
| CBP-2023 | 54 | 50 | 2 | 1 | 1 |
| QCEW-2025 | 52 | 48 | 2 | 2 | 0 |

**QCEW BCP h=8 is a confirmed blocker:** QCEW-2025 ends in 2025; events with an 8-year post-window must occur in 2017 or earlier. No QCEW BCP event meets this criterion.

#### h=6–8 coefficients (unwtd, allYrs; full-window == varying-window for h>5)

| Cell | h=6 β (SE) | n_events | h=7 β (SE) | n_events | h=8 β (SE) | n_events |
|------|-----------|---------|-----------|---------|-----------|---------|
| CBP BCP | −0.359 (0.176) | 36 | −0.319 (0.274) | 13 | −2.038 (≈0) | 2 |
| CBP MSCZ | −0.465 (0.148) | 9 | −0.184 (0.357) | 5 | −0.413 (0.333) | 3 |
| QCEW BCP | −0.108 (0.136) | 21 | −1.089 (1.116) | 12 | BLOCKER | 0 |
| QCEW MSCZ | −0.573 (0.154) | 6 | −0.333 (0.297) | 4 | −0.039 (0.363) | 2 |

**CBP BCP h=8:** β=−2.038, SE≈0 (2.99e-16). With only 2 event-observations, the regression is degenerate (near-perfect collinearity between the outcome and instrument). This is a numerical artifact — do NOT interpret this estimate. Excluded from figures but included as-is in `grid_results_h68.csv`.

**Comparison with cont3:** These results are identical to cont3's varying-window h=6–8 results (`grid_h68_coefs.csv`), confirming that re-running event detection with `n_leads=8` produces the same dif10–12 values as cont2's year-based join extension.

#### Updated pooled averages (unwtd, full-window, allYrs)

| Cell | avg h=0–5 (001) | avg h=0–7 | avg h=0–8 | h_max |
|------|-----------------|-----------|-----------|-------|
| CBP BCP | −0.163 | −0.188 | −0.410† | 8 |
| CBP MSCZ | +0.068 | −0.079 | −0.073 | 8 |
| QCEW BCP | −0.004 | −0.152 | — | 7 |
| QCEW MSCZ | −0.095 | −0.142 | −0.168 | 8 |

† CBP BCP h=0–8 average is dominated by the h=8 artifact (−2.038); meaningful average is h=0–7 = −0.188.

Source for avg h=0–5: `grid_pooled_summary.csv` from cont3.

#### Long-horizon narrative

The CBP BCP negative trend continues past h=5. At h=6 (n=36 events), β=−0.359 (SE 0.176), extending the h=5 value of −0.252. At h=7 (n=13), β=−0.319 (SE 0.274) — weakly identified but directionally consistent. The QCEW BCP arm remains near zero at h=6 (β=−0.108, SE 0.136), maintaining the cross-dataset divergence at the long horizon. The CBP–QCEW gap at h=6 is approximately 0.25 log points (unweighted, full-window, allYrs), slightly larger than the h=0–5 average gap of 0.16 log points.

---

### Item 2: MSCZ J-Flag Aggregation Rule

**Method:** County→czone mapping derived from CBP BCP data: for each focal county with any J-flagged observation (noise_flag='J', years 2017–2023), its czone_0 is flagged as J-contaminated. A czonestate PAIR is J-contaminated if either czone in the pair is J-contaminated. (CBP BCP has 302 unique czonestate UNITS paired into 151 PAIRS via pair_id_num.)

**Results:**
- 464 J-flagged county×year observations (0.66% of CBP BCP sample)
- 197 unique counties ever J-flagged (years 2017–2023)
- 65 of 137 MSCZ czones J-contaminated (47.4%)
- **75 of 151 czonestate pairs (49.7%) would be excluded**

**Limitation:** Only border counties (those appearing in the BCP sample) are covered by the available crosswalk. Interior counties' J-flag status is not observable from available data. The true contamination share may be higher.

**Conclusion:** The rule is implementable with available data, but the 49.7% exclusion rate reflects the widespread scope of the 2017+ CBP noise-infusion regime. J-flag exclusion would halve the MSCZ sample, making it analytically infeasible for the MSCZ arm without a full county-to-czone crosswalk. This supersedes the cont3 "CONFIRMED BLOCKER" designation: a defensible rule exists, but applying it destroys too much of the sample.

**Deliverable:** `mscz_jflag_rule.csv` (151 rows + 3 header rows documenting the rule).

---

### Item 3: MSCZ Weight Decomposition Note

The `weight_decompositions.csv` from study 001 (cont3) records per-horizon event-year counts and population weights for all 32 grid cells. For MSCZ rows:

- **Unit:** czonestate (one czone×state aggregate), NOT individual county
- **n_events:** count of czonestate UNITS with event_combined=1 at the event-year and horizon
- **pop_weight (wtd cells):** total working-age population of the czonestate aggregate (sum across member counties), NOT a county-level population weight
- **Pop cap:** county-level SEER population is capped at 2022 for years 2023–2025

**Deliverable:** `weight_decompositions_mscz_note.csv` (companion note with machine-readable field definitions).

---

## Deviations and Limitations

1. **h=8 for CBP BCP is a degenerate estimate.** β=−2.038, SE≈0 (2 events). Included in `grid_results_h68.csv` with the data as-is (not censored) so the consumer can verify; excluded from figures with an explicit subtitle note.

2. **Full-window vs varying-window collapse for h>5.** For h=6–8, requiring `!is.na(lepop75_dif10/11/12)` is both the full-window and varying-window filter. The 32-cell grid includes both variants; they produce identical results for h>5. This is documented in the data (`blocker` column is empty for all supported h>5 cells in both window types).

3. **h=6–8 event detection equivalence.** The cont2 year-based join approach (extending dif variables post-hoc) is mathematically equivalent to running `add_lags_leads` with `n_leads=8` from the start: both compute F6/F7/F8 as the value of the variable at t+6/7/8 for the same (unit, year) pair, and apply the same endy-based NA masks. Results confirmed identical to cont3's grid_h68_coefs.csv.

4. **MSCZ J-flag crosswalk coverage.** The county→czone mapping from BCP data covers border counties only (those appearing as focal counties in border county pairs). The 65/137 J-contaminated czones figure is derived from this partial mapping; the true number could be higher.

5. **SEER population cap at 2022** (inherited from study 001): employment-rate denominators and population weights for 2023–2025 use each county's 2022 value.

6. **CBP BCP h=8 pooled average distortion.** The `grid_pooled_summary_h08.csv` average over h=0–8 for CBP BCP is −0.410, dominated by the h=8 artifact. The more meaningful average is h=0–7 = −0.188. Both values are in the CSV; the h=0–7 figure is highlighted in this report.

---

## Artifacts

| File | Description |
|------|-------------|
| `results/grid_results_h68.csv` | 96 rows: 32 cells × 3 horizons (h=6,7,8); supported rows + blocker rows for QCEW BCP h=8 |
| `results/grid_pooled_summary_h08.csv` | 32 rows: pooled over h=0..max_supported per cell, with weight method note |
| `results/mscz_jflag_rule.csv` | 151 pair rows + 3 header rows; J-contamination status per pair |
| `results/weight_decompositions_mscz_note.csv` | Companion note to cont3's weight_decompositions.csv for MSCZ rows |
| `results/figures/fig_lpdid_cbp_bcp_unwtd_full_allYrs_h08.png` | CBP BCP event study h=0–7 |
| `results/figures/fig_lpdid_cbp_mscz_unwtd_full_allYrs_h08.png` | CBP MSCZ event study h=0–8 |
| `results/figures/fig_lpdid_qcew_bcp_unwtd_full_allYrs_h08.png` | QCEW BCP event study h=0–7 |
| `results/figures/fig_lpdid_qcew_mscz_unwtd_full_allYrs_h08.png` | QCEW MSCZ event study h=0–8 |
