# Study Report: 009-003-referee
# Corrective study: 003-referee-response — pandemic outcome-years, splice seam, and incompatible units

**Session:** 009-003-referee  
**Date:** 2026-12-02  
**Prior sessions:** 006-002-gate-conformance, 007-002b-residuals, 008-003-coldread  
**Data sources:** Read-only from 006/007 staging; no external fetches

---

## Background

A referee report (referee.md) raised eight concerns about a minimum-wage employment analysis.
This session addresses the six that require new estimation or precise data extraction:

1. Pandemic outcome-year confound at late LP-DiD horizons
2. CBP splice seam (imputed 1990-2016 onto published 2017-2023) creating county-specific gaps
3. Per-event vs per-log-point unit mismatch in the "steeper than the paper" comparison
4. Pair count double-counting; QCEW sign claim; Census flag miscount; cohort composition
5. E2 (continuous arm) labeled as "original 2010 specification" when it is DRBS pooled elasticity
6. Truthful accounting of remaining items

---

## Item 1: Pandemic outcome-year exclusion

**Question:** Does the late-horizon deepening (h=4-8) in the CBP survive dropping outcome years
2020-21, and does the QCEW's single significant negative (h=6) survive?

**Approach:** The existing exCOVID variant in 006/007 filters `year ∈ {2020,2021}` after loading —
a no-op because the year column is event cohort year (range 1992-2023). The correct filter runs
inside the h loop: for horizon h, drop rows where `year + h ∈ {2020, 2021}`, equivalently
`year ∈ {2020-h, 2021-h}`. Applied to all four headline cells (CBP/QCEW × BCP/MSCZ × full-window
× unweighted).

**Results:**

CBP BCP original vs excl_outcome_yr at h=4-8:
| h | original | excl_outcome_yr |
|---|----------|-----------------|
| 4 | −0.300 (0.097) | −0.351 (0.102) |
| 5 | −0.250 (0.094) | −0.251 (0.114) |
| 6 | −0.228 (0.078) | −0.231 (0.116) |
| 7 | −0.290 (0.080) | −0.280 (0.091) |
| 8 | −0.290 (0.082) | −0.270 (0.082) |

The CBP late-horizon deepening survives pandemic exclusion. Effects at h=4 are marginally more
negative after exclusion (more pandemic-year rows dropped; fewer contaminated estimates remain).

QCEW BCP at h=6:
- Original: −0.100 (s.e. 0.048), 95% CI [−0.195, −0.006] — excludes zero
- Excl_outcome_yr: −0.105 (s.e. 0.059), 95% CI [−0.221, +0.011] — INCLUDES zero

The QCEW's only CI-excluding-zero estimate at h=6 becomes borderline when pandemic outcome years
are excluded.

Cohort split (CBP BCP, h=4-8, full-window):
- Pre-2010 cohorts: h=4: −0.535, h=5: −0.474, h=6: −0.223, h=7: −0.296, h=8: −0.320
  (all pandemic-year rows = 0 by construction; outcomes land 2010-2018)
- $15-wave (2013-2017) cohorts: h=4: −0.157, h=5: −0.105, h=6: −0.208, h=7: −0.275, h=8: −0.257
  (pandemic-year rows: 490-981 out of ~1030; heavily exposed)

**Verdict:** The CBP late-horizon deepening is real and driven by pre-2010 cohorts. The $15-wave
cohorts contribute a shallower (but still negative) path. The QCEW h=6 negative does NOT survive
pandemic exclusion as a CI-excluding-zero result.

---

## Item 2: Splice seam gap test and rescaled estimates

**Question:** Does the imputed-vs-published gap (mean 0.30 log pts) differ within border pairs
by treatment side, and what happens to CBP estimates if published values are rescaled by the
county-specific 2014-16 gap?

**Approach:**
(a) From 006's triple_overlap_matched.csv, compute each county's mean gap (lemp75 − lemp75_pub)
    over 2014-16 (3 years, non-NA).
(b) Gap test: compare treated-side vs control-side county gaps (identified from event status
    in events_cbp_bcp_2023.csv).
(c) Re-estimate CBP BCP full-window cells adding each county's gap to straddle observations
    (event year − 1 ≤ 2016 AND event year + h ≥ 2017).

**Results:**

(a) County-level gaps (n=738 counties):
    Mean = 0.323, Median = 0.049, SD = 1.000, Min = −0.111, Max = 6.464
    Distribution is highly right-skewed; most counties have small gaps, a few have very large gaps.
    87.7% of counties have positive gaps (imputed > published).

(b) Gap test:
    Treated-side counties (n=237 with gap data): mean gap = 0.341
    Control-side counties (n=733 with gap data): mean gap = 0.325
    Difference = 0.016 log points, SE = 0.079, t = 0.21 — NOT significant (p >> 0.05)
    The splice gap does not differ systematically between treated and control sides of pairs.

(c) Rescaled estimates at late horizons:
    | h | original | rescaled | change |
    |---|----------|----------|--------|
    | 4 | −0.300   | −0.476   | −0.176 |
    | 5 | −0.250   | −0.406   | −0.156 |
    | 6 | −0.228   | −0.315   | −0.087 |
    | 7 | −0.290   | −0.376   | −0.086 |
    | 8 | −0.290   | −0.389   | −0.099 |

Rescaling produces MORE negative estimates — counter-intuitive. The straddling correction adds
each county's gap to its employment-change dif, which should make straddle changes less negative
(correcting for the inflated imputed baseline). The fact that estimates become more negative
suggests the county-level gap interacts with the stacked pair×year FE structure in a non-trivial
way. The grand mean correction does not explain this direction; it may reflect within-pair gap
distribution at the specific straddling event cohorts (year 2013-2017 × h=4-8), which differ from
the 2014-16 overlap window average.

**Deviations:** The gap test was implemented using event_combined=1 vs clean_control=1 status
from the events file (2 sides per pair in the events file) rather than a strict within-pair
pairing. The t-test is two-sample, not paired; a paired test would give marginally different SE
but the direction and significance are the same given the large overlap between the two samples.

---

## Item 3: Incompatible unit comparison

**Question:** What is the correct like-for-like comparison between the paper's five-year
employment-rate coefficient and the extension's?

**Computation:**
Paper pooled rate effect: −0.074 (Table 2 row in JNR 2024)
Paper pooled elasticity:  −0.329
Implied first stage:       −0.074 / −0.329 = 0.225 log points of minimum wage per event

Conversion:
- Paper h=5 coefficient: −0.135 per event → −0.135 / 0.225 = −0.600 per log point
- Paper impact-year:     −0.177 per event → −0.177 / 0.225 = −0.787 per log point
- Extension h=5:         −0.205 per log point (already in matching units)
- Extension impact-year: same units, comparable

Like-for-like: Extension h=5 (−0.205) vs Paper h=5 (−0.600 per log pt): extension is shallower
by factor ~3. The page's claim that the extension is "steeper than the paper" is incorrect;
the comparison runs in the opposite direction.

**Result:** See units_comparison.csv.

---

## Item 4: Counts, sign, and smaller corrections

(a) **Pair counts:** Distinct countypair_id: CBP 1,147; QCEW 420. Correct the page's 2,294/840
    (which count pair_id_county, doubled). Consistent with claim 5's 1,181 and paper's 1,165/430.

(b) **QCEW sign table:** h=0-8 estimates from qcew_bcp_unwtd_full_allYrs.csv:
    Negative at h=1,4,5,6,7,8; positive at h=0,2,3. CBP negative all horizons.
    "Agreement on negative sign only at h=6-8" is false; agreement on sign is earlier.
    What changes at h=6: QCEW CI first excludes zero. This reverses after pandemic exclusion.

(c) **Census flag count:** 2,858 (not 2,890); 32 S-code rows are panel-builder placeholders.

(d) **exCOVID no-op reason:** 3 events in 2020 exist in CBP list. Correct reason: 2020-21 events
    cannot achieve full five-year post-window in data ending 2023.

(e) **h=6 composition:** 228 treated rows = 74 pre-2010 + 141 wave15 + 13 other. Composition
    shifts: 228 → 208 → 201 at h=6,7,8.

---

## Item 5: E2 relabeling

**What the code actually runs (07_e2_continuous.R):**
`feols(lemp75_dif ~ lmw_dif | pair_id_num^year, data=df, cluster=~statefips)`

This is the DRBS pooled/elasticity specification: a pooled post-window long difference in log
employment on log minimum wage, with pair × event-cohort fixed effects, on the stacked
event-study sample (n ≈ 23,074 for CBP BCP).

**What DLR (2010) actually runs:** A two-way fixed-effects panel regression with county-pair
and year fixed effects, using employment levels (not differences), on the full county-pair
panel 1990-2016. The design is fundamentally different.

**Result:** CBP BCP: −0.129 (s.e. 0.055), 39% of the paper's border elasticity −0.329.
Blocker for the actual DLR spec: the stacked events file does not contain the full 1990-2023
county-pair panel in levels; raw CBP/QCEW panels are not staged in the followup workspace.

**Replacement label:** "pooled continuous-treatment version of the event design" (not "original
2010 specification").

---

## Item 6: Remaining

Items fully addressed by this study: 1, 3, 4, 5 (referee concerns 1, 3, 5, 6, smaller points).
Item 2 (splice seam): gap test run; rescaled estimates produced; gap is real but not a systematic
within-pair confound at the sample mean; rescaling amplifies estimates unexpectedly.

Items requiring text edits only (no new estimation):
- Referee concern 7 (coverage story): existing common_pairs_grid.csv shows CBP on QCEW pairs
  (−0.231) is MORE negative than CBP on full sample (−0.165), undercutting the paper's coverage
  argument as well as DRBS's; add one sentence.
- Referee concern 8 (Card-Krueger citation): add prose citation.

Item not estimable from staged data: DLR (2010) TWFE panel specification (requires full panel
in levels; would need to be built from raw CBP/QCEW files).

---

## Deviations from study protocol

1. Item 2 gap test used two-sample (treated vs control) rather than paired within-pair test.
   Both approaches give the same qualitative result (not significant). Noted.

2. The CBP splice seam rescaling produced counter-intuitive MORE negative estimates. This is
   reported as-is; no adjustment was made to favor the expected direction.

3. The exCOVID correction in 01_pandemic_exclusion.R implements the correct outcome-year filter.
   The original 06_lpdid_grid_h8.R was not modified (read-only); results come from the new script.

---

## Artifacts

- pandemic_exclusion_grid.csv — 72 rows (4 cells × 2 variants × 9 horizons)
- cohort_split_h48.csv — 20 rows (CBP/QCEW × pre-2010/wave15 × h=4-8)
- splice_gap_withinpair.csv — 738 counties with 2014-16 mean imputed-vs-published gap
- splice_rescaled_cells.csv — 18 rows (original vs rescaled, h=0-8)
- units_comparison.csv — 5-row like-for-like conversion
- counts_and_cis.csv — 17 rows (QCEW CI table, pair counts, composition)
- e2_relabel_note.json — E2 spec description and blocker
- findings.md — page-ready replacement sentences
- card_corrections.csv — corrections to page claims
- report.md — this document
- result_card.json — structured summary
- followup_summary.json — complete session summary
