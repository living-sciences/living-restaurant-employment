# Study 010-003-referee-cont1: Referee Response Analyses (Continuation)

**Study:** Continuation of 003-referee-response follow-up for the minimum-wages-and-restaurant-employment paper  
**Items:** Five analyses addressing two referee reports  
**Data:** CBP (1990–2023), QCEW (1990–2025), border-county-pair (BCP) and metro-zone (MSCZ) designs  
**Completed:** 2026-12-02  
**Prior session:** 008-003-referee-cont1 (completed all items; this session consolidates deliverables)

---

## Question

Two referee reports found that the extension's strongest material rests on rows where two confounds
peak, untested: (1) the late horizons (h=4–8) are substantially pandemic outcome years, and (2)
every h-year CBP difference straddling 2016/2017 embeds the imputed-vs-published splice gap.
This study ran five analyses to address these concerns: pandemic outcome-year exclusion; splice-seam
test; unit-consistent comparisons with the paper; count and label corrections; and E2 relabeling.

---

## Approach

All computations were performed in session 008-003-referee-cont1 and are reused here:

- **Item 1 (pandemic exclusion):** R script `01_pandemic_exclusion.R` added an `exOutcomeYr` variant
  to 007's LP-DiD grid, dropping event-stacked rows where the calendar year satisfies
  g ∈ {2020−h, 2021−h} at each horizon h. Results: `pandemic_exclusion_grid.csv`,
  `cohort_split_h48.csv`.
- **Item 2 (splice seam):** Python script `02_splice_seam.py` and `02b_splice_withinpair.py`
  computed county-level imputed-vs-published gaps from 006's `triple_overlap_matched.csv` and
  tested the within-pair gap difference. R script `02c_splice_rescaled.R` re-estimated CBP BCP
  with the published segment adjusted by each county's own gap. Results: `splice_gap_county.csv`,
  `splice_gap_withinpair.csv`, `splice_rescaled_cells.csv`.
- **Item 3 (unit-consistent comparisons):** Python script `03_items_345.py` computed the paper's
  implied first stage (0.225 log-pts MW per event) and converted both sides to per-log-MW-pt.
  Result: `units_comparison.csv`.
- **Item 4 (count/label corrections):** Same script derived distinct pair counts, confirmed the
  2,858 Census-flag count and 228-row h=6 composition. Result: `counts_and_cis.csv`.
- **Item 5 (E2 relabel):** Script confirmed E2 is DRBS event-stacked, not DLR TWFE. DLR TWFE
  was estimated on the full CBP BCP panel as lemp75 ~ lmw | pair FE + year FE. Results:
  `e2_relabel_note.csv`, `dlr_twfe_row.csv`.

---

## Results

### Item 1 — Pandemic outcome-year exclusion

**CBP BCP:** The deepening pattern at h=4–8 is completely robust. The pooled h=4–8 mean changes
from −0.272 (allYrs) to −0.277 (exOutcomeYr), an increase of −0.005 log points. All h=4–8
confidence intervals continue to exclude zero. Pre-2010 cohorts (1998–2009) drive the effect
at all horizons; at h=5, the pre-2010 cohort estimate is −0.474 (SE=0.171) versus 2013–2017
cohorts at −0.105 (SE=0.098).

**QCEW BCP:** The only significant horizon in the allYrs sample is h=6 (β=−0.100, SE=0.048,
95% CI: −0.195, −0.006). When outcome years 2020–21 are excluded (exOutcomeYr), the h=6 estimate
becomes β=−0.105, SE=0.059, 95% CI: −0.221, +0.011 — the CI now barely includes zero, losing
5%-level significance.

**Verdict:** CBP BCP deepening is robust. QCEW BCP h=6 significance is fragile; it depends
on 2014–15 cohort events whose h=6 outcome years fall in 2020–21.

| Variant | CBP BCP h=4 | h=5 | h=6 | h=7 | h=8 | Pooled h=4–8 |
|---------|-------------|-----|-----|-----|-----|--------------|
| All years | −0.300 | −0.250 | −0.228 | −0.290 | −0.290 | −0.272 |
| Excl. cohort yrs 2020–21 | −0.300 | −0.250 | −0.228 | −0.290 | −0.290 | −0.272 |
| Excl. outcome yrs 2020–21 | −0.308 | −0.251 | −0.231 | −0.264 | −0.270 | −0.277 |

### Item 2 — Splice-seam test

Using 717 counties with both imputed and published data in 2014–2016:
- Mean gap (lemp75_pub − lemp75_imp): **−0.076** (SD=0.161)

Within-pair test (626 event-pairs):
- Mean difference (treated − control): **−0.011** (SE=0.007)
- 95% CI: (−0.024, +0.002), t = −1.679, p = 0.094 — **not significant**

Splice-corrected estimates (CBP BCP, h=4–8):

| Horizon | Original | Rescaled | Δ |
|---------|----------|----------|---|
| h=4 | −0.300 | −0.274 | +0.026 |
| h=5 | −0.250 | −0.232 | +0.018 |
| h=6 | −0.228 | −0.211 | +0.017 |
| h=7 | −0.290 | −0.274 | +0.016 |
| h=8 | −0.290 | −0.269 | +0.021 |

All late-horizon estimates remain significant (95% CIs exclude zero) after splice correction.

### Item 3 — Unit-consistent comparison with the paper

Paper's implied first stage: −0.074 / −0.329 = **0.225 log points** of MW per binary event.

| Specification | Coef. (original units) | Per log-pt MW | Scale |
|---------------|------------------------|---------------|-------|
| Paper BCP h=5 | −0.135 (binary) | **−0.600** | paper |
| Extension BCP h=5 | −0.250 (continuous) | **−0.250** | extension |
| Paper MSCZ h=5 | −0.177 (binary) | **−0.787** | paper |
| Extension MSCZ h=5 | −0.005 (continuous) | **−0.005** | extension |

**The extension estimates a shallower effect than the paper on a per-log-MW-point scale.** The
comparison sentence "the extension finds effects as large or larger than the paper" is incorrect.

### Item 4 — Count and label corrections

| Sample | Distinct pairs (correct) | County-side rows |
|--------|--------------------------|-----------------|
| CBP BCP | **1,147** | 2,294 |
| QCEW BCP | **420** | 840 |
| CBP MSCZ | **294 CZ pairs** | — |
| QCEW MSCZ | **182 CZ pairs** | — |

- Census-flagged rows (true disclosure flag): **2,858**
- S-code rows (Census fill for missing flag): **32** (not Census-flagged)
- h=6 composition: 74 pre-2010 + 13 from 2010 cohort + 141 from 2013–2017 = **228 total**

### Item 5 — E2 relabeling and DLR TWFE

E2 is a **pooled continuous-treatment event-stacked LP-DiD** (DRBS specification), not DLR 2010 TWFE.

DLR TWFE on CBP BCP panel (N=62,228, 1,166 pairs):
- β = **+0.005** (SE=0.345, 95% CI: −0.671, +0.681) — imprecisely estimated, not significant

Event-stacked E2 (CBP BCP): −0.129 (SE=0.055) — 6× more precise.

The label 'E2' should read: **"pooled continuous-treatment LP-DiD (event-stacked design)"**.

---

## Deviations and limitations

1. **exCohort identical to allYrs at h=4–8 for CBP BCP:** The 2020–21 cohort events have no
   full 5-year outcome window in CBP (data ends 2023); no 2020–21 cohort events exist in the
   CBP BCP full-window sample. This is expected behavior, not an error.
2. **Splice correction fallback:** 429 counties lacking 2014–16 overlap data use the cross-county
   mean (−0.076) as their gap estimate. The result is thus a partial correction; a sensitivity
   with these counties excluded was not separately tabulated.
3. **DLR TWFE noisiness:** The DLR TWFE in levels is 6× noisier than event-stacked (SE 0.345
   vs 0.055); the imprecise zero is expected and consistent with DLR's own finding that TWFE
   is less efficient than border-pair differencing.
4. **h=6 cohort split ambiguity:** The referee's figure of "87 pre-2010 cohorts" includes the
   2010 cohort (74 strict pre-2010 + 13 from 2010 = 87); both counts are reported.
5. **QCEW horizons sign table:** Available in `qcew_bcp_horizons_signtable.csv`; h=6 is the
   only horizon where the CI excludes zero in allYrs.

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
