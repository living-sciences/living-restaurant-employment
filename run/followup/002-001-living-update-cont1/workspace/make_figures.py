#!/usr/bin/env python3
"""
Create PNG figures for the 4 headline LP-DiD cells and E2 rolling-start-year.
Data sourced from previous session's per_cell_coef CSVs and E2 results.
"""
import csv, os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

OKABE_ITO = ["#0072B2", "#E69F00", "#009E73", "#D55E00",
             "#CC79A7", "#56B4E9", "#F0E442", "#000000"]
plt.rcParams.update({
    "figure.figsize": (7.5, 4.5), "figure.dpi": 150,
    "savefig.dpi": 150, "savefig.bbox": "tight",
    "font.size": 12, "axes.titlesize": 13, "axes.labelsize": 12,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.alpha": 0.25,
    "axes.prop_cycle": plt.cycler(color=OKABE_ITO),
})

COEF_DIR = "/workspace/eval/followup/001-001-living-update/results/per_cell_coefs"
OUT_DIR  = "/workspace/eval/followup/002-001-living-update-cont1/results/figures"
os.makedirs(OUT_DIR, exist_ok=True)

def load_coefs(cell_id):
    path = os.path.join(COEF_DIR, f"{cell_id}.csv")
    h, coef, lo, hi = [], [], [], []
    with open(path) as f:
        for row in csv.DictReader(f):
            h.append(int(row["h"]))
            coef.append(float(row["coef"]))
            lo.append(float(row["ci95_lo"]))
            hi.append(float(row["ci95_hi"]))
    return np.array(h), np.array(coef), np.array(lo), np.array(hi)

HEADLINE_CELLS = [
    ("cbp_bcp_unwtd_full_allYrs",  "CBP 2023 × BCP, unweighted, full-window"),
    ("cbp_mscz_unwtd_full_allYrs", "CBP 2023 × MSCZ, unweighted, full-window"),
    ("qcew_bcp_unwtd_full_allYrs", "QCEW 2025 × BCP, unweighted, full-window"),
    ("qcew_mscz_unwtd_full_allYrs","QCEW 2025 × MSCZ, unweighted, full-window"),
]

for cell_id, title in HEADLINE_CELLS:
    h, coef, lo, hi = load_coefs(cell_id)
    ylo = min(lo.min(), -0.01) * 1.15
    yhi = max(hi.max(),  0.01) * 1.15

    fig, ax = plt.subplots()
    ax.axhline(0, color="black", lw=0.8, zorder=1)
    ax.fill_between(h, lo, hi, alpha=0.20, color=OKABE_ITO[0], zorder=2)
    ax.plot(h, coef, "o-", color=OKABE_ITO[0], lw=2, ms=6, zorder=3,
            label="LP-DiD coef (95% CI)")
    ax.set_xlim(-0.3, h.max() + 0.3)
    ax.set_ylim(ylo, yhi)
    ax.set_xlabel("Horizon h (years post-event)")
    ax.set_ylabel("Log employment response")
    ax.set_xticks(h)
    ax.legend(frameon=False, fontsize=10)
    ax.set_title(title, pad=8)
    slug = cell_id
    path = os.path.join(OUT_DIR, f"fig_lpdid_{slug}.png")
    fig.savefig(path, facecolor="white")
    plt.close(fig)
    print(f"Saved: {path}")

# E2 rolling-start-year figure
ROLLING = "/workspace/eval/followup/001-001-living-update/results/e2_rolling_start.csv"
start_years, betas, ci_lo, ci_hi = [], [], [], []
designs, sources = [], []
with open(ROLLING) as f:
    for row in csv.DictReader(f):
        start_years.append(int(row["start_year"]))
        betas.append(float(row["beta"]))
        ci_lo.append(float(row["ci95_lo"]))
        ci_hi.append(float(row["ci95_hi"]))
        designs.append(row.get("design","bcp"))
        sources.append(row.get("source","cbp"))

# Plot all designs
unique_combos = sorted(set(zip(sources, designs)))
fig, ax = plt.subplots()
ax.axhline(0, color="black", lw=0.8)
for i, (src, des) in enumerate(unique_combos):
    idx = [j for j in range(len(sources)) if sources[j]==src and designs[j]==des]
    sy = [start_years[j] for j in idx]
    b  = [betas[j] for j in idx]
    lo_arr = [ci_lo[j] for j in idx]
    hi_arr = [ci_hi[j] for j in idx]
    color = OKABE_ITO[i % len(OKABE_ITO)]
    label = f"{src.upper()}-{des.upper()}"
    ax.fill_between(sy, lo_arr, hi_arr, alpha=0.15, color=color)
    ax.plot(sy, b, "o-", color=color, lw=2, ms=5, label=label)

all_lo = [v for v in ci_lo]
all_hi = [v for v in ci_hi]
ylo = min(all_lo) * 1.15 if min(all_lo) < 0 else min(all_lo) * 0.85
yhi = max(all_hi) * 1.15 if max(all_hi) > 0 else max(all_hi) * 0.85
ylo = min(ylo, -0.01)
yhi = max(yhi,  0.01)
ax.set_ylim(ylo, yhi)
ax.set_xlabel("Rolling start year")
ax.set_ylabel("Elasticity estimate (β)")
ax.set_title("E2 Continuous elasticity: rolling start year", pad=8)
ax.legend(frameon=False, fontsize=10, ncol=2)
path = os.path.join(OUT_DIR, "fig_e2_rolling_start.png")
fig.savefig(path, facecolor="white")
plt.close(fig)
print(f"Saved: {path}")

print("All figures done.")
