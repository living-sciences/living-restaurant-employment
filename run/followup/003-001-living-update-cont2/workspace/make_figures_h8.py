#!/usr/bin/env python3 -I
"""
Updated event-study figures for the 4 headline cells, now including h=6..8 from the
varying-window specification (noted with dashed extension on the same plot).
Also updates the figures from session 002 figures.
"""
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import os

RES  = "/workspace/eval/followup/003-001-living-update-cont2/results"
FIG  = os.path.join(RES, "figures")
os.makedirs(FIG, exist_ok=True)

COEF_H05 = os.path.join(RES, "per_cell_coefs")
COEF_H68 = os.path.join(RES, "grid_h68_coefs.csv")

h68_all = pd.read_csv(COEF_H68)

headline_cells = [
    ("cbp_bcp_unwtd_full_allYrs",  "cbp_bcp_unwtd_vary_allYrs",
     "CBP-2023 × BCP, unweighted, full-window, all years"),
    ("cbp_mscz_unwtd_full_allYrs", "cbp_mscz_unwtd_vary_allYrs",
     "CBP-2023 × MSCZ, unweighted, full-window, all years"),
    ("qcew_bcp_unwtd_full_allYrs",  "qcew_bcp_unwtd_vary_allYrs",
     "QCEW-2025 × BCP, unweighted, full-window, all years"),
    ("qcew_mscz_unwtd_full_allYrs", "qcew_mscz_unwtd_vary_allYrs",
     "QCEW-2025 × MSCZ, unweighted, full-window, all years"),
]

for cell_h05, cell_h68_key, title in headline_cells:
    # Load h=0..5 from full-window per-cell CSV
    h05_path = os.path.join(COEF_H05, f"{cell_h05}.csv")
    h05 = pd.read_csv(h05_path)
    h05 = h05.rename(columns={'coef': 'beta'})

    # Load h=6..8 from h68 results
    h68_cell_key = cell_h68_key
    # h68 CSV uses cell names like "cbp_bcp_unwtd_vary_allYrs"
    h68 = h68_all[h68_all['cell'] == h68_cell_key].copy()
    # Exclude blocked/unreliable: SE == 0 or SE < 1e-10 (numerical artifact) or n_events < 3
    if len(h68) > 0:
        h68 = h68[(h68['se'].notna()) & (h68['se'] > 1e-10) & (h68['n_events'] >= 3)]

    fig, ax = plt.subplots(figsize=(8, 5))

    # Plot h=0..5 (solid, full-window)
    ax.plot(h05['h'], h05['beta'], 'o-', color='#2166ac', linewidth=2, markersize=6,
            label='h=0–5 (full-window)')
    ax.fill_between(h05['h'],
                    h05['beta'] - 1.96*h05['se'],
                    h05['beta'] + 1.96*h05['se'],
                    alpha=0.2, color='#2166ac')

    # Plot h=6..8 (dashed, varying-window) if available
    if len(h68) > 0:
        h68_valid = h68.sort_values('h')
        # Connect h=5 to h=6 with dashed line
        connect_h = pd.concat([
            h05[h05['h'] == 5][['h','beta','se']],
            h68_valid[['h','beta','se']]
        ], ignore_index=True)
        ax.plot(connect_h['h'], connect_h['beta'], 's--', color='#d6604d',
                linewidth=1.5, markersize=5, label='h=6–8 (varying-window, few events)')
        ax.fill_between(connect_h['h'],
                        connect_h['beta'] - 1.96*connect_h['se'],
                        connect_h['beta'] + 1.96*connect_h['se'],
                        alpha=0.15, color='#d6604d')

    # Add zero line and reference annotations
    ax.axhline(0, color='black', linewidth=0.8, linestyle='-', alpha=0.5)
    ax.axvline(-0.5, color='gray', linewidth=0.3)
    ax.set_xlabel('Horizon h (years after event)', fontsize=11)
    ax.set_ylabel('LP-DiD coefficient (log employment)', fontsize=11)

    # Set explicit y-limits covering all plotted coefficients
    all_betas = list(h05['beta'])
    all_lo    = list(h05['beta'] - 1.96*h05['se'])
    all_hi    = list(h05['beta'] + 1.96*h05['se'])
    if len(h68) > 0:
        h68_v = h68[h68['se'] > 0]
        all_betas += list(h68_v['beta'])
        all_lo    += list(h68_v['beta'] - 1.96*h68_v['se'])
        all_hi    += list(h68_v['beta'] + 1.96*h68_v['se'])
    all_vals = [v for v in all_betas + all_lo + all_hi if not np.isnan(v)]
    if all_vals:
        ylo = min(all_vals) - 0.1
        yhi = max(all_vals) + 0.1
        ax.set_ylim(ylo, yhi)

    ax.set_xticks(range(0, 9))
    ax.legend(fontsize=9, loc='lower left')
    ax.set_title(title, fontsize=11)
    fig.tight_layout()

    # Save to both a _h8 version and overwrite the existing
    out_name = f"fig_lpdid_{cell_h05.replace('_unwtd_full_allYrs','')}_unwtd_full_allYrs.png"
    out_path = os.path.join(FIG, out_name)
    fig.savefig(out_path, dpi=150, bbox_inches='tight')
    plt.close(fig)
    print(f"Saved: {out_path}")

print("\nAll figures saved.")
