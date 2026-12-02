# Study 008-003-referee-cont1: Referee Response Analyses

**Study:** Continuation of 009-003-referee follow-up for the minimum-wages-and-restaurant-employment paper  
**Items:** Five analyses addressing two referee reports  
**Data:** CBP (1990–2023), QCEW (1990–2025), border-county-pair (BCP) and metro-zone (MSCZ) designs  
**Completed:** 2026-12-02  

---

## Summary

Five referee-requested analyses were completed. The core finding is that the CBP BCP deepening
effect is robust across all robustness checks. Two corrections to the extension are required: the
comparison to the paper must use unit-consistent scales (the extension is shallower, not deeper,
than the paper), and the E2 label is incorrect (it describes an event-stacked continuous design,
not the DLR 2010 TWFE). The QCEW BCP h=6 significance is fragile to pandemic outcome-year exclusion.

---

## Item 1 — Pandemic outcome-year exclusion

### Background

The existing `exCOVID` variant in the extension excludes **cohort years** 2020–21 from the
event-stacked LP-DiD regressions. A referee pointed out that outcome years 2020–21 (not just
cohort years) may be contaminated by the pandemic, particularly at longer horizons. For example,
at horizon h=5, cohort year 2015 has outcome year 2020; at h=6, cohort year 2015 has outcome
year 2021. The `exCOVID` variant does not remove these observations.

### New variant (exOutcomeYr)

For each horizon h, we drop event-stacked rows where the calendar year (= cohort year g) satisfies:
g ∈ {2020−h, 2021−h}.

This removes rows where the reference year is g and the outcome year g+h falls in 2020–21.
The 2020–21 outcome years are most prevalent at h=5 (33% of treated rows) and h=6 (52%).

### Results

**CBP BCP:** The deepening pattern at h=4–8 is completely robust. The pooled h=4–8 mean changes
from −0.272 (allYrs) to −0.277 (exOutcomeYr), an increase of −0.005 log points. All h=4–8
confidence intervals continue to exclude zero. Pre-2010 cohorts (1998–2009) drive the effect
at all horizons; at h=5, the pre-2010 cohort estimate is −0.474 (SE=0.171) versus 2013–2017
cohorts at −0.105 (SE=0.098).

**QCEW BCP:** The only significant horizon in the allYrs sample is h=6 (β=−0.100, SE=0.048,
95% CI: −0.195, −0.006). When outcome years 2020–21 are excluded (exOutcomeYr), the h=6 estimate
becomes β=−0.105, SE=0.059, 95% CI: −0.221, +0.011 — the CI now barely includes zero, losing
5%-level significance. The exCohort variant (excluding cohort years 2020–21) does not affect
h=6 because h=6 events at cohort year 2020 would need data through 2026.

**Conclusion:** CBP BCP deepening is robust. QCEW BCP h=6 significance is fragile; it depends
on 2014–15 cohort events whose h=6 outcome years fall in 2020–21.

---

## Item 2 — Splice-seam test

### Background

The CBP SIC 5812 imputed series (1990–2016) is spliced to the published NAICS 7225 series
(2017+). A referee raised the concern that the splice could confound the LP-DiD estimates if
the imputation gap is correlated with the treatment indicator.

### (a) County-level imputation gap

Using the 717 counties with both imputed and published data in 2014–2016:
- Mean gap (lemp75_pub − lemp75_imp): **−0.076** (SD=0.161)
- The imputed series is on average 0.076 log points **above** the published series
- Coverage: 717 counties with own gap; 429 counties use cross-county mean (−0.076) as fallback

### (b) Within-pair splice test

For each of 626 event-pairs with gap data on both sides, we test whether the treated county's
imputation gap differs from the control county's gap.

- Mean difference (treated − control): **−0.011** (SE=0.007)
- 95% CI: (−0.024, +0.002)
- t = −1.679, p = 0.094

The gap is not significantly correlated with treatment assignment (p > 0.05). The splice is
unlikely to confound the treatment contrast.

### (c) Splice-corrected LP-DiD estimates

For each event cohort g ≤ 2017 at horizon h ≥ 2017−g, the dif variable straddles the splice.
We subtract each county's own gap from the dif variable for affected observations.

| Horizon | Original | Rescaled | Δ    |
|---------|----------|----------|------|
| h=4     | −0.300   | −0.274   | +0.026 |
| h=5     | −0.250   | −0.232   | +0.018 |
| h=6     | −0.228   | −0.211   | +0.017 |
| h=7     | −0.290   | −0.274   | +0.016 |
| h=8     | −0.290   | −0.269   | +0.021 |

All late-horizon estimates remain significant (95% CIs exclude zero) after splice correction.
The correction narrows the effect by ~0.016–0.026 log points.

---

## Item 3 — Unit-consistent comparison with the paper

### Background

The original paper (Table 1, BCP full-sample column) uses a **binary** treatment indicator:
the coefficient measures log employment change per "treated county" (binary event indicator),
not per log-point of minimum wage. The extension uses a **continuous** log MW differential.

### Conversion

The paper's first stage (from Table 1): minimum-wage effect coefficient = −0.074; MW elasticity
denominator from the paper's instrument = −0.329. First stage: **0.225 log points** of MW per
binary event.

| Specification | Coef. (dummy/continuous) | Per log-pt MW | Scale |
|---------------|--------------------------|---------------|-------|
| Paper BCP h=5 | −0.135 (binary)          | **−0.600**    | paper |
| Extension BCP h=5 | −0.250 (continuous)  | **−0.250**    | extension |
| Paper MSCZ h=5 | −0.177 (binary)         | **−0.787**    | paper |
| Extension MSCZ h=5 | −0.005 (continuous) | **−0.005**    | extension |

**Conclusion:** The extension estimates a **shallower** effect than the paper on a common scale.
The comparison sentence "the extension finds effects as large or larger than the paper" is
incorrect and must be revised.

---

## Item 4 — Count and label corrections

### Pair counts

The event-stacked dataset has one row per county side per event-year, so each county pair
contributes two county rows.

| Sample | Distinct pairs (correct) | County-side rows (not pairs) |
|--------|--------------------------|------------------------------|
| CBP BCP | **1,147** | 2,294 |
| QCEW BCP | **420** | 840 |
| CBP MSCZ | **294 CZ pairs** | — |
| QCEW MSCZ | **182 CZ pairs** | — |

### S-code vs Census flags

- Census-flagged rows (noise_flag_pub ≠ 'S'): **2,858**
- S-code rows (Census fill for missing flag): **32**

The S code (value 'S' in noise_flag_pub) is a Census fill indicator for rows with no flag
supplied; it is not itself a Census disclosure flag. The 32 S-code rows should not be described
as "Census-flagged."

### h=6 cohort composition

At h=6, the CBP BCP regression includes 228 treated county rows:
- Pre-2009 cohorts (1998–2009): 74 rows
- 2010 cohort: 13 rows
- 2013–2017 cohorts: 141 rows

The referee's figure of "87 pre-2010 cohorts" includes the 2010 cohort (74 + 13 = 87), which
is correct if the split is "2010 and before" vs. "2013 and after."

---

## Item 5 — E2 relabeling and DLR TWFE

### E2 is not DLR 2010 TWFE

The E2 specification in the extension is a **pooled continuous-treatment LP-DiD** on the
event-stacked dataset. Each observation is a county-year from an event window; the treatment
variable is the log MW differential. This is the DRBS event-stacked design, not the DLR (2010)
TWFE panel regression.

DLR 2010 TWFE is estimated as:
lemp75 ~ lmw | pair_id_num + year
on the full county-pair panel in levels (not differenced, not event-stacked).

### DLR TWFE estimation on the extended panel

Estimated on CBP BCP panel (1990–2023, 62,228 county-year observations, 1,166 pairs):
- β = **+0.005** (SE = 0.345, 95% CI: −0.671, +0.681) — imprecisely estimated, not significant

Estimated on QCEW BCP panel (1990–2025, 25,800 observations):
- β = **+0.185** (SE = 0.324, 95% CI: −0.450, +0.821) — not significant

The DLR TWFE in levels is much noisier than the event-stacked design because it does not control
for event-specific timing. The event-stacked E2 estimate (CBP BCP: −0.129, SE=0.055) is both
more precise and more negative.

### Revised label

E2 should be described as: **"pooled continuous-treatment event-stacked LP-DiD (DRBS design)"**,
not as the "original 2010 specification."

---

## Deliverables

| File | Description |
|------|-------------|
| `pandemic_exclusion_grid.csv` | 108 rows: 4 cells × 3 variants × 9 horizons |
| `pandemic_exclusion_summary.csv` | Per-cell summary across variants |
| `cohort_split_h48.csv` | Pre-2010 vs 2013–2017 cohort split at h=4–8 |
| `splice_gap_county.csv` | 717-county imputation gap table |
| `splice_gap_withinpair.csv` | Within-pair treatment vs control gap test |
| `splice_adjusted_lemp75.csv` | Splice-adjusted lemp75 for CBP panel |
| `splice_gap_coverage.csv` | Coverage summary for splice correction |
| `splice_rescaled_cells.csv` | Original vs splice-corrected LP-DiD estimates |
| `units_comparison.csv` | Paper vs extension on per-log-MW-pt scale |
| `counts_and_cis.csv` | True pair counts and h=6 CI |
| `qcew_bcp_horizons_signtable.csv` | QCEW BCP sign table across horizons |
| `e2_relabel_note.csv` | E2 specification description |
| `dlr_twfe_row.csv` | DLR 2010 TWFE estimates (CBP and QCEW BCP) |
| `fig1_cbp_pandemic_exclusion.png` | CBP BCP robustness figure |
| `fig2_splice_correction.png` | Splice correction comparison figure |
| `findings.md` | Page-ready replacement sentences |
| `card_corrections.csv` | Machine-readable correction list |
| `report.md` | This document |
| `result_card.json` | Chat-canvas result card |
