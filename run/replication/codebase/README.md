# Replication Package

**"Minimum Wages Reduce Restaurant Employment (Almost Any Way You Slice It)"**

Priyaranjan Jha, David Neumark, and Antonio Rodriguez-Lopez

*Journal of Political Economy Microeconomics*

---

## DRBS

This replication package builds on data and code from:

Dube, Arindrajit; Reich, Michael; Bhatt, Akash; Sosinskiy, Denis, 2025, "Replication Data for: Restaurant Employment, Minimum Wages, and Border Discontinuities", https://doi.org/10.7910/DVN/GTOOOC, Harvard Dataverse, V1, UNF:6:N10C/Btx5/2dgL/VQegZ9A== [fileUNF]

The DRBS replication package provided the cleaned QCEW and CBP datasets used in our analysis, as well as code that served as a foundation for several of our do files. The `DRBS/` folder contains the subset of their data required to replicate our results.

---

## Software Requirements

- **Stata 19** or later (SE or MP)
- Required Stata packages:
  - `reghdfe` (high-dimensional fixed effects)
  - `ivreghdfe` (IV with high-dimensional fixed effects)
  - `ftools` (required by reghdfe)
  - `estout` (table export via `esttab`)

To install missing packages:
```stata
ssc install reghdfe, replace
ssc install ivreghdfe, replace
ssc install ftools, replace
ssc install estout, replace
reghdfe, compile
```

---

## Package Structure

```
dataverse_files/
|
+-- DRBS/                              Trimmed DRBS data (10 files)
|   +-- data/
|       +-- raw/
|       |   +-- other/                 Minimum wage data
|       |   +-- jnr-cbp/              CBP stacked samples
|       +-- clean/
|           +-- qcew/                  Cleaned QCEW samples
|           +-- cbp/                   Cleaned CBP samples
|           +-- other/                 County population data
|
+-- JNRRes/                            JNR response code and output
|   +-- code/
|   |   +-- 0_JNRR_run_all.do         Master runner (run this)
|   |   +-- 1_JNRR_path_master.do     Path definitions (edit this)
|   |   +-- 2-6_*.do                   Data preparation scripts
|   |   +-- tab*.do, figure*.do           Analysis scripts
|   +-- out/
|       +-- tables/                    LaTeX and Excel tables
|       +-- figures/                   PDF figures
|       +-- intermediate_results/      Intermediate datasets
|
+-- README.md
```

---

## Replication Instructions

### Quick Start

1. **Set your path.** Open `JNRRes/code/0_JNRR_run_all.do` and set `package_root` to point to this folder:
   ```stata
   global package_root "/your/path/to/dataverse_files"
   ```

2. **Run everything.** In Stata:
   ```stata
   do "/your/path/to/dataverse_files/JNRRes/code/0_JNRR_run_all.do"
   ```

3. **Check output.** All tables appear in `JNRRes/out/tables/` and all figures in `JNRRes/out/figures/`.

**Note:** To run individual scripts, set `package_root` in `JNRRes/code/1_JNRR_path_master.do` and run it first.

### Runtime

The full replication runs in approximately 1.5 minutes on a modern machine, depending on Stata version (SE vs MP) and hardware.

---

## Table and Figure Mapping

| Paper Exhibit | Script | Output File(s) |
|---|---|---|
| Figure 1 | `figure1.do` | `figure1.pdf` |
| Table 1 | `tab1.do` | `tab1.tex` |
| Table 2 | *Created from results in other tables and figures* | -- |
| Figure A1 | `figureA1.do` | `figureA1a/b_qcew.pdf`, `figureA1a/b_cbp.pdf` |
| Figure A2 | `figureA2.do` | `figureA2.pdf` |
| Figure A3 | `figureA3.do` | `figureA3.pdf` |
| Figure A4 | `figureA4.do` | `figureA4.pdf` |
| Figure A5 | `figureA5.do` | `figureA5.pdf` |
| Figure A6 | `figureA6.do` | `figureA6.pdf` |
| Figure A7 | `figureA7.do` | `figureA7.pdf` |
| Figure A8 | `figureA8.do` | `figureA8.pdf` |
| Figure A9 | `figureA9.do` | `figureA9.pdf` |
| Figure A10 | `figureA10.do` | `figureA10.pdf` |
| Table A1 | `tabA1.do` | `tabA1.tex` |
| Table A2 | `tabA2.do` | `tabA2.tex` |
| Table A3 | `tabA3.do` | `tabA3.tex` |
| Table A4 | `tabA4.do` | `tabA4.tex` |
| Table A5 | `tabA5.do` | `tabA5.tex` |
| Table B1 | `tabB1_tabB2.do` | `tabB1.tex` |
| Table B2 | `tabB1_tabB2.do` | `tabB2.tex` |
| Table D1 | `figureD1.do` | Console output |
| Figure D1 | `figureD1.do` | Venn diagram (drawn from counts) |

**Note on Table 2:** Table 2 in the paper is compiled manually from results in other tables and figures. It is not produced by a single script.

---

## Data Sources

All data in `DRBS/data/` originates from the DRBS replication package:

- **QCEW data** (`clean/qcew/`): Quarterly Census of Employment and Wages, cleaned at the commuting-zone-state-pair and border-county-pair levels.
- **CBP data** (`clean/cbp/`): County Business Patterns, similarly cleaned.
- **Minimum wage data** (`raw/other/`): State-level annual minimum wages from Vaghul and Zipperer.
- **CBP stacked samples** (`raw/jnr-cbp/`): Pre-constructed stacked event-study datasets at the commuting-zone-state level from JNR.
- **Population data** (`clean/other/`): County-level working-age population (ages 15-64).

---

## Script Execution Order

The `0_JNRR_run_all.do` master script handles execution order automatically. For reference, the dependency structure is:

1. `1_JNRR_path_master.do` -- paths (required by all scripts)
2. `2_JNRR_create_events_qcew19.do` -- QCEW 2019 event datasets
3. `3_JNRR_create_events_qcew16.do` -- QCEW 2016 event datasets
4. `4_JNRR_create_events_cbp.do` -- CBP event datasets
5. `5_JNRR_create_events_cbp_extpre.do` -- CBP extended pre-period
6. `6_JNRR_create_commonpairs_samples.do` -- common pairs (depends on 2-4)
7. All `tab*.do` and `figure*.do` scripts (depend on 2-6, independent of each other)
