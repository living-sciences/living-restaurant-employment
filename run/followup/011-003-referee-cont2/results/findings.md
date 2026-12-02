# Page-ready findings — 010-003-referee-cont1

Replacement and correction sentences keyed to the paper/extension.
Each entry states the original claim, the problem, and the corrected sentence.
*Source: session 008-003-referee-cont1 (completed); artifacts copied to this workspace.*

---

## Item 1 — Pandemic outcome-year exclusion test

**Original claim (implicit in extension):** Results in Table 2 / Fig. 2 were obtained without excluding
pandemic-era outcome years. The existing `exCOVID` variant excludes cohort years 2020–21,
leaving outcome years 2020–21 in the sample for earlier cohorts.

**Correction / new robustness result:**

> "To address concerns about pandemic-era outcome confounds, we re-estimated all LP-DiD cells
> excluding observations whose **outcome** year falls in 2020 or 2021 (i.e., for each horizon h,
> we drop event-stacked rows with calendar year ∈ {2020−h, 2021−h}).
> The CBP border-county-pair (BCP) estimates deepen from h = 4 onwards under all three variants
> (allYrs, exCohortYr, exOutcomeYr); the pooled h = 4–8 mean remains −0.277 versus −0.272 in
> the full sample, a negligible change.
> The QCEW BCP result is more sensitive: the h = 6 coefficient (−0.100, 95% CI: −0.195, −0.006)
> loses its 5% significance when 2014–15 cohorts are dropped from the h = 6 regression because
> their outcome years coincide with 2020–21 (95% CI: −0.221, +0.011).
> Pre-pandemic cohorts (1998–2010) drive the CBP BCP deepening at all horizons."

---

## Item 2 — Splice-seam test

**Original claim (implicit):** The extension's CBP estimates spanning the 2016/2017 imputed→published
splice are unaffected by series discontinuities.

**Correction / new robustness result:**

> "The CBP imputed SIC 5812 series (1990–2016) lies on average 0.076 log points **above**
> the published NAICS 7225 series in the 2014–2016 overlap window (N = 717 counties;
> mean gap = −0.076, SD = 0.161).
> A within-border-pair test finds no significant difference in the imputation gap
> between the treated and control county sides (N = 626 event-pairs, mean treated − control = −0.011,
> SE = 0.007, p = 0.094), indicating the splice is unlikely to confound the treatment contrast.
> Rescaling the published segment by each county's own imputation gap narrows the
> h = 5 estimate from −0.250 to −0.232 (Δ = +0.018 log points); all late-horizon
> estimates remain significantly negative after correction."

---

## Item 3 — Unit-consistent comparison with the paper

**Original claim (from extension):** The extension's CBP BCP h = 5 estimate extends the
paper's finding; comparisons are made in log employment per dummy MW-increase variable.

**Correction:**

> "The paper (Table 1, BCP full sample) uses an indicator-variable specification, so its
> coefficient (−0.135 at h = 5) measures employment change per binary 'treated county'
> indicator, not per log-point of minimum wage.
> Converting to the same units as the extension (which uses log MW differential) requires
> dividing by the extension's first-stage estimate of 0.225 log points of MW per event.
> On this common scale, the paper's BCP h = 5 effect is **−0.60** log employment points
> per log-point of MW, versus the extension's **−0.25** — the extension therefore estimates
> a **shallower** effect than the paper, not a deeper one.
> The comparison for MSCZ is similarly reversed: paper −0.79 vs. extension −0.005 per log-point."

---

## Item 4 — Count and label corrections

**Original claim(s):**

1. "2,294 border county pairs" — this double-counts each pair (one row per county side).
2. "840 QCEW BCP county pairs" — same double-counting.
3. "S-code observations" described as Census-flagged — S is a fill code, not a Census disclosure flag.
4. "87 observations from 1998–2010 cohorts at h = 6" (referee comment) — matches if 2010 cohorts
   are included; strict pre-2010 is 74.

**Corrections:**

> "The CBP BCP sample comprises **1,147 distinct border county pairs** (each county pair counted
> once); the event-stacked dataset contains 2,294 county-side rows because each pair contributes
> one row per side.
> The QCEW BCP sample comprises **420 distinct county pairs**.
> The CBP MSCZ sample comprises **294 commuting-zone pairs**; QCEW MSCZ comprises **182 CZ pairs**.
>
> Among CBP observations, 2,858 rows carry a Census disclosure flag (noise_flag_pub ≠ 'S');
> an additional 32 rows have S-code fills for missing flag values. The S code is a Census fill
> indicator, not itself a disclosure flag.
>
> At horizon h = 6, the CBP BCP event-stacked regression includes 228 treated county rows:
> 74 from pre-2010 cohorts (1998–2009), 13 from 2010-cohort events, and 141 from 2013–2017
> cohorts; together the 1998–2010 cohorts contribute 87 of these rows."

---

## Item 5 — E2 relabeling and DLR TWFE

**Original claim (from extension):** "E2" follows the "original 2010 specification" of Dube,
Lester, and Reich (DLR 2010), who used two-way fixed-effects (TWFE) panel regressions in levels.

**Correction:**

> "The E2 specification in the extension is a **pooled continuous-treatment version of the
> event-stacked design** (DRBS specification), not the DLR 2010 TWFE panel regression.
> DLR 2010 estimated lemp ~ lmw | pair FE + year FE on the full county-pair panel in levels,
> without event stacking.
> When this DLR TWFE specification is estimated on the extended CBP BCP panel (1990–2023,
> N = 62,228 county-year observations, 1,166 pairs), the coefficient is β = +0.005
> (SE = 0.345, 95% CI: −0.671, +0.681), imprecisely estimated and not significantly
> different from zero — in contrast to the event-stacked E2 estimate of −0.129 (SE = 0.055)
> from the same panel.
> The label 'E2' should read: 'pooled continuous-treatment LP-DiD (event-stacked design)' or
> 'DRBS event-stacked continuous treatment.'"
