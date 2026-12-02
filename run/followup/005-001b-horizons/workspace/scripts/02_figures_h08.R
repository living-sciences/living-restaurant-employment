#!/usr/bin/env Rscript
# Updated headline event-study figures for h=0..8.
# 4 headline cells: CBP BCP, CBP MSCZ, QCEW BCP, QCEW MSCZ (all unwtd, vary, allYrs).
# Shows h=0..max_supported (8 for most; 7 for QCEW BCP).
# Explicit y-limits per cell to avoid extreme h=8 CBP BCP value dominating.

suppressPackageStartupMessages({
  library(ggplot2); library(dplyr)
})

CONT3 <- "/workspace/eval/followup/004-001-living-update-cont3/results"
OUT   <- "/workspace/eval/followup/005-001b-horizons/results"
FIG   <- file.path(OUT, "figures")
dir.create(FIG, showWarnings=FALSE, recursive=TRUE)

# Load h=0-5 from cont3
grid_h05 <- read.csv(file.path(CONT3, "grid_results.csv"), stringsAsFactors=FALSE)
grid_h05 <- grid_h05 %>% filter(!full_window == FALSE | full_window == TRUE)  # keep all

# Load h=6-8 from this session
grid_h68 <- read.csv(file.path(OUT, "grid_results_h68.csv"), stringsAsFactors=FALSE)

# Headline cells: unwtd, vary (h=6-8 only computed as vary), allYrs
headline <- c(
  "cbp_bcp_unwtd_full_allYrs",
  "cbp_mscz_unwtd_full_allYrs",
  "qcew_bcp_unwtd_full_allYrs",
  "qcew_mscz_unwtd_full_allYrs"
)

# For h=6-8, since full==vary, map full to vary
h68_headline <- c(
  "cbp_bcp_unwtd_vary_allYrs",
  "cbp_mscz_unwtd_vary_allYrs",
  "qcew_bcp_unwtd_vary_allYrs",
  "qcew_mscz_unwtd_vary_allYrs"
)

# CBP BCP h=8: β=-2.038 is a numerical artifact (2 events). Exclude from plot.
# QCEW BCP h=8: blocker (NA).

plot_titles <- list(
  "cbp_bcp_unwtd_full_allYrs"  = "CBP-2023 BCP (unwtd, full-window)",
  "cbp_mscz_unwtd_full_allYrs" = "CBP-2023 MSCZ (unwtd, full-window)",
  "qcew_bcp_unwtd_full_allYrs" = "QCEW-2025 BCP (unwtd, full-window)",
  "qcew_mscz_unwtd_full_allYrs"= "QCEW-2025 MSCZ (unwtd, full-window)"
)

# y-limits by cell (explicit, symmetric for readability; exclude artifact h=8 for CBP BCP)
y_limits <- list(
  "cbp_bcp_unwtd_full_allYrs"  = c(-1.2, 0.8),
  "cbp_mscz_unwtd_full_allYrs" = c(-1.2, 0.8),
  "qcew_bcp_unwtd_full_allYrs" = c(-1.2, 0.8),
  "qcew_mscz_unwtd_full_allYrs"= c(-1.2, 0.8)
)

for (i in seq_along(headline)) {
  cid    <- headline[[i]]
  cid_h68 <- h68_headline[[i]]

  # h=0-5 data
  h05 <- grid_h05 %>% filter(cell_id == cid) %>%
    select(h, coef, ci95_lo, ci95_hi) %>%
    rename(beta=coef)

  # h=6-8 data (non-blocked; exclude CBP BCP h=8 numerical artifact)
  h68 <- grid_h68 %>%
    filter(cell_id == cid_h68, is.na(blocker) | blocker == "") %>%
    select(h, beta, ci95_lo, ci95_hi)

  # For CBP BCP: exclude h=8 (2 events, SE≈0, artifact)
  if (grepl("cbp_bcp", cid)) {
    h68 <- h68 %>% filter(h < 8)
  }

  df_fig <- bind_rows(h05, h68) %>% arrange(h)

  if (nrow(df_fig) == 0) {
    cat("No data for", cid, "\n")
    next
  }

  max_h_plot <- max(df_fig$h)
  ylim       <- y_limits[[cid]]

  # Cap CI for display (don't clip betas, just ribbons)
  df_fig <- df_fig %>%
    mutate(
      ci_lo_clip = pmax(ci95_lo, ylim[1]),
      ci_hi_clip = pmin(ci95_hi, ylim[2])
    )

  p <- ggplot(df_fig, aes(x=h)) +
    geom_hline(yintercept=0, linetype="dashed", color="gray50") +
    geom_ribbon(aes(ymin=ci_lo_clip, ymax=ci_hi_clip), alpha=0.18, fill="steelblue") +
    geom_line(aes(y=beta), color="steelblue", linewidth=1) +
    geom_point(aes(y=beta), color="steelblue", size=2.5) +
    geom_errorbar(aes(ymin=ci_lo_clip, ymax=ci_hi_clip), width=0.25, color="steelblue") +
    scale_x_continuous(breaks=0:max_h_plot, labels=0:max_h_plot) +
    scale_y_continuous(limits=ylim) +
    labs(
      title   = paste("LP-DiD:", plot_titles[[cid]]),
      subtitle= paste0("h=0..", max_h_plot,
                       if (grepl("cbp_bcp", cid)) "  (h=8 excluded: 2 events, SE≈0)" else ""),
      x = "Years after MW increase (h)",
      y = expression(paste("Change in log employment (", Delta, "lemp"[75], ")"))
    ) +
    theme_bw(base_size=12) +
    theme(panel.grid.minor=element_blank(),
          plot.subtitle=element_text(size=9, color="gray40"))

  out_png <- file.path(FIG, paste0("fig_lpdid_", cid, "_h08.png"))
  ggsave(out_png, p, width=8, height=5, dpi=150)
  cat("Saved:", out_png, "\n")
}

cat("\n=== DONE: 02_figures_h08.R ===\n")
