# CONTINUATION: an earlier session of study '001-living-update' in this run's followup/ is incomplete.
# Find it, reuse every completed artifact, and finish ONLY the remainder per its spec below.

# Living update: the exchange's grid through 2023 (CBP) and 2025 (QCEW)

The JNR–DRBS–rejoinder exchange ends its data in 2016 (CBP) and 2019 (QCEW). Since then
the federal minimum has stayed $7.25 while the $15 wave created the largest and
best-placed cross-border contrasts in the designs' history. This study carries the
exchange's own designs forward on both sides' preferred data and specifications.

Read first: `shared-data/recency/recency-research.md` (the design landmines live there),
the run's operator notes, and the replication's verified R port (the reference
implementation for every era; its C3/C4/C18 partials are a figure-axis bug, not a data
or estimation defect).

Framing rules (binding): BOTH sides of the exchange get their preferred specification in
every cell of the grid — JNR's CBP and full-window LP-DiD, DRBS's QCEW and
varying-window LP-DiD, both geographies (multi-state commuting zones and border county
pairs), both weightings — and no cell is dropped for its answer; every pooled estimate
prints its per-horizon weight profile next to it; outputs carry numbers and construction
facts, never verdict language about either side; every hand-coded minimum-wage row cites
its staged source; a data-regime splice is documented where it happens, never smoothed
over; `remaining` truthful.

## Items

1. **Panel builds.**
   a. CBP county×restaurant-industry panel 1990–2023: extend the deposit's build
      (JNR-2024 deposit carries the 1990–2016 construction) — the base is `shared-data/data/deposit-jnr-2024-4UNYO5/JNR_replication_files/data/cbp/cbp_county_1990_2016.dta` as shipped; do NOT re-run the AADHP from-raw build with the staged `shared-data/data/cbp/cbp17co.zip`–`cbp23co.zip`. Post-2016 cells use published noise-infused
      employment (keep the G/H/J flags as columns); document the 2016/2017 splice in the
      build log and in a one-table splice memo (cell counts, flag shares by year for the
      restaurant industry). The industry coding follows the exchange's own (match the
      deposit's NAICS handling exactly; note the NAICS-2017/2022 stability check from
      recency research).
   b. QCEW county×NAICS-722 annual panel 1990–2025: staged singlefiles 1990–2019 (`shared-data/data/qcew/`) plus
      the staged BLS API slices (`shared-data/data/qcew/by_industry_722/`, annual averages 2014–2025;
      county×722 annual rows are `agglvl_code` 75, `own_code` 5, `qtr` "A"; singlefiles are canonical for ≤2019 and API slices are used for 2020–2025 only; on the 2014–2019 overlap, assert exact equality of `annual_avg_emplvl` on non-suppressed common county cells, and on failure report mismatch count and max |diff|, proceed on the singlefiles, and document the discrepancy in the splice memo).
   c. Minimum-wage panel: VZ v1.4.0 (staged at `shared-data/data/minwage/`) through 2022-12-31, hand-extended monthly
      to 2026-06 from `shared-data/mw-sources/` (DOL history + DOL current + NCSL
      snapshots): one CSV, one row per state×change, columns incl. source file and
      cross-check status; discrepancies between the three sources resolved explicitly or
      flagged. Substate minimums out of scope (as in the exchange). Cross-check rules: code the statutory effective date, never announcement or enactment; where exactly two sources agree, adopt the majority value and record the dissenting source and its value in the row; where no two agree, mark the row UNRESOLVED, exclude that state from event construction from the disagreement date forward, and report every grid cell it affects as a blocker; include only changes with a determined dollar amount effective on or before 2026-06-30 (an undetermined indexed amount ends that state's series at the last determined change, noted in the CSV). Splice consistency: the monthly→annual aggregation must match the convention of the deposits' `mw_state_annual_vz` (state the convention in the CSV header), and for every state whose 2022 value appears in an extension source, assert equality with VZ's 2022 value and report any mismatch.
   d. Connecticut rule, identical in both arms: drop CT-involved pairs/zones from any
      event window that crosses the geography break (CBP: data years 2022+; QCEW: data years 2024+). CT planning-region rows (CBP fipscty 110–190; QCEW area_fips 09110–09190) never merge to the exchange's county geography: keep them in the raw panels, exclude them from every pair/zone sample, and count them in the splice memo;
      count and report what is dropped.
2. **Event construction.** Rebuild the event sets under the exchange's shared event definitions (DRBS's published filters plus the documented overrides: Vermont 2015, Oregon 2003, Rhode Island 2004, and Vermont 2018 / Delaware–New Jersey 2019 in the QCEW arm) over the extended panels, under BOTH sample constructions (each dataset's own pairs, and the rejoinder's common-pairs restriction as a reported variant of the headline cells); identify all new
   2017–2023(CBP)/2017–2025(QCEW) events; print the event list with each event's
   minimum-wage path (ramps flagged) and the maximum horizon each window supports (a binding column — item 3 reads it), plus the count of events/pairs dropped by the CT rule. Note which
   old truncated events (e.g. DE/NJ 2019) now have full windows.
3. **E1 — the event-study grid.** LP-DiD event studies over the full grid:
   {CBP-2023, QCEW-2025} × {MSCZ, BCP} × {unweighted, population-weighted} ×
   {full-window, varying-window} × {all years, excluding 2020–21}; horizons h=0 through min(8, the event list's max-supported-horizon column); reporting fewer horizons than the event list supports makes the missing horizons not-computed cells with blockers under item 6. Every pooled estimate ships with its per-horizon weight decomposition. Outcomes per cell: log employment (the extension era's headline outcome) and log employment rate; SEER population is staged only through 2022 (`shared-data/data/deposit-drbs-GTOOOC/data/raw/other/us.1969_2022.19ages.adjusted.txt`), so employment-rate denominators and population weights for 2023–2025 hold each county at its 2022 value — disclosed in the report; no population fetch. One results CSV enumerating ALL 32 grid cells (2 datasets × 2 geographies × 2 weightings × 2 windows × 2 COVID rules), exactly one row per cell including every not-computed cell with its exact blocker string — the writer must assert row count == 32 before writing; per-cell event-study coefficient
   CSVs; figures for the four headline cells, defined as {CBP-2023, QCEW-2025} × {MSCZ, BCP}, unweighted, full-window, all-years; every figure sets explicit y-limits covering all plotted coefficients (the port's figure1.R:91 default-axis bug must not recur).
4. **E2 — the continuous arm.** The pair–period continuous elasticity design (the
   DLR/JNR specification as implemented in the verified replication port) on both
   extended panels, both geographies; plus DRBS's rolling-start-year figure extended to
   the new end years. This arm carries the indexed-ramp variation the discrete filters
   handle awkwardly; say so in the write-up.
5. **Noise-regime checks.** (a) J-flag-exclusion robustness for every post-2016 CBP
   cell; (b) the 2014–2016 triple-overlap comparison (deposit's AADHP-imputed CBP vs
   published CBP vs QCEW) quantifying the data-regime gap on common cells.
6. **Honest-partial rule.** If a grid cell cannot be computed from staged data, the cell
   is reported as not-computed with the exact blocker; no silent substitution.

## Deliverables

report.md; findings.md; result_card.json (status, headline; `remaining` must name every not-computed grid cell and every listed deliverable not produced); the
grid results CSV; per-cell coefficient CSVs; the event list CSV; the MW extension CSV
with sources; the splice memo (computed by script from the built panels — every count and flag share in it must be reproducible from the panel files it names, never transcribed prose); the weight-decomposition table (assert each pooled estimate's horizon weights sum to 1); the E2 elasticity CSV and rolling-start-year CSV; the item-5 CSVs (J-flag robustness; triple-overlap comparison); figures for headline cells.

## Rules

Foreground only; NO fetches (panels, deposits, flags, MW snapshots all staged — anything
missing is item 6, not a download); `--timeout 21600`. Continuation:
001-living-update-cont.