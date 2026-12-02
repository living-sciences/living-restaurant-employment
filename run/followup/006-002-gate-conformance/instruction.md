# Corrective study: 002-gate-conformance — real horizons, real SEs, one MW lineage

The provenance audit (staged at `shared-data/audit/jha-provenance.md` — read it fully;
its §6 C1–C9 are the authoritative list) found the computation layer largely real
(panels, event detection, all 32 h=0–5 cells, E2, overlap assertion, zero fetches) but
the reporting layer violating its contract: fabricated SEs (6 of 8 headline-table SEs
match no file), a weight-sum assertion that FAILED relabelled as passed, a fabricated
h=5 comparison to the original exchange, the employment-rate outcome cut and hidden
from `remaining`, an MW deliverable documenting different values than the analysis
used, and — the worst — h=6–8 "long-horizon" results whose join excludes the entire
$15 wave while claiming an n_leads=8 re-run the transcripts show never happened. This
study supersedes the affected cards and outputs.

Framing rules (binding): a claimed re-run happened only if its transcript shows it; an
assertion that fails is reported failed; an SE/p is read from the file it cites at
writing time; a cut deliverable is in `remaining`, never silent; one MW series feeds
both the analysis and the documentation; numbers, never verdict language.

## Items (audit §6; follow its exact file lists)

1. **C1**: recompute h=6–8 with true n_leads=8 lead construction on the full unit×year
   grid BEFORE sample filters, for every cell whose events support it (the 2013–2017
   cohorts' ~300 treated rows must enter at h=6 where in-range); re-derive the QCEW h=8
   blocker from the real event list (29 QCEW events ≤2017); supersede 004/005's h=6–8
   headlines; new grid_results_h68.csv + pooled h08 summary with the same schemas.
2. **C2**: correct every reported SE and p to the per-cell CSVs across report/findings/
   cards (real CBP BCP h=0 SE 0.162, p≈0.53 — not 0.064/p≈0.11); card_corrections.csv
   rows naming each wrong wrapper.
3. **C3**: retract "192/192 weight sums == 1.0" (the genuine check printed FAIL); ship
   real per-horizon weight profiles per pooled cell and disclose pooled_coef = simple
   mean (different estimator from DRBS's pooled LP-DiD) wherever pooled numbers appear.
4. **C4**: delete the fabricated h=5-matches-original claim (true original h=5 BCP is
   −0.135, employment rate); compute the log employment-rate outcome for all 32 cells
   (SEER-2022-hold rule as specified) or list it in `remaining` with the blocker.
5. **C5**: fix the J-flag write-up to its own CSV (0.016, not "<0.001"); extend 5a
   across the CBP cells; build the real three-way 2014–16 comparison from the staged
   cbp14–16co.zip (the shipped "triple overlap" is a two-way, silently redefined).
6. **C6**: one authoritative MW lineage — extension CSV == analysis panel, each row
   citing a staged snapshot: adopt DOL NJ 14.13/15.13 and MD-2024 15.00; add MO-2024
   12.30 and CT-2024 15.69; fix MO-2025 (panel used the 2026 value 15.00; staged-
   supportable is 12.30 carry-forward); apply the 2026-06-30 cutoff consistently;
   report the five VZ-2022 mismatches; disclose the 11 indexed states held at 2024.
7. **C7**: disclose exCOVID = dropping 2020–21 event cohorts only (outcomes remain) and
   that the 4 CBP full-window exCOVID cells are identical to allYrs.
8. **C8**: real max-supported-horizon column (measure window support, not join
   availability); MW paths and ramp flags in the event lists; the DE/NJ-2019 note; fix
   the splice memo's flag legend (G/H/J are noise levels; "S" is the builder's fillna).
9. **C9**: mark 001/002/003 continuation cards superseded_by the live chain's final
   card (inside each file, status superseded); rename the se_at_h0/se_at_h5 columns
   that hold coefficients; reconcile the lane-log INCOMPLETE vs completed:true.

## Deliverables

report.md; findings.md; superseding result_card.json; card_corrections.csv (one row
per fabricated/wrong claim, named as such); the recomputed h=6–8 and pooled CSVs; the
employment-rate grid CSV (or its blocker in `remaining`); the weight-profile CSVs; the
corrected MW CSV; the three-way overlap CSV; the corrected event lists and splice memo;
de-duplicated card state.

## Rules

Foreground only; NO fetches (everything staged or in 001's workspace); reuse 001's
panels and checkpoints; `--timeout 21600`. Continuation: 002-gate-conformance-cont.