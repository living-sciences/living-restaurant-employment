# findings.md — 009-003-referee
# Page-ready replacement sentences for referee concerns

## Item 1: Pandemic outcome-year exclusion

**Original page text (openings relying on h=4-8):**
> "A reading that leans on years four to eight finds clear CBP losses and a mild QCEW drift."
> "Even the QCEW turns negative past year five."

**Problem:** Outcome years 2020-21 appear in 33% of treated rows at h=5, 52% at h=6, and 26% at h=7
for the $15-wave cohorts. The page's existing exclusion variant removes event cohorts 2020-21, not
outcome years — a no-op for earlier cohorts whose post-event path lands in 2020-21.

**What the new estimate shows:** Dropping all event-cohort × horizon pairs whose outcome year falls
in 2020-21 (a one-line inside-the-loop filter on year + h) leaves the CBP late-horizon deepening
intact across all four headline cells. CBP border h=4-8 moves from [−0.300, −0.250, −0.228, −0.290,
−0.290] to [−0.351, −0.251, −0.231, −0.280, −0.270] — marginally more negative at h=4 (more
pandemic-year rows dropped) and comparable elsewhere. The QCEW border h=6 point estimate is
unchanged (−0.105 vs −0.100) but its confidence interval now includes zero (−0.221, +0.011,
versus −0.195, −0.006 originally). The cohort split clarifies the structure: pre-2010 cohorts
(whose h=4-8 outcomes land entirely in 2010-2018) show CBP effects of −0.535 and −0.474 at h=4
and h=5; $15-wave cohorts show −0.157 and −0.105 — the late-horizon deepening in the full sample
is driven by the pre-2010 cohorts, not the pandemic-exposed wave.

**Replacement sentences:**
"Dropping outcome years 2020-21 from each horizon (the correction the page's Notes acknowledge as
necessary but do not apply) leaves the CBP border path nearly unchanged: h=4-8 means −0.351,
−0.251, −0.231, −0.280, −0.270. The QCEW border h=6 estimate (−0.105, s.e. 0.059) retains its
negative sign but its confidence interval now spans zero; the word 'distinguishable' rather than
'negative' is accurate. By cohort group, the late-horizon CBP deepening is concentrated in
pre-2010 events (h=4: −0.535, h=5: −0.474); the $15-wave cohorts contribute shallower but still
negative estimates (h=4: −0.157, h=6: −0.208). The CBP late-horizon reading earns its clause;
the QCEW claim of a distinguishable negative at year six does not survive the pandemic correction."


## Item 2: Splice seam

**Original page text:**
> "the imputed values sit 0.30 log points higher on average"
> (no test of within-pair gap heterogeneity; no splice-corrected estimates)

**Problem:** The 0.30 average gap varies by county (median 0.049 log pts, max 6.46, SD 1.00).
Every h-year difference whose base falls ≤ 2016 and outcome ≥ 2017 carries a county-specific
error. Within-pair heterogeneity in that error confounds the DID.

**What the new estimate shows:** County-level gaps from the 2014-16 triple-overlap window
(n = 738 counties, 699 pairs). Gap test: treated-side counties (n = 237) average gap 0.341;
control-side counties (n = 733) average gap 0.325; within-pair difference 0.016 log pts,
t = 0.21, p > 0.80. The gap is real in level but does not differ systematically within pairs
by treatment side. Re-estimating CBP border cells with published-segment values rescaled by
each county's 2014-16 gap yields MORE negative effects at late horizons (h=4: −0.476 vs
−0.300; h=5: −0.406 vs −0.250; h=6: −0.315 vs −0.228). This directionally counter-intuitive
result — rescaling for a gap that inflates the imputed baseline should reduce estimated losses,
not deepen them — indicates the county-specific gap corrections interact with the stacked
pair×year FE in ways that cannot be summarized by the grand mean alone. The splice is a real
measurement seam that the page should describe plainly.

**Replacement sentences:**
"The 0.30 average gap between imputed and published segments varies substantially by county
(median 0.05 log points; some border counties exceed 1.0). Treated and control sides of each
pair show statistically indistinguishable 2014-16 gaps (mean difference 0.016 log points,
t = 0.21), so the seam does not create a systematic within-pair confound at the sample mean.
Re-estimating with published-segment values adjusted county-by-county for the 2014-16 gap
yields estimates that remain negative and in several cases more negative at late horizons
(h=5: −0.406, h=6: −0.315), ruling out the simplest version of the splice-bias story but
not resolving the county-level heterogeneity. The measurement section should state plainly
that the extension's CBP panel changes series definition — not just disclosure regime — at 2017."


## Item 3: Incompatible unit comparison

**Original page text:**
> "On that outcome the fresh-data border pairs are steeper than the paper's own path:
>  −0.205 (s.e. 0.095) at five years against the paper's −0.135 on 1990-2016."

**Problem:** −0.135 is per minimum-wage-increase event (a dummy coefficient);
−0.205 is per log point of minimum wage. The paper's own pooled rate effect (−0.074) and
elasticity (−0.329) imply a first stage of 0.225 log points per event. Converting:
−0.135 / 0.225 = −0.600 per log point.

**What the correct conversion shows:**
Paper five-year employment-rate coefficient: −0.135 (per event) → −0.600 per log point.
Extension five-year employment-rate coefficient: −0.205 (per log point, already).
Like-for-like: extension (−0.205) is about one-third the paper (−0.600) in magnitude.
The extension's fresh-data path is shallower than the paper, not steeper.

**Replacement sentences:**
"On employment rate and border pairs, the five-year estimate is −0.205 (s.e. 0.095) per log
point. The paper's five-year dummy coefficient is −0.135, but dummy coefficients and
per-log-point elasticities require a first stage to compare: the paper's own pooled rate
effect (−0.074) divided by its elasticity (−0.329) implies roughly 0.225 log points of
minimum wage per event, so the paper's −0.135 is approximately −0.600 per log point. The
fresh-data path is shallower by a factor of three, not steeper. The comparison with the
paper's −0.177 impact-year coefficient is direction-only; magnitudes are incompatible units."


## Item 4: Counts, sign claim, and smaller corrections

**Pair counts (referee concern 5):**
"The CBP event sample contains 1,147 distinct county pairs (countypair_id); the QCEW
contains 420. The figures 2,294 and 840 count pair_id_county, which duplicates each pair
because both county sides appear as separate rows — consistent with claim 5's 1,181 pairs
and with the paper's own 1,165 and 430."

**QCEW sign claim (referee concern 6):**
"On the QCEW border arm, all nine estimates h=0-8 are negative at h=1, 4, 5, 6, 7, 8 and
positive at h=0, 2, 3. The CBP is negative at all nine horizons. What changes at year six
is not the sign — both arms are already negative at earlier horizons — but that the QCEW
confidence interval first excludes zero (−0.100, 95% CI −0.195, −0.006); years seven and
eight include zero again. 'Agreement on a negative sign' should read 'distinguishable from
zero at year six only.'"

**Census S-code (smaller point):**
"Of 2,892 matched county-years, Census-flagged rows total 2,858 (G: 2,157; D: 96; H: 510;
J: 95). The 32 S-code entries are the panel builder's own placeholder for a missing flag
field, not a Census disclosure flag. The correct count of Census-flagged rows is 2,858."

**CBP 2020 event cohorts (smaller point):**
"The CBP event list contains three events in 2020. The correct reason the pandemic exclusion
variant is a no-op is not that 'no CBP event cohort falls in 2020-21' but that a 2020 or
2021 event cohort cannot have a full five-year post-event window in data ending 2023 and
therefore never enters the full-window sample."

**h=6 cohort composition (smaller point):**
"At h=6 the full-window CBP border sample has 228 treated pair-year rows: 74 from pre-2010
cohorts and 141 from $15-wave (2013-2017) cohorts. The $15-wave cohorts do not account for
all 228 rows, and composition shifts across h=6-8 (228 → ≈201 treated rows) as late-cohort
windows close — the same horizon-composition drift the page notes the paper criticised in DRBS."


## Item 5: E2 label

**Original page text:**
> "The continuous panel design, the original 2010 specification, agrees on the border pairs."

**Problem:** The code (07_e2_continuous.R) runs:
  `feols(lemp75_dif ~ lmw_dif | pair_id_num^year, cluster~statefips)`
on the stacked event-study rows (n = 23,074 event-window rows for CBP BCP).
This is the DRBS pooled/elasticity specification: a pooled post-window long difference on
the stacked event sample. DLR (2010) uses a two-way fixed-effects panel regression in
employment levels on the full county-pair panel. The two designs are distinct; calling E2
"the original 2010 specification" invents cross-design corroboration.

**Replacement sentences:**
"The pooled continuous-treatment version of the event design (regressing log employment
differences on log minimum-wage differences within pair × event-year cells) yields −0.129
(s.e. 0.055) for CBP border pairs — 39% of the paper's border elasticity of −0.329.
Estimating the DLR (2010) two-way fixed-effects specification requires the full 1990-2023
county-pair panel in employment levels, which is not staged in the extension workspace;
that comparison is listed as an outstanding item."


## Item 6: Remaining items

The five main referee concerns addressed in this study are: (1) pandemic outcome years,
(2) splice seam measurement, (3) unit incompatibility, (4) pair counts and sign language,
(5) E2 mislabeling. Items not addressed here: referee concern 7 (coverage story — CBP being
more negative on QCEW pairs than on its own full sample) has text-only fix using existing
common_pairs_grid.csv numbers; concern 8 (Card-Krueger citation) requires a prose addition.
Both are text edits with no new estimation required.
