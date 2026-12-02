# Panel fix hash note — R-1 (MO-2025)

## Correction applied
- File: `mw_annual_full_1974_2025.csv` (workspace/data copy)
- Row: statefips=29 (Missouri), year=2025
- Change: `max_mw` 15.00 → 12.30 (carry-forward from 2024, no determined 2025 value in staging)
- Also: `mw_annual_ext_2023_2025.csv` row MO 2025 corrected to 12.30

## Hash of corrected MW panel
- MD5 (mw_annual_full_1974_2025.csv after fix): 2c50cf35aff0fa7cb9ec396c9bde582b

## Effect on QCEW extended panels
- QCEW BCP and MSCZ extended panels already had MO 2025 `mw` = NaN (not 15.00)
- The error was in the annual MW lookup table, not the extended panels directly
- No patching of extended panels was needed

## Effect on event detection
- QCEW event list: unchanged (52 events, same as 006)
- CBP event list: unchanged (54 events, same as 006)
- Event dataset row counts: unchanged

## Effect on grid results
- Only h=6 cells affected (lmw_dif10 = lmw_F6 - lmw_L1 for MO 2019 event)
- 15 MO rows changed: lmw_F6 from log(15.00) to log(12.30), Δ = -0.1985
- QCEW BCP h=6 unwtd full: -0.0983 → -0.1004 (Δ = -0.0021)
- QCEW MSCZ h=6 unwtd full: -0.1032 → -0.1105 (Δ = -0.0074)
- All other cells unchanged (including CBP BCP — verified)

## Effect on E2
- QCEW BCP E2: unchanged at -0.043 (SE 0.039) — pooled lmw_dif uses F1-F5, not F6
- CBP BCP E2: -0.122 → -0.129 is the n_leads=8 sample effect (dev-1 of 006), not MO-2025 fix
