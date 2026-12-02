# Study 001b Findings: Long-Horizon Margin and Declared Blockers

**Scope:** Closes three blockers declared in study 001 (sessions 001–004):
1. h=6–8 LP-DiD with n_leads=8 event detection
2. MSCZ J-flag aggregation rule
3. MSCZ weight decomposition method note

---

## Item 1: h=6–8 LP-DiD Grid

Event detection was re-run with n_leads=8 (equivalent to cont2's year-based join extension), enabling dif10/dif11/dif12 variables corresponding to h=6/7/8. The endy-based exclusion rules for dif10–12 follow the pattern established in cont2.

**Max supported horizons (from event lists, unchanged from cont3):**
- CBP-2023 (54 events): 50 at h=5; 2 at h=6; 1 at h=7; 1 at h=8
- QCEW-2025 (52 events): 48 at h=5; 2 at h=6; 2 at h=7; 0 at h=8 (BLOCKER)

**Headline results (CBP BCP unwtd, h=6–8):**
| h | β | SE | n_events | Note |
|---|---|----|----------|------|
| 6 | −0.359 | 0.176 | 36 | Rough reading; moderate SE |
| 7 | −0.319 | 0.274 | 13 | Weakly identified |
| 8 | −2.038 | ≈0 | 2 | **Numerical artifact — do not interpret** |

**Headline results (QCEW BCP unwtd, h=6–8):**
| h | β | SE | n_events | Note |
|---|---|----|----------|------|
| 6 | −0.108 | 0.136 | 21 | Near-zero, consistent with h=0–5 |
| 7 | −1.089 | 1.116 | 12 | Very weakly identified |
| 8 | BLOCKER | — | 0 | 0 event-obs in QCEW-2025 |

**Key pattern:** CBP BCP shows a consistent negative trend through h=6 (−0.359) and h=7 (−0.319), extending the h=0–5 negative trajectory. QCEW BCP h=6 (−0.108) is consistent with its near-zero h=0–5 average. The CBP–QCEW divergence persists at the long horizon.

**CBP BCP h=8:** Only 2 event-observations; regression is degenerate (SE≈0, coefficient −2.038). This is a numerical artifact, not a meaningful estimate. Included in `grid_results_h68.csv` with the data as-is; excluded from figures.

**Pooled averages (h=0..max_supported, unwtd full allYrs):**
| Cell | h=0 β | avg h=0..max | max h | Note |
|------|-------|--------------|-------|------|
| CBP BCP | −0.103 | −0.410 | 8 | Average dominated by h=8 artifact; meaningful range h=0..7: avg −0.188 |
| CBP MSCZ | +0.182 | −0.073 | 8 | |
| QCEW BCP | +0.029 | −0.152 | 7 | h=8 not supported |
| QCEW MSCZ | −0.179 | −0.168 | 8 | |

---

## Item 2: MSCZ J-Flag Aggregation Rule

**Rule implemented:** A czonestate pair is J-contaminated if any focal border county (from CBP BCP data) whose `czone_0` equals either czone in the pair has `noise_flag='J'` in CBP years 2017–2023.

**Results:**
- 197 unique counties had J-flags (2017–2023)
- 65 of 137 MSCZ czones are J-contaminated (47.4%)
- **75 of 151 czonestate pairs (49.7%) would be dropped**

**Limitation:** The county→czone crosswalk is derived from BCP border counties only, not all counties in a czone. Interior counties' J-flag status is not observable from available data.

**Conclusion:** The 49.7% exclusion rate reflects the widespread scope of the 2017+ CBP noise-infusion regime. Applying a J-flag exclusion rule to the MSCZ arm would drop approximately half the sample, making the rule analytically infeasible without a full county-to-czone crosswalk.

**Deliverable:** `mscz_jflag_rule.csv` (151 pairs; header rows document the rule and limitation).

---

## Item 3: MSCZ Weight Decomposition Method Note

The `weight_decompositions.csv` from study 001 (cont3) records per-horizon weight profiles for all 32 grid cells. For MSCZ rows:

- **Unit of observation:** czonestate (one czone×state aggregate), NOT individual county
- **n_events:** count of czonestate UNITS with event_combined=1, not county-level events
- **pop_weight (wtd cells):** total working-age population of the czonestate aggregate (sum across member counties), NOT a county-level weight
- **Pop cap:** county-level SEER population is capped at 2022 for years 2023–2025

**Deliverable:** `weight_decompositions_mscz_note.csv` (companion note with machine-readable fields).

---

## Key Comparison Table (Headline Cell: CBP BCP, unwtd, full allYrs)

| Quantity | h=0–5 (001/cont3) | h=6–8 (this study) |
|----------|-------------------|---------------------|
| CBP BCP h=6 | (not in 001; via cont3 vary: −0.359) | −0.359 (SE 0.176, 36 events) |
| CBP BCP h=7 | (not in 001; via cont3 vary: −0.319) | −0.319 (SE 0.274, 13 events) |
| CBP BCP h=8 | (not in 001; via cont3 vary: −2.038) | −2.038 (SE≈0, 2 events, artifact) |
| QCEW BCP h=6 | (via cont3 vary: −0.108) | −0.108 (SE 0.136, 21 events) |
| QCEW BCP h=7 | (via cont3 vary: −1.089) | −1.089 (SE 1.116, 12 events) |
| QCEW BCP h=8 | BLOCKER | BLOCKER (0 events) |

h=6–8 results are identical to cont3's varying-window results (confirmed: n_leads=8 event detection produces the same dif10–12 values as cont2's year-based join extension).

---

## Remaining

None. All items in the 001b instruction are addressed:
1. h=6–8 grid delivered (grid_results_h68.csv, grid_pooled_summary_h08.csv, updated figures)
2. J-flag rule implemented and documented (mscz_jflag_rule.csv + 3 sentences)
3. Weight decomposition note written (weight_decompositions_mscz_note.csv)
