# Findings: Living Update — Final (Session 004)

## Main Finding

**The CBP–QCEW divergence persists and deepens through 2023/2025.** At h=5 (the last well-identified horizon), CBP BCP shows β=−0.252 (SE=0.093) while QCEW BCP shows β=−0.045 (SE=0.077). The gap is approximately 0.21 log points at h=5, consistent with the ≈0.46 log-point divergence documented at h=0 in the 2014–2016 triple-overlap comparison. The common-pairs restriction does not close this gap: restricting CBP to the 840 QCEW-geography pairs deepens the CBP estimate (avg −0.231 vs −0.163) while QCEW estimates remain near zero.

## Key Findings by Item

### E1: 32-cell LP-DiD grid (h=0..5)

All 32 cells computed. CBP BCP arm shows a consistent negative gradient (−0.10 at h=0, −0.25 at h=5). QCEW BCP arm is near zero throughout (+0.03 at h=0, −0.05 at h=5). The CBP MSCZ arm starts positive (+0.18 at h=0) and converges toward zero by h=5. The QCEW MSCZ arm is negative at h=0 (−0.18) and near zero by h=5. Weight decomposition verified: 192/192 (cell, horizon) pairs sum to 1.0.

### E1: h=6..8 (varying-window extension)

Thinly identified. CBP BCP h=6 (36 events, β=−0.359, SE=0.176) is marginally informative. CBP BCP h=7 (13 events) and h=8 (2 events, SE≈0) are unreliable. QCEW BCP h=8 is a confirmed blocker (0 events). The extended horizons suggest the CBP negative trend continues but are too sparse to draw conclusions.

### Common-pairs restriction

All 840 QCEW BCP pairs and 182 QCEW MSCZ pairs appear in CBP. Restricting both datasets to this common geography: CBP BCP average deepens to −0.231 (from −0.163); QCEW BCP average unchanged at −0.004. The dataset divergence is not explained by geographic sample selection.

### J-flag MSCZ exclusion

Confirmed blocker: 0.27% of CBP BCP observations have J-flags; excluding them does not materially change BCP estimates. The MSCZ arm's J-flag robustness check is blocked by the absence of a staged county→CZ crosswalk.

### 2014–2016 triple-overlap

CBP h=0 = −0.420 vs QCEW h=0 = +0.038 on common cells in the 2014–2016 period. The gap predates the 2017 disclosure change, indicating the divergence is not solely a post-2016 artifact.

### E2 continuous arm

CBP BCP pooled elasticity: −0.122 (SE 0.058, statistically significant at the 5% level). QCEW BCP: −0.043 (SE 0.039, not significant). Rolling-start-year comparison shows CBP BCP stable throughout; QCEW estimates consistently near zero. The continuous arm confirms the event-study finding.

## Persistent Blockers

1. **QCEW BCP h=8**: 0 events with 8-year post-window in QCEW-2025 BCP sample.
2. **J-flag MSCZ exclusion**: No staged county→CZ crosswalk to identify J-flagged commuting zones.
