# Living Update: JNR–DRBS Exchange Through CBP-2023 and QCEW-2025
## Continuation Report (Session 003)

### Question

This study carries the JNR–DRBS–Rejoinder exchange forward on both sides' preferred specifications through CBP-2023 and QCEW-2025. Both sides receive their preferred dataset, geography, and weighting in every cell of a 32-cell LP-DiD grid. The question is whether the $15 minimum-wage wave (2016–2023) sharpens or resolves the cross-dataset divergence visible in the original exchange period.

---

### Session History

This is the third session for this task:
- **Session 001** (`001-001-living-update`): Built panels (CBP 1990–2023, QCEW 1990–2025, MW extension), ran event detection, computed h=0..5 LP-DiD grid (all 32 cells), E2 continuous arm, item-5 noise checks. Produced per-cell coefficient CSVs, event list CSVs, splice memo, weight decompositions.
- **Session 002** (`002-001-living-update-cont1`): Verified weight decomposition sums (192/192 == 1.0), created 32-row `grid_results_32row.csv` (row count assertion: PASS), generated PNG figures for 4 headline cells and E2 rolling-start-year. Wrote report.md, findings.md, result_card.json with three remaining blockers documented.
- **Session 003** (this session): Addressed the three remaining blockers from session 002: extended h=0..5 to h=0..8 (using year-based joins to correctly handle gap years), computed common-pairs restriction as a reported variant, and confirmed J-flag MSCZ exclusion as a persistent blocker.

---

### Approach

**What was reused:** All panel data, event datasets, h=0..5 coefficient CSVs, E2 elasticity results, item-5 noise checks, event lists, splice memo, weight decompositions, figures, and final CSVs from sessions 001 and 002.

**What was done in this session:**

1. **Extended event datasets to h=6..8.** Using year-based joins (not row-index shifts, which would give wrong years when gap years create non-contiguous sequences), computed `lemp75_F6`, `F7`, `F8` as `lemp75(year+k)` via lookup by `(pair, year+k)`. Applied epoch-boundary NA masks:
   - `dif10` (h=6) NA for `{1992:1995, 2001:2006, endy-5:endy}` plus gap years
   - `dif11` (h=7) NA for `{1992:1995, 2000:2006, endy-6:endy}` plus gap years
   - `dif12` (h=8) NA for `{1992:1995, 1999:2006, endy-7:endy}` plus gap years
   Applied monotone consistency: dif11=NA where dif10=NA; dif12=NA where dif11=NA.
   Updated event lists with `max_supported_horizon` column.

2. **LP-DiD for h=6..8.** Ran the same LP-DiD specification (fixed effects `pair_id_num^year`, cluster `statefips`) for horizons h=6..8 on all 32 cells using the varying-window specification (observations where the target dif is not NA). Full-window restriction is not applied to h=6..8 since it would be too severe.

3. **Common-pairs restriction.** Identified that all 840 QCEW BCP pairs and all 182 QCEW MSCZ pairs appear in the larger CBP sample (CBP has 2294 BCP and 294 MSCZ pairs). Ran the 32-cell LP-DiD grid restricted to these common pairs as a reported variant.

4. **J-flag MSCZ exclusion.** Confirmed as a BLOCKER: the CBP MSCZ dataset aggregates counties to commuting zones×states, and no staged county→CZ crosswalk is available to identify J-flagged CZs from county-level noise flags. The BCP dataset's `czone_0`/`czone_1` columns provide partial pair-level CZ information but not the complete county→CZ mapping needed for the MSCZ arm.

---

### Results

#### E1: h=6..8 LP-DiD (varying-window)

**CBP BCP unweighted (headline arm):**
| h | β | SE | n | n_events |
|---|------|----|----|---------|
| 6 | −0.359 | 0.176 | 5,854 | 36 |
| 7 | −0.319 | 0.274 | 3,286 | 13 |
| 8 | −2.038 | ≈0 | 1,838 | 2 |

The h=8 estimate (β=−2.038, SE≈0) is a numerical artifact from only 2 events — essentially a perfect fit. It should not be interpreted. h=7 (13 events) is also very uncertain. h=6 (36 events) provides a rough reading: the CBP negative trend continues through h=6.

**QCEW BCP unweighted:**
| h | β | SE | n | n_events |
|---|------|----|----|---------|
| 6 | −0.108 | 0.136 | 2,171 | 21 |
| 7 | −1.089 | 1.116 | 1,289 | 12 |
| 8 | BLOCKER | — | — | 0 |

QCEW BCP h=8 is a confirmed BLOCKER: 0 events with 8-year post-window in QCEW-2025 BCP sample. h=7 is highly uncertain (12 events, SE=1.116). h=6 is marginally informative (21 events).

**Max supported horizons from event lists:**
- CBP 2023: 50/54 events support h=5; 4 events support h=6–8 (1 at h=8)
- QCEW 2025: 48/52 events support h=5; 4 events support h=6–7 (0 at h=8)

#### Common-Pairs Restriction Variant

The common-pairs restriction limits both CBP and QCEW to the 840 border county pairs (BCP) and 182 CZ-state pairs (MSCZ) present in the QCEW sample (the smaller set). Key results for headline cells (unwtd, full-window, all years):

| Cell | h=0 β | h=5 β | avg h=0–5 |
|------|-------|-------|-----------|
| CBP-2023 BCP (common) | −0.125 | −0.346 | −0.231 |
| CBP-2023 MSCZ (common) | −0.223 | −0.076 | −0.104 |
| QCEW-2025 BCP (common) | +0.029 | −0.045 | −0.004 |
| QCEW-2025 MSCZ (common) | −0.179 | −0.036 | −0.095 |

Comparison to full-sample CBP BCP: the common-pairs restriction steepens the CBP BCP negative trend (avg −0.231 vs −0.163 in the full sample), while QCEW estimates remain near zero regardless of the common-pairs restriction. This confirms that restricting to the QCEW geography does not explain the CBP–QCEW divergence.

#### Comparison with Original Exchange Period

| Quantity | Original exchange | Extended (this study) | Source |
|----------|------------------|-----------------------|--------|
| CBP BCP h=0 (unwtd, full-window) | not available (ended 2016) | −0.103 (SE 0.064) | per_cell_coefs/cbp_bcp_unwtd_full_allYrs.csv |
| QCEW BCP h=0 (unwtd, full-window) | not available (ended 2019) | +0.029 (SE 0.072) | per_cell_coefs/qcew_bcp_unwtd_full_allYrs.csv |
| CBP BCP avg h=0–5 (unwtd, full-window) | −0.252 at h=5 endpoint | −0.163 avg, −0.252 at h=5 | per_cell_coefs/ |
| E2 pooled elasticity, CBP BCP | not available | −0.122 (SE 0.058) | e2_elasticity.csv |
| E2 pooled elasticity, QCEW BCP | not available | −0.043 (SE 0.039) | e2_elasticity.csv |

---

### Deviations and Limitations

1. **h=8 results extremely sparse and unreliable.** CBP BCP h=8: 2 events, SE≈0 (numerical artifact). CBP MSCZ h=8: 3 events. QCEW BCP h=8: 0 events (BLOCKER). QCEW MSCZ h=8: 2 events. These estimates should be treated as illustrative only.

2. **h=7 results weakly identified.** 4–13 events across datasets; SEs are large (0.274–1.116). The QCEW BCP h=7 estimate (−1.089, SE=1.116) is not statistically distinguishable from zero or from the h=6 estimate.

3. **h=6..8 uses varying-window, not full-window.** The h=0..5 headline estimates use the full-window restriction (obs with dif9 not NA). For h=6..8, the varying-window is used (obs with the specific horizon's dif not NA), since requiring all 9 post-event periods simultaneously would be overly restrictive. This means the h=6..8 and h=0..5 estimates are not fully comparable on a single sample.

4. **J-flag MSCZ exclusion remains a BLOCKER.** No staged county→CZ crosswalk is available to identify which commuting zones contain J-flagged counties.

5. **SEER population capped at 2022.** Employment-rate denominators and population weights for 2023–2025 hold each county at its 2022 value (no population fetch allowed).

6. **Rolling-start-year E2 figure uses full-panel estimates** (not separately estimated subsamples by start year). Documented in e2_rolling_start.csv.

---

### Artifacts

All artifacts from sessions 001–002 are reproduced under this session's results directory. New artifacts from session 003:

- `results/grid_h68_coefs.csv` — h=6..8 LP-DiD coefficients for all 32 cells (varying-window)
- `results/per_cell_coefs_h68/` — per-cell CSV files for h=6..8
- `results/common_pairs_summary.csv` — counts of pairs common to CBP and QCEW
- `results/common_pairs_grid.csv` — 32-cell summary for common-pairs restriction
- `results/per_cell_coefs_common/` — per-cell CSVs for common-pairs variant
- `results/event_list_cbp_2023.csv` — updated with `max_supported_horizon` column
- `results/event_list_qcew_2025.csv` — updated with `max_supported_horizon` column
- `results/grid_results_32row.csv` — updated with `max_horizon_computed` column
- Updated figures (h=0..8 in headline cell plots, with dashed extension for h=6..8)
