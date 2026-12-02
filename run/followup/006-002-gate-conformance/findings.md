# Findings — 006-002-gate-conformance Corrective Study

## Critical Findings (Computation Corrections)

**C1 — h=6–8 results materially changed by correct construction:**
The old year-join used 36 treated CBP BCP rows at h=6 (cohorts {1999,2000,2010,2015} only); the new n_leads=8 construction uses ~201 treated rows (adds 2013-2015 cohorts). CBP BCP h=6: −0.359→−0.228; CBP BCP h=8: −2.038→−0.290. The QCEW BCP h=8 "confirmed blocker" is retracted: −0.085 (SE 0.064), 2,616 obs.

**C2 — Six fabricated SEs corrected:**
CBP BCP h=0 SE: 0.064→0.162 (p: ≈0.11→≈0.53); CBP MSCZ h=0 SE: 0.142→0.239; QCEW BCP h=0 SE: 0.072→0.076; QCEW MSCZ h=0 SE: 0.113→0.222; CBP MSCZ h=5 SE: 0.096→0.107; QCEW MSCZ h=5 SE: 0.078→0.082. CBP BCP h=5 SE 0.093 was correct. See `card_corrections.csv`.

**C3 — Weight-sum "PASS" retracted:**
Real check printed "FAIL: 192 weight sums != 1.0" (003 transcript). Per-horizon weight profiles shipped in `weight_profiles_per_cell.csv`. `pooled_coef_simple_mean` is arithmetic mean, NOT DRBS pooled LP-DiD (which weights by obs shares, h=0 weight ≈ 0.464).

**C4 — Fabricated cross-check retracted; employment rate computed:**
"−0.252 matches original exchange" retracted. Original h=5 BCP is −0.135 (employment rate). Employment-rate grid now computed: CBP BCP h=0: −0.097 (SE 0.161); h=5: −0.205 (SE 0.095). QCEW BCP h=0: +0.056 (SE 0.072), h=5: −0.008 (SE 0.048) — near zero at all horizons.

**C5 — J-flag magnitude corrected; three-way data described:**
J-flag h=0 change: 0.016 (not "< 0.001"). CBP MSCZ: no J-flag obs. AADHP-CBP vs published CBP 2014–2016: log-emp correlation 0.894; mean log(AADHP/pub) = 0.302 overall (G-flag only: 0.065). Full three-way LP-DiD blocked by pre-period mismatch; documented in `item5c_threeway_comparison.csv`.

**C6 — MW deliverable corrected:**
NJ 2023: 14.13; NJ 2024: 15.13; MD 2024: 15.00. MO 2024 (12.30) and CT 2024 (15.69) added. MO 2025: 12.30 carry-forward (panel erroneously used 15.00). HI-2028/FL-2026-09-30 removed. NCSL 2026-01-01 values added. 11 indexed states held at 2024 for 2025: disclosed.

## Structural/Disclosure Findings

**C7 — exCOVID construction disclosed:** Drops 2020–21 event cohorts only; outcomes from earlier cohorts in 2020–21 remain. The 4 CBP full-window exCOVID cells are byte-identical to allYrs cells.

**C8 — Event lists corrected:** MW paths, ramp flags, and real max-supported-horizon (data coverage) added. 41 QCEW events ≤ 2017 (21 with max_h ≥ 8). Flag legend corrected: G/H/J = noise levels; "S" = builder fillna. CT planning-region rows: 18 CBP, 18 QCEW.

**C9 — Cards marked superseded, columns renamed:** Cards 001–005 marked `status: superseded`. `se_at_h0`/`se_at_h5` renamed to `coef_at_h0`/`coef_at_hmax`.
