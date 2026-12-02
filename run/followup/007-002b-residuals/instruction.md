# Corrective residuals: 002b — MO-2025 panel fix, log reconciliation, reporting slips

The re-check (§7 of `shared-data/audit/jha-provenance.md` — read it and §6) verified
002-gate-conformance's core: real n_leads=8 rerun ($15-wave cohorts in-sample,
CBP BCP h=6 −0.228 independently recomputed), SEs/weights/rate-grid genuine, five old
cards superseded in-file. Three residuals remain (its R-list); this study closes
exactly those.

Framing rules (binding): a fix claimed is a fix executed and shown in its file; a
`remaining` list names what is actually undone; one MW lineage everywhere.

## Items

1. **R-1**: fix MO-2025 in the ANALYSIS panel (12.30 carry-forward, not the 2026 value
   15.00, matching the corrected MW CSV), rerun event detection and the affected
   QCEW-2025-endpoint grid cells plus the E2 continuous arm on the fixed panel; report
   before/after for every changed estimate (expectation per re-check: marginal; CBP BCP
   unaffected — verify, don't assume).
2. **R-2**: reconcile the lane-log INCOMPLETE vs completed:true in a correction row that
   points at the right place (the current report cites C9-01 which is the column
   rename — fix the pointer), and add the C7 disclosure note to the grid CSV header.
3. **R-3**: the four reporting slips — (a) C4 table h=8 rate value is the h=7 number
   (use real h=8 −0.236/0.086); (b) C5a baseline/excluded pairing made coherent;
   (c) data_regime_gap_summary.csv noise-flag counts recomputed from its own matched
   file; (d) item5b/item5c framing made consistent.
4. `remaining` truthful — if anything above is not done, it is named.

## Deliverables

results/: fixed panel hash note; rerun grid/E2 CSVs (before/after columns); corrected
report tables; card_corrections.csv rows; findings.md; report.md; result_card.json.

## Rules

Foreground only; NO fetches; reuse 006's workspace; `--timeout 10800`.
Continuation: 002b-residuals-cont.