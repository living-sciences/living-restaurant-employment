#!/usr/bin/env python3 -I
"""Create figures for 008-003-referee-cont1 deliverables."""
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd
import numpy as np
import os

RESULTS = "/workspace/eval/followup/008-003-referee-cont1/results"

OKABE = ["#0072B2", "#E69F00", "#009E73", "#D55E00",
         "#CC79A7", "#56B4E9", "#F0E442", "#000000"]

plt.rcParams.update({
    "figure.figsize": (7.5, 4.5), "figure.dpi": 150,
    "savefig.dpi": 150, "savefig.bbox": "tight",
    "font.size": 11, "axes.titlesize": 12, "axes.labelsize": 11,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.alpha": 0.25,
})

# ============================================================
# Fig 1: CBP BCP pandemic-exclusion robustness (3 variants)
# ============================================================
grid = pd.read_csv(os.path.join(RESULTS, "pandemic_exclusion_grid.csv"))
cbp = grid[grid["cell"] == "cbp_bcp"].copy()

fig, ax = plt.subplots()

VARIANTS = [
    ("allYrs",       "All years",           OKABE[0], "o",  1.5, "-"),
    ("exCohort",     "Excl. cohort yrs 2020-21", OKABE[1], "s", 1.5, "--"),
    ("exOutcomeYr",  "Excl. outcome yrs 2020-21", OKABE[2], "^", 1.5, ":"),
]
offsets = [-0.08, 0.0, 0.08]

for (var, label, color, mk, lw, ls), dx in zip(VARIANTS, offsets):
    sub = cbp[cbp["variant"] == var].sort_values("h")
    xs = sub["h"].values + dx
    ys = sub["coef"].values
    lo = sub["ci95_lo"].values
    hi = sub["ci95_hi"].values
    ax.errorbar(xs, ys, yerr=[ys-lo, hi-ys], fmt=f"{mk}{ls}",
                color=color, linewidth=lw, capsize=3, markersize=5, label=label)

ax.axhline(0, color="black", linewidth=0.8, linestyle="-")
ax.axvline(3.5, color="grey", linewidth=0.6, linestyle="--", alpha=0.5)
ax.text(3.6, 0.22, "h=4: deepening\nbegins", fontsize=8.5, color="grey")
ax.set_xlabel("Horizon h (years since MW increase)")
ax.set_ylabel("LP-DiD coefficient (log employment)")
ax.set_xticks(range(9))
ax.legend(fontsize=9, loc="lower left")
fig.savefig(os.path.join(RESULTS, "fig1_cbp_pandemic_exclusion.png"), facecolor="white")
plt.close()
print("Saved fig1_cbp_pandemic_exclusion.png")

# ============================================================
# Fig 2: Splice correction — original vs rescaled (CBP BCP)
# ============================================================
rescaled = pd.read_csv(os.path.join(RESULTS, "splice_rescaled_cells.csv"))
orig   = rescaled[rescaled["variant"] == "original_unrescaled"].sort_values("h")
adj    = rescaled[rescaled["variant"] == "splice_rescaled"].sort_values("h")

fig, ax = plt.subplots()

dx = 0.1
for df, color, mk, label in [
        (orig, OKABE[0], "o", "Original estimates"),
        (adj,  OKABE[1], "s", "Splice-corrected estimates")]:
    xs = df["h"].values + (0 if label.startswith("O") else dx)
    ys = df["coef"].values
    lo = df["ci95_lo"].values
    hi = df["ci95_hi"].values
    ax.errorbar(xs, ys, yerr=[ys-lo, hi-ys], fmt=f"{mk}-",
                color=color, linewidth=1.5, capsize=3, markersize=5, label=label)

ax.axhline(0, color="black", linewidth=0.8)
ax.set_xlabel("Horizon h (years since MW increase)")
ax.set_ylabel("LP-DiD coefficient (log employment, CBP BCP)")
ax.set_xticks(range(9))
ax.legend(fontsize=9, loc="lower right")
ax.text(0.02, 0.05, "Mean correction at h=4-8: +0.016 log pts\n(imputed series biased ≈ 0.08 above published)",
        transform=ax.transAxes, fontsize=8.5, color="#555555",
        bbox=dict(boxstyle="round,pad=0.3", facecolor="white", edgecolor="#cccccc"))
fig.savefig(os.path.join(RESULTS, "fig2_splice_correction.png"), facecolor="white")
plt.close()
print("Saved fig2_splice_correction.png")

print("Done: 06_figures.py")
