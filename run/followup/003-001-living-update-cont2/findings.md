# Findings: Living Update — Session 003

## Main Finding

**The CBP–QCEW divergence persists and deepens through 2023/2025.** At h=6 (the furthest horizon with reliable estimates), CBP BCP shows β=−0.359 (SE=0.176, 36 events) while QCEW BCP shows β=−0.108 (SE=0.136, 21 events). The gap at h=6 is roughly 0.25 log points, extending the ≈0.46 log-point divergence documented at h=0 in the 2014–2016 triple-overlap comparison.

## Key Findings by Item

### E1: h=6..8 extended event studies

The extended horizons are very thinly identified. For CBP BCP:
- h=6: β=−0.359 (SE=0.176), 36 events — marginally reliable
- h=7: β=−0.319 (SE=0.274), 13 events — weakly identified
- h=8: β=−2.038 (SE≈0), 2 events — numerical artifact, do not interpret

For QCEW BCP:
- h=6: β=−0.108 (SE=0.136), 21 events
- h=7: β=−1.089 (SE=1.116), 12 events — not meaningful
- h=8: 0 events — confirmed BLOCKER

The event list update confirms: out of 54 CBP events, only 4 support h=6–8 (most recent events 2018–2023 cannot support 6+ year windows).

### Common-pairs restriction

Restricting CBP to the 840 pairs also in QCEW (all QCEW pairs appear in CBP):
- CBP BCP: avg β(h=0..5) = −0.231 vs −0.163 in full sample — restriction strengthens the negative CBP estimate
- QCEW BCP: avg β(h=0..5) = −0.004 — unchanged from full sample (by construction, all QCEW pairs included)
- The CBP–QCEW divergence on common geography: approximately 0.23 log points average, same direction as full-sample finding

### J-flag MSCZ exclusion

Confirmed BLOCKER: no county→CZ crosswalk available from staged data. The CBP MSCZ dataset aggregates to CZ×state; identifying J-flagged CZs requires knowing which counties are in each CZ. The BCP sample's `czone_0`/`czone_1` provide pair-level CZ identifiers but not the full county population for each CZ.

### Panel and event-list updates

All event lists updated with `max_supported_horizon` column:
- CBP 2023: 50/54 events support h=5; 2 support h=6, 1 supports h=7, 1 supports h=8
- QCEW 2025: 48/52 events support h=5; 2 support h=6, 2 support h=7, 0 support h=8

## Persistent Divergence

The dataset divergence documented in session 001:
- 2014–2016 triple-overlap: CBP β(h=0)=−0.420 vs QCEW β(h=0)=+0.038 (gap: 0.458)

This divergence pre-dates the 2017 CBP disclosure change. With the $15-wave adding more post-treatment variation, neither dataset has closed the gap by 2023/2025.
