# CONTINUATION: an earlier session of study '003-referee' in this run's followup/ is incomplete.
# Find it, reuse every completed artifact, and finish ONLY the remainder per its spec below.

# Corrective study: 003-referee-response — pandemic outcome-years, the splice seam, and the comparisons the units allow

Two referee reports on the public page (staged at `shared-data/review/referee.md` and
`shared-data/review/cold.md` — read both fully; the referee's row counts cite exact
files) found the page's strongest material rests on rows where two confounds peak,
untested: (1) the late horizons (years 4–8) are substantially pandemic outcome years
(33–52% of CBP border treated rows at h=5–6 land in 2020–21; the QCEW's lone
significant negative at h=6 is 34% 2020–21 outcomes), and the cohort-exclusion variant
cannot touch them; (2) every h-year CBP difference straddling 2016/2017 embeds the
imputed-vs-published 0.30 log-point county-specific gap (62% of treated rows at h=5),
and the J-flag check tests noise, not the seam. This study runs the two missing tests
and produces the unit-consistent comparison numbers. Live prior studies: 007 > 006
(001–005 superseded).

Framing rules (binding): both sides' specifications stay symmetric in every new cell;
every sensitivity row labelled by exactly what varies; comparisons to the paper are
made in ONE unit (per log point, via the paper's own first stage) or direction-only;
`remaining` truthful.

## Items

1. **Outcome-year pandemic exclusion** (referee concern 1): re-run the four headline
   cells (unwtd, full-window, both datasets × both geographies) dropping OUTCOME years
   2020–21 (a filter on outcome year in 007's 06_lpdid_grid_h8.R, not on cohorts),
   h=0–8; and report the late horizons (h=4–8) split by cohort group (pre-2010 vs
   2013–2017). One CSV with original/excluded/split columns and treated-row counts per
   cell. State plainly in findings.md whether the CBP late-horizon deepening and the
   QCEW h=6 negative survive.
2. **Splice-seam test** (concern 2): from 006's triple_overlap_matched.csv compute each
   county's imputed-vs-published gap (2014–16 mean); (a) test whether the gap differs
   within border pairs by treatment side (the direct confound test); (b) re-estimate
   the CBP border cells with the published segment rescaled by each county's gap
   (counties lacking an overlap gap: state the rule). One CSV + verdict sentences.
3. **Unit-consistent comparisons** (concern 3 + cold problem 1): compute the paper's
   implied first stage from its own numbers (pooled −0.074 rate effect / elasticity
   −0.329 ≈ 0.225 log points; verify from the replication outputs), convert the paper's
   five-year dummy coefficients to per-log-point, and output one small CSV giving the
   like-for-like rows (paper converted vs extension) for the comparisons the page
   makes; the honest "steeper/shallower" verdicts.
4. **Count and label fixes needing data** (concerns 5, 6; smaller points): the true
   distinct pair counts (1,147 CBP / 420 QCEW / CZ-pair count re-derived); the exact
   per-horizon sign/CI table for the QCEW border arm so the page can say
   "distinguishable from zero at year six only"; the corrected S-code/Census-flag
   counts (2,858); the 228-rows-at-h6 cohort composition (how many from 2013–2017,
   verify); the correct no-op reason for the 2020-cohort exclusion (full-window
   arithmetic); headline means with SEs (or the year-5/8 contrasts with printed SEs).
5. **E2 relabel support** (concern 4): confirm from 07_e2_continuous.R what the
   continuous arm estimates (DRBS pooled/elasticity spec on the stacked event sample)
   so the page can describe it truthfully; if estimating actual DLR 2010 TWFE on the
   extended panel is feasible within the timeout from the staged panels, run it for the
   border pairs as one labelled row; else record the blocker.
6. `remaining` truthful.

## Deliverables

results/: pandemic_exclusion_grid.csv; cohort_split_h48.csv; splice_gap_withinpair.csv;
splice_rescaled_cells.csv; units_comparison.csv; counts_and_cis.csv; e2_relabel_note
(+ optional dlr_twfe_row.csv); findings.md with page-ready replacement sentences;
report.md; card_corrections.csv; result_card.json.

## Rules

Foreground only; NO fetches (panels and overlap files staged in 006/007 workspaces);
`--timeout 14400`. Continuation: 003-referee-cont.